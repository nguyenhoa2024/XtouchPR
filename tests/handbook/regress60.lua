-- Regressions found by cross review round 60. Every file lives in the r60 subfolder of the temporary folder tests/handbook.c runs in.
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function bad(what, want, fn, ...) local ok, e = pcall(fn, ...) if ok or not tostring(e):find(want, 1, true) then error(what .. ': ' .. tostring(e), 2) end end
local dir = file.currentdir() .. '/r60/' assert(file.mkdir_p(dir))

-- utils.qr_encode, example 2: the transparent background becomes white, black modules stay. At degree 100 the whole 0xAARRGGBB value counts (observed), so opaque black is 0xff000000
local function census(im) local t, w, h = {}, im:size() for y = 0, h - 1, 5 do for x = 0, w - 1, 5 do local c, a = im:get_color(x, y) local k = ('%06x/%d'):format(c, a) t[k] = (t[k] or 0) + 1 end end return t end
local img = utils.qr_encode('https://www.xxtouch.app', { size = 320, fill_color = 0xff000000 }) local before = census(img) assert(before['000000/0'] and before['000000/255'])
eq(img:replace_color(0x00000000, 0xffffffff), img) local after = census(img) eq(after['ffffff/255'], before['000000/0'], 'nền') eq(after['000000/255'], before['000000/255'], 'ô đen')
local solid = image.new(2, 1, '\0\0\0\xFF\9\9\9\xFF') solid:replace_color(0, 0xffff0000) eq(solid:get_color(0, 0), 0) solid:replace_color(0xff000000, 0xffff0000) eq(solid:get_color(0, 0), 0xff0000) eq(solid:get_color(1, 0), 0x090909)
-- half-transparent pixel: get_color returns the premultiplied colour as documented, pixel the original one; images loaded from bytes or the clipboard behave the same
local raw = image.new(1, 1, string.char(128, 0, 0, 128)) assert(clipboard.set_image(raw)) local got = assert(clipboard.get_image())
for _, im in ipairs { raw, got, got:resize_copy(3, 3), cv.crop(got, 1, 1, 1, 1), cv.resize(got, 4, 4), cv.gaussian_blur(got, 3) } do local r, _, _, a = im:pixel(1, 1) assert(math.abs(r - 128) <= 1 and a == 128, r) local c, o = im:get_color(0, 0) eq(c >> 16, 64) eq(o, 128) end
eq((got:find_color { { 0, 0, 0x400000 } }), 0, 'find_color so với màu get_color trả') eq((got:find_color { { 0, 0, 0x800000 } }), -1)
local ground = image.new(1, 1):set_color(0, 0, 0xffffff) ground:draw_image(got) local mix = ground:get_color(0, 0) assert(math.abs((mix >> 8 & 255) - 127) <= 1 and math.abs((mix >> 16) - (255 + 128) / 2) <= 1, ('%06x'):format(mix))

