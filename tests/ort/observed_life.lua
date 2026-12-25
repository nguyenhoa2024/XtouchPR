-- Lifetime of onnxruntime objects and custom operator libraries: answers of the newest original (1.3.8-20261225) on the phone, 25 and 26 Dec 2026. Models: tests/ort/models.py.
local ort, D = require('onnxruntime'), file.currentdir() .. '/onnx/'
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function call(o, m) return load('local o = ... return o:' .. m .. '()')(o) end
local function T() return ort.tensor('float32', { 1, 2 }, { 1, 2 }) end
local s = assert(ort.session(D .. 'add.onnx'))
local INFO = { onnx_type = 'optional', element = { onnx_type = 'tensor', data_type = 'float32' } }
-- { make, a method, kind in "expected", words when used after release, words of tostring after release }
local VALUE, GONE = 'expected onnxruntime value userdata', 'the onnxruntime value has been destroyed'
local kinds = {
  { 'run_options', function() return ort.run_options() end, 'tag' }, { 'tracker', function() return ort.tracker({}) end, 'state', closes = true }, { 'decoder', function() return ort.create_decoder({ task = 'detect' }) end, 'task', text = 'onnxruntime.decoder{destroyed}' },
  { 'tensor', T, 'shape' }, { 'tensor', function() return ort.tensor('string', { 2 }, { 'a', 'b' }) end, 'shape' }, { 'session', function() return assert(ort.session(D .. 'add.onnx')) end, 'input_count', closes = true }, { 'io_binding', function() return s:create_io_binding() end, 'get_outputs' },
  { 'map', function() return ort.map('string', 'float32', { a = 1 }) end, 'keys', value = true }, { 'sequence', function() return ort.sequence({ T() }) end, 'length', value = true }, { 'sparse_tensor', function() return ort.sparse_tensor_from_dense(T()) end, 'format', value = true },
  { 'value', function() return ort.optional(T(), INFO) end, 'has_value', value = true, used = VALUE }, { 'value', function() return ort.optional(nil, INFO) end, 'has_value', value = true, used = VALUE },
}
for _, k in ipairs(kinds) do
  local name, o, m = 'onnxruntime.' .. k[1], k[2](), k[3] local gone = k.value and GONE or 'the ' .. name .. ' has been destroyed'
  eq(o:is_released(), false, name) if k.closes then eq(o:is_closed(), false) end eq(o:release(), true) eq(o:is_released(), true) if k.closes then eq(o:is_closed(), true) eq(o:close(), true) end eq(o:release(), true)
  if k.text then eq(tostring(o), k.text) else eq(raised(tostring, o), "bad argument #1 to '?' (" .. gone .. ')', name) end
  eq(raised(call, o, m), ("calling '%s' on bad self (%s)"):format(m, k.used or gone), name)
  eq(raised(o.release, 5), "bad argument #1 to '?' (" .. (k.value and VALUE or name .. ' expected, got number') .. ')', name) eq(raised(o.is_released), "bad argument #1 to '?' (" .. (k.value and VALUE or name .. ' expected, got no value') .. ')', name)
  if k.closes then local p = k[2]() eq(p:close(), true) eq(p:is_released(), true) eq(p:is_closed(), true) eq(p:release(), true) eq(p:close(), true) eq(raised(call, p, m), ("calling '%s' on bad self (%s)"):format(m, gone)) end
