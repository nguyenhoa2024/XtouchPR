-- Points, strings, numbers, file tests and task objects: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
function T(...) local o = {} for i = 1, select("#", ...) do o[i] = type((select(i, ...))) end return table.concat(o, " ") end
function put(p, s) local f = assert(io.open(p, "w")) f:write(s) f:close() return p end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
(file.crc32()) => ERR "[string \"return (file.crc32())\"]:1: bad argument #1(file_name) to field 'crc32' (string expected, got no value)"
file.crc32('/none/x') => nil , "cannot obtain information from file '/none/x': No such file or directory"
(file.is_dir()) => ERR "[string \"return (file.is_dir())\"]:1: bad argument #1(path) to field 'is_dir' (string expected, got no value)"
file.is_dir('/var/mobile'), file.is_file('/var/mobile'), file.is_dir('/none'), file.is_file('/none'), file.is_symlink('/var'), file.is_symlink('/var/mobile'), file.is_readable('/var/mobile'), file.is_writable('/none'), file.is_executable('/none') => ?
(file.is_executable()) => ERR "[string \"return (file.is_executable())\"]:1: bad argument #1(path) to field 'is_executable' (string expected, got no value)"
(file.is_file()) => ERR "[string \"return (file.is_file())\"]:1: bad argument #1(path) to field 'is_file' (string expected, got no value)"
(file.is_readable()) => ERR "[string \"return (file.is_readable())\"]:1: bad argument #1(path) to field 'is_readable' (string expected, got no value)"
(file.is_symlink()) => ERR "[string \"return (file.is_symlink())\"]:1: bad argument #1(path) to field 'is_symlink' (string expected, got no value)"
(file.is_writable({})) => ERR "[string \"return (file.is_writable({}))\"]:1: bad argument #1(path) to field 'is_writable' (string expected, got table)"
(file.sha256()) => ERR "[string \"return (file.sha256())\"]:1: bad argument #1(file_name) to field 'sha256' (string expected, got no value)"
file.sha256('/none/x') => nil , "cannot obtain information from file '/none/x': No such file or directory"
(function() local a, b, c = pos.unpack(pos(4, 5, 6)) return a, b, c end)() => 4 , 5 , 6
(function() local ok, a, b = require('coxpcall').xpcall(function(x) return x + 1 end, debug.traceback, 4) return ok, a, b end)() => true , 5 , nil
(function() local ok, a = require('coxpcall').xpcall(function() error('q', 0) end, function(m) return m .. '!' end) return ok, a end)() => false , "q!"
(function() local p = put('/var/mobile/Media/1ferver/log/cb_matrix_e.txt', 'abc') return file.crc32(p), file.sha256(p), file.is_file(p), file.is_executable(p), file.is_readable(p), file.is_writable(p), os.remove(p) end)() -- SAFE_PATH => 891568578 , "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" , true , false , true , true , true
(function() local r = require('minirsa') local ks = {} for k, v in pairs(r) do ks[#ks + 1] = k .. ':' .. type(v) end table.sort(ks) return table.concat(ks, ' ') end)() => "private_decrypt:function private_encrypt:function private_sign:function public_decrypt:function public_encrypt:function public_verify:function"
(function() local t = sys.task0('/bin/echo') return (t:set_args(5)) end)() => ERR "[string \"return (function() local t = sys.task0('/bin/...\"]:1: bad argument #1 to 'set_args' (table expected, got number)"
(function() local t = sys.task0('/bin/echo') return (t:set_env(5)) end)() => ERR "[string \"return (function() local t = sys.task0('/bin/...\"]:1: bad argument #1 to 'set_env' (table expected, got number)"
(function() local t = sys.task0('/bin/echo') return (t:set_exe_path()) end)() => ERR "[string \"return (function() local t = sys.task0('/bin/...\"]:1: bad argument #1 to 'set_exe_path' (string expected, got no value)"
(function() local t = sys.task0('/bin/echo') return (t:set_qos('x')) end)() => ERR "[string \"return (function() local t = sys.task0('/bin/...\"]:1: bad argument #1 to 'set_qos' (number expected, got string)"
(function() local t = sys.task0('/bin/echo') return (t:set_stdout(5)) end)() => ERR "[string \"return (function() local t = sys.task0('/bin/...\"]:1: bad argument #1 to 'set_stdout' (XXTNSPipePtrMeta expected, got number)"
(function() local t = sys.task0('/bin/echo') return (t:set_work_dir()) end)() => ERR "[string \"return (function() local t = sys.task0('/bin/...\"]:1: bad argument #1 to 'set_work_dir' (string expected, got no value)"
(function() local t = sys.task0('/bin/echo') return type(t), T(t.set_args), select('#', t:set_args({ 'a' })), select('#', t:set_env({ A = '1' })), select('#', t:set_work_dir('/')), t:work_dir(), select('#', t:set_exe_path('/bin/echo')) end)() => "userdata" , "function" , 1 , 1 , 1 , "/" , 1
http.lock == nil, type(http.patch), select('#', pcall(http.patch)) => false , "function" , 2
(http.mkcol()) => ERR "[string \"return (http.mkcol())\"]:1: bad argument #1(session) to field 'mkcol' (http_session_object expected, got nil)"
(http.options()) => ERR "[string \"return (http.options())\"]:1: bad argument #1(session) to field 'options' (http_session_object expected, got nil)"
(http.patch(5)) => ERR "[string \"return (http.patch(5))\"]:1: bad argument #1(session) to field 'patch' (http_session_object expected, got number)"
(http.patch()) => ERR "[string \"return (http.patch())\"]:1: bad argument #1(session) to field 'patch' (http_session_object expected, got nil)"
(http.sse()) => ERR "[string \"return (http.sse())\"]:1: bad argument #1(session) to field 'sse' (http_session_object expected, got nil)"
(json.decode_max_depth('x')) => ERR "[string \"return (json.decode_max_depth('x'))\"]:1: bad argument #1 to 'decode_max_depth' (number expected, got string)"
(json.encode_invalid_numbers('x')) => ERR "[string \"return (json.encode_invalid_numbers('x'))\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
(json.encode_max_depth(0)) => ERR "[string \"return (json.encode_max_depth(0))\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
json.encode_max_depth(), json.decode_max_depth(), json.encode_number_precision(), json.encode_sparse_array(), json.encode_invalid_numbers(), json.decode_invalid_numbers() => 1000 , 1000 , 14 , false , false , true
(json.encode_number_precision(99)) => ERR "[string \"return (json.encode_number_precision(99))\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
math.frexp(8), math.frexp(0), math.frexp(-0.3) => f:0.5 , f:0.0 , f:-0.6 , -1
(math.frexp()) => ERR "[string \"return (math.frexp())\"]:1: bad argument #1 to 'frexp' (number expected, got no value)"
math.ldexp(0.5, 4), math.ldexp(1, -1) => f:8.0 , f:0.5
(math.ldexp(1)) => ERR "[string \"return (math.ldexp(1))\"]:1: bad argument #2 to 'ldexp' (number expected, got no value)"
(os.setlocale('C', 'bad')) => ?
os.setlocale(), os.setlocale('C'), os.setlocale('nope'), os.setlocale(nil, 'all'), os.setlocale('', 'time') => ?
#pos(3, 4), #pos(0, 0), math.type(#pos(1, 1)) => {1=3, 2=4, 3=0, c=0, x=3, y=4} , {1=0, 2=0, 3=0, c=0, x=0, y=0} , nil
(pos.angleBetween(5, 6)) => ERR "[string \"return (pos.angleBetween(5, 6))\"]:1: bad argument #1 to 'angleBetween' (pos expected)"
(pos.angleBetween()) => ERR "[string \"return (pos.angleBetween())\"]:1: bad argument #1 to 'angleBetween' (pos expected)"
pos.angleBetween(pos(0, 0), pos(10, 0)), pos.angleBetween(pos(0, 0), pos(0, 10)), pos.angleBetween(pos(0, 0), pos(-10, -10)), pos.angleBetween(pos(1, 1), pos(1, 1)) => f:0.0 , f:-89.999999999708 , f:-44.999999999854 , f:0.0
pos.angle_between(pos(3, 4), pos(7, 1)) => f:36.869897645724
(pos.cmp_color()) => ERR "[string \"return (pos.cmp_color())\"]:1: bad argument #1 to 'cmp_color' (number expected, got no value)"
(pos.cmpColor()) => ERR "[string \"return (pos.cmpColor())\"]:1: bad argument #1 to 'cmpColor' (number expected, got no value)"
(pos.cmpColor(pos(1, 1))) => ?
pos.cmpColor(pos(1, 1, 0x101010), 0x101010, 100), pos.cmpColor(pos(1, 1, 0x101010), 0xffffff, 100) => ?
(pos.cmpColor(pos(1, 1), 1)) => ?
(pos.cmpMultiPosColor()) => ERR "[string \"return (pos.cmpMultiPosColor())\"]:1: bad argument #1 to 'cmpMultiPosColor' (table expected, got no value)"
(pos.compare_color()) => ERR "[string \"return (pos.compare_color())\"]:1: bad argument #1 to 'compare_color' (number expected, got no value)"
pos.compare_color(pos(1, 1, 0xff0000), 0xfe0000, 90), pos.cmp_color(pos(1, 1, 0xff0000), 0x00ff00, 90) => ?
(pos.distanceBetween()) => ERR "[string \"return (pos.distanceBetween())\"]:1: bad argument #1 to 'distanceBetween' (pos expected)"
pos.distanceBetween(pos(0, 0), pos(3, 4)), pos.distance_between(pos(1, 1), pos(1, 1)) => f:5.0 , f:0.0
(pos.gmatchUI()) => ERR "[string \"return (pos.gmatchUI())\"]:1: bad argument #1 to 'gmatchUI' (table expected, got no value)"
(pos.is()) => false
(pos.isNotUI()) => ERR "[string \"return (pos.isNotUI())\"]:1: bad argument #1 to 'isNotUI' (table expected, got no value)"
(pos.isUI()) => ERR "[string \"return (pos.isUI())\"]:1: bad argument #1 to 'isUI' (table expected, got no value)"
(pos.polarProjection()) => ERR "[string \"return (pos.polarProjection())\"]:1: bad argument #2 to 'polarProjection' (number expected, got no value)"
(pos.polarProjection(pos(1, 1), 5)) => ERR "[string \"return (pos.polarProjection(pos(1, 1), 5))\"]:1: bad argument #3 to 'polarProjection' (number expected, got no value)"
(pos.polarProjection(pos(1, 1))) => ERR "[string \"return (pos.polarProjection(pos(1, 1)))\"]:1: bad argument #2 to 'polarProjection' (number expected, got no value)"
(pos.unpack()) => ERR "[string \"return (pos.unpack())\"]:1: bad argument #1 to 'unpack' (pos expected)"
require('argchecker').opt_value and T(require('argchecker').opt_value) => "function"
require('cjson').decode_invalid_numbers(false), require('cjson').decode_invalid_numbers(true) => false , true
require('cjson').encode_max_depth(5), require('cjson').encode_max_depth(1000) => 5 , 1000
require('cjson').encode_number_precision(3), require('cjson').encode(1 / 3), require('cjson').encode_number_precision(14) => 3 , "0.333" , 14
require('cjson.safe').decode_max_depth(1), require('cjson.safe').decode('[[1]]'), require('cjson.safe').decode_max_depth(1000) => 1 , nil , 1000
require('cjson.safe').encode_max_depth(1), require('cjson.safe').encode({ { 1 } }), require('cjson.safe').encode_max_depth(1000) => 1 , nil , 1000
require('lyaml.functional').iscallable(print), require('lyaml.functional').iscallable(5), require('lyaml.functional').iscallable(setmetatable({}, { __call = function() end })), require('lyaml.functional').iscallable() => function: PTR , nil , function: PTR
(require('minirsa').private_decrypt('a')) => ERR "[string \"return (require('minirsa').private_decrypt('a...\"]:1: bad argument #2 to 'private_decrypt' (string expected, got no value)"
(require('minirsa').private_sign('a', 'junk')) => nil
(require('minirsa').public_encrypt()) => ERR "[string \"return (require('minirsa').public_encrypt())\"]:1: bad argument #1 to 'public_encrypt' (string expected, got no value)"
(require('minirsa').public_verify('a', 'b')) => ERR "[string \"return (require('minirsa').public_verify('a',...\"]:1: bad argument #3 to 'public_verify' (string expected, got no value)"
(require('re').compile("'")) => ERR "pattern error near '''"
(require('re').compile()) => ERR "/var/mobile/Media/1ferver/lua/re.lua:219: bad argument #1 to 'match' (string expected, got nil)"
require('re').find('a hello', "'h'"), require('re').find('abc', "'z'"), require('re').find('aXbX', "'X'", 3) => 3 , nil , 4 , 4
require('re').gsub('hello world', "[aeiou]", '.'), require('re').gsub('aaa', "'b'", 'c') => "h.ll. w.rld" , "aaa"
require('relabel').calcline('a\nbc\nd', 4), require('relabel').calcline('abc', 1), require('relabel').calcline('', 1) => 2 , 1 , 1 , 1
(require('relabel').calcline()) => ERR "/var/mobile/Media/1ferver/lua/relabel.lua:285: attempt to index a nil value (local 's')"
require('relabel').find('a hello', "'h'"), require('relabel').gsub('hello', "[aeiou]", '.') => 3 , "h.ll."
require('relabel').match('hello', "'h' {%a+}"), require('relabel').match('x', "'y'") => "ello" , nil , "fail" , 1
require('re').match(5, "{[0-9]}") => "5"
(require('re').match()) => ERR "/var/mobile/Media/1ferver/lua/re.lua:219: bad argument #1 to 'match' (string expected, got nil)"
require('re').match('hello', "'h' {%a+}"), require('re').match('x', "'y'") => "ello" , nil
require('table_deep').dump_t and T(require('table_deep').dump_t({ 1 })) => "string"
select('#', json.encode_sparse_array()), json.encode_sparse_array() => 3 , false , 2 , 10
select('#', require('relabel').updatelocale()) => 0
select('#', require('re').updatelocale()) => 0
select('#', sys.sleep(0.01)), select('#', sys.msleep(1)) => 0 , 0
(simple_http.get()) => ERR "[string \"return (simple_http.get())\"]:1: bad argument #1(url) to field 'get' (string expected, got no value)"
(simple_http.post()) => ERR "[string \"return (simple_http.post())\"]:1: bad argument #1(url) to field 'post' (string expected, got no value)"
string.crc32('abc'), string.crc32(''), string.crc32('chữ') => 891568578 , 0 , 257578737
(string.crc32()) => ERR "[string \"return (string.crc32())\"]:1: bad argument #1 to 'crc32' (string expected, got no value)"
(string.lzma()) => ERR "[string \"return (string.lzma())\"]:1: bad argument #1 to 'lzma' (string expected, got no value)"
string.pad_end('a', 5), string.pad_end('a', 5, 'xy'), string.pad_end('abcdef', 3), string.pad_end('a', 4, ''), string.pad_end('a', -1) => "a    " , "axyxy" , "abcdef" , "a" , "a"
(string.pad_end('a')) => ERR "[string \"return (string.pad_end('a'))\"]:1: bad argument #2(length) to field 'pad_end' (integer expected, got no value)"
(string.pad_end('a', 'x')) => ERR "[string \"return (string.pad_end('a', 'x'))\"]:1: bad argument #2(length) to field 'pad_end' (integer expected, got string)"
string.pad_start('a', 5), string.pad_start('a', 5, 'xy'), string.pad_start('abcdef', 3), string.pad_start('a', 4, ''), string.pad_start('chữ', 5, '-') => "    a" , "xyxya" , "abcdef" , "a" , "chữ"
(string.pad_start()) => ERR "[string \"return (string.pad_start())\"]:1: bad argument #1(src) to field 'pad_start' (string expected, got no value)"
(string.qr_encode()) => ERR "[string \"return (string.qr_encode())\"]:1: bad argument #1 to 'qr_encode' (string expected, got no value)"
(string.unlzma()) => ERR "[string \"return (string.unlzma())\"]:1: bad argument #1 to 'unlzma' (string expected, got no value)"
string.unlzma('junk') => nil , ""
string.unlzma(string.lzma('hello hello hello')), type(string.lzma('')), string.unlzma(string.lzma('')) => "hello hello hello" , "string" , ""
sys.getpid() > 0, sys.getppid() > 0, math.type(sys.getpid()), sys.getgid() == sys.getegid(), math.type(sys.getgid()) => true , true , "integer" , true , "integer"
(sys.sleep()) => ERR "[string \"return (sys.sleep())\"]:1: bad argument #1(second) to field 'sleep' (number expected, got no value)"
(sys.sleep('x')) => ERR "[string \"return (sys.sleep('x'))\"]:1: bad argument #1(second) to field 'sleep' (number expected, got string)"
table.deep_print and T(table.deep_print({ a = 1 })) => "string"
(table.deep_print()) => ERR "[string \"return (table.deep_print())\"]:1: bad argument #1 to field 'deep_print' (table expected, got no value)"
tostring(pos(1, 2) .. pos(3, 4)) => "2.8284271247462"
tostring(pos(2, 3) ^ pos(0, 0)) => "123.69006752558"
tostring(pos(2, 3) ^ pos(3, 4)) => "-44.999999999854"
tostring(pos(4, 2) * 2), tostring(pos(4, 2) / 2) => ERR "[string \"return tostring(pos(4, 2) * 2), tostring(pos(...\"]:1: attempt to perform arithmetic on a userdata value"
tostring(pos(4, 2) - pos(1, 1)), tostring(-pos(1, 2)) => ERR "[string \"return tostring(pos(4, 2) - pos(1, 1)), tostr...\"]:1: attempt to perform arithmetic on a userdata value"
tostring(pos(5, 7) % pos(3, 4)) => ERR "[string \"return tostring(pos(5, 7) % pos(3, 4))\"]:1: bad argument #2 to '__mod' (number expected, got pos{method})"
tostring(pos.polarProjection(pos(10, 10), 90, 5)), tostring(pos.polar_projection(pos(0, 0), 0, 5)), tostring(pos.polarProjection(pos(0, 0), 45, 0)) => "pos (9, 5, 0x000000)" , "pos (5, 0, 0x000000)" , "pos (0, 0, 0x000000)"
type(pos(2, 3) ^ pos(3, 4)) => "number"
type(string.qr_encode('abc')) => "userdata"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
