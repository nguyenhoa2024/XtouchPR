-- Lua/compat/system.lua with the natives of tests/compat/system_host.h. Messages and values marked [o] were observed in the original on 2026-12-23 (1.3.8-20260402100402, iOS 15.8.8).
local function eq(a, b, m) if a ~= b or math.type(a) ~= math.type(b) then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function err(want, f, ...) local r = table.pack(pcall(f, ...)) eq(r[1], false, want) eq(r[2], want) end
local qq, none = 'com.tencent.mqq', 'com.none.none'
-- [o] argument errors
err("bad argument #1(pid) to 'app.bid_for_pid' (number expected, got no value)", app.bid_for_pid) err("bad argument #1(pid) to 'app.bid_for_pid' (number expected, got string)", app.bid_for_pid, '60')
err("bad argument #1 to 'app.bids_for_pid' (number expected, got no value)", app.bids_for_pid) err("bad argument #1 to 'app.info_for_pid' (number expected, got string)", app.info_for_pid, 'x') err("bad argument #1 to 'app.state_for_pid' (number expected, got no value)", app.state_for_pid)
for _, n in ipairs { 'entitlements', 'idfv', 'team_id', 'type', 'notification_permissions', 'plugin_info', 'group_info', 'localized_name', 'png_data_for_bid', 'launch', 'set_badge', 'pop_banner' } do err(("bad argument #1 to 'app.%s' (string expected, got table)"):format(n), app[n], {}) end
for _, n in ipairs { 'is_running', 'pid_for_bid', 'run', 'bundle_path', 'data_path' } do err(("bad argument #1(bundle_id) to 'app.%s' (string expected, got table)"):format(n), app[n], {}) err(("bad argument #1(bundle_id) to 'app.%s' (string expected, got number)"):format(n), app[n], 1.5) end
for _, n in ipairs { 'is_running', 'pid_for_bid', 'run' } do err(("bad argument #1(bundle_id) to 'app.%s' (string expected, got no value)"):format(n), app[n]) end
err("bad argument #1(bid_or_pid) to 'app.close' (string.number expected, got no value)", app.kill) err("bad argument #1(bid_or_pid) to 'app.uninstall' (string.number expected, got table)", app.uninstall, {}) err("bad argument #1(bid_or_pid) to 'app.reinstall' (string.number expected, got no value)", app.reinstall)
err("bad argument #1(bid_or_pid) to 'app.used_memory' (string.number expected, got table)", app.used_memory, {}) err("bad argument #1(path) to 'app.install' (string expected, got no value)", app.install) err("bad argument #1(url or bid) to 'app.open_url' (string expected, got table)", app.open_url, {})
err("bad argument #2 to 'app.set_badge' (string expected, got no value)", app.set_badge, qq) err("bad argument #1 to 'app.lsof' (number expected, got no value)", app.lsof) err("bad argument #1 to 'app.lsof' (number expected, got table)", app.lsof, {})
err("bad argument #1(callinfo) to 'app.eval' (table.function expected, got no value)", app.eval) local GONE = sys.interface_language() == 'vi' and ' đã bị xóa vì lý do chính sách' or ' has been removed for policy reasons'      -- in the language of the interface
err('app.eval' .. GONE, app.eval, {}) err('gps.fake' .. GONE, gps.fake) err('gps.clear' .. GONE, gps.clear)
for _, n in ipairs { 'inject', 'mem_base_address', 'mem_read', 'set_speed_add', 'views_info', 'shake', 'set_orien' } do err('app.' .. n .. GONE, app[n]) end
err("bad argument #1 to 'device.set_name' (string expected, got no value)", device.set_name) eq(select('#', device.set_autolock_time()), 0) err("bad argument #1 to 'device.set_autolock_time' (number expected, got table)", device.set_autolock_time, {})
err("bad argument #1 to 'setBacklightLevel' (number expected, got no value)", device.set_brightness) err("bad argument #1 to 'setVolumeLevel' (number expected, got table)", device.set_volume, {}) err("bad argument #1(file_name) to 'device.play_sound' (string expected, got no value)", device.play_sound)
err("bad argument #1 to 'device.forget_wifi' (string expected, got table)", device.forget_wifi, {}) err("bad argument #1(SSID non-empty) to 'device.join_wifi_safe' (string expected, got no value)", device.join_wifi) err("bad argument #1(SSID non-empty) to 'device.join_wifi_unsafe' (string expected, got no value)", device.join_wifi_unsafe)
err("bad argument #1 to 'device.start_join_wifi' (string expected, got no value)", device.start_join_wifi) err("bad argument #1(width) to 'device.change_resolution' (integer expected, got no value)", device.change_resolution)
err("bad argument #1(contacts) to 'utils.add_contacts' (table expected, got no value)", utils.add_contacts) err("bad argument #1 to 'utils.add_contacts_start' (string expected, got table)", utils.add_contacts_start, {}) err("bad argument #1(path) to 'utils.video_to_album' (string expected, got no value)", utils.video_to_album)
for _, n in ipairs { 'install', 'import', 'fetch' } do err(("bad argument #1 to 'profile.%s' (string expected, got no value)"):format(n), profile[n]) end err("bad argument #1 to 'profile.list' (number expected, got table)", profile.filter, {})
for _, n in ipairs { 'notifyMessage', 'notifyVoice', 'saveImageToAlbum', 'saveVideoToAlbum' } do err("bad argument #1 to '?' (string expected, got no value)", _G[n]) end err("bad argument #1 to '?' (table expected, got no value)", imageOperMerge) err("bad argument #1 to '?' (table expected, got no value)", addContactToAB)
err("bad argument #1(x) to 'accelerometer.simulate' (number expected, got table)", accelerometer.simulate, {}) err("bad argument #1 to 'sys.MGCopyAnswer' (string expected, got no value)", sys.mgcopyanswer) err("bad argument #1(root_dir) to 'sys.free_disk_space' (opt.string expected, got table)", sys.free_disk_space, {})
err("bad argument #1(new_idfavs) to 'clear.idfav' (opt.string expected, got table)", clear.idfav, {}) err("bad argument #1 to 'vpnconf.select' (string expected, got no value)", vpnconf.select)
do local ok, e = pcall(function() app.run() end) assert(not ok and e:match('^[^:]+:%d+: bad argument #1%(bundle_id%)'), e) end      -- the position is the script's line
-- [o] values for what does not exist
eq(app.bid_for_pid(501), qq) eq(app.bid_for_pid(1), '') eq(app.bid_for_pid(999999), '') eq(next(app.bids_for_pid('60')), nil) eq(app.info_for_pid('501').SBApplicationStateKey, 8) eq(next(app.info_for_pid(1)), nil) eq(app.state_for_pid(501), 8) eq(app.state_for_pid(1), 0)
for n, m in pairs { entitlements = 'entitlements', idfv = 'IDFV', team_id = 'team ID', type = 'type' } do local v, e = app[n](none) eq(v, nil) eq(e, "Failed to get App's " .. m) assert(app[n](qq)) end do local v, e = app.localized_name(none) eq(v, nil) eq(e, "Failed to get App's localized name") end
eq(#app.plugin_info(none), 0) eq(app.plugin_info(qq)[1].bid, 'com.tencent.mqq.share') eq(app.notification_permissions(none), nil) eq(app.now_playing_bid(), '')
do local c, e = app.run(none) eq(c, 7) eq(e, 'application not found') c, e = app.launch(none) eq(c, 7) eq(e, 'application not found') eq(app.launch(qq), 0) eq(select('#', app.run(qq)), 1) end
do local ok, e = app.uninstall(none) eq(ok, false) eq(e, 'Invalid bundle identifier') ok, e = app.reinstall(none) eq(ok, false) eq(e, 'Invalid bundle identifier') ok, e = app.install('/none.ipa') eq(ok, false) eq(e, '//none.ipa: No such file or directory') end
do local t, e = app.lsof(none) eq(t, nil) eq(e, 'Invalid process id: 0') t = app.lsof(501) eq(t.openfiles[1].path, '/f') eq(#t.opensockets, 0) end
eq(app.front_bid(), qq) eq(app.front_pid(), 501) eq(app.is_running(none), false) eq(app.pid_for_bid(none), 0) eq(app.is_running(app.bid()), false)      -- the application, not the process that runs the script
eq(sys.mgcopyanswer('ProductType'), 'iPhone8,1') eq(sys.MGCopyAnswer('UniqueChipID'), 1 << 50) eq(sys.mgcopyanswer('main-screen-scale'), 2.0) eq(sys.mgcopyanswer(5), nil) eq(sys.free_disk_space('/none'), 0.0) eq(math.type(sys.time()), 'float') eq(sys.port(), 46952)
do local on, what = device.is_vpn_on() if not on then eq(what, '') end local t = device.ifaddrs() eq(t[1].name, t[1][1]) eq(t[1].ip, t[1][2]) end
do local v, e = profile.install('none') eq(v, nil) eq(e, 'The file “none” couldn’t be opened because there is no such file.') v, e = profile.import('/none.mobileconfig') eq(e, 'The file “none.mobileconfig” couldn’t be opened because there is no such file.') eq(profile.fetch('none'), nil) eq(select('#', profile.remove('none')), 0) end
do local a = utils.launch_args() eq(a.type, 'spawn') eq(a.path, '') eq(a.spawn_args, '') eq(next(a.envp), nil) end eq(vpnconf.create{}, false) eq(vpnconf.status().text, 'Not Connected')
eq(XXT_PKG_TYPE, 'trollstore') eq(XXT_INTER_NAME, '1ferver') eq(JB_ROOT_DIR, '/') eq(ROOT_USR_BIN_PATH, '/usr/bin') eq(XXTHomeDirectory(), XXT_HOME_PATH .. '/')
for _, n in ipairs { 'answer_call', 'reject_call' } do eq(select('#', _G[n]()), 0) end eq(get_call_address(), '') eq(utils.video_to_album('/none.mp4'), false)
-- badge, switches, waiting operations
eq(select('#', app.set_badge(qq, 7)), 0) eq(_test_badge(), '7') app.set_badge(qq, '0') eq(_test_badge(), '') eq(select('#', app.set_badge(none, '1')), 0)
for _, n in ipairs { 'mute', 'reduce_motion_slide' } do local is = 'is_' .. n .. '_on' eq(device[is](), false) eq(select('#', device[n .. '_on']()), 0) eq(device[is](), true) eq(select('#', device[n .. '_off']()), 0) eq(device[is](), false) end
eq(select('#', device.lock_orien()), 0) eq(device.is_orien_locked(), true) eq(select('#', device.unlock_orien()), 0) eq(device.is_orien_locked(), false) eq(device.auto_brightness_on(), false) eq(device.is_auto_brightness_on(), false) eq(type(select(2, device.auto_brightness_on())), 'string')
eq(device.is_airplane_on(), false) eq(device.is_bluetooth_on(), true) eq(device.airplane_mode_on, device.turn_on_airplane) eq(device.wifi_off, device.turn_off_wifi) eq(device.vpn_on, device.turn_on_vpn) eq(device.reset_resolution(), false) eq(device.change_resolution(750, 1334), false)
eq(device.scan_wifi()[1].SSID, 'home') eq(device.list_scanned_wifi()[1].channel, 36) eq(device.join_wifi('home', 'secret'), true) do local ok, e = device.join_wifi_unsafe('elsewhere', '') eq(ok, false) eq(e, 'Wi-Fi: network not found') end eq(device.join_wifi('home', '', 0), false) eq(device.disconnect_wifi(), false)
do local t = device.wifi_operation_info() eq(t.operating, false) eq(t.associating, false) eq(t.operationError, 'Wi-Fi: network not found') eq(device.start_scan_wifi(), true) local ok, e = device.start_scan_wifi() eq(ok, false) assert(e) while device.wifi_operation_info().operating do sys.msleep(1) end end
eq(sys.set_language('vi-VN'), true) eq(sys.set_language(''), false) eq(sys.set_location_services(true), false) eq(app.set_tcc(qq, 'kTCCServiceCamera', 2), false)
do local p = file.currentdir() .. '/x.mobileconfig' file.write(p, 'data') eq(profile.install(p), 'test.profile') local l = profile.list() eq(#l, 1) eq(getmetatable(l) ~= nil, true) local d = l[1] eq(d.PayloadIdentifier, 'test.profile') eq(d.PayloadDisplayName, 'Test') eq(d.InstallDate, 'Date<|:|>2025-12-28T05:33:20.250Z') eq(d.PayloadContent[1].PayloadExpirationDate, 'Date<|:|>2025-12-28T05:33:20.500Z') eq(d.identifier, nil)
  d = profile.fetch('test.profile') eq(d.PayloadIdentifier, 'test.profile') eq(d.identifier, 'test.profile') eq(d.displayName, 'Test') eq(d.data, 'data') eq(d.installDate, 1766900000.25) eq(d.InstallDate, 'Date<|:|>2025-12-28T05:33:20.250Z') profile.clear() eq(#profile.list(), 0) file.remove(p) end
do
  local p = file.currentdir() .. "/legacy.mobileconfig"
  file.write(p, "legacy") eq(profile.install(p), "legacy") file.remove(p)
  local d = profile.list()[1]
  eq(d.PayloadIdentifier, "legacy") eq(d.PayloadDisplayName, "Old") eq(d.data, nil)
  eq(d.InstallDate, "Date<|:|>2025-12-28T05:33:20.250Z")
  d = profile.fetch("legacy") eq(d.PayloadIdentifier, "legacy") eq(d.data, "raw") eq(d.installDate, 1766900000.25)
  profile.clear()
end
eq(app.pop_banner(qq, 'QQ', 'text'), true)
