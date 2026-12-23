-- require("image.cv"): matrices and image processing with the names of the original's module, after OpenCV's documentation (same order of arguments as its Python functions, positions from 0,
-- points as { x =, y = }). The original is a binding of OpenCV 3.4.20; which arguments beyond the first it takes was not observed. Pixel work: image_cv.c.
-- E = { K = kernels, cv = the engine's own cv functions, take = img_take, is = image.is, image = image }
local E = ...
local K, is_image, take, old, image = E.K, E.is, E.take, E.cv, E.image
local M = { _AUTHOR = 'XXTouch', _VERSION = '1.4.3', _CV_VERSION = '3.4.20' }                  -- the interface this module follows
local floor, sqrt, abs, max, min, pi, atan, huge = math.floor, math.sqrt, math.abs, math.max, math.min, math.pi, math.atan, math.huge
local type, ipairs, error, tonumber, select, setmetatable, getmetatable = type, ipairs, error, tonumber, select, setmetatable, getmetatable

-- ---------- arguments ----------
local function is_mat(v) return type(v) == 'userdata' and getmetatable(v) == 'cv.mat' end
local function bad(i, fn, what) error(("bad argument #%d to 'image.cv.%s' (%s)"):format(i, fn, what), 4) end
local function M_(v, i, fn) if is_mat(v) then return v end if is_image(v) then return K.from_image(v) end bad(i, fn, 'expected image_object or cv.mat') end
local function N_(v, i, fn, default) if v == nil and default ~= nil then return default end local n = tonumber(v) if not n then bad(i, fn, 'number expected, got ' .. (v == nil and 'no value' or type(v))) end return n end
local function I_(v, i, fn, default) local n = N_(v, i, fn, default) return n == n and n > -2147483648 and n < 2147483648 and math.tointeger(floor(n + 0.5)) or bad(i, fn, 'number out of range') end
local function img(v, i, fn) if not is_image(v) then bad(i, fn, 'image_object expected, got ' .. (v == nil and 'no value' or type(v))) end return v end
-- "BORDER_REFLECT_101", "cv.border_reflect_101", 4 -> one of the kernel's words
local function word(v, i, fn, map, default)
  if v == nil then return default end
  local k = v if type(v) == 'string' then k = v:lower():gsub('^cv[._]', '') end local r = map[k] if r == nil and type(k) == 'string' then for p, x in pairs(map) do if type(p) == 'string' and k:gsub('^%a+_', '') == p then r = x end end end
  if r == nil then bad(i, fn, 'unknown value ' .. tostring(v)) end return r
end
local BORDER = { constant = 'constant', replicate = 'replicate', reflect = 'reflect', reflect101 = 'reflect101', reflect_101 = 'reflect101', wrap = 'wrap', default = 'reflect101', [0] = 'constant', [1] = 'replicate', [2] = 'reflect', [3] = 'wrap', [4] = 'reflect101' }
local INTER = { nearest = 'nearest', linear = 'linear', bilinear = 'linear', cubic = 'cubic', area = 'area', lanczos4 = 'lanczos4', lanczos = 'lanczos4', [0] = 'nearest', [1] = 'linear', [2] = 'cubic', [3] = 'area', [4] = 'lanczos4' }
local DEPTH = { uint8 = 'uint8', int8 = 'int8', uint16 = 'uint16', int16 = 'int16', int32 = 'int32', float32 = 'float32', float64 = 'float64', u8 = 'uint8', s8 = 'int8', u16 = 'uint16', s16 = 'int16', s32 = 'int32', f32 = 'float32', f64 = 'float64', float = 'float32', double = 'float64',
  cv_8u = 'uint8', cv_16s = 'int16', cv_32f = 'float32', cv_64f = 'float64', ['8u'] = 'uint8', ['8s'] = 'int8', ['16u'] = 'uint16', ['16s'] = 'int16', ['32s'] = 'int32', ['32f'] = 'float32', ['64f'] = 'float64', [0] = 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64', [-1] = false }
local function depth(v, i, fn) local d = word(v, i, fn, DEPTH, false) return d or nil end
-- { x =, y = } or { x, y } -> x, y
local function XY(p, i, fn, what) local x, y if type(p) == 'table' then x, y = tonumber(p.x or p[1]), tonumber(p.y or p[2]) end if not x or not y then bad(i, fn, what or 'point') end return x, y end
-- (width, height) or { width =, height = } at argument i -> width, height, the arguments behind it
local function size_args(i, fn, a, b, ...) if type(a) == 'table' then return N_(a.width or a.w or a[1], i, fn), N_(a.height or a.h or a[2], i, fn), b, ... end return N_(a, i, fn), N_(b, i + 1, fn), ... end
local function color(v, i, fn)                                                                  -- list of channel values, a number, or for pictures 0xRRGGBB
  if v == nil then return { 0, 0, 0, 255 } end if type(v) == 'table' then return v end v = I_(v, i, fn) return { v >> 16 & 255, v >> 8 & 255, v & 255, 255 }
end
local function shade(m, v, i, fn) if type(v) == 'number' then local _, _, c = K.info(m) if c < 3 then return { v } end local r = color(v, i, fn) return { r[3], r[2], r[1], r[4] } end return color(v, i, fn) end      -- 0xRRGGBB, or one value per channel: blue, green, red, alpha
local function pts(list) local o = {} for i = 1, #list // 2 do o[i] = { x = list[2 * i - 1], y = list[2 * i] } end return o end
-- contour: { {x=, y=}, ... }, { {x, y}, ... } or { x1, y1, x2, y2, ... } -> flat list
local function C_(c, i, fn, what, least)
  local o, ok = {}, type(c) == 'table'
  if ok then if type(c[1]) == 'number' then ok = #c % 2 == 0 for k = 1, #c do o[k] = tonumber(c[k]) end else for k, p in ipairs(c) do local x, y if type(p) == 'table' then x, y = tonumber(p.x or p[1]), tonumber(p.y or p[2]) end if not x or not y then ok = false break end o[2 * k - 1], o[2 * k] = x, y end end end
  if not ok or #o < 2 * (least or 1) then bad(i, fn, what or 'contour') end return o
end
-- matrix of numbers: cv.mat, { {a, b, c}, ... } or a flat list -> n numbers
local function numbers(v, n, i, fn) local t if is_mat(v) then t = K.table(v) elseif type(v) == 'table' then t = {} for _, r in ipairs(v) do if type(r) == 'table' then for _, x in ipairs(r) do t[#t + 1] = tonumber(x) end else t[#t + 1] = tonumber(r) end end end if not t or #t ~= n then bad(i, fn, ('matrix of %d numbers'):format(n)) end return t end
local function mat_of(rows, cols, list) local m = K.new(rows, cols, 1, 'float64') for y = 0, rows - 1 do for x = 0, cols - 1 do K.set(m, y, x, 0, list[y * cols + x + 1]) end end return m end
local function RR(r, i, fn)                                                                     -- rotated rectangle -> cx, cy, w, h, angle in degrees
  if type(r) ~= 'table' then bad(i, fn, i == 1 and fn == 'box_points' and 'rotated_rect' or 'rect' .. i) end local c, s = r.center or r[1] or r, r.size or r[2] or r local v = { tonumber(c.x or c.cx or c[1]), tonumber(c.y or c.cy or c[2]), tonumber(s.width or s.w or s[1]), tonumber(s.height or s.h or s[2]), tonumber(r.angle or r[3] or 0) }
  if #v < 5 then bad(i, fn, fn == 'box_points' and 'rotated_rect' or 'rect' .. i) end return v[1], v[2], v[3], v[4], v[5]
end
local function rotated(cx, cy, w, h, a) return { center = { x = cx, y = cy }, size = { width = w, height = h }, angle = a } end
local function gray(m) local _, _, c = K.info(m) if c == 1 then return m end return K.color(K.pick(m, { 2, 1, 0 }), 'gray') end      -- matrices of pictures: blue, green, red, alpha
-- A function that changes its first argument: a picture gets the pixels back. Returns the object it was given.
local function edit(v, i, fn, f, ...) local m = M_(v, i, fn) if is_mat(v) then m = K.convert(v) v = m end local r = table.pack(f(m, ...)) if is_image(v) then take(v, K.to_image(m)) end return v, table.unpack(r, 1, r.n) end

-- ---------- the matrix object ----------
M.mat = { is = is_mat } M.is = is_mat
function M.type(v) if is_mat(v) then return 'cv.mat' end return nil end
function M.version() return M._CV_VERSION end
function M.from_image(v) return M_(v, 1, 'from_image') end
function M.to_image(v) if is_image(v) then return (v:copy()) end return K.to_image(M_(v, 1, 'to_image')) end
local methods
do
  local T = K.methods K.methods = nil methods = T
  function T:rows() return (K.info(self)) end function T:cols() return (select(2, K.info(self))) end T.height, T.width = T.rows, T.cols
  function T:channels() return (select(3, K.info(self))) end function T:depth() return (select(4, K.info(self))) end function T:type() local _, _, n, d = K.info(self) return d .. 'C' .. n end
  function T:size() local r, c = K.info(self) return c, r end function T:shape() local r, c, n = K.info(self) return { r, c, n, rows = r, cols = c, channels = n } end
  T.clone = function(self) return K.convert(self) end T.copy = T.clone
  function T:get(y, x, c) return K.get(self, y, x, c) end T.at = T.get function T:set(y, x, v, c) if type(v) == 'table' then for i, a in ipairs(v) do K.set(self, y, x, i - 1, a) end else K.set(self, y, x, c or 0, v) end return self end
  function T:convert_to(d, a, b) return K.convert(self, depth(d, 1, 'convert_to'), a, b) end function T:crop(l, t, r, b) return K.crop(self, l, t, r - l + 1, b - t + 1) end
  function T:to_table() return K.table(self) end function T:to_image() return K.to_image(self) end function T:destroy() K.destroy(self) end
end

-- ---------- element by element ----------
local function other(v, a, i, fn) if type(v) == 'number' or type(v) == 'table' then return v end return M_(v, i, fn) end
for name, op in pairs { absdiff = 'absdiff', add = 'add', subtract = 'sub', bitwise_and = 'and', bitwise_or = 'or', bitwise_xor = 'xor' } do
  M[name] = function(a, b, mask, d) a = M_(a, 1, name) return K.arith(op, a, other(b, a, 2, name), nil, nil, nil, mask and M_(mask, 3, name), depth(d, 4, name)) end
end
function M.bitwise_not(a, mask) return K.arith('not', M_(a, 1, 'bitwise_not'), 0, nil, nil, nil, mask and M_(mask, 2, 'bitwise_not')) end
for name, op in pairs { multiply = 'mul', divide = 'div' } do M[name] = function(a, b, scale, d) a = M_(a, 1, name) return K.arith(op, a, other(b, a, 2, name), N_(scale, 3, name, 1), nil, nil, nil, depth(d, 4, name)) end end
function M.add_weighted(a, alpha, b, beta, gamma, d) return K.arith('weighted', M_(a, 1, 'add_weighted'), M_(b, 3, 'add_weighted'), N_(alpha, 2, 'add_weighted'), N_(beta, 4, 'add_weighted'), N_(gamma, 5, 'add_weighted', 0), nil, depth(d, 6, 'add_weighted')) end
local CMP = { eq = 'eq', gt = 'gt', ge = 'ge', lt = 'lt', le = 'le', ne = 'ne', ['=='] = 'eq', ['>'] = 'gt', ['>='] = 'ge', ['<'] = 'lt', ['<='] = 'le', ['~='] = 'ne', ['!='] = 'ne', [0] = 'eq', 'gt', 'ge', 'lt', 'le', 'ne' }
function M.compare(a, b, op) a = M_(a, 1, 'compare') return K.arith(word(op, 3, 'compare', CMP, 'eq'), a, other(b, a, 2, 'compare')) end
function M.convert_scale_abs(a, alpha, beta) return K.convert(M_(a, 1, 'convert_scale_abs'), 'uint8', N_(alpha, 2, 'convert_scale_abs', 1), N_(beta, 3, 'convert_scale_abs', 0), true) end
function M.in_range(a, lo, hi) a = M_(a, 1, 'in_range') if lo == nil then bad(2, 'in_range', 'table expected, got no value') end return K.range(a, lo, hi) end
function M.magnitude(x, y) return K.arith('magnitude', M_(x, 1, 'magnitude'), M_(y, 2, 'magnitude')) end
function M.phase(x, y, degrees) return K.arith('phase', M_(x, 1, 'phase'), M_(y, 2, 'phase'), degrees and 180 / pi or 1) end
function M.cart_to_polar(x, y, degrees) x, y = M_(x, 1, 'cart_to_polar'), M_(y, 2, 'cart_to_polar') return K.arith('magnitude', x, y), K.arith('phase', x, y, degrees and 180 / pi or 1) end
function M.polar_to_cart(m, a, degrees) m, a = M_(m, 1, 'polar_to_cart'), M_(a, 2, 'polar_to_cart') local k = degrees and pi / 180 or 1 return K.arith('cos', m, a, k), K.arith('sin', m, a, k) end
function M.set_to(v, value, mask) return (edit(v, 1, 'set_to', function(m) K.fill(m, shade(m, value, 2, 'set_to'), mask and M_(mask, 3, 'set_to')) end)) end
function M.copy_to(src, a, b)                                                                   -- (src, mask[, dst]) or (src, dst[, mask])
  src = M_(src, 1, 'copy_to') local dst, mask = b, a local _, _, n = K.info(src) if a ~= nil and (b == nil or (select(3, K.info(M_(b, 3, 'copy_to')))) == 1) and select(3, K.info(M_(a, 2, 'copy_to'))) == n and n > 1 then dst, mask = a, b end
  if mask == nil then return K.convert(src) end mask = M_(mask, 2, 'copy_to') local on = K.arith('ne', gray(mask), 0) local kept = K.arith('add', src, 0, nil, nil, nil, on) if dst == nil then return kept end
  return K.arith('add', K.arith('add', M_(dst, 3, 'copy_to'), 0, nil, nil, nil, K.arith('eq', on, 0)), kept)
end
local NORM = { l2 = 'l2', l1 = 'l1', inf = 'inf', minmax = 'minmax', [2] = 'inf', [1] = 'inf', [4] = 'l2', [32] = 'minmax' }
local function norm_of(m, kind, mask) local s = K.stats(m, mask) local a, q = 0, 0 for i = 1, #s.sum do a, q = a + s.abs[i], q + s.squares[i] end return kind == 'l1' and a or kind == 'inf' and max(abs(s.min), abs(s.max)) or sqrt(q) end
local NT = { l2 = 'l2', l1 = 'l1', inf = 'inf', [1] = 'inf', [2] = 'l1', [4] = 'l2' }
function M.norm(a, b, kind, mask) a = M_(a, 1, 'norm') if b ~= nil and not is_mat(b) and not is_image(b) then b, kind, mask = nil, b, kind end if b then a = K.arith('absdiff', K.convert(a, 'float64'), K.convert(M_(b, 2, 'norm'), 'float64')) end return norm_of(a, word(kind, 3, 'norm', NT, 'l2'), mask and M_(mask, 4, 'norm')) end
function M.normalize(a, alpha, beta, kind, d, mask)
  if type(alpha) == 'table' then local o = alpha alpha, beta, kind, d, mask = o.alpha, o.beta, o.norm_type or o.type, o.dtype or o.depth, o.mask end      -- the original takes a table of options
  a, alpha, beta = M_(a, 1, 'normalize'), N_(alpha, 2, 'normalize', 1), N_(beta, 3, 'normalize', 0) kind = word(kind, 4, 'normalize', { l2 = 'l2', l1 = 'l1', inf = 'inf', minmax = 'minmax', [1] = 'inf', [2] = 'l1', [4] = 'l2', [32] = 'minmax' }, 'l2') mask = mask and M_(mask, 6, 'normalize') local k, s = 0, 0
  if kind == 'minmax' then local t = K.stats(a, mask) local lo, hi = min(alpha, beta), max(alpha, beta) k = t.max - t.min > 2.2e-16 and (hi - lo) / (t.max - t.min) or 0 s = lo - t.min * k else local n = norm_of(a, kind, mask) k = n > 2.2e-16 and alpha / n or 0 end
  return K.convert(a, depth(d, 5, 'normalize'), k, s)
end

-- ---------- thresholds, filters ----------
local TYPES = { [0] = 'binary', 'binary_inv', 'trunc', 'tozero', 'tozero_inv' }
function M.threshold(a, thresh, top, kind)
  a = M_(a, 1, 'threshold') local auto if type(kind) == 'number' then kind = floor(kind) auto, kind = kind & 8 ~= 0 and 'otsu' or kind & 16 ~= 0 and 'triangle' or nil, TYPES[kind & 7] elseif type(kind) == 'string' then local k = kind:lower():gsub('thresh_', ''):gsub('cv[._]', '') if k:find 'otsu' then auto = 'otsu' elseif k:find 'triangle' then auto = 'triangle' end kind = k:match 'binary_inv' or k:match 'tozero_inv' or k:match 'binary' or k:match 'trunc' or k:match 'tozero' or auto and 'binary' end
  if kind == nil and auto == nil then kind = 'binary' end if auto then a = gray(a) end return (K.threshold(a, N_(thresh, 2, 'threshold', auto and 0 or nil), N_(top, 3, 'threshold', 255), kind, auto))
end
local function gauss(n, sigma) if sigma <= 0 then sigma = 0.3 * ((n - 1) * 0.5 - 1) + 0.8 local small = ({ [1] = { 1 }, [3] = { .25, .5, .25 }, [5] = { .0625, .25, .375, .25, .0625 }, [7] = { .03125, .109375, .21875, .28125, .21875, .109375, .03125 } })[n] if small then return small end end local k, s = {}, 0 for i = 1, n do local x = i - (n + 1) / 2 k[i] = math.exp(-x * x / (2 * sigma * sigma)) s = s + k[i] end for i = 1, n do k[i] = k[i] / s end return k end
-- For bytes OpenCV uses weights of 1/256 whose rounding errors are handed on; the middle one makes the sum 1.
local function coarse(k) local n, o, err, sum = #k, {}, 0, 0 for i = 1, n // 2 do local v = k[i] * 256 + err local r = floor(v + 0.5) if v + 0.5 == r and r % 2 == 1 then r = r - 1 end err = v - r o[i], o[n + 1 - i] = r / 256, r / 256 sum = sum + r end o[n // 2 + 1] = (256 - 2 * sum) / 256 return o end
local function odd(v, i, fn) local n = I_(v, i, fn) if n < 1 or n % 2 == 0 or n > 4095 then bad(i, fn, 'odd kernel size expected') end return n end
local function box(n) local k = {} for i = 1, n do k[i] = 1 end return k end
function M.blur(a, ...) a = M_(a, 1, 'blur') local first, second = ... if type(first) == 'number' and type(second) ~= 'number' then return M.blur(a, first, first, select(2, ...)) end local w, h, b = size_args(2, 'blur', ...) w, h = I_(w, 2, 'blur'), I_(h, 3, 'blur') if w < 1 or h < 1 or w > 4095 or h > 4095 then bad(2, 'blur', 'kernel size') end return K.filter(a, box(w), box(h), nil, word(b, 4, 'blur', BORDER, 'reflect101'), 1 / (w * h)) end
function M.gaussian_blur(a, ...)
  a = M_(a, 1, 'gaussian_blur') local w, h, sx, sy, b local p, q = ...
  if type(p) == 'table' then w, h, sx, sy, b = size_args(2, 'gaussian_blur', ...) elseif select('#', ...) <= 2 and not (q and q % 2 == 1 and q > 1) then w, h, sx = p, p, q else w, h, sx, sy, b = ... end
  sx = N_(sx, 4, 'gaussian_blur', 0) sy = N_(sy, 5, 'gaussian_blur', 0) if sy <= 0 then sy = sx end w, h = N_(w, 2, 'gaussian_blur', 0), N_(h, 3, 'gaussian_blur', 0) if w <= 0 and sx > 0 then w = floor(sx * 6 + 1.5) | 1 end if h <= 0 and sy > 0 then h = floor(sy * 6 + 1.5) | 1 end
  w, h = odd(w, 2, 'gaussian_blur'), odd(h, 3, 'gaussian_blur') local bytes = select(4, K.info(a)) == 'uint8' local kx, ky = gauss(w, sx), gauss(h, sy) if bytes then kx, ky = coarse(kx), coarse(ky) end return K.filter(a, kx, ky, nil, word(b, 6, 'gaussian_blur', BORDER, 'reflect101'), 1, bytes and 1e-6 or 0)
end
function M.median_blur(a, k) return K.median(M_(a, 1, 'median_blur'), odd(k, 2, 'median_blur')) end
function M.bilateral_filter(a, d, sc, ss, b) a = M_(a, 1, 'bilateral_filter') return K.bilateral(a, I_(d, 2, 'bilateral_filter'), N_(sc, 3, 'bilateral_filter'), N_(ss, 4, 'bilateral_filter'), word(b, 5, 'bilateral_filter', BORDER, 'reflect101')) end
function M.adaptive_threshold(a, top, method, kind, block, c)
  a = gray(M_(a, 1, 'adaptive_threshold')) method = word(method, 3, 'adaptive_threshold', { mean = 'mean', gaussian = 'gaussian', mean_c = 'mean', gaussian_c = 'gaussian', adaptive_thresh_mean_c = 'mean', adaptive_thresh_gaussian_c = 'gaussian', [0] = 'mean', 'gaussian' }, 'mean') kind = word(kind, 4, 'adaptive_threshold', { binary = 'b', binary_inv = 'i', thresh_binary_inv = 'i', thresh_binary = 'b', [0] = 'b', 'i' }, 'b') block = odd(block or 11, 5, 'adaptive_threshold')
  local g = method == 'mean' and K.filter(a, box(block), box(block), nil, 'replicate', 1 / (block * block)) or K.filter(a, gauss(block, 0), gauss(block, 0), nil, 'replicate') return K.adaptive(a, g, N_(top, 2, 'adaptive_threshold', 255), kind == 'i', N_(c, 6, 'adaptive_threshold', 2))
end
local function deriv(order, n) local k = { 1 } for _ = 1, n - order - 1 do local r = {} for i = 1, #k + 1 do r[i] = (k[i] or 0) + (k[i - 1] or 0) end k = r end for _ = 1, order do local r = {} for i = 1, #k + 1 do r[i] = (k[i - 1] or 0) - (k[i] or 0) end k = r end return k end
function M.sobel(a, d, dx, dy, n, scale, delta, b)
  if type(dy) ~= 'number' then local o = type(dy) == 'table' and dy or {} d, dx, dy, n, scale, delta, b = o.ddepth or o.depth or 'int16', d, dx, o.ksize, o.scale, o.delta, o.border or o.border_type end      -- the original's form: (source, dx, dy[, options]), 16 bit results; four numbers: as in OpenCV
  a, d, dx, dy, n = M_(a, 1, 'sobel'), depth(d, 2, 'sobel'), I_(dx, 3, 'sobel'), I_(dy, 4, 'sobel'), I_(n, 5, 'sobel', 3) if n == -1 then return M.scharr(a, d, dx, dy, scale, delta, b) end if dx < 0 or dy < 0 or dx + dy < 1 or n % 2 == 0 or n < 1 or n > 31 or (n > 1 and (dx >= n or dy >= n)) then bad(3, 'sobel', 'invalid order or kernel size') end
  local function k(o, across) if n == 1 then return o == 0 and { 1 } or o == 1 and { -1, 0, 1 } or { 1, -2, 1 } end return deriv(o, n) end return K.filter(a, k(dx), k(dy), d, word(b, 8, 'sobel', BORDER, 'reflect101'), N_(scale, 6, 'sobel', 1), N_(delta, 7, 'sobel', 0))
end
function M.scharr(a, d, dx, dy, scale, delta, b)
  if type(dy) ~= 'number' then local o = type(dy) == 'table' and dy or {} d, dx, dy, scale, delta, b = o.ddepth or o.depth or 'int16', d, dx, o.scale, o.delta, o.border or o.border_type end
  a, d, dx, dy = M_(a, 1, 'scharr'), depth(d, 2, 'scharr'), I_(dx, 3, 'scharr'), I_(dy, 4, 'scharr') if dx + dy ~= 1 or dx * dy ~= 0 then bad(3, 'scharr', 'dx + dy must be 1') end local s, e = { 3, 10, 3 }, { -1, 0, 1 } return K.filter(a, dx == 1 and e or s, dy == 1 and e or s, d, word(b, 7, 'scharr', BORDER, 'reflect101'), N_(scale, 5, 'scharr', 1), N_(delta, 6, 'scharr', 0)) end
function M.laplacian(a, d, n, scale, delta, b)
  if d == nil or type(d) == 'table' then local o = d or {} d, n, scale, delta, b = o.ddepth or o.depth or 'int16', o.ksize or 3, o.scale, o.delta, o.border or o.border_type end
  a, d, n, scale, delta, b = M_(a, 1, 'laplacian'), depth(d, 2, 'laplacian'), min(odd(n or 1, 3, 'laplacian'), 31), N_(scale, 4, 'laplacian', 1), N_(delta, 5, 'laplacian', 0), word(b, 6, 'laplacian', BORDER, 'reflect101') local _, _, _, own = K.info(a)
  local dd, s if n == 1 then dd, s = { 1, -2, 1 }, { 0, 1, 0 } else dd, s = deriv(2, n), deriv(0, n) end return K.convert(K.arith('add', K.filter(a, dd, s, 'float64', b), K.filter(a, s, dd, 'float64', b)), d or own, scale, delta)
end
local SHAPE = { rect = 'rect', cross = 'cross', ellipse = 'ellipse', morph_rect = 'rect', morph_cross = 'cross', morph_ellipse = 'ellipse', [0] = 'rect', 'cross', 'ellipse' }
local function element(shape, w, h) local m = K.new(h, w, 1, 'uint8') for y = 0, h - 1 do local l, r = 0, w - 1 if shape == 'cross' and y ~= h // 2 then l, r = w // 2, w // 2 elseif shape == 'ellipse' then local c, dy = w // 2, y - h // 2 if abs(dy) <= h // 2 then local q = h // 2 local dx = q > 0 and floor(c * sqrt((q * q - dy * dy) / (q * q)) + 0.5) or c l, r = max(c - dx, 0), min(c + dx, w - 1) else l, r = 1, 0 end end for x = l, r do K.set(m, y, x, 0, 1) end end return m end
function M.get_structuring_element(shape, ...) if type(shape) ~= 'string' then bad(1, 'get_structuring_element', 'string expected, got ' .. (shape == nil and 'no value' or type(shape))) end local w, h if type((...)) == 'number' and select('#', ...) == 1 then w, h = ..., ... else w, h = size_args(2, 'get_structuring_element', ...) end w, h = I_(w, 2, 'get_structuring_element'), I_(h, 3, 'get_structuring_element') if w < 1 or h < 1 or w > 1023 or h > 1023 then bad(2, 'get_structuring_element', 'size') end return element(word(shape, 1, 'get_structuring_element', SHAPE), w, h) end
local function kernel(v, i, fn) if v == nil then return element('rect', 3, 3) elseif is_mat(v) then return v elseif type(v) == 'number' then return element('rect', I_(v, i, fn), I_(v, i, fn)) elseif type(v) == 'table' then local w, h = I_(v.width or v.w or v.ksize or v[1], i, fn), I_(v.height or v.h or v.ksize or v[2] or v[1], i, fn) return element(word(v.shape, i, fn, SHAPE, 'rect'), w, h) end bad(i, fn, 'kernel') end
function M.erode(a, k, times) return K.morph(M_(a, 1, 'erode'), kernel(k, 2, 'erode'), false, I_(times, 3, 'erode', 1)) end
function M.dilate(a, k, times) return K.morph(M_(a, 1, 'dilate'), kernel(k, 2, 'dilate'), true, I_(times, 3, 'dilate', 1)) end
local MORPH = { erode = 'erode', dilate = 'dilate', open = 'open', close = 'close', gradient = 'gradient', tophat = 'tophat', blackhat = 'blackhat', [0] = 'erode', 'dilate', 'open', 'close', 'gradient', 'tophat', 'blackhat' }
function M.morphology_ex(a, op, k, times)
  a, op, k, times = M_(a, 1, 'morphology_ex'), word(op, 2, 'morphology_ex', MORPH), kernel(k, 3, 'morphology_ex'), I_(times, 4, 'morphology_ex', 1) if op == nil then bad(2, 'morphology_ex', 'string expected, got no value') end
  local function er(m) return K.morph(m, k, false, times) end local function di(m) return K.morph(m, k, true, times) end
  if op == 'erode' then return er(a) elseif op == 'dilate' then return di(a) elseif op == 'open' then return di(er(a)) elseif op == 'close' then return er(di(a)) elseif op == 'gradient' then return K.arith('sub', di(a), er(a)) elseif op == 'tophat' then return K.arith('sub', a, di(er(a))) end return K.arith('sub', er(di(a)), a)
end
function M.canny(a, lo, hi, n) return K.canny(gray(M_(a, 1, 'canny')), N_(lo, 2, 'canny'), N_(hi, 3, 'canny'), I_(n, 4, 'canny', 3)) end
function M.equalize_hist(a) a = gray(M_(a, 1, 'equalize_hist')) local r, c = K.info(a) local h = K.table(K.hist(a, 0, 256, 0, 256)) local i = 1 while h[i] == 0 do i = i + 1 end if h[i] == r * c then return K.convert(a) end local function f32(x) return (string.unpack('<f', string.pack('<f', x))) end local t, sum, scale = {}, 0, f32(255 / (r * c - h[i])) for k = 1, i do t[k] = 0 end for k = i + 1, 256 do sum = sum + h[k] t[k] = f32(sum * scale) end return K.lut(a, t) end
function M.clahe(a, clip, ...) a = gray(M_(a, 1, 'clahe')) local w, h = 8, 8 if ... then w, h = size_args(3, 'clahe', ...) end return K.clahe(a, N_(clip, 2, 'clahe', 40), I_(w, 3, 'clahe'), I_(h, 4, 'clahe')) end
function M.distance_transform(a, kind, mask) kind = word(kind, 2, 'distance_transform', { l2 = 'l2', l1 = 'l1', c = 'c', dist_c = 'c', [1] = 'l1', [2] = 'l2', [3] = 'c' }, 'l2') return K.distance(gray(M_(a, 1, 'distance_transform')), kind == 'l2' and N_(mask, 3, 'distance_transform', 3) == 3 and 'l2_3' or kind) end      -- mask 0 or 5: exact

-- ---------- size, place, channels ----------
function M.resize(a, ...) if is_image(a) and type((...)) == 'number' then return a:cv_resize(...) end a = M_(a, 1, 'resize')      -- a picture is changed itself
  local w, h, how = size_args(2, 'resize', ...) return K.resize(a, I_(w, 2, 'resize'), I_(h, 3, 'resize'), word(how, 4, 'resize', INTER, 'linear')) end
local function inverse3(m, i, fn) local a, b, c, d, e, f, g, h, k = table.unpack(m) local A, B, C = e * k - f * h, f * g - d * k, d * h - e * g local D = a * A + b * B + c * C if D == 0 then bad(i, fn, 'the matrix has no inverse') end return { A / D, (c * h - b * k) / D, (b * f - c * e) / D, B / D, (a * k - c * g) / D, (c * d - a * f) / D, C / D, (b * g - a * h) / D, (a * e - b * d) / D } end
local function warp(fn, n) return function(a, m, ...) a = M_(a, 1, fn) m = numbers(m, n, 2, fn) if n == 6 then m[7], m[8], m[9] = 0, 0, 1 end local r, c = K.info(a) local w, h, how, b, v if ... == nil then w, h = c, r else w, h, how, b, v = size_args(3, fn, ...) end return K.warp(a, inverse3(m, 2, fn), I_(w, 3, fn), I_(h, 4, fn), word(how, 5, fn, INTER, 'linear'), word(b, 6, fn, BORDER, 'constant'), v or 0) end end
M.warp_affine, M.warp_perspective = warp('warp_affine', 6), warp('warp_perspective', 9)
function M.remap(a, x, y, how, b, v) return K.remap(M_(a, 1, 'remap'), M_(x, 2, 'remap'), y and M_(y, 3, 'remap'), word(how, 4, 'remap', INTER, 'linear'), word(b, 5, 'remap', BORDER, 'constant'), v or 0) end
function M.transpose(a) return K.turn(M_(a, 1, 'transpose'), 'transpose') end
function M.flip(a, code) a, code = M_(a, 1, 'flip'), code == nil and 1 or ({ x = 0, y = 1, vertical = 0, horizontal = 1, both = -1, v = 0, h = 1 })[code] or N_(code, 2, 'flip') return K.turn(a, code == 0 and 'x' or code > 0 and 'y' or 'half') end
function M.rotate(a, code) return K.turn(M_(a, 1, 'rotate'), word(code, 2, 'rotate', { [0] = 'right', 'half', 'left', [90] = 'right', [180] = 'half', [270] = 'left', [-90] = 'left', ['90_clockwise'] = 'right', rotate_90_clockwise = 'right', rotate_180 = 'half', ['180'] = 'half', rotate_90_counterclockwise = 'left', ['90_counterclockwise'] = 'left', left = 'left', right = 'right' }, 'right')) end
local function join(fn, down) return function(first, ...) local list = first if is_mat(first) or is_image(first) then list = { first, ... } end if type(list) ~= 'table' or #list == 0 then bad(1, fn, 'sources') end local o = {} for i, v in ipairs(list) do o[i] = M_(v, i, fn) end return K.concat(o, down) end end
M.hconcat, M.vconcat = join('hconcat', false), join('vconcat', true)
M['repeat'] = function(a, ny, nx) a, ny, nx = M_(a, 1, 'repeat'), I_(ny, 2, 'repeat'), I_(nx, 3, 'repeat') if ny < 1 or nx < 1 or ny > 65535 or nx > 65535 then bad(2, 'repeat', 'positive numbers expected') end local row, all = {}, {} for i = 1, nx do row[i] = a end local r = K.concat(row, false) for i = 1, ny do all[i] = r end return K.concat(all, true) end
function M.copy_make_border(a, t, b, l, r, kind, v) local fn = 'copy_make_border' return K.border(M_(a, 1, fn), I_(t, 2, fn), I_(b, 3, fn), I_(l, 4, fn), I_(r, 5, fn), word(kind, 6, fn, BORDER, 'constant'), v or 0) end
function M.get_rect_sub_pix(a, ...) a = M_(a, 1, 'get_rect_sub_pix') local w, h, c = size_args(2, 'get_rect_sub_pix', ...) local x, y = XY(c, 4, 'get_rect_sub_pix', 'center') return K.sub_pix(a, I_(w, 2, 'get_rect_sub_pix'), I_(h, 3, 'get_rect_sub_pix'), x, y) end
local G5 = { .0625, .25, .375, .25, .0625 }
local function up(d) return d == 'uint8' and 1e-6 or 0 end                                                    -- exactly half a level goes up
function M.pyr_down(a) a = M_(a, 1, 'pyr_down') local r, c, _, d = K.info(a) return K.resize(K.filter(a, G5, G5, nil, 'reflect101', 1, up(d)), (c + 1) // 2, (r + 1) // 2, 'nearest') end
function M.pyr_up(a) a = M_(a, 1, 'pyr_up') local r, c, n, d = K.info(a) local X, Y = K.new(2 * r, 2 * c, 1, 'float32'), K.new(2 * r, 2 * c, 1, 'float32')
  local big = K.resize(a, 2 * c, 2 * r, 'nearest') local on = K.new(2 * r, 2 * c, 1, 'uint8') local cell = K.new(2, 2, 1, 'uint8') K.set(cell, 0, 0, 0, 255) on = M['repeat'](cell, r, c)
  return K.filter(K.arith('add', K.convert(big, 'float32'), 0, nil, nil, nil, on), G5, G5, d, 'reflect101', 4, up(d))
end
function M.split(a) a = M_(a, 1, 'split') local _, _, n = K.info(a) local o = {} for i = 1, n do o[i] = K.pick(a, { i - 1 }) end return o end
function M.merge(list) if type(list) ~= 'table' then bad(1, 'merge', 'table expected, got ' .. (list == nil and 'no value' or type(list))) end local o = {} for i, v in ipairs(list) do o[i] = M_(v, i, 'merge') end return K.merge(o) end
function M.extract_channel(a, k) return K.pick(M_(a, 1, 'extract_channel'), { I_(k, 2, 'extract_channel') }) end
function M.insert_channel(a, dst, k) a = M_(a, 1, 'insert_channel') return (edit(dst, 2, 'insert_channel', function(m) K.insert(a, m, I_(k, 3, 'insert_channel')) end)) end
local ORDER = { rgb = { 0, 1, 2 }, bgr = { 2, 1, 0 }, rgba = { 0, 1, 2, 3 }, bgra = { 2, 1, 0, 3 } }
function M.cvt_color(a, code)
  a = M_(a, 1, 'cvt_color') if type(code) ~= 'string' then bad(2, 'cvt_color', 'string expected, got ' .. (code == nil and 'no value' or type(code))) end local full local from, to = code:lower():gsub('^cv[._]', ''):gsub('^color_', ''):gsub('_full$', function() full = true return '' end):match '^(%a+)2(%a+)$' if not from then bad(2, 'cvt_color', 'unknown conversion ' .. code) end
  local _, _, n, d = K.info(a) local top = d == 'uint8' and 255 or d == 'uint16' and 65535 or 1 local alpha, rgb local f, t = ORDER[from], ORDER[to]
  if from == 'gray' then if n ~= 1 then bad(2, 'cvt_color', 'one channel expected') end rgb = K.pick(a, { 0, 0, 0 }) elseif f then if n < 3 then bad(2, 'cvt_color', '3 or 4 channels expected') end rgb = K.pick(a, { f[1], f[2], f[3] }) if n == 4 and #f == 4 then alpha = K.pick(a, { 3 }) end else if n < 3 then bad(2, 'cvt_color', '3 channels expected') end rgb = K.color(n == 3 and a or K.pick(a, { 0, 1, 2 }), ({ hsv = 'hsv_back', hls = 'hls_back', ycrcb = 'ycrcb_back', yuv = 'yuv_back', lab = 'lab_back', xyz = 'xyz_back' })[from] or bad(2, 'cvt_color', 'unknown conversion ' .. code)) end
  if to == 'gray' then return K.color(rgb, 'gray') elseif t then local o = K.pick(rgb, { t[1], t[2], t[3] }) if #t == 3 then return o end if not alpha then local r, c = K.info(a) alpha = K.fill(K.new(r, c, 1, d), top) end return K.merge { o, alpha } end
  return K.color(rgb, ({ hsv = full and 'hsv_full' or 'hsv', hls = 'hls', ycrcb = 'ycrcb', yuv = 'yuv', lab = 'lab', xyz = 'xyz' })[to] or bad(2, 'cvt_color', 'unknown conversion ' .. code))
end
function M.create_hanning_window(...) local w, h, d = size_args(1, 'create_hanning_window', ...) w, h = I_(w, 1, 'create_hanning_window'), I_(h, 2, 'create_hanning_window') if w < 2 or h < 2 or w > 65535 or h > 65535 then bad(1, 'create_hanning_window', 'size') end local function line(n, tall) local t = {} for i = 0, n - 1 do t[i + 1] = sqrt(0.5 * (1 - math.cos(2 * pi * i / (n - 1)))) end return mat_of(tall and n or 1, tall and 1 or n, t) end
  return K.convert(K.arith('mul', M['repeat'](line(w, false), h, 1), M['repeat'](line(h, true), 1, w)), depth(d, 3, 'create_hanning_window') or 'float32', 1, 0) end

-- ---------- numbers ----------
local function per(s, f) local o = {} for i = 1, #s.sum do o[i] = f(i) if i < 5 then o[('bgra'):sub(i, i)] = o[i] end end return o end
function M.mean(a, mask) local s = K.stats(M_(a, 1, 'mean'), mask and gray(M_(mask, 2, 'mean'))) return per(s, function(i) return s.n > 0 and s.sum[i] / s.n or 0.0 end) end
function M.mean_std_dev(a, mask) local s = K.stats(M_(a, 1, 'mean_std_dev'), mask and gray(M_(mask, 2, 'mean_std_dev'))) local m = per(s, function(i) return s.n > 0 and s.sum[i] / s.n or 0.0 end) return m, per(s, function(i) return s.n > 0 and sqrt(max(s.squares[i] / s.n - m[i] * m[i], 0)) or 0.0 end) end
function M.sum(a) local s = K.stats(M_(a, 1, 'sum')) return per(s, function(i) return s.sum[i] end) end
function M.count_non_zero(a) return K.nonzero(gray(M_(a, 1, 'count_non_zero'))) end
function M.find_non_zero(a) return K.nonzero(gray(M_(a, 1, 'find_non_zero')), true) end
function M.min_max_loc(a, mask) a = M_(a, 1, 'min_max_loc') if is_mat(a) and (select(3, K.info(a))) > 1 then a = gray(a) end local s = K.stats(a, mask and gray(M_(mask, 2, 'min_max_loc'))) return { min_val = s.min, max_val = s.max, min_loc = { x = s.min_x, y = s.min_y }, max_loc = { x = s.max_x, y = s.max_y } } end
function M.reduce(a, dim, op, d) return K.reduce(M_(a, 1, 'reduce'), I_(dim, 2, 'reduce', 0) == 0, word(op, 3, 'reduce', { sum = 'sum', avg = 'avg', max = 'max', min = 'min', [0] = 'sum', 'avg', 'max', 'min' }, 'sum'), depth(d, 4, 'reduce')) end
function M.calc_hist(a, channel, mask, bins, range) a = M_(a, 1, 'calc_hist') if type(mask) == 'number' then mask, bins, range = nil, mask, bins end range = range or { 0, 256 } return K.hist(a, I_(channel, 2, 'calc_hist', 0), I_(bins, 4, 'calc_hist', 256), N_(range[1], 5, 'calc_hist'), N_(range[2], 5, 'calc_hist'), mask and gray(M_(mask, 3, 'calc_hist'))) end
function M.compare_hist(a, b, how)
  local x, y = K.table(M_(a, 1, 'compare_hist')), K.table(M_(b, 2, 'compare_hist')) if #x ~= #y then bad(2, 'compare_hist', 'histograms of the same size expected') end how = word(how, 3, 'compare_hist', { correl = 0, chisqr = 1, intersect = 2, bhattacharyya = 3, hellinger = 3, chisqr_alt = 4, kl_div = 5, histcmp_correl = 0, histcmp_chisqr = 1, histcmp_intersect = 2, histcmp_bhattacharyya = 3, histcmp_chisqr_alt = 4, histcmp_kl_div = 5, [0] = 0, 1, 2, 3, 4, 5 }, 0) local n, r = #x, 0.0
  local sx, sy, sxx, syy, sxy, rt = 0, 0, 0, 0, 0, 0 for i = 1, n do local p, q = x[i], y[i] sx, sy, sxx, syy, sxy, rt = sx + p, sy + q, sxx + p * p, syy + q * q, sxy + p * q, rt + sqrt(max(p * q, 0)) if how == 1 and abs(p) > 2.2e-16 then r = r + (p - q) ^ 2 / p elseif how == 2 then r = r + min(p, q) elseif how == 4 and abs(p + q) > 2.2e-16 then r = r + 2 * (p - q) ^ 2 / (p + q) elseif how == 5 and abs(p) > 2.2e-16 then r = r + p * math.log(p / (abs(q) > 2.2e-16 and q or 1e-10)) end end
  if how == 0 then local num, den = n * sxy - sx * sy, (n * sxx - sx * sx) * (n * syy - sy * sy) return abs(den) > 2.2e-16 and num / sqrt(den) or 1.0 elseif how == 3 then local s = sx * sy return sqrt(max(1 - (abs(s) > 1.2e-7 and 1 / sqrt(s) or 1) * rt, 0)) end return r
end
function M.connected_components_with_stats(a, near) local labels, list = K.components(gray(M_(a, 1, 'connected_components_with_stats')), I_(near, 2, 'connected_components_with_stats', 8)) 
  local n, parts = #list, {} local stats, centers = K.new(n, 5, 1, 'int32'), K.new(n, 2, 1, 'float64')
  for i, s in ipairs(list) do parts[i] = { label = i - 1, left = s[1], top = s[2], width = s[3], height = s[4], area = s[5], centroid = { x = s[6], y = s[7] } } for k = 1, 5 do K.set(stats, i - 1, k - 1, 0, s[k]) end K.set(centers, i - 1, 0, 0, s[6]) K.set(centers, i - 1, 1, 0, s[7]) end
  return { count = n, labels = labels, stats = stats, centroids = centers, components = parts }
end

-- ---------- points and matrices of transformations ----------
local function solve(a, n)                                                                      -- Gauss with pivoting; rows of n + 1 numbers
  for c = 1, n do local p = c for r = c + 1, n do if abs(a[r][c]) > abs(a[p][c]) then p = r end end if abs(a[p][c]) < 1e-12 then return nil end a[c], a[p] = a[p], a[c] for r = 1, n do if r ~= c then local f = a[r][c] / a[c][c] if f ~= 0 then for k = c, n + 1 do a[r][k] = a[r][k] - f * a[c][k] end end end end end
  local x = {} for i = 1, n do x[i] = a[i][n + 1] / a[i][i] end return x
end
local function fitted(fn, count) return function(src, dst)
  local s = C_(src, 1, fn, 'src points', count) local d = C_(dst, 2, fn, 'dst points', count) local a, n = {}, count * 2
  for i = 0, count - 1 do local x, y, u, v = s[2 * i + 1], s[2 * i + 2], d[2 * i + 1], d[2 * i + 2] if count == 3 then a[2 * i + 1], a[2 * i + 2] = { x, y, 1, 0, 0, 0, u }, { 0, 0, 0, x, y, 1, v } else a[2 * i + 1], a[2 * i + 2] = { x, y, 1, 0, 0, 0, -x * u, -y * u, u }, { 0, 0, 0, x, y, 1, -x * v, -y * v, v } end end
  local r = solve(a, n) if not r then bad(1, fn, 'the points lie on a line') end if count == 4 then r[9] = 1 end return mat_of(count == 3 and 2 or 3, 3, r) end end
M.get_affine_transform, M.get_perspective_transform = fitted('get_affine_transform', 3), fitted('get_perspective_transform', 4)
function M.get_rotation_matrix_2d(center, angle, scale) local x, y = XY(center, 1, 'get_rotation_matrix_2d', 'center') local a = math.rad(N_(angle, 2, 'get_rotation_matrix_2d', 0)) scale = N_(scale, 3, 'get_rotation_matrix_2d', 1) local c, s = math.cos(a) * scale, math.sin(a) * scale return mat_of(2, 3, { c, s, (1 - c) * x - s * y, -s, c, s * x + (1 - c) * y }) end
function M.transform(points, m) local p = C_(points, 1, 'transform', 'points') m = numbers(m, 6, 2, 'transform') for i = 1, #p, 2 do local x, y = p[i], p[i + 1] p[i], p[i + 1] = m[1] * x + m[2] * y + m[3], m[4] * x + m[5] * y + m[6] end return pts(p) end
function M.perspective_transform(points, m) local p = C_(points, 1, 'perspective_transform', 'points') m = numbers(m, 9, 2, 'perspective_transform') for i = 1, #p, 2 do local x, y = p[i], p[i + 1] local w = m[7] * x + m[8] * y + m[9] w = w ~= 0 and 1 / w or 0 p[i], p[i + 1] = (m[1] * x + m[2] * y + m[3]) * w, (m[4] * x + m[5] * y + m[6]) * w end return pts(p) end

-- ---------- contours ----------
function M.find_contours(a, mode, method)
  a = M_(a, 1, 'find_contours') local g = gray(a) if select(4, K.info(g)) ~= 'uint8' then g = K.arith('ne', g, 0) end local outer = word(mode, 2, 'find_contours', { external = true, retr_external = true, list = false, retr_list = false, tree = false, retr_tree = false, ccomp = false, retr_ccomp = false, [0] = true, false, false, false }, false)
  local o = {} for i, c in ipairs(K.contours(g, outer, word(method, 3, 'find_contours', { none = false, simple = true, chain_approx_none = false, chain_approx_simple = true, approx_none = false, approx_simple = true, [1] = false, [2] = true }, true))) do o[i] = pts(c) end return o
end
local function cross(p) local a, n = 0, #p for i = 1, n, 2 do local j = i + 2 > n and 1 or i + 2 a = a + p[i] * p[j + 1] - p[j] * p[i + 1] end return a / 2 end
function M.contour_area(c, oriented) local a = cross(C_(c, 1, 'contour_area')) return (oriented and a or abs(a)) + 0.0 end
function M.arc_length(c, closed) local p, s = C_(c, 1, 'arc_length'), 0.0 local n = #p for i = 1, n, 2 do local j = i + 2 if j > n then if closed == false then break end j = 1 end s = s + sqrt((p[i] - p[j]) ^ 2 + (p[i + 1] - p[j + 1]) ^ 2) end return s end
function M.bounding_rect(c) local p = C_(c, 1, 'bounding_rect') local l, t, r, b = huge, huge, -huge, -huge for i = 1, #p, 2 do l, r, t, b = min(l, p[i]), max(r, p[i]), min(t, p[i + 1]), max(b, p[i + 1]) end l, t = floor(l), floor(t) local w, h = floor(r) - l + 1, floor(b) - t + 1 return { x = l, y = t, width = w, height = h, w = w, h = h } end
function M.approx_poly_dp(c, eps, closed)
  local p = C_(c, 1, 'approx_poly_dp') eps = N_(eps, 2, 'approx_poly_dp') local n = #p // 2 local function P(i) i = (i - 1) % n return p[2 * i + 1], p[2 * i + 2] end if n < 3 then return pts(p) end local keep, stack = {}, {}
  if closed == false then keep[1], keep[n] = true, true stack[1] = { 1, n } else local a, b = 1, 1 for _ = 1, 3 do local x, y = P(b) local d, at = -1, b for i = 1, n do local u, v = P(i) local q = (u - x) ^ 2 + (v - y) ^ 2 if q > d then d, at = q, i end end a, b = b, at if d <= eps * eps then return pts { P(a) } end end if a > b then a, b = b, a end keep[a], keep[b] = true, true stack[1], stack[2] = { a, b }, { b, a + n } end      -- start with two points far apart
  while #stack > 0 do local s = table.remove(stack) local x, y = P(s[1]) local u, v = P(s[2]) local dx, dy, far, at = u - x, v - y, eps, nil local len = sqrt(dx * dx + dy * dy) for i = s[1] + 1, s[2] - 1 do local a, b = P(i) local d = len == 0 and sqrt((a - x) ^ 2 + (b - y) ^ 2) or abs(dy * (a - x) - dx * (b - y)) / len if d > far then far, at = d, i end end if at then keep[(at - 1) % n + 1] = true stack[#stack + 1] = { s[1], at } stack[#stack + 1] = { at, s[2] } end end
  local o = {} for i = 1, n do if keep[i] then o[#o + 1] = { x = p[2 * i - 1], y = p[2 * i] } end end return o
end
local function hull(p, clockwise)                                                               -- flat -> list of {x, y}; counter-clockwise with y pointing down unless told otherwise
  local q, seen = {}, {} for i = 1, #p, 2 do local k = p[i] .. ',' .. p[i + 1] if not seen[k] then seen[k] = true q[#q + 1] = { p[i], p[i + 1] } end end table.sort(q, function(a, b) return a[1] < b[1] or a[1] == b[1] and a[2] < b[2] end) if #q < 3 then return q end
  local function half(from, to, step) local h = {} for i = from, to, step do local c = q[i] while #h > 1 do local a, b = h[#h - 1], h[#h] if (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1]) > 0 then break end h[#h] = nil end h[#h + 1] = c end h[#h] = nil return h end
  local a, b = half(1, #q, 1), half(#q, 1, -1) for _, c in ipairs(b) do a[#a + 1] = c end if clockwise then return a end local o = {} for i = #a, 1, -1 do o[#o + 1] = a[i] end return o
end
function M.convex_hull(c, clockwise) local o = {} for i, q in ipairs(hull(C_(c, 1, 'convex_hull'), clockwise)) do o[i] = { x = q[1], y = q[2] } end return o end
local function moments(p)
  local a, b, c, d, e, f, g, h, k, l = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 local n = #p
  for i = 1, n, 2 do local j = i + 2 > n and 1 or i + 2 local x0, y0, x1, y1 = p[i], p[i + 1], p[j], p[j + 1] local s = x0 * y1 - x1 * y0 a, b, c = a + s / 2, b + s * (x0 + x1) / 6, c + s * (y0 + y1) / 6 d, f = d + s * (x0 * x0 + x0 * x1 + x1 * x1) / 12, f + s * (y0 * y0 + y0 * y1 + y1 * y1) / 12 e = e + s * (x0 * (2 * y0 + y1) + x1 * (y0 + 2 * y1)) / 24
    g, l = g + s * (x0 + x1) * (x0 * x0 + x1 * x1) / 20, l + s * (y0 + y1) * (y0 * y0 + y1 * y1) / 20 h = h + s * (y0 * (3 * x0 * x0 + 2 * x0 * x1 + x1 * x1) + y1 * (x0 * x0 + 2 * x0 * x1 + 3 * x1 * x1)) / 60 k = k + s * (x0 * (3 * y0 * y0 + 2 * y0 * y1 + y1 * y1) + x1 * (y0 * y0 + 2 * y0 * y1 + 3 * y1 * y1)) / 60 end
  if a < 0 then a, b, c, d, e, f, g, h, k, l = -a, -b, -c, -d, -e, -f, -g, -h, -k, -l end local m = { m00 = a, m10 = b, m01 = c, m20 = d, m11 = e, m02 = f, m30 = g, m21 = h, m12 = k, m03 = l } local x, y = a > 1.2e-7 and b / a or 0, a > 1.2e-7 and c / a or 0
  m.mu20, m.mu11, m.mu02 = d - b * x, e - b * y, f - c * y m.mu30 = g - x * (3 * m.mu20 + x * b) m.mu21 = h - x * (2 * m.mu11 + x * c) - y * m.mu20 m.mu12 = k - y * (2 * m.mu11 + y * b) - x * m.mu02 m.mu03 = l - y * (3 * m.mu02 + y * c)
  local i = a > 1.2e-7 and 1 / a or 0 local s2 = i * i local s3 = s2 * sqrt(abs(i)) m.nu20, m.nu11, m.nu02, m.nu30, m.nu21, m.nu12, m.nu03 = m.mu20 * s2, m.mu11 * s2, m.mu02 * s2, m.mu30 * s3, m.mu21 * s3, m.mu12 * s3, m.mu03 * s3 return m
end
function M.moments(c) return moments(C_(c, 1, 'moments')) end
local function hu(m) local a, b = m.nu30 + m.nu12, m.nu21 + m.nu03 local c, d, e, f = m.nu30 - 3 * m.nu12, 3 * m.nu21 - m.nu03, m.nu20 - m.nu02, m.nu11 return { m.nu20 + m.nu02, e * e + 4 * f * f, c * c + d * d, a * a + b * b, c * a * (a * a - 3 * b * b) + d * b * (3 * a * a - b * b), e * (a * a - b * b) + 4 * f * a * b, d * a * (a * a - 3 * b * b) - c * b * (3 * a * a - b * b) } end
function M.hu_moments(c) if type(c) == 'table' and c.nu20 then return hu(c) end return hu(moments(C_(c, 1, 'hu_moments'))) end
function M.match_shapes(a, b, how) a, b = hu(moments(C_(a, 1, 'match_shapes', 'contour1'))), hu(moments(C_(b, 2, 'match_shapes', 'contour2'))) how = I_(how, 3, 'match_shapes', 1) local r, any = 0.0, { false, false }
  for i = 1, 7 do local p, q = abs(a[i]), abs(b[i]) if p > 0 then any[1] = true end if q > 0 then any[2] = true end if p > 1e-5 and q > 1e-5 then p, q = (a[i] > 0 and 1 or -1) * math.log(p, 10), (b[i] > 0 and 1 or -1) * math.log(q, 10) if how == 1 then r = r + abs(1 / q - 1 / p) elseif how == 2 then r = r + abs(q - p) else r = max(r, abs((p - q) / p)) end end end if any[1] ~= any[2] then return 1.7976931348623157e308 end return r end
function M.min_area_rect(c) return rotated(K.min_rect(C_(c, 1, 'min_area_rect'))) end
local function corners(cx, cy, w, h, a) a = math.rad(a) local b, s = math.cos(a) * 0.5, math.sin(a) * 0.5 local x0, y0, x1, y1 = cx - s * h - b * w, cy + b * h - s * w, cx + s * h - b * w, cy - b * h - s * w return { x0, y0, x1, y1, 2 * cx - x0, 2 * cy - y0, 2 * cx - x1, 2 * cy - y1 } end
function M.box_points(r) return pts(corners(RR(r, 1, 'box_points'))) end
local function circle_of(...) local n = select('#', ...) local a, b, c = ... if n == 0 then return 0, 0, -1 elseif n == 1 then return a[1], a[2], 0 elseif n == 2 then return (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) / 2 end
  local ax, ay, bx, by = b[1] - a[1], b[2] - a[2], c[1] - a[1], c[2] - a[2] local d = 2 * (ax * by - ay * bx) if abs(d) < 1e-12 then return circle_of(a, c) end local p, q = ax * ax + ay * ay, bx * bx + by * by local x, y = (by * p - ay * q) / d, (ax * q - bx * p) / d return a[1] + x, a[2] + y, sqrt(x * x + y * y) end
function M.min_enclosing_circle(c)
  local h = hull(C_(c, 1, 'min_enclosing_circle')) local x, y, r = circle_of(h[1]) local function out(p) return (p[1] - x) ^ 2 + (p[2] - y) ^ 2 > r * r * (1 + 1e-12) + 1e-12 end
  for i = 2, #h do if out(h[i]) then x, y, r = circle_of(h[i]) for j = 1, i - 1 do if out(h[j]) then x, y, r = circle_of(h[i], h[j]) for k = 1, j - 1 do if out(h[k]) then x, y, r = circle_of(h[i], h[j], h[k]) end end end end end end return { x = x, y = y }, r
end
function M.min_enclosing_triangle(c)                                                            -- some smallest triangle has two sides on hull edges; its third side lies on an edge or touches a corner in the middle
  local h = hull(C_(c, 1, 'min_enclosing_triangle'), true) local n = #h if n < 3 then local a, b = h[1], h[2] or h[1] return { area = 0.0, triangle = pts { a[1], a[2], b[1], b[2], b[1], b[2] } } end
  local L = {} for i, a in ipairs(h) do local b = h[i % n + 1] local nx, ny = b[2] - a[2], a[1] - b[1] local d = sqrt(nx * nx + ny * ny) L[i] = { nx / d, ny / d, (nx * a[1] + ny * a[2]) / d } end      -- the hull is on the side n * p <= d
  local function meet(p, q) local d = p[1] * q[2] - p[2] * q[1] if abs(d) < 1e-9 then return nil end return (p[3] * q[2] - p[2] * q[3]) / d, (p[1] * q[3] - p[3] * q[1]) / d end local best, tri = huge, nil
  local function try(p, q, r) if (p[1] * q[2] - p[2] * q[1]) <= 0 or (q[1] * r[2] - q[2] * r[1]) <= 0 or (r[1] * p[2] - r[2] * p[1]) <= 0 then return end local ax, ay = meet(p, q) local bx, by = meet(q, r) local cx, cy = meet(r, p) if not ax or not bx or not cx then return end local s = abs((bx - ax) * (cy - ay) - (cx - ax) * (by - ay)) / 2 if s >= best - 1e-9 then return end for _, v in ipairs(h) do if r[1] * v[1] + r[2] * v[2] > r[3] + 1e-7 * (1 + abs(r[3])) then return end end best, tri = s, { ax, ay, bx, by, cx, cy } end
  for i = 1, n do for j = 1, n do if i ~= j and L[i][1] * L[j][2] - L[i][2] * L[j][1] > 1e-9 then for k = 1, n do if k ~= i and k ~= j then try(L[i], L[j], L[k]) end
    local v = h[k] local e = { L[j][1], L[j][2], 2 * (L[j][1] * v[1] + L[j][2] * v[2]) - L[j][3] } local x, y = meet(L[i], e) if x then local nx, ny = v[2] - y, x - v[1] local d = sqrt(nx * nx + ny * ny) if d > 1e-9 then local r = { nx / d, ny / d } r[3] = r[1] * v[1] + r[2] * v[2] try(L[i], L[j], r) try(L[i], L[j], { -r[1], -r[2], -r[3] }) end end end end end end
  return { area = best, triangle = pts(tri) }
end
-- A x^2 + B xy + C y^2 + D x + E y + F = 0 -> rotated rectangle
local function conic(A, B, C, D, E_, F) local q = 4 * A * C - B * B if q <= 0 then return nil end local x, y = (B * E_ - 2 * C * D) / q, (B * D - 2 * A * E_) / q local k = -(F + (D * x + E_ * y) / 2) if A + C < 0 then A, B, C, k = -A, -B, -C, -k end if k <= 0 then return nil end local t = sqrt((A - C) ^ 2 + B * B) local l1, l2 = (A + C + t) / 2, (A + C - t) / 2 if l2 <= 0 then return nil end      -- l2: long axis
  local a = math.deg(atan(-B, C - A) / 2) local w, h = 2 * sqrt(k / l1), 2 * sqrt(k / l2) a = (a + 90) % 180 return rotated(x, y, w, h, a) end
local function ellipse(fn, direct) return function(c)
  local p = C_(c, 1, fn, nil, 5) local n = #p // 2 local mx, my, s = 0, 0, 0 for i = 1, #p, 2 do mx, my = mx + p[i] / n, my + p[i + 1] / n end for i = 1, #p, 2 do s = s + abs(p[i] - mx) + abs(p[i + 1] - my) end s = s > 0 and s / (2 * n) or 1 local r
  if direct then                                                                                -- least squares under 4AC - B^2 = 1 (Fitzgibbon; numerically stable form of Halir and Flusser)
    local S = {} for i = 1, 6 do S[i] = { 0, 0, 0, 0, 0, 0 } end for i = 1, #p, 2 do local x, y = (p[i] - mx) / s, (p[i + 1] - my) / s local v = { x * x, x * y, y * y, x, y, 1 } for a = 1, 6 do for b = 1, 6 do S[a][b] = S[a][b] + v[a] * v[b] end end end
    local T = {} for k = 1, 3 do local x = solve({ { S[4][4], S[4][5], S[4][6], -S[4][k] }, { S[5][4], S[5][5], S[5][6], -S[5][k] }, { S[6][4], S[6][5], S[6][6], -S[6][k] } }, 3) if not x then bad(1, fn, 'the points lie on a line') end T[k] = x end
    local Q = {} for a = 1, 3 do Q[a] = {} for b = 1, 3 do Q[a][b] = S[a][b] + S[a][4] * T[b][1] + S[a][5] * T[b][2] + S[a][6] * T[b][3] end end local G = { { Q[3][1] / 2, Q[3][2] / 2, Q[3][3] / 2 }, { -Q[2][1], -Q[2][2], -Q[2][3] }, { Q[1][1] / 2, Q[1][2] / 2, Q[1][3] / 2 } }
    local t = G[1][1] + G[2][2] + G[3][3] local u = G[1][1] * G[2][2] - G[1][2] * G[2][1] + G[1][1] * G[3][3] - G[1][3] * G[3][1] + G[2][2] * G[3][3] - G[2][3] * G[3][2] local d = G[1][1] * (G[2][2] * G[3][3] - G[2][3] * G[3][2]) - G[1][2] * (G[2][1] * G[3][3] - G[2][3] * G[3][1]) + G[1][3] * (G[2][1] * G[3][2] - G[2][2] * G[3][1])
    local q, w = (t * t - 3 * u) / 9, (2 * t ^ 3 - 9 * t * u + 27 * d) / 54 local roots = {} if q > 0 and abs(w) <= q ^ 1.5 then local a = math.acos(max(-1, min(1, w / q ^ 1.5))) for k = 0, 2 do roots[k + 1] = 2 * sqrt(q) * math.cos((a + 2 * pi * k) / 3) + t / 3 end else local a = (abs(w) + sqrt(max(w * w - q ^ 3, 0))) ^ (1 / 3) if w < 0 then a = -a end roots[1] = a + (a ~= 0 and q / a or 0) + t / 3 end
    for _, l in ipairs(roots) do local a, b, e = { G[1][1] - l, G[1][2], G[1][3] }, { G[2][1], G[2][2] - l, G[2][3] }, { G[3][1], G[3][2], G[3][3] - l } for _, z in ipairs { { a, b }, { a, e }, { b, e } } do local f, g = z[1], z[2] local v = { f[2] * g[3] - f[3] * g[2], f[3] * g[1] - f[1] * g[3], f[1] * g[2] - f[2] * g[1] } local m = sqrt(v[1] ^ 2 + v[2] ^ 2 + v[3] ^ 2) if m > 1e-12 and not r then v[1], v[2], v[3] = v[1] / m, v[2] / m, v[3] / m if 4 * v[1] * v[3] - v[2] ^ 2 > 1e-12 then local o = {} for k = 1, 3 do o[k] = T[1][k] * v[1] + T[2][k] * v[2] + T[3][k] * v[3] end r = conic(v[1], v[2], v[3], o[1], o[2], o[3]) end end end end
  else
    local a = {} for i = 1, 5 do a[i] = { 0, 0, 0, 0, 0, 0 } end for i = 1, #p, 2 do local x, y = (p[i] - mx) / s, (p[i + 1] - my) / s local v = { x * x, x * y, y * y, x, y, 1 } for u = 1, 5 do for w = 1, 6 do a[u][w] = a[u][w] + v[u] * v[w] end end end local x = solve(a, 5) if x then r = conic(x[1], x[2], x[3], x[4], x[5], -1) end
  end
  if not r then bad(1, fn, 'no ellipse fits these points') end r.center.x, r.center.y, r.size.width, r.size.height = r.center.x * s + mx, r.center.y * s + my, r.size.width * s, r.size.height * s return r end end
M.fit_ellipse, M.fit_ellipse_direct, M.fit_ellipse_ams = ellipse('fit_ellipse', false), ellipse('fit_ellipse_direct', true), ellipse('fit_ellipse_ams', true)
function M.fit_line(c, how, param, reps)
  local p = C_(c, 1, 'fit_line', nil, 2) how = word(how, 2, 'fit_line', { l2 = 'l2', l1 = 'l1', l12 = 'l12', fair = 'fair', welsch = 'welsch', huber = 'huber', [1] = 'l1', [2] = 'l2', [4] = 'l12', [5] = 'fair', [6] = 'welsch', [7] = 'huber' }, 'l2') param, reps = N_(param, 3, 'fit_line', 0), N_(reps, 4, 'fit_line', 0.01) if reps <= 0 then reps = 0.01 end local w, n, vx, vy, x0, y0 = {}, #p // 2, nil, nil, nil, nil for i = 1, n do w[i] = 1 end
  for _ = 1, how == 'l2' and 1 or 50 do local s, x, y, a, b, d = 0, 0, 0, 0, 0, 0 for i = 1, n do s, x, y = s + w[i], x + w[i] * p[2 * i - 1], y + w[i] * p[2 * i] end x, y = x / s, y / s for i = 1, n do local u, v = p[2 * i - 1] - x, p[2 * i] - y a, b, d = a + w[i] * u * u, b + w[i] * u * v, d + w[i] * v * v end local t = atan(2 * b, a - d) / 2 local nx, ny = math.cos(t), math.sin(t) local moved = vx and sqrt((x - x0) ^ 2 + (y - y0) ^ 2) + abs(nx * vy - ny * vx) or huge vx, vy, x0, y0 = nx, ny, x, y if moved < reps then break end
    for i = 1, n do local r = abs((p[2 * i - 1] - x) * ny - (p[2 * i] - y) * nx) if how == 'l1' then w[i] = 1 / max(r, 1e-6) elseif how == 'l12' then w[i] = 1 / sqrt(1 + r * r / 2) elseif how == 'fair' then local q = param > 0 and param or 1.3998 w[i] = 1 / (1 + r / q) elseif how == 'welsch' then local q = param > 0 and param or 2.9846 w[i] = math.exp(-(r / q) ^ 2) elseif how == 'huber' then local q = param > 0 and param or 1.345 w[i] = r < q and 1 or q / r end end end
  return { vx = vx, vy = vy, x = x0, y = y0, x0 = x0, y0 = y0, vx, vy, x0, y0 }
end
function M.point_polygon_test(c, pt, measure)
  local p = C_(c, 1, 'point_polygon_test') local x, y = XY(pt, 2, 'point_polygon_test') local inside, near, n = false, huge, #p for i = 1, n, 2 do local j = i > 2 and i - 2 or n - 1 local ax, ay, bx, by = p[j], p[j + 1], p[i], p[i + 1] local dx, dy = bx - ax, by - ay local l = dx * dx + dy * dy local t = l > 0 and max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / l)) or 0 near = min(near, (x - ax - t * dx) ^ 2 + (y - ay - t * dy) ^ 2) if (ay > y) ~= (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax then inside = not inside end end
  if measure then return (inside and 1 or -1) * sqrt(near) end return near == 0 and 0.0 or inside and 1.0 or -1.0
end
local function clip(a, b) if cross(b) < 0 then local r = {} for i = #b - 1, 1, -2 do r[#r + 1] = b[i] r[#r + 1] = b[i + 1] end b = r end for i = 1, #b, 2 do local j = i + 2 > #b and 1 or i + 2 local x, y, dx, dy = b[i], b[i + 1], b[j] - b[i], b[j + 1] - b[i + 1] local o = {} local function side(k) return dx * (a[k + 1] - y) - dy * (a[k] - x) end for k = 1, #a, 2 do local m = k + 2 > #a and 1 or k + 2 local s, t = side(k), side(m) if s >= -1e-9 then o[#o + 1] = a[k] o[#o + 1] = a[k + 1] end if s * t < 0 and abs(s) > 1e-9 and abs(t) > 1e-9 then local f = s / (s - t) o[#o + 1] = a[k] + f * (a[m] - a[k]) o[#o + 1] = a[k + 1] + f * (a[m + 1] - a[k + 1]) end end a = o if #a == 0 then break end end return a end
local function flat(h) local o = {} for _, q in ipairs(h) do o[#o + 1] = q[1] o[#o + 1] = q[2] end return o end
function M.intersect_convex_convex(a, b) local r = clip(C_(a, 1, 'intersect_convex_convex', 'contour1', 3), C_(b, 2, 'intersect_convex_convex', 'contour2', 3)) if #r < 6 then return { area = 0.0, contour = {} } end return { area = abs(cross(r)), contour = pts(r) } end
function M.rotated_rectangle_intersection(a, b) local p, q = corners(RR(a, 1, 'rotated_rectangle_intersection')), corners(RR(b, 2, 'rotated_rectangle_intersection')) local r = #p > 0 and flat(hull(clip(p, q))) or {} if #r < 2 then return { code = 0, type = 'none', contour = {} } end local s = #r >= 6 and abs(cross(r)) or 0 local full = #r >= 6 and s >= min(abs(cross(p)), abs(cross(q))) * (1 - 1e-6) return { code = full and 2 or 1, type = full and 'full' or 'partial', contour = pts(r) } end

-- ---------- drawing: on the given matrix or picture ----------
local function stroke(m, x, y, u, v, c, t)
  if t <= 1 then return K.line(m, x, y, u, v, c) end local dx, dy = u - x, v - y local d = sqrt(dx * dx + dy * dy) local r = t / 2 if d > 0 then local nx, ny = -dy / d * (r - 0.5), dx / d * (r - 0.5) K.fill_polygons(m, { { x + nx, y + ny, u + nx, v + ny, u - nx, v - ny, x - nx, y - ny } }, c) end K.disc(m, x, y, r, -1, c) K.disc(m, u, v, r, -1, c)
end
local function path(m, p, closed, c, t) local n = #p if n == 2 then stroke(m, p[1], p[2], p[1], p[2], c, t) end for i = 1, closed and n or n - 2, 2 do local j = i + 2 > n and 1 or i + 2 stroke(m, p[i], p[i + 1], p[j], p[j + 1], c, t) end end
local function whole(p) for i = 1, #p do p[i] = floor(p[i] + 0.5) end return p end
function M.line(v, a, b, c, t, ...) if type(a) == 'number' then a, b, c, t = { a, b }, { N_(c, 4, 'line'), N_(t, 5, 'line') }, ... end local x, y = XY(a, 2, 'line') local u, w = XY(b, 3, 'line') return (edit(v, 1, 'line', function(m) path(m, whole { x, y, u, w }, false, shade(m, c, 4, 'line'), I_(t, 5, 'line', 1)) end)) end
function M.rectangle(v, a, ...) local x, y, u, w, c, t if type(a) == 'number' then y, u, w, c, t = ... x, y, u, w = a, N_(y, 3, 'rectangle'), N_(u, 4, 'rectangle'), N_(w, 5, 'rectangle') elseif type(a) == 'table' and (a.width or a.w) then x, y = XY(a, 2, 'rectangle') u, w = x + (a.width or a.w) - 1, y + (a.height or a.h) - 1 c, t = ... else local b b, c, t = ... x, y = XY(a, 2, 'rectangle') u, w = XY(b, 3, 'rectangle') end
  return (edit(v, 1, 'rectangle', function(m) local p, s, n = whole { x, y, u, y, u, w, x, w }, shade(m, c, 4, 'rectangle'), I_(t, 5, 'rectangle', 1) if n < 0 then K.fill_polygons(m, { p }, s) end path(m, p, true, s, max(n, 1)) end)) end
function M.circle(v, a, r, c, t, ...) if type(a) == 'number' then a, r, c, t = { a, r }, c, t, ... end local x, y = XY(a, 2, 'circle', 'center') r = N_(r, 3, 'circle') return (edit(v, 1, 'circle', function(m) local n, s = I_(t, 5, 'circle', 1), shade(m, c, 4, 'circle') if n < 0 then K.disc(m, x, y, r + 0.5, -1, s) else K.disc(m, x, y, r + n / 2, r - n / 2, s) end end)) end
local function many(c, i, fn) if type(c) == 'table' and type(c[1]) == 'table' and type(c[1][1]) == 'table' then local o = {} for k, q in ipairs(c) do o[k] = whole(C_(q, i, fn)) end return o end return { whole(C_(c, i, fn)) } end
function M.polylines(v, c, closed, col, t) local m_ = M_(v, 1, 'polylines') local list = many(c, 2, 'polylines') return (edit(v, 1, 'polylines', function(m) local s = shade(m, col, 4, 'polylines') for _, p in ipairs(list) do path(m, p, closed, s, I_(t, 5, 'polylines', 1)) end end)) end
function M.fill_poly(v, c, col) local list = many(c, 2, 'fill_poly') return (edit(v, 1, 'fill_poly', function(m) local s = shade(m, col, 3, 'fill_poly') K.fill_polygons(m, list, s) for _, p in ipairs(list) do path(m, p, true, s, 1) end end)) end
function M.draw_contours(v, c, index, col, t) M_(v, 1, 'draw_contours') local list = many(c, 2, 'draw_contours') index = I_(index, 3, 'draw_contours', -1) return (edit(v, 1, 'draw_contours', function(m) local s, n = shade(m, col, 4, 'draw_contours'), I_(t, 5, 'draw_contours', 1) if index >= 0 then list = { list[index + 1] } end if n < 0 then K.fill_polygons(m, list, s) end for _, p in ipairs(list) do path(m, p, true, s, max(n, 1)) end end)) end
function M.get_text_size(text, _, scale, t) if type(text) ~= 'string' then bad(1, 'get_text_size', 'string expected, got ' .. (text == nil and 'no value' or type(text))) end scale = N_(scale, 3, 'get_text_size', 1) local im = image.new_text_image(text, { size = 30 * scale, font = 'Helvetica' }) local w, h = 0, 0 if im then w, h = im:size() im:destroy() end return { width = w, height = h, baseline = floor(h * 0.22 + 0.5) } end
function M.put_text(v, text, org, _, scale, col, t)                                             -- drawn with a system font: OpenCV's stroke fonts are not part of the app
  M_(v, 1, 'put_text') if type(text) ~= 'string' then bad(2, 'put_text', 'string expected, got ' .. type(text)) end local x, y = XY(org, 3, 'put_text') scale = N_(scale, 5, 'put_text', 1)
  return (edit(v, 1, 'put_text', function(m) local s = shade(m, col, 6, 'put_text') local im, why = image.new_text_image(text, { size = 30 * scale, font = 'Helvetica', color = 0xffffff, back_color = 0 }) if not im or im:width() == 0 then error("image.cv.put_text: " .. tostring(why or 'no text'), 0) end
    local g = gray(K.from_image(im)) local h, w = K.info(g) local R, C = K.info(m) local left, top = floor(x), floor(y - h * 0.78) im:destroy() for r = 0, h - 1 do for q = 0, w - 1 do local a = K.get(g, r, q) if a > 0 and left + q >= 0 and top + r >= 0 and left + q < C and top + r < R then for k = 1, #s do local o = K.get(m, top + r, left + q, k - 1) if o then K.set(m, top + r, left + q, k - 1, o + (s[k] - o) * a / 255) end end end end end end))
end
function M.flood_fill(v, seed, col, lo, hi, flags) local x, y = XY(seed, 2, 'flood_fill') local o, n, l, t, w, h = edit(v, 1, 'flood_fill', function(m) flags = flags or 4 return K.flood(m, floor(x), floor(y), shade(m, col, 3, 'flood_fill'), lo or 0, hi or 0, flags & 0x10000 ~= 0, flags & 255 == 8) end) return o, { area = n, rect = { x = l, y = t, width = w, height = h } } end

-- ---------- searches ----------
local METHOD = { sqdiff = 'sqdiff', sqdiff_normed = 'sqdiff_normed', ccorr = 'ccorr', ccorr_normed = 'ccorr_normed', ccoeff = 'ccoeff', ccoeff_normed = 'ccoeff_normed', tm_sqdiff_normed = 'sqdiff_normed', tm_ccorr_normed = 'ccorr_normed', tm_ccoeff_normed = 'ccoeff_normed', [0] = 'sqdiff', 'sqdiff_normed', 'ccorr', 'ccorr_normed', 'ccoeff', 'ccoeff_normed' }
function M.match_template(a, b, how) a, b = M_(a, 1, 'match_template'), M_(b, 2, 'match_template') local _, _, n = K.info(a) local _, _, m = K.info(b) if n == 4 and m == 4 then a, b = K.pick(a, { 0, 1, 2 }), K.pick(b, { 0, 1, 2 }) end return K.match(a, b, word(how, 3, 'match_template', METHOD, 'ccoeff_normed')) end
function M.hough_lines_p(a, rho, theta, need, len, gap) local fn = 'hough_lines_p' local o = {} for i, l in ipairs(K.segments(gray(M_(a, 1, fn)), N_(rho, 2, fn, 1), N_(theta, 3, fn, pi / 180), I_(need, 4, fn), N_(len, 5, fn, 0), N_(gap, 6, fn, 0))) do o[i] = { x1 = l[1], y1 = l[2], x2 = l[3], y2 = l[4], l[1], l[2], l[3], l[4] } end return o end
function M.hough_circles(a, method, dp, dist, p1, p2, r0, r1)
  local fn = 'hough_circles' a = gray(M_(a, 1, fn)) dist, p1, p2 = N_(dist, 4, fn), N_(p1, 5, fn, 100), N_(p2, 6, fn, 100) local h, w = K.info(a) r0, r1 = max(1, I_(r0, 7, fn, 1)), I_(r1, 8, fn, 0) if r1 <= 0 then r1 = max(w, h) // 2 end
  local edges = K.to_image(K.canny(a, max(p1 / 2, 1), p1, 3)) local found = old.hough_circles(edges, r0, r1, max(1, floor(p2 + 0.5))) or {} table.sort(found, function(p, q) return p.votes > q.votes end) local o = {}
  for _, c in ipairs(found) do local far = true for _, q in ipairs(o) do if (c.x - 1 - q.x) ^ 2 + (c.y - 1 - q.y) ^ 2 < dist * dist then far = false break end end if far then o[#o + 1] = { x = c.x - 1, y = c.y - 1, radius = c.r } end end return o
end
function M.good_features_to_track(a, most, quality, dist, mask, block, harris, k) local fn = 'good_features_to_track' return K.corners(gray(M_(a, 1, fn)), I_(most, 2, fn, 0), N_(quality, 3, fn, 0.01), N_(dist, 4, fn, 1), I_(block, 6, fn, 3), mask and gray(M_(mask, 5, fn)), harris and true or false, k) end
function M.phase_correlate(a, b, window) local x, y, r = K.phase(gray(M_(a, 1, 'phase_correlate')), gray(M_(b, 2, 'phase_correlate')), window and M_(window, 3, 'phase_correlate')) return { x = x, y = y, response = r } end

-- ---------- functions on pictures ----------
for name, method in pairs { binarization = 'cv_binaryzation', compare_image = 'cv_compare_image', detect_templates = 'cv_detect_templates', find_image = 'cv_find_image', find_image_old = 'cv_find_image_old', find_polygon = 'cv_find_polygon', find_shapes = 'cv_find_shapes', to_shapes = 'cv_to_shapes', resize_copy = 'cv_resize_copy', binarize_copy = 'cv_binaryzation_copy' } do
  M[name] = function(v, ...) img(v, 1, name) return v[method](v, ...) end
end
M.binarize, M.binaryzation, M.binaryzation_copy, M.binarization_copy = M.binarization, M.binarization, M.binarize_copy, M.binarize_copy
-- Pictures of one long page, from the top to the end, each overlapping the one before -> one picture. options: overlap_min (rows that have to repeat, 40), threshold (95), top and bottom (fixed bars to leave out).
function M.stitch_long(list, o)
  if type(list) ~= 'table' then bad(1, 'stitch_long', 'table expected, got ' .. (list == nil and 'no value' or type(list))) end if #list == 0 then bad(1, 'stitch_long', 'no images') end o = type(o) == 'table' and o or {} local head, foot, need, sure = o.top or 0, o.bottom or 0, o.overlap_min or 40, o.threshold or 95
  local w, h = img(list[1], 1, 'stitch_long'):size() local parts, total = { { list[1], 0, h - 1 - (#list > 1 and foot or 0) } }, 0
  for i = 2, #list do local v = img(list[i], i, 'stitch_long') local W, H = v:size() if W ~= w then return nil, ('image.cv.stitch_long: image %d has another width'):format(i) end local last = parts[#parts] local strip = last[1]:crop(0, max(last[3] - need + 1, 0), w - 1, last[3]) local _, y = v:find_image(strip, sure, 0, head, w - 1, H - 1 - foot) local tall = strip:height() strip:destroy() if not y or y < 0 then return nil, ('image.cv.stitch_long: image %d does not overlap the one before'):format(i) end local from, to = y + tall, H - 1 - (i < #list and foot or 0) if from <= to then parts[#parts + 1] = { v, from, to } end end
  for _, p in ipairs(parts) do total = total + p[3] - p[2] + 1 end local out, e = image.new(w, total) if not out then return nil, e end local y = 0 for _, p in ipairs(parts) do local c = p[1]:crop(0, p[2], w - 1, p[3]) out:draw_image(c, { left = 0, top = y }) y = y + c:height() c:destroy() end return out
end
local no_paddle = 'mô hình Paddle không có trong ứng dụng; dùng image:ocr_text (Apple Vision) hoặc coreml'
for _, name in ipairs { 'new_paddle_ocr', 'new_paddle_yolov3', 'paddle_ocr_init' } do M[name] = function(o) if type(o) ~= 'table' then bad(1, name, 'table expected, got ' .. (o == nil and 'no value' or type(o))) end return nil, 'image.cv.' .. name .. ': ' .. no_paddle end end
M.new_paddle_yolov3_object_detector = M.new_paddle_yolov3
function M.paddle_ocr(v, ...) return img(v, 1, 'paddle_ocr'):paddle_ocr(...) end
-- For coreml and onnxruntime: numbers in one list -> float32 matrix. first: channel by channel; turn: channel 1 and 3 change places.
function M._of(h, w, c, list, first, turn)
  local m, n = K.new(h, w, c, 'float32'), h * w for k = 0, c - 1 do local at = turn and c >= 3 and k < 3 and 2 - k or k for y = 0, h - 1 do for x = 0, w - 1 do K.set(m, y, x, at, list[(first and k * n + y * w + x or (y * w + x) * c + k) + 1]) end end end return m
end
-- The functions on a matrix are its methods too.
for name in ([[absdiff adaptive_threshold add add_weighted bilateral_filter bitwise_and bitwise_not bitwise_or bitwise_xor blur calc_hist canny cart_to_polar circle clahe compare compare_hist connected_components_with_stats
  convert_scale_abs copy_make_border copy_to count_non_zero cvt_color dilate distance_transform divide draw_contours equalize_hist erode extract_channel fill_poly find_contours find_non_zero flip flood_fill gaussian_blur get_rect_sub_pix
  good_features_to_track hough_circles hough_lines_p hu_moments in_range insert_channel laplacian line magnitude match_template mean mean_std_dev median_blur min_max_loc moments morphology_ex multiply norm normalize phase
  phase_correlate polar_to_cart polylines put_text pyr_down pyr_up rectangle reduce remap repeat resize rotate scharr set_to sobel split subtract sum threshold transpose warp_affine warp_perspective]]):gmatch '%S+' do methods[name] = methods[name] or M[name] end
methods.astype = methods.astype or methods.convert_to
return M
