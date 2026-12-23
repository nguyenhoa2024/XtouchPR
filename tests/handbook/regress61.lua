-- Regressions found by cross review round 61. Every file lives in the r61 subfolder of the temporary folder tests/handbook.c runs in.
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function bad(what, want, fn, ...) local ok, e = pcall(fn, ...) if ok or not tostring(e):find(want, 1, true) then error(what .. ': ' .. tostring(e), 2) end end
local lfs, dir = require('lfs'), file.currentdir() .. '/r61/' assert(file.mkdir_p(dir))

-- lfs as LuaFileSystem: rmdir removes neither a non-empty folder nor a file; mkdir makes one level; dir raises when unreadable
file.mkdir_p(dir .. 'co/sub') file.write(dir .. 'co/quan_trong.txt', 'x') for _, p in ipairs { 'co', 'co/quan_trong.txt', 'khong' } do local ok, e, n = lfs.rmdir(dir .. p) eq(ok, nil, p) assert(type(e) == 'string' and math.type(n) == 'integer') end
eq(file.read(dir .. 'co/quan_trong.txt'), 'x') eq(lfs.rmdir(dir .. 'co/sub'), true) eq(lfs.mkdir(dir .. 'co/sub'), true) eq((lfs.mkdir(dir .. 'co/sub')), nil) eq((lfs.mkdir(dir .. 'm1/m2')), nil) bad('lfs.dir', 'cannot open', lfs.dir, dir .. 'khong')

