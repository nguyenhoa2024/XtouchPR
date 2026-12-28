-- Commands that press, turn or switch something: run on the PC, where the bridge records what would be pressed. No answer of the original is claimed here (nobody may press on that
-- phone); the test holds what ours sends, what it returns, and that a missing right is told as nil and a reason.
local function eq(name, want, got) if got ~= want then error(name .. ': ' .. tostring(got) .. ' instead of ' .. tostring(want), 2) end end
local function call(code) return assert(load('return ' .. code))() end                         -- by its name, as a script writes it
local function sent(code) hid_start_record() local ok, a, e = pcall(call, code) local s = hid_stop_record() return (s:gsub('\n', ';'):gsub('^sys%.msleep%([%d.]+%);', '')), ok, a, e end
local HOME = 'key.down("HOMEBUTTON");key.up("HOMEBUTTON");'
eq('home_tap', HOME, (sent 'device.home_tap()')) eq('home_double_tap', HOME .. 'sys.msleep(120);' .. HOME, (sent('device.home_double_tap()'):gsub('sys%.msleep%([%d.]+%)', 'sys.msleep(120)')))
eq('hide_keyboard', 'key.down("SHOW_HIDE_KEYBOARD");key.up("SHOW_HIDE_KEYBOARD");', (sent 'sys.hide_keyboard()')) eq('sz hide_keyboard', 'key.down("SHOW_HIDE_KEYBOARD");key.up("SHOW_HIDE_KEYBOARD");', (sent "require('sz').system.hide_keyboard()"))
assert(sent('lockDevice()'):find('key.down("LOCK");key.up("LOCK");', 1, true))
-- nothing is pressed and nothing comes back
for name in ('device.vibrator device.stop_sound device.reset_idle accelerometer.rotate_home_on_bottom accelerometer.rotate_home_on_left accelerometer.rotate_home_on_right accelerometer.rotate_home_on_top '
  .. 'accelerometer.shake shakeDevice notifyVibrate vibrator resetIDLETimer showFloatButton logDebug sysLog clearCookies xui_dialog_dismiss xpp.dismiss_ui xpp.ui_dismiss xpp.xui.dismiss'):gmatch '%S+' do
  local s, ok, a, e = sent(name .. '()') eq(name, '', s) eq(name, true, ok) eq(name, nil, a) eq(name, nil, e) end
for name, v in pairs { setBTEnable = true, setCellularDataEnable = true, setVPNEnable = true, setAutoLockTime = 5, setVolumeLevel = 0.25, playAudio = '/no/such.mp3' } do local _, ok, a = sent(('%s(%q)'):format(name, v)) eq(name, true, ok) eq(name, nil, a) end
setVPNEnable(false) for _ = 1, 40 do if vpnconf.status().state == 'disconnected' then break end sys.msleep(10) end eq('VPN off again', 'disconnected', vpnconf.status().state)    -- the next test starts without
eq('volume', 'number', type(device.volume())) device.set_volume(0.5) assert(not pcall(device.set_volume, 'x'))
eq('unlockDevice', true, unlockDevice()) eq('clear.pasteboard', 'table', type(clear.pasteboard())) eq('clear_contacts_start', true, utils.clear_contacts_start())
eq('getDeviceOrient', 'table', type(getDeviceOrient()))
-- rights a PC does not have: nil or false with the reason
for name in ('clear.all_photos clearAllPhotos DelAllPhoto clearIDFAV utils.open_code_scanner cloudOcrInit cloudOcrTextEx removeAllContactsFromAB'):gmatch '%S+' do
  local a, e = call(name .. '()') assert(not a and type(e) == 'string' and #e > 5, name .. ': ' .. tostring(a) .. ' ' .. tostring(e)) end
eq('close_code_scanner', false, utils.close_code_scanner()) eq('net_ip', 'string', type((utils.net_ip())))
-- commands the original removed throw its words
for name, w in pairs { changeSpeed = 'app.set_speed_add', setDeviceOrient = 'app.set_orien' } do local ok, e = pcall(call, name .. '(1)') assert(not ok and e:find(w, 1, true), name .. ': ' .. tostring(e)) end
assert(not pcall(call, 'clearKeyChain()')) assert(not pcall(sys.killall_except_self)) assert(not pcall(sys.killall_except_self, 'x'))
-- the elements of the screen: wrong arguments; no target means no act
for _, m in ipairs { 'ui_element_builtin', "require('ui_element')" } do for _, n in ipairs { 'clear_text', 'decrease', 'increase', 'input_text', 'set_text', 'toggle' } do
  local ok, e = pcall(call, m .. '.' .. n .. '()') assert(not ok and e:find('selector or element table expected', 1, true), n .. ': ' .. tostring(e))
  local s, _, a = sent(m .. '.' .. n .. "({ label = 'x' }" .. ((n == 'input_text' or n == 'set_text') and ", 'v')" or ')')) eq(n .. ' of nothing', '', s) assert(not a or type(a) == 'string', n) end
  local ok, e = pcall(call, m .. '.set_auto_restart_call_count_threshold()') assert(not ok and e:find('r expected, got no value', 1, true), e) eq('threshold', nil, call(m .. '.set_auto_restart_call_count_threshold(1000)')) end
for _, w in ipairs { 'is_airplane_on', 'is_auto_brightness_on', 'is_bluetooth_on', 'is_mute_on', 'is_reduce_motion_slide_on' } do eq(w, 'boolean', type((call('device.' .. w .. '()')))) end
for _, w in ipairs { 'auto_brightness_on', 'mute_off', 'reduce_motion_slide_on', 'reduce_motion_slide_off', 'unlock_orien' } do local s, ok = sent('device.' .. w .. '()') eq(w, '', s) eq(w, true, ok) end
-- the direction of the picture
screen.rotate(1) eq('orientation', 'number', type(screen.orientation())) screen.rotate(0) assert(not pcall(screen.rotate, 'x'))
sys.log('MATRIX OK')
