-- require 'jscore' (WebKitGTK's JavaScriptCore here). The original's answers are in tests/compat/observed_jscore.lua; this file holds what is ours only.
-- Until 0.41 eval gave Lua values and objects had v.key, v(...), ==:
-- the original gives a value object for everything and has none of those, so the old expectations went.
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local c = js.context()
eq(c:eval('"xin chào"'):to_string(), 'xin chào', 'text') eq(c.x, nil, 'no property access through the context') eq(c:eval('({q:1})').q, nil, 'nor through a value')
-- ours only: Lua functions in JavaScript
c:set('add', function(a, b) return a + b, 'ignored' end) eq(c:eval('add(2, 3)'):to_object(), 5.0, 'Lua function') c:set('fail', function() error('from lua', 0) end) eq(c:eval('try { fail(); 0 } catch (e) { e }'):to_string(), 'from lua', 'caught there')
r, e = c:eval 'fail()' eq(r, nil, 'not caught') eq(e, '{"message":"from lua"}', 'message') eq(c:eval('(function(f){return f(20,22)})'):call(function(a, b) return a + b end):to_object(), 42.0, 'function argument')
local seen c:set('look', function(o, n) seen = js.is_value(o) and math.type(n) end) c:eval 'look({}, 3)' eq(seen, 'integer', 'arguments: objects as values, whole numbers as integers')
eq(js.shared_context():set('shared', 1), true, 'shared') eq(js.shared_context():get('shared'):to_object(), 1.0, 'the same context') eq(c:eval('Object.keys(globalThis).filter(function (n) { return n.indexOf("__moc") == 0 }).length'):to_object(), 0.0, 'our helpers are not listed')
local calls = 0 local d = js.context() MAIN = coroutine.running() d:set('tick', function() calls = calls + 1 return coroutine.running() == MAIN end) eq(d:eval('var s = 0; for (var i = 0; i < 1000; i++) s += tick() ? 1 : 0; s'):to_object(), 1000.0, 'many calls') eq(calls, 1000, 'calls')
local kept = d:global() d:release() eq(pcall(d.eval, d, '1'), false, 'released context') eq(pcall(kept.type, kept), false, 'its value') kept, c, d = nil, nil, nil collectgarbage() collectgarbage()
