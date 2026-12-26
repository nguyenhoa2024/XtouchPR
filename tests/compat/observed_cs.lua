-- The same calls as on the original engine (iPhone 6s, iOS 15.8.8, version 1.3.8, 2026-12-23) and the lines it printed; each has to appear again. Long lines: length and hash. Left out: lines with the
-- names of files or line numbers, and those that hang on the last digits of its 32 bit arithmetic. Pictures: how find_image scores, merges and orders its hits, areas, masks; matrices of image.cv; dictionaries
-- of characters; tensors from pictures and matrices; sliders. "area tight-1" is the answer of the newest original (1.3.8-20261225): a match has to lie inside the area, the old one let it stick out by one pixel.
local lines = {} local function print(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end lines[#lines + 1] = table.concat(t, '\t') end
local function short(x) if #x <= 110 then return x end local v = 5381 for i = 1, #x do v = (v * 33 + x:byte(i)) & 0xffffffffffff end return ('%s #%d %x'):format(x:match('^[^\t]*'), #x, v) end
local function told(name, want) local have = {} for _, x in ipairs(lines) do x = short(x) have[x] = (have[x] or 0) + 1 end lines = {} local n = 0 for x in want:gmatch('[^\n]+') do n = n + 1 if (have[x] or 0) < 1 then local key, near = x:match('^[^\t#]*'), '' for y in pairs(have) do if y:sub(1, #key) == key then near = near .. '\n  have ' .. y end end error(name .. ': want ' .. x .. near, 0) end have[x] = have[x] - 1 end end
local function s(v, d) d = d or 0 if type(v) == 'table' then if d > 2 then return '{…}' end local k = {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) local o = {} for i, a in ipairs(k) do if i > 14 then o[#o + 1] = '…' break end o[#o + 1] = tostring(a) .. '=' .. s(v[a], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif type(v) == 'string' then return ('%q'):format(#v > 300 and v:sub(1, 300) .. '…' .. #v or v):gsub('\\\n', '\\n') elseif type(v) == 'function' or type(v) == 'userdata' or type(v) == 'thread' then return type(v) end return math.type(v) and math.type(v) .. ' ' .. tostring(v) or tostring(v) end
local function t(name, f, ...) local r = table.pack(pcall(f, ...)) local o = {} for i = 1, r.n do o[i] = (s(r[i]):gsub('0x%x+', '0x')) end print(name, table.concat(o, ' | ')) end
local function pic(w, h) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, ((x * 13 % 256) << 16) | ((y * 29 % 256) << 8) | ((x * y) % 256)) end end return i end
local function solid(w, h, c) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, c) end end return i end
local function dump(i) local o = {} local w, h = i:size() for y = 0, h - 1 do local r = {} for x = 0, w - 1 do r[#r + 1] = ('%06x'):format(i:get_color(x, y)) end o[#o + 1] = table.concat(r, ' ') end return w .. 'x' .. h .. ':' .. table.concat(o, '/') end
do -- find_image: scores
local function show(r) if type(r) ~= 'table' then return tostring(r) end local o = {} for i, v in ipairs(r) do if i > 5 then break end o[#o + 1] = ('%s,%s=%.4f'):format(v.x, v.y, v.confidence) end return #r .. ' ' .. table.concat(o, ' ') end
local base = solid(20, 16, 0x202020) for y = 4, 11 do for x = 5, 12 do base:set_color(x, y, 0xffffff) end end
for _, c in ipairs { { 'new', image.new(5, 5) }, { 'black', solid(5, 5, 0) }, { 'g20', solid(5, 5, 0x202020) }, { 'g30', solid(5, 5, 0x303030) }, { 'g40', solid(5, 5, 0x404040) }, { 'g60', solid(5, 5, 0x606060) }, { 'g80', solid(5, 5, 0x808080) }, { 'gc0', solid(5, 5, 0xc0c0c0) }, { 'white', solid(5, 5, 0xffffff) }, { 'red', solid(5, 5, 0xff0000) }, { 'green', solid(5, 5, 0x00ff00) }, { 'blue', solid(5, 5, 0x0000ff) }, { 'b20', solid(5, 5, 0x202040) }, { 'r20', solid(5, 5, 0x402020) } } do t('all ' .. c[1], function() return show(base:find_image(c[2], { find_all = true, confidence_threshold = 0 })) end) t('sixty ' .. c[1], function() return show(base:find_image(c[2], { find_all = true, confidence_threshold = 60 })) end) t('one0 ' .. c[1], function() return base:find_image(c[2], 0) end) t('one' .. c[1], function() return base:find_image(c[2], { confidence_threshold = 50 }) end) end
local flat = solid(8, 8, 0x505050) for _, c in ipairs { 0x505050, 0x404040, 0x606060, 0xffffff, 0, 0x808080, 0x505060 } do t(('flat on flat %06x'):format(c), function() return show(flat:find_image(solid(8, 8, c), { find_all = true, confidence_threshold = 0 })) end) end
for _, c in ipairs { 0x505050, 0x404040, 0x606060, 0xffffff, 0, 0x808080, 0x505060, 0x010101 } do t(('black ground %06x'):format(c), function() return show(solid(8, 8, 0):find_image(solid(8, 8, c), { find_all = true, confidence_threshold = 0 })) end) end
local P = pic(24, 20) local C = P:crop(5, 5, 12, 11) t('pic', function() return show(P:find_image(C, { find_all = true, confidence_threshold = 0 })) end) t('pic90', function() return show(P:find_image(C, { find_all = true, confidence_threshold = 90 })) end) local N = C:copy() for i = 0, 5 do N:set_color(i, i, 0xffffff) end t('noisy', function() return show(P:find_image(N, { find_all = true, confidence_threshold = 10 })) end) t('noisy1', function() return P:find_image(N, 50) end) t('noisy2', function() return P:find_image(N, 95) end) t('neg', function() local I = C:copy() for y = 0, 5 do for x = 0, 6 do I:set_color(x, y, 0xffffff ~ C:get_color(x, y)) end end return show(P:find_image(I, { find_all = true, confidence_threshold = 0 })) end)
told('find_image: scores', [=[
all new	true | "0 "
sixty new	true | "0 "
one0 new	true | integer -1 | integer -1
onenew	true | integer -1 | integer -1
sixty black	true | "4 0,11=90.7669 15,11=90.7669 1,0=69.3652 12,0=69.3652"
one0 black	true | integer 0 | integer 0
oneblack	true | integer 0 | integer 0
all g20	true | "7 0,11=100.0000 15,11=100.0000 1,0=83.3855 12,0=83.3855 10,11=54.5504"
sixty g20	true | "4 0,11=100.0000 15,11=100.0000 1,0=83.3855 12,0=83.3855"
one0 g20	true | integer 0 | integer 0
oneg20	true | integer 0 | integer 0
all g30	true | "8 0,11=97.8054 15,11=97.8054 1,0=84.0742 12,0=84.0742 10,11=60.2286"
sixty g30	true | "5 0,11=97.8054 15,11=97.8054 1,0=84.0742 12,0=84.0742 10,11=60.2286"
one0 g30	true | integer 0 | integer 0
oneg30	true | integer 0 | integer 0
one0 g60	true | integer 0 | integer 0
oneg60	true | integer 0 | integer 0
sixty g80	true | "0 "
oneg80	true | integer -1 | integer -1
sixty gc0	true | "4 8,7=88.8576 4,3=61.4840 9,3=61.4840 4,8=61.4840"
one0 gc0	true | integer 5 | integer 4
onegc0	true | integer 5 | integer 4
one0 white	true | integer 5 | integer 4
onewhite	true | integer 5 | integer 4
all red	true | "0 "
sixty red	true | "0 "
one0 red	true | integer -1 | integer -1
onered	true | integer -1 | integer -1
all green	true | "0 "
sixty green	true | "0 "
one0 green	true | integer -1 | integer -1
onegreen	true | integer -1 | integer -1
all blue	true | "0 "
sixty blue	true | "0 "
one0 blue	true | integer -1 | integer -1
oneblue	true | integer -1 | integer -1
all b20	true | "8 0,11=97.0581 15,11=97.0581 1,0=82.5140 12,0=82.5140 10,11=57.2523"
sixty b20	true | "4 0,11=97.0581 15,11=97.0581 1,0=82.5140 12,0=82.5140"
one0 b20	true | integer 0 | integer 0
oneb20	true | integer 0 | integer 0
all r20	true | "8 0,11=97.0581 15,11=97.0581 1,0=82.5140 12,0=82.5140 10,11=57.2523"
sixty r20	true | "4 0,11=97.0581 15,11=97.0581 1,0=82.5140 12,0=82.5140"
one0 r20	true | integer 0 | integer 0
oner20	true | integer 0 | integer 0
flat on flat 505050	true | "1 0,0=100.0000"
flat on flat 404040	true | "1 0,0=98.0965"
flat on flat 606060	true | "1 0,0=98.2614"
flat on flat ffffff	true | "0 "
flat on flat 000000	true | "1 0,0=48.1116"
flat on flat 808080	true | "1 0,0=85.9031"
flat on flat 505060	true | "1 0,0=99.4020"
black ground 505050	true | "1 0,0=48.1116"
black ground 404040	true | "1 0,0=65.3387"
black ground 606060	true | "1 0,0=28.7677"
black ground ffffff	true | "0 "
black ground 000000	true | "1 0,0=100.0000"
black ground 808080	true | "0 "
black ground 505060	true | "1 0,0=41.4716"
black ground 010101	true | "1 0,0=99.9908"
pic90	true | "1 5,5=100.0000"
noisy	true | "7 7,5=85.1849 4,13=70.2676 14,5=64.8437 0,5=64.0269 11,13=52.9401"
noisy1	true | integer 7 | integer 5
noisy2	true | integer -1 | integer -1
neg	true | "6 9,12=77.6504 15,10=66.3663 11,3=66.0373 6,7=56.7191 2,12=53.2100"
]=]) end
do -- find_image: small templates
local function show(r) if type(r) ~= 'table' then return tostring(r) end local o = {} for i, v in ipairs(r) do o[#o + 1] = ('%s,%s=%.5f'):format(v.x, v.y, v.confidence) end return #r .. ' ' .. table.concat(o, ' ') end
local function mk(w, h, f) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, f(x, y)) end end return i end local G = 0x010101
local function m(name, I, T) t(name, function() return show(I:find_image(T, { find_all = true, confidence_threshold = 0 })) end) end
for _, c in ipairs { { 80, 80, 80, 96 }, { 80, 96, 80, 80 }, { 80, 96, 96, 80 }, { 0, 80, 0, 80 }, { 0, 80, 0, 64 }, { 0, 0, 0, 80 }, { 0, 80, 0, 0 }, { 0, 255, 0, 200 }, { 0, 255, 50, 200 }, { 10, 20, 20, 10 }, { 100, 200, 110, 210 }, { 100, 200, 110, 190 }, { 100, 200, 90, 210 } } do m(('half %d %d %d %d'):format(table.unpack(c)), mk(8, 8, function(x) return (x < 4 and c[1] or c[2]) * G end), mk(8, 8, function(x) return (x < 4 and c[3] or c[4]) * G end)) m(('halfv %d %d %d %d'):format(table.unpack(c)), mk(8, 8, function(x, y) return (y < 4 and c[1] or c[2]) * G end), mk(8, 8, function(x, y) return (y < 4 and c[3] or c[4]) * G end)) m(('line %d %d %d %d'):format(table.unpack(c)), mk(8, 8, function(x) return (x % 2 < 1 and c[1] or c[2]) * G end), mk(8, 8, function(x) return (x % 2 < 1 and c[3] or c[4]) * G end)) m(('two %d %d %d %d'):format(table.unpack(c)), mk(2, 1, function(x) return (x % 2 < 1 and c[1] or c[2]) * G end), mk(2, 1, function(x) return (x % 2 < 1 and c[3] or c[4]) * G end)) end
m('col', solid(6, 6, 0x102030), solid(6, 6, 0x302010)) m('col2', solid(6, 6, 0x804020), solid(6, 6, 0x705030)) m('col3', solid(6, 6, 0x804020), solid(6, 6, 0x204080)) m('col4', solid(6, 6, 0xf00000), solid(6, 6, 0x00f000)) m('col5', solid(6, 6, 0xff8000), solid(6, 6, 0xffa020)) m('col6', solid(6, 6, 0xff8000), solid(6, 6, 0xff8030)) m('col7', solid(6, 6, 0xff8000), solid(6, 6, 0xcf8000)) m('col8', solid(6, 6, 0xff8000), solid(6, 6, 0xff5000)) m('col9', solid(6, 6, 0xffff00), solid(6, 6, 0xffff80))
local row = { 255, 250, 240, 200, 100, 0, 100, 200, 240, 250, 255, 255, 255, 255, 0, 255, 0, 254, 0, 253 } m('one px', mk(#row, 1, function(x) return row[x + 1] * G end), solid(1, 1, 0xffffff)) m('one px v', mk(1, #row, function(_, y) return row[y + 1] * G end), solid(1, 1, 0xffffff)) m('one px2', mk(#row, 2, function(x, y) return row[(x + y) % #row + 1] * G end), solid(1, 1, 0xffffff)) m('ff px', solid(5, 5, 0xffffff), solid(1, 1, 0xffffff))
told('find_image: small templates', [=[
half 80 80 80 96	true | "1 0,0=99.11020"
halfv 80 80 80 96	true | "1 0,0=99.11020"
line 80 80 80 96	true | "1 0,0=99.11020"
two 80 80 80 96	true | "1 0,0=99.11020"
half 80 96 80 80	true | "1 0,0=99.11020"
halfv 80 96 80 80	true | "1 0,0=99.11020"
line 80 96 80 80	true | "1 0,0=99.11020"
two 80 96 80 80	true | "1 0,0=99.11020"
half 80 96 96 80	true | "1 0,0=98.26341"
halfv 80 96 96 80	true | "1 0,0=98.26341"
line 80 96 96 80	true | "1 0,0=98.26341"
two 80 96 96 80	true | "1 0,0=98.26341"
half 0 80 0 80	true | "1 0,0=100.00000"
halfv 0 80 0 80	true | "1 0,0=100.00000"
line 0 80 0 80	true | "1 0,0=100.00000"
two 0 80 0 80	true | "1 0,0=100.00000"
half 0 80 0 64	true | "1 0,0=98.94616"
halfv 0 80 0 64	true | "1 0,0=98.94616"
line 0 80 0 64	true | "1 0,0=98.94616"
two 0 80 0 64	true | "1 0,0=98.94616"
half 0 0 0 80	true | "1 0,0=72.43748"
halfv 0 0 0 80	true | "1 0,0=72.43748"
line 0 0 0 80	true | "1 0,0=72.43748"
two 0 0 0 80	true | "1 0,0=72.43748"
half 0 80 0 0	true | "1 0,0=72.43748"
halfv 0 80 0 0	true | "1 0,0=72.43748"
line 0 80 0 0	true | "1 0,0=72.43748"
two 0 80 0 0	true | "1 0,0=72.43748"
half 0 255 0 200	true | "1 0,0=93.63442"
halfv 0 255 0 200	true | "1 0,0=93.63442"
line 0 255 0 200	true | "1 0,0=93.63442"
two 0 255 0 200	true | "1 0,0=93.63442"
half 0 255 50 200	true | "1 0,0=88.54414"
halfv 0 255 50 200	true | "1 0,0=88.54414"
line 0 255 50 200	true | "1 0,0=88.54414"
two 0 255 50 200	true | "1 0,0=88.54414"
half 10 20 20 10	true | "1 0,0=99.08780"
halfv 10 20 20 10	true | "1 0,0=99.08780"
line 10 20 20 10	true | "1 0,0=99.08780"
two 10 20 20 10	true | "1 0,0=99.08780"
half 100 200 110 210	true | "1 0,0=99.58506"
halfv 100 200 110 210	true | "1 0,0=99.58506"
line 100 200 110 210	true | "1 0,0=99.58506"
two 100 200 110 210	true | "1 0,0=99.58506"
half 100 200 110 190	true | "1 0,0=99.56731"
halfv 100 200 110 190	true | "1 0,0=99.56731"
line 100 200 110 190	true | "1 0,0=99.56731"
two 100 200 110 190	true | "1 0,0=99.56731"
half 100 200 90 210	true | "1 0,0=99.57647"
halfv 100 200 90 210	true | "1 0,0=99.57647"
line 100 200 90 210	true | "1 0,0=99.57647"
two 100 200 90 210	true | "1 0,0=99.57647"
col	true | "1 0,0=94.02994"
col2	true | "1 0,0=98.22224"
col3	true | "1 0,0=57.39694"
col4	true | "0 "
col5	true | "1 0,0=97.29579"
col6	true | "1 0,0=96.87766"
col7	true | "1 0,0=96.58391"
col8	true | "1 0,0=96.74010"
col9	true | "1 0,0=83.86622"
one px2 #323 189a0e84400a
ff px #321 66f437f5233e
]=]) end
do -- find_image: several hits
local function show(r) if type(r) ~= 'table' then return tostring(r) end local o = {} for i, v in ipairs(r) do if i > 40 then break end o[#o + 1] = ('%s,%s=%.6f'):format(v.x, v.y, v.confidence) end return #r .. ' ' .. table.concat(o, ' ') end
local function mk(w, h, f) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, f(x, y)) end end return i end local G = 0x010101
local function m(name, I, T, c) print(name, show(I:find_image(T, { find_all = true, confidence_threshold = c or 0 })), I:find_image(T, c or 0)) end
for _, z in ipairs { { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 4 }, { 5, 5 }, { 1, 3 }, { 3, 1 }, { 2, 5 } } do m(('uniform white %dx%d'):format(z[1], z[2]), solid(11, 9, 0xffffff), solid(z[1], z[2], 0xffffff)) m(('uniform grey %dx%d'):format(z[1], z[2]), solid(11, 9, 0x505050), solid(z[1], z[2], 0x505050)) m(('uniform other %dx%d'):format(z[1], z[2]), solid(11, 9, 0x505050), solid(z[1], z[2], 0x404040)) end
local base = solid(20, 16, 0x202020) for y = 4, 11 do for x = 5, 12 do base:set_color(x, y, 0xffffff) end end
m('g20', base, solid(5, 5, 0x202020)) m('white', base, solid(5, 5, 0xffffff)) m('g60', base, solid(5, 5, 0x606060)) m('g20 3', base, solid(3, 3, 0x202020)) m('g20 2', base, solid(2, 2, 0x202020)) m('white 3', base, solid(3, 3, 0xffffff)) m('white 8', base, solid(8, 8, 0xffffff)) m('white 9', base, solid(9, 9, 0xffffff))
local B = mk(40, 30, function(x, y) return ((x // 4 + y // 4) % 2) * 0xffffff end) m('chess', B, B:crop(4, 4, 12, 12)) m('chess90', B, B:crop(4, 4, 12, 12), 90) m('chess99', B, B:crop(4, 4, 12, 12), 99.9)
local K = mk(60, 40, function() return 0x336699 end) local D = mk(6, 6, function(x, y) return (x * 40 << 16) | (y * 40 << 8) | 0x80 end) for _, p in ipairs { { 3, 3 }, { 20, 3 }, { 41, 5 }, { 8, 20 }, { 14, 22 }, { 50, 33 }, { 30, 30 }, { 33, 33 } } do K:draw_image(D, { left = p[1], top = p[2] }) end m('icons', K, D, 90) m('icons50', K, D, 50) m('icons0', K, D, 0)
told('find_image: several hits', [=[
uniform grey 2x2	1 9,7=100.000000	0	0
uniform other 2x2	1 9,7=98.096537	0	0
uniform white 4x4	1 7,5=100.000000	0	0
uniform grey 4x4	1 7,5=100.000000	0	0
uniform other 4x4	1 7,5=98.096537	0	0
uniform white 5x5	1 6,4=100.000000	0	0
uniform grey 5x5	1 6,4=100.000000	0	0
uniform other 5x5	1 6,4=98.096537	0	0
uniform white 2x5	1 9,4=100.000000	0	0
uniform grey 2x5	1 9,4=100.000000	0	0
g20 3	5 17,13=100.000000 3,2=57.517385 12,2=57.517385 3,11=57.517385 12,11=57.517385	0	0
white 8	1 5,4=100.000000	5	4
chess	4 4,20=100.000000 12,20=100.000000 20,20=100.000000 28,20=100.000000	0	0
chess90	4 4,20=100.000000 12,20=100.000000 20,20=100.000000 28,20=100.000000	0	0
chess99	4 4,20=100.000000 12,20=100.000000 20,20=100.000000 28,20=100.000000	0	0
icons #125 f46f3f358320
]=]) end
do -- find_image: windows
local function show(r) if type(r) ~= 'table' then return tostring(r) end local o = {} for i, v in ipairs(r) do if i > 40 then break end o[#o + 1] = ('%s,%s=%.5f'):format(v.x, v.y, v.confidence) end return #r .. ' ' .. table.concat(o, ' ') end
local function m(name, I, T, c) print(name, show(I:find_image(T, { find_all = true, confidence_threshold = c or 0 }))) end
local P = pic(24, 20) local C = P:crop(5, 5, 12, 11) m('full', P, C) m('win', P:crop(12, 5, 19, 11), C) m('win2', P:crop(12, 5, 20, 11), C) m('win3', P:crop(11, 5, 19, 11), C) m('win4', P:crop(12, 4, 19, 12), C) m('win5', P:crop(10, 3, 21, 13), C)
print(dump(P:crop(12, 5, 19, 11))) print(dump(C))
local function chan(i, mask) local c = i:copy() local w, h = c:size() for y = 0, h - 1 do for x = 0, w - 1 do c:set_color(x, y, c:get_color(x, y) & mask) end end return c end
for _, k in ipairs { 0xff0000, 0x00ff00, 0x0000ff } do m(('ch %06x'):format(k), chan(P, k), chan(C, k)) m(('chw %06x'):format(k), chan(P:crop(12, 5, 19, 11), k), chan(C, k)) end
told('find_image: windows', [=[
win	1 0,0=81.16986
win2	1 0,0=81.16986
win3	1 0,0=85.81304
win4	1 0,1=81.16986
win5	1 0,2=89.90169
8x7:9c913c a99141 b69146 c3914b d09150 dd9155 ea915a f7915f/9cae48 a9ae4e b6ae54 c3ae5a d0ae60 ddae66 eaae6c f7ae72/9ccb54 a9cb5b b6cb62 c3cb69 d0cb70 ddcb77 eacb7e f7cb85/9ce860 a9e868 b6e870 c3e878 d0e880 dde888 eae890 f7e898/9c056c a90575 b6057e c30587 d00590 dd0599 ea05a2 f705ab/9c2278 a92282 b6228c c32296 d022a0 dd22aa ea22b4 f722be/9c3f84 a93f8f b63f9a c33fa5 d03fb0 dd3fbb ea3fc6 f73fd1 #395 1ec7ae717acb
8x7:419119 4e911e 5b9123 689128 75912d 829132 8f9137 9c913c/41ae1e 4eae24 5bae2a 68ae30 75ae36 82ae3c 8fae42 9cae48/41cb23 4ecb2a 5bcb31 68cb38 75cb3f 82cb46 8fcb4d 9ccb54/41e828 4ee830 5be838 68e840 75e848 82e850 8fe858 9ce860/41052d 4e0536 5b053f 680548 750551 82055a 8f0563 9c056c/412232 4e223c 5b2246 682250 75225a 822264 8f226e 9c2278/413f37 4e3f42 5b3f4d 683f58 753f63 823f6e 8f3f79 9c3f84 #395 899a99772248
chw ff0000	1 0,0=81.84399
ch 00ff00	2 16,5=100.00000 16,13=81.40150
chw 00ff00	1 0,0=100.00000
chw 0000ff	1 0,0=91.20752
]=]) end
do -- find_image: masks and options
local function show(r) if type(r) ~= 'table' then return tostring(r) end local o = {} for i, v in ipairs(r) do if i > 40 then break end o[#o + 1] = ('%s,%s=%.5f'):format(v.x, v.y, v.confidence) end return #r .. ' ' .. table.concat(o, ' ') end
local function mk(w, h, f) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, f(x, y)) end end return i end local G = 0x010101
local function m(name, I, T, o, ...) o = o or {} o.find_all = true o.confidence_threshold = o.confidence_threshold or 0 local r = table.pack(pcall(I.find_image, I, T, o, ...)) o.find_all = nil local q = table.pack(pcall(I.find_image, I, T, o, ...)) print(name, r[1] and show(r[2]) or r[2], q[2], q[3], q.n) end
local I, T = mk(8, 8, function(x) return (x < 4 and 80 or 160) * G end), mk(8, 8, function(x) return (x < 4 and 80 or 100) * G end)
local W, K, H, Q = solid(8, 8, 0xffffff), solid(8, 8, 0), mk(8, 8, function(x) return x < 4 and 0xffffff or 0 end), mk(8, 8, function(x) return x < 6 and 0xffffff or 0 end)
m('no mask', I, T) m('mask white', I, T, { mask = W }) m('mask black', I, T, { mask = K }) m('mask half', I, T, { mask = H }) m('mask 6', I, T, { mask = Q }) m('mask grey', I, T, { mask = solid(8, 8, 0x808080) }) m('mask size', I, T, { mask = solid(4, 4, 0xffffff) }) m('mask bad', I, T, { mask = 5 }) m('mask new', I, T, { mask = image.new(8, 8) }) m('mask red', I, T, { mask = solid(8, 8, 0xff0000) })
local A = mk(60, 40, function() return 0x336699 end) local D = mk(12, 12, function(x, y) return (x * 20 << 16) | (y * 20 << 8) | 0x80 end) for _, p in ipairs { { 3, 3 }, { 20, 3 }, { 41, 21 }, { 8, 20 } } do A:draw_image(D, { left = p[1], top = p[2] }) end
local MM = mk(12, 12, function(x, y) return (x - 5.5) ^ 2 + (y - 5.5) ^ 2 < 30 and 0xffffff or 0 end) local E = D:copy() for i = 0, 11 do E:set_color(i, 0, 0xffffff) E:set_color(0, i, 0xffffff) end
m('A D', A, D, { confidence_threshold = 60 }) m('A E', A, E, { confidence_threshold = 60 }) m('A E mask', A, E, { confidence_threshold = 60, mask = MM }) m('A E mask 95', A, E, { confidence_threshold = 95, mask = MM }) for _, d in ipairs { 0.9, 0.75, 0.5, 0.3, 0.25, 0.1 } do m('down ' .. d, A, D, { confidence_threshold = 80, downscale = d }) m('down mask ' .. d, A, E, { confidence_threshold = 80, downscale = d, mask = MM }) end m('down 0', A, D, { downscale = 0, confidence_threshold = 90 }) m('down 0.05', A, D, { downscale = 0.05, confidence_threshold = 90 }) m('down 2', A, D, { downscale = 2, confidence_threshold = 90 }) m('down s', A, D, { downscale = '0.5', confidence_threshold = 90 }) m('down x', A, D, { downscale = 'x', confidence_threshold = 90 })
m('th -5', A, D, { confidence_threshold = -5 }) m('th 101', A, D, { confidence_threshold = 101 }) m('th 100', A, D, { confidence_threshold = 100 }) m('th s', A, D, { confidence_threshold = '90' }) m('th x', A, D, { confidence_threshold = 'x' }) m('sim', A, E, { sim = 50 })
t('default', A.find_image, A, D) t('default all', function() return show(A:find_image(D, { find_all = true })) end) t('default E', A.find_image, A, E) t('num s', A.find_image, A, D, '90') t('num x', A.find_image, A, D, 'x') t('nil', A.find_image, A, D, nil) t('nil area', A.find_image, A, D, nil, 10, 0, 59, 39) t('bool', A.find_image, A, D, true) t('area', A.find_image, A, D, 90, 10, 0, 59, 39) t('area tight', A.find_image, A, D, 90, 20, 3, 31, 14) t('area tight-1', A.find_image, A, D, 90, 20, 3, 30, 14) t('area small', A.find_image, A, D, 90, 20, 3, 25, 9) t('area rev', A.find_image, A, D, 90, 59, 39, 0, 0) t('area neg', A.find_image, A, D, 90, -10, -10, 500, 500) t('area out', A.find_image, A, D, 90, 100, 100, 200, 200) t('area 0', A.find_image, A, D, 90, 0, 0, 0, 0) t('area part', A.find_image, A, D, 90, 10) t('area part2', A.find_image, A, D, 90, 10, 0) t('area part3', A.find_image, A, D, 90, 10, 0, 50) t('area s', A.find_image, A, D, 90, '10', '0', '59', '39') t('area f', A.find_image, A, D, 90, 10.5, 0, 59, 39) t('area x', A.find_image, A, D, 90, 'x') t('all area', function() return show(A:find_image(D, { find_all = true, confidence_threshold = 90 }, 10, 0, 59, 39)) end) t('all none', function() return A:find_image(solid(12, 12, 0xff0000), { find_all = true }) end) t('big', function() return D:find_image(A, 50) end) t('big all', function() return D:find_image(A, { find_all = true }) end)
told('find_image: masks and options', [=[
mask black	1 0,0=100.00000	0	0	3
mask 6	1 0,0=98.68389	0	0	3
mask size #225 b51518a1abb
mask bad #160 f9747200f8ff
mask new	1 0,0=100.00000	0	0	3
mask red	1 0,0=98.95967	0	0	3
A D #203 c5b2714f8d0e
down 2	4 3,3=100.00000 20,3=100.00000 8,20=100.00000 41,21=100.00000	3	3	3
down x #192 d8463a241d74
th -5 #219 76cbda7737e4
th 100	4 3,3=100.00000 20,3=100.00000 8,20=100.00000 41,21=100.00000	3	3	3
th s	4 3,3=100.00000 20,3=100.00000 8,20=100.00000 41,21=100.00000	3	3	3
th x #212 edf0588262c
default	true | integer 3 | integer 3
default all	true | "4 3,3=100.00000 20,3=100.00000 8,20=100.00000 41,21=100.00000"
default E	true | integer -1 | integer -1
bool	false | "bad argument #2(options) to ':find_image' (opt.number.table expected, got boolean)"
area	true | integer 20 | integer 3
area tight	true | integer 20 | integer 3
area tight-1	true | integer -1 | integer -1
area small	true | integer -1 | integer -1
area out	true | integer -1 | integer -1
area 0	true | integer 3 | integer 3
area part	true | integer 20 | integer 3
area part2	true | integer 20 | integer 3
area part3	true | integer 20 | integer 3
area s	true | integer 20 | integer 3
area f	false | "bad argument #3(start_x) to ':find_image' (opt.integer.nil expected, got float)"
area x	false | "bad argument #3(start_x) to ':find_image' (opt.integer.nil expected, got string)"
all area	true | "2 20,3=100.00000 41,21=100.00000"
all none	true | {}
big	true | integer -1 | integer -1
big all	true | {}
]=]) end
do -- find_image, find_color: areas
local function mk(w, h, f) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do i:set_color(x, y, f(x, y)) end end return i end
local A = mk(60, 40, function() return 0x336699 end) local D = mk(12, 12, function(x, y) return (x * 20 << 16) | (y * 20 << 8) | 0x80 end) A:draw_image(D, { left = 20, top = 13 })
local base = { 20, 13, 31, 24 } for k = 1, 4 do for d = -4, 4 do local r = { table.unpack(base) } r[k] = r[k] + d t(('area %d %+d'):format(k, d), A.find_image, A, D, 99, table.unpack(r)) end end
t('both', A.find_image, A, D, 99, 20, 13, 30, 23) t('both2', A.find_image, A, D, 99, 20, 13, 29, 23) t('both3', A.find_image, A, D, 99, 20, 13, 29, 22) t('all z', A.find_image, A, D, 99, 0, 0, 0, 5) t('all z2', A.find_image, A, D, 99, 0, 0, 59, 0) t('all z3', A.find_image, A, D, 99, 0, 0, -1, -1) t('eqs', A.find_image, A, D, 99, 5, 5, 5, 5) t('r0', A.find_image, A, D, 99, 10, 0, 0, 0) t('l only', A.find_image, A, D, 99, 21) t('l only 2', A.find_image, A, D, 99, nil, 14) t('r only', A.find_image, A, D, 99, nil, nil, 25) t('b only', A.find_image, A, D, 99, nil, nil, nil, 20) t('r ok', A.find_image, A, D, 99, nil, nil, 45) t('b ok', A.find_image, A, D, 99, nil, nil, nil, 30)
for k = 1, 4 do for _, v in ipairs { 'x', 1.5, true, {} } do local r = { 1, 1, 50, 38 } r[k] = v t(('err %d %s'):format(k, type(v)), A.find_image, A, D, 99, table.unpack(r)) t(('serr %d %s'):format(k, type(v)), screen.find_image, D, 99, table.unpack(r)) end end t('float int', A.find_image, A, D, 99, 1.0, 1.0, 50.0, 38.0) t('opt all bad', A.find_image, A, D, { find_all = 'x' }) t('opt all 0', function() return type(A:find_image(D, { find_all = 0 })) end) t('opt mask bad', screen.find_image, D, { mask = 5 }) t('opt mask sz', screen.find_image, D, { mask = image.new(3, 3) }) t('opt ct', screen.find_image, D, { confidence_threshold = {} }) t('opt ds', screen.find_image, D, { downscale = true }) t('opt empty', A.find_image, A, D, {})
local c = { { 0, 0, 0xa0a0a0 }, { 1, 0, 0xb4b480 } } local E = mk(60, 40, function() return 0 end) E:set_color(20, 13, 0xffffff) for k = 1, 4 do for d = -2, 2 do local r = { 20, 13, 20, 13 } r[k] = r[k] + d t(('fc %d %+d'):format(k, d), E.find_color, E, 0xffffff, 100, table.unpack(r)) t(('fcm %d %+d'):format(k, d), E.find_color, E, { { 0, 0, 0xffffff }, { 1, 0, 0 } }, 100, table.unpack(r)) end end
t('fc 0000', E.find_color, E, 0xffffff, 100, 0, 0, 0, 0) t('fc neg', E.find_color, E, 0xffffff, 100, -5, -5, 500, 500) t('fc rev', E.find_color, E, 0xffffff, 100, 59, 39, 0, 0) t('fc l', E.find_color, E, 0xffffff, 100, 21) t('fc l2', E.find_color, E, 0xffffff, 100, 5) t('fc r', E.find_color, E, 0xffffff, 100, nil, nil, 10) t('fc -1', E.find_color, E, 0xffffff, 100, 0, 0, -1, -1)
told('find_image, find_color: areas', [=[
area 1 -4	true | integer 20 | integer 13
area 1 -3	true | integer 20 | integer 13
area 1 -2	true | integer 20 | integer 13
area 1 -1	true | integer 20 | integer 13
area 1 +0	true | integer 20 | integer 13
area 1 +1	true | integer -1 | integer -1
area 1 +2	true | integer -1 | integer -1
area 1 +3	true | integer -1 | integer -1
area 1 +4	true | integer -1 | integer -1
area 2 -4	true | integer 20 | integer 13
area 2 -3	true | integer 20 | integer 13
area 2 -2	true | integer 20 | integer 13
area 2 -1	true | integer 20 | integer 13
area 2 +0	true | integer 20 | integer 13
area 2 +1	true | integer -1 | integer -1
area 2 +2	true | integer -1 | integer -1
area 2 +3	true | integer -1 | integer -1
area 2 +4	true | integer -1 | integer -1
area 3 -4	true | integer -1 | integer -1
area 3 -3	true | integer -1 | integer -1
area 3 -2	true | integer -1 | integer -1
area 3 -1	true | integer -1 | integer -1
area 3 +0	true | integer 20 | integer 13
area 3 +1	true | integer 20 | integer 13
area 3 +2	true | integer 20 | integer 13
area 3 +3	true | integer 20 | integer 13
area 3 +4	true | integer 20 | integer 13
area 4 -4	true | integer -1 | integer -1
area 4 -3	true | integer -1 | integer -1
area 4 -2	true | integer -1 | integer -1
area 4 -1	true | integer -1 | integer -1
area 4 +0	true | integer 20 | integer 13
area 4 +1	true | integer 20 | integer 13
area 4 +2	true | integer 20 | integer 13
area 4 +3	true | integer 20 | integer 13
area 4 +4	true | integer 20 | integer 13
both	true | integer -1 | integer -1
both2	true | integer -1 | integer -1
both3	true | integer -1 | integer -1
all z	true | integer -1 | integer -1
all z2	true | integer -1 | integer -1
all z3	true | integer -1 | integer -1
eqs	true | integer -1 | integer -1
r0	true | integer -1 | integer -1
l only	true | integer -1 | integer -1
l only 2	true | integer -1 | integer -1
r only	true | integer -1 | integer -1
b only	true | integer -1 | integer -1
r ok	true | integer 20 | integer 13
b ok	true | integer 20 | integer 13
err 1 string	false | "bad argument #3(start_x) to ':find_image' (opt.integer.nil expected, got string)"
serr 1 string	false | "bad argument #3(start_x) to 'screen.find_image' (opt.integer.nil expected, got string)"
err 1 number	false | "bad argument #3(start_x) to ':find_image' (opt.integer.nil expected, got float)"
serr 1 number	false | "bad argument #3(start_x) to 'screen.find_image' (opt.integer.nil expected, got float)"
err 1 boolean	false | "bad argument #3(start_x) to ':find_image' (opt.integer.nil expected, got boolean)"
serr 1 boolean #112 fa523ff8e657
err 1 table	false | "bad argument #3(start_x) to ':find_image' (opt.integer.nil expected, got table)"
serr 1 table	false | "bad argument #3(start_x) to 'screen.find_image' (opt.integer.nil expected, got table)"
err 2 string	false | "bad argument #4(start_y) to ':find_image' (opt.integer.nil expected, got string)"
serr 2 string	false | "bad argument #4(start_y) to 'screen.find_image' (opt.integer.nil expected, got string)"
err 2 number	false | "bad argument #4(start_y) to ':find_image' (opt.integer.nil expected, got float)"
serr 2 number	false | "bad argument #4(start_y) to 'screen.find_image' (opt.integer.nil expected, got float)"
err 2 boolean	false | "bad argument #4(start_y) to ':find_image' (opt.integer.nil expected, got boolean)"
serr 2 boolean #112 60232af88da
err 2 table	false | "bad argument #4(start_y) to ':find_image' (opt.integer.nil expected, got table)"
serr 2 table	false | "bad argument #4(start_y) to 'screen.find_image' (opt.integer.nil expected, got table)"
err 3 string	false | "bad argument #5(end_x) to ':find_image' (opt.integer.nil expected, got string)"
serr 3 string	false | "bad argument #5(end_x) to 'screen.find_image' (opt.integer.nil expected, got string)"
err 3 number	false | "bad argument #5(end_x) to ':find_image' (opt.integer.nil expected, got float)"
serr 3 number	false | "bad argument #5(end_x) to 'screen.find_image' (opt.integer.nil expected, got float)"
err 3 boolean	false | "bad argument #5(end_x) to ':find_image' (opt.integer.nil expected, got boolean)"
serr 3 boolean	false | "bad argument #5(end_x) to 'screen.find_image' (opt.integer.nil expected, got boolean)"
err 3 table	false | "bad argument #5(end_x) to ':find_image' (opt.integer.nil expected, got table)"
serr 3 table	false | "bad argument #5(end_x) to 'screen.find_image' (opt.integer.nil expected, got table)"
err 4 string	false | "bad argument #6(end_y) to ':find_image' (opt.integer.nil expected, got string)"
serr 4 string	false | "bad argument #6(end_y) to 'screen.find_image' (opt.integer.nil expected, got string)"
err 4 number	false | "bad argument #6(end_y) to ':find_image' (opt.integer.nil expected, got float)"
serr 4 number	false | "bad argument #6(end_y) to 'screen.find_image' (opt.integer.nil expected, got float)"
err 4 boolean	false | "bad argument #6(end_y) to ':find_image' (opt.integer.nil expected, got boolean)"
serr 4 boolean	false | "bad argument #6(end_y) to 'screen.find_image' (opt.integer.nil expected, got boolean)"
err 4 table	false | "bad argument #6(end_y) to ':find_image' (opt.integer.nil expected, got table)"
serr 4 table	false | "bad argument #6(end_y) to 'screen.find_image' (opt.integer.nil expected, got table)"
float int	true | integer 20 | integer 13
opt mask bad	false | "bad argument #3 to 'cv_find_image' (field `mask` must be a image_object)"
opt mask sz #126 57def03b9700
opt ct #122 4831f1be6cc5
opt ds #113 7dd7bf596a23
opt empty	true | integer 20 | integer 13
fc 1 -2	true | integer 20 | integer 13
fcm 1 -2	true | integer -1 | integer -1
fc 1 -1	true | integer 20 | integer 13
fcm 1 -1	true | integer -1 | integer -1
fc 1 +0	true | integer 20 | integer 13
fcm 1 +0	true | integer -1 | integer -1
fc 1 +1	true | integer -1 | integer -1
fcm 1 +1	true | integer -1 | integer -1
fc 1 +2	true | integer -1 | integer -1
fcm 1 +2	true | integer -1 | integer -1
fc 2 -2	true | integer 20 | integer 13
fcm 2 -2	true | integer -1 | integer -1
fc 2 -1	true | integer 20 | integer 13
fcm 2 -1	true | integer -1 | integer -1
fc 2 +0	true | integer 20 | integer 13
fcm 2 +0	true | integer -1 | integer -1
fc 2 +1	true | integer -1 | integer -1
fcm 2 +1	true | integer -1 | integer -1
fc 2 +2	true | integer -1 | integer -1
fcm 2 +2	true | integer -1 | integer -1
fc 3 -2	true | integer -1 | integer -1
fcm 3 -2	true | integer -1 | integer -1
fc 3 -1	true | integer -1 | integer -1
fcm 3 -1	true | integer -1 | integer -1
fc 3 +0	true | integer 20 | integer 13
fcm 3 +0	true | integer -1 | integer -1
fc 3 +1	true | integer 20 | integer 13
fcm 3 +1	true | integer 20 | integer 13
fc 3 +2	true | integer 20 | integer 13
fcm 3 +2	true | integer 20 | integer 13
fc 4 -2	true | integer -1 | integer -1
fcm 4 -2	true | integer -1 | integer -1
fc 4 -1	true | integer -1 | integer -1
fcm 4 -1	true | integer -1 | integer -1
fc 4 +0	true | integer 20 | integer 13
fcm 4 +0	true | integer -1 | integer -1
fc 4 +1	true | integer 20 | integer 13
fcm 4 +1	true | integer -1 | integer -1
fc 4 +2	true | integer 20 | integer 13
fcm 4 +2	true | integer -1 | integer -1
fc 0000	true | integer 20 | integer 13
fc neg	true | integer 20 | integer 13
fc rev	true | integer -1 | integer -1
fc l	true | integer -1 | integer -1
fc l2	true | integer 20 | integer 13
fc r	true | integer -1 | integer -1
fc -1	true | integer -1 | integer -1
]=]) end
do -- find_image: overlap, alpha
local function show(r) if type(r) ~= 'table' then return tostring(r) end local o = {} for i, v in ipairs(r) do if i > 12 then break end o[#o + 1] = ('%s,%s=%.5f'):format(v.x, v.y, v.confidence) end return #r .. ' ' .. table.concat(o, ' ') end
local function two(n, dx, dy) local T = solid(n, n, 0x808080) for i = 0, n - 1 do T:set_color(i, i, ((i * 37) % 256) * 0x010101) end local I = solid(3 * n, 3 * n, 0x000000) I:draw_image(T, { left = 3, top = 3 }) I:draw_image(T, { left = 3 + dx, top = 3 + dy }) local W = solid(n, n, 0xffffff) local J = solid(3 * n, 3 * n, 0) J:draw_image(W, { left = 3, top = 3 }) J:draw_image(W, { left = 3 + dx, top = 3 + dy }) print('two', n, dx, dy, (n - dx) * (n - dy) / (n * n), show(J:find_image(W, { find_all = true, confidence_threshold = 99.9 }))) end
two(4, 3, 1) two(4, 2, 2) two(4, 3, 0) two(5, 4, 0) two(5, 4, 1) two(6, 5, 0) two(6, 4, 2) two(10, 8, 1) two(10, 8, 0) two(10, 6, 5) two(11, 3, 8) two(11, 8, 3) two(11, 9, 0) two(11, 9, 1) two(12, 9, 3) two(12, 10, 0) two(20, 16, 1) two(20, 16, 0) two(20, 12, 10) two(20, 17, 0)
local h = image.new(6, 6) for y = 0, 5 do for x = 0, 2 do h:set_color(x, y, 0xffffff) end end print('half alpha', show(solid(6, 6, 0xffffff):find_image(h, { find_all = true, confidence_threshold = -1000 })), h:get_color(0, 0), h:get_color(5, 0)) print('half alpha on black', show(solid(6, 6, 0):find_image(h, { find_all = true, confidence_threshold = -1000 }))) print('image alpha', show(h:find_image(solid(6, 6, 0xffffff), { find_all = true, confidence_threshold = -1000 }))) print('both alpha', show(h:find_image(h, { find_all = true, confidence_threshold = -1000 }))) print('new new', show(image.new(4, 4):find_image(image.new(4, 4), { find_all = true, confidence_threshold = -1000 })))
local PNG = ("89504e470d0a1a0a0000000d4948445200000002000000020806000000"):gsub('..', function(c) return string.char(tonumber(c, 16)) end)
print('n threshold', show(solid(6, 6, 0xffffff):find_image(solid(6, 6, 0), { find_all = true, confidence_threshold = -1000 }))) print('neg one', solid(6, 6, 0xffffff):find_image(solid(6, 6, 0), -1000)) print('100', solid(6, 6, 0x123456):find_image(solid(6, 6, 0x123456), 100)) do local P = pic(40, 30) local n = 0 for x = 0, 20, 4 do for y = 0, 15, 5 do local a, b = P:find_image(P:crop(x, y, x + 9, y + 9), 100) if a == x and b == y then n = n + 1 end end end print('exact 100', n) end
local M = solid(6, 6, 0xffffff) M:set_color(0, 0, 0x010101) local I, T = solid(6, 6, 0x808080), solid(6, 6, 0x808080) T:set_color(0, 0, 0xffffff) print('mask 1', show(I:find_image(T, { find_all = true, mask = M, confidence_threshold = 0 }))) M:set_color(0, 0, 0) print('mask 0', show(I:find_image(T, { find_all = true, mask = M, confidence_threshold = 0 }))) M:set_color(0, 0, 0x7f7f7f) print('mask 7f', show(I:find_image(T, { find_all = true, mask = M, confidence_threshold = 0 }))) M:set_color(0, 0, 0xffffff) print('mask ff', show(I:find_image(T, { find_all = true, mask = M, confidence_threshold = 0 })))
told('find_image: overlap, alpha', [=[
two	4	3	1	0.1875	1 6,4=100.00000
two	4	2	2	0.25	1 5,5=100.00000
two	4	3	0	0.25	1 6,3=100.00000
two	6	5	0	0.16666666666667	1 8,3=100.00000
two	6	4	2	0.22222222222222	1 7,5=100.00000
two	10	8	1	0.18	2 3,3=100.00000 11,4=100.00000
two	10	6	5	0.2	1 9,8=100.00000
two	11	8	3	0.19834710743802	1 11,6=100.00000
two	12	9	3	0.1875	1 12,6=100.00000
two	12	10	0	0.16666666666667	1 13,3=100.00000
two	20	16	1	0.19	1 19,4=100.00000
two	20	16	0	0.2	1 19,3=100.00000
two	20	12	10	0.2	1 15,13=100.00000
half alpha	0 	16777215	0	0
half alpha on black	0 
image alpha	0 
both alpha	1 0,0=100.00000
new new	0 
n threshold	0 
neg one	0	0
100	0	0
mask 0	1 0,0=100.00000
]=]) end
do -- image.cv
local cv = require 'image.cv' local P = pic(8, 6) local M = cv.from_image(P) local g = cv.cvt_color(M, 'BGR2GRAY')
local function H(x) local h = 5381 for i = 1, #x do h = (h * 33 + x:byte(i)) & 0xffffffffffff end return ('%x'):format(h) end
local function sh(v, d) if cv.is(v) then local r = { tostring(v), H(dump(v:to_image())) } local a, b = pcall(v.sum, v) r[3] = a and ('%.6g'):format(b[1]) or tostring(b) a, b = false, nil if v:channels() == 1 then a, b = pcall(v.min_max_loc, v) end if a then r[4] = ('%.6g@%s,%s %.6g@%s,%s'):format(b.min_val, b.min_loc.x, b.min_loc.y, b.max_val, b.max_loc.x, b.max_loc.y) end return table.concat(r, ' ') elseif image.is(v) then return 'img ' .. H(dump(v)) elseif type(v) == 'table' and not d then local o = {} for k, x in pairs(v) do o[k] = sh(x, true) end return o end return v end
local function m(n, ...) local a = table.pack(...) print('> ' .. n) t(n, function() local r = table.pack(cv[n](table.unpack(a, 1, a.n))) for i = 1, r.n do r[i] = sh(r[i]) end return r.n, table.unpack(r, 1, r.n) end) end
for _, c in ipairs { 'BGR2GRAY', 'RGB2GRAY', 'BGRA2GRAY', 'RGBA2GRAY', 'BGRA2BGR', 'BGR2RGB', 'BGRA2RGB', 'BGRA2RGBA', 'BGR2HSV', 'RGB2HSV', 'bgr2gray', 'BGR2Lab', 'BGR2YCrCb', 'BGR2HLS' } do m('cvt_color', c:find('A2') and M or cv.cvt_color(M, 'BGRA2BGR'), c) end m('cvt_color', g, 'GRAY2BGR') m('cvt_color', g, 'GRAY2BGRA')
m('threshold', g, 60, 255, 'binary') m('threshold', g, 60, 255, 'tozero') m('threshold', g, 60, 255, 'tozero_inv') m('threshold', g, 60, 255, 'binary|otsu') m('blur', g, 3) m('blur', g, 5) m('gaussian_blur', g, 3) m('gaussian_blur', g, 5, 3, 1.5) m('gaussian_blur', g, 3, 3, 0) m('median_blur', g, 5) m('bilateral_filter', g, 5, 50, 50) m('sobel', g, 1, 0) m('sobel', g, 0, 1) m('sobel', g, 1, 0, 5) m('scharr', g, 1, 0) m('laplacian', g) m('laplacian', g, 1) m('laplacian', g, 5) m('match_template', g, cv.resize(g, 4, 3)) m('match_template', M, cv.from_image(P:crop(2, 1, 5, 3))) m('match_template', M, cv.from_image(P:crop(2, 1, 5, 3)), 'sqdiff') m('match_template', M, cv.from_image(P:crop(2, 1, 5, 3)), 'ccorr_normed') m('match_template', M, cv.from_image(P:crop(2, 1, 5, 3)), 'sqdiff_normed') m('get_structuring_element', 'cross', 3, 3) m('get_structuring_element', 'ellipse', 5, 5)
local k = cv.get_structuring_element('rect', 3, 3) m('dilate', g, k) m('dilate', g, k, 2) m('erode', g, k) m('morphology_ex', g, 'open', k) m('morphology_ex', g, 'gradient', k) m('canny', g, 50, 100) m('canny', g, 10, 30) m('mean', M) m('mean_std_dev', M) m('sum', M) m('split', M) m('merge', cv.split(M)) m('merge', { g, g, g }) m('extract_channel', M, 2) m('min_max_loc', g) m('copy_make_border', g, 1, 2, 1, 2) m('pyr_down', M) m('norm', M) m('norm', g, g) m('resize', M, 4, 3) m('resize', M, 16, 12) m('resize', g, 16, 12) m('distance_transform', cv.threshold(g, 60, 255)) m('adaptive_threshold', g, 255) m('count_non_zero', g) m('get_rotation_matrix_2d', { x = 3, y = 2 }, 30, 1.5) m('warp_affine', g, cv.get_rotation_matrix_2d({ x = 3, y = 2 }, 90, 1), 8, 6) m('get_text_size', 'abc', 1, 1) m('compare', g, g, 'gt') m('compare', g, g) m('in_range', M, { 0, 0, 0, 0 }, { 60, 60, 60, 255 }) m('multiply', g, g) m('add', M, M) m('flip', M, 1) m('transform', { { x = 1, y = 2 } }, cv.get_rotation_matrix_2d({ x = 0, y = 0 }, 90, 1)) m('perspective_transform', { { x = 1, y = 2 } }, cv.get_perspective_transform({ { x = 0, y = 0 }, { x = 4, y = 0 }, { x = 4, y = 4 }, { x = 0, y = 4 } }, { { x = 0, y = 0 }, { x = 8, y = 0 }, { x = 8, y = 8 }, { x = 0, y = 8 } })) m('approx_poly_dp', { { x = 0, y = 0 }, { x = 4, y = 0 }, { x = 4, y = 4 }, { x = 2, y = 4 } }, 1, true) m('box_points', { center = { x = 2, y = 2 }, size = { width = 4, height = 4 }, angle = 90 }) m('fit_line', { { x = 0, y = 0 }, { x = 4, y = 4 }, { x = 8, y = 8 } }) m('hu_moments', { { x = 0, y = 0 }, { x = 4, y = 0 }, { x = 4, y = 4 } }) m('min_enclosing_triangle', { { x = 0, y = 0 }, { x = 4, y = 0 }, { x = 4, y = 4 } }) m('match_shapes', { { x = 0, y = 0 }, { x = 4, y = 0 }, { x = 4, y = 4 } }, { { x = 0, y = 0 }, { x = 8, y = 0 }, { x = 8, y = 8 } })
told('image.cv', [=[
cvt_color	true | integer 1 | "cv.mat(8x6x1 uint8) 583aa3c58c57 2742 0@0,0 116@7,5"
cvt_color	true | integer 1 | "cv.mat(8x6x1 uint8) 885f342f515b 2414 0@0,0 106@7,5"
cvt_color	true | integer 1 | "cv.mat(8x6x1 uint8) 583aa3c58c57 2742 0@0,0 116@7,5"
cvt_color	true | integer 1 | "cv.mat(8x6x1 uint8) 885f342f515b 2414 0@0,0 106@7,5"
cvt_color	true | integer 1 | "cv.mat(8x6x3 uint8) 9a72cee8b727 420"
cvt_color	true | integer 1 | "cv.mat(8x6x3 uint8) d8b02375e0a7 2184"
cvt_color	true | integer 1 | "cv.mat(8x6x4 uint8) d8b02375e0a7 2184"
cvt_color	true | integer 1 | "cv.mat(8x6x3 uint8) aa72ea9086bb 1694"
cvt_color	true | integer 1 | "cv.mat(8x6x3 uint8) caa151e12d99 3946"
cvt_color	true | integer 1 | "cv.mat(8x6x1 uint8) 583aa3c58c57 2742 0@0,0 116@7,5"
cvt_color	true | integer 1 | "cv.mat(8x6x3 uint8) ca7056f906ab 2742"
cvt_color	true | integer 1 | "cv.mat(8x6x3 uint8) 583aa3c58c57 2742"
cvt_color	true | integer 1 | "cv.mat(8x6x4 uint8) 583aa3c58c57 2742"
threshold	true | integer 1 | "cv.mat(8x6x1 uint8) b5f2a0aeffe8 5610 0@0,0 255@7,2"
threshold	true | integer 1 | "cv.mat(8x6x1 uint8) 951902d44d81 1894 0@0,0 116@7,5"
threshold	true | integer 1 | "cv.mat(8x6x1 uint8) d2ee67f49c66 848 0@0,0 60@2,3"
threshold	true | integer 1 | "cv.mat(8x6x1 uint8) 4a455f100df0 6120 0@0,0 255@6,2"
blur	true | integer 1 | "cv.mat(8x6x1 uint8) 61e7d5ad4db6 2739 14@0,0 101@7,5"
blur	true | integer 1 | "cv.mat(8x6x1 uint8) 81f39f66306d 2743 25@0,0 90@7,5"
gaussian_blur	true | integer 1 | "cv.mat(8x6x1 uint8) 177d674403bc 2738 14@0,0 101@7,5"
gaussian_blur	true | integer 1 | "cv.mat(8x6x1 uint8) 2080f1c07d81 2744 11@0,0 105@7,5"
median_blur	true | integer 1 | "cv.mat(8x6x1 uint8) e1a92cdb8083 2734 8@0,0 107@7,5"
bilateral_filter	true | integer 1 | "cv.mat(8x6x1 uint8) 2ccbabcf87f1 2741 15@0,0 100@7,5"
sobel	true | integer 1 | "cv.mat(8x6x1 int16) 405f248b3de1 1201 0@0,0 36@1,4"
sobel	true | integer 1 | "cv.mat(8x6x1 int16) 4eea26ea509 4453 0@0,0 144@6,1"
scharr	true | integer 1 | "cv.mat(8x6x1 int16) d55c1dab6953 4803 0@0,0 144@1,4"
laplacian	true | integer 1 | "cv.mat(8x6x1 int16) ce324ad6f23e -6 -176@7,5 168@0,0"
match_template	true | integer 1 | "cv.mat(5x4x1 float32) a530235a6dee 19.9599 0.995162@0,3 1@2,1"
match_template	true | integer 1 | "cv.mat(5x4x1 float32) 704b435f068f 392660 0@2,1 51272@4,3"
match_template	true | integer 1 | "cv.mat(5x4x1 float32) 1cdf18c02301 19.1002 0.880551@0,3 1@2,1"
match_template	true | integer 1 | "cv.mat(5x4x1 float32) 6783c4f72a7e 4.14176 0@2,1 0.438175@0,0"
get_structuring_element	true | integer 1 | "cv.mat(3x3x1 uint8) 97460137dcca 5 0@0,0 1@1,0"
get_structuring_element	true | integer 1 | "cv.mat(5x5x1 uint8) b5ca4a5ba170 17 0@0,0 1@2,0"
dilate	true | integer 1 | "cv.mat(8x6x1 uint8) f08fba1f986 3617 21@0,0 116@6,4"
dilate	true | integer 1 | "cv.mat(8x6x1 uint8) 7afb4ce0e97a 4332 42@0,0 116@5,3"
erode	true | integer 1 | "cv.mat(8x6x1 uint8) 2dca53894d9c 1875 0@0,0 94@7,5"
morphology_ex	true | integer 1 | "cv.mat(8x6x1 uint8) 8822ceb74c39 2577 0@0,0 94@6,4"
morphology_ex	true | integer 1 | "cv.mat(8x6x1 uint8) ae809ce76175 1742 21@0,0 44@6,1"
canny	true | integer 1 | "cv.mat(8x6x1 uint8) 96a1d77b3740 3060 0@0,0 255@0,1"
canny	true | integer 1 | "cv.mat(8x6x1 uint8) 96a1d77b3740 3060 0@0,0 255@0,1"
mean #131 b72a5dd730b8
mean_std_dev #309 46dba00d59e3
sum #144 4621ee2e070e
split #250 7de586b29525
merge	true | integer 1 | "cv.mat(8x6x4 uint8) 9a72cee8b727 420"
merge	true | integer 1 | "cv.mat(8x6x3 uint8) 583aa3c58c57 2742"
extract_channel	true | integer 1 | "cv.mat(8x6x1 uint8) 1b33582b4fd6 2184 0@0,0 91@7,0"
min_max_loc #138 e01f0a4ebb7f
copy_make_border	true | integer 1 | "cv.mat(11x9x1 uint8) 29c11ffb7b1 2742 0@0,0 116@8,6"
pyr_down	true | integer 1 | "cv.mat(4x3x4 uint8) 14f68b61f406 86"
norm	true | integer 1 | float 1908.1142523444
norm	true | integer 1 | float 0.0
resize	true | integer 1 | "cv.mat(4x3x4 uint8) 37426e9fd35d 102"
resize	true | integer 1 | "cv.mat(16x12x4 uint8) 4278a837280c 1673"
resize	true | integer 1 | "cv.mat(16x12x1 uint8) e86293666af5 10985 0@0,0 116@15,11"
distance_transform	true | integer 1 | "cv.mat(8x6x1 float32) b9d30028f863 38.2351 0@0,0 3.2793@7,5"
count_non_zero	true | integer 1 | integer 47
get_rotation_matrix_2d #111 e9065719d15c
warp_affine	true | integer 1 | "cv.mat(8x6x1 uint8) 4a06bdf73726 1907 0@0,0 107@6,0"
compare	true | integer 1 | "cv.mat(8x6x1 uint8) fccc7035d90 0 0@0,0 0@0,0"
in_range	true | integer 1 | "cv.mat(8x6x1 uint8) 5c72237465cc 3825 0@5,0 255@0,0"
multiply	true | integer 1 | "cv.mat(8x6x1 uint8) 1dbf5a1ffea 11444 0@0,0 255@4,0"
add	true | integer 1 | "cv.mat(8x6x4 uint8) 9d5ffcd15d9e 840"
flip	true | integer 1 | "cv.mat(8x6x4 uint8) 653377acb4c7 420"
transform	true | integer 1 | {1={x=float 2.0,y=float -1.0}}
perspective_transform	true | integer 1 | {1={x=float 2.0,y=float 4.0}}
approx_poly_dp #147 c816c3808a0d
match_shapes	true | integer 1 | float 0.0
]=]) end
do -- image.cv: results
local cv = require 'image.cv' local P = pic(12, 10) local g = cv.cvt_color(cv.from_image(P), 'BGR2GRAY') local bw = cv.threshold(g, 60, 255)
local function d(v) return cv.is(v) and tostring(v) or image.is(v) and 'image' or v end
t('rect img', function() local i = P:copy() local r = cv.rectangle(i, 1, 1, 4, 3, { 255, 0, 0, 255 }) return d(r), i:get_color(1, 1), image.is(r) and r == i, cv.is(r) and dump(r:to_image()):sub(1, 90) end) t('blur img', function() return d(cv.blur(P, 3)) end) t('gray img', function() return d(cv.cvt_color(P, 'BGRA2GRAY')) end) t('resize img', function() local i = P:copy() local r = cv.resize(i, 6, 5) return d(r), i:size() end) t('thr img', function() return d(cv.threshold(P, 60, 255)) end) t('flood', function() local a, b = cv.flood_fill(bw, { x = 1, y = 1 }, { 200 }) return d(a), b end) t('comp', function() local c = cv.connected_components_with_stats(bw) for k, v in pairs(c) do c[k] = d(v) end return c end)
t('contours', function() return #cv.find_contours(bw), #cv.find_contours(bw, 'external'), #cv.find_contours(bw, 'external', 'none') end) t('gftt', function() return cv.good_features_to_track(g, 3, 0.01, 2) end) t('houghp', function() return cv.hough_lines_p(bw, 1, 0.0174, 5) end) t('copy_to', function() return d(cv.copy_to(g)) end) t('nonzero', function() return cv.find_non_zero(cv.in_range(g, 50, 52)) end) t('calc', function() local h = cv.calc_hist(g) return d(h) end) t('hist cmp', function() local h = cv.calc_hist(g) return cv.compare_hist(h, h) end) t('norm m', function() return d(cv.normalize(g, { alpha = 0, beta = 255, norm_type = 'minmax' })) end) t('fit', function() return cv.fit_ellipse({ { x = 0, y = 2 }, { x = 2, y = 0 }, { x = 4, y = 2 }, { x = 2, y = 4 }, { x = 1, y = 1 }, { x = 3, y = 3 } }) end) t('rri', function() local r = { center = { x = 2, y = 2 }, size = { width = 4, height = 4 }, angle = 0 } return cv.rotated_rectangle_intersection(r, r) end) t('icc', function() local a = { { x = 0, y = 0 }, { x = 4, y = 0 }, { x = 4, y = 4 }, { x = 0, y = 4 } } return cv.intersect_convex_convex(a, a) end) t('phase', function() local f = g:astype('float32') return cv.phase_correlate(f, f) end) t('minrect img', function() return cv.min_max_loc(cv.match_template(P, P:crop(2, 2, 5, 5))) end)
t('find_image', function() return cv.find_image(P, P:crop(2, 2, 7, 6)) end) t('find_image 90', function() return cv.find_image(P, P:crop(2, 2, 7, 6), 90) end) t('cv_find_image', function() return P:cv_find_image(P:crop(2, 2, 7, 6)) end) t('cv_find_image2', function() return P:cv_find_image(P:crop(2, 2, 7, 6), 95) end) t('cv_find_image old', function() return P:cv_find_image_old(P:crop(2, 2, 7, 6)) end) t('cv_find_image white', function() return P:cv_find_image(solid(3, 3, 0xffffff)) end) t('cv_find_image old white', function() return P:cv_find_image_old(solid(3, 3, 0xffffff)) end) t('cv_find_image big', function() return P:crop(0, 0, 2, 2):cv_find_image(P) end) t('cv_find_image opt', function() return P:cv_find_image(P:crop(2, 2, 7, 6), { find_all = true }) end) t('compare', function() return P:cv_compare_image(P) end) t('compare2', function() local c = P:copy() for x = 0, 5 do c:set_color(x, 3, 0xffffff) end return P:cv_compare_image(c) end) t('compare sz', function() return P:cv_compare_image(solid(3, 3, 1)) end) t('shapes', function() local a, b = P:cv_to_shapes() return type(a), type(a) == 'table' and #a, d(b) end)
told('image.cv: results', [=[
blur img	true | "cv.mat(12x10x uint8)"
gray img	true | "cv.mat(12x10x uint8)"
thr img	true | "cv.mat(12x10x uint8)"
flood #120 9c56756185c6
comp #363 2f1ec518754e
contours	true | integer 1 | integer 1 | integer 1
houghp #1385 8f8dd2f9af53
copy_to	true | "cv.mat(12x10x uint8)"
nonzero	true | {1={x=integer 4,y=integer 2},2={x=integer 0,y=integer 3},3={x=integer 10,y=integer 9}}
calc	true | "cv.mat(1x256x1 float32)"
hist cmp	true | float 1.0
norm m	true | "cv.mat(12x10x uint8)"
find_image	true | integer 2 | integer 2 | float 100.0
cv_find_image	true | integer 2 | integer 2 | float 100.0
cv_find_image old	true | integer 2 | integer 2 | float 100.0
cv_find_image opt	true | {1={confidence=float 100.0,x=integer 2,y=integer 2}}
compare	true | {}
compare2	true | {1={1={x=integer 0,y=integer 3},2={x=integer 5,y=integer 3}}}
]=]) end
do -- matrix_dict
local _
local function bits(rows) local h, w = #rows, #rows[1] local i = solid(w, h, 0) for y = 1, h do for x = 1, w do if rows[y]:sub(x, x) == '#' then i:set_color(x - 1, y - 1, 0xffffff) end end end return i end
local A = bits { '..#..', '.#.#.', '#####', '#...#' } local I = bits { '##...', '#.#..', '##...' } local W = bits { '.......................', '...#.......##..........', '..#.#......#.#....#....', '.#####.....##....#.#...', '.#...#..........#####..', '................#...#..' }
local a, i = A:to_matrix('A'), I:to_matrix('B') print(a) print(i) t('nonwhite', function() local z = A:copy() z:set_color(2, 0, 0xfefefe) return z:to_matrix('A') end) t('pad', function() return bits { '.....', '..#..', '.....' }:to_matrix('p') end) t('none', function() return solid(3, 3, 0):to_matrix('p') end) t('long', function() return A:to_matrix('Ạb$c') end) t('sz', function() return solid(9, 9, 0xffffff):to_matrix('p') end)
local d = matrix_dict.load_string(a .. '\n' .. i .. '\n') t('size', d.size, d) t('dump', d.dump, d) t('rm none', d.remove, d) t('rm 1', d.remove, d, 1) t('rm size', d.size, d) t('rm line', function() local q = matrix_dict.load_string(a .. '\n' .. i) return q:remove(a), q:size(), q:remove('A'), q:size(), q:remove(i .. '\n') end) t('rm 0', function() local q = matrix_dict.load_string(a .. '\n' .. i) return q:remove(0), q:size(), q:remove(2), q:size(), q:remove(9) end) t('dup', function() local q = matrix_dict.load_string(a .. '\n' .. a) return q:size(), q:add_with_string(a), q:size(), q:add_with_string(a .. '\n' .. i), q:size() end) t('add x', function() return matrix_dict.new():add_with_dict(5) end) t('copy', function() local q = matrix_dict.load_string(a) local r = q:copy() r:add_with_string(i) return q:size(), r:size(), q == r end) t('tostring', function() return (tostring(matrix_dict.new()):gsub('0x%x+', '')) end)
d = matrix_dict.load_string(a .. '\n' .. i) local function show(...) local r = table.pack(...) for k = 1, r.n do if type(r[k]) == 'table' then local o = {} for _, v in ipairs(r[k]) do o[#o + 1] = v.word .. '@' .. v.x .. ',' .. v.y .. ' ' .. v.w .. 'x' .. v.h end r[k] = table.concat(o, ' ') end end return r.n, table.unpack(r, 1, r.n) end
for _, q in ipairs { {}, { 100 }, { 90 }, { 50 }, { 1 }, { 0.9 }, { 0 }, { 'x' }, { {} } } do t('ocr ' .. s(q), function() return show(W:dm_ocr(d, table.unpack(q))) end) end
for _, q in ipairs { { 'A' }, { 'B' }, { 'AB' }, { 'BA' }, { 'C' }, { 'A', 90 }, { 'A|B' }, { 'A', 100 }, { 'A', 0.9 }, { 5 }, { 'A', 'x' }, {}, { 'AA' }, { '' } } do t('find ' .. s(q), function() return show(W:dm_find_str(d, table.unpack(q))) end) end
local V = W:copy() V:set_color(3, 1, 0) V:set_color(18, 3, 0xffffff) for _, m in ipairs { 100, 95, 90, 85, 80, 70, 50 } do t('noisy ' .. m, function() return show(V:dm_ocr(d, m)) end) end t('noisy def', function() return show(V:dm_ocr(d)) end) t('rows', function() return show(bits { '..#..........', '.#.#......#..', '#####....#.#.', '#...#...#####', '........#...#', '.............', '.............', '##...........', '#.#..........', '##...........' }:dm_ocr(d)) end) t('gray ocr', function() local z = W:copy() for x = 0, 22 do for y = 0, 5 do if z:get_color(x, y) ~= 0 then z:set_color(x, y, 0xfefefe) end end end return show(z:dm_ocr(d)) end)
told('matrix_dict', [=[
36A63$A$0.0.10$4.5
F500$B$0.0.6$3.5
nonwhite	true | "36263$A$0.0.9$4.5"
pad	true | "0100$p$0.0.1$3.5"
none	true | nil | "no white point found in image"
long	true | "36A63$Ạb$c$0.0.10$4.5"
sz	true | "FFFFFFFFFFFFFFFFFFFF8$p$0.0.81$9.9"
size	true | integer 2
rm none	false | "bad argument #2 to '?' (string expected, got no value)"
rm 1	true | false
rm size	true | integer 2
rm 0	true | false | integer 2 | false | integer 2 | false
dup	true | integer 1 | integer 0 | integer 1 | integer 1 | integer 2
copy	true | integer 1 | integer 2 | false
ocr {}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
ocr {1=integer 100}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
ocr {1=integer 90}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
ocr {1=integer 50}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
ocr {1="x"}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
ocr {1={}}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
find {1="A"}	true | integer 3 | integer 1 | integer 1 | "A@1,1 5x4"
find {1="B"}	true | integer 3 | integer 11 | integer 1 | "B@11,1 5x3"
find {1="AB"}	true | integer 3 | integer 1 | integer 1 | "A@1,1 5x4 B@11,1 5x3"
find {1="BA"}	true | integer 3 | integer 11 | integer 1 | "B@11,1 5x3 A@16,2 5x4"
find {1="C"}	true | integer 3 | integer -1 | integer -1 | ""
find {1="A",2=integer 90}	true | integer 3 | integer 1 | integer 1 | "A@1,1 5x4"
find {1="A|B"}	true | integer 3 | integer -1 | integer -1 | ""
find {1="A",2=integer 100}	true | integer 3 | integer 1 | integer 1 | "A@1,1 5x4"
find {1="A",2=float 0.9}	true | integer 3 | integer 1 | integer 1 | "A@1,1 5x4"
find {1="A",2="x"}	true | integer 3 | integer 1 | integer 1 | "A@1,1 5x4"
find {}	true | integer 3 | integer -1 | integer -1 | ""
find {1="AA"}	true | integer 3 | integer -1 | integer -1 | ""
find {1=""}	true | integer 3 | integer -1 | integer -1 | ""
noisy 100	true | integer 2 | "B" | "B@11,1 5x3"
noisy 95	true | integer 2 | "BA" | "B@11,1 5x3 A@16,2 5x4"
noisy 90	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
noisy 85	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
noisy 80	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
noisy 70	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
noisy 50	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
noisy def	true | integer 2 | "B" | "B@11,1 5x3"
rows	true | integer 2 | "AA\nB" | "A@0,0 5x4 A@8,1 5x4 B@0,7 5x3"
gray ocr	true | integer 2 | "" | ""
]=]) end
do -- matrix_dict: similarity
local function bits(rows) local h, w = #rows, #rows[1] local i = solid(w, h, 0) for y = 1, h do for x = 1, w do if rows[y]:sub(x, x) == '#' then i:set_color(x - 1, y - 1, 0xffffff) end end end return i end
local function mk(n, miss, extra, w, h) w, h = w or 10, h or 10 local i, k = solid(w, h, 0), 0 for y = 0, h - 1 do for x = 0, w - 1 do local on = k < n if k < miss then on = false end if k >= n and k < n + extra then on = true end if on then i:set_color(x, y, 0xffffff) end k = k + 1 end end return i end
local function top(d, img) local lo = -1 for s = 0, 100 do local x = img:dm_ocr(d, s) if x:find('X') then lo = s end end return lo end
for _, n in ipairs { 10, 20, 50, 80 } do local d = matrix_dict.load_string(mk(n, 0, 0):to_matrix('X')) local o = {} for _, me in ipairs { { 0, 0 }, { 1, 0 }, { 2, 0 }, { 5, 0 }, { 9, 0 }, { 0, 1 }, { 0, 2 }, { 0, 5 }, { 0, 10 }, { 0, 20 }, { 1, 1 }, { 2, 3 }, { 5, 5 } } do o[#o + 1] = me[1] .. '/' .. me[2] .. '=' .. top(d, mk(n, me[1], me[2])) end print(n, table.concat(o, ' ')) end
local d = matrix_dict.load_string(mk(12, 0, 0, 6, 4):to_matrix('X')) print('sixfour', top(d, mk(12, 1, 0, 6, 4)), top(d, mk(12, 0, 1, 6, 4)), top(d, mk(12, 0, 6, 6, 4)), top(d, mk(12, 3, 3, 6, 4)))
local A, I = bits { '..#..', '.#.#.', '#####', '#...#' }, bits { '##...', '#.#..', '##...' } local dd = matrix_dict.load_string(A:to_matrix('A') .. '\n' .. I:to_matrix('B') .. '\n' .. bits { '##', '##' }:to_matrix('oo'))
local W = bits { '#.#.##.##..##', '##..##.##..##', '.............', '.............', '......##.....', '......##.....' } t('oo', function() local x, b = W:dm_ocr(dd) local o = {} for _, v in ipairs(b) do o[#o + 1] = v.word .. '@' .. v.x .. ',' .. v.y end return x, table.concat(o, ' ') end) t('find ooo', function() local x, y, b = W:dm_find_str(dd, 'ooo') return x, y, #b end) t('find o', function() local x, y, b = W:dm_find_str(dd, 'o') return x, y, #b end) t('find oooo', function() local x, y, b = W:dm_find_str(dd, 'oooo') return x, y, #b end) t('find nl', function() local x, y, b = W:dm_find_str(dd, 'oo\noo') return x, y, #b end) t('find 6', function() local x, y, b = W:dm_find_str(dd, ('oo'):rep(4)) return x, y, #b end)
t('lines', function() local r = {} for _, off in ipairs { 0, 1, 2, 3, 4 } do local i = solid(20, 12, 0) i:draw_image(A, { left = 0, top = 2 }) i:draw_image(A, { left = 8, top = 2 + off }) r[#r + 1] = off .. ':' .. (i:dm_ocr(dd):gsub('\n', '/')) end return table.concat(r, ' ') end)
told('matrix_dict: similarity', [=[
10	0/0=100 1/0=90 2/0=80 5/0=50 9/0=10 0/1=99 0/2=98 0/5=95 0/10=90 0/20=80 1/1=90 2/3=80 5/5=50
20	0/0=100 1/0=95 2/0=90 5/0=75 9/0=55 0/1=99 0/2=98 0/5=95 0/10=90 0/20=80 1/1=95 2/3=90 5/5=75
50	0/0=100 1/0=98 2/0=96 5/0=90 9/0=82 0/1=99 0/2=98 0/5=95 0/10=90 0/20=80 1/1=98 2/3=95 5/5=90
80	0/0=100 1/0=98 2/0=97 5/0=93 9/0=88 0/1=99 0/2=98 0/5=95 0/10=90 0/20=80 1/1=98 2/3=95 5/5=90
sixfour	91	95	75	75
oo	true | "oooooo\noo" | "oo@4,0 oo@7,0 oo@11,0 oo@6,4"
find ooo	true | integer 4 | integer 0 | integer 2
find o	true | integer 4 | integer 0 | integer 1
find oooo	true | integer 4 | integer 0 | integer 2
find nl	true | integer 11 | integer 0 | integer 2
find 6	true | integer -1 | integer -1 | integer 0
lines	true | "0:AA 1:AA 2:AA 3:A/A 4:A/A"
]=]) end
do -- tensors
local ort, cv = require 'onnxruntime', require 'image.cv' local P = pic(6, 4) local function kv(v) if type(v) ~= 'table' then return tostring(v):gsub('0x%x+', '0x') end local k = {} for a, b in pairs(v) do k[#k + 1] = tostring(a) .. '=' .. (type(b) == 'table' and '{' .. table.concat(b, ',') .. '}' or tostring(b)) end table.sort(k) return table.concat(k, ' ') end
local function T(n, f) local r = table.pack(pcall(f)) for i = 2, r.n do r[i] = kv(r[i]) end print(n, r.n - 1, table.concat({ tostring(r[1]), table.unpack(r, 2, r.n) }, ' | ')) end
for ln, lib in pairs { coreml = coreml, ort = ort } do for _, o in ipairs { {}, { width = 3, height = 4, resize_mode = 'letterbox' }, { width = 4, height = 4, resize_mode = 'letterbox', letterbox_mode = 'top_left' }, { width = 3, height = 3, resize_mode = 'center_crop' }, { crop = { x = 1, y = 1, width = 2, height = 2 } }, { layout = 'nhwc', channel_order = 'bgr', scale = 1 / 255, mean = { 0.5, 0.5, 0.5 }, std = { 0.5, 0.5, 0.5 } } } do T(ln .. ' ' .. kv(o), function() local a, m = lib.tensor_from_image(P, o) return a and a:shape(), a and a:to_table(), m end) end
 T(ln .. ' mat4', function() local a, m = lib.tensor_from_cv_mat(cv.from_image(P)) return a and a:shape(), a and a:to_table(), m end) T(ln .. ' mat1', function() local a, m = lib.tensor_from_cv_mat(cv.cvt_color(P, 'BGRA2GRAY')) return a and a:shape(), a and a:to_table(), m end) T(ln .. ' mat3', function() local a, m = lib.tensor_from_cv_mat(cv.cvt_color(P, 'BGRA2BGR')) return a and a:shape(), a and a:to_table(), m end) T(ln .. ' matf', function() local a, m = lib.tensor_from_cv_mat(cv.cvt_color(P, 'BGRA2GRAY'):astype('float32')) return a and a:shape(), a and a:to_table(), m end) T(ln .. ' mat hwc', function() local a, m = lib.tensor_from_cv_mat(cv.from_image(P), { layout = 'nhwc', channel_order = 'bgr' }) return a and a:shape(), a and a:to_table(), m end) T(ln .. ' mat img', function() local a, m = lib.tensor_from_cv_mat(P) return a and a:shape(), m end)
 T(ln .. ' to mat', function() local a = lib.tensor_from_image(P, {}) local m = a:to_cv_mat() return cv.is(m), image.is(m), tostring(m) end) T(ln .. ' to mat2', function() local a = lib.tensor_from_cv_mat(cv.cvt_color(P, 'BGRA2GRAY')) local m = a:to_cv_mat() return tostring(m) end) T(ln .. ' img from', function() local a = lib.tensor_from_image(P, {}) local i, e = lib.image_from_tensor(a) return image.is(i), i and i:size(), i and i:get_color(3, 2) == P:get_color(3, 2), e end) end
told('tensors', [=[
ort mat4 #577 bf62eb1dd206
ort mat1 #599 2c6df2f2b794
ort mat3 #577 faa7917a9ae5
ort matf #599 e0b5d7f6f729
ort mat hwc #580 b57acf4c1894
ort mat img	2	true | 1=1 2=3 3=4 4=6 | nil
ort to mat	3	true | true | false | cv.mat(6x4x3 float32)
ort to mat2	1	true | cv.mat(6x4x3 float32)
ort img from	4	true | true | 6 | true | nil
coreml mat4 #580 80089d192d3
coreml mat1 #602 91489be69821
coreml mat3 #580 4345302e5bb2
coreml matf #602 459080ead7b6
coreml mat hwc #583 6bfe3ed84241
coreml mat img	2	true | 1=1 2=3 3=4 4=6 | nil
coreml to mat	3	true | true | false | cv.mat(6x4x3 float32)
coreml to mat2	1	true | cv.mat(6x4x3 float32)
coreml img from	4	true | true | 6 | true | nil
]=]) end
do -- tensors: scaling
local ort, cv = require 'onnxruntime', require 'image.cv' local P = pic(6, 4) local function kv(v) if type(v) ~= 'table' then return tostring(v):gsub('0x%x+', '0x') end local k = {} for a, b in pairs(v) do k[#k + 1] = tostring(a) .. '=' .. (type(b) == 'table' and '{' .. table.concat(b, ',') .. '}' or tostring(b)) end table.sort(k) return table.concat(k, ' ') end
local function T(n, f) local r = table.pack(pcall(f)) for i = 2, r.n do r[i] = kv(r[i]) end print(n, table.concat({ tostring(r[1]), table.unpack(r, 2, r.n) }, ' | ')) end local Q = pic(7, 5)
for ln, lib in pairs { coreml = coreml, ort = ort } do for _, o in ipairs { { width = 4, height = 4, resize_mode = 'letterbox' }, { width = 5, height = 3, resize_mode = 'letterbox' }, { width = 4, height = 4, resize_mode = 'center_crop' }, { width = 3, height = 5, resize_mode = 'center_crop' }, { width = 10, height = 9, resize_mode = 'letterbox' }, { width = 3, height = 2 } } do T(ln .. ' ' .. kv(o), function() local a, m = lib.tensor_from_image(Q, o) local t = a:to_table() local q = {} for i = 1, o.width * o.height do q[i] = ('%.3f'):format(t[i] / 13) end m.quad = nil return table.concat(q, ' '), m end) end end
 local a = ort.tensor('float32', { 1, 3, 1, 2 }, { 1, 2, 30, 40, 0.5, 0.25 }) local m = a:to_cv_mat() print('order', tostring(m), kv(m:sum()), kv(cv.sum(cv.extract_channel(m, 0)))) local b = ort.tensor('float32', { 1, 1, 2 }, { 7, 8 }) T('one', function() local m = b:to_cv_mat() return m, kv(m:sum()) end) T('two', function() local m = ort.tensor('float32', { 2, 2 }, { 7, 8, 9, 10 }):to_cv_mat() return m, kv(m:sum()) end) T('hwc', function() local m = ort.tensor('float32', { 1, 2, 3 }, { 1, 2, 3, 4, 5, 6 }):to_cv_mat({ layout = 'hwc' }) return m, kv(m:sum()) end) T('hwc auto', function() local m = ort.tensor('float32', { 1, 4, 3 }, { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 }):to_cv_mat() return m, kv(m:sum()) end)
told('tensors: scaling', [=[
order	cv.mat(2x1x3 float32)	1=0.75 2=70.0 3=3.0 b=0.75 g=70.0 r=3.0	1=0.75 b=0.75
one	true | cv.mat(2x1x1 float32) | 1=15.0 b=15.0
two	true | cv.mat(2x2x1 float32) | 1=34.0 b=34.0
hwc	true | cv.mat(2x1x3 float32) | 1=9.0 2=7.0 3=5.0 b=9.0 g=7.0 r=5.0
hwc auto	true | cv.mat(3x4x1 float32) | 1=78.0 b=78.0
]=]) end
do -- ddddocr: sliders
local dd = require 'ddddocr' local full, gap = solid(120, 60, 0x335577), solid(120, 60, 0x335577) for y = 20, 39 do for x = 70, 89 do gap:set_color(x, y, 0xffffff) end end for i = 0, 119 do full:set_color(i, (i * 7) % 60, 0xaa2211) gap:set_color(i, (i * 7) % 60, 0xaa2211) end
local piece = image.new(30, 60) for y = 20, 39 do for x = 5, 24 do piece:set_color(x, y, 0xffffff) end end
t('alpha', dd.slide_match, piece, gap) t('alpha simple', dd.slide_match, piece, gap, true) t('crop', dd.slide_match, piece:crop(5, 20, 24, 39), gap) t('crop simple', dd.slide_match, gap:crop(65, 15, 94, 44), gap, true) t('comp', dd.slide_comparison, gap, full) t('comp rev', dd.slide_comparison, full, gap) t('comp same', dd.slide_comparison, full, full) t('comp size', dd.slide_comparison, full, piece) t('big', dd.slide_match, full, piece)
local two = full:copy() for y = 5, 9 do for x = 10, 14 do two:set_color(x, y, 0xffffff) end end for y = 30, 45 do for x = 40, 60 do two:set_color(x, y, 0xffffff) end end t('comp two', dd.slide_comparison, two, full) local faint = full:copy() for y = 30, 45 do for x = 40, 60 do faint:set_color(x, y, 0x4b6d8f) end end t('comp faint', dd.slide_comparison, faint, full) local thin = full:copy() for y = 30, 45 do thin:set_color(50, y, 0xffffff) end t('comp thin', dd.slide_comparison, thin, full) t('colors', function() return dd.available_colors() end)
t('td', function() local a = table.pack(touchDown(5, 900)) touchUp() return a.n, a[1] end)
told('ddddocr: sliders', [=[
crop simple #116 d998909bba1e
comp	true | {confidence=float 1.0,target={1=integer 80,2=integer 30},target_x=integer 80,target_y=integer 30}
comp rev #113 d6ce5e88881c
comp same	true | {confidence=float 0.0,target={1=integer 0,2=integer 0},target_x=integer 0,target_y=integer 0}
big	true | {confidence=float 0.0,target={1=integer 60,2=integer 30},target_x=integer 60,target_y=integer 30}
comp two #113 63a3e5380f53
comp faint #111 ae33e4e2e9aa
comp thin	true | {confidence=float 0.0,target={1=integer 0,2=integer 0},target_x=integer 0,target_y=integer 0}
colors #114 a5be56db5f48
td	true | integer 1 | integer 1
]=]) end
do -- image.cv: resizing, Lab
local cv = require 'image.cv' local P = pic(8, 6) local M = cv.from_image(P) local g = cv.cvt_color(M, 'BGR2GRAY')
local function d(v) return cv.is(v) and tostring(v) .. ' ' .. (dump(v:to_image()):gsub('(%x%x)%1%1', '%1')) or v end
for _, i in ipairs { 'nearest', 'linear', 'area', 'cubic', 'lanczos4' } do t('i ' .. i, function() return d(cv.resize(g, 5, 4, i)) end) end
local L = cv.cvt_color(cv.cvt_color(M, 'BGRA2BGR'), 'BGR2Lab') for i = 0, 2 do t('lab' .. i, function() return d(cv.extract_channel(L, i)) end) end
told('image.cv: resizing, Lab', [=[
i nearest	true | "cv.mat(5x4x1 uint8) 5x4:00 04 0c 10 17/11 15 1d 21 29/33 37 40 44 4c/44 48 51 55 5e"
i linear	true | "cv.mat(5x4x1 uint8) 5x4:05 0c 12 18 1e/1f 25 2c 33 39/38 40 46 4d 54/52 59 60 67 6e"
i area	true | "cv.mat(5x4x1 uint8) 5x4:07 0d 14 1a 20/1e 24 2b 32 38/3a 41 48 4e 55/51 58 5f 66 6c"
i cubic	true | "cv.mat(5x4x1 uint8) 5x4:04 0b 11 17 1e/1e 24 2b 32 39/39 41 47 4e 55/53 5a 61 68 70"
i lanczos4	true | "cv.mat(5x4x1 uint8) 5x4:04 0b 11 17 1d/1f 25 2c 33 3a/38 40 46 4d 54/53 5b 61 69 70"
lab0 #181 38d5352ee3c5
lab1 #181 6eb509959e9e
lab2 #181 abab08b4feef
]=]) end
do -- shapes
local function sho(n, i, o) local r, e, x = nil local ok, a, b = pcall(i.cv_to_shapes, i, o) if not ok or type(a) ~= 'table' then print(n, ok, tostring(a), tostring(b)) return end local q = {} for k, sp in ipairs(a) do local p = {} for j, v in ipairs(sp) do p[j] = v.x .. ',' .. v.y end q[k] = '[' .. table.concat(p, ' ') .. ']' end print(n, #a, table.concat(q, ' ')) end
local R = solid(60, 40, 0xffffff) for y = 10, 25 do for x = 15, 40 do R:set_color(x, y, 0x202020) end end sho('rect', R) sho('rect c', R, { closed = true }) sho('rect e0', R, { approx_epsilon = 0 }) sho('rect e10', R, { approx_epsilon = 10 }) sho('rect b1', R, { blur_size = 1 }) sho('rect b5', R, { blur_size = 5 }) local C = solid(60, 60, 0) for y = 0, 59 do for x = 0, 59 do if (x - 30) ^ 2 + (y - 28) ^ 2 <= 400 then C:set_color(x, y, 0xffffff) end end end sho('circ', C) sho('circ c', C, { closed = true }) sho('circ e1', C, { approx_epsilon = 1 }) sho('circ b1 e0', C, { blur_size = 1, approx_epsilon = 0 }) local W = solid(80, 60, 0xffffff) for y = 10, 50 do for x = 10, 70 do if x < 15 or x > 65 or y < 15 or y > 45 or (x > 30 and x < 50 and y > 25 and y < 35) then W:set_color(x, y, 0) end end end sho('nest', W) sho('nest c', W, { closed = true }) local P = pic(60, 50) sho('pic', P) sho('pic b1', P, { blur_size = 1 }) sho('pic b1 e0', P, { blur_size = 1, approx_epsilon = 0 }) sho('pic e0', P, { approx_epsilon = 0 }) sho('pic t', P, { canny_threshold1 = 20, canny_threshold2 = 40 }) sho('pic c', P, { closed = true }) local L = solid(50, 40, 0xffffff) for x = 5, 44 do L:set_color(x, 10 + x // 3, 0) L:set_color(x, 11 + x // 3, 0) end sho('line', L) local col = solid(60, 40, 0xff0000) for y = 10, 25 do for x = 15, 40 do col:set_color(x, y, 0x0000ff) end end sho('col', col) sho('one', solid(20, 20, 5)) sho('edge', (function() local i = solid(30, 30, 0xffffff) for y = 0, 12 do for x = 0, 14 do i:set_color(x, y, 0) end end return i end)())
told('shapes', [=[
rect	1	[17,9 14,12 15,25 40,25 40,10 38,9]
rect c	1	[17,9 16,10 15,10 15,11 14,12 14,23 15,24 15,25 40,25 40,10 39,10 38,9]
rect e0	1	[17,9 16,10 15,10 15,11 14,12 14,23 15,24 15,25 40,25 40,10 39,10 38,9]
rect e10	1	[17,9 15,25 40,25 38,9]
rect b1	1	[16,9 14,11 14,24 15,25 40,25 40,10 39,9]
rect b5	1	[18,9 17,10 15,10 15,12 14,13 14,22 15,23 15,25 40,25 40,10 38,10 37,9]
circ	1	[26,8 14,15 10,32 17,44 28,48 43,44 50,30 46,15 34,8]
circ c #436 243457c00f4
circ e1	1	[26,8 14,15 10,24 10,32 17,44 28,48 37,47 46,41 50,30 49,21 46,15 34,8]
circ b1 e0 #440 fdc99294f1c2
nest	3	[12,9 10,50 70,50 68,9] [17,14 14,17 15,45 65,45 63,14] [33,25 30,28 31,34 49,34 49,26 47,25]
nest c #226 2a01a56c9abb
pic #1102 e679b2e75116
pic b1 #4420 a3945e26cf9
pic b1 e0 #4423 fdb54785f88e
pic e0 #4350 5f39297370b8
pic t #5603 eaaac7feb59a
pic c #4349 332511e741c6
line	2	[4,11 4,13 43,26 44,23 7,11] [4,12 43,23 43,26 5,13]
col	0	
one	0	
edge	1	[14,0 14,11 13,12 0,12 14,12]
]=]) end
do -- shapes: small ones, polygons
local function sho(n, i, o) local r, e, x = nil local ok, a, b = pcall(i.cv_to_shapes, i, o) if not ok or type(a) ~= 'table' then print(n, ok, tostring(a), tostring(b)) return end local q = {} for k, sp in ipairs(a) do local p = {} for j, v in ipairs(sp) do p[j] = v.x .. ',' .. v.y end q[k] = '[' .. table.concat(p, ' ') .. ']' end print(n, #a, table.concat(q, ' ')) end
local function box(w, h, a, b, c, d) local i = solid(w, h, 0xffffff) for y = b, d do for x = a, c do i:set_color(x, y, 0) end end return i end for _, k in ipairs { 2, 3, 4, 5, 6, 8, 10, 14, 20 } do sho('sq' .. k, box(40, 40, 8, 8, 8 + k - 1, 8 + k - 1), { blur_size = 1 }) sho('sb' .. k, box(40, 40, 8, 8, 8 + k - 1, 8 + k - 1), { blur_size = 3 }) end for _, q in ipairs { { 30, 3 }, { 30, 4 }, { 30, 6 }, { 50, 5 }, { 80, 3 }, { 80, 6 } } do sho('ln' .. q[1] .. 'x' .. q[2], box(100, 30, 8, 8, 8 + q[1] - 1, 8 + q[2] - 1), { blur_size = 3 }) end
local R = box(60, 40, 15, 10, 40, 25) local C = solid(60, 60, 0) for y = 0, 59 do for x = 0, 59 do if (x - 30) ^ 2 + (y - 28) ^ 2 <= 400 then C:set_color(x, y, 0xffffff) end end end for _, o in ipairs { { closed = true, approx_epsilon = 2 }, { closed = false, approx_epsilon = 2 }, { closed = true, approx_epsilon = 5 }, { closed = true, approx_epsilon = 1 }, { approx_epsilon = 0.5 }, { closed = true, approx_epsilon = 10 }, {} } do local n = '' for k, v in pairs(o) do n = n .. ' ' .. k:sub(1, 1) .. '=' .. tostring(v) end sho('R' .. n, R, o) sho('C' .. n, C, o) end
local o = {} for i = 1, 14 do local ok, e = pcall(R.cv_find_polygon, R, o) print('fp' .. i, ok, ok and s(e) or e) local f, ty = tostring(e):match('field `([%w_]+)` must be an? (%w+)') if ok or not f then break end o[f] = ty == 'number' and 5 or ty == 'integer' and 5 or ty == 'boolean' and true or ty == 'table' and {} or 5 end for k, v in pairs(o) do print('fpo', k, tostring(v)) end t('fp none', R.cv_find_polygon, R) t('fp n', R.cv_find_polygon, R, 5)
told('shapes: small ones, polygons', [=[
sq2	0	
sb2	1	[8,7 7,8 7,9 8,10 9,10 10,9 10,8 9,7]
sq3	1	[9,7 7,9 8,10 10,10 10,8]
sb3	2	[8,7 7,8 7,10 8,11 9,10 10,11 11,10 10,9 11,8 10,7] [9,7 10,8 10,9 9,10 8,10 7,9]
sq4	1	[9,7 7,9 7,10 8,11 11,11 11,8 10,7]
sb4	2	[8,8 8,11 11,11 11,8] [8,9 9,8 10,8 11,9 11,10 10,11 9,11 8,10]
sq5	1	[9,7 7,9 7,11 8,12 12,12 12,8 11,7]
sb5	2	[10,7 9,8 8,8 8,9 7,10 8,11 8,12 12,12 12,8 11,8] [10,7 12,9 12,11 11,12 9,12 7,10]
sq6	1	[9,7 7,9 7,12 8,13 13,13 13,8 12,7]
sb6	1	[10,7 9,8 8,8 8,9 7,10 7,11 8,12 8,13 13,13 13,8 12,8 11,7]
sq8	1	[9,7 7,9 7,14 8,15 15,15 15,8 14,7]
sb8	1	[10,7 9,8 8,8 8,9 7,10 7,13 8,14 8,15 15,15 15,8 14,8 13,7]
sq10	1	[9,7 7,9 7,16 8,17 17,17 17,8 16,7]
sb10	1	[10,7 9,8 8,8 8,9 7,10 7,15 8,16 8,17 17,17 17,8 16,8 15,7]
sq14	1	[9,7 7,9 7,20 8,21 21,21 21,8 20,7]
sb14	1	[10,7 9,8 8,8 8,9 7,10 7,19 8,20 8,21 21,21 21,8 20,8 19,7]
sq20	1	[9,7 7,9 7,26 8,27 27,27 27,8 26,7]
sb20	1	[10,7 9,8 8,8 8,9 7,10 7,25 8,26 8,27 27,27 27,8 26,8 25,7]
ln30x3	1	[10,7 9,8 7,8 7,10 38,10 37,9 38,8 36,8 35,7]
ln30x4	1	[10,7 9,8 8,8 8,11 37,11 37,8 36,8 35,7]
ln30x6	1	[10,7 9,8 8,8 8,9 7,10 7,11 8,12 8,13 37,13 37,8 36,8 35,7]
ln50x5	1	[10,7 9,8 8,8 8,9 7,10 8,11 8,12 57,12 57,8 56,8 55,7]
ln80x3	1	[10,7 9,8 7,8 7,10 88,10 87,9 88,8 86,8 85,7]
ln80x6	1	[10,7 9,8 8,8 8,9 7,10 7,11 8,12 8,13 87,13 87,8 86,8 85,7]
R a=0.5	1	[17,9 16,10 15,10 15,11 14,12 14,23 15,24 15,25 40,25 40,10 39,10 38,9]
C a=0.5 #129 76811dec4ea5
R	1	[17,9 16,10 15,10 15,11 14,12 14,23 15,24 15,25 40,25 40,10 39,10 38,9]
C #431 ad5d850b5853
fp1	false	bad argument #2 to 'image.cv.find_polygon' (field `min_side_length` must be a number)
fp2	false	bad argument #2 to 'image.cv.find_polygon' (field `max_side_length` must be a number)
fp3	false	bad argument #2 to 'image.cv.find_polygon' (field `min_area` must be a number)
fp4	false	bad argument #2 to 'image.cv.find_polygon' (field `max_area` must be a number)
fp5	true	{}
fp none	false | "bad argument #2 to 'image.cv.find_polygon' (table expected, got no value)"
fp n	false | "bad argument #2 to 'image.cv.find_polygon' (table expected, got number)"
]=]) end
do -- shapes: search, compare
local function sho(n, i, o) local r, e, x = nil local ok, a, b = pcall(i.cv_to_shapes, i, o) if not ok or type(a) ~= 'table' then print(n, ok, tostring(a), tostring(b)) return end local q = {} for k, sp in ipairs(a) do local p = {} for j, v in ipairs(sp) do p[j] = v.x .. ',' .. v.y end q[k] = '[' .. table.concat(p, ' ') .. ']' end print(n, #a, table.concat(q, ' ')) end
local function shp(a) local q = {} for k, sp in ipairs(a) do local p = {} for j, v in ipairs(sp) do p[j] = v.x .. ',' .. v.y end q[k] = '[' .. table.concat(p, ' ') .. (sp.diff_score and (' d%.6g'):format(sp.diff_score) or '') .. ']' for a in pairs(sp) do if type(a) ~= 'number' and a ~= 'diff_score' then q[k] = q[k] .. ' +' .. tostring(a) end end end return table.concat(q, ' ') end
local S = solid(160, 120, 0xffffff) local function rect(i, a, b, c, d, col) for y = b, d do for x = a, c do i:set_color(x, y, col or 0) end end end rect(S, 10, 10, 40, 40) rect(S, 60, 10, 100, 30) rect(S, 120, 10, 150, 24) for y = 60, 100 do for x = 10, 10 + (y - 60) do S:set_color(x, y, 0) end end for y = 0, 119 do for x = 0, 159 do if (x - 90) ^ 2 + (y - 80) ^ 2 <= 400 then S:set_color(x, y, 0) end end end rect(S, 125, 60, 150, 85)
print('shapes', shp(S:cv_to_shapes())) local sq = { { x = 0, y = 0 }, { x = 30, y = 0 }, { x = 30, y = 30 }, { x = 0, y = 30 } } local tri = { { x = 0, y = 0 }, { x = 0, y = 40 }, { x = 40, y = 40 } } local rc = { { x = 0, y = 0 }, { x = 40, y = 0 }, { x = 40, y = 20 }, { x = 0, y = 20 } } local function fs(n, list, o) local ok, r, v = pcall(S.cv_find_shapes, S, list, o) if not ok or type(r) ~= 'table' then print(n, ok, tostring(r), tostring(v)) return end local q = {} for i, g in ipairs(r) do q[i] = '<' .. #g .. ' ' .. shp(g) .. '>' end print(n, #r, table.concat(q, ' '), type(v)) end
fs('fs sq', { sq }) fs('fs all', { sq, tri, rc }) for _, o in ipairs { { diff_threshold = 0.1 }, { diff_threshold = 1 }, { diff_threshold = 100 }, { diff_threshold = 0.1, approx_epsilon = 2 }, { diff_threshold = 0.1, approx_epsilon = 2, closed = true }, { diff_threshold = 0.1, min_area = 800 }, { diff_threshold = 0.1, max_area = 800 }, { diff_threshold = 0 }, { diff_threshold = 0.1, should_visualize = true }, {} } do local n = '' for k, v in pairs(o) do n = n .. ' ' .. k:sub(1, 4) .. '=' .. tostring(v) end fs('fs' .. n, { sq, tri }, o) end fs('fs none', {}) fs('fs bad', { 5 }) fs('fs bad2', { { { x = 1 } } }) fs('fs 2pt', { { { x = 0, y = 0 }, { x = 5, y = 5 } } }) t('fs img', function() local r = S:cv_find_shapes(S:crop(5, 5, 45, 45)) return r and #r, r and r[1] and shp(r[1]) end) t('fs nil', S.cv_find_shapes, S) t('fs 5', S.cv_find_shapes, S, 5)
local function fp(n, o) local ok, r, v = pcall(S.cv_find_polygon, S, o) if not ok or type(r) ~= 'table' then print(n, ok, tostring(r), tostring(v)) return end local k = {} for a in pairs(r) do k[#k + 1] = tostring(a) end print(n, #r, #r > 0 and s(r[1]) or '', shp(type(r[1]) == 'table' and r[1][1] and r or {}), type(v)) end for _, q in ipairs { { 0, 1000, 0, 100000 }, { 10, 50, 0, 100000 }, { 1, 1000, 1, 100000 }, { 0, 1000, 800, 1000 }, { 25, 35, 0, 100000 } } do fp('fp ' .. table.concat(q, ','), { min_side_length = q[1], max_side_length = q[2], min_area = q[3], max_area = q[4] }) end
local A, B = S:copy(), S:copy() rect(B, 70, 100, 79, 109, 0xff0000) rect(B, 5, 5, 6, 6, 0) B:set_color(100, 50, 0xfefefe) B:set_color(103, 50, 0xf0f0f0) B:set_color(106, 50, 0xe0e0e0) B:set_color(109, 50, 0xc0c0c0) B:set_color(112, 50, 0x808080) local function cmp(n, a, b, o) local ok, r, v = pcall(a.cv_compare_image, a, b, o) if not ok or type(r) ~= 'table' then print(n, ok, tostring(r), tostring(v)) return end print(n, #r, s(r):sub(1, 700), type(v)) end cmp('cmp', A, B) cmp('cmp same', A, A) cmp('cmp vis', A, B, { should_visualize = true }) cmp('cmp e0', A, B, { approx_epsilon = 0 }) cmp('cmp size', A, solid(10, 10, 0)) t('cdt', function() local r, v = S:cv_detect_templates({ S:crop(5, 5, 45, 45), S:crop(70, 58, 112, 102) }) return r, type(v) end)
told('shapes: search, compare', [=[
shapes #289 5bc4e7422104
fs sq	1	<0 >	nil
fs all	3	<0 > <0 > <0 >	nil
fs diff=0.1 #933 eb688fa7f829
fs diff=1 #1830 7b918795dde9
fs diff=100 #1832 1ef186684589
fs diff=0	2	<0 > <0 >	nil
fs	2	<0 > <0 >	nil
fs none	0		nil
fs bad	false	attempt to get length of a number value	nil
fs bad2	0		nil
fs 2pt	1	<0 >	nil
fs nil	false | "bad argument #2 to 'image.cv.find_shapes' (image_object expected, got no value)"
fs 5	false | "bad argument #2 to 'image.cv.find_shapes' (image_object expected, got number)"
fp 0,1000,0,100000 #523 12c9b090fda
fp 10,50,0,100000 #502 dd19e584a07f
fp 1,1000,1,100000 #523 fc9c9efb64bc
fp 0,1000,800,1000 #232 6279b334d473
fp 25,35,0,100000 #205 5110e640e326
cmp #395 6bded4542cdd
cmp same	0	{}	nil
cmp vis #404 db758e020765
cmp e0 #398 240c8b0d4512
cmp size	false	bad argument #2 to 'image.cv.compare_image' (the two images must have the same size)	nil
cdt	true | {} | "nil"
]=]) end
do -- pictures compared: what counts
local A = solid(200, 60, 0x808080) local B = A:copy() for d = 1, 40 do B:set_color(d * 4, 5, 0x808080 + d * 0x10101) B:set_color(d * 4, 10, 0x808080 - d * 0x10101) B:set_color(d * 4, 15, 0x808080 + d * 0x10000) B:set_color(d * 4, 20, 0x808080 + d * 0x100) B:set_color(d * 4, 25, 0x808080 + d) B:set_color(d * 4, 30, 0x808080 + d * 0x10000 - d * 0x100) end for y = 40, 48 do for x = 10, 30 do if x < 13 or x > 27 or y < 43 or y > 45 then B:set_color(x, y, 0) end end end for k = 0, 9 do B:set_color(50 + k, 40 + k, 0) end for k = 0, 12 do B:set_color(80 + k, 45 + (k % 3), 0) end local r = A:cv_compare_image(B) local rows = {} for _, q in ipairs(r) do if #q == 1 then local k = q[1].y rows[k] = math.min(rows[k] or 999, q[1].x // 4) end end for _, y in ipairs { 5, 10, 15, 20, 25, 30 } do print('row' .. y, rows[y]) end for i, q in ipairs(r) do if #q > 1 then print('sh' .. i, s(q)) end end for _, e in ipairs { 0, 2, 5 } do local r2 = A:cv_compare_image(B, { approx_epsilon = e }) for i, q in ipairs(r2) do if #q > 1 then print('e' .. e .. ' ' .. i, s(q)) end end end
told('pictures compared: what counts', [=[
row5	2
row10	2
row15	6
row20	3
row25	14
row30	2
sh2	{1={x=integer 89,y=integer 45},2={x=integer 91,y=integer 47}}
sh3	{1={x=integer 86,y=integer 45},2={x=integer 88,y=integer 47}}
sh4	{1={x=integer 83,y=integer 45},2={x=integer 85,y=integer 47}}
sh5	{1={x=integer 80,y=integer 45},2={x=integer 82,y=integer 47}}
sh6	{1={x=integer 50,y=integer 40},2={x=integer 59,y=integer 49}}
sh7 #125 1707a1fa496e
e0 2	{1={x=integer 89,y=integer 45},2={x=integer 91,y=integer 47}}
e0 3	{1={x=integer 86,y=integer 45},2={x=integer 88,y=integer 47}}
e0 4	{1={x=integer 83,y=integer 45},2={x=integer 85,y=integer 47}}
e0 5	{1={x=integer 80,y=integer 45},2={x=integer 82,y=integer 47}}
e0 6	{1={x=integer 50,y=integer 40},2={x=integer 59,y=integer 49}}
e0 7 #126 c038b5c69688
e2 2	{1={x=integer 89,y=integer 45},2={x=integer 91,y=integer 47}}
e2 3	{1={x=integer 86,y=integer 45},2={x=integer 88,y=integer 47}}
e2 4	{1={x=integer 83,y=integer 45},2={x=integer 85,y=integer 47}}
e2 5	{1={x=integer 80,y=integer 45},2={x=integer 82,y=integer 47}}
e2 6	{1={x=integer 50,y=integer 40},2={x=integer 59,y=integer 49}}
e2 7 #126 ea7d4281058a
e5 2	{1={x=integer 89,y=integer 45},2={x=integer 91,y=integer 47}}
e5 3	{1={x=integer 86,y=integer 45},2={x=integer 88,y=integer 47}}
e5 4	{1={x=integer 83,y=integer 45},2={x=integer 85,y=integer 47}}
e5 5	{1={x=integer 80,y=integer 45},2={x=integer 82,y=integer 47}}
e5 6	{1={x=integer 50,y=integer 40},2={x=integer 59,y=integer 49}}
e5 7 #126 a9e41598ac0d
]=]) end
do -- image.cv: contours, small circles and lines, words
local cv = require 'image.cv' local function flat(l) local o = {} for i, c in ipairs(l) do local p = {} for j, v in ipairs(c) do p[j] = v.x .. ',' .. v.y end o[i] = '[' .. table.concat(p, ' ') .. ']' end return table.concat(o, ' ') end local I = image.new(30, 24) for y = 0, 23 do for x = 0, 29 do local a = x >= 2 and x <= 13 and y >= 2 and y <= 13 and not (x >= 4 and x <= 11 and y >= 4 and y <= 11 and not (x >= 6 and x <= 8 and y >= 6 and y <= 8)) local b = x >= 18 and x <= 26 and y >= 3 and y <= 9 and not (x >= 20 and x <= 22 and y >= 5 and y <= 7) local c = x >= 5 and x <= 25 and y >= 17 and y <= 21 I:set_color(x, y, (a or b or c) and 0xffffff or 0) end end local g = cv.cvt_color(I, 'BGRA2GRAY') for _, m in ipairs { 'external', 'list', 'ccomp', 'tree', 'RETR_TREE', 0, 1, 2, 3 } do t('fc ' .. tostring(m), function() return flat(cv.find_contours(g, m, 'simple')) end) end t('fc none', function() return flat(cv.find_contours(g, 'external', 'none')):sub(1, 80) end) t('fc def', function() return flat(cv.find_contours(g)) end) t('fc zz', cv.find_contours, g, 'zz') t('fc img', function() return flat(cv.find_contours(I)) end)
local function hex(m) local i = cv.to_image(m) local w, h = i:size() local o = {} for y = 0, h - 1 do local r = '' for x = 0, w - 1 do r = r .. (i:get_color(x, y) ~= 0 and '#' or '.') end o[#o + 1] = r end return table.concat(o, '/') end
for r = 0, 8 do for _, th in ipairs { 1, 2, 3, -1 } do t('ci ' .. r .. ' ' .. th, function() local m = cv.zeros(24, 24, 'uint8') cv.circle(m, 11, 11, r, { 255 }, th) return hex(m) end) end end t('ci off', function() local m = cv.zeros(12, 12, 'uint8') cv.circle(m, 1, 10, 5, { 255 }, 1) return hex(m) end) t('ci f', function() local m = cv.zeros(24, 24, 'uint8') cv.circle(m, 11.4, 11.6, 4.5, { 255 }, 1) return hex(m) end)
for _, q in ipairs { { 2, 3, 20, 15 }, { 2, 20, 20, 3 }, { 5, 5, 5, 20 }, { 3, 12, 21, 12 } } do for _, th in ipairs { 1, 2, 3, 5 } do t('li ' .. table.concat(q, ',') .. ' ' .. th, function() local m = cv.zeros(24, 24, 'uint8') cv.line(m, q[1], q[2], q[3], q[4], { 255 }, th) return hex(m) end) end end for _, th in ipairs { 1, 2, 3, -1 } do t('re ' .. th, function() local m = cv.zeros(24, 24, 'uint8') cv.rectangle(m, 5, 6, 18, 15, { 255 }, th) return hex(m) end) t('po ' .. th, function() local m = cv.zeros(24, 24, 'uint8') cv.polylines(m, { { x = 3, y = 3 }, { x = 20, y = 5 }, { x = 12, y = 20 } }, true, { 255 }, th) return hex(m) end) end
for _, n in ipairs { 'circle', 'line', 'rectangle', 'polylines', 'fill_poly', 'draw_contours', 'put_text', 'flood_fill', 'blur', 'sobel', 'dilate', 'threshold', 'canny', 'resize', 'warp_affine', 'find_contours', 'contour_area', 'approx_poly_dp', 'match_template', 'min_area_rect', 'gaussian_blur', 'cvt_color', 'crop', 'arc_length', 'bounding_rect', 'box_points', 'fit_line', 'get_text_size', 'hconcat', 'to_image', 'from_image' } do if cv[n] then print('a0 ' .. n, select(2, pcall(function() cv[n]() end))) print('n0 ' .. n, select(2, pcall(load('local cv, m = ... cv.' .. n .. '()'), cv))) print('n1 ' .. n, select(2, pcall(load('local cv, m = ... return (cv.' .. n .. '(m))'), cv, g))) end end
t('tm const', function() local a = cv.cvt_color(solid(20, 20, 0x404040), 'BGRA2GRAY') local r = {} for _, h in ipairs { 'sqdiff', 'sqdiff_normed', 'ccorr', 'ccorr_normed', 'ccoeff', 'ccoeff_normed' } do local m = cv.match_template(g, cv.cvt_color(solid(5, 5, 0x404040), 'BGRA2GRAY'), h) local a, b = cv.min_max_loc(m) local n = cv.match_template(a and g, cv.cvt_color(solid(5, 5, 0), 'BGRA2GRAY'), h) r[#r + 1] = h .. ' ' .. s(cv.min_max_loc(m)) .. ' ' .. s(cv.min_max_loc(n)) end return table.concat(r, ' ; ') end)
told('image.cv: contours, small circles and lines, words', [=[
fc external	true | "[5,17 5,21 25,21 25,17] [18,3 18,9 26,9 26,3] [2,2 2,13 13,13 13,2]"
fc list #186 2608f42f6e65
fc ccomp #187 cf0a5b55af1b
fc tree #186 cbb46a0f97d9
fc 0	true | "[5,17 5,21 25,21 25,17] [18,3 18,9 26,9 26,3] [2,2 2,13 13,13 13,2]"
fc 1 #183 a7a9a76a285a
fc 2 #183 63fd9587ea3b
fc 3 #183 4fcece911b9c
fc none	true | "[5,17 5,18 5,19 5,20 5,21 6,21 7,21 8,21 9,21 10,21 11,21 12,21 13,21 14,21 15,2"
fc def	true | "[5,17 5,21 25,21 25,17] [18,3 18,9 26,9 26,3] [2,2 2,13 13,13 13,2]"
fc zz	false | "invalid contour mode: zz"
fc img	true | "[5,17 5,21 25,21 25,17] [18,3 18,9 26,9 26,3] [2,2 2,13 13,13 13,2]"
n1 from_image	cv.mat(30x24x1 uint8)
]=]) end
do -- image.cv: drawing
local cv = require 'image.cv' local function t(n, f) local ok, r = pcall(f) print(n, ok, r) end local pic2 = solid(24, 24, 0) for y = 0, 23 do for x = 0, 23 do if x > 3 and y > 3 and x + y < 24 or x > 18 and y > 15 and x < 23 and y < 22 then pic2:set_color(x, y, 0xffffff) end end end local function hex(m) local i = cv.to_image(m) local w, h = i:size() local o = {} for y = 0, h - 1 do local r = '' for x = 0, w - 1 do r = r .. (i:get_color(x, y) ~= 0 and '#' or '.') end o[#o + 1] = r end return table.concat(o, '/') end
for r = 0, 8 do for _, th in ipairs { 1, 2, 3, -1 } do t('ci ' .. r .. ' ' .. th, function() local m = cv.cvt_color(solid(24, 24, 0), 'BGRA2GRAY') m = cv.circle(m, 11, 11, r, { 255 }, th) return hex(m) end) end end t('ci off', function() local m = cv.cvt_color(solid(12, 12, 0), 'BGRA2GRAY') m = cv.circle(m, 1, 10, 5, { 255 }, 1) return hex(m) end) t('ci f', function() local m = cv.cvt_color(solid(24, 24, 0), 'BGRA2GRAY') m = cv.circle(m, 11.4, 11.6, 4.5, { 255 }, 1) return hex(m) end)
for _, q in ipairs { { 2, 3, 20, 15 }, { 2, 20, 20, 3 }, { 5, 5, 5, 20 }, { 3, 12, 21, 12 } } do for _, th in ipairs { 1, 2, 3, 5 } do t('li ' .. table.concat(q, ',') .. ' ' .. th, function() local m = cv.cvt_color(solid(24, 24, 0), 'BGRA2GRAY') m = cv.line(m, q[1], q[2], q[3], q[4], { 255 }, th) return hex(m) end) end end for _, th in ipairs { 1, 2, 3, -1 } do t('re ' .. th, function() local m = cv.cvt_color(solid(24, 24, 0), 'BGRA2GRAY') m = cv.rectangle(m, 5, 6, 18, 15, { 255 }, th) return hex(m) end) if th > 0 then t('po ' .. th, function() local m = cv.cvt_color(solid(24, 24, 0), 'BGRA2GRAY') m = cv.polylines(m, { { x = 3, y = 3 }, { x = 20, y = 5 }, { x = 12, y = 20 } }, true, { 255 }, th) return hex(m) end) end end
for _, th in ipairs { 1, 2, 3, -1 } do t('dc ' .. th, function() local m = cv.cvt_color(solid(24, 24, 0), 'BGRA2GRAY') m = cv.draw_contours(m, cv.find_contours(cv.cvt_color(pic2, 'BGRA2GRAY')), th == 1 and 0 or -1, { 255 }, th) return hex(m) end) end t('fp', function() local m = cv.cvt_color(solid(24, 24, 0), 'BGRA2GRAY') m = cv.fill_poly(m, { { x = 3, y = 3 }, { x = 20, y = 5 }, { x = 12, y = 20 } }, { 255 }) return hex(m) end) t('bgr', function() local m = cv.cvt_color(solid(6, 6, 0), 'BGRA2BGR') m = cv.line(m, 0, 0, 5, 5, { 10, 20, 30 }, 1) local i = cv.to_image(m) return ('%06x'):format(i:get_color(2, 2)) end)
told('image.cv: drawing', [=[
ci 0 1 #611 5a29e4a0b0b2
ci 0 2 #611 30a66968c827
ci 0 3 #611 690d4a5c7370
ci 0 -1 #612 ecde6b5ddbf
ci 1 1 #611 6cb6d5009172
ci 1 2 #611 1ab7e3ab0758
ci 1 3 #611 9475c62e5ecd
ci 1 -1 #612 215eaac75d94
ci 2 1 #611 a6a068cdb527
ci 2 2 #611 73e30190ce89
ci 2 3 #611 628f8c8ffdfe
ci 2 -1 #612 95d9cb04713d
ci 3 1 #611 3be87e6fe4b0
ci 3 2 #611 84f8709e6b8
ci 3 3 #611 5d289f19a882
ci 3 -1 #612 c79dc942248e
ci 4 1 #611 9eb81db3865
ci 4 2 #611 d95aab7c9f6
ci 4 3 #611 bc38bef8175b
ci 4 -1 #612 ef6593499bb3
ci 5 1 #611 cdcd732637ee
ci 5 2 #611 6103a2206565
ci 5 3 #611 5c926c4be9b0
ci 5 -1 #612 b1b3ac3e5e54
ci 6 1 #611 43b8716cbba3
ci 6 2 #611 6a9766955bd4
ci 6 3 #611 48f9d41ad45d
ci 6 -1 #612 6349f69438f5
ci 7 1 #611 d85454e03f58
ci 7 2 #611 128eda3d5405
ci 7 3 #611 d3bfb9acc336
ci 7 -1 #612 d17cecbc076a
ci 8 1 #611 f472cab22ee1
ci 8 2 #611 7d3f244fadb2
ci 8 3 #611 395b86e0ede3
ci 8 -1 #612 f353bf45115b
ci off #167 86238e330475
li 2,3,20,15 1 #619 ddb1f35d27b6
li 2,3,20,15 2 #619 3aa16bad9685
li 2,3,20,15 3 #619 bf3e8fb401be
li 2,3,20,15 5 #619 10b2c63abe5
li 2,20,20,3 1 #619 63ed907d2212
li 2,20,20,3 2 #619 5613b42cee32
li 2,20,20,3 3 #619 538b201bae73
li 2,20,20,3 5 #619 809288ca2c51
li 5,5,5,20 1 #618 71238d9c4d6b
li 5,5,5,20 2 #618 ad7bec368636
li 5,5,5,20 3 #618 48f64cf92815
li 5,5,5,20 5 #618 4cb463d6cfbd
li 3,12,21,12 1 #620 8865623c6a25
li 3,12,21,12 2 #620 eca9e0aece0e
li 3,12,21,12 3 #620 b78519c1ccb
li 3,12,21,12 5 #620 b23a5d38f19c
re 1 #609 47e8017777d4
po 1 #609 b3bd1c90b765
re 2 #609 97b16ca45dd9
po 2 #609 8652e2ed3e29
re 3 #609 7d470667b60a
po 3 #609 2dd20738f850
re -1 #610 e1a2fc123021
fp #607 4e97f8c80b3b
bgr	true	0a141e
]=]) end
do -- image.cv: triangles, rectangles, circles, hulls, lines
local cv = require 'image.cv' local function P(l) local o = {} for i = 1, #l, 2 do o[#o + 1] = { x = l[i], y = l[i + 1] } end return o end local function S(c) local o = {} for i, p in ipairs(c) do o[i] = ('%.9g,%.9g'):format(p.x, p.y) end return table.concat(o, ' ') end local function RR(x, y, w, h, a) return { center = { x = x, y = y }, size = { width = w, height = h }, angle = a } end
local G = { { 0, 0, 10, 0, 10, 10, 0, 10 }, { 3, 1, 12, 4, 9, 13, 1, 9 }, { 0, 0, 20, 3, 25, 15, 12, 22, 2, 14 }, { 5, 5, 15, 5, 10, 14 }, { 1, 1, 9, 2, 5, 8, 4, 4 }, { 0, 5, 5, 0, 10, 5, 5, 10 }, { 2, 2, 30, 2, 30, 8, 2, 8 } }
for i, g in ipairs(G) do t('tri ' .. i, function() local r = cv.min_enclosing_triangle(P(g)) return ('%.9g '):format(r.area) .. S(r.triangle) end) end
local R = { { RR(5, 5, 10, 10, 0), RR(8, 8, 10, 10, 0) }, { RR(5, 5, 10, 10, 0), RR(5, 5, 10, 10, 45) }, { RR(5, 5, 10, 10, 0), RR(20, 20, 4, 4, 0) }, { RR(10, 10, 20, 10, 30), RR(12, 9, 14, 12, -20) }, { RR(10, 10, 20, 20, 0), RR(10, 10, 4, 6, 10) }, { RR(10, 10, 4, 6, 10), RR(10, 10, 20, 20, 0) }, { RR(5, 5, 10, 10, 0), RR(15, 5, 10, 10, 0) }, { RR(5, 5, 10, 10, 0), RR(15, 15, 10, 10, 0) } }
for i, q in ipairs(R) do t('rri ' .. i, function() local r = cv.rotated_rectangle_intersection(q[1], q[2]) return r.code .. ' ' .. r.type .. ' ' .. S(r.contour) end) end
local C = { { G[1], { 5, 5, 15, 5, 15, 15, 5, 15 } }, { G[1], G[6] }, { G[2], G[3] }, { G[4], G[7] }, { G[1], { 20, 20, 30, 20, 30, 30 } }, { G[1], { 2, 2, 4, 2, 4, 4 } }, { { 2, 2, 4, 2, 4, 4 }, G[1] } }
for i, q in ipairs(C) do t('icc ' .. i, function() local r = cv.intersect_convex_convex(P(q[1]), P(q[2])) return ('%.9g '):format(r.area) .. S(r.contour) end) end
for i, g in ipairs(G) do t('mec ' .. i, function() local r, q = cv.min_enclosing_circle(P(g)) return s(r) .. ' ' .. s(q) end) t('mar ' .. i, function() local r = cv.min_area_rect(P(g)) return s(r) .. ' ' .. S(cv.box_points(r)) end) t('hull ' .. i, function() return S(cv.convex_hull(P(g))) .. ' | ' .. S(cv.convex_hull(P(g), true)) end) end
for i, g in ipairs(G) do t('fl ' .. i, function() local r = cv.fit_line(P(g)) return ('%.9g %.9g %.9g %.9g'):format(r.vx, r.vy, r.x, r.y) end) for _, h in ipairs { 'l1', 'l12', 'fair', 'welsch', 'huber' } do t('fl ' .. i .. h, function() local r = cv.fit_line(P(g), h) return ('%.7g %.7g %.7g %.7g'):format(r.vx, r.vy, r.x, r.y) end) end end
told('image.cv: triangles, rectangles, circles, hulls, lines', [=[
tri 1	true | "200 0,-10 0,10 20,10"
tri 4	true | "45 10,14 15,5 5,5"
tri 5	true | "26 5,8 9,2 1,1"
tri 6	true | "100 -5,0 5,10 15,-0"
tri 7	true | "336 2,-4 2,8 58,8"
rri 1	true | "1 partial 10,3 10,10 3,10 3,3"
rri 2 #132 db56d02aa287
rri 3	true | "0 none "
rri 5	true | "2 full 7.50943995,12.6071262 8.55132866,6.69828033 12.4905605,7.39287329 11.4486713,13.3017197"
rri 6	true | "2 full 7.50943995,12.6071262 8.55132866,6.69828033 12.4905605,7.39287329 11.4486713,13.3017197"
rri 7	true | "1 partial 10,0 10,10"
rri 8	true | "1 partial 10,10"
icc 1	true | "25 10,5 10,10 5,10 5,5"
icc 2	true | "50 0,5 5,0 10,5 5,10"
icc 3	true | "80.8741226 1.18181813,8.27272701 3,1 12,4 9,13 1.30769229,9.15384579"
icc 4	true | "25 13.333333,8 6.66666651,8 5,5 15,5"
icc 6	true | "2 2,2 4,2 4,4"
icc 7	true | "2 2,2 4,2 4,4"
mec 1	true | "{center={x=float 5.0,y=float 5.0},radius=float 7.0711679458618} nil"
mar 1 #140 624d4e9140a8
hull 1	true | "0,0 10,0 10,10 0,10 | 0,0 10,0 10,10 0,10"
mec 2	true | "{center={x=float 6.0,y=float 7.0},radius=float 6.7083039283752} nil"
hull 2	true | "3,1 12,4 9,13 1,9 | 3,1 12,4 9,13 1,9"
mec 3	true | "{center={x=float 12.5,y=float 7.5},radius=float 14.577480316162} nil"
mar 3 #252 88d00f3879aa
hull 3	true | "0,0 20,3 25,15 12,22 2,14 | 0,0 20,3 25,15 12,22 2,14"
mec 4	true | "{center={x=float 10.0,y=float 8.1111106872559},radius=float 5.8889894485474} nil"
hull 4	true | "5,5 15,5 10,14 | 5,5 15,5 10,14"
mec 5	true | "{center={x=float 4.75,y=float 3.5},radius=float 4.5070390701294} nil"
hull 5	true | "1,1 9,2 5,8 | 1,1 9,2 5,8"
mec 6	true | "{center={x=float 5.0,y=float 5.0},radius=float 5.0001001358032} nil"
hull 6	true | "0,5 5,0 10,5 5,10 | 0,5 5,0 10,5 5,10"
mec 7	true | "{center={x=float 16.0,y=float 5.0},radius=float 14.317921638489} nil"
mar 7 #126 d16a9b84a90c
hull 7	true | "2,2 30,2 30,8 2,8 | 2,2 30,2 30,8 2,8"
fl 1	true | "1 0 5 5"
fl 1l1	true | "1 0 5 5"
fl 1l12	true | "1 0 5 5"
fl 1fair	true | "1 0 5 5"
fl 1welsch	true | "1 0 5 5"
fl 1huber	true | "1 0 5 5"
fl 2	true | "0.573697209 0.819067478 6.25 6.75"
fl 2l12	true | "0.4546218 0.8906846 5.989793 6.933405"
fl 2fair	true | "0.4533287 0.8913434 5.957073 6.860405"
fl 2welsch	true | "0.4475608 0.8942535 5.73143 6.562917"
fl 2huber	true | "0.4544283 0.8907833 5.989133 6.954814"
fl 3	true | "0.902991652 0.429658145 11.8000002 10.8000002"
fl 3l12	true | "0.8660162 0.500016 13.12019 8.830145"
fl 3welsch	true | "0.8575314 0.5144316 12.56966 7.53724"
fl 3huber	true | "0.8624005 0.5062266 12.40403 8.226964"
fl 4	true | "-4.37113883e-08 1 10 8"
fl 4l12	true | "7.54979e-08 1 10 10.82777"
fl 4fair	true | "-4.371139e-08 1 10 8"
fl 4welsch	true | "-4.371139e-08 1 10 8"
fl 4huber	true | "-4.371139e-08 1 10 8"
fl 5	true | "0.857492924 0.51449579 4.75 3.75"
fl 5l12	true | "0.6438232 0.7651743 3.647143 3.582512"
fl 5fair	true | "0.673372 0.7393038 3.572951 3.445432"
fl 5welsch	true | "0.6016842 0.7987341 3.203638 3.40629"
fl 5huber	true | "0.6168926 0.7870473 3.66412 3.690878"
fl 6	true | "1 0 5 5"
fl 6l1	true | "1 0 5 5"
fl 6l12	true | "1 0 5 5"
fl 6fair	true | "1 0 5 5"
fl 6welsch	true | "1 0 5 5"
fl 6huber	true | "1 0 5 5"
fl 7	true | "1 0 16 5"
fl 7l1	true | "1 0 16 5"
fl 7l12	true | "1 0 16 5"
fl 7fair	true | "1 0 16 5"
fl 7welsch	true | "1 0 16 5"
fl 7huber	true | "1 0 16 5"
]=]) end
do -- matrix_dict: options
local _
local function bits(rows) local h, w = #rows, #rows[1] local i = solid(w, h, 0) for y = 1, h do for x = 1, w do if rows[y]:sub(x, x) == '#' then i:set_color(x - 1, y - 1, 0xffffff) end end end return i end
local A = bits { '..#..', '.#.#.', '#####', '#...#' } local I = bits { '##...', '#.#..', '##...' } local W = bits { '.......................', '...#.......##..........', '..#.#......#.#....#....', '.#####.....##....#.#...', '.#...#..........#####..', '................#...#..' }
local a, i = A:to_matrix('A'), I:to_matrix('B') local d = 0
d = matrix_dict.load_string(a .. '\n' .. i) local function show(...) local r = table.pack(...) for k = 1, r.n do if type(r[k]) == 'table' then local o = {} for _, v in ipairs(r[k]) do o[#o + 1] = v.word .. '@' .. v.x .. ',' .. v.y .. ' ' .. v.w .. 'x' .. v.h end r[k] = table.concat(o, ' ') end end return r.n, table.unpack(r, 1, r.n) end
local V = W:copy() V:set_color(3, 1, 0) V:set_color(18, 3, 0xffffff)
for _, q in ipairs { {}, { sim = 90 }, { sim = 0.9 }, { sim = 50 }, { sim = 30 }, { nms = true }, { nms = false }, { sim = 50, nms = false }, { sim = 50, nms = true }, { sim = 50, nms = true, nms_threshold = 0.1 }, { sim = 50, nms = true, nms_threshold = 0.9 }, { sim = 50, nms = true, nms_threshold = 10 }, { sim = 50, nms = true, nms_threshold = 90 }, { sim = 50, nms_threshold = 0.9 }, { sim = '80' }, { sim = 80, nms = 1 } } do t('oo ' .. s(q), function() return show(V:dm_ocr(d, q)) end) t('of ' .. s(q), function() return show(V:dm_find_str(d, 'A', q)) end) end
for _, v in ipairs { 30, 40, 50, 60, 70 } do t('num ' .. v, function() return show(V:dm_ocr(d, v)) end) end
told('matrix_dict: options', [=[
oo {}	true | integer 2 | "B" | "B@11,1 5x3"
of {}	true | integer 3 | integer -1 | integer -1 | ""
oo {sim=integer 90}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
of {sim=integer 90}	true | integer 3 | integer -1 | integer -1 | ""
of {sim=float 0.9}	true | integer 3 | integer -1 | integer -1 | ""
oo {sim=integer 50}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
of {sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
oo {sim=integer 30}	true | integer 2 | "ABBBA" | "A@1,1 5x4 B@5,2 5x3 B@11,1 5x3 B@11,3 5x3 A@16,2 5x4"
of {sim=integer 30}	true | integer 3 | integer -1 | integer -1 | ""
oo {nms=true}	true | integer 2 | "B" | "B@11,1 5x3"
of {nms=true}	true | integer 3 | integer -1 | integer -1 | ""
oo {nms=false}	true | integer 2 | "B" | "B@11,1 5x3"
of {nms=false}	true | integer 3 | integer -1 | integer -1 | ""
of {nms=false,sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
oo {nms=true,sim=integer 50}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
of {nms=true,sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
oo {nms=true,nms_threshold=float 0.1,sim=integer 50} #113 e52b939974b4
of {nms=true,nms_threshold=float 0.1,sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
of {nms=true,nms_threshold=float 0.9,sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
of {nms=true,nms_threshold=integer 10,sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
of {nms=true,nms_threshold=integer 90,sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
of {nms_threshold=float 0.9,sim=integer 50}	true | integer 3 | integer -1 | integer -1 | ""
oo {sim="80"}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
of {sim="80"}	true | integer 3 | integer -1 | integer -1 | ""
oo {nms=integer 1,sim=integer 80}	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
of {nms=integer 1,sim=integer 80}	true | integer 3 | integer -1 | integer -1 | ""
num 30	true | integer 2 | "ABBBA" | "A@1,1 5x4 B@5,2 5x3 B@11,1 5x3 B@11,3 5x3 A@16,2 5x4"
num 40	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
num 50	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
num 60	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
num 70	true | integer 2 | "ABA" | "A@1,1 5x4 B@11,1 5x3 A@16,2 5x4"
]=]) end
do -- shapes: scores in the three ways
local function make_triangle(n) local h = math.floor(math.sqrt(3) / 2 * n) return { { x = 1, y = h }, { x = n, y = h }, { x = n // 2, y = 1 } } end
local function make_rectangle(n) return { { x = 1, y = 1 }, { x = 1, y = n }, { x = n, y = n }, { x = n, y = 1 } } end
local function S(l) for i, c in ipairs(l) do local o = {} for _, p in ipairs(c) do o[#o + 1] = p.x .. ',' .. p.y end print('  ', i, table.concat(o, ' '), c.diff_score and ('%.6g'):format(c.diff_score)) end end
local img = image.new(400, 300)
for y = 60, 159 do for x = 50, 149 do img:set_color(x, y, 0xFFFFFF) end end
for y = 0, 86 do for x = 0, y * 100 // 87 do img:set_color(300 - y * 50 // 87 + x, 150 + y, 0xFF8800) end end
S(img:cv_to_shapes({ blur_size = 3, approx_epsilon = 2, closed = true }))
for i, l in ipairs(img:cv_find_shapes({ make_triangle(45), make_rectangle(40) }, { min_area = 2000, max_area = 20000, diff_threshold = .075, approx_epsilon = 2, shape_match_mode = 3, closed = true })) do print(i) S(l) end
print(#img:cv_find_shapes({ make_rectangle(40) }, { closed = true, diff_threshold = .05, min_area = 20001 })[1], select('#', img:cv_find_shapes({ make_rectangle(40) })))
local b = img:copy() for y = 200, 230 do for x = 10, 40 do b:set_color(x, y, 0xFFFFFF) end end S(img:cv_compare_image(b))
for _, m in ipairs { 1, 2, 3 } do for _, e in ipairs { 0, 1, 2, 5 } do for _, c in ipairs { true, false } do print('m', m, e, tostring(c)) for i, l in ipairs(img:cv_find_shapes({ make_triangle(45), make_rectangle(40) }, { diff_threshold = 5, approx_epsilon = e, shape_match_mode = m, closed = c })) do print(i) S(l) end end end end
told('shapes: scores in the three ways', [=[
  	1	299,150 251,236 349,236 301,150 349,235 251,235	nil
  	2	50,60 50,159 149,159 149,60	nil
1
2
  	1	50,60 50,159 149,159 149,60	0
0	1
  	1	10,200 10,230 40,230 40,200	nil
m	1	0	true
1
   #2364 362ca7dc7823
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.113295
2
   #2364 362c0daff1f5
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.000455238
m	1	0	false
1
   #2364 362ca7dc7823
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.113295
2
   #2364 362c0daff1f5
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.000455238
m	1	1	true
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235	1.87344
  	2	50,60 50,159 149,159 149,60	0.11284
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.610439
  	2	50,60 50,159 149,159 149,60	0
m	1	1	false
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	3.75476
  	2	52,59 50,159 149,159 147,59	0.131061
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	2.17315
  	2	52,59 50,159 149,159 147,59	0.00042824
m	1	2	true
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235	1.87344
  	2	50,60 50,159 149,159 149,60	0.11284
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.610439
  	2	50,60 50,159 149,159 149,60	0
m	1	2	false
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	3.75476
  	2	52,59 50,159 149,159 147,59	0.131061
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	2.17315
  	2	52,59 50,159 149,159 147,59	0.00042824
m	1	5	true
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235	1.87344
  	2	50,60 50,159 149,159 149,60	0.11284
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.610439
  	2	50,60 50,159 149,159 149,60	0
m	1	5	false
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	3.75476
  	2	52,59 50,159 149,159 147,59	0.131061
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	2.17315
  	2	52,59 50,159 149,159 147,59	0.00042824
m	2	0	true
1
  	1	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.0630871
2
   #2364 362bc1468ac7
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.000275753
m	2	0	false
1
  	1	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.0630871
2
   #2364 362bc1468ac7
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.000275753
m	2	1	true
1
  	1	50,60 50,159 149,159 149,60	0.0628113
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.70408
  	2	50,60 50,159 149,159 149,60	0
m	2	1	false
1
  	1	52,59 50,159 149,159 147,59	0.425508
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	1.9042
  	2	52,59 50,159 149,159 147,59	0.000259221
m	2	2	true
1
  	1	50,60 50,159 149,159 149,60	0.0628113
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.70408
  	2	50,60 50,159 149,159 149,60	0
m	2	2	false
1
  	1	52,59 50,159 149,159 147,59	0.425508
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	1.9042
  	2	52,59 50,159 149,159 147,59	0.000259221
m	2	5	true
1
  	1	50,60 50,159 149,159 149,60	0.0628113
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.70408
  	2	50,60 50,159 149,159 149,60	0
m	2	5	false
1
  	1	52,59 50,159 149,159 147,59	0.425508
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	1.9042
  	2	52,59 50,159 149,159 147,59	0.000259221
m	3	0	true
1
  	1	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.0810443
2
   #2364 362bc1115da1
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.000354244
m	3	0	false
1
  	1	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.0810443
2
   #2364 362bc1115da1
  	2	52,59 51,60 50,60 50,61 49,62 49,157 50,158 50,159 149,159 149,60 148,60 147,59	0.000354244
m	3	1	true
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235	2.27047
  	2	50,60 50,159 149,159 149,60	0.0807187
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.475014
  	2	50,60 50,159 149,159 149,60	0
m	3	1	false
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	3.31963
  	2	52,59 50,159 149,159 147,59	0.0804124
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	1.69104
  	2	52,59 50,159 149,159 147,59	0.000333236
m	3	2	true
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235	2.27047
  	2	50,60 50,159 149,159 149,60	0.0807187
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.475014
  	2	50,60 50,159 149,159 149,60	0
m	3	2	false
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	3.31963
  	2	52,59 50,159 149,159 147,59	0.0804124
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	1.69104
  	2	52,59 50,159 149,159 147,59	0.000333236
m	3	5	true
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235	2.27047
  	2	50,60 50,159 149,159 149,60	0.0807187
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235	0.475014
  	2	50,60 50,159 149,159 149,60	0
m	3	5	false
1
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	3.31963
  	2	52,59 50,159 149,159 147,59	0.0804124
2
  	1	299,150 251,236 349,236 301,150 349,235 251,235 299,152	1.69104
  	2	52,59 50,159 149,159 147,59	0.000333236
]=]) end
