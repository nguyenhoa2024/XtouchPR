-- Behaviour of commands that were written from the public documentation, compared with the original 1.3.8-20261225 on 2026-12-25 (iPhone 6s, iOS 15.8.5, not jailbroken): every expectation
-- here is what the original answered. The virtual devices were connected there without arguments and disconnected at once; the method errors were read on the disconnected objects.
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function raw(f, ...) local ok, e = pcall(f, ...) if ok then error('no error', 3) end return tostring(e) end
local function err(want, f, ...) local e = raw(f, ...) if e ~= want then error(('want error %q, got %q'):format(want, e), 2) end end
-- placed: the original gives the place of its own code before the message ('xxt_…:910: bad argument ...'); the place differs, that there is one does not
local function placed(want, f, ...) local e = raw(f, ...) local at, msg = e:match('^(.-:%d+: )(.*)$') if not at or msg ~= want then error(('want a place and %q, got %q'):format(want, e), 2) end end
local function all(...) local t = table.pack(...) for i = 1, t.n do t[i] = type(t[i]) == 'table' and 'table' or tostring(t[i]) end return t.n .. ':' .. table.concat(t, '|') end
local function keys(t) local k = {} for n in pairs(t) do k[#k + 1] = tostring(n) end table.sort(k) return table.concat(k, ' ') end

-- ---------- key.input_text, connect ----------
for _, v in ipairs { 'none', true, {}, function() end } do local want = ("bad argument #1 to 'key_input_text' (string expected, got %s)"):format(v == 'none' and 'nil' or type(v)) if v == 'none' then placed(want, key.input_text) else placed(want, key.input_text, v) end end
for name, f in pairs { native_connect_keyboard = key.connect_keyboard, native_connect_mouse = mouse.connect, native_connect_gamepad = gamepad.connect } do
  for _, v in ipairs { true, 'x', 12 } do placed(("bad argument #1 to '%s' (table expected, got %s)"):format(name, type(v)), f, v) end end
placed("bad argument #1 to 'native_connect_keyboard' (table expected, got boolean)", key.connect_global_keyboard, true)
eq(all(key.get_global_keyboard()), '1:nil') eq(all(key.disconnect_global_keyboard()), '1:true')

-- ---------- the objects ----------
local function object(d, name, label, methods)
  eq(type(d), 'userdata') local mt = getmetatable(d) eq(keys(mt), '__gc __index __name __tostring') eq(mt.__name, name) eq(keys(mt.__index), methods)
  eq((tostring(d):gsub('0x%x+', '0xADDR')), label .. ': 0xADDR (connected)') eq(d:is_connected(), true) eq(all(d:disconnect()), '1:true') eq(all(d:disconnect()), '1:true') eq(d:is_connected(), false) eq(d:is_connected('x'), false)
  eq((tostring(d):gsub('0x%x+', '0xADDR')), label .. ': 0xADDR (disconnected)') err('invalid ' .. label, d.is_connected) err('invalid ' .. label, d.is_connected, {}) err('invalid ' .. label, d.disconnect, io.stdout) eq(type(d:get_properties('x')), 'table')
end
do                                                                                          -- mouse
  local m = mouse.connect() object(m, 'xxtouch.hardware_mouse', 'hardware mouse', 'click disconnect down get_properties is_connected move scroll up')
  local p = m:get_properties() eq(p.Manufacturer, 'XXTouch') eq(p.Product, 'XXTouch Mouse') eq(p.ProductID, 6) eq(p.Transport, 'USB') eq(p.VendorID, 22616) eq(p.VersionNumber, 1)
  for _, fn in ipairs { 'down', 'up', 'click' } do local who = ("'mouse:%s'"):format(fn)
    err(('bad argument #1(button) to %s (string.integer expected, got nil)'):format(who), m[fn], m) err(('bad argument #1(button) to %s (string.integer expected, got boolean)'):format(who), m[fn], m, true) err(('bad argument #1(button) to %s (string.integer expected, got table)'):format(who), m[fn], m, {})
    err(("bad argument #1(button) to %s (mouse button expected, got invalid button 'zz')"):format(who), m[fn], m, 'zz') err(('bad argument #1(button) to %s (integer in [1, 32] expected, got 99)'):format(who), m[fn], m, 99) err(('bad argument #1(button) to %s (integer in [1, 32] expected, got 0)'):format(who), m[fn], m, 0)
    err(('bad argument #1(button) to %s (integer in [1, 32] expected, got 1.5)'):format(who), m[fn], m, 1.5) for _, b in ipairs { 'left', 'LEFT', 1 } do eq(all(m[fn](m, b)), '2:false|hardware mouse is disconnected') end end
  err("bad argument #1(dx) to 'mouse:move' (integer expected, got no value)", m.move, m) err("bad argument #2(dy) to 'mouse:move' (integer expected, got no value)", m.move, m, 1) err("bad argument #1(dx) to 'mouse:move' (integer expected, got string)", m.move, m, 'x', 1) err("bad argument #2(dy) to 'mouse:move' (integer expected, got string)", m.move, m, 1, 'x')
  err("bad argument #1(dx) to 'mouse:move' (integer expected, got 1.5)", m.move, m, 1.5, 1) err("bad argument #1(dx) to 'mouse:move' (integer in [-2047, 2047] expected, got 99999)", m.move, m, 99999, 1) err("bad argument #1(dx) to 'mouse:move' (integer expected, got string)", m.move, m, '1', '1') eq(all(m:move(1, 1)), '2:false|hardware mouse is disconnected')
  err("bad argument #1(delta_x) to 'mouse:scroll' (integer expected, got no value)", m.scroll, m) err("bad argument #2(delta_y) to 'mouse:scroll' (integer expected, got no value)", m.scroll, m, 1) err("bad argument #1(delta_x) to 'mouse:scroll' (integer expected, got string)", m.scroll, m, 'x') err("bad argument #2(delta_y) to 'mouse:scroll' (integer expected, got string)", m.scroll, m, 1, 'x')
  err("bad argument #1(delta_x) to 'mouse:scroll' (integer in [-127, 127] expected, got 999)", m.scroll, m, 999, 1) eq(all(m:scroll(1, 1)), '2:false|hardware mouse is disconnected')
  -- the time a button stays down: the original names whoever called ("to global 'pcall'" through pcall) and gives the caller's place; the rest of the message is compared
  do -- the function the call stands in, and the place where it was called (2026-12-26)
    local function msg(f, ...) local ok, e = pcall(f, ...) assert(not ok) return (e:gsub('^%[?.-%]?:%d+: ', '@')) end local W, N1 = 'bad argument #2(press_delay_ms) to ', ' (number expected, got string)'
    eq(msg(function() m:click('left', 'x') end), W .. "'mouse:click'" .. N1) local function named() local r = m:click('left', -1) return r end eq(msg(named), W .. "'mouse:click' (non-negative number expected, got -1)") eq(msg(function() local r = named() return r end), '@' .. W .. "upvalue 'named' (non-negative number expected, got -1)")
    local T = { me = function() local r = m:click('left', 'x') return r end } eq(msg(function() local r = T.me() return r end), '@' .. W .. "field 'me'" .. N1) eq(msg(function() local r = T:me() return r end), '@' .. W .. "method 'me'" .. N1)
    assert(raw(m.click, m, 'left', 0 / 0):find(' (number expected, got number)', 1, true)) assert(raw(m.click, m, 'left', 1 / 0):find(' (number expected, got number)', 1, true)) eq(p.HIDPointerResolution, 26214400) eq(p.HIDScrollResolution, 589824) eq(p.HIDVirtualDevice, false) eq(p.Authenticated, true)
    local q = key.connect_keyboard({ Authenticated = false }) eq(q:get_properties().Authenticated, false) eq(q:get_properties().HIDVirtualDevice, false) eq(q:get_properties().HIDPointerResolution, nil) q:disconnect() q = gamepad.connect({ Authenticated = false }) eq(q:get_properties().Authenticated, true) q:disconnect()
  end
  assert(raw(m.click, m, 'left', 'x'):find('bad argument #2(press_delay_ms) to ', 1, true)) assert(raw(m.click, m, 'left', 'x'):find(' (number expected, got string)', 1, true)) assert(raw(m.click, m, 'left', -1):find(' (non-negative number expected, got -1)', 1, true))
end
do                                                                                          -- gamepad
  local g = gamepad.connect() object(g, 'xxtouch.hardware_gamepad', 'hardware gamepad', 'disconnect down get_properties is_connected press reset set_dpad set_stick up')
  local p = g:get_properties() eq(p.Product, 'XXTouch Gamepad') eq(p.ProductID, 7) eq(p.VendorID, 22616) eq(p.VersionNumber, 1) eq(p.Transport, 'USB')
  for _, fn in ipairs { 'down', 'up', 'press' } do local who = ("'gamepad:%s'"):format(fn)
    err(('bad argument #1(button) to %s (string.integer expected, got nil)'):format(who), g[fn], g) err(('bad argument #1(button) to %s (string.integer expected, got boolean)'):format(who), g[fn], g, true) err(("bad argument #1(button) to %s (gamepad button expected, got invalid button 'zz')"):format(who), g[fn], g, 'zz')
    err(('bad argument #1(button) to %s (integer in [1, 32] expected, got 99)'):format(who), g[fn], g, 99) err(('bad argument #1(button) to %s (integer in [1, 32] expected, got 0)'):format(who), g[fn], g, 0) err(('bad argument #1(button) to %s (integer in [1, 32] expected, got 1.5)'):format(who), g[fn], g, 1.5)
    for _, b in ipairs { 'a', 'A', 1 } do eq(all(g[fn](g, b)), '2:false|hardware gamepad is disconnected') end end
  assert(raw(g.press, g, 'a', 'x'):find(' (number expected, got string)', 1, true)) assert(raw(g.press, g, 'a', -1):find('bad argument #2(press_delay_ms) to ', 1, true)) assert(raw(g.press, g, 'a', -1):find(' (non-negative number expected, got -1)', 1, true))
  err("bad argument #1(stick) to 'gamepad:set_stick' (string expected, got nil)", g.set_stick, g) err("bad argument #1(stick) to 'gamepad:set_stick' (string expected, got boolean)", g.set_stick, g, true) err("bad argument #1(stick) to 'gamepad:set_stick' ('left' or 'right' expected, got invalid stick 'x')", g.set_stick, g, 'x')
  err("bad argument #2(x) to 'gamepad:set_stick' (number expected, got no value)", g.set_stick, g, 'left') err("bad argument #2(x) to 'gamepad:set_stick' (number expected, got string)", g.set_stick, g, 'left', 'x', 0) err("bad argument #3(y) to 'gamepad:set_stick' (number expected, got no value)", g.set_stick, g, 'left', 0)
  err("bad argument #2(x) to 'gamepad:set_stick' (number in [-1, 1] expected, got 2)", g.set_stick, g, 'left', 2, 0) err("bad argument #3(y) to 'gamepad:set_stick' (number in [-1, 1] expected, got -2)", g.set_stick, g, 'left', 0, -2) eq(all(g:set_stick('left', 0, 0)), '2:false|hardware gamepad is disconnected') eq(all(g:set_stick('LEFT', 0, 0)), '2:false|hardware gamepad is disconnected')
  err("bad argument #1(x) to 'gamepad:set_dpad' (integer expected, got no value)", g.set_dpad, g) err("bad argument #2(y) to 'gamepad:set_dpad' (integer expected, got no value)", g.set_dpad, g, 1) err("bad argument #1(x) to 'gamepad:set_dpad' (integer expected, got string)", g.set_dpad, g, 'x', 0) err("bad argument #2(y) to 'gamepad:set_dpad' (integer expected, got string)", g.set_dpad, g, 0, 'x')
  err("bad argument #1(x) to 'gamepad:set_dpad' (integer in [-1, 1] expected, got 5)", g.set_dpad, g, 5, 0) err("bad argument #1(x) to 'gamepad:set_dpad' (integer expected, got 0.5)", g.set_dpad, g, 0.5, 0) eq(all(g:set_dpad(0, 0)), '2:false|hardware gamepad is disconnected') eq(all(g:reset('x')), '2:false|hardware gamepad is disconnected')
end
do                                                                                          -- keyboard: the key is checked before the connection
  local k = key.connect_global_keyboard() eq(key.get_global_keyboard(), k) eq((tostring(k):gsub('0x%x+', '0xADDR')), 'hardware keyboard: 0xADDR (connected)') eq(all(key.disconnect_global_keyboard()), '1:true') eq(key.get_global_keyboard(), nil) eq(all(key.disconnect_global_keyboard()), '1:true') eq(k:is_connected(), false)
  k = key.connect_keyboard() object(k, 'xxtouch.hardware_keyboard', 'hardware keyboard', 'disconnect down get_properties is_connected press send_text up')
  local p = k:get_properties() eq(p.Product, 'XXTouch Keyboard') eq(p.ProductID, 1) eq(p.VendorID, 22616) eq(p.Manufacturer, 'XXTouch') eq(p.Transport, 'USB') eq(p.VersionNumber, nil)
  for _, fn in ipairs { 'down', 'up', 'press' } do
    placed("bad argument #1(key_code) to upvalue 'make_key_object' (string.number expected, got no value)", k[fn], k) placed("bad argument #1(key_code) to upvalue 'make_key_object' (string.number expected, got boolean)", k[fn], k, true) placed("bad argument #1(key_code) to upvalue 'make_key_object' (string.number expected, got table)", k[fn], k, {})
    placed("bad argument #1(key_code) to upvalue 'make_key_object' (key_code string expected, got invalid keycode 'ZZ')", k[fn], k, 'zz') placed("bad argument #2(key_code) to upvalue 'make_key_object' (number expected, got no value)", k[fn], k, 4)
    eq(all(k[fn](k, 'a')), '2:false|hardware keyboard is disconnected') eq(all(k[fn](k, 7, 4)), '2:false|hardware keyboard is disconnected') eq(all(k[fn](k, 12, 4)), '2:false|hardware keyboard only supports usage page 0x07') end
  err("bad argument #2(press_delay) to 'keyboard:press' (opt.number expected, got string)", k.press, k, 'a', 'x') eq(all(k:press('a', -1)), '2:false|hardware keyboard is disconnected')
  err("bad argument #1(text) to 'keyboard:send_text' (string expected, got no value)", k.send_text, k) err("bad argument #1(text) to 'keyboard:send_text' (string expected, got boolean)", k.send_text, k, true) err("bad argument #1(text) to 'keyboard:send_text' (string expected, got table)", k.send_text, k, {})
  err("bad argument #2(type_delay) to 'keyboard:send_text' (opt.number expected, got string)", k.send_text, k, 'a', 'x') err("bad argument #3(shift_delay) to 'keyboard:send_text' (opt.number expected, got string)", k.send_text, k, 'a', 1, 'x') eq(all(k:send_text('a')), '2:false|hardware keyboard is disconnected') eq(all(k:send_text('')), '2:false|hardware keyboard is disconnected')
end

-- ---------- pasteboard, app, thread, proc ----------
err("bad argument #1 to 'pasteboard.write_items' (table expected, got no value)", pasteboard.write_items) err("bad argument #1 to 'pasteboard.write_items' (table expected, got boolean)", pasteboard.write_items, true) err("bad argument #1 to 'pasteboard.write_items' (table expected, got function)", pasteboard.write_items, function() end)
do local ok, e = pcall(function() pasteboard.write_items() end) eq(e:match(": (bad argument.*)$"), "bad argument #1 to 'write_items' (table expected, got no value)") end              -- in a script: the short name and the script's line
err("bad argument #1 to 'app.localized_name' (string expected, got no value)", app.localized_name) err("bad argument #1 to 'app.localized_name' (string expected, got boolean)", app.localized_name, true) err("bad argument #1 to 'app.localized_name' (string expected, got table)", app.localized_name, {})
for _, v in ipairs { 'x', true, {}, 'none' } do if v == 'none' then eq(all(thread.msleep(nil)), '0:') eq(all(thread.msleep()), '0:') eq(all(thread.sleep()), '0:') else eq(all(thread.msleep(v)), '0:') eq(all(thread.sleep(v)), '0:') end end
eq(all(thread.msleep('5')), '0:') eq(all(thread.msleep(5)), '0:') eq(all(thread.sleep(0.01)), '0:')
-- proc_queue_*: called with no name at the calling line (pcall(proc_queue_push)) the original answered 'proc_queue_push_back' for proc_queue_push and 'proc_queue_pop' for proc_queue_pop_front: one function under two names, and
-- which name is found is the order of a table (tests/compat/observed_cx.lua has the names at a calling line). Only what does not depend on it is held here.
eq(proc_queue_pop, proc_queue_pop_front) eq(proc_queue_push, proc_queue_push_back)
for _, name in ipairs { 'proc_queue_push', 'proc_queue_push_back', 'proc_queue_push_front', 'proc_queue_pop', 'proc_queue_pop_front', 'proc_queue_pop_back' } do
  assert(raw(_G[name]):find("^bad argument #1 to 'proc_queue_[%a_]+' %(string expected, got no value%)$"), name) end
