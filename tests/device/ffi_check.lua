-- Run in XtouchPR on an iPhone (not in the original engine). Prints "PASS name" or "FAIL name: why" per check, "INFO" for things that depend on entitlements, and a last line with the numbers.
-- Safe: only this app's own memory, objects, queues and private notification names; HID events are created and read but never sent; nothing is changed on the device.
local good, bad = 0, 0
local function check(name, f)
  local ok, e = pcall(f) if ok and e ~= false then good = good + 1 print('PASS ' .. name) else bad = bad + 1 print('FAIL ' .. name .. ': ' .. tostring(e)) end
end
local function info(name, f) local ok, a, b = pcall(f) print('INFO ' .. name .. ': ' .. tostring(ok and (a == nil and b or a) or a)) end
local function eq(a, b, what) if a ~= b then error((what or 'value') .. ': ' .. tostring(a) .. ', expected ' .. tostring(b), 0) end return true end
local ffi, objc, alien = require 'ffi', nil, nil

-- ---------- C calls and callbacks (libffi, arm64 rules of Apple) ----------
check('ffi.os/arch', function() eq(ffi.os, 'OSX') eq(ffi.arch, 'arm64') end)
ffi.cdef [[ unsigned long strlen(const char *s); int snprintf(char *b, unsigned long n, const char *f, ...); void qsort(void *a, unsigned long n, unsigned long w, int (*f)(const int *, const int *)); int pthread_main_np(void); double ldexp(double x, int e); ]]
check('ffi call', function() eq(ffi.tonumber(ffi.C.strlen 'hello'), 5) eq(ffi.C.ldexp(1.5, 4), 24.0) end)
check('ffi variadic call', function() local b = ffi.new 'char[64]' ffi.C.snprintf(b, 64, '%d %s %.2f %lld', ffi.new('int', 7), 'x', 2.5, ffi.new('long long', -9)) eq(ffi.string(b), '7 x 2.50 -9') end)
check('ffi callback', function() local a = ffi.new('int[5]', { 5, 1, 4, 2, 3 }) local cb = ffi.cast('int (*)(const int *, const int *)', function(x, y) return x[0] - y[0] end) ffi.C.qsort(a, 5, 4, cb) for i = 0, 4 do eq(a[i], i + 1) end cb:free() end)
check('ffi function as an argument', function() local a = ffi.new('int[3]', { 3, 1, 2 }) ffi.C.qsort(a, 3, 4, function(x, y) return x[0] - y[0] end) eq(a[0], 1) end)
check('ffi callback on another thread', function() ffi.cdef 'void dispatch_sync_f(void *q, void *c, void (*f)(void *)); void dispatch_async_f(void *q, void *c, void (*f)(void *));' local n = 0 local cb = ffi.cast('void (*)(void *)', function() n = n + 1 end)
  ffi.C.dispatch_async_f(dispatch_get_global_queue(0), nil, cb) sys.msleep(100) eq(n, 1, 'async') ffi.C.dispatch_sync_f(dispatch_get_main_queue(), nil, cb) eq(n, 2, 'main thread') end)
check('ffi 2000 callbacks', function() for i = 1, 2000 do local cb = ffi.cast('int (*)(int)', function(x) return x + i end) eq(cb(1), i + 1) cb:free() end end)
check('alien', function() alien = require 'alien' local f = alien.default.strlen f:types('size_t', 'string') eq(f 'abcd', 4.0) local q = alien.default.qsort q:types('void', 'pointer', 'size_t', 'size_t', 'callback') local a = alien.array('int', { 9, 7, 8 }) q(a.buffer, 3, 4, alien.callback(function(x, y) return alien.toint(x) - alien.toint(y) end, 'int', 'pointer', 'pointer')) eq(a[1], 7.0) eq(alien.platform, 'darwin') end)

