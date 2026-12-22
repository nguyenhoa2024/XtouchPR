-- STOP AFTER 300 ms: the Stop button ends a script that waits in its run loop, although every callback has a pcall and other threads are busy.
CFRunLoopAddTimer(nil, CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 1000, 0, 0, 0, function() end))
dispatch_async(dispatch_get_global_queue(0), function() while true do pcall(function() while true do end end) end end)
dispatch_async(dispatch_get_main_queue(), function() while true do pcall(sys.msleep, 5) end end)
while true do pcall(CFRunLoopRun) end
sys.log('NOT STOPPED')
