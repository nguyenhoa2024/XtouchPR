-- Modules around recognition: image.tess_ocr, ddddocr, captcha_recognizer, yolo_backend_common. Written from their names, their messages and the public documentation of the open source projects
-- they are named after; tesseract, Paddle and the ONNX models of the original are not part of the app. Text comes from Apple Vision, boxes from a compiled Core ML model the script names.
-- E = { image =, is =, cv = function() -> image.cv }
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
MODULES['image.tess_ocr'] = { _AUTHOR = 'XXTouch', _VERSION = '1.2', _TESSERACT_VERSION = '3.02.02',      -- the interface; the engine behind it is Apple Vision
  tess_ocr = function(im, ...) if not is_image(im) then error(("bad argument #1 to 'image.tess_ocr.tess_ocr' (image_object expected, got %s)"):format(im == nil and 'no value' or type(im)), 2) end return im:tess_ocr(...) end }

-- ---------- ddddocr ----------
local D = { AUTHOR = 'XXTouch', VERSION = '0.1.4' } MODULES.ddddocr = D
function D.version() return D.VERSION end
local COLORS = { red = { { 0, 50, 50, 10, 255, 255 }, { 170, 50, 50, 180, 255, 255 } }, orange = { { 10, 50, 50, 25, 255, 255 } }, yellow = { { 20, 50, 50, 40, 255, 255 } }, green = { { 40, 50, 50, 80, 255, 255 } }, cyan = { { 80, 50, 50, 100, 255, 255 } }, blue = { { 100, 50, 50, 130, 255, 255 } }, purple = { { 130, 50, 50, 170, 255, 255 } },
  black = { { 0, 0, 0, 180, 255, 50 } }, white = { { 0, 0, 200, 180, 30, 255 } }, gray = { { 0, 0, 50, 180, 30, 200 } } }      -- hue 0..180, saturation, value: from, to
function D.available_colors() local o = {} for k in pairs(COLORS) do o[#o + 1] = k end table.sort(o) return o end
local function only_colors(im, list)                                                            -- everything else becomes white
  local cv, m = E.cv(), nil local a = cv.from_image(im) local hsv = cv.cvt_color(a, 'rgba2hsv') for _, c in ipairs(type(list) == 'string' and { list } or list) do for _, r in ipairs(type(c) == 'table' and { c } or COLORS[c] or error('ddddocr: unknown color ' .. tostring(c), 3)) do local one = cv.in_range(hsv, { r[1], r[2], r[3] }, { r[4], r[5], r[6] }) m = m and cv.bitwise_or(m, one) or one end end return cv.to_image(cv.set_to(a, 0xffffff, cv.bitwise_not(m)))
end
local RANGES = { [0] = '0123456789', 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789abcdefghijklmnopqrstuvwxyz', '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ' }
local Reader = {} Reader.__index = Reader
function D.new(o)
  o = type(o) == 'table' and o or {} if o.det then error('ddddocr.new: mô hình tìm khung (common_det.onnx) không có trong ứng dụng; dùng coreml.new_vision_request', 2) end
  return setmetatable({ _lang = o.lang or 'en-US' }, Reader)
end
function Reader:set_ranges(r) if math.type(r) == 'integer' then r = RANGES[r] or error('ddddocr: charset range 0..6', 2) end self._only = type(r) == 'table' and table.concat(r) or r return self end
function Reader:classification(v, o)                                                            -- one line of text, without spaces; engine: Apple Vision
  o = type(o) == 'table' and o or {} local im = C.resolve_image_object(v) local list = o.colors or o.color_filter if list then im = only_colors(im, list) end
  local w, h = im:size() if h < 64 then local k = max(1, floor(64 / h + 0.5)) im = im:resize_copy(w * k, h * k) end local text, rows = im:ocr_text { lang = self._lang, white_list = self._only } if not text then error('ddddocr: ' .. tostring(rows), 2) end text = text:gsub('%s+', '') if o.probability then local p = 0 for _, r in ipairs(rows) do p = p + r.confidence / 100 / #rows end return { text = text, confidence = p } end return text
end
function Reader:detection() return nil, 'ddddocr: mô hình tìm khung không có trong ứng dụng' end
function Reader:close() return true end Reader.destroy = Reader.close
Reader.ocr = Reader.classification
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
  local a, b = C.resolve_image_object(target), C.resolve_image_object(background) local w, h = a:size() local W, H = b:size() if w ~= W or h ~= H then error('ddddocr.slide_comparison: pictures of the same size expected', 2) end local cv = E.cv()
  local k = cv.get_structuring_element('rect', 3, 3) local on = cv.morphology_ex(cv.morphology_ex(cv.threshold(cv.absdiff(cv.cvt_color(a, 'bgra2gray'), cv.cvt_color(b, 'bgra2gray')), 30, 255), 'close', k), 'open', k)
  local most, r = -1, nil for _, c in ipairs(cv.find_contours(on, 'external', 'simple')) do local s = cv.contour_area(c) if s > most then most, r = s, cv.bounding_rect(c) end end
  if not r then return middle(0, 0, 0.0) end return middle(r.x + r.width // 2, r.y + r.height // 2, 1.0)
end

-- ---------- captcha_recognizer ----------
local R = { AUTHOR = 'XXTouch', VERSION = '0.1.3' } MODULES.captcha_recognizer = R
function R.version() return R.VERSION end
function R.providers() return { 'CoreMLExecutionProvider', 'CPUExecutionProvider' } end
local Slider = {} Slider.__index = Slider
function R.new(o)
  o = type(o) == 'table' and o or {} local path = o.model_path for _, n in ipairs { 'slider.mlmodelc', 'slider.mlpackage', 'slider.mlmodel' } do if not path and type(o.model_dir) == 'string' and file.exists(o.model_dir .. '/' .. n) then path = o.model_dir .. '/' .. n end end
  if not path then error('未找到 slider.onnx，请通过 model_path 或 model_dir 指定modelPath', 2) end if path:lower():match('%.onnx$') then error('captcha_recognizer: ứng dụng không chạy tệp .onnx; hãy đổi mô hình sang Core ML (.mlmodelc)', 2) end
  if not path:match('%.mlmodelc/?$') then local made, e = coreml.compile_model(path) if not made then error('captcha_recognizer: ' .. tostring(e), 2) end path = made end local r, e = coreml.new_vision_request { compiled_model_path = path, compute_units = o.compute_units } if not r then error('captcha_recognizer: ' .. tostring(e), 2) end return setmetatable({ _r = r, _least = o.conf_threshold or 0.25 }, Slider)
end
function R.Slider(o) if type(o) ~= 'table' then o = { model_path = o } end return R.new(o) end
function Slider:identify(v)                                                                     -- -> { x1, y1, x2, y2 }, confidence; {}, 0 when nothing is found
  local rows, e = self._r:predict(C.resolve_image_object(v)) if not rows then return nil, e end local best, box = 0.0, {} for _, d in ipairs(rows) do local c = d.confidence or 0 if c >= self._least and c > best and (d.x or d.box) then best = c local a, b, q, w = field(d.box or d) box = { a, b, q, w } end end return box, best
end
function Slider:close() self._r:close() return true end
return MODULES
