-- detector = 2: the engine's own search. ORB and SIFT with the original's figures: tests/compat/observed_names2.lua
-- image:cv_detect_templates: mẫu bị xoay, co giãn, nghiêng trong ảnh tổng hợp có nền nhiễu; toạ độ đúng tính từ chính phép biến đổi dùng để dựng ảnh; lệch dưới 1 điểm ảnh.
local function noise(w, h, seed) local s = seed local function r() s = (s * 1103515245 + 12345) & 0x7FFFFFFF return s >> 16 end local v = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do local c = 90 + r() % 12 v:set_color(x, y, c << 16 | c << 8 | c) end end return v, r end
local function icon(w, h, seed) local v, r = noise(w, h, seed) for k = 1, 26 do local x, y, a, b, c = r() % w, r() % h, 4 + r() % (w // 4), 4 + r() % (h // 4), (r() % 256) << 16 | (r() % 256) << 8 | r() % 256 for j = y, math.min(h - 1, y + b) do for i = x, math.min(w - 1, x + a) do v:set_color(i, j, c) end end end return v end
local function paste(bg, t, deg, z, cx, cy, shear)                                           -- dán t xoay deg, phóng z, tâm ở (cx, cy); trả bốn góc đúng
  local w, h = t:size() local W, H = bg:size() local a = math.rad(deg) local c, s = math.cos(a) * z, math.sin(a) * z local k = shear or 0 local m = { c, -s + k * c, s, c + k * s } local det = m[1] * m[4] - m[2] * m[3]
  for y = 0, H - 1 do for x = 0, W - 1 do local u, v = x - cx, y - cy local p, q = (m[4] * u - m[2] * v) / det + (w - 1) / 2, (-m[3] * u + m[1] * v) / det + (h - 1) / 2 if p > -.5 and q > -.5 and p < w - .5 and q < h - .5 then
    local x0, y0 = math.max(0, math.min(w - 2, math.floor(p))), math.max(0, math.min(h - 2, math.floor(q))) local fx, fy = math.max(0, math.min(1, p - x0)), math.max(0, math.min(1, q - y0)) local o = 0
    local A, B, C, D = t:get_color(x0, y0), t:get_color(x0 + 1, y0), t:get_color(x0, y0 + 1), t:get_color(x0 + 1, y0 + 1) for sh = 0, 16, 8 do local e = ((A >> sh & 255) * (1 - fx) + (B >> sh & 255) * fx) * (1 - fy) + ((C >> sh & 255) * (1 - fx) + (D >> sh & 255) * fx) * fy o = o | math.floor(e + .5) << sh end bg:set_color(x, y, o) end end end
  local out = {} for i, p in ipairs { { (1 - w) / 2, (1 - h) / 2 }, { (w + 1) / 2, (1 - h) / 2 }, { (w + 1) / 2, (h + 1) / 2 }, { (1 - w) / 2, (h + 1) / 2 } } do out[i] = { x = cx + m[1] * p[1] + m[2] * p[2], y = cy + m[3] * p[1] + m[4] * p[2] } end return out
end
local A, B, C = icon(100, 80, 11), icon(90, 90, 22), icon(64, 48, 33) local worst = 0
for i, q in ipairs { { 0, 1, 0 }, { 30, 1, 0 }, { -75, 1.3, 0 }, { 160, .8, 0 }, { 10, 1.1, .25 } } do
  local bg = noise(420, 360, 5 + i) local want = paste(bg, A, q[1], q[2], 150, 170, q[3]) paste(bg, B, 45, 1, 320, 90)
  local r, v = bg:cv_detect_templates({ A, C, B, detector = 2, should_visualize = i == 1 }) assert(#r == 2, ('góc %d: %d kết quả'):format(q[1], #r)) assert(r[1].index == 1 and r[2].index == 3) assert(r[1].confidence >= 90 and r[1].confidence <= 100) assert(i ~= 1 or image.is(v))
  for k = 1, 4 do local e = math.sqrt((r[1][k].x - want[k].x) ^ 2 + (r[1][k].y - want[k].y) ^ 2) worst = math.max(worst, e) assert(e < 1, ('góc %d đỉnh %d lệch %.1f'):format(q[1], k, e)) end
  assert(q[3] ~= 0 or math.abs((r[1].angle - q[1] + 180) % 360 - 180) < 2, 'góc ' .. r[1].angle)
end
local bg = noise(300, 240, 9) paste(bg, C, -20, 1, 150, 120) local r = bg:cv_detect_templates({ C, detector = 2 }) assert(#r == 1, 'mẫu nhỏ 64x48') assert(#noise(300, 240, 1):cv_detect_templates({ A, B, C, detector = 2 }) == 0, 'không có mẫu') assert(#noise(20, 20, 1):cv_detect_templates({ A, detector = 2 }) == 0) assert(#bg:cv_detect_templates({ image.new(50, 50), detector = 2 }) == 0, 'mẫu trơn')
assert(#bg:cv_detect_templates({}) == 0 and not pcall(bg.cv_detect_templates, bg, 5)) assert(not pcall(bg.cv_detect_templates, bg, { A, detector = 9 })) assert(#bg:cv_detect_templates({ C, detector = 2, score_thresh = 85 }) == 1)
sys.log(('lệch lớn nhất %.2f điểm ảnh'):format(worst))
