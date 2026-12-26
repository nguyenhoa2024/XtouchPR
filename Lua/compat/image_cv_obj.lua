-- image.cv: what the original has since 1.3.8-20261225 and is computed here with OpenCV 3.4.20's own steps (natives: image_cv_obj.c, O):
--   cv.imgproc.line_segment_detector, cv.imgproc.grab_cut, cv.aruco.detect_markers, cv.objdetect.hog_descriptor, cv.objdetect.cascade_classifier
-- Arguments, results and messages as far as the original showed them on 2026-12-25 (docs/ORIGINAL-20261225.md); the numbers are compared with the real library on the PC (tests/cvobj/).
-- (E, P): E = the table image_cv.lua got, with O = natives of this part; P = what a script gets from require('image.cv').
local E, P = ...
local K, O, raw, is_image, image = E.K, E.O, E.raw, E.is, E.image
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
local function got(v, given) if v == nil then return given and 'nil' or 'no value' end local m = type(v) == 'userdata' and getmetatable(v) local n = type(m) == 'table' and m.__name return type(n) == 'string' and n or type(v) end
local function M_(v, i) if is_mat(v) then return v end if is_image(v) and image.type(v) == 'image' then return K.from_image(v) end bad(i, 'expected image_object or cv.mat') end
local function number(v, i, given) local n = type(v) ~= 'table' and tonumber(v) if not n then bad(i, 'number expected, got ' .. got(v, given)) end return n end
local function integer(v, i, given) local n = number(v, i, given) return tointeger(n) or bad(i, 'number has no integer representation') end
local function text(v, i, given) if type(v) ~= 'string' and type(v) ~= 'number' then bad(i, 'string expected, got ' .. got(v, given)) end return tostring(v) end
local function single(v) return (string.unpack('f', string.pack('f', v))) end
-- bytes of one channel: a colour picture becomes its brightness as cv.cvt_color makes it
local function gray8(m) local _, _, c = K.info(m) if c == 3 or c == 4 then m = raw.cvt_color(m, c == 4 and 'bgra2gray' or 'bgr2gray') end local _, _, n, d = K.info(m) return m, d == 'uint8' and n == 1 end

-- ---------- objects ----------
-- A userdata whose metatable is its own __index and carries __name, as getmetatable shows on the original; release() takes its state away.
local STATE = setmetatable({}, { __mode = 'k' })
local function class(name, methods) local mt = { __name = name, __gc = E.F.gc } mt.__index = mt
  local function self(o) local s = STATE[o] if s == nil or getmetatable(o) ~= mt then bad(1, name .. ' expected, got ' .. got(o, true)) end if s == false then bad(1, 'object has been released') end return s end
  for k, f in pairs(methods) do mt[k] = entry(function(o, ...) return f(self(o), select('#', ...) + 1, ...) end) end
  mt.release = entry(function(o) if STATE[o] == nil or getmetatable(o) ~= mt then bad(1, name .. ' expected, got ' .. got(o, true)) end STATE[o] = false end)
  return function(state) local o = E.F.object(mt) STATE[o] = state return o end
end

local CV = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/'
-- ---------- imgproc: line segments ----------
-- line_segment_detector(picture[, { refine = 1, scale = 0.8 }]) -> { { x1 =, y1 =, x2 =, y2 = }, ... }: cv::LineSegmentDetector. refine: 0 none, 1 standard, 2 advanced (whole numbers; others are taken).
-- These two names are all the original reads (2026-12-26).
local function option(o, k, whole, default) local v = o[k] if v == nil then return default end return (whole and integer or number)(v, -1, true) end
P.imgproc.line_segment_detector = entry(function(...)
  local n = select('#', ...) local v, o = ... local g, fits = gray8(M_(v, 1)) if o ~= nil and type(o) ~= 'table' then bad(2, 'table expected, got ' .. got(o, true)) end
  if not fits then bad(1, 'unsupported image depth for this operation') end
  local refine, scale = 1, 0.8 if o then refine = option(o, 'refine', true, 1) scale = option(o, 'scale', false, 0.8) end
  if not (scale > 0) then error(CV .. 'imgproc/src/lsd.cpp:417: error: (-215:Assertion failed) _scale > 0 && _sigma_scale > 0 && _quant >= 0 && _ang_th > 0 && _ang_th < 180 && _density_th >= 0 && _density_th < 1 && _n_bins > 0 in function \'LineSegmentDetectorImpl\'\n', 0) end
  local list, out = O.lsd(g, scale, refine), {} for i = 1, #list // 4 do out[i] = { x1 = list[4 * i - 3], y1 = list[4 * i - 2], x2 = list[4 * i - 1], y2 = list[4 * i] } end return out
end)

