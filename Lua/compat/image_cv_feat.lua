-- image.cv: what the original has in groups only since 1.3.8-20261225 and what of it can be computed here as the original computes it, without OpenCV:
--   cv.calib3d.find_homography, estimate_affine_2d, estimate_affine_partial_2d      (natives: image_cv_feat.c, f_robust)
--   cv.features2d.bf_matcher, simple_blob_detector                                    (f_match; the blobs from the contours of image_cv.c)
--   cv.objdetect.qr_code_detector                                                     (image_cv_qr.h)
-- Arguments, results and messages as observed on the original on 2026-12-25 (docs/ORIGINAL-20261225.md, tests/compat/observed_cv_feat.lua). The other names of these groups (orb, sift, hog ...) are
-- not here: their results come from OpenCV's own code and tables, and a name that answers something else would be worse than no name.
-- (E, P): E = the table image_cv.lua got, with F = natives of this part; P = what a script gets from require('image.cv').
local E, P = ...
local K, F, raw, is_image, image = E.K, E.F, E.raw, E.is, E.image
local type, tonumber, tostring, select, getmetatable, setmetatable, error, ipairs, pairs = type, tonumber, tostring, select, getmetatable, setmetatable, error, ipairs, pairs
local floor, sqrt, abs, tointeger = math.floor, math.sqrt, math.abs, math.tointeger
local entry, MAT = K.entry, K.methods
local function is_mat(v) return type(v) == 'userdata' and getmetatable(v) == MAT end

-- ---------- arguments ----------
-- As luaL_argerror words it: the name the function was called by (none through pcall), the line of the script; for a call with a colon the count leaves the object out.
local getinfo, OWN = debug.getinfo, debug.getinfo(1, 'S').source
local function outside() local l = 3 while true do local q = getinfo(l, 'S') if not q or q.source ~= OWN then return l end l = l + 1 end end
local function bad(i, what)
  local l = outside() - 1 local q = getinfo(l, 'n') or {} if q.namewhat == 'method' then i = i - 1 if i == 0 then error(("calling '%s' on bad self (%s)"):format(q.name, what), l + 1) end end
  error(("bad argument #%d to '%s' (%s)"):format(i, q.name or '?', what), l + 1)
end
local function fail(what) error(what, outside()) end
local function got(v, given) if v == nil then return given and 'nil' or 'no value' end local m = type(v) == 'userdata' and getmetatable(v) local n = type(m) == 'table' and m.__name return type(n) == 'string' and n or type(v) end
local function M_(v, i) if is_mat(v) then return v end if is_image(v) and image.type(v) == 'image' then return K.from_image(v) end bad(i, 'expected image_object or cv.mat') end
local function number(v, i, given) local n = type(v) ~= 'table' and tonumber(v) if not n then bad(i, 'number expected, got ' .. got(v, given)) end return n end
local function integer(v, i, given) local n = number(v, i, given) return tointeger(n) or bad(i, 'number has no integer representation') end
local function word(v, i, list, given) if type(v) ~= 'string' and type(v) ~= 'number' then bad(i, 'string expected, got ' .. got(v, given)) end v = tostring(v) if not list[v] then bad(i, ("invalid option '%s'"):format(v)) end return v end
-- { { x =, y = } | { x, y }, ... } -> { x1, y1, x2, y2, ... }; a point that is none is named as the value on the top of the stack, as the original does
local function points(v, i, given)
  if type(v) ~= 'table' then bad(i, 'table expected, got ' .. got(v, given)) end local o = {}
  for k = 1, #v do local p, x, y = v[k], nil, nil if type(p) == 'table' then x, y = tonumber(p.x), tonumber(p.y) if not x or not y then x, y = tonumber(p[1]), tonumber(p[2]) end end if not x or not y then bad(-1, 'expected point {x,y}') end o[2 * k - 1], o[2 * k] = x, y end
  return o
end
local function single(v) return (string.unpack('f', string.pack('f', v))) end                    -- a number as OpenCV keeps it in a keypoint or a point: single precision
local function matrix(rows, cols, list, kind) local m = K.new(rows, cols, 1, kind) for y = 0, rows - 1 do for x = 0, cols - 1 do K.set(m, y, x, 0, list[y * cols + x + 1]) end end return m end

-- ---------- objects ----------
-- A userdata whose metatable is its own __index and carries __name, as getmetatable shows on the original; release() takes its state away.
local STATE = setmetatable({}, { __mode = 'k' })
local function class(name, methods) local mt = { __name = name, __gc = F.gc } mt.__index = mt
  local function self(o, given) local s if o ~= nil then s = STATE[o] end if s == nil or getmetatable(o) ~= mt then bad(1, name .. ' expected, got ' .. got(o, given)) end if s == false then bad(1, 'object has been released') end return s end
  for k, f in pairs(methods) do mt[k] = entry(function(...) local n = select('#', ...) return f(self((...), n > 0), n, select(2, ...)) end) end
  mt.release = entry(function(o) if STATE[o] == nil or getmetatable(o) ~= mt then bad(1, name .. ' expected, got ' .. got(o, true)) end STATE[o] = false end)
  return function(state) local o = F.object(mt) STATE[o] = state return o end
