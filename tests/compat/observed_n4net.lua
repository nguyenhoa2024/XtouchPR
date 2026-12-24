-- Answers of the original (24 Dec 2026), recorded on the phone by the scripts of round four: json2, require, sorting, tracebacks, forms. What needs a server is in tests/compat_net.
local function eq(a, b, n) if a ~= b then error((n or '') .. ' got ' .. tostring(a) .. ' expected ' .. tostring(b), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) if ok then error('no error', 2) end return e end

-- json2 reads by the rules of NSJSONSerialization
do
  local J = require 'json2'
  local function no(text, what, line, column, at) local v, e = J.decode(text) eq(v, nil, text)
    local m = line and ('%s around line %d, column %d.'):format(what, line, column) or what eq(e, ('Error Domain=NSCocoaErrorDomain Code=3840 "%s" UserInfo={NSDebugDescription=%s%s}'):format(m, m, line and ', NSJSONSerializationErrorIndex=' .. (at or column) or ''), text) end
  no('', 'Unable to parse empty data.') no(' ', 'JSON text did not have any content', 1, 1) no('[01]', 'Number with leading zero', 1, 2) no('[+1]', 'Invalid value', 1, 1) no('[5.]', 'Number with decimal point but no additional digits', 1, 3) no('[1e]', "Number with 'e' but no additional digits", 1, 3)
  no('[0x10]', 'Badly formed array', 1, 2) no('[1e400]', 'Number wound up as NaN', 1, 1) no('[NaN]', 'Invalid value', 1, 1) no('[nan]', "Something looked like a 'null' but wasn't", 1, 1) no('[tru]', "Something looked like a 'true' but wasn't", 1, 1) no('[,1]', 'Invalid value', 1, 1) no('[1 2]', 'Badly formed array', 1, 3)
  no('[1', 'Unexpected end of file', 1, 2) no('[', 'Unexpected end of file during JSON parse.', 1, 0) no('{"a"', 'Unexpected end of file', 1, 4) no('{"a":', 'Unexpected end of file during JSON parse.', 1, 4) no('{a:1}', 'No string key for value in object', 1, 1) no('{"a" 1}', 'No value for key in object', 1, 5)
  no('{"a":1 "b":2}', 'Badly formed object', 1, 7) no('{"a":1}x', 'Garbage at end', 1, 7) no('[1]]', 'Garbage at end', 1, 3) no('["\\x41"]', 'Invalid escape sequence', 1, 2) no('["\\u12"]', 'Unterminated string', 1, 1) no('["a\nb"]', 'Unescaped control character', 1, 3) no('["\xFF"]', 'Unable to convert data to string', 1, 1)
  no('["\\u12z4"]', 'Invalid hex digit in unicode escape sequence', 1, 6) no('["\\ud83d\\u00e9"]', 'Invalid surrogate pair in unicode escape sequence', 1, 2) no('{"', 'Unexpected end of file during string parse', 1, 1) no('[1,fa', 'Unexpected end of file during JSON parse.', 1, 3)
  no('["\\ud83d"]', 'Unexpected end of file during string parse (expected low-surrogate code point but did not find one).', 1, 2) no('["\\ude00x"]', 'Unable to convert hex escape sequence (no high character) to UTF8-encoded character.', 1, 2) no('[- 1]', 'Number with minus sign but no digits', 1, 2) no('\n\n[1,\n x]', 'Invalid value', 4, 1, 7)
  no(('['):rep(600) .. (']'):rep(600), 'Too many nested arrays or dictionaries', 1, 513)
  eq(#J.decode '[1,]', 1) eq(J.decode('{"a":1,}').a, 1) eq(J.decode('{"a":1,"a":2}').a, 1) eq(J.decode('["\\u0000x"]')[1], '') eq(J.decode('["\\ud83d\\ude00"]')[1], '\u{1F600}') eq(J.decode '5', 5) eq(J.decode 'null', json.null) eq(J.decode('\xEF\xBB\xBF[1]')[1], 1) eq(J.decode('\xFF\xFE[\0001\000]\0')[1], 1)
  for t, v in pairs { ['1.0'] = 1.0, ['1e2'] = 100.0, ['-0'] = 0, ['9223372036854775807'] = math.maxinteger, ['9223372036854775808'] = math.mininteger, ['18446744073709551615'] = -1, ['-9223372036854775808'] = math.mininteger, ['18446744073709551616'] = 2.0 ^ 64, ['12345678901234567890123'] = 1.2345678901234568e22 } do local x = J.decode('[' .. t .. ']')[1] eq(x, v, t) eq(math.type(x), math.type(v), t) end
  eq(1 / J.decode('[-0.0]')[1], -math.huge) eq(getmetatable(J.decode '[]'), json.array_mt) eq(getmetatable(J.decode '{}'), nil) eq(J.encode(J.decode '{"a":[]}'), '{\n  "a" : [\n\n  ]\n}')
  eq(J.encode { a = '\xFF' }, '{\n  "a" : "data:application\\/octet-stream;base64,\\/w=="\n}') eq(J.encode { 1e18, 1e19, 100.0 }, '[\n  1000000000000000000,\n  1e+19,\n  100\n]') eq(J.encode { [0] = 'z' }, '{\n  "0" : "z"\n}') eq(J.encode { [1] = 1, [3] = 3 }, '[\n  1\n]') eq(select(2, J.encode { a = 0 / 0 }), 'Invalid number value (NaN) in JSON write')
end

-- table.sort is that of Lua 5.3.1, also for functions that are no order: "<=" works for most lists, and equal elements end in its order
do
  local seed, h, good, t = 5, 0, 0, nil local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648 return seed // 65536 % n + 1 end
  for round = 1, 400 do t = {} for i = 1, rnd(round % 40 + 1) do t[i] = { rnd(6), i } end local ok = pcall(table.sort, t, function(a, b) return a[1] <= b[1] end) if ok then good = good + 1 end for _, v in ipairs(t) do h = (h * 31 + v[2]) % 1000000007 end end eq(good, 166) eq(h, 432917404)
  t = {} for i = 1, 300 do t[i] = { i % 7, i } end table.sort(t, function(a, b) return a[1] < b[1] end) h = 0 for i, v in ipairs(t) do h = (h * 31 + v[2]) % 1000000007 end
  eq(h, 829515039) assert(err(table.sort, {}, 5):find('function expected, got number', 1, true))
end

-- require: whole names, a BOM, a first line with '#', errors with the place of the call, './' first
do
  local d = file.currentdir() .. '/n4mods' lfs.mkdir(d) local function w(n, s) file.writes(d .. '/' .. n, s) end
  w('abs.lua', 'return { ... }') w('bom.lua', '\xEF\xBB\xBFreturn "bom"') w('sb.lua', '#!/usr/bin/lua\nreturn debug.getinfo(1, "l").currentline') w('bad.lua', '\nerror "boom"') w('tab.lua', 'error { code = 5 }')
  if not d:find('.', 1, true) then eq(require(d .. '/abs')[1], d .. '/abs') end assert(package.path:find('^%./%?%.lua;')) local old = package.path package.path = d .. '/?.lua'
  eq(require 'bom', 'bom') eq(require 'sb', 2) local e = err(function() require 'bad' end) assert(e:find('^%[string.-%]:%d+: .*bad%.lua:2: boom$'), e) eq(err(require, 'tab').code, 5)
  package.path = nil eq(err(require, 'zzz'), "'package.path' must be a string") package.path = 5 assert(err(require, 'zzz'):find("no file '5'", 1, true)) package.path = old
  eq(err(package.searchpath), "bad argument #1 to 'package.searchpath' (string expected, got no value)") eq(select(2, package.searchpath('a.b', '/x/?.lua')), "\n\tno file '/x/a/b.lua'") eq(select(2, package.searchpath('a-b.c', '/x/?', '-', '+')), "\n\tno file '/x/a+b.c'")
  for _, n in ipairs { 'abs', 'bom', 'sb', 'bad', 'tab' } do os.remove(d .. '/' .. n .. '.lua') end lfs.rmdir(d)
end

-- the message handler of xpcall sees the stack of plain Lua
do
  local tb = select(2, xpcall(function() error 'here' end, debug.traceback)) assert(tb:find("here\nstack traceback:\n\t[C]: in function 'error'\n", 1, true), tb)
  tb = select(2, xpcall(function() local x = nil return x.y end, debug.traceback)) assert(tb:find('stack traceback:\n\t[string', 1, true), tb)
  eq(select(2, xpcall(function() error 'x' end, function() return debug.getinfo(2, 'n').name end)), 'error')
end

-- forms
do
  local u, d = http.table_to_form_urlencoded, http.form_urlencoded_to_table
  eq(u { a = 1.0 }, 'a=1') eq(u { a = '1.0' }, 'a=1.0') eq(u { a = '7\n' }, 'a=7%0A') eq(u { a = 1 / 3 }, 'a=0.3333333333333333') eq(u { a = 1e20 }, 'a=1e%2B20') eq(u { a = { [1] = 1, [3] = 3 } }, 'a%5B0%5D=1') eq(u { a = { 1, x = 2 } }, 'a%5B1%5D=1&a%5Bx%5D=2') eq(u { a = json.null }, 'a=%3Cnull%3E') eq(u { a = print, b = 1 }, 'b=1')
  eq(d('a[b=1').a.b, '1') eq(d('a=%00b').a, '') eq(d('a[][b]=1&a[][b]=2').a.b, '2') eq(d('a[]=1&a[]=2').a, '2') eq(d('a[1]=x&a[2]=y').a['1'], 'x') eq(d('a[0]=x&a[1]=y').a[1], 'x') eq(http.unescape '%FF', '\xFF') eq(http.unescape '\xFF', '') eq(http.unescape '%41%zz%', 'A%zz%')
end
eq(x509_verify(), true)

-- keys of another task answer an open box; sys.dismiss_alerts closes it (without that a box with no time limit stayed for ever)
do
  local function with(press, f, ...) local w = thread.dispatch(function() sys.msleep(60) press() end) local from = sys.mtime() local r = table.pack(f(...)) thread.kill(w) if sys.mtime() - from > 2000 then error('nobody closed it', 2) end for i = 1, r.n do r[i] = (math.type(r[i]) or '') .. tostring(r[i]) end return table.concat(r, '|') end
  local function K(k, n) return function() for _ = 1, n or 1 do key.press(k) sys.msleep(20) end sys.msleep(300) sys.dismiss_alerts() end end local N = 'nobody answers'
  for i = 1, 3 do eq(with(K 'RETURN', sys.alert, N, 5, 't', table.unpack({ 'A', 'B', 'C' }, 1, i)), 'integer0', 'return ' .. i) end eq(with(K 'ESCAPE', sys.alert, N, 5, 't', 'A', 'B'), 'integer1') eq(with(K 'ESCAPE', sys.alert, N, 5, 't', 'A'), 'float3.0') eq(with(K 'ESCAPE', sys.alert, N, 5, 't', 'A', 'B', 'C'), 'float3.0')
  eq(with(K 'RETURN', sys.input_box, 't', N, 'h', 'dflt', 'OK', 'No'), 'dflt|integer0') eq(with(K 'ESCAPE', sys.input_box, 't', N, 'h', 'dflt', 'OK', 'No'), 'dflt|integer1') eq(with(K 'RETURN', sys.input_box, 't', N, { 'h1', 'h2' }, { 'x', 'y' }, 'OK', 'No'), '||float3.0') eq(with(K('RETURN', 2), sys.input_box, 't', N, { 'h1', 'h2' }, { 'x', 'y' }, 'OK', 'No'), 'x|y|integer0')
end
print 'OBSERVED N4NET OK'
