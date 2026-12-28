-- Marks, picture searches and small modules no other test called: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
cv = require 'image.cv' ux = require 'unix'
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
tostring(color(0x102030)), color(0x102030):__tostring() => ERR "[string \"return tostring(color(0x102030)), color(0x102...\"]:1: bad argument #2 to '__index' (r/g/b/c/x expected)"
tostring(pos(1, 2)), pos(1, 2):__tostring() => ERR "[string \"return tostring(pos(1, 2)), pos(1, 2):__tostr...\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
tostring(cv.from_image(image.new(4, 3))) => "cv.mat(4x3x4 uint8)"
tostring(io.stdout):gsub('0x%x+', 'P') => "file (P)" , 1
tostring(ux.regcomp('a')):gsub('0x%x+', 'P') => "a" , 0
(function() local d = ux.opendir('/') local a = d:read('name') d:rewind() local b = d:read('name') d:close() return a == b end)() => true
type(cv.find_polygon), type(cv.find_shapes), type(cv.detect_templates), type(cv.fit_ellipse_ams) => "function" , "function" , "function" , "function"
cv.find_polygon() => ERR "[string \"return cv.find_polygon()\"]:1: bad argument #1 to 'find_polygon' (image_object expected, got no value)"
cv.find_shapes() => ERR "[string \"return cv.find_shapes()\"]:1: bad argument #1 to 'find_shapes' (image_object expected, got no value)"
cv.detect_templates() => ERR "[string \"return cv.detect_templates()\"]:1: bad argument #1 to 'detect_templates' (image_object expected, got no value)"
cv.fit_ellipse_ams() => ERR "[string \"return cv.fit_ellipse_ams()\"]:1: bad argument #1 to 'fit_ellipse_ams' (table expected, got no value)"
cv.fit_ellipse_direct() => ERR "[string \"return cv.fit_ellipse_direct()\"]:1: bad argument #1 to 'fit_ellipse_direct' (table expected, got no value)"
cv.imgproc.fit_ellipse_ams() => ERR "[string \"return cv.imgproc.fit_ellipse_ams()\"]:1: bad argument #1 to 'fit_ellipse_ams' (table expected, got no value)"
cv.fit_ellipse_ams({ { 0, 0 }, { 10, 0 }, { 12, 5 }, { 10, 10 }, { 0, 10 }, { -2, 5 } }) => ?
cv.fit_ellipse_direct({ { 0, 0 }, { 10, 0 }, { 12, 5 }, { 10, 10 }, { 0, 10 }, { -2, 5 } }) => ?
cv.fit_ellipse_ams({ { 0, 0 }, { 10, 0 } }) => ERR "[string \"return cv.fit_ellipse_ams({ { 0, 0 }, { 10, 0...\"]:1: bad argument #1 to 'fit_ellipse_ams' (fit_ellipse_ams requires at least 5 points)"
cv.fit_ellipse_direct('x') => ERR "[string \"return cv.fit_ellipse_direct('x')\"]:1: bad argument #1 to 'fit_ellipse_direct' (table expected, got string)"
(function() local i = image.new(60, 60) for y = 10, 40 do for x = 10, 40 do i:set_color(x, y, 0xFFFFFF) end end return cv.find_polygon(i, 4) end)() => ERR "[string \"return (function() local i = image.new(60, 60...\"]:1: bad argument #2 to 'find_polygon' (table expected, got number)"
(function() local i = image.new(60, 60) for y = 10, 40 do for x = 10, 40 do i:set_color(x, y, 0xFFFFFF) end end return cv.find_shapes(i) end)() => ERR "[string \"return (function() local i = image.new(60, 60...\"]:1: bad argument #2 to 'find_shapes' (image_object expected, got no value)"
(function() local i = image.new(60, 60) for y = 10, 40 do for x = 10, 40 do i:set_color(x, y, 0xFFFFFF) end end return cv.find_shapes(i, 'rect') end)() => ERR "[string \"return (function() local i = image.new(60, 60...\"]:1: bad argument #2 to 'find_shapes' (image_object expected, got string)"
(function() local i = image.new(60, 60) for y = 10, 20 do for x = 10, 30 do i:set_color(x, y, 0xFFFFFF) end end return cv.detect_templates(i, { i:crop(8, 8, 34, 24) }) end)() => {}
type(file.path.find), file.path.find('/') => "function" , {1="/"}
file.path.find() => ERR "bad argument #1pattern to 'file.find' (string.table expected, got no value)"
file.path.find('/no/such/x') => {}
type(profile.clear) => "function"
require('path').remove_impl and type(require('path').remove_impl) => "function"
require('path.module').remove_impl() => ?
type(require('cURL.impl.cURL')) => "function"
require('captcha_recognizer').version => function: PTR
(function() local o = {} for k, v in pairs(require('captcha_recognizer')) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end)() => "AUTHOR:string Slider:function VERSION:string new:function providers:function version:function"
type(require('captcha_recognizer').Slider), type(require('captcha_recognizer').providers), type(require('captcha_recognizer').version) => "function" , "function" , "function"
require('captcha_recognizer').Slider() => ?
require('captcha_recognizer').providers() => ?
require('captcha_recognizer').version() => "0.1.3"
thread.center_loop_set() => ERR "bad argument #1 to 'thread.center_loop_set' (table expected, got no value)"
thread.center_loop_set('x') => ERR "bad argument #1 to 'thread.center_loop_set' (table expected, got string)"
type(xxtouch_start_watcher) => "function"
matrix_dict.new and tostring(matrix_dict.new()):gsub('0x%x+', 'P') => "userdata: P"
(function() local o = {} for k in pairs(getmetatable(matrix_dict.new()).__index) do o[#o + 1] = k end table.sort(o) return table.concat(o, ' ') end)() => ?
matrix_dict.new():add_with_file() => ERR "[string \"return matrix_dict.new():add_with_file()\"]:1: bad argument #1 to 'add_with_file' (string expected, got no value)"
matrix_dict.new():add_with_file('/no/such/x') => 0
dpopen and type(dpopen.async_run_write) -- SAFE_CALL => "function"
require('onnxruntime').matmul() => ERR "[string \"return require('onnxruntime').matmul()\"]:1: bad argument #1 to 'matmul' (onnxruntime.tensor expected, got no value)"
require('yolo_backend_common').resolve_image_input() => ?
require('posix._base').argscheck and type(require('posix._base').argscheck('f(int)', function(a) return a end)) => "function"
require('posix.sys.time').gettimeofday().tv_sec > 1e9, require('posix.sys.times').times().elapsed ~= nil, type(require('posix.sys.utsname').uname().sysname) => true , true , "string"
require('posix.poll').poll({ [0] = { events = { IN = false } } }, 0) => 0
require('posix.poll').poll() => ERR "[string \"return require('posix.poll').poll()\"]:1: bad argument #1 to 'poll' (table expected, got no value)"
require('posix.fcntl').open('/no/such/x', 0) => nil , "/no/such/x: No such file or directory" , 2
require('posix.fcntl').open() => ERR "[string \"return require('posix.fcntl').open()\"]:1: bad argument #1 to 'open' (string expected, got no value)"
require('posix.fcntl').fcntl(-1, require('posix.fcntl').F_GETFL) => nil , "fcntl: Bad file descriptor" , 9
(require('posix.fcntl').fcntl()) => ERR "[string \"return (require('posix.fcntl').fcntl())\"]:1: bad argument #1 to 'fcntl' (integer expected, got no value)"
type(require('posix.sys.resource').getrlimit(require('posix.sys.resource').RLIMIT_CORE)), require('posix.sys.resource').getrlimit() => ERR "[string \"return type(require('posix.sys.resource').get...\"]:1: bad argument #1 to 'getrlimit' (integer expected, got no value)"
require('posix.sys.resource').getrlimit(99) => nil , "getrlimit: Invalid argument" , 22
(function() local r = require('posix.sys.resource') return r.setrlimit(r.RLIMIT_CORE, r.getrlimit(r.RLIMIT_CORE)) end)() => 0
require('posix.sys.resource').setrlimit() => ?
type(require('posix._strict')), require('sz').ftp and type(require('sz').ftp.try_connect) => "function" , "function"
require('mqtt.protocol4')._parse_packet_connect_continue and type(require('mqtt.protocol4')._parse_packet_connect_continue) => "function"
(function() local i = image.new(60, 60) for y = 10, 20 do for x = 10, 30 do i:set_color(x, y, 0xFFFFFF) end end return cv.find_shapes(i, i:copy_rect(8, 8, 34, 24)) end)() => ERR "[string \"return (function() local i = image.new(60, 60...\"]:1: attempt to call a nil value (method 'copy_rect')"
cv.find_polygon(image.new(20, 20), { { 1, 1 }, { 5, 1 }, { 5, 5 } }) => ?
cv.find_polygon(image.new(20, 20), {}) => ERR "[string \"return cv.find_polygon(image.new(20, 20), {})...\"]:1: bad argument #2 to 'find_polygon' (field `min_side_length` must be a number)"
cv.detect_templates(image.new(5, 5), {}) => {}
cv.detect_templates(image.new(5, 5), 'x') => ERR "[string \"return cv.detect_templates(image.new(5, 5), '...\"]:1: bad argument #2 to 'detect_templates' (table expected, got string)"
cv.detect_templates(image.new(5, 5)) => ERR "[string \"return cv.detect_templates(image.new(5, 5))\"]:1: bad argument #2 to 'detect_templates' (table expected, got no value)"
tostring(color(0x102030)), tostring(pos(1, 2)) => "color (0x102030)(0x10, 0x20, 0x30)" , "pos (1, 2, 0x000000)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

do -- an address of unix.getsockname: fields by family, tostring gives the bytes of the structure
  local u = require('unix') local fd = assert(u.socket(u.AF_INET, u.SOCK_DGRAM, 0)) local a = u.getsockname(fd)
  assert(type(a) == 'userdata' and a.family == u.AF_INET and a.addr == '0.0.0.0' and a.port == 0 and #tostring(a) == 16 and a.path == nil)
  assert(not pcall(debug.getmetatable(a).__tostring, 5) and not pcall(debug.getmetatable(a).__tostring)) u.close(fd)
end
