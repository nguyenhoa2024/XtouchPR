-- yolo_profile_runtime: the 30 helpers that the original (1.3.8-20261225) shares between its yolo_* modules. Written from what that original answered on the phone on 26 Dec 2026 to tables that note
-- every name asked for and to functions that note every call (docs/ORIGINAL-20261225.md); nothing was read from its files. The helpers hold no library of their own: `ops` is a module with the tensor
-- functions (onnxruntime, ncnn, coreml), and what one helper needs of another comes in as an argument.
-- P = parts of image_yolo.lua: { tasks }
local P = ...
local R = {}

-- ---------- tables and names ----------
local function deep_copy(v) if type(v) ~= 'table' then return v end local c = {} for k, x in pairs(v) do c[k] = deep_copy(x) end return c end
R.deep_copy = function(v) return deep_copy(v) end
-- true for {} and for a table whose keys are 1..n only: such a list is replaced, not merged
local function is_list(t) local n = 0 for k in pairs(t) do if math.type(k) ~= 'integer' or k < 1 then return false end n = n + 1 end return n == #t end
function R.deep_merge(base, over)
  if over == nil then return deep_copy(base) end if type(base) ~= 'table' or type(over) ~= 'table' then return deep_copy(over) end
  local out = deep_copy(base) for k, v in pairs(over) do if type(v) == 'table' and type(out[k]) == 'table' and not is_list(v) and not is_list(out[k]) then out[k] = R.deep_merge(out[k], v) else out[k] = deep_copy(v) end end return out
end
function R.supported_tasks() return { table.unpack(P.tasks) } end
local NAMES = { detect = 'detect', detection = 'detect', seg = 'seg', segment = 'seg', segmentation = 'seg', pose = 'pose', obb = 'obb', track = 'track', tracking = 'track', classify = 'classify', cls = 'classify', classification = 'classify' }
function R.normalize_profile_task(task) if task == nil then return nil end return NAMES[tostring(task):lower()] or error('unsupported profile task: ' .. tostring(task)) end
local normal = R.normalize_profile_task
-- What the decoder has to do for a task: detect, obb or classify.
function R.base_task_for_profile_task(task) task = normal(task) if task == 'seg' or task == 'pose' or task == 'track' then return 'detect' end return task end
-- The task a tracker works on: the profile's own word, then what the object was made for, then detect.
local function tracked(self, profile)
  local track_profile = profile.track local t if track_profile then t = track_profile.task or track_profile.base_task end if t == nil then t = self.profile and self.profile.task if t ~= nil then t = normal(t) end if t == nil or t == 'track' then t = self.task end end
  t = normal(t) if t == nil or t == 'track' then return 'detect' end if t == 'classify' then error('track requires detect, seg, pose or obb task') end return t
end
-- (object, profile) -> task that runs, whether its results are tracked
function R.resolve_runtime_task(self, profile)
  local task = profile.task if task == nil then task = self.task end task = normal(task) if task ~= 'track' then return task, false end
  return tracked(self, profile), true
end

-- ---------- outputs of a model ----------
-- (outputs, their names, which one: number (from 1), name or { name =, index = }, what to take otherwise) -> output, its key
local function output_at(outputs, names, i) local n = names and names[i] if n ~= nil and outputs[n] ~= nil then return true, outputs[n], n end if outputs[i] ~= nil then return true, outputs[i], i end end
function R.resolve_output_spec(outputs, names, spec, fallback)
  local name, index if type(spec) == 'table' then name, index = spec.name, tonumber(spec.index) elseif type(spec) == 'number' then index = spec elseif type(spec) == 'string' then name, index = spec, tonumber(spec) end
  if name ~= nil and outputs[name] ~= nil then return outputs[name], name end
  if index then local ok, v, k = output_at(outputs, names, index) if ok then return v, k end end
  if type(fallback) == 'number' then local ok, v, k = output_at(outputs, names, fallback) if ok then return v, k end end
  return outputs[fallback], fallback
