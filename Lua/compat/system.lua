-- Applications, device settings, profiles, notifications, albums, contacts. See compat.h.
-- N holds the natives of iOS/CompatSystem.c and is empty elsewhere: every function falls back to the handbook's version or answers with the reason.
-- Argument errors are worded as in the original (observed 2026-12-23, version 1.3.8-20260402100402). Names marked "assumed" were not observed.
local P, N = ...
local error = P.error                                                    -- names functions as the calling line does (Lua/handbook/handbook.lua)
local json, msleep = json, sys.msleep
local function add(t, k, v) if t[k] == nil then t[k] = v end end
if N.array_metatable then N.array_metatable(json.array_mt) end P.no_limit = N.no_limit
local function list(t) return setmetatable(t, json.array_mt) end
local function date_text(v) return ('Date<|:|>%s.%03dZ'):format(os.date('!%Y-%m-%dT%H:%M:%S', math.floor(v + 0.0005)), math.floor((v + 0.0005) % 1 * 1000)) end      -- how the original writes a date

-- ---------- arguments ----------
-- Level 3 is the caller of the public function: the helpers below reach `bad` by a tail call, so they must be called by the public function itself. `label` is the parameter name some of the original's messages contain; those functions take no number for a string.
local function bad(fn, i, label, want, ...)
  error(("bad argument #%d%s to '%s' (%s expected, got %s)"):format(i, label and '(' .. label .. ')' or '', fn, want, select('#', ...) < i and 'no value' or type((select(i, ...)))), 3)
end
local function called(fn) local i = debug.getinfo(2, 'n') return i and i.name and i.namewhat ~= '' and i.name or fn end      -- a C function of the original: the name in the calling line, `fn` through pcall
local function text(fn, i, label, ...)
  local v = select(i, ...) if type(v) == 'string' then return v end
  if type(v) == 'number' and not label then return tostring(v) end return bad(fn, i, label, 'string', ...)
end
local function number(fn, i, label, ...)
  local v = select(i, ...) if type(v) == 'number' then return v end
  local n = not label and type(v) == 'string' and tonumber(v) if n then return n end return bad(fn, i, label, 'number', ...)
end
local function pid_of(fn, ...)                                                     -- a process number: 1.5 is an error of the argument, as in the original
  local v = number(fn, 1, fn == 'app.bid_for_pid' and 'pid' or nil, ...) local n = math.tointeger(v) if n then return n end
  error(("bad argument #1 to '%s' (number has no integer representation)"):format(fn == 'app.bid_for_pid' and '?' or fn), 3)
end
local function id_or_pid(fn, ...)
  local v = ... if type(v) == 'string' then return v end
  if type(v) == 'number' then local n = math.tointeger(v) if n then return n end error("bad argument #1 to '?' (number has no integer representation)", 3) end
  return bad(fn, 1, 'bid_or_pid', 'string.number', ...)
end

-- ---------- host calls that take long or need the main thread ----------
local function ask(kind, spec)
  local req = json.encode(spec or json.EMPTY_OBJECT) if not req then return nil, kind .. ': bad arguments' end
  local job <close>, why = P.dialog(kind, req, true) if not job then return nil, why end
  local wait = job.wait if not (wait and wait(job, 20)) then while not job:done() do msleep(5) end end
  local raw, why2 = P.dialog_result(job) if not raw then return nil, why2 end
  local t = json.decode(raw, false) if type(t) ~= 'table' then return nil, kind .. ': no answer' end
  if not t.ok then return nil, t.error or kind .. ': refused' end t.ok = nil return t
end
local function missing(fn) return fn .. ': chỉ có trên iOS, hoặc hệ thống từ chối' end
local function gone(fn) return fn .. (sys.interface_language():sub(1, 2) == 'vi' and ' đã bị xóa vì lý do chính sách' or ' has been removed for policy reasons') end P.gone = gone      -- in the language of the interface, as in the original
local function removed(fn) return P.textfn(function() error(gone(fn), 3) end, 0, fn) end                -- a C function there: the calling line is in front, also in `return app.inject()`

