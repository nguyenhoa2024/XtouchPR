-- The same calls as on the original engine (iPhone 6s, iOS 15.8.8, version 1.3.8), and the lines it printed. Every line below has to appear again, in this order. Left out: calls that need the
-- phone's codecs, error texts that name the script, and known differences: image.new(w, h, bytes) and
-- draw_image(image, left, top) also accept what the original ignores, '0x' prefixes in binaryzation strings are understood, img:resize is not Core Graphics, get_color(-1, 0) is 0 instead of stray memory.
local floor = math.floor
local function isimg(v) local ok, r = pcall(image.is, v) return ok and r end
local function hash(im) local w, h = im:size() local s = 5381 local g = im.get_color
  for y = 0, h - 1 do for x = 0, w - 1 do local c, a = g(im, x, y) s = (s * 33 + c + (a or 0) * 16777216) & 0xffffffffffff end end return ('%012x'):format(s) end
local function num(v) if math.type(v) == 'integer' then return tostring(v) end if v ~= v then return 'nan' end if v == floor(v) and math.abs(v) < 1e15 then return ('%.1f'):format(v) end return ('%.5g'):format(v) end
local function ser(v, d) d = d or 0
  local t = type(v)
  if t == 'number' then return num(v) elseif t == 'string' then if #v > 400 then return ('<str %d>'):format(#v) end return ('%q'):format(v):gsub('\\\n', '\\n') .. ''
  elseif t == 'table' then if d > 4 then return '{...}' end
    local ks = {} for k in next, v do ks[#ks + 1] = k end table.sort(ks, function(a, b) local x, y = type(a), type(b) if x ~= y then return x < y end if x == 'number' or x == 'string' then return a < b end return tostring(a) < tostring(b) end)
    local o = {} for i, k in ipairs(ks) do if i > 40 then o[#o + 1] = '..' .. #ks break end if k == i then o[#o + 1] = ser(v[k], d + 1) else o[#o + 1] = (type(k) == 'string' and k or '[' .. ser(k, d + 1) .. ']') .. '=' .. ser(v[k], d + 1) end end
    return '{' .. table.concat(o, ',') .. '}'
  elseif isimg(v) then local ok, r = pcall(function() local w, h = v:size() return ('img %dx%d'):format(w, h) .. (w * h <= 40000 and ' ' .. hash(v) or '') end) return '<' .. (ok and r or 'img dead') .. '>'
  elseif t == 'userdata' or t == 'function' or t == 'thread' or t == 'cdata' then return '<' .. t .. ' ' .. (tostring(v):gsub('0x%x+', '')) .. '>' end
  return tostring(v)
end
local got = {}
local function out(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end local s = table.concat(t, '\t') if #s > 500 then local h = 0 for i = 1, #s do h = (h * 33 + s:byte(i)) & 0xffffffffffff end s = ('%s...%d %012x'):format(s:sub(1, 40), #s, h) end got[#got + 1] = s end
local function T(name, f, ...) local r = table.pack(pcall(f, ...)) local o = {} for i = 1, r.n do o[i] = ser(r[i]) end out(name .. '\t' .. table.concat(o, '\t')) end
local seed = 12345
local function rnd(n) seed = (seed * 1103515245 + 12345) & 0x7fffffff return (seed >> 8) % n end
seed = 12345
do
local function ramp(w, f) local im = image.new(w, 1) for x = 0, w - 1 do im:set_color(x, 0, f(x)) end return im end
local G = { ramp(256, function(x) return x << 16 end), ramp(256, function(x) return x * 0x010101 end), ramp(256, function(x) return x << 16 | (x // 2) << 8 end), ramp(256, function(x) return x end), ramp(256, function(x) return x << 8 end) }
local sims = { 1, 2, 10, 25, 33, 50, 66, 75, 80, 85, 90, 93, 95, 97, 98, 99, 100 }
local function span(im, fn) local n, lo, hi = 0, -1, -1 for x = 0, 255 do if fn(im, x) then n = n + 1 if lo < 0 then lo = x end hi = x end end return n .. ':' .. lo .. '-' .. hi end
for a = 0, 2 do for gi, im in ipairs(G) do
  local o = {} for _, s in ipairs(sims) do o[#o + 1] = span(im, function(m, x) return m:is_colors({ { x, 0, 0 }, csim_algorithm = a }, s) end) end out('is_colors alg', a, 'ramp', gi, table.concat(o, ' '))
  o = {} for _, s in ipairs(sims) do local r = im:find_color({ { 0, 0, 0, s }, csim_algorithm = a, find_all = true, max_results = 1000 }) o[#o + 1] = #r .. ':' .. (r[1] and r[1][1] or -1) .. '-' .. (r[#r] and r[#r][1] or -1) end out('find_color alg', a, 'ramp', gi, table.concat(o, ' '))
  o = {} for _, s in ipairs(sims) do local r = im:find_color({ { 0, 0, 0, -s }, csim_algorithm = a, find_all = true, max_results = 1000 }) o[#o + 1] = #r .. ':' .. (r[1] and r[1][1] or -1) .. '-' .. (r[#r] and r[#r][1] or -1) end out('find_color inv alg', a, 'ramp', gi, table.concat(o, ' '))
  o = {} for _, s in ipairs(sims) do local c = im:copy():binaryzation({ csim_mode = true, csim_algorithm = a, { 0, s } }) o[#o + 1] = span(c, function(m, x) return m:get_color(x, 0) == 0xffffff end) end out('binary alg', a, 'ramp', gi, table.concat(o, ' '))
end end
-- start colour other than black
for a = 0, 2 do local o = {} for _, s in ipairs(sims) do o[#o + 1] = span(G[2], function(m, x) return m:is_colors({ { x, 0, 0x804020 }, csim_algorithm = a }, s) end) end out('mid alg', a, table.concat(o, ' ')) end
local R = image.new(64, 64) for y = 0, 63 do for x = 0, 63 do R:set_color(x, y, (100 + rnd(56)) << 16 | (100 + rnd(56)) << 8 | (100 + rnd(56))) end end
T('R', function() return R end)
local function bits(fn) local s, n = 5381, 0 for y = 0, 63 do for x = 0, 63 do local b = fn(x, y) and 1 or 0 n = n + b s = (s * 33 + b) & 0xffffffffffff end end return n .. ':' .. ('%x'):format(s) end
for a = 0, 2 do for _, s in ipairs { 60, 70, 80, 85, 90, 95 } do
  out('rand', a, s, bits(function(x, y) return R:is_colors({ { x, y, 0x808080 }, csim_algorithm = a }, s) end), bits(function(x, y) return R:find_color({ { 0, 0, 0x808080, s }, csim_algorithm = a }, nil, x, y, x, y) ~= -1 end)) end end
for _, off in ipairs { 0x101010, 0x001020, 0xff101010, 0xff000001, 0xff000000, 0x1000000 } do
  T(('offset %x'):format(off), function() return bits(function(x, y) return R:find_color({ { 0, 0, { 0x808080, off } } }, x, y, x, y) ~= -1 end), bits(function(x, y) return R:is_colors({ { x, y, { 0x808080, off } } }) end) end) end
-- structure tests on a small palette image
local P = image.new(40, 30) for y = 0, 29 do for x = 0, 39 do P:set_color(x, y, ({ 0xff0000, 0x00ff00, 0x0000ff, 0xffffff })[1 + rnd(4)]) end end
T('P', function() return P end)
for o = 0, 9 do T('order ' .. o, function() return P:find_color({ { 0, 0, 0xff0000 }, { 1, 0, 0x00ff00 }, { 0, 1, 0x0000ff }, find_order = o }), P:find_color({ { 0, 0, 0xff0000 }, { 1, 0, 0x00ff00 }, { 0, 1, 0x0000ff }, find_order = o, find_all = true, max_results = 6 }) end) end
T('plain', P.find_color, P, 0x00ff00) T('plain sim', P.find_color, P, 0x00ff00, 90) T('plain region', P.find_color, P, 0x00ff00, 90, 5, 6, 20, 20) T('plain region noSim', P.find_color, P, 0x00ff00, 5, 6, 20, 20)
T('plain 3', P.find_color, P, 0, 255, 0) T('plain 4', P.find_color, P, 0, 255, 0, 0) T('plain none', P.find_color, P, 0x123456) T('plain neg', P.find_color, P, 0x00ff00, -50) T('plain str', P.find_color, P, '0x00ff00') T('plain flt', P.find_color, P, 65280.0) T('plain flt', P.find_color, P, 65280.5)
local A = { { 10, 10, 0xff0000 }, { 11, 10, 0x00ff00 }, { 10, 11, 0x0000ff } }
local function C(t, ...) local c = {} for k, v in pairs(A) do c[k] = v end for k, v in pairs(t) do c[k] = v end return c, ... end
T('abs', P.find_color, P, A) T('abs sim', P.find_color, P, A, 100) T('abs region', P.find_color, P, A, 100, 0, 0, 100, 100) T('region 4 args', P.find_color, P, A, 3, 4, 30, 20)
for _, r in ipairs { { 0, 0, 0, 0 }, { -5, -5, 200, 200 }, { 30, 25, 5, 5 }, { 39, 29, 39, 29 }, { 40, 30, 50, 50 }, { 100, 100, 200, 200 }, { 0, 0, 39, 29 }, { 0, 0, 40, 30 }, { 5, 5, 5, 5 }, { 5.7, 5.2, 20.9, 20.9 }, { 5, 5 }, { 5 }, { 5, 5, 20 }, { nil, nil, 20, 20 }, { -1, -1, -1, -1 }, { 0, 0, -1, -1 }, { 5, 0, 5, 29 } } do
  T('reg ' .. ser(r), P.find_color, P, A, 100, r[1], r[2], r[3], r[4]) T('regall ' .. ser(r), function() local t = P:find_color({ { 0, 0, 0xff0000 }, find_all = true, max_results = 1000 }, 100, r[1], r[2], r[3], r[4]) return #t, t[1], t[#t] end) end
T('miss1', P.find_color, P, C{ max_miss = 1 }) T('miss2', P.find_color, P, C{ max_miss = 2 }) T('miss3', P.find_color, P, C{ max_miss = 3 }) T('miss-1', P.find_color, P, C{ max_miss = -1 })
T('all', P.find_color, P, C{ find_all = true }) T('all1', P.find_color, P, C{ find_all = true, max_results = 1 }) T('all0', P.find_color, P, C{ find_all = true, max_results = 0 }) T('all-', P.find_color, P, C{ find_all = true, max_results = -1 }) T('all big', function() return #P:find_color({ { 0, 0, 0xffffff }, find_all = true, max_results = 5000 }) end) T('all def', function() return #P:find_color({ { 0, 0, 0xffffff }, find_all = true }) end) T('all none', P.find_color, P, { { 0, 0, 0x123456 }, find_all = true }) T('all 1', P.find_color, P, C{ find_all = 1 }) T('all0v', P.find_color, P, C{ find_all = 0 }) T('all missing', P.find_color, P, C{ max_results = 5 })
-- offsets leaving the image
T('edge right', P.find_color, P, { { 0, 0, P:get_color(39, 3) }, { 1, 0, 0xffffff } }, 100, 39, 3, 39, 3) T('edge miss', P.find_color, P, { { 0, 0, P:get_color(39, 3) }, { 1, 0, 0xffffff }, max_miss = 1 }, 100, 39, 3, 39, 3) T('edge inv', P.find_color, P, { { 0, 0, P:get_color(39, 3) }, { 1, 0, 0xffffff, -90 } }, 100, 39, 3, 39, 3) T('edge black', P.find_color, P, { { 0, 0, P:get_color(39, 3) }, { 1, 0, 0 } }, 100, 39, 3, 39, 3) T('edge black2', P.find_color, P, { { 0, 0, P:get_color(39, 3) }, { 1, 0, { 0, 0 } } }, 39, 3, 39, 3) T('edge invoff', P.find_color, P, { { 0, 0, P:get_color(39, 3) }, { 1, 0, { 0xffffff, 0xff000000 } } }, 39, 3, 39, 3)
T('is edge', P.is_colors, P, { { 40, 0, 0 } }) T('is edge2', P.is_colors, P, { { -1, 0, 0 } }) T('is edge white', P.is_colors, P, { { 40, 0, 0xffffff } }) T('is edge inv', P.is_colors, P, { { 40, 0, 0xffffff, -90 } }) T('is edge 1', P.is_colors, P, { { 40, 0, 0xffffff } }, 1)
T('repeat edge', P.find_color, P, { { 0, 0, 0xffffff }, { 0, 1, 0xffffff }, { 100, 0, 0xffffff } })
T('mix1', P.find_color, P, { { 0, 0, 0xff0000 }, { 1, 0, { 0x00ff00, 0 } } })
end
seed = 12345
do
local function pal(w, h, f) local im = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do im:set_color(x, y, f(x, y)) end end return im end
local P = pal(24, 18, function(x, y) return (x * 10) << 16 | (y * 14) << 8 | ((x * y) % 256) end)
local function px(im, ...) local o = {} for _, p in ipairs{ ... } do local c, a = im:get_color(p[1], p[2]) o[#o + 1] = ('%06x/%s'):format(c, tostring(a)) end return table.concat(o, ' ') end
T('P', function() return P, P:size() end)
-- creation
T('new', function() local a = image.new(3, 2) return a, px(a, { 0, 0 }, { 2, 1 }) end) T('new', image.new) T('new', image.new, 0, 5) T('new', image.new, -1, 5) T('new', image.new, 2.5, 5) T('new', image.new, '3', 5) T('new', image.new, 3) 
T('new 3arg', image.new, 1, 1, 'abcd') T('new col', function() return px(image.new(2, 2, 0xff0000), { 0, 0 }) end)
T('is', image.is, P) T('is', image.is, {}) T('type', image.type, P) T('type', image.type, 'x') T('type', image.type)
T('tostring', function() return (tostring(P):gsub('0x%x+', 'PTR')) end)
-- set_color
T('set alpha', function() local a = image.new(4, 1) a:set_color(0, 0, 0x80ff8040) a:set_color(1, 0, 0x00ffffff) a:set_color(2, 0, 0x01ffffff) a:set_color(3, 0, 0xffffffff) return px(a, { 0, 0 }, { 1, 0 }, { 2, 0 }, { 3, 0 }) end)
T('set ret', function() local a = image.new(1, 1) return a:set_color(0, 0, 5) == a end) T('set out', function() return image.new(1, 1):set_color(5, 5, 5) end) T('set neg', function() return px(image.new(1, 1):set_color(0, 0, -1), { 0, 0 }) end) T('set bad', P.set_color, P) T('set bad', P.set_color, P, 1) T('set bad', P.set_color, P, 1, 1) T('set bad', P.set_color, P, 1, 1, 'x') T('set flt', P.set_color, P:copy(), 1, 1, 1.5) T('set 4', function() return px(image.new(1, 1):set_color(0, 0, 0x112233, 128), { 0, 0 }) end)
T('set big', function() return px(image.new(1, 1):set_color(0, 0, 0x1ff112233), { 0, 0 }) end)
-- crop
for _, r in ipairs { {}, { 2, 3, 10, 9 }, { 10, 9, 2, 3 }, { -3, -3, 5, 5 }, { 5, 5, 100, 100 }, { 100, 100, 200, 200 }, { 0, 0, 0, 0 }, { 3, 3, 3, 3 }, { 5 }, { 5, 5 }, { 5, 5, 10 }, { 23, 17, 23, 17 }, { 24, 18, 24, 18 }, { -5, -5, -1, -1 }, { 0, 0, 24, 18 }, { 1.5, 1.5, 3.5, 3.5 } } do T('crop ' .. ser(r), P.crop, P, r[1], r[2], r[3], r[4]) end
T('copy', function() local c = P:copy() c:set_color(0, 0, 0xffffff) return c, P end)
-- turns
for _, m in ipairs { 'turn_left', 'turn_right', 'turn_upondown', 'turn_upsidedown' } do T(m, function() local c = P:copy() local r = c[m](c) return rawequal(r, c), c end) end
-- replace_color
local Q = pal(256, 1, function(x) return x * 0x010101 end)
for _, s in ipairs { 0, 1, 10, 50, 80, 90, 95, 99, 100, 101, -5 } do T('replace ' .. s, function() local c = Q:copy() local r = c:replace_color(0x808080, 0xff0000, s) local n, lo, hi = 0 for x = 0, 255 do if c:get_color(x, 0) == 0xff0000 then n = n + 1 lo = lo or x hi = x end end return rawequal(r, c), n, lo, hi end) end
T('replace def', function() local c = Q:copy() c:replace_color(0x808080, 0xff0000) return c end) T('replace bad', P.replace_color, P) T('replace bad', P.replace_color, P, 1) T('replace bad', P.replace_color, P, 'x', 1)
T('replace alpha', function() local a = image.new(5, 1) a:set_color(0, 0, 0x000000) a:set_color(1, 0, 0x80000000) a:set_color(2, 0, 0x00ffffff) a:set_color(3, 0, 0x80ffffff) a:set_color(4, 0, 0xffffff) local pts = { { 0, 0 }, { 1, 0 }, { 2, 0 }, { 3, 0 }, { 4, 0 } }
  local b, c, d = a:copy():replace_color(0x00000000, 0xff00ff00), a:copy():replace_color(0x80ffffff, 0x4000ff00), a:copy():replace_color(0xffffffff, 0x00ff00) return px(a, table.unpack(pts)), px(b, table.unpack(pts)), px(c, table.unpack(pts)), px(d, table.unpack(pts)) end)
-- draw_image
T('draw', function() local c = P:copy() local r = c:draw_image(image.new(4, 4), { left = 2, top = 3 }) return rawequal(r, c), c end)
local W = pal(4, 4, function(x, y) return 0x80ff8000 end) local V = pal(4, 4, function(x, y) return (x + y) % 2 == 0 and 0xffffff or 0x102030 end)
T('W', function() return W, px(W, { 0, 0 }) end)
T('draw alpha px', function() local c = P:copy():draw_image(W, { left = 5, top = 5 }) return px(c, { 5, 5 }, { 8, 8 }, { 6, 5 }), c end)
T('draw W on clear', function() local c = image.new(4, 4) c:replace_color(0, 0x00000000) local before = px(c, { 0, 0 }) return before, px(c:draw_image(W), { 0, 0 }) end)
for _, al in ipairs { 0, 1, 64, 127, 128, 200, 254, 255, 256, 300, -1 } do T('draw alpha ' .. al, function() local c = P:copy():draw_image(V, { left = 5, top = 5, alpha = al }) return px(c, { 5, 5 }, { 6, 5 }), c end) end
T('draw bg', function() local c = P:copy():draw_image(V, { left = 5, top = 5, background = { { 0xffffff, 0 } } }) return px(c, { 5, 5 }, { 6, 5 }), c end) T('draw bg tol', function() local c = P:copy():draw_image(V, { left = 5, top = 5, background = { { 0x000000, 0x102030 } } }) return px(c, { 5, 5 }, { 6, 5 }), c end)
T('draw bg bad', function() return P:copy():draw_image(V, { background = 0xffffff }) end) T('draw bg bad', function() return P:copy():draw_image(V, { background = { 0xffffff } }) end)
T('draw out', function() return P:copy():draw_image(V, { left = 22, top = 16 }), P:copy():draw_image(V, { left = -2, top = -2 }), P:copy():draw_image(V, { left = 100, top = 100 }) end)
T('draw pos', function() return P:copy():draw_image(V, 5, 5), P:copy():draw_image(V) end) T('draw pos', function() return P:copy():draw_image(V, 5, 5, 100) end) T('draw bad', P.draw_image, P) T('draw bad', P.draw_image, P, 1) T('draw flt', function() return P:copy():draw_image(V, { left = 1.5, top = 2 }) end) T('draw self', function() local c = P:copy() return c:draw_image(c, { left = 3, top = 3 }) end)
-- binaryzation
T('bin tbl', function() local c = P:copy() local r = c:binaryzation({ { 0x808080, 0x404040 } }) return rawequal(r, c), c, px(c, { 0, 0 }, { 12, 9 }) end) T('bin str', function() return P:copy():binaryzation('808080-404040') end) T('bin str2', function() return P:copy():binaryzation('808080-404040,000000-101010') end) T('bin |', function() return P:copy():binaryzation('808080-404040|000000-101010') end) T('bin sp', function() return P:copy():binaryzation('808080-404040, 000000-101010') end) T('bin nooff', function() return P:copy():binaryzation('808080') end) T('bin 0x', function() return P:copy():binaryzation('0x808080-0x404040') end) T('bin 0x2', function() return P:copy():binaryzation('0x808080-0x404040,0x000000-0x101010') end) T('bin lower', function() return P:copy():binaryzation('8a80fF-404040') end) T('bin bad', function() return P:copy():binaryzation('zz') end) T('bin empty', function() return P:copy():binaryzation('') end) T('bin none', P.binaryzation, P) T('bin {}', function() return P:copy():binaryzation({}) end) T('bin num', function() return P:copy():binaryzation(128) end) T('bin sm', function() return P:copy():binaryzation('80-40') end)
T('bin white', function() return P:copy():binaryzation({ { 0x808080, 0x404040 }, white_background = true }) end) T('bin sim', function() return P:copy():binaryzation({ { 0x808080, 80 }, csim_mode = true }) end) T('bin sim white', function() return P:copy():binaryzation({ { 0x808080, 80 }, csim_mode = true, white_background = true }) end) T('bin inv', function() return P:copy():binaryzation({ { 0x808080, 0xff404040 } }) end) T('bin 2', function() return P:copy():binaryzation({ { 0x808080, 0x202020 }, { 0x202020, 0x202020 } }) end) T('bin one', function() return P:copy():binaryzation({ 0x808080, 0x404040 }) end) T('bin nil', function() return P:copy():binaryzation({ { 0x808080 } }) end) T('bin big', function() return P:copy():binaryzation({ { 0x808080, 0x1000000 } }) end) T('binarization', function() return P:copy():binarization({ { 0x808080, 0x404040 } }) end) T('binarize', function() return P:copy():binarize('808080-404040') end) T('bin alpha', function() local a = image.new(2, 1) a:set_color(0, 0, 0x80ffffff) a:set_color(1, 0, 0x00ffffff) a:binaryzation({ { 0xffffff, 0x101010 } }) return px(a, { 0, 0 }, { 1, 0 }) end)
-- cv_*
local K = pal(32, 24, function(x, y) return ((x * 37 + y * 91) % 256) << 16 | ((x * 11 + y * 5) % 256) << 8 | ((x * 3 + y * 7) % 256) end)
T('K', function() return K end)
T('otsu', function() local c = K:copy() local r = c:cv_binaryzation() return rawequal(r, c), c end) for _, t in ipairs { 0, 1, 50, 100, 127, 128, 200, 254, 255, 256, -1, 100.5 } do T('cvbin ' .. t, function() return K:copy():cv_binaryzation(t) end) end T('cvbin x', function() return K:copy():cv_binaryzation('x') end) T('cvbin copy', function() local c = K:copy() local r = c:cv_binaryzation_copy(100) return rawequal(r, c), r, c end) T('cvbin copy', function() local r = K:cv_binarization_copy() return r end) T('cv_binarize', function() return K:copy():cv_binarize(100), K:copy():cv_binarization(100), K:cv_binarize_copy(100) end)
T('gray', function() local o = {} for x = 0, 255 do o[#o + 1] = 0 end return 1 end)
T('graylevels', function() local g = pal(16, 16, function(x, y) return (x * 16) << 16 | (y * 16) << 8 | ((x * y) % 256) end) local o = {} for t = 0, 255, 5 do local c = g:copy():cv_binaryzation(t) local n = 0 for y = 0, 15 do for x = 0, 15 do if c:get_color(x, y) == 0xffffff then n = n + 1 end end end o[#o + 1] = n end return table.concat(o, ' ') end)
for _, z in ipairs { { 16, 12 }, { 64, 48 }, { 10, 7 }, { 33, 24 }, { 32, 24 }, { 100, 10 }, { 1, 1 } } do T('cv_resize ' .. z[1] .. 'x' .. z[2], function() local c = K:copy() local r = c:cv_resize(z[1], z[2]) return rawequal(r, c), c, px(c, { 0, 0 }, { z[1] - 1, z[2] - 1 }, { z[1] // 2, z[2] // 2 }) end) T('cv_resize_copy', function() return K:cv_resize_copy(z[1], z[2]) end) T('resize', function() local c = K:copy() local r = c:resize(z[1], z[2]) return rawequal(r, c), c, px(c, { 0, 0 }, { z[1] - 1, z[2] - 1 }, { z[1] // 2, z[2] // 2 }) end) T('resize_copy', function() return K:resize_copy(z[1], z[2]) end) end
T('resize bad', function() return K:copy():resize(0, 5) end) T('resize bad', function() return K:copy():cv_resize(0, 5) end) T('resize bad', function() return K:copy():resize(5) end) T('resize bad', function() return K:copy():cv_resize(5) end) T('resize 3', function() return K:copy():resize(5, 5, 1) end)
T('load bad', image.load_data, 'abc') T('load empty', image.load_data, '') T('load none', image.load_data) T('load num', image.load_data, 1) T('loadf', image.load_file, '/nope.png') T('loadf', image.load_file)
-- matrix
T('to_matrix', function() local m = image.new(3, 2):set_color(1, 0, 0x112233):to_matrix() return m, (tostring(m):gsub('0x%x+', '')), type(m) end)
T('to_matrix P', function() local m = pal(3, 2, function(x, y) return 0x80000000 | x << 16 | y end):to_matrix() return m, #m, type(m[1]) end)
T('load_matrix', image.load_matrix) T('load_matrix', image.load_matrix, {}) T('load_matrix', image.load_matrix, { { 1, 2 }, { 3, 4 } }) T('load_matrix', function() local i = image.load_matrix({ { 0xff0000, 0x00ff00 }, { 0x80ffffff, 4 } }) return px(i, { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 }) end) T('load_matrix', function() return image.load_matrix(P:to_matrix()) end) T('load_matrix ragged', image.load_matrix, { { 1, 2, 3 }, { 3 } }) T('load_matrix str', image.load_matrix, { { 'x' } }) T('load_matrix flat', image.load_matrix, { 1, 2, 3, 4 }, 2, 2)
T('load_pixels', image.load_pixels_data) T('load_pixels', image.load_pixels_data, 1) T('load_pixels', image.load_pixels_data, ('\1\2\3\4'):rep(4)) T('load_pixels', image.load_pixels_data, ('\1\2\3\4'):rep(4), 2) T('load_pixels', function() local i = image.load_pixels_data(('\1\2\3\255'):rep(4), 2, 2) return i, px(i, { 0, 0 }, { 1, 1 }) end) T('load_pixels', function() local i = image.load_pixels_data(2, 2, ('\1\2\3\255'):rep(4)) return i, px(i, { 0, 0 }, { 1, 1 }) end) T('load_pixels half', function() local i = image.load_pixels_data(('\16\32\48\128'):rep(4), 2, 2) return i, px(i, { 0, 0 }, { 1, 1 }) end) T('load_pixels short', image.load_pixels_data, 'abc', 2, 2) T('load_pixels long', image.load_pixels_data, ('a'):rep(100), 2, 2)
-- destroyed
T('destroy', function() local c = P:copy() local r = table.pack(c:destroy()) return r.n, c:is_destroyed(), P:is_destroyed(), pcall(c.size, c) end) T('dead get', function() local c = P:copy() c:destroy() return c:get_color(0, 0) end) T('dead find', function() local c = P:copy() c:destroy() return c:find_color(0) end) T('dead png', function() local c = P:copy() c:destroy() return c:png_data() end) T('dead copy', function() local c = P:copy() c:destroy() return c:copy() end) T('dead twice', function() local c = P:copy() c:destroy() return c:destroy() end) T('dead is', function() local c = P:copy() c:destroy() return image.is(c), image.type(c), (tostring(c):gsub('0x%x+', '')) end) T('dead width', function() local c = P:copy() c:destroy() return c:width() end)
end
seed = 12345
do
local im = image.new(1, 1)
local function hit(c, s, a) im:set_color(0, 0, c) return im:is_colors({ { 0, 0, 0 }, csim_algorithm = a }, s) end
local function maxd(f, s, a) local lo, hi = -1, 256 while hi - lo > 1 do local m = (lo + hi) // 2 if hit(f(m), s, a) then lo = m else hi = m end end return lo end
for a = 0, 2 do for n, f in ipairs { function(x) return x end, function(x) return x * 0x101 end, function(x) return x * 0x10101 end } do local o = {} for s = 1, 100 do o[s] = maxd(f, s, a) end out('A', a, n, table.concat(o, ' ')) end end
for _, s in ipairs { 10, 50, 80, 90, 95, 98 } do for a = 0, 2 do local o = {} for d = 0, 255 do local m = maxd(function(x) return d << 16 | x << 8 end, s, a) if m < 0 then break end o[#o + 1] = m end out('B', a, s, table.concat(o, ' ')) end end
for _, s in ipairs { 10, 50, 90 } do local o = {} for d = 0, 255 do local m = maxd(function(x) return d << 16 | 20 << 8 | x end, s, 0) if m < 0 then break end o[#o + 1] = m end out('C', s, table.concat(o, ' ')) end
end
seed = 12345
do
local function ramp(w, f) local im = image.new(w, 1) for x = 0, w - 1 do im:set_color(x, 0, f(x)) end return im end
for a = 0, 2 do for gi, im in ipairs{ ramp(256, function(x) return x << 16 end), ramp(256, function(x) return x << 16 | x << 8 end), ramp(256, function(x) return x * 0x010101 end), ramp(256, function(x) return x << 16 | 0xff00 end), ramp(256, function(x) return 0xffff00 | x end) } do
  local r = im:find_color({ { 0, 0, 0, 1 }, csim_algorithm = a, find_all = true, max_results = 1000 }) local o = {} for i, v in ipairs(r) do o[i] = v[1] .. '=' .. num(v.detail[1].sim) end out('D', a, gi, table.concat(o, ' ')) end end
for i = 1, 64 * 64 * 3 do rnd(56) end
-- structure tests on a small palette image
local P = image.new(40, 30) for y = 0, 29 do for x = 0, 39 do P:set_color(x, y, ({ 0xff0000, 0x00ff00, 0x0000ff, 0xffffff })[1 + rnd(4)]) end end
T('P', function() return P end)
local A = { { 10, 10, 0xff0000 }, { 11, 10, 0x00ff00 }, { 10, 11, 0x0000ff } }
local function C(t, ...) local c = {} for k, v in pairs(A) do c[k] = v end for k, v in pairs(t) do c[k] = v end return c, ... end
T('abs', P.find_color, P, A) T('abs sim', P.find_color, P, A, 100) T('abs region', P.find_color, P, A, 100, 0, 0, 100, 100) T('region 4 args', P.find_color, P, A, 3, 4, 30, 20)
T('persim0', P.find_color, P, { { 0, 0, 0xff0000, 0 } }) T('persim101', P.find_color, P, { { 0, 0, 0xff0000, 101 } }) T('persim-101', P.find_color, P, { { 0, 0, 0xff0000, -101 } }) T('persim flt', P.find_color, P, { { 0, 0, 0xff0000, 90.5 } }) T('sim0', P.find_color, P, { { 0, 0, 0xff0000 } }, 0) T('sim101', P.find_color, P, { { 0, 0, 0xff0000 } }, 101) T('sim-90', P.find_color, P, { { 0, 0, 0xff0000 } }, -90) T('sim flt', P.find_color, P, { { 0, 0, 0xff0000 } }, 90.5) T('sim str', P.find_color, P, { { 0, 0, 0xff0000 } }, '90')
T('bad pt', P.find_color, P, { { 0, 0 } }) T('bad pt', P.find_color, P, { { 0 } }) T('bad pt', P.find_color, P, { 1 }) T('bad pt', P.find_color, P, { { 0, 0, 'x' } }) T('bad pt', P.find_color, P, { { 0, 0, '1' } }) T('bad pt', P.find_color, P, { { 0, 0, 0xff0000 }, 5 }) T('bad pt', P.find_color, P, { { 0, 0, {} } }) T('bad pt', P.find_color, P, { { 0.5, 0, 0xff0000 } }) T('bad pt', P.find_color, P, { { 0.0, 0, 0xff0000 } }) T('bad col', P.find_color, P, { { 0, 0, 0x1ff0000 } }) T('neg col', P.find_color, P, { { 0, 0, -1 } }) T('rgb pt', P.find_color, P, { { 0, 0, 255, 0, 0 } }) T('5 pt', P.is_colors, P, { { 0, 0, 255, 0, 0 } })
T('is none', P.is_colors, P) T('is empty', P.is_colors, P, {}) T('is num', P.is_colors, P, 1) T('is pt', P.is_colors, P, { { 1, 1 } }) T('is ok', P.is_colors, P, { { 3, 3, P:get_color(3, 3) } }) T('is miss', P.is_colors, P, { { 3, 3, 0x123456 }, max_miss = 1 }) T('is sim', P.is_colors, P, { { 3, 3, P:get_color(3, 3) ~ 0x0f0f0f } }, 80) T('is persim', P.is_colors, P, { { 3, 3, P:get_color(3, 3) ~ 0x0f0f0f, 80 } }) T('is persim lower', P.is_colors, P, { { 3, 3, P:get_color(3, 3) ~ 0x0f0f0f, 80 } }, 100) T('is persim higher', P.is_colors, P, { { 3, 3, P:get_color(3, 3) ~ 0x0f0f0f, 100 } }, 80) T('is sim0', P.is_colors, P, { { 3, 3, 0x123456 } }, 0) T('is sim str', P.is_colors, P, { { 3, 3, P:get_color(3, 3) } }, '90') T('is extra', P.is_colors, P, { { 3, 3, P:get_color(3, 3) } }, 90, 1, 2)
for tol = 0, 3 do T('xytol ' .. tol, function() local o = {} for x = 0, 12 do o[#o + 1] = P:is_colors({ { x, 5, 0xff0000 }, { x + 1, 5, 0x00ff00 }, xy_tolerance = tol }) and 1 or 0 end return table.concat(o) end) T('xytol find ' .. tol, P.find_color, P, C{ xy_tolerance = tol }) end
T('is_color', P.is_color, P, 3, 3, P:get_color(3, 3)) T('is_color', P.is_color, P, 3, 3, P:get_color(3, 3) ~ 0x0f0f0f, 80) T('is_color', P.is_color, P, { { 3, 3, P:get_color(3, 3) } }) T('color_of_point', P.color_of_point, P, 3, 3) T('get', P.get_color, P, 3, 3)
for _, c in ipairs { { -1, 0 }, { 40, 0 }, { 0, 30 }, { 39, 29 }, { 1.5, 1 }, { '3', 3 }, { 'x', 1 }, {} } do T('get ' .. ser(c), P.get_color, P, c[1], c[2]) end
T('two', image.is_two_color_in_offset) T('two', image.is_two_color_in_offset, 0x101010, 0x111111, 0x010101) T('two', image.is_two_color_in_offset, 0x101010, 0x121111, 0x010101) T('two', image.is_two_color_in_offset, 0x101010, 0x111111) T('two', image.is_two_color_in_offset, 0x101010, 0x111111, 90) T('two', image.is_two_color_in_offset, 0x101010, 0xffffff, 0xff010101) T('two', image.is_two_color_in_offset, 0x101010, 0x111111, 0xff010101) T('two', image.is_two_color_in_offset, 1, 'x', 1)

T('inv all', P.find_color, P, { { 0, 0, 0xffffff, -50 }, find_all = true, max_results = 2 }) T('order all detail miss', P.find_color, P, C{ max_miss = 1, find_all = true, max_results = 3 })
T('off all', P.find_color, P, { { 0, 0, { 0xffffff, 0x101010 } }, find_all = true, max_results = 2 }) T('off all2', P.find_color, P, { { 0, 0, { 0xffffff, 0x101010 } }, { 1, 0, { 0xff0000, 0xff101010 } }, find_all = true, max_results = 2 })
T('off is', P.is_colors, P, { { 0, 0, 0xffffff, 0x101010 } }) T('extra fields', P.find_color, P, { { 0, 0, 0xffffff, 100, 5, 6 } })
T('csim 3', P.find_color, P, { { 0, 0, 0xffffff }, csim_algorithm = 3 }, 90) T('csim -1', P.find_color, P, { { 0, 0, 0xffffff }, csim_algorithm = -1 }, 90) T('csim mode', P.find_color, P, { { 0, 0, 0xffffff }, csim_mode = true }, 90)
T('csim mode off', P.find_color, P, { { 0, 0, { 0xffffff, 100 } }, csim_mode = true }, 90) T('csim false', P.find_color, P, { { 0, 0, 0xffffff, 0x101010 }, csim_mode = false }, 90)
end
seed = 12345
do
local function pal(w, h, f) local im = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do im:set_color(x, y, f(x, y)) end end return im end
local function px(im, ...) local o = {} for _, p in ipairs{ ... } do local c, a = im:get_color(p[1], p[2]) o[#o + 1] = ('%06x/%s'):format(c, tostring(a)) end return table.concat(o, ' ') end
local R = pal(64, 64, function(x, y) return (100 + rnd(56)) << 16 | (100 + rnd(56)) << 8 | (100 + rnd(56)) end)
local P = pal(40, 30, function() return ({ 0xff0000, 0x00ff00, 0x0000ff, 0xffffff })[1 + rnd(4)] end)
local A = { { 10, 10, 0xff0000 }, { 11, 10, 0x00ff00 }, { 10, 11, 0x0000ff } }
local function C(t) local c = {} for k, v in pairs(A) do c[k] = v end for k, v in pairs(t) do c[k] = v end return c end
T('imgs', function() return R, P end)
local function list(t) local o = {} for i, v in ipairs(t) do o[i] = v[1] .. ',' .. v[2] end return #t .. ' ' .. table.concat(o, ' ') end
-- offset mode, all matches in the random picture
for _, off in ipairs { 0x101010, 0x001020, 0, 0xff101010, 0xff000001, 0xff000000, 0x1000000, 0x2ffffff } do T(('off %x'):format(off), function() local t = R:find_color({ { 0, 0, { 0x808080, off } }, find_all = true, max_results = 5000 }) return #t, t[1] and t[1][1], t[1] and t[1][2], t[#t] and t[#t][1], t[#t] and t[#t][2] end) end
for o = 1, 8 do T('order ' .. o, function() return list(P:find_color(C{ find_order = o, find_all = true })) end) end
-- region and points outside the region but inside the image
local fx, fy = P:find_color(A)
T('in region', P.find_color, P, A, 100, fx, fy, fx, fy) T('region 5500', function() return list(P:find_color(C{ find_all = true }, 100, 5, 5, 0, 0)) end) T('region 0055', function() return list(P:find_color(C{ find_all = true }, 100, 0, 0, 25, 0)) end) T('region neg', function() return list(P:find_color(C{ find_all = true }, 100, -5, -5, -30, -20)) end) T('region -r', function() return list(P:find_color(C{ find_all = true }, 100, 0, 0, -1000, -1000)) end)
T('left point', function() return list(P:find_color({ { 10, 10, 0xff0000 }, { 8, 8, 0x00ff00 }, find_all = true })) end)
local N = pal(4, 1, function(x) return ({ 0x10f010, 0x00ff00, 0x20e020, 0xffffff })[x + 1] end)
for _, s in ipairs { -100, -90, -80, -50, 0, 50, 80, 90, 101, 255 } do T('gsim ' .. s, function() local t = N:find_color({ { 0, 0, 0x00ff00 }, find_all = true }, s) return list(t) end) T('gsim n ' .. s, N.find_color, N, 0x00ff00, s) T('is gsim ' .. s, function() return N:is_colors({ { 0, 0, 0x00ff00 } }, s), N:is_colors({ { 1, 0, 0x00ff00 } }, s), N:is_colors({ { 3, 0, 0x00ff00 } }, s) end) end
for _, s in ipairs { -100, -90, 0, 80, 100, 101 } do T('psim ' .. s, function() return list(N:find_color({ { 0, 0, 0x00ff00, s }, find_all = true })), N:is_colors({ { 0, 0, 0x00ff00, s } }), N:is_colors({ { 1, 0, 0x00ff00, s } }), N:is_colors({ { 3, 0, 0x00ff00, s } }) end) end
T('col 25bit', function() return list(N:find_color({ { 0, 0, 0x100ff00 }, find_all = true }, 90)), list(N:find_color({ { 0, 0, 0xff00ff00 }, find_all = true }, 100)) end)
T('is_color', P.is_color, P, { { 1, 1, (P:get_color(1, 1)) } }) T('xytol out', P.is_colors, P, { { 41, 0, (P:get_color(39, 0)) }, xy_tolerance = 2 })
for _, c in ipairs { { 0x101010, 0x111111, 0x010101 }, { 0x101010, 0x121111, 0x010101 }, { 0x101010, 0x20ffff, 0xff010101 }, { 0x101010, 0x101010, 0xff000000 }, { 0x101010, 0x101010, 0xff000001 }, { 0x101010, 0x111111, 0xff000000 }, { 0x101010, 0x101110, 0xff000100 }, { 0x101010, 0x201010, 0xff000100 }, { 0, 0xffffff, 0x1000000 }, { 0, 0xffffff, 0xffffff } } do T(('two %x %x %x'):format(c[1], c[2], c[3]), image.is_two_color_in_offset, c[1], c[2], c[3]) end
end
local want = [==[
is_colors alg	0	ramp	1	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 3:0-2
find_color alg	0	ramp	1	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 1:0-0
find_color inv alg	0	ramp	1	3:253-255 3:253-255 21:235-255 60:196-255 80:176-255 124:132-255 166:90-255 189:67-255 202:54-255 215:41-255 228:28-255 235:21-255 240:16-255 246:10-255 248:8-255 251:5-255 253:3-255
binary alg	0	ramp	1	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 3:0-2
is_colors alg	0	ramp	2	200:0-199 200:0-199 145:0-144 99:0-98 82:0-81 55:0-54 35:0-34 25:0-24 20:0-19 15:0-14 10:0-9 7:0-6 6:0-5 4:0-3 3:0-2 2:0-1 1:0-0
find_color alg	0	ramp	2	200:0-199 200:0-199 145:0-144 99:0-98 82:0-81 55:0-54 35:0-34 25:0-24 20:0-19 15:0-14 10:0-9 7:0-6 6:0-5 4:0-3 3:0-2 2:0-1 1:0-0
find_color inv alg	0	ramp	2	56:200-255 56:200-255 111:145-255 157:99-255 174:82-255 201:55-255 221:35-255 231:25-255 236:20-255 241:15-255 246:10-255 249:7-255 250:6-255 252:4-255 253:3-255 254:2-255 255:1-255
binary alg	0	ramp	2	200:0-199 200:0-199 145:0-144 99:0-98 82:0-81 55:0-54 35:0-34 25:0-24 20:0-19 15:0-14 10:0-9 7:0-6 6:0-5 4:0-3 3:0-2 2:0-1 1:0-0
is_colors alg	0	ramp	3	250:0-249 250:0-249 219:0-218 168:0-167 144:0-143 101:0-100 66:0-65 48:0-47 38:0-37 29:0-28 20:0-19 14:0-13 11:0-10 7:0-6 6:0-5 4:0-3 2:0-1
find_color alg	0	ramp	3	250:0-249 250:0-249 219:0-218 168:0-167 144:0-143 101:0-100 66:0-65 48:0-47 38:0-37 29:0-28 20:0-19 14:0-13 11:0-10 7:0-6 6:0-5 4:0-3 1:0-0
find_color inv alg	0	ramp	3	6:250-255 6:250-255 37:219-255 88:168-255 112:144-255 155:101-255 190:66-255 208:48-255 218:38-255 227:29-255 236:20-255 242:14-255 245:11-255 249:7-255 250:6-255 252:4-255 254:2-255
binary alg	0	ramp	3	250:0-249 250:0-249 219:0-218 168:0-167 144:0-143 101:0-100 66:0-65 48:0-47 38:0-37 29:0-28 20:0-19 14:0-13 11:0-10 7:0-6 6:0-5 4:0-3 2:0-1
is_colors alg	0	ramp	4	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 3:0-2
find_color alg	0	ramp	4	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 1:0-0
find_color inv alg	0	ramp	4	3:253-255 3:253-255 21:235-255 60:196-255 80:176-255 124:132-255 166:90-255 189:67-255 202:54-255 215:41-255 228:28-255 235:21-255 240:16-255 246:10-255 248:8-255 251:5-255 253:3-255
binary alg	0	ramp	4	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 3:0-2
is_colors alg	0	ramp	5	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 3:0-2
find_color alg	0	ramp	5	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 1:0-0
find_color inv alg	0	ramp	5	3:253-255 3:253-255 21:235-255 60:196-255 80:176-255 124:132-255 166:90-255 189:67-255 202:54-255 215:41-255 228:28-255 235:21-255 240:16-255 246:10-255 248:8-255 251:5-255 253:3-255
binary alg	0	ramp	5	253:0-252 253:0-252 235:0-234 196:0-195 176:0-175 132:0-131 90:0-89 67:0-66 54:0-53 41:0-40 28:0-27 21:0-20 16:0-15 10:0-9 8:0-7 5:0-4 3:0-2
is_colors alg	1	ramp	1	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 3:0-2
find_color alg	1	ramp	1	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 1:0-0
find_color inv alg	1	ramp	1	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 62:194-255 100:156-255 138:118-255 176:80-255 199:57-255 214:42-255 230:26-255 237:19-255 245:11-255 253:3-255
binary alg	1	ramp	1	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 3:0-2
is_colors alg	1	ramp	2	253:0-252 250:0-249 230:0-229 192:0-191 172:0-171 128:0-127 88:0-87 65:0-64 52:0-51 40:0-39 27:0-26 19:0-18 14:0-13 9:0-8 7:0-6 4:0-3 1:0-0
find_color alg	1	ramp	2	253:0-252 250:0-249 230:0-229 192:0-191 172:0-171 128:0-127 88:0-87 65:0-64 52:0-51 40:0-39 27:0-26 19:0-18 14:0-13 9:0-8 7:0-6 4:0-3 1:0-0
find_color inv alg	1	ramp	2	3:253-255 6:250-255 26:230-255 64:192-255 84:172-255 128:128-255 168:88-255 191:65-255 204:52-255 216:40-255 229:27-255 237:19-255 242:14-255 247:9-255 249:7-255 252:4-255 255:1-255
binary alg	1	ramp	2	253:0-252 250:0-249 230:0-229 192:0-191 172:0-171 128:0-127 88:0-87 65:0-64 52:0-51 40:0-39 27:0-26 19:0-18 14:0-13 9:0-8 7:0-6 4:0-3 1:0-0
is_colors alg	1	ramp	3	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 176:0-175 130:0-129 104:0-103 79:0-78 54:0-53 38:0-37 28:0-27 18:0-17 13:0-12 8:0-7 2:0-1
find_color alg	1	ramp	3	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 176:0-175 130:0-129 104:0-103 79:0-78 54:0-53 38:0-37 28:0-27 18:0-17 13:0-12 8:0-7 1:0-0
find_color inv alg	1	ramp	3	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 80:176-255 126:130-255 152:104-255 177:79-255 202:54-255 218:38-255 228:28-255 238:18-255 243:13-255 248:8-255 254:2-255
binary alg	1	ramp	3	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 176:0-175 130:0-129 104:0-103 79:0-78 54:0-53 38:0-37 28:0-27 18:0-17 13:0-12 8:0-7 2:0-1
is_colors alg	1	ramp	4	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 3:0-2
find_color alg	1	ramp	4	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 1:0-0
find_color inv alg	1	ramp	4	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 62:194-255 100:156-255 138:118-255 176:80-255 199:57-255 214:42-255 230:26-255 237:19-255 245:11-255 253:3-255
binary alg	1	ramp	4	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 3:0-2
is_colors alg	1	ramp	5	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 3:0-2
find_color alg	1	ramp	5	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 1:0-0
find_color inv alg	1	ramp	5	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 62:194-255 100:156-255 138:118-255 176:80-255 199:57-255 214:42-255 230:26-255 237:19-255 245:11-255 253:3-255
binary alg	1	ramp	5	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 194:0-193 156:0-155 118:0-117 80:0-79 57:0-56 42:0-41 26:0-25 19:0-18 11:0-10 3:0-2
is_colors alg	2	ramp	1	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 3:0-2
find_color alg	2	ramp	1	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 1:0-0
find_color inv alg	2	ramp	1	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 32:224-255 103:153-255 143:113-255 165:91-255 187:69-255 209:47-255 222:34-255 231:25-255 240:16-255 244:12-255 249:7-255 253:3-255
binary alg	2	ramp	1	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 3:0-2
is_colors alg	2	ramp	2	254:0-253 252:0-251 231:0-230 193:0-192 173:0-172 129:0-128 88:0-87 66:0-65 53:0-52 40:0-39 27:0-26 20:0-19 15:0-14 9:0-8 7:0-6 4:0-3 2:0-1
find_color alg	2	ramp	2	254:0-253 252:0-251 231:0-230 193:0-192 173:0-172 129:0-128 88:0-87 66:0-65 53:0-52 40:0-39 27:0-26 20:0-19 15:0-14 9:0-8 7:0-6 4:0-3 1:0-0
find_color inv alg	2	ramp	2	2:254-255 4:252-255 25:231-255 63:193-255 83:173-255 127:129-255 168:88-255 190:66-255 203:53-255 216:40-255 229:27-255 236:20-255 241:15-255 247:9-255 249:7-255 252:4-255 254:2-255
binary alg	2	ramp	2	254:0-253 252:0-251 231:0-230 193:0-192 173:0-172 129:0-128 88:0-87 66:0-65 53:0-52 40:0-39 27:0-26 20:0-19 15:0-14 9:0-8 7:0-6 4:0-3 2:0-1
is_colors alg	2	ramp	3	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 200:0-199 137:0-136 101:0-100 82:0-81 62:0-61 42:0-41 30:0-29 22:0-21 14:0-13 10:0-9 6:0-5 2:0-1
find_color alg	2	ramp	3	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 200:0-199 137:0-136 101:0-100 82:0-81 62:0-61 42:0-41 30:0-29 22:0-21 14:0-13 10:0-9 6:0-5 1:0-0
find_color inv alg	2	ramp	3	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 56:200-255 119:137-255 155:101-255 174:82-255 194:62-255 214:42-255 226:30-255 234:22-255 242:14-255 246:10-255 250:6-255 254:2-255
binary alg	2	ramp	3	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 200:0-199 137:0-136 101:0-100 82:0-81 62:0-61 42:0-41 30:0-29 22:0-21 14:0-13 10:0-9 6:0-5 2:0-1
is_colors alg	2	ramp	4	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 3:0-2
find_color alg	2	ramp	4	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 1:0-0
find_color inv alg	2	ramp	4	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 32:224-255 103:153-255 143:113-255 165:91-255 187:69-255 209:47-255 222:34-255 231:25-255 240:16-255 244:12-255 249:7-255 253:3-255
binary alg	2	ramp	4	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 3:0-2
is_colors alg	2	ramp	5	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 3:0-2
find_color alg	2	ramp	5	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 1:0-0
find_color inv alg	2	ramp	5	0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 32:224-255 103:153-255 143:113-255 165:91-255 187:69-255 209:47-255 222:34-255 231:25-255 240:16-255 244:12-255 249:7-255 253:3-255
binary alg	2	ramp	5	256:0-255 256:0-255 256:0-255 256:0-255 256:0-255 224:0-223 153:0-152 113:0-112 91:0-90 69:0-68 47:0-46 34:0-33 25:0-24 16:0-15 12:0-11 7:0-6 3:0-2
mid alg	0	256:0-255 256:0-255 213:0-212 169:0-168 153:0-152 98:25-122 6:62-67 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1
mid alg	1	256:0-255 256:0-255 256:0-255 256:0-255 246:0-245 203:0-202 163:0-162 129:11-139 101:23-123 43:43-85 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1
mid alg	2	256:0-255 256:0-255 256:0-255 256:0-255 243:0-242 198:0-197 154:0-153 103:24-126 68:41-108 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1 0:-1--1
R	true	<img 64x64 f58c9971237d>
rand	0	60	4096:acdeba292505	4096:acdeba292505
rand	0	70	4096:acdeba292505	4096:acdeba292505
rand	0	80	3536:f4968bf9b1b5	3536:f4968bf9b1b5
rand	0	85	2168:4254c62e829d	2169:a1afa7e0067e
rand	0	90	754:b1de6e0ced57	755:11394fbe7138
rand	0	95	127:488a14fd49a4	128:a7e4f6aecd85
rand	1	60	4096:acdeba292505	4096:acdeba292505
rand	1	70	4096:acdeba292505	4096:acdeba292505
rand	1	80	4096:acdeba292505	4096:acdeba292505
rand	1	85	4096:acdeba292505	4096:acdeba292505
rand	1	90	4094:c2945978da63	4094:c2945978da63
rand	1	95	2010:afd763e898ff	2011:f32459a1ce0
rand	2	60	4096:acdeba292505	4096:acdeba292505
rand	2	70	4096:acdeba292505	4096:acdeba292505
rand	2	80	4096:acdeba292505	4096:acdeba292505
rand	2	85	4096:acdeba292505	4096:acdeba292505
rand	2	90	4096:acdeba292505	4096:acdeba292505
rand	2	95	1386:7f355025caf	1387:674e36b3e090
P	true	<img 40x30 bfa48b7c28a7>
order 0	true	22	{{22,1,detail={{color=16...516 e24d6c527685
order 1	true	6	{{6,27,detail={{color=167...516 731e12bf69b8
order 2	true	22	{{22,1,detail={{color=16...516 2fd2fef125c7
order 3	true	22	{{22,1,detail={{color=16...516 03f6438dc4c2
order 4	true	37	{{37,13,detail={{color=1...519 2a15f14011e8
order 5	true	37	{{37,13,detail={{color=1...519 5ffb9c3c51e9
order 6	true	6	{{6,27,detail={{color=167...518 e6817355c683
order 7	true	6	{{6,27,detail={{color=167...518 e99414c567e4
order 8	true	6	{{6,27,detail={{color=167...516 66cace6b47ff
order 9	true	22	{{22,1,detail={{color=16...516 3f26801c8b2e
plain	true	7	0
plain sim	true	7	0
plain region	true	7	6
plain region noSim	true	7	20
plain 3	true	-1	-1
plain 4	true	-1	-1
plain none	true	-1	-1
plain neg	true	7	0
plain str	false	"bad argument #2 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)"
plain flt	true	7	0
plain flt	false	"bad argument #2 to '?' (number has no integer representation)"
abs	true	22	1
abs sim	true	22	1
abs region	true	22	1
region 4 args	true	-1	-1
reg {0,0,0,0}	true	22	1
regall {0,0,0,0}	true	299	{2,0,detail={{color=16711680,sim=100}}}	{39,29,detail={{color=16711680,sim=100}}}
reg {-5,-5,200,200}	true	17	5
regall {-5,-5,200,200}	true	221	{11,5,detail={{color=16711680,sim=100}}}	{39,29,detail={{color=16711680,sim=100}}}
reg {30,25,5,5}	true	-1	-1
regall {30,25,5,5}	true	0	nil	nil
reg {39,29,39,29}	true	-1	-1
regall {39,29,39,29}	true	1	{39,29,detail={{color=16711680,sim=100}}}	{39,29,detail={{color=16711680,sim=100}}}
reg {40,30,50,50}	true	-1	-1
regall {40,30,50,50}	true	0	nil	nil
reg {100,100,200,200}	true	-1	-1
regall {100,100,200,200}	true	0	nil	nil
reg {0,0,39,29}	true	22	1
regall {0,0,39,29}	true	299	{2,0,detail={{color=16711680,sim=100}}}	{39,29,detail={{color=16711680,sim=100}}}
reg {0,0,40,30}	true	22	1
regall {0,0,40,30}	true	299	{2,0,detail={{color=16711680,sim=100}}}	{39,29,detail={{color=16711680,sim=100}}}
reg {5,5,5,5}	true	-1	-1
regall {5,5,5,5}	true	0	nil	nil
reg {5.7,5.2,20.9,20.9}	false	"bad argument #4 to '?' (number has no integer representation)"
reg {5,5}	true	17	5
regall {5,5}	true	221	{11,5,detail={{color=16711680,sim=100}}}	{39,29,detail={{color=16711680,sim=100}}}
reg {5}	true	22	1
regall {5}	true	264	{10,0,detail={{color=16711680,sim=100}}}	{39,29,detail={{color=16711680,sim=100}}}
reg {5,5,20}	true	17	5
regall {5,5,20}	true	109	{11,5,detail={{color=16711680,sim=100}}}	{18,29,detail={{color=16711680,sim=100}}}
reg {[3]=20,[4]=20}	true	17	5
regall {[3]=20,[4]=20}	true	120	{2,0,detail={{color=16711680,sim=100}}}	{20,20,detail={{color=16711680,sim=100}}}
reg {-1,-1,-1,-1}	true	-1	-1
regall {-1,-1,-1,-1}	true	0	nil	nil
reg {0,0,-1,-1}	true	-1	-1
regall {0,0,-1,-1}	true	1	{0,1,detail={{color=16711680,sim=100}}}	{0,1,detail={{color=16711680,sim=100}}}
reg {5,0,5,29}	true	-1	-1
regall {5,0,5,29}	true	7	{5,2,detail={{color=16711680,sim=100}}}	{5,26,detail={{color=16711680,sim=100}}}
miss1	true	4	0
miss2	true	2	0
miss3	true	0	0
miss-1	true	22	1
all	true	{{22,1,detail={{color=16711680,...1347 55cd5d7aa6dd
all1	true	{{22,1,detail={{color=16711680,sim=100},{color=65280,sim=100},{color=255,sim=100}}}}
all0	true	{{22,1,detail={{color=16711680,sim=100},{color=65280,sim=100},{color=255,sim=100}}}}
all-	true	{{22,1,detail={{color=16711680,sim=100},{color=65280,sim=100},{color=255,sim=100}}}}
all big	true	297
all def	true	100
all none	true	{}
all 1	true	{{22,1,detail={{color=1671168...1349 0878bbedf56e
all0v	true	{{22,1,detail={{color=1671168...1349 d442aff93fc3
all missing	true	22	1
edge right	true	-1	-1
edge miss	true	-1	-1
edge inv	true	-1	-1
edge black	true	-1	-1
edge black2	false	"bad argument #2 to '?' (index [2] type error, expected table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} got {1, 0, *color:table*[, color_sim:?]})"
edge invoff	false	"bad argument #2 to '?' (index [2] type error, expected table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} got {1, 0, *color:table*[, color_sim:?]})"
is edge	true	true
is edge2	true	true
is edge white	true	false
is edge inv	true	true
is edge 1	true	false
repeat edge	true	-1	-1
mix1	false	"bad argument #2 to '?' (index [2] type error, expected table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} got {1, 0, *color:table*[, color_sim:?]})"
P	true	<img 24x18 2d2ad73bd3f9>	24	18
new	true	<img 3x2 065207df04c5>	"000000/0 000000/0"
new	false	"bad argument #1(width) to 'image.new' (number expected, got no value)"
new	false	"bad argument #1(width) to 'image.new' (integer >= 1 expected, got 0)"
new	false	"bad argument #1(width) to 'image.new' (integer >= 1 expected, got -1)"
new	true	<img 2x5 6dc135addf45>
new	true	<img 3x5 655f99253265>
new	false	"bad argument #2(height) to 'image.new' (number expected, got no value)"
new col	true	"000000/0"
is	true	true
is	true	false
type	true	"image"
type	true	nil
type	true	nil
tostring	true	"image: PTR"
set alpha	true	"ff8040/255 ffffff/255 ffffff/255 ffffff/255"
set ret	true	true
set out	true	<img 1x1 00000002b5a5>
set neg	true	"ffffff/255"
set bad	false	"bad argument #2 to '?' (number expected, got no value)"
set bad	false	"bad argument #3 to '?' (number expected, got no value)"
set bad	false	"bad argument #4 to '?' (number expected, got no value)"
set bad	false	"bad argument #4 to '?' (number expected, got string)"
set flt	false	"bad argument #4 to '?' (number has no integer representation)"
set 4	true	"112233/128"
set big	true	"112233/255"
crop {}	true	<img 24x18 2d2ad73bd3f9>
crop {2,3,10,9}	true	<img 9x7 ee77a16609c1>
crop {10,9,2,3}	true	<img 9x7 ee77a16609c1>
crop {-3,-3,5,5}	true	<img 3x3 cb4615e52f35>
crop {5,5,100,100}	true	<img 19x13 a9de167dd3fb>
crop {100,100,200,200}	true	<img 1x1 0000ffe9a42c>
crop {0,0,0,0}	true	<img 1x1 0000ff02b5a5>
crop {3,3,3,3}	true	<img 1x1 0000ff20dfae>
crop {5}	true	<img 19x18 22dc69ad4abf>
crop {5,5}	true	<img 19x13 a9de167dd3fb>
crop {5,5,10}	true	<img 6x13 1b53871c3c08>
crop {23,17,23,17}	true	<img 1x1 0000ffe9a42c>
crop {24,18,24,18}	true	<img 1x1 0000ffe9a42c>
crop {-5,-5,-1,-1}	true	<img 5x5 617463ad3886>
crop {0,0,24,18}	true	<img 24x18 2d2ad73bd3f9>
crop {1.5,1.5,3.5,3.5}	false	"bad argument #2 to '?' (number has no integer representation)"
copy	true	<img 24x18 df9639b83a18>	<img 24x18 2d2ad73bd3f9>
turn_left	true	true	<img 18x24 504ba923f7f9>
turn_right	true	true	<img 18x24 332d900c1f79>
turn_upondown	true	true	<img 24x18 eb11327f7379>
turn_upsidedown	true	true	<img 24x18 eb11327f7379>
replace 0	true	true	256	0	255
replace 1	true	true	256	0	255
replace 10	true	true	256	0	255
replace 50	true	true	109	74	182
replace 80	true	true	39	109	147
replace 90	true	true	19	119	137
replace 95	true	true	11	123	133
replace 99	true	true	3	127	129
replace 100	true	true	0	nil	nil
replace 101	true	true	0	nil	nil
replace -5	true	true	0	nil	nil
replace def	true	<img 256x1 9c32bebb1485>
replace bad	false	"bad argument #2 to '?' (field `from` color type error, integer expected)"
replace bad	false	"bad argument #3 to '?' (field `to` color offset type error, integer expected)"
replace bad	false	"bad argument #2 to '?' (field `from` color type error, integer expected)"
replace alpha	true	"000000/255 000000/255 ffffff/255 ffffff/255 ffffff/255"	"000000/255 000000/255 ffffff/255 ffffff/255 ffffff/255"	"000000/255 000000/255 ffffff/255 ffffff/255 ffffff/255"	"000000/255 000000/255 00ff00/0 00ff00/0 00ff00/0"
draw	true	true	<img 24x18 2d2ad73bd3f9>
W	true	<img 4x4 0e1756437f05>	"ff8000/255"
draw alpha px	true	"ff8000/255 ff8000/255 ff8000/255"	<img 24x18 1b4fb3dbcf55>
draw W on clear	true	"000000/0"	"ff8000/255"
draw alpha 0	true	"324619/255 3c461e/255"	<img 24x18 2d2ad73bd3f9>
draw alpha 1	true	"324619/255 3b451e/255"	<img 24x18 a6f4701edb17>
draw alpha 64	true	"657452/255 303c22/255"	<img 24x18 284b6d5d93c6>
draw alpha 127	true	"98a28b/255 263326/255"	<img 24x18 1123439c47f7>
draw alpha 128	true	"98a28c/255 253227/255"	<img 24x18 4e8004818f3f>
draw alpha 200	true	"d2d7cd/255 19282c/255"	<img 24x18 b2628884d66c>
draw alpha 254	true	"fefefe/255 10202f/255"	<img 24x18 b8aed7fefc1f>
draw alpha 255	true	"ffffff/255 102030/255"	<img 24x18 eef0c24f4c4d>
draw alpha 256	true	"324619/255 3c461e/255"	<img 24x18 2d2ad73bd3f9>
draw alpha 300	true	"556540/255 343f21/255"	<img 24x18 3d14aeb35a5e>
draw alpha -1	true	"ffffff/255 102030/255"	<img 24x18 eef0c24f4c4d>
draw bg	true	"324619/255 102030/255"	<img 24x18 1595bb9111a9>
draw bg tol	true	"ffffff/255 3c461e/255"	<img 24x18 0685ddfa0e9d>
draw bg bad	true	<img 24x18 5d44e90edecd>
draw bg bad	true	<img 24x18 5d44e90edecd>
draw out	true	<img 24x18 58140d840eaa>	<img 24x18 5d44e90edecd>	<img 24x18 2d2ad73bd3f9>
draw bad	false	"bad argument #2 to '?' (image_object expected, got no value)"
draw bad	false	"bad argument #2 to '?' (image_object expected, got number)"
draw self	true	<img 24x18 a0d513cf47a7>
bin tbl	true	true	<img 24x18 426a75952029>	"000000/255 ffffff/255"
bin str	true	<img 24x18 426a75952029>
bin str2	true	<img 24x18 be6c2fb2aee5>
bin |	true	<img 24x18 be6c2fb2aee5>
bin sp	true	<img 24x18 be6c2fb2aee5>
bin nooff	true	<img 24x18 ee6b1a604305>
bin lower	true	<img 24x18 27d767a0d437>
bin bad	true	<img 24x18 ee6b1a604305>
bin empty	true	<img 24x18 ee6b1a604305>
bin none	true	<img 24x18 c7f21beadf6e>
bin {}	true	<img 24x18 ee6b1a604305>
bin num	true	<img 24x18 c7f21beadf6e>
bin sm	true	<img 24x18 ee6b1a604305>
bin white	true	<img 24x18 ee69d7e88c55>
bin sim	true	<img 24x18 ee6b1a604305>
bin sim white	true	<img 24x18 ee69d7e88c55>
bin inv	true	<img 24x18 ee6b1a604305>
bin 2	true	<img 24x18 14e2d65defec>
bin one	true	<img 24x18 ee6b1a604305>
bin nil	true	<img 24x18 ee6b1a604305>
bin big	true	<img 24x18 ee6b1a604305>
binarization	true	<img 24x18 ee6b1a604305>
binarize	true	<img 24x18 ee6b1a604305>
bin alpha	true	"ffffff/255 ffffff/255"
K	true	<img 32x24 e737866dba05>
otsu	true	true	<img 32x24 37d35e509d34>
cvbin 0	true	<img 32x24 721b89ce05e6>
cvbin 1	true	<img 32x24 721b89ce05e6>
cvbin 50	true	<img 32x24 05fd01d69155>
cvbin 100	true	<img 32x24 601fbf0b530d>
cvbin 127	true	<img 32x24 8d29e44fba29>
cvbin 128	true	<img 32x24 61a68bf357f1>
cvbin 200	true	<img 32x24 387d713d371d>
cvbin 254	true	<img 32x24 9ad9ea43f505>
cvbin 255	true	<img 32x24 9ad9ea43f505>
cvbin 256	true	<img 32x24 9ad9ea43f505>
cvbin -1	true	<img 32x24 5a4f7c102205>
cvbin 100.5	true	<img 32x24 601fbf0b530d>
cvbin copy	true	false	<img 32x24 601fbf0b530d>	<img 32x24 e737866dba05>
cvbin copy	true	<img 32x24 37d35e509d34>
cv_binarize	true	<img 32x24 601fbf0b530d>	<img 32x24 601fbf0b530d>	<img 32x24 601fbf0b530d>
gray	true	1
graylevels	true	"255 254 252 250 247 244 240 236 231 226 220 214 207 200 192 183 176 167 159 151 144 138 130 122 115 106 99 90 83 75 67 60 53 48 42 37 31 27 23 18 15 12 9 7 5 3 2 1 0 0 0 0"
cv_resize 16x12	true	true	<img 16x12 d39996a7c445>	"400805/255 68c0f9/255 94f489/255"
cv_resize_copy	true	<img 16x12 d39996a7c445>
cv_resize 64x48	true	true	<img 64x48 6074fa9f0905>	"000000/255 a8c8fe/255 94ec84/255"
cv_resize_copy	true	<img 64x48 6074fa9f0905>
cv_resize 10x7	true	true	<img 10x7 d07a628f371f>	"5f130c/255 7cb5f2/255 77be84/255"
cv_resize_copy	true	<img 10x7 d07a628f371f>
cv_resize 33x24	true	true	<img 33x24 3345dce1af79>	"000000/255 a8c8fe/255 82e783/255"
cv_resize_copy	true	<img 33x24 3345dce1af79>
cv_resize 32x24	true	true	<img 32x24 e737866dba05>	"000000/255 a8c8fe/255 94ec84/255"
cv_resize_copy	true	<img 32x24 e737866dba05>
resize	true	true	<img 32x24 e737866dba05>	"000000/255 a8c8fe/255 94ec84/255"
resize_copy	true	<img 32x24 e737866dba05>
cv_resize 100x10	true	true	<img 100x10 d3b18068a145>	"350304/255 68c2f6/255 c9ef88/255"
cv_resize_copy	true	<img 100x10 d3b18068a145>
cv_resize 1x1	true	true	<img 1x1 0000ff802e24>	"7d787f/255 7d787f/255 7d787f/255"
cv_resize_copy	true	<img 1x1 0000ff802e24>
load bad	true	nil	"image.load_data: invalid image data."
load empty	true	nil	"image.load_data: invalid image data."
load none	false	"bad argument #1 to 'image.load_data' (string expected, got no value)"
load num	true	nil	"image.load_data: invalid image data."
loadf	true	nil	"image.load_file: no such file or directory."
loadf	false	"bad argument #1 to 'image.load_file' (string expected, got no value)"
load_matrix	false	"bad argument #1 to 'image.load_matrix' (string expected, got no value)"
load_matrix	false	"bad argument #1 to 'image.load_matrix' (string expected, got table)"
load_matrix	false	"bad argument #1 to 'image.load_matrix' (string expected, got table)"
load_matrix ragged	false	"bad argument #1 to 'image.load_matrix' (string expected, got table)"
load_matrix str	false	"bad argument #1 to 'image.load_matrix' (string expected, got table)"
load_matrix flat	false	"bad argument #1 to 'image.load_matrix' (string expected, got table)"
load_pixels	false	"bad argument #1 to 'image.load_pixels_data' (string expected, got no value)"
load_pixels	false	"bad argument #2 to 'image.load_pixels_data' (number expected, got no value)"
load_pixels	false	"bad argument #2 to 'image.load_pixels_data' (number expected, got no value)"
load_pixels	false	"bad argument #3 to 'image.load_pixels_data' (number expected, got no value)"
load_pixels short	false	"bad argument #4 to 'image.load_pixels_data' (number expected, got no value)"
load_pixels long	false	"bad argument #4 to 'image.load_pixels_data' (number expected, got no value)"
destroy	true	0	true	false	false	"bad argument #1 to '?' (the image has been destroyed)"
dead twice	true
dead is	true	true	"destroyed image"	"image: destroyed"
A	0	1	252 252 252 249 247 244 242 239 236 234 231 229 226 224 221 218 216 213 211 208 205 203 200 198 195 193 190 187 185 182 180 177 175 172 169 167 164 162 159 156 154 151 149 146 144 141 138 136 133 131 128 125 123 120 118 115 113 110 107 105 102 100 97 95 92 89 87 84 82 79 76 74 71 69 66 64 61 58 56 53 51 48 46 43 40 38 35 33 30 27 25 22 20 17 15 12 9 7 4 2
A	0	2	229 229 229 218 210 203 197 192 187 182 178 173 169 166 162 159 155 152 149 146 143 140 137 134 131 129 126 124 121 119 116 114 112 109 107 105 103 101 98 96 94 92 90 88 86 84 82 81 79 77 75 73 71 70 68 66 64 63 61 59 57 56 54 53 51 49 48 46 45 43 41 40 38 37 35 34 32 31 29 28 27 25 24 22 21 19 18 17 15 14 13 11 10 8 7 6 4 3 2 1
A	0	3	199 199 199 185 175 167 160 154 149 144 140 136 132 128 125 122 118 116 113 110 107 105 102 100 98 95 93 91 89 87 85 83 81 79 78 76 74 72 71 69 67 66 64 63 61 60 58 57 55 54 53 51 50 49 47 46 45 43 42 41 40 39 37 36 35 34 33 32 30 29 28 27 26 25 24 23 22 21 20 19 18 17 16 15 14 13 12 11 10 9 8 7 6 6 5 4 3 2 1 0
A	1	1	255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 254 246 239 231 223 216 208 201 193 185 178 170 162 155 147 140 132 124 117 109 102 94 86 79 71 63 56 48 41 33 25 18 10 2
A	1	2	255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 252 249 245 241 237 233 230 226 222 218 214 211 207 203 199 195 191 188 184 180 176 172 169 165 161 157 153 150 146 142 138 134 131 127 123 119 115 111 108 104 100 96 92 89 85 81 77 73 70 66 62 58 54 51 47 43 39 35 31 28 24 20 16 12 9 5 1
A	1	3	252 249 247 244 242 239 237 234 232 229 227 224 221 219 216 214 211 209 206 204 201 199 196 194 191 188 186 183 181 178 176 173 171 168 166 163 161 158 155 153 150 148 145 143 140 138 135 133 130 127 125 122 120 117 115 112 110 107 105 102 100 97 94 92 89 87 84 82 79 77 74 72 69 67 64 61 59 56 54 51 49 46 44 41 39 36 34 31 28 26 23 21 18 16 13 11 8 6 3 0
A	2	1	255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 253 249 245 240 236 231 227 223 218 214 209 205 200 196 192 187 183 178 174 170 165 161 156 152 147 143 139 134 130 125 121 117 112 108 103 99 94 90 86 81 77 72 68 64 59 55 50 46 41 37 33 28 24 19 15 11 6 2
A	2	2	255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 254 251 248 245 242 238 235 232 229 226 223 220 217 213 210 207 204 201 198 195 192 188 185 182 179 176 173 170 167 163 160 157 154 151 148 145 142 138 135 132 129 126 123 120 117 113 110 107 104 101 98 95 92 89 85 82 79 76 73 70 67 64 60 57 54 51 48 45 42 39 35 32 29 26 23 20 17 14 10 7 4 1
A	2	3	253 251 248 246 243 240 238 235 233 230 228 225 223 220 218 215 212 210 207 205 202 200 197 195 192 189 187 184 182 179 177 174 172 169 167 164 161 159 156 154 151 149 146 144 141 138 136 133 131 128 126 123 121 118 116 113 110 108 105 103 100 98 95 93 90 87 85 82 80 77 75 72 70 67 65 62 59 57 54 52 49 47 44 42 39 36 34 31 29 26 24 21 19 16 14 11 8 6 3 1
B	0	10	234 234 234 234 234 233 233 233 2...932 a7296f2d5a5a
B	1	10	255 255 255 255 255 255 255 255 2...1030 a584e60de42f
B	2	10	255 255 255 255 255 255 255 255 2...1030 f4286f36f090
B	0	50	131 130 130 129 129 128 128 127 127 126 126 125 125 124 123 123 122 122 121 121 120 120 119 118 118 117 117 116 115 115 114 114 113 112 112 111 110 110 109 108 108 107 106 106 105 104 103 103 102 101 100 100 99 98 97 97 96 95 94 93 93 92 91 90 89 88 87 87 86 85 84 83 82 81 80 79 78 77 76 75 74 73 72 71 70 69 68 67 65 64 63 62 61 60 58 57 56 55 53 52 51 49 48 47 45 44 43 41 40 38 37 35 34 32 31 29 27 26 24 22 21 19 17 15 13 12 10 8 6 4 2 0
B	1	50	255 255 255 255 255 255 255 255 2...1030 8ae4c7af6291
B	2	50	223 223 223 223 223 222 222 222 2...877 2137fdf96f88
B	0	80	53 52 52 51 50 49 48 48 47 46 45 44 43 42 42 41 40 39 38 37 36 35 34 33 32 31 30 29 28 27 26 25 24 23 22 21 20 19 18 17 16 15 14 12 11 10 9 8 7 5 4 3 2 0
B	1	80	155 154 153 152 151 150 149 148 1...520 4a3a65a05fe4
B	2	80	90 90 90 90 90 90 90 90 90 90 89 89 89 89 89 89 89 88 88 88 88 88 87 87 87 87 86 86 86 85 85 85 84 84 83 83 83 82 82 81 81 80 80 79 79 78 77 77 76 76 75 74 74 73 72 71 71 70 69 68 67 66 65 65 64 63 61 60 59 58 57 56 54 53 52 50 49 47 45 44 42 40 38 36 33 31 28 25 21 16 9
B	0	90	27 27 26 25 24 23 22 21 20 19 18 17 16 15 14 13 12 11 10 9 8 7 6 5 4 3 2 1
B	1	90	79 78 77 76 75 74 73 72 71 70 69 68 67 66 65 64 63 62 61 60 59 58 57 56 55 54 53 52 51 50 49 48 47 46 45 44 43 42 41 40 39 38 37 36 35 34 33 32 31 30 29 28 27 26 25 24 23 22 21 20 19 18 17 16 15 14 13 12 11 10 9 8 7 6 5 4 3 2 1 0
B	2	90	46 46 46 46 46 46 45 45 45 45 45 45 44 44 44 43 43 43 42 42 41 41 40 40 39 39 38 37 36 36 35 34 33 32 31 30 29 27 26 25 23 21 19 17 14 11 5
B	0	95	15 14 13 12 11 10 9 8 7 6 5 4 3 2 1 0
B	1	95	41 40 39 38 37 36 35 34 33 32 31 30 29 28 27 26 25 24 23 22 21 20 19 18 17 16 15 14 13 12 11 10 9 8 7 6 5 4 3 2 1 0
B	2	95	24 24 24 24 23 23 23 23 22 22 22 21 21 20 19 19 18 17 16 15 13 12 10 7 3
B	0	98	7 6 5 4 3 2 1 0
B	1	98	18 17 16 15 14 13 12 11 10 9 8 7 6 5 4 3 2 1 0
B	2	98	11 10 10 10 10 9 9 8 7 6 4 0
C	10	232 232 232 232 232 232 232 231 231...921 1ad89245b908
C	50	120 120 119 119 118 117 117 116 116 115 115 114 113 113 112 112 111 111 110 109 109 108 107 107 106 106 105 104 104 103 102 102 101 100 99 99 98 97 97 96 95 94 94 93 92 91 91 90 89 88 87 87 86 85 84 83 82 81 81 80 79 78 77 76 75 74 73 72 71 70 69 68 67 66 65 64 63 62 61 60 59 58 56 55 54 53 52 51 49 48 47 46 44 43 42 40 39 38 36 35 33 32 31 29 28 26 25 23 21 20 18 17 15 13 11 10 8 6 4 3 1
C	90	8 7 6 5 4 3 2 1 0
D	0	1	0=100 1=100 2=100 3=99 4=99 5=98 6...1651 473a20c99505
D	0	2	0=100 1=100 2=99 3=98 4=97 5=96 6=...1460 5f8cf1e637ce
D	0	3	0=100 1=99 2=98 3=97 4=96 5=95 6=9...1241 27828a4f357c
D	0	4	
D	0	5	
D	1	1	0=100 1=100 2=100 3=99 4=99 5=99 6...1690 b51f60b20b7d
D	1	2	0=100 1=100 2=99 3=99 4=99 5=99 6=...1689 409205b73156
D	1	3	0=100 1=99 2=99 3=99 4=98 5=98 6=9...1644 d00f05095085
D	1	4	0=66 1=66 2=66 3=66 4=66 5=66 6=66...1687 c33ba7a45f1f
D	1	5	0=33 1=33 2=33 3=33 4=32 5=32 6=32...1562 54da3263d445
D	2	1	0=100 1=100 2=100 3=99 4=99 5=99 6...1690 f17ace86a5c8
D	2	2	0=100 1=100 2=99 3=99 4=99 5=98 6=...1689 5559ba4de91d
D	2	3	0=100 1=100 2=99 3=99 4=98 5=98 6=...1652 cfeca26277aa
D	2	4	0=42 1=42 2=42 3=42 4=42 5=42 6=42...1687 10ca4a8cf6f2
D	2	5	0=18 1=18 2=18 3=18 4=18 5=18 6=18...1580 414996ebb065
P	true	<img 40x30 bfa48b7c28a7>
abs	true	22	1
abs sim	true	22	1
abs region	true	22	1
region 4 args	true	-1	-1
persim0	true	0	0
persim101	true	2	0
persim-101	true	0	0
persim flt	true	2	0
sim0	true	0	0
sim101	true	2	0
sim-90	true	2	0
sim flt	false	"bad argument #3 to '?' (number has no integer representation)"
sim str	true	2	0
bad pt	false	"bad argument #2 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)"
bad pt	false	"bad argument #2 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)"
bad pt	false	"bad argument #2 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)"
bad pt	false	"bad argument #2 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)"
bad pt	false	"bad argument #2 to '?' (index [1] type error, expected table as {x:integer, y:integer, {*color:integer*[, color_offset:integer]}} got {0, 0, {*color:nil*[, color_offset:?]}})"
bad pt	true	2	0
bad pt	true	2	0
bad col	true	-1	-1
neg col	true	-1	-1
rgb pt	true	0	0
5 pt	true	true
is none	false	"bad argument #2 to '?' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
is empty	true	true
is num	false	"bad argument #2 to '?' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
is pt	false	"bad argument #2 to '?' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:nil*[, color_sim:?]})"
is ok	true	false
is miss	true	true
is sim	true	true
is persim	true	true
is persim lower	true	true
is persim higher	true	false
is sim0	true	true
is sim str	true	false
is extra	true	false
xytol 0	true	"0000000000000"
xytol find 0	true	22	1
xytol 1	true	"1111111000111"
xytol find 1	true	22	1
xytol 2	true	"1111111111111"
xytol find 2	true	22	1
xytol 3	true	"1111111111111"
xytol find 3	true	22	1
is_color	false	"bad argument #2 to '?' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
is_color	false	"bad argument #2 to '?' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
is_color	true	false
color_of_point	true	16711680	255
get	true	16711680	255
get {40,0}	true	0	0
get {0,30}	true	0	0
get {39,29}	true	16711680	255
get {1.5,1}	false	"bad argument #2 to '?' (number has no integer representation)"
get {"3",3}	true	16711680	255
get {"x",1}	false	"bad argument #2 to '?' (number expected, got string)"
get {}	false	"bad argument #2 to '?' (number expected, got nil)"
two	false	"bad argument #1 to 'image.is_two_color_in_offset' (number expected, got no value)"
two	true	true
two	true	false
two	false	"bad argument #3 to 'image.is_two_color_in_offset' (number expected, got no value)"
two	true	false
two	true	true
two	true	true
two	false	"bad argument #2 to 'image.is_two_color_in_offset' (number expected, got string)"
inv all	true	{{0,0,detail={{color=255,sim=0}}},{2,0,detail={{color=16711680,sim=0}}}}
order all detail miss	true	{{4,0,detail={{color=16711680,sim=100},{color=255,sim=100},{color=255,sim=100}}},{21,0,detail={{color=16711680,sim=100},{color=255,sim=100},{color=255,sim=100}}},{32,0,detail={{color=16777215,sim=100},{color=65280,sim=100},{color=255,sim=100}}}}
off all	true	{{6,0,detail={{color=16777215}}},{8,0,detail={{color=16777215}}}}
off all2	true	{{6,0,detail={{color=16777215},{color=65280}}},{8,0,detail={{color=16777215},{color=16777215}}}}
off is	true	false
extra fields	true	1	0
csim 3	true	6	0
csim -1	true	6	0
csim mode	true	6	0
csim mode off	true	-1	-1
csim false	true	6	0
imgs	true	<img 64x64 f58c9971237d>	<img 40x30 bfa48b7c28a7>
off 101010	true	808	10	0	59	63
off 1020	true	38	34	24	59	63
off 0	true	0	nil	nil	nil	nil
off ff101010	true	4096	0	0	63	63
off ff000001	true	4096	0	0	63	63
off ff000000	true	4096	0	0	63	63
off 1000000	true	0	nil	nil	nil	nil
off 2ffffff	true	4096	0	0	63	63
order 1	true	"16 6,27 9,19 12,6 14,17 17,5 17,10 20,10 22,1 23,15 24,17 27,24 32,12 33,20 34,3 35,8 37,13"
order 2	true	"16 22,1 34,3 17,5 12,6 35,8 17,10 20,10 32,12 37,13 23,15 14,17 24,17 9,19 33,20 27,24 6,27"
order 3	true	"16 22,1 34,3 17,5 12,6 35,8 20,10 17,10 32,12 37,13 23,15 24,17 14,17 9,19 33,20 27,24 6,27"
order 4	true	"16 37,13 35,8 34,3 33,20 32,12 27,24 24,17 23,15 22,1 20,10 17,5 17,10 14,17 12,6 9,19 6,27"
order 5	true	"16 37,13 35,8 34,3 33,20 32,12 27,24 24,17 23,15 22,1 20,10 17,10 17,5 14,17 12,6 9,19 6,27"
order 6	true	"16 6,27 27,24 33,20 9,19 24,17 14,17 23,15 37,13 32,12 20,10 17,10 35,8 12,6 17,5 34,3 22,1"
order 7	true	"16 6,27 27,24 33,20 9,19 14,17 24,17 23,15 37,13 32,12 17,10 20,10 35,8 12,6 17,5 34,3 22,1"
order 8	true	"16 6,27 9,19 12,6 14,17 17,10 17,5 20,10 22,1 23,15 24,17 27,24 32,12 33,20 34,3 35,8 37,13"
in region	true	-1	-1
region 5500	true	"0 "
region 0055	true	"0 "
region neg	true	"8 17,5 12,6 17,10 20,10 23,15 14,17 24,17 9,19"
region -r	true	"16 22,1 34,3 17,5 12,6 35,8 17,10 20,10 32,12 37,13 23,15 14,17 24,17 9,19 33,20 27,24 6,27"
left point	true	"63 9,2 3,3 21,4 36,4 12,5 23,5 25,5 28,5 11,6 30,6 31,6 39,7 11,8 12,8 18,8 35,8 2,9 4,9 15,9 22,9 37,9 39,9 25,10 5,11 7,11 14,11 3,12 14,12 23,12 26,12 5,13 24,14 5,15 13,15 10,16 14,16 19,16 8,17 26,17 2,18 17,19 27,19 24,20 28,20 38,20 14,21 20,21 17,22 15,23 12,24 34,25 5,26 23,26 24,26 27,26 32,26 33,26 34,26 35,26 38,26 10,27 33,27 27,28"
gsim -100	true	"1 1,0"
gsim n -100	true	1	0
is gsim -100	true	true	true	true
gsim -90	true	"1 1,0"
gsim n -90	true	1	0
is gsim -90	true	true	true	true
gsim -80	true	"2 0,0 1,0"
gsim n -80	true	0	0
is gsim -80	true	true	true	true
gsim -50	true	"3 0,0 2,0 1,0"
gsim n -50	true	0	0
is gsim -50	true	true	true	true
gsim 0	true	"4 0,0 2,0 1,0 3,0"
gsim n 0	true	0	0
is gsim 0	true	true	true	true
gsim 50	true	"3 0,0 2,0 1,0"
gsim n 50	true	0	0
is gsim 50	true	true	true	false
gsim 80	true	"2 0,0 1,0"
gsim n 80	true	0	0
is gsim 80	true	true	true	false
gsim 90	true	"1 1,0"
gsim n 90	true	1	0
is gsim 90	true	false	true	false
gsim 101	true	"1 1,0"
gsim n 101	true	1	0
is gsim 101	true	false	false	false
gsim 255	true	"1 1,0"
gsim n 255	true	1	0
is gsim 255	true	false	false	false
psim -100	true	"3 0,0 2,0 3,0"	true	true	true
psim -90	true	"3 0,0 2,0 3,0"	true	true	true
psim 0	true	"4 0,0 1,0 2,0 3,0"	true	true	true
psim 80	true	"2 0,0 1,0"	true	true	false
psim 100	true	"1 1,0"	false	true	false
psim 101	true	"1 1,0"	false	false	false
col 25bit	true	"1 1,0"	"0 "
is_color	true	true
xytol out	true	true
two 101010 111111 10101	true	true
two 101010 121111 10101	true	false
two 101010 20ffff ff010101	true	true
two 101010 101010 ff000000	true	true
two 101010 101010 ff000001	true	true
two 101010 111111 ff000000	true	false
two 101010 101110 ff000100	true	true
two 101010 201010 ff000100	true	true
two 0 ffffff 1000000	true	false
two 0 ffffff ffffff	true	true
]==]
local at, missing = 1, {}
for line in want:gmatch('[^\n]+') do
  local i = at while got[i] and got[i] ~= line do i = i + 1 end
  if got[i] then at = i + 1 else missing[#missing + 1] = line:sub(1, 300) end
end
assert(#missing == 0, #missing .. ' lines differ:\n' .. table.concat(missing, '\n', 1, math.min(#missing, 10)))
