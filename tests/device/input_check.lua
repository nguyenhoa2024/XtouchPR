-- Touch, keys, dialogs, web view, recording and screen elements on the phone, in our own app. Prints "PASS name" or "FAIL name: why"; "INFO" lines say how it works here. Run it TWICE: the second run also checks that the first one left nothing on the screen.
-- Uses the Settings app only, changes no setting, and ends on the home screen. About 100 seconds; do not touch the screen meanwhile. Report: log/input_check.txt.
local function eq0(...) assert(select('#', ...) == 0, (select(2, ...))) end
local lines, passed, failed = {}, 0, 0
local function say(s) lines[#lines + 1] = s print(s) end
local function check(name, f) local ok, v, why = pcall(f) if ok and v then passed = passed + 1 say('PASS ' .. name .. (type(v) == 'string' and ' (' .. v .. ')' or '')) else failed = failed + 1 say('FAIL ' .. name .. ': ' .. tostring(not ok and v or why or v)) end end
local W, H = screen.size() local K = screen.scale_factor()
local function near(x, y, rgb) local c = screen.get_color(x, y) if not c then return false, 'no screenshot' end
  for s = 0, 16, 8 do if math.abs((c >> s & 255) - (rgb >> s & 255)) > 24 then return false, ('0x%06X instead of 0x%06X'):format(c & 0xFFFFFF, rgb) end end return true end
local PAGE = [[<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"><body style="margin:0;height:100vh;background:#00A000"><script>var L=[];['touchstart','touchmove','touchend','touchcancel','click'].forEach(function(n){document.addEventListener(n,function(e){var c=e.changedTouches?e.changedTouches[0]:e;L.push(n+' '+Math.round(c.clientX)+' '+Math.round(c.clientY))},{passive:true})});</script>]]
local function heard() local s = webview.eval('var r=L.join("|");L=[];r') return tostring(s) end
-- A page whose first two points are blue: is its corner the corner of the frame? A button and a long text to scroll.
local TOP = [[<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"><body style="margin:0;height:3000px;background:#00A000"><div style="height:4px;background:#0000C0"></div><button id="b" onclick="n++" style="position:absolute;left:20px;top:200px;width:200px;height:60px">B</button><input id="i" style="position:absolute;left:20px;top:300px;width:200px;height:40px"><script>var n=0</script>]]
-- The process that draws the windows of scripts.
local function service() local s = webview.service_state() return type(s) == 'table' and s or {} end
local function helper(k) local h = service().helper return type(h) == 'table' and h[k] or nil end
local function shown(x, y, rgb, ms) local t, ok, why = sys.mtime() repeat ok, why = near(x, y, rgb) if ok then return ('after %d ms'):format(sys.mtime() - t) end sys.msleep(30) until sys.mtime() - t > (ms or 3000) return false, why end

-- Which page of Settings is open, without a word of its content: a page below the first one has a button that leads back. Settings opens again on the page it was left on.
local KNOWN = { ['Wi-Fi'] = 1, Bluetooth = 1, ['Di động'] = 1, ['Cài đặt chung'] = 1, ['Thông báo'] = 1, ['Âm thanh & Cảm ứng'] = 1, ['Tập trung'] = 1, ['Thời gian sử dụng'] = 1, ['Trung tâm điều khiển'] = 1, ['Màn hình & Độ sáng'] = 1, ['Màn hình chính'] = 1, ['Trợ năng'] = 1, ['Hình nền'] = 1, Cellular = 1, General = 1, Notifications = 1, ['Sounds & Haptics'] = 1, Sounds = 1, Focus = 1, ['Screen Time'] = 1, ['Control Center'] = 1, ['Display & Brightness'] = 1, ['Home Screen'] = 1, Accessibility = 1, Wallpaper = 1, Settings = 1, ['Cài đặt'] = 1 }
local function page()
  local l, back, field, title = ui_element_builtin.list_text_elements() or {}, false, false for _, e in ipairs(l) do local t = {} for _, n in ipairs(e.traitsDescription or {}) do t[n] = true end back = back or t.BackButton or false field = field or t.SearchField or e.hasTextEntry or false if t.Header and not title then title = KNOWN[e.text] and e.text or 'another' end end
  return ('%d elements, %s, search field %s, title %s, front %s'):format(#l, back and 'BELOW the first page' or 'first page', tostring(field), tostring(title), tostring(app.front_bid()))
end
check('nothing left by the run before', function() local ok = near(60, 60 * K, 0xD000D0) return not ok, 'the purple test page is still there' end)

-- in our own app
app.run('com.xtouchpr.XXTExplorer') sys.msleep(1500)
check('web view in our app', function() local t = sys.mtime() eq0(webview.show { html = PAGE, x = 0, y = H // 4, width = W, height = H // 2 }) local ok, why = shown(W // 2, H // 2, 0x00A000) return ok and ('first page after %d ms'):format(sys.mtime() - t), why end)
check('a process of its own draws the page', function() local v = service() return v.pid and v.pid > 0 and #v.off == 0 and ('pid %d, first page included'):format(v.pid), json.encode(v) end)
check('frame in points', function() local f = webview.frame() return f.width == W / K and f.height == H // 2 / K, json.encode(f) end)
check('eval answers', function() return webview.eval('1+1') == '2' and webview.eval('true') == '1' and webview.eval('null') == '' and webview.eval('foo.bar'):find('Error Domain=WKErrorDomain', 1, true) ~= nil, webview.eval('foo.bar') end)
check('touch.tap reaches the page', function() heard() touch.tap(W // 2, H // 2) sys.msleep(300) local s = heard() return s:find('touchstart') and s:find('touchend'), s end)
check('two fingers', function() heard() local a, b = touch.on(100, H // 2), touch.on(300, H // 2 + 100) a:move(160, H // 2) b:off() a:off() local s = '' for i = 1, 20 do sys.msleep(100) s = s .. '|' .. heard() if select(2, s:gsub('touch[ec][na][dn]', '')) >= 2 then break end end return select(2, s:gsub('touchstart', '')) == 2 and select(2, s:gsub('touch[ec][na][dn]', '')) == 2, s end)       -- the page's own scroller may take the moving finger: "cancel"
check('time of a default move of 500 pixels', function() local t = sys.mtime() touch.on(100, H // 2):move(600, H // 2):off() t = sys.mtime() - t return t >= 60 and t <= 700 and t .. ' ms', t end)
webview.destroy()

-- above another application
app.quit('com.apple.Preferences') sys.msleep(500) app.run('com.apple.Preferences') sys.msleep(2000)
check('Settings is in front', function() return app.front_bid() == 'com.apple.Preferences', app.front_bid() end)
say('INFO page at the start: ' .. page())
check('web view above Settings', function() eq0(webview.show { html = PAGE, x = 0, y = H // 2, width = W // 2, height = H // 4 }) sys.msleep(1500) return near(W // 4, H // 2 + H // 8, 0x00A000) end)
check('the page above Settings hears a touch', function() heard() touch.tap(W // 4, H // 2 + H // 8) sys.msleep(400) local s = heard() return s:find('touchstart') and 'touch' or s:find('click') and 'click only', s end)
check('a touch beside the page reaches Settings', function() heard() local before = screen.image(W // 2 + 4, 0, W - 1, H - 1) touch.on(W * 3 // 4, H * 3 // 4):move(W * 3 // 4, H // 4):off() sys.msleep(1200) if heard() ~= '' then return false, 'the page took it' end
  local x = before:find_image(screen.image(W // 2 + 4, 0, W - 1, H - 1), 99) return x == -1 or x == nil, 'Settings did not scroll' end)
say('INFO touches: ' .. json.encode(helper 'touches' or {}) .. ', windows: ' .. tostring(helper 'windows') .. ', own test at the start: ' .. tostring(helper 'screenshot'))
webview.destroy() sys.msleep(300)
check('the page is gone after destroy', function() local green = near(W // 4, H // 2 + H // 8, 0x00A000) return not green, 'still there' end)
-- the whole screen, above Settings
check('a page of the whole screen starts at the corner', function() eq0(webview.show { html = TOP, x = 0, y = 0, width = W, height = H }) local ok, why = shown(W // 4, 2 * K, 0x0000C0) if not ok then return false, 'first line: ' .. why end return near(W // 4, 12 * K, 0x00A000) and ok, 'the page starts too low' end)
check('it is drawn at once', function() webview.destroy() sys.msleep(1500) local spare = helper 'spare' local t = sys.mtime() eq0(webview.show { html = PAGE, x = 0, y = 0, width = W, height = H }) local ok, why = shown(W // 4, H // 2, 0x00A000) if not ok then return false, why end t = sys.mtime() - t local s = ('%d ms, page kept ready: %s'):format(t, tostring(spare)) return t < 700 and s, s end)
check('a button of the page', function() webview.show { html = TOP, x = 0, y = 0, width = W, height = H } sys.msleep(700) touch.tap(120 * K, 230 * K) sys.msleep(400) return webview.eval('n') == '1', webview.eval('n') end)
local before = service().pid
check('the page scrolls', function() touch.on(W // 2, H * 3 // 4):move(W // 2, H // 4):off() sys.msleep(900) local s, why = webview.eval('window.scrollY') if not s then return false, 'no page: ' .. tostring(why) end local y = tonumber(s) or 0 webview.eval('window.scrollTo(0,0)') return y > 50 and y .. ' points', y end)
check('the process lives on after scrolling', function() local v = service() return v.pid == before, ('%s, then %s, last end: %s'):format(tostring(before), tostring(v.pid), tostring(v.reason)) end)
check('a field of the page asks for text', function()
  sys.msleep(300) local was = (helper 'keyboard' or {}).prompts or 0 webview.eval('n=0;document.getElementById("i").oninput=function(){n=7};1') touch.tap(120 * K, 320 * K)
  -- The dialog is there when the screen has stopped changing: 0.7 s as a rule, 1.4 s the first time after an installation, longer when the application has to be started for it.
  local t, still, last = sys.mtime(), 0 repeat sys.msleep(150) local c = screen.get_color(W * 9 // 10, H * 245 // 1000) + screen.get_color(W // 2, H * 9 // 10) * 7 if c == last and (helper 'keyboard' or {}).prompts ~= was then still = still + 1 else still = 0 end last = c until still >= 5 or sys.mtime() - t > 9000
  local k = helper 'keyboard' or {} if k.visible then webview.eval('document.activeElement.blur()') return 'keyboard' end if (k.prompts or 0) <= was then return false, 'nobody asks ' .. json.encode(k) end
  -- The answer is waited for, not assumed after a fixed time: on a phone that is busy (the first minutes after an installation) it came later than 1.2 s once in a while.
  local function dialog() return screen.get_color(W * 9 // 10, H * 245 // 1000) + screen.get_color(W // 2, H * 9 // 10) * 7 end
  -- Our windows are hidden while the question is open: a finger that comes before the dialog goes to Settings and opens a row there (run of 27 Dec 2026: Settings was on another page right after this check had failed). So: who is at the place of OK?
  local calm, top = sys.mtime() - t repeat top = (ui_element.hit_test(W * 68 // 100, H * 4235 // 10000) or {}).bundleId if top ~= 'com.apple.Preferences' then break end sys.msleep(150) until sys.mtime() - t > 9000
  local ready = ('screen calm after %d ms, %s at the place of OK after %d ms'):format(calm, tostring(top), sys.mtime() - t)
  local shown = dialog() sys.input_text('abc') sys.msleep(700) touch.tap(W * 0.68, H * 0.4235) local t2, got = sys.mtime()
  repeat sys.msleep(200) got = webview.eval('document.getElementById("i").value') until got == 'abc' or sys.mtime() - t2 > 5000
  local took, left = sys.mtime() - t2, dialog() == shown sys.dismiss_alerts()
  return got == 'abc' and ('a dialog of the system, the text arrives %d ms after OK; %s'):format(took, ready), (ready .. '; a dialog, but the field holds "%s" %d ms after OK; the dialog is %s; %s'):format(tostring(got), took, left and 'still there' or 'gone', json.encode(helper 'keyboard' or {})) end)
webview.destroy() sys.msleep(300)
check('Settings is untouched below', function() return app.front_bid() == 'com.apple.Preferences', app.front_bid() end)
say('INFO page after the web views: ' .. page())
check('message box above Settings', function() local t = sys.mtime() thread.dispatch(function() sys.msleep(1200) touch.tap(W // 2, math.floor((H / K + 20) / 2 + 40) * K) end) local b = sys.alert('XXTouch', 6, 'Check', 'OK') t = sys.mtime() - t return b == 0 and t < 4000 and t .. ' ms', ('button %s after %d ms'):format(tostring(b), t) end)
-- A dialog is a sheet 40 points below the edge: X at the top right, the first row 156 points below its edge, the button that submits 107 points below a single row.
local CLOSE, FIRST, SEND = { W - 31 * K, 62 * K }, 196 * K, 303 * K
check('switch of a dialog', function() local tapped, told thread.dispatch(function() sys.msleep(1200) touch.tap(W - 41 * K, FIRST) tapped = sys.mtime() sys.msleep(500) touch.tap(W // 2, SEND) end)
  local yes, t = dialog():set_timeout(6):add_switch('s', { default = false, callback = function(v) told = told or { v, sys.mtime() } end }):show()
  return yes == true and t.s == true and told and told[1] == true and ('told after %d ms'):format(told[2] - tapped), json.encode({ yes, t, told and told[1] or 'not told' }) end)
check('text field of a dialog', function() local k thread.dispatch(function() sys.msleep(1200) touch.tap(W * 3 // 4, FIRST) sys.msleep(1800) k = helper 'keyboard' or {} sys.dismiss_alerts() sys.msleep(900) touch.tap(table.unpack(CLOSE)) end) dialog():set_timeout(4):add_input('text', ''):show() return k and (k.visible and 'keyboard' or (k.prompts or 0) > 0 and 'dialog of the system'), json.encode(k or {}) end)
check('dialog above Settings, time out', function() local seen, why thread.dispatch(function() sys.msleep(1200) seen, why = near(W // 4, 60 * K, 0x2C3E50) end) local yes, t = dialog():set_timeout(3):add_switch('s', true):add_label('XXTouch'):show() assert(yes == false and t.s == true) return seen, why end)
check('button and submit of a dialog', function()
  local clicked = 0 local d = dialog():set_timeout(6) d:add_button('Button', function() clicked = clicked + 1 end)
  thread.dispatch(function() sys.msleep(1500) touch.tap(W // 4, FIRST) sys.msleep(600) touch.tap(W // 2, SEND) end)
  local yes = d:show() return yes == true and clicked == 1, ('submitted %s, clicks %d'):format(tostring(yes), clicked) end)
check('a finger in a dialog stops its time; X closes it', function() local t = sys.mtime() thread.dispatch(function() sys.msleep(1200) touch.tap(W // 2, 450 * K) sys.msleep(3800) touch.tap(table.unpack(CLOSE)) end) local yes, v = dialog():set_timeout(3):add_input('text', 'x'):show() t = sys.mtime() - t return yes == false and v.text == 'x' and t > 4900 and t .. ' ms', json.encode({ yes, v, t }) end)
check('page of a picker, radio, checkbox', function() local told = {} local d = dialog():set_timeout(8) d:add_picker('p', { 'a', 'b', 'c', callback = function(v) told.p = v end }, 'a') d:add_radio('r', { '1', '2', '3' }, '1') d:add_checkbox('c', { 'x', 'y', 'z', max_count = 2 }, { 'x' })
  thread.dispatch(function() sys.msleep(1200) touch.tap(W // 2, FIRST) sys.msleep(700) touch.tap(W // 2, 188 * K) sys.msleep(500) touch.tap(30 * K, 62 * K) sys.msleep(700) touch.tap(W // 2, 294 * K) sys.msleep(300) touch.tap(W - 60 * K, 400 * K) sys.msleep(300) touch.tap(W // 2, 400 * K) sys.msleep(300) touch.tap(W // 2, 516 * K) end)
  local yes, v = d:show() return yes == true and v.p == 'b' and told.p == 'b' and v.r == '2' and table.concat(v.c, ',') == 'x,z', json.encode({ yes, v, told }) end)
check('dot above Settings', function() local r for _, y in ipairs { H // 3 } do local before = screen.get_color(W // 2, y) local_pose(W // 2, y) sys.msleep(180) r = screen.get_color(W // 2, y) ~= before end return r, 'no dot in the screenshot' end)
say('INFO page after the dialogs: ' .. page())
check('toast lets touches through', function() app.quit('com.apple.Preferences') sys.msleep(700) app.run('com.apple.Preferences') sys.msleep(2000) say('INFO page after a new start: ' .. page())      -- from its start: no search field, no keyboard, at the top
  sys.toast('XXTouch') sys.msleep(300) local before = screen.image(0, H // 3, W - 1, H // 2) touch.on(W // 2, H * 2 // 3):move(W // 2, H // 3):off() sys.msleep(800) local x = before:find_image(screen.image(0, H // 3, W - 1, H // 2), 99) if x == -1 or x == nil then return true end
  -- Who has the finger? What is on top in the middle, what the process of the windows still shows, whether the same finger is heard by this process, and whether it moves the page once the toast is gone.
  local top = ui_element.hit_test(W // 2, H // 2) or {} local h = service().helper or {} sys.msleep(3000) before = screen.image(0, H // 3, W - 1, H // 2) hid_start_record(1) sys.msleep(200) touch.on(W // 2, H * 2 // 3):move(W // 2, H // 3):off() sys.msleep(1200) local _, n = hid_stop_record():gsub('touch%.', '') x = before:find_image(screen.image(0, H // 3, W - 1, H // 2), 99)
  return false, ('Settings did not scroll; %s; on top %s; windows %s; again without the toast: %d events heard, %s'):format(page(), tostring(top.bundleId), json.encode(h), n, (x == -1 or x == nil) and 'scrolled' or 'did not scroll') end)
check('async_alert', function() local a = async_alert.new('XXTouch', 0, 'test') sys.msleep(1200) local p = tostring(a) a:dismiss() sys.msleep(500) local b = a:results() return p == 'async_alert (pending)' and b == 3.0, p end)

-- input events
check('recorder sees touches and keys', function() assert(hid_start_record()) touch.tap(W // 2, 4) key.press('F11') sys.msleep(200) local s = hid_stop_record() return s:find('touch.on(', 1, true) and s:find('touch.off(', 1, true) and s:find('key.down(7,68)', 1, true) and true, s end)
check('xxtouch.hid_event', function() local n = 0 local id = thread.register_event('xxtouch.hid_event', function(v) if json.decode(v).event_name == 'touch.on' then n = n + 1 end end) touch.tap(W // 2, 4) sys.msleep(400) thread.unregister_event('xxtouch.hid_event', id) return n == 1, n end)

-- since 0.28: what the queue, the watcher and iOS make of it can only be seen on the device
local function events(f) assert(hid_start_record(1)) sys.msleep(30) f() sys.msleep(200) return hid_stop_record() end
check('twenty taps without a pause are all seen', function() local least, lost = 40 for round = 1, 5 do local a, b local text = events(function() a = sys.mtime() for i = 1, 20 do touch.on(W // 2 + i, 4 + i % 2):off() end b = sys.mtime() end) local _, n = text:gsub('touch%.o', '')
    if n < 40 then local got, first = {} for ms, kind, x in text:gmatch('RA%((%d+),touch%.(o[nf]+),1,(%d+)') do first = first or ms got[#got + 1] = kind .. x - W // 2 end lost = ('round %d, sent in %d ms, first heard at %s ms: %s'):format(round, b - a, tostring(first), table.concat(got, ' ')) end      -- the number of a tap is in its place: were the first ones lost, or some in between?
    least = math.min(least, n) end return least == 40, least .. ' of 40, ' .. tostring(lost) end)
check('a long swipe is neither a jump nor a crawl (a list scrolls and the recorder listens: slower than on an empty page)', function() app.run('com.apple.Preferences') sys.msleep(1500) local took
  for _ = 1, 3 do took = {}                                                          -- a phone that is busy just then is slower: the best of three
  for _, len in ipairs { 2, 5, 20 } do local a, ms = sys.mtime() local s = events(function() a = sys.mtime() touch.on(W // 2, H - 200):step_len(len):move(W // 2, H - 1200):off() ms = sys.mtime() - a end) local first, last for t in s:gmatch('RA%((%d+),touch') do first = first or tonumber(t) last = tonumber(t) end took[#took + 1] = math.floor(ms) took[#took + 1] = (last or 0) - (first or 0) end
  if took[2] < 1000 and took[4] < 420 and took[6] < 260 then break end sys.msleep(800) end
  return took[1] > 250 and took[2] < 1000 and took[3] > 90 and took[4] < 420 and took[5] > 20 and took[6] < 260, table.concat(took, ' ') .. ' ms (original 308-504, 131-168, 65-83)' end)
check('keys without a pause are all seen', function() local least = 72 for _ = 1, 3 do local _, n = events(function() for _ = 1, 36 do key.press(7, 0x68) end end):gsub('key%.', '') least = math.min(least, n) end return least == 72, least .. ' of 72' end)
check('fingers of one event', function()
  local s = events(function() touch.on(2, W // 2, 4) touch.on(1, W // 4, 4) touch.move(2, W // 2 + 2, 4) touch.off(1) touch.off(2) end)
  local order = s:gsub('RA%(%d+,touch%.', ''):gsub(',[^\n]*', ' '):gsub('[)\n]', '') return order == 'on hand_beginon move hand_endhand_beginmove move hand_endhand_beginoff move hand_endoff ', s end)
check('pressure and angle of a finger', function()
  local s = events(function() touch.on(1, W // 2, 4) for i = 1, 6 do touch.move(1, W // 2 + i, 4) end touch.move(1, W // 2, 4, 300, 45) touch.off(1) touch.set_mode(1) touch.on(1, W // 2, 4) touch.move(1, W // 2, 5) touch.off(1) touch.set_mode(0) end)
  local seen, kinds = {}, 0 for p, a in s:gmatch('touch%.move,1,%d+,%d+,([%d.]+),([%d.]+)') do seen[#seen + 1] = p .. '/' .. a if not seen[a] then seen[a] = true kinds = kinds + 1 end end return #seen == 8 and kinds >= 7 and seen[7]:match('^300/4[45]') and seen[8]:match('/0$') and true, table.concat(seen, ' ') end)

-- elements
check('ui_element_builtin.list_text_elements', function() local l, e = ui_element_builtin.list_text_elements() return l and #l > 3 and #l .. ' elements', e end)
check('elements have text and place', function() local n = 0 for _, e in ipairs(ui_element_builtin.list_text_elements() or {}) do if e.text and e.width and e.width > 0 and e.bundleId then n = n + 1 end end return n > 3, n end)
check('text_element_at_position', function() local l = ui_element_builtin.list_text_elements() or {} for _, e in ipairs(l) do if e.isVisible and e.text then local hit = ui_element_builtin.text_element_at_position(e.centerPoint.x // 1, e.centerPoint.y // 1) return hit and hit.text == e.text, hit and hit.text end end return false, 'no element' end)
check('text of an input method', function()
  local f, e = ui_element.find({ role = 'text_field' }) if not f then touch.on(W // 2, H // 3):move(W // 2, H * 2 // 3):off() sys.msleep(1000) f, e = ui_element.find({ role = 'text_field' }) end if not f then return false, e end
  assert(ui_element.click(f)) sys.msleep(900) assert(key.input_text('Tiếng Việt')) sys.msleep(700) local now = ui_element.find({ role = 'text_field' }) local v = now and tostring(now.value) for _ = 1, 12 do key.press('BACKSPACE') sys.msleep(20) end return v == 'Tiếng Việt', v end)

-- virtual devices: a refusal with its reason is expected until the app has com.apple.hid.manager.user-access-device
check('virtual keyboard', function() local k, e = key.connect_keyboard() if not k then return false, e end local ok, why = k:press('F11') k:disconnect() return ok, why end)
check('virtual mouse', function() local m, e = mouse.connect() if not m then return false, e end local ok, why = m:move(10, 0) m:disconnect() return ok, why end)
check('virtual gamepad', function() local g, e = gamepad.connect() if not g then return false, e end local ok, why = g:press('a') g:disconnect() return ok, why end)

local last = service()
say(('INFO process of the windows: %s, reason of the last end: %s, kinds without it: %s, launched: %s'):format(tostring(last.pid), tostring(last.reason), json.encode(last.off or {}), tostring(helper 'launched')))
say('INFO this process has to be gone after the app was closed')
key.press('HOMEBUTTON') sys.msleep(800)
check('letters typed into an open input_box', function() thread.dispatch(function() sys.msleep(1200) key.send_text('Ab1') sys.msleep(800) key.press('RETURN') end) local s, b = sys.input_box('t', 'input_check: "xAb1" has to appear in the field', 'h', 'x', 'OK', 'No', 8) return s == 'xAb1' and b == 0, tostring(s) .. ' ' .. tostring(b) end)
webview.show { html = '<body style="background:#D000D0">', x = 0, y = 0, width = 120, height = 120 * K } sys.msleep(700)            -- left open on purpose: the end of the script has to take it away
say(('== %d passed, %d failed'):format(passed, failed)) file.writes(XXT_HOME_PATH .. '/log/input_check.txt', table.concat(lines, '\n') .. '\n')
