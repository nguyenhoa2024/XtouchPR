-- Open source modules of the original (ltn12, lpeg, lpeglabel, re, relabel, lyaml, binaryheap, mbox, date): what 1.3.8-20261225 answered on 28 Dec 2026.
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
json.new() ~= json => true
type(json.new().encode) => "function"
json.encode_keep_buffer() => true
json.encode_skip_unsupported_value_types() => false
json.encode_empty_table_as_object() => true
json.decode_allow_comment() => false
json.encode_escape_forward_slash() => true
require('cjson.safe').encode({ a = print }) => nil , "Cannot serialise function: type not supported"
require('cjson.safe').encode({ 1, 'é' }) => "[1,\"é\"]"
require('cjson.safe').decode('[1') => nil , "Expected comma or array end but found T_END at character 3"
require('cjson.safe').decode('[1, 2]') => {1=1, 2=2}MT
require('cjson.safe').decode() => ERR "[string \"return require('cjson.safe').decode()\"]:1: bad argument #1 to 'decode' (expected 1 argument)"
require('cjson.safe').encode() => ERR "[string \"return require('cjson.safe').encode()\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
type(require('cjson.safe').new().encode) => "function"
require('cjson.safe').decode_allow_comment() => false
require('cjson.safe').encode_empty_table_as_object() => true
require('cjson.safe').encode_escape_forward_slash() => true
require('cjson.safe').encode_keep_buffer() => true
require('cjson.safe').encode_skip_unsupported_value_types() => false
(function() local l = require('ltn12') local s, t = l.sink.table() l.pump.all(l.source.chain(l.source.string('abc'), l.filter.cycle(function(c, x) return x and x:upper(), c end, 1)), s) return t end)() => {1="ABC"}
(function() local l = require('ltn12') local f = l.filter.chain(function(x) return x and x .. '1' or '' end, function(x) return x and x .. '2' or '' end) return f('a'), f(nil) end)() => "a12" , "2"
require('ltn12').source.empty()() => nil
require('ltn12').source.error('why')() => nil , "why"
(function() local s = require('ltn12').source.table({ 'a', 'b' }) return s(), s(), s() end)() => "a" , "b" , nil
require('ltn12').source.table('x') => ERR "/var/mobile/Media/1ferver/lua/ltn12.lua:132: assertion failed!"
(function() local s = require('ltn12').source.rewind(require('ltn12').source.string('ab')) local a = s() s(a) return a, s(), s() end)() => "ab" , "ab" , nil
(function() local n = 0 local s = require('ltn12').source.simplify(function() n = n + 1 return n < 3 and n or nil end) return s(), s(), s() end)() => 1 , 2 , nil , nil
require('ltn12').source.file(nil, 'no file')() => nil , "no file"
require('ltn12').sink.error('bad')() => nil , "bad"
require('ltn12').sink.null()('x') => 1
require('ltn12').sink.file(nil, 'no sink')('x') => nil , "no sink"
(function() local s = require('ltn12').sink.simplify(function(c) return 1 end) return s('a'), s(nil) end)() => 1 , 1
(function() local l = require('ltn12') local s, t = l.sink.table() local src = l.source.string('q') return l.pump.step(src, s), t, l.pump.step(src, s) end)() => 1 , {1="q"} , nil , nil
require('lpeg').match(require('lpeg').B(require('lpeg').P('a')) * 'b', 'ab', 2) => 3
require('lpeg').match(require('lpeg').C(require('lpeg').P(1) ^ 1), 'abc') => "abc"
require('lpeg').match(require('lpeg').Carg(1), 'a', 1, 'extra') => "extra"
require('lpeg').match(require('lpeg').Carg(1), 'a') => ERR "[string \"return require('lpeg').match(require('lpeg')....\"]:1: reference to absent extra argument #1"
require('lpeg').match(require('lpeg').Cg(require('lpeg').C(1), 'n') * require('lpeg').Cb('n'), 'z') => "z"
require('lpeg').match(require('lpeg').Cb('n'), 'z') => ERR "[string \"return require('lpeg').match(require('lpeg')....\"]:1: back reference 'n' not found"
require('lpeg').match(require('lpeg').Cc(1, nil, 'x'), '') => 1 , nil , "x"
require('lpeg').match(require('lpeg').Cf(require('lpeg').Cc(0) * (require('lpeg').R('09') / tonumber) ^ 1, function(a, b) return a + b end), '1234') => 10
require('lpeg').match(require('lpeg').Cmt(1, function(s, i, c) return i, c, i end), 'a') => "a" , 2
require('lpeg').match(require('lpeg').Cmt(1, function() return false end), 'a') => nil
require('lpeg').match(require('lpeg').P(1) * require('lpeg').Cp(), 'abc') => 2
require('lpeg').match(require('lpeg').Cs((require('lpeg').P('a') / 'b' + 1) ^ 0), 'aca') => "bcb"
require('lpeg').match(require('lpeg').Ct(require('lpeg').C(1) ^ 0), 'ab') => {1="a", 2="b"}
require('lpeg').R('az', '09') => userdata: PTR
require('lpeg').R('abc') => ERR "[string \"return require('lpeg').R('abc')\"]:1: bad argument #1 to 'R' (range must have two characters)"
require('lpeg').S('abc'):match('c') => 2
require('lpeg').S({}) => ERR "[string \"return require('lpeg').S({})\"]:1: bad argument #1 to 'S' (string expected, got table)"
require('lpeg').R():match('a') => nil
require('lpeg').locale({}).digit:match('5') => 2
require('lpeg').locale().alpha:match('5') => nil
require('lpeg').setmaxstack(400) => (none)
require('lpeg').setmaxstack() => ERR "[string \"return require('lpeg').setmaxstack()\"]:1: bad argument #1 to 'setmaxstack' (number expected, got no value)"
require('lpeg').type(require('lpeg').P(1)) => "pattern"
require('lpeg').type('x') => nil
require('lpeg').type() => nil
require('lpeg').utfR(0x4e00, 0x9fff):match('中') => 4
require('lpeg').utfR(0x4e00, 0x9fff):match('a') => nil
require('lpeg').utfR(5, 1) => ERR "[string \"return require('lpeg').utfR(5, 1)\"]:1: bad argument #2 to 'utfR' (empty range)"
require('lpeg').utfR(1, 0x7fffffff) => ERR "[string \"return require('lpeg').utfR(1, 0x7fffffff)\"]:1: bad argument #2 to 'utfR' (invalid code point)"
pcall(require('lpeg').ptree, 1) and 'printed' => false
pcall(require('lpeg').pcode, 1) and 'printed' => false
require('lpeglabel').match(require('lpeglabel').T('oops'), 'a') => nil , "oops" , 1
require('lpeglabel').match(require('lpeglabel').P('a') * require('lpeglabel').T('late'), 'ab') => nil , "late" , 2
require('lpeglabel').match(require('lpeglabel').P('b'), 'a') => nil , "fail" , 1
require('lpeglabel').T() => ERR "[string \"return require('lpeglabel').T()\"]:1: bad argument #-1 to 'T' (string expected, got function)"
require('lpeglabel').T({}) => ERR "[string \"return require('lpeglabel').T({})\"]:1: bad argument #-1 to 'T' (string expected, got table)"
require('lpeglabel').match(require('lpeglabel').B(require('lpeglabel').P('a')) * 'b', 'ab', 2) => 3
require('lpeglabel').match(require('lpeglabel').Ct(require('lpeglabel').C(1) ^ 0) * require('lpeglabel').Cp(), 'ab') => {1="a", 2="b"} , 3
require('lpeglabel').match(require('lpeglabel').Carg(1) * require('lpeglabel').Cc(5), 'a', 1, 'extra') => "extra" , 5
require('lpeglabel').match(require('lpeglabel').Cg(require('lpeglabel').C(1), 'n') * require('lpeglabel').Cb('n'), 'z') => "z"
require('lpeglabel').match(require('lpeglabel').Cf(require('lpeglabel').Cc(0) * (require('lpeglabel').R('09') / tonumber) ^ 1, function(a, b) return a + b end), '12') => 3
require('lpeglabel').match(require('lpeglabel').Cmt(1, function(s, i, c) return i, c end), 'a') => "a"
require('lpeglabel').match(require('lpeglabel').Cs((require('lpeglabel').S('a') / 'b' + 1) ^ 0), 'aca') => "bcb"
require('lpeglabel').locale().digit:match('5') => 2
require('lpeglabel').setmaxstack(400) => (none)
require('lpeglabel').type(require('lpeglabel').P(1)) => "pattern"
require('lpeglabel').utfR and require('lpeglabel').utfR(65, 90):match('B') => 2
pcall(require('lpeglabel').ptree, 1) and 'printed' => false
pcall(require('lpeglabel').pcode, 1) and 'printed' => false
require('re').match('hello world', '{[a-z]+} %s {.*}') => "hello" , "world"
require('re').match('the number 423', '%d+') => nil
require('re').compile('[0-9]+'):match('12a') => 3
require('re').compile('[0-9') => ERR "pattern error near '[0-9'"
require('re').compile() => ERR "/var/mobile/Media/1ferver/lua/re.lua:219: bad argument #1 to 'match' (string expected, got nil)"
require('re').compile('%name', { name = require('lpeg').P('q') }):match('q') => 2
require('re').find('the number 423 is odd', '[0-9]+') => 12 , 14
require('re').find('abc', '[0-9]+') => nil
require('re').find('aXbX', "'X'", 3) => 4 , 4
require('re').gsub('hello world', '[aeiou]', '.') => "h.ll. w.rld"
require('re').gsub('hello', '.', { h = 'j' }) => "jello"
require('re').updatelocale() => (none)
require('relabel').match('ab', "'a' {'b'}") => "b"
require('relabel').match('ab', "'a' ('c' / %{err})") => nil , "err" , 2
require('relabel').compile("'x'"):match('x') => 2
require('relabel').compile("'x") => ERR "[string \"\"]:9: syntax error(s) in pattern\nL1:C3: missing terminating single quote\n'x \n  ^"
require('relabel').find('aab', "'b'") => 3 , 3
require('relabel').gsub('aab', "'a'", 'c') => "ccb"
require('relabel').calcline('a\nbc\nd', 4) => 2 , 3
require('relabel').calcline('abc', 1) => 1 , 1
require('relabel').calcline('a\n', 3) => 2 , 1
require('relabel').updatelocale() => (none)
require('lyaml.implicit').binary('0b101') => 5
require('lyaml.implicit').binary('0b') => nil
require('lyaml.implicit').binary('+0b1_0') => 2
require('lyaml.implicit').bool('yes') => true
require('lyaml.implicit').bool('Off') => false
require('lyaml.implicit').bool('maybe') => nil
require('lyaml.implicit').decimal('1_000') => 1000
require('lyaml.implicit').decimal('-7') => -7
require('lyaml.implicit').decimal('1.5') => nil
require('lyaml.implicit').float('1.5e3') => f:1500.0
require('lyaml.implicit').float('.5') => f:0.5
require('lyaml.implicit').float('1') => (none)
require('lyaml.implicit').hexadecimal('0xFf') => 255
require('lyaml.implicit').hexadecimal('ff') => nil
require('lyaml.implicit').inf('.inf') => f:inf
require('lyaml.implicit').inf('-.INF') => f:-inf
require('lyaml.implicit').inf('inf') => nil
tostring(require('lyaml.implicit').nan('.nan')):gsub('-', '') => ?
require('lyaml.implicit').nan('nan') => (none)
type(require('lyaml.implicit').null('~')) => "table"
require('lyaml.implicit').null('x') => (none)
require('lyaml.implicit').octal('017') => 15
require('lyaml.implicit').octal('08') => nil
require('lyaml.implicit').sexagesimal('1:30') => 90
require('lyaml.implicit').sexagesimal('1:60') => 120
require('lyaml.implicit').sexfloat('1:30.5') => f:90.5
require('lyaml.implicit').sexfloat('1:30') => nil
require('lyaml.explicit').bool('yes') => true
require('lyaml.explicit').bool('q') => (none)
require('lyaml.explicit').float('3') => f:3.0
require('lyaml.explicit').float('q') => (none)
require('lyaml.explicit').int('3') => 3
require('lyaml.explicit').int('0x10') => 16
require('lyaml.explicit').int('3.5') => (none)
type(require('lyaml.explicit').null()) => "table"
require('lyaml.explicit').str(5) => 5
require('lyaml.functional').id(1, 2) => 1 , 2
require('lyaml.functional').iscallable(print) => function: PTR
require('lyaml.functional').iscallable({}) => (none)
type(require('lyaml.functional').iscallable(setmetatable({}, { __call = tostring }))) => "function"
require('lyaml.functional').isnull(nil) => false
require('lyaml.functional').anyof({ function() end, function(x) return x * 2 end })(4) => 8
require('lyaml.functional').anyof({})(1) => (none)
(function() local h = require('binaryheap').minHeap() h:insert(3) h:insert(1) h:insert(2) return h:pop(), h:peek(), h:size() end)() => 1 , 2 , 2
(function() local h = require('binaryheap').maxHeap() h:insert(3) h:insert(9) h:insert(2) return h:pop(), h:pop() end)() => 9 , 3
(function() local h = require('binaryheap').minUnique() h:insert(3, 'c') h:insert(1, 'a') return h:pop() end)() => "a" , 1
(function() local h = require('binaryheap').maxUnique() h:insert(3, 'c') h:insert(1, 'a') h:update('a', 7) return h:pop() end)() => "a" , 7
(function() local h = require('binaryheap').minHeap() return h:pop() end)() => (none)
(function() local b = require('binaryheap') local h = b.binaryHeap(function(t, a, z) t[a], t[z] = t[z], t[a] end, function(t, i) t[i] = nil end, function(a, z) return a < z end) h:insert(5) h:insert(4) return h:pop() end)() => ERR "[string \"return (function() local b = require('binaryh...\"]:1: attempt to call a nil value (method 'insert')"
(function() local a, b = require('mbox').split_headers('Subject: hi\nX: 1\n\nbody') return a, b end)() => {1="Subject: hi", 2="X: 1", 3="body"} , nil
require('mbox').parse_headers('Subject: hi\nX: 1\n more\n') => {subject="hi", x="1 more"}
require('mbox').parse_headers('') => {}
require('mbox').parse_message('From a\nSubject: hi\n\nbody\n') => {body="body\n", headers={subject="hi"}}
require('mbox').split_mbox('From a Mon\nS: 1\n\nb1\n\nFrom b Tue\nS: 2\n\nb2\n') => {1="From a Mon\nS: 1\n\nb1", 2="S: 2\n\nb2\n"}
require('mbox').split_mbox() => ERR "/var/mobile/Media/1ferver/lua/mbox.lua:65: bad argument #1 to 'gsub' (string expected, got nil)"
require('date').epoch():fmt('%Y-%m-%d') => "1970-01-01"
require('date').isodate(2026, 1, 1):fmt('%F') => "2025-12-29"
require('date').isodate(2025, 53, 1):fmt('%F') => "2025-12-29"
require('date').isodate() => ERR "/var/mobile/Media/1ferver/lua/date.lua:714: attempt to perform arithmetic on a nil value (local 'y')"
require('date').daynummax()  => {dayfrc=0, daynum=365242500}MT
require('date').daynummin() => {dayfrc=0, daynum=-365242500}MT
require('date').getcenturyflip() => 0
(function() local d = require('date') local o = d.getcenturyflip() d.setcenturyflip(50) local r = d('01/02/49'):getyear(), d('01/02/51'):getyear() d.setcenturyflip(o) return r end)() => 2049
require('date').setcenturyflip(200) => ERR "invalid argument(s)"
require('date').ticks() => 1000000
require('date').fmt() => "%x %X"
require('date').time(1, 2, 3):fmt('%T') => "01:02:03"
require('date').time(25):gethours() => 1
require('date').time('x') => ERR "invalid argument(s)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
