"""Differential tests for the embedded shell. HBT or argv[1] selects the host engine."""
import os
from pathlib import Path
import subprocess
import tempfile

import random
import re
import shutil
import shlex
import sys

runner = Path(sys.argv[1] if len(sys.argv)>1 else os.getenv("HBT", "")).resolve()
if not runner.is_file() or not os.access(runner, os.X_OK):
    print("SKIP")
    sys.exit(0)

cases = [
    'printf abc | cksum',
    'printf abc | xxd -p',
    'printf abc | gzip -c | gunzip -c',
    'printf abc | shasum -a 256',
    'read -r x <<< "one two"; echo "$x"',
    'f() { local v=inner; echo "$v"; }; v=outer; f; echo "$v"',
    'trap \'echo $?\' EXIT; exit 7',
    'set -- "a b" x; printf "<%s>\\n" "$@"',
    'sh -c \'echo "$0:$1:$2"\' cmd one two',
    'echo a{b,c} {3..1}',
    'x=banana; echo ${x//a/z} ${x:2:3}',
    'i=1; while ((i<4)); do echo $i; ((i++)); done',
    'x=abc; [[ $x == a* && $x =~ ^ab ]] && echo yes',
    'echo $((x=3)) $((x+=2))',
    'echo "echo sourced" > script; . ./script',
    'eval "echo test"',
    'type -t echo',
    '{ echo hello >&3; } 3>file; cat file',
    'false & wait $!; echo $?',
    'yes hello | cat | tr a-z A-Z | grep HELLO | head -2',
    'seq 8 | grep -B1 -A1 -e 2 -e 6',
    'seq 10 | grep -m2 -E "[135]"',
    'seq 10 | tail -3',
    'seq 5 | tac',
    'seq 4 | paste -sd,',
    'seq 4 | xargs -n2 echo',
    'seq 3 > f; split -l1 f zz; cat zzab',
    'seq 3 > f; cp f g; cmp f g',
    'seq 3 > f; cp f g; comm -12 f g',
    'seq 3 > f; find . -type f -size +1c -exec echo {} +',
    'echo hello > f; tar -czf a.tgz f; tar -tzf a.tgz',
    'printf "a:2\\na:4\\n" | awk -F: \'{n[$1]+=$2} END {print n["a"]}\'',
    'seq 4 | awk -v x=2 \'$1>x {print NR,$1}\'',
    'seq 4 | awk \'BEGIN {s=0} {s+=$1} END {print s}\'',
    'echo xyz | sed -E \'s/(x)(y)/\\2\\1/g\'',
    'printf "a:10\\nb:2\\n" | sort -t: -k2,2n',
    'date -u -d @0 +%Y-%m-%d',

    'f() { local v=$1; echo "$v"; return 5; }; f hello',
    'case abc in a*) echo yes;; esac',
    'cat <<EOF\nhere $((1+1))\nEOF',
    'cat <<A; cat <<B\nx\nA\ny\nB',
    'while IFS=: read -r a b; do echo "$b $a"; done <<EOF\nx:y\na:b\nEOF\n',
    'set -- a b c; shift; echo "$@"',
    'read x <<< world; echo "$x"',
    'x=foo/bar; echo ${x##*/} ${x%/*} ${#x}',
    'yes hello | head -3',
    'echo abc > f; stat -c %s f',
    'touch f; find . -name f -exec basename {} \\;',
    'no_such_command_xyz',
]
for data in ['abc', 'abc 123', 'A:b:c', 'a:a:a', '12:ab:56', 'ABC', '', '  a  b',
             'x.y', 'abcabc', 'a-b', '0', 'aaa', '123456789', 'hello world', 'z:z']:
    for cmd in ['tr a-z A-Z', 'tr -d a', "tr -s ' '", 'cut -c1-3', 'cut -d: -f2',
                'cut -d: -f1,3', 'grep -Eo "[0-9]+"', 'grep -i a', 'grep -v b',
                'grep -F .', 'grep -c a', 'grep -n x', "sed 's/a/Z/g'", "sed -n '1p'",
                "sed '/a/d'", 'base64', 'base64 | base64 -d', 'rev', 'head -1',
                "awk '{print $1}'", "awk -F: '{print NF}'"]:
        cases.append(f"printf '%s\\n' '{data}' | {cmd}")

bash_cases = {cmd for cmd in cases if any(x in cmd for x in
              ('<<<', 'a{b,c}', '//a/', '((', '[[', 'type -t'))}
cases.extend(['echo -e x', "echo 'a\\tb'", 'echo {a,b}', '[ x == y ]',
              'ls /no/such', 'cat < missing', 'echo "abc', 'echo x |',
              'seq -s : -w 8 12', 'true | xargs echo'])
