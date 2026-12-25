local unix, dir = require('unix'), os.getenv('EXT_DIR')
local d = dir .. '/ux' local function f(n) return d .. '/' .. n end
local function triple(want_nil, code, ...) local a, m, c = ... if want_nil then assert(a == nil) else assert(a == false) end assert( type(m) == 'string' and c == code, tostring(a) .. ' ' .. tostring(m) .. ' ' .. tostring(c)) end
assert(unix.mkdir(d) == true) triple(false, unix.EEXIST, unix.mkdir(d)) triple(false, unix.ENOENT, unix.rmdir(f 'khong'))
local h = assert(io.open(f 'a', 'w')) h:write('12345') h:flush()
-- stat / lstat / truncate, theo đường dẫn và theo tệp io.open
local st = unix.stat(f 'a') assert(st.size == 5 and unix.S_ISREG(st.mode) and not unix.S_ISDIR(st.mode) and st.uid == unix.getuid() and st.nlink == 1 and math.abs(st.mtime - os.time()) < 100)
local size, mode = unix.stat(h, 'size', 'mode') assert(size == 5 and mode == st.mode) assert(unix.truncate(h, 2) and unix.stat(f 'a', 'size') == 2 and unix.truncate(f 'a') and unix.stat(f 'a', 'size') == 0)
h:close() assert(not pcall(unix.stat, h)) triple(false, unix.ENOENT, unix.stat(f 'khong')) assert(not pcall(unix.stat, f 'a', 'khong'))
-- chmod: số nguyên, số thực nguyên, chuỗi bát phân, ký hiệu
local function m(...) assert(unix.chmod(f 'a', ...)) return unix.stat(f 'a', 'mode') & 4095 end
assert(m(420) == 420 and m(6 * 8 ^ 2) == 384 and m('0755') == 493 and m('u-x,go=r') == tonumber('644', 8) and m('a+x') == 493 and m('go-rwx') == 448 and m('g=u') == tonumber('770', 8) and m('u=rw,g=,o=') == 384 and m('+X') == 384)
unix.umask(18) assert(m('+x') == tonumber('711', 8) and m('=r') == tonumber('444', 8)) unix.chmod(f 'a', 420)
assert(m(unix.stat(d, 'mode')) == unix.stat(d, 'mode') & 4095 and m(' u=rw, go=r') == 420)            -- the file type in the number does not matter
for _, bad in ipairs {'z', 'u', 'u+q', -1, 1.5} do assert(not pcall(unix.chmod, f 'a', bad), bad) end assert(not pcall(unix.chmod, f 'a')) triple(false, unix.ENOENT, unix.chmod(f 'khong', 420))
assert(unix.getmode('u+w,g-w', 365) == 493 and unix.getmode('0640') == 416)
-- chown/lchown về chính mình; bỏ trống = giữ nguyên; tên lạ -> ném lỗi
assert(unix.chown(f 'a', unix.getuid(), unix.getgid()) and unix.chown(f 'a') and unix.lchown(f 'a', nil, unix.getgid()) and not pcall(unix.chown, f 'a', 'khong-co-nguoi-nay'))
if unix.getuid() ~= 0 then local ok, _, c = unix.chown(f 'a', 0, 0) assert(ok == false and (c == unix.EPERM or c == unix.EINVAL)) end                    -- EINVAL: inside tests/box.sh there is no user 0
-- liên kết
assert(unix.symlink('a', f 's') and unix.readlink(f 's') == 'a' and unix.S_ISLNK(unix.lstat(f 's').mode) and unix.S_ISREG(unix.stat(f 's').mode)) triple(true, unix.EINVAL, unix.readlink(f 'a'))
assert(unix.link(f 'a', f 'b') and unix.stat(f 'a', 'nlink') == 2 and unix.stat(f 'a', 'ino') == unix.stat(f 'b', 'ino')) assert(unix.realpath(f 's') == unix.realpath(f 'a'))
assert(unix.rename(f 'b', f 'c') and unix.unlink(f 'c') and unix.unlink(f 's')) triple(false, unix.ENOENT, unix.unlink(f 'c')) triple(false, unix.ENOTEMPTY, unix.rmdir(d))
-- access
assert(unix.access(f 'a', unix.R_OK | unix.W_OK) == true and unix.access(f 'a', unix.F_OK)) triple(true, unix.ENOENT, unix.access(f 'khong', unix.F_OK))
-- mkpath, chdir/getcwd
assert(unix.mkpath(f 'x/y/z//') and unix.S_ISDIR(unix.stat(f 'x/y/z').mode) and unix.mkpath(f 'x/y/z')) triple(false, unix.ENOTDIR, unix.mkpath(f 'a/b'))
assert(unix.chdir(f 'x') == true and unix.getcwd() == unix.realpath(f 'x') and unix.S_ISDIR(unix.stat('y').mode)) triple(false, unix.ENOENT, unix.chdir(f 'khong'))
-- umask: trả giá trị cũ, có tác dụng thật; engine trả lại khi script kết thúc (harness kiểm)
unix.umask(63) assert(unix.umask() == 63 and unix.umask(18) == 63 and unix.umask() == 18) unix.umask(63) unix.mkdir(f 'kin') assert(unix.stat(f 'kin', 'mode') & 511 == 448) unix.mkdir(f 'mo', 511) assert(unix.stat(f 'mo', 'mode') & 511 == 448)
-- tiến trình, thời gian, hệ thống
assert(unix.getpid() == sys.getpid() and unix.getppid() > 0 and unix.geteuid() == unix.getuid() and unix.getegid() == unix.getgid())
local t, s, us = unix.gettimeofday(), unix.gettimeofday(true) assert(math.abs(t - os.time()) < 3 and math.type(s) == 'integer' and us < 1000000)
local a, b = unix.clock_gettime('monotonic'), unix.clock_gettime(unix.CLOCK_MONOTONIC) assert(b >= a and math.abs(unix.clock_gettime() - t) < 1 and not pcall(unix.clock_gettime, 'x'))
assert(unix.sleep(0) == 0 and not pcall(unix.sleep, -1)) assert(unix.strerror(unix.ENOENT):lower():find('no such file'))
local un = unix.uname() assert(un.sysname == unix.uname('sysname') and select('#', unix.uname('machine', 'release')) == 2 and #unix.gethostname() > 0)
assert(unix.getenv('EXT_VAR') == 'gia tri' and unix.getenv('KHONG_CO') == nil)
local lo for i in unix.getifaddrs() do if i.addr == '127.0.0.1' then lo = i end end assert(lo and lo.family == unix.AF_INET and lo.prefixlen == 8 and lo.netmask == '255.0.0.0' and lo.flags & unix.IFF_LOOPBACK ~= 0)
for name, fam in unix.getifaddrs('name', 'family') do assert(type(name) == 'string') end assert(not pcall(unix.getifaddrs('xyz')))
assert(#unix.arc4random_buf(20) == 20 and unix.arc4random() < 1 << 32 and unix.arc4random_uniform(10) < 10 and unix.bitand(6, 3) == 2 and unix.bitor(6, 3) == 7 and unix.xor(6, 3) == 5 and unix.compl(0) == -1)
-- processes, descriptors, limits, accounts
do
  local fd = assert(unix.open(f 'moi', 'w+')) assert(unix.write(fd, 'abc') == 3 and unix.lseek(fd, 0, unix.SEEK_SET) == 0 and unix.read(fd, 9) == 'abc' and unix.fsync(fd) == true and unix.close(fd) == true) triple(false, unix.EBADF, unix.close(fd)) triple(true, unix.ENOENT, unix.open(f 'k/k'))
  local r, w = unix.pipe() local kid = unix.fork() if kid == 0 then unix.write(w, 'con') unix._exit(4) end assert(unix.read(r, 9) == 'con') local p, why, st = unix.waitpid(kid) assert(p == kid and why == 'exited' and st == 4) unix.close(r) unix.close(w)
  kid = unix.fork() if kid == 0 then unix.execlp('sh', 'sh', '-c', 'exit 6') end assert(select(3, unix.waitpid(kid)) == 6) assert(unix.setenv('EXT_NEW', 'v') and unix.getenv('EXT_NEW') == 'v' and unix.unsetenv('EXT_NEW') and unix.getenv('EXT_NEW') == nil)
  local cur, max = unix.getrlimit('nofile') assert(cur and max and unix.getrlimit(unix.RLIMIT_NOFILE) == cur) assert(unix.getpwuid(0, 'name') == 'root' and unix.getpwnam('root').uid == 0) assert(select(2, unix.getpwnam('khong_co_ai')) == 'no such user' and unix.WNOHANG and unix.SIGTERM and unix.getpgid(0) == unix.getpgrp())
end
triple(false, unix.EPERM, unix.chroot(d))                                -- the app could not come back
assert(not pcall(unix.stat, -1) and not pcall(unix.unlink, 'a\0b') and not pcall(unix.stat, f 'a', 'khong') and unix.khong_co_ham_nay == nil)
