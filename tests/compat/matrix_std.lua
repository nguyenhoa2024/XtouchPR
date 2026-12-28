-- Standard library, bit32, utf8, string and cjson functions no other test called: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
local function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
bit32.arshift(-8, 1) => 4294967292
bit32.arshift(0x80000000, 4) => 4160749568
bit32.arshift(8, -2) => 32
bit32.arshift(1) => ERR "[string \"return bit32.arshift(1)\"]:1: bad argument #2 to 'arshift' (number expected, got no value)"
bit32.arshift('a', 1) => ERR "[string \"return bit32.arshift('a', 1)\"]:1: bad argument #1 to 'arshift' (number expected, got string)"
bit32.bnot(0) => 4294967295
bit32.bnot(0xffffffff) => 0
bit32.bnot(-1) => 0
bit32.bnot() => ERR "[string \"return bit32.bnot()\"]:1: bad argument #1 to 'bnot' (number expected, got no value)"
bit32.bnot(1.5) => ERR "[string \"return bit32.bnot(1.5)\"]:1: bad argument #1 to 'bnot' (number has no integer representation)"
bit32.bor() => 0
bit32.bor(1, 2, 4) => 7
bit32.bor(0x100000000, 1) => 1
bit32.bor('8', 1) => 9
bit32.bor({}, 1) => ERR "[string \"return bit32.bor({}, 1)\"]:1: bad argument #1 to 'bor' (number expected, got table)"
bit32.band() => 4294967295
bit32.band(0xff, 0x0f) => 15
bit32.band(6, 3, 2) => 2
bit32.btest() => true
bit32.btest(1, 2) => false
bit32.btest(3, 2) => true
bit32.btest(nil) => ERR "[string \"return bit32.btest(nil)\"]:1: bad argument #1 to 'btest' (number expected, got nil)"
bit32.bxor() => 0
bit32.bxor(5, 3) => 6
bit32.bxor(5, 5, 7) => 7
bit32.bxor(true) => ERR "[string \"return bit32.bxor(true)\"]:1: bad argument #1 to 'bxor' (number expected, got boolean)"
bit32.extract(0xabcd, 4, 8) => 188
bit32.extract(0xabcd, 0) => 1
bit32.extract(1, 32) => ERR "[string \"return bit32.extract(1, 32)\"]:1: trying to access non-existent bits"
bit32.extract(1, -1) => ERR "[string \"return bit32.extract(1, -1)\"]:1: bad argument #2 to 'extract' (field cannot be negative)"
bit32.extract(1, 30, 4) => ERR "[string \"return bit32.extract(1, 30, 4)\"]:1: trying to access non-existent bits"
bit32.extract(1, 0, 0) => ERR "[string \"return bit32.extract(1, 0, 0)\"]:1: bad argument #3 to 'extract' (width must be positive)"
bit32.extract(1) => ERR "[string \"return bit32.extract(1)\"]:1: bad argument #2 to 'extract' (number expected, got no value)"
bit32.replace(0, 5, 4, 4) => 80
bit32.replace(0xffffffff, 0, 8, 8) => 4294902015
bit32.replace(0, 1, 31, 2) => ERR "[string \"return bit32.replace(0, 1, 31, 2)\"]:1: trying to access non-existent bits"
bit32.replace(0, 1) => ERR "[string \"return bit32.replace(0, 1)\"]:1: bad argument #3 to 'replace' (number expected, got no value)"
bit32.lrotate(0x80000001, 1) => 3
bit32.lrotate(1, 33) => 2
bit32.lrotate(1, -1) => 2147483648
bit32.lrotate(1) => ERR "[string \"return bit32.lrotate(1)\"]:1: bad argument #2 to 'lrotate' (number expected, got no value)"
bit32.rrotate(1, 1) => 2147483648
bit32.rrotate(0x12345678, 8) => 2014458966
bit32.rrotate('x', 1) => ERR "[string \"return bit32.rrotate('x', 1)\"]:1: bad argument #1 to 'rrotate' (number expected, got string)"
bit32.lshift(1, 31) => 2147483648
bit32.lshift(1, 32) => 0
bit32.lshift(4, -1) => 2
bit32.lshift() => ?
bit32.rshift(0x80000000, 31) => 1
bit32.rshift(1, 32) => 0
bit32.rshift(1, -4) => 16
bit32.rshift(1, {}) => ERR "[string \"return bit32.rshift(1, {})\"]:1: bad argument #2 to 'rshift' (number expected, got table)"
math.acos(1) => f:0.0
math.acos(2) ~= math.acos(2) => true
math.acos() => ERR "[string \"return math.acos()\"]:1: bad argument #1 to 'acos' (number expected, got no value)"
math.asin(0) => f:0.0
math.asin('1') => f:1.5707963267949
math.asin('x') => ERR "[string \"return math.asin('x')\"]:1: bad argument #1 to 'asin' (number expected, got string)"
math.atan(1) => f:0.78539816339745
math.atan(1, -1) => f:2.3561944901923
math.atan(0, 0) => f:0.0
math.atan({}) => ERR "[string \"return math.atan({})\"]:1: bad argument #1 to 'atan' (number expected, got table)"
math.atan2(1, 1) => f:0.78539816339745
math.atan2(-1, -1) => f:-2.3561944901923
math.atan2(1) => f:0.78539816339745
math.atan2() => ERR "[string \"return math.atan2()\"]:1: bad argument #1 to 'atan2' (number expected, got no value)"
math.ceil(1.2) => 2
math.ceil(-1.2) => -1
math.ceil(5) => 5
math.ceil(1e300) => f:1e+300
math.ceil('2.5') => 3
math.ceil() => ERR "[string \"return math.ceil()\"]:1: bad argument #1 to 'ceil' (number expected, got no value)"
math.cosh(0) => f:1.0
math.cosh(1) => f:1.5430806348152
math.cosh('a') => ERR "[string \"return math.cosh('a')\"]:1: bad argument #1 to 'cosh' (number expected, got string)"
math.sinh(0) => f:0.0
math.sinh(1) => f:1.1752011936438
math.sinh() => ERR "[string \"return math.sinh()\"]:1: bad argument #1 to 'sinh' (number expected, got no value)"
math.tanh(0) => f:0.0
math.tanh(1) => f:0.76159415595576
math.tanh(nil) => ERR "[string \"return math.tanh(nil)\"]:1: bad argument #1 to 'tanh' (number expected, got nil)"
math.tan(0) => f:0.0
math.tan(1) => f:1.5574077246549
math.tan('q') => ERR "[string \"return math.tan('q')\"]:1: bad argument #1 to 'tan' (number expected, got string)"
math.deg(math.pi) => f:180.0
math.deg(1) => f:57.295779513082
math.deg() => ERR "[string \"return math.deg()\"]:1: bad argument #1 to 'deg' (number expected, got no value)"
math.fmod(7, 3) => 1
math.fmod(-7, 3) => -1
math.fmod(7, -3) => 1
math.fmod(7.5, 2) => f:1.5
math.fmod(1, 0) => ERR "[string \"return math.fmod(1, 0)\"]:1: bad argument #2 to 'fmod' (zero)"
math.fmod(1, 0.0) ~= math.fmod(1, 0.0) => true
math.fmod(1) => ERR "[string \"return math.fmod(1)\"]:1: bad argument #2 to 'fmod' (number expected, got no value)"
math.fmod(math.mininteger, -1) => 0
math.log10(1000) => f:3.0
math.log10(0) => f:-inf
math.log10() => ERR "[string \"return math.log10()\"]:1: bad argument #1 to 'log10' (number expected, got no value)"
math.pow(2, 10) => f:1024.0
math.pow(2, 0.5) => f:1.4142135623731
math.pow(2) => ERR "[string \"return math.pow(2)\"]:1: bad argument #2 to 'pow' (number expected, got no value)"
math.pow('3', '2') => f:9.0
math.ult(1, 2) => true
math.ult(-1, 2) => false
math.ult(1, 1.5) => ERR "[string \"return math.ult(1, 1.5)\"]:1: bad argument #2 to 'ult' (number has no integer representation)"
math.ult(1) => ERR "[string \"return math.ult(1)\"]:1: bad argument #2 to 'ult' (number expected, got no value)"
utf8.codepoint('aé中😀', 1, -1) => 97 , 233 , 20013 , 128512
utf8.codepoint('') => ERR "[string \"return utf8.codepoint('')\"]:1: bad argument #3 to 'codepoint' (out of range)"
utf8.codepoint('abc', 2) => 98
utf8.codepoint('abc', 4) => ERR "[string \"return utf8.codepoint('abc', 4)\"]:1: bad argument #3 to 'codepoint' (out of range)"
utf8.codepoint('\xff') => ERR "[string \"return utf8.codepoint('\\xff')\"]:1: invalid UTF-8 code"
utf8.codepoint('中', 2) => ERR "[string \"return utf8.codepoint('中', 2)\"]:1: invalid UTF-8 code"
utf8.codepoint() => ERR "[string \"return utf8.codepoint()\"]:1: bad argument #1 to 'codepoint' (string expected, got no value)"
utf8.offset('aé中😀', 3) => 4
utf8.offset('aé中😀', -1) => 7
utf8.offset('aé中😀', 9) => nil
utf8.offset('aé中😀', 0, 3) => 2
utf8.offset('中', 1, 2) => ERR "[string \"return utf8.offset('中', 1, 2)\"]:1: initial position is a continuation byte"
utf8.offset('abc') => ERR "[string \"return utf8.offset('abc')\"]:1: bad argument #2 to 'offset' (number expected, got no value)"
utf8.offset('abc', 4) => 4
utf8.offset('abc', 5) => nil
string.len('') => 0
string.len('a\0b') => 3
string.len('中') => 3
string.len(12) => 2
string.len() => ERR "[string \"return string.len()\"]:1: bad argument #1 to 'len' (string expected, got no value)"
string.reverse('abc') => "cba"
string.reverse('') => ""
string.reverse('a\0b') => "b\0a"
string.reverse(12) => "21"
string.reverse({}) => ERR "[string \"return string.reverse({})\"]:1: bad argument #1 to 'reverse' (string expected, got table)"
string.packsize('i4i8') => 12
string.packsize('!8i4i8') => 16
string.packsize('') => 0
string.packsize('s') => ERR "[string \"return string.packsize('s')\"]:1: bad argument #1 to 'packsize' (variable-length format)"
string.packsize('z') => ERR "[string \"return string.packsize('z')\"]:1: bad argument #1 to 'packsize' (variable-length format)"
string.packsize('q') => ERR "[string \"return string.packsize('q')\"]:1: invalid format option 'q'"
string.packsize() => ERR "[string \"return string.packsize()\"]:1: bad argument #1 to 'packsize' (string expected, got no value)"
string.base64_encode('') => ""
string.base64_encode('a') => "YQ=="
string.base64_encode('ab\0\xff') => "YWIA/w=="
string.base64_encode('中文') => "5Lit5paH"
string.base64_encode(12) => "MTI="
string.base64_encode() => ERR "[string \"return string.base64_encode()\"]:1: bad argument #1 to 'base64_encode' (string expected, got no value)"
string.base64_encode({}) => ERR "[string \"return string.base64_encode({})\"]:1: bad argument #1 to 'base64_encode' (string expected, got table)"
string.base64_encode(('x'):rep(80)) => "eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHg="
string.base64_decode('') => ""
string.base64_decode('YQ==') => "a"
string.base64_decode('YQ') => "a"
string.base64_decode('5Lit5paH') => "中文"
string.base64_decode('Y Q=\n=') => "a"
string.base64_decode('!!') => ""
string.base64_decode() => ERR "[string \"return string.base64_decode()\"]:1: bad argument #1 to 'base64_decode' (string expected, got no value)"
string.base64_decode({}) => ERR "[string \"return string.base64_decode({})\"]:1: bad argument #1 to 'base64_decode' (string expected, got table)"
string.from_gbk('\xc4\xe3\xba\xc3') => ?
string.from_gbk('abc') => ?
string.from_gbk('') => ?
string.from_gbk('\xff\xff') => ?
string.from_gbk() => ?
string.from_gbk({}) => ?
string.md5b('abc') => "\x90\1P\x98<\xd2O\xb0\xd6\x96?}(\xe1\127r"
string.md5b('') => "\xd4\29\x8c\xd9\x8f\0\xb2\4\xe9\x80\9\x98\xec\xf8B~"
string.md5b() => ERR "[string \"return string.md5b()\"]:1: bad argument #1 to 'md5b' (string expected, got no value)"
string.md5b({}) => ERR "[string \"return string.md5b({})\"]:1: bad argument #1 to 'md5b' (string expected, got table)"
string.sha1b('abc') => "\xa9\x99>6G\6\x81j\xba>%qxP\xc2l\x9c\xd0\xd8\x9d"
string.sha1b('') => "\xda9\xa3\xee^kK\0132U\xbf\xef\x95`\24\x90\xaf\xd8\7\9"
string.sha1b() => ERR "[string \"return string.sha1b()\"]:1: bad argument #1 to 'sha1b' (string expected, got no value)"
string.sha256b('abc') => "\xbax\22\xbf\x8f\1\xcf\xeaAA@\xde]\xae\"#\xb0\3a\xa3\x96\23z\x9c\xb4\16\xffa\xf2\0\21\xad"
string.sha256b('') => "\xe3\xb0\xc4B\x98\xfc\28\20\x9a\xfb\xf4\xc8\x99o\xb9$'\xaeA\xe4d\x9b\x93L\xa4\x95\x99\27xR\xb8U"
string.sha256b(nil) => ERR "[string \"return string.sha256b(nil)\"]:1: bad argument #1 to 'sha256b' (string expected, got nil)"
string.hmac_sha1b('key', 'text') => "U=\xa4\14\xecf\xabK\18(\xd0\31G\7'&}\x9c\xbf\xe7"
string.hmac_sha1b('', '') => "\xfb\xdb\29\27\24\xaal\0082K}d\xb7\31\xb7cpi\14\29"
string.hmac_sha1b('key') => ERR "[string \"return string.hmac_sha1b('key')\"]:1: bad argument #2 to 'hmac_sha1b' (string expected, got no value)"
string.hmac_sha1b() => ERR "[string \"return string.hmac_sha1b()\"]:1: bad argument #1 to 'hmac_sha1b' (string expected, got no value)"
string.hmac_sha256b('key', 'text') => "\xe1.|\x9c\x95\xdf)\x91\6\xec\x99?\xcf@\xd3\xea\xe3&\xe5\xd0(\14H\"\xcfJz\xd2\0276D\12"
string.hmac_sha256b(('k'):rep(100), 'text') => "\xdeM\x8d\xf9\xb1\6\xe9\x8b)\x96\xece\x8bN0\xc4\\]u\xc1$&e\x86\6u\xae\xa7Q\xd9\15\xc0"
string.hmac_sha256b({}, 'a') => ERR "[string \"return string.hmac_sha256b({}, 'a')\"]:1: bad argument #1 to 'hmac_sha256b' (string expected, got table)"
string.hmac_sha256b('a') => ERR "[string \"return string.hmac_sha256b('a')\"]:1: bad argument #2 to 'hmac_sha256b' (string expected, got no value)"
os.difftime(10, 4) => f:6.0
os.difftime(10) => ERR "[string \"return os.difftime(10)\"]:1: bad argument #2 to 'difftime' (number expected, got no value)"
os.difftime() => ERR "[string \"return os.difftime()\"]:1: bad argument #1 to 'difftime' (number expected, got no value)"
os.difftime(1, 'a') => ERR "[string \"return os.difftime(1, 'a')\"]:1: bad argument #2 to 'difftime' (number expected, got string)"
os.difftime(0, 5) => f:-5.0
(function() local a, b = 1, 2 local n = debug.setlocal(1, 1, 9) return n, a, b end)() => "a" , 9 , 2
debug.setlocal(1, 200, 1) => nil
debug.setlocal(99, 1, 1) => ERR "[string \"return debug.setlocal(99, 1, 1)\"]:1: bad argument #1 to 'setlocal' (level out of range)"
debug.setlocal() => ERR "[string \"return debug.setlocal()\"]:1: bad argument #1 to 'setlocal' (number expected, got no value)"
(function() local x, y = 1, 2 local function f() return x end local function g() return y end debug.upvaluejoin(f, 1, g, 1) return f(), g() end)() => 2 , 2
debug.upvaluejoin(function() end, 1, function() end, 1) => ERR "[string \"return debug.upvaluejoin(function() end, 1, f...\"]:1: bad argument #2 to 'upvaluejoin' (invalid upvalue index)"
debug.upvaluejoin() => ERR "[string \"return debug.upvaluejoin()\"]:1: bad argument #2 to 'upvaluejoin' (number expected, got no value)"
debug.gethook() => ?
require('cjson').new().decode_allow_comment() => false
require('cjson').new().decode_allow_comment(true) => true
require('cjson').new().decode_allow_comment('x') => ERR "[string \"return require('cjson').new().decode_allow_co...\"]:1: bad argument #1 to 'decode_allow_comment' (invalid option 'x')"
(function() local j = require('cjson').new() j.decode_allow_comment(true) return j.decode('/* a */ [1, 2] // b') end)() => {1=1, 2=2}MT
require('cjson').new().decode('/* a */ [1]') => ERR "[string \"return require('cjson').new().decode('/* a */...\"]:1: Expected value but found invalid token at character 1"
require('cjson').new().encode_empty_table_as_object() => true
require('cjson').new().encode_empty_table_as_object(false) => false
(function() local j = require('cjson').new() j.encode_empty_table_as_object(false) return j.encode({}), j.encode({ a = {} }) end)() => "[]" , "{\"a\":[]}"
require('cjson').new().encode_empty_table_as_object(5) => ERR "[string \"return require('cjson').new().encode_empty_ta...\"]:1: bad argument #1 to 'encode_empty_table_as_object' (invalid option '5')"
require('cjson').new().encode_escape_forward_slash() => true
require('cjson').new().encode_keep_buffer() => true
require('cjson').new().encode_keep_buffer(false) => false
require('cjson').new().encode_keep_buffer({}) => ERR "[string \"return require('cjson').new().encode_keep_buf...\"]:1: bad argument #1 to 'encode_keep_buffer' (string expected, got table)"
require('cjson').new().encode_skip_unsupported_value_types() => false
require('cjson').new().encode_skip_unsupported_value_types(true) => true
(function() local j = require('cjson').new() j.encode_skip_unsupported_value_types(true) return j.encode({ a = 1, b = tostring }), j.encode({ 1, tostring }) end)() => "{\"a\":1}" , "[1]"
require('cjson').new().encode({ a = 1, b = print }) => ERR "[string \"return require('cjson').new().encode({ a = 1,...\"]:1: Cannot serialise function: type not supported"
type(json.new()) => "table"
type(json.new().encode) => "function"
json.new(1) ~= nil => true
json.encode_keep_buffer() => true
json.encode_skip_unsupported_value_types() => false
json.encode_empty_table_as_object() => true
json.decode_allow_comment() => false
json.encode_escape_forward_slash() => true
require('cjson.safe').encode({ a = print }) => nil , "Cannot serialise function: type not supported"
require('cjson.safe').encode({ 1, 'é' }) => "[1,\"é\"]"
require('cjson.safe').decode('[1') => nil , "Expected comma or array end but found T_END at character 3"
require('cjson.safe').decode('[1, null]') => {1=1, 2=userdata: PTR}MT
require('cjson.safe').decode() => ERR "[string \"return require('cjson.safe').decode()\"]:1: bad argument #1 to 'decode' (expected 1 argument)"
require('cjson.safe').encode() => ERR "[string \"return require('cjson.safe').encode()\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
type(require('cjson.safe').new().encode) => "function"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
