-- Elements of applications (ui_element), text typed above another application, and four small things of the same round, on the phone in our own app. Prints "PASS name" or "FAIL name: why". About 60 seconds;
-- do not touch the screen meanwhile. Uses the Settings app: scrolls, types into its search field and deletes that again. Changes no setting; ends on the home screen. Report: log/ax_check.txt, written after every line.
local lines, passed, failed = {}, 0, 0
local function say(s) lines[#lines + 1] = s print(s) file.writes(XXT_HOME_PATH .. '/log/ax_check.txt', table.concat(lines, '\n') .. '\n') end
local function check(name, f) local t = sys.mtime() local ok, v, why = pcall(f) if ok and v then passed = passed + 1 say('PASS ' .. name .. (type(v) == 'string' and ' (' .. v .. ')' or '')) else failed = failed + 1 say('FAIL ' .. name .. ': ' .. tostring(not ok and v or why or v) .. (' [%d ms]'):format(sys.mtime() - t)) end end
local W, H = screen.size() local K = screen.scale_factor() local B, U = ui_element_builtin, require 'ui_element'
local ffi, objc = require 'ffi', require 'objc'
pcall(ffi.cdef, 'void *dlopen(const char *path, int mode);') pcall(ffi.cdef, 'int _AXSApplicationAccessibilityEnabled(void);') pcall(ffi.cdef, 'int _AXSAutomationEnabled(void);') ffi.C.dlopen('/usr/lib/libAccessibility.dylib', 1)
local function switches() return ('application %d, automation %d'):format(ffi.tonumber(ffi.C._AXSApplicationAccessibilityEnabled()) % 256, ffi.tonumber(ffi.C._AXSAutomationEnabled()) % 256) end
local before = switches() say('INFO switches before: ' .. before)
local function median(n, f) local t = {} for i = 1, n do local a = sys.mtime() f() t[i] = sys.mtime() - a end table.sort(t) return t[n // 2 + 1] end

app.quit('com.apple.Preferences') sys.msleep(500) app.run('com.apple.Preferences') sys.msleep(2500)                       -- it keeps its search field open otherwise
local list
check('list of Settings', function() local e, why list, e, why = B.list_text_elements() return list and #list > 3 and #list .. ' elements', tostring(e) .. ' / ' .. tostring(why) end) list = list or {}
check('list in less than 300 ms', function() local t = median(5, function() B.list_text_elements() end) return t < 300 and t .. ' ms', t .. ' ms' end)
check('text, place, application of every element', function() local n = 0 for _, e in ipairs(list) do if e.width and e.width >= 0 and e.centerPoint and e.bundleId == 'com.apple.Preferences' and math.type(e.traits) == 'integer' and e.isVisible ~= nil and e.windowContextId then n = n + 1 end end return n == #list and n > 0, n .. ' of ' .. #list end)
check('element at a point', function() local bad = {} for i, e in ipairs(list) do local c = e.centerPoint if e.isVisible and e.text and c.y < H then local hit, why = B.text_element_at_position(c.x // 1, c.y // 1) if not hit or hit.text ~= e.text then bad[#bad + 1] = i .. ' ' .. tostring(why) end end end return #bad == 0 and #list > 0, table.concat(bad, ', ') end)
check('time of an element at a point', function() local t = median(9, function() B.text_element_at_position(W // 2, H // 2) end) return t < 60 and t .. ' ms', t .. ' ms' end)
check('element at a point of an application by pid', function() local c = assert(list[1]).centerPoint local hit, why = B.text_element_at_position(c.x // 1, c.y // 1, app.front_pid()) return hit and hit.text == list[1].text, why end)
check('nothing at a negative point', function() local e, why = B.text_element_at_position(-1, -1) return e == nil and why == 'cannot get ui element at position', why end)
check('hit state', function() local l = assert(U.list_text_elements({ include_hit_state = true })) local n = 0 for _, e in ipairs(l) do if e.canHit then n = n + 1 end if e.hitVerified == nil or not e.hitTestPoint or not e.hitTestPointLogical then return false, 'fields' end end return n > #l // 2 and n .. ' of ' .. #l, n end)
check('left out: visibility, map', function() local l = assert(U.list_text_elements({ exclude_visibility = true, exclude_map = true })) return l[1].isVisible == nil and l[1].isMap == nil and #l >= #list - 1 end)
check('max_elements and max_level', function() local a, b = U.snapshot({ max_elements = 2 }), U.snapshot({ max_level = 2 }) return a and a.count == 2 and b and b.count > 3, a and a.count end)
check('points of a grid', function() local t = sys.mtime() local l, e, why = U.list_text_elements({ hit_test = true, hit_test_spacing = 60 }) return l and #l > 3 and ('%d elements, %d ms'):format(#l, sys.mtime() - t), tostring(e) .. ' ' .. tostring(why) end)
check('a switch has a state', function() local e, why = U.find({ role = 'switch' }) return e and e.checked ~= nil, why or 'no state' end)      -- only read: it may be the airplane mode
check('scroll', function() local function first() local l = B.list_text_elements() return l and tostring(l[#l].text) .. l[#l].y end local a = first() assert(U.scroll('down')) sys.msleep(900) local b = first() assert(U.scroll('top')) sys.msleep(900) return a ~= b, 'the page did not move' end)

local function field() return U.find({ role = 'text_field', index = 1 }) end
local function value() local e = field() return e and tostring(e.value) end
check('text field found', function() local f, e = field() if not f then touch.on(W // 2, H // 3):move(W // 2, H * 2 // 3):off() sys.msleep(1000) f, e = field() end return f ~= nil, e end)
local empty = value()
check('ui_element.input_text', function() local ok, e = U.input_text(assert(field()), 'Tiếng Việt') if not ok then return false, e end sys.msleep(700) local v = value() return v == 'Tiếng Việt', v end)
check('ui_element.set_text', function() local ok, e = U.set_text(assert(field()), 'xin chào 你好') if not ok then return false, e end sys.msleep(700) local v = value() return v == 'xin chào 你好', v end)
check('ui_element.clear_text', function() local ok, e = U.clear_text(assert(field())) if not ok then return false, e end sys.msleep(700) local v = value() return v == empty, v end)
check('key.input_text', function() assert(key.input_text('Đường 1')) sys.msleep(700) local v = value() for _ = 1, 8 do key.press('BACKSPACE') sys.msleep(30) end return v == 'Đường 1', v end)
do local plain = true for uti in json.encode(pasteboard.types() or {}):gmatch('"([^"]+)"') do if not uti:find('text') then plain = false end end                                -- the pasteboard is used: keep what the user has there
  if not plain then say('INFO sys.input_text: skipped, the pasteboard holds more than text') else local old = clipboard.get()
    check('sys.input_text above another application', function() local _, e = sys.input_text('Nhập chữ') if e then return false, e end sys.msleep(900) local v = value() return v == 'Nhập chữ', v end)
    if old and old ~= '' then clipboard.set(old) else clipboard.clear() end end end
for _ = 1, 12 do key.press('BACKSPACE') sys.msleep(30) end

key.press('HOMEBUTTON') sys.msleep(1500)
check('home screen', function() local l, e, why = B.list_text_elements() local twins, seen = 0, {} for _, x in ipairs(l or {}) do local k = tostring(x.text) .. x.x .. ' ' .. x.y .. ' ' .. x.width if seen[k] then twins = twins + 1 end seen[k] = true end return l and #l > 3 and twins == 0 and #l .. ' elements', ('%s %s, twins %d'):format(tostring(e), tostring(why), twins) end)
check('home screen in less than 500 ms', function() local t = median(3, function() B.list_text_elements() end) return t < 500 and t .. ' ms', t .. ' ms' end)

check('app.idfv', function() local a, b = app.idfv(app.bid()), app.idfv('com.apple.Preferences') return type(a) == 'string' and #a == 36 and type(b) == 'string' and #b == 36, tostring(a and #a) .. ' ' .. tostring(b and #b) end)
check('app.data_path of Settings', function() local p = app.data_path('com.apple.Preferences') return p == '/var/mobile', p end)
check('app.data_path of nothing', function() return app.data_path('com.none.none') == nil end)
check('objc_choose', function() local C = objc.newclass('XTAxCheck' .. sys.tick(), 'NSObject', {}) local o = C:alloc():init() local n = #objc_choose(objc.classname(C)) return n == 1 and o ~= nil, n end)
check('message server', function() local c = 'com.xtouchpr.ax-check' local h <close> = setmetatable({}, { __close = function(t) t[1]:release() end }) h[1] = cpdistributed_messaging_center_register_callback(c, 'ask', function(_, t) return { answer = (t.n or 0) + 1 } end) local ok, e = cpdistributed_messaging_center_run_server(c) if not ok then return false, e end
  local r = cpdistributed_messaging_center_send_message_and_receive_reply(c, 'ask', { n = 41 }) cpdistributed_messaging_center_stop_server(c) return r and r.answer == 42, r and r.answer or 'no reply' end)

-- Where application accessibility was off, the engine has turned it on for this script and gives it back when the script ends (iOS/CompatElements.c): seen again as 0 by the next script.
check('switches as before', function() local now = switches() return now == before or now == before:gsub('application 0', 'application 1'), now end)
-- Our own windows are read with UIKit instead of AXRuntime. Last: if the output ends after the next line, that is what failed.
say('INFO now our own application')
app.run(app.bid()) sys.msleep(1500)
check('elements of our own application', function() local l, e, why = U.list_text_elements({ pid = sys.getpid() }) return l and #l > 0 and #l .. ' elements', tostring(e) .. ' / ' .. tostring(why) end)
check('element at a point of our own application', function() local e, why, more = U.text_element_at_position(W // 2, H // 8) return e ~= nil or why == 'cannot get ui element at position', tostring(why) .. ' ' .. tostring(more) end)
key.press('HOMEBUTTON') sys.msleep(800)
say(('== %d passed, %d failed'):format(passed, failed))
