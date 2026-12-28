-- Options of yolo_onnx and paddleocr_onnx that the original (1.3.8-20261225) looks at, found on 28 Dec 2026 with option tables that note which names are asked for, and what each does to models with known answers.
-- The lines are what the same questions printed there.
local D, T = file.currentdir() .. '/onnx/', file.currentdir() .. '/onnx/options_dict.txt'
local out = {} local function print(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end out[#out + 1] = table.concat(t, ' ') end
local function is(name, want) local s = table.concat(out, '\n') if s ~= want:gsub('\n$', '') then error(name .. ' differs:\n' .. s .. '\n---\n' .. want, 2) end out = {} end
local function picture(w, h) local m = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do m:set_color(x, y, ((x * 7 + y * 3) % 256) << 16 | ((y * 9 + x * 2 + 40) % 256) << 8 | (255 - x * 5 - y) % 256) end end return m end
local function sh(v, dep) dep = dep or 0 if type(v) == 'table' then local k = {} for n, x in pairs(v) do k[#k + 1] = tostring(n) .. '=' .. (dep < 3 and sh(x, dep + 1) or type(x)) end table.sort(k) return '{' .. table.concat(k, ' ') .. '}' end return tostring(v) end local function br(r) local o = {} for i, d in ipairs(r) do o[i] = ('%d:%.2f[%s]'):format(d.class_id, d.score, table.concat(d.box or {}, ',')) end return #r .. ' ' .. table.concat(o, ' ') end local I4 = image.new(64, 64) 
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx', class_start = 5, class_end = 6, box_format = 'xyxy', objectness_index = 4, score_mode = 'objectness_times_class', class_aware = false, score_threshold = 0.5, iou_threshold = 0.9, top_k = 1 }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task) print(br(y:detect(I4))) y:close() is('ow1', [==[
{box_format=xyxy class_aware=false class_end=6 class_start=5 iou_threshold=0.9 objectness_index=4 prediction_layout=auto score_mode=objectness_times_class score_threshold=0.5 task=detect top_k=1}
0.25 0.45 nil 64 64 detect
0 ]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx', decoder_schema = { class_start = 5, class_end = 6 }, max_det = 1, input_width = 32, input_height = 32 }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task) print(br(y:detect(I4))) y:close() is('ow2', [==[
{box_format=cxcywh class_end=6 class_start=5 prediction_layout=auto score_mode=class_only task=detect}
0.25 0.45 1 64 64 detect
1 0:0.70[39.0,30.0,49.0,50.0]]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx', max_det = 1 }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task) print(br(y:detect(I4))) print(br(y:detect(I4, { max_det = 2 }))) y:close() is('ow3', [==[
{box_format=cxcywh class_start=4 prediction_layout=auto score_mode=class_only task=detect}
0.25 0.45 1 64 64 detect
2 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0]
2 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0]]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx' }) print(br(y:detect(I4, { class_agnostic = true, confidence = 0.001, iou = 0.05 }))) print(br(y:detect(I4, { class_aware = false, confidence = 0.001, iou = 0.05 }))) print(br(y:detect(I4, { confidence = 0.001, iou = 0.05 }))) print(br(y:detect(I4, 0.75))) print(br(y:detect(I4, 0.25, 0.99))) y:close() is('ow4', [==[
4 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0] 0:0.01[4.0,4.0,6.0,6.0] 0:0.01[8.0,8.0,10.0,10.0]
4 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0] 0:0.01[4.0,4.0,6.0,6.0] 0:0.01[8.0,8.0,10.0,10.0]
4 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0] 0:0.01[4.0,4.0,6.0,6.0] 0:0.01[8.0,8.0,10.0,10.0]
1 0:0.90[12.0,12.0,28.0,28.0]
3 0:0.90[12.0,12.0,28.0,28.0] 0:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0]]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'echo_cls.onnx', task = 'classify' }) local r = y:classify(I4, { topk = 2, return_logits = true }) print(sh(r.classes), type(r.logits), type(r.logits) == 'table' and #r.logits) local k = {} for n, v in pairs(r) do k[#k + 1] = n .. ':' .. type(v) end table.sort(k) print(table.concat(k, ' ')) r = y:classify(I4, { topk = 2, apply_softmax = true }) print(sh(r.classes)) y:close() is('ow5', [==[
{1={class_id=0 score=0.0052083333333333 value=0.0} 2={class_id=1 score=0.0052083333333333 value=0.0}} table 192
class_id:number classes:table logits:table score:number
{1={class_id=0 score=0.0052083333333333 value=0.0} 2={class_id=1 score=0.0052083333333333 value=0.0}}]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'echo_cls.onnx', task = 'classify', apply_softmax = true, top_k = 3, classification_mode = 'logits' }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task) print(sh(y:classify(I4).classes)) y:close() is('ow6', [==[
{apply_softmax=true class_start=0 classification_mode=logits prediction_layout=auto task=classify top_k=3}
0.25 0.45 nil 8 8 classify
{1={class_id=0 score=0.0052083333333333 value=0.0} 2={class_id=1 score=0.0052083333333333 value=0.0} 3={class_id=2 score=0.0052083333333333 value=0.0} 4={class_id=3 score=0.0052083333333333 value=0.0} 5={class_id=4 score=0.0052083333333333 value=0.0}}]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx', class_aware = false }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task) print(br(y:detect(I4, { confidence = 0.001, iou = 0.05 }))) y:close() is('ow7', [==[
{box_format=cxcywh class_aware=false class_start=4 prediction_layout=auto score_mode=class_only task=detect}
0.25 0.45 nil 64 64 detect
4 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0] 0:0.01[4.0,4.0,6.0,6.0] 0:0.01[8.0,8.0,10.0,10.0]]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx', score_mode = 'objectness_times_class', has_objectness = true }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task) print(br(y:detect(I4))) y:close() is('ow8', [==[
{box_format=cxcywh class_start=5 objectness_index=4 prediction_layout=auto score_mode=objectness_times_class task=detect}
0.25 0.45 nil 64 64 detect
0 ]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx', has_objectness = true }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task) print(br(y:detect(I4, 0.01))) y:close() is('ox1', [==[
{box_format=cxcywh class_start=5 objectness_index=4 prediction_layout=auto score_mode=objectness_times_class task=detect}
0.25 0.45 nil 64 64 detect
2 0:0.07[39.0,30.0,49.0,50.0] 0:0.04[12.0,12.0,28.0,28.0]]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'det.onnx', has_objectness = true, class_start = 4, objectness_index = 5 }) print(sh(y.decoder_schema)) print(y.confidence, y.iou, y.max_det, y.input_width, y.input_height, y.task)  y:close() is('ox2', [==[
{box_format=cxcywh class_start=4 objectness_index=5 prediction_layout=auto score_mode=objectness_times_class task=detect}
0.25 0.45 nil 64 64 detect]==]) end
do local y = require('yolo_onnx').new({ model_path = D .. 'clash.onnx' }) print(br(y:detect(I4))) print(br(y:detect(I4, { class_aware = false }))) print(br(y:detect(I4, { class_agnostic = true }))) print(br(y:detect(I4, { class_agnostic = true, class_aware = true }))) y:close() y = require('yolo_onnx').new({ model_path = D .. 'clash.onnx', class_aware = false }) print(br(y:detect(I4)), br(y:detect(I4, { class_agnostic = false })), br(y:detect(I4, { class_aware = true }))) y:close() y = require('yolo_onnx').new({ model_path = D .. 'clash.onnx', class_ids = { 1 }, class_agnostic = true, max_det = 1 }) print(y.class_agnostic, br(y:detect(I4))) y:close() is('oc1', [==[
3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0]
2 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0]
2 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0]
2 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0]
3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0] 3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0] 3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0]
nil 3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0]]==]) end
do local d = {} for i = 1, 1000 do d[i] = 'c' .. i end file.writes(T, table.concat(d, '\n') .. '\n') end
local function N(t) t.rec_model_path, t.dict_path, t.det_model_path = D .. 'echo_rec.onnx', T, D .. 'det_ra.onnx' return require('paddleocr_onnx').new(t) end
do local o = N {} print(sh(o.rec_config), #o.charset) local r = o:ocr(picture(64, 64), { return_stats = true }) print(sh(r.stats)) print(r.lines[1].confidence, (o:recognize_line(picture(64, 64), { return_text_only = true }):gsub('c%d+', '.'))) o:close() o = N { use_space_char = false, rec_batch = true, rec_batch_size = 4, rec_batch_min_size = 2, rec_bucket_width = false, rec_bucket_width_stride = 8, rec_apply_softmax = true, rec_values_are_probabilities = false, det_db_thresh = 0.4, max_side_len = 100, rec_image_height = 32, rec_min_width = 100 } print(sh(o.rec_config), #o.charset, sh(o.det_config)) print(o:recognize_line(picture(64, 64)).confidence) is('op1', [==[
{apply_softmax=false batch=false batch_min_size=3 batch_size=8 bucket_width=true bucket_width_stride=16 values_are_probabilities=true} 1002
{det={count=1} rec={batch_count=0 bucket_width_enabled=true bucket_width_stride=16 enabled=false group_count=0 max_batch=0 padded_count=0 requested_batch_min_size=3 requested_batch_size=8 run_count=1 single_count=1 skipped_small_batch_count=0 total_detections=1}}
-0.0015606043832094 ........................................................................
{apply_softmax=true batch=true batch_min_size=2 batch_size=4 bucket_width=false bucket_width_stride=8 values_are_probabilities=false} 1001 {det_db_box_thresh=0.5 det_db_thresh=0.4 det_db_unclip_ratio=1.6 det_db_use_dilate=false det_use_polygon_score=true max_side_len=100}
0.0031743073409208]==]) end
do local ok, e = pcall(require('yolo_onnx').new, { model_path = D .. 'det.onnx', use_gpu = true }) assert(not ok and e:find('use_gpu has been removed; pass providers = {"coreml", "cpu"} or providers = {"cpu"} explicitly', 1, true), e) end
do local y = require('yolo_onnx').new({ model_path = D .. 'rec_w.onnx', input_width = 32, input_height = 99 }) print(y.input_width, y.input_height) y:close() y = require('yolo_onnx').new({ model_path = D .. 'rec_w.onnx' }) print(y.input_width, y.input_height) y:close() is('sides', '32 48\n640 48') end
os.remove(T) sys.log('OPTIONS OK')
