-- Third pass over the names of the newest original (1.3.8-20261225), asked of it on 2026-12-26: been_require, names of its start-up code, metatables of app and key, version texts, no_os_execute.
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local home = os.getenv('HOME') .. '/names2' os.execute('mkdir -p ' .. home .. '/b.xpp') package.path = home .. '/?.lua'
local function w(n, s) file.writes(home .. '/' .. n, s) end

-- been_require: true while the code of a module runs (also after a require inside it), false again after the outermost require, whatever became of it
eq(been_require, false)
w('n2b.lua', 'NB = been_require return {}') w('n2a.lua', "NA = { been_require } require('n2b') NA[2] = been_require require('n2b') NA[3] = been_require return 5") w('n2e.lua', "NE = been_require error('boom')")
eq(require('n2a'), 5) eq(been_require, false) eq(NB, true) for i = 1, 3 do eq(NA[i], true, i) end
for what, f in pairs { again = function() require('n2a') end, loaded = function() require('json') end, failed = function() eq(select(2, pcall(require, 'n2e')):find('boom', 1, true) ~= nil, true) end, missing = function() eq(pcall(require, 'n2zz'), false) end,
  preload = function() package.preload.n2p = function() NP = been_require return 1 end require('n2p') end } do been_require = 'mine' f() eq(been_require, false, what) end
eq(NE, true) eq(NP, true) been_require = 'mine' w('n2d.lua', 'ND = been_require') dofile(home .. '/n2d.lua') eq(ND, 'mine') been_require = false

-- script bundles: a folder with Info.lua
local dir = home .. '/b.xpp' local info, check = f___get_script_bundle_info, f___check_script_bundle
eq(select('#', check()), 2) eq(select('#', check({})), 2) eq(select('#', check(5)), 0) eq(select('#', check(dir)), 0) eq(type(info()), 'string') eq(info(dir), info())
w('b.xpp/Info.lua', "return { BundleName = 'cb', BundlePath = 'mine', f = tostring, e = error, o = os, t = tonumber }") local a, b = check(dir) eq(a, dir) eq(b, 'Info.lua') eq((check(dir .. '/')), dir .. '/')
local t = info(dir) eq(t.BundleName, 'cb') eq(t.BundlePath, dir) eq(t.f, tostring) eq(t.t, tonumber) eq(t.e, nil) eq(t.o, nil) eq(info(dir .. '/').BundlePath, dir .. '/')
w('b.xpp/Info.lua', "return 'txt'") eq(info(dir), 'txt') w('b.xpp/Info.lua', '') eq(info(dir), nil) w('b.xpp/Info.lua', 'return false') eq(info(dir), false) w('b.xpp/Info.lua', '\239\187\191return { x = 1 }') eq(info(dir).x, 1) w('b.xpp/Info.lua', '#!x\nreturn { x = 2 }') eq(info(dir).x, 2)
w('b.xpp/Info.lua', "error('x')") eq(info(dir):find("Info.lua:1: attempt to call a nil value (global 'error')", 1, true) ~= nil, true, info(dir)) w('b.xpp/Info.lua', 'syntax error here') eq(info(dir):find("Info.lua:1: syntax error near 'error'", 1, true) ~= nil, true, info(dir)) eq((check(dir)), dir)
eq(f___is_can_run(), true) eq(f___is_can_run({}), true) eq(sb_ping_json(), nil) eq(select('#', sb_ping_json({}, 1)), 1)

-- metatables
do local m = getmetatable(app) local c = m.__index eq(type(c), 'table') eq(rawequal(c, m), false) eq(rawequal(c.__index, c), true) eq(rawequal(app.__call, m.__call), true) eq(rawget(app, '__call'), nil) eq(app.nothing_here, nil) end
do local m = getmetatable(key) eq(rawequal(m.__index, m), true) eq(rawequal(key.__call, m.__call), true) eq(key.nothing_here, nil) end

-- version texts name the Lua that scripts see
for _, n in ipairs { 'yaml', 'lyaml' } do local ok, m = pcall(require, n) if ok then local v = m.version or m._VERSION eq(v, 'yaml library for ' .. _VERSION .. ' / git', n) end end
do local ok, m = pcall(require, 'alien') if ok then eq(m.version, 'alien library for ' .. _VERSION .. ' / 0.7.1') end end

-- no_os_execute gives unix the lchmod of sys
eq(require('unix').lchmod, nil) require('no_os_execute') eq(rawequal(require('unix').lchmod, sys.lchmod), true)

