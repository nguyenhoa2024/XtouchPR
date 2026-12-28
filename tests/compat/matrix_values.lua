-- Files, words, numbers, marks, json limits, re, relabel, argchecker, processes of the text kind: what 1.3.8-20261225 answered on 28 Dec 2026.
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
lfs.mkdir(D) put(D .. '/a.txt', 'hello\nworld\n') lfs.mkdir(D .. '/sub') AC = require 'argchecker' RE = require 're' RL = require 'relabel' TD = require 'table_deep' RSA = require 'minirsa' sz = require 'sz'
JJ = { json, require 'cjson', require 'cjson.safe', sz.json, sz.cjson, sz.cjson_safe }
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
file.crc32(D .. '/a.txt'), file.sha256(D .. '/a.txt') => 3301268991 , "4a1e67f2fe1d1cc7b31d0ca2ec441da4778203a036a77da10344c85e24ff0f92"
file.crc32(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory"
file.sha256(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory"
file.crc32() => ERR "bad argument #1(file_name) to 'file.crc32' (string expected, got no value)"
file.is_dir(D), file.is_dir(D .. '/a.txt'), file.is_dir(D .. '/none') => true , false , false
file.is_file(D), file.is_file(D .. '/a.txt'), file.is_file(D .. '/none') => false , true , false
file.is_symlink(D .. '/a.txt'), file.is_readable(D .. '/a.txt'), file.is_writable(D .. '/a.txt'), file.is_executable(D .. '/a.txt'), file.is_executable(D) => false , true , true , false , true
file.is_readable(D .. '/none'), file.is_writable(D .. '/none'), file.is_symlink(D .. '/none') => false , false , false
file.is_dir() => ERR "bad argument #1(path) to 'file.is_dir' (string expected, got no value)"
file.is_file(5) => ERR "bad argument #1(path) to 'file.is_file' (string expected, got number)"
string.crc32('abc'), string.crc32('') => 891568578 , 0
string.crc32() => ERR "[string \"return string.crc32()\"]:1: bad argument #1 to 'crc32' (string expected, got no value)"
string.pad_start('7', 3, '0'), string.pad_end('7', 3, '0'), string.pad_start('7', 3), string.pad_end('7', 3), string.pad_start('789', 2, '0'), string.pad_start('7', 6, 'ab'), string.pad_end('7', 6, 'ab') => "007" , "700" , "  7" , "7  " , "789" , "ababa7" , "7ababa"
string.pad_start('7') => ERR "bad argument #2(length) to 'string.pad_start' (integer expected, got no value)"
string.pad_start() => ERR "bad argument #1(src) to 'string.pad_start' (string expected, got no value)"
string.pad_end('7', 'x') => ERR "bad argument #2(length) to 'string.pad_end' (integer expected, got string)"
string.pad_start('7', 4, '') => "7"
string.fromgbk('\xc4\xe3\xba\xc3'), string.fromgbk('abc') => ?
string.fromgbk() => ?
string.unlzma(string.lzma('hello hello hello')) => "hello hello hello"
string.unlzma('zz') => nil , ""
string.lzma() => ERR "[string \"return string.lzma()\"]:1: bad argument #1 to 'lzma' (string expected, got no value)"
math.frexp(8), math.frexp(0), math.frexp(-3.5) => f:0.5 , f:0.0 , f:-0.875 , 2
math.ldexp(0.5, 4), math.ldexp(1, -1), math.ldexp(1.5, 2) => f:8.0 , f:0.5 , f:6.0
math.frexp() => ERR "[string \"return math.frexp()\"]:1: bad argument #1 to 'frexp' (number expected, got no value)"
math.ldexp(1) => ERR "[string \"return math.ldexp(1)\"]:1: bad argument #2 to 'ldexp' (number expected, got no value)"
math.frexp('x') => ERR "[string \"return math.frexp('x')\"]:1: bad argument #1 to 'frexp' (number expected, got string)"
os.setlocale(), os.setlocale('C'), os.setlocale('zz_ZZ') => "C" , "C" , nil
os.setlocale('C', 'zz') => ERR "[string \"return os.setlocale('C', 'zz')\"]:1: bad argument #2 to 'setlocale' (invalid option 'zz')"
debug.getlocal(1, 1) => nil
(function(a, b) local c = 5 return debug.getlocal(1, 1), debug.getlocal(1, 3), debug.getlocal(1, 99) end)(1, 2) => "a" , "c" , nil
debug.getlocal(function(p, q) end, 1), debug.getlocal(function(p, q) end, 3) => "p" , nil
debug.getlocal(99, 1) => ERR "[string \"return debug.getlocal(99, 1)\"]:1: bad argument #1 to 'getlocal' (level out of range)"
(function() local u = 7 local f = function() return u end local n, v = debug.getupvalue(f, 1) local s = debug.setupvalue(f, 1, 9) return n, v, s, f(), debug.getupvalue(f, 2) end)() => "u" , 7 , "u" , 9
debug.setupvalue(print, 1) => ERR "[string \"return debug.setupvalue(print, 1)\"]:1: bad argument #3 to 'setupvalue' (value expected)"
(function() local n = 0 debug.sethook(function() n = n + 1 end, '', 1) local x = 1 x = x + 1 debug.sethook() return n > 0, debug.gethook() end)() => true , nil , "" , 0
(function() local f = function() end debug.sethook(f, 'c', 5) local a, b, c = debug.gethook() debug.sethook() return a == f, b, c end)() => true , "c" , 5
pos.angle_between(pos(0, 0), pos(10, 10)), pos.angleBetween(pos(0, 0), pos(0, 5)) => f:-44.999999999854 , f:-89.999999999708
pos.angle_between() => ERR "[string \"return pos.angle_between()\"]:1: bad argument #1 to 'angle_between' (pos expected)"
pos.angle_between(pos(0, 0)) => ERR "[string \"return pos.angle_between(pos(0, 0))\"]:1: bad argument #2 to 'angle_between' (pos expected)"
pos.distance_between(pos(0, 0), pos(3, 4)), pos.distanceBetween(pos(1, 1), pos(1, 1)) => f:5.0 , f:0.0
pos.distance_between(5) => ERR "[string \"return pos.distance_between(5)\"]:1: bad argument #1 to 'distance_between' (pos expected)"
tostring(pos.polar_projection(pos(0, 0), 10, 90)), tostring(pos.polarProjection(pos(5, 5), 10, 0)) => "pos (88, 15, 0x000000)" , "pos (5, 5, 0x000000)"
tostring(pos.polar_projection(pos(0, 0), 10, 45)) => "pos (44, 7, 0x000000)"
pos.polar_projection(pos(0, 0)) => ERR "[string \"return pos.polar_projection(pos(0, 0))\"]:1: bad argument #2 to 'polar_projection' (number expected, got no value)"
pos.unpack(pos(3, 4)), 9 => 3 , 9
pos.unpack(pos(3, 4, 0x112233)) => 3 , 4 , 1122867
pos.is(pos(3, 4)), pos.is({ 3, 4 }), pos.is(5), pos.is() => true , false , false , false
tostring(pos(1, 2) + pos(3, 4)), tostring(pos(1, 2) + 5) => ?
tostring(pos(1, 2) .. 'x') => ERR "[string \"return tostring(pos(1, 2) .. 'x')\"]:1: bad argument #2 to '__concat' (pos expected)"
#pos(3, 4) => {1=3, 2=4, 3=0, c=0, x=3, y=4}
tostring(pos(10, 7) % 4) => "pos (14, 7, 0x000000)"
tostring(pos(2, 3) ^ 2) => ERR "[string \"return tostring(pos(2, 3) ^ 2)\"]:1: bad argument #2 to '__pow' (pos expected)"
pos(1, 2) + 'x' => ERR "[string \"return pos(1, 2) + 'x'\"]:1: bad argument #2 to '__add' (number expected, got string)"
pos(1, 2) == pos(1, 2), pos(1, 2) == pos(1, 3) => false , false
pos.cmp_color(pos(3, 4), 0xffffff, 100) == pos.cmpColor(pos(3, 4), 0xffffff, 100) => ?
pos.cmp_color(pos(3, 4)) => ?
pos.compare_color(pos(3, 4)) => ?
pos.cmpMultiPosColor(pos(3, 4)) => ?
AC.check_value(1, 'x', 'string'), AC.check_value(1, 5, 'number') => ERR "bad argument #1 to '?' (x expected, got string)"
AC.check_value(1, 5, 'string') => ERR "bad argument #2(expected_type) to 'check_value' (string expected, got number)"
AC.check_value(1, nil, 'string') => ERR "bad argument #2(expected_type) to 'check_value' (string expected, got nil)"
AC.check_value() => ERR "bad argument #1(arg_count) to 'check_value' (number expected, got nil)"
AC.check_value_ex and AC.check_value_ex(1, 5, 'string') => ERR "[string \"return AC.check_value_ex and AC.check_value_e...\"]:1: bad argument #1(field) to field 'check_value_ex' (string expected, got number)"
AC.opt_value(1, nil, 'string', 'd'), AC.opt_value(1, 'x', 'string', 'd') => ERR "[string \"return AC.opt_value(1, nil, 'string', 'd'), A...\"]:1: bad argument #2(expected_type) to field 'opt_value' (string expected, got nil)"
AC.opt_value(1, 5, 'string', 'd') => ERR "bad argument #2(expected_type) to 'opt_value' (string expected, got number)"
AC.opt_value() => ERR "bad argument #1(arg_count) to 'opt_value' (number expected, got nil)"
AC.opt_value_ex and AC.opt_value_ex(1, nil, 'string', 'd') => ERR "[string \"return AC.opt_value_ex and AC.opt_value_ex(1,...\"]:1: bad argument #1(field) to field 'opt_value_ex' (string expected, got number)"
AC.bad_arg() => ?
AC.bad_arg(1, 'string', 5) => ?
RE.match('hello 12', '{[a-z]+} %s* {[0-9]+}') => "hello" , "12"
RE.find('hello 12', '[0-9]+'), RE.find('hello', '[0-9]+') => 7 , nil
RE.gsub('a1b2', '[0-9]', 'x') => "axbx"
RE.compile('{[a-z]+}'):match('abc1') => "abc"
RE.compile('[a-') => ERR "pattern error near '[a-'"
RE.match('x') => ERR "x.lua:1: bad argument #1 to 'match' (string expected, got nil)"
RE.updatelocale() => (none)
RE.find('hello 12', '[0-9]+', 8) => 8 , 8
RL.match('hello 12', '{[a-z]+} %s* {[0-9]+}') => "hello" , "12"
RL.find('hello 12', '[0-9]+') => 7 , 8
RL.gsub('a1b2', '[0-9]', 'x') => "axbx"
RL.compile('{[a-z]+} ^err'):match('abc1') => "abc"
RL.compile('[a-') => ERR "[string \"\"]:18: syntax error(s) in pattern\nL1:C4: missing closing ']' or empty char class\n[a- \n   ^"
RL.calcline('a\nbc\nd', 4), RL.calcline('a', 1), RL.calcline('a\nb', 2) => 2 , 1 , 2 , 1
RL.calcline('a') => 1 , 2
RL.updatelocale() => (none)
TD.dump_t({ a = 1, 2 }) => ?
TD.dump_t({ a = { b = 'x' } }) => ?
TD.dump_t(5) => ?
TD.dump_t() => ?
table.deep_print(5) => ERR "bad argument #1 to 'table.deep_print' (table expected, got integer)"
table.deep_print() => ERR "bad argument #1 to 'table.deep_print' (table expected, got no value)"
type(TD.deep_print), type(table.deep_print) => "function" , "function"
(function() local o = {} for k, v in pairs(RSA) do o[#o + 1] = k .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end)() => "private_decrypt:function private_encrypt:function private_sign:function public_decrypt:function public_encrypt:function public_verify:function"
RSA.public_encrypt() => ?
RSA.public_encrypt('x', 'y') => nil , "error:0909006C:PEM routines:get_name:no start line"
RSA.private_decrypt() => ?
RSA.private_sign() => ?
RSA.public_verify() => ?
RSA.private_encrypt() => ?
RSA.public_decrypt() => ?
lfs.chdir(D .. '/none') => nil , "Unable to change working directory to '<D>/none'\nNo such file or directory\n"
lfs.chdir() => ?
require('path.fs').chdir(D .. '/none') => nil , "Unable to change working directory to '<D>/none'\nNo such file or directory\n"
sys.getpid() == require('posix.unistd').getpid(), sys.getppid() == require('posix.unistd').getppid(), sys.getegid() == require('posix.unistd').getegid() => true , true , true
sys.remove_all_xattrs(D .. '/a.txt') => true
sys.remove_all_xattrs(D .. '/none') => false , "No such file or directory"
(sys.remove_all_xattrs()) => ERR "[string \"return (sys.remove_all_xattrs())\"]:1: bad argument #1 to 'remove_all_xattrs' (string expected, got no value)"
sys.sleep(0), sys.msleep(0) => nil
sys.sleep() => ERR "bad argument #1(second) to 'sys.sleep' (number expected, got no value)"
sys.sleep('x') => ERR "bad argument #1(second) to 'sys.sleep' (number expected, got string)"
image.load_matrix and image.load_matrix() => ERR "[string \"return image.load_matrix and image.load_matri...\"]:1: bad argument #1 to 'load_matrix' (string expected, got no value)"
require('coxpcall').xpcall(function(a) return a, 2 end, tostring, 5) => true , 5 , 2
require('coxpcall').xpcall(function() error('x', 0) end, function(e) return 'H' .. e end) => false , "Hx"
require('coxpcall').xpcall() => ERR "[string \"return require('coxpcall').xpcall()\"]:1: bad argument #2 to 'xpcall' (function expected, got no value)"
require('ddddocr').version and type(require('ddddocr').version()) => "string"
table.deep_print({}) == nil => false
simple_http.get() => ERR "bad argument #1(url) to 'simple_http.get' (string expected, got no value)"
simple_http.post() => ERR "bad argument #1(url) to 'simple_http.post' (string expected, got no value)"
http.sse() => ERR "bad argument #1(session) to 'http.sse' (http_session_object expected, got nil)"
screen.surfbytes and type(screen.surfbytes()) => ?
screen.is_kept and screen.is_kept() => ?
app.type and app.type() => ?
app.type(5) => ?
app.type('no.such.app.x') => ?
app.team_id('no.such.app.x') => nil , "Failed to get App's team ID"
app.entitlements('no.such.app.x') => nil , "Failed to get App's entitlements"
app.info_for_pid(-5) => {}
app.bids_for_pid(-5) => {}
app.state_for_pid(-5) => 0
app.info_for_pid() => ?
app.bids_for_pid('x') => ?
app.state_for_pid() => ?
app.idfv() => ?
app.idfv('no.such.app.x') => nil , "Failed to get App's IDFV"
app.team_id() => ?
app.entitlements() => ?
require('lyaml.functional').iscallable(tostring), require('lyaml.functional').iscallable(5), require('lyaml.functional').iscallable(setmetatable({}, { __call = tostring })) => function: PTR , nil , function: PTR
(function() local m = JJ[1].new() return m.encode_max_depth(), m.encode_max_depth(3), m.encode_max_depth(), m.encode({ { { { 1 } } } }) end)() => 1000 , 3 , 3 , nil , "Cannot serialise, excessive nesting (4)"
JJ[1].new().encode_max_depth(0) => ERR "[string \"return JJ[1].new().encode_max_depth(0)\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
JJ[1].new().encode_max_depth('x') => ERR "[string \"return JJ[1].new().encode_max_depth('x')\"]:1: bad argument #1 to 'encode_max_depth' (number expected, got string)"
(function() local m = JJ[1].new() return m.decode_max_depth(), m.decode_max_depth(2), m.decode('[[[1]]]') end)() => 1000 , 2 , nil , "Found too many nested data structures (3) at character 3"
JJ[1].new().decode_max_depth(0) => ERR "[string \"return JJ[1].new().decode_max_depth(0)\"]:1: bad argument #1 to 'decode_max_depth' (expected integer between 1 and 2147483647)"
(function() local m = JJ[1].new() return m.encode_number_precision(), m.encode_number_precision(3), m.encode(1.23456) end)() => 14 , 3 , "1.23"
JJ[1].new().encode_number_precision(0) => ERR "[string \"return JJ[1].new().encode_number_precision(0)...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
JJ[1].new().encode_number_precision(17) => ERR "[string \"return JJ[1].new().encode_number_precision(17...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
(function() local m = JJ[1].new() local a, b, c = m.encode_sparse_array() m.encode_sparse_array(true, 2, 3) local s = m.encode({ [1] = 1, [10] = 2 }) return a, b, c, s end)() => false , 2 , 10 , "{\"10\":2,\"1\":1}"
JJ[1].new().encode({ [1] = 1, [100] = 2 }) => nil , "Cannot serialise table: excessively sparse array"
JJ[1].new().encode_sparse_array('x') => ERR "[string \"return JJ[1].new().encode_sparse_array('x')\"]:1: bad argument #1 to 'encode_sparse_array' (invalid option 'x')"
JJ[1].new().encode_sparse_array(true, -1) => ERR "[string \"return JJ[1].new().encode_sparse_array(true, ...\"]:1: bad argument #1 to 'encode_sparse_array' (expected integer between 0 and 2147483647)"
(function() local m = JJ[1].new() local a = m.encode_invalid_numbers() local b = m.encode_invalid_numbers(true) local s = m.encode({ 1 / 0, -1 / 0, 0 / 0 }) local c = m.encode_invalid_numbers('null') return a, b, s, c, m.encode({ 1 / 0 }) end)() => false , true , "[Infinity,-Infinity,NaN]" , "null" , "[null]"
JJ[1].new().encode({ 1 / 0 }) => nil , "Cannot serialise number: must not be NaN or Infinity"
JJ[1].new().encode_invalid_numbers('x') => ERR "[string \"return JJ[1].new().encode_invalid_numbers('x'...\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[1].new() local a = m.decode_invalid_numbers() local b = m.decode_invalid_numbers(false) return a, b, m.decode('[0x10]') end)() => true , false , nil , "Expected value but found invalid number at character 2"
JJ[1].new().decode('[0x10, 1e400]') => {1=f:16.0, 2=f:inf}MT
JJ[1].new().decode_invalid_numbers('x') => ERR "[string \"return JJ[1].new().decode_invalid_numbers('x'...\"]:1: bad argument #1 to 'decode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[2].new() return m.encode_max_depth(), m.encode_max_depth(3), m.encode_max_depth(), m.encode({ { { { 1 } } } }) end)() => ERR "[string \"return (function() local m = JJ[2].new() retu...\"]:1: Cannot serialise, excessive nesting (4)"
JJ[2].new().encode_max_depth(0) => ERR "[string \"return JJ[2].new().encode_max_depth(0)\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
JJ[2].new().encode_max_depth('x') => ERR "[string \"return JJ[2].new().encode_max_depth('x')\"]:1: bad argument #1 to 'encode_max_depth' (number expected, got string)"
(function() local m = JJ[2].new() return m.decode_max_depth(), m.decode_max_depth(2), m.decode('[[[1]]]') end)() => ERR "[string \"return (function() local m = JJ[2].new() retu...\"]:1: Found too many nested data structures (3) at character 3"
JJ[2].new().decode_max_depth(0) => ERR "[string \"return JJ[2].new().decode_max_depth(0)\"]:1: bad argument #1 to 'decode_max_depth' (expected integer between 1 and 2147483647)"
(function() local m = JJ[2].new() return m.encode_number_precision(), m.encode_number_precision(3), m.encode(1.23456) end)() => 14 , 3 , "1.23"
JJ[2].new().encode_number_precision(0) => ERR "[string \"return JJ[2].new().encode_number_precision(0)...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
JJ[2].new().encode_number_precision(17) => ERR "[string \"return JJ[2].new().encode_number_precision(17...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
(function() local m = JJ[2].new() local a, b, c = m.encode_sparse_array() m.encode_sparse_array(true, 2, 3) local s = m.encode({ [1] = 1, [10] = 2 }) return a, b, c, s end)() => false , 2 , 10 , "{\"10\":2,\"1\":1}"
JJ[2].new().encode({ [1] = 1, [100] = 2 }) => ERR "[string \"return JJ[2].new().encode({ [1] = 1, [100] = ...\"]:1: Cannot serialise table: excessively sparse array"
JJ[2].new().encode_sparse_array('x') => ERR "[string \"return JJ[2].new().encode_sparse_array('x')\"]:1: bad argument #1 to 'encode_sparse_array' (invalid option 'x')"
JJ[2].new().encode_sparse_array(true, -1) => ERR "[string \"return JJ[2].new().encode_sparse_array(true, ...\"]:1: bad argument #1 to 'encode_sparse_array' (expected integer between 0 and 2147483647)"
(function() local m = JJ[2].new() local a = m.encode_invalid_numbers() local b = m.encode_invalid_numbers(true) local s = m.encode({ 1 / 0, -1 / 0, 0 / 0 }) local c = m.encode_invalid_numbers('null') return a, b, s, c, m.encode({ 1 / 0 }) end)() => false , true , "[Infinity,-Infinity,NaN]" , "null" , "[null]"
JJ[2].new().encode({ 1 / 0 }) => ERR "[string \"return JJ[2].new().encode({ 1 / 0 })\"]:1: Cannot serialise number: must not be NaN or Infinity"
JJ[2].new().encode_invalid_numbers('x') => ERR "[string \"return JJ[2].new().encode_invalid_numbers('x'...\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[2].new() local a = m.decode_invalid_numbers() local b = m.decode_invalid_numbers(false) return a, b, m.decode('[0x10]') end)() => ERR "[string \"return (function() local m = JJ[2].new() loca...\"]:1: Expected value but found invalid number at character 2"
JJ[2].new().decode('[0x10, 1e400]') => {1=f:16.0, 2=f:inf}MT
JJ[2].new().decode_invalid_numbers('x') => ERR "[string \"return JJ[2].new().decode_invalid_numbers('x'...\"]:1: bad argument #1 to 'decode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[3].new() return m.encode_max_depth(), m.encode_max_depth(3), m.encode_max_depth(), m.encode({ { { { 1 } } } }) end)() => 1000 , 3 , 3 , nil , "Cannot serialise, excessive nesting (4)"
JJ[3].new().encode_max_depth(0) => ERR "[string \"return JJ[3].new().encode_max_depth(0)\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
JJ[3].new().encode_max_depth('x') => ERR "[string \"return JJ[3].new().encode_max_depth('x')\"]:1: bad argument #1 to 'encode_max_depth' (number expected, got string)"
(function() local m = JJ[3].new() return m.decode_max_depth(), m.decode_max_depth(2), m.decode('[[[1]]]') end)() => 1000 , 2 , nil , "Found too many nested data structures (3) at character 3"
JJ[3].new().decode_max_depth(0) => ERR "[string \"return JJ[3].new().decode_max_depth(0)\"]:1: bad argument #1 to 'decode_max_depth' (expected integer between 1 and 2147483647)"
(function() local m = JJ[3].new() return m.encode_number_precision(), m.encode_number_precision(3), m.encode(1.23456) end)() => 14 , 3 , "1.23"
JJ[3].new().encode_number_precision(0) => ERR "[string \"return JJ[3].new().encode_number_precision(0)...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
JJ[3].new().encode_number_precision(17) => ERR "[string \"return JJ[3].new().encode_number_precision(17...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
(function() local m = JJ[3].new() local a, b, c = m.encode_sparse_array() m.encode_sparse_array(true, 2, 3) local s = m.encode({ [1] = 1, [10] = 2 }) return a, b, c, s end)() => false , 2 , 10 , "{\"10\":2,\"1\":1}"
JJ[3].new().encode({ [1] = 1, [100] = 2 }) => nil , "Cannot serialise table: excessively sparse array"
JJ[3].new().encode_sparse_array('x') => ERR "[string \"return JJ[3].new().encode_sparse_array('x')\"]:1: bad argument #1 to 'encode_sparse_array' (invalid option 'x')"
JJ[3].new().encode_sparse_array(true, -1) => ERR "[string \"return JJ[3].new().encode_sparse_array(true, ...\"]:1: bad argument #1 to 'encode_sparse_array' (expected integer between 0 and 2147483647)"
(function() local m = JJ[3].new() local a = m.encode_invalid_numbers() local b = m.encode_invalid_numbers(true) local s = m.encode({ 1 / 0, -1 / 0, 0 / 0 }) local c = m.encode_invalid_numbers('null') return a, b, s, c, m.encode({ 1 / 0 }) end)() => false , true , "[Infinity,-Infinity,NaN]" , "null" , "[null]"
JJ[3].new().encode({ 1 / 0 }) => nil , "Cannot serialise number: must not be NaN or Infinity"
JJ[3].new().encode_invalid_numbers('x') => ERR "[string \"return JJ[3].new().encode_invalid_numbers('x'...\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[3].new() local a = m.decode_invalid_numbers() local b = m.decode_invalid_numbers(false) return a, b, m.decode('[0x10]') end)() => true , false , nil , "Expected value but found invalid number at character 2"
JJ[3].new().decode('[0x10, 1e400]') => {1=f:16.0, 2=f:inf}MT
JJ[3].new().decode_invalid_numbers('x') => ERR "[string \"return JJ[3].new().decode_invalid_numbers('x'...\"]:1: bad argument #1 to 'decode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[4].new() return m.encode_max_depth(), m.encode_max_depth(3), m.encode_max_depth(), m.encode({ { { { 1 } } } }) end)() => 1000 , 3 , 3 , nil , "Cannot serialise, excessive nesting (4)"
JJ[4].new().encode_max_depth(0) => ERR "[string \"return JJ[4].new().encode_max_depth(0)\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
JJ[4].new().encode_max_depth('x') => ERR "[string \"return JJ[4].new().encode_max_depth('x')\"]:1: bad argument #1 to 'encode_max_depth' (number expected, got string)"
(function() local m = JJ[4].new() return m.decode_max_depth(), m.decode_max_depth(2), m.decode('[[[1]]]') end)() => 1000 , 2 , nil , "Found too many nested data structures (3) at character 3"
JJ[4].new().decode_max_depth(0) => ERR "[string \"return JJ[4].new().decode_max_depth(0)\"]:1: bad argument #1 to 'decode_max_depth' (expected integer between 1 and 2147483647)"
(function() local m = JJ[4].new() return m.encode_number_precision(), m.encode_number_precision(3), m.encode(1.23456) end)() => 14 , 3 , "1.23"
JJ[4].new().encode_number_precision(0) => ERR "[string \"return JJ[4].new().encode_number_precision(0)...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
JJ[4].new().encode_number_precision(17) => ERR "[string \"return JJ[4].new().encode_number_precision(17...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
(function() local m = JJ[4].new() local a, b, c = m.encode_sparse_array() m.encode_sparse_array(true, 2, 3) local s = m.encode({ [1] = 1, [10] = 2 }) return a, b, c, s end)() => false , 2 , 10 , "{\"10\":2,\"1\":1}"
JJ[4].new().encode({ [1] = 1, [100] = 2 }) => nil , "Cannot serialise table: excessively sparse array"
JJ[4].new().encode_sparse_array('x') => ERR "[string \"return JJ[4].new().encode_sparse_array('x')\"]:1: bad argument #1 to 'encode_sparse_array' (invalid option 'x')"
JJ[4].new().encode_sparse_array(true, -1) => ERR "[string \"return JJ[4].new().encode_sparse_array(true, ...\"]:1: bad argument #1 to 'encode_sparse_array' (expected integer between 0 and 2147483647)"
(function() local m = JJ[4].new() local a = m.encode_invalid_numbers() local b = m.encode_invalid_numbers(true) local s = m.encode({ 1 / 0, -1 / 0, 0 / 0 }) local c = m.encode_invalid_numbers('null') return a, b, s, c, m.encode({ 1 / 0 }) end)() => false , true , "[Infinity,-Infinity,NaN]" , "null" , "[null]"
JJ[4].new().encode({ 1 / 0 }) => nil , "Cannot serialise number: must not be NaN or Infinity"
JJ[4].new().encode_invalid_numbers('x') => ERR "[string \"return JJ[4].new().encode_invalid_numbers('x'...\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[4].new() local a = m.decode_invalid_numbers() local b = m.decode_invalid_numbers(false) return a, b, m.decode('[0x10]') end)() => true , false , nil , "Expected value but found invalid number at character 2"
JJ[4].new().decode('[0x10, 1e400]') => {1=f:16.0, 2=f:inf}MT
JJ[4].new().decode_invalid_numbers('x') => ERR "[string \"return JJ[4].new().decode_invalid_numbers('x'...\"]:1: bad argument #1 to 'decode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[5].new() return m.encode_max_depth(), m.encode_max_depth(3), m.encode_max_depth(), m.encode({ { { { 1 } } } }) end)() => ERR "[string \"return (function() local m = JJ[5].new() retu...\"]:1: Cannot serialise, excessive nesting (4)"
JJ[5].new().encode_max_depth(0) => ERR "[string \"return JJ[5].new().encode_max_depth(0)\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
JJ[5].new().encode_max_depth('x') => ERR "[string \"return JJ[5].new().encode_max_depth('x')\"]:1: bad argument #1 to 'encode_max_depth' (number expected, got string)"
(function() local m = JJ[5].new() return m.decode_max_depth(), m.decode_max_depth(2), m.decode('[[[1]]]') end)() => ERR "[string \"return (function() local m = JJ[5].new() retu...\"]:1: Found too many nested data structures (3) at character 3"
JJ[5].new().decode_max_depth(0) => ERR "[string \"return JJ[5].new().decode_max_depth(0)\"]:1: bad argument #1 to 'decode_max_depth' (expected integer between 1 and 2147483647)"
(function() local m = JJ[5].new() return m.encode_number_precision(), m.encode_number_precision(3), m.encode(1.23456) end)() => 14 , 3 , "1.23"
JJ[5].new().encode_number_precision(0) => ERR "[string \"return JJ[5].new().encode_number_precision(0)...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
JJ[5].new().encode_number_precision(17) => ERR "[string \"return JJ[5].new().encode_number_precision(17...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
(function() local m = JJ[5].new() local a, b, c = m.encode_sparse_array() m.encode_sparse_array(true, 2, 3) local s = m.encode({ [1] = 1, [10] = 2 }) return a, b, c, s end)() => false , 2 , 10 , "{\"10\":2,\"1\":1}"
JJ[5].new().encode({ [1] = 1, [100] = 2 }) => ERR "[string \"return JJ[5].new().encode({ [1] = 1, [100] = ...\"]:1: Cannot serialise table: excessively sparse array"
JJ[5].new().encode_sparse_array('x') => ERR "[string \"return JJ[5].new().encode_sparse_array('x')\"]:1: bad argument #1 to 'encode_sparse_array' (invalid option 'x')"
JJ[5].new().encode_sparse_array(true, -1) => ERR "[string \"return JJ[5].new().encode_sparse_array(true, ...\"]:1: bad argument #1 to 'encode_sparse_array' (expected integer between 0 and 2147483647)"
(function() local m = JJ[5].new() local a = m.encode_invalid_numbers() local b = m.encode_invalid_numbers(true) local s = m.encode({ 1 / 0, -1 / 0, 0 / 0 }) local c = m.encode_invalid_numbers('null') return a, b, s, c, m.encode({ 1 / 0 }) end)() => false , true , "[Infinity,-Infinity,NaN]" , "null" , "[null]"
JJ[5].new().encode({ 1 / 0 }) => ERR "[string \"return JJ[5].new().encode({ 1 / 0 })\"]:1: Cannot serialise number: must not be NaN or Infinity"
JJ[5].new().encode_invalid_numbers('x') => ERR "[string \"return JJ[5].new().encode_invalid_numbers('x'...\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[5].new() local a = m.decode_invalid_numbers() local b = m.decode_invalid_numbers(false) return a, b, m.decode('[0x10]') end)() => ERR "[string \"return (function() local m = JJ[5].new() loca...\"]:1: Expected value but found invalid number at character 2"
JJ[5].new().decode('[0x10, 1e400]') => {1=f:16.0, 2=f:inf}MT
JJ[5].new().decode_invalid_numbers('x') => ERR "[string \"return JJ[5].new().decode_invalid_numbers('x'...\"]:1: bad argument #1 to 'decode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[6].new() return m.encode_max_depth(), m.encode_max_depth(3), m.encode_max_depth(), m.encode({ { { { 1 } } } }) end)() => 1000 , 3 , 3 , nil , "Cannot serialise, excessive nesting (4)"
JJ[6].new().encode_max_depth(0) => ERR "[string \"return JJ[6].new().encode_max_depth(0)\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
JJ[6].new().encode_max_depth('x') => ERR "[string \"return JJ[6].new().encode_max_depth('x')\"]:1: bad argument #1 to 'encode_max_depth' (number expected, got string)"
(function() local m = JJ[6].new() return m.decode_max_depth(), m.decode_max_depth(2), m.decode('[[[1]]]') end)() => 1000 , 2 , nil , "Found too many nested data structures (3) at character 3"
JJ[6].new().decode_max_depth(0) => ERR "[string \"return JJ[6].new().decode_max_depth(0)\"]:1: bad argument #1 to 'decode_max_depth' (expected integer between 1 and 2147483647)"
(function() local m = JJ[6].new() return m.encode_number_precision(), m.encode_number_precision(3), m.encode(1.23456) end)() => 14 , 3 , "1.23"
JJ[6].new().encode_number_precision(0) => ERR "[string \"return JJ[6].new().encode_number_precision(0)...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
JJ[6].new().encode_number_precision(17) => ERR "[string \"return JJ[6].new().encode_number_precision(17...\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
(function() local m = JJ[6].new() local a, b, c = m.encode_sparse_array() m.encode_sparse_array(true, 2, 3) local s = m.encode({ [1] = 1, [10] = 2 }) return a, b, c, s end)() => false , 2 , 10 , "{\"10\":2,\"1\":1}"
JJ[6].new().encode({ [1] = 1, [100] = 2 }) => nil , "Cannot serialise table: excessively sparse array"
JJ[6].new().encode_sparse_array('x') => ERR "[string \"return JJ[6].new().encode_sparse_array('x')\"]:1: bad argument #1 to 'encode_sparse_array' (invalid option 'x')"
JJ[6].new().encode_sparse_array(true, -1) => ERR "[string \"return JJ[6].new().encode_sparse_array(true, ...\"]:1: bad argument #1 to 'encode_sparse_array' (expected integer between 0 and 2147483647)"
(function() local m = JJ[6].new() local a = m.encode_invalid_numbers() local b = m.encode_invalid_numbers(true) local s = m.encode({ 1 / 0, -1 / 0, 0 / 0 }) local c = m.encode_invalid_numbers('null') return a, b, s, c, m.encode({ 1 / 0 }) end)() => false , true , "[Infinity,-Infinity,NaN]" , "null" , "[null]"
JJ[6].new().encode({ 1 / 0 }) => nil , "Cannot serialise number: must not be NaN or Infinity"
JJ[6].new().encode_invalid_numbers('x') => ERR "[string \"return JJ[6].new().encode_invalid_numbers('x'...\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
(function() local m = JJ[6].new() local a = m.decode_invalid_numbers() local b = m.decode_invalid_numbers(false) return a, b, m.decode('[0x10]') end)() => true , false , nil , "Expected value but found invalid number at character 2"
JJ[6].new().decode('[0x10, 1e400]') => {1=f:16.0, 2=f:inf}MT
JJ[6].new().decode_invalid_numbers('x') => ERR "[string \"return JJ[6].new().decode_invalid_numbers('x'...\"]:1: bad argument #1 to 'decode_invalid_numbers' (invalid option 'x')"
file.remove(D .. '/a.txt'), lfs.rmdir(D .. '/sub'), lfs.rmdir(D) -- SAFE_PATH => true , true , true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
