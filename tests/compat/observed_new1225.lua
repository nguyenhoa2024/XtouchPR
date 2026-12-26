-- Names the original has since 1.3.8-20261225, with the answers it gave on 2026-12-25 (iPhone 6s, iOS 15.8.5, not jailbroken). What hangs on the phone (the switches themselves, the
-- lock time that iOS keeps) is tried on the device; here: names, arguments, messages, shapes.
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end

-- sys: setters want a boolean
for _, n in ipairs { 'assistive_touch', 'reduce_motion', 'reduce_motion_slide' } do
  eq(type(sys[n]), 'function', n) eq(type(sys['set_' .. n]), 'function', n)
  err(("bad argument #1 to 'sys.set_%s' (boolean expected, got no value)"):format(n), sys['set_' .. n])
  err(("bad argument #1 to 'sys.set_%s' (boolean expected, got string)"):format(n), sys['set_' .. n], 'x')
  err(("bad argument #1 to 'sys.set_%s' (boolean expected, got nil)"):format(n), sys['set_' .. n], nil)
end
err("bad argument #1 to 'sys.set_autolock_time' (number expected, got string)", sys.set_autolock_time, 'x')
err("bad argument #1 to 'sys.set_autolock_time' (number expected, got boolean)", sys.set_autolock_time, true)
eq(type(sys.autolock_time), 'function')

-- ports: a new table at every call, the four names, whole numbers
local p, q = sys.runtime_ports(), sys.runtime_ports() eq(rawequal(p, q), false) eq(rawequal(p, XXT_RUNTIME_PORTS), false)
for _, t in ipairs { p, XXT_RUNTIME_PORTS } do local n = 0 for k, v in pairs(t) do n = n + 1 eq(math.type(v), 'integer', k) end eq(n, 4) for _, k in ipairs { 'port', 'udp_port', 'webdav_port', 'log_port' } do eq(t[k] > 1023, true, k) end end
eq(p.port, 46980) eq(p.udp_port, 46953)
eq(type(sys.interface_language()), 'string')

