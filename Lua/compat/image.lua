-- Images, screen, OCR, models. See compat.h. Behaviour marked "observed" was seen on the original engine; the rest follows the public handbook or, where that is silent, the name.
local P, N = ...
local error = P.error                                                    -- names functions as the calling line does (Lua/handbook/handbook.lua)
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
-- Arguments in the original's words (P.argue): the object first, then what the function wants.
local argue = P.argue
local method = N.entry P.inside = N.inside                                -- (C function around a Lua one) -> that one
local function named(v, none) return none and 'no value' or is(v) and 'image_object' or type(v) end
local function living(self, n, full, cv_) if not is(self) then argue(1, 'image_object expected, got ' .. named(self, n < 1), full) end if N.is_destroyed(self) then argue(1, ((full or cv_) and 'self' or 'the image') .. ' has been destroyed', full) end return self end
local function number(i, v, none, full) if not tonumber(v) then argue(i, 'number expected, got ' .. named(v, none), full) end return tonumber(v) end
local function whole(i, v, none, full) v = number(i, v, none, full) if v % 1 ~= 0 then argue(i, 'number has no integer representation', full) end return v // 1 | 0 end
do
  local tab, cv_bin = IM.binaryzation, IM.cv_binaryzation
  local function some(name, ...)                                                  -- binaryzation names itself
    local self, o = ... if not is(self) then error(("bad self to ':binaryzation' (image_object expected got %s)"):format(named(self, select('#', ...) < 1)), 2) end if N.is_destroyed(self) then error("bad argument #1 to 'binaryzation' (self has been destroyed)", 0) end
    local t = type(o) if o ~= nil and t ~= 'table' and t ~= 'number' and t ~= 'string' then error(("bad argument #1(opt) to ':%s' (number.string.table expected, got %s)"):format(name, type(o) == 'userdata' and 'userdata' or named(o)), 2) end return tab(self, o)
  end
  local function plain_bin(name) return function(...) local self, o = ... if o == nil and select('#', ...) > 1 and is(self) and not N.is_destroyed(self) then error(("bad argument #1(opt) to method '%s' (number.string.table expected, got nil)"):format(name), 2) end return some(name, ...) end end      -- a nil that is written out is an error, nothing at all is not
  IM.binaryzation, IM.binarization = plain_bin 'binaryzation', plain_bin 'binarization'
  IM.binarize = method(function(...) local self, o = ... local n = select('#', ...) living(self, n) if type(o) ~= 'table' and type(o) ~= 'string' then argue(2, 'table expected, got ' .. named(o, n < 2)) end return tab(self, o) end)
  local FULL, COPY = 'image.cv.binarize', 'image.cv.binarization_copy'
  IM.cv_binaryzation = method(function(...) local self, v = ... living(self, select('#', ...), FULL) if v ~= nil then number(2, v, false, FULL) if type(v) ~= 'number' then v = nil end end return cv_bin(self, v) end)      -- a text passes the check but is no threshold
  IM.cv_binaryzation_copy = method(function(...) local self, v = ... living(self, select('#', ...), COPY) if v ~= nil then number(2, v, false, COPY) if type(v) ~= 'number' then v = nil end end local c, e = self:copy() if not c then return nil, e end return cv_bin(c, v) end)
end
alias(IM, 'cv_binaryzation', 'cv_binarization', 'cv_binarize')
alias(IM, 'cv_binaryzation_copy', 'cv_binarization_copy', 'cv_binarize_copy')
-- Shrinking averages, enlarging interpolates near the pixel borders: cv_resize gave exactly these pixels in the original. Its resize is another filter (resize_lanczos in image.c).
local resized, take = N.resize, P.img_take
for name, full in pairs { cv_resize = false, resize = false, resize_copy = false, cv_resize_copy = 'image.cv.resize_copy' } do
  local how, copy = name:match('^cv_') and 'cv_resize' or 'resize', name:find('copy') ~= nil
  IM[name] = method(function(...) local self, w, h = ... local n = select('#', ...) full = full or nil living(self, n, full, how == 'cv_resize') w, h = whole(2, w, n < 2, full), whole(3, h, n < 3, full) local new, e = resized(self, w, h, how) if not new then return nil, e end if copy then return new end return take(self, new) end)
end
do
  local jpeg, save = IM.jpeg_data, IM.save_to_jpeg_file
  IM.jpeg_data = method(function(...) local self, q = ... living(self, select('#', ...)) if q ~= nil then q = number(2, q) end return jpeg(self, q) end)
  IM.save_to_jpeg_file = method(function(...) local self, p, q = ... local n = select('#', ...) living(self, n) if type(p) ~= 'string' and type(p) ~= 'number' then argue(2, 'string expected, got ' .. named(p, n < 2)) end if q ~= nil then q = number(3, q) end return save(self, tostring(p), q) end)
end
IM.save_to_album_safe = IM.save_to_album

-- OCR. Without options, with engine = "apple" or "vision" and with a language name of Vision ("en-US") Apple's Vision reads (Lua/handbook/handbook.lua). Everything else is Tesseract 3.02 as in the original:
-- "eng", {}, engine = "tesseract" or one that does not exist. Observed there: options lang, white_list, black_list, data_path (the folder that holds tessdata) and nothing else, each ignored when it is
-- not text; no psm, no tessedit_*. One row for each letter, with the confidence of its word. engine = "paddle": image_paddle.lua, `lang` is the name of a folder in "models" (ppocr_ch).
-- Ours besides: a language whose file is missing is read by Vision when Vision knows it and the script did not name the engine (Vietnamese: always).
local LANG = { eng = 'en-US', chi_sim = 'zh-Hans', chi_tra = 'zh-Hant', jpn = 'ja-JP', kor = 'ko-KR', vie = 'vi-VN', vi = 'vi-VN', ['vi-VN'] = 'vi-VN', fra = 'fr-FR', deu = 'de-DE', spa = 'es-ES', en = 'en-US' }
local tess, ocr, apples, told = N.tess, IM.ocr_text, nil, false
local paddle                                                                                    -- () -> image_paddle.lua, below
local function of_vision(lang)                                                                    -- the exact names of this device, as the original compares them
  if not lang:find('-', 1, true) then return false end
  if not apples then apples = {} local l = image.vision_supported_recognition_languages() for _, k in ipairs(type(l) == 'table' and l or {}) do apples[k] = true end end return apples[lang] == true
