-- Commands that change the device, on the pretended phone of tests/compat/system_host.h: the valid call, what it asks of the system or of the root process, what comes back, and the edges. Nobody may try
-- these on the original's phone; expectations: the public handbook (names, arguments, what is returned) and what the call has to ask for.
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local function none(n, ...) eq(select('#', ...), 0, n .. ': results') end
local function err(part, f, ...) local ok, e = pcall(f, ...) if ok or not tostring(e):find(part, 1, true) then error(('want error %q, got %s %s'):format(part, tostring(ok), tostring(e)), 2) end end
local function answers(t, code) _test_root(code or 0, t and json.encode(t)) end
local function asked(op) local o, j = _test_root() eq(o, op, 'root request') return json.decode(j) end
local sz = require 'sz' local refuse = function(v) require('posix').setenv('SYS_REFUSED', v) end
local dir = os.tmpname() os.remove(dir) lfs.mkdir(dir) local function put(name, s) file.writes(dir .. '/' .. name, s) return dir .. '/' .. name end

-- power: FrontBoard does not answer here, so root is asked
for n, t in pairs { sys = sys, sz = sz.system } do
  answers {} eq(t.halt(), true, n .. ' halt') eq(asked 'power'.how, 'halt', 'halt') answers {} eq(t.halt(1, 2), true, 'halt, more arguments') answers {} eq(t.reboot(), true, n .. ' reboot') eq(asked 'power'.how, 'reboot', 'reboot') answers {} eq(t.reboot(nil), true, 'reboot nil') eq(asked 'power'.how, 'reboot', 'reboot nil') answers {} eq(t.reboot 'userspace', true, 'reboot userspace') eq(asked 'power'.how, 'userspace', 'reboot userspace')
  answers {} err("'userspace' expected", t.reboot, 'now') err('expected', t.reboot, '') err('expected', t.reboot, 1) eq((_test_root()), '', 'a wrong word asks nothing') answers({ error = 'no' }, 1) local ok, e = t.halt() eq(ok, false, 'halt refused') eq(e, 'sys.halt: no', 'its reason')
  -- three switches of accessibility: true when the switch stands as wanted
  for _, k in ipairs { 'assistive_touch', 'reduce_motion', 'reduce_motion_slide' } do local set, get = t['set_' .. k], t[k] for _, v in ipairs { true, false, false, true } do eq(set(v), true, k) eq(get(), v, k .. ' read back') end set(false, 5) for _, v in ipairs { 1, 'on', {} } do err('boolean expected', set, v) end err('got no value', set) err('got nil', set, nil) eq(get(), false, k .. ' after wrong calls') end
end
-- programs: tests/compat/calls_programs.lua
-- Wi-Fi: "home" is there, other names are not found
do
  local function joined() local t = os.time() while device.wifi_operation_info().operating do assert(os.time() - t < 20, 'the join never ends') sys.msleep(5) end end
  eq(device.start_join_wifi('home', 'secret12', 5000), true, 'start_join_wifi') eq(device.wifi_operation_info().operating, true, 'it is going on') local ok, e = device.start_join_wifi 'home' eq(ok, false, 'a second one') assert(e:find 'Wi%-Fi', e) joined() eq(device.wifi_operation_info().operationError, '', 'joined')
  eq(device.start_join_wifi 'elsewhere', true, 'start_join_wifi, unknown name') joined() eq(device.wifi_operation_info().operationError, 'Wi-Fi: network not found', 'told afterwards')
  for n, f in pairs { ['device.join_wifi_unsafe'] = device.join_wifi_unsafe, ['device.start_join_wifi'] = device.start_join_wifi } do ok, e = f '' eq(ok, false, n .. ' empty') eq(e, 'SSID must be a non-empty string', n) ok, e = f('home', nil, 0) eq(ok, false, n .. ', no time') ok = f('home', nil, 600001) eq(ok, false, n .. ', too long') err('string expected', f) err('string expected', f, {}) end
  eq(device.join_wifi_unsafe('home', 'secret12', 5000), true, 'join_wifi_unsafe') ok, e = device.join_wifi_unsafe 'elsewhere' eq(ok, false, 'join_wifi_unsafe, unknown name') eq(e, 'Wi-Fi: network not found', 'its reason') eq(connectToWifi 'home', true, 'connectToWifi') err('expected', connectToWifi) eq(connectToWifi '', false, 'connectToWifi empty')
