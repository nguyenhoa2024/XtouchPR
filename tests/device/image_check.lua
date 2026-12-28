-- Run inside the app on the phone. Prints "PASS name", "FAIL name: reason" or "INFO name: value". Reads the screen once, writes two files in log/ and removes them; changes no setting, touches nothing.
-- Numbers marked "observed" are what the original answered on an iPhone 6s (750 x 1334, iOS 15.8.8).
local pass, fail = 0, 0
local function check(name, f) local ok, e = pcall(f) if ok then pass = pass + 1 print('PASS ' .. name) else fail = fail + 1 print('FAIL ' .. name .. ': ' .. tostring(e)) end end
local function eq(a, b, what) if a ~= b then error((what or 'value') .. ' ' .. tostring(a) .. ', expected ' .. tostring(b), 2) end end
local function near(a, b, d, what) if type(a) ~= 'number' or math.abs(a - b) > d then error((what or 'value') .. ' ' .. tostring(a) .. ', expected about ' .. tostring(b), 2) end end
local function time(name, n, f) local best = 1e9 for _ = 1, n do local t = os.clock() f() best = math.min(best, os.clock() - t) end print(('INFO %s: %.1f ms'):format(name, best * 1000)) end
local PNG, JPG = XXT_HOME_PATH .. '/log/image_check.png', XXT_HOME_PATH .. '/log/image_check.jpg'