-- plist.dump / data_convert "openstep": the description Foundation prints; plist.write: true or "binary" = binary, any other text = XML
do local D, C = plist.dump, plist.data_convert local function os_(v) return D(v, 'openstep') end
  eq(os_({}), '{\n}') eq(os_(setmetatable({}, json.array_mt)), '(\n)') eq(os_({ [5] = 1, [10] = 2 }), '(\n)') eq(os_({ 1, a = 2 }), '{\n    1 = 1;\n    a = 2;\n}')
  eq(os_({ a = 1, b = 'x y', c = { 1, 2 }, d = true }), '{\n    a = 1;\n    b = "x y";\n    c =     (\n        1,\n        2\n    );\n    d = 1;\n}')
  eq(os_({ a = { { x = 1 }, {} } }), '{\n    a =     (\n                {\n            x = 1;\n        },\n                {\n        }\n    );\n}')
  for v, want in pairs { abc = 'abc', [''] = '""', a_b = '"a_b"', ['1.5'] = '"1.5"', ['a"b\\'] = '"a\\"b\\\\"', ['a\n\t\v\f\a\bb'] = '"a\\n\\t\\v\\f\\a\\bb"', ['a\rb'] = '"a\rb"', ['a\1b'] = '"a\1b"', ['é😀'] = '"\\U00e9\\Ud83d\\Ude00"', ['ab\0cd'] = '"abcd"', ['\255\254\1'] = '{length = 3, bytes = 0xfffe01}' } do eq(os_({ v }), '(\n    ' .. want .. '\n)', v) end
  for _, c in ipairs { { -5, '"-5"' }, { 0.1 + 0.2, '"0.3"' }, { 1e20, '"1e+20"' }, { 1e-7, '"1e-07"' }, { 3.0, '3' }, { 1 / 0, 'inf' }, { -1 / 0, '"-inf"' }, { 0 / 0, 'nan' }, { false, '0' }, { json.null, '"<null>"' }, { 1.7976931348623157e308, '"1.797693134862316e+308"' }, { 'Date<|:|>2024-01-02T03:04:05.250Z', '"2024-01-02 03:04:05 +0000"' } } do eq(os_({ c[1] }), '(\n    ' .. c[2] .. '\n)', c[2]) end
  eq(os_({ ('\255\1\2\3\4\5\6\7\8\9'):rep(3):sub(1, 25) }), '(\n    {length = 25, bytes = 0xff010203 04050607 0809ff01 02030405 ... 070809ff 01020304 }\n)') eq(os_({ ('\255\1\2\3\4\5\6\7\8\9'):rep(3):sub(1, 24) }), '(\n    {length = 24, bytes = 0xff010203040506070809ff010203040506070809ff010203}\n)')
  eq(os_({ [''] = 3, ['a b'] = 1, B = 5, a = 6, ['10'] = 7, ['9'] = 8, ['k\0m'] = 1, [1.5] = 2, f = tostring, u = io.stdout }), '{\n    "" = 3;\n    "1.5" = 2;\n    10 = 7;\n    9 = 8;\n    B = 5;\n    a = 6;\n    "a b" = 1;\n    "km" = 1;\n}')
  eq(plist.load(os_({ a = 'é😀', b = 'q\tz' })).a, 'é😀') local function px(x) return C('<?xml version="1.0"?><plist version="1.0">' .. x .. '</plist>', 'openstep') end eq(px('<string>a b</string>'), 'a b') eq(px('<integer>5</integer>'), '5') eq(px('<data>/w==</data>'), '{length = 1, bytes = 0xff}')
  for _, f in ipairs { 'OpenStep', 'Binary', 'Xml', '', 'text' } do for n, g in pairs { dump = function() return D({ a = 1 }, f) end, data_convert = function() return C(D({ a = 1 }), f) end } do local ok, e = pcall(g) eq(ok, false, f) eq(e:find(("bad argument #2 to 'plist.%s' (invalid option '%s')"):format(n, f), 1, true) ~= nil, true, e) end end eq(D({ a = 1 }, 'XML'), D({ a = 1 }))
  local p = home .. '/w.plist' local function kind(...) eq(plist.write(p, { a = 1 }, ...), true) return file.reads(p):sub(1, 6) end eq(kind(), '<?xml ') eq(kind(true), 'bplist') eq(kind('binary'), 'bplist') for _, f in ipairs { false, 'BINARY', 'openstep', 'zz', 5, 'xml' } do eq(kind(f), '<?xml ', f) end
  local ok, e = pcall(plist.write, p, { a = 1 }, {}) eq(ok, false) eq(e:find("bad argument #3(with_binary|format) to 'plist.write' (opt.boolean.string expected, got table)", 1, true) ~= nil, true, e)
end

-- os.restart with something that cannot run: false and one text, whatever is wrong with it
w('r.txt', 'x') w('r.lua', 'syntax error here') for _, n in ipairs { 'none.lua', 'r.txt', 'r.lua', 'b.xppx' } do local ok, e = os.restart(home .. '/' .. n) eq(ok, false, n) eq(e, 'error in `os.restart`: `Script damaged`(' .. home .. '/' .. n .. ')') end
do local ok, e = pcall(os.restart, {}) eq(ok, false) eq(e:find("bad argument #1(filename) to 'os.restart' (opt.string expected, got table)", 1, true) ~= nil, true, e) end
