-- Moc — self-test chạy trong tab "Tự động hóa" trên iPhone thật.
-- Ghi PASS/FAIL từng chức năng. Không tự gửi HID.
local pass, fail = 0, 0
local function ok(name, cond)
  if cond then pass = pass + 1 sys.log('PASS ' .. name)
  else fail = fail + 1 sys.log('FAIL ' .. name) end
end

local function probe(label, expected, fn)
  local success, value = pcall(fn)
  ok(label .. '=' .. (success and tostring(value) or 'error'), success and value == expected)
end
local function path()
  return assert(app.data_path()) .. '/moc-' .. utils.gen_uuid()
end
probe('crypto.sha256', 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
  function() return crypto.digest('sha256','abc') end)
probe('cv.resize', 4, function()
  local m = assert(image.new(2,2,string.rep(string.char(1,2,3,255),4)))
  return assert(cv.resize(m,4,4)):width()
end)
probe('cv.rgb2gray', 255, function()
  local m = assert(image.new(1,1,string.rep(string.char(255),4)))
  return assert(cv.cvt_color(m,'rgb2gray')):pixel(1,1)
end)
probe('zip', 'abc', function()
  local f = path() .. '.zip'
  local z = assert(zip.open(f,zip.CREATE | zip.EXCL))
  assert(z:add('a','abc'))
  assert(z:close())
  z = assert(zip.open(f))
  local data = z:read(1)
  z:close()
  assert(file.remove(f))
  return data
end)
probe('file', 3, function()
  local f = path()
  assert(file.write(f,'abc'))
  local n = #assert(file.read(f))
  assert(file.remove(f))
  return n
end)
probe('json', 42, function() return json.decode('{"n":42}').n end)
probe('string', 'abc', function() return (' abc '):trim() end)
probe('image', 10, function() return assert(image.new(1,1,string.char(10,20,30,255))):pixel(1,1) end)

local captured = pcall(function()
-- Screen
local w, h = screen.snapshot()
ok('snapshot', type(w) == 'number' and w > 0 and h > 0)
local r, g, b = screen.color(0, 0)
ok('color', type(r) == 'number' and r >= 0 and r <= 255)
local fx = screen.find_color(r, g, b, 0)
ok('find_color', fx == nil or type(fx) == 'number')
ok('is_colors', screen.is_colors({ { 0, 0, r, g, b } }, 8) == true)
ok('ocr', type(screen.ocr()) == 'string')

end)
ok('capture available', captured)

-- Sys
local t0 = sys.tick(); sys.msleep(120); local dt = sys.tick() - t0
ok('tick/msleep', dt >= 100 and dt < 2000)
ok('sys.time', sys.time() > 1700000000)
ok('sys.clock', type(sys.clock()) == 'number')
local wide = false
for _ = 1, 200 do local v = sys.rnd(1, 6); if v > 6 then wide = true end end                     -- 0 to 4294967295 whatever the arguments, as in the original
ok('sys.rnd', wide)

-- JSON
local jt = json.decode('{"a":1,"b":[true,null,"x"]}')
ok('json.decode', jt ~= nil and jt.a == 1 and jt.b[1] == true)
ok('json.encode', json.encode({ 1, 2, 3 }) == '[1,2,3]')
local jr = json.decode(json.encode({ n = 'moc', xs = { 10, 20 } }))
ok('json.roundtrip', jr ~= nil and jr.n == 'moc' and jr.xs[2] == 20)
local jbad = json.decode('{bad}')
ok('json.decode(lỗi)->nil', jbad == nil)

