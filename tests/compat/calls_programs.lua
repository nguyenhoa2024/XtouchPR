-- Commands that start, group and end programs, inside the box of the tests (no other process can be reached). Expectations: what POSIX says of the processes that are left.
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local function err(part, f, ...) local ok, e = pcall(f, ...) if ok or not tostring(e):find(part, 1, true) then error(('want error %q, got %s %s'):format(part, tostring(ok), tostring(e)), 2) end end
local posix, dir = require 'posix', os.tmpname() os.remove(dir) lfs.mkdir(dir)
local function alive(pid) local f = io.open('/proc/' .. pid .. '/stat') local s = f and f:read 'a' if f then f:close() end return s ~= nil and not s:find('%) Z') end
local function gone(pid, n) for _ = 1, 300 do if not alive(pid) then return end sys.msleep(10) end error(n .. ': process ' .. pid .. ' is still there', 2) end
local function appears(p, n) for _ = 1, 300 do local s = file.reads(p) if s and #s > 0 then return s end sys.msleep(10) end error(n .. ': no ' .. p, 2) end
-- in the background: the number of the process, its work is done
do local n, f = 'start_cmd_daemon', start_cmd_daemon
  local out = dir .. '/' .. n local pid, e = f('echo "$((40 + 2))" > ' .. out) assert(math.type(pid) == 'integer' and pid > 1, e) eq(appears(out, n), '42\n', n) gone(pid, n) pid = f { 'sleep', '30' } assert(alive(pid), n) eq(posix.kill(pid, 9), 0, 'kill') gone(pid, n) local p, why = f {} eq(p, nil, n .. ' {}') eq(why, 'no program given', n .. ' {}') p, why = f { '/none/program' } eq(p, nil, n .. ', no such program') assert(why, 'a reason') err('string expected, got no value', f) err('string expected, got boolean', f, true)
end
do local out = dir .. '/w' local pid, e = dpopen.async_run_write('cat > ' .. out, 'gửi\n') assert(math.type(pid) == 'integer' and pid > 1, e) eq(appears(out, 'async_run_write'), 'gửi\n', 'async_run_write') local p, why = dpopen.async_run_write('/none/program', 'x') assert(p == -1 and why or math.type(p) == 'integer') err('string expected', dpopen.async_run_write) err('string expected', dpopen.async_run_write, 'cat') err('string expected', dpopen.async_run_write, 'cat', {}) end
-- root_start: a PC has no root process; the command is not run then
do local out = dir .. '/r' local pid, e = root_start('echo x > ' .. out) eq(pid, nil, 'root_start') eq(e, 'Operation not permitted', 'root_start, its reason') sys.msleep(50) eq(file.exists(out), false, 'nothing ran') err('string expected', root_start) end
-- children of the script
do
  local a, b = assert(posix.fork()) if a == 0 then posix.sleep(30) posix._exit(0) end b = posix.fork() if b == 0 then posix.sleep(30) posix._exit(0) end assert(alive(a) and alive(b)) kill_all_children(9) gone(a, 'kill_all_children') gone(b, 'kill_all_children') kill_all_children() kill_all_children '15' err('number expected', kill_all_children, 'x')
end
do
local pid = start_cmd_daemon { 'sleep', '31' }                             -- names are looked up in the list of the system, which has no `sleep` here (tests/handbook.c)
  sys.killall_except_self(0, 'no_such_program_here') sys.killall_except_self(0, 'QQ') assert(alive(pid), 'other names stay') posix.kill(pid, 9) gone(pid, 'kill') err('integer expected', sys.killall_except_self) err('integer expected', sys.killall_except_self, 'x', 'sleep')
end
-- groups of processes
do
  local unix = require 'unix' local child = assert(posix.fork()) if child == 0 then posix.sleep(30) posix._exit(0) end
  for n, f in pairs { ['sys.setpgid'] = sys.setpgid, ['sz'] = require 'sz'.system.setpgid } do
    eq(sys.getpgid(child), sys.getpgid(0), 'inherited group')
    local r, e = f(child, child) assert(r == 0 or r == true or r == nil and e == nil, n .. ': ' .. tostring(e)) eq(sys.getpgid(child), child, n)
    assert(unix.setpgid(child, sys.getpgid(0)), 'restore group')
    local r2, e2 = f(999999, 0) assert(r2 ~= 0 and r2 ~= true, n .. ', no such process') err('expected', f) err('expected', f, 'x', 0) end
  assert(unix.setpgid(child, child), 'unix.setpgid') eq(sys.getpgid(child), child, 'unix group') eq(select(3, unix.setpgid(999999, 0)), 3, 'unix.setpgid, no such process: ESRCH') posix.kill(child, 9) posix.wait(child)
end
-- package.loadlib: C modules are not taken; the three answers of the Lua manual
do local f, e, where = package.loadlib('/none/x.so', 'luaopen_x') eq(f, nil, 'loadlib') eq(where, 'open', 'loadlib, no file') file.writes(dir .. '/x.so', 'text') f, e, where = package.loadlib(dir .. '/x.so', '*') eq(f, nil, 'loadlib, a file') eq(where, 'absent', 'loadlib, a file') err("to 'loadlib' (string expected, got no value)", package.loadlib) err('got table', package.loadlib, {}, 'x') err("#2 to 'loadlib'", package.loadlib, 'x') end
os.execute('rm -rf ' .. dir)
sys.log('CALLS OK')
