-- Functions the PC cannot answer for and that no other phone check called (docs/API-MATRIX-20261225.md). Run it in XtouchPR. Prints PASS/FAIL per check and writes them to log/matrix_check.txt.
-- Reads only, plus notifications of a name of its own inside this process. Nothing private is printed: names, types and lengths, no values.
local target, bad, n = (XXT_LOG_PATH or file.currentdir()) .. '/matrix_check.txt', 0, 0 local report = assert(io.open(target, 'w'))
local function line(s) print(s) report:write(s, '\n') report:flush() end
local function check(name, f) local ok, e = pcall(f) n = n + 1 if not ok then bad = bad + 1 end line((ok and 'PASS ' or 'FAIL ') .. name .. (ok and '' or ': ' .. tostring(e))) end
local function eq(a, b, w) if a ~= b then error((w or 'value') .. ': ' .. tostring(a) .. ', expected ' .. tostring(b), 2) end end

check('string.from_gbk', function() eq(string.from_gbk('\xc4\xe3\xba\xc3'), '你好') eq(string.from_gbk('abc'), 'abc') eq(string.from_gbk(''), '') end)
check('utils.date_to_format', function() eq(utils.date_to_format('yyyy-MM-dd', 86400 * 365), '1971-01-01') eq(utils.date_to_format('', 5), '') end)
check('sys.autolock_time', function() eq(math.type(sys.autolock_time()), 'float') end)
check('sys.ctlbyname', function() local v = sys.ctlbyname('hw.ncpu') assert(v ~= nil) end)
check('device.wifi_mac', function() local v = device.wifi_mac() assert(v == nil or type(v) == 'string') end)
check('CFNotificationCenter callback handle', function()
  local name, seen = 'cb.matrix.' .. sys.getpid() .. '.' .. sys.mtime(), 0
  local h = notification_center_register_callback({ center = 'local', name = name }, function() seen = seen + 1 end) notification_center_post('local', name)
  local t = sys.mtime() while seen == 0 and sys.mtime() - t < 2000 do sys.msleep(10) end eq(seen, 1, 'delivered') h:release() notification_center_post('local', name) sys.msleep(200) eq(seen, 1, 'after release')
end)
-- y = x + x: ir 7, opset 13, one Add
local MODEL = ('080742040a00100d3a3d0a0e0a01780a017812017922034164641201675a130a0178120e0a0c080112080a0208010a02080262130a0179120e0a0c080112080a0208010a020802'):gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end)
check('onnxruntime from bytes', function()
  local ort = require 'onnxruntime' local s = assert(ort.session_from_bytes(MODEL)) local r = assert(s:run({ x = ort.tensor('float32', { 1, 2 }, { 1.5, -2 }) }, nil, ort.run_options())) local y = r.y:to_table() eq(y[1], 3.0) eq(y[2], -4.0) local ok, e = ort.configure({}) assert(not ok and e, 'configure after a session')
end)
check('onnxruntime from a file', function()
  local ort, p = require 'onnxruntime', target:gsub('matrix_check%.txt$', 'cb_matrix_model.onnx') file.writes(p, MODEL) local ok, e = pcall(function() local s = assert(ort.session(p)) eq(s:run({ x = ort.tensor('float32', { 1, 2 }, { 1, 2 }) }).y:to_table()[2], 4.0) end) os.remove(p) if not ok then error(e, 0) end
end)
line(('%d checks, %d failed'):format(n, bad)) report:close()
