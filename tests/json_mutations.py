"""Compare mutated JSON with Python, counting deliberate policy differences."""
import base64
import json
import random
import subprocess
import sys

rng = random.Random(542411)
overflow = lone = total = 0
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
        expected.append(v)
        encoded = base64.b64encode(s.encode()).decode()
        script.append("do local v,e=json.decode(base64.decode('%s'),true) "
                      "sys.log(e and 'INVALID' or json.encode(v)) end" % encoded)
    actual = subprocess.check_output([sys.argv[1]], input='\n'.join(script).encode()).splitlines()
    assert len(actual) == len(expected)
    for b, v in zip(actual, expected):
        assert ('INVALID' if b == b'INVALID' else json.loads(b)) == v, (b, v)
    total += len(actual)
print(f'PASS {total} mutations including {overflow} overflows and {lone} lone surrogates')
