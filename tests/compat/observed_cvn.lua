-- The same calls as on the original engine (iPhone 6s, iOS 15.8.8, version 1.3.8, 2026-12-24) and the lines it printed; each has to appear again. Long lines: length and hash. Left out: lines that hang on
-- the last digits of its arithmetic (Lab, matching, lines) and what needs the phone. image.cv: arguments, options ({ inplace =, return_image =, return_threshold =, return_hierarchy = ... }), words and numbers
-- for kinds, messages, number of results, colours and scalars, what is left unchanged; pictures, pos, color, matrix_dict.
-- Since 2026-12-25 the reference is 1.3.8-20261225: a contour that is no table is named as that version names it ("table expected, got ..."); the older one said "(contour)" for those too.
local lines = {} local function print(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end lines[#lines + 1] = table.concat(t, '\t') end
local function short(x) x = x:gsub('(%[string \\*"\\*"%]):%d+:', '%1:#:') if #x <= 110 then return x end local v = 5381 for i = 1, #x do v = (v * 33 + x:byte(i)) & 0xffffffffffff end return ('%s #%d %x'):format(x:match('^[^\t]*'), #x, v) end
local function told(name, want) local have = {} for _, x in ipairs(lines) do x = short(x) have[x] = (have[x] or 0) + 1 end lines = {} for x in want:gmatch('[^\n]+') do if (have[x] or 0) < 1 then local key, near = x:match('^[^\t#]*'), '' for y in pairs(have) do if y:sub(1, #key) == key then near = near .. '\n  have ' .. y end end error(name .. ': want ' .. x .. near, 0) end have[x] = have[x] - 1 end end
local cv = require 'image.cv'
local function s(v, d) d = d or 0 if cv.is(v) then local r = { tostring(v) } local ok, i = pcall(v.to_image, v) if ok and image.is(i) then local w, h = i:size() local o = {} for y = 0, math.min(h, 40) - 1 do for x = 0, math.min(w, 40) - 1 do o[#o + 1] = ('%06x'):format(i:get_color(x, y) & 0xffffff) end end local q = table.concat(o) r[2] = q:md5():sub(1, 8) .. ':' .. q:sub(1, 48) end local ok, a = pcall(v.sum, v) r[#r + 1] = s(a, 1) return table.concat(r, ' ') elseif image.is(v) then local w, h = v:size() local o = {} for y = 0, math.min(h, 40) - 1 do for x = 0, math.min(w, 40) - 1 do o[#o + 1] = ('%06x'):format(v:get_color(x, y) & 0xffffff) end end local q = table.concat(o) return 'img' .. w .. 'x' .. h .. ' ' .. q:md5():sub(1, 8) .. ':' .. q:sub(1, 36) elseif type(v) == 'table' then if d > 3 then return '{…}' end local k = {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) if math.type(a) and math.type(b) then return a < b end return tostring(a) < tostring(b) end) local o = {} for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. s(v[a], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif type(v) == 'string' then return ('%q'):format(#v > 160 and v:sub(1, 160) .. '…' .. #v or v):gsub('\\\n', '\\n') elseif type(v) == 'function' or type(v) == 'userdata' or type(v) == 'thread' then return type(v) end if math.type(v) == 'float' then return 'f' .. ('%.6g'):format(v) end return tostring(v) end
local function p(name, f, ...) local r = table.pack(pcall(f, ...)) local o = {} for i = 1, r.n do o[i] = (s(r[i]):gsub('0x%x+', '0x')) end print(name, r.n - 1 .. ':' .. table.concat(o, ' | ')) end
local function pic(w, h) local a = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do a:set_color(x, y, (x * 37 + y * 11) % 256 << 16 | (x * 5 + y * 53) % 256 << 8 | (x * y * 7 + 13) % 256) end end return a end
do -- matrices and conversions
local isboth = cv.is
local a = pic(12, 10) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY')
for i = -1, 12 do p('cvt ' .. i, cv.cvt_color, M, i) end
for _, i in ipairs { 32, 40, 41, 44, 45, 46, 48, 50, 52, 54, 55, 56, 57, 66, 82, 100, 1000 } do p('cvt ' .. i, cv.cvt_color, M, i) end
for _, i in ipairs { 'bgr2gray', 'BGR2GRAY', 'COLOR_BGR2GRAY', 'BGRA2GRAY', 'RGB2GRAY', 'RGBA2GRAY', 'BGR2HSV', 'BGR2Lab', 'BGR2LAB', 'BGR2HLS', 'BGR2YCrCb', 'BGR2XYZ', 'BGR2YUV', 'BGR2LUV', 'BGR2Luv', 'BGR2BGRA', 'BGRA2BGR', 'BGR2RGB', 'BGRA2RGBA', 'BGRA2RGB', 'BGR2HSV_FULL', 'nope', '', 'gray', 'GRAY', 'hsv' } do p('cvs ' .. i, cv.cvt_color, M, i) end
local C3 = cv.cvt_color(M, 'BGRA2BGR') p('C3', function() return C3 end)
for _, i in ipairs { 'GRAY2BGR', 'GRAY2BGRA', 'GRAY2RGB', 'GRAY2RGBA' } do p('cvg ' .. i, cv.cvt_color, G, i) end
local H = cv.cvt_color(C3, 'BGR2HSV') for _, i in ipairs { 'HSV2BGR', 'HSV2RGB', 'HLS2BGR', 'Lab2BGR', 'YCrCb2BGR', 'XYZ2BGR', 'YUV2BGR' } do p('cvh ' .. i, cv.cvt_color, H, i) end
p('cvt nil', cv.cvt_color, M) p('cvt bool', cv.cvt_color, M, true) p('cvt 6.0', cv.cvt_color, M, 6.0) p('cvt 6.5', cv.cvt_color, M, 6.5) p('cvt "6"', cv.cvt_color, M, '6') p('cvt none', cv.cvt_color) p('cvt m', function() return M:cvt_color(6) end) p('cvt m nil', function() return M:cvt_color() end) p('cvt img', cv.cvt_color, a, 6) p('cvt 1', cv.cvt_color, 1, 6)
for _, k in ipairs { 'width', 'height', 'rows', 'cols', 'empty', 'total', 'release', 'step', 'at', 'get', 'set', 'data', 'copy', 'ptr', 'reshape', 'roi', 'crop', 'row', 'col', 'dims', 'new', 'zeros', 'approx_poly_dp', 'contour_area' } do p('m.' .. k, function() return M[k] end) end
p('size', M.size, M) p('shape', M.shape, M) p('shape g', G.shape, G) p('channels', M.channels, M) p('depth', M.depth, M) p('type', M.type, M) p('g type', G.type, G) p('ts', tostring, M) p('len', function() return #M end) p('eq', function() return M == M, M == M:clone() end) p('call', function() return M() end) p('set', function() M.x = 1 end) p('idx1', function() return M[1] end) p('is', cv.is, M) p('is a', cv.is, a) p('is 0', cv.is) p('ctype', cv.type, M) p('ctype a', cv.type, a) p('ctype n', cv.type, 1) p('ctype 0', cv.type) p('image.is', image.is, M) p('image.type', image.type, M) p('image.type a', image.type, a) p('image.type n', image.type, 1) p('image.type 0', image.type)
p('version', cv.version) p('to_image', cv.to_image, M) p('to_image g', cv.to_image, G) p('to_image m', M.to_image, M) p('to_image 0', cv.to_image) p('to_image a', cv.to_image, a) p('from 0', cv.from_image) p('from 1', cv.from_image, 1) p('from M', cv.from_image, M) p('mt', function() return type(getmetatable(M)), type(getmetatable(M).__index), getmetatable(M).__name, getmetatable(M).__index == cv.mat end) p('cv.mat', function() return type(cv.mat), type(cv.mat.new), type(getmetatable(cv.mat)) end) p('add method', function() getmetatable(M).cvn_x = function(q) return q:channels() end return M:cvn_x(), G:cvn_x() end) p('add method2', function() cv.mat.cvn_y = function(q) return q:channels() end return M:cvn_y() end)
for _, d in ipairs { 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64', 'float', 'nope', 5, 0 } do p('astype ' .. d, function() local q = G:astype(d) return q, q:type(), q:depth(), (q:to_image()) end) end p('astype 0', function() return G:astype() end) p('astype 2', function() return G:astype('float32', 0.5, 3) end) p('astype b', function() return G:astype('uint8', 2) end) p('astype c', function() return G:astype('uint8', -1, 10) end)
p('clone', M.clone, M) p('clone x', function() return M.clone() end) p('clone y', function() return M.clone(a) end) p('size0', function() return M.size() end) p('size a', function() return M.size(a) end) p('dot', function() return M.nope() end)
for _, k in ipairs { 'ORIENTATION', 'COLOR_BGR2GRAY', 'THRESH_BINARY', 'RETR_EXTERNAL', 'CHAIN_APPROX_SIMPLE', 'TM_CCOEFF_NORMED', 'INTER_LINEAR', 'imread', 'imwrite', 'mat_new', 'zeros', 'ones', 'hough_circles', 'hough_lines' } do p('cv.' .. k, function() return cv[k] end) end
cv.is, cv.mat.cvn_y = isboth, nil
told('matrices and conversions', [=[
cvt -1	1:false | "invalid cvt_color code: -1"
cvt 0	1:false | "invalid cvt_color code: 0"
cvt 1	1:false | "invalid cvt_color code: 1"
cvt 2	1:false | "invalid cvt_color code: 2"
cvt 3	1:false | "invalid cvt_color code: 3"
cvt 4	1:false | "invalid cvt_color code: 4"
cvt 5	1:false | "invalid cvt_color code: 5"
cvt 6	1:false | "invalid cvt_color code: 6"
cvt 7	1:false | "invalid cvt_color code: 7"
cvt 8	1:false | "invalid cvt_color code: 8"
cvt 9	1:false | "invalid cvt_color code: 9"
cvt 10	1:false | "invalid cvt_color code: 10"
cvt 11	1:false | "invalid cvt_color code: 11"
cvt 12	1:false | "invalid cvt_color code: 12"
cvt 32	1:false | "invalid cvt_color code: 32"
cvt 40	1:false | "invalid cvt_color code: 40"
cvt 41	1:false | "invalid cvt_color code: 41"
cvt 44	1:false | "invalid cvt_color code: 44"
cvt 45	1:false | "invalid cvt_color code: 45"
cvt 46	1:false | "invalid cvt_color code: 46"
cvt 48	1:false | "invalid cvt_color code: 48"
cvt 50	1:false | "invalid cvt_color code: 50"
cvt 52	1:false | "invalid cvt_color code: 52"
cvt 54	1:false | "invalid cvt_color code: 54"
cvt 55	1:false | "invalid cvt_color code: 55"
cvt 56	1:false | "invalid cvt_color code: 56"
cvt 57	1:false | "invalid cvt_color code: 57"
cvt 66	1:false | "invalid cvt_color code: 66"
cvt 82	1:false | "invalid cvt_color code: 82"
cvt 100	1:false | "invalid cvt_color code: 100"
cvt 1000	1:false | "invalid cvt_color code: 1000"
cvs bgr2gray #120 6983fdc40833
cvs BGR2GRAY #120 32b8aaafd753
cvs COLOR_BGR2GRAY	1:false | "invalid cvt_color code: COLOR_BGR2GRAY"
cvs BGRA2GRAY #121 802f9a6a4f34
cvs RGB2GRAY #120 8942cac89264
cvs RGBA2GRAY #121 e1a8a29b8a45
cvs BGR2HSV #153 d6151e6a0552
cvs BGR2HLS	1:false | "invalid cvt_color code: BGR2HLS"
cvs BGR2YCrCb #157 a5c96b52954
cvs BGR2XYZ	1:false | "invalid cvt_color code: BGR2XYZ"
cvs BGR2YUV	1:false | "invalid cvt_color code: BGR2YUV"
cvs BGR2LUV	1:false | "invalid cvt_color code: BGR2LUV"
cvs BGR2Luv	1:false | "invalid cvt_color code: BGR2Luv"
cvs BGR2BGRA #174 8757ca8cfccf
cvs BGRA2BGR #156 2ad6ffae4fea
cvs BGR2RGB #173 a00116bca239
cvs BGRA2RGBA #175 a91550c78c7b
cvs BGRA2RGB	1:false | "invalid cvt_color code: BGRA2RGB"
cvs BGR2HSV_FULL	1:false | "invalid cvt_color code: BGR2HSV_FULL"
cvs nope	1:false | "invalid cvt_color code: nope"
cvs 	1:false | "invalid cvt_color code: "
cvs gray	1:false | "invalid cvt_color code: gray"
cvs GRAY	1:false | "invalid cvt_color code: GRAY"
cvs hsv	1:false | "invalid cvt_color code: hsv"
C3 #146 a18d57a8b10b
cvg GRAY2BGR #156 fb75c314fe71
cvg GRAY2BGRA #175 19feba557817
cvg GRAY2RGB #156 b124e35d4271
cvg GRAY2RGBA #175 52594def3c17
cvh HSV2BGR #155 34c9a53cf2a8
cvh HSV2RGB #155 e5e1f322b5bb
cvh HLS2BGR	1:false | "invalid cvt_color code: HLS2BGR"
cvh YCrCb2BGR #155 b9af0b34e95b
cvh XYZ2BGR	1:false | "invalid cvt_color code: XYZ2BGR"
cvh YUV2BGR	1:false | "invalid cvt_color code: YUV2BGR"
cvt nil	1:false | "bad argument #2 to 'image.cv.cvt_color' (string expected, got no value)"
cvt bool	1:false | "bad argument #2 to 'image.cv.cvt_color' (string expected, got boolean)"
cvt 6.0	1:false | "invalid cvt_color code: 6.0"
cvt 6.5	1:false | "invalid cvt_color code: 6.5"
cvt "6"	1:false | "invalid cvt_color code: 6"
cvt none	1:false | "bad argument #1 to 'image.cv.cvt_color' (expected image_object or cv.mat)"
cvt m	1:false | "[string \"\"]:#: invalid cvt_color code: 6"
cvt m nil	1:false | "[string \"\"]:#: bad argument #1 to 'cvt_color' (string expected, got no value)"
cvt img	1:false | "invalid cvt_color code: 6"
cvt 1	1:false | "bad argument #1 to 'image.cv.cvt_color' (expected image_object or cv.mat)"
m.empty	1:true | nil
m.total	1:true | nil
m.release	1:true | nil
m.step	1:true | nil
m.data	1:true | nil
m.ptr	1:true | nil
m.reshape	1:true | function
m.roi	1:true | function
m.row	1:true | nil
m.col	1:true | nil
m.dims	1:true | nil
m.new	1:true | nil
m.zeros	1:true | nil
m.approx_poly_dp	1:true | nil
m.contour_area	1:true | nil
size	2:true | 12 | 10
shape	1:true | {1=10,2=12,3=4,channels=4,cols=12,rows=10}
shape g	1:true | {1=10,2=12,3=1,channels=1,cols=12,rows=10}
channels	1:true | 4
depth	1:true | "uint8"
type	1:true | "uint8C4"
g type	1:true | "uint8C1"
ts	1:true | "cv.mat(12x10x uint8)"
len	1:false | "[string \"\"]:#: attempt to get length of a userdata value (upvalue 'M')"
eq	2:true | true | false
call	1:false | "[string \"\"]:#: attempt to call a userdata value (upvalue 'M')"
set	1:false | "[string \"\"]:#: attempt to index a userdata value (upvalue 'M')"
idx1	1:true | nil
is	1:true | true
is a	1:true | true
is 0	1:true | false
ctype	1:true | "cv.mat"
ctype a	1:true | "image_object"
ctype n	1:true | nil
ctype 0	1:true | nil
image.is	1:true | false
image.type	1:true | nil
image.type a	1:true | "image"
image.type n	1:true | nil
image.type 0	1:true | nil
version	1:true | "3.4.20"
to_image	1:true | image: 0x "attempt to call a nil value"
to_image g	1:true | image: 0x "attempt to call a nil value"
to_image m	1:true | image: 0x "attempt to call a nil value"
to_image 0	1:false | "bad argument #1 to 'image.cv.to_image' (expected image_object or cv.mat)"
to_image a	1:true | image: 0x "attempt to call a nil value"
mt	4:true | "table" | "table" | "cv.mat" | false
cv.mat	3:true | "table" | "nil" | "nil"
add method	2:true | 4 | 1
add method2	1:false | "[string \"\"]:#: attempt to call a nil value (method 'cvn_y')"
astype uint8 #184 9638ed5e9f80
astype int8 #180 b2f0735d8a7
astype uint16 #188 82eec4b7961c
astype int16 #184 855745c55ca8
astype int32 #184 ee2663ba6660
astype float32 #192 fae07d72fafe
astype float64 #192 9dcbebd3be32
astype float #190 ca9be1e208b9
astype nope	1:false | "[string \"\"]:#: invalid astype target: nope"
astype 5	1:false | "[string \"\"]:#: invalid astype target: 5"
astype 0	1:false | "[string \"\"]:#: invalid astype target: 0"
astype 0	1:false | "[string \"\"]:#: bad argument #1 to 'astype' (string expected, got no value)"
astype 2	1:false | "attempt to index a number value"
astype b	1:false | "attempt to index a number value"
astype c	1:false | "attempt to index a number value"
clone #167 49b0965cac6b
clone x	1:false | "[string \"\"]:#: bad argument #1 to 'clone' (expected image_object or cv.mat)"
clone y #169 367970c494c4
size0	1:false | "[string \"\"]:#: bad argument #1 to 'size' (expected image_object or cv.mat)"
size a	2:true | 12 | 10
dot	1:false | "[string \"\"]:#: attempt to call a nil value (field 'nope')"
cv.ORIENTATION	1:true | nil
cv.COLOR_BGR2GRAY	1:true | nil
cv.THRESH_BINARY	1:true | nil
cv.RETR_EXTERNAL	1:true | nil
cv.CHAIN_APPROX_SIMPLE	1:true | nil
cv.TM_CCOEFF_NORMED	1:true | nil
cv.INTER_LINEAR	1:true | nil
cv.imread	1:true | nil
cv.imwrite	1:true | nil
cv.mat_new	1:true | nil
cv.zeros	1:true | nil
cv.ones	1:true | nil
cv.hough_circles	1:true | function
cv.hough_lines	1:true | nil
]=]) end
do -- thresholds, filters, borders, templates
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32')
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local function W() local i = image.new(40, 30) for y = 0, 29 do for x = 0, 39 do i:set_color(x, y, 0) end end for y = 8, 19 do for x = 10, 25 do i:set_color(x, y, 0xffffff) end end for y = 12, 15 do for x = 14, 19 do i:set_color(x, y, 0) end end i:set_color(3, 3, 0xffffff) return i end
local B = cv.cvt_color(W(), 'BGRA2GRAY')
for _, k in ipairs { 0, 1, 2, 3, 4, 8, 9, 16, 17, 7, -1, 'binary', 'BINARY', 'binary_inv', 'trunc', 'tozero', 'to_zero', 'tozero_inv', 'otsu', 'binary+otsu', 'binary|otsu', 'binary_otsu', 'triangle', 'THRESH_BINARY', 'nope', '', true, {}, 1.5 } do p('thr ' .. tostring(k):gsub('table.*', 't'), cv.threshold, G, 100, 255, k) end
p('thr0', cv.threshold, G) p('thr1', cv.threshold, G, 100) p('thr2', cv.threshold, G, 100, 255) p('thr s', cv.threshold, G, '100', '200') p('thr c', cv.threshold, C3, 100, 255, 'binary') p('thr m', function() return G:threshold(100, 200, 'binary_inv') end) p('thr m0', function() return G:threshold() end) p('thr img', cv.threshold, a, 100, 255) p('thr M', cv.threshold, M, 100, 255) p('thr nil', cv.threshold, nil, 100, 255) p('thr t', cv.threshold, G, {}, 255) p('thr F', cv.threshold, F, 100.5, 1)
p('blur 0', cv.blur, G) p('blur 1', cv.blur, G, 3) p('blur 2', cv.blur, G, 3, 5) p('blur t', cv.blur, G, { 3, 3 }) p('blur f', cv.blur, G, 3.5) p('blur s', cv.blur, G, '3') p('blur C', cv.blur, C3, 3, 3) p('blur M', function() return M:blur(3, 3) end) p('blur b', cv.blur, G, 3, 3, 'replicate') p('blur b4', cv.blur, G, 3, 3, 4) p('blur bt', cv.blur, G, 3, 3, { border = 'replicate' }) p('blur F', cv.blur, F, 3, 3)
p('gb 0', cv.gaussian_blur, G) p('gb 1', cv.gaussian_blur, G, 3) p('gb 2', cv.gaussian_blur, G, 3, 3) p('gb 21', cv.gaussian_blur, G, 5, 1) p('gb 3', cv.gaussian_blur, G, 5, 5, 1.5) p('gb 4', cv.gaussian_blur, G, 5, 3, 1.5, 0.5) p('gb s', cv.gaussian_blur, G, '3', '3', '1') p('gb 00', cv.gaussian_blur, G, 0, 0, 1) p('gb t', cv.gaussian_blur, G, { 3, 3 }, 0) p('gb b', cv.gaussian_blur, G, 5, 5, 0, 0, 'replicate') p('gb bn', cv.gaussian_blur, G, 5, 5, 0, 0, 1) p('gb C', function() return C3:gaussian_blur(5, 5, 0) end)
p('med 0', cv.median_blur, G) p('med 3', cv.median_blur, G, 3) p('med 5', cv.median_blur, G, 5) p('med s', cv.median_blur, G, '3') p('med C', cv.median_blur, C3, 3) p('med t', cv.median_blur, G, {})
p('bil 0', cv.bilateral_filter, G) p('bil 1', cv.bilateral_filter, G, 5) p('bil 2', cv.bilateral_filter, G, 5, 50) p('bil', cv.bilateral_filter, G, 5, 50, 50) p('bil C', cv.bilateral_filter, C3, 5, 50, 50)
for _, k in ipairs { 0, 1, 2, 3, 'external', 'EXTERNAL', 'RETR_EXTERNAL', 'list', 'ccomp', 'tree', 'nope', true } do p('fc ' .. tostring(k), cv.find_contours, B, k) end for _, k in ipairs { 1, 2, 'none', 'simple', 'tc89_l1', 'tc89_kcos', 'CHAIN_APPROX_SIMPLE', 'nope' } do p('fcm ' .. tostring(k), cv.find_contours, B, 'external', k) end
p('fc 0', cv.find_contours, B) p('fc h', function() return select('#', cv.find_contours(B, 'tree', 'simple')) end) p('fc t', function() return B:find_contours({ mode = 'list', method = 'none' }) end) p('fc img', cv.find_contours, W()) p('fc nil', cv.find_contours) p('fc empty', function() return cv.find_contours(cv.bitwise_and(B, 0)) end) p('fc self', function() local k = B:clone() k:find_contours('external') return k:sum() end)
for _, k in ipairs { 0, 1, 2, 3, 4, 5, 'sqdiff', 'sqdiff_normed', 'ccorr', 'ccorr_normed', 'ccoeff', 'ccoeff_normed', 'CCOEFF_NORMED', 'TM_CCOEFF_NORMED', 'nope', true } do p('mt ' .. tostring(k), function() local r = cv.match_template(G, cv.get_rect_sub_pix(G, 5, 4, { x = 7, y = 5 }), k) return r:type(), r:shape(), r:min_max_loc() end) end
p('mt d', function() local T = cv.get_rect_sub_pix(G, 5, 4, { x = 7, y = 5 }) local r = cv.match_template(G, T) return r, r:min_max_loc(), select('#', cv.match_template(G, T)), select('#', r:min_max_loc()) end) p('mt 0', cv.match_template) p('mt 1', cv.match_template, G) p('mt n', cv.match_template, G, 5) p('mt m', function() return G:match_template(cv.get_rect_sub_pix(G, 5, 4, { x = 7, y = 5 }), 'ccorr_normed') end) p('mt mask', function() local T = cv.get_rect_sub_pix(G, 5, 4, { x = 7, y = 5 }) return cv.match_template(G, T, 'ccorr_normed', T) end)
p('mml', function() local r = G:min_max_loc() return r, math.type(r.min_val), math.type(r.min_loc.x), r.minVal, r[1] end) p('mml mask', function() return G:min_max_loc(cv.threshold(G, 100, 255)) end) p('mml F', function() return F:min_max_loc() end) p('mml 0', cv.min_max_loc) p('mml 1', cv.min_max_loc, 1)
cv.is, cv.mat.cvn_y = isboth, nil
told('thresholds, filters, borders, templates', [=[
thr 0 #114 88600d316193
thr 1 #114 a8800c1a9273
thr 2 #114 be5f5bcc36da
thr 3 #114 409238754fc5
thr 4 #112 d3255c809e46
thr 8 #114 dd3952d35eaf
thr 9 #114 fe6d77077012
thr 16 #115 d6598dfd35f
thr 17 #115 39c3c0952d8f
thr 7	1:true | cv.mat(16x12x1 uint8) aba61488:000000000000000000000000000000000000000000000000 {1=f0,b=f0}
thr -1	1:true | cv.mat(16x12x1 uint8) aba61488:000000000000000000000000000000000000000000000000 {1=f0,b=f0}
thr binary #119 d9db8dccb768
thr BINARY #119 20321efcc2a8
thr binary_inv #123 c1484062cf73
thr trunc #118 a5b4f3b4cc54
thr tozero #119 c0a5b5b16955
thr to_zero #120 51a4047d3a54
thr tozero_inv #121 a16ff24d9341
thr otsu #117 f27d6a9d342
thr binary+otsu #124 cb98c33212b2
thr binary|otsu #124 32a294cb6b23
thr binary_otsu #124 dbeabba7166
thr triangle #121 32a753c3c6e
thr THRESH_BINARY #126 366fbdf4ccf5
thr nope #117 bf76deb49475
thr  #113 43742aa3e103
thr true	1:false | "bad argument #4 to 'image.cv.threshold' (string expected, got boolean)"
thr t	1:false | "bad argument #4 to 'image.cv.threshold' (string expected, got table)"
thr 1.5 #116 df7c07c17337
thr0	1:false | "bad argument #2 to 'image.cv.threshold' (number expected, got no value)"
thr1	1:false | "bad argument #3 to 'image.cv.threshold' (number expected, got no value)"
thr2 #113 9cd282fa4655
thr s #114 345084acba8f
thr c #150 9933330d63c1
thr m #114 c72c5e36fc88
thr m0	1:false | "[string \"\"]:#: bad argument #1 to 'threshold' (number expected, got no value)"
thr img #170 eb440c19ad45
thr M #168 f1584417b9b5
thr nil	1:false | "bad argument #1 to 'image.cv.threshold' (expected image_object or cv.mat)"
thr t	1:false | "bad argument #2 to 'image.cv.threshold' (number expected, got table)"
thr F #112 c50ef77e6210
blur 0	1:false | "bad argument #2 to 'image.cv.blur' (number expected, got no value)"
blur 1 #115 d5a9d18c14
blur 2	1:false | "attempt to index a number value"
blur t	1:false | "bad argument #2 to 'image.cv.blur' (number expected, got table)"
blur f	1:false | "bad argument #2 to 'image.cv.blur' (number has no integer representation)"
blur s #115 4884edb8ff96
blur C	1:false | "attempt to index a number value"
blur M	1:false | "attempt to index a number value"
blur b	1:false | "attempt to index a number value"
blur b4	1:false | "attempt to index a number value"
blur bt	1:false | "attempt to index a number value"
blur F	1:false | "attempt to index a number value"
gb 0	1:false | "bad argument #2 to 'image.cv.gaussian_blur' (number expected, got no value)"
gb 1	1:false | "bad argument #3 to 'image.cv.gaussian_blur' (number expected, got no value)"
gb 2 #113 8d608f0aef90
gb 21 #114 35360860e0ed
gb 3 #113 124a84e02ee4
gb 4 #113 706594e844e7
gb s #113 7dea8808d342
gb 00 #114 792082fdebef
gb t	1:false | "bad argument #2 to 'image.cv.gaussian_blur' (number expected, got table)"
gb b #113 abf6fcec1da4
gb bn	1:false | "attempt to index a number value"
gb C #149 449f0cbac490
med 0	1:false | "bad argument #2 to 'image.cv.median_blur' (number expected, got no value)"
med 3 #114 eed7f8a15f27
med 5 #114 37d5e7c608db
med s #114 d743dd62c767
med C #150 86e4a73495da
med t	1:false | "bad argument #2 to 'image.cv.median_blur' (number expected, got table)"
bil 0	1:false | "bad argument #2 to 'image.cv.bilateral_filter' (number expected, got no value)"
bil 1	1:false | "bad argument #3 to 'image.cv.bilateral_filter' (number expected, got no value)"
bil 2	1:false | "bad argument #4 to 'image.cv.bilateral_filter' (number expected, got no value)"
bil #112 b6fe915aa300
bil C #150 1c6e218d249c
fc 0	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fc 1 #205 49beb98da26f
fc 2 #205 c4bb1fa212d0
fc 3 #205 c9a049d63bf1
fc external	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fc EXTERNAL	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fc RETR_EXTERNAL	1:false | "invalid contour mode: RETR_EXTERNAL"
fc list #208 356d73c93aba
fc ccomp #209 475a01a5bfb0
fc tree #208 656df5808bee
fc nope	1:false | "invalid contour mode: nope"
fc true	1:false | "bad argument #2 to 'image.cv.find_contours' (string expected, got boolean)"
fcm 1 #211 275a52a76836
fcm 2	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fcm none #214 25fa18c458d5
fcm simple	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fcm tc89_l1	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fcm tc89_kcos	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fcm CHAIN_APPROX_SIMPLE	1:false | "invalid contour approximation method: CHAIN_APPROX_SIMPLE"
fcm nope	1:false | "invalid contour approximation method: nope"
fc 0	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fc h	1:true | 1
fc t	1:false | "[string \"\"]:#: bad argument #1 to 'find_contours' (string expected, got table)"
fc img	1:true | {1={1={x=10,y=8},2={x=10,y=19},3={x=25,y=19},4={x=25,y=8}},2={1={x=3,y=3}}}
fc nil	1:false | "bad argument #1 to 'image.cv.find_contours' (expected image_object or cv.mat)"
fc empty	1:false | "[string \"\"]:#: bad argument #2 to 'bitwise_and' (expected image_object or cv.mat)"
fc self	1:true | {1=f43095,b=f43095}
mt 0 #139 1ab1ca55817b
mt 1 #145 9099e0f26ce4
mt 2 #140 de1851093b34
mt 3 #144 b9ec7d466625
mt 4 #141 fa3271bf137
mt sqdiff #144 9b587365c7c8
mt sqdiff_normed #157 a5db4528974
mt ccorr #144 b04e01a7afbb
mt ccorr_normed #155 ea2caf7e8acf
mt ccoeff #146 67bf0dcffa69
mt TM_CCOEFF_NORMED	1:false | "[string \"\"]:#: invalid template match method: TM_CCOEFF_NORMED"
mt nope	1:false | "[string \"\"]:#: invalid template match method: nope"
mt true	1:false | "[string \"\"]:#: bad argument #3 to 'match_template' (string expected, got boolean)"
mt 0	1:false | "bad argument #1 to 'image.cv.match_template' (expected image_object or cv.mat)"
mt 1	1:false | "bad argument #2 to 'image.cv.match_template' (expected image_object or cv.mat)"
mt n	1:false | "bad argument #2 to 'image.cv.match_template' (expected image_object or cv.mat)"
mt m #118 a6a19fcf055e
mt mask #121 ed27ac3fb21d
mml	5:true | {max_loc={x=5,y=4},max_val=f225,min_loc={x=0,y=0},min_val=f1} | "float" | "integer" | nil | nil
mml mask	1:true | {max_loc={x=5,y=4},max_val=f225,min_loc={x=2,y=2},min_val=f101}
mml F	1:true | {max_loc={x=5,y=4},max_val=f225,min_loc={x=0,y=0},min_val=f1}
mml 0	1:false | "bad argument #1 to 'image.cv.min_max_loc' (expected image_object or cv.mat)"
mml 1	1:false | "bad argument #1 to 'image.cv.min_max_loc' (expected image_object or cv.mat)"
]=]) end
do -- options
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32')
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local function two(name, src, f) for _, k in ipairs { 'inplace', 'return_image' } do p(name .. ' ' .. k, function() local x = src:clone() local before = tostring(x) local r = table.pack(f(x, { [k] = true })) return rawequal(r[1], x), before, x, table.unpack(r, 1, r.n) end) end p(name .. ' both', function() local x = src:clone() local r = table.pack(f(x, { inplace = true, return_image = true })) return rawequal(r[1], x), x, table.unpack(r, 1, r.n) end) end
two('blur', G, function(x, o) return cv.blur(x, 3, o) end) two('gb', G, function(x, o) return x:gaussian_blur(3, 3, 0, o) end) two('med', G, function(x, o) return x:median_blur(3, o) end) two('thr', G, function(x, o) return x:threshold(100, 255, 'binary', o) end) two('res', G, function(x, o) return x:resize(8, 6, o) end) two('cvt', C3, function(x, o) return x:cvt_color('BGR2GRAY', o) end) two('pd', G, function(x, o) return x:pyr_down(o) end)
local function im(name, f) for _, k in ipairs { 'inplace', 'return_image', 'none' } do p(name .. ' img ' .. k, function() local x = pic(16, 12) local r = table.pack(f(x, { [k] = true })) return rawequal(r[1], x), x, table.unpack(r, 1, r.n) end) end end
im('blur', function(x, o) return cv.blur(x, 3, o) end) im('thr', function(x, o) return cv.threshold(x, 100, 255, 'binary', o) end) im('cvt', function(x, o) return cv.cvt_color(x, 'BGRA2GRAY', o) end) im('res', function(x, o) return cv.resize(x, 8, 6, o) end) im('eh', function(x, o) return cv.canny(x, 50, 100, o) end)
p('thr rt', function() return G:threshold(100, 255, 'binary', { return_threshold = true }) end) p('thr rt otsu', function() return G:threshold(0, 255, 'otsu', { return_threshold = true }) end) p('thr rt3', function() return G:threshold(0, 255, 'otsu', { return_threshold = true, return_image = true }) end) p('thr str', function() return G:threshold(100, 255, 'binary', 'x') end) p('thr bool', function() return G:threshold(100, 255, 'binary', true) end) p('thr f', function() return G:threshold(100, 255, 'binary', print) end)
p('ri false', function() return G:blur(3, { return_image = false }) end) p('ri 0', function() return G:blur(3, { return_image = 0 }) end) p('ri 1', function() return G:blur(3, { return_image = 'false' }) end) p('ri F', function() return F:sobel(1, 0, { return_image = true }) end) p('ri aw', function() return cv.add_weighted(G, 0.5, G, 0.2, 3, { return_image = true, dtype = 'float32' }) end)
for _, k in ipairs { 'constant', 'replicate', 'reflect', 'reflect101', 'reflect_101', 'wrap', 'default', 'BORDER_CONSTANT', 0, 1, 2, 4, 'nope' } do p('sob b ' .. k, function() return G:sobel(1, 0, { border_type = k ~= 'wrap' and k or 'replicate' }) end) p('cmb b ' .. k, function() return G:copy_make_border(1, 2, 1, 2, k, 77) end) end
for _, k in ipairs { 'int16', 'float32', 'uint8', 'float64', 5, 3, -1, 'CV_32F', 'nope' } do p('sob d ' .. k, function() return G:sobel(1, 0, { ddepth = k }) end) p('add d ' .. k, function() return G:add(G, { dtype = k }) end) p('norm d ' .. k, function() return G:normalize({ dtype = k, alpha = 0, beta = 1, norm_type = 'minmax' }) end) end
for _, k in ipairs { 1, 3, 5, 7, '5' } do p('sob k ' .. k, function() return G:sobel(1, 0, { ksize = k }) end) p('lap k ' .. k, function() return G:laplacian({ ksize = k, scale = 2, delta = 1 }) end) end
for _, k in ipairs { 'minmax', 'l2', 'l1', 'inf', 'MINMAX', 'NORM_MINMAX', 32, 4, 'nope' } do p('norm t ' .. k, function() return G:normalize({ alpha = 10, beta = 200, norm_type = k }) end) end p('norm 0', function() return G:normalize() end) p('norm n', function() return G:normalize(0, 255) end) p('norm e', function() return G:normalize({}) end) p('norm ri', function() return G:normalize({ return_image = true }) end)
cv.is, cv.mat.cvn_y = isboth, nil
told('options', [=[
blur inplace #257 f3196bfdce7b
blur return_image #217 bda49ce8a3a3
blur both #183 319e5be398d8
gb inplace #255 724d3df0fc9d
gb return_image #215 b7efa429c71c
gb both #181 37d570f41938
med inplace #256 b6814b26e99c
med return_image #216 850dbc6a1fc5
med both #182 7b452fc0f84a
thr inplace #256 c840b2c2d442
thr return_image #216 2e30e7ae38b4
thr both #182 18df40aa0330
res inplace #248 ec478b66fe9e
res return_image #214 5fed57e14df3
res both #176 4f7674006cf
cvt inplace #256 e4aa054c2805
cvt return_image #252 4483c9ea4f6
cvt both #182 74f255cb8301
pd inplace	1:false | "[string \"\"]:#: pyr_down does not support opts.inplace=true"
pd return_image #213 6f347ec510c4
pd both	1:false | "[string \"\"]:#: pyr_down does not support opts.inplace=true"
blur img inplace #244 25f9eb0678b3
blur img return_image #150 af6ae23a3d2e
blur img none #241 4e80abf0bb07
thr img inplace #243 58bb0058cadd
thr img return_image #149 fc75263ca99e
thr img none #240 54f635bcabd1
cvt img inplace #189 916feb4baa48
cvt img return_image #149 36566fcee319
cvt img none #186 66feae583c9c
res img inplace #235 e7a29cda31b5
res img return_image #147 dd4eb9a81e63
res img none #232 faa238afd429
eh img inplace #188 6b8e04e2f3c5
eh img return_image #148 b5203dde7b32
eh img none #185 1c1de7898619
thr rt #122 e3d9a0a9c63d
thr rt otsu #127 413dc6497745
thr rt3	2:true | f118 | img16x12 3dff2eb4:000000000000000000000000000000000000
thr str #116 76890200f15c
thr bool	1:false | "attempt to index a boolean value"
ri false #117 29f45bd101f4
ri 0	1:false | "[string \"\"]:#: bad argument #2 to 'blur' (return_image)"
ri 1	1:false | "[string \"\"]:#: bad argument #2 to 'blur' (return_image)"
ri F	1:true | img16x12 d2f44bbb:000000727272727272747474747474747474
ri aw	1:true | img16x12 d425a95a:000000101010202020303030404040505050
sob b constant #121 616f886c670f
cmb b constant #123 68076649ae58
sob b replicate #122 babf2134bc75
cmb b replicate #124 6ae172904432
sob b reflect #120 855eb533ece1
cmb b reflect #122 85f00fec7361
sob b reflect101 #123 314136efee9
cmb b reflect101 #125 5bb8493d1090
sob b reflect_101 #124 69b54c639788
cmb b reflect_101 #126 6abc5e5872af
sob b wrap #117 9b2fbfd6bf6
cmb b wrap #119 d70b564ed249
sob b default #120 8570a758d3d7
cmb b default #122 c42a68ebb7be
sob b BORDER_CONSTANT	1:false | "[string \"\"]:#: invalid border type: BORDER_CONSTANT"
cmb b BORDER_CONSTANT	1:false | "[string \"\"]:#: invalid border type: BORDER_CONSTANT"
sob b 0 #114 754ed92b8cd5
cmb b 0 #116 588e7725855e
sob b 1 #114 1b2a49f4a4ad
cmb b 1 #116 13acf4d8c6a
sob b 2 #114 5bbce417ce0e
cmb b 2 #116 e3742723794e
sob b 4 #114 14d75511ad46
cmb b 4 #116 3ed20816ce6d
sob b nope	1:false | "[string \"\"]:#: invalid border type: nope"
cmb b nope	1:false | "[string \"\"]:#: invalid border type: nope"
sob d int16 #118 56a4f6509aa6
add d int16 #120 b165ab6f2042
norm d int16 #115 fd3b9c5dc969
sob d float32 #122 4e366a40c015
add d float32 #124 ce6557e0d0df
norm d float32 #127 21719e57d329
sob d uint8 #120 296ad83946ec
add d uint8 #120 f0a7ac254356
norm d uint8 #115 5d670a8753f5
sob d float64 #122 171259ba5d1f
add d float64 #124 3dfb0c35d869
norm d float64 #127 cd45bc0ce533
sob d 5 #116 6d21ae3f29e9
add d 5 #116 338e09f55bd3
norm d 5 #111 a12044c36132
sob d 3 #116 dde4f191ea7
add d 3 #116 d44aaacf5091
norm d 3 #111 db1f49ec1f70
sob d -1 #117 64cb9c957bf2
add d -1 #117 db26bbdec27c
norm d -1 #112 4310a32777b
sob d CV_32F #121 8fb28f9d5add
add d CV_32F #123 bb4d8d59d07
norm d CV_32F #126 6ebb5a8e1af1
sob d nope #119 6f3a84b18266
add d nope #119 fa0ace9b2e30
norm d nope #114 46896a6304ef
sob k 1 #112 23adfa7e643d
lap k 1 #112 922dec39d421
sob k 3 #114 f3e719b68e
lap k 3 #114 cb74da90c92c
sob k 5 #116 7e8c763af214
lap k 5 #116 c9572ecbb580
sob k 7 #118 895c3ef6d69b
lap k 7 #118 1c8226972441
sob k 5 #116 7e8c763af214
lap k 5 #116 c9572ecbb580
norm t minmax #122 1ca27fbe40c
norm t l2 #114 d3684c1131d1
norm t l1	1:true | cv.mat(16x12x1 uint8) aba61488:000000000000000000000000000000000000000000000000 {1=f0,b=f0}
norm t inf #115 e952ba44471f
norm t MINMAX #122 4820b92bef4c
norm t NORM_MINMAX	1:false | "[string \"\"]:#: invalid normalize type: NORM_MINMAX"
norm t 32 #118 7df1edd3f467
norm t 4 #113 4fdf0b849a07
norm t nope	1:false | "[string \"\"]:#: invalid normalize type: nope"
norm 0 #115 db1d768b2ed2
norm n	1:false | "attempt to index a number value"
norm e #115 3796cffb5927
norm ri	1:true | img16x12 cfeb1d05:000000101010202020303030404040505050
]=]) end
do -- words and numbers for kinds
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32') local B = cv.threshold(G, 100, 255) local K = cv.get_structuring_element('rect', 3, 3)
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local tri = { { x = 0, y = 0 }, { x = 9, y = 1 }, { x = 7, y = 9 }, { x = 1, y = 6 } }
for _, k in ipairs { 'x', 'y', 'both', 'xy', 'horizontal', 'vertical', 'h', 'v', 'X', '0', 1, 0, -1, 2, 'nope' } do p('flip ' .. k, cv.flip, G, k) end p('flip0', cv.flip, G) p('flip o', function() return G:flip('x', { return_image = true }) end) p('flip i', function() local x = G:clone() local r = x:flip('x', { inplace = true }) return x, r end)
for _, k in ipairs { 'clockwise', 'cw', 'ccw', 'counterclockwise', '90', '180', '270', 90, 180, 270, -90, 0, 1, 2, 3, 'left', 'right', 'half', '90_clockwise', '90_cw', '90_ccw', 'ROTATE_90_CLOCKWISE', 'nope' } do p('rot ' .. k, cv.rotate, G, k) end p('rot0', cv.rotate, G)
for _, k in ipairs { 'eq', 'gt', 'ge', 'lt', 'le', 'ne', '==', '>', '!=', '~=', 'CMP_GT', 0, 1, 'nope' } do p('cmp ' .. k, cv.compare, G, C3:extract_channel(1), k) end p('cmp0', cv.compare, G, G) p('cmp n', cv.compare, G, 100, 'gt') p('cmp o', function() return G:compare(G, 'eq', { return_image = true }) end)
for _, k in ipairs { 'l1', 'l2', 'inf', 'L1', 1, 2, 4, 'nope' } do p('norm ' .. k, cv.norm, G, k) end p('norm0', cv.norm, G) p('norm2', cv.norm, G, C3:extract_channel(1)) p('norm2 l1', cv.norm, G, C3:extract_channel(1), 'l1')
for _, k in ipairs { 'open', 'close', 'gradient', 'tophat', 'blackhat', 'erode', 'dilate', 'OPEN', 'top_hat', 'MORPH_OPEN', 2, 3, 'nope' } do p('mor ' .. k, function() if k == 'hitmiss' then return cv.morphology_ex(B, k, K) end return cv.morphology_ex(G, k, K) end) end p('mor0', cv.morphology_ex, G) p('mor1', cv.morphology_ex, G, 'open') p('mor n', cv.morphology_ex, G, 'open', 3) p('mor i', cv.morphology_ex, G, 'open', K, 2) p('mor o', cv.morphology_ex, G, 'open', K, 1, { return_image = true })
p('er0', cv.erode, G) p('er n', cv.erode, G, 3) p('er t', cv.erode, G, { 3, 3 }) p('er', cv.erode, G, K) p('er 2', cv.erode, G, K, 2) p('er s', cv.erode, G, K, '2') p('er o', cv.erode, G, K, 1, { return_image = true }) p('er i', function() local x = G:clone() local r = x:dilate(K, 1, { inplace = true }) return x, r end) p('er img', function() local x = pic(16, 12) return cv.erode(x, K) end)
for _, k in ipairs { 'rect', 'cross', 'ellipse', 'RECT', 'MORPH_RECT', 0, 1, 2, 'nope' } do p('gse ' .. k, cv.get_structuring_element, k, 5, 3) end p('gse1', cv.get_structuring_element, 'rect', 3) p('gse0', cv.get_structuring_element) p('gse t', cv.get_structuring_element, 'rect', { 3, 3 }) p('gse o', cv.get_structuring_element, 'cross', 5, 5, 0, 0)
for _, k in ipairs { 'nearest', 'linear', 'cubic', 'area', 'lanczos4', 'lanczos', 'LINEAR', 'INTER_AREA', 0, 1, 2, 3, 4, 'nope' } do p('int ' .. k, cv.resize, G, 9, 7, { interpolation = k }) end p('int def', cv.resize, G, 9, 7) p('int num', cv.resize, G, 9, 7, 'nearest') p('int n', cv.resize, G, 9, 7, 0) p('int fx', cv.resize, G, 0, 0, { fx = 0.5, fy = 0.5 }) p('int t', cv.resize, G, { width = 8, height = 6 }) p('int s', cv.resize, G, '8', '6') p('int wh', cv.resize, G, 5, 5, { width = 8, height = 6 }) p('int f', cv.resize, G, 8.5, 6)
for _, k in ipairs { 'correl', 'chisqr', 'intersect', 'bhattacharyya', 'hellinger', 'chisqr_alt', 'kl_div', 'HISTCMP_CORREL', 0, 3, 'nope' } do p('ch ' .. k, function() return cv.compare_hist(G:calc_hist({ hist_size = 16 }), C3:calc_hist({ hist_size = 16, channel = 1 }), k) end) end p('hist', cv.calc_hist, G) p('hist 0', cv.calc_hist, G, 0) p('hist t', cv.calc_hist, G, { hist_size = 8, ranges = { 0, 128 } }) p('hist m', cv.calc_hist, G, { hist_size = 8, mask = B })
for _, k in ipairs { 'l2', 'l1', 'c', 'L2', 'DIST_L2', 1, 2, 'nope' } do p('dt ' .. k, cv.distance_transform, B, k, 3) end p('dt0', cv.distance_transform, B) p('dt5', cv.distance_transform, B, 'l2', 5) p('dt o', cv.distance_transform, B, 'l2', 3, { return_image = true })
p('at', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5, 2) p('at g', cv.adaptive_threshold, G, 255, 'gaussian', 'binary_inv', 5, 2) p('at n', cv.adaptive_threshold, G, 255, 0, 0, 5, 2) p('at c', cv.adaptive_threshold, G, 255, 'mean_c', 'binary', 5, 2) p('at x', cv.adaptive_threshold, G, 255, 'nope', 'binary', 5, 2) p('at y', cv.adaptive_threshold, G, 255, 'mean', 'nope', 5, 2) p('at 3', cv.adaptive_threshold, G, 255, 'mean') p('at 4', cv.adaptive_threshold, G, 255, 'mean', 'binary') p('at 5', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5) p('at o', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5, 2, { return_image = true })
p('fch', function() return cv.find_contours(B, 'tree', 'simple', { return_hierarchy = true }) end) p('fch n', function() return select('#', cv.find_contours(B, 'tree', 'simple', { return_hierarchy = true })) end)
p('ff', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20) end) p('ff o', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, { return_image = true }) end) p('ff i', function() local x = G:clone() x:flood_fill({ x = 1, y = 1 }, 255) return x end) p('ff ii', function() local x = G:clone() x:flood_fill({ x = 1, y = 1 }, 255, { inplace = true }) return x end) p('ff lo', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, { lo_diff = 20, up_diff = 20 }) end) p('ff m', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20, { return_mask = true, connectivity = 8 }) end) p('ff f', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 60, 60, { fixed_range = true }) end) p('ff mo', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20, { mask_only = true, new_mask_val = 9, return_mask = true }) end)
p('pd', cv.pyr_down, G, { width = 7, height = 6 }) p('pd o', cv.pyr_down, G, { width = 8, height = 6 }) p('pu', cv.pyr_up, G, { width = 32, height = 24, return_image = true }) p('pd n', cv.pyr_down, G, 8, 6)
cv.is, cv.mat.cvn_y = isboth, nil
told('words and numbers for kinds', [=[
flip x #115 db18884d64a6
flip y #115 9221d5a9e0bc
flip both #118 b4993bd22a82
flip xy #116 92e4e2f64846
flip horizontal #124 9f63d82436cd
flip vertical #122 2e3e2c823548
flip h	1:false | "invalid flip code: h"
flip v	1:false | "invalid flip code: v"
flip X #115 e6e295ecb086
flip 0	1:false | "invalid flip code: 0"
flip 1 #115 2ca874504b74
flip 0 #115 759f26f3cf5e
flip -1 #116 2d3f0f354773
flip 2 #115 dc4a23e35115
flip nope	1:false | "invalid flip code: nope"
flip0	1:false | "bad argument #2 to 'image.cv.flip' (string expected, got no value)"
flip o	1:true | img16x12 58b363b1:4f4f4f6666667d7d7d949494414141575757
flip i #217 e2a3477ba0e2
rot clockwise	1:false | "invalid rotate code: clockwise"
rot cw	1:false | "invalid rotate code: cw"
rot ccw	1:false | "invalid rotate code: ccw"
rot counterclockwise	1:false | "invalid rotate code: counterclockwise"
rot 90	1:false | "invalid rotate code: 90"
rot 180 #116 786414a4fb78
rot 270	1:false | "invalid rotate code: 270"
rot 90 #115 45ac9b2d8a64
rot 180 #116 a05be5c3f3f4
rot 270 #116 1b50243b2c14
rot -90 #116 c904060be631
rot 0 #114 81f0369da3ba
rot 1 #114 87db24c94c50
rot 2 #114 f69187704c38
rot 3 #114 f16550e500e
rot left	1:false | "invalid rotate code: left"
rot right	1:false | "invalid rotate code: right"
rot half	1:false | "invalid rotate code: half"
rot 90_clockwise #125 3c8e7e5a8bf6
rot 90_cw	1:false | "invalid rotate code: 90_cw"
rot 90_ccw	1:false | "invalid rotate code: 90_ccw"
rot ROTATE_90_CLOCKWISE #132 5ad49b70b264
rot nope	1:false | "invalid rotate code: nope"
rot0	1:false | "bad argument #2 to 'image.cv.rotate' (string expected, got no value)"
cmp eq #111 dfab8b2b6dc8
cmp gt #115 68fb9a596566
cmp ge #115 c8f2aae3b6bb
cmp lt #115 99974a440581
cmp le #115 fcab4768abfa
cmp ne #115 4d4625d75312
cmp ==	1:false | "invalid compare op: =="
cmp >	1:false | "invalid compare op: >"
cmp !=	1:false | "invalid compare op: !="
cmp ~=	1:false | "invalid compare op: ~="
cmp CMP_GT	1:false | "invalid compare op: CMP_GT"
cmp 0	1:true | cv.mat(16x12x1 uint8) 34562a48:000000000000000000000000000000000000000000000000 {1=f255,b=f255}
cmp 1 #114 95f4dffe2efc
cmp nope	1:false | "invalid compare op: nope"
cmp0	1:false | "bad argument #3 to 'image.cv.compare' (string expected, got no value)"
cmp n #114 97b86106f0a3
cmp o	1:true | img16x12 36b08156:ffffffffffffffffffffffffffffffffffff
norm l1	1:true | f22185
norm l2	1:true | f1747.36
norm inf	1:true | f225
norm L1	1:true | f22185
norm 1	1:true | f225
norm 2	1:true | f22185
norm 4	1:true | f1747.36
norm nope	1:false | "invalid normalize type: nope"
norm0	1:true | f1747.36
norm2	1:true | f513.08
norm2 l1	1:true | f5801
mor open #117 8ea42e91f2df
mor close #118 33bc49f73c5
mor gradient #121 ff1508184907
mor tophat #117 a4c38a279ae8
mor blackhat #119 78ed5ea2620a
mor erode	1:false | "[string \"\"]:#: invalid morphology op: erode"
mor dilate	1:false | "[string \"\"]:#: invalid morphology op: dilate"
mor OPEN #117 3d0037360a5f
mor top_hat #118 ee1100053e47
mor MORPH_OPEN	1:false | "[string \"\"]:#: invalid morphology op: MORPH_OPEN"
mor 2 #114 601c3de147ff
mor 3 #114 f342986d3762
mor nope	1:false | "[string \"\"]:#: invalid morphology op: nope"
mor0	1:false | "bad argument #2 to 'image.cv.morphology_ex' (string expected, got no value)"
mor1	1:false | "bad argument #3 to 'image.cv.morphology_ex' (expected image_object or cv.mat)"
mor n	1:false | "bad argument #3 to 'image.cv.morphology_ex' (expected image_object or cv.mat)"
mor i #112 f8e136ea744b
mor o	1:true | img16x12 b0aea5cc:0101010f0f0f1d1d1d2b2b2b393939393939
er0	1:false | "bad argument #2 to 'image.cv.erode' (expected image_object or cv.mat)"
er n	1:false | "bad argument #2 to 'image.cv.erode' (expected image_object or cv.mat)"
er t	1:false | "bad argument #2 to 'image.cv.erode' (expected image_object or cv.mat)"
er #111 2d860ef99dde
er 2 #111 3d126ea808da
er s #111 a24b91958a7b
er o	1:true | img16x12 298e4efb:0101010101010f0f0f1d1d1d2b2b2b393939
er i #215 3acedee286b6
er img #165 95f97cbd24ac
gse rect	1:true | cv.mat(5x3x1 uint8) e6da6d85:010101010101010101010101010101010101010101010101 {1=f15,b=f15}
gse cross	1:true | cv.mat(5x3x1 uint8) 03c8a4c6:000000000000010101000000000000010101010101010101 {1=f7,b=f7}
gse ellipse	1:true | cv.mat(5x3x1 uint8) 03c8a4c6:000000000000010101000000000000010101010101010101 {1=f7,b=f7}
gse RECT	1:true | cv.mat(5x3x1 uint8) e6da6d85:010101010101010101010101010101010101010101010101 {1=f15,b=f15}
gse MORPH_RECT	1:false | "invalid structuring element shape: MORPH_RECT"
gse 0	1:true | cv.mat(5x3x1 uint8) e6da6d85:010101010101010101010101010101010101010101010101 {1=f15,b=f15}
gse 1	1:true | cv.mat(5x3x1 uint8) 03c8a4c6:000000000000010101000000000000010101010101010101 {1=f7,b=f7}
gse 2	1:true | cv.mat(5x3x1 uint8) 03c8a4c6:000000000000010101000000000000010101010101010101 {1=f7,b=f7}
gse nope	1:false | "invalid structuring element shape: nope"
gse1	1:false | "bad argument #3 to 'image.cv.get_structuring_element' (number expected, got no value)"
gse0	1:false | "bad argument #1 to 'image.cv.get_structuring_element' (string expected, got no value)"
gse t	1:false | "bad argument #2 to 'image.cv.get_structuring_element' (number expected, got table)"
gse o	1:true | cv.mat(5x5x1 uint8) 6104489d:010101010101010101010101010101010101000000000000 {1=f9,b=f9}
int nearest #116 ec0672a21deb
int linear #115 713ea9bd2b47
int cubic #114 7c9ee1259f3c
int area #113 bcaab552c90b
int lanczos4 #117 a1a751db389f
int lanczos	1:false | "invalid interpolation code: lanczos"
int LINEAR #115 f78850299687
int INTER_AREA	1:false | "invalid interpolation code: INTER_AREA"
int 0	1:true | cv.mat(9x7x1 uint8) f9c80a45:0101010f0f0f2b2b2b4747471717172525254141415d5d5d {1=f6434,b=f6434}
int 1	1:true | cv.mat(9x7x1 uint8) 4efe56f5:1313132c2c2c4646465f5f5f2c2c2c4646465f5f5f797979 {1=f7269,b=f7269}
int 2	1:true | cv.mat(9x7x1 uint8) 9348671a:0f0f0f2a2a2a4242426464642222224343435c5c5c7b7b7b {1=f7255,b=f7255}
int 3	1:true | cv.mat(9x7x1 uint8) 60383d2f:1616162f2f2f4848485c5c5c2f2f2f494949626262717171 {1=f7278,b=f7278}
int 4	1:true | cv.mat(9x7x1 uint8) c6818fe9:0f0f0f2929294343436565652020204343435d5d5d797979 {1=f7266,b=f7266}
int nope	1:false | "invalid interpolation code: nope"
int def #112 302bc22e217b
int num #112 9456bd62f3a9
int n	1:true | cv.mat(9x7x1 uint8) f9c80a45:0101010f0f0f2b2b2b4747471717172525254141415d5d5d {1=f6434,b=f6434}
int fx #111 3808cbc503fe
int t	1:false | "bad argument #2 to 'image.cv.resize' (number expected, got table)"
]=]) end
do -- histograms
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32') local B = cv.threshold(G, 100, 255) local K = cv.get_structuring_element('rect', 3, 3)
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local tri = { { x = 0, y = 0 }, { x = 9, y = 1 }, { x = 7, y = 9 }, { x = 1, y = 6 } }
p('int s', cv.resize, G, '8', '6') p('int wh', cv.resize, G, 5, 5, { width = 8, height = 6 }) p('int f', cv.resize, G, 8.5, 6)
for _, k in ipairs { 'correl', 'chisqr', 'intersect', 'bhattacharyya', 'hellinger', 'chisqr_alt', 'kl_div', 'HISTCMP_CORREL', 0, 3, 'nope' } do p('ch ' .. k, function() return cv.compare_hist(G:calc_hist({ hist_size = 16 }), C3:calc_hist({ hist_size = 16, channel = 1 }), k) end) end p('hist', cv.calc_hist, G) p('hist 0', cv.calc_hist, G, 0) p('hist t', cv.calc_hist, G, { hist_size = 8, ranges = { 0, 128 } }) p('hist m', cv.calc_hist, G, { hist_size = 8, mask = B })
for _, k in ipairs { 'l2', 'l1', 'c', 'L2', 'DIST_L2', 1, 2, 'nope' } do p('dt ' .. k, cv.distance_transform, B, k, 3) end p('dt0', cv.distance_transform, B) p('dt5', cv.distance_transform, B, 'l2', 5) p('dt o', cv.distance_transform, B, 'l2', 3, { return_image = true })
p('at', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5, 2) p('at g', cv.adaptive_threshold, G, 255, 'gaussian', 'binary_inv', 5, 2) p('at n', cv.adaptive_threshold, G, 255, 0, 0, 5, 2) p('at c', cv.adaptive_threshold, G, 255, 'mean_c', 'binary', 5, 2) p('at x', cv.adaptive_threshold, G, 255, 'nope', 'binary', 5, 2) p('at y', cv.adaptive_threshold, G, 255, 'mean', 'nope', 5, 2) p('at 3', cv.adaptive_threshold, G, 255, 'mean') p('at 4', cv.adaptive_threshold, G, 255, 'mean', 'binary') p('at 5', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5) p('at o', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5, 2, { return_image = true })
p('fch', function() return cv.find_contours(B, 'tree', 'simple', { return_hierarchy = true }) end) p('fch n', function() return select('#', cv.find_contours(B, 'tree', 'simple', { return_hierarchy = true })) end)
p('ff', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20) end) p('ff o', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, { return_image = true }) end) p('ff i', function() local x = G:clone() x:flood_fill({ x = 1, y = 1 }, 255) return x end) p('ff ii', function() local x = G:clone() x:flood_fill({ x = 1, y = 1 }, 255, { inplace = true }) return x end) p('ff lo', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, { lo_diff = 20, up_diff = 20 }) end) p('ff m', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20, { return_mask = true, connectivity = 8 }) end) p('ff f', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 60, 60, { fixed_range = true }) end) p('ff mo', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20, { mask_only = true, new_mask_val = 9, return_mask = true }) end)
p('pd', cv.pyr_down, G, { width = 7, height = 6 }) p('pd o', cv.pyr_down, G, { width = 8, height = 6 }) p('pu', cv.pyr_up, G, { width = 32, height = 24, return_image = true }) p('pd n', cv.pyr_down, G, 8, 6)
cv.is, cv.mat.cvn_y = isboth, nil
told('histograms', [=[
int s	1:true | cv.mat(8x6x1 uint8) 5b6cbf34:1a1a1a3636365353534a4a4a4141415d5d5d7a7a7a4a4a4a {1=f5551,b=f5551}
int wh #111 aadcdc42473f
int f	1:false | "bad argument #2 to 'image.cv.resize' (number has no integer representation)"
ch correl	1:true | f0.351435
ch chisqr	1:true | f151.909
ch intersect	1:true | f146
ch bhattacharyya	1:true | f0.256438
ch hellinger	1:true | f0.256438
ch chisqr_alt	1:true | f80.2359
ch kl_div	1:true | f39.3552
ch HISTCMP_CORREL	1:false | "[string \"\"]:#: invalid histogram compare method: HISTCMP_CORREL"
ch 0	1:true | f0.351435
ch 3	1:true | f0.256438
ch nope	1:false | "[string \"\"]:#: invalid histogram compare method: nope"
hist #111 d5b1f8e43d99
hist 0	1:false | "attempt to index a number value"
hist t #111 2a4b656dfd74
hist m #111 13205d2d6631
]=]) end
do -- flood fill, adaptive threshold, distance
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32') local B = cv.threshold(G, 100, 255) local K = cv.get_structuring_element('rect', 3, 3)
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local tri = { { x = 0, y = 0 }, { x = 9, y = 1 }, { x = 7, y = 9 }, { x = 1, y = 6 } }
p('fch', function() return cv.find_contours(B, 'tree', 'simple', { return_hierarchy = true }) end) p('fch n', function() return select('#', cv.find_contours(B, 'tree', 'simple', { return_hierarchy = true })) end)
p('ff', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20) end) p('ff o', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, { return_image = true }) end) p('ff i', function() local x = G:clone() x:flood_fill({ x = 1, y = 1 }, 255) return x end) p('ff ii', function() local x = G:clone() x:flood_fill({ x = 1, y = 1 }, 255, { inplace = true }) return x end) p('ff lo', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, { lo_diff = 20, up_diff = 20 }) end) p('ff m', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20, { return_mask = true, connectivity = 8 }) end) p('ff f', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 60, 60, { fixed_range = true }) end) p('ff mo', function() return G:clone():flood_fill({ x = 1, y = 1 }, 255, 20, 20, { mask_only = true, new_mask_val = 9, return_mask = true }) end)
p('pd', cv.pyr_down, G, { width = 7, height = 6 }) p('pd o', cv.pyr_down, G, { width = 8, height = 6 }) p('pu', cv.pyr_up, G, { width = 32, height = 24, return_image = true }) p('pd n', cv.pyr_down, G, 8, 6)
p('at', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5, 2) p('at g', cv.adaptive_threshold, G, 255, 'gaussian', 'binary_inv', 5, 2) p('at n', cv.adaptive_threshold, G, 255, 0, 0, 5, 2) p('at c', cv.adaptive_threshold, G, 255, 'mean_c', 'binary', 5, 2) p('at x', cv.adaptive_threshold, G, 255, 'nope', 'binary', 5, 2) p('at y', cv.adaptive_threshold, G, 255, 'mean', 'nope', 5, 2) p('at 3', cv.adaptive_threshold, G, 255, 'mean') p('at 4', cv.adaptive_threshold, G, 255, 'mean', 'binary') p('at 5', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5) p('at o', cv.adaptive_threshold, G, 255, 'mean', 'binary', 5, 2, { return_image = true })
for _, k in ipairs { 'l2', 'l1', 'c', 'L2', 'DIST_L2', 1, 2, 'nope' } do p('dt ' .. k, cv.distance_transform, B, k, 3) end p('dt0', cv.distance_transform, B) p('dt5', cv.distance_transform, B, 'l2', 5) p('dt o', cv.distance_transform, B, 'l2', 3, { return_image = true })
cv.is, cv.mat.cvn_y = isboth, nil
told('flood fill, adaptive threshold, distance', [=[
fch #475 10cd58964383
fch n	1:true | 2
ff #154 5e259c3f9dc7
ff o #111 eff914dfa78d
ff i #113 7ec3df54285b
ff ii #114 74cd36919440
ff lo #157 1e81c9fee5fa
ff m #256 8de6bcd0f450
ff f #158 e64ed810b036
ff mo #256 4c868ac96dad
pd	1:true | cv.mat(7x6x1 uint8) 0d1084b9:2626263838385555555b5b5b484848616161797979525252 {1=f4830,b=f4830}
pd o	1:true | cv.mat(8x6x1 uint8) 828d2812:2626263838385555555b5b5b484848616161797979656565 {1=f5515,b=f5515}
pu	1:true | img32x24 25cb124b:0d0d0d1111111818181f1f1f2626262d2d2d
pd n	1:false | "attempt to index a number value"
at #111 edb51d3997f
at g #113 c329e9bc0dd0
at n #113 c89d9374834d
at c #113 3cab08234562
at x	1:false | "invalid adaptive threshold method: nope"
at y #113 54901ec5c138
at 3	1:false | "bad argument #5 to 'image.cv.adaptive_threshold' (number expected, got no value)"
at 4	1:false | "bad argument #5 to 'image.cv.adaptive_threshold' (number expected, got no value)"
at 5	1:false | "bad argument #6 to 'image.cv.adaptive_threshold' (number expected, got no value)"
at o	1:true | img16x12 862bbd83:000000000000000000000000000000000000
dt l2 #120 2553280d7b59
dt l1 #112 644e47242455
dt c #111 e561ffa92c0e
dt L2 #120 cf75cfc4ab39
dt DIST_L2	1:false | "invalid distance type: DIST_L2"
dt 1 #111 b77b0c20b649
dt 2 #119 8698aba6c14d
dt nope	1:false | "invalid distance type: nope"
dt0 #118 200bbe1178cb
dt5 #118 ccfb6bfc09c0
dt o	1:true | img16x12 a7b92dff:000000000000000000000000000000000000
]=]) end
do -- drawing, arithmetic, channels, warps
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32') local B = cv.threshold(G, 100, 255) local K = cv.get_structuring_element('rect', 3, 3)
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local R = cv.get_rotation_matrix_2d({ x = 5, y = 5 }, 30, 1) local tri = { { x = 0, y = 0 }, { x = 9, y = 1 }, { x = 7, y = 9 }, { x = 1, y = 6 } } local big = { { x = 1, y = 1 }, { x = 12, y = 1 }, { x = 12, y = 9 }, { x = 1, y = 9 } }
for _, c in ipairs { 0xff8040, 255, { 255, 128, 64 }, { 255, 128, 64, 32 }, { r = 255, g = 128, b = 64 }, { red = 255, green = 128, blue = 64 }, { blue = 255 }, { 7 }, { 7, 8 }, {}, '255', '0xff8040', 1.5 } do local n = type(c) == 'table' and s(c) or tostring(c) p('col3 ' .. n, function() return C3:clone():set_to(c) end) p('colG ' .. n, function() return G:clone():set_to(c) end) p('col4 ' .. n, function() return M:clone():line(1, 1, 5, 5, c) end) end p('col nil', function() return G:clone():set_to() end) p('col b', function() return G:clone():set_to(true) end) p('col ln', function() return G:clone():line(1, 1, 5, 5) end) p('st m', function() return G:clone():set_to(9, B) end) p('st self', function() local x = G:clone() local r = x:set_to(9) return rawequal(r, x), x end) p('st i', function() local x = pic(16, 12) local r = cv.set_to(x, 9) return rawequal(r, x), x, r end)
p('ln', function() local x = G:clone() local r = x:line(1, 1, 5, 5, 255, 2) return x, r end) p('ln img', function() local x = pic(16, 12) local r = cv.line(x, 1, 1, 5, 5, 0xffffff) return x, r end) p('ln t', function() return G:line({ 1, 1 }, { 5, 5 }, 255) end) p('ln 1', function() return G:line(1) end) p('rc', function() return G:rectangle(1, 1, 5, 5, 255, -1) end) p('rc f', function() return G:rectangle(1.5, 1, 5, 5, 255) end) p('ci', function() return G:circle(6, 6, 3, 255, -1) end) p('ci t', function() return G:circle({ 6, 6 }, 3, 255) end) p('pl', function() return G:polylines(tri, true, 255) end) p('pl f', function() return G:polylines(tri, false, 255, 2) end) p('pl n', function() return G:polylines(tri, 255) end) p('pl nil', function() return G:polylines(tri, nil, 255) end) p('fp', function() return G:fill_poly(tri, 255) end) p('fp2', function() return G:fill_poly({ tri }, 255) end) p('dc', function() return G:draw_contours(tri, 255) end) p('dc2', function() return G:draw_contours({ tri }, 255, 1) end) p('dc3', function() return G:draw_contours({ tri }, -1, 255, 1) end) p('dc4', function() return G:draw_contours(tri, 255, -1) end)
p('ir', cv.in_range, G, 50, 100) p('ir3', cv.in_range, C3, { 0, 0, 0 }, { 128, 255, 255 }) p('ir3h', cv.in_range, C3, 0x000000, 0x80ffff) p('ir0', cv.in_range, G) p('ir1', cv.in_range, G, 5) p('irn', cv.in_range, C3, { r = 0, g = 0, b = 0 }, { r = 100, g = 255, b = 255 })
p('add', cv.add, G, G) p('add n', cv.add, G, 10) p('add C', cv.add, C3, { 10, 20, 30 }) p('add h', cv.add, C3, 0x0a141e) p('add0', cv.add, G) p('add s', cv.add, G, 'x') p('add o', cv.add, G, G, { dtype = 'int16' }) p('add nn', cv.add, G, G, 5) p('sub', cv.subtract, G, 10) p('mul', cv.multiply, G, G, 0.01) p('mul n', cv.multiply, G, 2) p('mul o', cv.multiply, G, G, 1, { dtype = 'float32', return_image = true }) p('div', cv.divide, G, 3) p('div m', cv.divide, G, G) p('div2', cv.divide, G, G, 10) p('abs', cv.absdiff, G, 100) p('and', cv.bitwise_and, G, B) p('and n', cv.bitwise_and, G, 15) p('or0', cv.bitwise_or, G) p('not', cv.bitwise_not, G) p('xor', cv.bitwise_xor, G, B, { return_image = true }) p('aw', cv.add_weighted, G, 0.5, G, 0.2, 3) p('aw4', cv.add_weighted, G, 0.5, G, 0.2) p('aw o', cv.add_weighted, G, 0.5, G, 0.2, 3, { dtype = 'float32' }) p('aw1', cv.add_weighted, G) p('csa', cv.convert_scale_abs, F) p('csa2', cv.convert_scale_abs, F, 2, -100) p('csa o', cv.convert_scale_abs, F, 2, -100, { return_image = true })
p('ct', function() return G:copy_to(B) end) p('ct2', function() local d = cv.bitwise_not(G) local r = G:copy_to(d, B) return r, d, rawequal(r, d) end) p('ct0', function() return G:copy_to() end) p('ct i', function() local d = pic(16, 12) return cv.copy_to(M, d), d end) p('ct img', function() return cv.copy_to(a, image.new(16, 12)) end)
p('ec', cv.extract_channel, C3, 0) p('ec0', cv.extract_channel, C3) p('ec o', cv.extract_channel, C3, 0, { return_image = true }) p('ic', function() local d = C3:clone() local r = cv.insert_channel(B, d, 0) return r, d end) p('ic0', cv.insert_channel, B) p('ic m', function() local d = C3:clone() local r = d:insert_channel(B, 0) return r, d end) p('mg', cv.merge, { G, B, G }) p('mg4', cv.merge, { G, B, G, B }) p('mg0', cv.merge) p('mg1', cv.merge, { G }) p('mg x', cv.merge, { 1, 2 }) p('mg v', cv.merge, G, B, G) p('hc', cv.hconcat, { G, B }) p('hc v', cv.hconcat, G, B) p('hc1', cv.hconcat, { G }) p('hc0', cv.hconcat) p('hc x', cv.hconcat, { 5 }) p('hc o', cv.hconcat, { G, B }, { return_image = true }) p('vc', cv.vconcat, { G, B }) p('rep', cv['repeat'], G, 2, 1) p('rep1', cv['repeat'], G, 2) p('tr', cv.transpose, G) p('tr o', cv.transpose, G, { return_image = true }) p('split', function() return #C3:split(), #G:split(), select('#', C3:split()) end) p('split o', cv.split, G, { return_image = true })
p('wa', cv.warp_affine, G, R, 16, 12) p('wa o', cv.warp_affine, G, R, 16, 12, { return_image = true }) p('wa n', cv.warp_affine, G, R, 16, 12, 'nearest') p('wa n0', cv.warp_affine, G, R, 16, 12, 0) p('wa b', cv.warp_affine, G, R, 16, 12, 'linear', 'replicate') p('wa v', cv.warp_affine, G, R, 16, 12, 'linear', 'constant', 77) p('wa o2', cv.warp_affine, G, R, 16, 12, 'linear', 'constant', 77, { return_image = true }) p('wa 0', cv.warp_affine, G, R) p('wa t', cv.warp_affine, G, { 1, 0, 2, 0, 1, 1 }, 16, 12) p('wa tt', cv.warp_affine, G, { { 1, 0, 2 }, { 0, 1, 1 } }, 16, 12) p('wa x', cv.warp_affine, G, { 1, 0 }, 16, 12) p('wp', cv.warp_perspective, G, cv.get_perspective_transform(tri, big), 16, 12) p('wp b', cv.warp_perspective, G, cv.get_perspective_transform(tri, big), 16, 12, 'cubic', 'reflect') p('wp0', cv.warp_perspective, G) p('gpt', cv.get_perspective_transform, tri, big) p('grm', cv.get_rotation_matrix_2d, { x = 5, y = 5 }, 30) p('grm0', cv.get_rotation_matrix_2d) p('grm n', cv.get_rotation_matrix_2d, 5, 5, 30, 1) p('grm a', cv.get_rotation_matrix_2d, { 5, 5 }, 30, 1)
cv.is, cv.mat.cvn_y = isboth, nil
told('drawing, arithmetic, channels, warps', [=[
col3 16744512 #158 ac54bf676b6a
colG 16744512 #122 99e6a8166f51
col4 16744512 #176 c79237111166
col3 255 #137 5e4bfbb049c3
colG 255 #117 d4561fd0314f
col4 255 #171 20743a89131d
col3 {1=255,2=128,3=64} #168 9c27ff7a940a
colG {1=255,2=128,3=64} #132 261522cab0f1
col4 {1=255,2=128,3=64} #186 ccdd7e4db746
col3 {1=255,2=128,3=64,4=32} #173 27937a920f0c
colG {1=255,2=128,3=64,4=32} #137 effabba09f73
col4 {1=255,2=128,3=64,4=32} #191 e8da04c8b9ca
col3 {b=64,g=128,r=255} #168 e91e120b084f
colG {b=64,g=128,r=255} #132 4f880334157
col4 {b=64,g=128,r=255} #186 79243610bacb
col3 {blue=64,green=128,red=255} #177 eea348d750c8
colG {blue=64,green=128,red=255} #141 3c1e3f25e7d0
col4 {blue=64,green=128,red=255} #195 d1199bd100a4
col3 {blue=255} #144 44dbdb781b40
colG {blue=255} #124 d664420243cc
col4 {blue=255} #178 e3f70a2604ba
col3 {1=7} #137 f527523f34e1
colG {1=7} #117 faf5d7fa972a
col4 {1=7} #173 c24ab8f4cfea
col3 {1=7,2=8} #147 3777b56bdc1a
colG {1=7,2=8} #121 cee9bc9d621d
col4 {1=7,2=8} #177 48a3db541206
col3 {} #128 a284f4fcedd
colG {}	1:true | cv.mat(16x12x1 uint8) aba61488:000000000000000000000000000000000000000000000000 {1=f0,b=f0}
col4 {} #170 f9faaa5f5e9f
col3 255 #137 5e4bfbb049c3
colG 255 #117 d4561fd0314f
col4 255 #171 20743a89131d
col3 0xff8040 #158 c6b7869787ec
colG 0xff8040 #122 f4966adb12d3
col4 0xff8040 #176 b05d9c581a68
col3 1.5 #129 841e465f2f59
colG 1.5 #113 9d5007b05606
col4 1.5 #171 bc9a5dff923b
col nil	1:false | "[string \"\"]:#: bad argument #1 to 'set_to' (value)"
col b	1:false | "[string \"\"]:#: bad argument #1 to 'set_to' (value)"
col ln	1:false | "[string \"\"]:#: bad argument #5 to 'line' (color)"
st m #111 e7d80ba7ab3f
st self #124 fa5e20a94c1f
st i #214 bcd651c929e5
ln #213 b4da38d1ac3d
ln img #127 b2dcdf5abcee
ln t	1:false | "[string \"\"]:#: bad argument #1 to 'line' (number expected, got table)"
ln 1	1:false | "[string \"\"]:#: bad argument #2 to 'line' (number expected, got no value)"
rc #111 fa95edbdc90
rc f	1:false | "[string \"\"]:#: bad argument #1 to 'rectangle' (number has no integer representation)"
ci #111 9299a2292529
ci t	1:false | "[string \"\"]:#: bad argument #1 to 'circle' (number expected, got table)"
pl #111 3e0fd839f729
pl f #113 8d0b3a582ae3
pl n	1:false | "[string \"\"]:#: bad argument #3 to 'polylines' (color)"
pl nil #115 b761b8134cd2
fp #111 dfb32bdf1d24
fp2	1:false | "[string \"\"]:#: bad argument #3 to 'fill_poly' (contour point)"
dc #111 634514a20f74
dc2	1:false | "[string \"\"]:#: bad argument #4 to 'draw_contours' (contour point)"
dc3	1:false | "[string \"\"]:#: bad argument #5 to 'draw_contours' (contour point)"
dc4 #112 3e6fc71ae6a9
ir #111 21b4d5415104
ir3 #112 fb02fd1d8fe5
ir3h #113 ed3b9d58c3ad
ir0	1:false | "bad argument #2 to 'image.cv.in_range' (lower)"
ir1	1:false | "bad argument #3 to 'image.cv.in_range' (upper)"
irn #112 c135a1a53d9c
add #112 50d7f79ea65a
add n #114 49c540909c5d
add C #150 bf366660528c
add h #150 13bffdfa9151
add0	1:false | "bad argument #2 to 'image.cv.add' (scalar)"
add s	1:false | "bad argument #2 to 'image.cv.add' (scalar)"
add o #114 48ca2c7988bb
add nn	1:false | "attempt to index a number value"
sub #112 eff35ef597c0
mul #112 d7e9662cf810
mul n #114 9d0c70d02bcd
mul o	1:true | img16x12 34d1df77:000000010101040404090909101010191919
div	1:true | cv.mat(16x12x1 uint8) a028def1:0000000505050a0a0a0e0e0e1313131818181c1c1c080808 {1=f7400,b=f7400}
div m	1:true | cv.mat(16x12x1 uint8) a4a89142:010101010101010101010101010101010101010101010101 {1=f192,b=f192}
div2 #111 2d769b311f1f
abs	1:false | "bad argument #2 to 'image.cv.absdiff' (expected image_object or cv.mat)"
and #112 af05c9d87fd7
and n	1:false | "bad argument #2 to 'image.cv.bitwise_and' (expected image_object or cv.mat)"
or0	1:false | "bad argument #2 to 'image.cv.bitwise_or' (expected image_object or cv.mat)"
not #112 f921fbbb29e4
xor	1:true | img16x12 9f59b41b:0101010f0f0f1d1d1d2b2b2b393939474747
aw #111 a78982ea823f
aw4 #112 9f014c71ac21
aw o #119 f90bbc39257f
aw1	1:false | "bad argument #2 to 'image.cv.add_weighted' (number expected, got no value)"
csa #112 da6eced8aa3d
csa2 #113 98350d52fa47
csa o	1:true | img16x12 bb6cdbe8:6262624646462a2a2a0e0e0e0e0e0e2a2a2a
ct #111 5097f065227d
ct2 #222 449fd7e97cd2
ct0 #112 e053d5a8502d
ct i #224 99d75d4a2da4
ct img #169 b99d87ede204
ec #111 e93f895b7aef
ec0	1:false | "bad argument #2 to 'image.cv.extract_channel' (number expected, got no value)"
ec o	1:true | img16x12 fa13481f:0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d
ic #285 c31508d0b3ad
ic0	1:false | "bad argument #2 to 'image.cv.insert_channel' (expected image_object or cv.mat)"
ic m	1:false | "[string \"\"]:#: calling 'insert_channel' on bad self (src must be single channel)"
mg #147 c0a75915113
mg4 #166 d9d8a0834765
mg0	1:false | "bad argument #1 to 'image.cv.merge' (table expected, got no value)"
mg1 #112 71f9100859cb
mg x	1:false | "bad argument #-1 to 'image.cv.merge' (expected image_object or cv.mat)"
mg v	1:false | "bad argument #1 to 'image.cv.merge' (table expected, got cv.mat)"
hc #111 41db98a56772
hc v	1:false | "bad argument #1 to 'image.cv.hconcat' (sources)"
hc1 #112 489f2622b962
hc0	1:false | "bad argument #1 to 'image.cv.hconcat' (sources)"
hc x	1:false | "bad argument #-1 to 'image.cv.hconcat' (expected image_object or cv.mat)"
hc o	1:true | img32x12 4266b252:0101010f0f0f1d1d1d2b2b2b393939474747
vc #111 6d3fdd7f2a85
rep #112 2ab62700993c
rep1	1:false | "bad argument #3 to 'image.cv.repeat' (number expected, got no value)"
tr #111 8e57182ae393
tr o	1:true | img12x16 933f8bb5:0101012424244646466969698b8b8b171717
split	3:true | 3 | 1 | 1
split o #120 e184829ff927
wa #111 ba4fd25f6d87
wa o	1:true | img16x12 1355e28e:0000000000000b0b0b363636353535393939
wa n #113 86292ea4ec7c
wa n0 #114 f9ddb656f00c
wa b #113 77e9bd0d326c
wa v #113 2c5b89cc77dc
wa o2	1:true | img16x12 521fa890:4d4d4d4d4d4d4c4c4c505050353535393939
wa 0	1:false | "bad argument #3 to 'image.cv.warp_affine' (number expected, got no value)"
wa t #113 a966b9dbd23d
wa tt #114 7d5192df8d51
wa x	1:false | "bad argument #2 to 'image.cv.warp_affine' (transform matrix)"
wp #111 dc88ce751d52
wp b #113 fc2d8dce92de
wp0	1:false | "bad argument #2 to 'image.cv.warp_perspective' (transform matrix)"
gpt #116 13ac01702ba6
grm	1:true | cv.mat(3x2x1 float64) cf4421b6:8a8a8a7777770000004444448a8a8affffff {1=f3.0718,b=f3.0718}
grm0	1:false | "bad argument #1 to 'image.cv.get_rotation_matrix_2d' (center)"
grm n	1:false | "bad argument #1 to 'image.cv.get_rotation_matrix_2d' (center)"
grm a	1:true | cv.mat(3x2x1 float64) cf4421b6:8a8a8a7777770000004444448a8a8affffff {1=f3.0718,b=f3.0718}
]=]) end
do -- geometry, features
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32') local B = cv.threshold(G, 100, 255) local K = cv.get_structuring_element('rect', 3, 3)
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local tri = { { x = 0, y = 0 }, { x = 9, y = 1 }, { x = 7, y = 9 }, { x = 1, y = 6 } } local big = { { x = 1, y = 1 }, { x = 12, y = 1 }, { x = 12, y = 9 }, { x = 1, y = 9 } }
do local yes, no = {}, 0 for _, x in ipairs { 'gray', 'bgr', 'rgb', 'bgra', 'rgba', 'hsv', 'hls', 'lab', 'luv', 'ycrcb', 'ycc', 'yuv', 'xyz' } do for _, y in ipairs { 'gray', 'bgr', 'rgb', 'bgra', 'rgba', 'hsv', 'hsv_full', 'hls', 'lab', 'luv', 'ycrcb', 'yuv', 'xyz' } do if x ~= y then local src = x == 'gray' and G or (x == 'bgra' or x == 'rgba') and M or C3 local ok, r = pcall(cv.cvt_color, src, x .. '2' .. y) if ok then yes[#yes + 1] = x .. '2' .. y .. '=' .. s(r):sub(7, 28) else no = no + 1 end end end end p('codes', function() return #yes, no end) for i, v in ipairs(yes) do print('code', v) end end
for _, k in ipairs { 'inv', 'otsu_inv', 'binary_inv+otsu', 'zero', 'trunc_inv', 'to_zero_inv', 'tozeroinv', 'binaryinv', 'BINARY_INV', 'Trunc', 'trunc+otsu', 'triangle_inv' } do p('thr ' .. k, cv.threshold, G, 100, 255, k) end
for _, k in ipairs { 'rotate_180', '90_counterclockwise', 'rotate_90_counterclockwise', '90_COUNTERCLOCKWISE', 'counterclockwise_90', '90_counter_clockwise', '90ccw' } do p('rot ' .. k, cv.rotate, G, k) end for _, k in ipairs { 'black_hat', 'BLACKHAT', 'morph_open', 'hit_miss', 'grad' } do if k ~= 'hit_miss' then p('mor ' .. k, function() return cv.morphology_ex(G, k, K) end) end end
for _, k in ipairs { 'l1', 'l2', 'l12', 'fair', 'welsch', 'huber', 'L2', 'dist_l2', 2, 1, 'nope' } do p('fl ' .. k, cv.fit_line, tri, k) end p('fl o', cv.fit_line, tri, 'l2', 0, 0.01, 0.01) p('fl t', cv.fit_line, tri, true) for _, k in ipairs { 1, 2, 3, 'i1', 'I2', 'nope' } do p('ms ' .. k, cv.match_shapes, tri, big, k) end p('ms', cv.match_shapes, tri, big)
for _, k in ipairs { 'nope', 'avgx', true } do p('red ' .. tostring(k), cv.reduce, F, 0, k) end p('red avg', cv.reduce, F, 0, 'avg') p('red avg1', cv.reduce, F, 1, 'avg') p('red max', cv.reduce, F, 0, 'max') p('red sumF', cv.reduce, F, 1, 'sum') p('red no', cv.reduce, F, 0) p('red x', cv.reduce, F, 'x', 'avg') p('red G', cv.reduce, G, 0, 'max') p('red o', cv.reduce, F, 0, 'avg', { return_image = true }) p('red o2', cv.reduce, F, 0, 'avg', { dtype = 'float64' })
p('han', cv.create_hanning_window, 6, 5) p('han f', cv.create_hanning_window, 6, 5, 'float64') p('han n', cv.create_hanning_window, 6, 5, 5) p('han 6', cv.create_hanning_window, 6, 5, 6) p('han x', cv.create_hanning_window, 6, 5, 'nope') p('cc 4', cv.connected_components_with_stats, B, 4) p('cc 0', cv.connected_components_with_stats, B) p('cc s', cv.connected_components_with_stats, B, '8') p('cc x', cv.connected_components_with_stats, B, 'x')
p('ac', cv.arc_length, tri) p('ac f', cv.arc_length, tri, false) p('ac t', cv.arc_length, tri, true) p('ap', cv.approx_poly_dp, tri, 3) p('ap0', cv.approx_poly_dp, tri) p('ap t', cv.approx_poly_dp, tri, 3, false) p('ca', cv.contour_area, tri) p('ca o', cv.contour_area, tri, true) p('br', cv.bounding_rect, tri) p('mar', cv.min_area_rect, tri) p('mec', cv.min_enclosing_circle, tri) p('met', cv.min_enclosing_triangle, tri) p('ch', cv.convex_hull, tri) p('mo', cv.moments, tri) p('mo G', cv.moments, G) p('hu', cv.hu_moments, tri) p('hu G', cv.hu_moments, G) p('ppt', cv.point_polygon_test, tri, { x = 3, y = 3 }) p('ppt m', cv.point_polygon_test, tri, { x = 3, y = 3 }, true) p('ppt 3', cv.point_polygon_test, tri, 3, 3) p('ppt 3m', cv.point_polygon_test, tri, 3, 3, true) p('ppt l', cv.point_polygon_test, tri, { 3, 3 }) p('icc', cv.intersect_convex_convex, tri, big) p('bp', function() return cv.box_points(cv.min_area_rect(tri)) end) p('tf', cv.transform, tri, cv.get_rotation_matrix_2d({ x = 5, y = 5 }, 30, 1)) p('pt', cv.perspective_transform, tri, cv.get_perspective_transform(tri, big)) p('tf t', cv.transform, tri, { 1, 0, 2, 0, 1, 1 })
for _, k in ipairs { 'x', {}, { 1 }, { { 1, 2 }, { 3 } }, { { x = 1 } }, 5, { { 1, 2 }, { 3, 4 }, { 5, 1 } }, { 1, 2, 3, 4, 5, 1 } } do local n = type(k) == 'table' and s(k) or tostring(k) p('cont ' .. n, cv.bounding_rect, k) end p('cont0', cv.contour_area)
p('hl', cv.hough_lines_p, B, 1, math.pi / 180, 5, 3, 1) p('hl0', cv.hough_lines_p, B) p('hl3', cv.hough_lines_p, B, 1, 0.0174, 5) p('hci', cv.hough_circles, G, 'gradient', 1, 5, 100, 10, 2, 5) p('hci0', cv.hough_circles, G) p('hci2', cv.hough_circles, G, 'gradient', 1) p('hci x', cv.hough_circles, G, 'nope', 1, 5) p('hci n', cv.hough_circles, G, 3, 1, 5) p('gf', cv.good_features_to_track, G, 5, 0.1, 2) p('gf0', cv.good_features_to_track, G) p('gf3', cv.good_features_to_track, G, 5, 0.1) p('gf5', cv.good_features_to_track, G, 5, 0.1, 2, 3, true, 0.04) p('gr', cv.get_rect_sub_pix, G, 4, 3, { x = 5.5, y = 4 }) p('gr l', cv.get_rect_sub_pix, G, 4, 3, { 5, 4 }) p('gr n', cv.get_rect_sub_pix, G, 4, 3, 5, 4) p('gr o', cv.get_rect_sub_pix, G, 4, 3, { x = 5, y = 4 }, { return_image = true }) p('cl', cv.clahe, G, 2, 2, 2) p('cl1', cv.clahe, G, 2, 2) p('cl t', cv.clahe, G, 2, { 2, 2 }) p('can', cv.canny, G, 50, 100) p('can1', cv.canny, G, 50) p('can3', cv.canny, G, 50, 100, 5) p('can L', cv.canny, G, 50, 100, 3, true) p('can o', cv.canny, G, 50, 100, 3, true, { return_image = true })
p('ph', cv.phase, F, F, true) p('c2p', cv.cart_to_polar, F, F, true) p('p2c', cv.polar_to_cart, F, F, true) p('rm', cv.remap, G, F, F, 'nearest') p('rm o', cv.remap, G, F, F, { interpolation = 'nearest', border_type = 'replicate', border_value = 9 }) p('rm n', cv.remap, G, F, F, 1) p('gts', cv.get_text_size, 'Hello', 'simplex', 1, 1) p('gts0', cv.get_text_size, 'Hello') p('gts x', cv.get_text_size, 'Hello', 'nope', 1, 1) p('gts1', cv.get_text_size, 'Hello', 'simplex') p('gts h', cv.get_text_size, 'Hello', 'hershey_simplex', 1, 2) p('gts n', cv.get_text_size, 'Hello', 0, 1, 2)
cv.is, cv.mat.cvn_y = isboth, nil
told('geometry, features', [=[
codes	2:true | 40 | 117
code	gray2bgr=(16x12x3 uint8) 396f11
code	gray2rgb=(16x12x3 uint8) 396f11
code	gray2bgra=(16x12x4 uint8) 396f11
code	gray2rgba=(16x12x4 uint8) 396f11
code	bgr2gray=(16x12x1 uint8) 396f11
code	bgr2rgb=(16x12x3 uint8) be841b
code	bgr2bgra=(16x12x4 uint8) 71d6d0
code	bgr2hsv=(16x12x3 uint8) c56f36
code	bgr2ycrcb=(16x12x3 uint8) 2c683a
code	rgb2gray=(16x12x1 uint8) ed68cb
code	rgb2bgr=(16x12x3 uint8) be841b
code	rgb2rgba=(16x12x4 uint8) 71d6d0
code	rgb2hsv=(16x12x3 uint8) aa27de
code	rgb2ycrcb=(16x12x3 uint8) 6c3559
code	bgra2gray=(16x12x1 uint8) 396f11
code	bgra2bgr=(16x12x3 uint8) 71d6d0
code	bgra2rgba=(16x12x4 uint8) be841b
code	bgra2hsv=(16x12x3 uint8) c56f36
code	bgra2ycrcb=(16x12x3 uint8) 2c683a
code	rgba2gray=(16x12x1 uint8) ed68cb
code	rgba2rgb=(16x12x3 uint8) 71d6d0
code	rgba2bgra=(16x12x4 uint8) be841b
code	rgba2hsv=(16x12x3 uint8) c56f36
code	rgba2ycrcb=(16x12x3 uint8) 2c683a
code	hsv2bgr=(16x12x3 uint8) 8575a2
code	hsv2rgb=(16x12x3 uint8) a33acf
code	hsv2bgra=(16x12x4 uint8) 8575a2
code	hsv2rgba=(16x12x4 uint8) a33acf
code	ycrcb2bgr=(16x12x3 uint8) d788cc
code	ycrcb2rgb=(16x12x3 uint8) 13338b
code	ycrcb2bgra=(16x12x4 uint8) d788cc
code	ycrcb2rgba=(16x12x4 uint8) 13338b
thr inv #116 2a0b30693a90
thr otsu_inv #121 4f2d4696330e
thr binary_inv+otsu #128 bcacd7c2eac0
thr zero #117 52df5f9af583
thr trunc_inv #122 c294a3ddd4a0
thr to_zero_inv #122 6b3d2351a000
thr tozeroinv #120 9c29274f79e2
thr binaryinv #122 21f06777de14
thr BINARY_INV #123 3d3e76f05253
thr Trunc #118 7d0015d70834
thr trunc+otsu #123 4bf8ecd25bec
thr triangle_inv #125 8430e8e69ba
rot rotate_180 #123 f741faa23406
rot 90_counterclockwise #132 ed151c0ee6f2
rot rotate_90_counterclockwise #139 993a7a577b80
rot 90_COUNTERCLOCKWISE #132 634bb99dc4f2
rot counterclockwise_90	1:false | "invalid rotate code: counterclockwise_90"
rot 90_counter_clockwise #133 9e366f2a84d1
rot 90ccw	1:false | "invalid rotate code: 90ccw"
mor black_hat #120 2ba6254aa9
mor BLACKHAT #119 5034da62910a
mor morph_open	1:false | "[string \"\"]:#: invalid morphology op: morph_open"
mor grad	1:false | "[string \"\"]:#: invalid morphology op: grad"
fl l2	1:true | {1=f0.784561,2=f0.620051,3=f4.25,4=f4,vx=f0.784561,vy=f0.620051,x=f4.25,y=f4}
fl l12 #111 575db9741850
fl fair #112 72f4860565a7
fl welsch #114 7c3ffbc6cd51
fl huber #113 6e89e341cec1
fl L2	1:true | {1=f0.784561,2=f0.620051,3=f4.25,4=f4,vx=f0.784561,vy=f0.620051,x=f4.25,y=f4}
fl dist_l2	1:false | "invalid distance type: dist_l2"
fl 2	1:true | {1=f0.784561,2=f0.620051,3=f4.25,4=f4,vx=f0.784561,vy=f0.620051,x=f4.25,y=f4}
fl nope	1:false | "invalid distance type: nope"
fl o	1:true | {1=f0.784561,2=f0.620051,3=f4.25,4=f4,vx=f0.784561,vy=f0.620051,x=f4.25,y=f4}
fl t	1:false | "bad argument #2 to 'image.cv.fit_line' (string expected, got boolean)"
ms 1	1:true | f0.0615238
ms 2	1:true | f0.422846
ms 3	1:true | f0.14201
ms i1	1:false | "bad argument #3 to 'image.cv.match_shapes' (number expected, got string)"
ms I2	1:false | "bad argument #3 to 'image.cv.match_shapes' (number expected, got string)"
ms nope	1:false | "bad argument #3 to 'image.cv.match_shapes' (number expected, got string)"
ms	1:true | f0.0615238
red nope	1:false | "invalid reduce op: nope"
red avgx	1:false | "invalid reduce op: avgx"
red true	1:false | "bad argument #3 to 'image.cv.reduce' (string expected, got boolean)"
red avg #121 85899a45657b
red avg1 #122 ee54c0550eaa
red max #115 5e660f58f3e7
red sumF #118 ceac1a81bfe4
red no #116 c0d2a8de87a0
red x	1:false | "bad argument #2 to 'image.cv.reduce' (number expected, got string)"
red G #111 dd394047d2f3
red o	1:true | img16x1 90f57afc:000000555555a9a9a9fffffff7f7f7dddddd
red o2 #120 c5e0904036c3
han #116 55d82f60810a
han f #118 ebfb3d67fd95
han n #118 8f7912aa7a58
han 6 #118 483c8e666320
han x #118 9c3197ffc7a2
cc 4 #690 b0ad3145cf32
cc 0 #596 96c0bb41465f
cc s #596 cc0db15cc4a2
cc x	1:false | "bad argument #2 to 'image.cv.connected_components_with_stats' (number expected, got string)"
ac	1:true | f24.0098
ac f	1:true | f24.0098
ac t	1:true | f30.0926
ap	1:true | {1={x=0,y=0},2={x=9,y=1},3={x=7,y=9},4={x=1,y=6}}
ap0	1:false | "bad argument #2 to 'image.cv.approx_poly_dp' (number expected, got no value)"
ap t	1:true | {1={x=0,y=0},2={x=9,y=1},3={x=7,y=9},4={x=1,y=6}}
ca	1:true | f53.5
ca o	1:true | f53.5
br	1:true | {height=10,width=10,x=0,y=0}
mar	1:true | {angle=f14.0362,center={x=f3.64706,y=f3.91176},size={height=f8.24621,width=f8.97382}}
mec	1:true | {center={x=f4.10811,y=f4.02703},radius=f5.7528}
met	1:true | {area=f77.3514,triangle={1={x=f6.13514,y=f12.4595},2={x=f9,y=f1},3={x=f-4.13514,y=f-0.459459}}}
ch	1:true | {1={x=0,y=0},2={x=9,y=1},3={x=7,y=9},4={x=1,y=6}}
mo #171 b9ca3283e907
mo G #192 9559d97c8bec
hu #115 15dc71591214
hu G #120 d7623d0fb6ca
ppt	1:true | f1
ppt m	1:true | f2.46598
ppt 3	1:false | "bad argument #2 to 'image.cv.point_polygon_test' (point)"
ppt 3m	1:false | "bad argument #2 to 'image.cv.point_polygon_test' (point)"
ppt l	1:true | f1
icc	1:true | {area=f47,contour={1={x=f1,y=f6},2={x=f1,y=f1},3={x=f9,y=f1},4={x=f7,y=f9}}}
pt	1:true | {1={x=f1,y=f1},2={x=f12,y=f1},3={x=f12,y=f9},4={x=f1,y=f9}}
tf t	1:false | "bad argument #2 to 'image.cv.transform' (expected image_object or cv.mat)"
cont x	1:false | "bad argument #1 to 'image.cv.bounding_rect' (table expected, got string)"
cont {}	1:false | "bad argument #1 to 'image.cv.bounding_rect' (contour)"
cont {1=1}	1:false | "bad argument #2 to 'image.cv.bounding_rect' (contour point)"
cont {1={1=1,2=2},2={1=3}}	1:false | "bad argument #2 to 'image.cv.bounding_rect' (contour point)"
cont {1={x=1}}	1:false | "bad argument #2 to 'image.cv.bounding_rect' (contour point)"
cont 5	1:false | "bad argument #1 to 'image.cv.bounding_rect' (table expected, got number)"
cont {1={1=1,2=2},2={1=3,2=4},3={1=5,2=1}}	1:true | {height=4,width=5,x=1,y=1}
cont {1=1,2=2,3=3,4=4,5=5,6=1}	1:false | "bad argument #2 to 'image.cv.bounding_rect' (contour point)"
cont0	1:false | "bad argument #1 to 'image.cv.contour_area' (table expected, got no value)"
hl #399 abd7326295d3
hl0	1:false | "bad argument #2 to 'image.cv.hough_lines_p' (number expected, got no value)"
hl3 #545 dd1b554e30ae
hci0	1:false | "bad argument #3 to 'image.cv.hough_circles' (number expected, got no value)"
hci2	1:false | "bad argument #4 to 'image.cv.hough_circles' (number expected, got no value)"
hci x	1:false | "invalid hough circles method: nope"
hci n	1:true | {}
gf	1:true | {1={x=f4,y=f8},2={x=f3,y=f10},3={x=f13,y=f5},4={x=f7,y=f3},5={x=f11,y=f7}}
gf0	1:false | "bad argument #2 to 'image.cv.good_features_to_track' (number expected, got no value)"
gf3	1:false | "bad argument #4 to 'image.cv.good_features_to_track' (number expected, got no value)"
gf5	1:true | {1={x=f4,y=f9},2={x=f10,y=f9},3={x=f5,y=f5},4={x=f7,y=f3},5={x=f12,y=f4}}
gr	1:true | cv.mat(4x3x1 uint8) 464d5255:aaaaaabbbbbbcbcbcb8f8f8fd0d0d0e1e1e1a6a6a6b7b7b7 {1=f1791,b=f1791}
gr l	1:true | cv.mat(4x3x1 uint8) 962c3e6c:a2a2a2b3b3b3c3c3c3adadadc8c8c8d9d9d9c4c4c4afafaf {1=f1820,b=f1820}
gr n	1:false | "bad argument #4 to 'image.cv.get_rect_sub_pix' (center)"
gr o	1:true | img4x3 962c3e6c:a2a2a2b3b3b3c3c3c3adadadc8c8c8d9d9d9
cl #111 82dd115e078b
cl1 #112 6182a525d91e
cl t #113 d593921b09
can #112 a8a15cff1d55
can1	1:false | "bad argument #3 to 'image.cv.canny' (number expected, got no value)"
can3	1:false | "attempt to index a number value"
can L	1:false | "attempt to index a number value"
can o	1:false | "attempt to index a number value"
ph #117 1cb787b8b231
c2p #226 b0b22226824
p2c #228 45481d0a0928
rm	1:true | cv.mat(16x12x1 uint8) 4f3b5fdf:333333000000000000000000000000000000000000000000 {1=f51,b=f51}
rm o #113 c5f64e5bd6ff
rm n	1:true | cv.mat(16x12x1 uint8) 4f3b5fdf:333333000000000000000000000000000000000000000000 {1=f51,b=f51}
gts	1:true | {baseline=10,height=22,width=76}
gts0	1:false | "bad argument #3 to 'image.cv.get_text_size' (number expected, got no value)"
gts x	1:false | "invalid font face: nope"
gts1	1:false | "bad argument #3 to 'image.cv.get_text_size' (number expected, got no value)"
gts h	1:true | {baseline=10,height=22,width=77}
gts n	1:true | {baseline=10,height=22,width=77}
]=]) end
do -- pictures, pos, color, dictionaries
local isboth = cv.is
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local a = pic(16, 12) local W = image.new(60, 30) for y = 0, 29 do for x = 0, 59 do W:set_color(x, y, 0xffffff) end end for y = 8, 19 do for x = 10, 25 do W:set_color(x, y, 0x102030) end end for y = 8, 19 do for x = 40, 45 do W:set_color(x, y, 0x102030) end end
p('is_color', a.is_color, a, 1, 1, a:get_color(1, 1)) p('is_color s', a.is_color, a, 1, 1, 0, 0) p('is_color 0', a.is_color, a) p('is_color 2', a.is_color, a, 1, 1) p('is_color f', a.is_color, a, 1.5, 1, 0x30400d, 90) p('is_color out', a.is_color, a, 99, 99, 0, 100) p('is_color t', a.is_color, a, 1, 1, { 1 }) p('is_colors', W.is_colors, W, { { 10, 8, 0x102030 }, { 0, 0, 0xffffff } }) p('is_colors s', W.is_colors, W, { { 10, 8, 0x102030 }, { 0, 0, 0xffffff } }, 90) p('is_colors no', W.is_colors, W, { { 10, 8, 0x902030 } }, 90) p('is_colors e', W.is_colors, W, {}) p('is_colors 0', W.is_colors, W) p('is_colors xy', W.is_colors, W, { { x = 10, y = 8, color = 0x102030 } }) p('is_colors sim', W.is_colors, W, { { 10, 8, 0x112030, 90 } }) p('is_colors bad', W.is_colors, W, { { 10 } }) p('is_colors bad2', W.is_colors, W, { 1, 2 }) p('is_colors off', W.is_colors, W, { { 10, 8, { 0x112030, 0x010000 } } })
p('fc', W.find_color, W, { { 0, 0, 0x102030 } }) p('fc no', W.find_color, W, { { 0, 0, 0x902030 } }) p('fc r', W.find_color, W, { { 0, 0, 0x102030 } }, 90, 30, 0, 59, 29) p('fc all', W.find_color, W, { find_all = true, { 0, 0, 0x102030 }, { -1, 0, 0xffffff } }) p('fc all none', W.find_color, W, { find_all = true, { 0, 0, 0x902030 } }) p('fc max', W.find_color, W, { find_all = true, max_results = 3, { 0, 0, 0x102030 } }) p('fc 0', W.find_color, W) p('fc e', W.find_color, W, {}) p('fc s', W.find_color, W, 'x') p('fc n', W.find_color, W, 0x102030) p('fc f', W.find_color, W, { { 0, 0, 0x102030 } }, 90.5) p('fc r1', W.find_color, W, { { 0, 0, 0x102030 } }, 90, 30) p('fc cnt', W.find_color, W, { max_miss = 1, { 0, 0, 0x102030 }, { 1, 0, 0x1 } })
local q = W:copy():crop(8, 6, 28, 22) p('fi', W.find_image, W, q) p('fi s', W.find_image, W, q, 95) p('fi r', W.find_image, W, q, 95, 30, 0, 59, 29) p('fi o', W.find_image, W, q, { threshold = 95 }) p('fi 0', W.find_image, W) p('fi n', W.find_image, W, 1) p('fi no', W.find_image, W, pic(8, 8), 95) p('fi all', W.find_image, W, q, { find_all = true, similarity = 90 }) p('cfi', W.cv_find_image, W, q) p('cfi s', W.cv_find_image, W, q, 95) p('cfi no', W.cv_find_image, W, pic(8, 8), 95) p('cfi 0', W.cv_find_image, W) p('cfio', W.cv_find_image_old, W, q) p('ci', W.cv_compare_image, W, W:copy()) p('ci 0', W.cv_compare_image, W) p('fsh', W.cv_find_shapes, W) p('fpo', W.cv_find_polygon, W) p('tsh', W.cv_to_shapes, W) p('fsh cnt', function() return select('#', W:cv_find_shapes()) end) p('qr', W.qr_decode, W) p('qrs', W.qr_scan, W) p('dt', W.cv_detect_templates, W, {}) p('dt0', W.cv_detect_templates, W)
p('bin', function() local c = W:copy() local r = c:binaryzation({ { 0x102030, 0x101010 } }) return r == c, r end) p('bin s', function() return W:copy():binaryzation('102030-101010') end) p('bin s2', function() return W:copy():binaryzation('102030-101010,ffffff-000000') end) p('bin 0', function() return W:copy():binaryzation() end) p('bin n', function() return W:copy():binaryzation(100) end) p('bin e', function() return W:copy():binaryzation({}) end) p('bin be', function() return W:copy():binaryzation({ { 0x102030, 0x101010 }, { 0xffffff, 0 } }) end) p('cvb', function() local c = W:copy() local r = c:cv_binaryzation() return r == c, r end) p('cvb n', function() return W:copy():cv_binaryzation(100) end) p('cvbc', function() local c = W:copy() local r = c:cv_binaryzation_copy() return r == c, r, c end) p('cvb t', function() return W:copy():cv_binaryzation({}) end)
p('rep', function() local c = W:copy() local r = c:replace_color(0x102030, 0xff0000) return r == c, c end) p('rep s', function() local c = W:copy() c:replace_color(0x112030, 0xff0000, 95) return c end) p('rep0', function() return W:copy():replace_color() end) p('rep1', function() return W:copy():replace_color(1) end) p('di', function() local c = W:copy() local r = c:draw_image(q, { left = 1, top = 2 }) return r == c, c end) p('di0', function() return W:copy():draw_image() end) p('di n', function() return W:copy():draw_image(q) end) p('di s', function() return W:copy():draw_image(5) end)
p('pos', function() local x = pos.new(1, 2, 3) return x.x, x.y, x.color, x:unpack() end) p('pos0', pos.new) p('pos1', function() local x = pos.new(1) return x.x, x.y, x.color end) p('pos s', function() return pos.new('1', '2').x end) p('pos f', function() return pos.new(1.5, 2.5).x end) p('pos t', pos.new, {}) p('pos c', function() return pos(1, 2) end) p('pos ops', function() local x, y = pos.new(1, 2), pos.new(3, 5) return (x + y).x, (x + y).y, #x, tostring(x), x < y, x == y, x == pos.new(1, 2), (x % 2) and 1 end) p('pos sub', function() return pos.new(1, 2) - pos.new(1, 1) end) p('pos mul', function() return pos.new(1, 2) * 2 end) p('pos pow', function() return pos.new(1, 2) ^ pos.new(4, 6), pos.new(1, 2) .. '' end) p('pos dist', function() return pos.distance_between(pos.new(0, 0), pos.new(3, 4)), pos.new(0, 0):distance_between(pos.new(3, 4)) end) p('pos ang', function() return pos.angle_between(pos.new(0, 0), pos.new(3, 3)), pos.angleBetween(pos.new(0, 0), pos.new(0, 3)) end) p('pos pol', function() local r = pos.polar_projection(pos.new(10, 10), 5, 90) return r.x, r.y end) p('pos is', function() return pos.is(pos.new(1, 2)), pos.is({}), pos.is() end) p('pos set', function() local x = pos.new(1, 2, 3) x.x = 9 x.r = 255 return x.x, x.color, x.r, x.g, x.b, x.c end) p('pos bad', function() return pos.new(1, 2).zz end) p('pos bads', function() pos.new(1, 2).zz = 1 end) p('pos le', function() return pos.new(1, 2) <= pos.new(3, 4) end) p('pos neg', function() return pos.new(-1, -2).x end)
for _, c in ipairs { 0x102030, 0, 0xffffffff, 0x1ff102030, '0x102030', 1.0, 1.5, -1 } do p('color ' .. tostring(c), function() local x = color.new(c) return tostring(x), x.r, x.g, x.b, x.a, x.h, x.s, x.l, x.v end) end p('color 3', function() return tostring(color.new(1, 2, 3)), tostring(color.new(1, 2, 3, 4)) end) p('color0', color.new) p('color t', color.new, {}) p('color is', function() return color.is(color.new(1)), color.is(1), color.is() end) p('color ops', function() local x, y = color.new(0x102030), color.new(0x010203) return tostring(x + y), tostring(x - y), tostring(x * 2), tostring(x / 2), tostring(x // 2), #x, x == y, x == color.new(0x102030) end) p('color ops2', function() local x, y = color.new(0x102030), color.new(0x010203) return tostring(-x), tostring(~x), tostring(x & y), tostring(x | y), tostring(x ~ y), tostring(x << 4), tostring(x >> 4), tostring(x ^ y) end) p('color call', function() local x = color.new(0x102030) return x(), x(1) end) p('color set', function() local x = color.new(0x102030) x.r = 255 return tostring(x), x.r end) p('color set2', function() local x = color.new(0x102030) x.r = 300 return tostring(x), x.r end) p('color bad', function() return color.new(1).zz end) p('color bads', function() color.new(1).zz = 5 end) p('color call0', function() return color(1, 2, 3) end)
local D = 'a$C3C$1.1.4$6\nb$FFF$0.0.12$12' p('md', function() local d = matrix_dict.new() return type(d), (tostring(d):gsub('0x%x+', '#')), d:size(), d:dump() end) p('md ls', function() local d, n = matrix_dict.load_string(D) return type(d), n, d and d:size(), d and d:dump() end) p('md0', matrix_dict.load_string) p('md n', matrix_dict.load_string, 5) p('md t', matrix_dict.load_string, {}) p('md f0', matrix_dict.load_file) p('md fx', matrix_dict.load_file, '/none') p('md add', function() local d = matrix_dict.new() local r = d:add_with_string(D) return type(r), r, d:size(), select('#', d:add_with_string(D)) end) p('md rm', function() local d = matrix_dict.load_string(D) return d:remove('zz'), d:size() end) p('md cp', function() local d = matrix_dict.load_string(D) local e = d:copy() return e == d, e:size() end) p('md mt', function() return type(getmetatable(matrix_dict.new())) end) p('dm0', a.dm_ocr, a) p('dm n', a.dm_ocr, a, 5) p('dm', function() local d = matrix_dict.new() return a:dm_ocr(d) end) p('dm s', function() local d = matrix_dict.new() return a:dm_ocr(d, 'ffffff-000000', 90) end) p('dfs0', a.dm_find_str, a) p('dfs', function() return a:dm_find_str(matrix_dict.new(), 'a') end)
p('eq cv', function() return W:cv_to_mat() end) p('to0', function() return W.cv_to_mat() end) p('ocr e', function() return image.new(20, 20):ocr_text() end) p('ocr t', function() return select('#', W:ocr_text()) end) p('aocr', function() return select('#', W:apple_ocr()), type((W:apple_ocr())) end) p('trect', function() return select('#', W:detect_rectangles()) end) p('areg', function() return W:apple_register_translation(W) end) p('areg0', function() return W:apple_register_translation() end)
cv.is, cv.mat.cvn_y = isboth, nil
told('pictures, pos, color, dictionaries', [=[
is_color #129 fb901aca8ea5
is_color s #131 efe239bdfe58
is_color 0 #131 dd0c79c7b8b5
is_color 2 #131 f4894dd6b6f7
is_color f #131 5736d75c89ab
is_color out #133 2651e9e86cfd
is_color t #131 fba0a3c57d79
is_colors	1:true | true
is_colors s	1:true | true
is_colors no	1:true | false
is_colors e	1:true | true
is_colors 0 #132 62175f3e8528
is_colors xy #191 c922fecd0cbb
is_colors sim	1:true | true
is_colors bad #192 74768877a9d3
is_colors off #192 5c7276db11d2
fc	2:true | 10 | 8
fc no	2:true | -1 | -1
fc r	2:true | 40 | 8
fc all #934 56689ec99f84
fc all none	1:true | {}
fc max #161 ac2a012e839e
fc 0 #183 7dde3f8e17e2
fc e #183 f664483215f7
fc s #183 ef962d7f3745
fc n	2:true | 10 | 8
fc f	1:false | "bad argument #3 to '?' (number has no integer representation)"
fc r1	2:true | 40 | 8
fc cnt	2:true | 10 | 8
fi	2:true | 8 | 6
fi s	2:true | 8 | 6
fi r	2:true | -1 | -1
fi o	2:true | 8 | 6
fi 0	1:false | "bad argument #1(image) to ':find_image' (string.image expected, got no value)"
fi n	1:false | "bad argument #1(image) to ':find_image' (string.image expected, got number)"
fi no	2:true | -1 | -1
fi all	1:true | {1={confidence=f100,x=8,y=6}}
cfi	3:true | 8 | 6 | f100
cfi s	1:false | "bad argument #3 to 'image.cv.find_image' (table expected, got number)"
cfi no	1:false | "bad argument #3 to 'image.cv.find_image' (table expected, got number)"
cfi 0	1:false | "bad argument #2 to 'image.cv.find_image' (image_object expected, got no value)"
cfio	3:true | 8 | 6 | f100
ci	1:true | {}
ci 0	1:false | "bad argument #2 to 'image.cv.compare_image' (image_object expected, got no value)"
fsh	1:false | "bad argument #2 to 'image.cv.find_shapes' (image_object expected, got no value)"
fpo	1:false | "bad argument #2 to 'image.cv.find_polygon' (table expected, got no value)"
tsh #130 c97830e0a663
fsh cnt	1:false | "[string \"\"]:#: bad argument #1 to 'cv_find_shapes' (image_object expected, got no value)"
dt	1:true | {}
dt0	1:false | "bad argument #2 to 'image.cv.detect_templates' (table expected, got no value)"
bin	2:true | true | img60x f755c821:000000000000000000000000000000000000
bin s	1:true | img60x f755c821:000000000000000000000000000000000000
bin s2	1:true | img60x 0a300341:ffffffffffffffffffffffffffffffffffff
bin 0	1:true | img60x 313dc457:ffffffffffffffffffffffffffffffffffff
bin n	1:true | img60x 313dc457:ffffffffffffffffffffffffffffffffffff
bin e	1:true | img60x f3f90912:000000000000000000000000000000000000
bin be	1:true | img60x 0a300341:ffffffffffffffffffffffffffffffffffff
cvb	2:true | true | img60x 313dc457:ffffffffffffffffffffffffffffffffffff
cvb n	1:true | img60x 313dc457:ffffffffffffffffffffffffffffffffffff
cvbc #129 212bf5f7261d
cvb t	1:false | "[string \"\"]:#: bad argument #1 to 'cv_binaryzation' (number expected, got table)"
rep	2:true | true | img60x fd0d2427:ffffffffffffffffffffffffffffffffffff
rep s	1:true | img60x ad59fea2:ffffffffffffffffffffffffffffffffffff
rep0 #118 c3a109508b66
rep1 #123 d49a7927857e
di	2:true | true | img60x 2178bd45:ffffffffffffffffffffffffffffffffffff
di0	1:false | "[string \"\"]:#: bad argument #1 to 'draw_image' (image_object expected, got no value)"
di n	1:true | img60x cd099c2c:ffffffffffffffffffffffffffffffffffff
di s	1:false | "[string \"\"]:#: bad argument #1 to 'draw_image' (image_object expected, got number)"
pos	1:false | "[string \"\"]:#: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos0	1:false | "bad argument #1 to '?' (number expected, got userdata)"
pos1	1:false | "[string \"\"]:#: bad argument #2 to 'new' (number expected, got userdata)"
pos s	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos f	1:false | "[string \"\"]:#: bad argument #1 to 'new' (number has no integer representation)"
pos t	1:false | "bad argument #1 to '?' (number expected, got table)"
pos c	1:true | userdata
pos ops	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos sub	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos mul	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos pow	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos dist	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos ang	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos pol	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos is	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos set	1:false | "[string \"\"]:#: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos bad	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos bads	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos le	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
pos neg	1:false | "[string \"\"]:#: bad argument #3 to 'new' (number expected, got userdata)"
color 1056816	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color 0	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color 4294967295	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color 8574214192	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color 0x102030	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color 1.0	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color 1.5	1:false | "[string \"\"]:#: bad argument #1 to 'new' (number has no integer representation)"
color -1	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color 3	2:true | "color (0x)(0x, 0x, 0x)" | "color (0x)(0x, 0x, 0x)"
color0	1:true | userdata
color t	1:false | "bad argument #1 to '?' (number expected, got table)"
color is	3:true | true | false | false
color ops	8:true | "1122867" | "990765" | "2113632" | "528408" | "528408" | 1056816 | false | true
color ops2 #124 f757c54369af
color call	2:true | 1056816 | 1056816
color set	2:true | "color (0x)(0x, 0x, 0x)" | 255
color set2	2:true | "color (0x)(0x, 0x, 0x)" | 44
color bad	1:false | "[string \"\"]:#: bad argument #2 to '__index' (r/g/b/c/x expected)"
color bads	1:false | "[string \"\"]:#: bad argument #2 to '__newindex' (r/g/b/c/x expected)"
color call0	1:true | userdata
md	4:true | "userdata" | "userdata: #" | 0 | ""
md0	1:false | "bad argument #1 to '?' (string expected, got no value)"
md n	1:true | userdata
md t	1:false | "bad argument #1 to '?' (string expected, got table)"
md fx	2:true | nil | "cannot open file '/none': No such file or directory"
md mt	1:true | "table"
dm	2:true | "" | {}
dm s	2:true | "" | {}
dfs	3:true | -1 | -1 | {}
eq cv #174 f0814d102693
ocr t	1:true | 2
trect	1:true | 2
]=]) end
do -- scalars, alpha, in place, uneven sizes
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32') local B = cv.threshold(G, 100, 255) local K = cv.get_structuring_element('rect', 3, 3)
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
p('add f', cv.add, G, 2.5) p('mul f', cv.multiply, G, 1.5) p('mul C2', cv.multiply, C3, 2) p('mul Cf', cv.multiply, C3, 1.5) p('mul Ct', cv.multiply, C3, { 2, 3, 4 }) p('mul M2', cv.multiply, M, 2) p('mul Mt', cv.multiply, M, { 1, 1, 1 }) p('div C', cv.divide, C3, 2) p('div f', cv.divide, G, 2.5) p('add C5', cv.add, C3, 5) p('add M5', cv.add, M, 5) p('sub M5', cv.subtract, M, 5) p('sub Mt', cv.subtract, M, { 5, 6, 7 }) p('sub Mt4', cv.subtract, M, { 5, 6, 7, 8 }) p('cmp Ct', cv.compare, C3, { 100, 50, 20 }, 'gt') p('cmp C5', cv.compare, C3, 100, 'gt') p('mul s', cv.multiply, G, '2')
p('ir M', cv.in_range, M, { 0, 0, 0 }, { 128, 255, 255 }) p('ir Mh', cv.in_range, M, 0x000000, 0x80ffff) p('ir M4', cv.in_range, M, { 0, 0, 0, 0 }, { 128, 255, 255, 255 }) p('ir a', cv.in_range, a, { 0, 0, 0, 0 }, { 128, 255, 255, 255 }) p('ir b', cv.in_range, C3, { blue = 0, green = 0, red = 0 }, { blue = 20, green = 255, red = 255 }) p('ir H', cv.in_range, cv.cvt_color(C3, 'BGR2HSV'), { 0, 50, 50 }, { 90, 255, 255 })
p('al32', function() local x = M:clone() x:line(1, 1, 5, 5, { 255, 128, 64, 32 }) local i = x:to_image() return i:get_color(3, 3), select('#', i:get_color(3, 3)), i end) p('al32s', function() local x = M:clone() x:set_to({ 255, 128, 64, 32 }) return x:to_image():get_color(3, 3) end) p('al0', function() local x = M:clone() x:set_to({ 255, 128, 64, 0 }) return x:to_image():get_color(3, 3) end) p('al back', function() local x = M:clone() x:set_to({ 255, 128, 64, 32 }) return cv.from_image(x:to_image()):sum() end)
p('mean m', cv.mean, G, B) p('msd m', cv.mean_std_dev, G, B) p('msd C', cv.mean_std_dev, C3) p('cnz', cv.count_non_zero, G) p('fnz', cv.find_non_zero, cv.threshold(G, 224, 255)) p('eh', cv.equalize_hist, G) p('lap', cv.laplacian, G) p('sob', cv.sobel, G, 1, 1) p('sob0', cv.sobel, G) p('sob1', cv.sobel, G, 1) p('sob4', cv.sobel, G, 'int16', 1, 0, 3) p('sch', cv.scharr, G, 0, 1) p('sch n', cv.scharr, G, 0, 1, 1) p('gpt0', cv.get_perspective_transform) p('gat', cv.get_affine_transform, { { 0, 0 }, { 5, 0 }, { 0, 5 } }, { { 1, 1 }, { 6, 1 }, { 1, 6 } }) p('ell', cv.fit_ellipse, { { 0, 0 }, { 9, 1 }, { 12, 6 }, { 7, 9 }, { 1, 6 } }) p('rri', cv.rotated_rectangle_intersection, { center = { x = 5, y = 5 }, size = { width = 6, height = 4 }, angle = 0 }, { center = { x = 7, y = 6 }, size = { width = 6, height = 4 }, angle = 30 })
p('mats', function() local r = {} for i, n in ipairs { 'size', 'shape', 'type', 'channels', 'depth', 'clone', 'min_max_loc', 'sum', 'to_image', 'astype', 'split', 'mean' } do r[i] = select(2, pcall(M[n], 5)) end return table.unpack(r) end) p('mats2', function() return M.size(5) end) p('mats3', function() return M.cvt_color(5, 'x') end) p('mats4', function() return cv.mean(5) end) p('mats5', function() local f = cv.mean return (f(5)) end) p('mats6', function() local n = 'mean' return (cv[n](5)) end) p('mats7', function() return (M.clone()) end) p('mats8', function() local x = M.threshold(G) return x end) p('mats9', function() local x = G:threshold('a', 5) return x end) p('mats10', function() local x = G:threshold(nil, 5) return x end) p('mats11', function() local x = G:threshold(5, G) return x end) p('mats12', function() local x = G:threshold(5, a) return x end)
p('rot i', function() local x = G:clone() local r = x:rotate('180', { inplace = true }) return x, r end) for _, n in ipairs { 'transpose', 'bitwise_not', 'equalize_hist', 'clahe', 'pyr_up' } do p('inp ' .. n, function() local x = G:clone() local r = x[n](x, { inplace = true }) return x, r end) end p('inp can', function() local x = G:clone() local r = x:canny(50, 100, { inplace = true }) return x end) p('inp rep', function() local x = G:clone() x['repeat'](x, 2, 1, { inplace = true }) return x end) p('inp rem', function() local x = G:clone() x:remap(F, F, { inplace = true }) return x end) p('inp sob', function() local x = G:clone() x:sobel(1, 0, { inplace = true }) return x end) p('inp 1', function() return G:clone():blur(3, { inplace = 1 }) end) p('th 1', function() return G:threshold(1, 2, 'binary', { return_threshold = 1 }) end)
p('gb even', cv.gaussian_blur, G, 4, 4, 1) p('gb 2e', cv.gaussian_blur, G, 2, 6) p('gb -', cv.gaussian_blur, G, -3, 1, 1) p('blur even', cv.blur, G, 4) p('blur 1', cv.blur, G, 1) p('med 1', cv.median_blur, G, 1) p('at even', cv.adaptive_threshold, G, 255, 'mean', 'binary', 4, 2) p('med even', cv.median_blur, G, 4) p('blur 0', cv.blur, G, 0) p('sob k4', cv.sobel, G, 1, 0, { ksize = 4 }) p('lap k2', cv.laplacian, G, { ksize = 2 })
cv.is, cv.mat.cvn_y = isboth, nil
told('scalars, alpha, in place, uneven sizes', [=[
add f #114 de144b48b3e0
mul f #114 1ffef437fec5
mul C2 #135 d978b4edc97b
mul Cf #127 5a9a6e91f8eb
mul Ct #151 cea9b5bf0972
mul M2 #153 f666326b0c0f
mul Mt #169 1f315796011f
div C #132 7f6f217236aa
div f #114 76b796bddcf4
add C5 #151 3f9ec28317e4
add M5 #169 9cb8b123ad38
sub M5 #161 aa4a910bdb5d
sub Mt #161 d69def9d4715
sub Mt4 #170 dbfdbecbb4d3
cmp Ct #151 d5d65734cca0
cmp C5 #151 d2576a381a0c
mul s #114 b34deaf47f2
ir M #113 3e2d13c0625f
ir Mh #114 95a88855e567
ir M4 #114 e8d0de78c0b3
ir a #113 f6cecb3cd2f3
ir b #113 876b5108f4ba
ir H #111 b0139cfc8b3d
al32	3:true | 9481804 | 2 | img16x12 71d6d03b:00000d25050d4a0a0d6f0f0d94140db9190d
al32s	2:true | 9481804 | 255
al0	2:true | 9481804 | 255
al back	1:true | {1=f19536,2=f22208,3=f23168,4=f48960,a=f48960,b=f19536,g=f22208,r=f23168}
mean m	1:true | {1=f149.426,b=f149.426}
msd m	2:true | {1=f149.426,b=f149.426} | {1=f32.4466,b=f32.4466}
msd C #148 bd796a5d925
cnz	1:true | 192
fnz	1:true | {1={x=5,y=4}}
eh #111 360a1715696f
lap	1:true | cv.mat(16x12x1 int16) 1e54af1e:ffffffffffffffffffffffffffffffffffff0c0c0cffffff {1=f670,b=f670}
sob	1:true | cv.mat(16x12x1 int16) de36cd22:000000000000000000000000000000000000000000000000 {1=f9,b=f9}
sob0	1:false | "bad argument #2 to 'image.cv.sobel' (number expected, got no value)"
sob1	1:false | "bad argument #3 to 'image.cv.sobel' (number expected, got no value)"
sob4	1:false | "bad argument #2 to 'image.cv.sobel' (number expected, got string)"
sch #112 cb19d937550b
sch n	1:false | "attempt to index a number value"
gpt0	1:false | "bad argument #1 to 'image.cv.get_perspective_transform' (src points)"
gat	1:true | cv.mat(3x2x1 float64) a3c19569:ffffff000000ffffff000000ffffffffffff {1=f4,b=f4}
ell	1:true | {angle=f118.308,center={x=f5.56009,y=f3.98979},size={height=f13.8538,width=f8.76732}}
rri #166 d1092514a23d
mats #815 7a43d6aa0a7a
mats2	1:false | "[string \"\"]:#: bad argument #1 to 'size' (expected image_object or cv.mat)"
mats3	1:false | "[string \"\"]:#: bad argument #1 to 'cvt_color' (expected image_object or cv.mat)"
mats4	1:false | "[string \"\"]:#: bad argument #1 to 'mean' (expected image_object or cv.mat)"
mats5	1:false | "[string \"\"]:#: bad argument #1 to 'f' (expected image_object or cv.mat)"
mats6	1:false | "[string \"\"]:#: bad argument #1 to '?' (expected image_object or cv.mat)"
mats7	1:false | "[string \"\"]:#: bad argument #1 to 'clone' (expected image_object or cv.mat)"
mats8	1:false | "[string \"\"]:#: bad argument #2 to 'threshold' (number expected, got no value)"
mats9	1:false | "[string \"\"]:#: bad argument #1 to 'threshold' (number expected, got string)"
mats10	1:false | "[string \"\"]:#: bad argument #1 to 'threshold' (number expected, got nil)"
mats11	1:false | "[string \"\"]:#: bad argument #2 to 'threshold' (number expected, got cv.mat)"
mats12	1:false | "[string \"\"]:#: bad argument #2 to 'threshold' (number expected, got image_object)"
rot i #216 10139ce3b27a
inp transpose #224 34354d03e228
inp bitwise_not #226 abec5da2a1af
inp equalize_hist #228 1ab1b1cce06e
inp clahe #220 e6fcff115718
inp pyr_up	1:false | "[string \"\"]:#: pyr_up does not support opts.inplace=true"
inp can #116 8829fe48169f
inp rep	1:false | "[string \"\"]:#: repeat does not support opts.inplace=true"
inp rem	1:false | "[string \"\"]:#: remap does not support opts.inplace=true"
inp sob #116 2f1ea56719b1
inp 1	1:false | "[string \"\"]:#: bad argument #2 to 'blur' (inplace)"
th 1	1:false | "[string \"\"]:#: bad argument #4 to 'threshold' (return_threshold)"
gb even #116 7c05e40b697a
gb 2e #114 1e2e4d20941c
gb - #113 42f933740bab
blur even #118 c654208cdef
blur 1 #115 275c086625cc
med 1 #114 9e962b2b40d
at even #116 9dc1e9a0324d
med even #117 56c3df090114
blur 0 #115 77ba58d3202b
sob k4 #115 38e5df5ba1d3
lap k2 #111 d09362d36728
]=]) end
do -- letters, hierarchy, points
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR') local F = G:astype('float32') local B = cv.threshold(G, 100, 255) local K = cv.get_structuring_element('rect', 3, 3)
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
for _, f in ipairs { 'simplex', 'plain', 'duplex', 'complex', 'triplex', 'complex_small', 'script_simplex', 'script_complex', 'hershey_simplex', 'hershey_plain', 'hershey_complex_small', 'SIMPLEX', 'FONT_HERSHEY_SIMPLEX', 'italic' } do local ok, r = pcall(cv.get_text_size, 'a', f, 10, 1) if not ok then print('font ' .. f, r) else local o = {} for c = 32, 126 do o[#o + 1] = math.tointeger((cv.get_text_size(string.char(c), f, 10, 1).width - 1) / 1) end print('font ' .. f, r.height, r.baseline, table.concat(o, ' ')) end end
p('fw 0', cv.get_text_size, '', 'simplex', 1, 1) p('fw u', cv.get_text_size, '\xc3\xa9', 'simplex', 1, 1) p('fw d', cv.get_text_size, 'ab', 0, 0.5, 3) p('fw 9', cv.get_text_size, 'ab', 3, 1.3) p('fw nl', cv.get_text_size, 'a\nb', 'simplex', 1, 1)
local N = image.new(40, 40) local function box(x, y, u, v, c) for j = y, v do for i = x, u do N:set_color(i, j, c) end end end box(0, 0, 39, 39, 0) box(2, 2, 30, 30, 0xffffff) box(4, 4, 14, 28, 0) box(6, 6, 12, 14, 0xffffff) box(6, 17, 12, 26, 0xffffff) box(8, 19, 10, 24, 0) box(17, 4, 28, 28, 0) box(33, 33, 38, 38, 0xffffff) box(35, 35, 36, 36, 0)
for _, m in ipairs { 'external', 'list', 'ccomp', 'tree' } do p('hier ' .. m, function() local c, h = cv.find_contours(cv.cvt_color(N, 'BGRA2GRAY'), m, 'simple', { return_hierarchy = true }) local o = {} for i, q in ipairs(h) do o[i] = table.concat({ q[1], q[2], q[3], q[4], c[i][1].x, c[i][1].y }, ',') end return #c, #h, table.concat(o, ' ') end) end p('hier e', function() return cv.find_contours(cv.threshold(G, 255, 255), 'tree', 'simple', { return_hierarchy = true }) end) p('hier 1', function() return cv.find_contours(B, 'tree', 'simple', { return_hierarchy = 1 }) end)
p('pt', function() local x = cv.cvt_color(N, 'BGRA2GRAY'):set_to(0) x:put_text('l', { x = 5, y = 30 }, 'simplex', 1, 255, 1) return x:sum(), x end) p('pt2', function() local x = cv.cvt_color(N, 'BGRA2GRAY'):set_to(0) x:put_text('l', { x = 5, y = 30 }, 'simplex', 1, 255) return x:sum() end) p('pt3', cv.put_text, G, 'a', { x = 1, y = 5 }) p('pt4', cv.put_text, G, 'a', { x = 1, y = 5 }, 'simplex') p('pt5', cv.put_text, G, 'a', { x = 1, y = 5 }, 'simplex', 1) p('pt6', cv.put_text, G, 'a', { x = 1, y = 5 }, 'nope', 1, 255) p('pt7', cv.put_text, G) p('pt img', function() local i = pic(16, 12) local r = cv.put_text(i, 'a', { x = 1, y = 5 }, 'simplex', 0.5, 255) return image.is(r), i end)
p('poly m', function() return G:clone():polylines({ tri }, true, 255) end) p('poly s', function() return G:clone():polylines(tri, true) end) p('ch f', cv.convex_hull, { { 0.5, 0 }, { 4.2, 1 }, { 3, 6 } }) p('br f', cv.bounding_rect, { { 0.5, 0.7 }, { 4.2, 1 }, { 3, 6 } }) p('ap f', cv.approx_poly_dp, { { 0.5, 0.7 }, { 4.2, 1 }, { 3, 6 } }, 0.1, true) p('ca f', cv.contour_area, { { 0.5, 0 }, { 4.2, 1 }, { 3, 6 } }) p('cont {}', cv.bounding_rect, {}) p('gat flat', cv.get_affine_transform, { 0, 0, 5, 0, 0, 5 }, { 1, 1, 6, 1, 1, 6 }) p('gat 4', cv.get_affine_transform, big, big) p('gpt 3', cv.get_perspective_transform, { { 0, 0 }, { 5, 0 }, { 0, 5 } }, { { 0, 0 }, { 5, 0 }, { 0, 5 } }) p('tf flat', cv.transform, { 0, 0, 5, 0 }, R) p('fl flat', cv.fit_line, { 0, 0, 5, 0 }) p('fe 3', cv.fit_ellipse, { { 0, 0 }, { 5, 0 }, { 0, 5 } }) p('ln line', function() local x = G:clone() local r = x:line(1, 1, 5, 5, 255) return rawequal(r, x) end) p('ln f', function() return G:clone():line(1.5, 1, 5, 5, 255) end) p('ln s', function() return G:clone():line('1', 1, 5, 5, '255', '2') end) p('ci -', function() return G:clone():circle(6, 6, 3, 255, -1) end) p('ff img', function() local i = pic(16, 12) local r, q = cv.flood_fill(i, { x = 1, y = 1 }, 0xff0000, 30, 30) return i, r, q end) p('ff C', function() return C3:flood_fill({ x = 1, y = 1 }, { 255, 0, 0 }, { 40, 40, 40 }, { 40, 40, 40 }) end) p('ff Cn', function() return C3:flood_fill({ x = 1, y = 1 }, { 255, 0, 0 }, 40, 40) end) p('ct f', function() return cv.copy_to(M, C3) end)
cv.is, cv.mat.cvn_y = isboth, nil
told('letters, hierarchy, points', [=[
font simplex #394 90ec2267af49
font plain #365 5fe637038064
font duplex #392 848e02918c98
font complex #397 96377ec38df6
font triplex #397 71013ca4f535
font complex_small #394 8033acae8356
font script_simplex #399 ecf9ecdcaed1
font script_complex #404 ce7d7ba6246a
font hershey_simplex #402 b4f5d90a7e0
font hershey_plain #373 cc621d299b
font hershey_complex_small #402 fa96e7d77bed
font SIMPLEX #394 46b3ed969269
font FONT_HERSHEY_SIMPLEX #407 3486606a6396
font italic	invalid font face: italic
fw 0	1:true | {baseline=10,height=22,width=1}
fw u	1:true | {baseline=10,height=22,width=37}
fw d	1:true | {baseline=6,height=12,width=22}
fw 9	1:true | {baseline=12,height=28,width=54}
fw nl	1:true | {baseline=10,height=22,width=57}
hier external	3:true | 2 | 2 | "2,0,0,0,33,33 0,1,0,0,2,2"
hier list #131 4e64ba4a5452
hier ccomp #132 ba55d2ab02c
hier tree #131 fef31f47abac
hier e	2:true | {} | {}
hier 1	1:false | "[string \"\"]:#: bad argument #4 to 'find_contours' (return_hierarchy)"
pt3	1:false | "bad argument #5 to 'image.cv.put_text' (number expected, got no value)"
pt4	1:false | "bad argument #5 to 'image.cv.put_text' (number expected, got no value)"
pt5	1:false | "bad argument #6 to 'image.cv.put_text' (color)"
pt6	1:false | "invalid font face: nope"
pt7	1:false | "bad argument #2 to 'image.cv.put_text' (string expected, got no value)"
poly m #115 bdd12db40097
poly s	1:false | "[string \"\"]:#: bad argument #1 to 'polylines' (points)"
ch f	1:true | {1={x=3,y=6},2={x=0,y=1},3={x=0,y=0}}
br f	1:true | {height=7,width=4,x=0,y=0}
ap f	1:true | {1={x=0,y=0},2={x=0,y=1},3={x=3,y=6}}
ca f	1:true | f1.5
cont {}	1:false | "bad argument #1 to 'image.cv.bounding_rect' (contour)"
gat flat	1:false | "bad argument #1 to 'image.cv.get_affine_transform' (src points)"
gat 4	1:false | "bad argument #1 to 'image.cv.get_affine_transform' (src points)"
gpt 3	1:false | "bad argument #1 to 'image.cv.get_perspective_transform' (src points)"
tf flat	1:false | "bad argument #3 to 'image.cv.transform' (point)"
fl flat	1:false | "bad argument #2 to 'image.cv.fit_line' (contour point)"
fe 3	1:false | "bad argument #1 to 'image.cv.fit_ellipse' (fit_ellipse requires at least 5 points)"
ln line	1:true | false
ln f	1:false | "[string \"\"]:#: bad argument #1 to 'line' (number has no integer representation)"
ln s #113 68459d298a02
ci - #113 965ecdd962d6
]=]) end
do -- last points
local isboth = cv.is
local a = pic(16, 12) local M = cv.from_image(a) local G = cv.cvt_color(M, 'BGRA2GRAY') local C3 = cv.cvt_color(M, 'BGRA2BGR')
local cvis = cv.is cv.is = function(v) return not image.is(v) and cvis(v) end
local tri = { { x = 0, y = 0 }, { x = 9, y = 1 }, { x = 7, y = 9 }, { x = 1, y = 6 } }
p('mat t', function() local o = {} for k, v in pairs(cv.mat) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end)      -- 1.3.8-20261225 has the constructors too
local function px(...) local d = image.load_pixels_data(string.char(...):rep(4), 2, 2, 8) local c, al = d:get_color(0, 0) return ('%06x'):format(c & 0xffffff), al, select('#', image.load_pixels_data(string.char(...):rep(4), 2, 2, 8)) end
p('px1', px, 10, 20, 30, 255) p('px2', px, 255, 0, 0, 0) p('px3', px, 0, 255, 0, 0) p('px4', px, 0, 0, 255, 0) p('px5', px, 0, 0, 0, 255) p('px6', px, 200, 100, 50, 128) p('px7', px, 100, 100, 100, 100) p('pxr', function() local x = pic(4, 3) local s = {} for y = 0, 2 do for i = 0, 3 do local c = x:get_color(i, y) s[#s + 1] = string.char(c & 255, c >> 8 & 255, c >> 16 & 255, 255) end end local r, t = image.load_pixels_data(table.concat(s), 4, 3, 16) return x, r, math.type(t), t < 1 end) p('px bad', image.load_pixels_data, 'abc', 2, 2, 8) p('px row', function() return (image.load_pixels_data(('\10\20\30\255'):rep(8), 1, 4, 8)) end)
p('poly m', function() return G:polylines({ tri }, true, 255) end) p('poly 0', function() return G:polylines({}, true, 255) end) p('poly f', function() return G:polylines({ 1, 2, 3, 4 }, true, 255) end) p('fp 0', function() return G:fill_poly({}, 255) end) p('dc 0', function() return G:draw_contours({}, 255) end) p('line 3', function() return C3:line(1, 1, 9, 9, { 255, 0, 0 }, 3) end) p('gat 3', cv.get_affine_transform, { { 0, 0 }, { 5, 0 } }, tri) p('gat x', cv.get_affine_transform, { { 0, 0 }, { 5, 0 }, { 0, 'x' } }, { { 0, 0 }, { 5, 0 }, { 0, 5 } }) p('fl flat', cv.fit_line, { 0, 0, 5, 0 }) p('fl 1', cv.fit_line, { { 1, 1 } }) p('hull 1', cv.convex_hull, { { 1, 1 } }) p('ptt', cv.point_polygon_test, tri, { x = 0, y = 0 }) p('ptt e', cv.point_polygon_test, tri, { x = 5 }) p('fe 5', cv.fit_ellipse, { { 0, 0 }, { 5, 0 }, { 0, 5 } }) p('ms g', cv.match_shapes, G, G) p('ca G', cv.contour_area, G) p('ct M', cv.copy_to, G) p('blend', cv.add_weighted, G, 0.5, G, 0.5, { return_image = true })
p('ff C', function() return C3:flood_fill({ x = 1, y = 1 }, { 255, 0, 0 }, 40, 40) end) p('ff t', function() return G:flood_fill({ x = 1, y = 1 }, 9, { 20 }, { 20 }) end) p('ff 1', function() return G:flood_fill({ x = 1, y = 1 }, 9, 20) end) p('ff c0', function() return G:flood_fill({ x = 1, y = 1 }) end) p('ff s', function() return G:flood_fill({ x = 1, y = 1 }, 9, 'x') end) p('ff mi', function() local x = G:clone() local r, q = x:flood_fill({ x = 1, y = 1 }, 9, 20, 20, { inplace = true, return_image = true, return_mask = true }) return x, r, q end)
p('hsv', function() local o = {} for h = 0, 250, 10 do local q = C3:set_to({ 200, 150, h }):cvt_color('HSV2BGR'):sum() o[#o + 1] = ('%d,%d,%d'):format(q[1] // 192, q[2] // 192, q[3] // 192) end return table.concat(o, ' ') end) p('lab', function() local o = {} for _, c in ipairs { 0x000000, 0xffffff, 0xff0000, 0x00ff00, 0x0000ff, 0x102030, 0x808080, 0xc08040, 0x123456, 0xfedcba, 0x4080c0, 0x7f3311, 0x010203, 0xf0f000, 0x00f0f0, 0xf000f0 } do local q = C3:set_to(c):cvt_color('BGR2LAB'):sum() o[#o + 1] = ('%d,%d,%d'):format(q[1] // 192, q[2] // 192, q[3] // 192) end return table.concat(o, ' ') end)
p('pt', function() local x = cv.cvt_color(cv.from_image(image.new(40, 40)), 'BGRA2GRAY') local r = x:put_text('l', { x = 5, y = 30 }, 'simplex', 1, 255, 1) return x:sum(), r:sum()[1] > 0, r:type() end) p('res m', function() return M:resize(8, 6):type(), cv.resize(a, 8, 6) end) p('resc', cv.resize_copy, a, 8, 6) p('resc m', cv.resize_copy, M, 8, 6) p('bin', cv.binaryzation, a, 100) p('bin m', cv.binaryzation, G, 100) p('bin c', cv.binaryzation_copy, a, 100) p('bin 0', cv.binaryzation, a) p('binz 0', cv.binarize_copy, a) p('fi 0', cv.find_image, a) p('fi m', cv.find_image, M, M) p('fi', cv.find_image, a, a) p('fio', cv.find_image_old, a, a) p('ts', function() return #cv.to_shapes(a) end) p('cmp', cv.compare_image, a, a) p('ver', cv.version) p('hash', function() return cv._VERSION, cv._CV_VERSION, cv._AUTHOR end) p('bif', cv.min_max_loc, G, B)
cv.is, cv.mat.cvn_y = isboth, nil
told('last points', [=[
mat t	1:true | "eye:function from_bytes:function from_table:function is:function ones:function zeros:function"
poly m	1:false | "[string \"\"]:#: bad argument #4 to 'polylines' (contour point)"
poly 0 #115 e44a57aba93a
poly f	1:false | "[string \"\"]:#: bad argument #4 to 'polylines' (contour)"
fp 0 #113 97ba8bc55a4c
dc 0 #113 16d04ac4b5dd
line 3 #151 5e3f05140c67
gat 3	1:false | "bad argument #1 to 'image.cv.get_affine_transform' (src points)"
gat x	1:false | "bad argument #3 to 'image.cv.get_affine_transform' (point)"
fl flat	1:false | "bad argument #2 to 'image.cv.fit_line' (contour point)"
fl 1	1:true | {1=f1,2=f0,3=f1,4=f1,vx=f1,vy=f0,x=f1,y=f1}
hull 1	1:true | {1={x=1,y=1}}
ptt	1:true | f0
ptt e	1:false | "bad argument #2 to 'image.cv.point_polygon_test' (point)"
fe 5	1:false | "bad argument #1 to 'image.cv.fit_ellipse' (fit_ellipse requires at least 5 points)"
ms g	1:false | "bad argument #1 to 'image.cv.match_shapes' (contour1)"
ca G	1:false | "bad argument #1 to 'image.cv.contour_area' (table expected, got cv.mat)"
ct M #113 f6327bd3b0a
blend	1:false | "bad argument #5 to 'image.cv.add_weighted' (number expected, got table)"
ff C #192 648e9a28afe8
ff t #156 b66b9525f745
ff 1 #156 7cb332835b73
ff c0	1:false | "[string \"\"]:#: bad argument #2 to 'flood_fill' (new_value)"
ff s	1:false | "[string \"\"]:#: bad argument #3 to 'flood_fill' (lo_diff)"
ff mi #311 767b84263bab
hsv #181 9e3f70ccb032
lab #181 95c29f6e1c10
res m	2:true | "uint8C4" | img8x6 c23b8970:181d0f622716ac311d763b2440452b8a4f32
resc	1:true | img8x6 c23b8970:181d0f622716ac311d763b2440452b8a4f32
resc m	1:false | "bad argument #1 to 'image.cv.resize_copy' (image_object expected, got cv.mat)"
bin	1:true | img8x6 d9582ea7:000000000000000000000000000000000000
bin c	1:true | img8x6 d9582ea7:000000000000000000000000000000000000
bin 0	1:true | img8x6 d9582ea7:000000000000000000000000000000000000
binz 0	1:true | img8x6 d9582ea7:000000000000000000000000000000000000
fi 0	1:false | "bad argument #2 to 'image.cv.find_image' (image_object expected, got no value)"
fi m	1:false | "bad argument #1 to 'image.cv.find_image' (image_object expected, got cv.mat)"
fi	3:true | 0 | 0 | f100
fio	3:true | 0 | 0 | f100
ts	1:true | 3
cmp	1:true | {}
ver	1:true | "3.4.20"
hash	3:true | "1.4.3" | "3.4.20" | "XXTouch"
bif	1:true | {max_loc={x=5,y=4},max_val=f225,min_loc={x=0,y=0},min_val=f1}
]=]) end
