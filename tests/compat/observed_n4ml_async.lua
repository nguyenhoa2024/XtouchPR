-- Pictures: `async` gives a request (names, words and numbers of results of the original, 24 Dec 2026). Without Vision here only the object itself can be looked at.
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local P = image.new(20, 10) for name, how in pairs { detect_rectangles = { async = true }, apple_ocr = { async = 1 }, ocr_text = { engine = 'apple', async = true } } do
  local r = P[name](P, how) eq(type(r), 'userdata', name) eq(tostring(r):match '^userdata: ', 'userdata: ') eq(r:is_done(), true) eq(r.is(r), true) eq(r.is(5), false) eq(r:is(), true) eq(r.cancel, nil) eq(select('#', r:destroy()), 0)
  local e = select(2, pcall(function() return r:results() end)) assert(e:find(("calling 'results' on bad self (the %s_request_object has been destroyed)"):format(name == 'ocr_text' and 'apple_ocr' or name), 1, true), e) r:destroy()
end
for _, v in ipairs { 1, 'x', false } do assert(type((P:detect_rectangles { async = v })) ~= 'userdata', 'only true counts there') end for _, v in ipairs { 'x', false, 0 } do assert(type((P:apple_ocr { async = v })) ~= 'userdata') end
-- captcha helpers without their models
local dd, cr = require 'ddddocr', require 'captcha_recognizer' local function why(f, ...) local ok, e = pcall(f, ...) eq(ok, false) return (tostring(e):gsub('^.-:%d+: ', '')) end
eq(why(dd.new, 5), 'ddddocr.new 期望 table 参数') eq(why(dd.new, { det = true }), 'resource not found: common_det.onnx') eq(why(dd.new, { import_onnx_path = '/no.onnx' }), '自定义 OCR 模型必须同时提供 charsets_path') eq(why(dd.new, { import_onnx_path = '/no.onnx', charsets_path = '/no.json' }), 'resource not found: /no.onnx') eq(why(dd.new, { use_gpu = true }):sub(1, 7), 'use_gpu') eq(tostring(dd.new { ocr = false }), 'ddddocr{slide}') eq(why(function() dd.new({ ocr = false }):classification(P) end), '当前识别类型不支持文字识别')
eq(why(cr.new, 5), 'captcha_recognizer.new 期望 table 参数') eq(why(cr.new), '未找到 slider.onnx，请通过 model_path 或 model_dir 指定模型路径') eq(why(cr.new, { model_path = '/no.onnx' }), '模型文件不存在: /no.onnx')