end
-- (outputs, names, words of the error) -> the output with the first name, else the first one
function R.pick_first_output(outputs, names, why) local n = names and names[1] local v if n ~= nil then v = outputs[n] end if v == nil then v = outputs[1] end if v == nil then error(why) end return v end
-- (matrix {rows, columns}, columns to leave out, last column) -> the columns between | nil when there are none
function R.select_feature_columns(matrix, first, last) if first == nil or last == nil or last <= first then return nil end return assert(matrix:slice(2, first + 1, last)) end
-- What scale_boxes and scale_keypoints want to know, from what the picture's preparation says of itself.
function R.build_transform_options(meta) return { offset_x = meta.offset_x, offset_y = meta.offset_y, scale_x = meta.scale_x, scale_y = meta.scale_y, clip_width = meta.src_width, clip_height = meta.src_height } end

-- ---------- options and profiles ----------
-- (confidence, iou, more) or (options) -> one table of options, always a new one (what it holds is shared)
function R.parse_task_call_options(first, iou, more)
  if type(first) == 'table' and iou == nil and more == nil then local o = {} for k, v in pairs(first) do o[k] = v end return o end
  local o = {} if more ~= nil then for k, v in pairs(more) do o[k] = v end end if first ~= nil then o.confidence = first end if iou ~= nil then o.iou = iou end return o
end
-- What the shapes of the outputs tell: which one holds the detections (a matrix whose smaller side has 5 numbers or more) and how many numbers a detection has, which one the masks and how many.
local function read_shapes(outputs)
  local found = {} for i, out in ipairs(outputs) do local s = type(out) == 'table' and out.shape if type(s) == 'table' then
    local d = {} for k = 1, #s do d[k] = tonumber(s[k]) or false end local n = #s local a, b = d[n - 1], d[n]
    if (n == 2 or n == 3) and a and b and math.min(a, b) >= 5 then if not found.det then found.det, found.width = i, math.min(a, b) end
    elseif (n == 3 or n == 4) and not found.proto then found.proto = i if n == 4 then found.coeff = d[2] or nil elseif d[1] and a and b then found.coeff = math.min(d[1], a, b) end end
  end end return found
end
local function either(a, b) if a ~= nil then return a end return b end
local function part(p, k) if type(p[k]) ~= 'table' then p[k] = {} end return p[k] end
-- (object, options of the call, task, defaults of the backend) -> the whole profile | nil when neither a task nor a profile is given
function R.resolve_profile(self, call_opts, task, defaults)
  local own = self.profile local given = call_opts and call_opts.profile if own == nil and given == nil and task == nil then return nil end
  call_opts, defaults = call_opts or {}, defaults or {} local profile = R.deep_merge(own, given) if profile == nil then profile = {} end
  profile.task = normal(either(task, either(profile.task, either(self.task, defaults.default_task)))) or 'detect'
  local input, decode, post, outputs, seg, pose, track = part(profile, 'input'), part(profile, 'decode'), part(profile, 'postprocess'), part(profile, 'outputs'), part(profile, 'seg'), part(profile, 'pose'), part(profile, 'track')
  input.width, input.height = either(input.width, self.input_width), either(input.height, self.input_height) input.layout, input.channel_order = either(input.layout, 'nchw'), either(input.channel_order, 'rgb')
  input.data_type, input.scale = either(input.data_type, 'float32'), either(input.scale, 1 / 255) for _, k in ipairs { 'resize_mode', 'letterbox_mode', 'pad_color' } do input[k] = either(input[k], defaults['default_' .. k]) end
  decode.kind, decode.prediction_layout, decode.box_format = either(decode.kind, 'decoded_matrix'), either(decode.prediction_layout, 'auto'), either(decode.box_format, 'cxcywh') decode.has_objectness = either(decode.has_objectness, false)
  if decode.has_objectness then decode.objectness_index = either(decode.objectness_index, 4) end decode.class_start = either(decode.class_start, decode.has_objectness and 5 or 4)
  post.confidence = either(either(call_opts.confidence, call_opts.conf), either(post.confidence, either(self.confidence, either(defaults.default_confidence, 0.25)))) post.iou = either(call_opts.iou, either(post.iou, either(self.iou, either(defaults.default_iou, 0.45))))
  post.max_det = either(call_opts.max_det, either(post.max_det, self.max_det)) if call_opts.class_ids ~= nil then post.class_ids = deep_copy(call_opts.class_ids) end
  if call_opts.class_agnostic ~= nil then post.class_aware = not call_opts.class_agnostic elseif call_opts.class_aware ~= nil then post.class_aware = call_opts.class_aware end post.class_aware = either(post.class_aware, true)
  local kind = profile.task if kind == 'track' then kind = tracked(self, profile) if track.task == nil then track.base_task = either(track.base_task, kind) end end
  if kind == 'pose' then pose.keypoint_dim = either(pose.keypoint_dim, 3) end
  local shapes = self.model_info and self.model_info.outputs
  if kind == 'seg' or kind == 'pose' then
    local s = type(shapes) == 'table' and read_shapes(shapes) or {} outputs.det = either(outputs.det, s.det) local start = tonumber(decode.class_start)
    if kind == 'seg' then
      outputs.proto = either(outputs.proto, s.proto) seg.coeff_dim = either(seg.coeff_dim, s.coeff) local dim = tonumber(seg.coeff_dim)
      if s.width and dim and start and s.width - dim > start then decode.class_end = either(decode.class_end, s.width - dim) end seg.coeff_start = either(seg.coeff_start, decode.class_end)
    elseif s.width and start then                                    -- the fewest classes that leave whole keypoints
      local dim = tonumber(pose.keypoint_dim) if dim and dim >= 2 then for classes = 1, s.width - start - dim do local rest = s.width - start - classes if rest % dim == 0 then
        decode.class_end = either(decode.class_end, start + classes) pose.keypoint_count = either(pose.keypoint_count, rest / dim) break end end end
    end
    if kind == 'pose' then pose.keypoint_start = either(pose.keypoint_start, decode.class_end) end
  end
  return profile
