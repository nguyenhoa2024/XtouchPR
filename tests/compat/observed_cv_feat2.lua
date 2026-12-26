-- image.cv features2d.orb and flann_matcher. Two sources, kept apart:
--  (A) what the original 1.3.8-20261225 answered on 2026-12-26 (iPhone 6s) before its service went down: the objects, their methods, the messages for wrong arguments, the option names of orb;
--  (B) numbers of OpenCV 3.4.20 itself (the library the original links), built on the PC with clang, fused multiply-add as on arm64: the same pictures give these keypoints and descriptors.
--      The original printed 14 keypoints and 32 columns for the first picture (2026-12-25); on 2026-12-26 its keypoints, descriptors and all the hashes below were asked and are the same digit by digit.
local cv = require('image.cv')
local f = cv.features2d
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, fn, ...) local ok, e = pcall(fn, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function kps(k) local r = { #k } for i = 1, #k do local p = k[i] r[#r + 1] = ('%.9g,%.9g,%.9g,%.9g,%.9g,%s,%s'):format(p.x, p.y, p.size, p.angle, p.response, tostring(p.octave), tostring(p.class_id)) end return table.concat(r, ' ') end
local function hex(m) local w, h = m:size() local o = { tostring(m) } for y = 0, h - 1 do local r = {} for x = 0, w - 1 do local q = m:get(y, x) r[#r + 1] = math.type(q) == 'integer' and ('%02x'):format(q) or ('%.9g '):format(q) end o[#o + 1] = table.concat(r) end return table.concat(o, '\n') end
local function hash(s) local h = 0 for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end return h end
-- the picture of observed_cv_feat.lua (blobs) and a textured one: random rectangles and discs over a gradient, a little noise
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
local o = f.orb() local mt = getmetatable(o) eq(type(o), 'userdata') eq(mt.__name, 'cv.vision.feature') eq(mt.__index, mt)
do local ks = {} for k, v in pairs(mt) do ks[#ks + 1] = k .. ':' .. type(v) end table.sort(ks) eq(table.concat(ks, ' '), '__gc:function __index:table __name:string compute:function detect:function detect_and_compute:function release:function') end
eq(cv.orb, nil) eq(cv.flann_matcher, nil)
err("bad argument #1 to '?' (table expected, got number)", f.orb, 1) err("bad argument #1 to '?' (table expected, got string)", f.orb, 'x') err("bad argument #1 to '?' (table expected, got boolean)", f.orb, true)
eq(type(f.orb(nil)), 'userdata') eq(type(f.orb({}, 5)), 'userdata')
for _, k in ipairs { 'max_features', 'scale_factor', 'levels', 'fast_threshold' } do err("bad argument #-1 to '?' (number expected, got table)", f.orb, { [k] = {} }) end
for _, k in ipairs { 'nfeatures', 'n_features', 'features', 'nlevels', 'n_levels', 'edge_threshold', 'first_level', 'wta_k', 'WTA_K', 'score_type', 'patch_size', 'scaleFactor', 'fastThreshold', 'zzz' } do eq(type(f.orb { [k] = {} }), 'userdata', k) end      -- not read
err("bad argument #1 to '?' (cv.vision.feature expected, got number)", o.detect, 5, g) err("bad argument #1 to '?' (cv.vision.feature expected, got no value)", o.detect)
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o) err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o, 5)
err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, 5) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, {})
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.compute, o) err("bad argument #3 to '?' (table expected, got no value)", o.compute, o, g) err("bad argument #3 to '?' (table expected, got number)", o.compute, o, g, 5)
err("bad argument #-1 to '?' (table expected, got number)", o.compute, o, g, { 5 }) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { {} }) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { { x = 1 } })
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o) err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o, 5) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect_and_compute, o, g, 5)
eq(select('#', o:detect(g)), 1) eq(select('#', o:compute(g, {})), 2) eq(select('#', o:detect_and_compute(g)), 2) eq(type(o:compute(g, {})), 'table')
eq(select('#', o:release()), 0) err("bad argument #1 to '?' (object has been released)", o.detect, o, g) eq(select('#', o:release()), 0)
do -- original, 2026-12-26: options in the order they are read, which are refused, and what a keypoint of the script may leave out
  local o = f.orb() local seen = {} f.orb(setmetatable({}, { __index = function(_, k) seen[#seen + 1] = k end })) eq(table.concat(seen, ' '), 'max_features levels scale_factor fast_threshold')
  for _, op in ipairs { { max_features = 0 }, { max_features = -1 }, { levels = 0 }, { scale_factor = 1 }, { fast_threshold = -1 } } do err("bad argument #1 to '?' (invalid ORB options)", f.orb, op) end
  err("bad argument #-1 to '?' (number has no integer representation)", f.orb, { levels = 1.5 })
  eq(#f.orb({ fast_threshold = 300 }):detect(g), 13) eq(#f.orb({ fast_threshold = 44 }):detect(g), 13) eq(#f.orb({ fast_threshold = 255 }):detect(g), 0)
  for _, p in ipairs { { x = 80, y = 60 }, { 80, 60 } } do local k, d = o:compute(g, { p }) eq(#k, 1) eq(k[1].size, 1) eq(k[1].angle, -1) eq(k[1].octave, 0) eq(k[1].class_id, -1) eq(d:get(0, 0), 0x39) end
  err("bad argument #-1 to '?' (number has no integer representation)", o.compute, o, g, { { x = 80, y = 60, octave = 1.5 } }) err("bad argument #-1 to '?' (number has no integer representation)", o.compute, o, g, { { x = 80, y = 60, class_id = 1.5 } })
  err("bad argument #-1 to '?' (number expected, got boolean)", o.compute, o, g, { { x = 80, y = 60, angle = true } })
end
-- no keypoints: {} and a matrix without rows (seen on the original for a 64 x 64 picture)
do local k, d = f.orb():detect_and_compute(cv.mat.zeros(64, 64, 'uint8')) eq(#k, 0) eq(tostring(d), 'cv.mat(0x0x1 uint8)') end

-- ---------- (B) the numbers of OpenCV 3.4.20 ----------
o = f.orb()
local k, d = o:detect_and_compute(g)
eq(#k, 14) eq(tostring(d), 'cv.mat(32x14x1 uint8)')                                             -- as the original printed
eq(kps(k), '14 122,36,31,282.738708,0.0199920647,0,-1 40,71,31,270,3.7555285e-06,0,-1 35,72,31,249.224197,1.34469792e-05,0,-1 45,72,31,290.775818,1.34469792e-05,0,-1 53,80,31,339.224182,1.34469792e-05,0,-1 54,85,31,0,3.7555285e-06,0,-1 '
  .. '90,43.2000008,37.2000008,296.078003,0.002203902,1,-1 98.4000015,43.2000008,37.2000008,258.799988,0.0023209895,1,-1 57.6000023,48,37.2000008,225.710098,0.00451798784,1,-1 39.6000023,70.8000031,37.2000008,269.156738,-3.45680792e-06,1,-1 '
  .. '44.4000015,72,37.2000008,289.602631,7.30184593e-06,1,-1 52.8000031,80.4000015,37.2000008,340.836243,6.28422595e-06,1,-1 57.6000023,47.5200005,44.6400032,225.233948,0.00345407147,2,-1 44.6400032,72,44.6400032,291.053864,5.65516939e-06,2,-1')
eq(hex(d), table.concat({ 'cv.mat(32x14x1 uint8)', '6900d56d094ab9280ee87289d93e06e3c055fe202550cf9c4ceb67905bac4052', '002c02985483a24216007a0228c22040782a028002ba00ff34268a00150a3180', '000c02895483a24236005a0228ca2040782a028002ba00ff34268200150a3180',
  '200c02995483aa4216005a0228c22040782a138000ba02fe34268a08550a3180', '000c02895483a24236005a0228ca2040782a028002ba00ff34268200150a3180', '002c02985483a24216007a0228c22040782a028002ba00ff34268a00150a3180', '60203960044d4103602ca4081211003008944408086ae000c38930314008462a',
  '50211be122481110240422a99717005026956dc00041a100d1a1220120822763', '68303860214d5110698834089f17003084145d088860b000c3f9201042804223', '000d02895483a26216005a0228c22040782a02c002ba00ff34248200150a3188', '0a0d02885483aa461600580228c22040782b13c002ba00ff34248a80550a3188',
  '000d02985483a24216005a0228ca2040782b02c002ba00ff30248a00150a3088', '68303860204d5110698834089f17003084145d088860b000c3f9201042804223', '0a0d02885593aa6714005c0228ca22c4782a93c002ba00fd32658a89170e3988' }, '\n'))
eq(math.type(k[1].octave), 'integer') eq(math.type(k[1].class_id), 'integer') eq(math.type(k[1].x), 'float') eq(math.type(k[1].response), 'float')
do local n = 0 for _ in pairs(k[1]) do n = n + 1 end eq(n, 7) end
-- a picture, a colour matrix and the grey matrix are the same picture; detect, then compute = both at once
eq(kps(o:detect(im)), kps(k)) eq(kps(o:detect(cv.from_image(im))), kps(k)) eq(kps(o:detect(g)), kps(k))
do local k2, d2 = o:compute(g, o:detect(g)) eq(kps(k2), kps(k)) eq(hex(d2), hex(d))
  local rev = {} for i = #k, 1, -1 do rev[#rev + 1] = k[i] end local k3, d3 = o:compute(g, rev) eq(#k3, 14) eq(k3[1].octave, 0) eq(k3[14].octave, 2)          -- sorted by level, the order inside a level kept
  local k4, d4 = o:compute(g, { { x = 3, y = 3 }, k[1] }) eq(#k4, 1) eq(hex(d4), 'cv.mat(32x1x1 uint8)\n6900d56d094ab9280ee87289d93e06e3c055fe202550cf9c4ceb67905bac4052') end              -- nearer than 31 to the edge: dropped
-- textured pictures: count, hash of the keypoints, hash of the descriptors. The sets are those of the library on the PC; where more corners are found than wanted the order is the one libc++'s
-- nth_element leaves (the port was run against libc++ on 960 random lists), which the PC library (libstdc++) does not show.
local function one(w, h, seed, opt, mask) local t = tex(w, h, seed) local kk, dd = f.orb(opt):detect_and_compute(t, mask) return #kk .. ' ' .. hash(kps(kk)) .. ' ' .. hash(hex(dd)) end
eq(one(320, 240, 7), '427 307211100 287153156') eq(one(320, 240, 7, { max_features = 60 }), '56 1243760976 908485197')
eq(one(401, 233, 99, { scale_factor = 1.5, levels = 3, fast_threshold = 8 }), '341 1894565202 1715854348') eq(one(333, 777, 11, { max_features = 300, scale_factor = 1.1, levels = 20 }), '270 1910095833 470256869')
eq(one(320, 240, 7, { max_features = '60' }), '56 1243760976 908485197')
do local mask = cv.mat.zeros(240, 320, 'uint8') for y = 50, 199 do for x = 60, 259 do mask:set(y, x, 255) end end eq(one(320, 240, 7, nil, mask), '424 2057156432 1994558652') end
print('observed_cv_feat2 orb ok')

-- ---------- flann_matcher ----------
-- (A) the object is a cv.vision.matcher as bf_matcher gives; the names it takes
local m = f.flann_matcher() eq(getmetatable(m), getmetatable(f.bf_matcher())) eq(getmetatable(m).__name, 'cv.vision.matcher')
eq(type(f.flann_matcher('kdtree')), 'userdata') eq(type(f.flann_matcher('lsh')), 'userdata') eq(type(f.flann_matcher(nil)), 'userdata') eq(type(f.flann_matcher('kdtree', 5)), 'userdata')
err("bad argument #1 to '?' (invalid option '1')", f.flann_matcher, 1) err("bad argument #1 to '?' (invalid option 'x')", f.flann_matcher, 'x') err("bad argument #1 to '?' (string expected, got table)", f.flann_matcher, {})
for _, n in ipairs { 'KDTREE', 'linear', 'kmeans', 'composite', 'autotuned', 'hierarchical' } do err(("bad argument #1 to '?' (invalid option '%s')"):format(n), f.flann_matcher, n) end
-- (B) the library's index is approximate and not repeatable (the original gave other pairs from one call to the next); here: the true nearest rows, distances as FLANN computes them
local q = cv.mat.from_table(2, 5, 'float32', { 1, 2, 3, 4, 5, 9, 8, 7, 6, 5 }) local t = cv.mat.from_table(3, 5, 'float32', { 1, 2, 3, 4, 6, 9, 8, 7, 6, 1, 0, 0, 0, 0, 0 })
local function row(r) local s = {} for _, e in ipairs(r) do s[#s + 1] = ('%d:%d:%d:%.9g'):format(e.query_idx, e.train_idx, e.img_idx, e.distance) end return table.concat(s, ' ') end
do local r = m:knn_match(q, t, 3) eq(#r, 2) eq(row(r[1]), '1:1:1:1 1:3:1:7.41619825 1:2:1:11.6619034') eq(row(r[2]), '2:2:1:4 2:1:1:11 2:3:1:15.9687195') eq(row(m:match(q, t)), '1:1:1:1 2:2:1:4') end
-- single precision rows whose sums do not fit a float: all nine distances of each row as the library's FLANN gives them on the PC (sorted)
do local function f32(v) return (string.unpack('f', string.pack('f', v))) end local c = f32(0.37)
  local a, b = {}, {} for i = 0, 5 do for j = 0, 10 do a[#a + 1] = f32(((i * 37 + j * 91) % 1000) * c) end end for i = 0, 8 do for j = 0, 10 do b[#b + 1] = f32(((i * 53 + j * 17 + 5) % 1000) * c) end end
  local r = m:knn_match(cv.mat.from_table(6, 11, 'float32', a), cv.mat.from_table(9, 11, 'float32', b), 9) local function ds(x) local o = {} for _, e in ipairs(x) do o[#o + 1] = ('%.9g'):format(e.distance) end return table.concat(o, ' ') end
  eq(ds(r[1]), '287.25824 292.898651 296.150513 312.285278 343.095764 382.580017 428.3461 478.595276 532.058838') eq(ds(r[2]), '288.430145 289.672668 305.104462 332.757172 369.900116 413.986694 463.037842 515.638672 570.808716') end
local P = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/flann/'
eq(#m:knn_match(q, t, 4)[1], 3)                                                                   -- original, 2026-12-26: more neighbours than rows gives the rows there are
err("bad argument #3 to '?' (descriptor types and widths must match)", m.knn_match, m, q:astype('uint8'), t, 1)
err("bad argument #3 to '?' (descriptor types and widths must match)", m.knn_match, m, q, t:astype('uint8'), 1)
for kind, code in pairs { uint8 = 0, float64 = 6 } do err(P .. ("src/miniflann.cpp:315: error: (-210:Unsupported format or combination of formats) in function 'buildIndex_'\n> type=%d\n> "):format(code), m.knn_match, m, q:astype(kind), t:astype(kind), 1) end
err("bad argument #3 to '?' (descriptor types and widths must match)", m.knn_match, m, cv.mat.from_table(1, 4, 'float32', { 1, 2, 3, 4 }), t, 1)
err("bad argument #4 to '?' (k must be positive)", m.knn_match, m, q, t, 0)
local l = f.flann_matcher('lsh')
err(P .. "src/miniflann.cpp:315: error: (-210:Unsupported format or combination of formats) in function 'buildIndex_'\n> type=5\n> ", l.knn_match, l, q, t, 1)
do local r = l:knn_match(q:astype('uint8'), t:astype('uint8'), 2) eq(row(r[1]), '1:1:1:2 1:2:1:6') eq(row(r[2]), '2:2:1:1 2:1:1:7') end
-- descriptors of two pictures: the nearest rows are those bf_matcher finds
do local a, b = tex(200, 160, 3), tex(200, 160, 4) local _, da = f.orb():detect_and_compute(a) local _, db = f.orb():detect_and_compute(b)
  local x, y = l:match(da, db), f.bf_matcher('hamming'):match(da, db) eq(#x, #y) for i = 1, #x do eq(x[i].distance, y[i].distance, i) end end
m:release() err("bad argument #1 to '?' (object has been released)", m.match, m, q, t)
print('observed_cv_feat2 flann_matcher ok')
