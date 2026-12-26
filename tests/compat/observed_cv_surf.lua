-- image.cv xfeatures2d.surf. Three sources, kept apart:
--  (A) what the original 1.3.8-20261225 answered on 2026-12-26 (iPhone 6s; one constructor call for each script): marked "original"; every keypoint (9 digits) and descriptor by hash;
--  (B) surf.cpp of opencv_contrib 3.4.20 on the PC, built with clang and fused multiply-add against OpenCV 3.4.20: every other number below is what that build prints;
--  (C) not asked on the original: marked UNVERIFIED.
local cv = require('image.cv')
local f = cv.xfeatures2d
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, fn, ...) local ok, e = pcall(fn, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function kps(k) local r = { #k } for i = 1, #k do local p = k[i] r[#r + 1] = ('%.9g,%.9g,%.9g,%.9g,%.9g,%s,%s'):format(p.x, p.y, p.size, p.angle, p.response, tostring(p.octave), tostring(p.class_id)) end return table.concat(r, ' ') end
local function hex(m) local w, h = m:size() local o = { tostring(m) } for y = 0, h - 1 do local r = {} for x = 0, w - 1 do local q = m:get(y, x) r[#r + 1] = math.type(q) == 'integer' and ('%02x'):format(q) or ('%.9g '):format(q) end o[#o + 1] = table.concat(r) end return table.concat(o, '\n') end
local function hash(s) local h = 0 for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end return h end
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

-- ---------- the object ----------
local o = f.surf() local mt = getmetatable(o) eq(type(o), 'userdata') eq(mt.__name, 'cv.vision.feature') eq(mt.__index, mt) eq(mt, getmetatable(cv.features2d.orb())) eq(cv.surf, nil) eq(cv.features2d.surf, nil)
err("bad argument #1 to '?' (table expected, got number)", f.surf, 1) err("bad argument #1 to '?' (table expected, got string)", f.surf, 'x') err("bad argument #1 to '?' (table expected, got boolean)", f.surf, true)
eq(type(f.surf(nil)), 'userdata') eq(type(f.surf({}, 5)), 'userdata')
do local seen = {} f.surf(setmetatable({}, { __index = function(_, k) seen[#seen + 1] = k end })) eq(table.concat(seen, ' '), 'octaves octave_layers hessian_threshold extended upright') end      -- original: the keys asked for, in this order
err("bad argument #1 to '?' (cv.vision.feature expected, got number)", o.detect, 5, g) err("bad argument #1 to '?' (cv.vision.feature expected, got no value)", o.detect)
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, 5)
err("bad argument #3 to '?' (table expected, got no value)", o.compute, o, g) err("bad argument #-1 to '?' (table expected, got number)", o.compute, o, g, { 5 }) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { { x = 1 } })
eq(select('#', o:detect(g)), 1) eq(select('#', o:compute(g, {})), 2) eq(select('#', o:detect_and_compute(g)), 2)
eq(select('#', o:release()), 0) err("bad argument #1 to '?' (object has been released)", o.detect, o, g) eq(select('#', o:release()), 0)

-- ---------- (A) numbers of the original ----------
local function all(k, d) return #k .. ' ' .. hash(kps(k)) .. ' ' .. tostring(d) .. ' ' .. hash(hex(d)) end
o = f.surf() local k, d = o:detect_and_compute(g)
local first = '21 23.5095444,45.4904556,20,280.704163,16132.9502,0,-1 55.4904556,45.4904556,20,259.295837,16132.9502,0,-1 23.5095444,23.5095444,20,79.2958374,16132.9502,0,-1' eq(kps(k):sub(1, #first), first)
eq(all(k, d), '21 491183284 cv.mat(64x21x1 float32) 15986605') eq(('%.9g %.9g %.9g'):format(d:get(0, 20), d:get(0, 21), d:get(0, 25)), '0.18682383 0.188028812 0.426403701')
eq(math.type(k[1].octave), 'integer') eq(math.type(k[1].class_id), 'integer') eq(math.type(k[1].x), 'float') eq(math.type(d:get(0, 0)), 'float')
eq(kps(o:detect(im)), kps(k)) eq(kps(o:detect(g)), kps(k)) do local k2, d2 = o:compute(g, k) eq(kps(k2), kps(k)) eq(hex(d2), hex(d)) end
eq(all(f.surf({ extended = true }):detect_and_compute(g)), '21 491183284 cv.mat(128x21x1 float32) 735537759') eq(all(f.surf({ upright = true }):detect_and_compute(g)), '21 1998958377 cv.mat(64x21x1 float32) 1407189738')
eq(all(f.surf({ octaves = 2, octave_layers = 4, hessian_threshold = 500 }):detect_and_compute(g)), '22 2086147737 cv.mat(64x22x1 float32) 1986770125') eq(all(o:detect_and_compute(tex(320, 240, 7))), '303 749016122 cv.mat(64x303x1 float32) 440677973')
eq(all(f.surf({ octaves = 3, octave_layers = 5, hessian_threshold = 5, extended = true }):detect_and_compute(tex(333, 177, 11))), '505 949365170 cv.mat(128x505x1 float32) 981513072')
do local mask = cv.mat.zeros(120, 160, 'uint8') for y = 10, 59 do for x = 70, 139 do mask:set(y, x, 255) end end eq(all(o:detect_and_compute(g, mask)), '14 1194359935 cv.mat(64x14x1 float32) 1577193125') end
-- no keypoints: no matrix at all (0x0x1 uint8); keypoints that all had to go: 0x0x1 float32
eq(tostring(select(2, o:detect_and_compute(cv.mat.zeros(64, 64, 'uint8')))), 'cv.mat(0x0x1 uint8)') eq(tostring(select(2, o:compute(g, {}))), 'cv.mat(0x0x1 uint8)')
do local k2, d2 = o:compute(g, { { x = -500, y = 10, size = 20 } }) eq(#k2, 0) eq(tostring(d2), 'cv.mat(0x0x1 float32)') end
-- keypoints of the script: the direction is computed anew; too small ones (size below 1.875) get 0, a window smaller than 21 pixels is enlarged, one too large for the picture is dropped
do local k2, d2 = o:compute(g, { { x = 10, y = 10, size = 5, angle = 0 }, { x = 30.5, y = 40.25, size = 7, angle = 33, octave = 2 }, { x = 100, y = 60, size = 12, angle = 350, response = 1, octave = 1, class_id = 3 }, { x = 60, y = 60, size = 7.5 }, { x = 60, y = 61, size = 24.1 } })
  eq(kps(k2), '5 10,10,5,0,0,0,-1 30.5,40.25,7,0,0,2,-1 100,60,12,90,1,1,3 60,60,7.5,0,0,0,-1 60,61,24.1000004,251.268951,0,0,-1') eq(hash(hex(d2)), 330125778)
  local k3, d3 = o:compute(g, { { x = 50, y = 50 }, { x = 120.5, y = 30, size = 1.8 }, { x = 90, y = 40, size = 3 }, { x = 30, y = 40, size = 300 } }) eq(kps(k3), '3 50,50,1,0,0,0,-1 120.5,30,1.79999995,0,0,0,-1 90,40,3,0,0,0,-1') eq(tostring(d3), 'cv.mat(64x3x1 float32)') eq(hash(hex(d3)), 592362674) end

-- ---------- (B) numbers of the library ----------
local function one(t, opt, mask) local kk, dd = f.surf(opt):detect_and_compute(t, mask) return #kk .. ' ' .. hash(kps(kk)) .. ' ' .. hash(hex(dd)) end
eq(one(tex(401, 233, 99)), '364 37341869 927231728') eq(one(tex(320, 240, 7), { upright = true, extended = true, hessian_threshold = 10 }), '502 1930989865 973104')
eq(one(tex(257, 131, 6), { octaves = 6, octave_layers = 5, hessian_threshold = 5 }), '257 1636003478 859171582') eq(one(tex(201, 133, 5), { octaves = 1, octave_layers = 1, hessian_threshold = 0 }), '105 162860054 321238759')
eq(one(tex(200, 300, 8), { octave_layers = 30, octaves = 2 }), '390 2102963807 1806264496') eq(one(tex(31, 29, 2), { hessian_threshold = 0 }), '1 589864351 2007450537')
do local mask = cv.mat.zeros(240, 320, 'uint8') for y = 50, 199 do for x = 60, 259 do mask:set(y, x, 255) end end eq(one(tex(320, 240, 7), { hessian_threshold = 5 }, mask), '327 2122075131 1941582135') end
do local r = {} for i = 1, 400 do r[i] = { x = i * 37 % 220 - 9.3, y = i * 53 % 120 - 11.7, size = i * 0.05 + 0.36 } end local t = tex(200, 90, 9)
  local k2, d2 = o:compute(t, r) eq(#k2 .. ' ' .. hash(kps(k2)) .. ' ' .. hash(hex(d2)), '328 1145428209 1456673523') k2, d2 = f.surf({ upright = true, extended = true }):compute(t, r) eq(#k2 .. ' ' .. hash(kps(k2)) .. ' ' .. hash(hex(d2)), '400 1081656638 406579648') end
eq(#f.surf():detect(cv.mat.zeros(1, 1, 'uint8')), 0) eq(#f.surf():detect(tex(5, 300, 4)), 0) eq(#f.surf({ octaves = 2147483647, octave_layers = 2147483647, hessian_threshold = 1e300 }):detect(tex(100, 100, 1)), 0)
-- the library's sentences (UNVERIFIED on the original, which may check the options itself)
local Q = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/'
for _, c in ipairs { { { octaves = 0 }, 933, 'nOctaves > 0' }, { { octave_layers = 0 }, 934, 'nOctaveLayers > 0' }, { { hessian_threshold = -1 }, 932, 'hessianThreshold >= 0' } } do local z = f.surf(c[1]) err(Q .. ("xfeatures2d/src/surf.cpp:%d: error: (-215:Assertion failed) %s in function 'detectAndCompute'\n"):format(c[2], c[3]), z.detect, z, g) end
err(Q .. "imgproc/src/resize.cpp:4052: error: (-215:Assertion failed) !ssize.empty() in function 'resize'\n", o.compute, o, g, { { x = 50, y = 50, size = 0.3 } })
-- ---------- (C) ours (UNVERIFIED): values of another type, a mask of another size, sizes that are no sizes ----------
for _, n in ipairs { 'octaves', 'octave_layers', 'hessian_threshold' } do err("bad argument #-1 to '?' (number expected, got table)", f.surf, { [n] = {} }) end for _, n in ipairs { 'extended', 'upright' } do err("bad argument #-1 to '?' (boolean expected, got number)", f.surf, { [n] = 1 }) end
err("bad argument #3 to '?' (expected matching uint8 mask)", o.detect, o, g, cv.mat.zeros(10, 10, 'uint8'))
for _, v in ipairs { 0 / 0, 1 / 0, -1 / 0, 1e30, -5, 0 } do for _, u in ipairs { false, true } do local z = f.surf { upright = u } pcall(z.compute, z, g, { { x = v, y = 50, size = 9 }, { x = 50, y = v, size = 9 } }) pcall(z.compute, z, g, { { x = 50, y = 50, size = v } }) end end
print('observed_cv_surf ok')
