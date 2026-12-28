-- yolo_ncnn and paddleocr_ncnn with the real library on models with fixed answers (tests/ncnn/models.py: det, rec, ocrdet; the same rows as the ONNX models the original was asked with).
-- Fields, defaults and results: what the original (1.3.8-20261225) answered on the phone for the same models, 26 Dec 2026.
local Y, O, D = require('yolo_ncnn'), require('paddleocr_ncnn'), file.currentdir() .. '/ncnn/'
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function near(a, b, w) if math.abs(a - b) > 2e-3 then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function brief(r) local o = {} for i, d in ipairs(r) do o[i] = ('%d:%.1f[%s]'):format(d.class_id, d.score, table.concat(d.box, ',')) end return table.concat(o, ' ') end
local function keys(t) local o = {} for k in pairs(t) do o[#o + 1] = tostring(k) end table.sort(o) return table.concat(o, ',') end
local P, B, img, wide = D .. 'det.param', D .. 'det.bin', image.new(64, 64), image.new(128, 64)
eq(Y.backend_version(), '1.0.20260526')
local y = Y.new({ param_path = P, model_path = B, input_width = 64, input_height = 64 }) eq(tostring(y):match('^table: ') ~= nil, true) eq(getmetatable(y).__index, getmetatable(y))
eq(keys(y), 'class_agnostic,closed,confidence,decoder,input_height,input_name,input_width,iou,layout,model_info,model_path,net,output_names,param_path,task,use_vulkan_compute') eq(y.confidence, 0.25) eq(y.iou, 0.45) eq(y.input_width, 64) eq(y.input_height, 64) eq(y.task, 'detect') eq(tostring(y.net), 'ncnn.net{open}')
eq(y.model_info.input_name, 'in0') eq(y.model_info.outputs[1].name, 'out0') eq(y.model_info.param_path, P) eq(y.model_info.model_path, B) eq(y:get_model_info().task, 'detect')
local r = y:detect(img) eq(brief(r), '0:0.9[12.0,12.0,28.0,28.0] 1:0.7[39.0,30.0,49.0,50.0]') eq(keys(r[1]), 'box,class_id,cx,cy,height,score,width,x1,x2,y1,y2') eq(brief(y:predict(img)), brief(r)) eq(brief(y:run(img)), brief(r))
eq(#y:detect(img, { conf = 0.85 }), 1) eq(brief(y:detect(img, { class_ids = { 1 } })), '1:0.7[39.0,30.0,49.0,50.0]') eq(brief(y:detect(img, { iou = 0.99 })), '0:0.9[12.0,12.0,28.0,28.0] 0:0.8[13.0,13.0,29.0,29.0] 1:0.7[39.0,30.0,49.0,50.0]')
eq(brief(y:detect(wide)), '0:0.9[24.0,0.0,56.0,24.0] 1:0.7[78.0,28.0,98.0,64.0]')
r = y:track(img) eq(r[1].row_index, 1) eq(r[2].row_index, 3) eq(r[1].track_id, 1) eq(r[2].track_id, 2)
r = y:classify(img) eq(r.class_id, 0) near(r.score, 0.9) eq(#r.classes, 2)
eq(raised(y.detect, y, 5), 'image load failed: expected path, bytes, base64 or image object')
eq(y:close(), true) eq(y:close(), true) eq(y.closed, true) do local u = Y.new({ param_path = P, model_path = B, input_size = 64, imgsz = 32 }) eq(u.input_width, 640) eq(u.input_height, 640) u:close() end      -- original, 26 Dec 2026
 eq(tostring(y.net), 'ncnn.net{closed}') eq(raised(y.detect, y, img), 'object is closed')
local z = Y.new({ param_path = P, model_path = B, class_names = { 'cat', 'dog' }, confidence = 0.85, input_width = 64, input_height = 64, tracker = { max_age = 2 } }) eq(z.confidence, 0.85) r = z:detect(img, { confidence = 0.25 }) eq(r[1].label, 'cat') eq(r[2].label, 'dog') eq(#z:detect(img), 1) z:close()
for t, want in pairs { detect = 'detect 640', detection = 'detect 640', segment = 'seg 640', seg = 'seg 640', pose = 'pose 640', track = 'track 640', obb = 'obb 1024', classify = 'classify 224' } do local k = Y.new({ param_path = P, model_path = B, task = t }) eq(k.task .. ' ' .. k.input_width, want, t) eq(k.input_height, k.input_width) eq(k.layout, 'nchw') eq(k.class_agnostic, false) k:close() end
do local k, e = Y.new({ param_path = P, model_path = B, layout = 'nhwc' }) eq(k, nil) eq(e, 'yolo_ncnn only supports CHW input; layout=nhwc is invalid') end
do local k = Y.new({ param_path = P, model_path = B, task = 'obb' }) local q = k:predict(image.new(640, 640)) near(q[1].cx, 12.5) near(q[1].w, 10) k:close() end
-- keypoints and masks: the original's numbers
local big = image.new(640, 640) local function sorted(t) local o = {} for k in pairs(t) do o[#o + 1] = k end table.sort(o) return table.concat(o, ' ') end
do local k = Y.new({ param_path = D .. 'pose.param', model_path = D .. 'pose.bin', task = 'pose', input_width = 64, input_height = 64 }) local i = k:get_model_info() eq(i.profile.pose.keypoint_start, 5) eq(i.profile.decode.class_end, 5) eq(i.task, 'pose')
  local q = k:predict(big) eq(brief(q), '0:0.9[120.0,120.0,280.0,280.0] 0:0.7[390.0,300.0,490.0,500.0]') eq(q[1].row_index, 1) eq(q[2].row_index, 3) eq(#q[1].keypoints, 17) local a, b = q[1].keypoints[2], q[2].keypoints[17] eq(a.x, 110.0) eq(a.y, 70.0) near(a.score, 0.05) eq(b.x, 460.0) eq(b.y, 470.0) near(b.score, 0.8)
  q = k:pose(wide) eq(brief(q), '0:0.9[24.0,0.0,56.0,24.0] 0:0.7[78.0,28.0,98.0,64.0]') eq(q[1].keypoints[1].x, 20.0) eq(q[1].keypoints[1].y, 0) eq(q[1].keypoints[8].y, 6.0) q = k:detect(big, 0.85) eq(#q, 1) eq(q[1].keypoints, nil) eq(q[1].row_index, 1) eq(#k:track(big)[1].keypoints, 17) k:close()
  k = Y.new({ param_path = D .. 'pose.param', model_path = D .. 'pose.bin', input_width = 64, input_height = 64, profile = { task = 'pose' } }) eq(k.task, 'pose') eq(#k:predict(big)[1].keypoints, 17) k:close() end
do local k = Y.new({ param_path = D .. 'seg.param', model_path = D .. 'seg.bin', task = 'seg', input_width = 64, input_height = 64 }) eq(table.concat(k.output_names, ','), 'out0,out1')
  for _, q in ipairs { k:predict(big), k:segment(wide) } do eq(#q, 2) local a, b = q[1].mask, q[2].mask eq(keys(a), 'bits,bounds,height,pixel_count,width') eq(a.width, 16) eq(a.height, 16) eq(sorted(a.bits), '52 53 68 69 84 85 100 101') eq(table.concat(a.bounds, ','), '3,3,5,7') eq(a.pixel_count, 8)
    eq(sorted(b.bits), '122 123 124 125 138 139 140 141 154 155 156 157') eq(table.concat(b.bounds, ','), '9,7,13,10') eq(b.pixel_count, 12) end
  eq(k:detect(big, 0.85)[1].mask, nil) eq(k:track(big, 0.85)[1].mask.pixel_count, 8) k:close() end
local c = Y.new({ param_path = P, model_path = B, task = 'classify', input_width = 64, input_height = 64 }) r = c:classify(img) eq(r.class_id, 2) eq(r.classes[1].value, 44.0) c:close()
local b = Y.new({ param_path = P, model_path = B, task = 'obb', input_width = 64, input_height = 64 }) r = b:predict(img) eq(#r, 1) near(r[1].theta, 0.05) eq(r[1].w, 16.0) near(r[1].x1, 11.6102) b:close()
eq(raised(Y.new, { param_path = P, model_path = B, task = 'bad' }), 'unsupported profile task: bad') eq(raised(Y.new, { param_path = P, model_path = B, class_names = 'x' }), 'class_names file not found: x')
eq(raised(Y.new, { param_path = D .. 'broken.param', model_path = B }), 'failed to load ncnn param') eq(raised(Y.new, { param_path = P, model_path = D .. 'none.bin' }), 'model file not found: ' .. D .. 'none.bin')
-- a folder with the names Ultralytics writes
local dir = D .. 'cb_dir' file.mkdir_p(dir) file.copy(P, dir .. '/model.ncnn.param') file.copy(B, dir .. '/model.ncnn.bin')
local m = Y.new({ model_dir = dir, input_width = 64, input_height = 64 }) eq(#m:detect(img), 2) m:close()
-- a model that needs another size of picture than it is given: the library's refusal comes back as an error, nothing ends
local bad = Y.new({ param_path = D .. 'ocrdet.param', model_path = D .. 'ocrdet.bin', input_width = 32, input_height = 32 }) local ok = pcall(bad.detect, bad, img) bad:close()

-- paddleocr_ncnn
local DICT = D .. 'dict.txt' file.writes(DICT, 'a\nb\nc\nd\n')
local RP, RB, DP, DB = D .. 'rec.param', D .. 'rec.bin', D .. 'ocrdet.param', D .. 'ocrdet.bin'
do local k = O.new({ rec_param_path = RP, rec_model_path = RB }) eq(#k.charset, 18385) eq(k.charset[1], '') eq(k.charset[2], '\u{3000}') eq(k.charset[18385], ' ') k:close() end      -- the dictionary of PP-OCRv5
-- the module's list without its ends written to a file gives the same reader as no dict_path (but for the two entries with a backslash), and the text comes from it
do local T, F = require('paddleocr_ncnn_dict'), D .. 'v5.txt' file.writes(F, table.concat(T, '\n', 2, #T - 1) .. '\n') local k, own = O.new({ rec_param_path = RP, rec_model_path = RB, dict_path = F }), O.new({ rec_param_path = RP, rec_model_path = RB }) eq(#k.charset, #T)
  for i = 1, #k.charset do eq(k.charset[i], T[i], i) if i ~= 16150 and i ~= 16446 then eq(k.charset[i], own.charset[i], i) end end eq(own.charset[16150], '"') eq(k:recognize_line(img).text, T[2] .. T[3] .. T[4]) T[2] = 'changed' local l = O.new({ rec_param_path = RP, rec_model_path = RB }) eq(l.charset[2], '\u{3000}') l:close() k:close() own:close() end
for _, n in ipairs { { rec_param_path = RP, rec_bin_path = RB }, { param_path = RP, model_path = RB } } do n.dict_path = DICT local k = O.new(n) eq(k:recognize_line(img).text, 'abc') k:close() end eq(raised(O.new, { rec_param_path = RP, rec_model_path = D .. 'none.bin', dict_path = DICT }), 'rec ncnn model not found')
eq(raised(O.new, { rec_param_path = RP, rec_model_path = RB, dict_path = DICT, det_param_path = DP, det_model_path = D .. 'none.bin' }), 'det ncnn model not found')
local o = O.new({ rec_param_path = RP, rec_model_path = RB, dict_path = DICT }) eq(tostring(o), 'paddleocr_ncnn{open}') eq(keys(o), 'charset,closed,det_config,rec,rec_config') eq(table.concat(o.charset, '|'), '|a|b|c|d| ')
eq(o.rec.dict_path, DICT) eq(o.rec.input_name, 'in0') eq(o.rec.output_names[1], 'out0') eq(o.rec.model_info.kind, 'rec')
local l = o:recognize_line(img) eq(keys(l), 'confidence,indices,text') eq(l.text, 'abc') eq(l.confidence, 6.0) eq(table.concat(l.indices, ','), '1,2,3') eq(o:classification(wide), 'abc')
assert(not pcall(o.ocr, o, img)) eq(o:get_model_info().rec.kind, 'rec') eq(o:close(), nil) eq(o:close(), nil) eq(tostring(o), 'paddleocr_ncnn{closed}') eq(raised(o.recognize_line, o, img), 'object is closed')
local f = O.new({ rec_param_path = RP, rec_model_path = RB, dict_path = DICT, det_param_path = DP, det_model_path = DB }) eq(keys(f), 'charset,closed,det,det_config,det_session,rec,rec_config') eq(f.det.model_info.kind, 'det')
local d = f:detect(img) eq(#d, 1) eq(keys(d[1]), 'box,confidence,h,w,x,y') eq(d[1].x, 0) eq(d[1].y, 7) eq(d[1].w, 48) eq(d[1].h, 33) near(d[1].confidence, 0.9)
for k, want in ipairs { { 0, 7.91304 }, { 47.087, 7.91304 }, { 47.087, 39.087 }, { 0, 39.087 } } do near(d[1].box[k].x, want[1], 'x' .. k) near(d[1].box[k].y, want[2], 'y' .. k) end
local t = f:ocr(img) eq(t.text, 'abc') eq(#t.lines, 1) eq(t.lines[1].text, 'abc') near(t.lines[1].det_confidence, 0.9) f:close()
-- a folder: rec.param, rec.bin, det.param, det.bin, dict.txt
local od = D .. 'cb_ocr' file.mkdir_p(od) file.copy(RP, od .. '/rec.param') file.copy(RB, od .. '/rec.bin') file.copy(DP, od .. '/det.param') file.copy(DB, od .. '/det.bin') file.copy(DICT, od .. '/dict.txt')
local g = O.new({ model_dir = od }) eq(g:ocr(img).text, 'abc') g:close()
sys.log('ncnn yolo ok')