-- unreadable subfolder: copy, zip and list all report an error; the old copy stays intact
file.mkdir_p(dir .. 'nguon/kin') file.write(dir .. 'nguon/a', 'moi') file.write(dir .. 'nguon/kin/b', 'b') file.mkdir_p(dir .. 'bak') file.write(dir .. 'bak/cu', 'cu') assert(sys.lchmod(dir .. 'nguon/kin', 0))
eq((file.copy(dir .. 'nguon', dir .. 'bak', 'overwrite')), false) eq(file.read(dir .. 'bak/cu'), 'cu', 'bản sao cũ') eq((file.copy(dir .. 'nguon', dir .. 'moi')), false) eq(file.exists(dir .. 'moi'), false) eq((file.zip(dir .. 'z.zip', dir .. 'nguon')), false)
local l, e = file.list(dir .. 'nguon', true) eq(l, nil) assert(e:find('không đọc được', 1, true)) assert(sys.lchmod(dir .. 'nguon/kin', 448)) assert(file.copy(dir .. 'nguon', dir .. 'bak', 'overwrite')) eq(file.read(dir .. 'bak/kin/b'), 'b') eq(#file.list(dir .. 'nguon', true), 3)

-- json: the body of a failed download (nil) gives nil, reason; plain cjson still raises; reading the configuration does not change it
bad('json.decode(nil)', "bad argument #1(json) to 'json.decode' (string expected, got nil)", json.decode, nil) local v, why = require('cjson.safe').decode(nil) eq(v, nil) assert(type(why) == 'string') bad('cjson', 'string expected', require('cjson').decode, nil) bad('json.decode()', 'got no value', json.decode)
local c = require('cjson').new() c.encode_number_precision(16) eq(c.encode_number_precision(), 16) local d = require('cjson').new() local before = d.encode({ 1 / 3 }) d.encode_number_precision() eq(d.encode({ 1 / 3 }), before)

-- screen: the size does not change with screen.init, aliases return the old coordinate system
local w, h = screen.size() eq(screen.init(1), 0) local w1, h1 = screen.size() eq(w1, w) eq(h1, h) eq(screen.init_home_on_left(), 1) eq(screen.init_home_on_top(), 2) eq(screen.init_home_on_right(), 3) eq(screen.init(screen.init_home_on_bottom()), 0) eq(screen.init(0), 1)

-- key.press: when the task is killed or the time has the wrong type, the key is still released / never pressed
do
  local down, up, log = key.down, key.up, {} key.down = function(k) log[#log + 1] = '+' .. k return true end key.up = function(k) log[#log + 1] = '-' .. k return true end
  local t = thread.dispatch(function() key.press('A', 5000) end) sys.msleep(30) eq(table.concat(log), '+7') thread.kill(t) eq(table.concat(log), '+7-7', 'kill') bad('ms sai', 'key.press', key.press, 'B', 'x') eq(#log, 2)
  assert(key.press('C', 1)) eq(table.concat(log, '', 3), '+7-7') key.down, key.up = down, up
end

-- files: mkdir_p over a regular file, a path with a NUL byte, sys.chown
file.write(dir .. 'tep', '1') for _, f in ipairs { sys.mkdir_p, file.mkdir, lfs.mkdir } do local ok, e = f(dir .. 'tep') assert(not ok and type(e) == 'string') end assert(sys.mkdir_p(dir .. 'p/q/r')) eq(file.attrs(dir .. 'p/q', 'permissions'), 'rwxrwxrwx')
bad('writes', 'byte 0', file.writes, dir .. 'tep\0zzz', 'MOI') eq(file.read(dir .. 'tep'), '1') eq(file.exists(dir .. 'tep\0b'), false) eq(file.is_dir(dir .. '\0'), false) assert(not pcall(file.remove, dir .. 'tep\0b') or true) eq(file.read(dir .. 'tep'), '1')
local ok, e2 = sys.chown(dir .. 'tep', 0, 0) assert(ok == true or (ok == nil and type(e2) == 'string')) assert(sys.chown(dir .. 'khong', 1, 1) == nil) local r, e3 = sys.reboot() eq(r, false) assert(e3:find('sys.reboot: ', 1, true)) eq(image.vision_supported_recognition_languages()[1], 'en-US')

-- strings: numbers are accepted as strings; nLog prints table contents
eq(string.trim(12), '12') eq(table.concat(string.split(12345, '3'), '|'), '12|45') eq(string.rtrim(1.5), '1.5') eq(string.explode, string.split)
do local log, out = sys.log, {} sys.log = function(s) out[#out + 1] = s end nLog('x', { 7, a = 'b' }) sys.log = log assert(out[1]:find('7', 1, true) and out[1]:find('"b"', 1, true) and not out[1]:find('table: 0x', 1, true), out[1]) end

-- images: mask, inverted colours, the difference of two images is a visible image
local function im(...) local a = { ... } local v = image.new(#a, 1) for i, c in ipairs(a) do v:set_color(i - 1, 0, c) end return v end local function at(v, x) return ('%06x/%d'):format(v:get_color(x, 0)) end
local two = cv.set_to(im(0x111111, 0x222222), { 255, 0, 0 }, cv.threshold(im(0, 0xffffff), 100)) eq(at(two, 0), '111111/255', 'mặt nạ đen') eq(at(two, 1), 'ff0000/255')
eq(at(cv.bitwise_not(im(0x102030)), 0), 'efdfcf/255', 'đảo màu') eq(at(cv.bitwise_xor(im(0xff0000), im(0x0f0000)), 0), 'f00000/255') eq(at(cv.absdiff(im(0xff0000), im(0x0f0000)), 0), 'f00000/255') eq(at(cv.morphology_ex(im(0, 0xffffff, 0), 'gradient', 3), 0), 'ffffff/255')
eq(at(cv.in_range(cv.absdiff(im(0x808080), im(0x101010)), { 20, 20, 20 }, { 255, 255, 255 }), 0), 'ffffff/255', 'cận dưới không ghi độ đục')

-- resize, rotate: a transparent background does not darken icon edges
local icon = image.new(30, 30) for y = 5, 24 do for x = 5, 24 do icon:set_color(x, y, 0xFFFFFF) end end
for name, small in pairs { resize_copy = icon:resize_copy(20, 20), resize = cv.resize(icon, 20, 20), rotate = cv.rotate(icon, 30), warp = cv.warp_affine(icon, { 0.7, 0, 0, 0, 0.7, 0 }, 21, 21), blur = cv.gaussian_blur(icon, 5) } do
  local bw, bh = small:size() local page = image.new(bw, bh) page:replace_color(0, 0xFFFFFFFF) page:draw_image(small) for y = 0, bh - 1 do for x = 0, bw - 1 do local c = page:get_color(x, y) if c & 0xff < 250 then error(name .. (': mép tối %06x ở %d,%d'):format(c, x, y)) end end end
end

-- huge numbers, NaN, infinity: an error or clamped, no hang, no read outside the image
local t0 = sys.tick() local box = cv.rectangle(image.new(20, 20), -(1 << 62), 5, 1 << 62, 8, { 255, 0, 0 }, 0) eq(at(box, 0), '000000/0') eq(('%06x'):format(box:get_color(19, 7)), 'ff0000') eq(box:get_color(3, 9), 0) assert(sys.tick() - t0 < 1000)
for _, a in ipairs { 0 / 0, 1 / 0 } do bad('rotate', 'hữu hạn', cv.rotate, icon, a) bad('warp', 'hữu hạn', cv.warp_affine, icon, { a, 0, 0, 0, 1, 0 }) bad('perspective', 'hữu hạn', cv.warp_perspective, icon, { 1, 0, 0, 0, 1, 0, a, 0, 1 }) end eq((cv.crop(icon, math.maxinteger - 5, 1, 10, 5)), nil)

-- image comparison: a difference in a single colour channel; the illustration has an opaque background
local function flat(c) local v = image.new(40, 40) v:replace_color(0, 0xFF000000 | c) return v end
for _, p in ipairs { { 0, 0x00008C }, { 0, 0x320000 }, { 0xFF3B30, 0xFF2D55 } } do local a, b = flat(p[1]), flat(p[1]) for y = 10, 29 do for x = 10, 29 do b:set_color(x, y, p[2]) end end eq(#a:cv_compare_image(b), 1, ('%06x'):format(p[2])) end
local _, vis = flat(0):cv_compare_image((function() local b = flat(0) for y = 10, 29 do for x = 10, 29 do b:set_color(x, y, 0xFFFFFF) end end return b end)(), { should_visualize = true }) eq(select(2, vis:get_color(0, 0)), 255, 'nền ảnh minh hoạ')
eq(getmetatable(icon), 'image_object', 'metatable khoá')

-- while closing: __gc at the end of a script can read files and the shared store; new images are refused (checked in tests/handbook.c)
_G.r61 = setmetatable({}, { __gc = function() local ok = pcall(image.new, 100, 100) file.write(dir .. 'gc', tostring(file.read(dir .. 'tep')) .. tostring(ok)) end })
