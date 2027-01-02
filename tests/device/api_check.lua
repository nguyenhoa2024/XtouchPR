-- Runs on a phone: calls every command that needs the system, prints what really happened and writes it to log/api_check.txt. `app.close` and `app.quit` answer nothing, as in the original (asked 25 Dec 2026). Changes nothing that is not put back;
-- opens Calculator (or Settings) for a few seconds. Start it from XtouchPR with "Run".
local out, target = {}, 'com.apple.calculator'
local function show(v) if type(v) == 'table' then local n = 0 for _ in pairs(v) do n = n + 1 end return 'table(' .. n .. ')' end v = tostring(v) return #v > 90 and v:sub(1, 90) .. '…' or v end
local function check(name, good, f, ...)
  local t = table.pack(pcall(f, ...)) local ok = t[1] and good(table.unpack(t, 2, t.n)) local got = {} for i = 2, t.n do got[#got + 1] = show(t[i]) end
  out[#out + 1] = (ok and 'OK   ' or 'FAIL ') .. name .. ' -> ' .. table.concat(got, ', ') sys.log(out[#out]) print((ok and 'PASS ' or 'FAIL ') .. name .. ' -> ' .. table.concat(got, ', '))
end
local function yes(v) return v == true end local function str(v) return type(v) == 'string' and v ~= '' end local function num(v) return type(v) == 'number' end local function any() return true end
check('app.bundles', function(t) return type(t) == 'table' and #t > 20 end, app.bundles)
local found = false for _, b in ipairs(app.bundles() or {}) do if b == target then found = true end end if not found then target = 'com.apple.Preferences' end
check('app.all_procs', function(t) return type(t) == 'table' and #t > 20 end, app.all_procs)
check('app.localized_name', str, app.localized_name, target) check('app.bundle_path', str, app.bundle_path, target) check('app.data_path', str, app.data_path, target) check('app.group_info', function(t) return type(t) == 'table' end, app.group_info, target)
check('app.png_data_for_bid', any, app.png_data_for_bid, target)
check('app.front_bid here', function(b) return b == app.bid() or b == 'com.apple.springboard' end, app.front_bid)      -- started from the app, or over the network with the app closed
check('sys.mgcopyanswer', str, sys.mgcopyanswer, 'ProductType') check('device.serial_number', str, function() local v, e = device.serial_number() return v and 'read, not shown' or nil, e end) check('device.udid', str, function() local v, e = device.udid() return v and 'read, not shown' or nil, e end)
check('device.is_screen_locked', function(v) return v == false end, device.is_screen_locked)
check('screen.size', function(w, h) return num(w) and num(h) end, screen.size)
local before = screen.image()
check('app.run', function(v) return v == 0 end, app.run, target) sys.msleep(3000)
check('app.front_bid there', function(b) return b == target end, app.front_bid) check('app.is_running', yes, app.is_running, target) check('app.pid_for_bid', function(p) return p ~= 0 and num(p) end, app.pid_for_bid, target)
check('app.used_memory', num, app.used_memory, target)
check('running in the background', function(n) return n >= 19 end, function() local n = 0 for _ = 1, 20 do sys.msleep(100) n = n + 1 end return n end)
check('screen.image of another app', function(d) return num(d) and d > 0.02 end, function()
  local a, w, h = screen.image(), screen.size() local d, n = 0, 0
  for y = 100, h - 100, 40 do for x = 20, w - 20, 40 do n = n + 1 if a:get_color(x, y) ~= before:get_color(x, y) then d = d + 1 end end end a:save_to_png_file(XXT_LOG_PATH and XXT_LOG_PATH .. '/api_check.png' or 'api_check.png') return d / n
end)
check('screen.ocr_text', any, screen.ocr_text, 0, 0, 0, 0)
local function changed(f) screen.unkeep() local a, w, h = screen.image(), screen.size() f() sys.msleep(1200) local b, d, n = screen.image(), 0, 0
  for y = 60, h - 60, 20 do for x = 10, w - 10, 20 do n = n + 1 if a:get_color(x, y) ~= b:get_color(x, y) then d = d + 1 end end end return d / n end
check('touch.tap in another app', function(d) return d > 0.001 end, function() local w, h = screen.size() return changed(function() touch.tap(w * 0.38, h * 0.62) sys.msleep(200) touch.tap(w * 0.62, h * 0.62) end) end)
check('touch.on/move/off in another app', any, function() local w, h = screen.size() touch.on(w * 0.5, h * 0.7):move(w * 0.5, h * 0.4):off() return true end)
-- About 1.07 s as a rule, once not yet after 1.5 s (27 Dec 2026): late and lost are told apart, by the time and by a second press.
check('key.press HOMEBUTTON', function(b, ms, second) return b == 'com.apple.springboard' and not second end, function()
  local function press() local t = sys.mtime() key.press('HOMEBUTTON') repeat sys.msleep(50) until app.front_bid() == 'com.apple.springboard' or sys.mtime() - t > 6000 return app.front_bid(), sys.mtime() - t end
  local b, ms = press() if b == 'com.apple.springboard' then return b, ms end b, ms = press() return b, ms, 'lost: only the second press was taken' end)
check('app.close', function(ok, alive) return ok == nil and alive == false end, function() local ok = app.close(target) sys.msleep(800) return ok, app.is_running(target) end)
check('app.run again', function(v) return v == 0 end, app.run, target) sys.msleep(2000)
check('app.quit', function(ok, alive) return ok == nil and alive == false end, function() local ok = app.quit(target) sys.msleep(1500) return ok, app.is_running(target) end)
check('app.open_url', function(ok, b) return ok == true and b == 'com.apple.Preferences' end, function() local ok = app.open_url('prefs:root=General') sys.msleep(2500) local b = app.front_bid() app.close('com.apple.Preferences') return ok, b end)
check('sys.alert over another app', any, function() app.run('com.apple.Preferences') sys.msleep(1500) local r = sys.alert('XtouchPR api_check', 2, 'test', 'OK') app.close('com.apple.Preferences') return r end)
-- As in the original: seen by the user, not by screen.image (0.53).
check('sys.toast is not in pictures', function(d) return d <= 0.0005 end, function() app.run(target) sys.msleep(2000) local d = changed(function() sys.toast('XtouchPR: toast over another application') end) app.close(target) return d end)
check('pasteboard', function(v) return v == 'api_check' end, function() local old = pasteboard.read() pasteboard.write('api_check') local v = pasteboard.read() pasteboard.write(old or '') return v end)
check('http.get', function(c) return c == 200 end, http.get, 'https://www.apple.com/library/test/success.html', 10)
check("require 'socket.http'", function(t) return type(t) == 'table' end, require, 'socket.http') check("require 'sqlite3'", function(t) return type(t) == 'table' end, require, 'sqlite3') check("require 'lcurl'", function(t) return type(t) == 'table' end, require, 'lcurl')
check('device.wifi_info', function(t) return type(t) == 'table' and str(t.SSID) end, function() local t, e = device.wifi_info() return t, e or (t and 'channel ' .. tostring(t.channel) .. ', ' .. tostring(t.encryption)) end) check('device.is_vpn_on', any, device.is_vpn_on) check('device.front_orien', num, device.front_orien) check('device.battery_level', num, device.battery_level)
check('assistive_touch on/off', function(a, b) return a == nil and b == nil end, function() local a = device.assistive_touch_on() sys.msleep(500) return a, device.assistive_touch_off() end)
check('reduce_motion on/off', function(a, b) return a == nil and b == nil end, function() local a = device.reduce_motion_on() sys.msleep(500) return a, device.reduce_motion_off() end)
check('device.set_name (same name)', function(v) return v == nil end, function() return device.set_name(device.name()) end)
check('device.lock_screen, is_screen_locked, unlock_screen', function(a, b) return a == true and b == true end, function() device.lock_screen() sys.msleep(2500) local a = device.is_screen_locked() device.unlock_screen() sys.msleep(1500) return a, device.is_screen_locked() == false end)
app.run(app.bid()) sys.msleep(1000)
local bad = 0 for _, l in ipairs(out) do if l:find('^FAIL') then bad = bad + 1 end end out[#out + 1] = ('%d checks, %d failed'):format(#out, bad) sys.log(out[#out])
file.writes((XXT_LOG_PATH or (XXT_HOME_PATH .. '/log')) .. '/api_check.txt', table.concat(out, '\n') .. '\n')
