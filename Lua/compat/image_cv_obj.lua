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
-- the old layout of haartraining is not read. detect_multi_scale(picture[, options]) -> { { x =, y =, width =, height = }, ... }: scale factor 1.1, at least 3 neighbours, any size
-- (cv::CascadeClassifier::detectMultiScale's defaults); options scale_factor (number), min_neighbors, min_width, min_height, max_width, max_height (integers). The four numbers of a box are floats. release().
local spack = string.pack
-- the elements of an XML text as { name =, text =, [1..n] = children }; no attributes, no entities: the files hold numbers and a few words
local function xml_tree(s)
  local root, stack, at = { name = '' }, {}, 1 local top = root
  while true do
    local a, b, close, name, rest = s:find('<(/?)([%w_:.%-]+)([^>]*)>', at) if not a then break end
    local between = s:sub(at, a - 1) if between:find('%S') then top.text = (top.text or '') .. between end at = b + 1
    if close == '/' then if top.name ~= name or #stack == 0 then return nil end top = stack[#stack] stack[#stack] = nil
    elseif rest:sub(-1) == '/' then top[#top + 1] = { name = name }
    else local node = { name = name } top[#top + 1] = node stack[#stack + 1] = top top = node end
  end
  if #stack ~= 0 then return nil end return root
end
local function child(node, name) if node then for _, c in ipairs(node) do if c.name == name then return c end end end end
local function numbers_of(node) local o = {} if node and node.text then for w in node.text:gmatch('%S+') do local v = tonumber(w) if not v then return nil end o[#o + 1] = v end end return o end
local function whole(v) if not v then return nil end local r = floor(v + 0.5) if r - v == 0.5 and r % 2 == 1 then r = r - 1 end return tointeger(r) end       -- a number read as an int: to the nearest, the half to the even one
local function int32(v) return v and v >= -2147483648 and v <= 2147483647 and v or nil end
local function cascade_of(s)
  local doc = xml_tree(s:gsub('<!%-%-.-%-%->', ''):gsub('<%?.-%?>', '')) local store = doc and child(doc, 'opencv_storage') local root = store and store[1] if not root then return nil end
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
    return boxes(O.cascade(g, s.W, s.H, s.lbp, s.ncat, s.stages, s.trees, s.nodes, s.subsets, s.leaves, s.feats, factor, least, w0, h0, w1, h1))
  end,
})
P.objdetect.cascade_classifier = entry(function(...)
  local n = select('#', ...) local path = ... path = text(path, 1, n >= 1)
  local f = io.open(path, 'rb') local s = f and f:read('a') if f then f:close() end
  if type(s) ~= 'string' then return nil, 'could not load cascade: ' .. path end
  local ok, c = pcall(cascade_of, s)
  if not ok or not c then                                                                        -- the library then tries the layout of haartraining, and says why that fails
    return nil, 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/' .. (s:find('<', 1, true) and "persistence_c.cpp:1392: error: (-2:Unspecified error) The node does not represent a user object (unknown type?) in function 'cvRead'\n"
      or "persistence_c.cpp:386: error: (-49:Unknown error code -49) Input file is empty in function 'cvOpenFileStorage_'\n")
  end
  return cascade(c)
end)
