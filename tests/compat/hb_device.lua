-- The device rows of docs/HANDBOOK-PARITY.md: number and kind of the results the handbook names, without the natives (iOS/CompatSystem.c is empty here; the host is tests/hoststub.c).
local function eq(a, b, m) if a ~= b then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
-- Setters answer nothing when it worked.
for _, n in ipairs { 'assistive_touch_on', 'assistive_touch_off', 'reduce_motion_on', 'reduce_motion_off', 'turn_on_bluetooth', 'turn_off_bluetooth', 'turn_on_wifi', 'turn_off_wifi', 'turn_on_airplane', 'turn_off_airplane', 'turn_on_data', 'turn_off_data' } do
  local ok, e = device[n]() assert(ok == nil or ok == false and type(e) == 'string', n)
end
do local v = device.front_orien() assert(math.type(v) == 'integer' and v >= 0 and v <= 4, 'front_orien') end
eq(type(device.is_screen_locked()), 'boolean', 'is_screen_locked') eq(type(device.is_orien_locked()), 'boolean', 'is_orien_locked')
-- The passcode is taken and not used, as in the original's TrollStore edition.
eq(type(device.unlock_screen('0000')), 'boolean', 'unlock_screen')
for _, n in ipairs { 'udid', 'serial_number', 'wifi_mac' } do local v, e = device[n]() assert(type(v) == 'string' or v == nil and type(e) == 'string', n) end
-- (SSID, password[, milliseconds]) -> done[, reason]; forget_wifi(SSID) -> done
do local ok, e = device.join_wifi('home', 'secret', 2000) assert(ok == true or ok == false and type(e) == 'string', 'join_wifi') ok, e = device.join_wifi('home', 'secret', 0) eq(ok, false, 'join_wifi 0 ms') eq(type(e), 'string') end
eq(type((device.forget_wifi('home'))), 'boolean', 'forget_wifi') eq(pcall(device.forget_wifi), false, 'forget_wifi()')
do local t = device.wifi_info() if t then eq(type(t.SSID), 'string', 'SSID') eq(t.ok, nil) end end
for i, a in ipairs(device.ifaddrs() or {}) do eq(type(a[1]), 'string', 'ifaddrs ' .. i) eq(type(a[2]), 'string', 'ifaddrs ' .. i) end
do local on, words = device.is_vpn_on() eq(type(on), 'boolean', 'is_vpn_on') if not on then eq(words, '', 'is_vpn_on off') end end
