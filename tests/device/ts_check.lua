-- To run in our own app on the phone after installation (part "ts"). Prints PASS/FAIL per check and a summary.
-- Safe: shows one page over the screen for about ten seconds, touches only that page, writes and deletes only its own files in the log folder, puts the brightness back,
-- opens Settings and returns to the home screen. Reads the clipboard only to look at the type. Two checks at the end need a finger: set FINGER = true to run them.
local FINGER = false
local good, bad = 0, 0
local function report(ok, name, more) if ok then good = good + 1 else bad = bad + 1 end print((ok and 'PASS ' or 'FAIL ') .. name .. (more ~= nil and ('  [' .. tostring(more) .. ']') or '')) end
local function check(name, fn) local r = table.pack(pcall(fn)) if not r[1] then report(false, name, r[2]) else report(r[2] and true or false, name, r[3]) end end
local dir = XXTHomeDirectory() .. 'log/' if XXT_LOG_PATH then dir = XXT_LOG_PATH .. '/' end
local PNG, TXT = dir .. 'ts_check_picture.png', dir .. 'ts_check_text.txt'

-- ---------- without the screen ----------
check('getScreenSize', function() local w, h = getScreenSize() return w and w > 300 and h > w, w .. 'x' .. h end)
check('getOSVer, getDeviceType, getTSVer', function() return getOSVer():match('^%d+%.%d') and (getDeviceType() == 1 or getDeviceType() == 2), getOSVer() .. ' ' .. getDeviceType() .. ' ' .. getTSVer() end)
check('getDeviceID is the UDID (40 or 25 characters), not the 36 of the vendor id', function() local n = #tostring(getDeviceID()) return n == 40 or n == 25, n end)
check('batteryStatus', function() local b = batteryStatus() return b.level >= 1 and b.level <= 100 and (b.charging == 0 or b.charging == 1), b.level .. ' ' .. b.charging end)
check('getMemoryInfo in MB', function() local m = getMemoryInfo() return m.total > 900 and m.free > 0 and m.free < m.total, m.free .. ' of ' .. m.total end)
check('getVPNStatus', function() local v = getVPNStatus() return type(v.active) == 'boolean' and type(v.status) == 'string', v.active end)
check('getInstalledApps, getUserApp, getAppName, appBundlePath', function()
  local all, own = getInstalledApps(), getUserApp() return #all > 10 and #own < #all and getAppName('com.apple.Preferences') and appBundlePath('com.apple.Preferences'):find('%.app$'), #all .. ' / ' .. #own end)
check('getProcess', function() local l = getProcess() local seen for _, p in ipairs(l) do if p.name == 'SpringBoard' then seen = p.id end end return #l > 50 and seen, #l end)
check('getNetTime close to the clock', function() local t = getNetTime() return math.abs(t - os.time()) < 120, t - os.time() end)
check('getNetIP', function() local ip = getNetIP() return ip ~= '' and ip:find('[%.:]') ~= nil end)
check('readPasteboard answers with text', function() return type(readPasteboard()) == 'string' end)
check('writeFileString, readFile, md5File, crc32File, delFile', function()
  local ok = writeFileString(TXT, 'line1\nline2\r\n\nline4') and #readFile(TXT) == 4 and md5File(TXT) == '028e20cb2b27976b639454c47a80e2db' and crc32File(TXT) == 1935385857 and #sha512File(TXT) == 128 delFile(TXT) return ok and not isFileExist(TXT) end)
check('setBacklightLevel, getBacklightLevel', function() local was = getBacklightLevel() setBacklightLevel(0.42) mSleep(300) local now = getBacklightLevel() setBacklightLevel(was) return math.abs(now - 0.42) < 0.03, now end)
check('toast', function() toast('ts_check') return true end)

-- ---------- a known page ----------
local W, H = getScreenSize() local px = device.screen_scale() or 2
local PAGE = ([==[<html><head><meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no"></head><body style="margin:0;background:#204060;overflow:hidden"><canvas id="c" width="%d" height="%d" style="width:%.3fpx;height:%.3fpx;display:block"></canvas><script>
var g=document.getElementById('c').getContext('2d'),L=[];function R(x,y,w,h,c){g.fillStyle=c;g.fillRect(x,y,w,h)}
R(0,0,%d,%d,'#204060');R(100,100,100,100,'#ff0000');R(300,100,10,10,'#00ff00');[[500,300],[600,300],[500,400]].forEach(function(p){R(p[0],p[1],3,3,'#ffffff');R(p[0]+10,p[1],2,2,'#112233');R(p[0],p[1]+10,2,2,'#445566')});
[[1,0],[0,1],[1,1],[1,2],[1,3],[0,4],[1,4],[2,4]].forEach(function(d){R(40+d[0],500+d[1],1,1,'#ffffff')});
['touchstart','touchmove','touchend'].forEach(function(n){document.addEventListener(n,function(e){e.preventDefault();for(var i=0;i<e.changedTouches.length;i++){var t=e.changedTouches[i];L.push(n.slice(5,7)+','+Math.round(t.pageX*%g)+','+Math.round(t.pageY*%g)+','+Math.round(e.timeStamp)+','+t.identifier)}},{passive:false})});
function take(){var s=L.join(' ');L=[];return s}</script></body></html>]==]):format(W, H, W / px, H / px, W, H, px, px)
local shown = pcall(webview.show, { html = PAGE, x = 0, y = 0, width = W, height = H, level = 3000 })
report(shown, 'page shown') mSleep(1500)
local function take() mSleep(250) local l = {} for k, x, y, t, id in tostring(webview.eval('take()')):gmatch('(%a+),(%-?%d+),(%-?%d+),(%d+),(%-?%d+)') do l[#l + 1] = { k = k, x = tonumber(x), y = tonumber(y), t = tonumber(t), id = id } end return l end
local function near(e, k, x, y) return e and e.k == k and math.abs(e.x - x) <= 3 and math.abs(e.y - y) <= 3 end
local ok, why = pcall(function()
  local c = getColor(150, 150) report(isColor(150, 150, 0xff0000) and isColor(305, 105, 0x00ff00) and isColor(5, 5, 0x204060), 'getColor, isColor', ('%06x'):format(c))
  check('getColor outside the screen is 0', function() return getColor(-1, 5) == 0 and getColor(W, 5) == 0 end)
  check('getColorRGB', function() local r, g, b = getColorRGB(150, 150) return r > 245 and g < 10 and b < 10, r .. ' ' .. g .. ' ' .. b end)
  check('multiColor', function() return multiColor({ { 150, 150, 0xff0000 }, { 305, 105, 0x00ff00 } }) and not multiColor({ { 150, 150, 0x00ff00 } }) end)
  check('findColorInRegionFuzzy', function() local x, y = findColorInRegionFuzzy(0x00ff00, 95, 200, 50, 400, 200) return x == 300 and y == 100, x .. ',' .. y end)
  check('findMultiColorInRegionFuzzy', function() local x, y = findMultiColorInRegionFuzzy(0xffffff, '10|0|0x112233,0|10|0x445566', 95, 550, 0, W - 1, H - 1) return x == 600 and y == 300, x .. ',' .. y end)
  check('findMultiColorInRegionFuzzyExt', function() local l = findMultiColorInRegionFuzzyExt(0xffffff, '10|0|0x112233,0|10|0x445566', 95, 0, 0, W - 1, H - 1) return #l == 12 and l[1][1] == 500 and l[2][1] == 600, #l end)
  check('pos: p + p is 100 on its own color', function() local p = pos.new(150, 150, 0xff0000) return p + p >= 97 and pos.isUI({ p, pos.new(305, 105, 0x00ff00) }), p + p end)
  check('init(1), init(2), init(0)', function() init(1) local a = isColor(105, W - 1 - 305, 0x00ff00) init(2) local b = isColor(H - 1 - 105, 305, 0x00ff00) init(0) return a and b, tostring(a) .. ' ' .. tostring(b) end) init(0)
  check('setScreenScale', function() setScreenScale(true, W / 2, H / 2) local r = isColor(150, 150, 0x204060) local s = getColor(75, 75) setScreenScale(false) return r and s == getColor(150, 150) and s ~= 0x204060, ("%06x"):format(s) end)
  check('snapshot, findImage', function() snapshot(PNG, 500, 300, 520, 320) local has = isFileExist(PNG) local x, y = findImageInRegionFuzzy(PNG, 90, 0, 0, W - 1, H - 1, 0) delFile(PNG) return has and x == 500 and y == 300, x .. ',' .. y end)
  check('tsOcrText, tsFindText', function() local i = addTSOcrDictEx { '4fc@001$1$8$5$3' } local x, y = tsFindText(i, '1', 30, 490, 60, 510, 'FFFFFF,303030', 90) return tsOcrText(i, 30, 490, 60, 510, 'FFFFFF,303030', 90) == '1' and x == 40 and y == 500, x .. ',' .. y end)
  take()
  check('tap', function() tap(200, 700) local l = take() return #l >= 2 and near(l[1], 'st', 200, 700) and near(l[#l], 'en', 200, 700) and l[#l].t - l[1].t >= 5, #l end)
  check('touchDown, touchMove, touchUp with two fingers', function()
    touchDown(1, 200, 700) mSleep(30) touchDown(2, 400, 700) mSleep(30) touchMove(1, 200, 740) mSleep(30) touchUp(1, 200, 740) mSleep(30) touchUp(2, 400, 700) local l = take() return near(l[1], 'st', 200, 700) and near(l[2], 'st', 400, 700) and l[1].id ~= l[2].id and near(l[#l], 'en', 400, 700), #l end)
  check('moveTo', function() moveTo(200, 900, 200, 700, 10, 50) local l = take() return #l >= 3 and near(l[1], 'st', 200, 900) and near(l[#l], 'en', 200, 700), #l end)      -- sent at once: iOS joins the moves of a frame (Safari sees 5 events of 22)
  check('moveTowards(pi / 2) goes up', function() moveTowards(300, 900, math.pi / 2, 200, 10) local l = take() return near(l[#l], 'en', 300, 700) end)
  check('moveZoomOut meets in the middle', function() moveZoomOut(150, 650, 450, 950, 20) local l = take() local n = 0 for _, e in ipairs(l) do if e.k == 'en' and math.abs(e.x - 300) <= 16 and math.abs(e.y - 800) <= 16 then n = n + 1 end end return n == 2, #l end)
  check('touchMove goes there at once', function() touchDown(100, 200) local s = sys.mtime() touchMove(600, 900) s = sys.mtime() - s touchUp(600, 900) local l = take() return s < 30 and #l <= 4 and near(l[#l], 'en', 600, 900), s .. ' ms, ' .. #l end)
  check('pos:click', function() pos.new(250, 750, 0):click() local l = take() return near(l[1], 'st', 250, 750) end)
  if FINGER then print('touch the blue page once with a finger') check('catchTouchPoint', function() local x, y = catchTouchPoint() local l = take() return near(l[1], 'st', x, y), x .. ',' .. y end)
    print('touch it twice more') check('catchTouchPoint(2)', function() local l = catchTouchPoint(2) return #l == 2 and l[2].x > 0 end) end
end)
init(0) setScreenScale(false) pcall(webview.hide) pcall(webview.destroy) if not ok then report(false, 'page checks', why) end

-- ---------- another application, then home ----------
check('runApp, isFrontApp, frontAppBid, pressHomeKey', function()
  local r = runApp('com.apple.Preferences') mSleep(2000) local front, running = isFrontApp('com.apple.Preferences'), appIsRunning('com.apple.Preferences') pressHomeKey(0) mSleep(50) pressHomeKey(1) for _ = 1, 30 do mSleep(100) if frontAppBid() == 'com.apple.springboard' then break end end      -- 1.1 s here, 1.7 s in the original
  return r == 0 and front == 1 and running == 1 and frontAppBid() == 'com.apple.springboard', tostring(r) .. ' ' .. tostring(front) .. ' ' .. tostring(running) .. ' ' .. tostring(frontAppBid()) end)
print(('ts_check: %d PASS, %d FAIL'):format(good, bad))
