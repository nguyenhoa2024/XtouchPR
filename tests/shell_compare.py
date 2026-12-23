"""Differential tests for the embedded shell. HBT or argv[1] selects the host engine; further arguments choose suites: fixed, programs, random,
or a file with one command line per line."""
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


# Programs of Lua/compat/std_more.lua, several options each.
programs = r"""
printf 'a\tb\n\tc\n  \td\te\n' | expand
printf 'a\tb\n\tc\n  \td\te\n' | expand -t4
printf 'a\tb\n\tc\n  \td\te\n' | expand -i -t 4
printf 'a\tb\tc\td\n' | expand -t 2,6
printf 'a\tb\tc\td\n' | expand -t 2,/5
printf 'a\tb\tc\td\n' | expand -t 2,+5
printf 'a\tb\n' | expand -3
printf 'abc\b\tb\n' | expand
expand -t 0 /dev/null
expand -t 4,2 /dev/null
expand -t x /dev/null
expand nofile
expand -y
printf 'a        b       c\n        d\n    e\n' | unexpand
printf 'a        b       c\n        d\n    e\n' | unexpand -a
printf 'a        b       c\n        d\n    e\n' | unexpand -t4
printf 'a        b       c\n        d\n    e\n' | unexpand --first-only -t4
printf '   \t x  y    z\n' | unexpand -t 2,6
printf '    a   b\n' | unexpand -4
printf 'a  b   c    d\n' | unexpand -t 3
printf 'the quick brown fox jumps over the lazy dog. it was a sunny day and nobody cared.\nnext line here (with parens) and more words\n' | fmt
printf 'the quick brown fox jumps over the lazy dog. it was a sunny day and nobody cared.\nnext line here (with parens) and more words\n' | fmt -w 20
printf 'the quick brown fox jumps over the lazy dog. it was a sunny day and nobody cared.\nnext line here (with parens) and more words\n' | fmt -30
printf 'one two\n   three four five six seven eight\n   nine\n\n\nten eleven\n' | fmt -w 15
printf 'one two\n   three four five six seven eight\n   nine\n\n\nten eleven\n' | fmt -c -w 15
printf 'one two\n   three four five six seven eight\n   nine\n\n\nten eleven\n' | fmt -t -w 15
printf 'a b c d e f g h i j k l m n o p\nq\n' | fmt -s -w 10
printf '> a b c d e f\n> g h i j\nplain text here\n' | fmt -p '>' -w 12
printf 'a   b.  c    d\n' | fmt -u
printf 'aaaaaaaaaaaaaaaaaaaaaaa b\n' | fmt -w 10
printf 'a b c\n' | fmt -w 3
printf 'x y z' | fmt -w 4
seq 300 | fmt -w 40
seq 1200 | fmt
seq 300 | fmt -g 30
fmt nofile
fmt -w x /dev/null
printf 'a 1\nb 2\nd 4\n' > l; printf 'a x\nc y\nd z\nd w\n' > r; join l r
printf 'a 1\nb 2\nd 4\n' > l; printf 'a x\nc y\nd z\nd w\n' > r; join -a1 -a2 -e EMPTY -o 0,1.2,2.2 l r
printf 'a 1\nb 2\nd 4\n' > l; printf 'a x\nc y\nd z\nd w\n' > r; join -v1 l r; join -v2 l r; join -v 1 -v 2 l r
printf 'a:1\nb:2\n' > l; printf '1:x\n2:y\n' > r; join -t: -1 2 -2 1 l r
printf 'A 1\nb 2\n' > l; printf 'a x\nB y\n' | join -i l -
printf 'k v\na 1\n' > l; printf 'k w\na 2\n' > r; join --header l r
printf 'a 1 2\nb 3\n' > l; printf 'a x\nb y z\nc 1\n' > r; join -o auto -a1 -a2 -e - l r
printf 'b 1\na 2\n' > l; printf 'a x\nb y\n' > r; join l r
printf 'b 1\na 2\n' > l; printf 'a x\nb y\n' > r; join --check-order l r
printf 'b 1\na 2\n' > l; printf 'a x\nb y\n' > r; join --nocheck-order l r
printf ' a  1 \nb 2\n' > l; printf 'a x\nb y\n' > r; join l r
join
join x
join x y
join -1 0 x y
join -t ab x y
seq 10 > f; csplit f 4 8; cat xx01
seq 10 > f; csplit f 4; cat xx00
seq 10 > f; csplit -f p -n 3 -s f 5; ls
seq 10 > f; csplit f /3/ /7/; cat xx00 xx02
seq 10 > f; csplit f /3/+1 %7% ; cat xx01
seq 10 > f; csplit f '/[05]/' '{*}'; ls
seq 10 > f; csplit f 3 '{2}'; ls
seq 10 > f; csplit f 3 '{9}'; ls
seq 10 > f; csplit -k f 3 '{9}'; ls
seq 10 > f; csplit f 20; ls
seq 10 > f; csplit f /x/; ls
seq 10 > f; csplit -z f 1 5; ls
seq 10 > f; csplit --suppress-matched f 3; cat xx01
seq 10 > f; csplit -b '%03x.txt' f 3; ls
seq 10 > f; csplit f /9/-2; cat xx01
seq 10 | csplit - 5
csplit f
csplit nofile 2
seq 5 > f; csplit f 3 2
printf 'a b b c c d\n' | tsort
printf 'a b\nc d\nb d\na c\n' | tsort
printf 'a b\nb a\n' | tsort
printf 'a b b c c a x y\n' | tsort
printf 'a b c\n' | tsort
printf 'e e f g a f z a\n' | tsort
tsort nofile
shuf -i 5-5
shuf -e x
shuf -n0 -i 1-3
seq 5 | shuf | sort
shuf -i 1-9 | sort
shuf -i 1-9 -n 4 | wc -l
seq 3 | shuf -r -n 7 | wc -l
seq 4 | shuf -o out; sort out
shuf -i 5-1
shuf -i 1-3 x
shuf -n x
shuf -r -n1 /dev/null
shuf a b
numfmt --to=iec 1024 2048000 999 1536 10240
numfmt --to=si 1000 999999 1500 9999
numfmt --to=iec-i 4096 1
numfmt --from=iec 1K 2M 1.5G
numfmt --from=si 1K 2.5M
numfmt --from=auto 1K 1Ki
numfmt --from=iec-i 1Ki
numfmt --from=iec-i 1K
numfmt --to=iec --round=down 1999
numfmt --to=iec --round=nearest 1999 1100
numfmt --to=iec --suffix=B 2048
numfmt --padding=10 123
numfmt --padding=-10 123 | tr ' ' .
numfmt --format '%.2f' 3.14159
numfmt --format '<%8.1f>' 3.14159
numfmt --format '%08.2f' --to=iec 5000
numfmt 1K
numfmt abc
numfmt --invalid=ignore abc 12
numfmt --invalid=warn abc 12
numfmt --invalid=fail abc 12
printf 'a 1000 x\nb 2000000 y\n' | numfmt --field 2 --to=si
printf 'a,1000,2000\n' | numfmt -d, --field 2- --to=si
printf 'h 1\nx 2000\n' | numfmt --header --field 2 --to=iec
numfmt --to-unit=1000 5000 5500
numfmt --from-unit=1024 4
numfmt 007 1.50 -5
numfmt --to=foo 1
numfmt --from=iec 1Kx
factor 1 2 12 97 1001 1048576 600851475143
factor 9223372036854775807 4611686014132420609
factor 1000000007 1000000016000000063
factor x 6
echo 10 11 | factor
factor 0 +7
printf 'abc' | sum
printf 'abc' | sum -s
seq 1000 > f; sum f; sum -s f; sum f f; sum -r -s f
sum nofile
printf abc | b2sum
seq 100 > f; b2sum f; b2sum -l 256 f; b2sum -l 128 --tag f
seq 100 > f; b2sum f > s; b2sum -c s
b2sum -l 7 /dev/null
printf abc | md5sum; printf abc | sha1sum; printf abc | sha224sum; printf abc | sha256sum; printf abc | sha384sum; printf abc | sha512sum
printf abc > f; sha256sum f; sha256sum -b f; sha256sum --tag f; sha256sum -z f | tr '\0' .
printf abc > f; sha512sum f > s; sha512sum -c s; sha512sum -c --quiet s; sha512sum --status -c s; echo $?
printf abc > f; sha224sum f > s; printf abd > f; sha224sum -c s
printf abc > f; md5sum f > s; rm f; md5sum -c s
printf abc > f; md5sum f > s; echo junk >> s; md5sum -c s
printf abc > f; md5sum f > s; echo junk >> s; md5sum -c --strict -w s
printf abc > f; sha1sum --tag f > s; sha1sum -c s
printf abc > f; sha1sum f > s; echo 'a9993e364706816aba3e25717850c26c9cd0d89d  gone' >> s; sha1sum -c --ignore-missing s
echo junk > s; sha256sum -c s
sha256sum nofile
sha384sum --status f
printf abc > 'a\b'; md5sum 'a\b'
printf 'abc' | base32
printf 'hello world' | base32 | base32 -d
seq 100 | base32 | tail -2
seq 100 | base32 -w 0
seq 30 | base32 -w 20
printf 'MFRG\nG===' | base32 -d
printf 'MF*RGG===' | base32 -d -i
printf 'MF*RGG===' | base32 -d
printf 'MFRGG' | base32 -d
printf 'MFRGG=' | base32 -d
printf 'MZXW6===MZXW6===' | base32 -d
base32 -w x /dev/null
base32 a b
base32 nofile
printf 'a?>b~' | basenc --base64; printf 'a?>b~' | basenc --base64url; printf 'a?>b~' | basenc --base32hex; printf 'a?>b~' | basenc --base16
printf 'ab' | basenc --base2msbf; printf 'ab' | basenc --base2lsbf; printf 'abcd' | basenc --z85
printf 'abcd' | basenc --z85 | basenc --z85 -d
printf 'ab' | basenc --base2lsbf | basenc --base2lsbf -d
printf 'abc' | basenc --z85
printf 'YWI=' | basenc --base64 -d
printf 'YWI' | basenc --base64 -d
printf 'YWJj!' | basenc --base64 -d
printf '6162' | basenc --base16 -d
basenc /dev/null
printf abcdefgh > f; dd if=f bs=2 skip=1 count=2 status=none
printf abcdefgh > f; dd if=f of=g bs=3 status=noxfer; cat g
printf abcdefgh | dd bs=5 count=1 status=noxfer
printf abcdefgh | dd ibs=3 obs=2 status=noxfer
printf abcdefgh > f; printf XY | dd of=f bs=1 seek=2 conv=notrunc status=none; cat f
printf abcdefgh > f; printf XY | dd of=f bs=1 seek=2 status=none; cat f
printf abcdefgh > f; printf XY | dd of=f seek=1 bs=4 status=none; xxd -p f
printf 'aBc' | dd conv=ucase status=none; printf 'aBc' | dd conv=lcase status=none; printf 'abcde' | dd conv=swab status=none
printf abc | dd bs=5 conv=sync status=noxfer | xxd -p
dd if=/dev/zero bs=1K count=3 status=noxfer | wc -c
dd if=/dev/zero of=z bs=1M count=2 status=noxfer; wc -c < z
printf abcdefgh | dd bs=1 skip=2 count=3 status=none
printf abcdefgh | dd iflag=skip_bytes,count_bytes skip=3 count=2 status=none
dd if=nofile
dd foo=1
dd bs=x
dd conv=foo
dd if=f of=g conv=nocreat
printf x > f; printf y | dd of=f conv=excl
printf abcdef > f; truncate -s 3 f; cat f
printf abcdef > f; truncate -s +2 f; wc -c < f; truncate -s -5 f; cat f
printf abcdef > f; truncate -s '<4' f; wc -c < f; truncate -s '>10' f; wc -c < f; truncate -s %4 f; wc -c < f; truncate -s /5 f; wc -c < f
truncate -s 1K new; wc -c < new
truncate -c -s 1K new; ls
seq 5 > f; truncate -r f g; wc -c < g
truncate f
truncate -s 1
truncate -s x f
seq 9 > f; shred -n1 f; wc -c < f
seq 9 > f; shred -u -n1 f; ls
printf abc > f; shred -n 0 -z -x f; xxd -p f
shred nofile
shred
printf abc > f; link f g; cat g
link f
link
link nofile g
touch f; link f f
printf abc > f; unlink f; ls
unlink nofile
unlink a b
mkfifo p; test -p p && echo yes; ls
mkfifo -m 600 p; stat -c %a p
touch p; mkfifo p
mkfifo
mknod p p; test -p p && echo yes
mknod p x
mknod p p 1 2
mknod
touch f; chgrp $(id -g) f; echo $?
touch f; chgrp nosuchgroup f
chgrp $(id -g) nofile
chgrp
chgrp x
pathchk a/b; echo $?
pathchk -p 'a b'
pathchk -p aaaaaaaaaaaaaaaaaaaaaaaa
pathchk -P -- -a
pathchk ''
pathchk --portability a/bcd.txt; echo $?
pathchk
x=$(tempfile -d . -p ab -s .txt); test -f "$x" && echo ok; stat -c %a "$x"
tempfile -n ./name; ls
tempfile -d . -m 644 > o; stat -c %a $(cat o)
printf 'a\nb\nc\nd\n' > o; printf 'a\nB\nc\nd\n' > m; printf 'a\nb\nc\nD\n' > y; diff3 m o y
printf 'a\nb\nc\nd\n' > o; printf 'a\nB\nc\nd\n' > m; printf 'a\nb\nc\nD\n' > y; diff3 -m m o y
printf 'a\nb\nc\nd\n' > o; printf 'a\nB\nc\nd\n' > m; printf 'a\nX\nc\nd\n' > y; diff3 m o y
printf 'a\nb\nc\nd\n' > o; printf 'a\nB\nc\nd\n' > m; printf 'a\nX\nc\nd\n' > y; diff3 -m m o y; echo $?
printf 'a\nb\nc\nd\n' > o; printf 'a\nB\nc\nd\n' > m; printf 'a\nX\nc\nd\n' > y; diff3 -m -L one -L two -L three m o y
printf 'a\nb\nc\nd\n' > o; printf 'a\nb\nc\nd\ne\n' > m; printf 'b\nc\nd\n' > y; diff3 m o y; diff3 -e m o y; diff3 -m m o y
printf 'a\nb\n' > o; printf 'a\nB\n' > m; printf 'a\nB\n' > y; diff3 m o y; diff3 -m m o y; diff3 -e m o y
printf '1\n2\n3\n4\n5\n6\n' > o; printf '1\n3\n4\nx\n5\n6\n' > m; printf '1\n2\n3\n4\n5\n7\n' > y; diff3 m o y; diff3 -m m o y; diff3 -e m o y
diff3 a b
diff3 a b c
printf 'a\nb\nc\n' > f; printf 'a\nx\nc\nd\n' > g; sdiff f g
printf 'a\nb\nc\n' > f; printf 'a\nx\nc\nd\n' > g; sdiff -w 40 f g; sdiff -s -w 40 f g; sdiff -l -w 40 f g
printf 'a\tb\nb\nc\n' > f; printf 'a\tb\nc\nd\n' > g; sdiff -w 30 f g; sdiff -t -w 30 f g
printf 'a\nb' > f; printf 'a\nc\n' > g; sdiff -w 30 f g
printf 'A\nb\n' > f; printf 'a\nb\n' > g; sdiff -i -w 30 f g; sdiff f f
seq 20 > f; seq 2 2 30 > g; sdiff -w 40 f g
sdiff f
sdiff f g
mkdir d; printf '#!/bin/sh\necho one $1\n' > d/a; printf '#!/bin/sh\nexit 3\n' > d/b; touch d/c d/x.y; chmod +x d/a d/b d/x.y; run-parts d; run-parts --test d; run-parts --list d; run-parts -a q d
mkdir d; printf '#!/bin/sh\nexit 3\n' > d/a; printf '#!/bin/sh\necho two\n' > d/b; chmod +x d/a d/b; run-parts --exit-on-error d; run-parts --reverse d; run-parts --regex '^b' d; run-parts --report d; run-parts -v d
run-parts nodir
run-parts
seq 3 > f; savelog -q f; ls; savelog -q -t f; ls; gzip -dc f.1.gz
seq 3 > f; savelog -q -l -c 3 f; echo x > f; savelog -q -l -c 3 f; echo y > f; savelog -q -l -c 3 f; ls; cat f.0 f.1
seq 3 > f; savelog -q -n f nofile; ls; savelog -c 1 f
mkdir d; savelog d
touch b a 'c d'; dir; mkdir e; dir e a
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do touch file$i; done; dir
umask; umask 077; umask; umask -S; touch f; stat -c %a f
umask 022; umask g+w; umask; umask u=rwx,go=; umask; umask a+r; umask -S
(umask 077; umask); umask
umask 9
umask 0777; umask; umask 7; umask
umask xyz
X=1 printenv X
export X=5; printenv X; printenv NOSUCH; echo $?
X=1 Y=2 printenv X NOSUCH Y; echo $?
X=1 printenv -0 X | tr '\0' .
printenv -x
arch
arch x
nproc; nproc --all; nproc --ignore=1000; OMP_NUM_THREADS=3 nproc
nproc --ignore=x
nproc x
hostid
getconf PAGESIZE; getconf PAGE_SIZE; getconf _NPROCESSORS_ONLN; getconf _NPROCESSORS_CONF; getconf ARG_MAX; getconf LONG_BIT; getconf CLK_TCK; getconf OPEN_MAX; getconf CHAR_BIT; getconf INT_MAX; getconf INT_MIN; getconf UINT_MAX; getconf ULONG_MAX
getconf PATH; getconf NAME_MAX /; getconf PATH_MAX /; getconf PIPE_BUF .; getconf LINK_MAX .
getconf NOSUCH; getconf NAME_MAX /nofile
getconf
groups | wc -l
groups root
groups nosuchuser
logname extra
who; who -q; users
who -H
tty; echo $?; tty -s; echo $?
tty x
stdbuf -oL echo hi; stdbuf -o0 -e0 sh -c 'exit 4'; echo $?; stdbuf -o 4K echo x
printf 'b\na\n' | stdbuf -i0 sort
stdbuf echo x
stdbuf -oL
stdbuf -ox echo
stdbuf -iL echo
getent passwd root 0; getent group 0; getent passwd nosuchuser; echo $?
getent hosts 127.0.0.1; getent hosts localhost
getent services ssh; getent services 80; getent services 80/tcp; getent protocols tcp
getent nosuch
getent
getopt -o ab:c:: -l long,arg:,opt:: -- -a -b x -cfoo -c --long --arg=1 --arg 2 --opt --opt=3 rest 'a b' "it's"
getopt -o ab: -- -a -b
getopt -o ab: -n me -- -x a -b 1
getopt -o ab: -l long -- --lo --nosuch y
getopt -o ab: -l long -- --long=5
getopt -o a -l arg: -- --arg
getopt -a -o x -l long,lo2: -- -long -lo2=5 -x
getopt -u -o ab: -- -a -b 'x y' z
getopt -q -o a -- -b x
getopt -Q -o a -- -a; echo $?
getopt -T; echo $?
getopt ab: -a -b x z
getopt ab: -a q -b 'x y'
getopt -o +ab: -- -a x -b 1
getopt -o -ab: -- -a x -b 1
getopt -o :a -- -b
getopt -o a -l foo,foobar,food -- --foo --foob --fo
getopt
getopt -s tcsh -o a: -- -a 'x!y'
eval set -- $(getopt -o a:b -- -a 1 -b c); echo "$1|$2|$3|$4|$5"
export TERM=xterm; tput sgr0 | xxd -p; tput setaf 1 | xxd -p; tput bold | xxd -p; tput cup 3 4 | xxd -p; tput clear | xxd -p; tput el | xxd -p; tput colors; tput smul | xxd -p; tput rev | xxd -p
tput -T xterm-256color setaf 1 | xxd -p; tput -T xterm-256color setaf 12 | xxd -p; tput -T xterm-256color setab 123 | xxd -p; tput -T xterm-256color colors
export TERM=xterm; tput nosuchcap
tput -T xterm cols; tput -T xterm lines
export TERM=xterm; tput civis | xxd -p; tput cnorm | xxd -p; tput sc | xxd -p; tput rc | xxd -p; tput smcup | xxd -p; tput rmcup | xxd -p; tput cuu 2 | xxd -p
TERM=xterm clear | xxd -p
dircolors -b; dircolors -c
printf 'DIR 01;34\n.gz 01;31\nEXEC 32\n' > c; dircolors -b c; dircolors -c c
printf 'hello\nworld\n' > a; cp a b; echo more >> b; gzip a; gzip b; zcat a.gz b.gz; zcat a; cat a.gz b.gz | zcat; zcat < b.gz
echo plain > p; zcat p; echo $?; zcat -f p; echo $?; zcat nofile; echo $?
printf 'hello\nworld\n' | gzip > a.gz; head -c 20 a.gz | zcat
printf 'hello\nworld\n' > a; cp a b; echo more >> b; gzip a; gzip b; zgrep hello a.gz; zgrep -n o a.gz b.gz; zgrep -c o a.gz b.gz; zgrep -l more a.gz b.gz; zgrep -h o a.gz b.gz; zgrep x a.gz; echo $?; zgrep -e wor a.gz; zgrep -i HELLO a.gz; zgrep -v hello b.gz
printf 'a.b\naxb\n' | gzip > a.gz; zfgrep a.b a.gz; zegrep 'a(x|y)' a.gz; zgrep hello nofile; echo $?; gzip -dc a.gz | zgrep axb
printf 'hello\nworld\n' > a; cp a b; echo more >> b; gzip a; gzip b; zcmp a.gz a.gz; echo $?; zdiff a.gz b.gz; echo $?; zdiff a.gz a.gz; echo $?
printf 'x\n' > a; gzip -c a > a.gz; zcmp a.gz; echo $?; zdiff a.gz a; echo $?
echo x | gzip > zz; echo x > c; zforce zz c; ls
printf 'hello\n' | gzip | funzip
printf '\037\235\220\141\304\214\011\005\000' > f.Z; uncompress -c f.Z; echo $?
echo hi | gzip > f.gz; uncompress f.gz; ls; cat f
printf 'hello\n' | gzip > a.gz; zless a.gz; zmore a.gz
echo /Td6WFoAAATm1rRGAgAhARYAAAB0L+WjAQAKYWIKY2QKYWJhYgoAALoV3KRx070iAAEjC8Ib/QkftvN9AQAAAAAEWVo= | base64 -d > f.xz; xzcat f.xz; xz -t f.xz; echo $?; unxz -k f.xz; ls; unxz f.xz; unxz -f f.xz; ls; cat f
seq 100 > f; xz f; ls; xz -d f.xz; tail -1 f; xz -k f; xz f; xzcat f.xz f.xz | wc -l; cat f.xz f.xz | xz -dc | wc -l
seq 100 > f; lzma f; ls; lzcat f.lzma | tail -1; unlzma f.lzma; ls
echo plain > c; xzcat c; unxz c; xz -t c; xzcat nofile; mkdir d; xz d; xzcat -f c
printf 'abc' > f; openssl md5 f; openssl sha256 f; openssl dgst f; openssl dgst -sha1 f; openssl dgst -sha256 -r f; openssl dgst -md5 -c f; openssl dgst -sha512 -binary f | xxd -p; openssl md5 f f
printf abc | openssl md5; printf abc | openssl sha1; printf abc | openssl sha256; printf abc | openssl dgst -sha256; printf abc | openssl dgst -sha384; printf abc | openssl dgst; printf abc | openssl sha512 -r
printf abc > f; openssl dgst -sha1 -hmac key f; openssl dgst -sha256 -hmac key f; openssl sha256 -hmac key f; openssl md5 -hmac key f; printf abc | openssl dgst -sha256 -hmac key; printf abc | openssl sha1 -hmac key; printf abc | openssl dgst -sha256 -hmac key -binary | openssl base64
printf abc > f; openssl dgst -sha256 -mac HMAC -macopt hexkey:6b6579 f; openssl dgst -sha256 -mac HMAC -macopt key:key f
printf abc | openssl base64; seq 40 | openssl base64; seq 40 | openssl base64 -A; echo; seq 40 | openssl base64 | openssl base64 -d; printf YWJj | openssl base64 -d -A; printf 'YWJj\n' | openssl enc -d -base64; seq 40 | openssl enc -base64 -A | openssl enc -d -base64 -A | tail -1
printf 'hello world' > f; for m in 128 192 256; do openssl enc -aes-$m-cbc -K 000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f -iv 000102030405060708090a0b0c0d0e0f -a -in f 2>/dev/null; done
printf 'hello world' | openssl enc -aes-128-ecb -K 000102030405060708090a0b0c0d0e0f -a; printf 'hello world' | openssl aes-128-cbc -K 000102030405060708090a0b0c0d0e0f -iv 00000000000000000000000000000001 | xxd -p; printf 'hello world' | openssl enc -aes-128-ctr -K 000102030405060708090a0b0c0d0e0f -iv 00000000000000000000000000000001 -a
printf 'hello world12345' | openssl enc -aes-128-cbc -nopad -K 000102030405060708090a0b0c0d0e0f -iv 00 -a
printf 'hello world' | openssl enc -aes-256-cbc -k secret -S 0011223344556677 -a; printf 'hello world' | openssl enc -aes-256-cbc -k secret -S 0011223344556677 -md md5 -a; printf 'hello world' | openssl enc -aes-256-cbc -pass pass:secret -S 0011223344556677 -pbkdf2 -iter 100 -a; printf 'hello world' | openssl enc -aes-128-cbc -k secret -nosalt -a
printf 'hello world' | openssl enc -aes-256-cbc -k secret -S 0011223344556677 -P; printf 'hello world' | openssl enc -aes-128-ecb -k secret -S 0011223344556677 -P -pbkdf2
printf 'U2FsdGVkX18AESIzRFVmd1NaTRIsNGcnOBB0ivqhvd0=\n' | openssl enc -d -aes-256-cbc -a -k nothing 2>/dev/null; echo $?
for i in 1 2 3; do seq 500 | openssl enc -aes-256-cbc -pbkdf2 -pass pass:x | openssl enc -d -aes-256-cbc -pbkdf2 -pass pass:x | tail -1; done; X=pw; export X; echo hi | openssl enc -aes-128-cbc -pbkdf2 -pass env:X -a | openssl enc -d -a -aes-128-cbc -pbkdf2 -k pw
openssl rand 16 | wc -c; openssl rand -hex 8 | wc -c; openssl rand -base64 12 | wc -c; openssl rand -hex 0; openssl rand x
openssl nosuch; openssl enc -aes-128-cbc -K 00112233445566778899aabbccddeeff < /dev/null; openssl enc -k; openssl enc -aes-128-cbc -K zz -iv 00 < /dev/null
seq 7 > f; for o in -t '-t -n' '-t -3' '-t -a -3' '-t -2 -n' '-t -d' '-t -o4' '-t -n:3' '-t -N5 -n' '-t -3 -s,' '-t -2 -w30' '-t -2 -S::' '-T -5'; do pr $o f; done
seq 7 > f; printf 'hello\nworld\n' > g; pr -m -t f g; pr -m -t -w 40 g f; pr -mts, g f; pr -m -t -J g f; pr -n -m -t g f
seq 130 | pr -h title -D x; seq 30 | pr -l 20 -h t -D x | cat; seq 30 | pr -3 -l 15 -h t -D x; seq 5 | pr -l 10; seq 100 | pr +2 -h t -D x
printf 'a\tb\n' | pr -t -e; printf 'a\tb\n' | pr -t -e4; printf 'a       b\n' | pr -t -i; printf 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\nb\n' | pr -t -2; printf 'long line of text here\n' | pr -t -W 10; seq 20 | pr -t -4 -l 3
pr nofile; pr -x
printf 'the quick brown fox\njumps over the lazy dog\n' | ptx
printf 'the quick brown fox jumps. over the Lazy dog and the cat\n' | ptx -f -w 40
printf 'k1 one two\nk2 three four\n' > f; ptx -r f; ptx -A f; ptx -R -A f; ptx -g 1 -w 50 -F '..' f
printf 'one two one three\n' > f; printf 'one\n' > i; ptx -i i f; ptx -o i f
printf 'ba  \n' | unexpand -a -t 3,+4
numfmt --from=iec-i 1024; numfmt 5.
numfmt --padding=8 --format='%010.3f' 1.5
getopt -a -o ab: -l long -- -x -a
printf 'd\nc\n' > f; csplit f 2 /c/; cat xx01 xx02
printf 'a\nb\na\nb\nc\n' > f; printf 'b\na\nc\nb\n' > g; sdiff -w 40 f g; sdiff -w 40 g f
printf 'x\ty\nc\nb\nd\na\nx\ty\nc\ne' > o; printf 'x\ty\nc\nx\ty\na\n' > m; printf 'd\na\nc\na\nc\n' > y; diff3 m o y; diff3 -e m o y; diff3 -A m o y; diff3 -m m o y; diff3 -E -m m o y; diff3 -x m o y; diff3 -3 m o y; diff3 -X -m m o y
printf 'c\n.x\nc\n' > o; printf 'c\nd\nc\n' > m; printf 'c\n.x\n.y\nc\n' > y; diff3 -e m o y; diff3 -A m o y
printf '\n' > f; dd if=f conv=sync conv=swab bs=6 status=noxfer | xxd -p; dd if=f skip=2 status=none
printf '    3.5\tx,\nab\tc\n' > f; pr -t -2 f; pr -t -m f f
printf '    d. ccc 3.5 d. 12 d. bb longerword d.\nZed\tg)\te?\tZed\tbb\tg)\tthe  ' | ptx -w 40
seq 80 > f; truncate -s +1b f; truncate -s 2k f; wc -c < f; truncate -s 1m f; wc -c < f
printf abc > f; printf '900150983cd24fb0d6963f7d28e17f72 f\n900150983cd24fb0d6963f7d28e17f72  f\n' | md5sum -c
umask -wxr; umask 244; umask -; umask
mkfifo -m a-rx,=wxr,u-rx p; stat -c %a p
echo H4sIAAAAAAAC/6tQqOTiKs8vykmBklwVQJGM1JycfC4ohRBA8KFqoRREHMJBqEFThGILhASpAgAJ5DsugQ== | base64 -d > a.gz; zcat a.gz; echo $?; zgrep -c l a.gz; echo $?; funzip < a.gz; echo $?
echo H4sIAAAAAAAC/8tIzcnJ5yrPL8pJ4cpAYlcoVKLwUTiYJEQWQy+IBSYQEjj1cgEAn5ys+osAanVuaw== | base64 -d > a.gz; zcat a.gz; echo $?
printf 'hi\n' | gzip > a.gz; printf 'junk' >> a.gz; zcat a.gz; echo $?; zcat -f a.gz; echo; zgrep -c hi a.gz; printf 'ho\n' | gzip >> a.gz; zcat a.gz; echo $?
echo UEsDBBQAAAAIAMKM6BoAAAAAAgAAAAAAAAAEAAAAZGlyLwMAUEsBAhQAFAAAAAgAwozoGgAAAAACAAAAAAAAAAQAAAAAAAAAAAAAAIABAAAAAGRpci9QSwUGAAAAAAEAAQAyAAAAJAAAAAAA | base64 -d > t.zip; for o in '' -1 -h -t -l -m -T; do zipinfo $o t.zip; done; zipinfo t.zip 'd*'; zipinfo -1 t.zip x
touch 1b19 caZ1 1aYa99X0_Zb_0 Z991Y bZXZ c9b9c _009ZaY 1aYc0ZXbY bYY 9_ca0c_Z1 b1ab_0cZZ 90 Z9 cYYa 0 bX00ZY9bZcY a1ca9Z19baYZ1 b9b190 caXYb Z X1b9 _Z_ 9XZcabXbb_Yb_ b9ZYZ0 _YX00bXZ_9 Y99Y19cb1 X c11_ cYabZY9YYYX9_1 cX9910_aaYbc_c Z9_X9Zcc 9_aa Ycabc9 XZ_1Zba1 1XYXc_90_11 XcY9_; dir
""".strip().split('\n')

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
  err=err:gsub("^/bin/",""):gsub("%s+"," "):gsub("^ ",""):gsub(" $","")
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
            if 'openssl' in cmd:                                         # OpenSSL 3.0.8 of the original: "SHA2-256" everywhere
                result.stdout = re.sub(rb'SHA(?=\d{3}\()', b'SHA2-', result.stdout)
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
        return [(batch[int(p.name[4:])], p.read_text(errors='replace')) for p in sorted(d.glob('fail*'))]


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
    failed = False
    files = [(p, Path(p).read_text().strip('\n').split('\n')) for p in sys.argv[2:] if '/' in p]
    for name, suite in [('fixed', cases), ('programs', programs), ('random', list(generated())), *files]:
        if sys.argv[2:] and name not in sys.argv[2:]:
            continue
        failures = []
        for i in range(0,len(suite),5000):
            failures.extend(compare(suite[i:i+5000]))
        print(name, len(suite), 'differences', len(failures), flush=True)
        for failure in failures[:int(os.getenv('SHOW', 8))]:
            print(failure, flush=True)
        if name != 'random':
            failed = failed or bool(failures)
        elif failures:
            print('Reduced example', shrink(failures[0][0]))
            failed = True
    sys.exit(int(failed))
