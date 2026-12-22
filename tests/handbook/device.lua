-- touch / key / sys / dialog / device / pasteboard / require theo handbook. Host mẫu: màn hình 750 x 1334, HID ghi lại lời gọi trong log "T"/"K".
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
-- touch: ví dụ của từng trang chạy được, trả đúng đối tượng
local te = touch.on(306, 300) eq(te:step_len(2), te) eq(te:step_delay(0), te) eq(te:move(350, 800), te) eq(te:msleep(1), te) eq(te:off(), te) assert(not pcall(te.off, te))
touch.on(100, 100):move(200, 200):off() touch.on(306, 300):msleep(3):off() touch.on(100, 100):step_len():step_delay():msleep():delay(1):off(105, 95) touch.on(100, 100):press():off() touch.on(100, 100):press(2000):off() touch.on(100, 100):press(2000, 99):off()
touch.on(1, 100, 100) for i = 1, 100 do touch.move(1, 100, 100 + i) end eq(touch.off(1), true) touch.on(29, 5, 5) touch.off(29, 6, 6) assert(not pcall(touch.on, 30, 1, 1) and not pcall(touch.on, 0, 1, 1) and not pcall(touch.off, 30) and not pcall(touch.on, 'x', 1))
local t0 = sys.mtime() touch.tap(100, 100) touch.tap(100, 100, 30, 100) t0 = sys.mtime() - t0 assert(t0 >= 155 and t0 < 1500, t0)
local many = {} for i = 1, 29 do many[i] = touch.on(i, i + 40) end local ok, e = pcall(touch.on, 1, 41) assert(not ok and e:find('finger pool overflow')) ok, e = pcall(touch.tap, 1, 1) assert(not ok and e:find('finger pool overflow')) for _, t in ipairs(many) do t:off() end touch.tap(1, 1, 0)
-- hai ngón cùng lúc (ví dụ thu nhỏ ảnh)
local a = thread.dispatch(function() touch.on(59, 165):move(297, 522):msleep(5):off() end) local b = thread.dispatch(function() touch.on(580, 1049):move(371, 1049):msleep(5):off() end) thread.wait(a) thread.wait(b)
-- key
eq(key.press('HOMEBUTTON'), true) key('A'):press() key('LOCK'):down() key('LOCK'):up() assert(not pcall(key) and not pcall(key, 5))
-- sys: đơn vị, giá trị khi lỗi
assert(sys.free_disk_space() > 0 and sys.free_disk_space() < 1e8 and sys.free_disk_space('/') > 0) eq(sys.free_disk_space('/không có'), nil) local mem = sys.available_memory() assert(mem and mem > 0 and mem < 1e7, mem) assert(sys.memory_info().available == sys.available_memory())
local big = 0 for _ = 1, 200 do local v = sys.rnd() assert(math.type(v) == 'integer' and v >= 0 and v <= 4294967295) if v > 2147483647 then big = big + 1 end end assert(big > 40, big) assert(sys.rnd(5) <= 5 and sys.rnd(3, 4) >= 3)
eq(sys.net_time(0.5), 0) eq(sys.location_services() == nil or type(sys.location_services()) == 'boolean', true) assert(not sys.set_location_services(false))
sys.log() sys.log('một', 2, nil, true, {}) sys.toast('x', -1) sys.toast('x') sys.toast('x', 4)
-- sys.alert / input_box: nút đầu; hạn ngắn = hết giờ
eq(sys.alert('nội dung'), 0) eq(sys.alert('请选择一个操作', 10, '你的选择', '取消', '吃饭', '睡觉'), 0) eq(sys.alert('hết giờ', 1), 3) eq(sys.alert(false), 0) eq(sys.alert('chữ', 'tiêu đề'), 0) eq(sys.alert('x', 0, nil, nil, 'nút 1'), 0) assert(not pcall(sys.alert, 'x', -1))
eq(sys.input_box('描述内容'), '') eq(sys.input_box('标题', '这是描述内容', 0), '') eq(sys.input_box('标题', '描述内容', 'gợi ý', 'chữ có sẵn', 0), 'chữ có sẵn') local v, c = sys.input_box('标题', '描述内容', 'gợi ý', 'chữ', '默认', '按钮1', 0) eq(v, 'chữ') eq(c, 1) v, c = sys.input_box('标题', '描述内容', 'g', 'chữ', '默认', '按钮1', '按钮2', 0) eq(c, 2)
local x, y, z = sys.input_box('标题', '描述内容', { 'g1', 'g2' }, { 'một', 'hai' }, '默认', '按钮1', '按钮2', 0) eq(x, 'một') eq(y, 'hai') eq(z, 2) x, y = sys.input_box('标题', '描述内容', { 'g1', 'g2' }, 0) eq(x, '') eq(y, '') v, c = sys.input_box('t', 'm', 'g', 'dở', 1) eq(v, 'dở') eq(c, 3)
eq(dialog('Hello, XXTouch!', 10), 0) eq(dialog.confirm('a', 'b'), false) eq(dialog.alert('a', 'b', { 'x', 'y' }), 1) eq(dialog.alert('a', 'b', { 'x' }, 1), nil) eq(dialog.input('a', 'b', 'mặc định'), 'mặc định') eq(dialog.number('a', 'b', 12), 12) eq(select(2, dialog.choose('a', 'b', { 'p', 'q' })), 'p') eq(dialog.alert('a', 'b', { '' }), nil)
local d = dialog():set_config('hb-thử'):add_range('血量', { 0, 1000, 1 }, 300):add_checkbox('多', { '1', '2' }, { '1' }) local no, vals = d:load() eq(no, false) eq(vals['血量'], 300) eq(vals['多'][1], '1') assert(not pcall(d.add_picker, d, 'x', { 'a', 'a' })) local s1, s2 = d:show() eq(s1, nil) assert(s2)
-- tác vụ khác vẫn chạy trong lúc hộp thoại mở (host mẫu trả lời ngay nên chỉ kiểm không kẹt)
local ran = 0 thread.dispatch(function() for _ = 1, 3 do ran = ran + 1 sys.msleep(1) end end) sys.alert('chờ') sys.msleep(20) eq(ran, 3)
-- device
assert(({ Full = 1, Charging = 1, Unplugged = 1, Unknown = 1 })[device.battery_state()]) eq(math.type(device.front_orien()), 'integer') local on, st = device.is_vpn_on() eq(type(on), 'boolean') if on then eq(type(st), 'string') end
eq(type(device.flash_on()), 'boolean') eq(type(device.flash_off()), 'boolean') assert(app.used_memory(1) == nil and app.used_memory(sys.getpid()) == app.used_memory()) eq(type(IS_TROLLSTORE_EDITION), 'boolean') for _, i in ipairs(device.ifaddrs()) do assert(#i == 2) end
-- pasteboard
eq(pasteboard.write('hello'), true) eq(pasteboard.read(), 'hello') eq(pasteboard.read('public.text'), 'hello') eq(pasteboard.read('com.không.có'), '') eq(pasteboard.write({ ['public.png'] = 'x' }, { local_only = true }), true) assert(not pasteboard.write({}))
-- print.out trả rồi xoá bộ đệm
print.out() print('hello world') print(1, nil, 'x') eq(print.out(), 'hello world\n1\tnil\tx\n') eq(print.out(), '')
-- quyền của cả cây
local D = file.currentdir() .. '/ch' file.mkdir_p(D .. '/a/b') file.writes(D .. '/a/t', 'x') file.link('/etc', D .. '/lk', true) sys.lchmod_r(D, 'rwx------') eq(file.attrs(D .. '/a/t').permissions, 'rwx------') eq(sys.lchmod_r(D, '0755'), true) eq(file.attrs(D .. '/a/b').permissions, 'rwxr-xr-x') sys.lchmod_r(D, 7 * 8 ^ 2 // 1 | 5 * 8 | 5)
assert(not pcall(sys.lchmod_r, D, 'xyz') and sys.lchmod_r(D .. '/không', '0755') == false) eq(sys.lchown_r(D, file.attrs(D).uid, file.attrs(D).gid), true) eq(sys.lchownmod_r(D, file.attrs(D).uid, file.attrs(D).gid, '0700'), true) file.remove(D)
-- require: hàm chuẩn được trả về ban đầu, been_require = true, plist/json/image.cv nạp được
eq(been_require, false) local split = string.split string.split = function() return 'bị thay' end file.mkdir_p(XXT_LUA_PATH) package.path = file.currentdir() .. '/?.lua' file.writes('hbmod.lua', 'if been_require then return { split = string.split("a,b", ",")[1] } end return 0')
eq(require('hbmod').split, 'a') eq(string.split, split) eq(been_require, true) eq(require('plist'), plist) eq(require('json'), json) assert(require('image.cv') and require('lfs') and not pcall(require, 'không có'))
