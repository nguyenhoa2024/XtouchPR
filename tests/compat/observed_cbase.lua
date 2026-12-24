-- Libraries that need no screen: answers of the original (Lua 5.3, version 1.3.8) seen on one phone with the same script in both apps, 23 Dec 2026.
local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok, 'no error') return tostring(e) end
local function eq(a, b, m) if a ~= b or math.type(a) ~= math.type(b) then error((m and m .. ': ' or '') .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function hex(s) return s and (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
local function keys(t) local o = {} for k in pairs(t) do o[#o + 1] = tostring(k) end return table.concat(o, ' ') end

-- ---------- math.random: the numbers of the system's random() ----------
math.randomseed(42) eq(math.random(1, 1000000), 33470) eq(math.random(1, 1000000), 329965) eq(('%.14g'):format(math.random()), '0.69063570396975') eq(math.random(0, 1), 0) eq(math.random(-5, 5), -3) eq(math.random(1 << 40), 275019140097)
for seed, want in pairs { [0] = 268992, [-1] = 118709, [2^31] = 622469, [2^32 + 5] = 274746, [2^53] = 268992, [1.9] = 840188, [-7.2] = 471993, [1e10] = 677768, [1e300] = 118709, [-1e300] = 268992, [1/0] = 118709, ['12'] = 785601, ['0x10'] = 215438 } do math.randomseed(seed) eq(math.random(1, 1000000), want, 'seed ' .. seed) end math.randomseed(0/0) eq(math.random(1000000), 268992)
math.randomseed(3) eq(math.random(1, 2^31), 1205554747) eq(math.random(1, 2^31), 483147986) math.randomseed(7) eq(string.random('abcdefghijklmnopqrstuvwxyz', 20), 'mwpfanzapbnctvxefuub') eq(math.random(100), 44) eq(math.random(5, 9), 5)
assert(err(math.random, 0):find("bad argument #1 to 'math.random' (interval is empty)", 1, true) and err(math.random, math.mininteger, math.maxinteger):find('interval too large', 1, true))

-- ---------- patterns: an empty match right after a match counts ----------
local function g(...) local s, n = string.gsub(...) return s .. ':' .. n end
eq(g('hello world', '%w*', 'x'), 'xx xx:4') eq(g('abc', '%w*', 'x'), 'xx:2') eq(g('a,b', '[^,]*', '<%0>'), '<a><>,<b><>:4') eq(g('abc', 'b*', '-'), '-a--c-:4') eq(g('abc', '', '-'), '-a-b-c-:4') eq(g('aaa', '^a', 'b'), 'baa:1') eq(g('aaa', 'a', 'b', 2), 'bba:2')
local function all(s, p) local o = {} for w in s:gmatch(p) do o[#o + 1] = w end return #o .. ':' .. table.concat(o, '|') end
eq(all('ab cd,,e', '[^, ]*'), '7:ab||cd|||e|') eq(all('a\n\nb\n', '([^\n]*)\n?'), '4:a||b|') eq(all('a,,b,', '([^,]*),?'), '4:a||b|') eq(all('abc', '()'), '4:1|2|3|4') eq(all('k=v, x=y', '%w+=%w+'), '2:k=v|x=y')
assert(err(string.gsub, 'a', 'a'):find("(string/function/table expected)", 1, true))

-- ---------- tables: '#' with holes, pairs with number keys ----------
eq(#{ 1, nil, 3 }, 3) eq(#{ 1, nil, 3, nil }, 1) eq(#{ nil, nil, 3, nil }, 0) eq(#{ 1, 2, 3, 4, 5, 6, 7, 8, nil, 10, 11, nil }, 8) eq(#{ 1, 2, 3, 4, 5, 6, 7, 8, nil, 10, 11, 12, 13, 14, 15, 16, 17 }, 8) eq(#{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, nil, 19, nil, 21, nil, 23, nil, 25 }, 19)
do local a = { 1, 2, 3, 4, 5 } a[5] = nil a[3] = nil eq(#a, 2) local o = {} for n = 1, 20 do local b = {} for i = 1, n do b[i] = i end b[n // 2 + 1] = nil o[#o + 1] = #b b[n] = nil o[#o + 1] = #b end eq(table.concat(o, ','):sub(1, 75), '0,0,1,1,1,1,4,2,5,4,3,3,3,3,8,7,9,8,10,9,11,10,12,11,13,12,7,7,7,7,16,15,17') end
do -- own generator of numbers: the same tables in both
  local seed = 1 local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648 return seed // 65536 % n + 1 end
  local function holes() local o = {} for _ = 1, 25 do local n, a = rnd(40), {} for i = 1, n do a[i] = i end for _ = 1, rnd(6) do a[rnd(n)] = nil end o[#o + 1] = #a if rnd(2) == 1 then a[#a + 1] = 1 o[#o + 1] = #a end if rnd(3) == 1 then a[#a] = nil o[#o + 1] = #a end end return table.concat(o, ',') end
  local r = {} for i = 1, 12 do r[i] = holes():sub(1, 90) end
  eq(r[2], '27,28,27,9,10,16,17,1,3,2,30,31,31,32,0,1,31,34,0,29,28,23,32,33,32,30,29,13,8,5,21,23,22,') eq(r[11], '3,7,6,12,13,29,30,29,33,34,34,35,31,34,34,32,15,8,9,10,11,22,21,32,33,34,0,0,20,19,33,34,3')
  r = {} for i = 1, 8 do local o = {} for _ = 1, 25 do local a = {} for _ = 1, rnd(30) do a[rnd(24)] = 1 end o[#o + 1] = #a end r[i] = table.concat(o, ',') end
  eq(r[1], '24,0,24,12,8,11,0,1,0,24,1,0,24,0,0,0,3,2,0,24,0,0,0,7,23') eq(r[8], '0,21,1,0,0,1,1,6,0,0,0,0,0,8,0,1,1,24,1,0,0,0,0,1,1')
  local o = {} for _ = 1, 6 do local a = {} for _ = 1, rnd(9) do a[rnd(100)] = 1 end o[#o + 1] = keys(a) end eq(table.concat(o, ' / '):sub(1, 85), '2 51 36 56 74 58 84 94 63 / 72 82 71 / 38 75 / 8 65 19 60 51 31 / 21 27 47 / 57 74 13')
end
eq(keys { [10] = 1, [20] = 2, [30] = 3, [40] = 4, [5] = 5 }, '40 10 20 5 30') eq(keys { [1] = 'a', [2] = 'b', [3] = 'c', [4] = 'd' }, '4 1 2 3') eq(keys { [0xffffff] = 1, [0] = 2, [0xff0000] = 3, [0x00ff00] = 4, [0x0000ff] = 5 }, '0 255 65280 16711680 16777215')
do local a = {} for _, v in ipairs { 1001, 20, -5, 1000000, 3, 77, 65536, 1 << 31, 1 << 40, -1 } do a[v] = 1 end eq(keys(a), '65536 3 20 1001 2147483648 -5 1099511627776 77 1000000 -1') end
assert(err(pairs, nil):find("bad argument #1 to 'pairs' (table expected, got nil)", 1, true) and err(ipairs, nil):find("bad argument #1 to 'ipairs' (table expected, got nil)", 1, true) and err(ipairs):find('got no value', 1, true) and err(ipairs, 'abc'):find('table expected, got string', 1, true) and err(table.unpack, nil):find('table expected, got nil', 1, true))
do local n = 0 for _ in ipairs(setmetatable({}, { __ipairs = function() return function(_, i) i = (i or 0) + 1 if i < 4 then return i end end end })) do n = n + 1 end eq(n, 3) end
assert(err(table.remove, { 1 }, 5):find("bad argument #1 to 'table.remove' (position out of bounds)", 1, true) and err(table.deep_copy):find("bad argument #1 to 'table.deep_copy' (table expected, got no value)", 1, true))

-- ---------- errors ----------
do local ok, e = pcall(function() error(404) end) assert(e:match('^.-:%d+: 404$')) ok, e = pcall(function() error(404, 0) end) eq(e, 404) ok, e = pcall(error, 5) eq(e, '5') end
eq(select(2, load('break')), '[string "break"]:1: <break> at line 1 not inside a loop')
do -- the function is named as the line names it
  local function at(f) return (err(f):gsub('^.-:%d+: ', '')) end
  eq(at(function() string.starts_with() end), "bad argument #1(src) to field 'starts_with' (string expected, got no value)") eq(at(function() local f = string.pad_start f('a', {}) end), "bad argument #2(length) to local 'f' (integer expected, got table)") eq(at(function() return ('a'):lpad({}) end), "bad argument #2(length) to 'string.pad_start' (integer expected, got table)")
  eq(at(function() string.md5() end), "bad argument #1 to 'md5' (string expected, got no value)") eq(at(function() file.exists() end), "bad argument #1(file_name) to field 'exists' (string expected, got no value)") eq(at(function() file.path.extension() end), "bad argument #1 to 'extension' (string expected, got no value)")
  eq(err(string.compare_version, '1'), "bad argument #2 to 'string.compare_version' (string expected, got no value)") eq(err(string.random, 'a', {}), "bad argument #2(char_count) to 'string.random' (opt.integer expected, got table)") eq(err(string.rpad), "bad argument #1(src) to 'string.pad_end' (string expected, got no value)")
end

-- ---------- string ----------
eq(string.base64('YWJj', true), 'abc') eq(string.base64('YWJj', 1), 'abc') eq(string.base64('abc', false), 'YWJj') eq((' a \0b'):trim(), 'a') eq((' a \0b'):ltrim(), 'a ') eq(('a b\0c'):atrim(), 'ab')
eq(select(2, ('6162zz'):from_hex()), 'invalid hex character `z` at position 5') eq(select(2, ('616g'):from_hex()), 'invalid hex character `g` at position 3') eq(select(2, ('6\xff'):from_hex()), 'invalid hex character `\\xff` at position 1') eq(('61\0zz'):from_hex(), 'a')
if not select(2, string.aes128_encrypt('hello', 'k')) then local K = '0123456789abcdefghijklmnopqrstuvwxyzABCD' local function e(n) return hex(string.aes128_encrypt('hello', K:sub(1, n))) end local function d(n) return hex(string.aes128_decrypt(('x'):rep(n), K:sub(1, 16))) end
  eq(e(1), 'd44d4d57b0b76337335a957eb45a0def') eq(e(16), '674c7ef38e78cabd9cec9c125823a639') eq(e(17), 'e2c882d384b05f34f72aa755afffc5b8') eq(e(24), 'f867ede298d667901ee15d12d7745e48') eq(e(25), '8fcff4635420bf3ffc62f37b951de8cc') eq(e(32), '877aea6460dadc9c08ceb2262454da68') eq(e(40), e(32))
  eq(d(0), '') eq(d(1), '00') eq(d(16), '2e967d217bb720261646695a4a4b1669') eq(d(17), '2e967d217bb720261646695a4a4b166900') eq(string.aes128(string.aes128('hello', 'k'), 'k', true), 'hello')
  for c, p in pairs { ['746eb85c2d56df73bb3991fd3e061f60'] = '41414141414141414141414141410502', ['377222e061a924c591cd9c27ea163ed4'] = '', ['a78d09cebb1f2c1403b9ffe276e833f4'] = '4141414141414141414141414141' } do eq(hex(string.aes128_decrypt(c:from_hex(), K:sub(1, 16))), p) end end
do local text = {} for i = 1, 400 do text[i] = ('line %d of the text;'):format(i * 7919 % 1000) end text = table.concat(text) local d = string.deflate(text) if d then assert(string.inflate(d) == text and string.inflate(d:sub(1, 200)))
  for _, bad in ipairs { 'garbage', '\1\5\0\0\0hello', d:sub(1, 299) .. string.char(d:byte(300) ~ 255) .. d:sub(301) } do local a, e = string.inflate(bad) assert(a == nil and e == 'inflate failed') end end end
eq(('%05d|%+.3d|% d|%-----d'):format(7, 5, 7, 1), '00007|+005| 7|1') eq(('%.3s|%-6s|'):format('a\0bcd', 'a\0b'), 'a|a     |') assert(err(string.format, '%------d', 1):find('repeated flags', 1, true) and err(string.format, '%100d', 1):find('width or precision too long', 1, true)) assert(pcall(string.format, '%05s', 'a'))

-- ---------- table.load_string, table.deep_dump ----------
do local L = table.load_string eq(L('{a = print}').a, print) eq(L('{os}')[1], os) eq(L('{json.null}')[1], json.null) eq(L('{tostring(1)}')[1], '1') eq(L(5), 5) eq(select('#', L('{1}, {2}')), 2) eq(select('#', L('')), 0) eq(L('\xef\xbb\xbf{1}')[1], 1) eq(select(2, L('{math.pi}')), "[string \"table.load_string\"]:1: attempt to index a nil value (global 'math')") eq(select(2, L('{print(1)}')), "[string \"table.load_string\"]:1: attempt to call a nil value (global 'print')")
  eq(L('{function() return print end}')[1](), print) CBX = 7 eq(L('{CBX}')[1], 7) CBX = nil assert(err(L):find("bad argument #1 to 'table.load_string' (string expected, got no value)", 1, true)) end
do local function d(v) return (table.deep_dump({ v }):match('%[1%] = (.*),\n}\n$')) end eq(d(1/3), '0.33333333333333') eq(d(1/0), '1/0') eq(d(-1/0), '-1/0') eq(d(2^53), '9.007199254741e+15') eq(d('\xffz'), '"\\xff\\x7a"') eq(d(json.null), 'json.null') eq(d('ạ'), '"ạ"') end

-- ---------- os, io, json ----------
do local t = { year = 2024, month = 14, day = 35, hour = 0 } os.time(t) assert(t.month == 14 and t.day == 35 and t.wday == nil) eq(os.time(os.date('*t', -1)), nil) eq(os.date('!%Y', 2^60), nil) assert(err(os.time, { year = 'x', month = 1, day = 1 }):find("field 'year' missing in date table", 1, true)) eq(os.date('!%H', os.time { year = 2024, month = 1, day = 1, hour = 'x' } - os.time { year = 2024, month = 1, day = 1, hour = 0 }), '12') end
do local f = assert(io.tmpfile()) assert(f:getfd() > 2 and f:getpid() == 0 and f:setnonblock(true) == 0) f:close() eq(f:getfd(), -1) eq(io.stdout:getfd(), 1) end
assert(require('cjson').new().decode_array_with_array_mt() == true and require('cjson').encode(require('cjson').decode('{"a":[]}')) == '{"a":[]}')

-- ---------- plist ----------
do local function d(t) return plist.dump(t) and plist.dump(t):gsub('^.-<plist version="1.0">\n', ''):gsub('</plist>\n$', '') end
  assert(plist.dump({}):find('<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n', 1, true)) eq(d {}, '<dict/>\n') eq(d { 1, 2 }, '<array>\n\t<integer>1</integer>\n\t<integer>2</integer>\n</array>\n') eq(d { 1, nil, 3 }, d { 1, 3 }) eq(d { [5] = 1 }, '<array/>\n') eq(d { 1, a = 2 }, '<dict>\n\t<key>1</key>\n\t<integer>1</integer>\n\t<key>a</key>\n\t<integer>2</integer>\n</dict>\n') eq(d { [1.5] = 1 }, '<dict>\n\t<key>1.5</key>\n\t<integer>1</integer>\n</dict>\n') eq(d { [true] = 1 }, '<dict>\n\t<key>1</key>\n\t<integer>1</integer>\n</dict>\n')
  eq(d { function() end }, '<array/>\n') eq(d { 3.0, 2.5 }, '<array>\n\t<integer>3</integer>\n\t<real>2.5</real>\n</array>\n') eq(d { '\xff' }, '<array>\n\t<data>\n\t/w==\n\t</data>\n</array>\n') eq(d { a = 'Date<|:|>2024-01-02T03:04:05.000Z' }, '<dict>\n\t<key>a</key>\n\t<date>2024-01-02T03:04:05Z</date>\n</dict>\n') eq(plist.dump { json.null }, nil)
  local x = plist.load('<plist version="1.0"><dict><key>d</key><date>2024-01-02T03:04:05Z</date><key>e</key><data>YWJj</data></dict></plist>') eq(x.d, 'Date<|:|>2024-01-02T03:04:05.000Z') eq(x.e, 'abc') eq(plist.load(plist.dump(x, 'binary')).d, x.d) eq(plist.load('a = b;').a, 'b')
  eq(err(plist.dump, 'x'), "bad argument #1 to 'plist.dump' (table expected, got string)") assert(err(plist.dump, {}, 'zz'):find("bad argument #2 to 'plist.dump' (invalid option 'zz')", 1, true)) end

-- ---------- utils: dates, one-time codes, UUID ----------
do local u, S = utils, 'JBSWY3DPEHPK3PXP' local v, e = u.date_from_rfc3339('2024-01-02') assert(v == nil and e == 'Invalid RFC 3339 date') v, e = u.date_from_rfc1123('x') assert(v == nil and e == 'Invalid RFC 1123 date') eq(u.date_from_rfc3339('2024-01-02T03:04:05.123456Z'), 1704164645.123) eq(u.date_from_rfc3339('2024-1-2T03:04:05Z'), 1704164645.0) eq(u.date_to_rfc3339(1e20), '')
  eq(err(u.date_to_rfc3339, 'x'), "bad argument #1 to 'utils.date_to_rfc3339' (number expected, got string)") eq(err(u.date_to_format, 'yyyy', {}), "bad argument #2 to 'utils.date_to_format' (number expected, got table)")
  local H = 'otpauth://hotp/ObsCbase?counter=3&secret=' .. S eq(u.hotp_next(H), '996554') eq(u.hotp_next(H), '602287') eq(u.hotp_next(H .. '&x=1'), '996554') eq(u.hotp_counter(7, H), '449891') eq(u.hotp_next(H), '143627') eq(u.hotp_counter(-1, H), '282760') eq(u.hotp_counter('3', H), '143627') eq(u.hotp_counter(3, H, 'GEZDGNBVGY3TQOJQ'), '626604')
  for q, w in pairs { ['digits=7'] = '8768897', ['digits=1'] = '7', ['digits=10'] = '0938768897', ['digits=11'] = '768897', ['digits=x'] = '768897', ['algorithm=MD5'] = '768897' } do eq(u.hotp_counter(5, 'otpauth://hotp/x?' .. q .. '&secret=' .. S), w, q) end eq(u.totp_next(59, 'otpauth://totp/x?period=0&secret=' .. S), '996554') eq(u.totp_next(59, 'otpauth://totp/x?period=60&secret=' .. S), '282760')
  v, e = u.hotp_next('x') assert(v == nil and e == 'invalid otpauth hotp url') eq(select(2, u.totp_next(1, 'otpauth://totp/x')), 'missing secret') eq(select(2, u.totp_next(1, 'otpauth://totp/x?secret=1')), 'invalid base32 secret') assert(err(u.totp_next, 59.9, 'x'):find('number has no integer representation', 1, true)) local id = u.gen_uuid() assert(#id == 36 and id == id:upper()) end

-- ---------- file.path ----------
do local p = file.path eq(p.resolve_symlinks('/tmp/no/such'), '/tmp/no/such') eq(p.normalize('/private/etc/no-such'), '/private/etc/no-such') if lfs.attributes('/private/etc/hosts', 'mode') then eq(p.normalize('/private/etc/hosts'), '/etc/hosts') eq(p.resolve_symlinks('/etc'), '/etc') eq(p.resolve_symlinks('/tmp'), '/var/tmp') end end

-- ---------- second round, version 0.12 on the phone ----------
do local function at(f) return (err(f):gsub('^.-:%d+: ', '')) end
  -- missing arguments are "no value"; numbers are no file names; C functions of modules carry their names
  eq(err(utils.date_to_format), "bad argument #1 to 'utils.date_to_format' (string expected, got no value)") eq(err(utils.hotp_counter, 0), "bad argument #2 to 'utils.hotp_counter' (string expected, got no value)") eq(at(function() utils.totp_next() end), "bad argument #1 to 'totp_next' (number expected, got no value)") eq(err(plist.load), "bad argument #1 to 'plist.load' (string expected, got no value)")
  eq(err(file.reads, 5), "bad argument #1(file_name) to 'file.reads' (string expected, got number)") eq(err(file.attrs, 5), "bad argument #1(path) to 'file.attrs' (string expected, got number)") eq(at(function() file.is_dir(5) end), "bad argument #1(path) to field 'is_dir' (string expected, got number)") eq(select(2, file.list(5)), "cannot obtain information from file '5': No such file or directory")
  eq(err(file.find), "bad argument #1pattern to 'file.find' (string.table expected, got no value)") eq(err(lfs.attributes), "bad argument #1 to 'lfs.attributes' (string expected, got no value)") eq(err(bit32.band, 'x'), "bad argument #1 to 'bit32.band' (number expected, got string)") eq(err(coroutine.create), "bad argument #1 to 'coroutine.create' (function expected, got no value)")
  eq(err(table.load_string), "bad argument #1 to 'table.load_string' (string expected, got no value)") eq(at(function() table.load_string() end), "bad argument #1 to field 'load_string' (string expected, got no value)") eq(err(table.deep_dump, 5), "bad argument #1 to 'table.deep_dump' (table expected, got integer)") eq(err(json.encode), "bad argument #1 to 'jsonEncode' (expected 1 argument)") eq(err(string.format, '%q', {}), "bad argument #2 to 'string.format' (string expected, got table)")
  eq(err(string.pack, 'c1', 'ab'), "bad argument #2 to 'string.pack' (wrong length)") eq(at(function() local f = io.stdout f() end), "attempt to call a userdata value (local 'f')") end
eq(select('#', table.load_string('nil')), 0) eq(select('#', table.load_string('1, nil')), 1) eq(select('#', table.load_string('nil, 1')), 2) eq(select(2, file.get_lines('/')), 'Not a file') eq(string.md5, md5String)
do local a = file.find { '/', 'etc', { '^passwd$' } } eq(#a, 1) eq(a[1], '/etc/passwd') eq(#file.find { '/etc', function(n) return n == 'passwd' end }, 1) eq(#file.find { '/etc/pass', 'wd' }, 0) eq(#file.find { '/etc', {} }, 0) eq(#file.find {}, 0) end
do local u = utils local function r1(s) return (u.date_from_rfc1123(s)) end local function r3(s) return (u.date_from_rfc3339(s)) end
  eq(r1('thu, 01 jan 1970 00:00:00 GMT'), 0.0) eq(r1('Fri, 01 Jan 1970 0:0:0 GMT'), 0.0) eq(r1('Thu, 1 January 1970 00:00:00 GMT'), 0.0) eq(r1('Thu, 01 Jan 70 00:00:00 GMT'), -59958316800.0) for _, s in ipairs { 'Thu, 01 Jan 1970 00:00:00 gmt', 'Thu,01 Jan 1970 00:00:00 GMT', '01 Jan 1970 00:00:00 GMT', 'Thu, 01 Jan 1970 00:00 GMT', 'Thu, 01 Jan 1970 00:00:00 UTC', 'Thu, 01 Jan 1970 00:00:00 +0000', 'Thu, 31 Feb 2024 00:00:00 GMT' } do eq(r1(s), nil, s) end
  eq(r3('2024-01-02T03:04:05+07'), 1704139445.0) eq(r3('2024-01-02T3:4:5Z'), 1704164645.0) eq(r3('24-01-02T03:04:05Z'), -61409912155.0) eq(r3('0099-01-02T03:04:05Z'), -59043070555.0) for _, s in ipairs { '2024-01-02T03:04:60Z', '2024-01-02T03:04:05.Z', '2024-01-02 03:04:05Z', '2024-01-02t03:04:05Z', '2024-01-02T24:00:00Z' } do eq(r3(s), nil, s) end
  for t, w in pairs { [-62135596801] = '0001-01-02T23:59:59.000Z|Sun, 02 Jan 0001 23:59:59 GMT', [-12219292801] = '1582-10-04T23:59:59.000Z|Thu, 04 Oct 1582 23:59:59 GMT', [-12219292800] = '1582-10-15T00:00:00.000Z|Fri, 15 Oct 1582 00:00:00 GMT', [253402300800] = '10000-01-01T00:00:00.000Z|Sat, 01 Jan 10000 00:00:00 GMT', [-1e11] = '1200-02-26T14:13:20.000Z|Thu, 26 Feb 1200 14:13:20 GMT' } do eq(u.date_to_rfc3339(t) .. '|' .. u.date_to_rfc1123(t), w) end
  local T = 'otpauth://totp/a?secret=JBSWY3DPEHPK3PXP' eq(u.totp_next(-60, T), u.totp_next(-1, T)) eq(u.date_from_format('', ''), os.time { year = 2000, month = 1, day = 1, hour = 0 } + 0.0) end
do local h = function() end local a, b, c = debug.gethook() assert(a == nil and b == '' and c == 0) local f = io.tmpfile() eq(debug.setuservalue(f, { 7 }), f) eq(debug.getuservalue(f)[1], 7) eq(getmetatable(f).__index, getmetatable(f)) f:close() eq(select('#', os.setenv('CB_T', '1')), 0) os.setenv('CB_T', '2', false) eq(os.getenv('CB_T'), '2') assert(not pcall(os.setenv, 'CB_T', nil)) eq(os.getenv('CB_T'), '2') end
eq(utf8.charpattern, '[\0-\x7F\xC2-\xF4][\x80-\xBF]*') assert(err(utf8.char, 0x110000):find('value out of range', 1, true)) eq(os.date('!%Y\0x', 0), '1970') eq(('ab'):to_hex('\0', ''), '6162')
do local ev = require 'ev' eq(ev.READ, 1.0) eq((ev.version()), 4.0) eq(select(2, pcall(ev.Timer.new)), "bad argument #2 to 'new' (number expected, got no value)") local P = require 'posix' eq(P.getuid(), sys.getuid()) end
