-- The acting functions of ui_element on elements that are there: what is pressed (recorded by the PC bridge), what comes back, what is refused. The page of the stub (tests/handbook.c, input_elements):
-- Title; Search, a text field; Wi-Fi, a switch that is on; Volume, a slider at 50 %; two times Next; Below, under the screen. Places are pixels of a 750 x 1334 screen.
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
for _, f in ipairs { 'ax_tree.json', 'ax_at.json' } do os.remove(f) end                          -- another test may have left its own page
local function sent(f, ...) hid_start_record() local r = table.pack(pcall(f, ...)) local s = hid_stop_record() if not r[1] then error(r[2], 0) end return s, table.unpack(r, 2, r.n) end
local function first(s) local x, y = s:match 'touch%.on%(%d+,(%d+),(%d+)' return tonumber(x), tonumber(y) end
local function last(s) local x, y for a, b in s:gmatch 'touch%.off%(%d+,(%d+),(%d+)' do x, y = a, b end return tonumber(x), tonumber(y) end
local DELETE, SELECT = 'key.down(7,42)', 'key%.down%(7,227%)\nsys%.msleep%(%d+%)\nkey%.down%(7,4%)'
local function near(a, b, n, by) if math.abs(a - b) > (by or 3) then error(('%s: %s, expected about %s'):format(n, a, b), 2) end end
local typed local real = key.input_text key.input_text = function(s, ...) typed = s return real(s, ...) end      -- the text goes to the system as a text, not key by key
local shot = ui_element.snapshot()
for who, U in pairs { builtin = ui_element_builtin, module = require 'ui_element', shot = setmetatable({}, { __index = function(_, k) return function(...) return shot[k](shot, ...) end end }) } do
  local FIELD, SWITCH, SLIDER, NONE = { text = 'Search' }, { text = 'Wi-Fi' }, { text = 'Volume' }, { text = 'no such text' }
  -- a tap in the field, then the text; set_text and clear_text select what is there and delete it first
  local s, ok, info = sent(U.input_text, FIELD, 'ab') eq(ok, true, who .. ' input_text') eq(info.text, 'ab', 'its text') eq(info.method, 'touch', 'by touch') local x, y = first(s) near(x, 160, 'tap x') near(y, 170, 'tap y') eq(typed, 'ab', 'typed') assert(not s:find(DELETE, 1, true), s)
  s, ok, info = sent(U.set_text, FIELD, 7) eq(ok, true, who .. ' set_text') eq(info.text, '7', 'a number is a text') eq(typed, '7', 'typed') assert(s:find(SELECT) and s:find(DELETE, 1, true), s)
  s, ok, info = sent(U.clear_text, FIELD) eq(ok, true, who .. ' clear_text') eq(info.text, '', 'nothing is typed') typed = nil assert(s:find(DELETE, 1, true), s)
  s, ok, info = sent(U.input_text, FIELD, '') eq(ok, true, who .. ' input_text of nothing') eq(typed, nil, 'nothing typed') assert(not s:find(DELETE, 1, true), s)
  for _, n in ipairs { 'input_text', 'set_text' } do eq(pcall(U[n], FIELD), false, n .. ' without a text') eq(pcall(U[n], FIELD, {}), false, n .. ' of a table') eq(pcall(U[n], FIELD, true), false, n .. ' of a boolean') end
  -- the switch is on
  s, ok, info = sent(U.toggle, SWITCH) eq(ok, true, who .. ' toggle') eq(info.checked, false, 'off now') x, y = first(s) near(x, 375, 'switch x') near(y, 280, 'switch y') s, ok, info = sent(U.toggle, FIELD) eq(ok, nil, 'toggle of a field') eq(info, 'state unavailable', 'its reason') eq(s, '', 'no touch')
  s, ok, info = sent(U.set_checked, SWITCH, true) eq(ok, true, who .. ' set_checked') eq(info.changed, false, 'it was on') eq(s, '', 'no touch') s, ok, info = sent(U.set_checked, SWITCH, false) eq(ok, nil, 'the page of the stub never changes') eq(info, 'value unchanged', 'and that is said') assert(s ~= '', 'but it was touched')
  -- the slider: from its knob (the middle) to the wanted place
  for n, sign in pairs { increase = 1, decrease = -1 } do s, ok, info = sent(U[n], SLIDER) eq(ok, true, who .. ' ' .. n) x, y = first(s) near(x, 375, n .. ' from') near(y, 380, n .. ' y') local to = last(s) near(to - x, sign * 66, n .. ' by a tenth', 8) local s2 = sent(U[n], SLIDER, { steps = 3 }) near(last(s2) - first(s2), sign * 200, n .. ' three steps', 12) s, ok, info = sent(U[n], FIELD) eq(ok, nil, n .. ' of a field') eq(info, 'target not adjustable', 'its reason') end
  s, ok, info = sent(U.set_value, SLIDER, 0.5) eq(ok, true, who .. ' set_value') s, ok, info = sent(U.set_value, SLIDER, '100%') eq(ok, true, 'set_value in per cent') near(last(s), 708, 'to the end') s, ok, info = sent(U.set_value, SLIDER, 'much') eq(info, 'value not supported', 'a word') s, ok, info = sent(U.set_value, FIELD, 'q') eq(ok, true, 'set_value of a field') eq(info.text, 'q', 'types it') eq(pcall(U.set_value, SLIDER), false, 'set_value without a value')
  -- scrolling: the finger goes against the direction; an element above, or the screen
  s, ok = sent(U.scroll, 'down') eq(ok, true, who .. ' scroll') local _, y1 = first(s) local _, y2 = last(s) assert(y2 < y1, s) s, ok = sent(U.scroll, 'up', { steps = 2 }) _, y1 = first(s) _, y2 = last(s) assert(y2 > y1, s) eq(select(2, s:gsub('touch%.on', '')), 2, 'two steps') s, ok = sent(U.scroll, { text = 'Title' }, 'left') eq(ok, true, 'scroll at an element') eq(pcall(U.scroll, 'sideways'), false, 'scroll, no direction') eq(pcall(U.scroll), false, 'scroll without arguments') eq(pcall(U.scroll, SLIDER, 1), false, 'scroll, a number for the direction')
  -- nothing there: said, and nothing is touched
  for n, a in pairs { input_text = { 'x' }, set_text = { 'x' }, clear_text = {}, toggle = {}, increase = {}, decrease = {}, set_value = { 1 }, set_checked = { true }, scroll = { 'down' } } do s, ok, info = sent(U[n], NONE, table.unpack(a)) eq(ok, nil, n .. ' of nothing') eq(info, 'target not found', n) eq(s, '', n) eq(pcall(U[n], nil), false, n .. ' nil') end
  s, ok, info = sent(U.clear_text, { text = 'Below' }) eq(info, 'target not hittable', 'below the screen')
end
key.input_text = real
-- the same by their full names
do
  local F, L, W, E = { text = 'Search' }, { text = 'Volume' }, { text = 'Wi-Fi' }, require 'ui_element' os.remove 'ax_tree.json' os.remove 'ax_at.json'
  eq((ui_element_builtin.input_text(F, 'a')), true, 'input_text') eq((ui_element_builtin.set_text(F, 'a')), true, 'set_text') eq((ui_element_builtin.clear_text(F)), true, 'clear_text') eq((ui_element_builtin.set_value(L, 0.2)), true, 'set_value') eq((ui_element_builtin.increase(L)), true, 'increase') eq((ui_element_builtin.decrease(L)), true, 'decrease') eq((ui_element_builtin.toggle(W)), true, 'toggle') eq((ui_element_builtin.scroll 'down'), true, 'scroll')
  eq((E.input_text(F, 'a')), true, 'input_text') eq((E.set_text(F, 'a')), true, 'set_text') eq((E.clear_text(F)), true, 'clear_text') eq((E.increase(L)), true, 'increase') eq((E.decrease(L)), true, 'decrease') eq((E.toggle(W)), true, 'toggle')
end
sys.log('CALLS OK')
