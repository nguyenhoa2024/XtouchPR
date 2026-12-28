-- unix against its own upstream: each line is what lunix rel-20230807 (third_party/lunix/README.provenance.md) on plain Lua 5.4.7 answered on a PC with Linux, 28 Dec 2026.
-- The calls that end or replace a process are made in a child (F).
-- Not here, because this engine differs on purpose (third_party/lunix/README.provenance.md): modes in words ('u=rw,g=r') follow chmod(1). kill() without arguments: a compiler on Linux reads the last argument
-- first, the original on the phone the first; tests/compat/observed_unixargs.lua has its answers.
if require('posix.sys.utsname').uname().sysname ~= 'Linux' then return end      -- the numbers of errors and signals are the ones of Linux
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then
    if v:find('[^\t\n\r -~]') then local h = 5381 for i = 1, #v do h = (h * 33 + v:byte(i)) & 0xffffffff end return ('%d bytes %08x'):format(#v, h) end
    if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)):gsub('\\\n', '\\n') .. '' end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '... ' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
u = require 'unix'
E2 = os.tmpname() .. '.unix'
function NEW() u.alarm(0) local f = io.open(E2, 'w') f:write('ab\nc') f:close() end NEW()
u.umask(18)
-- what a call does to its process: made in a child
function F(f) io.stdout:flush() local p = u.fork() if p == 0 then u.alarm(5) f() u._exit(77) end local _, how, n = u.waitpid(p) return how, n end
function G(f, ...) local r = table.pack(pcall(f, ...)) for i = 1, r.n do local t = io.type(r[i]) if t then if t == 'file' then r[i]:close() end r[i] = t end end return table.unpack(r, 1, r.n) end
function K(...) local r = table.pack(...) os.remove(E2) return table.unpack(r, 1, r.n) end
function FD(m) local fd = u.open(E2, m or 'r') return fd end
function H(m) return io.open(E2, m or 'r') end
local function plain(s) return (s:gsub('%[string "[^\n]-"%]:%d+: ', ''):gsub('%[string \\"[^\n]-\\"%]:%d+: ', '')) end      -- the place of an error is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') NEW() local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  upstream ' .. want .. '\n  ours     ' .. got end end end
check [==[
K(G(u._exit, 'abc')) => false , "bad argument #1 to 'unix._exit' (number expected, got string)"
K(G(u._exit, {})) => false , "bad argument #1 to 'unix._exit' (number expected, got table)"
K(G(u._exit, 1.5)) => false , "bad argument #1 to 'unix._exit' (number has no integer representation)"
K(G(u._exit, 1e30)) => false , "bad argument #1 to 'unix._exit' (number has no integer representation)"
K(G(u.exit, 'abc')) => false , "bad argument #1 to 'unix.exit' (number expected, got string)"
K(G(u.exit, {})) => false , "bad argument #1 to 'unix.exit' (number expected, got table)"
K(G(u.exit, 1.5)) => false , "bad argument #1 to 'unix.exit' (number has no integer representation)"
K(G(u.exit, 1e30)) => false , "bad argument #1 to 'unix.exit' (number has no integer representation)"
K(u.alarm()) => ERR "[string \"return K(u.alarm())\"]:1: bad argument #1 to 'alarm' (number expected, got no value)"
K(G(u.alarm, 'abc')) => false , "bad argument #1 to 'unix.alarm' (number expected, got string)"
K(G(u.alarm, {})) => false , "bad argument #1 to 'unix.alarm' (number expected, got table)"
K(G(u.alarm, nil)) => false , "bad argument #1 to 'unix.alarm' (number expected, got nil)"
K(G(u.alarm, true)) => false , "bad argument #1 to 'unix.alarm' (number expected, got boolean)"
K(G(u.alarm, 0)) => true , 0
K(G(u.alarm, 1.5)) => true , 0
K(G(u.alarm, 0,1)) => true , 0
K(u.arc4random_buf()) => ERR "[string \"return K(u.arc4random_buf())\"]:1: bad argument #1 to 'arc4random_buf' (number expected, got no value)"
K(G(u.arc4random_buf, 'abc')) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got string)"
K(G(u.arc4random_buf, {})) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got table)"
K(G(u.arc4random_buf, nil)) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got nil)"
K(G(u.arc4random_buf, true)) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got boolean)"
K(G(u.arc4random_buf, 1.5)) => false , "bad argument #1 to 'unix.arc4random_buf' (number has no integer representation)"
K(u.execl()) => ERR "[string \"return K(u.execl())\"]:1: bad argument #1 to 'execl' (string expected, got no value)"
K(G(u.execl, {})) => false , "bad argument #1 to 'unix.execl' (string expected, got table)"
K(G(u.execl, true)) => false , "bad argument #1 to 'unix.execl' (string expected, got boolean)"
K(G(u.execl, nil)) => false , "bad argument #1 to 'unix.execl' (string expected, got nil)"
K(G(u.execl, '/none/x')) => true , false , "No such file or directory" , 2
K(G(u.execl, '/none/x',{})) => false , "bad argument #2 to 'unix.execl' (string expected, got table)"
K(G(u.execl, '/none/x','a',{})) => false , "bad argument #3 to 'unix.execl' (string expected, got table)"
K(G(u.execl, '/none/x',nil,nil)) => false , "bad argument #2 to 'unix.execl' (string expected, got nil)"
K(G(u.execl, '', 'a')) => true , false , "No such file or directory" , 2
K(u.execlp()) => ERR "[string \"return K(u.execlp())\"]:1: bad argument #1 to 'execlp' (string expected, got no value)"
K(G(u.execlp, {})) => false , "bad argument #1 to 'unix.execlp' (string expected, got table)"
K(G(u.execlp, true)) => false , "bad argument #1 to 'unix.execlp' (string expected, got boolean)"
K(G(u.execlp, nil)) => false , "bad argument #1 to 'unix.execlp' (string expected, got nil)"
K(G(u.execlp, '/none/x')) => true , false , "No such file or directory" , 2
K(G(u.execlp, '/none/x',{})) => false , "bad argument #2 to 'unix.execlp' (string expected, got table)"
K(G(u.execlp, '/none/x','a',{})) => false , "bad argument #3 to 'unix.execlp' (string expected, got table)"
K(G(u.execlp, '/none/x',nil,nil)) => false , "bad argument #2 to 'unix.execlp' (string expected, got nil)"
K(G(u.execlp, '', 'a')) => true , false , "No such file or directory" , 2
K(u.execve()) => ERR "[string \"return K(u.execve())\"]:1: bad argument #1 to 'execve' (string expected, got no value)"
K(G(u.execve, {})) => false , "bad argument #1 to 'unix.execve' (string expected, got table)"
K(G(u.execve, true)) => false , "bad argument #1 to 'unix.execve' (string expected, got boolean)"
K(G(u.execve, nil)) => false , "bad argument #1 to 'unix.execve' (string expected, got nil)"
K(G(u.execve, '/none/x')) => true , false , "No such file or directory" , 2
K(G(u.execve, '/none/x',{})) => true , false , "No such file or directory" , 2
K(G(u.execve, '/none/x','a',{})) => false , "bad argument #1 to '?' (table expected, got string)"
K(G(u.execve, '/none/x',nil,nil)) => true , false , "No such file or directory" , 2
K(G(u.execve, '', 'a')) => false , "bad argument #1 to '?' (table expected, got string)"
K(u.execvp()) => ERR "[string \"return K(u.execvp())\"]:1: bad argument #1 to 'execvp' (string expected, got no value)"
K(G(u.execvp, {})) => false , "bad argument #1 to 'unix.execvp' (string expected, got table)"
K(G(u.execvp, true)) => false , "bad argument #1 to 'unix.execvp' (string expected, got boolean)"
K(G(u.execvp, nil)) => false , "bad argument #1 to 'unix.execvp' (string expected, got nil)"
K(G(u.execvp, '/none/x')) => true , false , "No such file or directory" , 2
K(G(u.execvp, '/none/x',{})) => true , false , "No such file or directory" , 2
K(G(u.execvp, '/none/x','a',{})) => false , "bad argument #1 to '?' (table expected, got string)"
K(G(u.execvp, '/none/x',nil,nil)) => true , false , "No such file or directory" , 2
K(G(u.execvp, '', 'a')) => false , "bad argument #1 to '?' (table expected, got string)"
K(u.fcntl()) => ERR "[string \"return K(u.fcntl())\"]:1: bad argument #1 to 'fcntl' (no file descriptor specified)"
K(G(u.fcntl, 'abc')) => false , "bad argument #1 to 'unix.fcntl' (no file descriptor specified)"
K(G(u.fcntl, {})) => false , "bad argument #1 to 'unix.fcntl' (no file descriptor specified)"
K(G(u.fcntl, nil)) => false , "bad argument #1 to 'unix.fcntl' (no file descriptor specified)"
K(G(u.fcntl, true)) => false , "bad argument #1 to 'unix.fcntl' (no file descriptor specified)"
K(G(u.fcntl, 1.5)) => false , "bad argument #2 to 'unix.fcntl' (number expected, got no value)"
K(u.fgetc()) => ERR "[string \"return K(u.fgetc())\"]:1: bad argument #1 to 'fgetc' (FILE* expected, got no value)"
K(G(u.fgetc, 'abc')) => false , "bad argument #1 to 'unix.fgetc' (FILE* expected, got string)"
K(G(u.fgetc, {})) => false , "bad argument #1 to 'unix.fgetc' (FILE* expected, got table)"
K(G(u.fgetc, nil)) => false , "bad argument #1 to 'unix.fgetc' (FILE* expected, got nil)"
K(G(u.fgetc, true)) => false , "bad argument #1 to 'unix.fgetc' (FILE* expected, got boolean)"
K(G(u.fgetc, 1.5)) => false , "bad argument #1 to 'unix.fgetc' (FILE* expected, got number)"
K(u.fopen()) => ERR "[string \"return K(u.fopen())\"]:1: bad argument #1 to 'fopen' (string expected, got nil)"
K(G(u.fopen, {})) => false , "bad argument #1 to 'unix.fopen' (string expected, got table)"
K(G(u.fopen, nil)) => false , "bad argument #1 to 'unix.fopen' (string expected, got nil)"
K(G(u.fopen, true)) => false , "bad argument #1 to 'unix.fopen' (string expected, got boolean)"
K(G(u.fopen, '')) => true , nil , "No such file or directory" , 2
K(G(u.fopen, 'none.file')) => true , nil , "No such file or directory" , 2
K(u.getc()) => ERR "[string \"return K(u.getc())\"]:1: bad argument #1 to 'getc' (FILE* expected, got no value)"
K(G(u.getc, 'abc')) => false , "bad argument #1 to 'unix.getc' (FILE* expected, got string)"
K(G(u.getc, {})) => false , "bad argument #1 to 'unix.getc' (FILE* expected, got table)"
K(G(u.getc, nil)) => false , "bad argument #1 to 'unix.getc' (FILE* expected, got nil)"
K(G(u.getc, true)) => false , "bad argument #1 to 'unix.getc' (FILE* expected, got boolean)"
K(G(u.getc, 1.5)) => false , "bad argument #1 to 'unix.getc' (FILE* expected, got number)"
K(u.getenv()) => ERR "[string \"return K(u.getenv())\"]:1: bad argument #1 to 'getenv' (string expected, got no value)"
K(G(u.getenv, {})) => false , "bad argument #1 to 'unix.getenv' (string expected, got table)"
K(G(u.getenv, true)) => false , "bad argument #1 to 'unix.getenv' (string expected, got boolean)"
K(G(u.getenv, 'NO_SUCH_NAME')) => true
K(G(u.getenv, '')) => true
K(G(u.getenv, 'A=B')) => true
K(G(u.getenv, 1.5)) => true
K(type(u.getprogname())) => "string"
K(type(u.getprogname(1,2))) => "string"
K(u.kill('x', 0)) => ERR "[string \"return K(u.kill('x', 0))\"]:1: bad argument #1 to 'kill' (number expected, got string)"
K(G(u.kill, 1)) => false , "bad argument #2 to 'unix.kill' (number expected, got no value)"
K(G(u.kill, 1,'abc')) => false , "bad argument #2 to 'unix.kill' (number expected, got string)"
K(G(u.kill, 'x',0)) => false , "bad argument #1 to 'unix.kill' (number expected, got string)"
K(G(u.kill, 1,nil)) => false , "bad argument #2 to 'unix.kill' (number expected, got nil)"
K(G(u.kill, 999999,0)) => true , false , "No such process" , 3
K(G(u.kill, u.getpid(),0)) => true , true
K(G(u.kill, u.getpid(),0,1)) => true , true
K(G(u.kill, u.getpid(),9999)) => true , false , "Invalid argument" , 22
K(u.mkpath()) => ERR "[string \"return K(u.mkpath())\"]:1: bad argument #1 to 'mkpath' (string expected, got no value)"
K(G(u.mkpath, {})) => false , "bad argument #1 to 'unix.mkpath' (string expected, got table)"
K(G(u.mkpath, nil)) => false , "bad argument #1 to 'unix.mkpath' (string expected, got nil)"
K(G(u.mkpath, true)) => false , "bad argument #1 to 'unix.mkpath' (string expected, got boolean)"
K(G(u.mkpath, '')) => true , true
K(u.open()) => ERR "[string \"return K(u.open())\"]:1: bad argument #1 to 'open' (string expected, got nil)"
K(G(u.open, {})) => false , "bad argument #1 to 'unix.open' (string expected, got table)"
K(G(u.open, nil)) => false , "bad argument #1 to 'unix.open' (string expected, got nil)"
K(G(u.open, true)) => false , "bad argument #1 to 'unix.open' (string expected, got boolean)"
K(G(u.open, '')) => true , nil , "No such file or directory" , 2
K(u.raise()) => ERR "[string \"return K(u.raise())\"]:1: bad argument #1 to 'raise' (number expected, got no value)"
K(G(u.raise, 'abc')) => false , "bad argument #1 to 'unix.raise' (number expected, got string)"
K(G(u.raise, {})) => false , "bad argument #1 to 'unix.raise' (number expected, got table)"
K(G(u.raise, nil)) => false , "bad argument #1 to 'unix.raise' (number expected, got nil)"
K(G(u.raise, true)) => false , "bad argument #1 to 'unix.raise' (number expected, got boolean)"
K(G(u.raise, 1.5)) => false , "bad argument #1 to 'unix.raise' (number has no integer representation)"
K(G(u.raise, 0)) => true , true
K(G(u.raise, 9999)) => true , false , "Invalid argument" , 22
K(G(u.raise, -1)) => true , false , "Invalid argument" , 22
K(u.recvfromto()) => ERR "[string \"return K(u.recvfromto())\"]:1: bad argument #1 to 'recvfromto' (no file descriptor specified)"
K(G(u.recvfromto, 'abc')) => false , "bad argument #1 to 'unix.recvfromto' (no file descriptor specified)"
K(G(u.recvfromto, {})) => false , "bad argument #1 to 'unix.recvfromto' (no file descriptor specified)"
K(G(u.recvfromto, nil)) => false , "bad argument #1 to 'unix.recvfromto' (no file descriptor specified)"
K(G(u.recvfromto, true)) => false , "bad argument #1 to 'unix.recvfromto' (no file descriptor specified)"
K(G(u.recvfromto, 1.5)) => false , "bad argument #2 to 'unix.recvfromto' (number expected, got no value)"
K(G(u.sigtimedwait, 'abc')) => false , "bad argument #1 to 'unix.sigtimedwait' (invalid option 'abc')"
K(G(u.sigtimedwait, true)) => false , "bad argument #1 to 'unix.sigtimedwait' (string expected, got boolean)"
K(G(u.sigtimedwait, {'x'})) => false , "bad argument #-1 to 'unix.sigtimedwait' (number expected, got string)"
K(G(u.sigwait, 'abc')) => false , "bad argument #1 to 'unix.sigwait' (invalid option 'abc')"
K(G(u.sigwait, true)) => false , "bad argument #1 to 'unix.sigwait' (string expected, got boolean)"
K(G(u.sigwait, {'x'})) => false , "bad argument #-1 to 'unix.sigwait' (number expected, got string)"
K(u.sleep()) => ERR "[string \"return K(u.sleep())\"]:1: bad argument #1 to 'sleep' (number expected, got no value)"
K(G(u.sleep, 'abc')) => false , "bad argument #1 to 'unix.sleep' (number expected, got string)"
K(G(u.sleep, {})) => false , "bad argument #1 to 'unix.sleep' (number expected, got table)"
K(G(u.sleep, nil)) => false , "bad argument #1 to 'unix.sleep' (number expected, got nil)"
K(G(u.sleep, true)) => false , "bad argument #1 to 'unix.sleep' (number expected, got boolean)"
K(G(u.sleep, 0)) => true , 0
K(G(u.sleep, 0,1)) => true , 0
K(G(u.sleep, '0')) => true , 0
K(F(function() u.exit() end)) => "exited" , 0
K(F(function() u.exit(3) end)) => "exited" , 3
K(F(function() u.exit(true) end)) => "exited" , 0
K(F(function() u.exit(false) end)) => "exited" , 1
K(F(function() u.exit(256 + 7) end)) => "exited" , 7
K(F(function() u._exit(4) end)) => "exited" , 4
K(F(function() u._exit() end)) => "exited" , 0
K(F(function() u._exit(true) end)) => "exited" , 0
K(F(function() u._exit(false) end)) => "exited" , 1
K(F(function() u.raise(u.SIGTERM) end)) => "killed" , 15
K(F(function() u.raise(u.SIGKILL) end)) => "killed" , 9
K(F(function() u.kill(u.getpid(), u.SIGKILL) end)) => "killed" , 9
K(F(function() u.alarm(1) u.sleep(3) end)) => "killed" , 14
K(F(function() u.alarm(9) u._exit(u.alarm(0)) end)) => "exited" , 9
K(F(function() u.execl('/bin/sh', 'sh', '-c', 'exit 5') end)) => "exited" , 5
K(F(function() u.execlp('sh', 'sh', '-c', 'exit 6') end)) => "exited" , 6
K(F(function() u.execvp('sh', { 'sh', '-c', 'exit 7' }) end)) => "exited" , 7
K(F(function() u.execve('/bin/sh', { 'sh', '-c', 'exit $N' }, { 'N=8' }) end)) => "exited" , 8
K(F(function() u.execve('/bin/sh', { 'sh', '-c', 'exit $N' }, { 'N=9', 'M=1' }) end)) => "exited" , 9
K(#u.arc4random_buf(0), #u.arc4random_buf(1), #u.arc4random_buf(70000)) => 0 , 1 , 70000
K(select('#', u.arc4random_buf(3, 4))) => 1
K(u.getenv('HOME') == os.getenv('HOME')) => true
K(u.setenv('XPR_T', 'v'), u.getenv('XPR_T'), u.unsetenv('XPR_T'), u.getenv('XPR_T')) => true , "v" , true
K(u.fcntl(FD(), u.F_GETFD)) => 0
K(u.fcntl(FD(), u.F_GETFL) & 3) => 0
K(u.fcntl(FD('w'), u.F_GETFL) & 3) => 1
K(u.fcntl(FD(), u.F_SETFD, u.FD_CLOEXEC)) => true
K((function() local d = FD() u.fcntl(d, u.F_SETFD, u.FD_CLOEXEC) return u.fcntl(d, u.F_GETFD) end)()) => 1
K((function() local d = FD() u.fcntl(d, u.F_SETFL, u.O_NONBLOCK) return u.fcntl(d, u.F_GETFL) & u.O_NONBLOCK ~= 0 end)()) => true
K((function() local d = FD() local e = u.fcntl(d, u.F_DUPFD, 50) return e, u.close(e) end)()) => 50 , true
K((function() local d = u.open(E2, 'r+') return u.fcntl(d, u.F_SETLK, { type = u.F_WRLCK, start = 0, len = 1 }) end)()) => true
K((function() local d = u.open(E2, 'r+') return u.fcntl(d, u.F_SETLKW, { type = u.F_WRLCK, start = 0, len = 1 }) end)()) => true
K((function() local d = u.open(E2, 'r+') return u.fcntl(d, u.F_GETLK, { type = u.F_WRLCK, start = 0, len = 1 }) end)()) => {len=1, pid=0, start=0, type=2, whence=0}
K(G(u.fcntl, FD(), 9999)) => false , "9999: unsupported fcntl operation"
K(G(u.fcntl, FD(), u.F_SETFL, 'x')) => false , "bad argument #3 to 'unix.fcntl' (number expected, got string)"
K(G(u.fcntl, FD(), u.F_SETLK)) => true , nil , "Bad file descriptor" , 9
K(G(u.fcntl, FD(), u.F_SETLK, 5)) => false , "bad argument #3 to 'unix.fcntl' (table expected, got number)"
K(G(u.fcntl, 999, u.F_GETFD)) => true , nil , "Bad file descriptor" , 9
K(G(u.fcntl, -1, u.F_GETFD)) => false , "bad argument #1 to 'unix.fcntl' (bad file descriptor (-1))"
K(G(u.fcntl, H(), u.F_GETFD)) => true , 0
K((function() local f = H() return u.fgetc(f), u.fgetc(f), u.fgetc(f), u.fgetc(f), select('#', u.fgetc(f)), u.fgetc(f), u.feof(f) end)()) => 97 , 98 , 10 , 99 , 0 , nil , true
K((function() local f = H() return u.getc(f), u.getc(f), u.getc(f), u.getc(f), select('#', u.getc(f)), u.getc(f), u.feof(f) end)()) => 97 , 98 , 10 , 99 , 0 , nil , true
K(u.fgetc(H('w'))) => nil , "Bad file descriptor" , 9
K(u.getc(H('w'))) => nil , "Bad file descriptor" , 9
K(G(u.fgetc, 5)) => false , "bad argument #1 to 'unix.fgetc' (FILE* expected, got number)"
K(G(u.getc, FD())) => false , "bad argument #1 to 'unix.getc' (FILE* expected, got number)"
K(G(u.fopen, E2)) => true , "file"
K(G(u.fopen, E2, 'r')) => true , "file"
K(G(u.fopen, E2, 'w')) => true , "file"
K(G(u.fopen, E2, 'a')) => true , "file"
K(G(u.fopen, E2, 'r+')) => true , "file"
K(G(u.fopen, E2, 'rb')) => true , "file"
K(G(u.fopen, E2, 'z')) => true , nil , "Invalid argument" , 22
K(G(u.fopen, E2, '')) => true , nil , "Invalid argument" , 22
K(G(u.fopen, E2, 5)) => true , "file"
K(G(u.fopen, E2, {})) => false , "bad argument #2 to 'unix.fopen' (string expected, got table)"
K(G(u.fopen, '/none/x', 'w')) => true , nil , "No such file or directory" , 2
K((function() local f = u.fopen(E2) local s = f:read('a') f:close() return s end)()) => "ab\nc"
K(type(u.open(E2))) => "number"
K(type(u.open(E2, 'r'))) => "number"
K(type(u.open(E2, 'rw'))) => "number"
K(type(u.open(E2, 'w+'))) => "number"
K(type(u.open(E2, u.O_RDONLY))) => "number"
K(G(u.open, E2, {})) => false , "bad argument #2 to 'unix.open' (string expected, got table)"
K(G(u.open, E2, u.O_CREAT + u.O_EXCL)) => true , nil , "File exists" , 17
K(G(u.open, 'none.file')) => true , nil , "No such file or directory" , 2
K(G(u.open, 'none.file', 'r')) => true , nil , "No such file or directory" , 2
K(G(u.open, '/none/x', 'w')) => true , nil , "No such file or directory" , 2
K((function() local d = u.open(E2, u.O_RDONLY) return u.read(d, 10) end)()) => "ab\nc"
K((function() local n = E2 .. '.new' local d = u.open(n, u.O_CREAT + u.O_WRONLY, 384) local m = u.stat(n, 'mode') os.remove(n) return m & 511 end)()) => 384
K((function() local n = E2 .. '.d' local a, b, c = u.mkpath(n .. '/b/c') local k = u.stat(n .. '/b/c', 'mode') & 511 u.rmdir(n .. '/b/c') u.rmdir(n .. '/b') u.rmdir(n) return a, b, c, k end)()) => true , nil , nil , 493
K((function() local n = E2 .. '.d' local a, b, c = u.mkpath(n .. '/b', 448, 493) local k, j = u.stat(n .. '/b', 'mode') & 511, u.stat(n, 'mode') & 511 u.rmdir(n .. '/b') u.rmdir(n) return a, b, c, k, j end)()) => true , nil , nil , 448 , 493
K(G(u.mkpath, E2)) => true , false , "Not a directory" , 20
K(G(u.mkpath, E2 .. '/x')) => true , false , "Not a directory" , 20
K(G(u.mkpath, '/')) => true , true
K(G(u.mkpath, 'nn', {})) => false , "bad argument #2 to 'unix.mkpath' (string expected, got table)"
K(G(u.sigtimedwait, { u.SIGUSR1 }, 0)) => true , nil , "Resource temporarily unavailable" , 11
K(G(u.sigtimedwait, u.SIGUSR1, 0)) => true , nil , "Resource temporarily unavailable" , 11
K(G(u.sigtimedwait, { u.SIGUSR1 }, 0.05)) => true , nil , "Resource temporarily unavailable" , 11
K(G(u.sigtimedwait, u.SIGUSR1, 'x')) => false , "bad argument #2 to 'unix.sigtimedwait' (number expected, got string)"
K(G(u.sigtimedwait, {}, 0)) => true , nil , "Resource temporarily unavailable" , 11
K(F(function() u.sigprocmask(u.SIG_BLOCK, { u.SIGUSR1 }) u.raise(u.SIGUSR1) local s, i = u.sigtimedwait({ u.SIGUSR1 }, 1) u._exit(s == u.SIGUSR1 and type(i) == 'table' and i.signo == s and 11 or 12) end)) => "exited" , 11
K(F(function() u.sigprocmask(u.SIG_BLOCK, { u.SIGUSR1 }) u.raise(u.SIGUSR1) local s, i = u.sigwait({ u.SIGUSR1 }) u._exit(s == u.SIGUSR1 and i == nil and 11 or 12) end)) => "exited" , 11
K(F(function() u.sigprocmask(u.SIG_BLOCK, u.SIGUSR1) u.raise(u.SIGUSR1) u._exit(u.sigwait(u.SIGUSR1)) end)) => "exited" , 10
K(F(function() u.sigprocmask(u.SIG_BLOCK) u.raise(u.SIGUSR2) u._exit(u.sigwait()) end)) => "killed" , 12
K(u.sleep(1)) => 0
K((function() local a, b = u.socketpair(u.AF_UNIX, u.SOCK_DGRAM) u.send(a, 'hey') return u.recvfromto(b, 10) end)()) => nil , "Address family not supported by protocol" , 97
K((function() local a, b = u.socketpair(u.AF_UNIX, u.SOCK_DGRAM) u.send(a, 'hello') return u.recvfromto(b, 3) end)()) => nil , "Address family not supported by protocol" , 97
K((function() local a, b = u.socketpair(u.AF_UNIX, u.SOCK_DGRAM) u.send(a, 'hello') return u.recvfromto(b, 3, u.MSG_PEEK) end)()) => nil , "Address family not supported by protocol" , 97
K((function() local s = u.socket(u.AF_INET, u.SOCK_DGRAM) u.bind(s, { family = u.AF_INET, addr = '127.0.0.1', port = 0 }) u.setsockopt(s, u.IPPROTO_IP, u.IP_PKTINFO, true) local me = u.getsockname(s) local c = u.socket(u.AF_INET, u.SOCK_DGRAM) u.sendto(c, 'x1', 0, { family = u.AF_INET, addr = '127.0.0.1', port = me.port }) local d, from, to = u.recvfromto(s, 9) return d, from and from.addr end)()) => "x1" , "127.0.0.1"
K((function() local a, b = u.socketpair(u.AF_UNIX, u.SOCK_DGRAM) return G(u.recvfromto, b, 'x') end)()) => false , "bad argument #2 to 'unix.recvfromto' (number expected, got string)"
K((function() local a, b = u.socketpair(u.AF_UNIX, u.SOCK_DGRAM) return G(u.recvfromto, b, -1) end)()) => false , "bad argument #2 to 'unix.recvfromto' (numeric value not representable as unsigned)"
K(G(u.recvfromto, 999, 5)) => true , nil , "Bad file descriptor" , 9
K(G(u.kill, 1.5, 0)) => false , "bad argument #1 to 'unix.kill' (number has no integer representation)"
K(u.execve('/none/x', 'a')) => ERR "bad argument #1 to '?' (table expected, got string)"
K(u.execve('/none/x', { {} })) => ERR "[string \"return K(u.execve('/none/x', { {} }))\"]:1: bad argument #-1 to 'execve' (string expected, got table)"
K(u.execve('/none/x', { 'a', true, 'b' })) => ERR "[string \"return K(u.execve('/none/x', { 'a', true, 'b'...\"]:1: bad argument #-1 to 'execve' (string expected, got boolean)"
K(u.execvp('/none/x', { 'a' }, 5)) => false , "No such file or directory" , 2
K(u.execve('/none/x', {'a'}, 5)) => ERR "bad argument #1 to '?' (table expected, got number)"
K(u.execve('/none/x', {'a'}, {{}})) => ERR "[string \"return K(u.execve('/none/x', {'a'}, {{}}))\"]:1: bad argument #-1 to 'execve' (string expected, got table)"
K(u.execve('/none/x', { 1, 2.5 })) => false , "No such file or directory" , 2
K(u.sleep(-1)) => ERR "[string \"return K(u.sleep(-1))\"]:1: bad argument #1 to 'sleep' (numeric value not representable as unsigned)"
K(u.sleep(2^32)) => ERR "[string \"return K(u.sleep(2^32))\"]:1: bad argument #1 to 'sleep' (numeric value not representable as unsigned)"
K(u.alarm(-1)) => ERR "[string \"return K(u.alarm(-1))\"]:1: bad argument #1 to 'alarm' (numeric value not representable as unsigned)"
]==]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from upstream:\n' .. table.concat(wrong, '\n'), 0) end
