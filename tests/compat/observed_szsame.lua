-- sz.system and sz.pos: what 1.3.8-20261225 answered on 28 Dec 2026. All its functions but btmac, localwifiaddr and osversion are the ones of sys, and sz.pos is pos, so what is known of those holds here.
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then
    if v:find('[^\t\n\r -~]') then local h = 5381 for i = 1, #v do h = (h * 33 + v:byte(i)) & 0xffffffff end return ('%d bytes %08x'):format(#v, h) end
    if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)):gsub('\\\n', '\\n') .. '' end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '... ' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
Y = require('sz').system
local function plain(s) return (s:gsub('%[string "[^\n]-"%]:%d+: ', ''):gsub('%[string \\"[^\n]-\\"%]:%d+: ', '')) end      -- the place of an error is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$')  local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [==[
math.type(select(2, pcall(Y.getpid))) => "integer"
math.type(select(2, pcall(Y.getpid, 'x'))) => "integer"
math.type(select(2, pcall(Y.getpid, nil))) => "integer"
math.type(select(2, pcall(Y.getppid))) => "integer"
math.type(select(2, pcall(Y.getppid, 'x'))) => "integer"
math.type(select(2, pcall(Y.getppid, nil))) => "integer"
math.type(select(2, pcall(Y.getgid))) => "integer"
math.type(select(2, pcall(Y.getgid, 'x'))) => "integer"
math.type(select(2, pcall(Y.getgid, nil))) => "integer"
math.type(select(2, pcall(Y.getegid))) => "integer"
math.type(select(2, pcall(Y.getegid, 'x'))) => "integer"
math.type(select(2, pcall(Y.getegid, nil))) => "integer"
pcall(Y.setegid) => false , "bad argument #1 to 'sys.setegid' (number expected, got no value)"
pcall(Y.setegid, 'x') => false , "bad argument #1 to 'sys.setegid' (number expected, got string)"
pcall(Y.setegid, {}) => false , "bad argument #1 to 'sys.setegid' (number expected, got table)"
pcall(Y.setegid, nil) => false , "bad argument #1 to 'sys.setegid' (number expected, got nil)"
pcall(Y.setegid, 1.5) => false , "bad argument #1 to 'sys.setegid' (number has no integer representation)"
pcall(Y.seteuid) => false , "bad argument #1 to 'sys.seteuid' (number expected, got no value)"
pcall(Y.seteuid, 'x') => false , "bad argument #1 to 'sys.seteuid' (number expected, got string)"
pcall(Y.seteuid, {}) => false , "bad argument #1 to 'sys.seteuid' (number expected, got table)"
pcall(Y.seteuid, nil) => false , "bad argument #1 to 'sys.seteuid' (number expected, got nil)"
pcall(Y.seteuid, 1.5) => false , "bad argument #1 to 'sys.seteuid' (number has no integer representation)"
pcall(Y.setgid) => false , "bad argument #1 to 'sys.setgid' (number expected, got no value)"
pcall(Y.setgid, 'x') => false , "bad argument #1 to 'sys.setgid' (number expected, got string)"
pcall(Y.setgid, {}) => false , "bad argument #1 to 'sys.setgid' (number expected, got table)"
pcall(Y.setgid, nil) => false , "bad argument #1 to 'sys.setgid' (number expected, got nil)"
pcall(Y.setgid, 1.5) => false , "bad argument #1 to 'sys.setgid' (number has no integer representation)"
pcall(Y.setuid) => false , "bad argument #1 to 'sys.setuid' (number expected, got no value)"
pcall(Y.setuid, 'x') => false , "bad argument #1 to 'sys.setuid' (number expected, got string)"
pcall(Y.setuid, {}) => false , "bad argument #1 to 'sys.setuid' (number expected, got table)"
pcall(Y.setuid, nil) => false , "bad argument #1 to 'sys.setuid' (number expected, got nil)"
pcall(Y.setuid, 1.5) => false , "bad argument #1 to 'sys.setuid' (number has no integer representation)"
pcall(Y.sleep) => false , "bad argument #1(second) to 'sys.sleep' (number expected, got no value)"
pcall(Y.sleep, 'x') => false , "bad argument #1(second) to 'sys.sleep' (number expected, got string)"
pcall(Y.sleep, {}) => false , "bad argument #1(second) to 'sys.sleep' (number expected, got table)"
pcall(Y.sleep, nil) => false , "bad argument #1(second) to 'sys.sleep' (number expected, got nil)"
pcall(Y.sleep, 0) => true
pcall(Y.sleep, 0.01) => true
pcall(Y.sleep, '0') => true
pcall(Y.sleep, -1) => true
pcall(Y.sleep, 0, 1) => true
pcall(Y.remove_all_xattrs) => false , "bad argument #1 to 'sys.remove_all_xattrs' (string expected, got no value)"
pcall(Y.remove_all_xattrs, {}) => false , "bad argument #1 to 'sys.remove_all_xattrs' (string expected, got table)"
pcall(Y.remove_all_xattrs, nil) => false , "bad argument #1 to 'sys.remove_all_xattrs' (string expected, got nil)"
pcall(Y.remove_all_xattrs, '/none/x') => true , false , "No such file or directory"
pcall(Y.remove_all_xattrs, '') => true , false , "No such file or directory"
pcall(Y.dlopen, {}) => false , "bad argument #1 to 'sys.dlopen' (string expected, got table)"
pcall(Y.kill, {}) => false , "bad argument #1 to 'sys.kill' (number expected, got table)"
rawequal(require('sz').pos, pos) => true
rawequal(Y.available_memory, sys.available_memory) => true
rawequal(Y.clear_dir, sys.clear_dir) => true
rawequal(Y.dlopen, sys.dlopen) => true
rawequal(Y.free_disk_space, sys.free_disk_space) => true
rawequal(Y.getegid, sys.getegid) => true
rawequal(Y.getgid, sys.getgid) => true
rawequal(Y.getpid, sys.getpid) => true
rawequal(Y.getppid, sys.getppid) => true
rawequal(Y.hide_keyboard, sys.hide_keyboard) => true
rawequal(Y.kill, sys.kill) => true
rawequal(Y.killall, sys.killall) => true
rawequal(Y.location_services, sys.location_services) => true
rawequal(Y.memory_info, sys.memory_info) => true
rawequal(Y.mgcopyanswer, sys.mgcopyanswer) => true
rawequal(Y.MGCopyAnswer, sys.MGCopyAnswer) => true
rawequal(Y.net_time, sys.net_time) => true
rawequal(Y.nohup, sys.nohup) => true
rawequal(Y.personalized_advertising, sys.personalized_advertising) => true
rawequal(Y.port, sys.port) => true
rawequal(Y.reduce_motion, sys.reduce_motion) => true
rawequal(Y.reduce_motion_slide, sys.reduce_motion_slide) => true
rawequal(Y.remove_all_xattrs, sys.remove_all_xattrs) => true
rawequal(Y.respring, sys.respring) => true
rawequal(Y.rm_rf, sys.rm_rf) => true
rawequal(Y.rnd, sys.rnd) => true
rawequal(Y.set_autolock_time, sys.set_autolock_time) => true
rawequal(Y.set_language, sys.set_language) => true
rawequal(Y.set_location_services, sys.set_location_services) => true
rawequal(Y.set_personalized_advertising, sys.set_personalized_advertising) => true
rawequal(Y.set_user_tracking, sys.set_user_tracking) => true
rawequal(Y.setegid, sys.setegid) => true
rawequal(Y.seteuid, sys.seteuid) => true
rawequal(Y.setgid, sys.setgid) => true
rawequal(Y.setuid, sys.setuid) => true
rawequal(Y.signal, sys.signal) => true
rawequal(Y.sleep, sys.sleep) => true
rawequal(Y.task, sys.task) => true
rawequal(Y.toast, sys.toast) => true
rawequal(Y.user_tracking, sys.user_tracking) => true
]==]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
