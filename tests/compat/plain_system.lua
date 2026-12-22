-- Without the natives (not on iOS, or refused): a reason instead of a guess, and never an error.
local function eq(a, b, m) if a ~= b then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local qq = 'com.tencent.mqq'
eq(app.bid_for_pid(501), '') eq(next(app.info_for_pid(501)), nil) eq(app.state_for_pid(501), 0) eq(app.idfv(qq), nil) eq(#app.plugin_info(qq), 0) eq(app.now_playing_bid(), '')
for _, f in ipairs { function() return app.set_badge(qq, '1') end, device.lock_orien, device.mute_on, device.auto_brightness_off, device.disconnect_wifi, device.start_scan_wifi, sys.halt, sys.dismiss_alerts, function() return sys.set_locale('vi_VN') end } do local ok, e = f() eq(ok, false) eq(type(e), 'string') end
for _, f in ipairs { device.scan_wifi, function() return app.lsof(501) end, clear.idfav, function() return clear.idfav('read') end } do local v, e = f() eq(v, nil) eq(type(e), 'string') end
eq(#device.list_scanned_wifi(), 0) eq(device.wifi_operation_info().operating, false) eq(device.is_wifi_on(), true) eq(device.is_orien_locked(), true) eq(select('#', clear.memory()), 0) eq(#profile.list(), 0) eq(device.join_wifi('home', 'x'), true)
