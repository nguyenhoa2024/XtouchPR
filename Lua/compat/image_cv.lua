-- require("image.cv"): matrices and image processing with the names of the original's module, after OpenCV's documentation (same order of arguments as its Python functions, positions from 0,
-- points as { x =, y = }). The original is a binding of OpenCV 3.4.20; the arguments and options it takes are at "what a script gets" below. Pixel work: image_cv.c.
-- E = { K = kernels, cv = the engine's own cv functions, take = img_take, is = image.is, image = image }
local E = ...
local K, is_image, take, old, image = E.K, E.is, E.take, E.cv, E.image
local M = { _AUTHOR = 'XXTouch', _VERSION = '1.5.0', _CV_VERSION = '3.4.20' }                  -- the interface this module follows
local floor, sqrt, abs, max, min, pi, atan, huge = math.floor, math.sqrt, math.abs, math.max, math.min, math.pi, math.atan, math.huge
local type, ipairs, error, tonumber, select, setmetatable, getmetatable = type, ipairs, error, tonumber, select, setmetatable, getmetatable

-- ---------- arguments ----------
local MAT, P = K.methods, {}                                                                    -- the methods of matrices, which getmetatable gives; what a script gets
local function is_mat(v) return type(v) == 'userdata' and getmetatable(v) == MAT end
-- The function that the script called: its line in the message, and the name it was called by ("image.cv.<name>" through pcall), as luaL_argerror words it.
local getinfo, OWN = debug.getinfo, debug.getinfo(1, 'S').source
local function outside() local l = 3 while true do local q = getinfo(l, 'S') if not q or q.source ~= OWN then return l end l = l + 1 end end
local function bad(i, fn, what)
  local l = outside() - 1 local q = getinfo(l, 'nf') or {} if q.namewhat == 'method' then i = i - 1 if i == 0 then error(("calling '%s' on bad self (%s)"):format(q.name, what), l + 1) end end
  error(("bad argument #%d to '%s' (%s)"):format(i, q.name or P[fn] == q.func and 'image.cv.' .. fn or '?', what), l + 1)
end
local function fail(what) error(what, outside()) end
local function got(v, none) if v == nil then return none and 'nil' or 'no value' end local m = type(v) == 'userdata' and getmetatable(v) local n = type(m) == 'table' and m.__name return type(n) == 'string' and n or type(v) end
local function M_(v, i, fn) if is_mat(v) then return v end if is_image(v) and image.type(v) == 'image' then return K.from_image(v) end bad(i, fn, 'expected image_object or cv.mat') end
local function N_(v, i, fn, default) if v == nil and default ~= nil then return default end local n = tonumber(v) if not n then bad(i, fn, 'number expected, got ' .. got(v)) end return n end
local function I_(v, i, fn, default) local n = N_(v, i, fn, default) return n == n and n > -2147483648 and n < 2147483648 and math.tointeger(floor(n + 0.5)) or bad(i, fn, 'number out of range') end
local function img(v, i, fn) if not is_image(v) then bad(i, fn, 'image_object expected, got ' .. got(v)) end return v end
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
-- A colour or a value for each channel: 0xRRGGBB (one channel: the number itself), "0xRRGGBB", { red, green, blue[, alpha] } or { red =, green =, blue =, alpha = } or { r =, g =, b =, a = } for matrices in
-- colour (blue first); fewer than three numbers: in the order of the channels. Alpha is 255 unless given.
local function shade(m, v, i, fn, what)
  local _, _, c = K.info(m) local n = type(v) ~= 'table' and tonumber(v) if n then if c < 3 then return { n } end n = math.tointeger(n) or 0 return { n & 255, n >> 8 & 255, n >> 16 & 255, 255 } end if type(v) ~= 'table' then bad(i, fn, what or 'color') end
  local b, g, r, a = v.blue or v.b, v.green or v.g, v.red or v.r, v.alpha or v.a if b or g or r then return { b or 0, g or 0, r or 0, a or 255 } end if c >= 3 and #v >= 3 then return { v[3], v[2], v[1], v[4] or 255 } end return { v[1] or 0, v[2] or 0, v[3] or 0, v[4] or 255 }
end
local function pts(list) local o = {} for i = 1, #list // 2 do o[i] = { x = list[2 * i - 1], y = list[2 * i] } end return o end
-- contour: { {x=, y=}, ... }, { {x, y}, ... } or { x1, y1, x2, y2, ... } -> flat list
local function C_(c, i, fn, what, least)
  local o, ok = {}, type(c) == 'table'
  if ok then if type(c[1]) == 'number' then ok = #c % 2 == 0 for k = 1, #c do o[k] = tonumber(c[k]) end else for k, p in ipairs(c) do local x, y if type(p) == 'table' then x, y = tonumber(p.x or p[1]), tonumber(p.y or p[2]) end if not x or not y then ok = false break end o[2 * k - 1], o[2 * k] = x, y end end end
  if not ok or #o < 2 * (least or 1) then bad(i, fn, what or 'contour') end return o
end
-- matrix of numbers: cv.mat, { {a, b, c}, ... } or a flat list -> n numbers
local function numbers(v, n, i, fn) local t if is_mat(v) then t = K.table(v) elseif type(v) == 'table' then t = {} for _, r in ipairs(v) do if type(r) == 'table' then for _, x in ipairs(r) do t[#t + 1] = tonumber(x) end else t[#t + 1] = tonumber(r) end end end if not t or #t ~= n then bad(i, fn, (fn == 'warp_affine' or fn == 'warp_perspective') and 'transform matrix' or ('matrix of %d numbers'):format(n)) end return t end
local function mat_of(rows, cols, list) local m = K.new(rows, cols, 1, 'float64') for y = 0, rows - 1 do for x = 0, cols - 1 do K.set(m, y, x, 0, list[y * cols + x + 1]) end end return m end
local function RR(r, i, fn)                                                                     -- rotated rectangle -> cx, cy, w, h, angle in degrees
  if type(r) ~= 'table' then bad(i, fn, i == 1 and fn == 'box_points' and 'rotated_rect' or 'rect' .. i) end local c, s = r.center or r[1] or r, r.size or r[2] or r local v = { tonumber(c.x or c.cx or c[1]), tonumber(c.y or c.cy or c[2]), tonumber(s.width or s.w or s[1]), tonumber(s.height or s.h or s[2]), tonumber(r.angle or r[3] or 0) }
  if #v < 5 then bad(i, fn, fn == 'box_points' and 'rotated_rect' or 'rect' .. i) end return v[1], v[2], v[3], v[4], v[5]
end
local function rotated(cx, cy, w, h, a) return { center = { x = cx, y = cy }, size = { width = w, height = h }, angle = a } end
local function gray(m) local _, _, c, d = K.info(m) if c == 1 then return m end if d == 'uint8' and (c == 3 or c == 4) then return K.gray(m, true) end return K.color(K.pick(m, { 2, 1, 0 }), 'gray') end      -- matrices of pictures: blue, green, red, alpha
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
  local T = MAT methods = T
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
function M.phase(x, y, degrees) return K.arith('phase', M_(x, 1, 'phase'), M_(y, 2, 'phase'), degrees and 1 or pi / 180) end
function M.cart_to_polar(x, y, degrees) x, y = M_(x, 1, 'cart_to_polar'), M_(y, 2, 'cart_to_polar') return K.arith('magnitude', x, y), K.arith('phase', x, y, degrees and 1 or pi / 180) end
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
local function element(shape, w, h, ax, ay) local m = K.new(h, w, 1, 'uint8') ax, ay = ax and ax >= 0 and ax or w // 2, ay and ay >= 0 and ay or h // 2 for y = 0, h - 1 do local l, r = 0, w - 1 if shape == 'cross' and y ~= ay then l, r = ax, ax elseif shape == 'ellipse' then local c, dy = w // 2, y - h // 2 if abs(dy) <= h // 2 then local q = h // 2 local dx = q > 0 and floor(c * sqrt((q * q - dy * dy) / (q * q)) + 0.5) or c l, r = max(c - dx, 0), min(c + dx, w - 1) else l, r = 1, 0 end end for x = l, r do K.set(m, y, x, 0, 1) end end return m end
function M.get_structuring_element(shape, ...) if type(shape) ~= 'string' then bad(1, 'get_structuring_element', 'string expected, got ' .. (shape == nil and 'no value' or type(shape))) end local w, h, ax, ay if type((...)) == 'number' and select('#', ...) == 1 then w, h = ..., ... else w, h, ax, ay = size_args(2, 'get_structuring_element', ...) end w, h = I_(w, 2, 'get_structuring_element'), I_(h, 3, 'get_structuring_element') if w < 1 or h < 1 or w > 1023 or h > 1023 then bad(2, 'get_structuring_element', 'size') end return element(word(shape, 1, 'get_structuring_element', SHAPE), w, h, ax, ay) end
local function kernel(v, i, fn) if v == nil then return element('rect', 3, 3) elseif is_mat(v) then return v elseif type(v) == 'number' then return element('rect', I_(v, i, fn), I_(v, i, fn)) elseif type(v) == 'table' then local w, h = I_(v.width or v.w or v.ksize or v[1], i, fn), I_(v.height or v.h or v.ksize or v[2] or v[1], i, fn) return element(word(v.shape, i, fn, SHAPE, 'rect'), w, h) end bad(i, fn, 'kernel') end
function M.erode(a, k, times) return K.morph(M_(a, 1, 'erode'), kernel(k, 2, 'erode'), false, I_(times, 3, 'erode', 1)) end
function M.dilate(a, k, times) return K.morph(M_(a, 1, 'dilate'), kernel(k, 2, 'dilate'), true, I_(times, 3, 'dilate', 1)) end
local MORPH = { erode = 'erode', dilate = 'dilate', open = 'open', close = 'close', gradient = 'gradient', tophat = 'tophat', blackhat = 'blackhat', [0] = 'erode', 'dilate', 'open', 'close', 'gradient', 'tophat', 'blackhat', 'hitmiss' }
function M.morphology_ex(a, op, k, times)
  a, op, k, times = M_(a, 1, 'morphology_ex'), word(op, 2, 'morphology_ex', MORPH), kernel(k, 3, 'morphology_ex'), I_(times, 4, 'morphology_ex', 1) if op == nil then bad(2, 'morphology_ex', 'string expected, got no value') end
  local function er(m) return K.morph(m, k, false, times) end local function di(m) return K.morph(m, k, true, times) end
  if op == 'hitmiss' then                                                                        -- taken as the number 7 only (asked 2026-12-28): 1 in the kernel = set, -1 = not set, the rest does not matter
    local _, _, n, d = K.info(a) if n ~= 1 or d ~= 'uint8' then error("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/imgproc/src/morph.dispatch.cpp:1224: error: (-215:Assertion failed) src.type() == CV_8UC1 in function 'morphologyEx'\n", 0) end
    local r, c = K.info(a) local function part(m, want) local e = K.arith('eq', k, { want }) if K.stats(e).sum[1] == 0 then return K.fill(K.new(r, c, 1, 'uint8'), { 255 }) end return K.morph(m, e, false, times) end
    if K.stats(k).sum[1] == 0 and K.stats(K.arith('ne', k, { 0 })).sum[1] == 0 then return K.convert(a) end return M.bitwise_and(part(a, 1), part(M.bitwise_not(a), -1))
  end
  if op == 'erode' then return er(a) elseif op == 'dilate' then return di(a) elseif op == 'open' then return di(er(a)) elseif op == 'close' then return er(di(a)) elseif op == 'gradient' then return K.arith('sub', di(a), er(a)) elseif op == 'tophat' then return K.arith('sub', a, di(er(a))) end return K.arith('sub', er(di(a)), a)
end
function M.canny(a, lo, hi, n) return K.canny(gray(M_(a, 1, 'canny')), N_(lo, 2, 'canny'), N_(hi, 3, 'canny'), I_(n, 4, 'canny', 3)) end
function M.equalize_hist(a) a = gray(M_(a, 1, 'equalize_hist')) local r, c = K.info(a) local h = K.table(K.hist(a, 0, 256, 0, 256)) local i = 1 while h[i] == 0 do i = i + 1 end if h[i] == r * c then return K.convert(a) end local function f32(x) return (string.unpack('<f', string.pack('<f', x))) end local t, sum, scale = {}, 0, f32(255 / (r * c - h[i])) for k = 1, i do t[k] = 0 end for k = i + 1, 256 do sum = sum + h[k] t[k] = f32(sum * scale) end return K.lut(a, t) end
function M.clahe(a, clip, ...) a = gray(M_(a, 1, 'clahe')) local w, h = 8, 8 if ... then w, h = size_args(3, 'clahe', ...) end return K.clahe(a, N_(clip, 2, 'clahe', 40), I_(w, 3, 'clahe'), I_(h, 4, 'clahe')) end
function M.distance_transform(a, kind, mask) kind = word(kind, 2, 'distance_transform', { l2 = 'l2', l1 = 'l1', c = 'c', dist_c = 'c', [1] = 'l1', [2] = 'l2', [3] = 'c' }, 'l2') mask = N_(mask, 3, 'distance_transform', 3) return K.distance(gray(M_(a, 1, 'distance_transform')), kind == 'l2' and (mask == 3 and 'l2_3' or mask == 5 and 'l2_5') or kind) end      -- mask 0: exact

-- ---------- size, place, channels ----------
function M.resize(a, ...) if is_image(a) and type((...)) == 'number' then return a:cv_resize(...) end a = M_(a, 1, 'resize')      -- a picture is changed itself
  local w, h, how = size_args(2, 'resize', ...)
  if how == 'exact' then local r, c, n, d = K.info(a) if d == 'float32' or d == 'float64' then how = 'linear' elseif n ~= 2 and c == 2 * w and r == 2 * h then if d == 'int8' or d == 'int32' then error("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/imgproc/src/resize.cpp:3870: error: (-215:Assertion failed) func != 0 in function 'resize'\n", 0) end how = 'linear' else return K.resize_exact(a, I_(w, 2, 'resize'), I_(h, 3, 'resize')) end end      -- INTER_LINEAR_EXACT
  w, h, how = I_(w, 2, 'resize'), I_(h, 3, 'resize'), word(how, 4, 'resize', INTER, 'linear') return K.resize_map(a, w, h, how) or K.resize(a, w, h, how) end
local function inverse3(m, i, fn) local a, b, c, d, e, f, g, h, k = table.unpack(m) local A, B, C = e * k - f * h, f * g - d * k, d * h - e * g local D = a * A + b * B + c * C if D == 0 then bad(i, fn, 'the matrix has no inverse') end return { A / D, (c * h - b * k) / D, (b * f - c * e) / D, B / D, (a * k - c * g) / D, (c * d - a * f) / D, C / D, (b * g - a * h) / D, (a * e - b * d) / D } end
local OUTSIDE = setmetatable({ transparent = 'transparent', isolated = 'isolated', [5] = 'transparent', [16] = 'isolated' }, { __index = BORDER })      -- for warp and remap; the library ends with an error when it meets `isolated` there
local function outside_of(b, i, fn) b = OUTSIDE[b] or word(b, i, fn, BORDER, 'constant') if b == 'isolated' then error("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/copy.cpp:794: error: (-5:Bad argument) Unknown/unsupported border type in function 'borderInterpolate'\n", 0) end return b end
-- The library's own steps (image_cv_remap.h); it has none for int8 and int32 between the pixels, those go the older way.
local function warp(fn, n) return function(a, m, ...) a = M_(a, 1, fn) m = numbers(m, n, 2, fn) if n == 6 then m[7], m[8], m[9] = 0, 0, 1 end local r, c = K.info(a) local w, h, how, b, v if ... == nil then w, h = c, r else w, h, how, b, v = size_args(3, fn, ...) end
  w, h, how, b = I_(w, 3, fn), I_(h, 4, fn), word(how, 5, fn, INTER, 'linear'), outside_of(b, 6, fn) return K.warp_map(a, m, n == 6, w, h, how, b, v or 0) or K.warp(a, inverse3(m, 2, fn), w, h, how, b == 'transparent' and 'constant' or b, v or 0) end end
M.warp_affine, M.warp_perspective = warp('warp_affine', 6), warp('warp_perspective', 9)
function M.remap(a, x, y, how, b, v) a, x, y, how, b = M_(a, 1, 'remap'), M_(x, 2, 'remap'), y and M_(y, 3, 'remap'), word(how, 4, 'remap', INTER, 'linear'), outside_of(b, 5, 'remap') return K.remap_map(a, x, y, how, b, v or 0) or K.remap(a, x, y, how, b == 'transparent' and 'constant' or b, v or 0) end
function M.transpose(a) return K.turn(M_(a, 1, 'transpose'), 'transpose') end
function M.flip(a, code) a, code = M_(a, 1, 'flip'), code == nil and 1 or ({ x = 0, y = 1, vertical = 0, horizontal = 1, both = -1, v = 0, h = 1 })[code] or N_(code, 2, 'flip') return K.turn(a, code == 0 and 'x' or code > 0 and 'y' or 'half') end
function M.rotate(a, code) if math.type(code) and code ~= 0 and code ~= 1 and code ~= 2 then return K.convert(M_(a, 1, 'rotate')) end return K.turn(M_(a, 1, 'rotate'), word(code, 2, 'rotate', { [0] = 'right', 'half', 'left', [90] = 'right', [180] = 'half', [270] = 'left', [-90] = 'left', ['90_clockwise'] = 'right', rotate_90_clockwise = 'right', rotate_180 = 'half', ['180'] = 'half', rotate_90_counterclockwise = 'left', ['90_counterclockwise'] = 'left', left = 'left', right = 'right' }, 'right')) end
local function join(fn, down) return function(first, ...) local list = first if is_mat(first) or is_image(first) then list = { first, ... } end if type(list) ~= 'table' or #list == 0 then bad(1, fn, 'sources') end local o = {} for i, v in ipairs(list) do o[i] = M_(v, i, fn) end return K.concat(o, down) end end
M.hconcat, M.vconcat = join('hconcat', false), join('vconcat', true)
M['repeat'] = function(a, ny, nx) a, ny, nx = M_(a, 1, 'repeat'), I_(ny, 2, 'repeat'), I_(nx, 3, 'repeat') if ny < 1 or nx < 1 or ny > 65535 or nx > 65535 then bad(2, 'repeat', 'positive numbers expected') end local row, all = {}, {} for i = 1, nx do row[i] = a end local r = K.concat(row, false) for i = 1, ny do all[i] = r end return K.concat(all, true) end
function M.copy_make_border(a, t, b, l, r, kind, v) local fn = 'copy_make_border' return K.border(M_(a, 1, fn), I_(t, 2, fn), I_(b, 3, fn), I_(l, 4, fn), I_(r, 5, fn), word(kind, 6, fn, BORDER, 'constant'), v or 0) end
function M.get_rect_sub_pix(a, ...) a = M_(a, 1, 'get_rect_sub_pix') local w, h, c = size_args(2, 'get_rect_sub_pix', ...) local x, y = XY(c, 4, 'get_rect_sub_pix', 'center') return K.sub_pix(a, I_(w, 2, 'get_rect_sub_pix'), I_(h, 3, 'get_rect_sub_pix'), x, y) end
local G5 = { .0625, .25, .375, .25, .0625 }
local function up(d) return d == 'uint8' and 1e-6 or 0 end                                                    -- exactly half a level goes up
function M.pyr_down(a, w, h) a = M_(a, 1, 'pyr_down') local r, c, _, d = K.info(a) local W, H = (c + 1) // 2, (r + 1) // 2 local o = K.resize(K.filter(a, G5, G5, nil, 'reflect101', 1, up(d)), W, H, 'nearest') if w and h and w > 0 and h > 0 and w <= W and h <= H and (w < W or h < H) then o = K.crop(o, 0, 0, w, h) end return o end
function M.pyr_up(a) a = M_(a, 1, 'pyr_up') local r, c, n, d = K.info(a) local X, Y = K.new(2 * r, 2 * c, 1, 'float32'), K.new(2 * r, 2 * c, 1, 'float32')
  local big = K.resize(a, 2 * c, 2 * r, 'nearest') local on = K.new(2 * r, 2 * c, 1, 'uint8') local cell = K.new(2, 2, 1, 'uint8') K.set(cell, 0, 0, 0, 255) on = M['repeat'](cell, r, c)
  return K.filter(K.arith('add', K.convert(big, 'float32'), 0, nil, nil, nil, on), G5, G5, d, 'reflect101', 4, up(d))
end
function M.split(a) a = M_(a, 1, 'split') local _, _, n = K.info(a) local o = {} for i = 1, n do o[i] = K.pick(a, { i - 1 }) end return o end
function M.merge(list) if type(list) ~= 'table' then bad(1, 'merge', 'table expected, got ' .. got(list)) end local o = {} for i, v in ipairs(list) do o[i] = M_(v, i, 'merge') end return K.merge(o) end
function M.extract_channel(a, k) return K.pick(M_(a, 1, 'extract_channel'), { I_(k, 2, 'extract_channel') }) end
function M.insert_channel(a, dst, k) a = M_(a, 1, 'insert_channel') return (edit(dst, 2, 'insert_channel', function(m) K.insert(a, m, I_(k, 3, 'insert_channel')) end)) end
local ORDER = { rgb = { 0, 1, 2 }, bgr = { 2, 1, 0 }, rgba = { 0, 1, 2, 3 }, bgra = { 2, 1, 0, 3 } }
function M.cvt_color(a, code)
  a = M_(a, 1, 'cvt_color') if type(code) ~= 'string' then bad(2, 'cvt_color', 'string expected, got ' .. got(code)) end local full local from, to = code:lower():gsub('^cv[._]', ''):gsub('^color_', ''):gsub('_full$', function() full = true return '' end):match '^(%a+)2(%a+)$' if not from then bad(2, 'cvt_color', 'unknown conversion ' .. code) end
  local _, _, n, d = K.info(a) local top = d == 'uint8' and 255 or d == 'uint16' and 65535 or 1 local alpha, rgb local f, t = ORDER[from], ORDER[to]
  if to == 'gray' and d == 'uint8' and n >= 3 and n <= 4 and f and f[2] == 1 and f[1] + f[3] == 2 then return K.gray(a, f[1] == 2) end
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
local MODES = { external = 0, list = 1, ccomp = 2, tree = 3, [0] = 0, 1, 2, 3 }
function M.find_contours(a, mode, method, parents)
  a = M_(a, 1, 'find_contours') local g = gray(a) if select(4, K.info(g)) ~= 'uint8' then g = K.arith('ne', g, 0) end if mode == nil then mode = 0 end mode = MODES[type(mode) == 'string' and mode:lower():gsub('^cv[._]', ''):gsub('^retr_', '') or mode] or error('invalid contour mode: ' .. tostring(mode), outside() - 1)
  local o, all, up = {}, K.contours(g, mode, word(method, 3, 'find_contours', { none = false, simple = true, chain_approx_none = false, chain_approx_simple = true, approx_none = false, approx_simple = true, [1] = false, [2] = true }, true)) for i, c in ipairs(all) do o[i] = pts(c) end if parents then return o, up end return o
end
local function cross(p) local a, n = 0, #p for i = 1, n, 2 do local j = i + 2 > n and 1 or i + 2 a = a + p[i] * p[j + 1] - p[j] * p[i + 1] end return a / 2 end
function M.contour_area(c, oriented) local a = cross(C_(c, 1, 'contour_area')) return (oriented and a or abs(a)) + 0.0 end
function M.arc_length(c, closed) local p, s = C_(c, 1, 'arc_length'), 0.0 local n = #p for i = 1, n, 2 do local j = i + 2 if j > n then if closed == false then break end j = 1 end s = s + sqrt((p[i] - p[j]) ^ 2 + (p[i + 1] - p[j + 1]) ^ 2) end return s end
function M.bounding_rect(c) local p = C_(c, 1, 'bounding_rect') local l, t, r, b = huge, huge, -huge, -huge for i = 1, #p, 2 do l, r, t, b = min(l, p[i]), max(r, p[i]), min(t, p[i + 1]), max(b, p[i + 1]) end l, t = floor(l), floor(t) local w, h = floor(r) - l + 1, floor(b) - t + 1 return { x = l, y = t, width = w, height = h, w = w, h = h } end
function M.approx_poly_dp(c, eps, closed) local p, o = C_(c, 1, 'approx_poly_dp'), {} for i, k in ipairs(K.approx(p, N_(eps, 2, 'approx_poly_dp'), closed ~= false)) do o[i] = { x = p[2 * k - 1], y = p[2 * k] } end return o end
-- For image.lua: tells whether a shape covers nearly the same points (nine tenths of both together) as one that it was given before.
function E.repeats()
  local list = {}
  return function(c)
    local r, p = M.bounding_rect(c), {} local l, t, w, h = r.x, r.y, r.width, r.height for i, q in ipairs(c) do p[2 * i - 1], p[2 * i] = q.x - l, q.y - t end local m = K.new(h, w) K.fill_polys(m, { p }, { 255 }) local n = K.overlap(m)
    for _, q in ipairs(list) do
      local u, v, most = min(l + w, q.l + q.w) - max(l, q.l), min(t + h, q.t + q.h) - max(t, q.t), max(n, q.n)
      if u > 0 and v > 0 and u * v >= 0.9 * most and min(n, q.n) >= 0.9 * most then local both = K.overlap(m, q.m, q.l - l, q.t - t) if both >= 0.9 * (n + q.n - both) then K.destroy(m) return true end end
    end
    list[#list + 1] = { l = l, t = t, w = w, h = h, n = n, m = m } return false
  end
end
function M.convex_hull(c) return K.hull(C_(c, 1, 'convex_hull')) end                              -- the original pays no attention to a second argument
function M.moments(c) if is_mat(c) or is_image(c) then return K.moments(gray(M_(c, 1, 'moments'))) end return K.moments(C_(c, 1, 'moments')) end
function M.hu_moments(c) if is_mat(c) or is_image(c) then return K.hu(M.moments(c)) end if type(c) == 'table' and c.nu20 then return K.hu(c) end return K.hu(K.moments(C_(c, 1, 'hu_moments'))) end
function M.match_shapes(a, b, how) a, b = K.hu(K.moments(C_(a, 1, 'match_shapes', 'contour1'))), K.hu(K.moments(C_(b, 2, 'match_shapes', 'contour2'))) how = I_(how, 3, 'match_shapes', 1) local r, any = 0.0, { false, false }
  for i = 1, 7 do local p, q = abs(a[i]), abs(b[i]) if p > 0 then any[1] = true end if q > 0 then any[2] = true end if p > 1e-5 and q > 1e-5 then p, q = (a[i] > 0 and 1 or -1) * math.log(p, 10), (b[i] > 0 and 1 or -1) * math.log(q, 10) if how == 1 then r = r + abs(1 / q - 1 / p) elseif how == 2 then r = r + abs(q - p) else r = max(r, abs((p - q) / p)) end end end if any[1] ~= any[2] then return 1.7976931348623157e308 end return r end
function M.min_area_rect(c) return rotated(K.min_rect(C_(c, 1, 'min_area_rect'))) end
function M.box_points(r) return K.corners4(RR(r, 1, 'box_points')) end
function M.min_enclosing_circle(c) local x, y, r = K.min_circle(C_(c, 1, 'min_enclosing_circle')) return { center = { x = x, y = y }, radius = r } end
function M.min_enclosing_triangle(c) local s, t = K.triangle(C_(c, 1, 'min_enclosing_triangle')) return { area = s, triangle = t } end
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
function M.fit_line(c, how, param, reps, aeps)
  local p = C_(c, 1, 'fit_line', nil, 2) how = word(how, 2, 'fit_line', { l2 = 2, l1 = 1, l12 = 4, fair = 5, welsch = 6, huber = 7, [1] = 1, [2] = 2, [4] = 4, [5] = 5, [6] = 6, [7] = 7 }, 2) local vx, vy, x, y = K.fit_line(p, how, N_(param, 3, 'fit_line', 0), N_(reps, 4, 'fit_line', 0.01), N_(aeps, 5, 'fit_line', 0.01))
  return { vx = vx, vy = vy, x = x, y = y, x0 = x, y0 = y, vx, vy, x, y }
end
function M.point_polygon_test(c, pt, measure)
  local p = C_(c, 1, 'point_polygon_test') local x, y = XY(pt, 2, 'point_polygon_test') local inside, near, n = false, huge, #p for i = 1, n, 2 do local j = i > 2 and i - 2 or n - 1 local ax, ay, bx, by = p[j], p[j + 1], p[i], p[i + 1] local dx, dy = bx - ax, by - ay local l = dx * dx + dy * dy local t = l > 0 and max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / l)) or 0 near = min(near, (x - ax - t * dx) ^ 2 + (y - ay - t * dy) ^ 2) if (ay > y) ~= (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax then inside = not inside end end
  if measure then return (inside and 1 or -1) * sqrt(near) end return near == 0 and 0.0 or inside and 1.0 or -1.0
end
function M.intersect_convex_convex(a, b) local s, r = K.convex_meet(C_(a, 1, 'intersect_convex_convex', 'contour1', 3), C_(b, 2, 'intersect_convex_convex', 'contour2', 3)) return { area = s, contour = r } end
function M.rotated_rectangle_intersection(a, b) local v = { RR(a, 1, 'rotated_rectangle_intersection') } for i, n in ipairs { RR(b, 2, 'rotated_rectangle_intersection') } do v[5 + i] = n end local code, r = K.rect_meet(table.unpack(v)) return { code = code, type = code == 2 and 'full' or code == 1 and 'partial' or 'none', contour = r } end

-- ---------- drawing: on the given matrix or picture ----------
local function whole(p) for i = 1, #p do p[i] = floor(p[i] + 0.5) end return p end
function M.line(v, a, b, c, t, ...) M_(v, 1, 'line') if type(a) ~= 'table' then a, b, c, t = { N_(a, 2, 'line'), N_(b, 3, 'line') }, { N_(c, 4, 'line'), N_(t, 5, 'line') }, ... end local x, y = XY(a, 2, 'line') local u, w = XY(b, 3, 'line') return (edit(v, 1, 'line', function(m) K.path(m, whole { x, y, u, w }, false, max(I_(t, 5, 'line', 1), 0), shade(m, c, 4, 'line')) end)) end
function M.rectangle(v, a, ...) M_(v, 1, 'rectangle') local x, y, u, w, c, t if type(a) ~= 'table' then a = N_(a, 2, 'rectangle') y, u, w, c, t = ... x, y, u, w = a, N_(y, 3, 'rectangle'), N_(u, 4, 'rectangle'), N_(w, 5, 'rectangle') elseif a.width or a.w then x, y = XY(a, 2, 'rectangle') u, w = x + (a.width or a.w) - 1, y + (a.height or a.h) - 1 c, t = ... else local b b, c, t = ... x, y = XY(a, 2, 'rectangle') u, w = XY(b, 3, 'rectangle') end
  return (edit(v, 1, 'rectangle', function(m) K.path(m, whole { x, y, u, y, u, w, x, w }, true, I_(t, 5, 'rectangle', 1), shade(m, c, 4, 'rectangle')) end)) end
function M.circle(v, a, r, c, t, ...) M_(v, 1, 'circle') if type(a) ~= 'table' then a, r, c, t = { N_(a, 2, 'circle'), N_(r, 3, 'circle') }, c, t, ... end local x, y = XY(a, 2, 'circle', 'center') r = I_(r, 4, 'circle') return (edit(v, 1, 'circle', function(m) K.circle(m, floor(x + 0.5), floor(y + 0.5), r, I_(t, 6, 'circle', 1), shade(m, c, 5, 'circle')) end)) end
local function many(c, i, fn, what) if type(c) == 'table' and type(c[1]) == 'table' and type(c[1][1]) == 'table' then local o = {} for k, q in ipairs(c) do o[k] = whole(C_(q, i, fn, what)) end return o end return { whole(C_(c, i, fn, what)) } end
function M.polylines(v, c, closed, col, t) M_(v, 1, 'polylines') local list = many(c, 2, 'polylines', 'points') return (edit(v, 1, 'polylines', function(m) local s = shade(m, col, 4, 'polylines') for _, p in ipairs(list) do K.path(m, p, closed and true or false, max(I_(t, 5, 'polylines', 1), 0), s) end end)) end
function M.fill_poly(v, c, col) M_(v, 1, 'fill_poly') local list = many(c, 2, 'fill_poly', 'points') return (edit(v, 1, 'fill_poly', function(m) K.fill_polys(m, list, shade(m, col, 3, 'fill_poly')) end)) end
-- (matrix, contour, colour[, thickness]) as the original; also (matrix, list, index, colour[, thickness]) as OpenCV
function M.draw_contours(v, c, ...)
  M_(v, 1, 'draw_contours') local list = many(c, 2, 'draw_contours', 'contours') local index, col, t = ... if type(index) ~= 'number' then index, col, t = -1, index, col end index = I_(index, 3, 'draw_contours', -1)
  return (edit(v, 1, 'draw_contours', function(m) local s, w = shade(m, col, 3, 'draw_contours'), I_(t, 4, 'draw_contours', 1) if index >= 0 then list = { list[index + 1] } end if w < 0 then K.fill_polys(m, list, s) return end for _, p in ipairs(list) do K.path(m, p, true, w, s) end end))
end
function M.get_text_size(text, face, scale, t) if type(text) ~= 'string' then bad(1, 'get_text_size', 'string expected, got ' .. got(text)) end face = (tonumber(face) or 0) // 1 & 7 scale, t = N_(scale, 3, 'get_text_size', 1), I_(t, 4, 'get_text_size', 1) return { width = floor(K.text_width(text, face, scale) + t + 0.5), height = floor(((face == 1 and 14 or face == 5 and 19 or 30) - (face == 1 and 5 or face == 5 and 6 or 9)) * scale + (t + 1) // 2 + 0.5), baseline = floor((face == 1 and 5 or face == 5 and 6 or 9) * scale + t * 0.5 + 0.5) } end
function M.put_text(v, text, org, face, scale, col, t)                                          -- face 0 to 7, as OpenCV counts its stroke fonts
  M_(v, 1, 'put_text') if type(text) ~= 'string' then bad(2, 'put_text', 'string expected, got ' .. got(text)) end local x, y = XY(org, 3, 'put_text', 'org') scale = N_(scale, 5, 'put_text', 1)
  return (edit(v, 1, 'put_text', function(m) K.text(m, text, x // 1, y // 1, tonumber(face) or 0, scale, max(I_(t, 7, 'put_text', 1), 0), shade(m, col, 6, 'put_text')) end))
end
function M.flood_fill(v, seed, col, lo, hi, flags) M_(v, 1, 'flood_fill') local x, y = XY(seed, 2, 'flood_fill', 'seed_point') local o, n, l, t, w, h = edit(v, 1, 'flood_fill', function(m) flags = flags or 4 return K.flood(m, floor(x), floor(y), shade(m, col, 3, 'flood_fill'), lo or 0, hi or 0, flags & 0x10000 ~= 0, flags & 255 == 8) end) return o, { area = n, rect = { x = l, y = t, width = w, height = h } } end

-- ---------- searches ----------
local METHOD = { sqdiff = 'sqdiff', sqdiff_normed = 'sqdiff_normed', ccorr = 'ccorr', ccorr_normed = 'ccorr_normed', ccoeff = 'ccoeff', ccoeff_normed = 'ccoeff_normed', tm_sqdiff_normed = 'sqdiff_normed', tm_ccorr_normed = 'ccorr_normed', tm_ccoeff_normed = 'ccoeff_normed', [0] = 'sqdiff', 'sqdiff_normed', 'ccorr', 'ccorr_normed', 'ccoeff', 'ccoeff_normed' }
function M.match_template(a, b, how) a, b = M_(a, 1, 'match_template'), M_(b, 2, 'match_template') local _, _, n = K.info(a) local _, _, m = K.info(b) if n == 4 and m == 4 then a, b = K.pick(a, { 0, 1, 2 }), K.pick(b, { 0, 1, 2 }) end return K.match(a, b, word(how, 3, 'match_template', METHOD, 'ccoeff_normed')) end
function M.hough_lines_p(a, rho, theta, need, len, gap) local fn = 'hough_lines_p' local o = {} for i, l in ipairs(K.segments(gray(M_(a, 1, fn)), N_(rho, 2, fn, 1), N_(theta, 3, fn, pi / 180), I_(need, 4, fn), N_(len, 5, fn, 0), N_(gap, 6, fn, 0))) do o[i] = { x1 = l[1], y1 = l[2], x2 = l[3], y2 = l[4], l[1], l[2], l[3], l[4] } end return o end
function M.hough_circles(a, method, dp, dist, p1, p2, r0, r1)
  local fn = 'hough_circles' a = gray(M_(a, 1, fn)) dp, dist, p1, p2 = N_(dp, 3, fn, 1), N_(dist, 4, fn), N_(p1, 5, fn, 100), N_(p2, 6, fn, 100) if dp <= 0 or dist <= 0 or p1 <= 0 or p2 <= 0 then error('image.cv.hough_circles: dp, min_dist and the thresholds must be positive', 3) end
  local high = floor(p1 + 0.5) return K.circles(a, K.canny(a, max(1, high // 2), high, 3), dp, dist, p2, I_(r0, 7, fn, 0), I_(r1, 8, fn, 0))
end
function M.good_features_to_track(a, most, quality, dist, mask, block, harris, k) local fn = 'good_features_to_track' local o = K.corners(gray(M_(a, 1, fn)), I_(most, 2, fn, 0), N_(quality, 3, fn, 0.01), N_(dist, 4, fn, 1), I_(block, 6, fn, 3), mask and gray(M_(mask, 5, fn)), harris and true or false, k) for _, p in ipairs(o) do p.x, p.y = p.x + 0.0, p.y + 0.0 end return o end
function M.phase_correlate(a, b, window) local x, y, r = K.phase(gray(M_(a, 1, 'phase_correlate')), gray(M_(b, 2, 'phase_correlate')), window and M_(window, 3, 'phase_correlate')) return { x = x, y = y, response = r } end

-- ---------- functions on pictures ----------
for name, method in pairs { binarization = 'cv_binaryzation', compare_image = 'cv_compare_image', detect_templates = 'cv_detect_templates', find_image = 'cv_find_image', find_image_old = 'cv_find_image_old', find_polygon = 'cv_find_polygon', find_shapes = 'cv_find_shapes', to_shapes = 'cv_to_shapes', resize_copy = 'cv_resize_copy', binarize_copy = 'cv_binaryzation_copy' } do
  M[name] = function(v, ...) img(v, 1, name) return v[method](v, ...) end
end
M.binarize, M.binaryzation, M.binaryzation_copy, M.binarization_copy = M.binarization, M.binarization, M.binarize_copy, M.binarize_copy
-- Pictures of one long page, from the top to the end, each overlapping the one before -> one picture. options: overlap_min (rows that have to repeat, 40), threshold (95), top and bottom (fixed bars to leave out).
function M.stitch_long(...)
  local list, o = ... if type(list) ~= 'table' then bad(1, 'stitch_long', 'table expected, got ' .. (select('#', ...) > 0 and list == nil and 'nil' or got(list))) end if #list == 0 then bad(1, 'stitch_long', 'images table is empty') end
  for i = 1, #list do if not pcall(img, list[i], i, 'stitch_long') then bad(1, 'stitch_long', 'images must be an array of valid image_object') end end o = type(o) == 'table' and o or {} local head, foot, need, sure = o.top or 0, o.bottom or 0, o.overlap_min or 40, o.threshold or 95
  local w, h = img(list[1], 1, 'stitch_long'):size() local parts, total = { { list[1], 0, h - 1 - (#list > 1 and foot or 0) } }, 0
  for i = 2, #list do local v = img(list[i], i, 'stitch_long') local W, H = v:size() if W ~= w then return nil, ('image.cv.stitch_long: image %d has another width'):format(i) end local last = parts[#parts] local strip = last[1]:crop(0, max(last[3] - need + 1, 0), w - 1, last[3]) local _, y = v:find_image(strip, sure, 0, head, w - 1, H - 1 - foot) local tall = strip:height() strip:destroy() if not y or y < 0 then return nil, ('image.cv.stitch_long: image %d does not overlap the one before'):format(i) end local from, to = y + tall, H - 1 - (i < #list and foot or 0) if from <= to then parts[#parts + 1] = { v, from, to } end end
  for _, p in ipairs(parts) do total = total + p[3] - p[2] + 1 end local out, e = image.new(w, total) if not out then return nil, e end local y = 0 for _, p in ipairs(parts) do local c = p[1]:crop(0, p[2], w - 1, p[3]) out:draw_image(c, { left = 0, top = y }) y = y + c:height() c:destroy() end return out
end
-- For coreml and onnxruntime: numbers in one list -> float32 matrix. first: channel by channel; turn: channel 1 and 3 change places.
function M._of(h, w, c, list, first, turn)
  local m, n = K.new(h, w, c, 'float32'), h * w for k = 0, c - 1 do local at = turn and c >= 3 and k < 3 and 2 - k or k for y = 0, h - 1 do for x = 0, w - 1 do K.set(m, y, x, at, list[(first and k * n + y * w + x or (y * w + x) * c + k) + 1]) end end end return m
end
-- ---------- what a script gets ----------
-- The original's arguments, options, words and messages, observed on 24 December 2026; the functions above take more forms and serve the engine itself (E.raw). A function never changes the matrix or
-- picture it is given, unless its options say { inplace = true }; { return_image = true } asks for a picture. Each is entered through a C function: see k_entry.
E.raw = M if E.plain then for k, f in pairs(M) do methods[k] = methods[k] or f end return M end                                                 -- plain: tests/cvmat
for k, v in pairs(M) do P[k] = v end
local mtype, tointeger = math.type, math.tointeger
local BODY, entry = setmetatable({}, { __mode = 'k' }), K.entry                                    -- a public function -> the Lua function it enters
local function enter(f) local g = entry(f) BODY[g] = f return g end
local function flag(o, key, i, fn) if not o then return false end local v = o[key] if v == nil then return false end if type(v) ~= 'boolean' then bad(i, fn, key) end return v end
local READ = {
  m = function(v, i, n, fn) return M_(v, i, fn) end,
  n = function(v, i, n, fn) local x = type(v) ~= 'table' and tonumber(v) if not x then bad(i, fn, 'number expected, got ' .. got(v, i <= n)) end return x end,
  i = function(v, i, n, fn) local x = type(v) ~= 'table' and tonumber(v) if not x then bad(i, fn, 'number expected, got ' .. got(v, i <= n)) end return tointeger(x) or bad(i, fn, 'number has no integer representation') end,
  s = function(v, i, n, fn) if type(v) ~= 'string' and type(v) ~= 'number' then bad(i, fn, 'string expected, got ' .. got(v, i <= n)) end return v end,
  t = function(v, i, n, fn) if type(v) ~= 'table' then bad(i, fn, 'table expected, got ' .. got(v, i <= n)) end return v end,
  ['6'] = function(v, i, n, fn) return numbers(v, 6, i, fn) end, ['9'] = function(v, i, n, fn) return numbers(v, 9, i, fn) end,
  p = function(v, i, n, fn) local x, y = XY(v, i, fn, fn == 'flood_fill' and 'seed_point' or 'center') return { x = x, y = y } end,
  -- points: whole numbers, others count as 0
  -- A contour. Since 1.3.8-20261225 the original names what it got in place of a table and refuses an empty one before it reads the next argument (observed 2026-12-25); `loose`: the drawing functions, which take what they get.
  c = function(v, i, n, fn, loose) if not loose then if type(v) ~= 'table' then bad(i, fn, 'table expected, got ' .. got(v)) end if #v == 0 then bad(i, fn, 'contour') end end if type(v) ~= 'table' or #v == 0 then return v end local o = {} for k = 1, #v do local p = v[k] local x, y if type(p) == 'table' then x, y = tonumber(p.x or p[1]), tonumber(p.y or p[2]) end if not x or not y then bad(n + 1, fn, 'contour point') end o[k] = { x = tointeger(x) or 0, y = tointeger(y) or 0 } end return o end,
}
-- spec: one letter for each argument. m matrix, i whole number, n number, s string, t table, c contour, * anything; capital: may be missing; with ? besides: the options may stand in its place; o: options.
-- For a function with o: run(options, ...), and `keep` tells what of inplace and return_image it knows ("i", "r", "ir").
local count                                                                                       -- number of arguments of the call being made
local function def(name, spec, run, keep, first)
  local kinds, soft, opt = {}, {}, false for k, q in spec:gmatch '(%S)(%??)' do kinds[#kinds + 1] = k soft[#kinds] = q == '?' opt = opt or k == 'o' end keep = keep or '' local change, picture = keep:find('i', 1, true), keep:find('r', 1, true)
  P[name] = enter(function(...)
    if first then local r = first(select('#', ...), ...) if r ~= nil then return r end end
    local v, n, o, at = { ... }, select('#', ...), nil, nil local given = v[1] count = n
    for i, k in ipairs(kinds) do local x = v[i]
      if k == 'o' then o, at = x, i elseif soft[i] and type(x) == 'table' then o, at = x, i for j = i, #kinds do v[j] = nil end break
      elseif k ~= '*' and not (x == nil and k ~= k:lower()) then v[i] = READ[k:lower()](x, i, n, name) end
    end
    if not opt then return run(table.unpack(v, 1, max(n, #kinds))) end
    if o ~= nil and type(o) ~= 'table' then if type(o) ~= 'string' and type(o) ~= 'userdata' then error(('attempt to index a %s value'):format(type(o)), 0) end o = nil end
    local inplace, wanted = flag(o, 'inplace', at, name), picture and flag(o, 'return_image', at, name) if inplace and not change and keep:find('x', 1, true) then fail(name .. ' does not support opts.inplace=true') end
    local r, second = run(o or {}, table.unpack(v, 1, #kinds)) if type(r) == 'function' then r, second = r(at) end local m = r if mtype(r) then m = second end
    if inplace and change and is_mat(given) then K.assign(given, K.convert(m)) end if wanted then m = K.to_image(m) end if mtype(r) then return r, m end if second == nil then return m end return m, second
  end)
end
-- A word of the original in any case, or OpenCV's number for it -> the kernel's word
local function code(v, map, what) if v == nil then return nil end local r if mtype(v) == 'integer' then r = map[v] else r = map[tostring(v):lower()] end if r == nil then fail(('invalid %s: %s'):format(what, tostring(v))) end return r end
local INT = { nearest = 'nearest', linear = 'linear', cubic = 'cubic', area = 'area', lanczos4 = 'lanczos4', [0] = 'nearest', 'linear', 'cubic', 'area', 'lanczos4' }
local INT_RESIZE = setmetatable({ [5] = 'exact' }, { __index = INT })                                 -- INTER_LINEAR_EXACT: taken as the number 5 only (asked 2026-12-28)
local EDGE = { constant = 'constant', replicate = 'replicate', reflect = 'reflect', reflect101 = 'reflect101', reflect_101 = 'reflect101', wrap = 'wrap', default = 'reflect101', isolated = 'constant', [0] = 'constant', 'replicate', 'reflect', 'wrap', 'reflect101', [16] = 'constant' }
local function inter(v) return code(v, INT, 'interpolation code') end local function edge(v) return code(v, EDGE, 'border type') end
local KIND = { uint8 = 'uint8', int8 = 'int8', uint16 = 'uint16', int16 = 'int16', int32 = 'int32', float32 = 'float32', float64 = 'float64', float = 'float32', double = 'float64', cv_8u = 'uint8', cv_8s = 'int8', cv_16u = 'uint16', cv_16s = 'int16', cv_32s = 'int32', cv_32f = 'float32', cv_64f = 'float64' }
local function dtype(v) return type(v) == 'string' and KIND[v:lower()] or nil end                 -- anything else: the type of the source
local function uneven(k) return k | 1 end
-- The second operand: a matrix, or numbers brought to the type of the first
local LIMIT = { uint8 = { 0, 255 }, int8 = { -128, 127 }, uint16 = { 0, 65535 }, int16 = { -32768, 32767 }, int32 = { -2147483648, 2147483647 } }
local function even(v) local r = floor(v + 0.5) if r - v == 0.5 and r % 2 == 1 then r = r - 1 end return r end
-- Two matrices of one call, as the original tells of them (observed 2026-12-25 on 1.3.8-20261225): the size first, then the channels alone ('channels') or with the kind of number ('types').
local function fits(name, i, a, b, what)
  local r, c, ch, t = K.info(a) local r2, c2, ch2, t2 = K.info(b) if r ~= r2 or c ~= c2 then bad(i, name, 'src sizes must match') end
  if ch ~= ch2 or what == 'types' and t ~= t2 then bad(i, name, 'src ' .. what .. ' must match') end return b
end
-- The two of magnitude, phase and the polar functions: one channel each, named as OpenCV names them.
local function pair(name, a, b, first, other) if select(3, K.info(a)) ~= 1 then bad(1, name, first) end if select(3, K.info(b)) ~= 1 then bad(2, name, other) end return fits(name, 2, a, b, 'channels') end
local function second(name, a, b)
  if is_mat(b) or is_image(b) then return fits(name, 2, a, M_(b, 2, name), 'channels') end local s, l = shade(a, b, 2, name, 'scalar'), LIMIT[select(4, K.info(a))] if l then for i, v in ipairs(s) do s[i] = v == v and max(l[1], min(l[2], even(v))) or 0 end end return s
end

for _, name in ipairs { 'add', 'subtract' } do local op = name == 'add' and 'add' or 'sub' def(name, 'm * o', function(o, a, b) return K.arith(op, a, second(name, a, b), nil, nil, nil, nil, dtype(o.dtype)) end, 'r') end
for name, op in pairs { multiply = 'mul', divide = 'div' } do def(name, 'm * N o', function(o, a, b, k) return K.arith(op, a, second(name, a, b), k or 1, nil, nil, nil, dtype(o.dtype)) end, 'r') end
local function mat_or_nil(k) return (is_mat(k) or is_image(k)) and k or nil end
for _, name in ipairs { 'bitwise_and', 'bitwise_or', 'bitwise_xor' } do local f = M[name] def(name, 'm m *? o', function(_, a, b, k) return f(a, b, mat_or_nil(k)) end, 'r') end      -- a mask stands before the options, never in them
def('absdiff', 'm m o', function(_, a, b) return M.absdiff(a, fits('absdiff', 2, a, b, 'types')) end, 'r') def('magnitude', 'm m o', function(_, a, b) return M.magnitude(a, pair('magnitude', a, b, 'x', 'y')) end, 'r')
def('bitwise_not', 'm *? o', function(_, a, k) return M.bitwise_not(a, mat_or_nil(k)) end, 'r') def('add_weighted', 'm n m n N o', function(o, a, p, b, q, g) return K.arith('weighted', a, fits('add_weighted', 3, a, b, 'types'), p, q, g or 0, nil, dtype(o.dtype)) end, 'r')
def('phase', 'm m *', function(a, b, d) return M.phase(a, pair('phase', a, b, 'x', 'y'), d) end) def('cart_to_polar', 'm m *', function(a, b, d) return M.cart_to_polar(a, pair('cart_to_polar', a, b, 'x', 'y'), d) end)
def('polar_to_cart', 'm m *', function(a, b, d) return M.polar_to_cart(a, pair('polar_to_cart', a, b, 'magnitude', 'angle'), d) end)
def('compare', 'm * s o', function(_, a, b, op) return K.arith(code(op, { eq = 'eq', gt = 'gt', ge = 'ge', lt = 'lt', le = 'le', ne = 'ne', [0] = 'eq', 'gt', 'ge', 'lt', 'le', 'ne' }, 'compare op'), a, second('compare', a, b)) end, 'r')
def('convert_scale_abs', 'm N N o', function(_, a, k, d) return M.convert_scale_abs(a, k, d) end, 'r') def('in_range', 'm * * o', function(_, a, lo, hi) lo = shade(a, lo, 2, 'in_range', 'lower') return K.range(a, lo, shade(a, hi, 3, 'in_range', 'upper')) end, 'r')
def('set_to', 'm * *', function(a, v, k) v = shade(a, v, 2, 'set_to', 'value') a = K.convert(a) K.fill(a, v, mat_or_nil(k) and M_(k, 3, 'set_to')) return a end) def('copy_to', 'm', function(a) return K.convert(a) end)      -- the original pays no attention to a target and a mask
local NORMS = { l1 = 'l1', l2 = 'l2', inf = 'inf', minmax = 'minmax', [1] = 'inf', [2] = 'l1', [4] = 'l2', [32] = 'minmax' }
P.norm = enter(function(a, ...) a = M_(a, 1, 'norm') local n, b, how, mask = select('#', ...) + 1, ... if is_mat(b) or is_image(b) then b = M_(b, 2, 'norm') if how ~= nil then how = READ.s(how, 3, n, 'norm') end else mask = how if b ~= nil then how = READ.s(b, 2, n, 'norm') else how = nil end b = nil end return M.norm(a, b, code(how, NORMS, 'normalize type'), mat_or_nil(mask)) end)
def('normalize', 'm o', function(o, a) return M.normalize(a, tonumber(o.alpha) or 0, tonumber(o.beta) or 255, code(o.norm_type, NORMS, 'normalize type') or 'minmax', dtype(o.dtype)) end, 'r')

-- A word is searched for its parts, a whole number is OpenCV's sum of codes.
def('threshold', 'm n n S o', function(o, a, t, top, kind)
  local auto, k if mtype(kind) == 'integer' then auto, k = kind & 8 ~= 0 and 'otsu' or kind & 16 ~= 0 and 'triangle' or nil, TYPES[kind & 7] if not k then k, auto, t, top = 'binary', nil, huge, 0 end
  else local w = tostring(kind or ''):lower():gsub('_', '') auto = w:find 'otsu' and 'otsu' or w:find 'triangle' and 'triangle' or nil k = w:find 'binaryinv' and 'binary_inv' or w:find 'tozeroinv' and 'tozero_inv' or w:find 'tozero' and 'tozero' or w:find 'trunc' and 'trunc' or 'binary' end
  if auto then a = gray(a) end return function(at) local want = flag(o, 'return_threshold', at, 'threshold') local m, found = K.threshold(a, t, top, k, auto) if want then return (found or t) + 0.0, m end return m end
end, 'ir')
def('blur', 'm i o', function(_, a, k) k = max(k | 1, 1) return K.filter(a, box(k), box(k), nil, 'reflect101', 1 / (k * k)) end, 'ir')
def('gaussian_blur', 'm i i N? N? o', function(_, a, w, h, x, y) return M.gaussian_blur(a, uneven(w), uneven(h), x or 0, y or 0) end, 'ir') def('median_blur', 'm i o', function(_, a, k) return M.median_blur(a, uneven(k)) end, 'ir')
def('bilateral_filter', 'm i n n o', function(_, a, d, c, s) return M.bilateral_filter(a, d, c, s) end, 'r')
def('adaptive_threshold', 'm n s S i n o', function(_, a, top, how, kind, k, c) how = code(how, { mean = 'mean', mean_c = 'mean', gaussian = 'gaussian', gaussian_c = 'gaussian', [0] = 'mean', 'gaussian' }, 'adaptive threshold method') kind = mtype(kind) == 'integer' and kind or tostring(kind or ''):lower():find 'inv' and 1 or 0 return M.adaptive_threshold(a, top, how, kind, uneven(k), c) end, 'r')
for _, name in ipairs { 'sobel', 'scharr' } do def(name, 'm i i o', function(o, a, x, y) local d, k = o.ddepth == nil and 'int16' or dtype(o.ddepth) or -1, tonumber(o.ksize) or 3 local e = { ddepth = d, scale = o.scale, delta = o.delta, border = edge(o.border_type), ksize = k == -1 and k or uneven(floor(k)) } return M[name](a, x, y, e) end, 'r') end
def('laplacian', 'm o', function(o, a) return M.laplacian(a, { ddepth = o.ddepth == nil and 'int16' or dtype(o.ddepth) or -1, ksize = uneven(floor(tonumber(o.ksize) or 3)), scale = o.scale, delta = o.delta, border = edge(o.border_type) }) end, 'r')
def('get_structuring_element', 's i i I I', function(shape, w, h, x, y) return M.get_structuring_element(code(shape, { rect = 'rect', cross = 'cross', ellipse = 'ellipse', [0] = 'rect', 'cross', 'ellipse' }, 'structuring element shape'), w, h, x, y) end)
for _, name in ipairs { 'erode', 'dilate' } do def(name, 'm m I o', function(_, a, k, n) return M[name](a, k, n) end, 'ir') end
def('morphology_ex', 'm s m I o', function(_, a, op, k, n) return M.morphology_ex(a, code(op, { open = 'open', close = 'close', gradient = 'gradient', tophat = 'tophat', top_hat = 'tophat', blackhat = 'blackhat', black_hat = 'blackhat', [0] = 'erode', 'dilate', 'open', 'close', 'gradient', 'tophat', 'blackhat', 7 }, 'morphology op'), k, n) end, 'ir')
def('canny', 'm n n o', function(_, a, lo, hi) return M.canny(a, lo, hi) end, 'r') def('equalize_hist', 'm o', function(_, a) return M.equalize_hist(a) end, 'r') def('clahe', 'm N? I? I? o', function(_, a, k, w, h) return M.clahe(a, k or 40, w or 8, h or 8) end, 'r')
local FAR = { l1 = 'l1', l2 = 'l2', c = 'c', l12 = 'l12', fair = 'fair', welsch = 'welsch', huber = 'huber', 'l1', 'l2', 'c', 'l12', 'fair', 'welsch', 'huber' }
def('distance_transform', 'm S I o', function(_, a, how, k) return M.distance_transform(a, code(how, FAR, 'distance type'), k) end, 'r')

def('resize', 'm i i S? o', function(o, a, w, h, how) w, h = tonumber(o.width) or w, tonumber(o.height) or h if w == 0 or h == 0 then local r, c = K.info(a) w, h = floor(c * (tonumber(o.fx) or 0) + 0.5), floor(r * (tonumber(o.fy) or 0) + 0.5) end return M.resize(a, w, h, code(how, INT_RESIZE, 'interpolation code') or code(o.interpolation, INT_RESIZE, 'interpolation code')) end, 'ir', function(n, a, w, h) if n == 3 and is_image(a) then return a:cv_resize(READ.i(w, 2, n, 'resize'), READ.i(h, 3, n, 'resize')) end end)      -- a picture without options is changed itself
for name, n in pairs { warp_affine = 6, warp_perspective = 9 } do def(name, 'm ' .. n .. ' i i S? S? N? o', function(_, a, t, w, h, how, b, v) return M[name](a, t, w, h, inter(how), code(b, OUTSIDE, 'border type'), v) end, 'ir') end
def('remap', 'm m m S? S? N? o', function(o, a, x, y, how, b, v) return M.remap(a, x, y, inter(how) or inter(o.interpolation), code(b, OUTSIDE, 'border type') or code(o.border_type, OUTSIDE, 'border type'), v or tonumber(o.border_value)) end, 'rx')
def('transpose', 'm o', function(_, a) return M.transpose(a) end, 'ir') def('flip', 'm s o', function(_, a, how) if mtype(how) == 'integer' then how = how == 0 and 0 or how > 0 and 1 or -1 end return M.flip(a, code(how, { x = 0, y = 1, vertical = 0, horizontal = 1, both = -1, xy = -1, [0] = 0, 1, [-1] = -1 }, 'flip code')) end, 'ir')
local TURN = { ['180'] = 1, [0] = 0, 1, 2 } for w, n in pairs { ['90_clockwise'] = 0, ['90_counterclockwise'] = 2, ['90_counter_clockwise'] = 2, ['180'] = 1 } do TURN[w], TURN['rotate_' .. w] = n, n end
def('rotate', 'm s o', function(_, a, how) if mtype(how) == 'integer' and (how < 0 or how > 2) then return K.convert(a) end return M.rotate(a, code(how, TURN, 'rotate code')) end, 'ir')
local function sheets(fn, list) local o = {} for i = 1, #list do local v = list[i] if not is_mat(v) and not (is_image(v) and image.type(v) == 'image') then bad(-1, fn, 'expected image_object or cv.mat') end o[i] = v end return o end
for _, name in ipairs { 'hconcat', 'vconcat' } do def(name, '* o', function(_, list) if type(list) ~= 'table' or #list == 0 then bad(1, name, 'sources') end return M[name](sheets(name, list)) end, 'r') end
def('merge', 't o', function(_, list) return M.merge(sheets('merge', list)) end, 'r') def('extract_channel', 'm i o', function(_, a, k) return M.extract_channel(a, k) end, 'r')
def('insert_channel', 'm m i', function(a, d, k) if select(3, K.info(a)) ~= 1 then bad(1, 'insert_channel', 'src must be single channel') end return M.insert_channel(a, d, k) end)
def('repeat', 'm i i o', function(_, a, y, x) return M['repeat'](a, y, x) end, 'rx') def('copy_make_border', 'm i i i i S? * o', function(_, a, t, b, l, r, how, v) if type(v) == 'table' and (v.return_image ~= nil or v.inplace ~= nil) then v = nil end return M.copy_make_border(a, t, b, l, r, edge(how), v and shade(a, v, 7, 'copy_make_border')) end, 'r')
def('get_rect_sub_pix', 'm i i p o', function(_, a, w, h, c) return M.get_rect_sub_pix(a, w, h, c) end, 'r')
for _, name in ipairs { 'pyr_down', 'pyr_up' } do def(name, 'm o', function(o, a) local w, h = tonumber(o.width), tonumber(o.height) return M[name](a, w and floor(w), h and floor(h)) end, 'rx') end
local CODES = {} for w in ([[gray2bgr gray2rgb gray2bgra gray2rgba bgr2gray bgr2rgb bgr2bgra bgr2hsv bgr2lab bgr2ycrcb rgb2gray rgb2bgr rgb2rgba rgb2hsv rgb2lab rgb2ycrcb bgra2gray bgra2bgr bgra2rgba bgra2hsv bgra2lab bgra2ycrcb
  rgba2gray rgba2rgb rgba2bgra rgba2hsv rgba2lab rgba2ycrcb hsv2bgr hsv2rgb hsv2bgra hsv2rgba lab2bgr lab2rgb lab2bgra lab2rgba ycrcb2bgr ycrcb2rgb ycrcb2bgra ycrcb2rgba]]):gmatch '%S+' do CODES[w] = w end
CODES.rgba2hsv, CODES.rgba2lab, CODES.rgba2ycrcb = 'bgra2hsv', 'bgra2lab', 'bgra2ycrcb'            -- the original takes blue for red here
def('cvt_color', 'm s o', function(_, a, how) how = CODES[tostring(how):lower()] or fail('invalid cvt_color code: ' .. tostring(how)) if select(3, K.info(a)) == 4 and (how == 'bgr2rgb' or how == 'rgb2bgr') then how = 'bgra2rgba' end return M.cvt_color(a, how) end, 'ir')
def('create_hanning_window', 'i i *', function(w, h, d) if d ~= nil and type(d) ~= 'string' and mtype(d) ~= 'integer' then bad(3, 'create_hanning_window', 'type_name must be a string or integer') end return M.create_hanning_window(w, h, dtype(d) == 'float64' and 'float64' or 'float32') end)

-- (picture or matrix[, mode]): bgra (the default), rgb = rgba, bgr or gray
P.from_image = enter(function(v, mode) v = M_(v, 1, 'from_image') if mode == nil then return v end if type(mode) ~= 'string' and type(mode) ~= 'number' then bad(2, 'from_image', 'string expected, got ' .. got(mode)) end
  local how, _, _, n = tostring(mode):lower(), K.info(v) if how == 'bgra' then return v end if how == 'grey' then how = 'gray' elseif how == 'rgb' then how = 'rgba' end if how ~= 'gray' and how ~= 'rgba' and how ~= 'bgr' then error('invalid color mode: ' .. tostring(mode), 0) end
  return n == 4 and M.cvt_color(v, 'bgra2' .. how) or n == 3 and M.cvt_color(v, 'bgr2' .. how) or v end)
for _, name in ipairs { 'to_image', 'split', 'sum', 'count_non_zero', 'find_non_zero', 'min_max_loc' } do def(name, 'm', function(a) return M[name](a) end) end for _, name in ipairs { 'mean', 'mean_std_dev' } do def(name, 'm *', function(a, k) return M[name](a, (is_mat(k) or is_image(k)) and k or nil) end) end
def('min_max_loc', 'm M', function(a, k) return M.min_max_loc(a, k) end)
def('reduce', 'm i S o', function(o, a, dim, op) op = code(op, { sum = 'sum', avg = 'avg', max = 'max', min = 'min', [0] = 'sum', 'avg', 'max', 'min' }, 'reduce op') or 'sum' return M.reduce(a, dim, op, dtype(o.dtype) or op == 'avg' and select(4, K.info(a)) or nil) end, 'r')
def('calc_hist', 'm o', function(o, a) local r = type(o.ranges) == 'table' and o.ranges or { 0, 256 } return M.calc_hist(a, tonumber(o.channel) or 0, (is_mat(o.mask) or is_image(o.mask)) and o.mask or nil, tonumber(o.hist_size) or 256, r) end)
def('compare_hist', 'm m S', function(a, b, how) return M.compare_hist(a, b, code(how, { correl = 0, chisqr = 1, intersect = 2, bhattacharyya = 3, hellinger = 3, chisqr_alt = 4, kl_div = 5, [0] = 0, 1, 2, 3, 4, 5 }, 'histogram compare method')) end)
def('connected_components_with_stats', 'm I', M.connected_components_with_stats) def('match_template', 'm m S', function(a, b, how) return M.match_template(a, b, code(how, { sqdiff = 0, sqdiff_normed = 1, ccorr = 2, ccorr_normed = 3, ccoeff = 4, ccoeff_normed = 5, [0] = 0, 1, 2, 3, 4, 5 }, 'template match method')) end)
def('phase_correlate', 'm m *', function(a, b, w) return M.phase_correlate(a, b, (is_mat(w) or is_image(w)) and w or nil) end) def('hough_lines_p', 'm n n i N N', M.hough_lines_p)
def('hough_circles', 'm S n n N N I I', function(a, how, ...) code(how, { gradient = 3, [3] = 3 }, 'hough circles method') return M.hough_circles(a, how, ...) end) def('good_features_to_track', 'm i n n I * N', function(a, n, q, d, block, harris, k) return M.good_features_to_track(a, n, q, d, nil, block, harris, k) end)

-- With { return_hierarchy = true } also for each border { next, prev, first_child, parent }, as places in the list, 0 for none.
def('find_contours', 'm S S o', function(o, a, mode, how) mode = code(mode, { external = 0, list = 1, ccomp = 2, tree = 3, [0] = 0, 1, 2, 3 }, 'contour mode') how = code(how, { none = 1, simple = 2, tc89_l1 = 2, tc89_kcos = 2, 1, 2, 2, 2 }, 'contour approximation method')
  return function(at) local want = flag(o, 'return_hierarchy', at, 'find_contours') local list, up = M.find_contours(a, mode, how, true) if not want then return list end local h, last = {}, {}
    for i, p in ipairs(up) do local q = { 0, last[p] or 0, 0, p } if last[p] then h[last[p]][1] = i elseif p > 0 then h[p][3] = i end last[p], h[i] = i, q end for _, q in ipairs(h) do q.next, q.prev, q.first_child, q.parent = q[1], q[2], q[3], q[4] end return list, h end
end)
for _, name in ipairs { 'contour_area', 'min_area_rect', 'min_enclosing_circle', 'min_enclosing_triangle' } do def(name, 'c *', M[name]) end
def('arc_length', 'c *', function(c, closed) return M.arc_length(c, closed and true or false) end) def('approx_poly_dp', 'c n *', function(c, e, closed) return M.approx_poly_dp(c, e, closed and true or false) end)
def('bounding_rect', 'c', function(c) local r = M.bounding_rect(c) return { x = r.x, y = r.y, width = r.width, height = r.height } end) def('convex_hull', 'c', function(c) local h = M.convex_hull(c) for _, p in ipairs(h) do p.x, p.y = tointeger(p.x) or p.x, tointeger(p.y) or p.y end return h end)
def('fit_line', 'c S N N N', function(c, how, ...) if type(c) == 'table' and #c == 1 then return { 1.0, 0.0, c[1].x + 0.0, c[1].y + 0.0, vx = 1.0, vy = 0.0, x = c[1].x + 0.0, y = c[1].y + 0.0 } end local r = M.fit_line(c, code(how, { l1 = 1, l2 = 2, l12 = 4, fair = 5, welsch = 6, huber = 7, 1, 2, [4] = 4, [5] = 5, [6] = 6, [7] = 7 }, 'distance type'), ...) r.x0, r.y0 = nil, nil return r end)
for _, name in ipairs { 'fit_ellipse', 'fit_ellipse_direct', 'fit_ellipse_ams' } do def(name, 'c', function(c) if type(c) == 'table' and #c > 0 and #c < 5 then bad(1, name, name .. ' requires at least 5 points') end return M[name](c) end) end
for _, name in ipairs { 'moments', 'hu_moments' } do P[name] = enter(function(c, ...) if type(c) == 'table' and not c.nu20 then c = READ.c(c, 1, 1 + select('#', ...), name, true) elseif not is_mat(c) and not is_image(c) then bad(1, name, 'table expected, got ' .. got(c)) end return M[name](c) end) end
for name, n in pairs { get_affine_transform = 3, get_perspective_transform = 4 } do P[name] = enter(function(a, b, ...) for i, l in ipairs { a or false, b or false } do local ok = type(l) == 'table' and #l == n for k = 1, ok and n or 0 do if type(l[k]) ~= 'table' then ok = false end end if not ok then bad(i, name, i == 1 and 'src points' or 'dst points') end for k = 1, n do local p = l[k] if not tonumber(p.x or p[1]) or not tonumber(p.y or p[2]) then bad(3 + select('#', ...), name, 'point') end end end return M[name](a, b) end) end
for _, name in ipairs { 'transform', 'perspective_transform' } do P[name] = enter(function(p, m, ...) if type(p) == 'table' then for i = 1, #p do if type(p[i]) ~= 'table' then bad(3 + select('#', ...), name, 'point') end end end return M[name](p, M_(m, 2, name)) end) end

-- Drawing: on a copy, which is returned as what was given, matrix or picture.
local function draw(name, spec, run) def(name, spec, function(v, ...) return run(v, ...) end) end
local function on(v) return is_image(v) and v:copy() or v end
READ.v = function(v, i, n, fn) M_(v, i, fn) return v end                                          -- v: matrix or picture as it is
local function tint(v, c, i, fn) local m = is_mat(v) and v or M_(v, 1, fn) local s = shade(m, c, i, fn) if select(3, K.info(m)) >= 3 then return { r = s[3], g = s[2], b = s[1], a = s[4] } end return s end
draw('line', 'v i i i i * I', function(v, a, b, c, d, s, t) return (M.line(on(v), a, b, c, d, tint(v, s, 6, 'line'), t)) end) draw('rectangle', 'v i i i i * I', function(v, a, b, c, d, s, t) return (M.rectangle(on(v), a, b, c, d, tint(v, s, 6, 'rectangle'), t)) end)
draw('circle', 'v i i i * I', function(v, x, y, r, s, t) return (M.circle(on(v), x, y, r, tint(v, s, 5, 'circle'), t)) end)
P.polylines = enter(function(v, c, closed, s, t, ...) M_(v, 1, 'polylines') local n = select('#', ...) + (t ~= nil and 5 or 4) if type(c) ~= 'table' then bad(2, 'polylines', 'points') end if #c > 0 and type(c[1]) ~= 'table' then bad(n + 1, 'polylines', 'contour') end c = READ.c(c, 2, n, 'polylines', true) s = tint(v, s, 4, 'polylines') if #c == 0 then return on(v) end return (M.polylines(on(v), c, closed, s, t)) end)
draw('fill_poly', 'v * * S', function(v, c, s) c, s = READ.c(c, 2, count, 'fill_poly', true), tint(v, s, 3, 'fill_poly') if type(c) == 'table' and #c == 0 then return on(v) end return (M.fill_poly(on(v), c, s)) end)
draw('draw_contours', 'v * * I', function(v, c, s, t) c, s = READ.c(c, 2, count, 'draw_contours', true), tint(v, s, 3, 'draw_contours') if type(c) == 'table' and #c == 0 then return on(v) end return (M.draw_contours(on(v), c, -1, s, t)) end)
-- Widths of the letters from the blank to "~" and the height of a line, as the original answers for OpenCV's fonts.
local FONTS = { simplex = { 21, 9 }, plain = { 9, 5 }, duplex = { 21, 9 }, complex = { 21, 9 }, triplex = { 21, 9 }, complex_small = { 13, 6 }, script_simplex = { 21, 9 }, script_complex = { 21, 9 } }                   -- above and below the line; the letters: image_font.h
for i, w in ipairs { 'plain', 'duplex', 'complex', 'triplex', 'complex_small', 'script_simplex', 'script_complex' } do FONTS[i] = FONTS[w] FONTS[w][3] = i end FONTS[0] = FONTS.simplex FONTS.simplex[3] = 0 FONTS.script_complex = { 21, 9, 3 }                                                -- by its name the original draws `complex` (all widths are those)
 for _, w in ipairs { 'simplex', 'plain', 'duplex', 'complex', 'triplex', 'complex_small', 'script_simplex', 'script_complex' } do FONTS['hershey_' .. w], FONTS['font_hershey_' .. w] = FONTS[w], FONTS[w] end
def('get_text_size', 's S n I', function(text, font, scale, t)
  local f = code(font, FONTS, 'font face') or FONTS.simplex text, t = tostring(text), t or 1 local x = K.text_width(text, f[3], scale)
  return { width = even(x + t), height = even(f[1] * scale + (t + 1) // 2), baseline = even(f[2] * scale + t * 0.5) }
end)
draw('put_text', 'v s * S n * I', function(v, text, org, font, scale, s, t) XY(org, 3, 'put_text', 'org') local f = code(font, FONTS, 'font face') or FONTS.simplex return (M.put_text(on(v), tostring(text), org, f[3], scale, tint(v, s, 6, 'put_text'), t)) end)
-- (source, seed, colour[, lower, upper][, options]) -> the filled copy, { area =, rect =[, mask =] }
READ.d = function(v, i, n, fn) if type(v) == 'table' or not tonumber(v) then bad(i, fn, i == 4 and 'lo_diff' or 'up_diff') end return v end
def('flood_fill', 'm p * D? D? o', function(o, a, seed, c, lo, hi) local x, y = seed.x, seed.y c, lo, hi = shade(a, c, 3, 'flood_fill', 'new_value'), lo and shade(a, lo, 4, 'flood_fill'), hi and shade(a, hi, 5, 'flood_fill') return function(at)
  local fn, m = 'flood_fill', K.convert(a) local want, fixed, only = flag(o, 'return_mask', at, fn), flag(o, 'fixed_range', at, fn), flag(o, 'mask_only', at, fn) local r, w = K.info(m) local found = want and K.new(r, w, 1, 'uint8') or nil
  local n, l, t, u, h = K.flood(m, floor(x), floor(y), c, lo or 0, hi or 0, fixed, tonumber(o.connectivity) == 8, is_mat(o.mask) and o.mask or nil, found, only, tointeger(tonumber(o.new_mask_val) or 1)) return m, { area = n, rect = { x = l, y = t, width = u, height = h }, mask = found } end
end, 'ir')

-- ---------- methods of matrices ----------
for name in ([[absdiff adaptive_threshold add add_weighted bilateral_filter bitwise_and bitwise_not bitwise_or bitwise_xor blur calc_hist canny cart_to_polar circle clahe compare compare_hist connected_components_with_stats
  convert_scale_abs copy_make_border copy_to count_non_zero cvt_color dilate distance_transform divide draw_contours equalize_hist erode extract_channel fill_poly find_contours find_non_zero flip flood_fill gaussian_blur get_rect_sub_pix
  good_features_to_track hough_circles hough_lines_p hu_moments in_range insert_channel laplacian line magnitude match_template mean mean_std_dev median_blur min_max_loc moments morphology_ex multiply norm normalize phase
  phase_correlate polar_to_cart polylines put_text pyr_down pyr_up rectangle reduce remap repeat resize rotate scharr set_to sobel split subtract sum threshold to_image transpose warp_affine warp_perspective]]):gmatch '%S+' do methods[name] = P[name] end
for name, f in pairs { size = methods.size, shape = methods.shape, channels = methods.channels, depth = methods.depth, type = methods.type, clone = methods.clone } do local keep = P[name] def(name, 'm', function(a) return f(a) end) methods[name], P[name] = P[name], keep end
do local keep = P.astype def('astype', 'm s o', function(_, a, to) return K.convert(a, dtype(to) or fail('invalid astype target: ' .. tostring(to))) end, 'r') methods.astype, P.astype = P.astype, keep end
for name, f in pairs(P) do if type(f) == 'function' and f == M[name] and name ~= '_of' then P[name] = enter(f) end end
-- The groups the original has since 1.3.8-20261225, named after OpenCV's modules (observed 2026-12-25 with 35 calls: cv.core.add answers as cv.add does, and is a function of its own, which a message
-- names by the calling line or '?'). Not here: what it has in a group only (features2d, objdetect, video ..., eight of imgproc, the constructors of cv.mat), and so _VERSION stays the older one.
for group, names in pairs {
  core = [[absdiff add add_weighted bitwise_and bitwise_not bitwise_or bitwise_xor cart_to_polar compare convert_scale_abs copy_make_border copy_to count_non_zero divide extract_channel find_non_zero flip hconcat in_range
    insert_channel magnitude mean mean_std_dev merge min_max_loc multiply norm normalize perspective_transform phase polar_to_cart reduce repeat rotate set_to split subtract sum transform transpose vconcat]],
  imgproc = [[adaptive_threshold approx_poly_dp arc_length bilateral_filter blur bounding_rect box_points calc_hist canny circle clahe compare_hist connected_components_with_stats contour_area convex_hull create_hanning_window
    cvt_color dilate distance_transform draw_contours equalize_hist erode fill_poly find_contours fit_ellipse fit_ellipse_ams fit_ellipse_direct fit_line flood_fill gaussian_blur get_affine_transform get_perspective_transform
    get_rect_sub_pix get_rotation_matrix_2d get_structuring_element get_text_size good_features_to_track hough_circles hough_lines_p hu_moments intersect_convex_convex laplacian line match_shapes match_template median_blur
    min_area_rect min_enclosing_circle min_enclosing_triangle moments morphology_ex phase_correlate point_polygon_test polylines put_text pyr_down pyr_up rectangle remap resize rotated_rectangle_intersection scharr sobel
    threshold warp_affine warp_perspective]] } do
  local t = {} for name in names:gmatch '%S+' do local f = P[name] if f then t[name] = BODY[f] and entry(BODY[f]) or f end end P[group] = t
end
if E.feat then E.feat(E, P) end                                                                    -- the groups calib3d, features2d, objdetect: image_cv_feat.lua
if E.feat2 then E.feat2(E, P) end                                                                  -- orb, brisk, akaze, sift, flann_matcher, xfeatures2d.surf: image_cv_feat2.lua
if E.obj then E.obj(E, P) end                                                                      -- line_segment_detector, grab_cut, aruco, hog_descriptor, cascade_classifier: image_cv_obj.lua
-- A picture passes for a matrix.
function P.is(v) return is_mat(v) or is_image(v) end function P.type(v) if is_mat(v) then return 'cv.mat' end return is_image(v) and 'image_object' or nil end
-- What the original has inside its groups only (constructors of cv.mat, more of imgproc, imgcodecs, img_hash): image_cv_more.lua.
if E.more then E.more { P = P, M = M, K = K, methods = methods, is_image = is_image, image = image, gray = gray, source = OWN } end
if E.video then E.video(E, P) end                                                                  -- the groups video, videoio: image_cv_video.lua
return P