end
-- (task, profile) -> schema for create_decoder
function R.build_runtime_decoder_schema(task, profile)
  local d = profile.decode or {} task = normal(task) if task == 'track' then local tr = profile.track task = type(tr) == 'table' and (tr.task or tr.base_task) or 'detect' end task = R.base_task_for_profile_task(task)
  local schema = { task = task, prediction_layout = either(d.prediction_layout, 'auto'), box_format = either(d.box_format, 'cxcywh'), score_mode = d.score_mode, objectness_index = d.objectness_index, angle_index = d.angle_index, class_start = d.class_start, class_end = d.class_end,
    classification_mode = d.classification_mode, box_indices = deep_copy(d.box_indices) }
  if schema.score_mode == nil then schema.score_mode = task ~= 'obb' and d.has_objectness and 'objectness_times_class' or 'class_only' end return schema
end

-- ---------- detections ----------
-- (detections, meta, class names, function(detection, meta, class names) that completes one in place) -> the same list
function R.enrich_detections(detections, meta, class_names, enrich_fn) for i = 1, #detections do enrich_fn(detections[i], meta, class_names) end return detections end
-- (detections, classes to keep, most to keep) -> a new list
function R.filter_detections(detections, class_ids, max_det)
  local set = type(class_ids) == 'table' and #class_ids > 0 and class_ids or nil local out = {}
  for i = 1, #detections do local d = detections[i] local keep = not set if set then for k = 1, #set do if tonumber(set[k]) == d.class_id then keep = true break end end end
    if keep then out[#out + 1] = d end if max_det and max_det > 0 and #out >= max_det then break end end return out
end
local function label_of(d, class_names) local n = class_names and class_names[d.class_id + 1] if n ~= nil then d.label = n end end
local function complete(d, class_names) d.class_id = tonumber(d.class_id) or 0 d.x1, d.y1, d.x2, d.y2 = d.box[1], d.box[2], d.box[3], d.box[4] label_of(d, class_names) end
-- (ops, class names, bundle { boxes, scores, class_ids, keep_indices }, meta, build_transform_options) -> detections, their boxes on the picture
function R.materialize_detect_detections(ops, class_names, bundle, meta, build_transform_options)
  local boxes = assert(ops.scale_boxes(bundle.boxes, build_transform_options(meta))) local detections = assert(ops.records_from_boxes(boxes, bundle.scores, bundle.class_ids, bundle.keep_indices))
  for i = 1, #detections do complete(detections[i], class_names) end return detections, boxes
end
-- (ops, class names, bundle { selected_rows, scores, class_ids, angles, keep_indices }, meta, profile, function that completes one detection)
function R.materialize_obb_detections(ops, class_names, bundle, meta, profile, enrich_obb_detection)
  local d = profile.decode or {} local detections = assert(ops.obb_records_from_rows(bundle.selected_rows, bundle.scores, bundle.class_ids, bundle.angles, bundle.keep_indices, { x_index = either(d.x_index, 0), y_index = either(d.y_index, 1), width_index = either(d.width_index, 2), height_index = either(d.height_index, 3) }))
  return R.enrich_detections(detections, meta, class_names, function(one, m, names) one.class_id = tonumber(one.class_id) or 0 return enrich_obb_detection(one, m, names) end)
end
-- (ops, state { detections, bundle }, profile, meta, build_transform_options, select_feature_columns): every detection gets its keypoints
function R.attach_pose_keypoints(ops, state, profile, meta, build_transform_options, select_feature_columns)
  if #state.detections == 0 then return state.detections end local pose = profile.pose or {} local start, count, dim = tonumber(pose.keypoint_start), tonumber(pose.keypoint_count), tonumber(pose.keypoint_dim) or 3
  if not start or not count then error('pose profile requires pose.keypoint_start and pose.keypoint_count') end
  local columns = assert(select_feature_columns(state.bundle.selected_rows, start, start + count * dim)) local points = assert(ops.scale_keypoints(columns, build_transform_options(meta), { keypoint_count = count, keypoint_dim = dim }))
  local records = assert(ops.points_to_records(points)) for i = 1, #state.detections do state.detections[i].keypoints = records[i] or {} end return state.detections
end
-- (ops, resolve_output_spec, names of the outputs, state, outputs, profile, meta, build_transform_options, select_feature_columns): every detection gets its mask
function R.attach_segmentation_masks(ops, resolve_output_spec, output_names, state, outputs, profile, meta, build_transform_options, select_feature_columns)
  if #state.detections == 0 then return state.detections end local seg = profile.seg or {} local proto = assert(resolve_output_spec(outputs, output_names, (profile.outputs or {}).proto, 2))
  local start, dim = tonumber(seg.coeff_start), tonumber(seg.coeff_dim) if not start or not dim then error('seg profile requires seg.coeff_start and seg.coeff_dim') end
  local columns = assert(select_feature_columns(state.bundle.selected_rows, start, start + dim)) if state.scaled_boxes == nil then state.scaled_boxes = assert(ops.scale_boxes(state.bundle.boxes, build_transform_options(meta))) end
  local masks = assert(ops.project_masks(proto, columns, state.scaled_boxes, meta.src_width, meta.src_height, { threshold = tonumber(seg.threshold) or 0.0 })) for i = 1, #state.detections do state.detections[i].mask = masks[i] end return state.detections
end

-- ---------- decoding ----------
function R.decode_with_decoder(decoder, output, parsed, meta, class_names, enrich_fn)
  return R.enrich_detections(assert(decoder:decode(output, { confidence = parsed.confidence, iou = parsed.iou, max_det = parsed.max_det, class_ids = parsed.class_ids, class_aware = parsed.class_aware })), meta, class_names, enrich_fn)
end
-- -> { class_id, score, label, classes = { best first }, logits = the output as a flat matrix, when asked for }
function R.decode_classify_tensor(decoder, output, top_k, apply_softmax, class_names, flatten_tensor_to_vector, with_logits)
  local classes = assert(decoder:decode(output, { top_k = top_k, apply_softmax = apply_softmax })) local logits if with_logits then logits = flatten_tensor_to_vector(output) end
  if class_names then for i = 1, #classes do label_of(classes[i], class_names) end end local best = classes[1] or {} return { class_id = best.class_id, score = best.score, label = best.label, classes = classes, logits = logits }
end
-- Heads without anchors that say "how far from the middle of the cell, log of the size" (YOLOX): (ops, class names, output, meta, profile, input width, input height) -> state { detections, bundle, scaled_boxes }
function R.decode_anchor_grid_profile(ops, class_names, output, meta, profile, input_width, input_height, _)      -- the last one is taken and not used
  local d, task = profile.decode or {}, profile.task if task == 'track' then task = profile.track and profile.track.base_task end if task ~= 'detect' then error('anchor_grid profile currently only supports detect task') end
  if d.anchors ~= nil then error("anchor_grid currently supports only anchor-free dense heads with box_encoding='grid_center_log_wh'; yolov5-style anchor-based raw heads are not supported") end
  if either(d.box_encoding, 'grid_center_log_wh') ~= 'grid_center_log_wh' then error("anchor_grid currently supports only box_encoding='grid_center_log_wh'; yolov5-style anchor-based raw heads are not supported") end
  local post, input = profile.postprocess or {}, profile.input or {}
  local dense = assert(ops.decode_dense_detection(output, { strides = d.strides, decode_width = either(input.width, input_width), decode_height = either(input.height, input_height), score_threshold = either(post.confidence, 0.25), has_objectness = d.has_objectness ~= false, box_encoding = 'grid_center_log_wh',
    meta = { scale_x = meta.scale_x, scale_y = meta.scale_y, pad_left = meta.offset_x, pad_top = meta.offset_y, src_width = meta.src_width, src_height = meta.src_height, dst_width = meta.dst_width, dst_height = meta.dst_height } }))
  local keep = assert(ops.nms(dense.boxes, dense.scores, { class_ids = dense.labels, class_aware = post.class_aware ~= false, iou_threshold = either(post.iou, 0.45) }))
  local boxes, scores, class_ids = assert(dense.boxes:gather(1, keep)), assert(dense.scores:gather(1, keep)), assert(dense.labels:gather(1, keep))
  local detections = assert(ops.records_from_boxes(boxes, scores, class_ids, keep)) for i = 1, #detections do local one = detections[i] one.class_id = (tonumber(one.class_id) or 1) - 1 one.x1, one.y1, one.x2, one.y2 = one.box[1], one.box[2], one.box[3], one.box[4] local b = one.box
    one.width, one.height, one.cx, one.cy = b[3] - b[1], b[4] - b[2], (b[1] + b[3]) / 2, (b[2] + b[4]) / 2 label_of(one, class_names) end
  return { detections = R.filter_detections(detections, post.class_ids, post.max_det), scaled_boxes = boxes, bundle = { boxes = boxes, scaled_boxes = boxes, scores = scores, class_ids = class_ids, keep_indices = keep, selected_rows = output } }
end

-- ---------- objects ----------
-- (object, function(output) -> what to show of it, deep_copy) -> what get_model_info() gives
function R.build_public_model_info(self, output_mapper, deep_copy)
  local info = {} for k, v in pairs(self.model_info or {}) do info[k] = v end local shown = {} for i, out in ipairs(self.model_info and self.model_info.outputs or {}) do shown[i] = output_mapper(out) end
  info.input_shape, info.outputs, info.input_width, info.input_height, info.class_count, info.task = R.deep_copy(self.model_info and self.model_info.input_shape or {}), shown, self.input_width, self.input_height, self.class_names and #self.class_names or nil, self.task
  local schema, profile = self.decoder_schema, self.profile info.decoder_schema = schema and R.deep_copy(schema) or {} info.profile = profile and deep_copy(profile) or nil return info
end
-- (object, { before_close = function(object), fields = names of what it holds }): closes what it holds; an error of a field is not told
function R.close_instance(self, opts)
  opts = opts or {} if opts.before_close then opts.before_close(self) end self.closed = true if self.tracker and self.tracker.close then self.tracker:close() end
  for i = 1, #(opts.fields or {}) do local name = opts.fields[i] local value = self[name] if value then if value.close then pcall(value.close, value) end end self[name] = nil end
  self.tracker, self.profile = nil, nil return nil
end

-- ---------- a call with a profile, from the picture to the result ----------
-- hooks = functions of the backend: resolve_profile, resolve_runtime_task, resolve_image_object(picture), prepare_profile_input(self, image, profile, options) -> input, meta, run_outputs(self, input), classify_from_outputs(self, outputs, options, profile),
-- decode_dense_matrix_profile(self, output, meta, profile, task) and decode_anchor_grid_profile(self, output, meta, profile) -> state { detections, bundle }, attach_segmentation_masks(self, state, outputs, profile, meta), attach_pose_keypoints(state, profile, meta),
-- tracker_factory(options); backend_name. -> what the task gives | nil without a profile
function R.run_backend_profile_task(self, picture, o, task, hooks)
  local profile = hooks.resolve_profile(self, o, task) if not profile then return nil end local runtime_task, is_tracked = hooks.resolve_runtime_task(self, profile)
  local input, meta = hooks.prepare_profile_input(self, hooks.resolve_image_object(picture), profile, o) local outputs = hooks.run_outputs(self, input) if runtime_task == 'classify' then return hooks.classify_from_outputs(self, outputs, o, profile) end
  local output = assert(R.resolve_output_spec(outputs, self.output_names, profile.outputs and profile.outputs.det, 1)) local kind, state = profile.decode and profile.decode.kind, nil
  if kind == 'anchor_grid' then state = hooks.decode_anchor_grid_profile(self, output, meta, profile) elseif kind == 'decoded_matrix' then state = hooks.decode_dense_matrix_profile(self, output, meta, profile, runtime_task)
  else error(('unsupported decode.kind for %s profile: %s'):format(tostring(hooks.backend_name), tostring(kind))) end
  local detections if runtime_task == 'seg' then detections = hooks.attach_segmentation_masks(self, state, outputs, profile, meta) elseif runtime_task == 'pose' then detections = hooks.attach_pose_keypoints(state, profile, meta) else detections = state.detections end
  if not is_tracked then return detections end if not self.tracker then self.tracker = hooks.tracker_factory(o and o.tracker) end return self.tracker:update(detections, o and o.timestamp or os.time())
end

-- ---------- entries: what the methods of a detector do first ----------
-- hooks = functions of the backend: parse_task_call_options, run_profile_task(self, picture, options, task), detect_impl, obb_impl, classify_impl
function R.run_detect_entry(self, picture, first, iou, more, hooks)
  local o = hooks.parse_task_call_options(first, iou, more) if self.profile or o.profile then return hooks.run_profile_task(self, picture, o, 'detect') end return hooks.detect_impl(self, picture, first, iou, more)
end
function R.run_obb_entry(self, picture, first, iou, more, hooks)
  local o = hooks.parse_task_call_options(first, iou, more) if self.profile or o.profile then return hooks.run_profile_task(self, picture, o, 'obb') end return hooks.obb_impl(self, picture, first, iou, more)
end
function R.run_classify_entry(self, picture, o, hooks)
  if self.profile or type(o) == 'table' and o.profile then return hooks.run_profile_task(self, picture, o, 'classify') end return hooks.classify_impl(self, picture, o)
end
function R.run_profiled_entry(self, picture, first, iou, more, task, hooks) return hooks.run_profile_task(self, picture, hooks.parse_task_call_options(first, iou, more), task) end
function R.run_unprofiled_entry(self, picture, first, iou, more, hooks)
  local o = hooks.parse_task_call_options(first, iou, more) if self.profile or o.profile then return hooks.run_profile_task(self, picture, o) end local task = self.task
  if task == 'detect' then return hooks.detect_impl(self, picture, first, iou, more) elseif task == 'classify' then return hooks.classify_impl(self, picture, more) elseif task == 'obb' then return hooks.obb_impl(self, picture, first, iou, more) end
  error('unsupported task handler: ' .. tostring(task))
end
return R
