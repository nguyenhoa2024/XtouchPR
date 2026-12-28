local cv = require('image.cv')
local OUT = io.open(os.getenv('HOME') .. '/out.txt', 'w')
local function out(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end OUT:write(table.concat(t, '\t'), '\n') end
local function readpgm(path) local f = assert(io.open(path, 'rb')) f:read(2) local w, h = f:read('n', 'n', 'n') f:read(1) local d = f:read('a') f:close() return cv.mat.from_bytes(h, w, 'uint8', d), w, h end
local DIR, LIST = '@DIR@/', '@LIST@/'
local function readppm(path) local f = assert(io.open(path, 'rb')) f:read(2) local w, h = f:read('n', 'n', 'n') f:read(1) local d = f:read('a') f:close() return cv.mat.from_bytes(h, w, 'uint8C3', d), w, h end
