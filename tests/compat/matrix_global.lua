-- Global functions no other test called: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
function T(...) local o = {} for i = 1, select('#', ...) do local v = select(i, ...) o[i] = math.type(v) or type(v) end return table.concat(o, ' ') end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
T(screen.current_init_orien()), screen.current_init_orien() == (screen.init(0) and 0 or 0) => "integer" , true
(function() screen.init(1) local a = screen.current_init_orien() screen.init(0) return a, screen.current_init_orien() end)() => 1 , 0
T(screen.width()), T(screen.height()), (function() local w, h = screen.size() return screen.width() == w, screen.height() == h end)() => "integer" , "integer" , true , true
(function() local w, h = screen.size() screen.init(1) local a, b = screen.width() == w, screen.height() == h screen.init(0) return a, b end)() => true , true
T(screen.orientation()), T(screen.orientation(0)) => "integer" , "integer"
T(screen.get_color_rgb(5, 5)) => ?
screen.get_color_rgb() => ?
screen.get_color_rgb('x', 5) => ?
T(screen.get_color_rgb(-5, -5)) => ?
T(screen.is_keeped()), screen.is_keeped() => "boolean" , false
(function() screen.keep() local a = screen.is_keeped() screen.unkeep() return a, screen.is_keeped() end)() => ?
T(screen.is_window_surface_fallback()) => "boolean"
screen.rotate() => ERR "[string \"return screen.rotate()\"]:1: bad argument #1 to 'rotate' (number expected, got no value)"
T(device.is_assistive_touch_on()), T(device.is_data_on()), T(device.is_reduce_motion_on()) => "boolean" , "boolean" , "boolean"
T(sys.assistive_touch()), T(sys.reduce_motion()), T(sys.reduce_motion_slide()), T(sys.autolock_time()) => ?
sys.assistive_touch() == device.is_assistive_touch_on() => true
T(sys.cfversion()), T(sys.language()), T(sys.time_of_day()) => "float" , "string" , "table"
sys.getegid(), sys.getgid(), T(sys.getppid()) => ?
sys.mode_to_permstr(420), sys.mode_to_permstr(493), sys.mode_to_permstr(0), sys.mode_to_permstr(511), sys.mode_to_permstr(16877), sys.mode_to_permstr(33188), sys.mode_to_permstr(2541), sys.mode_to_permstr(1023) => "rw-r--r--" , "rwxr-xr-x" , "---------" , "rwxrwxrwx" , "rwxr-xr-x" , "rw-r--r--" , "rwsr-xr-x" , "rwxrwxrwt"
sys.mode_to_permstr() => ERR "[string \"return sys.mode_to_permstr()\"]:1: bad argument #1 to 'mode_to_permstr' (number expected, got no value)"
sys.mode_to_permstr('x') => ERR "[string \"return sys.mode_to_permstr('x')\"]:1: bad argument #1 to 'mode_to_permstr' (number expected, got string)"
sys.mode_to_permstr('420') => "rw-r--r--"
T(utils.net_ip and utils.net_ip) => "function"
T(utils.is_launch_via_app()) -- SAFE_CALL => "boolean"
utils.is_launch_via_app('x') -- SAFE_CALL => false
xpp.bundle_path() => ""
xpp.bundle_path(5) => ""
T(xpp.xui and xpp.xui.dismiss), T(xpp.dismiss_ui), T(xpp.ui_dismiss) => "function" , "function" , "function"
T(app.mem_find), T(app.mem_write) => "function" , "function"
app.mem_find() => ERR "[string \"return app.mem_find()\"]:1: app.mem_find đã bị xóa vì lý do chính sách"
app.mem_write() => ERR "[string \"return app.mem_write()\"]:1: app.mem_write đã bị xóa vì lý do chính sách"
app.mem_find('x') => ERR "[string \"return app.mem_find('x')\"]:1: app.mem_find đã bị xóa vì lý do chính sách"
app.mem_write('x') => ERR "[string \"return app.mem_write('x')\"]:1: app.mem_write đã bị xóa vì lý do chính sách"
T(getRndNum()), getRndNum() ~= getRndNum() => "integer" , true
T(mTime()), mTime() > 1000000000000 => "integer" , true
T(getDeviceOrient()) => "table"
T(appDataPath) => "function"
appDataPath() => ERR "bad argument #1(bundle_id) to 'app.data_path' (string expected, got no value)"
appDataPath('no.such.app') => nil
T(logDebug), T(sysLog) => "function" , "function"
ftpGet() => ERR "bad argument #1 to '?' (string expected, got no value)"
ftpPut() => ERR "bad argument #1 to '?' (string expected, got no value)"
ftpFileSize() => ERR "bad argument #1 to '?' (string expected, got no value)"
ftpGet('ftp://127.0.0.1:1/x', '/none/none') => ?
ftpPut('ftp://127.0.0.1:1/x', '/none/none') => ?
ftpFileSize('ftp://127.0.0.1:1/x') => ?
dmOcrText() => ERR "bad argument #1 to '?' (number expected, got no value)"
dmOcrText(1, 0, 0, 10, 10) => ERR "bad argument #6 to '?' (string expected, got no value)"
localOcrText() => ERR "bad argument #1 to '?' (string expected, got no value)"
addDmOcrDict() => ERR "bad argument #1 to '?' (string expected, got no value)"
addDmOcrDictEx() => ERR "bad argument #1 to '?' (table expected, got no value)"
addTSOcrDict() => ERR "bad argument #1 to '?' (string expected, got no value)"
addDmOcrDict('/none') => ?
addTSOcrDict('/none') => ?
http.options_stream() => ERR "bad argument #1(session) to 'http.options_stream' (http_session_object expected, got nil)"
http.put_stream() => ERR "bad argument #1(session) to 'http.put_stream' (http_session_object expected, got nil)"
http.delete_stream('x') => ERR "bad argument #1(options) to 'http.delete_stream' (table expected, got string)"
T(sys.killall_except_self), T(sys.hide_keyboard) -- SAFE_CALL => "function" , "function"
xxtouch_start_watcher == nil or T(xxtouch_start_watcher) => "function"
tostring(color.new and color.new(0xff0000) or 0) => "color (0xff0000)(0xff, 0x00, 0x00)"
debug.setlocal(1, 99, 5) => nil
debug.setlocal() => ERR "[string \"return debug.setlocal()\"]:1: bad argument #1 to 'setlocal' (number expected, got no value)"
(function() local x = 1 local n = debug.setlocal(1, 1, 7) return n, x end)() => "x" , 7
(function() local a, b = 1, 2 local f, g = function() return a end, function() return b end debug.upvaluejoin(f, 1, g, 1) return f() end)() => 2
debug.upvaluejoin() => ERR "[string \"return debug.upvaluejoin()\"]:1: bad argument #2 to 'upvaluejoin' (number expected, got no value)"
debug.upvaluejoin(print, 1, print, 1) => ?
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
