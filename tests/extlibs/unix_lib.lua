-- lunix inside the engine: files, folders, sockets, pipes, poll, regular expressions, addresses, accounts, time; then what must stay inside the script (tests/extlibs.c looks at the process afterwards).
local unix, dir = require 'unix', os.getenv 'EXT_DIR' .. '/ul' local function f(n) return dir .. '/' .. n end
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what or 'value', tostring(a), tostring(b)), 2) end end
local function fails(code, want, a, _, c) if a ~= want or c ~= code then error(('%s, %s, %s; expected errno %s'):format(tostring(a), tostring(_), tostring(c), code), 2) end end
assert(unix.mkdir(dir))

-- files by descriptor
local fd = assert(unix.open(f 'a', unix.O_RDWR | unix.O_CREAT | unix.O_EXCL, '0640')) eq(unix.fstat(fd, 'mode') & 511, tonumber('640', 8) & ~unix.umask()) fails(unix.EEXIST, nil, unix.open(f 'a', 'wx'))
eq(unix.write(fd, 'hello world'), 11) eq(unix.pwrite(fd, 'J', 0), 1) eq(unix.pread(fd, 5, 0), 'Jello') eq(unix.lseek(fd, -5, unix.SEEK_END), 6) eq(unix.read(fd, 100), 'world') eq(unix.read(fd, 100), '') assert(unix.fsync(fd))
local d2 = assert(unix.dup(fd, unix.O_CLOEXEC)) assert(d2 ~= fd and unix.fcntl(d2, unix.F_GETFD) & unix.FD_CLOEXEC ~= 0 and unix.fcntl(fd, unix.F_GETFD) & unix.FD_CLOEXEC == 0) local d3 = assert(unix.fcntl(fd, unix.F_DUPFD, 40)) assert(d3 >= 40)
eq(unix.dup2(fd, d3), d3) eq(unix.stat(d3, 'ino'), unix.stat(f 'a', 'ino')) for _, x in ipairs { d2, d3, fd } do assert(unix.close(x)) end fails(unix.EBADF, nil, unix.read(fd, 1)) eq(unix.errno, unix.EBADF, 'unix.errno')
do local a = assert(unix.open(f 'log', 'a')) unix.write(a, 'x') unix.close(a) a = assert(unix.open(f 'log', 'a+')) unix.write(a, 'y') unix.lseek(a, 0, unix.SEEK_SET) eq(unix.read(a, 9), 'xy') unix.close(a) end
-- file handles
local h = assert(unix.fopen(f 'a', 'r+')) eq(h:read 'a', 'Jello world') eq(unix.feof(h), true) unix.clearerr(h) eq(unix.feof(h), false) eq(unix.ferror(h), false) h:seek('set', 0) eq(unix.fgetc(h), 74) eq(unix.getc(h), 101) h:seek('end', 0) eq(select('#', unix.fgetc(h)), 0)
assert(unix.flockfile(h) and unix.ftrylockfile(h) and unix.funlockfile(h) and unix.funlockfile(h)) assert(math.type(unix.fileno(h)) == 'integer') h:close() assert(not pcall(unix.fileno, h)) assert(not pcall(unix.fgetc, h)) assert(not pcall(unix.flockfile, h))
h = assert(unix.fopen(f 'b', unix.O_RDWR | unix.O_CREAT, 384)) h:write 'by number' assert(unix.close(h) == true) eq(unix.stat(f 'b', 'size'), 9) fails(unix.ENOENT, nil, unix.fopen(f 'no/no'))
fd = unix.open(f 'b') h = assert(unix.fdopen(fd, 'r')) eq(h:read(2), 'by') local h2 = assert(unix.fdup(h)) assert(unix.fileno(h2) ~= fd) h2:close() h:close() fails(unix.EBADF, false, unix.close(fd))
-- the *at functions, relative to a folder and with a whole path
local at = assert(unix.open(dir, unix.O_RDONLY | unix.O_DIRECTORY)) assert(unix.mkdirat(at, 'sub', '0755')) fd = assert(unix.openat(at, 'sub/n', 'w')) unix.write(fd, '123') unix.close(fd) eq(unix.fstatat(at, 'sub/n', 0, 'size'), 3) assert(unix.symlinkat('sub/n', at, 'ln'))
eq(unix.readlinkat(at, 'ln'), 'sub/n') eq(unix.S_ISLNK(unix.fstatat(at, 'ln', unix.AT_SYMLINK_NOFOLLOW, 'mode')), true) assert(unix.renameat(at, 'sub/n', at, 'm')) assert(unix.faccessat(at, 'm', unix.R_OK, 0)) fails(unix.ENOENT, nil, unix.faccessat(at, 'sub/n', unix.F_OK, 0))
h = assert(unix.fopenat(at, 'm')) eq(h:read 'a', '123') h:close() fd = assert(unix.openat(at, f 'm')) eq(unix.read(fd, 9), '123') unix.close(fd) assert(unix.renameat(unix.AT_FDCWD, f 'm', at, 'k')) assert(unix.unlinkat(at, 'k') and unix.unlinkat(at, 'ln') and unix.unlinkat(at, 'sub', unix.AT_REMOVEDIR))
-- folders
do
  for i = 1, 30 do unix.close(unix.open(f('n' .. i), 'w')) end local seen, n = {}, 0 local d = assert(unix.opendir(dir)) for name, kind in d:files('name', 'type') do seen[name] = kind end for i = 1, 30 do assert(unix.S_ISREG(seen['n' .. i])) end assert(unix.S_ISDIR(seen['.']))
  assert(unix.rewinddir(d)) repeat local e = unix.readdir(d) if e then assert(e.name and e.ino and e.type) n = n + 1 end until not e eq(n, 35, 'entries') assert(unix.closedir(d)) assert(not pcall(unix.readdir, d)) fails(unix.ENOENT, nil, unix.opendir(f 'none')) fails(unix.ENOTDIR, nil, unix.opendir(f 'a'))
  local again = assert(unix.opendir(at)) assert(again:read 'name') again:close() local own = assert(unix.fdopendir(unix.dup(at))) assert(own:read()) own:close() assert(unix.chdir(at)) eq(unix.getcwd(), unix.realpath(dir)) for i = 1, 30 do assert(unix.unlink('n' .. i)) end unix.close(at)
