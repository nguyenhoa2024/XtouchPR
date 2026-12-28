-- Names of the std part whose behaviour in the original could not be recorded: checked against upstream documentation (luaposix, lua-zlib, POSIX) and our own description (docs/COMPAT-STD.md).
-- The refusals for "/", an empty path or "every process" are NOT exercised here: a mistake in them would hurt the machine that runs the test. They are short enough to be read (sys.rm_rf in std.lua, l_kill in std_proc.c).
local function eq(a, b, w) if a ~= b then error((w and w .. ': ' or '') .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function bad(want, f, ...) local ok, e = pcall(f, ...) if ok or not tostring(e):find(want, 1, true) then error('expected an error with "' .. want .. '", got ' .. tostring(ok) .. ' ' .. tostring(e), 2) end end
local D = file.currentdir() .. '/new/' file.mkdir_p(D)
local function wait_for(path, text) for _ = 1, 100 do if file.reads(path) == text then return true end sys.msleep(20) end error('no ' .. path, 2) end

-- compression
for _, s in ipairs { 'a', ('hello '):rep(5000), ('\0\1\2\255'):rep(9) } do eq(string.inflate(string.deflate(s)), s) eq(string.unlzma(string.lzma(s)), s) eq(string.unlzma(string.lzma(s, 1)), s) end
eq(string.lzma('hello hello hello hello'):sub(1, 13), ']\0\0\128\0' .. ('\255'):rep(8)) eq(string.crc32('abc'), utils.crc32('abc')) eq(string.crc32('c', string.crc32('ab')), string.crc32('abc'))
local zl = require 'zlib' local packed = zl.deflate()('hello', 'finish') eq(packed:byte(1), 0x78) eq((zl.inflate()(packed)), 'hello') eq(zl.crc32()('abc'), 891568578) eq((zl.inflate()((zl.deflate(9, 31)(('x'):rep(1e5), 'finish')))), ('x'):rep(1e5))

-- os.run, io.popen, dpopen
local ok, how, code, out, err = os.run('cat; echo e >&2; exit 4') eq(ok, false) eq(how, 'exit') eq(code, 4) eq(out, '') eq(err, 'e\n')
ok, how, code = os.run('sleep 20', 0.2) eq(ok, false) eq(how, 'killed') eq(code, 9)
eq(#select(4, os.run('head -c 3000000 /dev/zero')), 3000000)
local f = io.popen("cat > '" .. D .. "w'", 'w') f:write(('line\n'):rep(50000)) eq(f:close(), true) eq(file.size(D .. 'w'), 250000) bad('invalid mode', io.popen, 'true', 'q')
f = io.popen('echo 12 abc; echo z') eq(f:read('n'), 12) eq(f:read('l'), ' abc') eq(f:read('L'), 'z\n') eq(f:read('l'), nil) eq(select(3, f:close()), 0)
local p = dpopen.open('tr a-z A-Z') assert(dpopen.isdpopen(p) and not dpopen.isdpopen(io.stdout) and dpopen.getpid(p) > 1) p:write('abc\n', 'de\n') dpopen.wclose(p) eq(p:read('l'), 'ABC') eq(p:read('a'), 'DE\n') eq(p:read('l'), nil) eq(select(3, dpopen.close(p)), 0) bad('attempt to use a closed file', dpopen.close, p)
assert(math.type(start_daemon('echo daemon > "' .. D .. 'dm"')) == 'integer') wait_for(D .. 'dm', 'daemon\n')
assert(start_daemon_write('cat > "' .. D .. 'dw"', 'text')) wait_for(D .. 'dw', 'text')

-- sys.task: the examples of the handbook. Streams nobody asked for before launch() are pipes too
do
  local a, b = sys.task(jbroot('/usr/bin/gzip'), '-fc'), sys.task(jbroot('/usr/bin/gzip'), '-dfc') b:set_stdin(a:stdout()) b:launch() a:launch() a:stdin():write('你好世界') a:stdin():wclose() a:wait_until_exit() b:wait_until_exit() eq(b:stdout():read(), '你好世界')
  local t = sys.task('/bin/sh', '-c', 'cat; echo out; echo err >&2; exit 3') t:set_stdin('/dev/null') t:launch() local o = {} while t:is_running() do o[#o + 1] = t:stdout():read('nb') sys.msleep(5) end t:wait_until_exit() o[#o + 1] = t:stdout():read('nb') eq(table.concat(o), 'out\n') eq(t:stderr():read('nb'), 'err\n') eq(t:termination_status(), 3)
  t = sys.task('/bin/sh', '-c', 'cat; i=0; while [ $i -lt 30000 ]; do echo 0123456789; i=$((i+1)); done') t:launch() t:wait_until_exit() eq(#t:stdout():read(), 330000) eq(t:stdout():read(), '') eq(t:termination_status(), 0)      -- more than a pipe holds, input nobody writes
end
local comp, decomp = sys.task(jbroot('/usr/bin/gzip'), '-fc'), sys.task(jbroot('/usr/bin/gzip'), '-dfc') decomp:set_stdin(comp:stdout()) comp:stdin() decomp:stdout() eq(comp:pid(), 0) eq(comp:is_running(), false) eq(comp:termination_status(), nil)
decomp:launch() comp:launch() assert(comp:pid() > 1) comp:stdin():write('你好世界') eq(comp:stdin():wclose(), true) eq((comp:stdin():wclose()), true) comp:wait_until_exit() decomp:wait_until_exit() eq(decomp:stdout():read(), '你好世界') eq(comp:termination_status(), 0) eq(comp:termination_reason(), 'exit')
local t = sys.task('/bin/sh', '-c', 'echo $V; pwd') t:set_env { V = 'x y' } t:set_work_dir(D) t:set_stdout(D .. 'out') t:set_stderr('/dev/null') t:launch() bad('task is launched', t.set_env, t, {}) t:wait_until_exit() eq(file.reads(D .. 'out'), 'x y\n' .. sys.realpath(D) .. '\n')
t = sys.task('/bin/sleep', '20') t:launch() eq(t:is_running(), true) eq(t:terminate(), true) t:wait_until_exit() eq(t:termination_status(), 15) eq(t:is_running(), false) eq(t:terminate(), true) eq(select(2, sys.task('/khong/co'):launch()), 'The file “co” couldn’t be opened because there is no such file.')

-- environment, locale, temporary names, identity
eq(select('#', os.setenv('STD_T', 'a b')), 0) eq(os.getenv('STD_T'), 'a b') eq(select(4, os.run('printf %s "$STD_T"')), 'a b') os.setenv('STD_T', 'no', false) eq(os.getenv('STD_T'), 'no') eq(pcall(os.setenv, 'STD_T', nil), false) eq(os.getenv('STD_T'), 'no')
eq(os.setlocale(), 'C') eq(os.setlocale('xx_YY'), nil) local n = os.tmpname() eq(file.exists(n), 'file') assert(os.remove(n)) eq(sys.getuid(), sys.geteuid()) eq(pcall(sys.getpgid), false) eq(sys.getpgid(99999999), -1)
file.mkdir_p(D .. 'x/y') eq(sys.rm_rf(D .. 'x'), true) eq(file.exists(D .. 'x'), false) eq(select(2, sys.rm_rf(D .. 'khong')), '“khong” couldn’t be removed.') assert(sys.remove_all_xattrs(D .. 'w')) eq((sys.remove_all_xattrs(D .. 'khong')), false)

-- signals act on the script, not on the app
local px, seen = require 'posix', 0 eq(sys.signal(px.SIGUSR1, function(s) seen = s end), 'SIG_DFL') px.raise(px.SIGUSR1) eq(seen, px.SIGUSR1)
assert(type(sys.signal(px.SIGUSR1, 1)) == 'function') eq(px.raise(px.SIGUSR1), 0) eq(sys.signal(px.SIGUSR1, 0), 'SIG_IGN') eq(sys.nohup(), true)
seen = 0 px.signal(px.SIGALRM, function() seen = 1 end) eq(px.alarm(1), 0) local t0 = sys.tick() while seen == 0 and sys.tick() - t0 < 3000 do sys.msleep(10) end eq(seen, 1, 'alarm') eq(px.alarm(0), 0)

-- posix: a sample of the submodules
eq(px.stat(D, 'type'), 'directory') eq(px.S_ISDIR(px.lstat(D).st_mode) ~= 0, true) eq(px.basename('/a/b.c'), 'b.c') eq(px.fnmatch('*.lua', 'a.lua'), true) eq(require('posix.fnmatch').fnmatch('*.lua', 'a.lua'), 0) eq(px.getenv('NOPE_X'), nil) eq(px.isgraph('a'), true) eq(require('posix.unistd').getcwd(), file.currentdir()) assert(px.version:find('luaposix 36.3', 1, true))
local fd = assert(px.open(D .. 'px', px.O_CREAT | px.O_RDWR, 'rw-r--r--')) eq(px.write(fd, 'hello'), 5) eq(px.lseek(fd, 0, px.SEEK_SET), 0) eq(px.read(fd, 9), 'hello') eq(px.fcntl(fd, px.F_SETLKW, { l_type = px.F_WRLCK, l_whence = px.SEEK_SET, l_start = 0, l_len = 0 }), 0) eq(px.close(fd), 0)
eq(select(3, px.open(D .. 'k/k', px.O_RDONLY)), px.ENOENT) local r, w = px.pipe() px.write(w, 'x') eq(px.rpoll(r, 1000), 1) eq(px.read(r, 1), 'x') eq(px.rpoll(r, 20), 0) px.close(r) px.close(w) eq(px.access('/', 'r'), 0) eq((px.access('/khong', 'r')), nil)
eq(#px.glob(D .. 'p*'), 1) eq(px.strftime('%Y', px.gmtime(0)), '1970') eq(px.mkdir(D .. 'pd'), 0) eq(px.rmdir(D .. 'pd'), 0)
eq(px.spawn { 'sh', '-c', 'exit 3' }, 3) local pp = px.popen({ 'echo', 'a b' }, 'r') eq(px.read(pp.fd, 99), 'a b\n') eq(px.pclose(pp), 'exited') pp = px.popen_pipeline({ { 'echo', 'abc' }, { 'tr', 'a-z', 'A-Z' } }, 'r') eq(px.read(pp.fd, 99), 'ABC\n') px.pclose(pp)
local s1, s2 = px.socketpair(px.AF_UNIX, px.SOCK_STREAM, 0) eq(px.send(s1, 'hi'), 2) eq(px.recv(s2, 9), 'hi') px.close(s1) px.close(s2) eq(px.timercmp({ sec = 2 }, { sec = 1 }), 1) eq(px.uname('%s'), sys.utsname().sysname)
local kid = px.fork() if kid == 0 then px._exit(7) end local wp, why, st = px.wait(kid) eq(wp, kid) eq(why, 'exited') eq(st, 7) kid = fork_dostring('local a = ... require("posix")._exit(a + 1)', 4) eq(select(3, px.wait(kid)), 5)
kid = px.fork() if kid == 0 then px.execp('sh', { '-c', 'exit 9' }) end eq(select(3, px.wait(kid)), 9)

-- debug next to the engine's hook
local lines = 0 debug.sethook(function() lines = lines + 1 end, 'l') local a = 1
a = 2 debug.sethook() assert(lines >= 1) eq(debug.gethook(), nil) local up = 5 local function fu() return up end eq(debug.getupvalue(fu, 1), 'up') debug.setupvalue(fu, 1, 6) eq(fu(), 6) eq(debug.getlocal(1, 1) ~= nil, true) assert(debug.getmetatable('').__index == string) assert(debug.getmetatable(image.new(2, 2)).__gc == nil)
assert(debug.getregistry()._LOADED.string == string) debug.setmetatable(5, { __index = { half = function(x) return x / 2 end } }) eq((8):half(), 4.0) debug.setmetatable(5, nil) eq(debug.upvalueid(fu, 1), debug.upvalueid(fu, 1))
eq(maxline_pcall(50, function(x) return x end, 3), true) local mo, me = maxline_pcall(20, function() while true do local x = 1
end end) eq(mo, false) assert(me:find('too many line (max 20)', 1, true), me) mo = maxline_pcall(10, error, 'x') eq(mo, false)
eq(load(lua_closure_dump(function(x) return x + 1 end))(2), 3) eq((load('\27Lua5')), nil) eq(load(string.dump(function() return zzz end), 'n', 'b', { zzz = 8 })(), 8)

-- package, require
eq(#package.searchers, 4) bad("module 'khong.co' not found:", require, 'khong.co') table.insert(package.searchers, function(name) if name == 'ao' then return function() return { v = 1 } end end end) eq(require('ao').v, 1) table.remove(package.searchers) eq(select(3, package.loadlib('/khong/co.so', 'x')), 'open') assert(type(package.cpath) == 'string')

-- argchecker, make_print, table_deep, functor, print.limit
-- the first three, functor and print: observed_cx.lua, compared with the original
eq(require('table_deep').deep_copy, table.deep_copy) eq(table.load_string(require('table_deep').dump_t { 1, a = 2 }).a, 2)

-- thread
local log = {} local id = thread.dispatch(function() log[#log + 1] = 1 thread.sleep(30) log[#log + 1] = 2 end) sys.msleep(5) eq(#log, 1) thread.notify(id) sys.msleep(5) eq(#log, 1) thread.wait(id) eq(#log, 2) thread.dispatch(function() log[#log + 1] = 3 thread.exit() log[#log + 1] = 4 end) sys.msleep(5) eq(#log, 3)
eq(thread.disabled(), false) thread.set_daemon(thread.dispatch(function() sys.msleep(1e9) end), true)

-- the rest
assert(#get_environ() > 0 and get_exe_path():sub(1, #get_exe_dir()) == get_exe_dir()) assert(mach_absolute_time() <= mach_absolute_time()) eq(XXTHomeDirectory(), XXT_HOME_PATH .. '/') eq(xxtouch_ping(), sys.getpid()) eq((launch_submit({})), false) eq((xxtouch_restart()), false) eq(fix_xxt_dirs_permissions(), true) eq(select(2, run_with_mobile_sync(function(x) return x end, 3)), 3) bad('number expected, got no value', spin_lock) for _, n in ipairs { 0, 5, 4096, 70001, 1 << 46 } do bad('not the address of a 32-bit lock', spin_trylock, n) end
file.remove(D)
-- sys.task: program and arguments given afterwards, as observed on 25 Dec 2026
do local t = sys.task() eq(t:getpid(), 0) eq(t:set_exe_path('/bin/echo'), true) eq(t:exe_path(), '/bin/echo') eq(#t:args(), 0) eq(t:set_args { 'a', 'b c', 3 }, true) eq(table.concat(t:args(), ','), 'a,b c,3')
  bad('table expected, got string', t.set_args, t, 'x', 'y') bad('table expected, got no value', t.set_args, t) bad('table expected, got nil', t.set_args, t, nil) bad('string expected, got no value', t.set_exe_path, t) bad('string expected, got table', t.set_exe_path, t, {})
  eq(t:launch(), true) eq(t:getpid() == t:pid() and t:getpid() > 0, true) bad('task is launched', t.set_args, t, {}) t:wait_until_exit() eq(t:stdout():read(), 'a b c 3\n')
  t = sys.task0('/bin/sh', '-c', 'echo $0') eq(table.concat(t:args(), ','), '-c,echo $0') eq(t:set_args { '-c', 'echo $0 $V', 'name' }, true) eq(t:set_env { V = 5 }, true) t:launch() t:wait_until_exit() local p = t:stdout() eq(p:read(3), 'nam') eq(p:read(), 'e 5\n') t:release() bad('task is destroyed', t.pid, t) end
-- modules that scripts require by name
for _, n in ipairs { 'accelerometer', 'app', 'clear', 'device', 'file', 'ftp', 'http', 'image', 'json', 'key', 'pasteboard', 'plist', 'screen', 'sys', 'thread', 'touch', 'utils', 'vpnconf', 'webview', 'xpp' } do local ok, m = pcall(require, n) if not ok or m ~= _G[n] then error('require ' .. n .. ': ' .. tostring(m)) end end
do local d = file.currentdir() .. '/noexec' assert(file.mkdir_p(d .. '/a/b')) require('no_os_execute').rm_rf(d) eq(file.exists(d), false) end
