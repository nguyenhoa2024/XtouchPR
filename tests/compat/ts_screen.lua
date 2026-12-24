-- What the original (XXTouch 1.3.8) answered with this picture on its screen, recorded on 2026-12-23; "?" = executed but not compared.
-- `screen` reads the picture here. Degrees between "exact" and "found" are only compared where ts.lua computes them itself.
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR')) end
  return tostring(v) end
local function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
local wrong = {}
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) if want ~= '?' and got ~= want then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
FRAME = image.new(750, 1334) local kept = false
local function rect(x, y, w, h, c) for j = y, y + h - 1 do for i = x, x + w - 1 do FRAME:set_color(i, j, c) end end end
rect(0, 0, 750, 1334, 0x204060) rect(100, 100, 100, 100, 0xff0000) rect(300, 100, 10, 10, 0x00ff00) rect(400, 100, 1, 1, 0x010203) rect(401, 100, 1, 1, 0x040506)
for _, p in ipairs{{500,300},{600,300},{500,400}} do rect(p[1],p[2],3,3,0xffffff) rect(p[1]+10,p[2],2,2,0x112233) rect(p[1],p[2]+10,2,2,0x445566) rect(p[1]+10,p[2]+10,2,2,0x778899) end
rect(650,1200,20,20,0xffff00) for y = 0, 255 do for x = 0, 255 do FRAME:set_color(x, 600 + y, x << 16 | y << 8 | 128) end end
function screen.get_color(x, y) return x < 0 and 0 or y < 0 and 0 or (FRAME:get_color(x, y)) & 0xffffff end function screen.find_color(...) return FRAME:find_color(...) end function screen.is_colors(...) return FRAME:is_colors(...) end
function screen.keep(v) kept = v ~= false return true end function screen.is_keeped() return kept end
function screen.image(l, t, r, b) if not l then return FRAME:copy() end return FRAME:crop(l, t, r, b) end
check [==[
keepScreen(true) => (none)
screen.is_keeped() => true
keepScreen(false) => (none)
screen.is_keeped() => false
keepScreen() => (none)
screen.is_keeped() => true
keepScreen(1) => ERR "bad argument #1(keep) to 'screen.keep' (opt.boolean expected, got integer)"
screen.is_keeped() => true
keepScreen(0) => ERR "bad argument #1(keep) to 'screen.keep' (opt.boolean expected, got integer)"
screen.is_keeped() => true
keepScreen('x') => ERR "bad argument #1(keep) to 'screen.keep' (opt.boolean expected, got string)"
keepScreen(nil) => (none)
screen.is_keeped() => true
keepScreen(true) => (none)
getColor(150,150) => 16711680
getColor(150.0,150) => 16711680
getColor(150.5,150) => 16711680
getColor('150',150) => 16711680
getColor() => ERR "bad argument #1(x) to 'screen.get_color' (number expected, got no value)"
getColor(1) => ERR "bad argument #2(y) to 'screen.get_color' (number expected, got no value)"
getColor('a',1) => ERR "bad argument #1(x) to 'screen.get_color' (number expected, got string)"
getColor(-1,5) => 0
getColor(750,5) => 0
getColor(5,1334) => 0
getColor(5000,5) => 0
getColorRGB(150,150) => 255 , 0 , 0
getColorRGB(17,634) => 17 , 34 , 128
getColorRGB(-1,5) => 0 , 0 , 0
getColorRGB(750,5) => 0 , 0 , 0
getColorRGB() => ERR "bad argument #1(x) to 'screen.get_color_rgb' (number expected, got no value)"
getColorRGB('a',1) => ERR "bad argument #1(x) to 'screen.get_color_rgb' (number expected, got string)"
isColor(150,150,0xff0000) => true
isColor(150,150,0xff0000,100) => true
isColor(150,150,0xf0000f) => false
isColor(150,150,0xe60000) => false
isColor(150,150,0xe50000) => false
isColor(150,150,0xe40000) => false
isColor(150,150,0xff0000,'a') => ERR "bad argument #4 to '?' (opt.number expected, got string)"
isColor(150,150,'0xff0000') => true
isColor(150,150) => ERR "bad argument #3 to '?' (number expected, got no value)"
isColor(-1,150,0) => true
isColor() => ERR "bad argument #1 to '?' (number expected, got no value)"
isColor(150,150,0xff0000,101) => true
isColor(150,150,0xff0000,-5) => true
isColor(150,150,0x000000,0) => true
multiColor({{150,150,0xff0000},{305,105,0x00ff00}}) => true
multiColor({{150,150,0xff0000},{305,105,0x00ff00}},90,false) => true
multiColor({{150,150,0xff0000},{305,105,0x00fa00}},100) => false
multiColor({{150,150,0xff0000},{305,105,0x00e600}}) => false
multiColor({{150,150,0xff0000},{305,105,0x00e000}}) => false
multiColor({{150,150,0xff0000},{305,105,0x00e000}},80) => true
multiColor({{150,150,0xff0000},{305,105,0x00e000}},{dim=80}) => ERR "bad argument #2 to '?' (opt.number expected, got table)"
multiColor({{150,150,0xff0000},{305,105,0x00e000}},{main=0x202020}) => ERR "bad argument #2 to '?' (opt.number expected, got table)"
multiColor({{150,150,0xff0000},{305,105,0x00e000,0x202020}},100) => false
multiColor({}) => ERR "提交数据表为空"
multiColor() => ERR "bad argument #1 to '?' (table expected, got no value)"
multiColor('a') => ERR "bad argument #1 to '?' (table expected, got string)"
multiColor({{150,150}}) => ERR "提交的内容有异常数据:1"
multiColor({{150,150,0xff0000}},'a') => ERR "bad argument #2 to '?' (opt.number expected, got string)"
multiColor({{x=150,y=150,c=0xff0000}}) => ERR "提交的内容有异常数据:1"
screen.is_keeped() => true
findColor(0xff0000) => 100 , 100
findColor(0x00ff00) => 300 , 100
findColor(0x010203) => 400 , 100
findColor(0x0a0b0c) => -1 , -1
findColor() => ERR "bad argument #1 to '?' (number expected, got no value)"
findColor('a') => ERR "bad argument #1 to '?' (number expected, got string)"
findColor(0x00ff00,100) => 300 , 100
findColor(0x00ff00,0,0,200,200) => 300 , 100
findColor(0x00ff00,0,0,749,1333) => 300 , 100
findColorFuzzy(0x00ff00,100) => 300 , 100
findColorFuzzy(0x00fa00,100) => -1 , -1
findColorFuzzy(0x00fa00,90) => 300 , 100
findColorFuzzy(0x00fa00) => -1 , -1
findColorFuzzy() => ERR "bad argument #1 to '?' (number expected, got no value)"
findColorFuzzy(0x00ff00,90,0,0,200,200) => 300 , 100
findColorInRegion(0x00ff00,0,0,749,1333) => 300 , 100
findColorInRegion(0x00ff00,0,0,200,200) => -1 , -1
findColorInRegion(0x00ff00,305,105,749,1333) => 305 , 105
findColorInRegion(0x00ff00) => ERR "bad argument #2 to '?' (number expected, got no value)"
findColorInRegion(0x00ff00,0,0) => ERR "bad argument #4 to '?' (number expected, got no value)"
findColorInRegion() => ERR "bad argument #1 to '?' (number expected, got no value)"
findColorInRegion(0x00ff00,749,1333,0,0) => -1 , -1
findColorInRegion(0x00ff00,0,0,0,0) => 300 , 100
findColorInRegion(0x00ff00,-10,-10,5000,5000) => 300 , 100
findColorInRegionFuzzy(0x00fa00,90,0,0,749,1333) => 300 , 100
findColorInRegionFuzzy(0x00fa00,100,0,0,749,1333) => -1 , -1
findColorInRegionFuzzy(0x00fa00,99,0,0,749,1333) => -1 , -1
findColorInRegionFuzzy(0x00fa00,98,0,0,749,1333) => 300 , 100
findColorInRegionFuzzy(0x00fa00) => ERR "bad argument #2 to '?' (number expected, got no value)"
findColorInRegionFuzzy(0x00fa00,90) => ERR "bad argument #3 to '?' (number expected, got no value)"
findColorInRegionFuzzy() => ERR "bad argument #1 to '?' (number expected, got no value)"
findColorInRegionFuzzy(0x00fa00,90,0,0,749,1333,0,0) => 300 , 100
findColorInRegionFuzzy(0x00fa00,90,0,0,749,1333,{orient=5}) => 300 , 100
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233,0|10|0x445566,10|10|0x778899",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233,0|10|0x445566,10|10|0x778899",90,550,0,749,1333) => 600 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233,0|10|0x445566,10|10|0x778899",90,0,350,749,1333) => 500 , 400
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233,0|10|0x445566,10|10|0x778800",90,0,0,749,1333) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233,0|10|0x445566,10|10|0x778800",90,0,0,749,1333,{max_miss=1}) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233,0|10|0x445566,10|10|~0x778800",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233,0|10|0x445566,10|10|~0x778899",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233, 0|10|0x445566 ,10|10|0x778899",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|112233,0|10|445566",90,0,0,749,1333) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"0|0|0xffffff",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x152637",90,0,0,749,1333,{main=0x050505,list=0x050505}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x152637",100,0,0,749,1333,{main=0x050505,list=0x050505}) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x152637",100,0,0,749,1333) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x152637|0x050505",100,0,0,749,1333) => -1 , -1
findMultiColorInRegionFuzzy(0xfafafa,"10|0|0x152637|0x050505",100,0,0,749,1333) => -1 , -1
findMultiColorInRegionFuzzy(0xfafafa,"10|0|0x152637|0x050505",100,0,0,749,1333,{main=0x050505}) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=1}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=2}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=3}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=4}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=5}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=6}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=7}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,749,1333,{orient=8}) => 500 , 300
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,505,1333) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90,0,0,505,1333,{orient=1}) => -1 , -1
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90) => ERR "bad argument #4 to '?' (number expected, got no value)"
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233") => ERR "bad argument #3 to '?' (number expected, got no value)"
findMultiColorInRegionFuzzy(0xffffff) => ERR "bad argument #2 to '?' (string expected, got no value)"
findMultiColorInRegionFuzzy() => ERR "bad argument #1 to '?' (number expected, got no value)"
findMultiColorInRegionFuzzy(0xffffff,"zz",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy("0xffffff","10|0|0x112233",90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy({500,300,0xffffff,510,300,0x112233},90,0,0,749,1333) => ERR "传入点色不正确"
findMultiColorInRegionFuzzyExt(0xfffff1,"10|0|0x112233",100,0,0,749,1333) => {}
findMultiColorInRegionFuzzyExt() => ERR "bad argument #1 to '?' (number expected, got no value)"
findMultiColorInRegionFuzzyExt(0xffffff,"10|0|0x112233",90) => ERR "bad argument #4 to '?' (number expected, got no value)"
findMultiColorInRegionFuzzyByTable({{500,300,0xffffff},{510,300,0x112233}},90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzyByTable({{0,0,0xffffff},{10,0,0x112233}},90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzyByTable({{500,300,0xffffff},{510,300,0x112233}},90) => 500 , 300
findMultiColorInRegionFuzzyByTable({{500,300,0xffffff},{510,300,0x112233}}) => 500 , 300
findMultiColorInRegionFuzzyByTable({{500,300,0xffffff},{510,300,0x112233}},90,0,0,749,1333,{orient=5}) => 500 , 300
findMultiColorInRegionFuzzyByTable() => ERR "bad argument #1(color) to 'screen.find_color' (integer.table expected, got no value)"
findMultiColorInRegionFuzzyByTable({},90,0,0,749,1333) => ERR "bad argument #1 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)"
screen.is_keeped() => true
pos.new(150,150,0xff0000):cmp_color() => 100
pos.new(150,150,0xff0000):cmp_color(100) => 0
pos.new(150,150,0xf00000):cmp_color(100) => 0
pos.new(150,150,0xf00000):cmp_color(90) => 0
pos.new(150,150,0xf00000):cmp_color() => 95
pos.new(150,150,0xf00000):cmp_color('a') => ERR "[string \"return pos.new(150,150,0xf00000):cmp_color('a...\"]:1: bad argument #1 to 'cmp_color' (number expected, got string)"
pos.new(150,150,0xf00000):compare_color(pos.new(1,1,0xff0000)) => ERR "[string \"return pos.new(150,150,0xf00000):compare_colo...\"]:1: bad argument #1 to 'compare_color' (number expected, got pos{method})"
pos.new(150,150,0xf00000):cmpColor(0xff0000) => 100
pos.new(5000,150,0xf00000):cmp_color(5) => 98
pos.new(150,150,0xff0000):isUI() => ERR "[string \"return pos.new(150,150,0xff0000):isUI()\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.new(150,150,0xf00000):isUI() => ERR "[string \"return pos.new(150,150,0xf00000):isUI()\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.new(150,150,0xf00000):isUI(90) => ERR "[string \"return pos.new(150,150,0xf00000):isUI(90)\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.new(150,150,0xf00000):isUI(99) => ERR "[string \"return pos.new(150,150,0xf00000):isUI(99)\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.new(150,150,0xf00000):isNotUI(99) => ERR "[string \"return pos.new(150,150,0xf00000):isNotUI(99)\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.new(150,150,0xf00000):isNotUI(90) => ERR "[string \"return pos.new(150,150,0xf00000):isNotUI(90)\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.isUI({{150,150,0xff0000}}) => true
pos.isUI({pos.new(150,150,0xff0000),pos.new(305,105,0x00ff00)}) => true
pos.new(150,150,0xff0000):isUI(pos.new(305,105,0x00ff00)) => ERR "[string \"return pos.new(150,150,0xff0000):isUI(pos.new...\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.new(150,150,0xff0000):isUI(pos.new(305,105,0x00ff0f)) => ERR "[string \"return pos.new(150,150,0xff0000):isUI(pos.new...\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.cmpMultiPosColor({{150,150,0xff0000},{305,105,0x00ff00}}) => 100
pos.cmpMultiPosColor({{150,150,0xff0000},{305,105,0x00ff00}},90) => 100
pos.cmpMultiPosColor({pos.new(150,150,0xff0000),pos.new(305,105,0x00ff00)}) => 100
pos.cmpMultiPosColor({pos.new(150,150,0xff0000),pos.new(305,105,0x00ff00)},90) => 100
pos.new(150,150,0xff0000):cmpMultiPosColor({pos.new(305,105,0x00ff00)}) => ERR "[string \"return pos.new(150,150,0xff0000):cmpMultiPosC...\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.gmatchUI({name={{150,150,0xff0000}}},90) => nil
pos.new(150,150,0xff0000):gmatchUI() => ERR "[string \"return pos.new(150,150,0xff0000):gmatchUI()\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
pos.new(150,150,0xff0000):gmatchUI(90) => ERR "[string \"return pos.new(150,150,0xff0000):gmatchUI(90)...\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
isColor(150,150,0xfd0000) => true
isColor(150,150,0xfb0000) => true
isColor(150,150,0xf90000) => true
isColor(150,150,0xf50000) => true
isColor(150,150,0xf20000) => true
isColor(150,150,0xf00000) => true
isColor(150,150,0xed0000) => false
multiColor({{150,150,0xfd0000}}) => true
multiColor({{150,150,0xfb0000}}) => true
multiColor({{150,150,0xf50000}}) => true
multiColor({{150,150,0xf00000}}) => true
multiColor({{150,150,0xed0000}}) => false
findColor(0xfd0000) => -1 , -1
findColor(0xfc0000) => -1 , -1
findColorFuzzy(0xfd0000) => -1 , -1
findMultiColorInRegionFuzzyByTable({{500,300,0xfd0000}}) => -1 , -1
findMultiColorInRegionFuzzyByTable({{500,300,0xf00000}}) => -1 , -1
findMultiColorInRegionFuzzyByTable({{500,300,0xe60000}}) => -1 , -1
findMultiColorInRegionFuzzy({0xffffff,"10|0|0x112233"},90,0,0,749,1333) => ERR "传入点色不正确"
findMultiColorInRegionFuzzy({{0,0,0xffffff},{10,0,0x112233}},90,0,0,749,1333) => ERR "传入点色不正确"
findMultiColorInRegionFuzzy({{500,300,0xffffff},{510,300,0x112233}},90,0,0,749,1333) => ERR "传入点色不正确"
findMultiColorInRegionFuzzy({0xffffff},90,0,0,749,1333) => 500 , 300
findMultiColorInRegionFuzzy({},90,0,0,749,1333) => ERR "传入点色不正确"
findMultiColorInRegionFuzzy({{0xffffff,0},{10,0,0x112233,0}},90,0,0,749,1333) => ERR "传入点色不正确"
findMultiColorInRegionFuzzy({0xffffff,{{10,0,0x112233}}},90,0,0,749,1333) => ERR "传入点色不正确"
findMultiColorInRegionFuzzy({0xffffff,10,0,0x112233},90,0,0,749,1333) => 500 , 300
pos.isUI({{150,150,0xf00000}}) => true
pos.isUI({{150,150,0xf00000}},95) => true
pos.isUI({{150,150,0xf00000}},94) => true
pos.isUI({{150,150,0xf00000}},96) => false
pos.isUI({{150,150,0xf50000}}) => true
pos.isUI({{150,150,0xf90000}}) => true
pos.isUI({{150,150,0xe60000}}) => true
pos.isUI({{150,150,0xe60000}},90) => true
pos.isUI({{150,150,0xff0000},{305,105,0xff0000}},90) => false
pos.isUI({{150,150,0xff0000},{305,105,0xff0000}},50) => true
pos.isUI({{150,150,0xff0000},{305,105,0xff0000}},51) => false
pos.isUI({}) => false
pos.isUI({5}) => ERR "bad argument #-1 to '?' (table expected, got number)"
pos.isUI({{150,150}}) => false
pos.isUI({pos.new(150,150,0xf00000)},95) => true
pos.isUI({pos.new(150,150,0xf00000)},96) => false
pos.isUI({pos.new(150,150,0xf00000)},0) => true
pos.isNotUI({{150,150,0xf00000}},95) => false
pos.isNotUI({{150,150,0xf00000}},96) => true
pos.isNotUI({{150,150,0xf00000}}) => false
pos.isNotUI({{150,150,0xff0000}}) => false
pos.isNotUI({{150,150,0xff0000},{305,105,0xff0000}},50) => false
pos.cmpMultiPosColor({{150,150,0xf00000}}) => 95
pos.cmpMultiPosColor({{150,150,0xf00000},{305,105,0x00ff00}}) => 97
pos.cmpMultiPosColor({{150,150,0xff0000},{305,105,0xff0000}}) => 50
pos.cmpMultiPosColor({{150,150,0xff0000},{305,105,0x00ff00},{305,105,0xff0000}}) => 66
pos.cmpMultiPosColor({}) => 0
pos.gmatchUI({{pos.new(150,150,0xff0000)}}) => 1
pos.gmatchUI({{pos.new(150,150,0xff0000)}},90) => 1
pos.gmatchUI({{pos.new(150,150,0x00ff00)},{pos.new(150,150,0xff0000)}},90) => 2
pos.gmatchUI({{pos.new(150,150,0xff0000),'name'},{pos.new(305,105,0x00ff00),'b'}},90) => ERR "bad argument #-1 to '?' (table expected, got string)"
pos.gmatchUI({{pos.new(150,150,0xff0000),pos.new(305,105,0x00ff00)}},90) => 1
pos.gmatchUI({{pos.new(150,150,0xff0000),pos.new(305,105,0xff0000)}},90) => nil
pos.gmatchUI({{pos.new(150,150,0xff0000),function(...) return 'cb', ... end}},90) => ERR "bad argument #-1 to '?' (table expected, got function)"
pos.gmatchUI({},90) => nil
]==]
local function same(x, y, c) local p = pos.new(x, y, c) return p + p end
local d = 0 for v in ('100 100 100 99 99 98 98 98 97 97 96 96 96 95 95 95 94 94 93 93 93 92 92 91 91 91 90 90 89 89 89 88 88 88 87 87 86 86 86 85 85 84 84 84 83 83 83 82 82 81 81 81 80 80 79 79 79 78 78 77 77 77 76 76 76 75 75 74 74 74 73 73 72 72 72 71 71 70 70 70 69 69 69 68 68 67 67 67 66 66 65 65 65 64 64 64 63 63 62 62 62 61 61 60 60 60 59 59 58 58 58 57 57 57 56 56 55 55 55 54 54 53 53 53 52 52 51 51 51 50 50 50 49 49 48 48 48 47 47 46 46 46 45 45 45 44 44 43 43 43 42 42 41 41 41 40 40 39 39 39 38 38 38 37 37 36 36 36 35 35 34 34 34 33 33 33 32 32 31 31 31 30 30 29 29 29 28 28 27 27 27 26 26 26 25 25 24 24 24 23 23 22 22 22 21 21 20 20 20 19 19 19 18 18 17 17 17 16 16 15 15 15 14 14 14 13 13 12 12 12 11 11 10 10 10 9 9 8 8 8 7 7 7 6 6 5 5 5 4 4 3 3 3 0 0 0'):gmatch('%d+') do assert(same(150, 150, (255 - d) << 16) == tonumber(v) and same(150, 150, 0xff0000 + d) == tonumber(v), d) d = d + 1 end assert(d == 256)
d = 0 for v in ('100 99 98 97 96 95 94 92 91 90 89 88 87 86 85 84 83 82 81 80 79 78 77 76 75 74 73 72 71 70 69 68 68 67 66 65 64 63 62 62 61 60 59 58 57 57 56 55 54 54 53 52 51 51 50 49 48 48 47 46 46 45 44 44 43 42 42 41 40 40 39 39 38 37 37 36 36 35 35 34 33 33 32 32 31 31 30 30 29 29 28 28 27 27 26 26 25 25 25 24 24 23 23 22 22 22 21 21 20 20 20 19 19 19 18 18 18 17 17 16 16 16 16 15 15 15 14 14 14 13 13 13 13 12 12 12 12 11 11 11 11 10 10 10 10 9 9 9 9 9 8 8 8 8 8 7 7 7 7 7 7 6 6 6 6 6 6 6 5 5 5 5 5 5 5 5 4 4 4 4 4 4 4 4 4 4 3 3 3 3 3 3 3 3 3 3 3 3 3 3 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0'):gmatch('%d+') do assert(same(150, 150, (255 - d) << 16 | d << 8 | d) == tonumber(v), d) d = d + 1 end assert(d == 256)
for r, g, b, v in ('44,78,53,46 19,0,46,76 90,2,54,52 5,47,8,78 69,74,80,37 14,19,71,64 71,6,39,60 4,31,46,72 1,23,33,79 69,3,6,71 16,47,85,52 70,67,86,37 26,66,89,44 81,71,46,41 89,50,29,47 79,65,49,43 59,46,55,50 8,50,86,53 54,52,19,59 87,30,22,54 3,46,69,60 88,26,46,49 84,52,21,50 82,42,2,57 38,40,52,58 67,28,27,59 25,88,73,43 80,5,33,59 76,60,85,37 4,56,24,70 26,60,71,50 5,57,7,75 51,51,60,50 73,42,11,58 75,80,52,40 37,57,81,46 64,83,79,36 46,73,85,40 80,58,54,43 74,62,20,50 8,89,80,44 80,3,47,56 87,55,7,51 56,37,50,55 68,22,40,57 29,60,7,67 20,33,90,53 9,80,72,48 3,69,39,62 58,53,11,59 78,61,10,52 68,51,14,56 25,47,69,55 32,13,15,79 83,81,38,40 33,20,7,79 40,40,41,60 39,49,31,61 21,53,10,71 60,20,63,54 72,7,34,61 82,76,85,33 5,10,42,79 75,43,55,47 0,35,45,72 38,68,65,47 46,17,15,73 87,57,65,39 27,78,27,56 38,48,48,57 10,30,56,67 45,22,41,64 39,27,51,61 81,12,3,65 45,12,39,67 0,51,17,75 65,6,35,64 81,2,1,68 55,30,80,48 83,68,37,43 40,79,67,44 5,33,89,56 47,73,26,53 7,63,39,63 11,18,51,72 51,19,11,72 68,85,18,46 12,75,20,63 14,40,51,65 3,33,28,77 41,74,17,56 17,80,50,52 16,36,32,71 43,44,5,68 82,56,24,49 43,16,43,66 55,84,37,46 73,6,22,64 2,20,62,70 54,24,5,71 83,65,79,36 9,83,68,49 60,9,13,71 2,52,57,62 7,44,23,74 32,87,39,50 76,51,33,50 23,33,39,68 45,36,60,55 17,0,85,63 23,83,59,48 11,2,52,76 79,62,61,41 2,64,22,69 60,72,67,41 83,14,63,49 31,90,24,52 65,23,58,53 14,69,4,69 74,86,4,47 69,18,87,46 38,30,90,50 90,18,61,47 60,20,34,62 83,80,16,44 59,73,30,49 32,13,29,74 57,78,52,44 24,2,31,80 28,77,26,57 33,55,45,57 30,2,76,62 29,2,3,87 90,62,24,45 34,55,14,65 50,24,87,49 80,57,10,52 19,23,89,56 72,48,0,59 12,77,77,47 39,19,41,67 85,49,44,46 70,78,46,42 74,77,18,47 8,21,73,64 22,71,7,65 19,61,64,54 29,81,88,41 27,62,45,57 28,75,31,56 14,24,50,70 56,18,9,71 9,89,87,42 55,73,74,41 74,81,4,49 56,12,76,53 64,31,46,55 38,61,36,56 35,88,8,56 81,25,83,43 22,40,16,73 73,5,35,61 82,14,34,56 78,70,16,48 62,53,6,59 66,19,19,64 51,83,51,44 7,31,21,79 43,66,19,58 51,56,45,52 44,78,86,39 61,60,0,59 5,52,15,74 40,40,85,48 56,11,48,61 63,78,67,40 83,38,60,45 44,45,0,69 66,89,67,37 85,50,33,48 40,3,21,77 36,64,82,45 36,70,43,53 52,19,83,51 47,76,4,57 4,48,82,55 72,41,29,54 42,85,75,40 43,60,74,46 19,55,33,64 53,5,36,67 74,41,9,58 65,77,80,37 18,39,8,77 11,86,84,44 15,90,42,52 6,71,83,48 36,23,78,55 20,66,47,57 3,85,11,64 37,47,16,66 73,31,58,49 83,6,45,55 72,24,84,45 81,36,79,41 75,51,78,40 26,57,59,54 19,3,83,62 7,24,58,69 54,28,53,56 66,65,10,54 83,47,41,47 50,40,47,56 4,21,72,66 89,11,17,59 77,87,68,35 65,23,35,59 34,42,38,62 26,50,63,55 84,13,0,64 46,80,65,43 57,72,21,52 7,32,62,65 55,37,83,46 36,35,4,74 54,22,0,73 32,87,23,53 67,30,66,49 15,56,26,67 79,50,39,48 79,6,29,61 53,63,11,58 75,71,43,43 46,35,81,49 39,71,26,56 43,35,48,59 44,67,45,51 68,44,75,44 44,59,41,54 70,47,1,60 19,36,7,78 49,89,71,39 60,74,51,44 13,29,86,57 3,69,67,54 30,22,11,78 78,66,78,37 32,44,31,64 17,89,0,62 58,69,48,47 60,89,85,34 68,47,83,41 48,16,66,57 9,29,5,84 4,33,74,62 72,63,5,54 84,51,72,40 72,83,26,44 13,10,25,83 14,69,3,69 63,38,1,65 57,15,48,60 49,64,65,46 25,73,4,64 31,78,37,53 15,59,9,70 21,53,61,56 3,34,53,69 29,47,63,55 54,61,41,51 58,33,80,47 59,0,4,76 17,49,68,56 83,75,50,39 87,16,37,54 33,32,6,75 43,53,59,52 13,56,3,74 67,85,51,40 40,49,21,63 82,16,55,51 71,76,55,41 76,3,14,66 53,86,90,35 13,82,16,61 51,25,48,59 58,68,10,55 27,82,66,46 30,58,61,53 81,7,20,62 12,90,36,54 68,70,22,50 33,55,25,62 48,18,20,70 47,32,11,69 64,84,37,44 21,52,14,70 31,79,5,60 7,19,64,68 69,10,72,51 89,22,71,44 35,0,50,70 57,33,15,64 82,81,34,41 11,38,67,61 23,11,60,67 60,33,22,62 75,64,10,52 81,72,29,44 54,50,40,54 35,48,63,54 15,83,63,49 66,49,6,59 81,41,88,39 25,52,36,62 1,76,47,58 62,46,80,44 84,30,54,48 4,20,35,79 34,75,86,42 74,19,44,55 46,34,37,62 18,10,87,60 25,1,37,77 22,26,90,54 58,28,76,49 15,0,31,83 5,84,62,51 59,89,83,35 4,32,67,64 0,15,87,63 44,62,31,56 82,81,41,40 78,15,42,55 24,37,68,58 24,5,6,87 9,20,6,87 41,25,0,76 12,85,89,42 4,90,31,57 71,90,47,39 68,44,18,57 8,35,8,82 49,22,24,68 0,47,62,63 69,72,67,40 75,81,88,33 82,31,22,55 82,43,17,54 81,48,16,53 22,29,16,77 69,6,60,55 88,14,4,62 5,63,27,67 30,64,74,48 1,42,55,66 68,27,46,55 65,18,78,49 88,10,30,56 15,1,79,65 32,23,17,75 48,2,24,74 17,90,38,52 22,5,11,86 49,35,75,50 33,36,27,68 89,14,55,49 44,79,74,42 31,77,85,42 62,2,86,51 51,34,19,65 69,83,21,46 2,10,21,88 41,32,26,67 52,82,61,42 37,25,6,76 65,23,20,63 29,68,9,63 12,9,87,61 6,72,90,46 2,32,33,76 22,10,25,80 43,13,35,69 64,54,68,44 0,15,59,73 61,53,84,41 68,27,17,62 89,56,86,35 8,69,4,70 4,76,77,49 3,78,18,65 37,9,29,74 62,53,42,51 7,27,6,85 75,28,21,58 44,89,75,39 38,66,11,61 55,64,68,44 50,72,46,48 55,77,31,49'):gmatch('(%d+),(%d+),(%d+),(%d+)') do assert(same(150, 150, (255 - tonumber(r)) << 16 | tonumber(g) << 8 | tonumber(b)) == tonumber(v)) end
assert(#wrong == 0, table.concat(wrong, '\n'))
