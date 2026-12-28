-- package.searchpath, thread, proc_queue, path.touch, posix and unix calls that act on the process, lpeg, ncnn helpers, yolo_backend_common, matrix_dict: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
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
px = require 'posix'
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
package.searchpath('nomod', '/a/?.lua;/b/?/init.lua') => nil , "\n\9no file '/a/nomod.lua'\n\9no file '/b/nomod/init.lua'"
package.searchpath('a.b', D .. '/?.lua') => nil , "\n\9no file '<D>/a/b.lua'"
(function() local f = io.open(D .. '/pm.lua', 'w') f:write('return 1') f:close() return (package.searchpath('pm', D .. '/?.lua'):gsub('^.*/', '')) end)() => ?
package.searchpath('a.b', D .. '/?.lua', '.', '-') => nil , "\n\9no file '<D>/a-b.lua'"
(package.searchpath()) => ERR "[string \"return (package.searchpath())\"]:1: bad argument #1 to 'searchpath' (string expected, got no value)"
package.loadlib(D .. '/none.so', 'x') == nil, select('#', package.loadlib(D .. '/none.so', 'x')), select(3, package.loadlib(D .. '/none.so', 'x')) => true , 3 , "open"
(package.loadlib()) => ERR "[string \"return (package.loadlib())\"]:1: bad argument #1 to 'loadlib' (string expected, got no value)"
(function() local n = 0 for _ = 1, 3 do thread.yield() n = n + 1 end return n end)() => 3
select('#', thread.yield()) => 0
select('#', thread.set_strict_sleep(false)) => 0
thread.set_strict_sleep() => ERR "bad argument #1 to 'thread.set_strict_sleep' (boolean expected, got no value)"
screen.is_color(0, 0, 0x123456, 100) == screen.is_color(0, 0, 0x123456, 100) => ?
type(screen.get_color_rgb(1, 1)), select('#', screen.get_color_rgb(1, 1)) => ?
screen.is_color(1, 1, 0, 0), screen.is_color(1, 1, 0xffffff, 0) => ?
screen.is_color(1, 1) => ?
screen.get_color_rgb('x') => ?
(function() proc_queue_clear('cb_mx') proc_queue_push_back('cb_mx', 'a') proc_queue_push_back('cb_mx', 'b') proc_queue_push_back('cb_mx', 'a') return proc_queue_count_value('cb_mx', 'a'), proc_queue_count_value('cb_mx', 'z'), proc_queue_pop_value('cb_mx', 'a'), proc_queue_pop_back('cb_mx'), proc_queue_pop_back('cb_mx'), proc_queue_pop_back('cb_mx') end)() => 2 , 0 , 2 , "b" , "" , ""
(proc_queue_count_value('cb_mx')) => ERR "[string \"return (proc_queue_count_value('cb_mx'))\"]:1: bad argument #2 to 'proc_queue_count_value' (string expected, got no value)"
(proc_queue_pop_value('cb_mx')) => ERR "[string \"return (proc_queue_pop_value('cb_mx'))\"]:1: bad argument #2 to 'proc_queue_pop_value' (string expected, got no value)"
(proc_queue_pop_back()) => ERR "[string \"return (proc_queue_pop_back())\"]:1: bad argument #1 to 'proc_queue_pop_back' (string expected, got no value)"
(proc_queue_count_value()) => ERR "[string \"return (proc_queue_count_value())\"]:1: bad argument #1 to 'proc_queue_count_value' (string expected, got no value)"
proc_queue_pop_value('cb_mx', 5) => 0
require('path').touch(D .. '/tch'), file.exists(D .. '/tch') => nil , false , "cannot obtain information from file '<D>/tch': No such file or directory"
require('path').touch(D .. '/no/tch') => nil , "No such file or directory" , 2
require('path').touch() => ?
require('posix').if_nametoindex() => ERR "[string \"return require('posix').if_nametoindex()\"]:1: bad argument #1 to 'if_nametoindex' (string expected, got no value)"
type(require('posix').hostid()) => "nil"
require('posix').tcgetpgrp(99) => nil , "Bad file descriptor" , 9
require('posix').tcgetpgrp() => ERR "[string \"return require('posix').tcgetpgrp()\"]:1: bad argument #1 to 'tcgetpgrp' (integer expected, got no value)"
require('posix').tcsetpgrp(99, 1) => nil , "Bad file descriptor" , 9
require('posix').tcsetpgrp() => ERR "[string \"return require('posix').tcsetpgrp()\"]:1: bad argument #1 to 'tcsetpgrp' (integer expected, got no value)"
require('posix').setpid('q', 1) => ERR "[string \"return require('posix').setpid('q', 1)\"]:1: bad argument #1 to 'setpid' (invalid id option 'q')"
require('posix').setpid() => ERR "[string \"return require('posix').setpid()\"]:1: bad argument #1 to 'setpid' (string expected, got no value)"
require('lpeg').ptree(require('lpeg').P('a')) => ERR "[string \"return require('lpeg').ptree(require('lpeg')....\"]:1: function only implemented in debug mode"
require('lpeg').pcode(require('lpeg').P('a')) => ERR "[string \"return require('lpeg').pcode(require('lpeg')....\"]:1: function only implemented in debug mode"
require('lpeglabel').ptree(require('lpeglabel').P('a')) => ERR "[string \"return require('lpeglabel').ptree(require('lp...\"]:1: function only implemented in debug mode"
require('lpeglabel').pcode(require('lpeglabel').P('a')) => ERR "[string \"return require('lpeglabel').pcode(require('lp...\"]:1: function only implemented in debug mode"
(function() local d = matrix_dict.new and matrix_dict.new() or nil return type(d) end)() => "userdata"
require('unix').rmdir(D .. '/none') => false , "No such file or directory" , 2
require('unix').rmdir(D .. '/a.txt') => false , "No such file or directory" , 2
(function() local u = require('unix') u.mkdir(D .. '/rd', 448) return u.rmdir(D .. '/rd'), file.exists(D .. '/rd') end)() => false , false , "cannot obtain information from file '<D>/rd': No such file or directory"
require('unix').rmdir() => ERR "[string \"return require('unix').rmdir()\"]:1: bad argument #1 to 'rmdir' (string expected, got no value)"
require('unix').tcgetpgrp(0) == nil, select('#', require('unix').tcgetpgrp(99)), select(3, require('unix').tcgetpgrp(99)) => true , 3 , 9
require('unix').tcgetsid(99) => nil , "Bad file descriptor" , 9
require('unix').tcsetpgrp(99, 1) => nil , "Bad file descriptor" , 9
require('unix').ioctl(99, 1) => ERR "[string \"return require('unix').ioctl(99, 1)\"]:1: 1: unsupported ioctl operation"
require('unix').ioctl() => ERR "[string \"return require('unix').ioctl()\"]:1: bad argument #1 to 'ioctl' (no file descriptor specified)"
require('unix').getrlimit(require('unix').RLIMIT_CORE) => 0 , f:-2.0
(function() local u = require('unix') return u.setrlimit(u.RLIMIT_CORE, 0) end)() => 0 , f:-2.0
require('unix').setrlimit() => ERR "[string \"return require('unix').setrlimit()\"]:1: bad argument #1 to 'setrlimit' (string expected, got no value)"
(function() local u = require('unix') return u.setpgid(99999999, 1) end)() => false , "No such process" , 3
(function() local u = require('unix') return u.setuid(u.getuid()) end)() => true
(function() local u = require('unix') return u.setgid(u.getgid()) end)() => true
require('unix').execve(D .. '/none', { 'a' }, {}) => false , "No such file or directory" , 2
require('unix').execl(D .. '/none', 'a') => false , "No such file or directory" , 2
require('unix').execvp(D .. '/none', { 'a' }) => false , "No such file or directory" , 2
require('yolo_backend_common').load_nonempty_lines_from_file(D .. '/a.txt') => ?
require('yolo_backend_common').load_nonempty_lines_from_file(D .. '/none') => ?
require('yolo_backend_common').load_nonempty_lines_from_file() => ?
type(require('yolo_backend_common').resolve_image_object(image.new(4, 4))) => "userdata"
require('yolo_backend_common').resolve_image_object(5) => ?
require('yolo_backend_common').resolve_image_object() => ?
require('yolo_backend_common').resolve_label_path(D .. '/a.txt') == D .. '/a.txt' => ?
require('yolo_backend_common').resolve_label_path() => ?
require('ncnn').mask_iou({ { 1, 0 }, { 0, 1 } }, { { 1, 0 }, { 0, 0 } }) => ERR "[string \"return require('ncnn').mask_iou({ { 1, 0 }, {...\"]:1: bad argument #-1 to 'mask_iou' (number expected, got nil)"
require('ncnn').mask_iou() => ERR "[string \"return require('ncnn').mask_iou()\"]:1: bad argument #1 to 'mask_iou' (table expected, got no value)"
require('ncnn').mask_iou({}, {}) => ERR "[string \"return require('ncnn').mask_iou({}, {})\"]:1: bad argument #-1 to 'mask_iou' (number expected, got nil)"
require('ncnn').rotated_nms({}, 0.5) => ERR "[string \"return require('ncnn').rotated_nms({}, 0.5)\"]:1: bad argument #1 to 'rotated_nms' (ncnn.mat expected, got table)"
require('ncnn').rotated_nms() => ERR "[string \"return require('ncnn').rotated_nms()\"]:1: bad argument #1 to 'rotated_nms' (ncnn.mat expected, got no value)"
require('ncnn').rotated_nms({ { 10, 10, 4, 4, 0, 0.9 }, { 10, 10, 4, 4, 0, 0.8 } }, 0.5) => ERR "[string \"return require('ncnn').rotated_nms({ { 10, 10...\"]:1: bad argument #1 to 'rotated_nms' (ncnn.mat expected, got table)"
require('ncnn').reshape_keypoints({ 1, 2, 3, 4, 5, 6 }, 3) => ERR "[string \"return require('ncnn').reshape_keypoints({ 1,...\"]:1: bad argument #1 to 'reshape_keypoints' (ncnn.mat expected, got table)"
require('ncnn').reshape_keypoints() => ERR "[string \"return require('ncnn').reshape_keypoints()\"]:1: bad argument #1 to 'reshape_keypoints' (ncnn.mat expected, got no value)"
require('ncnn').proto_masks() => ERR "[string \"return require('ncnn').proto_masks()\"]:1: bad argument #1 to 'proto_masks' (ncnn.mat expected, got no value)"
require('slaxml')._call.pi, require('slaxml')._call.text => function: PTR , function: PTR
file_manager_move and select('#', file_manager_move(D .. '/a.txt', D .. '/fm.txt')), file.exists(D .. '/fm.txt') => 2 , false , "cannot obtain information from file '<D>/fm.txt': No such file or directory"
file_manager_move and file_manager_move(D .. '/none', D .. '/x') => false
file_manager_move() => ERR "[string \"return file_manager_move()\"]:1: bad argument #1 to 'file_manager_move' (string expected, got no value)"
(package.searchpath()) => ERR "[string \"return (package.searchpath())\"]:1: bad argument #1 to 'searchpath' (string expected, got no value)"
(package.searchpath('a', {})) => ERR "[string \"return (package.searchpath('a', {}))\"]:1: bad argument #2 to 'searchpath' (string expected, got table)"
(package.loadlib()) => ERR "[string \"return (package.loadlib())\"]:1: bad argument #1 to 'loadlib' (string expected, got no value)"
(package.loadlib('/x')) => ERR "[string \"return (package.loadlib('/x'))\"]:1: bad argument #2 to 'loadlib' (string expected, got no value)"
(package.loadlib({}, 'a')) => ERR "[string \"return (package.loadlib({}, 'a'))\"]:1: bad argument #1 to 'loadlib' (string expected, got table)"
(package.loadlib(5, 6)) => nil
package.loadlib('/none/x.so', 'f') => ?
package.loadlib('/none/x.so', '*') => ?
(function() local d = matrix_dict.new() return type(d.add_with_dict), d:add_with_dict(matrix_dict.new()) end)() => "function" , 0
(matrix_dict.load_file()) => ERR "[string \"return (matrix_dict.load_file())\"]:1: bad argument #1 to 'load_file' (string expected, got no value)"
(matrix_dict.load_file('/none/x.txt')) => nil
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
