-- Sizes and numbers at the edge of what the C code takes (built with AddressSanitizer: nothing is read or written outside)
local cv = require('image.cv') local mat, nan, inf = cv.mat, 0 / 0, math.huge
-- the sum of the sides is larger than an int
local a, t = mat.zeros(1, 1 << 24), {} for i = 1, 257 do t[i] = a end
assert(not pcall(cv.hconcat, t)) assert(not pcall(cv['repeat'], a, 1, 257)) a = mat.zeros(1 << 24, 1) for i = 1, 257 do t[i] = a end assert(not pcall(cv.vconcat, t)) a, t = nil, nil collectgarbage()
t = {} for i = 1, 513 do t[i] = mat.zeros(2, 2) end assert(not pcall(cv.merge, t))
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
-- a transform of fewer than eight columns
for _, n in ipairs { 1, 2, 4, 8, 16 } do local a, b = mat.zeros(n, n), mat.zeros(n, n) for y = 0, n - 1 do for x = 0, n - 1 do local v = (x * 37 + y * 91 + x * x * y * 13) % 200 a:set(y, x, v) b:set((y + (n > 2 and 1 or 0)) % n, x, v) end end
  local p = cv.imgproc.phase_correlate(a, b) local half = n == 1 and 0.5 or 0 assert(math.abs(p.x - half) < 1e-9 and math.abs(p.y - (n > 2 and 1 or half)) < 1e-9, n) end      -- odd sizes: OpenCV 3.4.20 counts from the middle, n / 2
-- a picture without key points gives descriptors without rows: no input for what reads neighbours, and nothing to divide by
for _, kind in ipairs { 'orb', 'sift', 'akaze' } do local _, e = cv.features2d[kind]():detect_and_compute(mat.zeros(90, 90)) local r, c = e:shape() if type(r) == 'table' then r, c = r[1], r[2] end assert(r == 0, kind)
  assert(cv.core.count_non_zero(e) == 0 and cv.core.sum(e)[1] == 0)
  for _, f in ipairs { cv.blur, cv.resize, cv.flip, cv.median_blur, cv.imgproc.phase_correlate, cv.imgproc.match_template, cv.video.find_transform_ecc, cv.video.calc_optical_flow_farneback, cv.canny, cv.warp_affine } do pcall(f, e, e, 3, 3) pcall(f, e, 3, 3) pcall(f, e) end end
