-- image.cv's warps, remap, resize and morphology with awkward matrices, maps, transforms and sizes (tests/fuzz.c, built with ASan/UBSan). A Lua error is fine; a crash, an overflow or a call that never ends is not.
math.randomseed(tonumber(FUZZ_SEED) or 1)
local R, cv = math.random, require('image.cv')
local nan, inf = 0 / 0, math.huge
local function pick(t) return t[R(#t)] end
local kinds = { 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64' }
local odd = { nan, inf, -inf, 1e300, -1e300, 1e9, -1e9, 2147483647, -2147483648, 65535, -32769, 0, 1e-300 }
local function num() local k = R(10) return k == 1 and pick(odd) or k <= 6 and R(-3, 30) or R() * 40 - 8 end
local function mat(h, w, kind, ch, wild)
  local m = cv.mat.zeros(h, w, kind .. 'c' .. ch)
  for _ = 1, math.min(h * w * ch, 300) do pcall(m.set, m, R(0, h - 1), R(0, w - 1), wild and num() or R(0, 255), R(0, ch - 1)) end
  if R(5) == 1 then local x, y = R(0, w - 1), R(0, h - 1) return m:roi(x, y, R(1, w - x), R(1, h - y)) end
  return m
end
local function side() return pick { 1, 2, 3, 5, 8, 17, 33, 64, 131 } end
local function any() return mat(side(), side(), pick(kinds), R(12) == 1 and pick { 5, 63, 65, 200, 512 } or R(1, 4), R(3) == 1) end
local hows = { 'nearest', 'linear', 'cubic', 'area', 'lanczos4', 5, 0, 1, 2, 3, 4, 6, -1, 16 }
local borders = { 'constant', 'replicate', 'reflect', 'reflect101', 'wrap', 'transparent', 0, 1, 2, 3, 4, 5, 16, -1 }
local function len() return R(30) == 1 and pick { 0, -1, 2147483647, 65536, 9000 } or side() end
local function fill() return R(3) == 1 and { num(), num(), num(), num() } or num() end
local calls = {
  function() local t = {} for i = 1, 6 do t[i] = num() end return cv.warp_affine(any(), t, len(), len(), pick(hows), pick(borders), fill()) end,
  function() local t = {} for i = 1, 9 do t[i] = R(3) > 1 and i > 6 and i < 9 and R() * 0.02 or num() end return cv.warp_perspective(any(), t, len(), len(), pick(hows), pick(borders), fill()) end,
  function() local h, w = side(), side() local two = R(2) == 1 return cv.remap(any(), mat(h, w, pick { 'float32', 'float32', 'int16', 'float64' }, two and 2 or 1, true), not two and mat(R(9) == 1 and side() or h, w, 'float32', 1, true) or nil, pick(hows), pick(borders), fill()) end,
  function() return cv.resize(any(), len(), len(), pick(hows)) end,
  function() local k = mat(R(1, 9), R(1, 9), pick(kinds), 1) return pick { cv.erode, cv.dilate } (any(), k, R(0, 3)) end,
  function() local k = mat(R(1, 5), R(1, 5), pick { 'int8', 'int32', 'uint8' }, 1, true) return cv.morphology_ex(any(), pick { 0, 1, 2, 3, 4, 5, 6, 7, 8, -1 }, k, R(0, 3)) end,
}
local good = 0
for _ = 1, tonumber(FUZZ_N) or 1000 do
  local c0 = os.clock() local ok, m = pcall(pick(calls)) if ok then good = good + 1 if type(m) == 'userdata' and m.bytes then local _ = #m:bytes() end end
  if os.clock() - c0 > 25 then error('slow') end
end
sys.log(good, 'calls gave a matrix')
if good < (tonumber(FUZZ_N) or 1000) / 4 then error('nearly every call was refused: ' .. good) end
