-- image.cv, cv.mat and the cv.vision objects: what 1.3.8-20261225111225 answered on 28 Dec 2026.
-- Small pictures made here (preamble); whole numbers by a hash of the bytes, others with five digits. "?" = run but not compared: no JPEG decoder on the PC, file of the phone, alpha kept unmultiplied here.
-- Left out: lines whose fifth digit hangs on the last bit of the arithmetic (shift of a picture to itself, spectra that are almost zero), one Lanczos picture.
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
image.cv.absdiff(G, G2) => (24x18x1 uint8) 8ef7bd1e sum 10895
image.cv.adaptive_threshold(G, 255, 'mean', 'binary', 5, 2) => (24x18x1 uint8) d61fab85 sum 65280
image.cv.adaptive_threshold(G, 200, 'gaussian', 'binary_inv', 7, 3) => (24x18x1 uint8) 16dd226d sum 24200
image.cv.add(G, G2) => (24x18x1 uint8) df6123f1 sum 83960
image.cv.add(C, { 10, 20, 30 }) => (24x18x3 uint8) d5cc30b3 sum 159878
image.cv.add_weighted(G, 0.5, G2, 0.3, 3) => (24x18x1 uint8) 30efdc97 sum 39642
image.cv.approx_poly_dp(t6, 2, true) => {{x=0, y=0}, {x=9, y=1}, {x=12, y=6}, {x=7, y=9}, {x=1, y=6}, {x=3, y=8}}
image.cv.arc_length(t6, true) => f:38.798
image.cv.arc_length(t6, false) => f:30.254
image.cv.aruco.detect_markers(mark, '4x4_50') => {{corners={{x=f:20, y=f:20}, {x=f:79, y=f:20}, {x=f:79, y=f:79}, {x=f:20, y=f:79}}, id=0}} , {{{x=f:50, y=f:41}, {x=f:58, y=f:40}, {x=f:59, y=f:48}, {x=f:51, y=f:49}}, {{x=f:39, y=f:40}, {x=f:49, y=f:39}, {x=f:50, y=f:49}, {x=f:40, y=f:50}}, {{x=f:29, y=f:30}, {x=f:39, y=f:29}, {x=f:40, y=f:39}, {x=f:30, y=f:40}}, {{x=f:73, y=f:64}, {x=f:74, y=f:73}, {x=f:65, y=f:74}, {x=f:65, y=f:66}}, {{x=f:31, y=f:56}, {x=f:39, y=f:60}, {x=f:39, y=f:69}, {x=f:30, y=f:68}}}
image.cv.bilateral_filter(G, 5, 50, 50) => (24x18x1 uint8) a5179f92 sum 47341
image.cv.binarization(P:copy(), 100) => image 24x18 b5903d85
image.cv.binarization_copy(P, 100) => image 24x18 b5903d85
image.cv.binarization_copy(P) => image 24x18 244ba9e5
image.cv.binarize(P:copy(), 100) => image 24x18 b5903d85
image.cv.binarize_copy(P, 100) => image 24x18 b5903d85
image.cv.binarize_copy(P) => image 24x18 244ba9e5
image.cv.binaryzation(P:copy(), 100) => image 24x18 b5903d85
image.cv.binaryzation_copy(P, 100) => image 24x18 b5903d85
image.cv.binaryzation_copy(P) => image 24x18 244ba9e5
image.cv.bitwise_and(G, B) => (24x18x1 uint8) f634f61c sum 13503
image.cv.bitwise_not(G) => (24x18x1 uint8) 1799b89c sum 62785
image.cv.bitwise_or(G, B) => (24x18x1 uint8) dabd53b7 sum 66002
image.cv.bitwise_xor(G, B) => (24x18x1 uint8) 8c1fe736 sum 52499
image.cv.blur(G, 3) => (24x18x1 uint8) 5653187b sum 47546
image.cv.blur(C, 5) => (24x18x3 uint8) 5ef52791 sum 135506
image.cv.bounding_rect(t6) => {height=10, width=13, x=0, y=0}
image.cv.box_points(r2) => {{x=f:3.4019, y=f:6.2321}, {x=f:5.4019, y=f:2.7679}, {x=f:10.598, y=f:5.7679}, {x=f:8.5981, y=f:9.2321}}
image.cv.calc_hist(G, { hist_size = 8 }) => (1x8x1 float32) 28 71 91 85 67 53 29 8 sum 432
image.cv.calc_hist(C, { hist_size = 4, channel = 1 }) => (1x4x1 float32) 138 138 86 70 sum 432
image.cv.calib3d.estimate_affine_2d(t3, b3) => (3x2x1 float64) 1 0 1 0.2 1.2 1 sum 4.4 , (1x3x1 uint8) 30ccbd42 sum 3
image.cv.calib3d.estimate_affine_partial_2d(t3, b3) => (3x2x1 float64) 1.05 -0.05 1 0.05 1.05 1.5 sum 4.6 , (1x3x1 uint8) 30ccbd42 sum 3
image.cv.calib3d.find_homography(t4, b4) => (3x3x1 float64) 1.9553 -0.49256 1 -0.077846 0.99387 1 0.037632 -0.045432 1 sum 5.371 , (1x4x1 uint8) 154df079 sum 4
image.cv.canny(G, 50, 100) => (24x18x1 uint8) 8c78abb2 sum 15555
image.cv.canny(C, 40, 90) => (24x18x1 uint8) e409739d sum 15810
image.cv.cart_to_polar(X, Y, true) => (4x3x1 float32) 3.1623 2.2361 5 4.1231 7.0711 10.817 7.2801 10 10.296 sum 96.93 , (4x3x1 float32) 71.561 26.567 53.136 14.038 44.99 56.317 15.948 36.864 29.054 sum 423.3
image.cv.cart_to_polar(X, Y) => (4x3x1 float32) 3.1623 2.2361 5 4.1231 7.0711 10.817 7.2801 10 10.296 sum 96.93 , (4x3x1 float32) 1.249 0.46368 0.9274 0.24501 0.78523 0.98291 0.27834 0.64339 0.50708 sum 7.388
image.cv.circle(G, 6, 6, 3, 255, -1) => (24x18x1 uint8) a0e904b5 sum 52552
image.cv.circle(C, 12, 9, 6, { 255, 128, 64 }, 2) => (24x18x3 uint8) 71718161 sum 143108
image.cv.clahe(G, 2, 2, 2) => (24x18x1 uint8) ae99e787 sum 54390
image.cv.compare(G, G2, 'gt') => (24x18x1 uint8) cc10a2b9 sum 45390
image.cv.compare(G, 100, 'le') => (24x18x1 uint8) 90524ca9 sum 52530
image.cv.compare_hist(G:calc_hist({ hist_size = 16 }), G2:calc_hist({ hist_size = 16 }), 'correl') => f:0.95932
image.cv.compare_hist(G:calc_hist({ hist_size = 16 }), G2:calc_hist({ hist_size = 16 }), 'chisqr') => f:16.778
image.cv.compare_hist(G:calc_hist({ hist_size = 16 }), G2:calc_hist({ hist_size = 16 }), 'bhattacharyya') => f:0.073907
image.cv.compare_image(P, P:copy()) => {}
image.cv.connected_components_with_stats(B, 8) => {centroids=(2x4x1 float64) 11.376 8.6013 6 5 16.5 10 1 15 sum 73.48, components={{area=306, centroid={x=f:11.376, y=f:8.6013}, height=18, label=0, left=0, top=0, width=24}, {area=49, centroid={x=f:6, y=f:5}, height=7, label=1, left=3, top=2, width=7}, {area=72, centroid={x=f:16.5, y=f:10}, height=9, label=2, left=13, top=6, width=8}, {area=5, centroid={x=f:1, y=f:15}, height=5, label=3, left=1, top=13, width=1}}, count=4, labels=(24x18x1 int32) 4570e777, stats=(5x4x1 int32) bb4d14ed}
image.cv.connected_components_with_stats(B, 4) => {centroids=(2x4x1 float64) 11.376 8.6013 6 5 16.5 10 1 15 sum 73.48, components={{area=306, centroid={x=f:11.376, y=f:8.6013}, height=18, label=0, left=0, top=0, width=24}, {area=49, centroid={x=f:6, y=f:5}, height=7, label=1, left=3, top=2, width=7}, {area=72, centroid={x=f:16.5, y=f:10}, height=9, label=2, left=13, top=6, width=8}, {area=5, centroid={x=f:1, y=f:15}, height=5, label=3, left=1, top=13, width=1}}, count=4, labels=(24x18x1 int32) 4570e777, stats=(5x4x1 int32) bb4d14ed}
image.cv.contour_area(t6) => f:65.5
image.cv.contour_area(t4, true) => f:53.5
image.cv.convert_scale_abs(F, 2, -100) => (24x18x1 uint8) a7a0c84a sum 53441
image.cv.convex_hull(t6) => {{x=12, y=6}, {x=7, y=9}, {x=3, y=8}, {x=1, y=6}, {x=0, y=0}, {x=9, y=1}}
image.cv.copy_make_border(G, 1, 2, 3, 4, 'constant', 77) => (31x21x1 uint8) 46cae9cb sum 64238
image.cv.copy_make_border(C, 2, 2, 2, 2, 'reflect101') => (28x22x3 uint8) ce2271c5 sum 182670
image.cv.copy_to(G, G2:clone(), B) => (24x18x1 uint8) 5eec7c5c sum 47375
image.cv.core.absdiff(G, G2) => (24x18x1 uint8) 8ef7bd1e sum 10895
image.cv.core.add(G, G2) => (24x18x1 uint8) df6123f1 sum 83960
image.cv.core.add_weighted(G, 0.5, G2, 0.3, 3) => (24x18x1 uint8) 30efdc97 sum 39642
image.cv.core.bitwise_and(G, B) => (24x18x1 uint8) f634f61c sum 13503
image.cv.core.bitwise_not(G) => (24x18x1 uint8) 1799b89c sum 62785
image.cv.core.bitwise_or(G, B) => (24x18x1 uint8) dabd53b7 sum 66002
image.cv.core.bitwise_xor(G, B) => (24x18x1 uint8) 8c1fe736 sum 52499
image.cv.core.cart_to_polar(X, Y, true) => (4x3x1 float32) 3.1623 2.2361 5 4.1231 7.0711 10.817 7.2801 10 10.296 sum 96.93 , (4x3x1 float32) 71.561 26.567 53.136 14.038 44.99 56.317 15.948 36.864 29.054 sum 423.3
image.cv.core.compare(G, G2, 'gt') => (24x18x1 uint8) cc10a2b9 sum 45390
image.cv.core.convert_scale_abs(F, 2, -100) => (24x18x1 uint8) a7a0c84a sum 53441
image.cv.core.copy_make_border(G, 1, 2, 3, 4, 'constant', 77) => (31x21x1 uint8) 46cae9cb sum 64238
image.cv.core.copy_to(G, G2:clone(), B) => (24x18x1 uint8) 5eec7c5c sum 47375
image.cv.core.count_non_zero(B) => 126
image.cv.core.divide(G, G2) => (24x18x1 uint8) 55b57d9e sum 449
image.cv.core.extract_channel(C, 1) => (24x18x1 uint8) 24fe7ac5 sum 46528
image.cv.core.find_non_zero(cv.threshold(G, 200, 255)) => {{x=22, y=0}, {x=22, y=1}, {x=15, y=3}, {x=15, y=4}, {x=15, y=5}, {x=14, y=6}, {x=15, y=6}, {x=14, y=7}, {x=14, y=8}, {x=13, y=9}, {x=14, y=9}, {x=13, y=10}, #29}
image.cv.core.flip(G, 'x') => (24x18x1 uint8) 8b54cb0c sum 47375
image.cv.core.hconcat({ G, G2 }) => (48x18x1 uint8) 8646e978 sum 96205
image.cv.core.in_range(G, 50, 100) => (24x18x1 uint8) 8859adcd sum 36210
image.cv.core.insert_channel(B, C:clone(), 0) => (24x18x3 uint8) 13164d13 sum 132898
image.cv.core.magnitude(X, Y) => (4x3x1 float32) 3.1623 2.2361 5 4.1231 7.0711 10.817 7.2801 10 10.296 sum 96.93
image.cv.core.mean(C) => {f:78.194, f:107.7, f:125.56, b=f:78.194, g=f:107.7, r=f:125.56}
image.cv.core.mean_std_dev(C) => {f:78.194, f:107.7, f:125.56, b=f:78.194, g=f:107.7, r=f:125.56} , {f:69.015, f:69.681, f:74.014, b=f:69.015, g=f:69.681, r=f:74.014}
image.cv.core.merge({ G, G2, B }) => (24x18x3 uint8) 693c1e4a sum 128335
image.cv.core.min_max_loc(G) => {max_loc={x=13, y=16}, max_val=f:246, min_loc={x=0, y=0}, min_val=f:0}
image.cv.core.multiply(G, G2, 0.01) => (24x18x1 uint8) 9f422b92 sum 55459
image.cv.core.norm(G, 'l2') => f:2546.8
image.cv.core.normalize(G, { alpha = 10, beta = 200, norm_type = 'minmax' }) => (24x18x1 uint8) 282221ea sum 40911
image.cv.core.perspective_transform(t4, Q) => {{x=f:1, y=f:2}, {x=f:10.01, y=f:2.8741}, {x=f:8.8381, y=f:10.03}, {x=f:2.5974, y=f:7.3926}}
image.cv.core.phase(X, Y, true) => (4x3x1 float32) 71.561 26.567 53.136 14.038 44.99 56.317 15.948 36.864 29.054 sum 423.3
image.cv.core.polar_to_cart(X, Y, true) => (4x3x1 float32) 0.99863 1.9997 2.9927 3.9994 4.981 5.9261 6.9957 7.9562 8.9658 sum 77.64 , (4x3x1 float32) 0.052336 0.034905 0.20927 0.06981 0.43578 0.93861 0.2443 0.83623 0.7844 sum 6.758
image.cv.core.reduce(F, 0, 'avg') => (24x1x1 float32) 42.5 60.778 89.444 128.61 178.39 125.56 116.22 148.06 sum 2632
image.cv.core['repeat'](X, 2, 3) => (12x6x1 float32) 1 2 7 12 1 2 7 12 sum 468
image.cv.core.rotate(G, '90_clockwise') => (18x24x1 uint8) 92fe2ae8 sum 47375
image.cv.core.set_to(G:clone(), 9, B) => (24x18x1 uint8) 17fd53fb sum 35006
image.cv.core.split(C) => {(24x18x1 uint8) 2f2a5aad sum 33780, (24x18x1 uint8) 24fe7ac5 sum 46528, (24x18x1 uint8) a5bf58b5 sum 54240}
image.cv.core.subtract(G, G2) => (24x18x1 uint8) a63da493 sum 4720
image.cv.core.sum(C) => {f:33780, f:46528, f:54240, b=f:33780, g=f:46528, r=f:54240}
image.cv.core.transform(t4, A) => {{x=f:1, y=f:3}, {x=f:9.3, y=f:2.1}, {x=f:9.1, y=f:9.7}, {x=f:3.1, y=f:8.2}}
image.cv.core.transpose(C) => (18x24x3 uint8) aedb634d sum 134548
image.cv.core.vconcat({ G, G2 }) => (24x36x1 uint8) 316ffdac sum 96205
image.cv.count_non_zero(B) => 126
image.cv.count_non_zero(G) => 431
image.cv.create_hanning_window(6, 5) => (6x5x1 float32) 0 0 0 0.6725 0 0.95106 0 0.6725 0 sum 7.43
image.cv.cvt_color(C, 'BGR2HSV') => (24x18x3 uint8) 82665d51 sum 169434
image.cv.cvt_color(C, 'BGR2GRAY') => (24x18x1 uint8) 5eec7c5c sum 47375
image.cv.cvt_color(C, 'BGR2YCrCb') => (24x18x3 uint8) be69033c sum 155211
image.cv.cvt_color(G, 'GRAY2BGRA') => (24x18x4 uint8) 8a0c49ce sum 252285
image.cv.detect_templates(P, {}) => {}
image.cv.dilate(G, K) => (24x18x1 uint8) c34b150f sum 58344
image.cv.dilate(B, K, 2) => (24x18x1 uint8) 187939f3 sum 69870
image.cv.distance_transform(B, 'l2', 3) => (24x18x1 float32) 0 0.955 0 0.955 0 0 0 0 sum 218.7
image.cv.distance_transform(B, 'l1', 3) => (24x18x1 float32) 0 1 0 1 0 0 0 0 sum 229
image.cv.distance_transform(B, 'l2', 5) => (24x18x1 float32) 0 1 0 1 0 0 0 0 sum 229
image.cv.divide(G, G2) => (24x18x1 uint8) 55b57d9e sum 449
image.cv.divide(G, 3) => (24x18x1 uint8) 3b2ee472 sum 15791
image.cv.draw_contours(G, b4, 255, 1) => (24x18x1 uint8) e1ec288d sum 54122
image.cv.draw_contours(G, t4, 200, -1) => (24x18x1 uint8) 50f6316f sum 57638
image.cv.equalize_hist(G) => (24x18x1 uint8) 654f8bd1 sum 55334
image.cv.erode(G, K) => (24x18x1 uint8) ae4b858f sum 36426
image.cv.erode(B, K, 2) => (24x18x1 uint8) 420b65ea sum 7395
image.cv.extract_channel(C, 1) => (24x18x1 uint8) 24fe7ac5 sum 46528
image.cv.features2d.akaze() => userdata: PTR
image.cv.features2d.bf_matcher() => userdata: PTR
image.cv.features2d.brisk() => userdata: PTR
image.cv.features2d.flann_matcher() => userdata: PTR
image.cv.features2d.orb() => userdata: PTR
image.cv.features2d.sift() => userdata: PTR
image.cv.features2d.simple_blob_detector() => userdata: PTR
image.cv.fill_poly(G, b4, 200) => (24x18x1 uint8) af5e7746 sum 61977
image.cv.find_contours(B, 'external', 'simple') => {{{x=1, y=13}, {x=1, y=17}}, {{x=13, y=6}, {x=13, y=14}, {x=20, y=14}, {x=20, y=6}}, {{x=3, y=2}, {x=3, y=8}, {x=9, y=8}, {x=9, y=2}}}
image.cv.find_contours(B, 'list', 'none') => {{{x=1, y=13}, {x=1, y=14}, {x=1, y=15}, {x=1, y=16}, {x=1, y=17}, {x=1, y=16}, {x=1, y=15}, {x=1, y=14}}, {{x=13, y=6}, {x=13, y=7}, {x=13, y=8}, {x=13, y=9}, {x=13, y=10}, {x=13, y=11}, {x=13, y=12}, {x=13, y=13}, {x=13, y=14}, {x=14, y=14}, {x=15, y=14}, {x=16, y=14}, #30}, {{x=3, y=2}, {x=3, y=3}, {x=3, y=4}, {x=3, y=5}, {x=3, y=6}, {x=3, y=7}, {x=3, y=8}, {x=4, y=8}, {x=5, y=8}, {x=6, y=8}, {x=7, y=8}, {x=8, y=8}, #24}}
image.cv.find_image(P, P:copy():crop(5, 4, 14, 12)) => 5 , 4 , f:100
image.cv.find_image_old(P, P:copy():crop(5, 4, 14, 12)) => 5 , 4 , f:100
image.cv.find_non_zero(cv.threshold(G, 200, 255)) => {{x=22, y=0}, {x=22, y=1}, {x=15, y=3}, {x=15, y=4}, {x=15, y=5}, {x=14, y=6}, {x=15, y=6}, {x=14, y=7}, {x=14, y=8}, {x=13, y=9}, {x=14, y=9}, {x=13, y=10}, #29}
image.cv.fit_ellipse(t6) => {angle=f:118.06, center={x=f:5.5142, y=f:4.0447}, size={height=f:13.779, width=f:8.9769}}
image.cv.fit_ellipse_ams(t6) => {angle=f:118.03, center={x=f:5.514, y=f:4.045}, size={height=f:13.774, width=f:8.9595}}
image.cv.fit_ellipse_direct(t6) => {angle=f:118.02, center={x=f:5.5139, y=f:4.0443}, size={height=f:13.755, width=f:8.9681}}
image.cv.fit_line(t6, 'l2') => {f:0.96198, f:0.27313, f:5.3333, f:5, vx=f:0.96198, vy=f:0.27313, x=f:5.3333, y=f:5}
image.cv.fit_line(t6, 'huber') => {f:0.99934, f:0.036228, f:5.7094, f:5.9599, vx=f:0.99934, vy=f:0.036228, x=f:5.7094, y=f:5.9599}
image.cv.flip(G, 'x') => (24x18x1 uint8) 8b54cb0c sum 47375
image.cv.flip(G, 'y') => (24x18x1 uint8) e685d942 sum 47375
image.cv.flip(C, 'both') => (24x18x3 uint8) f08997cd sum 134548
image.cv.flood_fill(G:clone(), { x = 1, y = 1 }, 255, 20, 20) => (24x18x1 uint8) e6783550 sum 86303 , {area=270, rect={height=18, width=16, x=0, y=0}}
image.cv.from_image(P) => (24x18x4 uint8) 34adde55 sum 244708
image.cv.gaussian_blur(G, 5, 5, 1.5) => (24x18x1 uint8) 941d4ea4 sum 47695
image.cv.gaussian_blur(C, 3, 3, 0) => (24x18x3 uint8) 0f33d98d sum 135062
image.cv.get_affine_transform(t3, b3) => (3x2x1 float64) 1 0 1 0.2 1.2 1 sum 4.4
image.cv.get_perspective_transform(t4, b4) => (3x3x1 float64) 1.9553 -0.49256 1 -0.077846 0.99387 1 0.037632 -0.045432 1 sum 5.371
image.cv.get_rect_sub_pix(G, 5, 4, { x = 7.5, y = 5 }) => (5x4x1 uint8) d19c1647 sum 1774
image.cv.get_rotation_matrix_2d({ x = 5, y = 5 }, 30, 1.5) => (3x2x1 float64) 1.299 0.75 -5.2452 -0.75 1.299 2.2548 sum -0.3923
image.cv.get_structuring_element('ellipse', 5, 5) => (5x5x1 uint8) 9b98b66c sum 17
image.cv.get_structuring_element('cross', 5, 3) => (5x3x1 uint8) ebf9214e sum 7
image.cv.get_text_size('Hello', 'simplex', 1, 1) => {baseline=10, height=22, width=76}
image.cv.good_features_to_track(B, 5, 0.1, 2) => {{x=f:20, y=f:14}, {x=f:13, y=f:14}, {x=f:9, y=f:8}, {x=f:3, y=f:8}, {x=f:20, y=f:6}}
image.cv.hconcat({ G, G2 }) => (48x18x1 uint8) 8646e978 sum 96205
image.cv.hough_circles(G, 'gradient', 1, 5, 100, 10, 2, 5) => {}
image.cv.hough_lines_p(B, 1, math.pi / 180, 5, 3, 1) => {{13, 12, 19, 6, x1=13, x2=19, y1=12, y2=6}, {13, 13, 20, 7, x1=13, x2=20, y1=13, y2=7}, {4, 8, 8, 2, x1=4, x2=8, y1=8, y2=2}, {13, 14, 20, 14, x1=13, x2=20, y1=14, y2=14}, {3, 5, 9, 7, x1=3, x2=9, y1=5, y2=7}, {13, 7, 20, 13, x1=13, x2=20, y1=7, y2=13}, {13, 8, 18, 13, x1=13, x2=18, y1=8, y2=13}, {3, 7, 3, 2, x1=3, x2=3, y1=7, y2=2}, {13, 6, 20, 9, x1=13, x2=20, y1=6, y2=9}, {7, 2, 9, 6, x1=7, x2=9, y1=2, y2=6}, {6, 2, 9, 4, x1=6, x2=9, y1=2, y2=4}, {15, 8, 20, 11, x1=15, x2=20, y1=8, y2=11}, #16}
image.cv.hu_moments(G) => {f:0.0013068, f:1.0941e-07, f:6.701e-11, f:7.8136e-12, f:1.3655e-22, f:1.7702e-15, f:-1.1542e-22}
image.cv.hu_moments(t6) => {f:0.17985, f:0.005767, f:0.00042438, f:3.858e-05, f:3.8196e-09, f:2.1617e-06, f:-3.1274e-09}
image.cv.img_hash.average_hash(G) => (8x1x1 uint8) c1275b93 sum 1062
image.cv.img_hash.block_mean_hash(G) => (32x1x1 uint8) 943895f5 sum 4692
image.cv.img_hash.block_mean_hash(G, 1) => (121x1x1 uint8) 9e948aa1 sum 15198
image.cv.img_hash.compare(cv.img_hash.p_hash(G), cv.img_hash.p_hash(G2)) => f:17
image.cv.img_hash.p_hash(G) => (8x1x1 uint8) eeb502f4 sum 1505
image.cv.imgcodecs.imdecode(cv.imgcodecs.imencode('.png', C), -1) => (24x18x3 uint8) edfe1dfd sum 134548
image.cv.imgcodecs.imdecode('nonsense') => nil , "could not decode image"
image.cv.imgcodecs.imencode('.bmp', G) => str#1510 a51cd0b5
image.cv.imgcodecs.imread(D .. 'cb_refcv_none.png') => nil , "could not read image"
image.cv.imgproc.adaptive_threshold(G, 255, 'mean', 'binary', 5, 2) => (24x18x1 uint8) d61fab85 sum 65280
image.cv.imgproc.approx_poly_dp(t6, 2, true) => {{x=0, y=0}, {x=9, y=1}, {x=12, y=6}, {x=7, y=9}, {x=1, y=6}, {x=3, y=8}}
image.cv.imgproc.arc_length(t6, true) => f:38.798
image.cv.imgproc.bilateral_filter(G, 5, 50, 50) => (24x18x1 uint8) a5179f92 sum 47341
image.cv.imgproc.blur(G, 3) => (24x18x1 uint8) 5653187b sum 47546
image.cv.imgproc.bounding_rect(t6) => {height=10, width=13, x=0, y=0}
image.cv.imgproc.box_points(r2) => {{x=f:3.4019, y=f:6.2321}, {x=f:5.4019, y=f:2.7679}, {x=f:10.598, y=f:5.7679}, {x=f:8.5981, y=f:9.2321}}
image.cv.imgproc.calc_back_project(G, G:calc_hist({ hist_size = 8 }), { 0 }, { 0, 256 }) => (24x18x1 uint8) d2725e35 sum 29534
image.cv.imgproc.calc_hist(G, { hist_size = 8 }) => (1x8x1 float32) 28 71 91 85 67 53 29 8 sum 432
image.cv.imgproc.canny(G, 50, 100) => (24x18x1 uint8) 8c78abb2 sum 15555
image.cv.imgproc.circle(G, 6, 6, 3, 255, -1) => (24x18x1 uint8) a0e904b5 sum 52552
image.cv.imgproc.clahe(G, 2, 2, 2) => (24x18x1 uint8) ae99e787 sum 54390
image.cv.imgproc.compare_hist(G:calc_hist({ hist_size = 16 }), G2:calc_hist({ hist_size = 16 }), 'correl') => f:0.95932
image.cv.imgproc.connected_components_with_stats(B, 8) => {centroids=(2x4x1 float64) 11.376 8.6013 6 5 16.5 10 1 15 sum 73.48, components={{area=306, centroid={x=f:11.376, y=f:8.6013}, height=18, label=0, left=0, top=0, width=24}, {area=49, centroid={x=f:6, y=f:5}, height=7, label=1, left=3, top=2, width=7}, {area=72, centroid={x=f:16.5, y=f:10}, height=9, label=2, left=13, top=6, width=8}, {area=5, centroid={x=f:1, y=f:15}, height=5, label=3, left=1, top=13, width=1}}, count=4, labels=(24x18x1 int32) 4570e777, stats=(5x4x1 int32) bb4d14ed}
image.cv.imgproc.contour_area(t6) => f:65.5
image.cv.imgproc.convex_hull(t6) => {{x=12, y=6}, {x=7, y=9}, {x=3, y=8}, {x=1, y=6}, {x=0, y=0}, {x=9, y=1}}
image.cv.imgproc.corner_sub_pix(B, { { x = 10, y = 9 } }, { window = 3 }) => {{x=f:10.992, y=f:7.0108}}
image.cv.imgproc.create_hanning_window(6, 5) => (6x5x1 float32) 0 0 0 0.6725 0 0.95106 0 0.6725 0 sum 7.43
image.cv.imgproc.cvt_color(C, 'BGR2HSV') => (24x18x3 uint8) 82665d51 sum 169434
image.cv.imgproc.dilate(G, K) => (24x18x1 uint8) c34b150f sum 58344
image.cv.imgproc.distance_transform(B, 'l2', 3) => (24x18x1 float32) 0 0.955 0 0.955 0 0 0 0 sum 218.7
image.cv.imgproc.draw_contours(G, b4, 255, 1) => (24x18x1 uint8) e1ec288d sum 54122
image.cv.imgproc.equalize_hist(G) => (24x18x1 uint8) 654f8bd1 sum 55334
image.cv.imgproc.erode(G, K) => (24x18x1 uint8) ae4b858f sum 36426
image.cv.imgproc.fill_poly(G, b4, 200) => (24x18x1 uint8) af5e7746 sum 61977
image.cv.imgproc.filter_2d(G, cv.mat.from_table(3, 3, 'float32', { 0, 1, 0, 1, -4, 1, 0, 1, 0 }), { ddepth = 'int16' }) => (24x18x1 int16) da3bd352
image.cv.imgproc.find_contours(B, 'external', 'simple') => {{{x=1, y=13}, {x=1, y=17}}, {{x=13, y=6}, {x=13, y=14}, {x=20, y=14}, {x=20, y=6}}, {{x=3, y=2}, {x=3, y=8}, {x=9, y=8}, {x=9, y=2}}}
image.cv.imgproc.fit_ellipse(t6) => {angle=f:118.06, center={x=f:5.5142, y=f:4.0447}, size={height=f:13.779, width=f:8.9769}}
image.cv.imgproc.fit_ellipse_ams(t6) => {angle=f:118.03, center={x=f:5.514, y=f:4.045}, size={height=f:13.774, width=f:8.9595}}
image.cv.imgproc.fit_ellipse_direct(t6) => {angle=f:118.02, center={x=f:5.5139, y=f:4.0443}, size={height=f:13.755, width=f:8.9681}}
image.cv.imgproc.fit_line(t6, 'l2') => {f:0.96198, f:0.27313, f:5.3333, f:5, vx=f:0.96198, vy=f:0.27313, x=f:5.3333, y=f:5}
image.cv.imgproc.flood_fill(G:clone(), { x = 1, y = 1 }, 255, 20, 20) => (24x18x1 uint8) e6783550 sum 86303 , {area=270, rect={height=18, width=16, x=0, y=0}}
image.cv.imgproc.gaussian_blur(G, 5, 5, 1.5) => (24x18x1 uint8) 941d4ea4 sum 47695
image.cv.imgproc.get_affine_transform(t3, b3) => (3x2x1 float64) 1 0 1 0.2 1.2 1 sum 4.4
image.cv.imgproc.get_perspective_transform(t4, b4) => (3x3x1 float64) 1.9553 -0.49256 1 -0.077846 0.99387 1 0.037632 -0.045432 1 sum 5.371
image.cv.imgproc.get_rect_sub_pix(G, 5, 4, { x = 7.5, y = 5 }) => (5x4x1 uint8) d19c1647 sum 1774
image.cv.imgproc.get_rotation_matrix_2d({ x = 5, y = 5 }, 30, 1.5) => (3x2x1 float64) 1.299 0.75 -5.2452 -0.75 1.299 2.2548 sum -0.3923
image.cv.imgproc.get_structuring_element('ellipse', 5, 5) => (5x5x1 uint8) 9b98b66c sum 17
image.cv.imgproc.get_text_size('Hello', 'simplex', 1, 1) => {baseline=10, height=22, width=76}
image.cv.imgproc.good_features_to_track(B, 5, 0.1, 2) => {{x=f:20, y=f:14}, {x=f:13, y=f:14}, {x=f:9, y=f:8}, {x=f:3, y=f:8}, {x=f:20, y=f:6}}
image.cv.imgproc.grab_cut(C, { x = 3, y = 2, width = 16, height = 12 }, { iterations = 1 }) => (24x18x1 uint8) f9fcf285 sum 384 , (65x1x1 float64) 0.35833 158.15 37.195 831.42 715.66 -337.33 51.356 2067.8 341.65 sum 3.309e+04 , (65x1x1 float64) 0.17188 61.833 196.07 974.91 46.931 289.84 0.29962 404.02 98.167 sum 1.825e+04
image.cv.imgproc.hough_circles(G, 'gradient', 1, 5, 100, 10, 2, 5) => {}
image.cv.imgproc.hough_lines(B, 1, math.pi / 180, 7) => {{rho=f:3, theta=f:2.042}, {rho=f:-4, theta=f:2.3562}, {rho=f:-1, theta=f:2.3562}, {rho=f:1, theta=f:2.0246}, {rho=f:1, theta=f:2.1118}, {rho=f:0, theta=f:2.1817}, {rho=f:3, theta=f:1.9548}, {rho=f:2, theta=f:2.0071}, {rho=f:1, theta=f:2.0769}, {rho=f:0, theta=f:2.0944}, {rho=f:-1, theta=f:2.1991}, {rho=f:-2, theta=f:2.3736}, #243}
image.cv.imgproc.hough_lines_p(B, 1, math.pi / 180, 5, 3, 1) => {{13, 12, 19, 6, x1=13, x2=19, y1=12, y2=6}, {13, 13, 20, 7, x1=13, x2=20, y1=13, y2=7}, {4, 8, 8, 2, x1=4, x2=8, y1=8, y2=2}, {13, 14, 20, 14, x1=13, x2=20, y1=14, y2=14}, {3, 5, 9, 7, x1=3, x2=9, y1=5, y2=7}, {13, 7, 20, 13, x1=13, x2=20, y1=7, y2=13}, {13, 8, 18, 13, x1=13, x2=18, y1=8, y2=13}, {3, 7, 3, 2, x1=3, x2=3, y1=7, y2=2}, {13, 6, 20, 9, x1=13, x2=20, y1=6, y2=9}, {7, 2, 9, 6, x1=7, x2=9, y1=2, y2=6}, {6, 2, 9, 4, x1=6, x2=9, y1=2, y2=4}, {15, 8, 20, 11, x1=15, x2=20, y1=8, y2=11}, #16}
image.cv.imgproc.hu_moments(G) => {f:0.0013068, f:1.0941e-07, f:6.701e-11, f:7.8136e-12, f:1.3655e-22, f:1.7702e-15, f:-1.1542e-22}
image.cv.imgproc.intersect_convex_convex(t4, b4) => {area=f:47.893, contour={{x=f:0.64286, y=f:3.8571}, {x=f:1, y=f:1}, {x=f:9, y=f:1}, {x=f:7, y=f:9}, {x=f:1, y=f:6}}}
image.cv.imgproc.laplacian(G) => (24x18x1 int16) f4dd26e5
image.cv.imgproc.line(G, 1, 1, 15, 9, 255, 2) => (24x18x1 uint8) b9e0c568 sum 54933
image.cv.imgproc.line_segment_detector(cv.resize(B, 96, 72, 'nearest')) => {{x1=f:39.391, x2=f:39.388, y1=f:34.375, y2=f:8.125}, {x1=f:51.873, x2=f:81.875, y1=f:59.424, y2=f:59.374}, {x1=f:81.877, x2=f:51.877, y1=f:23.274, y2=f:23.309}, {x1=f:83.315, x2=f:83.313, y1=f:58.125, y2=f:24.375}, {x1=f:11.877, x2=f:38.127, y1=f:35.441, y2=f:35.48}, {x1=f:3.2632, x2=f:3.3253, y1=f:51.87, y2=f:70.628}, {x1=f:7.3277, x2=f:7.4908, y1=f:70.64, y2=f:51.859}, {x1=f:38.128, x2=f:11.878, y1=f:7.3083, y2=f:7.3527}, {x1=f:11.374, x2=f:11.364, y1=f:8.1253, y2=f:34.376}, {x1=f:51.36, x2=f:51.403, y1=f:24.372, y2=f:58.126}}
image.cv.imgproc.match_shapes(t4, b4, 1) => f:0.12748
image.cv.imgproc.match_template(F, cv.get_rect_sub_pix(F, 5, 4, { x = 7, y = 5 }), 'sqdiff') => (20x15x1 float32) 83765 74577 1.5349e+05 1.8946e+05 80224 20535 2338.2 90559 23340 sum 2.439e+07
image.cv.imgproc.median_blur(G, 3) => (24x18x1 uint8) 51ca1262 sum 47287
image.cv.imgproc.min_area_rect(t6) => {angle=f:6.3402, center={x=f:5.8049, y=f:4.7561}, size={height=f:8.1719, width=f:12.589}}
image.cv.imgproc.min_enclosing_circle(t6) => {center={x=f:6, y=f:3}, radius=f:6.7083}
image.cv.imgproc.min_enclosing_triangle(t6) => {area=f:109.21, triangle={{x=f:-0.060606, y=f:-0.36364}, {x=f:2, y=f:12}, {x=f:18.061, y=f:2.3636}}}
image.cv.imgproc.moments(G) => {m00=f:47375, m01=f:4.2649e+05, m02=f:5.0791e+06, m03=f:6.7345e+07, m10=f:6.0445e+05, m11=f:5.1478e+06, m12=f:5.9836e+07, m20=f:9.4055e+06, m21=f:7.7942e+07, m30=f:1.6153e+08, mu02=f:1.2396e+06, mu03=f:-6.9954e+05, mu11=f:-2.9376e+05, mu12=f:3.2106e+05, mu20=f:1.6934e+06, mu21=f:7.6563e+05, mu30=f:-1.685e+06, nu02=f:0.00055233, nu03=f:-1.432e-06, nu11=f:-0.00013089, nu12=f:6.5723e-07, nu20=f:0.00075452, nu21=f:1.5673e-06, nu30=f:-3.4492e-06}
image.cv.imgproc.morphology_ex(G, 'open', K) => (24x18x1 uint8) 07958c3b sum 44576
image.cv.imgproc.phase_correlate(F, F2) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.imgproc.point_polygon_test(t4, { x = 3, y = 3 }, true) => f:2.466
image.cv.imgproc.polylines(G, b4, true, 255) => (24x18x1 uint8) e1ec288d sum 54122
image.cv.imgproc.put_text(G, 'a', { x = 1, y = 15 }, 'simplex', 0.5, 255) => (24x18x1 uint8) 716ffb66 sum 50853
image.cv.imgproc.pyr_down(G) => (12x9x1 uint8) 9e1c3162 sum 11703
image.cv.imgproc.pyr_up(G) => (48x36x1 uint8) ecd6eb14 sum 191015
image.cv.imgproc.rectangle(G, 1, 1, 8, 9, 255, -1) => (24x18x1 uint8) 0e154002 sum 61597
image.cv.imgproc.remap(G, F2, F, 'nearest') => (24x18x1 uint8) 529b13f2 sum 839
image.cv.imgproc.resize(G, 9, 7) => (9x7x1 uint8) d4caaa54 sum 6855
image.cv.imgproc.rotated_rectangle_intersection(r1, r2) => {code=1, contour={{x=f:5.2679, y=f:3}, {x=f:5.8038, y=f:3}, {x=f:8, y=f:4.2679}, {x=f:8, y=f:7}, {x=f:4.7321, y=f:7}, {x=f:3.4019, y=f:6.2321}}, type="partial"}
image.cv.imgproc.scharr(G, 1, 0) => (24x18x1 int16) 6e130a21
image.cv.imgproc.sep_filter_2d(G, cv.mat.from_table(1, 3, 'float32', { 1, 2, 1 }), cv.mat.from_table(3, 1, 'float32', { 1, 0, -1 }), { ddepth = 'int16' }) => (24x18x1 int16) b4e66c77
image.cv.imgproc.sobel(G, 1, 0) => (24x18x1 int16) 89606a1a
image.cv.imgproc.threshold(G, 100, 255, 'binary') => (24x18x1 uint8) baad49d9 sum 57630
image.cv.imgproc.warp_affine(G, A, 20, 15) => (20x15x1 uint8) 3ad3884a sum 26163
image.cv.imgproc.warp_perspective(G, Q, 20, 15) => (20x15x1 uint8) b0e54fcf sum 24278
image.cv.imgproc.watershed(C, cv.connected_components_with_stats(B, 8).labels) => (24x18x1 int32) 352f6705
image.cv.in_range(G, 50, 100) => (24x18x1 uint8) 8859adcd sum 36210
image.cv.in_range(C, { 0, 0, 0 }, { 128, 255, 255 }) => (24x18x1 uint8) 04925473 sum 57120
image.cv.insert_channel(B, C:clone(), 0) => (24x18x3 uint8) 13164d13 sum 132898
image.cv.intersect_convex_convex(t4, b4) => {area=f:47.893, contour={{x=f:0.64286, y=f:3.8571}, {x=f:1, y=f:1}, {x=f:9, y=f:1}, {x=f:7, y=f:9}, {x=f:1, y=f:6}}}
image.cv.is(G) => true
image.cv.is(5) => false
image.cv.is(P) => true
image.cv.laplacian(G) => (24x18x1 int16) f4dd26e5
image.cv.laplacian(G, { ksize = 3, scale = 2 }) => (24x18x1 int16) 7c6dbdc5
image.cv.line(G, 1, 1, 15, 9, 255, 2) => (24x18x1 uint8) b9e0c568 sum 54933
image.cv.line(C, 0, 17, 23, 0, { 255, 0, 0 }) => (24x18x3 uint8) c70783e3 sum 131676
image.cv.magnitude(X, Y) => (4x3x1 float32) 3.1623 2.2361 5 4.1231 7.0711 10.817 7.2801 10 10.296 sum 96.93
image.cv.mat.eye(2, 3, 'float32') => (3x2x1 float32) 1 0 0 0 1 0 sum 2
image.cv.mat.from_bytes(2, 2, 'uint8', '\1\2\3\4') => (2x2x1 uint8) 5734a87d sum 10
image.cv.mat.from_table(2, 2, 'float32', { 1, 2.5, 3, 4 }) => (2x2x1 float32) 1 2.5 3 4 sum 10.5
image.cv.mat.is(G) => true
image.cv.mat.is(5) => false
image.cv.mat.is(P) => false
image.cv.mat.ones(2, 3, 'int16') => (3x2x1 int16) dc02853d
image.cv.mat.zeros(2, 3, 'uint8C3') => (3x2x3 uint8) 4211a50d sum 0
image.cv.match_shapes(t4, b4, 1) => f:0.12748
image.cv.match_template(F, cv.get_rect_sub_pix(F, 5, 4, { x = 7, y = 5 }), 'sqdiff') => (20x15x1 float32) 83765 74577 1.5349e+05 1.8946e+05 80224 20535 2338.2 90559 23340 sum 2.439e+07
image.cv.mean(C) => {f:78.194, f:107.7, f:125.56, b=f:78.194, g=f:107.7, r=f:125.56}
image.cv.mean(G, B) => {f:107.17, b=f:107.17}
image.cv.mean_std_dev(C) => {f:78.194, f:107.7, f:125.56, b=f:78.194, g=f:107.7, r=f:125.56} , {f:69.015, f:69.681, f:74.014, b=f:69.015, g=f:69.681, r=f:74.014}
image.cv.mean_std_dev(G, B) => {f:107.17, b=f:107.17} , {f:50.402, b=f:50.402}
image.cv.median_blur(G, 3) => (24x18x1 uint8) 51ca1262 sum 47287
image.cv.median_blur(C, 5) => (24x18x3 uint8) 744298d1 sum 133898
image.cv.merge({ G, G2, B }) => (24x18x3 uint8) 693c1e4a sum 128335
image.cv.min_area_rect(t6) => {angle=f:6.3402, center={x=f:5.8049, y=f:4.7561}, size={height=f:8.1719, width=f:12.589}}
image.cv.min_enclosing_circle(t6) => {center={x=f:6, y=f:3}, radius=f:6.7083}
image.cv.min_enclosing_triangle(t6) => {area=f:109.21, triangle={{x=f:-0.060606, y=f:-0.36364}, {x=f:2, y=f:12}, {x=f:18.061, y=f:2.3636}}}
image.cv.min_max_loc(G) => {max_loc={x=13, y=16}, max_val=f:246, min_loc={x=0, y=0}, min_val=f:0}
image.cv.min_max_loc(G, B) => {max_loc={x=14, y=11}, max_val=f:234, min_loc={x=3, y=2}, min_val=f:26}
image.cv.moments(G) => {m00=f:47375, m01=f:4.2649e+05, m02=f:5.0791e+06, m03=f:6.7345e+07, m10=f:6.0445e+05, m11=f:5.1478e+06, m12=f:5.9836e+07, m20=f:9.4055e+06, m21=f:7.7942e+07, m30=f:1.6153e+08, mu02=f:1.2396e+06, mu03=f:-6.9954e+05, mu11=f:-2.9376e+05, mu12=f:3.2106e+05, mu20=f:1.6934e+06, mu21=f:7.6563e+05, mu30=f:-1.685e+06, nu02=f:0.00055233, nu03=f:-1.432e-06, nu11=f:-0.00013089, nu12=f:6.5723e-07, nu20=f:0.00075452, nu21=f:1.5673e-06, nu30=f:-3.4492e-06}
image.cv.moments(t6) => {m00=f:65.5, m01=f:273.17, m02=f:1437.9, m03=f:8531.1, m10=f:393.33, m11=f:1778, m12=f:9684.6, m20=f:2834.9, m21=f:13268, m30=f:22664, mu02=f:298.68, mu03=f:43.066, mu11=f:137.65, mu12=f:-98.331, mu20=f:472.91, mu21=f:-208.43, mu30=f:-40.12, nu02=f:0.069618, nu03=f:0.0012403, nu11=f:0.032085, nu12=f:-0.002832, nu20=f:0.11023, nu21=f:-0.0060027, nu30=f:-0.0011555}
image.cv.morphology_ex(G, 'open', K) => (24x18x1 uint8) 07958c3b sum 44576
image.cv.morphology_ex(G, 'gradient', K) => (24x18x1 uint8) 7060c847 sum 21918
image.cv.morphology_ex(B, 'blackhat', K, 2) => (24x18x1 uint8) 20d58124 sum 5355
image.cv.multiply(G, G2, 0.01) => (24x18x1 uint8) 9f422b92 sum 55459
image.cv.multiply(G, 2) => (24x18x1 uint8) 1c5df7d6 sum 81491
image.cv.norm(G, 'l2') => f:2546.8
image.cv.norm(G, G2, 'l1') => f:10895
image.cv.norm(G, 'inf') => f:246
image.cv.normalize(G, { alpha = 10, beta = 200, norm_type = 'minmax' }) => (24x18x1 uint8) 282221ea sum 40911
image.cv.normalize(F, { alpha = 1, beta = 0, norm_type = 'l2' }) => (24x18x1 float32) 0 0.020418 0.058897 0.055756 0.017669 0.040835 0.081278 0.039265 sum 18.6
image.cv.objdetect.hog_descriptor() => userdata: PTR
image.cv.objdetect.qr_code_detector() => userdata: PTR
image.cv.perspective_transform(t4, Q) => {{x=f:1, y=f:2}, {x=f:10.01, y=f:2.8741}, {x=f:8.8381, y=f:10.03}, {x=f:2.5974, y=f:7.3926}}
image.cv.phase(X, Y, true) => (4x3x1 float32) 71.561 26.567 53.136 14.038 44.99 56.317 15.948 36.864 29.054 sum 423.3
image.cv.phase_correlate(F, F2) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.point_polygon_test(t4, { x = 3, y = 3 }, true) => f:2.466
image.cv.point_polygon_test(t4, { x = 30, y = 3 }) => f:-1
image.cv.polar_to_cart(X, Y, true) => (4x3x1 float32) 0.99863 1.9997 2.9927 3.9994 4.981 5.9261 6.9957 7.9562 8.9658 sum 77.64 , (4x3x1 float32) 0.052336 0.034905 0.20927 0.06981 0.43578 0.93861 0.2443 0.83623 0.7844 sum 6.758
image.cv.polylines(G, b4, true, 255) => (24x18x1 uint8) e1ec288d sum 54122
image.cv.polylines(C, b4, false, { 1, 2, 3 }, 2) => (24x18x3 uint8) 0bbb67bd sum 104438
image.cv.put_text(G, 'a', { x = 1, y = 15 }, 'simplex', 0.5, 255) => (24x18x1 uint8) 716ffb66 sum 50853
image.cv.pyr_down(G) => (12x9x1 uint8) 9e1c3162 sum 11703
image.cv.pyr_down(C) => (12x9x3 uint8) 49590b77 sum 33002
image.cv.pyr_up(G) => (48x36x1 uint8) ecd6eb14 sum 191015
image.cv.rectangle(G, 1, 1, 8, 9, 255, -1) => (24x18x1 uint8) 0e154002 sum 61597
image.cv.rectangle(C, 2, 3, 20, 12, { 9, 8, 7 }, 1) => (24x18x3 uint8) 1862f530 sum 118961
image.cv.reduce(F, 0, 'avg') => (24x1x1 float32) 42.5 60.778 89.444 128.61 178.39 125.56 116.22 148.06 sum 2632
image.cv.reduce(F, 1, 'max') => (1x18x1 float32) 206 195 208 222 214 227 220 233 246 sum 3964
image.cv.reduce(F, 1, 'min') => (1x18x1 float32) 0 10 20 25 40 50 41 49 40 sum 574
image.cv.remap(G, F2, F, 'nearest') => (24x18x1 uint8) 529b13f2 sum 839
image.cv.remap(G, cv.mat.from_table(2, 2, 'float32', { 1.5, 2, 3.25, 4 }), cv.mat.from_table(2, 2, 'float32', { 1, 2.5, 3, 4.75 }), 'linear') => (2x2x1 uint8) a3cc7a19 sum 116
image.cv['repeat'](X, 2, 3) => (12x6x1 float32) 1 2 7 12 1 2 7 12 sum 468
image.cv.resize(G, 9, 7) => (9x7x1 uint8) d4caaa54 sum 6855
image.cv.resize(C, 40, 30, { interpolation = 'cubic' }) => (40x30x3 uint8) 9bfdffd6 sum 373825
image.cv.resize(G, 12, 9, { interpolation = 'area' }) => (12x9x1 uint8) 051bf640 sum 11863
image.cv.rotate(G, '90_clockwise') => (18x24x1 uint8) 92fe2ae8 sum 47375
image.cv.rotate(C, '180') => (24x18x3 uint8) f08997cd sum 134548
image.cv.rotate(G, '90_counterclockwise') => (18x24x1 uint8) fa866502 sum 47375
image.cv.rotated_rectangle_intersection(r1, r2) => {code=1, contour={{x=f:5.2679, y=f:3}, {x=f:5.8038, y=f:3}, {x=f:8, y=f:4.2679}, {x=f:8, y=f:7}, {x=f:4.7321, y=f:7}, {x=f:3.4019, y=f:6.2321}}, type="partial"}
image.cv.scharr(G, 1, 0) => (24x18x1 int16) 6e130a21
image.cv.scharr(G, 0, 1) => (24x18x1 int16) 904fb8a8
image.cv.set_to(G:clone(), 9, B) => (24x18x1 uint8) 17fd53fb sum 35006
image.cv.set_to(C:clone(), { 255, 128, 64 }) => (24x18x3 uint8) 13abe715 sum 193104
image.cv.sobel(G, 1, 0) => (24x18x1 int16) 89606a1a
image.cv.sobel(G, 0, 1, { ksize = 5 }) => (24x18x1 int16) 046d5131
image.cv.split(C) => {(24x18x1 uint8) 2f2a5aad sum 33780, (24x18x1 uint8) 24fe7ac5 sum 46528, (24x18x1 uint8) a5bf58b5 sum 54240}
image.cv.subtract(G, G2) => (24x18x1 uint8) a63da493 sum 4720
image.cv.subtract(G, 10) => (24x18x1 uint8) cd9dca8d sum 43078
image.cv.sum(C) => {f:33780, f:46528, f:54240, b=f:33780, g=f:46528, r=f:54240}
image.cv.sum(X) => {f:78, b=f:78}
image.cv.threshold(G, 100, 255, 'binary') => (24x18x1 uint8) baad49d9 sum 57630
image.cv.threshold(G, 0, 255, 'otsu') => (24x18x1 uint8) 168c8a4a sum 46665
image.cv.threshold(F, 100.5, 7, 'trunc') => (24x18x1 float32) 0 52 100.5 100.5 45 100.5 100.5 100 sum 3.559e+04
image.cv.to_image(C) => image 24x18 c053a080
image.cv.to_image(G) => image 24x18 4591af88
image.cv.to_shapes(P) => {{{x=19, y=9}, {x=19, y=12}, {x=17, y=14}, {x=17, y=15}, {x=18, y=16}, {x=18, y=17}, {x=18, y=16}, {x=17, y=15}, {x=17, y=14}, {x=19, y=12}}, {{x=22, y=0}, {x=22, y=5}, {x=21, y=6}, {x=22, y=7}, {x=22, y=12}, {x=20, y=17}, {x=22, y=12}, {x=22, y=2}, {x=23, y=0}}, {{x=20, y=0}, {x=18, y=2}, {x=18, y=6}, {x=18, y=2}}, {{x=15, y=0}, {x=15, y=10}, {x=14, y=11}, {x=14, y=15}, {x=13, y=16}, {x=13, y=17}, {x=14, y=15}, {x=14, y=12}, {x=15, y=11}}, {{x=13, y=0}, {x=13, y=4}, {x=11, y=10}, {x=11, y=15}, {x=10, y=17}, {x=11, y=15}, {x=11, y=10}, {x=13, y=4}}}
image.cv.transform(t4, A) => {{x=f:1, y=f:3}, {x=f:9.3, y=f:2.1}, {x=f:9.1, y=f:9.7}, {x=f:3.1, y=f:8.2}}
image.cv.transpose(C) => (18x24x3 uint8) aedb634d sum 134548
image.cv.type(G) => "cv.mat"
image.cv.type(P) => "image_object"
image.cv.type(5) => nil
image.cv.vconcat({ G, G2 }) => (24x36x1 uint8) 316ffdac sum 96205
image.cv.version() => "3.4.20"
image.cv.video.background_subtractor_knn() => userdata: PTR
image.cv.video.background_subtractor_mog2() => userdata: PTR
image.cv.video.calc_optical_flow_farneback(Ta, Tb) => (80x60x2 float32) 1.8886 1.9994 1.929 1.9995 1.9271 1.9995 1.9255 1.9973 sum 1.435e+04
image.cv.video.calc_optical_flow_pyr_lk(Ta, Tb, { { x = 20, y = 20 }, { x = 60, y = 40 } }) => {{x=f:22, y=f:21}, {x=f:62, y=f:41}} , {true, true} , {f:0, f:0}
image.cv.videoio.open_file(D .. 'cb_refcv_none.avi') => nil , "could not open video file"
image.cv.warp_affine(G, A, 20, 15) => (20x15x1 uint8) 3ad3884a sum 26163
image.cv.warp_affine(C, A, 20, 15, 'nearest', 'replicate') => (20x15x3 uint8) 684eceb9 sum 78952
image.cv.warp_perspective(G, Q, 20, 15) => (20x15x1 uint8) b0e54fcf sum 24278
image.cv.warp_perspective(C, Q, 20, 15, 'nearest') => (20x15x3 uint8) 4f35534f sum 68434
image.cv.xfeatures2d.surf() => userdata: PTR
G:absdiff(G2) => (24x18x1 uint8) 8ef7bd1e sum 10895
G:adaptive_threshold(255, 'mean', 'binary', 5, 2) => (24x18x1 uint8) d61fab85 sum 65280
G:add(G2) => (24x18x1 uint8) df6123f1 sum 83960
G:add_weighted(0.5, G2, 0.3, 3) => (24x18x1 uint8) 30efdc97 sum 39642
G:astype('float32') => (24x18x1 float32) 0 52 150 142 45 104 207 100 sum 4.738e+04
G:astype('int16') => (24x18x1 int16) 444ce994
G:bilateral_filter(5, 50, 50) => (24x18x1 uint8) a5179f92 sum 47341
G:bitwise_and(B) => (24x18x1 uint8) f634f61c sum 13503
G:bitwise_not() => (24x18x1 uint8) 1799b89c sum 62785
G:bitwise_or(B) => (24x18x1 uint8) dabd53b7 sum 66002
G:bitwise_xor(B) => (24x18x1 uint8) 8c1fe736 sum 52499
G:blur(3) => (24x18x1 uint8) 5653187b sum 47546
G:bytes() => str#432 5eec7c5c
G:calc_hist({ hist_size = 8 }) => (1x8x1 float32) 28 71 91 85 67 53 29 8 sum 432
G:canny(50, 100) => (24x18x1 uint8) 8c78abb2 sum 15555
X:cart_to_polar(Y, true) => (4x3x1 float32) 3.1623 2.2361 5 4.1231 7.0711 10.817 7.2801 10 10.296 sum 96.93 , (4x3x1 float32) 71.561 26.567 53.136 14.038 44.99 56.317 15.948 36.864 29.054 sum 423.3
G:channels() => 1
G:circle(6, 6, 3, 255, -1) => (24x18x1 uint8) a0e904b5 sum 52552
G:clahe(2, 2, 2) => (24x18x1 uint8) ae99e787 sum 54390
G:clone() => (24x18x1 uint8) 5eec7c5c sum 47375
G:compare(G2, 'gt') => (24x18x1 uint8) cc10a2b9 sum 45390
G:calc_hist({ hist_size = 16 }):compare_hist(G2:calc_hist({ hist_size = 16 }), 'correl') => f:0.95932
B:connected_components_with_stats(8) => {centroids=(2x4x1 float64) 11.376 8.6013 6 5 16.5 10 1 15 sum 73.48, components={{area=306, centroid={x=f:11.376, y=f:8.6013}, height=18, label=0, left=0, top=0, width=24}, {area=49, centroid={x=f:6, y=f:5}, height=7, label=1, left=3, top=2, width=7}, {area=72, centroid={x=f:16.5, y=f:10}, height=9, label=2, left=13, top=6, width=8}, {area=5, centroid={x=f:1, y=f:15}, height=5, label=3, left=1, top=13, width=1}}, count=4, labels=(24x18x1 int32) 4570e777, stats=(5x4x1 int32) bb4d14ed}
F:convert_scale_abs(2, -100) => (24x18x1 uint8) a7a0c84a sum 53441
G:copy_make_border(1, 2, 3, 4, 'constant', 77) => (31x21x1 uint8) 46cae9cb sum 64238
G:copy_to(G2:clone(), B) => (24x18x1 uint8) 5eec7c5c sum 47375
B:count_non_zero() => 126
C:cvt_color('BGR2HSV') => (24x18x3 uint8) 82665d51 sum 169434
G:depth() => "uint8"
G:dilate(K) => (24x18x1 uint8) c34b150f sum 58344
B:distance_transform('l2', 3) => (24x18x1 float32) 0 0.955 0 0.955 0 0 0 0 sum 218.7
G:divide(G2) => (24x18x1 uint8) 55b57d9e sum 449
G:draw_contours(b4, 255, 1) => (24x18x1 uint8) e1ec288d sum 54122
G:equalize_hist() => (24x18x1 uint8) 654f8bd1 sum 55334
G:erode(K) => (24x18x1 uint8) ae4b858f sum 36426
C:extract_channel(1) => (24x18x1 uint8) 24fe7ac5 sum 46528
G:fill_poly(b4, 200) => (24x18x1 uint8) af5e7746 sum 61977
B:find_contours('external', 'simple') => {{{x=1, y=13}, {x=1, y=17}}, {{x=13, y=6}, {x=13, y=14}, {x=20, y=14}, {x=20, y=6}}, {{x=3, y=2}, {x=3, y=8}, {x=9, y=8}, {x=9, y=2}}}
cv.threshold(G, 200, 255):find_non_zero() => {{x=22, y=0}, {x=22, y=1}, {x=15, y=3}, {x=15, y=4}, {x=15, y=5}, {x=14, y=6}, {x=15, y=6}, {x=14, y=7}, {x=14, y=8}, {x=13, y=9}, {x=14, y=9}, {x=13, y=10}, #29}
G:flip('x') => (24x18x1 uint8) 8b54cb0c sum 47375
G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20) => (24x18x1 uint8) e6783550 sum 86303 , {area=270, rect={height=18, width=16, x=0, y=0}}
G:gaussian_blur(5, 5, 1.5) => (24x18x1 uint8) 941d4ea4 sum 47695
G:get(1, 2) => 14
G:get_rect_sub_pix(5, 4, { x = 7.5, y = 5 }) => (5x4x1 uint8) d19c1647 sum 1774
B:good_features_to_track(5, 0.1, 2) => {{x=f:20, y=f:14}, {x=f:13, y=f:14}, {x=f:9, y=f:8}, {x=f:3, y=f:8}, {x=f:20, y=f:6}}
G:hough_circles('gradient', 1, 5, 100, 10, 2, 5) => {}
B:hough_lines_p(1, math.pi / 180, 5, 3, 1) => {{13, 12, 19, 6, x1=13, x2=19, y1=12, y2=6}, {13, 13, 20, 7, x1=13, x2=20, y1=13, y2=7}, {4, 8, 8, 2, x1=4, x2=8, y1=8, y2=2}, {13, 14, 20, 14, x1=13, x2=20, y1=14, y2=14}, {3, 5, 9, 7, x1=3, x2=9, y1=5, y2=7}, {13, 7, 20, 13, x1=13, x2=20, y1=7, y2=13}, {13, 8, 18, 13, x1=13, x2=18, y1=8, y2=13}, {3, 7, 3, 2, x1=3, x2=3, y1=7, y2=2}, {13, 6, 20, 9, x1=13, x2=20, y1=6, y2=9}, {7, 2, 9, 6, x1=7, x2=9, y1=2, y2=6}, {6, 2, 9, 4, x1=6, x2=9, y1=2, y2=4}, {15, 8, 20, 11, x1=15, x2=20, y1=8, y2=11}, #16}
G:hu_moments() => {f:0.0013068, f:1.0941e-07, f:6.701e-11, f:7.8136e-12, f:1.3655e-22, f:1.7702e-15, f:-1.1542e-22}
G:in_range(50, 100) => (24x18x1 uint8) 8859adcd sum 36210
B:insert_channel(C:clone(), 0) => (24x18x3 uint8) 13164d13 sum 132898
G:laplacian() => (24x18x1 int16) f4dd26e5
G:line(1, 1, 15, 9, 255, 2) => (24x18x1 uint8) b9e0c568 sum 54933
X:magnitude(Y) => (4x3x1 float32) 3.1623 2.2361 5 4.1231 7.0711 10.817 7.2801 10 10.296 sum 96.93
F:match_template(cv.get_rect_sub_pix(F, 5, 4, { x = 7, y = 5 }), 'sqdiff') => (20x15x1 float32) 83765 74577 1.5349e+05 1.8946e+05 80224 20535 2338.2 90559 23340 sum 2.439e+07
C:mean() => {f:78.194, f:107.7, f:125.56, b=f:78.194, g=f:107.7, r=f:125.56}
C:mean_std_dev() => {f:78.194, f:107.7, f:125.56, b=f:78.194, g=f:107.7, r=f:125.56} , {f:69.015, f:69.681, f:74.014, b=f:69.015, g=f:69.681, r=f:74.014}
G:median_blur(3) => (24x18x1 uint8) 51ca1262 sum 47287
G:min_max_loc() => {max_loc={x=13, y=16}, max_val=f:246, min_loc={x=0, y=0}, min_val=f:0}
G:moments() => {m00=f:47375, m01=f:4.2649e+05, m02=f:5.0791e+06, m03=f:6.7345e+07, m10=f:6.0445e+05, m11=f:5.1478e+06, m12=f:5.9836e+07, m20=f:9.4055e+06, m21=f:7.7942e+07, m30=f:1.6153e+08, mu02=f:1.2396e+06, mu03=f:-6.9954e+05, mu11=f:-2.9376e+05, mu12=f:3.2106e+05, mu20=f:1.6934e+06, mu21=f:7.6563e+05, mu30=f:-1.685e+06, nu02=f:0.00055233, nu03=f:-1.432e-06, nu11=f:-0.00013089, nu12=f:6.5723e-07, nu20=f:0.00075452, nu21=f:1.5673e-06, nu30=f:-3.4492e-06}
G:morphology_ex('open', K) => (24x18x1 uint8) 07958c3b sum 44576
G:multiply(G2, 0.01) => (24x18x1 uint8) 9f422b92 sum 55459
G:norm('l2') => f:2546.8
G:normalize({ alpha = 10, beta = 200, norm_type = 'minmax' }) => (24x18x1 uint8) 282221ea sum 40911
X:phase(Y, true) => (4x3x1 float32) 71.561 26.567 53.136 14.038 44.99 56.317 15.948 36.864 29.054 sum 423.3
F:phase_correlate(F2) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
X:polar_to_cart(Y, true) => (4x3x1 float32) 0.99863 1.9997 2.9927 3.9994 4.981 5.9261 6.9957 7.9562 8.9658 sum 77.64 , (4x3x1 float32) 0.052336 0.034905 0.20927 0.06981 0.43578 0.93861 0.2443 0.83623 0.7844 sum 6.758
G:polylines(b4, true, 255) => (24x18x1 uint8) e1ec288d sum 54122
G:put_text('a', { x = 1, y = 15 }, 'simplex', 0.5, 255) => (24x18x1 uint8) 716ffb66 sum 50853
G:pyr_down() => (12x9x1 uint8) 9e1c3162 sum 11703
G:pyr_up() => (48x36x1 uint8) ecd6eb14 sum 191015
G:rectangle(1, 1, 8, 9, 255, -1) => (24x18x1 uint8) 0e154002 sum 61597
F:reduce(0, 'avg') => (24x1x1 float32) 42.5 60.778 89.444 128.61 178.39 125.56 116.22 148.06 sum 2632
G:remap(F2, F, 'nearest') => (24x18x1 uint8) 529b13f2 sum 839
X['repeat'](X, 2, 3) => (12x6x1 float32) 1 2 7 12 1 2 7 12 sum 468
G:reshape(9, 48) => (48x9x1 uint8) 5eec7c5c sum 47375
G:reshape(36, 4, 3) => (4x36x3 uint8) 5eec7c5c sum 47375
G:resize(9, 7) => (9x7x1 uint8) d4caaa54 sum 6855
G:roi(2, 3, 4, 5) => (4x5x1 uint8) 182b0580 sum 931
G:rotate('90_clockwise') => (18x24x1 uint8) 92fe2ae8 sum 47375
G:scharr(1, 0) => (24x18x1 int16) 6e130a21
G:clone():set(1, 2, 77) => (24x18x1 uint8) ace16b93 sum 47438
G:clone():set_to(9, B) => (24x18x1 uint8) 17fd53fb sum 35006
G:shape() => {18, 24, 1, channels=1, cols=24, rows=18}
G:size() => 24 , 18
G:sobel(1, 0) => (24x18x1 int16) 89606a1a
C:split() => {(24x18x1 uint8) 2f2a5aad sum 33780, (24x18x1 uint8) 24fe7ac5 sum 46528, (24x18x1 uint8) a5bf58b5 sum 54240}
G:subtract(G2) => (24x18x1 uint8) a63da493 sum 4720
C:sum() => {f:33780, f:46528, f:54240, b=f:33780, g=f:46528, r=f:54240}
G:threshold(100, 255, 'binary') => (24x18x1 uint8) baad49d9 sum 57630
G:to_image() => image 24x18 4591af88
C:transpose() => (18x24x3 uint8) aedb634d sum 134548
M:type() => "uint8C4"
G:warp_affine(A, 20, 15) => (20x15x1 uint8) 3ad3884a sum 26163
G:warp_perspective(Q, 20, 15) => (20x15x1 uint8) b0e54fcf sum 24278
mark => image 100x100 89529e45
image.cv.from_image(mark) => (100x100x4 uint8) e10b20c5 sum 8058000
image.cv.cvt_color(cv.from_image(mark), 'BGRA2GRAY') => (100x100x1 uint8) 4f3737e5 sum 1836000
image.cv.aruco.detect_markers(image.cv.cvt_color(cv.from_image(mark), 'BGRA2GRAY'), '4x4_50') => {{corners={{x=f:20, y=f:20}, {x=f:79, y=f:20}, {x=f:79, y=f:79}, {x=f:20, y=f:79}}, id=0}} , {{{x=f:50, y=f:41}, {x=f:58, y=f:40}, {x=f:59, y=f:48}, {x=f:51, y=f:49}}, {{x=f:39, y=f:40}, {x=f:49, y=f:39}, {x=f:50, y=f:49}, {x=f:40, y=f:50}}, {{x=f:29, y=f:30}, {x=f:39, y=f:29}, {x=f:40, y=f:39}, {x=f:30, y=f:40}}, {{x=f:73, y=f:64}, {x=f:74, y=f:73}, {x=f:65, y=f:74}, {x=f:65, y=f:66}}, {{x=f:31, y=f:56}, {x=f:39, y=f:60}, {x=f:39, y=f:69}, {x=f:30, y=f:68}}}
image.cv.phase_correlate(G, G2) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.phase_correlate(P, P2) => {response=f:0.60872, x=f:0.37761, y=f:-0.18696}
image.cv.phase_correlate(F:astype('float64'), F2:astype('float64')) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.phase_correlate(F, F2:astype('float64')) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.phase_correlate(F, F2, cv.create_hanning_window(24, 18)) => {response=f:0.9758, x=f:-0.33913, y=f:0.079012}
image.cv.phase_correlate(F, F2, cv.create_hanning_window(24, 18, 'float64')) => {response=f:0.9758, x=f:-0.33913, y=f:0.079012}
image.cv.phase_correlate(Ta:astype('float32'), Tb:astype('float32')) => {response=f:0.78512, x=f:0.16268, y=f:0.44097}
image.cv.phase_correlate(Ta:astype('float32'):roi(3, 2, 37, 31):clone(), Tb:astype('float32'):roi(3, 2, 37, 31):clone()) => {response=f:0.76987, x=f:0.28839, y=f:0.62747}
image.cv.phase_correlate(X, Y) => {response=f:1.5, x=f:1, y=f:0.17746}
image.cv.phase_correlate(F, F2, 5) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.phase_correlate(F, F2, { 1 }) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.find_polygon(P, { min_side_length = 3, max_side_length = 100, min_area = 10, max_area = 5000 }) => {}
image.cv.find_polygon(cv.to_image(B), { min_side_length = 3, max_side_length = 100, min_area = 10, max_area = 5000 }) => {}
image.cv.fit_ellipse({ { 0, 0 }, { 9, 1 }, { 12, 6 }, { 7, 9 }, { 1, 6 } }) => {angle=f:118.31, center={x=f:5.5601, y=f:3.9898}, size={height=f:13.854, width=f:8.7673}}
image.cv.fit_ellipse({ { 10, 0 }, { 0, 5 }, { -10, 0 }, { 0, -5 }, { 6, 4 }, { -6, -4 }, { 6, -4 } }) => {angle=f:90, center={x=f:2.9802e-07, y=f:5.9605e-08}, size={height=f:20, width=f:10}}
image.cv.fit_ellipse({ { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 4 }, { 5, 5 }, { 6, 6 } }) => {angle=f:134.96, center={x=f:3.5825, y=f:3.5806}, size={height=f:8.3871, width=f:0.0056216}}
image.cv.fit_ellipse({ { 0, 0 }, { 3, 0 }, { 5, 1 }, { 9, 9 }, { 2, 8 }, { 1, 5 }, { 0, 3 } }) => {angle=f:150.58, center={x=f:4.542, y=f:5.8968}, size={height=f:15.021, width=f:6.3064}}
image.cv.fit_ellipse_ams({ { 0, 0 }, { 9, 1 }, { 12, 6 }, { 7, 9 }, { 1, 6 } }) => {angle=f:118.31, center={x=f:5.5601, y=f:3.9898}, size={height=f:13.854, width=f:8.7673}}
image.cv.fit_ellipse_ams({ { 10, 0 }, { 0, 5 }, { -10, 0 }, { 0, -5 }, { 6, 4 }, { -6, -4 }, { 6, -4 } }) => {angle=f:90, center={x=f:3.6806e-07, y=f:1.4177e-07}, size={height=f:20, width=f:10}}
image.cv.fit_ellipse_ams({ { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 4 }, { 5, 5 }, { 6, 6 } }) => {angle=f:134.96, center={x=f:3.5825, y=f:3.5806}, size={height=f:8.3871, width=f:0.0056216}}
image.cv.fit_ellipse_ams({ { 0, 0 }, { 3, 0 }, { 5, 1 }, { 9, 9 }, { 2, 8 }, { 1, 5 }, { 0, 3 } }) => {angle=f:151.34, center={x=f:4.6067, y=f:6.1013}, size={height=f:15.672, width=f:6.1926}}
image.cv.fit_ellipse_direct({ { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 4 }, { 5, 5 }, { 6, 6 } }) => {angle=f:134.72, center={x=f:3.3726, y=f:3.3599}, size={height=f:6.9738, width=f:0.049604}}
image.cv.fit_ellipse_direct({ { 0, 0 }, { 3, 0 }, { 5, 1 }, { 9, 9 }, { 2, 8 }, { 1, 5 }, { 0, 3 } }) => {angle=f:149.84, center={x=f:4.5057, y=f:5.7581}, size={height=f:14.515, width=f:6.3201}}
image.cv.clahe(G, 4, 3, 3) => (24x18x1 uint8) 94f1da46 sum 56561
image.cv.clahe(G2, 40) => (24x18x1 uint8) 085a5036 sum 63883
image.cv.clahe(Ta, 3, 4, 4) => (80x60x1 uint8) 9ed9cb54 sum 629717
image.new(3, 2):get_color(0, 0) => 0 , 0
image.new(3, 2):replace_color(0, 0xffffff):get_color(0, 0) => 16777215 , 0
image.new(3, 2):replace_color(0, 0xff335577):get_color(0, 0) => 3364215 , 255
image.new(3, 2):replace_color(0, 0x335577):get_color(0, 0) => 3364215 , 0
image.new(3, 2):replace_color(0xff000000, 0x335577):get_color(0, 0) => 0 , 0
image.new(3, 2):replace_color(0, 0x80335577):get_color(0, 0) => 3364215 , 128
image.cv.from_image(image.new(3, 2):replace_color(0, 0xffffff)):get(0, 0) => ?
image.new(3, 2):set_color(0, 0, 0x335577):get_color(0, 0) => 3364215 , 255
image.new(3, 2):set_color(0, 0, 0x335577):replace_color(0x335577, 0x112233):get_color(0, 0) => 3364215 , 255
image.new(3, 2):set_color(0, 0, 0x335577, 128):replace_color(0x335577, 0x112233):get_color(0, 0) => 3364215 , 128
image.new(3, 2):set_color(0, 0, 0x335577, 128):get_color(0, 0) => 3364215 , 128
image.new(3, 2):set_color(0, 0, 0x335577, 128):replace_color(0x335577, 0x112233, 100, 1):get_color(0, 0) => 3364215 , 128
image.cv.phase_correlate(cv.cvt_color(cv.from_image(P):astype('float32'), 'BGRA2GRAY'), cv.cvt_color(cv.from_image(P2):astype('float32'), 'BGRA2GRAY')) => {response=f:0.60197, x=f:0.40176, y=f:-0.19138}
image.cv.phase_correlate(cv.from_image(P), cv.from_image(P2)) => {response=f:0.60872, x=f:0.37761, y=f:-0.18696}
image.cv.phase_correlate(C, cv.cvt_color(cv.from_image(P2), 'BGRA2BGR')) => {response=f:0.60872, x=f:0.37761, y=f:-0.18696}
image.cv.phase_correlate(C, G2) => {response=f:0.60872, x=f:0.37761, y=f:-0.18696}
image.cv.phase_correlate(G, cv.cvt_color(cv.from_image(P2), 'BGRA2BGR')) => {response=f:0.6083, x=f:0.37898, y=f:-0.18766}
image.cv.phase_correlate(C, F2) => {response=f:0.60872, x=f:0.37761, y=f:-0.18696}
image.cv.phase_correlate(cv.cvt_color(C, 'RGB2GRAY'), G2) => {response=f:0.66454, x=f:0.26806, y=f:0.55145}
image.cv.phase_correlate(cv.cvt_color(C, 'RGB2GRAY'), cv.cvt_color(cv.from_image(P2), 'RGBA2GRAY')) => {response=f:0.71169, x=f:0.10042, y=f:0.33451}
image.cv.phase_correlate(cv.from_image(P), G2) => {response=f:0.60872, x=f:0.37761, y=f:-0.18696}
image.cv.phase_correlate(cv.cvt_color(C:astype('float32'), 'BGR2GRAY'), F2) => {response=f:0.60525, x=f:0.39183, y=f:-0.20511}
cv.cvt_color(C:astype('float32'), 'BGR2GRAY') => (24x18x1 float32) 0 52.29 149.58 141.6 45.252 103.7 207.14 99.59 sum 4.738e+04
cv.cvt_color(cv.from_image(P):astype('float32'), 'BGRA2GRAY') => (24x18x1 float32) 0 52.29 149.58 141.6 45.252 103.7 207.14 99.59 sum 4.738e+04
image.cv.phase_correlate(noise(30, 24, 3, 7, 0, 0), noise(30, 24, 3, 7, 1, 2)) => {response=f:0.79088, x=f:-0.89504, y=f:-1.7735}
image.cv.phase_correlate(noise(30, 24, 4, 7, 0, 0), noise(30, 24, 4, 7, 1, 2)) => {response=f:0.79088, x=f:-0.89504, y=f:-1.7735}
image.cv.phase_correlate(noise(30, 24, 3, 7, 0, 0), cv.cvt_color(noise(30, 24, 3, 7, 1, 2), 'BGR2GRAY')) => {response=f:0.79084, x=f:-0.89566, y=f:-1.7735}
image.cv.phase_correlate(noise(30, 24, 1, 7, 0, 0), noise(30, 24, 1, 7, 1, 2)) => {response=f:0.52426, x=f:-1.2133, y=f:-2.0028}
image.cv.phase_correlate(noise(31, 23, 1, 7, 0, 0), noise(31, 23, 1, 7, 1, 2)) => {response=f:0.734, x=f:-1.0716, y=f:-1.4857}
image.cv.imgcodecs.imwrite(D .. 'cb_refcv_a.png', C) => true
image.cv.imgcodecs.imread(D .. 'cb_refcv_a.png') => (24x18x3 uint8) edfe1dfd sum 134548
image.cv.imgcodecs.imread(D .. 'cb_refcv_a.png', 'gray') => (24x18x1 uint8) 78bd14f5 sum 47168
file.remove('/var/mobile/Media/1ferver/log/cb_refcv_a.png') => ?
image.cv.find_polygon(P, { min_side_length = 3, max_side_length = 30, min_area = 5, max_area = 500 }) => {}
image.cv.resize_copy(P, 12, 9) => image 12x9 b47a6200
image.cv.resize_copy(P, 48, 36) => image 48x36 c7f56545
image.cv.resize_copy(P, 24, 18) => image 24x18 c053a080
image.cv.match_template(G, cv.get_rect_sub_pix(G, 5, 4, { x = 7, y = 5 }), 'sqdiff') => (20x15x1 float32) 84077 74372 1.5304e+05 1.8911e+05 79917 20378 2284 90405 23196 sum 2.434e+07
(image.cv.video.find_transform_ecc(Ta, Tb)) => f:0.99928
(select(2, image.cv.objdetect.cascade_classifier(D .. 'cb_refcv_none.xml')):gsub('/.*/', '')) => "could not load cascade: cb_refcv_none.xml"
ORB:detect(W) => {{angle=f:131.58, class_id=-1, octave=0, response=f:0.00049219, size=f:31, x=f:119, y=f:45}, {angle=f:73.827, class_id=-1, octave=0, response=f:0.00049449, size=f:31, x=f:39, y=f:46}, {angle=f:113.54, class_id=-1, octave=0, response=f:0.00062799, size=f:31, x=f:113, y=f:55}, {angle=f:156.01, class_id=-1, octave=0, response=f:0.00031402, size=f:31, x=f:119, y=f:55}, {angle=f:42.228, class_id=-1, octave=0, response=f:0.0013474, size=f:31, x=f:75, y=f:67}, {angle=f:30.867, class_id=-1, octave=0, response=f:0.0015399, size=f:31, x=f:80, y=f:67}, {angle=f:30.376, class_id=-1, octave=0, response=f:0.0013277, size=f:31, x=f:84, y=f:67}, {angle=f:56.867, class_id=-1, octave=0, response=f:0.0015854, size=f:31, x=f:89, y=f:67}, {angle=f:14.53, class_id=-1, octave=0, response=f:0.00089077, size=f:31, x=f:101, y=f:67}, {angle=f:302.87, class_id=-1, octave=0, response=f:0.0019555, size=f:31, x=f:106, y=f:67}, {angle=f:245.5, class_id=-1, octave=0, response=f:0.00092747, size=f:31, x=f:113, y=f:67}, {angle=f:196.03, class_id=-1, octave=0, response=f:0.0012203, size=f:31, x=f:119, y=f:67}, #105}
ORB:detect_and_compute(W) => {{angle=f:131.58, class_id=-1, octave=0, response=f:0.00049219, size=f:31, x=f:119, y=f:45}, {angle=f:73.827, class_id=-1, octave=0, response=f:0.00049449, size=f:31, x=f:39, y=f:46}, {angle=f:113.54, class_id=-1, octave=0, response=f:0.00062799, size=f:31, x=f:113, y=f:55}, {angle=f:156.01, class_id=-1, octave=0, response=f:0.00031402, size=f:31, x=f:119, y=f:55}, {angle=f:42.228, class_id=-1, octave=0, response=f:0.0013474, size=f:31, x=f:75, y=f:67}, {angle=f:30.867, class_id=-1, octave=0, response=f:0.0015399, size=f:31, x=f:80, y=f:67}, {angle=f:30.376, class_id=-1, octave=0, response=f:0.0013277, size=f:31, x=f:84, y=f:67}, {angle=f:56.867, class_id=-1, octave=0, response=f:0.0015854, size=f:31, x=f:89, y=f:67}, {angle=f:14.53, class_id=-1, octave=0, response=f:0.00089077, size=f:31, x=f:101, y=f:67}, {angle=f:302.87, class_id=-1, octave=0, response=f:0.0019555, size=f:31, x=f:106, y=f:67}, {angle=f:245.5, class_id=-1, octave=0, response=f:0.00092747, size=f:31, x=f:113, y=f:67}, {angle=f:196.03, class_id=-1, octave=0, response=f:0.0012203, size=f:31, x=f:119, y=f:67}, #105} , (32x105x1 uint8) 8ad9145e sum 447057
ORB:compute(W, { { x = 80, y = 60, size = 31 }, { x = 52, y = 44, size = 31 } }) => {{angle=f:-1, class_id=-1, octave=0, response=f:0, size=f:31, x=f:80, y=f:60}, {angle=f:-1, class_id=-1, octave=0, response=f:0, size=f:31, x=f:52, y=f:44}} , (32x2x1 uint8) 254b200b sum 8104
ORB:release() => (none)
BLOB:detect(DISC) => {{angle=f:-1, class_id=-1, octave=0, response=f:0, size=f:32.802, x=f:110, y=f:80}, {angle=f:-1, class_id=-1, octave=0, response=f:0, size=f:25.806, x=f:40, y=f:35}}
BLOB:release() => (none)
HOG:compute(WIN) => (1x3780x1 float32) 0.30241 0.087329 0.2647 0.077561 0.0091211 0.1705 0.013238 0.042931 0.011969 sum 455.9
HOG:detect_multi_scale(W) => {} , {}
HOG:release() => (none)
BF:match(X, Y) => {{distance=f:3.873, img_idx=1, query_idx=1, train_idx=1}, {distance=f:3.6056, img_idx=1, query_idx=2, train_idx=3}, {distance=f:10.817, img_idx=1, query_idx=3, train_idx=3}}
BF:knn_match(X, Y, 2) => {{{distance=f:3.873, img_idx=1, query_idx=1, train_idx=1}, {distance=f:6.0828, img_idx=1, query_idx=1, train_idx=3}}, {{distance=f:3.6056, img_idx=1, query_idx=2, train_idx=3}, {distance=f:6.1644, img_idx=1, query_idx=2, train_idx=2}}, {{distance=f:10.817, img_idx=1, query_idx=3, train_idx=3}, {distance=f:11.576, img_idx=1, query_idx=3, train_idx=2}}}
BF:release() => (none)
MOG:get_background_image() => nil
MOG:apply(G) => (24x18x1 uint8) e7ec8b55 sum 54992
MOG:apply(G) => (24x18x1 uint8) 25ea4d85 sum 0
MOG:apply(G2) => (24x18x1 uint8) 788947e5 sum 38100
MOG:get_background_image() => (24x18x1 uint8) 2349652f sum 47610
MOG:release() => (none)
QD:detect(QR) => {{x=f:17, y=f:17}, {x=f:142, y=f:17}, {x=f:142, y=f:142}, {x=f:17, y=f:142}}
QD:detect_and_decode(QR) => "hello world" , {{x=f:17, y=f:17}, {x=f:142, y=f:17}, {x=f:142, y=f:142}, {x=f:17, y=f:142}} , (21x21x1 uint8) 3ccb9d8c sum 54315
QD:decode(QR, QP) => "hello world" , (21x21x1 uint8) 3ccb9d8c sum 54315
QD:release() => (none)
VW:write(C) => true
VW:write(C) => true
VW:release() => (none)
VC:get('frame_count') => f:2
VC:get('fps') => f:10
VC:set('pos_frames', 1) => true
tostring(VC:read()) => ?
VC:read() => nil
VC:release() => (none)
file.remove('/var/mobile/Media/1ferver/log/cb_refcv_v.avi') => ?
image.cv.compare_image(BOX, BOX2) => {{{x=5, y=5}, {x=5, y=34}, {x=34, y=34}, {x=34, y=5}}}
image.cv.hough_circles(DISC, 'gradient', 1, 30, 100, 10, 5, 30) => {{f:110.5, f:80.5, f:15.9, radius=f:15.9, x=f:110.5, y=f:80.5}, {f:39.5, f:34.5, f:11.8, radius=f:11.8, x=f:39.5, y=f:34.5}}
image.cv.imgproc.hough_circles(DISC, 'gradient', 1, 30, 100, 10, 5, 30) => {{f:110.5, f:80.5, f:15.9, radius=f:15.9, x=f:110.5, y=f:80.5}, {f:39.5, f:34.5, f:11.8, radius=f:11.8, x=f:39.5, y=f:34.5}}
image.cv.find_polygon(BOX, { min_side_length = 10, max_side_length = 100, min_area = 100, max_area = 4000 }) => {{{x=20, y=15}, {x=20, y=44}, {x=59, y=44}, {x=59, y=15}}}
image.cv.detect_templates(WP, { WP:crop(40, 30, 139, 119) }) => {{{x=40, y=30}, {x=140, y=30}, {x=140, y=120}, {x=40, y=120}, angle=f:0, confidence=f:70.588, index=1}}
tiny(3) => {response=f:1, x=f:0.5, y=f:1.5}
tiny(5) => {response=f:1, x=f:0.5, y=f:1.5}
tiny(7) => {response=f:1.018, x=f:0.27398, y=f:0.42736}
]=]
for _, f in ipairs { 'cb_refcv_a.png', 'cb_refcv_v.avi', 'cb_refcv_e.txt' } do os.remove(D .. f) end
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