-- Utils (base64)
ok('base64_encode', utils.base64_encode('Man') == 'TWFu')
local bin = 'A' .. string.char(0) .. 'B'
ok('base64_roundtrip', utils.base64_decode(utils.base64_encode(bin)) == bin)
ok('hex_roundtrip', utils.hex_decode(utils.hex_encode(bin)) == bin)
ok('url', utils.url_decode(utils.url_encode('a b&c')) == 'a b&c')
ok('md5', utils.md5('abc') == '900150983cd24fb0d6963f7d28e17f72')
ok('sha1', utils.sha1('abc') == 'a9993e364706816aba3e25717850c26c9cd0d89d')
ok('sha256', utils.sha256('abc') == 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad')
ok('crc32', utils.crc32('123456789') == 3421780262)

-- file copy/move/read_lines (trong container app)
do
  local base = path()
  local src, dst = base..'.src', base..'.dst'
  if file.write(src, 'l1\nl2\n') then
    ok('file.copy', file.copy(src, dst) == true and file.read(dst) == 'l1\nl2\n')
    local ln = file.read_lines(src)
    ok('file.read_lines', type(ln) == 'table' and #ln == 2 and ln[1] == 'l1')
    file.remove(src); file.remove(dst)
  end
end

-- String helpers
ok('string.trim', ('  x  '):trim() == 'x')
ok('string.replace', ('a.b.c'):replace('.', '/') == 'a/b/c')
ok('string.pad_left', ('7'):pad_left(3, '0') == '007')
ok('string.lines', (function() local l = ('a\nb\n'):lines(); return #l == 2 and l[2] == 'b' end)())

-- clipboard: KHÔNG phá hoại theo mặc định (không ghi đè pasteboard của người dùng — có thể là
-- ảnh/nhiều mục/rich text mà get()/set() text không khôi phục được). Chỉ kiểm kiểu trả về.
-- Đặt CLIPBOARD_WRITE=true để chạy test ghi (sẽ thay đổi clipboard hiện tại).
local CLIPBOARD_WRITE = false
do
  local cur = clipboard.get()
  ok('clipboard.get type', cur == nil or type(cur) == 'string')
  ok('clipboard.has_text type', type(clipboard.has_text()) == 'boolean')
  if CLIPBOARD_WRITE then
    clipboard.set('xtouchpr-selftest')
    ok('clipboard.set/get (ghi)', clipboard.get() == 'xtouchpr-selftest')
    if cur ~= nil then clipboard.set(cur) else clipboard.clear() end
  end
end

-- device (chỉ đọc, kiểm kiểu; giá trị thật tuỳ máy)
ok('device.model', type(device.model()) == 'string')
ok('device.system_version', type(device.system_version()) == 'string')
ok('device.idiom', ({phone=1, pad=1, tv=1, mac=1, unknown=1})[device.idiom()] ~= nil)
ok('device.battery_level', type(device.battery_level()) == 'number')
ok('device.screen_size', (function() local w, h = device.screen_size(); return type(w) == 'number' and type(h) == 'number' and w > 0 and h > 0 end)())
ok('string.split', (function() local p = ('a,b,c'):split(','); return #p == 3 and p[2] == 'b' end)())
ok('string.contains', ('hello'):contains('ell'))
ok('utils.gen_uuid', (function() local u = utils.gen_uuid(); return #u == 36 and u:sub(15, 15) == '4' end)())
ok('utils.random_bytes', (function() local r = utils.random_bytes(8); return #r == 8 end)())

-- http (kiểm kiểu API; đặt HTTP_LIVE_URL để thử gọi mạng thật)
ok('http.get là hàm', type(http.get) == 'function' and type(http.post) == 'function' and type(http.request) == 'function')
local HTTP_LIVE_URL = nil  -- ví dụ 'https://httpbin.org/get' để thử mạng thật trên thiết bị
if HTTP_LIVE_URL then
  local code, headers, body = http.get(HTTP_LIVE_URL, 15, { Accept = 'application/json' })  -- chữ ký gốc XXTouch
  ok('http.get (mạng thật)', code == 200 and type(body) == 'string' and type(headers) == 'table')
end

-- dialog (kiểm kiểu API; đặt DIALOG_SHOW=true để hiện hộp thoại thật — sẽ CHẶN chờ thao tác)
ok('dialog là hàm', type(dialog.alert) == 'function' and type(dialog.input) == 'function' and type(dialog.confirm) == 'function')
local DIALOG_SHOW = false
if DIALOG_SHOW then
  local which = dialog.alert('Self-test', 'Chọn một nút', { 'Một', 'Hai' })
  ok('dialog.alert (UI)', type(which) == 'number')
  local txt = dialog.input('Self-test', 'Nhập gì đó', 'mặc định')
  ok('dialog.input (UI)', txt == nil or type(txt) == 'string')
  ok('dialog.confirm (UI)', type(dialog.confirm('Self-test', 'Đồng ý?')) == 'boolean' or dialog.confirm == nil)
end

-- image (logic thuần — chạy được cả trên thiết bị)
do
  local d = string.char(10,20,30,40, 50,60,70,80, 90,100,110,120, 130,140,150,160)
  local m = image.new(2, 2, d)
  ok('image.new/size', (function() local w, h = m:size(); return w == 2 and h == 2 end)())
  ok('image.pixel', (function() local r, g, b, a = m:pixel(1, 1); return r == 10 and g == 20 and b == 30 and a == 40 end)())
  ok('image.crop', (function() local c = m:crop(1, 1, 1, 1); return select(1, c:pixel(1, 1)) == 130 end)())
  ok('image.compare', image.compare(m, image.new(2, 2, d)) == 1.0)
end

-- app (đọc info bundle + can_open; open_url không gọi tự động để tránh rời app)
ok('app.bundle_id', type(app.bundle_id()) == 'string')
ok('app.version', type(app.version()) == 'string')
ok('app.name', type(app.name()) == 'string')
ok('app.can_open http', app.can_open('https://apple.com') == true)
ok('app là hàm open_url', type(app.open_url) == 'function')

-- File (ghi/đọc trong container app — dùng thư mục tài liệu tạm của script)
local tmp = path() .. '.txt'
local wrote = file.write(tmp, 'moc-data')
if wrote then
  ok('file.write/read', file.read(tmp) == 'moc-data')
  ok('file.exists', file.exists(tmp) == true)
  ok('file.size', file.size(tmp) == 8)
  file.remove(tmp)
  ok('file.remove', file.exists(tmp) == false)
else
  ok('file.write',false)
end

sys.log('TOTAL ' .. pass .. ' PASS / ' .. fail .. ' FAIL')
sys.toast('Self-test: ' .. pass .. ' PASS / ' .. fail .. ' FAIL')