-- ---------- queues and run loop ----------
local main, glob = dispatch_get_main_queue(), dispatch_get_global_queue(0)
check('dispatch_sync main', function() local on dispatch_sync(main, function() on = ffi.C.pthread_main_np() end) eq(on, 1) eq(ffi.C.pthread_main_np(), 0, 'script thread') end)
check('dispatch_async', function() local a, b dispatch_async(glob, function() a = true end) dispatch_async(main, function() b = ffi.C.pthread_main_np() end) sys.msleep(150) eq(a, true, 'global') eq(b, 1, 'main') end)
check('dispatch_after in ms', function() local t, at = sys.tick() dispatch_after(100, glob, function() at = sys.tick() - t end) sys.msleep(300) assert(at and at >= 95 and at < 200, tostring(at)) end)
check('callback sleeps beside the script', function() local log = {} dispatch_async(glob, function() sys.msleep(100) log[#log + 1] = 'c' end) for i = 1, 4 do log[#log + 1] = i sys.msleep(40) end eq(table.concat(log), '123c4') end)
check('CFRunLoop timer', function() local n = 0 local t = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.02, 0.02, 0, 0, function() n = n + 1 end) CFRunLoopAddTimer(nil, t) eq(CFRunLoopRunInMode('kCFRunLoopDefaultMode', 0.25), kCFRunLoopRunTimedOut) CFRunLoopTimerInvalidate(t) assert(n >= 8, n) end)
check('CFRunLoop block and stop', function() CFRunLoopAddTimer(nil, CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 100, 0, 0, 0, function() end)) CFRunLoopPerformBlock(nil, nil, function() CFRunLoopStop() end) eq(CFRunLoopRunInMode(nil, 2), kCFRunLoopRunStopped) end)

-- ---------- Objective-C ----------
check('objc strings', function() objc = require 'objc' local s = objc.NSString:stringWithUTF8String 'xin chào' eq(objc.tolua(s), 'xin chào') eq(ffi.tonumber(s:length()), 8) eq(objc.tolua(s:stringByAppendingString ' !'), 'xin chào !') end)
check('objc structures', function() local r = objc.toobj('hello world'):rangeOfString 'world' eq(ffi.tonumber(r.location), 6) eq(ffi.tonumber(r.length), 5)
  local v = objc.NSValue:valueWithCGRect(ffi.new('CGRect', { { 1, 2 }, { 3, 4 } })) local q = v:CGRectValue() eq(q.origin.y, 2.0) eq(q.size.height, 4.0) end)
check('objc collections', function() local d = objc.NSMutableDictionary:dictionary() d:setObject_forKey({ 1, 'two', true }, 'k') local t = objc.tolua(d) eq(t.k[1], 1) eq(t.k[2], 'two') eq(t.k[3], 1) end)
check('objc blocks', function() local n, a = 0, objc.toobj { 'a', 'b', 'c' } a:enumerateObjectsUsingBlock(objc.block(function(o, i, stop) n = n + 1 end, 'v@Q^B')) eq(n, 3)
  local b = new_fixed_block_8(function(o, i) n = n + 1 return 0 end) a:enumerateObjectsUsingBlock(ffi.cast('id', b)) release_fixed_block(b) eq(n, 6) end)
check('objc new class', function() local C = objc.newclass('XTFfiCheck' .. sys.tick(), 'NSObject', { ['twice:'] = { function(self, sel, x) return x * 2 end, 'q@:q' }, description = function() return 'mine' end }) local o = C:alloc():init()
  eq(ffi.tonumber(o:twice(21)), 42) eq(objc_description(int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', o)))), 'mine')
  local found = objc_choose(objc.classname(C)) eq(#found, 1, 'objc_choose') end)
local bad_index = function() return objc.toobj({ 1 }):objectAtIndex(99) end
check('exception is a Lua error', function() local ok, e = pcall(bad_index) eq(ok, false) assert(tostring(e):find 'NSRangeException', tostring(e)) end)
check('objc_try_catch', function() local got, last local r = objc_try_catch(bad_index, function(e) got = e return 'caught' end, function() last = true end) eq(r, nil, 'nothing is returned, as in the original') eq(last, true, 'finally') assert(objc_description(got):find 'beyond bounds', objc_description(got)) eq(select('#', objc_try_catch(function() return 5 end, print)), 0)
  eq(select(1, objc_try_only(bad_index)), false) local ok, e = pcall(objc_throw, 'reason', 'MyName') eq(e, 'MyName: reason') end)
check('associated objects', function() local o = objc.NSObject:new() local p, v = int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', o))), int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', objc.toobj 'value'))) objc_setAssociatedObject(p, 'key', v) eq(objc_getAssociatedObject(p, 'key'), v) eq(objc_getAssociatedObject(p, 'other'), int_to_pointer(0)) objc_removeAssociatedObjects(p) eq(objc_getAssociatedObject(p, 'key'), int_to_pointer(0)) end)
check('retain and pools', function() local p = int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', objc.NSObject:new()))) eq(select('#', objc_retain(p)), 0) objc_release(p) objc_retain(p) eq(select('#', objc_autorelease(p)), 0) eq(autoreleasepool(function(x) for i = 1, 1000 do objc.toobj('text ' .. i) end return x end, 3), 3) objc_autoreleasePoolPop(objc_autoreleasePoolPush()) objc_release(p) end)
check('objc.dispatch', function() local D = objc.dispatch local q, n = D.queue_create('check', nil), 0 D.async(q, function() n = n + 1 end) D.sync(q, function() n = n + 1 end) eq(n, 2) end)

-- ---------- HID events: made and read, never sent ----------
check('IOHIDEvent keyboard', function() local e = IOHIDEventCreateKeyboardEvent(nil, mach_absolute_time and mach_absolute_time() or 1, 7, 4, true, 0) eq(IOHIDEventGetType(e), 3) eq(IOHIDEventGetIntegerValue(e, 0x30000), 7) eq(IOHIDEventGetIntegerValue(e, 0x30001), 4) IOHIDEventSetSenderID(e, 0x1234) eq(IOHIDEventGetSenderID(e), 0x1234) IOHIDEventSetIntegerValue(e, 0x30001, 5) eq(IOHIDEventGetIntegerValue(e, 0x30001), 5) CFRelease(e) end)
check('IOHIDEvent digitizer', function() local h = IOHIDEventCreateDigitizerEvent(nil, 1, 3, 99, 1, 0, 0, 0, 0, 0, 0, 0, false, false, 0) local f = IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 1, 1, 2, 3, 0.25, 0.5, 0, 0, 0, 5, 5, 1, 1, 1, true, true, 0) IOHIDEventAppendEvent(h, f, 0)
  local t = IOHIDEventCreateDigitizerEvent(nil, 1, 3, 0, 5, 6, 7, 0, 0, 0, 0, 0, true, false, 0) eq(IOHIDEventGetIntegerValue(t, 0xB0003), 5) eq(IOHIDEventGetIntegerValue(t, 0xB0005), 6) eq(IOHIDEventGetIntegerValue(t, 0xB0006), 7) eq(IOHIDEventGetIntegerValue(t, 0xB0008), 1) eq(IOHIDEventGetIntegerValue(t, 0xB0009), 1, 'touch: the range flag sets it, in the original too') CFRelease(t)
  eq(#IOHIDEventGetChildren(h), 1) assert(math.abs(IOHIDEventGetFloatValue(f, 0xB0000) - 0.25) < 1e-4, 'x') assert(math.abs(IOHIDEventGetFloatValue(f, 0xB0001) - 0.5) < 1e-4, 'y') IOHIDEventSetTimeStamp(f, 5) eq(IOHIDEventGetTimeStamp(f), 5) CFRelease(f) CFRelease(h) end)
check('hid_event_register_callback', function() local h = hid_event_register_callback(nil, function() end) eq(type(h), 'userdata') eq(getmetatable(h).__name, '_LuaHIDEventCallbackHandle') eq(select('#', h:release()), 0) h:release() end)

-- ---------- notifications and messages ----------
local held = {}                                                           -- a registration lives as long as its handle, as in the original
check('local notification', function() local got, n = nil, 0 held[1] = notification_center_register_callback({ center = 'local', name = 'XTFfiCheck' }, function(...) n = n + 1 got = select('#', ...) == 1 and ... or nil end) eq(select('#', notification_center_post('local', 'XTFfiCheck', { a = 1, b = { 'x' } })), 0) eq(got.a, 1) eq(got.b[1], 'x') held[1]:release() notification_center_post('local', 'XTFfiCheck') eq(n, 1) end)
check('darwin notification', function() local n = 0 held[2] = notification_center_register_callback({ center = 'darwin', name = 'com.xtouchpr.ffi-check' }, function(t) if t == nil then n = n + 1 end end) eq(notify_post 'com.xtouchpr.ffi-check', 0) notification_center_post('darwin', 'com.xtouchpr.ffi-check') sys.msleep(300) assert(n >= 1, n) end)
check('distributed notification', function() local got held[3] = notification_center_register_callback({ center = 'distributed', name = 'com.xtouchpr.ffi-check2' }, function(t) got = t and t.v end) post_distributed_notification('com.xtouchpr.ffi-check2', { v = 5 }) sys.msleep(300) eq(got, 5) end)
do local c = 'com.xtouchpr.ffi-check' local h = cpdistributed_messaging_center_register_callback(c, 'ask', function(name, t) return { answer = (t.n or 0) + 1 } end) local up, why = cpdistributed_messaging_center_run_server(c)
  local function ask() local r = cpdistributed_messaging_center_send_message_and_receive_reply(c, 'ask', { n = 41 }) return r and r.answer end
  check('message handle', function() eq(type(h), 'userdata') eq(getmetatable(h).__name, '_LuaCPDistributedMessagingCenterCallbackHandle') end)
  if up then check('message reply', function() eq(ask(), 42) end) else info('message reply NOT CHECKED, no service', function() return why end) end
  check('message handle released twice', function() eq(select('#', h:release()), 0) eq(select('#', h:release()), 0) end)
  if up then check('no reply after release', function() eq(ask(), nil) end) check('registered again', function() h = cpdistributed_messaging_center_register_callback(c, 'ask', function() return { answer = 'again' } end) eq(ask(), 'again') h:release() end) end
  cpdistributed_messaging_center_stop_server(c) end
-- The function goes when its handle is collected (so asked on the original, 28 Dec 2026) and stays while the handle is kept.
for kind, register in pairs { notification = function(f) return notification_center_register_callback({ center = 'local', name = 'XTFfiGone' }, f) end, message = function(f) return cpdistributed_messaging_center_register_callback('com.xtouchpr.ffi-gone', 'ask', f) end, hid = function(f) return hid_event_register_callback(nil, f) end } do
  check('collected ' .. kind .. ' handle', function() local weak, n = setmetatable({}, { __mode = 'v' }), 0 local function f() return function() n = n + 1 end end
    do local g = f() weak.dropped = g register(g) end local h do local g = f() weak.kept = g h = register(g) end for _ = 1, 4 do collectgarbage() end eq(weak.dropped, nil, 'dropped') assert(weak.kept, 'the function of a kept handle is gone') h:release() end)
end
info('sb_ping', sb_ping)
check('NSLog', function() NSLog('ffi check %@ %d', { 1 }, 5) NSLog 'plain' end)

-- ---------- JavaScript, processes ----------
check('jscore', function() local js = require 'jscore' local c = js.context() c:set('twice', function(x) return x * 2 end) eq(c:eval('twice(21)'):to_object(), 42.0) local r, e = c:eval('throw "no"') eq(e, '{"message":"no"}') end)      -- as the original since 0.42: value objects, JSON errors
check('spawn.posix', function() local s = require 'spawn' local r, _, code = s.run '/nonexistent/tool' eq(r, nil) eq(code, 2) end)

print(('%d passed, %d failed'):format(good, bad))
-- Still to do by hand: start a script `CFRunLoopRun()` with a timer and press Stop: it must end at once; run `dispatch_async(dispatch_get_main_queue(), function() while true do sys.msleep(10) end end) sys.msleep(1000)`: the
-- interface must stay usable afterwards. After this check, run another script: no callback of this one may appear in its log.
