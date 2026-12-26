-- image.cv features2d.sift. Three sources, kept apart:
--  (A) what the original 1.3.8-20261225 answered on 2026-12-26 (iPhone 6s): the object, its methods, the messages, the option names (one constructor call with a table whose __index noted the keys
--      asked for: max_features octave_layers contrast_threshold edge_threshold sigma), and numbers: marked "original" below, identical digit by digit or by hash;
--  (B) OpenCV 3.4.20 itself on the PC, built with clang, fused multiply-add, four numbers to a vector, v_reduce_sum in arm64's order: every case below is byte for byte what that build prints;
--  (C) not asked on the original: marked UNVERIFIED.
-- Keypoint sizes go through powf of the C library: on the textured picture 4 of 134 sizes of the original differ by one unit in the last place from the PC's (glibc); the hashes of keypoints of
-- textured pictures below are the PC's, the descriptor hashes are the same on both.
local cv = require('image.cv')
local f = cv.features2d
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

-- ---------- (A) the object (original) ----------
local o = f.sift() local mt = getmetatable(o) eq(type(o), 'userdata') eq(mt.__name, 'cv.vision.feature') eq(mt.__index, mt) eq(mt, getmetatable(f.orb())) eq(cv.sift, nil)
err("bad argument #1 to '?' (table expected, got number)", f.sift, 1) err("bad argument #1 to '?' (table expected, got string)", f.sift, 'x') err("bad argument #1 to '?' (table expected, got boolean)", f.sift, true)
eq(type(f.sift(nil)), 'userdata') eq(type(f.sift({}, 5)), 'userdata')
do local seen = {} f.sift(setmetatable({}, { __index = function(_, k) seen[#seen + 1] = k end })) table.sort(seen) eq(table.concat(seen, ' '), 'contrast_threshold edge_threshold max_features octave_layers sigma') end      -- the keys the original asks for
err("bad argument #1 to '?' (cv.vision.feature expected, got number)", o.detect, 5, g) err("bad argument #1 to '?' (cv.vision.feature expected, got no value)", o.detect)
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o) err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o, 5)
err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, 5) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, {})
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.compute, o) err("bad argument #3 to '?' (table expected, got no value)", o.compute, o, g) err("bad argument #3 to '?' (table expected, got number)", o.compute, o, g, 5)
err("bad argument #-1 to '?' (table expected, got number)", o.compute, o, g, { 5 }) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { {} }) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { { x = 1 } })
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o, g, 5)
eq(select('#', o:detect(g)), 1) eq(select('#', o:compute(g, {})), 2) eq(select('#', o:detect_and_compute(g)), 2)
eq(select('#', o:release()), 0) err("bad argument #1 to '?' (object has been released)", o.detect, o, g) eq(select('#', o:release()), 0)
-- no keypoints (original): {} and a matrix of 0 rows, 128 columns
do local k, d = f.sift():detect_and_compute(cv.mat.zeros(64, 64, 'uint8')) eq(#k, 0) eq(tostring(d), 'cv.mat(128x0x1 float32)') end

-- ---------- numbers ----------
o = f.sift()
local k, d = o:detect_and_compute(g)
-- original: all 104 keypoints digit by digit (the first three written out, the rest by hash) and the hash of all descriptors
eq(#k, 104) eq(tostring(d), 'cv.mat(128x104x1 float32)') eq(kps(k):sub(1, #'104 39.6310425,34.9841537,24.9145966,269.447205,0.111519918,6423298,-1 40.255909,84.255867,19.5227566,269.97818,0.0426138937,5440002,-1 73.5745926,32.7516594,17.2969456,175.818237,0.0386806428,13435138,-1'), '104 39.6310425,34.9841537,24.9145966,269.447205,0.111519918,6423298,-1 40.255909,84.255867,19.5227566,269.97818,0.0426138937,5440002,-1 73.5745926,32.7516594,17.2969456,175.818237,0.0386806428,13435138,-1') eq(hash(kps(k)), 1873992308) eq(hash(hex(d)), 1850834790)
eq(math.type(k[1].octave), 'integer') eq(math.type(k[1].class_id), 'integer') eq(math.type(k[1].x), 'float') eq(math.type(d:get(0, 0)), 'float')
eq(kps(o:detect(im)), kps(k)) eq(kps(o:detect(cv.from_image(im))), kps(k)) eq(kps(o:detect(g)), kps(k))
do local k2, d2 = o:compute(g, k) eq(kps(k2), kps(k)) eq(hex(d2), hex(d)) end
local function one(t, opt, mask) local kk, dd = f.sift(opt):detect_and_compute(t, mask) return #kk .. ' ' .. hash(kps(kk)) .. ' ' .. hash(hex(dd)) end
-- original (count, keypoints in the order libc++ leaves, descriptors): options and a mask on the same picture
eq(one(g, { max_features = 10, octave_layers = 4, sigma = 1.2 }):match('^14 %d+ 962181752$') and 14, 14)
eq(one(g, { contrast_threshold = 0.1, edge_threshold = 3 }):match('^(%d+) '), '99')
do local mask = cv.mat.zeros(120, 160, 'uint8') for y = 10, 59 do for x = 70, 139 do mask:set(y, x, 255) end end eq(one(g, nil, mask):match('^(%d+) '), '86') end
-- (B), descriptor hashes of the first and the sixth also original
eq(one(tex(320, 240, 7)), '134 1679884229 524760563') eq(one(tex(401, 233, 99)), '140 110485972 1530216074')
eq(one(tex(333, 177, 11), { octave_layers = 5, sigma = 1.2, contrast_threshold = 0.02, edge_threshold = 6 }), '266 1008585403 1050740248')
do local mask = cv.mat.zeros(240, 320, 'uint8') for y = 50, 199 do for x = 60, 259 do mask:set(y, x, 255) end end eq(one(tex(320, 240, 7), nil, mask), '76 1424795094 270296578') end
eq(one(tex(201, 133, 5), { sigma = 0.6 }), '1036 766918112 1815386485')                                    -- kernels of three and five numbers, odd width
eq(one(tex(127, 255, 8), { sigma = 0.25, octave_layers = 1, contrast_threshold = 0.01 }), '578 2055143364 1797464774')      -- descriptors of fewer than 128 samples (the library overruns a buffer there; the PC build was given room)
eq(one(tex(64, 64, 1)), '7 1577413222 1862228875') eq(one(tex(320, 240, 7), { sigma = '1.6', max_features = 0 }), '134 1679884229 524760563')
-- more keypoints than wanted: the set is the library's (the order is libc++'s, which the PC library does not show)
do local kk, dd = f.sift({ max_features = 60 }):detect_and_compute(tex(320, 240, 7)) local w = kps(kk) local ks, rs, n = {}, {}, 0 for s in w:gmatch('%S+') do n = n + 1 if n > 1 then ks[#ks + 1] = s end end
  local h = hex(dd) n = 0 for s in (h .. '\n'):gmatch('(.-)\n') do n = n + 1 if n > 1 then rs[#rs + 1] = s end end local idx = {} for i = 1, #ks do idx[i] = i end table.sort(idx, function(a, b) return ks[a] < ks[b] end)
  local a, b = { #ks }, { tostring(dd) } for _, i in ipairs(idx) do a[#a + 1] = ks[i] b[#b + 1] = rs[i] end eq(#ks .. ' ' .. hash(table.concat(a, ' ')) .. ' ' .. hash(table.concat(b, '\n')), '60 455550512 2072471648') end
-- compute of keypoints of the script: unchanged, one row each (the first: original). Without size a keypoint of the script has size 1 (seen with orb on the original, 2026-12-26). With size 0 or without angle (-1) the library adds outside its histogram and overruns a buffer; here
-- those additions are left out (UNVERIFIED on the original on purpose: it may crash there)
do local k2, d2 = o:compute(g, { { x = 10, y = 10, size = 5, angle = 0 }, { x = 30.5, y = 40.25, size = 7, angle = 33, octave = 257 }, { x = 100, y = 60, size = 12, angle = 350, response = 1, octave = 511, class_id = 3 } })
  eq(kps(k2), '3 10,10,5,0,0,0,-1 30.5,40.25,7,33,0,257,-1 100,60,12,350,1,511,3') eq(tostring(d2), 'cv.mat(128x3x1 float32)') eq(hash(hex(d2)), 102848335)
  local k3, d3 = o:compute(g, { { x = 50, y = 50, size = 0 }, { x = 60.5, y = 50, size = 0.7, angle = 77 }, { x = 100, y = 30, size = 9, octave = 1 }, { x = 100, y = 30, size = 9, angle = 400, octave = 255 } }) eq(#k3 .. ' ' .. hash(kps(k3)) .. ' ' .. hash(hex(d3)), '4 167882910 406328822')
  local k4 = o:compute(g, { { x = 50, y = 50 } }) eq(kps(k4), '1 50,50,1,-1,0,0,-1')
  local k4, d4 = o:compute(g, {}) eq(#k4, 0) eq(tostring(d4), 'cv.mat(128x0x1 float32)') end
-- the library's sentences (B; UNVERIFIED on the original)
local Q = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/'
err(Q .. "features2d/src/sift.dispatch.cpp:497: error: (-215:Assertion failed) firstOctave >= -1 && actualNLayers <= nOctaveLayers in function 'detectAndCompute'\n", o.compute, o, g, { { x = 10, y = 10, size = 5, angle = 0, octave = 254 } })
err(Q .. "features2d/src/sift.dispatch.cpp:497: error: (-215:Assertion failed) firstOctave >= -1 && actualNLayers <= nOctaveLayers in function 'detectAndCompute'\n", o.compute, o, g, { { x = 10, y = 10, size = 5, angle = 0, octave = 1536 } })
err(Q .. "imgproc/src/resize.cpp:4055: error: (-215:Assertion failed) inv_scale_x > 0 in function 'resize'\n", o.compute, o, g, { { x = 10, y = 10, size = 5, angle = 0, octave = 9 } })
do local z = f.sift { sigma = 0 } err(Q .. "imgproc/src/smooth.dispatch.cpp:294: error: (-215:Assertion failed) ksize.width > 0 && ksize.width % 2 == 1 && ksize.height > 0 && ksize.height % 2 == 1 in function 'createGaussianKernels'\n", z.detect, z, g) end
-- ours (UNVERIFIED): values that are no numbers, layers outside 1 ... 250, a mask of another size
for _, n in ipairs { 'max_features', 'octave_layers', 'contrast_threshold', 'edge_threshold', 'sigma' } do err("bad argument #-1 to '?' (number expected, got table)", f.sift, { [n] = {} }) end
err("bad argument #-1 to '?' (octave_layers out of range)", f.sift, { octave_layers = 0 }) err("bad argument #3 to '?' (expected matching uint8 mask)", o.detect, o, g, cv.mat.zeros(10, 10, 'uint8'))
eq(#f.sift():detect(cv.mat.zeros(1, 1, 'uint8')), 0) eq(#f.sift():detect(tex(5, 300, 4)), 0)
print('observed_cv_sift ok')