-- codecs
check('png round trip', function()
  local a = image.new(4, 1) a:set_color(0, 0, 0x4080c0) a:set_color(1, 0, 0x102030, 255) a:set_color(2, 0, 0x204060, 128) a:save_to_png_file(PNG) local b = assert(image.load_file(PNG)) eq(b:width(), 4)
  eq((b:get_color(0, 0)), 0x4080c0) eq((b:get_color(1, 0)), 0x102030) eq(select(2, b:get_color(2, 0)), 128, 'alpha') near(b:get_color(2, 0) & 255, 0x60, 2, 'blue') eq(select(2, b:get_color(3, 0)), 0, 'alpha') local c = assert(image.load_data(a:png_data())) eq((c:get_color(0, 0)), 0x4080c0)
end)
check('jpeg', function() local a = image.new(16, 16) a:replace_color(0, 0xff808080) local d = a:jpeg_data(0.9) eq(d:sub(1, 2), '\xff\xd8') a:save_to_jpeg_file(JPG, 0.5) eq(assert(image.load_file(JPG)):width(), 16) eq(#a:jpeg_data(5) > 0, true) end)
check('missing file', function() local a, e = image.load_file(XXT_HOME_PATH .. '/log/image_check_none.png') eq(a, nil) eq(e, 'image.load_file: no such file or directory.') eq(select(2, image.load_data('abc')), 'image.load_data: invalid image data.') end)
os.remove(PNG) os.remove(JPG)
-- text: sizes observed
for _, t in ipairs { { 'Hello', { }, 46, 23 }, { 'Hello', { size = 40 }, 92, 45 }, { 'Hello', { size = 12 }, 28, 14 }, { 'Hello', { size = 30, font = 'Helvetica' }, 69, 35 }, { 'Hello\nWorld', { }, 52, 45 } } do check(('text %d x %d'):format(t[3], t[4]), function() local w, h = image.new_text_image(t[1], t[2]):size() eq(w, t[3], 'width') eq(h, t[4], 'height') end) end
check('text pixels', function() local i = image.new_text_image('HI', { size = 40, color = 0xff0000 }) eq(select(2, i:get_color(0, i:height() - 1)), 0, 'background alpha') assert(i:find_color(0xff0000) >= 0, 'no red pixel') i = image.new_text_image('HI', { size = 40, back_color = 0x00ff00, back_alpha = 255 }) eq((i:get_color(0, i:height() - 1)), 0x00ff00) end)
check('text unknown font', function() eq(image.new_text_image('x', { font = 'NoSuchFont' }):width(), 0) end)
-- Vision
local function sheet(text) local t = image.new_text_image(text, { size = 40, color = 0 }) local w, h = t:size() local s = image.new(w + 80, h + 80) s:replace_color(0, 0xffffffff) return s:draw_image(t, { left = 40, top = 40 }) end
check('apple_ocr', function() local s, d = sheet('Hello 123') s, d = s:apple_ocr() assert(s and s:find('123'), tostring(s) .. ' ' .. tostring(d)) eq(d.text, s) assert(d[1].x and d[1].w and d[1].confidence, 'details') end)
-- Paddle: the models inside the application or those in 1ferver/models
check('paddle', function()
  for _, f in ipairs { function(s) return s:paddle_ocr() end, function(s) return s:ocr_text { engine = 'paddle' } end, function(s) return s:ocr_text { engine = 'paddle', lang = 'ppocr_ch' } end, function(s) return require('image.cv').paddle_ocr(s) end } do
    local s, d = f(sheet('LOGIN 2026')) assert(s and s:gsub(' ', '') == 'LOGIN2026\t', tostring(s)) eq(d.text, s) eq(#d, 1) assert(d[1].confidence > 90 and d[1].x > 25 and d[1].x < 50 and d[1].y > 30 and d[1].y < 60, 'place') end
  local ok, e = pcall(function() local s = sheet('x'):ocr_text { engine = 'paddle', lang = 'cb_none' } return s end) assert(not ok and e:find("':ocr_text' ':ocr_text' paddle engine model not found `", 1, true), e)
  ok, e = pcall(function() local s = screen.ocr_text(0, 0, 9, 9, { engine = 'paddle', lang = 'zz' }) return s end) assert(not ok and e:find("screen.ocr_text 'screen.ocr_text' paddle engine model not found `", 1, true), e)
end)
-- Tesseract: letters, places and confidences recorded in the original with the same picture
check('tesseract', function()
  local i = image.new_text_image('Hello 123', { size = 40, color = 0, back_color = 0xffffff, back_alpha = 255 }) local s, d = i:ocr_text('eng') eq(s, 'Hello 123\n\n') eq(d.text, 'Hello123') eq(#d, 8) for k, v in ipairs { { 3, 8, 23, 29 }, { 29, 16, 20, 21 }, { 54, 8, 3, 29 }, { 63, 8, 3, 29 }, { 69, 16, 20, 21 }, { 106, 8, 11, 29 }, { 125, 8, 19, 29 }, { 148, 8, 18, 29 } } do
    for n, f in ipairs { 'x', 'y', 'w', 'h' } do eq(d[k][f], v[n], f .. ' of letter ' .. k) end near(d[k].confidence, k < 6 and 87.1263504 or 87.2021942, 0.001, 'confidence') end
  eq((i:ocr_text { white_list = '0123456789' }), '1116110 123\n\n') eq((i:tess_ocr()), s) eq((i:ocr_text { engine = 'tesseract', black_list = 'lo' }), 'He||0 123\n\n') local ok, e = pcall(i.ocr_text, i, 'xx') eq(ok, false) assert(e:find('/tessdata/xx.traineddata` failed', 1, true), e)
  time('tesseract, one line', 5, function() i:ocr_text('eng') end) time('tesseract, whole screen', 2, function() screen.ocr_text(0, 0, 0, 0, 'eng') end)
end)
check('ocr_text languages', function() assert(#image.vision_supported_recognition_languages() >= 8, 'languages') local s = sheet('Hello 123'):ocr_text({ engine = 'apple', lang = 'en-US', white_list = '0123456789' }) assert(s:find('123'), s) end)
check('qr', function() local q = utils.qr_encode('xin chào 123') q:replace_color(0x00000000, 0xffffffff) eq(q:qr_decode(), 'xin chào 123') eq(q:qr_scan()[1].result, 'xin chào 123') eq(q:qr_scan()[1].type, 'QRCODE') eq(#sheet('x'):qr_scan(), 0) end)
check('detect_rectangles', function() local i = image.new(300, 300) i:replace_color(0, 0xffffffff) for y = 80, 219 do for x = 60, 239 do i:set_color(x, y, 0) end end local r, d = i:detect_rectangles() eq(#r, 1, 'places') for k, v in ipairs { 59.47, 80.10, 239.94, 79.91, 59.48, 219.83, 239.96, 219.92 } do near(r[1][k], v, 0.05, 'corner number ' .. k) end assert(d[1].bounding_box, 'details') end)      -- observed: top left, top right, bottom left, bottom right
check('register_translation', function() local a, b = image.new(128, 128), image.new(128, 128) a:replace_color(0, 0xff000000) b:replace_color(0, 0xff000000) for y = 40, 69 do for x = 40, 79 do a:set_color(x, y, 0xffffff) b:set_color(x + 5, y + 3, 0xffffff) end end local r = a:apple_register_translation(b) eq(r.tx, -5.0, 'tx') eq(r.ty, 3.0, 'ty') eq(r.dx, r.tx) eq(r.confidence, 100.0) eq(r.width, 128) end)      -- observed
-- Core Graphics
check('cgimage', function() local a = image.new(3, 2) a:set_color(1, 1, 0x4080c0) local g = a:new_cgimage() local b = assert(image.load_cgimage(g)) image.release_cgimage(g) eq((b:get_color(1, 1)), 0x4080c0) eq(b:width(), 3) end)
check('uiimage', function() local a = image.new(3, 2) a:set_color(1, 1, 0x4080c0) local u = a:new_uiimage() local b = assert(image.load_uiimage(u)) image.release_uiimage(u) eq((b:get_color(1, 1)), 0x4080c0) eq(select(2, image.load_uiimage()), 'image.load_uiimage: invalid UIImage.') end)
-- screen: everything on one kept frame
check('screen', function()
  local w, h = screen.size() screen.keep() local ok, e = pcall(function()
    eq(screen.is_kept(), true) local im = screen.image() eq(im:width(), w) eq(im:height(), h) local c = screen.get_color(100, 100) eq((im:get_color(100, 100)), c) eq(screen.is_colors({ { 100, 100, c }, { w, h, 0 } }), true, 'is_colors') eq(screen.get_color(w + 5, 5), 0)
    local x, y = screen.find_color({ { 0, 0, c } }, 100, 100, 100, 100, 100) eq(x, 100) eq(y, 100) eq(screen.image(-10, 20, 30, 50):width(), 31) eq(screen.image(30, 50, 10, 20):width(), 21)
    local tile = im:crop(w // 2, h // 2, w // 2 + 39, h // 2 + 39) local fx, fy = screen.find_image(tile) eq((im:crop(fx, fy, fx + 39, fy + 39):get_color(20, 20)), (tile:get_color(20, 20)), 'find_image')
    for o = 1, 3 do screen.init(o) local lw, lh = screen.image():size() eq(lw, o == 3 and w or h, 'width in orientation ' .. o) local rx, ry = screen.rotate_xy(100, 100, o) eq(screen.get_color(rx, ry), c, 'orientation ' .. o) end screen.init(0)
    local s, sh = screen.surfbytes(), h local row = #s // sh eq(select('#', screen.surfbytes()), 1, 'values') eq(#s, row * sh, 'bytes') local at = 100 * row + 400 + 1 eq(s:byte(at + 2) << 16 | s:byte(at + 1) << 8 | s:byte(at), c, 'BGRA') print('INFO surfbytes: ' .. #s .. ' (observed 4012672 on 750 x 1334)')
    time('get_color, kept, x1000', 3, function() for _ = 1, 1000 do screen.get_color(5, 5) end end) time('find_color, whole screen, no match', 3, function() screen.find_color({ { 0, 0, 0x123456 }, { 3, 0, 0x654321 }, { 0, 3, 0x123456 } }, 95) end)
    time('find_image 40 x 40, whole screen, found', 2, function() screen.find_image(tile) end) local other = tile:copy():turn_right() other:set_color(5, 5, 0xff00ff) time('find_image 40 x 40, turned', 2, function() screen.find_image(other) end) time('binaryzation, whole screen', 2, function() im:copy():binaryzation('808080-202020') end)
  end) screen.init(0) screen.unkeep() assert(ok, e) eq(screen.is_kept(), false)
  time('screen.image', 3, function() screen.image():destroy() end) time('screen.get_color', 3, function() screen.get_color(5, 5) end)
end)
check('capture2, capture3', function() eq(screen.capture2():width(), (screen.size())) eq((image.load_data(screen.capture3()):size()), (screen.size())) end)
check('image.cv', function()
  local cv = require('image.cv') local i = image.new(60, 40) i:replace_color(0, 0xff202020) i = cv.rectangle(i, 10, 8, 39, 27, 0xffffff, -1) local g = cv.cvt_color(i, 'rgba2gray') local c = cv.find_contours(cv.threshold(g, 100, 255), 'external') eq(#c, 1) eq(cv.contour_area(c[1]), 29.0 * 19)
  near(cv.mean(cv.gaussian_blur(g, 5, 5, 1.2))[1], cv.mean(g)[1], 1) local m = cv.min_max_loc(cv.match_template(i, i:crop(5, 5, 20, 20))) assert(m.max_val > 0.999, m.max_val) eq(m.max_loc.x, 5) cv.put_text(i, 'A', { x = 5, y = 38 }, 0, 0.5, 0xff0000) assert(cv.get_text_size('A', 0, 1).width > 5, 'text size')
end)
check('shapes', function()                                                                     -- observed
  local i = image.new(60, 40) i:replace_color(0, 0xffffffff) for y = 10, 25 do for x = 15, 40 do i:set_color(x, y, 0) end end local function list(l) local o = {} for k, c in ipairs(l) do local p = {} for j, q in ipairs(c) do p[j] = q.x .. ',' .. q.y end o[k] = '[' .. table.concat(p, ' ') .. ']' end return table.concat(o, ' ') end
  eq(list(i:cv_to_shapes()), '[17,9 14,12 15,25 40,25 40,10 38,9]') eq(list(i:cv_to_shapes { closed = true, approx_epsilon = 5 }), '[15,10 15,25 40,25 40,10] [14,12 38,9 40,24 16,25]')
  local cv = require('image.cv') local r = cv.min_area_rect { { x = 0, y = 5 }, { x = 5, y = 0 }, { x = 10, y = 5 }, { x = 5, y = 10 } } eq(r.angle, 45.0) local c = cv.min_enclosing_circle { { x = 0, y = 0 }, { x = 10, y = 0 }, { x = 10, y = 10 }, { x = 0, y = 10 } } eq(c.center.x, 5.0) near(c.radius, 7.0711679, 1e-6, 'radius')
end)
check('dm_ocr options', function() local g = image.new(5, 3) g:replace_color(0, 0xff000000) for _, p in ipairs { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 2, 1 }, { 0, 2 }, { 1, 2 } } do g:set_color(p[1], p[2], 0xffffff) end local d = matrix_dict.load_string(g:to_matrix('B')) g:set_color(0, 0, 0) eq((g:dm_ocr(d)), '') eq((g:dm_ocr(d, { sim = 80 })), 'B') eq((g:dm_ocr(d, 80)), 'B') end)
check('ddddocr', function() local s = require('ddddocr').new():classification(sheet('AB12')) eq(s:upper(), 'AB12') end)
check('onnxruntime', function() local ort = require('onnxruntime') assert(ort.tensor('float32', { 2 }, { 1, 2 }), 'tensor') local v, e = ort.version() print('INFO onnxruntime: ' .. tostring(v or e)) end)
print(('image_check: %d PASS, %d FAIL'):format(pass, fail))
