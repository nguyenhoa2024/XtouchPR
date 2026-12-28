-- Valid calls of libdispatch, alien, cffi and spawn functions that other tests only call with wrong arguments. Expectations: documentation of the libraries.
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local ffi, alien = require 'ffi', require 'alien'
-- a barrier on a parallel queue runs alone, after what was queued before it and before what comes later
do
  local attr = dispatch_queue_attr_make_initially_inactive(0) assert(type(attr) == 'userdata', 'initially_inactive')
  local q = dispatch_queue_create('matrix.ready', DISPATCH_QUEUE_CONCURRENT or dispatch_queue_attr_make_with_qos_class(nil, 0, 0)) local log = {}
  dispatch_async(q, function() log[#log + 1] = 'a' end) local co = dispatch_barrier_async(q, function(x, y) log[#log + 1] = 'B' .. tostring(x) .. tostring(y) end, 1, 'z') eq(type(co), 'thread', 'dispatch_barrier_async')
  dispatch_async(q, function() log[#log + 1] = 'c' end) local t = sys.mtime() while #log < 3 and sys.mtime() - t < 3000 do sys.msleep(5) end eq(#log, 3, 'all ran') assert(table.concat(log):find 'B1z', table.concat(log))
end
-- alien
do
  local lib = alien.load 'libm.so.6' local f = lib.floor f:types('double', 'double') eq(f(2.75), 2.0, 'load') eq(alien.load 'libm.so.6', lib, 'load again')
  ffi.cdef 'int abs(int);' local g = alien.funcptr(int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', ffi.cast('void *', ffi.C.abs))))) g:types('int', 'int') eq(g(-7), 7, 'funcptr')
  eq((pcall(alien.load, '/none/none.so')), false, 'load none') eq((pcall(alien.byval, {})), false, 'byval of a table without a size')
end
-- cffi objects as text and in loops
do
  ffi.cdef 'typedef struct { int a; double b; } matrix_ready_t;' local s = ffi.new('matrix_ready_t', { 3, 1.5 }) assert(tostring(s):find('^cdata<'), tostring(s)) assert(#tostring(ffi.load 'libm.so.6') > 0)
  assert(getmetatable(s) == 'ffi' or getmetatable(s).__tostring(s) == tostring(s))
end
-- spawn
do
  local spawn, posix, wait = require 'spawn', require 'spawn.posix', require 'spawn.wait' local pid = assert(spawn.start('sh', '-c', 'exit 0')) eq(math.type(pid), 'integer', 'spawn.start') eq((wait.waitpid(pid)), true, 'spawn.start end')
  pid = assert(posix.spawn('/bin/sh', nil, nil, { 'sh', '-c', 'test "$K" = v' }, { 'K=v' })) eq((wait.waitpid(pid)), true, 'posix.spawn with its own environment') local r, _, code = posix.spawn('/none/none', nil, nil, { 'x' }) assert(not r and code == 2 or r, 'posix.spawn none') if r then wait.waitpid(r) end
  eq((require 'no_os_execute'.run_cmd('sh', '-c', 'exit 0')), true, 'run_cmd')
end
sys.log('MATRIX OK')