-- ---------- imgproc: grab_cut ----------
-- grab_cut(picture, rectangle | mask[, rounds = 5 | { iterations = 5, mode =, background_model =, foreground_model = }]) -> mask (uint8: 0 background, 1 foreground, 2 probably background,
-- 3 probably foreground), background model, foreground model (1 x 65 float64; new ones, those that were given stay as they are).
-- rectangle: { x =, y =, width =, height = } or { x, y, width, height }; a mask (uint8, the picture's size, values 0 to 3) starts the search instead. mode: 0 rectangle, 1 mask, 2 go on with the two
-- models, 3 go on without changing them; without it 0, 1, or 2 when the models are given. The models start from k-means with the library's random numbers, which a script draws from one sequence
-- (the original's sequence goes on from script to script: only the very first call of its process has the numbers of ours).
P.imgproc.grab_cut = entry(function(...)
  local n = select('#', ...) local v, r, o = ... local m = M_(v, 1) local h, w, c, d = K.info(m)
  if d == 'uint8' and c == 4 then m = raw.cvt_color(m, 'bgra2bgr') c = 3 end
  local rounds, mode, back, front, mask, x, y, rw, rh = 5
  if type(r) == 'table' then local function side(k, i) local q = r[k] if q == nil then q = r[i] end q = number(q, -1, true) local f = floor(q) local d = q - f return tointeger(d > 0.5 and f + 1 or d == 0.5 and f + f % 2 or f) or -1 end      -- cvRound
     x = side('x', 1) y = side('y', 2) rw = side('width', 3) rh = side('height', 4)
    if not (x >= 0 and y >= 0 and rw > 0 and rh > 0 and x + rw <= w and y + rh <= h) then bad(2, 'invalid rectangle') end else mask = M_(r, 2) end
  if type(o) == 'table' then
    rounds = option(o, 'iterations', true, 5) back, front = o.background_model, o.foreground_model mode = option(o, 'mode', true)
    if (back == nil) ~= (front == nil) then bad(3, 'pass background_model and foreground_model together') end
  elseif o ~= nil then rounds = integer(o, 3, true) end
  if mode == nil then mode = back ~= nil and 2 or mask and 1 or 0 end
  if mode < 0 or mode > 3 then bad(3, 'invalid GrabCut mode') end
  if (mode >= 2) ~= (back ~= nil) then bad(3, 'evaluation requires both models and initialization takes neither') end
  if (mode == 0) == (mask ~= nil) then bad(2, 'pass a rectangle for init_with_rect and a mask for other modes') end
  if rounds < (mode >= 2 and 1 or 0) then bad(3, 'iterations must be positive for evaluation or non-negative for initialization') end
  if rounds > 2147483647 then rounds = 2147483647 end
  if back ~= nil then back, front = M_(back, 3), M_(front, 3) end
  if mask then local _, _, mc, md = K.info(mask) if mc ~= 1 or md ~= 'uint8' then bad(2, 'mask must have CV_8UC1 type') end end
  if d ~= 'uint8' or c ~= 3 then bad(1, 'image must have CV_8UC3 type') end
  if mask then return O.grabcut(m, mask, 0, 0, 0, 0, rounds, mode, back, front) end
  return O.grabcut(m, false, x, y, rw, rh, rounds)
end)

-- ---------- aruco ----------
-- detect_markers(picture[, dictionary = '4x4_50' | its number in OpenCV's list, 0 to 20]) -> { { id =, corners = { 4 x { x =, y = } } }, ... }, { rejected squares: 4 x { x =, y = } each }: cv::aruco::detectMarkers with the default
-- DetectorParameters (windows 3, 13, 23 of the adaptive threshold with constant 7, no corner refinement). The corners start at the marker's own top left and go clockwise.
local DICT, NUMBERED = {}, {} for name in ([[4x4_50 4x4_100 4x4_250 4x4_1000 5x5_50 5x5_100 5x5_250 5x5_1000 6x6_50 6x6_100 6x6_250 6x6_1000 7x7_50 7x7_100 7x7_250 7x7_1000 aruco_original apriltag_16h5 apriltag_25h9 apriltag_36h10 apriltag_36h11]]):gmatch('%S+') do DICT[name] = true NUMBERED[#NUMBERED + 1] = name end
-- cv::isContourConvex of whole points: every turn to the same side and none straight
local function convex(p, n) local px, py, cx, cy = p[2 * n - 3], p[2 * n - 2], p[2 * n - 1], p[2 * n] local dx0, dy0, way = cx - px, cy - py, 0
  for i = 1, n do px, py, cx, cy = cx, cy, p[2 * i - 1], p[2 * i] local dx, dy = cx - px, cy - py local a, b = dx * dy0, dy * dx0 way = way | (b > a and 1 or b < a and 2 or 3) if way == 3 then return false end dx0, dy0 = dx, dy end
  return true
end
local function squares(g, w, h, found, sizes)
  local most, least, top = floor(4 * (w > h and w or h)), floor(0.03 * (w > h and w or h)), (w > h and w or h) ^ 2
  for win = 3, 23, 10 do
    for _, c in ipairs((K.contours(raw.adaptive_threshold(g, 255, 'mean', 'binary_inv', win, 7), 1, false))) do repeat
      local n = #c // 2 if n < least or n > most then break end
      local keep = K.approx(c, n * 0.03, true) if #keep ~= 4 then break end
      local q = {} for i, k in ipairs(keep) do q[2 * i - 1], q[2 * i] = c[2 * k - 1], c[2 * k] end if not convex(q, 4) then break end
      local short = top for i = 0, 3 do local j = (i + 1) % 4 local d = (q[2 * i + 1] - q[2 * j + 1]) ^ 2 + (q[2 * i + 2] - q[2 * j + 2]) ^ 2 if d < short then short = d end end
      if short < (n * 0.05) ^ 2 then break end
      local near = false for i = 0, 3 do local x, y = q[2 * i + 1], q[2 * i + 2] if x < 3 or y < 3 or x > w - 1 - 3 or y > h - 1 - 3 then near = true end end if near then break end
      if (q[3] - q[1]) * (q[6] - q[2]) - (q[4] - q[2]) * (q[5] - q[1]) < 0 then q[3], q[4], q[7], q[8] = q[7], q[8], q[3], q[4] end           -- clockwise
      found[#found + 1], sizes[#sizes + 1] = q, n
    until true end
  end
end
-- squares that lie on one another (the mean square distance of their corners below 5 % of the shorter outline, at any of the four starts) make a group; the one with the longest outline stays
local function largest(found, sizes)
  local group, groups = {}, {}
  for i = 1, #found do
    local alone = true
    for j = i + 1, #found do
      local limit = (sizes[i] < sizes[j] and sizes[i] or sizes[j]) * 0.05 local a, b = found[i], found[j]
      for fc = 0, 3 do
        local d = 0 for c = 0, 3 do local m = (c + fc) % 4 d = d + (a[2 * m + 1] - b[2 * c + 1]) * (a[2 * m + 1] - b[2 * c + 1]) + (a[2 * m + 2] - b[2 * c + 2]) * (a[2 * m + 2] - b[2 * c + 2]) end d = d / 4
        if d < limit * limit then
          alone = false
          if not group[i] and not group[j] then groups[#groups + 1] = { i, j } group[i], group[j] = #groups, #groups
          elseif group[i] and not group[j] then group[j] = group[i] local t = groups[group[i]] t[#t + 1] = j
          elseif group[j] and not group[i] then group[i] = group[j] local t = groups[group[j]] t[#t + 1] = i end
        end
      end
    end
    if alone and not group[i] then groups[#groups + 1] = { i, i } group[i] = #groups end
  end
  local out = {}
  for _, t in ipairs(groups) do local big for k = 2, #t do if not big or sizes[t[k]] >= sizes[big] then big = t[k] end end out[#out + 1] = found[big] end
  return out
end
local function quad(q) local o = {} for i = 1, 4 do o[i] = { x = single(q[2 * i - 1]), y = single(q[2 * i]) } end return o end
P.aruco = { detect_markers = entry(function(...)
  local n = select('#', ...) local v, name = ... local m = M_(v, 1)
  if name == nil then name = '4x4_50' elseif math.type(name) == 'integer' then name = NUMBERED[name + 1] or bad(2, 'unknown dictionary') else if type(name) ~= 'string' and type(name) ~= 'number' then bad(2, 'string expected, got ' .. got(name, true)) end name = tostring(name) if not DICT[name] then bad(2, ("invalid option '%s'"):format(name)) end end
  local g, fits = gray8(m) if not fits then bad(1, 'unsupported image depth for this operation') end
  local h, w = K.info(g) local found, sizes = {}, {} squares(g, w, h, found, sizes)
  local markers, rejected = {}, {}
  for _, q in ipairs(largest(found, sizes)) do
    local id, turn = O.aruco_id(g, q, name)
    if id then local r = {} for i = 0, 3 do local k = (i + 4 - turn) % 4 r[2 * i + 1], r[2 * i + 2] = q[2 * k + 1], q[2 * k + 2] end markers[#markers + 1] = { id = id, corners = quad(r) } else rejected[#rejected + 1] = quad(q) end
  end
  return markers, rejected
end) }

-- ---------- objdetect: cascades ----------
-- cascade_classifier(path) -> object | nil, "could not load cascade: <path>" (no such file) or the library's sentence (a file without a cascade). The file is a cascade as OpenCV's traincascade writes it (XML, <stageType>BOOST</stageType>, <featureType>HAAR or LBP);
-- a file in the old layout of haartraining is read too and runs as the library runs it (the window is scaled, not the picture). detect_multi_scale(picture[, options]) -> { { x =, y =, width =, height = }, ... }: scale factor 1.1, at least 3 neighbours, any size
-- (cv::CascadeClassifier::detectMultiScale's defaults); options scale_factor (number), min_neighbors, min_width, min_height, max_width, max_height (integers). The four numbers of a box are floats. release().
local spack = string.pack
-- the elements of an XML text as { name =, attr = what follows the name in the tag, text =, [1..n] = children }; no entities: the files hold numbers and a few words
local function xml_tree(s)
  local root, stack, at = { name = '' }, {}, 1 local top = root
  while true do
    local a, b, close, name, rest = s:find('<(/?)([%w_:.%-]+)([^>]*)>', at) if not a then break end
    local between = s:sub(at, a - 1) if between:find('%S') then top.text = (top.text or '') .. between end at = b + 1
    if close == '/' then if top.name ~= name or #stack == 0 then return nil end top = stack[#stack] stack[#stack] = nil
    elseif rest:sub(-1) == '/' then top[#top + 1] = { name = name, attr = rest }
    else local node = { name = name, attr = rest } top[#top + 1] = node stack[#stack + 1] = top top = node end
  end
  if #stack ~= 0 then return nil end return root
end
local function child(node, name) if node then for _, c in ipairs(node) do if c.name == name then return c end end end end
local function numbers_of(node) local o = {} if node and node.text then for w in node.text:gmatch('%S+') do local v = tonumber(w) if not v then return nil end o[#o + 1] = v end end return o end
local function whole(v) if not v then return nil end local r = floor(v + 0.5) if r - v == 0.5 and r % 2 == 1 then r = r - 1 end return tointeger(r) end       -- a number read as an int: to the nearest, the half to the even one
local function int32(v) return v and v >= -2147483648 and v <= 2147483647 and v or nil end
-- A cascade in the old layout of haartraining (<... type_id="opencv-haar-classifier">: size, stages of trees of nodes with a feature, a threshold and left/right values or nodes), with the checks
-- of the library's reader (icvReadHaarClassifier: whole numbers and real numbers are told apart by how they are written) and of its first use (every rectangle inside the window).
local mtype = math.type
local function old_cascade_of(root)
  local function fail(line, text, ...) return nil, ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/haar.cpp:%d: error: (-2:Unspecified error) %s in function 'icvReadHaarClassifier'\n"):format(line, text:format(...)) end
  local function one(node, name, kind) local c = child(node, name) local t = c and #c == 0 and numbers_of(c) if not t or #t ~= 1 or mtype(t[1]) ~= kind then return nil end return t[1] end
  local list = child(root, 'stages') if not list or #list == 0 then return fail(1624, 'Invalid stages node') end
  local size = numbers_of(child(root, 'size')) if not size or #size ~= 2 then return fail(1632, 'size node is not a valid sequence.') end
  if mtype(size[1]) ~= 'integer' or size[1] <= 0 or size[1] > 1000000 then return fail(1635, 'Invalid size node: width must be positive integer') end
  if mtype(size[2]) ~= 'integer' or size[2] <= 0 or size[2] > 1000000 then return fail(1639, 'Invalid size node: height must be positive integer') end
  local W, H, stages, trees, nodes, alphas, n = size[1], size[2], {}, {}, {}, {}, #list
  for i, st in ipairs(list) do
    local si = i - 1 if #st == 0 then return fail(1653, 'Invalid stage %d', si) end
    local tl = child(st, 'trees') if not tl or #tl == 0 then return fail(1661, 'Trees node is not a valid sequence. (stage %d)', si) end
    for j, tree in ipairs(tl) do
      local ti, count, last = j - 1, #tree, 0 if count == 0 then return fail(1687, 'Tree node is not a valid sequence. (stage %d, tree %d)', si, ti) end trees[#trees + 1] = spack('<i4', count)
      for k0, node in ipairs(tree) do
        local k = k0 - 1 if #node == 0 then return fail(1715, 'Tree node %d is not a valid map. (stage %d, tree %d)', k, si, ti) end
        local feature = child(node, 'feature') if not feature or #feature == 0 then return fail(1722, 'Feature node is not a valid map. (stage %d, tree %d, node %d)', si, ti, k) end
        local rects, parts, rs = child(feature, 'rects'), {}, {} if not rects or #rects < 1 or #rects > 3 then return fail(1731, 'Rects node is not a valid sequence. (stage %d, tree %d, node %d)', si, ti, k) end
        for l = 1, 3 do local x, y, w, h, weight = 0, 0, 0, 0, 0.0
          if rects[l] then local r = numbers_of(rects[l]) if not r or #r ~= 5 then return fail(1744, 'Rect %d is not a valid sequence. (stage %d, tree %d, node %d)', l - 1, si, ti, k) end x, y, w, h, weight = r[1], r[2], r[3], r[4], r[5]
            if mtype(x) ~= 'integer' or x < 0 then return fail(1752, 'x coordinate must be non-negative integer. (stage %d, tree %d, node %d, rect %d)', si, ti, k, l - 1) end
            if mtype(y) ~= 'integer' or y < 0 then return fail(1760, 'y coordinate must be non-negative integer. (stage %d, tree %d, node %d, rect %d)', si, ti, k, l - 1) end
            if mtype(w) ~= 'integer' or w <= 0 or x + w > W then return fail(1770, 'width must be positive integer and (x + width) must not exceed window width. (stage %d, tree %d, node %d, rect %d)', si, ti, k, l - 1) end
            if mtype(h) ~= 'integer' or h <= 0 or y + h > H then return fail(1780, 'height must be positive integer and (y + height) must not exceed window height. (stage %d, tree %d, node %d, rect %d)', si, ti, k, l - 1) end
            if mtype(weight) ~= 'float' then return fail(1788, 'weight must be real number. (stage %d, tree %d, node %d, rect %d)', si, ti, k, l - 1) end rs[l] = { x, y, w, h } end
          parts[l] = spack('<i4i4i4i4f', x, y, w, h, weight) end
        local tilted = one(feature, 'tilted', 'integer') if not tilted then return fail(1807, 'tilted must be 0 or 1. (stage %d, tree %d, node %d)', si, ti, k) end tilted = tilted ~= 0
        -- the library finds a tilted rectangle that leaves the window only when the cascade is first used, and stops the detection with this sentence; here the file is refused
        if tilted then for l, r in ipairs(rs) do if r[1] - r[4] < 0 or r[2] + r[3] + r[4] > H then return nil, ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/haar.cpp:208: error: (-27:Null pointer) rectangle #%d of the classifier #%d of the stage classifier #%d is not inside the reference (original) cascade window in function 'icvCreateHidHaarClassifierCascade'\n"):format(l - 1, ti, si) end end end
        local threshold = one(node, 'threshold', 'float') if not threshold then return fail(1815, 'threshold must be real number. (stage %d, tree %d, node %d)', si, ti, k) end
        local function side(name, lines) local to = child(node, name .. '_node')
          if to then to = one(node, name .. '_node', 'integer') if not to or to <= k or to >= count then return fail(lines[1], name .. ' node must be valid node number. (stage %d, tree %d, node %d)', si, ti, k) end return to end
          if not child(node, name .. '_val') then return fail(lines[2], name .. ' node or ' .. name .. ' value must be specified. (stage %d, tree %d, node %d)', si, ti, k) end
          local v = one(node, name .. '_val', 'float') if not v then return fail(lines[3], name .. ' value must be real number. (stage %d, tree %d, node %d)', si, ti, k) end
          if last >= count + 1 then return fail(lines[4], 'Tree structure is broken: too many values. (stage %d, tree %d, node %d)', si, ti, k) end alphas[#alphas + 1] = spack('<f', v) last = last + 1 return 1 - last end
        local left, why = side('left', { 1826, 1838, 1844, 1851 }) if not left then return nil, why end
        local right right, why = side('right', { 1864, 1876, 1882, 1889 }) if not right then return nil, why end
        nodes[#nodes + 1] = table.concat(parts) .. spack('<i4fi4i4', tilted and 1 or 0, threshold, left, right)
      end
      if last ~= count + 1 then return fail(1901, 'Tree structure is broken: too few values. (stage %d, tree %d)', si, ti) end
    end
    local threshold = one(st, 'stage_threshold', 'float') if not threshold then return fail(1911, 'stage threshold must be real number. (stage %d)', si) end
    local parent = one(st, 'parent', 'integer') if not parent or parent < -1 or parent >= n then return fail(1923, 'parent must be integer number. (stage %d)', si) end
    local next_ = one(st, 'next', 'integer') if not next_ or next_ < -1 or next_ >= n then return fail(1931, 'next must be integer number. (stage %d)', si) end
    stages[i] = { threshold, #tl, parent, next_, -1 } if parent ~= -1 and parent + 1 <= i and stages[parent + 1][5] == -1 then stages[parent + 1][5] = i - 1 end       -- the first stage that names an earlier one (or itself) as parent is its child
  end
  for i, q in ipairs(stages) do stages[i] = spack('<fi4i4i4i4', q[1], q[2], q[3], q[4], q[5]) end
  return { old = true, W = W, H = H, stages = table.concat(stages), trees = table.concat(trees), nodes = table.concat(nodes), leaves = table.concat(alphas) }
end
local function cascade_of(s)
  local doc = xml_tree(s:gsub('<!%-%-.-%-%->', ''):gsub('<%?.-%?>', '')) local store = doc and child(doc, 'opencv_storage') local root = store and store[1] if not root then return nil end
  if not child(root, 'stageType') and root.attr and root.attr:find('type_id%s*=%s*"opencv%-haar%-classifier"') then return old_cascade_of(root) end
  local function word(name) local c = child(root, name) return c and c.text and c.text:match('^%s*(.-)%s*$') end
  local function int(node, name) local t = numbers_of(child(node, name)) return t and int32(whole(t[1])) end
  if word('stageType') ~= 'BOOST' then return nil end local kind = word('featureType') if kind ~= 'HAAR' and kind ~= 'LBP' then return nil end
  local W, H = int(root, 'width'), int(root, 'height') if not W or not H or W < 1 or H < 1 or W > 1000000 or H > 1000000 then return nil end
  local params = child(root, 'featureParams') if not params then return nil end local ncat = int(params, 'maxCatCount') or 0 if ncat < 0 or ncat > 65536 then return nil end
  local lbp, subset = kind == 'LBP', (ncat + 31) // 32 local step = 3 + (ncat > 0 and subset or 1)
  if lbp ~= (ncat > 0) then return nil end                                                       -- LBP codes are looked up in sets of 256 bits, Haar values are compared with a threshold
  if lbp and subset < 8 then return nil end
  local list, feats = child(root, 'features'), {} if not list or #list == 0 then return nil end
  for i, f in ipairs(list) do
    if lbp then local r = numbers_of(child(f, 'rect')) if not r or #r < 4 then return nil end local x, y, w, h = whole(r[1]), whole(r[2]), whole(r[3]), whole(r[4])
      if not (x >= 0 and y >= 0 and x < W and y < H and w >= 0 and h >= 0 and x + w <= W and y + h <= H) then return nil end
      if x + 3 * w > W or y + 3 * h > H then return nil end                                        -- the nine blocks of the code must lie in the window
      feats[i] = spack('<i4i4i4i4', x, y, w, h)
    else
      local rects, tilted, parts = child(f, 'rects'), (int(f, 'tilted') or 0) ~= 0, {} if not rects or #rects > 3 then return nil end
      for k = 1, 3 do local r = numbers_of(rects[k]) or { 0, 0, 0, 0, 0 } if rects[k] and #r < 5 then return nil end if not rects[k] then r = { 0, 0, 0, 0, 0 } end local x, y, w, h = whole(r[1]), whole(r[2]), whole(r[3]), whole(r[4])
        if not (x >= 0 and y >= 0 and w >= 0 and h >= 0 and x + w <= W and y + h <= H) or (rects[k] and not (x < W and y < H)) then return nil end
        if tilted and not (x - h >= 0 and y + w + h <= H) then return nil end
        parts[k] = spack('<i4i4i4i4f', x, y, w, h, r[5]) end
      feats[i] = table.concat(parts) .. spack('<i4', tilted and 1 or 0)
    end
  end
  local stages, trees, nodes, subsets, leaves = {}, {}, {}, {}, {} local list2 = child(root, 'stages') if not list2 or #list2 == 0 then return nil end
  for _, st in ipairs(list2) do
    local t = numbers_of(child(st, 'stageThreshold')) local weak = child(st, 'weakClassifiers') if not t or not t[1] or not weak or #weak == 0 then return nil end
    stages[#stages + 1] = spack('<fi4', single(single(t[1]) - single(1e-5)), #weak)
    for _, tree in ipairs(weak) do
      local inner, leaf = numbers_of(child(tree, 'internalNodes')), numbers_of(child(tree, 'leafValues')) if not inner or not leaf or #inner == 0 or #leaf == 0 then return nil end
      local count = #inner // step if count < 1 or #inner ~= count * step or #leaf ~= count + 1 then return nil end trees[#trees + 1] = spack('<i4', count)
      for k = 0, count - 1 do
        local left, right, feat = whole(inner[k * step + 1]), whole(inner[k * step + 2]), whole(inner[k * step + 3])
        if not (left < count and right < count and -left <= count and -right <= count and feat >= 0 and feat < #feats) then return nil end
        if lbp then for j = 1, subset do local v = whole(inner[k * step + 3 + j]) if not v or v < -2147483648 or v > 4294967295 then return nil end subsets[#subsets + 1] = spack('<I4', v & 0xffffffff) end nodes[#nodes + 1] = spack('<i4i4i4f', left, right, feat, 0)
        else nodes[#nodes + 1] = spack('<i4i4i4f', left, right, feat, inner[k * step + 4]) end
      end
      for k = 1, #leaf do leaves[#leaves + 1] = spack('<f', leaf[k]) end
    end
  end
  return { W = W, H = H, lbp = lbp, ncat = ncat, stages = table.concat(stages), trees = table.concat(trees), nodes = table.concat(nodes), subsets = table.concat(subsets), leaves = table.concat(leaves), feats = table.concat(feats) }
end
local function boxes(list) local o = {} for i = 1, #list // 4 do o[i] = { x = list[4 * i - 3] + 0.0, y = list[4 * i - 2] + 0.0, width = list[4 * i - 1] + 0.0, height = list[4 * i] + 0.0 } end return o end
local cascade = class('cv.vision.cascade', {
  detect_multi_scale = function(s, n, v, o)
    local g, fits = gray8(M_(v, 2)) if o ~= nil and type(o) ~= 'table' then bad(3, 'table expected, got ' .. got(o, true)) end if not fits then bad(2, 'unsupported image depth for this operation') end
    o = o or {} local factor, least, w0, h0, w1, h1 = option(o, 'scale_factor', false, 1.1), option(o, 'min_neighbors', true, 3), option(o, 'min_width', true, 0), option(o, 'min_height', true, 0), option(o, 'max_width', true, 0), option(o, 'max_height', true, 0)
    if not (factor > 1) then error("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/cascadedetect.cpp:1405: error: (-215:Assertion failed) scaleFactor > 1 && _image.depth() == CV_8U in function 'detectMultiScale'\n", 0) end
    if s.old then return boxes(O.cascade_old(g, s.W, s.H, s.stages, s.trees, s.nodes, s.leaves, factor, least, w0, h0, w1, h1)) end
    return boxes(O.cascade(g, s.W, s.H, s.lbp, s.ncat, s.stages, s.trees, s.nodes, s.subsets, s.leaves, s.feats, factor, least, w0, h0, w1, h1))
  end,
})
P.objdetect.cascade_classifier = entry(function(...)
  local n = select('#', ...) local path = ... path = text(path, 1, n >= 1)
  local f = io.open(path, 'rb') local s = f and f:read('a') if f then f:close() end
  if type(s) ~= 'string' then return nil, 'could not load cascade: ' .. path end
  local ok, c, why = pcall(cascade_of, s) if ok and not c and why then return nil, why end
  if not ok or not c then                                                                        -- the library then tries the layout of haartraining, and says why that fails
    return nil, 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/' .. (s:find('<', 1, true) and "persistence_c.cpp:1392: error: (-2:Unspecified error) The node does not represent a user object (unknown type?) in function 'cvRead'\n"
      or "persistence_c.cpp:386: error: (-49:Unknown error code -49) Input file is empty in function 'cvOpenFileStorage_'\n")
  end
  return cascade(c)
end)

-- ---------- objdetect: histograms of oriented gradients ----------
-- hog_descriptor([path]) -> object | nil, message. Without a path: cv::HOGDescriptor as it is constructed (window 64 x 128, blocks of 16 x 16 every 8 pixels, cells of 8 x 8, 9 directions, L2-Hys 0.2,
-- gamma correction, 64 sizes) with OpenCV's default people detector set. With a path: HOGDescriptor::load of a file written by HOGDescriptor::save (XML, YAML or JSON as OpenCV writes them, not
-- gzipped); its SVMDetector, if it has one, is the classifier. A file that cannot be read gives the library's own sentence, as the original showed for a wrong file.
-- compute(picture) -> cv.mat of one column, float32: a window at every 8 pixels (the cell size), each 3780 values with the defaults. detect_multi_scale(picture[, options]) -> { { x =, y =, width =,
-- height = }, ... } (floats), { weight, ... }: HOGDescriptor::detectMultiScale; options (the five names the original asks for): stride_x, stride_y (the step of the windows, multiples of the block
-- step, which is the default), hit_threshold (0), scale (1.05), group_threshold (2). No margin. A picture smaller than the window: nothing found. release(). A picture of bytes with one or three
-- channels is taken as it is, one with four loses its alpha (as on the original). The original runs the sizes on several threads: with group_threshold 0 its list comes in another order.
local function hog_says(line, what, fn) return ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/hog.cpp:%d: error: (-215:Assertion failed) %s in function '%s'\n"):format(line, what, fn) end
-- the first object of a cv::FileStorage text as name -> { numbers, seq = written as a sequence }
local function storage_values(s)
  local out = {}
  if s:find('^<%?xml') then
    local doc = xml_tree(s:gsub('<!%-%-.-%-%->', ''):gsub('<%?.-%?>', '')) local store = doc and child(doc, 'opencv_storage') local root = store and store[1] if not root then return nil end
    for _, c in ipairs(root) do if not out[c.name] then local t = numbers_of(c) or {} t.seq = #t > 1 or #c > 0 out[c.name] = t end end
    return out
  end
  local body, key
  if s:find('^%%YAML') then local a, b = s:find('\n[%a_][%w_]*:[^\n]*') if not a then return nil end body = s:sub(b + 1):match('^(.-)\n%S') or s:sub(b + 1) key = '\n[ \t]+([%a_][%w_]*):[ \t]*()'
  elseif s:find('^{') then local a, b = s:find('"[^"]*"%s*:%s*{') if not a then return nil end body = s:sub(b + 1) key = '"([%a_][%w_]*)"%s*:%s*()'
  else return nil end
  for name, at in body:gmatch(key) do if not out[name] then
    local t = {} local list = body:match('^%b[]', at)
    if list then t.seq = true for w in list:gmatch('[^%s,%[%]]+') do t[#t + 1] = tonumber(w) or 0 end else t[1] = tonumber((body:match('^[^,%s}]+', at))) end
    out[name] = t end end
  return out
end
local function hog_of(s)
  if s:sub(1, 3) == '\239\187\191' then s = s:sub(4) end
  local kind = s:sub(1, 5) == '%YAML' or s:sub(1, 5) == '<?xml' or s:sub(1, 1) == '{'                                -- cvOpenFileStorage looks at the first bytes
  if not kind then return nil, ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/persistence_c.cpp:%d: error: (-49:Unknown error code -49) %s in function 'cvOpenFileStorage_'\n"):format(s == '' and 374 or 386, s == '' and "Can't read from input stream or input stream is empty" or 'Input file is empty') end
  local v = storage_values(s) if not v or not v.winSize then return nil, hog_says(153, '!obj["winSize"].empty()', 'read') end
  local function int(name, i) local t = v[name] local q = t and (t[i or 1] or (i == 2 and #t == 1 and t[1])) if q and math.type(q) ~= 'integer' then return 2147483647 end return q and int32(q) or 0 end       -- a number written as a real one is read as INT_MAX by the library, a missing second one as the first
  local function real(name) local t = v[name] return t and t[1] or 0.0 end
  local p = {} for i, name in ipairs { 'winSize', 'blockSize', 'blockStride', 'cellSize' } do local w, h = int(name, 1), int(name, 2) if w <= 0 or h <= 0 then return nil, hog_says(156 + 2 * i, '!' .. name .. '.empty()', 'read') end p[2 * i - 1], p[2 * i] = w, h end
  p[9] = int('nbins') if p[9] <= 0 then return nil, hog_says(165, 'nbins > 0', 'read') end
  p[10] = int('nlevels') if p[10] <= 0 then return nil, hog_says(171, 'nlevels > 0', 'read') end
  p[11], p[12] = int('gammaCorrection') ~= 0 and 1 or 0, int('signedGradient') ~= 0 and 1 or 0
  local o = { p = p, sigma = real('winSigma') + 0.0, thresh = real('L2HysThreshold') + 0.0, svm = false }
  -- HOGDescriptor::getDescriptorSize's conditions (the library meets them in setSVMDetector, or else in the first compute), then what this implementation can run
  if p[3] % p[7] ~= 0 or p[4] % p[8] ~= 0 then return nil, hog_says(96, 'blockSize.width % cellSize.width == 0 && blockSize.height % cellSize.height == 0', 'getDescriptorSize') end
  if (p[1] - p[3]) % p[5] ~= 0 or (p[2] - p[4]) % p[6] ~= 0 then return nil, hog_says(98, '(winSize.width - blockSize.width) % blockStride.width == 0 && (winSize.height - blockSize.height) % blockStride.height == 0', 'getDescriptorSize') end
  local hist = (p[3] // p[7]) * (p[4] // p[8]) * p[9]
  if p[3] > p[1] or p[4] > p[2] or p[1] > 4096 or p[2] > 4096 or p[3] > 512 or p[4] > 512 or p[9] > 127 or hist < 4 then return nil, 'unsupported HOG parameters' end
  local d = v.SVMDetector
  if d and d.seq and #d > 0 then
    local size = hist * ((p[1] - p[3]) // p[5] + 1) * ((p[2] - p[4]) // p[6] + 1) if #d ~= size and #d ~= size + 1 then return nil, hog_says(123, 'checkDetectorSize()', 'setSVMDetector') end
    local t = {} for i = 1, #d do local x = d[i] t[i] = spack('<f', x ~= x and 0 or x > 3.4028234663852886e38 and math.huge or x < -3.4028234663852886e38 and -math.huge or x) end o.svm = table.concat(t)
  end
  return o
end
local function hog_picture(v)
  local m = M_(v, 2) local h, w, c, d = K.info(m) if d ~= 'uint8' or (c ~= 1 and c ~= 3 and c ~= 4) then bad(2, 'unsupported image depth for this operation') end
  if c == 4 then m = raw.cvt_color(m, 'bgra2bgr') end
  return m, w, h
end
local hog = class('cv.vision.hog', {
  compute = function(s, n, v) local m, w, h = hog_picture(v) if w < s.p[1] or h < s.p[2] then bad(2, 'image is smaller than the HOG window') end return O.hog_compute(m, s.p, s.sigma, s.thresh) end,
  detect_multi_scale = function(s, n, v, o)
    local m, w, h = hog_picture(v) if o ~= nil and type(o) ~= 'table' then bad(3, 'table expected, got ' .. got(o, true)) end
    local sx, sy, hit, scale, group = s.p[5], s.p[6], 0.0, 1.05, 2.0
    if o then                                                                                    -- the keys in the order the original asks for them
      local a, b = o.stride_x, o.stride_y if a ~= nil then sx = tointeger(number(a, -1, true)) or 0 end if b ~= nil then sy = tointeger(number(b, -1, true)) or 0 end
      if sx <= 0 or sy <= 0 or sx % s.p[5] ~= 0 or sy % s.p[6] ~= 0 then bad(3, 'HOG window strides must be positive multiples of the block stride') end
      local c = o.hit_threshold if c ~= nil then hit = number(c, -1, true) + 0.0 end c = o.scale if c ~= nil then scale = number(c, -1, true) + 0.0 end c = o.group_threshold if c ~= nil then group = number(c, -1, true) + 0.0 end
      if group ~= group or group > 2147483647 then group = 2147483647.0 elseif group < 0 then group = 0.0 end
    end
    if w < s.p[1] or h < s.p[2] then return {}, {} end
    local list, weights = O.hog_detect(m, s.p, s.sigma, s.thresh, s.svm, hit, sx, sy, 0, 0, scale, group) return boxes(list), weights
  end,
})
P.objdetect.hog_descriptor = entry(function(...)
  local path = ...
  if path == nil then return hog({ p = { 64, 128, 16, 16, 8, 8, 8, 8, 9, 64, 1, 0 }, sigma = -1.0, thresh = 0.2, svm = true }) end
  if type(path) ~= 'string' then bad(1, 'string expected, got ' .. got(path, true)) end
  local f = io.open(path, 'rb') local s = f and f:read('a') if f then f:close() end
  if type(s) ~= 'string' then return nil, hog_says(153, '!obj["winSize"].empty()', 'read') end                       -- a file that cannot be opened is an empty storage
  local ok, o, why = pcall(hog_of, s) if not ok then o, why = nil, hog_says(153, '!obj["winSize"].empty()', 'read') end
  if not o then return nil, why end
  return hog(o)
end)
