-- Text elements of the application in front: ui_element_builtin (original) and the documented module ui_element.
local P, N, S = ...
local error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type = error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type
local fmt, floor, ceil, max, min = string.format, math.floor, math.ceil, math.max, math.min
local bad, cbad, got, plain, finite, num, text, ask, sleep = S.bad, S.cbad, S.got, S.plain, S.finite, S.num, S.text, S.ask, S.sleep

local NUMBERS = { button = 'Button', link = 'Link', image = 'Image', static_text = 'StaticText', header = 'Header', search_field = 'SearchField', keyboard_key = 'KeyboardKey', scrollable = 'Scrollable', slider = 'Adjustable', picker = 'Adjustable', switch = 'Toggle' }
local function has(e, trait) for _, t in ipairs(e.traitsDescription or {}) do if t == trait then return true end end return false end
-- o: the options of the documentation; o.x, o.y: only the element there, without a pid of whatever application is in front at that place. children: read the children when there is no list (fallback_children).
local function fetch(o, children)
  local pid = o.pid if pid == nil and not o.x then local e pid, e = app.front_pid() if not pid then return nil, e end end
  if pid == 0 then pid = select(2, pcall(app.pid_for_bid, 'com.apple.springboard')) end if pid ~= nil or not o.x then pid = num(pid) if not pid or pid <= 0 then return nil, 'ui_element: không rõ ứng dụng đang ở trước' end end
  if o.fallback_children ~= nil then children = o.fallback_children end
  local t, e = ask('input_elements', { pid = pid and floor(pid) or 0, x = o.x, y = o.y, depth = max(0, min(20, floor(num(o.max_level) or 0))), max = max(1, min(5000, floor(num(o.max_elements) or 1000))),
    children = children and true or false, sample = o.hit_test and 2 or o.fallback_hit_test and 1 or 0, spacing = num(o.hit_test_spacing) or 40, hits = o.include_hit_state and true or false, no_visible = o.exclude_visibility and true or false, no_map = o.exclude_map and true or false }, true)
  if not t then return nil, e end local list = json.decode(t.json or '', false) if type(list) ~= 'table' then return nil, 'ui_element: kết quả không hợp lệ' end
  for _, v in ipairs(list) do for _, k in ipairs { 'x', 'y', 'width', 'height' } do local n = v[k] if type(n) == 'number' then v[k] = n + 0.0 end end local c = v.centerPoint if type(c) == 'table' and c.x and c.y then c.x, c.y = c.x + 0.0, c.y + 0.0 end end      -- fractions in the original, also when they are whole
  return list
end
local builtin = S.builtin
local function options(v, i, fn) if v == nil then return {} end if type(v) == 'table' then local o = {} for k, x in pairs(v) do o[k] = x end return o end if num(v) then return { pid = v } end error(fmt("bad argument #%d to 'ui_element_builtin.%s' (expected integer or table)", i, fn), 3) end
-- A third result says why (the original gives two).
function builtin.list_text_elements(v) local o = options(v, 1, 'list_text_elements') o.x, o.y = nil, nil if (num(o.pid) or -1) < 0 then o.pid = nil end local list, e = fetch(o) if not list or #list == 0 then return nil, 'cannot get app ui elements', e end return list end
local function element_at(...)
  local n, x, y, v = select('#', ...), ... local a, b = num(x), num(y)
  if not a then cbad(1, 'ui_element_builtin.text_element_at_position', 'number', plain(n, 1, x)) end if not b then cbad(2, 'ui_element_builtin.text_element_at_position', 'number', plain(n, 2, y)) end
  local o = options(v, 3, 'text_element_at_position') o.x, o.y = a, b if a < 0 or b < 0 then return nil, 'cannot get ui element at position' end
  local list, e = fetch(o) if not (list and list[1]) and o.pid == nil then o.pid = app.front_pid() if o.pid then list, e = fetch(o) end end      -- nobody in front there: the application in front
  if not list or not list[1] then return nil, 'cannot get ui element at position', e end return list[1]
