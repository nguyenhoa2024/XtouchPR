-- Functions of ts.lua that act on the device, against recording stand-ins. Not compared with the original: helpdoc.touchsprite.com and the assumptions named here.
local said = {}
local function note(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end said[#said + 1] = table.concat(t, ' ') end
local function told() local s = table.concat(said, '; ') said = {} return s end
local function eq(a, b) if a ~= b then error(('got  %s\nwant %s'):format(tostring(a), tostring(b)), 2) end end
local function record(t, name, ...) local answer = table.pack(...) t[name] = function(...) note(name, ...) return table.unpack(answer, 1, answer.n) end end
local sleep = sys.msleep function sys.msleep() end

-- touch
local serial = 0
function touch.on(x, y)
  serial = serial + 1 local t = { id = serial } note('on', serial, x, y)
  function t:step_len(n) self.len = n return self end function t:step_delay() return self end
  function t:move(a, b) note('move', self.id, a, b, self.len) return self end function t:off(a, b) note('off', self.id, a, b) return self end return t
end
eq(touchDown(10, 20), 1) eq(touchMove(11, 21), 1) touchUp(12, 22) eq(told(), 'on 1 10 20; move 1 11 21 0; off 1 12 22')
touchDown(1, 10, 20) touchDown(2, 30, 40) touchMove(1, 11, 21) touchUp(2) touchUp(1, 11, 21) eq(told(), 'on 2 10 20; on 3 30 40; move 2 11 21 0; off 3 nil nil; off 2 11 21')
touchMove(5, 1, 1) touchUp(1, 1) eq(touchUp(), 1) eq(told(), '')                      -- no such finger: nothing happens
touchDown(3, 1, 2) touchDown(3, 5, 6) touchUp(3) eq(told(), 'on 4 1 2; off 4 nil nil; on 5 5 6; off 5 nil nil')
for f, name in pairs { [touchDown] = 'touch.down', [touchMove] = 'touch.move', [tap] = 'touch.tap' } do local ok, e = pcall(f) assert(not ok and e == "bad argument #1(x) to '" .. name .. "' (number expected, got no value)", e) end
for _, f in ipairs { moveTo, randomTap, moveTowards, moveZoomIn } do local ok, e = pcall(f) assert(not ok and e == "bad argument #1 to '?' (number expected, got no value)", e) end
tap(100, 200) tap(100, 200, 80, '1.png', 1) tap(100, 200, { ms = 5 }) eq(told(), 'on 6 100 200; off 6 nil nil; on 7 100 200; off 7 nil nil; on 8 100 200; off 8 nil nil')
for _ = 1, 40 do randomTap(100, 200, 10) local x, y = told():match('on %d+ (%-?%d+) (%-?%d+)') assert(math.abs(x - 100) <= 10 and math.abs(y - 200) <= 10) end
moveTo(100, 100, 300, 100, 20, 70) assert(told():match('^on %d+ 100 100; move %d+ 300 100 20; off %d+ nil nil$'))
moveTo(1, 2, 3, 4, { step = 7 }) assert(told():find('move %d+ 3 4 7;')) moveTo(1, 2, 3, 4) assert(told():find('move %d+ 3 4 10;'))
moveTo(1, 2, 3, 4, 5, 6, 1, 1) assert(select(2, told():gsub('move', '')) == 7)   -- stop: the finger rests before it leaves
moveTowards(500, 500, 90, 300, 10) assert(told():find('move %d+ 500 200 10;'))
moveZoomIn(100, 100, 300, 300, 50) local z = told() assert(z:find('^on %d+ 192 192; on %d+ 207 207;') and z:find('move %d+ 100 100 0; move %d+ 300 300 0; off'), z)
moveZoomOut(100, 100, 300, 300) z = told() assert(z:find('^on %d+ 100 100; on %d+ 300 300;') and z:find('move %d+ 192 192 0; move %d+ 207 207 0; off'), z)
local x, why = catchTouchPoint() assert(x == nil and type(why) == 'string')
local on = touch.on function touch.on() error('no HID', 0) end local a, b = tap(1, 1) assert(a == nil and b == 'no HID') a, b = touchDown(1, 1) assert(a == nil and b == 'no HID') touch.on = on

-- screen: orientation, scale, pictures
local frame = image.new(750, 1334) frame:set_color(500, 600, 0xff0000) frame:set_color(20, 30, 0x00ff00)
local kept, keeps = false, 0 function screen.keep(v) kept = v ~= false keeps = keeps + (kept and 1 or 0) return true end function screen.is_keeped() return kept end
function screen.get_color(p, q) return (frame:get_color(p, q)) & 0xffffff end function screen.find_color(...) return frame:find_color(...) end
function screen.image(l, t, r, d) if l then note('image', l, t, r, d) return frame:crop(l, t, r, d) end return frame:copy() end
record(screen, 'init') init(1) init('0', 2) init('com.app', 0) rotateScreen(90) rotateScreen(-90) rotateScreen(180) rotateScreen(0) rotateScreen(3) eq(told(), 'init 1; init 2; init 0; init 1; init 2; init 3; init 0; init 3')
assert(not pcall(init) and not pcall(init, 'a'))
setScreenScale(true, 375, 667) eq(getColor(250, 300), 0xff0000) eq(getColor(10, 15), 0x00ff00) assert(isColor(250, 300, 0xff0000) and multiColor({ { 10, 15, 0x00ff00 } }) and pos.new(250, 300, 0xff0000) + 100 == 100) touchDown(10, 20) touchUp(10, 20) assert(told():match('^on %d+ 20 40; off %d+ 20 40$'))
eq(table.concat({ findColorInRegionFuzzy(0xff0000, 100, 200, 200, 300, 400) }, ','), '250,300') setScreenScale(false) eq(getColor(500, 600), 0xff0000) eq(getColor(-1, 600), 0)
assert(not pcall(setScreenScale, true, 0, 5) and not pcall(setScreenScale, 5) and getColor(500, 600) == 0xff0000)
keeps = 0 assert(multiColTap({ { 500, 600, 0xff0000 }, { 20, 30, 0x00ff00 } }) == true) assert(told():match('^on %d+ 20 30; off')) assert(multiColTap({ { 500, 600, 0 } }) == false) eq(told(), '')
assert(isColor(500, 600, 0xff0000) and not kept and multiColor({ { 500, 600, 0xff0000 } }) and not kept and keeps == 3)      -- several pixels: one picture, given back afterwards
keepScreen(true) multiColor({ { 500, 600, 0xff0000 } }) assert(kept) keepScreen(false)
-- every point inside the region, also when only one place is left
eq(table.concat({ findMultiColorInRegionFuzzy(0xff0000, '0|0|0xff0000', 100, 500, 600, 500, 600) }, ','), '500,600')
eq(table.concat({ findMultiColorInRegionFuzzy(0, '10|10|0x000000', 100, 0, 0, 10, 10) }, ','), '0,0') eq(table.concat({ findMultiColorInRegionFuzzy(0, '10|10|0x000000', 100, 0, 0, 9, 10) }, ','), '-1,-1')
eq(#findMultiColorInRegionFuzzyExt(0, '10|10|0x000000', 100, 0, 0, 10, 10), 1) eq(#findMultiColorInRegionFuzzyExt(0, '10|10|0x000000', 100, 0, 0, 9, 9), 0)

local saved, loaded, picture = {}, {}, screen.image
local shot = { destroy = function() end, save_to_png_file = function(_, p) saved[#saved + 1] = p return true end, save_to_jpeg_file = function(_, p, q) saved[#saved + 1] = p .. '@' .. q return true end, save_to_album = function() saved[#saved + 1] = 'album' return true end }
function screen.image(...) if ... then note('image', ...) end return shot end
eq(select('#', snapshot('a.png', 1, 2, 3, 4)), 0) snapshot('/x/b.jpg', 0, 0, 9, 9, 0.5) snapshotScreen('/x/c.png') snapshotRegion('/x/d.png', 1, 1, 2, 2) snapAndSave(5, 6, 7) snapAndSave(5, 6, 7, 8)
eq(table.concat(saved, ' '), XXT_RES_PATH .. '/a.png /x/b.jpg@0.5 /x/c.png /x/d.png album album') eq(told(), 'image 1 2 3 4; image 0 0 9 9; image 1 1 2 2; image 5 6 7 8') screen.image = picture
local load_file = image.load_file function image.load_file(p) loaded[#loaded + 1] = p if p:find('none') then return nil end local pic = image.new(2, 1) pic:set_color(0, 0, 0xabcdef) return pic end
function screen.find_image(pic, o, ...) note('find', type(o) == 'table' and ('mask%06x%06x'):format(o.mask:get_color(0, 0), o.mask:get_color(1, 0)) or o, ...) if #loaded % 2 == 0 then return 7, 8 end return -1, -1 end
eq(table.concat({ findImage('a.png') }, ','), '-1,-1') eq(table.concat({ findImageInRegionFuzzy('/r/b.png', 80, 1, 2, 3, 4) }, ','), '7,8') findImageFuzzy('c.png', 70, 0xabcdef) findImageInRegion('d.png', 0, 0, 0, 0)
eq(told(), 'find 95; find 80 1 2 3 4; find mask000000ffffff; find 95') eq(loaded[1] .. loaded[2], XXT_RES_PATH .. '/a.png/r/b.png')
loaded = {} eq(table.concat({ findImageInRegionFuzzy('/1.png,/2.png,/3.png', 90, 0, 0, 9, 9, 0, 3) }, ','), '7,8,1') eq(table.concat({ findImage('/none.png') }, ','), '-1,-1') image.load_file = load_file told()

-- text, keys, dialogs
record(sys, 'input_text', true) record(key, 'send_text', true) record(key, 'press', true) record(key, 'down', true) record(key, 'up', true)
eq(inputText('Welcome.#ENTER#'), false) inputText('a\nb') inputText('x', 2) inputStr('y') inputText('\b') eq(told(), 'input_text Welcome.; send_text \n; input_text a; send_text \n; input_text b; send_text x; input_text y; input_text \b')
pressHomeKey(0) pressHomeKey(1) pressHomeKey() eq(told(), 'down HOMEBUTTON; up HOMEBUTTON; press HOMEBUTTON') doublePressHomeKey() eq(told(), 'press HOMEBUTTON 60; press HOMEBUTTON 60')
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
local book = addTSOcrDictEx { '4fc@001$1$8$5$3' } eq(type(book), 'number')
eq(tsOcrText(book, 30, 40, 60, 70, 'FFFFFF,000000', 90), '1') eq(table.concat({ tsFindText(book, '1', 30, 40, 60, 70, 'FFFFFF,000000#112233,010101', 90) }, ','), '40,50') eq(table.concat({ dmFindText(book, '2', 30, 40, 60, 70, 'FFFFFF,000000', 90) }, ','), '-1,-1')
assert(not pcall(tsOcrText, 99, 0, 0, 1, 1, 'FFFFFF,000000', 90) and not pcall(tsOcrText, book, 0, 0, 1, 1, 'x', 90)) r, e = addDmOcrDict('no_such_dictionary.txt') assert(r == nil and type(e) == 'string')
told() screen.ocr_text = function(l, t, rr, bb, o) note(l, t, rr, bb, table.concat(o.lang, '+'), o.white_list) return 'ab', { { text = 'ab', x = 12, y = 23, w = 5, h = 6, confidence = 50 } } end
eq(ocrText(10, 20, 30, 40, 0, '0123'), 'ab') eq(told(), '10 20 30 40 en-US 0123') local all = ocrText(10, 20, 30, 40, 1, true) eq(all.text .. all.info[1].x .. all.info[1].y .. all.info[1].c, 'ab2350.00') eq(told(), '10 20 30 40 zh-Hans+en-US nil')

-- refused, and nothing to do
r, e = bypass_jetsam() assert(r == nil and type(e) == 'string') r, e = cloudOcrText() assert(r == nil and type(e) == 'string') assert(not pcall(changeSpeed, 2))      -- removed in the original too eq(select('#', showFloatButton(true)), 0) eq(select('#', luaExitIfCall(true)), 0)
eq(checkTable { pages = {} } ~= false, true)
sys.msleep = sleep
-- a script may call its own globals like our modules
screen, touch, color, app, json, math = 1, 2, 3, 4, 5, 6 eq(type(getColor(1, 1)), 'number') eq(jsonEncode { 1 }, '[1]')
