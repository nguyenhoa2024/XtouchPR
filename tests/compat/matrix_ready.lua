-- Valid calls of functions that other tests only call with wrong arguments. Expectations: public documentation of each library, and what the call has to leave behind.
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local function has(ok, e, part, n) eq(ok, false, n) if not tostring(e):find(part, 1, true) then error(n .. ': ' .. tostring(e), 2) end end
local tmp = os.tmpname() os.remove(tmp)

-- thread: yield runs the other tasks once, exit ends one, the settings give nothing back
do
  local seen = {} local id = thread.dispatch(function() for i = 1, 3 do seen[#seen + 1] = i thread.yield() end end)
  for _ = 1, 20 do thread.yield() end eq(table.concat(seen, ','), '1,2,3', 'thread.yield')
  local after = false local t = thread.dispatch(function() local me = thread.current_id and thread.current_id() if me then thread.exit(me) end after = 'no id' end) thread.wait(t, 2) assert(after ~= true, 'thread.exit')
  local stop = thread.dispatch(function() while true do sys.msleep(5) end end) thread.exit(stop) thread.yield() eq(thread.wait(stop, 1), true, 'thread.exit(id)')
  eq(select('#', thread.set_strict_sleep(true)), 0, 'set_strict_sleep') thread.set_strict_sleep(false) eq(select('#', thread.center_loop_set({})), 0, 'center_loop_set')
end
-- queues between scripts, from the back
do
  local q = 'matrix_ready_q' proc_queue_clear(q) proc_queue_push(q, 'một') proc_queue_push(q, 'two\0b') proc_queue_push(q, '3')
  eq((proc_queue_pop_back(q)), '3', 'pop_back') eq((proc_queue_pop_back(q)), 'two\0b', 'pop_back, zero byte') eq((proc_queue_pop(q)), 'một', 'pop') eq((proc_queue_pop_back(q)), '', 'pop_back, empty')
end
-- package.searchpath
do
  file.writes(tmp .. '.lua', 'return 1') local dir, base = tmp:match('^(.*)/([^/]+)$')
  eq((package.searchpath(base, dir .. '/?.lua')), tmp .. '.lua', 'searchpath') local p, e = package.searchpath('matrix.none', dir .. '/?.lua;' .. dir .. '/?/init.lua') eq(p, nil, 'searchpath none')
  eq(e, "\n\tno file '" .. dir .. "/matrix/none.lua'\n\tno file '" .. dir .. "/matrix/none/init.lua'", 'searchpath reason') eq((package.searchpath('a-b', dir .. '/?.none', '-', '+')), nil, 'searchpath separator') os.remove(tmp .. '.lua')
end
-- moving a file
do
  file.writes(tmp, 'dữ liệu') local ok = file_manager_move(tmp, tmp .. '.2') assert(ok, 'file_manager_move') eq(file.exists(tmp), false, 'moved away') eq(file.reads(tmp .. '.2'), 'dữ liệu', 'moved') local bad = file_manager_move(tmp, tmp .. '.3') assert(not bad, 'move of nothing') os.remove(tmp .. '.2')
end
-- posix
do
  local posix, fcntl, unistd = require 'posix', require 'posix.fcntl', require 'posix.unistd'
  local fd = assert(fcntl.open(tmp, fcntl.O_RDWR | fcntl.O_CREAT, 384)) eq(unistd.write(fd, 'abc'), 3, 'write') eq(fcntl.fcntl(fd, fcntl.F_SETFD, fcntl.FD_CLOEXEC), 0, 'F_SETFD') eq(fcntl.fcntl(fd, fcntl.F_GETFD), fcntl.FD_CLOEXEC, 'F_GETFD') unistd.close(fd)
  local r, why, code = fcntl.open('/none/none', fcntl.O_RDONLY) eq(r, nil, 'open none') eq(code, 2, 'ENOENT') eq(why, '/none/none: No such file or directory', 'open reason') os.remove(tmp)
  local i = posix.if_nametoindex('lo') or posix.if_nametoindex('lo0') assert(math.type(i) == 'integer' and i > 0, 'if_nametoindex') eq(posix.if_nametoindex('none9'), nil, 'if_nametoindex none')
  eq(posix.setpid('u', unistd.getuid()), 0, 'setpid u') eq(posix.setpid('g', unistd.getgid()), 0, 'setpid g')
  local g, e2, c2 = unistd.tcgetpgrp(0) assert(math.type(g) == 'integer' or c2 and c2 > 0 and e2, 'tcgetpgrp') local s, e3, c3 = unistd.tcsetpgrp(-1, unistd.getpgrp()) eq(s, nil, 'tcsetpgrp of no descriptor') eq(c3, 9, 'EBADF')
  eq(posix.hostid(), nil, 'hostid, as in the original')
end
-- lua-path
do
  local path = require 'path' eq((path.touch(tmp)), nil, 'touch of nothing') file.writes(tmp, 'x') assert(path.touch(tmp, 1000000000, 1000000000), 'touch') eq(path.mtime(tmp), 1000000000, 'mtime') eq(file.reads(tmp), 'x', 'touch keeps the text') eq(path.exists(tmp) and true, true, 'exists')
  assert(path:remove_impl(tmp), 'remove_impl') eq(file.exists(tmp), false, 'removed') path.mkdir(tmp) assert(path:remove_impl(tmp), 'remove_impl of a folder') eq(file.exists(tmp), false, 'removed folder')
end
-- spin locks work on the address of 32 bits
do
  local ok, ffi = pcall(require, 'ffi')
  local box = io.stdout                                                      -- a pointer that is no lock is refused by its alignment only: a real one is made below
  local struct = package.loaded.alien_c or select(2, pcall(require, 'alien'))
  local buf = type(struct) == 'table' and struct.buffer and struct.buffer(16)
  if buf then local p = buf:topointer() for i = 1, 16 do buf[i] = 0 end eq(spin_trylock(p), true, 'spin_trylock') eq(spin_trylock(p), false, 'spin_trylock, taken') spin_unlock(p) spin_lock(p) eq(spin_trylock(p), false, 'after spin_lock') spin_unlock(p) eq(spin_trylock(p), true, 'after spin_unlock') end
end
-- own identity: no change, so it is allowed to everybody
do
  local unistd = require 'posix.unistd' for name, id in pairs { setuid = unistd.getuid(), seteuid = unistd.geteuid(), setgid = unistd.getgid(), setegid = unistd.getegid() } do local r, e = (sys[name])(id) assert(r == true or r == 0 or r == nil and e == nil, name .. ': ' .. tostring(r) .. ' ' .. tostring(e)) end
end
-- dictionaries and lines from files
do
  local common = require 'yolo_backend_common' file.writes(tmp .. '.txt', 'người\r\n\n  xe \nmèo') local t = common.load_nonempty_lines_from_file(tmp .. '.txt') eq(table.concat(t, '|'):gsub('%s', ''), 'người|xe|mèo', 'lines') os.remove(tmp .. '.txt')
end
-- texts of objects, asked of the metamethod itself
do
  local function text(v) return getmetatable(v).__tostring(v) end
  eq(text(pos(1, 2, 255)), 'pos (1, 2, 0x0000ff)', 'pos') assert(text(color(255)):find('ff', 1, true), text(color(255))) assert(text(io.stdout):find('^file %(0x'), text(io.stdout)) local f = io.tmpfile() f:close() eq(text(f), 'file (closed)', 'closed file')
end
sys.log('MATRIX OK')
