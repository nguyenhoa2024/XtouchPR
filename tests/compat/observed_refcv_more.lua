-- Pictures, marks, colours, positions, boxes and texts of the recognizers: what 1.3.8-20261225111225 answered on 28 Dec 2026.
-- "?" = run but not compared: needs Vision or onnxruntime, file of the phone, and what is different on purpose (load_pixels_data reads B, G, R, A here; dm_find_str says more).
D = (file.currentdir() == '/' and XXT_LOG_PATH or file.currentdir()) .. '/'       -- on the phone the current folder is /, in the original too
local LAZY = {} local E = setmetatable({}, { __index = function(t, k) local f = LAZY[k] if f then f(t) return rawget(t, k) end return _G[k] end }) local cv = require('image.cv') E.cv, E.image = cv, setmetatable({ cv = cv }, { __index = image })
local function num(v) if math.type(v) == 'integer' then return tostring(v) end local s = ('%.5g'):format(v) return 'f:' .. (s == '-0' and '0' or s) end
local function fnv(s) local h = 2166136261 for i = 1, #s do h = ((h ~ s:byte(i)) * 16777619) & 0xffffffff end return ('%08x'):format(h) end
local function matrix(m)      -- whole numbers: a hash of the bytes; others: eight values and the sum, five digits
  local k = tostring(m):gsub('^cv%.mat', '') local d = m:depth() local b = m:bytes()
  if d ~= 'float32' and d ~= 'float64' then local s = 0 if d == 'uint8' then for i = 1, #b do s = s + b:byte(i) end end return k .. ' ' .. fnv(b) .. (d == 'uint8' and ' sum ' .. s or '') end
  local f, z = d == 'float32' and '<f' or '<d', d == 'float32' and 4 or 8 local n, s, o = #b // z, 0, {} local step = math.max(1, n // 8)
  for i = 0, n - 1 do local v = string.unpack(f, b, i * z + 1) s = s + v if i % step == 0 and #o < 9 then o[#o + 1] = num(v):sub(3) end end return k .. ' ' .. table.concat(o, ' ') .. ' sum ' .. ('%.4g'):format(s) end