-- ---------- app ----------
do
  local old = {} for k, v in pairs(app) do old[k] = v end
  local function info(bid, what, more_) if N.app then return N.app(bid, what, more_) end end
  local function known(bid) if N.app then return N.app(bid, 'bundle') ~= nil end return old.bundle_path(bid) ~= nil end
  if N.front then
    function app.front_bid() local b = N.front() if b then return b end return old.front_bid() end
    function app.pid_for_bid(...) local bid = text('app.pid_for_bid', 1, 'bundle_id', ...) return N.pid(bid) end
    function app.is_running(...) local bid = text('app.is_running', 1, 'bundle_id', ...) return N.pid(bid) ~= 0 end
    function app.front_pid() local bid = app.front_bid() if not bid or bid == 'com.apple.springboard' or bid == 'com.apple.backboardd' then return 0 end return app.pid_for_bid(bid) end
  else
    function app.pid_for_bid(...) return old.pid_for_bid(text('app.pid_for_bid', 1, 'bundle_id', ...)) end
    function app.is_running(...) return old.is_running(text('app.is_running', 1, 'bundle_id', ...)) end
  end
  function app.bundle_path(...) if select('#', ...) == 0 then return old.bundle_path() end local bid = text('app.bundle_path', 1, 'bundle_id', ...) local p, e = old.bundle_path(bid) if not p then p = info(bid, 'bundle') end if p then return p end if e == nil then return nil end return nil, e end      -- without an argument: this app, an extension
  function app.data_path(...)
    if select('#', ...) == 0 then return old.data_path() end
    local bid = text('app.data_path', 1, 'bundle_id', ...) local p, e = old.data_path(bid) if not p then p = info(bid, 'home') end      -- a system application without a container: /var/mobile
    if p or e == nil then return p end return nil, e
  end
  -- What the home screen can show: without services and view services, as in the original.
  function app.bundles()
    local all = N.apps and N.apps() if not all then return old.bundles() end
    local out, have = {}, {} for _, a in ipairs(all) do if a.id then have[a.id] = true if not a.hidden and a.id ~= 'com.apple.webapp' then out[#out + 1] = a.id end end end
    for _, id in ipairs(N.shown and N.shown() or {}) do if not have[id] then out[#out + 1] = id end end return list(out)                                  -- those a jailbreak hides from the list
  end
  -- English on every phone, as in the original ("Calculator", "Settings"): its own program knows only English and Chinese, and iOS chooses the names of others by that.
  function app.localized_name(...)
    local bid, lang = text('app.localized_name', 1, nil, ...), sys.language() or '' local n, e = info(bid, 'name_in', lang:find('^zh') and lang or 'en') if not n then n, e = old.localized_name(bid) end
    if n then return n end return nil, e or "Failed to get App's localized name"
  end
  function app.group_info(...)
    local bid = text('app.group_info', 1, nil, ...) local home = info(bid, 'bundle') if home and home:find('^/Applications/') and not info(bid, 'data') then return list({}) end      -- a part of the system without a container of its own: the groups belong to others (Settings: those of Mail)
    return old.group_info(bid)
  end
  function app.png_data_for_bid(...)
    local bid = text('app.png_data_for_bid', 1, nil, ...) local data = N.icon and N.icon(bid, screen.scale_factor() or 2) if data then return data end return old.png_data_for_bid(bid)      -- the empty icon for an application that is not there, as in the original
  end
  function app.used_memory(...) if select('#', ...) == 0 then return old.used_memory() end return old.used_memory(id_or_pid('app.used_memory', ...)) end      -- not running: 0.0
  -- Nothing comes back when it is done, as in the original; a reason stays.
  function app.close(...) local ok, e = old.close(id_or_pid('app.close', ...)) if ok ~= true then return ok, e end end
  function app.quit(...) local ok, e = old.quit(text('app.quit', 1, nil, ...)) if ok ~= true then return ok, e end end
  app.kill = app.close
  function app.open_url(...) if type((...)) == 'number' then return old.open_url(tostring((...))) end return old.open_url(text('app.open_url', 1, 'url or bid', ...)) end
  local function start(bid)
    local code, e = old.run(bid) if code == 0 then return 0 end
    if code == 7 then return 7, 'application not found' end return code, e or 'launch failed'
  end
  function app.run(...) return start(text('app.run', 1, 'bundle_id', ...)) end
  function app.launch(...) return start(text('app.launch', 1, nil, ...)) end
  local function bid_of(v) if type(v) == 'number' then return app.bid_for_pid(v) end return v end
  function app.uninstall(...)                                                                          -- XtouchPR too, when a script names it
    local bid = bid_of(id_or_pid('app.uninstall', ...)) if bid ~= old.bid() and not known(bid) then return false, 'Invalid bundle identifier' end
    local ok, e = old.uninstall(bid) if ok then return true end
    local done, why, code = P.root('package', { ['do'] = 'uninstall', bid = bid }) if done then return true end return false, code ~= 2 and code ~= -1 and why or e      -- 2: no TrollStore
  end
  function app.reinstall(...)                                                                          -- the original's way (keeping data) is not documented and cannot be done safely here
    local bid = bid_of(id_or_pid('app.reinstall', ...)) if not known(bid) then return false, 'Invalid bundle identifier' end return false, 'app.reinstall: không hỗ trợ; hãy dùng app.install với gói IPA'
  end
  -- The version inside the package, to skip what is not newer. nil, reason = no application package.
  local function package_info(path)
    local z, e = zip.open(path) if not z then return nil, tostring(e) end
    local function read_info()
      for i = 1, z:count() do
        local name = z:name(i)
        if name and name:match('^Payload/[^/]+%.app/Info%.plist$') then return z:read(i) end
      end
      return nil, 'no Payload/*.app/Info.plist'
    end
    local ok, raw, why = pcall(read_info)
    z:close()
    if not ok then return nil, tostring(raw) end
    local t = raw and plist.load(raw)
    if type(t) ~= 'table' then return nil, tostring(why or 'Info.plist') end
    return t
  end
  local function newer(a, b)
    a, b = tostring(a or ''):gmatch('%d+'), tostring(b or ''):gmatch('%d+')
    while true do local x, y = a(), b() if not x and not y then return false end x, y = tonumber(x) or 0, tonumber(y) or 0 if x ~= y then return x > y end end
  end
  function app.install(...)
    local path = text('app.install', 1, 'path', ...) local force = select(2, ...)
    if not file.exists(path) then return false, ('/%s: No such file or directory'):format(path) end
    local ok, t, e = pcall(package_info, path) if not ok or not t then return false, path .. ': ' .. tostring(ok and e or t) end
    if force ~= true and N.app then local have = N.app(tostring(t.CFBundleIdentifier), 'version') if have and not newer(t.CFBundleShortVersionString or t.CFBundleVersion, have) then return false, ('%s %s is already installed'):format(t.CFBundleIdentifier, have) end end
    -- TrollStore signs what installd refuses, so it is asked first: installd takes the file away even when it refuses it. Without TrollStore, or for a package from the App Store (encrypted): installd.
    local by_store, why, code = P.root('package', { ['do'] = 'install', path = sys.realpath(path) or path, force = force == true }) if by_store then return true end
    if code ~= -1 and code ~= 2 and code ~= 8 then return false, why end
    local done, why2 = ask('sys_install', { path = P.readable(path) }) if done then return true end return false, why2
  end

  function app.bid_for_pid(...) local pid = pid_of('app.bid_for_pid', ...) return pid == sys.getpid() and old.bid() or N.process and N.process(pid).SBApplicationStateDisplayIDKey or '' end
  function app.bids_for_pid(...) local pid = pid_of('app.bids_for_pid', ...) return N.bids and N.bids(pid) or {} end
  function app.info_for_pid(...) local pid = pid_of('app.info_for_pid', ...) return N.process and N.process(pid) or {} end
  function app.state_for_pid(...) local pid = pid_of('app.state_for_pid', ...) return N.state and N.state(pid) or 0 end
  for name, w in pairs { entitlements = { 'entitlements', "Failed to get App's entitlements" }, idfv = { 'idfv', "Failed to get App's IDFV" }, team_id = { 'team', "Failed to get App's team ID" }, type = { 'type', "Failed to get App's type" } } do
    local fn = 'app.' .. name
    app[name] = function(...) local v = info(text(fn, 1, nil, ...), w[1]) if v == nil then return nil, w[2] end return v end
  end
  function app.plugin_info(...) return list(info(text('app.plugin_info', 1, nil, ...), 'plugins') or {}) end
  function app.notification_permissions(...) local bid = text('app.notification_permissions', 1, nil, ...) return N.notifications and N.notifications(bid) or nil end
  function app.now_playing_bid() return N.playing and N.playing() or '' end
  function app.set_badge(...)                                                                          -- '' or '0' takes the badge away. Nothing is returned, as in the original. iOS 15 has no call for it any more: neither the original nor this shows a badge there
    local bid, value = text('app.set_badge', 1, nil, ...), text('app.set_badge', 2, nil, ...) if N.badge then N.badge(bid, value == '0' and '' or value) return end return false, missing('app.set_badge')
  end
  if N.procs then function app.all_procs() local t = N.procs() if not t then local e t, e = old.all_procs() if not t then return t, e end end return list(t) end end
  function app.lsof(...)
    local who = ... if type(who) == 'string' then who = app.pid_for_bid(who) or 0 else who = pid_of('app.lsof', ...) end      -- a text is always an identifier, also "5"
    local pid = who if pid <= 0 then return nil, 'Invalid process id: ' .. pid end
    local t = N.lsof and N.lsof(pid) if not t then return nil, missing('app.lsof') end
    list(t.openfiles) list(t.opensockets) return t
  end
  -- The original needs another package for this and shows the banner as `bid`. Here it is a notification of XtouchPR; the application's name is put in front of the title.
  function app.pop_banner(...)
    local bid, title, body = text('app.pop_banner', 1, nil, ...), text('app.pop_banner', 2, nil, ...), text('app.pop_banner', 3, nil, ...)
    local name = bid ~= old.bid() and known(bid) and app.localized_name(bid) if name and name ~= title then title = name .. ': ' .. title end
    local ok, e = ask('sys_banner', { title = title, body = body }) if ok then return true end return false, e
  end
  -- Commands the original itself no longer has.
  for _, n in ipairs { 'inject', 'mem_base_address', 'mem_find', 'mem_read', 'mem_write', 'set_speed_add', 'set_orien', 'shake', 'views_info' } do app[n] = removed('app.' .. n) end
  function app.eval(...) local v = ... if math.type(v) == 'integer' then error("bad argument #1(callinfo) to 'app.eval' (table.function expected, got integer)", 2) end if type(v) ~= 'table' and type(v) ~= 'function' then bad('app.eval', 1, 'callinfo', 'table.function', ...) end error(gone('app.eval'), 2) end
  function app.set_tcc(...) text('app.set_tcc', 1, nil, ...) return false, 'app.set_tcc: XtouchPR không đổi quyền riêng tư của ứng dụng; hãy đổi trong Cài đặt' end
  gps = gps or {} gps.fake, gps.clear = removed('gps.fake'), removed('gps.clear')
end

-- ---------- device ----------
do
  local old = {} for k, v in pairs(device) do old[k] = v end
  for short, long in pairs { airplane_mode = 'airplane', bluetooth = 'bluetooth', data = 'data', wifi = 'wifi', vpn = 'vpn' } do device[short .. '_on'], device[short .. '_off'] = old['turn_on_' .. long], old['turn_off_' .. long] end
  -- Another application or the user may change these at any time: always read.
  local function state(fn, name) return function()
    if N.switch then local v = N.switch(name) if v == nil then return false, missing(fn) end return v end
    local t, e = ask('sys_switch', { name = name, value = -1 }) if not t then return false, e end return t.on == true
  end end
  for fn, name in pairs { is_airplane_on = 'airplane', is_data_on = 'data', is_wifi_on = 'wifi', is_assistive_touch_on = 'assistive', is_reduce_motion_on = 'motion', is_reduce_motion_slide_on = 'slide', is_auto_brightness_on = 'auto_brightness', is_mute_on = 'mute', is_orien_locked = 'rotation' } do device[fn] = state('device.' .. fn, name) end
  function device.is_bluetooth_on() local t, e = ask('sys_switch', { name = 'bluetooth', value = -1 }) if not t then return false, e end return t.on == true end
  local function put(fn, name, on) return function()
    local v if N.switch then v = N.switch(name, on) end if v == nil then return false, missing(fn) end
    if v ~= on then return false, fn .. ': hệ thống không đổi trạng thái' end
  end end
  for fn, name in pairs { reduce_motion_slide = 'slide', auto_brightness = 'auto_brightness', mute = 'mute' } do device[fn .. '_on'], device[fn .. '_off'] = put('device.' .. fn .. '_on', name, true), put('device.' .. fn .. '_off', name, false) end
  device.lock_orien, device.unlock_orien = put('device.lock_orien', 'rotation', true), put('device.unlock_orien', 'rotation', false)
  function device.front_orien() if N.front_orien then local v = N.front_orien() if v then return v end end return old.front_orien() end
  function device.ifaddrs(...)
    local only = ... if only ~= nil and type(only) ~= 'string' and type(only) ~= 'number' then bad('device.ifaddrs', 1, nil, 'string', ...) end
    local t = old.ifaddrs() local mac = N.macs and N.macs() or {}
    for _, i in ipairs(t or {}) do i.name, i.ip, i.mac = i[1], i[2], mac[i[1]] end return t
  end
  -- Home: the names the original has besides key.press('HOMEBUTTON').
  function device.home_tap() local ok, e = key.press('HOMEBUTTON') if not ok then return false, e end end
  function device.home_double_tap() local ok, e = key.press('HOMEBUTTON') if not ok then return false, e end msleep(120) ok, e = key.press('HOMEBUTTON') if not ok then return false, e end end

  -- What the system refuses to this user is asked again by root (iOS/RootSystem.c, "setting"), which looks at the result.
  local function or_root(ok, e, name, value, words) if ok then return true end local t, why, code = P.root('setting', { name = name, value = value, text = words }) if t then return true end return false, code == -1 and e or why end
  -- The original returns nothing from the functions that set something. Here the reason is returned when it could not be done.
  local function done(ok, e) if not ok and e ~= nil then return false, e end end
  for _, n in ipairs { 'wifi', 'airplane', 'data' } do for how, v in pairs { on = 1, off = 0 } do
    local full, short, first = 'turn_' .. how .. '_' .. n, (n == 'airplane' and 'airplane_mode' or n) .. '_' .. how, old['turn_' .. how .. '_' .. n]
    device[full] = function() local ok, e = first() return done(or_root(ok, e, n, v)) end device[short] = device[full]
  end end
  function device.set_brightness(...) local v = number(called('setBacklightLevel'), 1, nil, ...) if N.switch and N.switch('auto_brightness') then N.switch('auto_brightness', false) end local ok, e = old.set_brightness(v) return done(or_root(ok, e, 'brightness', math.max(0, math.min(1, v)))) end
  function device.set_volume(...) return done(old.set_volume(number(called('setVolumeLevel'), 1, nil, ...))) end
  function device.volume(...) if (...) == nil then return old.volume() end local kind = text(called('device.volume'), 1, nil, ...) return N.volume and N.volume(kind) or old.volume() end      -- ([category]): "Ringtone"
  function device.set_name(...) local s = text('device.set_name', 1, nil, ...) local ok, e = old.set_name(s) return done(or_root(ok, e, 'name', nil, s)) end
  function device.set_autolock_time(...) if (...) == nil then return end local v = number('device.set_autolock_time', 1, nil, ...) local ok, e = old.set_autolock_time(v) return done(or_root(ok, e, 'autolock', math.tointeger(v * 60) or 0)) end
  -- The names the original has since 1.3.8-20261225 for what device.* asks and sets (observed there on 2026-12-25, iPhone 6s, iOS 15.8.5): the setters take a boolean and answer true,
  -- minutes are a float, a part of a minute counts, nothing or a number below 0 is "never".
  for n, name in pairs { assistive_touch = 'assistive', reduce_motion = 'motion', reduce_motion_slide = 'slide' } do
    local read = device['is_' .. n .. '_on']
    sys[n] = function() return read() end
    sys['set_' .. n] = function(...)
      local on = ... if type(on) ~= 'boolean' then bad('sys.set_' .. n, 1, nil, 'boolean', ...) end
      local v if N.switch then v = N.switch(name, on) end
      if v == nil then local t, e = ask('sys_switch', { name = name, value = on and 1 or 0 }) if not t then return false, e end v = t.on == true end
      if v ~= on then return false, 'sys.set_' .. n .. ': hệ thống không đổi trạng thái' end return true
    end
  end
  function sys.autolock_time() local t, e = ask('sys_autolock_now') if not t or type(t.seconds) ~= 'number' then return nil, e or missing('sys.autolock_time') end return t.seconds / 60 end
  function sys.set_autolock_time(...)
    local v = ... if v ~= nil then v = tonumber(v) or bad('sys.set_autolock_time', 1, nil, 'number', ...) end
    local s = v and v == v and v > 0 and math.tointeger(math.min(math.floor(v * 60), 0x7ffffffe)) or 0
    local t, why = ask('sys_autolock', { seconds = s }) local ok, e = or_root(t, why, 'autolock', s) if not ok then return false, e end return true
  end
  function device.play_sound(...) local v = ... if type(v) ~= 'number' then text('device.play_sound', 1, 'file_name', ...) end old.play_sound(...) end      -- a number is a system sound, an extension; a file that is not there: silence, as in the original
  local wrapped = {}                                                                         -- two names of one function stay one function
  for n in ('turn_on_bluetooth turn_off_bluetooth bluetooth_on bluetooth_off assistive_touch_on assistive_touch_off reduce_motion_on reduce_motion_off lock_screen stop_sound vibrator vibrate reset_idle'):gmatch('%S+') do
    local f = device[n] if f then wrapped[f] = wrapped[f] or function(...) return done(f(...)) end device[n] = wrapped[f] end
  end
  -- What the original answers: whether the screen was open already. The caller looks at device.is_screen_locked() for the rest.
  local unlock = device.unlock_screen
  function device.unlock_screen() local open = device.is_screen_locked() == false local ok, e = unlock() if not ok and e ~= nil then return false, e end return open end
  -- Any saved network through the system's Wi-Fi service: true when one was removed. Without the service only what this application added (iOS/NetworkHost.swift).
  function device.forget_wifi(...) local ssid = text('device.forget_wifi', 1, nil, ...) local gone if N.wifi_forget then gone = N.wifi_forget(ssid) end if gone ~= nil then return gone end return old.forget_wifi(ssid) end
  -- The size the display service draws at. In use after the respring that follows; a restart of the device brings the display's own size back (iOS/RootSystem.c). The other application's coordinates change with it.
  local function canvas(fn, how, w, h)
    local t, e = P.root('canvas', { ['do'] = how, width = w, height = h }) if not t then return false, fn .. ': ' .. e end
    if N.respring and N.respring() or P.root('power', { how = 'respring' }) then return true end return true, fn .. ': có hiệu lực sau lần respring tới'
  end
  function device.change_resolution(...)
    for i, n in ipairs { 'width', 'height' } do local v = select(i, ...) if math.type(v) ~= 'integer' then bad('device.change_resolution', i, n, 'integer', ...) end end
    return canvas('device.change_resolution', 'set', ...)
  end
  function device.reset_resolution()
    local t = P.root('canvas', { ['do'] = 'read' }) if t and t.width == 0 and not t.ours then return true end return canvas('device.reset_resolution', 'reset')      -- nothing was changed: no respring
  end

  -- ---- Wi-Fi: start, then ask; the other names wait for the end ----
  local NO_SSID = 'SSID must be a non-empty string'                                          -- false and this, for every way to join
  local function join_args(ssid, _, password, ms)
    ms = ms == nil and 10000 or tonumber(ms) or 0
    return ssid, password ~= nil and tostring(password) or '', ms > 0 and ms <= 600000 and ms or nil
  end
  local TIME = ': thời gian chờ phải trong 1..600000 mili-giây'
  function device.wifi_operation_info() if not N.wifi_state then return { associating = false, operating = false, operationError = '' } end local busy, joining, e = N.wifi_state() return { associating = joining, operating = busy, operationError = e } end
  function device.list_scanned_wifi() return list(N.wifi_list and N.wifi_list() or {}) end
  local function begin(fn, ms, ssid, password)
    if not N.wifi_start then return false, missing(fn) end
    if not N.wifi_start(ms / 1000, ssid, password) then return false, fn .. ': một thao tác Wi-Fi khác đang chạy' end return true
  end
  local function finish() while true do local busy, _, e = N.wifi_state() if not busy then if e ~= '' then return false, e end return true end msleep(50) end end
  function device.start_scan_wifi(ms) return begin('device.start_scan_wifi', tonumber(ms) or 10000) end
  function device.start_join_wifi(...) local ssid, password, ms = join_args(text('device.start_join_wifi', 1, nil, ...), ...) if ssid == '' then return false, NO_SSID end if not ms then return false, 'device.start_join_wifi' .. TIME end return begin('device.start_join_wifi', ms, ssid, password) end
  local function scan(ms) local ok, e = begin('device.scan_wifi', tonumber(ms) or 10000) if ok then ok, e = finish() end if not ok then return nil, e end return device.list_scanned_wifi() end      -- assumed: the list, as device.list_scanned_wifi
  device.scan_wifi, device.scan_wifi_safe, device.scan_wifi_unsafe = scan, scan, scan
  -- With the system's Wi-Fi service there is no question to the user; without it iOS asks.
  local function join(fn) return function(...)
    local ssid, password, ms = join_args(text(fn, 1, 'SSID non-empty', ...), ...) if ssid == '' then return false, NO_SSID end if not ms then return false, fn .. TIME end if not N.wifi_start then return old.join_wifi(ssid, password, ms) end
    local ok, e = begin(fn, ms, ssid, password) if ok then ok, e = finish() end if ok then return true end
    if e:find('not available', 1, true) or e:find('no access', 1, true) or e:find('scan refused', 1, true) then return old.join_wifi(ssid, password, ms) end return false, e
  end end
  device.join_wifi_safe, device.join_wifi_unsafe = join('device.join_wifi_safe'), join('device.join_wifi_unsafe') device.join_wifi = device.join_wifi_safe
  function device.disconnect_wifi() local ok = N.wifi_leave and N.wifi_leave() if ok then return true end return false, missing('device.disconnect_wifi') end
  if N.wifi_now then
    local DATES = { addedAt = 1, lastAutoJoined = 1, lastJoined = 1, lastUpdated = 1, prevJoined = 1, WiFiNetworkPasswordModificationDate = 1 }      -- dates are text in the original
    function device.wifi_info()
      local t = N.wifi_now() if not t then return old.wifi_info() end
      for k, v in pairs(t) do if type(v) == 'number' and (DATES[k] or math.type(v) == 'float' and v > 1e8) then t[k] = date_text(v) end end return t
    end
  end
end

-- ---------- sys ----------
do
  local old = {} for k, v in pairs(sys) do old[k] = v end
  local function answer(...) local k = text('sys.MGCopyAnswer', 1, nil, ...) if N.gestalt then return N.gestalt(k) end return (old.mgcopyanswer(k)) end
  sys.mgcopyanswer, sys.MGCopyAnswer = answer, answer
  add(sys, 'time_of_day', function() local ms = sys.mtime() local s, us = ms // 1000, ms % 1000 * 1000 return { s, us, sec = s, usec = us } end)
  add(sys, 'port', function() return 46952 end)
  function sys.memory_info() local t = old.memory_info() for k, v in pairs(N.memory and N.memory() or {}) do t[k] = v end return t end
  function sys.free_disk_space(...)
    local d = ... if d ~= nil and type(d) ~= 'string' and type(d) ~= 'number' then bad('sys.free_disk_space', 1, 'root_dir', 'opt.string', ...) end
    if d == nil then return old.free_disk_space() end return old.free_disk_space(tostring(d)) or 0.0
  end
  -- FrontBoard shuts the device down in order; launchd and the kernel, asked as root, are the way without it. reboot('userspace'): only the programs start again.
  local function power(fn, native, how) if native and native() then return true end local ok, e = P.root('power', { how = how }) if ok then return true end return false, fn .. ': ' .. e end
  function sys.halt() return power('sys.halt', N.halt, 'halt') end
  function sys.reboot(...) local how = ... if how ~= nil and how ~= 'userspace' then bad('sys.reboot', 1, 'how', "'userspace'", ...) end if how then return power('sys.reboot', nil, how) end return power('sys.reboot', N.reboot, 'reboot') end
  function sys.set_location_services(on) if type(on) ~= 'boolean' then bad('sys.set_location_services', 1, nil, 'boolean', on) end local v if N.switch then v = N.switch('location', on) end return v == on or P.root('setting', { name = 'location', value = on and 1 or 0 }) ~= nil end
  -- Two switches of Settings > Privacy, kept by ManagedConfiguration under the names Apple's device management documents: "forceLimitAdTracking" is the opposite of "Allow Apps to Request to Track"
  -- (assumed: the original has these since 20260529, later than the one observed). Documented: nil = cannot be read, false = not applied; the setter answers by what is read afterwards.
  for n, w in pairs { user_tracking = { 'forceLimitAdTracking', true }, personalized_advertising = { 'allowApplePersonalizedAdvertising', false } } do
    local function value(on) local v if N.restriction then if on == nil then v = N.restriction(w[1]) else v = N.restriction(w[1], on ~= w[2]) end end if v == nil then return nil end return v ~= w[2] end
    sys[n] = function() local v = value() if v == nil then return nil, 'sys.' .. n .. ': iOS không cho đọc' end return v end
    sys['set_' .. n] = function(...) local on = ... if type(on) ~= 'boolean' then bad('sys.set_' .. n, 1, nil, 'boolean', ...) end if value(on) == on then return true end return false, 'sys.set_' .. n .. ': iOS không cho đổi; hãy đổi trong Cài đặt' end
  end
  -- Used by the system after its next restart. Assumed: the original answers nothing here.
  local function global(fn, key_) return function(...) local v = text(fn, 1, nil, ...) if v ~= '' and N.global_setting and N.global_setting(key_, v) then return true end return false, missing(fn) end end
  sys.set_language, sys.set_locale = global('sys.set_language', 'AppleLanguages'), global('sys.set_locale', 'AppleLocale')
  -- The Escape key of a keyboard chooses "Cancel" in a system alert. Nothing is sent when none is shown.
  function sys.dismiss_alerts()
    if P.close_boxes then P.close_boxes() end                                                -- those of this script, opened by another task
    if not N.alert_shown then return false, missing('sys.dismiss_alerts') end
    for _ = 1, 5 do local shown = N.alert_shown() if shown == nil then return false, missing('sys.dismiss_alerts') end if not shown then return end key.press('ESCAPE') msleep(400) end
    if N.alert_shown() == false then return end return false, 'sys.dismiss_alerts: hộp thoại vẫn còn'
  end
  package.loaded['moc.alert_shown'] = N.alert_shown                                           -- for ui_elerthelper (input_elert.lua): true | false | nothing when the system does not tell
  function sys.hide_keyboard() local ok, e = key.press(0x0C, 0x1AE) if not ok then return false, e end end                         -- the key "show or hide the keyboard on the screen"
end

-- ---------- clear ----------
do
  function clear.memory() collectgarbage() collectgarbage() if N.relief then N.relief() end end                                   -- memory of XtouchPR only: iOS does not let one application empty another
  -- Items of all applications, in the keychain database. With a text: of every access group whose name contains it, as documented ("com.doglobal", a team ID). Without one it is an argument error, as in the original: nothing is deleted by mistake.
  local own_items = clear.keychain
  local function items(fn, spec) local t, e = P.root('keychain', spec) if t then return true, t.gone end return false, fn .. ': ' .. e end
  function clear.all_keychain() return items('clear.all_keychain', { all = true }) end
  function clear.keychain(...) local name = text('clear.keychain', 1, nil, ...) if name == '' then return false, 'clear.keychain: tên rỗng' end local ok, e if name == app.bid() then ok, e = own_items(name) else ok, e = items('clear.keychain', { match = name }) end if ok then return 'ok' end return false, e end      -- the word, as in the original
  -- Caches and browser cookies of the whole device, not only of XtouchPR, as documented. The icon cache is a matter of its own: "uicache" in os.execute, which restarts SpringBoard.
  local own_caches, own_cookies = clear.caches, clear.cookies
  local function whole(fn, ok, e, spec) local t, why, code = P.root(fn, spec) if t then return true, t.gone end if code == -1 then return ok, e end return false, 'clear.' .. fn .. ': ' .. why end
  function clear.caches() local ok, e = own_caches() return whole('caches', ok, e) end
  function clear.cookies() local ok, e = own_cookies() return whole('cookies', ok, e, { home = app.data_path('com.apple.mobilesafari') }) end
  -- What the application itself cannot delete, belongs to root.
  local by_app = clear.app_data
  function clear.app_data(...)
    local bid = text('clear.app_data', 1, 'bid', ...) local ok, e = by_app(bid) if ok or bid == app.bid() then return ok, e end local home = app.data_path(bid) if not home or not home:find('/Data/Application/', 1, true) then return false, e end
    local done, why, code = P.root('app_clear', { path = home }) if done then return true end return false, code == -1 and e or 'clear.app_data: ' .. why
  end
  -- The text is the property list in which iOS keeps the advertising identifier and those per vendor (assumed: the original's text was not compared). Without root only the advertising identifier can be made new;
  -- what is read then is a Lua table, which cannot be written back.
  function clear.idfav(...)
    local want = ... if want ~= nil and type(want) ~= 'string' then bad('clear.idfav', 1, 'new_idfavs', 'opt.string', ...) end
    local how = want == 'read' and 'read' or want and 'write' or 'renew'
    local t, why, code = P.root('idfav', { ['do'] = how, text = how == 'write' and want or nil }) if t then return t.text end
    if how == 'write' or not N.idfa then return nil, 'clear.idfav: ' .. why end
    local function read() local t = { idfa = N.idfa(), idfv = {} } for _, b in ipairs(app.bundles() or {}) do if app.type(b) == 'User' then t.idfv[b] = app.idfv(b) end end return table.deep_dump(t) end
    if want == 'read' then return read() end
    local _, done = N.idfa(true) return nil, 'clear.idfav: ' .. why .. (done and '; chỉ tạo mới IDFA, IDFV giữ nguyên' or '')
  end
end

-- ---------- pasteboard, utils ----------
do
  local function items(op) local raw, e = P.pasteboard(op, '') if not raw then return nil, e end return json.decode(raw) or {} end
  function pasteboard.types() local t, e = items('types') if not t then return nil, e end return list(t) end
  function pasteboard.dump() local t, e = items('dump') if not t then return nil, e end for _, i in ipairs(t) do i.data = utils.base64_decode(i.data or '') end return list(t) end

  local add_contacts, args, to_album = utils.add_contacts, utils.launch_args, utils.video_to_album
  function utils.add_contacts(...) local v = ... if type(v) == 'number' then error(("bad argument #1(contacts) to 'utils.add_contacts' (table expected, got %s)"):format(math.type(v)), 2) elseif type(v) ~= 'table' then bad('utils.add_contacts', 1, 'contacts', 'table', ...) end return add_contacts(v) end
  -- Assumed: the "_start" names do the same work in the background; the text is the list as JSON.
  function utils.add_contacts_start(...)
    local t = json.decode(text('utils.add_contacts_start', 1, nil, ...)) if type(t) ~= 'table' then return true end      -- a text that is no list adds nothing; the original answers true all the same
    thread.dispatch(function() add_contacts(t) end) return true
  end
  utils.clear_contacts = utils.remove_all_contacts
  local scan = utils.open_code_scanner function utils.open_code_scanner(...) local v = ... if v ~= nil and type(v) ~= 'table' and type(v) ~= 'function' then return false end return scan(...) end      -- observed for 5, 'x' and true
  function utils.clear_contacts_start() thread.dispatch(utils.remove_all_contacts) return true end
  function utils.video_to_album(...) local path = ... if type(path) == 'number' then path = tostring(path) else path = text('utils.video_to_album', 1, 'path', ...) end local ok, e = to_album(path) if ok then return true end return false, e end
  function utils.launch_args() local t = args() if next(t) == nil then return { envp = {}, path = '', spawn_args = '', type = 'spawn' } end return t end
  -- The address the Internet sees: asked from public services when the script calls it. '' = none answered.
  function utils.net_ip()
    for _, url in ipairs { 'https://api.ipify.org', 'https://checkip.amazonaws.com', 'https://icanhazip.com' } do
      local code, _, body = http.get(url, 5) local ip = code == 200 and type(body) == 'string' and body:match('^%s*([%x%.:]+)%s*$') if ip then return ip end
    end
    return '', 'utils.net_ip: không có mạng'
  end
end

-- ---------- profile: configuration profiles ----------
do
  local M = {} profile = M package.loaded.profile = M
  -- list([flags]) -> a table for each profile, fetch(identifier) -> the table of one: PayloadIdentifier, PayloadDisplayName, PayloadContent = { ... }, InstallDate = 'Date<|:|>...' and so on (the original's, 28 Dec 2026).
  -- The short names of our earlier versions (identifier, displayName ...) are there as well in what `fetch` gives.
  local SHORT = { identifier = 'PayloadIdentifier', UUID = 'PayloadUUID', displayName = 'PayloadDisplayName', organization = 'PayloadOrganization', profileDescription = 'PayloadDescription', installDate = 'InstallDate', expiryDate = 'PayloadExpirationDate' }
  local function dates(t) for k, v in pairs(t) do if type(v) == 'table' then dates(v) elseif type(k) == 'string' and k:find('^%u.*Date$') and math.type(v) == 'float' then t[k] = date_text(v) end end return t end
  local function details(id, fetch)
    if not N.profile then return nil end
    local t, data = N.profile(id)
    if not t then return nil end
    for short, long in pairs(SHORT) do
      if t[long] == nil then t[long] = t[short] end
      if not fetch then t[short] = nil end
    end
    t.PayloadIdentifier = t.PayloadIdentifier or id
    if fetch then
      for short, long in pairs(SHORT) do if t[short] == nil then t[short] = t[long] end end
      t.data = t.data or data
    else t.data = nil end
    return dates(t)
  end
  function M.list(...)
    local v, o = ..., {} if v ~= nil then v = math.tointeger(number('profile.list', 1, nil, ...)) end if not N.profiles then return list({}), missing('profile.list') end
    for _, id in ipairs(N.profiles(v) or {}) do o[#o + 1] = details(id, false) or { PayloadIdentifier = id } end return list(o)
  end
  M.filter = M.list
  function M.fetch(...) return details(text('profile.fetch', 1, nil, ...), true) end
  local function put(fn, queued) return function(...)
    local path = text(fn, 1, nil, ...) local data = file.exists(path) == 'file' and file.read(path)
    if not data then return nil, ('The file “%s” couldn’t be opened because there is no such file.'):format(path:match('[^/]*$')) end
    if not N.profile_add then return nil, missing(fn) end return N.profile_add(data, queued)
  end end
  M.install, M.import = put('profile.install', false), put('profile.import', true)                     -- import: waits in Settings until the user accepts it (assumed)
  function M.remove(...) local id = text('profile.remove', 1, nil, ...) if N.profile_remove and N.profile and N.profile(id) then N.profile_remove(id) end end
  function M.clear() for _, id in ipairs(N.profiles and N.profiles() or {}) do M.remove(id) end end
  package.loaded.vpnconf = vpnconf vpnconf._VERSION = '0.9'                              -- the getters agree with 0.9 (observed 2026-12-25); what connects or changes a configuration was not compared
  local select_, delete, create = vpnconf.select, vpnconf.delete, vpnconf.create
  do local all = vpnconf.list local function mark(l, ...) if type(l) == 'table' and getmetatable(l) == nil then list(l) end return l, ... end function vpnconf.list(...) return mark(all(...)) end end      -- the original's list carries a metatable (taken to be the array mark)
  function vpnconf.create(t) if type(t) == 'table' and (type(t.server) ~= 'string' or t.server == '') then return false, 'vpnconf.create: thiếu server' end return create(t) end
  function vpnconf.select(...) return select_(text('vpnconf.select', 1, nil, ...)) end
  function vpnconf.delete(...) return delete(text('vpnconf.delete', 1, nil, ...)) end
end

-- ---------- accelerometer ----------
do
  -- iOS 15 takes no sensor values from a program: measured on the same device, the calls of the original move nothing and return nothing. The same here.
  function accelerometer.simulate(...) for i, n in ipairs { 'x', 'y', 'z' } do number('accelerometer.simulate', i, n, ...) end local o = select(4, ...) if o ~= nil and not tonumber(o) then error(("bad argument #4(opt) to 'accelerometer.simulate' (opt.number expected, got %s)"):format(type(o)), 2) end end
  for _, n in ipairs { 'shake', 'rotate_home_on_top', 'rotate_home_on_bottom', 'rotate_home_on_left', 'rotate_home_on_right' } do accelerometer[n] = function() end end
end

-- ---------- global names ----------
do
  local G = {}
  local function call(op) return function() local t = ask('sys_call', { op = op }) return t end end
  local answer, reject, look = call(1), call(2), call(0)
  function G.answer_call() answer() end function G.reject_call() reject() end                          -- no call: nothing happens, nothing is returned
  function G.get_call_address() local t = look() return t and t.who or '' end
  function G.imageOperMerge(...) local v = ... if type(v) ~= 'table' then bad('?', 1, nil, 'table', ...) end return image.oper_merge(...) end
  -- The original returns nothing for these; a reason is added when they fail.
  function G.saveImageToAlbum(...)
    local path = text('?', 1, nil, ...) local pic, e = image.load_file(path) if not pic then return nil, e end
    local ok, why = pic:save_to_album() pic:destroy() if not ok then return nil, why end
  end
  function G.saveVideoToAlbum(...) local ok, e = utils.video_to_album(text('?', 1, nil, ...)) if not ok then return nil, e end end
  function G.clearAllPhotos() return clear.all_photos() end G.DelAllPhoto = G.clearAllPhotos
  function G.addContactToAB(...) local v = ... if type(v) ~= 'table' then bad('?', 1, nil, 'table', ...) end if v[1] == nil then v = next(v) ~= nil and { v } or v end if v[1] ~= nil then utils.add_contacts(v) end end
  function G.removeAllContactsFromAB() return utils.remove_all_contacts() end
  -- Assumed, as TouchSprite documents them: a message on the screen, with a vibration or a sound.
  function G.notifyMessage(...) sys.toast(text('?', 1, nil, ...)) end
  function G.notifyVibrate(...) local v = ... if v ~= nil then sys.toast(text('?', 1, nil, ...)) end device.vibrator() end
  function G.notifyVoice(...) local s, path = text('?', 1, nil, ...), (select(3, ...)) sys.toast(s) if type(path) == 'string' then device.play_sound(path) end end
  function G.playAudio(path, ...) if path ~= nil then return device.play_sound(path, ...) end end      -- assumed: TouchSprite's playAudio(path)
  function G.XXTHomeDirectory() return (XXT_HOME_PATH or '') .. '/' end
  G.XXT_INTER_NAME, G.XXT_PKG_TYPE, G.JB_ROOT_DIR, G.ROOT_USR_BIN_PATH = '1ferver', 'trollstore', '/', '/usr/bin'      -- SHELL_EXE_PATH: std.lua
  -- Since 1.3.8-20261225 (observed 2026-12-25): one installation has one home folder and one set of ports, so the "logical" names are the plain ones and the generation is 1.
  -- A new table at every call of sys.runtime_ports(); XXT_RUNTIME_PORTS is what was set when the script started.
  local function ports() local t = {} local s = P.app_info and P.app_info('ports') or '' local i = 0 for n in s:gmatch('%d+') do i = i + 1 t[({ 'port', 'udp_port', 'webdav_port', 'log_port' })[i] or i] = math.tointeger(tonumber(n)) end return t end
  sys.runtime_ports = sys.runtime_ports or function() return ports() end
  sys.interface_language = sys.interface_language or function() return P.app_info and P.app_info('interface_language') or 'en' end
  local function info(k) local v = P.app_info and P.app_info(k) if type(v) == 'string' and v ~= '' then return v end end
  local serial, prefs = info('serial') or '', info('preferences')                                -- the file in which this application keeps its settings, as the original's names tell of its own
  G.XXT_LOGICAL_HOME_PATH, G.XXT_LOGICAL_CONF_FILE_NAME, G.XXT_DEVICE_SERIAL, G.XXT_RUNTIME_GENERATION, G.XXT_RUNTIME_PORTS = XXT_HOME_PATH, XXT_CONF_FILE_NAME, serial, 1, ports()
  G.XXT_PREFERENCES_PATH, G.XXT_USER_DEFAULTS_PATH = prefs, prefs
  G.XXT_RUNTIME_PROFILE = { home = XXT_HOME_PATH, logicalHome = XXT_HOME_PATH, config = XXT_CONF_FILE_NAME, logicalConfig = XXT_CONF_FILE_NAME, deviceSerial = serial, generation = 1, preferences = prefs }
  G.XXT_ADD1S_PATH, G.XXT_IPA_INSTALLER_PATH = (XXT_SYSTEM_PATH or '') .. '/bin/add1s', (XXT_SYSTEM_PATH or '') .. '/bin/1nstaller'       -- helper programs of the original: the names exist, the files do not
  for k, v in pairs(G) do add(_G, k, v) end
end

-- ---------- what the same script answered in the original, seen side by side on one phone (23 Dec 2026) ----------
do
  _VERSION = 'Lua 5.3'
  -- a call without its text is an error and must not wait in an empty box
  local function text(t, k, fn, any, silent)
    local f = t[k] t[k] = function(...)
      local n, v = select('#', ...), ... if n == 0 and any then error(("bad argument #1(text) to '%s' (value expected)"):format(fn), 2) end
      if not any and type(v) ~= 'string' and type(v) ~= 'number' then error(("bad argument #1(text) to '%s' (string expected, got %s)"):format(fn, n == 0 and 'no value' or type(v)), 2) end
      if not silent then return f(...) end local ok, e = f(...) if not ok and e ~= nil then return ok, e end      -- nothing when it was done, as in the original
    end
  end
  text(sys, 'alert', 'sys.alert', true) text(sys, 'toast', 'sys.toast') text(sys, 'input_text', 'sys.input_text', nil, true)
  local toast, alert, input_text = sys.toast, sys.alert, sys.input_text
  function sys.input_text(...) local o = select(2, ...) if o ~= nil and type(o) ~= 'boolean' then error(("bad argument #2(need_enter) to 'sys.input_text' (opt.boolean.nil expected, got %s)"):format(math.type(o) or type(o)), 2) end return input_text(...) end
  function sys.toast(...) local o = select(2, ...) if o ~= nil and type(o) ~= 'table' and not math.tointeger(tonumber(o)) then error(("bad argument #2(options) to 'sys.toast' (opt.integer.table expected, got %s)"):format(math.type(o) or type(o)), 2) end return toast(...) end
  function sys.alert(...) local s = select(2, ...) if s ~= nil and not tonumber(s) then error(("bad argument #2(timeout) to 'sys.alert' (opt.opt.number expected, got %s)"):format(type(s)), 2) end return alert(...) end
  -- Scripts compare this number to know what they may use: the version whose functions are here. The version of XtouchPR: XTOUCHPR_VERSION.
  XTOUCHPR_VERSION = sys.xtversion() function sys.xtversion() return '1.3.8-20261225111225' end sys.zeversion = sys.xtversion
  local empty = clear.pasteboard function clear.pasteboard(...) local l = pasteboard.dump() local ok, e = empty(...) if ok == false or ok == nil and e then return ok, e end return type(l) == 'table' and l or {} end
end

-- ---------- 0 and -1, or nothing: what the original's own functions answer (24 Dec 2026). P.raw keeps the ones with a reason, for the shell and the parts of the engine. ----------
do
  local raw = {} P.raw = raw
  for n in ('chmod lchmod chown lchown lchmod_r lchown_r lchownmod_r kill killall dlopen'):gmatch('%S+') do raw[n] = sys[n] end
  local function as(t, n, turn)
    local f = t[n] if not f then return end
    t[n] = function(...) local r = table.pack(pcall(f, ...)) if not r[1] then if P.is_ctl(r[2]) then error(r[2], 0) end error(type(r[2]) == 'string' and r[2]:gsub("to '%?'", "to '" .. called('sys.' .. n) .. "'", 1) or r[2], 2) end return turn(r[2], r[3], ...) end
  end
  local function number_(v) return v and 0 or -1 end
  for _, n in ipairs { 'chmod', 'lchmod', 'chown', 'lchown', 'kill' } do as(sys, n, number_) end
  for _, n in ipairs { 'lchmod_r', 'lchown_r', 'lchownmod_r' } do as(sys, n, function(v, _, p) return (v or not lfs.symlinkattributes(p, 'mode')) and 0 or -1 end) end      -- a path that does not exist: 0
  as(sys, 'remove_all_xattrs', function(v, e) if v then return v end return false, e end)
  as(sys, 'killall', function() end) as(sys, 'dlopen', function(v) return v or 0 end)
end

-- ---------- wificonf, ethconf, localization, simulated_location, app.local_network_permissions, sys.respring: system_net.lua ----------
N.net(P, N, { list = list, text = text })
if P.app_object then P.app_object() P.app_object = nil end                                           -- app(bundle_id | pid): Lua/compat/net_appobj.lua
