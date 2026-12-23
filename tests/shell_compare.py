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
              'ls missing', 'cat < missing', 'echo "abc', 'echo x |',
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


language = [
    'echo "$(echo "$(printf "%s" hi)")"', 'echo "a`echo ok`b"',
    'x=; echo "${x:-${y:-"two words"}}"', 'echo "${x:=${y:-a}}" "$x"',
    'x=; echo "${x-b}" "${x:+c}" "${x+d}"', 'echo ${missing:?oops}',
    'IFS=:; x=a::b; printf "<%s>\n" $x', 'echo hi > f; set -f; echo *',
    'set -e; false && echo no; ! true; if false; then echo no; fi; echo ok',
    'set -e; false | true; echo ok', 'set -u; echo "$absent"',
    'set -x; echo hi; true', 'f() { for a in a b; do return 3; done; }; f',
    'for a in x y; do for b in z; do echo "$a"; break 2; done; done',
    'for a in x y; do for b in z; do continue 2; done; echo no; done',
    'x=a; echo b | read x; echo "$x"', 'f() { echo a; }; (unset -f f); f',
    'cat <<-EOF\n\tok\n\tEOF\n', "x=y; cat <<'EOF'\n$x\nEOF\n",
    'cat <<EOF | tr a-z A-Z\none\nEOF\n', 'echo hi >|f; cat f',
    "printf '%*.*f %i %u %o %X %c' 6 2 1.5 5 4 9 15 a",
    'echo hi >f; echo ok >g; cat f g', 'echo ab\\\ncd # nothing',
    'echo hello >f; [ f -ef f ] && echo yes', 'echo $((1+2*3))',
    'set -- -ab value; while getopts ab: o; do echo "$o $OPTARG"; done',
    'echo "$(cat <<EOF\nok\nEOF\n)"', 'echo a 3>&1 1>&2 2>&3',
    'echo "echo hi" > f; sh f arg', 'echo ok\n'*300,
]
extra_bash = ['x=Hello; name=x; echo ${!name} ${x^^} ${x,,}',
              'set -o pipefail; false | true', 'x=apple; echo ${x//p/z} ${x:1:2}']
bash_cases.update(extra_bash)
cases.extend(language + extra_bash)
data = "printf 'aa\\nbb\\na2\\ncc\\nend'"
extra_start = len(cases)
for script in ['1~2p','2,+1p','2,~3p','0,/bb/p','/aa/,/cc/!p','/AA/Ip',
               '1h;2G;2p','1H;2x;2p','N;P;D','n;p','N;s/\\n/:/;p',
               's/a/A/gp','s#a#;#2p','s/a/\\U&\\E/gp','y/ab/AB/;p',
               ':x;s/aa/a/;tx;p','s/a/A/;Tend;p;:end','2b;p','2Q7','2q3',
               '2a hello','2i hi','2,3c changed','1,2{p;=;}','l','N;s/^b/B/Mp']:
    cases.append(data+' | sed -n '+shlex.quote(script))
cases.extend(["echo 's/a/A/' > f; echo a | sed -f f", "echo a | sed -e s/a/b/ -e s/b/c/",
              "echo a > f; sed -i.old 's/a/b/' f; cat f f.old",
              "echo a | sed -n 'w f'; cat f", "echo a > f; echo b | sed 'r f'",
              "printf 'a\\0b\\0' | sed -z 's/b/c/'", "echo a > f; echo b > g; sed -s -n '1p' f g",
              "echo a > f; echo a | grep -f f", "printf 'a\\0b\\0' | grep -z a",
              "echo a > f; echo a > g; grep -r --include=f a", "echo a > f; grep -Hc a f",
              "echo ab12 | grep -Po '\\d+'", "echo aa | grep -o '\\(a\\)\\1'"])
for flags in ['-n','-H','-h','-o','-q','-s','-w','-x','-i','-v','-c','-l','-L',
              '-A1','-B1','-C1','-m1','-a','-bo','--color=never','-F','-E']:
    cases.append(data+' | grep '+flags+' a')


def structures():
    r = random.Random(812)
    for _ in range(120):
        body = r.choice(['echo a', 'printf "%s\\n" b', 'echo "$(echo c)"', 'echo d > f; cat f'])
        for _ in range(r.randint(1, 3)):
            body = r.choice(['if true; then %s; fi', 'for i in a b; do %s; done',
                             'case a in a) %s;; esac', '( %s )', '{ %s; } > g; cat g']) % body
        yield r.choice(['set -e; false || ', 'f() { %s; }; f' % body + '; ', 'cat <<EOF\nok\nEOF\n']) + body
        addr = r.choice(['', '1,3', '/a/', '2~2', '/bb/!', '0,/a/'])
        pat = r.choice(['a', '[ab]', '[[:digit:]]', 'a*', '^.', '.$'])
        yield data+' | sed -n '+shlex.quote(addr+'s#'+pat+'#<&>#'+r.choice(['gp','p','2p']))
        pat = r.choice(['(a|bb)', '[abc]', '[[:alpha:]]', '(a|aa)', '^a', 'b$'])+r.choice(['','+','{1,2}'])
        yield data+' | grep '+r.choice(['-Eo','-Ein','-Evc','-Ew'])+' '+shlex.quote(pat)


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

  if code~=rc or out~=expected or err~=stderr then
    assert(file.writes(base.."/fail"..n, ("%d %q %q vs %d %q %q"):format(code,out,err,rc,expected,stderr)))
  end
end''']
        for n, cmd in enumerate(batch):
            folder = d / f'ref{n}'
            folder.mkdir()
            bash = cmd in bash_cases
            result = subprocess.run(['bash' if bash else 'sh', '-c', cmd],
                                    env={'LC_ALL':'C','PATH':'/usr/bin:/bin'}, cwd=folder,
                                    timeout=4, capture_output=True)
            actual = 'bash -c ' + shlex.quote(cmd) if bash else cmd
            err = result.stderr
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
            if match.start() > cmd.find('\\n'):
                trials.append(cmd[:match.start()]+cmd[match.end():])
        failures = compare(trials) if trials else []
        if not failures:
            return cmd
        cmd = failures[0][0]


with tempfile.TemporaryDirectory() as binaries:
    engine = shutil.copy(runner, binaries)
    failed = False
    suites = [('structures', language + extra_bash + cases[extra_start:] + list(structures()))] if '--quick' in sys.argv else [
        ('fixed', cases), ('structures', list(structures())), ('random', list(generated()))]
    for name, suite in suites:
        failures = []
        for i in range(0,len(suite),5000):
            failures.extend(compare(suite[i:i+5000]))
        print(name, len(suite), 'differences', len(failures), flush=True)
        for failure in failures[:8]:
            print(failure, flush=True)
        if name != 'random':
            failed |= bool(failures)
        elif failures:
            print('Reduced example', shrink(failures[0][0]))
            failed = True
    sys.exit(int(failed))
