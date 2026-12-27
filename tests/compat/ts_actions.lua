-- Functions of ts.lua that act on the device, against recording stand-ins. Not compared with the original: helpdoc.touchsprite.com and the assumptions named here.
local said = {}
local function note(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end said[#said + 1] = table.concat(t, ' ') end
local function told() local s = table.concat(said, '; ') said = {} return s end
local function eq(a, b) if a ~= b then error(('got  %s\nwant %s'):format(tostring(a), tostring(b)), 2) end end
local function record(t, name, ...) local answer = table.pack(...) t[name] = function(...) note(name, ...) return table.unpack(answer, 1, answer.n) end end
local sleep = sys.msleep function sys.msleep() end

assert(tap == touch.tap and touchDown == touch.old_down and touchMove == touch.old_move and touchUp == touch.old_up) getOSType()      -- the functions take the place of their forwarders
-- touch: places and order as recorded on the original on 24 Dec 2026
local serial, naps = 0, {} function sys.msleep(ms) naps[#naps + 1] = ms end
local function slept() local t = table.concat(naps, ' ') naps = {} return t end
local function n(v) return v == math.floor(v) and ('%d'):format(v) or ('%.2f'):format(v) end
function touch.on(a, b, c)
  if c then note('on', a, n(b), n(c)) return a end
  serial = serial + 1 local t = { _id = serial, _x = a, _y = b } note('on', serial, n(a), n(b))
  function t:step_len(len) self.len = len return self end
  function t:move(x, y) note('way', self._id, n(x), n(y), self.len) self._x, self._y = x, y return self end function t:off() note('off', self._id, n(self._x), n(self._y)) return self end return t
end
function touch.move(id, x, y) note('move', id, n(x), n(y)) return id end function touch.up(id, x, y) note('up', id, x, y) return id end
local real = touch.tap function touch.tap(...) if not tonumber((...)) then return real(...) end note('tap', ...) return nil end
for f, name in pairs { [touchDown] = 'touch.down', [touchMove] = 'touch.move', [tap] = 'touch.tap' } do local ok, e = pcall(f) assert(not ok and e == "bad argument #1(x) to '" .. name .. "' (number expected, got no value)", e) end
for _, f in ipairs { moveTo, randomTap, moveTowards, moveZoomIn, moveZoomOut } do
  local function why(...) local ok, e = pcall(f, ...) assert(not ok) return e end
  eq(why(), "bad argument #1 to '?' (number expected, got no value)") eq(why({}, 2), "bad argument #1 to '?' (number expected, got table)")
  if f ~= randomTap then eq(why(1, 2, 3), "bad argument #4 to '?' (number expected, got no value)") eq(why(1, 2, 3, 4, {}), "bad argument #5 to '?' (opt.number expected, got table)") end
end
told() slept()
for _ = 1, 40 do randomTap(100, 200, 10, '1.png', 1, 90) local x, y = told():match('^tap (%d+) (%d+)$') assert(math.abs(x - 100) <= 10 and math.abs(y - 200) <= 10) end
local id = function() return tostring(serial) end
moveTo(100, 100, 300, 100) eq(told(), ('on # 100 100; way # 300 100 1; off # 300 100'):gsub('#', id)) moveTo(100, 100, 300, 100, 20, 70) eq(told(), ('on # 100 100; way # 300 100 20; off # 300 100'):gsub('#', id)) eq(slept(), '')
moveTowards(200, 300, 0, 60) eq(told(), ('on # 200 300; way # 260 300 5; off # 260 300'):gsub('#', id)) moveTowards(200, 300, 90, 100, 10) eq(told(), ('on # 200 300; way # 155.19 210.60 10; off # 155.19 210.60'):gsub('#', id))      -- 90 radians
moveZoomIn(200, 300, 400, 300, 20) local z = told() local a, b = serial - 1, serial
assert(z:find(('on %d 300 300; on %d 300 300; move %d 280 300; move %d 320 300; move %d 280 300; move %d 340 300;'):format(a, b, a, b, a, b), 1, true) and z:find(('move %d 500 300; off %d 280 300; off %d 500 300'):format(b, a, b), 1, true), z) eq(slept(), ('10 '):rep(10):sub(1, -2))
moveZoomIn(300, 300, 300, 500, 20) z = told() a, b = serial - 1, serial assert(z:find(('move %d 300 280; move %d 300 520; off %d 300 280; off %d 300 520'):format(a, b, a, b), 1, true), z) eq(#slept(), 17)
moveZoomIn(200, 300, 400, 500, 20) eq(select(2, slept():gsub('10', '')), 9) moveZoomIn(200, 300, 360, 420, 20) eq(select(2, slept():gsub('10', '')), 7) moveZoomIn(200, 300, 220, 300, -5) eq(select(2, slept():gsub('10', '')), 20) moveZoomIn(200, 300, 220, 300, 2.5) eq(select(2, slept():gsub('10', '')), 8) told()
moveZoomOut(200, 300, 360, 420, 20) z = told() a, b = serial - 1, serial assert(z:find(('on %d 200 300; on %d 360 420; move %d 216 312; move %d 344 408;'):format(a, b, a, b), 1, true) and z:find(('off %d 280 360; off %d 280 360'):format(a, b), 1, true), z) eq(select(2, slept():gsub('10', '')), 5)
for d, steps in pairs { [47] = 4, [20] = 2, [0] = 1 } do moveZoomOut(200, 300, 200 + d, 300) eq(select(2, slept():gsub('10', '')), steps) end moveZoomOut(200, 300, 390, 300, 20) eq(select(2, slept():gsub('10', '')), 4) moveZoomOut(200, 300, 260, 300, 100) eq(select(2, slept():gsub('10', '')), 1) told()
-- objects of pos
local p = pos(200, 300) p:click() eq(slept(), '30') p:click(80, 90) eq(slept(), '80') p:dbclick() eq(slept(), '30 100 30') p:double_click(80, 200, 300) eq(slept(), '80 200 80') told()
p:touch_move_to(pos(230, 340), 10, 50) z = told() eq(slept(), '100 100 100 100 100 50') eq(select(2, z:gsub('move', '')), 10) assert(z:find('move %d+ 206 308;') and z:find('move %d+ 226 336; move %d+ 227 337; move %d+ 228 338; move %d+ 229 339; move %d+ 230 340; off %d+ 230 340$'), z)
p:touch_move_to(230, 340) eq(select(2, told():gsub('move', '')), 50) eq(slept(), '100 100 100 100 100 500') p:touchMoveTo(230, 340, 10, 50, 60) eq(slept(), '60 60 60 60 60 100 100 100 100 100 50') told()
for f, e in pairs { [function() p:touch_move_to() end] = "bad argument #1 to 'touch_move_to' (number expected, got no value)", [function() p:touch_move_to(1) end] = "bad argument #2 to 'touch_move_to' (number expected, got no value)", [function() p:click({}) end] = "bad argument #1 to 'click' (number expected, got table)", [function() p:dbclick('x') end] = "bad argument #1 to 'dbclick' (number expected, got string)" } do
  local ok, got = pcall(f) assert(not ok and got:find(e, 1, true) and got ~= e, got)                              -- with the line of the script in front
end
for want, a in pairs { ['211 315; 223 331; 235 347; 225 335; 226 336; 227 337; 228 338; 229 339'] = { 229, 339, 20 }, ['195 295; 196 296; 197 297; 198 298; 199 299'] = { 199, 299, 1 }, ['205 299; 206 295; 207 296; 208 297; 209 298; 210 299'] = { 210, 299, 6 } } do      -- how the way ends, as recorded
  pos(199, 299):touch_move_to(a[1], a[2], a[3], 10) local l = {} for x, y in told():gmatch('move %d+ ([%d.]+) ([%d.]+)') do l[#l + 1] = x // 1 | 0 l[#l] = l[#l] .. ' ' .. (y // 1 | 0) end eq(table.concat(l, '; '), want)
end slept()
local x, why = catchTouchPoint() assert(x == nil and type(why) == 'string')
local on = touch.on function touch.on() error('no HID', 0) end a, b = moveTo(1, 1, 2, 2) assert(a == nil and b == 'no HID') a, b = moveZoomIn(1, 1, 9, 9) assert(a == nil and b == 'no HID') touch.on = on

-- screen: orientation, scale, pictures
local frame = image.new(750, 1334) frame:set_color(500, 600, 0xff0000) frame:set_color(20, 30, 0x00ff00)
local kept, keeps = false, 0 function screen.keep(v) kept = v ~= false keeps = keeps + (kept and 1 or 0) return true end function screen.is_keeped() return kept end
function screen.get_color(p, q) return (frame:get_color(p, q)) & 0xffffff end function screen.find_color(...) return frame:find_color(...) end
function screen.image(l, t, r, d) if l then note('image', l, t, r, d) return frame:crop(l, t, r, d) end return frame:copy() end
record(screen, 'init') init(1) init('0', 2) init('com.app', 0) rotateScreen(90) rotateScreen(-90) rotateScreen(180) rotateScreen(0) rotateScreen(3) eq(told(), 'init 1; init 2; init 0; init 1; init 2; init 3; init 0; init 0')
assert(not pcall(init) and not pcall(init, 'a'))
-- setScreenScale is screen.set_scale; pos and its lists stay places of the screen itself
for a, e in pairs { [{ 5 }] = '#1 .*boolean expected, got integer', [{ true }] = '#2 .*integer expected, got no value', [{ true, 'x', 5 }] = '#2 .*integer expected, got string', [{ true, 5, {} }] = '#3 .*integer expected, got table' } do local ok, why = pcall(setScreenScale, table.unpack(a)) assert(not ok and why:find(e), why) end setScreenScale(true, 0, 5) eq(getColor(500, 600), 0xff0000)
keeps = 0 assert(multiColTap({ { 500, 600, 0xff0000 }, { 20, 30, 0x00ff00 } }) == true) eq(told(), 'tap 20 30') assert(multiColTap({ { 500, 600, 0 } }, 95, 0) == false) eq(told(), '')
assert(isColor(500, 600, 0xff0000) and not kept and multiColor({ { 500, 600, 0xff0000 } }) and not kept and keeps == 3)      -- several pixels: one picture, given back afterwards
do local x, y = findMultiColorInRegionFuzzyByTable(0xff0000) eq(x .. ' ' .. y, '500 600') x, y = findMultiColorInRegionFuzzyByTable(5) eq(x .. ' ' .. y, '-1 -1') end
do local real = device.is_vpn_on function device.is_vpn_on() return false, '' end local v = getVPNStatus() eq(v.active, false) eq(v.status, '') function device.is_vpn_on() return true, 'Connected' end v = getVPNStatus() eq(v.active, true) eq(v.status, 'Connected') device.is_vpn_on = real end
keepScreen(true) multiColor({ { 500, 600, 0xff0000 } }) assert(kept) keepScreen(false)
-- every point inside the region, also when only one place is left
eq(table.concat({ findMultiColorInRegionFuzzy(0xff0000, '0|0|0xff0000', 100, 500, 600, 500, 600) }, ','), '500,600')
eq(table.concat({ findMultiColorInRegionFuzzy(0, '10|10|0x000000', 100, 0, 0, 10, 10) }, ','), '0,0') eq(table.concat({ findMultiColorInRegionFuzzy(0, '10|10|0x000000', 100, 0, 0, 9, 10) }, ','), '-1,-1')
eq(#findMultiColorInRegionFuzzyExt(0, '10|10|0x000000', 100, 0, 0, 10, 10), 1) eq(#findMultiColorInRegionFuzzyExt(0, '10|10|0x000000', 100, 0, 0, 9, 9), 0)

local saved, loaded, picture = {}, {}, screen.image
local shot = { destroy = function() end, save_to_png_file = function(_, p) saved[#saved + 1] = p return true end, save_to_jpeg_file = function(_, p, q) saved[#saved + 1] = p .. '@' .. q return true end, save_to_album = function() saved[#saved + 1] = 'album' return true end }
function screen.image(...) if ... then note('image', ...) end return shot end
eq(select('#', snapshot('a.png', 1, 2, 3, 4)), 0) snapshot('/x/b.jpg', 0, 0, 9, 9, 0.5) snapshotScreen('/x/c.png') snapshotRegion('/x/d.png', 1, 1, 2, 2) snapAndSave(5, 6, 7) snapAndSave(5, 6, 7, 8)
eq(table.concat(saved, ' '), XXT_RES_PATH .. '/a.png /x/b.jpg /x/c.png /x/d.png album album') eq(told(), 'image 1 2 3 4; image 0 0 9 9; image 1 1 2 2; image 5 6 7 8') screen.image = picture
local load_file = image.load_file function image.load_file(p) loaded[#loaded + 1] = p if p:find('none') then return nil end local pic = image.new(2, 1) pic:set_color(0, 0, 0xabcdef) return pic end
function screen.find_image(pic, o, ...) note('find', type(o) == 'table' and ('mask%06x%06x'):format(o.mask:get_color(0, 0), o.mask:get_color(1, 0)) or o, ...) if #loaded % 2 == 0 then return 7, 8 end return -1, -1 end
eq(table.concat({ findImage('a.png') }, ','), '-1,-1') eq(table.concat({ findImageInRegionFuzzy('/r/b.png', 80, 1, 2, 3, 4) }, ','), '7,8') findImageFuzzy('c.png', 70, 0xabcdef) findImageInRegion('d.png', 0, 0, 0, 0, 0)
eq(told(), 'find 95; find 80 1 2 3 4; find 95; find 95') eq(loaded[1] .. loaded[2], XXT_RES_PATH .. '/a.png/r/b.png')
loaded = {} eq(table.concat({ findImageInRegionFuzzy('/1.png,/2.png,/3.png', 90, 0, 0, 9, 9, 0, 3) }, ','), '7,8,1') eq(table.concat({ findImage('/none.png') }, ','), '-1,-1') image.load_file = load_file told()

-- text, keys, dialogs
record(sys, 'input_text', true) record(key, 'send_text', true) record(key, 'press', true) record(key, 'down', true) record(key, 'up', true)
eq(inputText('Welcome.#ENTER#'), false) inputText('a\nb') inputText('x', true) inputStr('y') inputText('\b') eq(told(), 'input_text Welcome.; send_text \n; input_text a; send_text \n; input_text b; input_text x; send_text \n; input_text y; input_text \b')
pressHomeKey(0) pressHomeKey(1) eq(told(), 'down HOMEBUTTON; up HOMEBUTTON') assert(not pcall(pressHomeKey)) doublePressHomeKey() eq(told(), 'press HOMEBUTTON; press HOMEBUTTON')
sys.alert = function(...) note('alert', ...) return 1 end sys.input_box = function(t, m, h, d, k) if type(h) == 'table' then return h[1] .. '!', h[2] .. '?', 0 end return h .. '.' .. k, 0 end
eq(dialogRet('t', 'A', 'B', 0, 30), 1) eq(told(), 'alert t 30  A B ') eq(dialogInput('t', 'name', 'ok'), 'name.ok') eq(table.concat({ dialogInput('t', 'a#b') }, ','), 'a!,b?')
assert(not pcall(dialog, 'm', { timeout = 3, title = 'T', button = 'B' }), 'the original takes no table here') dialog('m', 4) eq(told(), 'alert m 4') copyText('hi') eq(clipText(), 'hi') writePasteboard(12) eq(readPasteboard(), '12') clearPasteboard() eq(readPasteboard(), '')

-- applications
app.run = function(q) return q == 'a' and 0 or 7 end app.is_running = function(q) return q == 'a' end app.front_bid = function() return 'a' end record(app, 'close', true) record(app, 'quit', true) record(app, 'install', true) record(app, 'open_url', true)
eq(runApp('a'), 0) eq(runApp('b'), 7) eq(appIsRunning('a'), 1) eq(appRunning('b'), false) eq(isFrontApp('a'), 1) eq(isFrontApp('b'), 0) eq(frontAppBid(), 'a')
eq(select('#', closeApp('a')), 0) closeApp('*', 1) closeApp('a', 1) appKill('a') openURL("'https://x/'") eq(ipaInstall('/a.ipa'), 1) eq(told(), 'close a; quit *; quit a; close a; open_url https://x/; install /a.ipa')
for _, f in ipairs { closeApp, appKill, ipaUninstall } do local r, e = f('') assert((r == nil or r == 0) and type(e) == 'string') end eq(told(), '')
app.bundles = function() return { 'u', 's' } end app.bundle_path = function(q) return q == 'u' and '/private/var/containers/Bundle/Application/X/U.app' or '/Applications/S.app' end eq(table.concat(getUserApp(), ','), 'u') eq(#getInstalledApps(), 2)
app.all_procs = function() return { { pid = 5, name = 'n' } } end eq(getProcess()[1].id, 5) eq(getProcess()[1].name, 'n') eq(getProccess()[1].pid, nil)

-- device: the names other parts add win over the older ones
device.wifi_on, device.wifi_off = nil record(device, 'turn_on_wifi', true) record(device, 'turn_off_wifi', false, 'refused') eq(select('#', setWifiEnable(true)), 0) local r, e = setWifiEnable(false) assert(r == nil and e == 'refused') eq(told(), 'turn_on_wifi; turn_off_wifi')
record(device, 'wifi_on', true) setWifiEnable(true) eq(told(), 'wifi_on') device.wifi_on = nil assert(not pcall(setWifiEnable, 1) and not pcall(setAirplaneMode))
record(device, 'airplane_mode_on', true) setAirplaneMode(true) eq(told(), 'airplane_mode_on') record(device, 'lock_orien', true) setRotationLockEnable(true) eq(told(), 'lock_orien')
device.is_screen_locked = function() return true end eq(deviceIsLock(), 0) device.is_screen_locked = function() return nil, 'unknown' end r, e = deviceIsLock() assert(r == nil and e == 'unknown')
device.battery_level = function() return 0.505 end device.battery_state = function() return 'Charging' end eq(batteryStatus().charging, 1) eq(batteryStatus().level, 51)
device.type = function() return 'iPad13,1' end eq(getDeviceType(), 2) device.type = function() return 'iPod9,1' end eq(getDeviceType(), 0)
record(device, 'set_brightness', true) setBacklightLevel(0.4) setBacklightLevel(5) eq(told(), 'set_brightness 0.4; set_brightness 1') r, e = pcall(setBacklightLevel) assert(not r and e:find("bad argument #1 to 'setBacklightLevel' (number expected, got no value)", 1, true))
eq(getOSType(), 'ios') eq(getScreenColorBits(), 32) eq(getScreenSize(), 750) eq(select(2, getScreenResolution()), 1334) eq(type(getDeviceID()), 'string') eq(getTSVer(), getVersion())
r, e = setScreenResolution(640, 960) assert(r == nil and type(e) == 'string')

-- logs and files
log('one') log('two [DATE][LINE]', 'ts_named') local line = readFile(XXT_LOG_PATH .. '/ts_named.log')[1] assert(line:match('^two %[%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d%]%[%d+%]$') and not line:find('[0]', 1, true), line) eq(readFileString(XXT_LOG_PATH .. '/脚本日志.log'), 'one\n')
initLog('ts_w', 0) wLog('ts_w', 5) wLog('ts_w', true) closeLog('ts_w') eq(readFileString(XXT_LOG_PATH .. '/ts_w.log'), '5\ntrue\n') r, e = initLog('192.168.1.1', 2) assert(r == nil and type(e) == 'string') r, e = wLog('192.168.1.1', 'x') assert(r == nil and type(e) == 'string')
for _, n in ipairs { 'ts_named', '脚本日志', 'ts_w' } do delFile(XXT_LOG_PATH .. '/' .. n .. '.log') end assert(not isFileExist(XXT_LOG_PATH .. '/ts_w.log'))
local dir = XXT_LOG_PATH .. '/ts_dir' file.mkdir(dir) delFile(dir) assert(isFileExist(dir)) delFile('') lfs.rmdir(dir) assert(not isFileExist(dir))      -- never a folder

-- words from a dictionary of dots: a 3 x 5 "1" on black, format of the TouchSprite tool (columns, bits as hexadecimal, tail)
frame = image.new(750, 1334) for _, d in ipairs { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 }, { 1, 3 }, { 0, 4 }, { 1, 4 }, { 2, 4 } } do frame:set_color(40 + d[1], 50 + d[2], 0xffffff) end
local function two(x, y) return x, y end local book = addTSOcrDictEx { '4fc@001$1$8$5$3' } eq(type(book), 'number')
r, e = tsOcrText(book, 30, 40, 60, 70, 'FFFFFF,000000', 90) eq(r, '1') eq(e[1].x .. ',' .. e[1].y, '40,50') eq(table.concat({ two(tsFindText(book, '1', 30, 40, 60, 70, 'FFFFFF,000000', 90)) }, ','), '40,50') eq(table.concat({ two(dmFindText(book, '2', 30, 40, 60, 70, 'FFFFFF,000000', 90)) }, ','), '-1,-1')
assert(not pcall(tsOcrText, 99, 0, 0, 1, 1, 'FFFFFF,000000', 90) and not pcall(addDmOcrDict, 'no_such_dictionary.txt'))
-- ocrText reads the part of the screen in grey; without OpenCV it falls back to screen.ocr_text.
local cv = require 'image.cv' local to_image = cv.to_image
cv.to_image = function(m) return { ocr_text = function(_, o) note(m:channels(), o.lang .. '/' .. o.engine, o.white_list) return 'ab' end } end
told() eq(ocrText(10, 20, 30, 40, 0, '0123'), 'ab') eq(told(), 'image 10 20 30 40; 1 eng/text 0123')
told() screen.ocr_text = function(l, t, rr, bb, o) note(l, t, rr, bb, o.lang .. '/' .. tostring(o.engine), o.white_list) return 'ab', { { text = 'ab', x = 12, y = 23, w = 5, h = 6, confidence = 50 } } end
cv.to_image = function() error 'none' end eq(ocrText(10, 20, 30, 40, 0, '0123'), 'ab') eq(told(), 'image 10 20 30 40; 10 20 30 40 eng/nil 0123') ocrText(10, 20, 30, 40, 1) eq(told(), 'image 10 20 30 40; 10 20 30 40 chi_sim/nil nil') cv.to_image = to_image

-- refused, and nothing to do
assert(not pcall(bypass_jetsam)) assert(not pcall(bypass_jetsam, 'x')) r, e = bypass_jetsam(sys.getpid()) assert(r == false and type(e) == 'string')      -- true on iOS
 r, e = cloudOcrText() assert(r == nil and type(e) == 'string') assert(not pcall(changeSpeed, 2))      -- removed in the original too eq(select('#', showFloatButton(true)), 0) eq(select('#', luaExitIfCall(true)), 0)
eq(checkTable { pages = {} } ~= false, true)
sys.msleep = sleep
-- a script may call its own globals like our modules
screen, touch, color, app, json, math = 1, 2, 3, 4, 5, 6 eq(type(getColor(1, 1)), 'number') eq(jsonEncode { 1 }, '[1]')
