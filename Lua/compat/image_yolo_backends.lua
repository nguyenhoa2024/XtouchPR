-- yolo_ncnn, paddleocr_ncnn, yolo_coreml, yolo_profile_runtime: the other backends of the original's yolo and PP-OCR modules (1.3.8-20261225), on the objects of image_yolo.lua.
-- yolo_ncnn and paddleocr_ncnn: options, defaults, fields and results are what the original answered for small models on 26 Dec 2026 (docs/ORIGINAL-20261225.md).
-- yolo_coreml: its names, version and the messages of `new` and `compile_model_cached` without a usable model were seen; an OPEN object follows yolo_onnx and is UNVERIFIED.
-- P = parts of image_yolo.lua: { image, is, tracker, tasks, profile, schema, hidden, runner, profiles, profile_of, schema_with, dictionary, there, copy, lines, words, picture, yolo = methods of a detector, ocr = methods of a reader }
local P = ...
local MODULES = {}
local function ort() return require('onnxruntime') end
local function ncnn() return require('ncnn') end
local function fail(text) error(text, 3) end
local function opts_of(o) if o ~= nil and type(o) ~= 'table' and type(o) ~= 'string' then error(("attempt to index a %s value (local 'opts')"):format(type(o)), 3) end return type(o) == 'table' and o or {} end
local function whole(v, d) return math.tointeger(tonumber(v) or d) or d end
local function is_dir(p) return type(p) == 'string' and file.exists(p) == 'directory' end
-- A class of objects that has the methods of `base` and its own name and way to close.
local function class(name, base, close)
  local C = {} for k, v in pairs(base) do if k:sub(1, 2) ~= '__' then C[k] = v end end C.__index = C
  C.__tostring = function(self) return self.closed and name .. '{closed}' or name .. '{open}' end
  function C:close() if not self.closed then self.closed = true close(self) if self.tracker then self.tracker:close() end if self.decoder then self.decoder:release() end end return nil end
  return C
end
-- The picture as the detectors want it: in the middle of the input, sides in proportion, grey around it, RGB from 0 to 1; for classification it fills the whole input (original, yolo_onnx and yolo_ncnn, 28 Dec 2026). -> tensor {1, 3, H, W}, how it lies
local LOOK = { 'width', 'height', 'channel_order', 'scale', 'resize_mode', 'letterbox_mode', 'pad_color', 'mean', 'std' }      -- what a caller of yolo_ncnn may choose otherwise, for the object or for one picture (original, 28 Dec 2026)
local function letterboxed(lib, self, im, own, given)
  local o = { width = self.input_width, height = self.input_height, layout = 'nchw', channel_order = 'rgb', scale = 1 / 255, resize_mode = self.task == 'classify' and 'stretch' or 'letterbox', pad_color = 0x727272 }
  for _, from in ipairs { own or {}, type(given) == 'table' and given or {} } do for _, k in ipairs(LOOK) do if from[k] ~= nil then o[k] = from[k] end end end return lib.tensor_from_image(im, o)
end
-- What every detector object has, whatever runs the model.
local function detector(C, o, info)
  local asked = o.task == nil and 'detect' or tostring(o.task) local profile = P.profile[asked:lower()] or fail('unsupported profile task: ' .. asked) local task = profile == 'track' and 'detect' or profile
  local own = P.profile_of(o.profile, C.profiled and (P.same[asked:lower()] or asked:lower()) or nil) if own then profile, task = own.task, own.task end      -- profiled: the usual profile of the task is there without asking
  local names = o.class_names if type(names) == 'string' then if not P.there(names) then fail('class_names file not found: ' .. names) end names = P.lines(names) elseif type(names) ~= 'table' then names = nil end
  local schema = P.schema_from(P.schema_with(P.schema[task == 'obb' and 'obb' or task == 'classify' and 'classify' or 'detect'](), own), o) local decoder, why = ort().create_decoder(schema) if not decoder then fail(tostring(why)) end
  local self = setmetatable({ closed = false, confidence = tonumber(o.confidence) or 0.25, iou = tonumber(o.iou) or 0.45, decoder = decoder, decoder_schema = schema, class_names = names, task = task, model_info = info }, C)
  if type(o.tracker) == 'table' then self.tracker = P.tracker(o.tracker) end P.hidden[self], P.profiles[self] = profile, own return self
