-- image:cv_to_shapes, cv_find_shapes, cv_compare_image, cv_find_image trên đúng mã C của bản dựng không có OpenCV (iOS/CvFallback.h). Ví dụ của tài liệu, hình vẽ sẵn.
local function near(a, b, tol, what) if math.abs(a - b) > tol then error((what or '') .. ' ' .. a .. ' ~= ' .. b, 2) end end
local function make_triangle(n) local h = math.floor(math.sqrt(3) / 2 * n) return { { x = 1, y = h }, { x = n, y = h }, { x = n // 2, y = 1 } } end
local function make_rectangle(n) return { { x = 1, y = 1 }, { x = 1, y = n }, { x = n, y = n }, { x = n, y = 1 } } end
local img = image.new(400, 300)
for y = 60, 159 do for x = 50, 149 do img:set_color(x, y, 0xFFFFFF) end end
for y = 0, 86 do for x = 0, y * 100 // 87 do img:set_color(300 - y * 50 // 87 + x, 150 + y, 0xFF8800) end end
local s, v = assert(img:cv_to_shapes({ blur_size = 3, approx_epsilon = 2, closed = true, should_visualize = true })) assert(#s == 2 and image.is(v)) local w, h = v:size() assert(w == 400 and h == 300)
local r, vis = assert(img:cv_find_shapes({ make_triangle(45), make_rectangle(40) }, { min_area = 2000, max_area = 20000, diff_threshold = .075, approx_epsilon = 2, shape_match_mode = 3, closed = true, should_visualize = true }))
assert(#r == 2 and #r[1] == 0 and #r[2] == 1 and image.is(vis)) assert(#r[2][1] == 4 and r[2][1].diff_score < .005) for _, p in ipairs(r[2][1]) do assert((math.abs(p.x - 50) < 3 or math.abs(p.x - 149) < 3) and (math.abs(p.y - 60) < 3 or math.abs(p.y - 159) < 3), 'góc hình vuông') end
-- observed: the point of this triangle is one pixel wide, its border stays open and is no triangle for the original either
assert(#img:cv_find_shapes({ make_rectangle(40) }, { closed = true, diff_threshold = .05, min_area = 20001 })[1] == 0) assert(select('#', img:cv_find_shapes({ make_rectangle(40) })) == 1)
local b = img:copy() for y = 200, 230 do for x = 10, 40 do b:set_color(x, y, 0xFFFFFF) end end local c = assert(img:cv_compare_image(b)) assert(#c == 1 and #c[1] == 4) near(c[1][1].x, 10, 1) near(c[1][1].y, 200, 1) assert(#img:cv_compare_image(img) == 0)
local small = image.new(20, 20) for y = 0, 19 do for x = 0, 19 do small:set_color(x, y, img:get_color(x + 140, y + 150)) end end local x, y, k = img:cv_find_image(small) assert(x == 140 and y == 150 and k > 99.9) local bin = img:copy() bin:cv_binaryzation(100) assert(bin:get_color(60, 70) == 0xFFFFFF and bin:get_color(0, 0) == 0)
-- hạt nhân rất lớn, bước rất nhỏ: xong nhanh hoặc báo lỗi, không treo
local t0 = sys.mtime() local big = image.new(300, 500) big:set_color(150, 250, 0xFFFFFF) assert(cv.blur(big, 1 << 40):get_color(0, 0) == 0 and cv.dilate(big, 99):get_color(101, 201) == 0xFFFFFF and cv.dilate(big, 99):get_color(100, 200) == 0 and cv.erode(big, 99):get_color(150, 250) == 0)
local n, e = cv.hough_lines(big, 1, 1e-9, 1e-9) assert(n == nil and type(e) == 'string') assert(#cv.hough_circles(big, 900000000, 900000001, 1) == 0) local m = cv.match_template_map(big, cv.crop(big, 101, 201, 100, 100)) assert(m:get_color(100, 200) & 255 == 255 and m:get_color(0, 0) & 255 == 128, 'khớp hẳn = 255, vùng phẳng = 128') assert(sys.mtime() - t0 < 5000, 'quá chậm: ' .. sys.mtime() - t0)
-- từng làm sập tiến trình (tìm ra bằng tests/fuzz.lua)
for _, bad in ipairs { { 5 }, { { 1 } }, { { 1, 'x' } }, { {}, {}, {} }, { { 0 / 0, 1 }, { 1, 1 }, { 2, 2 } } } do assert(not pcall(cv.bounding_rect, bad)) assert(#bad < 3 or not pcall(cv.contour_area, bad)) end
for _, a in ipairs { { 1, 3 }, { 0 }, { 'x' }, { math.mininteger, 1.5 } } do local big for _ = 1, 40 do local v = sys.rnd(table.unpack(a)) assert(math.type(v) == 'integer' and v >= 0 and v <= 4294967295) big = big or v > 3 end assert(big) end      -- arguments mean nothing, as in the original
assert(debug.traceback('x', math.mininteger):sub(1, 1) == 'x' and debug.traceback('x', math.maxinteger):sub(1, 1) == 'x') assert(not pcall(timer.elapsed, 5))