end
-- the size the display draws at
do
  answers {} local springs = _test_respring() none('setScreenResolution', setScreenResolution(750, 1334)) local a = asked 'canvas' eq(a['do'] .. a.width .. 'x' .. a.height, 'set750x1334', 'setScreenResolution') eq(_test_respring(), springs + 1, 'one respring') answers {} setScreenResolution '640 x 1136' a = asked 'canvas' eq(a.width .. 'x' .. a.height, '640x1136', 'a text with both') answers {} setScreenResolution('640', '1136') a = asked 'canvas' eq(a.width .. 'x' .. a.height, '640x1136', 'two texts')
  answers { width = 0 } setScreenResolution 'default' eq(asked 'canvas'['do'], 'read', 'default, nothing was changed') answers {} for _, v in ipairs { { 750 }, {}, { 'x', 'y' }, { {}, 1 } } do err('expected', setScreenResolution, table.unpack(v)) end eq((_test_root()), '', 'wrong arguments ask nothing')
end
-- identifiers and the keychain, asked of root
do
  answers { text = '<plist/>' } eq(clearIDFAV(), '<plist/>', 'clearIDFAV') eq(asked 'idfav'['do'], 'renew', 'clearIDFAV') answers { text = 'old' } eq(clearIDFAV 'read', 'old', 'clearIDFAV read') eq(asked 'idfav'['do'], 'read', 'clearIDFAV read') answers { text = 'w' } clearIDFAV '<plist>x</plist>' local a = asked 'idfav' eq(a['do'] .. a.text, 'write<plist>x</plist>', 'clearIDFAV write') err('expected', clearIDFAV, 5)
  answers { gone = 2 } none('clearKeyChain', clearKeyChain 'com.example') eq(asked 'keychain'.match, 'com.example', 'clearKeyChain') answers {} err('expected', clearKeyChain) eq(clearKeyChain '', nil, 'clearKeyChain empty') eq((_test_root()), '', 'an empty name asks nothing')
  answers { gone = 4 } local ok, n = clear.all_keychain() eq(ok, true, 'all_keychain') eq(n, 4, 'items') eq(asked 'keychain'.all, true, 'all_keychain') answers { gone = 9 } ok, n = clear.caches() eq(n, 9, 'caches') eq((_test_root()), 'caches', 'caches') answers { gone = 7 } ok, n = clear.cookies() eq(n, 7, 'cookies') eq((_test_root()), 'cookies', 'cookies') answers({ error = 'busy' }, 16) ok, n = clear.caches() eq(ok, false, 'caches refused') eq(n, 'clear.caches: busy', 'its reason')
