"""Run after hb.sh builds hbt. Cases avoid locale-dependent and BSD/GNU-specific formatting."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
runner = root.parent / 'shell.bin/san/hbt'
# Intentional differences (covered in tests/compat/std_shell.lua):
# BSD wc pads single counts to 8 columns and uniq -c pads to 4.
# BSD xargs skips an empty input; GNU invokes the command once.
# stat -f and date -r have different meanings on GNU systems.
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

with tempfile.TemporaryDirectory() as tmp:
    d = Path(tmp)
    src = ['os.setenv("MOC_NO_SHELL","1")', 'os.setenv("PATH","/nonexistent")',
           'local base=file.currentdir()', 'local count=0', 'local errors={}',
           '''local function check(n,cmd,rc,expected)
             local path=base.."/case"..n
             file.mkdir_p(path) assert(lfs.chdir(path))
             local _,_,code,out,err=os.run(cmd)
             if code~=rc or out~=expected then
               count=count+1
               if count<=8 then errors[#errors+1]=(("%s got %d %q expected %d %q %s"):format(cmd,code,out,rc,expected,err)) end
             end
             assert(lfs.chdir(base))
           end''']
    for n, cmd in enumerate(cases):
        folder = d / f'bash{n}'
        folder.mkdir()
        result = subprocess.run(['/bin/bash', '--noprofile', '--norc', '-c', cmd],
                                env={'LC_ALL':'C','PATH':'/usr/bin:/bin'}, cwd=folder,
                                timeout=4, capture_output=True, text=True)
        src.append(f'check({n},{json.dumps(cmd)},{result.returncode},{json.dumps(result.stdout)})')
    src.append('assert(count==0,count.." shell differences\\n"..table.concat(errors,"\\n"))')
    script = d / 'compare.lua'
    script.write_text('\n'.join(src))
    subprocess.run([runner, d, script], check=True, timeout=180,
                   env=dict(os.environ, MOC_NO_SHELL='1'))
    print(f'{len(cases)} comparisons passed')
