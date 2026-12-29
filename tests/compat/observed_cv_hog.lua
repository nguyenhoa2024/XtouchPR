-- image.cv: objdetect.hog_descriptor, and objdetect.cascade_classifier with a file in the old layout (at the end). For hog_descriptor: the argument check, the sentence for a file that cannot be read, the object's name and methods, the five option names, the stride message, the float
-- rectangles and the hashes of compute for the pictures win, big and col (and of the model file for win) as the original 1.3.8-20261225 answered on 2026-12-25/26 (docs/ORIGINAL-20261225.md). Every number below is what the real OpenCV 3.4.20 (the library inside the original), built with clang, fused multiply-add and four-value vectors
-- as on arm64, gives for the same picture on the PC, bit for bit (the hash is FNV-1a over the float32 values); tests/cvobj/ makes that comparison on real pictures.
local cv = require('image.cv')
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function pic(w, h, f) local t = {} for y = 0, h - 1 do local l = {} for x = 0, w - 1 do l[x + 1] = string.char(f(x, y)) end t[y + 1] = table.concat(l) end return cv.mat.from_bytes(h, w, 'uint8', table.concat(t)) end
local function colour(w, h, f) local t = {} for y = 0, h - 1 do for x = 0, w - 1 do local b, g, r = f(x, y) t[#t + 1] = string.char(b, g, r) end end return cv.mat.from_bytes(h, w, 'uint8C3', table.concat(t)) end
local P = { win = pic(64, 128, function(x, y) return (x * 3 + y * 5 + (x * y) % 17) % 256 end), step = pic(64, 128, function(x) return x >= 32 and 255 or 0 end), flat = pic(64, 128, function() return 77 end),
  big = pic(131, 137, function(x, y) return (x * 2 + y + (x * y) % 29) % 256 end), col = colour(70, 130, function(x, y) return (x * 7 + y) % 256, (x + y * 3) % 256, (x * y) % 256 end),
  scene = pic(160, 200, function(x, y) return (x >= 60 and x < 100 and y >= 40 and y < 170) and (40 + (y * 3) % 60) or (180 + (x + y) % 40) end) }
local function fnv(m) local d = m:bytes() local h = 1469598103934665603 for i = 1, #d, 4 do h = (h ~ string.unpack('<I4', d, i)) * 1099511628211 end return ('%d %016x'):format(#d // 4, h) end
local function found(r, w) local t = {} for i, q in ipairs(r) do eq(math.type(q.x), 'float') eq(math.type(q.height), 'float') t[i] = ('%d,%d,%d,%d,%.17g'):format(q.x, q.y, q.width, q.height, w[i]) end return #r .. ': ' .. table.concat(t, ' ') end
local function two(...) return select('#', ...), ... end
local mk = cv.objdetect.hog_descriptor eq(cv.hog_descriptor, nil)
local TMP = require('lfs').currentdir() .. '/'

-- ---------- the object ----------
local h = mk() eq(type(h), 'userdata') eq(getmetatable(h).__name, 'cv.vision.hog') eq(getmetatable(h).__index, getmetatable(h)) eq(type(h.compute), 'function') eq(type(h.detect_multi_scale), 'function') eq(type(h.release), 'function')
err("bad argument #1 to '?' (string expected, got number)", mk, 5) err("bad argument #1 to '?' (string expected, got table)", mk, {}) err("bad argument #1 to '?' (string expected, got boolean)", mk, true)
do local n, a, b = two(mk(TMP .. 'cb_cvhog_none.yml')) eq(n, 2) eq(a, nil)
  eq(b, "OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/hog.cpp:153: error: (-215:Assertion failed) !obj[\"winSize\"].empty() in function 'read'\n") end

-- ---------- compute ----------
do local d = h:compute(P.win) eq(tostring(d), 'cv.mat(1x3780x1 float32)') eq(fnv(d), '3780 db687dc8a9ef562f') eq(('%.9g %.9g'):format(d:at(0, 0), d:at(3779, 0)), '0.0332486406 0.124429539') end
eq(fnv(h:compute(P.step)), '3780 eb34cf10e7086c33') eq(fnv(h:compute(P.flat)), '3780 4f0962722c92b233') eq(fnv(h:compute(P.big)), '68040 6fbbb9e77b06e29e') eq(fnv(h:compute(P.col)), '3780 a1e0877381f857e3') eq(fnv(h:compute(P.scene)), '491400 f84c485e4aa69b1a')
eq(fnv(h:compute(cv.cvt_color(P.win, 'gray2bgr'))), '3780 db687dc8a9ef562f') eq(fnv(h:compute(cv.cvt_color(P.col, 'bgr2bgra'))), '3780 a1e0877381f857e3')
err("bad argument #2 to '?' (image is smaller than the HOG window)", h.compute, h, pic(32, 32, function() return 0 end)) err("bad argument #2 to '?' (image is smaller than the HOG window)", h.compute, h, pic(64, 127, function() return 0 end))
err("bad argument #2 to '?' (expected image_object or cv.mat)", h.compute, h, 5) err("bad argument #1 to '?' (cv.vision.hog expected, got number)", h.compute, 5, P.win)
err("bad argument #2 to '?' (unsupported image depth for this operation)", h.compute, h, cv.mat.zeros(128, 64, 'float32'))

-- ---------- detect_multi_scale ----------
do local n, r, w = two(h:detect_multi_scale(P.scene)) eq(n, 2) eq(found(r, w), '0: ') eq(found(h:detect_multi_scale(P.big, {})), '0: ') end
err("bad argument #3 to '?' (table expected, got number)", h.detect_multi_scale, h, P.scene, 5) eq(found(h:detect_multi_scale(pic(32, 32, function() return 0 end))), '0: ')
do local asked = {} h:detect_multi_scale(P.scene, setmetatable({}, { __index = function(_, k) asked[#asked + 1] = k end })) eq(table.concat(asked, ' '), 'stride_x stride_y hit_threshold scale group_threshold') end
err("bad argument #3 to '?' (HOG window strides must be positive multiples of the block stride)", h.detect_multi_scale, h, P.scene, { stride_x = 4, stride_y = 4 }) eq(found(h:detect_multi_scale(P.scene, { stride_x = 16 })), '0: ')
eq(tostring(h:compute(P.win, {})), 'cv.mat(1x3780x1 float32)')

-- ---------- a descriptor from a file ----------
local path = TMP .. 'cb_cvhog_m.yml'
local function model(text) local f = assert(io.open(path, 'w')) f:write(text) f:close() return mk(path) end
local svm = {} for i = 0, 575 do svm[#svm + 1] = ('%.2f'):format(((i * 37) % 21 - 9) / 100) end svm[#svm + 1] = '-0.15'
local YML = '%YAML:1.0\n---\ncb: !!opencv-object-detector-hog\n   winSize: [ 24, 32 ]\n   blockSize: [ 12, 12 ]\n   blockStride: [ 4, 4 ]\n   cellSize: [ 6, 6 ]\n   nbins: 6\n   derivAperture: 1\n   winSigma: 2.5\n' ..
  '   histogramNormType: 0\n   L2HysThreshold: 2.0000000000000001e-01\n   gammaCorrection: 0\n   nlevels: 8\n   signedGradient: 1\n   SVMDetector: [ ' .. table.concat(svm, ',\n       ') .. ' ]\n'
do local m = assert(model(YML)) eq(getmetatable(m).__name, 'cv.vision.hog') eq(fnv(m:compute(P.win)), '68544 59cf118662447bfe') eq(fnv(m:compute(P.col)), '78336 6d5bced94ec79fb3')
  eq(found(m:detect_multi_scale(P.scene)), '1: 65,81,28,37,0.6300708744674921') eq(found(m:detect_multi_scale(P.col)), '1: 20,46,28,37,1.0342054143548012') eq(found(m:detect_multi_scale(P.big)), '1: 51,49,28,37,1.0270970836281776')
  err("bad argument #2 to '?' (image is smaller than the HOG window)", m.compute, m, pic(23, 32, function() return 0 end)) end
do local m = assert(model(YML:gsub('   SVMDetector.*', ''))) eq(fnv(m:compute(P.win)), '68544 59cf118662447bfe') eq(found(m:detect_multi_scale(P.scene)), '0: ') end        -- no classifier in the file: nothing is found
local function says(line, what, fn) return ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/hog.cpp:%d: error: (-215:Assertion failed) %s in function '%s'\n"):format(line, what, fn) end
for _, c in ipairs { { 'hello', "OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/persistence_c.cpp:386: error: (-49:Unknown error code -49) Input file is empty in function 'cvOpenFileStorage_'\n" },
  { '', "OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/persistence_c.cpp:374: error: (-49:Unknown error code -49) Can't read from input stream or input stream is empty in function 'cvOpenFileStorage_'\n" },
  { YML:gsub('   winSize: %[ 24, 32 %]\n', ''), says(153, '!obj["winSize"].empty()', 'read') }, { YML:gsub('winSize: %[ 24, 32 %]', 'winSize: [ 24, 0 ]'), says(158, '!winSize.empty()', 'read') },
  { YML:gsub('   blockSize: %[ 12, 12 %]\n', ''), says(160, '!blockSize.empty()', 'read') }, { YML:gsub('nbins: 6', 'nbins: 0'), says(165, 'nbins > 0', 'read') }, { YML:gsub('nlevels: 8', 'nlevels: 0'), says(171, 'nlevels > 0', 'read') },
  { YML:gsub('cellSize: %[ 6, 6 %]', 'cellSize: [ 5, 6 ]'), says(96, 'blockSize.width % cellSize.width == 0 && blockSize.height % cellSize.height == 0', 'getDescriptorSize') },
  { YML:gsub('%-0%.15 %]', '-0.15, 1. ]'), says(123, 'checkDetectorSize()', 'setSVMDetector') } } do
  local n, a, b = two(model((c[1]))) eq(n, 2) eq(a, nil) eq(b, c[2]) end
-- lists written with dashes, thousands of lines of nothing else: refused at once (the YAML reader is our own)
for i, text in ipairs { ('-\n'):rep(50000), 'cb:\n' .. ('   -\n'):rep(50000), 'cb:\n   winSize:\n      -\n      -\n', 'cb:\n   winSize: [' .. ('-, '):rep(50000), 'cb:\n   winSize: ' .. ('['):rep(50000) } do
  local t = os.clock() local n, a, b = two(model('%YAML:1.0\n---\n' .. text)) eq(n, 2) eq(a, nil) eq(type(b), 'string') assert(os.clock() - t < 2, 'dashes ' .. i .. ': ' .. os.clock() - t) end
os.remove(path)
-- ---------- release ----------
eq(select('#', h:release()), 0) eq(select('#', h:release()), 0) err("bad argument #1 to '?' (object has been released)", h.compute, h, P.win)

-- ---------- cascade_classifier: a file in the old layout of haartraining ----------
-- What cv::CascadeClassifier of OpenCV 3.4.20 finds with the same file and pictures (its plain C++ loops, as the arm64 build runs them).
local function bytes(w, h, f) return pic(w, h, f) end
local edges, corner = bytes(96, 64, function(x, y) return (x // 16) % 2 == 0 and 30 + (y % 5) or 220 - (y % 7) end), bytes(80, 60, function(x, y) return (x > 30 and y > 20) and 255 or 0 end)
local blobs = bytes(120, 90, function(x, y) local dx, dy = x - 60, y - 45 return (dx * dx + dy * dy < 900) and 200 - (x * 3 + y) % 30 or 40 + (x + y * 2) % 25 end)
local function node(rects, tilted, threshold, left, right) return '<_><feature><rects>' .. rects .. '</rects><tilted>' .. tilted .. '</tilted></feature><threshold>' .. threshold .. '</threshold>' .. left .. right .. '</_>' end
local A, B = '<_>0 0 16 16 -1.</_><_>8 0 8 16 2.</_>', '<_>0 0 16 16 -1.</_><_>0 8 16 8 2.</_>'
local OLD = '<?xml version="1.0"?>\n<opencv_storage>\n<cb type_id="opencv-haar-classifier">\n  <size>16 16</size>\n  <stages>\n' ..
  '    <_><trees><_>' .. node(A, 0, '0.3', '<left_val>-1.</left_val>', '<right_val>1.</right_val>') .. '</_></trees><stage_threshold>0.5</stage_threshold><parent>-1</parent><next>-1</next></_>\n' ..
  '    <_><trees><_>' .. node(B, 0, '-0.1', '<left_val>-1.</left_val>', '<right_val>1.</right_val>') .. '</_><_>' .. node(A, 0, '0.5', '<left_val>-1.</left_val>', '<right_val>1.</right_val>') ..
  '</_></trees><stage_threshold>1.5</stage_threshold><parent>0</parent><next>-1</next></_></stages></cb>\n</opencv_storage>\n'
-- trees of two nodes, a feature of three rectangles and a tilted one
local OLD2 = '<?xml version="1.0"?>\n<opencv_storage>\n<cb type_id="opencv-haar-classifier">\n  <size>20 20</size>\n  <stages>\n' ..
  '    <_><trees><_>' .. node('<_>2 2 16 16 -1.</_><_>6 6 8 8 4.</_>', 0, '0.05', '<left_val>-0.9</left_val>', '<right_node>1</right_node>') .. node('<_>0 4 18 12 -1.</_><_>6 4 6 12 3.</_>', 0, '-0.02', '<left_val>0.2</left_val>', '<right_val>0.8</right_val>') ..
  '</_><_>' .. node('<_>10 1 4 4 -1.</_><_>10 1 2 2 2.</_><_>8 3 2 2 2.</_>', 1, '0.01', '<left_val>0.1</left_val>', '<right_val>-0.1</right_val>') .. '</_></trees><stage_threshold>0.6</stage_threshold><parent>-1</parent><next>-1</next></_></stages></cb>\n</opencv_storage>\n'
local cascade = cv.objdetect.cascade_classifier local cpath = TMP .. 'cb_cvhog_old.xml'
local function load(text) local f = assert(io.open(cpath, 'w')) f:write(text) f:close() return cascade(cpath) end
local function rects(r) for _, q in ipairs(r) do eq(math.type(q.x), 'float') eq(math.type(q.width), 'float') end table.sort(r, function(a, b) if a.y ~= b.y then return a.y < b.y end if a.x ~= b.x then return a.x < b.x end return a.width < b.width end)
  local t = {} for i, q in ipairs(r) do t[i] = ('%d,%d,%d,%d'):format(q.x, q.y, q.width, q.height) end return #r .. ': ' .. table.concat(t, ' ') end
do local c = assert(load(OLD)) eq(getmetatable(c).__name, 'cv.vision.cascade') eq(rects(c:detect_multi_scale(edges)), '3: 36,19,23,23 5,20,22,22 69,20,21,21') eq(rects(c:detect_multi_scale(corner)), '1: 16,17,23,23') eq(rects(c:detect_multi_scale(blobs)), '1: 19,19,30,30')
  eq(rects(c:detect_multi_scale(bytes(8, 8, function() return 0 end))), '0: ') c:release() end
do local c = assert(load(OLD2)) eq(rects(c:detect_multi_scale(edges)), '3: 10,16,29,29 42,16,30,30 73,21,21,21') eq(rects(c:detect_multi_scale(corner)), '2: 8,15,23,23 32,15,30,30') eq(rects(c:detect_multi_scale(blobs)), '13: 84,2,21,21 8,4,21,21 92,11,21,21 10,14,21,21 94,22,20,20 43,26,36,36 6,29,21,21 94,35,21,21 6,41,21,21 94,48,20,20 6,54,21,21 88,63,21,21 11,64,21,21') c:release() end
-- what the library's reader refuses, with its own sentence (the first one as the original answered it on 2026-12-26, the others as OpenCV 3.4.20 words them on the PC): a weight or threshold written as
-- a whole number, a rectangle outside the window, a node that points backwards, a missing leaf, ...; the last one (a tilted rectangle that leaves the window) the library reports at the first detection
local function osays(line, text, fn, code) return ("OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/objdetect/src/haar.cpp:%d: error: (%s) %s in function '%s'\n"):format(line, code or '-2:Unspecified error', text, fn or 'icvReadHaarClassifier') end
for i, c in ipairs { { OLD:gsub('8 0 8 16 2%.', '8 0 8 16 2'), osays(1788, 'weight must be real number. (stage 0, tree 0, node 0, rect 1)') }, { OLD:gsub('<threshold>0%.3<', '<threshold>1<'), osays(1815, 'threshold must be real number. (stage 0, tree 0, node 0)') },
  { OLD:gsub('8 0 8 16 2%.', '9 0 8 16 2.'), osays(1770, 'width must be positive integer and (x + width) must not exceed window width. (stage 0, tree 0, node 0, rect 1)') },
  { OLD2:gsub('<right_node>1<', '<right_node>0<'), osays(1864, 'right node must be valid node number. (stage 0, tree 0, node 0)') }, { OLD:gsub('<right_val>1%.</right_val>', '', 1), osays(1876, 'right node or right value must be specified. (stage 0, tree 0, node 0)') },
  { OLD:gsub('<size>16 16</size>', '<size>16</size>'), osays(1632, 'size node is not a valid sequence.') }, { OLD:gsub('<parent>0</parent>', '<parent>2</parent>'), osays(1923, 'parent must be integer number. (stage 1)') },
  { OLD2:gsub('10 1 4 4 %-1%.', '2 1 4 4 -1.'), osays(208, 'rectangle #0 of the classifier #1 of the stage classifier #0 is not inside the reference (original) cascade window', 'icvCreateHidHaarClassifierCascade', '-27:Null pointer') } } do
  local a, b = load((c[1])) eq(a, nil, i) eq(b, c[2], i) end
os.remove(cpath)