end
-- applications
do
  local function package(id, version) local p = dir .. '/' .. id .. version .. '.ipa' os.remove(p) local z = assert(zip.open(p, zip.CREATE)) assert(z:add('Payload/A.app/Info.plist', plist.dump { CFBundleIdentifier = id, CFBundleShortVersionString = version })) z:close() return p end
  local path = dir .. '/双.ipa'
  local z = assert(zip.open(path, zip.CREATE))
  assert(z:add('other/Info.plist', 'ignored'))
  z:close()
  answers {}
  eq(app.install(path), false, 'no Payload')
  eq((_test_root()), '', 'no install request')
  os.remove(path)
  z = assert(zip.open(path, zip.CREATE))
  for _, name in ipairs { '一', '二' } do
    local id = name == '一' and 'com.tencent.mqq' or 'com.example.new'
    assert(z:add('Payload/' .. name .. '.app/Info.plist', plist.dump { CFBundleIdentifier = id, CFBundleVersion = '1' }))
  end
  z:close()
  local installed, reason = app.install(path)
  eq(installed, false, 'first app is older')
  assert(reason:find('already installed', 1, true), reason)
  eq(app.install(path, true), true, 'Unicode app')
  asked 'package'
  local open = zip.open
  for _, method in ipairs { 'count', 'name', 'read' } do
    local closed = 0
    local broken = { count = function() return 1 end, name = function() return 'Payload/A.app/Info.plist' end,
      close = function() closed = closed + 1 end }
    broken[method] = function() error(method) end
    zip.open = function() return broken end
    local ok, result = pcall(app.install, path)
    zip.open = open
    assert(ok and result == false, method)
    eq(closed, 1, 'close after ' .. method)
  end
  local fresh = package('com.example.new', '1.0') answers {} eq(app.install(fresh), true, 'app.install') local a = asked 'package' eq(a['do'], 'install', 'app.install') assert(a.path:find('com.example.new1.0.ipa', 1, true), a.path) eq(a.force, false, 'force') answers {} eq(app.install(fresh, true), true, 'app.install, forced') eq(asked 'package'.force, true, 'forced')
  answers {} local ok, e = app.install(package('com.tencent.mqq', '2.9')) eq(ok, false, 'an older one') assert(e:find 'already installed', e) eq((_test_root()), '', 'nothing asked') eq(app.install(package('com.tencent.mqq', '2.11')), true, '2.11 is newer than 2.10') answers {} eq(app.install(package('com.tencent.mqq', '2.9'), true), true, 'an older one, forced')
  answers {} ok, e = app.install(dir .. '/none.ipa') eq(ok, false, 'no file') assert(e:find 'No such file', e) ok = app.install(put('text.ipa', 'no package')) eq(ok, false, 'no package') err('string expected', app.install) err('string expected', app.install, {}) eq(app.install '', false, 'empty path') eq((_test_root()), '', 'nothing asked')
  _test_root(-1) eq(app.install(fresh), true, 'installd, without root') answers({ error = 'no store' }, 5) ok, e = app.install(fresh) eq(e, 'no store', 'the store refuses')
  answers {} eq(ipaUninstall 'com.idle', 1, 'ipaUninstall') eq(ipaUninstall '', 0, 'ipaUninstall empty') eq(ipaUninstall 'com.none', 0, 'ipaUninstall, not there') err('expected', ipaUninstall) none('appRun', appRun 'com.idle') none('appRun, not there', appRun 'com.none') err('expected', appRun)
  ok, e = app.reinstall 'com.none' eq(ok, false, 'reinstall, not there') eq(e, 'Invalid bundle identifier', 'its reason') ok, e = app.reinstall 'com.idle' eq(ok, false, 'reinstall is refused') assert(e:find('app.install', 1, true), e) err('expected', app.reinstall)
end
-- profiles: the file is handed to the system
do
  answers {} local r, e = profile.import(put('p.mobileconfig', '<plist version="1.0"><dict/></plist>')) assert(r, e) eq(profile.list()[1].PayloadIdentifier, 'test.profile', 'profile.import') eq(profile.import(dir .. '/none'), nil, 'profile.import, no file') err('expected', profile.import) err('expected', profile.import, {})
end
-- contacts: the list in the background; a text that is no list adds nothing
do
  eq(utils.add_contacts_start(json.encode { { firstName = 'A', lastName = 'B', phoneNumbers = { '1' } } }), true, 'add_contacts_start') eq(utils.add_contacts_start 'no json', true, 'a text that is no list') eq(utils.add_contacts_start '', true, 'empty') err('string expected', utils.add_contacts_start) err('string expected', utils.add_contacts_start, {})
  none('addContactToAB', addContactToAB { lastname = 'Ng', firstname = 'An', mobile = 123, email = 'a@b.c' }) err('table expected', addContactToAB) err('table expected', addContactToAB, 'x') none('addContactToAB, empty', addContactToAB {})
end
-- messages with a sound
none('notifyMessage', notifyMessage('hi', 100)) none('notifyMessage, a number', notifyMessage(5)) err('expected', notifyMessage) none('toast_service_start', toast_service_start 'x') none('toast_service_start, a number', toast_service_start(5)) err('string expected', toast_service_start) err('string expected', toast_service_start, {})
none('notifyVoice', notifyVoice('hi', 100, dir .. '/none.mp3')) err('expected', notifyVoice) NSLog('a %@ of %d', 'text', 5) NSLog 'plain' NSLog(nil)
do local ok, e = touch.show_pose(true) eq(ok, false, 'show_pose, no display') assert(type(e) == 'string', 'its reason') end
_test_root(-1) os.execute('rm -rf ' .. dir)      -- the scripts after this one share the stubs
sys.log('CALLS OK')