-- the mean of an area whose sum is larger than an int
local big = cv.to_image(cv.bitwise_not(mat.zeros(2500, 4000, 'uint8', 3))) if big and big.cv_resize then local one = big:cv_resize(1, 1) assert(one:get_color(0, 0) & 0xffffff == 0xffffff) end big = nil collectgarbage()
-- the built-in shell's expressions
os.setenv('MOC_NO_SHELL', '1')
local function grep(option, pattern, text) local p, t = os.tmpname(), os.tmpname() local f = io.open(p, 'w') f:write(pattern) f:close() f = io.open(t, 'w') f:write(text) f:close() local ok, _, code, out, err = os.run('grep ' .. option .. ' -f ' .. p .. ' ' .. t) os.remove(p) os.remove(t) return code, out, err end
local code, out = grep('-c', 'a\\\0b', 'a\0b\n') assert(code == 0 or code == 1)
code, out = grep('-cE', 'x' .. ('|a'):rep(60000), 'aaa\nb\n') assert(code == 0 and out == '1\n') code, out = grep('-oE', '(a|ab)(c|bcd|x)', 'abcd\n') assert(out == 'abcd\n')
for _, q in ipairs { { '-cE', 'a' .. ('*'):rep(150000) }, { '-cP', '(?:(?:(?:){30000}){30000}){30000}' }, { '-cE', '*{30000}{30000}{30000}' } } do local c, o, e = grep(q[1], q[2], 'aaa\nb\n') assert(c == 0 or (c == 2 and e:find('too big')), q[2]:sub(1, 9)) end
os.unsetenv = os.unsetenv or function(k) os.setenv(k, nil) end pcall(os.unsetenv, 'MOC_NO_SHELL')
-- a command that cannot be started leaves no descriptor open; a number beyond 32 bits is no process
local function open_files() local n = 0 for _ in require('lfs').dir('/proc/self/fd') do n = n + 1 end return n end
if require('lfs').attributes('/proc/self/fd') then local before = open_files() for i = 1, 30 do pcall(io.popen, 'echo a\0b') pcall(os.run, 'echo a\0b') pcall(os.run, { 'echo', 'a\0b' }) end collectgarbage() local after = open_files() assert(after <= before, before .. ' descriptors, then ' .. after) end
assert(not pcall(require('posix').kill, (1 << 32) - 2, 0))
-- jscore: JavaScript that calls Lua while Lua reads a value (a getter), an error that cannot be told, functions given to JavaScript, values of another context, tables that are in many places
local js_there, J = pcall(require, 'jscore') local made, c = pcall(function() return J.context() end)
if js_there and made then
  c:set('f', function() return 7 end)
  local t0 = os.time() assert(c:eval('({get x(){return f()}})'):to_object().x == 7) assert(c:eval('({toString(){return "t"+f()}})'):to_string() == 't7' and c:eval('({valueOf(){return f()}})'):to_number() == 7 and c:eval('({toJSON(){return f()}})'):to_json() == '7') assert(os.time() - t0 < 5)
  local v c:set('again', function() return v:to_object().x end) v = c:eval('({get x(){return again()}})') pcall(function() return v:to_object() end)
  c:set('bad', function() error(setmetatable({}, { __tostring = function() error('inner') end })) end)
  c:eval('setTimeout(function(){ try { bad() } catch (e) { globalThis.got = String(e) } }, 0)') assert(c:get('got'):to_string():find('inner')) c:eval('setTimeout(function(){ globalThis.later = 5 }, 0)') assert(c:get('later'):to_number() == 5)
  local kept = setmetatable({}, { __mode = 'v' }) for i = 1, 6000 do local big = { i } kept[i] = big c:set('g', function() return big end) if i % 2000 == 0 then c:eval('var a=[]; for (var i=0;i<200000;i++) a.push({i:i}); a=null; 1') end end
  c:set('g', function() end) collectgarbage() collectgarbage() local n = 0 for _ in pairs(kept) do n = n + 1 end assert(n < 5000, n .. ' functions kept')
  local other = J.context() local ok, e = pcall(c.set, c, 'o', { other:eval('({a:1})') }) assert(not ok and e:find('another context')) assert(c:set('o', other:eval('"text"')) and c:get('o'):to_string() == 'text')
  local t = {} for _ = 1, 40 do t = { t, t } end ok, e = pcall(c.set, c, 'x', t) assert(not ok and e:find('too many values'))
  assert(select(2, pcall(c.set_json, c, nil, '1')):find('string expected') and select(2, pcall(c.set_json, c, 'k', nil)):find('string expected'))
  -- many rounds of PBKDF2 (the answers are Python's), and files and pipes nobody closed: they go with the context. JavaScriptCore opens one pipe of its own once, at no fixed moment: + 2; a leak of the four rounds would be 12 or more
  assert(c:eval([[var C = require('crypto'); C.pbkdf2Sync('pass', 'salt', 150001, 70, 'sha512').toString('hex').slice(-20) + C.pbkdf2Sync('pass', 'salt', 210001, 40, 'sha256').toString('hex').slice(-20)]]):to_string() == '0b1d43dc863c025df33e0c1ea05a53374373677e')
  if open_files then local last for i = 1, 6 do local x = J.context() x:eval([[var fs = require('fs'); for (var i = 0; i < 5; i++) fs.openSync('kept' + i, 'w'); fs.closeSync(fs.openSync('kept0', 'r')); require('child_process').spawn('/bin/true', [])]]) x = nil collectgarbage() collectgarbage() if i == 2 then last = open_files() end end assert(open_files() <= last + 2, open_files() .. ' descriptors, then ' .. last) for i = 0, 4 do os.remove('kept' .. i) end end
end
-- drawing on matrices of more than 64 channels
for _, n in ipairs { 5, 64, 65, 512 } do local m = mat.zeros(20, 20, 'uint8c' .. n) local box = { { x = 2, y = 2 }, { x = 15, y = 3 }, { x = 9, y = 16 } }
  for _, f in ipairs { function() return cv.fill_poly(m, { box }, 7) end, function() return cv.polylines(m, { box }, true, 7, 2) end, function() return cv.line(m, 1, 1, 18, 18, 7, 1) end, function() return cv.circle(m, 9, 9, 5, 7, -1) end, function() return cv.rectangle(m, 1, 1, 8, 8, 7, -1) end, function() return cv.put_text(m, 'Ab', 2, 15, 0, 0.5, 7) end, function() return cv.flood_fill(m, 0, 19, 7) end, function() return cv.copy_make_border(m, 1, 1, 1, 1, cv.BORDER_CONSTANT, 7) end } do pcall(f) end end
-- roi and reshape: the matrix they came from goes first, by destroy or by the collector; views of views; nothing is kept
do local function rss() local f = io.open('/proc/self/statm') if not f then return 0 end local _, r = f:read('n', 'n') f:close() return r * 4096 end
  local m = mat.zeros(6, 8, 'uint8c3') m:set(3, 4, 77, 1) local r = m:roi(2, 1, 4, 4) local rr = r:roi(1, 1, 2, 3) local flat = m:reshape(1, 48, 3) assert(rr:get(1, 1, 1) == 77 and flat:get(0, 28, 1) == 77)
  m:destroy() assert(not pcall(m.get, m, 0, 0)) rr:set(0, 0, 9, 2) assert(r:get(1, 1, 2) == 9 and flat:get(0, 19, 2) == 9) r:destroy() r = nil collectgarbage() flat:set(0, 28, 5, 1) assert(rr:get(1, 1, 1) == 5) flat = nil collectgarbage() assert(rr:get(1, 1, 1) == 5 and rr:get(0, 0, 2) == 9)
  cv.circle(rr, 0, 0, 1, 200, -1) local low
  for i = 1, 400 do local a = mat.zeros(1000, 1000) local b, c = a:roi(1, 1, 900, 900), a:reshape(500, 2000) local d = b:roi(3, 3, 5, 5) if i % 3 == 0 then a:destroy() elseif i % 3 == 1 then b:destroy() c:destroy() end d:set(0, 0, i % 256) assert(d:get(0, 0) == i % 256) if i % 40 == 0 then a, b, c, d = nil, nil, nil, nil collectgarbage() low = low or rss() end end
  collectgarbage() if not os.getenv('ASAN_OPTIONS') then assert(rss() - low < 100e6, 'views are kept') end end
