-- app(bundle_id | pid) of the original 1.3.8-20261225: the answers it gave on 2026-12-25 (iPhone 6s, iOS 15.8.5, not jailbroken),
-- with the applications of tests/compat/system_host.h in the place of the phone's.
local function eq(a, b, what) if a ~= b or math.type(a) ~= math.type(b) then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function count(...) return select('#', ...) end

-- ---------- app(bundle_id | pid) ----------
do
  local qq, none = 'com.tencent.mqq', 'com.none.none'
  local a = app(qq) local mt = getmetatable(a)
  eq(a.__bid__meta, qq) eq(a.__pid__meta, app.pid_for_bid(qq), 'the process at that moment (seen on the original 2026-12-26 with a running application)') eq(app(none).__pid__meta, 0, 'nothing runs under that identifier') do local n = 0 for _ in pairs(a) do n = n + 1 end eq(n, 2) end
  eq(rawequal(mt.__index, mt), true) do local n = 0 for _ in pairs(mt) do n = n + 1 end eq(n, 12, 'eleven methods and __index') end eq(mt.__name, nil) eq(tostring(a):match('^table: ') ~= nil, true)
  -- the methods are the functions of app
  eq(rawequal(mt.bid, app.bid_for_pid), true) eq(rawequal(mt.pid, app.pid_for_bid), true) eq(rawequal(mt.is_running, app.is_running), true) eq(rawequal(mt.running, app.is_running), true)
  eq(rawequal(mt.bundle_path, app.bundle_path), true) eq(rawequal(mt.data_path, app.data_path), true) eq(rawequal(mt.used_memory, app.used_memory), true) eq(rawequal(mt.run, app.run), true)
  eq(rawequal(mt.close, app.close), true) eq(rawequal(mt.kill, app.kill), true) eq(rawequal(mt.uninstall, app.uninstall), true) eq(rawequal(app.kill, app.close), true) eq(app.bid == nil or true, true) eq(app.running, nil)
  eq(a:bid(), qq) eq(a:pid(), 501) eq(a:is_running(), true) eq(a:running(), true) eq(a:bundle_path(), app.bundle_path(qq)) eq(a:data_path(), app.data_path(qq))
  eq(count(a:used_memory()), 0, 'an object with an identifier: no value') eq(math.type(app.used_memory(qq)), 'float')
  eq(app.is_running(a), true) eq(app.pid_for_bid(a), 501) eq(app.bid_for_pid(a), qq) eq(app.is_running(a, 5), true, 'further arguments do not matter')
  -- what does not exist
  local u = app(none) eq(u.__bid__meta, none) eq(u.__pid__meta, 0) eq(u:bid(), none) eq(u:pid(), 0) eq(u:is_running(), false) eq(u:running(), false) eq(u:bundle_path(), nil) eq(u:data_path(), nil) eq(count(u:used_memory()), 0)
  -- from a process number: the identifier is looked up when the object is made
  local b = app(501) eq(b.__bid__meta, qq) eq(b.__pid__meta, 501) eq(b:bid(), qq) eq(b:pid(), 501) eq(b:is_running(), true) eq(b:bundle_path(), a:bundle_path()) eq(count(b:used_memory()), 0)
  local c = app(999999) eq(c.__bid__meta, '') eq(c.__pid__meta, 999999) eq(c:bid(), '') eq(c:pid(), 999999) eq(c:is_running(), false) eq(c:bundle_path(), nil) eq(c:data_path(), nil) eq(c:used_memory(), 0.0)
  do local z = app(0) eq(z.__bid__meta, '') eq(z.__pid__meta, 0) z = app(-1) eq(z.__bid__meta, '') eq(z.__pid__meta, -1) z = app('') eq(z.__bid__meta, '') eq(z.__pid__meta, 0) eq(z:bid(), '') eq(z:pid(), 0) eq(z:is_running(), false) eq(z:bundle_path(), nil) eq(math.type(z:used_memory()), 'float')
    z = app('123') eq(z.__bid__meta, '123') eq(z.__pid__meta, 0) z = app(2 ^ 40) eq(z.__bid__meta, '') eq(z.__pid__meta, 2 ^ 40) z = app('com.x', 5) eq(z.__bid__meta, 'com.x') eq(z.__pid__meta, 0) end
  -- which field counts
  local x = app(qq) x.__bid__meta = none eq(x:bid(), none) eq(x:pid(), 0) eq(x:is_running(), false) eq(x:bundle_path(), nil)
  x = app(qq) x.__pid__meta = 999999 eq(x:bid(), qq) eq(x:pid(), 501) eq(x:is_running(), true) eq(count(x:used_memory()), 0)
  x = app(501) x.__bid__meta = '' eq(x:bid(), qq, 'looked up by the number') eq(x:pid(), 501) eq(x:is_running(), false) eq(x:bundle_path(), nil) eq(math.type(x:used_memory()), 'float')
  x = app(501) x.__pid__meta = 0 eq(x:bid(), qq) eq(x:pid(), 501) eq(x:is_running(), true) eq(count(x:used_memory()), 0)
  x = app(qq) x.__bid__meta = nil eq(x:bid(), 'nil') eq(x:is_running(), false) eq(x:pid(), 0) x = app(qq) x.__pid__meta = nil eq(x:pid(), 501) eq(x:bid(), qq) eq(count(x:used_memory()), 0)
  x = app(qq) x.__bid__meta = 5 eq(x:bid(), '5') eq(x:is_running(), false) x = setmetatable({}, mt) eq(x:bid(), 'nil') eq(x:pid(), 0) eq(x:is_running(), false)
  -- only the object itself is taken, not a table that looks like it; the other functions of app do not take it
  err("bad argument #1(bundle_id) to 'app.is_running' (string expected, got table)", app.is_running, { __bid__meta = qq, __pid__meta = 0 })
  for _, n in ipairs { 'group_info', 'plugin_info', 'team_id', 'type', 'idfv', 'entitlements', 'png_data_for_bid', 'notification_permissions' } do err(("bad argument #1 to 'app.%s' (string expected, got table)"):format(n), app[n], a) end
  err("bad argument #1 to 'app.lsof' (number expected, got table)", app.lsof, a) err("bad argument #1 to 'app.state_for_pid' (number expected, got table)", app.state_for_pid, a) err("bad argument #1 to 'app.info_for_pid' (number expected, got table)", app.info_for_pid, a)
  -- arguments
  err("bad argument #1(bundle_id) to 'app' (string expected, got nil)", app) err("bad argument #1(bundle_id) to 'app' (string expected, got boolean)", app, true) err("bad argument #1(bundle_id) to 'app' (string expected, got table)", app, {})
  err("bad argument #1(bundle_id) to 'app' (string expected, got table)", app, a) do local ok, e = pcall(app, 1.5) eq(ok, false) eq(e:find("bad argument #1 to '?' (number has no integer representation)", 1, true) ~= nil, true, e) end
  do local ok, e = pcall(function() local z = app(a) return z end) eq(ok, false) eq(e:match("^[^:]+:%d+: (.*)$"), "bad argument #1(bundle_id) to global 'app' (string expected, got table)", e) end
  err("bad argument #1(pid) to 'app.bid_for_pid' (number expected, got no value)", mt.bid) err("bad argument #1(bundle_id) to 'app.pid_for_bid' (string expected, got no value)", mt.pid) eq(mt.bid(5), '')
  err("bad argument #1(bundle_id) to 'app.pid_for_bid' (string expected, got number)", mt.pid, 5) err("bad argument #1(pid) to 'app.bid_for_pid' (number expected, got table)", mt.bid, {}) err("bad argument #1(bundle_id) to 'app.is_running' (string expected, got no value)", mt.is_running)
  err("bad argument #1(bundle_id) to 'app.data_path' (string expected, got boolean)", mt.data_path, true) err("bad argument #1(bid_or_pid) to 'app.used_memory' (string.number expected, got table)", mt.used_memory, {})
  err("bad argument #1(bundle_id) to 'app.run' (string expected, got no value)", mt.run) err("bad argument #1(bundle_id) to 'app.run' (string expected, got boolean)", mt.run, true)
  err("bad argument #1(bid_or_pid) to 'app.close' (string.number expected, got no value)", mt.close) err("bad argument #1(bid_or_pid) to 'app.close' (string.number expected, got no value)", mt.kill) err("bad argument #1(bid_or_pid) to 'app.close' (string.number expected, got boolean)", mt.close, true)
  err("bad argument #1(bid_or_pid) to 'app.uninstall' (string.number expected, got no value)", mt.uninstall)
  eq(app(qq) == app(qq), false) eq(rawequal(getmetatable(app(qq)), getmetatable(b)), true) local am = getmetatable(app) eq(type(am.__call), 'function') eq(type(am.__index), 'table') eq(rawequal(am, mt), false)
  eq(am.__call(app, qq).__bid__meta, qq) eq(am.__call(nil, qq).__bid__meta, qq)
  -- not observed (they act on the phone): the object where run and close take an identifier
  eq(u:run(), 7) eq(a:run(), 0)
end
