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
