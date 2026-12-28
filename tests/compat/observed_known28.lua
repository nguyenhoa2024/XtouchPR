-- Differences that were written down and closed on 2026-12-28: the same calls as on the original (1.3.8-20261225) and what it answered.
local cv = require('image.cv')
local function hex(m) return (m:bytes():gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
local function is(a, b, what) if a ~= b then error(what .. ': want ' .. tostring(b) .. ', have ' .. tostring(a), 2) end end
local ALL = '\1\2\3\4\5\6\7\8\9\10\11\12\13\14\15\16'

-- roi and reshape show the pixels of the matrix they come from, whichever way the value was written, and keep them alive
do
  local m = cv.mat.from_bytes(4, 4, 'uint8', ALL) local s = m:reshape(2, 8) s:set(0, 5, 77) is(hex(m), '01020304054d0708090a0b0c0d0e0f10', 'through reshape') m:set(0, 0, 66) is(hex(s), '42020304054d0708090a0b0c0d0e0f10', 'into reshape')
  local r = m:roi(1, 1, 2, 2) is(hex(r), '4d070a0b', 'roi')
  for _, k in ipairs { { 1, 4 }, { 4, 1 } } do local ok, why = pcall(r.reshape, r, k[1], k[2]) assert(not ok and why:find('matrix.cpp:1116: error: (-13:Image step is wrong) The matrix is not continuous, thus its number of rows can not be changed in function \'reshape\'\n', 1, true), why) end
  is(tostring(r:reshape(2, 1, 2)), 'cv.mat(1x2x2 uint8)', 'two channels') r:reshape(2, 2):set(1, 1, 200) is(hex(m), '42020304054d0708090ac80c0d0e0f10', 'reshape of a roi')
  m:roi(0, 1, 4, 2):reshape(1, 8):set(0, 0, 201) is(hex(m), '42020304c94d0708090ac80c0d0e0f10', 'whole rows') r:roi(1, 0, 1, 2):set(0, 0, 202) is(hex(m), '42020304c94dca08090ac80c0d0e0f10', 'roi of a roi') is(hex(r), '4dca0ac8', 'the roi between')
  m:reshape(2, 2, 4):set(1, 1, { 1, 2, 3, 4 }) is(hex(m), '42020304c94dca08090ac80c01020304', 'four channels') m = nil collectgarbage() collectgarbage() is(hex(r), '4dca0ac8', 'kept') is(hex(s), '42020304c94dca08090ac80c01020304', 'kept')
  local c = s:clone() c:set(0, 0, 1) is(s:get(0, 0), 66, 'a clone is its own')
end
do                                                                                                -- a function that writes in place, on the region and on the whole
  local m = cv.mat.from_bytes(4, 4, 'uint8', ALL) local r, t = m:roi(1, 1, 2, 2), m:roi(2, 0, 2, 4) cv.threshold(r, 8, 255, 'binary', { inplace = true }) is(hex(r), '0000ffff', 'in place') is(hex(m), '010203040500000809ffff0c0d0e0f10', 'in place, whole') is(hex(t), '03040008ff0c0f10', 'the other region')
  cv.threshold(m, 8, 255, 'binary', { inplace = true }) is(hex(m), '000000000000000' .. '0ffffffffffffffff', 'whole') is(hex(r), '0000ffff', 'seen in the region')
end
do                                                                                                -- against plain Lua: many regions, random writes, wide elements
  local rnd = 7 local function dice(n) rnd = (rnd * 1103515245 + 12345) & 0x7fffffff return (rnd >> 8) % n end
  for _, kind in ipairs { 'uint8C3', 'int16', 'float64C2' } do local ch = tonumber(kind:match 'C(%d)$' or 1) local m, want, views = cv.mat.zeros(9, 11, kind), {}, {} for i = 0, 9 * 11 * ch - 1 do want[i] = 0 end views[1] = { m, 0, 0, 11, 9 }
    for step = 1, 400 do
      if step % 9 == 0 then local p = views[dice(#views) + 1] local x, y = dice(p[4]), dice(p[5]) local w, h = 1 + dice(p[4] - x), 1 + dice(p[5] - y) views[#views + 1] = { p[1]:roi(x, y, w, h), p[2] + x, p[3] + y, w, h } if #views > 12 then table.remove(views, 1 + dice(12)) collectgarbage() end end
      local v = views[dice(#views) + 1] local x, y, c, z = dice(v[4]), dice(v[5]), dice(ch), dice(200) v[1]:set(y, x, z, c) want[((v[3] + y) * 11 + v[2] + x) * ch + c] = z
      if step % 20 == 0 then for _, q in ipairs(views) do for a = 0, q[5] - 1 do for b = 0, q[4] - 1 do for k = 0, ch - 1 do is(q[1]:get(a, b, k), want[((q[3] + a) * 11 + q[2] + b) * ch + k], kind .. ' step ' .. step) end end end end end
    end end
end
-- up to 512 channels, as OpenCV
is(tostring(cv.mat.zeros(1, 2, 'uint8C65')), 'cv.mat(2x1x65 uint8)', 'channels') is(tostring(cv.mat.zeros(1, 2, 'uint8C512')), 'cv.mat(2x1x512 uint8)', 'channels')
do local ok, why = pcall(cv.mat.zeros, 1, 2, 'uint8C513') is(why, "bad argument #3 to '?' (invalid matrix type or channel count)", 'channels') local m = cv.mat.zeros(1, 2, 'float32C512') m:set(0, 1, 5, 511) is(m:clone():get(0, 1, 511), 5.0, 'the last channel') end

-- the four words of `motion`
do
  local function pic(f) local b = {} for y = 0, 47 do for x = 0, 63 do local u, v = f(x, y) b[#b + 1] = string.char(math.floor(128 + 60 * math.sin(u / 5) + 50 * math.cos(v / 7))) end end return cv.mat.from_bytes(48, 64, 'uint8', table.concat(b)) end
  local a, b = pic(function(x, y) return x, y end), pic(function(x, y) return x * 1.03 + 0.02 * y + 1, y * 0.99 - 0.03 * x + 0.5 end)
  for w, t in pairs { translation = { 0.98061101898192, 1, 0, -2.4994356632233, 0, 1, 0.63125389814377 }, euclidean = { 0.99204127235359, 0.99967622756958, -0.025445364415646, -1.8832938671112, 0.025445364415646, 0.99967622756958, -0.23582679033279 },
    affine = { 0.9946018244328, 0.96786975860596, -0.017044670879841, -0.93808674812317, 0.032273691147566, 0.98888373374939, -0.21450752019882 } } do
    local rho, m = cv.video.find_transform_ecc(a, b, { motion = w }) assert(math.abs(rho - t[1]) < 1e-6, w) for i = 0, 5 do assert(math.abs(m:get(i // 3, i % 3) - t[i + 2]) < 2e-5, w .. ' ' .. i .. ' ' .. m:get(i // 3, i % 3)) end end
  is(tostring(select(2, cv.video.find_transform_ecc(a, a, { motion = 'homography' }))), 'cv.mat(3x3x1 float32)', 'homography')
end

-- ---------- pictures written and read: sums of the bytes the original gave on 28 Dec 2026 ----------
do
  local function sum(s) local a = 5381 for i = 1, #s do a = (a * 33 + s:byte(i)) & 0xffffffff end return a end
  local function byte(x, y, c) return string.char((x * 7 + y * 13 + c * 50 + (x * y) // 9) % 256) end
  local function wide(x, y, c) return string.pack('<f', (x * 7 + y * 13 + c * 50) % 300) end
  local function pic(kind, ch, w, h, f) local b = {} for y = 0, h - 1 do for x = 0, w - 1 do for c = 0, ch - 1 do b[#b + 1] = f(x, y, c) end end end return cv.mat.from_bytes(h, w, kind .. 'C' .. ch, table.concat(b)) end
  for i, t in ipairs {                                                                             -- { ext, matrix, options, size and sum of the file, then of the pixels read with -1, 0 and 1 } ; false: not the same on purpose
    { '.webp', pic('uint8', 4, 40, 30, byte), nil, 516, 1446652694, 1189763881, 755511744, 467108384 },
    { '.webp', pic('uint8', 1, 40, 30, byte), nil, 258, 3249095583, 1390942976, 3988213134, 1390942976 },
    { '.webp', pic('uint8', 3, 40, 30, byte), { 64, 80 }, 846, 1498814093, 174266604, 1845409006, 174266604 },
    { '.webp', pic('uint8', 4, 40, 30, byte), { 64, 10 }, 620, 3687843784, 3754830216, 1872208387, 3026732255 },
    { '.webp', pic('float32', 3, 20, 10, wide), { 64, 101 }, 106, 2878212134, 4194703102, 1940200440, 4194703102 },
    { '.hdr', pic('uint8', 1, 40, 30, byte), nil, 4346, 2549081877, 465474785, 2018546844, 2018546844 },
    { '.hdr', pic('float32', 3, 40, 30, function(x, y, c) return string.pack('<f', (x // 4 * 0.7 + y * 1.3 + c * 5) % 9) end), nil, 2193, 1917414099, 4041258601, 1449412329, 1449412329 },
    { '.pic', pic('uint8', 3, 40, 30, byte), { 80, 0 }, 4847, 3493825960, 53170429, 2630991361, 2630991361 },
    { '.hdr', pic('float64', 3, 9, 9, function(x, y, c) return string.pack('<d', x + y + c) end), nil, 391, 2492442443, 2251686944, 533063824, 533063824 },
    { '.ras', pic('uint8', 1, 41, 30, byte), nil, 1292, false, false, false, 1857830197 },          -- its last filling byte is whatever was in memory; with -1 and 0 it reads one channel as black, ours as written
    { '.sr', pic('uint8', 4, 41, 30, byte), nil, 4952, 1580508638, 793493021, 53072039, 793493021 },
    { '.ras', pic('uint8', 3, 41, 30, byte), nil, 3752, 1859205140, 1071373865, 3979163194, 1071373865 },
    { '.ras', pic('float32', 3, 11, 10, wide), nil, 372, false, 2968553948, 289173640, 2968553948 },
  } do
    local what = ('picture %d %s'):format(i, t[1]) local s = assert(cv.imgcodecs.imencode(t[1], t[2], t[3])) is(#s, t[4], what) if t[5] then is(sum(s), t[5], what .. ' file') end
    for k, f in ipairs { -1, 0, 1 } do local r = assert(cv.imgcodecs.imdecode(s, f)) if t[5 + k] then is(sum(r:bytes()), t[5 + k], what .. ' read ' .. f) end end
    for cut = 0, #s - 1, math.max(1, #s // 40) do pcall(cv.imgcodecs.imdecode, s:sub(1, cut), -1) end
    for at = 1, #s, math.max(1, #s // 60) do pcall(cv.imgcodecs.imdecode, s:sub(1, at - 1) .. string.char(s:byte(at) ~ 255) .. s:sub(at + 1), -1) end
  end
  local one = pic('uint8', 1, 41, 30, byte) is(cv.imgcodecs.imdecode(cv.imgcodecs.imencode('.ras', one), -1):bytes(), one:bytes(), 'one channel comes back')
  for _, ext in ipairs { '.tiff', '.jp2', '.exr', '.gif', '.heic' } do local s, why = cv.imgcodecs.imencode(ext, one) is(s, nil, ext) assert(why:find("could not find encoder for the specified extension in function 'imencode'", 1, true), why) end
  local s, why = cv.imgcodecs.imencode('.hdr', pic('uint8', 4, 9, 9, byte)) is(s, nil, 'hdr, four channels') assert(why:find('input_img.channels() == 3', 1, true), why)
  s, why = cv.imgcodecs.imencode('.hdr', pic('uint8', 3, 9, 9, byte), { 80, 5 }) is(s, nil, 'hdr, option') assert(why:find("'compression' is 5", 1, true), why)
end
-- ---------- models of point pairs: 40 pairs, some of them wrong; the marks belong to the refined model (ransac, rho), the default confidence of the homography is 0.99 ----------
do local cv, seed = require('image.cv'), 1 local function rnd(n) seed = (seed * 1103515245 + 12345) & 0x7fffffff return (seed >> 8) % n end
  local function pairs_of(k, flat) seed = k local s, d = {}, {} for i = 1, 40 do local x, y = rnd(600), rnd(400) s[i] = { x = x, y = y } if rnd(100) < 60 then d[i] = { x = rnd(600) } d[i].y = rnd(400)
    else local w = flat and 1 or 1 + 0.0004 * x + 0.0002 * y local p = rnd(500) / 100 local q = rnd(500) / 100 d[i] = { x = (1.1 * x + 0.1 * y + 5) / w + p, y = (-0.05 * x + 0.95 * y + 8) / w + q } end end return s, d end
  for _, c in ipairs {
    { 1580, false, 'find_homography', {}, '1.096153 0.0836192 10.51391 -0.04397219 0.945578 8.038309 0.0004058239 0.0001646288 1', '1011000000101000101100001010100111110001' },
    { 1580, false, 'find_homography', { method = 'rho' }, '1.078874 0.1104594 7.395902 -0.04989906 0.9373006 11.27486 0.000353161 0.0002265096 1', '1011100010100110101000001000100111111001' },
    { 1580, false, 'find_homography', { method = 'rho', threshold = 6, max_iters = 500, confidence = 0.9 }, '1.061737 0.07879634 13.45716 -0.05214161 0.9151824 13.61585 0.0003421351 0.0001604553 1', '1011100010101110101110001010100111111001' },
    { 2879, false, 'find_homography', {}, '1.152768 0.1007893 2.315673 -0.03383396 0.9578678 9.059932 0.0004723833 0.0002158303 1', '1000000100110001001101110001100100001000' },
    { 2879, false, 'find_homography', { method = 'rho' }, '1.123581 0.1067084 4.010579 -0.05679314 0.9644993 11.25789 0.0003901621 0.0002566103 1', '1000010100110001001101110001100000101001' },
    { 2879, false, 'find_homography', { method = 'rho', threshold = 6, max_iters = 500, confidence = 0.9 }, '1.142812 0.1085926 3.176341 -0.04465824 0.9706371 9.95844 0.0004467139 0.000259881 1', '1000010100110011001101110001100100101001' },
    { 3135, true, 'estimate_affine_2d', {}, '1.099746 0.09880396 8.076715 -0.04545403 0.9437189 9.774673', '1100111010010111001011001010011000101001' },
    { 3135, true, 'estimate_affine_2d', { refine_iters = 0 }, '1.106692 0.09580286 6.599455 -0.04471281 0.9503043 7.79287', '1100101000000011001011001010001000101001' },
    { 3135, true, 'estimate_affine_2d', { method = 'lmeds' }, '1.096339 0.1011748 8.54856 -0.04939477 0.9453263 10.70992', '1101111010010111001011001010011000101001' },
    { 3135, true, 'estimate_affine_partial_2d', {}, '1.076663 0.1435424 6.640444 -0.1435424 1.076663 14.61041', '0000110000000010000000000000001000000001' },
    { 3135, true, 'estimate_affine_partial_2d', { refine_iters = 0 }, '1.076044 0.1434049 7.510143 -0.1434049 1.076044 14.51516', '0000110000000010000000000000001000000001' },
    { 3135, true, 'estimate_affine_partial_2d', { method = 'lmeds' }, '1.012823 0.1192004 30.11433 -0.1192004 1.012823 26.54369', '1101111110010111101011011010111010101001' },
    { 1580, true, 'estimate_affine_2d', {}, '1.100303 0.09905937 6.742155 -0.05031309 0.9472798 11.12163', '1011100010101110101110001000100111011001' },
    { 1580, true, 'estimate_affine_2d', { refine_iters = 0 }, '1.101397 0.09809938 6.997401 -0.05227788 0.9457866 12.3038', '1011100010101110100110001000100111011001' },
    { 1580, true, 'estimate_affine_2d', { method = 'lmeds' }, '1.099225 0.09843893 7.384929 -0.04916186 0.9482554 10.35896', '1011100010101110101110001010100111111001' },
    { 1580, true, 'estimate_affine_partial_2d', {}, '1.04429 -0.00300496 41.74482 0.00300496 1.04429 -22.23572', '1000000000101000000100000000100101000000' },
    { 1580, true, 'estimate_affine_partial_2d', { refine_iters = 0 }, '1.040782 -0.001709643 42.62299 0.001709643 1.040782 -21.88784', '1000000000101000000100000000100101000000' },
    { 1580, true, 'estimate_affine_partial_2d', { method = 'lmeds' }, '1.050647 0.03602396 24.61612 -0.03602396 1.050647 -9.705466', '1011101010101111101110001010110111111011' },
  } do local s, d = pairs_of(c[1], c[2]) local h, m = cv.calib3d[c[3]](s, d, c[4]) local i = 0
    for v in c[5]:gmatch('%S+') do local got = h:get(i // 3, i % 3) assert(math.abs(got - tonumber(v)) <= 1e-7 + 1e-3 * math.abs(tonumber(v)), c[3] .. ' ' .. c[1] .. ' ' .. i .. ': ' .. got .. ' ' .. v) i = i + 1 end
    assert(m:bytes():gsub('.', function(b) return b:byte() end) == c[6], c[3] .. ' ' .. c[1] .. ': marks') end
end
