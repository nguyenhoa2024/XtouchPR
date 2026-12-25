-- Rows of docs/HANDBOOK-PARITY.md for touch, key, mouse, gamepad and ui_element, by the public handbook where tests/compat/input.lua (answers of the original) says nothing.
local function eq(a, b, n) if a ~= b then error((n and n .. ': ' or '') .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function fails(want, f, ...) local ok, e = pcall(f, ...) eq(ok, false, want) eq(e, want) end
local function sent(f, ...) assert(hid_start_record()) f(...) return (hid_stop_record():gsub('sys%.msleep%([%d%.]+%)\n', '')) end

-- Touch object: every method gives the object back; a value that is left out is an error, as in the original.
do
  local te = touch.on(100, 700) eq(te:step_len(50), te) eq(te:step_delay(5), te) eq(te:msleep(1), te) eq(te:delay(1), te) eq(te:step_len(2), te) eq(te:step_delay(0), te)
  fails("bad argument #1(step_len) to ':set_step_len' (number expected, got no value)", te.step_len, te) fails("bad argument #1(step_delay) to ':set_step_delay' (number expected, got no value)", te.step_delay, te) fails("bad argument #1 to ':msleep' (number expected, got no value)", te.msleep, te)
  local s = sent(function() te:move(104, 700) end) eq(select(2, s:gsub('move', '')), 4, 'one where the finger is, two steps of 2, the target') eq(te:press(), te) eq(te:off(), te)
  fails("bad argument #1(step_len) to ':set_step_len' (number expected, got string)", te.step_len, te, 'a') fails("bad argument #1 to ':msleep' (number expected, got string)", te.msleep, te, 'a')
  eq(select('#', touch.tap(300, 700)), 1) eq(sent(function() touch.on(2, 10, 20) touch.move(2, 30, 40) touch.off(2) end), 'touch.on(2,10,20,0,0)\ntouch.move(2,30,40,0,0)\ntouch.off(2,30,40,0,0)\n')
end

-- Every documented method of the three devices is there, on an object that was really made; errors of the arguments are raised and name the method.
do
  local kb = assert(key.connect_keyboard { Product = 'XXTouch Keyboard' }) for _, k in ipairs { 'disconnect', 'down', 'get_properties', 'is_connected', 'press', 'send_text', 'up' } do eq(type(kb[k]), 'function', 'keyboard:' .. k) end
  eq(kb:get_properties().ProductID, 1) eq(kb:get_properties().Transport, 'USB') eq(kb:press('a'), true) eq(kb:down('LEFTSHIFT'), true) eq(kb:press('b'), true) eq(kb:up('LEFTSHIFT'), true) eq(kb:send_text('Hello'), true) eq(kb:disconnect(), true) eq(kb:is_connected(), false)
  local m = assert(mouse.connect { SerialNumber = 'hb-1' }) for _, k in ipairs { 'click', 'disconnect', 'down', 'get_properties', 'is_connected', 'move', 'scroll', 'up' } do eq(type(m[k]), 'function', 'mouse:' .. k) end
  local p = m:get_properties() eq(p.ProductID, 6) eq(p.VersionNumber, 1) eq(p.Product, 'XXTouch Mouse') eq(p.SerialNumber, 'hb-1') p.Product = 'x' eq(m:get_properties().Product, 'XXTouch Mouse', 'a copy')
  eq(m:down('Back'), true) eq(m:up('FORWARD'), true) eq(m:click('middle', 0), true) fails("bad argument #2(press_delay_ms) to 'mouse:click' (non-negative number expected, got -1)", m.click, m, 1, -1) assert(not pcall(m.click, m, 1, 1 / 0))      -- the wording of the original 1.3.8-20261225 (tests/compat/observed_behav1225.lua)
  local busy thread.dispatch(function() sys.msleep(15) busy = { m:move(1, 1) } end) eq(m:click(1, 60), true) eq(busy[1], false) eq(busy[2], 'hardware mouse is busy') eq(m:disconnect(), true) eq(m:disconnect(), true) eq(m:is_connected(), false) eq(m:move(1, 1), false)
  local g = assert(gamepad.connect()) for _, k in ipairs { 'disconnect', 'down', 'get_properties', 'is_connected', 'press', 'reset', 'set_dpad', 'set_stick', 'up' } do eq(type(g[k]), 'function', 'gamepad:' .. k) end
  eq(g:get_properties().ProductID, 7) for _, b in ipairs { 'a', 'B', 'left_bumper', 'r1', 'lt', 'R2', 'l3', 'right_stick', 'left_paddle', 'r4', 'm4', 'start', 'MENU', 17, 32 } do eq(g:down(b), true, tostring(b)) eq(g:up(b), true) end
  eq(g:set_stick('RIGHT', -1, 1), true) eq(g:set_dpad(-1, 0), true) eq(g:set_dpad(0, 0), true) eq(g:press('x', 0), true) eq(g:reset(), true) assert(not pcall(g.set_stick, g, 'left', 0 / 0, 0)) assert(not pcall(g.down, g, 'home')) assert(not pcall(g.set_dpad, g, 0.5, 0))
  local wait thread.dispatch(function() sys.msleep(15) wait = { g:down('a') } end) eq(g:press('b', 60), true) eq(wait[2], 'hardware gamepad is busy') eq(g:disconnect(), true) eq(g:disconnect(), true) eq(g:is_connected(), false) eq(g:reset(), false)
end

-- key.input_text: true, or false and the reason; "\b" and the second argument are keys.
do
  local a, b = key.input_text('') eq(a, true) eq(b, nil) a, b = key.input_text('\xff') eq(a, false) eq(type(b), 'string')
  eq(sent(function() eq(key.input_text('\b', true), true) end), 'key.down(7,42)\nkey.up(7,42)\nkey.down(7,40)\nkey.up(7,40)\n') eq(select('#', key.send_text('')), 0)
end

-- ui_element: the options and selector fields of the reference pages.
do
  local ui = assert(ui_element.snapshot()) eq(type(ui.elements), 'table') eq(ui.count, #ui.elements) for _, k in ipairs { 'find', 'find_all', 'click', 'scroll', 'input_text', 'set_text', 'clear_text', 'toggle', 'set_checked', 'set_value', 'increase', 'decrease' } do eq(type(ui[k]), 'function', 'snapshot:' .. k) end
  local e = assert(ui_element.find({ title = 'Search', role = 'text_field' }, { max_level = 2, max_elements = 200 })) eq(type(e.centerPoint.x), 'number') eq(type(e.traitsDescription), 'table')
  eq(#ui_element.find_all({ bundle_id = 'no.such.app' }), 0) local none, why = ui_element.find({ identifier = 'no-such-id' }) eq(none, nil) eq(why, 'target not found')
  local at = assert(ui_element.text_element_at_position(5, 5, {})) eq(at.text, 'Wi-Fi') local ok, info = ui_element.click({ title = 'none' }) eq(ok, nil) eq(info, 'target not found')
  eq(sent(function() local yes, t = ui_element.click(at) eq(yes, true) eq(type(t), 'table') end):match('^touch%.on') ~= nil, true) assert(not pcall(ui_element.set_checked, at, 1)) assert(not pcall(ui_element.input_text, at, {}))
end
