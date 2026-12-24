-- Hồi quy các lỗi review chéo đợt 58 tìm ra. Mọi tệp nằm trong thư mục con r58 của thư mục tạm mà tests/handbook.c đứng.
do local from, new = coreml.tensor_from_table, coreml.tensor local function sizes(v) local s = {} while type(v) == 'table' do s[#s + 1] = #v v = v[1] end return s end      -- the library wants shape and data_type, as the original does; here they may be left out
  function coreml.tensor_from_table(d, o) o = o or {} return from(d, { shape = o.shape or sizes(d), data_type = o.data_type or 'float32' }) end function coreml.tensor(o) o.data_type = o.data_type or 'float32' return new(o) end end
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function refuse(what, f, ...) if type(f) ~= 'function' then error(what .. ': function expected', 2) end local ok, a, e = pcall(f, ...) if not ok then e, a = a, nil end if a ~= nil or type(e) ~= 'string' then error(what .. ': nil and a reason or an error expected, got ' .. tostring(a), 2) end return e end      -- wrong arguments are raised, as in the original
local root = file.currentdir() local dir = root .. '/r58' assert(file.mkdir_p(dir .. '/sub'))

-- tải tới đường dẫn tương đối, script đổi thư mục giữa chừng
assert(file.chdir(dir)) assert(http.download('test://echo', 'new', 10, false, function() file.chdir(dir .. '/sub') end, 100)) assert(file.chdir(root)) eq(file.read(dir .. '/new'), 'GET|') for _, d in ipairs { dir, dir .. '/sub' } do for _, n in ipairs(file.list(d)) do assert(not n:find('moctmp'), n) end end

-- kẹp số 64 bit: biên thực, biên đảo ngược, biên không phải số
local o, b = require('onnxruntime'), 1 << 53 local x = assert(o.tensor('int64', { 1 }, { b + 1 }))
eq(x:clamp(0, b + 0.0):get(1), b) eq(x:clamp(b + 1, math.maxinteger):get(1), b + 1) refuse('biên đảo', function() return x:clamp(b + 1, b) end) refuse('biên nan', function() return x:clamp(0 / 0, 1) end) eq(o.tensor('int64', { 1 }, { -5 }):clamp(-math.huge, math.huge):get(1), -5)

-- plist XML: CDATA chứa thẻ đóng, chú thích giữa chữ, DOCTYPE có phần trong ngoặc vuông; phần thừa trước và sau gốc bị từ chối
local function P(s) return plist.load('<?xml version="1.0"?>\n<!-- a > b -->\n<!DOCTYPE plist [ <!ENTITY x "y>"> ]>\n<plist version="1.0">' .. s .. '</plist>\n') end
eq(P('<array><string><![CDATA[a</string>b]]></string><string>a<!--hi-->b</string><integer> 7 </integer><string >c</string ></array>')[1], 'a</string>b') eq(P('<array><string>a<!--hi-->b</string></array>')[1], 'ab') eq(P('<dict><key>k</key><string/></dict>').k, '')
for _, s in ipairs { '<junk/><plist><dict/></plist>', '<plist><array/></plist><>', '<plist><dict/></plist><![CDATA[x]]>', '<plist><dict/></plist><!DOCTYPE x>', '<plist><array><![CDATA[x]]></array></plist>', '<plist><array><string>a<b></string></array></plist>', '<plist><array><string>a</array></plist>', '</plist>', '<plist/>', '<!-- chưa đóng <plist><dict/></plist>' } do eq(plist.load(s), nil, s) end

-- cv: mẫu một màu, vùng khác biệt một điểm hoặc một đường, số không hữu hạn
local function fill(im, c, x0, y0, x1, y1) for y = y0, y1 do for x = x0, x1 do im:set_color(x, y, c) end end return im end
local W, B = 0xFFFFFF, 0 local big = fill(fill(image.new(16, 16), B, 0, 0, 15, 15), W, 8, 8, 11, 11) local white = fill(image.new(4, 4), W, 0, 0, 3, 3) local x1, y1, s1 = big:cv_find_image(white) eq(x1, 8) eq(y1, 8) assert(s1 > 99.9, s1)
x1, y1, s1 = fill(image.new(1, 1), B, 0, 0, 0, 0):cv_find_image(fill(image.new(1, 1), W, 0, 0, 0, 0)) eq(s1, -100.0) x1, y1, s1 = big:cv_find_image(fill(image.new(3, 3), 0x808080, 0, 0, 2, 2)) assert(s1 >= -100 and s1 < 60, s1)
for _, d in ipairs { { 1, 1 }, { 32, 1 }, { 1, 40 } } do local a, b2 = fill(image.new(d[1], d[2]), B, 0, 0, d[1] - 1, d[2] - 1), fill(image.new(d[1], d[2]), W, 0, 0, d[1] - 1, d[2] - 1) eq(#a:cv_compare_image(b2), 1, d[1] .. 'x' .. d[2]) eq(#a:cv_compare_image(a), 0) end
local dot = big:copy() dot:set_color(3, 5, W) local diff = big:cv_compare_image(dot, { should_visualize = true }) eq(#diff, 1) eq(diff[1][1].x, 3) eq(diff[1][1].y, 5)
for _, v in ipairs { 0 / 0, 1 / 0 } do eq(#big:cv_find_shapes { { { x = v, y = 0 }, { x = 1, y = 1 }, { x = 2, y = 0 } } }[1], 0) end eq(pcall(big.cv_to_shapes, big, { approx_epsilon = 0 / 0 }), false) eq(pcall(big.cv_detect_templates, big, { white, score_thresh = 0 / 0 }), false)

-- coreml: byte NUL, khoá từ điển, kiểu cắt ảnh, chỉ CPU
refuse('đường dẫn NUL', function() return coreml.compile_model('a.mlpackage\0x') end) refuse('đường dẫn NUL', function() return coreml.new_model_request('echo\0x') end)
local ok, req = pcall(coreml.new_model_request, { compiled_model_path = 'echo', compute_units = 'cpu' }) if ok and req then                    -- chỉ có host giả ở tests/handbook.c
  eq(req:uses_cpu_only(), false, 'only the flag counts') local x = coreml.tensor_from_table({ 1, 2, 3, 4, 5, 6 }, { shape = { 2, 3 }, data_type = 'float32' }) eq(req:predict({ x = x }, { uses_cpu_only = true }).sum, 21.0, 'đang chạy CPU: không mở bản thứ hai') for _, d in ipairs { { [1] = 1, [1.5] = 2 }, { a = 1, [2] = 2 }, { [2] = 2, a = 1 } } do refuse('khoá từ điển', function() return req:predict({ x = x, d = d }) end) end eq(req:predict({ x = x, d = { [1.0] = 5, [7] = 6 } }).prob[7], 6) refuse('chuỗi NUL', function() return req:predict({ x = x, s = 'A\0B' }) end) req:close()
  local vr = assert(coreml.new_vision_request({ compiled_model_path = 'vision', image_crop_and_scale_option = 1 })) eq(vr:image_crop_and_scale_option(), 1) vr:close()
end

-- huỷ ảnh trong __gc khi hàm C đang dùng chính ảnh đó
for i = 1, 6 do local a, b3 = image.new(1600, 1600), image.new(1600, 1600) do local t = setmetatable({}, { __gc = function() a:destroy() pcall(a.turn_left, a) end }) end local c = a:resize_copy(2, 2) assert(c and #{ cv.resize(a, 3, 3):size() } == 2) c = cv.blur(a, 3) or 0 end collectgarbage() collectgarbage()
-- zip: tên có NUL
local z = assert(zip.open(dir .. '/z.zip', zip.CREATE)) eq(pcall(z.add, z, 'b\0c', 'x'), false) z:add('a', 'x') z:close()
