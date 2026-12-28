-- yolo_profile_runtime: the 30 helpers, and the argument checks of yolo_coreml. The original 1.3.8-20261225 was asked on 26 Dec 2026 with tables that note what is read of them (docs/ORIGINAL-20261225.md);
-- the numbers and words below are its answers to questions of the same shape. On 28 Dec 2026 the original (1.3.8-20261225111225) ran this whole file: two lines differed and were corrected
-- (the masks of attach_segmentation_masks, the word about the ending of model_path), every other one held.
local R = require 'yolo_profile_runtime'
local function show(v) if type(v) ~= 'table' then return type(v) == 'number' and ('%.6g'):format(v) or tostring(v) end local h, n = {}, #v for i = 1, n do h[i] = show(v[i]) end local k = {} for a, x in next, v do if not (math.type(a) == 'integer' and a >= 1 and a <= n) then k[#k + 1] = tostring(a) .. '=' .. show(x) end end table.sort(k) table.move(k, 1, #k, #h + 1, h) return '{' .. table.concat(h, ', ') .. '}' end
local function eq(a, b, w) if show(a) ~= show(b) then error((w or '') .. ': got ' .. show(a) .. ', want ' .. show(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function same(v) return v end
-- names
for given, want in pairs { detect = 'detect', DETECTION = 'detect', seg = 'seg', segment = 'seg', segmentation = 'seg', pose = 'pose', obb = 'obb', track = 'track', tracking = 'track', cls = 'classify', classification = 'classify' } do eq(R.normalize_profile_task(given), want, given) end
eq(R.normalize_profile_task(nil), nil) eq(raised(R.normalize_profile_task, 'bad'), 'unsupported profile task: bad') eq(raised(R.normalize_profile_task, 5), 'unsupported profile task: 5')
eq({ R.base_task_for_profile_task 'seg', R.base_task_for_profile_task 'pose', R.base_task_for_profile_task 'track', R.base_task_for_profile_task 'obb', R.base_task_for_profile_task 'cls' }, { 'detect', 'detect', 'detect', 'obb', 'classify' })
eq({ R.resolve_runtime_task({ task = 'pose' }, {}) }, { 'pose', false }) eq({ R.resolve_runtime_task({ task = 'seg' }, { task = 'track' }) }, { 'seg', true }) eq({ R.resolve_runtime_task({}, { task = 'track', track = { base_task = 'obb' } }) }, { 'obb', true })
eq(raised(R.resolve_runtime_task, {}, { task = 'track', track = { base_task = 'classify' } }), 'track requires detect, seg, pose or obb task')
-- outputs
local outs = { a = 'A', 'one', 'two' }
eq({ R.resolve_output_spec(outs, { 'a', 'b' }, 'a', 1) }, { 'A', 'a' }) eq({ R.resolve_output_spec(outs, { 'a', 'b' }, 2, 1) }, { 'two', 2 }) eq({ R.resolve_output_spec(outs, { 'a' }, { index = 1 }, 2) }, { 'A', 'a' }) eq({ R.resolve_output_spec(outs, nil, nil, 2) }, { 'two', 2 })
eq(R.pick_first_output(outs, { 'a' }, 'none'), 'A') eq(R.pick_first_output(outs, nil, 'none'), 'one') eq(raised(R.pick_first_output, {}, { 'a' }, 'none'), 'none')
local cut = { slice = function(_, ...) return table.concat({ ... }, ',') end } eq(R.select_feature_columns(cut, 4, 10), '2,5,10') eq(R.select_feature_columns(cut, 4, 4), nil) eq(R.select_feature_columns(cut, nil, 4), nil)
local meta = { offset_x = 1, offset_y = 2, scale_x = 3, scale_y = 4, src_width = 50, src_height = 60, dst_width = 16, dst_height = 16 }
eq(R.build_transform_options(meta), { offset_x = 1, offset_y = 2, scale_x = 3, scale_y = 4, clip_width = 50, clip_height = 60 })
-- options
local given = { confidence = 0.4, deep = {} } local o = R.parse_task_call_options(given) assert(o ~= given and o.deep == given.deep) eq(o, given) eq(R.parse_task_call_options(0.3, 0.6, { max_det = 2, iou = 1 }), { confidence = 0.3, iou = 0.6, max_det = 2 }) eq(R.parse_task_call_options(), {})
eq(R.deep_merge({ a = { x = 1 }, l = { 1, 2, 3 } }, { a = { y = 2 }, l = { 9 } }), { a = { x = 1, y = 2 }, l = { 9 } })      -- a list is replaced
eq(R.resolve_profile({}, nil, nil), nil)
local p = R.resolve_profile({ input_width = 64, input_height = 32, confidence = 0.3 }, { iou = 0.7, class_agnostic = true }, 'detect', { default_resize_mode = 'letterbox' })
eq(p, { task = 'detect', input = { width = 64, height = 32, layout = 'nchw', channel_order = 'rgb', data_type = 'float32', scale = 1 / 255, resize_mode = 'letterbox' }, decode = { kind = 'decoded_matrix', prediction_layout = 'auto', box_format = 'cxcywh', has_objectness = false, class_start = 4 },
  postprocess = { confidence = 0.3, iou = 0.7, class_aware = false }, outputs = {}, seg = {}, pose = {}, track = {} })
p = R.resolve_profile({ model_info = { outputs = { { shape = { 1, 38, 100 } }, { shape = { 1, 32, 16, 16 } } } } }, nil, 'seg') eq(p.outputs, { det = 1, proto = 2 }) eq(p.seg, { coeff_dim = 32, coeff_start = 6 }) eq(p.decode.class_end, 6)
p = R.resolve_profile({ model_info = { outputs = { { shape = { 1, 56, 100 } } } } }, nil, 'pose') eq(p.pose, { keypoint_count = 17, keypoint_dim = 3, keypoint_start = 5 }) eq(p.decode.class_end, 5)
eq(R.build_runtime_decoder_schema('seg', { decode = { class_start = 4, class_end = 6 } }), { task = 'detect', prediction_layout = 'auto', box_format = 'cxcywh', score_mode = 'class_only', class_start = 4, class_end = 6 })
eq(R.build_runtime_decoder_schema('detect', { decode = { has_objectness = true } }).score_mode, 'objectness_times_class')
-- detections
local function dets() return { { class_id = 0, n = 1 }, { class_id = 2, n = 2 }, { class_id = 0, n = 3 } } end
eq(R.filter_detections(dets(), { 0 }), { { class_id = 0, n = 1 }, { class_id = 0, n = 3 } }) eq(#R.filter_detections(dets(), nil, 2), 2) eq(#R.filter_detections(dets(), {}, 0), 3)
local list = dets() eq(rawequal(R.enrich_detections(list, 'M', { 'a' }, function(d, m, names) d.m = m .. names[1] end), list), true) eq(list[3].m, 'Ma')
local ops = { scale_boxes = function(b, t) return b .. t end, records_from_boxes = function() return { { class_id = '1', box = { 1, 2, 3, 5 } } } end, obb_records_from_rows = function(...) return { { class_id = 1, asked = (select(6, ...)) } } end,
  scale_keypoints = function(c, _, k) eq(k, { keypoint_count = 2, keypoint_dim = 3 }) return c end, points_to_records = function() return { 'K' } end, project_masks = function(proto, c, boxes, w, h, k) return { ('%s %s %s %d %d %g'):format(proto, c, boxes, w, h, k.threshold) } end }
local found, boxes = R.materialize_detect_detections(ops, { 'a', 'b' }, { boxes = 'B' }, meta, function() return 'T' end) eq(found, { { class_id = 1, box = { 1, 2, 3, 5 }, x1 = 1, y1 = 2, x2 = 3, y2 = 5, label = 'b' } }) eq(boxes, 'BT')
eq(R.materialize_obb_detections(ops, nil, {}, meta, {}, same), { { class_id = 1, asked = { x_index = 0, y_index = 1, width_index = 2, height_index = 3 } } })
local function columns(rows, a, b) return ('%s[%d-%d]'):format(rows, a, b) end local function state() return { detections = { { n = 1 }, { n = 2 } }, bundle = { selected_rows = 'R', boxes = 'B' } } end local function word() return 'T' end
eq(R.attach_pose_keypoints(ops, state(), { pose = { keypoint_start = 5, keypoint_count = 2 } }, meta, word, columns), { { n = 1, keypoints = 'K' }, { n = 2, keypoints = {} } })
eq(raised(R.attach_pose_keypoints, ops, state(), {}, meta, word, columns), 'pose profile requires pose.keypoint_start and pose.keypoint_count')
eq(R.attach_segmentation_masks(ops, R.resolve_output_spec, nil, state(), { 'det', 'proto' }, { seg = { coeff_start = 6, coeff_dim = 32 } }, meta, word, columns)[1].mask, 'proto R[6-38] B 16 16 0')      -- masks of the network's input size, boxes as they come out of it
eq(raised(R.attach_segmentation_masks, ops, R.resolve_output_spec, nil, state(), { 'det', 'proto' }, {}, meta, word, columns), 'seg profile requires seg.coeff_start and seg.coeff_dim')
-- decoding
local dec = { decode = function(_, out, k) k.out = out return { k } end } eq(R.decode_with_decoder(dec, 'O', { confidence = 0.5, iou = 0.6, other = 1 }, nil, nil, same), { { confidence = 0.5, iou = 0.6, out = 'O' } })
local cls = { decode = function() return { { class_id = 1, score = 0.9 }, { class_id = 0, score = 0.1 } } end } eq(R.decode_classify_tensor(cls, 'O', 2, true, { 'a', 'b' }, function(v) return v .. '!' end, true), { class_id = 1, score = 0.9, label = 'b', classes = { { class_id = 1, score = 0.9, label = 'b' }, { class_id = 0, score = 0.1, label = 'a' } }, logits = 'O!' })
eq(raised(R.decode_anchor_grid_profile, ops, nil, 'O', meta, { task = 'pose' }, 16, 16), 'anchor_grid profile currently only supports detect task')
-- with the tensors: two cells of an 8x8 picture, one of them good (centre + half a cell, size e^0 * 8)
local ort = require 'onnxruntime' local head = ort.tensor('float32', { 1, 4, 6 }, { 0.5, 0.5, 0, 0, 0.9, 0.9, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 })
local grid = R.decode_anchor_grid_profile(ort, { 'a' }, head, { offset_x = 0, offset_y = 0, scale_x = 1, scale_y = 1, src_width = 16, src_height = 16, dst_width = 16, dst_height = 16 }, { task = 'detect', decode = { strides = { 8 } } }, 16, 16)
eq(#grid.detections, 1) local one = grid.detections[1] eq({ one.x1, one.y1, one.x2, one.y2, one.cx, one.width, one.class_id, one.label }, { 0, 0, 8, 8, 4, 8, 0, 'a' })
-- objects
local own = { model_info = { q = {}, input_shape = { 1 }, outputs = { { name = 'x' } } }, class_names = { 'a' }, profile = { r = 1 }, task = 'detect', input_width = 4 } local info = R.build_public_model_info(own, function(v) return v.name end, same)
eq(info, { q = {}, input_shape = { 1 }, outputs = { 'x' }, class_count = 1, decoder_schema = {}, profile = { r = 1 }, task = 'detect', input_width = 4 }) eq({ rawequal(info.q, own.model_info.q), rawequal(info.input_shape, own.model_info.input_shape) }, { true, false })
local closed = {} local thing = { net = { close = function() closed[#closed + 1] = 'net' error 'x' end }, tracker = { close = function() closed[#closed + 1] = 'tracker' end }, profile = {} } eq(R.close_instance(thing, { before_close = function() closed[#closed + 1] = 'before' end, fields = { 'net' } }), nil) eq(closed, { 'before', 'tracker', 'net' }) eq(thing, { closed = true })
-- a call
local said local hooks = { parse_task_call_options = R.parse_task_call_options, run_profile_task = function(_, pic, k, task) said = task return 'profiled ' .. pic end, detect_impl = function(_, pic) return 'detect ' .. pic end, obb_impl = function(_, pic) return 'obb ' .. pic end, classify_impl = function(_, pic) return 'classify ' .. pic end }
eq(R.run_detect_entry({}, 'p', nil, nil, nil, hooks), 'detect p') eq(R.run_detect_entry({ profile = {} }, 'p', nil, nil, nil, hooks), 'profiled p') eq(said, 'detect') eq(R.run_obb_entry({}, 'p', { profile = {} }, nil, nil, hooks), 'profiled p') eq(said, 'obb') eq(R.run_classify_entry({}, 'p', nil, hooks), 'classify p')
eq(R.run_profiled_entry({}, 'p', nil, nil, nil, 'pose', hooks), 'profiled p') eq(said, 'pose') eq(R.run_unprofiled_entry({ task = 'obb' }, 'p', nil, nil, nil, hooks), 'obb p') eq(raised(R.run_unprofiled_entry, { task = 'pose' }, 'p', nil, nil, nil, hooks), 'unsupported task handler: pose')
local function backend(profile) return { backend_name = 'B', resolve_profile = function() return profile end, resolve_runtime_task = R.resolve_runtime_task, resolve_image_object = same, prepare_profile_input = function(_, pic) return pic, meta end, run_outputs = function(_, input) return { input } end, classify_from_outputs = function() return 'C' end,
  decode_dense_matrix_profile = function(_, out) return { detections = { out } } end, tracker_factory = function(k) return { update = function(_, d, at) return { d[1], at, k } end } end } end
eq(R.run_backend_profile_task({}, 'p', nil, 'detect', backend(nil)), nil) eq(R.run_backend_profile_task({}, 'p', nil, nil, backend { task = 'detect', decode = { kind = 'decoded_matrix' } }), { 'p' }) eq(R.run_backend_profile_task({}, 'p', nil, nil, backend { task = 'classify' }), 'C')
eq(R.run_backend_profile_task({}, 'p', { timestamp = 7, tracker = 't' }, nil, backend { task = 'track', decode = { kind = 'decoded_matrix' } }), { 'p', 7, 't' }) eq(raised(R.run_backend_profile_task, {}, 'p', nil, nil, backend { task = 'detect', decode = { kind = 'odd' } }), 'unsupported decode.kind for B profile: odd')
-- yolo_coreml: what `new` and `compile_model_cached` say
local C = require 'yolo_coreml' local none = file.currentdir() .. '/cb_none.'
eq(raised(C.new, 5), "attempt to index a number value (local 'options')") eq(raised(C.new, { model_path = none .. 'mlmodel' }), 'compiled_model_path is required') eq(raised(C.new, { compiled_model_path = '' }), 'compiled_model_path is required')
eq(raised(C.new, { compiled_model_path = none .. 'mlmodelc' }), 'compiled model not found: ' .. none .. 'mlmodelc') eq(raised(C.new, { task = 'bad' }), 'unsupported profile task: bad')
eq(raised(C.compile_model_cached, { model_path = none .. 'mlmodel' }), 'model_path is required') eq(raised(C.compile_model_cached, ''), 'model_path is required') eq(raised(C.compile_model_cached, none .. 'txt'), 'model_path must end with .mlpackage or .mlmodel') eq(raised(C.compile_model_cached, none .. 'mlmodel'), 'model file not found: ' .. none .. 'mlmodel')
