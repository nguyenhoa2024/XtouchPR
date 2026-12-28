-- More of require("image.cv"): what the original (1.3.8-20261225) has inside its groups only. cv.mat: zeros, ones, eye, from_table, from_bytes and the methods get, set, bytes, reshape, roi;
-- cv.imgproc: filter_2d, sep_filter_2d, hough_lines, calc_back_project, corner_sub_pix, watershed; cv.imgcodecs: imread, imwrite, imencode, imdecode; cv.img_hash: average_hash, p_hash,
-- block_mean_hash, compare. Arguments, options, results and messages as the original answered on 2026-12-25 (tests/compat/observed_cv_more.lua, docs/ORIGINAL-20261225.md); there is no public
-- documentation of these. Pixel work: image_cv_more.c (N). Called at the end of image_cv.lua with X = { P = what a script gets, M = the engine's own functions, K = kernels, ... }.
local X = ...
local P, M, K, N, methods, is_image, image, gray = X.P, X.M, X.K, X.N, X.methods, X.is_image, X.image, X.gray
local MAT, entry = K.methods, K.entry
local floor, tointeger, mtype, huge = math.floor, math.tointeger, math.type, math.huge
local type, tonumber, tostring, select, error, getmetatable, pcall = type, tonumber, tostring, select, error, getmetatable, pcall

-- ---------- arguments ----------
-- The function the script called is a C function (entry); its frame gives the name the script used ('?' through pcall) and the line of the call, as luaL_argerror words it.
local getinfo, OWN, HOST = debug.getinfo, debug.getinfo(1, 'S').source, X.source
local function outside() local l = 3 while true do local q = getinfo(l, 'S') if not q or (q.source ~= OWN and q.source ~= HOST) then return l end l = l + 1 end end
local function bad(i, what)
  local l = outside() - 1 local q = getinfo(l, 'n') or {} if q.namewhat == 'method' then i = i - 1 if i == 0 then error(("calling '%s' on bad self (%s)"):format(q.name, what), l + 1) end end
  error(("bad argument #%d to '%s' (%s)"):format(i, q.name or '?', what), l + 1)
end
local function fail(what) error(what, outside()) end
local function is_mat(v) return type(v) == 'userdata' and getmetatable(v) == MAT end
local function kind_of(v) if v == nil then return 'nil' end local m = type(v) == 'userdata' and getmetatable(v) local n = type(m) == 'table' and m.__name return type(n) == 'string' and n or type(v) end
local function got(v, i, n) return i > n and 'no value' or kind_of(v) end
local function num(v, i, n) local x = type(v) ~= 'table' and tonumber(v) if not x then bad(i, 'number expected, got ' .. got(v, i, n)) end return x end
local function int(v, i, n) local k = tointeger(num(v, i, n)) if not k then bad(i, 'number has no integer representation') end return k end
local function int32(v, i, n) local k = int(v, i, n) if k > 2147483647 or k < -2147483648 then bad(i, 'integer out of range') end return k end
local function str(v, i, n) if type(v) ~= 'string' then bad(i, 'string expected, got ' .. got(v, i, n)) end return v end       -- a number is no string here
local function tab(v, i, n) if type(v) ~= 'table' then bad(i, 'table expected, got ' .. got(v, i, n)) end return v end
local function src(v, i) if is_mat(v) then return v end if is_image(v) and image.type(v) == 'image' then return K.from_image(v) end bad(i, 'expected image_object or cv.mat') end
-- A value inside a table: the original names it argument -1.
local function inner_num(v) local x = type(v) ~= 'table' and tonumber(v) if not x then bad(-1, 'number expected, got ' .. kind_of(v)) end return x end
local function inner_int(v) local k = tointeger(inner_num(v)) if not k then bad(-1, 'number has no integer representation') end return k end
local function even(v) local r = floor(v + 0.5) if r - v == 0.5 and r % 2 == 1 then r = r - 1 end return r end
local function info(m) return K.info(m) end                                                       -- rows, columns, channels, kind of number
local function f32(x) return (string.unpack('<f', string.pack('<f', x))) end

-- "uint8", "float32C3", "CV_8UC4", "32f", "double" ... -> kind of number, channels (1 to 512)
local BASE = { uint8 = 'uint8', int8 = 'int8', uint16 = 'uint16', int16 = 'int16', int32 = 'int32', float32 = 'float32', float64 = 'float64', float = 'float32', double = 'float64',
  ['8u'] = 'uint8', ['8s'] = 'int8', ['16u'] = 'uint16', ['16s'] = 'int16', ['32s'] = 'int32', ['32f'] = 'float32', ['64f'] = 'float64' }
local function mat_type(s)
  s = tostring(s):lower():gsub('^cv_', '') local base, c = s:match('^(%w-)c(%d+)$') if not base then base, c = s:match('^(%w-)c%((%d+)%)$') end if not base then base, c = s, 1 end
  local d, n = BASE[base], tonumber(c) if not d or n < 1 or n > 512 then return nil end return d, n
end
local function kind(v, i, n)                                                                      -- the argument "type" of the constructors: missing = uint8
  if v == nil then return 'uint8', 1 end if type(v) ~= 'string' and type(v) ~= 'number' then bad(i, 'string expected, got ' .. got(v, i, n)) end
  local d, c = mat_type(v) if not d then bad(i, 'invalid matrix type or channel count') end return d, c
end
local function group(name) local t = P[name] if type(t) ~= 'table' then t = {} P[name] = t end return t end
local function pub(where, name, f) group(where)[name] = entry(f) end

-- ---------- cv.mat ----------
local function blank(n, r, c, t)
  r, c = int32(r, 1, n), int32(c, 2, n) if r < 1 then bad(1, 'rows must be positive') end if c < 1 then bad(2, 'cols must be positive') end local d, ch = kind(t, 3, n) return K.new(r, c, ch, d), r, c, ch, d
end
pub('mat', 'zeros', function(...) return (blank(select('#', ...), ...)) end)
pub('mat', 'ones', function(...) return K.fill((blank(select('#', ...), ...)), 1) end)
pub('mat', 'eye', function(...) local m, r, c = blank(select('#', ...), ...) for i = 0, math.min(r, c) - 1 do K.set(m, i, i, 0, 1) end return m end)      -- the first channel only, as in OpenCV
pub('mat', 'from_table', function(...)
  local n, r, c, t, list = select('#', ...), ... r, c = int32(r, 1, n), int32(c, 2, n) if r < 1 then bad(1, 'rows must be positive') end if c < 1 then bad(2, 'cols must be positive') end local d, ch = kind(t, 3, n) tab(list, 4, n)
  if #list ~= r * c * ch then bad(4, 'matrix element count mismatch') end local m = K.new(r, c, ch, d) local wrong = N.fill(m, list) if wrong then bad(-1, 'number expected, got ' .. wrong) end return m
end)
local WIDTH = { uint8 = 1, int8 = 1, uint16 = 2, int16 = 2, int32 = 4, float32 = 4, float64 = 8 }
pub('mat', 'from_bytes', function(...)
  local n, r, c, t, data = select('#', ...), ... r, c = int32(r, 1, n), int32(c, 2, n) if r < 1 then bad(1, 'rows must be positive') end if c < 1 then bad(2, 'cols must be positive') end local d, ch = kind(t, 3, n) str(data, 4, n)
  if #data ~= r * c * ch * WIDTH[d] then bad(4, 'matrix byte count mismatch') end local m = K.new(r, c, ch, d) N.from_bytes(m, data) return m
end)
-- Methods. get(row, column[, channel]): one value, or without a channel the list of all channels of a matrix with several; set(row, column, value[, channel]) -> the matrix.
local function self_mat(v, n) if not is_mat(v) then bad(1, 'cv.mat expected, got ' .. got(v, 1, n or 1)) end return v end
local function cell(m, n, y, x) y, x = int(y, 2, n), int(x, 3, n) local r, c, ch = info(m) if y < 0 or y >= r then bad(2, 'row out of bounds') end if x < 0 or x >= c then bad(3, 'column out of bounds') end return y, x, ch end
methods.get = entry(function(...)
  local n, m, y, x, c = select('#', ...), ... self_mat(m, n) local ch if c ~= nil then c = int(c, 4, n) end y, x, ch = cell(m, n, y, x)
  if c ~= nil then if c < 0 or c >= ch then bad(4, 'channel out of bounds') end return K.get(m, y, x, c) end if ch == 1 then return K.get(m, y, x, 0) end
  local o = {} for i = 1, ch do o[i] = K.get(m, y, x, i - 1) end return o
end)
methods.set = entry(function(...)
  local n, m, y, x, v, c = select('#', ...), ... self_mat(m, n) local ch y, x, ch = cell(m, n, y, x)
  if c ~= nil or ch == 1 then v = num(v, 4, n) c = c == nil and 0 or int(c, 5, n) if c < 0 or c >= ch then bad(5, 'channel out of bounds') end N.put(m, y, x, c, v) return m end
  tab(v, 4, n) if #v ~= ch then bad(4, 'channel count mismatch') end local o = {} for i = 1, ch do o[i] = inner_num(v[i]) end for i = 1, ch do N.put(m, y, x, i - 1, o[i]) end return m
end)
methods.bytes = entry(function(...) return N.bytes(self_mat((...), select('#', ...))) end)
-- reshape and roi show the pixels of the matrix they come from: what is written into one is there in the others, and they outlive it. A region with gaps between its rows keeps its number of rows.
local GAPS = "OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/matrix.cpp:1116: error: (-13:Image step is wrong) The matrix is not continuous, thus its number of rows can not be changed in function 'reshape'\n"
methods.reshape = entry(function(...)                                                             -- (rows, columns[, channels])
  local n, m, r, c, k = select('#', ...), ... self_mat(m, n) r, c = int32(r, 2, n), int32(c, 3, n) local rows, cols, ch, d = info(m) if k == nil then k = ch else k = int32(k, 4, n) end if r < 1 or c < 1 or k < 1 then bad(2, 'dimensions must be positive') end
  local count = rows * cols * ch
  if r * c > count or r * c * k ~= count then bad(3, 'reshape dimensions and channels must preserve the number of elements') end local step = K.step(m)
  if rows == 1 or step == cols * ch * WIDTH[d] then step = c * k * WIDTH[d] elseif r ~= rows then error(GAPS, 0) end return K.view(m, 0, step, r, c, k)
end)
methods.roi = entry(function(...)
  local n, m, x, y, w, h = select('#', ...), ... self_mat(m, n) x, y, w, h = int32(x, 2, n), int32(y, 3, n), int32(w, 4, n), int32(h, 5, n) local rows, cols, ch, d = info(m)
  if x < 0 or y < 0 or w < 1 or h < 1 or x + w > cols or y + h > rows then bad(2, 'ROI outside matrix') end local step = K.step(m) return K.view(m, y * step + x * ch * WIDTH[d], step, h, w, ch)
end)

-- ---------- cv.imgproc: linear filters ----------
local EDGES = { constant = 'constant', replicate = 'replicate', reflect = 'reflect', reflect101 = 'reflect101', reflect_101 = 'reflect101', default = 'reflect101', isolated = 'constant', wrap = false, transparent = false,
  [0] = 'constant', 'replicate', 'reflect', false, 'reflect101', [16] = 'constant' }
local function edge_of(v)
  if v == nil then return 'reflect101' end local r if mtype(v) == 'integer' then r = EDGES[v] if r == nil then r = false end
  elseif type(v) == 'string' or type(v) == 'number' then r = EDGES[tostring(v):lower()] if r == nil then fail('invalid border type: ' .. tostring(v)) end else bad(-1, 'string expected, got ' .. kind_of(v)) end
  if not r then fail('image.cv: this border type is not supported by the filter') end return r                -- wrap, transparent and unknown numbers: OpenCV refuses them too
end
local DEPTHS = { [0] = 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64' }
local RANK = { uint8 = 0, int8 = 1, uint16 = 2, int16 = 3, int32 = 4, float32 = 5, float64 = 6 }
-- options.ddepth: a name as for the constructors or OpenCV's number, -1 or missing: as the source. OpenCV has these pairs only.
local function ddepth_of(o, at, from)
  local v, d = o.ddepth, nil if v == nil or v == -1 then d = from elseif type(v) == 'number' then d = DEPTHS[tointeger(v) or -9] elseif type(v) == 'string' then d = mat_type(v) end if not d then bad(at, 'invalid ddepth') end
  local a, b = RANK[from], RANK[d] local ok = a ~= 1 and a ~= 4 and (a == b or b >= 5 and b >= a or a == 0 and (b == 2 or b == 3))
  if not ok then fail(('image.cv: unsupported combination of source format (=%d), and destination format (=%d)'):format(a, b)) end return d
end
local function anchor_of(v, size, name) if v == nil then return size // 2 end local k = inner_int(v) if k == -1 then return size // 2 end if k < 0 or k >= size then fail('image.cv: ' .. name .. ' is outside the kernel') end return k end
local function kernel_of(v, i) local k = src(v, i) local _, _, ch = info(k) if ch ~= 1 then fail('image.cv: the kernel must have one channel') end return k end
local function options(v, i, n) if v == nil then return {} end return tab(v, i, n) end
-- (source, kernel[, { ddepth =, anchor_x =, anchor_y =, delta =, border_type = }]) -> matrix. The kernel is laid on as it is (correlation), its anchor in the middle unless given.
pub('imgproc', 'filter_2d', function(...)
  local n, a, k, o = select('#', ...), ... a = src(a, 1) k = kernel_of(k, 2) o = options(o, 3, n) local kr, kc = info(k) local d = ddepth_of(o, 3, select(4, info(a)))
  local ax, ay = anchor_of(o.anchor_x, kc, 'anchor_x'), anchor_of(o.anchor_y, kr, 'anchor_y') local delta = o.delta == nil and 0 or inner_num(o.delta) return N.filter(a, k, d, edge_of(o.border_type), delta, ax, ay)
end)
-- (source, kernel along a row, kernel along a column[, options as for filter_2d]) -> matrix. Both kernels: one row or one column, and of one kind of number.
-- Bytes to bytes with two kernels that are symmetrical, not negative, of sum 1 and in steps of 1/256: OpenCV counts in whole numbers there, and the half goes another way (see n_sepfilter).
local function steps(t) local s, n = 0, #t if n % 2 == 0 then return false end for i = 1, n do local v = t[i] if v < 0 or v ~= t[n + 1 - i] or v * 256 ~= floor(v * 256) then return false end s = s + v end return s == 1 end
pub('imgproc', 'sep_filter_2d', function(...)
  local n, a, kx, ky, o = select('#', ...), ... a = src(a, 1) kx = kernel_of(kx, 2) ky = kernel_of(ky, 3) o = options(o, 4, n) local from = select(4, info(a)) local d = ddepth_of(o, 4, from)
  local xr, xc, _, xd = info(kx) local yr, yc, _, yd = info(ky) if (xr ~= 1 and xc ~= 1) or (yr ~= 1 and yc ~= 1) or xd ~= yd then fail('image.cv: sep_filter_2d takes two kernels of one row or one column and of the same kind of number') end
  local tx, ty = K.table(kx), K.table(ky) local ax, ay = anchor_of(o.anchor_x, #tx, 'anchor_x'), anchor_of(o.anchor_y, #ty, 'anchor_y') local delta = o.delta == nil and 0 or inner_num(o.delta) local b = edge_of(o.border_type)
  local whole = from == 'uint8' and d == 'uint8' and ax == #tx // 2 and ay == #ty // 2 and steps(tx) and steps(ty) return N.sepfilter(a, tx, ty, d, b, delta, ax, ay, whole and 1 or 0)
end)

-- ---------- cv.imgproc: lines, back projection, corners, watershed ----------
local function bytes_gray(a, i) local _, _, ch, d = info(a) if d ~= 'uint8' then bad(i, 'unsupported image depth for this operation') end if ch == 1 then return a end if ch ~= 3 and ch ~= 4 then fail('image.cv: 1, 3 or 4 channels expected') end return gray(a) end
-- (source, rho, theta, threshold) -> { { rho =, theta = }, ... }, the lines with the most points first. Arguments behind the threshold are not read.
pub('imgproc', 'hough_lines', function(...)
  local n, a, rho, theta, t = select('#', ...), ... rho, theta, t = num(rho, 2, n), num(theta, 3, n), int(t, 4, n)
  if not (rho > 0) then bad(2, 'rho must be positive') end if not (theta > 0) then bad(3, 'theta must be positive') end if t <= 0 then bad(4, 'threshold must be positive') end a = src(a, 1)
  return N.hough(bytes_gray(a, 1), rho, theta, math.min(t, 2147483647))
end)
-- (source, histogram, { channel[, channel] }, { low, high[, low, high] }[, scale]) -> matrix of one channel of the kind of the source: for every pixel the value of its bin, times scale.
pub('imgproc', 'calc_back_project', function(...)
  local n, a, h, chans, ranges, scale = select('#', ...), ... a = src(a, 1) h = src(h, 2)
  local hr, hc, hch, hd = info(h) if hch ~= 1 or hd ~= 'float32' then bad(2, 'expected a non-empty single-channel float32 histogram') end local dims = (hr == 1 or hc == 1) and 1 or 2 local _, _, ch, d = info(a) tab(chans, 3, n) tab(ranges, 4, n)
  local count = #chans if count < 1 or count > dims then bad(3, 'invalid channel count') end if count ~= dims then bad(3, 'channel count must match histogram dimensions') end if #ranges ~= 2 * count then bad(4, 'each channel needs a low and high range') end
  local c = {} for i = 1, count do c[i] = inner_int(chans[i]) end for i = 1, count do if c[i] < 0 or c[i] >= ch then bad(3, 'channel out of bounds') end end local r = {} for i = 1, 2 * count do r[i] = inner_num(ranges[i]) end
  for i = 1, count do local lo, hi = r[2 * i - 1], r[2 * i] if not (lo < hi) or lo == -huge or hi == huge then bad(4, 'histogram range must be finite and increasing') end end if scale == nil then scale = 1 else scale = num(scale, 5, n) end
  if d ~= 'uint8' and d ~= 'uint16' and d ~= 'float32' then fail('image.cv: calc_back_project takes uint8, uint16 or float32') end
  return N.backproject(a, h, c[1], r[1], r[2], c[2], r[3], r[4], scale)
end)
-- (source, { { x =, y = }, ... }[, { window = 5, max_iters =, epsilon = 0.01 }]) -> the points moved to the corners nearby; a point that does not settle stays. window: half the side of the square looked at.
-- max_iters: 30 when it is missing (asked with a corner that settles slowly, 28 Dec 2026).
pub('imgproc', 'corner_sub_pix', function(...)
  local n, a, pts, o = select('#', ...), ... a = src(a, 1) tab(pts, 2, n) o = options(o, 3, n) local _, _, ch, d = info(a) if d ~= 'uint8' and d ~= 'float32' then bad(1, 'unsupported image depth for this operation') end
  local flat = {} for i = 1, #pts do local p = pts[i] local x, y if type(p) == 'table' then x, y = tonumber(p.x or p[1]), tonumber(p.y or p[2]) end if not x or not y then bad(-1, 'expected point {x,y}') end flat[2 * i - 1], flat[2 * i] = x, y end
  local win = o.window == nil and 5 or inner_int(o.window) local iters = o.max_iters == nil and 30 or inner_int(o.max_iters) local eps = o.epsilon == nil and 0.01 or inner_num(o.epsilon)
  if #flat == 0 then return {} end if ch ~= 1 then if ch ~= 3 and ch ~= 4 then fail('image.cv: 1, 3 or 4 channels expected') end a = gray(a) end local r, c = info(a)
  if win < 1 or c < win * 2 + 5 or r < win * 2 + 5 then fail('image.cv: corner_sub_pix needs a window of at least 1 and a picture of at least 2 * window + 5 pixels each way') end
  local out, res = N.subpix(a, flat, win, math.max(-1, math.min(iters, 1000)), eps), {} for i = 1, #out // 2 do res[i] = { x = out[2 * i - 1], y = out[2 * i] } end return res
end)
-- (source, int32 markers) -> new markers: every pixel gets the number of the marker whose basin reaches it, -1 between two basins and on the border of the picture. The markers given stay as they are.
pub('imgproc', 'watershed', function(...)
  local _, a, k = select('#', ...), ... k = src(k, 2) a = src(a, 1) local r, c, ch, d = info(a) local kr, kc, kch, kd = info(k)
  if d == 'uint8' and ch == 1 then a = K.pick(a, { 0, 0, 0 }) elseif d == 'uint8' and ch == 4 then a = K.pick(a, { 0, 1, 2 }) elseif d ~= 'uint8' or ch ~= 3 then fail('image.cv: watershed takes a picture of bytes') end
  if kd ~= 'int32' or kch ~= 1 or kr ~= r or kc ~= c then fail('image.cv: watershed takes int32 markers of one channel and of the size of the picture') end return N.watershed(a, k)
end)

-- ---------- cv.img_hash ----------
local function hash_src(v, i) local a = src(v, i) local _, _, ch, d = info(a) if d ~= 'uint8' or (ch ~= 1 and ch ~= 3 and ch ~= 4) then fail('image.cv: img_hash takes bytes with 1, 3 or 4 channels') end return a, ch end
local function small_gray(a, ch, w, h) local s = N.resize_exact(a, w, h) return ch == 1 and s or K.gray(s, true) end
-- (source) -> 1 x 8 bytes: the picture as 8 x 8 gray values, a bit for each one above their mean.
pub('img_hash', 'average_hash', function(a) local ch a, ch = hash_src(a, 1) local g = small_gray(a, ch, 8, 8) local mean = math.max(0, math.min(255, even(K.stats(g).sum[1] / 64))) return N.pack(g, mean) end)
-- (source) -> 1 x 8 bytes: 32 x 32 gray values, the 8 x 8 lowest frequencies of their cosine transform without the first, a bit for each one above their mean.
local COS
pub('img_hash', 'p_hash', function(a)
  local ch a, ch = hash_src(a, 1) local g = K.table(small_gray(a, ch, 32, 32))
  if not COS then COS = {} for k = 0, 7 do local f = (k == 0 and math.sqrt(1 / 32) or math.sqrt(2 / 32)) for i = 0, 31 do COS[k * 32 + i] = f * math.cos(math.pi * (2 * i + 1) * k / 64) end end end
  local rows = {} for y = 0, 31 do for k = 0, 7 do local s = 0 for x = 0, 31 do s = s + g[y * 32 + x + 1] * COS[k * 32 + x] end rows[y * 8 + k] = s end end
  local m, sum = K.new(8, 8, 1, 'float32'), 0 for v = 0, 7 do for u = 0, 7 do local s = 0 for y = 0, 31 do s = s + rows[y * 8 + u] * COS[v * 32 + y] end if u == 0 and v == 0 then s = 0 end s = f32(s) sum = sum + s K.set(m, v, u, 0, s) end end
  return N.pack(m, f32(sum / 64))
end)
-- (source[, mode 0 | 1]) -> 1 x 32 bytes (mode 0: 256 blocks of 16 x 16 side by side) or 1 x 121 bytes (mode 1: 961 blocks, each half over the next): a bit for each block not darker than the whole.
pub('img_hash', 'block_mean_hash', function(...)
  local n, a, mode = select('#', ...), ... local ch a, ch = hash_src(a, 1) if mode == nil then mode = 0 else mode = int(mode, 2, n) if mode ~= 0 and mode ~= 1 then bad(2, 'expected block mean mode 0 or 1') end end
  return N.block_hash(small_gray(a, ch, 256, 256), mode)
end)
-- (hash, hash) -> the number of bits that differ
pub('img_hash', 'compare', function(a, b)
  a = src(a, 1) b = src(b, 2) local r, c, ch, d = info(a) local r2, c2, ch2, d2 = info(b) if d ~= 'uint8' or d2 ~= 'uint8' or r ~= r2 or c ~= c2 or ch ~= ch2 then fail('image.cv: img_hash.compare takes two hashes of one kind') end
  return N.hamming(a, b) + 0.0
end)

-- ---------- cv.imgcodecs ----------
-- PNG, BMP and the PNM family are written and read here, every pixel as it is. JPEG goes through the system (image:jpeg_data, image.load_data), so the bytes and the last digit of a pixel can differ from
-- the original's libjpeg. WebP goes through the library the original has, a newer edition of it; HDR and Sun raster are done here, byte for byte as OpenCV. Flags of reading: -1 or "unchanged" as stored, 0 or "gray", 1 or "color" (the default: blue green red, bytes), OpenCV's numbers (2 any depth,
-- 4 any colour, 16/17, 32/33, 64/65 half, quarter, eighth size).
local function zlib() local ok, z = pcall(require, 'zlib') if ok and type(z) == 'table' then return z end return nil end
local pack, unpack = string.pack, string.unpack
local function to_bytes(m) local _, _, _, d = info(m) if d == 'uint8' then return m end return K.convert(m, 'uint8') end
local function quiet(f, ...) local r = table.pack(pcall(f, ...)) if r[1] then return table.unpack(r, 2, r.n) end return nil, tostring(r[2]) end
local ENC, DEC = {}, {}
function ENC.png(m, o)
  local z = zlib() if not z then return nil, 'image.cv: zlib is not available' end local r, c, ch, d = info(m) if d ~= 'uint8' and d ~= 'uint16' then m, d = to_bytes(m), 'uint8' end
  if ch == 3 then m = K.pick(m, { 2, 1, 0 }) elseif ch == 4 then m = K.pick(m, { 2, 1, 0, 3 }) end local level = o[16] if level and (level < 0 or level > 9) then level = nil end
  local data = z.deflate(level or 6)(N.png_lines(m), 'finish') local function chunk(name, body) return pack('>I4', #body) .. name .. body .. pack('>I4', z.crc32()(name .. body)) end
  return '\137PNG\r\n\26\n' .. chunk('IHDR', pack('>I4I4BBBBB', c, r, d == 'uint16' and 16 or 8, ch == 1 and 0 or ch == 3 and 2 or 6, 0, 0, 0)) .. chunk('IDAT', data) .. chunk('IEND', '')
end
local function rows_up(m, pad) local r, c, ch = info(m) local all, line, o = N.bytes(m), c * ch, {} for y = r - 1, 0, -1 do o[#o + 1] = all:sub(y * line + 1, (y + 1) * line) .. pad end return table.concat(o) end
function ENC.bmp(m)
  m = to_bytes(m) local r, c, ch = info(m) local line = c * ch local pad = ('\0'):rep((4 - line % 4) % 4) local palette = '' if ch == 1 then local t = {} for i = 0, 255 do t[i + 1] = pack('BBBB', i, i, i, 0) end palette = table.concat(t) end
  local body = rows_up(m, pad) local head = 54 + #palette return 'BM' .. pack('<I4I4I4', head + #body, 0, head) .. pack('<I4i4i4I2I2I4I4i4i4I4I4', 40, c, r, 1, ch * 8, 0, 0, 0, 0, 0, 0) .. palette .. body
end
ENC.dib = ENC.bmp
local function pnm(m, want, name)
  local r, c, ch, d = info(m) if want and ch ~= want then return nil, ('image.cv: Portable bitmap(.%s) expects %s image'):format(name, want == 1 and 'gray' or 'BGR') end if ch ~= 1 and ch ~= 3 then return nil, 'image.cv: 1 or 3 channels expected' end
  if d ~= 'uint8' and d ~= 'uint16' then m, d = to_bytes(m), 'uint8' end if ch == 3 then m = K.pick(m, { 2, 1, 0 }) end local body = N.bytes(m) if d == 'uint16' then body = N.swap16(body) end
  return ('P%d\n%d %d\n%d\n'):format(ch == 1 and 5 or 6, c, r, d == 'uint16' and 65535 or 255) .. body
end
function ENC.ppm(m) return pnm(m, 3, 'ppm') end function ENC.pgm(m) return pnm(m, 1, 'pgm') end function ENC.pnm(m) return pnm(m) end
function ENC.pbm(m)
  m = to_bytes(m) local r, c, ch = info(m) if ch ~= 1 then return nil, 'image.cv: Portable bitmap(.pbm) expects gray image' end local all, o = N.bytes(m), { ('P4\n%d %d\n'):format(c, r) }
  for y = 0, r - 1 do local line = {} for x = 0, c - 1, 8 do local v = 0 for k = 0, 7 do if x + k < c and all:byte(y * c + x + k + 1) == 0 then v = v | (128 >> k) end end line[#line + 1] = string.char(v) end o[#o + 1] = table.concat(line) end
  return table.concat(o)
end
function ENC.pam(m)
  local r, c, ch, d = info(m) if ch ~= 1 and ch ~= 3 and ch ~= 4 then return nil, 'image.cv: 1, 3 or 4 channels expected' end if d ~= 'uint8' and d ~= 'uint16' then m, d = to_bytes(m), 'uint8' end
  local body = N.bytes(m) if d == 'uint16' then body = N.swap16(body) end return ('P7\nWIDTH %d\nHEIGHT %d\nDEPTH %d\nMAXVAL %d\nENDHDR\n'):format(c, r, ch, d == 'uint16' and 65535 or 255) .. body
end
function ENC.jpg(m, o)
  m = to_bytes(m) local q = o[1] or 95 local pic = K.to_image(m) local data, why = pic:jpeg_data(math.max(0, math.min(100, q)) / 100) pic:destroy() if type(data) ~= 'string' then return nil, tostring(why or 'image.cv: no JPEG encoder') end return data
end
ENC.jpeg, ENC.jpe = ENC.jpg, ENC.jpg
-- Option 64 is the quality, 1 to 100; without it, or with more, nothing is lost. Only the first pair of options counts.
function ENC.webp(m, o, first)
  m = to_bytes(m) if select(3, info(m)) == 1 then m = K.pick(m, { 0, 0, 0 }) end local q = first == 64 and o[64] or 101 local data = N.webp(m, q <= 100 and math.max(q, 1) or nil) if not data then return nil, 'image.cv: the picture cannot be written as WebP' end return data
end
-- Option 80: 0 plain, 1 with run lengths (the default). Bytes count from 0 to 1.
function ENC.hdr(m, o)
  local _, _, ch, d = info(m) local at = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/imgcodecs/src/grfmt_hdr.cpp:%s\n'
  if ch ~= 1 and ch ~= 3 then return nil, at:format "134: error: (-215:Assertion failed) input_img.channels() == 3 || input_img.channels() == 1 in function 'write'" end local rle = o[80] or 1
  if rle ~= 0 and rle ~= 1 then return nil, at:format(("157: error: (-2:Unspecified error) in function 'virtual bool cv::HdrEncoder::write(const cv::Mat &, const std::vector<int> &)'\n> :\n>     'compression == IMWRITE_HDR_COMPRESSION_NONE || compression == IMWRITE_HDR_COMPRESSION_RLE'\n> where\n>     'compression' is %d"):format(rle)) end
  if d == 'float64' then m, d = to_bytes(m), 'uint8' end if ch == 1 then m = K.pick(m, { 0, 0, 0 }) end if d ~= 'float32' then m = K.convert(m, 'float32', f32(1 / f32(255))) end return N.hdr_write(m, rle == 1)
end
ENC.pic = ENC.hdr
-- Lines of an even number of bytes; the odd byte is the first one of the next line, as the library writes it (after the last line: 0).
function ENC.ras(m)
  m = to_bytes(m) local r, c, ch = info(m) local all, line = N.bytes(m), c * ch local body = all if line % 2 == 1 then local o = {} for y = 0, r - 1 do local s = all:sub(y * line + 1, (y + 1) * line + 1) o[y + 1] = #s > line and s or s .. '\0' end body = table.concat(o) end
  return '\x59\xa6\x6a\x95' .. pack('>I4I4I4I4I4I4I4', c, r, ch * 8, #body, 1, 0, 0) .. body
end
ENC.sr = ENC.ras
local function codec_options(v, i, n)
  if v == nil then return {} end tab(v, i, n) if #v % 2 == 1 then bad(i, 'expected codec option/value pairs') end local o, first = {}, nil for k = 1, #v, 2 do local id, value = inner_int(v[k]), inner_int(v[k + 1]) o[id] = value first = first or id end return o, first
end
local function encode(ext, m, o, first)
  local _, _, ch = info(m) if ch ~= 1 and ch ~= 3 and ch ~= 4 then return nil, 'image.cv: imencode takes 1, 3 or 4 channels' end
  local f = ENC[(ext:match('%.([^.]*)$') or ''):lower()] if not f then return nil, "OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/imgcodecs/src/loadsave.cpp:971: error: (-2:Unspecified error) could not find encoder for the specified extension in function 'imencode'\n" end return quiet(f, m, o, first)
end
-- (".png", source[, { option, value, ... }]) -> the file as a string, or nil and why. Options are OpenCV's numbers: 1 JPEG quality (95), 16 PNG compression (0 to 9).
pub('imgcodecs', 'imencode', function(...) local n, ext, a, o = select('#', ...), ... if type(ext) == 'number' then ext = tostring(ext) end str(ext, 1, n) a = src(a, 2) local first o, first = codec_options(o, 3, n) return encode(ext, a, o, first) end)
-- (path, source[, options]) -> true, or false and why
pub('imgcodecs', 'imwrite', function(...)
  local n, path, a, o = select('#', ...), ... str(path, 1, n) a = src(a, 2) local first o, first = codec_options(o, 3, n) if not path:match('%.[^./]*$') then return false, 'could not write image' end
  local data, why = encode(path, a, o, first) if not data then return false, why end local f, e = io.open(path, 'wb') if not f then return false, tostring(e) end local ok, e2 = f:write(data) f:close() if not ok then return false, tostring(e2) end return true
end)

-- Reading. Each decoder gives the matrix as stored and what it is: 'gray', 'gray_alpha', 'rgb', 'rgba' (PNG's order) or 'bgr'.
function DEC.png(s)
  local z = zlib() if not z or #s < 33 then return nil end local at, w, h, depth, ct, lace, plte, trns, parts = 9, nil, nil, nil, nil, nil, '', '', {}
  while at + 8 <= #s + 1 do local len, name = unpack('>I4c4', s, at) local from = at + 8 if from + len - 1 > #s then break end
    if name == 'IHDR' and len >= 13 then local cm, fm w, h, depth, ct, cm, fm, lace = unpack('>I4I4BBBBB', s, from) if cm ~= 0 or fm ~= 0 or lace > 1 then return nil end
    elseif name == 'PLTE' then plte = s:sub(from, from + len - 1) elseif name == 'tRNS' then trns = s:sub(from, from + len - 1) elseif name == 'IDAT' then parts[#parts + 1] = s:sub(from, from + len - 1) elseif name == 'IEND' then break end
    at = from + len + 4 end
  if not w or #parts == 0 then return nil end local ok, raw = pcall(function() return (z.inflate()(table.concat(parts))) end) if not ok or type(raw) ~= 'string' then return nil end
  local m = N.png_pixels(raw, w, h, ct, depth, lace == 1, plte, ct == 3 and trns or '') if not m then return nil end local _, _, ch = info(m) return m, ch == 1 and 'gray' or ch == 2 and 'gray_alpha' or ch == 3 and 'rgb' or 'rgba'
end
local function from_rows(s, at, r, c, ch, stride, up)                                             -- lines of bytes with padding, the lowest first when up
  if at + stride * (r - 1) + c * ch - 1 > #s then return nil end local o = {} for y = 0, r - 1 do local from = at + (up and r - 1 - y or y) * stride o[y + 1] = s:sub(from, from + c * ch - 1) end
  local m = K.new(r, c, ch, 'uint8') N.from_bytes(m, table.concat(o)) return m
end
function DEC.bmp(s)
  if #s < 54 then return nil end local off, hs, w, h, planes, bpp, comp = unpack('<I4I4i4i4I2I2I4', s, 11) if hs < 40 or w < 1 or h == 0 or w > 65535 or math.abs(h) > 65535 or (comp ~= 0 and not (comp == 3 and bpp == 32)) then return nil end
  local up = h > 0 h = math.abs(h) if bpp == 24 or bpp == 32 then local m = from_rows(s, off + 1, h, w, bpp // 8, (w * bpp // 8 + 3) // 4 * 4, up) if m and bpp == 32 then m = K.pick(m, { 0, 1, 2 }) end return m, 'bgr' end
  if bpp ~= 8 then return nil end local used = unpack('<I4', s, 47) if used == 0 or used > 256 then used = 256 end local pal = 14 + hs if pal + used * 4 > #s then return nil end
  local b, g, r, plain, same = {}, {}, {}, true, true for i = 0, 255 do local x, y, z2 = 0, 0, 0 if i < used then x, y, z2 = s:byte(pal + i * 4 + 1, pal + i * 4 + 3) end b[i + 1], g[i + 1], r[i + 1] = x, y, z2 if x ~= y or y ~= z2 then plain = false end if x ~= i then same = false end end
  local m = from_rows(s, off + 1, h, w, 1, (w + 3) // 4 * 4, up) if not m then return nil end if plain then return same and m or K.lut(m, b), 'gray' end return K.merge { K.lut(m, b), K.lut(m, g), K.lut(m, r) }, 'bgr'
end
function DEC.pnm(s)
  local kind = tonumber(s:sub(2, 2)) local at = 3 local function word() while true do local a, b = s:find('^%s+', at) if a then at = b + 1 end if s:sub(at, at) == '#' then at = (s:find('\n', at, true) or #s) + 1 elseif not a then break end end
    local a, b = s:find('^%S+', at) if not a then return nil end at = b + 1 return s:sub(a, b) end
  if kind == 7 then local w, h, ch, top, tuple while true do local k = word() if not k or k == 'ENDHDR' then break end local v = word() if k == 'WIDTH' then w = tonumber(v) elseif k == 'HEIGHT' then h = tonumber(v) elseif k == 'DEPTH' then ch = tonumber(v) elseif k == 'MAXVAL' then top = tonumber(v) elseif k == 'TUPLTYPE' then tuple = v end end
    at = at + 1 if not (w and h and ch and top) or (ch ~= 1 and ch ~= 3 and not (ch == 4 and tuple)) or w < 1 or h < 1 or w > 65535 or h > 65535 or (top ~= 255 and top ~= 65535) then return nil end local size = top == 65535 and 2 or 1 local body = s:sub(at, at + w * h * ch * size - 1) if #body < w * h * ch * size then return nil end
    local m = K.new(h, w, ch, size == 2 and 'uint16' or 'uint8') N.from_bytes(m, size == 2 and N.swap16(body) or body) if tuple and tuple:find('^RGB') and ch >= 3 then return m, ch == 3 and 'rgb' or 'rgba' end return m, ch == 1 and 'gray' or ch == 3 and 'bgr' or 'bgra' end
  if not kind or kind < 1 or kind > 6 then return nil end local w, h = tonumber(word()), tonumber(word()) local top = (kind == 1 or kind == 4) and 1 or tonumber(word()) if not (w and h and top) or w < 1 or h < 1 or w > 65535 or h > 65535 or top < 1 or top > 65535 then return nil end
  local ch, wide = (kind == 3 or kind == 6) and 3 or 1, top > 255 local m = K.new(h, w, ch, wide and 'uint16' or 'uint8') local count = w * h * ch
  if kind == 5 or kind == 6 then at = at + 1 local size = wide and 2 or 1 local body = s:sub(at, at + count * size - 1) if #body < count * size then return nil end N.from_bytes(m, wide and N.swap16(body) or body)
  elseif kind == 4 then at = at + 1 local line, t = (w + 7) // 8, {} if at + line * h - 1 > #s then return nil end for y = 0, h - 1 do for x = 0, w - 1 do t[#t + 1] = (s:byte(at + y * line + x // 8) >> (7 - x % 8)) & 1 == 1 and 0 or 255 end end N.fill(m, t)
  else local t = {} for i = 1, count do local v = tonumber(word()) if not v then return nil end if kind == 1 then v = v ~= 0 and 0 or 255 elseif not wide then v = math.min(v, top) * 255 // top end t[i] = v end N.fill(m, t) end
  return m, ch == 1 and 'gray' or 'rgb'
end
-- Sun raster: 1, 8, 24 or 32 bits a pixel, no run lengths (OpenCV 3.4 reads no others), with or without a table of colours. Of 32 bits the last three bytes are blue, green, red.
function DEC.ras(s)
  if #s < 32 then return nil end local w, h, bits, _, enc, kind, len = unpack('>I4I4I4I4I4I4I4', s, 5) local deep = bits > 8 if w < 1 or h < 1 or w > 65535 or h > 65535 or enc > 1 or (bits ~= 1 and bits ~= 8 and bits ~= 24 and bits ~= 32) then return nil end
  if not (kind == 0 and len == 0 or kind == 1 and not deep and len > 0 and len <= 3 << bits) or #s < 32 + len then return nil end local line = (w * bits + 7) // 8 local stride = ((w * bits + 7) // 8 + 1) & ~1 local need = 32 + len + stride * (h - 1) + line if #s < need then return nil end
  if deep then local m = from_rows(s, 33 + len, h, w, bits // 8, stride) if m and bits == 32 then m = K.pick(m, { 1, 2, 3 }) end return m, 'bgr' end
  local m if bits == 8 then m = from_rows(s, 33 + len, h, w, 1, stride) else local t = {} for y = 0, h - 1 do for x = 0, w - 1 do t[#t + 1] = (s:byte(33 + len + y * stride + x // 8) >> (7 - x % 8)) & 1 end end m = K.new(h, w, 1, 'uint8') N.fill(m, t) end if not m then return nil end
  local b, g, r, plain = {}, {}, {}, true local n = len // 3 for i = 0, 255 do local v = bits == 1 and i * 255 or i if len > 0 then v = 0 end b[i + 1], g[i + 1], r[i + 1] = math.min(v, 255), math.min(v, 255), math.min(v, 255) if i < n then r[i + 1], g[i + 1], b[i + 1] = s:byte(33 + i), s:byte(33 + n + i), s:byte(33 + 2 * n + i) if b[i + 1] ~= g[i + 1] or g[i + 1] ~= r[i + 1] then plain = false end end end
  if plain then return K.lut(m, b), 'gray' end return K.merge { K.lut(m, b), K.lut(m, g), K.lut(m, r) }, 'bgr'
end
function DEC.hdr(s)
  local at, shape = 1, nil while true do local e = s:find('\n', at, true) if not e then return nil end local l = s:sub(at, e - 1) at = e + 1 if l == '' then break elseif l == 'FORMAT=32-bit_rle_rgbe' then shape = true end end if not shape then return nil end
  local e = s:find('\n', at, true) if not e then return nil end local h, w = s:sub(at, e - 1):match '^%-Y%s*(%d+)%s*%+X%s*(%d+)' h, w = tointeger(h), tointeger(w) if not h or h < 1 or w < 1 or h > 65535 or w > 65535 then return nil end
  local m = K.new(h, w, 3, 'float32') if not N.hdr_read(s, e, m) then return nil end return m, 'hdr'
end
local function jpeg_gray(s) local at = 3 while at + 3 <= #s do if s:byte(at) ~= 255 then return false end local k, len = s:byte(at + 1), unpack('>I2', s, at + 2) if k >= 0xC0 and k <= 0xCF and k ~= 0xC4 and k ~= 0xC8 and k ~= 0xCC then return s:byte(at + 9) == 1 end at = at + 2 + len end return false end
function DEC.webp(s) local w, h, ch = N.webp_read(s) if not w then return nil end local m = K.new(h, w, ch, 'uint8') if not N.webp_read(s, m) then return nil end return m, ch == 4 and 'bgra' or 'bgr' end
function DEC.host(s) local pic = image.load_data(s) if not pic then return nil end local m = K.from_image(pic) pic:destroy() if s:sub(1, 2) == '\255\216' and jpeg_gray(s) then return K.pick(m, { 0 }), 'gray' end return K.pick(m, { 0, 1, 2 }), 'bgr' end
local MODES = { unchanged = -1, gray = 0, color = 1 }
local function mode_of(v, i, n)
  if v == nil then return 1 end if mtype(v) == 'integer' then return v end if type(v) ~= 'string' and type(v) ~= 'number' then bad(i, 'string expected, got ' .. got(v, i, n)) end
  local m = MODES[tostring(v)] if not m then bad(i, ("invalid option '%s'"):format(tostring(v))) end return m
end
local function decode(s, flags)
  local f = s:sub(1, 8) == '\137PNG\r\n\26\n' and DEC.png or s:sub(1, 2) == 'BM' and DEC.bmp or s:find('^P[1-7]%s') and DEC.pnm or s:sub(1, 4) == '\x59\xa6\x6a\x95' and DEC.ras or (s:sub(1, 6) == '#?RGBE' or s:sub(1, 10) == '#?RADIANCE') and DEC.hdr or s:sub(1, 4) == 'RIFF' and s:sub(9, 12) == 'WEBP' and DEC.webp or s:sub(1, 2) == '\255\216' and DEC.host
  if not f then return nil end local ok, m, what = pcall(f, s) if not ok or not m then return nil end
  if what == 'hdr' then if flags < 0 or flags & 2 == 2 then return m end return K.convert(m, 'uint8', 255) end                    -- three channels, whatever is asked for
  local _, _, _, d = info(m) local alpha = what == 'gray_alpha' or what == 'rgba' or what == 'bgra' local colour = what ~= 'gray' and what ~= 'gray_alpha'
  if flags < 0 then if what == 'gray_alpha' then return K.pick(m, { 0, 0, 0, 1 }) elseif what == 'rgb' then return K.pick(m, { 2, 1, 0 }) elseif what == 'rgba' then return K.pick(m, { 2, 1, 0, 3 }) end return m end
  if alpha then m = K.pick(m, colour and { 0, 1, 2 } or { 0 }) end local want = flags & 1 == 1 or (flags & 4 == 4 and colour)
  if colour and not want then if what == 'rgb' or what == 'rgba' then m = N.png_gray(m) elseif d == 'uint8' then m = K.gray(m, true) else m = K.color(K.pick(m, { 2, 1, 0 }), 'gray') end colour = false end
  if d == 'uint16' and flags & 2 == 0 then m = K.convert(m, 'uint8', 1 / 256, -127.5 / 256) d = 'uint8' end
  if want then if not colour then m = K.pick(m, { 0, 0, 0 }) elseif what == 'rgb' or what == 'rgba' then m = K.pick(m, { 2, 1, 0 }) end end
  local part = flags & 64 == 64 and 8 or flags & 32 == 32 and 4 or flags & 16 == 16 and 2 or 1 if part > 1 and d == 'uint8' then local r, c = info(m) if c // part < 1 or r // part < 1 then return nil end m = N.resize_exact(m, c // part, r // part) end
  return m
end
-- (the bytes of a file[, flags]) -> matrix, or nil and "could not decode image"
pub('imgcodecs', 'imdecode', function(...) local n, s, flags = select('#', ...), ... str(s, 1, n) flags = mode_of(flags, 2, n) local m = decode(s, flags) if not m then return nil, 'could not decode image' end return m end)
-- (path[, flags]) -> matrix, or nil and "could not read image"
pub('imgcodecs', 'imread', function(...)
  local n, path, flags = select('#', ...), ... str(path, 1, n) flags = mode_of(flags, 2, n) local f = io.open(path, 'rb') local s = f and f:read('a') if f then f:close() end
  local m = type(s) == 'string' and decode(s, flags) if not m then return nil, 'could not read image' end return m
end)
