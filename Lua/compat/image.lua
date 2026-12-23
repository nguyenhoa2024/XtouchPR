-- Images, screen, OCR, models. See compat.h. Behaviour marked "observed" was seen on the original engine; the rest follows the public handbook or, where that is silent, the name.
local P, N = ...
local image, screen, IM, type, mtype, select, error = image, screen, P.image, type, math.type, select, error
local is, cv, vision = image.is, cv, N.vision

local function kind(n, i, ...) if n < i then return 'no value' end local v = (select(i, ...)) local t = type(v) return t == 'number' and mtype(v) or t end
local function bad(i, arg, fn, want, got) error(("bad argument #%d%s to '%s' (%s expected, got %s)"):format(i, arg and '(' .. arg .. ')' or '', fn, want, got), 3) end
local function alias(t, from, ...) for _, k in ipairs { ... } do t[k] = t[from] end end

-- ---------- image.* ----------
function image.type(v) if not is(v) then return nil end return N.is_destroyed(v) and 'destroyed image' or 'image' end
image.is_two_color_in_offset, image.load_pixels_data, image.load_matrix = N.two_color, N.load_pixels, N.load_matrix
for _, k in ipairs { 'load_cgimage', 'load_uiimage', 'release_cgimage', 'release_uiimage' } do image[k] = N[k] end

-- ---------- img:* ----------
IM.is_destroyed, IM.to_matrix, IM.new_cgimage, IM.new_uiimage = N.is_destroyed, N.to_matrix, N.new_cgimage, N.new_uiimage
alias(IM, 'turn_upondown', 'turn_upsidedown') alias(IM, 'binaryzation', 'binarization') alias(IM, 'get_color', 'color_of_point') alias(IM, 'is_colors', 'is_color')
function IM.binarize(self, ...) if select('#', ...) == 0 then bad(1, nil, 'binarize', 'table', 'no value') end return self:binaryzation((...)) end
alias(IM, 'cv_binaryzation', 'cv_binarization', 'cv_binarize')
function IM.cv_binaryzation_copy(self, ...) local c, e = self:copy() if not c then return nil, e end return c:cv_binaryzation(...) end
alias(IM, 'cv_binaryzation_copy', 'cv_binarization_copy', 'cv_binarize_copy')
-- Shrinking averages, enlarging interpolates near the pixel borders: cv_resize gave exactly these pixels in the original. Its resize goes through Core Graphics and differs by a few levels.
local resized, take = N.resize, P.img_take
function IM.cv_resize_copy(self, w, h) return resized(self, w, h, 'cv_resize') end
function IM.resize_copy(self, w, h) return resized(self, w, h, 'resize') end
function IM.cv_resize(self, w, h) local n, e = resized(self, w, h, 'cv_resize') if not n then return nil, e end return take(self, n) end
function IM.resize(self, w, h) local n, e = resized(self, w, h, 'resize') if not n then return nil, e end return take(self, n) end
IM.save_to_album_safe = IM.save_to_album

-- OCR: Apple Vision answers for every engine name; tesseract and Paddle models are not part of the app.
local LANG = { eng = 'en-US', chi_sim = 'zh-Hans', chi_tra = 'zh-Hant', jpn = 'ja-JP', kor = 'ko-KR', ppocr_ch = 'zh-Hans', ppocr_en = 'en-US' }
local function engine(name) return function(self, o, bin) local t = {} if type(o) == 'table' then for k, v in pairs(o) do t[k] = v end else t.lang = o end t.engine, t.lang = name, LANG[t.lang] or t.lang return self:ocr_text(t, name ~= 'apple' and bin or nil) end end
IM.apple_ocr, IM.tess_ocr, IM.paddle_ocr = engine('apple'), engine('tesseract'), engine('paddle')
do                                                                                              -- the model names of the other engines are no Vision languages
  local ocr = IM.ocr_text
  function IM.ocr_text(self, o, bin)
    if type(o) == 'string' and LANG[o] then o = { engine = 'text', lang = LANG[o] } elseif type(o) == 'table' and LANG[o.lang] then local t = {} for k, v in pairs(o) do t[k] = v end t.lang, t.engine = LANG[o.lang], o.engine or 'text' o = t end
    return ocr(self, o, bin)
  end
