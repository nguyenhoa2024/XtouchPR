-- yolo_coreml, yolo_profile_runtime, and yolo_ncnn / paddleocr_ncnn without a model. Seen on the original 1.3.8-20261225 (docs/ORIGINAL-20261225.md): the names in each module, the versions and the
-- messages checked under "seen". Everything under "ours" needs a compiled Core ML model on the phone: it follows yolo_onnx and was not compared. The helpers of yolo_profile_runtime: observed_yoloprof.lua.
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function keys(t) local o = {} for k in pairs(t) do o[#o + 1] = tostring(k) end table.sort(o) return table.concat(o, ' ') end
local dir = file.currentdir() .. '/'
-- seen
local C = require('yolo_coreml') eq(keys(C), 'AUTHOR VERSION clear_compiled_model_cache compile_model_cached create new open supported_tasks tracker') eq(C.AUTHOR, 'XXTouch') eq(C.VERSION, '0.1.1') eq(C.new, C.create) eq(C.new, C.open)
eq(table.concat(C.supported_tasks(), ' '), 'detect seg pose obb track classify') eq(C.tracker, require('yolo_tracker').tracker)
eq(raised(C.new), 'compiled_model_path is required') eq(raised(C.new, {}), 'compiled_model_path is required') eq(raised(C.compile_model_cached), 'model_path is required')
eq(raised(C.new, { compiled_model_path = dir .. 'cb_none.mlmodelc' }), 'compiled model not found: ' .. dir .. 'cb_none.mlmodelc') eq(raised(C.compile_model_cached, dir .. 'cb_none.mlmodel'), 'model file not found: ' .. dir .. 'cb_none.mlmodel')
local R = require('yolo_profile_runtime')
eq(keys(R), 'attach_pose_keypoints attach_segmentation_masks base_task_for_profile_task build_public_model_info build_runtime_decoder_schema build_transform_options close_instance decode_anchor_grid_profile decode_classify_tensor decode_with_decoder deep_copy deep_merge enrich_detections filter_detections materialize_detect_detections materialize_obb_detections normalize_profile_task parse_task_call_options pick_first_output resolve_output_spec resolve_profile resolve_runtime_task run_backend_profile_task run_classify_entry run_detect_entry run_obb_entry run_profiled_entry run_unprofiled_entry select_feature_columns supported_tasks')
for k, v in pairs(R) do eq(type(v), 'function', k) end
local N = require('yolo_ncnn') eq(keys(N), '_VERSION backend_version has_vulkan new supported_tasks version')
-- paddleocr_ncnn_dict. Seen: a table without string keys. Ours, to be compared: the PP-OCRv5 list of PaddleOCR as it is, no blank in front, no space at the end
do local T = require('paddleocr_ncnn_dict') eq(type(T), 'table') eq(#T, 18383) eq(getmetatable(T), nil) eq(require('paddleocr_ncnn_dict'), T) local n, seen = 0, {}
  for k, v in pairs(T) do n = n + 1 assert(math.type(k) == 'integer' and type(v) == 'string' and utf8.len(v) and v ~= '' and not v:find('[\r\n]') and not seen[v], k) seen[v] = true end eq(n, 18383)
  eq(T[1], '\u{3000}') eq(T[2], '\u{4e00}') eq(T[18383], '\u{1f567}') eq(string.sha256(table.concat(T, '\n') .. '\n'), 'd1979e9f794c464c0d2e0b70a7fe14dd978e9dc644c0e71f14158cdf8342af1b') end      -- the file in third_party/paddleocr
local O = require('paddleocr_ncnn') eq(keys(O), 'AUTHOR VERSION __index backend_version create has_vulkan new open version') eq(O.__index, O)
-- ours
eq(table.concat(R.supported_tasks(), ' '), 'detect seg pose obb track classify')
local t = { a = { b = 1 }, c = 2 } local u = R.deep_copy(t) eq(u.a.b, 1) assert(u ~= t and u.a ~= t.a) local m = R.deep_merge(t, { a = { d = 3 }, c = 4 }) eq(m.a.b, 1) eq(m.a.d, 3) eq(m.c, 4) eq(t.c, 2) eq(t.a.d, nil)
-- yolo_coreml on the Core ML host of the test program: a model "echo" (x: float32 {2,3} -> twice), a compiled model is a folder
local echo = dir .. 'cb_echo.mlmodelc' file.mkdir_p(echo)
local y = C.new({ compiled_model_path = echo, input_name = 'x' }) eq(tostring(y), 'yolo_coreml{open}') eq(getmetatable(y).__index, getmetatable(y))
eq(keys(y), 'closed confidence decoder decoder_schema input_height input_width iou model_info output_names request task') eq(y.closed, false) eq(y.confidence, 0.25) eq(y.iou, 0.45) eq(y.task, 'detect') eq(y.input_height, 2) eq(y.input_width, 3)
eq(y.model_info.input_name, 'x') eq(y.model_info.input_type, 'multi_array') eq(y.model_info.compiled_model_path, echo) eq(y.model_info.backend, 'coreml') eq(y:get_model_info().task, 'detect')
assert(not pcall(y.detect, y, image.new(4, 4)))                                -- the answer of this model is no detector's: an error, nothing ends
eq(raised(y.detect, y, 5), 'image load failed: expected path, bytes, base64 or image object')
eq(y:close(), nil) eq(y:close(), nil) eq(tostring(y), 'yolo_coreml{closed}') eq(raised(y.detect, y, image.new(4, 4)), 'object is closed')
eq(raised(C.new, { compiled_model_path = echo, task = 'bad' }), 'unsupported profile task: bad')
local k = C.new({ compiled_model_path = echo, task = 'classify', class_names = { 'a', 'b' }, confidence = 0.5 }) eq(k.task, 'classify') eq(k.confidence, 0.5) k:close()
local pic = C.new({ compiled_model_path = echo, input_size = 8 }) eq(pic.model_info.input_type, 'image') eq(pic.input_width, 8) eq(raised(pic.detect, pic, image.new(4, 4)), 'coreml run failed: missing required input `x`') pic:close()      -- the first input that takes a picture gets one (this test model wants its x as well)
-- compile once, keep, clear
local pkg = dir .. 'cb_m.mlpackage' file.mkdir_p(pkg) local made = C.compile_model_cached(pkg) eq(type(made), 'string') assert(made:find('%.mlmodelc$'), made)
eq(C.clear_compiled_model_cache(), true) eq(C.clear_compiled_model_cache(), true)
file.remove(echo) file.remove(pkg)