local function picture(p) local w, h = p:size() local t = {} for y = 0, h - 1 do for x = 0, w - 1 do t[#t + 1] = ('%06x'):format(p:get_color(x, y) & 0xffffff) end end return ('image %dx%d %s'):format(w, h, fnv(table.concat(t))) end
local function S(v, d) d = d or 0 local t = type(v)
  if t == 'number' then return num(v) end if t == 'string' then if #v > 300 then return 'str#' .. #v .. ' ' .. fnv(v) end return (('%q'):format(v):gsub('\\\n', '\\n'):gsub('\r', '\\r')) end
  if t == 'userdata' then if cv.is(v) and cv.type(v) == 'cv.mat' then return matrix(v) end if image.is(v) then return picture(v) end return (tostring(v):gsub('0x%x%x%x%x%x%x%x%x+', 'PTR')) end
  if t == 'table' then if d > 4 then return '{...}' end local k, o, n = {}, {}, #v for i = 1, math.min(n, 12) do o[i] = S(v[i], d + 1) end if n > 12 then o[13] = '#' .. n end
    for a in pairs(v) do if not (math.type(a) == 'integer' and a >= 1 and a <= n) then k[#k + 1] = a end end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for _, a in ipairs(k) do o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' end
  if t == 'function' then return 'function' end return tostring(v) end
local function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
local function ask(e) return R(pcall(assert(load("return " .. e, nil, "t", E)))) end
-- pictures and matrices made here, each only when an expression names it: P 24x18 in colour, M C its matrices (4 and 3 channels), G G2 grey, B black and white, F F2 numbers, K kernel
do
  local function pic(w, h, k) local p = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do p:set_color(x, y, ((x * 11 + y * 7 * k) % 256) << 16 | ((x * x + y * 5) % 256) << 8 | ((x * y * k) % 256)) end end return p end
  E.pic = pic
  local T = cv.mat.from_table
  local make = {
    P = function() return pic(24, 18, 1) end, P2 = function() return pic(24, 18, 3) end, M = function() return cv.from_image(E.P) end, C = function() return cv.cvt_color(E.M, 'BGRA2BGR') end, G = function() return cv.cvt_color(E.M, 'BGRA2GRAY') end, G2 = function() return cv.cvt_color(cv.from_image(E.P2), 'BGRA2GRAY') end,
    B = function() local q = {} for y = 0, 17 do for x = 0, 23 do q[#q + 1] = (x >= 3 and x < 10 and y >= 2 and y < 9 or x >= 13 and x < 21 and y >= 6 and y < 15 or x == 1 and y > 12) and 255 or 0 end end return T(18, 24, 'uint8', q) end,
    F = function() return E.G:astype('float32') end, F2 = function() return E.G2:astype('float32') end, K = function() return cv.get_structuring_element('cross', 3, 3) end,
    A = function() return T(2, 3, 'float64', { 0.9, 0.2, 1, -0.2, 0.9, 3 }) end, Q = function() return T(3, 3, 'float64', { 1, 0.1, 1, 0, 0.9, 2, 0.001, 0, 1 }) end,
    X = function() return T(3, 4, 'float32', { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 }) end, Y = function() return T(3, 4, 'float32', { 3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5, 8 }) end }
  for k, f in pairs(make) do LAZY[k] = function(t) rawset(t, k, f()) end end
  E.t4, E.b4 = { { x = 0, y = 0 }, { x = 9, y = 1 }, { x = 7, y = 9 }, { x = 1, y = 6 } }, { { x = 1, y = 1 }, { x = 14, y = 1 }, { x = 12, y = 11 }, { x = 0, y = 9 } } E.t3, E.b3 = { { x = 0, y = 0 }, { x = 5, y = 0 }, { x = 0, y = 5 } }, { { x = 1, y = 1 }, { x = 6, y = 2 }, { x = 1, y = 7 } }
  E.t6 = { { 0, 0 }, { 9, 1 }, { 12, 6 }, { 7, 9 }, { 1, 6 }, { 3, 8 } } E.r1, E.r2 = { center = { x = 5, y = 5 }, size = { width = 6, height = 4 }, angle = 0 }, { center = { x = 7, y = 6 }, size = { width = 6, height = 4 }, angle = 30 }
end
function LAZY.mark(t) local p = image.new(100, 100) p:replace_color(0, 0xffffffff) for y = 20, 79 do for x = 20, 79 do local r, c = (y - 20) // 10, (x - 20) // 10 local on = r > 0 and r < 5 and c > 0 and c < 5 and (({ '1011', '0101', '0011', '0010' })[r]):sub(c, c) == '1' p:set_color(x, y, on and 0xffffff or 0) end end t.mark = p end
do local function frame(dx, dy) local q = {} for y = 0, 59 do for x = 0, 79 do local a, b = x - dx, y - dy q[#q + 1] = math.floor(128 + 60 * math.sin(a * 0.31) * math.cos(b * 0.23) + 50 * math.sin((a + 2 * b) * 0.11)) end end return cv.mat.from_table(60, 80, 'uint8', q) end
function LAZY.Ta(t) t.Ta = frame(0, 0) end function LAZY.Tb(t) t.Tb = frame(2, 1) end end
do local function noise(w, h, ch, seed, dx, dy) local q = {} for y = 0, h - 1 do for x = 0, w - 1 do for c = 1, ch do local a, b = x + dx, y + dy local v = (a * 73856093 ~ b * 19349663 ~ c * 83492791 ~ seed) & 0xffffffff v = (v ~ v >> 13) * 1274126177 & 0xffffffff q[#q + 1] = (v ~ v >> 16) & 255 end end end return cv.mat.from_table(h, w, 'uint8C' .. ch, q) end
E.noise = noise end
-- one object of each kind, made when first named, with default options
function LAZY.W(t) local q = {} for y = 0, 119 do for x = 0, 159 do q[#q + 1] = ((x // 13 + y // 11) * 73 + (x // 29) * (y // 23) * 41) % 200 + 20 end end t.W = cv.mat.from_table(120, 160, 'uint8', q) end
function LAZY.DISC(t) local q = {} for y = 0, 119 do for x = 0, 159 do q[#q + 1] = ((x - 40) ^ 2 + (y - 35) ^ 2 < 150 or (x - 110) ^ 2 + (y - 80) ^ 2 < 260) and 0 or 255 end end t.DISC = cv.mat.from_table(120, 160, 'uint8', q) end
function LAZY.WIN(t) t.WIN = cv.resize(E.W, 64, 128) end
function LAZY.ORB(t) t.ORB = cv.features2d.orb() end function LAZY.BLOB(t) t.BLOB = cv.features2d.simple_blob_detector() end function LAZY.HOG(t) t.HOG = cv.objdetect.hog_descriptor() end function LAZY.BF(t) t.BF = cv.features2d.bf_matcher() end
function LAZY.MOG(t) t.MOG = cv.video.background_subtractor_mog2() end function LAZY.QD(t) t.QD = cv.objdetect.qr_code_detector() end 
do local CELLS = { '#######..#.##.#######', '#.....#.##.#..#.....#', '#.###.#.##..#.#.###.#', '#.###.#..#.#..#.###.#', '#.###.#.#...#.#.###.#', '#.....#.#..##.#.....#', '#######.#.#.#.#######', '........#####........', '##.#..##.##...###.##.', '...#.#.####...###..##', '#.#..##..##.#..#.##.#',  '.##.##.#####..#.##.##', '###.#.##..#.##.##....', '........#.##......#.#', '#######.#.....######.', '#.....#..####..#....#', '#.###.#....#.#.....#.', '#.###.#.###....######', '#.###.#..#..#.#.#.#.#', '#.....#.#..#.#.......', '#######.##..#.##.#.#.' } function LAZY.QR(t) local q = {} for y = 0, 159 do for x = 0, 159 do local r = CELLS[(y - 17) // 6 + 1] local a = (x - 17) // 6 + 1 q[#q + 1] = r and a > 0 and r:sub(a, a) == '#' and 0 or 255 end end t.QR = cv.mat.from_table(160, 160, 'uint8', q) end end
function LAZY.QP(t) t.QP = select(2, E.QD:detect_and_decode(E.QR)) end
function LAZY.VW(t) t.VW = cv.videoio.open_writer(D .. 'cb_refcv_v.avi', 'MJPG', 10, 24, 18) end function LAZY.VC(t) t.VC = cv.videoio.open_file(D .. 'cb_refcv_v.avi') end
local function square(p, x0) for y = 20, 39 do for x = x0, x0 + 19 do p:set_color(x, y, 0xffffff) end end return p end
function LAZY.full(t) t.full = image.new(120, 60) t.full:replace_color(0, 0xff335577) end function LAZY.gapped(t) t.gapped = square(E.full:copy(), 70) end function LAZY.piece(t) t.piece = square(image.new(30, 60), 5) end
function LAZY.GL(t) local p = image.new(8, 9) for i, r in ipairs { '........', '..###...', '.#...#..', '.#...#..', '.#####..', '.#...#..', '.#...#..', '........', '........' } do for x = 1, 8 do p:set_color(x - 1, i - 1, r:sub(x, x) == '#' and 0xffffff or 0) end end t.GL = p end
function LAZY.MD(t) t.MD = matrix_dict.load_string(E.GL:to_matrix('A')) end
function LAZY.UM(t) t.UM = screen.compile { { { 3, 4, 0x123456 } }, { { 3, 4, E.P:get_color(3, 4) & 0xffffff }, { 5, 6, E.P:get_color(5, 6) & 0xffffff } } } end
function LAZY.DEC(t) t.DEC = coreml.create_decoder { task = 'detect' } end function LAZY.TR(t) t.TR = coreml.tracker() end
function LAZY.CO(t) t.CO = color.new(0x112233) end function LAZY.PO(t) t.PO = pos.new(3, 4, 0x112233) end
E.mt = getmetatable E.set = function(o, k, v) o[k] = v return tostring(o) end
E.after = function(o, m, ...) local r = R(true, o[m](o, ...)) return r, o end
function LAZY.OC(t) t.OC = image.new(120, 90):apple_ocr({ async = true }) end function LAZY.RQ(t) t.RQ = image.new(120, 90):detect_rectangles({ async = true }) end
E.wait = function(o) for i = 1, 60 do if o:is_done() then return true end sys.msleep(50) end return false end
E.plain = function(ok, e) return ok, ok and e or tostring(e):gsub('^%[string.-%]:%d+: ', '') end
for _, n in ipairs { 'yolo_backend_common', 'ncnn', 'paddleocr_ncnn', 'yolo_ncnn', 'yolo_coreml', 'yolo_onnx', 'yolo_profile_runtime', 'ddddocr', 'captcha_recognizer', 'sz' } do LAZY[n] = function(t) rawset(t, n, require(n)) end end -- LAZY.ncnn
E.DD = D:gsub('/$', '') E.NAME = E.DD:match('[^/]+$') E.short = function(p) return type(p) == 'string' and p:sub(1, #D) == D and p:sub(#D + 1) or p end
function LAZY.BOX(t) t.BOX = image.new(80, 60) for y = 15, 44 do for x = 20, 59 do t.BOX:set_color(x, y, 0xffffff) end end end
function LAZY.BOX2(t) t.BOX2 = E.BOX:copy() for y = 5, 34 do for x = 5, 34 do t.BOX2:set_color(x, y, 0x808080) end end end
function LAZY.WP(t) t.WP = cv.to_image(E.noise(200, 160, 3, 5, 0, 0)) end
E.tiny = function(n) local a, b = cv.mat.zeros(n, n), cv.mat.zeros(n, n) for y = 0, n - 1 do for x = 0, n - 1 do local v = (x * 37 + y * 91 + x * x * y * 13) % 200 a:set(y, x, v) b:set((y + (n > 2 and 1 or 0)) % n, x, v) end end return cv.imgproc.phase_correlate(a, b) end
-- where a module of the original lies is not compared
local function plain(s) return (s:gsub('/var/mobile/Media/1ferver/lua/[%w_]+%.lua:%d+: ', ''):gsub('"[%w_]+%.lua:%d+: ', '"'):gsub('/var/mobile/Media/1ferver/log/', '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>')) end
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = ask(e) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
yolo_coreml.supported_tasks() => {"detect", "seg", "pose", "obb", "track", "classify"}
yolo_ncnn.supported_tasks() => {"detect", "seg", "pose", "obb", "track", "classify"}
yolo_onnx.supported_tasks() => {"detect", "seg", "pose", "obb", "track", "classify"}
yolo_profile_runtime.supported_tasks() => {"detect", "seg", "pose", "obb", "track", "classify"}
yolo_ncnn.version() => "0.1.0"
yolo_ncnn.backend_version() => "1.0.20260526"
yolo_ncnn.has_vulkan() => false
paddleocr_ncnn.version() => "0.1.0"
paddleocr_ncnn.backend_version() => "1.0.20260526"
paddleocr_ncnn.has_vulkan() => false
ncnn.has_vulkan() => false
ncnn.gpu_count() => 0
ncnn.exp(ncnn.mat('float32', { 3 }, { 0, 1, -2 })):to_table() => {f:1, f:2.7183, f:0.13534}
ncnn.clamp(ncnn.mat('float32', { 3 }, { 0, 1, -2 }), -1, 0.5):to_table() => {f:0, f:0.5, f:-1}
ncnn.matmul(ncnn.mat('float32', { 2, 2 }, { 1, 2, 3, 4 }), ncnn.mat('float32', { 2, 1 }, { 5, 6 })):to_table() => {f:17, f:39}
ncnn.xyxy_to_xywh(ncnn.mat('float32', { 1, 4 }, { 2, 4, 8, 14 })):to_table() => {f:5, f:9, f:6, f:10}
ncnn.xywh_to_xyxy(ncnn.mat('float32', { 1, 4 }, { 5, 9, 6, 10 })):to_table() => {f:2, f:4, f:8, f:14}
ncnn.clip_boxes(ncnn.mat('float32', { 1, 4 }, { -5, 4, 30, 14 }), 20, 10):to_table() => {f:0, f:4, f:20, f:10}
ncnn.tensor_from_bytes('float32', { 2 }, string.pack('<ff', 1, 2)):to_table() => {f:1, f:2}
ncnn.tensor_from_image(image.new(8, 6):replace_color(0, 0xff336699), { width = 2, height = 2 }):to_table() => {f:51, f:51, f:51, f:51, f:102, f:102, f:102, f:102, f:153, f:153, f:153, f:153}
ncnn.mat_from_images({ image.new(4, 2):replace_color(0, 0xff336699), image.new(4, 2) }, { width = 2, height = 1 }):to_table() => {f:51, f:51, f:102, f:102, f:153, f:153, f:0, f:0, f:0, f:0, f:0, f:0}
ncnn.mat_from_quad(P, { { x = 2, y = 2 }, { x = 20, y = 2 }, { x = 20, y = 15 }, { x = 2, y = 15 } }, { width = 3, height = 2 }):to_table() => {f:83, f:149, f:215, f:128, f:194, f:100, f:44, f:134, f:40, f:77, f:167, f:73, #18}
ncnn.mat_from_quads(P, { { { x = 2, y = 2 }, { x = 20, y = 2 }, { x = 20, y = 15 }, { x = 2, y = 15 } } }, { width = 3, height = 2 }):to_table() => {f:83, f:149, f:215, f:128, f:194, f:100, f:44, f:134, f:40, f:77, f:167, f:73, #18}
ncnn.tensor_from_quad(P, { { x = 2, y = 2 }, { x = 20, y = 2 }, { x = 20, y = 15 }, { x = 2, y = 15 } }, { width = 3, height = 2 }):shape() => {3, 2, 3}
ncnn.tensor_from_quads(P, { { { x = 2, y = 2 }, { x = 20, y = 2 }, { x = 20, y = 15 }, { x = 2, y = 15 } } }, { width = 3, height = 2 }):shape() => {1, 3, 2, 3}
ncnn.decode_yolo(ncnn.mat('float32', { 1, 6, 3 }, { 10, 40, 41, 10, 40, 40, 8, 6, 6, 8, 6, 6, 0.9, 0.2, 0.1, 0.1, 0.8, 0.7 }), { confidence = 0.5, iou = 0.5 }) => {{box={f:6, f:6, f:14, f:14}, class_id=0, height=f:8, score=f:0.9, width=f:8, x1=f:6, x2=f:14, y1=f:6, y2=f:14}, {box={f:37, f:37, f:43, f:43}, class_id=1, height=f:6, score=f:0.8, width=f:6, x1=f:37, x2=f:43, y1=f:37, y2=f:43}}
ddddocr.available_colors() => {"black", "blue", "cyan", "gray", "green", "orange", "purple", "red", "white", "yellow"}
captcha_recognizer.version() => "0.1.3"
captcha_recognizer.providers() => ?
coreml.is_vision_request(5) => false
coreml.is_vision_request() => false
yolo_coreml.new({ task = 'bad' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_profile_runtime.lua:85: unsupported profile task: bad"
yolo_coreml.create({ compiled_model_path = '' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:148: compiled_model_path is required"
yolo_coreml.open({ compiled_model_path = '' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:148: compiled_model_path is required"
yolo_coreml.compile_model_cached('') => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:161: model_path is required"
ddddocr.slide_comparison(gapped, full) => {confidence=f:1, target={80, 30}, target_x=80, target_y=30}
ddddocr.slide_match(piece, gapped) => {confidence=f:1, target={80, 30}, target_x=80, target_y=30}
type(yolo_coreml.tracker({})) => "userdata"
sz.color.new(0x010203) => color (0x010203)(0x01, 0x02, 0x03)
sz.color.is(sz.color.new(5)) => true
sz.color.is('x') => false
yolo_coreml.compile_model_cached(D .. 'cb_refcv_none.txt') => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:167: model_path must end with .mlpackage or .mlmodel"
yolo_coreml.compile_model_cached('cb_refcv_none.txt') => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:167: model_path must end with .mlpackage or .mlmodel"
yolo_coreml.compile_model_cached('/cb_refcv_none') => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:167: model_path must end with .mlpackage or .mlmodel"
yolo_coreml.compile_model_cached(D .. 'cb_refcv_none.mlmodel') => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:170: model file not found: /var/mobile/Media/1ferver/log/cb_refcv_none.mlmodel"
yolo_coreml.compile_model_cached(D .. 'cb_refcv_none.mlpackage') => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:170: model file not found: /var/mobile/Media/1ferver/log/cb_refcv_none.mlpackage"
io.open(D .. 'cb_refcv_e.txt', 'w'):close() => true
yolo_coreml.compile_model_cached(D .. 'cb_refcv_e.txt') => ERR "/var/mobile/Media/1ferver/lua/yolo_coreml.lua:167: model_path must end with .mlpackage or .mlmodel"
file.remove('/var/mobile/Media/1ferver/log/cb_refcv_e.txt') => ?
color.is(color.new(5)) => true
color.is(5) => false
color.new(1, 2, 3) => color (0x010203)(0x01, 0x02, 0x03)
require('sz').color.new(0x010203) => color (0x010203)(0x01, 0x02, 0x03)
require('sz').color.is(require('sz').color.new(5)) => true
require('sz').color.is('x') => false
color(0x112233) => color (0x112233)(0x11, 0x22, 0x33)
color(17, 34, 51) => color (0x112233)(0x11, 0x22, 0x33)
color() => color (0x000000)(0x00, 0x00, 0x00)
CO + 1 => 1122868
CO - color.new(3) => 1122864
CO * 2 => 2245734
CO / 2 => 561433
CO // 7 => 160409
CO ^ 2 => 1260830299689
CO & 0xff => 51
CO | 0xff0000 => 16720435
CO ~ 0xffff => 1170892
CO << 4 => 17965872
CO >> 8 => 4386
~CO => 4293844428
-CO => 4293844429
#CO => 1122867
CO() => 1122867
CO == color.new(0x112233) => true
CO == color.new(1) => false
tostring(CO) => "color (0x112233)(0x11, 0x22, 0x33)"
set(CO, 'r', 255) => "color (0xff2233)(0xff, 0x22, 0x33)"
set(CO, 'x', 'abcdef') => "color (0xabcdef)(0xab, 0xcd, 0xef)"
set(CO, 'c', 0x010203) => "color (0x010203)(0x01, 0x02, 0x03)"
pos(3, 4) => pos (3, 4, 0x000000)
pos(3, 4, 5) => pos (3, 4, 0x000005)
tostring(PO) => "pos (3, 4, 0x112233)"
PO < pos.new(5, 6, 0) => false
PO > pos.new(5, 6, 0) => false
set(PO, 'x', 9) => "pos (9, 4, 0x112233)"
set(PO, 'g', 255) => "pos (9, 4, 0x11ff33)"
set(PO, 'c', 0x010203) => "pos (9, 4, 0x010203)"
image.type(P) => "image"
image.type(5) => nil
image.is_two_color_in_offset(0x102030, 0x122232, 0x020202) => true
image.is_two_color_in_offset(0x102030, 0x122232, 0x010101) => false
image.load_pixels_data(string.char(1, 2, 3, 255, 4, 5, 6, 255), 2, 1, 8) => ?
image.load_matrix(GL:to_matrix('A')) => image 8x9 24583505
GL:to_matrix('A') => "001F12090481F00000$A$0.0.16$9.8"
UM:match(P) => 2
UM:is_destroyed() => false
UM:destroy() => (none)
UM:is_destroyed() => true
coreml.multi_array_from_table({ 1, 2 }, { data_type = 'float32' }):is_text_tokenizer() => ERR "[string \"return coreml.multi_array_from_table({ 1, 2 }...\"]:1: attempt to index a nil value"
P:width() => 24
P:height() => 18
P:is_destroyed() => false
P:color_of_point(3, 4) => 4005132 , 255
P:is_color({ { 3, 4, P:get_color(3, 4) & 0xffffff } }) => true
P:is_color({ { 3, 4, 0x123456 } }) => false
P:copy():turn_upondown() => image 24x18 cf16b4b0
P:copy():turn_upsidedown() => image 24x18 cf16b4b0
after(P:copy(), 'turn_upondown') => "image 24x18 cf16b4b0" , image 24x18 cf16b4b0
P:copy():binarization({ { 0x400000, 0x400000 } }) => image 24x18 977ae825
P:copy():binarize({ { 0x400000, 0x400000 } }) => image 24x18 977ae825
P:copy():binarization(120) => image 24x18 34aa05e5
P:copy():binarize(120) => ERR "[string \"return P:copy():binarize(120)\"]:1: bad argument #1 to 'binarize' (table expected, got number)"
(tostring(P):gsub('0x%x+', 'PTR')) => "image: PTR"
(P:qr_scan()) => {}
P:copy():cv_binarization(120) => image 24x18 34aa05e5
P:copy():cv_binarize(120) => image 24x18 34aa05e5
P:cv_binarization_copy(120) => image 24x18 34aa05e5
P:cv_binarize_copy(120) => image 24x18 34aa05e5
P:cv_binaryzation_copy(120) => image 24x18 34aa05e5
P:cv_find_image_old(P:crop(4, 3, 14, 12)) => 4 , 3 , f:100
P:cv_find_polygon({ min_side_length = 3, max_side_length = 30, min_area = 5, max_area = 500 }) => {}
P:cv_resize_copy(12, 9) => image 12x9 b47a6200
P:cv_to_mat() => (24x18x4 uint8) 34adde55 sum 244708
MD:size() => 1
MD:copy():size() => 1
MD:add_with_string(GL:copy():turn_right():to_matrix('B')) => 1
MD:size() => 2
GL:dm_find_str(MD, 'A') => ?
MD:remove('A') => false
MD:size() => 2
MD:remove('B') => false
DEC:task() => "detect"
DEC:schema() => {angle_index=-1, apply_softmax=false, box_format="cxcywh", class_aware=true, class_start=4, classification_mode="auto", height_index=3, iou_threshold=f:0.45, objectness_index=-1, prediction_layout="auto", score_mode="class_only", score_threshold=f:0.25, task="detect", top_k=0, width_index=2, x_index=0, y_index=1}
DEC:decode(coreml.multi_array_from_table({ { 10, 10, 4, 4, 0.9, 0.1 }, { 30, 30, 6, 6, 0.2, 0.8 } }, { data_type = 'float32' }), { confidence = 0.5 }) => ERR "[string \"return DEC:decode(coreml.multi_array_from_tab...\"]:1: bad argument #1 to 'decode' (expected MLMultiArray)"
TR:state() => {}
TR:update({ { box = { 1, 1, 9, 9 }, score = 0.9, class_id = 0 } }, 1) => {{box={1, 1, 9, 9}, class_id=0, score=f:0.9, track_age=0, track_hits=1, track_id=1}}
TR:state() => {{age=0, box={f:1, f:1, f:9, f:9}, class_id=0, first_seen=1, hits=1, id=1, last_seen=1, score=f:0.9}}
TR:reset() => true
TR:state() => {}
TR:close() => true
(image.load_pixels_data(string.char(1, 2, 3, 255, 40, 50, 60, 255), 2, 1, 8)):get_color(0, 0) => ?
(image.load_pixels_data(string.char(1, 2, 3, 255, 40, 50, 60, 255), 2, 1, 8)):get_color(1, 0) => ?
(image.load_pixels_data(string.char(1, 2, 3, 0, 40, 50, 60, 128), 2, 1, 8)):get_color(0, 0) => ?
(image.load_pixels_data(string.char(1, 2, 3, 0, 40, 50, 60, 128), 2, 1, 8)):get_color(1, 0) => ?
(image.load_pixels_data(string.char(1, 2, 3, 255, 4, 5, 6, 255, 9, 9, 9, 9, 7, 8, 9, 255, 10, 11, 12, 255, 9, 9, 9, 9), 2, 2, 12)):get_color(0, 1) => ?
(image.load_pixels_data(string.char(1, 2, 3, 255, 4, 5, 6, 255, 9, 9, 9, 9, 7, 8, 9, 255, 10, 11, 12, 255, 9, 9, 9, 9), 2, 2, 12)):get_color(1, 1) => ?
(coreml.multi_array_from_table({ 1, 2 }, { shape = { 2 }, data_type = 'float32' })):to_table() => {f:1, f:2}
(select(2, coreml.multi_array_from_table({ 1, 2 }, { data_type = 'float32' }))) => "shape must be a table"
coreml.multi_array_from_table({ 1, 2 }, { shape = { 2 }, data_type = 'float32' }):is_text_tokenizer() => false
DEC:decode(coreml.multi_array_from_table({ { 10, 10, 4, 4, 0.9, 0.1 }, { 30, 30, 6, 6, 0.2, 0.8 } }, { shape = { 2, 6 }, data_type = 'float32' }), { confidence = 0.5 }) => {{box={f:8, f:8, f:12, f:12}, class_id=0, score=f:0.9}, {box={f:27, f:27, f:33, f:33}, class_id=1, score=f:0.8}}
wait(OC) => true
OC:is_done() => true
OC.is(OC) => true
OC.is(5) => false
OC:destroy() => (none)
plain(pcall(function() return OC:is_done() end)) => false , "calling 'is_done' on bad self (the apple_ocr_request_object has been destroyed)"
type((image.new(120, 90):apple_ocr())) => ?
wait(RQ) => true
RQ:is_done() => true
RQ.is(RQ) => true
RQ.is(5) => false
RQ:destroy() => (none)
plain(pcall(function() return RQ:is_done() end)) => false , "calling 'is_done' on bad self (the detect_rectangles_request_object has been destroyed)"
type((image.new(120, 90):detect_rectangles())) => ?
(function() local a = matrix_dict.load_string(GL:to_matrix('A')) a:add_with_dict(matrix_dict.load_string(GL:copy():turn_right():to_matrix('B'))) return a:size(), a:dump() end)() => 2 , "000044447C44443800$B$0.0.16$8.9\n001F12090481F00000$A$0.0.16$9.8"
matrix_dict.load_string(GL:to_matrix('A')):add_with_dict(matrix_dict.load_string(GL:copy():turn_right():to_matrix('B'))) => 1
matrix_dict.load_string(GL:to_matrix('A')):dump() => "001F12090481F00000$A$0.0.16$9.8"
yolo_backend_common.resolve_image_object(P) => image 24x18 c053a080
cv.core['repeat'](K, 2, 1) => (3x6x1 uint8) 6119f1b7 sum 10
cv['repeat'](K, 1, 2) => (6x3x1 uint8) ffabab37 sum 10
K['repeat'](K, 2, 2) => (6x6x1 uint8) 9160f779 sum 20
yolo_backend_common.shallow_copy_table({ 1, a = 2 }) => {1, a=2}
(function() local d = {} yolo_backend_common.copy_decoder_schema_overrides(d, { a = 1, b = 2 }, { 'a' }) return d end)() => {a=1}
(function() local d = { a = 5 } yolo_backend_common.copy_decoder_schema_overrides({ a = 1, b = 2 }, d, { 'a', 'b' }) return d end)() => {a=5}
(function() local d = {} yolo_backend_common.copy_decoder_schema_overrides(d, { decoder_schema = { a = 1, b = 2 } }, { 'a' }) return d end)() => {}
io.open(D .. 'cb_refcv_e.txt', 'w'):close() => true
short(yolo_backend_common.resolve_named_resource(D .. 'cb_refcv_e.txt')) => "cb_refcv_e.txt"
short(yolo_backend_common.resolve_named_resource(nil, { '/none', DD }, { 'cb_refcv_zz', 'cb_refcv_e.txt' })) => "cb_refcv_e.txt"
short(yolo_backend_common.resolve_named_resource('', { DD }, { 'cb_refcv_e.txt' }, true)) => "cb_refcv_e.txt"
short(yolo_backend_common.resolve_named_resource(nil, { DD, DD .. '/..' }, { NAME .. '/cb_refcv_e.txt', 'cb_refcv_e.txt' })) => "cb_refcv_e.txt"
yolo_backend_common.resolve_named_resource(nil, { DD }, { 'zz' }) => nil
yolo_backend_common.resolve_named_resource(nil, { DD }, { 'zz' }, false) => nil
yolo_backend_common.resolve_named_resource(nil, { DD }, { 'zz', 'yy' }, true) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:332: resource not found: zz or yy"
yolo_backend_common.resolve_named_resource('cb_refcv_e.txt', { DD }, { 'cb_refcv_e.txt' }) => ?
short(yolo_backend_common.resolve_label_path('K', { '/none', DD }, { k = 'cb_refcv_e.txt' })) => "cb_refcv_e.txt"
yolo_backend_common.resolve_label_path('k', { DD }, { k = 'none.txt' }) => nil
yolo_backend_common.resolve_label_path('cb_refcv_e.txt', { DD }, {}) => nil
yolo_backend_common.resolve_label_path('k', nil, { k = 'cb_refcv_e.txt' }) => nil
yolo_backend_common.resolve_label_path('k', {}, { k = D .. 'cb_refcv_e.txt' }) => nil
file.remove('/var/mobile/Media/1ferver/log/cb_refcv_e.txt') => ?
]=]
for _, f in ipairs { 'cb_refcv_a.png', 'cb_refcv_v.avi', 'cb_refcv_e.txt' } do os.remove(D .. f) end
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
