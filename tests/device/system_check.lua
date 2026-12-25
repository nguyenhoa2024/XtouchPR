-- Lua/compat/system.lua on a phone. Run it in XtouchPR, not in the original. Prints PASS/FAIL per check and writes them to log/system_check.txt.
-- Reads, or changes a switch and puts it back at once. Nothing is deleted, closed, installed or restarted, and the network stays as it is (one passive Wi-Fi scan).
local out, target = {}, (XXT_LOG_PATH or file.currentdir()) .. '/system_check.txt'
local report = assert(io.open(target, 'w'))
local function show(v) if type(v) == 'table' then local n = 0 for _ in pairs(v) do n = n + 1 end return 'table(' .. n .. ')' end v = tostring(v) return #v > 80 and v:sub(1, 80) .. '…' or v end
local function check(name, good, f, ...)
  local t0, r = sys.mtime(), table.pack(pcall(f, ...)) local ms, got = sys.mtime() - t0, {} for i = 2, r.n do got[#got + 1] = show(r[i]) end
  local ok, fine = pcall(good, table.unpack(r, 2, r.n)) out[#out + 1] = ('%s %s -> %s (%d ms)'):format(r[1] and ok and fine and 'PASS' or 'FAIL', name, table.concat(got, ', '), ms) print(out[#out])
end
local function is(t) return function(v) return type(v) == t end end
local function whole(v) return math.type(v) == 'integer' end
local function yes(v) return v == true end
local P, SB = 'com.apple.Preferences', 'com.apple.springboard'
local sb = app.pid_for_bid(SB)

check('app.front_bid', function(v) return type(v) == 'string' and v:find('.', 1, true) ~= nil end, app.front_bid) check('app.pid_for_bid springboard', function(v) return whole(v) and v > 0 end, app.pid_for_bid, SB) check('app.pid_for_bid unknown', function(v) return v == 0 end, app.pid_for_bid, 'com.none.none')
check('app.run unknown', function(c, e) return c == 7 and e == 'application not found' end, app.run, 'com.none.none')
check('app.bid_for_pid', function(v) return v == SB end, app.bid_for_pid, sb) check('app.info_for_pid', function(t) return t.SBApplicationStateDisplayIDKey == SB and whole(t.SBApplicationStateProcessIDKey) end, app.info_for_pid, sb) check('app.state_for_pid', function(v) return whole(v) and v > 0 end, app.state_for_pid, sb)
check('app.bids_for_pid', is 'table', app.bids_for_pid, sys.getpid())
check('app.entitlements', function(t) return t['application-identifier'] == P end, app.entitlements, P) check('app.entitlements unknown', function(v, e) return v == nil and e == "Failed to get App's entitlements" end, app.entitlements, 'com.none.none')
check('app.idfv', function(v) return #v == 36 end, app.idfv, app.bid()) check('app.team_id', is 'string', app.team_id, P) check('app.type', function(v) return v == 'System' end, app.type, P) check('app.type springboard', function(v) return v == 'Hidden' end, app.type, SB)
check('app.plugin_info', function(t) return #t > 0 and type(t[1].bid) == 'string' and type(t[1].bundle_path) == 'string' end, app.plugin_info, P)
check('app.notification_permissions', function(t) return type(t.allowsNotifications) == 'boolean' and whole(t.pushSettings) end, app.notification_permissions, P) check('app.now_playing_bid', is 'string', app.now_playing_bid)
check('app.data_path', function(v) return v == '/var/mobile' or v == '/private/var/mobile' end, app.data_path, P)
check('app.all_procs', function(t) local me for _, p in ipairs(t) do if p.pid == sys.getpid() then me = p end end return #t > 50 and t[1].pid < t[#t].pid and me and me.uid == 501 and #me.cmd > 0 and #me.path > 0 end, app.all_procs)
check('app.lsof', function(t) for _, o in ipairs(t.openfiles) do if o.path:find('system_check.txt', 1, true) then return whole(o.fd) end end end, app.lsof, sys.getpid())      -- the report is open
check('app.png_data_for_bid', is 'string', app.png_data_for_bid, P)

check('sys.mgcopyanswer', function(v) return v == device.type() end, sys.mgcopyanswer, 'ProductType') check('sys.mgcopyanswer integer', whole, function() local v = sys.mgcopyanswer('UniqueChipID') return math.type(v) == 'integer' and 0 or nil end) check('sys.mgcopyanswer table', is 'string', function() local v = sys.mgcopyanswer('RegionInfo') return v end)
check('sys.memory_info', function(t) return whole(t.free_count) and t.vm_page_size == 16384 and t.physical_memory > 1e9 end, sys.memory_info) check('sys.location_services', is 'boolean', sys.location_services)
check('device.ifaddrs', function(t) for _, i in ipairs(t) do if i.name == 'en0' then return type(i.ip) == 'string' and type(i.mac) == 'string' end end end, device.ifaddrs)
check('device.front_orien', function(v) return v == 0 or v == 1 or v == 2 or v == 3 end, device.front_orien)
check('device.wifi_info', function(t) return type(t.SSID) == 'string' and whole(t.channel) and type(t.hidden) == 'boolean' end, device.wifi_info)
for _, n in ipairs { 'is_airplane_on', 'is_bluetooth_on', 'is_data_on', 'is_wifi_on', 'is_assistive_touch_on', 'is_reduce_motion_on', 'is_reduce_motion_slide_on', 'is_auto_brightness_on', 'is_mute_on', 'is_orien_locked' } do check('device.' .. n, function(v, e) return type(v) == 'boolean' and e == nil end, device[n]) end
-- A switch and back.
local function turn(name, on, off, is_)
  local was = device[is_]() local level = device.brightness()
  check(name, function(a, b, c, d) return a == nil and b == true and c == nil and d == true end, function() local a = device[was and off or on]() sys.msleep(300) local b = device[is_]() == not was local c = device[was and on or off]() sys.msleep(300) return a, b, c, device[is_]() == was end)
  if name == 'auto brightness' and level then device.set_brightness(level) if was then device[on]() end end
end
turn('assistive touch', 'assistive_touch_on', 'assistive_touch_off', 'is_assistive_touch_on') turn('reduce motion', 'reduce_motion_on', 'reduce_motion_off', 'is_reduce_motion_on') turn('slide transitions', 'reduce_motion_slide_on', 'reduce_motion_slide_off', 'is_reduce_motion_slide_on')
turn('mute', 'mute_on', 'mute_off', 'is_mute_on') turn('auto brightness', 'auto_brightness_on', 'auto_brightness_off', 'is_auto_brightness_on') turn('rotation lock', 'lock_orien', 'unlock_orien', 'is_orien_locked')

-- UIScreen does nothing while another application is in front.
check('brightness while another application is in front', function(a, b, c) return a and b and c end, function()
  app.run('com.apple.Preferences') sys.msleep(1500) local was = device.brightness() local other = was > 0.5 and was - 0.25 or was + 0.25
  local ok, e = device.set_brightness(other) sys.msleep(300) local now = device.brightness() device.set_brightness(was) sys.msleep(300) local back = device.brightness() key.press('HOMEBUTTON') sys.msleep(500)
  return ok == nil and e == nil, math.abs(now - other) < 0.05, math.abs(back - was) < 0.05, ('%.2f, asked %.2f, got %.2f, back %.2f %s'):format(was, other, now, back, e or '') end)

check('device.scan_wifi', function(t) return #t > 0 and type(t[1].SSID) == 'string' end, device.scan_wifi, 10000) check('device.wifi_operation_info', function(t) return t.operating == false and t.operationError == '' end, device.wifi_operation_info)
check('profile.list', is 'table', profile.list) check('profile.fetch unknown', function(v) return v == nil end, profile.fetch, 'none') check('vpnconf.list', is 'table', vpnconf.list)
check('get_call_address', is 'string', get_call_address) check('clear.idfav read', is 'string', function() local v, e = clear.idfav('read') return v and 'read, not shown' or nil, e end)
check('pasteboard.types', is 'table', pasteboard.types) check('pasteboard.dump', is 'table', pasteboard.dump)
check('sys.dismiss_alerts without an alert', function(v) return v == nil end, sys.dismiss_alerts)
check('app.pop_banner', yes, app.pop_banner, app.bid(), 'system_check', 'A banner of XtouchPR')                      -- look: a banner at the top; iOS asks for permission the first time
local bad = 0 for _, l in ipairs(out) do if l:sub(1, 4) == 'FAIL' then bad = bad + 1 end end
out[#out + 1] = ('%d checks, %d failed'):format(#out, bad) print(out[#out]) report:write(table.concat(out, '\n'), '\n') report:close()
