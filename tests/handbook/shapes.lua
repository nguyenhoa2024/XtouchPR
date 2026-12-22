-- image:cv_to_shapes, cv_find_shapes, cv_compare_image, cv_find_image trên đúng mã C của bản dựng không có OpenCV (iOS/CvFallback.h). Ví dụ của tài liệu, hình vẽ sẵn.
local function near(a, b, tol, what) if math.abs(a - b) > tol then error((what or '') .. ' ' .. a .. ' ~= ' .. b, 2) end end
local function make_triangle(n) local h = math.floor(math.sqrt(3) / 2 * n) return { { x = 1, y = h }, { x = n, y = h }, { x = n // 2, y = 1 } } end
local function make_rectangle(n) return { { x = 1, y = 1 }, { x = 1, y = n }, { x = n, y = n }, { x = n, y = 1 } } end
local img = image.new(400, 300)
for y = 60, 159 do for x = 50, 149 do img:set_color(x, y, 0xFFFFFF) end end
for y = 0, 86 do for x = 0, y * 100 // 87 do img:set_color(300 - y * 50 // 87 + x, 150 + y, 0xFF8800) end end
local s, v = assert(img:cv_to_shapes({ blur_size = 3, approx_epsilon = 2, closed = true, should_visualize = true })) assert(#s == 2 and image.is(v)) local w, h = v:size() assert(w == 400 and h == 300)
local r, vis = assert(img:cv_find_shapes({ make_triangle(45), make_rectangle(40) }, { min_area = 2000, max_area = 20000, diff_threshold = .075, approx_epsilon = 2, shape_match_mode = 3, closed = true, should_visualize = true }))
assert(#r == 2 and #r[1] == 1 and #r[2] == 1 and image.is(vis)) assert(#r[1][1] == 3 and #r[2][1] == 4 and r[2][1].diff_score < .005) for _, p in ipairs(r[2][1]) do assert((math.abs(p.x - 50) < 3 or math.abs(p.x - 149) < 3) and (math.abs(p.y - 60) < 3 or math.abs(p.y - 159) < 3), 'góc hình vuông') end
assert(#img:cv_find_shapes({ make_rectangle(40) }, { closed = true, diff_threshold = .05, min_area = 20001 })[1] == 0) assert(select('#', img:cv_find_shapes({ make_rectangle(40) })) == 1)
local b = img:copy() for y = 200, 230 do for x = 10, 40 do b:set_color(x, y, 0xFFFFFF) end end local c = assert(img:cv_compare_image(b)) assert(#c == 1 and #c[1] == 4) near(c[1][1].x, 10, 1) near(c[1][1].y, 200, 1) assert(#img:cv_compare_image(img) == 0)
local small = image.new(20, 20) for y = 0, 19 do for x = 0, 19 do small:set_color(x, y, img:get_color(x + 140, y + 150)) end end local x, y, k = img:cv_find_image(small) assert(x == 140 and y == 150 and k > 99.9) local bin = img:copy() bin:cv_binaryzation(100) assert(bin:get_color(60, 70) == 0xFFFFFF and bin:get_color(0, 0) == 0)
