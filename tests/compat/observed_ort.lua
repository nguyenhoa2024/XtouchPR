-- release() / is_released() of onnxruntime values, trackers and decoders: answers of the newest original (1.3.8-20261225) on the phone, 25 and 26 Dec 2026.
-- Sessions, bindings, run options and custom operator libraries need the library: tests/ort/observed_life.lua (tests/ort-real.sh).
local ort = require('onnxruntime')
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function raised(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error was due') return (tostring(e):gsub('^.-:%d+: ', '')) end
local function call(o, m) return load('local o = ... return o:' .. m .. '()')(o) end
local function T() return ort.tensor('float32', { 1, 2 }, { 1, 2 }) end
local INFO = { onnx_type = 'optional', element = { onnx_type = 'tensor', data_type = 'float32' } }
local VALUE, GONE = 'expected onnxruntime value userdata', 'the onnxruntime value has been destroyed'
local kinds = {
  { 'tracker', function() return ort.tracker({}) end, 'state', closes = true }, { 'decoder', function() return ort.create_decoder({ task = 'detect' }) end, 'task', text = 'onnxruntime.decoder{destroyed}' },
  { 'tensor', T, 'shape' }, { 'tensor', function() return ort.tensor('string', { 2 }, { 'a', 'b' }) end, 'shape' },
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
local a, b = T(), T() b:release() eq(raised(function() return a:add(b) end), "bad argument #1 to 'add' (the onnxruntime.tensor has been destroyed)")
local r, e = ort.sequence({ b }) eq(r, nil) eq(e, 'unsupported Lua value for OrtValue conversion') r, e = ort.value(b) eq(r, nil) eq(e, 'unsupported Lua value for OrtValue conversion')
eq(tostring(ort.value(T())), 'onnxruntime.tensor(float32, shape=[1, 2])') eq(tostring(ort.value(5)), 'onnxruntime.tensor(int64, shape=[])') eq(tostring(ort.optional(T(), INFO)), 'onnxruntime.value(optional<tensor<float32>>)')
r, e = ort.sparse_tensor_from_dense(T()):get() eq(r, nil) eq(e, 'Input is not of type sequence or map.')
-- the values still work as before
local m = ort.map('string', 'float32', { b = 2, a = 1 }) eq(table.concat(m:keys(), ','), 'a,b') eq(m:get('b'), 2.0) eq(ort.sequence({ T(), T() }):length(), 2) eq(ort.tensor('string', { 2 }, { 'a', 'b' }):get(2), 'b')
local tr = ort.tracker({}) eq(tostring(tr), 'onnxruntime.tracker{0 tracks}') eq(#tr:update({ { box = { 0, 0, 10, 10 }, score = 0.9, class_id = 1 } }), 1)
