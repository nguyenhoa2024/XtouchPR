-- coreml.* và phần tensor của onnxruntime.* theo handbook công khai (https://xxtouch.app/docs/handbook/, đọc 2026-12-22). Mã tự viết theo mô tả hàm;
-- xem docs/COREML.md. N = hàm C (iOS/TensorCore.h, iOS/ModelBridge.h), E = thư viện của engine.
local N, E = ...
local json, msleep = E.json, E.msleep
local function fail(fmt, ...) error(select('#', ...) > 0 and fmt:format(...) or fmt, 0) end
-- Errors: nil and the reason. Wrong arguments are raised, as the original does: arg(i, words), written out by tl_report in TensorCore.h.
local safe = N.safe
local function arg(i, words) error('\1' .. i .. ':' .. words, 0) end
local function got(v) return v == nil and 'no value' or type(v) end
local function named(v) local m = type(v) == 'userdata' and getmetatable(v) local n = type(m) == 'table' and rawget(m, '__name') if n == 'onnxruntime_tensor' then n = 'onnxruntime.tensor' end return type(n) == 'string' and n or got(v) end
local function table_arg(v, i) if type(v) ~= 'table' then arg(i, 'table expected, got ' .. named(v)) end return v end
local function number_arg(v, i) local n = tonumber(v) if not n then arg(i, 'number expected, got ' .. got(v)) end return n end
local function options(o, i) if o == nil then return {} end return table_arg(o, i or 2) end
local function string_arg(v, i) if type(v) ~= 'string' and type(v) ~= 'number' then arg(i, 'string expected, got ' .. got(v)) end return tostring(v) end
local function number(o, k, d, i) local v = o[k] if v == nil then return d end v = tonumber(v) if not v then if i then arg(i, ('field `%s` must be a number'):format(k)) end arg(-1, 'number expected, got ' .. type(o[k])) end return v end
local function integer(v, i) local n = tonumber(v) if not n then arg(i or -1, 'number expected, got ' .. type(v)) end return math.tointeger(n) or arg(i or -1, 'number has no integer representation') end
local function first(o, ...) for _, k in ipairs { ... } do if o[k] ~= nil then return o[k] end end end
local function round(x) return math.floor(x + 0.5) end
local function split(s) local out = {} for _, c in utf8.codes(s, true) do out[#out + 1] = utf8.char(c) end return out end

local function shape_of(t) local _, _, s = N.info(t) return s end
local function is_tensor(v) return N.kind(v) ~= nil end
local function infer(v) local s = {} while type(v) == 'table' do if #s == 8 then fail('bảng lồng quá 8 tầng') end s[#s + 1] = #v v = v[1] end return s end                              -- chặn cả bảng chứa chính nó
local function tensor_from(data, shape, dtype, ort)
  if type(data) == 'table' then shape = shape or infer(data) elseif shape == nil then shape = { 1 } end
  return N.from(data, shape, dtype, ort)
end
-- Only a tensor will do, as in the original: a table of numbers is refused. TENSOR: the words of the function that runs (set by `of`).
local TENSOR = false
local function as_tensor(v, i) if is_tensor(v) then return v end if N.released(v) then arg(i or 1, 'the onnxruntime.tensor has been destroyed') end arg(i or 1, TENSOR or 'onnxruntime.tensor expected, got ' .. got(v)) end
local function numbers(v) if v == nil then return nil end if is_tensor(v) then return N.table(v) end if type(v) ~= 'table' then fail('expected MLMultiArray or a table of numbers') end return v end
local function map_rows(t, fn)                                                                 -- tính lại từng hàng của chiều cuối bằng Lua (số khung đã nhỏ)
  local dtype, _, s = N.info(t) local v, w = N.table(t), s[#s]
  for i = 0, #v - w, w do fn(v, i) end
  return N.from(v, s, (dtype:find('float') or dtype == 'double') and dtype or 'float32', N.kind(t) == 1)
end

-- ---------- ảnh <-> tensor ----------
local LAYOUT = { nchw = { true, true }, nhwc = { false, true }, chw = { true, false }, hwc = { false, false } }                                  -- { kênh trước, có chiều batch }
local ORDER = { rgb = '', bgr = 'bgr', gray = 'gray', grey = 'gray', grayscale = 'gray' }
local ALPHA = { ignore = 0, white = 1, black = 2, premultiply = 3 }
local CHOICES = { layout = { 'nchw/nhwc/chw/hwc', '"nchw" or "nhwc"' }, channel_order = { 'rgb/bgr/gray', '"rgb", "bgr", "gray" or "grayscale"' }, alpha_mode = { 'ignore/white/black/premultiply', '"ignore", "white", "black" or "premultiply"' } }
-- Words of tensor_from_image for a field of the wrong type: onnxruntime returns them, coreml raises. words(o, own, name, "string", …)
local function texts(o, own, ...) for _, k in ipairs { ... } do local v = o[k] if v ~= nil and type(v) ~= 'string' and type(v) ~= 'number' then local text = ('field `%s` must be a string'):format(k) if own then arg(2, text) end fail('%s', text) end end end
local function choose(o, k, set, d, own) local v = o[k] if v == nil then v = d end local r = set[type(v) == 'string' and v:lower() or v] if r == nil then fail('field `%s` must be %s', k, CHOICES[k][own and 2 or 1]) end return r, v end
local function color(v, i) if v == nil then return { 0, 0, 0 } end if i == 2 and (type(v) ~= 'number' or not math.tointeger(v)) then arg(2, 'field `pad_color` must be an integer') end v = integer(v) return { v >> 16 & 255, v >> 8 & 255, v & 255 } end
local function is_image(v) return type(v) == 'userdata' and not is_tensor(v) and E.is_image(v) end
-- A matrix of image.cv in place of a picture: blue, green, red there; amounts that are no bytes are cut to bytes.
local function picture(v)
  if type(v) ~= 'userdata' or is_image(v) or is_tensor(v) then return v end local cv = require 'image.cv' if not cv.is(v) then return v end
  return (v:depth() == 'uint8' and v or v:convert_to('uint8')):to_image()
end
local function half(d) return d < 0 and -(-d // 2) or d // 2 end                                -- towards 0
local function image_tensor(img, o, ort)
  if not ort and o ~= nil and type(o) ~= 'table' then arg(2, 'expected options table') end if not is_image(img) then arg(1, 'expected image_object') end
  if o ~= nil and type(o) ~= 'table' then fail('expected options table') end o = o or {}
  local own = not ort texts(o, own, 'layout', 'channel_order', 'resize_mode', 'letterbox_mode', 'interpolation', 'alpha_mode') if o.data_type ~= nil and type(o.data_type) ~= 'string' and type(o.data_type) ~= 'number' then if own then texts(o, own, 'data_type') end string_arg(o.data_type, -1) end
  local sw, sh = img:size() local c = o.crop if c ~= nil and type(c) ~= 'table' then if ort then fail('field `crop` must be a table') end arg(2, 'field `crop` must be a table') end
  if ort and o.data_type ~= nil and o.data_type ~= 'string' and not pcall(N.new, tostring(o.data_type), { 1 }, true) then fail('tensor_from_image only supports numeric/bool tensor types') end
  local function whole(t, k, d, name) local v = t[k] if v == nil and d then return d end if ort then return integer(v) end return math.type(v) == 'integer' and v or type(v) == 'number' and math.tointeger(v) or arg(2, ('field `%s` must be an integer'):format(name or k)) end
  local x, y, w, h = 0, 0, sw, sh if c then if c[1] and c.x == nil then c = { x = c[1], y = c[2], width = c[3], height = c[4] } end if next(c) == nil then if ort then integer(nil) end whole(c, 'x', nil, 'crop.x') end x, y = whole(c, 'x', 0, 'crop.x'), whole(c, 'y', 0, 'crop.y') w, h = whole(c, c.w and 'w' or 'width', sw - x, 'crop.width'), whole(c, c.h and 'h' or 'height', sh - y, 'crop.height') end
  local W, H = whole(o, 'width', sw), whole(o, 'height', sh)                      -- a region without a size of its own is drawn as large as the whole picture
  local mode = o.resize_mode or 'stretch' local corner = o.letterbox_mode or 'center'
  if mode == 'top_left_letterbox' then mode, corner = 'letterbox', 'top_left' end
  if corner == 'topleft' then corner = 'top_left' end if corner ~= 'center' and corner ~= 'top_left' then fail(ort and 'field `letterbox_mode` must be center/top_left' or 'field `letterbox_mode` must be "center" or "top_left"') end
  local rw, rh, ox, oy, ratio = W, H, 0, 0, nil
  if W < 1 or H < 1 then fail('width and height must be positive') end if w < 1 or h < 1 or x < 0 or y < 0 or x + w > sw or y + h > sh then fail('field `crop` is out of range') end
  if mode == 'letterbox' or mode == 'center_crop' then
    ratio = (mode == 'letterbox' and math.min or math.max)(W / w, H / h)
    rw, rh = math.max(1, round(w * ratio)), math.max(1, round(h * ratio))
    if mode == 'center_crop' then rw, rh = math.max(rw, W), math.max(rh, H) else rw, rh = math.min(rw, W), math.min(rh, H) end
    if mode == 'center_crop' or corner ~= 'top_left' then ox, oy = half(W - rw), half(H - rh) end
  elseif mode ~= 'stretch' then fail(ort and 'field `resize_mode` must be stretch/letterbox/center_crop' or 'field `resize_mode` must be "stretch", "letterbox" or "center_crop"') end
  if o.interpolation ~= nil and o.interpolation ~= 'nearest' and o.interpolation ~= 'bilinear' then fail(ort and 'field `interpolation` must be nearest/bilinear' or 'field `interpolation` must be "nearest" or "bilinear"') end
  local fixed = {} if not ort then fixed.mean, fixed.std = o.mean, o.std end for _, k in ipairs { 'mean', 'std' } do local v = o[k] if not ort then if v ~= nil and type(v) ~= 'table' then fail('field `%s` must be a table with 3 numbers', k) end if v and #v ~= 3 then fail('field `%s` must contain exactly 3 numbers', k) end elseif v ~= nil then if type(v) == 'string' then v = tonumber(v) elseif type(v) ~= 'table' and type(v) ~= 'number' or type(v) == 'table' and #v == 0 then v = nil end fixed[k] = v end end
  if not ort and (o.layout == 'chw' or o.layout == 'hwc') then fail('field `layout` must be "nchw" or "nhwc"') end local place, layout = choose(o, 'layout', LAYOUT, 'nchw', not ort) local chw, with_batch = place[1], place[2] local order, oname = choose(o, 'channel_order', ORDER, 'rgb', not ort)
  local fw, fh = rw, rh if mode == 'center_crop' then fw, fh = w * ratio, h * ratio end                -- scaled by the ratio itself, placed by whole pixels
  local t = N.from_image(img, { cx = x, cy = y, cw = w, ch = h, rw = fw, rh = fh, ox = ox, oy = oy, w = W, h = H, nearest = o.interpolation == 'nearest', alpha = choose(o, 'alpha_mode', ALPHA, 'ignore', not ort),
    chw = chw, bgr = order == 'bgr', gray = order == 'gray', pad = color(o.pad_color, ort and -1 or 2), scale = number(o, 'scale', 1, not ort and 2 or nil), mean = fixed.mean, std = fixed.std }, o.data_type, ort)
  if ort then with_batch = with_batch and o.add_batch ~= false layout = (with_batch and 'n' or '') .. (chw and 'chw' or 'hwc') elseif o.add_batch then with_batch = true end if with_batch then t = N.unsqueeze(t, 1) end
  local sx, sy = fw / w, fh / h
  return t, { src_width = sw, src_height = sh, crop_x = x, crop_y = y, crop_width = w, crop_height = h, dst_width = W, dst_height = H, resized_width = rw, resized_height = rh, scale_x = sx, scale_y = sy, ratio = ratio or math.min(sx, sy),
    offset_x = ox, offset_y = oy, pad_left = math.max(ox, 0), pad_top = math.max(oy, 0), pad_right = math.max(W - rw - ox, 0), pad_bottom = math.max(H - rh - oy, 0), resize_mode = mode, letterbox_mode = not ort and (mode == 'letterbox' and corner or 'stretch') or nil, layout = ort and layout or nil, channel_order = ort and oname or nil }
end
local function batch(list) return N.concat(list, 1, #shape_of(list[1]) < 4) end                -- đã có chiều batch thì nối, chưa có thì xếp chồng
local function images_tensor(images, o, ort)
  table_arg(images, 1) if #images == 0 then fail('images must not be empty') end
  local list, metas = {}, {} for i = 1, #images do list[i], metas[i] = image_tensor(images[i], o, ort) end
  return batch(list), metas
end
local function tensor_image(t, o, ort)
  if not is_tensor(t) then arg(1, ort and 'onnxruntime.tensor expected, got ' .. got(t) or 'expected coreml_multi_array_object') end o = options(o)
  local s = shape_of(t)
  if #s == 4 then local at = o.batch_index or 1 if at < 1 or at > s[1] then fail('batch_index out of range') end t = N.select(t, 1, at) s = shape_of(t) elseif #s == 2 then t, s = N.unsqueeze(t, 1), { 1, s[1], s[2] } if o.layout then o = setmetatable({ layout = 'chw' }, { __index = o }) end end
  if #s ~= 3 then fail('image_from_tensor only supports 2D/3D/4D tensor') end
  local chw local place = type(o.layout) == 'string' and LAYOUT[o.layout:lower()] if place then chw = place[1] else chw = s[1] == 1 or s[1] == 3 end
  local range = o.value_range
  return N.to_image(t, { chw = chw, bgr = choose(o, 'channel_order', ORDER, 'rgb') == 'bgr', scale = number(o, 'scale', 1), mean = o.mean, std = o.std, unit = range == '0_1', clamp = o.clamp ~= false })
end
local function points4(q)
  table_arg(q, 2) q = q.points or q
  if #q ~= 4 then arg(2, 'quad points') end
  local v = {} for i, p in ipairs(q) do v[2 * i - 1], v[2 * i] = tonumber(p.x or p[1]), tonumber(p.y or p[2]) if not v[2 * i - 1] or not v[2 * i] then fail('point %d of the quad must have the numbers x and y', i) end end
  return v
end
-- What quads and matrices share: sizes, the way to fit, the border.
local BORDERS = { constant = 1, replicate = 1, reflect = 1, reflect101 = 1, reflect_101 = 1, wrap = 1, default = 1, [0] = 'constant', 'replicate', 'reflect', 'wrap', 'reflect101' }
local function frame_tools(q, o, border)
  local function size(k, d) local n = q and q[k] if n == nil then n = o[k] end if n == nil then return d end if math.type(n) == 'float' then n = math.tointeger(n) end if math.type(n) ~= 'integer' then fail('field `%s` must be an integer', k) end if n < 1 then fail('field `%s` must be positive', k) end return n end
  local mode, how = o.resize_mode, o.interpolation or 'linear' if mode == nil then mode = 'stretch' end if mode ~= 'stretch' and mode ~= 'letterbox' and mode ~= 'top_left_letterbox' then fail('field `resize_mode` must be stretch/letterbox/top_left_letterbox') end if how == 'bilinear' then how = 'linear' end
  local edge = o.border_type if edge == nil then edge = 'constant' end string_arg(edge, -1) if math.type(edge) == 'integer' then edge = BORDERS[edge] or 'constant' elseif not BORDERS[edge] then arg(0, 'invalid border type: ' .. edge) end if o.border_value ~= nil and not tonumber(o.border_value) and type(o.border_value) ~= 'table' then arg(border, 'border_value') end
  local fill = o.border_value if type(fill) == 'table' then fill = { tonumber(fill[1]) or 0, tonumber(fill[2]) or 0, tonumber(fill[3]) or 0 } else fill = { 0, 0, tonumber(fill) or 0 } end                  -- a number is the blue part alone
  local function draw(f, ...) local ok, p = pcall(f, ...) if ok then return p end arg(0, (tostring(p):gsub('^[^:]*:%d+: ', ''))) end                                         -- 'invalid border type: x' is raised
  return fill, edge, size, mode, how, draw
end
-- flat (w x h) drawn to width x height, or to content_width x content_height inside it; the rest is border_value (0), or the border when border_type names another kind
local function framed(flat, w, h, q, o, ort, fill, edge, size, mode, how, draw)
  local W, H = size('width', w), size('height', h) local cw, ch, ox, oy = W, H, 0, 0 local gw, gh = size 'content_width', size 'content_height'
  if mode ~= 'stretch' then
    cw, ch = gw, gh if not cw or not ch then local r = math.min(W / w, H / h) cw, ch = math.min(W, math.max(1, round(w * r))), math.min(H, math.max(1, round(h * r))) end
    if cw > W or ch > H then fail('bridge content size must not exceed output size') end if mode == 'letterbox' then ox, oy = (W - cw) // 2, (H - ch) // 2 end
  end
  if cw ~= w or ch ~= h then flat = draw(require('image.cv').resize, flat, cw, ch, how) or flat end if (cw < W or ch < H) and edge ~= 'constant' then flat = draw(require('image.cv').copy_make_border, flat, oy, H - ch - oy, ox, W - cw - ox, edge) cw, ch, ox, oy = W, H, 0, 0 end if not is_image(flat) then flat = flat:to_image() end
  local place, order = choose(o, 'layout', LAYOUT, 'nchw'), choose(o, 'channel_order', ORDER, 'rgb') local n = order == 'gray' and 1 or 3
  local three = {} for _, k in ipairs { 'mean', 'std' } do local t = o[k] if t ~= nil then if type(t) ~= 'table' then fail('field `%s` must be a table with 3 numbers', k) end if #t ~= n then fail('field `%s` must contain exactly %d numbers', k, n) end three[k] = n == 1 and { t[1], t[1], t[1] } or t end end
  if o.scale ~= nil and not tonumber(o.scale) then fail('field `scale` must be a number') end local ty = o.type if ty == nil then ty = o.data_type if ty ~= nil and type(ty) ~= 'string' and type(ty) ~= 'number' then fail('field `data_type` must be a string') end if ty ~= nil and (ty == 'uint8' or not pcall(N.new, tostring(ty), { 1 }, ort)) then fail('unsupported data_type `%s`', tostring(ty)) end end
  local t = N.from_image(flat, { cx = 0, cy = 0, cw = cw, ch = ch, rw = cw, rh = ch, ox = ox, oy = oy, w = W, h = H, nearest = true, alpha = 0, chw = place[1], bgr = order == 'bgr', gray = order == 'gray', pad = fill, scale = tonumber(o.scale) or 1, mean = three.mean, std = three.std }, ty, ort)
  return place[2] and N.unsqueeze(t, 1) or t
end
-- The quad is first drawn in its own size (whole pixels, OpenCV's warp), turned when it is tall, then resized to the output or to the content inside it.
local function quad_tensor(img, q, o, ort)
  img = picture(img) if not is_image(img) then fail('expected non-empty image_object or cv.mat') end if o ~= nil and type(o) ~= 'table' then arg(3, 'expected options table') end o = o or {} local cv, v = require 'image.cv', points4(q)
  local function len(a, b) return math.sqrt((v[2 * a - 1] - v[2 * b - 1]) ^ 2 + (v[2 * a] - v[2 * b]) ^ 2) end
  local fill, edge, size, mode, how, draw = frame_tools(q, o, 4) if o.auto_rotate_tall ~= nil and type(o.auto_rotate_tall) ~= 'boolean' then arg(3, 'auto_rotate_tall') end
  local w, h = math.max(1, round(math.max(len(1, 2), len(4, 3)))), math.max(1, round(math.max(len(1, 4), len(2, 3))))
  if edge == 'constant' and fill[1] + fill[2] + fill[3] ~= 0 then                                -- the colour of the border lies all around the picture: put there what the quad reaches of it
    local iw, ih = img:size() local l, t, r, b = 0, 0, 0, 0 for i = 1, 7, 2 do l, t, r, b = math.max(l, 2 - v[i]), math.max(t, 2 - v[i + 1]), math.max(r, v[i] + 3 - iw), math.max(b, v[i + 1] + 3 - ih) end
    l, t, r, b = math.ceil(l), math.ceil(t), math.ceil(r), math.ceil(b) if math.max(l, t, r, b) > 2 and math.max(l, t, r, b) < 4096 then img = draw(cv.copy_make_border, img, t, b, l, r, 'constant', fill) for i = 1, 7, 2 do v[i], v[i + 1] = v[i] + l, v[i + 1] + t end end
  end
  local m = draw(cv.get_perspective_transform, { { v[1], v[2] }, { v[3], v[4] }, { v[5], v[6] }, { v[7], v[8] } }, { { 0, 0 }, { w, 0 }, { w, h }, { 0, h } })
  local flat = draw(cv.warp_perspective, img, m, w, h, how, edge) if o.auto_rotate_tall and h >= 1.5 * w then flat, w, h = draw(cv.rotate, flat, 2), h, w end
  return framed(flat, w, h, q, o, ort, fill, edge, size, mode, how, draw)
end
-- A matrix: the whole of it, with the options of the quads
local function matrix_tensor(img, o, ort)
  if o ~= nil and type(o) ~= 'table' then arg(2, 'expected options table') end o = o or {} img = picture(img) if not is_image(img) then fail('expected non-empty image_object or cv.mat') end local w, h = img:size() return framed(img, w, h, nil, o, ort, frame_tools(nil, o, 3))
end
local function quads_tensor(img, qs, o, ort)
  table_arg(qs, 2) if #qs == 0 then if ort then fail('quads must not be empty') end arg(2, 'quads must not be empty') end local list = {}
  for i = 1, #qs do
    if type(qs[i]) ~= 'table' then arg(2, 'quads must contain table entries') end list[i] = quad_tensor(img, qs[i], o, ort) if #shape_of(list[i]) == 3 then list[i] = N.unsqueeze(list[i], 1) end
    if table.concat(shape_of(list[i]), ',') ~= table.concat(shape_of(list[1]), ',') then fail('concat expects tensors to match on non-concatenated dimensions') end
  end
  return N.concat(list, 1, false)
end

-- ---------- boxes, points ----------
-- Rules, words and defaults of this part were measured on the original (class numbers of a decoder count from 0, places of a list from 1).
-- expect(name, t, w): [N, w] or the original's words; coreml raises, onnxruntime returns them.
local function expect(name, t, w, i, what) local s = shape_of(t) if #s ~= 2 or s[2] ~= w then local text = ('%s expects %s shape [N, %d]'):format(name, what or 'tensor', w) if N.kind(t) == 1 then fail(text) end arg(i or 1, text) end return s end
local function real(t) local ty = N.info(t) return ty == 'float32' and t or N.cast(t, 'float32') end
local function edges(b) return map_rows(b, function(v, i) local x, y, w, h = v[i + 1], v[i + 2], v[i + 3], v[i + 4] v[i + 1], v[i + 2], v[i + 3], v[i + 4] = x - w / 2, y - h / 2, x + w / 2, y + h / 2 end) end
local function xywh_to_xyxy(b) b = as_tensor(b) expect('xywh_to_xyxy', b, 4) return edges(real(b)) end
local function xyxy_to_xywh(b) b = as_tensor(b) expect('xyxy_to_xywh', b, 4) return map_rows(real(b), function(v, i) local a, y, c, d = v[i + 1], v[i + 2], v[i + 3], v[i + 4] v[i + 1], v[i + 2], v[i + 3], v[i + 4] = (a + c) / 2, (y + d) / 2, c - a, d - y end) end
local function nms(boxes, scores, o, rotated)
  o = options(o, 3) local ort = N.kind(boxes) == 1 local b = as_tensor(boxes) local s = shape_of(b)
  if #s ~= 2 or s[2] ~= (rotated and 5 or 4) then fail('boxes must have shape [N, %d]', rotated and 5 or 4) end
  if rotated and not ort and type(scores) == 'table' then scores = tensor_from(scores) end local sc, class = as_tensor(scores, 2), nil local ss, aware = shape_of(sc), o.class_aware
  if #ss == 2 and ss[1] == s[1] then if ss[2] == 1 then sc = N.squeeze(sc, 2) else if aware then class = N.reduce('argmax', sc, 2) end sc = N.reduce('max', sc, 2) end end
  if aware and not class and o.class_ids then class = o.class_ids if type(class) == 'table' then class = tensor_from(class, nil, nil, ort) elseif not is_tensor(class) then fail('class_ids must be a table or %s', ort and 'onnxruntime.tensor' or 'MLMultiArray') end
    if (select(2, N.info(class))) ~= s[1] then fail(ort and 'class_ids length does not match box count' or 'class_ids and boxes length mismatch') end end
  return N.nms(b, sc, class, number(o, 'iou_threshold', rotated and 0.45 or 0.5), o.score_threshold and number(o, 'score_threshold'), o.top_k and integer(o.top_k))
end
local function box_points(b)
  local ort = N.kind(b) == 1 local v = numbers(b) if type(v[1]) == 'table' then local f = {} for _, r in ipairs(v) do for i = 1, 5 do f[#f + 1] = r[i] end end v = f end
  if #v == 0 or #v % 5 ~= 0 then fail(('rotated boxes %s must have shape [5] or [N, 5]'):format(ort and 'tensor' or 'multi array')) end
  local out = {} for i = 0, #v - 5, 5 do local p, r = { N.corners(v[i + 1], v[i + 2], v[i + 3], v[i + 4], v[i + 5]) }, {} for k, at in ipairs { 5, 3, 1, 7 } do r[k] = { x = p[at], y = p[at + 1] } end out[#out + 1] = r end           -- from the corner at (+w/2, +h/2)
  return #out == 1 and out[1] or out
end
local function rotated_iou(a, b) a, b = numbers(a), numbers(as_tensor(b, 2)) if #a ~= 5 or #b ~= 5 then fail('rotated_iou expects multi arrays shaped [5] or [1, 5]') end return N.rect_iou(a[1], a[2], a[3], a[4], a[5], b[1], b[2], b[3], b[4], b[5]) end
-- Places on the model's input -> places on the picture: x = (x' - offset) / scale, then cut to clip_width or src_width. Nothing given: left alone (if_given).
local INF = math.huge
local function transform(m, if_given, pads, both)
  local ox, oy, sx, sy = m.offset_x, m.offset_y, m.scale_x, m.scale_y if if_given and ox == nil and oy == nil and sx == nil and sy == nil then return end
  ox, oy, sx, sy = number(m, 'offset_x', pads and number(m, 'pad_left', 0) or 0), number(m, 'offset_y', pads and number(m, 'pad_top', 0) or 0), number(m, 'scale_x', 1), number(m, 'scale_y', 1)
  if sx == 0 or sy == 0 or sx ~= sx or sy ~= sy or sx - sx ~= 0 or sy - sy ~= 0 then fail('scale_x and scale_y must be finite and non-zero') end
  local w, h = number(m, 'clip_width', number(m, 'src_width')), number(m, 'clip_height', number(m, 'src_height')) if both and (w or h) then w, h = w or 0, h or 0 end      -- one of them given: the other one counts as 0
  return { 1 / sx, -ox / sx, w and 0.0 or -INF, w and w + 0.0 or INF }, { 1 / sy, -oy / sy, h and 0.0 or -INF, h and h + 0.0 or INF }, sx, sy
end
local function columns(t, step, x, y)                                                          -- { factor, sum, least, most } for x and y in every group of step columns
  local s = shape_of(t) local w, k = s[#s], {} for c = 0, w - 1 do local r = c % step local q = r == 0 and x or r == 1 and y or { 1, 0, -INF, INF } for i = 1, 4 do k[4 * c + i] = q[i] end end
  return N.affine(real(t), k)
end
local function scale_boxes(b, m) b = as_tensor(b) expect('scale_boxes', b, 4) table_arg(m, 2) return columns(b, 2, transform(m, false, false, true)) end
local function limits_ok(w, h) if not (w >= 0 and h >= 0 and w < INF and h < INF) then fail('clip width and height must be finite and >= 0') end end
local function clip_boxes(b, w, h) b = as_tensor(b) expect('clip_boxes', b, 4) w, h = number_arg(w, 2), number_arg(h, 3) limits_ok(w, h) return columns(b, 2, { 1, 0, 0, w }, { 1, 0, 0, h }) end
-- [N, P*D] (or [N, P, D]) -> [N, P, D]
local function points_of(t, count, dim, words, given)
  local s = shape_of(t) if #s == 3 then return t end if #s ~= 2 then fail(given) end local w = s[2]
  if not count then if w % dim ~= 0 then fail('%s is required when tensor width is not divisible by %s', words[1], words[2]) end count = w // dim end
  if count * dim ~= w then fail(words[3]) end return N.reshape(select(5, N.info(t)) and t or N.cast(t), { s[1], count, dim })
end
local KEY = { 'keypoint_count', 'keypoint_dim', 'tensor width does not match keypoint_count * keypoint_dim' } local POINT = { 'point_count', 'point_dim', 'point tensor width does not match point_count * point_dim' }
local function reshape_keypoints(p, count, dim)
  p = as_tensor(p) if count ~= nil then count = integer(count, 2) if count < 1 then count = nil end end if dim ~= nil then dim = integer(dim, 3) if dim < 2 then fail('keypoint_dim must be >= 2') end end
  return points_of(p, count, dim or 3, KEY, 'reshape_keypoints expects tensor shape [N, P*D] or [N, P, D]')
end
local function point_rule(o, i, dim) o = options(o, i) local d, c = first(o, 'point_dim', 'keypoint_dim'), first(o, 'point_count', 'keypoint_count') if c ~= nil then c = integer(c) if c < 1 then c = nil end end if d ~= nil then d = integer(d) if d < 2 then fail('point_dim must be >= 2') end end return c, d or dim end
local function flat_points(name, p, o, i, dim)                                                 -- [N, P*D] only
  p = as_tensor(p) local count, d = point_rule(o, i, dim) if #shape_of(p) ~= 2 then if N.kind(p) == 1 then fail(name .. ' expects tensor shape [N, ' .. (dim == 3 and 'K' or 'P') .. '*D]') end arg(1, name .. ' expects tensor shape [N, P*D]') end
  return points_of(p, count, d, POINT, ''), d
end
local function scale_points(name, p, m, o, dim) local ort = N.kind(p) == 1 as_tensor(p) table_arg(m, 2) if ort and dim == 3 and type(o) ~= 'table' then table_arg(o, 3) end local t, d = flat_points(name, p, o, 3, dim) return columns(t, d, transform(m, false, false, true)) end
local function clip_keypoints(p, w, h, o) as_tensor(p) w, h = number_arg(w, 2), number_arg(h, 3) limits_ok(w, h) local t, d = flat_points('clip_keypoints', p, o, 4, 3) return columns(t, d, { 1, 0, 0, w }, { 1, 0, 0, h }) end

-- ---------- records ----------
local function whole(v) return math.tointeger(v) or v end
local function must(v, i, ort) if not is_tensor(v) then arg(i, ort and 'onnxruntime.tensor expected, got ' .. got(v) or 'expected MLMultiArray') end return N.table(v) end
local function kept(v, n, i, ort) if v == nil then return end v = must(v, i, ort) if #v ~= n then if ort then fail('keep_indices length mismatch') end arg(i, 'keep_indices length mismatch') end return v end
local function records_from_boxes(boxes, scores, classes, keep)                                -- keep: numbers of the rows that the boxes came from
  local ort = N.kind(boxes) == 1 local b = as_tensor(boxes) local n = expect('records_from_boxes', b, 4, 1, 'boxes')[1] local v, sc, cl, out = N.table(b), must(scores, 2, ort), must(classes, 3, ort), {}
  if #sc ~= n or #cl ~= n then arg(2, 'scores/class_ids length mismatch') end keep = kept(keep, n, 4, ort)
  for r = 1, n do local x1, y1, x2, y2 = table.unpack(v, 4 * r - 3, 4 * r)
    out[r] = { box = { x1, y1, x2, y2 }, score = sc[r], class_id = whole(cl[r]), row_index = keep and whole(keep[r]) or r, x1 = x1, y1 = y1, x2 = x2, y2 = y2, width = x2 - x1, height = y2 - y1, cx = (x1 + x2) / 2, cy = (y1 + y2) / 2 } end
  return out
end
local function obb_records(rows, scores, classes, angles, keep, o)                              -- x_index … count from 0
  local ort = N.kind(rows) == 1 o = options(o, 6) local t = as_tensor(rows) local s = shape_of(t) if #s ~= 2 then fail('obb_records_from_rows expects tensor shape [N, K]') end
  local n, w, v, sc, cl, out = s[1], s[2], N.table(t), must(scores, 2, ort), must(classes, 3, ort), {} if #sc ~= n or #cl ~= n then arg(2, 'scores/class_ids length mismatch') end
  local an = angles ~= nil and must(angles, 4, ort) or nil if an and #an ~= n then arg(4, 'angles length mismatch') end keep = kept(keep, n, 5, ort)
  local at = {} for i, k in ipairs { 'x_index', 'y_index', 'width_index', 'height_index' } do at[i] = o[k] ~= nil and integer(o[k]) or i - 1 if at[i] < 0 or at[i] >= w then local why = 'obb_records_from_rows column index out of range' if ort then fail(why) end arg(6, why) end at[i] = at[i] + 1 end
  for r = 1, n do local p = (r - 1) * w out[r] = { cx = v[p + at[1]], cy = v[p + at[2]], w = v[p + at[3]], h = v[p + at[4]], theta = an and an[r] or 0.0, score = sc[r], class_id = whole(cl[r]), row_index = keep and whole(keep[r]) or r } end
  return out
end
local function points_to_records(p, o)
  p = as_tensor(p) local count, dim = point_rule(o, 2, 2) p = points_of(p, count, dim, POINT, 'points_to_records expects tensor shape [N, P, D] or [N, P*D]') local s, v, out = shape_of(p), N.table(p), {}
  for i = 0, s[1] - 1 do local one = {} for k = 0, s[2] - 1 do local q = (i * s[2] + k) * s[3] one[k + 1] = { x = v[q + 1], y = v[q + 2], score = s[3] > 2 and v[q + 3] or nil } end out[i + 1] = one end
  return out
end

-- ---------- decoders ----------
-- A schema: where the columns are (from 0, from the end when negative), how a score is made, the limits. The names are those the original reads, the first one given counts.
local INDEX = { x_index = { 'x_index', 'cx_index', 'x1_index' }, y_index = { 'y_index', 'cy_index', 'y1_index' }, width_index = { 'width_index', 'w_index', 'x2_index' }, height_index = { 'height_index', 'h_index', 'y2_index' } }
local BOX = { 'x_index', 'y_index', 'width_index', 'height_index' } local TASK = { detect = 'detect', obb = 'obb', classify = 'classify', cls = 'classify' }
local MODE = { class_only = 0, objectness_only = 1, objectness_times_class = 2 }
local function schema_of(s)
  s = options(s, 1) for _, k in ipairs { 'task', 'prediction_layout', 'box_format', 'score_mode', 'classification_mode' } do if s[k] ~= nil then string_arg(s[k], -1) end end
  local function place(v, k) if type(v) == 'string' then v = tonumber(v) end if type(v) ~= 'number' then fail('field `%s` must be an integer', k) end return math.tointeger(v) or 0 end                    -- 1.5 counts as 0
  if s.box_indices ~= nil then local v = s.box_indices local good = type(v) == 'table' and #v == 4 for i = 1, 4 do good = good and math.type(v[i]) == 'integer' end if not good then fail('box_indices must be an array of 4 integers') end end
  local task = TASK[s.task == nil and 'detect' or s.task] or fail('unsupported decoder task') local cls = task == 'classify'
  local r = { task = task, prediction_layout = s.prediction_layout or 'auto', box_format = s.box_format or 'cxcywh', score_mode = s.score_mode or 'class_only', classification_mode = s.classification_mode or 'auto' }
  if r.prediction_layout ~= 'auto' and r.prediction_layout ~= 'channels_first' and r.prediction_layout ~= 'rows_first' then fail('unsupported prediction_layout') end if r.box_format ~= 'cxcywh' and r.box_format ~= 'xyxy' then fail('unsupported box_format') end
  if not MODE[r.score_mode] then fail('unsupported score_mode') end if r.classification_mode ~= 'auto' and r.classification_mode ~= 'logits' and r.classification_mode ~= 'probabilities' then fail('unsupported classification_mode') end
  for i, k in ipairs(BOX) do local v = first(s, table.unpack(INDEX[k])) if v == nil and s.box_indices then v = s.box_indices[i] end if v == nil then v = i - 1 end r[k] = place(v, k) end
  for k, d in pairs { objectness_index = -1, angle_index = -1, class_start = cls and 0 or 4 } do local v = s[k] if v == nil then v = d end r[k] = place(v, k) end
  if s.class_end ~= nil then r.class_end = place(s.class_end, 'class_end') elseif task == 'obb' then r.class_end = -1 end
  if s.class_aware ~= nil then r.class_aware = s.class_aware and true or false else r.class_aware = true end r.apply_softmax = s.apply_softmax and true or false r._soft = s.apply_softmax
  local low, over, most = first(s, 'score_threshold', 'confidence'), first(s, 'iou_threshold', 'iou'), first(s, 'top_k', 'max_det')
  r.score_threshold, r.iou_threshold, r.top_k = low ~= nil and number_arg(low, -1) + 0.0 or cls and -INF or 0.25, over ~= nil and number_arg(over, -1) + 0.0 or 0.45, most ~= nil and integer(most) or cls and 5 or 0
  return r
end
local ORT = false                                                                             -- which library the decoder that runs belongs to (words only)
local function limits(o, r) local low, over, most, aware = first(o, 'confidence', 'conf'), first(o, 'iou_threshold', 'iou'), first(o, 'top_k', 'max_det'), o.class_aware
  if aware == nil then aware = r.class_aware end if low ~= nil then low = number_arg(low, -1) else low = r.score_threshold end if over ~= nil then over = number_arg(over, -1) else over = r.iou_threshold end if most ~= nil then most = integer(most) else most = r.top_k end
  if o.batch_index ~= nil then integer(o.batch_index) end for _, k in ipairs { 'clip_width', 'clip_height', 'src_width', 'src_height' } do number(o, k) end return low, over, most, aware end
local function wanted(o) local v = o.class_ids if v == nil then return end if type(v) ~= 'table' and not is_tensor(v) then fail(ORT and 'class_ids must be a table' or 'class_ids must be a table or MLMultiArray') end v = numbers(v) if #v == 0 then return end local set = {} for _, k in ipairs(v) do set[whole(k)] = true end return set end
local function batch_of(o, n) local i = o.batch_index == nil and 1 or integer(o.batch_index) if i < 1 or i > n then fail('batch_index out of range') end return i end
-- [R, K], [K, R], with a batch in front (one of it is taken) -> [R, K]
local function matrix(t, o, r)
  if #shape_of(t) > 3 then fail('yolo decode expects MLMultiArray shape [C], [R, C] or [N, R, C]') end
  t = N.squeeze(t) local s = shape_of(t) if #s == 3 then t = N.select(t, 1, batch_of(o, s[1])) s = shape_of(t) end if #s ~= 2 then fail('detect-style decode requires rank 2 or 3 after squeezing singleton axes') end
  local a, b, flip = s[1], s[2], nil if r.prediction_layout == 'channels_first' then flip = true elseif r.prediction_layout == 'rows_first' then flip = false elseif a < 5 and b < 5 then fail('unsupported detect output layout') else flip = b < 5 or a >= 5 and a <= b end
  if flip then t = N.transpose(t) s = { b, a } end return t, s
end
-- the common part of all detectors -> what decode_matrix_candidates gives
local function candidates(out, o, r, has)
  local t, s = matrix(as_tensor(out), o, r) local w, obb = s[2], r.task == 'obb'
  local function at(k, i) i = i < 0 and i + w or i if i < 0 or i >= w then fail('%s out of range', k) end return i end
  local c = {} for i, k in ipairs(BOX) do c['c' .. i] = at(k, r[k]) end
  local mode, start, stop, obj = MODE[r.score_mode], r.class_start, r.class_end, r.objectness_index if has then mode, obj, start = 2, 4, 5 end
  local angle = obb and at('angle_index', r.angle_index) or -1 if obb and (stop == nil or stop == -1) then stop = angle elseif stop == nil then stop = w elseif stop < 0 then stop = stop + w end
  if stop > w then fail('class_end out of range') end if start < 0 then start = start + w end if stop < start then if obb or r.class_end then fail('class_end must be >= class_start') end stop = start end
  if mode == 0 and stop <= start then fail('class_only score mode requires class scores') end if mode == 2 and (obj < 0 or obj >= w or stop <= start) then fail('objectness_times_class requires objectness and class scores') end if mode == 1 and (obj < 0 or obj >= w) then fail('objectness_only score mode requires objectness') end
  local low, over, most, aware = limits(o, r) c.objectness, c.angle, c.first, c.last, c.mode, c.threshold, c.only = mode > 0 and obj or -1, angle, start, stop, mode, low, wanted(o)
  local raw, scores, ids, rows, angles = N.candidates(t, c) local boxes = raw if obb or r.box_format == 'cxcywh' then boxes = edges(raw) end if most <= 0 then most = nil end
  local keep = N.nms(obb and N.concat({ raw, N.unsqueeze(angles, 2) }, 2) or boxes, scores, aware and ids or nil, over, nil, most)
  local function pick(v) return v and N.index(v, 1, keep, true) end
  rows = pick(rows) return { boxes = pick(boxes), scores = pick(scores), class_ids = pick(ids), keep_indices = rows, angles = pick(angles) }, pick(raw), t                 -- amounts in double
end
local function detections(c, raw, o, obb)
  local x, y, sx, sy = transform(o, true, false, true) local out, sc, id = {}, N.table(c.scores), N.table(c.class_ids)
  if obb then local v, an = N.table(raw), N.table(c.angles) for i = 1, #sc do local p = 4 * i local cx, cy, w, h = v[p - 3], v[p - 2], v[p - 1], v[p] if x then cx, cy, w, h = cx * x[1] + x[2], cy * y[1] + y[2], w / sx, h / sy end out[i] = { cx = cx, cy = cy, w = w, h = h, theta = an[i], score = sc[i], class_id = id[i] } end return out end
  local v = N.table(c.boxes) if x then for i = 1, #v do local q = i % 2 == 1 and x or y v[i] = math.min(math.max(v[i] * q[1] + q[2], q[3]), q[4]) end end for i = 1, #sc do local p = 4 * i out[i] = { box = { v[p - 3], v[p - 2], v[p - 1], v[p] }, score = sc[i], class_id = id[i] } end return out
end
local function classify(out, o, r)                                                              -- [C], [R, C] or [N, R, C] -> { { class_id, score, value }, … }, best first
  local t = as_tensor(out) local s = shape_of(t) if #s > 3 then fail('yolo decode expects MLMultiArray shape [C], [R, C] or [N, R, C]') end if #s == 3 then t = N.select(t, 1, batch_of(o, s[1])) if s[2] > 1 then t = N.select(t, 1, 1) else t = N.reshape(t, { s[3] }) end elseif #s == 2 then t = N.select(t, 1, batch_of(o, s[1])) end
  local v, sum, least = N.table(t), 0, INF for _, x in ipairs(v) do sum = sum + x least = math.min(least, x) end
  local soft = o.apply_softmax if soft == nil then soft = r._soft end if soft == nil then local m = r.classification_mode if m == 'auto' then soft = not (least >= 0 and math.abs(sum - 1) <= 1e-3) else soft = m == 'logits' end end
  local p = v if soft then local top, all = -INF, 0 for _, x in ipairs(v) do top = math.max(top, x) end p = {} for i, x in ipairs(v) do p[i] = math.exp(x - top) all = all + p[i] end for i = 1, #p do p[i] = p[i] / all end end
  local low, _, most = limits(o, r) local set, first_, list = wanted(o), r.class_start, {}
  for i = 1, #v do local id = i - 1 - first_ if id >= 0 and (not r.class_end or r.class_end < 0 or i <= r.class_end) and p[i] >= low and (not set or set[id]) then list[#list + 1] = { class_id = id, score = p[i], value = v[i] } end end
  table.sort(list, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.class_id < b.class_id end) if most > 0 then for i = #list, most + 1, -1 do list[i] = nil end end return list
end
local function decode(out, o, r, has) ORT = N.kind(out) == 1 if r.task == 'classify' then return classify(out, o, r) end local c, raw = candidates(out, o, r, has) return detections(c, raw, o, r.task == 'obb') end
local function decode_yolo(out, o) o = options(o) return decode(out, o, schema_of {}, o.has_objectness) end
local function decode_yolo_obb(out, o) o = options(o) return decode(out, o, schema_of { task = 'obb' }) end
local function decode_dense(out, o)                                                             -- x, y, log w, log h[, objectness], classes on grids of the given strides, one after the other; no suppression
  if type(o) ~= 'table' then fail('decode_dense_detection options must be a table') end if N.kind(out) == 1 then local n = #shape_of(out) if n ~= 2 and n ~= 3 then fail('dense detection output must have shape [R, C] or [N, R, C]') end end if o.strides == nil then fail('decode_dense_detection requires strides') end if type(o.strides) ~= 'table' then fail(N.kind(out) == 1 and 'shape must be a table' or 'strides must be a table') end if #o.strides == 0 then fail('decode_dense_detection requires non-empty strides') end
  for _, k in ipairs { 'decode_width', 'decode_height' } do if o[k] == nil or integer(o[k]) < 1 then fail('decode_dense_detection requires decode_width and decode_height') end end if o.box_encoding ~= nil then string_arg(o.box_encoding, -1) end for _, k in ipairs { 'meta', 'image_meta' } do if o[k] ~= nil and type(o[k]) ~= 'table' then fail('meta must be a table') end end if (o.box_encoding or 'grid_center_log_wh') ~= 'grid_center_log_wh' then fail("decode_dense_detection currently supports only box_encoding='grid_center_log_wh'") end
  local W, H = integer(o.decode_width), integer(o.decode_height)
  local grid = {} for _, st in ipairs(o.strides) do st = integer(st) if st < 1 then fail('strides must be positive integers') end for y = 0, H // st - 1 do for x = 0, W // st - 1 do grid[#grid + 1] = { x, y, st } end end end
  local t = as_tensor(out) local s = shape_of(t) if #s == 2 then t = N.unsqueeze(t, 1) s = shape_of(t) end if #s ~= 3 then fail('decode_dense_detection expects tensor shape [R, C] or [N, R, C]') end if s[2] > #grid then fail('dense detection rows exceed decoded grid cells') end local all = {}
  for i = 1, s[1] do local b, sc, ids = N.dense(N.select(t, 1, i), grid, number(o, 'score_threshold', -INF), o.has_objectness ~= false) local m = o.meta or o.image_meta
    if type(m) == 'table' then local x, y = transform(m, false, true) if o.clip_boxes == false then x[3], x[4], y[3], y[4] = -INF, INF, -INF, INF end b = columns(b, 2, x, y) end all[i] = { boxes = b, scores = sc, labels = ids } end
  return #all == 1 and all[1] or all
end
local Decoder, inner = { coreml = {}, onnxruntime = {} }, setmetatable({}, { __mode = 'k' })
for lib, mt in pairs(Decoder) do mt.__name = lib .. '.decoder' mt.__tostring = function(self) local r = inner[self] return lib .. '.decoder' .. (r and '{' .. r.task .. '}' or r == false and '{destroyed}' or '') end mt.__gc = function(self) if inner[self] then inner[self] = false end end mt.__index = {
  decode = safe(function(self, out, o) local r = inner[self] if r == false then arg(1, 'the ' .. lib .. '.decoder has been destroyed') end if not r then arg(1, lib .. '.decoder expected, got ' .. got(self)) end if not is_tensor(out) then arg(2, lib == 'coreml' and 'expected MLMultiArray' or 'onnxruntime.tensor expected, got ' .. got(out)) end if o ~= nil and type(o) ~= 'table' then fail('decoder options must be a table') end return decode(out, o or {}, r) end),
  task = function(self) return inner[self].task end, schema = function(self) local c = {} for k, v in pairs(inner[self]) do if k ~= '_soft' then c[k] = v end end return c end }
  if lib == 'onnxruntime' then local m = mt.__index                                              -- release(), is_released(): the newest original (1.3.8-20261225), observed 25 Dec 2026
    local function own(self, alive) local r = inner[self] if r == nil then arg(1, 'onnxruntime.decoder expected, got ' .. got(self)) end if alive and not r then arg(1, 'the onnxruntime.decoder has been destroyed') end return r end
    local task, schema = m.task, m.schema m.task, m.schema = safe(function(self) own(self, true) return task(self) end), safe(function(self) own(self, true) return schema(self) end)
    m.release, m.is_released = safe(function(self) own(self) inner[self] = false return true end), safe(function(self) return not own(self) end)
  end end
local function create_decoder(schema, ort) local r = schema_of(schema) local d = N.object(Decoder[ort and 'onnxruntime' or 'coreml']) inner[d] = r return d end

-- ---------- masks ----------
-- A mask is a table: see tsr_mask in TensorCore.h.
local function mask_of(m, i) if is_tensor(m) and N.kind(m) ~= 1 then return N.masks(m, 0.5)[1] end return table_arg(m, i) end
local function mask_list(m) if is_tensor(m) and N.kind(m) ~= 1 then return N.masks(m, 0.5) end return table_arg(m, 1) end      -- one mask alone counts as an empty list, as in the original
local function crop_masks(m, boxes) m = mask_list(m) local ort = N.kind(boxes) == 1 boxes = as_tensor(boxes, 2) local s = expect('crop_masks_by_boxes', boxes, 4, 2) if s[1] ~= #m then if ort then fail('masks and boxes count must match') end arg(2, 'masks and boxes count must match') end local v, out = N.table(boxes), {} for i, one in ipairs(m) do out[i] = N.mask_crop(one, table.unpack(v, 4 * i - 3, 4 * i)) end return out end
local function resize_masks(m, w, h, o)
  m = mask_list(m) w, h = number_arg(w, 2), number_arg(h, 3) o = options(o, 4) if o.interpolation ~= nil and o.interpolation ~= 'nearest' then arg(4, 'only nearest interpolation is supported') end if w < 1 or h < 1 then arg(2, 'resize target size must be positive') end
  local out = {} for i, one in ipairs(m) do out[i] = N.mask_resize(one, integer(w, 2), integer(h, 3)) end return out
end
-- With a size the shapes are compared, wherever they lie: each mask is cut to its bounds and drawn W x H (nearest pixel).
local function shape_iou(a, b, W, H)
  local function reader(m)
    local bits, wide, q = m.bits, m.width, m.bounds
    if not q then local x0, y0, x1, y1 = INF, INF, -1, -1 for k, v in pairs(bits or {}) do if v and v ~= 0 then local x, y = (k - 1) % wide, (k - 1) // wide x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y) end end if x1 < 0 then return end q = { x0, y0, x1 + 1, y1 + 1 } end
    local x0, y0, w, h = q[1], q[2], q[3] - q[1], q[4] - q[2] return function(x, y) local v = bits[(y0 + y * h // H) * wide + x0 + x * w // W + 1] return v and v ~= 0 end
  end
  local f, g = reader(a), reader(b) if not f or not g then return 0.0 end local both, any = 0, 0
  for y = 0, H - 1 do for x = 0, W - 1 do local p, q = f(x, y), g(x, y) if p or q then any = any + 1 if p and q then both = both + 1 end end end end return any > 0 and both / any or 0.0
end
local function mask_iou(a, b, o, ort)
  a, b = mask_of(a, 1), mask_of(b, 2) o = options(o, 3) local w, h = o.width, o.height if o.compare_size ~= nil then w = integer(o.compare_size) h = w end if w ~= nil then w = integer(w) end if h ~= nil then h = integer(h) end
  if w and h then if w > 0 and h > 0 then return shape_iou(a, b, w, h) end end if not ort then return N.mask_iou(a, b) end
  local ok, v = pcall(N.mask_iou, a, b) if ok then return v end if type(v) == 'string' and v:find('mask sizes', 1, true) then fail((v:gsub('^\1%d+:', ''))) end error(v, 0)
end
local function proto_masks(proto, coeffs, boxes, W, H, o)
  local s = shape_of(proto) if #s == 4 and s[1] == 1 then proto = N.select(proto, 1, 1) end coeffs, boxes = as_tensor(coeffs, 2), as_tensor(boxes, 3) W, H = number_arg(W, 4), number_arg(H, 5) o = options(o, 6)
  return N.proto(proto, coeffs, boxes, W, H, number(o, 'threshold', 0))                                       -- the sum itself against it
end
local function db_postprocess(map, o)
  local ort = N.kind(map) == 1 o = options(o) map = as_tensor(map) local s = shape_of(map) while #s > 2 and #s < 5 do map = N.select(map, 1, 1) s = shape_of(map) end if #s ~= 2 then fail(('db_postprocess expects %s shape [H, W], [C, H, W] or [N, C, H, W]'):format(ort and 'tensor' or 'MLMultiArray')) end
  local mode = o.score_mode if mode ~= nil then string_arg(mode, -1) end for _, k in ipairs { 'meta', 'image_meta' } do if o[k] ~= nil and type(o[k]) ~= 'table' then fail('db meta must be a table') end end if mode ~= nil and mode ~= 'polygon' and mode ~= 'box' then fail('db_postprocess score_mode must be polygon or box') end local outline = o.use_polygon_score if mode then outline = mode == 'polygon' elseif outline == nil then outline = true end
  local m, x, y = o.meta or o.image_meta, nil, nil if type(m) == 'table' then x, y = transform(m, false, true) end local out = {}
  local function low(k, d) return number(o, k, d) end
  for _, r in ipairs(N.db(map, low('thresh', 0.3), low('box_thresh', 0.5), low('unclip_ratio', 1.6), integer(o.max_candidates == nil and 1000 or o.max_candidates), low('min_size', 3), low('min_box_size', 5), o.use_dilate and true or false, outline and true or false)) do
    local p, b = {}, {} for k = 1, 4 do local u, v = r[2 * k], r[2 * k + 1] if x then u, v = math.min(math.max(u * x[1] + x[2], x[3]), x[4]), math.min(math.max(v * y[1] + y[2], y[3]), y[4]) end p[k], b[k] = { x = u, y = v }, { x = u, y = v } end
    local function side(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end if side(p[1], p[2]) >= 4 and side(p[2], p[3]) >= 4 then out[#out + 1] = { score = r[1], points = p, box = b } end      -- on the picture, whatever the options say
  end
  return out
end

-- ---------- tracker: each detection takes the free track of its class that it overlaps most (at least iou_threshold), in the order given ----------
local Tracker, tracks = { coreml = {}, onnxruntime = {} }, setmetatable({}, { __mode = 'k' })
local function overlap(a, b) local x, y = math.min(a[3], b[3]) - math.max(a[1], b[1]), math.min(a[4], b[4]) - math.max(a[2], b[2]) local i = x > 0 and y > 0 and x * y or 0 local u = (a[3] - a[1]) * (a[4] - a[2]) + (b[3] - b[1]) * (b[4] - b[2]) - i return u > 0 and i / u or 0 end
local function tracks_of(self, lib) local r = tracks[self] if r == nil then arg(1, lib .. '.tracker expected, got ' .. got(self)) elseif not r then arg(1, 'the ' .. lib .. '.tracker has been destroyed') end return r end
for lib, mt in pairs(Tracker) do mt.__name = lib .. '.tracker' mt.__tostring = function(self) local r = tracks[self] if not r and lib == 'onnxruntime' then error("bad argument #1 to '?' (the onnxruntime.tracker has been destroyed)", 0) end return lib .. '.tracker' .. (r and '{' .. #r.list .. ' tracks}' or ': destroyed') end mt.__gc = function(self) if tracks[self] then tracks[self] = false end end mt.__index = {
  update = safe(function(self, list, time)
    local r = tracks_of(self, lib) if list == nil then list = {} end table_arg(list, 2) if time ~= nil then time = number_arg(time, 3) end time = whole(time or 0) local boxes = {} local function wrong(s) arg(0, s) end
    for i, d in ipairs(list) do if type(d) ~= 'table' then wrong('tracker detections must contain tables') end local b = d.box if type(b) ~= 'table' then wrong('tracker detection box must be a table') end boxes[i] = {}
      for k = 1, 4 do boxes[i][k] = type(b[k]) == 'number' and b[k] + 0.0 or wrong('tracker detection box must contain 4 numeric values') end if d.score ~= nil and type(d.score) ~= 'number' then wrong('tracker detection score must be numeric') end end
    for _, t in ipairs(r.list) do t.age = t.age + 1 end local used, out, n = {}, {}, #r.list
    for i, d in ipairs(list) do local best, at = r.iou, nil for k = 1, n do local t = r.list[k] if not used[k] and (t.class_id == nil or d.class_id == nil or t.class_id == d.class_id) then local v = overlap(t.box, boxes[i]) if v > 0 and (at and v > best or not at and v >= best) then best, at = v, k end end end
      local t if at then used[at] = true t = r.list[at] t.hits = t.hits + 1 else t = { id = r.next, hits = 1, first_seen = time } r.next = r.next + 1 r.list[#r.list + 1] = t end
      t.age, t.box, t.score, t.class_id, t.last_seen = 0, boxes[i], (d.score or 0) + 0.0, d.class_id, time local c = {} for k, v in pairs(d) do c[k] = v end c.track_age, c.track_hits, c.track_id = 0, t.hits, t.hits >= r.hits and t.id or nil if t.hits == 1 and r.iou > 1 then c.track_hits, c.track_id = 0, nil end out[i] = c end
    for k = #r.list, 1, -1 do if r.list[k].age > r.age then table.remove(r.list, k) end end return out
  end),
  reset = safe(function(self) local r = tracks_of(self, lib) r.list, r.next = {}, 1 return true end),
  state = safe(function(self) local out = {} for i, t in ipairs(tracks_of(self, lib).list) do local c = {} for k, v in pairs(t) do c[k] = v end c.box = { table.unpack(t.box) } out[i] = c end return out end),
  close = safe(function(self) tracks_of(self, lib) tracks[self] = false return true end) }
  if lib == 'onnxruntime' then local m = mt.__index                                              -- observed on the newest original: release is close, both may be repeated
    local function own(self) local r = tracks[self] if r == nil then arg(1, 'onnxruntime.tracker expected, got ' .. got(self)) end return r end
    m.close = safe(function(self) own(self) tracks[self] = false return true end) m.release = m.close
    m.is_closed = safe(function(self) return not own(self) end) m.is_released = m.is_closed
  end end
local function tracker(o, ort) o = options(o, 1) local function amount(k, d) return tonumber(o[k]) or d end local t = N.object(Tracker[ort and 'onnxruntime' or 'coreml']) tracks[t] = { iou = amount('iou_threshold', 0.3), age = amount('max_age', 30), hits = amount('min_hits', 1), list = {}, next = 1 } return t end

-- ---------- texts, choices ----------
local function ctc(logits, o)                                                                  -- indices count from 0; the text takes charset[index + 1]
  o = options(o) local t = as_tensor(logits) local s = shape_of(t)
  if #s == 3 then local out = {} for i = 1, s[1] do out[i] = ctc(N.select(t, 1, i), o) end return out end if #s ~= 2 then fail('logits must have shape [T, C] or [N, T, C]') end
  local blank, set, n = integer(o.blank_index == nil and 0 or o.blank_index), o.charset, s[2] if blank < 0 or blank >= n then fail('blank_index is out of range') end if set ~= nil then table_arg(set, -1) end
  local soft, all = o.apply_softmax, o.return_probabilities local v = (soft or all) and N.table(N.soft('softmax', t, 2, true)) local best, last = N.table(N.reduce('argmax', t, 2)), nil
  local ids, text, sum, rows, top = {}, {}, 0, {}, 0
  for i, c in ipairs(best) do c = c - 1
    if v then top = top + v[(i - 1) * n + c + 1] if all then rows[i] = table.move(v, (i - 1) * n + 1, i * n, 1, {}) end end
    if c ~= blank and (o.merge_repeated == false or c ~= last) then ids[#ids + 1] = c if set then text[#text + 1] = set[c + 1] or '' end if soft then sum = sum + v[(i - 1) * n + c + 1] end end last = c
  end
  local mean = all and (#best > 0 and top / #best or 0.0) or nil
  return { indices = ids, text = set and table.concat(text) or nil, confidence = soft and (#ids > 0 and sum / #ids or 0.0) or mean, probabilities = all and rows or nil, probability_confidence = mean }
end
-- mt19937_64 -> numbers in [0, 1): the original draws with it, so that a seed gives the same places there and here (24 recorded draws)
local function twister(seed)
  local mt, at = { [0] = seed }, 312 for i = 1, 311 do mt[i] = 6364136223846793005 * (mt[i - 1] ~ (mt[i - 1] >> 62)) + i end
  return function()
    if at == 312 then for k = 0, 311 do local y = mt[k] & ~0x7FFFFFFF | mt[(k + 1) % 312] & 0x7FFFFFFF mt[k] = mt[(k + 156) % 312] ~ (y >> 1) ~ (y & 1) * 0xB5026F5AA96619E9 end at = 0 end
    local y = mt[at] at = at + 1 y = y ~ (y >> 29) & 0x5555555555555555 y = y ~ (y << 17) & 0x71D67FFFEDA60000 y = y ~ (y << 37) & 0xFFF7EEE000000000 y = y ~ (y >> 43) return ((y >> 11) * 2048.0 + (y & 2047)) / 2.0 ^ 64
  end
end
local function sample(logits, o)
  o = options(o) local t = as_tensor(logits) local s, ort = shape_of(t), N.kind(t) == 1
  local function given(k, whole) local v = o[k] if v == nil then return end if whole then if math.type(v) ~= 'integer' then fail('field `%s` must be an integer', k) end return v end return tonumber(v) or fail('field `%s` must be a number', k) end
  local temperature, many, share, least, seed = given 'temperature' or 1, given('top_k', true), given 'top_p', given 'min_p', given('seed', true) if o.argmax ~= nil and type(o.argmax) ~= 'boolean' then fail('field `argmax` must be a boolean') end
  if many and many < 0 then fail('field `top_k` must be >= 0') end if share and (share <= 0 or share > 1) then fail('field `top_p` must be in (0, 1]') end if least and (least < 0 or least > 1) then fail('field `min_p` must be in [0, 1]') end
  local rnd = seed and twister(seed) or math.random                                             -- with a seed math.random of the script stays as it is
  local function pick(v)
    if o.argmax or temperature <= 0 then return math.tointeger(N.reduce('argmax', v)) end
    local p, ix = N.sort(N.soft('softmax', N.binary('div', v, temperature)), 1, true, many and many > 0 and many or nil) p, ix = N.table(p), N.table(ix)
    local n = #p if least then while n > 1 and p[n] < least * p[1] do n = n - 1 end end local function all() local sum = 0 for i = 1, n do sum = sum + p[i] end return sum end
    if share then local sum, lim = 0, share * all() for i = 1, n do sum = sum + p[i] if sum >= lim then n = i break end end end                                  -- a part of what top_k and min_p left
    local r = rnd() * all() for i = 1, n do r = r - p[i] if r < 0 then return ix[i] end end return ix[n]
  end
  if #s == 1 then local at = pick(t) return ort and at + 0.0 or at end if #s < 1 then fail('logits must have shape [C] or [N, C]') end                                     -- onnxruntime gives a float there
  local n, shape = 1, table.move(s, 1, #s - 1, 1, {}) for i = 1, #shape do n = n * shape[i] end t = N.reshape(select(5, N.info(t)) and t or N.cast(t), { n, s[#s] })
  local out = {} for i = 1, n do out[i] = pick(N.select(t, 1, i)) end return N.from(out, shape, ort and 'int64' or 'int32', ort)
end

-- ---------- bảng hàm và phương thức chung ----------
local function build(ort)
  local M, T = {}, not ort and E.index and E.index.multi_array or {} local function safe(f) return N.safe(f, ort) end
  local function first_type(v) local ty = N.info(v) return ty end
  local fresh = ort and function(t) return N.cast(t) end or function(t) return t end           -- ONNX: hàm đổi hình trả tensor độc lập; CoreML: view dùng chung dữ liệu
  T.shape = safe(shape_of) T[ort and 'type' or 'data_type'] = safe(first_type) T[ort and 'size' or 'count'] = safe(function(self) return (select(2, N.info(self))) end)
  if ort then
    T.rank = safe(function(self) return #shape_of(self) end)
    T.is_released = safe(function(self) local r = N.released(self) if r == nil then arg(1, 'onnxruntime.tensor expected, got ' .. got(self)) end return r end)
    T.release = safe(function(self) if N.released(self) == nil then arg(1, 'onnxruntime.tensor expected, got ' .. got(self)) end N.release(self) return true end)
    T.bytes, T.get = safe(N.bytes), safe(function(self, ...) if select('#', ...) == #shape_of(self) then for i = 1, select('#', ...) do if math.type((select(i, ...))) ~= 'integer' then fail('indices must be integers') end end end return N.get(self, ...) end)
    T.set = safe(function(self, ...) N.set(self, ...) return true end)
    T.fill = safe(function(self, v) if type(v) == 'table' then local ok, t = pcall(N.from, v, shape_of(self), first_type(self), true) if not ok then fail('%s', tostring(t):find 'count' and 'tensor fill data count does not match shape' or tostring(t)) end N.copy_into(self, t) return true end if first_type(self) ~= 'bool' or type(v) ~= 'boolean' then v = number_arg(v, 2) end N.copy_into(self, N.from(v, shape_of(self), first_type(self), true)) return true end)
    T.copy_from_bytes = safe(function(self, s) if type(s) ~= 'string' then arg(2, 'string expected, got ' .. type(s)) end local ty = first_type(self) if #s ~= #N.bytes(self) then fail('byte length does not match tensor size') end N.copy_into(self, N.from_bytes(ty, shape_of(self), s, true)) return true end)
    T.to = safe(function(self, ty) if type(ty) ~= 'string' and type(ty) ~= 'number' then arg(2, 'string expected, got ' .. type(ty)) end if ty == 'string' then fail('string tensor conversion currently only supports string -> string') end return N.cast(self, ty) end)
  else
    T.strides = safe(function(self) local _, _, _, s = N.info(self) return s end)
    T.astype = safe(function(self, ty) if type(ty) ~= 'string' and type(ty) ~= 'number' then arg(2, 'string expected, got ' .. type(ty)) end return N.cast(self, ty) end)
  end
  T.to_table, T.clone = safe(N.table), safe(function(self) return N.cast(self) end)
  T.reshape = safe(function(self, s) return fresh(N.reshape(self, s)) end)
  T.transpose = safe(function(self, axes) if axes == nil then if ort then fail('axes must be a table') end arg(2, 'axes must be a table') end return fresh(N.transpose(self, axes)) end)
  T.squeeze = safe(function(self, d) return fresh(N.squeeze(self, d)) end)
  T.unsqueeze = safe(function(self, d) return fresh(N.unsqueeze(self, d)) end)
  T.flatten = safe(function(self, a, b)
    local s = shape_of(self) a, b = integer(a or 1, 2), integer(b or #s, 3) if a < 1 or a > #s then if ort then fail('flatten dimensions are out of range') end arg(2, 'flatten start_dim out of range') end if b > #s or a > b then if ort then fail('flatten dimensions are out of range') end arg(3, 'flatten end_dim out of range') end
    local r, p = {}, 1 for i, n in ipairs(s) do if i >= a and i <= b then p = p * n if i == b then r[#r + 1] = p end else r[#r + 1] = n end end return fresh(N.reshape(self, r))
  end)
  T.slice, T.select = safe(N.slice), safe(N.select) T.gather = safe(N.index)
  T.dot = safe(N.dot)
  for _, op in ipairs { 'add', 'sub', 'mul', 'div' } do T[op] = safe(function(self, v) if op == 'div' and tonumber(v) == 0 then if ort then fail('division by zero') end arg(2, 'division by zero') end return N.binary(op, self, v) end) end
  T.clamp = safe(function(self, lo, hi) return N.unary('clamp', self, lo, hi) end)
  T.sigmoid, T.exp, T.matmul = safe(function(self) return N.unary('sigmoid', self) end), safe(function(self) return N.unary('exp', self) end), safe(N.matmul)
  for _, op in ipairs { 'sum', 'mean', 'max', 'min', 'argmax' } do T[op] = safe(function(self, d) return N.reduce(op, self, d) end) end
  for _, op in ipairs { 'softmax', 'normalize' } do T[op] = safe(function(self, d)                   -- without an axis: onnxruntime takes the last one, coreml the whole array (measured on the original)
    if ort or d ~= nil or #shape_of(self) < 2 then return N.soft(op, self, d) end return N.reshape(N.soft(op, N.reshape(self, { (select(2, N.info(self))) }), 1), shape_of(self)) end) end
  T.topk = safe(function(self, k, d) local v, i = N.sort(self, d, true, k, true) return { values = v, indices = i } end)
  T.sort = safe(function(self, d, down) local v, i = N.sort(self, d, down) if ort then return { values = v, indices = i } end return v end)
  T.to_cv_mat = safe(function(self, o)                                                               -- matrix with the values as they are, colours turned to blue, green, red; [batch,] channels first unless the layout says otherwise
    if o ~= nil and type(o) ~= 'table' then arg(2, 'expected options table') end o = o or {} local t, s = self, shape_of(self) if #s == 4 then t = N.select(t, 1, o.batch_index or 1) s = shape_of(t) elseif #s == 2 then s = { 1, s[1], s[2] } end if #s ~= 3 then fail('only 2D, 3D and 4D tensors are supported') end
    local chw = s[1] == 1 or s[1] == 3 or s[1] == 4 if o.layout then chw = (choose(o, 'layout', LAYOUT))[1] end local c, h, w = s[1], s[2], s[3] if not chw then h, w, c = s[1], s[2], s[3] end
    return require('image.cv')._of(h, w, c, N.table(t), chw, choose(o, 'channel_order', ORDER, 'rgb') ~= 'bgr') end)
  if not ort then
    T.clip_boxes, T.xywh_to_xyxy, T.xyxy_to_xywh, T.reshape_keypoints, T.clip_keypoints = safe(clip_boxes), safe(xywh_to_xyxy), safe(xyxy_to_xywh), safe(reshape_keypoints), safe(clip_keypoints)
    T.scale_points = safe(function(self, m, o) return scale_points('scale_points', self, m, o, 2) end)
  end
  if not ort then
    T.take, T.l2_norm = safe(function(self, ix, d) return N.index(self, d or 1, ix) end), safe(function(self) return math.sqrt(N.dot(self, self)) end)
    T.scale = safe(function(self, k) return N.binary('mul', self, tonumber(k) or arg(2, 'number expected, got ' .. type(k))) end)
  end
  if not ort then function T.is_text_tokenizer(v) return E.module.is_text_tokenizer(v) end end
  N.methods(ort, T)

  -- of(name, f): f with the original's words when an argument is no tensor
  local SHORT = { box_points = true, rotated_iou = true, rotated_nms = true }
  local function of(name, f) local words = not ort and 'expected MLMultiArray' or SHORT[name] and 'expected onnxruntime.tensor' return safe(function(v, ...) TENSOR = words as_tensor(v) return f(v, ...) end) end
  M.clamp, M.sigmoid, M.exp, M.matmul = T.clamp, T.sigmoid, T.exp, T.matmul
  if ort then M.clamp, M.sigmoid = of('clamp', function(v, lo, hi) return N.unary('clamp', v, lo, hi) end), of('sigmoid', function(v) return N.unary('sigmoid', v) end) M.exp, M.matmul = of('exp', function(v) return N.unary('exp', v) end), of('matmul', N.matmul) end
  M.where = safe(function(c, x, y) return N.where(c, x, y, ort) end)
  M.concat, M.stack = safe(function(list, d) return N.concat(list, d, false, ort) end), safe(function(list, d) return N.concat(list, d, true, ort) end)
  M.nms = of('nms', function(b, s, o) return nms(b, s, o, false) end) M.rotated_nms = of('rotated_nms', function(b, s, o) return nms(b, s, o, true) end)
  M.box_points, M.rotated_iou, M.xywh_to_xyxy, M.xyxy_to_xywh = of('box_points', box_points), of('rotated_iou', rotated_iou), of('xywh_to_xyxy', xywh_to_xyxy), of('xyxy_to_xywh', xyxy_to_xywh)
  M.create_decoder, M.decode_yolo, M.decode_yolo_obb, M.decode_dense_detection = safe(function(s) return create_decoder(s, ort) end), of('decode_yolo', decode_yolo), of('decode_yolo_obb', decode_yolo_obb), of('decode_dense_detection', decode_dense)
  M.decode_matrix_candidates = of('decode_matrix_candidates', function(out, schema, o) local r = schema_of(schema) if r.task == 'classify' then fail('decode_matrix_candidates requires detect or obb schema') end local c, _, t = candidates(out, options(o, 3), r) c.boxes, c.scores, c.angles = N.cast(c.boxes, 'float32'), N.cast(c.scores, 'float32'), c.angles and N.cast(c.angles, 'float32') c.selected_rows = N.cast(N.index(t, 1, c.keep_indices, true), 'float32') return c end)
  M.records_from_boxes, M.obb_records_from_rows, M.points_to_records = of('records_from_boxes', records_from_boxes), of('obb_records_from_rows', obb_records), of('points_to_records', points_to_records)
  M.threshold_masks = of('threshold_masks', function(m, th) return N.masks(as_tensor(m), number_arg(th, 2)) end)
  M.crop_masks_by_boxes, M.resize_masks, M.mask_iou, M.proto_masks, M.db_postprocess = safe(function(m, b) TENSOR = not ort and 'expected MLMultiArray' return crop_masks(m, b) end), safe(resize_masks), safe(function(a, b, o) return mask_iou(a, b, o, ort) end), of('proto_masks', proto_masks), of('db_postprocess', db_postprocess) M.project_masks = of('project_masks', proto_masks)
  M.mask_to_polygon = safe(function(m, o) m = mask_of(m, 1) o = options(o) local e = number(o, 'epsilon', number(o, 'approx_epsilon', 0)) if not (e >= 0 and e < INF) then fail('epsilon must be finite and >= 0') end return N.mask_polygon(m, e) end)
  M.tracker, M.reshape_keypoints, M.scale_boxes, M.clip_boxes, M.clip_keypoints = safe(function(o) return tracker(o, ort) end), of('reshape_keypoints', reshape_keypoints), of('scale_boxes', scale_boxes), of('clip_boxes', clip_boxes), of('clip_keypoints', clip_keypoints)
  M.scale_points, M.scale_keypoints = of('scale_points', function(p, m, o) return scale_points('scale_points', p, m, o, 2) end), of('scale_keypoints', function(p, m, o) return scale_points('scale_keypoints', p, m, o, 3) end)
  M.ctc_greedy_decode, M.sample_logits = of('ctc_greedy_decode', ctc), of('sample_logits', sample)
  M.tensor_from_image, M.tensor_from_images, M.image_from_tensor = safe(function(i, o) return image_tensor(i, o, ort) end), safe(function(i, o) return images_tensor(i, o, ort) end), safe(function(t, o) return tensor_image(t, o, ort) end)
  M.tensor_from_cv_mat = safe(function(i, o) return matrix_tensor(i, o, ort) end)
  M.tensor_from_quad, M.tensor_from_quads = safe(function(i, q, o) return quad_tensor(i, q, o, ort) end), safe(function(i, q, o) return quads_tensor(i, q, o, ort) end)
  return M
end

local M = E.module for k, v in pairs(build(false)) do M[k] = v end
local function sizes_of(o) local v = o.shape if type(v) ~= 'table' then fail('shape must be a table') end if #v == 0 then fail('shape must not be empty') end for _, n in ipairs(v) do if math.type(n) ~= 'integer' or n < 1 then fail('shape entries must be positive integers') end end return v end
local function type_of(o, i) if type(o.data_type) ~= 'string' and type(o.data_type) ~= 'number' then arg(i, 'field `data_type` must be a string') end return o.data_type end
M.new_multi_array = safe(function(o) if type(o) ~= 'table' then arg(1, 'expected options table') end local s = sizes_of(o) return N.new(type_of(o, 1), s, false) end) M.tensor = M.new_multi_array
M.multi_array_from_table = safe(function(d, o) if type(d) ~= 'table' or type(o) ~= 'table' then arg(1, 'expected data table and options table') end local s = sizes_of(o) local ty = type_of(o, 2) if #d == 0 then fail('multi array data must be a non-empty array table') end return N.from(d, s, ty, false) end) M.tensor_from_table = M.multi_array_from_table
M.image_to_multi_array, M.multi_array_from_cv_mat, M.multi_array_from_quad, M.multi_array_from_quads = M.tensor_from_image, M.tensor_from_cv_mat, M.tensor_from_quad, M.tensor_from_quads
function M.is_multi_array(v) return N.kind(v) == 0 end M.is_tensor = M.is_multi_array
M.gather, M.take = safe(N.index), safe(function(t, ix, d) return N.index(t, d or 1, ix) end) M.gather_rows = safe(function(t, ix) return N.index(t, 1, ix) end)

-- ---------- tokenizers ----------
-- Words, defaults and the treatment of odd texts were measured on the original (scripts cs50 to cs52 of the comparison).
local TYPES = { wordpiece = 'wordpiece', bert = 'wordpiece', cn_clip = 'wordpiece', bpe = 'bpe', gpt2_bpe = 'bpe', clip_bpe = 'clip', sentencepiece = 'spm', spm = 'spm', regex = 'regex', pattern = 'regex', byte = 'byte', bytes = 'byte', whitespace = 'space', space = 'space', character = 'char', char = 'char' }
local BADPATH = { bpe = 'invalid BPE tokenizer paths', regex = 'invalid regex tokenizer paths', spm = 'invalid sentencepiece model path' }
local function read(path, what, kind) if type(path) == 'number' then path = tostring(path) end if type(path) ~= 'string' then arg(1, ('field `%s` must be a string'):format(what)) end local f = io.open(path, 'rb') local s = f and f:read('a') if f then f:close() end if not s then fail(BADPATH[kind] or 'invalid vocab path') end return s end
-- Letters that fall apart into a letter and a mark (NFD). A lower case WordPiece of the original drops them altogether, letter and mark: "cafés" is looked up as "cafs".
local MARKED = {}
for _, c in utf8.codes('àáâãäåāăąǎǟǡǻȁȃȧạảấầẩẫậắằẳẵặḁçćĉċčďḋḍèéêëēĕėęěȅȇȩẹẻẽếềểễệĝğġģǧĥȟḣḥìíîïĩīĭįǐȉȋịỉĵǰķǩḱḳĺļľḷḿṁṃñńņňǹṅṇòóôõöōŏőơǒǫȍȏȯọỏốồổỗộớờởỡợṕṗŕŗřȑȓṙṛśŝşšșṡṣţťțṫṭùúûüũūŭůűųưǔȕȗụủứừửữựŵẁẃẅẇẉýÿŷȳẏỳỵỷỹźżžẑẓάέήίόύώϊϋΐΰйёўїѓќѐѝがぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽゔゞガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポヴヷヸヹヺヾ') do MARKED[c] = true end
local function mark(c) return c >= 0x300 and c <= 0x36F or c == 0x200D or c >= 0x483 and c <= 0x487 or c >= 0x591 and c <= 0x5BD or c >= 0x64B and c <= 0x65F or c >= 0xE31 and c <= 0xE3A and c ~= 0xE32 and c ~= 0xE33 or c >= 0xE47 and c <= 0xE4E or c >= 0x1AB0 and c <= 0x1AFF or c >= 0x1DC0 and c <= 0x1DFF or c >= 0x20D0 and c <= 0x20F0 or c >= 0x3099 and c <= 0x309A or c >= 0xFE00 and c <= 0xFE0F or c >= 0xFE20 and c <= 0xFE2F end
local function lower(c)
  if c < 0x80 then return c >= 65 and c <= 90 and c + 32 or c end if c >= 0x1E96 and c <= 0x1E9F then return c end
  if (c >= 0xC0 and c <= 0xDE and c ~= 0xD7) or (c >= 0x391 and c <= 0x3A9) or (c >= 0x410 and c <= 0x42F) or (c >= 0xFF21 and c <= 0xFF3A) then return c + 32 end
  if c >= 0x400 and c <= 0x40F then return c + 80 end if c == 0x178 then return 0xFF end if c == 0x1A0 or c == 0x1AF then return c + 1 end if c == 0x110 then return 0x111 end
  if (c >= 0x100 and c <= 0x137) or (c >= 0x14A and c <= 0x177) or (c >= 0x1E00 and c <= 0x1EFF) or (c >= 0x460 and c <= 0x481) or (c >= 0x48A and c <= 0x4BF) then return c | 1 end
  if (c >= 0x139 and c <= 0x148) or (c >= 0x179 and c <= 0x17E) then return c % 2 == 1 and c + 1 or c end return c
end
local function cjk(c) return (c >= 0x4E00 and c <= 0x9FFF) or (c >= 0x3400 and c <= 0x4DBF) or (c >= 0xF900 and c <= 0xFAFF) or (c >= 0x20000 and c <= 0x2FA1F) end
local function blank(c) return c == 32 or (c >= 9 and c <= 13) or c == 0xA0 or c == 0x1680 or (c >= 0x2000 and c <= 0x200A) or c == 0x202F or c == 0x205F or c == 0x3000 end
local function punct(c) return (c >= 33 and c <= 47) or (c >= 58 and c <= 64) or (c >= 91 and c <= 96) or (c >= 123 and c <= 126) or c == 0xA1 or c == 0xA7 or c == 0xAB or c == 0xB6 or c == 0xB7 or c == 0xBB or c == 0xBF or (c >= 0x2010 and c <= 0x2027) or (c >= 0x2030 and c <= 0x205E) or (c >= 0x3001 and c <= 0x3003) or (c >= 0x3008 and c <= 0x3011) or (c >= 0x3014 and c <= 0x301F) or c == 0x30FB or (c >= 0xFE10 and c <= 0xFE6F) or (c >= 0xFF01 and c <= 0xFF0F) or (c >= 0xFF1A and c <= 0xFF20) or (c >= 0xFF3B and c <= 0xFF40) or (c >= 0xFF5B and c <= 0xFF65) end
local function codes(s) local out, i, n = {}, 1, #s while i <= n do local ok, c = pcall(utf8.codepoint, s, i) if ok then out[#out + 1] = c i = utf8.offset(s, 2, i) or n + 1 else out[#out + 1] = 0xFFFD i = i + 1 end end return out end
local function clean(s) local out = {} for _, c in ipairs(codes(s)) do if blank(c) then out[#out + 1] = ' ' elseif c ~= 0 and c ~= 0xFFFD and c >= 32 and not (c >= 0x7F and c <= 0x9F) and not (c >= 0x200B and c <= 0x200F) and c ~= 0xFEFF and c ~= 0xAD then out[#out + 1] = utf8.char(c) end end return table.concat(out) end
local function lowered(s) local out = {} for i, c in ipairs(codes(s)) do out[i] = utf8.char(lower(c)) end return table.concat(out) end
-- vocab.txt: one entry a line, numbered from 0, blanks around it dropped, the last of equal ones counts; JSON { entry: number } for BPE only.
local function vocab(path, limit, kind)
  local s, ids, pieces, n = read(path, 'vocab_path', kind), {}, {}, 0
  if kind == 'bpe' then local ok, t = pcall(json.decode, s) if not ok or type(t) ~= 'table' or #t > 0 then fail('invalid BPE vocab json') end if type(t.model) == 'table' and type(t.model.vocab) == 'table' then t = t.model.vocab end for k, v in pairs(t) do v = math.tointeger(v) if v then ids[k] = v n = n + 1 end end
  else local i = 0 if s:sub(-1) ~= '\n' then s = s .. '\n' end for line in s:gmatch('(.-)\r?\n') do line = line:match('^%s*(.-)%s*$') if not limit or i < limit then if ids[line] == nil then n = n + 1 end ids[line] = i elseif limit then n = n + 1 end i = i + 1 end end
  for k, v in pairs(ids) do pieces[v] = k end return ids, pieces, n
end
local hidden_, Tokenizer = setmetatable({}, { __mode = 'k' }), { __name = 'coreml_text_tokenizer_object', __tostring = function(self) return ('coreml_text_tokenizer_object: %p'):format(self) end } local METHODS = {} Tokenizer.__index = METHODS Tokenizer.__gc = function(self) hidden_[self] = nil end
local ENC = {}                                                                                 -- kiểu -> hàm (tự thân, chuỗi) -> mảng số
-- WordPiece as BasicTokenizer and WordpieceTokenizer of BERT, apart from the marks (above). The text ends at a zero byte.
function ENC.wordpiece(t, s)
  local words, w, c = {}, {}, codes((s:match('^[^%z]*'))) local function flush() if #w > 0 then words[#words + 1] = w w = {} end end
  if t.lower then local o, i = {}, 1 while i <= #c do local x = lower(c[i]) if c[i + 1] and mark(c[i + 1]) or mark(x) or MARKED[x] or c[i] == 0x130 then i = i + 1 while c[i] and (mark(c[i]) or c[i - 1] == 0x200D and c[i] > 0x2190) do i = i + 1 end
    elseif x >= 0xAC00 and x <= 0xD7A3 then x = x - 0xAC00 o[#o + 1] = 0x1100 + x // 588 o[#o + 1] = 0x1161 + x % 588 // 28 if x % 28 > 0 then o[#o + 1] = 0x11A7 + x % 28 end i = i + 1 else o[#o + 1] = x i = i + 1 end end c = o end
  for _, c in ipairs(c) do
    if blank(c) or c == 0x2028 or c == 0x2029 then flush()
    elseif c == 0xFFFD or c < 32 or (c >= 0x7F and c <= 0x9F) or (c >= 0x200B and c <= 0x200F) or c == 0xFEFF or c == 0xAD then                                                    -- control characters: dropped
    elseif cjk(c) or punct(c) then flush() words[#words + 1] = { utf8.char(c) } else w[#w + 1] = utf8.char(c) end
  end
  flush() local out = {}
  for _, ch in ipairs(words) do
    local at, got = 1, {} if #ch > 100 then got = { t.unk } at = #ch + 1 end
    while at <= #ch do local id, e = nil, #ch while e >= at do id = t.ids[(at > 1 and '##' or '') .. table.concat(ch, '', at, e)] if id then break end e = e - 1 end if not id then got = { t.unk } break end got[#got + 1] = id at = e + 1 end
    for _, id in ipairs(got) do out[#out + 1] = id end
  end
  return out
end
-- BPE của GPT-2: mỗi byte ánh xạ sang một ký tự in được.
local BYTE, UNBYTE = {}, {} do local n = 0 for b = 0, 255 do local c = b if not ((b >= 33 and b <= 126) or (b >= 161 and b <= 172) or b >= 174) then c = 256 + n n = n + 1 end BYTE[b] = utf8.char(c) UNBYTE[utf8.char(c)] = string.char(b) end end
local function letter(c) return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 0xC0 and not punct(c) and not blank(c) and not (c >= 0x2000 and c <= 0x2BFF) and not (c >= 0x3000 and c <= 0x3004) and not (c >= 0xFF10 and c <= 0xFF19) and c < 0x1F000) or c == 0xAA or c == 0xB5 or c == 0xBA end
local function digit(c) return (c >= 48 and c <= 57) or (c >= 0xFF10 and c <= 0xFF19) end
-- Tách như biểu thức của GPT-2: 's|'t|'re|'ve|'m|'ll|'d| ?chữ+| ?số+| ?ký hiệu+|khoảng trắng.
local SHORT = { ["'s"] = 1, ["'t"] = 1, ["'m"] = 1, ["'d"] = 1, ["'re"] = 1, ["'ve"] = 1, ["'ll"] = 1 }
local function pretoken(s, clip)
  local c, out, i = codes(s), {}, 1 local n = #c local function text(a, b) return utf8.char(table.unpack(c, a, b)) end
  local function class(x) return blank(x) and 's' or letter(x) and 'l' or digit(x) and 'n' or 'o' end
  local function push(a, b) for k = a, b, 2000 do local w = text(k, math.min(b, k + 1999)) if k == a then out[#out + 1] = w else out[#out] = out[#out] .. w end end end
  while i <= n do
    if c[i] == 39 then local w3, w2 = i + 2 <= n and c[i + 1] < 128 and c[i + 2] < 128 and text(i, i + 2), i + 1 <= n and c[i + 1] < 128 and text(i, i + 1) if w3 and SHORT[w3] then out[#out + 1] = w3 i = i + 3 goto next elseif w2 and SHORT[w2] then out[#out + 1] = w2 i = i + 2 goto next end end
    do
      local a, k = i, i if c[i] == 32 and not clip and i < n and not blank(c[i + 1]) then k = i + 1 end
      local kind = class(c[k])
      if kind == 's' then local e = i while e < n and blank(c[e + 1]) do e = e + 1 end if not clip then if e < n and e > i then e = e - 1 end push(i, e) end i = e + 1
      else local e = k if not (clip and kind == 'n') then while e < n and class(c[e + 1]) == kind do e = e + 1 end end push(a, e) i = e + 1 end
    end
    ::next::
  end
  return out
end
-- Ghép dần cặp có `value` lớn nhất, bằng nhau thì bên trái trước. Hàng đợi ưu tiên + danh sách liên kết: chuỗi dài lặp lại vẫn O(n log n).
local function merge(ch, value)
  local n, nxt, prv, heap, h = #ch, {}, {}, {}, 0 for i = 1, n do nxt[i], prv[i] = i + 1, i - 1 end
  local function before(a, b) return a[1] > b[1] or a[1] == b[1] and a[2] < b[2] end
  local function push(i)
    local j = nxt[i] if i < 1 or j > n then return end local v = value(ch[i], ch[j]) if not v then return end
    h = h + 1 local e, k = { v, i, j, #ch[i], #ch[j] }, h while k > 1 and before(e, heap[k // 2]) do heap[k] = heap[k // 2] k = k // 2 end heap[k] = e
  end
  local function pop()
    local top, e = heap[1], heap[h] heap[h] = nil h = h - 1 if h == 0 then return top end
    local k = 1 while 2 * k <= h do local c = 2 * k if c < h and before(heap[c + 1], heap[c]) then c = c + 1 end if not before(heap[c], e) then break end heap[k] = heap[c] k = c end heap[k] = e return top
  end
  for i = 1, n - 1 do push(i) end
  while h > 0 do
    local e = pop() local i, j = e[2], e[3]
    if ch[i] and ch[j] and nxt[i] == j and #ch[i] == e[4] and #ch[j] == e[5] then                  -- mục cũ của một nửa đã ghép thì bỏ
      ch[i], ch[j] = ch[i] .. ch[j], false nxt[i] = nxt[j] if nxt[i] <= n then prv[nxt[i]] = i end push(prv[i]) push(i)
    end
  end
  local out, i = {}, 1 while i <= n do out[#out + 1] = ch[i] i = nxt[i] end return out
end
local function bpe(t, s, clip)
  local out = {}
  for _, w in ipairs(pretoken(clip and clean(s) or s, clip)) do
    local hit = t.cache[w]
    if not hit then
      local parts = {} for i = 1, #w do parts[i] = BYTE[w:byte(i)] end if clip then parts[#parts] = parts[#parts] .. '</w>' end
      hit = {} for i, p in ipairs(merge(parts, function(a, b) local r = t.rank[a .. ' ' .. b] return r and -r end)) do local id = t.ids[p] or t.unk if not id then fail('token `%s` is not in BPE vocab', p) end hit[i] = id end
      if t.cached < 20000 then t.cache[w] = hit t.cached = t.cached + 1 end
    end
    for _, id in ipairs(hit) do out[#out + 1] = id end
  end
  return out
end
function ENC.bpe(t, s) return bpe(t, s, false) end
function ENC.clip(t, s) return bpe(t, s, true) end
-- SentencePiece .model: protobuf ModelProto { 1: pieces { 1 piece, 2 score, 3 type }, 2: trainer { 3 model_type }, 3: normalizer { 3 add_dummy_prefix, 4 remove_extra_whitespaces } }.
local function fields(s, a, b)
  local function var() local v, sh = 0, 0 while true do local c = s:byte(a) if not c or a > b or sh > 63 then fail('invalid sentencepiece model piece') end a = a + 1 v = v | (c & 127) << sh if c < 128 then return v end sh = sh + 7 end end
  return function() if a > b then return end local k = var() local ty, v, e = k & 7, nil, nil
    if ty == 0 then v = var() elseif ty == 2 then local n = var() if n < 0 or a + n - 1 > b then fail('invalid sentencepiece model piece') end v, e = a, a + n - 1 a = a + n elseif ty == 5 then if a + 3 > b then fail('invalid sentencepiece model piece') end v = string.unpack('<f', s, a) a = a + 4 elseif ty == 1 then a = a + 8 if a - 1 > b then fail('invalid sentencepiece model piece') end else fail('invalid sentencepiece model piece') end return k >> 3, v, e end
end
local function load_spm(t, o)
  t.ids, t.pieces, t.score, t.kind = {}, {}, {}, {} local n = 0
  if o.model_path then
    local s = read(o.model_path, 'model_path', 'spm') t.mode = 1 if s:byte() ~= 10 then fail('invalid sentencepiece model') end
    for f, v, e in fields(s, 1, #s) do
      if f == 1 and e then local piece, sc, ty = '', 0, 1 for g, x, y in fields(s, v, e) do if g == 1 and y then piece = s:sub(x, y) elseif g == 2 then sc = x elseif g == 3 then ty = x end end if not t.ids[piece] then t.ids[piece] = n end t.pieces[n], t.score[n], t.kind[n] = piece, sc, ty if ty == 2 then t.unk = n end n = n + 1
      elseif f == 2 and e then for g, x in fields(s, v, e) do if g == 3 then t.mode = x == 2 and 2 or 1 end end end
    end
  else
    for line in (read(o.vocab_path, 'vocab_path', 'spm') .. '\n'):gmatch('(.-)\r?\n') do local p, sc = line:match('^(.-)\t(%S+)$') if p then sc = tonumber(sc) or 0 if not t.ids[p] then t.ids[p] = n end t.pieces[n], t.score[n], t.kind[n] = p, sc, 1 n = n + 1 end end t.mode = 1
  end
  if n == 0 then fail('invalid sentencepiece model') end
  t.size, t.long, t.low = n, 1, 0 for i = 0, n - 1 do local l = utf8.len(t.pieces[i], 1, -1, true) or #t.pieces[i] if l > t.long then t.long = l end if t.score[i] < t.low then t.low = t.score[i] end end t.long = math.min(t.long, 64)
end
function ENC.spm(t, s)
  s = clean(s):gsub(' +', ' '):gsub('^ ', ''):gsub(' $', '') if s == '' then return {} end s = ' ' .. s
  local ch = {} for i, c in ipairs(codes((s:gsub(' ', '\u{2581}')))) do ch[i] = utf8.char(c) end local n, out = #ch, {}
  local function unknown(p) if not t.unk then fail('token `%s` is not in vocab', p) end return { t.unk } end
  if t.mode == 2 then                                                                          -- BPE: ghép cặp có điểm cao nhất
    ch = merge(ch, function(a, b) local id = t.ids[a .. b] return id and t.score[id] end)
    local last for _, p in ipairs(ch) do local id = t.ids[p] if id or not last then out[#out + 1] = id or unknown(p)[1] end last = not id end return out
  end
  local score, from, id_at = { [0] = 0 }, {}, {}                                                 -- unigram: the way with the largest sum (Viterbi); marks like <s> in the text count too
  for e = 1, n do
    local p = '' for a = e, math.max(1, e - t.long + 1), -1 do p = ch[a] .. p local id = t.ids[p] if id and id ~= t.unk and score[a - 1] then local v = score[a - 1] + t.score[id] if not score[e] or v > score[e] then score[e], from[e], id_at[e] = v, a - 1, id end end end
    if not score[e] then score[e], from[e], id_at[e] = score[e - 1] + t.low - 10, e - 1, false end
  end
  local e, back_ = n, {} while e > 0 do back_[#back_ + 1] = { id_at[e], from[e] + 1, e } e = from[e] end local last
  for i = #back_, 1, -1 do local q = back_[i] if q[1] then out[#out + 1] = q[1] last = nil else local b = unknown(ch[q[2]]) if #b == 1 and b[1] == t.unk then if not last then out[#out + 1] = t.unk end last = true else for _, x in ipairs(b) do out[#out + 1] = x end end end end
  return out
end
local function lookup(t, list) local out = {} for i, w in ipairs(list) do local id = t.ids[w] or t.unk if not id then fail('token `%s` is not in vocab', w) end out[i] = id end return out end
function ENC.space(t, s) local w = {} for x in clean(s):gmatch('[^ ]+') do w[#w + 1] = x end return lookup(t, w) end
function ENC.char(t, s) return lookup(t, split((t.clean and clean(s) or s))) end
function ENC.byte(t, s) local w = {} s = t.clean and clean(s) or s for i = 1, #s do w[i] = tostring(s:byte(i)) end return lookup(t, w) end                       -- entries are the bytes in decimal
function ENC.regex(t, s) local w, e = E.regex(t.pattern, t.clean and clean(s) or s) if not w then fail('%s', tostring(e)) end return lookup(t, w) end

local function new_tokenizer(o)
  if type(o) ~= 'table' then if type(o) ~= 'string' and type(o) ~= 'number' then arg(1, 'string expected, got ' .. got(o)) end o = { vocab_path = o } end
  local function typed(want, ...) for _, k in ipairs { ... } do local v = o[k] if v ~= nil and type(v) ~= want and not (want == 'string' and type(v) == 'number') then arg(1, ('field `%s` must be a %s'):format(k, want)) end end end
  typed('string', 'type', 'bos_token', 'eos_token', 'pad_token', 'unk_token', 'pattern') local kind = TYPES[o.type or 'wordpiece'] if not kind then fail('unsupported tokenizer type `%s`', tostring(o.type)) end typed('boolean', 'do_lower_case', 'clean_text', 'add_bos', 'add_eos')
  local function whole(k, d) local v = o[k] if v == nil then return d end return type(v) == 'number' and math.tointeger(v) or arg(1, ('field `%s` must be an integer'):format(k)) end
  local word = kind == 'wordpiece' local t = { mode_name = kind, length = whole('context_length', word and 52 or 77), cache = {}, cached = 0, pattern = o.pattern } local limit = word and whole('vocab_limit', 21128) or nil
  if t.length < 1 or limit and limit < 1 then fail((kind == 'bpe' or kind == 'clip') and 'invalid BPE tokenizer options' or 'invalid tokenizer options') end if t.length > 65536 then fail('context_length is too large') end
  t.lower = o.do_lower_case if t.lower == nil then t.lower = word end t.clean = o.clean_text if t.clean == nil then t.clean = kind ~= 'bpe' and kind ~= 'clip' end
  if kind == 'spm' then if o.vocab_path == nil and o.model_path == nil then arg(1, 'field `vocab_path` must be a string') end load_spm(t, o)
  else t.ids, t.pieces, t.size = vocab(o.vocab_path, limit, kind == 'clip' and 'bpe' or kind) end
  local ids = t.ids
  if word then
    t.pad, t.unk, t.bos, t.eos, t.add_bos, t.add_eos = ids['[PAD]'], ids['[UNK]'], ids['[CLS]'], ids['[SEP]'], true, true if not (t.pad and t.unk and t.bos and t.eos) and limit then local all = vocab(o.vocab_path, nil, kind) t.pad, t.unk, t.bos, t.eos = all['[PAD]'], all['[UNK]'], all['[CLS]'], all['[SEP]'] end if not (t.pad and t.unk and t.bos and t.eos) then fail('invalid vocab.txt: missing special tokens') end      -- vocab_limit does not count for the marks
  else                                                                                         -- only the marks that are named count (sentencepiece: the usual ones too); one that is missing in the vocabulary is left out
    local spm = kind == 'spm' local function special(k, d) local v = o[k] if v == nil and spm then v = d end return v ~= nil and ids[v] or nil end
    t.unk, t.bos, t.eos, t.pad = special('unk_token', '<unk>') or t.unk, special('bos_token', '<s>'), special('eos_token', '</s>'), special('pad_token', '<pad>') or 0 if spm and not t.unk then t.unk = 0 end t.add_bos, t.add_eos = o.add_bos and t.bos and true or false, o.add_eos and t.eos and true or false
    if kind == 'bpe' or kind == 'clip' then
      t.rank = {} local n = 0 for line in (read(o.merges_path, 'merges_path', 'bpe') .. '\n'):gmatch('(.-)\r?\n') do local a, b = line:match('^(%S+) (%S+)$') if a and not line:find('^#version') then local k = a .. ' ' .. b if not t.rank[k] then t.rank[k] = n end n = n + 1 end end
      for p in pairs(ids) do if p:sub(-4) == '</w>' then t.clip = true break end end if t.clip then t.mode_name = 'clip' end                                                      -- a vocabulary like CLIP's marks the end of a word; the original does not know that
    elseif kind == 'regex' then if o.pattern == nil then arg(1, 'field `pattern` must be a string') end t.pattern = tostring(o.pattern) if E.regex then local ok, e = E.regex(t.pattern, 'a') if not ok and not tostring(e):find('iOS') then fail('%s', tostring(e)) end end end
  end
  local k = N.object(Tokenizer) hidden_[k] = t return k
end
local function self_of(k) return hidden_[k] or arg(1, 'coreml_text_tokenizer_object expected, got ' .. got(k)) end
local CUT = { longest_first = 'longest_first', only_first = 'only_first', only_second = 'only_second', do_not_truncate = 'do_not_truncate' }
local function encode(t, text, pair, o)
  local f = ENC[t.mode_name] local function ids(s) if t.lower and t.mode_name ~= 'wordpiece' then s = lowered(s) end return f(t, s) end
  local a, b = ids(text), pair and ids(pair) local max = math.max(1, o.max_length or t.length)
  local cut = o.truncation if cut == false then cut = 'do_not_truncate' else cut = CUT[cut] or 'longest_first' end
  local extra = (t.add_bos and 1 or 0) + (t.add_eos and 1 or 0) + (b and t.add_eos and 1 or 0) if max < extra then fail('max_length is smaller than required special tokens') end
  local over = #a + (b and #b or 0) + extra - max if over > 0 and cut == 'do_not_truncate' then fail('tokenized sequence exceeds max_length and truncation is disabled') end
  while over > 0 do
    if b and #b > 0 and (cut == 'only_second' or cut == 'longest_first' and #b >= #a) then b[#b] = nil elseif #a > 0 and cut ~= 'only_second' then a[#a] = nil else fail('truncation `%s` cannot satisfy max_length', cut) end over = over - 1
  end
  local r = { input_ids = {}, token_type_ids = {}, special_tokens_mask = {}, attention_mask = {} } local n = 0
  local function add(id, ty, sp) n = n + 1 r.input_ids[n], r.token_type_ids[n], r.special_tokens_mask[n], r.attention_mask[n] = id, ty, sp, 1 end
  if t.add_bos then add(t.bos, 0, 1) end for _, id in ipairs(a) do add(id, 0, 0) end if t.add_eos then add(t.eos, 0, 1) end
  if b then for _, id in ipairs(b) do add(id, 1, 0) end if t.add_eos then add(t.eos, 1, 1) end end
  r.length = n return r, max
end
local function fill(t, r, to) for i = #r.input_ids + 1, to do r.input_ids[i], r.token_type_ids[i], r.special_tokens_mask[i], r.attention_mask[i] = t.pad, 0, 1, 0 end end
local FIELDS = { 'attention_mask', 'token_type_ids', 'special_tokens_mask' }
local function output_kind(o)
  local k = first(o, 'output', 'multi_array_output') if k == nil then k = 'MLMultiArray' end k = string_arg(k, -1) if k ~= 'table' and k ~= 'MLMultiArray' and k ~= 'ort_tensor' then arg(0, 'field `output` must be "table", "MLMultiArray" or "ort_tensor"') end
  if k == 'ort_tensor' and not E.ort_loaded() then fail('output "ort_tensor" needs require("onnxruntime") first') end if k == 'MLMultiArray' and o.data_type ~= nil then local ok, e = pcall(N.new, o.data_type, { 1 }) if not ok then arg(0, tostring(e)) end end return k
end
local function padding(o) local v = o.padding if v == false or v == 'do_not_pad' then return 'do_not_pad' end return v == 'longest' and v or 'max_length' end
local function text_of(v, i, words) if type(v) == 'number' then return tostring(v) end if type(v) ~= 'string' then arg(i, words or 'string expected, got ' .. got(v)) end return v end
-- Options of the wrong type are raised, no table counts as none.
local function encode_options(o)
  if type(o) ~= 'table' then return {} end if o.max_length ~= nil and (type(o.max_length) ~= 'number' or not math.tointeger(o.max_length)) then arg(0, 'field `max_length` must be an integer') end
  for _, k in ipairs { 'padding', 'truncation' } do local v = o[k] if v ~= nil and type(v) ~= 'boolean' and type(v) ~= 'string' and type(v) ~= 'number' then arg(0, ('field `%s` must be a boolean or string'):format(k)) end end
  for _, k in ipairs { 'return_attention_mask', 'return_token_type_ids', 'return_special_tokens_mask' } do if o[k] ~= nil and type(o[k]) ~= 'boolean' then arg(0, ('field `%s` must be a boolean'):format(k)) end end
  if o.data_type ~= nil and type(o.data_type) ~= 'string' and type(o.data_type) ~= 'number' then arg(0, 'field `data_type` must be a string') end return o
end
-- with a flag set: the ids, all three masks and the length
local function answer(o, make, length) if not (o.return_attention_mask or o.return_token_type_ids or o.return_special_tokens_mask) then return make('input_ids') end local out = { input_ids = make('input_ids'), length = length } for _, k in ipairs(FIELDS) do out[k] = make(k) end return out end
METHODS.encode = safe(function(self, text, o)
  local t = self_of(self) text = text_of(text, 2) o = encode_options(o) local kind, pair = output_kind(o), o.pair_text if pair ~= nil then pair = text_of(pair, 0, 'field `pair_text` must be a string') end
  local r, max = encode(t, text, pair, o) if padding(o) ~= 'do_not_pad' then fill(t, r, max) end
  return answer(o, function(k) if kind == 'table' then return r[k] end local ort = kind == 'ort_tensor' return N.from(r[k], { 1, #r[k] }, o.data_type or ort and 'int64' or 'int32', ort) end, r.length)
end)
METHODS.encode_batch = safe(function(self, texts, o)
  local t = self_of(self) if type(texts) ~= 'table' then fail('texts must be a table') end o = encode_options(o) local kind, pair = output_kind(o), o.pair_text
  local list, long, max = {}, 0, nil for i = 1, #texts do local x, y = texts[i], pair if type(x) ~= 'string' and type(x) ~= 'number' then fail('texts must contain only strings') end if type(pair) == 'table' then y = pair[i] == nil and pair[1] or pair[i] end list[i], max = encode(t, tostring(x), y ~= nil and tostring(y) or nil, o) long = math.max(long, #list[i].input_ids) end
  local mode = padding(o) local to = mode == 'max_length' and max or kind ~= 'table' and long or 0
  for _, r in ipairs(list) do fill(t, r, to) end local length = {} for i, r in ipairs(list) do length[i] = r.length end
  return answer(o, function(k) local v = {} for i, r in ipairs(list) do v[i] = r[k] end if kind == 'table' then return v end local ort = kind == 'ort_tensor' return N.from(v, { #v, v[1] and #v[1] or 0 }, o.data_type or ort and 'int64' or 'int32', ort) end, length)
end)
local function id_rows(v)
  if type(v) == 'table' then if type(v[1]) == 'table' then return v, false end return { v }, true end if not is_tensor(v) then arg(2, 'table expected, got ' .. got(v)) end
  local s, f = shape_of(v), N.table(v) if #s == 1 then return { f }, true end if #s ~= 2 then fail('ids must have 1 or 2 dimensions') end local out = {} for i = 1, s[1] do out[i] = table.move(f, (i - 1) * s[2] + 1, i * s[2], 1, {}) end return out, s[1] == 1
end
local function decode_ids(t, ids)
  local out, kind = {}, t.mode_name for i = 1, #ids do if type(ids[i]) ~= 'number' then fail('token id table must contain only numbers') end local id = math.tointeger(ids[i]) local p = id and id ~= t.bos and id ~= t.eos and id ~= t.pad and t.pieces[id] if p then out[#out + 1] = p end end
  if kind == 'wordpiece' then return (table.concat(out, ' '):gsub(' ##', ''):gsub('^##', '')) end
  if kind == 'bpe' or kind == 'clip' then local s = table.concat(out):gsub('</w>', ' '):gsub(utf8.charpattern, function(c) return UNBYTE[c] end) return kind == 'clip' and s:gsub(' $', '') or s end
  if kind == 'spm' then local s = table.concat(out):gsub('\u{2581}', ' ') return (s:gsub('^ ', '')) end
  if kind == 'byte' then for i, p in ipairs(out) do local b = tonumber(p) out[i] = b and b >= 0 and b < 256 and string.char(b) or '' end local s = table.concat(out) return utf8.len(s) and s or '' end
  return table.concat(out, kind == 'char' and '' or ' ')
end
METHODS.decode = safe(function(self, ids) local t = self_of(self) local r, one = id_rows(ids) if not one then if type(ids) == 'table' then fail('token id table must contain only numbers') end fail('decode expects a single sequence; use decode_batch for batched ids') end return (decode_ids(t, r[1])) end)
METHODS.decode_batch = safe(function(self, ids) local t = self_of(self) if type(ids) == 'table' and ids[1] ~= nil and type(ids[1]) ~= 'number' and type(ids[1]) ~= 'table' then arg(4, 'table expected, got ' .. type(ids[1])) end local r = id_rows(ids) local out = {} for i, v in ipairs(r) do out[i] = decode_ids(t, v) end return out end)
METHODS.vocab_size, METHODS.context_length = safe(function(self) return self_of(self).size end), safe(function(self) return self_of(self).length end)
M.new_text_tokenizer = safe(new_tokenizer)
for name, kind in pairs { wordpiece = 'wordpiece', bpe = 'bpe', sentencepiece = 'sentencepiece', regex = 'regex', byte = 'byte', whitespace = 'whitespace', character = 'character' } do
  M['new_' .. name .. '_tokenizer'] = safe(function(o) if type(o) ~= 'table' then if kind ~= 'wordpiece' then fail(kind == 'bpe' and 'BPE tokenizer options must be a table' or 'tokenizer options must be a table') end return new_tokenizer(o) end return new_tokenizer(setmetatable({ type = kind }, { __index = o })) end)
end
function M.is_text_tokenizer(v) return hidden_[v] ~= nil end

-- ---------- requests of Core ML models ----------
-- Words, order of the checks, numbers of results: measured on the original with small models written by hand (tests/compat/observed_n4ml.lua).
local function wait(job, e) if not job then fail('%s', tostring(e)) end if not job:wait(3) then while not job:done() do msleep(4) end end local r, why = N.result(job) if r == nil then fail('%s', tostring(why)) end return r end
local function file_there(path) local f = io.open(path, 'rb') if f then f:close() end return f ~= nil end
M.compile_model = safe(function(path) if type(path) == 'number' then path = tostring(path) end if type(path) ~= 'string' then arg(1, 'string expected, got ' .. got(path)) end local ok, r = pcall(wait, N.compile(path)) if not ok then fail('%s', file_there(path) and tostring(r) or 'invalid mlmodel path') end return r end)
local UNITS = { all = 1, cpu_only = 1, cpu = 1, cpu_and_gpu = 1, gpu = 1, cpu_and_neural_engine = 1, ane = 1, neural_engine = 1 }
local Request, Vision, state = E.index and E.index.model_request or {}, E.index and E.index.vision_request or {}, setmetatable({}, { __mode = 'k' })      -- E.index: the tables the globals ___f___coreml_*___index name
local function kind(class, name) return { __index = class, __name = name, __tostring = function(o) return ('%s: %p'):format(name, o) end, __gc = function(o) local s = state[o] if s then s.model = nil end end } end
local REQUEST, VISION = kind(Request, 'coreml_model_request_object'), kind(Vision, 'coreml_vision_request_object')
local function names_of(f) local n = {} for k in pairs(f) do n[#n + 1] = k end table.sort(n) return n end
local function open(a, vision)
  local o = type(a) == 'table' and a or { compiled_model_path = a } local path = o.compiled_model_path if type(path) == 'number' then path = tostring(path) end
  if type(path) ~= 'string' then arg(1, type(a) == 'table' and 'field `compiled_model_path` must be a string' or 'string expected, got ' .. got(a)) end
  local units = o.compute_units if units == nil then units = 'all' elseif type(units) ~= 'string' and type(units) ~= 'number' then arg(0, 'field `compute_units` must be a string') end if o.uses_cpu_only then units = 'cpu_only' end
  units = tostring(units):lower() if not UNITS[units] then fail('field `compute_units` must be all/cpu_only/cpu_and_gpu/cpu_and_neural_engine') end
  local crop = 2 if vision and o.image_crop_and_scale_option ~= nil then crop = o.image_crop_and_scale_option if math.type(crop) ~= 'integer' then arg(1, 'field `image_crop_and_scale_option` must be a integer') end end      -- VNImageCropAndScaleOption: 0 centre, 1 fit, 2 fill
  local ok, m = pcall(wait, N.open(path, units, vision, crop)) if not ok then fail('%s', file_there(path) and tostring(m) or 'invalid compiled model path') end local text, e = N.model_info(m) if not text then fail('%s', tostring(e)) end local info = json.decode(text)
  local r = N.object(vision and VISION or REQUEST) state[r] = { model = m, info = info, units = units, cpu = o.uses_cpu_only and true or false, crop = crop, vision = vision, inputs = names_of(info.inputs), outputs = names_of(info.outputs) } return r
end
local function own(r, vision) local s = state[r] if not s then arg(1, (vision and VISION or REQUEST).__name .. ' expected, got ' .. got(r)) end return s end
local function live(r) local s = own(r) if not s.model then fail('request has been destroyed') end return s end
local function usable(r) local s = own(r) if not s.model then arg(1, ('the %s has been destroyed'):format((s.vision and VISION or REQUEST).__name)) end return s end
-- A tensor goes to the model only when it has the type and a size that the model names; nothing is converted (an exception of Core ML would end the application).
local function fits(d, v)
  local ty, _, s = N.info(v) if d.data_type and ty ~= d.data_type then return false end for _, n in ipairs(s) do if n == 0 then return false end end
  local function same(q) if #q ~= #s then return false end for i, n in ipairs(q) do if n ~= s[i] then return false end end return true end
  return not d.shape or #d.shape == 0 or d.flexible or same(d.shape)
end
local function feature(name, d, v)                                                             -- a value of the script -> { name, value[, is a dictionary] }
  local want = d.type
  if want == 'multi_array' then if N.kind(v) ~= 0 then fail('input `%s` must be a coreml_multi_array', name) end if not fits(d, v) then fail('input `%s` multi array shape or type mismatch', name) end
  elseif want == 'image' then if not is_image(v) then fail('input `%s` must be an image_object', name) end
  elseif want == 'string' then if type(v) ~= 'string' and type(v) ~= 'number' then fail('input `%s` must be a string', name) end v = tostring(v)
  elseif want == 'int64' then if type(v) == 'boolean' then v = v and 1 or 0 elseif math.type(v) ~= 'integer' then fail('input `%s` must be an integer', name) end      -- 3.0 is refused as well
  elseif want == 'double' then if type(v) == 'boolean' then v = 0 elseif type(v) ~= 'number' then fail('input `%s` must be a number', name) end v = v + 0.0
  elseif want == 'dictionary' then
    if type(v) ~= 'table' then fail('input `%s` must be a table', name) end local items, key = {}, nil
    for k, x in pairs(v) do local kt = type(k) == 'string' and k or math.tointeger(k) if not kt or key and key ~= type(kt) or type(x) ~= 'number' then fail('input `%s` must be a table of numbers by text or by whole numbers', name) end key = type(kt) items[#items + 1] = { kt, x } end
    return { name, json.encode { key = key == 'number' and 'int64' or 'string', items = items }, true }
  else fail('input `%s` has an unsupported type', name) end
  return { name, v }
end
local function gather_inputs(s, map)
  for k in pairs(map) do if not s.info.inputs[k] then fail('unknown input `%s`', tostring(k)) end end local list = {}
  for _, name in ipairs(s.inputs) do local d, v = s.info.inputs[name], map[name] if v == nil then if not d.optional then fail('missing required input `%s`', name) end else list[#list + 1] = feature(name, d, v) end end
  return list
end
local function chosen(o) return type(o) == 'table' and o or {} end                              -- anything else counts as no options
local function arrays(o, d) local v = o.multi_array_output if v == nil then return d end if v ~= 'table' and v ~= 'MLMultiArray' then arg(0, 'field `multi_array_output` must be "table" or "MLMultiArray"') end return v end
local function shape_result(s, item, mode)                                                     -- a list in the order of the names and, for a model request, the same values by name
  local by, names, records, out = {}, {}, nil, {}
  for _, x in ipairs(item) do
    local name, kind_, v = x[1], x[2], x[3] if kind_ == 'records' then records = json.decode(v) for _, q in ipairs(records) do q.confidence = tonumber(q.confidence) and q.confidence + 0.0 or 0 / 0 end elseif kind_ == 'dictionary' then local t = {} local q = json.decode(v) for _, p in ipairs(q.items) do local n = p[2] if n == json.null then n = 0 / 0 end t[p[1]] = n end v = t elseif kind_ == 'multi_array' and mode == 'table' then v = N.table(v) end
    if kind_ ~= 'records' then by[name] = v names[#names + 1] = name out[#out + 1] = v end
  end
  if records then return records end if s.vision then return out end table.sort(names) for i, n in ipairs(names) do out[i] = by[n] end for n, v in pairs(by) do out[n] = v end return out
end
local function shaped(s, list, single, mode) if single then return shape_result(s, list[1], mode) end local out = {} for i, x in ipairs(list) do out[i] = shape_result(s, x, mode) end return out end
local function finished(s) if not s.job or not s.job:done() then return end if not s.ready then local ok, r = pcall(wait, s.job) s.ready = { ok, r } end return s.ready end
local function run(s, items, o, single)                                                        -- the last run that went well stays readable by results()
  o = chosen(o) local mode = arrays(o, s.vision and 'table' or 'MLMultiArray') if s.job and not s.job:done() then fail('predicting') end
  local job, e = N.predict(s.model, items, o.uses_cpu_only and s.units ~= 'cpu_only' and s.units ~= 'cpu' or false) if not job then fail('%s', tostring(e)) end
  s.job, s.mode, s.single, s.ready = job, mode, single, nil if o.async then return true end
  local ok, list = pcall(wait, job) s.ready = { ok, list } if not ok then error(list, 0) end return shaped(s, list, single, mode)
end
Request.predict = safe(function(self, inputs, o) local s = usable(self) if type(inputs) ~= 'table' then arg(2, 'inputs must be a table') end return run(s, { gather_inputs(s, inputs) }, o, true) end) Request.run = Request.predict
Request.predict_batch = safe(function(self, list, o) local s, items = usable(self), {} if type(list) ~= 'table' then arg(2, 'batch inputs must be a table') end if #list == 0 then fail('batch inputs must not be empty') end for i, x in ipairs(list) do if type(x) ~= 'table' then fail('inputs must be a table') end items[i] = gather_inputs(s, x) end return run(s, items, o, false) end) Request.run_batch = Request.predict_batch
Vision.predict = safe(function(self, img, o) local s = usable(self) if not is_image(img) then arg(2, 'image_object expected, got ' .. type(img)) end return run(s, { { { 'image', img } } }, o, true) end) Vision.run = Vision.predict
local shared = {}
shared.results = safe(function(self, o)
  local s = usable(self) if s.job and not s.job:done() then fail('not yet') end local r = finished(s) if not r then fail('unknown') end if not r[1] then fail('%s', tostring(r[2])) end
  return shaped(s, r[2], s.single, arrays(chosen(o), s.mode))
end)
shared.is_done = safe(function(self) local s = usable(self) return s.job ~= nil and s.job:done() end)
shared.metadata = safe(function(self) return live(self).info.metadata or {} end)
shared.uses_cpu_only = safe(function(self) return live(self).cpu end)
shared.compute_units = safe(function(self) return live(self).units end)
shared.class_labels = safe(function(self) local l = live(self).info.labels if type(l) ~= 'table' or #l == 0 then fail('class labels not found') end return table.move(l, 1, #l, 1, {}) end)
shared.close = safe(function(self) local s = own(self) if s.model then N.close(s.model) s.model, s.job, s.ready = nil, nil, nil end end)
local function describe(s, side, name) local d = s.info[side][name] local r = { type = d.type, optional = d.optional or false } if d.type == 'multi_array' then r.shape, r.data_type = table.move(d.shape, 1, #d.shape, 1, {}), d.data_type end return r end
for side, one in pairs { inputs = 'input', outputs = 'output' } do
  shared[one .. '_count'] = safe(function(self) return #live(self)[side] end)
  shared[one .. '_names'] = safe(function(self) local s = live(self) return table.move(s[side], 1, #s[side], 1, {}) end)
  shared[one .. '_features'] = safe(function(self) local s, r = live(self), {} for _, n in ipairs(s[side]) do r[n] = describe(s, side, n) end return r end)
  shared[one .. '_info'] = safe(function(self, key)
    local s = live(self) if type(key) == 'number' then key = s[side][integer(key, 2)] or arg(2, one) elseif type(key) ~= 'string' then arg(2, 'string expected, got ' .. got(key)) elseif not s.info[side][key] then fail('%s `%s` not found', one, key) end
    local r = describe(s, side, key) r.name = key return r end)
end
for k, v in pairs(shared) do Request[k], Vision[k] = v, v end
function M.is_model_request(v) local s = state[v] return s ~= nil and not s.vision end
function M.is_vision_request(v) local s = state[v] return s ~= nil and s.vision end
M.is_session = M.is_model_request
Request.is_model_request, Request.is_session, Vision.is_vision_request = M.is_model_request, M.is_session, M.is_vision_request
Vision.image_crop_and_scale_option = safe(function(self) return live(self).crop end)
M.new_model_request = safe(function(a) return open(a, false) end) M.session = M.new_model_request
M.new_vision_request = safe(function(a) return open(a, true) end)

-- ---------- onnxruntime ----------
-- Tensor chuỗi: bảng {shape, data}; hàm đổi hình chạy trên tensor chỉ số rồi lấy lại chuỗi. Sequence, map, optional, sparse: đối tượng Lua, đổi sang giá trị ORT khi chạy.
local function onnx()
  local R, O = N.ort, build(true)
  local need_lib = 'onnxruntime: bản dựng này không có thư viện ONNX Runtime; dùng coreml cho suy luận'
  -- Values without memory of the library: text tensors, sequences, maps, optionals, sparse tensors. Objects whose data (names with "_") is in `state`.
  local state, name_of = setmetatable({}, { __mode = 'k' }), nil
  local guard, raws = safe, setmetatable({}, { __mode = 'k' }) local function safe(f) local g = guard(f) raws[g] = f return g end      -- the function inside, for `sealed`
  -- release(), is_released() and the words of a released or a foreign object, as the newest original (1.3.8-20261225) says them (observed 25 Dec 2026).
  -- sealed(methods, mt, alive, wrong, dead): every method checks its object first.
  local function sealed(c, mt, alive, wrong, dead)
    for k, f in pairs(c) do if type(f) == 'function' then local r = raws[f] or f
      c[k] = guard(function(self, ...) if type(self) ~= 'userdata' or getmetatable(self) ~= mt then arg(1, wrong(self)) end if not alive(self) then arg(1, dead) end return r(self, ...) end) end end
  end
  local function class(label)
    local c, mt = {}, { __name = 'onnxruntime.' .. label } mt.__index = function(o, k) local m = c[k] if m ~= nil then return m end if type(k) == 'string' and k:byte() == 95 then return state[o][k] end end
    mt.__newindex = function(o, k, v) if type(k) == 'string' and k:byte() == 95 then state[o][k] = v return end error('attempt to index a userdata value', 2) end
    mt.__tostring = function(o) if not state[o] then error("bad argument #1 to '?' (the onnxruntime value has been destroyed)", 0) end return ('onnxruntime.%s(%s)'):format(label, name_of(o)) end mt.__gc = function(o) if state[o] and c.release then pcall(c.release, o) end end c.mt = mt return c
  end
  local Str, Seq, Map, Opt, Sparse = class 'tensor', class 'sequence', class 'map', class 'value', class 'sparse_tensor'
  local function make(d, c) local o = N.object(c.mt) state[o] = d return o end
  local function is(v, c) return type(v) == 'userdata' and getmetatable(v) == c.mt and state[v] and true or false end      -- a released value is none
  local function whole(v, what) local n = math.tointeger(v) if not n then fail('%s phải là số nguyên', what) end return n end
  local function sizes(s) if type(s) ~= 'table' then fail('shape phải là bảng') end local c, out = 1, {} for i, n in ipairs(s) do out[i] = whole(n, 'shape') if out[i] < 0 then fail('kích thước âm') end c = c * out[i] end return out, c end
  local function word(v) return type(v) == 'number' and tostring(v) or type(v) == 'string' and v or nil end
  local function strings(shape, data)
    local s, n = sizes(shape) local d = {} if n > 1 << 24 then fail('tensor quá lớn') end
    if type(data) == 'table' then local function put(t) for _, v in ipairs(t) do if type(v) == 'table' then put(v) else d[#d + 1] = word(v) or fail('string tensor data must contain only strings') end end end put(data) if #d ~= n then fail('tensor data count does not match shape') end
    else if data ~= nil and not word(data) then fail('string tensor data must contain only strings') end for i = 1, n do d[i] = word(data) or '' end end
    return make({ _s = s, _d = d }, Str)
  end
  local function at(t, last, ...)
    local o, a, s = 0, table.pack(...), t._s if a.n - last ~= #s then fail('index count does not match tensor rank') end
    for i, n in ipairs(s) do local k = math.tointeger(a[i]) if type(a[i]) ~= 'number' or not k then fail('indices must be integers') end if k < 1 or k > n then fail('index out of range') end o = o * n + k - 1 end return o + 1, a[#s + 1]
  end
  Str.mt.__tostring = function(self) if not state[self] then error("bad argument #1 to '?' (the onnxruntime.tensor has been destroyed)", 0) end return ('onnxruntime.tensor(string, shape=[%s])'):format(table.concat(self._s, ', ')) end
  function Str:shape() return table.move(self._s, 1, #self._s, 1, {}) end
  function Str:rank() return #self._s end function Str:size() return #self._d end function Str:type() return 'string' end
  Str.to_table = function(self) return table.move(self._d, 1, #self._d, 1, {}) end
  Str.get = safe(function(self, ...) return self._d[(at(self, 0, ...))] end)
  Str.set = safe(function(self, ...) local k, v = at(self, 1, ...) self._d[k] = word(v) or tostring(v) return true end)
  Str.fill = safe(function(self, v) self._d = strings(self._s, word(v) or tostring(v))._d return true end)
  Str.clone = function(self) return strings(self._s, self._d) end
  Str.to = safe(function(self, ty) if ty ~= 'string' then fail('string tensor conversion currently only supports string -> string') end return strings(self._s, self._d) end)
  for _, op in ipairs { 'reshape', 'transpose', 'flatten', 'squeeze', 'unsqueeze', 'slice', 'select', 'gather' } do
    Str[op] = safe(function(self, ...) local ix = {} for i = 1, #self._d do ix[i] = i end local r, e = N.method_table(true)[op](N.from(ix, self._s, 'int64', true), ...) if not r then fail('%s', e) end local d = N.table(r) for i, k in ipairs(d) do d[i] = self._d[k] end return strings(shape_of(r), d) end)
  end
  for k in pairs(N.method_table(true)) do if not Str[k] then
    local text = k == 'bytes' and 'string tensor does not support bytes()' or (k == 'argmax' or k == 'topk') and k .. ' does not support string tensors' or k == 'copy_from_bytes' and 'copy_from_bytes only supports numeric and bool tensors' or 'tensor operation does not support string tensors'
    Str[k] = function() return nil, text end
  end end

  O.tensor = safe(function(ty, shape, data) if type(ty) ~= 'string' and type(ty) ~= 'number' then arg(1, 'string expected, got ' .. got(ty)) end if ty == 'string' then return strings(shape, data) end if data == nil then return N.new(ty, shape, true) end return N.from(data, shape, ty, true) end)
  local function numeric(ty) return ty ~= 'string' and (pcall(N.new, ty, { 1 }, true)) end
  O.tensor_from_bytes = safe(function(ty, shape, s)
    ty = string_arg(ty, 1) if type(shape) ~= 'table' then fail('shape must be a table') end s = string_arg(s, 3) if not numeric(ty) then fail('tensor_from_bytes only supports numeric and bool tensor types') end
    local ok, t = pcall(N.from_bytes, ty, shape, s, true) if not ok then fail('%s', tostring(t):find 'bytes given' and 'byte length does not match tensor shape and type' or tostring(t)) end return t end)
  M.multi_array_from_ort_tensor = safe(function(t, ty) if ty ~= nil and type(ty) ~= 'string' and type(ty) ~= 'number' then arg(2, 'string expected, got ' .. type(ty)) end if is(t, Str) then fail('string tensor cannot convert to MLMultiArray') end if N.kind(t) ~= 1 then fail('expected onnxruntime.tensor') end local own, ML = N.info(t), { int32 = 1, float32 = 1, float16 = 1, double = 1, float64 = 1 } if not ty then ty = own if not ML[ty] then fail('tensor type is not directly supported by MLMultiArray; specify a target data type') end end if not ML[ty] then fail('unsupported multi array data type `%s`', tostring(ty)) end return N.cast(t, ty, false) end)
  N.method_table(false).to_ort_tensor = safe(function(self, ty) return N.cast(self, ty, true) end)

  local function known(v) return is_tensor(v) or is(v, Str) or is(v, Seq) or is(v, Map) or is(v, Opt) or is(v, Sparse) end
  -- "tensor<float32>", "sequence<tensor<int64>>", "map<string, tensor<float32>>", "optional<…>", "sparse_tensor<float32>"
  function name_of(v)
    if is_tensor(v) then return 'tensor<' .. N.info(v) .. '>' elseif is(v, Str) then return 'tensor<string>' elseif is(v, Seq) then return 'sequence<' .. name_of(v._d[1]) .. '>'
    elseif is(v, Map) then return ('map<%s, tensor<%s>>'):format(v._k, v._v) elseif is(v, Opt) then return 'optional<' .. v._i .. '>' end return 'sparse_tensor<' .. v._t .. '>'
  end
  local none, value = 'unsupported Lua value for OrtValue conversion', nil
  local function single(v)                                                                     -- numbers, texts and booleans: tensors without dimensions
    if known(v) then return v elseif type(v) == 'string' then return strings({}, v) elseif type(v) == 'boolean' then return N.from(v, {}, 'bool', true) elseif type(v) == 'number' then return N.from(v, {}, math.type(v) == 'integer' and 'int64' or 'double', true) end fail(none)
  end
  local function sequence(items)
    table_arg(items, 1) local d, n = {}, 0 for k in pairs(items) do if math.type(k) == 'integer' and k > n then n = k end end if n == 0 then fail('Number of values should be at least 1.') end
    for i = 1, n do d[i] = single(items[i]) if is(d[i], Seq) or is(d[i], Opt) or is(d[i], Sparse) then fail('Each element of the sequence should be either tensor or map.') end if i > 1 and name_of(d[i]) ~= name_of(d[1]) then fail('Sequences must have tensors of the same data type. There was at least one tensor in the input that was different.') end end
    return make({ _d = d }, Seq)
  end
  function value(v) if type(v) == 'table' then return sequence(v) end return single(v) end      -- a value stays, a table becomes a sequence
  O.value, O.sequence = safe(value), safe(function(t) return sequence(t) end)
  function Seq:type() return name_of(self) end function Seq:length() return #self._d end function Seq:has_value() return true end
  Seq.get = safe(function(self, i) return self._d[math.tointeger(number_arg(i, 2))] or fail('sequence index out of range') end)
  function Seq:items() return table.move(self._d, 1, #self._d, 1, {}) end
  local declared function declared(i) if type(i) ~= 'table' then return tostring(i) end if type(i.onnx_type) ~= 'string' then fail('type_info.onnx_type must be a string') end if i.onnx_type == 'optional' and i.element then return declared(i.element) end if i.onnx_type == 'sequence' and i.element then return 'sequence<' .. declared(i.element) .. '>' elseif i.onnx_type == 'map' then return ('map<%s, %s>'):format(tostring(i.key_type), i.value and declared(i.value) or 'tensor<float32>') end if i.onnx_type ~= 'tensor' and i.onnx_type ~= 'sparse_tensor' then return i.onnx_type end if type(i.data_type) ~= 'string' then fail('tensor type_info.data_type must be a string') end return ('%s<%s>'):format(i.onnx_type, i.data_type) end
  O.optional = safe(function(v, info) if info == nil then arg(2, 'expected type_info') end info = declared(info) if v ~= nil then v = value(v) if name_of(v) ~= info then fail('optional value type mismatch: expected `%s`, got `%s`', info, name_of(v)) end end return make({ _v = v, _i = info }, Opt) end)
  function Opt:type() return name_of(self) end function Opt:has_value() return self._v ~= nil end function Opt:get() return self._v end
  local FLOATS, VALUES = { float32 = true, double = true, float16 = true }, { float32 = true, double = true, int64 = true, string = true }
  local function key_of(m, k) if m._k == 'string' then return type(k) == 'string' and k or tostring(k) end return math.type(k) == 'integer' and k or nil end
  O.map = safe(function(kt, vt, pairs_)
    for i, v in ipairs { kt or false, vt or false } do if type(v) ~= 'string' and type(v) ~= 'number' then arg(i, 'string expected, got ' .. got(v or nil)) end end table_arg(pairs_, 3)
    if kt ~= 'string' and kt ~= 'int64' then fail('map key_type currently only supports string or int64') end if vt == 'float64' then vt = 'double' elseif vt == 'float' then vt = 'float32' end
    if not VALUES[vt] then if not pcall(N.new, vt, { 1 }, true) then fail('unsupported map value_type `%s`', vt) end fail('Value type is not supported yet: %s', vt) end
    local m = make({ _k = kt, _v = vt, _d = {} }, Map) local function put(k, v) local ok, e = m:set(k, v) if not ok then fail('%s', e) end end
    if #pairs_ > 0 then for _, p in ipairs(pairs_) do if type(p) ~= 'table' then fail('sequence map entries must be {key, value} tables') end put(p[1], p[2]) end else for k, v in pairs(pairs_) do put(k, v) end end
    return m
  end)
  function Map:type() return name_of(self) end function Map:has_value() return true end
  Map.set = safe(function(self, k, v)
    if self._v == 'string' then v = word(v) or tostring(v) elseif type(v) ~= 'number' then fail('map numeric value must be a number, got %s', v == nil and 'table' or type(v)) elseif FLOATS[self._v] then v = v + 0.0 else v = math.tointeger(v) or v // 1 | 0 end
    k = key_of(self, k) if k ~= nil then self._d[k] = v end return true
  end)
  function Map:get(k) k = key_of(self, k) return k ~= nil and self._d[k] or nil end
  function Map:keys() local l = {} for k in pairs(self._d) do l[#l + 1] = k end table.sort(l) return l end
  function Map:pairs() local out = {} for k, v in pairs(self._d) do out[k] = v end return out end
  local function sparse(ty, shape, idx, vals)                                                   -- the places are kept flat and from 0
    local s, n = sizes(shape) local v = is_tensor(vals) and N.cast(vals, ty, true) or N.from(vals, { #vals }, ty, true) local nnz, flat = shape_of(v)[1], {}
    if is_tensor(idx) then idx = N.table(idx) end if type(idx) ~= 'table' then fail('indices phải là bảng') end
    if type(idx[1]) == 'table' then for i, p in ipairs(idx) do local o = 0 if #p ~= #s then fail('toạ độ phải có %d số', #s) end for d, k in ipairs(p) do k = whole(k, 'chỉ số') if k < 1 or k > s[d] then fail('chỉ số %d ngoài 1..%d', k, s[d]) end o = o * s[d] + k - 1 end flat[i] = o end
    elseif #idx == nnz * #s and #s > 1 then for i = 0, nnz - 1 do local o = 0 for d = 1, #s do local k = whole(idx[i * #s + d], 'chỉ số') if k < 1 or k > s[d] then fail('chỉ số %d ngoài 1..%d', k, s[d]) end o = o * s[d] + k - 1 end flat[i + 1] = o end
    else for i, k in ipairs(idx) do k = whole(k, 'chỉ số') if k < 1 or k > n then fail('chỉ số %d ngoài 1..%d', k, n) end flat[i] = k - 1 end end
    if #flat ~= nnz then fail('có %d giá trị nhưng %d chỉ số', nnz, #flat) end return make({ _t = ty, _s = s, _v = v, _f = flat }, Sparse)
  end
  O.sparse_tensor = safe(function(ty, shape, idx, vals) ty = string_arg(ty, 1) if type(shape) ~= 'table' then fail('shape must be a table') end if not numeric(ty) then fail('sparse_tensor currently only supports numeric/bool element types') end if type(idx) ~= 'table' and not is_tensor(idx) then fail('shape must be a table') end if type(vals) == 'number' or type(vals) == 'boolean' then vals = { vals } end if type(vals) ~= 'table' and not is_tensor(vals) then fail('values phải là bảng hoặc tensor') end return sparse(ty, shape, idx, vals) end)
  O.sparse_tensor_from_dense = safe(function(t) if is(t, Str) then fail('sparse_tensor_from_dense currently does not support string tensor') end if N.kind(t) ~= 1 then arg(1, 'onnxruntime.tensor expected, got ' .. got(t)) end local ty, _, s = N.info(t) local ix, vs = {}, {} for i, v in ipairs(N.table(t)) do if v ~= 0 and v ~= false then ix[#ix + 1], vs[#vs + 1] = i, v end end return sparse(ty, s, ix, vs) end)
  function Sparse:type() return name_of(self) end function Sparse:has_value() return true end function Sparse:format() return 'coo' end function Sparse:dense_shape() return table.move(self._s, 1, #self._s, 1, {}) end function Sparse:values() return N.cast(self._v) end
  function Sparse:indices() local f = {} for i, k in ipairs(self._f) do for d = #self._s, 1, -1 do f[(i - 1) * #self._s + d] = k % self._s[d] + 1 k = k // self._s[d] end end return N.from(f, { #self._f, #self._s }, 'int64', true) end
  Sparse.to_dense = safe(function(self) local t = N.new(self._t, self._s, true) local flat, v = N.reshape(t, { (select(2, N.info(t))) }), N.table(self._v) for i, k in ipairs(self._f) do N.set(flat, k + 1, v[i]) end return t end)

  function Sparse:get() return nil, 'Input is not of type sequence or map.' end
  for c, w in pairs { [Str] = { function(v) return 'onnxruntime.tensor expected, got ' .. got(v) end, 'the onnxruntime.tensor has been destroyed' }, [Seq] = {}, [Map] = {}, [Sparse] = {}, [Opt] = { nil, 'expected onnxruntime value userdata' } } do
    local wrong, mt = w[1] or function() return 'expected onnxruntime value userdata' end, c.mt c.mt = nil
    sealed(c, mt, function(o) return state[o] end, wrong, w[2] or 'the onnxruntime value has been destroyed') c.mt = mt
    local function own(self) if type(self) ~= 'userdata' or getmetatable(self) ~= mt then arg(1, wrong(self)) end end
    c.release, c.is_released = guard(function(self) own(self) state[self] = false return true end), guard(function(self) own(self) return not state[self] end)
  end

  -- đối tượng Lua <-> dạng của OrtBridge.h
  local function raw(v, name)
    if is_tensor(v) then return v elseif is(v, Str) then return { kind = 'string', shape = v._s, data = v._d } elseif is(v, Opt) then return raw(v._v, name)
    elseif is(v, Seq) then local d = { kind = 'sequence' } for i, x in ipairs(v._d) do d[i] = raw(x, name) end return d
    elseif is(v, Map) then local ks, vs = v:keys(), {} local n = #ks for i, k in ipairs(ks) do vs[i] = v._d[k] end return { kind = 'map', keys = v._k == 'string' and { kind = 'string', shape = { n }, data = ks } or N.from(ks, { n }, 'int64', true), values = v._v == 'string' and { kind = 'string', shape = { n }, data = vs } or N.from(vs, { n }, v._v, true) }
    elseif is(v, Sparse) then return { kind = 'sparse', shape = v._s, values = v._v, indices = #v._s > 1 and N.cast(N.binary('sub', v:indices(), 1), 'int64') or N.from(v._f, { #v._f }, 'int64', true) } end          -- 2 chiều: gửi toạ độ, nhiều phép của ORT chỉ nhận dạng đó
    return raw(value(v), name)
  end
  local function wrap(v)
    if type(v) ~= 'table' then return v or nil end
    if v.kind == 'string' then return make({ _s = v.shape, _d = v.data }, Str) elseif v.kind == 'optional' then return make({ _i = 'tensor<float32>' }, Opt)
    elseif v.kind == 'sequence' then local d = {} for i, x in ipairs(v) do d[i] = wrap(x) end return make({ _d = d }, Seq)
    elseif v.kind == 'map' then local str = type(v.keys) == 'table' local ks, vs = str and v.keys.data or N.table(v.keys), type(v.values) == 'table' and v.values.data or N.table(v.values) local m = make({ _k = str and 'string' or 'int64', _v = type(v.values) == 'table' and 'string' or N.info(v.values), _d = {} }, Map) for i, k in ipairs(ks) do m._d[k] = vs[i] end return m
    elseif v.kind == 'sparse' then local n, f = 1, N.table(v.indices) for _, x in ipairs(v.shape) do n = n * x end local nnz, r = shape_of(v.values)[1], #v.shape if r > 1 and #f == nnz * r then local g = {} for i = 0, nnz - 1 do local o = 0 for d = 1, r do o = o * v.shape[d] + f[i * r + d] end g[i + 1] = o end f = g end return make({ _t = N.info(v.values), _s = v.shape, _v = v.values, _f = f }, Sparse) end
    fail('giá trị không nhận ra')
  end

  local ORT = { 'version', 'configure', 'load_custom_op_library', 'session', 'session_from_bytes', 'run_options' }
  function O.providers() return {} end
  if not R then for _, k in ipairs(ORT) do O[k] = function() return nil, need_lib end end return O end

  O.version, O.providers = safe(R.version), safe(function() local l = {} for _, k in ipairs(R.providers()) do if k ~= 'XnnpackExecutionProvider' then l[#l + 1] = k end end return l end)                      -- the library knows XNNPACK too, the original does not
  O.configure = safe(function(o) table_arg(o, 1) return R.configure(o.log_severity_level or 2, o.log_id or 'XtouchPR', o.use_global_thread_pools and true or false, integer(o.global_intra_op_num_threads or 0), integer(o.global_inter_op_num_threads or 0)) end)
  -- Custom operator libraries, as the newest original answers (observed 25 Dec 2026): the handle only remembers a file that exists; the library is loaded when a session takes it.
  -- iOS loads no code that is not signed with the application, so that step always ends with the reason (the original gives dyld's words there).
  local function no_ops(path) return ('Failed to load library %s with error: iOS only loads code that is signed with the application'):format(path) end
  -- Objects without data of their own; what belongs to them is in `hidden`. Used after close(): "the onnxruntime.session has been destroyed".
  local hidden = setmetatable({}, { __mode = 'k' }) local function object(name) local c = {} return c, { __index = c, __name = 'onnxruntime.' .. name, __tostring = function(o) return ('onnxruntime.%s(%p)'):format(name, o) end, __gc = function(o) if hidden[o] and c.release then pcall(c.release, o) end end } end
  local RunOptions, RUN = object 'run_options' local Session, SESSION = object 'session' local Binding, BINDING = object 'io_binding'
  local function new(mt, state) local o = N.object(mt) hidden[o] = state return o end local function mine(v, mt) return type(v) == 'userdata' and getmetatable(v) == mt end
  local Library, LIBRARY = object 'custom_op_library' LIBRARY.__tostring = function(o) local s = hidden[o] if s.dead then error("bad argument #1 to '?' (invalid custom op library handle)", 0) end return ('onnxruntime.custom_op_library(%s)'):format(s.path) end
  local function library(self) if not mine(self, LIBRARY) then arg(1, 'onnxruntime.custom_op_library expected, got ' .. named(self)) end return hidden[self] end
  Library.release, Library.is_released = guard(function(self) library(self).dead = true return true end), guard(function(self) return library(self).dead == true end)
  local function library_path(p) p = tostring(p) if not file_there(p) then fail('custom op library not found: %s', p) end return p end
  O.load_custom_op_library = guard(function(p) if type(p) ~= 'string' and type(p) ~= 'number' then arg(1, 'string expected, got ' .. got(p)) end return new(LIBRARY, { path = library_path(p) }) end)
  O.run_options = safe(function(o) o = options(o, 1) local r = new(RUN, { h = R.run_options(), tag = '', severity = -1, verbosity = 0 }) for k in pairs { tag = 1, log_severity_level = 1, log_verbosity_level = 1 } do if o[k] ~= nil then local v, e = r[k](r, o[k]) if v == nil then fail('%s', e) end end end return r end)
  for name, k in pairs { tag = 'tag', log_severity_level = 'severity', log_verbosity_level = 'verbosity' } do RunOptions[name] = safe(function(self, v) local s = hidden[self] if v ~= nil then if k == 'tag' then if type(v) ~= 'string' and type(v) ~= 'number' then fail('field `tag` must be a string') end v = tostring(v) elseif math.type(v) ~= 'integer' then fail('field `%s` must be an integer', name) end R.run_set(s.h, k, v) s[k] = v end return s[k] end) end      -- reads and, with a value, sets
  RunOptions.terminate, RunOptions.reset_terminate = safe(function(self) return R.run_set(hidden[self].h, 'terminate', true) end), safe(function(self) return R.run_set(hidden[self].h, 'terminate', false) end)

  local EP = { cpu = 'cpu', cpuexecutionprovider = 'cpu', coreml = 'coreml', coremlexecutionprovider = 'coreml' }
  local COMPUTE = { all = 'ALL', cpuonly = 'CPUOnly', cpuandgpu = 'CPUAndGPU', cpuandneuralengine = 'CPUAndNeuralEngine' }
  local function coreml_options(o)
    local r, units = {}, o.coreml_compute_units if units ~= nil then units = COMPUTE[(tostring(units):lower():gsub('[_%s]', ''):gsub('^mlcomputeunits', ''))] or fail('field `coreml_compute_units` must be one of `all`, `cpu_only`, `cpu_and_gpu`, `cpu_and_neural_engine`') end
    local f = o.coreml_flags and integer(o.coreml_flags) or 0
    local function want(u) if units and units ~= u then fail('các tuỳ chọn đơn vị tính của CoreML mâu thuẫn nhau: %s và %s', units, u) end units = u end
    if o.coreml_use_cpu_only or f & 1 ~= 0 then want('CPUOnly') end if o.coreml_use_cpu_and_gpu or f & 32 ~= 0 then want('CPUAndGPU') end if (o.coreml_only_enable_device_with_ane or f & 4 ~= 0) then if units == 'CPUOnly' or units == 'CPUAndGPU' then fail('coreml_only_enable_device_with_ane không đi cùng %s', units) end units = units or 'CPUAndNeuralEngine' end
    local function bool(k, bit, name, yes, no) local v = o[k] if v == nil then if f & bit == 0 then return end v = true end r[name] = v and yes or no end
    bool('coreml_create_mlprogram', 16, 'ModelFormat', 'MLProgram', 'NeuralNetwork') bool('coreml_require_static_input_shapes', 8, 'RequireStaticInputShapes', '1', '0') bool('coreml_enable_on_subgraph', 2, 'EnableOnSubgraphs', '1', '0') r.MLComputeUnits = units return r
  end
  local LEVELS, MODES = { disable = 0, basic = 1, extended = 2, all = 99 }, { sequential = 0, parallel = 1 }
  local function session_options(o)
    o = options(o) local libs = o.custom_op_libraries if libs ~= nil then if type(libs) ~= 'table' or mine(libs, LIBRARY) then libs = { libs } end for _, l in ipairs(libs) do fail('%s', no_ops(mine(l, LIBRARY) and hidden[l].path or tostring(l))) end end local function yes(...) for _, k in ipairs { ... } do if o[k] ~= nil and type(o[k]) ~= 'boolean' then fail('field `%s` must be a boolean', k) end end end yes('deterministic_compute', 'enable_cpu_mem_arena', 'enable_mem_pattern', 'disable_per_session_threads')
    if o.config_entries ~= nil then if type(o.config_entries) ~= 'table' then fail('field `config_entries` must be a table') end for k, v in pairs(o.config_entries) do if type(k) ~= 'string' or type(v) ~= 'string' then fail('field `config_entries` must contain string keys and values') end end end
    if o.free_dimension_overrides ~= nil and type(o.free_dimension_overrides) ~= 'table' then fail('field `free_dimension_overrides` must be an array table') end
    local r = { config = o.config_entries, fallback = o.fallback_to_cpu ~= false, shared = o.disable_per_session_threads, dims = {}, providers = {} }
    for k, v in pairs { intra = 'intra_op_num_threads', inter = 'inter_op_num_threads', severity = 'session_log_severity_level', verbosity = 'session_log_verbosity_level' } do if o[v] ~= nil then r[k] = math.type(o[v]) == 'integer' and o[v] or fail('field `%s` must be an integer', v) end end
    for k, v in pairs { log_id = 'log_id', optimized = 'optimized_model_path', profile = 'profile_file_prefix' } do if o[v] ~= nil then if type(o[v]) ~= 'string' and type(o[v]) ~= 'number' then fail('field `%s` must be a string', v) end r[k] = tostring(o[v]) end end
    r.deterministic, r.arena, r.pattern = o.deterministic_compute, o.enable_cpu_mem_arena, o.enable_mem_pattern
    if o.graph_optimization_level ~= nil then r.level = LEVELS[o.graph_optimization_level] or fail('field `graph_optimization_level` must be disable/basic/extended/all') end if o.execution_mode ~= nil then r.parallel = MODES[o.execution_mode] or fail('field `execution_mode` must be sequential or parallel') end
    for i, d in ipairs(o.free_dimension_overrides or {}) do if type(d) ~= 'table' then fail('free_dimension_overrides entries must be tables') end if d.by ~= 'name' and d.by ~= 'denotation' then fail('free_dimension_overrides field `by` must be name or denotation') end if type(d.key) ~= 'string' then fail('free_dimension_overrides field `key` must be a string') end r.dims[i] = { d.by == 'name', d.key, integer(d.value) } end
    local ps = first(o, 'providers', 'provider') if ps ~= nil and type(ps) ~= 'table' then ps = { ps } end for i, p in ipairs(ps or {}) do local e = EP[tostring(p):lower()] or fail('unsupported execution provider `%s`', tostring(p)) if r.providers[#r.providers] ~= 'cpu' then r.providers[#r.providers + 1] = e end end r.coreml = coreml_options(o) return r
  end
  local function finish_job(j, e) if not j then fail('%s', tostring(e)) end local job <close> = j if not job:wait(3) then while not job:done() do msleep(4) end end local r, why = R.result(job) if r == nil then fail('%s', tostring(why)) end return r end
  local function open(path, bytes, o)
    -- With Core ML: networks that may use the GPU did not open in the application (see LoadedModel in CoreMLHost.swift). Then on Core ML's processor part, then without Core ML.
    local set = session_options(o) local ok, h = pcall(finish_job, R.open(path, bytes, set)) local ml = false for _, p in ipairs(set.providers) do ml = ml or p == 'coreml' end
    if not ok and ml and set.coreml.MLComputeUnits ~= 'CPUOnly' then set.coreml.MLComputeUnits = 'CPUOnly' local ok2, h2 = pcall(finish_job, R.open(path, bytes, set)) if ok2 then ok, h = true, h2 end end
    if not ok and ml and set.fallback then set.providers = {} local ok2, h2 = pcall(finish_job, R.open(path, bytes, set)) if ok2 then ok, h = true, h2 end end if not ok then error(h, 0) end
    local s = { h = h } for i, k in ipairs { 'input', 'output', 'overridable_initializer' } do local l = R.features(s.h, i - 1) s[k] = l for _, x in ipairs(l) do l[x.name] = x end end
    return new(SESSION, s)
  end
  O.session = safe(function(p, o) if type(p) == 'number' then p = tostring(p) end if type(p) ~= 'string' then arg(1, 'string expected, got ' .. got(p)) end if o ~= nil and type(o) ~= 'table' then arg(2, 'expected options table') end local ok, r = pcall(open, p, nil, o) if not ok then fail('%s', file_there(p) and tostring(r) or 'model file not found: ' .. p) end return r end)
  O.session_from_bytes = safe(function(b, o) if type(b) ~= 'string' then arg(1, 'string expected, got ' .. got(b)) end if o ~= nil and type(o) ~= 'table' then arg(2, 'expected options table') end return open(nil, b, o) end)
  local function live(self) local s = hidden[self] if not s or not s.h then arg(1, 'the onnxruntime.session has been destroyed') end return s end
  local function copy(v) if type(v) ~= 'table' then return v end local c = {} for k, x in pairs(v) do c[k] = copy(x) end return c end
  for _, k in ipairs { 'input', 'output', 'overridable_initializer' } do
    Session[k .. '_names'] = safe(function(self) local r = {} for i, x in ipairs(live(self)[k]) do r[i] = x.name end return r end) Session[k .. '_count'] = safe(function(self) return #live(self)[k] end)
    Session[k .. '_info'] = safe(function(self, key) local l = live(self)[k] if type(key) ~= 'string' and math.type(key) ~= 'integer' and type(key) ~= 'number' then arg(2, 'expected ' .. (k == 'overridable_initializer' and 'overridable initializer' or k) .. ' index or name') end if math.type(key) == 'integer' and (key < 1 or key > #l) then arg(2, 'index out of range') end return copy(l[key] or arg(2, k .. ' name not found')) end)
  end
  for i, k in ipairs { 'inputs', 'outputs' } do Session['memory_info_for_' .. k] = safe(function(self) local s = live(self) local r = R.memory(s.h, i - 1) for j, x in ipairs(s[i == 1 and 'input' or 'output']) do if r[j] then r[x.name] = r[j] end end return r end) end
  Session.metadata, Session.end_profiling, Session.profiling_start_time_ns = safe(function(self) return R.metadata(live(self).h) end), safe(function(self) return R.profiling(live(self).h, false) end), safe(function(self) return R.profiling(live(self).h, true) end)
  Session.set_ep_dynamic_options = safe(function(self, o) local l = {} for k, v in pairs(options(o)) do l[#l + 1] = { tostring(k), tostring(v) } end return R.dynamic(live(self).h, l) end)
  function Session:register_custom_op_library(l)
    if mine(l, LIBRARY) then if hidden[l].dead then arg(2, 'invalid custom op library handle') end return nil, no_ops(hidden[l].path) end
    if type(l) ~= 'string' and type(l) ~= 'number' then arg(2, 'onnxruntime.custom_op_library expected, got ' .. named(l)) end return nil, no_ops(library_path(l))
  end
  SESSION.__gc = function(self) local s = hidden[self] if s and s.h then R.close(s.h) s.h = nil end end

  -- Giá trị có đúng loại mô hình khai không: ORT không kiểm hết, vài phép đọc thẳng vùng nhớ của giá trị sai loại hoặc rỗng.
  local function other(v, want, name) fail("input with name: '%s' expected to be of type: %d but received a %s", name, want, is(v, Seq) and 'tensor sequence' or is(v, Map) and 'map' or is(v, Sparse) and 'sparse tensor' or 'tensor') end
  local function fits(v, x, name)
    local k = x.onnx_type if is(v, Opt) then v = v._v end if k == 'optional' then return fits(v, x.element, name) end
    if k == 'tensor' then
      if not is_tensor(v) and not is(v, Str) then other(v, 2, name) end local ty, n if is(v, Str) then ty, n = 'string', #v._d else ty, n = N.info(v) end
      if ty ~= x.data_type then local function T(k) return ({ float32 = 'float' })[k] or k end fail('Unexpected input data type. Actual: (tensor(%s)) , expected: (tensor(%s))', T(ty), T(x.data_type)) end if x.has_shape and #x.shape == 0 and n ~= 1 then fail('đầu vào "%s" là một số (shape {}), nhận %d phần tử', name, n) end
    elseif k == 'sequence' then if not is(v, Seq) then other(v, 3, name) end for i, e in ipairs(v._d) do fits(e, x.element, name .. '[' .. i .. ']') end
    elseif k == 'map' then if not is(v, Map) then other(v, 1, name) end if v._k ~= x.key_type or v._v ~= x.value.data_type then local function T(k) return k == 'float32' and 'float' or k end fail('Unexpected input data type. Actual: ((map(%s,tensor(%s)))) , expected: ((map(%s,tensor(%s))))', v._k, T(v._v), x.key_type, T(x.value.data_type)) end
    elseif k == 'sparse_tensor' then if not is(v, Sparse) or v._t ~= x.data_type then fail('đầu vào "%s" cần sparse tensor %s', name, x.data_type) end end
  end
  local function feed(s, inputs)
    table_arg(inputs, 2) local list, names = {}, {} for _, k in ipairs { 'input', 'overridable_initializer' } do for _, x in ipairs(s[k]) do names[#names + 1] = x end end if #inputs > #names then fail('sequential inputs count exceeds model input count') end
    for i, x in ipairs(names) do
      local v = inputs[x.name] if v == nil then v = inputs[i] end
      if v == nil or is(v, Opt) and v._v == nil then if i <= #s.input and x.onnx_type ~= 'optional' then fail(#inputs > 0 and 'sequential inputs count does not cover all required model inputs' or 'missing input `%s`', x.name) end
      else if not known(v) or N.kind(v) == 0 then fail('inputs must contain only onnxruntime values') end fits(v, x, x.name) list[#list + 1] = { x.name, raw(v, x.name) } end
    end return list
  end
  local function go(s, inputs, names, ro, at)
    if ro ~= nil and not mine(ro, RUN) then fail('run_options must be onnxruntime.run_options') end if ro ~= nil and hidden[ro].dead then arg(at or 4, 'the onnxruntime.run_options has been destroyed') end local want = {}
    if names == nil then for i, x in ipairs(s.output) do want[i] = x.name end else if type(names) ~= 'table' then fail('output names must be an array table') end if #names == 0 then fail('At least one output should be requested.') end for i, n in ipairs(names) do if type(n) ~= 'string' or not s.output[n] then fail('Invalid output name: %s', tostring(n)) end want[i] = n end end
    local r, out = finish_job(R.run(s.h, inputs, want, ro and hidden[ro].h)), {} for i, n in ipairs(want) do out[i] = wrap(r[i]) out[n] = out[i] end return out, want
  end
  local function store(to, from, name)                                                          -- ghi kết quả vào tensor có sẵn, trả chính nó
    if is(to, Str) and is(from, Str) then if table.concat(to._s, ',') ~= table.concat(from._s, ',') then fail('đầu ra "%s": shape không khớp', name) end to._d = from._d return to end
    if N.kind(to) ~= 1 then fail('output `%s` must be an onnxruntime.tensor', name) end if N.kind(from) ~= 1 then fail('output `%s` is no tensor', name) end local a, _, s = N.info(to) local b, _, q = N.info(from) local function T(k) return k == 'float32' and 'float' or k end
    if a ~= b then fail('Unexpected output data type. Actual: (tensor(%s)) , expected: (tensor(%s))', T(a), T(b)) end if #s ~= #q then fail('Invalid rank for output: %s Got: %d Expected: %d Please fix either the inputs/outputs or the model.', name, #s, #q) end
    if table.concat(s, ',') ~= table.concat(q, ',') then fail('Got invalid dimensions for output: %s Got: {%s} Expected: {%s}', name, table.concat(s, ','), table.concat(q, ',')) end N.copy_into(to, from) return to
  end
  Session.run = safe(function(self, inputs, names, ro) local s = live(self) return (go(s, feed(s, inputs), names, ro)) end)
  Session.run_into = safe(function(self, inputs, outputs, ro)                                      -- the tensors given by name are filled, every other output is a new one, as from run()
    local s = live(self) table_arg(outputs, 3) for _, x in ipairs(s.output) do local t = outputs[x.name] if t ~= nil and N.kind(t) ~= 1 and not is(t, Str) then fail('output `%s` must be an onnxruntime.tensor', x.name) end end
    local out = go(s, feed(s, inputs), nil, ro) for i, x in ipairs(s.output) do local t = outputs[x.name] if t ~= nil then out[i] = store(t, out[i], x.name) out[x.name] = out[i] end end return out
  end)
  Session.create_io_binding = safe(function(self) local s = live(self) return new(BINDING, { s = s, i = {}, o = {}, r = {} }) end)
  Session.run_with_iobinding = safe(function(self, b, ro)
    local s, x = live(self), mine(b, BINDING) and hidden[b] or arg(2, 'onnxruntime.io_binding expected, got ' .. got(b)) if x.dead or not x.s.h then arg(2, 'the onnxruntime.io_binding has been destroyed') end if x.s ~= s then fail('binding thuộc session khác') end local names = {} for i, o in ipairs(x.o) do names[i] = o[1] end if #names == 0 then fail('At least one output should be requested.') end for _, n in ipairs(names) do if not s.output[n] then fail('Invalid output name: %s', n) end end
    local out = go(s, feed(s, x.i), names, ro, 3) for i, o in ipairs(x.o) do if o[2] then out[i] = store(o[2], out[i], o[1]) out[o[1]] = out[i] end end x.r = out return out
  end)
  Binding.bind_input = safe(function(self, name, v) local x = hidden[self] if type(name) ~= 'string' then arg(2, 'string expected, got ' .. got(name)) end if not known(v) or N.kind(v) == 0 then fail('inputs must contain only onnxruntime values') end if not (x.s.input[name] or x.s.overridable_initializer[name]) then fail('Failed to find input name in the mapping: %s', tostring(name)) end x.i[name] = v return true end)
  Binding.bind_output = safe(function(self, name, spec)                                          -- mode = "device": kết quả vẫn nằm ở bộ nhớ chung, CPU đọc được
    local x = hidden[self] if type(name) ~= 'string' then arg(2, 'string expected, got ' .. got(name)) end local t, made
    if is_tensor(spec) or is(spec, Str) then t = spec elseif type(spec) == 'table' then
      if spec.shape ~= nil and spec.type ~= nil then local e t, e = O.tensor(spec.type, spec.shape) if not t then fail('%s', e) end made = t elseif spec.mode ~= 'device' then fail('output spec table must be {mode="device"} or {type=..., shape={...}}') end
    elseif spec ~= nil then arg(3, 'onnxruntime.tensor expected, got ' .. got(spec)) end
    for _, o in ipairs(x.o) do if o[1] == name then o[2] = t return made or true end end x.o[#x.o + 1] = { name, t } return made or true               -- a tensor made here is handed over
  end)
  function Binding:clear_inputs() hidden[self].i = {} return true end function Binding:clear_outputs() hidden[self].o, hidden[self].r = {}, {} return true end
  function Binding:synchronize_inputs() return true end function Binding:synchronize_outputs() return true end
  function Binding:get_outputs() local r = {} for k, v in pairs(hidden[self].r) do r[k] = v end return r end
  -- Every method checks its object; release() and close() may be repeated (observed on the newest original, 25 Dec 2026). A binding ends with its session.
  local ALIVE = { [RUN] = function(o) return not hidden[o].dead end, [SESSION] = function(o) return hidden[o].h ~= nil end, [BINDING] = function(o) local x = hidden[o] return not x.dead and x.s.h ~= nil end }
  for c, mt in pairs { [RunOptions] = RUN, [Session] = SESSION, [Binding] = BINDING } do
    local name = mt.__name local function wrong(v) return name .. ' expected, got ' .. got(v) end local alive, text = ALIVE[mt], mt.__tostring
    sealed(c, mt, alive, wrong, 'the ' .. name .. ' has been destroyed')
    mt.__tostring = function(o) if not alive(o) then error(("bad argument #1 to '?' (the %s has been destroyed)"):format(name), 0) end return text(o) end
    local function own(self) if not mine(self, mt) then arg(1, wrong(self)) end return hidden[self] end
    c.release = guard(function(self) local s = own(self) if mt == SESSION then if s.h then R.close(s.h) s.h = nil end else s.dead = true end return true end)
    c.is_released = guard(function(self) own(self) return not alive(self) end)
  end
  Session.close, Session.is_closed = Session.release, Session.is_released
  return O
end
return onnx
