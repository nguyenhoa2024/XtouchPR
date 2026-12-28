-- zlib: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
Z = require 'zlib' hx = function(s) return (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
Z.adler32()('abc') => f:38600999.0 , f:3.0
Z.crc32()('abc') => f:891568578.0 , f:3.0
(function() local a = Z.crc32() a('ab') return a('c') end)() => f:891568578.0 , f:3.0
(function() local d = Z.deflate() local s, eof, i, o = d('hello hello hello', 'finish') return hx(s), eof, i, o end)() => "789ccb48cdc9c957c84090003a2e067d" , true , 17 , 16
(function() local d = Z.deflate(9) local s = d('hello', 'finish') return hx(s) end)() => "78dacb48cdc9c90700062c0215"
(function() local d = Z.deflate(1, 31) local s = d('hello', 'finish') return hx(s):sub(1, 6), #s end)() => "1f8b08" , 25
(function() local s = Z.deflate()('hello', 'finish') local t, eof, i, o = Z.inflate()(s) return t, eof, i, o end)() => "hello" , true , 13 , 5
(function() local s = Z.deflate()('hello', 'finish') local f = Z.inflate() return f(s:sub(1, 5)), f(s:sub(6)) end)() => "he" , "llo" , true , 13 , 5
Z.inflate()('zzzz') => ERR "InvalidInput: input string does not conform to zlib format or checksum failed at lua-zlib/lua_zlib.c line 994"
Z.inflate()('') => "" , false , 0 , 0
Z.deflate()('a', 'zz') => ERR "[string \"return Z.deflate()('a', 'zz')\"]:1: bad argument #2 to '?' (invalid option 'zz')"
Z.deflate(99) => ERR "InternalError: inconsistent internal zlib stream ((null)) at lua-zlib/lua_zlib.c line 1062"
(Z.deflate('x')) => ERR "[string \"return (Z.deflate('x'))\"]:1: bad argument #1 to 'deflate' (number expected, got string)"
Z.inflate('x') => function: PTR
Z.deflate()() => "x\x9c\3\0\0\0\0\1" , true , 0 , 8
(function() local s = Z.deflate(6, -15)('raw', 'finish') return hx(s), Z.inflate(-15)(s) end)() => "2b4a2c0700" , "raw" , true , 5 , 3
Z.version and Z.version() => f:1.0
(function() local o = {} for k, v in pairs(Z) do o[#o + 1] = k .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end)() => "BEST_COMPRESSION:number BEST_SPEED:number _COPYRIGHT:string _DESCRIPTION:string _TEST_BUFSIZ:number _VERSION:string adler32:function crc32:function deflate:function inflate:function version:function"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
