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

-- ---------- imgproc: line segments ----------
-- line_segment_detector(picture[, options]) -> { { x1 =, y1 =, x2 =, y2 = }, ... }: cv::LineSegmentDetector with its defaults. The names of the options the original reads are not known: a table is
-- taken and nothing is read from it.
P.imgproc.line_segment_detector = entry(function(...)
  local n = select('#', ...) local v, o = ... local g, fits = gray8(M_(v, 1)) if o ~= nil and type(o) ~= 'table' then bad(2, 'table expected, got ' .. got(o, true)) end
  if not fits then bad(1, 'unsupported image depth for this operation') end
  local list, out = O.lsd(g), {} for i = 1, #list // 4 do out[i] = { x1 = list[4 * i - 3], y1 = list[4 * i - 2], x2 = list[4 * i - 1], y2 = list[4 * i] } end return out
end)

-- ---------- imgproc: grab_cut ----------
-- grab_cut(picture, rectangle | mask[, rounds = 1]) -> mask (uint8: 0 background, 1 foreground, 2 probably background, 3 probably foreground), background model, foreground model (1 x 65 float64).
-- rectangle: { x =, y =, width =, height = } or { x, y, width, height }; a mask (uint8, the picture's size, values 0 to 3) starts the search instead. The models start from k-means with the library's
-- random numbers, which a script draws from one sequence: a second call with the same picture gives other models, as on the original.
P.imgproc.grab_cut = entry(function(...)
  local n = select('#', ...) local v, r, rounds = ... local m = M_(v, 1) local h, w, c, d = K.info(m)
  if d == 'uint8' and c == 4 then m = raw.cvt_color(m, 'bgra2bgr') c = 3 end
  if rounds == nil then rounds = 1 else rounds = integer(rounds, 3, true) end if rounds > 2147483647 then rounds = 2147483647 elseif rounds < 0 then rounds = 0 end
  if is_mat(r) then
    local mh, mw, mc, md = K.info(r) if mc ~= 1 or md ~= 'uint8' then bad(2, 'mask must have CV_8UC1 type') end
    if d ~= 'uint8' or c ~= 3 then bad(1, 'image must have CV_8UC3 type') end
    return O.grabcut(m, r, 0, 0, 0, 0, rounds)
  end
  if type(r) ~= 'table' then bad(2, 'table expected, got ' .. got(r, n >= 2)) end
  local x, y, rw, rh = r.x, r.y, r.width, r.height if x == nil and y == nil and rw == nil and rh == nil then x, y, rw, rh = r[1], r[2], r[3], r[4] end
  x, y, rw, rh = tonumber(x), tonumber(y), tonumber(rw), tonumber(rh) if not (x and y and rw and rh) then bad(2, 'expected rect {x,y,width,height}') end
  if d ~= 'uint8' or c ~= 3 then bad(1, 'image must have CV_8UC3 type') end
  local function whole(q) q = floor(q + 0.5) return q > 2147483647 and 2147483647 or q < -2147483648 and -2147483648 or tointeger(q) end
  return O.grabcut(m, false, whole(x), whole(y), whole(rw), whole(rh), rounds)
end)

-- ---------- aruco ----------
-- detect_markers(picture[, dictionary = '4x4_50']) -> { { id =, corners = { 4 x { x =, y = } } }, ... }, { rejected squares: 4 x { x =, y = } each }: cv::aruco::detectMarkers with the default
-- DetectorParameters (windows 3, 13, 23 of the adaptive threshold with constant 7, no corner refinement). The corners start at the marker's own top left and go clockwise.
local DICT = {} for name in ([[4x4_50 4x4_100 4x4_250 4x4_1000 5x5_50 5x5_100 5x5_250 5x5_1000 6x6_50 6x6_100 6x6_250 6x6_1000 7x7_50 7x7_100 7x7_250 7x7_1000 aruco_original apriltag_16h5 apriltag_36h11]]):gmatch('%S+') do DICT[name] = true end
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
  if name == nil then name = '4x4_50' else if type(name) ~= 'string' and type(name) ~= 'number' then bad(2, 'string expected, got ' .. got(name, true)) end name = tostring(name) if not DICT[name] then bad(2, ("invalid option '%s'"):format(name)) end end
  local g, fits = gray8(m) if not fits then bad(1, 'unsupported image depth for this operation') end
  local h, w = K.info(g) local found, sizes = {}, {} squares(g, w, h, found, sizes)
  local markers, rejected = {}, {}
  for _, q in ipairs(largest(found, sizes)) do
    local id, turn = O.aruco_id(g, q, name)
    if id then local r = {} for i = 0, 3 do local k = (i + 4 - turn) % 4 r[2 * i + 1], r[2 * i + 2] = q[2 * k + 1], q[2 * k + 2] end markers[#markers + 1] = { id = id, corners = quad(r) } else rejected[#rejected + 1] = quad(q) end
  end
  return markers, rejected
end) }
