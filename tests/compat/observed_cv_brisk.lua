-- image.cv features2d.brisk. Two sources, kept apart:
--  (A) what the original 1.3.8-20261225 answered on 2026-12-26 (iPhone 6s) before its service went down: the object, its methods, the messages for wrong arguments, the number of keypoints
--      and the width of the descriptors for the first picture (114 and 64, printed on 2026-12-25);
--  (B) numbers of OpenCV 3.4.20 itself (the library the original links), built on the PC with clang, fused multiply-add as on arm64, and atan2(float, float) as single precision as libc++
--      resolves it: the same pictures give these keypoints and descriptors. NOT yet compared with the phone digit by digit (the original was down).
-- NOT verified against the original: the option names (thresh, octaves, pattern_scale), what it answers for a picture too small for the pyramid, and the matrix it gives for no keypoints.
local cv = require('image.cv')
local f = cv.features2d
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, fn, ...) local ok, e = pcall(fn, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function kps(k) local r = { #k } for i = 1, #k do local p = k[i] r[#r + 1] = ('%.9g,%.9g,%.9g,%.9g,%.9g,%s,%s'):format(p.x, p.y, p.size, p.angle, p.response, tostring(p.octave), tostring(p.class_id)) end return table.concat(r, ' ') end
local function hex(m) local w, h = m:size() local o = { tostring(m) } for y = 0, h - 1 do local r = {} for x = 0, w - 1 do r[#r + 1] = ('%02x'):format(m:get(y, x)) end o[#o + 1] = table.concat(r) end return table.concat(o, '\n') end
local function hash(s) local h = 0 for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end return h end
local function f32(v) return (string.unpack('f', string.pack('f', v))) end
-- the pictures of observed_cv_feat2.lua: blobs, and random rectangles and discs over a gradient with a little noise
local function big(w, h) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do local v = 0x404040
  if x >= 20 and x < 60 and y >= 20 and y < 50 then v = 0xf0f0f0 end
  if x >= 80 and x < 130 and y >= 60 and y < 100 then v = 0x2040c0 end
  if (x - 40) * (x - 40) + (y - 85) * (y - 85) <= 196 then v = 0x000000 end
  if x >= 90 and x < 100 and y >= 15 and y < 45 then v = 0xffff00 end
  if x >= 110 and x < 150 and y >= 20 and y < 40 and (x // 5 + y // 5) % 2 == 0 then v = 0xffffff end
  i:set_color(x, y, v) end end return i end
local function tex(w, h, seed)
  local s = seed local function rnd(n) s = (s * 1103515245 + 12345) % 2147483648 return (s >> 8) % n end
  local m = cv.mat.zeros(h, w, 'uint8') local px = {}
  for y = 0, h - 1 do for x = 0, w - 1 do px[y * w + x] = (x * 2 + y) % 256 // 4 + 40 end end
  for i = 1, 40 do local x0, y0, a, b, v = rnd(w), rnd(h), 5 + rnd(40), 5 + rnd(40), rnd(256)
    if i % 3 == 0 then for y = math.max(0, y0 - a), math.min(h - 1, y0 + a) do for x = math.max(0, x0 - a), math.min(w - 1, x0 + a) do if (x - x0) ^ 2 + (y - y0) ^ 2 <= a * a then px[y * w + x] = v end end end
    else for y = y0, math.min(h - 1, y0 + b) do for x = x0, math.min(w - 1, x0 + a) do px[y * w + x] = v end end end end
  for y = 0, h - 1 do for x = 0, w - 1 do local v = px[y * w + x] + rnd(9) - 4 m:set(y, x, v < 0 and 0 or v > 255 and 255 or v) end end
  return m
end
local im = big(160, 120) local g = cv.cvt_color(cv.from_image(im), 'BGR2GRAY')

-- ---------- (A) the object ----------
eq(type(f.brisk), 'function') eq(cv.brisk, nil)
local o = f.brisk() local mt = getmetatable(o) eq(type(o), 'userdata') eq(mt.__name, 'cv.vision.feature') eq(mt.__index, mt)
do local ks = {} for k, v in pairs(mt) do ks[#ks + 1] = k .. ':' .. type(v) end table.sort(ks) eq(table.concat(ks, ' '), '__gc:function __index:table __name:string compute:function detect:function detect_and_compute:function release:function') end
err("bad argument #1 to '?' (table expected, got number)", f.brisk, 1) err("bad argument #1 to '?' (table expected, got string)", f.brisk, 'x') err("bad argument #1 to '?' (table expected, got boolean)", f.brisk, true)
eq(type(f.brisk(nil)), 'userdata') eq(type(f.brisk({}, 5)), 'userdata')
err("bad argument #1 to '?' (cv.vision.feature expected, got number)", o.detect, 5, g) err("bad argument #1 to '?' (cv.vision.feature expected, got no value)", o.detect)
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o) err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o, 5)
err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, 5) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, {})
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.compute, o) err("bad argument #3 to '?' (table expected, got no value)", o.compute, o, g) err("bad argument #3 to '?' (table expected, got number)", o.compute, o, g, 5)
err("bad argument #-1 to '?' (table expected, got number)", o.compute, o, g, { 5 }) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { {} }) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { { x = 1 } })
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o) err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o, 5) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o, g, 5)
eq(select('#', o:detect(g)), 1) eq(select('#', o:compute(g, {})), 2) eq(select('#', o:detect_and_compute(g)), 2) eq(type(o:compute(g, {})), 'table')
eq(select('#', o:release()), 0) err("bad argument #1 to '?' (object has been released)", o.detect, o, g) eq(select('#', o:release()), 0)
-- the first picture: 114 keypoints and 64 columns, as the original printed
o = f.brisk()
local k, d = o:detect_and_compute(g)
eq(#k, 114) eq(tostring(d), 'cv.mat(64x114x1 uint8)')

-- ---------- options: NOT verified against the original (names after the library's BRISK::create, in the style of orb's options; the messages are those orb's options give) ----------
for _, n in ipairs { 'thresh', 'octaves', 'pattern_scale' } do err("bad argument #-1 to '?' (number expected, got table)", f.brisk, { [n] = {} }) end
for _, n in ipairs { 'patternScale', 'nOctaves', 'zzz' } do eq(type(f.brisk { [n] = {} }), 'userdata', n) end
err("bad argument #-1 to '?' (number has no integer representation)", f.brisk, { thresh = 1.5 }) eq(type(f.brisk { thresh = '12', pattern_scale = '1.5' }), 'userdata')

-- ---------- (B) the numbers of OpenCV 3.4.20 ----------
do local e = '114 20.221241,20.4468994,11.309763,224.402924,217.029572,0,-1 58.7879295,20.4698257,11.0896721,315.864655,217.68483,0,-1 20.4337788,20.2264881,11.4357262,225.617203,216.76944,0,-1 20,20,12,224.96228,194.444336,0,-1 '
  .. '59,20,11.4881496,315.705536,194.61496,0,-1 ' eq(kps(k):sub(1, #e), e) end
do local e = 'cv.mat(64x114x1 uint8)\n80ffffe3010000000000000000c7bfffbefbc0210c00000000000000000000801967bcf18e118318000000000000000000000040bb4d4202d168000000000000\n' eq(hex(d):sub(1, #e), e) end
eq(hash(kps(k)), 1016821143) eq(hash(hex(d)), 764439761)
eq(math.type(k[1].octave), 'integer') eq(math.type(k[1].class_id), 'integer') eq(math.type(k[1].x), 'float') eq(math.type(k[1].response), 'float')
do local n = 0 for _ in pairs(k[1]) do n = n + 1 end eq(n, 7) end
-- a picture, a colour matrix and the grey matrix are the same picture; detect gives the keypoints of detect_and_compute
eq(kps(o:detect(im)), kps(k)) eq(kps(o:detect(cv.from_image(im))), kps(k)) eq(kps(o:detect(g)), kps(k))
-- compute of the keypoints detect gave = both at once (the library finds the angle again from the picture)
do local k2, d2 = o:compute(g, o:detect(g)) eq(kps(k2), kps(k)) eq(hex(d2), hex(d)) end
-- textured pictures: count, hash of the keypoints, hash of the descriptors, each as the library printed them on the PC
local function mask_of(t, m) if not m then return nil end local w, h = t:size() local r = cv.mat.zeros(h, w, 'uint8') for y = m[2], m[4] - 1 do for x = m[1], m[3] - 1 do r:set(y, x, 255) end end return r end
local function one(t, opt, m) local kk, dd = f.brisk(opt):detect_and_compute(t, mask_of(t, m)) return #kk .. ' ' .. hash(kps(kk)) .. ' ' .. hash(hex(dd)) end
local function det(t, opt, m) local kk = f.brisk(opt):detect(t, mask_of(t, m)) return #kk .. ' ' .. hash(kps(kk)) end
local t320 = tex(320, 240, 7)
eq(one(t320), '351 900073419 1790496041') eq(det(t320), '351 900073419')
eq(one(t320, nil, { 60, 50, 260, 200 }), '254 1883095589 2004770759') eq(det(t320, nil, { 60, 50, 260, 200 }), '254 1883095589')                      -- a mask
eq(one(tex(401, 233, 99), { thresh = 12, octaves = 2 }), '380 2026003821 657783386')
eq(one(tex(333, 777, 11), { thresh = 45, octaves = 5, pattern_scale = 1.5 }), '249 1526369026 820797542')
eq(one(tex(640, 480, 5), { octaves = 0 }), '188 97349670 2128740847')                                                                              -- one layer: no search across sizes
eq(one(tex(640, 480, 5), { octaves = 1, pattern_scale = 0.6 }), '281 268402792 23683912')
eq(one(tex(500, 375, 31), { octaves = 4, thresh = 20, pattern_scale = 2.25 }), '270 1375254641 462018282')
eq(one(tex(97, 131, 21), { thresh = 5 }), '32 1288401317 936400946') eq(det(tex(97, 131, 21), { thresh = 1, octaves = 2 }), '556 1199798836')
eq(one(tex(321, 243, 41), { octaves = 4 }), '309 1440317529 1631675103')                                                                           -- sizes that do not divide by 2 and 3
eq(one(tex(359, 361, 45), { octaves = 5, thresh = 10 }, { 0, 0, 180, 361 }), '189 1199370676 2025089749')
eq(one(tex(640, 480, 5), { pattern_scale = 8 }), '67 953686658 983656636') eq(one(tex(300, 200, 6), { pattern_scale = 0.03 }), '446 831417748 446174839')
eq(one(tex(64, 48, 9), { thresh = 0, octaves = 1 }), '49 1057449473 396166898') eq(one(tex(40, 30, 9), { thresh = -3, octaves = 2 }), '1 686685730 1146113984')
eq(one(t320, { thresh = '30', octaves = 3.0 }), '351 900073419 1790496041')
-- compute with keypoints of a script: the order is kept, the angle is found again, the size chooses the size of the pattern (0 and nonsense: the smallest), keypoints whose pattern would leave the
-- picture are dropped; octave, response and class_id pass through
do local t = tex(250, 190, 77) local b = f.brisk { thresh = 15 } local kk = b:detect(t) local r = {}
  for i = #kk, 1, -1 do local p = kk[i] if (i - 1) % 3 == 0 then p.size = 0 p.angle = 5 end if (i - 1) % 7 == 0 then p.x = f32(p.x + f32(0.37)) end r[#r + 1] = p end
  local k2, d2 = b:compute(t, r) eq(#k2 .. ' ' .. hash(kps(k2)) .. ' ' .. hash(hex(d2)), '233 684466500 1173722157')
  local function grid(opt) local q, n = {}, 0 for y = 2, 189, 9 do for x = 2, 249, 11 do q[#q + 1] = { x = x + 0.25 * (n % 4), y = y + 0.5 * (n % 2), size = 5 + n % 56, angle = n % 360, response = n, octave = n % 5, class_id = n } n = n + 1 end end
    local k3, d3 = f.brisk(opt):compute(t, q) return #k3 .. ' ' .. hash(kps(k3)) .. ' ' .. hash(hex(d3)) end
  eq(grid(), '161 2043153915 2077350609') eq(grid { pattern_scale = 0.4 }, '314 2130921797 260725864')
  local k4 = b:compute(t, { { x = 3, y = 3 }, { x = 0 / 0, y = 50 }, { x = 120, y = 90, size = 1 / 0 }, { x = 120, y = 90, size = 12, class_id = 9 } }) eq(#k4, 1) eq(k4[1].class_id, 9) end
-- no keypoints: {} and a matrix without rows. The library alone gives 0 rows of 64 columns here; the matrix is the one observed for orb on the original (0 x 0). NOT verified for brisk.
for _, c in ipairs { { tex(40, 40, 2), { octaves = 2, thresh = 8 } }, { tex(7, 7, 2), { octaves = 1 } }, { tex(6, 6, 8) }, { cv.mat.zeros(90, 120, 'uint8') }, { tex(200, 150, 4), { thresh = 300 } }, { tex(900, 900, 6), { pattern_scale = 30, thresh = 50 } } } do
  local kk, dd = f.brisk(c[2]):detect_and_compute(c[1]) eq(#kk, 0) eq(tostring(dd), 'cv.mat(0x0x1 uint8)') end
eq(#f.brisk { octaves = 0 }:detect(tex(5, 9, 2)), 0)
-- a picture that vanishes inside the pyramid: the library's sentence (its text and place are the library's; that the original passes it on as orb's and flann's errors is NOT verified)
local P = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/'
err(P .. "imgproc/src/resize.cpp:4055: error: (-215:Assertion failed) inv_scale_x > 0 in function 'resize'\n", function() return f.brisk():detect(tex(5, 9, 2)) end)
err(P .. "imgproc/src/resize.cpp:4055: error: (-215:Assertion failed) inv_scale_x > 0 in function 'resize'\n", function() return f.brisk { octaves = 9 }:detect_and_compute(tex(199, 151, 8)) end)
-- options that make no sense end, they do not hang: a pattern of size 0 has no pairs (the keypoints are the library's), a negative one is mirrored
do local kk, dd = f.brisk { pattern_scale = 0 }:detect_and_compute(tex(200, 150, 4)) eq(#kk .. ' ' .. hash(kps(kk)), '305 21116578') eq(tostring(dd), 'cv.mat(0x0x1 uint8)') end
for _, opt in ipairs { { pattern_scale = -1 }, { pattern_scale = 0 / 0 }, { pattern_scale = 1 / 0 }, { thresh = 2147483647 }, { thresh = -2147483648, octaves = 0 }, { octaves = -2147483648 } } do eq(type(f.brisk(opt):detect_and_compute(tex(60, 50, 3))), 'table') end
eq(pcall(function() return f.brisk { octaves = -1 }:detect(g) end), false)
-- the descriptors go to the matchers
do local a, b = tex(200, 160, 3), tex(200, 160, 4) local _, da = f.brisk():detect_and_compute(a) local _, db = f.brisk():detect_and_compute(b)
  local x, y = f.flann_matcher('lsh'):match(da, db), f.bf_matcher('hamming'):match(da, db) eq(#x, #y) for i = 1, #x do eq(x[i].distance, y[i].distance, i) end
  local s = f.bf_matcher('hamming'):match(da, da) for i = 1, #s do eq(s[i].distance, 0, i) end end
print('observed_cv_brisk ok')
