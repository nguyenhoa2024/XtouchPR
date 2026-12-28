-- What the original (XXTouch 1.3.8) answered to these calls, recorded on 2026-12-23; "?" = executed but not compared (random, time, device, or a message of Lua 5.4 itself).
-- The three texts of memoryRead, memorySearch, memoryWrite came in English that day; the original says them in the language of its interface (Vietnamese on 28 Dec 2026), so do the lines below.
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR')) end
  return tostring(v) end
local function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
local wrong = {}
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) if want ~= '?' and got ~= want then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
TMP = file.currentdir() .. '/'
do local f = io.open(TMP .. 'ts_a.txt', 'wb') f:write('line1\nline2\r\n\nline4') f:close() end
check [==[
intToRgb(0x123456) => 18 , 52 , 86
intToRgb('0x123456') => 18 , 52 , 86
intToRgb('1193046') => 18 , 52 , 86
intToRgb() => ERR "bad argument #1 to '?' (number expected, got no value)"
intToRgb('zz') => ERR "bad argument #1 to '?' (number expected, got string)"
intToRgb(-1) => 0 , 0 , 255
intToRgb(0x1123456) => 274 , 52 , 86
intToRgb(1.5) => 0 , 0 , f:1.5
intToRgb({}) => ERR "bad argument #1 to '?' (number expected, got table)"
rgbToInt(0x12,0x34,0x56) => 1193046
rgbToInt(300,-1,1.5) => f:19660545.5
rgbToInt(1,2) => ERR "bad argument #3 to '?' (number expected, got no value)"
rgbToInt() => ERR "bad argument #1 to '?' (number expected, got no value)"
rgbToInt('1','2','3') => 66051
rgbToInt('a','2','3') => ERR "bad argument #1 to '?' (number expected, got string)"
md5String('abc') => "900150983cd24fb0d6963f7d28e17f72"
md5String(12) => "c20ad4d76fe97759aa27a0c99bff6710"
md5File(TMP..'ts_a.txt') => "028e20cb2b27976b639454c47a80e2db"
md5File('/no/such') => ""
sha1File(TMP..'ts_a.txt') => "da56071b23cfa4d3cba4b9e535a7a4734c781dd2"
sha1File('/no/such') => ""
sha256File(TMP..'ts_a.txt') => "258db19df3490259e2c26a6c96dd62fee626e4d5e3b4d3e340c81b44ff150703"
sha256File('/no/such') => ""
sha512File(TMP..'ts_a.txt') => "93002c9c4859b5021464c46eab0e6e40df82b3b1d4068e6ebd30960a408f5c64b2fdab1eaaf9f119acbb421545460958a3fc297603299428cb55c8853dac9c58"
crc32File(TMP..'ts_a.txt') => 1935385857
crc32File('/no/such') => 0
jsonEncode({1,2,3}) => "[1,2,3]"
jsonEncode({a=1}) => "{\"a\":1}"
jsonEncode({}) => "{}"
jsonEncode('x') => "\"x\""
jsonDecode() => ERR "bad argument #1(json) to 'json.decode' (string expected, got no value)"
jsonDecode('12') => 12
strSplit('a,b,c',',') => {1="a", 2="b", 3="c"}
strSplit('a,b,,c',',') => {1="a", 2="b", 3="", 4="c"}
strSplit('a.b.c','.') => {1="a", 2="b", 3="c"}
strSplit('a b c') => {1="a b c"}
strSplit('abc','') => ERR "bad argument #1 to 'split' (separator cannot be empty)"
strSplit('',',') => {1=""}
strSplit() => ERR "bad argument #1 to '?' (string expected, got no value)"
strSplit('a,b',nil) => {1="a,b"}
strSplit(123,2) => {1="1", 2="3"}
strSplit('a--b--c','--') => {1="a", 2="b", 3="c"}
strSplit('a%d1b','%d') => {1="a", 2="1b"}
strSplit('a,b,',',') => {1="a", 2="b", 3=""}
strSplit('a,b,c',',',2) => {1="b", 2="c"}
strSplit('a,b,c',',',1) => {1="a", 2="b", 3="c"}
strSplit(',',',') => {1="", 2=""}
getStrNum('abc123def') => 9
getStrNum('a1b2c3') => 6
getStrNum('12.5') => 4
getStrNum('') => 0
getStrNum('abc') => 3
getStrNum(55) => 2
getStrNum('-12a-3') => 6
deepCopyTable({1,{2,3},a={b=1}}) => {1=1, 2={1=2, 2=3}, a={b=1}}
deepCopyTable() => ERR "bad argument #1 to '?' (table expected, got no value)"
deepCopyTable(5) => ERR "bad argument #1 to '?' (table expected, got integer)"
deepCopyTable('x') => ERR "bad argument #1 to '?' (table expected, got string)"
checkTable({1,2}) => false
checkTable() => ERR "bad argument #1 to '?' (table expected, got no value)"
checkTable({a=1}) => false
checkTable('x') => ERR "bad argument #1 to '?' (table expected, got string)"
checkTable({}) => false
checkTable({{1},{2}}) => false
checkTable({1,2},{1,2}) => false
checkTable('{"a":1}') => ERR "bad argument #1 to '?' (table expected, got string)"
isDay() => ERR "bad argument #1 to '?' (table expected, got no value)"
isDay(1) => ERR "bad argument #1 to '?' (table expected, got integer)"
isDay(6,18) => ERR "bad argument #1 to '?' (table expected, got integer)"
isDay('a') => ERR "bad argument #1 to '?' (table expected, got string)"
isFileExist(TMP..'ts_a.txt') => true
isFileExist(TMP) => true
isFileExist('/no/such') => false
isFileExist() => ERR "bad argument #1 to '?' (string expected, got no value)"
isFileExist(5) => false
readFile(TMP..'ts_a.txt') => {1="line1", 2="line2\13", 3="", 4="line4"}
readFile('/no/such') => nil
readFile() => ERR "bad argument #1 to '?' (string expected, got no value)"
readFile(TMP) => ERR "Is a directory"
readFileString(TMP..'ts_a.txt') => "line1\nline2\13\n\nline4"
readFileString('/no/such') => nil
readFileString() => ERR "bad argument #1 to '?' (string expected, got no value)"
readFileString(TMP) => nil
writeFileString(TMP..'ts_b.txt','hello') => true
readFileString(TMP..'ts_b.txt') => "hello"
writeFileString(TMP..'ts_b.txt','more') => true
readFileString(TMP..'ts_b.txt') => "more"
writeFileString(TMP..'ts_b.txt','over','w') => true
readFileString(TMP..'ts_b.txt') => "over"
writeFileString(TMP..'ts_b.txt','more','a') => true
readFileString(TMP..'ts_b.txt') => "more"
writeFileString(TMP..'ts_b.txt','m1','a',1) => true
readFileString(TMP..'ts_b.txt') => "m1"
writeFileString(TMP..'ts_b.txt','m2','a',0) => true
readFileString(TMP..'ts_b.txt') => "m2"
writeFileString(TMP..'ts_b.txt',12) => true
readFileString(TMP..'ts_b.txt') => "12"
writeFileString(TMP..'ts_b.txt') => ERR "bad argument #2 to '?' (string expected, got no value)"
readFileString(TMP..'ts_b.txt') => "12"
writeFileString('/no/such/x','a') => false
writeFileString() => ERR "bad argument #1 to '?' (string expected, got no value)"
writeFile(TMP..'ts_c.txt',{'x','y','z'}) => true
readFileString(TMP..'ts_c.txt') => "x\13\ny\13\nz"
writeFile(TMP..'ts_c.txt',{'x2','y'}) => true
readFileString(TMP..'ts_c.txt') => "x2\13\ny"
writeFile(TMP..'ts_c.txt',{'x3','y'},'w') => true
readFileString(TMP..'ts_c.txt') => "x3\13\ny"
writeFile(TMP..'ts_c.txt',{'x4','y'},'a') => true
readFileString(TMP..'ts_c.txt') => "x4\13\ny"
writeFile(TMP..'ts_c.txt',{'x5','y'},'w',1) => true
readFileString(TMP..'ts_c.txt') => "x5\13\ny"
writeFile(TMP..'ts_c.txt',{'x6','y'},'w',0) => true
readFileString(TMP..'ts_c.txt') => "x6\13\ny"
writeFile(TMP..'ts_c.txt',{1,true,2.5},'w') => ERR "invalid value (boolean) at index 2 in table for 'concat'"
readFileString(TMP..'ts_c.txt') => ""
writeFile(TMP..'ts_c.txt',{}) => true
writeFile(TMP..'ts_c.txt','abc') => ERR "bad argument #2 to '?' (table expected, got string)"
readFileString(TMP..'ts_c.txt') => ""
writeFile('/no/such/x',{'a'}) => false
writeFile() => ERR "bad argument #1 to '?' (string expected, got no value)"
writeFile(TMP..'ts_c.txt') => ERR "bad argument #2 to '?' (table expected, got no value)"
readFile(TMP..'ts_c.txt') => {}
plistWrite(TMP..'ts_p.plist',{a=1,b={1,2},c='x'}) => true
plistRead(TMP..'ts_p.plist') => {a=1, b={1=1, 2=2}MT, c="x"}
plistRead('/no/such') => nil , "plist.read: file not found."
plistRead(TMP..'ts_a.txt') => nil
plistWrite('/no/such/x',{a=1}) => false
plistWrite() => ERR "bad argument #1(file_name) to 'plist.write' (string expected, got no value)"
plistWrite(TMP..'ts_p.plist') => ERR "bad argument #2(table) to 'plist.write' (table expected, got no value)"
plistWrite(TMP..'ts_p.plist','x') => ERR "bad argument #2(table) to 'plist.write' (table expected, got string)"
delFile(TMP..'ts_p.plist') => (none)
delFile(TMP..'ts_p.plist') => (none)
delFile(TMP..'ts_b.txt') => (none)
delFile(TMP..'ts_c.txt') => (none)
delFile() => ERR "bad argument #1 to '?' (string expected, got no value)"
delFile('/no/such') => (none)
delFile(TMP..'ts_none/') => (none)
readFile('ts_none.txt') => nil
whoAmI() => 0
deviceIsAuth() => 1
checkScriptAuth() => "lua"
getOSType() => "ios"
mSleep(1) => (none)
mSleep() => ERR "bad argument #1(millisecond) to 'sys.msleep' (number expected, got no value)"
mSleep('5') => (none)
mSleep('a') => ERR "bad argument #1(millisecond) to 'sys.msleep' (number expected, got string)"
mSleep(-5) => (none)
mSleep(1.7) => (none)
mSleep(nil) => ERR "bad argument #1(millisecond) to 'sys.msleep' (number expected, got nil)"
luaExitIfCall() => (none)
memoryRead() => ERR "app.mem_read đã bị xóa vì lý do chính sách"
memorySearch() => ERR "app.mem_find đã bị xóa vì lý do chính sách"
memoryWrite() => ERR "app.mem_write đã bị xóa vì lý do chính sách"
]==]
os.remove(TMP .. 'ts_a.txt')
p = pos.new(10, 20, 0x112233) q = pos.new(13, 24, 0x112233) c = color.new(0x123456)
check [==[
pos.new() => ERR "[string \"return pos.new()\"]:1: bad argument #1 to 'new' (number expected, got userdata)"
pos.new(1) => ERR "[string \"return pos.new(1)\"]:1: bad argument #2 to 'new' (number expected, got userdata)"
pos.new(1,2) => ERR "[string \"return pos.new(1,2)\"]:1: bad argument #3 to 'new' (number expected, got userdata)"
pos.new(1.5,2.5,3) => ERR "[string \"return pos.new(1.5,2.5,3)\"]:1: bad argument #1 to 'new' (number has no integer representation)"
pos.new('a',2,3) => ERR "[string \"return pos.new('a',2,3)\"]:1: bad argument #1 to 'new' (number expected, got string)"
pos.new({1,2,3}) => ERR "[string \"return pos.new({1,2,3})\"]:1: bad argument #1 to 'new' (number expected, got table)"
pos.new({x=1,y=2,c=3}) => ERR "[string \"return pos.new({x=1,y=2,c=3})\"]:1: bad argument #1 to 'new' (number expected, got table)"
pos.new(p) => ERR "[string \"return pos.new(p)\"]:1: bad argument #1 to 'new' (number expected, got pos{method})"
pos.new(nil,nil,nil) => ERR "[string \"return pos.new(nil,nil,nil)\"]:1: bad argument #1 to 'new' (number expected, got nil)"
pos() => ERR "[string \"return pos()\"]:1: bad argument #2 to 'pos' (number expected, got nil)"
pos.is(p) => true
pos.is({}) => false
pos.is() => false
pos.is(c) => false
pos.unpack(p) => 10 , 20 , 1122867
p:unpack() => 10 , 20 , 1122867
pos.unpack() => ERR "[string \"return pos.unpack()\"]:1: bad argument #1 to 'unpack' (pos expected)"
pos.unpack({1,2,3}) => ERR "[string \"return pos.unpack({1,2,3})\"]:1: bad argument #1 to 'unpack' (pos expected)"
p.x => 10
p.y => 20
p.c => 1122867
p.color => ERR "[string \"return p.color\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
p[1] => ERR "[string \"return p[1]\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
p[2] => ERR "[string \"return p[2]\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
p[3] => ERR "[string \"return p[3]\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
p.r => 17
p.g => 34
p.b => 51
p.foo => ERR "[string \"return p.foo\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
p.click == pos.click => true
(function() p.x = 5 return p.x, p end)() => ?
(function() p[2] = 7 return p.y, p end)() => ERR "[string \"return (function() p[2] = 7 return p.y, p end...\"]:1: bad argument #2 to '__newindex' (x/y/r/g/b/c expected)"
(function() p.color = 9 return p.color, p.c, p end)() => ERR "[string \"return (function() p.color = 9 return p.color...\"]:1: bad argument #2 to '__newindex' (x/y/r/g/b/c expected)"
(function() p.foo = 1 return p.foo end)() => ERR "[string \"return (function() p.foo = 1 return p.foo end...\"]:1: bad argument #2 to '__newindex' (x/y/r/g/b/c expected)"
(function() p.x = 'a' return p.x end)() => ERR "[string \"return (function() p.x = 'a' return p.x end)(...\"]:1: bad argument #3 to '__newindex' (number expected, got string)"
(function() p.x, p.y, p.color = 10, 20, 0x112233 return p end)() => ERR "[string \"return (function() p.x, p.y, p.color = 10, 20...\"]:1: bad argument #2 to '__newindex' (x/y/r/g/b/c expected)"
p ^ 2 => ERR "[string \"return p ^ 2\"]:1: bad argument #2 to '__pow' (pos expected)"
#p => {1=5, 2=20, 3=1122867, c=1122867, x=5, y=20}
p == q => false
p == pos.new(10,20,0x112233) => false
p == pos.new(10,20,0x112234) => false
p < q => false
p <= q => true
p > q => false
p .. 'x' => ERR "[string \"return p .. 'x'\"]:1: bad argument #2 to '__concat' (pos expected)"
'x' .. p => ERR "[string \"return 'x' .. p\"]:1: bad argument #1 to '__concat' (pos expected)"
p .. q => f:8.9442719099992
p + {1,2} => ERR "[string \"return p + {1,2}\"]:1: bad argument #2 to '__add' (number expected, got table)"
p:angle_between(q) => f:-26.565051176992
pos.angleBetween(p,q) => f:-26.565051176992
pos.angle_between(p, 13, 24) => ERR "[string \"return pos.angle_between(p, 13, 24)\"]:1: bad argument #2 to 'angle_between' (pos expected)"
q:angle_between(p) => f:153.43494882242
p:angle_between(p) => f:0.0
p:angle_between() => ERR "[string \"return p:angle_between()\"]:1: bad argument #1 to 'angle_between' (pos expected)"
p:distance_between(q) => f:8.9442719099992
pos.distanceBetween(p,q) => f:8.9442719099992
p:distance_between() => ERR "[string \"return p:distance_between()\"]:1: bad argument #1 to 'distance_between' (pos expected)"
p:distance_between(13,24) => ERR "[string \"return p:distance_between(13,24)\"]:1: bad argument #1 to 'distance_between' (pos expected)"
p:polar_projection() => ERR "[string \"return p:polar_projection()\"]:1: bad argument #1 to 'polar_projection' (number expected, got no value)"
p:polar_projection(1) => ERR "[string \"return p:polar_projection(1)\"]:1: bad argument #2 to 'polar_projection' (number expected, got no value)"
p:polar_projection('a', 1) => ERR "[string \"return p:polar_projection('a', 1)\"]:1: bad argument #1 to 'polar_projection' (number expected, got string)"
(function() local t = {} for k, v in pairs(p) do t[k] = v end return t end)() => ?
color.new('red') => ERR "[string \"return color.new('red')\"]:1: bad argument #1 to 'new' (number expected, got string)"
color.new(1.5) => ERR "[string \"return color.new(1.5)\"]:1: bad argument #1 to 'new' (number has no integer representation)"
color.new({1,2,3}) => ERR "[string \"return color.new({1,2,3})\"]:1: bad argument #1 to 'new' (number expected, got table)"
color.new({r=1,g=2,b=3}) => ERR "[string \"return color.new({r=1,g=2,b=3})\"]:1: bad argument #1 to 'new' (number expected, got table)"
color.new(nil) => ERR "[string \"return color.new(nil)\"]:1: bad argument #1 to 'new' (number expected, got nil)"
color.new(c) => ERR "[string \"return color.new(c)\"]:1: bad argument #1 to 'new' (number expected, got color{method})"
color.is(c) => true
color.is(5) => false
color.is() => false
color.is(p) => false
c.r => 18
c.g => 52
c.b => 86
c.a => ERR "[string \"return c.a\"]:1: bad argument #2 to '__index' (r/g/b/c/x expected)"
c.color => ERR "[string \"return c.color\"]:1: bad argument #2 to '__index' (r/g/b/c/x expected)"
c[1] => ERR "[string \"return c[1]\"]:1: bad argument #2 to '__index' (r/g/b/c/x expected)"
c.foo => ERR "[string \"return c.foo\"]:1: bad argument #2 to '__index' (r/g/b/c/x expected)"
c + 1 => 1193047
c + c => 2386092
c - 1 => 1193045
c == color.new(0x123456) => true
c == 0x123456 => false
#c => 1193046
-c => 4293774250
c() => 1193046
c(1) => 1193046
tonumber(c) => nil
('%d'):format(c) => ERR "[string \"return ('%d'):format(c)\"]:1: bad argument #1 to 'format' (number expected, got color{method})"
('%06x'):format(c) => ERR "[string \"return ('%06x'):format(c)\"]:1: bad argument #1 to 'format' (number expected, got color{method})"
(function() c.r = 1 return c.r, c end)() => ?
(function() c.b = 1 return c.r, c end)() => ?
(function() c.foo = 1 return c.foo end)() => ERR "[string \"return (function() c.foo = 1 return c.foo end...\"]:1: bad argument #2 to '__newindex' (r/g/b/c/x expected)"
math.type(c) => nil
functor(function(a) return a end) => {}MT
functor() => ERR "bad argument #1 to '?' (function expected, got no value)"
functor(5) => ERR "bad argument #1 to '?' (function expected, got number)"
functor{} => ERR "bad argument #1 to '?' (function expected, got table)"
functor('x') => ERR "bad argument #1 to '?' (function expected, got string)"
]==]
function screen.get_color() return 0 end                                     -- the screen was black
p = pos.new(5, 20, 0x112233) q = pos.new(13, 24, 0x112233) c = color.new(0x123456)
check [==[
p+0 => 32
p+1 => 33
p+2 => 33
p+3 => 34
p+10 => 37
p+100 => 82
p+0x112233 => 561466
p+0xffffff => 8388640
p+q => 65
q+p => 65
q+1 => 33
pos.new(100,200,5)+1 => 49
pos.new(100,200,5)+2 => 50
pos.new(100,200,5)+7 => 52
pos.new(100,200,0)+0xffffff => 8388657
pos.new(100,200,0)+pos.new(1,1,0) => 100
pos.new(100,200,0)+pos.new(3,5,0xffffff) => 50
pos.new(1,0,0)+5 => 52
pos.new(0,1,0)+5 => 52
pos.new(7,3,0)+5 => 52
pos.new(7,3,0)+(-5) => 47
p^q => f:-26.565051176992
q^p => f:153.43494882242
pos.new(0,0,0)^pos.new(3,5,0) => f:-59.036243467735
pos.new(0,0,1)^pos.new(3,5,2) => f:-59.036243467735
p%q => ERR "[string \"return p%q\"]:1: bad argument #2 to '__mod' (number expected, got pos{method})"
p%(-3) => pos (5, 20, 0x112233)
p%1.5 => pos (6, 20, 0x112233)
p%'2' => pos (7, 20, 0x112233)
3%p => ERR "[string \"return 3%p\"]:1: bad argument #1 to '__mod' (pos expected)"
p%{} => ERR "[string \"return p%{}\"]:1: bad argument #2 to '__mod' (number expected, got table)"
p%10000 => pos (10005, 20, 0x112233)
#pos.new(1,2,3) => {1=1, 2=2, 3=3, c=3, x=1, y=2}
p<q => false
q<p => false
p<pos.new(5,20,0x112234) => false
pos.new(5,20,0x112232)<p => false
p<pos.new(4,30,1) => false
pos.new(4,30,1)<p => false
p<pos.new(6,10,1) => false
pos.new(6,10,1)<p => false
p<5 => ERR "[string \"return p<5\"]:1: bad argument #2 to '__lt' (pos expected)"
pos.new(-5,-6,-7) => pos (5, 6, 0x000007)
pos.new(70000,70001,0x1ffffff) => pos (70000, 70001, 0x1ffffff)
pos.new(2^40|0,1,2) => pos (0, 1, 0x000002)
pos.new(1,2,0x1000000) => pos (1, 2, 0x1000000)
pos.new(1,2,0x1000000).c => 16777216
pos.new(1,2,-1).c => 1
pos(1,2) => pos (1, 2, 0x000000)
pos(1) => ERR "[string \"return pos(1)\"]:1: bad argument #3 to 'pos' (number expected, got nil)"
pos(1,2,3,4) => pos (1, 2, 0x000003)
pos('a') => ERR "[string \"return pos('a')\"]:1: bad argument #2 to 'pos' (number expected, got string)"
p:is() => ERR "[string \"return p:is()\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
p.new => ERR "[string \"return p.new\"]:1: bad argument #2 to '__index' (x/y/r/g/b/c expected)"
(function() local a=pos.new(5,20,0x112233) a.r=1 a.g=300 a.b=-1 return a, a.c, a.r, a.g, a.b end)() => pos (5, 20, 0x012c01) , 76801 , 1 , 44 , 1
(function() local a=pos.new(5,20,0x112233) a.c=0x445566 return a, a.c, a.r end)() => pos (5, 20, 0x445566) , 4478310 , 68
(function() local a=pos.new(5,20,0x112233) a.c=color.new(5) return a end)() => ERR "[string \"return (function() local a=pos.new(5,20,0x112...\"]:1: bad argument #3 to '__newindex' (number expected, got color{method})"
(function() local a=pos.new(5,20,0x112233) a.x=-3 return a, a.x end)() => pos (3, 20, 0x112233) , 3
(function() local a=pos.new(5,20,0x112233) a.x=1.5 return a, a.x end)() => ERR "[string \"return (function() local a=pos.new(5,20,0x112...\"]:1: bad argument #3 to '__newindex' (number has no integer representation)"
rawequal(p,p) => true
p==p => true
tostring(p) => "pos (5, 20, 0x112233)"
p:polar_projection(0,10.5) => pos (15, 20, 0x112233)
p:polar_projection(30.5,100) => pos (91, 30, 0x112233)
p:polar_projection(-90,100) => pos (4, 120, 0x112233)
p:polar_projection(450,100) => pos (4, 80, 0x112233)
p:polar_projection(90,100) => pos (4, 80, 0x112233)
p:polar_projection(90,-100) => pos (5, 120, 0x112233)
p:polar_projection(1,1).c => 1122867
p:angle_between(pos.new(5,10,0)) => f:89.999999999708
p:angle_between(pos.new(5,30,0)) => f:-89.999999999708
p:angle_between(pos.new(0,20,0)) => f:179.99999999942
p:angle_between(pos.new(0,21,0)) => f:-168.69006752543
color.new() => color (0x000000)(0x00, 0x00, 0x00)
color.new(1) => color (0x000001)(0x00, 0x00, 0x01)
color.new(1,2,3) => color (0x010203)(0x01, 0x02, 0x03)
color.new(1,2) => ERR "[string \"return color.new(1,2)\"]:1: bad argument #3 to 'new' (number expected, got userdata)"
color.new(300,2,3) => color (0x2c0203)(0x2c, 0x02, 0x03)
color.new(-1,2,3) => color (0x010203)(0x01, 0x02, 0x03)
color.new('0x123456') => color (0x123456)(0x12, 0x34, 0x56)
color.new(-1) => color (0x000001)(0x00, 0x00, 0x01)
color.new(0x1ffffffff) => color (0x000001)(0x00, 0x00, 0x01)
color.new(0xff123456) => color (0xedcbaa)(0xed, 0xcb, 0xaa)
color(0x112233) => color (0x112233)(0x11, 0x22, 0x33)
color(1,2,3) => color (0x010203)(0x01, 0x02, 0x03)
color() => color (0x000000)(0x00, 0x00, 0x00)
color('a') => ERR "[string \"return color('a')\"]:1: bad argument #2 to 'color' (number expected, got string)"
c.x => "123456"
c.c => 1193046
c.r => 18
c.new => ERR "[string \"return c.new\"]:1: bad argument #2 to '__index' (r/g/b/c/x expected)"
c.is => ERR "[string \"return c.is\"]:1: bad argument #2 to '__index' (r/g/b/c/x expected)"
(function() local c=color.new(5) c.c=0x445566 return c end)() => color (0x445566)(0x44, 0x55, 0x66)
(function() local c=color.new(5) c.x=0x445566 return c end)() => color (0x478310)(0x47, 0x83, 0x10)
(function() local c=color.new(5) c.x='0x445566' return c end)() => color (0x445566)(0x44, 0x55, 0x66)
(function() local c=color.new(5) c.r=300 return c end)() => color (0x2c0005)(0x2c, 0x00, 0x05)
(function() local c=color.new(5) c.g=-1 return c end)() => color (0x00ff05)(0x00, 0xff, 0x05)
(function() local c=color.new(5) c.r='a' return c end)() => ERR "[string \"return (function() local c=color.new(5) c.r='...\"]:1: bad argument #3 to '__newindex' (number expected, got string)"
c + 1 => 1193047
1 + c => ERR "[string \"return 1 + c\"]:1: bad argument #1 to '__add' (color{method} expected, got number)"
c - 1 => 1193045
1 - c => ERR "[string \"return 1 - c\"]:1: bad argument #1 to '__sub' (color{method} expected, got number)"
c * 2 => 2386092
c / 2 => 596523
c // 2 => 596523
c ^ 2 => 1423358758116
c & 0xff => 86
c | 1 => 1193047
c ~ 1 => 1193047
~c => 4293774249
c << 4 => 19088736
c >> 4 => 74565
c << 16 => 78187462656
2 / c => ERR "[string \"return 2 / c\"]:1: bad argument #1 to '__div' (color{method} expected, got number)"
2 // c => ERR "[string \"return 2 // c\"]:1: bad argument #1 to '__idiv' (color{method} expected, got number)"
c / 0 => 0
c // 0 => 0
c - color.new(0x223456) => -1048576
c + 'a' => ERR "[string \"return c + 'a'\"]:1: bad argument #2 to '__add' (number expected, got string)"
c + '1' => 1193047
c + 1.5 => ERR "[string \"return c + 1.5\"]:1: bad argument #2 to '__add' (number has no integer representation)"
c + {} => ERR "[string \"return c + {}\"]:1: bad argument #2 to '__add' (number expected, got table)"
c == color.new(1) => false
c() == 0x123456 => true
tostring(color.new(0x000001)) => "color (0x000001)(0x00, 0x00, 0x01)"
tostring(pos.new(1,2,0x000001)) => "pos (1, 2, 0x000001)"
getmetatable(p).__name => "pos{method}"
getmetatable(c).__name => "color{method}"
type(getmetatable(p).__index) => "function"
color.__index == color => true
getmetatable(color).__index == getmetatable(color) => true
debug.getinfo(getmetatable(c).__index,'S').what => "C"
functor.argth[1] => nil
functor.argth.n => nil
functor.placeholders() => ERR "bad argument #1 to '?' (number expected, got no value)"
functor.is(functor(type)) => true
functor.is(print) => true
functor.is() => nil
functor.is({}) => nil
functor.bind(math.max, 1, 2)() => 2
functor.bind(math.max, 1, 2)(5) => 2
functor(function(...) return select('#',...) end)() => 1
functor(function(...) return select('#',...) end)(1,2) => 3
functor(function(...) return ... end)(1,2) => {}MT , 1 , 2
functor(math.max)(1,2) => ERR "attempt to compare table with number"
functor(math.max) => {}MT
functor(math.max).bind => nil
functor(math.max).print == print => true
functor(function(a,b,c) return a,b,c end):bind(1) => ERR "[string \"return functor(function(a,b,c) return a,b,c e...\"]:1: attempt to call a nil value (method 'bind')"
functor.bind(function(a,b,c) return a,b,c end, functor.argth[2], functor.argth[1])(7,8) => nil , nil , nil
strSplit('a,b,c,d', ',', 3) => {1="c", 2="d"}
strSplit('a,b,c,d', ',', 4) => {1="d"}
strSplit('a,b,c,d', ',', 5) => {}
strSplit('a,b,c,d', ',', 9) => {}
strSplit('a,b,c,d', ',', -1) => {3="a", 4="b", 5="c", 6="d"}
strSplit('a,b,c,d', ',', 'x') => ERR "bad argument #3 to '?' (opt.number expected, got string)"
strSplit('a,b,c,d', ',', 1.5) => ERR "bad argument #2 to '?' (number has no integer representation)"
strSplit(nil, ',') => ERR "bad argument #1 to '?' (string expected, got nil)"
strSplit({}, ',') => ERR "bad argument #1 to '?' (string expected, got table)"
strSplit('a', {}) => ERR "bad argument #2 to '?' (opt.string expected, got table)"
deepCopyTable(1.5) => ERR "bad argument #1 to '?' (table expected, got float)"
deepCopyTable(true) => ERR "bad argument #1 to '?' (table expected, got boolean)"
deepCopyTable(nil) => ERR "bad argument #1 to '?' (table expected, got nil)"
readFile(nil) => ERR "bad argument #1 to '?' (string expected, got nil)"
readFile({}) => ERR "bad argument #1 to '?' (string expected, got table)"
writeFileString(nil,'a') => ERR "bad argument #1 to '?' (string expected, got nil)"
writeFileString('/x',nil) => ERR "bad argument #2 to '?' (string expected, got nil)"
writeFileString('/x',{}) => ERR "bad argument #2 to '?' (string expected, got table)"
rgbToInt(1,nil,2) => ERR "bad argument #2 to '?' (number expected, got nil)"
rgbToInt(1,2,3,4) => 66051
rgbToInt(-1,0,0) => -65536
rgbToInt(1.0,2.0,3.0) => f:66051.0
intToRgb('1.5') => 0 , 0 , f:1.5
intToRgb(1.0) => 0 , 0 , f:1.0
intToRgb(nil) => ERR "bad argument #1 to '?' (number expected, got nil)"
intToRgb(true) => ERR "bad argument #1 to '?' (number expected, got boolean)"
checkTable({['1']={}}) => false
checkTable(nil) => ERR "bad argument #1 to '?' (table expected, got nil)"
checkTable({{x=1,y=2}}) => false
checkTable({{1,2,3}}) => false
checkTable({{1,2,0xffffff}}) => false
checkTable({1,2},2) => false
checkTable({a=1},'a') => false
isDay({}) => nil
isDay({1}) => nil
isDay({6,18}) => nil
isDay({hour=5}) => nil
isDay({year=2020,month=2,day=30}) => 1583038800
isDay({year=2020,month=2,day=29}) => 1582952400
isDay({2020,2,29}) => nil
isDay({y=2020,m=2,d=29}) => nil
isDay({'2020','2','30'}) => nil
]==]
assert(#wrong == 0, table.concat(wrong, '\n'))
