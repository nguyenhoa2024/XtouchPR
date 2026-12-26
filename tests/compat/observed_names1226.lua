-- Names of the newest original (1.3.8-20261225) the audit of 2026-12-26 listed as missing. Asked of it on 2026-12-26 (not jailbroken phone).
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function keys(t) local r = {} for k, v in pairs(t) do eq(type(v), 'function', k) r[#r + 1] = k end table.sort(r) return table.concat(r, ' ') end

-- The method tables of five kinds of objects are globals: each is the very __index table of the object's metatable, a plain table without a metatable, writable.
local REQ = 'destroy is is_done results'
local rect, ocr = rawget(_G, '___f___detect_rectangles_request___index'), rawget(_G, '___f___apple_ocrm_request___index')            -- "ocrm": the spelling of the original
eq(type(rect), 'table') eq(type(ocr), 'table') eq(getmetatable(rect), nil) eq(getmetatable(ocr), nil) eq(rawequal(rect, ocr), false) eq(keys(rect), REQ) eq(keys(ocr), REQ)
local im = image.new(8, 8) local r = im:detect_rectangles { async = true } eq(rawequal(getmetatable(r).__index, rect), true, 'the table of the object') eq(r.is_done, rect.is_done) eq(rect.is(r), true) eq(ocr.is(r), false) r:destroy() im:destroy()

local arr, model, vision = rawget(_G, '___f___coreml_multi_array___index'), rawget(_G, '___f___coreml_model_request___index'), rawget(_G, '___f___coreml_vision_request___index')
eq(type(arr), 'table') eq(type(model), 'table') eq(type(vision), 'table')
-- XtouchPR opens coreml at the first access; the three tables fill then, whichever is touched first, and are plain tables afterwards
eq(type(arr.shape), 'function', 'first access through the global') eq(getmetatable(arr), nil) eq(getmetatable(model), nil) eq(getmetatable(vision), nil)
eq(keys(arr), 'add argmax astype clamp clip_boxes clip_keypoints clone count data_type div dot exp flatten gather is_text_tokenizer l2_norm matmul max mean min mul normalize reshape reshape_keypoints scale scale_points select shape sigmoid slice softmax sort squeeze strides sub sum take to_cv_mat to_table topk transpose unsqueeze xywh_to_xyxy xyxy_to_xywh')
eq(keys(model), 'class_labels close compute_units input_count input_features input_info input_names is_done is_model_request is_session metadata output_count output_features output_info output_names predict predict_batch results run run_batch uses_cpu_only')
eq(keys(vision), 'class_labels close compute_units image_crop_and_scale_option input_count input_features input_info input_names is_done is_vision_request metadata output_count output_features output_info output_names predict results run uses_cpu_only')
local a = coreml.multi_array_from_table({ 1, 2, 3, 4 }, { shape = { 2, 2 }, data_type = 'float64' })
eq(rawequal(getmetatable(a).__index, arr), true, 'the table of the object') eq(rawequal(debug.getregistry().coreml_multi_array_object, getmetatable(a)), true)
arr.cb_probe = function(self) return self:count() end eq(a:cb_probe(), 4, 'a method a script adds') arr.cb_probe = nil eq(a.cb_probe, nil)
_G.___f___coreml_multi_array___index = nil eq(a:count(), 4, 'the global is only a name') _G.___f___coreml_multi_array___index = arr
eq(model.is_model_request, coreml.is_model_request) eq(vision.is_vision_request, coreml.is_vision_request) eq(model.is_model_request(a), false)
print('observed_names1226 OK')
