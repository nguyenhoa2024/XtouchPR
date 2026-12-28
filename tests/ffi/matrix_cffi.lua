-- Numbers, arrays and records of ffi, spawn: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
F = require 'ffi' F.cdef 'typedef struct { int x; int y; } cbm_point;' P = function(v) return (tostring(v):gsub('0x%x+', 'P')) end sp = require 'spawn' spx = require 'spawn.posix'
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
P(F.new('int', 7)), P(F.new('int[3]')), P(F.new('cbm_point')) => "cdata<int>: P" , "cdata<int[3]>: P" , "cdata<struct 0>: P"
tostring(F.new('int', 7) + 1), tostring(F.new('int', 7) - 1), tostring(F.new('int', 7) * 2) => "8LL" , "6LL" , "14LL"
tostring(F.new('int64_t', 7) + 1), tostring(F.new('int64_t', 7) - F.new('int64_t', 9)), tostring(F.new('int64_t', 7) * 2) => "8LL" , "-2LL" , "14LL"
tostring(F.new('int64_t', 7) / 2), tostring(F.new('int64_t', 7) // 2), tostring(F.new('int64_t', -7) // 2), tostring(F.new('int64_t', 7) % 4), tostring(F.new('int64_t', 2) ^ 5) => "3LL" , "3LL" , "-3LL" , "3LL" , "32LL"
tostring(-F.new('int64_t', 7)), tostring(~F.new('int64_t', 7)) => "-7LL" , "-8LL"
tostring(F.new('int64_t', 12) & 10), tostring(F.new('int64_t', 12) | 3), tostring(F.new('int64_t', 12) ~ 10), tostring(F.new('int64_t', 1) << 5), tostring(F.new('int64_t', 32) >> 2) => "8LL" , "15LL" , "6LL" , "32LL" , "8LL"
F.new('int64_t', 7) < 8, F.new('int64_t', 7) <= 7, F.new('int64_t', 7) > F.new('int64_t', 8), F.new('int64_t', 7) == F.new('int64_t', 7) => true , true , false , true
F.new('uint64_t', -1) > F.new('uint64_t', 1) => true
F.new('int64_t', 7) + 'x' => ERR "[string \"return F.new('int64_t', 7) + 'x'\"]:1: bad argument #2 to '__add' (number expected, got string)"
F.new('cbm_point') + 1 => ERR "[string \"return F.new('cbm_point') + 1\"]:1: bad argument #1 to '__add' (number expected, got cffi_cdata_handle)"
F.new('cbm_point') < F.new('cbm_point') => ERR "[string \"return F.new('cbm_point') < F.new('cbm_point'...\"]:1: attempt to compare 'struct 0' with 'struct 0'"
F.new('int64_t', 7) .. 'x' => ?
#F.new('int[3]') => ERR "[string \"return #F.new('int[3]')\"]:1: attempt to get length of 'int[3]'"
#F.new('int[?]', 5) => ERR "[string \"return #F.new('int[?]', 5)\"]:1: attempt to get length of 'int[?]'"
#F.new('int64_t', 7) => ?
pairs(F.new('cbm_point')) => ERR "attempt to iterate 'struct 0'"
(function() local a = F.new('int[3]', { 1, 2, 3 }) a[1] = 9 return a[0], a[1], a[2] end)() => 1 , 9 , 3
(function() local a = F.new('cbm_point', { 4, 5 }) a.x = 6 return a.x, a.y end)() => 6 , 5
F.new('cbm_point').z => ERR "[string \"return F.new('cbm_point').z\"]:1: 'struct 0' has no member named 'z'"
(function() local a = F.new('cbm_point') a.z = 1 end)() => ERR "[string \"return (function() local a = F.new('cbm_point...\"]:1: 'struct 0' has no member named 'z'"
(function() local a = F.new('int[3]') return P(a + 1) end)() => "cdata<int *>: P"
(function() local a = F.new('int[3]', { 1, 2, 3 }) return (a + 2)[0], (a + 2) - a end)() => 3 , 2
F.new('int64_t', 7)() => ?
P(F.C) => "library: default"
(function() F.C.no_such_symbol_x = 1 end)() => ERR "[string \"return (function() F.C.no_such_symbol_x = 1 e...\"]:1: missing declaration for symbol 'no_such_symbol_x'"
(function() F.cdef 'int optind;' local o = F.C.optind F.C.optind = 5 local n = F.C.optind F.C.optind = o return n end)() => 5
type(spx.new_attr()), type(spx.new_file_actions()) => "userdata" , "userdata"
spx.spawn() -- SAFE_CALL => ERR "[string \"return spx.spawn() -- SAFE_CALL\"]:1: bad argument #1 to 'spawn' (string expected, got no value)"
sp.start() -- SAFE_CALL => ?
type(sign_block_invoke), type(sign_block_copy_helper), type(sign_block_dispose_helper) => "function" , "function" , "function"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