end

-- Vision requests (iOS/CompatImage.swift): (kind, image, options, second image) -> result table | nil, reason
local function ask(what, self, options, other) local r, e = vision(what, self, options and json.encode(options) or '{}', other) if not r then return nil, e end return json.decode(r) end
function IM.qr_scan(self) local r, e = ask('codes', self) if not r then return {}, e end return r.list end
-- -> list of { left top, right top, left bottom, right bottom: x, y each }, list of { payload = the same numbers, confidence =, center = { x, y }, bounding_box = { left, top, right, bottom } }
function IM.detect_rectangles(self, options) local r, e = ask('rectangles', self, type(options) == 'table' and options or nil) if not r then return nil, e end
  local plain, detail = {}, {}
  for i, q in ipairs(r.list) do
    local a, b, c, d = q.points[1], q.points[2], q.points[3], q.points[4]                         -- clockwise from the top left
    plain[i] = { a.x, a.y, b.x, b.y, d.x, d.y, c.x, c.y }
    local l, t, u, v = math.min(a.x, b.x, c.x, d.x), math.min(a.y, b.y, c.y, d.y), math.max(a.x, b.x, c.x, d.x), math.max(a.y, b.y, c.y, d.y)
    detail[i] = { payload = { table.unpack(plain[i]) }, confidence = q.confidence + 0.0, center = { (l + u) / 2, (t + v) / 2 }, bounding_box = { l, t, u, v } }
  end return plain, detail end
-- -> how this picture has to be moved to lie on `other`, as Vision counts: a, b, c, d, tx, ty of the transformation (y upwards), dx, dy the same distances
function IM.apple_register_translation(self, other) if not is(other) then bad(1, nil, 'apple_register_translation', 'image_object', type(other) == 'nil' and 'no value' or type(other)) end
  local r, e = ask('translation', self, nil, other) if not r then return nil, e end local w, h = other:size() local x, y = -r.x + 0.0, r.y + 0.0
  return { a = 1.0, b = 0.0, c = 0.0, d = 1.0, tx = x, ty = y, dx = x, dy = y, confidence = 100.0, width = w, height = h } end

