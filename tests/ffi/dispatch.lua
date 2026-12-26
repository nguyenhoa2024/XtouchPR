-- dispatch_*: expectations marked [o] were read from the original engine on 2026-12-23 (iOS 15.8.8), the rest is ours.
local ffi = require 'ffi'
ffi.cdef 'unsigned long pthread_self(void); const char *dispatch_queue_get_label(void *q);'
local function tid() return tostring(ffi.C.pthread_self()) end
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local function fails(text, f, ...) local ok, e = pcall(f, ...) eq(ok, false, text) eq(e, text, 'error text') end
local main, glob = dispatch_get_main_queue(), dispatch_get_global_queue(0)
eq(type(main), 'userdata', 'main queue') eq(dispatch_get_global_queue(), dispatch_get_global_queue(33), 'default global queue is user interactive [o]')
local label = function(q) return ffi.string(ffi.C.dispatch_queue_get_label(q)) end
eq(label(main), 'com.apple.main-thread', 'label [o]') eq(label(dispatch_get_work_queue()), 'xxtouch.luastate.work.queue', 'work queue label [o]')
local me, co = tid(), coroutine.running()
-- sync: calling coroutine, no arguments, no results, error object kept [o]
local seen eq(select('#', dispatch_sync(glob, function(...) seen = { tid(), coroutine.running(), select('#', ...), dispatch_get_current_queue() } return 1, 2 end)), 0, 'no results [o]')
eq(seen[1], me, 'sync on this thread [o]') eq(seen[2], co, 'same coroutine [o]') eq(seen[3], 0, 'no arguments [o]') eq(seen[4], glob, 'current queue [o]')
local ok, e = pcall(dispatch_sync, glob, function() error('boom', 0) end) eq(e, 'boom', 'sync error [o]') local t = {} ok, e = pcall(dispatch_sync, glob, function() error(t) end) eq(e, t, 'error object [o]')
dispatch_sync(main, function() seen = { tid(), dispatch_get_current_queue() } end) assert(seen[1] ~= me, 'main thread [o]') eq(seen[2], main, 'main queue [o]')
ok, e = pcall(dispatch_sync, main, function() error('m', 0) end) eq(e, 'm', 'error from the main thread')
dispatch_sync(main, function() local inner dispatch_sync(main, function() inner = true end) eq(inner, true, 'nested sync on the same queue does not hang') end)
-- async: returns its coroutine, runs beside the script [o]
local log = {} local function L(s) log[#log + 1] = s end
local c = dispatch_async(glob, function(...) L 'async' seen = { tid(), coroutine.running(), select('#', ...) } end) eq(type(c), 'thread', 'async returns a coroutine [o]')
sys.msleep(50) eq(seen[2], c, 'its own coroutine [o]') assert(seen[1] ~= me, 'another thread [o]') eq(seen[3], 0, 'no arguments [o]') eq(coroutine.status(c), 'dead', 'finished')
dispatch_async(main, function() seen = { tid(), dispatch_get_current_queue() } end) sys.msleep(50) eq(seen[2], main, 'async on the main queue [o]')
local hit = false dispatch_async(glob, function() hit = true end) local t0 = os.clock() while not hit and os.clock() - t0 < 2 do end eq(hit, true, 'runs while the script is in a loop [o]')
hit = false dispatch_async(main, function() hit = true end) t0 = os.clock() while not hit and os.clock() - t0 < 2 do end eq(hit, true, 'main queue too [o]')
-- a sleeping callback does not hold up the script, and the other way round [o]
log = {} dispatch_async(glob, function() L 'start' sys.msleep(100) L 'end' end) for i = 1, 5 do L(i) sys.msleep(40) end
eq(table.concat(log, ' '), '1 start 2 3 end 4 5', 'order [o]')
-- an error in a callback does not reach the script [o]
c = dispatch_async(glob, function() error('lost', 0) end) sys.msleep(30) eq(coroutine.status(c), 'dead', 'error in async')
-- after: milliseconds
local T = sys.tick() local at dispatch_after(60, glob, function(...) at = sys.tick() - T eq(select('#', ...), 0, 'no arguments [o]') end) sys.msleep(150) assert(at and at >= 55 and at < 130, 'after 60 ms: ' .. tostring(at))
-- argument errors [o]
local f = function() end
fails("bad argument #1 to 'dispatch_after' (number expected got table)", dispatch_after, {}, glob, f) fails("bad argument #2 to 'dispatch_after' (queue expected got table)", dispatch_after, 1, {}, f)
fails("bad argument #3 to 'dispatch_after' (function expected got number)", dispatch_after, 1, glob, 5) fails("bad argument #3 to 'dispatch_after' (function expected got no value)", dispatch_after, 1, glob)
fails("bad argument #1 to 'dispatch_async' (queue expected got table)", dispatch_async, {}, f) fails("bad argument #2 to 'dispatch_async' (function expected got table)", dispatch_async, glob, {})
fails("bad argument #1 to 'dispatch_async' (queue expected got nil)", dispatch_async, nil, f) fails("bad argument #1 to 'dispatch_async' (queue expected got no value)", dispatch_async)
fails("bad argument #1 to 'dispatch_sync' (queue expected got table)", dispatch_sync, {}, f) fails("bad argument #2 to 'dispatch_barrier_sync' (function expected got table)", dispatch_barrier_sync, glob, {})
fails("bad argument #2 to 'dispatch_barrier_async' (function expected got table)", dispatch_barrier_async, glob, {})
fails("bad argument #1 to 'dispatch_get_global_queue' (number expected, got table)", dispatch_get_global_queue, {})
fails("bad argument #1 to 'dispatch_queue_create' (string expected, got no value)", dispatch_queue_create)
fails("bad argument #2 to 'dispatch_queue_create' (attr must be an integer, a string, or a lightuserdata)", dispatch_queue_create, 'my.q')
fails("bad argument #1 to 'dispatch_queue_attr_make_initially_inactive' (must be an integer or a lightuserdata)", dispatch_queue_attr_make_initially_inactive)
fails("bad argument #1 to 'dispatch_queue_attr_make_with_qos_class' (attr must be an integer, a string, or a lightuserdata)", dispatch_queue_attr_make_with_qos_class)
fails("bad argument #1 to 'dispatch_source_register_callback' (string expected, got no value)", dispatch_source_register_callback)
-- own queues
eq(DISPATCH_QUEUE_SERIAL, int_to_pointer(0), 'serial attribute is NULL [o]')
local q = dispatch_queue_create('my.q', DISPATCH_QUEUE_SERIAL) eq(label(q), 'my.q', 'label')
log = {} for i = 1, 20 do dispatch_async(q, function() L(i) end) end dispatch_barrier_sync(q, function() L 'b' end) eq(#log, 21, 'serial queue') eq(log[21], 'b', 'barrier last') for i = 1, 20 do eq(log[i], i, 'serial order') end
log = {} dispatch_sync(q, function() L 'in' dispatch_async(q, function() L 'later' end) L 'out' end) sys.msleep(30) eq(table.concat(log, ' '), 'in out later', 'async from inside')
eq(type(dispatch_queue_create('my.c', DISPATCH_QUEUE_CONCURRENT)), 'userdata', 'concurrent') eq(type(dispatch_queue_create('my.c', 'concurrent')), 'userdata', 'by name')
eq(type(dispatch_queue_create_with_target('my.t', DISPATCH_QUEUE_SERIAL, q)), 'userdata', 'with target')
eq(type(dispatch_queue_create('my.i', dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, -1))), 'userdata', 'qos attribute')
eq(type(dispatch_queue_attr_make_with_autorelease_frequency(DISPATCH_QUEUE_SERIAL, 1)), 'userdata', 'autorelease attribute')
-- many at once, all counted, the state survives
local n = 0 for i = 1, 500 do dispatch_async(i % 3 == 0 and main or glob, function() local s = {} for k = 1, 50 do s[k] = tostring(k) .. i end n = n + 1 end) end
local s = 0 while n < 500 do s = s + 1 local t = {} for k = 1, 30 do t[k] = { k } end if s % 100 == 0 then collectgarbage('step') sys.msleep(1) end if s > 3e6 then break end end eq(n, 500, 'all callbacks ran')
-- timer source
n = 0 local src = dispatch_source_register_callback('tick', DISPATCH_SOURCE_TYPE_TIMER, 10, 10, q, function(data) n = n + data end) eq(type(src), 'userdata', 'source') sys.msleep(120) assert(n >= 5, 'ticks: ' .. n)
eq(dispatch_source_register_callback('tick'), true, 'cancelled') local was = n sys.msleep(60) assert(n - was <= 1, 'no ticks after cancelling')
-- the handle: a userdata named _LuaDispatchSourceCallback with the seven methods of the original's metatable
do
  local reg = debug.getregistry()._LuaDispatchSourceCallback eq(type(reg), 'table', 'metatable in the registry') local names = {} for k in pairs(reg.__index) do names[#names + 1] = k end table.sort(names)
  eq(table.concat(names, ' '), 'get_data get_handle get_mask merge_data release resume suspend', 'methods') eq(getmetatable(src), reg, 'metatable of the handle')
  eq(src:get_data(), nil, 'cancelled by name: no source') eq(select('#', src:release()), 0, 'release twice')
  local sum, calls, h, m = 0, 0 local add = dispatch_source_register_callback('adder', DISPATCH_SOURCE_TYPE_DATA_ADD, 0, 0, q, function(data, handle, mask) sum = sum + data calls = calls + 1 h, m = handle, mask end)
  eq(add:get_handle(), 0, 'handle') eq(add:get_mask(), 0, 'mask') eq(select('#', add:merge_data(5)), 0, 'merge_data gives nothing') sys.msleep(40) eq(sum, 5, 'merged') eq(h, 0) eq(m, 0)
  eq(select('#', add:suspend()), 0) add:merge_data(2) add:merge_data(3) sys.msleep(40) eq(sum, 5, 'suspended: nothing arrives') eq(select('#', add:resume()), 0) add:resume() sys.msleep(40) eq(sum, 10, 'resumed: the merged data at once') eq(calls, 2, 'one call')
  add:suspend() add:suspend() eq(select('#', add:release()), 0, 'release while suspended') add:merge_data(1) add:suspend() add:resume() eq(add:get_data(), nil) eq(add:get_mask(), nil) sys.msleep(30) eq(sum, 10, 'released')
  eq(dispatch_source_register_callback('adder'), false, 'release frees the name')
  fails("bad argument #1 to '?' (_LuaDispatchSourceCallback expected, got number)", add.get_data, 5) fails("bad argument #2 to '?' (number expected, got no value)", add.merge_data, add)
  local t1 = dispatch_source_register_callback('twice', DISPATCH_SOURCE_TYPE_DATA_ADD, 0, 0, q, function() sum = sum + 1000 end) local t2 = dispatch_source_register_callback('twice', DISPATCH_SOURCE_TYPE_DATA_ADD, 0, 0, q, function(d) sum = sum + d end)
  t1:merge_data(1) t2:merge_data(7) sys.msleep(40) eq(sum, 17, 'the same name replaces the source') t2 = nil collectgarbage() collectgarbage() eq(dispatch_source_register_callback('twice'), true, 'a dropped handle keeps its source')
  dispatch_source_register_callback('left', DISPATCH_SOURCE_TYPE_DATA_ADD, 0, 0, q, function() end):suspend()      -- still suspended when the script ends
end
-- work that is still waiting when the script ends must not run in the next one (tests/ffi/run.c runs another script afterwards)
dispatch_after(50, glob, function() error('LATE CALLBACK') end) dispatch_after(50, main, function() error('LATE CALLBACK') end)
dispatch_async(glob, function() while true do sys.msleep(10) end end) dispatch_async(glob, function() while true do end end) sys.msleep(5)
