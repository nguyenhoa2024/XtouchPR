-- yolo_onnx and yolo_tracker: modules that the original (1.3.8-20261225) carries as Lua files of its own. Written from what that original answered on the phone on 26 Dec 2026
-- (names, options, defaults, fields, result tables, messages), on top of our own onnxruntime module. Nothing was read from its files. What could not be observed is not here: see docs/ORIGINAL-20261225.md.
-- E = { image = image, is = image.is, more = function(parts) -> modules of image_yolo_backends.lua }
local E = ...
local image, is_image = E.image, E.is
local MODULES = {}
local function ort() return require('onnxruntime') end
local function fail(text) error(text, 3) end

-- ---------- yolo_tracker ----------
local function tracker(o) if o ~= nil and type(o) ~= 'table' then error(("bad argument #1 to 'native_factory' (table expected, got %s)"):format(type(o)), 2) end local t, e = ort().tracker(o or {}) if not t then error(e, 2) end return t end
MODULES.yolo_tracker = { tracker = tracker }

-- ---------- yolo_onnx ----------
local Y = { AUTHOR = 'XXTouch', VERSION = '0.1.2' } MODULES.yolo_onnx = Y
local TASKS = { 'detect', 'seg', 'pose', 'obb', 'track', 'classify' }
function Y.supported_tasks() return { table.unpack(TASKS) } end
Y.tracker = tracker
-- what the object does for predict(), and the task it shows
local PROFILE = { detect = 'detect', detection = 'detect', seg = 'detect', segment = 'detect', pose = 'detect', track = 'track', obb = 'obb', classify = 'classify' }
local SCHEMA = {
  detect = function() return { box_format = 'cxcywh', class_start = 4, prediction_layout = 'auto', score_mode = 'class_only', task = 'detect' } end,
  obb = function() return { angle_index = -1, box_format = 'cxcywh', class_end = -1, class_start = 4, prediction_layout = 'auto', score_mode = 'class_only', task = 'obb' } end,
  classify = function() return { class_start = 0, prediction_layout = 'auto', task = 'classify' } end }
