-- image.cv: kernels with gaps, hit-miss, exact linear resize, borders of the warps.
--  (A) which words and numbers the original 1.3.8-20261225 takes, asked 2026-12-28 (one script for each call);
--  (B) the numbers: OpenCV 3.4.20 on the PC (tests/cvfeat, group img, compares many more of them);
--  (C) not on record from the original: marked UNVERIFIED.
local cv = require('image.cv')
local function text(m) local w, h = m:size() local o = {} for y = 0, h - 1 do local r = {} for x = 0, w - 1 do local v = m:get(y, x) r[#r + 1] = type(v) == 'table' and table.concat(v, ',') or ('%.9g'):format(v) end o[#o + 1] = table.concat(r, ' ') end return table.concat(o, '|') end
local function eq(m, want) local got = type(m) == 'userdata' and text(m) or tostring(m) if got ~= want then error(('got %s, want %s'):format(got, want), 2) end end
local function err(want, fn, ...) local ok, e = pcall(fn, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function mat(h, w, kind, t) return cv.mat.from_table(h, w, kind, t) end
local dot = mat(3, 5, 'uint8', { 0, 0, 0, 0, 0,  0, 0, 9, 0, 0,  0, 0, 0, 0, 0 })
-- a kernel with a gap is taken (A); dilate looks at the pixels under the kernel as it is, not turned round
eq(cv.dilate(dot, mat(1, 3, 'uint8', { 1, 0, 1 })), '0 0 0 0 0|0 9 0 9 0|0 0 0 0 0')
eq(cv.dilate(dot, mat(1, 3, 'uint8', { 1, 0, 0 })), '0 0 0 0 0|0 0 0 9 0|0 0 0 0 0')
eq(cv.erode(cv.bitwise_not(dot), mat(1, 3, 'uint8', { 1, 0, 1 })), '255 255 255 255 255|255 246 255 246 255|255 255 255 255 255')
-- hit-miss is the number 7 only (A)
eq(cv.morphology_ex(cv.threshold(dot, 5, 255), 7, mat(3, 3, 'int8', { 0, -1, 0, -1, 1, -1, 0, -1, 0 })), '0 0 0 0 0|0 0 255 0 0|0 0 0 0 0')
for _, w in ipairs { 'hitmiss', 'hit_miss' } do err('invalid morphology op: ' .. w, cv.morphology_ex, dot, w, mat(3, 3, 'uint8', { 1, 1, 1, 1, 1, 1, 1, 1, 1 })) end
-- INTER_LINEAR_EXACT is the number 5 only (A)
local ramp = mat(1, 4, 'uint8', { 0, 100, 200, 50 })
eq(cv.resize(ramp, 6, 1, 5), '0 50 117 183 125 50')
err('invalid interpolation code: linear_exact', cv.resize, ramp, 6, 1, 'linear_exact')
-- the border "transparent" is taken (A): what comes from outside stays 0
local small = mat(2, 3, 'uint8', { 1, 2, 3, 4, 5, 6 })
eq(cv.warp_affine(small, { 1, 0, 1, 0, 1, 0 }, 3, 2, 'nearest', 'transparent', 7), '0 1 2|0 4 5')
eq(cv.warp_affine(small, { 1, 0, 1, 0, 1, 0 }, 3, 2, 'nearest', 'constant', 7), '7 1 2|7 4 5')
-- UNVERIFIED: the original stopped answering at "isolated"; here the library's own sentence
err("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/copy.cpp:794: error: (-5:Bad argument) Unknown/unsupported border type in function 'borderInterpolate'\n", cv.warp_affine, small, { 1, 0, 1, 0, 1, 0 }, 3, 2, 'nearest', 'isolated')
-- numbers wider than a byte: area to half the size is the mean of four, cubic has negative weights
eq(cv.resize(mat(2, 4, 'uint16', { 0, 1000, 40000, 40002, 2000, 3000, 40004, 40006 }), 2, 1, 'area'), '1500 40003')
eq(cv.resize(mat(2, 4, 'float32', { 0, 1, 4, 5, 2, 3, 6, 7 }), 2, 1, 'linear'), '1.5 5.5')
