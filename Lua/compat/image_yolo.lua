-- yolo_onnx and yolo_tracker: modules that the original (1.3.8-20261225) carries as Lua files of its own. Written from what that original answered on the phone on 26 Dec 2026
-- (names, options, defaults, fields, result tables, messages), on top of our own onnxruntime module. Nothing was read from its files. What could not be observed is not here: see docs/ORIGINAL-20261225.md.
-- E = { image = image, is = image.is, more = function(parts) -> modules of image_yolo_backends.lua, profile_runtime = function(parts) -> yolo_profile_runtime (image_yolo_profile.lua) }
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
local PROFILE = { detect = 'detect', detection = 'detect', seg = 'detect', segment = 'detect', pose = 'detect', track = 'track', obb = 'obb', classify = 'classify', segmentation = 'detect', tracking = 'track', cls = 'classify', classification = 'classify' }
local SCHEMA = {
  detect = function() return { box_format = 'cxcywh', class_start = 4, prediction_layout = 'auto', score_mode = 'class_only', task = 'detect' } end,
  obb = function() return { angle_index = -1, box_format = 'cxcywh', class_end = -1, class_start = 4, prediction_layout = 'auto', score_mode = 'class_only', task = 'obb' } end,
  classify = function() return { class_start = 0, prediction_layout = 'auto', task = 'classify' } end }
local hidden = setmetatable({}, { __mode = 'k' })                                               -- the task asked for (track shows "detect")
local defaults = setmetatable({}, { __mode = 'k' })                                             -- object of yolo_ncnn -> { max_det, class_ids, class_agnostic } it was made with
local runner = setmetatable({}, { __mode = 'k' })                                               -- object of another backend -> function(self, picture) -> first output as a tensor, how the picture lies in the input | nil, reason (image_yolo_backends.lua)
local profiles = setmetatable({}, { __mode = 'k' })                                             -- object -> its profile: which output holds what, where the numbers of keypoints and masks stand (original, 26 Dec 2026)
local DEFAULTS = {                                                                              -- as Ultralytics exports models trained on COCO
  seg = { task = 'seg', decode = { class_start = 4, class_end = 84 }, outputs = { det = 1, proto = 2 }, seg = { coeff_start = 84, coeff_dim = 32, threshold = 0.0 } },
  pose = { task = 'pose', decode = { class_start = 4, class_end = 5 }, outputs = { det = 1 }, pose = { keypoint_start = 5, keypoint_count = 17, keypoint_dim = 3 } },
  track = { task = 'track', track = { base_task = 'detect' } } }
local SAME = { detection = 'detect', segment = 'seg', segmentation = 'seg', tracking = 'track', cls = 'classify', classification = 'classify' }
local function there(p) return type(p) == 'string' and file.exists(p) == 'file' end
local function copy(v) if type(v) ~= 'table' then return v end local c = {} for k, x in pairs(v) do c[k] = copy(x) end return c end
local function merged(a, b) for k, v in pairs(b) do if type(v) == 'table' and type(a[k]) == 'table' then merged(a[k], v) else a[k] = copy(v) end end return a end
-- The profile the caller gives, laid on what is usual for its task; `task`: the usual one when none is given.
local function profile_of(given, task)
  if type(given) ~= 'table' then return task and copy(DEFAULTS[task]) or nil end
  local said = tostring(given.task or task or 'detect') local t = said:lower() t = SAME[t] or t if not PROFILE[t] then error('unsupported profile task: ' .. said, 3) end
  local p = merged(copy(DEFAULTS[t] or {}), given) p.task = t return p
end
-- The decoder's schema with the classes of the profile.
local function schema_with(schema, p) if p and type(p.decode) == 'table' then for k, v in pairs(p.decode) do schema[k] = v end end return schema end
-- Options of `new` that describe what the model answers (their names and effect: original, 28 Dec 2026). They go into the decoder's schema as they are; `has_objectness` stands for the layout of YOLOv5.
local ANSWER = { 'prediction_layout', 'box_format', 'score_mode', 'classification_mode', 'objectness_index', 'angle_index', 'class_start', 'class_end', 'class_aware', 'apply_softmax', 'score_threshold', 'iou_threshold', 'top_k', 'box_indices' }
local function schema_from(schema, o)
  if type(o.decoder_schema) == 'table' then for k, v in pairs(o.decoder_schema) do schema[k] = copy(v) end end
  if schema.has_objectness or o.has_objectness then
    schema.has_objectness = nil local given = type(o.decoder_schema) == 'table' and o.decoder_schema or {}
    schema.objectness_index, schema.class_start, schema.score_mode = given.objectness_index or 4, given.class_start or 5, given.score_mode or 'objectness_times_class'
  end
  for _, k in ipairs(ANSWER) do if o[k] ~= nil then schema[k] = copy(o[k]) end end return schema
