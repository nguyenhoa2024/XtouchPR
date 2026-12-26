-- image.cv: the groups video and videoio the original has since 1.3.8-20261225.
--   cv.video.calc_optical_flow_pyr_lk, calc_optical_flow_farneback, find_transform_ecc, background_subtractor_mog2, background_subtractor_knn      (natives: image_cv_video.c, a port of OpenCV 3.4.20's module video)
--   cv.videoio.open_file, open_writer: Motion JPEG in an AVI file, written and read here; the pictures go through cv.imgcodecs (the system's JPEG).
-- The names of the functions, methods and options, the kinds of the results, the defaults and the messages are those recorded from the original on 2026-12-25 and 2026-12-26
-- (docs/ORIGINAL-20261225.md, "video", "videoio"). A name the original does not read is not read here either.
-- (E, P): E = the table image_cv.lua got, with V = natives of this part; P = what a script gets from require('image.cv').
local E, P = ...
local K, V, raw, is_image, image = E.K, E.V, E.raw, E.is, E.image
local type, tonumber, tostring, select, getmetatable, setmetatable, error, ipairs, pairs = type, tonumber, tostring, select, getmetatable, setmetatable, error, ipairs, pairs
local floor, tointeger, huge = math.floor, math.tointeger, math.huge
local pack, unpack = string.pack, string.unpack
local entry, MAT = K.entry, K.methods
local function is_mat(v) return type(v) == 'userdata' and getmetatable(v) == MAT end

-- ---------- arguments (as image_cv_feat.lua words them) ----------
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
local function word(v, i, list, given) if type(v) ~= 'string' and type(v) ~= 'number' then bad(i, 'string expected, got ' .. got(v, given)) end v = tostring(v) if list[v] == nil then bad(i, ("invalid option '%s'"):format(v)) end return list[v] end
local function str(v, i, given) if type(v) == 'number' then return tostring(v) end if type(v) ~= 'string' then bad(i, 'string expected, got ' .. got(v, given)) end return v end
local function options(o, i) if o ~= nil and type(o) ~= 'table' then bad(i, 'table expected, got ' .. got(o, true)) end return o or {} end
local function flag(v) if type(v) ~= 'boolean' then bad(-1, 'boolean expected, got ' .. got(v, true)) end return v end
local function points(v, i, given)
  if type(v) ~= 'table' then bad(i, 'table expected, got ' .. got(v, given)) end local o = {}
  for k = 1, #v do local p, x, y = v[k], nil, nil if type(p) == 'table' then x, y = tonumber(p.x), tonumber(p.y) if not x or not y then x, y = tonumber(p[1]), tonumber(p[2]) end end if not x or not y then bad(-1, 'expected point {x,y}') end o[2 * k - 1], o[2 * k] = x, y end
  return o
end
local function whole(o, k, default) local v = o[k] if v == nil then return default end return integer(v, -1, true) end      -- one option: an integer, a number
local function real(o, k, default) local v = o[k] if v == nil then return default end return number(v, -1, true) end
local function clamp(v, lo, hi) if v ~= v then return lo end return v < lo and lo or v > hi and hi or v end
-- A picture or matrix as one channel: colours become grey (blue, green, red[, alpha] as a picture is laid out).
local function gray(v, i) local m = M_(v, i) local _, _, c = K.info(m) if c == 3 or c == 4 then m = raw.cvt_color(m, c == 4 and 'bgra2gray' or 'bgr2gray') end return m end
local function says(line, code, what, fn) return ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/%s: error: (%s) %s in function '%s'\n"):format(line, code, what, fn) end

-- ---------- objects ----------
local STATE = setmetatable({}, { __mode = 'k' })
local function class(name, methods, close)
  local mt = { __name = name } mt.__index = mt
  local function self(o) local s = STATE[o] if s == nil or getmetatable(o) ~= mt then bad(1, name .. ' expected, got ' .. got(o, true)) end if s == false then bad(1, 'object has been released') end return s end
  for k, f in pairs(methods) do mt[k] = entry(function(o, ...) return f(self(o), select('#', ...) + 1, ...) end) end
  local function release(o) local s = STATE[o] if s then STATE[o] = false if close then return close(s) end end end
  mt.release = entry(function(o) if STATE[o] == nil or getmetatable(o) ~= mt then bad(1, name .. ' expected, got ' .. got(o, true)) end return release(o) end)
  mt.__gc = close and function(o) pcall(release, o) end or V.gc
  return function(state) local o = V.object(mt) STATE[o] = state return o end
end

-- ---------- sparse optical flow ----------
-- calc_optical_flow_pyr_lk(previous, next, points[, { window = 21, max_level = 3, max_iters = 30, epsilon = 0.01, min_eigen_threshold = 1e-4 }])
-- -> points { { x =, y = }, ... }, found { boolean, ... }, errors { number, ... }. Colours are not made grey: all channels count.
local video = {}
video.calc_optical_flow_pyr_lk = entry(function(...)
  local n = select('#', ...) local a, b, pts, o = ... a = M_(a, 1) b = M_(b, 2) pts = points(pts, 3, n >= 3) o = options(o, 4)
  local win, level, count, eps, eig = whole(o, 'window', 21), whole(o, 'max_level', 3), whole(o, 'max_iters', 30), real(o, 'epsilon', 0.01), real(o, 'min_eigen_threshold', 1e-4)
  local ar, ac, an, ad = K.info(a) local br, bc, bn, bd = K.info(b)
  if ar ~= br or ac ~= bc or an ~= bn or ad ~= bd then bad(2, 'LK frames must have matching size, depth and channels') end
  if ad ~= 'uint8' then bad(1, 'unsupported image depth for this operation') end
  if win <= 2 or level < 0 then error(says('video/src/lkpyramid.cpp:1259', '-215:Assertion failed', 'maxLevel >= 0 && winSize.width > 2 && winSize.height > 2', 'calc'), 0) end
  if win > 1024 then bad(4, 'invalid optical flow options') end
  local q, found, err = V.lk(a, b, pts, win, win, level < 30 and level or 30, clamp(count, -1, 100), eps, 0, eig)
  local out = {} for i = 1, #found do out[i] = { x = q[2 * i - 1], y = q[2 * i] } end
  return out, found, err
end)

-- ---------- dense optical flow ----------
-- calc_optical_flow_farneback(previous, next[, { pyr_scale = 0.5, levels = 3, window = 15, iterations = 3, poly_n = 5, poly_sigma = 1.2, gaussian = false }]) -> matrix of float32 with two channels (dx, dy)
-- gaussian = true weighs the window by a Gaussian (OPTFLOW_FARNEBACK_GAUSSIAN).
video.calc_optical_flow_farneback = entry(function(...)
  local a, b, o = ... a = gray(a, 1) b = gray(b, 2) o = options(o, 3)
  local scale, levels, win, iters, pn, ps, g = real(o, 'pyr_scale', 0.5), whole(o, 'levels', 3), whole(o, 'window', 15), whole(o, 'iterations', 3), whole(o, 'poly_n', 5), real(o, 'poly_sigma', 1.2), o.gaussian
  if g ~= nil then g = flag(g) end
  local ar, ac, _, ad = K.info(a) local br, bc, _, bd = K.info(b)
  if ar ~= br or ac ~= bc or scale >= 1 then
    error(says('video/src/optflowgf.cpp:1116', '-215:Assertion failed', 'prev0.size() == next0.size() && prev0.channels() == next0.channels() && prev0.channels() == 1 && pyrScale_ < 1', 'calc'), 0)
  end
  if ad ~= bd or (ad ~= 'uint8' and ad ~= 'float32') then bad(1, 'unsupported image depth for this operation') end
  if not (scale > 0 and win >= 1 and win <= 4096 and pn >= 1 and pn <= 64 and ps == ps and ps < huge) then bad(3, 'invalid optical flow options') end
  local flow = K.new(ar, ac, 2, 'float32')
  V.farneback(a, b, flow, scale, clamp(levels, 0, 64), win, clamp(iters, 0, 1000), pn, ps, g and 256 or 0)
  return flow
end)

-- ---------- alignment ----------
-- find_transform_ecc(template, input[, { motion = "affine" | "translation" | "euclidean" | "homography", initial = matrix, mask = matrix, max_iters = 50, epsilon = 0.001, gauss_size = 5 }])
-- -> correlation coefficient, matrix of float32 (2 rows, or 3 for a homography); the library's sentence is raised when the iteration fails. A number is no motion (the original refuses 0 to 3).
-- The words of `motion` follow OpenCV's constants: only the default (affine) and the refusals were asked on the original.
local MOTION = { translation = 0, euclidean = 1, affine = 2, homography = 3 }
video.find_transform_ecc = entry(function(...)
  local a, b, o = ... a = gray(a, 1) b = gray(b, 2) o = options(o, 3)
  local motion, init, mask = o.motion, o.initial, o.mask motion = motion == nil and 2 or word(motion, -1, MOTION, true)
  if init ~= nil then init = M_(init, -1) end if mask ~= nil then mask = M_(mask, -1) end
  local count, eps, gs = whole(o, 'max_iters', 50), real(o, 'epsilon', 0.001), whole(o, 'gauss_size', 5)
  local _, _, _, ad = K.info(a) local br, bc, _, bd = K.info(b)
  if ad ~= bd or (ad ~= 'uint8' and ad ~= 'float32') then bad(1, 'unsupported image depth for this operation') end
  if gs < 1 or gs % 2 == 0 then error(says('imgproc/src/smooth.dispatch.cpp:294', '-215:Assertion failed', 'ksize.width > 0 && ksize.width % 2 == 1 && ksize.height > 0 && ksize.height % 2 == 1', 'createGaussianKernels'), 0) end
  if not (gs <= 255 and count >= 0 and eps == eps) then bad(3, 'invalid ECC options') end
  local rows = motion == 3 and 3 or 2 local warp = K.new(rows, 3, 1, 'float32') for i = 0, rows - 1 do K.set(warp, i, i, 0, 1) end
  if init ~= nil then
    local wr, wc, wn = K.info(init) if wr ~= rows or wc ~= 3 or wn ~= 1 then bad(3, 'invalid ECC options') end
    for y = 0, rows - 1 do for x = 0, 2 do K.set(warp, y, x, 0, K.get(init, y, x)) end end
  end
  if mask ~= nil then local mr, mc, mn, md = K.info(mask) if mr ~= br or mc ~= bc or mn ~= 1 or md ~= 'uint8' then bad(3, 'expected matching uint8 mask') end end
  local rho, why = V.ecc(a, b, motion, count < 1000000 and count or 1000000, eps, warp, mask, gs)
  if not rho then error(says(why:find('^NaN') and 'video/src/ecc.cpp:574' or 'video/src/ecc.cpp:589', '-7:Iterations do not converge', why, 'findTransformECC'), 0) end
  return rho, warp
end)

-- ---------- background subtractors ----------
-- background_subtractor_mog2([{ history = 500, var_threshold = 16, detect_shadows = true }]), background_subtractor_knn([{ history = 500, dist2_threshold = 400, detect_shadows = true }]) -> object:
-- apply(picture[, learning rate]) -> mask (uint8: 0 background, 255 foreground, 127 shadow); get_background_image() -> matrix | nil before the first frame; release().
-- A picture is taken as blue, green, red; a matrix as it is (one or three channels have a background picture).
local function frame(v, i) local m = M_(v, i) local _, _, c = K.info(m) if c == 4 then m = raw.cvt_color(m, 'bgra2bgr') end return m end
local TYPES = { [0] = 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64' }
local background = class('cv.vision.background', {
  apply = function(s, n, v, rate)
    local m = frame(v, 2) if rate == nil then rate = -1 else rate = number(rate, 3, true) end
    local r, c, _, d = K.info(m) if d ~= 'uint8' and (s.kind == 'knn' or d ~= 'float32') then bad(2, 'unsupported image depth for this operation') end
    local mask = K.new(r, c, 1, 'uint8') V.bg_apply(s.model, m, mask, rate ~= rate and -1 or rate) return mask
  end,
  get_background_image = function(s)
    local r, c, n, t = V.bg_info(s.model) if not r then return nil end
    local m = K.new(r, c, n, TYPES[t]) if not V.bg_image(s.model, m) then return nil end return m
  end,
})
local function subtractor(kind, threshold)
  return entry(function(...)
    local o = options((...), 1) local history, th, shadows = whole(o, 'history', 500), real(o, threshold, 0), o.detect_shadows
    if shadows == nil then shadows = true else shadows = flag(shadows) end
    return background { kind = kind, model = V.bg_new(kind, clamp(history, 0, 2147483647), th, shadows) }
  end)
end
video.background_subtractor_mog2, video.background_subtractor_knn = subtractor('mog2', 'var_threshold'), subtractor('knn', 'dist2_threshold')
P.video = video

-- ---------- videoio: Motion JPEG in AVI here, H.264 by the system ----------
-- open_writer(path, fourcc, fps, width, height) -> object: write(picture | matrix) -> true; release() ends the file, and answers false and a sentence (and leaves no file) when no picture was written.
-- The container follows the extension: .avi takes "MJPG" (or "JPEG", "mjpg", "jpeg") only and is written here; .mp4, .m4v and .mov take these and
-- "avc1" / "AVC1" / "H264" / "h264", and go to the system's encoder (V.h264_*: image_cv_h264.c, iOS/VideoHost.swift). A build without that
-- host answers nil and a sentence that says so.
-- open_file(path) -> object: read() -> matrix of uint8 with three channels (blue, green, red) | nil at the end; get(name) with frame_count, fps, width, height, pos_frames, pos_msec, fourcc,
-- or OpenCV's number of a property (0 to 8), as floats; set(name | number, number) -> true (pos_frames and pos_msec move) | false; release(). | nil, "could not open video file". AVI files with Motion JPEG pictures are read here, every other file by the system.
local function u32(n) return pack('<I4', n) end
local function chunk(id, data) return id .. u32(#data) .. data .. (#data % 2 == 1 and '\0' or '') end
local function avi_header(w, h, fps, frames, movi_size, fourcc)
  local rate, scale = floor(fps * 1000 + 0.5), 1000 if fps == floor(fps) then rate, scale = floor(fps), 1 end
  local avih = pack('<I4I4I4I4I4I4I4I4I4I4I4I4I4I4', floor(1e6 / fps + 0.5), math.min(w * h * 3 * rate // scale, 0xffffffff), 0, 0x10, frames, 0, 1, w * h * 3, w, h, 0, 0, 0, 0)
  local strh = 'vids' .. fourcc .. pack('<I4I2I2I4I4I4I4I4I4I4I4i2i2i2i2', 0, 0, 0, 0, scale, rate, 0, frames, w * h * 3, 0xffffffff, 0, 0, 0, w, h)
  local strf = pack('<I4i4i4I2I2', 40, w, h, 1, 24) .. fourcc .. pack('<I4i4i4I4I4', w * h * 3, 0, 0, 0, 0)
  local strl = 'LIST' .. u32(4 + 8 + #strh + 8 + #strf) .. 'strl' .. chunk('strh', strh) .. chunk('strf', strf)
  local hdrl = 'hdrl' .. chunk('avih', avih) .. strl
  return 'LIST' .. u32(#hdrl) .. hdrl, 'LIST' .. u32(4 + movi_size) .. 'movi'
end
local EMPTY = 'could not save video file: No message available on STREAM'                          -- ENODATA, as the original's release() says it
local function finish(s)
  if s.host then local id = s.host s.host = nil V.h264_finish(id) if s.written == 0 then return false, EMPTY end return end
  if not s.file then return end local f = s.file s.file = nil if s.written == 0 then f:close() os.remove(s.path) return false, EMPTY end
  local index = {} for i, e in ipairs(s.index) do index[i] = '00dc' .. pack('<I4I4I4', 0x10, e[1], e[2]) end index = chunk('idx1', table.concat(index))
  f:write(index) local hdrl, movi = avi_header(s.width, s.height, s.fps, #s.index, s.movi, 'MJPG')
  f:seek('set', 0) f:write('RIFF', u32(4 + #hdrl + #movi + s.movi + #index), 'AVI ', hdrl, movi) f:close()
end
local writer = class('cv.vision.writer', {
  write = function(s, n, v)
    local m = M_(v, 2) local r, c, ch, d = K.info(m) if r ~= s.height or c ~= s.width then bad(2, 'frame size differs from writer') end
    if d ~= 'uint8' then bad(2, 'unsupported image depth for this operation') end
    if s.host then                                                                                  -- the system's encoder takes blue, green, red
      if ch == 1 then m = raw.cvt_color(m, 'gray2bgr') elseif ch == 4 then m = raw.cvt_color(m, 'bgra2bgr') elseif ch ~= 3 then return false, 'unsupported number of channels' end
      local ok, why = V.h264_append(s.host, m) if not ok then return false, why end s.written = s.written + 1 return true
    end
    if not s.file then return false end
    local data, why = P.imgcodecs.imencode('.jpg', m) if not data then return false, why end
    local at = 4 + s.movi local piece = chunk('00dc', data) local ok = s.file:write(piece) if not ok then return false end
    s.index[#s.index + 1] = { at, #data } s.movi = s.movi + #piece s.written = s.written + 1 return true
  end,
}, finish)
local FOURCC = { MJPG = 'mjpg', mjpg = 'mjpg', JPEG = 'mjpg', jpeg = 'mjpg', avc1 = 'avc1', AVC1 = 'avc1', H264 = 'avc1', h264 = 'avc1' }
local SYSTEM = { mp4 = true, m4v = true, mov = true }
local NO_WRITER = 'could not open video writer for this codec and path'
local videoio = {}
videoio.open_writer = entry(function(...)
  local n = select('#', ...) local path, fourcc, fps, w, h = ... path = str(path, 1, n >= 1) fourcc = str(fourcc, 2, n >= 2) if #fourcc ~= 4 then bad(2, 'fourcc must be four bytes') end
  fps = number(fps, 3, n >= 3) if not (fps > 0) then bad(3, 'fps must be positive') end w = integer(w, 4, n >= 4) h = integer(h, 5, n >= 5) if not (w > 0 and h > 0 and w <= 16384 and h <= 16384) then bad(4, 'invalid video dimensions') end
  local codec = FOURCC[fourcc] if not codec then return nil, 'unsupported video codec; use avc1/H264 or MJPG/JPEG' end
  local ext = (path:match('%.([^./]*)$') or ''):lower() local system = SYSTEM[ext] if not system and ext ~= 'avi' then return nil, 'unsupported video container' end
  if not system and codec ~= 'mjpg' then return nil, 'AVI output requires the MJPG codec on this build' end
  if system and not V.h264_usable() then return nil, 'image.cv.videoio.open_writer: MP4 and MOV are not available in XtouchPR here; use MJPG in an .avi file' end
  local f, why = io.open(path, 'wb') if not f then return nil, system and NO_WRITER or (tostring(why):gsub('^.*: ', '')) end
  if system then                                                                           -- the file was opened only to learn whether it can be made: the system writes it
    f:close() local id = V.h264_create(path, fps, w, h, codec == 'mjpg') if not id then os.remove(path) return nil, NO_WRITER end
    return writer { host = id, width = w, height = h, fps = fps, written = 0 }
  end
  local s = { file = f, path = path, written = 0, width = w, height = h, fps = fps, index = {}, movi = 0 }
  local hdrl, movi = avi_header(w, h, fps, 0, 0, 'MJPG') f:write('RIFF', u32(0), 'AVI ', hdrl, movi)
  return writer(s)
end)

-- The pictures of an AVI file: { { offset of the data, length }, ... } from the list "movi" (the index at the end is not needed), with the size, the rate and the codec from the headers.
local function avi_open(f)
  local head = f:read(12) if not head or #head < 12 or head:sub(1, 4) ~= 'RIFF' or head:sub(9, 12) ~= 'AVI ' then return nil end
  local size = f:seek('end') local s = { frames = {}, width = 0, height = 0, rate = 0, scale = 1, fourcc = '' }
  local function walk(from, to, depth)
    local at = from
    while at + 8 <= to do
      f:seek('set', at) local h = f:read(8) if not h or #h < 8 then return end local id, len = h:sub(1, 4), unpack('<I4', h, 5) local body = at + 8
      if id == 'LIST' then
        local kind = f:read(4) local stop = body + len if stop > to then stop = to end
        if kind == 'movi' and len <= 4 then stop = to end                                           -- a file that was not finished: the pictures run to the end
        if depth < 4 and (kind == 'hdrl' or kind == 'strl' or kind == 'movi') then walk(body + 4, stop, depth + 1) end
        if kind == 'movi' and len <= 4 then return end
      elseif id == 'strh' then local d = f:read(len < 56 and len or 56) if d and #d >= 32 and d:sub(1, 4) == 'vids' and s.fourcc == '' then s.fourcc = d:sub(5, 8) s.scale, s.rate = unpack('<I4I4', d, 21) end
      elseif id == 'strf' then local d = f:read(len < 40 and len or 40) if d and #d >= 20 and s.width == 0 then local _, w, hh = unpack('<I4i4i4', d) s.width, s.height = w, hh < 0 and -hh or hh if #d >= 20 then s.codec = d:sub(17, 20) end end
      elseif id:match('^%d%d[dw][cb]$') then if len > 0 and body + len <= size then s.frames[#s.frames + 1] = { body, len } end
      end
      at = body + len + len % 2
    end
  end
  walk(12, size, 0)
  if s.width <= 0 or s.height <= 0 or s.width > 16384 or s.height > 16384 then return nil end
  local c = (s.fourcc ~= '' and s.fourcc or s.codec or ''):upper() if c ~= 'MJPG' and c ~= 'JPEG' then return nil end
  s.fourcc = c s.fps = s.scale > 0 and s.rate / s.scale or 0 return s
end
local BGR3 = 861030210.0                                                                             -- 'BGR3': the pictures as read() gives them, whatever the codec of the file is
local PROPERTY = { pos_msec = 0, pos_frames = 1, width = 3, height = 4, fps = 5, fourcc = 6, frame_count = 7 }      -- and 2: how far, 0 to 1; 8: the kind of the matrix (CV_8UC3 = 16)
local function property(v, given)
  if math.type(v) == 'integer' then return v end
  v = str(v, 2, given) return PROPERTY[v] or bad(2, ("invalid option '%s'"):format(v))
end
local function time_of(s, at) return s.fps > 0 and at * 1000 / s.fps or 0.0 end
-- after a picture the time is that of this picture, after a read that gave none it is not a number (both as the original)
local capture = class('cv.vision.capture', {
  read = function(s)
    if s.at >= s.count and not s.host then s.msec = 0 / 0 return nil end local m
    if s.host then m = K.new(s.height, s.width, 3, 'uint8') if not V.h264_read(s.host, m) then s.msec = 0 / 0 return nil end s.msec = time_of(s, s.at) s.at = s.at + 1 return m end
    local e = s.frames[s.at + 1] s.msec = time_of(s, s.at) s.at = s.at + 1
    s.file:seek('set', e[1]) local data = s.file:read(e[2]) if not data or #data < e[2] then return nil end
    m = P.imgcodecs.imdecode(data, 1) if not m then return nil end return m
  end,
  get = function(s, n, name)
    local k = property(name, n >= 2)
    if k == 0 then return s.msec + 0.0 elseif k == 1 then return s.at + 0.0 elseif k == 2 then return s.count > 0 and s.at / s.count or 0.0 elseif k == 3 then return s.width + 0.0 elseif k == 4 then return s.height + 0.0
    elseif k == 5 then return s.fps + 0.0 elseif k == 6 then return BGR3 elseif k == 7 then return s.count + 0.0 elseif k == 8 then return 16.0 end return 0.0
  end,
  set = function(s, n, name, v)
    local k = property(name, n >= 2) v = number(v, 3, n >= 3) local at, msec if not (v >= 0) then return false end
    if k == 1 then if v >= s.count + 1 then return false end at = floor(v) msec = time_of(s, at) elseif k == 0 then at = floor(clamp(v * s.fps / 1000 + 1e-6, 0, s.count)) msec = v else return false end
    s.at, s.msec = at, msec if s.host then V.h264_seek(s.host, at) end
    return true
  end,
}, function(s) if s.host then local id = s.host s.host = nil V.h264_close(id) end if s.file then s.file:close() s.file = nil end end)
videoio.open_file = entry(function(...)
  local n = select('#', ...) local path = str((...), 1, n >= 1)
  local f = io.open(path, 'rb') if not f then return nil, 'could not open video file' end
  local ok, s = pcall(avi_open, f)
  if not ok or not s then                                                                           -- not Motion JPEG in AVI: the system's reader
    f:close() if not V.h264_usable() then return nil, 'could not open video file' end
    local id, w, h, fps, count = V.h264_open(path) if not id then return nil, 'could not open video file' end
    return capture { host = id, at = 0, width = w, height = h, fps = fps, count = count, msec = 0 }
  end
  s.file, s.at, s.count, s.msec = f, 0, #s.frames, 0 return capture(s)
end)
P.videoio = videoio
