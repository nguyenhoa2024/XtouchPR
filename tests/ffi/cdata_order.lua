-- A pointer or a type ordered against a value that is not cdata: a Lua error (28 Dec 2026: the script process of 1.3.8-20261225 ended at `p <= 5`, ours too).
local ffi = require 'ffi'
local n, p, t = ffi.new('int64_t', 12), ffi.cast('int *', ffi.new('int[4]')), ffi.typeof('int')
local calls = { function() return p <= 5 end, function() return 5 < p end, function() return p >= 'x' end, function() return p < nil end, function() return n < {} end, function() return t < 5 end, function() return t <= t end }
for i, f in ipairs(calls) do local ok, m = pcall(f) assert(not ok and m:find("attempt to compare '", 1, true), i .. ': ' .. tostring(m)) end
assert(n <= 12 and n < 13 and p ~= 5 and p < p + 1)
local low, u = ffi.new('int64_t', math.mininteger), ffi.new('uint64_t', 7)
assert(low // -1 == low and low % -1 == ffi.new('int64_t', 0) and u // 0 == ffi.new('uint64_t', 0) and u % 0 == u and n // -1 == ffi.new('int64_t', -12) and n % 5 == ffi.new('int64_t', 2))      -- whole numbers, on every processor
print 'OK'
