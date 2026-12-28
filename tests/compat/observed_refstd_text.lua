-- json2, sz.plist, zlib, bit and other small functions: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_text_d'
do local S0 = S function S(v, d) if type(v) == 'string' then v = v:gsub('/private' .. D:gsub('%p', '%%%0'), '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>') end return S0(v, d) end end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function put(p, s) local f = assert(io.open(p, 'w')) f:write(s) f:close() return p end
function get(p) local f = io.open(p) if not f then return nil end local s = f:read('a') f:close() return s end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
local function M(n, sub) local m = require(n) return setmetatable(sub or {}, { __index = m }) end      -- modules under their own dotted names
cjson = M('cjson', { safe = require 'cjson.safe' }) sz = require 'sz' json2 = require 'json2' path = M('path', { fs = require 'path.fs', lfs = { fs = require 'path.lfs.fs' } })
websocket = { bit = require 'websocket.bit' } zlib = require 'zlib' ev = require 'ev' table_deep = require 'table_deep' coxpcall = require 'coxpcall'
check [=[
json2.decode('[1,2.5,"x",null,{"a":true}]') => {1=1, 2=f:2.5, 3="x", 4=userdata: PTR, 5={a=true}}MT
json2.encode({ [1] = 1, [3] = 3 }) => "[\n  1\n]"
json2.encode(next) => nil , "Error Domain=NSJSONSerializationErrorDomain Code=8 \"unsupported lua types\" UserInfo={NSLocalizedFailureReason=unsupported lua types}"
json2.decode('[1,') => nil , "Error Domain=NSCocoaErrorDomain Code=3840 \"Unexpected end of file during JSON parse. around line 1, column 2.\" UserInfo={NSDebugDescription=Unexpected end of file during JSON parse. around line 1, column 2., NSJSONSerializationErrorIndex=2}"
(json2.decode()) => ERR "[string \"return (json2.decode())\"]:1: bad argument #1 to 'decode' (string expected, got no value)"
json2.decode('') => nil , "Error Domain=NSCocoaErrorDomain Code=3840 \"Unable to parse empty data.\" UserInfo={NSDebugDescription=Unable to parse empty data.}"
json2.encode({ 1.5, 1e100, 10 // 1, 1 / 3 }) => "[\n  1.5,\n  1e+100,\n  10,\n  0.33333333333333331\n]"
json2.decode('{"a":[],"b":{}}') => {a={}MT, b={}}
json2.encode({ a = 1 / 0 }) => nil , "Invalid number value (infinite) in JSON write"
websocket.bit.band(), websocket.bit.band(0xff, 0x0f), websocket.bit.band(-1, 6, 3) => 4294967295 , 15 , 2
websocket.bit.band('x') => ERR "[string \"return websocket.bit.band('x')\"]:1: bad argument #1 to 'band' (number expected, got string)"
zlib.version() => f:1.0 , f:2.0 , f:11.0
zlib.adler32()('abc') => f:38600999.0 , f:3.0
zlib.crc32()('abc') => f:891568578.0 , f:3.0
ev.version() => f:4.0 , f:33.0
(function() local a = { 1, { 2 }, k = { z = 3 } } a.me = a local b = table_deep.deep_copy(a) return b[2][1], b.k.z, b ~= a, b[2] ~= a[2], b.me == b end)() => 2 , 3 , true , true , true
table_deep.deep_copy(5), table_deep.deep_copy('x'), table_deep.deep_copy(nil) => ERR "[string \"return table_deep.deep_copy(5), table_deep.de...\"]:1: bad argument #1 to field 'deep_copy' (table expected, got integer)"
(function() local m = {} return getmetatable(table_deep.deep_copy(setmetatable({}, m))) == m end)() => false
table_deep.deep_copy() => ERR "bad argument #1 to 'table.deep_copy' (table expected, got no value)"
(table_deep.deep_dump({ 1, 'a', { b = true } }):gsub("0x%x+", "P")) => "{ -- table: P\n\9[1] = 1,\n\9[2] = \"a\",\n\9[3] = { -- table: P\n\9\9b = true,\n\9},\n}\n"
table_deep.deep_dump(5) => ERR "bad argument #1 to 'table.deep_dump' (table expected, got integer)"
(table_deep.deep_dump({}):gsub("0x%x+", "P")) => "{ -- table: P\n}\n"
(table_deep.deep_dump({ 1.5, 1e100, [10] = 'x' }):gsub("0x%x+", "P")) => "{ -- table: P\n\9[1] = 1.5,\n\9[2] = 1e+100,\n\9[10] = \"x\",\n}\n"
table_deep.load_string('{ 1, 2, a = 3 }') => {1=1, 2=2, a=3}
table_deep.load_string('return 5') => nil , "[string \"table.load_string\"]:1: unexpected symbol near 'return'"
table_deep.load_string('{') => nil , "[string \"table.load_string\"]:1: unexpected symbol near <eof>"
table_deep.load_string() => ERR "bad argument #1 to 'table.load_string' (string expected, got no value)"
table_deep.load_string('1, nil, 3') => 1 , nil , 3
coxpcall.xpcall(function(...) return ... end, debug.traceback, 1, 2) => true , 1 , 2
pcall(json2.decode) => false , "bad argument #1 to 'json2.decode' (string expected, got no value)"
pcall(json2.encode) => true , nil , "Error Domain=NSJSONSerializationErrorDomain Code=8 \"unsupported lua types\" UserInfo={NSLocalizedFailureReason=unsupported lua types}"
(json2.encode()) => nil
(json2.decode({})) => ERR "[string \"return (json2.decode({}))\"]:1: bad argument #1 to 'decode' (string expected, got table)"
type(require('make_print')()) => "table"
]=]
file.mkdir_p(D .. '/m') sz = require 'sz' put(D .. '/m/a.plist', '<?xml version="1.0"?><plist version="1.0"><dict><key>a</key><integer>5</integer><key>l</key><array><string>x</string><true/><real>1.5</real></array><key>d</key><data>AAE=</data><key>t</key><date>2025-06-09T17:40:00Z</date></dict></plist>')
check [=[
sz.plist.read(D .. '/m/a.plist') => {a=5, d="\0\1", l={1="x", 2=true, 3=f:1.5}MT, t="Date<|:|>2025-06-09T17:40:00.000Z"}
sz.plist.read(D .. '/m/none.plist') => nil , "plist.read: file not found."
sz.plist.read() => ?
sz.plist.write(D .. '/m/b.plist', { a = 1, b = { 'x', true, 2.5 } }), sz.plist.read(D .. '/m/b.plist') => true , {a=1, b={1="x", 2=true, 3=f:2.5}MT}
sz.plist.write() => ERR "bad argument #1(file_name) to 'plist.write' (string expected, got no value)"
sz.plist.write(D .. '/m/none/b.plist', { a = 1 }) => false
(sz.plist.dump({ a = 1, b = { 'x', true } })) => "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\9<key>a</key>\n\9<integer>1</integer>\n\9<key>b</key>\n\9<array>\n\9\9<string>x</string>\n\9\9<true/>\n\9</array>\n</dict>\n</plist>\n"
sz.plist.dump({ a = 1 }, 'openstep') => "{\n    a = 1;\n}"
sz.plist.dump() => ?
sz.plist.dump('x') => ?
sz.plist.load('<plist version="1.0"><array><integer>1</integer><string>b</string></array></plist>') => {1=1, 2="b"}MT
sz.plist.load('{ a = 5; b = (1, 2); }') => {a="5", b={1="1", 2="2"}MT}
sz.plist.load('zzz <') => nil
sz.plist.load() => ?
T(sz.plist.data_convert(D .. '/m/a.plist')) => "string"
sz.plist.data_convert('<plist version="1.0"><dict><key>d</key><data>AAE=</data></dict></plist>') => "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\9<key>d</key>\n\9<data>\n\9AAE=\n\9</data>\n</dict>\n</plist>\n"
sz.plist.data_convert() => ?
sz.plist.data_convert({}) => ?
rawequal(sz.plist.read, plist.read), rawequal(sz.plist.write, plist.write), rawequal(sz.plist.load, plist.load), rawequal(sz.plist.dump, plist.dump), rawequal(sz.plist.data_convert, plist.data_convert), rawequal(sz.http.get, http.get), rawequal(sz.http.post, http.post), rawequal(sz.ftp.download, ftp.download), rawequal(sz.ftp.upload, ftp.upload) => ?
(sz.http.get()) => ?
(sz.http.post()) => ?
(sz.ftp.download()) => ?
(sz.ftp.upload()) => ?
]=]
sz = require 'sz'
check [=[
(sz.plist.read()) => ERR "[string \"return (sz.plist.read())\"]:1: bad argument #1 to 'read' (string expected, got no value)"
(sz.plist.dump()) => ERR "[string \"return (sz.plist.dump())\"]:1: bad argument #1 to 'dump' (table expected, got no value)"
(sz.plist.dump('x')) => ERR "[string \"return (sz.plist.dump('x'))\"]:1: bad argument #1 to 'dump' (table expected, got string)"
(sz.plist.load()) => ERR "[string \"return (sz.plist.load())\"]:1: bad argument #1 to 'load' (string expected, got no value)"
(sz.plist.data_convert()) => ERR "[string \"return (sz.plist.data_convert())\"]:1: bad argument #1 to 'data_convert' (string expected, got no value)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
