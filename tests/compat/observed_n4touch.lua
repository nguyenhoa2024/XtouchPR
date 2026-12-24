-- Touches, keys and the TouchSprite names that send them, as recorded on the original (1.3.8, iPhone, iOS 15.8) on 24 Dec 2026 with hid_start_record(1) around each call, in the original and in ours.
-- The recorder of the original reads one pixel less than was asked for, because the event keeps places as fractions of the screen; the places below are what it wrote, plus one.
local function eq(a, b, n) if a ~= b then error((n and n .. ':\n' or '') .. 'got  ' .. tostring(a) .. '\nwant ' .. tostring(b), 2) end end
local function rec(f, ...) assert(hid_start_record(1)) local ok, e = pcall(f, ...) local s = hid_stop_record() if not ok then error(e, 2) end return (s:gsub('RA%(%d+,', ''):gsub('touch%.', ''):gsub('%)\n', ' ')) end
local function sent(f, ...) return (rec(f, ...):gsub('(%d+),(%-?%d+),(%-?%d+),[%-%d.]+,[%-%d.]+', '%1,%2,%3'):gsub(' $', '')) end      -- function, finger, place

-- ---------- the way of an object: steps lie beside the straight line ----------
for dx, dy, len, places in ([[
-100 0 10: 299,499 288,500 278,500 268,500 258,500 248,500 238,500 228,500 218,500 208,500 198,500 199,499
0 100 10: 299,499 299,509 299,519 299,529 299,539 299,549 299,559 299,569 299,579 299,589 299,599 299,599
80 60 10: 299,499 307,504 315,510 323,516 331,522 339,528 347,534 355,540 363,546 371,552 379,558 379,559
80 -60 10: 299,499 307,492 315,486 323,480 331,474 339,468 347,462 355,456 363,450 371,444 379,438 379,439
-80 -60 10: 299,499 290,493 282,487 274,481 266,475 258,469 250,463 242,457 234,451 226,445 218,439 219,439
-100 173 7.3: 299,499 294,505 291,512 287,518 283,524 280,531 276,537 272,543 269,550 265,556 261,562 258,569 254,575 251,581 247,587 243,594 240,600 236,606 232,613 229,619 225,625 221,632 218,638 214,644 210,651 207,657 203,663 199,670 196,676 199,672
200 13 11.7: 299,499 311,498 323,499 335,500 346,501 358,501 370,502 381,503 393,504 405,504 416,505 428,506 440,507 451,507 463,508 475,509 486,510 498,510 510,511 499,512
13 -200 11.7: 299,499 299,487 300,475 301,463 302,452 302,440 303,428 304,417 305,405 305,393 306,382 307,370 308,358 308,347 309,335 310,323 311,312 311,300 312,288 312,299
6 8 1: 299,499 300,499 300,500 301,500 302,501 302,502 303,503 303,504 304,504 305,505 305,506 305,507
50 0 2.5: 299,499 302,498 305,498 307,498 310,498 312,498 315,498 317,498 320,498 322,498 325,498 327,498 330,498 332,498 335,498 337,498 340,498 342,498 345,498 347,498 350,498 349,499
]]):gmatch('(%-?%d+) (%-?%d+) ([%d.]+): ([^\n]+)') do
  local want = {} for x, y in places:gmatch('(%d+),(%d+)') do want[#want + 1] = ('move,1,%d,%d'):format(x + 1, y + 1) end
  eq(sent(function() touch.on(300, 500):step_len(tonumber(len)):step_delay(0):move(300 + dx, 500 + dy):off() end), 'on,1,300,500 ' .. table.concat(want, ' ') .. (' off,1,%d,%d'):format(300 + dx, 500 + dy), dx .. ' ' .. dy .. ' ' .. len)
end

-- ---------- error words, as a line of a script sees them ----------
for call, words in ([=[
touch.on() => s:1: bad argument #1(x) to field 'on' (number expected, got no value)
touch.on("x") => s:1: bad argument #2(y) to field 'on' (number expected, got no value)
touch.on(1) => s:1: bad argument #2(y) to field 'on' (number expected, got no value)
touch.old_down("x") => s:1: bad argument #2(y) to field 'old_down' (number expected, got no value)
touch.old_down() => s:1: bad argument #1(x) to field 'old_down' (number expected, got no value)
touch.old_down(1) => s:1: bad argument #2(y) to field 'old_down' (number expected, got no value)
touch.old_down("x", 1) => s:1: bad argument #1(x) to field 'old_down' (number expected, got string)
touch.old_down("x", 1, 2) => s:1: bad argument #1(id) to field 'old_down' (number expected, got string)
touch.old_down(1, "x", 2) => s:1: bad argument #2(x) to field 'old_down' (number expected, got string)
touch.old_move("x") => s:1: bad argument #2(y) to field 'old_move' (number expected, got no value)
touch.old_move(1) => s:1: bad argument #2(y) to field 'old_move' (number expected, got no value)
touch.old_up("x") => s:1: bad argument #1(id) to field 'old_up' (number expected, got string)
touch.old_up(1, "x") => s:1: bad argument #2(y) to field 'old_up' (number expected, got string)
touch.old_up(1, 2, "x") => s:1: bad argument #3(y) to field 'old_up' (number expected, got string)
touch.off("x") => s:1: bad argument #1(id) to field 'off' (number expected, got string)
touch.off(1, "x") => s:1: bad argument #2(y) to field 'off' (number expected, got string)
touch.off(1, 2, "x") => s:1: bad argument #3(y) to field 'off' (number expected, got string)
touch.off(nil) => s:1: bad argument #1(id) to field 'off' (number expected, got nil)
touch.off(nil, nil) => s:1: bad argument #1(x) to field 'off' (number expected, got nil)
touch.move("x") => s:1: bad argument #2(y) to field 'move' (number expected, got no value)
touch.move(1) => s:1: bad argument #2(y) to field 'move' (number expected, got no value)
touch.move("x", 1, 2) => s:1: bad argument #1(id) to field 'move' (number expected, got string)
touchDown() => s:1: bad argument #1(x) to global 'touchDown' (number expected, got no value)
touchDown("x") => s:1: bad argument #2(y) to global 'touchDown' (number expected, got no value)
touchDown(1) => s:1: bad argument #2(y) to global 'touchDown' (number expected, got no value)
touchDown(1, "x") => s:1: bad argument #2(y) to global 'touchDown' (number expected, got string)
touchDown("x", 1) => s:1: bad argument #1(x) to global 'touchDown' (number expected, got string)
touchDown(1, 2, "x") => s:1: bad argument #3(y) to global 'touchDown' (number expected, got string)
touchDown("x", 1, 2) => s:1: bad argument #1(id) to global 'touchDown' (number expected, got string)
touchDown(1, 2, nil) => s:1: bad argument #3(y) to global 'touchDown' (number expected, got nil)
touchDown(1, nil) => s:1: bad argument #2(y) to global 'touchDown' (number expected, got nil)
touchDown(nil, 1) => s:1: bad argument #1(x) to global 'touchDown' (number expected, got nil)
touchDown({}) => s:1: bad argument #2(y) to global 'touchDown' (number expected, got no value)
touchMove() => s:1: bad argument #1(x) to global 'touchMove' (number expected, got no value)
touchMove("x") => s:1: bad argument #2(y) to global 'touchMove' (number expected, got no value)
touchMove(1) => s:1: bad argument #2(y) to global 'touchMove' (number expected, got no value)
touchMove(1, "x") => s:1: bad argument #2(y) to global 'touchMove' (number expected, got string)
touchMove("x", 1, 2) => s:1: bad argument #1(id) to global 'touchMove' (number expected, got string)
touchMove(1, 2, "x") => s:1: bad argument #3(y) to global 'touchMove' (number expected, got string)
touchUp("x") => s:1: bad argument #1(id) to global 'touchUp' (number expected, got string)
touchUp({}) => s:1: bad argument #1(id) to global 'touchUp' (number expected, got table)
touchUp(1, "x") => s:1: bad argument #2(y) to global 'touchUp' (number expected, got string)
touchUp("x", 1) => s:1: bad argument #1(x) to global 'touchUp' (number expected, got string)
touchUp("x", 1, 2) => s:1: bad argument #1(id) to global 'touchUp' (number expected, got string)
touchUp(1, 2, "x") => s:1: bad argument #3(y) to global 'touchUp' (number expected, got string)
touchUp(99) => s:1: bad argument #1(id) to global 'touchUp' (number[0~29] expected, got number:99)
touchDown(99, 1, 2) => s:1: bad argument #1(id) to global 'touchDown' (number[0~29] expected, got number:99)
touchUp(nil) => s:1: bad argument #1(id) to global 'touchUp' (number expected, got nil)
tap() => s:1: bad argument #1(x) to global 'tap' (number expected, got no value)
tap("x") => s:1: bad argument #1(x) to global 'tap' (number expected, got string)
tap(1) => s:1: bad argument #2(y) to global 'tap' (number expected, got no value)
tap(1, 2, "x") => s:1: bad argument #3interval to global 'tap' (opt.number expected, got string)
tap(1, 2, {}) => s:1: bad argument #3interval to global 'tap' (opt.number expected, got table)
touch.tap() => s:1: bad argument #1(x) to field 'tap' (number expected, got no value)
touch.tap(1) => s:1: bad argument #2(y) to field 'tap' (number expected, got no value)
touch.tap(1, 2, "x") => s:1: bad argument #3interval to field 'tap' (opt.number expected, got string)
touch.tap(1, 2, 3, "x") => s:1: bad argument #4delay to field 'tap' (opt.number expected, got string)
touch.set_mode() => s:1: bad argument #1 to 'set_mode' (number expected, got no value)
touch.set_mode("x") => s:1: bad argument #1 to 'set_mode' (number expected, got string)
touch.set_accuracy() => s:1: bad argument #1 to 'set_accuracy' (number expected, got no value)
touch.set_accuracy("x") => s:1: bad argument #1 to 'set_accuracy' (number expected, got string)
touch.init() => s:1: bad argument #1(orien) to field 'init' (number expected, got no value)
touch.init("x") => s:1: bad argument #1(orien) to field 'init' (number expected, got string)
touch.send_multi() => s:1: bad argument #1 to 'send_multi' (table expected, got no value)
touch.send_multi(1) => s:1: bad argument #1 to 'send_multi' (table expected, got number)
touch.send_multi({{}}) => s:1: bad argument #-1 to 'send_multi' (number expected, got nil)
touch.show_pose() => s:1: bad argument #1(show) to field 'show_pose' (boolean expected, got no value)
touch.show_pose(1) => s:1: bad argument #1(show) to field 'show_pose' (boolean expected, got integer)
touch("x") => s:1: bad argument #1(x) to global 'touch' (number expected, got string)
touch() => s:1: bad argument #1(x) to global 'touch' (number expected, got no value)
touch(1) => s:1: bad argument #2(y) to global 'touch' (number expected, got no value)
inputText() => s:1: bad argument #1 to global 'inputText' (string expected, got no value)
inputText({}) => s:1: bad argument #1 to global 'inputText' (string expected, got table)
inputText(true) => s:1: bad argument #1 to global 'inputText' (string expected, got boolean)
inputText("", "x") => s:1: bad argument #2 to global 'inputText' (opt.boolean expected, got string)
inputText("", {}) => s:1: bad argument #2 to global 'inputText' (opt.boolean expected, got table)
inputStr() => s:1: bad argument #1(text) to global 'inputStr' (string expected, got no value)
inputStr({}) => s:1: bad argument #1(text) to global 'inputStr' (string expected, got table)
pressHomeKey("x") => s:1: bad argument #1 to global 'pressHomeKey' (number expected, got string)
pressHomeKey({}) => s:1: bad argument #1 to global 'pressHomeKey' (number expected, got table)
toast({}) => bad argument #1(text) to upvalue '?' (string expected, got table)
toast() => bad argument #1(text) to upvalue '?' (string expected, got nil)
toast(nil) => bad argument #1(text) to upvalue '?' (string expected, got nil)
toast(true) => bad argument #1(text) to upvalue '?' (string expected, got boolean)
pos(1, 2):click("x") => s:1: bad argument #1 to 'click' (number expected, got string)
return pos(1, 2):click("x") => s:1: bad argument #1 to 'click' (number expected, got string)
pos(1, 2):click({}) => s:1: bad argument #1 to 'click' (number expected, got table)
pos(1, 2):dbclick("x") => s:1: bad argument #1 to 'dbclick' (number expected, got string)
return pos(1, 2):dbclick(1, "x") => s:1: bad argument #2 to 'dbclick' (number expected, got string)
pos(1, 2):touch_move_to() => s:1: bad argument #1 to 'touch_move_to' (number expected, got no value)
pos(1, 2):touch_move_to("x") => s:1: bad argument #1 to 'touch_move_to' (number expected, got string)
pos(1, 2):touch_move_to(1) => s:1: bad argument #2 to 'touch_move_to' (number expected, got no value)
pos(1, 2):touch_move_to(1, 2, "x") => s:1: bad argument #3 to 'touch_move_to' (number expected, got string)
pos.click(pos(1, 2), "x") => s:1: bad argument #2 to 'click' (number expected, got string)
local p = pos(1, 2) return p:click("x") => s:1: bad argument #1 to 'click' (number expected, got string)
local p = pos(1, 2) p.click(p, "x") => s:1: bad argument #2 to 'click' (number expected, got string)
randomTap() => s:1: bad argument #1 to global 'randomTap' (number expected, got no value)
randomTap(1) => s:1: bad argument #2 to global 'randomTap' (number expected, got no value)
randomTap("x", 1) => s:1: bad argument #1 to global 'randomTap' (number expected, got string)
randomTap(1, 2, "x") => s:1: bad argument #3 to global 'randomTap' (opt.number expected, got string)
moveTo() => s:1: bad argument #1 to global 'moveTo' (number expected, got no value)
moveTo(1, 2, 3) => s:1: bad argument #4 to global 'moveTo' (number expected, got no value)
moveTo(1, 2, 3, 4, "x") => s:1: bad argument #5 to global 'moveTo' (opt.number expected, got string)
multiColTap() => s:1: bad argument #1 to global 'multiColTap' (table expected, got no value)
multiColTap({}) => s:1: 提交数据表为空
multiColTap(1) => s:1: bad argument #1 to global 'multiColTap' (table expected, got integer)
multiColTap({{}}) => s:1: 提交的内容有异常数据:1
multiColTap({{1,2,3}}, "x") => s:1: bad argument #2 to global 'multiColTap' (opt.number expected, got string)
multiColTap({{1,2,3}}, {}) => s:1: bad argument #2 to global 'multiColTap' (opt.number expected, got table)
catchTouchPoint("x") => s:1: bad argument #1 to global 'catchTouchPoint' (opt.number expected, got string)
catchTouchPoint({}) => s:1: bad argument #1 to global 'catchTouchPoint' (opt.number expected, got table)
catchTouchPoint(true) => s:1: bad argument #1 to global 'catchTouchPoint' (opt.number expected, got boolean)
mSleep() => s:1: bad argument #1(millisecond) to global 'mSleep' (number expected, got no value)
mSleep("x") => s:1: bad argument #1(millisecond) to global 'mSleep' (number expected, got string)
getColor() => s:1: bad argument #1(x) to global 'getColor' (number expected, got no value)
isColor() => s:1: bad argument #1 to global 'isColor' (number expected, got no value)
isColor(1) => s:1: bad argument #2 to global 'isColor' (number expected, got no value)
isColor(1, 2, "x") => s:1: bad argument #3 to global 'isColor' (number expected, got string)
isColor(1, 2, 3, "x") => s:1: bad argument #4 to global 'isColor' (opt.number expected, got string)
isColor(1, 2, 3, {}) => s:1: bad argument #4 to global 'isColor' (opt.number expected, got table)
multiColor() => s:1: bad argument #1 to global 'multiColor' (table expected, got no value)
multiColor({}) => s:1: 提交数据表为空
multiColor(1) => s:1: bad argument #1 to global 'multiColor' (table expected, got integer)
multiColor({{1,2,3}}, "x") => s:1: bad argument #2 to global 'multiColor' (opt.number expected, got string)
multiColor({{1,2}}) => s:1: 提交的内容有异常数据:1
multiColor({{1,2,3},{1,2}}) => s:1: 提交的内容有异常数据:2
]=]):gmatch('([^\n]-) => ([^\n]+)') do local ok, e = pcall(assert(load(call, '=s'))) eq(ok, false, call) eq(e, words, call) end
for i = 0, 29 do touch.off(i) end

-- ---------- what is sent ----------
eq(rec(function() touch.on(1, 100, 100, 20, 45) touch.move(1, 110, 100, 30, 60) touch.off(1, 110, 100, 0, 70) end), 'on,1,100,100,0,45 move,1,110,100,30,60 off,1,110,100,0,70 ', 'pressure and angle')
eq(rec(function() for _, p in ipairs { 300, 0.4, 1.5, 9999.5, 20000 } do touch.move(1, 100, 100, p) end touch.off(1) end):gsub(',0 ', ' '), 'on,1,100,100,0 move,1,100,100,300 move,1,100,100,0 move,1,100,100,1.5 move,1,100,100,9999.5 move,1,100,100,20000 off,1,100,100,0 ', 'less than 1 is no pressure')
eq(sent(function() touch.on(1, -20, -30) touch.move(1, 800, 1500) touch.move(1, 749.9, 5.9) touch.off(1, 9999, 9999) end), 'on,1,0,0 move,1,749,1333 move,1,749,5 off,1,749,1333', 'outside is the edge, fractions are cut off')
eq(sent(function() touch.on(740, 300):step_len(10):step_delay(0):move(770, 300):off() end), 'on,1,740,300 move,1,740,300 move,1,749,299 move,1,749,299 move,1,749,299 move,1,749,300 off,1,749,300', 'the way over the edge')
eq(sent(function() touch.on(1, 100, 100) touch.on(1, 120, 100) touch.move(1, 130, 100) touch.off(1) end), 'on,1,100,100 off,1,120,100 on,1,120,100 move,1,130,100 off,1,130,100', 'down twice')
eq(sent(function() touch.move(3, 100, 100) touch.move(3, 110, 100) touch.off(3) touch.off(3) end), 'on,3,100,100 move,3,100,100 move,3,110,100 off,3,110,100', 'a move without a touch')
eq(rec(function() touch.on(200, 300):press(5):off() end):gsub(',0 ', ' '), 'on,1,200,300,0 move,1,200,300,1 move,1,200,300,2 move,1,200,300,3 move,1,200,300,4 move,1,200,300,5 move,1,200,300,5 off,1,200,300,0 ') eq(sent(function() touch.on(200, 300):press(0):off() end), 'on,1,200,300 move,1,200,300 off,1,200,300')
do local t = sys.mtime() touch.on(100, 100):sleep(0.05):off() local ms = sys.mtime() - t assert(ms >= 48 and ms < 200, ms) end for _, k in ipairs { 'sleep', 'msleep', 'step_len', 'step_delay' } do local o = touch.on(5, 5) assert(not pcall(o[k], o)) o:off() end      -- seconds in sleep; no default anywhere
do local o = touch.on(100, 100) for _, a in ipairs { { nil, n = 1 }, { nil, nil, n = 2 }, { 5, n = 1 }, { 1, 2, 'x', n = 3 }, { 1, 2, 3, 'x', n = 4 } } do assert(not pcall(o.off, o, table.unpack(a, 1, a.n))) end o:off(1, 2, 3, 4) end
eq(sent(function() local o = touch.on(100, 100) touch.off(1) o:move(104, 100) o:off() end), 'on,1,100,100 off,1,100,100 on,1,100,100 move,1,100,100 move,1,103,99 move,1,105,99 move,1,104,100 off,1,104,100', 'lifted by its number, the object lands again')
eq(sent(function() local o = touch.on(100, 100) touch.move(1, 200, 200) o:move(104, 100) o:off() end), 'on,1,100,100 move,1,200,200 move,1,100,100 move,1,103,99 move,1,105,99 move,1,104,100 off,1,104,100', 'moved by its number, the object goes on from its own place')
eq(sent(function() screen.init(1) moveTowards(100, 200, 0.5, 20, 5) screen.init(0) end), 'on,1,549,100 move,1,549,100 move,1,553,105 move,1,555,109 move,1,558,113 move,1,561,118 move,1,559,117 off,1,559,117', 'moveTowards, turned')
-- the fingers of one event stand between hand_begin and hand_end; times count from the start of the recording
eq(rec(function() touch.hand_begin() touch.on(1, 100, 100) touch.on(2, 300, 300) touch.hand_end() touch.off(1) touch.off(2) end), 'hand_begin on,1,100,100,0,0 on,2,300,300,0,0 hand_end off,1,100,100,0,0 off,2,300,300,0,0 ')
assert(hid_start_record(1)) sys.msleep(40) touch.tap(100, 100, 0) do local ms = tonumber(hid_stop_record():match('RA%((%d+)')) assert(ms >= 38 and ms < 200, ms) end
eq(sent(function() touch.send_multi { { 'on', 1, 100, 200, 30, 45 }, { 'on', 2, 300, 400 }, { 'move', 5, 1, 1 } } touch.send_multi { { 'any', 1, 110, 210 }, { 'on', 2, 5, 5 } } touch.send_multi { { 'off', 1, 110, 210 }, { 'off', 2, 300, 400 } } end), 'hand_begin on,1,100,200 on,2,300,400 hand_end move,1,110,210 hand_begin off,1,110,210 off,2,300,400 hand_end')
-- turned, with and without a scale: the two scales change places when the home button is at the side
do local want = { [0] = 'on,1,150,400 move,1,165,410 off,1,180,420', 'on,1,449,200 move,1,442,220 off,1,434,240', 'on,1,300,1133 move,1,307,1113 off,1,315,1093', 'on,1,599,933 move,1,584,923 off,1,569,913' }
  for i = 0, 3 do screen.init(i) screen.set_scale(1.5, 2) eq(sent(function() touch.on(1, 100, 200) touch.move(1, 110, 205) touch.off(1, 120, 210) end), want[i], 'scale, turned ' .. i) screen.set_scale(1, 1) end
  want = { [0] = 'on,1,100,200 move,1,100,200 move,1,103,199 move,1,105,199 move,1,107,199 move,1,106,200 off,1,106,200', 'on,1,549,100 move,1,549,100 move,1,550,103 move,1,550,105 move,1,550,107 move,1,549,106 off,1,549,106', 'on,1,200,1233 move,1,200,1233 move,1,199,1230 move,1,199,1228 move,1,199,1226 move,1,200,1227 off,1,200,1227', 'on,1,649,1133 move,1,649,1133 move,1,646,1134' }
  for i = 0, 3 do screen.init(i) local s = sent(moveTo, 100, 200, 106, 200, 2) eq(s:sub(1, #want[i]), want[i], 'moveTo, turned ' .. i) end screen.init(0) end
screen.set_scale(1.5, 2) eq(sent(function() touch.on(100, 200):step_len(5):move(108, 200):off() end), 'on,1,150,400 move,1,150,400 move,1,156,399 move,1,161,399 move,1,166,399 move,1,162,400 off,1,162,400', 'steps are pixels of the screen') screen.set_scale(1, 1)
setScreenScale(true, 375, 667) eq(sent(function() touchDown(1, 100, 200) touchMove(1, 110, 220) touchUp(1, 120, 230) touch.tap(100, 200, 0) moveTo(100, 100, 104, 100, 2) pos(50, 60):click(0) pos(50, 60):touch_move_to(58, 60, 1, 0) end),
  'on,1,200,400 move,1,220,440 off,1,240,460 on,1,200,400 off,1,200,400 on,1,200,200 move,1,200,200 move,1,203,199 move,1,205,199 move,1,207,199 move,1,209,199 move,1,208,200 off,1,208,200 on,1,50,60 off,1,50,60 on,1,50,60 move,1,51,60 move,1,52,60 move,1,53,60 move,1,54,56 move,1,55,57 move,1,56,58 move,1,57,59 move,1,58,60 off,1,58,60', 'setScreenScale counts for touch, not for pos') setScreenScale(false, 375, 667) eq(sent(touch.tap, 100, 200, 0), 'on,1,100,200 off,1,100,200')
do local seen = {} for _ = 1, 60 do local x, y = sent(randomTap, 300, 300, 0):match('^on,1,(%d+),(%d+) off') seen[x .. ' ' .. y] = true assert(math.abs(x - 300) <= 1 and math.abs(y - 300) <= 1) end local n = 0 for _ in pairs(seen) do n = n + 1 end assert(n > 4, n) end      -- a radius of 0 is one of 1
-- keys: nothing is held, further values are ignored; the buttons of the device have names
do local t = sys.mtime() eq(rec(function() key.press('a', 500) key('A'):press(500) key.press(7, 8, 500) key.press('HOMEBUTTON') end), 'key.down,7,4 key.up,7,4 key.down,7,4 key.up,7,4 key.down,7,8 key.up,7,8 key.down,"HOMEBUTTON" key.up,"HOMEBUTTON" ') assert(sys.mtime() - t < 400) end
eq(rec(function() doublePressHomeKey() pressHomeKey(0) pressHomeKey(1) end), ('key.down,"HOMEBUTTON" key.up,"HOMEBUTTON" '):rep(3))
-- multiColTap waits for the colors
do local get, white = screen.get_color, sys.mtime() + 100 function screen.get_color() return sys.mtime() < white and 0 or 0xffffff end
  eq(multiColTap({ { 10, 20, 0xffffff } }, 95, 0), false) local t = sys.mtime() eq(sent(function() eq(multiColTap({ { 5, 5, 0xffffff }, { 10, 20, 0xffffff } }), true) end), 'on,1,10,20 off,1,10,20') assert(sys.mtime() - t < 400) t = sys.mtime() eq(multiColTap({ { 10, 20, 5 } }, 95, 80), false) t = sys.mtime() - t assert(t >= 78 and t < 250, t) screen.get_color = get end
-- a character above another one is typed with Shift by key.press, but stands for the plain key everywhere else
eq(rec(function() key.press('!') key.press('?') key.down('!') key.up('!') key('+'):press() key.press('A') end), 'key.down,7,225 key.down,7,30 key.up,7,30 key.up,7,225 key.down,7,225 key.down,7,56 key.up,7,56 key.up,7,225 key.down,7,30 key.up,7,30 key.down,7,46 key.up,7,46 key.down,7,4 key.up,7,4 ')
-- init: a number first is the orientation; rotateScreen knows 90, 180, 270 and -90
for _, a in ipairs { { 4, 3 }, { -1, 0 }, { 1.5, 1 }, { 1, 1, 2 }, { 1, 1, 'x' }, { '0', 1, 1 }, { 'com.a.b', 2, 2 }, { '0', 3, 5 } } do init(a[1], a[3]) eq(screen.init(0), a[2], tostring(a[1])) end assert(not pcall(init, '1') and not pcall(init, '0', 'x') and not pcall(init, 'x'))
for a, o in pairs { [0] = 0, 0, 0, 0, [45] = 0, [90] = 1, [91] = 0, [180] = 3, [270] = 2, [360] = 0, [-90] = 2, [-180] = 0, [450] = 0, [89.5] = 0, [90.5] = 1, ['90'] = 1 } do rotateScreen(a) eq(screen.init(0), o, 'rotate ' .. a) end
-- pictures: which of the names look at the degree, and what they want
do local load_file, find, seen = image.load_file, screen.find_image, {} function image.load_file() return { destroy = function() end } end function screen.find_image(_, d, ...) seen[#seen + 1] = table.concat({ d, ... }, ' ') return 7, 8 end
  findImage('/a.png') findImage('/a.png', 400) findImage('/a.png', 1, 2, 3, 4, 40000000) findImage('/a.png', 1, 2, 3, 4, 'x') findImageFuzzy('/a.png', 50, 0xff00ff) findImageInRegion('/a.png', 1, 2, 3, 4, 0) findImageInRegionFuzzy('/a.png', 50, 1, 2, 3, 4, 0xff00ff)
  eq(table.concat(seen, '; '), '95; 95; 95 1 2 3 4; 95 1 2 3 4; 95; 95 1 2 3 4; 50 1 2 3 4') image.load_file, screen.find_image = load_file, find end
-- with a scale the place inside the region is added to the corner as given; without a region the pixel of the screen comes back
do local load_file, find = image.load_file, screen.find_image function image.load_file() return { destroy = function() end } end function screen.find_image() return 480, 230 end
  local function at(f, ...) local x, y = f(...) return x .. ',' .. y end setScreenScale(true, 375, 667) eq(at(findImage, '/a.png'), '480,230') eq(at(findImage, '/a.png', 200, 100, 350, 200), '280,130') eq(at(findImageInRegion, '/a.png', 200, 100, 350, 200, 0), '280,130') eq(at(findImageInRegionFuzzy, '/a.png', 90, 200, 100, 350, 200), '280,130')
  setScreenScale(false, 375, 667) eq(at(findImage, '/a.png', 200, 100, 700, 400), '480,230') image.load_file, screen.find_image = load_file, find end
-- a region outside of the screen answers -1, -1, also where a list is asked for; a turned one an empty list
do local find = screen.find_color function screen.find_color(p) return p.find_all and {} or -1 end local all = findMultiColorInRegionFuzzyExt
  local x, y = all(5, '1|1|5', 90, 800, 1400, 900, 1500) eq(x, -1) eq(y, -1) eq(type(all(5, '1|1|5', 90, 749, 1333, 0, 0)), 'table') screen.init(1) x, y = all(5, '1|1|5', 99, 390, 1090, 420, 1110) screen.init(0) eq(x, -1) eq(y, -1) eq(type(all(5, '1|1|5', 90, -50, -50, -10, -10)), 'table') screen.find_color = find end
for call, words in ([=[
findImage() => bad argument #1 to '?' (string expected, got no value)
findImage('/a', 'x') => bad argument #2 to '?' (opt.number expected, got string)
findImage('/a', nil, 200, 700, 400) => bad argument #2 to '?' (number expected, got nil)
findImage('/a', 400, 200, 700) => bad argument #5 to '?' (number expected, got no value)
findImageFuzzy('/a') => bad argument #2 to '?' (number expected, got no value)
findImageInRegion('/a', 1, 2, 3, 4) => bad argument #6 to '?' (number expected, got no value)
findImageInRegion('/a', 1, 2, 3, 4, 'x') => bad argument #6 to '?' (number expected, got string)
snapshot('/a', 'x', 2, 3, 4) => bad argument #2 to '?' (opt.number expected, got string)
snapshotRegion('/a', 1, 2, 3, 4, 0.5) => 缩放比例设置异常
setScreenScale(false) => none
setScreenScale(true, 375.5, 667) => bad argument #2 to '?' (integer expected, got float)
pressHomeKey() => bad argument #1 to '?' (number expected, got no value)
]=]):gmatch('([^\n]-) => ([^\n]+)') do local f, a = call:match('^(%w+)%((.*)%)$') a = table.pack(load('return ' .. a)()) local ok, e = pcall(_G[f], table.unpack(a, 1, a.n)) eq(ok and 'none' or e, words, call) end
