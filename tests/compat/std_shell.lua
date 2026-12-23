-- The built-in shell of os.execute, os.run and io.popen for systems without one (Lua/compat/std_shell.lua). Everything happens in a folder of this test.
os.setenv('MOC_NO_SHELL', '1')
local D = file.currentdir() .. '/sh' file.mkdir_p(D) lfs.chdir(D)
local n = 0
local function sh(cmd, out, code, err)
  local ok, how, c, o, e = os.run(cmd) n = n + 1
  if o ~= out or c ~= (code or 0) or how ~= 'exit' or ok ~= (c == 0) or (err and not e:find(err, 1, true)) or (not err and e ~= '') then error(('%s\n  output %q\n  wanted %q\n  code %s, wanted %s\n  errors %q'):format(cmd, o, out, c, code or 0, e), 2) end
end
sh('uicache -a', '', 1, 'uicache: ')                                     -- needs root and TrollStore
-- words, quotes, variables
sh('echo hello', 'hello\n') sh('echo a   b', 'a b\n') sh([[echo 'a   b' "c  d" e\ f]], 'a   b c  d e f\n') sh('echo -n x', 'x') sh([[echo -e 'a\tb']], 'a\tb\n') sh('X=1; echo $X ${X}2 "$X" \'$X\'', '1 12 1 $X\n') sh('echo ${NOPE:-dflt} ${NOPE}x', 'dflt x\n')
sh('X="a b"; echo $X; echo "$X"', 'a b\na b\n') sh('echo $(echo in; echo ner)', 'in ner\n') sh('echo "$(echo a; echo b)"', 'a\nb\n') sh('echo `echo old`', 'old\n') sh('echo $((2 + 3 * 4)) $((7 / 2)) $((1 < 2))', '14 3 1\n') sh('N=5; echo $((N + 1))', '6\n') sh('echo a#b # comment', 'a#b\n') sh('A=1 B=2; echo $A$B', '12\n')
sh([[printf '%s-%03d\n' a 5 b 6]], 'a-005\nb-006\n') sh([[echo "a\"b" 'it'"'"'s']], 'a"b it\'s\n') sh('echo a \\\n b', 'a b\n')
-- lists and conditions
sh('true && echo y || echo n', 'y\n') sh('false && echo y || echo n', 'n\n') sh('false; echo $?', '1\n') sh('! false && echo ok', 'ok\n') sh('exit 3', '', 3) sh('(exit 4); echo $?', '4\n') sh('false', '', 1) sh('{ echo a; echo b; } | wc -l', '       2\n')
sh('if [ 1 -lt 2 ]; then echo y; else echo n; fi', 'y\n') sh('if false; then echo 1; elif true; then echo 2; else echo 3; fi', '2\n') sh('for i in a b "c d"; do echo "<$i>"; done', '<a>\n<b>\n<c d>\n') sh('i=0; while [ $i -lt 3 ]; do echo $i; i=$((i+1)); done', '0\n1\n2\n') sh('for i in 1 2 3; do if [ $i = 2 ]; then continue; fi; echo $i; done', '1\n3\n') sh('for i in 1 2 3; do echo $i; break; done', '1\n')
sh('test -d . && test ! -e nofile && [ -n x -a -z "" ] && echo ok', 'ok\n') sh('for i in $(seq 2); do\n echo $i\ndone\n', '1\n2\n')
-- files
sh('mkdir -p a/b && echo one > a/f && echo two >> a/f && cat a/f', 'one\ntwo\n') sh('cp a/f a/g && mv a/g a/b/h && ls a a/b', 'a:\nb\nf\n\na/b:\nh\n') sh('cp -r a c && ls c/b', 'h\n') sh('cp a x', '', 1, 'is a directory') sh('ls nofile', '', 1, 'No such file or directory') sh('touch t1 t2 && echo t*', 't1 t2\n') sh("echo 't*' \"t*\" nomatch*", 't* t* nomatch*\n')
sh('rm t1 t2 && ls t1', '', 1, 'No such file') sh('rm nofile', '', 1, 'No such file') sh('rm -f nofile', '') sh('rm a', '', 1, 'is a directory') sh('rm -rf c && [ ! -e c ] && echo gone', 'gone\n') sh('mkdir a', '', 1, 'File exists') sh('ln -s f a/lk && cat a/lk && ls -l a/lk | grep -c " -> f"', 'one\ntwo\n1\n')
sh('touch zz1; echo "z"* [ab] "[ab]" \\*; rm zz1', 'zz1 a [ab] *\n')
sh('chmod 600 a/f && ls -l a/f | cut -c1-10 2>/dev/null || true', '-rw-------\n') sh('chmod +x a/f && [ -x a/f ] && echo x', 'x\n') sh('cd a && pwd', D .. '/a\n') sh('pwd', D .. '\n') sh('cd nofile', '', 1, 'No such file') sh('find a -name "f*" -type f', 'a/f\n') sh('basename /x/y.lua .lua; dirname /x/y.lua', 'y\n/x\n') sh('cat < a/f | head -n 1', 'one\n')
sh('echo err >&2', '', 0, 'err\n') sh('ls nofile 2>/dev/null; echo $?', '1\n') sh('ls nofile 2>&1 | grep -c No', '1\n') sh('echo x > no/such', '', 1, 'No such file or directory') sh('echo q | tee t3 && cat t3', 'q\nq\n')
-- text tools
sh('printf "b\\na\\nb\\n" | sort | uniq -c', '   1 a\n   2 b\n') sh('printf "10\\n9\\n" | sort -n | head -1', '9\n') sh('seq 5 | tail -2', '4\n5\n') sh('printf "a1\\nb2\\n" | grep "^b"', 'b2\n') sh('printf "a1\\nb2\\n" | grep -v b', 'a1\n') sh('echo abc | grep -q b && echo y', 'y\n') sh('echo abc | grep z', '', 1) sh('printf "a.b\\naxb\\n" | grep -F a.b', 'a.b\n') sh('printf "x\\ny\\n" | grep -n y', '2:y\n')
sh('sh -c "echo inner; exit 2"; echo $?', 'inner\n2\n') sh('printf abc | md5sum', utils.md5('abc') .. '  -\n') sh('echo $(date +%Y) | grep -c "^20"', '1\n') sh('command -v echo', 'echo\n')
-- errors
sh('echo "abc', '', 2, 'unexpected end of file') sh('echo a |', '', 2, 'syntax error') sh('if true; then echo', '', 2, 'syntax error') sh('no_such_command_x', '', 127, 'command not found') sh('cat << E', '', 2, 'here-documents') sh('echo ) x', '', 2, 'syntax error') sh('while true; do echo; ', '', 2, 'syntax error')
-- a limit in time ends built-in commands, loops, nested shells and programs; what was written before stays
do
  local function timed(most, ...) local t = sys.mtime() sh(...) t = sys.mtime() - t assert(t < most, ('%s took %d ms'):format((...), t)) end
  sh('timeout 5 echo hi', 'hi\n') sh('timeout 5 sh -c \'exit 3\'', '', 3) sh('timeout 0 echo no limit', 'no limit\n') sh('timeout -k 1 -s KILL 2s echo a', 'a\n') sh('timeout 5 no_such_command_x', '', 127, 'command not found')
  timed(900, 'timeout 0.2 sleep 5; echo $?', '124\n') timed(900, 'timeout 0.2 sh -c "echo begin; while true; do true; done"; echo $?', 'begin\n124\n') timed(1500, 'timeout 0.2 /bin/sh -c "echo out; sleep 5"; echo $?', 'out\n124\n')
  timed(900, 'timeout 5 timeout 0.1 sleep 3; echo $?', '124\n') timed(900, 'timeout 0.1 timeout 5 sleep 3; echo $?; sleep 0.2; echo on', '124\non\n') timed(900, 'X=$(timeout 0.1 sh -c "echo part; sleep 3"); echo "$X"', 'part\n')
  sh('timeout', '', 125, 'missing operand') sh('timeout x echo a', '', 125, 'invalid time interval') sh('timeout --what 1 echo a', '', 125, 'unrecognized option')
  -- the way scripts look for the folder of an application
  sh('mkdir -p C/a1 C/b2 C/c3 && printf "\\001\\002com.example.one\\003" > C/a1/.meta && printf "xx com.example.two" > C/b2/.meta', '')
  sh([[timeout 25 sh -c 'for d in ]] .. D .. [[/C/*/; do grep -q com.example.two "$d/.meta" 2>/dev/null && printf "%s" "$d" && break; done' 2>&1]], D .. '/C/b2/') sh('rm -r C', '')
