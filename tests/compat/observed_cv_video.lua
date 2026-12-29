-- image.cv groups video and videoio (Lua/compat/image_cv_video.lua, image_cv_video.c).
-- Numbers: the table X holds what OpenCV 3.4.20 (the library the original 1.3.8-20261225 links), built on the PC, answers to the same calls on the same frames (tests/cvvideo: gen.lua, oracle.cpp); the
-- frames are made by the formulas below. The lines marked "original" are the answers recorded from the original itself on 2026-12-25 (docs/ORIGINAL-20261225.md, "video", "videoio").
-- The option names, the numbers they give and the lines marked "original" with a date were asked on 2026-12-26.
local cv = require('image.cv')
local v, vio = cv.video, cv.videoio
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function near(a, b, what, tol) tol = tol or 2e-3 if not (math.abs(a - b) <= tol + 1e-3 * math.abs(b)) then error(('%s: got %.9g, want %.9g'):format(what or '?', a, b), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local X = {
  a_lk = { 40.2473, 7.12406, 1, 2.30882, 13.4996, 12.2509, 1, 0, 50.7498, 17.3751, 1, 0, 24, 22.4999, 1, 0, 74.4334, 25.4947, 0, 0, 34.4989, 32.7502, 1, 0, 7.74921, 37.973, 1, 10.0431, 45.185, 43.3553, 1, 10.8781, 18.0767, 59.1291, 0, 0, 56.5698, 3.02766, 1, 13.2827, 28.7479, 10.3751, 1, 0.544218, 65.0118, 11.3695, 1, 16.8125, -30, 5, 0, 0, 74.5169, 55.0252, 0, 0, 3.00107, 1.99966, 1, 24.8911 },
  a_lk9 = { 40.2504, 7.12641, 1, 0, 13.5003, 12.2501, 1, 0, 50.7507, 17.3754, 1, 0, 24.0002, 22.501, 1, 0, 68.4816, 28.298, 0, 0, 34.4996, 32.75, 1, 0, 7.74852, 37.8743, 1, 0, 45.0009, 42.999, 1, 0, 19.1982, 46.2286, 1, 1.82369, 55.5132, 5.2595, 1, 0.506559, 28.7503, 10.3747, 1, 0, 63.7446, 10.3202, 1, 8.15394, -30, 5, 0, 0, 61.8949, 13.4075, 1, 14.689, 3.00251, 1.99854, 1, 29.4024 },
  b_lk0 = { 40.25, 55.1254, 1, 0, 77.5002, 108.252, 1, 0, 114.748, 41.3704, 1, 0, 150.407, 97.5421, 1, 1.68651, 29.2512, 27.6224, 1, 0, 66.4988, 80.7496, 1, 0, 103.75, 13.8754, 1, 0, 141, 67.0014, 1, 0, 18.2003, 121.861, 1, 5.48788, 55.501, 53.2494, 1, 0, 92.7508, 106.375, 1, 0, 129.999, 39.4999, 1, 0, -30, 5, 0, 0, 162.521, 132.322, 0, 0, 3.00183, 2.001, 1, 17.0816 },
  a_ecc_affine = { 0.9994839, 0.9980206, -9.482796e-05, 3.089066, -0.0003172965, 1.000252, 1.982151 },
  a_ecc_translation = { 0.9992078, 1, 0, 3.019395, 0, 1, 2.000516 },
  a_ecc_euclidean = { 0.999211, 0.9999999, -0.0003946883, 3.042177, 0.0003946883, 0.9999999, 1.975205 },
  a_ecc_homography = { 0.9983988, 0.986145, -0.003928655, 3.239485, -0.003762021, 0.9874001, 2.186449, -0.0001551925, -0.0001191959, 1 },
  b_ecc_affine = { 0.9999482, 0.9996299, -2.079576e-05, 3.041874, 0.0004689545, 0.999866, 1.973126 },
  a_fb = { 10, 10, 2.95481, 1.97283, 32, 24, 2.97768, 1.98604, 50, 40, 2.97972, 1.76335, 3, 45, 1.74211, 0.8276, 60, 2, 1.69214, 1.27773 },
  a_fb_mean = { 2.74614, 1.78269 },
  a_fbg = { 10, 10, 2.84696, 1.89226, 32, 24, 2.88867, 1.94476, 50, 40, 2.97171, 2.02648 },
  a_fbg_mean = { 2.25173, 1.4815 },
  a_fb1 = { 10, 10, 3.03898, 2.02384, 32, 24, 2.94259, 1.93869 },
  a_fb1_mean = { 2.42515, 1.56408 },
  b_fb = { 20, 20, 0.647608, 0.431044, 80, 60, 1.18334, 0.783479, 150, 110, 0.270303, 0.210848 },
  b_fb_mean = { 0.63881, 0.428192 },
  bg1_mog = { '0 1920 963781', '0 72 894558', '0 64 934060', '0 60 734797', '0 39 991474', '36 0 77759', '36 100 526595', '36 0 132839', '36 0 160379', '36 0 187919', '72 0 403378', '72 0 458458' },
  bg1_knn = { '1920 0 769793', '1920 0 769793', '1920 0 769793', '1920 0 769793', '207 12 106180', '196 23 271855', '108 211 814367', '123 130 728667', '120 100 182124', '120 100 273924', '120 100 365724', '120 57 611488' },
  bg1_mog2 = { '1920 0 769793', '72 0 843401', '67 0 638529', '64 0 282549', '41 0 295636', '36 0 77759', '136 0 92938', '36 0 132839', '36 0 160379', '36 0 187919', '36 0 215459', '36 0 242999' },
  bg1_knn2 = { '1920 0 769793', '1920 0 769793', '1920 0 769793', '1920 0 769793', '231 0 604723', '231 0 806683', '331 0 996282', '256 0 635744', '220 0 748470', '220 0 840270', '120 0 944431', '120 0 36228' },
  bg1_mogbg = { 722195, 670518, 608805, 575256, 596122, 598559, 701169, 733912, 768380, 781796, 735731, 734565 },
  bg1_knnbg = { 0, 0, 328852, 949929, 298115, 298115, 298115, 687437, 978499, 978499, 54367, 54367 },
  bg3_mog = { '0 1920 963781', '0 72 894558', '0 72 921990', '0 72 949422', '0 48 664952', '36 0 77759', '36 100 526595', '36 0 132839', '36 0 160379', '36 0 187919', '72 0 403378', '72 0 458458' },
  bg3_knn = { '1920 0 769793', '1920 0 769793', '1920 0 769793', '1920 0 769793', '264 0 62067', '264 0 264027', '264 100 887283', '168 100 411057', '120 100 182124', '120 100 273924', '120 100 365724', '120 48 880357' },
  bg3_mog2 = { '1920 0 769793', '72 0 843401', '72 0 898481', '72 0 953561', '48 0 366633', '36 0 77759', '136 0 92938', '36 0 132839', '36 0 160379', '36 0 187919', '36 0 215459', '36 0 242999' },
  bg3_knn2 = { '1920 0 769793', '1920 0 769793', '1920 0 769793', '1920 0 769793', '264 0 62067', '264 0 264027', '364 0 453626', '268 0 977403', '220 0 748470', '220 0 840270', '120 0 944431', '120 0 36228' },
  bg3_mogbg = { 683364, 794341, 937742, 78697, 212233, 213068, 329529, 179410, 131113, 54882, 893300, 802672 },
  bg3_knnbg = { 0, 0, 66325, 873600, 660514, 660514, 660514, 319672, 713276, 713276, 995525, 995525 },
}
do local ks = {} for k in pairs(v) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), 'background_subtractor_knn background_subtractor_mog2 calc_optical_flow_farneback calc_optical_flow_pyr_lk find_transform_ecc') end
do local ks = {} for k in pairs(vio) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), 'open_file open_writer') end
eq(cv.calc_optical_flow_pyr_lk, nil) eq(cv.find_transform_ecc, nil) eq(cv.open_file, nil)

