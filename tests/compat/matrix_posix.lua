-- posix (with its submodules) and unix, called on a folder, pipes and loopback sockets of its own: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_matrix_d'
do local S0 = S function S(v, d) if type(v) == 'string' then v = v:gsub('/private' .. D:gsub('%p', '%%%0'), '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>') end return S0(v, d) end end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function put(p, s) local f = assert(io.open(p, 'w')) f:write(s) f:close() return p end
function get(p) local f = io.open(p) if not f then return nil end local s = f:read('a') f:close() return s end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
px = require 'posix'
un = require 'posix.unistd' ux = require 'unix' de = require 'posix.deprecated' so = require 'posix.sys.socket' ti = require 'posix.time' te = require 'posix.termio' sl = require 'posix.stdlib' st = require 'posix.sys.stat' sy = require 'posix.syslog' ba = require 'posix._base' co = require 'posix.compat'
lfs.mkdir(D)
function P(f) local r, w = px.pipe() local a = table.pack(pcall(f, r, w)) px.close(r) px.close(w) return table.unpack(a, 1, a.n) end
function F(f, fl) put(D .. '/p.txt', 'hello') local fd = px.open(D .. '/p.txt', fl or px.O_RDWR) local a = table.pack(pcall(f, fd)) px.close(fd) return table.unpack(a, 1, a.n) end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
T(un.getpid()), T(un.getppid()), T(un.getpgrp()), T(un.gethostid()) => "number" , "number" , "number" , "nil string"
F(function(fd) local a = un.dup(fd) local r = a > fd and px.read(a, 5) px.close(a) return r end) => true , "hello"
F(function(fd) local a = un.dup2(fd, 77) local r = px.read(77, 5) px.close(77) return a, r end) => true , 77 , "hello"
un.dup(-1) => nil , "Bad file descriptor" , 9
un.dup2(-1, 78) => nil , "Bad file descriptor" , 9
un.dup() => ERR "[string \"return un.dup()\"]:1: bad argument #1 to 'dup' (integer expected, got no value)"
un.dup('x') => ERR "[string \"return un.dup('x')\"]:1: bad argument #1 to 'dup' (integer expected, got string)"
F(function(fd) return un.fsync(fd), un.ftruncate(fd, 2), get(D .. '/p.txt') end) => true , 0 , 0 , "he"
un.fsync(-1) => nil , "Bad file descriptor" , 9
un.ftruncate(-1, 0) => nil , "Bad file descriptor" , 9
un.ftruncate(0) => ERR "[string \"return un.ftruncate(0)\"]:1: bad argument #2 to 'ftruncate' (integer expected, got no value)"
un.truncate(put(D .. '/p.txt', 'hello'), 3), get(D .. '/p.txt') => 0 , "hel"
un.truncate(D .. '/none', 3) => nil , "No such file or directory" , 2
un.truncate(D .. '/p.txt', -1) => nil , "Invalid argument" , 22
un.truncate(D .. '/p.txt') => ERR "[string \"return un.truncate(D .. '/p.txt')\"]:1: bad argument #2 to 'truncate' (integer expected, got no value)"
P(function(r, w) return un.isatty(r) end) => true , nil , "isatty: Inappropriate ioctl for device" , 25
un.isatty(-1) => nil , "isatty: Bad file descriptor" , 9
un.isatty() => ERR "[string \"return un.isatty()\"]:1: bad argument #1 to 'isatty' (integer expected, got no value)"
P(function(r, w) return un.ttyname(r) end) => true , nil , "ttyname: Inappropriate ioctl for device" , 25
un.link(D .. '/p.txt', D .. '/p2'), get(D .. '/p2'), un.unlink(D .. '/p2') -- SAFE_PATH => 0 , "hel" , 0
un.link(D .. '/p.txt', D .. '/p3', true), un.readlink(D .. '/p3'), un.unlink(D .. '/p3') -- SAFE_PATH => ?
un.link(D .. '/none', D .. '/p4') => nil , "No such file or directory" , 2
un.link('a') => ERR "[string \"return un.link('a')\"]:1: bad argument #2 to 'link' (string expected, got no value)"
un.readlink(D .. '/p.txt') => nil , "<D>/p.txt: not a symbolic link" , 22
un.readlink(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
un.readlink() => ERR "[string \"return un.readlink()\"]:1: bad argument #1 to 'readlink' (string expected, got no value)"
un.linkat(px.AT_FDCWD or -2, D .. '/p.txt', px.AT_FDCWD or -2, D .. '/p5', 0), un.unlink(D .. '/p5') -- SAFE_PATH => 0 , 0
un.linkat(1, 'a') => ERR "[string \"return un.linkat(1, 'a')\"]:1: bad argument #3 to 'linkat' (integer expected, got no value)"
un.unlink(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
un.unlink() => ERR "[string \"return un.unlink()\"]:1: bad argument #1 to 'unlink' (string expected, got no value)"
un.sleep(0) => 0
un.sleep('x') => ERR "[string \"return un.sleep('x')\"]:1: bad argument #1 to 'sleep' (integer expected, got string)"
un.nice(0) => ?
un.nice('x') => ERR "[string \"return un.nice('x')\"]:1: bad argument #1 to 'nice' (integer expected, got string)"
un.getopt and (function() local o = {} for r, a, i in un.getopt({[0]='p', '-a', '-b', 'v', 'rest'}, 'ab:') do o[#o + 1] = tostring(r) .. tostring(a) .. tostring(i) end return table.concat(o, ' ') end)() => "anil2 bv4"
(function() local o = {} for r, a, i in un.getopt({'-z', '-b'}, ':b:') do o[#o + 1] = tostring(r) .. tostring(a) .. tostring(i) end return table.concat(o, ' ') end)() => ERR "[string \"return (function() local o = {} for r, a, i i...\"]:1: bad argument #-1 to 'getopt' (string expected, got nil)"
un.getopt() => ERR "[string \"return un.getopt()\"]:1: bad argument #1 to 'getopt' (list expected, got no value)"
T(un.getgroups()), T(un.getlogin()) => "table" , "string"
un.chown(put(D .. '/p.txt', 'a'), -1, -1) => 0
un.chown(D .. '/none', -1, -1) => nil , "<D>/none: No such file or directory" , 2
un.chown(D .. '/p.txt', 'no_such_user_x', -1) => 0
un.lchown(D .. '/none', -1, -1) => nil , "<D>/none: No such file or directory" , 2
un.lchown(D .. '/p.txt') => 0
un.chdir(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
(un.chdir()) => ERR "[string \"return (un.chdir())\"]:1: bad argument #1 to 'chdir' (string expected, got no value)"
un.tcgetpgrp(-1) => nil , "Bad file descriptor" , 9
un.tcsetpgrp(-1, 1) => nil , "Bad file descriptor" , 9
un.tcsetpgrp(1) => ERR "[string \"return un.tcsetpgrp(1)\"]:1: bad argument #2 to 'tcsetpgrp' (integer expected, got no value)"
un.setpid('q', 1) => ERR "[string \"return un.setpid('q', 1)\"]:1: bad argument #1 to 'setpid' (invalid id option 'q')"
un.setpid('p') => ERR "[string \"return un.setpid('p')\"]:1: bad argument #2 to 'setpid' (integer expected, got no value)"
T(un.sync()) => ""
T(px.getpid()), T(px.getppid()), T(px.getpgrp()), T(px.gethostid()) => "table" , "number" , "number" , "nil string"
F(function(fd) local a = px.dup(fd) local r = a > fd and px.read(a, 5) px.close(a) return r end) => true , "hello"
F(function(fd) local a = px.dup2(fd, 77) local r = px.read(77, 5) px.close(77) return a, r end) => true , 77 , "hello"
px.dup(-1) => nil , "Bad file descriptor" , 9
px.dup2(-1, 78) => nil , "Bad file descriptor" , 9
px.dup() => ERR "[string \"return px.dup()\"]:1: bad argument #1 to 'dup' (integer expected, got no value)"
px.dup('x') => ERR "[string \"return px.dup('x')\"]:1: bad argument #1 to 'dup' (integer expected, got string)"
F(function(fd) return px.fsync(fd), px.ftruncate(fd, 2), get(D .. '/p.txt') end) => true , 0 , 0 , "he"
px.fsync(-1) => nil , "Bad file descriptor" , 9
px.ftruncate(-1, 0) => nil , "Bad file descriptor" , 9
px.ftruncate(0) => ERR "[string \"return px.ftruncate(0)\"]:1: bad argument #2 to 'ftruncate' (integer expected, got no value)"
px.truncate(put(D .. '/p.txt', 'hello'), 3), get(D .. '/p.txt') => 0 , "hel"
px.truncate(D .. '/none', 3) => nil , "No such file or directory" , 2
px.truncate(D .. '/p.txt', -1) => nil , "Invalid argument" , 22
px.truncate(D .. '/p.txt') => ERR "[string \"return px.truncate(D .. '/p.txt')\"]:1: bad argument #2 to 'truncate' (integer expected, got no value)"
P(function(r, w) return px.isatty(r) end) => true , nil , "isatty: Inappropriate ioctl for device" , 25
px.isatty(-1) => nil , "isatty: Bad file descriptor" , 9
px.isatty() => ERR "[string \"return px.isatty()\"]:1: bad argument #1 to 'isatty' (integer expected, got no value)"
P(function(r, w) return px.ttyname(r) end) => true , nil , "ttyname: Inappropriate ioctl for device" , 25
px.link(D .. '/p.txt', D .. '/p2'), get(D .. '/p2'), px.unlink(D .. '/p2') -- SAFE_PATH => 0 , "hel" , 0
px.link(D .. '/p.txt', D .. '/p3', true), px.readlink(D .. '/p3'), px.unlink(D .. '/p3') -- SAFE_PATH => ?
px.link(D .. '/none', D .. '/p4') => nil , "No such file or directory" , 2
px.link('a') => ERR "[string \"return px.link('a')\"]:1: bad argument #2 to 'link' (string expected, got no value)"
px.readlink(D .. '/p.txt') => nil , "<D>/p.txt: not a symbolic link" , 22
px.readlink(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
px.readlink() => ERR "[string \"return px.readlink()\"]:1: bad argument #1 to 'readlink' (string expected, got no value)"
px.linkat(px.AT_FDCWD or -2, D .. '/p.txt', px.AT_FDCWD or -2, D .. '/p5', 0), px.unlink(D .. '/p5') -- SAFE_PATH => 0 , 0
px.linkat(1, 'a') => ERR "[string \"return px.linkat(1, 'a')\"]:1: bad argument #3 to 'linkat' (integer expected, got no value)"
px.unlink(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
px.unlink() => ERR "[string \"return px.unlink()\"]:1: bad argument #1 to 'unlink' (string expected, got no value)"
px.sleep(0) => 0
px.sleep('x') => ERR "[string \"return px.sleep('x')\"]:1: bad argument #1 to 'sleep' (integer expected, got string)"
px.nice(0) => ?
px.nice('x') => ERR "[string \"return px.nice('x')\"]:1: bad argument #1 to 'nice' (integer expected, got string)"
px.getopt and (function() local o = {} for r, a, i in px.getopt({[0]='p', '-a', '-b', 'v', 'rest'}, 'ab:') do o[#o + 1] = tostring(r) .. tostring(a) .. tostring(i) end return table.concat(o, ' ') end)() => "anil2 bv4"
(function() local o = {} for r, a, i in px.getopt({'-z', '-b'}, ':b:') do o[#o + 1] = tostring(r) .. tostring(a) .. tostring(i) end return table.concat(o, ' ') end)() => ERR "[string \"return (function() local o = {} for r, a, i i...\"]:1: bad argument #-1 to 'getopt' (string expected, got nil)"
px.getopt() => ERR "[string \"return px.getopt()\"]:1: bad argument #1 to 'getopt' (list expected, got no value)"
T(px.getgroups()), T(px.getlogin()) => "table" , "string"
px.chown(put(D .. '/p.txt', 'a'), -1, -1) => 0
px.chown(D .. '/none', -1, -1) => nil , "<D>/none: No such file or directory" , 2
px.chown(D .. '/p.txt', 'no_such_user_x', -1) => 0
px.lchown(D .. '/none', -1, -1) => nil , "<D>/none: No such file or directory" , 2
px.lchown(D .. '/p.txt') => 0
px.chdir(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
(px.chdir()) => ERR "[string \"return (px.chdir())\"]:1: bad argument #1 to 'chdir' (string expected, got no value)"
px.tcgetpgrp(-1) => nil , "Bad file descriptor" , 9
px.tcsetpgrp(-1, 1) => nil , "Bad file descriptor" , 9
px.tcsetpgrp(1) => ERR "[string \"return px.tcsetpgrp(1)\"]:1: bad argument #2 to 'tcsetpgrp' (integer expected, got no value)"
px.setpid('q', 1) => ERR "[string \"return px.setpid('q', 1)\"]:1: bad argument #1 to 'setpid' (invalid id option 'q')"
px.setpid('p') => ERR "[string \"return px.setpid('p')\"]:1: bad argument #2 to 'setpid' (integer expected, got no value)"
T(px.sync()) => ""
un.pathconf('/', un._PC_NAME_MAX), un.pathconf('/', un._PC_PATH_MAX) => ?
un.pathconf(D .. '/none', un._PC_NAME_MAX) => -1
un.pathconf('/') => ERR "[string \"return un.pathconf('/')\"]:1: bad argument #2 to 'pathconf' (integer expected, got no value)"
T(un.sysconf(un._SC_PAGESIZE)), un.sysconf(un._SC_CLK_TCK), un.sysconf(-5) => "number" , 100 , -1
un.sysconf() => ERR "[string \"return un.sysconf()\"]:1: bad argument #1 to 'sysconf' (integer expected, got no value)"
K(px.pathconf('/')) => "CHOWN_RESTRICTED:number LINK_MAX:number MAX_CANON:number MAX_INPUT:number NAME_MAX:number NO_TRUNC:number PATH_MAX:number PIPE_BUF:number VDISABLE:number"
px.pathconf('/', 'NAME_MAX') => 255
px.pathconf('/', 'xx') => ERR "bad argument #2 to 'pathconf' (invalid option 'xx')"
K(px.sysconf()) => "ARG_MAX:number CHILD_MAX:number CLK_TCK:number JOB_CONTROL:number NGROUPS_MAX:number OPEN_MAX:number PAGESIZE:number SAVED_IDS:number STREAM_MAX:number TZNAME_MAX:number VERSION:number"
px.sysconf('CLK_TCK'), T(px.sysconf('PAGESIZE')) => ?
px.sysconf('xx') => ERR "bad argument #1 to 'sysconf' (invalid option 'xx')"
de.pathconf('/', 'NAME_MAX') => 255
de.sysconf('CLK_TCK') => 100
(function() local s = st.stat(D).st_mode local o = {} for _, n in ipairs { 'S_ISREG', 'S_ISDIR', 'S_ISLNK', 'S_ISCHR', 'S_ISBLK', 'S_ISFIFO', 'S_ISSOCK' } do o[#o + 1] = tostring(px[n](s)) .. tostring(st[n](s)) end return table.concat(o, ' ') end)() => "00 11 00 00 00 00 00"
(function() local s = st.stat('/dev/null').st_mode return px.S_ISCHR(s), px.S_ISBLK(s), px.S_ISREG(s), ux.S_ISCHR(s), ux.S_ISBLK(s), ux.S_ISSOCK(s) end)() => 1 , 0 , 0 , true , false , false
P(function(r) local s = st.fstat(r).st_mode return px.S_ISFIFO(s), px.S_ISSOCK(s) end) => true , 1 , 0
px.S_ISREG() => ERR "[string \"return px.S_ISREG()\"]:1: bad argument #1 to 'S_ISREG' (integer expected, got no value)"
px.S_ISREG('x') => ERR "[string \"return px.S_ISREG('x')\"]:1: bad argument #1 to 'S_ISREG' (integer expected, got string)"
ux.S_ISCHR() => false
px.chmod(D .. '/p.txt', 'rw-------'), px.stat(D .. '/p.txt').mode => 0 , "rw-------"
px.chmod(D .. '/p.txt', 'zz') => ERR "bad argument #2 to 'chmod' (bad mode)"
px.chmod(D .. '/none', 'rw-------') => nil , "<D>/none: No such file or directory" , 2
px.umask(), px.umask('rwxr-xr-x'), px.umask() => ?
px.umask('zz') => ERR "bad argument #1 to 'umask' (bad mode)"
co.chmod(D .. '/p.txt', 'rw-r--r--'), co.umask() => 0 , "rwxr-xr-x"
(function() local fd = px.creat(D .. '/p6', 'rw-r--r--') px.close(fd) return T(fd), px.stat(D .. '/p6').mode, px.unlink(D .. '/p6') end)() -- SAFE_PATH => "number" , "rw-r--r--" , 0
px.creat(D .. '/none/x', 'rw-r--r--') => nil , "<D>/none/x: No such file or directory" , 2
px.creat() => ERR "bad argument #2 to 'creat' (string expected, got no value)"
px.dir(D)[1] ~= nil, #px.dir(D) => true , 3
px.dir(D .. '/none') => ERR "[string \"return px.dir(D .. '/none')\"]:1: bad argument #1 to 'dir' (<D>/none: No such file or directory)"
(function() local o = {} for f in px.files(D) do o[#o + 1] = f end table.sort(o) return table.concat(o, ' ') end)() => ". .. p.txt"
px.files(D .. '/none') => ERR "[string \"return px.files(D .. '/none')\"]:1: bad argument #1 to 'files' (<D>/none: No such file or directory)"
px.dirname('/a/b/c'), px.dirname('a'), px.dirname('/'), px.dirname('') => "/a/b" , "." , "/" , "."
px.dirname() => ERR "[string \"return px.dirname()\"]:1: bad argument #1 to 'dirname' (string expected, got no value)"
F(function(fd) return K(px.fstat(fd)) end) => true , "st_atime:number st_blksize:number st_blocks:number st_ctime:number st_dev:number st_gid:number st_ino:number st_mode:number st_mtime:number st_nlink:number st_rdev:number st_size:number st_uid:number"
px.fstat(-1) => nil , "fstat: Bad file descriptor" , 9
F(function(fd) return px.fstat(fd, 'size') end) => false , "[string \"return F(function(fd) return px.fstat(fd, 'si...\"]:1: bad argument #2 to 'fstat' (no more than 1 argument expected, got 2)"
px.euidaccess(D, 'r'), px.euidaccess(D .. '/none') => 0 , nil , "<D>/none: No such file or directory" , 2
px.euidaccess(D, 'z') => ERR "/var/mobile/Media/1ferver/lua/posix/init.lua:79: bad argument #2 to 'access' (invalid mode option 'z')"
px.rename(put(D .. '/r1', 'x'), D .. '/r2'), get(D .. '/r2'), px.unlink(D .. '/r2') -- SAFE_PATH => 0 , "x" , 0
px.rename(D .. '/none', D .. '/r2') -- SAFE_PATH => nil , "No such file or directory" , 2
px.realpath(D .. '/../') == px.realpath(D .. '/..'), px.realpath(D .. '/none') => true , nil , "realpath: No such file or directory" , 2
sl.realpath(D .. '/p.txt'), sl.realpath(D .. '/none') => ?
sl.realpath() => ERR "[string \"return sl.realpath()\"]:1: bad argument #1 to 'realpath' (string expected, got no value)"
(function() local fd, n = sl.mkstemp(D .. '/tXXXXXX') px.close(fd) return T(fd, n), #n - #D, px.unlink(n) end)() -- SAFE_PATH => "number string" , 8 , 0
sl.mkstemp(D .. '/none/tXXXXXX') => nil , "<D>/none/tXXXXXX: No such file or directory" , 2
sl.mkstemp() => ERR "[string \"return sl.mkstemp()\"]:1: bad argument #1 to 'mkstemp' (string expected, got no value)"
(function() local fd, n = px.mkstemp(D .. '/tXXXXXX') px.close(fd) return T(fd, n), px.unlink(n) end)() -- SAFE_PATH => "number string" , 0
(function() local n = px.mkdtemp(D .. '/dXXXXXX') return T(n), #n - #D, px.rmdir(n) end)() -- SAFE_PATH => ?
F(function(fd) local f = px.fdopen(px.dup(fd), 'r') local n = px.fileno(f) local s = f:read('a') f:close() return T(n), s end) => true , "number" , "hello"
px.fdopen(-1, 'r') => nil , "fdopen: Bad file descriptor" , 9
px.fdopen(1) => ERR "[string \"return px.fdopen(1)\"]:1: bad argument #2 to 'fdopen' (string expected, got no value)"
px.fileno(5) => ERR "[string \"return px.fileno(5)\"]:1: bad argument #1 to 'fileno' (FILE* expected, got number)"
px.fileno() => ERR "[string \"return px.fileno()\"]:1: bad argument #1 to 'fileno' (FILE* expected, got no value)"
K(px.statvfs('/')) => "bavail:number bfree:number blocks:number bsize:number favail:number ffree:number files:number flag:number frsize:number fsid:number namemax:number"
px.statvfs('/none/x') => (none)
T(px.statvfs('/', 'bsize')), px.statvfs('/', 'xx') => ERR "[string \"return T(px.statvfs('/', 'bsize')), px.statvf...\"]:1: bad argument #2 to 'statvfs' (invalid option 'xx')"
K(de.statvfs('/')) => "bavail:number bfree:number blocks:number bsize:number favail:number ffree:number files:number flag:number frsize:number fsid:number namemax:number"
K(px.getrlimit('nofile')) => ?
T(px.getrlimit('nofile')) => ?
px.getrlimit('xx') => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:751: bad argument #1 to 'getrlimit' (invalid option 'xx')"
px.getrlimit() => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:749: bad argument #1 to 'lower' (string expected, got nil)"
T(de.getrlimit('core')) => "number number"
(function() local a, b = px.getrlimit('core') return px.setrlimit('core', a, b) end)() => 0
px.setrlimit('xx', 1, 1) => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:894: bad argument #1 to 'setrlimit' (invalid option 'xx')"
de.setrlimit('xx') => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:894: bad argument #1 to 'setrlimit' (invalid option 'xx')"
K(px.getpasswd(px.getuid())) => "dir:string gid:number name:string passwd:string shell:string uid:number"
T(px.getpasswd('mobile', 'dir')), px.getpasswd('no_such_user_x') => ?
px.getpasswd({}) => (none)
K(px.getpwnam('root')), px.getpwnam('root').pw_uid, px.getpwnam('no_such_user_x') => "pw_dir:string pw_gid:number pw_name:string pw_passwd:string pw_shell:string pw_uid:number" , 0 , nil
px.getpwuid(0).pw_name, px.getpwuid(0).pw_dir ~= nil, px.getpwuid(987654) => "root" , true , nil
px.getpwnam() => ERR "[string \"return px.getpwnam()\"]:1: bad argument #1 to 'getpwnam' (string expected, got no value)"
px.getpwuid('x') => ERR "[string \"return px.getpwuid('x')\"]:1: bad argument #1 to 'getpwuid' (integer expected, got string)"
K(px.getgrgid(0)), px.getgrgid(987654) => "gr_gid:number gr_mem:table gr_name:string" , nil
px.getgrgid() => ERR "[string \"return px.getgrgid()\"]:1: bad argument #1 to 'getgrgid' (integer expected, got no value)"
px.getgrnam('no_such_group_x') => nil
px.getgrnam() => ERR "[string \"return px.getgrnam()\"]:1: bad argument #1 to 'getgrnam' (string expected, got no value)"
(function() px.setpwent() local a = px.getpwent() px.endpwent() return K(a) end)() => "pw_dir:string pw_gid:number pw_name:string pw_passwd:string pw_shell:string pw_uid:number"
(function() px.setgrent() local a = px.getgrent() px.endgrent() return K(a) end)() => "gr_gid:number gr_mem:table gr_name:string"
K(px.getgroup(0)), px.getgroup('no_such_group_x') => "gid:number mem:table name:string"
K(de.getpasswd(0)) => "dir:string gid:number name:string passwd:string shell:string uid:number"
K(px.getpid()), K(de.getpid()) => "egid:number euid:number gid:number pgrp:number pid:number ppid:number uid:number" , "egid:number euid:number gid:number pgrp:number pid:number ppid:number uid:number"
px.getpid('xx') => ERR "bad argument #1 to 'getpid' (invalid option 'xx')"
T(px.getpid('pid')), px.getpid('pid') == un.getpid() => "number" , true
K(px.gettimeofday()), K(de.gettimeofday()) => "sec:number usec:number" , "sec:number usec:number"
T(px.hostid()), T(de.hostid()) => "nil string" , "nil string"
px.isprint('a'), px.isprint('\n'), px.isgraph and px.isgraph(' ') => true , false , false
px.isprint() => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:797: bad argument #1 to 'isprint' (string expected, got no value)"
px.isprint('ab') => true
de.isprint('a') => true
px.fnmatch('*.txt', 'a.txt'), px.fnmatch('*.txt', 'a.lua') => true , false
de.fnmatch('*.txt', 'a.txt') => true
de.fnmatch('*', '.a', px.FNM_PERIOD) => false
K(px.localtime(0)), K(px.gmtime(0)), K(de.localtime(0)) => "day:number hour:number is_dst:boolean min:number month:number monthday:number sec:number weekday:number year:number yearday:number" , "day:number hour:number is_dst:boolean min:number month:number monthday:number sec:number weekday:number year:number yearday:number" , "day:number hour:number is_dst:boolean min:number month:number monthday:number sec:number weekday:number year:number yearday:number"
px.mktime(px.localtime(86400)), de.mktime(de.localtime(86400)) => 86400 , 86400
px.mktime({}) => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:150: attempt to perform arithmetic on a nil value (field 'month')"
px.mktime() => ?
px.strftime('%Y-%m-%d', px.gmtime(0)) => "1970-01-01"
px.strptime('2020-02-03', '%Y-%m-%d') => {day=3, hour=0, is_dst=false, min=0, month=2, monthday=3, sec=0, weekday=1, year=2020, yearday=33} , 11
px.strptime('x', '%Y') => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:163: attempt to index a nil value (local 'posixtm')"
px.strptime('x') => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:954: bad argument #2 to 'strptime' (string expected, got nil)"
de.strptime('2020-02-03', '%Y-%m-%d') => {day=3, hour=0, is_dst=false, min=0, month=2, monthday=3, sec=0, weekday=1, year=2020, yearday=33} , 11
px.nanosleep(0, 1) => 0
de.nanosleep(0, 1) => 0
px.nanosleep('x') => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:835: bad argument #1 to 'nanosleep' (integer expected for field 'tv_sec', got string)"
K(px.times()), T(px.times('elapsed')), K(de.times()) => "cstime:number cutime:number elapsed:number stime:number utime:number" , "number" , "cstime:number cutime:number elapsed:number stime:number utime:number"
px.times('xx') => ERR "bad argument #1 to 'times' (invalid option 'xx')"
K(ti.localtime(0)), ti.gmtime(86400).tm_mday, ti.gmtime(86400).tm_year => "tm_hour:number tm_isdst:number tm_mday:number tm_min:number tm_mon:number tm_sec:number tm_wday:number tm_yday:number tm_year:number" , 2 , 70
ti.mktime(ti.localtime(86400)), ti.strftime('%Y-%m-%d %H:%M:%S', ti.gmtime(86400)) => 86400 , "1970-01-02 00:00:00"
ti.gmtime() => ERR "[string \"return ti.gmtime()\"]:1: bad argument #1 to 'gmtime' (integer expected, got no value)"
ti.localtime('x') => ERR "[string \"return ti.localtime('x')\"]:1: bad argument #1 to 'localtime' (integer expected, got string)"
ti.mktime() => ERR "[string \"return ti.mktime()\"]:1: bad argument #1 to 'mktime' (table expected, got no value)"
ti.mktime({ tm_year = 70, tm_mon = 0, tm_mday = 2, tm_hour = 0, tm_min = 0, tm_sec = 0 }) - ti.mktime({ tm_year = 70, tm_mon = 0, tm_mday = 1, tm_hour = 0, tm_min = 0, tm_sec = 0 }) => ERR "[string \"return ti.mktime({ tm_year = 70, tm_mon = 0, ...\"]:1: attempt to perform arithmetic on a nil value"
ti.mktime({ zz = 1 }) => ERR "[string \"return ti.mktime({ zz = 1 })\"]:1: bad argument #1 to 'mktime' (invalid field name 'zz')"
ti.strftime('%Y') => ERR "[string \"return ti.strftime('%Y')\"]:1: bad argument #2 to 'strftime' (table expected, got no value)"
ti.strftime() => ERR "[string \"return ti.strftime()\"]:1: bad argument #1 to 'strftime' (string expected, got no value)"
(function() local t, i = ti.strptime('2020-02-03 04:05', '%Y-%m-%d %H:%M') return t.tm_year, t.tm_mon, t.tm_mday, t.tm_hour, t.tm_min, i end)() => 120 , 1 , 3 , 4 , 5 , 17
ti.strptime('x', '%Y') => (none)
ti.strptime('x') => ERR "[string \"return ti.strptime('x')\"]:1: bad argument #2 to 'strptime' (string expected, got no value)"
T(ti.time()), ti.time(1) => ERR "[string \"return T(ti.time()), ti.time(1)\"]:1: bad argument #1 to 'time' (no more than 0 arguments expected, got 1)"
ti.nanosleep({ tv_sec = 0, tv_nsec = 1 }) => 0
ti.nanosleep() => ERR "[string \"return ti.nanosleep()\"]:1: bad argument #1 to 'nanosleep' (table expected, got no value)"
ti.nanosleep({ tv_sec = -1, tv_nsec = 0 }) => nil , "nanosleep: Invalid argument" , 22
(function() local r = px.timeradd({ sec = 1, usec = 600000 }, { sec = 2, usec = 500000 }) return r.sec, r.usec, S(px.timersub({ sec = 3, usec = 100000 }, { sec = 1, usec = 200000 })) end)() => 4 , 100000 , "{sec=1, usec=900000}"
px.timeradd({ sec = 1, usec = 1 }) => ERR "/var/mobile/Media/1ferver/lua/posix/init.lua:256: attempt to index a nil value (local 'y')"
px.timercmp and px.timercmp({ sec = 1, usec = 0 }, { sec = 2, usec = 0 }) => -1
px.set_errno(2), px.errno() => nil , "No such file or directory" , 2
px.set_errno('x') => ERR "[string \"return px.set_errno('x')\"]:1: bad argument #1 to 'set_errno' (integer expected, got string)"
px.kill(px.getpid('pid'), 0) -- SAFE_CALL => 0
(px.killpg('x')) => ERR "[string \"return (px.killpg('x'))\"]:1: bad argument #1 to 'killpg' (integer expected, got string)"
P(function(r, w) return te.tcgetattr(r) end) => true , nil , "Inappropriate ioctl for device" , 25
te.tcgetattr(-1) => nil , "Bad file descriptor" , 9
te.tcgetattr() => ERR "[string \"return te.tcgetattr()\"]:1: bad argument #1 to 'tcgetattr' (integer expected, got no value)"
te.tcsetattr(-1, 0, {}) => ERR "attempt to index a nil value"
te.tcsetattr(-1) => ERR "[string \"return te.tcsetattr(-1)\"]:1: bad argument #2 to 'tcsetattr' (integer expected, got no value)"
te.tcdrain(-1) => nil , "Bad file descriptor" , 9
te.tcflow(-1, 0) => ?
te.tcflush(-1, 0) => ?
te.tcsendbreak(-1, 0) => nil , "Bad file descriptor" , 9
te.tcgetwinsize and te.tcgetwinsize(-1) => nil
te.tcsetwinsize and te.tcsetwinsize(-1, {}) => nil
px.tcgetattr(-1) => nil , "Bad file descriptor" , 9
px.tcdrain(-1) => nil , "Bad file descriptor" , 9
px.tcflow(-1, 0) => ?
px.tcflush(-1, 0) => ?
px.tcsendbreak(-1, 0) => nil , "Bad file descriptor" , 9
px.tcsetattr(-1, 0, {}) => ERR "attempt to index a nil value"
px.tcgetwinsize and px.tcgetwinsize(-1) => nil
px.tcsetwinsize and px.tcsetwinsize(-1, {}) => nil
T(px.ctermid()), px.ctermid() => "string" , "/dev/tty"
sl.ptsname(-1) => nil , "getptsname: Bad file descriptor" , 9
sl.grantpt(-1) => nil , "grantpt: Bad file descriptor" , 9
sl.unlockpt(-1) => nil , "unlockpt: Bad file descriptor" , 9
px.ptsname(-1) => nil , "getptsname: Bad file descriptor" , 9
px.grantpt(-1) => nil , "grantpt: Bad file descriptor" , 9
px.unlockpt(-1) => nil , "unlockpt: Bad file descriptor" , 9
sy.openlog(), sy.closelog() => ERR "[string \"return sy.openlog(), sy.closelog()\"]:1: bad argument #1 to 'openlog' (string expected, got no value)"
sy.openlog('x', sy.LOG_PID, sy.LOG_USER), sy.LOG_MASK(3), sy.closelog() => nil , 8
sy.LOG_MASK() => ERR "[string \"return sy.LOG_MASK()\"]:1: bad argument #1 to 'LOG_MASK' (integer expected, got no value)"
(function() local a = sy.setlogmask(8) local b = sy.setlogmask(a) return T(a), b end)() => "number" , 8
sy.setlogmask('x') => ERR "[string \"return sy.setlogmask('x')\"]:1: bad argument #1 to 'setlogmask' (integer or nil expected, got string)"
px.LOG_MASK(3), px.closelog() => 8
px.openlog('x', 'c', px.LOG_USER), px.closelog() => nil
px.openlog('x', 'zz') => ERR "/var/mobile/Media/1ferver/lua/posix/deprecated.lua:859: bad argument #2 to 'openlog' (invalid openlog option 'z')"
de.openlog('x'), px.closelog() => nil
px.setlogmask(), T(px.setlogmask(255)) => 255 , "number"
co.setlogmask() => -2147483648
ux.closelog() => (none)
ba.band(12, 10), ba.bor(12, 10), ba.bnot(0) => 8 , 14 , -1
ba.pushmode(420), ba.pushmode(511) => "rw-r--r--" , "rwxrwxrwx"
ba.argerror('fn', 2, 'why') => ERR "bad argument #2 to 'fn' (why)"
ba.argscheck and T(ba.argscheck) => "function"
K(so.getaddrinfo('127.0.0.1', '80', { family = so.AF_INET, socktype = so.SOCK_STREAM })[1]) => "addr:string family:number port:number protocol:number socktype:number"
so.getaddrinfo('127.0.0.1', 'no_such_service_x', { family = so.AF_INET }) => ?
so.getaddrinfo() => ERR "[string \"return so.getaddrinfo()\"]:1: bad argument #2 to 'getaddrinfo' (integer or string expected, got no value)"
T(so.if_nametoindex('lo0'), 1), so.if_nametoindex('nope9') => ?
so.if_nametoindex() => ERR "[string \"return so.if_nametoindex()\"]:1: bad argument #1 to 'if_nametoindex' (string expected, got no value)"
so.socket(-1, -1, 0) => ?
so.socket() => ERR "[string \"return so.socket()\"]:1: bad argument #1 to 'socket' (integer expected, got no value)"
so.accept(-1) => nil , "accept: Bad file descriptor" , 9
so.bind(-1, { family = so.AF_INET, addr = '127.0.0.1', port = 0 }) => nil , "bind: Bad file descriptor" , 9
so.connect(-1, { family = so.AF_INET, addr = '127.0.0.1', port = 1 }) => nil , "connect: Bad file descriptor" , 9
so.listen(-1, 1) => nil , "listen: Bad file descriptor" , 9
so.shutdown(-1, so.SHUT_RD) => nil , "shutdown: Bad file descriptor" , 9
so.getsockname(-1) => nil , "getsockname: Bad file descriptor" , 9
so.getpeername(-1) => nil , "getpeername: Bad file descriptor" , 9
so.getsockopt(-1, so.SOL_SOCKET, so.SO_TYPE) => nil , "getsockopt: Bad file descriptor" , 9
so.setsockopt(-1, so.SOL_SOCKET, so.SO_REUSEADDR, 1) => nil , "setsockopt: Bad file descriptor" , 9
so.recvfrom(-1, 10) => nil , "Bad file descriptor" , 9
so.sendto(-1, 'x', { family = so.AF_INET, addr = '127.0.0.1', port = 1 }) => nil , "sendto: Bad file descriptor" , 9
so.bind(-1, {}) => ERR "[string \"return so.bind(-1, {})\"]:1: bad argument #2 to 'bind' (integer expected for field 'family', got no value)"
so.bind(-1) => ERR "[string \"return so.bind(-1)\"]:1: bad argument #2 to 'bind' (table expected, got no value)"
(function() local s = so.socket(so.AF_INET, so.SOCK_STREAM, 0) so.setsockopt(s, so.SOL_SOCKET, so.SO_REUSEADDR, 1) local b = so.bind(s, { family = so.AF_INET, addr = '127.0.0.1', port = 0 }) local l = so.listen(s, 1) local n = so.getsockname(s) local c = so.socket(so.AF_INET, so.SOCK_STREAM, 0) local k = so.connect(c, n) local a, pa = so.accept(s) so.send(c, 'hey') local g = so.recv(a, 10) local pn = so.getpeername(c) local t = so.getsockopt(s, so.SOL_SOCKET, so.SO_REUSEADDR) local sh = so.shutdown(c, so.SHUT_WR) local e = so.recv(a, 10) px.close(a) px.close(c) px.close(s) return b, l, K(n), k, K(pa), g, pn.port == n.port, t ~= 0, sh, e end)() => 0 , 0 , "addr:string family:number port:number" , 0 , "addr:string family:number port:number" , "hey" , true , true , 0 , ""
(function() local a, b = so.socket(so.AF_INET, so.SOCK_DGRAM, 0), so.socket(so.AF_INET, so.SOCK_DGRAM, 0) so.bind(a, { family = so.AF_INET, addr = '127.0.0.1', port = 0 }) local n = so.getsockname(a) local s = so.sendto(b, 'udp', n) local d, f = so.recvfrom(a, 10) px.close(a) px.close(b) return s, d, K(f) end)() => 3 , "udp" , "addr:string family:number port:number"
(function() local s = px.socket(px.AF_INET, px.SOCK_DGRAM, 0) local b = px.bind(s, { family = px.AF_INET, addr = '127.0.0.1', port = 0 }) local n = px.getsockname(s) local o = px.setsockopt(s, px.SOL_SOCKET, px.SO_REUSEADDR, 1) local t = T(px.getsockopt(s, px.SOL_SOCKET, px.SO_TYPE)) local c = px.connect(s, n) local e = px.sendto(s, 'x', n) local d = px.shutdown(s, px.SHUT_RD) px.close(s) return b, K(n), o, t, c, T(e), T(d) end)() => ?
px.accept(-1) => nil , "accept: Bad file descriptor" , 9
px.listen(-1, 1) => nil , "listen: Bad file descriptor" , 9
px.getpeername(-1) => nil , "getpeername: Bad file descriptor" , 9
px.recvfrom(-1, 1) => nil , "Bad file descriptor" , 9
K(px.getaddrinfo('127.0.0.1', '80', { family = px.AF_INET, socktype = px.SOCK_STREAM })[1]) => "addr:string family:number port:number protocol:number socktype:number"
px.if_nametoindex('nope9') => ?
de.connect(-1, { family = px.AF_INET, addr = '127.0.0.1', port = 1 }) => nil , "connect: Bad file descriptor" , 9
de.bind(-1, { family = px.AF_INET, addr = '127.0.0.1', port = 0 }) => nil , "bind: Bad file descriptor" , 9
px.exec() -- SAFE_CALL => ?
px.execp() -- SAFE_CALL => ?
px.execx() -- SAFE_CALL => ERR "/var/mobile/Media/1ferver/lua/posix/init.lua:124: attempt to call a nil value (local 'task')"
(un.exec()) => ERR "[string \"return (un.exec())\"]:1: bad argument #1 to 'exec' (string expected, got no value)"
(un.execp()) => ERR "[string \"return (un.execp())\"]:1: bad argument #1 to 'execp' (string expected, got no value)"
de.exec() -- SAFE_CALL => ?
de.execp() -- SAFE_CALL => ?
(ux.execlp()) => ERR "[string \"return (ux.execlp())\"]:1: bad argument #1 to 'execlp' (string expected, got no value)"
T(ux.getprogname()), ux.issetugid() => ?
ux.ioctl() => ERR "[string \"return ux.ioctl()\"]:1: bad argument #1 to 'ioctl' (no file descriptor specified)"
ux.ioctl(-1, 1) => ERR "[string \"return ux.ioctl(-1, 1)\"]:1: bad argument #1 to 'ioctl' (bad file descriptor (-1))"
ux.setegid() => ERR "[string \"return ux.setegid()\"]:1: bad argument #1 to 'setegid' (value expected)"
ux.seteuid() => ERR "[string \"return ux.seteuid()\"]:1: bad argument #1 to 'seteuid' (value expected)"
ux.setgid() => ERR "[string \"return ux.setgid()\"]:1: bad argument #1 to 'setgid' (value expected)"
ux.setuid() => ERR "[string \"return ux.setuid()\"]:1: bad argument #1 to 'setuid' (value expected)"
ux.setegid(ux.getegid()), ux.seteuid(ux.geteuid()) => true , true
ux.setegid('no_such_group_x') => ERR "[string \"return ux.setegid('no_such_group_x')\"]:1: no_such_group_x: no such group"
ux.seteuid('no_such_user_x') => ERR "[string \"return ux.seteuid('no_such_user_x')\"]:1: no_such_user_x: no such user"
ux.setpgid('x') => ERR "[string \"return ux.setpgid('x')\"]:1: bad argument #1 to 'setpgid' (number expected, got string)"
ux.tcgetpgrp(-1) => ERR "[string \"return ux.tcgetpgrp(-1)\"]:1: bad argument #1 to 'tcgetpgrp' (bad file descriptor (-1))"
ux.tcsetpgrp(-1, 1) => ERR "[string \"return ux.tcsetpgrp(-1, 1)\"]:1: bad argument #1 to 'tcsetpgrp' (bad file descriptor (-1))"
ux.tcgetsid(-1) => ERR "[string \"return ux.tcgetsid(-1)\"]:1: bad argument #1 to 'tcgetsid' (bad file descriptor (-1))"
ux.syslog() => ERR "[string \"return ux.syslog()\"]:1: bad argument #1 to 'syslog' (number expected, got no value)"
px.unlink(D .. '/p.txt') -- SAFE_PATH => 0
lfs.rmdir(D) -- SAFE_PATH => true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
