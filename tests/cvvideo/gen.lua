-- writes inputs (raw frames) and our results into $HOME
local cv = require('image.cv')
local H = os.getenv('HOME') .. '/'
local out = io.open(H .. 'ours.txt', 'w')
local function line(name, list) local t = {} for i, v in ipairs(list) do t[i] = type(v) == 'boolean' and (v and '1' or '0') or ('%.9g'):format(v) end out:write(name, ' ', table.concat(t, ' '), '\n') end
local function matlist(m) local s = m:bytes() local w, h = m:size() local c = m:channels() local d = tostring(m):match('(%a+%d+)%)') local t = {}
  if d == 'uint8' then for i = 1, #s do t[i] = s:byte(i) end else for i = 1, #s // 4 do t[i] = string.unpack('<f', s, 4 * i - 3) end end return t end
local function frame(W, Hh, dx, dy, k) local t = {} for y = 0, Hh - 1 do for x = 0, W - 1 do local X, Y = x - dx, y - dy t[#t + 1] = string.char(math.floor(128 + 50 * math.sin(X * 0.21 * k) + 40 * math.cos(Y * 0.17 * k) + 30 * math.sin((X + Y) * 0.11 * k) + 0.5)) end end return table.concat(t) end
local function save(name, s) local f = io.open(H .. name, 'wb') f:write(s) f:close() end
for _, c in ipairs { { 'a', 64, 48, 3, 2, 1 }, { 'b', 160, 120, 3, 2, 0.5 }, { 'c', 200, 150, -4.3, 2.6, 0.4 } } do
  local n, W, Hh, dx, dy, k = table.unpack(c)
  local s0, s1 = frame(W, Hh, 0, 0, k), frame(W, Hh, dx, dy, k) save(n .. '0.raw', s0) save(n .. '1.raw', s1)
  local a, b = cv.mat.from_bytes(Hh, W, 'uint8', s0), cv.mat.from_bytes(Hh, W, 'uint8', s1)
  local pts = {} for i = 1, 12 do pts[i] = { x = (i * 37 % W) + i * 0.25, y = (i * 53 % Hh) + i * 0.125 } end pts[13] = { x = -30, y = 5 } pts[14] = { x = W - 1, y = Hh - 1 } pts[15] = { x = 0, y = 0 }
  for _, o in ipairs { { 'lk', nil }, { 'lk0', { max_level = 0 } }, { 'lk9', { win_size = 9, max_level = 2, max_iters = 10, epsilon = 0.03 } }, { 'lkr', { win_size = { 15, 11 }, flags = 8 } } } do
    local p, st, er = cv.video.calc_optical_flow_pyr_lk(a, b, pts, o[2]) local t = {} for i = 1, #p do t[#t + 1] = p[i].x t[#t + 1] = p[i].y t[#t + 1] = st[i] t[#t + 1] = er[i] end line(n .. '_' .. o[1], t)
  end
  for _, o in ipairs { { 'affine', {} }, { 'translation', { motion_type = 'translation' } }, { 'euclidean', { motion_type = 'euclidean' } }, { 'homography', { motion_type = 'homography' } }, { 'aff20', { max_iters = 20, epsilon = 1e-7, gauss_filt_size = 3 } } } do
    local rho, w = cv.video.find_transform_ecc(a, b, o[2]) if rho then local t = matlist(w) table.insert(t, 1, rho) line(n .. '_ecc_' .. o[1], t) else line(n .. '_ecc_' .. o[1] .. '_FAILED', {}) print(w) end
  end
  for _, o in ipairs { { 'fb', nil }, { 'fbg', { flags = 256, win_size = 9, levels = 2, iterations = 2, poly_n = 7, poly_sigma = 1.5, pyr_scale = 0.6 } }, { 'fb1', { levels = 0, win_size = 5, iterations = 1 } } } do
    line(n .. '_' .. o[1], matlist(cv.video.calc_optical_flow_farneback(a, b, o[2])))
  end
end
-- background: a moving square over a static textured background, grey and colour
local W, Hh, N = 48, 40, 12
local function bgframe(i, cn) local t = {} for y = 0, Hh - 1 do for x = 0, W - 1 do for c = 1, cn do local v = (x * 5 + y * 3 + c * 40) % 200 + 20
  if x >= 4 + 3 * i and x < 14 + 3 * i and y >= 10 and y < 22 then v = 250 - c * 30 end if x >= 30 and x < 40 and y >= 25 and y < 35 and i >= 6 then v = v * 0.7 // 1 end t[#t + 1] = string.char(v) end end end return table.concat(t) end
for _, cn in ipairs { 1, 3 } do
  local mog, knn = cv.video.background_subtractor_mog2(), cv.video.background_subtractor_knn() local mog2 = cv.video.background_subtractor_mog2 { history = 5, var_threshold = 9, detect_shadows = false } local knn2 = cv.video.background_subtractor_knn { history = 3, dist2_threshold = 200, detect_shadows = false }
  for i = 0, N - 1 do
    local s = bgframe(i, cn) save(('bg%d_%02d.raw'):format(cn, i), s) local m = cv.mat.from_bytes(Hh, W, cn == 1 and 'uint8' or 'uint8C3', s)
    line(('bg%d_mog_%02d'):format(cn, i), matlist(mog:apply(m))) line(('bg%d_knn_%02d'):format(cn, i), matlist(knn:apply(m)))
    line(('bg%d_mog2_%02d'):format(cn, i), matlist(mog2:apply(m, i > 3 and 0.2 or nil))) line(('bg%d_knn2_%02d'):format(cn, i), matlist(knn2:apply(m, i > 3 and 0.3 or nil)))
    line(('bg%d_mogbg_%02d'):format(cn, i), matlist(mog:get_background_image())) line(('bg%d_knnbg_%02d'):format(cn, i), matlist(knn:get_background_image()))
  end
end
out:close() print('gen ok')
