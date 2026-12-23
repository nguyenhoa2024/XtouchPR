-- require('unix') — tập con tương thích của wahern/lunix (README + doc/lunix.tex), tự viết; phần C ở extlibs.c.
-- Quy ước lỗi của lunix: hàm trả giá trị -> nil, thông báo, errno; hàm chỉ báo xong -> false, thông báo, errno; sai kiểu tham số -> ném lỗi.
-- Mọi thao tác nằm trong hộp cát của ứng dụng (iOS từ chối -> EPERM/EACCES). Thư mục làm việc và umask được trả lại khi script kết thúc.
-- Khác lunix: chmod ký hiệu tính từ quyền hiện tại như chmod(1); không nhận số mô tả tệp; sleep dừng được và để tác vụ khác chạy.
-- Names that are not implemented raise "unix.<x>: chưa hỗ trợ trong XtouchPR".
local _, X = ...
local M = X.unix

local msleep, getenv = sys.msleep, os.getenv

local function int(v, i, fn, lo, hi)
  local n = math.tointeger(v) if not n or n < lo or n > hi then error(('bad argument #%d to \'%s\' (số nguyên %d..%d)'):format(i, fn, lo, hi), 3) end return n
end
function M.sleep(n) msleep(int(n, 1, 'sleep', 0, 0xFFFFFFFF) * 1000) return 0 end                 -- số giây còn lại: luôn 0 (bấm Dừng thì ném lỗi)
function M.getenv(name) if type(name) ~= 'string' then error('bad argument #1 to \'getenv\' (string expected)', 2) end return getenv(name) end
function M.getprogname() return 'XtouchPR' end
function M.arc4random() return (string.unpack('<I4', X.random(4))) end
function M.arc4random_buf(n)
  local t = {} n = int(n, 1, 'arc4random_buf', 0, 64 << 20)
  while n > 0 do local k = math.min(n, 1 << 20) t[#t + 1], n = X.random(k), n - k end
  return table.concat(t)
end
function M.arc4random_stir() return true end
function M.arc4random_uniform(n)                                       -- [0, n-1], bỏ mẫu để không lệch
  if n == nil then return M.arc4random() end
  n = int(n, 1, 'arc4random_uniform', 0, 1 << 32) if n < 2 then return 0 end
  local limit, r = (1 << 32) - (1 << 32) % n
  repeat r = M.arc4random() until r < limit
  return r % n
end
local BITS = math.maxinteger
function M.bitand(a, b) return int(a, 1, 'bitand', math.mininteger, BITS) & int(b, 2, 'bitand', math.mininteger, BITS) end
function M.bitor(a, b) return int(a, 1, 'bitor', math.mininteger, BITS) | int(b, 2, 'bitor', math.mininteger, BITS) end
function M.xor(a, b) return int(a, 1, 'xor', math.mininteger, BITS) ~ int(b, 2, 'xor', math.mininteger, BITS) end
function M.compl(a) return ~int(a, 1, 'compl', math.mininteger, BITS) end
for n, bits in pairs {S_ISREG = M.S_IFREG, S_ISDIR = M.S_IFDIR, S_ISLNK = M.S_IFLNK, S_ISFIFO = M.S_IFIFO, S_ISSOCK = M.S_IFSOCK, S_ISCHR = M.S_IFCHR, S_ISBLK = M.S_IFBLK} do
  M[n] = function(mode) return int(mode, 1, n, 0, 0xFFFFFFFF) & M.S_IFMT == bits end
end
-- unix.getifaddrs([trường, …]): bộ duyệt; mỗi vòng một bảng {name, flags, family, addr, netmask, prefixlen, broadaddr|dstaddr} hoặc các trường đã hỏi.
local IFA = {name = true, flags = true, addr = true, netmask = true, dstaddr = true, broadaddr = true, data = true, family = true, prefixlen = true}
function M.getifaddrs(...)
  local want, n = {...}, select('#', ...)
  for i = 1, n do if not IFA[want[i]] then error(('bad argument #%d to \'getifaddrs\' (invalid option \'%s\')'):format(i, tostring(want[i])), 2) end end
  local list, e, code = X.ifaddrs() if not list then return nil, e, code end
  local i = 0
  return function()
    i = i + 1 local a = list[i]
    if not a or n == 0 then return a end
    local r = {} for k = 1, n do r[k] = a[want[k]] end
    return table.unpack(r, 1, n)
  end
end
-- Processes, descriptors, accounts, limits, terminals: lunix's arguments and results over the posix modules (luaposix, Lua/compat/std_posix.lua), whose dangerous calls act on the script, not on the app.
do
  local U, S, F, W, A, G, R, L, T, E = require 'posix.unistd', require 'posix.signal', require 'posix.fcntl', require 'posix.sys.wait', require 'posix.pwd', require 'posix.grp', require 'posix.sys.resource', require 'posix.syslog', require 'posix.stdlib', require 'posix.errno'
  local function num(v, i, fn) local n = math.tointeger(v) if not n then error(('bad argument #%d to \'%s\' (number expected, got %s)'):format(i, fn, v == nil and 'no value' or type(v)), 3) end return n end
  local function failed(first, code) if not code then return first end return first, (E.errno(code)), code end
  local function value(f) return function(...) local a, _, c = f(...) if a == nil then return failed(nil, c) end return a end end          -- result | nil, message, errno
  local function done(f) return function(...) local a, _, c = f(...) if a == nil or a == false then return failed(false, c) end return true end end      -- true | false, message, errno
  local X_ = {}
  X_.fork, X_.read, X_.write, X_.lseek, X_.dup, X_.dup2, X_.getpgrp = value(U.fork), value(U.read), value(U.write), value(U.lseek), value(U.dup), value(U.dup2), value(U.getpgrp)
  X_.close, X_.fsync, X_.kill, X_.raise, X_.setenv = done(U.close), done(U.fsync), done(S.kill), done(S.raise), done(function(k, v, over) return T.setenv(k, tostring(v), over == nil or (over and over ~= 0)) end)
  X_.unsetenv = done(function(k) return T.setenv(k, nil) end) X_.alarm, X_.sysconf, X_.pathconf = value(U.alarm), value(U.sysconf), value(U.pathconf)
  X_.isatty = function(fd) return U.isatty(num(fd, 1, 'isatty')) == 1 end
  X_.pipe = function() local r, w, c = U.pipe() if not r then return failed(nil, c) end return r, w end
  local MODE = { r = F.O_RDONLY, ['r+'] = F.O_RDWR, w = F.O_WRONLY | F.O_CREAT | F.O_TRUNC, ['w+'] = F.O_RDWR | F.O_CREAT | F.O_TRUNC, a = F.O_WRONLY | F.O_CREAT | F.O_APPEND, ['a+'] = F.O_RDWR | F.O_CREAT | F.O_APPEND }
  X_.open = value(function(path, flags, perm) if type(path) ~= 'string' then error('bad argument #1 to \'open\' (string expected, got ' .. (path == nil and 'no value' or type(path)) .. ')', 3) end
    if type(flags) == 'string' then flags = MODE[flags:gsub('b', '')] or error('bad argument #2 to \'open\' (invalid mode)', 3) end return F.open(path, flags or F.O_RDONLY, perm or 438) end)
  X_.fcntl = value(function(fd, cmd, a) return F.fcntl(num(fd, 1, 'fcntl'), num(cmd, 2, 'fcntl'), a) end)
  local function wait_(pid, opts) local p, why, code = W.wait(pid or -1, opts or 0) if not p then return failed(nil, code) end if p == 0 then return 0 end return p, why, code end
  X_.wait, X_.waitpid = wait_, wait_
  X_._exit, X_.exit = U._exit, function(c) if c == true or c == nil then c = 0 elseif c == false then c = 1 end return U._exit(c) end
  local function run(f) return function(path, argv) local _, _, c = f(path, argv or {}) return failed(false, c) end end
  -- lunix takes argv with the program's name first; luaposix keeps it in [0].
  local function argv(t, path) if type(t) ~= 'table' then return { [0] = path } end local a = { [0] = t[1] or path } for i = 2, #t do a[i - 1] = tostring(t[i]) end return a end
  X_.execvp = function(file, t) return run(U.execp)(file, argv(t, file)) end
  X_.execve = function(path, t, env) if type(env) == 'table' then for k, v in pairs(env) do if type(k) == 'string' then T.setenv(k, tostring(v)) elseif type(v) == 'string' and v:find('=', 1, true) then T.setenv(v:match('^([^=]*)=(.*)$')) end end end return run(U.exec)(path, argv(t, path)) end
  X_.execl, X_.execlp = function(path, ...) return run(U.exec)(path, argv({ ... }, path)) end, function(file, ...) return run(U.execp)(file, argv({ ... }, file)) end
  for _, n in ipairs { 'setuid', 'seteuid', 'setgid', 'setegid' } do X_[n] = function(id) local ok, _, c = sys[n](num(id, 1, n)) if ok then return true end return failed(false, c) end end
  X_.setpgid = function(a, b) local ok, _, c = sys.setpgid(num(a, 1, 'setpgid'), num(b, 2, 'setpgid')) if ok then return true end return failed(false, c) end
  X_.getpgid = function(p) local v, _, c = sys.getpgid(num(p, 1, 'getpgid')) if v then return v end return failed(nil, c) end
  local LIMIT = function(v, fn) if type(v) == 'string' then v = R['RLIMIT_' .. v:upper():gsub('^RLIMIT_', '')] end return num(v, 1, fn) end
  X_.getrlimit = function(what) local t, _, c = R.getrlimit(LIMIT(what, 'getrlimit')) if not t then return failed(nil, c) end return t.rlim_cur, t.rlim_max end
  X_.setrlimit = function(what, cur, max) what = LIMIT(what, 'setrlimit') local t = R.getrlimit(what) local n = { rlim_cur = cur or t.rlim_cur, rlim_max = max or t.rlim_max } local ok, _, c = R.setrlimit(what, n) if ok == nil then return failed(nil, c) end return n.rlim_cur, n.rlim_max end
  X_.mkfifo = done(require 'posix.sys.stat'.mkfifo) X_.getgroups = function() local t, _, c = U.getgroups() if not t then return failed(nil, c) end return table.unpack(t) end
  local function account(by_name, by_id, map, none) return function(who, ...)
    local t if math.type(who) == 'integer' then t = by_id(who) else t = by_name(tostring(who)) end if not t then return nil, none end
    local o = {} for k, v in pairs(map) do o[k] = t[v] end if select('#', ...) == 0 then return o end local want, r = { ... }, {} for i = 1, #want do r[i] = o[want[i]] end return table.unpack(r, 1, #want) end end
  local user = account(A.getpwnam, A.getpwuid, { name = 'pw_name', passwd = 'pw_passwd', uid = 'pw_uid', gid = 'pw_gid', dir = 'pw_dir', shell = 'pw_shell', gecos = 'pw_gecos' }, 'no such user')
  local group = account(G.getgrnam, G.getgrgid, { name = 'gr_name', passwd = 'gr_passwd', gid = 'gr_gid', members = 'gr_mem' }, 'no such group')
  X_.getpwnam, X_.getpwuid, X_.getgrnam, X_.getgrgid = user, user, group, group
  X_.fnmatch = function(p, s, f) return true, require 'posix.fnmatch'.fnmatch(p, s, f) == 0 end X_.syslog, X_.closelog, X_.setlogmask = L.syslog, L.closelog, L.setlogmask X_.openlog = function(id, opt, fac) L.openlog(id, opt or 0, fac or L.LOG_USER) end
  X_.setlocale = function(cat, l) local C = { [M.LC_ALL or -1] = 'all', [M.LC_COLLATE or -2] = 'collate', [M.LC_CTYPE or -3] = 'ctype', [M.LC_MONETARY or -4] = 'monetary', [M.LC_NUMERIC or -5] = 'numeric', [M.LC_TIME or -6] = 'time' } return os.setlocale(l, C[cat] or 'all') end
  X_.tcgetpgrp, X_.posix_openpt, X_.ptsname, X_.grantpt, X_.unlockpt = value(U.tcgetpgrp), value(function(f) return T.openpt(f or F.O_RDWR) end), value(T.ptsname), done(T.grantpt), done(T.unlockpt) X_.tzset = function() return true end
  for n, f in pairs(X_) do M[n] = f end
  for _, m in ipairs { U, S, F, W, R, L, require 'posix.fnmatch' } do for k, v in pairs(m) do if math.type(v) == 'integer' and k:match('^_?[A-Z]') and M[k] == nil then M[k] = v end end end
end
-- Still missing: descriptors for directories, signal sets, sockets (use require 'socket' or 'posix'), regular expressions, setgroups/chroot/setsid.
for _, n in ipairs {'setenv', 'unsetenv', 'fork', 'execve', 'execl', 'execlp', 'execvp', '_exit', 'exit', 'kill', 'raise', 'wait', 'waitpid', 'alarm', 'chroot', 'setuid', 'seteuid', 'setgid', 'setegid',
  'setgroups', 'setsid', 'setpgid', 'setrlimit', 'getrlimit', 'getrusage', 'sigaction', 'sigprocmask', 'sigwait', 'sigtimedwait', 'sigfillset', 'sigemptyset', 'sigaddset', 'sigdelset', 'sigismember',
  'open', 'openat', 'close', 'read', 'write', 'pread', 'pwrite', 'lseek', 'dup', 'dup2', 'dup3', 'pipe', 'fpipe', 'fcntl', 'ioctl', 'poll', 'fdopen', 'fdup', 'fileno', 'fopen', 'fopenat', 'fsync', 'fdatasync',
  'flockfile', 'ftrylockfile', 'funlockfile', 'lockf', 'isatty', 'mkfifo', 'mkfifoat', 'mkdirat', 'renameat', 'unlinkat', 'symlinkat', 'readlinkat', 'fstatat', 'faccessat', 'opendir', 'fdopendir', 'readdir',
  'rewinddir', 'closedir', 'socket', 'socketpair', 'bind', 'listen', 'accept', 'connect', 'shutdown', 'send', 'sendto', 'sendtofrom', 'recv', 'recvfrom', 'recvfromto', 'setsockopt', 'getsockname', 'getpeername',
  'getaddrinfo', 'getnameinfo', 'gai_strerror', 'getpwnam', 'getpwuid', 'getgrnam', 'getgrgid', 'getgroups', 'getpgid', 'getpgrp', 'getopt', 'fnmatch', 'regcomp', 'regexec', 'regerror', 'regfree', 'strsignal',
  'sysconf', 'pathconf', 'fpathconf', 'syslog', 'openlog', 'closelog', 'setlogmask', 'setlocale', 'timegm', 'tzset', 'issetugid', 'posix_fallocate', 'posix_fadvise', 'tcgetpgrp', 'tcsetpgrp', 'tcgetsid',
  'posix_openpt', 'posix_fopenpt', 'grantpt', 'unlockpt', 'ptsname'} do
  if M[n] == nil then M[n] = function() error('unix.' .. n .. ': chưa hỗ trợ trong XtouchPR', 2) end end
end
return M
