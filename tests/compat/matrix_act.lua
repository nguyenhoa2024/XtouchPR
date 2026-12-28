-- Commands that press, turn or switch something: run on the PC, where the bridge records what would be pressed. No answer of the original is claimed here (nobody may press on that
-- phone); the test holds what ours sends, what it returns, and that a missing right is told as nil and a reason.
local function eq(name, want, got) if got ~= want then error(name .. ': ' .. tostring(got) .. ' instead of ' .. tostring(want), 2) end end
local function sent(f, ...) hid_start_record() local ok, a, e = pcall(f, ...) local s = hid_stop_record() return (s:gsub('\n', ';')), ok, a, e end
local HOME = 'key.down("HOMEBUTTON");key.up("HOMEBUTTON");'
eq('home_tap', HOME, (sent(device.home_tap))) eq('home_double_tap', HOME .. 'sys.msleep(120);' .. HOME, (sent(device.home_double_tap):gsub('sys%.msleep%([%d.]+%)', 'sys.msleep(120)')))
eq('hide_keyboard', 'key.down("SHOW_HIDE_KEYBOARD");key.up("SHOW_HIDE_KEYBOARD");', (sent(sys.hide_keyboard))) eq('sz hide_keyboard', 'key.down("SHOW_HIDE_KEYBOARD");key.up("SHOW_HIDE_KEYBOARD");', (sent(require 'sz'.system.hide_keyboard)))
assert(sent(lockDevice):find('key.down("LOCK");key.up("LOCK");', 1, true))
-- nothing is pressed and nothing comes back
for name, f in pairs { vibrator = device.vibrator, stop_sound = device.stop_sound, reset_idle = device.reset_idle, bottom = accelerometer.rotate_home_on_bottom, left = accelerometer.rotate_home_on_left,
  right = accelerometer.rotate_home_on_right, top = accelerometer.rotate_home_on_top, shake = accelerometer.shake, shakeDevice = shakeDevice, notifyVibrate = notifyVibrate, g_vibrator = vibrator, resetIDLETimer = resetIDLETimer,
  showFloatButton = showFloatButton, logDebug = logDebug, sysLog = sysLog, dismiss_ui = xpp.dismiss_ui, ui_dismiss = xpp.ui_dismiss, xui_dismiss = xpp.xui.dismiss } do
  local s, ok, a, e = sent(f) eq(name, '', s) eq(name, true, ok) eq(name, nil, a) eq(name, nil, e) end
for name, v in pairs { setBTEnable = true, setCellularDataEnable = true, setVPNEnable = true, setAutoLockTime = 5, setVolumeLevel = 0.25, playAudio = '/no/such.mp3' } do local _, ok, a = sent(_G[name], v) eq(name, true, ok) eq(name, nil, a) end
setVPNEnable(false) for _ = 1, 40 do if vpnconf.status().state == 'disconnected' then break end sys.msleep(10) end eq('VPN off again', 'disconnected', vpnconf.status().state)    -- the next test starts without
eq('volume', 'number', type(device.volume())) device.set_volume(0.5) assert(not pcall(device.set_volume, 'x'))
eq('getDeviceOrient', 'table', type(getDeviceOrient()))
-- rights a PC does not have: nil or false with the reason
for name, f in pairs { ['clear.all_photos'] = clear.all_photos, clearAllPhotos = clearAllPhotos, DelAllPhoto = DelAllPhoto, open_code_scanner = utils.open_code_scanner, cloudOcrInit = cloudOcrInit, cloudOcrTextEx = cloudOcrTextEx } do
  local a, e = f() assert(not a and type(e) == 'string' and #e > 5, name .. ': ' .. tostring(a) .. ' ' .. tostring(e)) end
eq('close_code_scanner', false, utils.close_code_scanner()) eq('net_ip', 'string', type((utils.net_ip())))
-- commands the original removed throw its words
for name, w in pairs { changeSpeed = 'app.set_speed_add', setDeviceOrient = 'app.set_orien' } do local ok, e = pcall(_G[name], 1) assert(not ok and e:find(w, 1, true), name .. ': ' .. tostring(e)) end
assert(not pcall(clearKeyChain)) assert(not pcall(sys.killall_except_self)) assert(not pcall(sys.killall_except_self, 'x'))
-- the elements of the screen: wrong arguments; no target means no act
local U = ui_element_builtin local E = require 'ui_element'
for _, m in ipairs { U, E } do for _, n in ipairs { 'clear_text', 'decrease', 'increase', 'input_text', 'set_text', 'toggle' } do
  local ok, e = pcall(m[n]) assert(not ok and e:find('selector or element table expected', 1, true), n .. ': ' .. tostring(e))
  local s, _, a = sent(m[n], { label = 'x' }, (n == 'input_text' or n == 'set_text') and 'v' or nil) eq(n .. ' of nothing', '', s) assert(not a or type(a) == 'string', n) end
  local ok, e = pcall(m.set_auto_restart_call_count_threshold) assert(not ok and e:find('r expected, got no value', 1, true), e) assert(not pcall(m.set_auto_restart_call_count_threshold, {})) end
-- the direction of the picture
screen.rotate(1) eq('orientation', 'number', type(screen.orientation())) screen.rotate(0) assert(not pcall(screen.rotate, 'x'))
sys.log('MATRIX OK')
