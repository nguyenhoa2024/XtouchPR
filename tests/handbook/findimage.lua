-- image:find_image / screen.find_image: confidence is normalized correlation, find_all gives one result per match, downscale misses no position, mask, speed.
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function rect(im, l, t, r, b, c) for y = t, b do for x = l, r do im:set_color(x, y, c) end end return im end
-- fake "text": seeded random strokes on a white background
local function word(seed, w, h) local im = rect(image.new(w, h), 0, 0, w - 1, h - 1, 0xFFFFFF) local s = seed
  for x = 2, w - 3, 3 do s = (s * 1103515245 + 12345) & 0x7FFFFFFF local a = 2 + s % (h - 5) rect(im, x, a, x + 1, math.min(h - 3, a + 2 + (s >> 8) % (h // 2)), 0x222222) end return im end
local W, H = 300, 200 local page = rect(image.new(W, H), 0, 0, W - 1, H - 1, 0xFFFFFF) local on, off = word(3, 40, 16), word(77, 40, 16)
page:draw_image(on, 31, 45) page:draw_image(on, 200, 120) page:draw_image(on, 33, 157)

local x, y = page:find_image(on, 95) eq(x, 31) eq(y, 45)
x, y = page:find_image(off, 95) eq(x, -1, 'chữ khác không được báo là thấy ở ngưỡng mặc định')
local thin = rect(rect(image.new(30, 9), 0, 0, 29, 8, 0xFFFFFF), 0, 4, 29, 4, 0xDDDDDD) x = page:find_image(thin, 90) eq(x, -1, 'đường kẻ nhạt không khớp vùng trắng')
x, y = page:find_image(on, 95, 150, 100, W - 1, H - 1) eq(x, 200) eq(y, 120)

-- find_all: exactly three matches, from the top; downscaled still finds all three (odd and even coordinates) at the exact pixel
for _, scale in ipairs { 1, 0.5, 0.3, 0.1 } do
  local all = page:find_image(on, { find_all = true, confidence_threshold = 90, downscale = scale }) eq(#all, 3, 'số chỗ ở ' .. scale)
  for i, p in ipairs { { 31, 45 }, { 200, 120 }, { 33, 157 } } do eq(all[i].x, p[1], scale) eq(all[i].y, p[2], scale) assert(all[i].confidence > 99.99) end
  x, y = page:find_image(on, { downscale = scale }) assert(x == 31 and y == 45, scale .. ': ' .. x .. ',' .. y)
end

-- mask: the black part of the mask may differ in any way
local cover = rect(on:copy(), 0, 0, 12, 15, 0x00FF00) local mask = rect(rect(image.new(40, 16), 0, 0, 39, 15, 0xFFFFFF), 0, 0, 12, 15, 0)
eq((page:find_image(cover, 95)), -1) for _, scale in ipairs { 1, 0.5 } do x, y = page:find_image(cover, { mask = mask, downscale = scale }) eq(x, 31, 'mặt nạ') eq(y, 45) end
eq((page:find_image(cover, { mask = rect(image.new(40, 16), 0, 0, 39, 15, 0) })), -1, 'mặt nạ đen hết')

-- single-colour template is compared by colour; checked against cv_find_image (same formula)
eq((page:find_image(rect(image.new(5, 5), 0, 0, 4, 4, 0xFF0000), 60)), -1) x, y = page:find_image(rect(image.new(5, 5), 0, 0, 4, 4, 0xFFFFFF), 100) eq(x, 0) eq(y, 0)
local a, b, s = page:cv_find_image(off) local best = page:find_image(off, { confidence_threshold = s - 0.01 }) assert(best >= 0 and page:find_image(off, { confidence_threshold = s + 0.01 }) == -1, 'cùng thang điểm với cv_find_image')

-- 750 x 1334 white screen, 250 x 70 template: used to take 28 seconds on a desktop
local screen_ = rect(image.new(75, 133), 0, 0, 74, 132, 0xFFFFFF):resize_copy(750, 1334) local big = word(11, 250, 70) screen_:draw_image(big, 401, 903) local t0 = sys.tick()
x, y = screen_:find_image(big, 95) eq(x, 401) eq(y, 903) eq((screen_:find_image(word(12, 250, 70), 95)), -1) local all = screen_:find_image(big, { find_all = true, confidence_threshold = 90, downscale = 0.5 }) eq(#all, 1) eq(all[1].x, 401)
assert(sys.tick() - t0 < 20000, 'ba lần tìm mất ' .. (sys.tick() - t0) .. ' ms')
