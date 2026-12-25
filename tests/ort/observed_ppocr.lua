-- paddleocr_onnx: answers of the newest original (1.3.8-20261225) on the phone, 26 Dec 2026, with the models pp_rec and pp_det of tests/ort/models.py (the same bytes were written to the phone).
local P, D = require('paddleocr_onnx'), file.currentdir() .. '/onnx/'
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function near(a, b, w) if math.abs(a - b) > 2e-3 then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function keys(t) local o = {} for k in pairs(t) do o[#o + 1] = tostring(k) end table.sort(o) return table.concat(o, ',') end
local R, DET, DICT = D .. 'pp_rec.onnx', D .. 'pp_det.onnx', D .. 'pp_dict.txt' file.writes(DICT, 'a\nb\nc\nd\n') local img, wide = image.new(64, 64), image.new(128, 64)
eq(raised(P.new, { rec_model_path = R }), 'resource not found: dict.txt') eq(raised(P.new, { rec_model_path = R, rec_char_dict_path = DICT }), 'resource not found: dict.txt') eq(raised(P.new, { rec_model_path = R, det_model_path = D .. 'none.onnx', dict_path = DICT }), 'resource not found: ' .. D .. 'none.onnx')
local r = P.new({ rec_model_path = R, dict_path = DICT }) eq(tostring(r), 'paddleocr_onnx{open}') eq(getmetatable(r).__index, getmetatable(r)) eq(keys(getmetatable(r)), '__index,__tostring,classification,close,det,detect,get_model_info,ocr,recognize,recognize_line')
eq(keys(r), 'charset,closed,det_config,rec,rec_config') eq(table.concat(r.charset, '|'), '|a|b|c|d| ') eq(r.closed, false)
eq(json.encode(r.det_config), json.encode({ det_db_box_thresh = 0.5, det_db_thresh = 0.3, det_db_unclip_ratio = 1.6, det_db_use_dilate = false, det_use_polygon_score = true, max_side_len = 960 }))
local c = r.rec_config eq(keys(c), 'apply_softmax,batch,batch_min_size,batch_size,bucket_width,bucket_width_stride,values_are_probabilities') eq(c.apply_softmax, false) eq(c.batch, false) eq(c.batch_min_size, 3) eq(c.batch_size, 8) eq(c.bucket_width, true) eq(c.bucket_width_stride, 16) eq(c.values_are_probabilities, true)
eq(keys(r.rec), 'dict_path,input_name,model_info,model_path,output_names,session') eq(r.rec.dict_path, DICT) eq(r.rec.input_name, 'x') eq(r.rec.model_path, R) eq(r.rec.output_names[1], 'y')
local i = r.rec.model_info eq(keys(i), 'input_name,input_shape,kind,model_path,outputs,providers,used_coreml') eq(i.kind, 'rec') eq(table.concat(i.input_shape, ','), '1,3,48,-1') eq(i.outputs[1].name, 'y') eq(i.providers[1], 'cpu') eq(i.used_coreml, false)
local l = r:recognize_line(img) eq(keys(l), 'confidence,indices,text') eq(l.text, 'abc') eq(l.confidence, 6.0) eq(table.concat(l.indices, ','), '1,2,3') eq(r:classification(img), 'abc')
eq(raised(r.recognize_line, r), 'image load failed: expected path, bytes, base64 or image object') eq(raised(r.recognize_line, r, D .. 'none.png'), 'image load failed: unsupported path/raw/base64 input') eq(raised(r.recognize, r, { img, wide }), 'image load failed: expected path, bytes, base64 or image object')
assert(not pcall(r.ocr, r, img) and not pcall(r.detect, r, img))                                 -- without a detector the original stops there too (with words of its own)
r:close()
local f = P.new({ rec_model_path = R, det_model_path = DET, dict_path = DICT }) eq(keys(f), 'charset,closed,det,det_config,rec,rec_config') eq(keys(f.det), 'input_name,model_info,model_path,output_names,session') eq(f.det.model_info.kind, 'det') eq(table.concat(f.det.model_info.input_shape, ','), '1,3,64,64')
local d = f:detect(img) eq(#d, 1) eq(keys(d[1]), 'box,confidence,h,w,x,y') eq(d[1].x, 0) eq(d[1].y, 7) eq(d[1].w, 48) eq(d[1].h, 33) eq(math.type(d[1].w), 'integer') near(d[1].confidence, 0.9)
for k, want in ipairs { { 0, 7.91304 }, { 47.087, 7.91304 }, { 47.087, 39.087 }, { 0, 39.087 } } do near(d[1].box[k].x, want[1], 'x' .. k) near(d[1].box[k].y, want[2], 'y' .. k) end
for _, m in ipairs { 'ocr', 'recognize' } do local o = f[m](f, img) eq(keys(o), 'lines,text') eq(o.text, 'abc') eq(#o.lines, 1) local n = o.lines[1] eq(keys(n), 'box,confidence,det_confidence,h,text,w,x,y') eq(n.text, 'abc') eq(n.confidence, 6.0) near(n.det_confidence, 0.9) eq(n.x, 0) eq(n.y, 7) eq(n.w, 48) eq(n.h, 33) end
eq(f:classification(img), 'abc') assert(not pcall(f.det, f, img))                                 -- the field `det` hides the method of that name, as in the original
local e = raised(f.detect, f, wide) assert(e:find('^onnx run failed: Got invalid dimensions for input: x') and e:find('index: 3 Got: 128 Expected: 64', 1, true), e)
local g = f:get_model_info() eq(keys(g), 'det,det_config,dict_path,rec,rec_config') eq(g.dict_path, DICT) eq(g.det.kind, 'det') eq(g.rec.kind, 'rec') eq(g.det_config.max_side_len, 960)
eq(f:close(), nil) eq(tostring(f), 'paddleocr_onnx{closed}')                                 -- the text after close() was not observed (the original's close stopped in the object that was tried): ours
