-- Touch, keys, virtual input devices, on-screen elements, dialogs, web view. See compat.h.
-- Limits, order of events, returned values and the wording of argument errors follow what the original answered to test calls; tests/compat/input.lua holds those answers.
-- Where the original returns nothing, these functions return true, or nil and the reason when iOS refused.
local P, N = ...
local error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type = error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type      -- scripts may replace the globals
local getinfo, fmt, floor, ceil, max, min, sqrt = debug.getinfo, string.format, math.floor, math.ceil, math.max, math.min, math.sqrt
local sleep, HUGE = sys.msleep, math.huge

-- ---------- argument errors ----------
-- "bad argument #1(x) to 'touch.on' (number expected, got no value)"; called from a script the function is named the way the script wrote it: "field 'on'", "method 'move'".
-- `lv`: 1 when the function of the API itself calls this, 2 when a helper of it does.
local function bad(lv, n, fn, want, got)
  local i = getinfo(lv + 1, 'n')
  local name = i and i.name and i.namewhat ~= '' and i.namewhat .. " '" .. i.name .. "'" or "'" .. fn .. "'"
  error(fmt('bad argument #%s to %s (%s expected, got %s)', n, name, want, got), lv + 2)
end
local function cbad(n, fn, want, got) error(fmt("bad argument #%s to '%s' (%s expected, got %s)", n, fn, want, got), 3) end      -- functions that always name themselves
local function got(n, i, v) return n < i and 'no value' or math.type(v) or type(v) end
local function plain(n, i, v) return n < i and 'no value' or type(v) end
local function finite(v) return type(v) == 'number' and v == v and v ~= HUGE and v ~= -HUGE end
local function num(v) v = tonumber(v) return finite(v) and v or nil end
-- Text argument; numbers count as text.
local function text(n, i, name, fn, v) if type(v) == 'string' then return v end if type(v) == 'number' then return tostring(v) end bad(2, i .. '(' .. name .. ')', fn, 'string', got(n, i, v)) end

-- Runs one host call on its own thread; other tasks of the script go on.
local function ask(kind, spec, network, busy)
  local req, e = json.encode(spec) if not req then return nil, e end
  local job <close>, why = P.dialog(kind, req, network) if not job then return nil, why end
  while not job:done() do sleep(10) if busy then busy() end end
  local raw, why2 = P.dialog_result(job) if not raw then return nil, why2 end
  local t = json.decode(raw, false) if type(t) ~= 'table' then return nil, kind .. ': kết quả của hệ thống không hợp lệ' end
  if t.ok == false then return nil, tostring(t.error or kind) end
  return t
end

-- ---------- touch ----------
do
  local down, move, up = touch.down, touch.move, touch.up
  local held, T = {}, {} T.__index = T
  local function free(lv) for i = 1, 29 do if not held[i] then return i end end if not held[0] then return 0 end error('finger pool overflow', lv + 1) end
  local function finger(v, fn)
    local id = tonumber(v) if not id then bad(2, '1(id)', fn, 'number[0~29]', type(v)) end
    id = finite(id) and floor(id) or -1 if id < 0 or id > 29 then bad(2, '1(id)', fn, 'number[0~29]', 'number:' .. tostring(v)) end
    return id
  end
  local function point(n, i, fn, x, y)
    local a, b = num(x), num(y)
    if not a then bad(2, i .. '(x)', fn, 'number', plain(n, i, x)) end if not b then bad(2, i + 1 .. '(y)', fn, 'number', plain(n, i + 1, y)) end
    return a, b
  end
  local function press_down(id, x, y) if held[id] then up(id, x, y) end local ok, e = down(id, x, y) if ok then held[id] = true end return ok, e end
  local function begin(x, y, lv) local id = free(lv + 1) local ok, e = press_down(id, x, y) if not ok then error(e, lv + 1) end return setmetatable({ _id = id, _x = x, _y = y, _len = 2, _delay = 0.1 }, T) end

  -- (x, y) -> an object that takes a free finger; (finger, x, y) -> the finger.
  local function on(...)
    local n, a, b, c = select('#', ...), ...
    if n < 3 then local x, y = point(n, 1, 'touch.on', a, b) return begin(x, y, 2) end
    local id = finger(a, 'touch.on') local x, y = point(n, 2, 'touch.on', b, c)
    local ok, e = press_down(id, x, y) if not ok then return nil, e end return id
  end
  local function moved(id, x, y, force)                                                       -- a finger that is not down lands there
    local ok, e if held[id] then ok, e = move(id, x, y, force) else ok, e = press_down(id, x, y) end
    if not ok then return nil, e end return id
  end
  local function move_to(...)
    local n, a, b, c, force = select('#', ...), ...
    if n < 3 then local x, y = point(n, 1, 'touch.move', a, b) return moved(1, x, y) end
    local id = finger(a, 'touch.move') local x, y = point(n, 2, 'touch.move', b, c) return moved(id, x, y, num(force))
  end
  local function lift(id, x, y) if held[id] then held[id] = nil local ok, e if x then ok, e = up(id, x, y) else ok, e = up(id) end if not ok then return nil, e end end return id end
  local function off(...)
    local n, a, b, c = select('#', ...), ...
    if n == 0 then return lift(1) elseif n == 1 then return lift(finger(a, 'touch.up')) end
    if n == 2 then local x, y = point(n, 1, 'touch.up', a, b) return lift(1, x, y) end
    local id = finger(a, 'touch.up') local x, y = point(n, 2, 'touch.up', b, c) return lift(id, x, y)
  end
  touch.on, touch.down, touch.move, touch.move_to, touch.off, touch.up = on, on, move_to, move_to, off, off

  -- The finger of an object. After :off() the object remembers its place; the next :move or :press touches there again.
  local function land(self) if self._id then return self._id end local id = free(3) local ok, e = press_down(id, self._x, self._y) if not ok then error(e, 3) end self._id = id return id end
  function T:step_len(...) local n, v = select('#', ...), ... local len = v == nil and 2 or num(v) if not len then bad(1, '1(step_len)', ':set_step_len', 'number', plain(n, 1, v)) end self._len = max(1, min(30, floor(len))) return self end
  function T:step_delay(...) local n, v = select('#', ...), ... local ms = v == nil and 0.1 or num(v) if not ms then bad(1, '1(step_delay)', ':set_step_delay', 'number', plain(n, 1, v)) end self._delay = max(0, ms) return self end
  function T:msleep(...) local n, v = select('#', ...), ... local ms = v == nil and 0.1 or num(v) if not ms then bad(1, '1', ':msleep', 'number', plain(n, 1, v)) end sleep(max(0, ms)) return self end
  T.set_step_len, T.set_step_delay, T.delay, T.sleep = T.step_len, T.step_delay, T.msleep, T.msleep
  -- One event where the finger is, then a step of `step_len` pixels after every delay. The last step may pass the target; the finger then goes back to it, as in the original.
  function T:move(...)
    local n, x, y = select('#', ...), ... x, y = point(n, 1, ':move', x, y)
    local id, x0, y0, delay = land(self), self._x, self._y, self._delay
    local ok, e = move(id, x0, y0) if not ok then error(e, 2) end
    local dx, dy = x - x0, y - y0 local dist = sqrt(dx * dx + dy * dy)
    if dist > 0 then
      local len, w, h = self._len, P.view_size() local ux, uy, steps = dx / dist * len, dy / dist * len, ceil(dist / len - 1e-9)
      for i = 1, steps do
        if delay > 0 then sleep(delay) end
        local px, py = x0 + ux * i, y0 + uy * i if i == steps and (px < 0 or py < 0 or px > w or py > h) then break end
        ok, e = move(id, px, py) if not ok then error(e, 2) end
      end
      ok, e = move(id, x, y) if not ok then error(e, 2) end
    end
    self._x, self._y = x, y return self
  end
  T.move_to = T.move
  -- Milliseconds per unit of pressure, measured on the original for the speeds 1..100. It sends one event per unit; one every 4 ms is all a screen delivers.
  local PACE = { { 1, 1.1 }, { 25, 0.57 }, { 50, 0.42 }, { 75, 0.39 }, { 90, 0.35 }, { 99, 0.32 }, { 100, 0.03 } }
  function T:press(...)
    local n, force, speed = select('#', ...), ...
    local f, s = force == nil and 1000 or num(force), speed == nil and 100 or num(speed)
    if not f then bad(1, '1(pressure)', ':press', 'number', plain(n, 1, force)) end if not s then bad(1, '2(speed)', ':press', 'number', plain(n, 2, speed)) end
    f, s = max(1, min(10000, f)), max(1, min(100, s))
    local rate = PACE[1][2] for i = 2, #PACE do local a, b = PACE[i - 1], PACE[i] if s >= a[1] then rate = a[2] + (b[2] - a[2]) * min(1, (s - a[1]) / (b[1] - a[1])) end end
    local id, total = land(self), f * rate local steps = max(1, min(floor(f), ceil(total / 4)))
    for i = 1, steps do local ok, e = move(id, self._x, self._y, f * i / steps) if not ok then error(e, 2) end sleep(total / steps) end
    return self
  end
  function T:off(...)
    local n, x, y = select('#', ...), ...
    if n > 0 and x ~= nil then x, y = point(n, 1, ':up', x, y) else x, y = self._x, self._y end
    local id = self._id if id then self._id, self._x, self._y = nil, x, y local ok, e = lift(id, x, y) if not ok then error(e, 2) end end
    return self
  end
  T.up = T.off
  function T:__gc() local id = self._id if id then self._id = nil lift(id, self._x, self._y) end end
  function T:__tostring() if not self._id then return 'touchevent: released' end return fmt('touchevent: %d, %d, %d', self._id, floor(self._x), floor(self._y)) end

  -- One finger for the whole gesture, lifted whatever happens (error, Stop, thread.kill).
  local function gesture(x, y, body)
    local id = free(3) local ok, e = press_down(id, x, y) if not ok then return nil, e end
    local guard <close> = setmetatable({}, { __close = function() lift(id) end })
    ok, e = body(id) if not ok then return nil, e end return true
  end
  function touch.tap(...)
    local n, x, y, hold, after = select('#', ...), ... x, y = point(n, 1, 'touch.tap', x, y)
    local ms, rest = hold == nil and 15 or num(hold), after == nil and 0 or num(after)
    if not ms then bad(1, '3interval', 'touch.tap', 'opt.number', type(hold)) end if not rest then bad(1, '4delay', 'touch.tap', 'opt.number', type(after)) end
    local ok, e = gesture(x, y, function(id) if ms > 0 then sleep(ms) end return lift(id, x, y) end)
    if not ok then return nil, e end if rest > 0 then sleep(rest) end return true
  end
  touch.click = touch.tap
  function touch.swipe(x1, y1, x2, y2, ms, steps)                                             -- extension of XtouchPR
    ms, steps = num(ms) or 300, max(1, floor(num(steps) or 20)) x1, y1 = point(4, 1, 'touch.swipe', x1, y1) x2, y2 = point(4, 3, 'touch.swipe', x2, y2)
    return gesture(x1, y1, function(id)
      for i = 1, steps do local ok, e = move(id, x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps) if not ok then return nil, e end sleep(ms / steps) end
      return lift(id, x2, y2) end)
  end
  touch.drag = touch.swipe
  setmetatable(touch, { __call = function(_, ...) local n, x, y = select('#', ...), ... x, y = point(n, 1, 'touch', x, y) return begin(x, y, 2) end })

  -- Older forms: finger 1 unless three values are given.
  local function old(fn, act) return function(...)
    local n, a, b, c = select('#', ...), ...
    if n < 3 then local x, y = point(n, 1, fn, a, b) return act(1, x, y) end
    local id = finger(a, fn) local x, y = point(n, 2, fn, b, c) return act(id, x, y)
  end end
  touch.old_down = old('touch.down', function(id, x, y) local ok, e = press_down(id, x, y) if not ok then return nil, e end return id end)
  touch.old_move = old('touch.move', moved)
  local old_up = old('touch.up', lift)
  function touch.old_up(...) if select('#', ...) == 0 then return lift(1) elseif select('#', ...) == 1 then return lift(finger(..., 'touch.up')) end return old_up(...) end

  function touch.init(...) local n, o = select('#', ...), ... local v = num(o) if not v then bad(1, '1(orien)', 'screen.init', 'number', plain(n, 1, o)) end return screen.init(max(0, min(3, floor(v)))) end
  function touch.set_accuracy(...) local n, v = select('#', ...), ... local a = num(v) if not a then cbad(1, 'touch.set_accuracy', 'number', plain(n, 1, v)) end N.accuracy(a) end
  -- The original varies pressure and angle at random in mode 0 and sends plain values in mode 1. Ours are plain in every mode.
  function touch.set_mode(...) local n, v = select('#', ...), ... if not num(v) then cbad(1, 'touch.set_mode', 'number', plain(n, 1, v)) end end
  local pose = touch.show_pose
  function touch.show_pose(...) local n, on = select('#', ...), ... if type(on) ~= 'boolean' then bad(1, '1(show)', 'touch.show_pose', 'boolean', got(n, 1, on)) end return pose(on) end
  touch.set_show_pose = touch.show_pose
  function touch.hand_begin() N.hand(true) end
  function touch.hand_end() N.hand(false) end
  -- Several fingers in one event: { { id =, x =, y =, event = 'down' | 'move' | 'up' }, … } or { { id, x, y, 0 | 1 | 2 }, … }.
  -- ASSUMPTION: the original only showed that each item needs numbers; its field names are not known.
  local PHASE = { down = 0, on = 0, move = 1, up = 2, off = 2, ['touch.on'] = 0, ['touch.move'] = 1, ['touch.off'] = 2, [0] = 0, [1] = 1, [2] = 2 }
  function touch.send_multi(...)
    local n, list = select('#', ...), ... if type(list) ~= 'table' then cbad(1, 'touch.send_multi', 'table', plain(n, 1, list)) end
    local todo = {}
    for i, t in ipairs(list) do
      local id, x, y, phase if type(t) == 'table' then id, x, y, phase = num(t.id or t.finger or t[1]), num(t.x or t[2]), num(t.y or t[3]), PHASE[t.event or t.phase or t[4] or false] end
      if not (id and x and y and phase and id >= 0 and id <= 29) then cbad(-1, 'send_multi', 'number', 'nil') end todo[i] = { floor(id), x, y, phase }
    end
    N.hand(true) local guard <close> = setmetatable({}, { __close = function() N.hand(false) end })
    for _, t in ipairs(todo) do if t[4] == 0 then press_down(t[1], t[2], t[3]) elseif t[4] == 1 then moved(t[1], t[2], t[3]) else lift(t[1], t[2], t[3]) end end
  end
