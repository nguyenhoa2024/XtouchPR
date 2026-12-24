-- Hồi quy các lỗi review chéo đợt 57 tìm ra. Mọi tệp nằm trong thư mục con r57 của thư mục tạm mà tests/handbook.c đứng.
do local from, new = coreml.tensor_from_table, coreml.tensor local function sizes(v) local s = {} while type(v) == 'table' do s[#s + 1] = #v v = v[1] end return s end      -- the library wants shape and data_type, as the original does; here they may be left out
  function coreml.tensor_from_table(d, o) o = o or {} return from(d, { shape = o.shape or sizes(d), data_type = o.data_type or 'float32' }) end function coreml.tensor(o) o.data_type = o.data_type or 'float32' return new(o) end end
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local dir = file.currentdir() .. '/r57' assert(file.mkdir_p(dir)) dir = dir .. '/'

-- tải tệp: bị huỷ ở lần báo tiến độ cuối, tệp tạm không tạo được
file.write(dir .. 'a', 'OLD') eq(pcall(http.download, 'test://echo', dir .. 'a', 10, false, function() error('abort') end, 100), false) sys.msleep(100) eq(file.read(dir .. 'a'), 'OLD', 'hàm gọi lại lỗi: giữ tệp cũ')
local ok, e = http.download('test://echo', dir .. 'khong/co/a') eq(ok, false) assert(type(e) == 'string')
assert(http.download('test://echo', dir .. 'a')) eq(file.read(dir .. 'a'), 'GET|') for _, n in ipairs(file.list(dir)) do assert(not n:find('moctmp'), n) end

-- nối tensor rỗng xong ngay; kẹp int64 đủ 64 bit
local ort = require 'onnxruntime' local big, t0 = assert(ort.tensor('float32', { 1 << 28, 0 })), os.clock() eq(assert(ort.concat({ big, big }, 2)):size(), 0) assert(os.clock() - t0 < .5, 'nối tensor rỗng')
local o, b = require('onnxruntime'), 1 << 53 local x = assert(o.tensor('int64', { 3 }, { b, b + 1, b + 3 }))
local function row(t) return table.concat(t:to_table(), ' ') end
eq(row(x:clamp(b + 1, b + 1)), table.concat({ b + 1, b + 1, b + 1 }, ' ')) eq(row(x:clamp(b + 1, math.maxinteger)), table.concat({ b + 1, b + 1, b + 3 }, ' ')) eq(row(o.tensor('uint64', { 2 }, { 5, 9 }):clamp(-3, 6)), '5.0 6.0') eq(row(x:clamp(0.5, 7.5)), '8 8 8')

-- hẹn giờ và ngủ với thời gian không hợp lệ
eq(pcall(timer.after, 0 / 0, print), false) eq(pcall(timer.every, math.huge, print), false) eq(thread.wait(thread.dispatch(function() sys.msleep(0 / 0) end), 1), true)

-- "liên_kết/." là chính thư mục đích: phải từ chối, không được duyệt vào
assert(file.mkdir_p(dir .. 'target')) file.write(dir .. 'target/x', 'ok') assert(file.link(dir .. 'target', dir .. 'sym', true))
eq(file.remove(dir .. 'sym/.'), false) eq(file.read(dir .. 'target/x'), 'ok', 'nội dung thư mục đích còn nguyên') eq(file.remove(dir .. 'target/.'), false) eq(file.read(dir .. 'target/x'), 'ok')
eq(file.remove(dir .. 'sym/'), true) eq(file.read(dir .. 'target/x'), 'ok', 'gỡ liên kết không đụng đích')

-- số rất dài trong table.load_string: một lượt
t0 = os.clock() eq(math.type(table.load_string('{' .. ('1'):rep(1 << 20) .. '}')[1]), 'integer') assert(os.clock() - t0 < 1, 'số dài')
eq(table.concat(table.load_string('{ 12, .5, 1.25e3, 7e-2, 3., 0x1F, -4, 1e2 }'), ' '), '12 0.5 1250.0 0.07 3.0 31 -4 100.0') eq(table.load_string('{ 1e }'), nil) eq(table.load_string('{ . }'), nil)

-- plist nhị phân: tham chiếu chung lồng nhau không bung theo hàm mũ; mức lồng ghi được thì đọc được
local function shared(k)
  local parts, off, at = {}, {}, 8 for i = 0, k - 1 do parts[i + 1] = '\xA2' .. string.char(i + 1, i + 1) end parts[k + 1] = '\x50'
  for i, p in ipairs(parts) do off[i] = string.char(at) at = at + #p end
  return 'bplist00' .. table.concat(parts) .. table.concat(off) .. ('\0'):rep(6) .. '\1\1' .. string.pack('>I8I8I8', k + 1, 0, at)
end
eq(#plist.load(shared(10)), 2) t0 = os.clock() eq(plist.load(shared(60)), nil) assert(os.clock() - t0 < 30, 'tham chiếu chung') collectgarbage()
local deep = {} for _ = 1, 65 do deep = { deep } end assert(plist.load(plist.dump(deep, 'binary')))

-- plist XML: chuỗi không hợp lệ, thẻ đóng sai, dữ liệu thừa, base64 hỏng, ký tự theo mã, CDATA, BOM, số đặc biệt
eq(plist.load(plist.dump { 'a\0b', '\255' })[1], 'a\0b') eq(plist.load(plist.dump { 'a\0b', '\255' })[2], '\255') for _, s in ipairs { '\1', '\xEF\xBF\xBE' } do eq(plist.load(plist.dump({ a = s })).a, s) eq(plist.dump({ [s] = 1 }), nil) end eq(plist.load(plist.dump({ a = 'x\r\ny\t<&>"\'' })).a, 'x\r\ny\t<&>"\'')
for _, s in ipairs { '<plist><dict/>', '<plist><dict/></plist>xxx', '<plist><dict></array></plist>', '<plist><array></dict></plist>', '<plist><dict/></plist><a/>', '<plist><dict><key>a</key><data>!!!!</data></dict></plist>' } do eq(plist.load(s), nil, s) end
assert(plist.load('<plist><dict/></plist>\n<!-- hết -->\n')) eq(plist.load('<plist><dict><key>a&#x26;</key><string>&#65;&#x42;&#233;&amp;lt;<![CDATA[<&amp;>]]></string></dict></plist>')['a&'], 'ABé&lt;<&amp;>')
eq(plist.load('\239\187\191' .. plist.dump({ a = 1 })).a, 1) eq(plist.load(plist.dump({ a = math.huge, b = -math.huge })).b, -math.huge) local z = plist.load(plist.dump({ a = 0 / 0 })).a assert(z ~= z)
local always = { __index = function() return 'X' end } eq(plist.load(plist.dump(setmetatable({ [1] = 'A', [3] = 'B' }, always), 'openstep'))[1], 'A') eq(plist.load(plist.dump(setmetatable({ 'A', 'B' }, always), 'openstep'))[3], nil)
for _, v in ipairs { false, {} } do assert(not pcall(string.from_hex, v)) end assert(not pcall(string.from_hex, nil)) eq(string.from_hex(12), '\18') eq(string.from_hex('4142'), 'AB') eq(string.from_hex('xx'), nil)
