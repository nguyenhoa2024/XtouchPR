-- detector = 2 (SURF) on turned, scaled and sheared pieces in a noisy picture: the 23 lines are what the original (1.3.8-20261225) answered on 2026-12-27.
-- ORB, SIFT: tests/compat/observed_names2.lua; more of SURF: tests/compat/observed_tmpl2.lua. "want" is where the corners really are.
local function noise(w, h, seed) local s = seed local function r() s = (s * 1103515245 + 12345) & 0x7FFFFFFF return s >> 16 end local v = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do local c = 90 + r() % 12 v:set_color(x, y, c << 16 | c << 8 | c) end end return v, r end
local function icon(w, h, seed) local v, r = noise(w, h, seed) for k = 1, 26 do local x, y, a, b, c = r() % w, r() % h, 4 + r() % (w // 4), 4 + r() % (h // 4), (r() % 256) << 16 | (r() % 256) << 8 | r() % 256 for j = y, math.min(h - 1, y + b) do for i = x, math.min(w - 1, x + a) do v:set_color(i, j, c) end end end return v end
local function paste(bg, t, deg, z, cx, cy, shear)                                           -- dán t xoay deg, phóng z, tâm ở (cx, cy); trả bốn góc đúng
  local w, h = t:size() local W, H = bg:size() local a = math.rad(deg) local c, s = math.cos(a) * z, math.sin(a) * z local k = shear or 0 local m = { c, -s + k * c, s, c + k * s } local det = m[1] * m[4] - m[2] * m[3]
  for y = 0, H - 1 do for x = 0, W - 1 do local u, v = x - cx, y - cy local p, q = (m[4] * u - m[2] * v) / det + (w - 1) / 2, (-m[3] * u + m[1] * v) / det + (h - 1) / 2 if p > -.5 and q > -.5 and p < w - .5 and q < h - .5 then
    local x0, y0 = math.max(0, math.min(w - 2, math.floor(p))), math.max(0, math.min(h - 2, math.floor(q))) local fx, fy = math.max(0, math.min(1, p - x0)), math.max(0, math.min(1, q - y0)) local o = 0
    local A, B, C, D = t:get_color(x0, y0), t:get_color(x0 + 1, y0), t:get_color(x0, y0 + 1), t:get_color(x0 + 1, y0 + 1) for sh = 0, 16, 8 do local e = ((A >> sh & 255) * (1 - fx) + (B >> sh & 255) * fx) * (1 - fy) + ((C >> sh & 255) * (1 - fx) + (D >> sh & 255) * fx) * fy o = o | math.floor(e + .5) << sh end bg:set_color(x, y, o) end end end
  local out = {} for i, p in ipairs { { (1 - w) / 2, (1 - h) / 2 }, { (w + 1) / 2, (1 - h) / 2 }, { (w + 1) / 2, (h + 1) / 2 }, { (1 - w) / 2, (h + 1) / 2 } } do out[i] = { x = cx + m[1] * p[1] + m[2] * p[2], y = cy + m[3] * p[1] + m[4] * p[2] } end return out
end
local A, B, C = icon(100, 80, 11), icon(90, 90, 22), icon(64, 48, 33) local L = {}
local function show(n, r) for _, e in ipairs(r) do local t = {} for k = 1, 4 do t[k] = e[k].x .. ',' .. e[k].y end L[#L + 1] = ('%s i%d %.9f %.4f %s'):format(n, e.index, e.confidence, e.angle, table.concat(t, ' ')) end if #r == 0 then L[#L + 1] = n .. ' none' end end
for i, q in ipairs { { 0, 1, 0 }, { 30, 1, 0 }, { -75, 1.3, 0 }, { 160, .8, 0 }, { 10, 1.1, .25 } } do
  local bg = noise(420, 360, 5 + i) local want = paste(bg, A, q[1], q[2], 150, 170, q[3]) paste(bg, B, 45, 1, 320, 90)
  show('s' .. i, bg:cv_detect_templates({ A, C, B, detector = 2, score_thresh = 20 }))
  local t = {} for k = 1, 4 do t[k] = ('%.1f,%.1f'):format(want[k].x, want[k].y) end L[#L + 1] = 'want ' .. table.concat(t, ' ')
end
local bg = noise(300, 240, 9) paste(bg, C, -20, 1, 150, 120)
show('small', bg:cv_detect_templates({ C, detector = 2, score_thresh = 20 })) show('none', noise(300, 240, 1):cv_detect_templates({ A, B, C, detector = 2 })) show('tiny', noise(20, 20, 1):cv_detect_templates({ A, detector = 2 })) show('plain', bg:cv_detect_templates({ image.new(50, 50), detector = 2 }))
local W = {
  's1 i1 90.000000000 -1.8851 101,131 205,127 201,211 101,208',
  's1 i3 80.487804878 46.0271 321,26 382,90 318,155 255,91',
  'want 100.5,130.5 200.5,130.5 200.5,210.5 100.5,210.5',
  's2 i1 90.000000000 27.6647 127,111 216,158 173,231 87,180',
  's2 i2 75.000000000 -135.7685 322,89 280,48 321,90 350,123',
  's2 i3 82.926829268 45.2982 320,27 382,90 319,155 255,91',
  'want 126.9,111.0 213.5,161.0 173.5,230.3 86.9,180.3',
  's3 i1 90.000000000 -74.1581 84,216 118,96 218,120 185,248',
  's3 i2 75.000000000 -135.7249 322,89 280,49 321,90 350,123',
  's3 i3 85.365853659 46.8225 321,28 380,91 319,158 248,89',
  'want 83.7,218.9 117.4,93.3 217.8,120.2 184.2,245.8',
  's4 i1 86.666666667 163.3892 198,187 126,209 104,153 176,124',
  's4 i2 75.000000000 -135.6930 322,89 280,48 321,90 351,123',
  's4 i3 82.926829268 46.2872 321,26 381,90 319,155 254,91',
  'want 198.0,186.2 122.8,213.5 101.0,153.4 176.1,126.0',
  's5 i1 86.666666667 9.9290 91,115 201,134 207,224 99,207',
  's5 i2 75.000000000 -33.8931 87,197 197,123 4873,-1934 181,91',
  's5 i3 87.804878049 45.4231 320,27 382,90 319,155 255,91',
  'want 93.2,115.9 201.6,135.0 207.9,225.5 99.6,206.4',
  'small i1 75.000000000 -18.4586 116,109 166,92 192,132 122,168',
  'none none',
  'tiny none',
  'plain none',
}
assert(#L == #W, #L) for k = 1, #W do assert(L[k] == W[k], ('%d: %s\nexpected %s'):format(k, L[k], tostring(W[k]))) end
local _, v = bg:cv_detect_templates({ C, detector = 2, should_visualize = true }) assert(image.is(v))
assert(#bg:cv_detect_templates({}) == 0 and not pcall(bg.cv_detect_templates, bg, 5)) assert(not pcall(bg.cv_detect_templates, bg, { A, detector = 9 }))
