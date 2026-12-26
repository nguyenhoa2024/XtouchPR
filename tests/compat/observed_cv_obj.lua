-- image.cv: imgproc.line_segment_detector, imgproc.grab_cut, aruco.detect_markers, objdetect.cascade_classifier. Arguments, messages and the marker `m4` as the original 1.3.8-20261225 answered on
-- 2026-12-25 (docs/ORIGINAL-20261225.md); every number below is what the real OpenCV 3.4.20 (the library inside the original) gives for the same picture on the PC: tests/cvobj/ makes that
-- comparison on some hundred pictures more. Segments are compared with five digits: their last ones hang on the machine's cosf and sinf.
local cv = require('image.cv')
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
-- the pictures of the test
local function bytes(w, h, f) local t = {} for y = 0, h - 1 do local r = {} for x = 0, w - 1 do r[x + 1] = string.char(f(x, y)) end t[y + 1] = table.concat(r) end return cv.mat.from_bytes(h, w, 'uint8', table.concat(t)) end
local function marker(rows, cell, ox, oy, w, h, bg) local n = #rows + 2 return bytes(w, h, function(x, y) local cx, cy = (x - ox) // cell, (y - oy) // cell
  if x >= ox and y >= oy and cx < n and cy < n then if cx >= 1 and cy >= 1 and cx <= n - 2 and cy <= n - 2 and rows[cy]:sub(cx, cx) == '1' then return 255 end return 0 end return bg or 255 end) end