end

-- ---------- ncnn models: one matrix in, the named ones out ----------
-- (net, name of the input, names of the outputs) -> function(tensor {1, c, h, w}) -> { tensor with a leading 1, ... } | nil, reason
local function forward_ncnn(net, input, names)
  return function(t)
    local s = t:shape() local m, e = ncnn().mat_from_bytes('float32', { s[2], s[3], s[4] }, t:bytes()) if not m then return nil, e end
    local r, why = net:run({ [input] = m }, names) m:release() if not r then return nil, 'ncnn run failed: ' .. tostring(why) end
    local all = {} for i = 1, #names do local out = r[i] local shape = out:shape() table.insert(shape, 1, 1) local back, e2 = ort().tensor_from_bytes('float32', shape, out:bytes()) out:release() if not back then return nil, e2 end all[i] = back end return all
  end
end
local function open_ncnn(param, model, o, input, output)
  local net, e = ncnn().net { param_path = param, model_path = model, num_threads = o.num_threads, threads = o.threads, use_vulkan_compute = o.use_vulkan_compute, fallback_to_cpu = o.fallback_to_cpu, light_mode = o.light_mode } if not net then return nil, e end
  input = input or net:input_names()[1] or 'in0' output = output or net:output_names()[1] or 'out0' return net, input, output
end
-- The two files of a model in a folder: <name>.param and <name>.bin for the first name that is there.
local function pair_in(dir, names) if not is_dir(dir) then return end for _, n in ipairs(names) do local a, b = dir .. '/' .. n .. '.param', dir .. '/' .. n .. '.bin' if P.there(a) and P.there(b) then return a, b end end end