end
local function words(s) s = tostring(s) local o = {} for l in (s:gsub('\r\n?', '\n') .. '\n'):gmatch('(.-)\n') do l = l:match('^%s*(.-)%s*$') if l ~= '' then o[#o + 1] = l end end return o end
local function lines(path) return words(file.reads(path) or '') end

local function side(fixed, asked) fixed = math.tointeger(fixed) if fixed and fixed > 0 then return fixed end asked = math.tointeger(tonumber(asked)) return asked and asked > 0 and asked or 640 end      -- a side the model leaves open is the caller's
local M = {} M.__index = M M.__tostring = function(self) return self.closed and 'yolo_onnx{closed}' or 'yolo_onnx{open}' end
function Y.new(o)
  if type(o) ~= 'table' then o = {} end local path = o.model_path if path == nil and type(o.model_dir) == 'string' then for _, n in ipairs { 'model.onnx', 'yolo.onnx' } do if path == nil and there(o.model_dir .. '/' .. n) then path = o.model_dir .. '/' .. n end end end if path == nil then fail('model file not found: specify model_path') end if not there(path) then fail('model file not found: ' .. tostring(path)) end
  local asked = o.task == nil and 'detect' or tostring(o.task) local profile = PROFILE[asked:lower()] or fail('unsupported profile task: ' .. asked) local task = profile == 'track' and 'detect' or profile
  local own = profile_of(o.profile) if own then profile, task = own.task, own.task end                  -- without a profile, keypoints and masks count as classes here, as in the original
  local names = o.class_names if type(names) == 'string' then if not there(names) then fail('class_names file not found: ' .. names) end names = lines(names) elseif type(names) ~= 'table' then names = nil end
  local providers = {} if type(o.providers) == 'table' then for i, p in ipairs(o.providers) do providers[i] = tostring(p):lower() end end if #providers == 0 then providers[1] = 'cpu' end
  if o.use_gpu then fail('use_gpu has been removed; pass providers = {"coreml", "cpu"} or providers = {"cpu"} explicitly') end
  local lib = ort() local session, e = lib.session(path, { providers = providers, intra_op_num_threads = math.tointeger(tonumber(o.threads)) }) if not session then fail(tostring(e)) end
  local input = session:input_info(1) local shape = input.shape or {} local outputs, output_names = {}, session:output_names() for i, n in ipairs(output_names) do outputs[i] = { name = n, shape = session:output_info(i).shape } end
  local coreml = false for _, p in ipairs(providers) do coreml = coreml or p == 'coreml' end
  local schema = schema_from(schema_with(SCHEMA[task == 'obb' and 'obb' or task == 'classify' and 'classify' or 'detect'](), own), o) local decoder, why = lib.create_decoder(schema) if not decoder then session:close() fail(tostring(why)) end
  local self = setmetatable({ closed = false, confidence = tonumber(o.confidence) or 0.25, iou = tonumber(o.iou) or 0.45, decoder = decoder, decoder_schema = schema, class_names = names,
    input_height = side(shape[3], o.input_height), input_width = side(shape[4], o.input_width), max_det = o.max_det,      -- max_det is kept and has no effect here, as in the original: give it to detect()
    output_names = output_names, session = session, task = task,
    model_info = { input_name = input.name, input_shape = shape, model_path = path, outputs = outputs, providers = providers, used_coreml = coreml } }, M)
  if type(o.tracker) == 'table' then self.tracker = tracker(o.tracker) end hidden[self], profiles[self] = profile, own return self
end
Y.create, Y.open = Y.new, Y.new

local function picture(v)
  if is_image(v) then return v end
  if type(v) ~= 'string' or v == '' then error('image load failed: expected path, bytes, base64 or image object', 4) end
  local im if not v:find('\0', 1, true) and #v < 4096 and there(v) then im = image.load_file(v) elseif v:sub(1, 4) == '\x89PNG' or v:sub(1, 2) == '\xff\xd8' then im = image.load_data(v)
  elseif #v > 32 then local body = v:match('^data:[^,]*;base64,(.*)$') or v if not body:find('[^%w+/=%s]') then local ok, raw = pcall(utils.base64_decode, (body:gsub('%s', ''))) if ok and raw then im = image.load_data(raw) end end end
  if not is_image(im) then error('image load failed: unsupported path/raw/base64 input', 4) end return im
end
-- The output with the detections, how the picture lies in the input (letterbox in the middle), all outputs.
local function main_output(self) local p = profiles[self] return p and type(p.outputs) == 'table' and math.tointeger(tonumber(p.outputs.det)) or 1 end
local function infer(self, v, given)
  if self.closed then error('object is closed', 3) end local im = picture(v) local lib = ort()
  local other = runner[self] if other then local outs, meta = other(self, im, given) if not outs then error(meta, 3) end return outs[main_output(self)] or outs[1], meta, outs end
  local t, meta = lib.tensor_from_image(im, { width = self.input_width, height = self.input_height, layout = 'nchw', channel_order = 'rgb', scale = 1 / 255, resize_mode = self.task == 'classify' and 'stretch' or 'letterbox', pad_color = 0x727272 }) if not t then error(meta, 3) end
  local out, e = self.session:run({ t }) if not out then error(e, 3) end return out[main_output(self)] or out[1], meta, out
end
-- (object, options | confidence, iou) -> confidence, iou, most, set of classes, whether boxes of different classes leave each other alone
local function limits(self, o, second)
  if type(o) == 'number' then o = { confidence = o, iou = second } elseif type(o) ~= 'table' then o = { iou = second } end local own = defaults[self] or {}      -- defaults: what yolo_ncnn was made with; the ONNX objects have none
  local ids, set = o.class_ids or own.class_ids if type(ids) == 'table' then set = {} for _, c in ipairs(ids) do set[c] = true end end
  local aware = true if own.class_agnostic ~= nil then aware = not own.class_agnostic end if o.class_aware ~= nil then aware = o.class_aware and true or false end if o.class_agnostic and not defaults[self] then aware = false end
  return tonumber(o.confidence) or tonumber(o.conf) or self.confidence, tonumber(o.iou) or defaults[self] and tonumber(o.iou_threshold) or self.iou, math.tointeger(tonumber(o.max_det or defaults[self] and o.top_k or own.max_det) or 0) or 0, set, aware
end
local function f32(v) return (('<f'):unpack(('<f'):pack(v))) end                       -- with a tracker or a profile the original's places are numbers of 32 bits (28 Dec 2026)
local floats = setmetatable({}, { __mode = 'k' })                                          -- detectors whose places are never whole numbers (yolo_ncnn: 0.0 at the edge, where yolo_onnx gives 0; 28 Dec 2026)
local function fit(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function decode(self, out, least, over, most, set, aware)
  local list, e = self.decoder:decode(out, { confidence = least, iou = over, class_aware = aware }) if not list then error(e, 3) end
  if set then local kept = {} for _, d in ipairs(list) do if set[d.class_id] then kept[#kept + 1] = d end end list = kept end
  if most > 0 then for i = #list, most + 1, -1 do list[i] = nil end end return list
end
-- One row or one column of numbers of the detections' output. -> function(row) -> its numbers, function(number of the column) -> the column | nil
local function reader(out)
  local s = out:shape() if #s == 3 then out = out:select(1, 1) s = out:shape() end if #s ~= 2 then return end
  local first = s[2] < 5 or s[1] >= 5 and s[1] <= s[2] local wide = first and s[1] or s[2]                  -- first: the numbers of a row stand below each other (the rule of the decoder)
  return function(row) return out:select(first and 2 or 1, row):to_table() end, function(at) return at <= wide and out:select(first and 1 or 2, at):to_table() or nil end
end
-- Rows of the model's output that the detections came from (counted from 1): the row with that score for that class, at that place.
local function rows_of(out, list, start)
  local _, column = reader(out) if not column or #list == 0 then return end start = math.tointeger(start) or 4
  local cache, xs, ys = {}, column(1), column(2) for _, d in ipairs(list) do
    local col = cache[d.class_id] if col == nil then col = column(start + 1 + d.class_id) or false cache[d.class_id] = col end local x, y = (d.box[1] + d.box[3]) / 2, (d.box[2] + d.box[4]) / 2
    if col then for i, v in ipairs(col) do if v == d.score and (d.row_index == nil or math.abs(xs[i] - x) + math.abs(ys[i] - y) < 0.05) then local sure = math.abs(xs[i] - x) + math.abs(ys[i] - y) < 0.05 d.row_index = i if sure then break end end end end
  end
end
-- what a detector with a profile looks for beside the boxes: 'pose', 'seg' or nothing
local function kind_of(self) local p = profiles[self] if not p then return end local t = p.task if t == 'track' then t = type(p.track) == 'table' and p.track.base_task or nil end return SAME[t] or t end
local function add_keypoints(list, out, m, p)
  local row = reader(out) if not row then return end local start, count, dim = math.tointeger(p.keypoint_start), math.tointeger(p.keypoint_count), math.tointeger(p.keypoint_dim) or 3
  for _, d in ipairs(list) do
    local v, points = d.row_index and row(d.row_index), {} if v then if #v < start + count * dim then error('slice range out of range', 3) end
      for k = 1, count do local at = start + (k - 1) * dim points[k] = { x = f32(fit((v[at + 1] - m.offset_x) / m.scale_x, 0, m.src_width)), y = f32(fit((v[at + 2] - m.offset_y) / m.scale_y, 0, m.src_height)), score = dim > 2 and v[at + 3] or nil } end
      d.keypoints = points end
  end
end
-- mask = { width, height: of the small picture that covers the whole input; bits = { [y * width + x + 1] = 1 }; bounds = { x1, y1, x2, y2 } without the last ones; pixel_count }, cut at the box
local function add_masks(self, list, raw, out, proto, p)
  if #list == 0 then return end if type(proto) ~= 'userdata' and type(proto) ~= 'table' then error('seg profile requires a proto output', 3) end
  local s = proto:shape() if #s == 4 then proto = proto:select(1, 1) s = proto:shape() end local start, dim, C, H, W = math.tointeger(p.coeff_start), math.tointeger(p.coeff_dim), s[1], s[2], s[3]
  if #s ~= 3 or C < dim then error('seg profile requires a proto output', 3) end if proto:type() ~= 'float32' then proto = proto:to('float32') end local b, row, least = proto:bytes(), reader(out), tonumber(p.threshold) or 0.0
  for i, d in ipairs(list) do
    local v, r = d.row_index and row(d.row_index), raw[i] if v then if #v < start + dim then error('slice range out of range', 3) end
      local x1, y1 = fit(math.floor(r[1] * W / self.input_width), 0, W), fit(math.floor(r[2] * H / self.input_height), 0, H) local x2, y2 = fit(math.ceil(r[3] * W / self.input_width), 0, W), fit(math.ceil(r[4] * H / self.input_height), 0, H)
      local n = math.tointeger(x2 - x1) local bits, count, bx1, by1, bx2, by2, sum, form = {}, 0, W, H, 0, 0, {}, n > 0 and '<' .. ('f'):rep(n)
      if n > 0 and n <= 4000 then for y = math.tointeger(y1), math.tointeger(y2) - 1 do for x = 1, n do sum[x] = 0.0 end
        for c = 1, dim do local k = v[start + c] if k ~= 0 then local part = { form:unpack(b, (((c - 1) * H + y) * W + math.tointeger(x1)) * 4 + 1) } for x = 1, n do sum[x] = sum[x] + k * part[x] end end end
        for x = 1, n do if sum[x] > least then local X = math.tointeger(x1) + x - 1 bits[y * W + X + 1] = 1 count = count + 1 if X < bx1 then bx1 = X end if X >= bx2 then bx2 = X + 1 end if y < by1 then by1 = y end by2 = y + 1 end end end end
      d.mask = { width = W, height = H, bits = bits, pixel_count = count, bounds = count > 0 and { bx1, by1, bx2, by2 } or nil } end
  end
end
local function detections(self, v, o, with_rows, parts, second)
  local least, over, most, set, aware = limits(self, o, second) local out, m, outs = infer(self, v, o) local list = decode(self, out, least, over, most, set, aware) local p = profiles[self]
  if #list > 0 and list[1].box == nil then error('detections need a box: this object decodes ' .. tostring(self.task), 3) end
  if with_rows or p then rows_of(out, list, p and type(p.decode) == 'table' and p.decode.class_start) end
  local w, h, names, raw = m.src_width, m.src_height, self.class_names, {}
  local f32 = (with_rows or p) and f32 or floats[self] and function(v) return v + 0.0 end or function(v) return v end
  for i, d in ipairs(list) do
    local b = d.box raw[i] = b
    local x1, y1, x2, y2 = f32(fit((b[1] - m.offset_x) / m.scale_x, 0, w)), f32(fit((b[2] - m.offset_y) / m.scale_y, 0, h)), f32(fit((b[3] - m.offset_x) / m.scale_x, 0, w)), f32(fit((b[4] - m.offset_y) / m.scale_y, 0, h))
    d.box, d.x1, d.y1, d.x2, d.y2, d.width, d.height, d.cx, d.cy = { x1, y1, x2, y2 }, x1, y1, x2, y2, x2 - x1, y2 - y1, (x1 + x2) / 2, (y1 + y2) / 2
    if names then d.label = names[d.class_id + 1] end
  end
  if parts == 'pose' then add_keypoints(list, out, m, p.pose) elseif parts == 'seg' then add_masks(self, list, raw, out, outs[type(p.outputs) == 'table' and math.tointeger(tonumber(p.outputs.proto)) or 2], p.seg) end
  return list
end
-- The middle, then the corners are cut at the picture, the sides w and h stay as they are. A detector with a profile reads the angle from the last number of the row (original, 28 Dec 2026).
local turned = setmetatable({}, { __mode = 'k' })
local function rotated(self, v, o, second)
  local least, over, most, set, aware = limits(self, o, second) local out, m = infer(self, v, o) local names, p, with = self.class_names, profiles[self], self
  if self.task ~= 'obb' and p then local d = type(p.decode) == 'table' and p.decode or {} if not turned[self] then turned[self] = assert(ort().create_decoder { task = 'obb', box_format = 'cxcywh', class_start = d.class_start or 4, class_end = d.class_end or -1, score_mode = 'class_only', prediction_layout = 'auto', angle_index = -1 }) end with = { decoder = turned[self] } end
  local list, w, h = decode(with, out, least, over, most, set, aware), m.src_width, m.src_height
  for _, d in ipairs(list) do
    if d.theta == nil then error('rotated boxes need an obb model: this object decodes ' .. tostring(self.task), 3) end
    d.cx, d.cy, d.w, d.h = fit((d.cx - m.offset_x) / m.scale_x, 0, w), fit((d.cy - m.offset_y) / m.scale_y, 0, h), d.w / m.scale_x, d.h / m.scale_y
    local c, s = math.cos(d.theta), math.sin(d.theta) local ax, ay, bx, by = d.w / 2 * c, d.w / 2 * s, -d.h / 2 * s, d.h / 2 * c
    local function at(x, y) return { x = fit(d.cx + x, 0, w), y = fit(d.cy + y, 0, h) } end d.points = { at(ax + bx, ay + by), at(ax - bx, ay - by), at(-ax - bx, -ay - by), at(-ax + bx, -ay + by) }
    local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge for _, p in ipairs(d.points) do x1, y1, x2, y2 = math.min(x1, p.x), math.min(y1, p.y), math.max(x2, p.x), math.max(y2, p.y) end
    d.box, d.x1, d.y1, d.x2, d.y2, d.width, d.height = { x1, y1, x2, y2 }, x1, y1, x2, y2, x2 - x1, y2 - y1 if names then d.label = names[d.class_id + 1] end
  end
  return list
end
function M:detect(v, o, iou) return detections(self, v, o, nil, nil, iou) end                -- (picture, options | confidence, iou)
function M:track(v, o, iou)
  local list = detections(self, v, o, true, kind_of(self), iou) if not self.tracker then self.tracker = tracker() end
  local r, e = self.tracker:update(list) if not r then error(e, 2) end return r
end
function M:obb(v, o, iou) if self.task == 'detect' and not profiles[self] then return detections(self, v, o, nil, nil, iou) end return rotated(self, v, o, iou) end M.detect_obb = M.obb
function M:classify(v, o)
  o = type(o) == 'table' and o or {} local classes, logits local top = math.tointeger(tonumber(o.topk) or 5) or 5
  if self.task == 'classify' then local out = infer(self, v, o) local e classes, e = self.decoder:decode(out, { top_k = top, apply_softmax = o.apply_softmax }) if not classes then error(e, 2) end
    if o.return_logits then local n = 1 for _, d in ipairs(out:shape()) do n = n * d end logits = out:reshape({ n }):to_table() end
  else classes = {} local least, over, most, set, aware = limits(self, o) for i, d in ipairs(decode(self, (infer(self, v, o)), least, over, most, set, aware)) do if i > top then break end classes[i] = { box = d.box, class_id = d.class_id, score = d.score } end end      -- a detector: the first `topk` boxes as the model gives them, not turned into places of the picture (original, 28 Dec 2026)
  local best = classes[1] or {} return { class_id = best.class_id, score = best.score, classes = classes, logits = logits }
end
function M:pose(v, o, iou)
  if self.closed then error('object is closed', 2) end local p = profiles[self] p = p and p.pose
  if type(p) ~= 'table' or not math.tointeger(p.keypoint_start) or not math.tointeger(p.keypoint_count) then error('pose profile requires pose.keypoint_start and pose.keypoint_count', 2) end return detections(self, v, o, true, 'pose', iou)
end
function M:segment(v, o, iou)
  if self.closed then error('object is closed', 2) end local p = profiles[self] p = p and p.seg
  if type(p) ~= 'table' or not math.tointeger(p.coeff_start) or not math.tointeger(p.coeff_dim) then error('seg profile requires seg.coeff_start and seg.coeff_dim', 2) end return detections(self, v, o, true, 'seg', iou)
end
function M:predict(v, o, iou) local p = hidden[self] if p == 'track' then return self:track(v, o, iou) elseif p == 'obb' then return rotated(self, v, o, iou) elseif p == 'classify' then return self:classify(v, o) elseif p == 'pose' and profiles[self] then return self:pose(v, o, iou) elseif p == 'seg' and profiles[self] then return self:segment(v, o, iou) end return detections(self, v, o, nil, nil, iou) end
M.run = M.predict
function M:get_model_info() local i = copy(self.model_info) i.decoder_schema, i.input_height, i.input_width, i.task, i.profile = copy(self.decoder_schema), self.input_height, self.input_width, self.task, copy(profiles[self]) return i end
function M:close() if not self.closed then self.closed = true if self.session then self.session:close() end if self.tracker then self.tracker:close() end if self.decoder then self.decoder:release() end end return nil end

-- ---------- paddleocr_onnx ----------
-- Text with PP-OCR models in ONNX form (files of the user: a recogniser, its dictionary, optionally a detector). Fields, defaults, results and messages: the original's answers to two small fixed models
-- (tests/ort/models.py: pp_rec, pp_det), 26 Dec 2026. How the picture is prepared: its answers to models that give their own input back, 28 Dec 2026 (tests/ort/observed_prep.lua).
local P = { AUTHOR = 'XXTouch', VERSION = '0.1.1' } P.__index = P MODULES.paddleocr_onnx = P
local O = {} O.__index = O O.__tostring = function(self) return self.closed and 'paddleocr_onnx{closed}' or 'paddleocr_onnx{open}' end
local function resource(path, name) if path == nil then error('resource not found: ' .. name, 3) end if not there(path) then error('resource not found: ' .. tostring(path), 3) end return path end
local function flag(v, d) if v == nil then return d end return v and true or false end
-- The options of `new` that the finder of text takes, as the original keeps them.
local function det_options(o)
  return { det_db_box_thresh = o.det_db_box_thresh or 0.5, det_db_thresh = o.det_db_thresh or 0.3, det_db_unclip_ratio = o.det_db_unclip_ratio or 1.6, det_db_use_dilate = flag(o.det_db_use_dilate, false), det_use_polygon_score = flag(o.det_use_polygon_score, true), max_side_len = o.max_side_len or 960 }
end
local function open_model(path, kind, providers, threads)
  local session, e = ort().session(path, { providers = providers, intra_op_num_threads = math.tointeger(tonumber(threads)) }) if not session then error(tostring(e), 3) end
  local input = session:input_info(1) local outputs, names = {}, session:output_names() for i, n in ipairs(names) do outputs[i] = { name = n, shape = session:output_info(i).shape } end
  local coreml = false for _, p in ipairs(providers) do coreml = coreml or p == 'coreml' end
  return { input_name = input.name, model_path = path, output_names = names, session = session, model_info = { input_name = input.name, input_shape = input.shape or {}, kind = kind, model_path = path, outputs = outputs, providers = providers, used_coreml = coreml } }
end
function P.new(o)
  if type(o) ~= 'table' then o = {} end local rd, dd = o.rec_model_dir or o.model_dir, o.det_model_dir or o.model_dir      -- folders with rec.onnx, dict.txt, det.onnx
  local function within(dir, name) local p = type(dir) == 'string' and dir .. '/' .. name if p and there(p) then return p end end
  if o.use_gpu then fail('use_gpu has been removed; pass providers = {"coreml", "cpu"} or providers = {"cpu"} explicitly') end
  local rec_path = resource(o.rec_model_path or within(rd, 'rec.onnx'), 'rec.onnx') local dict = resource(o.dict_path or within(rd, 'dict.txt'), 'dict.txt') local det_path = o.det_model_path or within(dd, 'det.onnx') if det_path ~= nil then resource(det_path) end
  local providers = {} if type(o.providers) == 'table' then for i, p in ipairs(o.providers) do providers[i] = tostring(p):lower() end end if #providers == 0 then providers[1] = 'cpu' end
  local charset = lines(dict) table.insert(charset, 1, '') if o.use_space_char ~= false then charset[#charset + 1] = ' ' end                                    -- the blank first, a space last
  local self = setmetatable({ closed = false, charset = charset, det_config = det_options(o),
    rec_config = { apply_softmax = flag(o.rec_apply_softmax, false), batch = flag(o.rec_batch, false), batch_min_size = o.rec_batch_min_size or 3, batch_size = o.rec_batch_size or 8, bucket_width = flag(o.rec_bucket_width, true), bucket_width_stride = o.rec_bucket_width_stride or 16, values_are_probabilities = flag(o.rec_values_are_probabilities, true) } }, O)
  self.rec = open_model(rec_path, 'rec', providers, o.threads) self.rec.dict_path = dict if det_path ~= nil then self.det = open_model(det_path, 'det', providers, o.threads) end return self
end
P.create, P.open = P.new, P.new
local function alive(self) if self.closed then error('object is closed', 3) end end
local function run(model, t) if model.forward then local out, e = model.forward(t) if not out then error(tostring(e), 4) end return out end local out, e = model.session:run({ t }) if not out then error('onnx run failed: ' .. tostring(e), 4) end return out[1] end      -- forward: a model of another backend
-- One line of text: the best column of every step, repeats and blanks left out; the confidence is the mean of the values taken: as the model gives them, after a softmax, or 0.0 when they are said to be no probabilities.
local function share(row, top) local all = 0.0 for _, v in ipairs(row) do all = all + math.exp(v - top) end return 1 / all end              -- the softmax of the largest number of a row
local function read_line(self, t)
  local out = run(self.rec, t) local s = out:shape() if #s == 3 then out = out:select(1, 1) end
  local c_ = self.rec_config local best, top = out:argmax(2):to_table(), out:max(2):to_table() local ids, text, sum, last = {}, {}, 0, nil
  for i, c in ipairs(best) do c = math.tointeger(c) - 1 if c ~= 0 and c ~= last then ids[#ids + 1] = c text[#text + 1] = self.charset[c + 1] or '' sum = sum + (c_.apply_softmax and share(out:select(1, i):to_table(), top[i]) or top[i]) end last = c end
  return { text = table.concat(text), indices = ids, confidence = #ids > 0 and (c_.apply_softmax or c_.values_are_probabilities) and sum / #ids or 0.0 }
end
local function line_size(self, w, h)
  local H = self.rec.model_info.input_shape[3] if math.type(H) ~= 'integer' or H < 1 then H = 32 end local c = self.rec_config if self.rec.rows then H = math.tointeger(tonumber(c.image_height)) or 48 end local W = math.max(1, math.ceil(H * w / math.max(h, 1)))
  if self.rec.rows then local step = c.bucket_width and tonumber(c.bucket_width_stride) or 1 W = math.max(W, tonumber(c.min_width) or 1) if step > 1 then W = math.ceil(W / step) * step end W = math.min(W, tonumber(c.max_width) or W) end return math.tointeger(W) or math.ceil(W), H      -- rows: a model that cannot name its height (ncnn), see image_yolo_backends.lua
end
-- Asked of the original on 28 Dec 2026 with models that give their own input back: red first, the width of the line rounded up (`bucket_width` has no effect on single lines), 32 rows when the model does not name a height.
local LINE = { layout = 'nchw', channel_order = 'rgb', scale = 1 / 255, mean = { 0.5, 0.5, 0.5 }, std = { 0.5, 0.5, 0.5 } }
local function with(base, more) local o = {} for k, v in pairs(base) do o[k] = v end for k, v in pairs(more) do o[k] = v end return o end
function O:recognize_line(v, o)                                                                -- { return_text_only = true }: the text alone
  local im = picture(v) alive(self) local w, h = im:size() local W, H = line_size(self, w, h)
  local t, e = ort().tensor_from_image(im, with(LINE, { width = W, height = H })) if not t then error(e, 2) end local r = read_line(self, t) if type(o) == 'table' and o.return_text_only then return r.text end return r
end
function O:classification(v) return self:recognize_line(v).text end                           -- without a direction model the original answers with the text of the line
-- Lines from the top down, those at the same height (10 pixels at most apart) from the left. The rule and the way it treats steps of lines (table.sort): original, 28 Dec 2026.
local function in_order(list)
  local function before(a, b) local p, q = a.box[1], b.box[1] if math.abs(p.y - q.y) <= 10 then return p.x < q.x end return p.y < q.y end
  if not pcall(table.sort, list, before) then table.sort(list, function(a, b) local p, q = a.box[1], b.box[1] if p.y ~= q.y then return p.y < q.y end return p.x < q.x end) end return list      -- the rule is no true order: table.sort may refuse it
end
local function find(self, im)
  local det = rawget(self, 'det') if det == nil then error('no detection model: give det_model_path', 3) end local c, lib = self.det_config, ort() local w, h = im:size()
  local r = math.min(1, c.max_side_len / math.max(w, h)) local function side(v) return math.max(32, math.floor(v * r / 32) * 32) end local W, H = side(w), side(h)
  local t, e = lib.tensor_from_image(im, { width = W, height = H, layout = 'nchw', channel_order = 'rgb', scale = 1 / 255, mean = { 0.485, 0.456, 0.406 }, std = { 0.229, 0.224, 0.225 } }) if not t then error(e, 3) end
  local list, why = lib.db_postprocess(run(det, t), { thresh = c.det_db_thresh, box_thresh = c.det_db_box_thresh, unclip_ratio = c.det_db_unclip_ratio, use_dilate = c.det_db_use_dilate, use_polygon_score = c.det_use_polygon_score,
    meta = { scale_x = W / w, scale_y = H / h, src_width = w, src_height = h } }) if not list then error(why, 3) end
  local out = {} for i, d in ipairs(list) do
    local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge for _, p in ipairs(d.points) do x1, y1, x2, y2 = math.min(x1, p.x), math.min(y1, p.y), math.max(x2, p.x), math.max(y2, p.y) end
    local x, y = math.tointeger(math.floor(x1)), math.tointeger(math.floor(y1)) out[i] = { box = d.points, confidence = d.score, x = x, y = y, w = math.tointeger(math.ceil(x2)) - x, h = math.tointeger(math.ceil(y2)) - y }
  end
  return in_order(out)
end
function O:detect(v) local im = picture(v) alive(self) return find(self, im) end
-- What `ocr` counted, for { return_stats = true }. Lines are always read one by one here: `batch` is kept and only named.
local function stats(self, n)
  local c = self.rec_config local rec = { batch_count = 0, enabled = c.batch and true or false, run_count = n, single_count = n, total_detections = n } if self.rec.rows then return { det = { count = n }, rec = rec } end
  rec.bucket_width_enabled, rec.bucket_width_stride, rec.group_count, rec.max_batch, rec.padded_count, rec.requested_batch_min_size, rec.requested_batch_size, rec.skipped_small_batch_count = c.bucket_width, c.bucket_width_stride, 0, 0, 0, c.batch_min_size, c.batch_size, 0 return { det = { count = n }, rec = rec }
end
function O:ocr(v, o)
  local im = picture(v) alive(self) local found, lib, texts = find(self, im), ort(), {}
  for i, d in ipairs(found) do
    local b = d.box local function side(p, q) return math.floor(math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) + 0.5) end local w, h = math.max(side(b[1], b[2]), side(b[4], b[3])), math.max(side(b[1], b[4]), side(b[2], b[3]))
    if h >= 1.5 * w then                                                                     -- a tall place is text turned a quarter: read from top to bottom. The cut out pixels are turned, so the first row is the last column, one pixel inside
      local ux, uy = (b[2].x - b[1].x) / math.max(w, 1), (b[2].y - b[1].y) / math.max(w, 1) local function at(q) return { x = q.x - ux, y = q.y - uy } end b, w, h = { at(b[2]), at(b[3]), at(b[4]), at(b[1]) }, h, w
    end
    local W, H = line_size(self, w, h) local t, e = lib.tensor_from_quad(im, b, with(LINE, { width = W, height = H })) if not t then error(e, 2) end
    local r = read_line(self, t) d.det_confidence, d.confidence, d.text = d.confidence, r.confidence, r.text texts[i] = r.text
  end
  return { lines = found, text = table.concat(texts, '\n'), stats = type(o) == 'table' and o.return_stats and stats(self, #found) or nil }
end
O.recognize = O.ocr O.det = O.detect
function O:get_model_info() local det = rawget(self, 'det') return { det = det and copy(det.model_info) or nil, rec = copy(self.rec.model_info), det_config = copy(self.det_config), rec_config = copy(self.rec_config), dict_path = self.rec.dict_path } end
function O:close() if not self.closed then self.closed = true self.rec.session:close() local det = rawget(self, 'det') if det then det.session:close() end end return nil end
-- yolo_ncnn, paddleocr_ncnn, yolo_coreml, yolo_profile_runtime: image_yolo_backends.lua, on the parts above
if E.more then for name, module in pairs(E.more { image = image, is = is_image, tracker = tracker, tasks = TASKS, profile = PROFILE, schema = SCHEMA, hidden = hidden, runner = runner, there = there, copy = copy, lines = lines, picture = picture,
  profiles = profiles, profile_of = profile_of, schema_with = schema_with, same = SAME, dictionary = E.dictionary, profile_runtime = E.profile_runtime, words = words, yolo = M, ocr = O, limits = limits, decode = decode, floats = floats, defaults = defaults, schema_from = schema_from, det_options = det_options, flag = flag }) do MODULES[name] = module end end
return MODULES
