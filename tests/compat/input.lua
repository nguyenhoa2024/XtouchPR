-- Lua/compat/input.lua against what the original (1.3.8, iPhone 6s, iOS 15.8) answered on 2026-12-23. The host of tests/handbook.c gives every touch and key back to the recorder (tests/inputhost.h).
local function eq(a, b, n) if a ~= b then error((n and n .. ': ' or '') .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function fails(want, f, ...) local ok, e = pcall(f, ...) eq(ok, false, want) eq(e, want) end
local function near(ms, low, high, n) assert(ms >= low and ms <= high, (n or '') .. ' ' .. ms) end
local function sent(f, ...) assert(hid_start_record()) f(...) return (hid_stop_record():gsub('sys%.msleep%([%d%.]+%)\n', '')) end      -- what was sent, without the pauses
local function timed(f) local t = sys.mtime() f() return sys.mtime() - t end

-- ---------- touch: argument errors as the original words them ----------
fails("bad argument #1(x) to 'touch.on' (number expected, got no value)", touch.on) fails("bad argument #1(x) to 'touch.on' (number expected, got no value)", touch.down)
fails("bad argument #1(x) to 'touch.on' (number expected, got string)", touch.on, 'a', 'b') fails("bad argument #2(y) to 'touch.on' (number expected, got no value)", touch.on, 1)
fails("bad argument #1(x) to 'touch.move' (number expected, got no value)", touch.move) fails("bad argument #2(y) to 'touch.move' (number expected, got no value)", touch.move_to, 1)
fails("bad argument #1(id) to 'touch.on' (number[0~29] expected, got number:30)", touch.on, 30, 100, 8) fails("bad argument #1(id) to 'touch.on' (number[0~29] expected, got number:-1)", touch.on, -1, 100, 8) fails("bad argument #1(id) to 'touch.up' (number[0~29] expected, got number:100)", touch.off, 100)
fails("bad argument #1(x) to 'touch.tap' (number expected, got no value)", touch.tap) fails("bad argument #1(x) to 'touch.tap' (number expected, got no value)", touch.click) fails("bad argument #2(y) to 'touch.tap' (number expected, got no value)", touch.tap, 1)
fails("bad argument #3interval to 'touch.tap' (opt.number expected, got string)", touch.tap, 1, 8, 'x') fails("bad argument #4delay to 'touch.tap' (opt.number expected, got string)", touch.tap, 1, 8, 1, 'x')
fails("bad argument #1(orien) to 'screen.init' (number expected, got no value)", touch.init) fails("bad argument #1(x) to 'touch.down' (number expected, got no value)", touch.old_down) fails("bad argument #1(x) to 'touch.move' (number expected, got no value)", touch.old_move)
fails("bad argument #1 to 'touch.send_multi' (table expected, got no value)", touch.send_multi) fails("bad argument #1 to 'touch.send_multi' (table expected, got number)", touch.send_multi, 1) fails("bad argument #-1 to 'touch.send_multi' (number expected, got nil)", touch.send_multi, { {} })
fails("bad argument #1 to 'touch.set_accuracy' (number expected, got no value)", touch.set_accuracy) fails("bad argument #1 to 'touch.set_mode' (number expected, got string)", touch.set_mode, 'a')
fails("bad argument #1(show) to 'touch.show_pose' (boolean expected, got no value)", touch.show_pose) fails("bad argument #1(show) to 'touch.show_pose' (boolean expected, got no value)", touch.set_show_pose)
do                                                                                             -- called from a script: the line, and the name as written there
  local ok, e = pcall(function() touch.on() end) assert(not ok and e:find("^%[string .-%]:%d+: bad argument #1%(x%) to field 'on' %(number expected, got no value%)$"), e)
  ok, e = pcall(function() touch.on(300, 700):move() end) assert(e:find("bad argument #1(x) to method 'move' (number expected, got no value)", 1, true), e)
  ok, e = pcall(function() touch.on(300, 700):press(1, 'a') end) assert(e:find("bad argument #2(speed) to method 'press' (number expected, got string)", 1, true), e)
  ok, e = pcall(function() key.press() end) assert(e:find("bad argument #1(key_code) to field 'press' (string.number expected, got no value)", 1, true), e)
  ok, e = pcall(function() dialog():add_label() end) assert(e:find("bad argument #1(label) to method 'add_label' (string expected, got no value)", 1, true), e)
  ok, e = pcall(function() webview.show() end) assert(e:find("bad argument #1(config) to field 'show' (table expected, got no value)", 1, true), e)
  ok, e = pcall(function() touch() end) assert(e:find("(number expected, got no value)", 1, true), e) for i = 0, 29 do touch.off(i) end
end

-- ---------- touch: values ----------
eq(touch.on(1, 100, 8), 1) eq(touch.move(1, 110, 8), 1) eq(touch.move(1, 110, 8, 500), 1) eq(touch.move(1, 2), 1) eq(touch.off(1), 1) eq(touch.off(1), 1) eq(touch.off(), 1) eq(touch.up(), 1) eq(touch.on(0, 100, 8), 0) eq(touch.off(0), 0) eq(touch.on(29, 100, 8), 29) eq(touch.off(29), 29)
eq(touch.down('3', '100', '8'), 3) eq(touch.up('3', '100', '8'), 3) eq(touch.old_down(1, 100, 8), 1) eq(touch.old_move(1, 105, 8), 1) eq(touch.old_up(1), 1) eq(touch.old_up(), 1)
eq(touch.init(0), 0) eq(touch.init(1), 0) eq(touch.init(9), 1) eq(touch.init(0), 3) eq(touch.hand_begin(), nil) eq(touch.hand_end(), nil) eq(touch.set_accuracy(1), nil) eq(touch.set_accuracy(0), nil) eq(touch.set_mode(0), nil) eq(touch.send_multi({}), nil)
do
  local te = touch.on(100, 8) eq(tostring(te), 'touchevent: 1, 100, 8') eq(te.x, nil) eq(te.off, te.up) eq(te.delay, te.msleep) eq(te:step_len(2.5), te) assert(te.set_step_len and te.set_step_delay and te.move_to and te.sleep) eq(te:off(), te) eq(te:off(), te)
  fails("bad argument #1(x) to ':move' (number expected, got string)", te.move, te, 'a', 1) fails("bad argument #1(step_len) to ':set_step_len' (number expected, got string)", te.step_len, te, 'a') fails("bad argument #1(step_delay) to ':set_step_delay' (number expected, got string)", te.step_delay, te, 'a')
  fails("bad argument #1 to ':msleep' (number expected, got string)", te.msleep, te, 'a') fails("bad argument #1(pressure) to ':press' (number expected, got string)", te.press, te, 'a')
  te = touch.on(100, 8) fails("bad argument #2(y) to ':up' (number expected, got no value)", te.off, te, 1) te:off()
  local list = {} local ok, e = pcall(function() for i = 1, 40 do list[i] = touch.on(100, 8) end end) eq(#list, 30) assert(not ok and e:find('finger pool overflow$'), e) eq(tostring(list[2]), 'touchevent: 2, 100, 8') for _, t in ipairs(list) do t:off() end
  local a = touch(300, 700) eq(tostring(a), 'touchevent: 1, 300, 700') a:off() a = touch(1, 300, 700) eq(tostring(a), 'touchevent: 1, 1, 300') a:off()
  touch.on(1, 300, 700) local b = touch.on(400, 700) eq(tostring(b), 'touchevent: 2, 400, 700') b:off() touch.off(1)
  a = touch.on(5, 5) a = nil collectgarbage() collectgarbage() b = touch.on(6, 6) eq(tostring(b), 'touchevent: 1, 6, 6', 'a forgotten finger is lifted') b:off()
end

-- ---------- touch: what is sent ----------
eq(sent(function() touch.tap(300, 700) end), 'touch.on(1,300,700,0,0)\ntouch.off(1,300,700,0,0)\n')
eq(sent(function() touch.on(300, 700):off(400, 800) end), 'touch.on(1,300,700,0,0)\ntouch.off(1,400,800,0,0)\n')
eq(sent(function() touch.on(1, 300, 700) touch.on(1, 310, 700) touch.off(1) end), 'touch.on(1,300,700,0,0)\ntouch.off(1,310,700,0,0)\ntouch.on(1,310,700,0,0)\ntouch.off(1,310,700,0,0)\n', 'down twice')
eq(sent(function() touch.move(5, 120, 700) touch.off(5) end), 'touch.on(5,120,700,0,0)\ntouch.move(5,120,700,0,0)\ntouch.off(5,120,700,0,0)\n', 'a move without a touch lands')
eq(sent(function() local t = touch.on(300, 700) t:off() t:move(304, 700) t:off() end), 'touch.on(1,300,700,0,0)\ntouch.off(1,300,700,0,0)\ntouch.on(1,300,700,0,0)\ntouch.move(1,300,700,0,0)\ntouch.move(1,303,699,0,0)\ntouch.move(1,305,699,0,0)\ntouch.move(1,304,700,0,0)\ntouch.off(1,304,700,0,0)\n', 'used again')
do                                                                                             -- steps: at most 30 pixels; the last one passes the target, then the finger returns to it
  local s = sent(function() touch.on(100, 700):step_len(50):step_delay(0):move(190, 700):off() end) eq(s:gsub('touch%.', ''), 'on(1,100,700,0,0)\nmove(1,100,700,0,0)\nmove(1,131,699,0,0)\nmove(1,161,699,0,0)\nmove(1,191,699,0,0)\nmove(1,190,700,0,0)\noff(1,190,700,0,0)\n')
  s = sent(function() touch.on(100, 300):step_len(10):step_delay(0):move(133, 308):off() end) local n = select(2, s:gsub('move', '')) eq(n, 6) assert(s:find('move(1,139,308,', 1, true), s)      -- 4 steps of 10 for a distance of 33.95
  s = sent(function() touch.on(100, 300):step_len(0):step_delay(0):move(110, 300):off() end) eq(select(2, s:gsub('move', '')), 12) s = sent(function() touch.on(700, 300):step_len(30):step_delay(0):move(749, 300):off() end) assert(s:find('move(1,731,299,0,0)\ntouch.move(1,749,299,0,0)\ntouch.move(1,749,300,', 1, true), s)      -- what lies outside goes to the edge
  s = sent(function() touch.on(100, 700):step_len(30):step_delay(200):move(130, 700):move(130, 701):off() end) eq(s:gsub('touch%.', ''), 'on(1,100,700,0,0)\nmove(1,100,700,0,0)\nmove(1,130,700,0,0)\nmove(1,130,700,0,0)\nmove(1,130,701,0,0)\noff(1,130,701,0,0)\n', 'no longer than a step')
  near(timed(function() local t = touch.on(100, 700):step_len(10):step_delay(50) for i = 1, 10 do t:move(100 + i, 700) end t:off() end), 0, 40, 'short ways without a pause')          -- counted on the phone, 24 Dec 2026
  near(timed(function() touch.on(100, 700):step_len(10):step_delay(10):move(600, 700):off() end), 500, 900, '50 steps of 10 ms') near(timed(function() touch.tap(300, 700) end), 15, 60, 'tap') near(timed(function() touch.tap(300, 700, 100, 100) end), 200, 320, 'tap 100 100')
  do local t = timed(function() touch.on(300, 700):press(1000, 1):off() end) near(t, 1000, 1900 + 3 * timed(function() for _ = 1, 1000 do sys.msleep(0.1) end end), 'press at speed 1') end      -- a busy PC stretches every sleep: its own sleeps are the measure
  do local best = math.huge for _ = 1, 3 do best = math.min(best, timed(function() touch.on(300, 700):press():off() end)) end near(best, 20, 120, 'press') end      -- the quickest of three: a busy PC only makes it longer
  s = sent(function() touch.on(300, 700):press(500):off() end) eq(select(2, s:gsub('touch.move', '')), 101, 'a hundred events at full speed, and the last again') s = sent(function() touch.on(300, 700):press(500, 99):off() end) assert(s:find('touch.move(1,300,700,500,0)\ntouch.off', 1, true), s) eq(select(2, s:gsub('touch.move', '')), 501, 'one event per unit, and the last again')
  local t = timed(function() touch.on(300, 700):press(500, 50):off() end) assert(t > 195, 'press(500, 50) took ' .. t)
end
eq(sent(function() touch.send_multi { { 'on', 1, 10, 20 }, { 'on', 2, 30, 40 }, { 'move', 3, 5, 5 }, 7 } touch.send_multi { { 'move', 1, 11, 21 }, { 'off', 2, 30, 40 }, { 'on', 1, 50, 50 } } touch.off(1) end),
  'touch.on(1,10,20,0,0)\ntouch.on(2,30,40,0,0)\ntouch.move(1,11,21,0,0)\ntouch.off(2,30,40,0,0)\ntouch.off(1,11,21,0,0)\n')
screen.init(1) eq(sent(function() touch.on(10, 20):off() end), 'touch.on(1,729,10,0,0)\ntouch.off(1,729,10,0,0)\n') screen.init(0)

-- ---------- key ----------
fails("bad argument #1(key_code) to 'key.press' (string.number expected, got no value)", key.press) fails("bad argument #1(key_code) to 'key.down' (string.number expected, got table)", key.down, {}) fails("bad argument #1(key_code) to 'key.press' (key_code string expected, got invalid keycode 'FOOBAR')", key.press, 'FOOBAR')
fails("bad argument #1(key_code) to 'key.down' (key_code string expected, got invalid keycode 'F13')", key.down, 'F13') fails("bad argument #1(key_code) to 'key.press' (key_code string expected, got invalid keycode '')", key.press, '') fails("bad argument #2(key_code) to 'key' (number expected, got no value)", key.press, 7)
fails("bad argument #1(key_code) to 'key' (string.number expected, got no value)", key) fails("bad argument #1(key_code) to 'key' (key_code string expected, got invalid keycode 'FOOBAR')", key, 'FOOBAR') fails("bad argument #1(text) to 'key.send_text' (string expected, got no value)", key.send_text) fails("bad argument #1(text) to 'key.send_text' (string expected, got table)", key.send_text, {})
for _, n in ipairs { 'f12', 'PAUSE', 'INSERT', 'pageup', 'END', 'LEFTSHIFT', 'RIGHTALT', 'CAPSLOCK', 'UPARROW', 'NUMLOCK', 'PRINTSCREEN' } do eq(type(key.press(n)), 'table', n) end
do local k = key('F12') eq(k:down(), k) eq(k:up(), k) eq(k:press(), k) end
eq(sent(function() key.press('F11') key.down('LEFTSHIFT') key.up('leftshift') key.press(7, 69) end), 'key.down(7,68)\nkey.up(7,68)\nkey.down(7,225)\nkey.up(7,225)\nkey.down(7,69)\nkey.up(7,69)\n') near(timed(function() key.press('F11') end), 0, 15, 'press does not wait')
eq(sent(function() eq(select('#', key.send_text('aB')), 0) end), 'key.down(7,4)\nkey.up(7,4)\nkey.down(7,225)\nkey.down(7,5)\nkey.up(7,5)\nkey.up(7,225)\n') eq(select('#', key.send_text(1)), 0) eq(select('#', key.send_text('a\1你')), 0) eq(sent(key.send_text, '\1'), '')
near(timed(function() key.send_text('ab', 50) end), 150, 260, 'half the pause down, the pause after') near(timed(function() key.send_text('AB', 20, 30) end), 180, 300, 'with Shift') near(timed(function() key.send_text('AB', 0, 40) end), 160, 280, 'Shift only')
eq(sent(function() assert(key.input_text('你好\b', true)) end), 'key.down(7,42)\nkey.up(7,42)\nkey.down(7,40)\nkey.up(7,40)\n') eq(key.input_text('\xff'), false) eq(key.input_text('refused'), false) eq(key.input_text(''), true)

-- ---------- recording ----------
eq(hid_recording(), false) eq(hid_stop_record(), '') eq(hid_start_record(), true) eq(hid_recording(), true) eq(hid_stop_record(), '') hid_start_record('') touch.on(1, 100, 8) sys.msleep(30) touch.off(1) key.press('F11')
do local s = hid_stop_record() local t = s:match('^RA%(0,touch%.on,1,100,8,0,0%)\nRA%((%d+),touch%.off,1,100,8,0,0%)\nRA%(%d+,key%.down,7,68%)\nRA%(%d+,key%.up,7,68%)\n$') assert(t and tonumber(t) >= 29, s) eq(hid_recording(), false) end
hid_start_record() touch.on(1, 100, 8) sys.msleep(30) touch.off(1) do local s = hid_stop_record() assert(s:find('touch.on(1,100,8,0,0)\nsys.msleep(3', 1, true), s) assert(load(s)) end
-- the application records (TouchRecorder): a script neither ends that nor takes it away
eq(sys.mgcopyanswer('host record'), '0 ') touch.on(1, 3, 4) eq(hid_recording(), true) eq(hid_start_record(), false) eq(hid_stop_record(), '') touch.off(1)
do local s = sys.mgcopyanswer('host recorded') assert(s:find('touch.on,1,3,4', 1, true) and s:find('touch.off,1,3,4', 1, true), s) eq(hid_recording(), false) end
do
  local seen = {} local id = thread.register_event('xxtouch.hid_event', function(v) seen[#seen + 1] = json.decode(v) end) touch.on(100, 100):off() key.press('homebutton') sys.msleep(80) thread.unregister_event('xxtouch.hid_event', id)
  eq(#seen, 4) eq(seen[1].event_type, 'touch') eq(seen[1].event_name, 'touch.on') eq(seen[1].x, 100) eq(seen[1].finger_id, 1) eq(seen[1].simulated, true) eq(seen[2].event_name, 'touch.off') eq(seen[3].event_name, 'key.down') eq(seen[3].key_name, 'HOMEBUTTON') eq(seen[4].code, 64) eq(seen[4].page, 12) assert(math.abs(seen[1].time - os.time()) < 5) touch.tap(1, 1) sys.msleep(20) eq(#seen, 4, 'no callback left')
end

-- ---------- virtual keyboard, mouse, gamepad ----------
local function reports() return sys.mgcopyanswer('hid reports') end
do
  local kb, why = key.connect_keyboard { Product = 'refused' } eq(kb, nil) eq(why, 'refused') reports()
  kb = assert(key.connect_keyboard()) eq(kb:get_properties().Product, 'XXTouch Keyboard') eq(kb:get_properties().VendorID, 0x5858) eq(kb:is_connected(), true) eq(kb:press('a'), true) assert(not pcall(kb.press, kb, '!')) eq(kb:down('LEFTSHIFT'), true) eq(kb:press(7, 5, 1), true) eq(kb:up('LEFTSHIFT'), true)
  eq(reports(), '1 0000040000000000 0000000000000000 0200000000000000 0200050000000000 0200000000000000 0000000000000000 ') eq(kb:send_text('Hi'), true) eq(reports(), '1 0200000000000000 02000b0000000000 0200000000000000 0000000000000000 00000c0000000000 0000000000000000 ')
  eq(select(2, kb:down('LOCK')), 'hardware keyboard only supports usage page 0x07') eq(kb:send_text('你'), false) for i = 1, 7 do kb:down(7, 3 + i) end assert(reports():find(' 0000010101010101 $')) for i = 1, 7 do kb:up(7, 3 + i) end
  local busy thread.dispatch(function() sys.msleep(15) busy = select(2, kb:down('b')) end) kb:press('a', 60) eq(busy, 'hardware keyboard is busy') eq(kb:disconnect(), true) eq(kb:disconnect(), true) eq(kb:is_connected(), false) eq(kb:press('a'), false) eq(reports():sub(1, 2), '0 ')
  local g = assert(key.connect_global_keyboard()) eq(key.get_global_keyboard(), g) eq(key.connect_global_keyboard(), nil) reports() eq(sent(function() key.press('A') key.press('HOMEBUTTON') key.down('b') end), 'key.down("HOMEBUTTON")\nkey.up("HOMEBUTTON")\n') eq(reports(), '1 0000040000000000 0000000000000000 0000050000000000 ')
  eq(key.disconnect_global_keyboard(), true) eq(key.disconnect_global_keyboard(), true) eq(key.get_global_keyboard(), nil) eq(sent(function() key.up('b') key.press('c') end), 'key.down(7,6)\nkey.up(7,6)\n', 'released with its keyboard')
  local m = assert(mouse.connect()) reports() eq(m:move(100, -50), true) eq(m:down('LEFT'), true) eq(m:click('left'), false) eq(m:up(1), true) eq(m:scroll(0, 10), true) eq(m:click(32, 1), true) eq(reports(), '1 000000006400ceff0000 01000000000000000000 00000000000000000000 00000000000000000a00 00000080000000000000 00000000000000000000 ')
  for _, f in ipairs { function() m:move(2048, 0) end, function() m:move(1.5, 0) end, function() m:down(33) end, function() m:down('x') end, function() m:scroll(0, 128) end, function() m:click(1, -1) end } do assert(not pcall(f)) end eq(m:disconnect(), true)
  local p = assert(gamepad.connect()) reports() eq(p:down('L1'), true) eq(p:set_stick('left', 0.5, 1), true) eq(p:set_dpad(1, 1), true) eq(p:down('menu'), true) eq(p:reset(), true) eq(p:press(32, 1), true)
  eq(reports(), '1 10000000000000000000000000 10000000000040018000000000 10000000500040018000000000 10000000510040018000000000 00000000000000000000000000 00000080000000000000000000 00000000000000000000000000 ') eq(p:down('a'), true) eq(p:press('a'), false)
  for _, f in ipairs { function() p:down('select') end, function() p:down(0) end, function() p:set_stick('middle', 0, 0) end, function() p:set_stick('left', 2, 0) end, function() p:set_dpad(2, 0) end } do assert(not pcall(f)) end p = nil collectgarbage() collectgarbage() eq(reports():sub(1, 2), '0 ', 'collected') gamepad.connect()      -- left open: closed at the end of the script
end

-- ---------- dialog ----------
eq(dialog.engine, 'xui') eq(dialog.title, 'Cấu hình tập lệnh') eq(dialog.close_title, 'X') eq(dialog.submit_title, 'Gửi') eq(dialog._NAME, 'xui_dialog') eq(dialog.theme.tintColor, '#2C3E50') eq(dialog.theme.prefersLargeTitle, true) eq(package.loaded.xui_dialog, dialog)
do
  local d = dialog() local no, t = d:load() eq(no, false) eq(next(t), nil)
  for name, want in pairs { add_label = "1(label) to ':add_label' (string", add_input = "1(label) to ':add_input' (string", add_image = "1(image) to ':add_image' (table.string.userdata", add_switch = "1(label) to ':add_switch' (string", add_picker = "1(label) to ':add_picker' (string", add_radio = "1(label) to ':add_radio' (string", add_checkbox = "1(label) to ':add_checkbox' (string",
    add_range = "1(label) to ':add_range' (string", set_config = "1(config_name) to ':set_config' (string", config = "1(config_name) to ':set_config' (string", set_timeout = "1(timeout_s) to ':set_timeout' (number", timeout = "1(timeout_s) to ':set_timeout' (number", set_title = "1(title) to ':set_title' (string", add_button = "1(label) to ':add_button' (string",
    add_datetime = "1(label) to ':add_datetime' (string", set_close_title = "1(close_title) to ':set_close_title' (string", submit_title = "1(submit_title) to ':set_submit_title' (string" } do fails('bad argument #' .. want .. ' expected, got no value)', d[name], d) end
  for _, name in ipairs { 'set_size', 'set_frame', 'set_corner_radius', 'size' } do eq(d[name](d), d, name) end eq(select('#', d:reload()), 0) eq(select('#', d:dismiss()), 0) eq(select('#', d:add_label('L')), 2) eq(select('#', d:add_radio('r', { 'a' })), 3) eq(select('#', d:add_checkbox('c', { 'a' })), 3) eq(select('#', d:add_range('g', { 1, 2 })), 3) eq(select('#', d:add_group()), 2) eq((d:add_label(12)), d)
  local e = dialog() e:add_input('in') e:add_input('in2', 5) fails("bad argument #1(label) to :add_input , field 'in' ocuppied, you need to select another field name", e.add_input, e, 'in', 'z') fails("bad argument #1(label) to ':add_input' (string expected, got table)", e.add_input, e, {}) e:add_switch('sw')
  fails("bad argument #2(settings) to ':add_switch' (opt.boolean.table expected, got integer)", e.add_switch, e, 'sw2', 1) fails("bad argument #2(options) to ':add_picker' (count >= 1 expected, got count == 0)", e.add_picker, e, 'p5', {}) fails("bad argument #2(options) to ':add_picker' (string_count >= 1 expected, got string_count == 0)", e.add_picker, e, 'p6', { 1, 2 }, 2)
  fails("bad argument #2(options) to ':add_picker' (table expected, got no value)", e.add_picker, e, 'p7') fails("bad argument #2(options) to ':add_range' (table expected, got integer)", e.add_range, e, 'g7', 5) fails('bad argument #1(image) to :add_image', e.add_image, e, 'x') fails("bad argument #1(title) to ':set_title' (string expected, got table)", e.set_title, e, {})
  fails("bad argument #1(timeout_s) to ':set_timeout' (number expected, got string)", e.set_timeout, e, 'a') eq(e:set_timeout(-1), e) eq(e:set_title(5), e) fails("bad argument #2(settings) to ':add_datetime' (opt.table expected, got integer)", e.add_datetime, e, 'D2', 0) fails("bad argument #2(settings) to ':add_button' (opt.table.function expected, got string)", e.add_button, e, 'B3', 'x')
  assert(select(2, pcall(e.add_range, e, 'g5', {})):find("bad argument #2(options) to ':add_range' (table as {min, max[, step]} expected, got {", 1, true))
  local o = { 'a', 'b' } e:add_picker('pk', o) e:add_picker('pk2', o, 'b') e:add_picker('pk3', o, 'zz') e:add_picker('pk4', { 'a', 'a' }) e:add_radio('rd', o) e:add_radio('rd3', o, 'zz') e:add_checkbox('cb', o) e:add_checkbox('cb2', o, { 'b' }) e:add_checkbox('cb3', o, 'b') e:add_checkbox('cb4', o, { 'zz', 'a' })
  e:add_range('rg', { 1, 10 }) e:add_range('rg2', { 1, 10, 2 }, 5) e:add_range('rg3', { 1, 10, 1 }, 50) e:add_range('rg4', { 10, 1 }) e:add_range('rg6', { 0, 1, 0.1 }, 0.35) e:add_datetime('D') e:add_input('i3', { default = 'q' }) e:add_input('i2', { value = 'q' }) e:add_switch('s3', { default = true })
  no, t = e:load() eq(no, false) for k, v in pairs { ['in'] = '', in2 = '5', sw = false, pk = 'a', pk2 = 'b', pk3 = 'zz', pk4 = 'a', rd = 'a', rd3 = 'zz', rg = 1, rg2 = 5, rg3 = 50, rg4 = 10, rg6 = 0.35, D = '', i3 = 'q', i2 = '', s3 = true } do eq(t[k], v, k) end
  eq(#t.cb, 0) eq(table.concat(t.cb2, ','), 'b') eq(table.concat(t.cb3, ','), 'b') eq(table.concat(t.cb4, ','), 'zz,a') local clicks, typed = 0
  local f = dialog():set_title('stub'):set_config('input-test') f:add_button('B', function(_, dlg) clicks = clicks + 1 eq(dlg, f) end) f:add_input('in', { default = 'x', callback = function(v) typed = v end }) f:add_switch('sw', true)
  local yes, got = f:show() eq(yes, true) eq(got['in'], 'typed') eq(got.sw, true, 'a value of the wrong type is not taken') eq(clicks, 1) eq(typed, 'typed') do local saved = json.decode(file.reads(XXT_HOME_PATH .. '/uicfg/input-test.xcfg')) eq(saved['in'], 'typed') eq(saved.sw, true) end eq(select(2, dialog():set_config('input-test'):add_input('in'):load())['in'], 'typed') file.remove(XXT_HOME_PATH .. '/uicfg/input-test.xcfg')
  eq(dialog('Hello', 1), 3) eq(dialog.register_record_notification(), nil) eq(register_record_notification, dialog.register_record_notification) eq(unregister_record_notification(function() end), nil) fails("bad argument #1 to 'xui_dialog_show' (table expected, got no value)", xui_dialog_show) fails("bad argument #1 to 'xui_dialog_show' (table expected, got number)", xui_dialog_show, 1) eq(xui_dialog_show({}), false)
end

-- ---------- async_alert ----------
do local a = async_alert.new('text', 0, 'title', 'yes', 'no') eq(type(a), 'userdata') for _ = 1, 50 do if a:results() then break end sys.msleep(5) end local b, t = a:results() eq(b, 0) eq(math.type(b), 'float') eq(#t, 0) end
do local a = async_alert.new({}) eq(tostring(a):match('^async_alert %('), 'async_alert (') a:dismiss() a = async_alert.new({}) a:dismiss() eq(tostring(a), 'async_alert (dismissed)') local b, t = a:results() eq(b, 3.0) eq(next(t), nil) end

-- ---------- web view (no view on this host): errors and the answers for views that do not exist ----------
for _, f in ipairs { webview.rect, webview.frame } do local r = f() for _, k in ipairs { 'x', 'y', 'width', 'height', 'level' } do eq(r[k], 0, k) end end eq(webview.frame(5).width, 0) eq(webview.frame(1001).level, 0)
fails("bad argument #1(wv_id) to 'webview.frame' (opt.integer expected, got string)", webview.frame, 'a') fails("bad argument #1(js) to 'webview.eval' (string expected, got no value)", webview.eval) fails("bad argument #1(config) to 'webview.show' (table expected, got no value)", webview.show) fails("bad argument #1(config) to 'webview.show' (table expected, got integer)", webview.show, 1)
fails("bad argument #1(config.id) to 'webview.show' (opt.integer expected, got string)", webview.show, { id = 'a' }) fails("bad argument #1(config.x) to 'webview.show' (opt.number expected, got string)", webview.show, { alpha = 5, x = 'q' })

-- ---------- xui, xpp, short messages ----------
eq(xpp.show_ui, xpp.ui_show) eq(xpp.xui, xui) eq(xpp.show_ui, xui.show) eq(xpp.dismiss_ui, xui.dismiss) eq(package.loaded.xpp, xpp) eq(next(xpp.info()), nil) eq(xpp.resource_path('a'), nil) fails("bad argument #1(res_path) to 'xpp.resource_path' (string expected, got no value)", xpp.resource_path)
fails("bad argument #1(xui_name) to 'xui.show' (opt.string expected, got table)", xpp.show_ui, {}) fails("bad argument #1(xui_path) to 'xui.setup' (string expected, got no value)", xpp.setup_ui) fails("bad argument #1(key-values) to 'xui.reload' (opt.table expected, got string)", xpp.reload_ui, 'x')
for _, n in ipairs { 'get', 'set', 'read', 'write', 'clear' } do fails("bad argument #1(defaults) to 'xui." .. n .. "' (string expected, got no value)", xui[n]) end fails("bad argument #2(key-values) to 'xui.write' (table expected, got integer)", xui.write, 'moc.t', 5) fails("bad argument #3(value) to 'xui.set' (string.number.table.boolean expected, got nil)", xui.set, 'moc.t', 'a', nil) fails("bad argument #3(value) to 'xui.set' (string.number.table.boolean expected, got function)", xui.set, 'moc.t', 'a', math.floor)
eq(xui.clear('moc.none'), true) eq(xui.set('moc.t', 'k', 1), true) eq(xui.get('moc.t', 'k'), 1) eq(xui.get('moc.t', 'zz'), nil) eq(xui.write('moc.t', { a = 1, c = { 1, 2 } }), true) eq(xui.read('moc.t').c[2], 2) eq(xui.clear('moc.t'), true) eq(next(xui.read('moc.t')), nil)
fails("bad argument #1 to 'local_toast' (string expected, got no value)", local_toast) fails("bad argument #1 to 'local_toast' (string expected, got table)", local_toast, {}) fails("bad argument #1 to 'local_pose' (number expected, got no value)", local_pose) fails("bad argument #1 to 'local_pose' (number expected, got boolean)", local_pose, true) fails("bad argument #1 to 'toast_service_start' (string expected, got no value)", toast_service_start)
eq(select('#', toast('x')), 0) eq(select('#', local_toast('x', 1)), 0) eq(select('#', local_pose(1, 100, 100)), 0) eq(select('#', local_pose(1, 2)), 0) assert(not pcall(toast))

-- ---------- elements ----------
local B = ui_element_builtin eq(B._VERSION, '0.6.6') eq(#B.list_text_elements(), 6) eq(#B.list_text_elements({}), 6) eq(select(2, B.list_text_elements(1)), 'cannot get app ui elements') fails("bad argument #1 to 'ui_element_builtin.list_text_elements' (expected integer or table)", B.list_text_elements, 'a') eq(B.get_auto_restart_call_count(), 0)
fails("bad argument #1 to 'ui_element_builtin.text_element_at_position' (number expected, got no value)", B.text_element_at_position) eq(select(2, B.text_element_at_position(-1, -1)), 'cannot get ui element at position') eq(B.text_element_at_position(5, 5).text, 'Wi-Fi') fails("bad argument #1 to 'ui_element_builtin.set_auto_restart_call_count_threshold' (number expected, got string)", B.set_auto_restart_call_count_threshold, 'a') eq(B.stop_service(), true)
do
  local ui_element = require('ui_element') local ui = assert(ui_element.snapshot { max_level = 2 }) eq(ui.count, 6) eq(ui:find({ title = 'Search', role = 'text_field' }).y, 140) eq(#ui:find_all({ role = 'button' }), 4) eq(ui:find({ text = 'Next', index = 2 }).width, 50) eq(select(2, ui:find({ title = 'none' })), 'target not found') eq(#ui_element.find_all({ title = 'none' }), 0)
  local w = ui_element.find({ role = 'switch' }) eq(w.checked, true) eq(w.isToggle, true) eq(ui:find({ role = 'slider' }).absoluteValue, 0.5) eq(ui:find({ text_contains = 'olum' }).isAdjustable, true) eq(ui:find({ visible = false }).text, 'Below') eq(ui:find({ checked = true }).text, 'Wi-Fi') eq(ui:find({ value = true }).text, 'Wi-Fi') eq(ui:find({ traits = { 'Header', 'StaticText' } }).text, 'Title')
  eq(select(2, ui:click({ title = 'Next' })), 'ambiguous target') eq(select(2, ui:click({ title = 'Below' })), 'target not hittable') eq(sent(function() local yes, info = ui:click({ title = 'Next', index = 1 }) eq(yes, true) eq(info.x, 50) end), 'touch.on(1,50,480,0,0)\ntouch.off(1,50,480,0,0)\n') eq(sent(function() assert(ui_element.click({ x = 7, y = 9 })) end), 'touch.on(1,7,9,0,0)\ntouch.off(1,7,9,0,0)\n')
  eq(sent(function() eq(ui_element.set_checked({ title = 'Wi-Fi' }, true), true) end), '', 'already on') eq(sent(function() assert(ui:toggle({ title = 'Wi-Fi' })) end), 'touch.on(1,375,280,0,0)\ntouch.off(1,375,280,0,0)\n') eq(select(2, ui:toggle({ title = 'Title' })), 'state unavailable')
  local s = sent(function() assert(ui:scroll('down', { point = { x = 200, y = 700 } })) end) local y1, y2 = s:match('^touch%.on%(1,200,(%d+),.*touch%.off%(1,200,(%d+),') assert(tonumber(y1) > 700 and tonumber(y2) < 700, s) assert(not pcall(ui.scroll, ui, 'sideways'))
  s = sent(function() assert(ui:set_text({ title = 'Search' }, 'hi')) end) assert(s:find('^touch%.on%(1,160,170') and s:find('key.down(7,227)\nkey.down(7,4)\nkey.up(7,4)\nkey.up(7,227)\nkey.down(7,42)', 1, true), s)
  s = sent(function() ui:set_value({ role = 'slider' }, '90%') end) local a, b = s:match('^touch%.on%(1,(%d+),380,.*touch%.off%(1,(%d+),380,') assert(tonumber(a) == 375 and tonumber(b) > 600, s) assert(ui:increase({ role = 'slider' })) eq(select(2, ui:increase({ title = 'Title' })), 'target not adjustable') assert(not pcall(ui.find, ui, 5))
  local l = ui_element.list_text_elements({ include_hit_state = true, exclude_map = true }) eq(l[1].canHit, true) eq(l[6].canHit, false) eq(l[1].hitTestPoint.x, 160) assert(not pcall(ui_element.snapshot, { include_hit_state = true, exclude_hit_state = true })) eq(ui_element.list_text_elements({ exclude_visibility = true })[1].isVisible, nil) eq(ui_element.find({ hittable = false }, { include_hit_state = true }).text, 'Below') eq(select('#', B.list_text_elements(1)), 2) eq(ui:find({ role = 'text_field' }).hasTextEntry, true) eq(#assert(ui_element.list_text_elements({ x = 5, y = 5 })), 6, 'x, y are for actions')
end