-- constants
eq(XXT_LOGICAL_HOME_PATH, XXT_HOME_PATH) eq(XXT_LOGICAL_CONF_FILE_NAME, XXT_CONF_FILE_NAME) eq(XXT_RUNTIME_GENERATION, 1) eq(math.type(XXT_RUNTIME_GENERATION), 'integer') eq(type(XXT_DEVICE_SERIAL), 'string')
eq(XXT_PREFERENCES_PATH, XXT_USER_DEFAULTS_PATH) eq(type(XXT_PREFERENCES_PATH), 'string')
local R = XXT_RUNTIME_PROFILE local keys = {} for k in pairs(R) do keys[#keys + 1] = k end table.sort(keys) eq(table.concat(keys, ' '), 'config deviceSerial generation home logicalConfig logicalHome preferences')
eq(R.home, XXT_HOME_PATH) eq(R.logicalHome, XXT_HOME_PATH) eq(R.config, XXT_CONF_FILE_NAME) eq(R.logicalConfig, XXT_CONF_FILE_NAME) eq(R.deviceSerial, XXT_DEVICE_SERIAL) eq(R.generation, 1) eq(R.preferences, XXT_PREFERENCES_PATH)

-- require of the input devices
eq(package.loaded.gamepad, gamepad) eq(require('gamepad'), gamepad) eq(require('mouse'), mouse) eq(type(gamepad.connect), 'function') eq(type(mouse.connect), 'function')

-- unix.raw_readlink, unix.raw_symlink
local u = require('unix') local lfs = require('lfs') local link = lfs.currentdir() .. '/cb_rawlink'
err("bad argument #1 to 'unix.raw_symlink' (string expected, got no value)", u.raw_symlink) err("bad argument #1 to 'unix.raw_readlink' (string expected, got no value)", u.raw_readlink)
err("bad argument #2 to 'unix.raw_symlink' (string expected, got no value)", u.raw_symlink, 'a')
os.remove(link) eq(u.raw_symlink('cb_target_x', link), true) eq(u.raw_readlink(link), 'cb_target_x') eq(u.readlink(link), 'cb_target_x')
local a, b, c = u.raw_symlink('cb_target_x', link) eq(a, false) eq(b, 'File exists') eq(c, 17)
a, b, c = u.raw_readlink(link .. '_none') eq(a, nil) eq(b, 'No such file or directory') eq(c, 2)
local plain = lfs.currentdir() .. '/cb_rawplain' local f = io.open(plain, 'w') f:write('x') f:close() a, b, c = u.raw_readlink(plain) eq(a, nil) eq(b, 'Invalid argument') eq(c, 22)
eq(os.remove(link), true) os.remove(plain)

-- image.cv: the groups core and imgproc
local cv = require('image.cv')
local function pic(w, h) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, ((x * 13 % 256) << 16) | ((y * 29 % 256) << 8) | ((x * y) % 256)) end end return i end
local function px(i) local w, h = i:size() local o = {} for y = 0, h - 1 do for x = 0, w - 1 do o[#o + 1] = ('%06x'):format(i:get_color(x, y) & 0xffffff) end end return w .. 'x' .. h .. ':' .. table.concat(o) end
local function sh(v, d) d = d or 0 if cv.is(v) and not image.is(v) then return tostring(v) .. ' ' .. px(v:to_image()) elseif image.is(v) then return 'img ' .. px(v) elseif type(v) == 'table' and d < 3 then local ks = {} for k in pairs(v) do ks[#ks + 1] = k end table.sort(ks, function(x, y) return tostring(x) < tostring(y) end) local o = {} for _, k in ipairs(ks) do o[#o + 1] = tostring(k) .. '=' .. sh(v[k], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif type(v) == 'number' then return ('%.6g'):format(v) end return tostring(v) end
local P = pic(8, 6) local M = cv.from_image(P) local g = cv.cvt_color(M, 'BGR2GRAY') local B = cv.cvt_color(M, 'BGRA2BGR')
local function both(group, n, ...) local a = table.pack(...) local function run(f) local r = table.pack(pcall(f, table.unpack(a, 1, a.n))) for i = 1, r.n do r[i] = sh(r[i]) end return table.concat(r, ' | ') end
  eq(type(cv[group][n]), 'function', group .. '.' .. n) eq(rawequal(cv[group][n], cv[n]), false, group .. '.' .. n) local x, y = run(cv[n]), run(cv[group][n]) eq(x:sub(1, 4), 'true', group .. '.' .. n .. ' ' .. x) eq(y, x, group .. '.' .. n) end
both('core', 'add', M, M) both('core', 'flip', M, 1) both('core', 'split', M) both('core', 'sum', M) both('core', 'mean', g) both('core', 'min_max_loc', g) both('core', 'transpose', M) both('core', 'rotate', M, 90) both('core', 'count_non_zero', g)
both('core', 'in_range', B, { 0, 0, 0 }, { 90, 90, 90 }) both('core', 'hconcat', { M, M }) both('core', 'norm', g) both('core', 'bitwise_not', g) both('core', 'convert_scale_abs', g, 2, 3) both('core', 'copy_make_border', g, 1, 1, 1, 1, 'constant', 0) both('core', 'reduce', g, 0, 'avg')
both('imgproc', 'cvt_color', M, 'BGR2GRAY') both('imgproc', 'threshold', g, 60, 255, 'binary') both('imgproc', 'blur', g, 3) both('imgproc', 'gaussian_blur', g, 3, 3) both('imgproc', 'resize', M, 4, 3) both('imgproc', 'canny', g, 50, 150) both('imgproc', 'find_contours', cv.threshold(g, 60, 255, 'binary'))
both('imgproc', 'rectangle', P, 1, 1, 4, 3, 0xff0000) both('imgproc', 'moments', g) both('imgproc', 'equalize_hist', g) both('imgproc', 'median_blur', g, 3) both('imgproc', 'get_structuring_element', 'rect', 3, 3) both('imgproc', 'get_rotation_matrix_2d', { x = 4, y = 3 }, 30, 1) both('imgproc', 'bounding_rect', { { x = 1, y = 1 }, { x = 4, y = 3 } })
local n = 0 for _ in pairs(cv.core) do n = n + 1 end eq(n, 41) n = 0 for _ in pairs(cv.imgproc) do n = n + 1 end eq(n, 74)
-- messages: the flat function is named in full through pcall, the one of a group is not; by the calling line both are named by the field
err("bad argument #1 to 'image.cv.absdiff' (expected image_object or cv.mat)", cv.absdiff) err("bad argument #1 to '?' (expected image_object or cv.mat)", cv.core.absdiff)
err("bad argument #2 to '?' (src types must match)", cv.core.absdiff, M, g) err("bad argument #2 to '?' (string expected, got no value)", cv.core.flip, M) err("bad argument #2 to '?' (string expected, got no value)", cv.imgproc.cvt_color, M)
err("bad argument #1 to '?' (table expected, got cv.mat)", cv.imgproc.bounding_rect, g)
local function line(f) local ok, e = pcall(f) return (tostring(e):gsub('^[^:]*:%d+: ', '')) end
eq(line(function() return cv.core.absdiff() end), "bad argument #1 to 'absdiff' (expected image_object or cv.mat)") eq(line(function() return cv.absdiff() end), "bad argument #1 to 'absdiff' (expected image_object or cv.mat)")
eq(line(function() local f = cv.core.absdiff return f() end), "bad argument #1 to 'f' (expected image_object or cv.mat)") eq(line(function() return cv.imgproc.cvt_color(M) end), "bad argument #2 to 'cvt_color' (string expected, got no value)")
eq(line(function() local c = cv.core c.flip(M, 1) return c.flip(M) end), "bad argument #2 to 'flip' (string expected, got no value)")
print('observed_new1225 ok')
-- two matrices that do not fit, and nothing over 0 (asked of the original the same day; it hangs on bitwise_* and hconcat of such pairs, which stay as they were here)
local f, s = g:astype('float32'), cv.resize(g, 4, 3) local Q = pic(4, 3)
local function refuses(n, i, what, ...) err(("bad argument #%d to 'image.cv.%s' (%s)"):format(i, n, what), cv[n], ...) end
for _, case in ipairs { { M, g, 'types' }, { g, M, 'types' }, { g, f, 'types' }, { f, g, 'types' }, { g, s, 'sizes' }, { M, B, 'types' }, { P, g, 'types' }, { P, Q, 'sizes' }, { M, s, 'sizes' }, { s, M, 'sizes' } } do refuses('absdiff', 2, 'src ' .. case[3] .. ' must match', case[1], case[2]) end
for _, n in ipairs { 'add', 'subtract', 'multiply', 'divide' } do
  for _, case in ipairs { { M, g, 'channels' }, { g, M, 'channels' }, { g, s, 'sizes' }, { M, B, 'channels' }, { P, g, 'channels' }, { P, Q, 'sizes' }, { M, s, 'sizes' }, { s, M, 'sizes' } } do refuses(n, 2, 'src ' .. case[3] .. ' must match', case[1], case[2]) end
  eq(tostring(cv[n](g, f)), 'cv.mat(8x6x1 uint8)', n) eq(tostring(cv[n](f, g)), 'cv.mat(8x6x1 float32)', n) refuses(n, 2, 'scalar', g)
end
for _, n in ipairs { 'magnitude', 'phase', 'cart_to_polar' } do refuses(n, 1, 'x', M, M) refuses(n, 1, 'x', M, g) refuses(n, 1, 'x', B, B) refuses(n, 2, 'y', g, M) refuses(n, 2, 'src sizes must match', f, s:astype('float32')) eq(tostring((cv[n](g, f))), 'cv.mat(8x6x1 float32)', n) end
refuses('polar_to_cart', 1, 'magnitude', M, M) refuses('polar_to_cart', 2, 'angle', g, M) refuses('polar_to_cart', 2, 'src sizes must match', f, s:astype('float32'))
refuses('compare', 2, 'src sizes must match', g, s, 'eq') refuses('compare', 2, 'src channels must match', M, g, 'eq') eq(tostring(cv.compare(g, f, 'eq')), 'cv.mat(8x6x1 uint8)') eq(tostring(cv.compare(M, M, 'eq')), 'cv.mat(8x6x4 uint8)')
refuses('add_weighted', 3, 'src types must match', g, 0.5, f, 0.5, 0) refuses('add_weighted', 3, 'src sizes must match', g, 0.5, s, 0.5, 0) refuses('add_weighted', 3, 'src types must match', M, 0.5, g, 0.5, 0)
local d = cv.divide(f, f) eq(d:sum()[1], 47.0) eq(d:min_max_loc().min_val, 0.0) eq(d:min_max_loc().max_val, 1.0) eq(d:to_image():get_color(0, 0) & 0xffffff, 0) eq(d:to_image():get_color(3, 3) & 0xffffff, 0xffffff)
eq(cv.divide(f, 0):sum()[1], 0.0) local d64 = cv.divide(g:astype('float64'), g:astype('float64')) eq(tostring(d64), 'cv.mat(8x6x1 float64)') eq(d64:sum()[1], 47.0) eq(d64:min_max_loc().min_val, 0.0) eq(cv.divide(g, g):sum()[1], 47.0)
print('observed_new1225 two matrices ok')