end
sh('mkdir -p G/x G/y && touch G/f && echo G/*/ G/* G/n*/', 'G/x/ G/y/ G/f G/x G/y G/n*/\n') sh('cd G && for d in */; do echo "$d"; done; cd ..; rm -r G', 'x/\ny/\n') sh('for i in 1 2; do false; break; done; echo $?', '0\n')
sh('nohup echo a', 'a\n') sh('nice -n 5 echo b', 'b\n') sh('sudo -u root echo c', 'c\n') sh('env A=1 sh -c \'echo x\'', 'x\n') sh('Q=5 env Q=7 | grep -c "^Q=7$"', '1\n') sh('time true', '', 0, 'real')
sh('printf "a b\\nc\\n" | xargs echo', 'a b c\n') sh('printf "a b\\nc\\n" | xargs -n 1 echo -', '- a\n- b\n- c\n') sh('printf "a b\\nc\\n" | xargs -I {} echo "<{}>"', '<a b>\n<c>\n') sh('printf "a\\000b c\\000" | xargs -0 -n1 echo', 'a\nb c\n') sh('true | xargs echo', '')
-- programs of the system take part in pipelines
sh('echo abc | tr a-z A-Z', 'ABC\n') sh('echo 2 | rev | cat', '2\n') sh('sh -c true; /bin/sh -c "exit 7"', '', 7)
-- os.execute, io.popen
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
eq(os.execute(), true) eq(os.execute('mkdir q1'), true) eq(select(3, os.execute('exit 5')), 5) eq(os.execute('rm -r q1'), true) local f = io.popen('echo a; echo b; exit 5') local t = {} for l in f:lines() do t[#t + 1] = l end eq(#t, 2) eq(select('#', f:close()), 3) eq(io.type(f), 'closed file')
f = io.popen('cat > w1', 'w') f:write('via popen') eq(f:close(), true) eq(file.reads('w1'), 'via popen') f = io.popen('false') eq(f:read('a'), '') local ok, how, code = f:close() eq(ok, nil) eq(how, 'exit') eq(code, 1) eq(SHELL_EXE_PATH ~= nil, true)
lfs.chdir(D .. '/..') file.remove(D) sys.log('built-in shell: ' .. n .. ' commands')
