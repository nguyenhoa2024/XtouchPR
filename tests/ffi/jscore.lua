-- require 'jscore' (WebKitGTK's JavaScriptCore here). The original's answers are in tests/compat/observed_jscore.lua; this file holds the context methods that could not be asked again
-- (the phone was away on 2026-12-26: written after the value methods of the same name) and what is ours only. Until 0.41 eval gave Lua values and objects had v.key, v(...), ==:
-- the original gives a value object for everything and has none of those, so the old expectations went.
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local c = js.context()
eq(c:eval('"xin chào"'):to_string(), 'xin chào', 'text') eq(c.x, nil, 'no property access through the context') eq(c:eval('({q:1})').q, nil, 'nor through a value')
-- context: get, set, set_json, value, global, check_syntax, dofile, pointer, release (not asked: UNVERIFIED)
eq(c:set('x', { 1, 2, { k = 'v' } }), true, 'set') eq(c:eval('x[2].k + x.length'):to_string(), 'v3', 'table to list') eq(c:get('x'):is_array(), true, 'get') eq(c:get('missing'):type(), 'undefined', 'missing')
eq(c:set_json('j', '[1,{"a":null}]'), true, 'set_json') eq(c:get('j'):to_json(), '[1,{"a":null}]', 'stored') local r, e = c:set_json('j', 'nope') eq(r, nil, 'bad JSON') eq(e, 'invalid JSON', 'text')
eq(c:value(5):type(), 'number', 'value') eq(c:value({ a = 1 }):to_json(), '{"a":1}', 'value of a table') eq(c:value(nil):type(), 'undefined', 'value(nil)') eq(c:value(js.null):type(), 'null', 'value(null)') eq(c:value(c:get 'j'):to_json(), '[1,{"a":null}]', 'value of a value')
eq(c:global():get('x'):to_json(), '[1,2,{"k":"v"}]', 'global') eq(c:global():type(), 'object', 'global type')
eq(c:check_syntax('var q = 1'), true, 'syntax') eq(c:eval('typeof q'):to_string(), 'undefined', 'not run') r, e = c:check_syntax('var x =', 'n.js') eq(r, nil, 'bad syntax') eq(e, '{"message":"Unexpected end of script","line":1,"name":"SyntaxError","sourceURL":"n.js"}', 'syntax error')
local path = os.tmpname() local f = assert(io.open(path, 'w')) f:write('var fromFile = 6 * 7; fromFile') f:close() eq(c:dofile(path):to_object(), 42.0, 'dofile') os.remove(path) r, e = c:dofile(path) eq(r, nil, 'no file') assert(e:find('cannot open', 1, true), e)
eq(type(c:pointer()), 'userdata', 'pointer') eq(type(c:global():pointer()), 'userdata', 'value pointer')
local v = c:eval('[1]') eq(v:release(), true, 'release') eq(v:release(), true, 'again') eq(pcall(v.type, v), false, 'released') eq(tostring(v), '[jscore value: released]', 'tostring released')
-- ours only: Lua functions in JavaScript, jscore.preload
c:set('add', function(a, b) return a + b, 'ignored' end) eq(c:eval('add(2, 3)'):to_object(), 5.0, 'Lua function') c:set('fail', function() error('from lua', 0) end) eq(c:eval('try { fail(); 0 } catch (e) { e }'):to_string(), 'from lua', 'caught there')
r, e = c:eval 'fail()' eq(r, nil, 'not caught') eq(e, '{"message":"from lua"}', 'message') eq(c:eval('(function(f){return f(20,22)})'):call(function(a, b) return a + b end):to_object(), 42.0, 'function argument')
local seen c:set('look', function(o, n) seen = js.is_value(o) and math.type(n) end) c:eval 'look({}, 3)' eq(seen, 'integer', 'arguments: objects as values, whole numbers as integers')
eq(js.shared_context():set('shared', 1), true, 'shared') eq(js.shared_context():get('shared'):to_object(), 1.0, 'the same context') js.preload 'var ready = 11' eq(js.context():get('ready'):to_object(), 11.0, 'preload') eq(c:get('ready'):type(), 'undefined', 'only later ones')
local calls = 0 local d = js.context() MAIN = coroutine.running() d:set('tick', function() calls = calls + 1 return coroutine.running() == MAIN end) eq(d:eval('var s = 0; for (var i = 0; i < 1000; i++) s += tick() ? 1 : 0; s'):to_object(), 1000.0, 'many calls') eq(calls, 1000, 'calls')
eq(d:release(), true, 'context release') eq(pcall(d.eval, d, '1'), false, 'released context') v, c, d = nil, nil, nil collectgarbage() collectgarbage()