end
assert(unix.pathconf(dir, unix._PC_NAME_MAX) >= 14 and unix.sysconf(unix._SC_PAGESIZE) >= 4096)
-- locks: a second try inside one process succeeds, that is POSIX; the calls and the table are looked at here
fd = unix.open(f 'a', 'r+') assert(unix.lockf(fd, unix.F_LOCK) and unix.lockf(fd, unix.F_ULOCK) and unix.fcntl(fd, unix.F_SETLKW, { type = unix.F_WRLCK }) == true) eq(unix.fcntl(fd, unix.F_GETLK, { type = unix.F_WRLCK }).type, unix.F_UNLCK) assert(not pcall(unix.fcntl, fd, 12345)) unix.close(fd)

-- pipes, poll
local r, w = assert(unix.pipe(unix.O_CLOEXEC)) eq(unix.poll({ [r] = { events = unix.POLLIN } }, 0), 0) local t = { [r] = { events = unix.POLLIN }, [w] = { events = unix.POLLOUT } } eq(unix.poll(t, 1), 1) assert(t[w].revents & unix.POLLOUT ~= 0 and t[r].revents == 0)
unix.write(w, 'ab') eq(unix.poll(t), 2) eq(unix.read(r, 10), 'ab') unix.close(r) fails(unix.EPIPE, nil, unix.write(w, 'x')) unix.close(w)            -- no SIGPIPE for the app
local pr, pw = assert(unix.fpipe()) pw:write 'line\nz' pw:close() eq(pr:read 'l', 'line') eq(unix.fgetc(pr), 122) pr:close()
do local t0 = unix.clock_gettime 'monotonic' local a, b = unix.pipe() eq(unix.poll({ [a] = { events = unix.POLLIN } }, 0.15), 0) local dt = unix.clock_gettime 'monotonic' - t0 assert(dt >= 0.15 and dt < 1, dt) unix.close(a) unix.close(b) end
-- a pipe file
assert(unix.mkfifo(f 'p', '0600')) assert(unix.S_ISFIFO(unix.stat(f 'p', 'mode'))) do local a = unix.open(f 'p', unix.O_RDONLY | unix.O_NONBLOCK) local b = assert(unix.open(f 'p', unix.O_WRONLY)) unix.write(b, 'q') eq(unix.read(a, 1), 'q') unix.close(a) unix.close(b) end