-- find_image: region 0, 0, 0, 0 is the whole image; a real single pixel is still reachable with a 1 x 1 image
local big, small = image.new(40, 40), image.new(4, 4) for y = 0, 39 do for x = 0, 39 do big:set_color(x, y, (x * 7919 + y * 104729 + x * y * 31) * 2654435761 >> 8 & 0xffffff) end end
for y = 0, 3 do for x = 0, 3 do small:set_color(x, y, (big:get_color(x + 10, y + 20))) end end
local x, y = big:find_image(small, 95, 0, 0, 0, 0) eq(x, 10) eq(y, 20) local all = big:find_image(small, { confidence_threshold = 99, find_all = true }, 0, 0, 0, 0) eq(#all, 1) eq(all[1].x, 10) eq(all[1].y, 20)

-- events: returning true stops listening (this script can end); any other value keeps listening
proc_queue_clear('r60') for _, v in ipairs { 'a', 'b', 'het', 'c' } do proc_queue_push('r60', v) end local seen = {}
thread.register_event('r60', function(v) seen[#seen + 1] = v sys.msleep(1) if v == 'het' then return true end return v end) sys.msleep(200)
eq(table.concat(seen, ' '), 'a b het') eq(proc_queue_size('r60'), 1, 'giá trị sau còn trong hàng đợi') proc_queue_clear('r60')
local n = 0 thread.register_event('r60e', function() n = n + 1 return true end) eq(thread.emit('r60e'), 1) eq(thread.emit('r60e'), 0) eq(n, 1)

-- thread.wait inside a C callback: an error as documented, no hang
local why local slow = thread.dispatch(function() sys.msleep(60) end)
local t = thread.dispatch(function() local _, e = pcall(string.gsub, 'x', 'x', function() thread.wait(slow) end) why = e end) assert(thread.wait(t, 5) and why:find('attempt to yield across a C-call boundary', 1, true), why)

-- table.deep_copy: callable tables stay callable, the guard module of the secure-require page works; as in the original __gc runs for the copy too and a weak table stays weak; a locked metatable is dropped
local gone = 0 do local g = setmetatable({}, { __gc = function() gone = gone + 1 end, __index = { ten = 7 } }) local c = table.deep_copy({ g }) eq(c[1].ten, 7) assert(c[1] ~= g) end collectgarbage() collectgarbage() eq(gone, 2, '__gc')
eq(getmetatable(table.deep_copy(setmetatable({ 1 }, { __metatable = 'khoá' }))), nil) local weak = table.deep_copy(setmetatable({ {} }, { __mode = 'v' })) collectgarbage() eq(type(weak[1]), 'nil')
eq(json.encode(table.deep_copy({ x = setmetatable({}, json.array_mt) })), '{"x":{}}')
file.write(dir .. 'baove.lua', [[local _ENV = table.deep_copy(_ENV) local M = {} function M.chu() print('hello', 1) return print.out() end function M.hop() return type(dialog():add_label('x')), type(key('home')) end M.ml = type(coreml.compile_model) return M]])
package.path = dir .. '?.lua;' .. package.path local M = require('baove') eq(M.chu(), 'hello\t1') local d, k = M.hop() eq(d, 'table') eq(k, 'table') eq(M.ml, 'function') eq(type(coreml.compile_model), 'function')
-- require restores EVERY function of the 7 modules, including native ones attached later
local names = { { string, 'aes128_encrypt' }, { string, 'aes128_decrypt' }, { string, 'from_gbk' }, { device, 'set_volume' }, { device, 'join_wifi' }, { device, 'wifi_info' }, { device, 'udid' }, { file, 'move' } } local keep = {}
for i, v in ipairs(names) do keep[i] = v[1][v[2]] eq(type(keep[i]), 'function', v[2]) v[1][v[2]] = print end file.write(dir .. 'rong.lua', 'return 1') require('rong') for i, v in ipairs(names) do eq(v[1][v[2]], keep[i], v[2]) end

-- file.copy/move 'mo': file over file overwrites like `cp -f`, `mv -f`; a file and a folder replace each other, as in the original; "merge" is for folders only
for i = 1, 2 do file.write(dir .. 'a', 'lần ' .. i) assert(file.copy(dir .. 'a', dir .. 'b', 'mo')) assert(file.move(dir .. 'a', dir .. 'c', 'om')) eq(file.read(dir .. 'b'), 'lần ' .. i) eq(file.read(dir .. 'c'), 'lần ' .. i) eq(file.exists(dir .. 'a'), false) end
file.mkdir_p(dir .. 'thu') file.write(dir .. 'thu/x', '1') eq((file.copy(dir .. 'thu', dir .. 'b2', 'mo')), true) file.write(dir .. 'tep', 'T') eq((file.copy(dir .. 'tep', dir .. 'b2', 'mo')), true) eq(file.read(dir .. 'b2'), 'T') eq((file.copy(dir .. 'thu', dir .. 'b2', 'om')), true) eq(file.read(dir .. 'b2/x'), '1') file.remove(dir .. 'b2') eq((file.copy(dir .. 'b', dir .. 'c', 'm')), false)

-- permissions of a whole tree: "0644" still reaches the files inside; a locked folder can be opened again
file.mkdir_p(dir .. 'q/s') file.write(dir .. 'q/s/t', 'x') assert(sys.lchmod_r(dir .. 'q', '0644')) eq(file.attrs(dir .. 'q', 'permissions'), 'rw-r--r--') assert(sys.lchmod_r(dir .. 'q', '0750'))
eq(file.attrs(dir .. 'q/s', 'permissions'), 'rwxr-x---') eq(file.attrs(dir .. 'q/s/t', 'permissions'), 'rwxr-x---') assert(sys.lchmod_r(dir .. 'q', 'rwx------'))

-- form: arrays with holes and mixed keys lose no field
local form = http.table_to_form_urlencoded eq(form { arr = { 12, nil, 'x' } }, 'arr%5B0%5D=12&arr%5B2%5D=x') eq(form { u = { 1, 2, ten = 'A' } }, 'u%5B1%5D=1&u%5B2%5D=2&u%5Bten%5D=A') eq(form { a = { b = { 1 } }, c = 2 }, 'a%5Bb%5D%5B0%5D=1&c=2')

-- line editing: missing content is an error, the file is unchanged
local p = dir .. 'dong' file.write(p, 'một\nhai\n') bad('set_line', "bad argument #3(content) to 'file.set_line'", file.set_line, p, 1) bad('insert_line', "bad argument #3(content) to 'file.insert_line'", file.insert_line, p, 2) bad('insert_lines', "bad argument #3(content) to 'file.insert_lines'", file.insert_lines, p, 2, nil)
eq(file.read(p), 'một\nhai\n') assert(file.insert_line(p, 'ba') and file.set_line(p, 1, 11)) eq(file.read(p), '11\r\nhai\r\n\r\nba')      -- as the original: every line break becomes CR LF

-- rotate_xy returns integers as documented
for o = 0, 3 do local a, b = screen.rotate_xy(100, 200, o) eq(math.type(a), 'integer') eq(math.type(b), 'integer') local c, e = screen.unrotate_xy(a, b, o) eq(c, 100) eq(e, 200) end eq(math.type((screen.rotate_xy(1.5, 2, 0))), 'float')

-- download into a read-only file: refused, content kept (no bypassing permissions by replacing the file)
local ro = dir .. 'chidoc' file.write(ro, 'giữ') assert(sys.lchmod(ro, 256)) eq((http.download('test://echo', ro)), false) eq(file.read(ro), 'giữ') assert(sys.lchmod(ro, 420)) assert(http.download('test://echo', ro)) eq(file.read(ro), 'GET|')

-- app.*, device.*: XtouchPR itself is known without asking the system; other applications: tests/handbook/system.lua
local me = app.bid() eq(app.is_running(me), true) eq(app.pid_for_bid(me), sys.getpid()) for _, name in ipairs { 'is_running', 'pid_for_bid', 'png_data_for_bid' } do eq(pcall(app[name]), false, name) end
eq(device.is_screen_locked(), false) assert(device.turn_on_vpn() == true and device.turn_off_vpn() == true)
