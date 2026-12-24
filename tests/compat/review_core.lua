-- Found by reading, 25 Dec 2026: calls that ran for minutes, or counted beyond what a number holds.
local t = {} for i = 1, 9 do t[i] = t end local from = os.clock() local ok, e = pcall(screen.is_colors, { t }) assert(not ok and e:find('expected, got {', 1, true) and #e < 100000 and os.clock() - from < 1)      -- a table that holds itself
local im = image.new(5, 5) assert(im:get_color(math.mininteger, 0) == 0 and im:get_color(0, math.mininteger) == 0 and im:set_color(math.mininteger, math.mininteger, 1) == im)
local cv, s = require 'image.cv', image.new(200, 200) for d = 0, 359 do s:set_color(math.floor(100 + 40 * math.cos(d / 57.3)), math.floor(100 + 40 * math.sin(d / 57.3)), 0xffffff) end
local function circle(a, b) local c = cv.hough_circles(s, 'gradient', 1, 20, 100, 20, a, b) return #c, c[1] and math.floor(c[1].radius + 0.5) end
for _, r in ipairs { { 0, 0 }, { 30, 50 }, { 1, 400 }, { 1, 2000000000 } } do local n, radius = circle(r[1], r[2]) assert(n == 1 and radius == 40, r[2]) end assert(circle(2000000000, 0) == 0 and circle(2147483647, 2147483647) == 0)