-- sockets on 127.0.0.1
local function sock(kind) return assert(unix.socket(unix.AF_INET, kind or unix.SOCK_STREAM)) end local LO = { family = unix.AF_INET, addr = '127.0.0.1', port = 0 }
local srv = sock() assert(unix.bind(srv, LO)) assert(unix.listen(srv, 4)) local me = assert(unix.getsockname(srv)) assert(me.family == unix.AF_INET and me.addr == '127.0.0.1' and me.port > 0 and me.nothing == nil)
local c = sock() assert(unix.connect(c, { family = unix.AF_INET, addr = '127.0.0.1', port = me.port })) local s, from = unix.accept(srv) assert(from.addr == '127.0.0.1' and from.port == unix.getsockname(c).port and unix.getpeername(s).port == from.port)
eq(unix.send(c, 'ping'), 4) eq(unix.recv(s, 2, unix.MSG_PEEK), 'pi') eq(unix.recv(s, 9), 'ping') eq(unix.write(s, 'pong'), 4) eq(unix.read(c, 9), 'pong') assert(unix.shutdown(c, unix.SHUT_WR)) eq(unix.recv(s, 9), '') for _, x in ipairs { c, s } do unix.close(x) end
c = sock() fails(unix.ECONNREFUSED, false, unix.connect(c, { family = unix.AF_INET, addr = '127.0.0.1', port = 1 })) unix.close(c) unix.close(srv)
do -- more than the system buffers: one call sends all of it
  local a, b = unix.socketpair(unix.AF_UNIX, unix.SOCK_STREAM) local big, got = ('0123456789'):rep(300000), {} assert(unix.setsockopt(a, unix.IPPROTO_IP, unix.IP_TTL, 9) ~= nil)
  local kid = unix.fork() if kid == 0 then unix.close(a) local n = 0 while n < #big do local x = unix.read(b, 65536) if not x or x == '' then break end n = n + #x end unix._exit(n == #big and 0 or 9) end
  if kid then unix.close(b) eq(unix.send(a, big), #big) local _, how, code = unix.waitpid(kid) eq(how .. code, 'exited0') end unix.close(a)
  local x, y = unix.pipe() kid = unix.fork() if kid == 0 then unix.close(y) local n = 0 while true do local s = unix.read(x, 65536) if s == '' then break end n = n + #s end unix._exit(n == #big and 0 or 9) end
  if kid then unix.close(x) eq(unix.write(y, big), #big) unix.close(y) eq(select(3, unix.waitpid(kid)), 0) end
end
local u1, u2 = sock(unix.SOCK_DGRAM), sock(unix.SOCK_DGRAM) assert(unix.bind(u1, LO) and unix.bind(u2, LO)) eq(unix.sendto(u2, 'dgram', 0, unix.getsockname(u1)), 5) local data, who = unix.recvfrom(u1, 100) eq(data, 'dgram') eq(who.port, unix.getsockname(u2).port)
assert(unix.setsockopt(u1, unix.IPPROTO_IP, unix.IP_PKTINFO, true)) unix.sendto(u2, 'to', 0, unix.getsockname(u1)) local d_, a_, b_ = unix.recvfromto(u1, 100) assert(d_ == 'to' and a_.port == who.port and b_.addr == '127.0.0.1' and b_.port == unix.getsockname(u1).port)
eq(unix.sendtofrom(u1, 'back', 0, who, b_), 4) eq(unix.recv(u2, 9), 'back') unix.close(u1) unix.close(u2)
do local n = f 'sock' local a, b = assert(unix.socket(unix.AF_UNIX, unix.SOCK_STREAM)), assert(unix.socket(unix.AF_UNIX, unix.SOCK_STREAM)) if #n < 100 then assert(unix.bind(a, { family = unix.AF_UNIX, path = n })) assert(unix.listen(a)) assert(unix.connect(b, { family = unix.AF_UNIX, path = n })) eq(unix.getsockname(a).path, n) end unix.close(a) unix.close(b) end
-- names and addresses
local ai = {} for a in assert(unix.getaddrinfo('127.0.0.1', '80', { flags = unix.AI_NUMERICHOST, socktype = unix.SOCK_STREAM })) do ai[#ai + 1] = a end assert(#ai == 1 and ai[1].addr == '127.0.0.1' and ai[1].port == 80 and ai[1].family == unix.AF_INET)
for fam, addr, port in unix.getaddrinfo('::1', 'http', { family = unix.AF_INET6, socktype = unix.SOCK_STREAM }, 'family', 'addr', 'port') do assert(fam == unix.AF_INET6 and addr == '::1' and port == 80) end
do local a, e, code = unix.getaddrinfo('not a number', nil, { flags = unix.AI_NUMERICHOST }) assert(a == nil and code == unix.EAI_NONAME and e == unix.gai_strerror(code)) end
eq(table.concat({ unix.getnameinfo({ family = unix.AF_INET, addr = '127.0.0.1', port = 80 }, unix.NI_NUMERICHOST | unix.NI_NUMERICSERV) }, ':'), '127.0.0.1:80')
local names = 0 for name, fam in assert(unix.getaddrinfo('may.test', nil, nil, 'addr', 'family')) do eq(name, '127.0.0.1') names = names + 1 end assert(names > 0)                          -- a name goes through the lookup that Stop ends (served by tests/extlibs.c)

-- regular expressions
local re = assert(unix.regcomp('^([a-z]+)([0-9]*)$', unix.REG_EXTENDED | unix.REG_ICASE)) eq(re.nsub, 2) eq(table.concat({ unix.regexec(re, 'Abc12') }, '|'), 'Abc|12') do local a, e, code = unix.regexec(re, '1') assert(a == nil and #e > 0 and code == unix.REG_NOMATCH) end
local m = unix.regexec(re, 'xy7', {}) assert(m[0].so == 0 and m[0].eo == 3 and m[2].so == 2) eq(unix.regexec(unix.regcomp 'b\\+', 'abbc\0b'), 'bb') eq(unix.regexec(unix.regcomp('a', unix.REG_NOSUB), 'cat'), true) unix.regfree(re) assert(not pcall(unix.regexec, re, 'a'))
do local a, e, code = unix.regcomp('(', unix.REG_EXTENDED) assert(a == nil and code == unix.REG_EPAREN and e == unix.regerror(code)) end eq(select(2, unix.fnmatch('*.lua', 'x.lua')), true) eq(select(2, unix.fnmatch('*.lua', 'x.txt')), false)
do local got = {} for o, a in unix.getopt({ 'prog', '-a', '-b', 'val', '-ccc', 'rest' }, 'ab:c') do got[#got + 1] = o .. (a or '') end eq(table.concat(got, ' '), 'a bval c c c') eq(unix.optind, 6) unix.opterr = false eq((unix.getopt({ 'prog', '-z' }, 'a')()), '?') eq(unix.optopt, 'z') end

-- accounts, limits, system, time
local root = assert(unix.getpwnam 'root') eq(root.uid, 0) eq(table.concat({ unix.getpwuid(0, 'name', 'uid', 'gid') }, ' '), 'root 0 0') eq(select(2, unix.getpwnam 'nobody_has_this_name'), 'no such user') eq(select(2, unix.getgrgid(987654)), 'no such group') local g0 = unix.getgrgid(0, 'name') eq(unix.getgrnam(g0).gid, 0)
assert(type(unix.getgroups()) == 'table') assert(unix.getrusage('self').utime >= 0) assert(unix.uname().sysname and #{ unix.uname('sysname', 'machine') } == 2) eq(unix.issetugid ~= nil, true) assert(unix.isatty(unix.open '/dev/null') == false) assert(unix.strsignal(unix.SIGTERM):lower():find 'terminat')
eq(unix.timegm { year = 2026, month = 12, day = 25, hour = 1, min = 2, sec = 3 }, 1798160523) assert(math.abs(unix.timegm() - os.time()) < 2) do local a, b = unix.clock_gettime('realtime', true) assert(math.type(a) == 'integer' and b < 1000000000 and math.abs(a - os.time()) < 2) end assert(unix.tzset())
local e0 = {} for k, v in pairs(unix.environ) do e0[k] = v end eq(e0.EXT_VAR, os.getenv 'EXT_VAR') eq(unix.LOG_MASK(unix.LOG_ERR), 1 << unix.LOG_ERR) eq(unix.xor(6, 3), 5) assert(#unix.arc4random_buf(1000) == 1000 and unix.arc4random_uniform(0) == 0 and not pcall(unix.arc4random_buf, -1)) assert(unix.arc4random_stir())
do local m = unix.posix_openpt() if m then assert(unix.grantpt(m) and unix.unlockpt(m) and unix.ptsname(m):find '^/dev/') unix.close(m) end end
do local many, ids = {}, {} for i = 1, 200 do many[i], ids[i] = 'size', i end eq(select('#', unix.stat(f 'a', table.unpack(many))), 200) if unix.getuid() ~= 0 then eq(unix.setgroups(ids), false) end end          -- long lists

-- signals belong to the script: what it asks for it reads back, the app's handlers stay out of sight and come back afterwards
eq(unix.sigaction(unix.SIGUSR1, nil, true).handler, unix.SIG_DFL) assert(unix.sigaction(unix.SIGUSR1, { handler = unix.SIG_IGN }) == true) local old = unix.sigaction(unix.SIGUSR1, { handler = unix.SIG_DFL }, true) assert(old.handler == unix.SIG_IGN and old.handler ~= unix.SIG_DFL)
fails(unix.EINVAL, nil, unix.sigaction(unix.SIGKILL, { handler = unix.SIG_IGN })) fails(unix.EINVAL, nil, unix.sigaction(unix.SIGUSR1, { handler = unix.SIG_ERR })) unix.sigaction(unix.SIGTERM, { handler = unix.SIG_IGN }) assert(unix.raise(unix.SIGTERM) == true) assert(unix.kill(unix.getpid(), unix.SIGTERM) == true)
do local hits, P = 0, require 'posix.signal' P.signal(P.SIGUSR2, function() hits = hits + 1 end) local mine = unix.sigaction(unix.SIGUSR2, { handler = unix.SIG_IGN }, true) unix.raise(unix.SIGUSR2) eq(hits, 0) unix.sigaction(unix.SIGUSR2, mine) unix.raise(unix.SIGUSR2) eq(hits, 1, 'handler of posix.signal put back') end
local set = unix.sigemptyset() unix.sigaddset(set, unix.SIGALRM, unix.SIGUSR1) assert(unix.sigismember(set, unix.SIGUSR1) and not unix.sigismember(unix.sigdelset(unix.sigfillset(), unix.SIGINT), unix.SIGINT))
local before = assert(unix.sigprocmask(unix.SIG_BLOCK, set)) assert(not unix.sigismember(before, unix.SIGUSR1)) assert(unix.sigismember(unix.sigprocmask(), unix.SIGUSR1)) unix.raise(unix.SIGUSR1) unix.kill(unix.getpid(), 0) eq(unix.sigwait(set), unix.SIGUSR1)                 -- held back, not lost
eq(unix.alarm(1), 0) do local t0, got, info = unix.clock_gettime(), unix.sigtimedwait(set, 5) eq(got, unix.SIGALRM) eq(info.signo, got) assert(unix.clock_gettime() - t0 < 3) end fails(unix.EAGAIN, nil, unix.sigtimedwait({ unix.SIGUSR1 }, 0.05)) unix.sigprocmask(unix.SIG_SETMASK, before)
-- sleep lets other tasks run
do local n = 0 thread.dispatch(function() for _ = 1, 20 do n = n + 1 sys.msleep(20) end end) eq(unix.sleep(1), 0) assert(n >= 15, 'other tasks during sleep: ' .. n) end
-- a program in place of the child, with exactly the environment that is given
do local a, b = unix.pipe() local kid = unix.fork() if kid == 0 then unix.dup2(b, 1) unix.execve('/usr/bin/env', { 'env' }, { 'ONLY=this' }) unix._exit(9) end if kid then unix.close(b) eq(unix.read(a, 1000), 'ONLY=this\n') eq(select(3, unix.wait()), 0) end end
fails(unix.ENOENT, false, unix.execl(f 'no-such-program', 'x')) fails(unix.ENOENT, false, unix.execvp('no-such-program-here', { 'x' }))

-- left behind on purpose: tests/extlibs.c finds nothing of it when the script has ended
unix.umask(0) unix.setenv('UX_LEFT', '1') unix.environ.UX_LEFT2 = '2' eq(os.getenv 'UX_LEFT2', '2') unix.unsetenv 'EXT_VAR' unix.setlocale(unix.LC_ALL, 'C') local nof = unix.getrlimit 'nofile' unix.setrlimit('nofile', nof - 1) unix.openlog 'ux_test' unix.setlogmask(unix.LOG_UPTO(unix.LOG_ERR)) unix.flockfile(io.stdout)
unix.sigaction(unix.SIGUSR1, { handler = unix.SIG_IGN }) unix.sigaction(unix.SIGPIPE, { handler = unix.SIG_DFL }) unix.sigprocmask(unix.SIG_BLOCK, '*') unix.chdir '/'
do local o = unix.open(f 'out', 'w') assert(unix.dup2(o, 1) == 1) io.stdout:write 'to the file' unix.close(2) end
UX_KEEP = { unix.open(f 'a'), unix.dup(1), unix.socket(unix.AF_INET, unix.SOCK_DGRAM), unix.opendir(dir), unix.fopen(f 'a'), unix.fcntl(0, unix.F_DUPFD, 50), unix.posix_openpt(), unix.socketpair(unix.AF_UNIX, unix.SOCK_STREAM) } unix.pipe()
setmetatable({}, { __gc = function() UX_LATE = unix.opendir(dir) unix.open(f 'a') end })
