-- The box of sys.input_box and the card of dialog() on the phone, in XtouchPR ONLY: never in the original, which hangs on sys.input_box with a timeout and on repeated scans of the elements.
-- Prints "PASS name", "FAIL name: why", "INFO ...". Every window is titled "cb ..." and closes by itself. Settings lies below; nothing is changed. About 80 seconds; do not touch the screen meanwhile.
-- Run it twice: with XtouchPR open behind Settings, and with XtouchPR closed (from the PC, through Web Control), where the box is drawn as before and only the check of the keyboard may fail. Pictures: log/cb_*.png.
if not XTOUCHPR_VERSION then print('FAIL this test is for XtouchPR only') return end
local W, H = screen.size() local K = screen.scale_factor()
local passed, failed = 0, 0
local function check(name, ok, why) if ok then passed = passed + 1 print('PASS ' .. name .. (why and ' (' .. tostring(why) .. ')' or '')) else failed = failed + 1 print('FAIL ' .. name .. ': ' .. tostring(why)) end end
local function picture(name) pcall(function() screen.image():save_to_png_file(XXT_HOME_PATH .. '/log/cb_' .. name .. '.png') end) end
local function find(text) for _, e in ipairs(ui_element_builtin.list_text_elements() or {}) do if (e.text == text or e.value == text) and e.centerPoint then return e.centerPoint.x, e.centerPoint.y end end end
local function wait(text, ms) local t = sys.mtime() repeat local x, y = find(text) if x then return x, y, sys.mtime() - t end sys.msleep(100) until sys.mtime() - t > (ms or 9000) end
local function low() local t = {} for i = 1, 12 do for j = 0, 3 do t[#t + 1] = screen.get_color(W * i // 13, H * (80 + 5 * j) // 100) end end return t end
local function changed(a, b) local n = 0 for i, c in ipairs(a) do for s = 0, 16, 8 do if math.abs((c >> s & 255) - (b[i] >> s & 255)) > 24 then n = n + 1 break end end end return n * 100 // #a end
-- Runs f beside the window that `open` shows. An error in f must not leave the window without its end.
local function beside(f, open) local over, bad thread.dispatch(function() local ok, e = pcall(f) if not ok then bad = e end over = true end) local r = table.pack(open()) local t = sys.mtime() while not over and sys.mtime() - t < 15000 do sys.msleep(50) end if bad then check('steps beside the window', false, bad) end return table.unpack(r, 1, r.n) end

app.run('com.apple.Preferences') sys.msleep(1500)

-- ---------- sys.input_box ----------
-- With the keyboard the lower part of the display is another picture than under a box without a field.
local bare, typing
beside(function() assert(wait('cb no field'), 'the box did not come') sys.msleep(700) bare = low() end, function() return sys.alert('cb text', 4, 'cb no field', 'cb 0') end)
sys.msleep(700)
local x0, x1, field, came
local text, button = beside(function()
  local x, y, ms = wait('cb box') assert(x, 'the box did not come') came = ms sys.msleep(1000) typing = low() picture('input') field = find('cb given')
  local y0 x0, y0 = find('cb 0') x1 = find('cb 1') assert(x0, 'no button "cb 0"') touch.tap(x0, y0)
end, function() return sys.input_box('cb box', 'cb text', 'cb hint', 'cb given', 'cb 0', 'cb 1', 15) end)
print('INFO box seen after ' .. tostring(came) .. ' ms')
local part = bare and typing and changed(bare, typing) or -1
check('the keyboard is open without a touch', part >= 50, part .. ' % of the lower part is another picture')
check('the given text stands in the field', field ~= nil, field and 'seen' or 'not found among the elements, see cb_input.png')
check('text and number of the default button', text == 'cb given' and button == 0, tostring(text) .. ' ' .. tostring(button))
check('the default button is at the right', x0 and x1 and x0 > x1, tostring(x1) .. ' ' .. tostring(x0))
sys.msleep(700)
local a, b, n = beside(function() assert(wait('cb two'), 'the box did not come') sys.msleep(800) picture('two') local x, y = find('cb 2') assert(x, 'no button "cb 2"') touch.tap(x, y) end,
  function() return sys.input_box('cb two', 'cb text', { 'cb h1', 'cb h2' }, { 'one', 'two' }, 'cb 0', 'cb 1', 'cb 2', 15) end)
check('two fields, third button', a == 'one' and b == 'two' and n == 2, ('%s %s %s'):format(a, b, n))
sys.msleep(700)
local t = sys.mtime() local s, late = sys.input_box('cb time', 'cb text', 'cb hint', 'cb given', 'cb 0', 'cb 1', 3) t = sys.mtime() - t
check('time over: no text and 3', s == '' and late == 3 and t >= 2900 and t < 13000, ('"%s" %s after %d ms'):format(s, late, t))
sys.msleep(700)
do
  local typed, pressed = beside(function() assert(wait('cb keys'), 'the box did not come') sys.msleep(800) key.send_text('Ab1') sys.msleep(900) picture('keys') local seen = find('xAb1') print('INFO typed letters are ' .. (seen and '' or 'NOT ') .. 'seen in the field') key.press('RETURN') end,
    function() return sys.input_box('cb keys', 'cb text', 'cb hint', 'x', 'cb 0', 'cb 1', 15) end)
  check('letters of a script and RETURN', typed == 'xAb1' and pressed == 0, tostring(typed) .. ' ' .. tostring(pressed))
end

-- ---------- dialog(): the card and the finger ----------
sys.msleep(700)
-- The finger goes from (x, y) by `way` in steps and rests; `there` runs while it is down.
local function drag(x, y, way, there) touch.on(1, x, y) sys.msleep(40) for i = 1, 20 do touch.move(1, x, y + way * i // 20) sys.msleep(16) end sys.msleep(250) local r = table.pack(pcall(there)) touch.off(1) sys.msleep(900) assert(r[1], r[2]) return table.unpack(r, 2, r.n) end
local function card() local _, y = find('cb close') return y end
local function near(a, b, far) return a and b and math.abs(a - b) <= far end
local function dialog_of(title) return dialog():set_title(title):set_close_title('cb close'):set_submit_title('cb send'):set_timeout(20) end
local function close() local x, y = find('cb close') if x then touch.tap(x, y) end end

local d = dialog_of('cb drag') d:add_label('cb first') d:add_range('cb range', { 0, 100, 1 }, 50) for i = 1, 30 do d:add_label('cb row ' .. i) end
local gone = false
beside(function()
  local _, first = wait('cb first') assert(first, 'the dialog did not come') sys.msleep(700) local x = W // 2 local home = card() assert(home, 'no close button among the elements')
  local way = H * 30 // 100
  local at = drag(x, home, way, function() picture('drag') return card() end)
  check('the card follows a finger on its bar', near(at, home + way, 25 * K), ('%s, expected %s'):format(at, home + way))
  if gone or not card() then check('it springs back', false, 'the dialog is closed') return end
  check('it springs back', near(card(), home, 2 * K), ('%s, was %s'):format(card(), home))
  local rows at, rows = drag(x, first, way, function() local _, y = find('cb first') return card(), y end) check('a finger on the page does not move the card, the page bounces', near(at, home, 2 * K) and rows and rows > first + 20 * K, ('bar %s, was %s, first row %s -> %s'):format(at, home, first, rows))
  local _, before = find('cb first') local bar, after = drag(x, H * 80 // 100, -way, function() local _, y = find('cb first') return card(), y end)
  check('a finger that goes up scrolls the page', near(bar, home, 2 * K) and not near(before, after, 60 * K), ('bar %s, first row %s -> %s'):format(bar, before, after))
  bar = drag(x, H * 50 // 100, 60 * K, card) check('a page that is scrolled goes back', near(bar, home, 2 * K), ('bar %s, was %s'):format(bar, home))
  close()
end, function() local r = table.pack(d:show()) gone = true return table.unpack(r, 1, r.n) end)
sys.msleep(700)

local e, dates = dialog_of('cb wheels'), nil gone = false e:add_datetime('cb wheel', { mode = 'interval', callback = function(v) dates = v end })
beside(function()
  assert(wait('cb close'), 'the dialog did not come') sys.msleep(900) local home = card() picture('wheels') local _, y = find('cb send') assert(y, 'no send button')
  local bar = drag(W // 2 + 30 * K, y - 170 * K, 90 * K, card) check('wheels keep their drag', near(bar, home, 2 * K), ('bar %s, was %s, value %s'):format(bar, home, tostring(dates))) close()
end, function() return e:show() end)
sys.msleep(700)

-- Way of the finger in parts of the card's height, steps, pause between them; as measured on the original: more than half closes with false, speed does not matter.
for _, c in ipairs { { 'just below half', 46, 20, 16, false }, { 'just beyond half', 58, 20, 16, true }, { 'a long way', 85, 20, 16, true }, { 'a quick flick', 40, 6, 8, false } } do
  local title, part, steps, pause, closes = table.unpack(c) local e, before = dialog_of('cb pull'):add_label('cb first'):add_input('cb text', 'cb kept') gone = false local open, bar, took
  local yes, v = beside(function()
    assert(wait('cb first'), 'the dialog did not come') sys.msleep(900) before = card() assert(before, 'no close button among the elements') local way = (H - before + 22 * K) * part // 100
    touch.on(1, W // 2, before) sys.msleep(40) for i = 1, steps do touch.move(1, W // 2, before + way * i // steps) sys.msleep(pause) end if pause > 8 then sys.msleep(250) end local t = sys.mtime() touch.off(1)
    repeat sys.msleep(20) until gone or sys.mtime() - t > 1200 took = sys.mtime() - t open = not gone if open then bar = card() close() end
  end, function() local a, b = e:show() gone = true return a, b end)
  check(title .. (closes and ' closes' or ' springs back'), open == not closes and yes == false and type(v) == 'table' and v['cb text'] == 'cb kept' and (closes or near(bar, before, 2 * K)), ('%s after %s ms, show() %s, bar %s, was %s'):format(open and 'open' or 'closed', took, tostring(yes), tostring(bar), tostring(before))) sys.msleep(700)
end
key.press('HOMEBUTTON')
print(('== %d passed, %d failed'):format(passed, failed))
