-- Answers of the original 1.3.8-20261225 on the phone, 26 Dec 2026 (docs/ORIGINAL-20261225.md): argument errors of ncnn and onnxruntime (given nil, missing argument, name and place of the call), empty pictures, cv_binaryzation of
-- transparent pixels, sys.ctlbyname.
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function said(want, f, ...) local ok, e = pcall(f, ...) if ok then error('no error, want ' .. want, 2) end eq((tostring(e):gsub('^%[string .-%]:%d+: ', '@'):gsub('^[%w_./-]*:%d+: ', '@')), want) end
local N, O = require('ncnn'), require('onnxruntime') local m, t = N.mat('float32', { 1, 4 }, { 1, 2, 3, 4 }), O.tensor('float32', { 1, 4 }, { 1, 2, 3, 4 })
-- through pcall: the full name and no place; a nil that was given is "nil", nothing is "no value"
said("bad argument #2 to 'onnxruntime.scale_boxes' (table expected, got no value)", O.scale_boxes, t) said("bad argument #2 to 'onnxruntime.scale_boxes' (table expected, got nil)", O.scale_boxes, t, nil)
said("bad argument #1 to 'onnxruntime.sigmoid' (onnxruntime.tensor expected, got no value)", O.sigmoid) said("bad argument #1 to 'onnxruntime.sigmoid' (onnxruntime.tensor expected, got nil)", O.sigmoid, nil)
said("bad argument #1 to 'onnxruntime.tensor' (string expected, got nil)", O.tensor, nil) said("bad argument #2 to 'onnxruntime.concat' (number expected, got nil)", O.concat, { t }, nil) said("bad argument #2 to 'onnxruntime.concat' (number expected, got no value)", O.concat, { t })
said("bad argument #2 to 'onnxruntime.records_from_boxes' (onnxruntime.tensor expected, got nil)", O.records_from_boxes, t, nil)
said("bad argument #1 to 'ncnn.sigmoid' (ncnn.mat expected, got nil)", N.sigmoid, nil) said("bad argument #1 to 'ncnn.net' (table expected, got no value)", N.net) said("bad argument #1 to 'ncnn.net' (table expected, got nil)", N.net, nil)
said("bad argument #2 to 'ncnn.concat' (number expected, got nil)", N.concat, { m }, nil) said("bad argument #2 to 'ncnn.nms' (ncnn.mat expected, got no value)", N.nms, m) said("bad argument #2 to 'ncnn.where' (ncnn.mat expected, got nil)", N.where, m, nil, m)
said("bad argument #1 to 'ncnn.tensor_from_images' (table expected, got nil)", N.mat_from_images, nil) said("bad argument #2 to 'ncnn.rotated_nms' (ncnn.mat expected, got no value)", N.rotated_nms, m) said("bad argument #2 to 'ncnn.clamp' (number expected, got nil)", N.clamp, m, nil)
-- called by name: that name and the line; a method does not count its object
said("@bad argument #2 to 'concat' (number expected, got no value)", function() local x = N.concat({ m }) return x end) said("@bad argument #2 to 'concat' (number expected, got no value)", function() return N.concat({ m }) end)
said("@bad argument #1 to 'session' (table expected, got nil)", function() local x = N.session(nil) return x end) said("@bad argument #1 to 'to' (string expected, got no value)", function() local x = m:to() return x end)
said("bad argument #2 to '?' (string expected, got nil)", m.to, m, nil) said("bad argument #2 to '?' (string expected, got no value)", m.to, m) said("@bad argument #1 to 'to' (ncnn.mat expected, got number)", function() local x = m.to(5, 'float32') return x end)
said("@bad argument #1 to 'add' (number expected, got string)", function() local x = m:add('x') return x end) said("@bad argument #1 to 'clamp' (number expected, got nil)", function() local x = m:clamp(nil, 1) return x end)
said("@bad argument #1 to 'decode' (ncnn.mat expected, got nil)", function() local d = N.create_decoder() local x = d:decode(nil) return x end)
-- options that may be missing
eq(table.concat(N.scale_boxes(m):flatten():to_table(), ' '), '1.0 2.0 3.0 4.0') eq(N.nms(m, N.mat('float32', { 1 }, { 1 }), nil):type(), 'int32') eq(N.create_decoder(5), nil)
eq(select(2, N.reshape_keypoints(m)), 'keypoint_count is required when tensor width is not divisible by keypoint_dim')
do local r = O.tensor('float32', { 1, 4 }, { 1, 2, 3, 4 }) for i = 1, 300 do local _ = pcall(O.scale_boxes, r, nil) end eq(select('#', O.sigmoid(r)), 1) local co = coroutine.wrap(function() return O.sigmoid(r):type() end) eq(co(), 'float32') end
-- resize: a side of 0
local a = image.new(4, 3) local z = a:copy():resize(0, 0) eq(z:width(), 0) eq(z:height(), 0) local c, al = z:get_color(0, 0) eq(c, 0) eq(al, 0) eq(z:is_destroyed(), false) eq(z:copy():width(), 0)
local w, h = a:copy():resize(5, 0):size() eq(w, 5) eq(h, 0) w, h = a:copy():resize(0, 5):size() eq(w, 0) eq(h, 5) w, h = z:copy():resize(3, 2):size() eq(w, 3) eq(h, 2) c, al = z:copy():resize(3, 2):get_color(2, 1) eq(c, 0) eq(al, 0)
eq(a:resize_copy(0, 0):width(), 0) eq(a:width(), 4) said('@cv_resize: invalid output size', function() a:copy():cv_resize(0, 5) end) said('@resize: invalid output size', function() a:copy():resize(-1, 5) end)      -- the original makes a picture -1 wide of the last one
-- cv_binaryzation goes by the colour that get_color returns; nothing stays transparent
local g = image.new(4, 1):set_color(0, 0, 0x202020, 128):set_color(1, 0, 0xc0c0c0, 200):set_color(2, 0, 0xc0c0c0, 0):set_color(3, 0, 0x606060, 128) g:cv_binaryzation(100) for x, want in ipairs { 0, 0xffffff, 0xffffff, 0 } do local v, o = g:get_color(x - 1, 0) eq(v, want, x) eq(o, 255, x) end
-- ours on purpose: nil and the reason, where the original raises "not enough memory"
do local v, e = sys.ctlbyname('hw.nosuchname') eq(v, nil) eq(type(e), 'string') end said("bad argument #1 to 'sys.ctlbyname' (string expected, got nil)", sys.ctlbyname, nil) said("bad argument #1 to 'sys.ctlbyname' (string expected, got no value)", sys.ctlbyname)
-- every method of a picture on empty pictures: any answer, no crash (run with ASan by hand on 26 Dec 2026: find_image with an empty template and cv.* read beyond the pixels before)
do
local I = image local big = I.new(6, 5) for y = 0, 4 do for x = 0, 5 do big:set_color(x, y, x * 40 << 16 | y * 50, 60 * x // 1 & 255) end end
local E = { function() return big:copy():resize(0, 0) end, function() return big:copy():resize(5, 0) end, function() return big:copy():resize(0, 5) end, function() return I.new_text_image('', { size = 10 }) end }
local skip = { __gc = 1, destroy = 1, save_to_album = 1 } local names = {} for k, v in pairs(getmetatable(big).__index) do if type(v) == 'function' and not skip[k] and type(k) == 'string' then names[#names + 1] = k end end table.sort(names)
local args = { {}, { 0, 0 }, { 0, 0, 0, 0 }, { 1, 1, 2, 2 }, { big }, { 3, 3 }, { { { 0, 0, 0xff } } }, { { { 0, 0 } } }, { big, { left = 1, top = 1 } }, { 'x' }, { 100 }, { 1, 1, 0xff, 7 }, { 0xff0000, 0xff, 90 } } local n = 0
for _, k in ipairs(names) do for _, mk in ipairs(E) do for _, a in ipairs(args) do local e = mk() if e then local ok, r = pcall(e[k], e, table.unpack(a)) n = n + 1 if ok and type(r) == 'userdata' then pcall(function() return r:get_color(0, 0), r:png_data() end) end
  pcall(big.copy(big)[k], big:copy(), e, a[1], a[2]) end end end end
for _, k in ipairs { 'resize', 'crop', 'gaussian_blur', 'rotate', 'flip', 'threshold', 'canny', 'histogram', 'find_contours', 'match_template', 'min_max_loc', 'cvt_color', 'absdiff' } do if cv and cv[k] then for _, mk in ipairs(E) do pcall(cv[k], mk(), 3, 3) pcall(cv[k], mk(), 1, 1, 1, 1) pcall(cv[k], big, mk()) end end end
end
