-- image.cv: the feature detectors of the groups features2d and xfeatures2d the original has since 1.3.8-20261225 (natives: image_cv_feat2.c, ports of OpenCV 3.4.20's algorithms):
--   cv.features2d.orb([options]) -> object "cv.vision.feature": detect(picture[, mask]) -> keypoints; compute(picture, keypoints) -> keypoints, descriptors;
--   detect_and_compute(picture[, mask]) -> keypoints, descriptors; release(). A keypoint: { x, y, size, angle, response, octave, class_id }; descriptors: one row for each keypoint.
-- Arguments, results and messages as observed on the original on 2026-12-26 (docs/ORIGINAL-20261225.md, tests/compat/observed_cv_feat2.lua).
-- (E, P): as image_cv_feat.lua, which shares its objects through E.share.
local E, P = ...
local K, F, raw, is_image, image, share = E.K, E.F2, E.raw, E.is, E.image, E.share
local type, tonumber, tostring, select, getmetatable, error, pairs = type, tonumber, tostring, select, getmetatable, error, pairs
local tointeger = math.tointeger
local entry, MAT = K.entry, K.methods
local function is_mat(v) return type(v) == 'userdata' and getmetatable(v) == MAT end

-- ---------- arguments (as image_cv_feat.lua words them; the frames of both files are skipped to find the script's line) ----------
local getinfo, OWN, THEIRS = debug.getinfo, debug.getinfo(1, 'S').source, share.source
local function outside() local l = 3 while true do local q = getinfo(l, 'S') if not q or (q.source ~= OWN and q.source ~= THEIRS) then return l end l = l + 1 end end
local function bad(i, what)
  local l = outside() - 1 local q = getinfo(l, 'n') or {} if q.namewhat == 'method' then i = i - 1 if i == 0 then error(("calling '%s' on bad self (%s)"):format(q.name, what), l + 1) end end
  error(("bad argument #%d to '%s' (%s)"):format(i, q.name or '?', what), l + 1)
end
local function got(v, given) if v == nil then return given and 'nil' or 'no value' end local m = type(v) == 'userdata' and getmetatable(v) local n = type(m) == 'table' and m.__name return type(n) == 'string' and n or type(v) end
local function M_(v, i) if is_mat(v) then return v end if is_image(v) and image.type(v) == 'image' then return K.from_image(v) end bad(i, 'expected image_object or cv.mat') end
local function number(v, i, given) local n = type(v) ~= 'table' and tonumber(v) if not n then bad(i, 'number expected, got ' .. got(v, given)) end return n end
local function integer(v, i, given) local n = number(v, i, given) return tointeger(n) or bad(i, 'number has no integer representation') end
local function int32(v) if v > 2147483647 then return 2147483647 elseif v < -2147483648 then return -2147483648 end return v end
local function gray8(v, i) local m = M_(v, i) local _, _, c = K.info(m) if c == 3 or c == 4 then m = raw.cvt_color(m, c == 4 and 'bgra2gray' or 'bgr2gray') end local _, _, n, d = K.info(m) if d ~= 'uint8' or n ~= 1 then bad(i, 'unsupported image depth for this operation') end return m end
local function mask_of(v, i, g) if v == nil then return nil end local m = M_(v, i) local h, w = K.info(g) local mh, mw, mc, md = K.info(m) if not is_mat(v) or mh ~= h or mw ~= w or mc ~= 1 or md ~= 'uint8' then bad(i, 'expected matching uint8 mask') end return m end
-- options: { name = { default, 'integer' | 'number' | 'boolean' } }; order: the names in the order in which they are read (it decides which of two wrong values is named)
local function options(o, spec, order)
  if o ~= nil and type(o) ~= 'table' then bad(1, 'table expected, got ' .. got(o, true)) end
  local p = {} for k, s in pairs(spec) do p[k] = s[1] end
  if not order then order = {} for k in pairs(spec) do order[#order + 1] = k end end
  if o then for i = 1, #order do local k = order[i] local s, v = spec[k], o[k] if v ~= nil then
    if s[2] == 'boolean' then if type(v) ~= 'boolean' then bad(-1, 'boolean expected, got ' .. got(v, true)) end p[k] = v elseif s[2] == 'integer' then p[k] = int32(integer(v, -1, true)) else p[k] = number(v, -1, true) end
  end end end
  return p
end
-- keypoints of a script ({ x =, y = } or { x, y }; the rest is cv::KeyPoint's defaults) -> flat; from the natives -> tables
local function optional(read, v, default) if v == nil then return default end return read(v, -1, true) end
local function flat(list, i, given)
  if type(list) ~= 'table' then bad(i, 'table expected, got ' .. got(list, given)) end local o, n = {}, 0
  for j = 1, #list do local p = list[j] if type(p) ~= 'table' then bad(-1, 'table expected, got ' .. got(p, true)) end
    local x, y = tonumber(p.x), tonumber(p.y) if not x or not y then x, y = tonumber(p[1]), tonumber(p[2]) end if not x or not y then bad(-1, 'keypoint') end
    o[n + 1], o[n + 2], o[n + 3], o[n + 4], o[n + 5], o[n + 6], o[n + 7] = x, y, optional(number, p.size, 1), optional(number, p.angle, -1), optional(number, p.response, 0), int32(optional(integer, p.octave, 0)), int32(optional(integer, p.class_id, -1)) n = n + 7
  end
  return o
end
local function points(f) local o = {} for i = 1, #f // 7 do local b = (i - 1) * 7 o[i] = { x = f[b + 1], y = f[b + 2], size = f[b + 3], angle = f[b + 4], response = f[b + 5], octave = f[b + 6], class_id = f[b + 7] } end return o end
local function rows(bytes, n, width, kind) if is_mat(bytes) then return bytes end if not bytes or n == 0 then return F.empty(kind, kind == 'float32' and width or 0) end      -- ORB releases the matrix, SIFT gives one of 0 rows, 128 columns (both seen)
  local m = K.new(n, width, 1, kind) F.put(m, bytes) return m end

-- ---------- the objects ----------
-- s.run(gray, mask | nil, keypoints | nil, descriptors wanted) -> flat keypoints, bytes | nil; s.width, s.kind: of a descriptor
local feature = share.class('cv.vision.feature', {
  detect = function(s, n, v, mask) local g = gray8(v, 2) return points((s.run(g, mask_of(mask, 3, g), nil, false))) end,
  compute = function(s, n, v, list) local g = gray8(v, 2) local f, d = s.run(g, nil, flat(list, 3, n >= 3), true) return points(f), rows(d, #f // 7, s.width, s.kind) end,
  detect_and_compute = function(s, n, v, mask) local g = gray8(v, 2) local f, d = s.run(g, mask_of(mask, 3, g), nil, true) return points(f), rows(d, #f // 7, s.width, s.kind) end,
})
local f2 = P.features2d
-- flann_matcher(["kdtree" | "lsh"]) -> a cv.vision.matcher as bf_matcher gives (match, knn_match, release). "kdtree": rows of float32, Euclidean distance; "lsh": rows of uint8, differing bits.
local FLANN = { kdtree = true, lsh = true }
f2.flann_matcher = entry(function(...)
  local kind = ... if kind == nil then kind = 'kdtree' else if type(kind) ~= 'string' and type(kind) ~= 'number' then bad(1, 'string expected, got ' .. got(kind, true)) end kind = tostring(kind) if not FLANN[kind] then bad(1, ("invalid option '%s'"):format(kind)) end end
  local lsh = kind == 'lsh' return share.matcher { norm = 'l2', cross = false, via = function(q, t, _, k)
    local _, qw, qc, qd = K.info(q) local _, tw, tc, td = K.info(t) if qw ~= tw or qc ~= tc or qd ~= td then bad(3, 'descriptor types and widths must match') end
    return F.nearest(q, t, k, lsh) end }
end)
-- SIFT (image_cv_sift.h). Options the original reads (seen 2026-12-26): max_features (0 = all), octave_layers (3), contrast_threshold (0.04), edge_threshold (10), sigma (1.6): the arguments of
-- SIFT::create with its defaults. octave_layers outside 1 ... 250 is refused here: a limit of our own against
-- running out of memory (not asked on the original, where senseless values of a constructor may end the program).
local SIFT = { max_features = { 0, 'integer' }, octave_layers = { 3, 'integer' }, contrast_threshold = { 0.04, 'number' }, edge_threshold = { 10, 'number' }, sigma = { 1.6, 'number' } }
f2.sift = entry(function(...)
  local p = options((...), SIFT) if p.octave_layers < 1 or p.octave_layers > 250 then bad(-1, 'octave_layers out of range') end
  return feature { width = 128, kind = 'float32', run = function(g, mask, list, want) return F.sift(g, mask, list, want, p.max_features, p.octave_layers, p.contrast_threshold, p.edge_threshold, p.sigma) end }
end)
-- ORB. Options the original reads: max_features (500), scale_factor (1.2), levels (8), fast_threshold (20); the rest is the library's default.
local ORB = { max_features = { 500, 'integer' }, scale_factor = { 1.2, 'number' }, levels = { 8, 'integer' }, fast_threshold = { 20, 'integer' } }
local ORB_ORDER = { 'max_features', 'levels', 'scale_factor', 'fast_threshold' }
f2.orb = entry(function(...)
  local p = options((...), ORB, ORB_ORDER) if p.max_features < 1 or p.levels < 1 or not (p.scale_factor > 1) or p.fast_threshold < 0 then bad(1, 'invalid ORB options') end
  return feature { width = 32, kind = 'uint8', run = function(g, mask, list, want) return F.orb(g, mask, list, want, p.max_features, p.scale_factor, p.levels, p.fast_threshold & 255) end }                  -- the threshold is a byte in the original: 300 answers as 44
end)
-- BRISK. Options: thresh (30), octaves (3), pattern_scale (1.0): the parameters of the library's BRISK::create, named in the style of orb's options. NOT verified against the original (its option
-- names for brisk were never observed).
local BRISK = { thresh = { 30, 'integer' }, octaves = { 3, 'integer' }, pattern_scale = { 1.0, 'number' } }
f2.brisk = entry(function(...)
  local p = options((...), BRISK)
  return feature { width = F.brisk_width(p.pattern_scale), kind = 'uint8', run = function(g, mask, list, want) return F.brisk(g, mask, list, want, p.thresh, p.octaves, p.pattern_scale) end }
end)
-- AKAZE (image_cv_akaze.h). Options the original reads (asked one name at a time, 2026-12-26): threshold (0.001), octaves (4), octave_layers (4). NOT read there: descriptor_size, descriptor_channels,
-- descriptor_type, diffusivity (and descriptor_bits, descriptor_kind, descriptor, max_features), so the descriptor is always MLDB with 3 channels, 486 bits in 61 uint8 columns, diffusivity PM g2.
local AKAZE = { threshold = { 0.001, 'number' }, octaves = { 4, 'integer' }, octave_layers = { 4, 'integer' } }
f2.akaze = entry(function(...)
  local p = options((...), AKAZE)
  return feature { width = 61, kind = 'uint8', run = function(g, mask, list, want) local f, d = F.akaze(g, mask, list, want, p.threshold, p.octaves, p.octave_layers, 0, 3, 5, 1) return f, d end }
end)
-- SURF (image_cv_surf.h; patent note there). Options the original reads, in this order (2026-12-26): octaves (4), octave_layers (3), hessian_threshold (100), extended (false: 64 numbers, true: 128),
-- upright (false; true: no direction is looked for, angle 270): the arguments of SURF::create with its defaults.
local SURF = { octaves = { 4, 'integer' }, octave_layers = { 3, 'integer' }, hessian_threshold = { 100, 'number' }, extended = { false, 'boolean' }, upright = { false, 'boolean' } }
local SURF_ORDER = { 'octaves', 'octave_layers', 'hessian_threshold', 'extended', 'upright' }
P.xfeatures2d = P.xfeatures2d or {}
P.xfeatures2d.surf = entry(function(...)
  local p = options((...), SURF, SURF_ORDER)
  return feature { width = p.extended and 128 or 64, kind = 'float32', run = function(g, mask, list, want)
    local f, d, found = F.surf(g, mask, list, want, p.hessian_threshold, p.octaves, p.octave_layers, p.extended, p.upright)
    return f, d or want and F.empty(found > 0 and 'float32' or 'uint8') end }
end)
