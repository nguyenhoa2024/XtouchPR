-- Options of yolo_ncnn and paddleocr_ncnn that the original (1.3.8-20261225) looks at, found on 28 Dec 2026 with option tables that note which names are asked for, and what each does to models with known answers.
-- The lines are what the same questions printed there.
local D, T = file.currentdir() .. '/ncnn/', file.currentdir() .. '/ncnn/options_dict.txt'
local out = {} local function print(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end out[#out + 1] = table.concat(t, ' ') end
local function is(name, want) local s = table.concat(out, '\n') if s ~= want:gsub('\n$', '') then error(name .. ' differs:\n' .. s .. '\n---\n' .. want, 2) end out = {} end
local function picture(w, h) local m = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do m:set_color(x, y, ((x * 7 + y * 3) % 256) << 16 | ((y * 9 + x * 2 + 40) % 256) << 8 | (255 - x * 5 - y) % 256) end end return m end
local function sh(v, dep) dep = dep or 0 if type(v) == 'table' then local k = {} for n, x in pairs(v) do k[#k + 1] = tostring(n) .. '=' .. (dep < 3 and sh(x, dep + 1) or type(x)) end table.sort(k) return '{' .. table.concat(k, ' ') .. '}' end return tostring(v) end local function br(r) local o = {} for i, d in ipairs(r) do o[i] = ('%d:%.2f[%s]'):format(d.class_id, d.score, table.concat(d.box or {}, ',')) end return #r .. ' ' .. table.concat(o, ' ') end local I4 = image.new(64, 64) 
local I = picture(32, 16)
do local y = require('yolo_ncnn').new({ param_path = D .. 'det.param', model_path = D .. 'det.bin', input_width = 64, input_height = 64, max_det = 1, class_ids = { 1 } }) print(y.max_det, sh(y.class_ids)) print(br(y:detect(I4))) print(br(y:detect(I4, 0.25, 0.99))) y:close() is('nw1', [==[
1 {1=1}
1 1:0.70[39.0,30.0,49.0,50.0]
1 1:0.70[39.0,30.0,49.0,50.0]]==]) end
do local y = require('yolo_ncnn').new({ param_path = D .. 'echo_cls.param', model_path = D .. 'echo_cls.bin', input_width = 8, input_height = 8, task = 'classify', channel_order = 'bgr', scale = 1, pad_color = 0x010203, resize_mode = 'letterbox', letterbox_mode = 'top_left' }) print(y.channel_order, y.scale, y.pad_color, y.resize_mode, y.letterbox_mode) local r = y:classify(I, { return_logits = true }) local v = {} for i = 1, 192, 7 do v[#v + 1] = ('%.2f'):format(r.logits[i]) end print(table.concat(v, ' '))  y:close() is('nw2', [==[
bgr 1 66051 letterbox top_left
246.00 106.00 122.00 138.00 154.00 3.00 3.00 3.00 3.00 3.00 104.50 132.50 160.50 188.50 2.00 2.00 2.00 2.00 2.00 155.00 139.00 123.00 107.00 1.00 1.00 1.00 1.00 1.00]==]) end
do local y = require('yolo_ncnn').new({ param_path = D .. 'echo_cls.param', model_path = D .. 'echo_cls.bin', input_width = 8, input_height = 8, task = 'classify' }) local r = y:classify(I, { return_logits = true, channel_order = 'bgr', scale = 1, mean = { 10, 20, 30 }, std = { 2, 2, 2 } }) local v = {} for i = 1, 192, 7 do v[#v + 1] = ('%.2f'):format(r.logits[i]) end print(table.concat(v, ' ')) local r = y:classify(I, { return_logits = true, resize_mode = 'letterbox', pad_color = 0x010203 }) local v = {} for i = 1, 192, 7 do v[#v + 1] = ('%.2f'):format(r.logits[i]) end print(table.concat(v, ' '))  y:close() is('nw3', [==[
118.50 48.50 57.50 66.50 75.50 84.50 93.50 102.50 111.50 41.50 37.75 42.75 47.75 52.75 57.75 62.75 67.75 95.75 100.75 61.00 50.00 39.00 28.00 17.00 6.00 104.00 93.00 82.00
0.00 0.00 0.00 0.61 0.55 0.48 0.42 0.00 0.00 0.00 0.01 0.01 0.35 0.46 0.57 0.68 0.01 0.01 0.01 0.01 0.01 0.73 0.79 0.85 0.92 0.37 0.01 0.01]==]) end
do local y = require('yolo_ncnn').new({ param_path = D .. 'echo.param', model_path = D .. 'echo.bin', input_width = 16, input_height = 16, resize_mode = 'stretch', scale = 1 / 510 }) local r = y:detect(I, { confidence = 0.0001, iou = 0.99, max_det = 6 }) print(br(r)) r = y:detect(I, { confidence = 0.0001, iou = 0.99, max_det = 6, scale = 1 / 1020, channel_order = 'bgr' }) print(br(r)) y:close() is('nw4', [==[
6 0:0.50[20.509999465197,8.9749999996275,20.609999466687,9.0250000003725] 0:0.49[1.9499999992549,9.3749996181577,2.0500000007451,9.4249996189028] 0:0.49[11.229999732226,9.3749996181577,11.329999733716,9.4249996189028] 0:0.49[10.64999980852,6.57499990426,10.74999981001,6.6249999050051] 0:0.49[20.509999465197,9.3749996181577,20.609999466687,9.4249996189028] 0:0.49[1.9499999992549,9.7750001903623,2.0500000007451,9.8250001911074]
6 0:0.25[1.9499999992549,4.9749999996275,2.0500000007451,5.0250000003725] 0:0.25[11.229999732226,4.9749999996275,11.329999733716,5.0250000003725] 0:0.25[20.509999465197,4.9749999996275,20.609999466687,5.0250000003725] 0:0.24[1.9499999992549,5.3750000949949,2.0500000007451,5.42500009574] 0:0.24[29.210000228137,10.575000381097,29.310000229627,10.625000381842] 0:0.24[11.229999732226,5.3750000949949,11.329999733716,5.42500009574]]==]) end
do local y = require('yolo_ncnn').new({ param_path = D .. 'det.param', model_path = D .. 'det.bin', input_width = 64, input_height = 64, class_start = 5, class_end = 6 }) print(sh(y.decoder_schema), sh(y:get_model_info().decoder_schema)) print(br(y:detect(I4))) y:close() is('nw5', [==[
nil {}
1 0:0.70[39.0,30.0,49.0,50.0]]==]) end
do local y = require('yolo_ncnn').new({ param_path = D .. 'echo_cls.param', model_path = D .. 'echo_cls.bin', input_width = 8, input_height = 8, task = 'classify' }) local r = y:classify(I, { return_logits = true, width = 4, height = 16 }) local v = {} for i = 1, 192, 7 do v[#v + 1] = ('%.3f'):format(r.logits[i]) end print(#r.logits, table.concat(v, ' ')) y:close() is('nw6', [==[
192 0.096 0.767 0.571 0.375 0.178 0.849 0.653 0.457 0.261 0.931 0.345 0.353 0.361 0.584 0.592 0.600 0.608 0.831 0.839 0.771 0.920 0.445 0.594 0.743 0.892 0.418 0.567 0.716]==]) end
do local y = require('yolo_ncnn').new({ param_path = D .. 'clash.param', model_path = D .. 'clash.bin', input_width = 64, input_height = 64 }) print(br(y:detect(I4))) print(br(y:detect(I4, { class_aware = false }))) print(br(y:detect(I4, { class_agnostic = true }))) y:close() y = require('yolo_ncnn').new({ param_path = D .. 'clash.param', model_path = D .. 'clash.bin', input_width = 64, input_height = 64, class_agnostic = true }) print(y.class_agnostic, br(y:detect(I4))) y:close() y = require('yolo_ncnn').new({ param_path = D .. 'clash.param', model_path = D .. 'clash.bin', input_width = 64, input_height = 64, class_aware = false }) print(y.class_agnostic, y.class_aware, br(y:detect(I4))) y:close() is('nc1', [==[
3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0]
2 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0]
3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0]
true 2 0:0.90[12.0,12.0,28.0,28.0] 1:0.70[39.0,30.0,49.0,50.0]
false nil 3 0:0.90[12.0,12.0,28.0,28.0] 1:0.80[13.0,13.0,29.0,29.0] 1:0.70[39.0,30.0,49.0,50.0]]==]) end
do local y = require('yolo_ncnn').new({ param_path = D .. 'det.param', model_path = D .. 'det.bin', input_width = 64, input_height = 64 }) local ok, e = pcall(y.detect, y, I, { layout = 'nhwc' }) assert(not ok and e:find('yolo_ncnn only supports CHW input; layout=nhwc is invalid', 1, true), e) y:close() end
for _, t in ipairs { { use_vulkan_compute = true }, { use_vulkan_compute = true, fallback_to_cpu = true }, { use_vulkan_compute = true, fallback_to_cpu = false }, { threads = 0 }, { threads = 'x' } } do t.param_path, t.model_path = D .. 'echo_cls.param', D .. 'echo_cls.bin' local r = table.pack(pcall(require('ncnn').net, t)) print(tostring(r[1]), tostring(r[2]), tostring(r[3])) if r[1] and r[2] then r[2]:close() end end
is('nn3', "true ncnn.net{open} nil\ntrue ncnn.net{open} nil\ntrue nil ncnn was built without vulkan support\ntrue ncnn.net{open} nil\nfalse bad argument #-1 to 'ncnn.net' (number expected, got string) nil")      -- 'ncnn.session' there: two names of one function
-- the finder of text: a model whose answer is a list of rectangles
local function detm(p, R) local v = {} for y = 0, 63 do for x = 0, 63 do local m = 0.0 for _, r in ipairs(R) do if x >= r[1] and x < r[3] and y >= r[2] and y < r[4] then m = r[5] or 0.9 end end v[#v + 1] = ('<f'):pack(m) end end
local f = io.open(p .. '.param', 'w') f:write('7767517\n4 4\nInput in0 0 1 in0\nPooling mean 1 1 in0 m 0=1 4=1\nInnerProduct a 1 1 m a 0=4096 1=1 2=12288\nReshape s 1 1 a out0 0=64 1=64 2=1\n') f:close() f = io.open(p .. '.bin', 'wb') f:write(('\0'):rep(4 + 4 * 12288), table.concat(v)) f:close() end
do local d = {} for i = 1, 1001 do d[i] = 'c' .. i end file.writes(T, table.concat(d, '\n') .. '\n') end
local function N(t) t.rec_param_path, t.rec_model_path, t.dict_path, t.det_param_path, t.det_model_path = D .. 'echo_rec.param', D .. 'echo_rec.bin', T, D .. 'boxes.param', D .. 'boxes.bin' return require('paddleocr_ncnn').new(t) end
local function pic(w, h) local i = image.new(w, h) for x = 0, w - 1 do for y = 0, h - 1 do i:set_color(x, y, (x * 2 + 20) << 16 | (x * 2 + 60) << 8 | (255 - x * 2)) end end return i end local X, Z, V = pic(40, 48), pic(10, 48), pic(100, 30) I = picture(64, 64)
-- lines from the top down, those at most 10 pixels apart from the left
for m, R in ipairs { { { 40, 2, 60, 10 }, { 4, 11, 24, 19 }, { 40, 22, 60, 30 }, { 4, 32, 24, 40 }, { 40, 43, 60, 51 }, { 4, 54, 24, 62 } }, { { 46, 2, 60, 10 }, { 24, 10, 38, 18 }, { 4, 18, 18, 26 }, { 46, 34, 60, 42 }, { 4, 42, 18, 50 }, { 24, 50, 38, 58 } } } do detm(D .. 'boxes', R) local o = N { det_db_unclip_ratio = 0.01 } for _, d in ipairs(o:detect(image.new(64, 64))) do print(m, d.x, d.y, d.w, d.h) end o:close() end is('nz1', [==[
1 3 10 21 9
1 39 1 21 9
1 3 31 21 9
1 39 21 21 9
1 39 42 21 9
1 3 53 21 9
2 45 1 15 9
2 3 17 15 9
2 23 9 15 9
2 3 41 15 9
2 45 33 15 9
2 23 49 15 9]==])
for m, R in ipairs { { { 40, 2, 60, 22 }, { 4, 14, 24, 34 } }, { { 40, 2, 60, 32 }, { 4, 20, 24, 50 } }, { { 40, 2, 60, 6 }, { 4, 8, 24, 12 } } } do detm(D .. 'boxes', R) local o = N { det_db_unclip_ratio = 0.01 } for _, d in ipairs(o:detect(image.new(64, 64))) do print(m, d.x, d.y, d.w, d.h) end o:close() end is('nz2', [==[
1 39 1 21 21
1 3 13 21 21
2 39 1 21 31
2 3 19 21 31]==])
detm(D .. 'boxes', { { 34, 8, 58, 18, 0.9 }, { 6, 8, 28, 18, 0.8 }, { 6, 40, 40, 50, 0.7 }, { 20, 24, 60, 34, 0.6 } })
do local o = N {} local r = o:ocr(I) print(#r.lines, (r.text:gsub('c%d+', '.'):gsub('%.+', '.'):gsub('%c', function(c) return '\\' .. c:byte() end))) for _, l in ipairs(r.lines) do print(l.x, l.y, l.w, l.h, ('%.3f'):format(l.det_confidence)) end o:close() is('nt_two', [==[
4 .\10.\10.\10.
0 2 33 21 0.800
28 2 35 21 0.900
14 18 50 21 0.600
0 34 45 21 0.700]==]) end
do local _ENV = setmetatable({ print = print }, { __index = _ENV }) local o = N {} print(sh(o.rec_config)) print(#o.charset) o:close() for _, t in ipairs { { rec_image_height = 32 }, { rec_height = 32 }, { rec_min_width = 64 }, { rec_max_width = 80 }, { rec_bucket_width = false }, { rec_bucket_width_stride = 32 } } do local n = next(t) o = N(t) print(n, #o:recognize_line(X).indices, #o:recognize_line(Z).indices, #o:recognize_line(V).indices, sh(o.rec_config)) o:close() end is('np1', [==[
{apply_softmax=false bucket_width=true bucket_width_stride=16 image_height=48 max_width=960 min_width=16 values_are_probabilities=true}
1003
rec_image_height 96 48 336 {apply_softmax=false bucket_width=true bucket_width_stride=16 image_height=32 max_width=960 min_width=16 values_are_probabilities=true}
rec_height 96 48 336 {apply_softmax=false bucket_width=true bucket_width_stride=16 image_height=32 max_width=960 min_width=16 values_are_probabilities=true}
rec_min_width 192 74 480 {apply_softmax=false bucket_width=true bucket_width_stride=16 image_height=48 max_width=960 min_width=64 values_are_probabilities=true}
rec_max_width 144 48 240 {apply_softmax=false bucket_width=true bucket_width_stride=16 image_height=48 max_width=80 min_width=16 values_are_probabilities=true}
rec_bucket_width 120 48 480 {apply_softmax=false bucket_width=false bucket_width_stride=16 image_height=48 max_width=960 min_width=16 values_are_probabilities=true}
rec_bucket_width_stride 192 74 480 {apply_softmax=false bucket_width=true bucket_width_stride=32 image_height=48 max_width=960 min_width=16 values_are_probabilities=true}]==]) end
do local _ENV = setmetatable({ print = print }, { __index = _ENV }) local o = N { use_space_char = false, rec_apply_softmax = true, rec_values_are_probabilities = false } print(#o.charset, sh(o.rec_config)) local r = o:recognize_line(X) print(r.confidence, o:recognize_line(X, { return_text_only = true })) o:close() o = N {} print(o:recognize_line(X).confidence) local a, b = o:ocr(I, { return_stats = true }) print(sh(b)) local k = {} for n, v in pairs(a) do k[#k + 1] = n .. ':' .. type(v) end table.sort(k) print(table.concat(k, ' ')) print(a.stats and sh(a.stats)) is('np2', [==[
1002 {apply_softmax=true bucket_width=true bucket_width_stride=16 image_height=48 max_width=960 min_width=16 values_are_probabilities=false}
0.0031785801075889 c360c362c365c367c369c371c373c376c378c380c382c384c386c389c391c393c395c397c399c402c404c406c408c410c413c415c417c419c421c423c426c428c430c432c434c437c439c441c443c445c447c450c452c454c456c458c460c462c413c415c417c419c421c423c426c428c430c432c434c437c439c441c443c445c447c450c452c454c456c458c460c463c465c467c469c471c474c476c478c480c482c484c487c489c491c493c495c498c500c502c504c506c508c511c513c515c668c666c664c661c659c657c655c653c650c648c646c644c642c640c637c635c633c631c629c626c624c622c620c618c616c613c611c609c607c605c603c600c598c596c594c592c589c587c585c583c581c579c576c574c572c570c568c566
-0.0015363117013799
nil
lines:table stats:table text:string
{det={count=4} rec={batch_count=0 enabled=false run_count=4 single_count=4 total_detections=4}}]==]) end
do local _ENV = setmetatable({ print = print }, { __index = _ENV }) for i, t in ipairs { { rec_apply_softmax = true }, { rec_values_are_probabilities = false }, { rec_values_are_probabilities = false, rec_apply_softmax = false }, { det_db_thresh = 0.4, det_db_box_thresh = 0.75, det_db_unclip_ratio = 1, det_db_use_dilate = true, det_use_polygon_score = false, max_side_len = 100 } } do local o = N(t) local r = o:recognize_line(X) print(i, r.confidence, #r.indices) if i == 4 then print(sh(o.det_config)) for _, d in ipairs(o:detect(I)) do print(d.x, d.y, d.w, d.h, d.confidence) end end o:close() end is('np3', [==[
1 0.0031785801075889 144
2 0.0 144
3 0.0 144
4 -0.0015363117013799 144
{det_db_box_thresh=0.75 det_db_thresh=0.4 det_db_unclip_ratio=1 det_db_use_dilate=true det_use_polygon_score=false max_side_len=100}
2 4 30 18 0.80000001192093
30 4 32 18 0.89999997615814]==]) end
for _, f in ipairs { D .. 'boxes.param', D .. 'boxes.bin', T } do os.remove(f) end sys.log('OPTIONS OK')
