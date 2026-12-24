-- Answers of the original (1.3.8 on the phone, 24 Dec 2026): matrices and quads with a content size and a border, limits of scale_* and the decoders, db_postprocess on small places.
local WANT = {} for l in ([==[
ccv 9	true | "1x3x3x5 3742 79958 14 165" | nil
cim 9	true | "1x3x3x5 3742 79958 14 165" | nil
ccv 10	true | "1x3x3x5 2616 52422 0 108" | nil
cim 10	true | "1x3x3x5 2616 52422 0 108" | nil
ccv 11	true | "1x1x14x24 30779.3 1.43424e+06 0 194.012" | nil
cim 11	true | "1x1x14x24 30779.3 1.43424e+06 0 194.012" | nil
ccv 12	true | "1x6x6x3 -48.1412 -1531.35 -1 0.647059" | nil
cim 12	true | "1x6x6x3 -48.1412 -1531.35 -1 0.647059" | nil
ccv 13	true | "3x6x6 8982 348843 10 186" | nil
cim 13	true | "3x6x6 8982 348843 10 186" | nil
ccv 14	true | "6x6x3 8982 429353 10 186" | nil
cim 14	true | "6x6x3 8982 429353 10 186" | nil
ccv 15	true | "1x3x7x6 10488 420979 10 189" | nil
cim 15	true | "1x3x7x6 10488 420979 10 189" | nil
ccv 16	true | "1x3x3x12 8982 352368 0 176" | nil
cim 16	true | "1x3x3x12 8982 352368 0 176" | nil
ccv 17	true | "1x3x7x12 20958 920050 0 198" | nil
cim 17	true | "1x3x7x12 20958 920050 0 198" | nil
ccv 19	true | "1x3x7x12 20958 920050 0 198" | nil
cim 19	true | "1x3x7x12 20958 920050 0 198" | nil
ccv 20	true | "1x3x6x6 8982 348843 10 186" | nil
cim 20	true | "1x3x6x6 8982 348843 10 186" | nil
ccv3	true | "1x3x6x6 8982 348843 10 186" | nil
ccv1	true | "1x1x6x6 3286 76598 4 188" | nil
ccv1 rgb	true | "1x3x7x12 23046 1.0779e+06 0 194" | nil
ccvn	true | nil | "expected non-empty image_object or cv.mat"
ccvs	true | nil | "expected non-empty image_object or cv.mat"
ccvo	false | "bad argument #2 to '?' (expected options table)"
ccv n2	true | 1
csp 1	true | T:float32{1,2,2}{1f,0f,2f,0f}
csk 1	true | T:float32{1,2,3}{1f,0f,0.5f,2f,0f,0.6f}
csb 1	true | T:float32{1,4}{1f,0f,2f,0f}
cyo 1	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
csp 2	true | T:float32{1,2,2}{1f,0f,2f,0f}
csk 2	true | T:float32{1,2,3}{1f,0f,0.5f,2f,0f,0.6f}
csb 2	true | T:float32{1,4}{1f,0f,2f,0f}
cyo 2	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
csp 3	true | T:float32{1,2,2}{0f,2f,0f,2f}
csk 3	true | T:float32{1,2,3}{0f,2f,0.5f,0f,2f,0.6f}
csb 3	true | T:float32{1,4}{0f,2f,0f,2f}
cyo 3	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
csp 4	true | T:float32{1,2,2}{1f,2f,1f,2f}
csk 4	true | T:float32{1,2,3}{1f,2f,0.5f,1f,2f,0.6f}
csb 4	true | T:float32{1,4}{1f,2f,1f,2f}
cyo 4	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
csp 5	true | T:float32{1,2,2}{0.5f,2f,1.5f,4f}
csk 5	true | T:float32{1,2,3}{0.5f,2f,0.5f,1.5f,4f,0.6f}
csb 5	true | T:float32{1,4}{0.5f,2f,1.5f,4f}
cyo 5	true | {{box={-7.5f,-15.5f,17.5f,75.5f},class_id=0,score=70f},{box={-7.5f,19.5f,17.5f,40.5f},class_id=1,score=50f}}
csp 6	true | T:float32{1,2,2}{0f,0f,2f,0f}
csk 6	true | T:float32{1,2,3}{0f,0f,0.5f,2f,0f,0.6f}
csb 6	true | T:float32{1,4}{0f,0f,2f,0f}
cyo 6	true | {{box={0f,0f,9f,0f},class_id=0,score=70f},{box={0f,0f,9f,0f},class_id=1,score=50f}}
csp 7	true | T:float32{1,2,2}{0f,0f,0f,0f}
csk 7	true | T:float32{1,2,3}{0f,0f,0.5f,0f,0f,0.6f}
csb 7	true | T:float32{1,4}{0f,0f,0f,0f}
cyo 7	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
cdn m	true | T:float32{4,4}{0f,-4.3673f,6.19944f,7.5673f,3.40056f,-4.3673f,9f,7.5673f,0f,3.6327f,6.19944f,15.5673f,…16}
cdb m	true | {{box={{x=8.08f,y=8.08f},{x=17.92f,y=8.08f},{x=17.92f,y=15.92f},{x=8.08f,y=15.92f}},points={{x=8.08f,y=8.08f},{x=17.92f,y=8.08f},{x=17.92f,y=15.92f},{x=8.08f,y=15.92f}},score=0.9f}} | {}
ocv 9	true | "1x3x3x5 3742 79958 14 165" | nil
oim 9	true | "1x3x3x5 3742 79958 14 165" | nil
ocv 10	true | "1x3x3x5 2616 52422 0 108" | nil
oim 10	true | "1x3x3x5 2616 52422 0 108" | nil
ocv 11	true | "1x1x14x24 30779.3 1.43424e+06 0 194.012" | nil
oim 11	true | "1x1x14x24 30779.3 1.43424e+06 0 194.012" | nil
ocv 12	true | "1x6x6x3 -48.1412 -1531.35 -1 0.647059" | nil
oim 12	true | "1x6x6x3 -48.1412 -1531.35 -1 0.647059" | nil
ocv 13	true | "3x6x6 8982 348843 10 186" | nil
oim 13	true | "3x6x6 8982 348843 10 186" | nil
ocv 14	true | "6x6x3 8982 429353 10 186" | nil
oim 14	true | "6x6x3 8982 429353 10 186" | nil
ocv 15	true | "1x3x7x6 10488 420979 10 189" | nil
oim 15	true | "1x3x7x6 10488 420979 10 189" | nil
ocv 16	true | "1x3x3x12 8982 352368 0 176" | nil
oim 16	true | "1x3x3x12 8982 352368 0 176" | nil
ocv 17	true | "1x3x7x12 20958 920050 0 198" | nil
oim 17	true | "1x3x7x12 20958 920050 0 198" | nil
ocv 19	true | "1x3x7x12 20958 920050 0 198" | nil
oim 19	true | "1x3x7x12 20958 920050 0 198" | nil
ocv 20	true | "1x3x6x6 8982 348843 10 186" | nil
oim 20	true | "1x3x6x6 8982 348843 10 186" | nil
ocv3	true | "1x3x6x6 8982 348843 10 186" | nil
ocv1	true | "1x1x6x6 3286 76598 4 188" | nil
ocv1 rgb	true | "1x3x7x12 23046 1.0779e+06 0 194" | nil
ocvn	true | nil | "expected non-empty image_object or cv.mat"
ocvs	true | nil | "expected non-empty image_object or cv.mat"
ocvo	false | "bad argument #2 to 'onnxruntime.tensor_from_cv_mat' (expected options table)"
ocv n2	true | 1
osp 1	true | T:float32{1,2,2}{1f,0f,2f,0f}
osk 1	true | T:float32{1,2,3}{1f,0f,0.5f,2f,0f,0.6f}
osb 1	true | T:float32{1,4}{1f,0f,2f,0f}
oyo 1	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
osp 2	true | T:float32{1,2,2}{1f,0f,2f,0f}
osk 2	true | T:float32{1,2,3}{1f,0f,0.5f,2f,0f,0.6f}
osb 2	true | T:float32{1,4}{1f,0f,2f,0f}
oyo 2	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
osp 3	true | T:float32{1,2,2}{0f,2f,0f,2f}
osk 3	true | T:float32{1,2,3}{0f,2f,0.5f,0f,2f,0.6f}
osb 3	true | T:float32{1,4}{0f,2f,0f,2f}
oyo 3	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
osp 4	true | T:float32{1,2,2}{1f,2f,1f,2f}
osk 4	true | T:float32{1,2,3}{1f,2f,0.5f,1f,2f,0.6f}
osb 4	true | T:float32{1,4}{1f,2f,1f,2f}
oyo 4	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
osp 5	true | T:float32{1,2,2}{0.5f,2f,1.5f,4f}
osk 5	true | T:float32{1,2,3}{0.5f,2f,0.5f,1.5f,4f,0.6f}
osb 5	true | T:float32{1,4}{0.5f,2f,1.5f,4f}
oyo 5	true | {{box={-7.5f,-15.5f,17.5f,75.5f},class_id=0,score=70f},{box={-7.5f,19.5f,17.5f,40.5f},class_id=1,score=50f}}
osp 6	true | T:float32{1,2,2}{0f,0f,2f,0f}
osk 6	true | T:float32{1,2,3}{0f,0f,0.5f,2f,0f,0.6f}
osb 6	true | T:float32{1,4}{0f,0f,2f,0f}
oyo 6	true | {{box={0f,0f,9f,0f},class_id=0,score=70f},{box={0f,0f,9f,0f},class_id=1,score=50f}}
osp 7	true | T:float32{1,2,2}{0f,0f,0f,0f}
osk 7	true | T:float32{1,2,3}{0f,0f,0.5f,0f,0f,0.6f}
osb 7	true | T:float32{1,4}{0f,0f,0f,0f}
oyo 7	true | {{box={-15f,-15.5f,35f,75.5f},class_id=0,score=70f},{box={-15f,19.5f,35f,40.5f},class_id=1,score=50f}}
odn m	true | T:float32{4,4}{0f,-4.3673f,6.19944f,7.5673f,3.40056f,-4.3673f,9f,7.5673f,0f,3.6327f,6.19944f,15.5673f,…16}
odb m	true | {{box={{x=8.08f,y=8.08f},{x=17.92f,y=8.08f},{x=17.92f,y=15.92f},{x=8.08f,y=15.92f}},points={{x=8.08f,y=8.08f},{x=17.92f,y=8.08f},{x=17.92f,y=15.92f},{x=8.08f,y=15.92f}},score=0.9f}} | {}]==] .. '\n'):gmatch('(.-)\n') do local k, v = l:match('^(.-)\t(.*)$') if k then WANT[k] = v end end local seen, wrong = 0, {}
local function show(v, d) d = d or 0 local t = type(v) if t == 'string' then return #v > 160 and 'S' .. #v .. v:sub(1, 150):gsub('\n', '~') or (('%q'):format(v):gsub('\n', '~')) elseif t == 'number' then return math.type(v) == 'integer' and tostring(v) or ('%.6g'):format(v) .. 'f' elseif t == 'table' then if d > 4 then return '{…}' end local o, n = {}, 0 for i, x in ipairs(v) do n = i if i <= 12 then o[i] = show(x, d + 1) end end if n > 12 then o[13] = '…' .. n end local k = {} for a in pairs(v) do if math.type(a) ~= 'integer' or a < 1 or a > n then k[#k + 1] = a end end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for _, a in ipairs(k) do o[#o + 1] = (type(a) == 'string' and a or '[' .. show(a) .. ']') .. '=' .. show(v[a], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif t == 'userdata' then local z = tostring(v):gsub('0x%x+', '0x') if v.to_table and v.shape then local ok, r = pcall(function() return (v.data_type or v.type)(v) .. show(v:shape()) .. show(v:to_table()) end) if ok then return 'T:' .. r end end return z end return (tostring(v):gsub('0x%x+', '0x')) end
local function near(a, b) local x, y = {}, {} local function cut(s, t) return (s:gsub('%-?%d+%.?%d*e?[-+]?%d*', function(n) t[#t + 1] = tonumber(n) or 0 return '#' end)) end if cut(a, x) ~= cut(b, y) or #x ~= #y then return false end for i, v in ipairs(x) do if math.abs(v - y[i]) > 1e-4 * math.max(1, math.abs(v)) then return false end end return true end
local function t(name, f, ...) local a = table.pack(pcall(f, ...)) for i = 1, a.n do a[i] = show(a[i], 0) end local got, want = (table.concat(a, ' | ', 1, a.n):gsub('0x%x+', '0x'):gsub('%[string [^%]]*%]:%d+: ', ''):sub(1, 900)), WANT[name] if not want then return end seen = seen + 1 if got ~= want and not near(got, want) then wrong[#wrong + 1] = name .. '\n   got ' .. got .. '\n  want ' .. want end end
local ort = require 'onnxruntime' local function c(d, s, ty) return assert(coreml.tensor_from_table(d, { shape = s, data_type = ty or 'float32' })) end local function o(d, s, ty) return assert(ort.tensor(ty or 'float32', s, d)) end
local P = image.new(12, 7) for y = 0, 6 do for x = 0, 11 do P:set_color(x, y, (x * 20) << 16 | (y * 30) << 8 | x * y * 3) end end local M = P:cv_to_mat() local Q = { { x = 1, y = 1 }, { x = 9, y = 1 }, { x = 9, y = 5 }, { x = 1, y = 5 } }
local function sum(a, b) if type(a) ~= 'userdata' then return a, b end local d = a:to_table() local s, z = 0, 0 for i, v in ipairs(d) do s = s + v z = z + v * (i % 97) end return table.concat(a:shape(), 'x') .. (' %.6g %.6g %.6g %.6g'):format(s, z, d[1], d[#d]), b end
for _, ln in ipairs { 'c', 'o' } do local L, q = ln == 'c' and coreml or ort, ln == 'c' and c or o
  for i, x in ipairs { { width = 10, height = 10, resize_mode = 'letterbox' }, { width = 10, height = 10, resize_mode = 'letterbox', border_value = 100 }, { width = 10, height = 10, resize_mode = 'letterbox', border_value = { 10, 20, 30 } }, { width = 10, height = 10, resize_mode = 'letterbox', border_type = 'constant', border_value = 100 }, { width = 10, height = 10, resize_mode = 'top_left_letterbox', border_type = 'replicate' }, { width = 10, height = 10, resize_mode = 'letterbox', content_width = 5, content_height = 6 }, { width = 10, height = 10, resize_mode = 'letterbox', content_width = 5 }, { width = 10, height = 10, content_width = 5, content_height = 6 }, { width = 5, height = 3 }, { width = 5, height = 3, interpolation = 'nearest' }, { width = 24, height = 14, channel_order = 'gray' }, { width = 6, height = 6, channel_order = 'bgr', layout = 'nhwc', scale = 1 / 255, mean = { .5, .5, .5 }, std = { .5, .25, .5 } }, { width = 6, height = 6, layout = 'chw' }, { width = 6, height = 6, layout = 'hwc', data_type = 'double' }, { width = 6 }, { height = 3 }, { crop = { x = 1, y = 1, width = 4, height = 4 } }, { pad_color = 0xffffff, width = 10, height = 10, resize_mode = 'letterbox' }, { auto_rotate_tall = true }, { width = 6, height = 6, layout = 'nchw', add_batch = false } } do t(ln .. 'cv ' .. i, function() return sum(L.tensor_from_cv_mat(M, x)) end) t(ln .. 'im ' .. i, function() return sum(L.tensor_from_cv_mat(P, x)) end) if i < 9 then t(ln .. 'qu ' .. i, function() return sum(L.tensor_from_quad(M, Q, x)) end) end end
  t(ln .. 'cv3', function() return sum(L.tensor_from_cv_mat(require 'image.cv'.cvt_color(M, 'BGRA2BGR'), { width = 6, height = 6 })) end) t(ln .. 'cv1', function() return sum(L.tensor_from_cv_mat(require 'image.cv'.cvt_color(M, 'BGRA2GRAY'), { width = 6, height = 6, channel_order = 'gray' })) end) t(ln .. 'cv1 rgb', function() return sum(L.tensor_from_cv_mat(require 'image.cv'.cvt_color(M, 'BGRA2GRAY'), {})) end) t(ln .. 'cvn', L.tensor_from_cv_mat) t(ln .. 'cvs', L.tensor_from_cv_mat, 'x') t(ln .. 'cvo', L.tensor_from_cv_mat, M, 5) t(ln .. 'cv n2', function() return select('#', L.tensor_from_cv_mat(M)) end)
  for i, m in ipairs { { clip_width = 2 }, { src_width = 2 }, { src_height = 2 }, { clip_height = 2, src_width = 1 }, { scale_x = 2 }, { offset_x = 1, clip_width = 9 }, { src_width = 0, src_height = 0 } } do t(ln .. 'sp ' .. i, L.scale_points, q({ 1, 2, 3, 4 }, { 1, 4 }), m) t(ln .. 'sk ' .. i, L.scale_keypoints, q({ 1, 2, .5, 3, 4, .6 }, { 1, 6 }), m, {}) t(ln .. 'sb ' .. i, L.scale_boxes, q({ 1, 2, 3, 4 }, { 1, 4 }), m) t(ln .. 'yo ' .. i, L.decode_yolo, q({ 10, 10, 8, 8, .9, .3, 30, 30, 8, 8, .8, .1, 50, 50, 20, 10, .1, .6, 91, 21, 6, 6, .5, .4, 70, 11, 8, 8, .1, .7, 30, 50, 5, 5, .4, .3 }, { 6, 6 }), { src_width = m.src_width, clip_width = m.clip_width, src_height = m.src_height, clip_height = m.clip_height, scale_x = m.scale_x, offset_x = m.offset_x, max_det = 2 }) end
  t(ln .. 'dn m', function() local r = L.decode_dense_detection(q({ .1, .2, .3, .4, .9, .8, .1, .2, .3, .4, .9, .8, .1, .2, .3, .4, .9, .8, .1, .2, .3, .4, .9, .8 }, { 4, 6 }), { strides = { 8 }, decode_width = 16, decode_height = 16, meta = { src_width = 9 } }) return r.boxes end) t(ln .. 'db m', function() local d = {} for y = 0, 19 do for x = 0, 19 do d[y * 20 + x + 1] = (x >= 5 and x < 9 and y >= 5 and y < 8) and .9 or 0 end end local a, b = L.db_postprocess(q(d, { 20, 20 }), { min_size = 0, min_box_size = 0, meta = { scale_x = .5, scale_y = .5 } }), L.db_postprocess(q(d, { 20, 20 }), { min_size = 0, min_box_size = 0, meta = { scale_x = 2, scale_y = 2, src_width = 7 }, unclip_ratio = 3 }) return a, b end)
end
if #wrong > 0 then error(#wrong .. ' of ' .. seen .. ':\n' .. table.concat(wrong, '\n')) end assert(seen > 106, seen)
