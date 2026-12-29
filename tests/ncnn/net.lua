-- ncnn.net and its extractor with the real library (third_party/ncnn) on the model `a` of tests/ncnn/models.py: every number against what the formulas of the layers give (a_expect.txt).
-- The shape of the calls is what the original 1.3.8-20261225 showed (docs/ORIGINAL-20261225.md); what it could not be asked is marked UNVERIFIED in Lua/compat/image_ncnn.lua.
local ncnn, D = require('ncnn'), file.currentdir() .. '/ncnn/'
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local want = {} for line in (file.reads(D .. 'a_expect.txt')):gmatch('[^\n]+') do local name, rest = line:match('^(%S+) (.*)$') local v = {} for n in rest:gmatch('%S+') do v[#v + 1] = tonumber(n) end want[name] = v end
local function same(m, name, shape) eq(tostring(m), ('ncnn.mat{float32,%dD}'):format(#shape), name) eq(table.concat(m:shape(), ','), table.concat(shape, ','), name) local got = m:flatten():to_table() eq(#got, #want[name], name)
  for i, v in ipairs(got) do if math.abs(v - want[name][i]) > 2e-6 then error(('%s[%d]: got %.9g, want %.9g'):format(name, i, v, want[name][i]), 2) end end end
eq(ncnn.version(), '1.0.20260526')
local P, B = D .. 'a.param', D .. 'a.bin'
do local O, H = '/var/mobile/Media/1ferver/res/', XXT_HOME_PATH .. '/res/' file.mkdir(H) for _, e in ipairs { 'param', 'bin' } do file.writes(H .. 'cb.' .. e, file.reads(D .. 'a.' .. e)) end      -- the original's home folder, wherever it is here
  local n = assert(ncnn.net { param_path = O .. 'cb.param', model_path = O .. 'cb.bin' }) eq(#n:input_names(), 1) n:close() os.remove(H .. 'cb.param') os.remove(H .. 'cb.bin') end
local net = assert(ncnn.net { param_path = P, model_path = B }) eq(tostring(net), 'ncnn.net{open}') eq(type(net), 'userdata') eq(net:is_closed(), false)
eq(table.concat(net:input_names(), ','), 'in0') eq(table.concat(net:output_names(), ','), 'out0,out1')
local x = ncnn.mat('float32', { 3, 5, 4 }, want.in0)
-- run: every output by place and by name
local r = assert(net:run({ in0 = x }, { 'out0', 'out1' })) same(r.out0, 'out0', { 3 }) same(r.out1, 'out1', { 2, 5, 4 }) eq(r[1], r.out0) eq(r[2], r.out1)
local n = 0 for _ in pairs(r) do n = n + 1 end eq(n, 4)
r = assert(net:run({ in0 = x }, { 'c0', 'p0', 'f0' })) same(r.p0, 'p0', { 2 }) same(r.f0, 'f0', { 3 }) same(r.c0, 'c0', { 2, 5, 4 })      -- inner blobs in the order of the net: ncnn drops a blob once the next layer has used it (light mode)
local a, e = net:run({ in0 = x }, { 'p0', 'c0' }) eq(a, nil) eq(e, 'ncnn extract failed') r = assert(net:run({ in0 = x }, { 'p0', 'c0' }, { light_mode = false })) same(r.c0, 'c0', { 2, 5, 4 })
r = assert(net:run({ in0 = x }, { 'out0' }, { num_threads = 2, light_mode = false })) same(r.out0, 'out0', { 3 })
eq(raised(net.run, net, { in0 = x }), "bad argument #3 to '?' (table expected, got no value)") eq(raised(net.run, net), "bad argument #2 to '?' (table expected, got no value)")      -- original, 26 Dec 2026
r = assert(net:run({ in0 = ncnn.mat('double', { 3, 5, 4 }, want.in0) }, { 'out0' })) same(r.out0, 'out0', { 3 })                 -- other types are converted
a, e = net:run({ nope = x }, { 'out0' }) eq(a, nil) eq(e, 'ncnn input failed')
a, e = net:run({ in0 = x }, { 'nope' }) eq(a, nil) eq(e, 'ncnn extract failed')
a, e = net:run({ in0 = 5 }, { 'out0' }) eq(a, nil) eq(e, 'ncnn input failed')
a, e = net:run({}, { 'out0' }) eq(a, nil) eq(e, 'ncnn extract failed')                                                           -- nothing was put in
eq(raised(net.run, net), "bad argument #2 to '?' (table expected, got no value)") eq(raised(net.run, 5), "bad argument #1 to '?' (ncnn.net expected, got number)")
-- extractor: blobs that were computed stay
local ex = assert(net:create_extractor()) eq(tostring(ex), 'ncnn.extractor{open}') eq(ex:is_released(), false) eq(ex:is_closed(), false)
eq(ex:input('in0', x), true) same(ex:extract('f0'), 'f0', { 3 }) same(ex:extract('out0'), 'out0', { 3 }) same(ex:extract('out0'), 'out0', { 3 }) same(ex:extract('out1'), 'out1', { 2, 5, 4 })
a, e = ex:extract('nope') eq(a, nil) eq(e, 'ncnn extractor extract failed') a, e = ex:input('nope', x) eq(a, nil) eq(e, 'ncnn extractor input failed') a, e = ex:extract(999) eq(a, nil) eq(e, 'ncnn extractor extract failed') a, e = ex:input(999, x) eq(a, nil) eq(e, 'ncnn extractor input failed')
eq(raised(ex.input, ex, 'in0', 5), "bad argument #3 to '?' (ncnn.mat expected, got number)") eq(raised(ex.input, ex), "bad argument #2 to '?' (expected blob name or index)") eq(raised(ex.extract, ex), "bad argument #2 to '?' (expected blob name or index)")
local ex2 = assert(net:create_extractor()) eq(ex2:input(0, x), true) same(ex2:extract(8), 'out1', { 2, 5, 4 })                     -- by number: ncnn's blobs, from 0 (in0 … out1)
a, e = net:close() eq(a, nil) eq(e, 'ncnn.net has active extractors')
eq(ex:release(), true) eq(ex:release(), true) eq(ex:close(), true) eq(ex:is_released(), true) eq(tostring(ex), 'ncnn.extractor{closed}') eq(raised(ex.extract, ex, 'out0'), "bad argument #1 to '?' (ncnn.extractor has been released)")
a, e = net:close() eq(a, nil) eq(e, 'ncnn.net has active extractors') eq(ex2:close(), true)
eq(net:close(), true) eq(net:close(), true) eq(net:is_closed(), true) eq(tostring(net), 'ncnn.net{closed}') eq(raised(net.run, net, { in0 = x }, { 'out0' }), "bad argument #1 to '?' (ncnn.net has been closed)")
eq(raised(net.create_extractor, net), "bad argument #1 to '?' (ncnn.net has been closed)")
-- files that are not models
a, e = ncnn.net { param_path = B, model_path = B } eq(a, nil) eq(e, 'failed to load ncnn param')
a, e = ncnn.net { param_path = D .. 'broken.param', model_path = B } eq(a, nil) eq(e, 'failed to load ncnn param')
a, e = ncnn.net { param_path = P, model_path = D .. 'broken.param' } eq(a, nil) eq(e, 'failed to load ncnn model')
a, e = ncnn.net { param_path = P, model_path = D .. 'none.bin' } eq(a, nil) eq(e, 'failed to load ncnn model')
for _, v in ipairs { '-5=1', '-1=0.5', '-23299=1', '32=1', '-23300=-7,1', '-23300=2000000000,1', '-9="text"' } do local f = assert(io.open(D .. 'number.param', 'w')) f:write('7767517\n2 2\nInput in0 0 1 in0\nReLU r 1 1 in0 out0 ', v, '\n') f:close()
  a, e = ncnn.net { param_path = D .. 'number.param', model_path = B } eq(a, nil) eq(e, 'failed to load ncnn param') end      -- numbers of parameters and lengths that cannot be
-- the collector closes what the script left open, in any order
do local n2 = assert(ncnn.net { param_path = P, model_path = B }) local e1, e2 = n2:create_extractor(), n2:create_extractor() e1:input('in0', x) n2 = nil collectgarbage() collectgarbage() same(e1:extract('out0'), 'out0', { 3 }) e1, e2 = nil, nil collectgarbage() collectgarbage() end
for i = 1, 50 do local n3 = assert(ncnn.net { param_path = P, model_path = B }) local q = assert(n3:run({ in0 = x }, { 'out0' })) if i % 2 == 0 then n3:close() end end collectgarbage()
left_open = assert(ncnn.net { param_path = P, model_path = B }) left_pass = left_open:create_extractor()                         -- closed with the script
sys.log('ncnn net ok')
