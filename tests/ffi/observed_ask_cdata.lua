-- Numbers and pointers of the module ffi with operators: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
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
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
ffi = require 'ffi' a, b = ffi.new('int64_t', 12), ffi.new('int64_t', 5) u = ffi.new('uint32_t', 7) d = ffi.new('double', 2.5) arr = ffi.new('int[4]', { 1, 2, 3, 4 }) p = ffi.cast('int *', arr)
check [=[
tostring(a & b), tostring(a | b), tostring(a ~ b), tostring(~a), tostring(a << 2), tostring(a >> 1) => "4LL" , "13LL" , "9LL" , "-13LL" , "48LL" , "6LL"
tostring(a / b), tostring(a // b), tostring(a % b), tostring(a * b), tostring(a - b), tostring(-a), tostring(a ^ b) => "2LL" , "2LL" , "2LL" , "60LL" , "7LL" , "-12LL" , "248832LL"
type(a & b), type(a / b), type(a ^ b), type(-a), type(a - 1), type(1 - a), type(a * 1.5) => "userdata" , "userdata" , "userdata" , "userdata" , "userdata" , "userdata" , "userdata"
tostring(a - 1), tostring(1 - a), tostring(a * 1.5), tostring(a / 2), tostring(a % 5), tostring(a // 5), tostring(a ^ 2) => "11LL" , "-11LL" , "12LL" , "6LL" , "2LL" , "2LL" , "144LL"
tostring(d * 2), tostring(d / 2), tostring(d % 2), tostring(d ^ 2), tostring(-d), tostring(d // 1), tostring(d - 1) => "4LL" , "1LL" , "0LL" , "4LL" , "-2LL" , "2LL" , "1LL"
tostring(u - 8), tostring(-u), tostring(~u), tostring(u << 30), tostring(u & 3), tostring(u ~ 1) => "-1LL" , "-7LL" , "-8LL" , "7516192768LL" , "3LL" , "6LL"
a == b, a == ffi.new('int64_t', 12), a <= b, b <= a, a <= 12, a >= 13, d <= 2.5 => false , true , false , true , true , false , true
p == p, p == p + 1, p <= p + 1, tostring((p + 3) - p), (p + 1)[0] => true , false , true , "3" , 2
p == ffi.nullptr, p == nil, ffi.new('void *') == ffi.nullptr => false , false , true
a & 'x' => ERR "[string \"return a & 'x'\"]:1: bad argument #2 to '__band' (number expected, got string)"
a / 'x' => ERR "[string \"return a / 'x'\"]:1: bad argument #2 to '__div' (number expected, got string)"
a // 0 => 0LL
a % 0 => 12LL
a - {} => ERR "[string \"return a - {}\"]:1: bad argument #2 to '__sub' (number expected, got table)"
d & 1 => 0LL
arr & 1 => ERR "[string \"return arr & 1\"]:1: bad argument #1 to '__band' (number expected, got cffi_cdata_handle)"
p * 2 => ERR "[string \"return p * 2\"]:1: bad argument #1 to '__mul' (number expected, got cffi_cdata_handle)"
-p => ERR "[string \"return -p\"]:1: bad argument #1 to '__unm' (number expected, got cffi_cdata_handle)"
~p => ERR "[string \"return ~p\"]:1: bad argument #1 to '__bnot' (number expected, got cffi_cdata_handle)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