end
function builtin.text_element_at_position(...)                                               -- whole places only; two results when there is none
  local n, x, y = select('#', ...), ... for i, q in ipairs { x or false, y or false } do if not num(q) then cbad(i, 'ui_element_builtin.text_element_at_position', 'number', plain(n, i, q or nil)) end end x, y = num(x), num(y) if x ~= floor(x) or y ~= floor(y) then error(fmt("bad argument #%d to 'text_element_at_position' (number has no integer representation)", x ~= floor(x) and 1 or 2), 2) end
  local item, e = element_at(...) if item then return item end return nil, e
end
-- The original counts how often it had to restart its helper process; there is none here.
function builtin.get_auto_restart_call_count() return 0 end
function builtin.set_auto_restart_call_count_threshold(...) local n, v = select('#', ...), ... if not num(v) then cbad(1, 'ui_element_builtin.set_auto_restart_call_count_threshold', 'number', plain(n, 1, v)) end if num(v) % 1 ~= 0 then error("bad argument #1 to 'ui_element_builtin.set_auto_restart_call_count_threshold' (number has no integer representation)", 2) end end
function builtin.stop_service() ask('input_elements_end', {}, true) return true end

-- Documented module `ui_element`: elements by description, actions carried out with touches and keys.
local U, Shot = S.elements, {} Shot.__index = Shot
local function checked(e) if e.checked ~= nil then return e.checked end return nil end
local function dress(e)
  e.isSelected, e.isToggle, e.isAdjustable = has(e, 'Selected'), has(e, 'Toggle'), has(e, 'Adjustable') if has(e, 'TextEntry') or has(e, 'SearchField') then e.hasTextEntry = true end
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
local function reachable(e) if e.hitVerified then return e.canHit end return e.isVisible ~= false and inside_screen(e) end
local function matches(e, s)
  local title = s.title or s.text if title ~= nil and e.text ~= title then return false end
  if s.text_contains ~= nil and not (e.text and e.text:find(s.text_contains, 1, true)) then return false end
  if s.value ~= nil and tostring(e.value) ~= (type(s.value) == 'boolean' and (s.value and '1' or '0') or tostring(s.value)) then return false end if s.value_contains ~= nil and not (e.value and tostring(e.value):find(s.value_contains, 1, true)) then return false end
  if s.identifier ~= nil and e.identifier ~= s.identifier then return false end if s.bundle_id ~= nil and e.bundleId ~= s.bundle_id then return false end
  if s.role ~= nil and not role_of(e, s.role) then return false end
  if s.traits ~= nil then for _, t in ipairs(type(s.traits) == 'table' and s.traits or { s.traits }) do if not has(e, t) then return false end end end
  if s.visible ~= nil and (e.isVisible ~= false) ~= s.visible then return false end if s.hittable ~= nil and reachable(e) ~= s.hittable then return false end
  if s.checked ~= nil and checked(e) ~= s.checked then return false end if s.selected ~= nil and e.isSelected ~= s.selected then return false end
  return true
