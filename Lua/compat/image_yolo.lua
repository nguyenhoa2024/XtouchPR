-- yolo_onnx and yolo_tracker: modules that the original (1.3.8-20261225) carries as Lua files of its own. Written from what that original answered on the phone on 26 Dec 2026
-- (names, options, defaults, fields, result tables, messages), on top of our own onnxruntime module. Nothing was read from its files. What could not be observed is not here: see docs/ORIGINAL-20261225.md.
-- E = { image = image, is = image.is }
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
return MODULES
