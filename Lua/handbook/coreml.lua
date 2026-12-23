-- coreml.* và phần tensor của onnxruntime.* theo handbook công khai (https://xxtouch.app/docs/handbook/, đọc 2026-12-22). Mã tự viết theo mô tả hàm;
-- điểm tài liệu không nói rõ ghi UNVERIFIED và liệt kê ở docs/COREML.md. N = hàm C (iOS/TensorCore.h, iOS/ModelBridge.h), E = thư viện của engine.
local N, E = ...
local json, msleep = E.json, E.msleep
local function fail(fmt, ...) error(select('#', ...) > 0 and fmt:format(...) or fmt, 0) end
local function finish(ok, ...) if ok then return ... end return nil, (tostring((...)):gsub('^coreml%.lua:%d+: ', '')) end
local function safe(f) return function(...) return finish(pcall(f, ...)) end end              -- như tài liệu: lỗi trả nil + lý do
local function options(o, i) if o == nil then return {} end if type(o) ~= 'table' then fail('đối số %d phải là bảng tuỳ chọn', i or 2) end return o end
local function number(o, k, d) local v = o[k] if v == nil then return d end v = tonumber(v) if not v then fail('tuỳ chọn %s phải là số', k) end return v end
local function integer(v, what) local n = math.tointeger(tonumber(v)) if not n then fail('%s phải là số nguyên', what) end return n end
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
-- Nhận tensor, bảng lồng hoặc bảng phẳng kèm số cột.
local function as_tensor(v, columns, ort)
  if is_tensor(v) then return v end
  if type(v) ~= 'table' then fail('cần tensor hoặc bảng số, nhận %s', type(v)) end
  if columns and type(v[1]) ~= 'table' and #v > columns and #v % columns == 0 then return N.from(v, { #v // columns, columns }, 'float32', ort) end
  return tensor_from(v, nil, nil, ort)
end
local function numbers(v) if v == nil then return nil end if is_tensor(v) then return N.table(v) end if type(v) ~= 'table' then fail('cần tensor hoặc bảng số') end return v end
-- Ma trận [N, w]: chấp nhận một hàng [w].
local function rows_of(v, w, what, ort)
  local t = as_tensor(v, w, ort) local s = shape_of(t)
  if #s == 1 then t = N.unsqueeze(t, 1) s = shape_of(t) end
  if #s ~= 2 or (w and s[2] ~= w) then fail('%s phải là [N, %s]', what, w or 'K') end
  return t, s
end
local function map_rows(t, fn)                                                                 -- tính lại từng hàng của chiều cuối bằng Lua (số khung đã nhỏ)
  local dtype, _, s = N.info(t) local v, w = N.table(t), s[#s]
  for i = 0, #v - w, w do fn(v, i) end
  return N.from(v, s, (dtype:find('float') or dtype == 'double') and dtype or 'float32', N.kind(t) == 1)
end
local function need(w, n, what) if w[#w] < n then fail('%s: chiều cuối phải có ít nhất %d cột', what, n) end end
local function xywh_to_xyxy(b) b = as_tensor(b, 4) need(shape_of(b), 4, 'xywh_to_xyxy') return map_rows(b, function(v, i) local x, y, w, h = v[i + 1], v[i + 2], v[i + 3], v[i + 4] v[i + 1], v[i + 2], v[i + 3], v[i + 4] = x - w / 2, y - h / 2, x + w / 2, y + h / 2 end) end
local function xyxy_to_xywh(b) b = as_tensor(b, 4) need(shape_of(b), 4, 'xyxy_to_xywh') return map_rows(b, function(v, i) local a, y, c, d = v[i + 1], v[i + 2], v[i + 3], v[i + 4] v[i + 1], v[i + 2], v[i + 3], v[i + 4] = (a + c) / 2, (y + d) / 2, c - a, d - y end) end

-- ---------- ảnh <-> tensor ----------
local LAYOUT = { nchw = { true, true }, nhwc = { false, true }, chw = { true, false }, hwc = { false, false } }                                  -- { kênh trước, có chiều batch }
local ORDER = { rgb = '', bgr = 'bgr', gray = 'gray', grey = 'gray', grayscale = 'gray' }
local ALPHA = { ignore = 0, white = 1, black = 2, premultiply = 3 }
local function choose(o, k, set, d) local v = o[k] if v == nil then v = d end local r = set[type(v) == 'string' and v:lower() or v] if r == nil then fail('tuỳ chọn %s không hợp lệ: %s', k, tostring(v)) end return r, v end
local function color(v) if v == nil then return { 0, 0, 0 } elseif type(v) == 'table' then return v end v = integer(v, 'pad_color') return { v >> 16 & 255, v >> 8 & 255, v & 255 } end
local function is_image(v) return type(v) == 'userdata' and not is_tensor(v) and E.is_image(v) end
-- A matrix of image.cv in place of a picture: blue, green, red there; amounts that are no bytes are cut to bytes.
local function picture(v)
  if type(v) ~= 'userdata' or is_image(v) or is_tensor(v) then return v end local cv = require 'image.cv' if not cv.is(v) then return v end
  return (v:depth() == 'uint8' and v or v:convert_to('uint8')):to_image()
end
local function image_tensor(img, o, ort)
  o = options(o)
  if not is_image(img) then fail('đối số 1 phải là ảnh') end
  local sw, sh = img:size() local c = o.crop or {}
  local x, y, w, h = c.x or c[1] or 0, c.y or c[2] or 0, c.width or c.w or c[3], c.height or c.h or c[4] w, h = w or sw - x, h or sh - y
  local W, H = integer(o.width or sw, 'width'), integer(o.height or sh, 'height')                      -- a region without a size of its own is drawn as large as the whole picture
  local mode = o.resize_mode or 'stretch' local corner = o.letterbox_mode or 'center'
  if mode == 'top_left_letterbox' then mode, corner = 'letterbox', 'top_left' end
  if corner == 'topleft' then corner = 'top_left' end
  local rw, rh, ox, oy, ratio = W, H, 0, 0, nil
  if w < 1 or h < 1 or W < 1 or H < 1 then fail('kích thước phải >= 1') end
  if mode == 'letterbox' or mode == 'center_crop' then
    ratio = (mode == 'letterbox' and math.min or math.max)(W / w, H / h)
    rw, rh = math.max(1, round(w * ratio)), math.max(1, round(h * ratio))
    if mode == 'center_crop' then rw, rh = math.max(rw, W), math.max(rh, H) else rw, rh = math.min(rw, W), math.min(rh, H) end
    if mode == 'center_crop' or corner ~= 'top_left' then ox, oy = (W - rw) // 2, (H - rh) // 2 end
  elseif mode ~= 'stretch' then fail('resize_mode không hợp lệ: %s', tostring(mode)) end
  local place, layout = choose(o, 'layout', LAYOUT, 'nchw') local chw, with_batch = place[1], place[2] local order, oname = choose(o, 'channel_order', ORDER, 'rgb')
  local fw, fh = rw, rh if mode == 'center_crop' then fw, fh = w * ratio, h * ratio end                -- scaled by the ratio itself, placed by whole pixels
  local t = N.from_image(img, { cx = x, cy = y, cw = w, ch = h, rw = fw, rh = fh, ox = ox, oy = oy, w = W, h = H, nearest = o.interpolation == 'nearest', alpha = choose(o, 'alpha_mode', ALPHA, 'ignore'),
    chw = chw, bgr = order == 'bgr', gray = order == 'gray', pad = color(o.pad_color), scale = number(o, 'scale', 1), mean = o.mean, std = o.std }, o.data_type or o.type, ort)
  if o.interpolation ~= nil and o.interpolation ~= 'nearest' and o.interpolation ~= 'bilinear' then fail('interpolation không hợp lệ: %s', tostring(o.interpolation)) end
  if with_batch or o.add_batch then t = N.unsqueeze(t, 1) end
  local sx, sy = fw / w, fh / h
  return t, { src_width = sw, src_height = sh, crop_x = x, crop_y = y, crop_width = w, crop_height = h, dst_width = W, dst_height = H, resized_width = rw, resized_height = rh, scale_x = sx, scale_y = sy, ratio = ratio or math.min(sx, sy),
    offset_x = ox, offset_y = oy, pad_left = math.max(ox, 0), pad_top = math.max(oy, 0), pad_right = math.max(W - rw - ox, 0), pad_bottom = math.max(H - rh - oy, 0), resize_mode = mode, letterbox_mode = mode == 'letterbox' and corner or 'stretch', layout = layout, channel_order = oname }
end
local function batch(list) return N.concat(list, 1, #shape_of(list[1]) < 4) end                -- đã có chiều batch thì nối, chưa có thì xếp chồng
local function images_tensor(images, o, ort)
  if type(images) ~= 'table' or #images == 0 then fail('đối số 1 phải là mảng ảnh khác rỗng') end
  local list, metas = {}, {} for i = 1, #images do list[i], metas[i] = image_tensor(images[i], o, ort) end
  return batch(list), metas
end
local function tensor_image(t, o)
  o = options(o) if not is_tensor(t) then fail('đối số 1 phải là tensor') end
  local s = shape_of(t)
  if #s == 4 then t = N.select(t, 1, o.batch_index or 1) s = shape_of(t) elseif #s == 2 then t, s = N.unsqueeze(t, 1), { 1, s[1], s[2] } if o.layout then o = setmetatable({ layout = 'chw' }, { __index = o }) end end
  if #s ~= 3 then fail('chỉ nhận tensor 2, 3 hoặc 4 chiều') end
  local chw if o.layout then chw = (choose(o, 'layout', LAYOUT))[1] else chw = s[1] == 1 or s[1] == 3 end
  local range = o.value_range if range ~= nil and range ~= '0_1' and range ~= '0_255' then fail('value_range phải là "0_255" hoặc "0_1"') end
  return N.to_image(t, { chw = chw, bgr = choose(o, 'channel_order', ORDER, 'rgb') == 'bgr', scale = number(o, 'scale', 1), mean = o.mean, std = o.std, unit = range == '0_1', clamp = o.clamp ~= false })
end
local function points4(q)
  if type(q) ~= 'table' then fail('quad phải là bảng bốn điểm') end q = q.points or q
  if #q ~= 4 then fail('quad phải có 4 điểm') end
  local v = {} for i, p in ipairs(q) do v[2 * i - 1], v[2 * i] = tonumber(p.x or p[1]), tonumber(p.y or p[2]) if not v[2 * i - 1] or not v[2 * i] then fail('điểm %d của quad không hợp lệ', i) end end
  return v
end
local function quad_tensor(img, q, o, ort)                                                      -- image.cv của engine dùng chính đối tượng ảnh làm "mat"
  o = options(o, 3) if not is_image(img) then fail('đối số 1 phải là ảnh') end
  local v = points4(q)
  local function len(a, b) return math.sqrt((v[2 * a - 1] - v[2 * b - 1]) ^ 2 + (v[2 * a] - v[2 * b]) ^ 2) end
  local function size(k, d) return math.max(1, integer(type(q) == 'table' and q[k] or o[k] or d, k)) end
  local border = o.border_type or 'constant' if border ~= 'constant' and border ~= 'replicate' then fail('border_type phải là "constant" hoặc "replicate"') end
  local w, h = size('content_width', o.width or round(math.max(len(1, 2), len(4, 3)))), size('content_height', o.height or round(math.max(len(1, 4), len(2, 3))))
  local flat = N.quad(img, w, h, border == 'replicate', table.unpack(v))
  local t = image_tensor(flat, o, ort) flat:destroy() return t
end
local function quads_tensor(img, qs, o, ort)
  if type(qs) ~= 'table' or #qs == 0 then fail('đối số 2 phải là mảng quad khác rỗng') end
  local list = {} for i = 1, #qs do list[i] = quad_tensor(img, qs[i], o, ort) end return batch(list)
end

-- ---------- khung, điểm ----------
local function nms(boxes, scores, o, rotated)
  o = options(o, 3) local ort = N.kind(boxes) == 1 local b, s = rows_of(boxes, rotated and 5 or 4, 'boxes', ort) local n = s[1]
  if not rotated and (o.box_format == 'xywh' or o.box_format == 'cxcywh') then b = xywh_to_xyxy(b) end
  local sc, class = as_tensor(scores, nil, ort), nil local ss = shape_of(sc)
  if #ss == 2 and ss[2] == 1 then sc = N.squeeze(sc, 2) elseif #ss == 2 and not rotated then class, sc = N.reduce('argmax', sc, 2), N.reduce('max', sc, 2) elseif #ss ~= 1 then fail('scores phải là [N]%s', rotated and ' hoặc [N, 1]' or ' hoặc [N, C]') end
  if o.class_ids then class = as_tensor(o.class_ids, nil, ort) end
  if o.class_aware == false then class = nil end
  if o.class_aware and not class and n > 0 then fail('class_aware cần class_ids') end
  return N.nms(b, sc, class, number(o, 'iou_threshold', 0.45), o.score_threshold and number(o, 'score_threshold'), o.top_k and integer(o.top_k, 'top_k'))
end
local function box_points(b)
  local v = numbers(b) if type(v[1]) == 'table' then local f = {} for _, r in ipairs(v) do for i = 1, 5 do f[#f + 1] = r[i] end end v = f end
  if #v == 0 or #v % 5 ~= 0 then fail('rotated_boxes phải là [5] hoặc [N, 5]') end
  local out = {} for i = 0, #v - 5, 5 do local p, r = { N.corners(v[i + 1], v[i + 2], v[i + 3], v[i + 4], v[i + 5]) }, {} for k = 1, 4 do r[k] = { x = p[2 * k - 1], y = p[2 * k] } end out[#out + 1] = r end
  return #out == 1 and out[1] or out
end
local function rotated_iou(a, b) a, b = numbers(a), numbers(b) if #a ~= 5 or #b ~= 5 then fail('rotated_iou: mỗi khung là 5 số (cx, cy, w, h, góc)') end return N.rect_iou(a[1], a[2], a[3], a[4], a[5], b[1], b[2], b[3], b[4], b[5]) end
-- Toạ độ của mô hình -> toạ độ ảnh gốc, ngược với bước tạo tensor: x = (x' - offset) / scale + crop.
local function back(m) m = options(m) local sx, sy = number(m, 'scale_x', number(m, 'ratio', 1)), number(m, 'scale_y', number(m, 'ratio', 1)) if sx == 0 or sy == 0 then fail('scale_x, scale_y phải khác 0') end
  return 1 / sx, 1 / sy, number(m, 'crop_x', 0) - (m.offset_x or m.pad_left or 0) / sx, number(m, 'crop_y', 0) - (m.offset_y or m.pad_top or 0) / sy end
local INF = math.huge
local function columns(t, step, x, y)                                                          -- áp hệ số x, y cho từng nhóm step cột
  local s = shape_of(t) local w, k = s[#s], {} if w % step ~= 0 or w < 2 then fail('chiều cuối (%d) không chia hết cho %d', w, step) end
  for c = 0, w - 1 do local r = c % step local q = r == 0 and x or r == 1 and y or { 1, 0, -INF, INF } for i = 1, 4 do k[4 * c + i] = q[i] end end
  return N.affine(t, k)
end
local function scale_boxes(b, m) local kx, ky, ax, ay = back(m) return columns(as_tensor(b, 4), 2, { kx, ax, -INF, INF }, { ky, ay, -INF, INF }) end
local function clip_boxes(b, w, h) w, h = tonumber(w), tonumber(h) if not w or not h then fail('clip_boxes: thiếu kích thước') end return columns(as_tensor(b, 4), 2, { 1, 0, 0, w }, { 1, 0, 0, h }) end
local function step_of(t, o, keypoint) o = options(o, 3) local d = first(o, 'keypoint_dim', 'point_dim') if d then return integer(d, 'point_dim') end local s = shape_of(t) local w = s[#s] if w <= 3 then return w end return keypoint and w % 3 == 0 and 3 or 2 end
local function scale_points(p, m, o, keypoint) p = as_tensor(p) local kx, ky, ax, ay = back(m) return columns(p, step_of(p, o, keypoint), { kx, ax, -INF, INF }, { ky, ay, -INF, INF }) end
local function clip_keypoints(p, w, h, o) p = as_tensor(p) w, h = tonumber(w), tonumber(h) if not w or not h then fail('clip_keypoints: thiếu kích thước') end return columns(p, step_of(p, o, true), { 1, 0, 0, w }, { 1, 0, 0, h }) end
local function reshape_keypoints(p, count, dim)
  p = as_tensor(p) if type(count) == 'table' then count, dim = nil, count end
  local o = type(dim) == 'table' and dim or {} if type(dim) ~= 'table' and dim ~= nil then o = { keypoint_dim = dim } end
  count, dim = count or first(o, 'keypoint_count', 'point_count'), first(o, 'keypoint_dim', 'point_dim')
  local s = shape_of(p) local n, total = #s == 1 and 1 or s[1], 1 for i = #s == 1 and 1 or 2, #s do total = total * s[i] end
  if #s == 3 and not count and not dim then return p end
  if not dim then dim = count and total // integer(count, 'keypoint_count') or total % 3 == 0 and 3 or 2 end
  dim = integer(dim, 'keypoint_dim') count = count and integer(count, 'keypoint_count') or total // dim
  if count * dim ~= total then fail('%d giá trị không chia thành %d điểm x %d', total, count, dim) end
  return N.reshape(select(5, N.info(p)) and p or N.cast(p), { n, count, dim })
end

-- ---------- bản ghi ----------
local function chosen(keep, n) keep = numbers(keep) local i, last = 0, keep and #keep or n return function() i = i + 1 if i > last then return end local r = keep and math.tointeger(keep[i]) or i if r < 1 or r > n then fail('keep_indices ngoài 1..%d', n) end return r end end
local function records_from_boxes(boxes, scores, classes, keep, names)
  local b, s = rows_of(boxes, 4, 'boxes') local v, sc, cl, out = N.table(b), numbers(scores) or {}, numbers(classes) or {}, {}
  for r in chosen(keep, s[1]) do
    local x1, y1, x2, y2 = table.unpack(v, 4 * r - 3, 4 * r) local id = cl[r] and (math.tointeger(cl[r]) or cl[r])
    out[#out + 1] = { box = { x1, y1, x2, y2 }, score = sc[r], class_id = id, name = names and names[id], row_index = r, x1 = x1, y1 = y1, x2 = x2, y2 = y2, width = x2 - x1, height = y2 - y1, cx = (x1 + x2) / 2, cy = (y1 + y2) / 2 }
  end
  return out
end
local function obb_records(rows, scores, classes, angles, keep, o)
  o = options(o, 6) local t, s = rows_of(rows, nil, 'rows') local v, w, sc, cl, an, out = N.table(t), s[2], numbers(scores) or {}, numbers(classes) or {}, numbers(angles), {}
  local ix, iy, iw, ih = o.x_index or 1, o.y_index or 2, o.width_index or 3, o.height_index or 4
  if math.max(ix, iy, iw, ih) > w or (not an and w < 5) then fail('rows thiếu cột') end
  for r in chosen(keep, s[1]) do
    local p = (r - 1) * w local cx, cy, a, b, q = v[p + ix], v[p + iy], v[p + iw], v[p + ih], an and an[r] or v[p + 5] local id = cl[r] and (math.tointeger(cl[r]) or cl[r])
    out[#out + 1] = { cx = cx, cy = cy, width = a, height = b, angle = q, score = sc[r], class_id = id, name = o.names and o.names[id], row_index = r, points = box_points { cx, cy, a, b, q } }
  end
  return out
end
local function points_to_records(p, o)
  o = options(o) p = reshape_keypoints(p, first(o, 'point_count', 'keypoint_count'), first(o, 'point_dim', 'keypoint_dim')) local s, v, out = shape_of(p), N.table(p), {}
  for i = 0, s[1] - 1 do local one = {} for k = 0, s[2] - 1 do local q = (i * s[2] + k) * s[3] one[k + 1] = { x = v[q + 1], y = v[q + 2], score = s[3] > 2 and v[q + 3] or nil } end out[i + 1] = one end
  return out
end

-- ---------- giải mã đầu ra ----------
-- [K, N] hoặc [N, K] (có thể kèm batch 1) -> [N, K]. layout: "rows" = mỗi hàng một khung, "columns" = mỗi cột một khung; không ghi thì chiều ngắn là các trường.
local function matrix(t, o, fields)
  if not is_tensor(t) then fail('đầu ra phải là tensor') end
  local s = shape_of(t) if #s == 3 then if s[1] ~= 1 then fail('batch phải bằng 1') end t = N.select(t, 1, 1) s = shape_of(t) end
  if #s ~= 2 then fail('đầu ra phải là [N, K] hoặc [1, N, K]') end
  local columns_first = o.layout == 'columns' if o.layout == nil then if fields and s[1] ~= s[2] and (s[1] == fields or s[2] == fields) then columns_first = s[1] == fields else columns_first = s[1] < s[2] end elseif o.layout ~= 'rows' and o.layout ~= 'columns' then fail('layout phải là "rows" hoặc "columns"') end
  if columns_first then t = N.transpose(t) s = { s[2], s[1] } end
  return t, s
end
local function merged(schema, o) if type(schema) ~= 'table' then fail('schema phải là bảng') end if o == nil then return schema end return setmetatable({}, { __index = function(_, k) local v = options(o, 3)[k] if v == nil then v = schema[k] end return v end }) end
local function candidates(out, o, obb)
  local nc = o.num_classes and integer(o.num_classes, 'num_classes') local extra = obb and 1 or 0
  local t, s = matrix(out, o, nc and 4 + nc + extra + (o.has_objectness and 1 or 0)) local w = s[2]
  local objectness = o.has_objectness if objectness == nil then objectness = nc ~= nil and w == 5 + nc + extra end
  local base = objectness and 5 or 4 nc = nc or w - base - extra if nc < 1 then fail('đầu ra có %d cột, không đủ cho khung và lớp', w) end
  local boxes, scores, ids, picked, angles = N.candidates(t, { box = 0, score = objectness and 4 or -1, classes = base, count = nc, angle = obb and base + nc or -1, threshold = number(o, 'score_threshold', 0.25), sigmoid = o.apply_sigmoid and 1 or 0 })
  local format = o.box_format or 'cxcywh' if format ~= 'xyxy' and format ~= 'cxcywh' and format ~= 'xywh' then fail('box_format phải là "cxcywh" hoặc "xyxy"') end
  if not obb and format ~= 'xyxy' then boxes = xywh_to_xyxy(boxes) end
  local keep local set = { class_ids = ids, class_aware = o.class_aware ~= false, iou_threshold = o.iou_threshold, top_k = o.top_k }
  if obb then keep = nms(N.concat({ boxes, N.unsqueeze(angles, 2) }, 2), scores, set, true) else keep = nms(boxes, scores, set) end
  return { boxes = boxes, scores = scores, class_ids = ids, keep_indices = keep, selected_rows = picked, angles = angles }
end
local function each_batch(out, f) local s = is_tensor(out) and shape_of(out) or fail('đầu ra phải là tensor') if #s == 3 and s[1] > 1 then local r = {} for i = 1, s[1] do r[i] = f(N.select(out, 1, i)) end return r end return f(out) end
local function decode_yolo(out, o)
  o = options(o) return each_batch(out, function(one)
    local c = candidates(one, o, false) local b, m = c.boxes, o.meta or o.image_meta
    if m then b = scale_boxes(b, m) if m.src_width then b = clip_boxes(b, m.src_width, m.src_height) end end
    return records_from_boxes(b, c.scores, c.class_ids, c.keep_indices, o.names)
  end)
end
local function decode_yolo_obb(out, o)
  o = options(o) return each_batch(out, function(one)
    local c = candidates(one, o, true) local b, m, a = c.boxes, o.meta or o.image_meta, c.angles
    if m then local kx, ky, ax, ay = back(m) b = columns(b, 4, { kx, ax, -INF, INF }, { ky, ay, -INF, INF }) b = map_rows(b, function(v, i) v[i + 3], v[i + 4] = v[i + 3] * kx, v[i + 4] * ky end) end
    return obb_records(b, c.scores, c.class_ids, a, c.keep_indices, { names = o.names })
  end)
end
local function decode_dense(out, o)
  o = options(o) if type(o.strides) ~= 'table' or #o.strides == 0 then fail('strides phải là mảng số nguyên dương khác rỗng') end
  if not o.decode_width or not o.decode_height then fail('cần decode_width và decode_height') end
  if (o.box_encoding or 'grid_center_log_wh') ~= 'grid_center_log_wh' then fail('chỉ hỗ trợ box_encoding = "grid_center_log_wh"') end
  local W, H = integer(o.decode_width, 'decode_width'), integer(o.decode_height, 'decode_height')
  local grid = {} for _, st in ipairs(o.strides) do st = integer(st, 'strides') if st < 1 then fail('strides phải dương') end for y = 0, H // st - 1 do for x = 0, W // st - 1 do grid[#grid + 1] = { x, y, st } end end end
  return each_batch(out, function(one)
    local s = shape_of(one) if #s == 3 then one = N.select(one, 1, 1) s = shape_of(one) end if #s ~= 2 or s[1] ~= #grid then fail('đầu ra có %s hàng, lưới có %d ô', tostring(s[1]), #grid) end
    local bo = integer(o.box_offset or 0, 'box_offset') local so, co = integer(o.score_offset or bo + 4, 'score_offset'), nil co = integer(o.class_offset or so + 1, 'class_offset')
    local b, sc, ids, picked = N.candidates(one, { box = bo, score = so, classes = co, count = o.num_classes and integer(o.num_classes, 'num_classes') or s[2] - co, threshold = number(o, 'score_threshold', 0) })
    local rows, i = N.table(picked), 0
    b = map_rows(b, function(v, p) i = i + 1 local g = grid[rows[i]] local cx, cy, w, h = (v[p + 1] + g[1]) * g[3], (v[p + 2] + g[2]) * g[3], math.exp(v[p + 3]) * g[3], math.exp(v[p + 4]) * g[3] v[p + 1], v[p + 2], v[p + 3], v[p + 4] = cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2 end)
    return { boxes = b, scores = sc, labels = ids }
  end)
end
local TASKS = { detect = decode_yolo, detection = decode_yolo, obb = decode_yolo_obb }
local Decoder = {} Decoder.__index = Decoder
local function create_decoder(schema)
  if type(schema) ~= 'table' then fail('schema phải là bảng') end local task = schema.task or 'detect'
  local copy = {} for k, v in pairs(schema) do copy[k] = v end copy.task = task
  if task == 'classify' or task == 'classification' then
    return setmetatable({ _s = copy, _f = function(out, o) local s = shape_of(out) if #s == 2 then out = N.select(out, 1, 1) end if o.apply_softmax then out = N.soft('softmax', out) end
      local v, i = N.sort(out, 1, true, o.top_k and integer(o.top_k, 'top_k') or 5) v, i = N.table(v), N.table(i) local r = {} for k = 1, #v do r[k] = { class_id = i[k], score = v[k], name = o.names and o.names[i[k]] } end return r end }, Decoder)
  end
  if not TASKS[task] then fail('task không hỗ trợ: %s', tostring(task)) end
  return setmetatable({ _s = copy, _f = TASKS[task] }, Decoder)
end
Decoder.decode = safe(function(self, out, o) return self._f(out, merged(self._s, o)) end)
function Decoder:task() return self._s.task end
function Decoder:schema() local c = {} for k, v in pairs(self._s) do c[k] = v end return c end

-- ---------- mặt nạ ----------
local function mask_of(m) if is_tensor(m) then local s = shape_of(m) if #s ~= 2 then fail('mặt nạ phải là [H, W]') end return N.masks(m, 0.5)[1] end return m end
local function mask_list(m) if is_tensor(m) then return N.masks(m, 0.5) end if type(m) ~= 'table' then fail('cần danh sách mặt nạ') end return m.bits and { m } or m end
local function crop_masks(m, boxes) m = mask_list(m) local b, s = rows_of(boxes, 4, 'boxes') if s[1] ~= #m then fail('%d mặt nạ nhưng có %d khung', #m, s[1]) end local v, out = N.table(b), {} for i, one in ipairs(m) do out[i] = N.mask_crop(one, table.unpack(v, 4 * i - 3, 4 * i)) end return out end
local function resize_masks(m, w, h, o) o = options(o, 4) if o.interpolation and o.interpolation ~= 'nearest' then fail('chỉ hỗ trợ interpolation = "nearest"') end local out = {} for i, one in ipairs(mask_list(m)) do out[i] = N.mask_resize(one, integer(w, 'width'), integer(h, 'height')) end return out end
local function mask_iou(a, b, o)
  o = options(o, 3) a, b = mask_of(a), mask_of(b)
  local w, h = o.width, o.height if (w ~= nil) ~= (h ~= nil) then fail('cần cả width và height') end if not w and o.compare_size then w, h = a.width, a.height end
  if w then a, b = N.mask_resize(a, integer(w, 'width'), integer(h, 'height')), N.mask_resize(b, integer(w, 'width'), integer(h, 'height')) end
  return N.mask_iou(a, b)
end
local function proto_masks(proto, coeffs, boxes, W, H, o)
  o = options(o, 6) local s = shape_of(proto) if #s == 4 then if s[1] ~= 1 then fail('proto: batch phải bằng 1') end proto = N.select(proto, 1, 1) s = shape_of(proto) end if #s ~= 3 then fail('proto phải là [C, h, w]') end
  W, H = integer(W, 'image_width'), integer(H, 'image_height') local sx, sy, px, py = s[3] / W, s[2] / H, 0, 0 local m = o.meta or o.image_meta
  if m then local kx, ky = s[3] / m.dst_width, s[2] / m.dst_height sx, sy = m.scale_x * kx, m.scale_y * ky px, py = ((m.offset_x or m.pad_left or 0) - (m.crop_x or 0) * m.scale_x) * kx, ((m.offset_y or m.pad_top or 0) - (m.crop_y or 0) * m.scale_y) * ky end
  return N.proto(proto, rows_of(coeffs, s[1], 'coeffs'), rows_of(boxes, 4, 'boxes'), W, H, number(o, 'threshold', 0.5), sx, sy, px, py)
end
local function db_postprocess(map, o)
  o = options(o) if not is_tensor(map) then map = as_tensor(map) end local s = shape_of(map)
  if #s == 4 and s[1] > 1 then local out = {} for i = 1, s[1] do out[i] = db_postprocess(N.select(map, 1, i), o) end return out end
  if #s == 4 then map = N.select(map, 1, 1) s = shape_of(map) end if #s == 3 then map = N.select(map, 1, 1) s = shape_of(map) end if #s ~= 2 then fail('score_map phải là [H, W], [C, H, W] hoặc [N, C, H, W]') end
  local m, h, w = o.meta or o.image_meta, s[1], s[2] local kx, ky, ax, ay, W, Hh = 1, 1, 0, 0, w, h
  if m then local x, y, bx, by = back(m) local ux, uy = (m.dst_width or w) / w, (m.dst_height or h) / h kx, ky, ax, ay, W, Hh = x * ux, y * uy, bx, by, m.src_width or INF, m.src_height or INF end
  local out = {}
  for i, r in ipairs(N.db(map, number(o, 'threshold', number(o, 'thresh', 0.3)), number(o, 'box_threshold', number(o, 'box_thresh', 0.6)), number(o, 'unclip_ratio', 1.5), integer(o.max_candidates or 1000, 'max_candidates'), number(o, 'min_size', 3))) do
    local p, x1, y1, x2, y2 = {}, INF, INF, -INF, -INF
    for k = 1, 4 do local x, y = math.min(math.max(r[2 * k] * kx + ax, 0), W), math.min(math.max(r[2 * k + 1] * ky + ay, 0), Hh) p[k] = { x = x, y = y } x1, y1, x2, y2 = math.min(x1, x), math.min(y1, y), math.max(x2, x), math.max(y2, y) end
    out[i] = { score = r[1], points = p, box = { x1, y1, x2, y2, x1 = x1, y1 = y1, x2 = x2, y2 = y2 } }
  end
  return out
end

-- ---------- theo dõi đối tượng: ghép theo IoU, dự đoán vị trí bằng vận tốc của lần trước ----------
local Tracker = {} Tracker.__index = Tracker
local function track_box(d) local b = d.box or d if b.x1 or d.x1 then b = d.x1 and d or b return { b.x1, b.y1, b.x2, b.y2 } end if d.x and d.w then return { d.x, d.y, d.x + d.w, d.y + d.h } end if #b == 4 then return { b[1], b[2], b[3], b[4] } end fail('detection thiếu box') end
local function iou(a, b) local x, y = math.min(a[3], b[3]) - math.max(a[1], b[1]), math.min(a[4], b[4]) - math.max(a[2], b[2]) local i = x > 0 and y > 0 and x * y or 0 local u = (a[3] - a[1]) * (a[4] - a[2]) + (b[3] - b[1]) * (b[4] - b[2]) - i return u > 0 and i / u or 0 end
local function tracker(o) o = options(o, 1) return setmetatable({ _o = { iou = number(o, 'iou_threshold', 0.3), age = number(o, 'max_age', 30), hits = number(o, 'min_hits', 1) }, _t = {}, _id = 0, _n = 0 }, Tracker) end
Tracker.update = safe(function(self, list, time)
  if not self._t then fail('tracker đã đóng') end if type(list) ~= 'table' then fail('detections phải là mảng') end
  self._n = self._n + 1 local pairs_, boxes = {}, {}
  for i, d in ipairs(list) do boxes[i] = track_box(d) end
  for _, t in ipairs(self._t) do t.guess = {} for k = 1, 4 do t.guess[k] = t.box[k] + (t.move and t.move[k] or 0) * (self._n - t.seen) end
    for i, b in ipairs(boxes) do if t.class_id == list[i].class_id then local v = iou(t.guess, b) if v >= self._o.iou and v > 0 then pairs_[#pairs_ + 1] = { v, t, i } end end end end
  table.sort(pairs_, function(a, b) if a[1] ~= b[1] then return a[1] > b[1] end if a[2].id ~= b[2].id then return a[2].id < b[2].id end return a[3] < b[3] end)
  local used, out = {}, {}
  for _, p in ipairs(pairs_) do local t, i = p[2], p[3] if t.seen ~= self._n and not used[i] then used[i] = true local gap = self._n - t.seen t.move = {} for k = 1, 4 do t.move[k] = (boxes[i][k] - t.box[k]) / gap end t.box, t.seen, t.hits, t.det, t.time = boxes[i], self._n, t.hits + 1, list[i], time end end
  for i, d in ipairs(list) do if not used[i] then self._id = self._id + 1 self._t[#self._t + 1] = { id = self._id, box = boxes[i], seen = self._n, hits = 1, det = d, class_id = d.class_id, time = time } end end
  for i = #self._t, 1, -1 do if self._n - self._t[i].seen > self._o.age then table.remove(self._t, i) end end
  for _, t in ipairs(self._t) do if t.seen == self._n and t.hits >= self._o.hits then local r = {} for k, v in pairs(t.det) do r[k] = v end r.track_id, r.hits = t.id, t.hits out[#out + 1] = r end end
  return out
end)
function Tracker:reset() if self._t then self._t, self._id, self._n = {}, 0, 0 end return true end
function Tracker:state() local out = {} for i, t in ipairs(self._t or {}) do out[i] = { track_id = t.id, box = { table.unpack(t.box) }, hits = t.hits, age = self._n - t.seen, class_id = t.class_id, timestamp = t.time } end return out end
function Tracker:close() self._t = nil return true end

-- ---------- chuỗi ----------
local function ctc(logits, o)
  o = options(o) local t = as_tensor(logits) local s = shape_of(t)
  if #s == 3 then local out = {} for i = 1, s[1] do out[i] = ctc(N.select(t, 1, i), o) end return out end if #s ~= 2 then fail('logits phải là [T, C] hoặc [N, T, C]') end
  local blank = integer(o.blank_index or 1, 'blank_index') local set = o.charset if type(set) == 'string' then set = split(set) end
  local prob = o.apply_softmax or o.return_probabilities if o.apply_softmax then t = N.soft('softmax', t, 2) end
  local best, score, last = N.table(N.reduce('argmax', t, 2)), prob and N.table(N.reduce('max', t, 2)), nil
  local ids, text, ps, sum, product = {}, {}, {}, 0, 1
  for i, c in ipairs(best) do
    if c ~= blank and (o.merge_repeated == false or c ~= last) then ids[#ids + 1] = c if set then text[#text + 1] = set[blank >= 1 and c > blank and c - 1 or c] or '' end if prob then ps[#ps + 1] = score[i] sum, product = sum + score[i], product * score[i] end end
    last = c
  end
  return { indices = ids, text = set and table.concat(text) or nil, confidence = prob and (#ids > 0 and sum / #ids or 0) or nil, probabilities = o.return_probabilities and ps or nil, probability_confidence = o.return_probabilities and (#ids > 0 and product or 0) or nil }
end
local function sample(logits, o)
  o = options(o) local t = as_tensor(logits) local s = shape_of(t) local temperature = number(o, 'temperature', 1) if temperature < 0 then fail('temperature phải >= 0') end
  local state = o.seed and (integer(o.seed, 'seed') * 0x9E3779B97F4A7C15 ~ 0x2545F4914F6CDD1D) if state == 0 then state = 1 end
  local function rnd() if not state then return math.random() end state = state ~ (state << 13) state = state ~ (state >> 7) state = state ~ (state << 17) return (state >> 11) / (1 << 53) end        -- có seed: dãy riêng, không đụng math.random của script
  local function pick(v)
    if o.argmax or temperature == 0 then return math.tointeger(N.reduce('argmax', v)) end
    local p, ix = N.sort(N.soft('softmax', N.binary('div', v, temperature)), 1, true, o.top_k and math.max(1, integer(o.top_k, 'top_k'))) p, ix = N.table(p), N.table(ix)
    local n, total = #p, 0 if o.min_p then local low = number(o, 'min_p') * p[1] while n > 1 and p[n] < low do n = n - 1 end end
    if o.top_p then local sum, lim = 0, number(o, 'top_p') for i = 1, n do sum = sum + p[i] if sum >= lim then n = i break end end end
    for i = 1, n do total = total + p[i] end local r = rnd() * total for i = 1, n do r = r - p[i] if r < 0 then return ix[i] end end return ix[n]
  end
  if #s == 1 then return pick(t) end if #s ~= 2 then fail('logits phải là [C] hoặc [N, C]') end
  local out = {} for i = 1, s[1] do out[i] = pick(N.select(t, 1, i)) end return N.from(out, { s[1] }, N.kind(t) == 1 and 'int64' or 'int32', N.kind(t) == 1)
end

-- ---------- bảng hàm và phương thức chung ----------
local function build(ort)
  local M, T = {}, {}
  local function first_type(v) local ty = N.info(v) return ty end
  local fresh = ort and function(t) return N.cast(t) end or function(t) return t end           -- ONNX: hàm đổi hình trả tensor độc lập; CoreML: view dùng chung dữ liệu
  function T:shape() return shape_of(self) end
  T[ort and 'type' or 'data_type'] = first_type
  T[ort and 'size' or 'count'] = function(self) return (select(2, N.info(self))) end
  if ort then
    function T:rank() return #shape_of(self) end
    T.bytes, T.get = safe(N.bytes), safe(N.get)
    T.set = safe(function(self, ...) N.set(self, ...) return true end)
    T.fill = safe(function(self, v) N.copy_into(self, N.from(v, shape_of(self), first_type(self), true)) return self end)
    T.copy_from_bytes = safe(function(self, s) N.copy_into(self, N.from_bytes(first_type(self), shape_of(self), s, true)) return self end)
    T.to = safe(function(self, ty) return N.cast(self, ty) end)
  else
    function T:strides() local _, _, _, s = N.info(self) return s end
    T.astype = safe(function(self, ty) if ty == nil then fail('thiếu data_type') end return N.cast(self, ty) end)
  end
  T.to_table, T.clone = safe(N.table), safe(function(self) return N.cast(self) end)
  T.reshape = safe(function(self, s) return fresh(N.reshape(self, s)) end)
  T.transpose = safe(function(self, axes) if axes == nil and not ort then fail('transpose: thiếu axes') end return fresh(N.transpose(self, axes)) end)
  T.squeeze = safe(function(self, d) return fresh(N.squeeze(self, d)) end)
  T.unsqueeze = safe(function(self, d) return fresh(N.unsqueeze(self, d)) end)
  T.flatten = safe(function(self, a, b)
    local s = shape_of(self) a, b = integer(a or 1, 'start_dim'), integer(b or #s, 'end_dim') if a < 0 then a = a + #s + 1 end if b < 0 then b = b + #s + 1 end if a < 1 or b > #s or a > b then fail('flatten: trục ngoài 1..%d', #s) end
    local r, p = {}, 1 for i, n in ipairs(s) do if i >= a and i <= b then p = p * n if i == b then r[#r + 1] = p end else r[#r + 1] = n end end return fresh(N.reshape(self, r))
  end)
  T.slice, T.select = safe(N.slice), safe(N.select)
  T.gather, T.take = safe(N.index), safe(function(self, ix, d) return N.index(self, d or 1, ix) end)
  T.l2_norm, T.dot = safe(function(self) return math.sqrt(N.dot(self, self)) end), safe(N.dot)
  for _, op in ipairs { 'add', 'sub', 'mul', 'div' } do T[op] = safe(function(self, v) return N.binary(op, self, v) end) end
  T.scale = safe(function(self, k) if type(k) ~= 'number' then fail('scale: cần một số') end return N.binary('mul', self, k) end)
  T.clamp = safe(function(self, lo, hi) return N.unary('clamp', self, lo, hi) end)
  T.sigmoid, T.exp, T.matmul = safe(function(self) return N.unary('sigmoid', self) end), safe(function(self) return N.unary('exp', self) end), safe(N.matmul)
  for _, op in ipairs { 'sum', 'mean', 'max', 'min', 'argmax' } do T[op] = safe(function(self, d) return N.reduce(op, self, d) end) end
  for _, op in ipairs { 'softmax', 'normalize' } do T[op] = safe(function(self, d)                   -- without an axis: onnxruntime takes the last one, coreml the whole array (measured on the original)
    if ort or d ~= nil or #shape_of(self) < 2 then return N.soft(op, self, d) end return N.reshape(N.soft(op, N.reshape(self, { -1 }), 1), shape_of(self)) end) end
  T.topk = safe(function(self, k, d) local v, i = N.sort(self, d, true, integer(k, 'k')) return { values = v, indices = i } end)
  T.sort = safe(function(self, d, down) local v, i = N.sort(self, d, down) if ort then return { values = v, indices = i } end return v end)
  T.to_cv_mat = safe(function(self, o)                                                               -- matrix with the values as they are, colours turned to blue, green, red; [batch,] channels first unless the layout says otherwise
    o = options(o) local t, s = self, shape_of(self) if #s == 4 then t = N.select(t, 1, o.batch_index or 1) s = shape_of(t) elseif #s == 2 then s = { 1, s[1], s[2] } end if #s ~= 3 then fail('chỉ nhận tensor 2, 3 hoặc 4 chiều') end
    local chw = s[1] == 1 or s[1] == 3 or s[1] == 4 if o.layout then chw = (choose(o, 'layout', LAYOUT))[1] end local c, h, w = s[1], s[2], s[3] if not chw then h, w, c = s[1], s[2], s[3] end
    return require('image.cv')._of(h, w, c, N.table(t), chw, choose(o, 'channel_order', ORDER, 'rgb') ~= 'bgr') end)
  if not ort then
    T.clip_boxes, T.xywh_to_xyxy, T.xyxy_to_xywh, T.reshape_keypoints, T.clip_keypoints = safe(clip_boxes), safe(xywh_to_xyxy), safe(xyxy_to_xywh), safe(reshape_keypoints), safe(clip_keypoints)
    T.scale_points = safe(function(self, m, o) return scale_points(self, m, o, false) end)
  end
  if not ort then function T.is_text_tokenizer(v) return E.module.is_text_tokenizer(v) end end
  N.methods(ort, T)

  M.clamp, M.sigmoid, M.exp, M.matmul = T.clamp, T.sigmoid, T.exp, T.matmul
  M.where = safe(N.where)
  M.concat, M.stack = safe(function(list, d) return N.concat(list, d or 1, false) end), safe(function(list, d) return N.concat(list, d or 1, true) end)
  M.nms = safe(function(b, s, o) return nms(b, s, o, false) end) M.rotated_nms = safe(function(b, s, o) return nms(b, s, o, true) end)
  M.box_points, M.rotated_iou, M.xywh_to_xyxy, M.xyxy_to_xywh = safe(box_points), safe(rotated_iou), safe(xywh_to_xyxy), safe(xyxy_to_xywh)
  M.create_decoder, M.decode_yolo, M.decode_yolo_obb, M.decode_dense_detection = safe(create_decoder), safe(decode_yolo), safe(decode_yolo_obb), safe(decode_dense)
  M.decode_matrix_candidates = safe(function(out, schema, o) local m = merged(schema, o) return candidates(out, m, m.task == 'obb') end)
  M.records_from_boxes, M.obb_records_from_rows, M.points_to_records = safe(function(b, s, c, k) return records_from_boxes(b, s, c, k) end), safe(obb_records), safe(points_to_records)
  M.threshold_masks = safe(function(m, th) return N.masks(as_tensor(m), number({ threshold = th }, 'threshold', 0.5)) end)
  M.crop_masks_by_boxes, M.resize_masks, M.mask_iou, M.proto_masks, M.db_postprocess = safe(crop_masks), safe(resize_masks), safe(mask_iou), safe(proto_masks), safe(db_postprocess) M.project_masks = M.proto_masks
  M.mask_to_polygon = safe(function(m, o) o = options(o) return N.mask_polygon(mask_of(m), number(o, 'epsilon', number(o, 'approx_epsilon', 0))) end)
  M.tracker, M.reshape_keypoints, M.scale_boxes, M.clip_boxes, M.clip_keypoints = safe(tracker), safe(reshape_keypoints), safe(scale_boxes), safe(clip_boxes), safe(clip_keypoints)
  M.scale_points, M.scale_keypoints = safe(function(p, m, o) return scale_points(p, m, o, false) end), safe(function(p, m, o) return scale_points(p, m, o, true) end)
  M.ctc_greedy_decode, M.sample_logits = safe(ctc), safe(sample)
  M.tensor_from_image, M.tensor_from_images, M.image_from_tensor = safe(function(i, o) return image_tensor(i, o, ort) end), safe(function(i, o) return images_tensor(i, o, ort) end), safe(tensor_image)
  M.tensor_from_cv_mat = safe(function(i, o) return (image_tensor(picture(i), o, ort)) end)
  M.tensor_from_quad, M.tensor_from_quads = safe(function(i, q, o) return quad_tensor(i, q, o, ort) end), safe(function(i, q, o) return quads_tensor(i, q, o, ort) end)
  return M
end

local M = E.module for k, v in pairs(build(false)) do M[k] = v end
M.new_multi_array = safe(function(o) o = options(o, 1) if type(o.shape) ~= 'table' or #o.shape == 0 then fail('thiếu shape') end return N.new(o.data_type or 'float32', o.shape, false) end) M.tensor = M.new_multi_array
M.multi_array_from_table = safe(function(d, o) o = options(o) if type(d) ~= 'table' then fail('đối số 1 phải là bảng số') end return tensor_from(d, o.shape, o.data_type, false) end) M.tensor_from_table = M.multi_array_from_table
M.image_to_multi_array, M.multi_array_from_cv_mat, M.multi_array_from_quad, M.multi_array_from_quads = M.tensor_from_image, M.tensor_from_cv_mat, M.tensor_from_quad, M.tensor_from_quads
function M.is_multi_array(v) return N.kind(v) == 0 end M.is_tensor = M.is_multi_array
M.gather, M.take = safe(N.index), safe(function(t, ix, d) return N.index(t, d or 1, ix) end) M.gather_rows = safe(function(t, ix) return N.index(t, 1, ix) end)

-- ---------- bộ tách từ ----------
local TYPES = { wordpiece = 'wordpiece', bert = 'wordpiece', cn_clip = 'wordpiece', bpe = 'bpe', gpt2_bpe = 'bpe', clip_bpe = 'clip', sentencepiece = 'spm', spm = 'spm', regex = 'regex', pattern = 'regex', byte = 'byte', bytes = 'byte', whitespace = 'space', space = 'space', character = 'char', char = 'char' }
local function read(path, what) if type(path) ~= 'string' then fail('thiếu %s', what) end local f, e = io.open(path, 'rb') if not f then fail('không đọc được %s: %s', what, tostring(e)) end local s = f:read('a') f:close() return s end
-- Chữ thường và bỏ dấu cho chữ có dấu dựng sẵn (Latin, Hy Lạp, Kirin, chữ toàn khổ), đủ cho từ điển kiểu BERT không phân biệt hoa thường.
local FOLD = {}
for base, list in pairs { a = 'àáâãäåāăąǎǟǡǻȁȃȧạảấầẩẫậắằẳẵặḁ', c = 'çćĉċč', d = 'ďḋḍ', e = 'èéêëēĕėęěȅȇȩẹẻẽếềểễệ', g = 'ĝğġģǧ', h = 'ĥȟḣḥ', i = 'ìíîïĩīĭįǐȉȋịỉ', j = 'ĵǰ', k = 'ķǩḱḳ', l = 'ĺļľḷ', m = 'ḿṁṃ', n = 'ñńņňǹṅṇ', o = 'òóôõöōŏőơǒǫȍȏȯọỏốồổỗộớờởỡợ', p = 'ṕṗ', r = 'ŕŗřȑȓṙṛ', s = 'śŝşšșṡṣ', t = 'ţťțṫṭ', u = 'ùúûüũūŭůűųưǔȕȗụủứừửữự', w = 'ŵẁẃẅẇẉ', y = 'ýÿŷȳẏỳỵỷỹ', z = 'źżžẑẓ' } do for _, c in utf8.codes(list) do FOLD[c] = base end end
local function lower(c)
  if c < 0x80 then return c >= 65 and c <= 90 and c + 32 or c end if c == 0x130 then return 105 end if c >= 0x1E96 and c <= 0x1E9F then return c end
  if (c >= 0xC0 and c <= 0xDE and c ~= 0xD7) or (c >= 0x391 and c <= 0x3A9) or (c >= 0x410 and c <= 0x42F) or (c >= 0xFF21 and c <= 0xFF3A) then return c + 32 end
  if c >= 0x400 and c <= 0x40F then return c + 80 end if c == 0x178 then return 0xFF end if c == 0x1A0 or c == 0x1AF then return c + 1 end if c == 0x110 then return 0x111 end
  if (c >= 0x100 and c <= 0x137) or (c >= 0x14A and c <= 0x177) or (c >= 0x1E00 and c <= 0x1EFF) or (c >= 0x460 and c <= 0x481) or (c >= 0x48A and c <= 0x4BF) then return c | 1 end
  if (c >= 0x139 and c <= 0x148) or (c >= 0x179 and c <= 0x17E) then return c % 2 == 1 and c + 1 or c end return c
end
local function cjk(c) return (c >= 0x4E00 and c <= 0x9FFF) or (c >= 0x3400 and c <= 0x4DBF) or (c >= 0xF900 and c <= 0xFAFF) or (c >= 0x20000 and c <= 0x2FA1F) end
local function blank(c) return c == 32 or (c >= 9 and c <= 13) or c == 0xA0 or c == 0x1680 or (c >= 0x2000 and c <= 0x200A) or c == 0x202F or c == 0x205F or c == 0x3000 end
local function punct(c) return (c >= 33 and c <= 47) or (c >= 58 and c <= 64) or (c >= 91 and c <= 96) or (c >= 123 and c <= 126) or c == 0xA1 or c == 0xA7 or c == 0xAB or c == 0xB6 or c == 0xB7 or c == 0xBB or c == 0xBF or (c >= 0x2010 and c <= 0x2027) or (c >= 0x2030 and c <= 0x205E) or (c >= 0x3001 and c <= 0x3003) or (c >= 0x3008 and c <= 0x3011) or (c >= 0x3014 and c <= 0x301F) or c == 0x30FB or (c >= 0xFE10 and c <= 0xFE6F) or (c >= 0xFF01 and c <= 0xFF0F) or (c >= 0xFF1A and c <= 0xFF20) or (c >= 0xFF3B and c <= 0xFF40) or (c >= 0xFF5B and c <= 0xFF65) end
local function codes(s) local out, i, n = {}, 1, #s while i <= n do local ok, c = pcall(utf8.codepoint, s, i) if ok then out[#out + 1] = c i = utf8.offset(s, 2, i) or n + 1 else out[#out + 1] = 0xFFFD i = i + 1 end end return out end
local function clean(s) local out = {} for _, c in ipairs(codes(s)) do if blank(c) then out[#out + 1] = ' ' elseif c ~= 0 and c ~= 0xFFFD and c >= 32 and not (c >= 0x7F and c <= 0x9F) and not (c >= 0x200B and c <= 0x200F) and c ~= 0xFEFF then out[#out + 1] = utf8.char(c) end end return table.concat(out) end
local function lowered(s) local out = {} for i, c in ipairs(codes(s)) do out[i] = utf8.char(lower(c)) end return table.concat(out) end
-- Từ điển: vocab.txt (mỗi dòng một mục, số thứ tự từ 0), "mục<tab>số" hoặc JSON { mục: số }.
local function vocab(path, limit)
  local s, ids, pieces, n = read(path, 'vocab_path'), {}, {}, 0
  if s:match('^%s*{') then local t = json.decode(s) if type(t) ~= 'table' then fail('từ điển JSON không hợp lệ') end if type(t.model) == 'table' and type(t.model.vocab) == 'table' then t = t.model.vocab end for k, v in pairs(t) do v = math.tointeger(v) if v and (not limit or v < limit) then ids[k], pieces[v] = v, k n = n + 1 end end return ids, pieces, n end
  local i = 0 for line in (s .. '\n'):gmatch('(.-)\r?\n') do if limit and i >= limit then break end if line ~= '' or i > 0 then if not ids[line] then ids[line] = i end pieces[i] = line i = i + 1 end end
  if pieces[i - 1] == '' then pieces[i - 1] = nil if ids[''] == i - 1 then ids[''] = nil end i = i - 1 end
  return ids, pieces, i
end
local Tokenizer = {} Tokenizer.__index = Tokenizer
local ENC = {}                                                                                 -- kiểu -> hàm (tự thân, chuỗi) -> mảng số
-- WordPiece như BasicTokenizer + WordpieceTokenizer của BERT.
function ENC.wordpiece(t, s)
  local words, w = {}, {} local function flush() if #w > 0 then words[#words + 1] = w w = {} end end
  for _, c in ipairs(codes(s)) do
    if blank(c) then flush()
    elseif c == 0 or c == 0xFFFD or c < 32 or (c >= 0x7F and c <= 0x9F) or (c >= 0x200B and c <= 0x200F) or c == 0xFEFF then                                                      -- ký tự điều khiển: bỏ
    elseif cjk(c) or punct(c) then flush() words[#words + 1] = { utf8.char(c) }
    else local ch if t.lower then c = lower(c) if c < 0x300 or c > 0x36F then ch = FOLD[c] or utf8.char(c) end else ch = utf8.char(c) end if ch then w[#w + 1] = ch end end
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
      hit = {} for i, p in ipairs(merge(parts, function(a, b) local r = t.rank[a .. ' ' .. b] return r and -r end)) do local id = t.ids[p] or t.unk if not id then fail('từ điển thiếu mục "%s"', p) end hit[i] = id end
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
  local function var() local v, sh = 0, 0 while true do local c = s:byte(a) if not c or a > b or sh > 63 then fail('tệp .model hỏng') end a = a + 1 v = v | (c & 127) << sh if c < 128 then return v end sh = sh + 7 end end
  return function() if a > b then return end local k = var() local ty, v, e = k & 7, nil, nil
    if ty == 0 then v = var() elseif ty == 2 then local n = var() if n < 0 or a + n - 1 > b then fail('tệp .model hỏng') end v, e = a, a + n - 1 a = a + n elseif ty == 5 then if a + 3 > b then fail('tệp .model hỏng') end v = string.unpack('<f', s, a) a = a + 4 elseif ty == 1 then a = a + 8 if a - 1 > b then fail('tệp .model hỏng') end else fail('tệp .model hỏng') end return k >> 3, v, e end
end
local function load_spm(t, o)
  t.ids, t.pieces, t.score, t.kind = {}, {}, {}, {} local n = 0
  if o.model_path then
    local s = read(o.model_path, 'model_path') t.mode = 1
    for f, v, e in fields(s, 1, #s) do
      if f == 1 and e then local piece, sc, ty = '', 0, 1 for g, x, y in fields(s, v, e) do if g == 1 and y then piece = s:sub(x, y) elseif g == 2 then sc = x elseif g == 3 then ty = x end end if not t.ids[piece] then t.ids[piece] = n end t.pieces[n], t.score[n], t.kind[n] = piece, sc, ty if ty == 2 then t.unk = n end n = n + 1
      elseif f == 2 and e then for g, x in fields(s, v, e) do if g == 3 then t.mode = x end end
      elseif f == 3 and e then for g, x in fields(s, v, e) do if g == 3 then t.prefix = x ~= 0 end end end
    end
  else
    for line in (read(o.vocab_path, 'vocab_path') .. '\n'):gmatch('(.-)\r?\n') do local p, sc = line:match('^(.-)\t(%S+)$') if p then sc = tonumber(sc) or 0 if not t.ids[p] then t.ids[p] = n end t.pieces[n], t.score[n], t.kind[n] = p, sc, 1 n = n + 1 end end t.mode = 1
  end
  if n == 0 then fail('từ điển SentencePiece rỗng') end
  if t.mode ~= 1 and t.mode ~= 2 then fail('SentencePiece: chỉ hỗ trợ kiểu unigram và BPE') end
  t.size, t.long, t.low = n, 1, 0 for i = 0, n - 1 do local l = utf8.len(t.pieces[i], 1, -1, true) or #t.pieces[i] if l > t.long then t.long = l end if t.score[i] < t.low then t.low = t.score[i] end end t.long = math.min(t.long, 64)
end
function ENC.spm(t, s)
  if t.clean then s = clean(s):gsub(' +', ' '):gsub('^ ', ''):gsub(' $', '') end
  if s == '' then return {} end if t.prefix ~= false then s = ' ' .. s end
  local ch = {} for i, c in ipairs(codes((s:gsub(' ', '\u{2581}')))) do ch[i] = utf8.char(c) end local n, out = #ch, {}
  local function unknown(p) local b = {} for i = 1, #p do local id = t.ids[('<0x%02X>'):format(p:byte(i))] if not id then return { t.unk } end b[i] = id end return b end                       -- có mục byte (kiểu LLaMA) thì tách theo byte
  if t.mode == 2 then                                                                          -- BPE: ghép cặp có điểm cao nhất
    ch = merge(ch, function(a, b) local id = t.ids[a .. b] return id and t.score[id] end)
    for _, p in ipairs(ch) do local id = t.ids[p] for _, x in ipairs(id and { id } or unknown(p)) do out[#out + 1] = x end end return out
  end
  local score, from, id_at = { [0] = 0 }, {}, {}                                                 -- unigram: đường đi có tổng điểm lớn nhất (Viterbi)
  for e = 1, n do
    local p = '' for a = e, math.max(1, e - t.long + 1), -1 do p = ch[a] .. p local id = t.ids[p] if id and t.kind[id] ~= 3 and t.kind[id] ~= 6 and t.kind[id] ~= 2 and score[a - 1] then local v = score[a - 1] + t.score[id] if not score[e] or v > score[e] then score[e], from[e], id_at[e] = v, a - 1, id end end end
    if not score[e] then score[e], from[e], id_at[e] = score[e - 1] + t.low - 10, e - 1, false end
  end
  local e, back_ = n, {} while e > 0 do back_[#back_ + 1] = { id_at[e], from[e] + 1, e } e = from[e] end local last
  for i = #back_, 1, -1 do local q = back_[i] if q[1] then out[#out + 1] = q[1] last = nil else local b = unknown(ch[q[2]]) if #b == 1 and b[1] == t.unk then if not last then out[#out + 1] = t.unk end last = true else for _, x in ipairs(b) do out[#out + 1] = x end end end end
  return out
end
local function lookup(t, list) local out = {} for i, w in ipairs(list) do local id = t.ids[w] or t.unk if not id then fail('từ điển thiếu mục "%s" và không có unk_token', w) end out[i] = id end return out end
function ENC.space(t, s) local w = {} for x in clean(s):gmatch('[^ ]+') do w[#w + 1] = x end return lookup(t, w) end
function ENC.char(t, s) return lookup(t, split((t.clean and clean(s) or s))) end
function ENC.byte(t, s) local w = {} for i = 1, #s do local b = s:byte(i) w[i] = b for _, k in ipairs { ('<0x%02X>'):format(b), BYTE[b], string.char(b), tostring(b) } do if t.ids[k] then w[i] = k break end end if type(w[i]) == 'number' then w[i] = '' end end return lookup(t, w) end
function ENC.regex(t, s) local w, e = E.regex(t.pattern, t.clean and clean(s) or s) if not w then fail('pattern: %s', tostring(e)) end return lookup(t, w) end

local function new_tokenizer(o)
  if type(o) ~= 'table' then o = { vocab_path = o } end
  local kind = TYPES[o.type or 'wordpiece'] if not kind then fail('kiểu tách từ không hỗ trợ: %s', tostring(o.type)) end
  local word = kind == 'wordpiece' local t = { mode_name = kind, length = integer(o.context_length or (word and 52 or 77), 'context_length'), cache = {}, cached = 0, pattern = o.pattern }
  if t.length < 1 or t.length > 65536 then fail('context_length phải trong 1..65536') end
  t.lower = o.do_lower_case if t.lower == nil then t.lower = word end t.clean = o.clean_text if t.clean == nil then t.clean = kind ~= 'bpe' and kind ~= 'clip' end
  if kind == 'spm' then if not o.vocab_path and not o.model_path then fail('cần vocab_path hoặc model_path') end load_spm(t, o)
  else t.ids, t.pieces, t.size = vocab(o.vocab_path, word and integer(o.vocab_limit or 21128, 'vocab_limit') or o.vocab_limit) end
  local function special(name, must) if not name then return end local id = t.ids[name] if not id and must then fail('từ điển thiếu mục đặc biệt %s', name) end return id end
  if word then
    t.pad, t.unk, t.bos, t.eos = special('[PAD]', true), special('[UNK]', true), special('[CLS]', true), special('[SEP]', true) t.add_bos, t.add_eos = o.add_bos ~= false, o.add_eos ~= false
  else
    local spm, bp = kind == 'spm', kind == 'bpe' or kind == 'clip'
    t.unk = special(o.unk_token or spm and '<unk>' or bp and '<|endoftext|>' or nil, o.unk_token) or special('[UNK]') or special('<unk>') or t.unk
    t.bos = special(o.bos_token or spm and '<s>' or bp and '<|startoftext|>' or nil, o.bos_token) or bp and special('<|endoftext|>') or nil t.eos = special(o.eos_token or spm and '</s>' or bp and '<|endoftext|>' or nil, o.eos_token)
    t.pad = special(o.pad_token or spm and '<pad>' or nil, o.pad_token) or special('[PAD]') or special('<pad>') if not t.pad then t.pad, t.pad_guess = 0, true end                   -- từ điển không khai mục đệm: vẫn đệm bằng 0, nhưng 0 là mục thật khi giải mã
    t.add_bos, t.add_eos = o.add_bos == true, o.add_eos == true if t.add_bos and not t.bos then fail('từ điển không có bos_token') end if t.add_eos and not t.eos then fail('từ điển không có eos_token') end
    if bp then
      t.rank = {} local n = 0 for line in (read(o.merges_path, 'merges_path') .. '\n'):gmatch('(.-)\r?\n') do local a, b = line:match('^(%S+) (%S+)$') if a and not line:find('^#version') then local k = a .. ' ' .. b if not t.rank[k] then t.rank[k] = n end n = n + 1 end end
      for p in pairs(t.ids) do if p:sub(-4) == '</w>' then t.clip = true break end end if t.clip then t.mode_name = 'clip' end                                                    -- "bpe" với từ điển kiểu CLIP
    elseif kind == 'regex' and type(o.pattern) ~= 'string' then fail('thiếu pattern') end
  end
  return setmetatable({ _t = t }, Tokenizer)
end
local function pad_mode(o, k, yes, no, set) local v = o[k] if v == nil then v = yes elseif v == true then v = yes elseif v == false then v = no end if not set[v] then fail('%s không hợp lệ: %s', k, tostring(v)) end return v end
local function encode(t, text, pair, o)
  if type(text) ~= 'string' then fail('văn bản phải là chuỗi') end if pair ~= nil and type(pair) ~= 'string' then fail('pair_text phải là chuỗi') end
  local f = ENC[t.mode_name] local function ids(s) if t.lower and t.mode_name ~= 'wordpiece' then s = lowered(s) end return f(t, s) end
  local a, b = ids(text), pair and ids(pair) local max = integer(o.max_length or t.length, 'max_length')
  local cut = pad_mode(o, 'truncation', 'longest_first', 'do_not_truncate', { longest_first = 1, do_not_truncate = 1, only_first = 1, only_second = 1 })
  local extra = (t.add_bos and 1 or 0) + (t.add_eos and 1 or 0) + (b and t.add_eos and 1 or 0) if max < extra then fail('max_length quá nhỏ') end
  if cut ~= 'do_not_truncate' then
    if cut == 'only_second' and not b then fail('truncation = "only_second" cần pair_text') end
    local over = #a + (b and #b or 0) + extra - max
    while over > 0 do
      if b and #b > 0 and (cut == 'only_second' or cut == 'longest_first' and #b >= #a) then b[#b] = nil elseif #a > 0 and cut ~= 'only_second' then a[#a] = nil
      else fail('truncation = "%s": cắt hết chuỗi được phép vẫn dài hơn max_length', cut) end over = over - 1
    end
  end
  local r = { input_ids = {}, token_type_ids = {}, special_tokens_mask = {}, attention_mask = {} } local n = 0
  local function add(id, ty, sp) n = n + 1 r.input_ids[n], r.token_type_ids[n], r.special_tokens_mask[n], r.attention_mask[n] = id, ty, sp, 1 end
  if t.add_bos then add(t.bos, 0, 1) end for _, id in ipairs(a) do add(id, 0, 0) end if t.add_eos then add(t.eos, 0, 1) end
  if b then for _, id in ipairs(b) do add(id, 1, 0) end if t.add_eos then add(t.eos, 1, 1) end end
  r.length = n return r, max
end
local function fill(t, r, to) for i = #r.input_ids + 1, to do r.input_ids[i], r.token_type_ids[i], r.special_tokens_mask[i], r.attention_mask[i] = t.pad, 0, 1, 0 end end
local FIELDS = { 'attention_mask', 'token_type_ids', 'special_tokens_mask' }
local function output_kind(o) local k = first(o, 'output', 'multi_array_output') or 'MLMultiArray' if k ~= 'table' and k ~= 'MLMultiArray' and k ~= 'ort_tensor' then fail('output không hợp lệ: %s', tostring(k)) end if k == 'ort_tensor' and not E.ort_loaded() then fail('output = "ort_tensor" cần require("onnxruntime") trước') end return k end
local PADS = { max_length = 1, do_not_pad = 1, longest = 1 }
Tokenizer.encode = safe(function(self, text, o)
  o = options(o, 3) local t, kind = self._t, output_kind(o) local r, max = encode(t, text, o.pair_text, o)
  if pad_mode(o, 'padding', 'max_length', 'do_not_pad', PADS) == 'max_length' then fill(t, r, max) end
  local function make(v) if kind == 'table' then return v end local ort = kind == 'ort_tensor' return N.from(v, { 1, #v }, o.data_type or ort and 'int64' or 'int32', ort) end
  local want for _, k in ipairs(FIELDS) do want = want or o['return_' .. k] end if not want then return make(r.input_ids) end
  local out = { input_ids = make(r.input_ids), length = r.length } for _, k in ipairs(FIELDS) do if o['return_' .. k] then out[k] = make(r[k]) end end return out
end)
Tokenizer.encode_batch = safe(function(self, texts, o)
  o = options(o, 3) local t, kind = self._t, output_kind(o) if type(texts) ~= 'table' or #texts == 0 then fail('đối số 1 phải là mảng chuỗi khác rỗng') end
  local pair = o.pair_text if type(pair) == 'table' and #pair ~= #texts then fail('pair_text phải có %d phần tử', #texts) end
  local list, long, max = {}, 0, nil for i = 1, #texts do list[i], max = encode(t, texts[i], type(pair) == 'table' and pair[i] or type(pair) ~= 'table' and pair or nil, o) long = math.max(long, #list[i].input_ids) end
  local mode = pad_mode(o, 'padding', 'max_length', 'do_not_pad', PADS) local to = mode == 'max_length' and max or (mode == 'longest' or kind ~= 'table') and long or 0
  for _, r in ipairs(list) do fill(t, r, to) end
  local function make(k) local v = {} for i, r in ipairs(list) do v[i] = r[k] end if kind == 'table' then return v end local ort = kind == 'ort_tensor' return N.from(v, { #v, #v[1] }, o.data_type or ort and 'int64' or 'int32', ort) end
  local want for _, k in ipairs(FIELDS) do want = want or o['return_' .. k] end if not want then return make('input_ids') end
  local out = { input_ids = make('input_ids'), length = {} } for i, r in ipairs(list) do out.length[i] = r.length end for _, k in ipairs(FIELDS) do if o['return_' .. k] then out[k] = make(k) end end return out
end)
local function id_rows(v) if type(v) == 'table' then if type(v[1]) == 'table' then return v end return { v }, true end if type(v) ~= 'userdata' then fail('ids phải là mảng hoặc tensor') end
  local s, f = v:shape(), v:to_table() if #s == 1 then return { f }, true end if #s ~= 2 then fail('ids phải có 1 hoặc 2 chiều') end local out = {} for i = 1, s[1] do out[i] = table.move(f, (i - 1) * s[2] + 1, i * s[2], 1, {}) end return out, s[1] == 1 end
local function decode(t, ids)
  local out, skip, kind, n = {}, { [t.bos or -1] = true, [t.eos or -1] = true }, t.mode_name, #ids if not t.pad_guess then skip[t.pad] = true else while n > 0 and ids[n] == t.pad do n = n - 1 end end                 -- không khai mục đệm: chỉ bỏ dãy đệm ở cuối
  for i = 1, n do local id = math.tointeger(tonumber(ids[i])) if not id then fail('id phải là số nguyên') end local p = not skip[id] and t.pieces[id] if p then out[#out + 1] = p end end
  if kind == 'wordpiece' then local s = '' for _, p in ipairs(out) do if p:sub(1, 2) == '##' then s = s .. p:sub(3) elseif s == '' then s = p else local a, b = utf8.codepoint(s, utf8.offset(s, -1)), utf8.codepoint(p, 1) s = s .. ((cjk(a) and cjk(b)) and '' or ' ') .. p end end return s end
  if kind == 'bpe' or kind == 'clip' then local s = table.concat(out):gsub('</w>', ' '):gsub(utf8.charpattern, function(c) return UNBYTE[c] end) return kind == 'clip' and s:gsub(' $', '') or s end
  if kind == 'spm' then local s = table.concat(out):gsub('<0x(%x%x)>', function(h) return string.char(tonumber(h, 16)) end):gsub('\u{2581}', ' ') return (s:gsub('^ ', '')) end
  if kind == 'byte' then for i, p in ipairs(out) do local h = p:match('^<0x(%x%x)>$') out[i] = h and string.char(tonumber(h, 16)) or UNBYTE[p] or (tonumber(p) and #p > 1 and string.char(tonumber(p) & 255)) or p end end
  return table.concat(out, kind == 'space' and ' ' or '')
end
Tokenizer.decode = safe(function(self, ids) local r, one = id_rows(ids) if not one then fail('ids là batch — dùng decode_batch()') end return (decode(self._t, r[1])) end)
Tokenizer.decode_batch = safe(function(self, ids) local r = id_rows(ids) local out = {} for i, v in ipairs(r) do out[i] = decode(self._t, v) end return out end)
function Tokenizer:vocab_size() return self._t.size end
function Tokenizer:context_length() return self._t.length end
M.new_text_tokenizer = safe(new_tokenizer)
for name, kind in pairs { wordpiece = 'wordpiece', bpe = 'bpe', sentencepiece = 'sentencepiece', regex = 'regex', byte = 'byte', whitespace = 'whitespace', character = 'character' } do
  M['new_' .. name .. '_tokenizer'] = safe(function(o) if type(o) ~= 'table' then if kind ~= 'wordpiece' then fail('cần bảng tuỳ chọn') end o = { vocab_path = o } end return new_tokenizer(setmetatable({ type = kind }, { __index = o })) end)
end
function M.is_text_tokenizer(v) return type(v) == 'table' and getmetatable(v) == Tokenizer end

-- ---------- mô hình CoreML ----------
local function wait(job, e) if not job then fail('%s', tostring(e)) end while not job:done() do msleep(4) end local r, why = N.result(job) if r == nil then fail('%s', tostring(why)) end return r end
M.compile_model = safe(function(path) if type(path) ~= 'string' then fail('đường dẫn mô hình phải là chuỗi') end local ok, r = pcall(wait, N.compile(path)) if not ok then fail('%s', tostring(r)) end return r end)
local UNITS = { all = 1, cpu_only = 1, cpu = 1, cpu_and_gpu = 1, gpu = 1, cpu_and_neural_engine = 1, ane = 1, neural_engine = 1 }
local CROPS = { [0] = 1, [1] = 1, [2] = 1, [0x101] = 1, [0x102] = 1 }                          -- VNImageCropAndScaleOption: giữa, vừa khung, lấp đầy; 0x101, 0x102 = kèm xoay 90° ngược chiều (iOS 17)
local Request, Vision, state = {}, {}, setmetatable({}, { __mode = 'k' }) Request.__index, Vision.__index = Request, Vision
local function names_of(f) local n = {} for k in pairs(f) do n[#n + 1] = k end table.sort(n) return n end
local function open(a, vision)
  local o = type(a) == 'table' and a or { compiled_model_path = a } local path = o.compiled_model_path if type(path) ~= 'string' then fail('thiếu compiled_model_path') end
  local units = o.uses_cpu_only and 'cpu_only' or o.compute_units or 'all' units = type(units) == 'string' and units:lower() or units if not UNITS[units] then fail('compute_units không hợp lệ: %s', tostring(units)) end
  local crop = o.image_crop_and_scale_option and integer(o.image_crop_and_scale_option, 'image_crop_and_scale_option') or 2 if not CROPS[crop] then fail('image_crop_and_scale_option không hợp lệ: %d', crop) end                                              -- UNVERIFIED: mặc định 2 = co giãn cả ảnh, để khung trả về khớp ảnh vào
  local m = wait(N.open(path, units, vision, crop)) local text, e = N.model_info(m) if not text then fail('%s', tostring(e)) end local info = json.decode(text)
  local r = setmetatable({}, vision and Vision or Request) state[r] = { model = m, info = info, units = units, cpu = units == 'cpu_only' or units == 'cpu', crop = crop, vision = vision, inputs = names_of(info.inputs), outputs = names_of(info.outputs) } return r
end
local function live(r) local s = state[r] if not s then fail('không phải đối tượng suy luận') end if not s.model then fail('đối tượng suy luận đã đóng') end return s end
local function solid(name, t) for _, n in ipairs(shape_of(t)) do if n == 0 then fail('đầu vào "%s": tensor rỗng', name) end end return t end
local function feature(name, d, v)                                                             -- giá trị Lua -> {tên, giá trị[, là từ điển]}. Kiểm loại ở đây: ngoại lệ Objective-C trong CoreML làm sập ứng dụng
  if type(v) == 'table' then
    if d.type == 'dictionary' then local items, key = {}, nil for k, x in pairs(v) do local kind = type(k) == 'string' and k or math.tointeger(k) if not kind or key and key ~= type(kind) then fail('đầu vào "%s": khoá từ điển phải toàn chuỗi hoặc toàn số nguyên', name) end key = type(kind) items[#items + 1] = { kind, tonumber(x) or fail('đầu vào "%s": giá trị từ điển phải là số', name) } end return { name, json.encode { key = key == 'number' and 'int64' or 'string', items = items }, true } end
    if d.type ~= 'multi_array' then fail('đầu vào "%s" cần %s, nhận bảng', name, d.type) end
    local s = d.shape if s and #s > 0 then local n, c = 1, 0 for _, x in ipairs(s) do n = n * x end local function count(q) for _, x in ipairs(q) do if type(x) == 'table' then count(x) else c = c + 1 end end end count(v) if n ~= c then s = nil end end
    return { name, solid(name, tensor_from(v, s and #s > 0 and s or nil, d.data_type, false)) }
  end
  if d.type == 'multi_array' and type(v) == 'number' then return { name, N.from(v, d.shape and #d.shape > 0 and d.shape or { 1 }, d.data_type, false) } end
  if d.type == 'multi_array' and is_tensor(v) and d.data_type and N.info(v) ~= d.data_type then v = N.cast(v, d.data_type) end                                               -- CoreML đòi đúng kiểu phần tử
  if d.type == 'image' and not is_image(v) then fail('đầu vào "%s" phải là ảnh', name) end
  local want = d.type if want == 'multi_array' then if not is_tensor(v) then fail('đầu vào "%s" cần tensor, nhận %s', name, type(v)) end solid(name, v)
  elseif want == 'string' then if type(v) ~= 'string' then fail('đầu vào "%s" cần chuỗi, nhận %s', name, type(v)) end
  elseif want == 'int64' or want == 'double' then if type(v) == 'boolean' then v = v and 1 or 0 elseif type(v) ~= 'number' then fail('đầu vào "%s" cần số, nhận %s', name, type(v)) end
  elseif want ~= 'image' then fail('đầu vào "%s": kiểu %s không hỗ trợ', name, tostring(want)) end
  if d.type == 'double' and math.type(v) == 'integer' then v = v + 0.0 elseif d.type == 'int64' and math.type(v) == 'float' then v = math.tointeger(v) or fail('đầu vào "%s" phải là số nguyên', name) end
  return { name, v }
end
local function gather_inputs(s, map)
  if type(map) ~= 'table' then fail('đầu vào phải là bảng theo tên') end local list = {}
  for k in pairs(map) do if not s.info.inputs[k] then fail('mô hình không có đầu vào "%s"', tostring(k)) end end
  for _, name in ipairs(s.inputs) do local d, v = s.info.inputs[name], map[name] if v == nil then if not d.optional then fail('thiếu đầu vào "%s"', name) end else list[#list + 1] = feature(name, d, v) end end
  return list
end
local function arrays(o, d) local v = o.multi_array_output if v == nil then return d end if v ~= 'table' and v ~= 'MLMultiArray' then fail('multi_array_output phải là "table" hoặc "MLMultiArray"') end return v end
local function shape_result(s, item, mode)
  local by, names, records = {}, {}, nil
  for _, x in ipairs(item) do
    local name, kind, v = x[1], x[2], x[3] if kind == 'records' then records = json.decode(v) elseif kind == 'dictionary' then local t = {} local q = json.decode(v) for _, p in ipairs(q.items) do local n = p[2] if n == json.null then n = 0 / 0 end t[p[1]] = n end v = t elseif kind == 'multi_array' and mode == 'table' then v = N.table(v) end
    if kind ~= 'records' then by[name] = v names[#names + 1] = name end
  end
  if records then return records end table.sort(names) local out = {} for i, n in ipairs(names) do out[i] = by[n] end for n, v in pairs(by) do out[n] = v end return out
end
local function run(self, items, o, single)
  local s = live(self) local mode = arrays(o, s.vision and 'table' or 'MLMultiArray')
  local job, e = N.predict(s.model, items, o.uses_cpu_only and not s.cpu or false) if not job then fail('%s', tostring(e)) end
  if o.async then s.job, s.mode, s.single, s.ready = job, mode, single, nil return true end
  local list = wait(job) if single then return shape_result(s, list[1], mode) end local out = {} for i, x in ipairs(list) do out[i] = shape_result(s, x, mode) end return out
end
Request.predict = safe(function(self, inputs, o) return run(self, { gather_inputs(live(self), inputs) }, options(o, 3), true) end) Request.run = Request.predict
Request.predict_batch = safe(function(self, list, o) if type(list) ~= 'table' or #list == 0 then fail('batch_inputs phải là mảng khác rỗng') end local s, items = live(self), {} for i, x in ipairs(list) do items[i] = gather_inputs(s, x) end return run(self, items, options(o, 3), false) end) Request.run_batch = Request.predict_batch
Vision.predict = safe(function(self, img, o) if not is_image(img) then fail('đối số 1 phải là ảnh') end return run(self, { { { 'image', img } } }, options(o, 3), true) end) Vision.run = Vision.predict
local shared = {}
shared.results = safe(function(self, o)
  local s = live(self) if not s.job then fail('unknown') end if not s.job:done() then fail('not yet') end
  if not s.ready then local ok, r = pcall(wait, s.job) s.ready = { ok, r } end if not s.ready[1] then fail('unknown') end
  local mode, list = arrays(options(o), s.mode), s.ready[2] if s.single then return shape_result(s, list[1], mode) end local out = {} for i, x in ipairs(list) do out[i] = shape_result(s, x, mode) end return out
end)
function shared:is_done() local s = live(self) return s.job ~= nil and s.job:done() end
shared.metadata = safe(function(self) return live(self).info.metadata or {} end)
shared.uses_cpu_only = safe(function(self) return live(self).cpu end)
shared.compute_units = safe(function(self) return live(self).units end)
shared.class_labels = safe(function(self) local l = live(self).info.labels if type(l) ~= 'table' or #l == 0 then fail('mô hình không khai nhãn lớp, hoặc cần iOS 14') end return l end)
function shared:close() local s = state[self] if s and s.model then N.close(s.model) s.model, s.job, s.ready = nil, nil, nil end return true end
for k, v in pairs(shared) do Request[k], Vision[k] = v, v end
local function describe(s, side, key, named) local f, n = s.info[side], s[side] if math.type(key) == 'integer' then key = n[key] end local d = key and f[key] if not d then fail('không có %s này', side == 'inputs' and 'đầu vào' or 'đầu ra') end local r = { type = d.type, optional = d.optional or false } if d.type == 'multi_array' then r.shape, r.data_type = d.shape, d.data_type end if named then r.name = key end return r end
for side, one in pairs { inputs = 'input', outputs = 'output' } do
  Request[one .. '_count'] = safe(function(self) return #live(self)[side] end)
  Request[one .. '_names'] = safe(function(self) local s = live(self) return table.move(s[side], 1, #s[side], 1, {}) end)
  Request[one .. '_features'] = safe(function(self) local s, r = live(self), {} for _, n in ipairs(s[side]) do r[n] = describe(s, side, n) end return r end)
  Request[one .. '_info'] = safe(function(self, key) return describe(live(self), side, key, true) end)
end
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
  local function class() local c = {} c.__index = c return c end
  local Str, Seq, Map, Opt, Sparse = class(), class(), class(), class(), class()
  local function is(v, c) return type(v) == 'table' and getmetatable(v) == c end
  local function whole(v, what) local n = math.tointeger(v) if not n then fail('%s phải là số nguyên', what) end return n end
  local function sizes(s) if type(s) ~= 'table' then fail('shape phải là bảng') end local c, out = 1, {} for i, n in ipairs(s) do out[i] = whole(n, 'shape') if out[i] < 0 then fail('kích thước âm') end c = c * out[i] end return out, c end
  local function strings(shape, data)
    local s, n = sizes(shape) local d = {} if n > 1 << 24 then fail('tensor quá lớn') end
    if type(data) == 'table' then local function put(t) for _, v in ipairs(t) do if type(v) == 'table' then put(v) elseif type(v) == 'string' then d[#d + 1] = v else fail('tensor chuỗi chỉ nhận chuỗi') end end end put(data) if #d ~= n then fail('dữ liệu có %d phần tử, shape cần %d', #d, n) end
    else if data ~= nil and type(data) ~= 'string' then fail('tensor chuỗi chỉ nhận chuỗi') end for i = 1, n do d[i] = data or '' end end
    return setmetatable({ _s = s, _d = d }, Str)
  end
  local function at(t, ...) local o, a = 0, { ... } if #a < #t._s then fail('thiếu chỉ số') end for i, n in ipairs(t._s) do local k = whole(a[i], 'chỉ số') if k < 0 then k = k + n + 1 end if k < 1 or k > n then fail('chỉ số %d ngoài 1..%d', a[i], n) end o = o * n + k - 1 end return o + 1, a[#t._s + 1] end
  function Str:shape() return table.move(self._s, 1, #self._s, 1, {}) end
  function Str:rank() return #self._s end function Str:size() return #self._d end function Str:type() return 'string' end
  Str.to_table = function(self) return table.move(self._d, 1, #self._d, 1, {}) end
  Str.get = safe(function(self, ...) return self._d[(at(self, ...))] end)
  Str.set = safe(function(self, ...) local k, v = at(self, ...) if type(v) ~= 'string' then fail('giá trị phải là chuỗi') end self._d[k] = v return true end)
  Str.fill = safe(function(self, v) self._d = strings(self._s, v)._d return self end)
  Str.clone = function(self) return strings(self._s, self._d) end
  Str.to = safe(function(self, ty) if ty ~= 'string' then fail('tensor chuỗi chỉ đổi được sang "string"') end return strings(self._s, self._d) end)
  for _, op in ipairs { 'reshape', 'transpose', 'flatten', 'squeeze', 'unsqueeze', 'slice', 'select', 'gather' } do
    Str[op] = safe(function(self, ...) local ix = {} for i = 1, #self._d do ix[i] = i end local r, e = N.method_table(true)[op](N.from(ix, self._s, 'int64', true), ...) if not r then fail('%s', e) end local d = N.table(r) for i, k in ipairs(d) do d[i] = self._d[k] end return strings(shape_of(r), d) end)
  end
  Str.bytes = function() return nil, 'bytes: không hỗ trợ tensor chuỗi' end

  O.tensor = safe(function(ty, shape, data) if ty == 'string' then return strings(shape, data) end if data == nil then return N.new(ty, shape, true) end return N.from(data, shape, ty, true) end)
  O.tensor_from_bytes = safe(function(ty, shape, s) return N.from_bytes(ty, shape, s, true) end)
  M.multi_array_from_ort_tensor = safe(function(t, ty) if is(t, Str) then fail('tensor chuỗi không đổi sang MLMultiArray được') end if N.kind(t) ~= 1 then fail('đối số 1 phải là tensor của onnxruntime') end local own = N.info(t) if not ty then ty = (own == 'float32' or own == 'float16' or own == 'double') and own or own == 'bfloat16' and 'float32' or 'int32' end if not ({ int32 = 1, float32 = 1, float16 = 1, double = 1, float64 = 1 })[ty] then fail('MLMultiArray không có kiểu %s', tostring(ty)) end return N.cast(t, ty, false) end)
  N.method_table(false).to_ort_tensor = safe(function(self, ty) return N.cast(self, ty, true) end)

  local value
  local function sequence(items) if type(items) ~= 'table' then fail('sequence: cần mảng') end local d = {} for i, v in ipairs(items) do d[i] = value(v) end return setmetatable({ _d = d }, Seq) end
  function value(v)                                                                            -- đã là giá trị ORT thì giữ nguyên; bảng -> sequence; số, chuỗi, boolean -> tensor [1]
    if is_tensor(v) or is(v, Str) or is(v, Seq) or is(v, Map) or is(v, Opt) or is(v, Sparse) then return v end
    if type(v) == 'table' then return sequence(v) elseif type(v) == 'string' then return strings({ 1 }, v) elseif type(v) == 'boolean' then return N.from(v, { 1 }, 'bool', true)
    elseif type(v) == 'number' then return N.from(v, { 1 }, math.type(v) == 'integer' and 'int64' or 'float32', true) end fail('không đổi được %s sang giá trị ORT', type(v))
  end
  O.value, O.sequence = safe(value), safe(sequence)
  function Seq:type() return 'sequence' end function Seq:length() return #self._d end function Seq:has_value() return true end
  Seq.get = safe(function(self, i) return self._d[whole(i, 'chỉ số')] or fail('chỉ số %s ngoài 1..%d', tostring(i), #self._d) end)
  function Seq:items() return table.move(self._d, 1, #self._d, 1, {}) end
  O.optional = safe(function(v, info) if info == nil then fail('optional: thiếu type_info') end if type(info) ~= 'string' and type(info) ~= 'table' then fail('type_info phải là chuỗi hoặc bảng') end if v ~= nil then v = value(v) end return setmetatable({ _v = v, _i = info }, Opt) end)
  function Opt:type() return 'optional' end function Opt:has_value() return self._v ~= nil end function Opt:get() return self._v end
  O.map = safe(function(kt, vt, pairs_)
    if kt ~= 'string' and kt ~= 'int64' then fail('key_type phải là "string" hoặc "int64"') end if type(pairs_) ~= 'table' then fail('pairs phải là bảng') end if vt ~= 'string' then N.new(vt, { 1 }, true) end
    local m = setmetatable({ _k = kt, _v = vt, _o = {}, _d = {} }, Map) local function put(k, v) local ok, e = m:set(k, v) if not ok then fail('%s', e) end end
    if type(pairs_[1]) == 'table' then for _, p in ipairs(pairs_) do put(p[1], p[2]) end else local ks = {} for k in pairs(pairs_) do ks[#ks + 1] = k end table.sort(ks, function(a, b) return tostring(a) < tostring(b) end) for _, k in ipairs(ks) do put(k, pairs_[k]) end end
    return m
  end)
  function Map:type() return 'map' end
  Map.set = safe(function(self, k, v) if self._k == 'int64' then k = whole(k, 'khoá') elseif type(k) ~= 'string' then fail('khoá phải là chuỗi') end if self._v == 'string' then if type(v) ~= 'string' then fail('giá trị phải là chuỗi') end elseif type(v) ~= 'number' and type(v) ~= 'boolean' then fail('giá trị phải là số') end if self._d[k] == nil then self._o[#self._o + 1] = k end self._d[k] = v return true end)
  function Map:get(k) return self._d[k] end function Map:keys() return table.move(self._o, 1, #self._o, 1, {}) end
  function Map:pairs() local out = {} for i, k in ipairs(self._o) do out[i] = { k, self._d[k], key = k, value = self._d[k] } end return out end
  local function sparse(ty, shape, idx, vals)                                                   -- chỉ số lưu dạng phẳng, đếm từ 0
    local s, n = sizes(shape) local v = is_tensor(vals) and N.cast(vals, ty, true) or N.from(vals, { #vals }, ty, true) local nnz, flat = shape_of(v)[1], {}
    if is_tensor(idx) then idx = N.table(idx) end if type(idx) ~= 'table' then fail('indices phải là bảng') end
    if type(idx[1]) == 'table' then for i, p in ipairs(idx) do local o = 0 if #p ~= #s then fail('toạ độ phải có %d số', #s) end for d, k in ipairs(p) do k = whole(k, 'chỉ số') if k < 1 or k > s[d] then fail('chỉ số %d ngoài 1..%d', k, s[d]) end o = o * s[d] + k - 1 end flat[i] = o end
    elseif #idx == nnz * #s and #s > 1 then for i = 0, nnz - 1 do local o = 0 for d = 1, #s do local k = whole(idx[i * #s + d], 'chỉ số') if k < 1 or k > s[d] then fail('chỉ số %d ngoài 1..%d', k, s[d]) end o = o * s[d] + k - 1 end flat[i + 1] = o end
    else for i, k in ipairs(idx) do k = whole(k, 'chỉ số') if k < 1 or k > n then fail('chỉ số %d ngoài 1..%d', k, n) end flat[i] = k - 1 end end
    if #flat ~= nnz then fail('có %d giá trị nhưng %d chỉ số', nnz, #flat) end return setmetatable({ _t = ty, _s = s, _v = v, _f = flat }, Sparse)
  end
  O.sparse_tensor = safe(function(ty, shape, idx, vals) if ty == 'string' then fail('sparse tensor không hỗ trợ chuỗi') end if type(vals) ~= 'table' and not is_tensor(vals) then fail('values phải là bảng hoặc tensor') end return sparse(ty, shape, idx, vals) end)
  O.sparse_tensor_from_dense = safe(function(t) if N.kind(t) ~= 1 then fail('cần tensor số của onnxruntime') end local ty, _, s = N.info(t) local ix, vs = {}, {} for i, v in ipairs(N.table(t)) do if v ~= 0 and v ~= false then ix[#ix + 1], vs[#vs + 1] = i, v end end return sparse(ty, s, ix, vs) end)
  function Sparse:type() return 'sparse_tensor' end function Sparse:format() return 'coo' end function Sparse:dense_shape() return table.move(self._s, 1, #self._s, 1, {}) end function Sparse:values() return N.cast(self._v) end
  function Sparse:indices() local f = {} for i, k in ipairs(self._f) do for d = #self._s, 1, -1 do f[(i - 1) * #self._s + d] = k % self._s[d] + 1 k = k // self._s[d] end end return N.from(f, { #self._f, #self._s }, 'int64', true) end
  Sparse.to_dense = safe(function(self) local t = N.new(self._t, self._s, true) local flat, v = N.reshape(t, { -1 }), N.table(self._v) for i, k in ipairs(self._f) do N.set(flat, k + 1, v[i]) end return t end)

  -- đối tượng Lua <-> dạng của OrtBridge.h
  local function raw(v, name)
    if is_tensor(v) then return v elseif is(v, Str) then return { kind = 'string', shape = v._s, data = v._d } elseif is(v, Opt) then return raw(v._v, name)
    elseif is(v, Seq) then local d = { kind = 'sequence' } for i, x in ipairs(v._d) do d[i] = raw(x, name) end return d
    elseif is(v, Map) then local n, ks, vs = #v._o, v._o, {} if n == 0 then fail('"%s": map rỗng', name) end for i, k in ipairs(ks) do vs[i] = v._d[k] end return { kind = 'map', keys = v._k == 'string' and { kind = 'string', shape = { n }, data = ks } or N.from(ks, { n }, 'int64', true), values = v._v == 'string' and { kind = 'string', shape = { n }, data = vs } or N.from(vs, { n }, v._v, true) }
    elseif is(v, Sparse) then return { kind = 'sparse', shape = v._s, values = v._v, indices = #v._s > 1 and N.cast(N.binary('sub', v:indices(), 1)) or N.from(v._f, { #v._f }, 'int64', true) } end          -- 2 chiều: gửi toạ độ, nhiều phép của ORT chỉ nhận dạng đó
    return raw(value(v), name)
  end
  local function wrap(v)
    if type(v) ~= 'table' then return v or nil end
    if v.kind == 'string' then return setmetatable({ _s = v.shape, _d = v.data }, Str) elseif v.kind == 'optional' then return setmetatable({ _i = 'tensor' }, Opt)
    elseif v.kind == 'sequence' then local d = {} for i, x in ipairs(v) do d[i] = wrap(x) end return setmetatable({ _d = d }, Seq)
    elseif v.kind == 'map' then local str = type(v.keys) == 'table' local ks, vs = str and v.keys.data or N.table(v.keys), type(v.values) == 'table' and v.values.data or N.table(v.values) local m = setmetatable({ _k = str and 'string' or 'int64', _v = type(v.values) == 'table' and 'string' or N.info(v.values), _o = ks, _d = {} }, Map) for i, k in ipairs(ks) do m._d[k] = vs[i] end return m
    elseif v.kind == 'sparse' then local n, f = 1, N.table(v.indices) for _, x in ipairs(v.shape) do n = n * x end local nnz, r = shape_of(v.values)[1], #v.shape if r > 1 and #f == nnz * r then local g = {} for i = 0, nnz - 1 do local o = 0 for d = 1, r do o = o * v.shape[d] + f[i * r + d] end g[i + 1] = o end f = g end return setmetatable({ _t = N.info(v.values), _s = v.shape, _v = v.values, _f = f }, Sparse) end
    fail('giá trị không nhận ra')
  end

  local ORT = { 'version', 'configure', 'load_custom_op_library', 'session', 'session_from_bytes', 'run_options' }
  function O.providers() return {} end
  if not R then for _, k in ipairs(ORT) do O[k] = function() return nil, need_lib end end return O end

  O.version, O.providers = safe(R.version), safe(R.providers)
  O.configure = safe(function(o) o = options(o, 1) return R.configure(o.log_severity_level or 2, o.log_id or 'XtouchPR', o.use_global_thread_pools and true or false, integer(o.global_intra_op_num_threads or 0, 'global_intra_op_num_threads'), integer(o.global_inter_op_num_threads or 0, 'global_inter_op_num_threads')) end)
  local no_ops = 'custom op: iOS không cho ứng dụng nạp thư viện động'
  function O.load_custom_op_library() return nil, no_ops end
  local RunOptions, Session, Binding = class(), class(), class() local hidden = setmetatable({}, { __mode = 'k' })
  O.run_options = safe(function(o) o = options(o, 1) local r = setmetatable({}, RunOptions) hidden[r] = { h = R.run_options() } for k in pairs { tag = 1, log_severity_level = 1, log_verbosity_level = 1 } do if o[k] ~= nil then local ok, e = r[k](r, o[k]) if not ok then fail('%s', e) end end end return r end)
  for name, k in pairs { tag = 'tag', log_severity_level = 'severity', log_verbosity_level = 'verbosity' } do RunOptions[name] = safe(function(self, v) local s = hidden[self] if v == nil then return s[k] end R.run_set(s.h, k, v) s[k] = v return true end) end
  RunOptions.terminate, RunOptions.reset_terminate = safe(function(self) return R.run_set(hidden[self].h, 'terminate', true) end), safe(function(self) return R.run_set(hidden[self].h, 'terminate', false) end)

  local EP = { cpu = 'cpu', cpuexecutionprovider = 'cpu', coreml = 'coreml', coremlexecutionprovider = 'coreml' }
  local COMPUTE = { all = 'ALL', cpuonly = 'CPUOnly', cpuandgpu = 'CPUAndGPU', cpuandneuralengine = 'CPUAndNeuralEngine' }
  local function coreml_options(o)
    local r, units = {}, o.coreml_compute_units if units ~= nil then units = COMPUTE[(tostring(units):lower():gsub('[_%s]', ''):gsub('^mlcomputeunits', ''))] or fail('coreml_compute_units không hợp lệ: %s', tostring(units)) end
    local f = o.coreml_flags and integer(o.coreml_flags, 'coreml_flags') or 0
    local function want(u) if units and units ~= u then fail('các tuỳ chọn đơn vị tính của CoreML mâu thuẫn nhau: %s và %s', units, u) end units = u end
    if o.coreml_use_cpu_only or f & 1 ~= 0 then want('CPUOnly') end if o.coreml_use_cpu_and_gpu or f & 32 ~= 0 then want('CPUAndGPU') end if (o.coreml_only_enable_device_with_ane or f & 4 ~= 0) then if units == 'CPUOnly' or units == 'CPUAndGPU' then fail('coreml_only_enable_device_with_ane không đi cùng %s', units) end units = units or 'CPUAndNeuralEngine' end
    local function bool(k, bit, name, yes, no) local v = o[k] if v == nil then if f & bit == 0 then return end v = true end r[name] = v and yes or no end
    bool('coreml_create_mlprogram', 16, 'ModelFormat', 'MLProgram', 'NeuralNetwork') bool('coreml_require_static_input_shapes', 8, 'RequireStaticInputShapes', '1', '0') bool('coreml_enable_on_subgraph', 2, 'EnableOnSubgraphs', '1', '0') r.MLComputeUnits = units return r
  end
  local LEVELS, MODES = { disable = 0, basic = 1, extended = 2, all = 99 }, { sequential = 0, parallel = 1 }
  local function session_options(o)
    o = options(o) if o.custom_op_libraries ~= nil then fail('%s', no_ops) end local r = { config = o.config_entries, fallback = o.fallback_to_cpu ~= false, shared = o.disable_per_session_threads, dims = {}, providers = {} }
    for k, v in pairs { intra = 'intra_op_num_threads', inter = 'inter_op_num_threads', severity = 'session_log_severity_level', verbosity = 'session_log_verbosity_level' } do if o[v] ~= nil then r[k] = integer(o[v], v) end end
    for k, v in pairs { log_id = 'log_id', optimized = 'optimized_model_path', profile = 'profile_file_prefix' } do if o[v] ~= nil then if type(o[v]) ~= 'string' then fail('%s phải là chuỗi', v) end r[k] = o[v] end end
    r.deterministic, r.arena, r.pattern = o.deterministic_compute, o.enable_cpu_mem_arena, o.enable_mem_pattern
    if o.graph_optimization_level ~= nil then r.level = LEVELS[o.graph_optimization_level] or fail('graph_optimization_level không hợp lệ') end if o.execution_mode ~= nil then r.parallel = MODES[o.execution_mode] or fail('execution_mode không hợp lệ') end
    for i, d in ipairs(o.free_dimension_overrides or {}) do if d.by ~= 'name' and d.by ~= 'denotation' or type(d.key) ~= 'string' then fail('free_dimension_overrides[%d] không hợp lệ', i) end r.dims[i] = { d.by == 'name', d.key, integer(d.value, 'value') } end
    local ps = first(o, 'providers', 'provider') if type(ps) == 'string' then ps = { ps } end for i, p in ipairs(ps or {}) do r.providers[i] = EP[tostring(p):lower()] or fail('provider không hỗ trợ: %s', tostring(p)) end r.coreml = coreml_options(o) return r
  end
  local function finish_job(j, e) if not j then fail('%s', tostring(e)) end local job <close> = j while not job:done() do msleep(4) end local r, why = R.result(job) if r == nil then fail('%s', tostring(why)) end return r end
  local function open(path, bytes, o)
    local s = { h = finish_job(R.open(path, bytes, session_options(o))) } for i, k in ipairs { 'input', 'output', 'overridable_initializer' } do local l = R.features(s.h, i - 1) s[k] = l for _, x in ipairs(l) do l[x.name] = x end end
    local r = setmetatable({}, Session) hidden[r] = s return r
  end
  O.session = safe(function(p, o) if type(p) ~= 'string' then fail('đường dẫn mô hình phải là chuỗi') end return open(p, nil, o) end)
  O.session_from_bytes = safe(function(b, o) if type(b) ~= 'string' then fail('mô hình phải là chuỗi byte') end return open(nil, b, o) end)
  local function live(self) local s = hidden[self] if not s or not s.h then fail('session đã đóng') end return s end
  local function copy(v) if type(v) ~= 'table' then return v end local c = {} for k, x in pairs(v) do c[k] = copy(x) end return c end
  for _, k in ipairs { 'input', 'output', 'overridable_initializer' } do
    Session[k .. '_names'] = safe(function(self) local r = {} for i, x in ipairs(live(self)[k]) do r[i] = x.name end return r end) Session[k .. '_count'] = safe(function(self) return #live(self)[k] end)
    Session[k .. '_info'] = safe(function(self, key) return copy(live(self)[k][key] or fail('không có %s', tostring(key))) end)
  end
  for i, k in ipairs { 'inputs', 'outputs' } do Session['memory_info_for_' .. k] = safe(function(self) local s = live(self) local r = R.memory(s.h, i - 1) for j, x in ipairs(s[i == 1 and 'input' or 'output']) do if r[j] then r[j].name = x.name r[x.name] = r[j] end end return r end) end
  Session.metadata, Session.end_profiling, Session.profiling_start_time_ns = safe(function(self) return R.metadata(live(self).h) end), safe(function(self) return R.profiling(live(self).h, false) end), safe(function(self) return R.profiling(live(self).h, true) end)
  Session.set_ep_dynamic_options = safe(function(self, o) local l = {} for k, v in pairs(options(o)) do l[#l + 1] = { tostring(k), tostring(v) } end return R.dynamic(live(self).h, l) end)
  function Session:register_custom_op_library() return nil, no_ops end
  function Session:close() local s = hidden[self] if s and s.h then R.close(s.h) s.h = nil end return true end

  -- Giá trị có đúng loại mô hình khai không: ORT không kiểm hết, vài phép đọc thẳng vùng nhớ của giá trị sai loại hoặc rỗng.
  local function fits(v, x, name)
    local k = x.onnx_type if is(v, Opt) then v = v._v end if k == 'optional' then return fits(v, x.element, name) end
    if k == 'tensor' then
      if not is_tensor(v) and not is(v, Str) then fail('đầu vào "%s" cần tensor %s', name, x.data_type) end local ty, n if is(v, Str) then ty, n = 'string', #v._d else ty, n = N.info(v) end
      if ty ~= x.data_type then fail('đầu vào "%s" cần tensor %s, nhận %s', name, x.data_type, ty) end if x.has_shape and #x.shape == 0 and n ~= 1 then fail('đầu vào "%s" là một số (shape {}), nhận %d phần tử', name, n) end
    elseif k == 'sequence' then if not is(v, Seq) then fail('đầu vào "%s" cần onnxruntime.sequence', name) end for i, e in ipairs(v._d) do fits(e, x.element, name .. '[' .. i .. ']') end
    elseif k == 'map' then if not is(v, Map) or v._k ~= x.key_type or v._v ~= x.value.data_type then fail('đầu vào "%s" cần onnxruntime.map("%s", "%s")', name, x.key_type, x.value.data_type) end
    elseif k == 'sparse_tensor' then if not is(v, Sparse) or v._t ~= x.data_type then fail('đầu vào "%s" cần sparse tensor %s', name, x.data_type) end end
  end
  local function feed(s, inputs)
    if type(inputs) ~= 'table' then fail('inputs phải là bảng') end local list, names = {}, {} for _, k in ipairs { 'input', 'overridable_initializer' } do for _, x in ipairs(s[k]) do names[#names + 1] = x end end
    for k in pairs(inputs) do if math.type(k) == 'integer' and (k < 1 or k > #names) or type(k) == 'string' and not (s.input[k] or s.overridable_initializer[k]) then fail('mô hình không có đầu vào %s', tostring(k)) end end
    for i, x in ipairs(names) do
      local v = inputs[x.name] if v == nil then v = inputs[i] end
      if v == nil or is(v, Opt) and v._v == nil then if i <= #s.input and x.onnx_type ~= 'optional' then fail('thiếu đầu vào "%s"', x.name) end
      else v = value(v) if N.kind(v) == 0 then v = N.cast(v, nil, true) end fits(v, x, x.name) list[#list + 1] = { x.name, raw(v, x.name) } end
    end return list
  end
  local function go(s, inputs, names, ro)
    if ro ~= nil and not is(ro, RunOptions) then fail('run_options phải tạo bằng onnxruntime.run_options()') end local want = {}
    if names == nil then for i, x in ipairs(s.output) do want[i] = x.name end else if type(names) ~= 'table' or #names == 0 then fail('output_names phải là mảng tên') end for i, n in ipairs(names) do if type(n) ~= 'string' or not s.output[n] then fail('mô hình không có đầu ra %s', tostring(n)) end want[i] = n end end
    local r, out = finish_job(R.run(s.h, inputs, want, ro and hidden[ro].h)), {} for i, n in ipairs(want) do out[i] = wrap(r[i]) out[n] = out[i] end return out, want
  end
  local function store(to, from, name)                                                          -- ghi kết quả vào tensor có sẵn, trả chính nó
    if is(to, Str) and is(from, Str) then if table.concat(to._s, ',') ~= table.concat(from._s, ',') then fail('đầu ra "%s": shape không khớp', name) end to._d = from._d return to end
    if N.kind(to) ~= 1 or N.kind(from) ~= 1 then fail('đầu ra "%s": cần tensor của onnxruntime', name) end local a, _, s = N.info(to) local b, _, q = N.info(from) if a ~= b or table.concat(s, ',') ~= table.concat(q, ',') then fail('đầu ra "%s": tensor có sẵn là %s [%s], mô hình trả %s [%s]', name, a, table.concat(s, ', '), b, table.concat(q, ', ')) end N.copy_into(to, from) return to
  end
  Session.run = safe(function(self, inputs, names, ro) local s = live(self) return (go(s, feed(s, inputs), names, ro)) end)
  Session.run_into = safe(function(self, inputs, outputs, ro)
    local s = live(self) if type(outputs) ~= 'table' then fail('outputs phải là bảng') end local names = {} for i, x in ipairs(s.output) do local t = outputs[x.name] if t == nil then t = outputs[i] end if t ~= nil then names[#names + 1] = x.name end end if #names == 0 then fail('outputs rỗng hoặc sai tên') end
    local out = go(s, feed(s, inputs), names, ro) for i, n in ipairs(names) do local k for j, x in ipairs(s.output) do if x.name == n then k = j end end local t = outputs[n] if t == nil then t = outputs[k] end out[i] = store(t, out[n], n) out[n] = out[i] end return out
  end)
  Session.create_io_binding = safe(function(self) local s = live(self) local b = setmetatable({}, Binding) hidden[b] = { s = s, i = {}, o = {}, r = {} } return b end)
  Session.run_with_iobinding = safe(function(self, b, ro)
    local s, x = live(self), is(b, Binding) and hidden[b] or fail('binding phải tạo bằng session:create_io_binding()') if x.s ~= s then fail('binding thuộc session khác') end local names = {} for i, o in ipairs(x.o) do names[i] = o[1] end if #names == 0 then fail('chưa bind_output') end
    local out = go(s, feed(s, x.i), names, ro) for i, o in ipairs(x.o) do if o[2] then out[i] = store(o[2], out[i], o[1]) out[o[1]] = out[i] end end x.r = out return out
  end)
  Binding.bind_input = safe(function(self, name, v) local x = hidden[self] if not (x.s.input[name] or x.s.overridable_initializer[name]) then fail('mô hình không có đầu vào %s', tostring(name)) end if v == nil or is(v, Opt) and v._v == nil then fail('bind_input không nhận giá trị rỗng') end x.i[name] = value(v) return true end)
  Binding.bind_output = safe(function(self, name, spec)                                          -- mode = "device": kết quả vẫn nằm ở bộ nhớ chung, CPU đọc được
    local x = hidden[self] if not x.s.output[name] then fail('mô hình không có đầu ra %s', tostring(name)) end local t if is_tensor(spec) or is(spec, Str) then t = spec elseif type(spec) == 'table' and spec.shape then t = O.tensor(spec.type or spec.data_type or 'float32', spec.shape) or fail('spec không hợp lệ') elseif spec ~= nil and not (type(spec) == 'table' and (spec.mode == 'device' or spec.mode == 'cpu')) then fail('bind_output: spec không hợp lệ') end
    for _, o in ipairs(x.o) do if o[1] == name then o[2] = t return t or true end end x.o[#x.o + 1] = { name, t } return t or true
  end)
  function Binding:clear_inputs() hidden[self].i = {} return true end function Binding:clear_outputs() hidden[self].o, hidden[self].r = {}, {} return true end
  function Binding:synchronize_inputs() return true end function Binding:synchronize_outputs() return true end
  function Binding:get_outputs() local r = {} for k, v in pairs(hidden[self].r) do r[k] = v end return r end
  return O
end
return onnx
