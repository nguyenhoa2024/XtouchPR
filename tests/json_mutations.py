"""Compare mutated JSON with Python, counting deliberate policy differences."""
import base64
import json
import random
import re
import subprocess
import sys

rng = random.Random(542411)
overflow = lone = total = lenient = 0
def loose(s):
    """The value lua-cjson (the original's library) reads where strict JSON refuses a number: +1, 01, 1., 1e999."""
    out = []
    for i, part in enumerate(re.split(r'("(?:[^"\\\\]|\\\\.)*")', s)):
        out.append(part if i % 2 else re.sub(r'(?<![\w.+-])[+-]?\d+(?:\.\d*)?(?:[eE][+-]?\d+)?(?![\w.])', lambda m: json.dumps(float(m[0]) if re.search('[.eE]', m[0]) else int(m[0])), part))
    try: return json.loads(''.join(out))
    except ValueError: return 'INVALID'
source = json.dumps([{'key': 'abc😀', 'num': 12345678901234}, [None, False, 12.25]])
for _ in range(20):
    script, expected = [], []
    for _ in range(100):
        k = rng.randrange(len(source))
        s = source[:k] + rng.choice(' {}[]":012345 +-e.,truflsn') + source[k+1:]
        try:
            v = json.loads(s)
            json.dumps(v, ensure_ascii=False).encode()
        except UnicodeEncodeError:
            lone += 1
            v = 'INVALID'
        except ValueError:
            v = 'INVALID'
        if 'Infinity' in json.dumps(v):
            overflow += 1
            v = 'INVALID'
        expected.append((v, s))
        encoded = base64.b64encode(s.encode()).decode()
        script.append("do local v,e=json.decode(base64.decode('%s'),true) "
                      "sys.log(e and 'INVALID' or json.encode(v)) end" % encoded)
    actual = subprocess.check_output([sys.argv[1]], input='\n'.join(script).encode()).splitlines()
    assert len(actual) == len(expected)
    for b, (v, s) in zip(actual, expected):
        if v == 'INVALID' and b != b'INVALID':
            v = loose(s); lenient += 1
            if 'Infinity' in json.dumps(v): assert b.startswith(b'nil'), (b, s); continue
        assert ('INVALID' if b == b'INVALID' else json.loads(b)) == v, (b, v, s)
    total += len(actual)
print(f'PASS {total} mutations including {overflow} overflows and {lone} lone surrogates, {lenient} lenient numbers')
