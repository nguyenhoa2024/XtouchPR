-- Functions of TouchSprite scripts, paths and pointers: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_matrix_d'
do local S0 = S function S(v, d) if type(v) == 'string' then v = v:gsub('/private' .. D:gsub('%p', '%%%0'), '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>') end return S0(v, d) end end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function put(p, s) local f = assert(io.open(p, 'w')) f:write(s) f:close() return p end
function get(p) local f = io.open(p) if not f then return nil end local s = f:read('a') f:close() return s end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
px = require 'posix'
lfs.mkdir(D) put(D .. '/a.txt', 'hello\nworld\n')
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
path_add_component('/a/b', 'c'), path_add_component('/a/b/', '/c'), path_add_component('', 'c') => "/a/b/c" , "/a/b/c" , "c"
(path_add_component('/a')) => ERR "[string \"return (path_add_component('/a'))\"]:1: bad argument #2 to 'path_add_component' (string expected, got no value)"
(path_add_component()) => ERR "[string \"return (path_add_component())\"]:1: bad argument #1 to 'path_add_component' (string expected, got no value)"
path_by_appending_path_component('/a/b', 'c') => "/a/b/c"
(path_by_appending_path_component()) => ERR "[string \"return (path_by_appending_path_component())\"]:1: bad argument #1 to 'path_by_appending_path_component' (string expected, got no value)"
path_add_extension('/a/b', 'txt'), path_add_extension('/a/b.x', 'txt') => "/a/b.txt" , "/a/b.x.txt"
(path_add_extension('/a/b')) => ERR "[string \"return (path_add_extension('/a/b'))\"]:1: bad argument #2 to 'path_add_extension' (string expected, got no value)"
path_by_deleting_last_path_component('/a/b/c'), path_by_deleting_last_path_component('/'), path_by_deleting_last_path_component('a') => "/a/b" , "/" , ""
path_remove_last_component('/a/b/c'), path_remove_last_component('a') => "/a/b" , ""
path_extension('/a/b.txt'), path_extension('/a/b'), path_extension('/a.b/c'), path_extension('.x') => "txt" , "" , "" , ""
(path_extension()) => ERR "[string \"return (path_extension())\"]:1: bad argument #1 to 'path_extension' (string expected, got no value)"
path_last_component('/a/b.txt'), path_last_component('/a/b/'), path_last_component('/'), path_last_component('') => "b.txt" , "b" , "/" , ""
path_last_component(5) => "5"
path_remove_extension('/a/b.txt'), path_remove_extension('/a/b'), path_remove_extension('.x') => "/a/b" , "/a/b" , ".x"
(path_remove_extension()) => ERR "[string \"return (path_remove_extension())\"]:1: bad argument #1 to 'path_remove_extension' (string expected, got no value)"
rgbToInt(1, 2, 3), rgbToInt(255, 255, 255) => 66051 , 16777215
rgbToInt() => ERR "bad argument #1 to '?' (number expected, got no value)"
rgbToInt(1, 2) => ERR "bad argument #3 to '?' (number expected, got no value)"
rgbToInt('a', 1, 2) => ERR "bad argument #1 to '?' (number expected, got string)"
rgbToInt(256, 0, 0), rgbToInt(-1, 0, 0) => 16777216 , -65536
strSplit('a,b,c', ','), strSplit('abc', ','), strSplit('', ',') => {1="a", 2="b", 3="c"} , {1="abc"} , {1=""}
strSplit('a,b') => {1="a,b"}
strSplit() => ERR "bad argument #1 to '?' (string expected, got no value)"
strSplit('a.b.c', '.') => {1="a", 2="b", 3="c"}
strSplit('abc', '') => ?
deepCopyTable({ 1, { a = 2 } }) => {1=1, 2={a=2}}
deepCopyTable(5) => ERR "bad argument #1 to '?' (table expected, got integer)"
deepCopyTable() => ERR "bad argument #1 to '?' (table expected, got no value)"
checkTable({ 1 }), checkTable({}), checkTable(5) => ERR "[string \"return checkTable({ 1 }), checkTable({}), che...\"]:1: bad argument #1 to global 'checkTable' (table expected, got integer)"
checkTable() => ERR "bad argument #1 to '?' (table expected, got no value)"
crc32File(D .. '/a.txt'), md5File(D .. '/a.txt'), sha1File(D .. '/a.txt'), sha256File(D .. '/a.txt') => 3301268991 , "0f723ae7f9bf07744445e93ac5595156" , "58853e8a5e8272b1012f9a52a80758b27bd0d3cb" , "4a1e67f2fe1d1cc7b31d0ca2ec441da4778203a036a77da10344c85e24ff0f92"
sha512File(D .. '/a.txt') => "595beeb13e543b7107c182bb23ac7766bd62ab3122e250e90573eb540f89520122150e5f69bb99140bc47ab526c9b7b2a3b2402b09b44b7391501a149876765c"
crc32File(D .. '/none') => 0
md5File(D .. '/none') => ""
(sha1File()) => ERR "[string \"return (sha1File())\"]:1: bad argument #1 to 'sha1File' (string expected, got no value)"
isFileExist(D .. '/a.txt'), isFileExist(D .. '/none'), isFileExist(D) => true , false , true
isFileExist() => ERR "bad argument #1 to '?' (string expected, got no value)"
readFile(D .. '/a.txt') => {1="hello", 2="world"}
readFile(D .. '/none') => nil
readFile() => ERR "bad argument #1 to '?' (string expected, got no value)"
readFileString(D .. '/a.txt') => "hello\nworld\n"
readFileString(D .. '/none') => nil
readFileString() => ERR "bad argument #1 to '?' (string expected, got no value)"
writeFile(D .. '/w.txt', { 'a', 'b' }), get(D .. '/w.txt') => true , "a\13\nb"
writeFile(D .. '/w.txt', { 'c' }, 'a'), get(D .. '/w.txt') => true , "c"
writeFile(D .. '/w.txt', { 'd' }, 'w'), get(D .. '/w.txt') => true , "d"
writeFile(D .. '/w.txt', 'x') => ERR "bad argument #2 to '?' (table expected, got string)"
writeFile(D .. '/w.txt') => ERR "bad argument #2 to '?' (table expected, got no value)"
writeFile() => ERR "bad argument #1 to '?' (string expected, got no value)"
writeFile(D .. '/none/w.txt', { 'a' }) => false
writeFileString(D .. '/w.txt', 'xy'), get(D .. '/w.txt') => true , "xy"
writeFileString(D .. '/w.txt', 'z', 'a'), get(D .. '/w.txt') => true , "z"
writeFileString(D .. '/w.txt') => ERR "bad argument #2 to '?' (string expected, got no value)"
writeFileString(D .. '/none/w.txt', 'z') => false
writeFileString() => ERR "bad argument #1 to '?' (string expected, got no value)"
delFile(D .. '/w.txt'), isFileExist(D .. '/w.txt') -- SAFE_PATH => nil , false
delFile(D .. '/none') -- SAFE_PATH => (none)
delFile() -- SAFE_PATH => ERR "bad argument #1 to '?' (string expected, got no value)"
plistWrite(D .. '/p.plist', { a = 1, b = 'x', c = { 1, 2 } }), plistRead(D .. '/p.plist') => true , {a=1, b="x", c={1=1, 2=2}MT}
plistRead(D .. '/none') => nil , "plist.read: file not found."
(plistRead()) => ERR "[string \"return (plistRead())\"]:1: bad argument #1 to 'plistRead' (string expected, got no value)"
plistWrite(D .. '/p.plist') => ERR "bad argument #2(table) to 'plist.write' (table expected, got no value)"
jsonDecode('[1,2]') => {1=1, 2=2}MT
jsonDecode('{') => nil , "Expected object key string but found T_END at character 2"
jsonDecode() => ERR "bad argument #1(json) to 'json.decode' (string expected, got no value)"
isDay and isDay(5) => ERR "[string \"return isDay and isDay(5)\"]:1: bad argument #1 to global 'isDay' (table expected, got integer)"
int_to_pointer(5) ~= nil, pointer_to_int(int_to_pointer(5)), int_to_pointer(0) => true , 5 , userdata: PTR
(int_to_pointer()) => ERR "[string \"return (int_to_pointer())\"]:1: bad argument #1 to 'int_to_pointer' (number expected, got no value)"
mach_absolute_time() > 0, mach_absolute_ms() > 0, mach_absolute_nano() > mach_absolute_ms() => true , true , true
type(userPath()), type(getOSVer()), type(getOSType()), type(getTSVer()), type(getDeviceType()), type(getScreenColorBits()), type(getScreenSize()) => "string" , "string" , "string" , "string" , "number" , "number" , "number"
getOSType() => "ios"
getScreenColorBits() => 32
isDay() => ERR "bad argument #1 to '?' (table expected, got no value)"
type(getMemoryInfo()), type(getBacklightLevel()), type(getInstalledApps()), type(getUserApp()) => "table" , "number" , "table" , "table"
getAppName('no.such.app.x') => nil , "Failed to get App's localized name"
(getAppName()) => ERR "[string \"return (getAppName())\"]:1: bad argument #1 to 'getAppName' (string expected, got no value)"
appIsRunning('no.such.app.x') => 0
appIsRunning() => ERR "bad argument #1 to '?' (string expected, got no value)"
appRunning('no.such.app.x') => false
appBundlePath('no.such.app.x') => nil
appBundlePath() => ERR "bad argument #1(bundle_id) to 'app.bundle_path' (string expected, got no value)"
isFrontApp('no.such.app.x'), type(frontAppBid()) => 0 , "string"
isFrontApp() => ERR "bad argument #1 to '?' (string expected, got no value)"
get_exe_path() ~= '', get_exe_dir() ~= '', type(get_environ()), type(get_exe_environ()) => true , true , "table" , "table"
type(getVersion()), type(XXTHomeDirectory()) => "string" , "string"
type(deviceIsLock()) => "number"
clipText and type(clipText) => "function"
getColor() => ERR "bad argument #1(x) to 'screen.get_color' (number expected, got no value)"
getColor('x', 1) => ERR "bad argument #1(x) to 'screen.get_color' (number expected, got string)"
getColorRGB() => ERR "bad argument #1(x) to 'screen.get_color_rgb' (number expected, got no value)"
getColorRGB('x', 1) => ERR "bad argument #1(x) to 'screen.get_color_rgb' (number expected, got string)"
isColor() => ERR "bad argument #1 to '?' (number expected, got no value)"
isColor(1, 2) => ERR "bad argument #3 to '?' (number expected, got no value)"
multiColor() => ERR "bad argument #1 to '?' (table expected, got no value)"
multiColor(5) => ERR "bad argument #1 to '?' (table expected, got integer)"
multiColor({}) => ERR "提交数据表为空"
multiColor({ { 5, 5, 0x123456 } }), type(multiColor({ { 5, 5, 0 } }, 1)) => ?
findColorInRegion() => ERR "bad argument #1 to '?' (number expected, got no value)"
findColorInRegionFuzzy() => ERR "bad argument #1 to '?' (number expected, got no value)"
findColorFuzzy() => ERR "bad argument #1 to '?' (number expected, got no value)"
findMultiColorInRegionFuzzy() => ERR "bad argument #1 to '?' (number expected, got no value)"
findMultiColorInRegionFuzzyByTable() => ERR "bad argument #1(color) to 'screen.find_color' (integer.table expected, got no value)"
findMultiColorInRegionFuzzyExt() => ERR "bad argument #1 to '?' (number expected, got no value)"
findColorInRegion(0x123456, 5, 5, 6, 6) => ?
findColorInRegionFuzzy(0x123456, 100, 5, 5, 6, 6) => ?
dispatch_get_main_queue() ~= nil, dispatch_get_current_queue() ~= nil, dispatch_get_global_queue(0, 0) ~= nil => ?
lfs.dir(D) ~= nil, os.remove(D .. '/a.txt'), os.remove(D .. '/p.plist'), os.remove(D .. '/w.txt'), lfs.rmdir(D) -- SAFE_PATH => true , true , true , nil , true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
