-- Valid calls of lunix and lua-openssl functions that other tests only call with wrong arguments; programs are started in a child, what they wrote is read back.
local unix = require 'unix' local dir = os.getenv 'EXT_DIR' .. '/ready'
local function eq(a, b, n) if a ~= b then error(('%s: %q, expected %q'):format(n, tostring(a), tostring(b)), 2) end end
assert(unix.mkdir(dir)) eq((unix.rmdir(dir)), true, 'rmdir') local r, e, c = unix.rmdir(dir) eq(r, false, 'rmdir again') eq(c, unix.ENOENT, 'rmdir errno') eq(e, unix.strerror(unix.ENOENT), 'rmdir reason')
-- f runs in a child with its output in a pipe
local function child(f)
  local rd, wr = assert(unix.pipe()) local pid = assert(unix.fork())
  if pid == 0 then unix.dup2(wr, 1) unix.close(rd) unix.close(wr) pcall(f) unix._exit(99) end
  unix.close(wr) local s = '' repeat local d = unix.read(rd, 4096) s = s .. (d or '') until not d or d == '' unix.close(rd) local _, how, code = unix.waitpid(pid) return s, how, code
end
local function run(n, want, f) local s, how, code = child(f) eq(s, want, n) eq(how, 'exited', n .. ' end') eq(code, 0, n .. ' status') end
run('execl', 'một 2', function() unix.execl('/bin/echo', 'echo', '-n', 'một', '2') end)
run('execlp', 'xyz', function() unix.execlp('echo', 'echo', '-n', 'xyz') end)
run('execvp', 'a b', function() unix.execvp('echo', { 'echo', '-n', 'a b' }) end)
run('execve', 'A=1\nB=hai\n', function() unix.execve('/usr/bin/env', { 'env' }, { 'A=1', 'B=hai' }) end)
eq(select(3, child(function() unix.exit(7) end)), 7, 'exit') eq(select(3, child(function() unix.exit(false) end)), 1, 'exit(false)')
do local r2, _, c2 = unix.execve('/none/none', { 'x' }) eq(r2, false, 'execve none') eq(c2, unix.ENOENT, 'execve errno') end
-- identity and groups: the same values again, in a child because the group of processes changes
eq((child(function() local ok = unix.setuid(unix.getuid()) and unix.setgid(unix.getgid()) and unix.setpgid(0, 0) and unix.getpgid(0) == unix.getpid() io.stdout:write(tostring(ok)) io.stdout:flush() unix.write(1, ok and '' or 'no') end)), 'true', 'setuid, setgid, setpgid')
do local soft, hard = unix.getrlimit(unix.RLIMIT_NOFILE) assert(soft) eq((unix.setrlimit(unix.RLIMIT_NOFILE, soft, hard)), soft, 'setrlimit') eq((unix.getrlimit(unix.RLIMIT_NOFILE)), soft, 'getrlimit') end
-- a folder and a pipe are no terminals
do
  local a, b = assert(unix.pipe()) for _, n in ipairs { 'tcgetpgrp', 'tcgetsid' } do local v, _, k = unix[n](a) assert(not v, n) eq(k, unix.ENOTTY, n) end local v, _, k = unix.tcsetpgrp(a, unix.getpgrp()) assert(not v, 'tcsetpgrp') eq(k, unix.ENOTTY, 'tcsetpgrp') unix.close(a) unix.close(b)
  local m = unix.posix_openpt and unix.posix_openpt(unix.O_RDWR | unix.O_NOCTTY) if m then unix.grantpt(m) unix.unlockpt(m) unix.close(m) end
end
-- openssl: sources over a descriptor
local o = require 'openssl' if o.version() ~= 'XtouchPR-subset' then
  local rd, wr = assert(unix.pipe()) local w = o.bio.fd(wr, 0) assert(w:write 'qua ống') local got = o.bio.fd(rd, 0):read(64) eq(got, 'qua ống', 'bio.fd') unix.close(rd) unix.close(wr)
  file.writes(dir .. '.cnf', '[s]\nk = v\n') local ok, conf = pcall(o.lhash_read, file.reads(dir .. '.cnf')) assert(ok and conf, conf) eq(conf:get_string('s', 'k'), 'v', 'lhash_read') local rnd = o.rand_write(dir .. '.rnd') assert(rnd and file.size(dir .. '.rnd') > 0, 'rand_write') os.remove(dir .. '.rnd') os.remove(dir .. '.cnf')
end
-- sqlite objects as text
do
  local sqlite = require 'lsqlite3' local function text(v) return getmetatable(v).__tostring(v) end local db = sqlite.open_memory() assert(text(db):find('^sqlite database'), text(db)) local vm = db:prepare 'select 1' assert(text(vm):find('^sqlite virtual machine'), text(vm)) vm:finalize() local seen
  db:create_function('f', 0, function(ctx) seen = text(ctx) ctx:result_int(1) end) db:exec 'select f()' assert(seen:find('^sqlite function context'), seen) db:close() assert(text(db):find 'closed', text(db))
end
sys.log('MATRIX OK')
