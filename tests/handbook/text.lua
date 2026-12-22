-- string.* và table.* theo handbook: ví dụ của từng trang + trường hợp biên.
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
eq(string.starts_with('Hello, XXTouch', 'Hello'), true) eq(string.starts_with('Hello, XXTouch', 'ello', 2), true) eq(string.starts_with('Hello', 'ello'), false) eq(string.starts_with('ab', 'abc'), false) eq(string.starts_with('abc', 'c', -1), false)      -- as the original: a position below 1 is 1
eq(string.ends_with('Hello, XXTouch', 'XXTouch'), true) eq(string.ends_with('Hello, XXTouch', 'ello', 5), true) eq(string.ends_with('Hello', 'ell'), false) eq(string.ends_with('x', ''), true) eq(string.ends_with('Hello', 'o', 0), false)
eq(string.to_hex('一些数据'), 'e4b880e4ba9be695b0e68dae') eq((string.to_hex('一些数据'):gsub('(..)', '\\x%1')), '\\xe4\\xb8\\x80\\xe4\\xba\\x9b\\xe6\\x95\\xb0\\xe6\\x8d\\xae')
eq(string.to_hex('AB', '\\x'), '\\x41\\x42') eq(string.to_hex('AB', '0x', ','), '0x41,0x42,') eq(string.to_hex('AB', '%1', '%'), '%141%%142%') eq(('\0\255'):to_hex(), '00ff')
eq(string.from_hex('e4b880e4ba9be695b0e68dae'), '一些数据') eq(string.from_hex('zz'), nil) eq(string.from_hex('abc'), nil) eq(string.from_hex(''), '')
eq(#string.random('abc'), 6) local r = string.random('qwertyuiopasdfghjklzxcvbnm', 20, 1) assert(#r == 20 and r:match('^%l+$')) r = string.random('一二三四五六七八九十', 20, 3) eq(#r, 60) eq(utf8.len(r), 20) for _, c in utf8.codes(r) do assert(('一二三四五六七八九十'):find(utf8.char(c), 1, true)) end
assert(not pcall(string.random, '', 5)) eq(string.random('ab', 0), '') eq(string.random('a', 3), 'aaa') assert(not pcall(string.random, 'ab', 1e12) and not pcall(string.random, 'ab', 2, 0))
for _, c in ipairs { { '', '', 0 }, { '1', '', 1 }, { '', '1', -1 }, { '1', '1', 0 }, { '1.0', '1', 0 }, { '1', '1.0', 0 }, { '1.', '1', 0 }, { '1.', '1.0', 0 }, { '1.1', '1.0', 1 }, { '1.0', '1.1', -1 }, { '1.1', '1.10', -1 }, { '1.2', '1.11', -1 }, { '1.1', '1.1.1', -1 },
  { '1.2', '1.1.1', 1 }, { '1.0', '0.99999', 1 }, { '1.10.1', '1.10', 1 }, { '1.2-4', '1.2-3', 1 }, { '1.2-3', '1.2.3', 0 }, { '1.2-4', '1.2.3.0', 1 }, { '1.2-4', '1.2.3.10', 1 }, { '1.2-4', '1.2.30.10', -1 }, { '1.2-3', '1.2.4', -1 }, { '2.2', '1.2', 1 }, { '2.2', '10.2', -1 },
  { '2..2', '2.2', 0 }, { '2.2.x.3', '2.2', 0 }, { 'x', '', 0 }, { '1.5', '1.005', 0 }, { '1.0', '1 0', 0 }, { '1.99999999999999999999998', '1.99999999999999999999999', -1 }, { '1.100000000000000000000', '1.99999999999999999999', 1 } } do eq(string.compare_version(c[1], c[2]), c[3]) end
eq(string.md5('XXTouch 真棒'), '4921dbf380df452fa959dc47cef30e4b') eq(string.sha1('XXTouch 真棒'), 'a959c48d904c1075c7ddfdb1fda49effb2142493')
eq(string.from_gbk and #tostring(string.from_gbk), #tostring(string.from_gbk))
-- table.deep_dump / load_string
local t = table.load_string [[ {
    a = 1,
    b = 2,
    c = 3,
} ]]
eq(t.b, 2)
local ran = false os.boom = function() ran = true return 1 end
eq(table.load_string [[ {
    a = os.boom('reboot'), -- không được chạy
} ]], nil) eq(ran, false) os.boom = nil
for _, bad in ipairs { 'x', '{a=b}', '{1+1}', '{print()}', '{', '{"a}', '{1,,2}', 'return {} x', 'function() end', '{[nil]=1}', '{a=1}..""', '{[[x]}', '{0x}', '{1..2}', '{a==1}', '{-"a"}' } do local v, e = table.load_string(bad) assert(v == nil and type(e) == 'string', bad) end
t = assert(table.load_string('return { 1, -2, 0x1F, 1e3, .5, 1.25, "a\\n\\65\\u{4f60}\\z   b", \'q"\', [==[ ]] x]==], true, false; nil, k = {}, ["a b"] = "x", [10] = 5, [-1] = 6, [true] = 7, --[[ chú thích ]] --[=[ ]] ]=] e = 1, -- cuối\n }'))
eq(t[1], 1) eq(t[2], -2) eq(t[3], 31) eq(t[4], 1000.0) eq(t[5], .5) eq(t[6], 1.25) eq(t[7], 'a\nA你b') eq(t[8], 'q"') eq(t[9], ' ]] x') eq(t[10], 5) eq(t[11], false) eq(t[12], nil) eq(next(t.k), nil) eq(t['a b'], 'x') eq(t[-1], 6) eq(t[true], 7) eq(t.e, 1)
local src = { 1, 2, { 'x', y = { z = 'dòng\n"hai"\0\r' } }, [100] = 1.5, [-3] = 'âm', [2.5] = true, ['từ khoá'] = false, inf = math.huge, ninf = -math.huge, min = math.mininteger, max = math.maxinteger, big = 1e100, f = 2.0 }
local function same(a, b) if type(a) ~= 'table' then return a == b and math.type(a) == math.type(b) end for k, v in pairs(a) do if not same(v, b[k]) then return false, k end end for k in pairs(b) do if a[k] == nil then return false, k end end return true end
for _, compact in ipairs { false, true } do local s = table.deep_dump(src, compact) assert(same(src, assert(table.load_string(s))), s) assert(same(src, load(s)()), s) eq(s:find('\n', 1, true) ~= nil, not compact) end
local nan = table.load_string(table.deep_dump { 0 / 0 }) assert(nan[1] ~= nan[1])
-- hàm, userdata, tham chiếu vòng: chỉ để người đọc, đọc lại thành nil
local cyc = { f = string.rep, u = io.stdout, 7, [string.rep] = 1, [']] x'] = 2 } cyc.me = cyc local d = table.deep_dump(cyc) assert(d:find('function') or d:find('table:')) t = assert(table.load_string(d)) eq(t[1], 7) eq(t.me, nil) eq(t.f, nil) eq(t[']] x'], 2)
assert(#table.deep_dump(_G) > 10000) assert(table.load_string(table.deep_dump(_G))) assert(table.load_string(table.deep_dump(_G, true)))
local g = table.deep_copy(_G) assert(g ~= _G and g._G == g and g.string ~= string and g.string.sub == string.sub)
assert(math.frexp(160) == 0.625 and math.ldexp(0.625, 8) == 160.0 and math.log(1000, 10) == 3.0 and select(2, math.modf(20.12)) > 0.11)
