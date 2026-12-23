-- A finalizer written in Lua may free what a native function is working on: it runs when that function has returned, never inside it (Lua/lgc.c, nextfin).
local function object(f) return setmetatable({}, { __gc = f }) end
local calls = 0
local function again(f) local function arm() object(function() calls = calls + 1 f() arm() end) end arm() end
-- the kept screen goes away
local live = true
again(function() if live then screen.unkeep() local junk = ('x'):rep(200000) end end)
for i = 1, 150 do screen.keep() screen.find_color(0x010203, 100, 0, 0, 60, 60) screen.find_color({ { 0, 0, 0x010203 }, { 3, 3, 0x040506 }, find_all = true }, 60, 0, 0, 60, 60) screen.image(0, 0, 20, 20) end
live = false assert(calls > 0)
-- the image, the archive, the open file and the database of characters go away
local D = os.getenv('HB_DIR') .. '/' local zf = D .. 'f.zip' local im, z, f
do local w = assert(zip.open(zf, zip.CREATE | zip.TRUNCATE)) w:add('a', ('x'):rep(100000)) w:close() end
live = true again(function() if live then if im then im:destroy() end if z then z:close() end if f then pcall(f.close, f) end end end)
for i = 1, 150 do
  im = screen.image(0, 0, 59, 59) pcall(im.find_color, im, { { 0, 0, 0x010203 }, find_all = true }, 60) pcall(function() return im:crop(0, 0, 30, 30), im:copy(), im:find_image(im) end)
  z = zip.open(zf, zip.RDONLY) pcall(function() return z:read(1), z:name(1) end)
  f = io.open(zf, 'rb') pcall(function() return f:read('a') end)
end
live = false
-- every finalizer still runs: at collectgarbage, in loops that allocate in C only, in coroutines, after errors, while the collector was stopped, in both modes
local n = 0 local function count() n = n + 1 end
object(count) collectgarbage() assert(n == 1)
for i = 1, 100 do object(count) end local i = 0 while n < 101 and i < 50000 do i = i + 1 local s = string.rep('x', 20000) end assert(n == 101, n)
local order, list = {}, {} for k = 1, 20 do list[k] = object(function() order[#order + 1] = k end) end list = nil collectgarbage() for k = 1, 20 do assert(order[k] == 21 - k) end
object(function() error('x') end) object(count) collectgarbage() assert(n == 102)
local co = coroutine.wrap(function() for k = 1, 50 do object(count) coroutine.yield() local s = ('z'):rep(100000) end return 'end' end) while co() ~= 'end' do end collectgarbage() assert(n == 152, n)
collectgarbage('stop') for k = 1, 10 do object(count) local s = ('z'):rep(100000) end assert(n == 152) collectgarbage('restart') collectgarbage() assert(n == 162, n)
collectgarbage('incremental') for k = 1, 500 do object(count) local s = ('z'):rep(10000) end collectgarbage() assert(n == 662, n) collectgarbage('generational')
-- results of the function stay in place when finalizers run at its return
local kept = 0 for k = 1, 3000 do object(count) local a, b, c = select(2, 'x', k, { k }, ('q'):rep(3000)) if a == k and b[1] == k and #c == 3000 then kept = kept + 1 end end assert(kept == 3000)
last = object(function() assert(sys) end)      -- and one at the end of the script