-- ---------- yolo_ncnn ----------
local YN = { _VERSION = '0.1.0' } MODULES.yolo_ncnn = YN
function YN.version() return YN._VERSION end
function YN.backend_version() return ncnn().version() end
function YN.has_vulkan() return false end
function YN.supported_tasks() return { table.unpack(P.tasks) } end
local YNO = class('yolo_ncnn', P.yolo, function(self) if self.net then self.net:close() end end)
YNO.__tostring = nil do local close = YNO.close function YNO:close() close(self) return true end end function YNO:get_model_info() local i = P.yolo.get_model_info(self) i.decoder_schema = {} for _, x in ipairs(i.outputs) do x.shape = x.shape or {} end return i end YNO.profiled = true
-- the entries of a detector have their sides too
local function layout_of(v, level) if v ~= nil and v ~= 'nchw' and v ~= 'chw' then error('yolo_ncnn only supports CHW input; layout=' .. tostring(v) .. ' is invalid', level + 1) end end
function YNO:classify(v, o) local r = P.yolo.classify(self, v, o) for _, d in ipairs(r.classes) do local b = d.box if b then d.x1, d.y1, d.x2, d.y2, d.width, d.height = b[1], b[2], b[3], b[4], b[3] - b[1], b[4] - b[2] end end return r end      -- a plain table whose close says true (original, 26 Dec 2026)
YN.new = function(o)
  o = opts_of(o) local param, model = o.param_path, o.model_path if type(o.layout) == 'string' and o.layout ~= 'nchw' and o.layout ~= 'chw' then return nil, 'yolo_ncnn only supports CHW input; layout=' .. o.layout .. ' is invalid' end
  if type(param) ~= 'string' or model == nil then param, model = pair_in(o.model_dir, { 'model.ncnn', 'model', 'yolo' }) end      -- model.ncnn.*: the names Ultralytics writes
  if param == nil then fail('ncnn model not found: specify model_dir or param_path/model_path') end
  if not P.there(param) then fail('param file not found: ' .. param) end if not P.there(model) then fail('model file not found: ' .. tostring(model)) end
  local net, input, output = open_ncnn(param, model, o, o.input_name, o.output_name or type(o.output_names) == 'table' and o.output_names[1] or nil) if not net then fail(tostring(input)) end
  local ok, self = pcall(detector, YNO, o, { input_name = input, input_shape = {}, param_path = param, model_path = model, outputs = { { name = output } }, backend = 'ncnn' }) if not ok then net:close() error(self, 2) end
  local shown, size, names = P.profiles[self] and P.profiles[self].task or self.task, 640, { output } if shown == 'obb' then size = 1024 elseif shown == 'classify' then size = 224 end      -- the sizes these models are usually trained with; original, 26 Dec 2026
  if shown == 'seg' then local more = net:output_names() names[2] = type(o.output_names) == 'table' and o.output_names[2] or more[2] or 'out1' end self.task = shown
  self.net, self.input_width, self.input_height, self.output_names = net, whole(o.input_width, size), whole(o.input_height, size), names      -- input_size and imgsz are not looked at here
  self.input_name, self.param_path, self.model_path, self.use_vulkan_compute, self.decoder_schema = input, param, model, false, nil self.class_agnostic, self.layout = o.class_agnostic and true or false, o.layout or 'nchw'
  local info = self.model_info info.input_shape, info.input_width, info.input_height, info.output_names, info.providers, info.use_vulkan_compute, info.task = { 3, self.input_height, self.input_width }, self.input_width, self.input_height, P.copy(names), { 'cpu' }, false, self.task
  info.outputs = {} for i, n in ipairs(names) do info.outputs[i] = { name = n, shape = {} } end
  P.floats[self] = true local run = forward_ncnn(net, input, names) local own = { mean = o.mean, std = o.std, scale = o.scale, resize_mode = o.resize_mode, letterbox_mode = o.letterbox_mode, pad_color = o.pad_color, channel_order = o.channel_order }
  for k, v in pairs(own) do self[k] = v end self.max_det, self.class_ids = o.max_det, o.class_ids P.defaults[self] = { max_det = o.max_det, class_ids = o.class_ids, class_agnostic = self.class_agnostic }
  P.runner[self] = function(me, im, given) if type(given) == 'table' then layout_of(given.layout, 4) end local t, meta = letterboxed(ort(), me, im, own, given) if not t then return nil, meta end local out, e = run(t) if not out then return nil, e end return out, meta end
  return self
end

-- ---------- paddleocr_ncnn ----------
local PN = { AUTHOR = 'XXTouch', VERSION = '0.1.0' } PN.__index = PN MODULES.paddleocr_ncnn = PN
function PN.version() return PN.VERSION end
function PN.backend_version() return ncnn().version() end
function PN.has_vulkan() return false end
local PNO = {} for k, v in pairs(P.ocr) do if k:sub(1, 2) ~= '__' then PNO[k] = v end end PNO.__index = PNO
PNO.__tostring = function(self) return self.closed and 'paddleocr_ncnn{closed}' or 'paddleocr_ncnn{open}' end
function PNO:close() if not self.closed then self.closed = true self.rec.net:close() local det = rawget(self, 'det') if det then det.net:close() end end return nil end
local function ocr_model(kind, param, model, o)
  local names = o[kind .. '_output_names'] or kind == 'rec' and o.output_names or nil local net, input, output = open_ncnn(param, model, o, o[kind .. '_input_name'] or kind == 'rec' and o.input_name or nil, o[kind .. '_output_name'] or type(names) == 'table' and names[1] or type(names) == 'string' and names or nil) if not net then error(tostring(input), 3) end
  local all = forward_ncnn(net, input, { output }) return { net = net, input_name = input, output_names = { output }, param_path = param, model_path = model, forward = function(t) local r, e = all(t) return r and r[1], e end, session = net,
    model_info = { input_name = input, input_shape = {}, kind = kind, param_path = param, model_path = model, outputs = { { name = output } }, backend = 'ncnn' } }