end

-- ---------- key ----------
do
  local down0, up0, press0, type0 = key.down, key.up, key.press, key.send_text
  local K, global, routed = {}, nil, {} K.__index = K                                         -- routed[usage]: keyboard that was given the press
  local function code(lv, n, a, b, fn)                                                       -- -> page, usage, or the name alone when this host cannot translate it
    if type(a) == 'number' then local u = num(b) if not u then error(fmt("bad argument #2(key_code) to 'key' (number expected, got %s)", plain(n, 2, b)), lv + 2) end return floor(a), floor(u) end
    if type(a) ~= 'string' then bad(lv + 1, '1(key_code)', fn, 'string.number', plain(n, 1, a)) end
    local page, usage = N.key(a) if page == false or a == '' then bad(lv + 1, '1(key_code)', fn, 'key_code string', "invalid keycode '" .. a .. "'") end
    if not page then return a end return page, usage
  end
  local function object(page, usage) return setmetatable({ _page = page, _usage = usage }, K) end
  local function hardware(page) return global and page == 7 and global._device and global end
  local function send_down(page, usage) local kb = hardware(page) if kb then routed[usage] = kb return kb:down(page, usage) end return down0(page, usage) end
  local function send_up(page, usage)
    local kb = page == 7 and routed[usage] if kb then routed[usage] = nil if not kb._device then return true end return kb:up(page, usage) end      -- released with its keyboard
    kb = hardware(page) if kb then return kb:up(page, usage) end return up0(page, usage)
  end
  local function send_press(page, usage, ms)
    local kb = hardware(page) if kb then return kb:press(page, usage, ms) end
    if usage then return press0(page, usage, ms or 0) end return press0(page, ms or 0)
  end
  local function result(self, ok, e) if not ok then return nil, e end return self end
  function K:down() return result(self, send_down(self._page, self._usage)) end
  function K:up() return result(self, send_up(self._page, self._usage)) end
  function K:press(ms) return result(self, send_press(self._page, self._usage, num(ms))) end
  function key.down(...) local n, a, b = select('#', ...), ... a, b = code(1, n, a, b, 'key.down') return result(object(a, b), send_down(a, b)) end
  function key.up(...) local n, a, b = select('#', ...), ... a, b = code(1, n, a, b, 'key.up') return result(object(a, b), send_up(a, b)) end
  function key.press(...)                                                                    -- a third value (second after a name): milliseconds to hold, extension of XtouchPR
    local n, a, b, c = select('#', ...), ... local hold if type(a) == 'number' then hold = c else hold = b end
    if hold ~= nil and not num(hold) then error('key.press: thời gian giữ phải là số mili-giây', 2) end
    a, b = code(1, n, a, b, 'key.press') return result(object(a, b), send_press(a, b, num(hold)))
  end
  setmetatable(key, { __call = function(_, ...) local n, a, b = select('#', ...), ... return object(code(1, n, a, b, 'key')) end })

  -- Shift down, wait, key down, half the pause, key up, the pause, Shift up, wait. Characters without a key are skipped (the original says nothing about them, here they are counted in the second value).
  local function type_text(s, delay, shift, press, release)
    local skipped = 0
    for i = 1, #s do
      local usage, upper = N.ascii(s:byte(i))
      if not usage then if s:byte(i) < 0x80 or s:byte(i) >= 0xC0 then skipped = skipped + 1 end
      else
        local used, shifted local guard <close> = setmetatable({}, { __close = function() if used then release(usage) end if shifted then release(0xE1) end end })
        local ok, e
        if upper then ok, e = press(0xE1) if not ok then return nil, e end shifted = true if shift > 0 then sleep(shift) end end
        ok, e = press(usage) if not ok then return nil, e end used = true
        if delay > 0 then sleep(delay / 2) end
        used = nil ok, e = release(usage) if not ok then return nil, e end
        if delay > 0 then sleep(delay) end
        if upper then shifted = nil ok, e = release(0xE1) if not ok then return nil, e end if shift > 0 then sleep(shift) end end
      end
    end
    if skipped > 0 then return true, fmt('bỏ qua %d ký tự không có phím', skipped) end
    return true
  end
  local function pauses(fn, n, delay, shift)
    local d, s = delay == nil and 0 or num(delay), shift == nil and 0 or num(shift)
    if not d then bad(2, '2(delay)', fn, 'opt.number', got(n, 2, delay)) end if not s then bad(2, '3(shift_delay)', fn, 'opt.number', got(n, 3, shift)) end
    return max(0, d), max(0, s)
  end
  function key.send_text(...)
    local n, s, delay, shift = select('#', ...), ... s = text(n, 1, 'text', 'key.send_text', s) delay, shift = pauses('key.send_text', n, delay, shift)
    if global and global._device then return global:send_text(s, delay, shift) end
    if not N.ascii(97) then return type0(s, floor(shift)) end
    return type_text(s, delay, shift, function(u) return down0(7, u) end, function(u) return up0(7, u) end)
  end
  app.input_text = key.send_text
  -- Text of any language, sent like the choice of an input method; the pasteboard is not used. "\b" deletes.
  function key.input_text(...)
    local n, s, enter = select('#', ...), ... s = text(n, 1, 'text', 'key.input_text', s)
    if s:find('\0', 1, true) or not utf8.len(s) then return false, 'key.input_text: không phải UTF-8 hợp lệ' end
    for part, back in (s .. '\0'):gmatch('([^\b%z]*)([\b%z])') do
      if part ~= '' then local ok, e = N.unicode(part) if not ok then return false, e end end
      if back == '\b' then sleep(20) local ok, e = send_press(7, 0x2A) if not ok then return false, e end sleep(20) end
    end
    if enter then sleep(20) local ok, e = send_press(7, 0x28) if not ok then return false, e end end
    return true
  end

  -- ---------- virtual keyboard, mouse and gamepad ----------
  -- An object owns one device; its keys are released and the device leaves when the object is disconnected or collected, or the script ends.
  local function connect(class, label, properties, defaults, descriptor)
    if properties ~= nil and type(properties) ~= 'table' then error(fmt("bad argument #1 to 'connect' (table expected, got %s)", type(properties)), 3) end
    local p = {} for k, v in pairs(defaults) do p[k] = v end for k, v in pairs(properties or {}) do if type(k) == 'string' then p[k] = math.tointeger(v) or v end end
    local device, e = N.device_open(p, descriptor) if not device then return nil, e end
    sleep(300)                                                                               -- iOS takes in a new device
    return setmetatable({ _device = device, _properties = p, _label = label }, class)
  end
  local function ready(self) if not self._device then return false, self._label .. ' is disconnected' end if self._busy then return false, self._label .. ' is busy' end return true end
  local function deliver(self, report, strict)
    if N.device_report(self._device, report) then return true end
    if strict then N.device_close(self._device) self._device = nil end return false, self._label .. ': iOS did not accept the input'
  end
  local function disconnect(self, neutral)
    if not self._device then return true end if self._busy then return false, self._label .. ' is busy' end
    N.device_report(self._device, neutral) N.device_close(self._device) self._device = nil return true
  end
  local function hold(self, ms) self._busy = true local guard <close> = setmetatable({}, { __close = function() self._busy = nil end }) if ms > 0 then sleep(ms) end end
  local function copy(self) local o = {} for k, v in pairs(self._properties) do o[k] = v end return o end
  local function milliseconds(v, default) if v == nil then return default end v = num(v) if not v or v < 0 then error("bad argument #2 to 'press' (non-negative number expected)", 3) end return v end

  local BOARD = {} BOARD.__index = BOARD
  local BOARD_REPORT = '\x05\x01\x09\x06\xA1\x01' .. '\x05\x07\x19\xE0\x29\xE7\x15\x00\x25\x01\x75\x01\x95\x08\x81\x02' .. '\x75\x08\x95\x01\x81\x01' ..
    '\x05\x08\x19\x01\x29\x05\x75\x01\x95\x05\x91\x02\x75\x03\x95\x01\x91\x01' .. '\x05\x07\x19\x00\x2A\xFF\x00\x15\x00\x26\xFF\x00\x75\x08\x95\x06\x81\x00\xC0'
  local function board_send(self)
    local mods, keys = 0, {} for u in pairs(self._keys) do if u >= 0xE0 and u <= 0xE7 then mods = mods | 1 << (u - 0xE0) else keys[#keys + 1] = u end end
    table.sort(keys) if #keys > 6 then keys = { 1, 1, 1, 1, 1, 1 } end for i = #keys + 1, 6 do keys[i] = 0 end                    -- 1: more keys than the report can name
    return deliver(self, string.char(mods, 0, table.unpack(keys)))
  end
  local function board_key(self, fn, n, a, b) local ok, e = ready(self) if not ok then return nil, e end local page, usage = code(2, n, a, b, fn)
    if page ~= 7 or not usage or usage < 4 or usage > 0xE7 then return nil, self._label .. ': only keys of usage page 0x07' end return usage end
  local function board_set(self, usage, on) local was = self._keys[usage] self._keys[usage] = on or nil if (was or false) == on then return true end local ok, e = board_send(self) if not ok then self._keys[usage] = was end return ok, e end
  function BOARD:down(...) local n, a, b = select('#', ...), ... local usage, e = board_key(self, ':down', n, a, b) if not usage then return false, e end return board_set(self, usage, true) end
  function BOARD:up(...) local n, a, b = select('#', ...), ... local usage, e = board_key(self, ':up', n, a, b) if not usage then return false, e end return board_set(self, usage, false) end
  function BOARD:press(...)
    local n, a, b, c = select('#', ...), ... local ms = milliseconds(type(a) == 'number' and c or type(a) ~= 'number' and b or nil, 10)
    local usage, e = board_key(self, ':press', n, a, b) if not usage then return false, e end
    if self._keys[usage] then return true end                                                -- held by the script: stays held
    local ok ok, e = board_set(self, usage, true) if not ok then return false, e end
    local guard <close> = setmetatable({}, { __close = function() if self._keys[usage] then board_set(self, usage, false) end end })
    hold(self, ms) return board_set(self, usage, false)
  end
  function BOARD:send_text(...)
    local n, s, delay, shift = select('#', ...), ... s = text(n, 1, 'text', ':send_text', s) delay, shift = pauses(':send_text', n, delay, shift)
    local ok, e = ready(self) if not ok then return false, e end
    for i = 1, #s do if not N.ascii(s:byte(i)) then return false, self._label .. ': no key for some of the text' end end
    local before = {} for u in pairs(self._keys) do before[u] = true end
    self._busy = true local guard <close> = setmetatable({}, { __close = function() self._busy = nil end })
    ok, e = type_text(s, delay, shift, function(u) return before[u] or board_set(self, u, true) end, function(u) return before[u] or board_set(self, u, false) end)
    if not ok then return false, e end return true
  end
  function BOARD:is_connected() return self._device ~= nil end
  BOARD.get_properties = copy
  function BOARD:disconnect() local ok, e = disconnect(self, ('\0'):rep(8)) if ok then self._keys = {} if global == self then global = nil end end return ok, e end
  BOARD.__gc = function(self) self._busy = nil self:disconnect() end
  function key.connect_keyboard(p)
    local kb, e = connect(BOARD, 'hardware keyboard', p, { VendorID = 0x5858, ProductID = 1, Product = 'XXTouch Keyboard', Manufacturer = 'XXTouch', Transport = 'USB' }, BOARD_REPORT)
    if not kb then return nil, e end kb._keys = {} return kb
  end
  local connecting
  function key.connect_global_keyboard(p)
    if connecting or global then return nil, 'a global hardware keyboard is already connected' end
    connecting = true local guard <close> = setmetatable({}, { __close = function() connecting = nil end })
    local kb, e = key.connect_keyboard(p) if not kb then return nil, e end global = kb return kb
  end
  function key.get_global_keyboard() return global end
  function key.disconnect_global_keyboard() if not global then return true end return global:disconnect() end

  local MOUSE = {} MOUSE.__index = MOUSE
  local MOUSE_REPORT = '\x05\x01\x09\x02\xA1\x01\x09\x01\xA1\x00' .. '\x05\x09\x19\x01\x29\x20\x15\x00\x25\x01\x75\x01\x95\x20\x81\x02' .. '\x05\x01\x09\x30\x09\x31\x16\x01\xF8\x26\xFF\x07\x75\x10\x95\x02\x81\x06' ..
    '\x09\x38\x15\x81\x25\x7F\x75\x08\x95\x01\x81\x06' .. '\x05\x0C\x0A\x38\x02\x95\x01\x81\x06\xC0\xC0'
  local NAMES = { left = 1, right = 2, middle = 3, back = 4, forward = 5 }
  local function button(v, names, fn)
    local b = v if type(v) == 'string' then b = names[v:lower()] if not b then error(fmt("bad argument #1 to '%s' (unknown button '%s')", fn, v), 3) end return b end
    b = type(v) == 'number' and math.tointeger(v) if not b then error(fmt("bad argument #1 to '%s' (string or integer expected, got %s)", fn, math.type(v) or type(v)), 3) end
    if b < 1 or b > 32 then error(fmt("bad argument #1 to '%s' (button 1..32 expected, got %d)", fn, b), 3) end return b
  end
  local function whole(v, i, limit, fn) local n = type(v) == 'number' and math.tointeger(v) if not n then error(fmt("bad argument #%d to '%s' (integer expected, got %s)", i, fn, math.type(v) or type(v)), 3) end
    if n < -limit or n > limit then error(fmt("bad argument #%d to '%s' (%d..%d expected, got %d)", i, fn, -limit, limit, n), 3) end return n end
  local function mouse_send(self, dx, dy, wheel, pan) return deliver(self, string.pack('<I4i2i2i1i1', self._buttons, dx or 0, dy or 0, wheel or 0, pan or 0), true) end
  function MOUSE:move(x, y) x, y = whole(x, 1, 2047, 'move'), whole(y, 2, 2047, 'move') local ok, e = ready(self) if not ok then return false, e end return mouse_send(self, x, y) end
  function MOUSE:scroll(x, y) x, y = whole(x, 1, 127, 'scroll'), whole(y, 2, 127, 'scroll') local ok, e = ready(self) if not ok then return false, e end return mouse_send(self, 0, 0, y, x) end
  function MOUSE:down(b) b = button(b, NAMES, 'down') local ok, e = ready(self) if not ok then return false, e end self._buttons = self._buttons | 1 << (b - 1) return mouse_send(self) end
  function MOUSE:up(b) b = button(b, NAMES, 'up') local ok, e = ready(self) if not ok then return false, e end self._buttons = self._buttons & ~(1 << (b - 1)) return mouse_send(self) end
  function MOUSE:click(b, ms)
    b, ms = button(b, NAMES, 'click'), milliseconds(ms, 60) local ok, e = ready(self) if not ok then return false, e end
    local bit = 1 << (b - 1) if self._buttons & bit ~= 0 then return false, self._label .. ': the button is already pressed' end
    self._buttons = self._buttons | bit ok, e = mouse_send(self) if not ok then return false, e end
    local guard <close> = setmetatable({}, { __close = function() if self._buttons & bit ~= 0 and self._device then self._buttons = self._buttons & ~bit mouse_send(self) end end })
    hold(self, ms) self._buttons = self._buttons & ~bit return mouse_send(self)
  end
  function MOUSE:is_connected() return self._device ~= nil end
  MOUSE.get_properties = copy
  function MOUSE:disconnect() local ok, e = disconnect(self, ('\0'):rep(10)) if ok then self._buttons = 0 end return ok, e end
  MOUSE.__gc = function(self) self._busy = nil self:disconnect() end
  mouse = mouse or {}
  function mouse.connect(p)
    local m, e = connect(MOUSE, 'hardware mouse', p, { VendorID = 0x5858, ProductID = 6, VersionNumber = 1, Product = 'XXTouch Mouse', Manufacturer = 'XXTouch', Transport = 'USB' }, MOUSE_REPORT)
    if not m then return nil, e end m._buttons = 0 return m
  end

  local PAD = {} PAD.__index = PAD
  -- 32 buttons, the menu input, the four directions, two sticks of 16 bits (Y grows downwards in the report).
  local PAD_REPORT = '\x05\x01\x09\x05\xA1\x01' .. '\x05\x09\x19\x01\x29\x20\x15\x00\x25\x01\x75\x01\x95\x20\x81\x02' .. '\x05\x01\x09\x3D\x95\x01\x81\x02\x75\x03\x81\x01' .. '\x75\x01\x05\x01\x09\x90\x09\x91\x09\x92\x09\x93\x95\x04\x81\x02' ..
    '\x09\x01\xA1\x00\x09\x30\x09\x31\x09\x32\x09\x35\x16\x01\x80\x26\xFF\x7F\x75\x10\x95\x04\x81\x02\xC0\xC0'
  local PADS = { a = 1, b = 2, x = 3, y = 4, left_shoulder = 5, left_bumper = 5, lb = 5, l1 = 5, right_shoulder = 6, right_bumper = 6, rb = 6, r1 = 6, left_trigger = 7, lt = 7, l2 = 7, right_trigger = 8, rt = 8, r2 = 8,
    left_stick = 9, l3 = 9, right_stick = 10, r3 = 10, l4 = 11, left_paddle = 11, r4 = 12, right_paddle = 12, m1 = 13, m2 = 14, m3 = 15, m4 = 16, start = 33, menu = 33 }
  local function pad_clear(self) self._bits, self._dpad, self._axes = 0, 0, { 0, 0, 0, 0 } end
  local function pad_send(self) return deliver(self, string.pack('<I4B', self._bits & 0xFFFFFFFF, self._bits >> 32 & 1 | self._dpad << 4) .. string.pack('<i2i2i2i2', table.unpack(self._axes)), true) end
  local function pad_set(self, b, on) local bit = 1 << (b - 1) self._bits = on and self._bits | bit or self._bits & ~bit return pad_send(self) end
  function PAD:down(b) b = button(b, PADS, 'down') local ok, e = ready(self) if not ok then return false, e end return pad_set(self, b, true) end
  function PAD:up(b) b = button(b, PADS, 'up') local ok, e = ready(self) if not ok then return false, e end return pad_set(self, b, false) end
  function PAD:press(b, ms)
    b, ms = button(b, PADS, 'press'), milliseconds(ms, 60) local ok, e = ready(self) if not ok then return false, e end
    if self._bits & 1 << (b - 1) ~= 0 then return false, self._label .. ': the button is already pressed' end
    ok, e = pad_set(self, b, true) if not ok then return false, e end
    local done local guard <close> = setmetatable({}, { __close = function() if not done and self._device then pad_set(self, b, false) end end })
    hold(self, ms) done = true return pad_set(self, b, false)
  end
  function PAD:set_stick(which, x, y)
    local at = type(which) == 'string' and ({ left = 1, right = 3 })[which:lower()] if not at then error(fmt("bad argument #1 to 'set_stick' ('left' or 'right' expected, got %s)", tostring(which)), 2) end
    for i, v in ipairs { x or false, y or false } do if not finite(v) or v < -1 or v > 1 then error(fmt("bad argument #%d to 'set_stick' (number -1..1 expected, got %s)", i + 1, tostring(v)), 2) end end
    local ok, e = ready(self) if not ok then return false, e end
    self._axes[at], self._axes[at + 1] = floor(x * 32767 + 0.5), floor(-y * 32767 + 0.5) return pad_send(self)
  end
  function PAD:set_dpad(x, y) x, y = whole(x, 1, 1, 'set_dpad'), whole(y, 2, 1, 'set_dpad') local ok, e = ready(self) if not ok then return false, e end self._dpad = (y > 0 and 1 or 0) | (y < 0 and 2 or 0) | (x > 0 and 4 or 0) | (x < 0 and 8 or 0) return pad_send(self) end
  function PAD:reset() local ok, e = ready(self) if not ok then return false, e end pad_clear(self) return pad_send(self) end
  function PAD:is_connected() return self._device ~= nil end
  PAD.get_properties = copy
  function PAD:disconnect() local ok, e = disconnect(self, ('\0'):rep(13)) if ok then pad_clear(self) end return ok, e end
  PAD.__gc = function(self) self._busy = nil self:disconnect() end
  gamepad = gamepad or {}
  function gamepad.connect(p)
    local g, e = connect(PAD, 'hardware gamepad', p, { VendorID = 0x5858, ProductID = 7, VersionNumber = 1, Product = 'XXTouch Gamepad', Manufacturer = 'XXTouch', Transport = 'USB' }, PAD_REPORT)
    if not g then return nil, e end pad_clear(g) return g
  end
end

-- ---------- recording and watching the user's input ----------
do
  local source = P.event_source
  function P.event_source(name) if name == 'xxtouch.hid_event' then return N.feed(true) end return source(name) end
  function hid_start_record(form) local ok, e = N.record(form ~= nil) if not ok then return false, e end return true end      -- with any argument: one "RA(milliseconds,function,…)" line per event instead of Lua statements
  function hid_recording() return N.recording() end
  function hid_stop_record() return N.recorded() end
  -- () -> x, y of the next point the user touches; (n) -> list of n points. Touches of the script do not count.
  function catchTouchPoint(count)
    local want = count == nil and 1 or num(count) if not want then cbad(1, 'catchTouchPoint', 'number', type(count)) end
    local ok, e = N.points(true) if not ok then return nil, e end
    local guard <close> = setmetatable({}, { __close = function() N.points(false) end })
    local list = {} while #list < want do local x, y = N.points() if x then x, y = screen.rotate_xy(x, y) list[#list + 1] = { x = x, y = y } else sleep(15) end end
    if count == nil then return list[1].x, list[1].y end return list
  end
end

-- ---------- web view ----------
-- Every id names a view that exists as soon as it is asked for; what it shows and where stays until webview.destroy.
do
  local show, eval, frame, hide, destroy, layout = webview.show, webview.eval, webview.frame, webview.hide, webview.destroy, webview._layout webview._layout = nil
  local views = {}
  local function id_of(n, i, v, fn, name) if v == nil then return 1 end local id = math.type(v) == 'integer' and v if not id then bad(2, i .. '(' .. name .. ')', fn, 'opt.integer', got(n, i, v)) end return id end
  local NUMBERS = { 'x', 'y', 'width', 'height', 'level', 'alpha', 'corner_radius', 'animation_duration', 'rotate' }
  local function place(o, p)                                                                 -- p: layout of the options
    local v = views[o.id or 1]
    if not v then
      if not o.html and not o.url and (p.width == 0 or p.height == 0) and not o.empty then return true end      -- nothing to see yet
      local id, e = show(o.html or o.url or '', o.html ~= nil or o.url == nil, p.x, p.y, p.width, p.height) if not id then return nil, e end
      v = { id = id, ignores_hit = p.ignores_hit } views[o.id or 1] = v
    else p.html, p.url = o.html, o.url end
    p.ignores_hit, p.is_secure = v.ignores_hit, o.is_secure == true
    v.level = p.level
    return frame(v.id, p.x, p.y, p.width, p.height, json.encode(p))
  end
  function webview.show(...)
    local n, o = select('#', ...), ...
    if type(o) ~= 'table' then
      if type(o) == 'string' then                                                            -- older form of XtouchPR: (html or address, is html, x, y, width, height) in points
        local id, e = show(...) if not id then return nil, e end local _, _, x, y, w, h = ... if not w or not h or w == 0 or h == 0 then w, h = screen.size() local k = screen.scale_factor() or 1 w, h = w / k, h / k end frame(id, x or 0, y or 0, w, h) local k = id while views[k] do k = k + 1 end views[k] = { id = id, ignores_hit = false, level = 0 } return k
      end
      bad(1, '1(config)', 'webview.show', 'table', got(n, 1, o))
    end
    if o.id ~= nil and math.type(o.id) ~= 'integer' then bad(1, '1(config.id)', 'webview.show', 'opt.integer', type(o.id)) end
    local c = {} for k, v in pairs(o) do c[k] = v end
    for _, k in ipairs(NUMBERS) do if c[k] ~= nil then local v = num(c[k]) if not v then bad(1, '1(config.' .. k .. ')', 'webview.show', 'opt.number', type(c[k])) end c[k] = v end end
    if c.width and c.width < 0 then c.x, c.width = (c.x or 0) + c.width, -c.width end if c.height and c.height < 0 then c.y, c.height = (c.y or 0) + c.height, -c.height end
    if c.alpha then c.alpha = max(0, min(1, c.alpha)) end for _, k in ipairs { 'corner_radius', 'animation_duration' } do if c[k] then c[k] = max(0, c[k]) end end
    if c.rotate then c.rotate = floor(c.rotate / 90 + 0.5) * 90 % 360 end
    return place(c, layout(c, false))
  end
  -- x, y, width, height in points and the level, as UIKit has them.
  function webview.frame(...)
    local n, id = select('#', ...), ... id = id_of(n, 1, id, 'webview.frame', 'wv_id')
    if n >= 5 and views[id] then return frame(views[id].id, select(2, ...)) end               -- moves the view: extension of XtouchPR
    local v = views[id] local none = { x = 0, y = 0, width = 0, height = 0, level = 0 } if not v then return none end
    local s, e = frame(v.id) if not s then return nil, e end s = json.decode(s, false)
    return { x = s.x, y = s.y, width = s.width, height = s.height, level = v.level ~= 0 and v.level or s.level }
  end
  function webview.rect() return { x = 0, y = 0, width = 0, height = 0, level = 0 } end      -- the original answers zeros with and without a visible view
  function webview.hide(...) local n, id = select('#', ...), ... local v = views[id_of(n, 1, id, 'webview.hide', 'wv_id')] if v then return hide(v.id) end return true end
  function webview.destroy(...) local n, id = select('#', ...), ... id = id_of(n, 1, id, 'webview.destroy', 'wv_id') local v = views[id] if v then views[id] = nil return destroy(v.id) end return true end
  -- The value as text: objects as JSON, true as "1", nothing as "", an exception as its description.
  function webview.eval(...)
    local n, js, id = select('#', ...), ... if type(js) == 'number' and type(id) == 'string' then js, id = id, js end
    if type(js) ~= 'string' then bad(1, '1(js)', 'webview.eval', 'string', got(n, 1, js)) end id = id_of(n, 2, id, 'webview.eval', 'wv_id')
    if not views[id] then local ok, e = place({ id = id, empty = true }, layout({ width = 0, height = 0 }, false)) if not ok then return nil, e end end
    local result, e = eval(views[id].id, js) if type(result) ~= 'userdata' then return result, e end
    local job <close> = result while not job:done() do sleep(4) end
    return eval(job)
  end
end

-- ---------- dialog ----------
-- Builder form. dialog.theme, title, close_title, submit_title and engine are the defaults of new dialogs.
do
  local D, defaults = {}, { _NAME = 'xui_dialog', _VERSION = '0.3.3', engine = 'xui', title = 'Dialog', close_title = 'X', submit_title = 'Submit', theme = {
    style = 'Grouped', prefersLargeTitle = true, tintColor = '#2C3E50', foregroundColor = '#2C3E50', backgroundColor = '#F2F2F7', backgroundImage = '', cellBackgroundColor = '#FFFFFF', separatorColor = '#E5E5EA', selectedColor = '#2C3E5017',
    navigationBarColor = '#2C3E50', navigationTitleColor = '#FFFFFF', headerTextColor = '#333333', subheaderTextColor = '#4C4C4C', footerTextColor = '#333333', groupHeaderTextColor = '#333333', groupFooterTextColor = '#333333',
    labelColor = '#4C4C4C', valueColor = '#808080', textColor = '#4C4C4C', placeholderColor = '#AAAAAA', caretColor = '#2C3E50', disclosureIndicatorColor = '#BDBDBD', onTintColor = '#2C3E50', offTintColor = '#CCCCCC', thumbColor = '#FFFFFF' } }
  D.__index = D
  for k, v in pairs(defaults) do dialog[k] = v end
  package.loaded.xui_dialog = dialog
  local function valued(it) return it.default ~= nil end
  local function add(self, it, extra)
    self._items[#self._items + 1] = it local item = { _cell = it } if extra then return self, item, { _cell = { type = 'label', text = it.title } } end return self, item
  end
  local function field(self, n, label, fn)                                                   -- label of an item with a value: the key of its value, used once
    label = type(label) == 'string' and label or type(label) == 'number' and tostring(label) or bad(2, '1(label)', fn, 'string', got(n, 1, label))
    if self._fields[label] then error(fmt("bad argument #1(label) to %s , field '%s' ocuppied, you need to select another field name", fn, label), 3) end
    self._fields[label] = true return label
  end
  local function settings(n, i, v, kinds, fn)                                                -- (default value | { default =, … }) -> default, table
    if v == nil then return nil, {} end if type(v) == 'table' then return v.default, v end
    for k in kinds:gmatch('%a+') do if type(v) == k then return v, {} end end
    bad(2, i .. '(settings)', fn, 'opt.' .. kinds .. '.table', got(n, i, v))
  end
  local function choices(n, v, fn)
    if type(v) ~= 'table' then bad(2, '2(options)', fn, 'table', got(n, 2, v)) end if #v == 0 then bad(2, '2(options)', fn, 'count >= 1', 'count == 0') end
    local o = {} for _, x in ipairs(v) do if type(x) == 'string' then o[#o + 1] = x end end if #o == 0 then bad(2, '2(options)', fn, 'string_count >= 1', 'string_count == 0') end return o
  end
  local function listed(o, v) for _, x in ipairs(o) do if x == v then return true end end return false end
  local function callback(t) for _, k in ipairs { 'callback', 'action', 'on_change', 'on_click' } do if type(t[k]) == 'function' then return t[k] end end end      -- ASSUMPTION: the original's name for it is not known

  function D:add_label(...) local n, s = select('#', ...), ... return add(self, { type = 'label', text = text(n, 1, 'label', ':add_label', s) }) end
  function D:add_group(...) local n, s = select('#', ...), ... return add(self, { type = 'group', text = s == nil and ' ' or text(n, 1, 'label', ':add_group', s) }) end
  function D:add_input(...)
    local n, label, v = select('#', ...), ... label = field(self, n, label, ':add_input') local value, t = settings(n, 2, v, 'string.number', ':add_input')
    return add(self, { type = 'input', title = label, default = value == nil and '' or tostring(value), placeholder = tostring(t.placeholder or label), keyboard = t.keyboard, secure = t.isSecure == true or nil, call = callback(t) })
  end
  function D:add_switch(...) local n, label, v = select('#', ...), ... label = field(self, n, label, ':add_switch') local value, t = settings(n, 2, v, 'boolean', ':add_switch') return add(self, { type = 'switch', title = label, default = value == true, call = callback(t) }) end
  local function one(kind, fn, extra) return function(self, ...)
    local n, label, o, v = select('#', ...), ... label = field(self, n, label, fn) o = choices(n, o, fn) local value, t = settings(n, 3, v, 'string.number', fn)
    return add(self, { type = kind, title = label, options = o, default = value == nil and o[1] or tostring(value), call = callback(t) }, extra)
  end end
  D.add_picker, D.add_radio = one('picker', ':add_picker'), one('radio', ':add_radio', true)
  function D:add_checkbox(...)
    local n, label, o, v = select('#', ...), ... label = field(self, n, label, ':add_checkbox') o = choices(n, o, ':add_checkbox')
    if type(v) == 'table' and v[1] == nil and v.default ~= nil then v = v.default end if v ~= nil and type(v) ~= 'table' then v = { tostring(v) } end
    local list = {} for _, x in ipairs(v or {}) do list[#list + 1] = tostring(x) end return add(self, { type = 'checkbox', title = label, options = o, default = list }, true)
  end
  function D:add_range(...)
    local n, label, r, v = select('#', ...), ... label = field(self, n, label, ':add_range') if type(r) ~= 'table' then bad(1, '2(options)', ':add_range', 'table', got(n, 2, r)) end
    local lo, hi, step = num(r[1]), num(r[2]), r[3] == nil and 1 or num(r[3]) if not (lo and hi and step) then bad(1, '2(options)', ':add_range', 'table as {min, max[, step]}', table.deep_dump(r):gsub('^return ', '')) end
    local value, t = settings(n, 3, v, 'number', ':add_range') return add(self, { type = 'range', title = label, min = lo, max = hi, step = step, default = num(value) or lo, call = callback(t) }, true)
  end
  function D:add_image(...)
    local n, img = select('#', ...), ... if type(img) ~= 'table' and type(img) ~= 'string' and type(img) ~= 'userdata' then bad(1, '1(image)', ':add_image', 'table.string.userdata', got(n, 1, img)) end
    local ok, png = pcall(function() if type(img) == 'string' then img = assert(image.load_file(img)) end return img:png_data() end)
    if not ok or type(png) ~= 'string' then error('bad argument #1(image) to :add_image', 2) end if #png > 4 * 1024 * 1024 then error('dialog:add_image: ảnh PNG vượt 4 MiB', 2) end
    return add(self, { type = 'image', png = utils.base64_encode(png) })
  end
  -- Value: "" until the user chooses, then Unix seconds, or text when `format` (Unicode date pattern) is given.
  function D:add_datetime(...) local n, label, v = select('#', ...), ... label = field(self, n, label, ':add_datetime') if v ~= nil and type(v) ~= 'table' then bad(1, '2(settings)', ':add_datetime', 'opt.table', got(n, 2, v)) end
    v = v or {} return add(self, { type = 'datetime', title = label, default = v.default or '', mode = v.mode or 'datetime', format = v.format, call = callback(v) }) end
  function D:add_button(...)
    local n, label, v = select('#', ...), ... label = text(n, 1, 'label', ':add_button', label)
    if v ~= nil and type(v) ~= 'table' and type(v) ~= 'function' then bad(1, '2(settings)', ':add_button', 'opt.table.function', got(n, 2, v)) end
    return add(self, { type = 'button', text = label, call = type(v) == 'function' and v or v and callback(v) or nil })
  end

  local function setter(fn, name, key) return function(self, ...) local n, v = select('#', ...), ... self[key] = text(n, 1, name, fn, v) return self end end
  D.set_title, D.set_close_title, D.set_submit_title, D.set_config = setter(':set_title', 'title', '_title'), setter(':set_close_title', 'close_title', '_close'), setter(':set_submit_title', 'submit_title', '_submit'), setter(':set_config', 'config_name', '_config')
  D.title, D.close_title, D.submit_title, D.config = D.set_title, D.set_close_title, D.set_submit_title, D.set_config
  function D:set_timeout(...) local n, s, submit = select('#', ...), ... local v = num(s) if not v or type(s) == 'string' then bad(1, '1(timeout_s)', ':set_timeout', 'number', got(n, 1, s)) end self._timeout, self._submits = v, submit == true return self end
  D.timeout = D.set_timeout
  local function box(self, f) if f.width and f.width > 0 and f.height and f.height > 0 then self._frame = f end return self end
  function D:set_frame(x, y, w, h) return box(self, { x = num(x) or 0, y = num(y) or 0, width = num(w), height = num(h), radius = 0 }) end
  function D:set_size(w, h) return box(self, { width = num(w), height = num(h), radius = 10 }) end
  D.size = D.set_size
  function D:set_corner_radius(r) r = num(r) if r and r >= 0 then self._radius = r end return self end

  -- Saved values: uicfg/<name>.xcfg.
  local function file_of(self, ext) local s = self._config if not s or s == '' or #s > 128 or s:find('[/\\%z]') or s:find('..', 1, true) then return nil end return tostring(XXT_HOME_PATH) .. '/uicfg/' .. s .. (ext or '.xcfg') end
  local function saved(self)
    local p = file_of(self) if p and not file.exists(p) then p = file_of(self, '.json') end if not p or not file.exists(p) then return {} end      -- .json: earlier versions of XtouchPR
    local s = file.reads(p) if type(s) ~= 'string' then return {} end local t = json.decode(s, false) return type(t) == 'table' and t or {}
  end
  local function fits(it, v)
    local k, t = it.type, type(v)
    if k == 'switch' then return t == 'boolean' elseif k == 'picker' or k == 'radio' then return t == 'string' and (listed(it.options, v) or v == it.default) elseif k == 'range' then return finite(v) and v >= min(it.min, it.max) and v <= max(it.min, it.max)
    elseif k == 'datetime' then return t == 'string' or t == 'number'
    elseif k == 'checkbox' then if t ~= 'table' then return false end for _, x in pairs(v) do if type(x) ~= 'string' then return false end end return true end
    return t == 'string'
  end
  local function tidy(it, v) if it.type == 'checkbox' then local c = {} for i, x in ipairs(v) do c[i] = x end return c end if type(v) == 'number' then return math.tointeger(v) or v end return v end
  local function values(self) local s, out = saved(self), {} for _, it in ipairs(self._items) do if valued(it) then local v = s[it.title] if not fits(it, v) then v = it.default end out[it.title] = tidy(it, v) end end return out end
  function D:load() return false, values(self) end
  local function rows(self, now)
    local out = setmetatable({}, json.array_mt)
    for i, it in ipairs(self._items) do local c = {} for k, v in pairs(it) do if type(v) ~= 'function' then c[k] = v end end if valued(it) then c.default = now[it.title] end if it.type == 'checkbox' then c.default = setmetatable(tidy(it, c.default), json.array_mt) end out[i] = c end
    return out
  end
  local serial = 0
  function D:show()
    local now = values(self) serial = serial + 1 local name = fmt('xtouchpr.dialog.%d.%d', os.time(), serial)
    local f = self._engine == 'webview' and self._frame or nil                              -- documented: position and corners only count for this engine
    self._shown = name local guard <close> = setmetatable({}, { __close = function() self._shown = nil proc_queue_clear(name) end })
    -- While it is on the screen: a button was tapped or a value changed.
    local function listen()
      local s = proc_queue_pop(name) if not s or s == '' then return end local m = json.decode(s, false) local it = type(m) == 'table' and self._items[m.item] if not it then return end
      if m.value ~= nil and valued(it) and fits(it, m.value) then now[it.title] = tidy(it, m.value) end if it.call then it.call(m.value, self) end
    end
    local res, e = ask('form', { id = name, title = self._title, close_title = self._close, submit_title = self._submit, theme = self._theme, timeout = max(0, self._timeout), items = rows(self, now), frame = f and { x = f.x, y = f.y, width = f.width, height = f.height, radius = self._radius or f.radius } }, false, listen)
    if not res then return nil, e end
    local out = {} for _, it in ipairs(self._items) do if valued(it) then local v = type(res.values) == 'table' and res.values[it.title] if v == nil or not fits(it, v) then v = now[it.title] end out[it.title] = tidy(it, v) end end
    local submitted = res.confirmed == true or res.timed_out == true and self._submits
    if submitted and self._config then
      local p = file_of(self) if not p then return true, out, 'dialog:show: tên cấu hình không dùng làm tên tệp được, không lưu' end
      local ok, why = file.mkdir_p(tostring(XXT_HOME_PATH) .. '/uicfg') local s if ok then s, why = json.encode(out) end
      if s then ok, why = file.writes(p .. '.tmp', s) if ok then ok, why = os.rename(p .. '.tmp', p) end if ok then return true, out end end
      return true, out, 'dialog:show: không lưu được cấu hình: ' .. tostring(why)
    end
    return submitted, out
  end
  -- From another task or a button of the dialog.
  function D:dismiss() if self._shown then ask('form_close', { id = self._shown }) end end
  function D:reload() if self._shown then ask('form_update', { id = self._shown, title = self._title, close_title = self._close, submit_title = self._submit, items = rows(self, values(self)) }) end end
  setmetatable(dialog, { __call = function(_, message, timeout)
    if message ~= nil then return sys.alert(message, timeout) end                            -- dialog('text', seconds): a message
    local theme = {} for k, v in pairs(type(dialog.theme) == 'table' and dialog.theme or {}) do theme[k] = v end
    local function str(k) return type(dialog[k]) == 'string' and dialog[k] or defaults[k] end
    return setmetatable({ _items = {}, _fields = {}, _title = str('title'), _close = str('close_title'), _submit = str('submit_title'), _engine = dialog.engine, _theme = theme, _timeout = 0, _submits = false }, D)
  end })
  -- The original only answers true; what it does with a recording of the screen is not known, and here nothing depends on it.
  function register_record_notification() return true end
  function unregister_record_notification() return true end
  dialog.register_record_notification, dialog.unregister_record_notification = register_record_notification, unregister_record_notification
  -- { title =, message =, items = … } in the form of a builder dialog -> submitted; false for a table without items.
  function xui_dialog_show(...)
    local n, t = select('#', ...), ... if type(t) ~= 'table' then cbad(1, 'xui_dialog_show', 'table', plain(n, 1, t)) end
    if getmetatable(t) == D then return (t:show()) == true end return false
  end
  function xui_dialog_dismiss(...) ask('form_close', { id = '*' }) end
end

-- ---------- alerts that do not wait ----------
do
  local A = { __name = 'async_alert{object}' } local M = {} A.__index = M
  function M.dismiss(a) local s = N.inside(a) if s.state == 'pending' then s.state, s.button, s.texts = 'dismissed', 3.0, {} if s.job then s.job:cancel() s.job = nil end end end
  local function look(s)
    if s.state ~= 'pending' or not s.job or not s.job:done() then return end
    local raw = P.dialog_result(s.job) s.job = nil local t = raw and json.decode(raw, false)
    if type(t) ~= 'table' then s.state, s.button, s.texts = 'dismissed', 3.0, {} return end
    s.state, s.button, s.texts = 'done', t.timed_out and 3.0 or (s.map[t.button] or 3) + 0.0, t.texts or {}
  end
  function M.results(a) local s = N.inside(a) look(s) if s.state == 'pending' then return nil end return s.button, s.texts end      -- number of the button (3: closed), texts of the fields
  function A.__tostring(a) local s = N.inside(a) look(s) return 'async_alert (' .. s.state .. ')' end
  function A.__gc(a) M.dismiss(a) end
  -- ASSUMPTION: (message, seconds, title, button 0, 1, 2) as sys.alert, or a table with these names; the original accepted every argument it was given.
  local function new(message, timeout, title, b0, b1, b2)
    local t = type(message) == 'table' and message or { message = message, timeout = timeout, title = title, buttons = { b0, b1, b2 } }
    local labels, map, fields = setmetatable({}, json.array_mt), {}, setmetatable({}, json.array_mt)
    for i = 1, 3 do local b = type(t.buttons) == 'table' and t.buttons[i] if (type(b) == 'string' or type(b) == 'number') and b ~= '' then labels[#labels + 1] = tostring(b):gsub('[\n%z]', ' ') map[#labels] = i - 1 end end
    if #labels == 0 then labels[1], map[1] = 'OK', 0 end
    for i = 1, 2 do local f = type(t.fields) == 'table' and t.fields[i] if f then fields[i] = { hint = type(f) == 'table' and tostring(f.hint or '') or tostring(f), text = type(f) == 'table' and tostring(f.text or '') or '' } end end
    local s = { state = 'pending', map = map } s.job = P.dialog('alert', json.encode { title = t.title ~= nil and tostring(t.title) or nil, message = t.message ~= nil and tostring(t.message) or '', buttons = labels, fields = fields, timeout = max(0, num(t.timeout) or 0) })
    if not s.job then s.state, s.button, s.texts = 'dismissed', 3.0, {} end
    return N.object(A, s)
  end
  async_alert = { new = new } package.loaded.async_alert = async_alert
end

-- ---------- xui / xpp ----------
do
  local X = {} for _, k in ipairs { 'show', 'setup', 'reload', 'dismiss', 'get', 'set', 'read', 'write', 'clear' } do X[k] = xui[k] end
  local function part(n, fn, d) return text(n, 1, 'defaults', fn, d) end
  function xui.get(...) local n, d, k = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.get', d) k = text(n, 2, 'key', 'xui.get', k) return X.get(d, k) end
  function xui.set(...)
    local n, d, k, v = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.set', d) k = text(n, 2, 'key', 'xui.set', k)
    local t = type(v) if t ~= 'string' and t ~= 'number' and t ~= 'table' and t ~= 'boolean' then bad(1, '3(value)', 'xui.set', 'string.number.table.boolean', got(n, 3, v)) end return X.set(d, k, v)
  end
  function xui.read(...) local n, d = select('#', ...), ... return X.read(text(n, 1, 'defaults', 'xui.read', d)) end
  function xui.write(...) local n, d, t = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.write', d) if type(t) ~= 'table' then bad(1, '2(key-values)', 'xui.write', 'table', got(n, 2, t)) end return X.write(d, t) end
  function xui.clear(...) local n, d = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.clear', d) return X.clear(d) or d ~= '' and #d <= 200 and not d:find('^%.') and not d:find('[/%c]') and not file.exists(tostring(XXT_HOME_PATH) .. '/uicfg/' .. d .. '.plist') end      -- a part that was never saved counts as cleared
  function xui.setup(...) local n, p = select('#', ...), ... return X.setup(text(n, 1, 'xui_path', 'xui.setup', p)) end
  function xui.show(...) local _, p = select('#', ...), ... if p ~= nil and type(p) ~= 'string' then bad(1, '1(xui_name)', 'xui.show', 'opt.string', math.type(p) or type(p)) end if p == nil or p == '' then return X.dismiss() end return X.show(p) end      -- no name: only the application opens
  function xui.reload(...) local _, t = select('#', ...), ... if t ~= nil and type(t) ~= 'table' then bad(1, '1(key-values)', 'xui.reload', 'opt.table', math.type(t) or type(t)) end return X.reload() end
  xpp.xui = xui xpp.show_ui, xpp.ui_show, xpp.setup_ui, xpp.ui_setup, xpp.reload_ui, xpp.ui_reload, xpp.dismiss_ui, xpp.ui_dismiss = xui.show, xui.show, xui.setup, xui.setup, xui.reload, xui.reload, xui.dismiss, xui.dismiss
  local resource = xpp.resource_path
  function xpp.resource_path(...) local n, p = select('#', ...), ... return resource(text(n, 1, 'res_path', 'xpp.resource_path', p)) end
  package.loaded.xpp = xpp
end

-- ---------- short messages ----------
do
  function toast(s) if type(s) ~= 'string' and type(s) ~= 'number' then bad(1, '1(text)', 'toast', 'string', type(s)) end sys.toast(tostring(s)) end
  function local_toast(...) local n, s = select('#', ...), ... if type(s) ~= 'string' and type(s) ~= 'number' then cbad(1, 'local_toast', 'string', plain(n, 1, s)) end sys.toast(tostring(s)) end
  function toast_service_start(...) local n, s = select('#', ...), ... if type(s) ~= 'string' and type(s) ~= 'number' then cbad(1, 'toast_service_start', 'string', plain(n, 1, s)) end end      -- messages need no service here
  local function portrait(x, y)                                                              -- inverse of screen.rotate_xy, a turn and a shift
    local ax, ay = screen.rotate_xy(0, 0) local bx, by = screen.rotate_xy(1, 0) local cx, cy = screen.rotate_xy(0, 1) x, y = x - ax, y - ay
    return (bx - ax) * x + (by - ay) * y, (cx - ax) * x + (cy - ay) * y
  end
  function local_pose(...)                                                                   -- ([finger,] x, y): a dot for a moment
    local n, a, b, c = select('#', ...), ... local x, y = num(a), num(b) if n >= 3 then x, y = num(b), num(c) end
    if not num(a) then cbad(1, 'local_pose', 'number', plain(n, 1, a)) end if x and y then N.flash(portrait(x, y)) end
  end
end

-- ---------- text elements of the application in front ----------
do
  local NUMBERS = { button = 'Button', link = 'Link', image = 'Image', static_text = 'StaticText', header = 'Header', search_field = 'SearchField', keyboard_key = 'KeyboardKey', scrollable = 'Scrollable', slider = 'Adjustable', picker = 'Adjustable', switch = 'Toggle' }
  local function has(e, trait) for _, t in ipairs(e.traitsDescription or {}) do if t == trait then return true end end return false end
  local function fetch(o)
    local pid = o.pid if pid == nil then local e pid, e = app.front_pid() if not pid then return nil, e end end
    if pid == 0 then pid = select(2, pcall(app.pid_for_bid, 'com.apple.springboard')) end pid = num(pid) if not pid or pid <= 0 then return nil, 'ui_element: không rõ ứng dụng đang ở trước' end
    local t, e = ask('input_elements', { pid = floor(pid), x = o.x, y = o.y, depth = max(0, min(20, floor(num(o.max_level) or 0))), max = max(1, min(5000, floor(num(o.max_elements) or 1000))) }, true)
    return t and t.list, e
  end
  local builtin = { _VERSION = '0.4.7' } ui_element_builtin = builtin package.loaded.ui_element_builtin = builtin
  local function options(v, i, fn) if v == nil then return {} end if type(v) == 'table' then local o = {} for k, x in pairs(v) do o[k] = x end return o end if num(v) then return { pid = v } end error(fmt("bad argument #%d to 'ui_element_builtin.%s' (expected integer or table)", i, fn), 3) end
  function builtin.list_text_elements(v) local list = fetch(options(v, 1, 'list_text_elements')) if not list or #list == 0 then return nil, 'cannot get app ui elements' end return list end
  function builtin.text_element_at_position(...)
    local n, x, y, v = select('#', ...), ... local a, b = num(x), num(y)
    if not a then cbad(1, 'ui_element_builtin.text_element_at_position', 'number', plain(n, 1, x)) end if not b then cbad(2, 'ui_element_builtin.text_element_at_position', 'number', plain(n, 2, y)) end
    local o = options(v, 3, 'text_element_at_position') o.x, o.y = a, b if a < 0 or b < 0 then return nil, 'cannot get ui element at position' end
    local list = fetch(o) if not list or not list[1] then return nil, 'cannot get ui element at position' end return list[1]
  end
  -- The original counts how often it had to restart its helper process; there is none here.
  function builtin.get_auto_restart_call_count() return 0 end
  function builtin.set_auto_restart_call_count_threshold(...) local n, v = select('#', ...), ... if not num(v) then cbad(1, 'ui_element_builtin.set_auto_restart_call_count_threshold', 'number', plain(n, 1, v)) end end
  function builtin.stop_service() ask('input_elements_end', {}, true) return true end

  -- Documented module `ui_element`: elements by description, actions carried out with touches and keys.
  local U, S = {}, {} S.__index = S
  local function checked(e) if e.checked ~= nil then return e.checked end return nil end
  local function dress(e)
    e.isSelected, e.isToggle, e.isAdjustable, e.hittable = has(e, 'Selected'), has(e, 'Toggle'), has(e, 'Adjustable'), nil
    if e.isToggle then if e.value == '1' or e.value == '0' then e.checked = e.value == '1' end elseif e.isSelected then e.checked = true end
    local pct = type(e.value) == 'string' and e.value:match('^%s*([%d%.,]+)%s*%%') if pct and e.isAdjustable then e.absoluteValue = (tonumber((pct:gsub(',', '.'))) or 0) / 100 end
    for _, c in ipairs(e.children or {}) do dress(c) end return e
  end
  local function role_of(e, role)
    if role == 'text_field' then return e.hasTextEntry == true or has(e, 'TextEntry') or has(e, 'SearchField') elseif role == 'checkbox' or role == 'radio' then return e.isToggle or has(e, 'Button') and e.checked ~= nil
    elseif role == 'slider' then return e.isAdjustable and e.absoluteValue ~= nil elseif role == 'picker' then return e.isAdjustable and e.absoluteValue == nil elseif role == 'keyboard_key' then return e.isKeyboardKey == true or has(e, 'KeyboardKey') end
    return NUMBERS[role] ~= nil and has(e, NUMBERS[role])
  end
  local function inside_screen(e) local w, h = screen.size() local c = e.centerPoint return c ~= nil and c.x >= 0 and c.y >= 0 and c.x <= w and c.y <= h end
  local function matches(e, s)
    local title = s.title or s.text if title ~= nil and e.text ~= title then return false end
    if s.text_contains ~= nil and not (e.text and e.text:find(s.text_contains, 1, true)) then return false end
    if s.value ~= nil and tostring(e.value) ~= (type(s.value) == 'boolean' and (s.value and '1' or '0') or tostring(s.value)) then return false end if s.value_contains ~= nil and not (e.value and tostring(e.value):find(s.value_contains, 1, true)) then return false end
    if s.identifier ~= nil and e.identifier ~= s.identifier then return false end if s.bundle_id ~= nil and e.bundleId ~= s.bundle_id then return false end
    if s.role ~= nil and not role_of(e, s.role) then return false end
    if s.traits ~= nil then for _, t in ipairs(type(s.traits) == 'table' and s.traits or { s.traits }) do if not has(e, t) then return false end end end
    if s.visible ~= nil and (e.isVisible ~= false) ~= s.visible then return false end if s.hittable ~= nil and (e.isVisible ~= false and inside_screen(e)) ~= s.hittable then return false end
    if s.checked ~= nil and checked(e) ~= s.checked then return false end if s.selected ~= nil and e.isSelected ~= s.selected then return false end
    return true
  end
  local function search(list, s, out) for _, e in ipairs(list) do if matches(e, s) then out[#out + 1] = e end if e.children then search(e.children, s, out) end end return out end
  local function selector(v, fn) if type(v) ~= 'table' then error(fmt("bad argument #1 to 'ui_element.%s' (table expected, got %s)", fn, math.type(v) or type(v)), 3) end return v end
  local EXCLUDED = { exclude_visibility = { 'isVisible' }, exclude_map = { 'isMap' }, exclude_hit_state = { 'canHit', 'hitVerified', 'hitTestPoint', 'hitTestPointLogical' } }
  local function finish(list, o)
    if o.exclude_hit_state and o.include_hit_state then return nil, 'exclude_hit_state and include_hit_state cannot be used together' end
    local function each(l) for _, e in ipairs(l) do dress(e) if o.include_hit_state then e.canHit = e.isVisible ~= false and inside_screen(e) e.hitVerified, e.hitTestPoint = false, e.centerPoint end
      for k, fields in pairs(EXCLUDED) do if o[k] then for _, f in ipairs(fields) do e[f] = nil end end end if e.children then each(e.children) end end end
    each(list) return list
  end
  local function opts(o) if o == nil then return {} end if type(o) == 'table' then return o end return { pid = num(o) } end
  function U.list_text_elements(o) local list, e = builtin.list_text_elements(o) if not list then return nil, e end return finish(list, opts(o)) end
  function U.text_element_at_position(x, y, o) local item, e = builtin.text_element_at_position(x, y, o) if not item then return nil, e end local l, why = finish({ item }, opts(o)) return l and l[1], why end
  function U.snapshot(o)
    local c = {} for k, v in pairs(opts(o)) do c[k] = v end if c.max_level == nil then c.max_level = 1 end
    local list, e = fetch(c) if not list then return nil, e or 'cannot get app ui elements' end list, e = finish(list, c) if not list then return nil, e end
    return setmetatable({ elements = list, count = #list }, S)
  end
  function S:find_all(s) return search(self.elements, selector(s, 'find_all'), {}) end
  function S:find(s) local list = search(self.elements, selector(s, 'find'), {}) local e = list[math.tointeger(s.index) or 1] if not e then return nil, 'target not found' end return e end
  function U.find(s, o) selector(s, 'find') local ui, e = U.snapshot(o) if not ui then return nil, e end return ui:find(s) end
  function U.find_all(s, o) selector(s, 'find_all') local ui = U.snapshot(o) if not ui then return {} end return ui:find_all(s) end

  -- Target of an action: an element of an earlier answer, a point, or a selector looked up now (or in the snapshot).
  local function target(ui, v, o, fn)
    selector(v, fn) if v.centerPoint or v.traits and v.width then return v end
    if num(v.x) and num(v.y) and not (v.title or v.text or v.role) then return { centerPoint = { x = num(v.x), y = num(v.y) } } end
    local e if not ui then ui, e = U.snapshot(o) if not ui then return nil, e end end
    local list = search(ui.elements, v, {}) if v.index then e = list[v.index] else if #list > 1 then return nil, 'ambiguous target' end e = list[1] end
    if not e then return nil, 'target not found' end if not e.centerPoint or not inside_screen(e) then return nil, 'target not hittable' end return e
  end
  local function xy(x, y) return screen.rotate_xy(x, y) end                                  -- elements are in portrait pixels, touches in the script's orientation
  local function tap(e) local x, y = xy(e.centerPoint.x, e.centerPoint.y) local ok, why = touch.tap(x, y) if not ok then return nil, why end return true, { method = 'touch', x = e.centerPoint.x, y = e.centerPoint.y } end
  local function drag(x1, y1, x2, y2, ms) local a, b = xy(x1, y1) local c, d = xy(x2, y2) local ok, why = touch.swipe(a, b, c, d, ms or 300, 20) if not ok then return nil, why end return true, { method = 'touch', from = { x = x1, y = y1 }, to = { x = x2, y = y2 } } end
  local A = {}
  function A.click(ui, v, o) local e, why = target(ui, v, o, 'click') if not e then return nil, why end return tap(e) end
  function A.scroll(ui, a, b, c)
    local e, way, o if type(a) == 'table' then way, o = b, c local why e, why = target(ui, a, o, 'scroll') if not e then return nil, why end else way, o = a, b end
    o = opts(o) local w, h = screen.size() local box = e and e.width and e.width > 80 and e.height > 80 and e or { x = 0, y = 0, width = w, height = h }
    local p = o.point or num(o.x) and { x = o.x, y = o.y } or e and e.centerPoint or { x = w / 2, y = h / 2 } local dx, dy, times = 0, 0, max(1, floor(num(o.steps) or 1))
    if way == 'down' then dy = -0.45 elseif way == 'up' then dy = 0.45 elseif way == 'left' then dx = 0.6 elseif way == 'right' then dx = -0.6 elseif way == 'top' then dy, times = 0.6, 12 elseif way == 'bottom' then dy, times = -0.6, 12
    else error("bad argument to 'ui_element.scroll' ('down', 'up', 'left', 'right', 'top' or 'bottom' expected)", 3) end
    local x1, y1 = p.x - dx * box.width / 2, p.y - dy * box.height / 2 local x2, y2 = p.x + dx * box.width / 2, p.y + dy * box.height / 2
    local ok, info for _ = 1, times do ok, info = drag(max(2, min(w - 2, x1)), max(2, min(h - 2, y1)), max(2, min(w - 2, x2)), max(2, min(h - 2, y2)), (way == 'top' or way == 'bottom') and 120 or 350) if not ok then return nil, info end sleep(150) end
    return true, info
  end
  local function again(e, o) local new = U.text_element_at_position(e.centerPoint.x, e.centerPoint.y, { pid = opts(o).pid }) return new end
  local function chord(k) key.down('LEFTCOMMAND') sleep(30) local _, why = key.press(k) sleep(30) key.up('LEFTCOMMAND') return why end
  local function write(e, s, replace)
    local ok, info = tap(e) if not ok then return nil, info end sleep(400) if replace then local why = chord('A') if why then return nil, why end sleep(100) key.press('BACKSPACE') sleep(100) end
    if s ~= '' then local why ok, why = key.input_text(s) if not ok then ok, why = sys.input_text(s) if not ok then return nil, why end end end
    info.text = s return true, info
  end
  local function words(v, fn) if type(v) ~= 'string' and type(v) ~= 'number' then error(fmt("bad argument #2 to 'ui_element.%s' (string expected, got %s)", fn, type(v)), 3) end return tostring(v) end
  function A.input_text(ui, v, s, o) s = words(s, 'input_text') local e, why = target(ui, v, o, 'input_text') if not e then return nil, why end return write(e, s) end
  function A.set_text(ui, v, s, o) s = words(s, 'set_text') local e, why = target(ui, v, o, 'set_text') if not e then return nil, why end return write(e, s, true) end
  function A.clear_text(ui, v, o) local e, why = target(ui, v, o, 'clear_text') if not e then return nil, why end return write(e, '', true) end
  function A.toggle(ui, v, o) local e, why = target(ui, v, o, 'toggle') if not e then return nil, why end if checked(e) == nil then e = again(e, o) or e end if checked(e) == nil then return nil, 'state unavailable' end
    local ok, info = tap(e) if not ok then return nil, info end info.checked = not checked(e) return true, info end
  function A.set_checked(ui, v, on, o) if type(on) ~= 'boolean' then error(fmt("bad argument #2 to 'ui_element.set_checked' (boolean expected, got %s)", type(on)), 3) end local e, why = target(ui, v, o, 'set_checked') if not e then return nil, why end
    if checked(e) == nil then e = again(e, o) or e end if checked(e) == nil then return nil, 'state unavailable' end if checked(e) == on then return true, { checked = on, changed = false } end
    local ok, info = tap(e) if not ok then return nil, info end sleep(400) local now = again(e, o) if now and checked(now) ~= nil and checked(now) ~= on then return nil, 'value unchanged' end info.checked = on return true, info end
  -- A slider: from its knob to the wanted place. The knob does not reach the ends of the frame.
  local function slide(e, to) if not e.width or e.width < 40 then return nil, 'target not adjustable' end local edge = min(e.width / 4, 14 * (screen.scale_factor() or 2)) local span, y = e.width - 2 * edge, e.y + e.height / 2
    return drag(e.x + edge + span * max(0, min(1, e.absoluteValue or 0)), y, e.x + edge + span * max(0, min(1, to)), y, 500) end
  function A.set_value(ui, v, value, o)
    local e, why = target(ui, v, o, 'set_value') if not e then return nil, why end if type(value) == 'boolean' then return A.set_checked(ui, e, value, o) end
    if e.absoluteValue then local to = type(value) == 'string' and value:match('^%s*([%d%.]+)%s*%%') and tonumber(value:match('[%d%.]+')) / 100 or num(value) if not to then return nil, 'value not supported' end
      local before = e.value local ok, info = slide(e, to) if not ok then return nil, info end sleep(300) local now = again(e, o) if now and now.value == before and math.abs(to - e.absoluteValue) > 0.01 then return nil, 'value unchanged' end info.value = now and now.value return true, info end
    if role_of(e, 'text_field') then return write(e, tostring(value), true) end return nil, 'value not supported'
  end
  local function step(fn, sign) return function(ui, v, o) local e, why = target(ui, v, o, fn) if not e then return nil, why end local n = max(1, num(opts(o).steps) or 1)
    if e.absoluteValue then return slide(e, e.absoluteValue + sign * 0.1 * n) end if not e.isAdjustable or not e.height then return nil, 'target not adjustable' end
    local c, row, ok, info = e.centerPoint, 34 * (screen.scale_factor() or 2) for _ = 1, floor(n) do ok, info = drag(c.x, c.y, c.x, c.y - sign * row, 250) if not ok then return nil, info end sleep(350) end return true, info end end      -- wheel: one row per step
  A.increase, A.decrease = step('increase', 1), step('decrease', -1)
  for name, act in pairs(A) do U[name] = function(...) return act(nil, ...) end S[name] = act end
  ui_element = U package.loaded.ui_element = U
end
