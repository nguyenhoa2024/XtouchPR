-- Run inside the app on the phone (750 x 1334). Shows a page of its own for some seconds and looks at it: searches, scales, all four ways up, touches, text on its side. Prints "PASS name" or "FAIL name: reason".
-- All expected values were answered by the original on the same page (24 December 2026). Changes nothing, writes nothing. The pure functions are in tests/compat/observed_n4screen.lua.
local pass, fail = 0, 0
local function check(name, f) local ok, e = pcall(f) if ok then pass = pass + 1 print('PASS ' .. name) else fail = fail + 1 print('FAIL ' .. name .. ': ' .. tostring(e)) end end
local function eq(a, b, what) if a ~= b then error((what or 'value') .. ' ' .. tostring(a) .. ', expected ' .. tostring(b), 2) end end
local function join(...) local a = table.pack(...) for i = 1, a.n do a[i] = tostring(a[i]) end return table.concat(a, ' ', 1, a.n) end
local html = [[<html><head><meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no"></head><body style="margin:0;background:#f4f4f4;overflow:hidden"><canvas id=c width=750 height=1334 style="width:375px;height:667px;display:block"></canvas><script>
var g=document.getElementById('c').getContext('2d');g.fillStyle='#f4f4f4';g.fillRect(0,0,750,1334);var s=7;function r(n){s=(s*1103515245+12345)%2147483648;return Math.floor(s/65536)%n}
var P=['#ff0000','#00c000','#0000ff','#ffaa00','#123456','#808080'];for(var i=0;i<120;i++){g.fillStyle=P[r(6)];g.fillRect(20+r(680),60+r(640),6+r(30),6+r(30))}
g.fillStyle='#ff00ff';g.fillRect(400,730,1,1);g.fillRect(501,741,2,1);g.fillRect(0,720,3,3);g.fillRect(747,735,3,4);g.fillStyle='#ffffff';g.fillRect(0,760,750,574);g.fillStyle='#000';g.font='bold 44px Helvetica';g.fillText('Hello World 123',40,840);g.font='36px Helvetica';g.fillText('The quick brown fox jumps',40,910);g.fillText('45.67 USD total',40,970);g.fillStyle='#0060c0';g.fillText('Blue line of text',40,1040);
for(var y=0;y<100;y++)for(var x=0;x<100;x++){g.fillStyle='rgb('+(x*2)+','+(y*2)+','+((x*y)%256)+')';g.fillRect(500+x,1150+y,1,1)}
</script></body></html>]]
webview.show { html = html, x = 0, y = 0, width = 750, height = 1334, corner_radius = 0, alpha = 1 } sys.msleep(1300) if tostring(webview.eval('1+1')) ~= '2' then print('FAIL page') webview.destroy() return end
local shown = 0 while shown < 40 and not screen.is_colors({ { 10, 100, 0xf4f4f4 }, { 700, 1300, 0xffffff } }, 95) do sys.msleep(150) shown = shown + 1 end sys.msleep(300)
local W = { { 0xff0000 }, { 0xff0000, 90 }, { { { 0, 0, 0xff0000 }, { 3, 0, 0xff0000 }, { 0, 3, 0xff0000 } }, 90 }, { { { 0, 0, 0xff0000 }, { -4, 0, 0xff0000 }, { 0, -5, 0xff0000 } }, 90 }, { { { 0, 0, 0xff0000 }, { 3, 0, 0xff0000 }, { 0, 3, 0xff0000 } }, 90, 200, 200 }, { { { 0, 0, 0x123456 }, { 5, 0, 0x123456 } }, 90 } }
local WANT = {
  { '306 98', '306 98', '306 98', '310 103', '526 288', '540 82' },
  { '98 443', '98 443', '98 440', '102 443', '288 220', '82 209' },
  { '1235 306', '1235 306', '1232 306', '1235 311', '1232 306', '1246 540' },
  { '443 1235', '443 1235', '440 1232', '443 1235', '440 1232', '204 1251' },
}
for o = 0, 3 do screen.init(o) for i, a in ipairs(W) do check(('way %d, search %d'):format(o, i), function() eq(join(screen.find_color(table.unpack(a))), WANT[o + 1][i]) end) end end screen.init(0)
-- screen.set_scale: regions are scaled and cut, places come back in pixels; when turned, single points take the two scales the other way round
check('scale 2', function() screen.set_scale(2, 2) eq(join(screen.find_color(0xff0000)), '306 98') eq(join(screen.find_color(0xff0000, 100, 50, 50, 300, 300)), '306 100') eq(screen.get_color(156, 55), 0xff0000) end) screen.set_scale(1, 1)
check('scale 0.5', function() screen.set_scale(0.5, 0.5) eq(join(screen.image(50, 60, 111, 133):size()), '31 37') eq(join(screen.image(51, 61, 110, 132):size()), '31 37') end) screen.set_scale(1, 1)
check('scale, turned', function() screen.init(1) screen.set_scale(1.5, 0.75) eq(screen.get_color(110 / 0.75 // 1 + 1 | 0, 437 / 1.5 // 1 | 0), 0xff0000) eq(join(screen.image(100, 100, 200, 220):size()), '151 91') end) screen.set_scale(1, 1) screen.init(0)
check('dev size', function() for o = 0, 1 do screen.init(o) screen.set_dev_size(1334, 750) eq(join(screen.image(100, 100, 200, 220):size()), '57 215', 'way ' .. o) end end) screen.set_scale(1, 1) screen.init(0)
check('matcher', function() local m = screen.compile { { { 300, 300, 0xff0000 } }, { { 312, 110, 0xff0000 }, { 10, 100, 0xf4f4f4 } } } eq(m:match(), 2) eq(m:match(screen.image()), 2) end)
check('find_image', function() local T = screen.image(301, 95, 330, 117) eq(join(screen.find_image(T, 95, 296, 90, 346, 140)), '301 95') eq(join(screen.find_image(T, 95, 301, 95, 329, 116)), '-1 -1', 'one pixel short') eq(join(screen.image():find_image(T, 95, 301, 95, 329, 116)), '-1 -1', 'picture, one pixel short (1.3.8-20261225 on 27 Dec 2026)') eq(screen.find_image(T, 101), -1) screen.set_scale(2, 2) local x, y = screen.find_image(T, 95, 148, 45, 173, 70) screen.set_scale(1, 1) eq(join(x, y), '301 95', 'scaled region') end)
-- text: upright, and on its side with a width below 0, as the original counts from the first to the third corner
check('text', function() local t, r = screen.ocr_text(20, 780, 740, 1060, 'en-US') eq(t, 'Hello World 123\tThe quick brown fox jumps\t45.67 USD total\tBlue line of text') eq(join(r[1].x, r[1].y, r[1].w, r[1].h), '40 805 328 37') end)
check('text on its side', function() screen.init(1) local _, r = screen.ocr_text(780, 9, 1060, 729, 'en-US') screen.init(0) local below = 0 for _, v in ipairs(r) do if v.w < 0 or v.h < 0 then below = below + 1 end end assert(below > 0, 'no box with a side below 0') end)
check('text, scaled', function() screen.set_scale(2, 3) local t, r = screen.ocr_text(20, 270, 320, 285, 'eng') screen.set_scale(1, 1) eq(t, 'Hello World 123\n\n') eq(join(r[1].x, r[1].y), '43 810') end)
-- touches on the page: where they arrive on the panel (one pixel of rounding)
check('touches', function()
  local function first(o, sx, sy, f) screen.init(o) if f then screen.set_dev_size(sx, sy) else screen.set_scale(sx, sy) end hid_start_record(1) sys.msleep(60) touch.tap(100, 60) sys.msleep(120) local x, y = hid_stop_record():match('touch%.on,%d+,([%d.]+),([%d.]+)') screen.set_scale(1, 1) screen.init(0) return tonumber(x), tonumber(y) end
  for i, c in ipairs { { 149, 44, 0, 1.5, 0.75 }, { 658, 74, 1, 1.5, 0.75 }, { 89, 1257, 2, 1.5, 0.75 }, { 598, 1287, 3, 1.5, 0.75 }, { 74, 79, 0, 1000, 1000, true }, { 703, 132, 1, 1000, 1000, true } } do local x, y = first(table.unpack(c, 3, 6)) assert(x and math.abs(x - c[1]) <= 1.01 and math.abs(y - c[2]) <= 1.01, i .. ': ' .. join(x, y)) end
end)
webview.destroy() print(('%d passed, %d failed'):format(pass, fail))
