-- Text and objects found by models of Paddle Lite: image:paddle_ocr, ocr_text{ engine = "paddle" }, image.cv.new_paddle_ocr, paddle_ocr_init, new_paddle_yolov3. The way from the picture to the answer is that
-- of the public examples PaddleOCR/deploy/lite and Paddle-Lite-Demo (Apache-2.0); names, options, defaults and messages were observed on the original (docs/ORIGINAL-COMPARISON.md).
-- E = { K = kernels of image_cv.c, cv = image.cv with OpenCV's arguments, is = image.is, image = image, home = folder with "models", spare = folder with models of our own }
local E = ...
local K, cv, is_image, image = E.K, E.cv, E.is, E.image
local floor, max, min, sqrt, tointeger = math.floor, math.max, math.min, math.sqrt, math.tointeger
local function single(v) return (string.unpack('f', string.pack('f', v))) end                    -- as a C float
local function whole(v) return tointeger(v < 0 and -floor(-v) or floor(v)) end                   -- as (int)
local function got(v) if v == nil then return 'no value' end local m = type(v) == 'userdata' and getmetatable(v) return type(m) == 'table' and type(m.__name) == 'string' and m.__name or type(v) end
local OWN = debug.getinfo(1, 'S').source
local function outside() local l = 3 while true do local q = debug.getinfo(l, 'S') if not q or q.source ~= OWN then return l end l = l + 1 end end
-- As luaL_argerror words it: a method does not count itself. Scripts call through K.entry, so the first frame outside is the function as they see it, also in "return ctx:predict()".
local NAMES = {}
local function bad(i, what)
  local l = outside() - 1 local q = debug.getinfo(l, 'nf') or {} if q.namewhat == 'method' then i = i - 1 if i == 0 then error(("calling '%s' on bad self (%s)"):format(q.name, what), l + 1) end end
  error(("bad argument #%d to '%s' (%s)"):format(i, q.name or NAMES[q.func] or '?', what), l + 1)
end
local function field(o, k, want, optional, i) local v = rawget(o, k) if v == nil and optional then return nil end if type(v) ~= want and not (want == 'number' and type(v) == 'string' and tonumber(v)) then bad(i or 1, ('field `%s` must be a %s'):format(k, want)) end return want == 'number' and tonumber(v) or v end
local function picture(v, i) if not is_image(v) then bad(i, 'image_object expected, got ' .. got(v)) end if image.type(v) == 'destroyed image' then bad(i, 'the image has been destroyed') end return K.from_image(v) end      -- blue, green, red, alpha
local function lines(path) local f, o = io.open(path, 'rb'), {} if not f then return o end for l in f:lines() do o[#o + 1] = l end f:close() return o end

local MEAN, SCALE = { 0.485, 0.456, 0.406 }, { single(1 / single(0.229)), single(1 / single(0.224)), single(1 / single(0.225)) }
local function upwards(v, by) return max(32, -(-whole(single(v * single(by))) // 32) * 32) end      -- to a multiple of 32
local function downwards(v, by) v = whole(single(v * by)) if v % 32 == 0 and v > 0 then return v end return v // 32 <= 1 and 32 or (v // 32 - 1) * 32 end

-- ---------- where the text is (DBNet) ----------
-- The corners of a rectangle from the one at the top left, clockwise; its shorter side.
local function corners(r)
  local p, a = K.corners4(r[1], r[2], r[3], r[4], r[5]), {} for i = 1, 4 do local k = i while k > 1 and p[i].x < a[k - 1].x do a[k] = a[k - 1] k = k - 1 end a[k] = p[i] end
  local l, m = a[2].y <= a[1].y, a[4].y <= a[3].y return { l and a[2] or a[1], m and a[4] or a[3], m and a[3] or a[4], l and a[1] or a[2] }, min(r[3], r[4])
end
local function flat(p) local o = {} for i, q in ipairs(p) do o[2 * i - 1], o[2 * i] = q.x, q.y end return o end
local function limit(v, h) return max(0, min(v, h)) end
-- Mean of the map inside an outline { x1, y1, … }.
local function inside(map, list, w, h)
  local l, r, t, b = math.huge, -math.huge, math.huge, -math.huge for i = 1, #list, 2 do local x, y = list[i], list[i + 1] l, r, t, b = min(l, x), max(r, x), min(t, y), max(b, y) end
  l, r, t, b = limit(floor(l), w - 1), limit(math.ceil(r), w - 1), limit(floor(t), h - 1), limit(math.ceil(b), h - 1) local o = {} for i = 1, #list, 2 do o[i], o[i + 1] = whole(list[i]) - l, whole(list[i + 1]) - t end
  local mask = K.new(b - t + 1, r - l + 1, 1, 'uint8') K.fill_polys(mask, { o }, 1) local part = K.crop(map, l, t, r - l + 1, b - t + 1) local s = K.stats(part, mask) K.destroy(part) K.destroy(mask) return s.n > 0 and single(s.sum[1] / s.n) or 0
end
-- -> { { {x =, y =} × 4, w =, h = }, … } on the reduced picture, that picture, the size of the given one against it. The text is read from the reduced picture too.
local function find(self, pic, by)
  local H, W = K.info(pic) local c, w, h = self.config, upwards(W, by), upwards(H, by) local four = K.resize(pic, w, h, 'linear') local small = K.pick(four, { 0, 1, 2 }) K.destroy(four)
  local rw, rh, most, sw, sh = single(W / w), single(H / h), whole(c.max_side_len), w, h local seen = small if max(w, h) > most then local k = single(most / max(w, h)) sw, sh = downwards(w, k), downwards(h, k) seen = K.resize(small, sw, sh, 'linear') end
  local map, why = K.net_run(self.det, seen, MEAN, SCALE) if seen ~= small then K.destroy(seen) end if not map then error(why, 0) end
  local kw, kh = single(sw / w), single(sh / h) local bits = K.net_bits(map) local dots = K.threshold(bits, c.det_db_thresh * 255, 255, 'binary') K.destroy(bits)
  if whole(c.det_db_use_dilate) == 1 then dots = cv.dilate(dots, cv.get_structuring_element('rect', 2, 2)) end
  local low, grow, outline, out = single(c.det_db_box_thresh), c.det_db_unclip_ratio, whole(c.det_use_polygon_score) ~= 0, {}
  for i, list in ipairs((K.contours(dots, 1, true))) do
    if i > 1000 then break end
    if #list > 4 then
      local box, short = corners { K.min_rect(list) }
      if short >= 3 and inside(map, outline and list or flat(box), sw, sh) >= low then
        local wide = K.net_grow(flat(box), grow) local r = #wide > 0 and { K.min_rect(wide) }
        if r and not (r[4] < 1.001 and r[3] < 1.001) then
          box, short = corners(r)
          if short >= 5 then
            local p = {} for k = 1, 4 do local x, y = floor(limit(box[k].x, sw) + 0.5), floor(limit(box[k].y, sh) + 0.5) local q = k while q > 1 and x < p[q - 1][1] do p[q] = p[q - 1] q = q - 1 end p[q] = { x, y } end
            if p[1][2] > p[2][2] then p[1], p[2] = p[2], p[1] end if p[3][2] > p[4][2] then p[3], p[4] = p[4], p[3] end p = { p[1], p[3], p[4], p[2] }
            for k = 1, 4 do p[k] = { x = limit(whole(single(p[k][1] / kw)), w - 1), y = limit(whole(single(p[k][2] / kh)), h - 1) } end
            local function long(a, b) return whole(sqrt((p[a].x - p[b].x) ^ 2 + (p[a].y - p[b].y) ^ 2)) end p.w, p.h = long(1, 2), long(1, 4) if p.w > 4 and p.h > 4 then out[#out + 1] = p end
          end
        end
      end
    end
  end
  K.destroy(map) K.destroy(dots) return out, small, rw, rh
end

-- ---------- what it says (CRNN) ----------
local HALF, TWICE = { 0.5, 0.5, 0.5 }, { 2, 2, 2 }
local function cut_out(pic, p)
  local l, r, t, b = math.huge, 0, math.huge, 0 for k = 1, 4 do l, r, t, b = min(l, p[k].x), max(r, p[k].x), min(t, p[k].y), max(b, p[k].y) end
  local part, from = K.crop(pic, l, t, r - l, b - t), {} for k = 1, 4 do from[k] = { x = p[k].x - l, y = p[k].y - t } end
  local o = cv.warp_perspective(part, cv.get_perspective_transform(from, { { x = 0, y = 0 }, { x = p.w, y = 0 }, { x = p.w, y = p.h }, { x = 0, y = p.h } }), p.w, p.h) K.destroy(part) if single(p.h) >= single(p.w * 1.5) then return K.turn(o, 'left') end return o
end
local function to_height(v, h, most, fill)                                                       -- as high as h, at most as wide; the rest filled
  local H, W = K.info(v) local ratio = single(W / H) most = most or whole(single(h * ratio)) local w = min(math.ceil(single(h * ratio)), most) local o = K.resize(v, max(w, 1), h, 'linear') if w < most then local all = K.border(o, 0, 0, 0, most - w, 'constant', { fill, fill, fill }) K.destroy(o) return all end return o
end
local function scores(net, v) local r, why = K.net_run(net, v, HALF, TWICE) K.destroy(v) if not r then error(why, 0) end return r end
local function upside_down(self, v) local r = scores(self.cls, to_height(v, 48, 192, 0)) local best, at = 0, 0 local _, n = K.info(r) for i = 0, n - 1 do local s = K.get(r, 0, i) if s > best then best, at = s, i end end K.destroy(r) return at % 2 == 1 and best > single(0.9) end
local function read(self, v)
  if whole(self.config.use_direction_classify) >= 1 and upside_down(self, v) then local o = K.turn(v, 'half') K.destroy(v) v = o end
  local line = to_height(v, self.high, nil, 127) K.destroy(v) local list, score = K.net_read(self.rec, line, HALF, TWICE) K.destroy(line) if not list then error(score, 0) end local o = {} for i, k in ipairs(list) do o[i] = self.letters[k] or '' end return table.concat(o), single(score * 100)
end
local function recognize(self, pic, by)
  local rows = {} by = min(by, 1)
  local list, small, rw, rh = find(self, pic, by) K.destroy(pic) for i = #list, 1, -1 do local p = list[i] local text, score = read(self, cut_out(small, p))
    if text ~= '' then local l, r, t, b = p[1].x, p[1].x, p[1].y, p[1].y for k = 2, 4 do l, r, t, b = min(l, p[k].x), max(r, p[k].x), min(t, p[k].y), max(b, p[k].y) end l, r, t, b = single(l * rw), single(r * rw), single(t * rh), single(b * rh) rows[#list - i + 1] = { x = whole(l), y = whole(t), w = whole(single(r - l)), h = whole(single(b - t)), text = text, confidence = score } end end
  K.destroy(small) return rows
end

-- ---------- the objects ----------
local hidden = setmetatable({}, { __mode = 'k' })
local function class(name, wants, methods)
  local mt = { __name = name, __tostring = function(v) return ('%s: %p'):format(name, v) end, __index = {} }
  local function self(v) if type(v) ~= 'userdata' or getmetatable(v) ~= mt then bad(1, name .. ' expected, got ' .. got(v)) end return hidden[v] or bad(1, 'the ' .. name .. ' has been destroyed') end
  for k, f in pairs(methods) do mt.__index[k] = K.entry(function(v, ...) return f(self(v), ...) end) end
  mt.__index.destroy = K.entry(function(v) if type(v) ~= 'userdata' or getmetatable(v) ~= mt then bad(1, name .. ' expected, got ' .. got(v)) end hidden[v] = nil end) return function(state) local o = K.net_object(mt) hidden[o] = state return o end
end
local function config(path)                                                                       -- "name  value" on each line; what the file leaves out counts as 0. Without max_side_len nothing can be read.
  local o = setmetatable({}, { __index = function() return 0 end }) for _, l in ipairs(lines(path)) do local k, v = l:match('^ *([^ ]+) +([^ ]+)') v = v and tonumber((v:gsub('%s+$', ''))) if v then o[k] = v end end return o.max_side_len >= 1 and o or nil
end
local function options(o, i) if o == nil then return {} end if type(o) ~= 'table' then bad(i, 'table expected, got ' .. got(o)) end return o end
local new_ocr = class('paddle_ocr_context', {}, {
  predict = function(self, im, o) local pic = picture(im, 2) o = options(o, 3) local by = field(o, 'downscale', 'number', true, 3) or self.downscale if not self.config then error('ppocr_predict: unkown error #2', outside()) end return (recognize(self, pic, by)) end,
})
local FILES = { 'det_path', 'cls_path', 'rec_path', 'dict_path', 'config_path' }
-- -> object | nil, reason
local function open(o, who)
  if type(o) ~= 'table' then bad(1, 'table expected, got ' .. got(o)) end local p = {} for i, k in ipairs(FILES) do p[i] = field(o, k, 'string') end field(o, 'power_mode', 'string', true) local threads = rawget(o, 'threads') if threads ~= nil and not tointeger(tonumber(threads)) then bad(1, 'field `threads` must be a integer') end
  local s = { downscale = field(o, 'downscale', 'number', true) or 0.5, letters = lines(p[4]), config = config(p[5]) } s.letters[#s.letters + 1] = ' ' s.high = s.config and whole(s.config.rec_image_height) if s.high == 0 then s.high = 32 end
  for i, k in ipairs { 'det', 'cls', 'rec' } do local e s[k], e = K.net(p[i]) if not s[k] then sys.log(who .. ': ' .. tostring(e)) return nil, who .. ': an error occurred loading the model' end end return new_ocr(s)
end
local M = {}
function M.new_paddle_ocr(o) local r, e = open(o, 'new_paddle_ocr') if not r then return false, e end return r end
-- The reader of image:paddle_ocr and of each folder in "models".
local kept, chosen = {}, nil
function M.paddle_ocr_init(o) local r, e = open(o, 'paddle_ocr_init') if not r then return nil, e end chosen = hidden[r] return r end
local function folder(name)
  local spare = E.spare and E.spare .. '/' .. name for _, dir in ipairs { E.home() .. '/models/' .. name, spare } do if lfs.attributes(dir, 'mode') == 'directory' then return dir end end
end
local function of(name)
  if kept[name] then return kept[name] end local dir = folder(name) if not dir then return nil, 'model not found `' .. E.home() .. '/models/' .. name .. '`' end
  local r, e = open({ det_path = dir .. '/det_opt.nb', cls_path = dir .. '/cls_opt.nb', rec_path = dir .. '/rec_opt.nb', dict_path = dir .. '/dict.txt', config_path = dir .. '/config.txt' }, 'paddle_ocr') if not r then return nil, e end kept[name] = hidden[r] return kept[name]
end
-- (picture[, folder]) -> text, rows | nil, reason
function M.read(im, name, by)
  local self, e if name or not chosen then self, e = of(name or 'ppocr_ch') if not self then return nil, e end else self = chosen end if not self.config then return nil, 'ppocr_predict: unkown error #2' end
  local rows = recognize(self, K.from_image(im), by and by > 0 and by or self.downscale) local t, top = {}, 0 for i in pairs(rows) do top = max(top, i) end for i = 1, top do if rows[i] then t[#t + 1] = rows[i].text .. '\t' end end rows.text = table.concat(t) return rows.text, rows
end
function M.paddle_ocr(im) picture(im, 1) local text, rows = M.read(im) if not text then error(rows, outside()) end return text, rows end

-- ---------- YOLOv3 (PaddleDetection) ----------
-- The model gets the picture in its own proportions and its size as { width, height }, the other way round than it wants them. So its answer ends at the height on the right side, and what lies further right
-- has a negative width. The original shows it like that; places and sizes are worked out here the same way.
local new_yolo = class('paddle_yolov3_object_detector', {}, {
  predict = function(self, im, o)
    local pic = picture(im, 2) o = options(o, 3) local low, by = field(o, 'confidence_threshold', 'number', true, 3) or 50, min(field(o, 'downscale', 'number', true, 3) or self.downscale, 1)
    local H, W = K.info(pic) local w, h = upwards(W, by), upwards(H, by) local four = K.resize(pic, w, h, 'linear') K.destroy(pic) local small = K.pick(four, { 0, 1, 2 }) K.destroy(four)
    local r, why = K.net_run(self.net, small, MEAN, SCALE, { w, h }) K.destroy(small) if not r then if why then error('yolov3_predict: ' .. why, outside()) end return {} end
    local n, c = K.info(r) local v, out = K.table(r), {} K.destroy(r) if c ~= 6 then return out end
    for i = 0, n - 1 do
      local k, s, x, y, X, Y = v[6 * i + 1], v[6 * i + 2], v[6 * i + 3], v[6 * i + 4], v[6 * i + 5], v[6 * i + 6] y, Y = y * h / w, Y * h / w
      if s >= low / 100 then out[#out + 1] = { name = self.names[floor(k + 0.5) + 1] or 'Unknow', confidence = single(s * 100), x = whole(x / w * W), y = whole(y / h * H), w = whole((math.abs(X - x) + 1) / w * W), h = whole((math.abs(Y - y) + 1) / h * H) } end
    end return out
  end,
})
function M.new_paddle_yolov3(o)
  if type(o) ~= 'table' then bad(1, 'table expected, got ' .. got(o)) end local names, path = field(o, 'label_list_path', 'string'), field(o, 'model_path', 'string') local net, e = K.net(path) if not net then sys.log('new_paddle_yolov3: ' .. e) return false, 'new_paddle_yolov3: an error occurred loading the model' end
  return new_yolo { net = net, names = lines(names), downscale = field(o, 'downscale', 'number', true) or 0.5 }
end
for k, f in pairs(M) do if k ~= 'read' then f = K.entry(f) M[k] = f end NAMES[f] = 'image.cv.' .. k end NAMES[M.new_paddle_yolov3] = 'image.cv.new_paddle_yolov3_object_detector'                  -- called without a name, as by pcall
return M
