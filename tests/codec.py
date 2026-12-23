"""Seeded differential corpus for the embedded Lua VM."""
from pathlib import Path
import base64
import binascii
import json
import random
import subprocess
import sys

rng = random.Random(542411)

def literal(b):
    return '"' + ''.join('\\%03d' % c for c in b) + '"'

def value(depth):
    choices = [None, True, False, rng.randrange(-2**63, 2**63),
               rng.uniform(-1, 1), 'Mộc😀"\\' + chr(rng.randrange(32))]
    if depth and rng.randrange(2):
        items = [value(depth-1) for _ in range(rng.randrange(4))]
        return items if rng.randrange(2) else {str(i): v for i,v in enumerate(items)}
    return rng.choice(choices)

cases = ['{}','[]','null','{"a":1,"a":2}',str(2**63-1),str(-2**63),
         '9007199254740993','1.2345678901234567','['*160+'0'+']'*160,
         json.dumps('😀'+''.join(map(chr,range(32))))]
cases += [json.dumps(value(5), ensure_ascii=i%2) for i in range(300)]
script = [r'''
local function check(s)
  local v,e=json.decode(s,true)
  assert(not e,e)
  sys.log(json.encode(v))
end
local function binary(s,b)
  assert(base64.encode(s)==b)
  assert(base64.decode(b)==s and base64.decode(b,true)==s)
end
local function bad(s)
  local v,e=json.decode(s)
  assert(v==nil and type(e)=='string',s)
end
assert(json.decode('null')==json.null and json.decode('null',false)==nil)
assert(not json.encode(math.huge) and not json.encode(0/0))
assert(not json.encode({[true]=1}) and json.decode(json.encode(string.char(255)))==string.char(255))
local t={} t[1]=t assert(not json.encode(t))
bad(('['):rep(1001)..'0'..(']'):rep(1001))
assert(base64.decode(' T Q==\r\n',true)=='M' and base64.decode('T!Q')=='M')
assert(base64.encode==utils.base64_encode and base64.decode==utils.base64_decode)
for _,s in ipairs({'T','TQ','T!Q==','T=Q=','TQ===','TR==','-_=='}) do
  local v,e=base64.decode(s,true) assert(v==nil and e)
end
''']
for s in cases:
    script.append('check(%s)' % literal(s.encode()))
# lua-cjson, as the original: numbers that are not strict JSON and raw control characters are read
script.append("for s,v in pairs{['01']=1,['-01']=-1,['1.']=1,['-.1']=-0.1,['+1']=1,['0x10']=16,['1e999']=math.huge,['-inf']=-math.huge,['Infinity']=math.huge} do assert(json.decode(s)==v,s) end assert(json.decode('NaN')~=json.decode('NaN')) assert(json.decode('\"\\n\"')=='\\n')")
for s in ['-','.1','1e','[1,]','[1 2]','{"a" 1}','tru']:
    try:
        json.loads(s, parse_constant=lambda x: int(x))
    except ValueError:
        script.append('bad(%s)' % literal(s.encode()))
    else:
        raise AssertionError(s)
for b in [br'"\ud800"',br'"\udfff"']:                                            # byte không phải UTF-8 trong chuỗi: giữ nguyên như LuaCJSON
    script.append('bad(%s)' % literal(b))
for n in range(257):
    b = bytes(range(256)) if n==256 else bytes(rng.randrange(256) for _ in range(n))
    assert base64.b64decode(base64.b64encode(b),validate=True)==b
    script.append('binary(%s,"%s")' % (literal(b),base64.b64encode(b).decode()))
for b in [b'T', b'TQ', b'T!Q==', b'T=Q=', b'TQ===', b'-_==']:
    try:
        base64.b64decode(b,validate=True)
    except binascii.Error:
        script.append('assert(base64.decode(%s,true)==nil)' % literal(b))
    else:
        raise AssertionError(b)
for _ in range(1000):
    b=bytes(rng.randrange(256) for _ in range(rng.randrange(64)))
    script.append('do local s=%s assert(table.concat(s:split("a"),"a")==s) json.decode(s,true) base64.decode(s,true) base64.decode(s) end' % literal(b))
script.append(Path(__file__).with_name("collections.lua").read_text())
def short(v):                                                 # numbers are written with 14 digits, as in the original
    if isinstance(v,list): return [short(x) for x in v]
    if isinstance(v,dict): return {k:short(x) for k,x in v.items()}
    return float('%.14g' % v) if isinstance(v,float) else v
out=[]
for i in range(1,len(script),40):
    chunk="\n".join([script[0]]+script[i:i+40])
    out.extend(subprocess.check_output([sys.argv[1]],input=chunk.encode()).splitlines())
assert len(out)==len(cases), len(out)
for s,b in zip(cases,out):
    assert short(json.loads(s))==short(json.loads(b)), (s,b)      # an empty array stays an array, as in the original
print('PASS codec: 310 JSON, 9 invalid JSON, 257 Base64, 1000 fuzz')

standard = Path(__file__).with_name("standard54.lua").read_bytes()
reference = subprocess.check_output([sys.argv[1], "reference"],input=standard)
assert reference == subprocess.check_output([sys.argv[1]],input=standard)
print("PASS Lua 5.4 standard string/table differential")
