-- Sizes and numbers at the edge of what the C code takes (built with AddressSanitizer: nothing is read or written outside)
local cv = require('image.cv') local mat, nan, inf = cv.mat, 0 / 0, math.huge
-- the sum of the sides is larger than an int
local a, t = mat.zeros(1, 1 << 24), {} for i = 1, 257 do t[i] = a end
assert(not pcall(cv.hconcat, t)) assert(not pcall(cv['repeat'], a, 1, 257)) a = mat.zeros(1 << 24, 1) for i = 1, 257 do t[i] = a end assert(not pcall(cv.vconcat, t)) a, t = nil, nil collectgarbage()
t = {} for i = 1, 70 do t[i] = mat.zeros(2, 2) end assert(not pcall(cv.merge, t))
-- steps of the Hough transform wider than the picture, and lines beyond place 32767
local m = mat.zeros(20, 20) for x = 0, 19 do m:set(3, x, 255) end for _, r in ipairs { 1.7, 11.44, 30, 81, 1000, 1e6, 1e300 } do assert(type(cv.hough_lines_p(m, r, 0.01, 3)) == 'table') end
m = mat.zeros(7, 1) m:set(6, 0, 255) for i = 1, 200 do cv.hough_lines_p(m, i * 0.11, 0.05, 1) end
m = mat.zeros(40010, 100) for x = 0, 99 do m:set(40000, x, 255) end local l = cv.hough_lines_p(m, 1, math.pi / 180, 50, 50, 5) assert(#l == 1 and l[1].y1 == 40000 and l[1].y2 == 40000 and math.abs(l[1].x1 - l[1].x2) == 99)
-- points and an accuracy that are no numbers
local P = { { x = 1, y = 2 }, { x = nan, y = 1 }, { x = inf, y = -inf }, { x = 1e300, y = -1e300 }, { x = 4, y = 1 }, { x = 2, y = 8 } }
for _, e in ipairs { 0, 1, nan, 1e200, inf } do for _, closed in ipairs { true, false } do pcall(cv.approx_poly_dp, P, e, closed) assert(#cv.approx_poly_dp({ { x = 0, y = 0 }, { x = 5, y = 0 }, { x = 5, y = 5 }, { x = 5, y = 5 }, { x = 0, y = 5 } }, e, closed) > 0) end end
for _, f in ipairs { 'convex_hull', 'min_area_rect', 'min_enclosing_circle', 'min_enclosing_triangle', 'fit_line', 'moments', 'arc_length', 'contour_area' } do pcall(cv[f], P) end
-- a border far wider than the picture is laid out by its period
m = mat.zeros(1, 3) for x = 0, 2 do m:set(0, x, x + 1) end
local function row(kind) local o, s = cv.copy_make_border(m, 0, 0, 7, 7, kind), {} for x = 0, 16 do s[#s + 1] = math.tointeger(o:get(0, x)) end return table.concat(s) end
for kind, want in pairs { reflect = '11233211233211233', reflect101 = '23212321232123212', wrap = '31231231231231231' } do assert(row(kind) == want, kind .. ' ' .. row(kind)) end
