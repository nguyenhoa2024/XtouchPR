-- image.cv with awkward matrices (one row, one column, no rows at all, every type), keypoints and points that are no numbers, and options at the edge (tests/fuzz.c, built with ASan/UBSan). A Lua error is fine.
local seed = tonumber(FUZZ_SEED) or 1 math.randomseed(seed)
local R = math.random local cv = require('image.cv') local mat = cv.mat
local types = { 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64' }
local nan, inf = 0 / 0, math.huge
local function pick(t) return t[R(#t)] end
local empty = {} for _, k in ipairs { 'orb', 'sift', 'akaze' } do local ok, p, d = pcall(function() return cv.features2d[k]():detect_and_compute(mat.zeros(90, 90)) end) if ok and type(d) == 'userdata' then empty[#empty + 1] = d end end
local function noise(h, w, t, c) local m = mat.zeros(h, w, (t or 'uint8') .. 'c' .. (c or 1)) for _ = 1, math.min(h * w, 400) do m:set(R(0, h - 1), R(0, w - 1), R(0, 255), R(0, (c or 1) - 1)) end return m end
local function m8() return noise(pick { 1, 2, 7, 16, 40, 97 }, pick { 1, 2, 7, 16, 40, 97 }) end
-- regions and other shapes of matrices that are still in use, or were
local shown = {}
local function view() local m = #shown > 0 and R(4) > 1 and pick(shown) or noise(R(1, 30), R(1, 30), pick(types), R(2) == 1 and 1 or R(1, 4)) if R(8) == 1 then collectgarbage() end
  local ok, v = pcall(function() local r, c, ch = m:rows(), m:cols(), m:channels() if R(3) == 1 then local n = r * c * ch local a = pick { 1, r, n } return m:reshape(a, n // a) end local x, y = R(0, c - 1), R(0, r - 1) return m:roi(x, y, R(1, c - x), R(1, r - y)) end)
  if not ok then return m end shown[R(1, 12)] = R(2) == 1 and v or m return v end
local function any() local k = R(12) if R(4) == 1 then return view() elseif R(40) == 1 then return noise(R(1, 6), R(1, 6), pick(types), pick { 5, 63, 64, 65, 200, 512 }) end if k == 1 and #empty > 0 then return pick(empty) elseif k <= 6 then return m8() elseif k == 7 then return noise(R(1, 40), R(1, 40), 'uint8', 3) end return noise(R(1, 30), R(1, 30), pick(types), R(1, 4)) end
local odd = { nan, inf, -inf, 1e300, -1e300, 1e9, -1e9, 2147483647, -2147483648, 0, 0.5, -1, 1, 3, 1 << 40 }
local function num() local k = R(8) if k == 1 then return pick(odd) elseif k <= 5 then return R(-2, 40) end return R() * 60 - 5 end
local function pts(n) local o = {} for i = 1, n or R(0, 9) do o[i] = { x = num(), y = num() } end return o end
local function kps() local o = {} for i = 1, R(0, 6) do o[i] = { x = num(), y = num(), size = num(), angle = num(), response = num(), octave = R(3) > 1 and R(-1, 4) or pick { 255, 256, 1 << 16, 127, 128, 2147483647, -2147483648, 511, 65535 }, class_id = R(3) > 1 and R(0, 5) or pick { -1, 2147483647, 100 } } end return o end
local words = { 'binary', 'nearest', 'linear', 'cubic', 'area', 'lanczos4', 'constant', 'replicate', 'reflect', 'reflect101', 'wrap', 'otsu', 'mean', 'gaussian', 'tree', 'external', 'none', 'simple', 'l1', 'l2', 'rect', 'cross', 'ellipse', 'open', 'close', 'bgr2gray', 'gray2bgr', 'bgr2hsv', 'ransac', 'lmeds', 'uint8', 'float32', 'sum', 'max', 'eq', '.png', '.jpg', '.bmp', '.tiff' }
local names = { 'ksize', 'border_type', 'interpolation', 'dtype', 'ddepth', 'scale', 'delta', 'anchor_x', 'anchor_y', 'iterations', 'mask', 'win_size', 'max_level', 'max_count', 'epsilon', 'levels', 'max_features', 'scale_factor', 'fast_threshold', 'octaves', 'octave_layers', 'threshold', 'contrast_threshold', 'edge_threshold', 'sigma', 'hessian_threshold', 'extended', 'upright', 'thresh', 'pattern_scale', 'method', 'confidence', 'max_iters', 'refine_iters', 'history', 'detect_shadows', 'width', 'height', 'inplace', 'return_image', 'radius', 'win_stride', 'padding', 'min_neighbors', 'min_size', 'max_size', 'poly_n', 'winsize', 'pyr_scale', 'var_threshold', 'preset', 'finest_scale' }
local function opts() local o = {} for _ = 1, R(0, 4) do local k = R(6) o[pick(names)] = k == 1 and pick(words) or k == 2 and (R(2) == 1) or k == 3 and any() or num() end return o end
local objects = {}
local function val() local k = R(20) if k <= 8 then return any() elseif k <= 12 then return num() elseif k == 13 then return pts() elseif k == 14 then return opts() elseif k == 15 then return pick(words) elseif k == 16 then return kps() elseif k == 17 then return { any(), any(), any() } elseif k == 18 then return { num(), num(), num(), num() } elseif k == 19 then return nil end return R(2) == 1 end
local list = {} local function add(t, n) for k, f in pairs(t) do if type(k) == 'string' and k ~= '__index' then if type(f) == 'function' then if not (k:find('write') or k:find('wait') or k:find('show') or k:find('^imread')) then list[#list + 1] = { n .. k, f } end elseif type(f) == 'table' and n == '' and k ~= 'mat' then add(f, k .. '.') end end end end
add(cv, '') add(mat, 'mat.') table.sort(list, function(a, b) return a[1] < b[1] end)
local function call(name, f, ...)
  if FUZZ_TRACE then sys.log('> ' .. name) end local c0 = os.clock() local r = table.pack(pcall(f, ...)) local c = os.clock() - c0 if c > 25 then error(('slow: %s %.1f s'):format(name, c)) end
  for i = 2, math.min(r.n, 4) do local v = r[i] if type(v) == 'userdata' then local mt = getmetatable(v) if mt ~= getmetatable(empty[1]) and type(mt) == 'table' then objects[#objects % 24 + 1] = v end end end
end
local kinds = { 'orb', 'sift', 'akaze', 'brisk', 'surf' }
for i = 1, tonumber(FUZZ_N) or 1000 do
  local k = R(10)
  if k <= 6 then local e = pick(list) local a, n = {}, R(1, 7) for q = 1, n do a[q] = val() end if R(4) > 1 then a[1] = any() end call(e[1], e[2], table.unpack(a, 1, n))
  elseif k <= 8 then                                                       -- detectors with the script's own keypoints and options
    local n = pick(kinds) local o = R(3) == 1 and opts() or nil local ok, d = pcall((cv.features2d[n] or cv.xfeatures2d[n]), o)
    if ok and d then local g = R(6) == 1 and any() or noise(R(30, 130), R(30, 130)) if R(3) == 1 then call(n .. ' detect', d.detect_and_compute, d, g) else call(n .. ' compute', d.compute, d, g, kps()) end end
  elseif #objects > 0 then local o = pick(objects) local mt = getmetatable(o) local ix = type(mt.__index) == 'table' and mt.__index or mt local fs = {} for q, f in pairs(ix) do if type(f) == 'function' and type(q) == 'string' and q:sub(1, 2) ~= '__' then fs[#fs + 1] = q end end table.sort(fs)
    if #fs > 0 then local q, a, n = pick(fs), {}, R(0, 5) for z = 1, n do a[z] = val() end if R(3) > 1 then a[1] = noise(R(1, 60), R(1, 60)) end call(tostring(mt.__name) .. ':' .. q, ix[q], o, table.unpack(a, 1, n)) end end
end
sys.log(#list, 'functions', #empty, 'matrices without rows')
