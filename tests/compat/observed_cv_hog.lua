-- image.cv: objdetect.hog_descriptor. The argument check, the sentence for a file that cannot be read, the object's name and methods and the shape of compute's result as the original 1.3.8-20261225
-- answered on 2026-12-25 (docs/ORIGINAL-20261225.md). Every number below is what the real OpenCV 3.4.20 (the library inside the original), built with clang, fused multiply-add and four-value vectors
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
local function found(r, w) local t = {} for i, q in ipairs(r) do t[i] = ('%d,%d,%d,%d,%.17g'):format(q.x, q.y, q.width, q.height, w[i]) end return #r .. ': ' .. table.concat(t, ' ') end
local function two(...) return select('#', ...), ... end
local mk = cv.objdetect.hog_descriptor eq(cv.hog_descriptor, nil)
local TMP = require('lfs').currentdir() .. '/'

-- ---------- the object ----------
local h = mk() eq(type(h), 'userdata') eq(getmetatable(h).__name, 'cv.vision.hog') eq(getmetatable(h).__index, getmetatable(h)) eq(type(h.compute), 'function') eq(type(h.detect_multi_scale), 'function') eq(h.release, nil)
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
err("bad argument #3 to '?' (table expected, got number)", h.detect_multi_scale, h, P.scene, 5) err("bad argument #2 to '?' (image is smaller than the HOG window)", h.detect_multi_scale, h, pic(32, 32, function() return 0 end))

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
os.remove(path)
