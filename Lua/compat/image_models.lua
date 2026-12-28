-- Modules around recognition: image.tess_ocr, ddddocr, captcha_recognizer, yolo_backend_common. Written from their names, their messages and the public documentation of the open source projects
-- they are named after. The ONNX models are files of the user, as in the original.
-- E = { image =, is =, cv = function() -> image.cv }
local E = ...
local image, is_image, floor, max, min = E.image, E.is, math.floor, math.max, math.min
local MODULES = {}

-- ---------- helpers other scripts load as "yolo_backend_common" ----------
local C = {} MODULES.yolo_backend_common = C
-- The answers are those of 1.3.8-20261225 (28 Dec 2026, tests/compat/matrix_yolocommon.lua). A meta table is { offset_x, offset_y, scale_x, scale_y, src_width, src_height }.
function C.clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
function C.clone_array(t) local o = {} if t then for i = 1, #t do o[i] = t[i] end end return o end
function C.shallow_copy_table(t) local o = {} for k, v in pairs(t or {}) do o[k] = v end return o end
function C.contains_null_byte(s) return type(s) == 'string' and s:find('\0', 1, true) ~= nil end
function C.ends_with(s, tail) return type(s) == 'string' and type(tail) == 'string' and s:sub(-#tail) == tail and #s >= #tail end
function C.file_exists(p) if type(p) ~= 'string' or p == '' or C.contains_null_byte(p) then return false end return file.exists(p) end      -- 'file', 'directory' or false and the reason
function C.parent_dir(p) if type(p) ~= 'string' then return nil end local d = p:gsub('/+$', ''):match('^(.*)/[^/]*$') if d == '' then return '/' end return d end
function C.split_lines(s) local o = {} for l in ((s or ''):gsub('\r\n?', '\n') .. '\n'):gmatch('(.-)\n') do o[#o + 1] = l end if o[#o] == '' then o[#o] = nil end return o end
function C.push_unique(list, seen, v) if v == nil or seen[v] then return end seen[v] = true list[#list + 1] = v end
function C.load_nonempty_lines_from_file(p, what)
  local s = file.reads(p) local o = {} for _, l in ipairs(C.split_lines(s)) do l = l:match('^%s*(.-)%s*$') if l ~= '' then o[#o + 1] = l end end
  if #o == 0 then error(('%s file is empty: %s'):format(tostring(what), p)) end return o
end
function C.load_class_names_from_file(p)
  local lines = C.load_nonempty_lines_from_file(p, 'class_names') local names, inside = {}, false
  for _, l in ipairs(lines) do local i, n = l:match('^(%d+)%s*:%s*(.+)$') if l:match('^names%s*:') then inside = true local list = l:match('%[(.*)%]') if list then names = {} for x in list:gmatch('[^,]+') do names[#names + 1] = x:match([[^%s*['"]?(.-)['"]?%s*$]]) end return names end elseif inside and i then names[tonumber(i) + 1] = n:match([[^['"]?(.-)['"]?$]]) elseif inside and l:match('^%- ') then names[#names + 1] = l:match([[^%-%s*['"]?(.-)['"]?$]]) end end      -- data.yaml of a training run
  return #names > 0 and names or lines
end
function C.normalize_class_names(v)                                       -- a list from 1, or a table numbered from 0; only texts are names, a table without any is no table of names
  if v == nil then return nil end if type(v) == 'string' then error('class_names string should be resolved before normalize_class_names') end if type(v) ~= 'table' then error('class_names must be a table') end
  local o = {} if v[1] ~= nil then for i, n in ipairs(v) do if type(n) ~= 'string' then break end o[i] = n end
  else for k, n in pairs(v) do if math.type(k) == 'integer' and k >= 0 and type(n) == 'string' then o[k + 1] = n end end end
  if next(o) == nil then return nil end return o
end
function C.resolve_class_names(path, names, ...) if type(names) == 'table' then return C.normalize_class_names(names) end for _, p in ipairs { names or false, path or false, ... } do if C.file_exists(p) == 'file' then return C.load_class_names_from_file(p) end end return nil end
local TASK = { detect = 'detect', detection = 'detect', classify = 'classify', cls = 'classify', classification = 'classify', obb = 'obb' }
function C.normalize_task(v, default) if v == nil then v = default or 'detect' end return TASK[tostring(v):lower()] or error('unsupported yolo task: ' .. tostring(v)) end
function C.normalize_provider_list(v)
  if v == nil then return { 'cpu' } end if type(v) == 'string' then if v == '' then error('providers must not be an empty string') end return { v } end if type(v) ~= 'table' then error('providers must be a string or string array') end
  local o = {} for i = 1, #v do if type(v[i]) ~= 'string' or v[i] == '' then error(('providers[%d] must be a non-empty string'):format(i)) end o[i] = v[i] end if #o == 0 then error('providers must not be empty') end return o
end
function C.provider_list_contains(list, name) for _, p in ipairs(type(list) == 'table' and list or {}) do if p == name then return true end end return false end
function C.available_provider_names_contains(list, name) return C.provider_list_contains(list, name) end
function C.build_ort_session_options(o, _, defaults)
  o, defaults = o or {}, defaults or {} local threads, fall = o.threads, o.fallback_to_cpu
  return { intra_op_num_threads = threads or defaults.intra_op_num_threads or 1, graph_optimization_level = defaults.graph_optimization_level or 'all', fallback_to_cpu = fall ~= false, providers = C.normalize_provider_list(o.providers) }
end
function C.build_ort_model_info(path, session, options, used_coreml, more)      -- options: what build_ort_session_options gave; more: further fields
  local ins, outs = session:input_names(), session:output_names() local info = { model_path = path, input_name = ins[1], outputs = {}, providers = C.clone_array(options and options.providers or { 'cpu' }), used_coreml = used_coreml and true or false }
  info.input_shape = C.clone_array(session:input_info(1).shape) for i = 1, #outs do info.outputs[i] = { name = outs[i], shape = C.clone_array(session:output_info(i).shape) } end if more then for k, v in pairs(more) do info[k] = v end end return info
end
local function roots(...) local o, seen = {}, {} for i = 1, select('#', ...) do local d = (select(i, ...)) if type(d) == 'string' and d ~= '' then C.push_unique(o, seen, d) end end return o end
function C.build_search_roots(options, a, b, first) return roots(first, type(options) == 'table' and options.model_dir, a, b) end
function C.build_label_search_roots(model, first, a, b) return roots(first, C.parent_dir(model), a, b) end
-- (path given | nil, folders, names, required) -> the given path when it is a file, else an error; without one the first of the names in the first folder that has one | nil, an error when required (original, 28 Dec 2026)
function C.resolve_named_resource(explicit_path, dirs, names, required)
  if explicit_path and explicit_path ~= '' then if type(explicit_path) == 'string' and C.file_exists(explicit_path) == 'file' then return explicit_path end error('resource not found: ' .. explicit_path) end
  for _, d in ipairs(dirs or {}) do for _, n in ipairs(names or {}) do local p = d .. '/' .. n if C.file_exists(p) == 'file' then return p end end end
  if required then error('resource not found: ' .. table.concat(names or {}, ' or ')) end return nil
end
-- (name, folders, { name = file }) -> path of the file of that preset | nil: a name that is no preset is not looked for
function C.resolve_label_path(name, dirs, presets) local file = presets[name:lower()] if not file then return nil end return C.resolve_named_resource(nil, dirs, { file }) end
function C.parse_classify_options(o) o = o or {} return { topk = o.topk or 5, apply_softmax = o.apply_softmax or nil, return_logits = o.return_logits == true } end
function C.parse_detect_options(o)
  o = o or {} local all = o.class_agnostic local aware if type(all) == 'boolean' then aware = not all else aware = o.class_aware ~= false end
  return { class_aware = aware, confidence = o.confidence or o.conf, iou = o.iou, class_ids = o.class_ids, max_det = o.max_det }
end
function C.copy_decoder_schema_overrides(to, from, keys) for i = 1, #keys do local k = keys[i] if from[k] ~= nil then to[k] = from[k] end end end
function C.build_decoder_schema(o, options, keys, task_of)                -- the schema named in the options, then single fields of the options
  local s = C.shallow_copy_table(options.decoder_schema) s.task = task_of(o) C.copy_decoder_schema_overrides(s, options, keys) if options.box_indices ~= nil then s.box_indices = C.clone_array(options.box_indices) end return s
end
function C.clip_box(box, w, h) return { C.clamp(box[1], 0, w), C.clamp(box[2], 0, h), C.clamp(box[3], 0, w), C.clamp(box[4], 0, h) } end
function C.scale_box_to_original(box, m) local a, b = (box[1] - m.offset_x) / m.scale_x, (box[2] - m.offset_y) / m.scale_y local c, d = (box[3] - m.offset_x) / m.scale_x, (box[4] - m.offset_y) / m.scale_y return C.clip_box({ a, b, c, d }, m.src_width, m.src_height) end
function C.flatten_tensor_to_vector(t) return t:to_table() end
function C.obb_points_from_xywhr(x, y, w, h, r) local c, s = math.cos(r), math.sin(r) local ax, ay, bx, by = w / 2 * c, w / 2 * s, -h / 2 * s, h / 2 * c return { { x = x + ax + bx, y = y + ay + by }, { x = x + ax - bx, y = y + ay - by }, { x = x - ax - bx, y = y - ay - by }, { x = x - ax + bx, y = y - ay + by } } end
function C.bounds_from_points(points, w, h) local l, t, r, b = math.huge, math.huge, -math.huge, -math.huge for i = 1, #points do local p = points[i] local x, y = C.clamp(p.x, 0, w), C.clamp(p.y, 0, h) p.x, p.y = x, y l, t, r, b = min(l, x), min(t, y), max(r, x), max(b, y) end return { l, t, r, b } end
local function finish(det, box, names) det.box = box det.x1, det.y1, det.x2, det.y2 = box[1], box[2], box[3], box[4] det.width, det.height = box[3] - box[1], box[4] - box[2] if names then det.label = names[det.class_id + 1] end return det end
function C.enrich_detection(det, m, names) local b = C.scale_box_to_original(det.box, m) det.cx, det.cy = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2 return finish(det, b, names) end
function C.enrich_obb_detection(det, m, names)                            -- the centre and the four corners stay inside the picture, box goes round the corners
  det.cx = C.clamp((det.cx - m.offset_x) / m.scale_x, 0, m.src_width) det.cy = C.clamp((det.cy - m.offset_y) / m.scale_y, 0, m.src_height) det.w, det.h = det.w / m.scale_x, det.h / m.scale_y
  local w, h, theta = m.src_width, m.src_height, det.theta det.points = C.obb_points_from_xywhr(det.cx, det.cy, det.w, det.h, theta or 0) return finish(det, C.bounds_from_points(det.points, w, h), names)
end
function C.resolve_image_object(v)
  if is_image(v) and not v:is_destroyed() then return v end
  if type(v) == 'string' and v ~= '' then
    local im if not C.contains_null_byte(v) and #v < 4096 and C.file_exists(v) == 'file' then im = image.load_file(v) end if not im and (C.contains_null_byte(v) or v:sub(1, 4) == '\x89PNG' or v:sub(1, 2) == '\xff\xd8') then im = image.load_data(v) end
    if not im then local body = v:match('^data:[^,]*;base64,(.*)$') or v if #body > 32 and not body:find('[^%w+/=%s]') then local ok, raw = pcall(utils.base64_decode, (body:gsub('%s', ''))) if ok and raw then im = image.load_data(raw) end end end if im then return im end
  end
  error('image load failed: expected path, bytes, base64 or image object', 2)
end
function C.resolve_image_input(v) local im = C.resolve_image_object(v) local w, h = im:size() return im, w, h, not rawequal(im, v) end

-- ---------- image.tess_ocr ----------
MODULES['image.tess_ocr'] = { _AUTHOR = 'XXTouch', _VERSION = '1.2', _TESSERACT_VERSION = '3.02.02',      -- that version, third_party/tesseract
  tess_ocr = function(im, ...) if not is_image(im) then error(("bad argument #1 to 'image.tess_ocr.tess_ocr' (image_object expected, got %s)"):format(im == nil and 'no value' or type(im)), 2) end return im:tess_ocr(...) end }

-- ---------- ddddocr ----------
-- common_old.onnx (common.onnx with `beta`) reads text and wants a file of the same name in .json with its characters: { charset =, word =, image = { width or -1, height }, channel = }. common_det.onnx finds places.
-- The files are those of the open source project sml2h3/ddddocr (MIT). Results compared with the original on both models. Where no text model is found the original stops; here Apple Vision reads then.
local D = { AUTHOR = 'XXTouch', VERSION = '0.1.4' } MODULES.ddddocr = D
function D.version() return D.VERSION end
local EP = { cpu = 'cpu', cpuexecutionprovider = 'cpu', coreml = 'coreml', coremlexecutionprovider = 'coreml' }
local function provider_names(v) if v == nil then return { 'cpu' } end if type(v) == 'string' then v = { v } end local o, seen = {}, {} for _, p in ipairs(v) do C.push_unique(o, seen, EP[tostring(p):lower()] or tostring(p):lower()) end return #o > 0 and o or { 'cpu' } end
local COLORS = { red = { { 0, 50, 50, 10, 255, 255 }, { 170, 50, 50, 180, 255, 255 } }, orange = { { 10, 50, 50, 25, 255, 255 } }, yellow = { { 20, 50, 50, 40, 255, 255 } }, green = { { 40, 50, 50, 80, 255, 255 } }, cyan = { { 80, 50, 50, 100, 255, 255 } }, blue = { { 100, 50, 50, 130, 255, 255 } }, purple = { { 130, 50, 50, 170, 255, 255 } },
  black = { { 0, 0, 0, 180, 255, 50 } }, white = { { 0, 0, 200, 180, 30, 255 } }, gray = { { 0, 0, 50, 180, 30, 200 } } }      -- hue 0..180, saturation, value: from, to
function D.available_colors() local o = {} for k in pairs(COLORS) do o[#o + 1] = k end table.sort(o) return o end
local function only_colors(im, list)                                                            -- everything else becomes white
  local cv, m = E.cv(), nil local a = cv.from_image(im) local hsv = cv.cvt_color(a, 'rgba2hsv') for _, c in ipairs(type(list) == 'string' and { list } or list) do for _, r in ipairs(type(c) == 'table' and { c } or COLORS[c] or error('ddddocr: unknown color ' .. tostring(c), 3)) do local one = cv.in_range(hsv, { r[1], r[2], r[3] }, { r[4], r[5], r[6] }) m = m and cv.bitwise_or(m, one) or one end end return cv.to_image(cv.set_to(a, 0xffffff, cv.bitwise_not(m)))
end
local RANGES = { [0] = '0123456789', 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789abcdefghijklmnopqrstuvwxyz', '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ' }
local function ort() return require 'onnxruntime' end
local function glyphs(s) local o = {} for _, c in utf8.codes(s) do o[#o + 1] = utf8.char(c) end return o end
-- A file of the user: in the folder given, else in those of the scripts' home.
local function find_file(dir, name)
  local home = tostring(XXT_HOME_PATH or '') local dirs = { home .. '/models/ddddocr', home .. '/models', home .. '/lua/ddddocr', home .. '/lua/models', home .. '/lua', home .. '/lua/scripts', home } if type(dir) == 'string' then table.insert(dirs, 1, dir) end
  for _, d in ipairs(dirs) do if C.file_exists(d .. '/' .. name) == 'file' then return d .. '/' .. name end end
end
local function start(path, o, mode)                                                            -- -> session, what get_model_info() tells
  local names = provider_names(o.providers) local given = { providers = names, fallback_to_cpu = o.fallback_to_cpu } for _, k in ipairs { 'coreml_compute_units', 'coreml_enable_on_subgraph', 'coreml_require_static_input_shapes', 'coreml_create_mlprogram' } do given[k] = o[k] end
  local s, e = ort().session(path, given) if not s then error(e, 3) end local input, outputs = s:input_info(1), {} for i = 1, s:output_count() do local x = s:output_info(i) outputs[i] = { name = x.name, shape = x.shape } end
  return s, { device_id = o.device_id or 0, input_name = input.name, input_shape = input.shape, mode = mode, model_path = path, outputs = outputs, providers = names, used_coreml = names[1] == 'coreml' }
end
local OFF, NO_GPU = '对象已关闭', 'use_gpu 已移除，请显式传 providers = {"coreml", "cpu"} 或 providers = {"cpu"}'
local Reader = {} Reader.__index = Reader Reader.__tostring = function(s) return 'ddddocr{' .. (s.closed and 'closed' or s.mode) .. '}' end
function D.new(o)
  if o == nil then o = {} elseif type(o) ~= 'table' then error('ddddocr.new 期望 table 参数', 2) end if o.use_gpu then error(NO_GPU, 2) end local own, det = o.import_onnx_path, o.det if own == '' then own = nil end if own then det = false end
  local r = setmetatable({ mode = det and 'det' or (own or o.ocr ~= false) and 'ocr' or 'slide', closed = false, device_id = o.device_id or 0, model_info = {}, output_names = {} }, Reader) if r.mode == 'slide' then return r end
  local name = det and 'common_det' or o.beta and 'common' or 'common_old' local path = own or find_file(o.model_dir, name .. '.onnx') if own and C.file_exists(own) ~= 'file' then path = nil end
  if own and (o.charsets_path or '') == '' then error('自定义 OCR 模型必须同时提供 charsets_path', 2) end
  if not path then if r.mode == 'ocr' and not own then return r end error('resource not found: ' .. (own or name .. '.onnx'), 2) end
  if r.mode == 'ocr' then
    local list = o.charsets_path if list == '' then list = nil end if not list then list = path:gsub('%.%w+$', '') .. '.json' end if C.file_exists(list) ~= 'file' then error('resource not found: ' .. (o.charsets_path or list:match '[^/]*$'), 2) end
    r.session, r.model_info = start(path, o, 'ocr') r.output_names = r.session:output_names()          -- the model first, then the letters
    local ok, info = pcall(json.decode, (file.reads(list))) if not ok or type(info) ~= 'table' then error('字符集文件解析失败', 2) end if type(info.charset) ~= 'table' or info.word == nil or type(info.image) ~= 'table' or not info.channel then error('字符集文件缺少必需字段', 2) end
    local at = {} for i, g in ipairs(info.charset) do at[g] = i - 1 end r.charset_config = { charset = info.charset, word = info.word and true or false, image = info.image, channel = info.channel, character_to_index = at }
  end
  if det then r.session, r.model_info = start(path, o, 'detection') r.output_names = r.session:output_names() end return r
end
function Reader:set_ranges(r)
  if self.closed then error(OFF, 2) end if self.mode ~= 'ocr' then error('目标检测模式不支持字符集设置', 2) end if r == nil then error('字符集范围不能为空', 2) end local list
  if r == 7 then local gone = {} for c in RANGES[6]:gmatch '.' do gone[c] = true end list = {} for _, c in ipairs(self.charset_config and self.charset_config.charset or {}) do if not gone[c] and c ~= '' then list[#list + 1] = c end end
  elseif math.type(r) == 'integer' and RANGES[r] then list = glyphs(RANGES[r]) elseif type(r) == 'string' then list = glyphs(r) elseif type(r) == 'table' then list = C.clone_array(r) else error('不支持的字符集范围类型', 2) end
  self._only = list return true
end
local function by_vision(self, im, o)                                                          -- no model file: one line of text without spaces, engine Apple Vision
  local w, h = im:size() if h < 64 then local k = max(1, floor(64 / h + 0.5)) im = im:resize_copy(w * k, h * k) end local text, rows = im:ocr_text { engine = '\1lines', lang = 'en-US', white_list = self._only and table.concat(self._only) } if not text then error('ddddocr: ' .. tostring(rows), 2) end text = text:gsub('%s+', '') if o.probability then local p = 0 for _, r in ipairs(rows) do p = p + r.confidence / 100 / #rows end return { text = text, confidence = p } end return text
end
-- One character for each run of the same column; column 0 is nothing. `only`: characters that count
local function spelled(best, set, only) local out, last = {}, 0 for _, c in ipairs(best) do if c ~= last and c ~= 0 then local g = set[c + 1] or '' if not only or only[g] then out[#out + 1] = g end end last = c end return table.concat(out) end
function Reader:classification(v, o)
  if self.closed then error(OFF, 2) end if self.mode ~= 'ocr' then error('当前识别类型不支持文字识别', 2) end o = type(o) == 'table' and o or {} local im = C.resolve_image_object(v) local list = o.colors or o.color_filter if list then im = only_colors(im, list) end if not self.session then return by_vision(self, im, o) end
  local w, h = im:size() local c = self.charset_config local a, H = c.image[1], c.image[2] local W = a ~= -1 and a or c.word and H or floor(w * H / h)
  local given = { width = max(1, W), height = H, layout = 'nchw', channel_order = 'gray', scale = 1 / 255 } if c.channel ~= 1 then given.channel_order = 'rgb' if o.png_fix then given.alpha_mode = 'white' end end      -- amounts 0..1, unlike the project itself
  local r, e = self.session:run { (assert(ort().tensor_from_image(im, given))) } if not r then error(e, 2) end if c.word then local s = {} for i, k in ipairs(r[2]:to_table()) do s[i] = c.charset[floor(k) + 1] or '' end return table.concat(s) end
  local out = r[1] local shape, only = out:shape(), nil if self._only then only = {} for _, k in ipairs(self._only) do only[k] = true end end if not out:type():find 'float' then return spelled(out:to_table(), c.charset, only) end if #shape == 3 then out = out:squeeze(shape[2] == 1 and 2 or 1) end
  local best = out:argmax(2):to_table() for i, k in ipairs(best) do best[i] = k - 1 end if not o.probability then return spelled(best, c.charset, only) end
  local p = out:softmax(2):to_table() local n, rows, sum = #p // #best, {}, 0 for i = 1, #best do rows[i] = table.move(p, (i - 1) * n + 1, i * n, 1, {}) sum = sum + rows[i][best[i] + 1] end return { charset = C.clone_array(c.charset), probabilities = rows, text = spelled(best, c.charset, only), confidence = sum / #best }
end
Reader.ocr = Reader.classification
-- YOLOX, 416 x 416, blue first, amounts 0..255: places with a score above 0.1, best first, without those that overlap one before by more than 0.45 (whole pixels counted) -> { { left, top, right, bottom }, … }
function Reader:detection(v)
  if self.closed then error(OFF, 2) end if self.mode ~= 'det' then error('当前识别类型不支持目标检测', 2) end local im = C.resolve_image_object(v) local w, h = im:size()
  local t, m = assert(ort().tensor_from_image(im, { width = 416, height = 416, layout = 'nchw', resize_mode = 'letterbox', letterbox_mode = 'top_left', channel_order = 'bgr', pad_color = 0x727272 })) local r, e = self.session:run { t } if not r then error(e, 2) end
  local d, n, list = r[1]:to_table(), 0, {} for _, s in ipairs { 8, 16, 32 } do local g = 416 // s for y = 0, g - 1 do for x = 0, g - 1 do local p = d[n + 5] * d[n + 6] if p > .1 then local cx, cy, a, b = (d[n + 1] + x) * s, (d[n + 2] + y) * s, math.exp(d[n + 3]) * s, math.exp(d[n + 4]) * s list[#list + 1] = { (cx - a / 2) / m.scale_x, (cy - b / 2) / m.scale_y, (cx + a / 2) / m.scale_x, (cy + b / 2) / m.scale_y, p, #list } end n = n + 6 end end end
  table.sort(list, function(a, b) if a[5] ~= b[5] then return a[5] > b[5] end return a[6] > b[6] end) local kept, out = {}, {}
  for _, b in ipairs(list) do local free = true for _, a in ipairs(kept) do local i = max(0, min(a[3], b[3]) - max(a[1], b[1]) + 1) * max(0, min(a[4], b[4]) - max(a[2], b[2]) + 1) if i / ((a[3] - a[1] + 1) * (a[4] - a[2] + 1) + (b[3] - b[1] + 1) * (b[4] - b[2] + 1) - i) > .45 then free = false break end end if free then kept[#kept + 1] = b end end
  for i, b in ipairs(kept) do out[i] = { max(0, floor(b[1])), max(0, floor(b[2])), min(math.ceil(b[3]), w), min(math.ceil(b[4]), h) } end return out
end
Reader.det, Reader.detect = Reader.detection, Reader.detection
function Reader:get_charset() if self.closed then error(OFF, 2) end if self.mode ~= 'ocr' then error('目标检测模式不支持字符集获取', 2) end return self.charset_config and C.clone_array(self.charset_config.charset) or {} end
function Reader:get_model_info() if self.closed then error(OFF, 2) end return self.model_info end
function Reader:close() if self.session then self.session:close() self.session = nil end self.closed = true return nil end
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

function Reader:slide_match(...) if self.closed then error(OFF, 2) end return D.slide_match(...) end function Reader:slide_comparison(...) if self.closed then error(OFF, 2) end return D.slide_comparison(...) end

-- ---------- captcha_recognizer ----------
-- slider.onnx is a file of the user, as in the original: a YOLO segmentation model, 640 x 640, one class (open source project chenwei-zhao/captcha-recognizer). Results equal to the original's to the last digit.
local R = { AUTHOR = 'XXTouch', VERSION = '0.1.3' } MODULES.captcha_recognizer = R
function R.version() return R.VERSION end
function R.providers() return ort().providers() end
local Slider = {} Slider.__index = Slider Slider.__tostring = function() return 'captcha_recognizer{slider}' end
function R.new(o)
  if o == nil then o = {} elseif type(o) ~= 'table' then error('captcha_recognizer.new 期望 table 参数', 2) end if o.use_gpu then error(NO_GPU, 2) end local path = o.model_path if path ~= nil and not file.exists(path) then error('模型文件不存在: ' .. tostring(path), 2) end
  path = path or find_file(o.model_dir, 'slider.onnx') if not path then error('未找到 slider.onnx，请通过 model_path 或 model_dir 指定模型路径', 2) end
  local r = setmetatable({ closed = false, decoder_schema = { task = 'detect', prediction_layout = 'channels_first', box_format = 'cxcywh', class_start = 4, class_end = 5 } }, Slider) r.session, r.model_info = start(path, o, 'slider') r.output_names = r.session:output_names() return r
end
function R.Slider(o) if type(o) ~= 'table' then o = { model_path = o } end return R.new(o) end
local function limits(o) if type(o) == 'number' then o = { conf = o } end o = type(o) == 'table' and o or {} return o.confidence or o.conf or 0.5, o.iou or 0.8, o end
-- Best first; two places that overlap by more than `over` are one. -> boxes { left, top, right, bottom, score, 0 } on the picture, masks in the size of the prototypes (160 x 160)
local function pieces(self, im, least, over, size)
  if self.closed then error(OFF, 3) end local w, h = im:size() local lib = ort() size = floor(size or 640) local t, m = assert(lib.tensor_from_image(im, { width = size, height = size, layout = 'nchw', channel_order = 'rgb', scale = 1 / 255, resize_mode = 'letterbox', pad_color = 0x727272 }))
  local r, e = self.session:run { t } if not r then error(e, 3) end local rows = r[1]:squeeze(1) if rows:shape()[1] < rows:shape()[2] then rows = rows:transpose { 2, 1 } end
  local list, found = {}, {} for i, s in ipairs(rows:select(2, 5):to_table()) do if s > least then list[#list + 1] = { i, s } end end table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
  for _, q in ipairs(list) do
    local v = rows:select(1, q[1]):to_table() local x, y, a, b = v[1], v[2], v[3] / 2, v[4] / 2 local box = { x - a, y - b, x + a, y + b, q[2], 0 } local free = true
    for _, k in ipairs(found) do local i = max(0, min(k[3], box[3]) - max(k[1], box[1])) * max(0, min(k[4], box[4]) - max(k[2], box[2])) if i / ((k[3] - k[1]) * (k[4] - k[2]) + (box[3] - box[1]) * (box[4] - box[2]) - i) > over then free = false break end end
    if free then box.row = v found[#found + 1] = box end
  end
  if #found == 0 then return {}, {} end local coef, boxes, out = {}, {}, {} for i, b in ipairs(found) do table.move(b.row, 6, #b.row, #coef + 1, coef) table.move(b, 1, 4, #boxes + 1, boxes) out[i] = { b[1], b[2], b[3], b[4], b[5], 0 } end
  local masks = assert(lib.proto_masks(r[2], lib.tensor('float32', { #found, #coef // #found }, coef), lib.tensor('float32', { #found, 4 }, boxes), size, size)) for _, b in ipairs(out) do for k = 1, 4 do local x = k % 2 == 1 b[k] = C.clamp((b[k] - (x and m.offset_x or m.offset_y)) / m.ratio, 0, x and w or h) end end return out, masks
end
function Slider:predict(v, o) local least, over, q = limits(o) if o == nil or type(o) == 'table' and not (q.confidence or q.conf) then least = 0.25 end if type(o) ~= 'table' or not q.iou then over = 0.7 end local im = C.resolve_image_object(v) local b, m = pieces(self, im, least, over, q.imgsz or q.input_size or q.size) return { { b, m, boxes = b, masks = m } } end
local function least_x(l) local k = 1 for i = 2, #l do if l[i][1] < l[k][1] then k = i end end return k end
local function answer(b) if not b then return {}, 0.0, nil end return { b[1], b[2], b[3], b[4] }, b[5], nil end
-- The gap: of the places beside the leftmost one (the piece) the one at the same height, of several the one with the most similar outline.
function Slider:identify(v, o)
  local im = C.resolve_image_object(v) local least, over, q = limits(o) local all, masks = pieces(self, im, least, over) if #all < 2 then return answer(all[1]) end
  local at = least_x(all) local piece, rest, near = all[at], {}, {} for i, b in ipairs(all) do if i ~= at then rest[#rest + 1] = i local k = max(0, min(piece[4], b[4]) - max(piece[2], b[2])) if k / ((piece[4] - piece[2]) + (b[4] - b[2]) - k) > (q.y_iou or .85) then near[#near + 1] = i end end end
  if #near == 0 then near = rest end local best, pick = 0, near[1] if #near > 1 then for _, i in ipairs(near) do local s = ort().mask_iou(masks[at], masks[i], { compare_size = q.mask_compare_size or 64 }) or 0 if s > best then best, pick = s, i end end end return answer(all[pick])
end
-- The place farthest to the left: its left side and the score
function Slider:identify_offset(v, o) local im = C.resolve_image_object(v) local least, over = limits(o) local all = pieces(self, im, least, over) if #all == 0 then return 0, 0.0, nil end local b = all[least_x(all)] return b[1], b[5], nil end
function Slider:get_model_info() return self.model_info end
function Slider:close() if self.session then self.session:close() self.session = nil end self.closed = true return nil end
return MODULES
