-- image.cv groups calib3d, features2d (bf_matcher, simple_blob_detector) and objdetect (qr_code_detector): what the original 1.3.8-20261225 answered on 2026-12-25 (iPhone 6s, iOS 15.8.5) to the same
-- calls. Numbers are compared as it printed them (%.6g).
local cv = require('image.cv')
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function sh(v)
  if type(v) == 'userdata' and tostring(v):find('^cv%.mat') then local w, h = v:size() local o = {} for y = 0, h - 1 do local r = {} for x = 0, w - 1 do local q = v:get(y, x) r[#r + 1] = math.type(q) == 'integer' and tostring(q) or ('%.6g'):format(q) end o[#o + 1] = table.concat(r, ' ') end return tostring(v) .. '[' .. table.concat(o, '; ') .. ']'
  elseif type(v) == 'table' then local ks = {} for k in pairs(v) do ks[#ks + 1] = k end table.sort(ks, function(x, y) if type(x) == type(y) then return x < y end return type(x) < type(y) end) local o = {} for _, k in ipairs(ks) do if type(k) == 'number' then o[#o + 1] = sh(v[k]) else o[#o + 1] = tostring(k) .. '=' .. sh(v[k]) end end return '{' .. table.concat(o, ',') .. '}'
  elseif type(v) == 'number' then if math.type(v) == 'integer' then return tostring(v) end return ('%.6g'):format(v) .. 'f' end return tostring(v) end
local function all(...) local r = table.pack(...) for i = 1, r.n do r[i] = sh(r[i]) end return table.concat(r, ' | ') end
local function zero(s) return (s:gsub('%-0([ ;%]])', '0%1')) end                                   -- the sign of a zero depends on the sample that won

-- ---------- calib3d ----------
local c = cv.calib3d
eq(cv.find_homography, nil) eq(cv.estimate_affine_2d, nil)
local s4 = { { x = 0, y = 0 }, { x = 10, y = 0 }, { x = 10, y = 10 }, { x = 0, y = 10 } } local d4 = { { x = 5, y = 5 }, { x = 25, y = 5 }, { x = 25, y = 25 }, { x = 5, y = 25 } }
eq(all(c.find_homography(s4, d4)), 'cv.mat(3x3x1 float64)[2 0 5; 0 2 5; 0 0 1] | cv.mat(1x4x1 uint8)[1; 1; 1; 1]')
eq(all(c.find_homography({ { 0, 0 }, { 10, 0 }, { 10, 10 }, { 0, 10 } }, { { 5, 5 }, { 25, 5 }, { 25, 25 }, { 5, 25 } })), 'cv.mat(3x3x1 float64)[2 0 5; 0 2 5; 0 0 1] | cv.mat(1x4x1 uint8)[1; 1; 1; 1]')
eq(all(c.find_homography({}, {})), 'nil | nil') eq(all(c.find_homography({ s4[1], s4[2], s4[3] }, { d4[1], d4[2], d4[3] })), 'nil | nil') eq(select('#', c.find_homography({}, {})), 2)
eq(all(c.estimate_affine_2d(s4, d4)), 'cv.mat(3x2x1 float64)[2 -0 5; -0 2 5] | cv.mat(1x4x1 uint8)[1; 1; 1; 1]')
eq(all(c.estimate_affine_2d({ s4[1], s4[2], s4[3] }, { d4[1], d4[2], d4[3] })), 'cv.mat(3x2x1 float64)[2 0 5; 0 2 5] | cv.mat(1x3x1 uint8)[1; 1; 1]')
eq(all(c.estimate_affine_2d({ s4[1], s4[2] }, { d4[1], d4[2] })), 'nil | nil')
eq(all(c.estimate_affine_partial_2d(s4, d4)), 'cv.mat(3x2x1 float64)[2 -0 5; 0 2 5] | cv.mat(1x4x1 uint8)[1; 1; 1; 1]')
eq(all(c.estimate_affine_partial_2d({ s4[1], s4[2] }, { d4[1], d4[2] })), 'cv.mat(3x2x1 float64)[2 -0 5; 0 2 5] | cv.mat(1x2x1 uint8)[1; 1]') eq(all(c.estimate_affine_partial_2d({ s4[1] }, { d4[1] })), 'nil | nil')
-- five pairs that agree on nothing: the sample that is drawn first wins, so the random numbers must be the library's
local s5 = { { x = 0, y = 0 }, { x = 100, y = 0 }, { x = 100, y = 100 }, { x = 0, y = 100 }, { x = 50, y = 50 } } local d5 = { { x = 10, y = 20 }, { x = 90, y = 10 }, { x = 110, y = 120 }, { x = -5, y = 95 }, { x = 52, y = 60 } }
local H5 = 'cv.mat(3x3x1 float64)[0.566667 -0.137037 10; -0.125926 0.503704 20; -0.00259259 -0.00259259 1]'
eq(all(c.find_homography(s5, d5)), H5 .. ' | cv.mat(1x5x1 uint8)[1; 1; 1; 1; 0]') eq(all(c.find_homography(s5, d5, {})), H5 .. ' | cv.mat(1x5x1 uint8)[1; 1; 1; 1; 0]') eq(all(c.find_homography(s5, d5, { method = 'lmeds' })), H5 .. ' | cv.mat(1x5x1 uint8)[1; 1; 1; 1; 0]')
eq(all(c.find_homography(s5, d5, { threshold = 20 })), 'cv.mat(3x3x1 float64)[0.621371 -0.123654 10.5538; -0.0923816 0.552533 19.449; -0.00215837 -0.00237256 1] | cv.mat(1x5x1 uint8)[1; 1; 1; 1; 1]')
eq(all(c.find_homography(s5, d5, { ransac_reproj_threshold = 20, zzz = 1 })), H5 .. ' | cv.mat(1x5x1 uint8)[1; 1; 1; 1; 0]')
eq(all(c.estimate_affine_2d(s5, d5)), 'cv.mat(3x2x1 float64)[0.99 -0.15 10; 0.05 0.75 20] | cv.mat(1x5x1 uint8)[1; 0; 0; 1; 1]')
eq(all(c.estimate_affine_partial_2d(s5, d5)), 'cv.mat(3x2x1 float64)[0.82 0.02 10; -0.02 0.82 20] | cv.mat(1x5x1 uint8)[1; 0; 0; 0; 1]')
-- six pairs, five near one affine map
local s6 = { { x = 0, y = 0 }, { x = 100, y = 0 }, { x = 100, y = 100 }, { x = 0, y = 100 }, { x = 50, y = 20 }, { x = 20, y = 70 } } local nz = { { 0.3, -0.2 }, { -0.4, 0.1 }, { 0.2, 0.5 }, { -0.1, -0.3 }, { 40, -35 }, { 0.4, 0.2 } }
local d6 = {} for i, p in ipairs(s6) do d6[i] = { x = 1.1 * p.x + 0.2 * p.y + 5 + nz[i][1], y = -0.1 * p.x + 0.9 * p.y + 8 + nz[i][2] } end
local function six(fn, o, want) eq(all(c[fn](s6, d6, o)), want, fn) end
six('estimate_affine_2d', nil, 'cv.mat(3x2x1 float64)[1.0973 0.201464 5.11957; -0.0951739 0.901949 7.74239] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 0; 1]')
six('estimate_affine_2d', { method = 'lmeds' }, 'cv.mat(3x2x1 float64)[1.0973 0.201464 5.11957; -0.0951739 0.901949 7.74239] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 0; 1]')
six('estimate_affine_2d', { threshold = 0.3 }, 'cv.mat(3x2x1 float64)[1.09398 0.205092 5.2395; -0.0973277 0.904303 7.82017] | cv.mat(1x6x1 uint8)[1; 1; 1; 0; 0; 1]')
six('estimate_affine_2d', { threshold = 100 }, 'cv.mat(3x2x1 float64)[1.10988 0.10178 16.0363; -0.106184 0.98926 -1.81926] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 1; 1]')
six('estimate_affine_2d', { threshold = '100' }, 'cv.mat(3x2x1 float64)[1.10988 0.10178 16.0363; -0.106184 0.98926 -1.81926] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 1; 1]')
six('estimate_affine_2d', { max_iters = 1 }, 'cv.mat(3x2x1 float64)[1.103 -0.299375 54.8375; -0.092 1.33875 -36.175] | cv.mat(1x6x1 uint8)[0; 0; 1; 1; 1; 0]')
six('estimate_affine_2d', { confidence = 0.01 }, 'cv.mat(3x2x1 float64)[1.103 -0.299375 54.8375; -0.092 1.33875 -36.175] | cv.mat(1x6x1 uint8)[0; 0; 1; 1; 1; 0]')
six('estimate_affine_2d', { refine_iters = 0 }, 'cv.mat(3x2x1 float64)[1.103 0.185333 6.36667; -0.092 0.888667 8.83333] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 0; 1]')
six('estimate_affine_2d', { max_iterations = 1, conf = 0.01, refine = 0 }, 'cv.mat(3x2x1 float64)[1.0973 0.201464 5.11957; -0.0951739 0.901949 7.74239] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 0; 1]')
six('estimate_affine_partial_2d', nil, 'cv.mat(3x2x1 float64)[0.949325 0.0499693 19.4954; -0.0499693 0.949325 3.20368] | cv.mat(1x6x1 uint8)[0; 1; 0; 1; 0; 1]')
six('estimate_affine_partial_2d', { method = 'lmeds' }, 'cv.mat(3x2x1 float64)[1.04824 0.100371 18.8781; -0.100371 1.04824 -4.93147] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 1; 1]')
six('estimate_affine_partial_2d', { threshold = 0.3 }, 'cv.mat(3x2x1 float64)[1.44843 -0.0834832 33.2483; 0.0834832 1.44843 -47.1427] | cv.mat(1x6x1 uint8)[0; 0; 0; 1; 1; 0]')
six('estimate_affine_partial_2d', { threshold = 100 }, 'cv.mat(3x2x1 float64)[1.04824 0.100371 18.8781; -0.100371 1.04824 -4.93147] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 1; 1]')
six('estimate_affine_partial_2d', { max_iters = 1 }, 'cv.mat(3x2x1 float64)[1.44843 -0.0834832 33.2483; 0.0834832 1.44843 -47.1427] | cv.mat(1x6x1 uint8)[0; 0; 0; 1; 1; 0]')
six('estimate_affine_partial_2d', { confidence = 0.01 }, 'cv.mat(3x2x1 float64)[1.44843 -0.0834832 33.2483; 0.0834832 1.44843 -47.1427] | cv.mat(1x6x1 uint8)[0; 0; 0; 1; 1; 0]')
six('estimate_affine_partial_2d', { refine_iters = 0 }, 'cv.mat(3x2x1 float64)[0.9465 0.0495 19.95; -0.0495 0.9465 3.05] | cv.mat(1x6x1 uint8)[0; 1; 0; 1; 0; 1]')
six('find_homography', nil, 'cv.mat(3x3x1 float64)[1.08986 0.197069 5.30832; -0.0966517 0.895653 7.83154; -3.42897e-05 -5.26272e-05 1] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 0; 1]')
six('find_homography', { method = 'lmeds' }, 'cv.mat(3x3x1 float64)[1.08574 0.194037 5.3; -0.0968797 0.891298 7.8; -6.3333e-05 -7.88335e-05 1] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 0; 0]')
six('find_homography', { threshold = 0.3 }, 'cv.mat(3x3x1 float64)[1.11703 0.565414 5.3; -1.29047 2.34847 7.8; -0.0119998 0.0148359 1] | cv.mat(1x6x1 uint8)[1; 0; 1; 1; 1; 0]')
six('find_homography', { threshold = 100 }, 'cv.mat(3x3x1 float64)[1.42077 0.0710199 14.2141; -0.0150165 1.01998 -6.2246; 0.00253887 -0.000711238 1] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 1; 1]')
six('find_homography', { max_iters = 1 }, 'cv.mat(3x3x1 float64)[1.11703 0.565414 5.3; -1.29047 2.34847 7.8; -0.0119998 0.0148359 1] | cv.mat(1x6x1 uint8)[1; 0; 1; 1; 1; 0]')
six('find_homography', { confidence = 0.01 }, 'cv.mat(3x3x1 float64)[1.11703 0.565414 5.3; -1.29047 2.34847 7.8; -0.0119998 0.0148359 1] | cv.mat(1x6x1 uint8)[1; 0; 1; 1; 1; 0]')
six('find_homography', { refine_iters = 0 }, 'cv.mat(3x3x1 float64)[1.08986 0.197069 5.30832; -0.0966517 0.895653 7.83154; -3.42897e-05 -5.26272e-05 1] | cv.mat(1x6x1 uint8)[1; 1; 1; 1; 0; 1]')
-- thirty exact pairs of one projective map
do local s, d = {}, {} for i = 0, 29 do local x, y = (i * 37) % 101, (i * 53) % 89 s[#s + 1] = { x = x, y = y } local w = 0.0004 * x - 0.0003 * y + 1 d[#d + 1] = { x = (1.1 * x + 0.1 * y + 5) / w, y = (-0.2 * x + 0.9 * y + 9) / w } end
  local ones = 'cv.mat(1x30x1 uint8)[' .. ('1; '):rep(29) .. '1]'
  eq(all(c.find_homography(s, d)), 'cv.mat(3x3x1 float64)[1.1 0.1 5; -0.2 0.9 9; 0.0004 -0.0003 1] | ' .. ones) eq(all(c.find_homography(s, d, { method = 'lmeds' })), 'cv.mat(3x3x1 float64)[1.1 0.1 5; -0.2 0.9 9; 0.0004 -0.0003 1] | ' .. ones) end
-- strings as numbers, named fields before places, points that are none, points on one line
eq(zero(all(c.find_homography({ { '0', '0' }, { '100', '0' }, { '100', '100' }, { '0', '100' } }, { { x = '1', y = '2' }, { x = '101', y = '2' }, { x = '101', y = '102' }, { x = '1', y = '102' } }))), 'cv.mat(3x3x1 float64)[1 0 1; 0 1 2; 0 0 1] | cv.mat(1x4x1 uint8)[1; 1; 1; 1]')
eq(zero(all(c.estimate_affine_2d({ { x = 0, y = 0, 7, 8 }, { 100, 0 }, { 100, 100 }, { 0, 100 } }, { { 1, 2 }, { 101, 2 }, { 101, 102 }, { 1, 102 } }))), 'cv.mat(3x2x1 float64)[1 0 1; 0 1 2] | cv.mat(1x4x1 uint8)[1; 1; 1; 1]')
for _, fn in ipairs { 'find_homography', 'estimate_affine_2d' } do local f = c[fn]
  eq(all(f({ { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } }, { { 1, 2 }, { 1, 2 }, { 1, 2 }, { 1, 2 }, { 1, 2 } })), 'nil | nil', fn) eq(all(f({ { 0, 0 }, { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 4 } }, { { 0, 0 }, { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 4 } })), 'nil | nil', fn)
  err("bad argument #1 to '?' (table expected, got no value)", f) err("bad argument #2 to '?' (table expected, got no value)", f, s6) err("bad argument #1 to '?' (table expected, got string)", f, 'x', d6) err("bad argument #1 to '?' (table expected, got cv.mat)", f, cv.from_image(image.new(2, 2)), d6)
  err("bad argument #-1 to '?' (expected point {x,y})", f, { 0, 0, 10, 0 }, d6) err("bad argument #-1 to '?' (expected point {x,y})", f, s6, { { x = 1 }, { x = 2 } }) err("bad argument #-1 to '?' (expected point {x,y})", f, s6, { 1, 2, 3, 4, 5, 6 }, 5)
  err("bad argument #2 to '?' (point counts differ)", f, s6, { d6[1], d6[2], d6[3] }) err("bad argument #2 to '?' (point counts differ)", f, { s6[1], s6[2] }, d6, { method = 'zzz' })
  for _, v in ipairs { 'zzz', 0, 20, true } do err(("bad argument #3 to '?' (table expected, got %s)"):format(type(v)), f, s6, d6, v) end
  for _, v in ipairs { 'zzz', 'RANSAC', 'default', '0', 1 } do err(("bad argument #-1 to '?' (invalid option '%s')"):format(v), f, s6, d6, { method = v }) end err("bad argument #-1 to '?' (string expected, got boolean)", f, s6, d6, { method = true })
  for _, k in ipairs { 'threshold', 'max_iters', 'confidence' } do err("bad argument #-1 to '?' (number expected, got string)", f, s6, d6, { [k] = 'x' }) end err("bad argument #-1 to '?' (number has no integer representation)", f, s6, d6, { max_iters = 1.5 })
  for _, o in ipairs { { threshold = 0 }, { threshold = -1 }, { max_iters = 0 }, { max_iters = -5 }, { confidence = 0 }, { confidence = 1 }, { confidence = 2 }, { refine_iters = -1 } } do err("bad argument #3 to '?' (invalid robust estimation options)", f, s6, d6, o) end
end
err("bad argument #3 to '?' (affine method must be ransac or lmeds)", c.estimate_affine_2d, s6, d6, { method = 'rho' }) err("bad argument #3 to '?' (affine method must be ransac or lmeds)", c.estimate_affine_partial_2d, s6, d6, { method = 'rho' })
do local ok, e = pcall(function() return c.find_homography(s6) end) eq((tostring(e):gsub('^[^:]*:%d+: ', '')), "bad argument #2 to 'find_homography' (table expected, got no value)") end
print('observed_cv_feat calib3d ok')

-- ---------- features2d.bf_matcher ----------
local f = cv.features2d
local function bytes(rows) local h, w = #rows, #rows[1] local i = image.new(w, h) for y = 1, h do for x = 1, w do local v = rows[y][x] i:set_color(x - 1, y - 1, v << 16 | v << 8 | v) end end return cv.cvt_color(cv.from_image(i), 'BGR2GRAY') end
local q = bytes { { 0, 0, 0, 0 }, { 255, 255, 0, 0 }, { 1, 2, 3, 4 }, { 200, 100, 50, 25 }, { 10, 20, 30, 40 } }
local t = bytes { { 255, 250, 3, 0 }, { 1, 2, 3, 9 }, { 0, 0, 7, 1 }, { 190, 100, 57, 25 }, { 7, 7, 7, 7 }, { 0, 0, 7, 1 } }
local qf, tf = q:astype('float32'), t:astype('float32')
local L2 = '{{distance=7.07107f,img_idx=1,query_idx=1,train_idx=3},{distance=5.83095f,img_idx=1,query_idx=2,train_idx=1},{distance=5f,img_idx=1,query_idx=3,train_idx=2},{distance=12.2066f,img_idx=1,query_idx=4,train_idx=4},{distance=42.3792f,img_idx=1,query_idx=5,train_idx=5}}'
local L1 = '{{distance=8f,img_idx=1,query_idx=1,train_idx=3},{distance=8f,img_idx=1,query_idx=2,train_idx=1},{distance=5f,img_idx=1,query_idx=3,train_idx=2},{distance=17f,img_idx=1,query_idx=4,train_idx=4},{distance=72f,img_idx=1,query_idx=5,train_idx=5}}'
local o = f.bf_matcher() eq(type(o), 'userdata') eq(tostring(o):match('^userdata: '), 'userdata: ') local mt = getmetatable(o) eq(mt.__name, 'cv.vision.matcher') eq(mt.__index, mt) eq(type(mt.__gc), 'function')
do local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name knn_match match release') end
eq(sh(o:match(q, t)), L2) eq(sh(o:match(qf, tf)), L2) eq(sh(f.bf_matcher('l2'):match(q, t)), L2) eq(sh(o:match(q, t, 1)), L2) eq(sh(f.bf_matcher('l1'):match(q, t)), L1) eq(sh(f.bf_matcher('l1'):match(qf, tf)), L1)
eq(sh(f.bf_matcher('hamming'):match(q, t)), '{{distance=4f,img_idx=1,query_idx=1,train_idx=3},{distance=4f,img_idx=1,query_idx=2,train_idx=1},{distance=3f,img_idx=1,query_idx=3,train_idx=2},{distance=8f,img_idx=1,query_idx=4,train_idx=4},{distance=10f,img_idx=1,query_idx=5,train_idx=3}}')
eq(sh(f.bf_matcher('hamming2'):match(q, t)), '{{distance=3f,img_idx=1,query_idx=1,train_idx=3},{distance=3f,img_idx=1,query_idx=2,train_idx=1},{distance=2f,img_idx=1,query_idx=3,train_idx=2},{distance=6f,img_idx=1,query_idx=4,train_idx=4},{distance=10f,img_idx=1,query_idx=5,train_idx=2}}')
local CROSS = '{{distance=5.83095f,img_idx=1,query_idx=2,train_idx=1},{distance=5f,img_idx=1,query_idx=3,train_idx=2},{distance=12.2066f,img_idx=1,query_idx=4,train_idx=4}}'
eq(sh(f.bf_matcher('l2', true):match(q, t)), CROSS) eq(sh(f.bf_matcher(nil, true):match(q, t)), CROSS)
eq(sh(f.bf_matcher('l2', true):knn_match(q, t, 1)), '{{},{{distance=5.83095f,img_idx=1,query_idx=2,train_idx=1}},{{distance=5f,img_idx=1,query_idx=3,train_idx=2}},{{distance=12.2066f,img_idx=1,query_idx=4,train_idx=4}},{}}')
eq(sh(o:knn_match(q, t, 2)), '{{{distance=7.07107f,img_idx=1,query_idx=1,train_idx=3},{distance=7.07107f,img_idx=1,query_idx=1,train_idx=6}},{{distance=5.83095f,img_idx=1,query_idx=2,train_idx=1},{distance=179.232f,img_idx=1,query_idx=2,train_idx=4}},{{distance=5f,img_idx=1,query_idx=3,train_idx=2},{distance=5.47723f,img_idx=1,query_idx=3,train_idx=3}},{{distance=12.2066f,img_idx=1,query_idx=4,train_idx=4},{distance=168.401f,img_idx=1,query_idx=4,train_idx=1}},{{distance=42.3792f,img_idx=1,query_idx=5,train_idx=5},{distance=45.7712f,img_idx=1,query_idx=5,train_idx=2}}}')
eq(sh(o:knn_match(q, t, 9)[1]), '{{distance=7.07107f,img_idx=1,query_idx=1,train_idx=3},{distance=7.07107f,img_idx=1,query_idx=1,train_idx=6},{distance=9.74679f,img_idx=1,query_idx=1,train_idx=2},{distance=14f,img_idx=1,query_idx=1,train_idx=5},{distance=223.549f,img_idx=1,query_idx=1,train_idx=4},{distance=357.119f,img_idx=1,query_idx=1,train_idx=1}}')
eq(sh(o:knn_match(q, t, 9)[2]), '{{distance=5.83095f,img_idx=1,query_idx=2,train_idx=1},{distance=179.232f,img_idx=1,query_idx=2,train_idx=4},{distance=350.865f,img_idx=1,query_idx=2,train_idx=5},{distance=358.629f,img_idx=1,query_idx=2,train_idx=2},{distance=360.694f,img_idx=1,query_idx=2,train_idx=3},{distance=360.694f,img_idx=1,query_idx=2,train_idx=6}}')
eq(#o:knn_match(q, t, '2')[1], 2) eq(math.type(o:match(q, t)[1].train_idx), 'integer') eq(math.type(o:match(q, t)[1].distance), 'float')
-- single precision rows: the sums round as the original's do (its distances printed with nine digits; its cv.multiply by 0.37 works in single precision, so the rows are made that way here)
do local function f32(v) return (string.unpack('f', string.pack('f', v))) end local k = f32(0.37)
  local function rows(list) local m = bytes(list):astype('float32') for y, r in ipairs(list) do for x, v in ipairs(r) do m:set(y - 1, x - 1, f32(v * k)) end end return m end
  local a = rows { { 0, 0, 0, 0, 9, 8, 7 }, { 255, 255, 0, 0, 1, 2, 3 }, { 1, 2, 3, 4, 5, 6, 7 }, { 200, 100, 50, 25, 12, 6, 3 }, { 10, 20, 30, 40, 50, 60, 70 } }
  local b = rows { { 255, 250, 3, 0, 1, 1, 1 }, { 1, 2, 3, 9, 8, 7, 6 }, { 0, 0, 7, 1, 3, 3, 3 }, { 190, 100, 57, 25, 13, 13, 13 }, { 7, 7, 7, 7, 7, 7, 7 }, { 0, 0, 7, 1, 2, 2, 2 } }
  eq(('%.9g %.9g'):format(a:get(1, 0), b:get(3, 2)), '94.3499985 21.0900002')
  local function full(n) local r = {} for _, row in ipairs(f.bf_matcher(n):knn_match(a, b, 6)) do for _, m in ipairs(row) do r[#r + 1] = ('%d:%.9g'):format(m.train_idx, m.distance) end end return table.concat(r, ' ') end
  eq(full('l1'), '2:6.65999985 3:8.51000023 6:9.62000084 5:11.4700003 4:143.190002 1:195.730011 1:4.06999874 4:123.949989 6:192.399979 3:192.769989 5:194.249985 2:197.580002 2:3.70000029 3:7.03000069 5:7.77000141 6:8.14000034 4:141.710007 1:192.769989 4:12.9499969 1:109.149994 5:132.090012 2:136.159988 3:140.230011 6:141.339996 5:85.4700012 2:90.2800064 3:97.3100052 6:98.4199982 4:163.910004 1:266.030029')
  eq(full('l2'), '2:3.66281319 3:4.16968822 6:4.68017101 5:5.24565554 4:82.7767029 1:132.211212 1:2.31064796 4:66.6914062 5:129.860504 2:132.735672 6:133.457718 3:133.459259 2:2.21999979 3:2.84202409 6:3.30938077 5:3.52957535 4:81.7616272 1:131.395828 4:6.39789629 1:62.473053 5:81.1583023 2:84.1259842 3:84.7897568 6:84.811554 5:37.7744446 2:38.3873901 3:41.3622932 6:41.9293442 4:79.855751 1:131.283279')
  local a2 = rows { { 3, 0, 0, 0, 9, 8, 7, 101, 33, 17, 5 }, { 255, 255, 0, 0, 1, 2, 3, 77, 13, 201, 99 } }
  local b2 = rows { { 255, 250, 3, 0, 1, 1, 1, 3, 250, 9, 1 }, { 1, 2, 3, 9, 8, 7, 6, 5, 4, 3, 2 }, { 0, 0, 7, 1, 3, 3, 3, 91, 93, 97, 251 }, { 190, 100, 57, 25, 13, 13, 13, 1, 1, 2, 3 } }
  local function wide(n) local r = {} for _, row in ipairs(f.bf_matcher(n):knn_match(a2, b2, 4)) do for _, m in ipairs(row) do r[#r + 1] = ('%d:%.9g'):format(m.train_idx, m.distance) end end return table.concat(r, ' ') end
  eq(wide('l1'), '2:59.5700035 3:156.139999 4:197.210007 1:315.609985 1:226.440002 4:265.660004 3:322.269989 2:336.700012')
  eq(wide('l2'), '2:37.6655655 4:90.7616882 3:98.4172211 1:158.252335 4:109.275986 1:121.679947 3:152.833282 2:158.096985')
end
-- the library's own sentences where the matrices do not fit
local function cvsays(file, line, what, fn) return ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/%s:%d: error: (-215:Assertion failed) %s in function '%s'\n"):format(file, line, what, fn) end
local TYPES, BATCH = cvsays('features2d/src/matchers.cpp', 758, '_queryDescriptors.type() == trainDescType', 'knnMatchImpl'), cvsays('core/src/batch_distance.cpp', 275, 'type == src2.type() && src1.cols == src2.cols && (type == CV_32F || type == CV_8U)', 'batchDistance')
err(TYPES, o.match, o, q, tf) err(TYPES, o.match, o, qf, t) err(BATCH, o.match, o, q, bytes { { 255, 250, 3 }, { 1, 2, 3 } }) err(BATCH, o.match, o, q:astype('int16'), t:astype('int16')) err(BATCH, o.match, o, q:astype('float64'), t:astype('float64'))
err(BATCH, o.match, o, image.new(4, 3), image.new(4, 3)) err(BATCH, o.match, o, cv.from_image(image.new(4, 3)), cv.from_image(image.new(4, 3)))
for _, n in ipairs { 'hamming', 'hamming2' } do err(cvsays('core/src/batch_distance.cpp', 282, '(type == CV_8U && dtype == CV_32S) || dtype == CV_32F', 'batchDistance'), function() return f.bf_matcher(n):match(qf, tf) end) end
err(cvsays('core/src/batch_distance.cpp', 303, 'K == 1 && update == 0 && mask.empty()', 'batchDistance'), function() return f.bf_matcher('l2', true):knn_match(q, t, 2) end)
for _, v in ipairs { 'l2sqr', 'inf', 'HAMMING', 'zzz', 1 } do err(("bad argument #1 to '?' (invalid option '%s')"):format(v), f.bf_matcher, v) end err("bad argument #1 to '?' (string expected, got table)", f.bf_matcher, {})
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.match, o) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.match, o, q) err("bad argument #4 to '?' (number expected, got no value)", o.knn_match, o, q, t)
err("bad argument #4 to '?' (k must be positive)", o.knn_match, o, q, t, 0) err("bad argument #4 to '?' (k must be positive)", o.knn_match, o, q, t, -1) err("bad argument #4 to '?' (number expected, got string)", o.knn_match, o, q, t, 'x') err("bad argument #4 to '?' (number has no integer representation)", o.knn_match, o, q, t, 1.5)
local function line(fn) local ok, e = pcall(fn) return (tostring(e):gsub('^[^:]*:%d+: ', '')) end
eq(line(function() return f.bf_matcher('l2', 'x') end), "bad argument #2 to 'bf_matcher' (boolean expected, got string)") eq(line(function() return f.bf_matcher('l2', 0) end), "bad argument #2 to 'bf_matcher' (boolean expected, got number)")
eq(select('#', o:release()), 0) eq(select('#', o:release()), 0) err("bad argument #1 to '?' (object has been released)", o.match, o, q, t) eq(line(function() return o:match(q, t) end), "calling 'match' on bad self (object has been released)")
do -- original, 2026-12-28: train 1 is nearest to query 2, which is nearest to train 0, which prefers query 1: the pair (2, 1) is the only one. So does OpenCV 3.4.20 (tests/cvfeat).
  local a, b = cv.mat.from_table(3, 1, 'float32', { 0, 10, 14 }), cv.mat.from_table(2, 1, 'float32', { 9, 100 }) local r = {}
  for _, m in ipairs(f.bf_matcher('l2', true):match(a, b)) do r[#r + 1] = m.query_idx .. ':' .. m.train_idx .. ':' .. m.distance end eq(table.concat(r, ' '), '2:1:1.0')
end
print('observed_cv_feat bf_matcher ok')

-- ---------- features2d.simple_blob_detector ----------
local function big(w, h) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do local v = 0x404040
  if x >= 20 and x < 60 and y >= 20 and y < 50 then v = 0xf0f0f0 end
  if x >= 80 and x < 130 and y >= 60 and y < 100 then v = 0x2040c0 end
  if (x - 40) * (x - 40) + (y - 85) * (y - 85) <= 196 then v = 0x000000 end
  if x >= 90 and x < 100 and y >= 15 and y < 45 then v = 0xffff00 end
  if x >= 110 and x < 150 and y >= 20 and y < 40 and (x // 5 + y // 5) % 2 == 0 then v = 0xffffff end
  i:set_color(x, y, v) end end return i end
local im = big(160, 120) local g = cv.cvt_color(cv.from_image(im), 'BGR2GRAY')
local D = f.simple_blob_detector() mt = getmetatable(D) eq(mt.__name, 'cv.vision.detector') eq(mt.__index, mt) do local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name detect release') end
local FIVE = '{{angle=-1f,class_id=-1,octave=0,response=0f,size=28.6356f,x=40f,y=85f},{angle=-1f,class_id=-1,octave=0,response=0f,size=6.32456f,x=137f,y=28.7442f},{angle=-1f,class_id=-1,octave=0,response=0f,size=6.32456f,x=122.135f,y=30.1081f},{angle=-1f,class_id=-1,octave=0,response=0f,size=6.32456f,x=117f,y=32f},{angle=-1f,class_id=-1,octave=0,response=0f,size=6.32456f,x=128.25f,y=30.75f}}'
eq(sh(D:detect(g)), FIVE) eq(sh(D:detect(im)), FIVE) eq(sh(D:detect(cv.from_image(im))), FIVE)
local function kp(o, m) local k = f.simple_blob_detector(o):detect(g, m) local r = { #k } for i = 1, #k do r[#r + 1] = ('%.6g,%.6g,%.6g'):format(k[i].x, k[i].y, k[i].size) end return table.concat(r, ' ') end
local DEF = '5 40,85,28.6356 137,28.7442,6.32456 122.135,30.1081,6.32456 117,32,6.32456 128.25,30.75,6.32456' local SMALL = '4 137,28.7442,6.32456 122.135,30.1081,6.32456 117,32,6.32456 128.25,30.75,6.32456'
eq(kp(nil), DEF) eq(kp({}), DEF) eq(kp({ blob_color = 255 }), '1 39.5,34.5,39.6232') eq(kp({ filter_by_color = false }), DEF:gsub('^5', '6') .. ' 39.5,34.5,39.6232') eq(kp({ min_area = 100 }), '1 40,85,28.6356') eq(kp({ min_area = '100' }), '1 40,85,28.6356') eq(kp({ max_area = 100 }), SMALL)
eq(kp({ filter_by_area = false }), DEF) eq(kp({ min_threshold = 100 }), '4 137,28.7647,6.32456 122.167,30.1667,6.32456 117,32,6.32456 128.667,30.3333,6.32456') eq(kp({ max_threshold = 70 }), '1 40,85,28.6356') eq(kp({ threshold_step = 50 }), '3 137,29.1429,6.32456 123.667,30.3333,6.32456 117,32,6.32456')
eq(kp({ min_distance = 40 }), '2 40,85,28.6356 129.588,29.5294,6.32456') eq(kp({ filter_by_circularity = true }), DEF) eq(kp({ filter_by_circularity = true, min_circularity = 0.9 }), SMALL) eq(kp({ filter_by_circularity = true, max_circularity = 0.8, min_circularity = 0 }), '0')
eq(kp({ min_convexity = 0.999 }), SMALL) eq(kp({ filter_by_inertia = false }), DEF) eq(kp({ filter_by_convexity = false }), DEF) eq(kp({ min_area = -5 }), DEF) eq(kp({ min_area = 500, max_area = 100 }), '0')
-- names the original does not read
for _, o in ipairs { { min_repeatability = 16 }, { repeatability = 16 }, { min_dist_between_blobs = 40 }, { max_inertia_ratio = 0.5 }, { max_convexity = 0.5 }, { minArea = 100 }, { color = 255 }, { zzz = 1 }, { min_repeatability = 0 }, { min_repeatability = 1.5 } } do eq(kp(o), DEF, next(o)) end
eq(kp({ blob_color = 255, max_area = 100000, filter_by_convexity = false }), '2 45.6801,37.3808,39.6232 129.5,29.5,28.4605') eq(kp({ blob_color = 255, max_area = 100000, filter_by_convexity = false, min_inertia_ratio = 0.7 }), '0')
eq(kp({ blob_color = 255, max_area = 100000, filter_by_convexity = false, filter_by_inertia = false }), '3 51.3421,36.6053,39.6232 129.5,29.5,28.4605 94.5,29.5,21.0238') eq(kp({ blob_color = 255, max_area = 100000, filter_by_convexity = false, filter_by_inertia = false, min_inertia_ratio = 0.7 }), '3 51.3421,36.6053,39.6232 129.5,29.5,28.4605 94.5,29.5,21.0238')
eq(kp({ filter_by_color = false, filter_by_inertia = false, filter_by_convexity = false, filter_by_area = false }), '7 53.1667,76.5,28.6356 131.028,29.7778,6.32456 119.045,30.4091,6.32456 142,27,6.32456 126,31,6.32456 39.5,34.5,39.6232 94.5,29.5,21.0238')
eq(kp({ threshold_step = 3, min_threshold = 10, max_threshold = 250 }), '5 40,85,28.6356 137,28.6848,6.32456 122,30.1953,6.32456 117,32,6.32456 127.556,31.4444,6.32456')
eq(kp(nil, cv.rectangle(cv.threshold(g, 255, 255, 'binary'), 100, 0, 159, 119, 255, -1)), SMALL)
err("bad argument #1 to '?' (table expected, got number)", f.simple_blob_detector, 1) err("bad argument #-1 to '?' (number expected, got string)", f.simple_blob_detector, { min_area = 'x' }) err("bad argument #-1 to '?' (boolean expected, got number)", f.simple_blob_detector, { filter_by_area = 1 })
err("bad argument #-1 to '?' (number expected, got string)", f.simple_blob_detector, { blob_color = 'x' }) err("bad argument #-1 to '?' (number has no integer representation)", f.simple_blob_detector, { blob_color = 1.5 })
for _, o in ipairs { { threshold_step = 0 }, { threshold_step = -5 }, { min_threshold = 200, max_threshold = 100 }, { min_threshold = 100, max_threshold = 100 } } do err("bad argument #1 to '?' (invalid blob thresholds)", f.simple_blob_detector, o) end
err("bad argument #2 to '?' (expected image_object or cv.mat)", D.detect, D) err("bad argument #2 to '?' (unsupported image depth for this operation)", D.detect, D, g:astype('float32')) err("bad argument #3 to '?' (expected image_object or cv.mat)", D.detect, D, g, 5)
err("bad argument #3 to '?' (expected matching uint8 mask)", D.detect, D, g, im) err("bad argument #3 to '?' (expected matching uint8 mask)", D.detect, D, g, cv.resize(g, 80, 60))
eq(line(function() return D:detect(g:astype('float32')) end), "bad argument #1 to 'detect' (unsupported image depth for this operation)") eq(select('#', D:release()), 0) err("bad argument #1 to '?' (object has been released)", D.detect, D, g)
print('observed_cv_feat simple_blob_detector ok')

-- ---------- objdetect.qr_code_detector ----------
-- The cells of the code "hello world" as utils.qr_encode drew it on the original and as its detector gave them back (third result); 6 pixels a cell, 17 white pixels around.
local CELLS = { '#######..#.##.#######', '#.....#.##.#..#.....#', '#.###.#.##..#.#.###.#', '#.###.#..#.#..#.###.#', '#.###.#.#...#.#.###.#', '#.....#.#..##.#.....#', '#######.#.#.#.#######', '........#####........', '##.#..##.##...###.##.', '...#.#.####...###..##', '#.#..##..##.#..#.##.#',
  '.##.##.#####..#.##.##', '###.#.##..#.##.##....', '........#.##......#.#', '#######.#.....######.', '#.....#..####..#....#', '#.###.#....#.#.....#.', '#.###.#.###....######', '#.###.#..#..#.#.#.#.#', '#.....#.#..#.#.......', '#######.##..#.##.#.#.' }
local function qrpic(cell, pad, bg) local n = #CELLS local size = n * cell local i = image.new(size + 2 * pad, size + 2 * pad)
  for y = 0, size + 2 * pad - 1 do for x = 0, size + 2 * pad - 1 do local v = bg or 0xffffff local cx, cy = (x - pad) // cell + 1, (y - pad) // cell + 1 if x >= pad and y >= pad and cx <= n and cy <= n and CELLS[cy]:sub(cx, cx) == '#' then v = 0 end i:set_color(x, y, v) end end return i end
local function cells(m) local w, h = m:size() local o = {} for y = 0, h - 1 do local r = {} for x = 0, w - 1 do local v = m:get(y, x) r[#r + 1] = v == 0 and '#' or v == 255 and '.' or '?' end o[#o + 1] = table.concat(r) end return table.concat(o, '\n') end
local function starts(a, b) if a:sub(1, #b) ~= b then error(('got %s, want %s'):format(a, b), 2) end end
local Q = cv.objdetect.qr_code_detector() mt = getmetatable(Q) eq(mt.__name, 'cv.vision.qr') eq(mt.__index, mt) do local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name decode detect detect_and_decode release') end
eq(type(cv.objdetect.qr_code_detector(1)), 'userdata') eq(type(cv.objdetect.qr_code_detector({})), 'userdata')
eq(all(Q:detect_and_decode(im)), 'nil | {} | nil') eq(all(Q:detect_and_decode(g)), 'nil | {} | nil') eq(all(Q:detect(g)), '{}') eq(select('#', Q:detect_and_decode(g)), 3)
local code = qrpic(6, 17) local CORNERS = '{{x=17f,y=17f},{x=142f,y=17f},{x=142f,y=142f},{x=17f,y=142f}}'
eq(sh(Q:detect(code)), CORNERS) local text, pts, straight = Q:detect_and_decode(code) eq(text, 'hello world') eq(sh(pts), CORNERS) eq(tostring(straight), 'cv.mat(21x21x1 uint8)') eq(cells(straight), table.concat(CELLS, '\n'))
text, straight = Q:decode(code, pts) eq(text, 'hello world') eq(cells(straight), table.concat(CELLS, '\n')) eq((Q:decode(cv.cvt_color(cv.from_image(code), 'BGR2GRAY'), pts)), 'hello world') eq((Q:decode(code, { { 17, 17 }, { 142, 17 }, { 142, 142 }, { 17, 142 } })), 'hello world')
eq(all(Q:decode(code, { { x = 0, y = 0 }, { x = 50, y = 0 }, { x = 50, y = 50 }, { x = 0, y = 50 } })), 'nil | nil') eq(select('#', Q:decode(code, { { x = 0, y = 0 }, { x = 50, y = 0 }, { x = 50, y = 50 }, { x = 0, y = 50 } })), 2)
eq(sh(select(2, Q:detect_and_decode(qrpic(4, 10)))), '{{x=10f,y=10f},{x=93f,y=10f},{x=93f,y=93f},{x=10f,y=93f}}') starts(all(Q:detect_and_decode(qrpic(2, 8))), 'hello world | {{x=8f,y=8f},{x=49f,y=8f},{x=49f,y=49f},{x=8f,y=49f}}')
starts(all(Q:detect_and_decode(qrpic(6, 17, 0xb0b0b0))), 'hello world | ' .. CORNERS)
local M = cv.from_image(code)
-- turned and mirrored codes: the first corner is the code's own top left one, the cells stand upright (28 Dec 2026). 90, 180 and 270 are no codes of `rotate`: such a picture stays as it is
do local K = { '{x=17f,y=17f}', '{x=142f,y=17f}', '{x=142f,y=142f}', '{x=17f,y=142f}' } local function from(k) return '{' .. K[k] .. ',' .. K[k % 4 + 1] .. ',' .. K[(k + 1) % 4 + 1] .. ',' .. K[(k + 2) % 4 + 1] .. '}' end
  for code2, k in pairs { [0] = 2, [1] = 3, [2] = 4 } do local R = cv.rotate(M, code2) local t2, p2, s2 = Q:detect_and_decode(R) eq(t2, 'hello world', code2) eq(sh(p2), from(k), code2) eq(cells(s2), table.concat(CELLS, '\n'), code2) eq((Q:decode(R, p2)), 'hello world', code2) end
  for code2, k in pairs { [1] = 2, [0] = 4 } do local t2, p2, s2 = Q:detect_and_decode(cv.flip(M, code2)) eq(t2, nil) eq(s2, nil) eq(sh(p2), from(k), 'mirrored') end end
for _, a in ipairs { 90, 180, 270 } do local t2, p2 = Q:detect_and_decode(cv.rotate(M, a)) eq(t2, 'hello world', a) eq(sh(p2), CORNERS, a) end
starts(all(Q:detect_and_decode(cv.resize(M, 200, 200))), 'hello world | {{x=21f,y=21f},{x=178f,y=21f},{x=178f,y=178f},{x=21f,y=178f}}')
-- turned by 20 degrees the original's corners are 20.9886,65.2769  140.08,21.9708  183.146,140.401  64.8673,183.412: here within two pixels of them
do local rot = cv.warp_affine(cv.from_image(qrpic(6, 40)), cv.get_rotation_matrix_2d({ x = 103, y = 103 }, 20, 1), 206, 206, { border_value = 0xffffff }) local t2, p2, m2 = Q:detect_and_decode(rot) eq(t2, 'hello world') eq(tostring(m2), 'cv.mat(21x21x1 uint8)')
  local want = { 20.9886, 65.2769, 140.08, 21.9708, 183.146, 140.401, 64.8673, 183.412 } for i = 1, 4 do if math.abs(p2[i].x - want[2 * i - 1]) > 2 or math.abs(p2[i].y - want[2 * i]) > 2 then error(('corner %d: %g, %g'):format(i, p2[i].x, p2[i].y)) end end end
err("bad argument #2 to '?' (expected image_object or cv.mat)", Q.detect, Q) err("bad argument #2 to '?' (expected image_object or cv.mat)", Q.decode, Q) err("bad argument #2 to '?' (expected image_object or cv.mat)", Q.detect_and_decode, Q)
err("bad argument #3 to '?' (table expected, got no value)", Q.decode, Q, g) err("bad argument #3 to '?' (QR decoding needs four corners)", Q.decode, Q, code, {}) err("bad argument #3 to '?' (QR decoding needs four corners)", Q.decode, Q, code, { { x = 0, y = 0 }, { x = 50, y = 0 }, { x = 50, y = 50 } })
err("bad argument #-1 to '?' (expected point {x,y})", Q.decode, Q, code, { 1, 2, 3, 4 }) err("bad argument #1 to '?' (cv.vision.qr expected, got number)", Q.detect, 5, M) err("bad argument #1 to '?' (cv.vision.qr expected, got cv.vision.matcher)", Q.detect, f.bf_matcher(), M)
eq(select('#', Q:release()), 0) err("bad argument #1 to '?' (object has been released)", Q.detect, Q, g)
-- the names of these groups that are not made here are absent, not stubs
for group, names in pairs { features2d = '', objdetect = '' } do for n in names:gmatch('%S+') do eq(cv[group][n], nil, n) end end
do local n = {} for k in pairs(cv.xfeatures2d) do n[#n + 1] = k end eq(table.concat(n, ' '), 'surf') end      -- all the original has in it: observed_cv_surf.lua
print('observed_cv_feat qr_code_detector ok')