for source in ['seq 12', 'seq 7 -1 1', 'seq -w 15', "printf 'a:b\\na:a\\nb:c\\n'",
               "printf 'x y\\nx z\\n'", "printf 'a\\na\\nb\\n'", 'seq 0 2 20',
               "printf '1:0\\n2:3\\n'", "printf 'ABC\\nabc\\n'", "printf 'a\\n\\nb\\n'"]:
    for transform in ['sort', 'sort -r', 'uniq -c', 'tr a-z A-Z', 'tr -d 1',
                      'cut -c1', 'cut --complement -c2', "sed '2d'", "sed -n '1~2p'",
                      'grep -v b', 'rev', 'tail -3', 'head -4']:
        for sink in ['wc', 'wc -c', 'wc -w', 'wc -l', 'head -1', 'tail -2',
                     'sort -u', 'uniq', 'tr -s " "', 'cat']:
            cases.append(f'{source} | {transform} | {sink}')


def generated():
    rng = random.Random(72189)
    seen = set()
    while len(seen) < 20000:
        value = rng.choice(['a b', '', '1:2', '  x  ', 'abc', 'a/b', 'a-a', 'A B C', '0'])
        words = rng.choices(['"$x"', '$x', '"${x:-z}"', "'$x'", '"a $x"', '"${#x}"',
                             '"${x}z"', '"$x:$x"', '"a b"', '""'], k=rng.randint(1, 4))
        pipes = rng.sample(['cat', 'tr a-z A-Z', 'head -2', 'wc -c', 'grep -v z',
                            'cut -c1-3', 'rev', "sed 's/a/b/g'"], rng.randint(1, 2))
        cmd = f"x={shlex.quote(value)}; printf '<%s>\\n' " + ' '.join(words) + ' | ' + ' | '.join(pipes)
        if cmd not in seen:
            seen.add(cmd)
            yield cmd


def quoted(data):
    return '"' + ''.join(chr(b) if 32 <= b < 127 and b not in (34, 92)
                         else f'\\{b:03d}' for b in data) + '"'


def compare(batch):
    with tempfile.TemporaryDirectory() as tmp:
        d = Path(tmp)
        src = [r'''
os.setenv("MOC_NO_SHELL","1")
os.setenv("PATH","/nonexistent")
local base=file.currentdir()
local function check(n,cmd,rc,expected,stderr)
  local path=base.."/case"..n
  file.mkdir_p(path) assert(lfs.chdir(path))
  local _,_,code,out,err=os.run(cmd)
  assert(lfs.chdir(base))
  err=err:gsub("^/bin/",""):gsub("%s+"," "):gsub(" $","")
  if code~=rc or out~=expected or err~=stderr then
    assert(file.writes(base.."/fail"..n, ("%d %q %q vs %d %q %q"):format(code,out,err,rc,expected,stderr)))
  end
end''']
        for n, cmd in enumerate(batch):
            folder = d / f'ref{n}'
            folder.mkdir()
            bash = cmd in bash_cases
            result = subprocess.run(['/bin/bash' if bash else '/bin/sh', '-c', cmd],
                                    env={'LC_ALL':'C','PATH':'/usr/bin:/bin'}, cwd=folder,
                                    timeout=4, capture_output=True)
            actual = 'bash -c ' + shlex.quote(cmd) if bash else cmd
            err = b' '.join(re.sub(rb'^/bin/', b'', result.stderr).split())
            src.append(f'check({n},{quoted(actual.encode())},{result.returncode},'
                       f'{quoted(result.stdout)},{quoted(err)})')
        scripts = []
        for i in range(1, len(src), 500):
            script = d / f'compare{i}.lua'
            script.write_text('\n'.join([src[0], *src[i:i+500],
                                         f'assert(file.writes(base.."/done{i}", "ok"))']))
            assert script.stat().st_size < 262143
            scripts.append(script)
        result = subprocess.run([engine, d, *scripts], timeout=300, capture_output=True,
                                env=dict(os.environ, MOC_NO_SHELL='1'))
        if result.returncode or b'HANDBOOK OK' not in result.stdout:
            raise RuntimeError(result.stdout[-1000:], result.stderr[-1000:])
        if len(list(d.glob('done*'))) != len(scripts):
            raise RuntimeError('Host skipped one or more batches')
        return [(batch[int(p.name[4:])], p.read_text()) for p in sorted(d.glob('fail*'))]


def shrink(cmd):
    # Remove whole pipeline stages, then individual expansion arguments.
    while True:
        pieces = cmd.split(' | ')
        trials = [' | '.join(pieces[:i]+pieces[i+1:]) for i in range(1,len(pieces))]
        for match in re.finditer(r""" ("[^"]*"|'[^']*'|\$x)""", pieces[0]):
            if match.start() > cmd.index('\\n'):
                trials.append(cmd[:match.start()]+cmd[match.end():])
        failures = compare(trials) if trials else []
        if not failures:
            return cmd
        cmd = failures[0][0]


with tempfile.TemporaryDirectory() as binaries:
    engine = shutil.copy(runner, binaries)
    for name, suite in [('fixed', cases), ('random', list(generated()))]:
        failures = []
        for i in range(0,len(suite),5000):
            failures.extend(compare(suite[i:i+5000]))
        print(name, len(suite), 'differences', len(failures), flush=True)
        for failure in failures[:8]:
            print(failure, flush=True)
        if name == 'fixed':
            failed = bool(failures)
        elif failures:
            print('Reduced example', shrink(failures[0][0]))
            failed = True
    sys.exit(int(failed))
