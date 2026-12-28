-- require('ncnn'), 'ssl.clientparams'. Names, argument errors and answers as the original 1.3.8-20261225 gave them on the phone (25/26 Dec 2026), docs/ORIGINAL-20261225.md.
-- The matrices and the helpers compute with the engine's own tensors (those of onnxruntime); nets and extractors are ncnn 20260526 itself (third_party/ncnn, natives in image_ncnn.c).
-- A program built without that library (the PC tests) answers nil and the reason. yolo_ncnn and paddleocr_ncnn: image_yolo_backends.lua.
-- E = { object = function(metatable) -> userdata, is = image test, N = natives of image_ncnn.c, guard = tl_safe of iOS/TensorCore.h }
local E = ...
local MODULES = {}
local VERSION, NO_RUNTIME = '1.0.20260526', 'ncnn runtime is not built into this program'
local ort_lib local function ort() ort_lib = ort_lib or require 'onnxruntime' return ort_lib end
local function got(v, none) if v == nil and none then return 'no value' end local t = type(v) if t == 'userdata' then local mt = getmetatable(v) local n = type(mt) == 'table' and rawget(mt, '__name') if n == 'onnxruntime_tensor' then return 'onnxruntime.tensor' end if type(n) == 'string' then return n end end return t end
-- Wrong arguments: tl_report puts the words into what luaL_argerror says, with the name and the place of the call, as the original's functions do ('concat' and a line when called by name, 'ncnn.concat' through pcall).
local function bad(i, _, words) error('\1' .. i .. ':' .. words, 0) end
local function exists(path) local f = type(path) == 'string' and io.open(path, 'rb') if f then f:close() return true end return false end

