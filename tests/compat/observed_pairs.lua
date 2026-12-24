-- { colour, offset } as the first argument of find_color, and the names in the messages of screen.*: recorded on the original (iPhone 6s, 24 Dec 2026).
local function eq(a, b, what) if a ~= b then error(('%s: got  %s\nwant %s'):format(what or '', tostring(a), tostring(b)), 2) end end
local im = image.new(60, 40) for y = 0, 39 do for x = 0, 59 do im:set_color(x, y, 0x808080) end end
for _, p in ipairs { { 10, 5, 0xff0000 }, { 20, 5, 0x00ff00 }, { 30, 10, 0x0000ff }, { 31, 10, 0xff0000 }, { 31, 11, 0x00ff00 }, { 5, 30, 0x00ff00 }, { 40, 30, 0x111111 }, { 41, 30, 0x131313 }, { 42, 30, 0x161616 }, { 50, 35, 0xf01010 } } do im:set_color(p[1], p[2], p[3]) end
local R = { 0xff0000, 0 }
for i, c in ipairs {
  { '10 5', R }, { '10 5', { 0xff0000, 0x00ff00 } }, { '20 5', { 0x00ff00, 0 } }, { '20 5', { 0x00ff00, 0, 0xff0000, 0 } }, { '41 30', { 0x141414, 0x010101 } }, { '41 30', { 0x141414, 0x020202 } }, { '40 30', { 0x141414, 0x030303 } }, { '0 0', { 0xffffff, 0xffffff } }, { '40 30', { 0x121212, 0x010101 } },
  { '31 10', R, 11, 0, 59, 39 }, { '10 5', R, 10, 5, 10, 5 }, { '31 10', R, 11 }, { '-1 -1', R, 0, 0, 9, 39 }, { '10 5', R, 0, 0, 0, 0 }, { '31 10', R, 0, 6 }, { '-1 -1', R, 59, 39, 11, 0 }, { '-1 -1', R, nil, 0, 0, 59, 39 }, { '-1 -1', R, 100, 11, 0, 59, 39 }, { '10 5', R, -5, -5, 100, 100 },
  { '10 5', { 0xff0000, 0, find_all = true } }, { '-1 -1', { 0x123456, 0, max_miss = 1 } }, { '10 5', { 0xff0000, 0, find_order = 5 } }, { '50 35', { 0xf00f0f, 0x010101 } }, { '10 5', { 0xff0000, '0' } }, { '10 5', { 0xff0000, 0, 'x' } }, { '-1 -1', { -1, 0 } }, { '10 5', { 0x1ff0000, 0 } }, { '0 0', { 0xff0000, -1 } }, { '10 5', { 0xff0000, 0x1000000 } }, { '-1 -1', { 0, 0xff000001 } }, { '0 0', { 0, 0xff808080 } },
} do local x, y = im:find_color(table.unpack(c, 2, 7)) eq(x .. ' ' .. y, c[1], i) end
local function why(f, ...) local ok, e = pcall(f, ...) assert(not ok) return e end
eq(why(im.find_color, im, { 0xff0000 }), "bad argument #-1 to '?' (number expected, got nil)") eq(why(im.find_color, im, { 1.5 }), "bad argument #-1 to '?' (number has no integer representation)") eq(why(im.find_color, im, { 0xff0000, {} }), "bad argument #-1 to '?' (number expected, got table)")
assert(why(im.find_color, im, { '0xff0000', 0 }):find("bad argument #2 to '?' (integer or table as {{x:integer", 1, true)) eq(why(im.find_color, im, R, 'x'), "bad argument #3 to '?' (number expected, got string)")
eq(why(screen.find_color, { 5 }), "bad argument #1 to '?' (number expected, got nil)") eq(why(screen.find_color, { 0xff0000, 1.5 }), "bad argument #1(color) to 'screen.find_color' (table as {color:integer[, color_offset:integer]} expected, got {[1] = 16711680,[2] = 1.5,})")
eq(why(screen.find_color, R, 'x'), "bad argument #2(left) to 'screen.find_color' (opt.integer expected, got string)") eq(why(screen.find_color, 1, 1, {}), "bad argument #3(left) to 'screen.find_color' (opt.integer expected, got table)")
eq(why(screen.find_color, { { 1, 1, 0xffffff } }, {}), "bad argument #2(color_sim) to 'screen.find_color' (opt.number expected, got table)") eq(why(screen.is_colors, { { 1, 1, 0xffffff } }, 'x'), "bad argument #2(color_sim) to 'screen.is_colors' (opt.number expected, got string)")
for got, a in pairs { table = { { 0, 0, 100, 100 } }, ['nil'] = { nil, n = 1 }, ['no value'] = {}, ['function'] = { function() end } } do eq(why(screen.ocr_text, table.unpack(a, 1, a.n or #a)), "bad argument #1(start_x) to 'screen.ocr_text' (number expected, got " .. got .. ')') end
eq(why(screen.ocr_text, 0, 0, 100), "bad argument #4(end_y) to 'screen.ocr_text' (number expected, got no value)")
local some, png = pcall(screen.capture3, 1, 'x') if some then eq(png:sub(2, 4), 'PNG') end
