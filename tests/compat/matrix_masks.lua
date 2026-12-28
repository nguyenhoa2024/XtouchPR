-- Masks and typed matrices of ncnn, onnxruntime and coreml: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
nc = require 'ncnn'
function rows(m) if type(m) ~= 'userdata' and not (type(m) == 'table' and m.shape) then return m end return { tostring(m), m:shape(), m:to_table() } end
function mask(w, h, s) local b = {} for c in s:gmatch '.' do b[#b + 1] = tonumber(c) end return { width = w, height = h, bits = b } end
ort = require 'onnxruntime'
cm = coreml
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
nc.mask_iou({ mask(2, 2, '1100') }, { mask(2, 2, '1100') }) => ERR "[string \"return nc.mask_iou({ mask(2, 2, '1100') }, { ...\"]:1: bad argument #-1 to 'mask_iou' (number expected, got nil)"
rows(nc.rotated_nms(nc.mat('float32', { 3, 5 }, { 10, 10, 4, 4, 0, 10, 10, 4, 4, 0, 50, 50, 4, 4, 0.5 }), nc.mat('float32', { 3 }, { 0.9, 0.8, 0.7 }), 0.5)) => ERR "[string \"return rows(nc.rotated_nms(nc.mat('float32', ...\"]:1: bad argument #3 to 'rotated_nms' (table expected, got number)"
rows(nc.rotated_nms(nc.mat('float32', { 3, 5 }, { 10, 10, 4, 4, 0, 10, 10, 4, 4, 0, 50, 50, 4, 4, 0.5 }), nc.mat('float32', { 3 }, { 0.9, 0.8, 0.7 }), { iou_threshold = 0.5 })) => {1="ncnn.mat{int32,1D}", 2={1=2}, 3={1=f:1.0, 2=f:3.0}}
rows(nc.rotated_nms(nc.mat('float32', { 3, 5 }, { 10, 10, 4, 4, 0, 10, 10, 4, 4, 0, 50, 50, 4, 4, 0.5 }), nc.mat('float32', { 3 }, { 0.9, 0.8, 0.7 }))) => {1="ncnn.mat{int32,1D}", 2={1=2}, 3={1=f:1.0, 2=f:3.0}}
rows(nc.reshape_keypoints(nc.mat('float32', { 1, 6 }, { 1, 2, 3, 4, 5, 6 }), 2)) => {1="ncnn.mat{float32,3D}", 2={1=1, 2=2, 3=3}, 3={1=f:1.0, 2=f:2.0, 3=f:3.0, 4=f:4.0, 5=f:5.0, 6=f:6.0}}
rows(nc.reshape_keypoints(nc.mat('float32', { 1, 6 }, { 1, 2, 3, 4, 5, 6 }), 2, 3)) => {1="ncnn.mat{float32,3D}", 2={1=1, 2=2, 3=3}, 3={1=f:1.0, 2=f:2.0, 3=f:3.0, 4=f:4.0, 5=f:5.0, 6=f:6.0}}
rows(nc.reshape_keypoints(nc.mat('float32', { 1, 6 }, { 1, 2, 3, 4, 5, 6 }), 4)) => nil
rows(nc.matmul(nc.mat('float32', { 2, 2 }, { 1, 2, 3, 4 }), nc.mat('float32', { 2, 1 }, { 1, 10 }))) => {1="ncnn.mat{float32,2D}", 2={1=2, 2=1}, 3={1=f:21.0, 2=f:43.0}}
nc.mask_iou(mask(2, 2, '1100'), mask(2, 2, '1000')) => f:1.0
nc.mask_iou(mask(2, 2, '0000'), mask(2, 2, '0000')) => f:1.0
(nc.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11'))) => nil
(nc.mask_iou({ width = 2, height = 2 }, mask(2, 2, '1100'))) => f:0.0
(nc.mask_iou({ width = 2, bits = {} }, mask(2, 2, '1100'))) => ERR "[string \"return (nc.mask_iou({ width = 2, bits = {} },...\"]:1: bad argument #-1 to 'mask_iou' (number expected, got nil)"
(nc.mask_iou({ width = 2, height = 2, bits = '1100' }, mask(2, 2, '1100'))) => ERR "[string \"return (nc.mask_iou({ width = 2, height = 2, ...\"]:1: bad argument #-1 to 'mask_iou' (table expected, got string)"
(nc.mask_iou({ width = 2, height = 2, bits = { 1 } }, mask(2, 2, '1100'))) => f:0.25
(nc.mask_iou({ width = '2', height = 2, bits = { 1, 1, 0, 0 } }, mask(2, 2, '1100'))) => f:1.0
(nc.mask_iou({ width = 2, height = 2, bits = { 1, 'x', 0, 0 } }, mask(2, 2, '1100'))) => f:1.0
nc.mask_iou({ width = 2, height = 2, bits = { true, false, 0.5, 7 } }, mask(2, 2, '1100')) => f:0.75
nc.mat('int32', { 2 }, { 1, 2 }):to_table(), nc.mat('uint8', { 2 }, { 1, 2 }):to_table(), nc.mat('int64', { 2 }, { 1, 2 }):to_table() => {1=f:1.0, 2=f:2.0} , {1=f:1.0, 2=f:2.0} , {1=f:1.0, 2=f:2.0}
nc.mat('int32', { 2 }, { 1, 2 }):get(1), nc.mat('uint8', { 2 }, { 1, 2 }):get(1), nc.mat('int64', { 2 }, { 1, 2 }):get(2) => f:1.0 , f:1.0 , f:2.0
nc.mat('int32', { 2 }, { 1, 2 }):max(), nc.mat('int32', { 2 }, { 1, 2 }):argmax() => ncnn.mat{float32,1D} , 2
ort.mask_iou(mask(2, 2, '1100'), mask(2, 2, '1000')) => f:1.0
(ort.mask_iou({ width = 2, height = 2 }, mask(2, 2, '1100'))) => f:0.0
(ort.mask_iou({ width = 2, height = 2, bits = '1100' }, mask(2, 2, '1100'))) => ERR "[string \"return (ort.mask_iou({ width = 2, height = 2,...\"]:1: bad argument #-1 to 'mask_iou' (table expected, got string)"
(ort.mask_iou({ width = 2, height = 2, bits = { 1 } }, mask(2, 2, '1100'))) => f:0.25
(ort.mask_iou({}, mask(2, 2, '1100'))) => ERR "[string \"return (ort.mask_iou({}, mask(2, 2, '1100')))...\"]:1: bad argument #-1 to 'mask_iou' (number expected, got nil)"
ort.tensor('int32', { 2 }, { 1, 2 }):to_table(), ort.tensor('uint8', { 2 }, { 1, 2 }):to_table() => {1=1, 2=2} , {1=1, 2=2}
rows(ort.matmul(ort.tensor('float32', { 2, 2 }, { 1, 2, 3, 4 }), ort.tensor('float32', { 2, 1 }, { 1, 10 }))) => {1="onnxruntime.tensor(float32, shape=[2, 1])", 2={1=2, 2=1}, 3={1=f:21.0, 2=f:43.0}}
nc.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11')) => nil , "mask sizes must match when compare_size is not provided"
ort.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11')) => nil , "mask sizes must match when compare_size is not provided"
nc.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11'), true) => ERR "[string \"return nc.mask_iou(mask(2, 2, '1100'), mask(1...\"]:1: bad argument #3 to 'mask_iou' (table expected, got boolean)"
nc.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11'), { 2, 2 }) => nil , "mask sizes must match when compare_size is not provided"
nc.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11'), { width = 2, height = 2 }) => f:1.0
nc.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11'), 2) => ERR "[string \"return nc.mask_iou(mask(2, 2, '1100'), mask(1...\"]:1: bad argument #3 to 'mask_iou' (table expected, got number)"
nc.mask_to_polygon({ width = 2, height = 2 }) => {}
(nc.mask_to_polygon({ width = 2, height = 2, bits = '1111' })) => ERR "[string \"return (nc.mask_to_polygon({ width = 2, heigh...\"]:1: bad argument #-1 to 'mask_to_polygon' (table expected, got string)"
(ort.mask_to_polygon({ width = 2, height = 2, bits = '1111' })) => ERR "[string \"return (ort.mask_to_polygon({ width = 2, heig...\"]:1: bad argument #-1 to 'mask_to_polygon' (table expected, got string)"
nc.resize_masks({ width = 2, height = 2 }, 3, 3) => {}
(nc.resize_masks({ width = 2, height = 2, bits = 5 }, 3, 3)) => {}
(nc.crop_masks_by_boxes({ { width = 2, height = 2, bits = 'x' } }, nc.mat('float32', { 1, 4 }, { 0, 0, 1, 1 }))) => ERR "[string \"return (nc.crop_masks_by_boxes({ { width = 2,...\"]:1: bad argument #-1 to 'crop_masks_by_boxes' (table expected, got string)"
nc.mat('int32', { 2 }, { 1, 2 }):to('float32'):to('int32'):to_table() => {1=f:1.0, 2=f:2.0}
nc.mat('int32', { 3 }, { 1, 2, 3 }):slice(1, 2, 3):to_table() => {1=f:2.0, 2=f:3.0}
nc.mat('uint8', { 2 }, { 1, 2 }):sum() => ncnn.mat{float32,1D}
nc.mat('int32', { 2 }, { 1, 2 }):topk(1) => {indices=ncnn.mat{int64,1D}, values=ncnn.mat{int32,1D}}
nc.mat('int32', { 2, 2 }, { 1, 2, 3, 4 }):get(2, 1) => f:3.0
nc.mat('int64', { 1 }, { 9007199254740993 }):get(1), nc.mat('int64', { 1 }, { 9007199254740993 }):to_table() => f:9.007199254741e+15 , {1=f:9.007199254741e+15}
#nc.resize_masks(mask(2, 2, '1100'), 3, 3), #nc.resize_masks({ mask(2, 2, '1100') }, 3, 3) => 0 , 1
#ort.resize_masks(mask(2, 2, '1100'), 3, 3), #ort.resize_masks({ mask(2, 2, '1100') }, 3, 3) => 0 , 1
nc.crop_masks_by_boxes(mask(2, 2, '1100'), nc.mat('float32', { 1, 4 }, { 0, 0, 1, 1 })) => nil , "masks and boxes count must match"
nc.crop_masks_by_boxes({ mask(2, 2, '1100') }, nc.mat('float32', { 1, 4 }, { 0, 0, 1, 1 })) => {1={bits={1=1}, bounds={1=0, 2=0, 3=1, 4=1}, height=2, pixel_count=1, width=2}}
ort.crop_masks_by_boxes({ { width = 2, height = 2 } }, ort.tensor('float32', { 1, 4 }, { 0, 0, 1, 1 })) => {1={bits={}, height=2, pixel_count=0, width=2}}
nc.resize_masks({ { width = 2, height = 2 } }, 3, 3) => {1={bits={}, height=3, pixel_count=0, width=3}}
(nc.resize_masks({ { width = 2, height = 2, bits = 'x' } }, 3, 3)) => ERR "[string \"return (nc.resize_masks({ { width = 2, height...\"]:1: bad argument #-1 to 'resize_masks' (table expected, got string)"
nc.mask_to_polygon({ { width = 2, height = 2 } }) => ERR "[string \"return nc.mask_to_polygon({ { width = 2, heig...\"]:1: bad argument #-1 to 'mask_to_polygon' (number expected, got nil)"
nc.mask_to_polygon({ mask(2, 2, '1111') }) => ERR "[string \"return nc.mask_to_polygon({ mask(2, 2, '1111'...\"]:1: bad argument #-1 to 'mask_to_polygon' (number expected, got nil)"
nc.mask_iou({ width = 0, height = 2, bits = {} }, { width = 0, height = 2, bits = {} }) => nil , "mask width and height must be positive"
nc.mask_to_polygon({ width = -1, height = 2, bits = {} }) => nil , "mask width and height must be positive"
nc.resize_masks({ { width = 0, height = 2, bits = {} } }, 3, 3) => nil , "mask width and height must be positive"
#cm.resize_masks(mask(2, 2, '1100'), 3, 3), #cm.resize_masks({ mask(2, 2, '1100') }, 3, 3) => 0 , 1
cm.mask_iou(mask(2, 2, '1100'), mask(1, 2, '11')) => ERR "[string \"return cm.mask_iou(mask(2, 2, '1100'), mask(1...\"]:1: bad argument #3 to 'mask_iou' (mask sizes must match when compare_size is not provided)"
cm.mask_iou({ width = 2, height = 2 }, mask(2, 2, '1100')) => f:0.0
(cm.mask_iou({ width = 2, height = 2, bits = 'x' }, mask(2, 2, '1100'))) => ERR "[string \"return (cm.mask_iou({ width = 2, height = 2, ...\"]:1: bad argument #-1 to 'mask_iou' (table expected, got string)"
cm.mask_iou({ width = 0, height = 2, bits = {} }, { width = 0, height = 2, bits = {} }) => nil , "mask width and height must be positive"
cm.mask_to_polygon({ width = 2, height = 2 }) => {}
cm.mask_to_polygon({ width = -1, height = 2, bits = {} }) => nil , "mask width and height must be positive"
cm.resize_masks({ { width = 0, height = 2, bits = {} } }, 3, 3) => nil , "mask width and height must be positive"
(cm.resize_masks({ { width = 2, height = 2, bits = 'x' } }, 3, 3)) => ERR "[string \"return (cm.resize_masks({ { width = 2, height...\"]:1: bad argument #-1 to 'resize_masks' (table expected, got string)"
cm.resize_masks({ { width = 2, height = 2 } }, 3, 3) => {1={bits={}, height=3, pixel_count=0, width=3}}
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
