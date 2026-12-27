-- The box of sys.input_box and the card of dialog() on a phone of 750 x 1334 pixels, with XtouchPR open behind Settings. About 90 seconds; do not touch the screen meanwhile. Never in the original:
-- sys.input_box with a timeout hangs it. The windows are not among the elements of the application in front, so places are fixed and colours are read. Prints "PASS name", "FAIL name: got  want".
local W, H = screen.size() if not XTOUCHPR_VERSION or W ~= 750 or H ~= 1334 then print('SKIP: only XtouchPR on 750 x 1334') return end
app.run('com.apple.Preferences') sys.msleep(1500)
local function ck(n, got, want) print((got == want and 'PASS ' or 'FAIL ') .. n .. (got == want and '' or ': ' .. tostring(got) .. '  want ' .. tostring(want))) end
local function with(ms, f, g) thread.dispatch(function() pcall(function() sys.msleep(ms) f() end) end) local r = table.pack(g()) sys.msleep(1300) for i = 1, r.n do r[i] = tostring(r[i]) end return table.concat(r, '|') end
local function box(given, s) return function() return sys.input_box('cb box', 'cb text', 'cb hint', given, 'cb 0', 'cb 1', s or 9) end end
local first, second = function() touch.tap(510, 576) end, function() touch.tap(240, 576) end      -- where iOS puts them above its keyboard
ck('default button gives the text that was there', with(2500, first, box 'cb given'), 'cb given|0') ck('second button', with(2500, second, box 'cb given'), 'cb given|1')
ck('letters of a script', with(2500, function() key.send_text('Ab1') sys.msleep(900) first() end, box 'x'), 'xAb1|0') ck('letters and RETURN', with(2500, function() key.send_text('Zz') sys.msleep(900) key.press('RETURN') end, box ''), 'Zz|0')
ck('the keyboard is there without a touch', #with(2500, function() touch.tap(76, 960) sys.msleep(700) first() end, box 'm'), 4) ck('time over', with(100, function() end, box('cb given', 2)), '|3')
-- the card: pulled by the bar (110) or the large title (200)
local home local function bar() return screen.get_color(20, 95) end
local function go(title, want, f) local gone = false local d = dialog():set_title(title):set_close_title('cb close'):set_submit_title('cb send'):set_timeout(12) d:add_label('cb first') for i = 1, 25 do d:add_label('row ' .. i) end
  thread.dispatch(function() pcall(function() sys.msleep(1800) home = home or bar() f() sys.msleep(1200) ck(title, gone and 'closed' or 'open', want) if not gone then touch.tap(653, 125) end end) end)
  local a, b = d:show() gone = true ck(title .. ', answer', tostring(a) .. type(b), 'falsetable') sys.msleep(1500) end
local function drag(y0, way, n, ms, rest) touch.on(1, 300, y0) sys.msleep(30) for i = 1, n do touch.move(1, 300, y0 + way * i // n) sys.msleep(ms) end sys.msleep(rest or 0) end
for name, y in pairs { bar = 110, title = 200 } do
  go('cb ' .. name .. ' 300', 'open', function() drag(y, 300, 20, 16, 300) ck(name .. ': the card follows', bar() ~= home, true) touch.off(1) sys.msleep(900) ck(name .. ': it springs back', bar() == home, true) end)
  go('cb ' .. name .. ' 640', 'open', function() drag(y, 640, 24, 16, 300) touch.off(1) end) go('cb ' .. name .. ' 720', 'closed', function() drag(y, 720, 24, 16, 300) touch.off(1) end)
  go('cb ' .. name .. ' flick', 'open', function() drag(y, 400, 6, 16) touch.off(1) end)
end
go('cb page', 'open', function() drag(700, 500, 20, 16, 300) ck('page: the card stays', bar() == home, true) touch.off(1) end)
for name, y in pairs { page = 1100, title = 230 } do go('cb up ' .. name, 'open', function() local a = screen.get_color(20, 200) drag(y, name == 'page' and -600 or -140, 20, 16, 100) touch.off(1) sys.msleep(700) ck('up from the ' .. name .. ' scrolls', screen.get_color(20, 200) ~= a and bar() == home, true) end) end
go('cb x', 'closed', function() touch.tap(653, 125) end) key.press('HOMEBUTTON')
