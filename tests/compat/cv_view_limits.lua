local cv = require('image.cv')
local m = cv.mat.zeros(1, 32, 'uint8')
-- The product is 2^64 + 32.
local ok, err = pcall(m.reshape, m, 1824726041, 631832658, 16)
assert(not ok and err:find('must preserve the number of elements', 1, true), 'reshape count overflow')
assert(m:reshape(2.0, 4.0, 4.0, 'extra'):bytes() == m:bytes())
