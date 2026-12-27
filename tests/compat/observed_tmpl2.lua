-- image:cv_detect_templates with detector = 2 (SURF) and the distances of bf_matcher, as the original (1.3.8-20261225) answered on 2026-12-26; then sums over what the detectors and image:resize give, taken
-- before their loops were written with vectors: the numbers must stay the same. The sums over keypoints are those of a PC: a phone rounds the last digits its own way (there the original's keypoints and ours are the same bytes, 27 Dec 2026).
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n or '?', tostring(a), tostring(b)), 2) end end
do
  local W, H = 480, 360 local im = image.new(W, H) local s = 7 local function rnd(n) s = (s * 1103515245 + 12345) % 2147483648 return (s // 65536) % n end
  for i = 1, 200 do local x, y, w, h, c = rnd(W - 30), rnd(H - 30), 6 + rnd(24), 6 + rnd(24), rnd(256) * 65536 + rnd(256) * 256 + rnd(256) for yy = y, y + h do for xx = x, x + w do im:set_color(xx, yy, c) end end end
  local t = im:copy() local ok, c = pcall(t.crop, t, 120, 100, 319, 259) local tpl = type(c) == 'userdata' and c or t
  local function turn(deg, k, sh) local o = image.new(W, H) local a = deg * math.pi / 180 local ca, sa = math.cos(a) / k, math.sin(a) / k for y = 0, H - 1 do for x = 0, W - 1 do local dx, dy = x - W / 2, y - H / 2 local u, v = math.floor(ca * dx + sa * dy + (sh or 0) * dy + W / 2 + 0.5), math.floor(-sa * dx + ca * dy + H / 2 + 0.5) if u >= 0 and v >= 0 and u < W and v < H then o:set_color(x, y, im:get_color(u, v) & 0xffffff) end end end return o end
  local s2 = 99 local function r2(n) s2 = (s2 * 1103515245 + 12345) % 2147483648 return (s2 // 65536) % n end
  local other = image.new(W, H) for i = 1, 200 do local x, y, w, h, c = r2(W - 30), r2(H - 30), 6 + r2(24), 6 + r2(24), r2(256) * 65536 + r2(256) * 256 + r2(256) for yy = y, y + h do for xx = x, x + w do other:set_color(xx, yy, c) end end end
  for i, q in ipairs {
    { im, 50, 95.934959349593498, 0, '120,100 320,100 320,260 120,260' },
    { im, false, 88.617886178861795, 0, '120,100 320,100 320,260 120,260' },
    { im, 1, 99.1869918699187, 0, '120,100 320,100 320,260 120,260' },
    { turn(20, 1.1), 60, 56.910569105691053, 20.353840001727303, '146,51 351,127 292,291 84,217' },
    { tpl, 0, 100, 2.9999073676589011e-14, '0,0 200,0 200,160 0,160' },
    { turn(120, 0.8, 0.1), 40, 78.048780487804876, 119.75186548245406, '340,133 267,261 150,202 228,72' },
    { other, 30, 68.292682926829272, 111.15367647212733, '290,312 283,330 317,303 197,157' },
    { other, 70, 8.9430894308943092, -171.8270959574669, '104,310 -352,244 115,288 168,271' },
    { turn(180, 1), false, 70.731707317073173, -179.99911695629228, '360,259 160,259 160,99 359,100' },
    { turn(75, 1.6, 0.3), 20, 96.747967479674799, 77.468370078331745, '338,26 386,240 141,281 73,72' },
  } do
    local r = q[1]:cv_detect_templates { image.new(50, 50), tpl, detector = 2, score_thresh = q[2] or nil } eq(#r, 1, i) local e, t = r[1], {} for k = 1, 4 do t[k] = e[k].x .. ',' .. e[k].y end
    eq(e.index, 2, i) eq(math.abs(e.confidence - q[3]) < 1e-9, true, i) eq(math.abs(e.angle - q[4]) < 1e-5, true, i) eq(table.concat(t, ' '), q[5], i)
  end
  eq(#image.new(300, 200):cv_detect_templates { tpl, detector = 2, score_thresh = 50 }, 0, 'plain')
end
do
  local cv = require('image.cv') local s local function rnd() s = (s * 1103515245 + 12345) % 2147483648 return (s // 256) / 8388608 * 3 + 0.1 end
  local function M(r, c) local t = {} for i = 1, r * c do t[i] = rnd() end return cv.mat.from_table(r, c, 'float32', t) end
  for _, v in ipairs {
    { 'l2', 7, '3:1.79551458 6:1.93687689 1:2.63744712 4:3.01419115 5:3.69547391 2:3.98588276' },
    { 'l2', 27, '6:5.16341829 4:5.57580328 1:6.2063756 5:6.29738426 3:6.92057037 2:6.99479818' },
    { 'l2', 64, '2:8.57268143 4:8.72794247 5:9.20550156 3:10.6986113 6:10.7036963 1:10.9839201' },
    { 'l2', 128, '1:11.9144697 2:13.0917311 3:13.8318071 6:14.272975 5:14.3305645 4:15.0154285' },
    { 'l1', 27, '6:21.2482853 4:22.9936104 5:26.0919743 1:26.9852581 3:30.1829128 2:31.8112278' },
    { 'l1', 64, '2:53.7332611 4:59.0063171 5:61.2483139 6:69.3831711 3:69.6424866 1:74.3576813' },
  } do
    s = 5 local q, t = M(1, v[2]), M(6, v[2]) local z = {} for k, m in ipairs(cv.features2d.bf_matcher(v[1]):knn_match(q, t, 6)[1]) do z[k] = m.train_idx .. ':' .. ('%.9g'):format(m.distance) end eq(table.concat(z, ' '), v[3], v[1] .. ' ' .. v[2])
  end
end
do
  local cv = require('image.cv') local s = 11 local function rnd(n) s = (s * 1103515245 + 12345) % 2147483648 return (s // 65536) % n end
  local function pic(W, H, kind) local im = image.new(W, H) if kind == 1 then for y = 0, H - 1 do for x = 0, W - 1 do im:set_color(x, y, rnd(256) * 65793) end end return im end
    for i = 1, W * H // 800 + 3 do local w, h = 2 + rnd(24), 2 + rnd(24) local x, y, c = rnd(math.max(1, W - w)), rnd(math.max(1, H - h)), rnd(256) * 65536 + rnd(256) * 256 + rnd(256) for yy = y, math.min(H - 1, y + h) do for xx = x, math.min(W - 1, x + w) do im:set_color(xx, yy, c + (kind == 2 and rnd(6) or 0)) end end end return im end
  local function fold(k, d) local a = #k local function add(b) for i = 1, #b do a = (a * 31 + b:byte(i)) % 1000000007 end end for _, p in ipairs(k) do add(string.pack('<ddddddd', p.x, p.y, p.size, p.angle, p.response, p.octave, p.class_id)) end
    if d and #k > 0 then local t = d:to_table() local function walk(v) if type(v) == 'table' then for _, x in ipairs(v) do walk(x) end else add(string.pack('<d', v)) end end walk(t) end return #k .. ':' .. a end
  local F = { orb = cv.features2d.orb { max_features = 5000 }, orb2 = cv.features2d.orb { max_features = 200, fast_threshold = 0 }, orb3 = cv.features2d.orb { scale_factor = 1.7, levels = 3, fast_threshold = 60 }, sift = cv.features2d.sift(), sift5 = cv.features2d.sift { octave_layers = 5, sigma = 1.1, contrast_threshold = 0.01 }, sift0 = cv.features2d.sift { contrast_threshold = 0, sigma = 0.9 }, surf = cv.xfeatures2d.surf(), surfx = cv.xfeatures2d.surf { extended = true, octave_layers = 5, hessian_threshold = 10 }, surfu = cv.xfeatures2d.surf { upright = true }, brisk = cv.features2d.brisk() }
  local names = {} for k in pairs(F) do names[#names + 1] = k end table.sort(names)
  local want = { { brisk = '345:513379148', orb = '135:413844480', orb2 = '113:659989738', orb3 = '13:256977016', sift = '92:6768910', sift0 = '649:209483282', sift5 = '315:642149464', surf = '126:529971233', surfu = '126:137053751', surfx = '159:32376570' }, { brisk = '255:144962686', orb = '170:17060334', orb2 = '122:606339744', orb3 = '19:208260095', sift = '63:619595122', sift0 = '616:457128978', sift5 = '256:151823921', surf = '119:58854796', surfu = '119:704915456', surfx = '145:314843006' } }
  for i, z in ipairs { { 200, 160, 3 }, { 201, 163, 2 } } do local m = cv.from_image(pic(z[1], z[2], z[3])) for n, f in pairs(F) do eq(fold(f:detect_and_compute(m)), want[i][n], n .. ' ' .. i) end end
end
do
  local s = 7 local function rnd(n) s = (s * 1103515245 + 12345) % 2147483648 return (s // 65536) % n end
  local function sum(v) local d = v:png_data() local w, h = v:size() local a = 0 for y = 0, h - 1 do for x = 0, w - 1 do a = (a * 31 + v:get_color(x, y)) % 1000000007 end end return a end
  local pics = {} for i, z in ipairs { { 97, 61 }, { 64, 64 }, { 5, 3 }, { 1, 9 }, { 13, 1 }, { 150, 40 } } do local im = image.new(z[1], z[2]) for y = 0, z[2] - 1 do for x = 0, z[1] - 1 do im:set_color(x, y, i % 2 == 0 and (0xff000000 | rnd(4) // 3 * 0xffffff) or 0xff000000 | rnd(256) << 16 | rnd(256) << 8 | rnd(256)) end end pics[i] = im end
  local soft = image.new(40, 30) for y = 0, 29 do for x = 0, 39 do soft:set_color(x, y, rnd(256) << 24 | rnd(256) << 16 | rnd(256) << 8 | rnd(256)) end end pics[#pics + 1] = soft
  local want = {
    '767885388 399311581 185535898 681405441 711313868 934909482 363710104 899873307 818010032 229847136 273506871 171401828 954260857 414390359 8290432 8355967 730237729 500132978 684452292 513780828',
    '325405005 400333918 789258186 884772057 774524564 53281054 692431707 248555068 153295270 320513919 987646191 952743673 298037532 507955803 4342338 4210752 829033748 736000457 260358609 740344337',
    '678725125 625174623 461188247 682109681 114852573 363836877 927132942 787509516 233116321 231245825 379590900 342902653 636234164 813952763 9009024 8943744 319649785 451620242 770213555 374154321',
    '626905620 732607193 478233996 478233996 690604231 181182542 6273422 96425441 777238422 729843062 49873374 790744130 944652134 555352411 8158332 7434609 430390670 961502710 772210533 19023641',
    '747005779 747005779 195773649 81736634 667897052 929575823 94925935 949233604 555827009 337924643 113899847 289953172 487592081 58882336 6453109 6650224 512116893 163884502 631979987 855703790',
    '504580712 336768931 778778238 824078266 378150835 327474004 210740478 797398417 963364150 754749999 180707397 561231669 624505178 531561834 4144959 4276545 169054714 816093228 679482019 964417960',
    '272194599 620551598 734237545 398143886 210513909 656678057 783072023 180344569 17156201 299213310 79074360 494675837 496476208 127889943 8486272 8552066 277878263 62404258 261032511 763914288',
  }
  for i, im in ipairs(pics) do local w, h = im:size() local o = {} for _, z in ipairs { { w, 7 }, { 11, h }, { 30, 30 }, { w * 3, h * 2 }, { math.max(1, w // 2), math.max(1, h // 2) }, { 200, 5 }, { 3, 170 }, { 1, 1 }, { w + 1, h + 1 }, { 211, 97 } } do local c = im:copy() c:resize(z[1], z[2]) o[#o + 1] = sum(c) c = im:copy() c:cv_resize(z[1], z[2]) o[#o + 1] = sum(c) end eq(table.concat(o, ' '), want[i], 'resize ' .. i) end
end
