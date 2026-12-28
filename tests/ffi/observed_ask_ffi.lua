-- Run loops, queues, HID events that are never sent, blocks, own memory: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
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
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
f = function() end
rl = CFRunLoopGetCurrent()
far = CFAbsoluteTimeGetCurrent() + 1000
check [=[
type(rl), rl ~= CFRunLoopGetMain(), rl == CFRunLoopGetCurrent(), type(CFRunLoopGetMain()) => "userdata" , true , true , "userdata"
CFRunLoopIsWaiting(), CFRunLoopIsWaiting(rl) => false , false
CFRunLoopIsWaiting({}) => ERR "[string \"return CFRunLoopIsWaiting({})\"]:1: bad argument #1 to 'CFRunLoopIsWaiting' (userdata expected, got table)"
CFRunLoopIsWaiting('x') => ERR "[string \"return CFRunLoopIsWaiting('x')\"]:1: bad argument #1 to 'CFRunLoopIsWaiting' (userdata expected, got string)"
math.type(CFAbsoluteTimeGetCurrent()), math.abs(CFAbsoluteTimeGetCurrent() + 978307200 - os.time()) < 3, math.type(CFAbsoluteTimeGetCurrent(5, 'x')) => "float" , true , "float"
CFRunLoopGetNextTimerFireDate(), CFRunLoopGetNextTimerFireDate(rl), CFRunLoopGetNextTimerFireDate(rl, 'kCFRunLoopDefaultMode') => f:0.0 , f:0.0 , f:0.0
CFRunLoopGetNextTimerFireDate(rl, {}) => ERR "[string \"return CFRunLoopGetNextTimerFireDate(rl, {})\"]:1: bad argument #2 to 'CFRunLoopGetNextTimerFireDate' (string expected, got table)"
CFRunLoopRunInMode() => 1
CFRunLoopRunInMode('nosuch', 0.05) => 1
CFRunLoopRunInMode({}, 0.05, true) => ERR "[string \"return CFRunLoopRunInMode({}, 0.05, true)\"]:1: bad argument #1 to 'CFRunLoopRunInMode' (string expected, got table)"
CFRunLoopRunInMode(nil, {}, true) => ERR "[string \"return CFRunLoopRunInMode(nil, {}, true)\"]:1: bad argument #2 to 'CFRunLoopRunInMode' (number expected, got table)"
select('#', CFRunLoopAddCommonMode(rl, 'xmode')) => 0
CFRunLoopAddCommonMode() => (none)
CFRunLoopAddCommonMode(rl) => (none)
CFRunLoopAddCommonMode(rl, {}) => ERR "[string \"return CFRunLoopAddCommonMode(rl, {})\"]:1: bad argument #2 to 'CFRunLoopAddCommonMode' (string expected, got table)"
select('#', CFRunLoopWakeUp()), select('#', CFRunLoopStop()) => 0 , 0
CFRunLoopStop('x') => ERR "[string \"return CFRunLoopStop('x')\"]:1: bad argument #1 to 'CFRunLoopStop' (userdata expected, got string)"
CFRunLoopWakeUp('x') => ERR "[string \"return CFRunLoopWakeUp('x')\"]:1: bad argument #1 to 'CFRunLoopWakeUp' (userdata expected, got string)"
CFRunLoopTimerCreateWithHandler() => ERR "[string \"return CFRunLoopTimerCreateWithHandler()\"]:1: bad argument #6 to 'CFRunLoopTimerCreateWithHandler' (function expected, got no value)"
CFRunLoopTimerCreateWithHandler({}, 0, 0, 0, 0, f) => ERR "[string \"return CFRunLoopTimerCreateWithHandler({}, 0,...\"]:1: bad argument #1 to 'CFRunLoopTimerCreateWithHandler' (userdata expected, got table)"
CFRunLoopTimerCreateWithHandler(nil, 'x', 0, 0, 0, f) => ERR "[string \"return CFRunLoopTimerCreateWithHandler(nil, '...\"]:1: bad argument #2 to 'CFRunLoopTimerCreateWithHandler' (number expected, got string)"
CFRunLoopTimerCreateWithHandler(nil, 0, 'x', 0, 0, f) => ERR "[string \"return CFRunLoopTimerCreateWithHandler(nil, 0...\"]:1: bad argument #3 to 'CFRunLoopTimerCreateWithHandler' (number expected, got string)"
CFRunLoopTimerCreateWithHandler(nil, 0, 0, 'x', 0, f) => ERR "[string \"return CFRunLoopTimerCreateWithHandler(nil, 0...\"]:1: bad argument #4 to 'CFRunLoopTimerCreateWithHandler' (number expected, got string)"
CFRunLoopTimerCreateWithHandler(nil, 0, 0, 0, 'x', f) => ERR "[string \"return CFRunLoopTimerCreateWithHandler(nil, 0...\"]:1: bad argument #5 to 'CFRunLoopTimerCreateWithHandler' (number expected, got string)"
CFRunLoopTimerCreateWithHandler(nil, 0, 0, 0, 0, 'x') => ERR "[string \"return CFRunLoopTimerCreateWithHandler(nil, 0...\"]:1: bad argument #6 to 'CFRunLoopTimerCreateWithHandler' (function expected, got string)"
CFRunLoopTimerCreateWithHandler(nil, 0, 0, 1.5, 0, f) => ERR "[string \"return CFRunLoopTimerCreateWithHandler(nil, 0...\"]:1: bad argument #4 to 'CFRunLoopTimerCreateWithHandler' (number has no integer representation)"
(function() T = CFRunLoopTimerCreateWithHandler(nil, far, 0.25, 0, 3, f) return type(T) end)() => "userdata"
CFRunLoopTimerIsValid(T), CFRunLoopTimerDoesRepeat(T), CFRunLoopTimerGetInterval(T), CFRunLoopTimerGetOrder(T), math.abs(CFRunLoopTimerGetNextFireDate(T) - far) < 0.01 => true , true , f:0.25 , 3 , true
CFRunLoopContainsTimer(rl, T), select('#', CFRunLoopAddTimer(rl, T)), CFRunLoopContainsTimer(rl, T), CFRunLoopContainsTimer(rl, T, 'kCFRunLoopDefaultMode'), CFRunLoopContainsTimer(rl, T, 'kCFRunLoopCommonModes'), CFRunLoopContainsTimer(nil, T), CFRunLoopContainsTimer(rl, T, 'nosuch') => false , 0 , true , true , false , true , false
math.abs(CFRunLoopGetNextTimerFireDate(rl) - far) < 1 => true
select('#', CFRunLoopTimerSetNextFireDate(T, far + 50)), math.abs(CFRunLoopTimerGetNextFireDate(T) - far - 50) < 0.01 => 0 , true
select('#', CFRunLoopRemoveTimer(rl, T)), CFRunLoopContainsTimer(rl, T) => 0 , false
select('#', CFRunLoopTimerInvalidate(T)), CFRunLoopTimerIsValid(T) => 0 , false
CFRunLoopTimerIsValid() => ERR "[string \"return CFRunLoopTimerIsValid()\"]:1: bad argument #1 to 'CFRunLoopTimerIsValid' (userdata expected, got no value)"
CFRunLoopTimerIsValid('x') => ERR "[string \"return CFRunLoopTimerIsValid('x')\"]:1: bad argument #1 to 'CFRunLoopTimerIsValid' (userdata expected, got string)"
CFRunLoopTimerDoesRepeat() => ERR "[string \"return CFRunLoopTimerDoesRepeat()\"]:1: bad argument #1 to 'CFRunLoopTimerDoesRepeat' (userdata expected, got no value)"
CFRunLoopTimerGetInterval() => ERR "[string \"return CFRunLoopTimerGetInterval()\"]:1: bad argument #1 to 'CFRunLoopTimerGetInterval' (userdata expected, got no value)"
CFRunLoopTimerGetOrder() => ERR "[string \"return CFRunLoopTimerGetOrder()\"]:1: bad argument #1 to 'CFRunLoopTimerGetOrder' (userdata expected, got no value)"
CFRunLoopTimerGetNextFireDate() => ERR "[string \"return CFRunLoopTimerGetNextFireDate()\"]:1: bad argument #1 to 'CFRunLoopTimerGetNextFireDate' (userdata expected, got no value)"
CFRunLoopTimerSetNextFireDate() => ERR "[string \"return CFRunLoopTimerSetNextFireDate()\"]:1: bad argument #1 to 'CFRunLoopTimerSetNextFireDate' (userdata expected, got no value)"
CFRunLoopTimerSetNextFireDate(T) => ERR "[string \"return CFRunLoopTimerSetNextFireDate(T)\"]:1: bad argument #2 to 'CFRunLoopTimerSetNextFireDate' (number expected, got no value)"
CFRunLoopTimerSetNextFireDate(T, {}) => ERR "[string \"return CFRunLoopTimerSetNextFireDate(T, {})\"]:1: bad argument #2 to 'CFRunLoopTimerSetNextFireDate' (number expected, got table)"
CFRunLoopTimerInvalidate() => ERR "[string \"return CFRunLoopTimerInvalidate()\"]:1: bad argument #1 to 'CFRunLoopTimerInvalidate' (userdata expected, got no value)"
CFRunLoopAddTimer() => ERR "[string \"return CFRunLoopAddTimer()\"]:1: bad argument #2 to 'CFRunLoopAddTimer' (userdata expected, got no value)"
CFRunLoopAddTimer(rl) => ERR "[string \"return CFRunLoopAddTimer(rl)\"]:1: bad argument #2 to 'CFRunLoopAddTimer' (userdata expected, got no value)"
CFRunLoopAddTimer(rl, 'x') => ERR "[string \"return CFRunLoopAddTimer(rl, 'x')\"]:1: bad argument #2 to 'CFRunLoopAddTimer' (userdata expected, got string)"
CFRunLoopAddTimer(rl, T, {}) => ERR "[string \"return CFRunLoopAddTimer(rl, T, {})\"]:1: bad argument #3 to 'CFRunLoopAddTimer' (string expected, got table)"
CFRunLoopRemoveTimer() => ERR "[string \"return CFRunLoopRemoveTimer()\"]:1: bad argument #2 to 'CFRunLoopRemoveTimer' (userdata expected, got no value)"
CFRunLoopRemoveTimer(rl, T, {}) => ERR "[string \"return CFRunLoopRemoveTimer(rl, T, {})\"]:1: bad argument #3 to 'CFRunLoopRemoveTimer' (string expected, got table)"
CFRunLoopContainsTimer() => ERR "[string \"return CFRunLoopContainsTimer()\"]:1: bad argument #2 to 'CFRunLoopContainsTimer' (userdata expected, got no value)"
CFRunLoopContainsTimer(rl, T, {}) => ERR "[string \"return CFRunLoopContainsTimer(rl, T, {})\"]:1: bad argument #3 to 'CFRunLoopContainsTimer' (string expected, got table)"
CFRunLoopAddSource() => ERR "[string \"return CFRunLoopAddSource()\"]:1: bad argument #2 to 'CFRunLoopAddSource' (userdata expected, got no value)"
CFRunLoopRemoveSource() => ERR "[string \"return CFRunLoopRemoveSource()\"]:1: bad argument #2 to 'CFRunLoopRemoveSource' (userdata expected, got no value)"
CFRunLoopContainsSource() => ERR "[string \"return CFRunLoopContainsSource()\"]:1: bad argument #2 to 'CFRunLoopContainsSource' (userdata expected, got no value)"
CFRunLoopAddObserver() => ERR "[string \"return CFRunLoopAddObserver()\"]:1: bad argument #2 to 'CFRunLoopAddObserver' (userdata expected, got no value)"
CFRunLoopRemoveObserver() => ERR "[string \"return CFRunLoopRemoveObserver()\"]:1: bad argument #2 to 'CFRunLoopRemoveObserver' (userdata expected, got no value)"
CFRunLoopContainsObserver() => ERR "[string \"return CFRunLoopContainsObserver()\"]:1: bad argument #2 to 'CFRunLoopContainsObserver' (userdata expected, got no value)"
CFRunLoopObserverCreateWithHandler() => ERR "[string \"return CFRunLoopObserverCreateWithHandler()\"]:1: bad argument #5 to 'CFRunLoopObserverCreateWithHandler' (function expected, got no value)"
CFRunLoopObserverCreateWithHandler({}, 1, true, 0, f) => ERR "[string \"return CFRunLoopObserverCreateWithHandler({},...\"]:1: bad argument #1 to 'CFRunLoopObserverCreateWithHandler' (userdata expected, got table)"
CFRunLoopObserverCreateWithHandler(nil, 'x', true, 0, f) => ERR "[string \"return CFRunLoopObserverCreateWithHandler(nil...\"]:1: bad argument #2 to 'CFRunLoopObserverCreateWithHandler' (number expected, got string)"
CFRunLoopObserverCreateWithHandler(nil, 1, 'x', 'y', f) => ERR "[string \"return CFRunLoopObserverCreateWithHandler(nil...\"]:1: bad argument #4 to 'CFRunLoopObserverCreateWithHandler' (number expected, got string)"
CFRunLoopObserverCreateWithHandler(nil, 1, true, 0, 5) => ERR "[string \"return CFRunLoopObserverCreateWithHandler(nil...\"]:1: bad argument #5 to 'CFRunLoopObserverCreateWithHandler' (function expected, got number)"
(function() O = CFRunLoopObserverCreateWithHandler(nil, 128, true, 7, f) return type(O) end)() => "userdata"
CFRunLoopObserverGetActivities(O), CFRunLoopObserverDoesRepeat(O), CFRunLoopObserverGetOrder(O), CFRunLoopObserverIsValid(O) => 128 , true , 7 , true
CFRunLoopContainsObserver(rl, O), select('#', CFRunLoopAddObserver(rl, O)), CFRunLoopContainsObserver(rl, O), CFRunLoopContainsObserver(rl, O, 'kCFRunLoopCommonModes'), select('#', CFRunLoopRemoveObserver(rl, O)), CFRunLoopContainsObserver(rl, O) => false , 0 , true , false , 0 , false
select('#', CFRunLoopObserverInvalidate(O)), CFRunLoopObserverIsValid(O) => 0 , false
CFRunLoopObserverGetActivities(CFRunLoopObserverCreateWithHandler(nil, nil, nil, nil, f)), CFRunLoopObserverDoesRepeat(CFRunLoopObserverCreateWithHandler(nil, nil, nil, nil, f)) => 0 , false
CFRunLoopObserverGetActivities() => ERR "[string \"return CFRunLoopObserverGetActivities()\"]:1: bad argument #1 to 'CFRunLoopObserverGetActivities' (userdata expected, got no value)"
CFRunLoopObserverDoesRepeat() => ERR "[string \"return CFRunLoopObserverDoesRepeat()\"]:1: bad argument #1 to 'CFRunLoopObserverDoesRepeat' (userdata expected, got no value)"
CFRunLoopObserverGetOrder() => ERR "[string \"return CFRunLoopObserverGetOrder()\"]:1: bad argument #1 to 'CFRunLoopObserverGetOrder' (userdata expected, got no value)"
CFRunLoopObserverIsValid() => ERR "[string \"return CFRunLoopObserverIsValid()\"]:1: bad argument #1 to 'CFRunLoopObserverIsValid' (userdata expected, got no value)"
CFRunLoopObserverInvalidate() => ERR "[string \"return CFRunLoopObserverInvalidate()\"]:1: bad argument #1 to 'CFRunLoopObserverInvalidate' (userdata expected, got no value)"
CFRunLoopPerformBlock() => ERR "[string \"return CFRunLoopPerformBlock()\"]:1: bad argument #3 to 'CFRunLoopPerformBlock' (function expected, got no value)"
CFRunLoopPerformBlock(rl, 'kCFRunLoopDefaultMode', 5) => ERR "[string \"return CFRunLoopPerformBlock(rl, 'kCFRunLoopD...\"]:1: bad argument #3 to 'CFRunLoopPerformBlock' (function expected, got number)"
CFRunLoopPerformBlock(rl, {}, f) => ERR "[string \"return CFRunLoopPerformBlock(rl, {}, f)\"]:1: bad argument #2 to 'CFRunLoopPerformBlock' (string expected, got table)"
CFRunLoopPerformBlock('x', nil, f) => ERR "[string \"return CFRunLoopPerformBlock('x', nil, f)\"]:1: bad argument #1 to 'CFRunLoopPerformBlock' (userdata expected, got string)"
CFRunLoopSourceCreate() => ERR "[string \"return CFRunLoopSourceCreate()\"]:1: bad argument #2 to 'CFRunLoopSourceCreate' (number expected, got no value)"
CFRunLoopSourceCreate(nil, 'x') => ERR "[string \"return CFRunLoopSourceCreate(nil, 'x')\"]:1: bad argument #2 to 'CFRunLoopSourceCreate' (number expected, got string)"
]=]
f = function() end
rl = CFRunLoopGetCurrent()
check [=[
(function() local n, a = 0 local t = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.05, 0.05, 0, 0, function(...) n = n + 1 a = select('#', ...) end) CFRunLoopAddTimer(rl, t) local r = CFRunLoopRunInMode('kCFRunLoopDefaultMode', 0.22, false) CFRunLoopTimerInvalidate(t) return r, n >= 3 and n <= 5, a end)() => 3 , true , 8
(function() local L = {} CFRunLoopPerformBlock(rl, 'kCFRunLoopDefaultMode', function(...) L[#L + 1] = 'a' .. select('#', ...) end) CFRunLoopPerformBlock(nil, nil, function() L[#L + 1] = 'b' CFRunLoopStop(rl) end) return CFRunLoopRunInMode('kCFRunLoopDefaultMode', 1, false), table.concat(L, ' ') end)() => 2 , "a0 b"
(function() CFRunLoopPerformBlock(rl, nil, function() CFRunLoopStop(rl) return 5 end) local t = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.5, 0, 0, 0, f) CFRunLoopAddTimer(rl, t) local n = select('#', CFRunLoopRun()) CFRunLoopTimerInvalidate(t) return n end)() => 0
(function() local t = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.05, 0, 0, 0, function() CFRunLoopStop(rl) end) CFRunLoopAddTimer(rl, t) local r = table.pack(CFRunLoopRunWithAutoreleasePool()) CFRunLoopTimerInvalidate(t) return r.n, math.type(r[1]), r[1] end)() => 1 , "integer" , 2
(function() local L = {} local o = CFRunLoopObserverCreateWithHandler(nil, 1 | 128, true, 0, function(...) L[#L + 1] = select('#', ...) end) CFRunLoopAddObserver(rl, o) local t = CFRunLoopTimerCreateWithHandler(nil, 0, 0, 0, 0, f) CFRunLoopAddTimer(rl, t) CFRunLoopRunInMode('kCFRunLoopDefaultMode', 0.05, false) CFRunLoopObserverInvalidate(o) return table.concat(L, ' ') end)() => "8 8"
]=]
rl = CFRunLoopGetCurrent()
function W(f, ...) local n = 0 local t = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.3, 0, 0, 0, function() n = n + 1 CFRunLoopStop(rl) end) local u = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.1, 0, 0, 0, function() n = n + 1 end) CFRunLoopAddTimer(rl, t) CFRunLoopAddTimer(rl, u) local t0 = CFAbsoluteTimeGetCurrent() local r = table.pack(pcall(f, ...)) local d = CFAbsoluteTimeGetCurrent() - t0 CFRunLoopTimerInvalidate(t) CFRunLoopTimerInvalidate(u) return r.n, r[1], tostring(r[2]), n, ('%.1f'):format(d) end
check [=[
W(CFRunLoopRunWithAutoreleasePool) => 2 , true , "2" , 2 , "0.3"
W(CFRunLoopRunWithAutoreleasePool, 'kCFRunLoopDefaultMode') => 2 , true , "2" , 2 , "0.3"
W(CFRunLoopRunWithAutoreleasePool, 'kCFRunLoopDefaultMode', 0.2) => 2 , true , "2" , 2 , "0.3"
W(CFRunLoopRunWithAutoreleasePool, 'kCFRunLoopDefaultMode', 0.2, true) => 2 , true , "2" , 2 , "0.3"
W(CFRunLoopRunWithAutoreleasePool, {}) => 2 , false , "bad argument #1 to 'CFRunLoopRunWithAutoreleasePool' (string expected, got table)" , 0 , "0.0"
W(CFRunLoopRunWithAutoreleasePool, nil, {}) => 2 , false , "bad argument #2 to 'CFRunLoopRunWithAutoreleasePool' (number expected, got table)" , 0 , "0.0"
W(CFRunLoopRunWithAutoreleasePool, 0.2) => 2 , true , "1" , 0 , "0.0"
W(CFRunLoopRunWithAutoreleasePool, 'nosuch') => 2 , true , "1" , 0 , "0.0"
W(CFRunLoopRunInMode) => 2 , true , "2" , 2 , "0.3"
W(CFRunLoopRunInMode, 'kCFRunLoopDefaultMode') => 2 , true , "2" , 2 , "0.3"
W(CFRunLoopRunInMode, 'kCFRunLoopDefaultMode', 0.2) => 2 , true , "3" , 1 , "0.2"
W(CFRunLoopRunInMode, 'kCFRunLoopDefaultMode', 0.2, false) => 2 , true , "3" , 1 , "0.2"
W(CFRunLoopRunInMode, 'kCFRunLoopDefaultMode', 0.2, true) => 2 , true , "3" , 1 , "0.2"
W(CFRunLoopRunInMode, 'kCFRunLoopDefaultMode', 0.2, 'x') => 2 , true , "3" , 1 , "0.2"
W(CFRunLoopRun) => 1 , true , "nil" , 2 , "0.3"
CFRunLoopRunWithAutoreleasePool() => 1
]=]
f = function() end
g, m = dispatch_get_global_queue(0), dispatch_get_main_queue()
check [=[
type(g), type(m), type(dispatch_get_work_queue()), dispatch_get_global_queue() == dispatch_get_global_queue(33), select('#', dispatch_get_current_queue()) => "userdata" , "userdata" , "userdata" , true , 1
dispatch_get_global_queue({}) => ERR "[string \"return dispatch_get_global_queue({})\"]:1: bad argument #1 to 'dispatch_get_global_queue' (number expected, got table)"
dispatch_get_global_queue('x') => ERR "[string \"return dispatch_get_global_queue('x')\"]:1: bad argument #1 to 'dispatch_get_global_queue' (number expected, got string)"
dispatch_after() => ERR "[string \"return dispatch_after()\"]:1: bad argument #1 to 'dispatch_after' (number expected got no value)"
dispatch_after({}, g, f) => ERR "[string \"return dispatch_after({}, g, f)\"]:1: bad argument #1 to 'dispatch_after' (number expected got table)"
dispatch_after(1, {}, f) => ERR "[string \"return dispatch_after(1, {}, f)\"]:1: bad argument #2 to 'dispatch_after' (queue expected got table)"
dispatch_after(1, g) => ERR "[string \"return dispatch_after(1, g)\"]:1: bad argument #3 to 'dispatch_after' (function expected got no value)"
dispatch_after(1, g, 5) => ERR "[string \"return dispatch_after(1, g, 5)\"]:1: bad argument #3 to 'dispatch_after' (function expected got number)"
dispatch_async() => ERR "[string \"return dispatch_async()\"]:1: bad argument #1 to 'dispatch_async' (queue expected got no value)"
dispatch_async(nil, f) => ERR "[string \"return dispatch_async(nil, f)\"]:1: bad argument #1 to 'dispatch_async' (queue expected got nil)"
dispatch_async(g) => ERR "[string \"return dispatch_async(g)\"]:1: bad argument #2 to 'dispatch_async' (function expected got no value)"
dispatch_async(g, {}) => ERR "[string \"return dispatch_async(g, {})\"]:1: bad argument #2 to 'dispatch_async' (function expected got table)"
dispatch_barrier_async() => ERR "[string \"return dispatch_barrier_async()\"]:1: bad argument #1 to 'dispatch_barrier_async' (queue expected got no value)"
dispatch_barrier_async(g) => ERR "[string \"return dispatch_barrier_async(g)\"]:1: bad argument #2 to 'dispatch_barrier_async' (function expected got no value)"
dispatch_barrier_async(g, {}) => ERR "[string \"return dispatch_barrier_async(g, {})\"]:1: bad argument #2 to 'dispatch_barrier_async' (function expected got table)"
dispatch_sync() => ERR "[string \"return dispatch_sync()\"]:1: bad argument #1 to 'dispatch_sync' (queue expected got no value)"
dispatch_sync({}, f) => ERR "[string \"return dispatch_sync({}, f)\"]:1: bad argument #1 to 'dispatch_sync' (queue expected got table)"
dispatch_sync(g) => ERR "[string \"return dispatch_sync(g)\"]:1: bad argument #2 to 'dispatch_sync' (function expected got no value)"
dispatch_barrier_sync() => ERR "[string \"return dispatch_barrier_sync()\"]:1: bad argument #1 to 'dispatch_barrier_sync' (queue expected got no value)"
dispatch_barrier_sync(g) => ERR "[string \"return dispatch_barrier_sync(g)\"]:1: bad argument #2 to 'dispatch_barrier_sync' (function expected got no value)"
dispatch_barrier_sync({}, f) => ERR "[string \"return dispatch_barrier_sync({}, f)\"]:1: bad argument #1 to 'dispatch_barrier_sync' (queue expected got table)"
dispatch_queue_create() => ERR "[string \"return dispatch_queue_create()\"]:1: bad argument #1 to 'dispatch_queue_create' (string expected, got no value)"
dispatch_queue_create({}) => ERR "[string \"return dispatch_queue_create({})\"]:1: bad argument #1 to 'dispatch_queue_create' (string expected, got table)"
dispatch_queue_create('my.q') => ERR "[string \"return dispatch_queue_create('my.q')\"]:1: bad argument #2 to 'dispatch_queue_create' (attr must be an integer, a string, or a lightuserdata)"
dispatch_queue_create('my.q', {}) => ERR "[string \"return dispatch_queue_create('my.q', {})\"]:1: bad argument #2 to 'dispatch_queue_create' (attr must be an integer, a string, or a lightuserdata)"
dispatch_queue_create('my.q', 'nosuch') => ERR "[string \"return dispatch_queue_create('my.q', 'nosuch'...\"]:1: bad argument #2 to 'dispatch_queue_create' (attr must be 'serial' or 'concurrent')"
type(dispatch_queue_create('my.q', DISPATCH_QUEUE_SERIAL)), type(dispatch_queue_create('my.c', DISPATCH_QUEUE_CONCURRENT)), type(dispatch_queue_create('my.c', 'concurrent')), type(dispatch_queue_create('my.s', 'serial')) => "userdata" , "userdata" , "userdata" , "userdata"
dispatch_queue_create_with_target() => ERR "[string \"return dispatch_queue_create_with_target()\"]:1: bad argument #1 to 'dispatch_queue_create_with_target' (string expected, got no value)"
dispatch_queue_create_with_target('my.t') => ERR "[string \"return dispatch_queue_create_with_target('my....\"]:1: bad argument #2 to 'dispatch_queue_create_with_target' (attr must be an integer, a string, or a lightuserdata)"
dispatch_queue_create_with_target('my.t', DISPATCH_QUEUE_SERIAL) => ERR "[string \"return dispatch_queue_create_with_target('my....\"]:1: bad argument #3 to 'dispatch_queue_create_with_target' (target_queue must be an integer, or a lightuserdata)"
dispatch_queue_create_with_target('my.t', DISPATCH_QUEUE_SERIAL, 'x') => ERR "[string \"return dispatch_queue_create_with_target('my....\"]:1: bad argument #3 to 'dispatch_queue_create_with_target' (target_queue must be an integer, or a lightuserdata)"
type(dispatch_queue_create_with_target('my.t', DISPATCH_QUEUE_SERIAL, g)) => "userdata"
dispatch_queue_attr_make_initially_inactive() => ERR "[string \"return dispatch_queue_attr_make_initially_ina...\"]:1: bad argument #1 to 'dispatch_queue_attr_make_initially_inactive' (must be an integer or a lightuserdata)"
dispatch_queue_attr_make_initially_inactive({}) => ERR "[string \"return dispatch_queue_attr_make_initially_ina...\"]:1: bad argument #1 to 'dispatch_queue_attr_make_initially_inactive' (must be an integer or a lightuserdata)"
type(dispatch_queue_attr_make_initially_inactive(DISPATCH_QUEUE_SERIAL)) => "userdata"
dispatch_queue_attr_make_with_qos_class() => ERR "[string \"return dispatch_queue_attr_make_with_qos_clas...\"]:1: bad argument #1 to 'dispatch_queue_attr_make_with_qos_class' (attr must be an integer, a string, or a lightuserdata)"
dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL) => userdata: PTR
dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, 'x') => ERR "[string \"return dispatch_queue_attr_make_with_qos_clas...\"]:1: bad argument #2 to 'dispatch_queue_attr_make_with_qos_class' (number expected, got string)"
type(dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, -1)) => "userdata"
dispatch_queue_attr_make_with_autorelease_frequency() => ERR "[string \"return dispatch_queue_attr_make_with_autorele...\"]:1: bad argument #1 to 'dispatch_queue_attr_make_with_autorelease_frequency' (must be an integer or a lightuserdata)"
dispatch_queue_attr_make_with_autorelease_frequency(DISPATCH_QUEUE_SERIAL) => userdata: PTR
dispatch_queue_attr_make_with_autorelease_frequency(DISPATCH_QUEUE_SERIAL, 'x') => userdata: PTR
type(dispatch_queue_attr_make_with_autorelease_frequency(DISPATCH_QUEUE_SERIAL, 1)) => "userdata"
]=]
g = dispatch_get_global_queue(0)
q = dispatch_queue_create('my.q', DISPATCH_QUEUE_SERIAL)
check [=[
(function() local s, c = nil, coroutine.running() local n = select('#', dispatch_sync(g, function(...) s = { coroutine.running() == c, select('#', ...), dispatch_get_current_queue() == g } return 1, 2 end)) return n, s[1], s[2], s[3] end)() => 0 , true , 0 , true
(function() local L = {} for i = 1, 5 do dispatch_async(q, function() L[#L + 1] = i end) end local n = select('#', dispatch_barrier_sync(q, function() L[#L + 1] = 'b' end)) return n, table.concat(L, ' ') end)() => 0 , "1 2 3 4 5 b"
(function() local s local r = table.pack(dispatch_barrier_async(q, function(...) s = select('#', ...) end)) sys.msleep(80) return r.n, type(r[1]), s end)() => 1 , "thread" , 0
(function() local s local r = table.pack(dispatch_async(g, function(...) s = select('#', ...) end)) sys.msleep(80) return r.n, type(r[1]), s end)() => 1 , "thread" , 0
(function() local s local t = sys.tick and sys.tick() or 0 local r = table.pack(dispatch_after(60, g, function(...) s = select('#', ...) end)) sys.msleep(20) local early = s sys.msleep(150) return r.n, type(r[1]), early, s end)() => 1 , "thread" , nil , 0
dispatch_sync(g, function() error('boom', 0) end) => ERR "boom"
dispatch_barrier_sync(q, function() error('boom', 0) end) => ERR "boom"
]=]
check [=[
CFRelease() => ERR "[string \"return CFRelease()\"]:1: bad argument #1 to 'CFRelease' (userdata expected, got no value)"
CFRelease({}) => ERR "[string \"return CFRelease({})\"]:1: bad argument #1 to 'CFRelease' (userdata expected, got table)"
CFRelease('x') => ERR "[string \"return CFRelease('x')\"]:1: bad argument #1 to 'CFRelease' (userdata expected, got string)"
type(dispatch_get_main_queue()), select('#', dispatch_get_main_queue()), dispatch_get_main_queue() == dispatch_get_main_queue() => "userdata" , 1 , true
type(dispatch_get_main_queue(5)) => "userdata"
]=]
k = IOHIDEventCreateKeyboardEvent(nil, 77, 7, 4, true, 0)
hand = IOHIDEventCreateDigitizerEvent(nil, 5, 3, 99, 1, 2, 4, 0.25, 0.5, 0.75, 0.125, 0.5, true, false, 0)
finger = IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 6, 1, 2, 3, 0.25, 0.5, 0.75, 0.125, 90, 5, 6, 0.5, 0.75, 0.25, true, true, 0)
KU, KD, FX, FY = 3 << 16 | 1, 3 << 16 | 2, 11 << 16, 11 << 16 | 1
check [=[
IOHIDEventGetType() => ERR "[string \"return IOHIDEventGetType()\"]:1: bad argument #1 to 'IOHIDEventGetType' (userdata expected, got no value)"
IOHIDEventGetType({}) => ERR "[string \"return IOHIDEventGetType({})\"]:1: bad argument #1 to 'IOHIDEventGetType' (userdata expected, got table)"
IOHIDEventGetType('x') => ERR "[string \"return IOHIDEventGetType('x')\"]:1: bad argument #1 to 'IOHIDEventGetType' (userdata expected, got string)"
IOHIDEventGetParent() => ERR "[string \"return IOHIDEventGetParent()\"]:1: bad argument #1 to 'IOHIDEventGetParent' (userdata expected, got no value)"
IOHIDEventGetParent({}) => ERR "[string \"return IOHIDEventGetParent({})\"]:1: bad argument #1 to 'IOHIDEventGetParent' (userdata expected, got table)"
IOHIDEventGetParent('x') => ERR "[string \"return IOHIDEventGetParent('x')\"]:1: bad argument #1 to 'IOHIDEventGetParent' (userdata expected, got string)"
IOHIDEventGetChildren() => ERR "[string \"return IOHIDEventGetChildren()\"]:1: bad argument #1 to 'IOHIDEventGetChildren' (userdata expected, got no value)"
IOHIDEventGetChildren({}) => ERR "[string \"return IOHIDEventGetChildren({})\"]:1: bad argument #1 to 'IOHIDEventGetChildren' (userdata expected, got table)"
IOHIDEventGetChildren('x') => ERR "[string \"return IOHIDEventGetChildren('x')\"]:1: bad argument #1 to 'IOHIDEventGetChildren' (userdata expected, got string)"
IOHIDEventGetEventFlags() => ERR "[string \"return IOHIDEventGetEventFlags()\"]:1: bad argument #1 to 'IOHIDEventGetEventFlags' (userdata expected, got no value)"
IOHIDEventGetEventFlags({}) => ERR "[string \"return IOHIDEventGetEventFlags({})\"]:1: bad argument #1 to 'IOHIDEventGetEventFlags' (userdata expected, got table)"
IOHIDEventGetEventFlags('x') => ERR "[string \"return IOHIDEventGetEventFlags('x')\"]:1: bad argument #1 to 'IOHIDEventGetEventFlags' (userdata expected, got string)"
IOHIDEventGetSenderID() => ERR "[string \"return IOHIDEventGetSenderID()\"]:1: bad argument #1 to 'IOHIDEventGetSenderID' (userdata expected, got no value)"
IOHIDEventGetSenderID({}) => ERR "[string \"return IOHIDEventGetSenderID({})\"]:1: bad argument #1 to 'IOHIDEventGetSenderID' (userdata expected, got table)"
IOHIDEventGetSenderID('x') => ERR "[string \"return IOHIDEventGetSenderID('x')\"]:1: bad argument #1 to 'IOHIDEventGetSenderID' (userdata expected, got string)"
IOHIDEventGetTimeStamp() => ERR "[string \"return IOHIDEventGetTimeStamp()\"]:1: bad argument #1 to 'IOHIDEventGetTimeStamp' (userdata expected, got no value)"
IOHIDEventGetTimeStamp({}) => ERR "[string \"return IOHIDEventGetTimeStamp({})\"]:1: bad argument #1 to 'IOHIDEventGetTimeStamp' (userdata expected, got table)"
IOHIDEventGetTimeStamp('x') => ERR "[string \"return IOHIDEventGetTimeStamp('x')\"]:1: bad argument #1 to 'IOHIDEventGetTimeStamp' (userdata expected, got string)"
IOHIDEventGetAttributeData() => ERR "[string \"return IOHIDEventGetAttributeData()\"]:1: bad argument #1 to 'IOHIDEventGetAttributeData' (userdata expected, got no value)"
IOHIDEventGetAttributeData({}) => ERR "[string \"return IOHIDEventGetAttributeData({})\"]:1: bad argument #1 to 'IOHIDEventGetAttributeData' (userdata expected, got table)"
IOHIDEventGetAttributeData('x') => ERR "[string \"return IOHIDEventGetAttributeData('x')\"]:1: bad argument #1 to 'IOHIDEventGetAttributeData' (userdata expected, got string)"
IOHIDEventGetAttributeDataLength() => ERR "[string \"return IOHIDEventGetAttributeDataLength()\"]:1: bad argument #1 to 'IOHIDEventGetAttributeDataLength' (userdata expected, got no value)"
IOHIDEventGetAttributeDataLength({}) => ERR "[string \"return IOHIDEventGetAttributeDataLength({})\"]:1: bad argument #1 to 'IOHIDEventGetAttributeDataLength' (userdata expected, got table)"
IOHIDEventGetAttributeDataLength('x') => ERR "[string \"return IOHIDEventGetAttributeDataLength('x')\"]:1: bad argument #1 to 'IOHIDEventGetAttributeDataLength' (userdata expected, got string)"
IOHIDEventGetAttributeDataPtr() => ERR "[string \"return IOHIDEventGetAttributeDataPtr()\"]:1: bad argument #1 to 'IOHIDEventGetAttributeDataPtr' (userdata expected, got no value)"
IOHIDEventGetAttributeDataPtr({}) => ERR "[string \"return IOHIDEventGetAttributeDataPtr({})\"]:1: bad argument #1 to 'IOHIDEventGetAttributeDataPtr' (userdata expected, got table)"
IOHIDEventGetAttributeDataPtr('x') => ERR "[string \"return IOHIDEventGetAttributeDataPtr('x')\"]:1: bad argument #1 to 'IOHIDEventGetAttributeDataPtr' (userdata expected, got string)"
IOHIDEventSetEventFlags() => ERR "[string \"return IOHIDEventSetEventFlags()\"]:1: bad argument #1 to 'IOHIDEventSetEventFlags' (userdata expected, got no value)"
IOHIDEventSetEventFlags(k) => ERR "[string \"return IOHIDEventSetEventFlags(k)\"]:1: bad argument #2 to 'IOHIDEventSetEventFlags' (number expected, got no value)"
IOHIDEventSetEventFlags(k, {}) => ERR "[string \"return IOHIDEventSetEventFlags(k, {})\"]:1: bad argument #2 to 'IOHIDEventSetEventFlags' (number expected, got table)"
IOHIDEventSetSenderID() => ERR "[string \"return IOHIDEventSetSenderID()\"]:1: bad argument #1 to 'IOHIDEventSetSenderID' (userdata expected, got no value)"
IOHIDEventSetSenderID(k) => ERR "[string \"return IOHIDEventSetSenderID(k)\"]:1: bad argument #2 to 'IOHIDEventSetSenderID' (number expected, got no value)"
IOHIDEventSetSenderID(k, {}) => ERR "[string \"return IOHIDEventSetSenderID(k, {})\"]:1: bad argument #2 to 'IOHIDEventSetSenderID' (number expected, got table)"
IOHIDEventSetTimeStamp() => ERR "[string \"return IOHIDEventSetTimeStamp()\"]:1: bad argument #1 to 'IOHIDEventSetTimeStamp' (userdata expected, got no value)"
IOHIDEventSetTimeStamp(k) => ERR "[string \"return IOHIDEventSetTimeStamp(k)\"]:1: bad argument #2 to 'IOHIDEventSetTimeStamp' (number expected, got no value)"
IOHIDEventSetTimeStamp(k, {}) => ERR "[string \"return IOHIDEventSetTimeStamp(k, {})\"]:1: bad argument #2 to 'IOHIDEventSetTimeStamp' (number expected, got table)"
IOHIDEventSetAttributeData() => ERR "[string \"return IOHIDEventSetAttributeData()\"]:1: bad argument #1 to 'IOHIDEventSetAttributeData' (userdata expected, got no value)"
IOHIDEventSetAttributeData(k) => ERR "[string \"return IOHIDEventSetAttributeData(k)\"]:1: bad argument #2 to 'IOHIDEventSetAttributeData' (string expected, got no value)"
IOHIDEventSetAttributeData(k, {}) => ERR "[string \"return IOHIDEventSetAttributeData(k, {})\"]:1: bad argument #2 to 'IOHIDEventSetAttributeData' (string expected, got table)"
IOHIDEventGetFloatValue() => ERR "[string \"return IOHIDEventGetFloatValue()\"]:1: bad argument #1 to 'IOHIDEventGetFloatValue' (userdata expected, got no value)"
IOHIDEventGetFloatValue(k) => ERR "[string \"return IOHIDEventGetFloatValue(k)\"]:1: bad argument #2 to 'IOHIDEventGetFloatValue' (number expected, got no value)"
IOHIDEventGetFloatValue(k, {}) => ERR "[string \"return IOHIDEventGetFloatValue(k, {})\"]:1: bad argument #2 to 'IOHIDEventGetFloatValue' (number expected, got table)"
IOHIDEventGetFloatValueWithOptions() => ERR "[string \"return IOHIDEventGetFloatValueWithOptions()\"]:1: bad argument #1 to 'IOHIDEventGetFloatValueWithOptions' (userdata expected, got no value)"
IOHIDEventGetFloatValueWithOptions(k) => ERR "[string \"return IOHIDEventGetFloatValueWithOptions(k)\"]:1: bad argument #2 to 'IOHIDEventGetFloatValueWithOptions' (number expected, got no value)"
IOHIDEventGetFloatValueWithOptions(k, {}) => ERR "[string \"return IOHIDEventGetFloatValueWithOptions(k, ...\"]:1: bad argument #2 to 'IOHIDEventGetFloatValueWithOptions' (number expected, got table)"
IOHIDEventGetIntegerValue() => ERR "[string \"return IOHIDEventGetIntegerValue()\"]:1: bad argument #1 to 'IOHIDEventGetIntegerValue' (userdata expected, got no value)"
IOHIDEventGetIntegerValue(k) => ERR "[string \"return IOHIDEventGetIntegerValue(k)\"]:1: bad argument #2 to 'IOHIDEventGetIntegerValue' (number expected, got no value)"
IOHIDEventGetIntegerValue(k, {}) => ERR "[string \"return IOHIDEventGetIntegerValue(k, {})\"]:1: bad argument #2 to 'IOHIDEventGetIntegerValue' (number expected, got table)"
IOHIDEventGetIntegerValueWithOptions() => ERR "[string \"return IOHIDEventGetIntegerValueWithOptions()...\"]:1: bad argument #1 to 'IOHIDEventGetIntegerValueWithOptions' (userdata expected, got no value)"
IOHIDEventGetIntegerValueWithOptions(k) => ERR "[string \"return IOHIDEventGetIntegerValueWithOptions(k...\"]:1: bad argument #2 to 'IOHIDEventGetIntegerValueWithOptions' (number expected, got no value)"
IOHIDEventGetIntegerValueWithOptions(k, {}) => ERR "[string \"return IOHIDEventGetIntegerValueWithOptions(k...\"]:1: bad argument #2 to 'IOHIDEventGetIntegerValueWithOptions' (number expected, got table)"
IOHIDEventAppendEvent() => ERR "[string \"return IOHIDEventAppendEvent()\"]:1: bad argument #1 to 'IOHIDEventAppendEvent' (userdata expected, got no value)"
IOHIDEventAppendEvent(k) => ERR "[string \"return IOHIDEventAppendEvent(k)\"]:1: bad argument #2 to 'IOHIDEventAppendEvent' (userdata expected, got no value)"
IOHIDEventAppendEvent(k, {}) => ERR "[string \"return IOHIDEventAppendEvent(k, {})\"]:1: bad argument #2 to 'IOHIDEventAppendEvent' (userdata expected, got table)"
IOHIDEventRemoveEvent() => ERR "[string \"return IOHIDEventRemoveEvent()\"]:1: bad argument #1 to 'IOHIDEventRemoveEvent' (userdata expected, got no value)"
IOHIDEventRemoveEvent(k) => ERR "[string \"return IOHIDEventRemoveEvent(k)\"]:1: bad argument #2 to 'IOHIDEventRemoveEvent' (userdata expected, got no value)"
IOHIDEventRemoveEvent(k, {}) => ERR "[string \"return IOHIDEventRemoveEvent(k, {})\"]:1: bad argument #2 to 'IOHIDEventRemoveEvent' (userdata expected, got table)"
IOHIDEventSetFloatValue() => ERR "[string \"return IOHIDEventSetFloatValue()\"]:1: bad argument #1 to 'IOHIDEventSetFloatValue' (userdata expected, got no value)"
IOHIDEventSetFloatValue(k, FX) => ERR "[string \"return IOHIDEventSetFloatValue(k, FX)\"]:1: bad argument #3 to 'IOHIDEventSetFloatValue' (number expected, got no value)"
IOHIDEventSetFloatValue(k, FX, 'x') => ERR "[string \"return IOHIDEventSetFloatValue(k, FX, 'x')\"]:1: bad argument #3 to 'IOHIDEventSetFloatValue' (number expected, got string)"
IOHIDEventSetFloatValue(k, 1.5, 1) => ERR "[string \"return IOHIDEventSetFloatValue(k, 1.5, 1)\"]:1: bad argument #2 to 'IOHIDEventSetFloatValue' (number has no integer representation)"
IOHIDEventSetFloatValueWithOptions() => ERR "[string \"return IOHIDEventSetFloatValueWithOptions()\"]:1: bad argument #1 to 'IOHIDEventSetFloatValueWithOptions' (userdata expected, got no value)"
IOHIDEventSetFloatValueWithOptions(k, FX) => ERR "[string \"return IOHIDEventSetFloatValueWithOptions(k, ...\"]:1: bad argument #3 to 'IOHIDEventSetFloatValueWithOptions' (number expected, got no value)"
IOHIDEventSetFloatValueWithOptions(k, FX, 'x') => ERR "[string \"return IOHIDEventSetFloatValueWithOptions(k, ...\"]:1: bad argument #3 to 'IOHIDEventSetFloatValueWithOptions' (number expected, got string)"
IOHIDEventSetFloatValueWithOptions(k, 1.5, 1) => ERR "[string \"return IOHIDEventSetFloatValueWithOptions(k, ...\"]:1: bad argument #2 to 'IOHIDEventSetFloatValueWithOptions' (number has no integer representation)"
IOHIDEventSetIntegerValue() => ERR "[string \"return IOHIDEventSetIntegerValue()\"]:1: bad argument #1 to 'IOHIDEventSetIntegerValue' (userdata expected, got no value)"
IOHIDEventSetIntegerValue(k, FX) => ERR "[string \"return IOHIDEventSetIntegerValue(k, FX)\"]:1: bad argument #3 to 'IOHIDEventSetIntegerValue' (number expected, got no value)"
IOHIDEventSetIntegerValue(k, FX, 'x') => ERR "[string \"return IOHIDEventSetIntegerValue(k, FX, 'x')\"]:1: bad argument #3 to 'IOHIDEventSetIntegerValue' (number expected, got string)"
IOHIDEventSetIntegerValue(k, 1.5, 1) => ERR "[string \"return IOHIDEventSetIntegerValue(k, 1.5, 1)\"]:1: bad argument #2 to 'IOHIDEventSetIntegerValue' (number has no integer representation)"
IOHIDEventSetIntegerValueWithOptions() => ERR "[string \"return IOHIDEventSetIntegerValueWithOptions()...\"]:1: bad argument #1 to 'IOHIDEventSetIntegerValueWithOptions' (userdata expected, got no value)"
IOHIDEventSetIntegerValueWithOptions(k, FX) => ERR "[string \"return IOHIDEventSetIntegerValueWithOptions(k...\"]:1: bad argument #3 to 'IOHIDEventSetIntegerValueWithOptions' (number expected, got no value)"
IOHIDEventSetIntegerValueWithOptions(k, FX, 'x') => ERR "[string \"return IOHIDEventSetIntegerValueWithOptions(k...\"]:1: bad argument #3 to 'IOHIDEventSetIntegerValueWithOptions' (number expected, got string)"
IOHIDEventSetIntegerValueWithOptions(k, 1.5, 1) => ERR "[string \"return IOHIDEventSetIntegerValueWithOptions(k...\"]:1: bad argument #2 to 'IOHIDEventSetIntegerValueWithOptions' (number has no integer representation)"
IOHIDEventGetFloatValue(k, 1.5) => ERR "[string \"return IOHIDEventGetFloatValue(k, 1.5)\"]:1: bad argument #2 to 'IOHIDEventGetFloatValue' (number has no integer representation)"
IOHIDEventSetIntegerValue(k, KU, 1.5) => ERR "[string \"return IOHIDEventSetIntegerValue(k, KU, 1.5)\"]:1: bad argument #3 to 'IOHIDEventSetIntegerValue' (number has no integer representation)"
IOHIDEventSetAttributeData(k, 5) => (none)
IOHIDEventCreateKeyboardEvent() => ERR "[string \"return IOHIDEventCreateKeyboardEvent()\"]:1: bad argument #2 to 'IOHIDEventCreateKeyboardEvent' (number expected, got no value)"
IOHIDEventCreateKeyboardEvent({}) => ERR "[string \"return IOHIDEventCreateKeyboardEvent({})\"]:1: bad argument #1 to 'IOHIDEventCreateKeyboardEvent' (userdata expected, got table)"
IOHIDEventCreateKeyboardEvent(nil, 1) => ERR "[string \"return IOHIDEventCreateKeyboardEvent(nil, 1)\"]:1: bad argument #3 to 'IOHIDEventCreateKeyboardEvent' (number expected, got no value)"
IOHIDEventCreateKeyboardEvent(nil, 1, 7) => ERR "[string \"return IOHIDEventCreateKeyboardEvent(nil, 1, ...\"]:1: bad argument #4 to 'IOHIDEventCreateKeyboardEvent' (number expected, got no value)"
IOHIDEventCreateKeyboardEvent(nil, 1, 7, 'x') => ERR "[string \"return IOHIDEventCreateKeyboardEvent(nil, 1, ...\"]:1: bad argument #4 to 'IOHIDEventCreateKeyboardEvent' (number expected, got string)"
type(IOHIDEventCreateKeyboardEvent(nil, 1, 7, 4)) => ERR "[string \"return type(IOHIDEventCreateKeyboardEvent(nil...\"]:1: bad argument #5 to 'IOHIDEventCreateKeyboardEvent' (boolean expected, got no value)"
type(IOHIDEventCreateKeyboardEvent(nil, 1, 7, 4, 1)) => "userdata"
IOHIDEventCreateDigitizerEvent() => ERR "[string \"return IOHIDEventCreateDigitizerEvent()\"]:1: bad argument #2 to 'IOHIDEventCreateDigitizerEvent' (number expected, got no value)"
IOHIDEventCreateDigitizerEvent(nil, 1) => ERR "[string \"return IOHIDEventCreateDigitizerEvent(nil, 1)...\"]:1: bad argument #3 to 'IOHIDEventCreateDigitizerEvent' (number expected, got no value)"
IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0) => ERR "[string \"return IOHIDEventCreateDigitizerEvent(nil, 1,...\"]:1: bad argument #8 to 'IOHIDEventCreateDigitizerEvent' (number expected, got no value)"
IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0, 0, 0) => ERR "[string \"return IOHIDEventCreateDigitizerEvent(nil, 1,...\"]:1: bad argument #10 to 'IOHIDEventCreateDigitizerEvent' (number expected, got no value)"
IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0, 0, 0, 0, 0) => ERR "[string \"return IOHIDEventCreateDigitizerEvent(nil, 1,...\"]:1: bad argument #12 to 'IOHIDEventCreateDigitizerEvent' (number expected, got no value)"
type(IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0, 0, 0, 0, 0, 0)) => ERR "[string \"return type(IOHIDEventCreateDigitizerEvent(ni...\"]:1: bad argument #13 to 'IOHIDEventCreateDigitizerEvent' (boolean expected, got no value)"
IOHIDEventCreateDigitizerFingerEventWithQuality() => ERR "[string \"return IOHIDEventCreateDigitizerFingerEventWi...\"]:1: bad argument #2 to 'IOHIDEventCreateDigitizerFingerEventWithQuality' (number expected, got no value)"
IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 1, 1, 1, 1) => ERR "[string \"return IOHIDEventCreateDigitizerFingerEventWi...\"]:1: bad argument #6 to 'IOHIDEventCreateDigitizerFingerEventWithQuality' (number expected, got no value)"
IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 1, 1, 1, 1, 0, 0, 0, 0, 0) => ERR "[string \"return IOHIDEventCreateDigitizerFingerEventWi...\"]:1: bad argument #11 to 'IOHIDEventCreateDigitizerFingerEventWithQuality' (number expected, got no value)"
IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0) => ERR "[string \"return IOHIDEventCreateDigitizerFingerEventWi...\"]:1: bad argument #15 to 'IOHIDEventCreateDigitizerFingerEventWithQuality' (number expected, got no value)"
type(IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) => ERR "[string \"return type(IOHIDEventCreateDigitizerFingerEv...\"]:1: bad argument #16 to 'IOHIDEventCreateDigitizerFingerEventWithQuality' (boolean expected, got no value)"
IOHIDEventSystemClientDispatchEvent() => ERR "[string \"return IOHIDEventSystemClientDispatchEvent()\"]:1: bad argument #1 to 'IOHIDEventSystemClientDispatchEvent' (userdata expected, got no value)"
IOHIDEventSystemClientDispatchEvent('x') => ERR "[string \"return IOHIDEventSystemClientDispatchEvent('x...\"]:1: bad argument #1 to 'IOHIDEventSystemClientDispatchEvent' (userdata expected, got string)"
IOHIDEventSystemClientCreate('x') => ERR "[string \"return IOHIDEventSystemClientCreate('x')\"]:1: bad argument #1 to 'IOHIDEventSystemClientCreate' (userdata expected, got string)"
IOHIDEventSystemClientCreate({}) => ERR "[string \"return IOHIDEventSystemClientCreate({})\"]:1: bad argument #1 to 'IOHIDEventSystemClientCreate' (userdata expected, got table)"
type(k), type(hand), type(finger), IOHIDEventGetType(k), IOHIDEventGetType(hand), IOHIDEventGetType(finger) => "userdata" , "userdata" , "userdata" , 3 , 11 , 11
IOHIDEventGetTimeStamp(k), IOHIDEventGetIntegerValue(k, 3 << 16), IOHIDEventGetIntegerValue(k, KU), IOHIDEventGetIntegerValue(k, KD) => 77 , 7 , 4 , 1
IOHIDEventGetFloatValue(k, KU), IOHIDEventGetFloatValueWithOptions(k, KU, 0), IOHIDEventGetFloatValueWithOptions(k, KU), IOHIDEventGetIntegerValueWithOptions(k, KU, 0), IOHIDEventGetIntegerValueWithOptions(k, KU) => ERR "[string \"return IOHIDEventGetFloatValue(k, KU), IOHIDE...\"]:1: bad argument #3 to 'IOHIDEventGetFloatValueWithOptions' (number expected, got no value)"
IOHIDEventGetFloatValue(finger, FX), IOHIDEventGetFloatValue(finger, FY), IOHIDEventGetFloatValue(finger, 11 << 16 | 2), IOHIDEventGetFloatValue(finger, 11 << 16 | 10) => f:0.25 , f:0.5 , f:0.75 , f:0.125
IOHIDEventGetIntegerValue(finger, 11 << 16 | 5), IOHIDEventGetIntegerValue(finger, 11 << 16 | 6), IOHIDEventGetIntegerValue(finger, 11 << 16 | 7), IOHIDEventGetIntegerValue(finger, 11 << 16 | 8), IOHIDEventGetIntegerValue(finger, 11 << 16 | 9) => 1 , 2 , 3 , 1 , 1
IOHIDEventGetIntegerValue(hand, 11 << 16 | 4), IOHIDEventGetIntegerValue(hand, 11 << 16 | 5), IOHIDEventGetIntegerValue(hand, 11 << 16 | 6), IOHIDEventGetIntegerValue(hand, 11 << 16 | 7), IOHIDEventGetFloatValue(hand, FX) => 3 , 2 , 4 , 99 , f:0.25
IOHIDEventGetChildren(hand), IOHIDEventGetParent(finger) => {} , userdata: PTR
select('#', IOHIDEventAppendEvent(hand, finger, 0)), #IOHIDEventGetChildren(hand), IOHIDEventGetChildren(hand)[1] == finger, IOHIDEventGetParent(finger) == hand => 0 , 1 , true , true
select('#', IOHIDEventRemoveEvent(hand, finger, 0)), #IOHIDEventGetChildren(hand), IOHIDEventGetParent(finger) => 0 , 0 , userdata: PTR
select('#', IOHIDEventAppendEvent(hand, finger)), #IOHIDEventGetChildren(hand), select('#', IOHIDEventRemoveEvent(hand, finger)), #IOHIDEventGetChildren(hand) => 0 , 1 , 0 , 0
select('#', IOHIDEventSetFloatValue(finger, FX, 0.125)), IOHIDEventGetFloatValue(finger, FX) => 0 , f:0.125
select('#', IOHIDEventSetFloatValueWithOptions(finger, FY, 0.75, 0)), IOHIDEventGetFloatValue(finger, FY) => 0 , f:0.75
select('#', IOHIDEventSetFloatValueWithOptions(finger, FY, 1)), IOHIDEventGetFloatValue(finger, FY) => ERR "[string \"return select('#', IOHIDEventSetFloatValueWit...\"]:1: bad argument #4 to 'IOHIDEventSetFloatValueWithOptions' (number expected, got no value)"
select('#', IOHIDEventSetIntegerValue(k, KU, 40)), IOHIDEventGetIntegerValue(k, KU), select('#', IOHIDEventSetIntegerValueWithOptions(k, KU, 41, 0)), IOHIDEventGetIntegerValue(k, KU), select('#', IOHIDEventSetIntegerValueWithOptions(k, KU, 42)), IOHIDEventGetIntegerValue(k, KU) => ERR "[string \"return select('#', IOHIDEventSetIntegerValue(...\"]:1: bad argument #4 to 'IOHIDEventSetIntegerValueWithOptions' (number expected, got no value)"
IOHIDEventGetEventFlags(k), select('#', IOHIDEventSetEventFlags(k, 65537)), IOHIDEventGetEventFlags(k) => ?
IOHIDEventGetSenderID(k), select('#', IOHIDEventSetSenderID(k, 1234567890123)), IOHIDEventGetSenderID(k) => 0 , 0 , 1234567890123
select('#', IOHIDEventSetTimeStamp(k, 12)), IOHIDEventGetTimeStamp(k) => 0 , 12
IOHIDEventGetAttributeData(finger), IOHIDEventGetAttributeDataLength(finger), IOHIDEventGetAttributeDataPtr(finger) => "" , 0 , userdata: PTR
select('#', IOHIDEventSetAttributeData(finger, 'a\0b\255')), IOHIDEventGetAttributeData(finger), IOHIDEventGetAttributeDataLength(finger), type(IOHIDEventGetAttributeDataPtr(finger)) => ?
select('#', IOHIDEventSetAttributeData(finger, '')), IOHIDEventGetAttributeData(finger), IOHIDEventGetAttributeDataLength(finger) => 0 , "" , 0
]=]
hand = IOHIDEventCreateDigitizerEvent(nil, 5, 3, 99, 1, 2, 4, 0.25, 0.5, 0.75, 0.125, 0.5, true, false, 0)
k = IOHIDEventCreateKeyboardEvent(nil, 77, 7, 4, true, 0)
F = 11 << 16
check [=[
IOHIDEventGetIntegerValue(hand, F | 3), IOHIDEventGetIntegerValue(hand, F | 4), IOHIDEventGetIntegerValue(hand, F | 5), IOHIDEventGetIntegerValue(hand, F | 6), IOHIDEventGetIntegerValue(hand, F | 7), IOHIDEventGetIntegerValue(hand, F | 8), IOHIDEventGetIntegerValue(hand, F | 9) => ?
IOHIDEventGetFloatValue(hand, F), IOHIDEventGetFloatValue(hand, F | 1), IOHIDEventGetFloatValue(hand, F | 2), IOHIDEventGetFloatValue(hand, F | 10), IOHIDEventGetFloatValue(hand, F | 11) => ?
IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0, 0, 0, 0, 0, 0, true) => ERR "[string \"return IOHIDEventCreateDigitizerEvent(nil, 1,...\"]:1: bad argument #14 to 'IOHIDEventCreateDigitizerEvent' (boolean expected, got no value)"
type(IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0, 0, 0, 0, 0, 0, true, false)) => ERR "[string \"return type(IOHIDEventCreateDigitizerEvent(ni...\"]:1: bad argument #15 to 'IOHIDEventCreateDigitizerEvent' (number expected, got no value)"
type(IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0)) => ERR "[string \"return type(IOHIDEventCreateDigitizerEvent(ni...\"]:1: bad argument #13 to 'IOHIDEventCreateDigitizerEvent' (boolean expected, got number)"
type(IOHIDEventCreateDigitizerEvent(nil, 1, 3, 1, 1, 0, 0, 0, 0, 0, 0, 0, true, false, 'x')) => ERR "[string \"return type(IOHIDEventCreateDigitizerEvent(ni...\"]:1: bad argument #15 to 'IOHIDEventCreateDigitizerEvent' (number expected, got string)"
type(IOHIDEventCreateKeyboardEvent(nil, 1, 7, 4, true)) => "userdata"
type(IOHIDEventCreateKeyboardEvent(nil, 1, 7, 4, true, 'x')) => ERR "[string \"return type(IOHIDEventCreateKeyboardEvent(nil...\"]:1: bad argument #6 to 'IOHIDEventCreateKeyboardEvent' (number expected, got string)"
type(IOHIDEventCreateKeyboardEvent(nil, 1, 7, 4, nil, 0)) => ERR "[string \"return type(IOHIDEventCreateKeyboardEvent(nil...\"]:1: bad argument #5 to 'IOHIDEventCreateKeyboardEvent' (boolean expected, got nil)"
type(IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, true)) => ERR "[string \"return type(IOHIDEventCreateDigitizerFingerEv...\"]:1: bad argument #17 to 'IOHIDEventCreateDigitizerFingerEventWithQuality' (boolean expected, got no value)"
type(IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, true, true)) => ERR "[string \"return type(IOHIDEventCreateDigitizerFingerEv...\"]:1: bad argument #18 to 'IOHIDEventCreateDigitizerFingerEventWithQuality' (number expected, got no value)"
IOHIDEventGetFloatValueWithOptions(k, 3 << 16) => ERR "[string \"return IOHIDEventGetFloatValueWithOptions(k, ...\"]:1: bad argument #3 to 'IOHIDEventGetFloatValueWithOptions' (number expected, got no value)"
IOHIDEventGetIntegerValueWithOptions(k, 3 << 16) => ERR "[string \"return IOHIDEventGetIntegerValueWithOptions(k...\"]:1: bad argument #3 to 'IOHIDEventGetIntegerValueWithOptions' (number expected, got no value)"
IOHIDEventGetIntegerValueWithOptions(k, 3 << 16, 'x') => ERR "[string \"return IOHIDEventGetIntegerValueWithOptions(k...\"]:1: bad argument #3 to 'IOHIDEventGetIntegerValueWithOptions' (number expected, got string)"
IOHIDEventGetFloatValue(k, 3 << 16), IOHIDEventGetFloatValueWithOptions(k, 3 << 16, 0), IOHIDEventGetIntegerValueWithOptions(k, 3 << 16, 0) => f:7.0 , f:7.0 , 7
select('#', IOHIDEventAppendEvent(hand, k, 'x')) => 0
IOHIDEventSetFloatValueWithOptions(k, 3 << 16, 1) => ERR "[string \"return IOHIDEventSetFloatValueWithOptions(k, ...\"]:1: bad argument #4 to 'IOHIDEventSetFloatValueWithOptions' (number expected, got no value)"
IOHIDEventSetIntegerValueWithOptions(k, 3 << 16, 1) => ERR "[string \"return IOHIDEventSetIntegerValueWithOptions(k...\"]:1: bad argument #4 to 'IOHIDEventSetIntegerValueWithOptions' (number expected, got no value)"
select('#', IOHIDEventSetIntegerValueWithOptions(k, 3 << 16, 9, 0)), IOHIDEventGetIntegerValue(k, 3 << 16) => 0 , 9
pointer_to_int(IOHIDEventGetParent(k)), pointer_to_int(IOHIDEventGetAttributeDataPtr(k)) => ?
]=]
k = IOHIDEventCreateKeyboardEvent(nil, 77, 7, 4, true, 0)
hand = IOHIDEventCreateDigitizerEvent(nil, 5, 3, 1, 1, 0, 0, 0.25, 0.5, 0.75, 0.125, 0.5, true, false, 0)
finger = IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 6, 1, 2, 3, 0.25, 0.5, 0.75, 0.125, 90, 5, 6, 0.5, 0.75, 0.25, true, true, 0)
check [=[
IOHIDEventGetParent(k) == k, IOHIDEventGetParent(k) == IOHIDEventGetParent(hand), IOHIDEventGetParent(finger) == int_to_pointer(0), IOHIDEventGetParent(k) == IOHIDEventGetParent(k) => false , true , true , true
select('#', IOHIDEventAppendEvent(hand, finger, 0)), IOHIDEventGetParent(finger) == hand, IOHIDEventGetParent(hand) == int_to_pointer(0), IOHIDEventGetParent(hand) == hand => 0 , true , true , false
select('#', IOHIDEventRemoveEvent(hand, finger, 0)), IOHIDEventGetParent(finger) == hand, IOHIDEventGetParent(finger) == int_to_pointer(0), IOHIDEventGetParent(finger) == finger => ?
IOHIDEventGetAttributeDataPtr(k) == int_to_pointer(0) => true
]=]
f = function() end
ffi = require 'ffi'
buf = ffi.new('char[16]', 'hello world') p = int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', ffi.cast('void *', buf))))
check [=[
memory_read_str(p), memory_read_str(p, 5), select('#', memory_write_str(p, 'HEY')), ffi.string(buf) => "hello world" , "hello" , 0 , "HEYlo world"
memory_read_str() => ERR "[string \"return memory_read_str()\"]:1: bad argument #1 to 'memory_read_str' (userdata expected, got no value)"
memory_read_str(p, 'x') => ERR "[string \"return memory_read_str(p, 'x')\"]:1: bad argument #2 to 'memory_read_str' (number expected, got string)"
memory_read_str({}) => ERR "[string \"return memory_read_str({})\"]:1: bad argument #1 to 'memory_read_str' (userdata expected, got table)"
memory_write_str() => ERR "[string \"return memory_write_str()\"]:1: bad argument #1 to 'memory_write_str' (userdata expected, got no value)"
memory_write_str(p) => ERR "[string \"return memory_write_str(p)\"]:1: bad argument #2 to 'memory_write_str' (string expected, got no value)"
memory_write_str(p, {}) => ERR "[string \"return memory_write_str(p, {})\"]:1: bad argument #2 to 'memory_write_str' (string expected, got table)"
memory_write_str('x', 'y') => ERR "[string \"return memory_write_str('x', 'y')\"]:1: bad argument #1 to 'memory_write_str' (userdata expected, got string)"
new_fixed_block_8() => ERR "[string \"return new_fixed_block_8()\"]:1: bad argument #1 to 'new_fixed_block_8' (function expected, got no value)"
new_fixed_block_8(5) => ERR "[string \"return new_fixed_block_8(5)\"]:1: bad argument #1 to 'new_fixed_block_8' (function expected, got number)"
new_fixed_block_x() => ERR "[string \"return new_fixed_block_x()\"]:1: bad argument #1 to 'new_fixed_block_x' (function expected, got no value)"
new_fixed_block_x(f) => userdata: PTR
new_fixed_block_x(f, 'x') => userdata: PTR
new_fixed_block_x_stret() => ERR "[string \"return new_fixed_block_x_stret()\"]:1: bad argument #1 to 'new_fixed_block_x_stret' (function expected, got no value)"
new_fixed_block_x_stret(f) => userdata: PTR
new_fixed_block_x_stret(f, 'x') => userdata: PTR
new_fixed_block_x_stret(f, 16) => userdata: PTR
new_block_to_wrap_funcptr() => userdata: PTR
new_block_to_wrap_funcptr('x') => userdata: PTR
new_block_to_wrap_funcptr({}) => userdata: PTR
type(new_fixed_block_8(f)), type(new_fixed_block_x(f, 2)), type(new_fixed_block_x_stret(f, 32, 1)) => "userdata" , "userdata" , "userdata"
(function() local b = new_fixed_block_8(f) return type(b), getmetatable(b), select('#', release_fixed_block(b)) end)() => "userdata" , nil , 0
(function() local b = new_fixed_block_x(f, 2) return select('#', Block_release(b)) end)() => 0
select('#', Block_release()), select('#', release_fixed_block()) => 0 , 0
Block_release('x') => (none)
Block_release({}) => (none)
release_fixed_block('x') => (none)
release_fixed_block({}) => (none)
make_ptr_callable(), make_ptr_readable() => userdata: PTR , userdata: PTR
make_ptr_callable('x') => userdata: PTR
make_ptr_readable('x') => userdata: PTR
make_ptr_callable({}) => userdata: PTR
make_ptr_readable({}) => userdata: PTR
make_ptr_readable(p) == p, make_ptr_callable(p) == p => true , true
autoreleasepool() => ERR "[string \"return autoreleasepool()\"]:1: bad argument #1 to 'autoreleasepool' (function expected, got no value)"
autoreleasepool(5) => ERR "[string \"return autoreleasepool(5)\"]:1: bad argument #1 to 'autoreleasepool' (function expected, got number)"
autoreleasepool(function(...) return ..., 'k' end, 7) => 7 , "k"
autoreleasepool(function(...) return select('#', ...) end, nil, nil) => 2
autoreleasepool(function() error('p', 0) end) => ERR "p"
autoreleasewrap() => ERR "[string \"return autoreleasewrap()\"]:1: bad argument #1 to 'autoreleasewrap' (function expected, got no value)"
autoreleasewrap(5) => ERR "[string \"return autoreleasewrap(5)\"]:1: bad argument #1 to 'autoreleasewrap' (function expected, got number)"
type(autoreleasewrap(f)), autoreleasewrap(function(a, b) return a + b, a end)(1, 2) => "function" , 3 , 1
ffi.load() => ERR "[string \"return ffi.load()\"]:1: bad argument #1 to 'load' (string expected, got no value)"
ffi.load({}) => ERR "[string \"return ffi.load({})\"]:1: bad argument #1 to 'load' (string expected, got table)"
ffi.load('cb_no_such_lib_xx') => ?
type(ffi.load('/usr/lib/libSystem.B.dylib')), pcall(type, ffi.load('/usr/lib/libSystem.B.dylib', true)) => ?
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
