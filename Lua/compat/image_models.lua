-- Modules around recognition: image.tess_ocr, ddddocr, captcha_recognizer, yolo_backend_common. Written from their names, their messages and the public documentation of the open source projects
-- they are named after. The ONNX models are files of the user, as in the original.
-- E = { image =, is =, cv = function() -> image.cv, chars = function() -> two texts of ddddocr_chars.lua }
local E = ...
local image, is_image, floor, max, min = E.image, E.is, math.floor, math.max, math.min
local MODULES = {}

-- ---------- helpers other scripts load as "yolo_backend_common" ----------
local C = {} MODULES.yolo_backend_common = C
function C.clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
function C.clone_array(t) local o = {} for i, v in ipairs(t or {}) do o[i] = v end return o end
function C.shallow_copy_table(t) local o = {} for k, v in pairs(t or {}) do o[k] = v end return o end
function C.contains_null_byte(s) return type(s) == 'string' and s:find('\0', 1, true) ~= nil end
function C.ends_with(s, tail) return type(s) == 'string' and type(tail) == 'string' and s:sub(-#tail) == tail and #s >= #tail end
function C.file_exists(p) if type(p) ~= 'string' or C.contains_null_byte(p) then return false end return file.exists(p) == 'file' end
function C.parent_dir(p) if type(p) ~= 'string' then return nil end local d = p:gsub('/+$', ''):match('^(.*)/[^/]*$') if d == '' then return '/' end return d end
function C.split_lines(s) local o = {} for l in ((s or ''):gsub('\r\n?', '\n') .. '\n'):gmatch('(.-)\n') do o[#o + 1] = l end if o[#o] == '' then o[#o] = nil end return o end
function C.push_unique(list, seen, v) if type(list) ~= 'table' or v == nil then return end seen = seen or {} if seen[v] then return end for _, x in ipairs(list) do if x == v then seen[v] = true return end end seen[v] = true list[#list + 1] = v end
function C.load_nonempty_lines_from_file(p, trim) local s, e = file.reads(p) if not s then error(('cannot read %s: %s'):format(tostring(p), tostring(e)), 2) end local o = {} for _, l in ipairs(C.split_lines(s)) do if trim ~= false then l = l:match('^%s*(.-)%s*$') end if l ~= '' then o[#o + 1] = l end end return o end
function C.load_class_names_from_file(p)
  local lines = C.load_nonempty_lines_from_file(p) local names, inside = {}, false
  for _, l in ipairs(lines) do local i, n = l:match('^(%d+)%s*:%s*(.+)$') if l:match('^names%s*:') then inside = true local list = l:match('%[(.*)%]') if list then names = {} for x in list:gmatch('[^,]+') do names[#names + 1] = x:match([[^%s*['"]?(.-)['"]?%s*$]]) end return names end elseif inside and i then names[tonumber(i) + 1] = n:match([[^['"]?(.-)['"]?$]]) elseif inside and l:match('^%- ') then names[#names + 1] = l:match([[^%-%s*['"]?(.-)['"]?$]]) end end      -- data.yaml of a training run
  return #names > 0 and names or lines
end
function C.normalize_class_names(v) if v == nil then return nil end if type(v) == 'string' then return C.load_class_names_from_file(v) end if type(v) ~= 'table' then error('class names: table or file path expected', 2) end if v[1] == nil and v[0] ~= nil then local o = {} local i = 0 while v[i] ~= nil do o[i + 1] = v[i] i = i + 1 end return o end return C.clone_array(v) end
function C.resolve_class_names(names, path, ...) if names ~= nil then return C.normalize_class_names(names) end for _, p in ipairs { path, ... } do if C.file_exists(p) then return C.load_class_names_from_file(p) end end return nil end
local TASK = { detect = 'detect', detection = 'detect', classify = 'classify', cls = 'classify', classification = 'classify', segment = 'segment', seg = 'segment', segmentation = 'segment', pose = 'pose', keypoint = 'pose', obb = 'obb' }
function C.normalize_task(v, default) if v == nil then v = default or 'detect' end return TASK[tostring(v):lower()] or error('unsupported task: ' .. tostring(v), 2) end
local EP = { cpu = 'cpu', cpuexecutionprovider = 'cpu', coreml = 'coreml', coremlexecutionprovider = 'coreml' }
function C.normalize_provider_list(v) if v == nil then return { 'cpu' } end if type(v) == 'string' then v = { v } end local o, seen = {}, {} for _, p in ipairs(v) do C.push_unique(o, seen, EP[tostring(p):lower()] or tostring(p):lower()) end return #o > 0 and o or { 'cpu' } end
function C.provider_list_contains(list, name) for _, p in ipairs(type(list) == 'table' and list or {}) do if EP[tostring(p):lower()] == EP[tostring(name):lower()] and EP[tostring(p):lower()] then return true end end return false end
C.available_provider_names_contains = C.provider_list_contains
function C.build_ort_session_options(o, providers, threads) o = type(o) == 'table' and o or {} return { providers = C.normalize_provider_list(providers or o.providers or o.provider), fallback_to_cpu = o.fallback_to_cpu ~= false, graph_optimization_level = o.graph_optimization_level or 'all', intra_op_num_threads = threads or o.intra_op_num_threads or 1 } end
function C.build_ort_model_info(session, task, names) return { task = C.normalize_task(task), class_names = names, input_names = session:input_names(), output_names = session:output_names(), input = session:input_info(1), output = session:output_info(1), metadata = session:metadata() } end
local function roots(...) local o, seen = {}, {} for i = 1, select('#', ...) do local d = (select(i, ...)) if type(d) == 'table' then for _, x in ipairs(d) do C.push_unique(o, seen, x) end elseif type(d) == 'string' and d ~= '' then C.push_unique(o, seen, d) end end return o end
C.build_search_roots, C.build_label_search_roots = roots, roots
function C.resolve_named_resource(name, dirs, tails) if type(name) ~= 'string' then return nil end if C.file_exists(name) then return name end for _, d in ipairs(dirs or {}) do for _, t in ipairs(type(tails) == 'table' and tails or { '' }) do local p = d .. '/' .. name .. t if C.file_exists(p) then return p end end end return nil end
function C.resolve_label_path(presets, name, dirs) local p = presets[name] or name return C.resolve_named_resource(p, dirs) end
function C.parse_classify_options(o) o = type(o) == 'table' and o or {} return { topk = o.topk or 5, return_logits = o.return_logits == true } end
function C.parse_detect_options(o, conf, iou, top, aware) o = type(o) == 'table' and o or {} return { conf_threshold = o.conf_threshold or o.conf or conf, iou_threshold = o.iou_threshold or o.iou or iou, max_detections = o.max_detections or o.max_det or top, class_aware = (function() if o.class_aware ~= nil then return o.class_aware end if o.agnostic_nms ~= nil then return not o.agnostic_nms end if aware ~= nil then return aware end return true end)() } end
function C.copy_decoder_schema_overrides(to, from, keys) for i = 1, #keys do local k = keys[i] if from[k] ~= nil then to[k] = from[k] end end return to end
function C.build_decoder_schema(o, task, names, info) local s = { task = C.normalize_task(o.task or task) } if names then s.num_classes = #names end local out = info and info.output if out and out.shape then s.output_shape = out.shape end return C.copy_decoder_schema_overrides(s, o, { 'num_classes', 'num_keypoints', 'keypoint_dims', 'layout', 'box_format', 'has_objectness', 'score_activation', 'strides', 'reg_max' }) end
local function field(b) if b.x1 or b[1] then return b.x1 or b[1], b.y1 or b[2], b.x2 or b[3], b.y2 or b[4] end return b.x, b.y, b.x + b.width, b.y + b.height end
function C.clip_box(box, w, h) local a, b, c, d = field(box) return { C.clamp(a, 0, w), C.clamp(b, 0, h), C.clamp(c, 0, w), C.clamp(d, 0, h) } end
function C.scale_box_to_original(box, m) local a, b, c, d = field(box) local sx, sy, ox, oy = m.scale_x or m.ratio or 1, m.scale_y or m.ratio or 1, m.offset_x or m.pad_left or 0, m.offset_y or m.pad_top or 0 return C.clip_box({ (a - ox) / sx, (b - oy) / sy, (c - ox) / sx, (d - oy) / sy }, m.src_width or math.huge, m.src_height or math.huge) end
function C.flatten_tensor_to_vector(t) return t:to_table() end
function C.obb_points_from_xywhr(x, y, w, h, r) local c, s = math.cos(r), math.sin(r) local ax, ay, bx, by = w / 2 * c, w / 2 * s, -h / 2 * s, h / 2 * c return { { x = x + ax + bx, y = y + ay + by }, { x = x + ax - bx, y = y + ay - by }, { x = x - ax - bx, y = y - ay - by }, { x = x - ax + bx, y = y - ay + by } } end
function C.bounds_from_points(points, w, h) local l, t, r, b = math.huge, math.huge, -math.huge, -math.huge for i = 1, #points do local p = points[i] local x, y = p.x or p[1], p.y or p[2] l, t, r, b = min(l, x), min(t, y), max(r, x), max(b, y) end if w and h then return C.clip_box({ l, t, r, b }, w, h) end return { l, t, r, b } end
function C.enrich_detection(det, names, base) local a, b, c, d = field(det.box or det) det.x, det.y, det.width, det.height, det.center_x, det.center_y = a, b, c - a, d - b, (a + c) / 2, (b + d) / 2 if names and det.class_id then det.class_name = names[det.class_id + (base or 1)] end return det end
function C.enrich_obb_detection(det, names, base) det.points = det.points or C.obb_points_from_xywhr(table.unpack(det.box)) det.bounds = C.bounds_from_points(det.points) if names and det.class_id then det.class_name = names[det.class_id + (base or 1)] end return det end
function C.resolve_image_object(v)
  if is_image(v) and not v:is_destroyed() then return v end
  if type(v) == 'string' and v ~= '' then
    local im if not C.contains_null_byte(v) and #v < 4096 and C.file_exists(v) then im = image.load_file(v) end if not im and (C.contains_null_byte(v) or v:sub(1, 4) == '\x89PNG' or v:sub(1, 2) == '\xff\xd8') then im = image.load_data(v) end
    if not im then local body = v:match('^data:[^,]*;base64,(.*)$') or v if #body > 32 and not body:find('[^%w+/=%s]') then local ok, raw = pcall(utils.base64_decode, (body:gsub('%s', ''))) if ok and raw then im = image.load_data(raw) end end end if im then return im end
  end
  error('image load failed: expected path, bytes, base64 or image object', 2)
end
function C.resolve_image_input(v) local im = C.resolve_image_object(v) local w, h = im:size() return im, w, h, not rawequal(im, v) end

-- ---------- image.tess_ocr ----------
MODULES['image.tess_ocr'] = { _AUTHOR = 'XXTouch', _VERSION = '1.2', _TESSERACT_VERSION = '3.02.02',      -- that version, third_party/tesseract
  tess_ocr = function(im, ...) if not is_image(im) then error(("bad argument #1 to 'image.tess_ocr.tess_ocr' (image_object expected, got %s)"):format(im == nil and 'no value' or type(im)), 2) end return im:tess_ocr(...) end }

-- ---------- ddddocr ----------
-- common_old.onnx (common.onnx with `beta`) reads text, common_det.onnx finds places. Pictures are prepared and answers read the way of the open source project they belong to (MIT, third_party/ddddocr).
-- Where no text model is found the original stops; here Apple Vision reads the text then.
local D = { AUTHOR = 'XXTouch', VERSION = '0.1.4' } MODULES.ddddocr = D
function D.version() return D.VERSION end
local COLORS = { red = { { 0, 50, 50, 10, 255, 255 }, { 170, 50, 50, 180, 255, 255 } }, orange = { { 10, 50, 50, 25, 255, 255 } }, yellow = { { 20, 50, 50, 40, 255, 255 } }, green = { { 40, 50, 50, 80, 255, 255 } }, cyan = { { 80, 50, 50, 100, 255, 255 } }, blue = { { 100, 50, 50, 130, 255, 255 } }, purple = { { 130, 50, 50, 170, 255, 255 } },
  black = { { 0, 0, 0, 180, 255, 50 } }, white = { { 0, 0, 200, 180, 30, 255 } }, gray = { { 0, 0, 50, 180, 30, 200 } } }      -- hue 0..180, saturation, value: from, to
function D.available_colors() local o = {} for k in pairs(COLORS) do o[#o + 1] = k end table.sort(o) return o end
local function only_colors(im, list)                                                            -- everything else becomes white
  local cv, m = E.cv(), nil local a = cv.from_image(im) local hsv = cv.cvt_color(a, 'rgba2hsv') for _, c in ipairs(type(list) == 'string' and { list } or list) do for _, r in ipairs(type(c) == 'table' and { c } or COLORS[c] or error('ddddocr: unknown color ' .. tostring(c), 3)) do local one = cv.in_range(hsv, { r[1], r[2], r[3] }, { r[4], r[5], r[6] }) m = m and cv.bitwise_or(m, one) or one end end return cv.to_image(cv.set_to(a, 0xffffff, cv.bitwise_not(m)))
end
local RANGES = { [0] = '0123456789', 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789abcdefghijklmnopqrstuvwxyz', '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ' }
local function ort() return require 'onnxruntime' end
local function glyphs(s) local o = {} for _, c in utf8.codes(s) do o[#o + 1] = utf8.char(c) end return o end
local known = {} local function charset(beta) local i = beta and 2 or 1 if not known[i] then local t = glyphs((select(i, E.chars()))) table.insert(t, 1, '') if beta then t[1174] = "''" end known[i] = t end return known[i] end
-- A model of the user: the path given, else the name in the folders given and in those of the scripts' home.
local function find_model(o, name)
  local home = tostring(XXT_HOME_PATH or '') local dirs = {} for _, k in ipairs { 'model_dir', 'root_dir', 'resource_dir', 'base_dir' } do if type(o[k]) == 'string' then dirs[#dirs + 1] = o[k] end end
  for _, d in ipairs { '/models/ddddocr', '/models', '/lua/ddddocr', '/lua/models', '/lua', '/lua/scripts', '' } do dirs[#dirs + 1] = home .. d end for _, d in ipairs(dirs) do if C.file_exists(d .. '/' .. name) then return d .. '/' .. name end end
end
local Reader = {} Reader.__index = Reader Reader.__tostring = function(s) return 'ddddocr{' .. s.mode .. '}' end
local WANT = 'ddddocr.new 期望 table 参数'
function D.new(o)
  if o == nil then o = {} elseif type(o) ~= 'table' then error(WANT, 2) end local own = o.import_onnx_path or o.model_path local det = o.det and not own local ocr = o.ocr ~= false and not det
  local r = setmetatable({ mode = own and 'custom' or det and 'det' or ocr and 'ocr' or 'slide', closed = false, device_id = o.device_id or 0, model_info = {}, output_names = {}, _lang = o.lang or 'en-US' }, Reader)
  if r.mode == 'slide' then return r end local path = own or find_model(o, det and 'common_det.onnx' or o.beta and 'common.onnx' or 'common_old.onnx')
  if not path then if ocr then return r end error('resource not found: common_det.onnx', 2) end if not C.file_exists(path) then error('resource not found: ' .. tostring(path), 2) end
  if own then local list = o.charsets_path or o.charset_path if not list then error('ddddocr.new: charsets_path expected', 2) end local text, e = file.reads(list) if not text then error('resource not found: ' .. tostring(list), 2) end local info = json.decode(text) if type(info) ~= 'table' or type(info.charset) ~= 'table' then error('ddddocr.new: charset file expected', 2) end r._set, r.model_info = info.charset, { word = info.word and true or false, image = info.image or { -1, 64 }, channel = info.channel or 1 }
  elseif not det then r._set = charset(o.beta) end
  local s, e = ort().session(path, { providers = C.normalize_provider_list(o.providers or o.provider), intra_op_num_threads = o.intra_op_num_threads }) if not s then error('ddddocr.new: ' .. tostring(e), 2) end r._s, r.output_names = s, s:output_names() return r
end
function Reader:set_ranges(r)
  if self.mode == 'det' or self.mode == 'slide' then error('目标检测模式不支持字符集Settings', 2) end local list
  if r == 7 then local gone = {} for c in RANGES[6]:gmatch '.' do gone[c] = true end list = {} for _, c in ipairs(self._set or {}) do if not gone[c] and c ~= '' then list[#list + 1] = c end end
  elseif math.type(r) == 'integer' then list = glyphs(RANGES[r] or error('ddddocr: charset range 0..7', 2)) elseif type(r) == 'string' then list = glyphs(r) elseif type(r) == 'table' then list = C.clone_array(r) else error('ddddocr: charset range expected', 2) end
  self._only = list return self
end
local function by_vision(self, im, o)                                                          -- no model file: one line of text without spaces, engine Apple Vision
  local w, h = im:size() if h < 64 then local k = max(1, floor(64 / h + 0.5)) im = im:resize_copy(w * k, h * k) end local text, rows = im:ocr_text { engine = 'text', lang = self._lang, white_list = self._only and table.concat(self._only) } if not text then error('ddddocr: ' .. tostring(rows), 2) end text = text:gsub('%s+', '') if o.probability then local p = 0 for _, r in ipairs(rows) do p = p + r.confidence / 100 / #rows end return { text = text, confidence = p } end return text
end
-- One character for each run of the same column, column 0 is nothing.
local function spelled(best, set) local out, last = {}, 0 for _, c in ipairs(best) do if c ~= last and c ~= 0 then out[#out + 1] = set[c + 1] or '' end last = c end return table.concat(out) end
function Reader:classification(v, o)
  if self.mode == 'slide' or self.mode == 'det' then error('当前recognitionType不支持文字recognition', 2) end o = type(o) == 'table' and o or {} local im = C.resolve_image_object(v) local list = o.colors or o.color_filter if list then im = only_colors(im, list) end if not self._s then return by_vision(self, im, o) end
  local w, h = im:size() local W, H, info = floor(w * 64 / h), 64, self.model_info local own, given = self.mode == 'custom', { layout = 'nchw', channel_order = 'gray', scale = 1 / 255, mean = .5, std = .5 }
  if own then local a, b = info.image[1], info.image[2] W, H = a, b if a == -1 then W, H = info.word and b or floor(w * b / h), b end if info.channel == 1 then given.mean, given.std = .456, .224 else given.channel_order, given.mean, given.std = 'rgb', { .485, .456, .406 }, { .229, .224, .225 } if o.png_fix then given.alpha_mode = 'white' end end end given.width, given.height = max(1, W), H
  local t = assert(ort().tensor_from_image(im, given)) local r, e = self._s:run { t } if not r then error('ddddocr: ' .. tostring(e), 2) end
  if own and info.word then local s = {} for i, c in ipairs(r[2]:to_table()) do s[i] = self._set[floor(c) + 1] or '' end return table.concat(s) end
  local out = r[1] local shape = out:shape() if own and not out:type():find 'float' then return spelled(out:to_table(), self._set) end if #shape == 3 and shape[2] == 1 then out = out:squeeze(2) elseif #shape == 3 then out = out:squeeze(1) end
  local best = out:argmax(2):to_table() for i, c in ipairs(best) do best[i] = c - 1 end if not o.probability then return spelled(best, self._set) end
  local p = out:softmax(2):to_table() local n = #p // #best local rows, only, at = {}, self._only, {} if only then only = C.clone_array(only) only[#only + 1] = '' local place = {} for i, c in ipairs(self._set) do place[c] = i end for i, c in ipairs(only) do at[i] = place[c] or 0 end end
  for i = 1, #best do local q = {} if only then for k, c in ipairs(at) do q[k] = c > 0 and p[(i - 1) * n + c] or -1 end else table.move(p, (i - 1) * n + 1, i * n, 1, q) end rows[i] = q end return { charsets = only or self._set, probability = rows, text = spelled(best, self._set) }
end
Reader.ocr = Reader.classification
-- YOLOX, 416 x 416, blue first, amounts 0..255: places with a score above 0.1, best first, those that overlap one before by more than 0.45 (counting whole pixels) are left out -> { { left, top, right, bottom }, … }
function Reader:detection(v)
  if self.mode ~= 'det' then error('当前recognitionType不支持目标检测', 2) end local im = C.resolve_image_object(v) local w, h = im:size() local k = min(416 / w, 416 / h)
  local cv = E.cv() local m = cv.copy_make_border(cv.resize(cv.cvt_color(im:cv_to_mat(), 'bgra2bgr'), floor(w * k), floor(h * k), 'linear'), 0, 416 - floor(h * k), 0, 416 - floor(w * k), 'constant', { 114, 114, 114 })
  local r, e = self._s:run { assert(ort().tensor_from_cv_mat(m, { layout = 'nchw', channel_order = 'bgr' })) } if not r then error('ddddocr: ' .. tostring(e), 2) end
  local d, n, list = r[1]:to_table(), 0, {} for _, s in ipairs { 8, 16, 32 } do local g = 416 // s for y = 0, g - 1 do for x = 0, g - 1 do local p = d[n + 5] * d[n + 6] if p > .1 then local cx, cy, a, b = (d[n + 1] + x) * s, (d[n + 2] + y) * s, math.exp(d[n + 3]) * s, math.exp(d[n + 4]) * s list[#list + 1] = { (cx - a / 2) / k, (cy - b / 2) / k, (cx + a / 2) / k, (cy + b / 2) / k, p, #list } end n = n + 6 end end end
  table.sort(list, function(a, b) if a[5] ~= b[5] then return a[5] > b[5] end return a[6] > b[6] end) local kept, out = {}, {}
  for _, b in ipairs(list) do local free = true for _, a in ipairs(kept) do local i = max(0, min(a[3], b[3]) - max(a[1], b[1]) + 1) * max(0, min(a[4], b[4]) - max(a[2], b[2]) + 1) if i / ((a[3] - a[1] + 1) * (a[4] - a[2] + 1) + (b[3] - b[1] + 1) * (b[4] - b[2] + 1) - i) > .45 then free = false break end end if free then kept[#kept + 1] = b end end
  local function whole(x) return x < 0 and 0 or x // 1 | 0 end for i, b in ipairs(kept) do out[i] = { whole(b[1]), whole(b[2]), min(whole(b[3]), w), min(whole(b[4]), h) } end return out
end
Reader.det, Reader.detect = Reader.detection, Reader.detection
function Reader:get_charset() if self.mode == 'det' or self.mode == 'slide' then error('目标检测模式不支持字符集获取', 2) end return C.clone_array(self._set or {}) end function Reader:get_model_info() return self.model_info end
function Reader:close() if self._s then self._s:close() self._s = nil end self.closed = true end
-- Where the piece fits -> { target_x, target_y (the middle of it), target = { the same two }, confidence }, as measured on the original. Edges of both pictures are compared, with `simple` their brightness.
local function middle(x, y, p) return { target_x = x, target_y = y, target = { x, y }, confidence = p } end
function D.slide_match(target, background, simple)
  local piece, back = C.resolve_image_object(target), C.resolve_image_object(background) local cv = E.cv() local pw, ph = piece:size() local w, h = back:size() if pw > w or ph > h then return middle(pw // 2, ph // 2, 0.0) end
  local function best(a, b) local r = cv.min_max_loc(cv.match_template(a, b, 'ccoeff_normed')) return r.max_loc, r.max_val end
  if simple then local at, p = best(cv.cvt_color(back, 'bgra2gray'), cv.cvt_color(piece, 'bgra2gray')) return middle(at.x + pw // 2, at.y + ph // 2, p) end
  local edges = cv.canny(piece, 100, 200) local at, p if cv.count_non_zero(edges) > 0 then at, p = best(cv.canny(back, 100, 200), edges) else at, p = best(cv.from_image(back), cv.from_image(piece)) end      -- a piece without edges: compare the pixels
  return middle(at.x + pw // 2, at.y + ph // 2, p)
end
-- The middle of the largest place that differs between a picture with the gap and the full one
function D.slide_comparison(target, background)
  local a, b = C.resolve_image_object(target), C.resolve_image_object(background) local w, h = a:size() local W, H = b:size() if w ~= W or h ~= H then error('slide_comparison 要求两张图片尺寸一致', 2) end local cv = E.cv()
  local k = cv.get_structuring_element('rect', 3, 3) local on = cv.morphology_ex(cv.morphology_ex(cv.threshold(cv.absdiff(cv.cvt_color(a, 'bgra2gray'), cv.cvt_color(b, 'bgra2gray')), 30, 255), 'close', k), 'open', k)
  local most, r = -1, nil for _, c in ipairs(cv.find_contours(on, 'external', 'simple')) do local s = cv.contour_area(c) if s > most then most, r = s, cv.bounding_rect(c) end end
  if not r then return middle(0, 0, 0.0) end return middle(r.x + r.width // 2, r.y + r.height // 2, 1.0)
end

-- ---------- captcha_recognizer ----------
-- slider.onnx is a file of the user, as in the original (a YOLO segmentation model, 640 x 640, one class); a Core ML model of the same kind that ends in boxes will do too.
local R = { AUTHOR = 'XXTouch', VERSION = '0.1.3' } MODULES.captcha_recognizer = R
function R.version() return R.VERSION end
function R.providers() return ort().providers() end
local Slider = {} Slider.__index = Slider
function R.new(o)
  if o == nil then o = {} elseif type(o) ~= 'table' then error('captcha_recognizer.new 期望 table 参数', 2) end local path = o.model_path
  if path ~= nil then if not file.exists(path) then error('modelFile不存在: ' .. tostring(path), 2) end
  else for _, n in ipairs { 'slider.onnx', 'slider.mlmodelc', 'slider.mlpackage', 'slider.mlmodel' } do if not path and type(o.model_dir) == 'string' and file.exists(o.model_dir .. '/' .. n) then path = o.model_dir .. '/' .. n end end path = path or find_model({}, 'slider.onnx') or find_model({}, 'captcha_recognizer/slider.onnx') end
  if not path then error('未找到 slider.onnx，请通过 model_path 或 model_dir 指定modelPath', 2) end local r = setmetatable({ closed = false, _least = o.conf_threshold or o.conf or 0.5, _over = o.iou_threshold or o.iou or 0.8 }, Slider)
  if path:lower():match('%.ml') then local e if not path:match('%.mlmodelc/?$') then local made, why = coreml.compile_model(path) if not made then error('captcha_recognizer: ' .. tostring(why), 2) end path = made end r._r, e = coreml.new_vision_request { compiled_model_path = path, compute_units = o.compute_units } if not r._r then error('captcha_recognizer: ' .. tostring(e), 2) end return r end
  local e r._s, e = ort().session(path, { providers = C.normalize_provider_list(o.providers or o.provider), intra_op_num_threads = o.intra_op_num_threads }) if not r._s then error('captcha_recognizer: ' .. tostring(e), 2) end return r
end
function R.Slider(o) if type(o) ~= 'table' then o = { model_path = o } end return R.new(o) end
-- -> { { left, top, right, bottom, score, coefficients of the mask }, … }, best first, places on the picture; the prototypes
local function pieces(self, im, least, over)
  local w, h = im:size() local lib = ort() local t, m = lib.tensor_from_image(im, { width = 640, height = 640, layout = 'nchw', channel_order = 'rgb', scale = 1 / 255, resize_mode = 'letterbox', pad_color = 0x727272 }) if not t then error('captcha_recognizer: ' .. tostring(m), 3) end
  local r, e = self._s:run { t } if not r then error('captcha_recognizer: ' .. tostring(e), 3) end local rows = r[1]:squeeze(1) if rows:shape()[1] < rows:shape()[2] then rows = rows:transpose { 2, 1 } end
  local score = rows:select(2, 5):to_table() local list = {} for i, s in ipairs(score) do if s > least then list[#list + 1] = { i, s } end end if #list == 0 then return {} end table.sort(list, function(a, b) return a[2] > b[2] end) local found = {}
  for _, q in ipairs(list) do
    local v = rows:select(1, q[1]):to_table() local x, y, a, b = v[1], v[2], v[3] / 2, v[4] / 2 local box = { x - a, y - b, x + a, y + b, q[2] } local free = true
    for _, k in ipairs(found) do local i = max(0, min(k[3], box[3]) - max(k[1], box[1])) * max(0, min(k[4], box[4]) - max(k[2], box[2])) if i / ((k[3] - k[1]) * (k[4] - k[2]) + (box[3] - box[1]) * (box[4] - box[2]) - i) > over then free = false break end end
    if free then box[6] = table.move(v, 6, #v, 1, {}) found[#found + 1] = box end
  end
  for _, b in ipairs(found) do b.raw = { b[1], b[2], b[3], b[4] } b[1], b[3] = C.clamp((b[1] - m.offset_x) / m.ratio, 0, w), C.clamp((b[3] - m.offset_x) / m.ratio, 0, w) b[2], b[4] = C.clamp((b[2] - m.offset_y) / m.ratio, 0, h), C.clamp((b[4] - m.offset_y) / m.ratio, 0, h) end return found, r[2]
end
local function least_x(l) local k = 1 for i = 2, #l do if l[i][1] < l[k][1] then k = i end end return k end
local function answer(b) if not b then return {}, 0.0 end return { b[1], b[2], b[3], b[4] }, b[5] end
-- The gap: of the places beside the leftmost one (the piece) the one at the same height, of several the one with the most similar outline.
function Slider:identify(v, o)
  o = type(o) == 'table' and o or {} local im, least, over = C.resolve_image_object(v), o.conf_threshold or o.conf or self._least, o.iou_threshold or o.iou or self._over
  if self._r then local rows, e = self._r:predict(im) if not rows then return nil, e end local best, box = 0.0, {} for _, d in ipairs(rows) do local c = (d.confidence or 0) / 100 if c >= least and c > best and d.x then best, box = c, { d.x, d.y, d.x + d.w, d.y + d.h } end end return box, best end
  local all, proto = pieces(self, im, least, over) if #all < 2 then return answer(all[1]) end local at = least_x(all) local piece, rest, near = all[at], {}, {} for i, b in ipairs(all) do if i ~= at then rest[#rest + 1] = b end end
  for _, b in ipairs(rest) do local i = max(0, min(piece[4], b[4]) - max(piece[2], b[2])) if i / ((piece[4] - piece[2]) + (b[4] - b[2]) - i) > .85 then near[#near + 1] = b end end if #near == 0 then near = rest end if #near == 1 then return answer(near[1]) end
  local n, data, boxes, lib = #piece[6], {}, {}, ort() table.insert(near, 1, piece) for _, b in ipairs(near) do for _, c in ipairs(b[6]) do data[#data + 1] = c end for k = 1, 4 do boxes[#boxes + 1] = b.raw[k] end end
  local masks = assert(lib.proto_masks(proto, lib.tensor('float32', { #near, n }, data), lib.tensor('float32', { #near, 4 }, boxes), 640, 640)) local best, pick = 0, 2 for i = 2, #near do local s = lib.mask_iou(masks[1], masks[i], { compare_size = 64 }) or 0 if s > best then best, pick = s, i end end return answer(near[pick])
end
-- The place farthest to the left: its left side and the score
function Slider:identify_offset(v, o) o = type(o) == 'table' and o or {} if self._r then local b, c = self:identify(v, o) return b and b[1] or 0, c end local all = pieces(self, C.resolve_image_object(v), o.conf_threshold or o.conf or self._least, o.iou_threshold or o.iou or self._over) if #all == 0 then return 0, 0.0 end local b = all[least_x(all)] return b[1], b[5] end
function Slider:close() if self._r then self._r:close() elseif self._s then self._s:close() end self._r, self._s, self.closed = nil, nil, true end
return MODULES
