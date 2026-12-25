-- Second pass over the names of the newest original (1.3.8-20261225): what the first comparison of global names could not see. Asked of it on 2026-12-25 (iPhone 6s, iOS 15.8.5, not jailbroken).
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end

-- package.preload: the original lists key, ui_element, xui_dialog, gamepad and mouse there as functions; require gives the table that package.loaded holds
for _, n in ipairs { 'key', 'ui_element', 'xui_dialog', 'gamepad', 'mouse' } do eq(type(package.preload[n]), 'function', 'preload ' .. n) eq(type(package.loaded[n]), 'table', 'loaded ' .. n) eq(rawequal(require(n), package.loaded[n]), true, 'require ' .. n) eq(rawequal(package.preload[n](n), package.loaded[n]), true, 'loader ' .. n) end
eq(rawequal(require('key'), key), true) eq(rawequal(require('xui_dialog'), dialog), true)
-- the twelve names with a dot: entries of package.preload under the whole name (package.preload['cjson.safe'], not package.preload.cjson.safe). spawn.posix and ssl.* belong to parts this test program
-- is built without; on the phone XtouchPR 0.40 has all twelve (looked up there on 2026-12-25).
for _, n in ipairs { 'cjson.safe', 'curl.safe', 'lcurl.safe', 'mime.core', 'socket.core', 'socket.serial', 'socket.unix' } do eq(type(package.preload[n]), 'function', 'preload ' .. n) end
for _, n in ipairs { 'spawn.posix', 'ssl.config', 'ssl.context', 'ssl.core', 'ssl.x509' } do local t = type(package.preload[n]) eq(t == 'function' or t == 'nil', true, 'preload ' .. n) end
eq(type(require('cjson.safe').decode), 'function')

-- sz.system: a table of its own that holds every name of sys with the same function (81 of 81 in the original), and btmac, localwifiaddr, osversion besides
do local sz = require('sz') eq(rawequal(sz.system, sys), false) local n = 0 for k, v in pairs(sys) do n = n + 1 if k ~= 'osversion' then eq(rawequal(sz.system[k], v), true, 'sz.system.' .. k) end end eq(n > 80, true, n)
  for _, k in ipairs { 'assistive_touch', 'autolock_time', 'interface_language', 'runtime_ports', 'location_services', 'user_tracking', 'stat', 'utsname', 'clock', 'tick', 'osversion', 'localwifiaddr' } do eq(type(sz.system[k]), 'function', 'sz.system.' .. k) end end

-- posix.<part>.version names the Lua that scripts see (the original: "posix.unistd for Lua 5.3 / luaposix 37.0"; the library embedded here is 36.3)
for _, n in ipairs { 'unistd', 'sys.stat', 'time', 'stdlib' } do eq(require('posix.' .. n).version, 'posix.' .. n .. ' for ' .. _VERSION .. ' / luaposix 36.3', n) end eq(require('posix').version, 'posix for ' .. _VERSION .. ' / luaposix 36.3') eq(_VERSION, 'Lua 5.3')
