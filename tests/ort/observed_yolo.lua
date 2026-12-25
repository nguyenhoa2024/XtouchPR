-- yolo_onnx: answers of the newest original (1.3.8-20261225) on the phone, 26 Dec 2026, with the model `det` of tests/ort/models.py (the same bytes were written to the phone).
local Y, D = require('yolo_onnx'), file.currentdir() .. '/onnx/'
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function near(a, b, w) if math.abs(a - b) > 1e-3 then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function brief(r) local o = {} for i, d in ipairs(r) do o[i] = ('%d:%.1f[%s]'):format(d.class_id, d.score, table.concat(d.box, ',')) end return table.concat(o, ' ') end
local function keys(t) local o = {} for k in pairs(t) do o[#o + 1] = tostring(k) end table.sort(o) return table.concat(o, ',') end
local P, img, wide = D .. 'det.onnx', image.new(64, 64), image.new(128, 64)
local y = Y.new({ model_path = P }) eq(tostring(y), 'yolo_onnx{open}') eq(getmetatable(y).__index, getmetatable(y))
eq(keys(y), 'closed,confidence,decoder,decoder_schema,input_height,input_width,iou,model_info,output_names,session,task') eq(y.closed, false) eq(y.confidence, 0.25) eq(y.iou, 0.45) eq(y.input_height, 64) eq(y.input_width, 64) eq(y.task, 'detect')
eq(tostring(y.decoder), 'onnxruntime.decoder{detect}') eq(json.encode(y.output_names), '["output0"]') eq(keys(y.decoder_schema), 'box_format,class_start,prediction_layout,score_mode,task') eq(y.decoder_schema.box_format, 'cxcywh') eq(y.decoder_schema.class_start, 4) eq(y.decoder_schema.prediction_layout, 'auto') eq(y.decoder_schema.score_mode, 'class_only')
local i = y.model_info eq(keys(i), 'input_name,input_shape,model_path,outputs,providers,used_coreml') eq(i.input_name, 'images') eq(table.concat(i.input_shape, ','), '1,3,64,64') eq(i.model_path, P) eq(i.outputs[1].name, 'output0') eq(table.concat(i.outputs[1].shape, ','), '1,6,8') eq(table.concat(i.providers, ','), 'cpu') eq(i.used_coreml, false)
eq(keys(y:get_model_info()), 'decoder_schema,input_height,input_name,input_shape,input_width,model_path,outputs,providers,task,used_coreml')
local r = y:detect(img) eq(brief(r), '0:0.9[12.0,12.0,28.0,28.0] 1:0.7[39.0,30.0,49.0,50.0]') eq(keys(r[1]), 'box,class_id,cx,cy,height,score,width,x1,x2,y1,y2') eq(r[1].cx, 20.0) eq(r[1].cy, 20.0) eq(r[1].width, 16.0) eq(r[1].height, 16.0) eq(r[2].x1, 39.0) eq(r[2].y2, 50.0)
eq(brief(y:predict(img)), brief(r)) eq(brief(y:run(img)), brief(r))
for o, want in pairs { [{ confidence = 0.85 }] = 1, [{ conf = 0.85 }] = 1, [{ conf_threshold = 0.85 }] = 2, [{ score_threshold = 0.85 }] = 2, [{ iou = 0.99 }] = 3, [{ iou_threshold = 0.99 }] = 2, [{ max_detections = 1 }] = 2, [{ max_det = 1 }] = 1, [{ top_k = 1 }] = 2, [{ classes = { 1 } }] = 2, [{ confidence = 'a' }] = 2 } do eq(#y:detect(img, o), want, next(o)) end
eq(brief(y:detect(img, { class_ids = { 1 } })), '1:0.7[39.0,30.0,49.0,50.0]') eq(#y:detect(img, 5), 0) eq(brief(y:detect(img, { iou = 0.99 })), '0:0.9[12.0,12.0,28.0,28.0] 0:0.8[13.0,13.0,29.0,29.0] 1:0.7[39.0,30.0,49.0,50.0]')
r = y:detect(wide) eq(brief(r), '0:0.9[24.0,0,56.0,24.0] 1:0.7[78.0,28.0,98.0,64]')                              -- the picture lies in the middle of the input; the sides are cut at the picture
eq(raised(y.detect, y), 'image load failed: expected path, bytes, base64 or image object') eq(raised(y.detect, y, 5), 'image load failed: expected path, bytes, base64 or image object') eq(raised(y.detect, y, D .. 'none.png'), 'image load failed: unsupported path/raw/base64 input')
r = y:track(img) eq(keys(r[1]), 'box,class_id,cx,cy,height,row_index,score,track_age,track_hits,track_id,width,x1,x2,y1,y2') eq(r[1].row_index, 1) eq(r[2].row_index, 3) eq(r[1].track_id, 1) eq(r[2].track_id, 2) eq(r[1].track_hits, 1) eq(tostring(y.tracker), 'onnxruntime.tracker{2 tracks}')
r = y:track(img, { conf = 0.5 }) eq(r[1].track_hits, 2) eq(r[2].track_id, 2)
r = y:classify(img) eq(keys(r), 'class_id,classes,score') eq(r.class_id, 0) near(r.score, 0.9) eq(#r.classes, 2) eq(keys(r.classes[1]), 'box,class_id,score')
eq(raised(y.pose, y, img), 'pose profile requires pose.keypoint_start and pose.keypoint_count')
eq(y:close(), nil) eq(y:close(), nil) eq(tostring(y), 'yolo_onnx{closed}') eq(raised(y.detect, y, img), 'object is closed')
-- options of new
local z = Y.new({ model_path = P, class_names = { 'cat', 'dog' }, conf = 0.3, iou = 0.5, confidence = 0.85, input_size = 32, tracker = { max_age = 2 } }) eq(z.confidence, 0.85) eq(z.iou, 0.5) eq(z.input_width, 64) eq(tostring(z.tracker), 'onnxruntime.tracker{0 tracks}') eq(table.concat(z.class_names, ','), 'cat,dog')
r = z:detect(img, { confidence = 0.25 }) eq(r[1].label, 'cat') eq(r[2].label, 'dog') eq(#z:detect(img), 1) z:close()
eq(table.concat(Y.new({ model_path = P, providers = { 'coreml' } }).model_info.providers, ','), 'coreml')
eq(raised(Y.new, { model_path = P, class_names = 'x' }), 'class_names file not found: x') eq(raised(Y.new, { model_path = P, task = 'bad' }), 'unsupported profile task: bad')
for t, shown in pairs { seg = 'detect', segment = 'detect', pose = 'detect', detection = 'detect', track = 'detect', obb = 'obb', classify = 'classify' } do local k = Y.new({ model_path = P, task = t }) eq(k.task, shown, t) eq(k.decoder_schema.task, shown) if shown == 'detect' then eq(#k:predict(img), 2) eq(k:predict(img)[1].track_id, t == 'track' and 1 or nil, t) end k:close() end
local c = Y.new({ model_path = P, task = 'classify' }) eq(keys(c.decoder_schema), 'class_start,prediction_layout,task') eq(c.decoder_schema.class_start, 0) eq(tostring(c.decoder), 'onnxruntime.decoder{classify}')
r = c:classify(img) eq(r.class_id, 2) near(r.score, 1) eq(#r.classes, 5) eq(keys(r.classes[1]), 'class_id,score,value') eq(r.classes[1].value, 44.0) eq(r.classes[2].class_id, 1) eq(r.classes[3].class_id, 0) eq(c:predict(img).class_id, 2) eq(#c:classify(img, { topk = 1 }).classes, 1) eq(#c:classify(img, { top_k = 1 }).classes, 5)
local b = Y.new({ model_path = P, task = 'obb' }) eq(keys(b.decoder_schema), 'angle_index,box_format,class_end,class_start,prediction_layout,score_mode,task') eq(b.decoder_schema.angle_index, -1) eq(b.decoder_schema.class_end, -1)
r = b:predict(img) eq(#r, 1) eq(keys(r[1]), 'box,class_id,cx,cy,h,height,points,score,theta,w,width,x1,x2,y1,y2') near(r[1].theta, 0.05) eq(r[1].w, 16.0) near(r[1].x1, 11.6102) near(r[1].x2, 28.3898) near(r[1].width, 16.7797) near(r[1].points[1].x, 27.5902) near(r[1].points[1].y, 28.3898) near(r[1].points[2].y, 12.4098) near(r[1].points[4].x, 11.6102)
