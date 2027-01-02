-- The quick ways of picture work (Lua/compat/image_cv_fast.h, iOS/ShapeCore.h, turns that wait, the dictionary reader) against what the plain ways gave before: each line below is a digest made with the
-- engine before they came in. The sizes are large enough for several parts, and odd enough for rows and columns that are left over.
local cv, image = require 'image.cv', require 'image'
local seen = {}
local function is(name, v)                                                       -- notes what came out; compared by groups, the first two words of the name, at the end
  local s = type(v) == 'string' and v or nil
  if not s then if v.to_image then s = ('%d %d %d %s '):format(v:rows(), v:cols(), v:channels(), v:depth()) .. v:bytes() else local w, h = v:size() s = w .. ' ' .. h .. ' ' .. v:cv_to_mat():bytes() end end
  local k = name:match '^%S+ ?%S*' seen[k] = seen[k] or {} table.insert(seen[k], name .. ' ' .. s:md5())
end
local seed = 7
local function noise(n, f) local t = {} for i = 1, n do seed = (seed * 1103515245 + 12345) & 0x7fffffff t[i] = string.char(f and f(seed >> 12) or seed >> 12 & 255) end return table.concat(t) end
local function tile(m, w, h) return cv.copy_make_border(m, 0, h - m:rows(), 0, w - m:cols(), 'wrap') end
local small = cv.mat.from_bytes(61, 67, 'uint8c4', noise(61 * 67 * 4))
local C4, W, H = tile(small, 1111, 1303), 1111, 1303
local C3, C1 = cv.merge { cv.extract_channel(C4, 0), cv.extract_channel(C4, 1), cv.extract_channel(C4, 2) }, cv.extract_channel(C4, 1)
local S4, S3, S1 = small, C3:crop(3, 5, 53, 47), C1:crop(3, 5, 53, 47)
local art = cv.mat.zeros(H, W, 'uint8')                                       -- shapes for edges and outlines
for i = 0, 239 do local x, y = i * 137 % 1090, i * 211 % 1290 if i % 3 == 0 then art = cv.rectangle(art, x, y, x + 9 + i % 31, y + 5 + i % 17, 90 + i % 160, i % 2 == 0 and -1 or 1) elseif i % 3 == 1 then art = cv.circle(art, x, y, 4 + i % 19, 255, i % 2 == 0 and -1 or 2) else art = cv.line(art, x, y, (x + 90) % 1110, (y + 41) % 1300, 200, 1 + i % 2) end end
local function outlines(l) local o = {} for i, c in ipairs(l) do local p = {} for k, q in ipairs(c) do p[k] = q.x .. ',' .. q.y end o[i] = table.concat(p, ' ') end return #l .. '|' .. table.concat(o, '|') end
local function picture(w, h, clear) local b = noise(w * h * 4, nil) if not clear then b = b:gsub('(...).', '%1\255') end local p = cv.mat.from_bytes(h, w, 'uint8c4', b):to_image() if clear then for y = 0, h - 1, 3 do for x = 0, w - 1, 2 do p:set_color(x, y, p:get_color(x, y) & 0xffffff, (x * 7 + y * 13) & 255) end end end return p end

