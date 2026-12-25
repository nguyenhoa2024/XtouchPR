-- image.cv: what the original has inside its groups only: the constructors of cv.mat and its methods bytes, reshape and roi; cv.imgproc.filter_2d, sep_filter_2d, hough_lines, calc_back_project,
-- corner_sub_pix and watershed; cv.imgcodecs; cv.img_hash. The same calls as on the original engine (version 1.3.8-20261225, asked on 2026-12-25 and 2026-12-26) and the lines it printed, one for one.
-- Not compared: the text of OpenCV's own errors (only that the call fails), the bytes of PNG and JPEG files (only what reading them back gives), results that hang on the last digit of float32 sums.
local TRACE = false local TMP = require('lfs').currentdir() .. '/'
local lines = {} local function print(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end lines[#lines + 1] = table.concat(t, '\t') end
local function told(name, want) local i = 0 for x in want:gmatch('[^\n]+') do i = i + 1 if lines[i] ~= x then error(name .. ': want ' .. x:sub(1, 600) .. '\n  have ' .. tostring(lines[i]):sub(1, 600), 0) end end if lines[i + 1] then error(name .. ': one line more: ' .. lines[i + 1]:sub(1, 300), 0) end lines = {} end
local cv = require('image.cv')
local PREC = '%.9g'                                                                             -- how fractions are printed; fewer digits where the last ones hang on the order of the arithmetic
local function fmt(v) if math.type(v) == 'float' then if v == math.floor(v) and math.abs(v) < 1e15 then return ('%d'):format(v) end return PREC:format(v) end return tostring(v) end
local function sh(v, d) d = d or 0
  if type(v) == 'userdata' and cv.mat.is(v) then local c, r = v:size() local n, o = v:channels(), {} if r * c * n > 600 then local h, s = 5381, 0 for y = 0, r - 1 do for x = 0, c - 1 do local q = v:get(y, x) if n == 1 then q = { q } end for i = 1, n do h = (h * 33 + math.floor(q[i])) & 0xffffffffffff s = s + q[i] end end end return ('%s #%x sum %s'):format(tostring(v), h, fmt(s)) end
    for y = 0, r - 1 do for x = 0, c - 1 do local q = v:get(y, x) if n == 1 then o[#o + 1] = fmt(q) else for i = 1, n do q[i] = fmt(q[i]) end o[#o + 1] = '(' .. table.concat(q, ',') .. ')' end end o[#o + 1] = '/' end return tostring(v) .. ' [' .. table.concat(o, ' ') .. ']'
  elseif type(v) == 'table' and d < 4 then local ks = {} for k in pairs(v) do ks[#ks + 1] = k end table.sort(ks, function(x, y) if type(x) == type(y) then return x < y end return type(x) < type(y) end) local o = {} for _, k in ipairs(ks) do o[#o + 1] = tostring(k) .. '=' .. sh(v[k], d + 1) end return '{' .. table.concat(o, ', ') .. '}'
  elseif type(v) == 'string' then if #v > 300 then return 'str#' .. #v end return (('%q'):format(v):gsub('^"%[string \\"[^\n]-\\"%]:%d+: ', '"@ '):gsub('\\\n', '\\n'))
  elseif type(v) == 'number' then return fmt(v) end return tostring(v) end
local function p(name, f, ...) if TRACE then print('> ' .. name) end local r = table.pack(pcall(f, ...)) local o = {} for i = 1, r.n do o[i] = sh(r[i]) end print(name, r.n - 1 .. ':' .. table.concat(o, ' | ')) end
-- only whether it fails: the original answers with OpenCV's own text there
local function e(name, f, ...) if TRACE then print('> ' .. name) end local r = table.pack(pcall(f, ...)) print(name, r[1] and r[2] ~= nil and 'ok' or r[1] and 'nil ' .. type(r[3]) or 'error') end
local function hex(s) if type(s) ~= 'string' then return tostring(s) end return (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
local ft = cv.mat.from_table
local function G(w, h, f) local t = {} for y = 0, h - 1 do for x = 0, w - 1 do t[#t + 1] = f and f(x, y) or (x * 37 + y * 11 + x * y * 7) % 256 end end return ft(h, w, 'uint8', t) end
local function pic(w, h) local a = image.new(w, h) for y = 0, h - 1 do for x = 0, w - 1 do a:set_color(x, y, (x * 37 + y * 11) % 256 << 16 | (x * 5 + y * 53) % 256 << 8 | (x * y * 7 + 13) % 256) end end return a end
do -- 10_mat
local Z, O, I, fb = cv.mat.zeros, cv.mat.ones, cv.mat.eye, cv.mat.from_bytes
p('zeros 2,3', Z, 2, 3) p('zeros f32', Z, 2, 3, 'float32') p('zeros 4th', Z, 2, 3, 'float32', 3) p('zeros c3', Z, 1, 2, 'uint8C3') p('ones', O, 2, 3) p('ones c3', O, 1, 2, 'uint8C3') p('ones f64', O, 2, 2, 'float64') p('eye', I, 3, 3) p('eye 2,3', I, 2, 3, 'float32') p('eye 3,2', I, 3, 2, 'float64') p('eye c3', I, 2, 2, 'uint8C3')
local o = {} for _, w in ipairs { 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64', 'float', 'double', 'UINT8', '8U', '8s', '16u', '16s', '32s', '32f', '64f', '32fc3', 'CV_8U', 'cv_32fc2', 'CV_64FC4', 'CV_8UC(3)', 'uint8C03', 'floatC3', 'u8', 'f32', 'int', 'int64', 'uint8C', 'uint8C0', 'uint8C64', ' uint8', 'uint8 ', 'cv.CV_8U', 'uint8_c3', 'C3', '', '3', 'cv_uint8', 'cv_float', 'uint8c(3', 'uint8c3)', 'cv_cv_8u' } do local ok, m = pcall(Z, 1, 1, w) o[#o + 1] = ('%s=%s'):format(w, ok and m:type() or 'ERR') end print(table.concat(o, '  '))
p('zeros()', Z) p('zeros 2', Z, 2) p('zeros x', Z, 'x', 3) p('zeros 2,{}', Z, 2, {}) p('zeros "2","3"', Z, '2', '3') p('zeros 2.5', Z, 2.5, 3) p('zeros 0,3', Z, 0, 3) p('zeros 2,0', Z, 2, 0) p('zeros -1', Z, -1, 3) p('zeros 1e10', Z, 1e10, 1) p('zeros 2,2^31', Z, 2, 2147483648)
p('zeros nope', Z, 2, 2, 'nope') p('zeros 5', Z, 2, 2, 5) p('zeros true', Z, 2, 2, true) p('zeros {}', Z, 2, 2, {}) p('zeros nil', Z, 2, 2, nil) p('zeros 0,3,zz', Z, 0, 3, 'zz') p('zeros 0,0', Z, 0, 0)
p('zeros direct', function() return cv.mat.zeros() end) p('zeros direct2', function() return cv.mat.zeros(1, 'a') end) p('eye direct', function() return cv.mat.eye(1) end) p('ones direct', function() return cv.mat.ones(1, 1, 3) end)
p('is', function() return cv.mat.is(Z(1, 1)), cv.mat.is(1), cv.mat.is(), cv.mat.is(image.new(1, 1)) end)
p('ft', ft, 2, 2, 'float32', {1.5, 2, 3, 4}) p('ft nil', ft, 2, 2, nil, {1, 2, 3, 4}) p('ft c3', ft, 1, 2, 'uint8C3', {1, 2, 3, 4, 5, 6}) p('ft nested', ft, 2, 2, 'uint8', {{1, 2}, {3, 4}}) p('ft short', ft, 2, 2, 'uint8', {1, 2, 3}) p('ft long', ft, 2, 2, 'uint8', {1, 2, 3, 4, 5}) p('ft empty', ft, 2, 2, 'uint8', {})
p('ft sat', ft, 1, 8, 'uint8', {300, -5, 1.5, 2.5, 0.5, 3.5, 254.5, 255.5}) p('ft i8', ft, 1, 4, 'int8', {-200, 200, -0.5, -1.5}) p('ft u16', ft, 1, 3, 'uint16', {-1, 70000, 2.5}) p('ft i16', ft, 1, 3, 'int16', {-40000, 40000, -1.5}) p('ft i32', ft, 1, 3, 'int32', {-3e9, 3e9, 2.5}) p('ft f64', ft, 1, 2, 'float64', {0.1, 1e300}) p('ft f32', ft, 1, 2, 'float32', {0.1, 16777217})
p('ft str', ft, 1, 2, 'uint8', {'7', 'x'}) p('ft str2', ft, 1, 2, 'uint8', {'7', 8}) p('ft bool', ft, 1, 2, 'uint8', {true, 8}) p('ft hole', ft, 1, 3, 'uint8', {1, nil, 3})
p('ft()', ft) p('ft 2', ft, 2) p('ft 2,2', ft, 2, 2) p('ft 2,2,{}', ft, 2, 2, {}) p('ft 2,2,f32', ft, 2, 2, 'float32') p('ft vals str', ft, 1, 2, 'uint8', 'ab') p('ft 0', ft, 0, 2, 'uint8', {}) p('ft bad type', ft, 1, 2, 'zz', {1, 2}) p('ft num type', ft, 1, 2, 5, {1, 2}) p('ft zz no list', ft, 2, 2, 'zz') p('ft 0 zz', ft, 0, 2, 'zz', 1) p('ft 0 list', ft, 0, 2, 'uint8', 1)
p('ft direct', function() return cv.mat.from_table(1, 2, 'uint8', {1}) end) p('ft direct inner', function() return cv.mat.from_table(1, 2, 'uint8', {1, {}}) end)
p('fb', fb, 2, 2, 'uint8', 'abcd') p('fb nil', fb, 2, 2, nil, 'abcd') p('fb c2', fb, 1, 2, 'uint8C2', 'abcd') p('fb f32', fb, 1, 2, 'float32', string.pack('<ff', 1.5, -2)) p('fb i16', fb, 1, 2, 'int16', string.pack('<hh', -3, 500)) p('fb f64', fb, 1, 1, 'float64', string.pack('<d', 0.1))
p('fb()', fb) p('fb 2', fb, 2) p('fb 2,2', fb, 2, 2) p('fb 2,2,abcd', fb, 2, 2, 'abcd') p('fb 2,2,uint8', fb, 2, 2, 'uint8') p('fb short', fb, 2, 2, 'uint8', 'abc') p('fb long', fb, 2, 2, 'uint8', 'abcde') p('fb num', fb, 1, 2, 'uint8', 12) p('fb tbl', fb, 1, 2, 'uint8', {}) p('fb 0', fb, 0, 2, 'uint8', '') p('fb direct', function() return cv.mat.from_bytes(1, 2, 'uint8', 'a') end)
-- methods
local m = ft(2, 3, 'uint8', {1, 2, 3, 4, 5, 6}) local f = I(2, 3, 'float32') local c = ft(1, 2, 'uint8C3', {1, 2, 3, 4, 5, 6})
p('get', function() return m:get(0, 0), m:get(1, 2), m:get(1, 1, 0), f:get(0, 0), math.type(f:get(0, 0)), math.type(m:get(0, 0)), math.type(ft(1, 1, 'int32', {5}):get(0, 0)), math.type(ft(1, 1, 'float64', {5}):get(0, 0)) end)
p('get c', function() return c:get(0, 1), c:get(0, 1, 2) end)
p('get()', function() return m:get() end) p('get(0)', function() return m:get(0) end) p('get(5)', function() return m:get(5) end) p('get row', function() return m:get(2, 0) end) p('get neg', function() return m:get(-1, 0) end) p('get col', function() return m:get(0, 3) end) p('get ch', function() return m:get(0, 0, 1) end) p('get c ch', function() return c:get(0, 0, 3) end) p('get frac', function() return m:get(0.5, 1) end) p('get str', function() return m:get('1', '2') end) p('get tbl', function() return m:get({}, 1) end)
p('get fn', function() return m.get(m, 1, 0) end) p('get fn bad', function() return m.get(m, 9, 0) end) p('get fn self', function() return m.get(1, 0, 0) end) p('get no self', function() return m.get() end)
p('set', function() return m:set(0, 1, 77), m:get(0, 1) end) p('set sat', function() m:set(0, 0, 300) local a = m:get(0, 0) m:set(0, 0, 2.5) local b = m:get(0, 0) m:set(0, 0, -1) return a, b, m:get(0, 0) end) p('set str', function() m:set(0, 0, '5') return m:get(0, 0) end) p('set ch0', function() m:set(0, 0, 6, 0) return m:get(0, 0) end)
p('set()', function() return m:set() end) p('set(0)', function() return m:set(0) end) p('set(0,0)', function() return m:set(0, 0) end) p('set row', function() return m:set(5, 0, 1) end) p('set col', function() return m:set(0, 5, 1) end) p('set tbl', function() return m:set(0, 0, {3}) end) p('set ch1', function() return m:set(0, 0, 6, 1) end) p('set ch str', function() return m:set(0, 0, 6, 'a') end) p('set v str', function() return m:set(0, 0, 'a') end)
p('c set', function() c:set(0, 0, {9, 8, 7}) return c:get(0, 0) end) p('c set v,ch', function() c:set(0, 1, 9, 2) return c:get(0, 1) end) p('c set n', function() return c:set(0, 0, 9) end) p('c set t,ch', function() return c:set(0, 1, {7, 8, 9}, 2) end) p('c set long', function() return c:set(0, 1, {7, 8, 9, 10}) end) p('c set short', function() return c:set(0, 1, {7, 8}) end) p('c set str', function() return c:set(0, 1, {7, '8', 'x'}) end) p('c set strs', function() c:set(0, 1, {'1', '2', '3'}) return c:get(0, 1) end) p('c after', function() return c end)
p('bytes', function() return hex(m:bytes()), hex(f:bytes()), hex(c:bytes()), hex(ft(1, 2, 'int16', {-2, 258}):bytes()) end) p('bytes arg', function() return #m:bytes(1) end) p('bytes round', function() local a = ft(2, 2, 'float64', {1.25, 2, 3, 4}) return fb(2, 2, 'float64', a:bytes()) end)
local q = ft(2, 3, 'uint8', {1, 2, 3, 4, 5, 6})
p('reshape 1,6', function() return q:reshape(1, 6) end) p('reshape 3,2', function() return q:reshape(3, 2) end) p('reshape 6,1', function() return q:reshape(6, 1) end) p('reshape c', function() return c:reshape(2, 1) end) p('reshape()', function() return q:reshape() end) p('reshape(1)', function() return q:reshape(1) end) p('reshape 1,3', function() return q:reshape(1, 3) end) p('reshape 0,3', function() return q:reshape(0, 3) end) p('reshape 1,0', function() return q:reshape(1, 0) end) p('reshape a', function() return q:reshape('a') end) p('reshape 1.5', function() return q:reshape(1.5, 4) end)
p('reshape 3,1,2', function() return q:reshape(3, 1, 2) end) p('reshape 1,3,2', function() return q:reshape(1, 3, 2) end) p('reshape 1,6,1', function() return q:reshape(1, 6, 1) end) p('reshape 1,6,"a"', function() return q:reshape(1, 6, 'a') end)
p('roi', function() return q:roi(1, 0, 2, 2), q:roi(1, 1, 2, 1), q:roi(0, 0, 3, 2), c:roi(1, 0, 1, 1) end) p('roi()', function() return q:roi() end) p('roi 3', function() return q:roi(1, 0, 2) end) p('roi out', function() return q:roi(1, 0, 3, 2) end) p('roi 0', function() return q:roi(0, 0, 0, 1) end) p('roi neg', function() return q:roi(-1, 0, 1, 1) end) p('roi tbl', function() return q:roi({}) end) p('roi frac', function() return q:roi(0.5, 0, 1, 1) end)
told('10_mat', [=====[
zeros 2,3	1:true | cv.mat(3x2x1 uint8) [0 0 0 / 0 0 0 /]
zeros f32	1:true | cv.mat(3x2x1 float32) [0 0 0 / 0 0 0 /]
zeros 4th	1:true | cv.mat(3x2x1 float32) [0 0 0 / 0 0 0 /]
zeros c3	1:true | cv.mat(2x1x3 uint8) [(0,0,0) (0,0,0) /]
ones	1:true | cv.mat(3x2x1 uint8) [1 1 1 / 1 1 1 /]
ones c3	1:true | cv.mat(2x1x3 uint8) [(1,1,1) (1,1,1) /]
ones f64	1:true | cv.mat(2x2x1 float64) [1 1 / 1 1 /]
eye	1:true | cv.mat(3x3x1 uint8) [1 0 0 / 0 1 0 / 0 0 1 /]
eye 2,3	1:true | cv.mat(3x2x1 float32) [1 0 0 / 0 1 0 /]
eye 3,2	1:true | cv.mat(2x3x1 float64) [1 0 / 0 1 / 0 0 /]
eye c3	1:true | cv.mat(2x2x3 uint8) [(1,0,0) (0,0,0) / (0,0,0) (1,0,0) /]
uint8=uint8C1  int8=int8C1  uint16=uint16C1  int16=int16C1  int32=int32C1  float32=float32C1  float64=float64C1  float=float32C1  double=float64C1  UINT8=uint8C1  8U=uint8C1  8s=int8C1  16u=uint16C1  16s=int16C1  32s=int32C1  32f=float32C1  64f=float64C1  32fc3=float32C3  CV_8U=uint8C1  cv_32fc2=float32C2  CV_64FC4=float64C4  CV_8UC(3)=uint8C3  uint8C03=uint8C3  floatC3=float32C3  u8=ERR  f32=ERR  int=ERR  int64=ERR  uint8C=ERR  uint8C0=ERR  uint8C64=uint8C64   uint8=ERR  uint8 =ERR  cv.CV_8U=ERR  uint8_c3=ERR  C3=ERR  =ERR  3=ERR  cv_uint8=uint8C1  cv_float=float32C1  uint8c(3=ERR  uint8c3)=ERR  cv_cv_8u=ERR
zeros()	1:false | "bad argument #1 to '?' (number expected, got no value)"
zeros 2	1:false | "bad argument #2 to '?' (number expected, got no value)"
zeros x	1:false | "bad argument #1 to '?' (number expected, got string)"
zeros 2,{}	1:false | "bad argument #2 to '?' (number expected, got table)"
zeros "2","3"	1:true | cv.mat(3x2x1 uint8) [0 0 0 / 0 0 0 /]
zeros 2.5	1:false | "bad argument #1 to '?' (number has no integer representation)"
zeros 0,3	1:false | "bad argument #1 to '?' (rows must be positive)"
zeros 2,0	1:false | "bad argument #2 to '?' (cols must be positive)"
zeros -1	1:false | "bad argument #1 to '?' (rows must be positive)"
zeros 1e10	1:false | "bad argument #1 to '?' (integer out of range)"
zeros 2,2^31	1:false | "bad argument #2 to '?' (integer out of range)"
zeros nope	1:false | "bad argument #3 to '?' (invalid matrix type or channel count)"
zeros 5	1:false | "bad argument #3 to '?' (invalid matrix type or channel count)"
zeros true	1:false | "bad argument #3 to '?' (string expected, got boolean)"
zeros {}	1:false | "bad argument #3 to '?' (string expected, got table)"
zeros nil	1:true | cv.mat(2x2x1 uint8) [0 0 / 0 0 /]
zeros 0,3,zz	1:false | "bad argument #1 to '?' (rows must be positive)"
zeros 0,0	1:false | "bad argument #1 to '?' (rows must be positive)"
zeros direct	1:false | "@ bad argument #1 to 'zeros' (number expected, got no value)"
zeros direct2	1:false | "@ bad argument #2 to 'zeros' (number expected, got string)"
eye direct	1:false | "@ bad argument #2 to 'eye' (number expected, got no value)"
ones direct	1:false | "@ bad argument #3 to 'ones' (invalid matrix type or channel count)"
is	4:true | true | false | false | false
ft	1:true | cv.mat(2x2x1 float32) [1.5 2 / 3 4 /]
ft nil	1:true | cv.mat(2x2x1 uint8) [1 2 / 3 4 /]
ft c3	1:true | cv.mat(2x1x3 uint8) [(1,2,3) (4,5,6) /]
ft nested	1:false | "bad argument #4 to '?' (matrix element count mismatch)"
ft short	1:false | "bad argument #4 to '?' (matrix element count mismatch)"
ft long	1:false | "bad argument #4 to '?' (matrix element count mismatch)"
ft empty	1:false | "bad argument #4 to '?' (matrix element count mismatch)"
ft sat	1:true | cv.mat(8x1x1 uint8) [255 0 2 3 1 4 255 255 /]
ft i8	1:true | cv.mat(4x1x1 int8) [-128 127 -1 -2 /]
ft u16	1:true | cv.mat(3x1x1 uint16) [0 65535 3 /]
ft i16	1:true | cv.mat(3x1x1 int16) [-32768 32767 -2 /]
ft i32	1:true | cv.mat(3x1x1 int32) [-2147483648 2147483647 3 /]
ft f64	1:true | cv.mat(2x1x1 float64) [0.1 1e+300 /]
ft f32	1:true | cv.mat(2x1x1 float32) [0.100000001 16777216 /]
ft str	1:false | "bad argument #-1 to '?' (number expected, got string)"
ft str2	1:true | cv.mat(2x1x1 uint8) [7 8 /]
ft bool	1:false | "bad argument #-1 to '?' (number expected, got boolean)"
ft hole	1:false | "bad argument #-1 to '?' (number expected, got nil)"
ft()	1:false | "bad argument #1 to '?' (number expected, got no value)"
ft 2	1:false | "bad argument #2 to '?' (number expected, got no value)"
ft 2,2	1:false | "bad argument #4 to '?' (table expected, got no value)"
ft 2,2,{}	1:false | "bad argument #3 to '?' (string expected, got table)"
ft 2,2,f32	1:false | "bad argument #4 to '?' (table expected, got no value)"
ft vals str	1:false | "bad argument #4 to '?' (table expected, got string)"
ft 0	1:false | "bad argument #1 to '?' (rows must be positive)"
ft bad type	1:false | "bad argument #3 to '?' (invalid matrix type or channel count)"
ft num type	1:false | "bad argument #3 to '?' (invalid matrix type or channel count)"
ft zz no list	1:false | "bad argument #3 to '?' (invalid matrix type or channel count)"
ft 0 zz	1:false | "bad argument #1 to '?' (rows must be positive)"
ft 0 list	1:false | "bad argument #1 to '?' (rows must be positive)"
ft direct	1:false | "@ bad argument #4 to 'from_table' (matrix element count mismatch)"
ft direct inner	1:false | "@ bad argument #-1 to 'from_table' (number expected, got table)"
fb	1:true | cv.mat(2x2x1 uint8) [97 98 / 99 100 /]
fb nil	1:true | cv.mat(2x2x1 uint8) [97 98 / 99 100 /]
fb c2	1:true | cv.mat(2x1x2 uint8) [(97,98) (99,100) /]
fb f32	1:true | cv.mat(2x1x1 float32) [1.5 -2 /]
fb i16	1:true | cv.mat(2x1x1 int16) [-3 500 /]
fb f64	1:true | cv.mat(1x1x1 float64) [0.1 /]
fb()	1:false | "bad argument #1 to '?' (number expected, got no value)"
fb 2	1:false | "bad argument #2 to '?' (number expected, got no value)"
fb 2,2	1:false | "bad argument #4 to '?' (string expected, got no value)"
fb 2,2,abcd	1:false | "bad argument #3 to '?' (invalid matrix type or channel count)"
fb 2,2,uint8	1:false | "bad argument #4 to '?' (string expected, got no value)"
fb short	1:false | "bad argument #4 to '?' (matrix byte count mismatch)"
fb long	1:false | "bad argument #4 to '?' (matrix byte count mismatch)"
fb num	1:false | "bad argument #4 to '?' (string expected, got number)"
fb tbl	1:false | "bad argument #4 to '?' (string expected, got table)"
fb 0	1:false | "bad argument #1 to '?' (rows must be positive)"
fb direct	1:false | "@ bad argument #4 to 'from_bytes' (matrix byte count mismatch)"
get	8:true | 1 | 6 | 5 | 1 | "float" | "integer" | "integer" | "float"
get c	2:true | {1=4, 2=5, 3=6} | 6
get()	1:false | "@ bad argument #1 to 'get' (number expected, got no value)"
get(0)	1:false | "@ bad argument #2 to 'get' (number expected, got no value)"
get(5)	1:false | "@ bad argument #2 to 'get' (number expected, got no value)"
get row	1:false | "@ bad argument #1 to 'get' (row out of bounds)"
get neg	1:false | "@ bad argument #1 to 'get' (row out of bounds)"
get col	1:false | "@ bad argument #2 to 'get' (column out of bounds)"
get ch	1:false | "@ bad argument #3 to 'get' (channel out of bounds)"
get c ch	1:false | "@ bad argument #3 to 'get' (channel out of bounds)"
get frac	1:false | "@ bad argument #1 to 'get' (number has no integer representation)"
get str	1:true | 6
get tbl	1:false | "@ bad argument #1 to 'get' (number expected, got table)"
get fn	1:true | 4
get fn bad	1:false | "@ bad argument #2 to 'get' (row out of bounds)"
get fn self	1:false | "@ bad argument #1 to 'get' (cv.mat expected, got number)"
get no self	1:false | "@ bad argument #1 to 'get' (cv.mat expected, got no value)"
set	2:true | cv.mat(3x2x1 uint8) [1 77 3 / 4 5 6 /] | 77
set sat	3:true | 255 | 3 | 0
set str	1:true | 5
set ch0	1:true | 6
set()	1:false | "@ bad argument #1 to 'set' (number expected, got no value)"
set(0)	1:false | "@ bad argument #2 to 'set' (number expected, got no value)"
set(0,0)	1:false | "@ bad argument #3 to 'set' (number expected, got no value)"
set row	1:false | "@ bad argument #1 to 'set' (row out of bounds)"
set col	1:false | "@ bad argument #2 to 'set' (column out of bounds)"
set tbl	1:false | "@ bad argument #3 to 'set' (number expected, got table)"
set ch1	1:false | "@ bad argument #4 to 'set' (channel out of bounds)"
set ch str	1:false | "@ bad argument #4 to 'set' (number expected, got string)"
set v str	1:false | "@ bad argument #3 to 'set' (number expected, got string)"
c set	1:true | {1=9, 2=8, 3=7}
c set v,ch	1:true | {1=4, 2=5, 3=9}
c set n	1:false | "@ bad argument #3 to 'set' (table expected, got number)"
c set t,ch	1:false | "@ bad argument #3 to 'set' (number expected, got table)"
c set long	1:false | "@ bad argument #3 to 'set' (channel count mismatch)"
c set short	1:false | "@ bad argument #3 to 'set' (channel count mismatch)"
c set str	1:false | "@ bad argument #-2 to 'set' (number expected, got string)"
c set strs	1:true | {1=1, 2=2, 3=3}
c after	1:true | cv.mat(2x1x3 uint8) [(9,8,7) (1,2,3) /]
bytes	4:true | "064d03040506" | "0000803f0000000000000000000000000000803f00000000" | "090807010203" | "feff0201"
bytes arg	1:true | 6
bytes round	1:true | cv.mat(2x2x1 float64) [1.25 2 / 3 4 /]
reshape 1,6	1:true | cv.mat(6x1x1 uint8) [1 2 3 4 5 6 /]
reshape 3,2	1:true | cv.mat(2x3x1 uint8) [1 2 / 3 4 / 5 6 /]
reshape 6,1	1:true | cv.mat(1x6x1 uint8) [1 / 2 / 3 / 4 / 5 / 6 /]
reshape c	1:true | cv.mat(1x2x3 uint8) [(9,8,7) / (1,2,3) /]
reshape()	1:false | "@ bad argument #1 to 'reshape' (number expected, got no value)"
reshape(1)	1:false | "@ bad argument #2 to 'reshape' (number expected, got no value)"
reshape 1,3	1:false | "@ bad argument #2 to 'reshape' (reshape dimensions and channels must preserve the number of elements)"
reshape 0,3	1:false | "@ bad argument #1 to 'reshape' (dimensions must be positive)"
reshape 1,0	1:false | "@ bad argument #1 to 'reshape' (dimensions must be positive)"
reshape a	1:false | "@ bad argument #1 to 'reshape' (number expected, got string)"
reshape 1.5	1:false | "@ bad argument #1 to 'reshape' (number has no integer representation)"
reshape 3,1,2	1:true | cv.mat(1x3x2 uint8) [(1,2) / (3,4) / (5,6) /]
reshape 1,3,2	1:true | cv.mat(3x1x2 uint8) [(1,2) (3,4) (5,6) /]
reshape 1,6,1	1:true | cv.mat(6x1x1 uint8) [1 2 3 4 5 6 /]
reshape 1,6,"a"	1:false | "@ bad argument #3 to 'reshape' (number expected, got string)"
roi	4:true | cv.mat(2x2x1 uint8) [2 3 / 5 6 /] | cv.mat(2x1x1 uint8) [5 6 /] | cv.mat(3x2x1 uint8) [1 2 3 / 4 5 6 /] | cv.mat(1x1x3 uint8) [(1,2,3) /]
roi()	1:false | "@ bad argument #1 to 'roi' (number expected, got no value)"
roi 3	1:false | "@ bad argument #4 to 'roi' (number expected, got no value)"
roi out	1:false | "@ bad argument #1 to 'roi' (ROI outside matrix)"
roi 0	1:false | "@ bad argument #1 to 'roi' (ROI outside matrix)"
roi neg	1:false | "@ bad argument #1 to 'roi' (ROI outside matrix)"
roi tbl	1:false | "@ bad argument #1 to 'roi' (number expected, got table)"
roi frac	1:false | "@ bad argument #1 to 'roi' (number has no integer representation)"
]=====]) end
do -- 20_filter
local f2, sf = cv.imgproc.filter_2d, cv.imgproc.sep_filter_2d
local g = G(5, 4) local P = pic(4, 3)
local k1, k2, k3 = ft(3, 3, 'float32', {0, 0, 0, 0, 1, 0, 0, 0, 0}), ft(3, 3, 'float32', {1, 1, 1, 1, 1, 1, 1, 1, 1}), ft(3, 3, 'float32', {0, 0, 0, 1, 0, -1, 0, 0, 0})
p('f2 same', f2, g, k1) p('f2 sum', f2, g, k2) p('f2 diff', f2, g, k3) p('f2 {}', f2, g, k3, {}) p('f2 flat', function() return cv.filter_2d, g.filter_2d, cv.sep_filter_2d, cv.hough_lines, cv.imread, cv.average_hash end)
local function t(name, o, k, a) if o then o.ddepth = o.ddepth or 'int16' end p(name, f2, a or g, k or k3, o) end local function te(name, o, k, a) if o then o.ddepth = o.ddepth or 'int16' end e(name, f2, a or g, k or k3, o) end
t('i16', {}) t('f32', {ddepth = 'float32'}) t('f64', {ddepth = 'float64'}) t('u16', {ddepth = 'uint16'}) t('u8', {ddepth = 'uint8'}) for d = -2, 7 do if d == 1 or d == 4 then te('ddepth ' .. d, {ddepth = d}) else t('ddepth ' .. d, {ddepth = d}) end end
t('ddepth 3.0', {ddepth = 3.0}) t('ddepth 3.5', {ddepth = 3.5}) t('ddepth true', {ddepth = true}) t('ddepth zz', {ddepth = 'zz'}) t('ddepth CV_16S', {ddepth = 'CV_16S'}) t('ddepth 16s', {ddepth = '16s'}) t('ddepth int16C1', {ddepth = 'int16C1'}) t('ddepth "3"', {ddepth = '3'}) te('ddepth int8', {ddepth = 'int8'}) te('ddepth int32', {ddepth = 'int32'}) t('ddepth int16C3', {ddepth = 'int16C3'}) t('ddepth {}', {ddepth = {}})
t('delta', {delta = 10}) t('delta .5', {delta = 0.5, ddepth = 'float32'}) t('delta "2"', {delta = '2'}) t('delta x', {delta = 'x'}) t('delta {}', {delta = {}})
t('anchor 0,1', {anchor_x = 0, anchor_y = 1}) t('anchor x', {anchor_x = 0}) t('anchor y', {anchor_y = 0}) t('anchor 2,2', {anchor_x = 2, anchor_y = 2}) t('anchor -1', {anchor_x = -1, anchor_y = -1}) t('anchor str', {anchor_x = 'a'}) t('anchor .5', {anchor_x = 0.5}) te('anchor 5', {anchor_x = 5}) te('anchor -2', {anchor_y = -2}) t('anchor ignored', {anchor = {x = 0, y = 0}})
for _, b in ipairs { 0, 1, 2, 4, 16, 'constant', 'replicate', 'reflect', 'reflect101', 'reflect_101', 'default', 'REPLICATE', 'isolated' } do t('border ' .. b, {border_type = b}) end for _, b in ipairs { 'zz', 'BORDER_REPLICATE', 'border_replicate', 1.0, 1.5, true } do t('border ' .. tostring(b), {border_type = b}) end for _, b in ipairs { -1, 3, 5, 'wrap', 'transparent' } do te('border ' .. b, {border_type = b}) end
t('ignored', {scale = 2, return_image = true, inplace = true, border = 'replicate', dtype = 'float32'}) p('g after', function() return g end)
t('k 2x2', {}, ft(2, 2, 'float32', {1, 0, 0, 0})) t('k 2x2 b', {}, ft(2, 2, 'float32', {0, 0, 0, 1})) t('k 1x2', {}, ft(1, 2, 'float32', {1, -1})) t('k 2x1', {}, ft(2, 1, 'float32', {1, -1})) t('k u8', {}, ft(1, 3, 'uint8', {1, 1, 1})) t('k i16', {}, ft(1, 3, 'int16', {1, 0, -1})) t('k f64', {}, ft(1, 3, 'float64', {0.5, 0, 0.25})) t('k 5x1', {}, ft(5, 1, 'float32', {1, 0, 0, 0, -1})) te('k c3', {}, ft(1, 1, 'float32C3', {1, 2, 3})) te('k pic', {}, P)
t('half', {ddepth = 'uint8'}, ft(1, 2, 'float32', {0.5, 0})) t('half delta', {ddepth = 'uint8', delta = 0.5}) t('pic', {ddepth = -1}, ft(1, 1, 'float32', {0.5}), P) t('pic nil', nil, ft(1, 1, 'float32', {0.5}), P)
t('src f32', {ddepth = -1}, ft(1, 3, 'float32', {0.5, 0, 0.25}), ft(1, 4, 'float32', {1.5, 2, 3, 4})) te('src f32 u8', {ddepth = 'uint8'}, ft(1, 3, 'float32', {0.5, 0, 0.25}), ft(1, 4, 'float32', {1.5, 2, 3, 4})) t('src i16', {ddepth = -1}, ft(1, 3, 'float32', {0.5, 0, 0.25}), ft(1, 4, 'int16', {-15, 2, 3, 4})) t('src u16', {ddepth = -1}, ft(1, 3, 'float32', {0.5, 0, 0.25}), ft(1, 4, 'uint16', {15, 2, 3, 60000}))
t('src f64', {ddepth = -1}, ft(1, 3, 'float32', {0.5, 0, 0.25}), ft(1, 4, 'float64', {-15, 2, 3, 4})) te('src i8', {ddepth = -1}, ft(1, 1, 'float32', {1}), ft(1, 2, 'int8', {1, 2})) te('src i32', {ddepth = -1}, ft(1, 1, 'float32', {1}), ft(1, 2, 'int32', {1, 2})) te('src i32 f32', {ddepth = 'float32'}, ft(1, 1, 'float32', {1}), ft(1, 2, 'int32', {1, 2})) te('src u16 i16', {ddepth = 'int16'}, ft(1, 1, 'float32', {1}), ft(1, 2, 'uint16', {1, 2})) te('src i16 u16', {ddepth = 'uint16'}, ft(1, 1, 'float32', {1}), ft(1, 2, 'int16', {1, 2})) te('src f64 f32', {ddepth = 'float32'}, ft(1, 1, 'float32', {1}), ft(1, 2, 'float64', {1, 2}))
p('f2()', f2) p('f2(g)', f2, g) p('f2(g,1)', f2, g, 1) p('f2(g,{})', f2, g, {}) p('f2(1,k)', f2, 1, k1) p('f2 3rd str', f2, g, k3, 'int16') p('f2 3rd num', f2, g, k3, 1) p('f2 direct', function() return cv.imgproc.filter_2d(g) end) p('f2 direct opt', function() return cv.imgproc.filter_2d(g, k3, {ddepth = 'zz'}) end) p('f2 direct border', function() return cv.imgproc.filter_2d(g, k3, {border_type = 'zz'}) end)
-- separable
local kx, ky = ft(1, 3, 'float32', {1, 0, -1}), ft(1, 3, 'float32', {1, 2, 1})
local function s(name, o, a, b, m) p(name, sf, m or g, a or kx, b or ky, o) end local function se(name, o, a, b, m) e(name, sf, m or g, a or kx, b or ky, o) end
s('sf') s('sf i16', {ddepth = 'int16'}) s('sf delta', {ddepth = 'int16', delta = 5}) s('sf anchor', {ddepth = 'int16', anchor_x = 0, anchor_y = 0}) s('sf anchor y2', {ddepth = 'int16', anchor_y = 2}) s('sf replicate', {ddepth = 'int16', border_type = 'replicate'}) s('sf constant', {ddepth = 'int16', border_type = 'constant'}) s('sf zz', {ddepth = 'zz'}) s('sf bzz', {border_type = 'zz'}) se('sf wrap', {border_type = 'wrap'}) se('sf anchor 3', {anchor_x = 3}) se('sf int8', {ddepth = 'int8'})
s('sf col ky', {ddepth = 'int16'}, kx, ft(3, 1, 'float32', {1, 2, 1})) s('sf col kx', {ddepth = 'int16'}, ft(3, 1, 'float32', {1, 0, -1}), ky) se('sf 2x2', {ddepth = 'int16'}, ft(2, 2, 'float32', {1, 0, -1, 3}), ky) s('sf u8 k', {ddepth = 'int16'}, ft(1, 3, 'uint8', {1, 1, 1}), ft(1, 1, 'uint8', {1})) s('sf even', {ddepth = 'int16'}, ft(1, 2, 'float32', {1, -1}), ft(1, 2, 'float32', {1, 1})) s('sf pic', nil, ft(1, 1, 'float32', {0.5}), ft(1, 1, 'float32', {1}), pic(3, 2))
s('sf quarter', nil, ft(1, 3, 'float32', {0.25, 0.5, 0.25}), ft(1, 3, 'float32', {0.25, 0.5, 0.25})) s('sf smooth', nil, ft(1, 3, 'float32', {0.3, 0.4, 0.3}), ft(1, 3, 'float32', {0.3, 0.4, 0.3})) se('sf smooth 5', nil, ft(1, 5, 'float64', {0.1, 0.2, 0.4, 0.2, 0.1}), ft(1, 3, 'float32', {0.3, 0.4, 0.3})) s('sf smooth big', nil, ft(1, 3, 'float32', {0.3, 0.4, 0.3}), ft(1, 3, 'float32', {0.3, 0.4, 0.3}), G(16, 12)) s('sf smooth delta', {delta = 3}, ft(1, 3, 'float32', {0.3, 0.4, 0.3}), ft(1, 3, 'float32', {0.3, 0.4, 0.3}), G(16, 12))
s('sf not smooth', nil, ft(1, 3, 'float32', {0.3, 0.5, 0.2}), ft(1, 3, 'float32', {0.1, 0.5, 0.4}), G(16, 12)) s('sf smooth i16', {ddepth = 'int16'}, ft(1, 3, 'float32', {0.3, 0.4, 0.3}), ft(1, 3, 'float32', {0.3, 0.4, 0.3}), G(16, 12))
PREC = '%.5g' s('sf f32', {ddepth = 'float32'}, ft(1, 3, 'float32', {0.3, 0.5, 0.2}), ft(1, 3, 'float32', {0.1, 0.5, 0.4})) s('sf f64', {ddepth = 'float64'}, ft(1, 3, 'float64', {0.3, 0.5, 0.2}), ft(1, 3, 'float64', {0.1, 0.5, 0.4})) PREC = '%.9g'
p('sf()', sf) p('sf(g)', sf, g) p('sf(g,kx)', sf, g, kx) p('sf 4th', sf, g, kx, ky, 1) p('sf direct', function() return cv.imgproc.sep_filter_2d(g, kx) end)
told('20_filter', [=====[
f2 same	1:true | cv.mat(5x4x1 uint8) [0 37 74 111 148 / 11 55 99 143 187 / 22 73 124 175 226 / 33 91 149 207 9 /]
f2 sum	1:true | cv.mat(5x4x1 uint8) [255 255 255 255 255 / 255 255 255 255 255 / 255 255 255 255 255 / 255 255 255 255 255 /]
f2 diff	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
f2 {}	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
f2 flat	6:true | nil | nil | nil | nil | nil | nil
i16	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
f32	1:true | cv.mat(5x4x1 float32) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
f64	1:true | cv.mat(5x4x1 float64) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
u16	1:true | cv.mat(5x4x1 uint16) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
u8	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
ddepth -2	1:false | "bad argument #3 to '?' (invalid ddepth)"
ddepth -1	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
ddepth 0	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
ddepth 1	error
ddepth 2	1:true | cv.mat(5x4x1 uint16) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
ddepth 3	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth 4	error
ddepth 5	1:true | cv.mat(5x4x1 float32) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth 6	1:true | cv.mat(5x4x1 float64) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth 7	1:false | "bad argument #3 to '?' (invalid ddepth)"
ddepth 3.0	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth 3.5	1:false | "bad argument #3 to '?' (invalid ddepth)"
ddepth true	1:false | "bad argument #3 to '?' (invalid ddepth)"
ddepth zz	1:false | "bad argument #3 to '?' (invalid ddepth)"
ddepth CV_16S	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth 16s	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth int16C1	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth "3"	1:false | "bad argument #3 to '?' (invalid ddepth)"
ddepth int8	error
ddepth int32	error
ddepth int16C3	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
ddepth {}	1:false | "bad argument #3 to '?' (invalid ddepth)"
delta	1:true | cv.mat(5x4x1 int16) [10 -64 -64 -64 10 / 10 -78 -78 -78 10 / 10 -92 -92 -92 10 / 10 -106 -106 150 10 /]
delta .5	1:true | cv.mat(5x4x1 float32) [0.5 -73.5 -73.5 -73.5 0.5 / 0.5 -87.5 -87.5 -87.5 0.5 / 0.5 -101.5 -101.5 -101.5 0.5 / 0.5 -115.5 -115.5 140.5 0.5 /]
delta "2"	1:true | cv.mat(5x4x1 int16) [2 -72 -72 -72 2 / 2 -86 -86 -86 2 / 2 -100 -100 -100 2 / 2 -114 -114 142 2 /]
delta x	1:false | "bad argument #-1 to '?' (number expected, got string)"
delta {}	1:false | "bad argument #-1 to '?' (number expected, got table)"
anchor 0,1	1:true | cv.mat(5x4x1 int16) [-74 -74 -74 0 74 / -88 -88 -88 0 88 / -102 -102 -102 0 102 / -116 -116 140 0 -140 /]
anchor x	1:true | cv.mat(5x4x1 int16) [-74 -74 -74 0 74 / -88 -88 -88 0 88 / -102 -102 -102 0 102 / -116 -116 140 0 -140 /]
anchor y	1:true | cv.mat(5x4x1 int16) [0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 / 0 -102 -102 -102 0 /]
anchor 2,2	1:true | cv.mat(5x4x1 int16) [88 0 -88 -88 -88 / 74 0 -74 -74 -74 / 88 0 -88 -88 -88 / 102 0 -102 -102 -102 /]
anchor -1	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
anchor str	1:false | "bad argument #-1 to '?' (number expected, got string)"
anchor .5	1:false | "bad argument #-1 to '?' (number has no integer representation)"
anchor 5	error
anchor -2	error
anchor ignored	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
border 0	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 111 / -55 -88 -88 -88 143 / -73 -102 -102 -102 175 / -91 -116 -116 140 207 /]
border 1	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 -37 / -44 -88 -88 -88 -44 / -51 -102 -102 -102 -51 / -58 -116 -116 140 198 /]
border 2	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 -37 / -44 -88 -88 -88 -44 / -51 -102 -102 -102 -51 / -58 -116 -116 140 198 /]
border 4	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
border 16	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 111 / -55 -88 -88 -88 143 / -73 -102 -102 -102 175 / -91 -116 -116 140 207 /]
border constant	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 111 / -55 -88 -88 -88 143 / -73 -102 -102 -102 175 / -91 -116 -116 140 207 /]
border replicate	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 -37 / -44 -88 -88 -88 -44 / -51 -102 -102 -102 -51 / -58 -116 -116 140 198 /]
border reflect	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 -37 / -44 -88 -88 -88 -44 / -51 -102 -102 -102 -51 / -58 -116 -116 140 198 /]
border reflect101	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
border reflect_101	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
border default	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
border REPLICATE	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 -37 / -44 -88 -88 -88 -44 / -51 -102 -102 -102 -51 / -58 -116 -116 140 198 /]
border isolated	1:true | cv.mat(5x4x1 int16) [-37 -74 -74 -74 111 / -55 -88 -88 -88 143 / -73 -102 -102 -102 175 / -91 -116 -116 140 207 /]
border zz	1:false | "invalid border type: zz"
border BORDER_REPLICATE	1:false | "invalid border type: BORDER_REPLICATE"
border border_replicate	1:false | "invalid border type: border_replicate"
border 1.0	1:false | "invalid border type: 1.0"
border 1.5	1:false | "invalid border type: 1.5"
border true	1:false | "bad argument #-1 to '?' (string expected, got boolean)"
border -1	error
border 3	error
border 5	error
border wrap	error
border transparent	error
ignored	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
g after	1:true | cv.mat(5x4x1 uint8) [0 37 74 111 148 / 11 55 99 143 187 / 22 73 124 175 226 / 33 91 149 207 9 /]
k 2x2	1:true | cv.mat(5x4x1 int16) [55 11 55 99 143 / 37 0 37 74 111 / 55 11 55 99 143 / 73 22 73 124 175 /]
k 2x2 b	1:true | cv.mat(5x4x1 int16) [0 37 74 111 148 / 11 55 99 143 187 / 22 73 124 175 226 / 33 91 149 207 9 /]
k 1x2	1:true | cv.mat(5x4x1 int16) [37 -37 -37 -37 -37 / 44 -44 -44 -44 -44 / 51 -51 -51 -51 -51 / 58 -58 -58 -58 198 /]
k 2x1	1:true | cv.mat(5x4x1 int16) [11 18 25 32 39 / -11 -18 -25 -32 -39 / -11 -18 -25 -32 -39 / -11 -18 -25 -32 217 /]
k u8	1:true | cv.mat(5x4x1 int16) [74 111 222 333 370 / 121 165 297 429 473 / 168 219 372 525 576 / 215 273 447 365 423 /]
k i16	1:true | cv.mat(5x4x1 int16) [0 -74 -74 -74 0 / 0 -88 -88 -88 0 / 0 -102 -102 -102 0 / 0 -116 -116 140 0 /]
k f64	1:true | cv.mat(5x4x1 int16) [28 18 46 74 83 / 41 30 63 96 107 / 55 42 80 118 131 / 68 54 97 77 155 /]
k 5x1	1:true | cv.mat(5x4x1 int16) [0 0 0 0 0 / -22 -36 -50 -64 178 / -22 -36 -50 -64 -78 / 0 0 0 0 0 /]
k c3	error
k pic	error
half	1:true | cv.mat(5x4x1 uint8) [18 0 18 37 56 / 28 6 28 50 72 / 36 11 36 62 88 / 46 16 46 74 104 /]
half delta	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 140 0 /]
pic	1:true | cv.mat(4x3x4 uint8) [(6,0,0,128) (6,2,18,128) (6,5,37,128) (6,8,56,128) / (6,26,6,128) (10,29,24,128) (14,32,42,128) (17,34,61,128) / (6,53,11,128) (14,56,30,128) (20,58,48,128) (28,60,66,128) /]
pic nil	1:true | cv.mat(4x3x4 uint8) [(6,0,0,128) (6,2,18,128) (6,5,37,128) (6,8,56,128) / (6,26,6,128) (10,29,24,128) (14,32,42,128) (17,34,61,128) / (6,53,11,128) (14,56,30,128) (20,58,48,128) (28,60,66,128) /]
src f32	1:true | cv.mat(4x1x1 float32) [1.5 1.5 2 2.25 /]
src f32 u8	error
src i16	1:true | cv.mat(4x1x1 int16) [2 -7 2 2 /]
src u16	1:true | cv.mat(4x1x1 uint16) [2 8 15001 2 /]
src f64	1:true | cv.mat(4x1x1 float64) [1.5 -6.75 2 2.25 /]
src i8	error
src i32	error
src i32 f32	error
src u16 i16	error
src i16 u16	error
src f64 f32	error
f2()	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
f2(g)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
f2(g,1)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
f2(g,{})	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
f2(1,k)	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
f2 3rd str	1:false | "bad argument #3 to '?' (table expected, got string)"
f2 3rd num	1:false | "bad argument #3 to '?' (table expected, got number)"
f2 direct	1:false | "@ bad argument #2 to 'filter_2d' (expected image_object or cv.mat)"
f2 direct opt	1:false | "@ bad argument #3 to 'filter_2d' (invalid ddepth)"
f2 direct border	1:false | "@ invalid border type: zz"
sf	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 76 0 /]
sf i16	1:true | cv.mat(5x4x1 int16) [0 -324 -324 -324 0 / 0 -352 -352 -352 0 / 0 -408 -408 -152 0 / 0 -436 -436 76 0 /]
sf delta	1:true | cv.mat(5x4x1 int16) [5 -319 -319 -319 5 / 5 -347 -347 -347 5 / 5 -403 -403 -147 5 / 5 -431 -431 81 5 /]
sf anchor	1:true | cv.mat(5x4x1 int16) [-352 -352 -352 0 352 / -408 -408 -152 0 152 / -436 -436 76 0 -76 / -408 -408 -152 0 152 /]
sf anchor y2	1:true | cv.mat(5x4x1 int16) [0 -352 -352 -352 0 / 0 -324 -324 -324 0 / 0 -352 -352 -352 0 / 0 -408 -408 -152 0 /]
sf replicate	1:true | cv.mat(5x4x1 int16) [-155 -310 -310 -310 -155 / -176 -352 -352 -352 -176 / -204 -408 -408 -152 52 / -225 -450 -450 318 543 /]
sf constant	1:true | cv.mat(5x4x1 int16) [-129 -236 -236 -236 365 / -220 -352 -352 -352 572 / -292 -408 -408 -152 700 / -255 -334 -334 178 589 /]
sf zz	1:false | "bad argument #4 to '?' (invalid ddepth)"
sf bzz	1:false | "invalid border type: zz"
sf wrap	error
sf anchor 3	error
sf int8	error
sf col ky	1:true | cv.mat(5x4x1 int16) [0 -324 -324 -324 0 / 0 -352 -352 -352 0 / 0 -408 -408 -152 0 / 0 -436 -436 76 0 /]
sf col kx	1:true | cv.mat(5x4x1 int16) [0 -324 -324 -324 0 / 0 -352 -352 -352 0 / 0 -408 -408 -152 0 / 0 -436 -436 76 0 /]
sf 2x2	error
sf u8 k	1:true | cv.mat(5x4x1 int16) [74 111 222 333 370 / 121 165 297 429 473 / 168 219 372 525 576 / 215 273 447 365 423 /]
sf even	1:true | cv.mat(5x4x1 int16) [81 -81 -81 -81 -81 / 81 -81 -81 -81 -81 / 95 -95 -95 -95 -95 / 109 -109 -109 -109 147 /]
sf pic	1:true | cv.mat(3x2x4 uint8) [(6,0,0,128) (6,2,18,128) (6,5,37,128) / (6,26,6,128) (10,29,24,128) (14,32,42,128) /]
sf quarter	1:true | cv.mat(5x4x1 uint8) [26 46 86 127 147 / 33 55 99 143 165 / 48 73 124 159 169 / 55 82 136 159 154 /]
sf smooth	1:true | cv.mat(5x4x1 uint8) [31 48 89 130 147 / 37 55 99 143 161 / 53 73 124 152 165 / 59 80 134 157 168 /]
sf smooth 5	error
sf smooth big	1:true | cv.mat(16x12x1 uint8) [31 48 89 130 171 167 116 70 80 121 163 158 137 102 102 88 / 37 55 99 143 164 147 103 86 107 128 141 131 135 125 115 102 / 53 73 124 152 142 105 95 123 151 141 128 125 122 119 116 127 / 68 91 149 153 117 90 125 160 157 127 124 136 133 127 131 146 / 83 109 151 131 102 113 155 159 136 117 128 139 140 121 132 135 / 98 127 145 123 110 136 147 131 119 107 115 133 151 139 147 145 / 113 145 147 124 126 151 136 130 132 117 111 144 162 130 117 103 / 129 140 141 133 142 143 135 144 145 137 146 171 146 110 109 112 / 144 127 126 134 150 149 134 143 148 157 166 148 119 101 110 116 / 159 122 120 120 135 141 133 139 131 147 136 114 103 119 135 141 / 174 140 145 121 134 133 132 122 114 133 125 115 114 137 133 130 / 180 147 155 111 118 121 143 130 107 125 112 119 121 144 131 119 /]
sf smooth delta	1:true | cv.mat(16x12x1 uint8) [34 51 92 133 174 170 119 73 83 124 166 161 140 105 105 91 / 40 58 102 146 167 150 106 89 110 131 144 134 138 128 118 105 / 56 76 127 155 145 108 98 126 154 144 131 128 125 122 119 130 / 71 94 152 156 120 93 128 163 160 130 127 139 136 130 134 149 / 86 112 154 134 105 116 158 162 139 120 131 142 143 124 135 138 / 101 130 148 126 113 139 150 134 122 110 118 136 154 142 150 148 / 116 148 150 127 129 154 139 133 135 120 114 147 165 133 120 106 / 132 143 144 136 145 146 138 147 148 140 149 174 149 113 112 115 / 147 130 129 137 153 152 137 146 151 160 169 151 122 104 113 119 / 162 125 123 123 138 144 136 142 134 150 139 117 106 122 138 144 / 177 143 148 124 137 136 135 125 117 136 128 118 117 140 136 133 / 183 150 158 114 121 124 146 133 110 128 115 122 124 147 134 122 /]
sf not smooth	1:true | cv.mat(16x12x1 uint8) [26 42 82 123 163 178 129 67 69 110 150 165 142 118 95 81 / 37 56 102 148 174 143 89 84 122 148 143 133 115 117 130 120 / 52 73 126 159 135 88 90 136 168 145 103 113 132 127 123 117 / 66 90 150 165 104 82 135 175 158 118 127 159 142 108 124 153 / 81 108 154 139 99 120 167 157 124 120 128 139 137 132 140 150 / 95 125 153 107 99 145 142 116 119 109 88 118 159 149 128 134 / 110 142 172 125 130 165 125 125 152 113 112 165 169 130 109 119 / 124 139 145 126 147 154 134 156 162 142 164 175 143 103 89 103 / 139 131 106 119 160 135 128 138 133 157 168 142 109 97 120 139 / 153 143 117 122 142 137 147 128 128 146 127 102 96 127 144 136 / 168 160 141 128 116 123 143 124 110 119 131 112 119 143 132 121 / 171 164 146 129 111 119 140 123 105 113 134 117 125 146 128 118 /]
sf smooth i16	1:true | cv.mat(16x12x1 int16) [31 48 89 130 171 167 116 70 80 121 163 158 137 102 102 88 / 37 55 99 143 164 147 103 86 107 128 141 131 135 125 115 102 / 53 73 124 152 142 105 95 123 151 141 128 125 122 119 116 127 / 68 91 149 153 117 90 125 160 157 127 124 136 133 127 131 146 / 83 109 151 131 102 113 155 159 136 117 128 139 140 121 132 135 / 98 127 145 123 110 136 147 131 119 107 115 133 151 139 147 145 / 113 145 147 124 126 151 136 130 132 117 111 144 162 130 117 103 / 129 140 141 133 142 143 135 144 145 137 146 171 146 110 109 112 / 144 127 126 134 150 149 134 143 148 157 166 148 119 101 110 116 / 159 122 120 120 135 141 133 139 131 147 136 114 103 119 135 141 / 174 140 145 121 134 133 132 122 114 133 125 115 114 137 133 130 / 180 147 155 111 118 121 143 130 107 125 112 119 121 144 131 119 /]
sf f32	1:true | cv.mat(5x4x1 float32) [25.75 41.95 82.45 122.95 147.25 / 37.35 55.79 101.89 147.99 175.65 / 51.85 73.09 126.19 158.81 159.95 / 54.75 76.55 131.05 159.95 154.25 /]
sf f64	1:true | cv.mat(5x4x1 float64) [25.75 41.95 82.45 122.95 147.25 / 37.35 55.79 101.89 147.99 175.65 / 51.85 73.09 126.19 158.81 159.95 / 54.75 76.55 131.05 159.95 154.25 /]
sf()	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
sf(g)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
sf(g,kx)	1:false | "bad argument #3 to '?' (expected image_object or cv.mat)"
sf 4th	1:false | "bad argument #4 to '?' (table expected, got number)"
sf direct	1:false | "@ bad argument #3 to 'sep_filter_2d' (expected image_object or cv.mat)"
]=====]) end
do -- 30_lines
local hl, bp = cv.imgproc.hough_lines, cv.imgproc.calc_back_project
local E = G(20, 20, function(x, y) return (x == 5 or y == 12 or x == y) and 255 or 0 end) local pi = math.pi
p('hl 15', hl, E, 1, pi / 180, 15) p('hl 10', hl, E, 1, pi / 180, 10) p('hl 19', hl, E, 1, pi / 180, 19) p('hl 20', hl, E, 1, pi / 180, 20) p('hl 21', hl, E, 1, pi / 180, 21) p('hl rho2', hl, E, 2, pi / 90, 12) p('hl rho .5', hl, E, 0.5, pi / 60, 14) p('hl more args', hl, E, 1, pi / 180, 15, 0, 'a', {}, pi / 2)
p('hl gray', hl, G(6, 6), 1, pi / 8, 3) p('hl pic', function() local r = hl(pic(8, 8), 1, pi / 180, 5) return #r, r[1], r[2], r[3], r[#r] end) p('hl big', function() local r = hl(G(40, 30, function(x, y) return ((x * 7 + y * 13) % 11 == 0 or x + 2 * y == 50) and 200 or 0 end), 1, pi / 180, 12) return #r, r[1], r[2], r[3], r[4], r[#r] end)
p('hl one', hl, G(3, 3, function(x) return x == 1 and 1 or 0 end), 1, pi / 4, 2) p('hl c3', hl, ft(2, 2, 'uint8C3', {1, 0, 0, 1, 0, 0, 0, 0, 0, 1, 1, 1}), 1, pi / 4, 1) p('hl str nums', hl, E, '1', '0.017453292519943', '19')
p('hl()', hl) p('hl(E)', hl, E) p('hl(E,1)', hl, E, 1) p('hl(E,1,t)', hl, E, 1, pi / 180) p('hl rho str', hl, E, 'a', pi / 180, 15) p('hl thr str', hl, E, 1, pi / 180, 'a') p('hl thr 15.5', hl, E, 1, pi / 180, 15.5) p('hl src', hl, 1, 1, 1, 1) p('hl src nil', hl, nil, 1, 1, 1) p('hl src,rho 0', hl, 1, 0, 1, 1)
p('hl rho 0', hl, E, 0, pi / 180, 15) p('hl rho -1', hl, E, -1, pi / 180, 15) p('hl theta 0', hl, E, 1, 0, 15) p('hl theta -1', hl, E, 1, -1, 15) p('hl thr 0', hl, E, 1, 1, 0) p('hl thr -1', hl, E, 1, 1, -1) p('hl all 0', hl, E, 0, 0, 0) p('hl f32', hl, ft(2, 2, 'float32', {1, 0, 0, 1}), 1, pi / 4, 1) p('hl i16', hl, ft(2, 2, 'int16', {1, 0, 0, 1}), 1, pi / 4, 1) p('hl f32 rho 0', hl, ft(2, 2, 'float32', {1, 0, 0, 1}), 0, pi / 4, 1)
p('hl direct', function() return cv.imgproc.hough_lines(E, 1) end)
-- back projection
local g = G(5, 4) local h = cv.calc_hist(g, {hist_size = 8}) p('h', function() return h end)
p('bp', bp, g, h, {0}, {0, 256}) p('bp half', bp, g, h, {0}, {0, 128}) p('bp scale 10', bp, g, h, {0}, {0, 256}, 10) p('bp scale .5', bp, g, h, {0}, {0, 256}, 0.5) p('bp scale -1', bp, g, h, {0}, {0, 256}, -1) p('bp scale 100', bp, g, h, {0}, {0, 256}, 100) p('bp 50..200', bp, g, h, {0}, {50, 200}) p('bp frac', bp, g, h, {0}, {0.5, 100.5}) p('bp row hist', bp, g, ft(1, 8, 'float32', {4, 3, 3, 3, 3, 2, 1, 1}), {0}, {0, 256}) p('bp big hist', bp, g, ft(4, 1, 'float32', {300, -5, 2.5, 3.5}), {0}, {0, 256}) p('bp 256', bp, g, cv.calc_hist(g, {hist_size = 256}), {0}, {0, 256}) p('bp str', bp, g, h, {'0'}, {'0', '256'}, '2')
local t2 = {} for i = 1, 20 do t2[#t2 + 1] = (i * 37) % 256 t2[#t2 + 1] = (i * 91) % 256 end local g2 = ft(4, 5, 'uint8C2', t2) local h2t = {} for i = 1, 16 do h2t[i] = i end local h2 = ft(4, 4, 'float32', h2t)
p('bp 2d', bp, g2, h2, {0, 1}, {0, 256, 0, 256}) p('bp 2d swap', bp, g2, h2, {1, 0}, {0, 256, 0, 256}) p('bp 2d same', bp, g2, h2, {0, 0}, {0, 256, 0, 128}) p('bp 2d 2x3', bp, g2, ft(2, 3, 'float32', {1, 2, 3, 4, 5, 6}), {0, 1}, {0, 256, 0, 256})
local P = pic(4, 3) p('bp pic 0', bp, P, h, {0}, {0, 256}) p('bp pic 2', bp, P, h, {2}, {0, 256}) p('bp pic 3', bp, P, h, {3}, {0, 256}) p('bp f32', bp, ft(1, 4, 'float32', {0.1, 0.3, 0.6, 1.2}), ft(4, 1, 'float32', {1, 2.5, 3, 4}), {0}, {0, 1}) p('bp u16', bp, ft(1, 4, 'uint16', {10, 3, 60, 120}), ft(4, 1, 'float32', {1, 2, 3, 4}), {0}, {0, 100}) e('bp i16', bp, ft(1, 4, 'int16', {-10, 3, 60, 120}), ft(4, 1, 'float32', {1, 2, 3, 4}), {0}, {0, 100}) e('bp f64', bp, ft(1, 4, 'float64', {-10, 3, 60, 120}), ft(4, 1, 'float32', {1, 2, 3, 4}), {0}, {0, 100})
p('bp()', bp) p('bp(g)', bp, g) p('bp(g,1)', bp, g, 1) p('bp(g,h)', bp, g, h) p('bp(g,h,1)', bp, g, h, 1) p('bp(g,h,{})', bp, g, h, {}) p('bp(g,h,{},1)', bp, g, h, {}, 1) p('bp scale tbl', bp, g, h, {0}, {0, 256}, {}) p('bp scale str', bp, g, h, {0}, {0, 256}, 'a') p('bp no ch', bp, g, h, {}, {0, 256}) p('bp 2 ch', bp, g, h, {0, 1}, {0, 256}) p('bp ch 1', bp, g, h, {1}, {0, 256}) p('bp ch -1', bp, g, h, {-1}, {0, 256}) p('bp ch str', bp, g, h, {'a'}, {0, 256}) p('bp ch frac', bp, g, h, {0.5}, {0, 256})
p('bp no range', bp, g, h, {0}, {}) p('bp 3 range', bp, g, h, {0}, {0, 100, 256}) p('bp nested', bp, g, h, {0}, {{0, 256}}) p('bp range str', bp, g, h, {0}, {'a', 256}) p('bp range rev', bp, g, h, {0}, {256, 0}) p('bp range eq', bp, g, h, {0}, {5, 5}) p('bp range inf', bp, g, h, {0}, {0, math.huge}) p('bp range nan', bp, g, h, {0}, {0, 0 / 0})
p('bp hist u8', bp, g, ft(8, 1, 'uint8', {4, 3, 3, 3, 3, 2, 1, 1}), {0}, {0, 256}) p('bp hist f64', bp, g, ft(8, 1, 'float64', {4, 3, 3, 3, 3, 2, 1, 1}), {0}, {0, 256}) p('bp hist c2', bp, g, ft(4, 1, 'float32C2', {1, 2, 3, 4, 5, 6, 7, 8}), {0}, {0, 256}) p('bp hist pic', bp, g, P, {0}, {0, 256}) p('bp 2d one', bp, g2, h2, {0}, {0, 256}) p('bp 2d three', bp, g2, h2, {0, 1, 0}, {0, 256, 0, 256, 0, 256}) p('bp 2d short', bp, g2, h2, {0, 1}, {0, 256}) p('bp 2d oob', bp, g2, h2, {0, 2}, {0, 256, 0, 256})
p('bp order 1', bp, g, ft(8, 1, 'uint8', {4, 3, 3, 3, 3, 2, 1, 1}), 1, 1) p('bp order 2', bp, g, h, {5}, {}) p('bp order 3', bp, g, h, {'a'}, {}) p('bp order 4', bp, g, h, {0, 1}, {}) p('bp order 5', bp, g, h, {0}, {5, 5}, 'a') p('bp order 6', bp, g, h, {5}, {5, 'a'}) p('bp direct', function() return cv.imgproc.calc_back_project(g) end)
told('30_lines', [=====[
hl 15	1:true | {1={rho=0, theta=2.33874106}, 2={rho=0, theta=2.37364769}, 3={rho=5, theta=0}, 4={rho=12, theta=1.55334306}, 5={rho=-5, theta=3.12413931}}
hl 10	1:true | {1={rho=0, theta=2.33874106}, 2={rho=0, theta=2.37364769}, 3={rho=5, theta=0}, 4={rho=12, theta=1.55334306}, 5={rho=-5, theta=3.12413931}, 6={rho=11, theta=1.6406095}, 7={rho=1, theta=2.30383468}, 8={rho=-1, theta=2.40855432}, 9={rho=-4, theta=3.07177949}, 10={rho=6, theta=0.0698131695}, 11={rho=13, theta=1.50098312}}
hl 19	1:true | {1={rho=0, theta=2.33874106}, 2={rho=0, theta=2.37364769}, 3={rho=5, theta=0}, 4={rho=12, theta=1.55334306}, 5={rho=-5, theta=3.12413931}}
hl 20	1:true | {1={rho=0, theta=2.33874106}, 2={rho=0, theta=2.37364769}}
hl 21	1:true | {}
hl rho2	1:true | {1={rho=3, theta=0}, 2={rho=-1, theta=2.33874106}, 3={rho=11, theta=1.53588974}, 4={rho=-5, theta=3.07177949}, 5={rho=5, theta=0.0349065848}, 6={rho=-3, theta=2.47836757}, 7={rho=9, theta=1.71042264}, 8={rho=1, theta=2.23402143}, 9={rho=13, theta=1.39626336}, 10={rho=7, theta=1.81514239}, 11={rho=7, theta=1.88495553}, 12={rho=1, theta=2.16420817}}
hl rho .5	1:true | {1={rho=4.75, theta=0}, 2={rho=11.75, theta=1.57079637}, 3={rho=-0.25, theta=2.3561945}}
hl more args	1:true | {1={rho=0, theta=2.33874106}, 2={rho=0, theta=2.37364769}, 3={rho=5, theta=0}, 4={rho=12, theta=1.55334306}, 5={rho=-5, theta=3.12413931}}
hl gray	1:true | {1={rho=4, theta=0.785398185}, 2={rho=-1, theta=2.3561945}, 3={rho=1, theta=2.3561945}, 4={rho=2, theta=0.392699093}, 5={rho=2, theta=1.17809725}, 6={rho=3, theta=1.96349549}, 7={rho=-3, theta=2.74889374}, 8={rho=1, theta=0}, 9={rho=1, theta=0.785398185}, 10={rho=6, theta=0.785398185}}
hl pic	5:true | 131 | {rho=6, theta=0.75049156} | {rho=4, theta=0.785398185} | {rho=-1, theta=2.33874106} | {rho=-4, theta=2.54818058}
hl big	6:true | 10 | {rho=22, theta=1.11701071} | {rho=-20, theta=2.68780708} | {rho=-5, theta=2.68780708} | {rho=23, theta=1.06465089} | {rho=24, theta=0.925024509}
hl one	1:true | {1={rho=1, theta=0}}
hl c3	1:true | {}
hl str nums	1:true | {1={rho=0, theta=2.33874106}, 2={rho=0, theta=2.37364769}, 3={rho=5, theta=0}, 4={rho=12, theta=1.55334306}, 5={rho=-5, theta=3.12413931}}
hl()	1:false | "bad argument #2 to '?' (number expected, got no value)"
hl(E)	1:false | "bad argument #2 to '?' (number expected, got no value)"
hl(E,1)	1:false | "bad argument #3 to '?' (number expected, got no value)"
hl(E,1,t)	1:false | "bad argument #4 to '?' (number expected, got no value)"
hl rho str	1:false | "bad argument #2 to '?' (number expected, got string)"
hl thr str	1:false | "bad argument #4 to '?' (number expected, got string)"
hl thr 15.5	1:false | "bad argument #4 to '?' (number has no integer representation)"
hl src	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
hl src nil	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
hl src,rho 0	1:false | "bad argument #2 to '?' (rho must be positive)"
hl rho 0	1:false | "bad argument #2 to '?' (rho must be positive)"
hl rho -1	1:false | "bad argument #2 to '?' (rho must be positive)"
hl theta 0	1:false | "bad argument #3 to '?' (theta must be positive)"
hl theta -1	1:false | "bad argument #3 to '?' (theta must be positive)"
hl thr 0	1:false | "bad argument #4 to '?' (threshold must be positive)"
hl thr -1	1:false | "bad argument #4 to '?' (threshold must be positive)"
hl all 0	1:false | "bad argument #2 to '?' (rho must be positive)"
hl f32	1:false | "bad argument #1 to '?' (unsupported image depth for this operation)"
hl i16	1:false | "bad argument #1 to '?' (unsupported image depth for this operation)"
hl f32 rho 0	1:false | "bad argument #2 to '?' (rho must be positive)"
hl direct	1:false | "@ bad argument #3 to 'hough_lines' (number expected, got no value)"
h	1:true | cv.mat(1x8x1 float32) [4 / 3 / 3 / 3 / 3 / 2 / 1 / 1 /]
bp	1:true | cv.mat(5x4x1 uint8) [4 3 3 3 3 / 4 3 3 3 2 / 4 3 3 2 1 / 3 3 3 1 4 /]
bp half	1:true | cv.mat(5x4x1 uint8) [4 3 3 1 0 / 4 3 1 0 0 / 3 3 1 0 0 / 3 2 0 0 4 /]
bp scale 10	1:true | cv.mat(5x4x1 uint8) [40 30 30 30 30 / 40 30 30 30 20 / 40 30 30 20 10 / 30 30 30 10 40 /]
bp scale .5	1:true | cv.mat(5x4x1 uint8) [2 2 2 2 2 / 2 2 2 2 1 / 2 2 2 1 0 / 2 2 2 0 2 /]
bp scale -1	1:true | cv.mat(5x4x1 uint8) [0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 / 0 0 0 0 0 /]
bp scale 100	1:true | cv.mat(5x4x1 uint8) [255 255 255 255 255 / 255 255 255 255 200 / 255 255 255 200 100 / 255 255 255 100 255 /]
bp 50..200	1:true | cv.mat(5x4x1 uint8) [0 0 3 3 2 / 0 4 3 3 1 / 0 3 3 1 0 / 0 3 2 0 0 /]
bp frac	1:true | cv.mat(5x4x1 uint8) [0 3 2 0 0 / 4 3 1 0 0 / 3 2 0 0 0 / 3 1 0 0 4 /]
bp row hist	1:true | cv.mat(5x4x1 uint8) [4 3 3 3 3 / 4 3 3 3 2 / 4 3 3 2 1 / 3 3 3 1 4 /]
bp big hist	1:true | cv.mat(5x4x1 uint8) [255 255 0 0 2 / 255 255 0 2 2 / 255 0 0 2 4 / 255 0 2 4 255 /]
bp 256	1:true | cv.mat(5x4x1 uint8) [1 1 1 1 1 / 1 1 1 1 1 / 1 1 1 1 1 / 1 1 1 1 1 /]
bp str	1:true | cv.mat(5x4x1 uint8) [8 6 6 6 6 / 8 6 6 6 4 / 8 6 6 4 2 / 6 6 6 2 8 /]
bp 2d	1:true | cv.mat(5x4x1 uint8) [2 7 5 10 12 / 13 2 4 5 7 / 12 10 15 4 2 / 7 5 10 12 13 /]
bp 2d swap	1:true | cv.mat(5x4x1 uint8) [5 10 2 7 15 / 4 5 13 2 10 / 15 7 12 13 5 / 10 2 7 15 4 /]
bp 2d same	1:true | cv.mat(5x4x1 uint8) [2 7 8 0 0 / 0 1 2 7 8 / 0 0 0 1 2 / 7 8 0 0 0 /]
bp 2d 2x3	1:true | cv.mat(5x4x1 uint8) [2 3 1 5 6 / 4 2 3 1 2 / 6 4 5 3 1 / 3 1 5 6 4 /]
bp pic 0	1:true | cv.mat(4x3x1 uint8) [4 4 4 4 / 4 4 4 3 / 4 4 3 3 /]
bp pic 2	1:true | cv.mat(4x3x1 uint8) [4 3 3 3 / 4 3 3 3 / 4 3 3 3 /]
bp pic 3	1:true | cv.mat(4x3x1 uint8) [1 1 1 1 / 1 1 1 1 / 1 1 1 1 /]
bp f32	1:true | cv.mat(4x1x1 float32) [1 2.5 3 0 /]
bp u16	1:true | cv.mat(4x1x1 uint16) [1 1 3 0 /]
bp i16	error
bp f64	error
bp()	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
bp(g)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
bp(g,1)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
bp(g,h)	1:false | "bad argument #3 to '?' (table expected, got no value)"
bp(g,h,1)	1:false | "bad argument #3 to '?' (table expected, got number)"
bp(g,h,{})	1:false | "bad argument #4 to '?' (table expected, got no value)"
bp(g,h,{},1)	1:false | "bad argument #4 to '?' (table expected, got number)"
bp scale tbl	1:false | "bad argument #5 to '?' (number expected, got table)"
bp scale str	1:false | "bad argument #5 to '?' (number expected, got string)"
bp no ch	1:false | "bad argument #3 to '?' (invalid channel count)"
bp 2 ch	1:false | "bad argument #3 to '?' (invalid channel count)"
bp ch 1	1:false | "bad argument #3 to '?' (channel out of bounds)"
bp ch -1	1:false | "bad argument #3 to '?' (channel out of bounds)"
bp ch str	1:false | "bad argument #-1 to '?' (number expected, got string)"
bp ch frac	1:false | "bad argument #-1 to '?' (number has no integer representation)"
bp no range	1:false | "bad argument #4 to '?' (each channel needs a low and high range)"
bp 3 range	1:false | "bad argument #4 to '?' (each channel needs a low and high range)"
bp nested	1:false | "bad argument #4 to '?' (each channel needs a low and high range)"
bp range str	1:false | "bad argument #-1 to '?' (number expected, got string)"
bp range rev	1:false | "bad argument #4 to '?' (histogram range must be finite and increasing)"
bp range eq	1:false | "bad argument #4 to '?' (histogram range must be finite and increasing)"
bp range inf	1:false | "bad argument #4 to '?' (histogram range must be finite and increasing)"
bp range nan	1:false | "bad argument #4 to '?' (histogram range must be finite and increasing)"
bp hist u8	1:false | "bad argument #2 to '?' (expected a non-empty single-channel float32 histogram)"
bp hist f64	1:false | "bad argument #2 to '?' (expected a non-empty single-channel float32 histogram)"
bp hist c2	1:false | "bad argument #2 to '?' (expected a non-empty single-channel float32 histogram)"
bp hist pic	1:false | "bad argument #2 to '?' (expected a non-empty single-channel float32 histogram)"
bp 2d one	1:false | "bad argument #3 to '?' (channel count must match histogram dimensions)"
bp 2d three	1:false | "bad argument #3 to '?' (invalid channel count)"
bp 2d short	1:false | "bad argument #4 to '?' (each channel needs a low and high range)"
bp 2d oob	1:false | "bad argument #3 to '?' (channel out of bounds)"
bp order 1	1:false | "bad argument #2 to '?' (expected a non-empty single-channel float32 histogram)"
bp order 2	1:false | "bad argument #4 to '?' (each channel needs a low and high range)"
bp order 3	1:false | "bad argument #4 to '?' (each channel needs a low and high range)"
bp order 4	1:false | "bad argument #3 to '?' (invalid channel count)"
bp order 5	1:false | "bad argument #4 to '?' (histogram range must be finite and increasing)"
bp order 6	1:false | "bad argument #3 to '?' (channel out of bounds)"
bp direct	1:false | "@ bad argument #2 to 'calc_back_project' (expected image_object or cv.mat)"
]=====]) end
do -- 40_corner_hash
local ip, ih = cv.imgproc, cv.img_hash local cs = ip.corner_sub_pix
-- corners: three decimals, the further ones hang on the order of the float32 sums
local function r3(r) if type(r) ~= 'table' then return r end local o = {} for i, q in ipairs(r) do o[i] = ('%.3f,%.3f'):format(q.x, q.y) end return #r .. ': ' .. table.concat(o, ' ') end
local function c(name, o, q, m) p(name, function() return r3(cs(m, q, o)) end) end
local g = G(24, 24) local g2 = G(24, 24, function(x, y) local d = (x - 11.3) * 0.8 + (y - 9.6) * 0.3 local e = (x - 11.3) * -0.4 + (y - 9.6) * 0.9 return (d > 0 and e > 0) and 220 or (d > -1.5 and e > -1.5) and 120 or 30 end)
local sq = G(16, 16, function(x, y) return (x >= 6 and y >= 6) and 200 or 20 end)
local pts = {} for i = 0, 5 do pts[#pts + 1] = {x = 8 + i, y = 7 + i} end
c('cs g', nil, pts, g) c('cs g2', nil, pts, g2) c('cs g2 {}', {}, pts, g2) c('cs g2 e.01', {epsilon = 0.01}, pts, g2) c('cs g2 e.001', {epsilon = 0.001}, pts, g2) c('cs g2 e.003', {epsilon = 0.003}, pts, g2) c('cs g2 it 1', {max_iters = 1}, pts, g2)
c('cs sq', nil, {{x = 6, y = 6}, {x = 7, y = 5}}, sq) c('cs sq w3', {window = 3}, {{x = 6, y = 6}}, sq) c('cs sq w2', {window = 2}, {{x = 5, y = 7}}, sq)
c('cs arr', nil, {{9, 9}}, g) c('cs flat', nil, {9, 9}, g) c('cs no y', nil, {{x = 9}}, g) c('cs str', nil, {{x = '9', y = '9.5'}}, g2) c('cs frac', nil, {{x = 9.25, y = 9.5}}, g2) c('cs mixed', nil, {{x = 9, y = 9}, 5}, g) c('cs none', nil, {}, g)
c('cs pic', nil, {{x = 5, y = 5}}, pic(20, 20)) c('cs i16', nil, {{x = 5, y = 5}}, G(20, 20):astype('int16')) c('cs pts nil', nil, nil, g) c('cs src nil', nil, pts, nil) c('cs opts 1', 1, pts, g)
p('cs after', function() return pts[1].x, pts[1].y, #pts end)
-- watershed
local P = pic(16, 16) local M = cv.from_image(P) local B = cv.cvt_color(M, 'BGRA2BGR') local mk = cv.mat.zeros(16, 16, 'int32') mk:set(2, 2, 1) mk:set(12, 12, 2)
p('ws()', ip.watershed) p('ws(B)', ip.watershed, B) p('ws(B,1)', ip.watershed, B, 1) e('ws(B,sq)', ip.watershed, B, sq) p('ws(1,mk)', ip.watershed, 1, mk)
p('ws(B,mk)', ip.watershed, B, mk) p('ws(sq,mk)', ip.watershed, sq, mk) p('ws(M,mk)', ip.watershed, M, mk) p('ws(P,mk)', ip.watershed, P, mk) p('ws mk after', function() return mk end)
local m3 = cv.mat.zeros(16, 16, 'int32') for x = 0, 15 do m3:set(0, x, 1) m3:set(15, x, 2) end m3:set(8, 8, 3) p('ws 3', ip.watershed, B, m3) p('ws 3 sq', ip.watershed, sq, m3)
-- hashes
local hg, hM = ih.average_hash(sq), ih.average_hash(M) local G16 = G(16, 16) local big = G(40, 30)
p('avg()', ih.average_hash) p('avg(1)', ih.average_hash, 1) p('avg(M)', ih.average_hash, M) p('avg(G16)', ih.average_hash, G16) p('avg(P)', ih.average_hash, P) p('avg(g,{})', ih.average_hash, G16, {}) p('avg big', ih.average_hash, big) p('avg B', ih.average_hash, B) p('avg small', ih.average_hash, G(3, 2))
p('ph(M)', ih.p_hash, M) p('ph(G16)', ih.p_hash, G16) p('ph()', ih.p_hash) p('ph big', ih.p_hash, big) p('ph sq', ih.p_hash, sq)
p('bm(M)', ih.block_mean_hash, M) p('bm(G16)', ih.block_mean_hash, G16) p('bm()', ih.block_mean_hash) p('bm 0', ih.block_mean_hash, G16, 0) p('bm 1', ih.block_mean_hash, G16, 1) p('bm 2', ih.block_mean_hash, G16, 2) p('bm "a"', ih.block_mean_hash, G16, 'a') p('bm {}', ih.block_mean_hash, G16, {}) p('bm big', ih.block_mean_hash, big) p('bm big 1', ih.block_mean_hash, big, 1)
p('cmp()', ih.compare) p('cmp(a)', ih.compare, hg) p('cmp(a,a)', ih.compare, hg, hg) p('cmp(a,b)', ih.compare, hg, hM) p('cmp(1,2)', ih.compare, 1, 2) p('cmp type', function() return math.type(ih.compare(hg, hM)) end) p('cmp ph', ih.compare, ih.p_hash(G16), ih.p_hash(M)) p('cmp bm', ih.compare, ih.block_mean_hash(G16), ih.block_mean_hash(M))
p('hash direct', function() return cv.img_hash.average_hash() end)
told('40_corner_hash', [=====[
cs g	1:true | "6: 8.000,7.000 9.000,8.000 10.000,9.000 11.000,10.000 12.000,11.000 13.000,12.000"
cs g2	1:true | "6: 11.041,8.712 11.038,8.708 11.038,8.711 11.037,8.713 11.041,8.714 11.037,8.707"
cs g2 {}	1:true | "6: 11.041,8.712 11.038,8.708 11.038,8.711 11.037,8.713 11.041,8.714 11.037,8.707"
cs g2 e.01	1:true | "6: 11.041,8.712 11.038,8.708 11.038,8.711 11.037,8.713 11.041,8.714 11.037,8.707"
cs g2 e.001	1:true | "6: 11.034,8.709 11.034,8.709 11.034,8.709 11.034,8.708 11.034,8.709 11.034,8.709"
cs g2 e.003	1:true | "6: 11.033,8.709 11.033,8.708 11.033,8.708 11.034,8.708 11.033,8.708 11.033,8.708"
cs g2 it 1	1:true | "6: 10.415,8.633 10.711,8.813 10.958,8.953 11.182,9.118 11.388,9.313 11.756,9.397"
cs sq	1:true | "2: 5.558,5.558 5.557,5.560"
cs sq w3	1:true | "1: 5.588,5.588"
cs sq w2	1:true | "1: 5.615,5.616"
cs arr	1:true | "1: 9.000,9.000"
cs flat	1:false | "@ bad argument #-1 to 'cs' (expected point {x,y})"
cs no y	1:false | "@ bad argument #-1 to 'cs' (expected point {x,y})"
cs str	1:true | "1: 11.034,8.706"
cs frac	1:true | "1: 11.041,8.713"
cs mixed	1:false | "@ bad argument #-1 to 'cs' (expected point {x,y})"
cs none	1:true | "0: "
cs pic	1:true | "1: 6.414,5.226"
cs i16	1:false | "@ bad argument #1 to 'cs' (unsupported image depth for this operation)"
cs pts nil	1:false | "@ bad argument #2 to 'cs' (table expected, got nil)"
cs src nil	1:false | "@ bad argument #1 to 'cs' (expected image_object or cv.mat)"
cs opts 1	1:false | "@ bad argument #3 to 'cs' (table expected, got number)"
cs after	3:true | 8 | 7 | 6
ws()	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
ws(B)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
ws(B,1)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
ws(B,sq)	error
ws(1,mk)	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
ws(B,mk)	1:true | cv.mat(16x16x1 int32) [-1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 -1 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 -1 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 -1 2 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 -1 2 2 2 2 2 -1 / -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 /]
ws(sq,mk)	1:true | cv.mat(16x16x1 int32) [-1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 -1 / -1 1 1 1 1 1 1 1 1 -1 -1 -1 -1 -1 -1 -1 / -1 1 1 1 1 1 1 -1 -1 2 2 2 2 2 2 -1 / -1 1 1 1 1 1 -1 2 2 2 2 2 2 2 2 -1 / -1 1 1 1 1 1 -1 2 2 2 2 2 2 2 2 -1 / -1 1 1 1 1 -1 2 2 2 2 2 2 2 2 2 -1 / -1 1 1 1 1 -1 2 2 2 2 2 2 2 2 2 -1 / -1 1 1 1 1 -1 2 2 2 2 2 2 2 2 2 -1 / -1 1 1 1 1 -1 2 2 2 2 2 2 2 2 2 -1 / -1 1 1 1 1 -1 2 2 2 2 2 2 2 2 2 -1 / -1 1 1 1 1 -1 2 2 2 2 2 2 2 2 2 -1 / -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 /]
ws(M,mk)	1:true | cv.mat(16x16x1 int32) [-1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 -1 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 -1 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 -1 2 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 -1 2 2 2 2 2 -1 / -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 /]
ws(P,mk)	1:true | cv.mat(16x16x1 int32) [-1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 -1 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 1 -1 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 1 -1 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 1 -1 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 1 -1 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 -1 2 2 2 2 2 -1 / -1 1 1 1 1 1 1 1 1 -1 2 2 2 2 2 -1 / -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 /]
ws mk after	1:true | cv.mat(16x16x1 int32) [0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 2 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 / 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 /]
ws 3	1:true | cv.mat(16x16x1 int32) [-1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 /]
ws 3 sq	1:true | cv.mat(16x16x1 int32) [-1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 3 3 3 3 3 3 3 3 3 3 3 3 3 3 -1 / -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 -1 /]
avg()	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
avg(1)	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
avg(M)	1:true | cv.mat(8x1x1 uint8) [64 254 6 246 175 128 255 7 /]
avg(G16)	1:true | cv.mat(8x1x1 uint8) [100 82 234 118 189 75 3 236 /]
avg(P)	1:true | cv.mat(8x1x1 uint8) [64 254 6 246 175 128 255 7 /]
avg(g,{})	1:true | cv.mat(8x1x1 uint8) [100 82 234 118 189 75 3 236 /]
avg big	1:true | cv.mat(8x1x1 uint8) [120 173 240 81 3 74 255 160 /]
avg B	1:true | cv.mat(8x1x1 uint8) [64 254 6 246 175 128 255 7 /]
avg small	1:true | cv.mat(8x1x1 uint8) [224 224 224 240 240 240 248 248 /]
ph(M)	1:true | cv.mat(8x1x1 uint8) [69 224 188 252 236 252 254 247 /]
ph(G16)	1:true | cv.mat(8x1x1 uint8) [1 0 228 234 225 110 117 120 /]
ph()	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
ph big	1:true | cv.mat(8x1x1 uint8) [91 160 17 186 64 254 93 173 /]
ph sq	1:true | cv.mat(8x1x1 uint8) [57 198 230 249 121 253 254 238 /]
bm(M)	1:true | cv.mat(32x1x1 uint8) [0 0 0 56 112 254 254 255 255 1 32 16 48 158 156 255 255 255 127 0 0 0 12 231 238 255 255 255 63 128 0 192 /]
bm(G16)	1:true | cv.mat(32x1x1 uint8) [112 56 56 14 24 99 140 153 204 204 102 178 54 153 182 29 210 158 90 75 106 165 171 84 191 10 1 0 85 253 245 234 /]
bm()	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
bm 0	1:true | cv.mat(32x1x1 uint8) [112 56 56 14 24 99 140 153 204 204 102 178 54 153 182 29 210 158 90 75 106 165 171 84 191 10 1 0 85 253 245 234 /]
bm 1	1:true | cv.mat(121x1x1 uint8) [128 31 224 7 224 7 124 3 240 129 63 0 252 224 13 7 30 120 224 129 7 62 156 192 129 143 7 241 225 227 227 248 248 248 120 60 62 114 63 7 143 225 147 195 99 240 204 243 24 62 230 121 158 31 242 60 239 15 60 223 255 131 134 243 254 97 227 57 63 184 241 198 19 206 185 231 129 231 196 27 225 124 227 193 248 188 19 225 78 254 157 248 3 255 239 76 128 63 0 0 64 0 0 0 32 32 34 98 23 145 187 255 143 220 225 255 199 254 17 251 1 /]
bm 2	1:false | "bad argument #2 to '?' (expected block mean mode 0 or 1)"
bm "a"	1:false | "bad argument #2 to '?' (number expected, got string)"
bm {}	1:false | "bad argument #2 to '?' (number expected, got table)"
bm big	1:true | cv.mat(32x1x1 uint8) [150 166 234 170 252 177 125 148 158 57 165 157 23 139 48 16 47 59 77 173 195 48 233 37 157 24 139 214 82 219 78 207 /]
bm big 1	1:true | cv.mat(121x1x1 uint8) [156 227 52 70 230 56 51 163 153 61 51 209 108 63 145 44 255 159 88 150 241 231 45 239 221 224 132 255 7 0 66 252 65 67 135 126 228 251 243 46 115 254 248 242 56 56 252 25 120 14 12 0 8 0 0 20 0 6 120 31 156 7 247 142 239 135 121 196 60 243 62 102 158 57 15 31 6 92 0 15 90 40 224 143 60 164 249 111 154 242 125 147 76 211 97 96 163 25 48 144 217 25 56 199 252 24 223 113 238 184 121 30 231 201 140 135 243 99 254 193 1 /]
cmp()	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
cmp(a)	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
cmp(a,a)	1:true | 0
cmp(a,b)	1:true | 33
cmp(1,2)	1:false | "bad argument #1 to '?' (expected image_object or cv.mat)"
cmp type	1:true | "float"
cmp ph	1:true | 26
cmp bm	1:true | 131
hash direct	1:false | "@ bad argument #1 to 'average_hash' (expected image_object or cv.mat)"
]=====]) end
do -- 50_codecs
local ic = cv.imgcodecs
local P = pic(4, 3) local M = cv.from_image(P) local g = G(4, 3) local B = cv.cvt_color(M, 'BGRA2BGR')
local function first(name, f, ...) p(name, function(...) return (f(...)) end, ...) end                 -- only the first result: the second is OpenCV's or the system's own text
local function hx(name, f, ...) p(name, function(...) local a = f(...) return hex(a) end, ...) end
local png, bmp = TMP .. 'cb_cvm.png', TMP .. 'cb_cvm.bmp'
p('enc()', ic.imencode) p('enc ext', ic.imencode, '.png') first('enc 1', ic.imencode, 1, g) p('enc src 1', ic.imencode, '.png', 1) p('enc 3rd num', ic.imencode, '.png', g, 1) p('enc odd', ic.imencode, '.png', g, {16}) first('enc empty ext', ic.imencode, '', M) first('enc zz', ic.imencode, '.zz', g) first('enc c2', ic.imencode, '.png', ft(1, 2, 'uint8C2', {1, 2, 3, 4}))
p('dec()', ic.imdecode) p('dec 1', ic.imdecode, 1) p('dec ""', ic.imdecode, '') p('dec junk', ic.imdecode, 'junk junk junk junk') p('dec flags zz', ic.imdecode, ic.imencode('.bmp', g), 'zz') p('dec flags {}', ic.imdecode, ic.imencode('.bmp', g), {})
hx('bmp g', function() return ic.imencode('.bmp', g):sub(1, 70) .. ic.imencode('.bmp', g):sub(-20) end) hx('bmp M', ic.imencode, '.bmp', M) hx('bmp B', ic.imencode, '.bmp', B) hx('dib B', ic.imencode, '.dib', B) hx('pam g', ic.imencode, '.pam', g) hx('pam B', ic.imencode, '.pam', B) hx('pam M', ic.imencode, '.pam', M) hx('ppm B', ic.imencode, '.ppm', B) hx('pnm B', ic.imencode, '.pnm', B) hx('pnm g', ic.imencode, '.pnm', g) hx('pgm g', ic.imencode, '.pgm', g) hx('pbm g', ic.imencode, '.pbm', g)
first('ppm M', ic.imencode, '.ppm', M) first('pgm M', ic.imencode, '.pgm', M) first('pgm B', ic.imencode, '.pgm', B) first('ppm g', ic.imencode, '.ppm', g) first('pbm B', ic.imencode, '.pbm', B) hx('pgm u16', ic.imencode, '.pgm', ft(1, 2, 'uint16', {1, 65534}))
p('dec pnm', function() return ic.imdecode(ic.imencode('.ppm', B), -1), ic.imdecode(ic.imencode('.pgm', g), -1), ic.imdecode(ic.imencode('.pgm', g)), ic.imdecode(ic.imencode('.pbm', g), -1) end) p('dec pam', function() return ic.imdecode(ic.imencode('.pam', M), -1), ic.imdecode(ic.imencode('.pam', g), -1) end)
p('dec bmp', function() return ic.imdecode(ic.imencode('.bmp', g), -1), ic.imdecode(ic.imencode('.bmp', g)), ic.imdecode(ic.imencode('.bmp', B), -1), ic.imdecode(ic.imencode('.bmp', B), 0) end) p('dec bmp32', function() return ic.imdecode(ic.imencode('.bmp', M), -1), ic.imdecode(ic.imencode('.bmp', M), 0) end)
p('dec ascii pgm', ic.imdecode, 'P2\n2 2\n255\n1 2\n3 4\n', -1)
p('png back', function() return ic.imdecode(ic.imencode('.png', M), -1), ic.imdecode(ic.imencode('.png', M)), ic.imdecode(ic.imencode('.png', M), 0), ic.imdecode(ic.imencode('.png', g), -1), ic.imdecode(ic.imencode('.png', g), 1), ic.imdecode(ic.imencode('.png', B), -1) end)
p('png words', function() local d = ic.imencode('.png', M) return ic.imdecode(d, 'unchanged'), ic.imdecode(d, 'gray'), ic.imdecode(d, 'color') end) p('png opts', function() return ic.imdecode(ic.imencode('.png', g, {16, 9}), -1), ic.imdecode(ic.imencode('.png', g, {16, 0}), -1) end)
p('png u16', function() local d = ic.imencode('.png', ft(1, 2, 'uint16', {1, 65535})) return ic.imdecode(d, -1), ic.imdecode(d), ic.imdecode(d, 0), ic.imdecode(d, 2) end) p('png alpha', function() local d = ic.imencode('.png', ft(1, 2, 'uint8C4', {10, 20, 30, 0, 40, 50, 60, 128})) return ic.imdecode(d, -1), ic.imdecode(d, 1), ic.imdecode(d, 0) end)
p('png pic', function() return ic.imdecode(ic.imencode('.png', P), -1) end) p('png f32', function() return ic.imdecode(ic.imencode('.png', ft(1, 3, 'float32', {-5, 1.5, 300})), -1) end) p('png i16', function() return ic.imdecode(ic.imencode('.png', ft(1, 3, 'int16', {-5, 77, 300})), -1) end)
p('imwrite png', ic.imwrite, png, M) p('same bytes', function() local f = io.open(png, 'rb') local s = f:read('a') f:close() return s == ic.imencode('.png', M) end)
p('imread png', ic.imread, png) p('imread png -1', ic.imread, png, -1) p('imread png gray', ic.imread, png, 'gray') p('imread png unchanged', ic.imread, png, 'unchanged') p('imread png nope', ic.imread, png, 'nope') p('imread png {}', ic.imread, png, {})
p('imwrite pic', ic.imwrite, png, P) p('imwrite opts', ic.imwrite, png, g, {16, 9}) p('imread g', ic.imread, png, -1) p('imwrite 3rd num', ic.imwrite, png, g, 1) p('imwrite odd', ic.imwrite, png, g, {16}) p('imwrite no ext', ic.imwrite, TMP .. 'cb_cvm', g) first('imwrite zz', ic.imwrite, TMP .. 'cb_cvm.zz', g) first('imwrite c2', ic.imwrite, png, ft(1, 2, 'uint8C2', {1, 2, 3, 4}))
p('imwrite bmp', ic.imwrite, bmp, g) p('imread bmp', ic.imread, bmp) p('imread dir', ic.imread, TMP) p('imwrite()', ic.imwrite) p('imwrite 1', ic.imwrite, 1, g) p('imwrite src', ic.imwrite, png, 1) p('imread()', ic.imread) p('imread {}', ic.imread, {})
os.remove(png) -- SAFE_PATH
os.remove(bmp) -- SAFE_PATH
os.remove(TMP .. 'cb_cvm') -- SAFE_PATH
os.remove(TMP .. 'cb_cvm.zz') -- SAFE_PATH
p('gone', function() return io.open(png) == nil, io.open(bmp) == nil, io.open(TMP .. 'cb_cvm') == nil, io.open(TMP .. 'cb_cvm.zz') == nil end) p('imread gone', ic.imread, png) p('codecs direct', function() return cv.imgcodecs.imencode() end)
told('50_codecs', [=====[
enc()	1:false | "bad argument #1 to '?' (string expected, got no value)"
enc ext	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
enc 1	1:true | nil
enc src 1	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
enc 3rd num	1:false | "bad argument #3 to '?' (table expected, got number)"
enc odd	1:false | "bad argument #3 to '?' (expected codec option/value pairs)"
enc empty ext	1:true | nil
enc zz	1:true | nil
enc c2	1:true | nil
dec()	1:false | "bad argument #1 to '?' (string expected, got no value)"
dec 1	1:false | "bad argument #1 to '?' (string expected, got number)"
dec ""	2:true | nil | "could not decode image"
dec junk	2:true | nil | "could not decode image"
dec flags zz	1:false | "bad argument #2 to '?' (invalid option 'zz')"
dec flags {}	1:false | "bad argument #2 to '?' (string expected, got table)"
bmp g	1:true | "424d4204000000000000360400002800000004000000030000000100080000000000000000000000000000000000000000000000000000000000010101000202020003030300fefefe00ffffff0016497caf0b37638f00254a6f"
bmp M	1:true | "424d660000000000000036000000280000000400000003000000010020000000000000000000000000000000000000000000000000000d6a16ff1b6f3bff297460ff377985ff0d350bff143a30ff1b3f55ff22447aff0d0000ff0d0525ff0d0a4aff0d0f6fff"
bmp B	1:true | "424d5a0000000000000036000000280000000400000003000000010018000000000000000000000000000000000000000000000000000d6a161b6f3b2974603779850d350b143a301b3f5522447a0d00000d05250d0a4a0d0f6f"
dib B	1:true | "424d5a0000000000000036000000280000000400000003000000010018000000000000000000000000000000000000000000000000000d6a161b6f3b2974603779850d350b143a301b3f5522447a0d00000d05250d0a4a0d0f6f"
pam g	1:true | "50370a574944544820340a48454947485420330a444550544820310a4d415856414c203235350a454e444844520a00254a6f0b37638f16497caf"
pam B	1:true | "50370a574944544820340a48454947485420330a444550544820330a4d415856414c203235350a454e444844520a0d00000d05250d0a4a0d0f6f0d350b143a301b3f5522447a0d6a161b6f3b297460377985"
pam M	1:true | "50370a574944544820340a48454947485420330a444550544820340a4d415856414c203235350a454e444844520a0d0000ff0d0525ff0d0a4aff0d0f6fff0d350bff143a30ff1b3f55ff22447aff0d6a16ff1b6f3bff297460ff377985ff"
ppm B	1:true | "50360a3420330a3235350a00000d25050d4a0a0d6f0f0d0b350d303a14553f1b7a4422166a0d3b6f1b607429857937"
pnm B	1:true | "50360a3420330a3235350a00000d25050d4a0a0d6f0f0d0b350d303a14553f1b7a4422166a0d3b6f1b607429857937"
pnm g	1:true | "50350a3420330a3235350a00254a6f0b37638f16497caf"
pgm g	1:true | "50350a3420330a3235350a00254a6f0b37638f16497caf"
pbm g	1:true | "50340a3420330a800000"
ppm M	1:true | nil
pgm M	1:true | nil
pgm B	1:true | nil
ppm g	1:true | nil
pbm B	1:true | nil
pgm u16	1:true | "50350a3220310a36353533350a0001fffe"
dec pnm	4:true | cv.mat(4x3x3 uint8) [(13,0,0) (13,5,37) (13,10,74) (13,15,111) / (13,53,11) (20,58,48) (27,63,85) (34,68,122) / (13,106,22) (27,111,59) (41,116,96) (55,121,133) /] | cv.mat(4x3x1 uint8) [0 37 74 111 / 11 55 99 143 / 22 73 124 175 /] | cv.mat(4x3x3 uint8) [(0,0,0) (37,37,37) (74,74,74) (111,111,111) / (11,11,11) (55,55,55) (99,99,99) (143,143,143) / (22,22,22) (73,73,73) (124,124,124) (175,175,175) /] | cv.mat(4x3x1 uint8) [0 255 255 255 / 255 255 255 255 / 255 255 255 255 /]
dec pam	2:true | nil | cv.mat(4x3x1 uint8) [0 37 74 111 / 11 55 99 143 / 22 73 124 175 /]
dec bmp	4:true | cv.mat(4x3x1 uint8) [0 37 74 111 / 11 55 99 143 / 22 73 124 175 /] | cv.mat(4x3x3 uint8) [(0,0,0) (37,37,37) (74,74,74) (111,111,111) / (11,11,11) (55,55,55) (99,99,99) (143,143,143) / (22,22,22) (73,73,73) (124,124,124) (175,175,175) /] | cv.mat(4x3x3 uint8) [(13,0,0) (13,5,37) (13,10,74) (13,15,111) / (13,53,11) (20,58,48) (27,63,85) (34,68,122) / (13,106,22) (27,111,59) (41,116,96) (55,121,133) /] | cv.mat(4x3x1 uint8) [1 15 29 43 / 36 51 65 80 / 70 86 101 117 /]
dec bmp32	2:true | cv.mat(4x3x3 uint8) [(13,0,0) (13,5,37) (13,10,74) (13,15,111) / (13,53,11) (20,58,48) (27,63,85) (34,68,122) / (13,106,22) (27,111,59) (41,116,96) (55,121,133) /] | cv.mat(4x3x1 uint8) [1 15 29 43 / 36 51 65 80 / 70 86 101 117 /]
dec ascii pgm	1:true | cv.mat(2x2x1 uint8) [1 2 / 3 4 /]
png back	6:true | cv.mat(4x3x4 uint8) [(13,0,0,255) (13,5,37,255) (13,10,74,255) (13,15,111,255) / (13,53,11,255) (20,58,48,255) (27,63,85,255) (34,68,122,255) / (13,106,22,255) (27,111,59,255) (41,116,96,255) (55,121,133,255) /] | cv.mat(4x3x3 uint8) [(13,0,0) (13,5,37) (13,10,74) (13,15,111) / (13,53,11) (20,58,48) (27,63,85) (34,68,122) / (13,106,22) (27,111,59) (41,116,96) (55,121,133) /] | cv.mat(4x3x1 uint8) [1 15 29 43 / 35 50 65 80 / 70 85 101 117 /] | cv.mat(4x3x1 uint8) [0 37 74 111 / 11 55 99 143 / 22 73 124 175 /] | cv.mat(4x3x3 uint8) [(0,0,0) (37,37,37) (74,74,74) (111,111,111) / (11,11,11) (55,55,55) (99,99,99) (143,143,143) / (22,22,22) (73,73,73) (124,124,124) (175,175,175) /] | cv.mat(4x3x3 uint8) [(13,0,0) (13,5,37) (13,10,74) (13,15,111) / (13,53,11) (20,58,48) (27,63,85) (34,68,122) / (13,106,22) (27,111,59) (41,116,96) (55,121,133) /]
png words	3:true | cv.mat(4x3x4 uint8) [(13,0,0,255) (13,5,37,255) (13,10,74,255) (13,15,111,255) / (13,53,11,255) (20,58,48,255) (27,63,85,255) (34,68,122,255) / (13,106,22,255) (27,111,59,255) (41,116,96,255) (55,121,133,255) /] | cv.mat(4x3x1 uint8) [1 15 29 43 / 35 50 65 80 / 70 85 101 117 /] | cv.mat(4x3x3 uint8) [(13,0,0) (13,5,37) (13,10,74) (13,15,111) / (13,53,11) (20,58,48) (27,63,85) (34,68,122) / (13,106,22) (27,111,59) (41,116,96) (55,121,133) /]
png opts	2:true | cv.mat(4x3x1 uint8) [0 37 74 111 / 11 55 99 143 / 22 73 124 175 /] | cv.mat(4x3x1 uint8) [0 37 74 111 / 11 55 99 143 / 22 73 124 175 /]
png u16	4:true | cv.mat(2x1x1 uint16) [1 65535 /] | cv.mat(2x1x3 uint8) [(0,0,0) (255,255,255) /] | cv.mat(2x1x1 uint8) [0 255 /] | cv.mat(2x1x1 uint16) [1 65535 /]
png alpha	3:true | cv.mat(2x1x4 uint8) [(10,20,30,0) (40,50,60,128) /] | cv.mat(2x1x3 uint8) [(10,20,30) (40,50,60) /] | cv.mat(2x1x1 uint8) [21 51 /]
png pic	1:true | cv.mat(4x3x4 uint8) [(13,0,0,255) (13,5,37,255) (13,10,74,255) (13,15,111,255) / (13,53,11,255) (20,58,48,255) (27,63,85,255) (34,68,122,255) / (13,106,22,255) (27,111,59,255) (41,116,96,255) (55,121,133,255) /]
png f32	1:true | cv.mat(3x1x1 uint8) [0 2 255 /]
png i16	1:true | cv.mat(3x1x1 uint8) [0 77 255 /]
imwrite png	1:true | true
same bytes	1:true | true
imread png	1:true | cv.mat(4x3x3 uint8) [(13,0,0) (13,5,37) (13,10,74) (13,15,111) / (13,53,11) (20,58,48) (27,63,85) (34,68,122) / (13,106,22) (27,111,59) (41,116,96) (55,121,133) /]
imread png -1	1:true | cv.mat(4x3x4 uint8) [(13,0,0,255) (13,5,37,255) (13,10,74,255) (13,15,111,255) / (13,53,11,255) (20,58,48,255) (27,63,85,255) (34,68,122,255) / (13,106,22,255) (27,111,59,255) (41,116,96,255) (55,121,133,255) /]
imread png gray	1:true | cv.mat(4x3x1 uint8) [1 15 29 43 / 35 50 65 80 / 70 85 101 117 /]
imread png unchanged	1:true | cv.mat(4x3x4 uint8) [(13,0,0,255) (13,5,37,255) (13,10,74,255) (13,15,111,255) / (13,53,11,255) (20,58,48,255) (27,63,85,255) (34,68,122,255) / (13,106,22,255) (27,111,59,255) (41,116,96,255) (55,121,133,255) /]
imread png nope	1:false | "bad argument #2 to '?' (invalid option 'nope')"
imread png {}	1:false | "bad argument #2 to '?' (string expected, got table)"
imwrite pic	1:true | true
imwrite opts	1:true | true
imread g	1:true | cv.mat(4x3x1 uint8) [0 37 74 111 / 11 55 99 143 / 22 73 124 175 /]
imwrite 3rd num	1:false | "bad argument #3 to '?' (table expected, got number)"
imwrite odd	1:false | "bad argument #3 to '?' (expected codec option/value pairs)"
imwrite no ext	2:true | false | "could not write image"
imwrite zz	1:true | false
imwrite c2	1:true | false
imwrite bmp	1:true | true
imread bmp	1:true | cv.mat(4x3x3 uint8) [(0,0,0) (37,37,37) (74,74,74) (111,111,111) / (11,11,11) (55,55,55) (99,99,99) (143,143,143) / (22,22,22) (73,73,73) (124,124,124) (175,175,175) /]
imread dir	2:true | nil | "could not read image"
imwrite()	1:false | "bad argument #1 to '?' (string expected, got no value)"
imwrite 1	1:false | "bad argument #1 to '?' (string expected, got number)"
imwrite src	1:false | "bad argument #2 to '?' (expected image_object or cv.mat)"
imread()	1:false | "bad argument #1 to '?' (string expected, got no value)"
imread {}	1:false | "bad argument #1 to '?' (string expected, got table)"
gone	4:true | true | true | true | true
imread gone	2:true | nil | "could not read image"
codecs direct	1:false | "@ bad argument #1 to 'imencode' (string expected, got no value)"
]=====]) end
