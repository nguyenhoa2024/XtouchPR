-- Answers of the original (24 Dec 2026): items of dialogs, tasks and timers, notifications, touch and key arguments, the store of xui, small helpers. Number and type of the results count.
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' instead of ' .. tostring(b), 2) end end
local function v(x, d) d = d or 0 if type(x) == 'table' then local k = {} for a in pairs(x) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do k[i] = (type(a) == 'string' and tonumber(a) and "'" or '') .. tostring(a) .. '=' .. v(x[a], d + 1) end return '{' .. table.concat(k, ',') .. '}' end return (math.type(x) == 'float' and 'f' or '') .. tostring(x) end
local function all(...) local t = table.pack(...) for i = 1, t.n do t[i] = v(t[i]) end return t.n .. ':' .. table.concat(t, '|') end
local function err(f, ...) local ok, e = pcall(f, ...) if ok then error('no error', 2) end return (tostring(e):gsub('^.-:%d+: ', '', 1)) end

-- ---------- dialog(): items ----------
do
  local d = dialog():set_title('t') local _, L = d:add_label('x') local _, I = d:add_input('a', 'b') local _, P, H = d:add_radio('pi', { '1', '2' }, '2') local _, R = d:add_range('r', { 0, 10 }, 5) local _, B = d:add_button('b', function() end)
  eq(all(L:get('label')), '1:x') eq(all(I:get('default')), '1:b') eq(all(I:get('zz')), '1:nil') eq(all(I:get(5)), '1:nil') eq(all(I:get('key'), I:get('cell'), I:get('label'), I:get('value')), '4:a|TextField|a|nil') eq(all(R:get('min'), R:get('max'), R:get('step'), R:get('default')), '4:0|10|1|5') eq(all(B:get('label'), B:get('cell')), '2:b|Button') eq(#P:get('options'), 2) eq(H:get('label'), 'pi')
  eq(err(I.get, I), "bad argument #1(key) to ':get' (string expected, got no value)") eq(err(I.get, I, {}), "bad argument #1(key) to ':get' (string expected, got table)") eq(err(I.set, I), "bad argument #1(key) to ':set' (string expected, got no value)") eq(err(I.set, I, { label = 'z' }), "bad argument #1(key) to ':set' (string expected, got table)")
  eq(all(L:set('label', 'y')), '1:true') eq(L:get('label'), 'y') eq(all(L:set('label')), '1:true') eq(all(L:get('label')), '1:nil') eq(all(L:set('zz', 5)), '1:true') eq(L:get('zz'), 5)
  eq(all(I:set('default', 'new')), '1:true') eq(all(d:load()), '2:false|{a=new,pi=2,r=5}') eq(all(I:set('key', 'kk')), '1:true') eq(all(d:load()), '2:false|{kk=new,pi=2,r=5}') eq(all(I:set('value', 'vv')), '1:true') eq(all(R:set('default', 'x')), '2:false|Invalid default value') eq(all(d:load()), '2:false|{kk=new,pi=2,r=5}')
  eq(all(I:remove_from_dialog()), '1:2') eq(all(d:load()), '2:false|{pi=2,r=5}') eq(all(I:remove_from_dialog()), '1:nil') eq(select('#', d:add_input('a', 'c')), 2) eq(err(I.insert_to_dialog, I), 'bad argument #1(dialog) to :insert_to_dialog , not a dialog') eq(all(H:remove_from_dialog()), '1:2') eq(all(P:remove_from_dialog()), '1:2') eq(all(d:load()), '2:false|{a=c,r=5}')
  eq(I:insert_to_dialog(d, 1), true, 'refused there') eq(all(d:load()), '2:false|{a=c,kk=new,r=5}')
end
do -- defaults
  local function l(name, ...) return select(2, all((dialog()[name](dialog(), ...)):load()):gsub('^2:false|', '')) and all((dialog()[name](dialog(), ...)):load()):gsub('^2:false|', '') .. '' end
  for _, t in ipairs { { '{d=}', 'add_input', 'd', { default = 5 } }, { '{d=}', 'add_input', 'd', { default = true } }, { '{d=5}', 'add_input', 'd', 5 }, { '{d=5}', 'add_switch', 'd', { default = 5 } }, { '{d=false}', 'add_switch', 'd' }, { '{d=1}', 'add_picker', 'd', { '1', '2' }, { default = 2 } }, { '{d=2}', 'add_picker', 'd', { '1', '2' }, { '2' } }, { '{d=2}', 'add_picker', 'd', { '1', '2' }, 2 }, { '{d=x}', 'add_picker', 'd', { '1', '2' }, 'x' },
    { '{d=2}', 'add_radio', 'd', { '1', '2' }, 2 }, { '{d={1=2}}', 'add_checkbox', 'd', { '1', '2' }, 2 }, { '{d={}}', 'add_checkbox', 'd', { '1', '2' }, { 2 } }, { '{d={}}', 'add_checkbox', 'd', { '1', '2' }, { default = { '2' } } }, { '{d=5}', 'add_range', 'd', { 0, 10 }, '5' }, { '{d=f5.0}', 'add_range', 'd', { 0, 10 }, 5.0 }, { '{d=50}', 'add_range', 'd', { 0, 10 }, 50 }, { '{d=x}', 'add_datetime', 'd', { default = 'x', format = 'yyyy' } } } do eq(l(table.unpack(t, 2)), t[1], t[2]) end
  local D = dialog() for _, t in ipairs { { "bad argument #2(settings) to ':add_input' (opt.string.table expected, got boolean)", 'add_input', 'q1', true }, { "bad argument #3(default) to ':add_picker' (opt.string.table expected, got boolean)", 'add_picker', 'q2', { '1' }, true }, { "bad argument #3(default) to ':add_radio' (opt.string expected, got table)", 'add_radio', 'q3', { '1' }, { '1' } }, { "bad argument #3(default) to ':add_checkbox' (opt.string.table expected, got boolean)", 'add_checkbox', 'q4', { '1' }, true },
    { "bad argument #3(default) to ':add_range' (opt.number expected, got table)", 'add_range', 'q5', { 0, 10 }, {} }, { "bad argument #3(default) to ':add_range' (opt.number expected, got string)", 'add_range', 'q6', { 0, 10 }, 'x' }, { "bad argument #1(label) to ':add_group' (opt.string expected, got table)", 'add_group', {} }, { 'bad argument #1(image) to :add_image', 'add_image', 5 }, { "bad argument #2(settings.default) to ':add_datetime' (string expected, got number)", 'add_datetime', 'q7', { default = 5 } },
    { "bad argument #2(settings.mode) to ':add_datetime' (datetime, date, interval expected, got zz)", 'add_datetime', 'q8', { mode = 'zz' } }, { "bad argument #2(settings.format) to ':add_datetime' (string expected, got number)", 'add_datetime', 'q9', { format = 5 } }, { "bad argument #2(timeout_submit) to ':set_timeout' (opt.boolean expected, got integer)", 'set_timeout', 1, 1 }, { "bad argument #1(timeout_s) to ':set_timeout' (number expected, got string)", 'set_timeout', 'x' } } do eq(err(D[t[2]], D, table.unpack(t, 3)), t[1]) end
  assert(err(D.add_range, D, 'q10', { '0', '10' }):find("bad argument #2(options) to ':add_range' (table as {min, max[, step]} expected, got {", 1, true)) eq(D:set_timeout('1.5'), D)
  eq(err(dialog, 'x', {}), "bad argument #2 to '?' (opt.number expected, got table)") eq(err(dialog, 'x', 'y'), "bad argument #2 to '?' (opt.number expected, got string)") eq(err(dialog, {}, 1), "bad argument #1 to '?' (string expected, got table)")
  for _, f in ipairs { register_record_notification, unregister_record_notification, dialog.register_record_notification } do eq(all(f(print)), '0:') end
end

-- ---------- messages, touch, keys ----------
eq(err(sys.alert, 'a', 'x'), "bad argument #2(timeout) to 'sys.alert' (opt.opt.number expected, got string)") eq(err(sys.toast, 'x', 1.5), "bad argument #2(options) to 'sys.toast' (opt.integer.table expected, got float)") eq(err(sys.input_text, '', 5), "bad argument #2(need_enter) to 'sys.input_text' (opt.boolean.nil expected, got integer)") eq(err(local_toast, 'x', 'y'), "bad argument #2 to 'local_toast' (number expected, got string)")
eq(err(touch.on, { 5, 60 }), "bad argument #2(y) to 'touch.on' (number expected, got no value)") eq(err(touch.on, 1, 5, 60, 'x'), "bad argument #4(pressure) to 'touch.on' (number expected, got string)") eq(err(touch.down, 'a', 1, 2), "bad argument #1(id) to 'touch.on' (number expected, got string)")
do local T = touch.on(5, 60) eq(err(T.off, T, 'x'), "bad argument #2(y) to ':up' (number expected, got no value)") eq(T:move(5, 61), T) eq(T:off(), T) end
eq(all(tap(5, 60, 20)), '1:nil') eq(err(tap), "bad argument #1(x) to 'touch.tap' (number expected, got no value)") eq(err(touchDown, 'a', 'b'), "bad argument #1(x) to 'touch.down' (number expected, got string)") eq(err(touchMove), "bad argument #1(x) to 'touch.move' (number expected, got no value)") eq(err(init), "bad argument #1 to '?' (string.number expected, got no value)") eq(err(init, 'x'), "bad argument #2 to '?' (number expected, got no value)")
eq(err(key.press, 'zzz'), "bad argument #1(key_code) to 'key.press' (key_code string expected, got invalid keycode 'ZZZ')") eq(err(key.send_text, '', 'x'), "bad argument #2(type_delay) to 'key.send_text' (opt.number expected, got string)")
eq(err(ui_element_builtin.text_element_at_position, 100.5, 300.5), "bad argument #1 to 'ui_element_builtin.text_element_at_position' (number has no integer representation)")      -- named in full since 1.3.8-20261225
 eq(all(ui_element_builtin.text_element_at_position(-50, -50)), '2:nil|cannot get ui element at position')
eq(err(path_by_appending_path_component), "bad argument #1 to 'path_by_appending_path_component' (string expected, got no value)") eq(err(path_add_component, 'a'), "bad argument #2 to 'path_by_appending_path_component' (string expected, got no value)") eq(err(utils.qr_encode), "bad argument #1 to 'utils.qr_encode' (string expected, got no value)")
do local t, e = table.load_string('return {1}') eq(t, nil) assert(e:find("unexpected symbol near 'return'", 1, true), e) eq(table.load_string('{1,a=2}').a, 2) end

-- ---------- xui: what the store gives back ----------
do
  local K = 'cb.uin' xui.clear(K) local function kept(x) eq(all(xui.set(K, 'k', x)), '1:true') return all(xui.get(K, 'k')) end
  eq(kept(2.0), '1:2') eq(kept(1.5), '1:f1.5') eq(kept('é\0x'), '1:é') eq(kept('\xff\xfe'), '1:\xff\xfe') eq(kept({ 1, a = 2 }), "1:{'1=1,a=2}") eq(kept({ 1, 2, 'x' }), '1:{1=1,2=2,3=x}') eq(kept({}), '1:{}')
  eq(err(xui.set, K, 'k', 1 / 0), "bad argument #3(value) to 'xui.set' (string.number.table.boolean expected, got inf)") eq(all(xui.write(K, { 1, 2 })), '1:true') eq(all(xui.read(K)), '1:{1=1,2=2}') eq(all(xui.get(K, '1')), '1:nil') eq(xui.clear(K), true) eq(all(xui.read(K)), '1:{}')
  eq(err(xui.show, 'cb.uin.none', 'x'), "bad argument #2(interactive) to 'xui.show' (opt.boolean expected, got string)")
end

-- ---------- tasks ----------
do -- a timer is a task that begins later
  local n, c = 0, nil local t t = thread.timer_start(0.03, function() n = n + 1 c = thread.current_id() end) eq(all(thread.wait(t)), '1:true') eq(n, 1, 'waited for the timer') eq(c, t) n = 0
  t = thread.timer_start(0.02, function() n = n + 1 end) eq(thread.kill(t), true) sys.msleep(60) eq(n, 0, 'killed timer') t = thread.timer_start(9, function() end) eq(all(thread.set_daemon(t, true)), '0:') eq(thread.kill(t), true)
  t = thread.timer_start(0.01, function() n = 1 sys.msleep(200) n = 2 end) sys.msleep(60) eq(thread.timer_stop(t), true) sys.msleep(250) eq(n, 1, 'stopped inside its function')
  local r = 'none' t = thread.timer_start(0.01, function() r = thread.timer_stop(t) end) sys.msleep(60) eq(r, 'none') eq(thread.timer_stop(t), false)
end
do -- the error callback belongs to the task
  local o, id, m = {}, nil, nil local t = thread.dispatch(function() error('boom') end, function(...) m = table.pack(...) id = thread.current_id() o[1] = 1 sys.msleep(20) o[2] = 2 end) eq(all(thread.wait(t)), '1:true') eq(#o, 2) eq(id, t) eq(m.n, 1) assert(m[1]:find('^.-:%d+: boom$'), m[1])
  t = thread.dispatch(function() error({ 5 }) end, function(e) m = e end) thread.wait(t) eq(m[1], 5) t = thread.dispatch(function() error() end, function(...) m = select('#', ...) .. type((...)) end) thread.wait(t) eq(m, '1nil')
  local g t = thread.dispatch(function(...) g = select('#', ...) end, nil, 'x', 'y') thread.wait(t) eq(g, 0) t = thread.dispatch(function() sys.msleep(100) end, function() g = 'called' end) thread.kill(t) sys.msleep(20) eq(g, 0)
end
eq(err(thread.dispatch, function() end, 'x'), "bad argument #2(error_callback) to 'thread.dispatch_thread' (function expected, got string)") eq(err(thread.wait, 1, 'x'), "bad argument #2(time) to 'thread.wait' (number expected, got string)") eq(err(thread.kill, '5'), "bad argument #1(thread_id) to 'thread.kill' (number expected, got string)")
eq(err(thread.unregister_event, 'cb.uin.none'), "bad argument #2 to 'thread.unregister_event' (number expected, got no value)") eq(err(thread.unregister_event, 'cb.uin.none', '1'), "bad argument #2 to 'thread.unregister_event' (number expected, got string)") eq(all(thread.unregister_event('cb.uin.none', 1)), '0:')
do -- last: no way back in the same script
  local ran = false thread.dispatch(function() ran = true end) eq(all(thread.disable()), '0:') eq(all(thread.disabled()), '1:true') eq(all(thread.disable(false)), '0:') eq(thread.disabled(), true) sys.msleep(20) eq(ran, false)
  for name, a in pairs { dispatch = function() end, wait = 1, kill = 1, set_daemon = 1, timer_start = 5, register_event = 'x', unregister_event = 'x', sleep = 0, set_block = 1, set_no_block = 1, set_strict_sleep = true } do eq(err(thread[name], a), '`thread` is disabled.', name) end eq(math.type(thread.current_id()), 'integer') eq(all(thread.notify('x', 'y')), '0:') eq(err(function() thread.yield() end), '`thread` is disabled.')
end
print('OBSERVED UIN OK')
