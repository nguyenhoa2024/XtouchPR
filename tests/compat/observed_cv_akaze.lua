-- image.cv features2d.akaze. Sources, kept apart:
--  (A) what the original 1.3.8-20261225 answered (iPhone without jailbreak, 2026-12-26): the object and its messages (the same for all five detectors), the option names it reads
--      (threshold, octaves, octave_layers; one name for each script, number values), the numbers of whole calls;
--  (B) OpenCV 3.4.20 itself (the library the original links), built on the PC with clang, four numbers at a time and fused multiply-add as NEON on arm64: the same pictures give these
--      keypoints and descriptors. Lines marked "phone" were also printed by the original, digit for digit (the long strings) or by the same hashes.
local cv = require('image.cv')
local f = cv.features2d
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, fn, ...) local ok, e = pcall(fn, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function kps(k) local r = { #k } for i = 1, #k do local p = k[i] r[#r + 1] = ('%.9g,%.9g,%.9g,%.9g,%.9g,%s,%s'):format(p.x, p.y, p.size, p.angle, p.response, tostring(p.octave), tostring(p.class_id)) end return table.concat(r, ' ') end
local function hex(m) local w, h = m:size() local o = { tostring(m) } for y = 0, h - 1 do local r = {} for x = 0, w - 1 do local q = m:get(y, x) r[#r + 1] = math.type(q) == 'integer' and ('%02x'):format(q) or ('%.9g '):format(q) end o[#o + 1] = table.concat(r) end return table.concat(o, '\n') end
local function hash(s) local h = 0 for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end return h end
-- the pictures of observed_cv_feat2.lua
local function big(w, h) local i = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do local v = 0x404040
  if x >= 20 and x < 60 and y >= 20 and y < 50 then v = 0xf0f0f0 end
  if x >= 80 and x < 130 and y >= 60 and y < 100 then v = 0x2040c0 end
  if (x - 40) * (x - 40) + (y - 85) * (y - 85) <= 196 then v = 0x000000 end
  if x >= 90 and x < 100 and y >= 15 and y < 45 then v = 0xffff00 end
  if x >= 110 and x < 150 and y >= 20 and y < 40 and (x // 5 + y // 5) % 2 == 0 then v = 0xffffff end
  i:set_color(x, y, v) end end return i end
local function tex(w, h, seed)
  local s = seed local function rnd(n) s = (s * 1103515245 + 12345) % 2147483648 return (s >> 8) % n end
  local m = cv.mat.zeros(h, w, 'uint8') local px = {}
  for y = 0, h - 1 do for x = 0, w - 1 do px[y * w + x] = (x * 2 + y) % 256 // 4 + 40 end end
  for i = 1, 40 do local x0, y0, a, b, v = rnd(w), rnd(h), 5 + rnd(40), 5 + rnd(40), rnd(256)
    if i % 3 == 0 then for y = math.max(0, y0 - a), math.min(h - 1, y0 + a) do for x = math.max(0, x0 - a), math.min(w - 1, x0 + a) do if (x - x0) ^ 2 + (y - y0) ^ 2 <= a * a then px[y * w + x] = v end end end
    else for y = y0, math.min(h - 1, y0 + b) do for x = x0, math.min(w - 1, x0 + a) do px[y * w + x] = v end end end end
  for y = 0, h - 1 do for x = 0, w - 1 do local v = px[y * w + x] + rnd(9) - 4 m:set(y, x, v < 0 and 0 or v > 255 and 255 or v) end end
  return m
end
local im = big(160, 120) local g = cv.cvt_color(cv.from_image(im), 'BGR2GRAY')

-- ---------- (A) the object ----------
local o = f.akaze() local mt = getmetatable(o) eq(type(o), 'userdata') eq(mt.__name, 'cv.vision.feature') eq(mt, getmetatable(f.orb())) eq(cv.akaze, nil)
err("bad argument #1 to '?' (table expected, got number)", f.akaze, 1) err("bad argument #1 to '?' (table expected, got string)", f.akaze, 'x') err("bad argument #1 to '?' (table expected, got boolean)", f.akaze, true)
eq(type(f.akaze(nil)), 'userdata') eq(type(f.akaze({}, 5)), 'userdata')
err("bad argument #2 to '?' (expected image_object or cv.mat)", o.detect, o) err("bad argument #3 to '?' (expected image_object or cv.mat)", o.detect, o, g, 5)
err("bad argument #3 to '?' (table expected, got no value)", o.compute, o, g) err("bad argument #-1 to '?' (keypoint)", o.compute, o, g, { {} })
eq(select('#', o:detect(g)), 1) eq(select('#', o:compute(g, {})), 2) eq(select('#', o:detect_and_compute(g)), 2)
-- names that are not read: the result stays the default one (phone: descriptor_size = 64, descriptor_type = 3, diffusivity = 0, descriptor_channels = 4, descriptor_bits, descriptor_kind, descriptor, max_features)
local P = 'OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/'
local function one(t, opt, mask) local k, d = f.akaze(opt):detect_and_compute(t, mask) return #k .. ' ' .. tostring(d) .. ' ' .. hash(kps(k)) .. ' ' .. hash(hex(d)) end
local t4 = tex(160, 120, 4) local DEFAULT = '9 cv.mat(61x9x1 uint8) 851033530 853450716'
eq(one(t4), DEFAULT)                                                                                                        -- phone
for _, opt in ipairs { { descriptor_size = 64 }, { descriptor_type = 3 }, { diffusivity = 0 }, { descriptor_channels = 4 }, { descriptor_bits = 64 }, { descriptor_kind = 3 }, { descriptor = 3 }, { max_features = 3 }, { diffusivity = {} } } do eq(one(t4, opt), DEFAULT) end
-- names that are read (phone, each with the same four numbers as here)
eq(one(t4, { threshold = 0.01 }), '1 cv.mat(61x1x1 uint8) 1072878247 1604044600') eq(one(t4, { octave_layers = 1 }), '8 cv.mat(61x8x1 uint8) 2014796644 1347133108')
eq(one(t4, { octave_layers = 20 }), '44 cv.mat(61x44x1 uint8) 1659470726 887337242')              -- cycles of one diffusion step
do local t = tex(240, 180, 4) eq(one(t), '66 cv.mat(61x66x1 uint8) 668434984 2079595583') eq(one(t, { octaves = 1 }), '65 cv.mat(61x65x1 uint8) 598585375 1888658071') end
eq(one(tex(203, 151, 9)), '68 cv.mat(61x68x1 uint8) 620446751 84288892')                         -- odd sizes: the halved pictures are not exact halves
-- not asked on the original (junk values are not passed to its constructors): the values are checked as orb's
for _, k in ipairs { 'threshold', 'octaves', 'octave_layers' } do err("bad argument #-1 to '?' (number expected, got table)", f.akaze, { [k] = {} }) end
err("bad argument #-1 to '?' (number has no integer representation)", f.akaze, { octaves = 1.5 })
-- no keypoints: {} and a matrix that keeps its 61 columns (phone; orb gives cv.mat(0x0x1 uint8))
do local k, d = o:detect_and_compute(cv.mat.zeros(90, 100, 'uint8')) eq(#k, 0) eq(tostring(d), 'cv.mat(61x0x1 uint8)') local k2, d2 = o:compute(g, {}) eq(#k2, 0) eq(tostring(d2), 'cv.mat(61x0x1 uint8)') end
-- compute: the keypoints detect gave -> the descriptors of detect_and_compute (phone); a keypoint with x and y only has class_id -1, which the library refuses (phone, this sentence)
do local k = o:detect(t4) local k2, d = o:compute(t4, k) eq(#k2 .. ' ' .. tostring(d) .. ' ' .. hash(kps(k2)) .. ' ' .. hash(hex(d)), DEFAULT) end
err(P .. "features2d/src/kaze/AKAZEFeatures.cpp:1192: error: (-215:Assertion failed) 0 <= kpts[i].class_id && kpts[i].class_id < static_cast<int>(evolution_.size()) in function 'Compute_Descriptors'\n", o.compute, o, t4, { { x = 80, y = 60 } })

-- ---------- (B) the numbers ----------
local k, d = o:detect_and_compute(g)
eq(kps(k), '13 111.712883,32.0346069,4.80000019,311.851044,0.0239235125,0,0 117.016815,31.9831886,4.80000019,290.931519,0.0131908013,0,0 122,32.0354424,4.80000019,288.396362,0.0135075534,0,0 '
  .. '127,31.98312,4.80000019,250.370331,0.0132697383,0,0 111.680138,37.3198662,4.80000019,318.145874,0.00329760998,0,0 116.965393,37.2871208,4.80000019,318.432007,0.0239235219,0,0 '
  .. '122,37.3472557,4.80000019,270.547943,0.00297563476,0,0 127,37.2891808,4.80000019,293.622803,0.0237111803,0,0 122,39.9888191,4.80000019,287.143616,0.0028012055,0,0 '
  .. '92.5251923,41.6715393,4.80000019,351.923309,0.00940547418,0,0 96.4748001,41.6715393,4.80000019,193.60582,0.0094054807,0,0 55.5520325,45.5520325,5.70819378,190.90831,0.0155190406,0,1 '
  .. '44.839283,75.1109695,5.70819378,292.839203,0.00105130277,0,1')                                                                                                             -- phone, digit for digit
eq(hex(d), table.concat({ 'cv.mat(61x13x1 uint8)',
  '07ecfd478033c13fa0040b9f8b32f48f7d67ff0f1000f0ff61424060983fe0ff1f003009df980412362612fe08fcff9f293365539730c2fed7017af603',
  '03e0dd0500f203c0a2000198cf73eedfff7f00000000f03863c6c060b8ff0002800ed0055d0080fb0704007e10f0e3df881ff1110f30ffffffc3f9ff0f',
  '01e88f0400f6030082f8018bdff1eedf1366000800000088e3c6416078ff0000e066d004cd6080bd0100fc0f00b8c3feb01ff6610f7bfeffffff7bff0f',
  '60ed030040feb7749ffecdc3f3ffff4f0000000000010840a0c5e7a3fdff3c501d5487eaec7ef7ddbbabfff56e0fa01fe887fffdcffffffff7f3ff6f07',
  '07bcfc270833e037e004c9ffcf32f083fd73ff84000cf0ff330200308c01f0ff1f00308ddf18400035360a7788f7ffffcfbb3113030000c6c420be7700',
  '25adfc0700b32000d1dcc883c430f7c3ff7fc7000008708c31220030fe09708a190050cccd0c80993133ff6f80fe538e809972210780ffefc9f5b87f00',
  '00ec0f0400300144c3d8818dc371eebf016000080000000001020000f8ff808af162548cc50880982132dff7887f001c0007f0000f78ffffffe37bff0f',
  '41fd0c04803b2026d3fc488fc771ffc7110000800008608821020078ff13200c5967eecccefc7f102132dfe70cff217e8807b110fbffefdfc76379ff20',
  '013c0c0000110042d3dc808fc130fec7190004c8000c6080010200008e0100c2c177fc8ee508801c393afe0700ff1bf6800530010398e3c3c2e279ff21',
  'e1ff0100c0ff7c12c9fea0c1e3f9ff070000000000804ce4f12323ffff8f3fc80eb2437674efffff11fcef13f001d01bf486dee8edffffff5bbd015118',
  '08ec974872e20784ae170f0c8741ec7f220600b0713f8f18e2c6c561f8ff000881cef8fd9d2784fb206410fe0780d1fcbc8fc6404c73efff13cf63fc3f',
  '400d94481230212492944b1f0e01f87722828810111b81082346440088bb60181946d4cccd6de6b92122baef8cbe23f0080c80008040a2ffcf0379ff3e',
  'a116260086003898fc67fe04000099fcdf200360006f70830000181c03007f660e81b9ffb31f3960feffe7b87fc101200000000000c411232212e50c3e' }, '\n'))                                                                                                            -- phone, every byte
eq(math.type(k[1].octave), 'integer') eq(math.type(k[1].class_id), 'integer') eq(math.type(k[1].x), 'float') eq(k[13].class_id, 1)
eq(kps(o:detect(im)), kps(k)) eq(kps(o:detect(cv.from_image(im))), kps(k)) eq(kps(o:detect(g)), kps(k))
-- compared with the library on the PC only: options together, a mask, keypoints moved and given back in another order, a picture that is halved exactly but not a multiple of 8 wide
eq(one(tex(201, 151, 9), { threshold = 0.0003, octaves = 2, octave_layers = 3 }), '51 cv.mat(61x51x1 uint8) 257412995 1704631311') eq(one(tex(167, 94, 21), { octave_layers = 7 }), '6 cv.mat(61x6x1 uint8) 851924017 1247455671')
eq(one(tex(334, 246, 5)), '132 cv.mat(61x132x1 uint8) 1331681493 500899644') eq(one(t4, { threshold = '0.01' }), '1 cv.mat(61x1x1 uint8) 1072878247 1604044600')
do local t = tex(203, 151, 9) local mask = cv.mat.zeros(151, 203, 'uint8') for y = 30, 119 do for x = 40, 169 do mask:set(y, x, 255) end end
  eq(one(t, nil, mask), '61 cv.mat(61x61x1 uint8) 464723694 1403561657') local kd = f.akaze():detect(t, mask) eq(#kd .. ' ' .. hash(kps(kd)), '61 464723694')
  local kk = o:detect(t) local r = {} for i = #kk, 1, -1 do local p = kk[i] p.x = p.x + 3.25 p.y = p.y - 3.25 r[#r + 1] = p end
  local k2, d2 = o:compute(t, r) eq(#k2 .. ' ' .. tostring(d2) .. ' ' .. hash(kps(k2)) .. ' ' .. hash(hex(d2)), '68 cv.mat(61x68x1 uint8) 823358651 1991706691') end
-- the library's sentences
err(P .. "features2d/src/kaze/AKAZEFeatures.cpp:436: error: (-215:Assertion failed) evolution.size() > 0 in function 'create_nonlinear_scale_space'\n", f.akaze { octaves = 0 }.detect_and_compute, f.akaze { octaves = 0 }, g)
err(P .. "features2d/src/kaze/AKAZEFeatures.cpp:436: error: (-215:Assertion failed) evolution.size() > 0 in function 'create_nonlinear_scale_space'\n", f.akaze { octave_layers = -2 }.detect, f.akaze { octave_layers = -2 }, g)
err(P .. "core/src/matrix.cpp:250: error: (-215:Assertion failed) s >= 0 in function 'setSize'\n", o.detect, o, cv.mat.zeros(1, 200, 'uint8'))
do local k1 = f.akaze { octaves = 1, octave_layers = 1 }:detect(cv.mat.zeros(1, 200, 'uint8')) eq(#k1, 0) eq(#o:detect(cv.mat.zeros(200, 2, 'uint8')), 0) end
eq(select('#', o:release()), 0) err("bad argument #1 to '?' (object has been released)", o.detect, o, g)
-- the names asked of the options table (the original, one call with a table that notes them: octaves, octave_layers, threshold in that order; here the same three, the order is not kept)
do local seen = {} f.akaze(setmetatable({}, { __index = function(_, k) seen[#seen + 1] = k end })) table.sort(seen) eq(table.concat(seen, ' '), 'octave_layers octaves threshold') end
print('observed_cv_akaze ok')