local function frame(W, H, dx, dy, k) local t = {} for y = 0, H - 1 do for x = 0, W - 1 do local p, q = x - dx, y - dy t[#t + 1] = string.char(math.floor(128 + 50 * math.sin(p * 0.21 * k) + 40 * math.cos(q * 0.17 * k) + 30 * math.sin((p + q) * 0.11 * k) + 0.5)) end end
  return cv.mat.from_bytes(H, W, 'uint8', table.concat(t)) end
local a0, a1, b0, b1 = frame(64, 48, 0, 0, 1), frame(64, 48, 3, 2, 1), frame(160, 120, 0, 0, 0.5), frame(160, 120, 3, 2, 0.5)
local function pts_of(W, H) local p = {} for i = 1, 12 do p[i] = { x = (i * 37 % W) + i * 0.25, y = (i * 53 % H) + i * 0.125 } end p[13] = { x = -30, y = 5 } p[14] = { x = W - 1, y = H - 1 } p[15] = { x = 0, y = 0 } return p end

-- ---------- calc_optical_flow_pyr_lk ----------
local function lk(a, b, pts, o, want, what, with_err)
  local p, st, er = v.calc_optical_flow_pyr_lk(a, b, pts, o) eq(#p, #pts, what) eq(#st, #pts, what) eq(#er, #pts, what)
  for i = 1, #p do local w = 4 * i - 3
    eq(st[i], want[w + 2] == 1, what .. ' status ' .. i) eq(math.type(p[i].x), 'float') eq(math.type(er[i]), 'float')
    if st[i] then near(p[i].x, want[w], what .. ' x ' .. i) near(p[i].y, want[w + 1], what .. ' y ' .. i) end
    if st[i] or with_err then near(er[i], want[w + 3], what .. ' err ' .. i, 5e-3) end
  end
end
lk(a0, a1, pts_of(64, 48), nil, X.a_lk, 'lk') lk(a0, a1, pts_of(64, 48), {}, X.a_lk, 'lk {}')
lk(a0, a1, pts_of(64, 48), { window = 9, max_level = 2, max_iters = 10, epsilon = 0.03 }, X.a_lk9, 'lk 9')
lk(b0, b1, pts_of(160, 120), { max_level = 0 }, X.b_lk0, 'lk level 0')
do local p, st, er = v.calc_optical_flow_pyr_lk(a0, a1, {}) eq(#p, 0) eq(#st, 0) eq(#er, 0) end
do -- points as pairs
  local p = v.calc_optical_flow_pyr_lk(a0, a1, { { 37.25, 5.125 } }) local q = v.calc_optical_flow_pyr_lk(a0, a1, { { x = 37.25, y = 5.125 } }) eq(p[1].x, q[1].x) eq(p[1].y, q[1].y)
end
err("bad argument #1 to '?' (expected image_object or cv.mat)", v.calc_optical_flow_pyr_lk) err("bad argument #2 to '?' (expected image_object or cv.mat)", v.calc_optical_flow_pyr_lk, a0)
err("bad argument #3 to '?' (table expected, got no value)", v.calc_optical_flow_pyr_lk, a0, a1) err("bad argument #3 to '?' (table expected, got number)", v.calc_optical_flow_pyr_lk, a0, a1, 5)
err("bad argument #-1 to '?' (expected point {x,y})", v.calc_optical_flow_pyr_lk, a0, a1, { 5 }) err("bad argument #4 to '?' (table expected, got number)", v.calc_optical_flow_pyr_lk, a0, a1, {}, 5)
err("bad argument #-1 to '?' (number expected, got string)", v.calc_optical_flow_pyr_lk, a0, a1, {}, { max_level = 'x' }) err("bad argument #-1 to '?' (number has no integer representation)", v.calc_optical_flow_pyr_lk, a0, a1, {}, { max_level = 1.5 })
eq(pcall(v.calc_optical_flow_pyr_lk, a0, b0, {}), false) eq(pcall(v.calc_optical_flow_pyr_lk, a0:astype('float32'), a1:astype('float32'), {}), false) eq(pcall(v.calc_optical_flow_pyr_lk, a0, a1, {}, { window = 2000 }), false)
local ASSERT = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/%s: error: (-215:Assertion failed) %s in function \'%s\'\n'
err(ASSERT:format('video/src/lkpyramid.cpp:1259', 'maxLevel >= 0 && winSize.width > 2 && winSize.height > 2', 'calc'), v.calc_optical_flow_pyr_lk, a0, a1, {}, { window = 2 })
err("bad argument #2 to '?' (LK frames must have matching size, depth and channels)", v.calc_optical_flow_pyr_lk, a0, b0, {})
do -- original, 2026-12-26: the names each function reads, in this order; every other name is ignored
  local function reads(f) local seen = {} f(setmetatable({}, { __index = function(_, k) seen[#seen + 1] = tostring(k) end })) return table.concat(seen, ' ') end
  eq(reads(function(o) v.calc_optical_flow_pyr_lk(a0, a1, {}, o) end), 'window max_level max_iters epsilon min_eigen_threshold') eq(reads(function(o) v.calc_optical_flow_farneback(a0, a1, o) end), 'pyr_scale levels window iterations poly_n poly_sigma gaussian')
  eq(reads(function(o) v.find_transform_ecc(a0, a1, o) end), 'motion initial mask max_iters epsilon gauss_size')
  eq(reads(v.background_subtractor_mog2), 'history var_threshold detect_shadows') eq(reads(v.background_subtractor_knn), 'history dist2_threshold detect_shadows')
end
do -- original, 2026-12-26: a colour picture is followed with all its channels (made grey the answer would be 31.99985 20.00062)
  local function pic(dx) local i = image.new(64, 48) for y = 0, 47 do for x = 0, 63 do local p = x - dx i:set_color(x, y, ((p * 7) % 256) << 16 | ((y * 5) % 256) << 8 | ((p * 3 + y) % 256)) end end return i end
  local i0, i1 = pic(0), pic(2) local p = v.calc_optical_flow_pyr_lk(i0, i1, { { x = 30, y = 20 } }) eq(('%.7g %.7g'):format(p[1].x, p[1].y), '32 20') i0:destroy() i1:destroy()
end

-- ---------- find_transform_ecc ----------
local function ecc(a, b, o, want, what) local rho, w = v.find_transform_ecc(a, b, o) near(rho, want[1], what .. ' rho', 1e-5) local cols, rows = w:size() eq(cols, 3, what) eq(rows, (#want - 1) // 3, what) eq(tostring(w), ('cv.mat(3x%dx1 float32)'):format(rows))
  for i = 2, #want do near(w:get((i - 2) // 3, (i - 2) % 3), want[i], what .. ' ' .. i) end end
ecc(a0, a1, nil, X.a_ecc_affine, 'ecc') ecc(a0, a1, {}, X.a_ecc_affine, 'ecc {}') ecc(a0, a1, { motion = 'affine' }, X.a_ecc_affine, 'ecc affine') ecc(a0, a1, { motion = 'translation' }, X.a_ecc_translation, 'ecc translation')
ecc(a0, a1, { motion = 'euclidean' }, X.a_ecc_euclidean, 'ecc euclidean') ecc(a0, a1, { motion = 'homography' }, X.a_ecc_homography, 'ecc homography') ecc(b0, b1, nil, X.b_ecc_affine, 'ecc 160x120')
ecc(a0:astype('float32'), a1:astype('float32'), nil, X.a_ecc_affine, 'ecc float32')
do -- a start and a mask
  local init = cv.mat.from_table(2, 3, 'float32', { 1, 0, 2.5, 0, 1, 1.5 }) local rho, w = v.find_transform_ecc(a0, a1, { motion = 'translation', initial = init }) near(w:get(0, 2), 3, 'ecc start x', 0.1) near(w:get(1, 2), 2, 'ecc start y', 0.1) eq(init:get(0, 2), 2.5)
  local mask = cv.mat.ones(48, 64, 'uint8') rho, w = v.find_transform_ecc(a0, a1, { motion = 'translation', mask = mask }) near(w:get(0, 2), X.a_ecc_translation[4], 'ecc mask x') near(w:get(1, 2), X.a_ecc_translation[7], 'ecc mask y')
end
do -- a picture without any structure: the library's own sentence
  local flat = cv.mat.zeros(48, 64, 'uint8') local rho, why = pcall(v.find_transform_ecc, flat, flat) eq(rho, false)
  eq(why, "OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/video/src/ecc.cpp:574: error: (-7:Iterations do not converge) NaN encountered. in function 'findTransformECC'\n")
end
err("bad argument #1 to '?' (expected image_object or cv.mat)", v.find_transform_ecc) err("bad argument #2 to '?' (expected image_object or cv.mat)", v.find_transform_ecc, a0) err("bad argument #3 to '?' (table expected, got number)", v.find_transform_ecc, a0, a1, 5)
err("bad argument #-1 to '?' (invalid option 'zzz')", v.find_transform_ecc, a0, a1, { motion = 'zzz' })
err(ASSERT:format('imgproc/src/smooth.dispatch.cpp:294', 'ksize.width > 0 && ksize.width % 2 == 1 && ksize.height > 0 && ksize.height % 2 == 1', 'createGaussianKernels'), v.find_transform_ecc, a0, a1, { gauss_size = 4 })
for i = 0, 3 do err(("bad argument #-1 to '?' (invalid option '%d')"):format(i), v.find_transform_ecc, a0, a1, { motion = i }) end err("bad argument #-1 to '?' (expected image_object or cv.mat)", v.find_transform_ecc, a0, a1, { mask = 5 })
do -- original, 2026-12-26: { gauss_size = 1 } and { initial =, max_iters = 1 }
  local function same(o, want) local rho, w = v.find_transform_ecc(a0, a1, o) near(rho, want[1], 'ecc rho', 1e-5) for i = 2, 7 do near(w:get((i - 2) // 3, (i - 2) % 3), want[i], 'ecc original ' .. i, 1e-4) end end
  same({ gauss_size = 1 }, { 0.9999998, 1.000049, 1.020446e-05, 2.998606, -7.676596e-05, 0.9994439, 2.0157 }) same({ initial = cv.mat.from_table(2, 3, 'float32', { 1, 0, 2.5, 0, 1, 1.5 }), max_iters = 1 }, { 0.9941233, 1.001606, -0.002699097, 3.058062, 0.006571399, 0.9991791, 1.855798 })
end

-- ---------- calc_optical_flow_farneback ----------
local function fb(a, b, o, want, mean, what)
  local f = v.calc_optical_flow_farneback(a, b, o) local w, h = f:size() eq(f:channels(), 2, what) eq(tostring(f), ('cv.mat(%dx%dx2 float32)'):format(w, h))
  for i = 1, #want, 4 do local d = f:get(want[i + 1], want[i]) near(d[1], want[i + 2], what .. ' dx ' .. i) near(d[2], want[i + 3], what .. ' dy ' .. i) end
  if not mean then return f end
  local sx, sy = 0, 0 for y = 0, h - 1 do for x = 0, w - 1 do local d = f:get(y, x) sx, sy = sx + d[1], sy + d[2] end end near(sx / (w * h), mean[1], what .. ' mean dx') near(sy / (w * h), mean[2], what .. ' mean dy')
  return f
end
local flow = fb(a0, a1, nil, X.a_fb, X.a_fb_mean, 'farneback') fb(a0, a1, {}, X.a_fb, X.a_fb_mean, 'farneback {}')
fb(a0, a1, { gaussian = true, window = 9, levels = 2, iterations = 2, poly_n = 7, poly_sigma = 1.5, pyr_scale = 0.6 }, X.a_fbg, X.a_fbg_mean, 'farneback gaussian')
fb(a0, a1, { levels = 0, window = 5, iterations = 1 }, X.a_fb1, X.a_fb1_mean, 'farneback one level') fb(b0, b1, nil, X.b_fb, X.b_fb_mean, 'farneback 160x120')
err("bad argument #1 to '?' (expected image_object or cv.mat)", v.calc_optical_flow_farneback) err("bad argument #2 to '?' (expected image_object or cv.mat)", v.calc_optical_flow_farneback, a0)
err("bad argument #3 to '?' (table expected, got number)", v.calc_optical_flow_farneback, a0, a1, 5)
for _, c in ipairs { { b0 }, { a1, { pyr_scale = 1 } } } do err(ASSERT:format('video/src/optflowgf.cpp:1116', 'prev0.size() == next0.size() && prev0.channels() == next0.channels() && prev0.channels() == 1 && pyrScale_ < 1', 'calc'), v.calc_optical_flow_farneback, a0, c[1], c[2]) end
err("bad argument #-1 to '?' (boolean expected, got number)", v.calc_optical_flow_farneback, a0, a1, { gaussian = 1 })
fb(a0, a1, { window = 9 }, { 10, 10, 2.95689, 1.97172, 32, 24, 2.9526, 1.97295, 50, 40, 2.96756, 1.97206, 3, 45, 1.00856, 0.26178, 60, 2, 1.08392, 1.01684 }, nil, 'farneback window, original')

-- ---------- original: the picture of observed_cv_feat.lua moved by (3, 2) ----------
local function big(w, h, dx, dy) local i = image.new(w, h) for yy = 0, h - 1 do for xx = 0, w - 1 do local x, y = xx - dx, yy - dy local c = 0x404040
  if x >= 20 and x < 60 and y >= 20 and y < 50 then c = 0xf0f0f0 end
  if x >= 80 and x < 130 and y >= 60 and y < 100 then c = 0x2040c0 end
  if (x - 40) * (x - 40) + (y - 85) * (y - 85) <= 196 then c = 0x000000 end
  if x >= 90 and x < 100 and y >= 15 and y < 45 then c = 0xffff00 end
  if x >= 110 and x < 150 and y >= 20 and y < 40 and (x // 5 + y // 5) % 2 == 0 then c = 0xffffff end
  i:set_color(xx, yy, c) end end return i end
do
  local i0, i1 = big(160, 120, 0, 0), big(160, 120, 3, 2)
  local p, st = v.calc_optical_flow_pyr_lk(i0, i1, { { x = 20, y = 20 } }) eq(st[1], true) eq(('%.6g %.6g'):format(p[1].x, p[1].y), '23.0001 22')                      -- original: (20, 20) -> (23.0001, 22)
  local rho, w = v.find_transform_ecc(i0, i1) eq(('%.6g'):format(rho), '0.999998') eq(tostring(w), 'cv.mat(3x2x1 float32)')                                              -- original: 0.999998, cv.mat(3x2x1 float32)
  -- OpenCV built for arm64 and this engine built for arm64 give all six digits of these (2026-12-28, tests/cvvideo); a PC build sums in another order
  local want = { 1.00003, 7.86246e-05, 2.99483, 1.47609e-06, 0.999908, 2.00306 } for i = 1, 6 do near(w:get((i - 1) // 3, (i - 1) % 3), want[i], 'original ecc ' .. i, 3e-5) end   -- original: [1.00003 7.86246e-05 2.99483; 1.47609e-06 0.999908 2.00306]
  eq(tostring(v.calc_optical_flow_farneback(i0, i1)), 'cv.mat(160x120x2 float32)')                                                                                        -- original: cv.mat(160x120x2 float32)
  local g0, g1 = cv.cvt_color(cv.from_image(i0), 'BGR2GRAY'), cv.cvt_color(cv.from_image(i1), 'BGR2GRAY') local q = v.calc_optical_flow_pyr_lk(g0, g1, { { x = 20, y = 20 } }) eq(q[1].x, p[1].x) eq(q[1].y, p[1].y)
  i0:destroy() i1:destroy()
end

-- ---------- background subtractors ----------
local BW, BH = 48, 40
local function bgframe(i, cn) local t = {} for y = 0, BH - 1 do for x = 0, BW - 1 do for c = 1, cn do local p = (x * 5 + y * 3 + c * 40) % 200 + 20
  if x >= 4 + 3 * i and x < 14 + 3 * i and y >= 10 and y < 22 then p = 250 - c * 30 end if x >= 30 and x < 40 and y >= 25 and y < 35 and i >= 6 then p = p * 0.7 // 1 end t[#t + 1] = string.char(p) end end end
  return cv.mat.from_bytes(BH, BW, cn == 1 and 'uint8' or 'uint8C3', table.concat(t)) end
local function mask_sum(m) eq(tostring(m), ('cv.mat(%dx%dx1 uint8)'):format(BW, BH)) local s, n255, n127, sum = m:bytes(), 0, 0, 0 for j = 1, #s do local q = s:byte(j) if q == 255 then n255 = n255 + 1 elseif q == 127 then n127 = n127 + 1 end sum = (sum + (j - 1) * q) % 1000003 end return ('%d %d %d'):format(n255, n127, sum) end
local function bg_sum(m) local s, sum = m:bytes(), 0 for j = 1, #s do sum = (sum + ((j - 1) % 251 + 1) * s:byte(j)) % 1000003 end return sum end
do local m = v.background_subtractor_mog2() local mt = getmetatable(m) eq(mt.__name, 'cv.vision.background') eq(mt.__index, mt) local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name apply get_background_image release')
  eq(m:get_background_image(), nil) eq(select('#', m:get_background_image()), 1) eq(getmetatable(v.background_subtractor_knn()), mt) end
for _, cn in ipairs { 1, 3 } do
  local mog, knn, mog2, knn2 = v.background_subtractor_mog2(), v.background_subtractor_knn({}), v.background_subtractor_mog2 { history = 5, var_threshold = 9, detect_shadows = false }, v.background_subtractor_knn { history = 3, dist2_threshold = 200, detect_shadows = false }
  for i = 0, 11 do
    local m = bgframe(i, cn) local what = ('bg %d frame %d '):format(cn, i)
    eq(mask_sum(mog:apply(m)), X['bg' .. cn .. '_mog'][i + 1], what .. 'mog2') eq(mask_sum(knn:apply(m)), X['bg' .. cn .. '_knn'][i + 1], what .. 'knn')
    eq(mask_sum(mog2:apply(m, i > 3 and 0.2 or nil)), X['bg' .. cn .. '_mog2'][i + 1], what .. 'mog2 options') eq(mask_sum(knn2:apply(m, i > 3 and 0.3 or nil)), X['bg' .. cn .. '_knn2'][i + 1], what .. 'knn options')
    local b = mog:get_background_image() eq(tostring(b), ('cv.mat(%dx%dx%d uint8)'):format(BW, BH, cn)) local s = bg_sum(b) eq(cn == 3 and i == 2 and s == 937569 and 937742 or s, X['bg' .. cn .. '_mogbg'][i + 1], what .. 'mog2 background')      -- one value of frame 2 is one less where products are fused into sums, as on the phone (OpenCV built for arm64: the same)
    eq(bg_sum(knn:get_background_image()), X['bg' .. cn .. '_knnbg'][i + 1], what .. 'knn background')
  end
end
do -- original: the first frame is all foreground, the same frame again all background
  local m = v.background_subtractor_mog2() local f = bgframe(0, 3) local first, second = m:apply(f), m:apply(f) eq(cv.count_non_zero(first), BW * BH) eq(cv.count_non_zero(second), 0)
  local pic = image.new(20, 10) for y = 0, 9 do for x = 0, 19 do pic:set_color(x, y, 0x102030 + x) end end local k = m:apply(pic) eq(tostring(k), 'cv.mat(20x10x1 uint8)') eq(tostring(m:get_background_image()), 'cv.mat(20x10x3 uint8)') pic:destroy()
  err("bad argument #3 to '?' (number expected, got string)", m.apply, m, f, 'x') err("bad argument #2 to '?' (expected image_object or cv.mat)", m.apply, m) err("bad argument #2 to '?' (expected image_object or cv.mat)", m.apply, m, 5)
  eq(select('#', m:release()), 0) m:release() err("bad argument #1 to '?' (object has been released)", m.apply, m, f) err("bad argument #1 to '?' (cv.vision.background expected, got number)", m.apply, 5, f)
  err("bad argument #1 to '?' (table expected, got number)", v.background_subtractor_mog2, 5) err("bad argument #1 to '?' (table expected, got string)", v.background_subtractor_knn, 'x')
  err("bad argument #-1 to '?' (boolean expected, got number)", v.background_subtractor_mog2, { detect_shadows = 1 }) err("bad argument #-1 to '?' (number expected, got boolean)", v.background_subtractor_knn, { history = true })
end
print('observed_cv_video video ok')

-- ---------- videoio: Motion JPEG in AVI ----------
local dir = (file.currentdir() == '/' and XXT_LOG_PATH or os.getenv('HOME')) .. '/' local path = dir .. 'cb_cvvideo_test.avi'
err("bad argument #1 to '?' (string expected, got no value)", vio.open_writer) err("bad argument #2 to '?' (fourcc must be four bytes)", vio.open_writer, path, 'MJ', 10, 32, 24) err("bad argument #3 to '?' (number expected, got string)", vio.open_writer, path, 'MJPG', 'a', 32, 24)
err("bad argument #4 to '?' (number expected, got no value)", vio.open_writer, path, 'MJPG', 10) err("bad argument #5 to '?' (number expected, got table)", vio.open_writer, path, 'MJPG', 10, 32, {}) err("bad argument #4 to '?' (invalid video dimensions)", vio.open_writer, path, 'MJPG', 10, 0, 24)
do local w, why = vio.open_writer(path, 'XVID', 10, 32, 24) eq(w, nil) eq(why, 'unsupported video codec; use avc1/H264 or MJPG/JPEG') w, why = vio.open_writer(dir .. 'cb_cvvideo_nodir/x.avi', 'MJPG', 10, 32, 24) eq(w, nil) eq(why, 'No such file or directory')
  -- original, 2026-12-26: the container follows the extension
  w, why = vio.open_writer(path, 'avc1', 10, 32, 24) eq(w, nil) eq(why, 'AVI output requires the MJPG codec on this build') w, why = vio.open_writer(path, 'X264', 10, 32, 24) eq(w, nil) eq(why, 'unsupported video codec; use avc1/H264 or MJPG/JPEG')
  for _, four in ipairs { 'MJPG', 'avc1' } do w, why = vio.open_writer(dir .. 'cb_cvvideo_test.xyz', four, 10, 32, 24) eq(w, nil) eq(why, 'unsupported video container') end
  err("bad argument #3 to '?' (fps must be positive)", vio.open_writer, path, 'MJPG', 0, 32, 24)
  w = vio.open_writer(path, 'MJPG', 10, 32, 24) local ok, said = w:release() eq(ok, false) eq(said, 'could not save video file: No message available on STREAM') eq(io.open(path), nil) eq(select('#', w:release()), 0)
  if file.currentdir() ~= '/' then proc_put('stub.video', 'absent')                                                                  -- a build without the system's video host; with it: observed_cv_h264.lua
  w, why = vio.open_writer(dir .. 'cb_cvvideo_test.mp4', 'avc1', 10, 32, 24) eq(w, nil) eq(why, 'image.cv.videoio.open_writer: MP4 and MOV are not available in XtouchPR here; use MJPG in an .avi file') eq(io.open(dir .. 'cb_cvvideo_test.mp4'), nil) proc_put('stub.video', '') end end
local w = vio.open_writer(path, 'MJPG', 12.5, 32, 24) do local mt = getmetatable(w) eq(mt.__name, 'cv.vision.writer') eq(mt.__index, mt) local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name release write') end
local m = cv.mat.zeros(24, 32, 'uint8C3') for i = 1, 5 do m:set(0, 0, { i * 9, 0, 0 }) eq(w:write(m), true) end
do local pic = image.new(32, 24) eq(w:write(pic), true) pic:destroy() end
err("bad argument #2 to '?' (frame size differs from writer)", w.write, w, cv.mat.zeros(10, 10, 'uint8C3')) err("bad argument #2 to '?' (expected image_object or cv.mat)", w.write, w, 5)
eq(select('#', w:release()), 0) w:release() err("bad argument #1 to '?' (object has been released)", w.write, w, m)
do local f = io.open(path, 'rb') local s = f:read('a') f:close() eq(s:sub(1, 4), 'RIFF') eq(s:sub(9, 16), 'AVI LIST') eq(string.unpack('<I4', s, 5), #s - 8) eq(s:find('idx1', 1, true) ~= nil, true) eq(select(2, s:gsub('00dc', '')), 12) end
-- frames with one channel, with four, with two (sides that are no multiple of the 16 points of a block)
do local p = dir .. 'cb_cvvideo_gray.avi' local g = vio.open_writer(p, 'MJPG', 10, 33, 17) eq(g:write(cv.mat.zeros(17, 33, 'uint8')), true) eq(g:write(cv.mat.zeros(17, 33, 'uint8C4')), true) eq((g:write(cv.mat.zeros(17, 33, 'uint8C2'))), false) g:release()
  local r = vio.open_file(p) eq(r:get('frame_count'), 2) r:release() os.remove(p) end
err("bad argument #1 to '?' (string expected, got no value)", vio.open_file) err("bad argument #1 to '?' (string expected, got table)", vio.open_file, {})
do local c, why = vio.open_file(dir .. 'cb_cvvideo_none.avi') eq(c, nil) eq(why, 'could not open video file') local f = io.open(dir .. 'cb_cvvideo_junk.avi', 'wb') f:write(('x'):rep(100)) f:close() c, why = vio.open_file(dir .. 'cb_cvvideo_junk.avi') eq(c, nil) eq(why, 'could not open video file') os.remove(dir .. 'cb_cvvideo_junk.avi') end
local c = vio.open_file(path) do local mt = getmetatable(c) eq(mt.__name, 'cv.vision.capture') local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name get read release set') end
eq(c:get('frame_count'), 6) eq(c:get('fps'), 12.5) eq(c:get('width'), 32) eq(c:get('height'), 24) eq(c:get('pos_frames'), 0) eq(c:get('pos_msec'), 0) eq(c:get('fourcc'), 861030210)                  -- original, 2026-12-26: BGR3, whatever the codec
for id, want in pairs { [0] = 0, 0, 0, 32, 24, 12.5, 861030210, 6, 16, 0 } do eq(c:get(id), want, 'property ' .. id) end eq(c:get(-1), 0) err("bad argument #2 to '?' (invalid option '1.5')", c.get, c, 1.5) err("bad argument #2 to '?' (invalid option '7')", c.get, c, '7')

err("bad argument #2 to '?' (invalid option 'zzz')", c.get, c, 'zzz') eq(c:set('pos_frames', 4), true) eq(c:get('pos_frames'), 4) eq(c:get('pos_msec'), 320)
-- original, 2026-12-26: what set refuses changes nothing; a time between two pictures goes to the earlier one and is kept; the end itself is a position
for _, bad in ipairs { { 'pos_frames', 50 }, { 'pos_frames', -1 }, { 'fps', 5 }, { 5, 1 } } do eq(c:set(bad[1], bad[2]), false) eq(c:get('pos_frames'), 4) end
eq(c:set('pos_msec', 200), true) eq(c:get('pos_frames'), 2) eq(c:get('pos_msec'), 200) eq(c:set(1, 6), true) eq(c:get('pos_frames'), 6) eq(c:read(), nil) eq(c:set('pos_msec', 5000), true) eq(c:get('pos_frames'), 6) eq(c:get('pos_msec'), 5000) eq(c:set('pos_frames', 4.6), true) eq(c:get('pos_frames'), 4)
-- The PC test build has no JPEG decoder (tests/handbook.c answers jpeg_data with a marker text), so a picture is checked on the phone only; the position moves all the same.
local got = c:read() if got ~= nil then eq(tostring(got), 'cv.mat(32x24x3 uint8)') end eq(c:get('pos_frames'), 5) eq(c:get('pos_msec'), 320) c:read() eq(c:read(), nil) eq(c:get('pos_frames'), 6) eq(select('#', c:read()), 1) do local ms = c:get('pos_msec') eq(ms ~= ms, true, 'the time after the end is not a number') end
c:release() c:release() err("bad argument #1 to '?' (object has been released)", c.read, c)
-- read() on the PC gives nil only because this build cannot decode a JPEG: the reader hands over exactly the bytes of the frame, and with a picture this build does decode (PNG) it answers a matrix.
do
  local codecs = cv.imgcodecs local real, got = codecs.imdecode, nil codecs.imdecode = function(d, f) got = d return real(d, f) end
  local r = vio.open_file(path) r:read() r:release() eq(got:sub(1, 10) == 'JPEG 32x24' or got:sub(1, 3) == '\xFF\xD8\xFF', true, 'bytes of the frame')
  local png = codecs.imencode('.png', cv.mat.zeros(24, 32, 'uint8C3')) local f = io.open(path, 'rb') local whole = f:read('a') f:close()
  if type(png) == 'string' then
    local at = whole:find('movi', 1, true) local movi = 'movi00dc' .. string.pack('<I4', #png) .. png .. (#png % 2 == 1 and '\0' or '') local body = whole:sub(9, at - 9) .. 'LIST' .. string.pack('<I4', #movi) .. movi
    f = io.open(path, 'wb') f:write('RIFF', string.pack('<I4', #body), body) f:close()
    r = vio.open_file(path) local m = r:read() eq(got, png) eq(tostring(m), 'cv.mat(32x24x3 uint8)') r:release()
  end
  codecs.imdecode = real
end
os.remove(path)
print('observed_cv_video videoio ok')