-- ---------- ncnn.mat: an object around one tensor ----------
local inner = setmetatable({}, { __mode = 'k' })                 -- mat -> tensor, false once released
local Mat, MAT = {}, { __name = 'ncnn.mat' } MAT.__index = Mat
local TYPES = { float32 = 'float32', float = 'float32', double = 'double', float64 = 'double', uint8 = 'uint8', int32 = 'int32', int64 = 'int64' }
local function is_mat(v) return inner[v] ~= nil end
local function is_tensor(v) return type(v) == 'userdata' and got(v) == 'onnxruntime.tensor' end
local function wrap(t) local m = E.object(MAT) inner[m] = t return m end
MAT.__gc = function(m) inner[m] = false end                   -- only this handle: other mats may share the tensor
MAT.__tostring = function(m) local t = inner[m] if not t then return 'ncnn.mat{destroyed}' end return ('ncnn.mat{%s,%dD}'):format(t:type(), #t:shape()) end
-- What a call gave: tensors become matrices, also inside one table (topk, sort, lists of results).
local function out(v) if is_tensor(v) then return wrap(v) end if type(v) == 'table' and getmetatable(v) == nil then local o = {} for k, x in pairs(v) do o[k] = is_tensor(x) and wrap(x) or x end return o end return v end
-- What the original says about shapes keeps the word tensor; boxes of clip_boxes and scale_boxes are "boxes" (asked 28 Dec 2026).
local function words(e) e = tostring(e) local box = e:match('^(%l+_boxes) expects tensor shape %[N, 4%]$') if box == 'clip_boxes' or box == 'scale_boxes' then return box .. ' expects boxes shape [N, 4]' end
  if e:find(' expects tensor shape [', 1, true) or e:find('^%l+_count is required when tensor width ') then return e end if e == 'rotated boxes tensor must have shape [5] or [N, 5]' then return 'rotated boxes must have shape [5] or [N, 5]' end if e == 'boxes must have shape [N, 4]' then return 'nms expects boxes shape [N, 4]' elseif e == 'boxes must have shape [N, 5]' then return 'rotated boxes must have shape [5] or [N, 5]' end
  return (e:gsub('onnxruntime%.tensor', 'ncnn.mat'):gsub('onnxruntime_tensor', 'ncnn.mat'):gsub('onnxruntime%.', 'ncnn.'):gsub('tensor', 'mat')) end
local function self_of(m) local t = inner[m] if t == nil then bad(1, '?', 'ncnn.mat expected, got ' .. got(m, true)) end if not t then bad(1, '?', 'ncnn.mat has been destroyed') end return t end
-- (results of a pcall) -> the same for the script; an error keeps its words with the names of this module
local function again(e) e = tostring(e) local i, w = e:match("^bad argument #(%-?%d+) to '[^']*' %((.*)%)$") error('\1' .. (i or 0) .. ':' .. words(w or e), 0) end
local function answer(ok, ...) if not ok then again((...)) end local r = table.pack(...) for i = 1, r.n do r[i] = out(r[i]) end if r[1] == nil and type(r[2]) == 'string' then r[2] = words(r[2]) end return table.unpack(r, 1, r.n) end
local function plain(v, i, name) if is_mat(v) then local t = inner[v] if not t then bad(i, name, 'ncnn.mat has been destroyed') end return t end if is_tensor(v) then bad(i, name, 'ncnn.mat expected, got onnxruntime.tensor') end
  if type(v) == 'table' and getmetatable(v) == nil then local o = {} for k, x in pairs(v) do if is_mat(x) then o[k] = inner[x] or bad(i, name, 'ncnn.mat has been destroyed') else o[k] = x end end return o end return v end
local function forward(name) return function(m, ...) local t = self_of(m) local a = table.pack(...) for i = 1, a.n do a[i] = plain(a[i], i + 1, '?') end return answer(pcall(t[name], t, table.unpack(a, 1, a.n))) end end
for _, name in ipairs { 'add', 'argmax', 'bytes', 'clamp', 'clone', 'copy_from_bytes', 'div', 'dot', 'exp', 'fill', 'flatten', 'gather', 'matmul', 'mul', 'normalize', 'rank', 'reshape', 'select', 'set', 'shape', 'sigmoid', 'size', 'slice', 'softmax', 'sort', 'squeeze', 'sub', 'topk', 'transpose', 'type', 'unsqueeze', 'to_table' } do Mat[name] = forward(name) end
-- With a number the result keeps the type of the matrix (the tensors make it double).
for _, name in ipairs { 'add', 'sub', 'mul', 'div' } do Mat[name] = function(m, v) local t = self_of(m) if is_mat(v) then v = inner[v] or bad(2, '?', 'ncnn.mat has been destroyed') elseif type(v) ~= 'number' then bad(2, '?', 'number expected, got ' .. got(v, true)) end
  local ok, r, e = pcall(t[name], t, v) if not ok then again(r) end if not r then return nil, words(e) end if type(v) == 'number' and r:type() ~= t:type() then r = r:to(t:type()) end return wrap(r) end end
function Mat.transpose(m, order) local t = self_of(m) if order == nil then order = {} local n = #t:shape() for i = 1, n do order[i] = n + 1 - i end end return answer(pcall(t.transpose, t, order)) end      -- no order: the axes turned round
local set = Mat.set
function Mat.set(m, ...) local n = #self_of(m):shape() local v = select(n + 1, ...) if type(v) ~= 'number' then bad(n + 2, '?', 'number expected, got ' .. got(v, true)) end return set(m, ...) end      -- (one place for each axis, value)
function Mat.dims(m) return #self_of(m):shape() end
function Mat.is_released(m) if inner[m] == nil then bad(1, '?', 'ncnn.mat expected, got ' .. got(m, true)) end return not inner[m] end
function Mat.release(m) if inner[m] == nil then bad(1, '?', 'ncnn.mat expected, got ' .. got(m, true)) end inner[m] = false return true end
function Mat.get(m, ...) local t = self_of(m) local n = select('#', ...) for i = 1, n do if math.type((select(i, ...))) ~= 'integer' then return nil, 'indices must be integers' end end if n ~= #t:shape() then return nil, 'indices must be integers' end local v, e = answer(pcall(t.get, t, ...)) if v == nil then return nil, e end return v + 0.0 end      -- numbers come out as floats, whatever the type of the matrix
function Mat.to_table(m) local t, e = answer(pcall(self_of(m).to_table, self_of(m))) if type(t) == 'table' then for i, v in ipairs(t) do t[i] = v + 0.0 end return t end return t, e end
function Mat.to(m, ty) local t = self_of(m) if type(ty) ~= 'string' then bad(2, '?', 'string expected, got ' .. got(ty, true)) end if not TYPES[ty] then return nil, 'unsupported mat type' end return answer(pcall(t.to, t, TYPES[ty])) end
-- The whole matrix: one value in a matrix of its own. Along an axis: as the tensors do.
for _, name in ipairs { 'sum', 'mean', 'max', 'min' } do Mat[name] = function(m, axis) local t = self_of(m) local ok, v, e = pcall(t[name], t, axis) if not ok then again(v) end if type(v) == 'number' then return wrap(ort().tensor('float32', { 1 }, { v })) end if v == nil then return nil, words(e) end return wrap(v) end end

-- ---------- module ----------
local M = {} MODULES.ncnn = M
function M.version() return VERSION end
function M.has_vulkan() return false end
function M.gpu_count() return 0 end
function M.mat(ty, shape, values)
  if type(ty) == 'number' then ty = tostring(ty) end if type(ty) ~= 'string' then bad(1, 'ncnn.mat', 'string expected, got ' .. got(ty, true)) end if not TYPES[ty] then return nil, 'unsupported mat type' end if type(shape) ~= 'table' then return nil, 'shape must be a table' end
  if not TYPES[ty] or #shape < 1 or #shape > 4 then return nil end local n = 1 for _, d in ipairs(shape) do if math.type(d) ~= 'integer' or d < 0 then return nil end n = n * d end
  if values ~= nil then if type(values) ~= 'table' then return nil, 'values must be a table' end if #values ~= n then return nil, ('values length mismatch, expected %d, got %d'):format(n, #values) end end
  local t, e = ort().tensor(TYPES[ty], shape, values) if not t then return nil, words(e) end return wrap(t)
end
function M.mat_from_bytes(ty, shape, bytes)
  if type(ty) == 'number' then ty = tostring(ty) end
  if type(ty) ~= 'string' then bad(1, 'ncnn.mat_from_bytes', 'string expected, got ' .. got(ty, true)) end if not TYPES[ty] then return nil, 'unsupported mat type' end
  local ok, t, e = pcall(ort().tensor_from_bytes, TYPES[ty], shape, bytes) if not ok then again(t) end if not t then return nil, words(e) end return wrap(t)
end
-- One picture -> channels, height, width (no leading 1) and what was done to it.
local META = { 'dst_height', 'dst_width', 'letterbox_mode', 'offset_x', 'offset_y', 'pad_bottom', 'pad_left', 'pad_right', 'pad_top', 'ratio', 'resize_mode', 'resized_height', 'resized_width', 'scale_x', 'scale_y', 'src_height', 'src_width' }
local function tell(meta, layout, asked) if type(meta) ~= 'table' then return meta end local o = { layout = layout } for _, k in ipairs(META) do o[k] = meta[k] end
  if o.letterbox_mode == nil then o.letterbox_mode = type(asked) == 'table' and asked.letterbox_mode or (o.resize_mode ~= 'letterbox' and o.resize_mode) or 'center' end return o end      -- seen: 'stretch' with a stretched picture, 'center' with a letterbox
function M.mat_from_image(im, o)
  if not E.is(im) then bad(1, 'ncnn.mat_from_image', 'expected image_object') end if type(o) ~= 'table' then return nil, 'options must be a table' end
  for _, k in ipairs { 'width', 'height' } do if not math.tointeger(tonumber(o[k])) then return nil, ('field `%s` must be an integer'):format(k) end end      -- both have to be given
  local given = {} for k, v in pairs(o) do given[k] = v end given.layout = 'nchw' local ok, t, meta = pcall(ort().tensor_from_image, im, given) if not ok then again(t) end if not t then return nil, words(meta) end
  return wrap(t:squeeze(1)), tell(meta, 'chw', o)
end
-- Helpers the tensors already have under the same name; matrices go in and come out. Each was asked of the original with one small matrix on 26 Dec 2026: only the differences below are ncnn's own.
local function sides(list) if type(list) == 'table' then for _, d in ipairs(list) do local b = type(d) == 'table' and d.box if b then d.x1, d.y1, d.x2, d.y2, d.width, d.height = b[1], b[2], b[3], b[4], b[3] - b[1], b[4] - b[2] end end end return list end
local function only(r, e) if r == nil then return nil, e end return r end
local function helper(name, from) return function(...) local a = table.pack(...) for i = 1, a.n do a[i] = plain(a[i], i, 'ncnn.' .. name) end return answer(pcall(ort()[from or name], table.unpack(a, 1, a.n))) end end
for _, name in ipairs { 'box_points', 'clamp', 'clip_boxes', 'clip_keypoints', 'crop_masks_by_boxes', 'ctc_greedy_decode', 'db_postprocess', 'decode_dense_detection', 'decode_matrix_candidates', 'decode_yolo', 'decode_yolo_obb', 'exp', 'mask_iou', 'mask_to_polygon', 'matmul',
  'obb_records_from_rows', 'points_to_records', 'project_masks', 'proto_masks', 'records_from_boxes', 'reshape_keypoints', 'resize_masks', 'rotated_nms', 'scale_boxes', 'scale_keypoints', 'scale_points', 'sigmoid', 'threshold_masks', 'xywh_to_xyxy', 'xyxy_to_xywh' } do M[name] = helper(name) end
do local boxes, candidates, yolo, suppress = M.box_points, M.decode_matrix_candidates, M.decode_yolo, M.rotated_nms
  local scale = M.scale_boxes function M.scale_boxes(b, o, ...) if o == nil or type(o) == 'string' then o = {} end return scale(b, o, ...) end      -- here the options may be missing
  function M.box_points(b, ...) if not is_mat(b) then bad(1, 'ncnn.box_points', 'ncnn.mat expected, got ' .. got(b, true)) end return boxes(b, ...) end
  function M.decode_matrix_candidates(...) local r, e = candidates(...) if type(r) == 'table' and is_mat(r.selected_rows) then r.column_count = r.selected_rows:shape()[2] end return only(r, e) end
  function M.decode_yolo(...) local r, e = yolo(...) return only(sides(r), e) end
  function M.rotated_nms(...) if not is_mat((...)) then bad(1, 'ncnn.rotated_nms', 'ncnn.mat expected, got ' .. got((...), true)) end if not is_mat((select(2, ...))) then bad(2, 'ncnn.rotated_nms', 'ncnn.mat expected, got ' .. got((select(2, ...)), true)) end local r, e = suppress(...) if is_mat(r) then r = r:to('int32') end return only(r, e) end
end
for name, from in pairs { mat_from_images = 'tensor_from_images', mat_from_quad = 'tensor_from_quad', mat_from_quads = 'tensor_from_quads' } do M[name] = helper(name, from) end
do local images, quad, quads = M.mat_from_images, M.mat_from_quad, M.mat_from_quads                      -- a list of pictures keeps its first axis, one quad has none
  function M.mat_from_images(list, o) if type(list) ~= 'table' then bad(1, 'ncnn.tensor_from_images', 'table expected, got ' .. got(list, true)) end local t, metas = images(list, o) if t and type(metas) == 'table' then for i, m in ipairs(metas) do metas[i] = tell(m, 'chw', o) end end return t, metas end
  function M.mat_from_quads(im, ...) if im == nil then bad(1, 'ncnn.mat_from_quads', 'expected image_object') end return quads(im, ...) end
  function M.mat_from_quad(...) if (...) == nil then bad(1, 'ncnn.mat_from_quad', 'expected image_object') end local t, e = quad(...) if t and #t:shape() == 4 then t = t:squeeze(1) end return only(t, e) end
end
local function listed(name, list, axis) if type(list) ~= 'table' then bad(1, name, 'table expected, got ' .. got(list, true)) end if type(axis) ~= 'number' then bad(2, name, 'number expected, got ' .. got(axis, true)) end if axis < 1 then return nil end
  local l = {} for i, v in ipairs(list) do if not is_mat(v) then bad(1, name, 'ncnn.mat expected, got ' .. got(v)) end l[i] = inner[v] or bad(1, name, 'ncnn.mat has been destroyed') end return l end
function M.concat(list, axis) local l = listed('concat', list, axis) if not l then return nil end return answer(pcall(ort().concat, l, axis)) end
function M.stack(list, axis) local l = listed('stack', list, axis) if not l then return nil end return answer(pcall(ort().stack, l, axis)) end
function M.where(c, x, y) local a = { c, x, y } for i = 1, 3 do if not is_mat(a[i]) then bad(i, 'where', 'ncnn.mat expected, got ' .. got(a[i], true)) end a[i] = inner[a[i]] or bad(i, 'where', 'ncnn.mat has been destroyed') end return answer(pcall(ort().where, a[1], a[2], a[3])) end
function M.nms(boxes, scores, o)                                 -- -> places that stay, counted from 1, int32
  if not is_mat(boxes) then bad(1, 'ncnn.nms', 'ncnn.mat expected, got ' .. got(boxes, true)) end if not is_mat(scores) then bad(2, 'ncnn.nms', 'ncnn.mat expected, got ' .. got(scores, true)) end if o == nil then o = {} elseif type(o) ~= 'table' then bad(3, 'nms', 'table expected, got ' .. got(o, true)) end
  local ok, r, e = pcall(ort().nms, inner[boxes] or bad(1, 'ncnn.nms', 'ncnn.mat has been destroyed'), inner[scores] or bad(2, 'ncnn.nms', 'ncnn.mat has been destroyed'), o) if not ok then again(r) end if not r then return nil, words(e) end return wrap(r:to('int32'))
end
M.tensor, M.tensor_from_bytes, M.tensor_from_image, M.tensor_from_images, M.tensor_from_quad, M.tensor_from_quads = M.mat, M.mat_from_bytes, M.mat_from_image, M.mat_from_images, M.mat_from_quad, M.mat_from_quads

-- ---------- decoder ----------
local Decoder, DECODER, decoders = {}, { __name = 'ncnn.decoder' }, setmetatable({}, { __mode = 'k' }) DECODER.__index = Decoder
DECODER.__tostring = function(d) local r = decoders[d] return r and ('ncnn.decoder{%s}'):format(r:task()) or 'ncnn.decoder{released}' end
local function decoder_of(d) local r = decoders[d] if r == nil then bad(1, '?', 'ncnn.decoder expected, got ' .. got(d, true)) end if not r then bad(1, '?', 'ncnn.decoder has been released') end return r end
DECODER.__gc = function(d) if decoders[d] then decoders[d] = false end end
function Decoder.task(d) return decoder_of(d):task() end
function Decoder.schema(d) return decoder_of(d):schema() end
function Decoder.decode(d, m, o) local r = decoder_of(d) if not is_mat(m) then bad(2, '?', 'ncnn.mat expected, got ' .. got(m, true)) end local list, e = answer(pcall(r.decode, r, inner[m] or bad(2, '?', 'ncnn.mat has been destroyed'), o)) return only(sides(list), e) end
function Decoder.is_released(d) if decoders[d] == nil then bad(1, '?', 'ncnn.decoder expected, got ' .. got(d, true)) end return not decoders[d] end
function Decoder.release(d) if decoders[d] == nil then bad(1, '?', 'ncnn.decoder expected, got ' .. got(d, true)) end decoders[d] = false return true end
function M.create_decoder(schema) if schema ~= nil and type(schema) ~= 'table' then return nil end local ok, r, e = pcall(ort().create_decoder, schema) if not ok then again(r) end if not r then return nil, words(e) end local d = E.object(DECODER) decoders[d] = r return d end

-- ---------- net and extractor: ncnn itself (iOS/NcnnBridge.h through E.N) ----------
-- Asked of the original on 26 Dec 2026: the messages of ncnn.net, run (both tables are needed), input and extract (each its own words), 'ncnn.net{open}' / '{closed}', 'ncnn.extractor{open}' / '{closed}', release/close -> true,
-- is_released/is_closed, 'ncnn.net has active extractors'. Blob numbers are ncnn's own, from 0, on both. A `double` matrix gives nan there; here every matrix is made float32 first. UNVERIFIED: the words of a call after closing, the options.
-- input_names and output_names are ours: the original's net has close, create_extractor, is_closed, is_released, release and run only.
local N = E.N
local nets, passes = setmetatable({}, { __mode = 'k' }), setmetatable({}, { __mode = 'k' })      -- object -> native handle, false once closed
local Net, NET, Pass, PASS = {}, { __name = 'ncnn.net' }, {}, { __name = 'ncnn.extractor' } NET.__index, PASS.__index = Net, Pass
NET.__tostring = function(n) return nets[n] and 'ncnn.net{open}' or 'ncnn.net{closed}' end
PASS.__tostring = function(x) return passes[x] and 'ncnn.extractor{open}' or 'ncnn.extractor{closed}' end
local function net_of(n) local h = nets[n] if h == nil then bad(1, '?', 'ncnn.net expected, got ' .. got(n, true)) end if not h then bad(1, '?', 'ncnn.net has been closed') end return h end
local function pass_of(x) local h = passes[x] if h == nil then bad(1, '?', 'ncnn.extractor expected, got ' .. got(x, true)) end if not h then bad(1, '?', 'ncnn.extractor has been released') end return h end
-- (extractor handle, blob, mat) -> true | nil; (extractor handle, blob) -> mat | nil
local function feed(h, blob, m) local t = inner[m] if t:type() ~= 'float32' then t = t:to('float32') end return N.input(h, blob, t:bytes(), t:shape()) == 0 or nil end
local function fetch(h, blob) local bytes, shape = N.extract(h, blob) if not bytes then return nil end local t = ort().tensor_from_bytes('float32', shape, bytes) return t and wrap(t) or nil end
local function blob_arg(v, i) if type(v) ~= 'string' and math.type(v) ~= 'integer' then bad(i, '?', 'expected blob name or index') end return v end
function Pass.input(x, blob, m) local h = pass_of(x) blob_arg(blob, 2) if not is_mat(m) then bad(3, '?', 'ncnn.mat expected, got ' .. got(m, true)) end if not inner[m] then bad(3, '?', 'ncnn.mat has been destroyed') end if feed(h, blob, m) then return true end return nil, 'ncnn extractor input failed' end
function Pass.extract(x, blob) local h = pass_of(x) blob_arg(blob, 2) local m = fetch(h, blob) if m then return m end return nil, 'ncnn extractor extract failed' end
function Pass.is_released(x) if passes[x] == nil then bad(1, '?', 'ncnn.extractor expected, got ' .. got(x, true)) end return not passes[x] end
function Pass.release(x) local h = passes[x] if h == nil then bad(1, '?', 'ncnn.extractor expected, got ' .. got(x, true)) end if h then N.extractor_close(h) passes[x] = false end return true end
Pass.close, Pass.is_closed = Pass.release, Pass.is_released
function Net.create_extractor(n, o) local h = net_of(n) local p = N.extractor(h, type(o) == 'table' and o or nil) if not p then return nil, 'failed to create ncnn extractor' end local x = E.object(PASS) passes[x] = p return x end
function Net.input_names(n) return N.names(net_of(n), false) end
function Net.output_names(n) return N.names(net_of(n), true) end
function Net.run(n, inputs, outputs, o)
  local h = net_of(n) if type(inputs) ~= 'table' then bad(2, '?', 'table expected, got ' .. got(inputs, true)) end if type(outputs) ~= 'table' then bad(3, '?', 'table expected, got ' .. got(outputs, true)) end
  for _, m in pairs(inputs) do if not is_mat(m) then return nil, 'ncnn input failed' end if not inner[m] then bad(2, '?', 'ncnn.mat has been destroyed') end end
  local p = N.extractor(h, type(o) == 'table' and o or nil) if not p then return nil, 'failed to create ncnn extractor' end
  local r, why = {}, nil
  for blob, m in pairs(inputs) do if (type(blob) ~= 'string' and math.type(blob) ~= 'integer') or not feed(p, blob, m) then why = 'ncnn input failed' break end end
  if not why then for i, blob in ipairs(outputs) do local m = (type(blob) == 'string' or math.type(blob) == 'integer') and fetch(p, blob) if not m then why = 'ncnn extract failed' break end r[i] = m if type(blob) == 'string' then r[blob] = m end end end
  N.extractor_close(p) if why then return nil, why end return r
end
function Net.is_closed(n) if nets[n] == nil then bad(1, '?', 'ncnn.net expected, got ' .. got(n, true)) end return not nets[n] end
function Net.close(n) local h = nets[n] if h == nil then bad(1, '?', 'ncnn.net expected, got ' .. got(n, true)) end if h then if not N.close(h) then return nil, 'ncnn.net has active extractors' end nets[n] = false end return true end
Net.release, Net.is_released = Net.close, Net.is_closed
NET.__gc, PASS.__gc = function(n) if nets[n] then Net.close(n) end end, function(x) if passes[x] then Pass.release(x) end end
function M.net(o)
  if type(o) ~= 'table' then bad(1, 'ncnn.net', 'table expected, got ' .. got(o, true)) end local param, model = o.param_path, o.model_path if param == nil or model == nil then return nil, 'param_path and model_path are required' end
  -- threads, light_mode, use_vulkan_compute, fallback_to_cpu: the names the original reads (28 Dec 2026); num_threads and the switches of ncnn are ours
  if o.threads ~= nil and not tonumber(o.threads) then bad(-1, 'ncnn.net', 'number expected, got ' .. type(o.threads)) end if o.use_vulkan_compute and o.fallback_to_cpu == false then return nil, 'ncnn was built without vulkan support' end
 
  if not exists(param) then return nil, 'failed to load ncnn param' end if not exists(model) then return nil, 'failed to load ncnn model' end
  local h, why = N.open(param, model, o) if not h then return nil, why == 'param' and 'failed to load ncnn param' or why == 'model' and 'failed to load ncnn model' or why == 'none' and NO_RUNTIME or 'not enough memory for the ncnn model' end
  local n = E.object(NET) nets[n] = h return n
end
M.session = M.net
do local full, done = { mat_from_images = 'ncnn.tensor_from_images' }, {}
  local function seal(t, prefix) local list = {} for k in pairs(t) do list[#list + 1] = k end table.sort(list) for _, k in ipairs(list) do local f = t[k] if not done[f] then done[f] = E.guard(f, false, prefix and (full[k] or prefix .. k) or '?') end t[k] = done[f] end end
  seal(M, 'ncnn.') seal(Mat) seal(Net) seal(Pass) seal(Decoder)
end

-- ---------- ssl.clientparams ----------
-- (params, host) -> a copy of params, and the name to ask the server for: the host itself unless it is an IPv4 address or holds a colon (IPv6, or a port).
MODULES['ssl.clientparams'] = function(params, host)
  local name = not host:match('^%d+%.%d+%.%d+%.%d+$') and not host:find(':', 1, true) and host or nil
  local copy = {} if params ~= nil then for k, v in pairs(params) do copy[k] = v end end return copy, name
end
return MODULES
