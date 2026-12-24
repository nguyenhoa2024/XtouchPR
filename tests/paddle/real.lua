-- What the original read in the pictures of tests/paddle/pictures.py on an iPhone 6s, 24 Dec 2026: text, x, y, width, height, confidence. The library computes some lines a little differently under qemu: 1 is allowed there.
local WANT = {
  a = { { 'HELLO123', 17, 35, 219, 39, 99.4572 } },
  b = { { 'The guick brown fox jumps over', 31, 22, 380, 24, 95.3432 }, { 'Price:$1,234.56（USD', 37, 112, 337, 30, 94.3329 }, { 'small text line number fou', 44, 196, 234, 22, 94.6284 }, { 'Login OK', 46, 290, 218, 50, 99.6908 }, { 'user@example.com', 58, 382, 277, 30, 99.6598 }, { '2026-12-2417:45', 66, 474, 318, 31, 99.3136 } },
  d = { { 'ROTATED TEXT', 54, 181, 304, 148, 97.3980 } },
  e = { { 'ROTATED TEXT', 220, 144, 46, 287, 97.5292 } },
  f = { { 'ROTATEDTEXT', 144, 240, 291, 33, 99.4923 } },
  g = { { '你好世界登录', 30, 41, 300, 50, 99.9283 }, { '验证码：8842', 28, 133, 232, 46, 99.9065 }, { '设置English混合', 30, 225, 245, 37, 96.3465 } },
  h = {  },
}
local cv = require 'image.cv' local function picture(n) local f = assert(io.open(os.getenv('MOC_PICTURES') .. '/' .. n, 'rb')) local w, h = f:read('n', 'n') f:read(1) local d = f:read('a') f:close() return (image.load_pixels_data(d, w, h, 4 * w)) end
local dir = os.getenv('MOC_PADDLE_MODELS') .. '/ppocr_ch/' local function open(o) local t = { det_path = dir .. 'det_opt.nb', cls_path = dir .. 'cls_opt.nb', rec_path = dir .. 'rec_opt.nb', dict_path = dir .. 'dict.txt', config_path = dir .. 'config.txt' } for k, v in pairs(o or {}) do t[k] = v end return cv.new_paddle_ocr(t) end
local seen, exact = 0, 0
local function same(name, list, want) assert(#list == #want, name .. ': ' .. #list .. ' lines') for i, w in ipairs(want) do local r = list[i] assert(r.text == w[1] and r.x == w[2] and r.y == w[3] and r.w == w[4] and r.h == w[5], ('%s %d: %s %d %d %d %d'):format(name, i, r.text, r.x, r.y, r.w, r.h)) assert(math.abs(r.confidence - w[6]) < 1, name .. i .. ': ' .. r.confidence) seen = seen + 1 if math.abs(r.confidence - w[6]) < 1e-3 then exact = exact + 1 end end end
local reader = open() assert(tostring(reader):find('^paddle_ocr_context: '))
for name, want in pairs(WANT) do local text, rows = picture(name):paddle_ocr() same(name, rows, want) local t = {} for i, w in ipairs(want) do t[i] = w[1] .. '\t' end assert(text == table.concat(t) and rows.text == text, name) end
assert(exact * 2 > seen, exact .. ' of ' .. seen .. ' scores are exact')
local a = picture 'a' same('a', reader:predict(a), WANT.a) same('a', select(2, a:ocr_text { engine = 'paddle' }), WANT.a) same('a full size', reader:predict(a, { downscale = 1 }), { { 'HELLO123', 23, 37, 214, 31, 99.0068 } }) same('a full size', open { downscale = 7 }:predict(a), { { 'HELLO123', 23, 37, 214, 31, 99.0068 } })
assert(#reader:predict(a, { downscale = 0 }) == 0) local ok, e = pcall(function() return reader:predict(a, { downscale = 'x' }) end) assert(not ok and e:find("bad argument #2 to 'predict' (field `downscale` must be a number)", 1, true), e) ok, e = pcall(function() return reader:predict() end) assert(not ok and e:find("bad argument #1 to 'predict' (image_object expected, got no value)", 1, true), e)
assert(reader:destroy() == nil) reader:destroy() ok, e = pcall(function() return reader:predict(a) end) assert(not ok and e:find("calling 'predict' on bad self (the paddle_ocr_context has been destroyed)", 1, true), e)
-- settings, and files that are no models: the library would end the process
local own = tostring(XXT_HOME_PATH) .. '/cb_paddle' local function write(s) local f = assert(io.open(own, 'wb')) f:write(s) f:close() return own end local f = assert(io.open(dir .. 'cls_opt.nb', 'rb')) local model = f:read('a') f:close()
ok, e = pcall(function() return open { config_path = write 'det_db_thresh 0.3' }:predict(a) end) assert(not ok and e:find('ppocr_predict: unkown error #2', 1, true), e)
same('f', open { config_path = write 'max_side_len 960\ndet_db_thresh 0.3\ndet_db_box_thresh 0.5\ndet_db_unclip_ratio 1.6' }:predict(picture 'f'), { { 'IXOE', 144, 240, 291, 33, 39.8403 } })
for i, s in ipairs { '', 'x', 'hello\n', model:sub(1, 25), model:sub(1, 26), model:sub(1, 200000), model:sub(1, 300000), model:sub(1, -2), model .. 'x', ('\0'):rep(100), ('\255'):rep(5000), '\2\0' .. ('\255'):rep(5000) } do local r, why = open { cls_path = write(s) } assert(r == false and why == 'new_paddle_ocr: an error occurred loading the model', i) end
os.remove(own) print(('%d lines like the original, %d of them with its exact score'):format(seen, exact))
