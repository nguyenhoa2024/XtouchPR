-- CFRunLoop*: expectations marked [o] were read from the original engine on 2026-12-23 (iOS 15.8.8), the rest is ours.
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local function fails(text, f, ...) local ok, e = pcall(f, ...) eq(ok, false, text) eq(e, text, 'error text') end
local rl, log = CFRunLoopGetCurrent(), {} local function L(s) log[#log + 1] = s end
eq(type(rl), 'userdata', 'current loop [o]') assert(rl ~= CFRunLoopGetMain(), 'script has its own loop [o]')
eq(CFRunLoopIsWaiting(), false, 'not waiting [o]') eq(CFRunLoopGetNextTimerFireDate(), 0.0, 'no timer [o]') eq(math.type(CFRunLoopGetNextTimerFireDate(rl, 'kCFRunLoopDefaultMode')), 'float', 'float [o]')
eq(CFRunLoopRunInMode(), kCFRunLoopRunFinished, 'nothing to run [o]') eq(CFRunLoopRunInMode('nosuch', 0.05), 1, 'unknown mode [o]') eq(CFRunLoopRunInMode(5, 0.05), 1, 'number as a mode [o]')
eq(select('#', CFRunLoopAddCommonMode(rl, 'xmode')), 0, 'no result [o]') eq(select('#', CFRunLoopWakeUp()), 0, 'no result [o]') eq(select('#', CFRunLoopStop()), 0, 'no result [o]')
-- timer [o]
local t0 = CFAbsoluteTimeGetCurrent() local calls, args = 0, nil
local tm = CFRunLoopTimerCreateWithHandler(nil, t0 + 0.05, 0.05, 0, 0, function(...) calls = calls + 1 args = table.pack(...) assert(coroutine.running() ~= MAIN) end) MAIN = coroutine.running()
eq(CFRunLoopTimerIsValid(tm), true, 'valid') eq(CFRunLoopTimerDoesRepeat(tm), true, 'repeats') eq(CFRunLoopTimerGetInterval(tm), 0.05, 'interval') eq(CFRunLoopTimerGetOrder(tm), 0, 'order') assert(math.abs(CFRunLoopTimerGetNextFireDate(tm) - t0 - 0.05) < 0.001)
eq(CFRunLoopContainsTimer(rl, tm), false, 'not added') eq(select('#', CFRunLoopAddTimer(rl, tm)), 0, 'no result')
eq(CFRunLoopContainsTimer(rl, tm), true, 'added') eq(CFRunLoopContainsTimer(rl, tm, 'kCFRunLoopDefaultMode'), true, 'default mode') eq(CFRunLoopContainsTimer(rl, tm, 'kCFRunLoopCommonModes'), false, 'not common') eq(CFRunLoopContainsTimer(nil, tm), true, 'nil = current loop')
assert(math.abs(CFRunLoopGetNextTimerFireDate(rl) - t0 - 0.05) < 0.001, 'next fire date')
eq(CFRunLoopRunInMode('kCFRunLoopDefaultMode', 0.22, false), kCFRunLoopRunTimedOut, 'timed out') eq(calls, 4, 'calls') eq(args.n, 8, 'eight pointers') eq(args[1], tm, 'the timer first')
CFRunLoopTimerSetNextFireDate(tm, CFAbsoluteTimeGetCurrent() + 100) CFRunLoopRemoveTimer(rl, tm) eq(CFRunLoopContainsTimer(rl, tm), false, 'removed') CFRunLoopTimerInvalidate(tm) eq(CFRunLoopTimerIsValid(tm), false, 'invalid')
-- observer [o]
local ob = CFRunLoopObserverCreateWithHandler(nil, kCFRunLoopAllActivities, true, 0, function(o, activity) L(pointer_to_int(activity)) end)
eq(CFRunLoopObserverGetActivities(ob), 0x0FFFFFFF, 'activities') eq(CFRunLoopObserverDoesRepeat(ob), true, 'repeats') eq(CFRunLoopObserverGetOrder(ob), 0, 'order') eq(CFRunLoopObserverIsValid(ob), true, 'valid')
CFRunLoopAddObserver(rl, ob, 'kCFRunLoopDefaultMode') eq(CFRunLoopContainsObserver(rl, ob), true, 'added') eq(CFRunLoopRunInMode('kCFRunLoopDefaultMode', 0.02, false), 1, 'an observer alone: finished')
local once = CFRunLoopTimerCreateWithHandler(nil, 0, 0, 0, 0, function() end) CFRunLoopAddTimer(rl, once) log = {} CFRunLoopRunInMode('kCFRunLoopDefaultMode', 0.02, false) eq(log[1], kCFRunLoopEntry, 'entry first') eq(log[#log], kCFRunLoopExit, 'exit last')
CFRunLoopRemoveObserver(rl, ob) CFRunLoopObserverInvalidate(ob) eq(CFRunLoopObserverIsValid(ob), false, 'invalid')
-- blocks [o]
log = {} CFRunLoopPerformBlock(rl, 'kCFRunLoopDefaultMode', function(...) L('a' .. select('#', ...)) end) CFRunLoopPerformBlock(nil, nil, function() L 'b' CFRunLoopStop(rl) end)
eq(CFRunLoopRunInMode('kCFRunLoopDefaultMode', 1, false), kCFRunLoopRunStopped, 'stopped') eq(table.concat(log, ' '), 'a0 b', 'order, no arguments')
local keep = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 1000, 0, 0, 0, function() end) CFRunLoopAddTimer(rl, keep)
CFRunLoopPerformBlock(rl, nil, function() error('boom', 0) end) eq(CFRunLoopRunInMode('kCFRunLoopDefaultMode', 0.05, false), 3, 'an error in a block does not reach the script')
CFRunLoopPerformBlock(rl, nil, function() CFRunLoopStop(rl) return 5 end) eq(select('#', CFRunLoopRun(1, 2)), 0, 'CFRunLoopRun: no result') eq(math.type(CFRunLoopRunWithAutoreleasePool(1, 2)), 'integer', 'integer result')
-- callbacks from queues come in while the loop waits
local hit dispatch_after(20, dispatch_get_global_queue(0), function() hit = true CFRunLoopStop(rl) end) eq(CFRunLoopRunInMode(nil, 2), 2, 'stopped by a queue') eq(hit, true, 'ran during the wait')
-- a timer on the main loop runs on the main thread
hit = nil local mt = CFRunLoopTimerCreateWithHandler(nil, 0, 0, 0, 0, function() hit = CFRunLoopGetCurrent() == CFRunLoopGetMain() end) CFRunLoopAddTimer(CFRunLoopGetMain(), mt, 'kCFRunLoopCommonModes') CFRunLoopWakeUp(CFRunLoopGetMain()) sys.msleep(80) eq(hit, true, 'main loop')
-- source with a function (ours)
local src = CFRunLoopSourceCreate(nil, 0, function() L 'source' end) CFRunLoopAddSource(rl, src) eq(CFRunLoopContainsSource(rl, src), true, 'source added')
local ffi = require 'ffi' ffi.cdef 'void CFRunLoopSourceSignal(void *s);' ffi.C.CFRunLoopSourceSignal(src) log = {} eq(CFRunLoopRunInMode(nil, 1, true), kCFRunLoopRunHandledSource, 'handled source') eq(log[1], 'source', 'performed') CFRunLoopRemoveSource(rl, src)
-- argument errors [o]
local f = function() end
fails("bad argument #2 to 'CFRunLoopAddTimer' (userdata expected, got no value)", CFRunLoopAddTimer) fails("bad argument #1 to 'CFRunLoopIsWaiting' (userdata expected, got table)", CFRunLoopIsWaiting, {})
fails("bad argument #1 to 'CFRunLoopStop' (userdata expected, got number)", CFRunLoopStop, 5) fails("bad argument #1 to 'CFRunLoopWakeUp' (userdata expected, got string)", CFRunLoopWakeUp, 'x')
fails("bad argument #2 to 'CFRunLoopGetNextTimerFireDate' (string expected, got table)", CFRunLoopGetNextTimerFireDate, rl, {}) fails("bad argument #6 to 'CFRunLoopTimerCreateWithHandler' (function expected, got no value)", CFRunLoopTimerCreateWithHandler)
fails("bad argument #1 to 'CFRunLoopTimerCreateWithHandler' (userdata expected, got table)", CFRunLoopTimerCreateWithHandler, {}, {}, {}, {}, {}, f) fails("bad argument #2 to 'CFRunLoopTimerCreateWithHandler' (number expected, got string)", CFRunLoopTimerCreateWithHandler, nil, 'a', nil, nil, nil, f)
eq(type(CFRunLoopTimerCreateWithHandler(nil, nil, nil, nil, nil, f)), 'userdata', 'all optional') eq(type(CFRunLoopObserverCreateWithHandler(nil, nil, nil, nil, f)), 'userdata', 'all optional')
fails("bad argument #5 to 'CFRunLoopObserverCreateWithHandler' (function expected, got no value)", CFRunLoopObserverCreateWithHandler) fails("bad argument #3 to 'CFRunLoopPerformBlock' (function expected, got no value)", CFRunLoopPerformBlock)
fails("bad argument #1 to 'CFRunLoopRunInMode' (string expected, got table)", CFRunLoopRunInMode, {}, 0.05, true) fails("bad argument #2 to 'CFRunLoopRunInMode' (number expected, got table)", CFRunLoopRunInMode, nil, {}, true)
fails("bad argument #2 to 'CFRunLoopSourceCreate' (number expected, got no value)", CFRunLoopSourceCreate) fails("bad argument #1 to 'CFRunLoopTimerIsValid' (userdata expected, got no value)", CFRunLoopTimerIsValid)
fails("bad argument #2 to 'CFRunLoopTimerSetNextFireDate' (number expected, got table)", CFRunLoopTimerSetNextFireDate, keep, {}) fails("bad argument #1 to 'CFRelease' (userdata expected, got no value)", CFRelease)
fails("bad argument #1 to 'CFRelease' (userdata expected, got FILE*)", CFRelease, io.stdout) eq(select('#', CFRelease(0)), 0, 'CFRelease(0) [o]') CFRelease(int_to_pointer(0))
eq(math.type(CFAbsoluteTimeGetCurrent()), 'float', 'time [o]') assert(math.abs(CFAbsoluteTimeGetCurrent() + 978307200 - os.time()) < 3)
-- a repeating timer on the main loop is still there when the script ends
CFRunLoopAddTimer(CFRunLoopGetMain(), CFRunLoopTimerCreateWithHandler(nil, 0, 0.01, 0, 0, function() end), 'kCFRunLoopCommonModes')
