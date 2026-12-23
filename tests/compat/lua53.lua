-- Lua 5.3 behaviour that scripts of the original rely on and 5.4 dropped
local function eq(a, b, n) if a ~= b then error((n or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
-- any number seeds the generator
for _, v in ipairs { sys.time(), 12345.678, -0.5, 1e300, os.time(), '42', '1.5', 0 } do math.randomseed(v) local a = math.random(1, 1000000) math.randomseed(v) eq(math.random(1, 1000000), a, 'seed ' .. tostring(v)) end assert(not pcall(math.randomseed, {})) assert(not pcall(math.randomseed, 'x'))
math.randomseed(0/0) math.randomseed(1/0) math.randomseed(sys.time())
-- a <= b from __lt alone
do local m = { __lt = function(a, b) return a.v < b.v end } local a, b, c = setmetatable({ v = 1 }, m), setmetatable({ v = 2 }, m), setmetatable({ v = 1 }, m) eq(a <= b, true) eq(b <= a, false) eq(a >= b, false) eq(a <= c, true) eq(a >= c, true) assert(not pcall(function() return {} <= {} end)) end
do local m = { __le = function() return 'le' end, __lt = function() return false end } local a = setmetatable({}, m) eq(a <= a, true) end
-- a step of 0: no turn upwards, endless otherwise
do local n = 0 for i = 1, 10, 0 do n = n + 1 end for i = 1.0, 10, 0 do n = n + 1 end eq(n, 0) for i = 10, 1, 0 do eq(i, 10) n = n + 1 if n == 5000 then break end end eq(n, 5000) for i = 3, 3, 0.0 do n = n + 1 if n == 6000 then break end end eq(n, 6000) end
do local t = {} for i = 1, 3 do t[#t + 1] = i end for i = 3, 1, -1 do t[#t + 1] = i end for i = 1, '2' do t[#t + 1] = i end for i = math.maxinteger - 1, math.maxinteger do t[#t + 1] = 'x' end for i = math.mininteger, math.mininteger + 2, 2 do t[#t + 1] = 'm' end for i = 1, 0 do t[#t + 1] = 'no' end eq(table.concat(t), '12332112xxmm') end
eq(math.tointeger('8'), 8) eq('10' + 1, 11.0) eq(1 << 63, math.mininteger)
