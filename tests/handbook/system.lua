-- Other applications and the device through the system gateway (tests/handbook.c plays the system: QQ runs as 501 and is in front, com.idle is installed only).
local function eq(a, b, m) if a ~= b then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local qq = 'com.tencent.mqq'
eq(app.front_bid(), qq) eq(app.front_pid(), 501) eq(app.is_running(qq), true) eq(app.is_running('com.idle'), false) eq(app.pid_for_bid('com.idle'), 0)
eq(math.type(app.pid_for_bid(qq)), 'integer') eq(app.run(qq), 0) eq(math.type(app.run(qq)), 'integer') eq(app.run('com.none'), 7) eq(#app.bundles(), 3)
eq(app.bundle_path(qq), '/b/QQ.app') eq(app.data_path(qq), '/d/qq') eq(app.localized_name(qq), 'QQ') eq(app.group_info(qq)['group.qq'], '/g/qq') eq(app.used_memory(qq), 100.0) eq(app.used_memory(501), 100.0)
eq(app.bundle_path('com.none'), nil) eq(app.data_path('com.none'), nil) eq(app.localized_name('com.none'), nil) eq(next(app.group_info('com.none')), nil) eq(app.used_memory('com.idle'), 0.0)
local p = app.all_procs() eq(p[2].name, 'SpringBoard') eq(p[2].pid, 60) eq(math.type(p[1].pid), 'integer')
local function silent(...) if select('#', ...) ~= 0 then error('results: ' .. table.concat({ tostring((...)), tostring((select(2, ...))) }, ' '), 2) end end silent(app.close(qq)) silent(app.close('com.idle')) silent(app.close(501)) silent(app.quit(qq)) app.quit('*') eq(sys.kill(501, 9), 0) eq(select('#', sys.killall(9, 'QQ', 'none')), 0)
eq(sys.mgcopyanswer('SerialNumber'), 'F17') eq(device.serial_number(), 'F17') eq(sys.mgcopyanswer('Nothing'), nil) eq(device.is_screen_locked(), false) eq(device.unlock_screen(), true)
eq(clear.app_data(qq), true) eq(app.uninstall(qq), true) eq(app.uninstall(app.bid()), true, 'whatever the script names')
for _, f in ipairs { app.run, app.close, app.quit, app.is_running, app.pid_for_bid, app.group_info, clear.app_data, app.uninstall, sys.mgcopyanswer } do eq(pcall(f), false, 'argument needed') end
for _, n in ipairs { 'turn_on_wifi', 'turn_off_wifi', 'turn_on_bluetooth', 'turn_off_bluetooth', 'turn_on_airplane', 'turn_off_airplane', 'turn_on_data', 'turn_off_data', 'assistive_touch_on', 'assistive_touch_off', 'reduce_motion_on', 'reduce_motion_off' } do eq(select('#', device[n]()), 0, n) end
eq(select('#', device.set_name('phone')), 0) eq(pcall(device.set_name, ''), false) eq(select('#', device.set_autolock_time(0)), 0) eq(pcall(device.set_autolock_time, -1), false) local w = device.wifi_info() eq(w.SSID, 'home') eq(math.type(w.channel), 'integer') eq(w.hidden, false) eq(w.ok, nil)
