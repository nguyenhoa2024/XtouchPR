-- the cases of GROUP.txt (gen.py) in the engine -> $HOME/out.txt; run.sh puts DIR and GROUP in front
local cv = require('image.cv') local f2 = cv.features2d local OUT = io.open(os.getenv('HOME') .. '/out.txt', 'w')
local function out(s) OUT:write(s, '\n') end
local function f32(v) return (string.unpack('f', string.pack('f', v))) end
local function readpgm(n) local f = assert(io.open(DIR .. n, 'rb')) f:read(2) local w, h = f:read('n', 'n', 'n') f:read(1) local d = f:read('a') f:close() return cv.mat.from_bytes(h, w, 'uint8', d), w, h end
local function readmat(n) local f = assert(io.open(DIR .. n, 'rb')) local r, c, k = f:read('l'):match('(%d+) (%d+) (%a)') local d = f:read('a') f:close() return cv.mat.from_bytes(tonumber(r), tonumber(c), k == 'u' and 'uint8' or 'float32', d) end
local FLAG = { extended = 1, upright = 1, filter_by_color = 1, filter_by_area = 1, filter_by_circularity = 1, filter_by_inertia = 1, filter_by_convexity = 1 } local MOD = { shift = 1, ang = 1, oct = 1, cid = 1, every3 = 1, every0 = 1 }
local function feature(algo, pic, mode, opts, mask)
  local g, w, h = readpgm(pic) local o, mod, m, k, d = {}, {}, nil, nil, nil
  for key, v in opts:gmatch('([%w_]+)=([^,]+)') do v = tonumber(v) if MOD[key] then mod[key] = v elseif FLAG[key] then o[key] = v ~= 0 else o[key] = v end end
  if mask ~= '-' then local a, b, c, e = mask:match('(%d+),(%d+),(%d+),(%d+)') a, b, c, e = tonumber(a), tonumber(b), tonumber(c), tonumber(e) m = cv.mat.zeros(h, w, 'uint8') for y = b, e - 1 do for x = a, c - 1 do m:set(y, x, 255) end end end
  local f = (algo == 'surf' and cv.xfeatures2d.surf or algo == 'blob' and f2.simple_blob_detector or f2[algo])(o)
  if mode == 'detect' then k = f:detect(g, m)
  elseif mode == 'dac' then k, d = f:detect_and_compute(g, m)
  else local r = {}
    if mode == 'grid' then local n = 0 for y = 2, h - 1, 9 do for x = 2, w - 1, 11 do r[#r + 1] = { x = x + 0.25 * (n % 4), y = y + 0.5 * (n % 2), size = 5 + n % 56, angle = n % 360, response = n, octave = mod.every0 and 0 or n % 5, class_id = n } n = n + 1 end end
    else k = f:detect(g, m) for i = #k, 1, -1 do local p = k[i] if mod.every3 then if (i - 1) % 3 == 0 then p.size = 0 p.angle = 5 end if (i - 1) % 7 == 0 then p.x = f32(p.x + f32(0.37)) end end r[#r + 1] = p end end
    for _, p in ipairs(r) do if mod.cid then p.class_id = mod.cid end if mod.oct then p.octave = mod.oct end if mod.ang then p.angle = mod.ang end if mod.shift then p.x = p.x + mod.shift p.y = p.y - mod.shift end end
    k, d = f:compute(g, r) end
  local t = { #k } for i = 1, #k do local p = k[i] t[i + 1] = ('%.9g,%.9g,%.9g,%.9g,%.9g,%s,%s'):format(p.x, p.y, p.size, p.angle, p.response, tostring(p.octave), tostring(p.class_id)) end out(table.concat(t, ' '))
  if d then local c, r = d:size() if r > 0 then local kind = tostring(d):match('(%a+%d+)%)') out(('%dx%d %s'):format(c, r, kind))
    for y = 0, r - 1 do local q = {} for x = 0, c - 1 do q[x + 1] = (kind == 'uint8' and '%02x' or '%.9g '):format(d:get(y, x)) end out(table.concat(q)) end end end
end
local function robust(kind, method, thr, iters, conf, refine, file)
  local a, b = {}, {} for l in io.lines(DIR .. file) do local x, y, u, v = l:match('(%S+) (%S+) (%S+) (%S+)') a[#a + 1] = { x = tonumber(x), y = tonumber(y) } b[#b + 1] = { x = tonumber(u), y = tonumber(v) } end
  local m, mask = cv.calib3d[({ homography = 'find_homography', affine = 'estimate_affine_2d', partial = 'estimate_affine_partial_2d' })[kind]](a, b, { method = method, threshold = tonumber(thr), max_iters = tonumber(iters), confidence = tonumber(conf), refine_iters = tonumber(refine) })
  if not m then return out('nil') end local w, h = m:size() local t = {} for i = 0, w * h - 1 do t[#t + 1] = ('%.17g '):format(m:get(i // 3, i % 3)) end t[#t + 1] = '|' for i = 0, #a - 1 do t[#t + 1] = mask:get(i, 0) ~= 0 and '1' or '0' end out(table.concat(t))
end
local function match(norm, cross, k, q, t)
  q, t, k = readmat(q), readmat(t), tonumber(k)
  local function row(l) local r = {} for i, e in ipairs(l) do r[i] = ('%d:%d:%.9g '):format(e.query_idx, e.train_idx, e.distance) end out(table.concat(r)) end
  if norm == 'kdtree' or norm == 'lsh' then for _, l in ipairs(f2.flann_matcher(norm):knn_match(q, t, k)) do local r = {} for i, e in ipairs(l) do r[i] = e.distance end table.sort(r) for i = 1, #r do r[i] = ('%.9g '):format(r[i]) end out(table.concat(r)) end return end
  local m = f2.bf_matcher(norm, cross == '1') if k == 0 then return row(m:match(q, t)) end for _, l in ipairs(m:knn_match(q, t, k)) do row(l) end
end
local function picture(w, h, cn, kind, seed)
  local t = {} for y = 0, h - 1 do for x = 0, w - 1 do for c = 0, cn - 1 do local v = (x * x * 31 + y * y * 17 + x * y * 7 + c * 90 + seed * 13 + x * 37 + y * 11) % 251
    t[#t + 1] = kind == 'uint8' and (v > 125 and 255 - v % 7 or v) or kind == 'int8' and v - 125 or kind == 'uint16' and v * 261 or kind == 'int16' and v * 261 - 32500 or kind == 'int32' and v * 8000001 - 1000000000 or v / 8.0 - 3 end end end
  return cv.mat.from_table(h, w, kind .. 'C' .. cn, t)
end
local function imgproc(w, h, cn, kind, seed, op, ...)
  w, h, cn = tonumber(w), tonumber(h), tonumber(cn) local a, v, o = picture(w, h, cn, kind, tonumber(seed)), { ... }, nil local function n(i) return tonumber(v[i]) end
  if op == 'erode' or op == 'dilate' or op == 'hit' then local k = {} for c in v[4]:gmatch '.' do k[#k + 1] = c == '1' and 1 or c == '-' and -1 or 0 end k = cv.mat.from_table(n(2), n(1), op == 'hit' and 'int8' or 'uint8', k)
    if op == 'hit' then o = cv.morphology_ex(cv.threshold(a, 125, 255), 7, k, math.tointeger(n(3))) else o = cv[op](a, k, math.tointeger(n(3))) end
  elseif op == 'resize' then o = cv.resize(a, n(1), n(2), n(3))
  elseif op == 'exact' then o = cv.resize(a, n(1), n(2), 5)
  else local s = op == 'affine' and 6 or op == 'perspective' and 9 or 0 local m = {} for i = 1, s do m[i] = n(i) end local dw, dh, how, b = n(s + 1), n(s + 2), math.tointeger(n(s + 3)), math.tointeger(n(s + 4)) if b == 5 then b = 'transparent' end
    if s > 0 then o = cv['warp_' .. op](a, m, dw, dh, how, b, 7) else local X, Y = {}, {} for y = 0, dh - 1 do for x = 0, dw - 1 do X[#X + 1] = x * 0.83 + y * 0.21 - 2.5 Y[#Y + 1] = y * 0.77 - x * 0.13 + 1.25 end end
      o = cv.remap(a, cv.mat.from_table(dh, dw, 'float32', X), cv.mat.from_table(dh, dw, 'float32', Y), how, b, 7) end end
  local W, H = o:size() local t = { ('%dx%dx%d'):format(W, H, cn) } for y = 0, H - 1 do for x = 0, W - 1 do local q = o:get(y, x) if type(q) == 'table' then for c = 1, #q do t[#t + 1] = ('%.17g'):format(q[c]) end else t[#t + 1] = ('%.17g'):format(q) end end end out(table.concat(t, ' '))
end
for line in io.lines(DIR .. GROUP .. '.txt') do local a = {} for s in line:gmatch('%S+') do a[#a + 1] = s end out('== ' .. a[1])
  local ok, e = pcall(a[2] == 'robust' and robust or a[2] == 'match' and match or a[2] == 'img' and imgproc or feature, table.unpack(a, (a[2] == 'robust' or a[2] == 'match' or a[2] == 'img') and 3 or 2)) if not ok then out('ERR ' .. (tostring(e):gsub('^.-/modules/', '/modules/'):gsub('\n+$', ''))) end end
OUT:close()