end
-- released objects handed to other commands
local a, b = T(), T() b:release() eq(raised(function() return a:add(b) end), "bad argument #1 to 'add' (the onnxruntime.tensor has been destroyed)")
local r, e = s:run({ b, b }) eq(r, nil) eq(e, 'inputs must contain only onnxruntime values') r, e = ort.sequence({ b }) eq(r, nil) eq(e, 'unsupported Lua value for OrtValue conversion') r, e = ort.value(b) eq(e, 'unsupported Lua value for OrtValue conversion')
local ro = ort.run_options() ro:release() eq(raised(function() return s:run({ a, a }, nil, ro) end), "bad argument #3 to 'run' (the onnxruntime.run_options has been destroyed)")
local bd = s:create_io_binding() bd:release() eq(raised(function() return s:run_with_iobinding(bd) end), "bad argument #1 to 'run_with_iobinding' (the onnxruntime.io_binding has been destroyed)")
local s2 = assert(ort.session(D .. 'add.onnx')) local b2 = s2:create_io_binding() s2:release() eq(b2:is_released(), true) eq(raised(function() return b2:bind_input('x', a) end), "calling 'bind_input' on bad self (the onnxruntime.io_binding has been destroyed)") eq(raised(tostring, b2), "bad argument #1 to '?' (the onnxruntime.io_binding has been destroyed)")
-- a value of a tensor is that tensor; a number becomes a tensor without dimensions
eq(tostring(ort.value(T())), 'onnxruntime.tensor(float32, shape=[1, 2])') eq(tostring(ort.value(5)), 'onnxruntime.tensor(int64, shape=[])') eq(tostring(ort.optional(T(), INFO)), 'onnxruntime.value(optional<tensor<float32>>)')
r, e = ort.sparse_tensor_from_dense(T()):get() eq(r, nil) eq(e, 'Input is not of type sequence or map.')
-- custom operator libraries
eq(raised(ort.load_custom_op_library), "bad argument #1 to 'onnxruntime.load_custom_op_library' (string expected, got no value)") eq(raised(ort.load_custom_op_library, {}), "bad argument #1 to 'onnxruntime.load_custom_op_library' (string expected, got table)")
for _, p in ipairs { 5, '', D .. 'none.dylib' } do r, e = ort.load_custom_op_library(p) eq(r, nil) eq(e, 'custom op library not found: ' .. p) end
local lib = assert(ort.load_custom_op_library(D .. 'add.onnx')) eq(tostring(lib), 'onnxruntime.custom_op_library(' .. D .. 'add.onnx)') eq(lib:is_released(), false)
r, e = s:register_custom_op_library(lib) eq(r, nil) assert(e:find('Failed to load library ' .. D .. 'add.onnx with error: ', 1, true), e)       -- the original's reason there is dyld's; here it is iOS' rule
r, e = ort.session(D .. 'add.onnx', { custom_op_libraries = { D .. 'none.dylib' } }) eq(r, nil) assert(e:find('Failed to load library ' .. D .. 'none.dylib with error: ', 1, true), e) r, e = ort.session(D .. 'add.onnx', { custom_op_libraries = 'x' }) assert(e:find('Failed to load library x with error: ', 1, true), e)
assert(ort.session(D .. 'add.onnx', { custom_op_libraries = {} }))
eq(lib:release(), true) eq(lib:is_released(), true) eq(lib:release(), true) eq(raised(tostring, lib), "bad argument #1 to '?' (invalid custom op library handle)")
eq(raised(lib.release, 5), "bad argument #1 to '?' (onnxruntime.custom_op_library expected, got number)") eq(raised(lib.is_released), "bad argument #1 to '?' (onnxruntime.custom_op_library expected, got no value)")
eq(raised(s.register_custom_op_library, s), "bad argument #2 to '?' (onnxruntime.custom_op_library expected, got no value)") eq(raised(s.register_custom_op_library, s, {}), "bad argument #2 to '?' (onnxruntime.custom_op_library expected, got table)") eq(raised(s.register_custom_op_library, s, T()), "bad argument #2 to '?' (onnxruntime.custom_op_library expected, got onnxruntime.tensor)")
for _, p in ipairs { 5, D .. 'none.dylib' } do r, e = s:register_custom_op_library(p) eq(r, nil) eq(e, 'custom op library not found: ' .. p) end
eq(table.concat(s:run({ a, a })[1]:to_table(), ' '), '2.0 4.0')
print('observed_life ok')
