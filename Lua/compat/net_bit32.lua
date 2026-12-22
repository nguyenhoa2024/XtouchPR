-- bit32 of Lua 5.2 on 64-bit integers; used only when no other part provides the module.
local M = {}
local function u(v, n) local i = math.tointeger(v) if not i then local x = tonumber(v) if not x then error(('bad argument #%d (number expected, got %s)'):format(n, v == nil and 'no value' or type(v)), 3) end i = math.floor(x % 4294967296 + 0.5) end return i & 0xFFFFFFFF end
local function fold(f, start) return function(...) local r = start for i = 1, select('#', ...) do r = f(r, u(select(i, ...), i)) end return r end end
M.band, M.bor, M.bxor = fold(function(a, b) return a & b end, 0xFFFFFFFF), fold(function(a, b) return a | b end, 0), fold(function(a, b) return a ~ b end, 0)
function M.btest(...) return M.band(...) ~= 0 end
function M.bnot(a) return ~u(a, 1) & 0xFFFFFFFF end
local function left(x, n) if n >= 32 or n <= -32 then return 0 end return n >= 0 and x << n & 0xFFFFFFFF or x >> -n end
function M.lshift(a, n) return left(u(a, 1), math.tointeger(n)) end
function M.rshift(a, n) return left(u(a, 1), -math.tointeger(n)) end
function M.arshift(a, n) a, n = u(a, 1), math.tointeger(n) if n < 0 then return left(a, -n) end if a < 0x80000000 then return left(a, -n) end if n >= 32 then return 0xFFFFFFFF end return (a >> n | ~(0xFFFFFFFF >> n)) & 0xFFFFFFFF end
function M.lrotate(a, n) a, n = u(a, 1), math.tointeger(n) % 32 return (a << n | a >> (32 - n)) & 0xFFFFFFFF end
function M.rrotate(a, n) return M.lrotate(a, -math.tointeger(n)) end
local function field(f, w) f, w = math.tointeger(f), w == nil and 1 or math.tointeger(w) if f < 0 then error('field cannot be negative', 3) end if w < 1 then error('width must be positive', 3) end if f + w > 32 then error('trying to access non-existent bits', 3) end return f, (1 << w) - 1 end
function M.extract(a, f, w) a = u(a, 1) local at, mask = field(f, w) return a >> at & mask end
function M.replace(a, v, f, w) a, v = u(a, 1), u(v, 2) local at, mask = field(f, w) return a & ~(mask << at) | (v & mask) << at end
M.rol, M.ror = M.lrotate, M.rrotate
return M
