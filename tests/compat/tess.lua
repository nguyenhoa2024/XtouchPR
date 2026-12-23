-- Arguments of ocr_text and tess_ocr as observed in the original, and what stays with Vision. The answers of Tesseract itself: tests/tess (needs the library; this file runs with and without it).
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or not tostring(e):find(want, 1, true) then error(tostring(e) .. ' ~= ' .. want, 2) end end
local i = image.new(8, 8)
for _, v in ipairs { true, false, next } do err(("bad argument #1(lang) to ':ocr_text' (opt.string.table expected, got %s)"):format(type(v)), i.ocr_text, i, v) end
err("bad argument #2(binopt) to ':ocr_text' (opt.number.string.table.boolean expected, got function)", i.ocr_text, i, 'eng', next)
for _, o in ipairs { false, 'eng', 'xx', {}, { engine = 'apple' } } do for _, v in ipairs { '', 'x', 'ffd020', 'ffd020-303030,', '0xffd020-0x303030', 'ffd020-303030;000000-101010' } do
  err(("bad argument #2(binopt) to ':ocr_text' (string as `XXXXXX-XXXXXX,...` expected, got `%s`)"):format(v), i.ocr_text, i, o or nil, v) end end
err("bad argument #1(lang)", i.ocr_text, i, true, next)                          -- the first wrong one is named
-- lists that are no text have no effect and raise nothing
for _, v in ipairs { 123, true, { '1' } } do assert(pcall(i.ocr_text, i, { engine = 'apple', white_list = v, black_list = v })) end
i:destroy()
