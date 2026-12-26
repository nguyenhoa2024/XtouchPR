-- wificonf, ethconf, app.local_network_permissions, localization, localization_catalogs, simulated_location.
-- Key names, result shapes and messages: observed on the original 1.3.8-20261225 (2026-12-25). The values come from tests/hoststub.c. Lines marked "ours" check what XtouchPR adds.
local function eq(a, b, what) if a ~= b then error(('%s: got %s, expected %s'):format(what or 'value', tostring(a), tostring(b)), 2) end end
local function keys(t) local l = {} for k in pairs(t) do l[#l + 1] = tostring(k) end table.sort(l) return table.concat(l, ' ') end
local function raises(text, f, ...) local ok, e = pcall(f, ...) if ok then error('no error, expected: ' .. text, 2) end if not tostring(e):find(text, 1, true) then error('error ' .. tostring(e) .. ', expected: ' .. text, 2) end end
local function two(n, m, ...) eq(select('#', ...), 2, 'number of results') local a, b = ... eq(a, n) eq(b, m) end
local arr = json.array_mt

-- ---------- wificonf ----------
eq(wificonf, require('wificonf')) eq(keys(wificonf), '_VERSION get_config networks set_config') eq(getmetatable(wificonf), nil) eq(wificonf._VERSION, sys.xtversion())
do
  local l, e = wificonf.networks() eq(select('#', wificonf.networks()), 2) eq(e, nil) eq(getmetatable(l), arr) eq(table.concat(l, '|'), 'cafe 5G|home|plain') assert(l ~= wificonf.networks())
  eq(table.concat(wificonf.networks('x', 5), '|'), 'cafe 5G|home|plain')
  local c, e = wificonf.get_config() eq(e, nil) eq(select('#', wificonf.get_config()), 2)
  eq(keys(c), 'DNS HasCustomConfig IPv4 Proxies SSID') eq(c.SSID, 'home') eq(c.HasCustomConfig, true) eq(getmetatable(c), nil)
  eq(keys(c.IPv4), 'Addresses ConfigMethod Router SubnetMasks') eq(c.IPv4.ConfigMethod, 'Manual') eq(c.IPv4.Addresses[1], '192.168.1.50') eq(getmetatable(c.IPv4.Addresses), arr) eq(getmetatable(c.IPv4), nil)
  eq(c.IPv4.Router, '192.168.1.1') eq(c.IPv4.SubnetMasks[1], '255.255.255.0') eq(table.concat(c.DNS.ServerAddresses, ' '), '8.8.8.8 1.1.1.1') eq(getmetatable(c.DNS.ServerAddresses), arr)
  eq(table.concat(c.Proxies.ExceptionsList, ' '), '*.local 169.254/16') eq(c.Proxies.FTPPassive, 1) eq(math.type(c.Proxies.FTPPassive), 'integer')
  eq(wificonf.get_config(nil, 'x').SSID, 'home')
  c = wificonf.get_config('cafe 5G') eq(c.SSID, 'cafe 5G') eq(c.HasCustomConfig, true) eq(keys(c.IPv4), 'ConfigMethod') eq(c.IPv4.ConfigMethod, 'DHCP') eq(next(c.DNS), nil)
  c = wificonf.get_config('plain') eq(c.HasCustomConfig, false, 'ours: no set of its own') eq(c.IPv4.ConfigMethod, 'DHCP')
  two(nil, 'Wi-Fi network not found in saved networks', wificonf.get_config('nowhere'))
  for _, v in ipairs { true, 7, '', {}, 1.5, '\255' } do two(nil, 'SSID must be a non-empty UTF-8 string', wificonf.get_config(v)) end
  local r, e = wificonf.set_config('home', {}) eq(r, false) eq(e, 'config has none of IPv4, DNS, Proxies')                                -- the writing: tests/compat/system_sysmisc.lua
  -- ours: iOS tells no live state / refuses
  proc_put('stub.netconfig', 'bare') eq(wificonf.get_config().SSID, 'home') eq(table.concat(wificonf.networks(), '|'), 'cafe 5G|home') eq(ethconf.get_config().Interface.DeviceName, 'en0')
  proc_put('stub.netconfig', 'none') two(nil, 'network configuration: iOS does not let this application read it', wificonf.networks()) two(nil, 'network configuration: iOS does not let this application read it', ethconf.interfaces())
  two(nil, 'network configuration: iOS does not let this application read it', wificonf.get_config()) two(nil, 'network configuration: iOS does not let this application read it', ethconf.get_config('en0'))
  proc_put('stub.netconfig', '')
end

-- ---------- ethconf ----------
eq(ethconf, require('ethconf')) eq(keys(ethconf), '_VERSION get_config interfaces set_config') eq(getmetatable(ethconf), nil) eq(ethconf._VERSION, sys.xtversion())
do
  local l, e = ethconf.interfaces() eq(select('#', ethconf.interfaces()), 2) eq(e, nil) eq(getmetatable(l), arr) eq(table.concat(l, ' '), 'awdl0 en2 en0 ip1 ip2')
  for _, a in ipairs { 'none', '', 'en0' } do
    local c, e if a == 'none' then c, e = ethconf.get_config() else c, e = ethconf.get_config(a) end eq(e, nil)
    eq(keys(c), 'DNS IPv4 IPv6 Interface Proxies UserDefinedName') eq(keys(c.Interface), 'DeviceName Hardware Type UserDefinedName') eq(c.Interface.DeviceName, 'en0') eq(c.Interface.Hardware, 'AirPort')
    eq(c.Interface.Type, 'Ethernet') eq(c.UserDefinedName, 'Wi-Fi') eq(c.IPv6.ConfigMethod, 'Automatic') eq(c.IPv4.ConfigMethod, 'Manual')
  end
  local c = ethconf.get_config('en2') eq(next(c.DNS), nil) eq(c.IPv4.ConfigMethod, 'DHCP')
  eq(ethconf.get_config('awdl0').IPv4, nil) eq(keys(ethconf.get_config('ip1')), 'Interface UserDefinedName com.apple.CommCenter') eq(math.type(ethconf.get_config('ip1')['com.apple.CommCenter'].Available), 'integer')
  two(nil, "no network service found for interface 'zz9'", ethconf.get_config('zz9'))
  for _, v in ipairs { true, 7, {} } do two(nil, 'interface name must be a UTF-8 string', ethconf.get_config(v)) end
  local r, e = ethconf.set_config('en0', {}) eq(r, false) eq(e, 'config has none of IPv4, IPv6, DNS, Proxies')
end

-- ---------- app.local_network_permissions ----------
raises("bad argument #1 to 'app.local_network_permissions' (string expected, got no value)", app.local_network_permissions)
raises("bad argument #1 to 'app.local_network_permissions' (string expected, got boolean)", app.local_network_permissions, true)
raises("bad argument #1 to 'app.local_network_permissions' (string expected, got table)", app.local_network_permissions, {})
eq(select('#', app.local_network_permissions('com.none')), 1) eq(app.local_network_permissions('com.none'), nil) eq(app.local_network_permissions(5), nil) eq(app.local_network_permissions(''), nil)
do
  local function row(t) return table.concat({ tostring(t.allowsLocalNetwork), t.authorizationStatus, t.cellularBehavior, tostring(t.denyMulticast), tostring(t.multicastPreferenceSet), t.wifiBehavior }, ' ') end
  local t = app.local_network_permissions('com.stub.fresh') eq(keys(t), 'allowsLocalNetwork authorizationStatus bundleIdentifier cellularBehavior denyMulticast multicastPreferenceSet wifiBehavior')
  eq(getmetatable(t), nil) eq(t.bundleIdentifier, 'com.stub.fresh') eq(row(t), 'false 0 0 true false 0') eq(math.type(t.authorizationStatus), 'integer') eq(math.type(t.wifiBehavior), 'integer')
  eq(row(app.local_network_permissions('com.stub.allowed')), 'true 2 0 false true 0')
  eq(row(app.local_network_permissions('com.stub.denied')), 'false 1 0 true true 2')                                         -- ours: this combination was not seen on the test phone
  two(nil, 'app.local_network_permissions: iOS refused: stub', app.local_network_permissions('com.stub.refused'))
end

-- ---------- localization ----------
eq(localization, nil) eq(type(package.preload.localization), 'function') eq(type(package.preload.localization_catalogs), 'function')
local L = require('localization')
eq(keys(L), 'accept_language catalog changed_notification configured_language current current_process_key directory from_accept_language localizer normalize pin_current pin_script_current preferences_key preferences_path reload_notification request_scope script_current_process_key set_configured_language supported_interface_languages text')
eq(getmetatable(L), nil) eq(table.concat(L.supported_interface_languages, ' '), 'system en zh-Hans zh-Hant vi ja ko es pt-BR ru fr de')
eq(L.changed_notification, 'com.xxtouch.localization.changed') eq(L.reload_notification, 'com.xxtouch.localization.reload') eq(L.current_process_key, 'xxtouch.localization.current')
eq(L.script_current_process_key, 'xxtouch.localization.script.current') eq(L.preferences_path, XXT_PREFERENCES_PATH) eq(type(L.preferences_key), 'string')
eq(L.directory(), nil) eq(next(L.catalog('x')), nil) eq(L.configured_language(), 'system')
do
  local want = {
    ['zh-Hant'] = { 'zh-TW', 'zh-HK', 'zh-MO', 'zh_Hant', 'zh-Hant-TW', 'zh-Hant-CN', 'zh-tw-x', 'zh-twx', 'zh-hantx', 'zh-hk-x', 'zh-hant-' },
    ['zh-Hans'] = { 'zh', 'zh_CN', 'zh-SG', 'zh-Hans-CN', 'zh-Hans-HK', 'zh-Hans-TW', 'zh-cn-hant', 'zh-hansx', 'zh-cnx', 'zh-sgx', 'zh-hans-', 'zh-cn-', 'zh-hans-latn', 'ZH-hans' },
    ['pt-BR'] = { 'pt', 'pt_BR', 'pt-br', 'PT-BR', 'pt-Latn-BR', 'pt-br-x', 'pt-br-', 'pt_br_x', 'pt-latn-br-x', 'pt-latn-br-', 'pt-br-latn' },
    vi = { 'VI', 'vi-VN', 'vi_VN', 'vi-', 'vi--', 'vi-Latn-VN', ' vi ', 'VI_vn', 'vi-x y', 'vi-latn' }, ja = { 'ja-JP', 'ja_JP', 'ja-' }, de = { 'de_DE', 'de-AT', '\tde\n' }, es = { 'es-419', 'es-ES', 'es_MX', 'es_419' },
    fr = { 'fr-CA', 'fr', 'fr_' }, ko = { 'ko-KR', 'ko_KR.UTF-8' }, ru = { 'ru-RU', 'ru' },
    en = { 'en-GB', 'en', 'EN', 'en-', 'enx', 'zh-', 'zhx', 'zh-xx', 'zh-CHT', 'zh-CHS', 'zh-yue', 'zh-my', 'zh-latn-tw', 'zh-x-hant', 'zh--tw', 'zh-latn-cn', 'cmn-Hans', 'yue', 'pt-PT', 'pt-AO', 'ptx', 'pt-', 'pt-latn', 'pt-x-br',
      'pt-brx', 'pt-latn-brx', 'pt-b', 'pt-cyrl-br', 'pt-abcd-br', 'pt-ab-br', 'pt-abcde-br', 'pt-1234-br', 'pt-latn-pt', 'xx', '', 'system', 'System', 'vietnamese', 'viet', 'vie', 'eng', 'e', 'j', 'jp', 'kr', 'nb', 'vi.UTF-8',
      'en_US.UTF-8', 'vi@x', 'vi;q=1', 'vi,fr', 'x-vi', 'i-vi', '-vi', 'vi fr', 5, {} } }
  for lang, l in pairs(want) do for _, v in ipairs(l) do eq(L.normalize(v), lang, 'normalize ' .. tostring(v)) end end
  eq(L.normalize(), 'en') eq(L.normalize(nil), 'en') eq(L.normalize('vi', 'fr'), 'vi')
end
do
  local A = L.accept_language assert(rawequal(L.accept_language, L.from_accept_language))
  eq(A('vi'), 'vi') eq(A('fr-CA,fr;q=0.9,en;q=0.8'), 'fr') eq(A('en;q=0.5, vi;q=0.9'), 'vi') eq(A('xx, ja;q=0.1'), 'ja') eq(A('*'), 'en') eq(A('*;q=0.1, de'), 'de') eq(A('vi;q=0, fr;q=0'), 'en')
  eq(A('vi;Q=0.2, fr;q=0.3'), 'fr') eq(A('vi;q=0.5, fr;q=0.5'), 'vi') eq(A('zh-TW;q=0.7, pt;q=0.71'), 'pt-BR') eq(A('vi;q=2, fr;q=0.1'), 'fr') eq(A('vi;q=0.1234, fr;q=0.1'), 'fr') eq(A('vi;q=1.000, fr'), 'vi')
  eq(A('vi;x=1;q=0.1, fr;q=0.2'), 'fr') eq(A('vi;q=0.1;q=0.9, fr;q=0.2'), 'fr') eq(A(''), 'en') eq(A(), 'en')
  eq(A(nil, 'fr'), 'fr') eq(A('xx', 'fr'), 'fr') eq(A(nil, 'fr,vi'), 'en') eq(A(nil, 'vi-VN'), 'vi') eq(A({}, {}), 'en') eq(A('vi;q=0', 'ko'), 'ko')
end
-- current(): the language of the application (the PC engine has none: en), unless pinned
do
  local was = L.current() eq(sys.interface_language(), was) eq(L.normalize(was), was)
  eq(L.pin_current(), was) eq(proc_get(L.current_process_key), was) eq(L.pin_script_current(), was) eq(proc_get(L.script_current_process_key), was)
  -- assumed: a language pins
  eq(L.pin_current('fr-CA'), 'fr') eq(L.current(), 'fr') eq(sys.interface_language(), 'fr') eq(L.pin_script_current('ja'), 'ja') eq(L.current(), 'ja')
  eq(L.pin_script_current(), 'fr', 'the script pin is gone, the process pin shows') eq(L.pin_current(), was) eq(L.current(), was)
  -- ours: only the languages XtouchPR has an interface in
  local ok, e = L.set_configured_language('fr') eq(ok, true) eq(L.configured_language(), 'fr') eq(L.set_configured_language('zh-TW'), true) eq(L.configured_language(), 'zh-Hant') eq(L.set_configured_language('system'), true) ok, e = L.set_configured_language('klingon') eq(ok, false) assert(e:find('unsupported', 1, true))
  ok, e = L.set_configured_language() eq(ok, false) eq(L.configured_language(), 'system')
  eq(L.set_configured_language('vi-VN'), true) eq(L.configured_language(), 'vi') eq(L.set_configured_language('system'), true) eq(L.configured_language(), 'system')
end
do
  local C = { en = { OK = 'ok-en', Options = 'opt-en', only = 'only-en' }, vi = { OK = 'ok-vi', Options = 'opt-vi' }, fr = { OK = 'ok-fr', Options = 'opt-fr' }, ['zh-Hans'] = { OK = 'ok-zh' }, ja = { OK = 'ok-ja' } }
  L.pin_current('vi')
  raises("attempt to index a nil value (local 'catalogs')", L.text) raises("attempt to index a number value (local 'catalogs')", L.text, 5)
  eq(L.text('OK'), nil) eq(L.text('OK', 'vi'), 'vi') eq(L.text('Options', 'x', 'y', 'z'), 'x') eq(L.text({}), nil) eq(L.text(C, 'OK'), 'ok-vi') eq(L.text(C, 'nokey'), 'nokey') eq(L.text(C, 'only'), 'only-en')
  for _, v in ipairs { 'xx', 5, '', 'system' } do eq(L.text(C, 'OK', v), 'ok-en') end eq(L.text(C, 'OK', 'zh_CN'), 'ok-zh') eq(L.text(C, 'OK', 'ja-JP'), 'ok-ja') eq(L.text(C, 'OK', 'fr'), 'ok-fr')
  eq(L.text({ vi = { k = false }, en = { k = 'e' } }, 'k'), false) eq(L.text({ vi = {}, en = { k = 'e' } }, 'k'), 'e') eq(L.text({ vi = 'x' }, 'k'), 'k') eq(L.text({ ['fr-CA'] = { k = 'v' } }, 'k', 'fr-CA'), 'k')
  eq(L.text({ en = { k = '%d items' } }, 'k', 'en', 5), '%d items')
  local f = L.localizer(C, 'fr') eq(f('OK'), 'ok-vi') eq(f('OK', 'fr'), 'ok-vi') eq(f(), nil) eq(f(5), 5) eq(L.localizer('volume_key')('Options'), 'Options') raises('attempt to index a number value', L.localizer(5), 'OK')
  -- request_scope
  local s = L.request_scope() eq(keys(s), 'catalog_proxy current enter leave') eq(s.current(), 'en') eq(L.request_scope('fr').current(), 'fr')
  for _, v in ipairs { 'fr,vi;q=0.9', 5, {} } do eq(L.request_scope(v).current(), 'en', 'a header is no language name') end eq(L.request_scope(nil, 'ko').current(), 'en') eq(L.request_scope('fr-CA,fr;q=0.9').current(), 'fr') eq(L.normalize('fr-CA,fr;q=0.9'), 'fr') eq(L.normalize('fr-CA;q=1'), 'fr')
  local fr = L.request_scope('fr') local p = fr:catalog_proxy(C) eq(next(p), nil) eq(keys(getmetatable(p)), '__index __newindex') eq(p.Options, 'opt-fr') eq(p.only, 'only-en') eq(p.nokey, nil) eq(p.fr, nil) eq(#p, 0)
  raises('localized catalog is read-only', function() p.OK = 1 end)
  raises("attempt to call a nil value (method 'current')", function() return fr.catalog_proxy(C).OK end)
  local t1, t2 = fr.enter(), fr.enter() eq(keys(t1), 'key') eq(t1.key, coroutine.running()) assert(t1 ~= t2) eq(L.current(), 'vi') eq(L.text(C, 'OK'), 'ok-vi') eq(select('#', fr.leave()), 0) eq(select('#', fr.leave()), 0)
  L.pin_current()
end
do
  local V = require('localization_catalogs') eq(keys(V), 'volume_key') V = V.volume_key eq(keys(V), 'de en es fr ja ko pt-BR ru vi zh-Hans zh-Hant')
  local n = 0 for k, v in pairs(V.en) do n = n + 1 if k ~= 'XXTouch' then eq(v, k) end end eq(n, 15)
  for lang, c in pairs(V) do local m = 0 for k, v in pairs(c) do m = m + 1 assert(V.en[k] ~= nil, lang .. ': unknown key ' .. k) assert(type(v) == 'string' and v ~= '') end eq(m, 15, lang) end
  eq(V.vi['⏹️ Stop'], '⏹️ Dừng') eq(L.text(V, 'Options', 'vi'), 'Tuỳ chọn') eq(L.text(V, '🚫 Cancel', 'de'), '🚫 Abbrechen')
end

-- ---------- simulated_location ----------
eq(simulated_location, nil) eq(type(package.preload.simulated_location), 'function')
local S = require('simulated_location') eq(keys(S), 'append new reset set')
local function ops() local v = proc_get('stub.locsim.ops') proc_put('stub.locsim.ops', '') return v or '' end
do
  raises("bad argument #1 to 'simulated_location.set' (number expected, got no value)", S.set) raises("bad argument #2 to 'simulated_location.set' (number expected, got no value)", S.set, 1)
  raises("bad argument #1 to 'simulated_location.set' (number expected, got string)", S.set, 'x', 1) raises("bad argument #1 to 'simulated_location.set' (number expected, got nil)", S.set, nil, 1)
  raises("bad argument #2 to 'simulated_location.set' (number expected, got table)", S.set, 1, {}) raises("bad argument #1 to 'simulated_location.append' (number expected, got no value)", S.append)
  ops() eq(select('#', S.set(10.77, 106.70)), 1) eq(S.set(10.77, 106.70), true) eq(ops(), 'SCAFGSCAFG') eq(proc_get('stub.locsim.last'), '10.770000 106.700000 0.0 5.0 5.0 -1.00 0.000')
  eq(S.set(10.77, 106.70, 'x'), true) eq(S.set('10.77', '106.70'), true) two(nil, 'latitude out of range', S.set(95, 200)) two(nil, 'longitude out of range', S.set(0, 200))
  ops() eq(S.append(10.78, 106.71), true) eq(ops(), 'AF') eq(S.reset(), true) eq(S.reset(1), true) eq(ops(), 'SCFSCF') eq(S.append(10.78, 106.71), true) eq(ops(), 'AFG') S.reset()
  eq(S.set({ latitude = 1, longitude = 2 }), true) eq(S.set({ lat = 1, lon = 2, altitude = 30, course = 360, speed = 2.5, horizontalAccuracy = 0, verticalAccuracy = 9 }, { speed = -1 }), true)
  eq(proc_get('stub.locsim.last'), '1.000000 2.000000 30.0 0.0 9.0 360.00 2.500') eq(S.set(1, 2, { horizontal_accuracy = 3, vertical_accuracy = 4, timestamp = 0 }), true) eq(proc_get('stub.locsim.last'), '1.000000 2.000000 0.0 3.0 4.0 -1.00 0.000')
  raises("location field 'latitude' is required", S.set, {}) raises("location field 'longitude' is required", S.set, { latitude = 1 }) raises("location field 'latitude' is required", S.set, { 1, 2 })
  raises("bad argument #-1 to 'simulated_location.set' (number expected, got string)", S.set, { latitude = 'x', longitude = 1 })
  raises("bad argument #-1 to 'simulated_location.set' (number expected, got string)", S.set, { lat = 1, lon = 2, altitude = 'x' })
  local nan, inf = 0 / 0, math.huge
  for _, c in ipairs { { { course = 400 }, 'course' }, { { course = -1 }, 'course' }, { { course = -5 }, 'course' }, { { speed = -1 }, 'speed' }, { { speed = inf }, 'speed' }, { { horizontal_accuracy = -1 }, 'horizontal_accuracy' },
    { { horizontalAccuracy = -5 }, 'horizontal_accuracy' }, { { vertical_accuracy = -1 }, 'vertical_accuracy' }, { { verticalAccuracy = -5 }, 'vertical_accuracy' }, { { altitude = nan }, 'altitude' } } do
    two(nil, c[2] .. ' out of range', S.set(1, 2, c[1])) local t = { lat = 1, lon = 2 } for k, v in pairs(c[1]) do t[k] = v end two(nil, c[2] .. ' out of range', S.append(t))
  end
  for _, o in ipairs { { altitude = 1e9 }, { altitude = -500 }, { timestamp = -1 }, { timestamp = 1e12 }, { horizontal_accuracy = 0 }, { course = 360 }, { course = 0 } } do eq(S.set(1, 2, o), true) end
  two(nil, 'latitude out of range', S.set(nan, 0)) two(nil, 'longitude out of range', S.set(0, inf)) eq(S.set(-90, -180), true) two(nil, 'latitude out of range', S.set(90.0000001, 0)) S.reset()
end
do
  local o = S.new(1, 'x') eq(type(o), 'userdata') local mt = getmetatable(o) eq(keys(mt), '__gc __index __name append append_route close playback reset set start stop') eq(mt.__name, 'simulated_location.session') eq(mt.__index, mt)
  assert(mt.set ~= S.set) assert(S.new() ~= o)
  raises("bad argument #1 to '?' (simulated_location.session expected, got no value)", mt.set) raises("bad argument #1 to '?' (simulated_location.session expected, got table)", mt.set, {})
  raises("bad argument #2 to '?' (number expected, got no value)", mt.set, o) raises("bad argument #3 to '?' (number expected, got no value)", mt.set, o, 1)
  raises("bad argument #2 to '?' (table expected, got no value)", mt.append_route, o) raises("bad argument #2 to '?' (table expected, got string)", mt.append_route, o, 'x')
  two(nil, 'longitude out of range', o:set(10, 200)) eq(o:set(90, 180), true) ops() eq(o:start(), true) eq(o:stop(), true) eq(o:reset(), true) eq(ops(), 'GSSCF')
  -- playback
  local p = o:playback() eq(keys(p), 'delivery_behavior distance interval repeat_behavior speed') eq(p.delivery_behavior, 0) eq(p.repeat_behavior, 0) eq(p.distance, -1.0) eq(p.interval, -1.0) eq(p.speed, -1.0)
  eq(math.type(p.delivery_behavior), 'integer') eq(math.type(p.distance), 'float')
  for _, v in ipairs { 'x', 5, true } do raises("bad argument #2 to '?' (table expected, got " .. type(v) .. ")", mt.playback, o, v) end
  eq(o:playback({}), true) raises("bad argument #-1 to '?' (number expected, got string)", mt.playback, o, { speed = 'x' }) raises("bad argument #-1 to '?' (number expected, got string)", mt.playback, o, { delivery_behavior = 'x' })
  eq(o:playback({ distance = 7 }), true) eq(o:playback().interval, -1.0) eq(o:playback().distance, 7.0)
  eq(o:playback({ speed = 5 }), true) eq(o:playback().interval, 1.0) eq(o:playback().speed, 5.0) eq(o:playback({ interval = 2 }), true) eq(o:playback({ speed = 6 }), true) eq(o:playback().interval, 2.0)
  eq(o:playback({ delivery_behavior = 9, nothing = 'x' }), true) eq(o:playback().delivery_behavior, 9) o:playback({ delivery_behavior = 256 }) eq(o:playback().delivery_behavior, 0) o:playback({ delivery_behavior = 1.5 }) eq(o:playback().delivery_behavior, 1)
  o:playback({ repeat_behavior = -1 }) eq(o:playback().repeat_behavior, 255)
  two(nil, 'playback speed out of range', o:playback({ speed = -1 })) two(nil, 'distance out of range', o:playback({ distance = -5 })) two(nil, 'interval out of range', o:playback({ interval = -1 }))
  eq(o:playback({ speed = 0, distance = 0, interval = 0 }), true) eq(o:playback({ speed = 1e9 }), true) o:reset() eq(o:playback().speed, 1e9, 'reset keeps the playback')
  eq(o:close(), true) eq(o:close(), true) raises('simulated location session is closed', o.set, o, 1, 2) raises('simulated location session is closed', o.reset, o)
  eq(S.new():playback().interval, -1.0)
end
do
  local o, mt = S.new(), getmetatable(S.new())
  local A, B, C = { latitude = 10.77, longitude = 106.70 }, { lat = 10.78, lon = 106.70 }, { latitude = 10.78, longitude = 106.71 }
  for _, v in ipairs { {}, { 5 }, { {} }, { A } } do raises('route needs at least two points', mt.append_route, o, v) end
  raises("bad argument #-1 to '?' (table expected, got number)", mt.append_route, o, { 5, 6 }) raises("location field 'latitude' is required", mt.append_route, o, { {}, {} }) raises("location field 'latitude' is required", mt.append_route, o, { { 1, 2 }, { 3, 4 } })
  raises("location field 'longitude' is required", mt.append_route, o, { { lat = 1, lng = 2 }, B }) raises("bad argument #-1 to '?' (number expected, got string)", mt.append_route, o, { { latitude = 'x', longitude = 1 }, B })
  local function row(r) return ('%.6f %s %d %.6f %s'):format(r.distance, r.duration, r.samples, r.speed, r.step) end
  ops() local r = o:append_route({ A, B }) eq(keys(r), 'distance duration samples speed step') eq(row(r), '1111.950802 90.0 91 12.355009 1.0') eq(math.type(r.samples), 'integer')
  local seen = ops() eq(#seen, 93) eq(seen:sub(-3), 'AFG') eq(proc_get('stub.locsim.last'):sub(1, 20), '10.780000 106.700000') eq(o:playback().interval, 1.0) eq(('%.6f'):format(o:playback().speed), '12.355009') eq(o:playback().distance, -1.0)
  eq(row(o:append_route({ A, B, C })), '2204.278563 90.0 91 24.491984 1.0') eq(proc_get('stub.locsim.last'):sub(1, 20), '10.780000 106.710000')
  raises('route distance must be greater than zero', mt.append_route, o, { A, A }) two(nil, 'latitude out of range', o:append_route({ A, { latitude = 95, longitude = 1 } }))
  for _, c in ipairs { { 59, 60.0, 61, '18.532513' }, { 0, 60.0, 61, '18.532513' }, { -1, 60.0, 61, '18.532513' }, { 10, 60.0, 61, '18.532513' }, { 61, 61.0, 62 }, { 120, 120.0, 121, '9.266257' }, { 1e7, 120.0, 121, '9.266257' }, { 90.5, 90.5, 91, '12.286749' } } do
    local r = o:append_route({ A, B }, { duration = c[1], speed = 99, samples = 5, interval = 3, distance = 1 }) eq(r.duration, c[2]) eq(r.samples, c[3]) if c[4] then eq(('%.6f'):format(r.speed), c[4]) end
  end
  for step, n in pairs { [7] = 13, [45] = 3, [100] = 2, [0.5] = 181, [1.5] = 61, [90] = 2, [91] = 2, [30] = 4, [0.01] = 9001, [1000] = 2 } do eq(o:append_route({ A, B }, { step = step }).samples, n, 'step ' .. step) end
  eq(o:append_route({ A, B }, { duration = 120, step = 7 }).samples, 18) eq(o:playback().interval, 7.0) eq(row(o:append_route({ A, B }, 'x')), '1111.950802 90.0 91 12.355009 1.0')
  raises('route step out of range', mt.append_route, o, { A, B }, { step = 0 }) raises('route step out of range', mt.append_route, o, { A, B }, { step = -1 })
  raises("bad argument #-1 to '?' (number expected, got string)", mt.append_route, o, { A, B }, { step = 'x' })
  eq(('%.6f %.6f'):format(o:append_route({ A, { latitude = 10.77001, longitude = 106.70 } }).distance, o:append_route({ A, { latitude = 10.77001, longitude = 106.70 } }).speed), '1.111951 0.012355')
  o:reset() o:close()
end
-- ours: no entitlement → nil and the reason, after the arguments were checked; nothing reaches iOS
do
  proc_put('stub.locsim', 'refuse') ops()
  local why = 'simulated_location: this build is not signed with the entitlement com.apple.locationd.simulation, iOS ignores simulated locations without it'
  local o = S.new() two(nil, why, o:set(1, 2)) two(nil, why, o:append(1, 2)) two(nil, why, o:reset()) two(nil, why, o:start()) two(nil, why, o:stop()) two(nil, why, o:playback()) two(nil, why, o:playback({ speed = 1 }))
  two(nil, why, o:append_route({ { lat = 1, lon = 1 }, { lat = 2, lon = 2 } })) two(nil, 'latitude out of range', o:set(95, 0)) raises("bad argument #2 to '?' (number expected, got no value)", o.set, o)
  eq(o:close(), true) eq(ops(), '') proc_put('stub.locsim', '')
end
