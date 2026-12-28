-- How yolo_ncnn and paddleocr_ncnn prepare the picture and where they put the answer: models that give their own input back (echo, echo_cls, echo_rec of models.py), asked of the original (1.3.8-20261225) on
-- 28 Dec 2026. Each line that a question printed there is made again here; the number is the sum of all its lines. The original gives no cx, cy with a plain detection; ours are there as in yolo_onnx.
local D, T = file.currentdir() .. '/ncnn/', file.currentdir() .. '/ncnn/prep_dict.txt'
local out = {} local function print(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end out[#out + 1] = table.concat(t, ' ') end
local function is(name, want) local s, a = table.concat(out, '\n'), 5381 for i = 1, #s do a = (a * 33 + s:byte(i)) & 0xffffffff end if a ~= want then error(name .. ' differs:\n' .. s, 2) end out = {} end
local function picture(w, h) local m = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do m:set_color(x, y, ((x * 7 + y * 3) % 256) << 16 | ((y * 9 + x * 2 + 40) % 256) << 8 | (255 - x * 5 - y) % 256) end end return m end
local function detector(name, side, task) return require('yolo_ncnn').new { param_path = D .. name .. '.param', model_path = D .. name .. '.bin', input_width = side, input_height = side, task = task } end
local function reader(det) return require('paddleocr_ncnn').new { rec_param_path = D .. 'echo_rec.param', rec_model_path = D .. 'echo_rec.bin', dict_path = T, det_param_path = det and D .. det .. '.param', det_model_path = det and D .. det .. '.bin' } end
do local d = {} for i = 1, 1001 do d[i] = 'c' .. i end file.writes(T, table.concat(d, '\n') .. '\n') end
-- letterbox for detectors, stretched for `classify`
local function detect(w, h) local y = detector('echo', 16) local r = y:detect(picture(w, h), { confidence = 0.0001, iou = 0.99, max_det = 3000 }) print(#r, r[1] and table.concat(r[1].box, ','))
local v = {} for _, d in ipairs(r) do local x, z = d.cx * 16 / w, d.cy * 16 / w if h > w then x, z = d.cx * 16 / h, d.cy * 16 / h end v[#v + 1] = { x, z, d.score } end
local ox, oy = math.max(0, (16 - 16 * w / math.max(w, h)) / 2), math.max(0, (16 - 16 * h / math.max(w, h)) / 2) local t = {} for _, d in ipairs(v) do local k = math.floor((d[1] + ox - 1) / 0.29 + 0.5) + 48 * math.floor((d[2] + oy - 5) / 0.4 + 0.5) t[k] = d[3] end
for c = 0, 2 do for q = 0, 15 do local o = {} for x = 0, 15 do local s = t[c * 256 + q * 16 + x] o[#o + 1] = s and ('%.1f'):format(s * 255) or '-' end print(table.concat(o, ' ')) end end y:close() end
detect(32, 16) is('ny_wide2', 2095388021)
detect(100, 60) is('ny_big2', 3493441039)
local function classify(w, h) local y = detector('echo_cls', 8, 'classify') local r = y:classify(picture(w, h), { topk = 192 }) print(#r.classes) local t = {} for _, d in ipairs(r.classes) do t[d.class_id] = d.value end
for c = 0, 2 do for q = 0, 7 do local o = {} for x = 0, 7 do local s = t[c * 64 + q * 8 + x] o[#o + 1] = s and ('%.2f'):format(s * 255) or '-' end print(table.concat(o, ' ')) end end y:close() end
classify(32, 16) is('nc_wide', 1563566764)
-- places: plain detections have 64 bits and 0.0 at the edge, those of `track` and of keypoints 32
local function box(d) return ('%d:%.2f['):format(d.class_id, d.score) .. table.concat(d.box, ',') .. ']' end
do local y = detector('det', 64) for _, s in ipairs { { 64, 64 }, { 128, 64 }, { 50, 90 } } do local r = y:detect(image.new(s[1], s[2])) print(s[1], #r) for _, d in ipairs(r) do print(box(d), d.width, d.row_index) end end y:close() is('nk_det', 918766072) end
do local y = detector('det', 64) for _, s in ipairs { { 64, 64 }, { 128, 64 }, { 50, 90 } } do local r = y:track(image.new(s[1], s[2])) print(s[1], #r) for _, d in ipairs(r) do print(box(d), d.cx, d.width, d.row_index) end end y:close() is('nk_track', 3384039037) end
do local y = detector('pose', 64, 'pose') for _, s in ipairs { { 64, 64 }, { 128, 64 }, { 50, 90 } } do local r = y:predict(image.new(s[1], s[2])) print(s[1], #r) for _, d in ipairs(r) do print(box(d), d.cx, d.width, d.row_index) end end y:close() is('nk_pose', 4091704538) end
do local y = detector('pose', 64, 'pose') for _, s in ipairs { { 64, 64 }, { 128, 64 }, { 50, 90 } } do local r = y:detect(image.new(s[1], s[2])) print(s[1], #r) for _, d in ipairs(r) do print(box(d), d.cx, d.width, d.row_index) end end y:close() is('nk_posed', 4091704538) end
do local y = detector('det', 64, 'obb') for _, s in ipairs { { 64, 64 }, { 128, 64 }, { 50, 90 } } do local r = y:predict(image.new(s[1], s[2])) print(s[1], #r) for _, d in ipairs(r) do print(box(d), d.cx, d.width, d.row_index) end end y:close() is('nk_obb', 2463619895) end
-- one line of text: 48 rows, as wide as the next multiple of the stride
local function pic(w, h) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, (x * 2 + 20) << 16 | (x * 2 + 60) << 8 | (255 - x * 2)) end end return i end
local function line(w, h) local o = reader() local r = o:recognize_line(picture(w, h)) local v = {} for i, k in ipairs(r.indices) do v[i] = ('%.0f'):format((-3 + 0.006 * (k - 1)) * 127.5 + 127.5) end print(#v, table.concat(v, ' ')) o:close() end
line(40, 48) is('nr_40', 2510091940)
line(100, 30) is('nr_wide', 2658473136)
line(10, 48) is('nr_10', 773008713)
do local o = reader() for _, s in ipairs { { 17, 50 }, { 18, 52 }, { 16, 48 }, { 32, 48 }, { 33, 48 }, { 48, 47 }, { 1, 50 }, { 60, 30 }, { 100, 50 }, { 50, 24 } } do local r = o:recognize_line(pic(s[1], s[2])) print(s[1], s[2], #r.indices) end o:close() is('nr_sizes', 2643545511) end
do local o = reader() o.rec_config.bucket_width = false for _, s in ipairs { { 17, 50 }, { 18, 52 }, { 33, 48 } } do print(s[1], s[2], #o:recognize_line(pic(s[1], s[2])).indices) end o.rec_config.bucket_width = true o.rec_config.bucket_width_stride = 10 for _, s in ipairs { { 17, 50 }, { 33, 48 } } do print(s[1], s[2], #o:recognize_line(pic(s[1], s[2])).indices) end o:close() is('nr_nob', 1700841074) end
do local o = reader('ocrdet') local r = o:ocr(picture(64, 64)) for _, l in ipairs(r.lines) do local v = {} for n in l.text:gmatch('c(%d+)') do v[#v + 1] = ('%.0f'):format((-3 + 0.006 * (n - 1)) * 127.5 + 127.5) end print(l.x, l.y, l.w, l.h, #v, table.concat(v, ' ')) end o:close() is('nr_ocr', 3027148359) end
os.remove(T) sys.log('PREP OK')
