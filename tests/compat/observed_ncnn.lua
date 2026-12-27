-- ncnn, paddleocr_ncnn, yolo_ncnn, ssl.clientparams: answers of the original 1.3.8-20261225 on the phone, 25 and 26 Dec 2026 (docs/ORIGINAL-20261225.md).
-- Models run with the ncnn library (third_party/ncnn): tests/ncnn. The test program of this file is built without it, so a net of real files answers nil and that reason here.
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(want, f, ...) local ok, e = pcall(f, ...) if ok then error('no error, want ' .. want, 2) end e = tostring(e):gsub('^.-:%d+: ', '') eq(e, want) end
local function row(m) local o = {} for i, v in ipairs(m:to_table()) do o[i] = ('%.6g'):format(v) end return tostring(m) .. ' ' .. table.concat(o, ' ') end
local function names(t) local k = {} for n in pairs(t) do k[#k + 1] = tostring(n) end table.sort(k) return table.concat(k, ' ') end
local ncnn = require('ncnn')
eq(names(ncnn), 'box_points clamp clip_boxes clip_keypoints concat create_decoder crop_masks_by_boxes ctc_greedy_decode db_postprocess decode_dense_detection decode_matrix_candidates decode_yolo decode_yolo_obb exp gpu_count has_vulkan mask_iou mask_to_polygon mat mat_from_bytes mat_from_image mat_from_images mat_from_quad mat_from_quads matmul net nms obb_records_from_rows points_to_records project_masks proto_masks records_from_boxes reshape_keypoints resize_masks rotated_nms scale_boxes scale_keypoints scale_points session sigmoid stack tensor tensor_from_bytes tensor_from_image tensor_from_images tensor_from_quad tensor_from_quads threshold_masks version where xywh_to_xyxy xyxy_to_xywh')
eq(ncnn.version(), '1.0.20260526') eq(ncnn.has_vulkan(), false) eq(ncnn.gpu_count(), 0) eq(ncnn.mat, ncnn.tensor) eq(ncnn.mat_from_image, ncnn.tensor_from_image) eq(ncnn.net, ncnn.session)
-- mat
local m = ncnn.mat('float32', { 2, 3 }, { 1, 2, 3, 4, 5, 6 }) local s = ncnn.mat('float32', { 2 }, { 0.9, 0.8 })
eq(type(m), 'userdata') eq(tostring(m), 'ncnn.mat{float32,2D}') eq(getmetatable(m).__name, 'ncnn.mat')
eq(names(getmetatable(m).__index), 'add argmax bytes clamp clone copy_from_bytes dims div dot exp fill flatten gather get is_released matmul max mean min mul normalize rank release reshape select set shape sigmoid size slice softmax sort squeeze sub sum to to_table topk transpose type unsqueeze')
raised("bad argument #1 to 'ncnn.mat' (string expected, got no value)", ncnn.mat)
for ty, want in pairs { float32 = 'float32', float = 'float32', double = 'double', float64 = 'double', uint8 = 'uint8', int32 = 'int32', int64 = 'int64' } do local x = ncnn.mat(ty, { 2 }, { 1, 2 }) eq(tostring(x), 'ncnn.mat{' .. want .. ',1D}') eq(x:type(), want) end
for _, ty in ipairs { 'float16', 'int8', 'int16', 'bool', 'string', 'nope' } do eq(ncnn.mat(ty, { 2 }, { 1, 2 }), nil, ty) end
eq(ncnn.mat('float32', { 1, 1, 1, 1, 2 }, { 1, 2 }), nil) eq(ncnn.mat('float32', {}, { 1 }), nil) eq(tostring(ncnn.mat('float32', { 1, 1, 1, 2 }, { 1, 2 })), 'ncnn.mat{float32,4D}') eq(tostring(ncnn.mat('float32', { 0 })), 'ncnn.mat{float32,1D}')
do local z = ncnn.mat('float32', { 2, 2 }) eq(row(z), 'ncnn.mat{float32,2D} 0 0 0 0') local a, b = ncnn.mat('float32', { 2, 2 }, { 1 }) eq(a, nil) eq(b, 'values length mismatch, expected 4, got 1') a, b = ncnn.mat('float32', 'x') eq(a, nil) eq(b, 'shape must be a table') end
eq(m:dims(), 2) eq(m:rank(), 2) eq(table.concat(m:shape(), ' '), '2 3') eq(m:size(), 6) eq(m:type(), 'float32') eq(m:is_released(), false) eq(#m:bytes(), 24)
eq(m:get(1, 2), 2.0) do local a, b = m:get(3, 1) eq(a, nil) eq(b, 'index out of range') a, b = m:get() eq(a, nil) eq(b, 'indices must be integers') end
eq(row(m:sum()), 'ncnn.mat{float32,1D} 21') eq(row(m:sum(1)), 'ncnn.mat{float32,1D} 5 7 9') eq(row(m:mean()), 'ncnn.mat{float32,1D} 3.5') eq(row(m:max()), 'ncnn.mat{float32,1D} 6') eq(row(m:min(2)), 'ncnn.mat{float32,1D} 1 4')
eq(m:argmax(), 6) eq(row(m:argmax(2)), 'ncnn.mat{int64,1D} 3 3') eq(row(m:argmax(1)), 'ncnn.mat{int64,1D} 2 2 2')
eq(row(m:add(1)), 'ncnn.mat{float32,2D} 2 3 4 5 6 7') eq(tostring(m:add(m)), 'ncnn.mat{float32,2D}') raised("bad argument #2 to '?' (number expected, got string)", m.add, m, 'x') raised("bad argument #2 to '?' (number expected, got no value)", m.add, m)
eq(tostring(m:to('int32')), 'ncnn.mat{int32,2D}') eq(row(m:to('uint8')), 'ncnn.mat{uint8,2D} 1 2 3 4 5 6') do local a, b = m:to('nope') eq(a, nil) eq(b, 'unsupported mat type') end
eq(table.concat(m:transpose():shape(), ' '), '3 2') eq(row(m:transpose({ 2, 1 })), 'ncnn.mat{float32,2D} 1 4 2 5 3 6') eq(tostring(m:softmax()), 'ncnn.mat{float32,2D}') eq(table.concat(m:reshape({ 3, 2 }):shape(), ' '), '3 2')
do local a, b = m:reshape({ 4, 2 }) eq(a, nil) eq(b, 'reshape element count mismatch') end
do local r = m:topk(2) eq(row(r.values), 'ncnn.mat{float32,2D} 3 2 6 5') eq(row(r.indices), 'ncnn.mat{int64,2D} 3 2 3 2') r = m:sort() eq(row(r.values), 'ncnn.mat{float32,2D} 1 2 3 4 5 6') eq(row(r.indices), 'ncnn.mat{int64,2D} 1 2 3 1 2 3') end
eq(row(m:clamp(2, 4)), 'ncnn.mat{float32,2D} 2 2 3 4 4 4') eq(row(ncnn.clamp(m, 2, 4)), 'ncnn.mat{float32,2D} 2 2 3 4 4 4') eq(row(ncnn.matmul(m, m:transpose())), 'ncnn.mat{float32,2D} 14 32 32 77')
eq(tostring(m:unsqueeze(1)), 'ncnn.mat{float32,3D}') eq(tostring(m:unsqueeze(1):squeeze()), 'ncnn.mat{float32,2D}') eq(tostring(m:unsqueeze(1):squeeze(1)), 'ncnn.mat{float32,2D}')
eq(row(m:slice(2, 1, 2)), 'ncnn.mat{float32,2D} 1 2 4 5') eq(row(m:select(1, 2)), 'ncnn.mat{float32,1D} 4 5 6') eq(row(m:gather(2, { 1, 3 })), 'ncnn.mat{float32,2D} 1 3 4 6') eq(row(m:flatten()), 'ncnn.mat{float32,1D} 1 2 3 4 5 6')
do local c = m:clone() eq(c:fill(7), true) eq(row(c), 'ncnn.mat{float32,2D} 7 7 7 7 7 7') c = s:clone() eq(c:copy_from_bytes(string.pack('<ff', 5, 6)), true) eq(row(c), 'ncnn.mat{float32,1D} 5 6') end
eq(('%.6g'):format(s:dot(s)), '1.45') eq(row(s:normalize()), 'ncnn.mat{float32,1D} 0.747409 0.664364') eq(row(m:div(2)), 'ncnn.mat{float32,2D} 0.5 1 1.5 2 2.5 3') eq(row(m:sub(1):mul(2)), 'ncnn.mat{float32,2D} 0 2 4 6 8 10')
raised("bad argument #1 to '?' (ncnn.mat expected, got number)", m.shape, 1) raised("bad argument #1 to '?' (ncnn.mat expected, got onnxruntime.tensor)", m.shape, require('onnxruntime').tensor('float32', { 1 }, { 1 }))
do local c = m:clone() eq(c:release(), true) eq(c:is_released(), true) eq(tostring(c), 'ncnn.mat{destroyed}') raised("bad argument #1 to '?' (ncnn.mat has been destroyed)", c.shape, c) eq(c:release(), true) end
-- functions of the module
local b = ncnn.mat('float32', { 2, 4 }, { 0, 0, 10, 10, 1, 1, 11, 11 })
raised("bad argument #3 to 'ncnn.nms' (table expected, got number)", ncnn.nms, b, s, 0.5) raised("bad argument #1 to 'ncnn.nms' (ncnn.mat expected, got no value)", ncnn.nms)
raised("bad argument #1 to 'ncnn.nms' (ncnn.mat expected, got onnxruntime.tensor)", ncnn.nms, require('onnxruntime').tensor('float32', { 2, 4 }, { 0, 0, 10, 10, 1, 1, 11, 11 }), s, {})
eq(row(ncnn.nms(b, s, {})), 'ncnn.mat{int32,1D} 1') eq(tostring(ncnn.nms(b, s, { iou_threshold = 0.5 })), 'ncnn.mat{int32,1D}')
eq(tostring(ncnn.sigmoid(s)), 'ncnn.mat{float32,1D}') eq(tostring(ncnn.exp(s)), 'ncnn.mat{float32,1D}') raised("bad argument #1 to 'ncnn.sigmoid' (ncnn.mat expected, got no value)", ncnn.sigmoid) raised("bad argument #1 to 'ncnn.sigmoid' (ncnn.mat expected, got number)", ncnn.sigmoid, 1)
raised("bad argument #2 to 'ncnn.concat' (number expected, got no value)", ncnn.concat, { s, s }) raised("bad argument #2 to 'ncnn.stack' (number expected, got no value)", ncnn.stack, { s, s }) raised("bad argument #2 to 'ncnn.where' (ncnn.mat expected, got number)", ncnn.where, s, 1, 0)
eq(row(ncnn.concat({ s, s }, 1)), 'ncnn.mat{float32,1D} 0.9 0.8 0.9 0.8') eq(ncnn.concat({ s, s }, 0), nil) eq(row(ncnn.stack({ s, s }, 1)), 'ncnn.mat{float32,2D} 0.9 0.8 0.9 0.8') eq(row(ncnn.stack({ s, s }, 2)), 'ncnn.mat{float32,2D} 0.9 0.9 0.8 0.8') eq(row(ncnn.where(s, s, s)), 'ncnn.mat{float32,1D} 0.9 0.8')
eq(row(ncnn.xywh_to_xyxy(b)), 'ncnn.mat{float32,2D} -5 -5 5 5 -4.5 -4.5 6.5 6.5') eq(row(ncnn.xyxy_to_xywh(ncnn.mat('float32', { 1, 4 }, { 0, 0, 10, 20 }))), 'ncnn.mat{float32,2D} 5 10 10 20')
raised("bad argument #1 to 'ncnn.mat_from_bytes' (string expected, got no value)", ncnn.mat_from_bytes) eq(row(ncnn.mat_from_bytes('float32', { 2 }, string.pack('<ff', 1, 2))), 'ncnn.mat{float32,1D} 1 2')
raised("bad argument #1 to 'ncnn.mat_from_image' (expected image_object)", ncnn.mat_from_image) raised("bad argument #1 to 'ncnn.mat_from_image' (expected image_object)", ncnn.mat_from_image, 1)
do local img = image.new(8, 6, 0xff0000) local a, e = ncnn.mat_from_image(img) eq(a, nil) eq(e, 'options must be a table')
  local t, meta = ncnn.mat_from_image(img, { width = 4, height = 4, layout = 'nchw', scale = 1 / 255 }) eq(tostring(t), 'ncnn.mat{float32,3D}') eq(table.concat(t:shape(), ' '), '3 4 4')
  eq(names(meta), 'dst_height dst_width layout letterbox_mode offset_x offset_y pad_bottom pad_left pad_right pad_top ratio resize_mode resized_height resized_width scale_x scale_y src_height src_width')
  eq(meta.layout, 'chw') eq(meta.letterbox_mode, 'stretch') eq(meta.resize_mode, 'stretch') eq(meta.dst_width, 4) eq(meta.src_width, 8) eq(meta.src_height, 6) eq(meta.scale_x, 0.5) eq(meta.ratio, 0.5) eq(('%.5f'):format(meta.scale_y), '0.66667') end
do local d = ncnn.create_decoder() eq(tostring(d), 'ncnn.decoder{detect}') eq(tostring(ncnn.create_decoder({})), 'ncnn.decoder{detect}') eq(getmetatable(d).__name, 'ncnn.decoder') eq(names(getmetatable(d).__index), 'decode is_released release schema task') end
-- net
raised("bad argument #1 to 'ncnn.net' (table expected, got no value)", ncnn.net) raised("bad argument #1 to 'ncnn.net' (table expected, got string)", ncnn.net, '') raised("bad argument #1 to 'ncnn.net' (table expected, got number)", ncnn.net, 1)
local dir = XXT_HOME_PATH .. '/log/'
local function two(want, o) local a, e = ncnn.net(o) eq(a, nil) eq(e, want) end
two('param_path and model_path are required', {}) two('param_path and model_path are required', { param_path = dir .. 'cb_t.param' }) two('param_path and model_path are required', { model_path = dir .. 'cb_t.bin' })
two('failed to load ncnn param', { param_path = dir .. 'cb_none.param', model_path = dir .. 'cb_none.bin' }) two('failed to load ncnn param', { param_path = 1, model_path = 2 })
do os.execute = nil local f = assert(io.open(dir .. 'cb_t.param', 'w')) f:write('7767517\n2 2\nInput            in0                      0 1 in0\nReLU             relu0                    1 1 in0 out0\n') f:close()
  two('failed to load ncnn model', { param_path = dir .. 'cb_t.param', model_path = dir .. 'cb_none.bin' }) f = assert(io.open(dir .. 'cb_t.bin', 'w')) f:close()
  local a, e = ncnn.net { param_path = dir .. 'cb_t.param', model_path = dir .. 'cb_t.bin' } assert((tostring(a) == 'ncnn.net{open}' and e == nil) or (a == nil and e == 'ncnn runtime is not built into this program'), tostring(a) .. ' ' .. tostring(e))      -- a net without weights opens (original and phone, 2026-12-27); a test program without the library says so (real models: tests/ncnn)
  local y = require('yolo_ncnn') local ok, why = pcall(y.new, { param_path = dir .. 'cb_t.param', model_path = dir .. 'cb_t.bin' }) assert((ok and type(why) == 'table') or (not ok and why:find('ncnn runtime is not built into this program', 1, true)), tostring(why))
  os.remove(dir .. 'cb_t.param') os.remove(dir .. 'cb_t.bin') end
-- paddleocr_ncnn
local p = require('paddleocr_ncnn')
eq(names(p), 'AUTHOR VERSION __index backend_version create has_vulkan new open version') eq(p.AUTHOR, 'XXTouch') eq(p.VERSION, '0.1.0') eq(p.__index, p) eq(p.new, p.create) eq(p.new, p.open)
eq(p.version(), '0.1.0') eq(p.backend_version(), '1.0.20260526') eq(p.has_vulkan(), false)
raised('rec ncnn model not found', p.new) raised('rec ncnn model not found', p.new, 'x') raised('rec ncnn model not found', p.new, { model_dir = dir .. 'cb_nodir' }) raised("attempt to index a number value (local 'opts')", p.new, 1)
-- yolo_ncnn
local y = require('yolo_ncnn')
eq(names(y), '_VERSION backend_version has_vulkan new supported_tasks version') eq(y._VERSION, '0.1.0') eq(y.version(), '0.1.0') eq(y.backend_version(), '1.0.20260526') eq(y.has_vulkan(), false) eq(table.concat(y.supported_tasks(), ' '), 'detect seg pose obb track classify')
local NONE = 'ncnn model not found: specify model_dir or param_path/model_path'
raised(NONE, y.new) raised(NONE, y.new, {}) raised(NONE, y.new, 'x') raised(NONE, y.new, { model_path = dir .. 'cb_none.bin' }) raised("attempt to index a number value (local 'opts')", y.new, 1)
raised('param file not found: ' .. dir .. 'cb_none.param', y.new, { param_path = dir .. 'cb_none.param', model_path = dir .. 'cb_none.bin' })
-- ssl.clientparams
local cp = require('ssl.clientparams') eq(type(cp), 'function')
local function c(params, host, name, fields) local t, n = cp(params, host) eq(type(t), 'table', host) eq(n, name, host) eq(names(t), fields or '', host) assert(not rawequal(t, params)) end
c(nil, 'a', 'a') c(nil, 'example.com', 'example.com') c({}, 'example.com', 'example.com') c({ mode = 'x', verify = 'peer', foo = 1 }, 'example.com:443', nil, 'foo mode verify') c(nil, '1.2.3.4', nil) c(nil, '[::1]', nil) c(nil, '::1', nil)
c({ a = 1 }, 'example.com', 'example.com', 'a') c({ a = 1 }, '1.2.3.4', nil, 'a') c({ host = 'x' }, 'example.com', 'example.com', 'host') c({ servername = 's' }, 'example.com', 'example.com', 'servername') c(nil, 'Example.COM', 'Example.COM') c(nil, 'localhost', 'localhost')
c(nil, 'a_b.c', 'a_b.c') c(nil, '', '') c(nil, 'example.com.', 'example.com.') c(nil, '1.2.3', '1.2.3') c(nil, '1.2.3.4.5', '1.2.3.4.5') c(nil, 'a1.2b', 'a1.2b') c(nil, 'fe80::1%en0', nil) c(nil, 'a b', 'a b') c(nil, '999.1.1.1', nil) c(nil, 'a:b', nil)
raised("attempt to index a nil value (local 'host')", cp) raised("attempt to index a nil value (local 'host')", cp, {}) raised("attempt to index a number value (local 'host')", cp, nil, 5) raised("bad argument #1 to 'pairs' (table expected, got string)", cp, 'str', 'h.example')
-- asked on the evening of 26 Dec 2026
do local im = image.new(4, 2) local function no(o, want) local t, e = ncnn.mat_from_image(im, o) eq(t, nil) eq(e, want) end no({}, 'field `width` must be an integer') no({ width = 4.5, height = 2 }, 'field `width` must be an integer') no({ width = 4 }, 'field `height` must be an integer')
  local t, meta = ncnn.mat_from_image(im, { width = '4', height = 4, resize_mode = 'letterbox' }) eq(table.concat(t:shape(), ' '), '3 4 4') eq(meta.letterbox_mode, 'center')
  local list, metas = ncnn.mat_from_images({ im, im }, { width = 2, height = 2 }) eq(table.concat(list:shape(), ' '), '2 3 2 2') eq(metas[2].layout, 'chw') eq(metas[2].channel_order, nil)
  local q = { { x = 0, y = 0 }, { x = 4, y = 0 }, { x = 4, y = 2 }, { x = 0, y = 2 } } eq(table.concat(ncnn.mat_from_quad(im, q, { width = 2, height = 2 }):shape(), ' '), '3 2 2') eq(table.concat(ncnn.mat_from_quads(im, { q }, { width = 2, height = 2 }):shape(), ' '), '1 3 2 2')
  local m = ncnn.mat('float32', { 2, 2 }, { 1, 2, 3, 4 }) eq(m:set(1, 1, 9), true) eq(m:get(1, 1), 9.0) local function says(want, f, ...) local ok, e = pcall(f, ...) eq(ok, false) eq(e, want) end      -- no place in the script before the words
  says("bad argument #4 to '?' (number expected, got no value)", m.set, m, { 1, 2 }, 9) says("bad argument #1 to 'ncnn.mask_iou' (table expected, got ncnn.mat)", ncnn.mask_iou, m, m) says("bad argument #1 to 'ncnn.rotated_nms' (ncnn.mat expected, got no value)", ncnn.rotated_nms)
  says("bad argument #1 to 'ncnn.tensor_from_images' (table expected, got no value)", ncnn.mat_from_images) says("bad argument #1 to 'ncnn.proto_masks' (ncnn.mat expected, got no value)", ncnn.proto_masks) says("bad argument #1 to 'ncnn.project_masks' (ncnn.mat expected, got no value)", ncnn.project_masks)
  local found = ncnn.decode_yolo(ncnn.mat('float32', { 6, 8 }, { 20, 21, 44, 5, 9, 9, 9, 9, 20, 21, 40, 5, 9, 9, 9, 9, 16, 16, 10, 2, 2, 2, 2, 2, 16, 16, 20, 2, 2, 2, 2, 2, 0.9, 0.8, 0.1, 0, 0, 0, 0, 0, 0, 0, 0.7, 0, 0, 0, 0, 0 }), { confidence = 0.25, iou = 0.45 })
  eq(#found, 2) eq(found[2].x1, 39.0) eq(found[2].y2, 50.0) eq(found[2].width, 10.0) eq(found[2].height, 20.0) local none = ncnn.project_masks(ncnn.mat('float32', { 1, 2, 2 }, { -5, -5, -5, -5 }), ncnn.mat('float32', { 1, 1 }, { 1 }), ncnn.mat('float32', { 1, 4 }, { 0, 0, 4, 4 }), 4, 4, { threshold = 0 })[1] eq(none.pixel_count, 0) eq(none.bounds, nil)
end
