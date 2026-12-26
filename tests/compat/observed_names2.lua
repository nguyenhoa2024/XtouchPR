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
