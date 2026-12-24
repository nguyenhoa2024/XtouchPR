-- Hồi quy các lỗi review chéo đợt 59 tìm ra. Mọi tệp nằm trong thư mục con r59 của thư mục tạm mà tests/handbook.c đứng.
do local from, new = coreml.tensor_from_table, coreml.tensor local function sizes(v) local s = {} while type(v) == 'table' do s[#s + 1] = #v v = v[1] end return s end      -- the library wants shape and data_type, as the original does; here they may be left out
  function coreml.tensor_from_table(d, o) o = o or {} return from(d, { shape = o.shape or sizes(d), data_type = o.data_type or 'float32' }) end function coreml.tensor(o) o.data_type = o.data_type or 'float32' return new(o) end end
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function refuse(what, f, ...) if type(f) ~= 'function' then error(what .. ': function expected', 2) end local ok, a, e = pcall(f, ...) if not ok then e, a = a, nil end if a ~= nil or type(e) ~= 'string' then error(what .. ': nil and a reason or an error expected, got ' .. tostring(a), 2) end return e end      -- wrong arguments are raised, as in the original
local dir = file.currentdir() .. '/r59/' assert(file.mkdir_p(dir))

-- huỷ ảnh trong __gc qua một coroutine
for _ = 1, 6 do local a = image.new(1600, 1600) do local t = setmetatable({}, { __gc = function() coroutine.resume(coroutine.create(function() a:destroy() end)) end }) end assert(a:resize_copy(2, 2)) local b = cv.resize(a, 3, 3) assert(b) end collectgarbage() collectgarbage()
local d = image.new(4, 4) d:destroy() eq(pcall(d.size, d), false, 'gọi thường thì giải phóng ngay') eq(d:is_destroyed(), true)

-- tải vào liên kết mà đích chưa có: tạo đích, liên kết còn nguyên
assert(file.link('that', dir .. 'lk', true)) assert(file.link('lk', dir .. 'lk2', true)) assert(http.download('test://echo', dir .. 'lk2')) eq(file.read(dir .. 'that'), 'GET|') eq(lfs.symlinkattributes(dir .. 'lk2', 'mode'), 'link') eq(lfs.symlinkattributes(dir .. 'lk', 'mode'), 'link')
assert(file.link('vong', dir .. 'vong', true)) eq((http.download('test://echo', dir .. 'vong')), false)

-- plist: không đụng biến toàn cục của script; khoá rỗng; ký hiệu ký tự sai; thẻ đóng sai; <? ?> giữa chữ
_ = 44 eq(plist.load('<?xml version="1.0"?><!-- a --><plist><dict><key/><string>v</string><key /><string>w</string></dict></plist>')[''], 'w') eq(_, 44, 'biến toàn cục _')
local function one(s) local t = plist.load('<plist><array><string>' .. s .. '</string></array></plist>') return t and t[1] end
eq(one('a<?p x?>b'), 'ab') eq(one('&#x000041;&#0000066;'), 'AB') eq(one('A & B'), 'A & B') for _, s in ipairs { '&#x10000000000000041;', '&#1;', '&#0;', '&#xFFFE;', '&#xD800;', '&#x110000;', '&unknown;', '&#99999999999999999999;' } do eq(one(s), nil, s) end eq(plist.load('<plist><array></array x></plist>'), nil) assert(plist.load('<plist><array></array ></plist >'))

-- kẹp: biên nguyên và biên thực lẫn nhau
local o, b = require('onnxruntime'), 1 << 53 refuse('biên đảo lẫn kiểu', function() return o.tensor('int64', { 1 }, { b + 1 }):clamp(b + 1, b + 0.0) end) eq(o.tensor('int64', { 1 }, { b + 1 }):clamp(b + 0.0, b + 1):get(1), b + 1)

-- images loaded from bytes or the clipboard behave like new ones; a failed write changes nothing. get_color is premultiplied as documented, pixel is straight.
local raw = image.new(2, 1, string.char(128, 0, 0, 128, 9, 9, 9, 255)) local function paste(im) local v = image.new(2, 1, ('\0'):rep(8)) v:draw_image(im) return ('%06x %d'):format(v:get_color(0, 0)) end
assert(clipboard.set_image(raw)) local got = assert(clipboard.get_image()) local r, _, _, a = got:pixel(1, 1) assert(math.abs(r - 128) <= 1 and a == 128, r) got:set_pixel(1, 1, 128, 0, 0, 128) r, _, _, a = got:pixel(1, 1) eq(r, 128) eq(a, 128) eq((got:get_color(0, 0)), 0x400000) eq(paste(got), paste(raw), 'dán giống nhau') got = clipboard.get_image() got:set_color(0, 0, 0x400000, 128) eq(paste(got), paste(raw))
eq(pcall(raw.set_pixel, raw, 1, 1, 12, 34, 'hỏng'), false) eq((raw:pixel(1, 1)), 128, 'không ghi dở')
do local a, b = image.new(1, 1, '\x50\x50\x50\xFF'), image.new(1, 1, '\x40\x40\x40\xFF') local c = a:find_image(b, { find_all = true, confidence_threshold = 90 })[1].confidence eq((a:find_image(b, c)), 0, 'đúng bằng ngưỡng vẫn nhận') eq((a:find_image(b, c + 0.0001)), -1) end

-- zip: đường dẫn có NUL, tên rất dài
eq(pcall(zip.open, dir .. 'z.zip\0.bak', zip.CREATE), false) eq(file.exists(dir .. 'z.zip'), false) local long = ('đ/'):rep(350) .. 'x' local z = assert(zip.open(dir .. 'z.zip', zip.CREATE)) assert(z:add(long, 'a')) z:close() z = assert(zip.open(dir .. 'z.zip', zip.RDONLY)) eq(z:name(1), long) eq(pcall(z.extract, z, dir .. 'ra\0x'), false) z:close()
