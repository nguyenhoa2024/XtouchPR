-- Objective-C runtime, notification and message centre functions (nothing is sent): what 1.3.8-20261225 answered on 28 Dec 2026. Run on the iPhone; the PC has no Objective-C.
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
check [=[
objc_retain() => ERR "[string \"return objc_retain()\"]:1: bad argument #1 to 'objc_retain' (userdata expected, got no value)"
objc_retain({}) => ERR "[string \"return objc_retain({})\"]:1: bad argument #1 to 'objc_retain' (userdata expected, got table)"
objc_autorelease() => ERR "[string \"return objc_autorelease()\"]:1: bad argument #1 to 'objc_autorelease' (userdata expected, got no value)"
objc_autorelease({}) => ERR "[string \"return objc_autorelease({})\"]:1: bad argument #1 to 'objc_autorelease' (userdata expected, got table)"
objc_release() => ERR "[string \"return objc_release()\"]:1: bad argument #1 to 'objc_release' (userdata expected, got no value)"
objc_release({}) => ERR "[string \"return objc_release({})\"]:1: bad argument #1 to 'objc_release' (userdata expected, got table)"
objc_description() => ERR "[string \"return objc_description()\"]:1: bad argument #1 to 'objc_description' (userdata expected, got no value)"
objc_description({}) => ERR "[string \"return objc_description({})\"]:1: bad argument #1 to 'objc_description' (userdata expected, got table)"
objc_description(nil) => ERR "[string \"return objc_description(nil)\"]:1: bad argument #1 to 'objc_description' (userdata expected, got nil)"
objc_getAssociatedObject() => ERR "[string \"return objc_getAssociatedObject()\"]:1: bad argument #1 to 'objc_getAssociatedObject' (userdata expected, got no value)"
objc_getAssociatedObject({}) => ERR "[string \"return objc_getAssociatedObject({})\"]:1: bad argument #1 to 'objc_getAssociatedObject' (userdata expected, got table)"
objc_setAssociatedObject() => ERR "[string \"return objc_setAssociatedObject()\"]:1: bad argument #1 to 'objc_setAssociatedObject' (userdata expected, got no value)"
objc_setAssociatedObject({}) => ERR "[string \"return objc_setAssociatedObject({})\"]:1: bad argument #1 to 'objc_setAssociatedObject' (userdata expected, got table)"
objc_removeAssociatedObjects() => ERR "[string \"return objc_removeAssociatedObjects()\"]:1: bad argument #1 to 'objc_removeAssociatedObjects' (userdata expected, got no value)"
objc_removeAssociatedObjects({}) => ERR "[string \"return objc_removeAssociatedObjects({})\"]:1: bad argument #1 to 'objc_removeAssociatedObjects' (userdata expected, got table)"
objc_autoreleasePoolPop() => ERR "[string \"return objc_autoreleasePoolPop()\"]:1: bad argument #1 to 'objc_autoreleasePoolPop' (userdata expected, got no value)"
objc_autoreleasePoolPop({}) => ERR "[string \"return objc_autoreleasePoolPop({})\"]:1: bad argument #1 to 'objc_autoreleasePoolPop' (userdata expected, got table)"
(function() local p = objc_autoreleasePoolPush() return type(p), select('#', objc_autoreleasePoolPop(p)) end)() => "userdata" , 0
objc_choose() => ERR "[string \"return objc_choose()\"]:1: bad argument #1 to 'objc_choose' (string expected, got no value)"
objc_choose({}) => ERR "[string \"return objc_choose({})\"]:1: bad argument #1 to 'objc_choose' (string expected, got table)"
objc_choose('CbNoSuchClassXx') => nil
objc_throw() => ERR "[string \"return objc_throw()\"]:1: bad argument #1 to 'objc_throw' (number expected, got no value)"
objc_throw({}) => ERR "[string \"return objc_throw({})\"]:1: bad argument #1 to 'objc_throw' (number expected, got table)"
objc_try_catch() => ERR "[string \"return objc_try_catch()\"]:1: bad argument #1 to 'objc_try_catch' (function expected, got no value)"
objc_try_catch(f) => ERR "[string \"return objc_try_catch(f)\"]:1: bad argument #2 to 'objc_try_catch' (function expected, got no value)"
objc_try_catch(f, 5) => ERR "[string \"return objc_try_catch(f, 5)\"]:1: bad argument #2 to 'objc_try_catch' (function expected, got number)"
select('#', objc_try_catch(function() return 1 end, f)), select('#', objc_try_catch(f, f, f)) => 0 , 0
objc_try_catch(function() error('x', 0) end, function(e) return 1 end) => ERR "x"
objc_try_only() => ERR "[string \"return objc_try_only()\"]:1: bad argument #1 to 'objc_try_only' (function expected, got no value)"
objc_try_only(5) => ERR "[string \"return objc_try_only(5)\"]:1: bad argument #1 to 'objc_try_only' (function expected, got number)"
objc_try_only(f) => true
objc_try_only(function(...) return ... end, 1, 2) => true
(function() local n objc_try_only(function(...) n = select('#', ...) end, 1, 2) return n end)() => 0
objc_try_only(function() error('x', 0) end) => false , "x"
notification_center_post() => ERR "[string \"return notification_center_post()\"]:1: bad argument #1 to 'notification_center_post' (string expected, got no value)"
notification_center_post('local') => ERR "[string \"return notification_center_post('local')\"]:1: bad argument #2 to 'notification_center_post' (string expected, got no value)"
notification_center_post('nosuch', 'x') => ERR "[string \"return notification_center_post('nosuch', 'x'...\"]:1: bad argument #1 to 'notification_center_post' (center must be 'darwin', 'distributed', or 'local')"
notification_center_post({}, 'x') => ERR "[string \"return notification_center_post({}, 'x')\"]:1: bad argument #1 to 'notification_center_post' (string expected, got table)"
notification_center_post('local', {}) => ERR "[string \"return notification_center_post('local', {})\"]:1: bad argument #2 to 'notification_center_post' (string expected, got table)"
notification_center_post('local', 'x', 5) => ERR "[string \"return notification_center_post('local', 'x',...\"]:1: bad argument #3 to 'notification_center_post' (user_info must be a table or nil)"
post_distributed_notification() => ERR "[string \"return post_distributed_notification()\"]:1: bad argument #1 to 'post_distributed_notification' (string expected, got no value)"
post_distributed_notification('x') => ERR "[string \"return post_distributed_notification('x')\"]:1: bad argument #2 to 'post_distributed_notification' (user_info must be a dictionary)"
post_distributed_notification('x', 5) => ERR "[string \"return post_distributed_notification('x', 5)\"]:1: bad argument #2 to 'post_distributed_notification' (user_info must be a dictionary)"
notify_post() => ERR "[string \"return notify_post()\"]:1: bad argument #1 to 'notify_post' (string expected, got no value)"
notify_post({}) => ERR "[string \"return notify_post({})\"]:1: bad argument #1 to 'notify_post' (string expected, got table)"
cpdistributed_messaging_center_send_message_and_receive_reply() => ERR "[string \"return cpdistributed_messaging_center_send_me...\"]:1: bad argument #1 to 'cpdistributed_messaging_center_send_message_and_receive_reply' (string expected, got no value)"
cpdistributed_messaging_center_send_message_and_receive_reply({}) => ERR "[string \"return cpdistributed_messaging_center_send_me...\"]:1: bad argument #1 to 'cpdistributed_messaging_center_send_message_and_receive_reply' (string expected, got table)"
cpdistributed_messaging_center_send_message_and_receive_reply('cb.none') => ERR "[string \"return cpdistributed_messaging_center_send_me...\"]:1: bad argument #2 to 'cpdistributed_messaging_center_send_message_and_receive_reply' (string expected, got no value)"
cpdistributed_messaging_center_send_message_and_receive_reply('cb.none', {}) => ERR "[string \"return cpdistributed_messaging_center_send_me...\"]:1: bad argument #2 to 'cpdistributed_messaging_center_send_message_and_receive_reply' (string expected, got table)"
cpdistributed_messaging_center_send_message_and_receive_reply('cb.none', 'm', 5) => ERR "[string \"return cpdistributed_messaging_center_send_me...\"]:1: bad argument #3 to 'cpdistributed_messaging_center_send_message_and_receive_reply' (user_info must be a dictionary)"
cpdistributed_messaging_center_stop_server() => ERR "[string \"return cpdistributed_messaging_center_stop_se...\"]:1: bad argument #1 to 'cpdistributed_messaging_center_stop_server' (string expected, got no value)"
cpdistributed_messaging_center_stop_server({}) => ERR "[string \"return cpdistributed_messaging_center_stop_se...\"]:1: bad argument #1 to 'cpdistributed_messaging_center_stop_server' (string expected, got table)"
sb_ping() => nil
xxtouch_ping() => ?
]=]
p, q = CFRunLoopGetCurrent(), CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 1000, 0, 0, 0, function() end)
key = q
check [=[
select('#', objc_retain(p)), select('#', objc_release(p)) => 0 , 0
(function() objc_retain(p) return select('#', objc_autorelease(p)) end)() => 0
type(objc_description(p)), #objc_description(p) > 10 => "string" , true
type(objc_getAssociatedObject(p, key)), objc_getAssociatedObject(p, key) == int_to_pointer(0), select('#', objc_getAssociatedObject(p, key)) => "userdata" , true , 1
objc_setAssociatedObject(p, key) => ERR "[string \"return objc_setAssociatedObject(p, key)\"]:1: bad argument #3 to 'objc_setAssociatedObject' (userdata expected, got no value)"
objc_setAssociatedObject(p, key, 'x') => ERR "[string \"return objc_setAssociatedObject(p, key, 'x')\"]:1: bad argument #3 to 'objc_setAssociatedObject' (userdata expected, got string)"
select('#', objc_setAssociatedObject(p, key, q)), objc_getAssociatedObject(p, key) == q => 0 , true
select('#', objc_setAssociatedObject(p, key, q, 1)), objc_getAssociatedObject(p, key) == q => ERR "[string \"return select('#', objc_setAssociatedObject(p...\"]:1: bad argument #4 to 'objc_setAssociatedObject' (invalid option '1')"
objc_setAssociatedObject(p, key, q, 'x') => ERR "[string \"return objc_setAssociatedObject(p, key, q, 'x...\"]:1: bad argument #4 to 'objc_setAssociatedObject' (invalid option 'x')"
select('#', objc_removeAssociatedObjects(p)), objc_getAssociatedObject(p, key) == int_to_pointer(0) => 0 , true
objc_setAssociatedObject(p) => ERR "[string \"return objc_setAssociatedObject(p)\"]:1: bad argument #2 to 'objc_setAssociatedObject' (userdata expected, got no value)"
objc_setAssociatedObject(p, {}, q) => ERR "[string \"return objc_setAssociatedObject(p, {}, q)\"]:1: bad argument #2 to 'objc_setAssociatedObject' (userdata expected, got table)"
objc_getAssociatedObject(p) => ERR "[string \"return objc_getAssociatedObject(p)\"]:1: bad argument #2 to 'objc_getAssociatedObject' (userdata expected, got no value)"
objc_getAssociatedObject(p, {}) => ERR "[string \"return objc_getAssociatedObject(p, {})\"]:1: bad argument #2 to 'objc_getAssociatedObject' (userdata expected, got table)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
