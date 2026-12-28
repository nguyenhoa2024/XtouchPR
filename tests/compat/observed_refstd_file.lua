-- string and file functions: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_file_d'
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
file.mkdir_p(D) put(D .. '/a.txt', 'hello world') put(D .. '/b.txt', 'bee')
hx = function(s) return s and (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
check [=[
string.fromhex('616263'), string.fromhex(''), string.fromhex('6162 63') => "abc" , "" , nil , "length error"
string.fromhex() => ERR "[string \"return string.fromhex()\"]:1: bad argument #1 to 'fromhex' (string expected, got no value)"
string.fromhex('zz') => nil , "invalid hex character `z` at position 1"
string.tohex('abc'), string.tohex(''), string.tohex('\0\255') => "616263" , "" , "00ff"
string.tohex() => ERR "[string \"return string.tohex()\"]:1: bad argument #1 to 'tohex' (string expected, got no value)"
string.tohex({}) => ERR "[string \"return string.tohex({})\"]:1: bad argument #1 to 'tohex' (string expected, got table)"
hx(string.aes128('hello', 'k')) => "47500a2269b23abf7f7ae5d2bae2a5c1"
string.aes128(string.aes128('hello', '0123456789abcdef'), '0123456789abcdef', true) => "hello"
string.aes128() => ERR "[string \"return string.aes128()\"]:1: bad argument #1 to 'aes128' (string expected, got no value)"
string.aes128('a') => ERR "[string \"return string.aes128('a')\"]:1: bad argument #2 to 'aes128' (string expected, got no value)"
hx(string.deflate('hello hello hello')), string.inflate(string.deflate('hello')) => "cb48cdc9c957c8409000" , "hello"
string.deflate() => ERR "[string \"return string.deflate()\"]:1: bad argument #1 to 'deflate' (string expected, got no value)"
string.deflate({}) => ERR "[string \"return string.deflate({})\"]:1: bad argument #1 to 'deflate' (string expected, got table)"
hx(string.deflate('')) => nil
file.sha512(D .. '/a.txt') => "309ecc489c12d6eb4cc40f50c902f2b4d0ed77ee511a7c7a9bcd3ca86d4cd86f989dd35bc5ff499670da34255b45b0cfd830e81f605dcf7dc5542e93ae9cd76f"
file.sha512(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory"
file.sha512() => ERR "bad argument #1(file_name) to 'file.sha512' (string expected, got no value)"
file.sha512(D) => nil , "Not a file"
file.is_deletable(D .. '/a.txt'), file.is_deletable(D), file.is_deletable(D .. '/none'), file.is_deletable('/System') => true , true , true , false
file.is_deletable() => ERR "bad argument #1(path) to 'file.is_deletable' (string expected, got no value)"
file.is_deletable({}) => ERR "bad argument #1(path) to 'file.is_deletable' (string expected, got table)"
file_manager_copy(D .. '/a.txt', D .. '/c.txt'), get(D .. '/c.txt') => true , "hello world"
file_manager_copy(D .. '/a.txt', D .. '/c.txt') => false , "Target exists"
file_manager_copy(D .. '/b.txt', D .. '/c.txt', 'o'), get(D .. '/c.txt') => true , "bee"
file_manager_copy(D .. '/none', D .. '/x') => ?
(file_manager_copy()) => ERR "[string \"return (file_manager_copy())\"]:1: bad argument #1 to 'file_manager_copy' (string expected, got no value)"
file_manager_copy('a') => ERR "[string \"return file_manager_copy('a')\"]:1: bad argument #2 to 'file_manager_copy' (string expected, got no value)"
(file_manager_copy(D .. '/a.txt', D .. '/c.txt', 'x')) => ERR "[string \"return (file_manager_copy(D .. '/a.txt', D .....\"]:1: bad argument #3 to 'file_manager_copy' (invalid option 'x')"
file_manager_zip(D .. '/a.zip', D .. '/a.txt'), lfs.attributes(D .. '/a.zip', 'size') > 100 => true , true
file_manager_unzip(D .. '/a.zip', D .. '/un'), get(D .. '/un/a.txt') => true , "hello world"
(file_manager_zip()) => ERR "[string \"return (file_manager_zip())\"]:1: bad argument #1 to 'file_manager_zip' (string expected, got no value)"
file_manager_zip(D .. '/n.zip', D .. '/none') => true
(file_manager_unzip()) => ERR "[string \"return (file_manager_unzip())\"]:1: bad argument #1 to 'file_manager_unzip' (string expected, got no value)"
file_manager_unzip(D .. '/none.zip', D .. '/un2') => false , "Error Domain=SSZipArchiveErrorDomain Code=-1 \"failed to open zip file\" UserInfo={NSLocalizedDescription=failed to open zip file}"
file_manager_unzip(D .. '/a.txt', D .. '/un3') => false , "Error Domain=SSZipArchiveErrorDomain Code=-1 \"failed to open zip file\" UserInfo={NSLocalizedDescription=failed to open zip file}"
md5String('abc'), md5String(''), md5String(5) => "900150983cd24fb0d6963f7d28e17f72" , "d41d8cd98f00b204e9800998ecf8427e" , "e4da3b7fbbce2345d7772b0674a318d5"
md5String() => ERR "[string \"return md5String()\"]:1: bad argument #1 to 'md5String' (string expected, got no value)"
md5String({}) => ERR "[string \"return md5String({})\"]:1: bad argument #1 to 'md5String' (string expected, got table)"
path_normalize('/a/../b//c/./d'), path_normalize('a/b/..'), path_normalize('') => "/b/c/d" , "a/b/.." , ""
(path_normalize()) => ERR "[string \"return (path_normalize())\"]:1: bad argument #1 to 'path_normalize' (string expected, got no value)"
(path_normalize({})) => ERR "[string \"return (path_normalize({}))\"]:1: bad argument #1 to 'path_normalize' (string expected, got table)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
