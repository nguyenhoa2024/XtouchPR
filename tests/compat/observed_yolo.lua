-- yolo_onnx and yolo_tracker without a model: answers of the newest original (1.3.8-20261225) on the phone, 26 Dec 2026. With a model: tests/ort/observed_yolo.lua (tests/ort-real.sh).
local Y, T, ort = require('yolo_onnx'), require('yolo_tracker'), require('onnxruntime')
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function keys(t) local o = {} for k in pairs(t) do o[#o + 1] = tostring(k) end table.sort(o) return table.concat(o, ',') end
eq(keys(Y), 'AUTHOR,VERSION,create,new,open,supported_tasks,tracker') eq(Y.AUTHOR, 'XXTouch') eq(Y.VERSION, '0.1.2') eq(keys(T), 'tracker') assert(rawequal(Y.new, Y.create) and rawequal(Y.new, Y.open) and rawequal(Y.tracker, T.tracker)) eq(getmetatable(Y), nil)
eq(table.concat(Y.supported_tasks(), ','), 'detect,seg,pose,obb,track,classify') eq(table.concat(Y.supported_tasks('detect'), ','), 'detect,seg,pose,obb,track,classify')
for _, a in ipairs { false, 'x', {}, { model = 'none' } } do eq(raised(Y.new, a or nil), 'model file not found: specify model_path') end
eq(raised(Y.new, { model_path = 5 }), 'model file not found: 5') eq(raised(Y.new, { model_path = XXT_HOME_PATH .. '/cb_none.onnx' }), 'model file not found: ' .. XXT_HOME_PATH .. '/cb_none.onnx')
local t = T.tracker() eq(tostring(t), 'onnxruntime.tracker{0 tracks}') eq(getmetatable(t), getmetatable(ort.tracker({}))) eq(raised(T.tracker, 5), "bad argument #1 to 'native_factory' (table expected, got number)")
t = T.tracker({ iou_threshold = 0.5, max_age = 3, min_hits = 2 }) local r = t:update({ { box = { 0, 0, 10, 10 }, score = 0.9, class_id = 1 } }) eq(keys(r[1]), 'box,class_id,score,track_age,track_hits') eq(r[1].track_hits, 1)
r = t:update({ { box = { 1, 1, 10, 10 }, score = 0.9, class_id = 1 } }) eq(r[1].track_hits, 2) eq(r[1].track_id, 1) eq(r[1].track_age, 0) eq(tostring(Y.tracker({ max_age = 1 })), 'onnxruntime.tracker{0 tracks}')
-- paddleocr_onnx without models (same day)
local P = require('paddleocr_onnx') eq(keys(P), 'AUTHOR,VERSION,__index,create,new,open') eq(P.VERSION, '0.1.1') eq(P.AUTHOR, 'XXTouch') assert(rawequal(P.__index, P) and rawequal(P.new, P.create) and rawequal(P.new, P.open)) eq(getmetatable(P), nil)
for _, a in ipairs { false, 5, 'x', {}, { model_dir = XXT_HOME_PATH }, { rec = 'x' } } do eq(raised(P.new, a or nil), 'resource not found: rec.onnx') end eq(raised(P.new, { rec_model_path = XXT_HOME_PATH .. '/cb_none.onnx' }), 'resource not found: ' .. XXT_HOME_PATH .. '/cb_none.onnx')
