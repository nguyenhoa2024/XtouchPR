-- Answers of the original (1.3.8 on the phone, 24 Dec 2026): shapes, types and arguments that tensors, nms and the other functions refuse, draws of sample_logits with a seed. The calls are the ones that were run there.
local WANT = {} for l in ([==[
new f	true | nil | "shape entries must be positive integers"
new s	true | nil | "shape entries must be positive integers"
new 1.5	true | nil | "shape entries must be positive integers"
new neg	true | nil | "shape entries must be positive integers"
new 0	true | nil | "shape entries must be positive integers"
new nodt	false | "bad argument #1 to '?' (field `data_type` must be a string)"
new dt5	true | nil | "unsupported multi array data type `5`"
tft f	true | nil | "shape entries must be positive integers"
tft nested	true | T:float32{2,2}{1f,2f,3f,4f}
tft short	true | nil | "multi array data count does not match shape"
tft long	true | nil | "multi array data count does not match shape"
tft bool	true | T:float32{2}{1f,0f}
tft str	true | nil | "multi array data must contain only numbers or booleans"
tft empty	true | nil | "multi array data must be a non-empty array table"
o f	true | nil | "shape entries must be integers"
o s	true | nil | "shape entries must be integers"
o 1.5	true | nil | "shape entries must be integers"
o neg	true | nil | "shape entries must be >= 0"
o 0	true | T:float32{0}{}
o nested	true | T:float32{2,2}{1f,2f,3f,4f}
o none	true | T:float32{2}{0f,0f}
o noshape	true | nil | "shape must be a table"
o num	true | T:float32{2}{7f,7f}
o str	true | nil | "tensor data must contain only numbers or booleans"
o i f	true | T:int64{2}{2,-2}
o u8	true | T:uint8{3}{0,255,2}
o i8	true | T:int8{3}{-128,127,2}
o i32	true | T:int32{2}{-727379968,727379968}
o nms 1	true | T:int64{2}{1,3}
o rnms 1	true | T:int64{2}{1,3}
o nms 2	true | T:int64{3}{1,2,3}
o rnms 2	true | T:int64{3}{1,2,3}
o nms 3	true | T:int64{3}{1,2,3}
o rnms 3	true | T:int64{3}{1,2,3}
o nms 4	true | T:int64{2}{1,3}
o rnms 4	true | T:int64{2}{1,3}
o nms 5	true | T:int64{2}{1,3}
o rnms 5	true | T:int64{2}{1,3}
o nms 6	true | T:int64{2}{1,3}
o rnms 6	true | T:int64{2}{1,3}
o nms 7	true | T:int64{3}{1,2,3}
o rnms 7	true | T:int64{3}{1,2,3}
o nms 8	true | T:int64{2}{1,3}
o rnms 8	true | T:int64{2}{1,3}
o nms 9	true | T:int64{1}{1}
o rnms 9	true | T:int64{1}{1}
o nms 10	true | T:int64{1}{1}
o rnms 10	true | T:int64{1}{1}
o nms 11	true | T:int64{2}{1,3}
o rnms 11	true | T:int64{2}{1,3}
o nms 12	true | T:int64{3}{1,2,3}
o rnms 12	true | T:int64{3}{1,2,3}
o nms 13	false | "bad argument #-1 to 'onnxruntime.nms' (number expected, got string)"
o rnms 13	false | "bad argument #-1 to 'onnxruntime.rotated_nms' (number expected, got string)"
o nms 14	false | "bad argument #-1 to 'onnxruntime.nms' (number has no integer representation)"
o rnms 14	false | "bad argument #-1 to 'onnxruntime.rotated_nms' (number has no integer representation)"
o nms 15	true | T:int64{2}{1,3}
o rnms 15	true | T:int64{2}{1,3}
o nms 16	true | T:int64{2}{1,3}
o rnms 16	true | T:int64{2}{1,3}
o nms 17	true | nil | "class_ids length does not match box count"
o rnms 17	true | nil | "class_ids length does not match box count"
o nms 18	true | nil | "class_ids must be a table or onnxruntime.tensor"
o rnms 18	true | nil | "class_ids must be a table or onnxruntime.tensor"
o nms 19	false | "bad argument #-1 to 'onnxruntime.nms' (number expected, got string)"
o rnms 19	false | "bad argument #-1 to 'onnxruntime.rotated_nms' (number expected, got string)"
o nms s2	true | T:int64{2}{1,3}
o nms s2a	true | T:int64{3}{1,2,3}
o nms s31	true | T:int64{2}{1,3}
o nms tb	false | "bad argument #2 to 'onnxruntime.nms' (onnxruntime.tensor expected, got table)"
o nms tb1	false | "bad argument #1 to 'onnxruntime.nms' (onnxruntime.tensor expected, got table)"
o nms mis	true | nil | "scores must have shape [N] or [N, C]"
o nms opt	false | "bad argument #3 to 'onnxruntime.nms' (table expected, got number)"
o nms b3	true | nil | "boxes must have shape [N, 4]"
o nms int	true | T:int64{1}{2}
o ctc t	false | "bad argument #1 to 'onnxruntime.ctc_greedy_decode' (onnxruntime.tensor expected, got table)"
o bp t	false | "bad argument #1 to 'onnxruntime.box_points' (expected onnxruntime.tensor)"
o bp	true | {{{x=10f,y=10f},{x=10f,y=0f},{x=0f,y=0f},{x=0f,y=10f}},{{x=10.4759f,y=11.4742f},{x=11.4742f,y=1.52415f},{x=1.52415f,y=0.525812f},{x=0.525812f,y=10.4759f}},{{x=60f,y=60f},{x=60f,y=50f},{x=50f,y=50f},{x=50f,y=60f}}}
o bp1	true | {{x=9.18564f,y=8.38827f},{x=10.3677f,y=4.56693f},{x=0.814358f,y=1.61173f},{x=-0.367723f,y=5.43307f}}
o riou	true | 0.670123f
o riou t	false | "bad argument #2 to 'onnxruntime.rotated_iou' (expected onnxruntime.tensor)"
o riou n	false | "bad argument #2 to 'onnxruntime.rotated_iou' (expected onnxruntime.tensor)"
o th t	false | "bad argument #1 to 'onnxruntime.threshold_masks' (onnxruntime.tensor expected, got table)"
o yolo t	false | "bad argument #1 to 'onnxruntime.decode_yolo' (onnxruntime.tensor expected, got table)"
o db t	false | "bad argument #1 to 'onnxruntime.db_postprocess' (onnxruntime.tensor expected, got table)"
o rfb t	false | "bad argument #2 to 'onnxruntime.records_from_boxes' (onnxruntime.tensor expected, got table)"
o rfb t1	false | "bad argument #1 to 'onnxruntime.records_from_boxes' (onnxruntime.tensor expected, got table)"
o ptr t	false | "bad argument #1 to 'onnxruntime.points_to_records' (onnxruntime.tensor expected, got table)"
o x t	false | "bad argument #1 to 'onnxruntime.xywh_to_xyxy' (onnxruntime.tensor expected, got table)"
o s t	false | "bad argument #1 to 'onnxruntime.scale_boxes' (onnxruntime.tensor expected, got table)"
o dec t	false | "[string \"\"]:14: bad argument #1 to 'decode' (onnxruntime.tensor expected, got table)"
c nms 1	true | T:int32{2}{1,3}
c rnms 1	true | T:int32{2}{1,3}
c nms 2	true | T:int32{3}{1,2,3}
c rnms 2	true | T:int32{3}{1,2,3}
c nms 3	true | T:int32{3}{1,2,3}
c rnms 3	true | T:int32{3}{1,2,3}
c nms 4	true | T:int32{2}{1,3}
c rnms 4	true | T:int32{2}{1,3}
c nms 5	true | T:int32{2}{1,3}
c rnms 5	true | T:int32{2}{1,3}
c nms 6	true | T:int32{2}{1,3}
c rnms 6	true | T:int32{2}{1,3}
c nms 7	true | T:int32{3}{1,2,3}
c rnms 7	true | T:int32{3}{1,2,3}
c nms 8	true | T:int32{2}{1,3}
c rnms 8	true | T:int32{2}{1,3}
c nms 9	true | T:int32{1}{1}
c rnms 9	true | T:int32{1}{1}
c nms 10	true | T:int32{1}{1}
c rnms 10	true | T:int32{1}{1}
c nms 11	true | T:int32{2}{1,3}
c rnms 11	true | T:int32{2}{1,3}
c nms 12	true | T:int32{3}{1,2,3}
c rnms 12	true | T:int32{3}{1,2,3}
c nms 13	false | "bad argument #-1 to '?' (number expected, got string)"
c rnms 13	false | "bad argument #-1 to '?' (number expected, got string)"
c nms 14	false | "bad argument #-1 to '?' (number has no integer representation)"
c rnms 14	false | "bad argument #-1 to '?' (number has no integer representation)"
c nms 15	true | T:int32{2}{1,3}
c rnms 15	true | T:int32{2}{1,3}
c nms 16	true | T:int32{2}{1,3}
c rnms 16	true | T:int32{2}{1,3}
c nms 17	true | nil | "class_ids and boxes length mismatch"
c rnms 17	true | nil | "class_ids and boxes length mismatch"
c nms 18	true | nil | "class_ids must be a table or MLMultiArray"
c rnms 18	true | nil | "class_ids must be a table or MLMultiArray"
c nms 19	false | "bad argument #-1 to '?' (number expected, got string)"
c rnms 19	false | "bad argument #-1 to '?' (number expected, got string)"
c nms s2	true | T:int32{2}{1,3}
c nms s2a	true | T:int32{3}{1,2,3}
c nms s31	true | T:int32{2}{1,3}
c nms tb	false | "bad argument #2 to '?' (expected MLMultiArray)"
c nms tb1	false | "bad argument #1 to '?' (expected MLMultiArray)"
c nms mis	true | nil | "scores must have shape [N] or [N, C]"
c nms opt	false | "bad argument #3 to '?' (table expected, got number)"
c nms b3	true | nil | "boxes must have shape [N, 4]"
c nms int	true | T:int32{1}{2}
c ctc t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c bp t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c bp	true | {{{x=10f,y=10f},{x=10f,y=0f},{x=0f,y=0f},{x=0f,y=10f}},{{x=10.4759f,y=11.4742f},{x=11.4742f,y=1.52415f},{x=1.52415f,y=0.525812f},{x=0.525812f,y=10.4759f}},{{x=60f,y=60f},{x=60f,y=50f},{x=50f,y=50f},{x=50f,y=60f}}}
c bp1	true | {{x=9.18564f,y=8.38827f},{x=10.3677f,y=4.56693f},{x=0.814358f,y=1.61173f},{x=-0.367723f,y=5.43307f}}
c riou	true | 0.670123f
c riou t	false | "bad argument #2 to '?' (expected MLMultiArray)"
c riou n	false | "bad argument #2 to '?' (expected MLMultiArray)"
c th t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c yolo t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c db t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c rfb t	false | "bad argument #2 to '?' (expected MLMultiArray)"
c rfb t1	false | "bad argument #1 to '?' (expected MLMultiArray)"
c ptr t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c x t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c s t	false | "bad argument #1 to '?' (expected MLMultiArray)"
c dec t	false | "[string \"\"]:14: bad argument #1 to 'decode' (expected MLMultiArray)"
sl	true | "232 124 334 414 431 414 421 323 313 421"
sl k	true | "231 312 332 332 331 332 311 212 232 311"
sl p	true | "232 414 332 432 331 434 411 314 334 311"
sl mp	true | "232 434 332 432 331 434 431 334 334 331"
sl kp	true | "232 414 332 432 331 434 411 314 334 311"
sl neg	true | {2,3,1}
sl 0	true | {2,2,1}
sl big	true | {3,2,4}
sl x	true | nil | "field `seed` must be an integer"
sl 1.5	true | nil | "field `seed` must be an integer"
sl ort	true | T:int64{3}{4,2,1} | 4f]==] .. '\n'):gmatch('(.-)\n') do local k, v = l:match('^(.-)\t(.*)$') if k then WANT[k] = v end end local seen, wrong = 0, {}
local function show(v, d) d = d or 0 local t = type(v) if t == 'string' then return #v > 160 and 'S' .. #v .. v:sub(1, 150):gsub('\n', '~') or (('%q'):format(v):gsub('\n', '~')) elseif t == 'number' then return math.type(v) == 'integer' and tostring(v) or ('%.6g'):format(v) .. 'f' elseif t == 'table' then if d > 4 then return '{…}' end local o, n = {}, 0 for i, x in ipairs(v) do n = i if i <= 12 then o[i] = show(x, d + 1) end end if n > 12 then o[13] = '…' .. n end local k = {} for a in pairs(v) do if math.type(a) ~= 'integer' or a < 1 or a > n then k[#k + 1] = a end end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for _, a in ipairs(k) do o[#o + 1] = (type(a) == 'string' and a or '[' .. show(a) .. ']') .. '=' .. show(v[a], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif t == 'userdata' then local z = tostring(v):gsub('0x%x+', '0x') if v.to_table and v.shape then local ok, r = pcall(function() return (v.data_type or v.type)(v) .. show(v:shape()) .. show(v:to_table()) end) if ok then return 'T:' .. r end end return z end return (tostring(v):gsub('0x%x+', '0x')) end
local function t(name, f, ...) local a = table.pack(pcall(f, ...)) for i = 1, a.n do a[i] = show(a[i], 0) end local got, want = (table.concat(a, ' | ', 1, a.n):gsub('0x%x+', '0x'):gsub('%[string [^%]]*%]:%d+: ', ''):sub(1, 900)), WANT[name] and WANT[name]:gsub('%[string [^%]]*%]:%d+: ', '') if not want then return end seen = seen + 1 if got ~= want then wrong[#wrong + 1] = name .. '\n   got ' .. got .. '\n  want ' .. want end end
local ort = require 'onnxruntime' local function c(d, s, ty) return assert(coreml.tensor_from_table(d, { shape = s, data_type = ty or 'float32' })) end local function o(d, s, ty) return assert(ort.tensor(ty or 'float32', s, d)) end
t('new f', coreml.new_multi_array, { shape = { 2.0, 1 }, data_type = 'float32' }) t('new s', coreml.new_multi_array, { shape = { '2', 1 }, data_type = 'float32' }) t('new 1.5', coreml.new_multi_array, { shape = { 1.5 }, data_type = 'float32' }) t('new neg', coreml.new_multi_array, { shape = { -1 }, data_type = 'float32' }) t('new 0', coreml.new_multi_array, { shape = { 0 }, data_type = 'float32' }) t('new nodt', coreml.new_multi_array, { shape = { 2 } }) t('new dt5', coreml.new_multi_array, { shape = { 2 }, data_type = 5 })
t('tft f', coreml.tensor_from_table, { 1, 2 }, { shape = { 2.0 }, data_type = 'float32' }) t('tft nested', coreml.tensor_from_table, { { 1, 2 }, { 3, 4 } }, { shape = { 2, 2 }, data_type = 'float32' }) t('tft short', coreml.tensor_from_table, { 1 }, { shape = { 2 }, data_type = 'float32' }) t('tft long', coreml.tensor_from_table, { 1, 2, 3 }, { shape = { 2 }, data_type = 'float32' }) t('tft bool', coreml.tensor_from_table, { true, false }, { shape = { 2 }, data_type = 'float32' }) t('tft str', coreml.tensor_from_table, { '1', '2' }, { shape = { 2 }, data_type = 'float32' }) t('tft empty', coreml.tensor_from_table, {}, { shape = { 2 }, data_type = 'float32' })
t('o f', ort.tensor, 'float32', { 2.0 }, { 1, 2 }) t('o s', ort.tensor, 'float32', { '2' }, { 1, 2 }) t('o 1.5', ort.tensor, 'float32', { 1.5 }, { 1 }) t('o neg', ort.tensor, 'float32', { -1 }, { 1 }) t('o 0', ort.tensor, 'float32', { 0 }, {}) t('o nested', ort.tensor, 'float32', { 2, 2 }, { { 1, 2 }, { 3, 4 } }) t('o none', ort.tensor, 'float32', { 2 }) t('o noshape', ort.tensor, 'float32') t('o num', ort.tensor, 'float32', { 2 }, 7) t('o str', ort.tensor, 'float32', { 2 }, { '1', 2 }) t('o i f', ort.tensor, 'int64', { 2 }, { 1.7, -1.7 }) t('o u8', ort.tensor, 'uint8', { 3 }, { -1, 300, 1.5 }) t('o i8', ort.tensor, 'int8', { 3 }, { -200, 200, 1.5 }) t('o i32', ort.tensor, 'int32', { 2 }, { 1e12, -1e12 })
for n, q in pairs { c = c, o = o } do local L = n == 'c' and coreml or ort local B, S, I = q({ 0, 0, 10, 10, 1, 1, 11, 11, 50, 50, 60, 60 }, { 3, 4 }), q({ .9, .8, .7 }, { 3 }), q({ 1, 2, 1 }, { 3 }) local R = q({ 5, 5, 10, 10, 0, 6, 6, 10, 10, .1, 55, 55, 10, 10, 0 }, { 3, 5 })
  for i, x in ipairs { false, { class_aware = true, class_ids = { 1, 2, 1 } }, { class_aware = true, class_ids = I }, { class_ids = I }, { class_ids = { 1, 2, 1 } }, { class_aware = true }, { iou_threshold = .9 }, { iou = .9 }, { score_threshold = .75 }, { top_k = 1 }, { max_det = 1 }, { iou_threshold = '0.9' }, { iou_threshold = 'x' }, { top_k = 1.5 }, { top_k = 0 }, { top_k = -1 }, { class_aware = true, class_ids = { 1 } }, { class_aware = true, class_ids = 5 }, { score_threshold = 'x' } } do t(n .. ' nms ' .. i, L.nms, B, S, x or nil) t(n .. ' rnms ' .. i, L.rotated_nms, R, S, x or nil) end
  t(n .. ' nms s2', L.nms, B, q({ .9, .1, .8, .2, .1, .7 }, { 3, 2 })) t(n .. ' nms s2a', L.nms, B, q({ .9, .1, .1, .8, .1, .7 }, { 3, 2 }), { class_aware = true }) t(n .. ' nms s31', L.nms, B, q({ .9, .8, .7 }, { 3, 1 })) t(n .. ' nms tb', L.nms, B, { .9, .8, .7 }) t(n .. ' nms tb1', L.nms, { { 0, 0, 1, 1 } }, S) t(n .. ' nms mis', L.nms, B, q({ .9, .8 }, { 2 })) t(n .. ' nms opt', L.nms, B, S, 5) t(n .. ' nms b3', L.nms, B:reshape { 4, 3 }, S)
  t(n .. ' nms int', L.nms, q({ 0, 0, 10, 10, 1, 1, 11, 11 }, { 2, 4 }, 'int32'), q({ 1, 2 }, { 2 }, 'int32'))
  local C4 = c({ 1, 2 }, { 2 }) t(n .. ' ctc t', L.ctc_greedy_decode, { { 1, 2 } }) t(n .. ' bp t', L.box_points, { 5, 5, 10, 10, 0 }) t(n .. ' bp', L.box_points, R) t(n .. ' bp1', L.box_points, q({ 5, 5, 10, 4, .3 }, { 5 })) t(n .. ' riou', L.rotated_iou, q({ 5, 5, 10, 4, .3 }, { 5 }), q({ 6, 5, 10, 4, .1 }, { 1, 5 })) t(n .. ' riou t', L.rotated_iou, q({ 5, 5, 10, 4, .3 }, { 5 }), { 6, 5, 10, 4, .1 }) t(n .. ' riou n', L.rotated_iou, q({ 5, 5, 10, 4, .3 }, { 5 }))
  t(n .. ' th t', L.threshold_masks, { { 1, 0 }, { 0, 1 } }, .5) t(n .. ' yolo t', L.decode_yolo, { { 1, 2, 3, 4, .5, .6 } }) t(n .. ' db t', L.db_postprocess, { { 1, 0 }, { 0, 1 } }) t(n .. ' rfb t', L.records_from_boxes, B, { 1, 2, 3 }, { 1, 2, 3 }) t(n .. ' rfb t1', L.records_from_boxes, { { 1, 2, 3, 4 } }, S, S) t(n .. ' ptr t', L.points_to_records, { { 1, 2, 3, 4 } }) t(n .. ' x t', L.xywh_to_xyxy, { 1, 2, 3, 4 }) t(n .. ' s t', L.scale_boxes, { { 1, 2, 3, 4 } }, { scale_x = 2 }) t(n .. ' dec t', function() return L.create_decoder({}):decode({ { 1, 2, 3, 4, .5, .6 } }) end)
end
t('c x o', coreml.nms, o({ 0, 0, 1, 1 }, { 1, 4 }), o({ 1 }, { 1 })) t('o x c', ort.nms, c({ 0, 0, 1, 1 }, { 1, 4 }), c({ 1 }, { 1 }))
local G = assert(coreml.tensor_from_table({ .1, .5, .3, .2, .3, .1, .9, .2, .5, .5, .1, .4 }, { shape = { 3, 4 }, data_type = 'float32' })) local function seq(o) local r = {} for i = 1, 10 do o.seed = i r[i] = table.concat(coreml.sample_logits(G, o):to_table(), '') end return table.concat(r, ' ') end t('sl', seq, {}) t('sl k', seq, { top_k = 2 }) t('sl p', seq, { top_p = .6 }) t('sl mp', seq, { min_p = .7 }) t('sl kp', seq, { top_k = 3, top_p = .7, temperature = 2 }) t('sl neg', function() return coreml.sample_logits(G, { seed = -3 }):to_table() end) t('sl 0', function() return coreml.sample_logits(G, { seed = 0 }):to_table() end) t('sl big', function() return coreml.sample_logits(G, { seed = 1 << 40 }):to_table() end) t('sl x', coreml.sample_logits, G, { seed = 'x' }) t('sl 1.5', coreml.sample_logits, G, { seed = 1.5 }) t('sl ort', function() local g = ort.tensor('float32', { 3, 4 }, G:to_table()) return ort.sample_logits(g, { seed = 7 }), ort.sample_logits(ort.tensor('float32', { 4 }, { .1, .5, .3, .2 }), { seed = 7 }) end)
if #wrong > 0 then error(#wrong .. ' of ' .. seen .. ':\n' .. table.concat(wrong, '\n')) end assert(seen > 150, seen)
