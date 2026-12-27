-- Runs on a phone, changes nothing: reads, computes and works on pictures of its own. Everyday functions whose answer needs iOS, compared with the newest original (1.3.8-20261225, 26 Dec 2026).
-- Prints OK or FAIL for each line and a total.
local good, bad = 0, 0
local function check(name, ok, got) if ok then good = good + 1 print('OK   ' .. name) else bad = bad + 1 print('FAIL ' .. name .. ' -> ' .. tostring(got)) end end
local function same(name, want, f, ...) local r = table.pack(pcall(f, ...)) for i = 1, r.n do r[i] = tostring(r[i]) end local got = table.concat(r, '|', 2) check(name, got == want, got) end
-- times: tz and locale; a time zone nobody knows is the zone of the phone
same('date_to_format zone', '2025-06-09 17:40:00.123', utils.date_to_format, 'yyyy-MM-dd HH:mm:ss.SSS', 1749490800.1234, { tz = 'GMT' })
same('date_to_format locale', 'Thứ Hai 09 tháng 6 2025', utils.date_to_format, 'EEEE dd MMMM yyyy', 1749490800, { tz = 'GMT', locale = 'vi-VN' })
same('date_to_format quarter', 'Q1 01 1', utils.date_to_format, 'QQQ ww D', 0, { tz = 'GMT' })
do local a, b = utils.date_to_format('Z', 0, { tz = 'No/Such' }), utils.date_to_format('Z', 0) check('unknown time zone', type(a) == 'string' and a == b, a) end
same('from_gbk', '你好', string.from_gbk, '\xc4\xe3\xba\xc3') same('from_gbk refused', 'nil|invalid gbk string', string.from_gbk, '\xff\xff')
-- the screen: read only
do
  local w, h = screen.size() local c = screen.get_color(1, 1)
  check('is_colors, same colour', screen.is_colors({ { 1, 1, c } }) == true) check('is_colors, degree below 0: anything goes', screen.is_colors({ { 1, 1, c ~ 0x404040 } }, -1) == true)
  local a, b = screen.image(-5, -5, 10, 20):size() check('screen.image, region cut off', a == 11 and b == 21, tostring(a) .. 'x' .. tostring(b))
  same('screen.image(1.5)', "bad argument #1(left) to 'screen.image' (opt.integer expected, got float)", screen.image, 1.5)
  check('screen.get_color outside', screen.get_color(w, h) == 0 and screen.get_color(-1, -1) == 0)
end
-- pictures made here
do
  local big = image.new(60, 50) local seed = 7 local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648 return seed // 65536 % n end
  for y = 0, 49 do for x = 0, 59 do big:set_color(x, y, rnd(1 << 24)) end end local part = big:crop(20, 15, 32, 25)
  local x, y = big:find_image(part) check('find_image', x == 20 and y == 15, tostring(x) .. ',' .. tostring(y))
  x, y = big:find_image(part, 95, 20, 15, 31, 24) check('find_image, region too small', x == -1 and y == -1, tostring(x) .. ',' .. tostring(y))
  local m = image.new(4, 1) for i, c in ipairs { 0, 0x202020, 0x808080, 0xffffff } do m:set_color(i - 1, 0, c) end m:binaryzation('000000-303030') local t = {} for i = 0, 3 do t[i + 1] = ('%06x'):format((m:get_color(i, 0))) end
  check('binaryzation', table.concat(t, ' ') == 'ffffff ffffff 000000 000000', table.concat(t, ' '))
end
-- one-time codes, text, tasks
same('totp', '050147', utils.totp_next, 0, 'otpauth://totp?secret=JBSWY3DP') same('totp, space in the address', 'nil|invalid otpauth totp url', utils.totp_next, 0, 'otpauth://totp/a b?secret=JBSWY3DP') same('totp, short secret', '328482', utils.totp_next, 0, 'otpauth://totp/a?secret=J')
check('path_components', getmetatable(path_components('a/b')) == json.array_mt)
same('timer_start, text', "bad argument #1(time) to 'thread.timer_start' (number expected, got string)", thread.timer_start, '1', function() end)
do -- rows of read text: a list for json.encode that carries the whole text too
  local im = image.new_text_image('Hello 42', { size = 60, color = 0x000000, back_color = 0xffffff, back_alpha = 255 }) local ok, t, rows = pcall(im.ocr_text, im)
  check('ocr_text rows', ok and type(rows) == 'table' and getmetatable(rows) == json.array_mt and rows.text == t and json.encode(rows):sub(1, 1) == '[' and (rows[1] == nil or getmetatable(rows[1]) == nil), tostring(t))
  local js = require('jscore').context() js:eval("globalThis.R = ''; createCanvas(20, 20).getContext('2d').ocr_text().then(r => { R = JSON.stringify(r) })") for _ = 1, 30 do sys.msleep(200) if js:eval('R'):to_string() ~= '' then break end end
  local got = js:eval('R'):to_string() check('ocr_text in JavaScript', got == '["",[]]', got)
end
print(('behav2_check: %d OK, %d FAIL'):format(good, bad))
