-- Touch, keys, dialogs, web view, recording and screen elements on the phone, in our own app. Prints "PASS name" or "FAIL name: why". Run it TWICE: the second run also checks that the first one left nothing on the screen.
-- Uses the Settings app only, changes no setting, and ends on the home screen. About 60 seconds; do not touch the screen meanwhile. Report: log/input_check.txt.
local lines, passed, failed = {}, 0, 0
local function say(s) lines[#lines + 1] = s print(s) end
local function check(name, f) local ok, v, why = pcall(f) if ok and v then passed = passed + 1 say('PASS ' .. name .. (type(v) == 'string' and ' (' .. v .. ')' or '')) else failed = failed + 1 say('FAIL ' .. name .. ': ' .. tostring(not ok and v or why or v)) end end
local W, H = screen.size() local K = screen.scale_factor()
local function near(x, y, rgb) local c = screen.get_color(x, y) if not c then return false, 'no screenshot' end
  for s = 0, 16, 8 do if math.abs((c >> s & 255) - (rgb >> s & 255)) > 24 then return false, ('0x%06X instead of 0x%06X'):format(c & 0xFFFFFF, rgb) end end return true end
local PAGE = [[<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"><body style="margin:0;height:100vh;background:#00A000"><script>var L=[];['touchstart','touchmove','touchend','click'].forEach(function(n){document.addEventListener(n,function(e){var c=e.changedTouches?e.changedTouches[0]:e;L.push(n+' '+Math.round(c.clientX)+' '+Math.round(c.clientY))},{passive:true})});</script>]]
local function heard() local s = webview.eval('var r=L.join("|");L=[];r') return tostring(s) end

check('nothing left by the run before', function() local ok = near(60, 60 * K, 0xD000D0) return not ok, 'the purple test page is still there' end)

-- in our own app
app.run('com.xtouchpr.XXTExplorer') sys.msleep(1500)
check('web view in our app', function() assert(webview.show { html = PAGE, x = 0, y = H // 4, width = W, height = H // 2 }) sys.msleep(1500) return near(W // 2, H // 2, 0x00A000) end)
check('frame in points', function() local f = webview.frame() return f.width == W / K and f.height == H // 2 / K, json.encode(f) end)
check('eval answers', function() return webview.eval('1+1') == '2' and webview.eval('true') == '1' and webview.eval('null') == '' and webview.eval('foo.bar'):find('Error Domain=WKErrorDomain', 1, true) ~= nil, webview.eval('foo.bar') end)
check('touch.tap reaches the page', function() heard() touch.tap(W // 2, H // 2) sys.msleep(300) local s = heard() return s:find('touchstart') and s:find('touchend'), s end)
check('two fingers', function() heard() local a, b = touch.on(100, H // 2), touch.on(300, H // 2 + 100) a:move(160, H // 2) b:off() a:off() sys.msleep(300) local s = heard() return select(2, s:gsub('touchstart', '')) == 2 and select(2, s:gsub('touchend', '')) == 2, s end)
check('time of a default move of 500 pixels', function() local t = sys.mtime() touch.on(100, H // 2):move(600, H // 2):off() t = sys.mtime() - t return t >= 60 and t <= 250 and t .. ' ms, original 114', t end)
webview.destroy()

-- above another application
app.run('com.apple.Preferences') sys.msleep(2000)
check('Settings is in front', function() return app.front_bid() == 'com.apple.Preferences', app.front_bid() end)
check('web view above Settings', function() assert(webview.show { html = PAGE, x = 0, y = H // 2, width = W // 2, height = H // 4 }) sys.msleep(1500) return near(W // 4, H // 2 + H // 8, 0x00A000) end)
check('the page above Settings hears a touch', function() heard() touch.tap(W // 4, H // 2 + H // 8) sys.msleep(400) local s = heard() return s:find('touchstart') and 'touch' or s:find('click') and 'click only', s end)
check('a touch beside the page reaches Settings', function() heard() local before = screen.image(W // 2 + 4, 0, W - 1, H - 1) touch.on(W * 3 // 4, H * 3 // 4):move(W * 3 // 4, H // 4):off() sys.msleep(1200) if heard() ~= '' then return false, 'the page took it' end
  local x = before:find_image(screen.image(W // 2 + 4, 0, W - 1, H - 1), 99) return x == -1 or x == nil, 'Settings did not scroll' end)
webview.destroy() sys.msleep(300)
check('the page is gone after destroy', function() local green = near(W // 4, H // 2 + H // 8, 0x00A000) return not green, 'still there' end)
check('dialog above Settings, time out', function() local seen, why thread.dispatch(function() sys.msleep(1200) seen, why = near(W // 4, 30 * K, 0x2C3E50) end) local yes, t = dialog():set_timeout(3):add_switch('s', true):add_label('XXTouch'):show() assert(yes == false and t.s == true) return seen, why end)
check('button and submit of a dialog', function()
  local clicked = 0 local d = dialog():set_timeout(6) d:add_button('Button', function() clicked = clicked + 1 end)
  thread.dispatch(function() sys.msleep(1500) local item = ui_element.find({ title = 'Submit' }, { pid = sys.getpid() }) touch.tap(W // 4, (item and item.y + item.height or 64 * K) + 34 * K) sys.msleep(600) touch.tap(W - 40 * K, (item and item.centerPoint.y or 42 * K)) end)
  local yes = d:show() return yes == true and clicked == 1, ('submitted %s, clicks %d'):format(tostring(yes), clicked) end)
check('dot above Settings', function() local r for _, y in ipairs { H // 3 } do local before = screen.get_color(W // 2, y) local_pose(W // 2, y) sys.msleep(180) r = screen.get_color(W // 2, y) ~= before end return r, 'no dot in the screenshot' end)
check('toast lets touches through', function() sys.toast('XXTouch') sys.msleep(300) local before = screen.image(0, H // 3, W - 1, H // 2) touch.on(W // 2, H // 3):move(W // 2, H * 2 // 3):off() sys.msleep(800) local x = before:find_image(screen.image(0, H // 3, W - 1, H // 2), 99) return x == -1 or x == nil, 'Settings did not scroll' end)
check('async_alert', function() local a = async_alert.new('XXTouch', 0, 'test') sys.msleep(1200) local p = tostring(a) a:dismiss() sys.msleep(500) local b = a:results() return p == 'async_alert (pending)' and b == 3.0, p end)

-- input events
check('recorder sees touches and keys', function() assert(hid_start_record()) touch.tap(W // 2, 4) key.press('F11') sys.msleep(200) local s = hid_stop_record() return s:find('touch.on(', 1, true) and s:find('touch.off(', 1, true) and s:find('key.down(7,68)', 1, true) and true, s end)
check('xxtouch.hid_event', function() local n = 0 local id = thread.register_event('xxtouch.hid_event', function(v) if json.decode(v).event_name == 'touch.on' then n = n + 1 end end) touch.tap(W // 2, 4) sys.msleep(400) thread.unregister_event('xxtouch.hid_event', id) return n == 1, n end)

-- elements
check('ui_element_builtin.list_text_elements', function() local l, e = ui_element_builtin.list_text_elements() return l and #l > 3 and #l .. ' elements', e end)
check('elements have text and place', function() local n = 0 for _, e in ipairs(ui_element_builtin.list_text_elements() or {}) do if e.text and e.width and e.width > 0 and e.bundleId then n = n + 1 end end return n > 3, n end)
check('text_element_at_position', function() local l = ui_element_builtin.list_text_elements() or {} for _, e in ipairs(l) do if e.isVisible and e.text then local hit = ui_element_builtin.text_element_at_position(e.centerPoint.x, e.centerPoint.y) return hit and hit.text == e.text, hit and hit.text end end return false, 'no element' end)
check('text of an input method', function()
  local f, e = ui_element.find({ role = 'text_field' }) if not f then touch.on(W // 2, H // 3):move(W // 2, H * 2 // 3):off() sys.msleep(1000) f, e = ui_element.find({ role = 'text_field' }) end if not f then return false, e end
  assert(ui_element.click(f)) sys.msleep(900) assert(key.input_text('Tiếng Việt')) sys.msleep(700) local now = ui_element.find({ role = 'text_field' }) local v = now and tostring(now.value) for _ = 1, 12 do key.press('BACKSPACE') sys.msleep(20) end return v == 'Tiếng Việt', v end)

-- virtual devices: a refusal with its reason is expected until the app has com.apple.hid.manager.user-access-device
check('virtual keyboard', function() local k, e = key.connect_keyboard() if not k then return false, e end local ok, why = k:press('F11') k:disconnect() return ok, why end)
check('virtual mouse', function() local m, e = mouse.connect() if not m then return false, e end local ok, why = m:move(10, 0) m:disconnect() return ok, why end)
check('virtual gamepad', function() local g, e = gamepad.connect() if not g then return false, e end local ok, why = g:press('a') g:disconnect() return ok, why end)

key.press('HOMEBUTTON') sys.msleep(800)
webview.show { html = '<body style="background:#D000D0">', x = 0, y = 0, width = 120, height = 120 * K } sys.msleep(700)            -- left open on purpose: the end of the script has to take it away
say(('== %d passed, %d failed'):format(passed, failed)) file.writes(XXT_HOME_PATH .. '/log/input_check.txt', table.concat(lines, '\n') .. '\n')