end
local function search(list, s, out) for _, e in ipairs(list) do if matches(e, s) then out[#out + 1] = e end if e.children then search(e.children, s, out) end end return out end
local function selector(v, fn) if type(v) ~= 'table' then error(fmt("bad argument #1 to 'ui_element.%s' (table expected, got %s)", fn, math.type(v) or type(v)), 3) end return v end
local function finish(list, o)
  if o.exclude_hit_state and o.include_hit_state then return nil, 'exclude_hit_state and include_hit_state cannot be used together' end
  for _, e in ipairs(list) do dress(e) end return list
end
local function opts(o) if o == nil then return {} end if type(o) == 'table' then return o end return { pid = num(o) } end
function U.list_text_elements(o) local list, e, why = builtin.list_text_elements(o) if not list then return nil, e, why end return finish(list, opts(o)) end
function U.text_element_at_position(x, y, o) local item, e, reason = element_at(x, y, o) if not item then return nil, e, reason end local l, why = finish({ item }, opts(o)) return l and l[1], why end
function U.snapshot(o)
  local c = {} for k, v in pairs(opts(o)) do c[k] = v end if c.max_level == nil then c.max_level = 1 end c.x, c.y = nil, nil                                         -- x, y of the options: where an action touches
  local list, e = fetch(c, true) if not list then return nil, e or 'cannot get app ui elements' end list, e = finish(list, c) if not list then return nil, e end
  return setmetatable({ elements = list, count = #list }, Shot)
end
function Shot:find_all(s) return search(self.elements, selector(s, 'find_all'), {}) end
function Shot:find(s) local list = search(self.elements, selector(s, 'find'), {}) local e = list[math.tointeger(s.index) or 1] if not e then return nil, 'target not found' end return e end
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
local function xy(x, y) return screen.rotate_xy(x, y, screen.current_init_orien()) end                                  -- elements are in portrait pixels, touches in the script's orientation
-- An alert of the system above the application would take the touch.
local function covered(e) if not e.traits or not e.bundleId then return false end local top = element_at(e.centerPoint.x, e.centerPoint.y) return top ~= nil and top.bundleId == 'com.apple.springboard' and e.bundleId ~= top.bundleId end
local function tap(e) if covered(e) then return nil, 'target not hittable' end local x, y = xy(e.centerPoint.x, e.centerPoint.y) local _, why = touch.tap(x, y) if why then return nil, why end return true, { method = 'touch', x = e.centerPoint.x, y = e.centerPoint.y } end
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
local function editing(o) for _ = 1, 10 do sleep(100) local list = fetch { pid = opts(o).pid } if list and search(list, { traits = 'IsEditing' }, {})[1] then return true end end return false end      -- the keyboard is there; some applications never say so
local function write(e, s, replace, o)
  local ok, info = tap(e) if not ok then return nil, info end editing(o) if replace then local why = chord('A') if why then return nil, why end sleep(100) key.press('BACKSPACE') sleep(100) end
  if s ~= '' then local why ok, why = key.input_text(s) if not ok then ok, why = sys.input_text(s) if why then return nil, why end end end
  info.text = s return true, info
end
local function words(v, fn) if type(v) ~= 'string' and type(v) ~= 'number' then error(fmt("bad argument #2 to 'ui_element.%s' (string expected, got %s)", fn, type(v)), 3) end return tostring(v) end
function A.input_text(ui, v, s, o) s = words(s, 'input_text') local e, why = target(ui, v, o, 'input_text') if not e then return nil, why end return write(e, s, false, o) end
function A.set_text(ui, v, s, o) s = words(s, 'set_text') local e, why = target(ui, v, o, 'set_text') if not e then return nil, why end return write(e, s, true, o) end
function A.clear_text(ui, v, o) local e, why = target(ui, v, o, 'clear_text') if not e then return nil, why end return write(e, '', true, o) end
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
  if role_of(e, 'text_field') then return write(e, tostring(value), true, o) end return nil, 'value not supported'
end
local function step(fn, sign) return function(ui, v, o) local e, why = target(ui, v, o, fn) if not e then return nil, why end local n = max(1, num(opts(o).steps) or 1)
  if e.absoluteValue then return slide(e, e.absoluteValue + sign * 0.1 * n) end if not e.isAdjustable or not e.height then return nil, 'target not adjustable' end
  local c, row, ok, info = e.centerPoint, 34 * (screen.scale_factor() or 2) for _ = 1, floor(n) do ok, info = drag(c.x, c.y, c.x, c.y - sign * row, 250) if not ok then return nil, info end sleep(350) end return true, info end end      -- wheel: one row per step
A.increase, A.decrease = step('increase', 1), step('decrease', -1)
for name, act in pairs(A) do U[name] = function(...) return act(nil, ...) end Shot[name] = act end
