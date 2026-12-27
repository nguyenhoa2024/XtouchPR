-- Pictures large enough to be shared out over the cores (iOS/Parallel.h): the same numbers as one thread gives. The sums were taken from the engine as it was before (353f3cf); the search is checked against
-- the score written out in Lua (100 * (1 - 2 * D / sqrt(Et * Ei)), as measured on the original); a child of fork, which has no other threads, does the same work alone.
local s = 11 local function rnd(n) s = (s * 1103515245 + 12345) % 2147483648 return (s // 65536) % n end
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local function sum(im) local w, h = im:size() local a = w * 7 + h for y = 0, h - 1 do for x = 0, w - 1 do local c, o = im:get_color(x, y) a = (a * 31 + c * 7 + (o or 0)) % 1000000007 end end return a end
local function fill(w, h, f) local im = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do local c = f(x, y) if c then im:set_color(x, y, c) end end end return im end
local solid = fill(97, 211, function() return rnd(1 << 24) end)
local glass = fill(131, 97, function(x, y) if y > 40 and y < 60 then return nil end local a = y < 20 and 255 or rnd(256) return a << 24 | rnd(1 << 24) end)
local out = {}
local function note(name, v) out[#out + 1] = v end
for _, im in ipairs { solid, glass } do
  for _, z in ipairs { { 585, 700 }, { 601, 40 }, { 40, 601 }, { 77, 90 }, { 33, 33 } } do local c = im:copy() c:resize(z[1], z[2]) note('resize', sum(c)) if z[1] == 585 then c:resize(301, 333) note('shrink', sum(c)) c:turn_left() c:resize(700, 300) note('turned', sum(c)) end end
  local W, H = 517, 403 local c = im:copy() c:resize(W, H) local r, l, u = c:copy(), c:copy(), c:copy() r:turn_right() l:turn_left() u:turn_upondown()
  for k = 1, 400 do local x, y = rnd(W), rnd(H) local p, a = c:get_color(x, y) for n, q in pairs { right = { r:get_color(H - 1 - y, x) }, left = { l:get_color(y, W - 1 - x) }, half = { u:get_color(W - 1 - x, H - 1 - y) } } do eq(q[1], p, n) eq(q[2], a, n .. ', alpha') end end
end
do local cv = require('image.cv') local c = solid:copy() c:resize(500, 610) for i = 1, 60 do local x, y, k = rnd(460), rnd(570), rnd(1 << 24) for v = y, y + 20 do for h = x, x + 25 do c:set_color(h, v, k) end end end
  local k, d = cv.features2d.orb({ max_features = 700 }):detect_and_compute(c) local a = #k for i, p in ipairs(k) do for _, v in ipairs { p.x, p.y, p.size, p.angle, p.response, p.octave } do a = (a * 31 + string.unpack('<I4', string.pack('<f', v))) % 1000000007 end end note('keypoints', a)
  a = 0 for i = 0, #k - 1 do for j = 0, 31 do a = (a * 31 + d:get(i, j)) % 1000000007 end end note('descriptors', a) end
-- the best place, however bad it is
local function best(im, t) local W, H = im:size() local w, h = t:size() local P, T, et = {}, {}, 0
  local function rgb(q, x, y) local c = q:get_color(x, y) return c >> 16 & 255, c >> 8 & 255, c & 255 end
  for y = 0, h - 1 do for x = 0, w - 1 do local r, g, b = rgb(t, x, y) T[y * w + x] = { r, g, b } et = et + r * r + g * g + b * b + 65025 end end for y = 0, H - 1 do for x = 0, W - 1 do P[y * W + x] = { rgb(im, x, y) } end end
  local bx, by, bp = 0, 0, -1e9 for y = 0, H - h do for x = 0, W - w do local d, e = 0, 0 for v = 0, h - 1 do for u = 0, w - 1 do local p, q = P[(y + v) * W + x + u], T[v * w + u] for i = 1, 3 do local z = p[i] - q[i] d = d + z * z e = e + p[i] * p[i] end e = e + 65025 end end
    local p = 100 * (1 - 2 * d / math.sqrt(et * e)) if p > bp + 1e-7 then bx, by, bp = x, y, p end end end return bx, by, bp end
local world = fill(48, 40, function(x, y) return ((x * 5 + rnd(40)) % 256) << 16 | ((y * 6 + rnd(40)) % 256) << 8 | rnd(90) end)
for k, rough in ipairs { 0, 12, 60, 130, 256 } do                             -- from the very same to nothing alike: with a good place and without one
  local X, Y = 3 + 5 * k, 20 - k local t = fill(9, 7, function(x, y) local c = world:get_color(X + x, Y + y) & 0xffffff if rough == 0 then return c end if rough == 256 then return rnd(1 << 24) end local v = 0 for i = 0, 16, 8 do v = v | math.min(255, (c >> i & 255) + rnd(rough)) << i end return v end)
  local x, y, p = world:cv_find_image(t) local a, b, q = best(world, t) eq(x .. ',' .. y, a .. ',' .. b, 'place ' .. rough) assert(math.abs(p - q) < 1e-5, ('confidence %s, expected %s'):format(p, q))
end
do local none, hole = image.new(60, 60), image.new(9, 9) local x, y, p = none:cv_find_image(hole) eq(x .. ',' .. y .. ',' .. p, '0,0,-100.0', 'transparent') x, y, p = world:cv_find_image(hole) eq(x .. ',' .. y .. ',' .. p, '0,0,-100.0', 'transparent in a picture') eq(none:find_image(hole, 90), -1, 'nothing is found') eq(#none:cv_find_image(hole, { find_all = true }), 0, 'no list') end
do local posix = require('posix') local file_ = 'speed2_child.txt' local pid = posix.fork() if pid == 0 then local c = solid:copy() c:resize(585, 700) local f = io.open(file_, 'w') f:write(sum(c)) f:close() posix._exit(0) end posix.wait(pid) local f = assert(io.open(file_)) local got = tonumber(f:read('a')) f:close() os.remove(file_) eq(got, out[1], 'in a child of fork') end
local want = '148339699 881868487 874180251 107610815 419899395 321838259 133703886 188325274 137030910 534036965 8330422 22611256 235650834 996750125 763961217 448058517'
eq(table.concat(out, ' '), want, 'sums')