end

-- ---------- calib3d ----------
-- (source points, target points[, { method = "ransac" | "lmeds" | "rho", threshold = 3, max_iters = 2000, confidence =, refine_iters = 10 }]) -> matrix (float64), mask (uint8, one row for each pair: 1 = agrees)
-- | nil, nil when no model is found. The points are read before the options. `rho` (OpenCV's PROSAC variant with a random generator of its own) is not computed here: find_homography refuses it.
local METHOD = { ransac = true, lmeds = true, rho = true }
local function estimator(kind, rows, confidence)
  return entry(function(...)
    local n = select('#', ...) local a, b, o = ... a = points(a, 1, n >= 1) b = points(b, 2, n >= 2) if #a ~= #b then bad(2, 'point counts differ') end
    local method, threshold, iters, conf, refine = 'ransac', 3, 2000, confidence, 10
    if o ~= nil then
      if type(o) ~= 'table' then bad(3, 'table expected, got ' .. got(o, true)) end
      if o.method ~= nil then method = word(o.method, -1, METHOD, true) end if o.threshold ~= nil then threshold = number(o.threshold, -1, true) end if o.max_iters ~= nil then iters = integer(o.max_iters, -1, true) end
      if o.confidence ~= nil then conf = number(o.confidence, -1, true) end if o.refine_iters ~= nil then refine = integer(o.refine_iters, -1, true) end
      if not (threshold > 0 and iters > 0 and conf > 0 and conf < 1 and refine >= 0) then bad(3, 'invalid robust estimation options') end
    end
    if method == 'rho' then if kind ~= 'homography' then bad(3, 'affine method must be ransac or lmeds') end fail("image.cv.calib3d.find_homography: method 'rho' is not available (use 'ransac' or 'lmeds')") end
    local model, mask = F.robust(kind, a, b, method == 'lmeds', threshold, iters < 2147483647 and iters or 2147483647, conf, refine < 2147483647 and refine or 2147483647)
    if not model then return nil, nil end return matrix(rows, 3, model, 'float64'), matrix(#mask, 1, mask, 'uint8')
  end)
end
P.calib3d = { find_homography = estimator('homography', 3, 0.995), estimate_affine_2d = estimator('affine', 2, 0.99), estimate_affine_partial_2d = estimator('partial', 2, 0.99) }

-- ---------- features2d: matching descriptors ----------
-- bf_matcher([norm = "l2" | "l1" | "hamming" | "hamming2"][, cross_check]) -> object: match(query, train) -> { { query_idx, train_idx, img_idx = 1, distance }, ... };
-- knn_match(query, train, k) -> for each row of the query the list of its k nearest; release(). Rows are counted from 1.
local NORMS = { l1 = true, l2 = true, hamming = true, hamming2 = true }
local function rows_of(found, flat) local o = {} for i, list in ipairs(found) do local r = {} for k, m in ipairs(list) do r[k] = { query_idx = i, train_idx = m[1], img_idx = 1, distance = m[2] } if flat then o[#o + 1] = r[k] end end if not flat then o[i] = r end end return o end
local matcher = class('cv.vision.matcher', {
  match = function(s, n, q, t) q = M_(q, 2) t = M_(t, 3) return rows_of((s.via or F.match)(q, t, s.norm, 1, s.cross), true) end,
  knn_match = function(s, n, q, t, k) q = M_(q, 2) t = M_(t, 3) k = integer(k, 4, n >= 4) if k <= 0 then bad(4, 'k must be positive') end return rows_of((s.via or F.match)(q, t, s.norm, k < 2147483647 and k or 2147483647, s.cross), false) end,
})
P.features2d = { bf_matcher = entry(function(...)
  local norm, cross = ... if norm == nil then norm = 'l2' else norm = word(norm, 1, NORMS, true) end
  if cross == nil then cross = false elseif type(cross) ~= 'boolean' then bad(2, 'boolean expected, got ' .. got(cross, true)) end
  return matcher { norm = norm, cross = cross }
end) }

-- ---------- features2d: blobs ----------
-- OpenCV's SimpleBlobDetector: thresholds 50, 60 ... 210; at each the outlines of the binary picture (all of them, every pixel), kept by area, inertia, convexity and the colour of the centre; centres of
-- neighbouring thresholds that lie together make one blob when at least two agree.
local BLOB = { threshold_step = 10, min_threshold = 50, max_threshold = 220, min_repeatability = 2, min_dist_between_blobs = 10, filter_by_color = true, blob_color = 0, filter_by_area = true, min_area = 25, max_area = 5000,
  filter_by_circularity = false, min_circularity = 0.8, max_circularity = math.huge, filter_by_inertia = true, min_inertia_ratio = 0.1, max_inertia_ratio = math.huge, filter_by_convexity = true, min_convexity = 0.95, max_convexity = math.huge }
-- The options the original reads (2026-12-25 by their effect, 2026-12-26 all names asked for): OpenCV's in small letters, but min_distance; there is none for the repeatability and for the upper ends of inertia and convexity.
local OPTION = { min_dist_between_blobs = 'min_distance' }
local BLOB_ORDER = { 'min_threshold', 'max_threshold', 'threshold_step', 'filter_by_area', 'min_area', 'max_area', 'filter_by_color', 'blob_color', 'min_dist_between_blobs', 'filter_by_circularity', 'min_circularity',
  'max_circularity', 'filter_by_inertia', 'min_inertia_ratio', 'filter_by_convexity', 'min_convexity' }             -- as the original reads them (2026-12-26)
local function area_of(c, n) local a, px, py = 0.0, c[n - 1], c[n] for i = 1, n, 2 do local x, y = c[i], c[i + 1] a = a + px * y - py * x px, py = x, y end return abs(a * 0.5) end
local function even(v) local f = floor(v) local d = v - f if d > 0.5 or d == 0.5 and f % 2 == 1 then return f + 1 end return f end        -- cvRound
local function centers_at(bin, p, w, h)
  local found = {}
  for _, c in ipairs((K.contours(bin, 1, false))) do repeat
    local n, m = #c, K.moments(c) local confidence = 1
    if p.filter_by_area and (m.m00 < p.min_area or m.m00 >= p.max_area) then break end
    if p.filter_by_circularity then local per = 0.0 for i = 1, n, 2 do local j = i + 2 > n and 1 or i + 2 per = per + sqrt((c[i] - c[j]) ^ 2 + (c[i + 1] - c[j + 1]) ^ 2) end local ratio = 4 * math.pi * m.m00 / (per * per) if ratio < p.min_circularity or ratio >= p.max_circularity then break end end
    if p.filter_by_inertia then
      local den, ratio = sqrt((2 * m.mu11) ^ 2 + (m.mu20 - m.mu02) ^ 2), 1
      if den > 1e-2 then local cosmin, sinmin = (m.mu20 - m.mu02) / den, 2 * m.mu11 / den local imin = 0.5 * (m.mu20 + m.mu02) - 0.5 * (m.mu20 - m.mu02) * cosmin - m.mu11 * sinmin local imax = 0.5 * (m.mu20 + m.mu02) + 0.5 * (m.mu20 - m.mu02) * cosmin + m.mu11 * sinmin ratio = imin / imax end
      if ratio < p.min_inertia_ratio or ratio >= p.max_inertia_ratio then break end confidence = ratio * ratio
    end
    if p.filter_by_convexity then local hull, flat = K.hull(c), {} for i, q in ipairs(hull) do flat[2 * i - 1], flat[2 * i] = q.x, q.y end local ha = #flat >= 2 and area_of(flat, #flat) or 0 if ha < 2.220446049250313e-16 then break end local ratio = area_of(c, n) / ha if ratio < p.min_convexity or ratio >= p.max_convexity then break end end
    if m.m00 == 0 then break end local cx, cy = m.m10 / m.m00, m.m01 / m.m00
    if p.filter_by_color then local x, y = even(cx), even(cy) if x < 0 or y < 0 or x >= w or y >= h or K.get(bin, y, x) ~= p.blob_color then break end end
    local d = {} for i = 1, n, 2 do d[#d + 1] = sqrt((cx - c[i]) ^ 2 + (cy - c[i + 1]) ^ 2) end table.sort(d)
    found[#found + 1] = { x = cx, y = cy, radius = (d[(#d - 1) // 2 + 1] + d[#d // 2 + 1]) / 2, confidence = confidence }
  until true end
  return found
end
local function blobs(g, p)
  local h, w = K.info(g) local groups, t = {}, p.min_threshold
  while t < p.max_threshold do
    local fresh = {}
    for _, c in ipairs(centers_at(K.threshold(g, t, 255, 'binary'), p, w, h)) do
      local new = true
      for _, grp in ipairs(groups) do local mid = grp[#grp // 2 + 1] local dist = sqrt((mid.x - c.x) ^ 2 + (mid.y - c.y) ^ 2)
        new = dist >= p.min_dist_between_blobs and dist >= mid.radius and dist >= c.radius
        if not new then local k = #grp + 1 while k > 1 and c.radius < grp[k - 1].radius do grp[k] = grp[k - 1] k = k - 1 end grp[k] = c break end
      end
      if new then fresh[#fresh + 1] = { c } end
    end
    for _, grp in ipairs(fresh) do groups[#groups + 1] = grp end t = t + p.threshold_step
  end
  local out = {}
  for _, grp in ipairs(groups) do if #grp >= p.min_repeatability then
    local sx, sy, norm = 0.0, 0.0, 0.0 for _, c in ipairs(grp) do sx, sy, norm = sx + c.confidence * c.x, sy + c.confidence * c.y, norm + c.confidence end norm = 1 / norm
    out[#out + 1] = { x = single(sx * norm), y = single(sy * norm), size = single(single(grp[#grp // 2 + 1].radius) * 2), angle = -1.0, response = 0.0, octave = 0, class_id = -1 }
  end end
  return out
end
local function gray8(m) local _, _, c = K.info(m) if c == 3 or c == 4 then m = raw.cvt_color(m, c == 4 and 'bgra2gray' or 'bgr2gray') end local _, _, n, d = K.info(m) return m, d == 'uint8' and n == 1 end
local detector = class('cv.vision.detector', {
  detect = function(s, n, v, mask)
    local g, fits = gray8(M_(v, 2)) if not fits then bad(2, 'unsupported image depth for this operation') end local h, w = K.info(g)
    if mask ~= nil then local m = M_(mask, 3) local mh, mw, mc, md = K.info(m) if not is_mat(mask) or mh ~= h or mw ~= w or mc ~= 1 or md ~= 'uint8' then bad(3, 'expected matching uint8 mask') end mask = m end
    local found = blobs(g, s) if not mask then return found end
    local kept = {} for _, k in ipairs(found) do if K.get(mask, floor(k.y + 0.5), floor(k.x + 0.5)) ~= 0 then kept[#kept + 1] = k end end return kept
  end,
})
P.features2d.simple_blob_detector = entry(function(...)
  local o = ... if o ~= nil and type(o) ~= 'table' then bad(1, 'table expected, got ' .. got(o, true)) end
  local p = {} for k, v in pairs(BLOB) do p[k] = v end
  if o then for i = 1, #BLOB_ORDER do local k = BLOB_ORDER[i] local default, v = BLOB[k], o[OPTION[k] or k] if v ~= nil then
    if type(default) == 'boolean' then if type(v) ~= 'boolean' then bad(-1, 'boolean expected, got ' .. got(v, true)) end p[k] = v elseif k == 'blob_color' then p[k] = integer(v, -1, true) else p[k] = number(v, -1, true) end
  end end end
  if not (p.threshold_step > 0 and p.min_threshold < p.max_threshold) then bad(1, 'invalid blob thresholds') end
  return detector(p)
end)

-- ---------- objdetect: QR codes ----------
-- qr_code_detector() -> object: detect(picture) -> the four corners { { x =, y = }, ... } from the top left clockwise, or {}; decode(picture, corners) -> text, the cells as a matrix (0 dark, 255 light) | nil, nil;
-- detect_and_decode(picture) -> text | nil, corners, cells | nil; release().
local function corners(list) local o = {} for i = 1, 4 do o[i] = { x = single(list[2 * i - 1]), y = single(list[2 * i]) } end return o end
local function read_at(g, c) local text, size, cells = F.qr(g, c) if not text then return nil, nil end local m = K.new(size, size, 1, 'uint8') for i = 1, size * size do K.set(m, (i - 1) // size, (i - 1) % size, 0, cells:byte(i)) end return text, m end
local function qr_gray(v) local g, fits = gray8(M_(v, 2)) if not fits then bad(2, 'unsupported image depth for this operation') end return g end
local qr = class('cv.vision.qr', {
  detect = function(s, n, v) local c = F.qr(qr_gray(v)) if not c then return {} end return corners(c) end,
  decode = function(s, n, v, c) local g = qr_gray(v) c = points(c, 3, n >= 3) if #c ~= 8 then bad(3, 'QR decoding needs four corners') end return read_at(g, c) end,
  detect_and_decode = function(s, n, v) local g = qr_gray(v) local c = F.qr(g) if not c then return nil, {}, nil end local text, m = read_at(g, c) return text, corners(c), m end,
})
P.objdetect = { qr_code_detector = entry(function() return qr {} end) }
-- for image_cv_feat2.lua (orb, brisk, akaze, sift, surf, flann_matcher): the objects are made the same way, and a flann matcher is a cv.vision.matcher
E.share = { class = class, matcher = matcher, source = OWN }
