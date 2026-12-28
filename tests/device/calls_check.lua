-- Calls the PC cannot answer: objects of iOS, real pictures, one setting. Run it in XtouchPR. Prints PASS/FAIL per check and writes them to log/calls_check.txt.
-- Writes: automatic brightness, with the value it already has (read again afterwards); files in a folder of its own, removed at the end. No photo, contact, locale, network, resolution or other app is touched.
-- Nothing private is printed: names, types and lengths, no values.
local base = XXT_LOG_PATH or file.currentdir() local target, bad, n = base .. '/calls_check.txt', 0, 0 local report = assert(io.open(target, 'w'))
local function line(s) print(s) report:write(s, '\n') report:flush() end
local function check(name, f) local ok, e = pcall(f) n = n + 1 if not ok then bad = bad + 1 end line((ok and 'PASS ' or 'FAIL ') .. name .. (ok and '' or ': ' .. tostring(e))) end
local function eq(a, b, w) if a ~= b then error((w or 'value') .. ': ' .. tostring(a) .. ', expected ' .. tostring(b), 2) end end
local dir = base .. '/cb_calls_' .. sys.getpid() lfs.mkdir(dir)

check('imageOperMerge', function()
  local a, b = image.new(4, 4), image.new(4, 4) a:replace_color(0, 0xff112233) b:replace_color(0, 0xff445566) assert(a:save_to_png_file(dir .. '/a.png')) assert(b:save_to_png_file(dir .. '/b.png'))
  imageOperMerge({ dir .. '/a.png', dir .. '/b.png' }, dir .. '/out.png') local m = assert(image.load_file(dir .. '/out.png'), 'no picture written') local w, h = m:size() eq(math.max(w, h), 8, 'both pictures')
end)
check('screen colours', function() local c = screen.get_color(5, 5) local r, g, b = screen.get_color_rgb(5, 5) eq(math.type(r), 'integer') assert(r >= 0 and r < 256 and g >= 0 and g < 256 and b >= 0 and b < 256) eq(type(screen.is_color(5, 5, c, 50)), 'boolean') end)
check('objc exceptions', function() local O = require 'objc' for _, k in ipairs { 'trycatch', 'try_catch' } do local ok, v = O[k](function() return 5 end) eq(ok, true, k) eq(v, 5, k) end local ok, e = O.trycatch(function() O.throw 'calls_check' end) eq(ok, false, 'throw') assert(tostring(e):find('calls_check', 1, true), type(e)) O.try(function() end) end)
check('secureview without a view', function() local S = require 'secureview' eq(select('#', S.set_secure(nil, true)), 0, 'set_secure') eq(select('#', S.set_ignores_hit(nil, true)), 0, 'set_ignores_hit') eq(S.add_subview(nil, nil), false, 'add_subview') end)
check('messaging centre handle', function() local h = cpdistributed_messaging_center_register_callback('cb.calls.' .. sys.getpid(), 'm', function() end) assert(h, 'no handle') eq(select('#', h:release()), 0, 'release') h:release() end)
check('sz.system reads', function() local s = require 'sz'.system assert(s.ctlbyname 'hw.ncpu' ~= nil, 'ctlbyname') local v = s.autolock_time() eq(math.type(v), 'float', 'autolock_time') local m = s.btmac() assert(m == nil or type(m) == 'string', 'btmac') end)
check('automatic brightness, written as it is', function()
  local on, e = device.is_auto_brightness_on() if e then error(e, 0) end local r, why if on then r, why = device.auto_brightness_on() else r, why = device.auto_brightness_off() end eq(r, nil, 'answer') eq(why, nil, 'reason') eq(device.is_auto_brightness_on(), on, 'as before')
end)
check('recognition', function() local im = image.new(300, 80) im:replace_color(0, 0xffffffff) for y = 20, 60 do for x = 40, 46 do im:set_color(x, y, 0) end end local r = im:detect_rectangles() eq(type(r), 'table', 'detect_rectangles') end)
for _, f in ipairs { 'a.png', 'b.png', 'out.png' } do os.remove(dir .. '/' .. f) end lfs.rmdir(dir) eq(file.exists(dir), false, 'own folder')
line(('%d checks, %d failed'):format(n, bad)) report:close()