local hidden = setmetatable({}, { __mode = 'k' })                                               -- the task asked for (track shows "detect")
local runner = setmetatable({}, { __mode = 'k' })                                               -- object of another backend -> function(self, picture) -> first output as a tensor, how the picture lies in the input | nil, reason (image_yolo_backends.lua)
local function there(p) return type(p) == 'string' and file.exists(p) == 'file' end
local function copy(v) if type(v) ~= 'table' then return v end local c = {} for k, x in pairs(v) do c[k] = copy(x) end return c end
local function lines(path) local o = {} for l in ((file.reads(path) or ''):gsub('\r\n?', '\n') .. '\n'):gmatch('(.-)\n') do l = l:match('^%s*(.-)%s*$') if l ~= '' then o[#o + 1] = l end end return o end

local M = {} M.__index = M M.__tostring = function(self) return self.closed and 'yolo_onnx{closed}' or 'yolo_onnx{open}' end
function Y.new(o)
  if type(o) ~= 'table' then o = {} end local path = o.model_path if path == nil then fail('model file not found: specify model_path') end if not there(path) then fail('model file not found: ' .. tostring(path)) end
  local asked = o.task == nil and 'detect' or tostring(o.task) local profile = PROFILE[asked] or fail('unsupported profile task: ' .. asked) local task = profile == 'track' and 'detect' or profile
  local names = o.class_names if type(names) == 'string' then if not there(names) then fail('class_names file not found: ' .. names) end names = lines(names) elseif type(names) ~= 'table' then names = nil end
  local providers = {} if type(o.providers) == 'table' then for i, p in ipairs(o.providers) do providers[i] = tostring(p):lower() end end if #providers == 0 then providers[1] = 'cpu' end
  local lib = ort() local session, e = lib.session(path, { providers = providers }) if not session then fail(tostring(e)) end
  local input = session:input_info(1) local shape = input.shape or {} local outputs, output_names = {}, session:output_names() for i, n in ipairs(output_names) do outputs[i] = { name = n, shape = session:output_info(i).shape } end
  local coreml = false for _, p in ipairs(providers) do coreml = coreml or p == 'coreml' end
  local schema = SCHEMA[task]() local decoder, why = lib.create_decoder(schema) if not decoder then session:close() fail(tostring(why)) end
  local self = setmetatable({ closed = false, confidence = tonumber(o.confidence) or 0.25, iou = tonumber(o.iou) or 0.45, decoder = decoder, decoder_schema = schema, class_names = names,
    input_height = math.tointeger(shape[3]) or 640, input_width = math.tointeger(shape[4]) or 640, output_names = output_names, session = session, task = task,
    model_info = { input_name = input.name, input_shape = shape, model_path = path, outputs = outputs, providers = providers, used_coreml = coreml } }, M)
  if type(o.tracker) == 'table' then self.tracker = tracker(o.tracker) end hidden[self] = profile return self
end
Y.create, Y.open = Y.new, Y.new

local function picture(v)
  if is_image(v) then return v end
  if type(v) ~= 'string' or v == '' then error('image load failed: expected path, bytes, base64 or image object', 4) end
  local im if not v:find('\0', 1, true) and #v < 4096 and there(v) then im = image.load_file(v) elseif v:sub(1, 4) == '\x89PNG' or v:sub(1, 2) == '\xff\xd8' then im = image.load_data(v)
  elseif #v > 32 then local body = v:match('^data:[^,]*;base64,(.*)$') or v if not body:find('[^%w+/=%s]') then local ok, raw = pcall(utils.base64_decode, (body:gsub('%s', ''))) if ok and raw then im = image.load_data(raw) end end end
  if not is_image(im) then error('image load failed: unsupported path/raw/base64 input', 4) end return im
end
-- The first output of the model for the picture, and how the picture lies in the input (letterbox in the middle).
local function infer(self, v)
  if self.closed then error('object is closed', 3) end local im = picture(v) local lib = ort()
  local other = runner[self] if other then local out, meta = other(self, im) if not out then error(meta, 3) end return out, meta end
  local t, meta = lib.tensor_from_image(im, { width = self.input_width, height = self.input_height, layout = 'nchw', channel_order = 'rgb', scale = 1 / 255, resize_mode = 'letterbox', pad_color = 0x727272 }) if not t then error(meta, 3) end
  local out, e = self.session:run({ t }) if not out then error(e, 3) end return out[1], meta
end
local function limits(self, o)
  if type(o) == 'number' then o = { confidence = o } elseif type(o) ~= 'table' then o = {} end local set if type(o.class_ids) == 'table' then set = {} for _, c in ipairs(o.class_ids) do set[c] = true end end
  return tonumber(o.confidence) or tonumber(o.conf) or self.confidence, tonumber(o.iou) or self.iou, math.tointeger(tonumber(o.max_det) or 0) or 0, set, o
end
local function fit(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function decode(self, out, least, over, most, set)
  local list, e = self.decoder:decode(out, { confidence = least, iou = over }) if not list then error(e, 3) end
  if set then local kept = {} for _, d in ipairs(list) do if set[d.class_id] then kept[#kept + 1] = d end end list = kept end
  if most > 0 then for i = #list, most + 1, -1 do list[i] = nil end end return list
end
-- Rows of the model's output that the detections came from (counted from 1): the row with that score for that class.
local function rows_of(out, list)
  local s = out:shape() if #s == 3 then out = out:select(1, 1) s = out:shape() end if #s ~= 2 then return end local first = s[1] < s[2]
  local cache = {} for _, d in ipairs(list) do
    local col = cache[d.class_id] if col == nil then local at = 5 + d.class_id col = at <= (first and s[1] or s[2]) and out:select(first and 1 or 2, at):to_table() or false cache[d.class_id] = col end
    if col then for i, v in ipairs(col) do if v == d.score then d.row_index = i break end end end
  end
end
local function detections(self, v, o, with_rows)
  local least, over, most, set = limits(self, o) local out, m = infer(self, v) local list = decode(self, out, least, over, most, set) if with_rows then rows_of(out, list) end
  local w, h, names = m.src_width, m.src_height, self.class_names
  for _, d in ipairs(list) do
    local b = d.box if b == nil then error('detections need a box: this object decodes ' .. tostring(self.task), 3) end
    local x1, y1, x2, y2 = fit((b[1] - m.offset_x) / m.scale_x, 0, w), fit((b[2] - m.offset_y) / m.scale_y, 0, h), fit((b[3] - m.offset_x) / m.scale_x, 0, w), fit((b[4] - m.offset_y) / m.scale_y, 0, h)
    d.box, d.x1, d.y1, d.x2, d.y2, d.width, d.height, d.cx, d.cy = { x1, y1, x2, y2 }, x1, y1, x2, y2, x2 - x1, y2 - y1, (x1 + x2) / 2, (y1 + y2) / 2
    if names then d.label = names[d.class_id + 1] end
  end
  return list
end
local function rotated(self, v, o)
  local least, over, most, set = limits(self, o) local out, m = infer(self, v) local list = decode(self, out, least, over, most, set) local names = self.class_names
  for _, d in ipairs(list) do
    if d.theta == nil then error('rotated boxes need an obb model: this object decodes ' .. tostring(self.task), 3) end
    d.cx, d.cy, d.w, d.h = (d.cx - m.offset_x) / m.scale_x, (d.cy - m.offset_y) / m.scale_y, d.w / m.scale_x, d.h / m.scale_y
    local c, s = math.cos(d.theta), math.sin(d.theta) local ax, ay, bx, by = d.w / 2 * c, d.w / 2 * s, -d.h / 2 * s, d.h / 2 * c
    d.points = { { x = d.cx + ax + bx, y = d.cy + ay + by }, { x = d.cx + ax - bx, y = d.cy + ay - by }, { x = d.cx - ax - bx, y = d.cy - ay - by }, { x = d.cx - ax + bx, y = d.cy - ay + by } }
    local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge for _, p in ipairs(d.points) do x1, y1, x2, y2 = math.min(x1, p.x), math.min(y1, p.y), math.max(x2, p.x), math.max(y2, p.y) end
    d.box, d.x1, d.y1, d.x2, d.y2, d.width, d.height = { x1, y1, x2, y2 }, x1, y1, x2, y2, x2 - x1, y2 - y1 if names then d.label = names[d.class_id + 1] end
  end
  return list
end
function M:detect(v, o) return detections(self, v, o) end
function M:track(v, o)
  local list = detections(self, v, o, true) if not self.tracker then self.tracker = tracker() end
  local r, e = self.tracker:update(list) if not r then error(e, 2) end return r
end
function M:obb(v, o) return rotated(self, v, o) end M.detect_obb = M.obb
function M:classify(v, o)
  o = type(o) == 'table' and o or {} local classes
  if self.task == 'classify' then local out = infer(self, v) local e classes, e = self.decoder:decode(out, { top_k = math.tointeger(tonumber(o.topk) or 5) or 5 }) if not classes then error(e, 2) end
  else classes = {} for i, d in ipairs(detections(self, v, o)) do classes[i] = { box = d.box, class_id = d.class_id, score = d.score } end end
  local best = classes[1] or {} return { class_id = best.class_id, score = best.score, classes = classes }
end
function M:pose() if self.closed then error('object is closed', 2) end error('pose profile requires pose.keypoint_start and pose.keypoint_count', 2) end
function M:segment() if self.closed then error('object is closed', 2) end error('segment: masks of yolo_onnx are not available in XtouchPR (not observed on the original)', 2) end
function M:predict(v, o) local p = hidden[self] if p == 'track' then return self:track(v, o) elseif p == 'obb' then return rotated(self, v, o) elseif p == 'classify' then return self:classify(v, o) end return detections(self, v, o) end
M.run = M.predict
function M:get_model_info() local i = copy(self.model_info) i.decoder_schema, i.input_height, i.input_width, i.task = copy(self.decoder_schema), self.input_height, self.input_width, self.task return i end
function M:close() if not self.closed then self.closed = true if self.session then self.session:close() end if self.tracker then self.tracker:close() end if self.decoder then self.decoder:release() end end return nil end

-- ---------- paddleocr_onnx ----------
-- Text with PP-OCR models in ONNX form (files of the user: a recogniser, its dictionary, optionally a detector). Fields, defaults, results and messages: the original's answers to two small fixed models
-- (tests/ort/models.py: pp_rec, pp_det), 26 Dec 2026. How the picture is prepared for the models could not be seen with fixed models: it follows the public PaddleOCR examples (Apache-2.0).
local P = { AUTHOR = 'XXTouch', VERSION = '0.1.1' } P.__index = P MODULES.paddleocr_onnx = P
local O = {} O.__index = O O.__tostring = function(self) return self.closed and 'paddleocr_onnx{closed}' or 'paddleocr_onnx{open}' end
local function resource(path, name) if path == nil then error('resource not found: ' .. name, 3) end if not there(path) then error('resource not found: ' .. tostring(path), 3) end return path end
local function open_model(path, kind, providers)
  local session, e = ort().session(path, { providers = providers }) if not session then error(tostring(e), 3) end
  local input = session:input_info(1) local outputs, names = {}, session:output_names() for i, n in ipairs(names) do outputs[i] = { name = n, shape = session:output_info(i).shape } end
  local coreml = false for _, p in ipairs(providers) do coreml = coreml or p == 'coreml' end
  return { input_name = input.name, model_path = path, output_names = names, session = session, model_info = { input_name = input.name, input_shape = input.shape or {}, kind = kind, model_path = path, outputs = outputs, providers = providers, used_coreml = coreml } }
end
function P.new(o)
  if type(o) ~= 'table' then o = {} end local rec_path = resource(o.rec_model_path, 'rec.onnx') local dict = resource(o.dict_path, 'dict.txt') local det_path = o.det_model_path if det_path ~= nil then resource(det_path) end
  local providers = {} if type(o.providers) == 'table' then for i, p in ipairs(o.providers) do providers[i] = tostring(p):lower() end end if #providers == 0 then providers[1] = 'cpu' end
  local charset = lines(dict) table.insert(charset, 1, '') charset[#charset + 1] = ' '                                    -- the blank first, a space last
  local self = setmetatable({ closed = false, charset = charset, det_config = { det_db_box_thresh = 0.5, det_db_thresh = 0.3, det_db_unclip_ratio = 1.6, det_db_use_dilate = false, det_use_polygon_score = true, max_side_len = 960 },
    rec_config = { apply_softmax = false, batch = false, batch_min_size = 3, batch_size = 8, bucket_width = true, bucket_width_stride = 16, values_are_probabilities = true } }, O)
  self.rec = open_model(rec_path, 'rec', providers) self.rec.dict_path = dict if det_path ~= nil then self.det = open_model(det_path, 'det', providers) end return self
end
P.create, P.open = P.new, P.new
local function alive(self) if self.closed then error('object is closed', 3) end end
local function run(model, t) if model.forward then local out, e = model.forward(t) if not out then error(tostring(e), 4) end return out end local out, e = model.session:run({ t }) if not out then error('onnx run failed: ' .. tostring(e), 4) end return out[1] end      -- forward: a model of another backend
-- One line of text: the best column of every step, repeats and blanks left out; the confidence is the mean of the values taken.
local function read_line(self, t)
  local out = run(self.rec, t) local s = out:shape() if #s == 3 then out = out:select(1, 1) end
  local best, top = out:argmax(2):to_table(), out:max(2):to_table() local ids, text, sum, last = {}, {}, 0, nil
  for i, c in ipairs(best) do c = math.tointeger(c) - 1 if c ~= 0 and c ~= last then ids[#ids + 1] = c text[#text + 1] = self.charset[c + 1] or '' sum = sum + top[i] end last = c end
  return { text = table.concat(text), indices = ids, confidence = #ids > 0 and sum / #ids or 0.0 }
end
local function line_size(self, w, h) local H = self.rec.model_info.input_shape[3] if math.type(H) ~= 'integer' or H < 1 then H = 48 end local step = self.rec_config.bucket_width_stride return math.max(step, math.ceil(H * w / math.max(h, 1) / step) * step), H end
local LINE = { layout = 'nchw', channel_order = 'bgr', scale = 1 / 255, mean = { 0.5, 0.5, 0.5 }, std = { 0.5, 0.5, 0.5 } }
local function with(base, more) local o = {} for k, v in pairs(base) do o[k] = v end for k, v in pairs(more) do o[k] = v end return o end
function O:recognize_line(v)
  local im = picture(v) alive(self) local w, h = im:size() local W, H = line_size(self, w, h)
  local t, e = ort().tensor_from_image(im, with(LINE, { width = W, height = H })) if not t then error(e, 2) end return read_line(self, t)
end
function O:classification(v) return self:recognize_line(v).text end                           -- without a direction model the original answers with the text of the line
local function find(self, im)
  local det = rawget(self, 'det') if det == nil then error('no detection model: give det_model_path', 3) end local c, lib = self.det_config, ort() local w, h = im:size()
  local r = math.min(1, c.max_side_len / math.max(w, h)) local function side(v) return math.max(32, math.floor(v * r / 32 + 0.5) * 32) end local W, H = side(w), side(h)
  local t, e = lib.tensor_from_image(im, { width = W, height = H, layout = 'nchw', channel_order = 'bgr', scale = 1 / 255, mean = { 0.485, 0.456, 0.406 }, std = { 0.229, 0.224, 0.225 } }) if not t then error(e, 3) end
  local list, why = lib.db_postprocess(run(det, t), { thresh = c.det_db_thresh, box_thresh = c.det_db_box_thresh, unclip_ratio = c.det_db_unclip_ratio, use_dilate = c.det_db_use_dilate, use_polygon_score = c.det_use_polygon_score,
    meta = { scale_x = W / w, scale_y = H / h, src_width = w, src_height = h } }) if not list then error(why, 3) end
  local out = {} for i, d in ipairs(list) do
    local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge for _, p in ipairs(d.points) do x1, y1, x2, y2 = math.min(x1, p.x), math.min(y1, p.y), math.max(x2, p.x), math.max(y2, p.y) end
    local x, y = math.tointeger(math.floor(x1)), math.tointeger(math.floor(y1)) out[i] = { box = d.points, confidence = d.score, x = x, y = y, w = math.tointeger(math.ceil(x2)) - x, h = math.tointeger(math.ceil(y2)) - y }
  end
  return out
end
function O:detect(v) local im = picture(v) alive(self) return find(self, im) end
function O:ocr(v)
  local im = picture(v) alive(self) local found, lib, texts = find(self, im), ort(), {}
  for i, d in ipairs(found) do
    local W, H = line_size(self, d.w, d.h) local t, e = lib.tensor_from_quad(im, d.box, with(LINE, { width = W, height = H })) if not t then error(e, 2) end
    local r = read_line(self, t) d.det_confidence, d.confidence, d.text = d.confidence, r.confidence, r.text texts[i] = r.text
  end
  return { lines = found, text = table.concat(texts, '\n') }
end
O.recognize = O.ocr O.det = O.detect
function O:get_model_info() local det = rawget(self, 'det') return { det = det and copy(det.model_info) or nil, rec = copy(self.rec.model_info), det_config = copy(self.det_config), rec_config = copy(self.rec_config), dict_path = self.rec.dict_path } end
function O:close() if not self.closed then self.closed = true self.rec.session:close() local det = rawget(self, 'det') if det then det.session:close() end end return nil end
-- yolo_ncnn, paddleocr_ncnn, yolo_coreml, yolo_profile_runtime: image_yolo_backends.lua, on the parts above
if E.more then for name, module in pairs(E.more { image = image, is = is_image, tracker = tracker, tasks = TASKS, profile = PROFILE, schema = SCHEMA, hidden = hidden, runner = runner, there = there, copy = copy, lines = lines, picture = picture,
  yolo = M, ocr = O, limits = limits, decode = decode }) do MODULES[name] = module end end
return MODULES