local seed = 1 local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648 return (seed >> 8) % n end
local function colour(w, h, f) local t = {} for y = 0, h - 1 do for x = 0, w - 1 do local b, g, r = f(x, y) t[#t + 1] = string.char(b, g, r) end end return cv.mat.from_bytes(h, w, 'uint8C3', table.concat(t)) end
local PIC = {}
PIC.corner = bytes(80, 60, function(x, y) return (x > 30 and y > 20) and 255 or 0 end)
PIC.bars = bytes(90, 70, function(x, y) return (x + 2 * y) % 40 < 20 and 200 or 40 end)
PIC.m4 = marker({ '1011', '0101', '0011', '0010' }, 10, 20, 20, 100, 100)
PIC.m4s = marker({ '1011', '0101', '0011', '0010' }, 5, 13, 17, 80, 70, 176)
PIC.m4bad = marker({ '1111', '1111', '1111', '1110' }, 10, 20, 20, 100, 100)
PIC.m5 = marker({ '10100', '01011', '01100', '10101', '11100' }, 8, 30, 12, 120, 90)
PIC.edges = bytes(96, 64, function(x, y) return (x // 16) % 2 == 0 and 30 + (y % 5) or 220 - (y % 7) end)
PIC.gc = colour(24, 20, function(x, y) local n = rnd(9) if x >= 6 and x <= 17 and y >= 5 and y <= 14 then return 200 + n, 60 + n, 30 + n end return 20 + n, 40 + n, 160 + n end)
local XML = [[<?xml version="1.0"?>
<opencv_storage>
<cascade type_id="opencv-cascade-classifier"><stageType>BOOST</stageType>
  <featureType>HAAR</featureType>
  <height>16</height>
  <width>16</width>
  <stageParams><maxWeakCount>2</maxWeakCount></stageParams>
  <featureParams><maxCatCount>0</maxCatCount></featureParams>
  <stageNum>2</stageNum>
  <stages>
    <_><maxWeakCount>1</maxWeakCount><stageThreshold>5.0000000000000000e-01</stageThreshold>
      <weakClassifiers><_><internalNodes>0 -1 0 2.9999999999999999e-01</internalNodes><leafValues>-1. 1.</leafValues></_></weakClassifiers></_>
    <_><maxWeakCount>2</maxWeakCount><stageThreshold>1.5</stageThreshold>
      <weakClassifiers>
        <_><internalNodes>0 -1 1 -1.0000000000000001e-01</internalNodes><leafValues>-1. 1.</leafValues></_>
        <_><internalNodes>0 -1 0 5.0000000000000000e-01</internalNodes><leafValues>-1. 1.</leafValues></_></weakClassifiers></_></stages>
  <features>
    <_><rects><_>0 0 16 16 -1.</_><_>8 0 8 16 2.</_></rects></_>
    <_><rects><_>0 0 16 16 -1.</_><_>0 8 16 8 2.</_></rects><tilted>0</tilted></_></features></cascade>
</opencv_storage>
]]

-- ---------- line segments ----------
local lsd = cv.imgproc.line_segment_detector eq(cv.line_segment_detector, nil)
local function segs(l) local t = {} for i, s in ipairs(l) do t[i] = ('%.5g %.5g %.5g %.5g'):format(s.x1, s.y1, s.x2, s.y2) end return #l .. ': ' .. table.concat(t, ' / ') end
eq(segs(lsd(PIC.corner)), '2: 78.126 20.46 31.874 20.429 / 30.424 21.874 30.462 58.126') eq(segs(lsd(PIC.corner, {})), '2: 78.126 20.46 31.874 20.429 / 30.424 21.874 30.462 58.126')
eq(segs(lsd(PIC.bars)), '11: 0.059272 9.4634 19.151 0.1652 / 39.108 0.086826 0.062058 19.492 / 0.06403 29.5 59.094 0.060691 / 79.088 0.049357 0.066037 39.506 / 0.075556 49.527 88.564 5.2529 / 88.565 15.254 0.07603 59.528 / 1.5567 68.74 88.573 25.271 / 88.574 35.275 21.553 68.733 / 41.543 68.717 88.576 45.279 / 88.579 55.293 61.519 68.681 / 81.236 68.381 88.547 65.415')
eq(segs(lsd(cv.cvt_color(PIC.corner, 'gray2bgr'))), '2: 78.126 20.46 31.874 20.429 / 30.424 21.874 30.462 58.126') eq(segs(lsd(bytes(40, 30, function() return 90 end))), '0: ') eq(segs(lsd(bytes(1, 1, function() return 9 end))), '0: ')
eq(math.type(lsd(PIC.corner)[1].x1), 'float')
-- the options the original reads (2026-12-26): refine and scale; the disc and its first lines are the original's
do local disc = bytes(60, 60, function(x, y) local q = (x - 30) ^ 2 + (y - 28) ^ 2 return q < 300 and 220 or q < 620 and 90 or (x * 7 + y * 13) % 17 + 20 end)
  local function first(o) local l = lsd(disc, o) local a = l[1] return ('%d %.6g %.6g %.6g %.6g'):format(#l, a.x1, a.y1, a.x2, a.y2) end
  for _, r in ipairs { -1, 0, 1, 2, 3 } do eq(first({ refine = r }), '18 31.9866 9.80238 19.3677 13.097', r) end eq(first({ scale = 0.5 }), '8 50.8461 31.9472 46.2145 11.6352') eq(first({ scale = 0.5, refine = 2 }), '7 50.8461 31.9472 46.2145 11.6352')
  eq(#lsd(disc, { scale = 0.03 * 5 }) >= 0, true) eq(#lsd(disc, { scale = 1 }) > 0, true) eq(#lsd(disc, { scale = 2, refine = 0 }) > 0, true) end
err("bad argument #-1 to '?' (number expected, got boolean)", lsd, PIC.corner, { refine = true }) err("bad argument #-1 to '?' (number has no integer representation)", lsd, PIC.corner, { refine = 1.5 }) eq(select(2, pcall(lsd, PIC.corner, { scale = 0 })):find('lsd.cpp:417: error: (-215:Assertion failed) _scale > 0', 1, true) ~= nil, true)
err("bad argument #2 to '?' (table expected, got number)", lsd, PIC.corner, 5) err("bad argument #1 to '?' (expected image_object or cv.mat)", lsd) err("bad argument #1 to '?' (expected image_object or cv.mat)", lsd, 5)

-- ---------- aruco ----------
local det = cv.aruco.detect_markers eq(cv.detect_markers, nil) do local n = 0 for _ in pairs(cv.aruco) do n = n + 1 end eq(n, 1) end
local function marks(found, rej) local t = {} for i, m in ipairs(found) do local c = {} for q = 1, 4 do c[q] = ('(%g,%g)'):format(m.corners[q].x, m.corners[q].y) end t[i] = m.id .. ' ' .. table.concat(c) end
  local r = {} for i, m in ipairs(rej) do local c = {} for q = 1, 4 do c[q] = ('(%g,%g)'):format(m[q].x, m[q].y) end r[i] = table.concat(c) end return #found .. ': ' .. table.concat(t, ' / ') .. ' | ' .. #rej .. ': ' .. table.concat(r, ' / ') end
local REJ4 = '(50,41)(58,40)(59,48)(51,49) / (39,40)(49,39)(50,49)(40,50) / (29,30)(39,29)(40,39)(30,40) / (73,64)(74,73)(65,74)(65,66) / (31,56)(39,60)(39,69)(30,68)'
eq(marks(det(PIC.m4)), '1: 0 (20,20)(79,20)(79,79)(20,79) | 5: ' .. REJ4)                          -- id and corners: the original's answer
eq(marks(det(PIC.m4, '4x4_50')), '1: 0 (20,20)(79,20)(79,79)(20,79) | 5: ' .. REJ4) eq(marks(det(PIC.m4, '4x4_1000')), '1: 0 (20,20)(79,20)(79,79)(20,79) | 5: ' .. REJ4)
eq(marks(det(PIC.m4, '5x5_50')), '0:  | 6: (50,41)(58,40)(59,48)(51,49) / (39,40)(49,39)(50,49)(40,50) / (29,30)(39,29)(40,39)(30,40) / (20,20)(79,20)(79,79)(20,79) / (73,64)(74,73)(65,74)(65,66) / (31,56)(39,60)(39,69)(30,68)')
eq(marks(det(PIC.m4s)), '1: 0 (13,17)(42,17)(42,46)(13,46) | 0: ') eq(marks(det(PIC.m4bad)), '0:  | 2: (20,20)(79,20)(79,79)(20,79) / (73,64)(74,73)(65,74)(65,66)')
eq(marks(det(PIC.m5, '5x5_100')), '1: 0 (30,12)(85,12)(85,67)(30,67) | 6: (69,43)(78,43)(78,52)(69,52) / (61,28)(77,27)(78,35)(62,36) / (53,20)(61,19)(62,27)(54,28) / (37,20)(45,19)(46,27)(38,28) / (67,58)(79,57)(80,61)(68,62) / (67,18)(79,17)(80,21)(68,22)')
eq(marks(det(cv.rotate(PIC.m4, 0))), '1: 0 (79,20)(79,79)(20,79)(20,20) | 5: (50,51)(58,50)(59,58)(51,59) / (49,40)(59,39)(60,49)(50,50) / (59,30)(69,29)(70,39)(60,40) / (25,65)(33,65)(35,73)(26,74) / (30,39)(31,30)(43,31)(39,39)')
eq(select('#', det(PIC.m4)), 2) eq(math.type(det(PIC.m4)[1].id), 'integer') eq(math.type(det(PIC.m4)[1].corners[1].x), 'float')
for name in ('4x4_50 4x4_100 4x4_250 4x4_1000 5x5_50 5x5_100 5x5_250 5x5_1000 6x6_50 6x6_100 6x6_250 6x6_1000 7x7_50 7x7_100 7x7_250 7x7_1000 aruco_original apriltag_16h5 apriltag_25h9 apriltag_36h10 apriltag_36h11'):gmatch('%S+') do eq(type(det(PIC.m4s, name)), 'table', name) end
err("bad argument #2 to '?' (invalid option 'x')", det, PIC.m4, 'x') err("bad argument #2 to '?' (invalid option '1.5')", det, PIC.m4, 1.5) err("bad argument #2 to '?' (invalid option '0')", det, PIC.m4, '0') err("bad argument #2 to '?' (unknown dictionary)", det, PIC.m4, 21) eq(det(PIC.m4, 0)[1].id, 0) eq(#det(PIC.m4, 4), 0) eq(det(PIC.m5, 5)[1].id, 0) err("bad argument #1 to '?' (expected image_object or cv.mat)", det)

-- ---------- grab_cut ----------
local grab = cv.imgproc.grab_cut eq(cv.grab_cut, nil)
local function gc(m, b, f) local c, sum = { [0] = 0, 0, 0, 0 }, 0 local s = m:bytes() for i = 1, #s do local v = s:byte(i) c[v] = c[v] + 1 sum = (sum * 31 + v) % 1000000007 end
  local t = {} for _, q in ipairs { b, f } do for k = 0, 64, 9 do t[#t + 1] = ('%.6g'):format(q:get(0, k)) end end return ('%d %d %d %d %d'):format(c[0], c[1], c[2], c[3], sum) .. ' | ' .. tostring(m) .. ' ' .. tostring(b) .. ' ' .. tostring(f) .. ' ' .. table.concat(t, ' ') end
local MATS = ' | cv.mat(24x20x1 uint8) cv.mat(65x1x1 float64) cv.mat(65x1x1 float64) '
-- the models start from the library's random numbers, one sequence for a script: the same call a second time gives other models (so did the original) and the same mask
local m1, b1, f1 = grab(PIC.gc, { x = 4, y = 3, width = 16, height = 14 }, 2)
eq(gc(m1, b1, f1), '256 0 104 120 394277030' .. MATS .. '0.341667 41.5942 40 0.613656 0.241126 0.249405 0 -9.09495e-13 0.566667 44.8462 47.5926 2.01557 1.24556 1.41864 0.7136 0.241427')
eq(gc(grab(PIC.gc, { 4, 3, 16, 14 }, 1)), '256 0 104 120 394277030' .. MATS .. '0.242188 46 44.5862 0.223985 0 0.249354 0.243306 0.242568 0.3125 63.8286 66.9783 1.80816 0.542041 1.24221 0.675871 0.586484')
for i = 0, 479, 7 do m1:set(i // 24, i % 24, (i // 7) % 4) end
eq(gc(grab(PIC.gc, m1, 1)), '237 17 113 113 962428818' .. MATS .. '0.0261628 41.4895 44.5789 4.61728 1.3408 0.249958 0 0.243767 0.360294 44.3333 46.75 1.42524 0.555556 1.9334 0.429752 0.4375')
eq(select('#', grab(PIC.gc, { 4, 3, 16, 14 })), 3)
-- what the original answered on 2026-12-26
do local R = { x = 4, y = 3, width = 16, height = 14 } local a, b, f = grab(PIC.gc, R, 1) local was, model = a:bytes(), b:bytes()
  local a2, b2, f2 = grab(PIC.gc, a, { background_model = b, foreground_model = f, iterations = 1 }) eq(a2 == a, false) eq(b2 == b, false) eq(a:bytes(), was) eq(b:bytes(), model) eq(b2:bytes() ~= model, true)
  local a3, b3 = grab(PIC.gc, a, { mode = 3, background_model = b, foreground_model = f }) eq(b3:bytes(), model, 'mode 3 keeps the models') eq(#a3:bytes(), 480)
  local both, eval = 'pass a rectangle for init_with_rect and a mask for other modes', 'evaluation requires both models and initialization takes neither'
  for _, q in ipairs { { R, { mode = 1 }, 2, both }, { a, { mode = 0 }, 2, both }, { R, { background_model = b, foreground_model = f }, 2, both }, { R, { mode = 2 }, 3, eval }, { a, { mode = 2 }, 3, eval }, { R, { mode = 7 }, 3, 'invalid GrabCut mode' }, { a, { mode = -1 }, 3, 'invalid GrabCut mode' },
    { R, { background_model = 5 }, 3, 'pass background_model and foreground_model together' }, { R, { iterations = -1 }, 3, 'iterations must be positive for evaluation or non-negative for initialization' }, { R, { iterations = 1.5 }, -1, 'number has no integer representation' },
    { {}, nil, -1, 'number expected, got nil' }, { 'x', nil, 2, 'expected image_object or cv.mat' }, { nil, nil, 2, 'expected image_object or cv.mat' }, { { -1, 0, 5, 5 }, nil, 2, 'invalid rectangle' }, { { 14, 3, 16, 14 }, nil, 2, 'invalid rectangle' }, { { 4, 3, 0, 4 }, nil, 2, 'invalid rectangle' } } do
    err(("bad argument #%d to '?' (%s)"):format(q[3], q[4]), grab, PIC.gc, q[1], q[2]) end
  local z = grab(PIC.gc, { x = 4.5, y = 3.5, width = 16.5, height = 14.5 }, 0) eq(z:get(4, 4), 3) eq(z:get(3, 4), 0) eq(z:get(17, 19), 3) eq(z:get(17, 20), 0) end err("bad argument #1 to '?' (expected image_object or cv.mat)", grab)
eq(pcall(grab, PIC.gc, { 0, 0, 24, 20 }), false)                                                -- nothing outside the rectangle: the library has no background to learn from

-- ---------- cascades ----------
local cascade = cv.objdetect.cascade_classifier eq(cv.cascade_classifier, nil)
local TMP = require('lfs').currentdir() .. '/' local path = TMP .. 'cb_cvobj_mini.xml' do local f = assert(io.open(path, 'w')) f:write(XML) f:close() end
local c = assert(cascade(path)) eq(getmetatable(c).__name, 'cv.vision.cascade') eq(getmetatable(c).__index, getmetatable(c))
local function rects(r) local t = {} for i, q in ipairs(r) do t[i] = ('%d,%d,%d,%d'):format(q.x, q.y, q.width, q.height) end return #r .. ': ' .. table.concat(t, ' ') end
eq(rects(c:detect_multi_scale(PIC.edges)), '3: 6,21,21,21 37,20,23,23 70,21,21,21') eq(rects(c:detect_multi_scale(PIC.edges, {})), '3: 6,21,21,21 37,20,23,23 70,21,21,21')
eq(rects(c:detect_multi_scale(cv.cvt_color(PIC.edges, 'gray2bgr'))), '3: 6,21,21,21 37,20,23,23 70,21,21,21') eq(rects(c:detect_multi_scale(bytes(8, 8, function() return 0 end))), '0: ') eq(rects(c:detect_multi_scale(PIC.corner)), '1: 16,19,28,28')
eq(math.type(c:detect_multi_scale(PIC.edges)[1].x), 'float')
do -- original, 2026-12-26: the options, the boxes they give, and a scale that is refused
  local seen = {} c:detect_multi_scale(PIC.edges, setmetatable({}, { __index = function(_, k) seen[#seen + 1] = k end })) eq(table.concat(seen, ' '), 'scale_factor min_neighbors min_width min_height max_width max_height')
  local corner do local t = {} for y = 0, 63 do for x = 0, 63 do t[#t + 1] = string.char((x >= 32 and y >= 32) and 250 or 10) end end corner = cv.mat.from_bytes(64, 64, 'uint8', table.concat(t)) end
  local function boxes(m, o) local t = {} for _, b in ipairs(c:detect_multi_scale(m, o)) do t[#t + 1] = ('%.9g %.9g %.9g %.9g'):format(b.x, b.y, b.width, b.height) end return table.concat(t, ', ') end
  eq(boxes(corner, { scale_factor = 1.5 }), '11 19 36 36, 5 5 54 54') eq(boxes(corner, { min_neighbors = 6 }), '16 24 30 30')
  eq(boxes(corner, { scale_factor = 1.2, min_neighbors = 2, min_width = 20, min_height = 20, max_width = 40, max_height = 40 }), '14 22 32 32')
  err("bad argument #-1 to '?' (number expected, got boolean)", c.detect_multi_scale, c, corner, { scale_factor = true }) err("bad argument #-1 to '?' (number has no integer representation)", c.detect_multi_scale, c, corner, { min_neighbors = 1.5 })
  err("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/cascadedetect.cpp:1405: error: (-215:Assertion failed) scaleFactor > 1 && _image.depth() == CV_8U in function 'detectMultiScale'\n", c.detect_multi_scale, c, corner, { scale_factor = 1 })
end
err("bad argument #3 to '?' (table expected, got number)", c.detect_multi_scale, c, PIC.edges, 5)
eq(select('#', c:release()), 0) eq(select('#', c:release()), 0) err("bad argument #1 to '?' (object has been released)", c.detect_multi_scale, c, PIC.edges) err("bad argument #1 to '?' (cv.vision.cascade expected, got number)", c.detect_multi_scale, 5)
local function two(...) return select('#', ...), ... end
do local n, a, b = two(cascade(TMP .. 'cb_cvobj_none.xml')) eq(n, 2) eq(a, nil) eq(b, 'could not load cascade: ' .. TMP .. 'cb_cvobj_none.xml') end
err("bad argument #1 to '?' (string expected, got no value)", cascade) err("bad argument #1 to '?' (string expected, got table)", cascade, {})
-- a file that is no cascade, one of another stage type, one whose tree points outside itself
for i, s in ipairs { 'hello', XML:gsub('BOOST', 'OTHER'), XML:gsub('0 %-1 1 %-1', '0 7 1 -1'), XML:gsub('8 0 8 16 2', '8 0 9 16 2'), XML:sub(1, 900) } do
  local f = assert(io.open(path, 'w')) f:write(s) f:close() local a, b = cascade(path) eq(a, nil, i) eq(b, "OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/persistence_c.cpp:" .. (s:find('<', 1, true) and "1392: error: (-2:Unspecified error) The node does not represent a user object (unknown type?) in function 'cvRead'\n" or "386: error: (-49:Unknown error code -49) Input file is empty in function 'cvOpenFileStorage_'\n"), i) end
os.remove(path)
