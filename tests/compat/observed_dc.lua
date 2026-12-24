-- Deep copies, the queues and the shared values: what 1.3.8 answered on the phone, 24 Dec 2026.
local function eq(a, b, w) if a ~= b then error((w or '') .. ': got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok, 'no error') return e end
local list = function(k) return table.concat(proc_queue_read(k), ',') end
local K = 'cb.dc.q' proc_queue_clear(K)
eq(proc_queue_push(K, ''), 0) eq(proc_queue_push(K, 'a'), 1) eq(proc_queue_push(K, 'b'), 2) for _, f in ipairs { proc_queue_push, proc_queue_push_front, proc_queue_push_back } do eq(f(K, ''), 2, 'empty text is not added') end eq(list(K), 'a,b')
eq(proc_queue_push(K, 'c', 2), 2) eq(list(K), 'b,c') eq(proc_queue_push(K, 'd', '2'), 3, 'a limit is a whole number') eq(proc_queue_push_front(K, 'f', 1), 1) eq(list(K), 'f')
for i, m in ipairs { 0, -1, 'x', {}, 1.5 } do eq(proc_queue_push(K, 'g', m), i + 1, 'anything else is no limit') end proc_queue_clear(K)
for _, n in ipairs { 'proc_queue_push', 'proc_queue_push_back' } do eq(err(_G[n]), "bad argument #1 to 'proc_queue_push' (string expected, got no value)") end eq(err(proc_queue_push_front, K), "bad argument #2 to 'proc_queue_push_front' (string expected, got no value)")
eq(err(proc_queue_push, K, true), "bad argument #2 to 'proc_queue_push' (string expected, got boolean)") eq(proc_queue_push(5, 6), 1) eq(proc_queue_pop('5'), '6')
-- nothing is kept under the empty name; any other text is one
eq(proc_put('', 'x'), '') eq(proc_get(''), '') eq(proc_take(''), '') eq(proc_queue_push('', 'x'), 0) eq(proc_queue_size(''), 0) eq(#proc_queue_read(''), 0) eq(proc_queue_pop(''), '') eq(#proc_queue_clear(''), 0)
eq(proc_put('cb\0a', 'x'), '') eq(proc_get('cb\0a'), 'x') eq(proc_get('cb'), '') eq(proc_get('cb\0b'), '') eq(proc_take('cb\0a'), 'x') local long = ('k'):rep(300) eq(proc_put(long, 'x'), '') eq(proc_get(long), 'x') eq(proc_get(('k'):rep(299)), '') eq(proc_take(long), 'x') eq(proc_get(long), '')
eq(select(2, proc_dict_run('x =')), '[string "proc_dict_run"]:1: unexpected symbol near <eof>') eq(select(2, proc_dict_run('error("a")')), '[string "proc_dict_run"]:1: a')
-- table.deep_copy: metatables are copied like everything else
local C = {} C.__index = C function C.new(v) return setmetatable({ v = v }, C) end function C:get() return self.v end
local c = table.deep_copy(C.new(5)) local m = getmetatable(c) eq(c:get(), 5) assert(m ~= C and m.__index == m and m.new == C.new)
local two = table.deep_copy { C.new(1), C.new(2) } eq(getmetatable(two[1]), getmetatable(two[2])) eq(two[2]:get(), 2) local tree = table.deep_copy { C, C.new(1) } assert(getmetatable(tree[2]) == tree[1] and tree[1] ~= C)
eq(json.encode(table.deep_copy { x = setmetatable({}, json.array_mt) }), '{"x":{}}') eq(json.encode(json.decode '[1,[],{}]'), '[1,[],{}]') eq(json.encode(table.deep_copy(json.decode '[1,[],{}]')), '[1,{},{}]')
local weak = table.deep_copy(setmetatable({ {} }, { __mode = 'v' })) collectgarbage() eq(weak[1], nil) eq(getmetatable(weak).__mode, 'v')
local gone = 0 do local a = setmetatable({}, { __gc = function() gone = gone + 1 end }) local b = table.deep_copy(a) a, b = nil end collectgarbage() collectgarbage() eq(gone, 2)
local p = table.deep_copy(setmetatable({ 1, x = 2 }, { __pairs = function(t) return function(_, k) if not k then return 'k', 9 end end, t, nil end })) eq(rawget(p, 1), nil) eq(rawget(p, 'k'), 9)
local b = table.deep_copy(setmetatable({ 1 }, { __metatable = 'L', __index = { z = 3 } })) eq(getmetatable(b), nil) eq(b.z, nil) eq(b[1], 1) local L = { __index = { z = 4 } } b = table.deep_copy(setmetatable({ 1 }, { __metatable = L, __index = { z = 3 } })) assert(getmetatable(b) ~= L) eq(b.z, 4)
local M = setmetatable({ __index = function() return 1 end }, { __index = { q = 5 } }) b = table.deep_copy(setmetatable({}, M)) assert(getmetatable(b) ~= M and getmetatable(getmetatable(b)) ~= getmetatable(M)) eq(getmetatable(b).q, 5)
local k = { 1 } local q = next(table.deep_copy { [k] = 1 }) assert(q ~= k and q[1] == 1) eq(select('#', table.deep_copy({}, 1, 2)), 1) eq(err(table.deep_copy, nil), "bad argument #1 to 'table.deep_copy' (table expected, got nil)")
local e = table.deep_copy(_ENV) assert(e._G == e and e.string ~= string and e.string.format == string.format) eq(load("return json.encode({1}) .. type(sys.time()) .. type(functor)", 'x', 't', e)(), '[1]numbertable')
