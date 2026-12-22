-- require('unix') — tập con tương thích của wahern/lunix (README + doc/lunix.tex), tự viết; phần C ở extlibs.c.
-- Quy ước lỗi của lunix: hàm trả giá trị -> nil, thông báo, errno; hàm chỉ báo xong -> false, thông báo, errno; sai kiểu tham số -> ném lỗi.
-- Mọi thao tác nằm trong hộp cát của ứng dụng (iOS từ chối -> EPERM/EACCES). Thư mục làm việc và umask được trả lại khi script kết thúc.
-- Khác lunix: chmod ký hiệu tính từ quyền hiện tại như chmod(1); không nhận số mô tả tệp; sleep dừng được và để tác vụ khác chạy.
-- fork/exec*/kill/setuid…: iOS không cho ứng dụng, ném "unix.<x>: chưa hỗ trợ trong XtouchPR".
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
-- Đổi biến môi trường tác động cả ứng dụng; engine cũng không có os.setenv.
for _, n in ipairs {'setenv', 'unsetenv', 'fork', 'execve', 'execl', 'execlp', 'execvp', '_exit', 'exit', 'kill', 'raise', 'wait', 'waitpid', 'alarm', 'chroot', 'setuid', 'seteuid', 'setgid', 'setegid',
  'setgroups', 'setsid', 'setpgid', 'setrlimit', 'getrlimit', 'getrusage', 'sigaction', 'sigprocmask', 'sigwait', 'sigtimedwait', 'sigfillset', 'sigemptyset', 'sigaddset', 'sigdelset', 'sigismember',
  'open', 'openat', 'close', 'read', 'write', 'pread', 'pwrite', 'lseek', 'dup', 'dup2', 'dup3', 'pipe', 'fpipe', 'fcntl', 'ioctl', 'poll', 'fdopen', 'fdup', 'fileno', 'fopen', 'fopenat', 'fsync', 'fdatasync',
  'flockfile', 'ftrylockfile', 'funlockfile', 'lockf', 'isatty', 'mkfifo', 'mkfifoat', 'mkdirat', 'renameat', 'unlinkat', 'symlinkat', 'readlinkat', 'fstatat', 'faccessat', 'opendir', 'fdopendir', 'readdir',
  'rewinddir', 'closedir', 'socket', 'socketpair', 'bind', 'listen', 'accept', 'connect', 'shutdown', 'send', 'sendto', 'sendtofrom', 'recv', 'recvfrom', 'recvfromto', 'setsockopt', 'getsockname', 'getpeername',
  'getaddrinfo', 'getnameinfo', 'gai_strerror', 'getpwnam', 'getpwuid', 'getgrnam', 'getgrgid', 'getgroups', 'getpgid', 'getpgrp', 'getopt', 'fnmatch', 'regcomp', 'regexec', 'regerror', 'regfree', 'strsignal',
  'sysconf', 'pathconf', 'fpathconf', 'syslog', 'openlog', 'closelog', 'setlogmask', 'setlocale', 'timegm', 'tzset', 'issetugid', 'posix_fallocate', 'posix_fadvise', 'tcgetpgrp', 'tcsetpgrp', 'tcgetsid',
  'posix_openpt', 'posix_fopenpt', 'grantpt', 'unlockpt', 'ptsname'} do
  M[n] = function() error('unix.' .. n .. ': chưa hỗ trợ trong XtouchPR', 2) end
end
return M
