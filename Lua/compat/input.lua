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
local function lbad(n, fn, want, got) local i = getinfo(2, 'n') error(fmt("bad argument #%s to '%s' (%s expected, got %s)", n, i and i.name or fn, want, got), 3) end      -- the C functions of the original: 'set_mode' in a script, 'touch.set_mode' through pcall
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

-- Parts that most scripts never use are compiled when they are asked for. S: what the parts share.
local S = { bad = bad, cbad = cbad, got = got, plain = plain, finite = finite, num = num, text = text, ask = ask, sleep = sleep }
local function more(part) local load = N[part] if load then N[part] = nil load(P, N, S) end end
local function later(part, ns, names) for _, k in ipairs(names) do ns[k] = function(...) more(part) return ns[k](...) end end end

-- ---------- touch ----------
do
  local down, move, up = touch.down, touch.move, touch.up
  local held, T = {}, {} T.__index = T
  local function free(lv) for i = 1, 29 do if not held[i] then return i end end if not held[0] then return 0 end error('finger pool overflow', lv + 1) end
  local function finger(v, fn)
    local id = tonumber(v) if not id then bad(2, '1(id)', fn, 'number', type(v)) end
    id = finite(id) and floor(id) or -1 if id < 0 or id > 29 then bad(2, '1(id)', fn, 'number[0~29]', 'number:' .. tostring(v)) end
    return id
  end
  local function point(n, i, fn, x, y)                                                       -- nan and inf are numbers, as in the original; they go to an edge
    local a, b = tonumber(x), tonumber(y)
    if not a then bad(2, i .. '(x)', fn, 'number', plain(n, i, x)) end if not b then bad(2, i + 1 .. '(y)', fn, 'number', plain(n, i + 1, y)) end
    return a, b
  end
  local function place(n, fn, x, y) if n == 1 then bad(2, '2(y)', fn, 'number', 'no value') end local a, b = tonumber(x), tonumber(y) if not (a and b) then if not a then bad(2, '1(x)', fn, 'number', plain(n, 1, x)) end bad(2, '2(y)', fn, 'number', plain(n, 2, y)) end return a, b end      -- the same; one value alone is a missing y
  local function extra(n, i, fn, force, twist)                                                 -- the two values after the place: pressure, angle of the finger in degrees
    local p, a = tonumber(force), tonumber(twist) if n >= i and not p then bad(2, i .. '(pressure)', fn, 'number', type(force)) end if n > i and not a then bad(2, i + 1 .. '(twist)', fn, 'number', type(twist)) end return p, a
  end
  local function press_down(id, x, y, force, twist) if held[id] then up(id, x, y) end local ok, e = down(id, x, y, force, twist) if ok then held[id] = true end return ok, e end
  local function begin(x, y, lv) local id = free(lv + 1) local ok, e = press_down(id, x, y) if not ok then error(e, lv + 1) end return setmetatable({ _id = id, _x = x, _y = y, _len = 2, _delay = 0.1 }, T) end

  -- (x, y) -> an object that takes a free finger; (finger, x, y) -> the finger.
  local function on(...)
    local n, a, b, c, force, twist = select('#', ...), ... if n < 3 then local x, y = place(n, 'touch.on', a, b) return begin(x, y, 2) end
    local id = finger(a, 'touch.on') local x, y = point(n, 2, 'touch.on', b, c) force, twist = extra(n, 4, 'touch.on', force, twist)
    local ok, e = press_down(id, x, y, force, twist) if not ok then return nil, e end return id
  end
  local function moved(id, x, y, force, twist)                                                       -- a finger that is not down lands there first
    local ok, e if not held[id] then ok, e = press_down(id, x, y) if not ok then return nil, e end end
    ok, e = move(id, x, y, force, twist) if not ok then return nil, e end return id
  end
  local function move_to(...)
    local n, a, b, c, force, twist = select('#', ...), ...
    if n < 3 then local x, y = place(n, 'touch.move', a, b) return moved(1, x, y) end
    local id = finger(a, 'touch.move') local x, y = point(n, 2, 'touch.move', b, c) force, twist = extra(n, 4, 'touch.move', force, twist) return moved(id, x, y, force, twist)
  end
  local function lift(id, x, y, force, twist) if held[id] then held[id] = nil local ok, e if x then ok, e = up(id, x, y, force, twist) else ok, e = up(id) end if not ok then return nil, e end end return id end
  local function off(...)
    local n, a, b, c, force, twist = select('#', ...), ...
    if n == 0 then return lift(1) elseif n == 1 then return lift(finger(a, 'touch.up')) end
    if n == 2 then local x, y = point(n, 1, 'touch.up', a, b) return lift(1, x, y) end
    local id = finger(a, 'touch.up') local x, y = point(n, 2, 'touch.up', b, c) force, twist = extra(n, 4, 'touch.up', force, twist) return lift(id, x, y, force, twist)
  end
  touch.on, touch.down, touch.move, touch.move_to, touch.off, touch.up = on, on, move_to, move_to, off, off

  -- The finger of an object. After :off(), or touch.off(finger), the object remembers its place; the next :move or :press touches there again.
  local function land(self) if self._id and held[self._id] then return self._id end local id = free(3) local ok, e = press_down(id, self._x, self._y) if not ok then error(e, 3) end self._id = id return id end
  -- A missing value is an error, as observed on the original (25 Dec 2026), although the handbook names defaults.
  function T:step_len(...) local n, v = select('#', ...), ... local len = num(v) if not len then bad(1, '1(step_len)', ':set_step_len', 'number', plain(n, 1, v)) end self._len = max(1, min(30, len)) return self end
  function T:step_delay(...) local n, v = select('#', ...), ... local ms = num(v) if not ms then bad(1, '1(step_delay)', ':set_step_delay', 'number', plain(n, 1, v)) end self._delay = max(0, ms) return self end
  function T:msleep(...) local n, v = select('#', ...), ... local ms = num(v) if not ms then bad(1, '1', ':msleep', 'number', plain(n, 1, v)) end sleep(max(0, ms)) return self end
  function T:sleep(...) local n, v = select('#', ...), ... local sec = num(v) if not sec then bad(1, '1', ':sleep', 'number', plain(n, 1, v)) end sleep(max(0, sec * 1000)) return self end      -- seconds, unlike msleep
  T.set_step_len, T.set_step_delay, T.delay = T.step_len, T.step_delay, T.msleep
  -- One event where the finger is, then a step of `step_len` pixels after every delay. The last step may pass the target; the finger then goes back to it, as in the original. The way is counted in whole
  -- pixels of the screen, also with screen.set_scale, and one that is no longer than a step is gone at once, without a pause. The places in between lie beside the straight line: by the cosine of its angle,
  -- added to x and taken from y (recorded on the original in 25 directions, tests/compat/observed_n4touch.lua).
  -- A step with a short pause (0.1 ms is the default) takes the original about 0.85 ms on an idle phone and 1.1 to 2.4 while the screen is being drawn: it sleeps once after every event and a sleep is as long as
  -- the system makes it. So every step sleeps once here too, and a busy phone slows both down alike; only a sleep that was shorter than usual is made up for, when the finger is more than half a millisecond early.
  -- (A second sleep to fill up every step overshot and made swipes up to a quarter slower.) Measured on two phones against 1.3.8-20261225, 29 Dec 2026 and 2 Jan 2027.
  local BEAT, SHORT, clock = 0.00085, 0.5, sys.time
  -- One sleep, and more only while the schedule is more than half a millisecond ahead. Returns when this step was over by the schedule; one that is late starts it again from now.
  local function pause(ms, due, beat)
    sleep(ms) due = due + beat local now = clock() local left = due - now if left < 0 or left > 0.01 then return now end      -- also when the clock was set
    while left > 0.0005 do sleep(min(ms, left * 1000)) left = due - clock() if left > 0.01 then return clock() end end return due
  end
  local set_scale, get_scale = screen.set_scale, P.view_scale
  local function move_pixel(id, x, y) local kx, ky = get_scale() if kx == 1 and ky == 1 then return move(id, x, y) end set_scale(1, 1) local ok, e = move(id, x, y) set_scale(kx, ky) return ok, e end
  function T:move(...)                                                                         -- pressure and angle are checked, but only :off() uses them
    local n, x, y, force, twist = select('#', ...), ... x, y = place(n, ':move', x, y) extra(n, 3, ':move', force, twist)
    local id, x0, y0, delay = land(self), self._x, self._y, self._delay
    local ok, e = move(id, x0, y0) if not ok then error(e, 2) end
    local kx, ky = get_scale() local o = screen.current_init_orien() if o == 1 or o == 2 then kx, ky = ky, kx end
    local px, py = floor(x0 * kx), floor(y0 * ky) local dx, dy = floor(x * kx) - px, floor(y * ky) - py local dist = sqrt(dx * dx + dy * dy)
    if dist > 0 or x ~= x0 or y ~= y0 then
      local len = self._len local steps, ux, uy = ceil(dist / len - 1e-9), dx / dist, dy / dist local due = clock()
      for i = 1, steps > 1 and steps < HUGE and steps or 0 do
        if delay >= SHORT then sleep(delay)
        elseif delay > 0 then
          due = pause(delay, due, BEAT)
        end
        ok, e = move_pixel(id, px + ux * (len * i + 1), py + uy * len * i - ux) if not ok then error(e, 2) end
      end
      ok, e = move(id, x, y) if not ok then error(e, 2) end
    end
    self._x, self._y = x, y return self
  end
  T.move_to = T.move
  -- Milliseconds per unit of pressure on an idle phone, measured on the original for the speeds 1..100. One event per unit and the last one again, a short sleep after each but at speed 100: above a page that listens
  -- :press(500, 50) takes the original 450 to 480 ms instead of 210.
  local PACE = { { 1, 1.1 }, { 25, 0.57 }, { 50, 0.42 }, { 75, 0.39 }, { 90, 0.35 }, { 99, 0.32 }, { 100, 0.03 } }
  function T:press(...)
    local n, force, speed = select('#', ...), ...
    local f, s = force == nil and 1000 or num(force), speed == nil and 100 or num(speed)
    if not f then bad(1, '1(pressure)', ':press', 'number', plain(n, 1, force)) end if not s then bad(1, '2(speed)', ':press', 'number', plain(n, 2, speed)) end
    f, s = max(0, min(10000, f)), max(1, min(100, s))
    local rate = PACE[1][2] for i = 2, #PACE do local a, b = PACE[i - 1], PACE[i] if s >= a[1] then rate = a[2] + (b[2] - a[2]) * min(1, (s - a[1]) / (b[1] - a[1])) end end
    local id, steps, due = land(self), floor(f), clock()
    for i = 1, steps do
      local ok, e = move(id, self._x, self._y, i) if not ok then error(e, 2) end
      if s < 100 then due = pause(min(0.1, rate), due, rate / 1000)
      elseif i % 50 == 0 or i == steps then                                                    -- too short to sleep after each: the schedule is kept in groups, and Stop is heard there
        due = due + rate / 1000 * (i % 50 == 0 and 50 or i % 50) local left = due - clock() if left < 0 or left > 0.5 then due = clock() left = 0 end sleep(left * 1000)
      end
    end
    local ok, e = move(id, self._x, self._y, f >= 1 and f or nil) if not ok then error(e, 2) end return self
  end
  function T:off(...)
    local n, x, y, force, twist = select('#', ...), ... if n > 0 then x, y = place(n, ':up', x, y) force, twist = extra(n, 3, ':up', force, twist) else x, y = self._x, self._y end
    local id = self._id if id then self._id, self._x, self._y = nil, x, y local ok, e = lift(id, x, y, force, twist) if not ok then error(e, 2) end end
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
    local n, x, y, hold, after = select('#', ...), ... x, y = point(n, 1, 'touch.tap', x, y) for i, v in ipairs { x, y } do if not finite(v) then bad(1, i == 1 and '1(x)' or '2(y)', 'touch.tap', 'number', v ~= v and 'nan' or tostring(v)) end end
    local ms, rest = hold == nil and 15 or num(hold), after == nil and 0 or num(after)
    if not ms then bad(1, '3interval', 'touch.tap', 'opt.number', type(hold)) end if not rest then bad(1, '4delay', 'touch.tap', 'opt.number', type(after)) end
    local ok, e = gesture(x, y, function(id) if ms > 0 then sleep(ms) end return lift(id, x, y) end)
    if not ok then return nil, e end if rest > 0 then sleep(rest) end return nil      -- one nil, as in the original; a second value is the reason why nothing was tapped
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

  -- Older forms: finger 1 unless three values are given. They are touchDown, touchMove and touchUp too (ts_body.lua).
  local function old(fn, act) return function(...)
    local n, a, b, c, force, twist = select('#', ...), ...
    if n < 3 then local x, y = place(n, fn, a, b) return act(1, x, y) end
    local id = finger(a, fn) local x, y = point(n, 2, fn, b, c) force, twist = extra(n, 4, fn, force, twist) return act(id, x, y, force, twist)
  end end
  touch.old_down = old('touch.down', function(id, x, y, force, twist) local ok, e = press_down(id, x, y, force, twist) if not ok then return nil, e end return id end)
  touch.old_move = old('touch.move', moved)
  function touch.old_up(...)
    local n, a, b, c = select('#', ...), ... if n == 0 then return lift(1) elseif n == 1 then return lift(finger(a, 'touch.up')) end
    if n == 2 then local x, y = point(n, 1, 'touch.up', a, b) return lift(1, x, y) end local id = finger(a, 'touch.up') local x, y = point(n, 2, 'touch.up', b, c) return lift(id, x, y)
  end

  function touch.init(...) local n, o = select('#', ...), ... local v = num(o) if not v then bad(1, '1(orien)', 'screen.init', 'number', plain(n, 1, o)) end return screen.init(max(0, min(3, floor(v)))) end
  function touch.set_accuracy(...) local n, v = select('#', ...), ... local a = num(v) if not a then lbad(1, 'touch.set_accuracy', 'number', plain(n, 1, v)) end N.accuracy(a) end
  -- Every event carries a small pressure and an angle of the finger that change at random; in mode 1 the angle stays 0.
  function touch.set_mode(...) local n, v = select('#', ...), ... local mode = num(v) if not mode then lbad(1, 'touch.set_mode', 'number', plain(n, 1, v)) end N.mode(max(-1, min(9, floor(mode)))) end
  local pose, shown = touch.show_pose, false
  function touch.show_pose(...) local n, on = select('#', ...), ... if type(on) ~= 'boolean' then bad(1, '1(show)', 'touch.show_pose', 'boolean', got(n, 1, on)) end local was = shown local ok, e = pose(on) if not ok and e then return false, e end shown = on return was end      -- what it was before
  touch.set_show_pose = touch.show_pose
  function touch.hand_begin() N.hand(true) end
  function touch.hand_end() N.hand(false) end
  -- Several fingers in one event: { { 'on' | 'off' | anything else = move, finger, x, y[, pressure[, angle]] }, … }. Recorded on the original: 'on' of a finger that is down and a move of one that is not do
  -- nothing, entries that are not tables are left out.
  function touch.send_multi(...)
    local n, list = select('#', ...), ... if type(list) ~= 'table' then lbad(1, 'touch.send_multi', 'table', plain(n, 1, list)) end
    local todo = {}
    for _, t in ipairs(list) do if type(t) == 'table' then
      local v = { rawget(t, 1) } for i = 2, 4 do local x = rawget(t, i) v[i] = num(x) if not v[i] then lbad(-1, 'touch.send_multi', 'number', type(x)) end end v[5], v[6] = num(rawget(t, 5)), num(rawget(t, 6)) if v[2] >= 0 and v[2] <= 29 then v[2] = floor(v[2]) todo[#todo + 1] = v end
    end end
    N.hand(true) local guard <close> = setmetatable({}, { __close = function() N.hand(false) end })
    for _, t in ipairs(todo) do local what, id, x, y, force, twist = t[1], t[2], t[3], t[4], t[5], t[6]
      if what == 'off' then lift(id, x, y, force, twist) elseif held[id] then if what ~= 'on' then move(id, x, y, force, twist) end elseif what == 'on' then press_down(id, x, y, force, twist) end
    end
  end
end

-- ---------- key ----------
do
  local down0, up0, press0, type0 = key.down, key.up, key.press, key.send_text
  local K, routed = {}, {} K.__index = K                                                      -- routed[usage]: keyboard that was given the press
  local function code(lv, n, a, b, fn)                                                       -- -> page, usage, or the name alone when this host cannot translate it
    if type(a) == 'number' then local u = num(b) if not u then bad(lv + 1, '2(key_code)', 'key', 'number', plain(n, 2, b)) end return floor(a), floor(u) end
    if type(a) ~= 'string' then bad(lv + 1, '1(key_code)', fn, 'string.number', plain(n, 1, a)) end
    local page, usage = N.key(a) if page == false and #a == 1 then local u, shifted = N.ascii(a:byte()) if u and shifted then return 7, u, true end end      -- "!": the key 1; key.press holds Shift for it
    if page == false or a == '' then bad(lv + 1, '1(key_code)', fn, 'key_code string', "invalid keycode '" .. a:upper() .. "'") end
    if not page then return a end return page, usage
  end
  local function object(page, usage) return setmetatable({ _page = page, _usage = usage }, K) end
  local function hardware(page) local kb = S.global return kb and page == 7 and kb:is_connected() and kb end
  local boxed = {}                                                                           -- keys an open box of this script has taken
  local letters, shifts, char = nil, {}, string.char                                         -- usage + 256 with Shift -> the character it types; Shift keys this script holds
  local function box_takes(usage)
    if not P.box_key then return false end
    if not letters then letters = {} for c = 32, 126 do local u, upper = N.ascii(c) if u then letters[upper and u + 256 or u] = char(c) end end end
    return P.box_key(usage, letters[next(shifts) and usage + 256 or usage])
  end
  local function send_down(page, usage) local mine = page == 7 and box_takes(usage) if page == 7 and (usage == 0xE1 or usage == 0xE5) then shifts[usage] = true end if mine then boxed[usage] = true return true end local kb = hardware(page) if kb then routed[usage] = kb return kb:down(page, usage) end return down0(page, usage) end
  local function send_up(page, usage)
    if page == 7 then shifts[usage] = nil end
    if page == 7 and boxed[usage] then boxed[usage] = nil return true end
    local kb = page == 7 and routed[usage] if kb then routed[usage] = nil if not kb:is_connected() then return true end return kb:up(page, usage) end      -- released with its keyboard
    kb = hardware(page) if kb then return kb:up(page, usage) end return up0(page, usage)
  end
  local function send_press(page, usage, ms)
    if page == 7 and box_takes(usage) then return true end
    local kb = hardware(page) if kb then return kb:press(page, usage, ms) end
    if usage then return press0(page, usage, 0) end return press0(page, 0)      -- a real key is never held, as observed
  end
  local function result(self, ok, e) if not ok then return nil, e end return self end
  function K:down() return result(self, send_down(self._page, self._usage)) end
  function K:up() return result(self, send_up(self._page, self._usage)) end
  function K:press() return result(self, send_press(self._page, self._usage)) end
  function key.down(...) local n, a, b = select('#', ...), ... a, b = code(1, n, a, b, 'key.down') return result(object(a, b), send_down(a, b)) end
  function key.up(...) local n, a, b = select('#', ...), ... a, b = code(1, n, a, b, 'key.up') return result(object(a, b), send_up(a, b)) end
  function key.press(...)                                                                    -- down and up at once; the pause (after the name or the two numbers) is checked and used by the global virtual keyboard only
    local n, a, b = select('#', ...), ... local shifted, at = nil, type(a) == 'number' and 3 or 2 a, b, shifted = code(1, n, a, b, 'key.press')
    local ms = (select(at, ...)) if ms ~= nil and type(ms) ~= 'number' then bad(1, at .. '(press_delay)', 'key.press', 'opt.number', type(ms)) end
    if not shifted then return result(object(a, b), send_press(a, b, ms)) end
    local ok, e = send_down(7, 0xE1) if not ok then return nil, e end ok, e = send_press(a, b) send_up(7, 0xE1) return result(object(a, b), ok, e)
  end
  local class = { __call = function(_, ...) local n, a, b = select('#', ...), ... a, b = code(1, n, a, b, 'key') return object(a, b) end } class.__index = class setmetatable(key, class)      -- __index is the metatable itself, as in the original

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
    if not d then bad(2, '2(type_delay)', fn, 'opt.number', got(n, 2, delay)) end if not s then bad(2, '3(shift_delay)', fn, 'opt.number', got(n, 3, shift)) end
    return max(0, d), max(0, s)
  end
  function key.send_text(...)
    local n, s, delay, shift = select('#', ...), ... s = text(n, 1, 'text', 'key.send_text', s) delay, shift = pauses('key.send_text', n, delay, shift)
    local ok, e local kb = not (P.box_takes_text and P.box_takes_text()) and hardware(7) if kb then ok, e = kb:send_text(s, delay, shift) elseif not N.ascii(97) then ok, e = type0(s, floor(shift))
    else ok, e = type_text(s, delay, shift, function(u) return send_down(7, u) end, function(u) return send_up(7, u) end) end
    if not ok then return nil, e end                                                          -- nothing when it was typed, as in the original
  end
  app.input_text = key.send_text
  -- Text of any language, sent like the choice of an input method; the pasteboard is not used. "\b" deletes.
  function key.input_text(...)
    local n, s, enter = select('#', ...), ... if type(s) == 'number' then s = tostring(s) elseif type(s) ~= 'string' then error(fmt("bad argument #1 to 'key_input_text' (string expected, got %s)", type(s)), 1) end      -- the original's wording, with a place in front
    if s:find('\0', 1, true) or not utf8.len(s) then return false, 'key.input_text: không phải UTF-8 hợp lệ' end
    for part, back in (s .. '\0'):gmatch('([^\b%z]*)([\b%z])') do
      if part ~= '' then local ok, e = N.unicode(part) if not ok then return false, e end end
      if back == '\b' then sleep(20) local ok, e = send_press(7, 0x2A) if not ok then return false, e end sleep(20) end
    end
    if enter then sleep(20) local ok, e = send_press(7, 0x28) if not ok then return false, e end end
    return true
  end

  -- Virtual keyboard, mouse and gamepad: input_devices.lua, loaded when one is connected.
  S.code, S.pauses, S.type_text = code, pauses, type_text
  mouse, gamepad = mouse or {}, gamepad or {}
  for n, m in pairs { mouse = mouse, gamepad = gamepad } do package.loaded[n] = package.loaded[n] or m package.preload[n] = package.preload[n] or function() return m end end      -- require('mouse'), as in the original
  later('devices', key, { 'connect_keyboard', 'connect_global_keyboard' }) later('devices', mouse, { 'connect' }) later('devices', gamepad, { 'connect' })
  function key.get_global_keyboard() return S.global end
  function key.disconnect_global_keyboard() if not S.global then return true end return S.global:disconnect() end
end

-- ---------- recording and watching the user's input ----------
do
  local source = P.event_source
  local HID, listeners = 'xxtouch.hid_event', {}
  function P.event_source(name) if name == HID then return N.feed(true) end return source(name) end
  -- Reporting every touch costs time: it ends with the last callback.
  function P.watching(name, id, on)
    if name ~= HID then return end if on then listeners[id] = true return end
    if listeners[id] then listeners[id] = nil if not next(listeners) then N.feed(false) end end
  end
  function hid_start_record(form) if N.recording() then return false end local ok, e = N.record(form ~= nil) if not ok then return false, e end return true end      -- with any argument: one "RA(milliseconds,function,…)" line per event instead of Lua statements
  function hid_recording() return N.recording() end
  function hid_stop_record() return N.recorded() end
end

-- ---------- web view ----------
-- Every id names a view that exists as soon as it is asked for; what it shows and where stays until webview.destroy.
do
  local show, eval, frame, hide, destroy, layout = webview.show, webview.eval, webview.frame, webview.hide, webview.destroy, webview._layout webview._layout = nil
  local views = {}
  local function id_of(n, i, v, fn, name) if v == nil then return 1 end local id = math.tointeger(tonumber(v)) if not id then bad(2, i .. '(' .. name .. ')', fn, 'opt.integer', got(n, i, v)) end return id end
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
      if type(o) == 'string' and n > 1 then                                                            -- older form of XtouchPR: (html or address, is html, x, y, width, height) in points
        local id, e = show(...) if not id then return nil, e end local _, _, x, y, w, h = ... if not w or not h or w == 0 or h == 0 then w, h = screen.size() local k = screen.scale_factor() or 1 w, h = w / k, h / k end frame(id, x or 0, y or 0, w, h) local k = id while views[k] do k = k + 1 end views[k] = { id = id, ignores_hit = false, level = 1100 } return k
      end
      bad(1, '1(config)', 'webview.show', 'table', got(n, 1, o))
    end
    local id = math.tointeger(tonumber(o.id)) if o.id ~= nil and not id then bad(1, '1(config.id)', 'webview.show', 'opt.integer', type(o.id)) end
    local c = {} for k, v in pairs(o) do c[k] = v end c.id = id
    for _, k in ipairs(NUMBERS) do if c[k] ~= nil then local v = num(c[k]) if not v then bad(1, '1(config.' .. k .. ')', 'webview.show', 'opt.number', type(c[k])) end c[k] = v end end
    if c.width and c.width < 0 then c.x, c.width = (c.x or 0) + c.width, -c.width end if c.height and c.height < 0 then c.y, c.height = (c.y or 0) + c.height, -c.height end
    if c.alpha then c.alpha = max(0, min(1, c.alpha)) end for _, k in ipairs { 'corner_radius', 'animation_duration' } do if c[k] then c[k] = max(0, c[k]) end end
    if c.rotate then c.rotate = floor(c.rotate / 90 + 0.5) * 90 % 360 end
    local ok, e = place(c, layout(c)) if not ok then return nil, e end                  -- nothing when it is shown, as in the original
  end
  -- x, y, width, height in points and the level, as UIKit has them.
  function webview.frame(...)
    local n, id = select('#', ...), ... id = id_of(n, 1, id, 'webview.frame', 'wv_id')
    if n >= 5 and views[id] then return frame(views[id].id, select(2, ...)) end               -- moves the view: extension of XtouchPR
    local v = views[id] local none = { x = 0, y = 0, width = 0, height = 0, level = 0 } if not v then return none end
    local s, e = frame(v.id) if not s then return nil, e end s = json.decode(s, false)
    return { x = s.x, y = s.y, width = s.width, height = s.height, level = math.tointeger(v.level) or v.level }
  end
  function webview.rect(...)
    local v = ... if v ~= nil then local i = getinfo(1, 'n') local fn = i.namewhat ~= '' and i.name or 'webview.rect' if not tonumber(v) then error(("bad argument #1 to '%s' (number expected, got %s)"):format(fn, type(v)), 2) elseif tonumber(v) % 1 ~= 0 then error(("bad argument #1 to '%s' (number has no integer representation)"):format(fn), 2) end end
    return { x = 0.0, y = 0.0, width = 0.0, height = 0.0, level = 0.0 } end      -- the original answers zeros with and without a visible view
  function webview.hide(...) local n, id = select('#', ...), ... local v = views[id_of(n, 1, id, 'webview.hide', 'wv_id')] if v then local ok, e = hide(v.id) if not ok then return nil, e end end end
  function webview.destroy(...) local n, id = select('#', ...), ... id = id_of(n, 1, id, 'webview.destroy', 'wv_id') local v = views[id] if v then views[id] = nil local ok, e = destroy(v.id) if not ok then return nil, e end end end
  -- For checks on the phone, not in the original: the process that draws the windows of scripts { pid, reason, off, failures, helper = { pages, touches, keyboard, … } }.
  function webview.service_state() return ask('input_ui', {}, true) end
  -- The value as text: objects as JSON, true as "1", nothing as "", an exception as its description.
  function webview.eval(...)
    local n, js, id = select('#', ...), ... if type(js) == 'number' and type(id) == 'string' and not tonumber(id) then js, id = id, js end      -- (id, js): older form of XtouchPR
    if type(js) == 'number' then js = tostring(js) end if type(js) ~= 'string' then bad(1, '1(js)', 'webview.eval', 'string', got(n, 1, js)) end id = id_of(n, 2, id, 'webview.eval', 'wv_id')
    if not views[id] then local ok, e = place({ id = id, empty = true }, layout { width = 0, height = 0 }) if not ok then return nil, e end end
    local result, e = eval(views[id].id, js) if type(result) ~= 'userdata' then return result, e end
    local job <close> = result while not job:done() do sleep(4) end
    return eval(job)
  end
end

-- ---------- dialog, async_alert: input_dialog.lua ----------
-- dialog.theme, title, close_title, submit_title and engine are the defaults of new dialogs.
do
  S.dialog_defaults = { _NAME = 'xui_dialog', _VERSION = '0.3.3', engine = 'xui', title = 'Dialog', close_title = 'X', submit_title = 'Submit', theme = {
    style = 'Grouped', prefersLargeTitle = true, tintColor = '#2C3E50', foregroundColor = '#2C3E50', backgroundColor = '#F2F2F7', backgroundImage = '', cellBackgroundColor = '#FFFFFF', separatorColor = '#E5E5EA', selectedColor = '#2C3E5017',
    navigationBarColor = '#2C3E50', navigationTitleColor = '#FFFFFF', headerTextColor = '#333333', subheaderTextColor = '#4C4C4C', footerTextColor = '#333333', groupHeaderTextColor = '#333333', groupFooterTextColor = '#333333',
    labelColor = '#4C4C4C', valueColor = '#808080', textColor = '#4C4C4C', placeholderColor = '#AAAAAA', caretColor = '#2C3E50', disclosureIndicatorColor = '#BDBDBD', onTintColor = '#2C3E50', offTintColor = '#CCCCCC', thumbColor = '#FFFFFF' } }
  -- The titles follow the language the application shows itself in; observed in the original (2026-12-25) for Vietnamese only, other languages keep the English words.
  do local ok, lang = pcall(function() return sys.interface_language() end) if ok and type(lang) == 'string' and lang:sub(1, 2) == 'vi' then S.dialog_defaults.title, S.dialog_defaults.submit_title = 'Cấu hình tập lệnh', 'Gửi' end end
  for k, v in pairs(S.dialog_defaults) do dialog[k] = v end
  package.loaded.xui_dialog = dialog
  local function raise(i, want, v) local at = getinfo(2, 'n') error(fmt("bad argument #%d to %s (%s expected, got %s)", i, at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'?'", want, type(v)), 3) end
  setmetatable(dialog, { __call = function(_, message, timeout)
    if message ~= nil then                                                                   -- dialog('text', seconds): a message
      if type(message) ~= 'string' and type(message) ~= 'number' then raise(1, 'string', message) end if timeout ~= nil and not tonumber(timeout) then raise(2, 'opt.number', timeout) end return sys.alert(message, timeout)
    end
    if not S.new_dialog then more('dialog') end return S.new_dialog()
  end })
  -- Nothing comes back; what the original does with a recording of the screen is not known, and here nothing depends on it.
  function register_record_notification() end
  function unregister_record_notification() end
  dialog.register_record_notification, dialog.unregister_record_notification = register_record_notification, unregister_record_notification
  -- A builder dialog -> submitted; false for any other table.
  function xui_dialog_show(...) local n, t = select('#', ...), ... if type(t) ~= 'table' then cbad(1, 'xui_dialog_show', 'table', plain(n, 1, t)) end return S.show_dialog ~= nil and S.show_dialog(t) end
  function xui_dialog_dismiss() ask('form_close', { id = '*' }) end
  async_alert = { new = function(...) if not S.new_alert then more('dialog') end return S.new_alert(...) end } package.loaded.async_alert = async_alert
end

-- ---------- xui / xpp ----------
do
  local X = {} for _, k in ipairs { 'show', 'setup', 'reload', 'dismiss', 'get', 'set', 'read', 'write', 'clear' } do X[k] = xui[k] end
  local function part(n, fn, d) return text(n, 1, 'defaults', fn, d) end
  function xui.get(...) local n, d, k = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.get', d) k = text(n, 2, 'key', 'xui.get', k) return X.get(d, k) end
  function xui.set(...)
    local n, d, k, v = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.set', d) k = text(n, 2, 'key', 'xui.set', k)
    local t = type(v) if t ~= 'string' and t ~= 'number' and t ~= 'table' and t ~= 'boolean' then bad(1, '3(value)', 'xui.set', 'string.number.table.boolean', got(n, 3, v)) end if t == 'number' and not finite(v) then bad(1, '3(value)', 'xui.set', 'string.number.table.boolean', tostring(v)) end return X.set(d, k, v)
  end
  function xui.read(...) local n, d = select('#', ...), ... return X.read(text(n, 1, 'defaults', 'xui.read', d)) end
  function xui.write(...) local n, d, t = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.write', d) if type(t) ~= 'table' then bad(1, '2(key-values)', 'xui.write', 'table', got(n, 2, t)) end return X.write(d, t) end
  function xui.clear(...) local n, d = select('#', ...), ... d = text(n, 1, 'defaults', 'xui.clear', d) return X.clear(d) or d ~= '' and #d <= 200 and not d:find('^%.') and not d:find('[/%c]') and not file.exists(tostring(XXT_HOME_PATH) .. '/uicfg/' .. d .. '.plist') end      -- a part that was never saved counts as cleared
  function xui.setup(...) local n, p = select('#', ...), ... return X.setup(text(n, 1, 'xui_path', 'xui.setup', p)) end
  function xui.show(...) local _, p = select('#', ...), ... if p ~= nil and type(p) ~= 'string' then bad(1, '1(xui_name)', 'xui.show', 'opt.string', math.type(p) or type(p)) end local lock = select(2, ...) if lock ~= nil and type(lock) ~= 'boolean' then bad(1, '2(interactive)', 'xui.show', 'opt.boolean', math.type(lock) or type(lock)) end if p == nil or p == '' then return X.dismiss() end return X.show(p) end      -- no name: only the application opens
  function xui.reload(...) local _, t = select('#', ...), ... if t ~= nil and type(t) ~= 'table' then bad(1, '1(key-values)', 'xui.reload', 'opt.table', math.type(t) or type(t)) end return X.reload() end
  xpp.xui = xui xpp.show_ui, xpp.ui_show, xpp.setup_ui, xpp.ui_setup, xpp.reload_ui, xpp.ui_reload, xpp.dismiss_ui, xpp.ui_dismiss = xui.show, xui.show, xui.setup, xui.setup, xui.reload, xui.reload, xui.dismiss, xui.dismiss
  local resource = xpp.resource_path
  function xpp.resource_path(...) local n, p = select('#', ...), ... return resource(text(n, 1, 'res_path', 'xpp.resource_path', p)) end
  package.loaded.xpp = xpp
end

-- ---------- short messages ----------
do
  function toast(s) if type(s) ~= 'string' and type(s) ~= 'number' then error(fmt("bad argument #1(text) to upvalue '?' (string expected, got %s)", type(s)), 0) end sys.toast(tostring(s)) end      -- the words of the original
  function local_toast(...) local n, s = select('#', ...), ... if type(s) ~= 'string' and type(s) ~= 'number' then cbad(1, 'local_toast', 'string', plain(n, 1, s)) end local at = select(2, ...) if at ~= nil and not tonumber(at) then cbad(2, 'local_toast', 'number', type(at)) end sys.toast(tostring(s)) end
  function toast_service_start(...) local n, s = select('#', ...), ... if type(s) ~= 'string' and type(s) ~= 'number' then cbad(1, 'toast_service_start', 'string', plain(n, 1, s)) end end      -- messages need no service here
  local function portrait(x, y)                                                              -- inverse of screen.rotate_xy, a turn and a shift
    local o = screen.current_init_orien() local ax, ay = screen.rotate_xy(0, 0, o) local bx, by = screen.rotate_xy(1, 0, o) local cx, cy = screen.rotate_xy(0, 1, o) x, y = x - ax, y - ay
    return (bx - ax) * x + (by - ay) * y, (cx - ax) * x + (cy - ay) * y
  end
  function local_pose(...)                                                                   -- ([finger,] x, y): a dot for a moment
    local n, a, b, c = select('#', ...), ... local x, y = num(a), num(b) if n >= 3 then x, y = num(b), num(c) end
    if not num(a) then cbad(1, 'local_pose', 'number', plain(n, 1, a)) end if x and y then N.flash(portrait(x, y)) end
  end
end

-- ---------- text elements of the application in front: input_elements.lua ----------
S.builtin, S.elements = { _VERSION = '0.6.6' }, { _VERSION = '0.6.6' }
for _, t in ipairs { S.builtin, S.elements } do later('elements', t, { 'clear_text', 'click', 'decrease', 'expand', 'find', 'find_all', 'get_auto_restart_call_count', 'get_ui_snapshot_once', 'hit_test', 'increase', 'input_text', 'list_text_elements', 'observe', 'release', 'release_handle',
  'scroll', 'set_auto_restart_call_count_threshold', 'set_checked', 'set_text', 'set_value', 'snapshot', 'springboard_state', 'stop_service', 'text_element_at_position', 'toggle' }) end
later('elements', S.builtin, { '__list_text_elements_for_service', '__retain' })
-- ui_elerthelper (input_elert.lua): rules for alerts of the system; 'ui_elerthelper.service' is what its background engine runs.
package.preload.ui_elerthelper = function() more('elert') return S.elert end package.preload['ui_elerthelper.service'] = function() more('elert') return S.elert_service end
ui_element_builtin, ui_element = S.builtin, S.elements package.loaded.ui_element_builtin, package.loaded.ui_element = ui_element_builtin, ui_element
for n, m in pairs { key = key, ui_element = ui_element, xui_dialog = package.loaded.xui_dialog } do package.preload[n] = package.preload[n] or function() return m end end      -- package.preload names them too in the original (1.3.8-20261225)

-- ---------- secureview: views of the script that screenshots and recordings leave out ----------
-- Observed: create() takes no arguments and gives an object of the module objc with an empty frame that grows with the view around it; the others answer nothing (add_subview: false) when they get no view.
-- Not compared, taken from the names, because the original's process ends on it: what they do with a real view. Here: hidden from the start, set_secure(view, on), set_ignores_hit(view, on) = touches go through,
-- add_subview(view, view inside it) -> boolean.
package.preload.secureview = N.secure and function()
  local ffi, to_pointer, secure = require 'ffi', int_to_pointer, N.secure require 'objc'
  local id = ffi.typeof 'id'
  local function view(v) if type(v) == 'userdata' and ffi.istype(id, v) then local n = ffi.tonumber(ffi.cast('intptr_t', v)) return n ~= 0 and to_pointer(n) or nil end end
  return {
    create = function() local p = secure(0) return p and ffi.gc(ffi.cast(id, p), function(o) secure(4, view(o)) end) or nil end,
    set_secure = function(v, on) secure(1, view(v), nil, on ~= false) end, set_ignores_hit = function(v, on) secure(2, view(v), nil, on ~= false) end,
    add_subview = function(v, inner) return secure(3, view(v), view(inner)) ~= nil end,
  }
end