-- ---------- matrix_dict, dm_* ----------
do
  local D, new, read = N.mdict_methods(), matrix_dict.new, file.read
  function D:dump() local o = {} for i = 1, self:count() do o[i] = self:line(i) end return table.concat(o, '\n') end
  function D:copy() local d = new() d:add_with_string(self:dump()) return d end
  function D:add_with_dict(other) if not pcall(D.count, other) then bad(1, nil, 'add_with_dict', 'matrix_dict_object', other == nil and 'no value' or type(other)) end return (self:add_with_string(other:dump())) end
  function D:add_with_file(path) if type(path) ~= 'string' then bad(1, nil, 'add_with_file', 'string', path == nil and 'no value' or type(path)) end local s = read(path) return s and (self:add_with_string(s)) or 0 end
  function matrix_dict.load_file(path) if type(path) ~= 'string' then bad(1, nil, 'matrix_dict.load_file', 'string', path == nil and 'no value' or type(path)) end local s, e = read(path) if not s then return nil, ("cannot open file '%s': %s"):format(path, tostring(e)) end return matrix_dict.load_string(s) end
  -- (dictionary, text[, similarity]) -> x, y, places: the text is looked for in what dm_ocr reads, over the ends of lines too. XtouchPR's own forms give the similarity or options second.
  local find, ocr = IM.dm_find_str, IM.dm_ocr
  function IM.dm_ocr(self, dict, sim, ...) if not tonumber(sim) then sim = nil end return ocr(self, dict, sim, ...) end
  function IM.dm_find_str(self, dict, text, sim)
    if type(text) ~= 'string' and text ~= nil then return find(self, dict, text, sim) end
    local all, places = IM.dm_ocr(self, dict, sim) if not text or text == '' then return -1, -1, {} end
    local at, line, spans = 1, nil, {} for i, p in ipairs(places) do if line and p.line ~= line then at = at + 1 end line = p.line spans[i] = { at, at + #p.word - 1 } at = at + #p.word end      -- one byte between lines
    local a, b = all:find(text, 1, true) if not a then return -1, -1, {} end local hit = {} for i, p in ipairs(places) do if spans[i][2] >= a and spans[i][1] <= b then hit[#hit + 1] = p end end
    if not hit[1] then return -1, -1, {} end return hit[1].x, hit[1].y, hit
  end
end

-- find_image: argument errors in the original's words, for pictures and for the screen
local function searched(fn, small, o, ...)
  local function wrong(i, arg, want, v) error(("bad argument #%d(%s) to '%s' (%s expected, got %s)"):format(i, arg, fn, want, type(v) == 'number' and mtype(v) or type(v)), 4) end
  if type(small) == 'string' then local pic = not small:find('%z') and image.load_file(small) or image.load_data(small) if not pic then error(("bad argument #1(image) to '%s' (string.image expected, got invalid image data)"):format(fn), 3) end small = pic end
  if not is(small) then wrong(1, 'image', 'string.image', small) end
  if type(o) == 'table' then
    for _, k in ipairs { 'confidence_threshold', 'downscale' } do local v = o[k] if v ~= nil and not tonumber(v) then wrong(2, 'options.' .. k, 'opt.number.nil', v) end end
    local m = o.mask if m ~= nil then
      if not is(m) then error("bad argument #3 to 'cv_find_image' (field `mask` must be a image_object)", 3) end
      local w, h = m:size() local a, b = small:size() if w ~= a or h ~= b then error("bad argument #3 to 'cv_find_image' (the mask image size must be exactly the same as the template image.)", 3) end end
  elseif o ~= nil and not tonumber(o) then wrong(2, 'options', 'opt.number.table', o) end
  for i = 1, select('#', ...) do local v = (select(i, ...)) if i < 5 and v ~= nil then local n = tonumber(v) if not n or n ~= math.floor(n) then wrong(i + 2, ({ 'start_x', 'start_y', 'end_x', 'end_y' })[i], 'opt.integer.nil', v) end end end
  return small
end
do
  local find = IM.find_image
  local function two(x, y) if y == nil then return x end return x, y end                            -- without the confidence, or the list of find_all
  function IM.find_image(self, small, ...) if select('#', ...) == 0 and is(small) then return two(find(self, small)) end return two(find(self, searched(':find_image', small, ...), ...)) end
  -- (template[, options]) -> x, y, confidence of the best place, however bad it is
  function IM.cv_find_image(self, small, o)
    if type(o) ~= 'table' then o = nil end local w, h = self:size() local a, b = small:size() if w < a or h < b then return nil, 'cv_find_image: mẫu lớn hơn ảnh' end
    if o then small = searched('cv_find_image', small, o) if not o.find_all then local t = {} for k, v in pairs(o) do t[k] = v end t.confidence_threshold = -1e9 o = t end end
    return find(self, small, o or -1e9)
  end
end

-- image.cv: the original's module (matrices, OpenCV names) is separate from the engine's own global `cv`, which works on pictures. Loaded on first use.
local module
local function mats() if not module then module = N.load_cv { cv = cv, is = is, take = take, image = image } end return module end
package.preload['image.cv'] = mats
local models
for _, name in ipairs { 'image.tess_ocr', 'ddddocr', 'captcha_recognizer', 'yolo_backend_common' } do
  package.preload[name] = function(...)                                    -- before files of the same name: the original's own copies lie in the shared home folder and need its engine
    if not models then models = N.load_models { image = image, is = is, cv = mats } end return models[name]
  end
end
function IM.cv_to_mat(self) return mats().from_image(self) end
IM.cv_find_image_old = IM.cv_find_image
-- The second argument, checked with the original's words. cv_find_shapes also takes a picture: its shapes are the ones to look for.
for name, want in pairs { compare_image = 'image_object', find_image = 'image_object', find_image_old = 'image_object', detect_templates = 'table', find_shapes = 'image_object' } do
  local f = IM['cv_' .. name]
  IM['cv_' .. name] = function(self, other, ...)
    if name == 'find_shapes' and is(other) then other = other:cv_to_shapes(...) elseif not (is(other) or want == 'table' and type(other) == 'table' or name == 'find_shapes' and type(other) == 'table') then
      error(("bad argument #2 to 'image.cv.%s' (%s expected, got %s)"):format(name, want, other == nil and 'no value' or type(other)), 2) end
    return f(self, other, ...)
  end
end
-- (polygon[, options]) -> the places where this shape is found, best first: cv_find_shapes for a single shape
function IM.cv_find_polygon(self, polygon, options)
  if type(polygon) ~= 'table' then error(("bad argument #2 to 'image.cv.find_polygon' (table expected, got %s)"):format(polygon == nil and 'no value' or type(polygon)), 2) end
  local found, picture = self:cv_find_shapes({ polygon }, options) if not found then return nil, picture end local list = found[1] table.sort(list, function(a, b) return a.diff_score < b.diff_score end) return list, picture
end

-- ---------- screen.* ----------
screen.ORIENTATION_HOME_ON_BOTTOM, screen.ORIENTATION_HOME_ON_RIGHT, screen.ORIENTATION_HOME_ON_LEFT, screen.ORIENTATION_HOME_ON_TOP = 0, 1, 2, 3
alias(screen, 'is_keeped', 'is_kept') alias(screen, 'is_colors', 'is_color') alias(screen, 'orientation', 'current_init_orien')
screen.capture2, screen.capture3 = screen.image, screen.image                                   -- other ways to take the same picture
function screen.is_window_surface_fallback() return false end
function screen.surfbytes() local o = screen.init(0) local im = screen.image() screen.init(o) local a, b, c, d = N.surface(im) im:destroy() return a, b, c, d end      -- the panel's own orientation
do
  local find, unrotate = P.img_find_image, screen.unrotate_xy
  function screen.find_image(...)
    if select('#', ...) == 0 then bad(1, 'image', 'screen.find_image', 'string.image', 'no value') end
    local small, frame = searched('screen.find_image', ...), screen.image() local x, y = find(frame, small, select(2, ...)) frame:destroy() if y == nil then return x end return x, y
  end
  function screen.unrotate_xy(...)
    local n = select('#', ...) for i, a in ipairs { 'x', 'y', 'orien' } do local v = (select(i, ...)) if n < i or not tonumber(v) then bad(i, a, 'screen.unrotate_xy', i < 3 and 'number' or 'integer', kind(n, i, ...)) end end
    return unrotate(...)
  end
end
-- Lists of points for is_colors/find_color, checked once. A list with a mistake ends the result; its position is the second value.
function screen.compile(groups)
  if type(groups) ~= 'table' then error("bad argument #1 to 'screen.compile' (table as {{{x:integer, y:integer, color:integer[, color_sim:integer]}, ...}, ...} or table as {{{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...}, ...} expected)", 2) end
  local out = {}
  for i, points in ipairs(groups) do
    local copy = {} if type(points) ~= 'table' or #points == 0 then return out, i end
    for k, p in ipairs(points) do
      local c = type(p) == 'table' and p[3] if not c or type(p[1]) ~= 'number' or type(p[2]) ~= 'number' or type(type(c) == 'table' and c[1] or c) ~= 'number' then return out, i end
      copy[k] = { p[1], p[2], type(c) == 'table' and { c[1], c[2] } or c, p[4] }
    end
    out[i] = copy
  end
  return out
end