local KINDS = { 'binary', 'binary_inv', 'trunc', 'tozero', 'tozero_inv' }
for _, k in ipairs(KINDS) do for _, t in ipairs { -5, -0.5, 0, 99.5, 127, 254, 255, 300 } do for _, top in ipairs { 255, 77.5, -3, 900 } do is(('threshold %s %s %s'):format(k, t, top), (cv.threshold(S3, t, top, k))) end end is('threshold large ' .. k, (cv.threshold(C4, 130, 255, k))) end
is('threshold float', (cv.threshold(S1:astype 'float32', 99.5, 7.25, 'binary'))) is('threshold otsu', (cv.threshold(C1, 0, 255, 'otsu')))
for n, m in pairs { S4 = S4, S3 = S3, S1 = S1, C4 = C4, C3 = C3, C1 = C1 } do
  local pair = {} is('to_image ' .. n, m:to_image())
  if n ~= 'S1' and n ~= 'C1' then is('gray ' .. n, cv.cvt_color(m, 'bgr2gray')) is('gray2 ' .. n, cv.cvt_color(m, 'rgb2gray')) end
  local big = n:sub(1, 1) == 'C'
  for _, s in ipairs(big and { { W // 2, H // 2 }, { 1500, 1400 }, { 301, 977 } } or { { 20, 20 }, { 33, 91 }, { 1, 1 }, { 200, 7 } }) do for _, how in ipairs { 'linear', 'cubic', 'lanczos4', 'area', 'nearest' } do is(('resize %s %dx%d %s'):format(n, s[1], s[2], how), cv.resize(m, s[1], s[2], how)) end end
  for _, b in ipairs(big and { 'reflect101' } or { 'reflect101', 'reflect', 'replicate', 'constant' }) do
    for _, k in ipairs(big and { 3, 5, 21 } or { 1, 3, 5, 7, 9, 31, 33 }) do is(('gaussian %s %s %d'):format(n, b, k), cv.gaussian_blur(m, k, k, 0, 0, b)) is(('blur %s %s %d'):format(n, b, k), cv.blur(m, k, { border_type = b })) end
    is(('gaussian %s %s wide'):format(n, b), cv.gaussian_blur(m, 7, 3, 1.7, 0.9, b))
    for _, k in ipairs { 1, 3, 5, 7 } do for _, d in ipairs { 'int16', 'uint8', 'float32' } do is(('sobel %s %s %d %s'):format(n, b, k, d), cv.sobel(m, 1, 0, { ddepth = d, ksize = k, border_type = b })) is(('sobel y %s %s %d %s'):format(n, b, k, d), cv.sobel(m, 0, 1, { ddepth = d, ksize = k, scale = 0.5, delta = 3, border_type = b })) end end
    is(('scharr %s %s'):format(n, b), cv.scharr(m, 1, 0, { border_type = b })) is(('laplacian %s %s'):format(n, b), cv.laplacian(m, { ksize = 3, border_type = b }))
  end
end
is('resize exact half', cv.resize(C4:crop(0, 0, 1109, 1301), 555, 651)) is('resize exact half 3', cv.resize(C3:crop(0, 0, 1109, 1301), 555, 651)) is('resize exact half 1', cv.resize(C1:crop(0, 0, 1109, 1301), 555, 651))
is('adaptive', cv.adaptive_threshold(art, 255, 'mean', 'binary', 11, 2)) is('adaptive g', cv.adaptive_threshold(art, 255, 'gaussian', 'binary', 11, 2))

local soft = cv.gaussian_blur(art, 5, 5, 0, 0)
for _, l in ipairs { { 50, 150 }, { 150, 50 }, { 0, 0 }, { 400, 1200 }, { 12.5, 99.25 } } do for n, m in pairs { art = art, soft = soft, noise = S1, large = C1, three = S3 } do is(('canny %s %s %s'):format(n, l[1], l[2]), cv.canny(m, l[1], l[2])) end end
for _, s in ipairs { { 1, 1 }, { 1, 9 }, { 9, 1 }, { 2, 2 }, { 3, 40 }, { 17, 3 } } do is(('canny %dx%d'):format(s[1], s[2]), cv.canny(C1:crop(7, 7, 6 + s[1], 6 + s[2]), 30, 90)) end
local edges = cv.canny(art, 50, 150) assert(cv.count_non_zero(edges) > 5000 and #cv.find_contours(edges, 'list', 'none') > 100)
for _, mode in ipairs { 'external', 'list', 'ccomp', 'tree' } do for _, how in ipairs { 'none', 'simple' } do
  is(('contours %s %s art'):format(mode, how), outlines(cv.find_contours(art, mode, how))) is(('contours %s %s edges'):format(mode, how), outlines(cv.find_contours(edges, mode, how))) is(('contours %s %s noise'):format(mode, how), outlines(cv.find_contours(cv.threshold(S1, 120, 255), mode, how))) end end
for _, s in ipairs { { 1, 1 }, { 1, 9 }, { 9, 1 }, { 8, 8 }, { 7, 17 }, { 16, 2 } } do is(('contours %dx%d'):format(s[1], s[2]), outlines(cv.find_contours(cv.threshold(C1:crop(7, 7, 6 + s[1], 6 + s[2]), 99, 255), 'list', 'none'))) end

-- pictures: turns, binary pictures, sizes
local P, Q = C4:to_image(), { full = picture(37, 23), clear = picture(37, 23, true), line = picture(1, 9), flat = picture(9, 1) }
for n, p in pairs(Q) do
  local turn = { l = 'turn_left', r = 'turn_right', h = 'turn_upsidedown', u = 'turn_upondown' }
  for _, way in ipairs { 'l', 'r', 'h', 'u', 'll', 'rr', 'lr', 'lh', 'rh', 'hh', 'rrr', 'lll', 'llll', 'uh', 'lu', 'rrh' } do
    local a = p:copy() for c in way:gmatch '.' do a[turn[c]](a) end local w, h = a:size() local o = { w, h, a:width(), a:height() }
    for y = 0, h - 1 do for x = 0, w - 1 do local c, k = a:get_color(x, y) o[#o + 1] = c o[#o + 1] = k or '-' end end is('turn colors ' .. n .. ' ' .. way, table.concat(o, ' ')) is('turn bytes ' .. n .. ' ' .. way, a) is('turn again ' .. n .. ' ' .. way, a:copy())
    a = p:copy() for c in way:gmatch '.' do a[turn[c]](a) end a:set_color(0, 0, 0x123456) is('turn set ' .. n .. ' ' .. way, a)
    a = p:copy() for c in way:gmatch '.' do a[turn[c]](a) end is('turn crop ' .. n .. ' ' .. way, a:copy(0, 0, (w + 1) // 2, (h + 1) // 2)) is('turn resize ' .. n .. ' ' .. way, a:cv_resize_copy(w * 2, h + 3))
    a = p:copy() for c in way:gmatch '.' do a[turn[c]](a) end a:destroy() assert(a:is_destroyed())
    a = p:copy() for c in way:gmatch '.' do a = a:copy() a[turn[c]](a) end is('turn copies ' .. n .. ' ' .. way, a:copy()) a[turn.l](a) is('turn more ' .. n .. ' ' .. way, a)      -- copies made between two turns
  end
  for _, s in ipairs { { 18, 11 }, { 74, 46 }, { 5, 90 } } do is(('image resize %s %dx%d'):format(n, s[1], s[2]), p:resize_copy(s[1], s[2])) is(('image cv_resize %s %dx%d'):format(n, s[1], s[2]), p:cv_resize_copy(s[1], s[2])) end
  for _, t in ipairs { -1, 0, 1, 100, 127, 200, 255, 256 } do local a = p:copy() a:cv_binaryzation(t) is('image cv_binaryzation ' .. n .. ' ' .. t, a) end
  local a = p:copy() a:binaryzation { { 0x404040, 0x404040 } } is('image binaryzation ' .. n, a) is('image to mat ' .. n, cv.from_image(p))
end
for _, way in ipairs { 'turn_left', 'turn_right', 'turn_upondown' } do local a = P:copy() a[way](a) is('large ' .. way, a) end
is('large half', P:resize_copy(555, 651)) is('large up', P:resize_copy(1400, 1500)) is('large cv half', P:cv_resize_copy(555, 651)) is('large cv up', P:cv_resize_copy(1400, 1500)) is('large mat', cv.from_image(P))
do local a = P:copy() a:cv_binaryzation(120) is('large cv_binaryzation', a) local b = P:copy() b:binaryzation { { 0x404040, 0x404040 } } is('large binaryzation', b) end

-- reading with a dictionary: glyphs of different sizes, several similarities, noise
local glyphs, lines = {}, {}
for i = 1, 40 do local w, h = 3 + i % 9, 5 + i % 6 local g, b = image.new(w, h), noise(w * h) for k = 1, w * h do if b:byte(k) > 120 then g:set_color((k - 1) % w, (k - 1) // w, 0xffffff) end end glyphs[i] = g lines[i] = g:to_matrix(string.char(64 + i)) end
local dict, page = matrix_dict.load_string(table.concat(lines, '\n')), image.new(640, 480)
for i = 0, 299 do local g = glyphs[i * 7 % 40 + 1] page:draw_image(g, i % 30 * 21 + i % 3, i // 30 * 46 + i % 5) end
local specks = page:copy() for i = 1, 4000 do seed = (seed * 1103515245 + 12345) & 0x7fffffff local x, y = (seed >> 8) % 640, (seed >> 4) % 480 specks:set_color(x, y, seed & 1 == 0 and 0xffffff or 0) end
for n, p in pairs { page = page, specks = specks } do for _, s in ipairs { 100, 98, 95, 90, 85, 75, 60 } do
  local function plain(...) local o = {} for i = 1, select('#', ...) do local v = select(i, ...) o[i] = type(v) == 'table' and '{' .. plain(table.unpack(v)) .. (v.word and ('%s %s %s %s %s %s %s'):format(v.word, v.x, v.y, v.w, v.h, v.line, v.sim) or '') .. '}' or tostring(v) end return table.concat(o, '~') end
  is(('dm_ocr %s %d'):format(n, s), plain(pcall(p.dm_ocr, p, dict, s))) is(('dm_find_str %s %d'):format(n, s), plain(pcall(p.dm_find_str, p, dict, 'GH', s))) is(('dm_ocr again %s %d'):format(n, s), plain(pcall(p.dm_ocr, p, dict, s))) end end
do local p = page:copy() local a = p:dm_ocr(dict) assert(#a > 250) for y = 0, 60 do for x = 0, 639 do p:set_color(x, y, 0) end end local b = p:dm_ocr(dict) assert(a ~= b and a == page:dm_ocr(dict), 'a changed picture is read anew') end
local WANT = {
  ['turn copies'] = '4a601d00fde1', ['turn more'] = '8ee7007c396b',
  ['adaptive'] = '94280b6fb511', ['adaptive g'] = '9d782b402a87', ['blur C1'] = '8a785a4e3f66', ['blur C3'] = '97b3bab9bcfb', ['blur C4'] = 'cd7279c4047c', ['blur S1'] = '96bb558c2e29',
  ['blur S3'] = '2202fbc1a1d5', ['blur S4'] = 'b92ead285c33', ['canny 17x3'] = '8f326654308f', ['canny 1x1'] = '6df0550e2a2e', ['canny 1x9'] = 'afb07224841e', ['canny 2x2'] = '5af02305cfd1',
  ['canny 3x40'] = '042ffa160c19', ['canny 9x1'] = 'fab9dad6ace3', ['canny art'] = 'fb9cc4fafccf', ['canny large'] = 'd5d07b9887bc', ['canny noise'] = '894b2c23f8b0',
  ['canny soft'] = 'dd683b18bf44', ['canny three'] = '51f7549be0e3', ['contours 16x2'] = '7a8b5d00a854', ['contours 1x1'] = '683e34c3d145', ['contours 1x9'] = '9f626a26b03c',
  ['contours 7x17'] = '4968ba988c8d', ['contours 8x8'] = 'c3c6ba2b5ddc', ['contours 9x1'] = 'b45da32bc6a1', ['contours ccomp'] = '5762d5bb283e', ['contours external'] = 'f30f7d2a8d2c',
  ['contours list'] = '7a449624a8d8', ['contours tree'] = '6eced1a2b951', ['dm_find_str page'] = '5f9e9e637540', ['dm_find_str specks'] = 'f558eeb1afef', ['dm_ocr again'] = '838707f8b991',
  ['dm_ocr page'] = '501bd42f3441', ['dm_ocr specks'] = 'aa009f7c2dd5', ['gaussian C1'] = '6c0ad7709207', ['gaussian C3'] = '148b604e2944', ['gaussian C4'] = '261632eed0a6',
  ['gaussian S1'] = '863da79b8bbe', ['gaussian S3'] = 'b31128abd948', ['gaussian S4'] = '996104f100e0', ['gray2 C3'] = 'd164036e4a90', ['gray2 C4'] = '48d3ca52e360',
  ['gray2 S3'] = '3437878d227b', ['gray2 S4'] = '3d56608fba73', ['gray C3'] = '4f8ed6919ba3', ['gray C4'] = '3714aa4b51d4', ['gray S3'] = '4d20d0a76565', ['gray S4'] = '907e7bf61a8c',
  ['image binaryzation'] = 'cbc14588d94b', ['image cv_binaryzation'] = '83dfd85a1271', ['image cv_resize'] = 'cc48b45f51e1', ['image resize'] = '088f4c561d1b', ['image to'] = '6db136318881',
  ['laplacian C1'] = '3a291a50cc77', ['laplacian C3'] = '06f36df026dd', ['laplacian C4'] = 'd3de804f0dda', ['laplacian S1'] = '50dab85f9f11', ['laplacian S3'] = '06caa3c32e41',
  ['laplacian S4'] = '1567649602ac', ['large binaryzation'] = '8729354dfb40', ['large cv_binaryzation'] = 'b8ca1386284a', ['large cv'] = 'eba72f95059e', ['large half'] = '07c6bf005c76',
  ['large mat'] = '252550cfc8c0', ['large turn_left'] = '3631c3ce4e4e', ['large turn_right'] = '63c0dd145ed5', ['large turn_upondown'] = '3343bc864fd6', ['large up'] = '3b05dd57103e',
  ['resize C1'] = '272f7da3aeec', ['resize C3'] = 'bac9c3e8653e', ['resize C4'] = '62e1c689f5e5', ['resize exact'] = '48340ebd5cf1', ['resize S1'] = '9b4e5dfbe8a5',
  ['resize S3'] = 'bd0e02887d53', ['resize S4'] = '4f04e973de78', ['scharr C1'] = 'f839e74bd017', ['scharr C3'] = 'e517fa0abe07', ['scharr C4'] = '4b9f7d86b074',
  ['scharr S1'] = '14bd2c228944', ['scharr S3'] = '73dc9d4ddd67', ['scharr S4'] = '27c4d2e06602', ['sobel C1'] = '064080c55749', ['sobel C3'] = '996a495bbc44', ['sobel C4'] = '9f1ba3bf88da',
  ['sobel S1'] = '2d29deba1b83', ['sobel S3'] = 'a194b49f545f', ['sobel S4'] = '07da66098473', ['sobel y'] = 'c1a0b53c7fda', ['threshold binary'] = '973c03f87b1f',
  ['threshold binary_inv'] = 'a4a5f8a56969', ['threshold float'] = 'd56f7d52744a', ['threshold large'] = '800554e9394f', ['threshold otsu'] = 'b5e7aeef9a29',
  ['threshold tozero'] = '90cd7e86c6ee', ['threshold tozero_inv'] = '626c2ec49f97', ['threshold trunc'] = '1ca2410284d6', ['to_image C1'] = 'a25de5397cb0', ['to_image C3'] = '733833b44aa4',
  ['to_image C4'] = '93debdf19981', ['to_image S1'] = '30dfcf0258ce', ['to_image S3'] = '28100cfd24eb', ['to_image S4'] = '4b8177f81a0f', ['turn again'] = '7577f3ed10ed',
  ['turn bytes'] = '5d3febc50b2b', ['turn colors'] = 'ce7ba86144c1', ['turn crop'] = 'c45742dc4679', ['turn resize'] = '5051a697318e', ['turn set'] = 'b1091c5cd080',
}
local bad, all = {}, {} for k, list in pairs(seen) do table.sort(list) local d = table.concat(list, '\n'):md5():sub(1, 12) all[#all + 1] = ("  ['%s'] = '%s',"):format(k, d) if WANT[k] ~= d then bad[#bad + 1] = k end end table.sort(all) table.sort(bad)
if MAKE then local f = io.open(MAKE, 'w') f:write(table.concat(all, '\n'), '\n') f:close() return end
for k in pairs(WANT) do assert(seen[k], k) end assert(#bad == 0, 'not as before: ' .. table.concat(bad, ', '))
