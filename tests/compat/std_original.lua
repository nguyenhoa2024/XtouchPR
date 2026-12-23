-- Calls and results recorded from the original engine (XXTouch 1.3.8, iPhone 6s, iOS 15.8.8, 2026-12-23). Generated once from those recordings; do not adjust a result to make a test pass.
-- One line per call: code, tab, result as printed by show(). A line that starts with "~" only runs (its result depends on the machine). The calls of a block depend on each other.
local D, F = file.currentdir() .. '/std_'
local function show(v, d)
  d = d or 0 local t = type(v)
  if t == 'string' then return (('%q'):format(#v > 700 and v:sub(1, 700) .. '...' .. #v or v):gsub('\\\n', '\\n')) end
  if t ~= 'table' then if t == 'number' then return (math.type(v) == 'float' and 'f' or '') .. tostring(v) end return t == 'function' and 'function' or (tostring(v):gsub('0x%x%x%x%x%x+', '0xP'):gsub('userdata: %(nil%)', 'userdata: 0x0')) end
  if d > 4 then return '{..}' end
  local o, ks = {}, {} for k in pairs(v) do ks[#ks + 1] = k end table.sort(ks, function(a, b) if type(a) == type(b) and type(a) == 'number' then return a < b end return tostring(a) < tostring(b) end)
  for i, k in ipairs(ks) do if i > 60 then o[#o + 1] = '...' break end o[#o + 1] = tostring(k) .. '=' .. show(v[k], d + 1) end
  return '{' .. table.concat(o, ', ') .. '}'
end
local bad, total = {}, 0
local function block(name, env, text)
  for line in text:gmatch('[^\n]+') do
    local skip, code, want = line:match('^(~?)([^\t]*)\t?(.*)$')
    local f, e = load('return ' .. code, '=c', 't', env) if not f then f, e = load(code, '=c', 't', env) end
    local r = f and table.pack(pcall(f)) or { false, e, n = 2 } for i = 1, r.n do r[i] = show(r[i]) end
    local got = table.concat(r, ' | ', 1, r.n):gsub('0x%x%x%x%x%x+', '0xP'):gsub('userdata: %(nil%)', 'userdata: 0x0') if env.D then got = got:gsub(env.D:gsub('%W', '%%%0'), 'DIR') end
    if skip == '' then total = total + 1 if got ~= want then bad[#bad + 1] = name .. ': ' .. code .. '\n     original ' .. want .. '\n     ours     ' .. got end end
  end
end
local function env(t) return setmetatable(t, { __index = _G }) end
block('language', env {}, [====[
~string.aes128('0123456789abcdef','abc')
~string.aes128('abc','0123456789abcdef')
~string.aes128('abc','0123456789abcdef','0123456789abcdef')
~string.aes128_encrypt('abc','0123456789abcdef')
~string.aes128_encrypt('abc','0123456789abcdef','0123456789abcdef')
~string.aes128_encrypt('abc','short')
~string.aes128_encrypt('0123456789abcdef','0123456789abcdef')
~string.aes128_encrypt('','0123456789abcdef')
string.aes128_encrypt()	false | "c:1: bad argument #1 to 'aes128_encrypt' (string expected, got no value)"
string.aes128_encrypt('a')	false | "c:1: bad argument #2 to 'aes128_encrypt' (string expected, got no value)"
~string.aes128_decrypt(string.aes128_encrypt('abc','0123456789abcdef'),'0123456789abcdef')
~string.aes128_decrypt('abc','0123456789abcdef')
~string.aes128_decrypt('0123456789abcdef','0123456789abcdef')
string.aes128 == string.aes128_encrypt	true | false
string.base64('abc')	true | "YWJj"
~string.base64()
string.base64_encode(('x'):rep(100))	true | "eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eA=="
string.base64_encode('')	true | ""
string.base64_decode('YWJj')	true | "abc"
string.base64_decode('YWJ')	true | "ab"
string.base64_decode('YW Jj\n')	true | "abc"
string.base64_decode('!!!')	true | ""
string.base64_decode('')	true | ""
~string.base64_decode('YWJjZA==extra')
string.base64_decode('_-8=')	true | ""
string.crc32('abc')	true | 891568578
string.crc32('')	true | 0
string.crc32(123)	true | 2286445522
string.crc32()	false | "c:1: bad argument #1 to 'crc32' (string expected, got no value)"
string.crc32('abc', 5)	true | 871334697
string.deflate('')	true | nil | "deflate failed"
~string.deflate('hello hello hello hello')
~string.deflate('hello hello hello hello', 9)
~string.deflate('hello hello hello hello', 1)
~string.deflate('hello hello hello hello', 0)
~string.deflate('hello hello hello hello', 6, 15)
~string.deflate('hello hello hello hello', 6, 31)
~string.deflate('hello hello hello hello', 6, -15)
~string.deflate('hello hello hello hello', 6, 'gzip')
~string.deflate('hello hello hello hello', 'gzip')
string.deflate()	false | "c:1: bad argument #1 to 'deflate' (string expected, got no value)"
string.deflate('a', 99)	true | "K\4\0"
string.deflate('a', {})	true | "K\4\0"
string.inflate(string.deflate('hello'))	true | "hello"
~string.inflate('junk')
string.inflate('')	true | ""
string.inflate()	false | "c:1: bad argument #1 to 'inflate' (string expected, got no value)"
string.inflate(string.deflate('hello'):sub(1,-3))	true | "hell"
string.inflate(string.deflate('hello')..'tail')	true | "hello"
~string.lzma('')
~string.lzma('hello hello hello hello')
~string.lzma('hello hello hello hello', 9)
~string.lzma('hello hello hello hello', 1)
~string.lzma('hello hello hello hello', 0)
string.lzma('a', 99)	true | nil | ""
string.lzma()	false | "c:1: bad argument #1 to 'lzma' (string expected, got no value)"
string.unlzma(string.lzma('hello hello hello hello'))	true | "hello hello hello hello"
string.unlzma('junk')	true | nil | "7;0"
string.unlzma('')	true | nil | "10;3"
string.unlzma()	false | "c:1: bad argument #1 to 'unlzma' (string expected, got no value)"
string.unlzma(string.lzma('hello hello'):sub(1,-3))	true | nil | "10;3"
~string.fromgbk('\xc4\xe3\xba\xc3')
~string.fromgbk('abc')
~string.fromgbk('\xff\xff')
string.fromgbk()	false | "c:1: bad argument #1 to 'fromgbk' (string expected, got no value)"
string.fromgbk == string.from_gbk	true | true
string.fromhex('616263')	true | "abc"
string.fromhex('6162 63')	true | nil | "length error"
string.fromhex('61626')	true | nil | "length error"
string.fromhex('zz')	true | nil | "invalid hex character `z` at position 1"
string.fromhex('')	true | ""
string.fromhex()	false | "c:1: bad argument #1 to 'fromhex' (string expected, got no value)"
string.fromhex(12)	true | "\18"
string.fromhex == string.from_hex	true | true
string.tohex('abc')	true | "616263"
string.tohex('abc', ' ')	true | " 61 62 63"
string.tohex('abc', '\\x')	true | "\\x61\\x62\\x63"
string.tohex('abc', '<', '>')	true | "<61><62><63>"
string.tohex('')	true | ""
string.tohex()	false | "c:1: bad argument #1 to 'tohex' (string expected, got no value)"
string.tohex == string.to_hex	true | true
string.hmac_sha1('data','key')	true | "104152c5bfdca07bc633eebd46199f0255c9f49d"
~string.hmac_sha1b('data','key')
string.hmac_sha256('data','key')	true | "5031fe3d989c6d1537a013fa6e739da23463fdaec3b70137d828e36ace221bd0"
~string.hmac_sha256b('data','key')
~string.hmac_sha1b('data')
~string.hmac_sha1b()
string.hmac_sha1()	false | "bad argument #1 to '?' (string expected, got nil)"
string.md5('abc')	true | "900150983cd24fb0d6963f7d28e17f72"
~string.md5b('abc')
~string.md5b()
~string.sha1b('abc')
string.sha1('abc')	true | "a9993e364706816aba3e25717850c26c9cd0d89d"
string.sha256('abc')	true | "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
~string.sha256b('abc')
string.sha256()	false | "bad argument #1 to '?' (string expected, got nil)"
~string.sha256b()
string.pad_end('abc', 10)	true | "abc       "
string.pad_end('abc', 10, '12')	true | "abc1212121"
string.pad_end('abc', 2)	true | "abc"
string.pad_end('abc', 10, '')	true | "abc"
string.pad_end('abc')	false | "bad argument #2(length) to 'string.pad_end' (integer expected, got no value)"
string.pad_end()	false | "bad argument #1(src) to 'string.pad_end' (string expected, got no value)"
string.pad_end('abc', '6')	true | "abc   "
string.pad_end('abc', -1)	true | "abc"
string.pad_end('abc', 5.5)	false | "bad argument #2(length) to 'string.pad_end' (integer expected, got float)"
string.pad_start('abc', 10)	true | "       abc"
string.pad_start('abc', 10, '12')	true | "1212121abc"
string.pad_start('abc', 2, 'x')	true | "abc"
string.pad_start('abc', 10, '')	true | "abc"
string.pad_start('你', 6, '好')	true | "好你"
string.pad_start('abc', 6, 0)	true | "000abc"
string.lpad('abc', 10, '12')	true | "1212121abc"
string.lpad('abc', 2)	true | "abc"
string.lpad('abc', 10, '')	true | "abc"
string.rpad('abc', 10, '12')	true | "abc1212121"
~string.qr_encode('abc')
~string.qr_encode('abc', {})
~string.qr_encode()
utils.qr_encode == string.qr_encode	true | true
string.split('a,b,c', ',')	true | {1="a", 2="b", 3="c"}
string.split('a,b,,c,', ',')	true | {1="a", 2="b", 3="", 4="c", 5=""}
string.split(',a', ',')	true | {1="", 2="a"}
string.split('', ',')	true | {1=""}
string.split('abc', '')	false | "c:1: bad argument #2 to 'split' (separator cannot be empty)"
string.split('a b  c')	false | "c:1: bad argument #2 to 'split' (string expected, got no value)"
string.split('a||b||c', '||')	true | {1="a", 2="b", 3="c"}
string.split('a.b.c', '.')	true | {1="a", 2="b", 3="c"}
string.split('abc', 'x')	true | {1="abc"}
string.split()	false | "c:1: bad argument #1 to 'split' (string expected, got no value)"
string.split('a,b', ',', 1)	true | {1="a"} | "b"
string.split('1,2', ',')	true | {1="1", 2="2"}
string.split(12, ',')	true | {1="12"}
string.trim('  a b \t\n')	true | "a b"
string.trim('')	true | ""
string.trim()	false | "c:1: bad argument #1 to 'trim' (string expected, got no value)"
string.trim(' \xc2\xa0a')	true | " a"
string.trim('xxaxx','x')	true | "xxaxx"
string.ltrim('  a  ')	true | "a  "
string.rtrim('  a  ')	true | "  a"
string.atrim(' a b c ')	true | "abc"
string.atrim()	false | "c:1: bad argument #1 to 'atrim' (string expected, got no value)"
string.ltrim('xxa','x')	true | "xxa"
string.starts_with('hello','he')	true | true
string.starts_with('hello','')	true | true
string.starts_with('hello','lo',4)	true | true
string.starts_with('hello')	false | "bad argument #2(prefix) to 'string.starts_with' (string expected, got no value)"
string.starts_with()	false | "bad argument #1(src) to 'string.starts_with' (string expected, got no value)"
string.starts_with('hello','he',1)	true | true
string.starts_with('hello','he',2)	true | false
string.starts_with('hello','lo',-2)	true | false
string.ends_with('hello','lo')	true | true
string.ends_with('hello','')	true | true
string.ends_with('hello','he',2)	true | true
string.ends_with('hello')	false | "bad argument #2(suffix) to 'string.ends_with' (string expected, got no value)"
string.ends_with('hello','lo',99)	true | true
string.encode_uri('http://a.b/c d?e=f&g=你#x')	true | "http://a.b/c%20d?e=f&g=%E4%BD%A0#x"
string.encode_uri_component('http://a.b/c d?e=f&g=你#x\'()*!~')	true | "http%3A%2F%2Fa.b%2Fc%20d%3Fe%3Df%26g%3D%E4%BD%A0%23x'()*!~"
string.encode_uri()	false | "bad argument #1(src) to 'string.encoder' (string expected, got no value)"
string.encode_uri(12)	true | "12"
string.decode_uri('%E4%BD%A0%2F%3F%20a+b')	true | "你%2F%3F a+b"
string.decode_uri_component('%E4%BD%A0%2F%3F%20a+b')	true | "你/? a+b"
string.decode_uri_component('%zz%4')	true | "%zz%4"
string.strip_utf8_bom('\xef\xbb\xbfabc')	true | "abc"
string.strip_utf8_bom('abc')	true | "abc"
string.strip_utf8_bom()	false | "bad argument #1(src) to 'string.strip_utf8_bom' (string expected, got no value)"
~string.random('abc', 0)
~#string.random()
~#string.random('abc')
~#string.random('abc', 10)
~#string.random('你好', 5, 3)
~string.random(5)
~string.random('', 5)
~string.random('a', 5, 2)
~string.random('a', -5)
~string.random('a', '3')
string.compare_version('1.2.3','1.2.4')	true | -1
string.compare_version('1.10','1.9')	true | 1
string.compare_version('1.0','1')	true | 0
string.compare_version('1.0.0','1.0')	true | 0
string.compare_version('1.0a','1.0b')	true | 0
string.compare_version('','')	true | 0
~string.compare_version('1')
~string.compare_version()
string.compare_version('2.0','10.0')	true | -1
~string.from_gbk(5)
string.format('%d', 3.0)	true | "3"
string.format('%d', 3.5)	false | "c:1: bad argument #2 to 'format' (number has no integer representation)"
string.format('%d', '3')	true | "3"
string.format('%s', 1e15)	true | "1e+15"
string.format('%s %s', 1e100, 2^53)	true | "1e+100 9.007199254741e+15"
string.format('%q', 1/3)	true | "\"0.33333333333333\""
string.format('%5.2f|%x|%X|%o|%e|%g|%a', 3.14159, 255, 255, 8, 1.5, 1e20, 1)	true | " 3.14|ff|FF|10|1.500000e+00|1e+20|0x1p+0"
string.format('%i', 42)	true | "42"
string.format('%s')	false | "c:1: bad argument #2 to 'format' (no value)"
~string.format('%y', 1)
string.format('%.3s', 'abcdef')	true | "abc"
string.format('%s', nil)	true | "nil"
string.format('%s', {}) ~= nil	true | true
string.format('%-10s|', 'a')	true | "a         |"
string.format('%c%c', 65, 66)	true | "AB"
~string.format('%p', 'x')
tostring(3.0)	true | "3.0"
tostring(-0.0)	true | "-0.0"
tostring(1e15)	true | "1e+15"
tostring(2^63)	true | "9.2233720368548e+18"
tostring(10/2)	true | "5.0"
10//3	true | 3
10.0//3	true | f3.0
7 % -3	true | -2
-7 % 3	true | 2
1/0	true | finf
-1/0	true | f-inf
0/0 ~= 0/0	true | true
'10' + 5	true | f15.0
'10' + '5'	true | f15.0
'3.0' + 1	true | f4.0
'0x10' + 0	true | f16.0
10 .. 20	true | "1020"
1.5 .. ''	true | "1.5"
2^31	true | f2147483648.0
1 << 31	true | 2147483648
1 << 63	true | -9223372036854775808
1 << 64	true | 0
'1' << 2	true | 4
'a' + 1	false | "c:1: attempt to perform arithmetic on a string value"
1 < '2'	false | "c:1: attempt to compare number with string"
tonumber('  12  ')	true | 12
tonumber('12a')	true | nil
tonumber('0x1p4')	true | f16.0
tonumber('1e1')	true | f10.0
tonumber('10', 2)	true | 2
tonumber('zz', 36)	true | 1295
tonumber('8', 8)	true | nil
tonumber('')	true | nil
tonumber(nil)	true | nil
tonumber()	false | "c:1: bad argument #1 to 'tonumber' (value expected)"
tonumber('１')	true | nil
math.floor(3.7)	true | 3
math.floor(-3.7)	true | -4
math.floor(1e100)	true | f1e+100
math.ceil(3.2)	true | 4
math.max(1, 2.5)	true | f2.5
math.max()	false | "c:1: bad argument #1 to 'max' (value expected)"
math.abs(math.mininteger)	true | -9223372036854775808
math.fmod(7, 3)	true | 1
math.fmod(-7, 3)	true | -1
math.fmod(1, 0)	false | "c:1: bad argument #2 to 'fmod' (zero)"
math.pow(2, 3)	true | f8.0
math.pow(2)	false | "c:1: bad argument #2 to 'pow' (number expected, got no value)"
math.log(8, 2)	true | f3.0
math.log(100, 10)	true | f2.0
math.log10(1000)	true | f3.0
math.atan2(1, 1)	true | f0.78539816339745
math.atan2(1)	true | f0.78539816339745
math.atan2(-1, -1)	true | f-2.3561944901923
math.atan(1, 1)	true | f0.78539816339745
math.atan(1)	true | f0.78539816339745
math.ldexp(1, 4)	true | f16.0
math.frexp(8)	true | f0.5 | 4
math.cosh(1)	true | f1.5430806348152
math.tointeger(3.0)	true | 3
math.tointeger('3')	true | 3
math.tointeger(3.5)	true | nil
math.tointeger({})	true | nil
~math.random(0) ~= nil
~math.random(5, 1)
~math.random(1.5)
~math.randomseed(42)
math.type(1), math.type(1.0), math.type('1')	true | "integer" | "float" | nil
math.ult(1, -1)	true | true
#table.pack(table.unpack({1, nil, 3}, 1, 3))	true | 3
table.unpack({1, 2}, 1, 1e8)	false | "c:1: too many results to unpack"
table.concat({1, 2.5, 'a'}, '-')	true | "1-2.5-a"
table.concat({1, {}, 3})	false | "c:1: invalid value (table) at index 2 in table for 'concat'"
table.concat({}, 'x')	true | ""
table.insert({1,2}, 5, 3)	false | "c:1: bad argument #2 to 'insert' (position out of bounds)"
table.remove({})	true | nil
table.remove({1,2,3}, 1)	true | 1
~table.remove({1,2,3}, 7)
utf8.char(20320, 22909)	true | "你好"
utf8.len('你好a')	true | 3
utf8.len('\xff')	true | nil | 1
utf8.codepoint('你', 1)	true | 20320
utf8.offset('你好', 2)	true | 4
~utf8.len('\u{7FFFFFFF}')
select('#')	true | 0
select(-1, 1, 2)	true | 2
select(0)	false | "c:1: bad argument #1 to 'select' (index out of range)"
string.rep('ab', 3, '-')	true | "ab-ab-ab"
('x'):rep(-1)	true | ""
('abc'):sub(-2)	true | "bc"
('abc'):byte(1, -1)	true | 97 | 98 | 99
('abc'):find('b', 1, true)	true | 2 | 2
('a.b'):gsub('%.', '%%')	true | "a%b" | 1
('abc'):gsub('', '-')	true | "-a-b-c-" | 4
('hello world'):gsub('o', {o='0'})	true | "hell0 w0rld" | 2
('abc'):gsub('b', '%2')	false | "c:1: invalid capture index %2"
('abc'):gsub('b', '%')	false | "c:1: invalid use of '%' in replacement string"
('k=v'):match('(%w+)=(%w+)')	true | "k" | "v"
('abc'):match('()b()')	true | 2 | 3
('x'):bad()	false | "c:1: attempt to call a nil value (method 'bad')"
#string.dump(function() end) > 0	true | true
string.pack('<i4', 100)	true | "d\0\0\0"
string.unpack('<i4', '\100\0\0\0')	true | 100 | 5
os.time({year=2020, month=1, day=1, hour=0})	true | 1577811600
os.time({year=2020, month=13, day=1, hour=0})	true | 1609434000
~os.time({year=2020})
os.time({year='2020', month='1', day='1.0'})	true | 1577854800
~os.date('%Y-%m-%d', 0)
~os.date('!%c', 0)
~os.date('!%x %X %p %A %B %j %U %w %y %Z %%', 0)
~os.date('*t', 0)
~os.date('!*t', 3600)
~os.date('%Ez', 0)
~os.date('%Q', 0)
~os.date('%', 0)
~type(os.clock())
os.difftime(5, 3)	true | f2.0
os.difftime(5)	false | "c:1: bad argument #2 to 'difftime' (number expected, got no value)"
~os.getenv('HOME')
~os.getenv('PATH')
~os.getenv('NOPE')
~os.getenv()
]====])
block('json', env {}, [====[
json.encode({})	true | "{}"
json.encode({1,2,3})	true | "[1,2,3]"
json.encode({a=1})	true | "{\"a\":1}"
json.encode({1,2,nil,4})	true | "[1,2,null,4]"
json.encode({[1]=1,[3]=3})	true | "[1,null,3]"
json.encode({[1]=1,[100]=3})	true | nil | "Cannot serialise table: excessively sparse array"
~json.encode({[1]=1,a=2})
json.encode({[1.5]=1})	true | "{\"1.5\":1}"
json.encode({[-1]=1})	true | "{\"-1\":1}"
json.encode({[0]=1})	true | "{\"0\":1}"
json.encode({[true]=1})	true | nil | "Cannot serialise boolean: table key must be a number or string"
json.encode(1)	true | "1"
json.encode(1.0)	true | "1"
json.encode(1.5)	true | "1.5"
json.encode(0.1)	true | "0.1"
json.encode(1/3)	true | "0.33333333333333"
json.encode(1e20)	true | "1e+20"
json.encode(2^53)	true | "9.007199254741e+15"
json.encode(9007199254740993)	true | "9007199254740993"
json.encode(math.maxinteger)	true | "9223372036854775807"
json.encode(1e300)	true | "1e+300"
json.encode(0/0)	true | nil | "Cannot serialise number: must not be NaN or Infinity"
json.encode(1/0)	true | nil | "Cannot serialise number: must not be NaN or Infinity"
json.encode('a/b"c\\\n\t\1\127你')	true | "\"a\\/b\\\"c\\\\\\n\\t\\u0001\\u007f你\""
~json.encode('\xff')
json.encode(nil)	true | "null"
~json.encode()
json.encode(true)	true | "true"
json.encode(json.null)	true | "null"
json.encode({a=json.null})	true | "{\"a\":null}"
json.encode(function() end)	true | nil | "Cannot serialise function: type not supported"
json.encode({function() end})	true | nil | "Cannot serialise function: type not supported"
json.encode({a=print})	true | nil | "Cannot serialise function: type not supported"
~json.encode({}, {})
~json.encode({a={b={c=1}}}, true)
~json.encode({1,{2}}, 1)
json.encode(json.empty_array)	true | "[]"
json.encode({a=json.empty_array})	true | "{\"a\":[]}"
json.encode(setmetatable({}, json.array_mt))	true | "[]"
json.encode(setmetatable({}, json.empty_array_mt))	true | "[]"
json.encode(setmetatable({1,nil,3}, json.array_mt))	true | "[1,null,3]"
json.encode(setmetatable({a=1}, json.array_mt))	true | "[]"
json.encode(setmetatable({a=1}, json.empty_array_mt))	true | "[]"
json.encode(json.decode('[]'))	true | "[]"
json.encode(json.decode('{"a":[]}'))	true | "{\"a\":[]}"
json.decode('{"a":1,"b":[1,2,{"c":null}],"d":1.0,"e":1e2,"f":"\\u4f60\\n"}')	true | {a=1, b={1=1, 2=2, 3={c=userdata: 0x0}}, d=f1.0, e=f100.0, f="你\n"}
json.decode('{"a":null}').a == json.null	true | true
json.decode('{"a":null}', true)	true | {a=userdata: 0x0}
json.decode('null') == json.null	true | true
json.decode('')	true | nil | "Expected value but found T_END at character 1"
json.decode('{')	true | nil | "Expected object key string but found T_END at character 2"
json.decode('{"a":1,}')	true | nil | "Expected object key string but found T_OBJ_END at character 8"
json.decode('[1,2,]')	true | nil | "Expected value but found T_ARR_END at character 6"
json.decode("{'a':1}")	true | nil | "Expected object key string but found invalid token at character 2"
json.decode('nul')	true | nil | "Expected value but found invalid token at character 1"
json.decode('12 34')	true | nil | "Expected the end but found T_INTEGER at character 4"
json.decode('"a')	true | nil | "Expected value but found unexpected end of string at character 3"
json.decode('[1] x')	true | nil | "Expected the end but found invalid token at character 5"
json.decode('01')	true | 1
json.decode('-')	true | nil | "Expected value but found invalid number at character 1"
json.decode('0x10')	true | f16.0
json.decode('1.')	true | f1.0
json.decode('NaN')	true | fnan
json.decode('Infinity')	true | finf
json.decode('9223372036854775807')	true | 9223372036854775807
json.decode('9223372036854775808')	true | 9223372036854775807
json.decode('123456789012')	true | 123456789012
json.decode('1.5e3')	true | f1500.0
json.decode()	false | "bad argument #1(json) to 'json.decode' (string expected, got no value)"
json.decode(nil)	false | "bad argument #1(json) to 'json.decode' (string expected, got nil)"
json.decode(12)	true | 12
json.decode({})	false | "bad argument #1(json) to 'json.decode' (string expected, got table)"
json.decode('"\\ud83d\\ude00"')	true | "😀"
json.decode('"\\ud83d"')	true | nil | "Expected value but found invalid unicode escape code at character 2"
json.decode('"\\x"')	true | nil | "Expected value but found invalid escape code at character 2"
json.decode('"\t"')	true | "\9"
json.decode('/* c */ [1]')	true | nil | "Expected value but found invalid token at character 1"
json.decode('[1] // c')	true | nil | "Expected the end but found invalid token at character 5"
json.decode(' [1] ')	true | {1=1}
json.decode('\xef\xbb\xbf[1]')	true | {1=1}
json.decode('[[1],[2]]')	true | {1={1=1}, 2={1=2}}
json.decode(('['):rep(1001)..(']'):rep(1001))	true | nil | "Found too many nested data structures (1001) at character 1001"
json.decode(('['):rep(1000)..(']'):rep(1000)) ~= nil	true | true
select('#', json.decode('{'))	true | 2
json.decode_allow_comment()	true | false
json.decode_allow_comment(true)	true | true
json.decode('/* c */ [1] // d')	true | {1=1}
json.decode_allow_comment(false)	true | false
json.decode_array_with_array_mt()	true | true
json.decode_array_with_array_mt(true)	true | true
getmetatable(json.decode('[]')) == json.array_mt	true | true
json.encode(json.decode('{"a":[]}'))	true | "{\"a\":[]}"
json.decode_array_with_array_mt(false)	true | false
json.encode_empty_table_as_object()	true | true
json.encode_empty_table_as_object(false)	true | false
json.encode({})	true | "[]"
json.encode({a={}})	true | "{\"a\":[]}"
json.encode_empty_table_as_object(true)	true | true
json.encode({})	true | "{}"
json.encode_escape_forward_slash()	true | true
json.encode_escape_forward_slash(false)	true | false
json.encode('a/b')	true | "\"a/b\""
json.encode_escape_forward_slash(true)	true | true
~json.encode_indent()
~json.encode_indent('  ')
~json.encode({a={1,2,{b=1}},c={}})
~json.encode({})
~json.encode({1,2})
~json.encode_indent('')
~json.encode({a={1,2}})
~json.encode_indent(2)
~json.encode_skip_unsupported_value_types()
~json.encode_skip_unsupported_value_types(true)
~json.encode({a=print,b=1})
~json.encode({1,print,3})
~json.encode(print)
~json.encode_skip_unsupported_value_types(false)
~json.encode_number_precision()
~json.encode_number_precision(3)
~json.encode(3.14159)
~json.encode_number_precision(14)
~json.encode_number_precision(99)
~json.encode_invalid_numbers()
~json.encode_invalid_numbers(true)
~json.encode(0/0)
~json.encode({1/0,-1/0})
~json.encode_invalid_numbers('null')
~json.encode(0/0)
~json.encode_invalid_numbers(false)
~json.encode_max_depth()
~json.encode_max_depth(2)
~json.encode({{{1}}})
~json.encode_max_depth(1000)
~json.decode_max_depth()
~json.decode_max_depth(1)
~json.decode('[[1]]')
~json.decode_max_depth(1000)
~json.decode_invalid_numbers()
~json.decode_invalid_numbers(false)
~json.decode('NaN')
~json.decode_invalid_numbers(true)
~json.encode_sparse_array()
~json.encode_sparse_array(true)
~json.encode({[1]=1,[100]=3})
~json.encode_sparse_array(false, 2, 10)
~json.encode_keep_buffer()
~json.encode_keep_buffer(false)
~json.encode_keep_buffer(true)
~json.new()
~json.new().encode({})
~json.new() == json
~require('cjson') == json
~require('cjson').encode({})
~require('cjson').decode('{')
~require('cjson').decode('[1]')
~require('cjson').decode('{"a":null}')
~require('cjson').encode(print)
~require('cjson')._NAME, require('cjson')._VERSION
~require('cjson.safe').decode('{')
~require('cjson.safe').encode(print)
~require('cjson.safe').encode({[1.5]=1})
~require('cjson.safe')._NAME
~require('cjson.safe').decode()
~require('cjson.safe').null == json.null
~tostring(json.null)
~json.null == nil
~json(1)
~json.encode({1,2,3}, 'x')
~json.encode({1}, 2, 3)
~local t = {} t.t = t return json.encode(t)
~local t = {b=1,a=2,c=3} return json.encode(t)
~#json.encode({b=1,a=2,c=3})
~json.encode({['a b']=1,['你']=2,['']=3})
~json.encode({12, '12', 12.0, -0.0})
~json.encode(1e15)
~json.encode(1e14)
~json.encode(123456789.123)
~json.encode(2^31)
~json.encode(-5)
~json.encode({a=1, [1]='x', [2]='y'})
]====])
block('json options', env {}, [====[
json.encode_indent('  ')	true | "  "
~json.encode({a={1,2,{b=1}},c={}})	true | "{\n  \"c\": {},\n  \"a\": [\n    1,\n    2,\n    {\n      \"b\": 1\n    }\n  ]\n}"
json.encode({})	true | "{}"
json.encode({1,2})	true | "[\n  1,\n  2\n]"
json.encode_indent('')	true | ""
json.encode({a={1,2}})	true | "{\"a\":[1,2]}"
json.encode_skip_unsupported_value_types(true)	true | true
~json.encode({a=print,b=1})
~json.encode({1,print,3})
json.encode_skip_unsupported_value_types(false)	true | false
json.encode_number_precision(3)	true | 3
json.encode(3.14159)	true | "3.14"
json.encode_number_precision(14)	true | 14
json.encode_invalid_numbers(true)	true | true
json.encode(0/0)	true | "NaN"
json.encode({1/0,-1/0})	true | "[Infinity,-Infinity]"
json.encode_invalid_numbers('null')	true | "null"
json.encode(0/0)	true | "null"
json.encode_invalid_numbers(false)	true | false
json.encode_sparse_array(true)	true | true | 2 | 10
~json.encode({[1]=1,[100]=3})
json.encode_sparse_array(false, 2, 10)	true | false | 2 | 10
require('cjson') == json	true | false
require('cjson').encode({})	true | "{}"
require('cjson').decode('{')	false | "c:1: Expected object key string but found T_END at character 2"
require('cjson').decode('[1]')	true | {1=1}
require('cjson').encode(print)	false | "c:1: Cannot serialise function: type not supported"
require('cjson')._NAME, require('cjson')._VERSION	true | "cjson" | "2.1.0.11"
require('cjson.safe').decode('{')	true | nil | "Expected object key string but found T_END at character 2"
require('cjson.safe').encode(print)	true | nil | "Cannot serialise function: type not supported"
require('cjson.safe').encode({[1.5]=1})	true | "{\"1.5\":1}"
require('cjson.safe').null == json.null	true | true
tostring(json.null)	true | "userdata: 0x0"
~local t = {b=1,a=2,c=3} return json.encode(t)
~json.encode({['a b']=1,['你']=2,['']=3})
json.encode({12, '12', 12.0, -0.0})	true | "[12,\"12\",12,-0]"
json.encode(1e15)	true | "1e+15"
json.encode(1e14)	true | "1e+14"
json.encode(123456789.123)	true | "123456789.123"
json.encode(2^31)	true | "2147483648"
json.encode({1.1, 100000000000000, 1e-7})	true | "[1.1,100000000000000,1e-07]"
getmetatable(json)	true | nil
json.empty_array == json.null	true | false
]====])
block('files', env { D = D .. 't' }, [====[
file.writes(D, 'line1\nline2\r\nline3')	true | true
file.writes(D)	false | "bad argument #2(data) to 'file.writes' (string expected, got no value)"
file.writes()	false | "bad argument #1(file_name) to 'file.writes' (string expected, got no value)"
file.writes(D, 12)	true | true
file.reads(D)	true | "12"
file.writes(D, 'line1\nline2\r\nline3')	true | true
file.reads(D)	true | "line1\nline2\13\nline3"
file.reads(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory"
~file.reads('/var/mobile')
file.reads()	false | "bad argument #1(file_name) to 'file.reads' (string expected, got no value)"
file.reads(D, 'r')	true | "line1\nline2\13\nline3"
file.appends(D, '\nline4')	true | true
file.appends(D)	false | "bad argument #2(data) to 'file.appends' (string expected, got no value)"
file.appends(D..'2', 'x')	true | true
file.appends('/nonexist/x', 'x')	true | false | "/nonexist/x: No such file or directory"
file.writes('/nonexist/x', 'x')	true | false | "/nonexist/x: No such file or directory"
file.writes(D, 'a', 'b')	true | true
file.writes(D, nil)	false | "bad argument #2(data) to 'file.writes' (string expected, got nil)"
file.reads(D)	true | "a"
file.writes(D, 'line1\nline2\r\nline3\nline4')	true | true
file.exists(D)	true | "file"
~file.exists('/var/mobile')
file.exists(D..'none')	true | false | "cannot obtain information from file 'DIRnone': No such file or directory"
file.exists()	false | "bad argument #1(file_name) to 'file.exists' (string expected, got no value)"
file.exists('')	true | false | "cannot obtain information from file '': No such file or directory"
file.is_file(D)	true | true
~file.is_file('/var/mobile')
file.is_file(D..'none')	true | false
file.is_file()	false | "bad argument #1(path) to 'file.is_file' (string expected, got no value)"
~file.is_dir('/var/mobile')
file.is_dir(D)	true | false
file.is_dir(D..'none')	true | false
file.is_dir()	false | "bad argument #1(path) to 'file.is_dir' (string expected, got no value)"
file.link(D, D..'link')	true | true
file.link(D, D..'link', true)	true | nil | "File exists" | 17
file.is_symlink(D..'link')	true | false
file.is_symlink(D)	true | false
file.is_symlink(D..'none')	true | false
file.is_file(D..'link')	true | true
file.exists(D..'link')	true | "file"
file.is_readable(D)	true | true
file.is_readable(D..'none')	true | false
file.is_readable()	false | "bad argument #1(path) to 'file.is_readable' (string expected, got no value)"
file.is_writable(D)	true | true
file.is_writable(D..'none')	true | false
file.is_writable('/')	true | false
file.is_executable(D)	true | false
~file.is_executable('/usr/lib/dyld')
~file.is_executable('/var/mobile')
file.is_deletable(D)	true | true
file.is_deletable(D..'none')	true | true
file.is_deletable('/')	true | false
~file.is_deletable('/var/mobile')
file.size(D)	true | 24
file.size(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory"
~file.size('/var/mobile')
file.size()	false | "bad argument #1(file_name) to 'file.size' (string expected, got no value)"
file.line_count(D)	true | 4
file.line_count(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory"
file.get_lines(D)	true | {1="line1", 2="line2", 3="line3", 4="line4"}
file.get_lines(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory"
file.get_line(D, 1)	true | "line1"
file.get_line(D, 2)	true | "line2"
file.get_line(D, 4)	true | "line4"
file.get_line(D, 5)	true | ""
file.get_line(D, 0)	true | ""
file.get_line(D, -1)	true | "line4"
file.get_line(D, 'a')	false | "bad argument #2(line_number) to 'file.get_line' (integer expected, got string)"
file.get_line(D)	false | "bad argument #2(line_number) to 'file.get_line' (integer expected, got no value)"
file.set_line(D, 2, 'LINE2')	true | true
file.reads(D)	true | "line1\13\nLINE2\13\nline3\13\nline4"
file.set_line(D, 10, 'X')	true | true
file.set_line(D, 0, 'X')	true | true
file.set_line(D, -1, 'last')	true | true
file.reads(D)	true | "line1\13\nLINE2\13\nline3\13\nline4\13\n\13\n\13\n\13\n\13\n\13\nX\13\nlast"
file.insert_line(D, 1, 'first')	true | true
file.insert_line(D, 99, 'end')	true | true
file.insert_line(D, 0, 'zero')	true | true
file.insert_line(D, -1, 'neg')	true | true
file.reads(D)	true | "first\13\nline1\13\nLINE2\13\nline3\13\nline4\13\n\13\n\13\n\13\n\13\n\13\nX\13\nlast\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\nend\13\nneg\13\nzero"
file.remove_line(D, 1)	true | true | "first"
file.remove_line(D, 99)	true | true | "neg"
file.remove_line(D, -1)	true | true | "zero"
file.reads(D)	true | "line1\13\nLINE2\13\nline3\13\nline4\13\n\13\n\13\n\13\n\13\n\13\nX\13\nlast\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\n\13\nend"
file.set_lines(D, {'a','b','c'})	true | true
file.reads(D)	true | "a\13\nb\13\nc"
file.set_lines(D, 'x')	false | "bad argument #2(lines) to 'file.set_lines' (table expected, got string)"
file.set_lines(D, {1,2})	true | true
file.reads(D)	true | "1\13\n2"
file.set_lines(D, {})	true | true
file.reads(D)	true | ""
file.line_count(D)	true | 0
file.insert_lines(D, 1, {'p','q'})	true | true
file.reads(D)	true | "p\13\nq"
file.insert_lines(D, 3, {'r'})	true | true
file.reads(D)	true | "p\13\nq\13\nr"
file.insert_lines(D)	false | "bad argument #2(line_number) to 'file.insert_lines' (integer expected, got no value)"
file.md5(D)	true | "6c946262f96dd85cf52edb789aba0c38"
file.sha1(D)	true | "bf19a48b77a87184ef8927ec0905be879a5dabb4"
file.sha256(D)	true | "4ef3747d4dceb373f28578e8d5c9dbc316cd274c7280108614d3d75f8106a8f3"
file.sha512(D)	true | "d862b356b0b85dedfb272ac5416e56c59ac950146706c3fb334b28c24a558973550d2f51cc2e9efe9203124eebcc5fc14caf3a854681615a7bfc06b694fba608"
file.crc32(D)	true | 412461082
file.md5(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory"
file.crc32(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory"
file.md5()	false | "bad argument #1(file_name) to 'file.md5' (string expected, got no value)"
file.touch(D)	true | true
file.touch(D, 1000)	true | true
file.attrs(D, 'modification')	true | 1000
file.touch(D, 1000, 2000)	true | true
file.attrs(D, 'modification')	true | 2000
file.touch(D..'none')	true | nil | "No such file or directory" | 2
file.attrs(D, 'size')	true | 7
~file.attrs(D, 'nope')
file.attrs(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory" | 2
~file.attrs('/var/mobile', 'mode')
file.lattrs(D..'link', 'mode')	true | "file"
file.lattrs(D..'link').target	true | nil
file.mkdir_p(D..'dir/a/b')	true | true
file.mkdir_p(D..'dir/a/b')	true | true
~file.mkdir_p(D)
file.mkdir_p()	false | "bad argument #1(path) to 'file.mkdir_p' (string expected, got no value)"
file.writes(D..'dir/f1', '1')	true | true
file.writes(D..'dir/.hid', '1')	true | true
~file.list(D..'dir')
file.list(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory"
file.list(D)	true | nil | "Not a directory"
file.list()	false | "bad argument #1(dir_name) to 'file.list' (string.table expected, got no value)"
file.copy(D, D..'dir/c')	true | true
file.copy(D, D..'dir/c')	true | false | "Target exists"
file.copy(D..'none', D..'dir/c')	true | false | "Target exists"
file.copy(D)	false | "bad argument #2(dst_path) to 'file.copy' (string expected, got no value)"
file.copy(D..'dir', D..'dir2')	true | true
~file.list(D..'dir2')
file.move(D..'dir2', D..'dir3')	true | true
file.exists(D..'dir2')	true | false | "cannot obtain information from file 'DIRdir2': No such file or directory"
file.move(D..'none', D..'dir3')	true | false | "Target exists"
file.move(D, D..'dir3')	true | false | "Target exists"
file.exists(D)	true | "file"
file.remove(D..'dir3')	true | true
~file.remove(D..'dir3')
file.remove()	false | "bad argument #1(path) to 'file.remove' (string expected, got no value)"
~file.remove('')
~file.find(D..'dir/*')
~file.find(D..'none*')
~file.find()
~file.path.find(D..'dir/*')
~file.currentdir()
~file.chdir(D..'dir')
~file.currentdir()
~file.exists('f1')
~file.chdir(D..'none')
~file.chdir('/')
~file.zip(D..'dir', D..'z.zip')
~file.unzip(D..'z.zip', D..'dirz')
~file.list(D..'dirz')
~file.unzip(D..'none', D..'dirz')
~file.remove(D..'dirz')
~file.remove(D..'z.zip')
~file(D)
~getmetatable(file).__call ~= nil
~file(D..'dir/f1')
~file == require('file_manager')
~file_manager == file
~file_manager.reads == file.reads
~file.path == file_manager.path
~file.remove(D..'dir')
~file.remove(D)
~file.remove(D..'2')
~file.remove(D..'link')
~file_manager_is_readable('/var/mobile')
~file_manager_is_readable('/nonexist')
~file_manager_is_readable()
~file_manager_is_writable('/var/mobile')
~file_manager_is_executable('/var/mobile')
~file_manager_is_deletable('/var/mobile')
~file_manager_mkdir_p(D..'fm/a')
~file_manager_mkdir_p(D..'fm/a')
~file_manager_mkdir_p()
~file_manager_mkdir_p(D..'fm/x', 501, 501)
~file_manager_mkdir_p('/nonexist-ro/x')
~file.writes(D..'fm/f','1')
~file_manager_copy(D..'fm/f', D..'fm/g')
~file_manager_copy(D..'fm/f', D..'fm/g')
~file_manager_copy(D..'fm/none', D..'fm/g2')
~file_manager_copy()
~file_manager_copy(D..'fm/f')
~file_manager_move(D..'fm/g', D..'fm/h')
~file_manager_move(D..'fm/none', D..'fm/h2')
~file_manager_move(D..'fm/f', D..'fm/h')
~file_manager_move()
~file_manager_zip(D..'fm', D..'z2.zip')
~file_manager_unzip(D..'z2.zip', D..'fm2')
~file.list(D..'fm2')
~file_manager_zip()
~file_manager_unzip()
~file_manager_unzip(D..'none', D..'fm3')
~file_manager_remove(D..'fm')
~file_manager_remove(D..'fm')
~file_manager_remove(D..'fm2')
~file_manager_remove(D..'z2.zip')
~file_manager_remove()
~file.list(D:match('(.*)/'))
]====])
io.open(D .. 'l', 'w'):write('hello'):close()
block('lfs and bit32', env { D = D .. 'l', lfs = require 'lfs' }, [====[
~lfs.attributes(D)
lfs.attributes(D, 'size')	true | 5
lfs.attributes(D, 'mode')	true | "file"
~lfs.attributes(D, 'permissions')
lfs.attributes(D, 'nope')	false | "c:1: invalid attribute name 'nope'"
lfs.attributes(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory" | 2
lfs.attributes(D..'none', 'mode')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory" | 2
lfs.attributes()	false | "c:1: bad argument #1 to 'attributes' (string expected, got no value)"
lfs.attributes(D, {}).size	true | 5
lfs.attributes('/dev/null', 'mode')	true | "char device"
~lfs.symlinkattributes(D)
lfs.symlinkattributes(D..'none')	true | nil | "cannot obtain information from file 'DIRnone': No such file or directory" | 2
~lfs.symlinkattributes('/var')
~lfs.symlinkattributes('/var', 'target')
lfs.touch(D)	true | true
lfs.touch(D, 100, 200)	true | true
lfs.attributes(D, 'access'), lfs.attributes(D, 'modification')	true | 100 | 200
lfs.touch(D..'none')	true | nil | "No such file or directory" | 2
lfs.touch(D, 5)	true | true
lfs.mkdir(D..'dir')	true | true
lfs.mkdir(D..'dir')	true | nil | "File exists" | 17
lfs.mkdir('/nonexist/a')	true | nil | "No such file or directory" | 2
lfs.rmdir(D..'dir')	true | true
lfs.rmdir(D..'dir')	true | nil | "No such file or directory" | 2
~lfs.rmdir('/var/mobile')
lfs.link(D, D..'l1')	true | true
lfs.link(D, D..'l1')	true | nil | "File exists" | 17
lfs.link(D, D..'l2', true)	true | true
lfs.symlinkattributes(D..'l2', 'mode')	true | "link"
lfs.symlinkattributes(D..'l2').target	true | "DIR"
lfs.attributes(D..'l1','nlink')	true | 2
os.remove(D..'l1'), os.remove(D..'l2')	true | true | true
~lfs.currentdir()
~lfs.chdir('/var')
~lfs.currentdir()
lfs.chdir('/nonexist')	true | nil | "Unable to change working directory to '/nonexist'\nNo such file or directory\n"
lfs.chdir('/')	true | true
~type(lfs.dir('/var/mobile'))
lfs.dir('/nonexist')	false | "c:1: cannot open /nonexist: No such file or directory"
lfs.dir()	false | "c:1: bad argument #1 to 'dir' (string expected, got no value)"
~select('#', lfs.dir('/var'))
lfs.setmode(io.stdout, 'binary')	true | true | "binary"
lfs.setmode(io.stdout, 'text')	true | true | "binary"
lfs.setmode(io.stdout, 'x')	false | "c:1: bad argument #2 to 'setmode' (invalid option 'x')"
lfs.setmode()	false | "c:1: bad argument #1 to 'setmode' (FILE* expected, got no value)"
local f = io.open(D, 'r+') local a, b, c = lfs.lock(f, 'w') local x, y = lfs.unlock(f) f:close() return a, b, c, x, y	true | true | nil | nil | true | nil
local f = io.open(D, 'r') local a, b, c = lfs.lock(f, 'w') local x, y = lfs.unlock(f) f:close() return a, b, c, x, y	true | nil | "Bad file descriptor" | nil | true | nil
local f = io.open(D, 'r') local a, b, c = lfs.lock(f, 'r', 0, 2) local x, y = lfs.unlock(f, 0, 2) f:close() return a, b, c, x, y	true | true | nil | nil | true | nil
local f = io.open(D, 'r') return lfs.lock(f, 'z')	false | "c:1: lock: invalid mode"
lfs.lock()	false | "c:1: bad argument #1 to 'lock' (FILE* expected, got no value)"
lfs.lock(1, 'r')	false | "c:1: bad argument #1 to 'lock' (FILE* expected, got number)"
local f = io.open(D) f:close() return lfs.lock(f, 'r')	false | "c:1: lock: closed file"
~lfs.lock_dir('/var/mobile/Media/1ferver/log')
~local l = lfs.lock_dir('/var/mobile/Media/1ferver/log') print(l, l.free, getmetatable(l).__name) local a, b = lfs.lock_dir('/var/mobile/Media/1ferver/log', 0) local c = l:free() return a, b, c, l:free()
~lfs.symlinkattributes('/var/mobile/Media/1ferver/log/lockfile.lfs')
~lfs.lock_dir('/nonexist')
os.remove(D)	true | true
bit32.arshift(-8, 1)	true | 4294967292
~bit32.arshift(0x80000000, 4)
bit32.band()	true | 4294967295
bit32.band(0xff, 0x0f)	true | 15
bit32.bnot(0)	true | 4294967295
bit32.bnot(-1)	true | 0
bit32.bor(1, 2, 4)	true | 7
bit32.btest(1, 2)	true | false
bit32.bxor(1, 3)	true | 2
bit32.extract(0xff00, 8, 4)	true | 15
bit32.extract(0xff00, 8)	true | 1
bit32.extract(1, 32)	false | "c:1: trying to access non-existent bits"
bit32.extract(1, 30, 5)	false | "c:1: trying to access non-existent bits"
~bit32.lrotate(0x80000001, 1)
bit32.lrotate(1, -1)	true | 2147483648
bit32.lshift(1, 31)	true | 2147483648
bit32.lshift(1, 32)	true | 0
bit32.lshift(1, -1)	true | 0
bit32.replace(0, 5, 4, 4)	true | 80
bit32.replace(0, 5, 4)	true | 16
bit32.rrotate(1, 1)	true | 2147483648
bit32.rshift(-1, 4)	true | 268435455
bit32.rshift(256, -1)	true | 512
bit32.band(1.5, 1)	false | "c:1: bad argument #1 to 'band' (number has no integer representation)"
bit32.band(2^32, 1)	true | 0
bit32.band(2^40+5, 0xff)	true | 5
bit32.band('5', 1)	true | 1
bit32.band('a', 1)	false | "c:1: bad argument #1 to 'band' (number expected, got string)"
bit32.band(-1)	true | 4294967295
bit32.lshift(1)	false | "c:1: bad argument #2 to 'lshift' (number expected, got no value)"
math.type(bit32.band(1.0, 1))	true | "integer"
~bit32.rol
~bit32.ror
require('bit32') == bit32	true | true
~require('websocket.bit')
]====])
block('processes', env {}, [====[
~sys.getuid()
sys.getpgid(0) == sys.getpid()	true | false
sys.mode_to_permstr(0)	true | "---------"
sys.mode_to_permstr(493)	true | "rwxr-xr-x"
sys.mode_to_permstr(tonumber('4755', 8))	true | "rwsr-xr-x"
sys.mode_to_permstr(tonumber('1777', 8))	true | "rwxrwxrwt"
sys.mode_to_permstr(tonumber('6644', 8))	true | "rwSr-Sr--"
sys.mode_to_permstr(tonumber('100644', 8))	true | "rw-r--r--"
sys.mode_to_permstr(tonumber('040755', 8))	true | "rwxr-xr-x"
sys.permstr_to_mode('rwxr-xr-x')	true | 493
sys.permstr_to_mode('---------')	true | 0
sys.permstr_to_mode('rwsr-sr-t')	true | 4077
sys.permstr_to_mode('rwSr-Sr-T')	true | 4004
sys.permstr_to_mode('drwxr-xr-x')	false | "c:1: bad argument #1 to 'permstr_to_mode' (invalid mode: `drwxr-xr-x` length is not 9 or 4)"
sys.permstr_to_mode('755')	true | 493
sys.permstr_to_mode('rwx')	false | "c:1: bad argument #1 to 'permstr_to_mode' (invalid mode: `rwx` contains invalid character 'r' at position 1)"
~sys.time_of_day()
~sys.time()
~sys.mtime()
~sys.realpath('/var')
~sys.realpath('/nonexist')
sys.msleep(1)	true
sys.sleep(0.01)	true
os.execute('true')	true | true | "exit" | 0
os.execute('false')	true | false | "exit" | 1
os.execute('exit 3')	true | false | "exit" | 3
~io.popen('id'):read('a')
local f = io.popen('echo a; echo b; exit 5') local t = {} for l in f:lines() do t[#t+1] = l end return t, f:close()	true | {1="a", 2="b"} | nil | "exit" | 5
tostring(io.popen('true'))	true | "file (0xP)"
io.type(io.popen('true'))	true | "file"
local f = io.popen('true') f:close() return io.type(f), tostring(f)	true | "closed file" | "file (closed)"
io.popen('echo err >&2; echo out'):read('a')	true | "out\n"
~io.popen('echo $0; pwd'):read('a')
os.run('echo hi; exit 3')	true | false | "exit" | 3 | "hi\n" | ""
os.run('echo hi')	true | true | "exit" | 0 | "hi\n" | ""
os.run('echo err >&2; echo out')	true | true | "exit" | 0 | "out\n" | "err\n"
os.run('true')	true | true | "exit" | 0 | "" | ""
os.run('echo', 'a', 'b')	false | "bad argument #2 to '?' (opt.number expected, got string)"
~get_exe_path()
~get_exe_dir()
type(get_environ())	true | "table"
~type(get_exe_environ())
type(get_environ()) == 'table' and get_environ().HOME	true | nil
type(get_environ()) == 'table' and type(get_environ()[1])	true | "string"
~mach_absolute_ms()
~math.type(mach_absolute_time()), math.type(mach_absolute_ms()), math.type(mach_absolute_nano())
type(lua_closure_dump(function() return 1 end))	true | "string"
load(lua_closure_dump(function(a) return a, 7 end))(5)	true | 5 | 7
~local u = 5 return pcall(load(lua_closure_dump(function() return u end)))
maxline_pcall(10, function(...) return ... end, 1, 2)	true | true | 1 | 2
maxline_pcall(10, function() for i = 1, 100 do local x = i end return 'end' end)	true | false | "c:1: too many line (max 10)"
maxline_pcall(1000, function() error('x') end)	true | false | "c:1: x"
]====])
for _, b in ipairs(bad) do sys.log(b) end
assert(#bad == 0, #bad .. ' of ' .. total .. ' results differ from the original:\n' .. (bad[1] or ''))
sys.log(('STD: %d results equal to the original'):format(total))