end
local function text(v) return type(v) == 'string' and v or nil end
-- -> text, rows | nil, message to raise | false, options for Vision
local function recognize(im, o, who, named, lang)
  local dir = text(o.data_path) local v, rows, file = tess(im, dir or tostring(XXT_HOME_PATH), lang, text(o.white_list), text(o.black_list), dir ~= nil) if v then return v, rows end
  local known = LANG[lang] or not named and lang:find('^%a+%-%a') and lang
  if file == 'missing' and not dir and known and (not named or known == 'vi-VN') then
    if not told then told = true sys.log(who .. ': there is no ' .. lang .. '.traineddata in tessdata, Apple Vision reads instead') end return false, { engine = '\1lines', lang = known, white_list = text(o.white_list) }
  end
  if not file then return nil, (who == '' and '' or who .. ' ') .. tostring(rows) end if file == 'damaged' then sys.log(who .. ': ' .. lang .. '.traineddata: ' .. rows) end      -- or made for version 4: the message below does not say so
  return nil, (who == '' and '' or who .. ' ') .. ('load `%s/tessdata/%s.traineddata` failed.'):format(dir or tostring(XXT_HOME_PATH), lang)
end
local BIN = { number = true, string = true, table = true, boolean = true, ['nil'] = true }
-- name: how the original calls the function in its messages, nth: place of the options among the arguments
local function read(im, o, bin, name, nth)
  local t, quoted = type(o), nth == 1 and "'" .. name .. "'" or name
  if o ~= nil and t ~= 'table' and t ~= 'string' and t ~= 'number' then return nil, ("bad argument #%d(lang) to '%s' (opt.string.table expected, got %s)"):format(nth, name, t) end
  if not BIN[type(bin)] then return nil, ("bad argument #%d(binopt) to '%s' (opt.number.string.table.boolean expected, got %s)"):format(nth + 1, name, type(bin)) end
  if type(bin) == 'string' then local l = {} for one in (bin .. ','):gmatch('(.-),') do local c, d = one:match('^%s*(%x+)%s*%-%s*(%x+)%s*$') if c then l[#l + 1] = { tonumber(c, 16) & 0xffffff, tonumber(d, 16) & 0xffffff } else return nil, ("bad argument #%d(binopt) to '%s' (string as `XXXXXX-XXXXXX,...` expected, got `%s`)"):format(nth + 1, name, bin) end end bin = l end
  if o == nil then return false end if t ~= 'table' then o = { lang = t == 'number' and tostring(o) or o } end
  local engine, lang = o.engine, o.lang engine = type(engine) == 'string' and engine:lower() or engine ~= nil and '' or nil
  if engine == 'apple' or engine == 'vision' or engine == nil and (type(lang) == 'table' or type(lang) == 'string' and of_vision(lang)) then return false, o end
  if engine == 'paddle' and lang ~= nil and type(lang) ~= 'string' then return nil, ("%s '%s' paddle engine `lang` must be a string"):format(quoted, name) end
  if engine ~= 'paddle' and (not tess or engine == '\1lines') then if type(lang) ~= 'table' and LANG[lang] then local c = {} for k, v in pairs(o) do c[k] = v end c.lang, c.engine = LANG[lang], engine or '\1lines' o = c end return false, o end
  if lang ~= nil and type(lang) ~= 'string' then return nil, quoted .. ' tesseract engine `lang` must be a string' end
  if N.is_destroyed(im) and bin then error("bad argument #1 to 'copy' (the image has been destroyed)", 0) end if N.is_destroyed(im) then return nil, quoted .. " bad argument #1 to 'tess_ocr' (the image has been destroyed)" end
  local one = im
  if bin then local e one, e = im:copy() if not one then return nil, e end if bin == true then one:cv_binaryzation() elseif type(bin) == 'number' then one:cv_binaryzation(bin) elseif not pcall(one.binaryzation, one, bin) then one:binaryzation {} end end      -- entries that are no colours match nothing
  if engine == 'paddle' then local v, rows = paddle().read(one, lang, tonumber(o.downscale)) if one ~= im then one:destroy() end if not v then return nil, ("%s '%s' paddle engine %s"):format(quoted, name, rows) end return v, rows end
  local v, rows = recognize(one, o, quoted, engine == 'tesseract', lang or 'eng') if one ~= im then one:destroy() end return v, rows
end
P.ocr_read = read                                                                      -- for screen.ocr_text
-- `async`: the original works on while the script goes on and gives an object that answers is_done() and results(). Here the work is done when the object is made, so is_done() is true from the start.
local function request(name, global)
  local held, M = setmetatable({}, { __mode = 'k' }), {} local mt = { __index = M, __name = name, __gc = function(o) if held[o] then held[o] = false end end } _G['___f___' .. global .. '___index'] = M      -- the original names the method table in a global (observed 1.3.8-20261225; "ocrm" is its spelling)
  local function live(self, fn) local r = held[self] if r then return r end error(("calling '%s' on bad self (%s)"):format(fn, r == false and 'the ' .. name .. ' has been destroyed' or name .. ' expected, got ' .. (self == nil and 'no value' or type(self))), 3) end
  function M.is_done(self) live(self, 'is_done') return true end
  function M.results(self) local r = live(self, 'results') return table.unpack(r, 1, r.n) end
  function M.destroy(self) if held[self] == nil then live(self, 'destroy') end held[self] = false end
  function M.is(v) return held[v] ~= nil end
  return function(...) local r = N.object(mt) held[r] = table.pack(...) return r end
end
local ocr_request, rectangles_request = request('apple_ocr_request_object', 'apple_ocrm_request'), request('detect_rectangles_request_object', 'detect_rectangles_request')
local function waits(o) return type(o) == 'table' and (o.async == true or type(o.async) == 'number' and o.async ~= 0) end
local function by_vision(self, o, bin) if waits(o) then return ocr_request(ocr(self, o, bin)) end return ocr(self, o, bin) end P.ocr_request, P.ocr_waits = ocr_request, waits      -- screen.ocr_text
function IM.ocr_text(...) local self, o, bin = ... if not is(self) then error(("bad self to ':ocr_text' (image_object expected got %s)"):format(named(self, select('#', ...) < 1)), 2) end local v, rows = read(self, o, bin, ':ocr_text', 1) if v == nil then error(rows, 2) end if v then return v, rows end return by_vision(self, rows, bin) end
local function engine(name) return function(self, o, bin) local t = {} if type(o) == 'table' then for k, v in pairs(o) do t[k] = v end else t.lang = o end t.engine, t.lang = name, LANG[t.lang] or t.lang return by_vision(self, t, name ~= 'apple' and bin or nil) end end
local by_tess = engine('tesseract') IM.apple_ocr = engine('apple')
IM.tess_ocr = function(...) if not is((...)) then error(("bad argument #1 to 'tess_ocr' (image_object expected, got %s)"):format(select('#', ...) < 1 and 'no value' or type((...))), 2) end return by_tess(...) end
if tess then
  local whom = "'image.tess_ocr.tess_ocr' (string expected, got %s)"
  IM.tess_ocr = method(function(...)                                                             -- only (image, language or options): a third argument had no effect
    local self, o = ... living(self, select('#', ...), 'image.tess_ocr.tess_ocr', true) local t = type(o) if o ~= nil and t ~= 'table' and t ~= 'string' and t ~= 'number' then error(('bad argument #2 to ' .. whom):format(t), 2) end
    local set = t == 'table' and o or { lang = o } local lang = set.lang if lang ~= nil and type(lang) ~= 'string' and type(lang) ~= 'number' then error(('bad argument #-1 to ' .. whom):format(type(lang)), 2) end
    local v, rows = recognize(self, set, '', true, tostring(lang or 'eng')) if v == nil then error(rows, 2) end if v then return v, rows end return ocr(self, rows)
  end)
end

-- Vision requests (iOS/CompatImage.swift): (kind, image, options, second image) -> result table | nil, reason
local function ask(what, self, options, other) local r, e = vision(what, self, options and json.encode(options) or '{}', other) if not r then return nil, e end return json.decode(r) end
-- Asked of the original on 2026-12-27: { { result = text, type = "QRCODE" | "CODE128" | "CODE39" | "CODE93" | "EAN13" | "EAN8" | "DATABAR" }, … }, the lowest code first and in one row the one on the right; qr_decode is the first QR code of
-- that list. UPC-A and UPC-E are given as their EAN-13. A code of lines counts once however often Vision reports it. Ours besides: the kinds the original does not read (DATAMATRIX, AZTEC, PDF417, I25, CODABAR…).
local KIND = { QR = 'QRCODE', UPCE = 'EAN13', GS1DataBar = 'DATABAR', GS1DataBarExpanded = 'DATABAREXP', GS1DataBarLimited = 'DATABAR', ITF14 = 'I25' }
local FLAT = { QRCODE = true, AZTEC = true, DATAMATRIX = true, PDF417 = true, MICROQR = true, MICROPDF417 = true }
local function ean13(s)                                                                           -- the eight digits of UPC-E written out
  local n, d, k, check = s:match('^(%d)(%d%d%d%d%d)(%d)(%d)$') if not n then return s end k = tonumber(k)
  local body = k < 3 and d:sub(1, 2) .. k .. '0000' .. d:sub(3) or k == 3 and d:sub(1, 3) .. '00000' .. d:sub(4) or k == 4 and d:sub(1, 4) .. '00000' .. d:sub(5) or d .. '0000' .. k return '0' .. n .. body .. check
end
local function codes(self, options)
  local r, e = ask('codes', self, options) if not r then return nil, e end local list, seen, o = r.list, {}, {}
  table.sort(list, function(a, b) return a.y > b.y end) for i, c in ipairs(list) do local up = list[i - 1] c.row = not up and 1 or up.y - c.y > 8 and up.row + 1 or up.row end
  table.sort(list, function(a, b) if a.row ~= b.row then return a.row < b.row end if a.x ~= b.x then return a.x > b.x end return a.text < b.text end)
  for _, c in ipairs(list) do
    local kind = KIND[c.kind] or c.kind:match('^Code39') and 'CODE39' or c.kind:match('^Code93') and 'CODE93' or c.kind:match('^I2of5') and 'I25' or c.kind:upper() local text = c.kind == 'UPCE' and ean13(c.text) or kind == 'DATABAR' and #c.text == 14 and '01' .. c.text or c.text
    if FLAT[kind] or not seen[kind .. text] then seen[kind .. text] = true o[#o + 1] = { result = text, type = kind } end
  end
  return o, #list
end
IM.qr_scan = method(function(...) local self = living((...), select('#', ...)) local r, e = codes(self) if not r then return {}, e end return r end)
do
  local old = IM.qr_decode                                                                       -- Vision needs a quarter of the time when it looks for QR codes alone; only the order of several depends on the other codes
  IM.qr_decode = method(function(...) local self = ... if not is(self) or N.is_destroyed(self) then return old(...) end local r, found = codes(self, { only = 'QR' }) if r and found > 1 then r = codes(self) end if not r then return old(...) end for _, c in ipairs(r) do if c.type == 'QRCODE' then return c.result end end return nil end)
end
-- -> list of { left top, right top, left bottom, right bottom: x, y each }, list of { payload = the same numbers, confidence =, center = { x, y }, bounding_box = { left, top, right, bottom } }
-- options: left, top, right, bottom (the last column and row are left out, as in the original), maxCount 1, minSize 0.2, minRatio 0.1, maxRatio 1, quadTolerance 30, confidence 0
local function rectangles(self, o)
  o = type(o) == 'table' and o or {} local W, H = self:size() local function num(k, d) local v = o[k] if v == nil then return d end return tonumber(v) or bad(-1, nil, 'detect_rectangles', 'number', type(v)) end
  local x, y, u, v = num('left', 0) // 1 | 0, num('top', 0) // 1 | 0, num('right', W - 1) // 1 | 0, num('bottom', H - 1) // 1 | 0
  if x < 0 or y < 0 or u >= W or v >= H or u <= x or v <= y then error(('invalid region (left:%d, top:%d, right:%d, bottom:%d) for image size (%d, %d)'):format(x, y, u, v, W, H), 0) end
  local most = num('maxCount', 1) // 1 | 0 local given = { maximum_observations = most > 0 and most or 1, minimum_size = num('minSize', 0.2), minimum_aspect_ratio = num('minRatio', 0.1), maximum_aspect_ratio = num('maxRatio', 1), quadrature_tolerance = num('quadTolerance', 30), minimum_confidence = num('confidence', 0) }
  local part = self:crop(x, y, u - 1, v - 1) local r, e = ask('rectangles', part, given) part:destroy() if not r then return nil, e end
  local plain, detail = {}, {}
  for i, q in ipairs(r.list) do for _, p in ipairs(q.points) do p.x, p.y = p.x + x, p.y + y end
    local a, b, c, d = q.points[1], q.points[2], q.points[3], q.points[4]                         -- clockwise from the top left
    plain[i] = { a.x, a.y, b.x, b.y, d.x, d.y, c.x, c.y }
    local l, t, u, v = math.min(a.x, b.x, c.x, d.x), math.min(a.y, b.y, c.y, d.y), math.max(a.x, b.x, c.x, d.x), math.max(a.y, b.y, c.y, d.y)
    detail[i] = { payload = { table.unpack(plain[i]) }, confidence = q.confidence + 0.0, center = { (l + u) / 2, (t + v) / 2 }, bounding_box = { l, t, u, v } }
  end return plain, detail end
function IM.detect_rectangles(self, o) if type(o) == 'table' and o.async == true then return rectangles_request(rectangles(self, o)) end return rectangles(self, o) end
-- -> how this picture has to be moved to lie on `other`, as Vision counts: a, b, c, d, tx, ty of the transformation (y upwards), dx, dy the same distances
function IM.apple_register_translation(self, other) if not is(other) then bad(1, nil, 'apple_register_translation', 'image_object', type(other) == 'nil' and 'no value' or type(other)) end
  local w, h, W, H = self:size() W, H = other:size() local u, v = math.min(w, W), math.min(h, H)                                                                        -- of two sizes: the middle of both, as large as the smaller one
  local function middle(i, a, b) if a == u and b == v then return i:copy() end local x, y = (a - u) // 2, (b - v) // 2 return i:crop(x, y, x + u - 1, y + v - 1) end local one, two = middle(self, w, h), middle(other, W, H)
  local r, e = ask('translation', one, nil, two) one:destroy() two:destroy() if not r or not r.x then return nil, e or 'no transformation' end w, h = u, v local x, y = r.x == 0 and -0.0 or -r.x + 0.0, r.y == 0 and 0.0 or r.y + 0.0
  return { a = 1.0, b = 0.0, c = 0.0, d = 1.0, tx = x, ty = y, dx = x, dy = y, confidence = 100.0, width = w, height = h } end

-- ---------- matrix_dict, dm_* ----------
do
  local D, new, read = N.mdict_methods(), matrix_dict.new, file.read local remove, count, line, load = D.remove, D.count, D.line, matrix_dict.load_string
  local function got(v, none) return none and 'no value' or is(v) and 'image_object' or type(v) end
  local function dict(v, i, none) if not pcall(count, v) then argue(i, 'matrix_dict_object expected, got ' .. got(v, none)) end return v end
  local function text(v, i, none) if type(v) ~= 'string' and type(v) ~= 'number' then argue(i, 'string expected, got ' .. got(v, none)) end return tostring(v) end
  local function dump(d) local o = {} for i = 1, count(d) do o[i] = line(d, i) end return table.concat(o, '\n') end
  D.remove = method(function(...) local d, v = ... local n = select('#', ...) dict(d, 1, n < 1) return remove(d, text(v, 2, n < 2)) end)
  D.dump = method(function(...) return dump(dict((...), 1, select('#', ...) < 1)) end)
  D.copy = method(function(...) local d = dict((...), 1, select('#', ...) < 1) local c = new(d) c:add_with_string(dump(d)) return c end)      -- new(d): as many buckets, which gives the order of the original's copy
  D.add_with_dict = method(function(...) local d, other = ... local n = select('#', ...) dict(d, 1, n < 1) return (d:add_with_string(dump(dict(other, 2, n < 2)))) end)
  D.add_with_file = method(function(...) local d, path = ... local n = select('#', ...) dict(d, 1, n < 1) local s = read(text(path, 2, n < 2)) return s and (d:add_with_string(s)) or 0 end)
  matrix_dict.load_file = method(function(...) local path = text((...), 1, select('#', ...) < 1) local s, e = read(path) if not s and file.exists(path) == 'directory' then s = '' end if not s then return nil, ("cannot open file '%s': %s"):format(path, tostring(e)) end return load(s) end)
  -- (dictionary, text[, similarity]) -> x, y, places: the text is looked for in what dm_ocr reads, over the ends of lines too; a table in third place counts for nothing, as in the original. XtouchPR's own forms give the similarity or options second.
  local find, ocr = IM.dm_find_str, IM.dm_ocr
  -- sim: a number, or { sim =, nms = false keeps matches that lie on each other, nms_threshold = }
  IM.dm_ocr = method(function(self, d, sim) living(self, self == nil and 0 or 1) dict(d, 2, d == nil) local over if type(sim) == 'table' then over = sim.nms == false and 1 or tonumber(sim.nms_threshold) if over == 0 then over = 1 end sim = sim.sim end return ocr(self, d, tonumber(sim), over) end)
  IM.dm_find_str = method(function(self, dict_, text, sim)
    living(self, self == nil and 0 or 1) local dict = dict(dict_, 2, dict_ == nil) if type(text) == 'number' and sim == nil then text = tostring(text) end if type(text) ~= 'string' and text ~= nil then return find(self, dict, text, sim) end
    local all, places = ocr(self, dict, tonumber(sim)) if not text or text == '' then return -1, -1, {} end
    local at, line, spans = 1, nil, {} for i, p in ipairs(places) do if line and p.line ~= line then at = at + 1 end line = p.line spans[i] = { at, at + #p.word - 1 } at = at + #p.word end      -- one byte between lines
    local a, b = all:find(text, 1, true) if not a then return -1, -1, {} end local hit = {} for i, p in ipairs(places) do if spans[i][2] >= a and spans[i][1] <= b then hit[#hit + 1] = p end end
    if not hit[1] then return -1, -1, {} end return hit[1].x, hit[1].y, hit
  end)
end

-- find_image: argument errors in the original's words, for pictures and for the screen
local function searched(fn, small, o, ...)
  local function wrong(i, arg, want, v) error(("bad argument #%d(%s) to '%s' (%s expected, got %s)"):format(i, arg, fn, want, type(v) == 'number' and mtype(v) or v == 'nan' and v or type(v)), 4) end
  if o ~= o then wrong(2, 'options', 'opt.number.table', 'nan') end
  if type(o) == 'table' then
    for _, k in ipairs { 'confidence_threshold', 'downscale' } do local v = o[k] if v ~= nil and not tonumber(v) then wrong(2, 'options.' .. k, 'opt.number.nil', v) end end
    if o.find_all ~= nil and type(o.find_all) ~= 'boolean' then wrong(2, 'options.find_all', 'opt.boolean', o.find_all) end
  elseif o ~= nil and not tonumber(o) then wrong(2, 'options', 'opt.number.table', o) end
  for i = 1, select('#', ...) do local v = (select(i, ...)) if i < 5 and v ~= nil then local n = tonumber(v) if not n or n ~= math.floor(n) then wrong(i + 2, ({ 'start_x', 'start_y', 'end_x', 'end_y' })[i], 'opt.integer.nil', v) end end end
  if type(small) == 'string' then local pic = not small:find('%z') and image.load_file(small) or image.load_data(small) if not pic then error(("bad argument #1(image) to '%s' (string.image expected, got %s)"):format(fn, small == '' and 'invalid length base64 string' or 'invalid image data'), 3) end small = pic end
  if not is(small) then error(("bad argument #1(image) to '%s' (string.image expected, got %s)"):format(fn, small == nil and (fn == 'screen.find_image' and 'nil' or 'no value') or type(small)), 3) end
  if N.is_destroyed(small) then error("bad argument #1 to 'size' (the image has been destroyed)", 3) end
  if type(o) == 'table' then
    local m = o.mask if m ~= nil then
      if not is(m) then error("bad argument #3 to 'cv_find_image' (field `mask` must be a image_object)", 3) end
      local w, h = m:size() local a, b = small:size() if w ~= a or h ~= b then error("bad argument #3 to 'cv_find_image' (the mask image size must be exactly the same as the template image.)", 3) end end
  end
  return small
end
do
  local find, search = IM.find_image, nil
  local function two(x, y) if y == nil then return x end return x, y end                            -- without the confidence, or the list of find_all
  function IM.find_image(...) local self, small = ... if not is(self) then error(("bad self to ':find_image' (image_object expected got %s)"):format(named(self, select('#', ...) < 1)), 2) end if N.is_destroyed(self) then error("bad argument #1 to 'size' (the image has been destroyed)", 0) end if small == nil and select('#', ...) > 1 then error("bad argument #1(image) to ':find_image' (string.image expected, got nil)", 2) end return search(self, small, select(3, ...)) end
  function search(self, small, ...) if select('#', ...) == 0 and is(small) and not N.is_destroyed(small) then return two(find(self, small)) end return two(find(self, searched(':find_image', small, ...), ...)) end
  -- (template[, options]) -> x, y, confidence of the best place, however bad it is
  function IM.cv_find_image(self, small, o)
    if type(o) ~= 'table' then o = nil end local w, h = self:size() local a, b = small:size() if w < a or h < b then local side = w < a and 'width' or 'height' error(("calling 'cv_find_image' on bad self (self %s < template image %s)"):format(side, side), 3) end
    if o then small = searched('cv_find_image', small, o) if not o.find_all then local t = {} for k, v in pairs(o) do t[k] = v end t.confidence_threshold = -1e9 o = t end end
    return find(self, small, o or -1e9)
  end
end

-- image.cv: the original's module (matrices, OpenCV names) is separate from the engine's own global `cv`, which works on pictures. Loaded on first use.
local module, tools
local function mats() if not module then tools = { cv = cv, is = is, take = take, image = image } module = N.load_cv(tools) paddle() end return tools.raw end                    -- raw: for the engine's own use; module: what a script gets
package.preload['image.cv'] = function() mats() return module end
local pad
function paddle()
  if pad then return pad end mats() if pad then return pad end pad = N.load_paddle { K = tools.K, cv = tools.raw, is = is, image = image, home = function() return tostring(XXT_HOME_PATH) end }
  for _, k in ipairs { 'new_paddle_ocr', 'paddle_ocr_init', 'new_paddle_yolov3', 'paddle_ocr' } do module[k], tools.raw[k] = pad[k], pad[k] end module.new_paddle_yolov3_object_detector = pad.new_paddle_yolov3 return pad
end
IM.paddle_ocr = N.entry(function(...) local self = ...                                                           -- options count for nothing, as in the original
  if not is(self) then error(("bad argument #1 to 'paddle_ocr' (image_object expected, got %s)"):format(select('#', ...) < 1 and 'no value' or type(self)), 3) end if N.is_destroyed(self) then error("calling 'paddle_ocr' on bad self (the image has been destroyed)", 3) end
  local text, rows = paddle().read(self) if not text then error(rows, 3) end return text, rows
end)
local models
for _, name in ipairs { 'image.tess_ocr', 'ddddocr', 'captcha_recognizer', 'yolo_backend_common' } do
  package.preload[name] = function(...)                                    -- before files of the same name: the original's own copies lie in the shared home folder and need its engine
    if not models then models = N.load_models { image = image, is = is, cv = mats } end return models[name]
  end
end
local ncnn_parts
for _, name in ipairs { 'ncnn', 'ssl.clientparams' } do package.preload[name] = function() if not ncnn_parts then ncnn_parts = N.load_ncnn { object = N.object, is = is } end return ncnn_parts[name] end end      -- Lua/compat/image_ncnn.lua
local yolo for _, name in ipairs { 'yolo_onnx', 'yolo_tracker', 'paddleocr_onnx', 'yolo_ncnn', 'paddleocr_ncnn', 'yolo_coreml', 'yolo_profile_runtime' } do package.preload[name] = function() if not yolo then yolo = N.load_yolo { image = image, is = is } end return yolo[name] end end      -- image_yolo.lua, image_yolo_backends.lua
package.preload.paddleocr_ncnn_dict = function() if not yolo then yolo = N.load_yolo { image = image, is = is } end return yolo.paddleocr_ncnn_dict() end      -- made when asked for: 18383 strings
IM.cv_to_mat = method(function(...)
  mats() local self, mode = ... local full = 'image.cv.from_image' if not module.is(self) and not is(self) or is(self) and N.is_destroyed(self) then argue(1, 'expected image_object or cv.mat', full) end
  if mode ~= nil and type(mode) ~= 'string' and type(mode) ~= 'number' then argue(2, 'string expected, got ' .. named(mode), full) end local m = module.from_image(self, mode) return m
end)
IM.cv_find_image_old = IM.cv_find_image
-- The second argument, checked with the original's words.
local function second(name, want, v, i) argue(i or 2, ('%s expected, got %s'):format(want, named(v, v == nil)), 'image.cv.' .. name) end
for name, want in pairs { find_image = 'image_object', find_image_old = 'image_object' } do
  local f = IM['cv_' .. name]
  IM['cv_' .. name] = function(self, other, ...) if not is(other) then second(name, want, other) end local o = (...) if o ~= nil and type(o) ~= 'table' then second(name, 'table', o, 3) end return f(self, other, ...) end
end
-- Pictures looked for by their key points, as measured on the original (1.3.8-20261225, 2026-12-26; the same corners and shares on 37 scenes): every key point of the template goes to the nearest one of
-- the picture; score = 100 * (1 - (d - nearest) / (farthest - nearest)) over the distances d of all pairs; those from score_thresh (90) up give the homography (RANSAC, 3 pixels), at least six of them.
-- confidence = the share of the template's key points they are, so it falls as score_thresh rises, and a template that is not there may be reported when score_thresh is low: judge by the four corners.
-- detector 0 = ORB (default; 5000 points), 1 = SIFT, 2 = SURF, the last two with the library's defaults. Corners are whole pixels, angle that of the upper side in degrees.
do
  local floor, ceil = math.floor, math.ceil
  local function wrong(k, what) argue(2, ('field `%s` must be a %s'):format(k, what), 'image.cv.detect_templates') end
  local function single(v) return (string.unpack('f', string.pack('f', v))) end
  function IM.cv_detect_templates(self, o)
    if type(o) ~= 'table' then second('detect_templates', 'table', o) end
    local kind, need, show = o.detector, o.score_thresh, o.should_visualize if kind == nil then kind = 0 end if need == nil then need = 90 end
    if math.type(kind) ~= 'integer' then wrong('detector', 'integer') end if kind < 0 or kind > 2 then wrong('detector', 'integer in range [0, 2]') end
    need = type(need) ~= 'boolean' and type(need) ~= 'table' and tonumber(need) or wrong('score_thresh', 'number') if show ~= nil and type(show) ~= 'boolean' then wrong('should_visualize', 'boolean') end
    if need < 0 then need = 0 elseif need > 100 then need = 100 end
    local list, out = {}, {} for i = 1, #o do if is(o[i]) then list[#list + 1] = o[i] end end
    local raw = mats() local finder = kind == 1 and module.features2d.sift() or kind == 2 and module.xfeatures2d.surf() or module.features2d.orb { max_features = 5000 } local matcher = module.features2d.bf_matcher(kind > 0 and 'l2' or 'hamming')
    local there, words if list[1] then there, words = finder:detect_and_compute(module.from_image(self)) end
    for index, small in ipairs(list) do
      local here, own_words = finder:detect_and_compute(module.from_image(small)) local a, b = {}, {}
      if here[1] and there[1] then
        local pairs_ = matcher:match(own_words, words) local lo, hi = math.huge, 0 for _, m in ipairs(pairs_) do if m.distance < lo then lo = m.distance end if m.distance > hi then hi = m.distance end end
        for _, m in ipairs(pairs_) do if (hi > lo and 100 * (1 - (m.distance - lo) / (hi - lo)) or 100) >= need then a[#a + 1], b[#b + 1] = here[m.query_idx], there[m.train_idx] end end
      end
      local h = #a > 5 and module.calib3d.find_homography(a, b, { confidence = 0.995 })                 -- as cv::findHomography has it; the command of its own has 0.99
      if h then
        local w, t = small:size() local one, c = { index = index, confidence = #a / #here * 100 }, {}
        for i, p in ipairs { { 0, 0 }, { w, 0 }, { w, t }, { 0, t } } do
          local function row(r) return h:get(r, 0) * p[1] + h:get(r, 1) * p[2] + h:get(r, 2) end local z = row(2) local x, y = 0.0, 0.0 if z ~= 0 then x, y = single(row(0) / z), single(row(1) / z) end
          c[i] = { x, y } one[i] = { x = x < 0 and ceil(x) or floor(x), y = y < 0 and ceil(y) or floor(y) }
        end
        one.angle = math.atan(c[2][2] - c[1][2], c[2][1] - c[1][1]) * 180 / math.pi out[#out + 1] = one
      end
    end
    finder:release() matcher:release() if not show then return out end
    local v = raw.from_image(self) for _, one in ipairs(out) do for i = 1, 4 do v = raw.line(v, one[i], one[i % 4 + 1], 0x000080, 2) end end return out, raw.to_image(v)
  end
end
-- ---------- shapes: borders found by Canny's method, as lists of corners { x =, y = } ----------
do
  local function outline(self, list) local v = image.new(self:size()) v:replace_color(0, 0xFF000000) if not list[1] then return v end local cv = mats() return cv.to_image(cv.draw_contours(cv.from_image(v), list, -1, 0xffffff)) end
  local function given(o, k, default) local v = type(o) == 'table' and o[k] if v == nil or v == false then return default end v = tonumber(v) if not v or v ~= v then error('option ' .. k .. ' must be a number', 4) end return v end
  -- every border from outside to inside; fewer corners when epsilon (percent of the length) is above 0.
  local function borders(self, o, closed, epsilon)
    local cv = mats() local g, blur = cv.cvt_color(self, 'BGRA2GRAY'), given(o, 'blur_size', 3) if blur > 1 then g = cv.gaussian_blur(g, blur) end local e = given(o, 'approx_epsilon', epsilon) / 100
    local list = cv.find_contours(cv.canny(g, given(o, 'canny_threshold1', 100), given(o, 'canny_threshold2', 200)), 'tree', 'simple') if e > 0 then for i, c in ipairs(list) do list[i] = cv.approx_poly_dp(c, e * cv.arc_length(c, closed), closed) end end return list
  end
  -- want(c) -> what to keep of a shape. One that covers the same points as a kept one, as the inner side of a line does, is left out.
  local function single(list, want) local again, out = tools.repeats(), {} for _, c in ipairs(list) do local r = c if want then r = want(c) end if r and not again(c) then out[#out + 1] = r end end return out end
  local function shown(self, o, list, shapes) if type(o) == 'table' and o.should_visualize then return list, outline(self, shapes or list) end return list end
  function IM.cv_to_shapes(self, o) return shown(self, o, single(borders(self, o, type(o) == 'table' and o.closed and true or false, type(o) == 'table' and 0 or 2))) end
  function IM.cv_compare_image(self, other, o)
    if not is(other) then second('compare_image', 'image_object', other) end local w, h = self:size() local a, b = other:size() if w ~= a or h ~= b then error("bad argument #2 to 'image.cv.compare_image' (the two images must have the same size)", 2) end
    local cv = mats() return shown(self, o, cv.find_contours(cv.threshold(cv.cvt_color(cv.absdiff(self, other), 'BGRA2GRAY'), 1, 255, 'binary'), 'external', 'simple'))
  end
  -- (shapes or a picture of them[, options]) -> for each the borders of the same form, with diff_score
  function IM.cv_find_shapes(self, shapes, o)
    if is(shapes) then shapes = borders(shapes, o, type(o) == 'table' and o.closed and true or false, 0) elseif type(shapes) ~= 'table' then second('find_shapes', 'image_object', shapes) end local list = {}
    for _, c in ipairs(shapes) do if type(c) ~= 'table' then error(('attempt to get length of a %s value'):format(type(c)), 0) end local p = {} for i = 1, #c do local q = c[i] local x, y if type(q) == 'table' then x, y = tonumber(q.x), tonumber(q.y) end if x and y then p[#p + 1] = { x = x, y = y } end end if p[1] then list[#list + 1] = p end end
    local cv, out, all = mats(), {}, {} local limit, lo, hi, mode = given(o, 'diff_threshold', 0.001), given(o, 'min_area', -1), given(o, 'max_area', -1), given(o, 'shape_match_mode', 1) if not list[1] then return out end local found = borders(self, o, type(o) == 'table' and o.closed and true or false, 0)
    for i, c in ipairs(list) do
      out[i] = single(found, function(f)
        local a = (lo >= 0 or hi >= 0) and cv.contour_area(f) or 0 if lo >= 0 and a < lo or hi >= 0 and a > hi then return nil end local d = cv.match_shapes(f, c, mode) if d >= limit then return nil end
        local q = { diff_score = d } for k, v in ipairs(f) do q[k] = { x = v.x, y = v.y } end return q
      end) for _, q in ipairs(out[i]) do all[#all + 1] = q end
    end
    return shown(self, o, out, all)
  end
  -- { min_side_length =, max_side_length =, min_area =, max_area = } -> the closed shapes whose sides and area lie within. XtouchPR's own form (polygon[, options]) looks for one shape, best first.
  function IM.cv_find_polygon(self, o, options)
    if type(o) ~= 'table' then second('find_polygon', 'table', o) end if type(o[1]) == 'table' then local found, picture = self:cv_find_shapes({ o }, options) local list = found[1] or {} table.sort(list, function(a, b) return a.diff_score < b.diff_score end) return list, picture end
    local v = {} for i, k in ipairs { 'min_side_length', 'max_side_length', 'min_area', 'max_area' } do v[i] = tonumber(o[k]) if not v[i] then argue(2, ('field `%s` must be a number'):format(k), 'image.cv.find_polygon') end end
    local cv = mats() return shown(self, o, single(borders(self, o, o.closed ~= false, 2), function(c) local a = cv.contour_area(c) if a < v[3] or a > v[4] then return nil end for i = 2, #c do local d = math.sqrt((c[i].x - c[i - 1].x) ^ 2 + (c[i].y - c[i - 1].y) ^ 2) if d < v[1] or d > v[2] then return nil end end return c end))
  end
end

for _, name in ipairs { 'find_image', 'find_image_old', 'detect_templates', 'compare_image', 'find_shapes', 'find_polygon', 'to_shapes' } do
  local f, full, two = IM['cv_' .. name], 'image.cv.' .. name, name ~= 'find_shapes' and name:find('^find_image') or name == 'compare_image'      -- two pictures: the kind of both before the state of the first
  IM['cv_' .. name] = method(function(...) local self, other = ... local n = select('#', ...) if two and is(self) and not is(other) then argue(2, 'image_object expected, got ' .. named(other, n < 2), full) end living(self, n, full) return f(...) end)
end

-- ---------- screen.* ----------
screen.ORIENTATION_HOME_ON_BOTTOM, screen.ORIENTATION_HOME_ON_RIGHT, screen.ORIENTATION_HOME_ON_LEFT, screen.ORIENTATION_HOME_ON_TOP = 0, 1, 2, 3
alias(screen, 'is_keeped', 'is_kept') alias(screen, 'is_colors', 'is_color') alias(screen, 'orientation', 'current_init_orien')
screen.capture2 = screen.image                                                                  -- the original ends on it
local function upright_image() local o = screen.init(0) local ok, im = pcall(screen.image) screen.init(o) if not ok then error(im, 3) end return im end      -- the orientation of the script comes back also when no picture could be made
function screen.capture3() local im = upright_image() local data = im:png_data() im:destroy() return data end      -- PNG data of the whole upright screen; arguments and screen.init change nothing
function screen.is_window_surface_fallback() return false end
function screen.surfbytes() local im = upright_image() local bytes = N.surface(im) im:destroy() return bytes end      -- the panel's own orientation; one value, rows of #bytes // height
do
  local find, unrotate, max, min = P.img_find_image, screen.unrotate_xy, math.max, math.min
  function screen.find_image(...)
    if select('#', ...) == 0 then bad(1, 'image', 'screen.find_image', 'string.image', 'no value') end
    local small = searched('screen.find_image', ...) local _, o, l, t, r, b = ... local whole = (tonumber(l) or 0) == 0 and (tonumber(t) or 0) == 0 and not (r and tonumber(r) ~= 0) and not (b and tonumber(b) ~= 0)
    if whole then local frame = screen.image() local x, y = find(frame, small, o) frame:destroy() if y == nil then return x end return x, y end
    local W, H = P.view_size() local function at(v, k, top, default) v = tonumber(v) if not v then return default end return max(0, min(top, v * k)) // 1 | 0 end local sx, sy = P.view_scale()      -- only the region counts, in script coordinates after screen.set_scale; places are pixels
    local X, Y = min(at(l, sx, W - 1, 0), at(r, sx, W - 1, W - 1)), min(at(t, sy, H - 1, 0), at(b, sy, H - 1, H - 1)) local frame = screen.image(l, t, r, b) local x, y = find(frame, small, o) frame:destroy()
    if type(x) == 'table' then for _, v in ipairs(x) do v.x, v.y = v.x + X, v.y + Y end return x end if x ~= -1 then x, y = x + X, y + Y end return x, y
  end
  function screen.unrotate_xy(...)
    local n = select('#', ...) for i, a in ipairs { 'x', 'y', 'orien' } do local v = (select(i, ...)) if n < i or not tonumber(v) or i == 3 and tonumber(v) % 1 ~= 0 then bad(i, a, 'screen.unrotate_xy', i < 3 and 'number' or 'integer', kind(n, i, ...)) end end
    return unrotate(...)
  end
end
-- Groups of points as one object: matcher:match([picture]) -> number of the first group that is there. Not taken by is_colors and find_color, as in the original.
N.matcher_open(screen.image)
function screen.compile(groups)
  if type(groups) ~= 'table' then error("bad argument #1 to 'screen.compile' (table as {{{x:integer, y:integer, color:integer[, color_sim:integer]}, ...}, ...} or table as {{{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...}, ...} expected)", 2) end
  local m, more = N.compile(groups) if not m then error(more, 2) end if more then return m, more end return m
end
