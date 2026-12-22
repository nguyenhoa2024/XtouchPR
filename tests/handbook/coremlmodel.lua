-- Đối tượng suy luận coreml.*: hợp đồng với host (tests/mlhost.h là host giả), tham số và lỗi theo tài liệu.
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function refuse(what, ...) local a, e = ... if a ~= nil or type(e) ~= 'string' then error(what .. ': phải trả nil + lý do, nhận ' .. tostring(a), 2) end return e end
eq(coreml.compile_model('/m/a.mlpackage'), '/tmp/x.mlmodelc') eq(refuse('compile', coreml.compile_model('/m/a.txt')), 'không phải mô hình') refuse('compile nil', coreml.compile_model())
local r = assert(coreml.new_model_request({ compiled_model_path = '/m/echo.mlmodelc', compute_units = 'ALL' })) eq(r:compute_units(), 'all') eq(r:uses_cpu_only(), false) eq(coreml.is_model_request(r), true) eq(r:is_session(), true) eq(r:is_model_request(), true) eq(coreml.is_vision_request(r), false)
eq(table.concat(r:input_names(), ','), 'd,f,n,pic,s,x') eq(table.concat(r:output_names(), ','), 'echo,prob,sum,twice') eq(r:input_count(), 6) eq(r:output_count(), 4) eq(r:metadata().version, '1')
local i = r:input_info('x') eq(i.name, 'x') eq(i.type, 'multi_array') eq(i.data_type, 'float32') eq(#i.shape, 2) eq(i.optional, false) eq(r:input_info(1).name, 'd') eq(r:output_info(4).type, 'multi_array') eq(r:input_features().s.optional, true) eq(r:input_features().s.shape, nil) refuse('info', r:input_info('z')) refuse('nhãn', r:class_labels())
local x = assert(coreml.tensor_from_table({ { 1, 2, 3 }, { 4, 5, 6 } }, {})) local out = assert(r:predict({ x = x })) eq(#out, 2) eq(out.sum, 21) eq(out[1], 21) eq(coreml.is_tensor(out.twice), true) eq(table.concat(out[2]:to_table(), ' '), '2.0 4.0 6.0 8.0 10.0 12.0', 'bỏ khoảng đệm')
out = assert(r:run({ x = { { 1, 2, 3 }, { 4, 5, 6 } }, s = 'chào', n = 3.0, f = 2, d = { a = .5, b = 1 } }, { multi_array_output = 'table' })) eq(out.twice[6], 12) eq(out.echo, 'chào') eq(out.int, 3) eq(out.real, 2.0) eq(out.prob.a, .5) eq(out.prob.b, 1) eq(assert(r:predict({ x = x, d = { [7] = 1 } })).prob[7], 1)
eq(assert(r:predict({ x = { 1, 2, 3, 4, 5, 6 } })).sum, 21, 'bảng phẳng') eq(assert(r:predict({ x = x:astype('double') })).sum, 21, 'tự đổi kiểu') eq(assert(r:predict({ x = 1 })).sum, 6, 'một số') eq(assert(r:predict({ x = x }, { uses_cpu_only = true })).sum, 1021)
local pic = image.new(3, 2) pic:set_color(2, 1, 0x123456) eq(assert(r:predict({ x = x, pic = pic })).same:get_color(2, 1), 0x123456)
refuse('thiếu', r:predict({})) refuse('thừa', r:predict({ x = x, zz = 1 })) refuse('sai loại', r:predict({ x = x, pic = 5 })) refuse('không nguyên', r:predict({ x = x, n = 1.5 })) eq(refuse('shape', r:predict({ x = { 1, 2 } })), 'sai kiểu hoặc shape') refuse('chưa chạy', r:results()) eq(r:is_done(), false) refuse('tuỳ chọn', r:predict({ x = x }, { multi_array_output = 'z' }))
local b = assert(r:predict_batch({ { x = x }, { x = x:mul(2) } })) eq(#b, 2) eq(b[2].sum, 42) refuse('batch rỗng', r:run_batch({}))
-- bất đồng bộ
local s = assert(coreml.session({ compiled_model_path = '/m/slow.mlmodelc', uses_cpu_only = true })) eq(s:compute_units(), 'cpu_only') eq(s:uses_cpu_only(), true)
eq(s:predict({ x = x }, { async = true }), true) eq(s:is_done(), false) eq(refuse('chưa xong', s:results()), 'not yet') local ticks = 0 local t = thread.dispatch(function() while not s:is_done() do ticks = ticks + 1 sys.msleep(5) end end) thread.wait(t) assert(ticks > 5, 'tác vụ khác vẫn chạy') eq(s:results().sum, 21) eq(s:results({ multi_array_output = 'table' }).twice[1], 2)
eq(s:predict_batch({ { x = x } }, { async = true }), true) while not s:is_done() do sys.msleep(5) end eq(s:results()[1].sum, 21)
s:predict({ x = x }, { async = true }) s:close() refuse('đã đóng', s:predict({ x = x })) refuse('đã đóng', s:results()) s:close()
-- Vision
local v = assert(coreml.new_vision_request({ compiled_model_path = '/m/vision.mlmodelc', image_crop_and_scale_option = 1 })) eq(coreml.is_vision_request(v), true) eq(v:is_vision_request(), true) eq(coreml.is_model_request(v), false) eq(v:image_crop_and_scale_option(), 1) eq(v:class_labels()[2], 'chó') eq(v:metadata().author, 'thử')
local d = assert(v:predict(pic)) eq(d[1].name, 'mèo') eq(d[1].w, 3) eq(d[1].confidence, 87.5) refuse('không phải ảnh', v:predict(5)) eq(v:run(pic, { async = true }), true) while not v:is_done() do sys.msleep(5) end eq(v:results()[1].h, 2)
eq(refuse('mở lỗi', coreml.new_vision_request('/x')), 'không mở được') refuse('units', coreml.session({ compiled_model_path = '/m/echo', compute_units = 'z' })) refuse('path', coreml.session({}))
-- còn đối tượng chưa đóng và một phép suy luận đang chạy khi script kết thúc: máy phải tự đóng (tests/handbook.c đếm mở/đóng)
Z = assert(coreml.session('/m/slow.mlmodelc')) Z:predict({ x = x }, { async = true })