end
PN.new = function(o)
  o = opts_of(o) local dir, dets = o.rec_model_dir or o.model_dir, o.det_model_dir or o.model_dir
  local rp, rb = o.rec_param_path or o.param_path, o.rec_bin_path or o.rec_model_path or o.model_path if type(rp) ~= 'string' or type(rb) ~= 'string' then rp, rb = pair_in(dir, { 'rec', 'rec.ncnn' }) end
  if rp == nil or not P.there(rp) or not P.there(rb) then fail('rec ncnn model not found') end
  local dict = o.dict_path if dict == nil and is_dir(dir) then dict = dir .. '/dict.txt' end if dict ~= nil and not P.there(dict) then fail('resource not found: ' .. tostring(dict)) end
  local dp, db = o.det_param_path, o.det_bin_path or o.det_model_path if type(dp) ~= 'string' or type(db) ~= 'string' then dp, db = pair_in(dets, { 'det', 'det.ncnn' }) elseif not P.there(dp) or not P.there(db) then fail('det ncnn model not found') end
  local charset = dict and P.lines(dict) or P.words(P.dictionary()) table.insert(charset, 1, '') if o.use_space_char ~= false then charset[#charset + 1] = ' ' end
  local self = setmetatable({ closed = false, charset = charset, det_config = P.det_options(o),
    rec_config = { apply_softmax = P.flag(o.rec_apply_softmax, false), bucket_width = P.flag(o.rec_bucket_width, true), bucket_width_stride = o.rec_bucket_width_stride or 16, image_height = o.rec_image_height or o.rec_height or 48, max_width = o.rec_max_width or 960, min_width = o.rec_min_width or 16, values_are_probabilities = P.flag(o.rec_values_are_probabilities, true) } }, PNO)
  self.rec = ocr_model('rec', rp, rb, o) self.rec.dict_path, self.rec.rows = dict, true            -- rows: ncnn models name no height, rec_config.image_height does; lines are as wide as the next multiple of bucket_width_stride (original, 28 Dec 2026)
  if dp ~= nil then local ok, det = pcall(ocr_model, 'det', dp, db, o) if not ok then self.rec.net:close() error(det, 2) end self.det, self.det_session = det, det end
  return self
end
PN.create, PN.open = PN.new, PN.new
-- require('paddleocr_ncnn_dict'): the characters of PP-OCRv5 as a list with the blank in front and the space at the end (the reader above keeps its own copy). As the original gave it on 2026-12-27: its
-- entries for " and \ have a backslash before them, all others are the public list.
MODULES.paddleocr_ncnn_dict = function() local t = P.words(P.dictionary()) for i, c in ipairs(t) do if c == '"' or c == '\\' then t[i] = '\\' .. c end end table.insert(t, 1, '') t[#t + 1] = ' ' return t end

-- ---------- yolo_coreml ----------
local YC = { AUTHOR = 'XXTouch', VERSION = '0.1.1' } MODULES.yolo_coreml = YC
function YC.supported_tasks() return { table.unpack(P.tasks) } end
YC.tracker = P.tracker
local function cache_dir() return XXT_HOME_PATH .. '/caches/yolo_coreml' end
local function exists(p) return type(p) == 'string' and file.exists(p) ~= false and file.exists(p) ~= nil end
-- (path of a .mlmodel or .mlpackage) -> path of its compiled form (.mlmodelc), compiled once for each state of the file. Checks and their words: the original's, 26 Dec 2026 (a table, a number and '' are no path).
function YC.compile_model_cached(path)
  if type(path) ~= 'string' or path == '' then fail('model_path is required') end if not path:find('%.mlpackage/?$') and not path:find('%.mlmodel$') then fail('model_path must be .mlpackage or .mlmodel when compiling cache') end
  if not exists(path) then fail('model file not found: ' .. path) end
  local st = file.exists(path) == 'file' and lfs and lfs.attributes and lfs.attributes(path) or nil
  local key = string.sha256 and string.sha256(path .. '|' .. tostring(st and st.size) .. '|' .. tostring(st and st.modification)):sub(1, 24) or (path:gsub('[^%w]', '_'))
  local kept = cache_dir() .. '/' .. key .. '.mlmodelc' if exists(kept) then return kept end
  local made, e = coreml.compile_model(path) if not made then fail(tostring(e)) end
  file.mkdir_p(cache_dir()) local moved = os.rename(made, kept) if moved then return kept end return made
end
function YC.clear_compiled_model_cache() local dir = cache_dir() if not exists(dir) then return true end return file.remove(dir) and true or false end
local YCO = class('yolo_coreml', P.yolo, function(self) if self.request then self.request:close() end end)
YC.new = function(o)
  if o ~= nil and type(o) ~= 'table' and type(o) ~= 'string' then fail(("attempt to index a %s value (local 'options')"):format(type(o))) end if type(o) ~= 'table' then o = {} end
  if o.task ~= nil then P.profile_of({}, o.task) end                   -- a task that is none comes first; model_path is not looked at: compile_model_cached gives the folder to pass here
  local path = o.compiled_model_path if type(path) ~= 'string' or path == '' then fail('compiled_model_path is required') end if not exists(path) then fail('compiled model not found: ' .. path) end
  local ml = coreml local request, e = ml.new_model_request { compiled_model_path = path, compute_units = o.compute_units or o.uses_cpu_only and 'cpu_only' or nil } if not request then fail(tostring(e)) end
  -- the picture goes into the first input that takes a picture or an array
  local features, input, kind, shape = request:input_features(), o.input_name, nil, {}
  for _, name in ipairs(request:input_names()) do local f = features[name] if (input == nil or input == name) and (f.type == 'image' or f.type == 'multi_array') then input, kind, shape = name, f.type, f.shape or {} break end end
  if kind == nil then request:close() fail('the model has no image or multi_array input') end
  local outputs, ofeatures = {}, request:output_features() for _, name in ipairs(request:output_names()) do outputs[#outputs + 1] = { name = name, shape = ofeatures[name].shape, type = ofeatures[name].type } end
  local ok, self = pcall(detector, YCO, o, { input_name = input, input_type = kind, input_shape = shape, compiled_model_path = path, model_path = o.model_path, outputs = outputs, compute_units = request:compute_units(), backend = 'coreml' })
  if not ok then request:close() error(self, 2) end
  local size = whole(o.input_size or o.imgsz, 640)
  self.request, self.input_height, self.input_width, self.output_names = request, whole(o.input_height, math.tointeger(shape[#shape - 1]) or size), whole(o.input_width, math.tointeger(shape[#shape]) or size), request:output_names()
  local wanted = o.output_name
  P.runner[self] = function(me, im)
    local t, meta = letterboxed(ml, me, im) if not t then return nil, meta end local given = t
    if kind == 'image' then local e2 given, e2 = ml.image_from_tensor(t, { layout = 'nchw', channel_order = 'rgb', scale = 255 }) if not given then return nil, e2 end
    elseif #shape == 3 then given = t:squeeze(1) end
    local ok2, r, why = pcall(me.request.predict, me.request, { [input] = given }) if not ok2 then return nil, 'coreml run failed: ' .. tostring(r) end if type(r) ~= 'table' then return nil, 'coreml run failed: ' .. tostring(why) end
    local out = wanted and r[wanted] if out == nil then for _, name in ipairs(me.output_names) do if ml.is_multi_array and ml.is_multi_array(r[name]) or type(r[name]) == 'userdata' then out = r[name] break end end end
    if type(out) ~= 'userdata' then return nil, 'the model gave no multi_array output' end
    local s = out:shape() if #s == 2 then table.insert(s, 1, 1) end local back, e3 = ort().tensor_from_bytes('float32', s, out:to('float32'):bytes()) if not back then return nil, e3 end return back, meta
  end
  return self
end
YC.create, YC.open = YC.new, YC.new

-- ---------- yolo_profile_runtime: image_yolo_profile.lua ----------
MODULES.yolo_profile_runtime = P.profile_runtime(P)
return MODULES
