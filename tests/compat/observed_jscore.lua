-- require 'jscore': what the original (XXTouch 1.3.8-20261225) answered on 2026-12-25, see docs/ORIGINAL-20261225.md "jscore". Runs where JavaScriptCore can be loaded (WebKitGTK's on the PC).
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local function names(t) local o = {} for k in pairs(t) do o[#o + 1] = k end table.sort(o) return table.concat(o, ' ') end
local function err(f, ...) local good, e = pcall(f, ...) assert(not good, 'no error') return e end
-- the module and the two kinds of object [o]
eq(names(js), 'context is_context is_value null preload shared_context', 'module') eq(type(js.null), 'userdata', 'null')
local c = js.context() local cm = debug.getmetatable(c)
eq(cm.__name, 'XXTJSCContextPtrMeta', 'context name') eq(names(cm), '__gc __index __name __tostring', 'context metatable') assert(tostring(c):match '^%[jscore context:0x%x+%]$', tostring(c))
eq(js.is_context(c), true, 'is_context') eq(js.is_context(), false, 'is_context()') eq(js.is_value(c), false, 'is_value(c)') eq(js.is_value(), false, 'is_value()')
eq(js.is_context(js.context(1)), true, 'context(1)') eq(rawequal(js.shared_context(), js.shared_context()), false, 'shared: a new object each time') eq(js.shared_context() == js.shared_context(), false, 'shared: no __eq')
local v = c:eval '({a:1,b:[1,2]})' local vm = debug.getmetatable(v)
eq(vm.__name, 'XXTJSValuePtrMeta', 'value name') eq(names(vm), '__gc __index __name __tostring', 'value metatable') eq(js.is_value(v), true, 'is_value')
eq(names(vm.__index), 'call call_as get invoke is_array is_boolean is_date is_null is_number is_object is_string is_undefined new pointer release set set_json to_bool to_boolean to_json to_number to_object to_string tobool toboolean tojson tonumber toobject tostring type', 'value methods')
for _, p in ipairs { { 'to_bool', 'to_boolean', 'tobool', 'toboolean' }, { 'to_json', 'tojson' }, { 'to_number', 'tonumber' }, { 'to_object', 'toobject' }, { 'to_string', 'tostring' } } do for i = 2, #p do eq(rawequal(vm.__index[p[1]], vm.__index[p[i]]), true, p[i]) end end
-- eval: always a value object [o]
for code, text in pairs { ['1+2'] = '3', ['0.5'] = '0.5', ['"abc"'] = 'abc', ['true'] = 'true', ['undefined'] = 'undefined', ['null'] = 'null', ['[1,2,3]'] = '1,2,3', ['({})'] = '[object Object]', ['(function (a,b){return a+b})'] = 'function (a,b){return a+b}' } do
  local r = c:eval(code) eq(js.is_value(r), true, code) eq(tostring(r), text, code) end
eq(tostring(c:eval(1)), '1', 'eval(1)') eq(tostring(c:eval('1', 'n.js', 5)), '1', 'more arguments')
eq(err(c.eval, c), "bad argument #2 to '?' (string expected, got no value)", 'eval()') eq(err(c.eval, c, {}), "bad argument #2 to '?' (string expected, got table)", 'eval({})')
eq(err(c.eval, '1+2'), "bad argument #1 to '?' (XXTJSCContextPtrMeta expected, got string)", 'eval without the context')
-- exceptions: nil and a JSON text [o]
local r, e = c:eval 'throw "s"' eq(r, nil, 'throw') eq(e, '{"message":"s"}', 'throw text')
r, e = c:eval('throw {a:1}', 'e.js') eq(e, '{"message":"[object Object]","a":1}', 'throw object')
r, e = c:eval('var x =', 'x.js') eq(r, nil, 'syntax') eq(e, '{"message":"Unexpected end of script","line":1,"name":"SyntaxError","sourceURL":"x.js"}', 'syntax error')
r, e = c:eval('throw new Error("bad")', 'a/b.js') eq(r, nil, 'Error') assert(e:find('^{"column":16,"message":"bad","stack":"global code@a\\/b%.js:1:16","line":1,"name":"Error","sourceURL":"a\\/b%.js"}$'), e)
r, e = (function() return c:eval 'throw new Error("bad")' end)() assert(e:find('"sourceURL":"lua-traceback:\\/\\/\\/', 1, true) and e:find('%3A%20in%20', 1, true), e) assert(not e:find('[%[%] :<>]', e:find('lua%-traceback')), e)
r, e = select(2, pcall(c.eval, c, 'throw new Error("bad")')) -- called by pcall: the line of the traceback is "[C]: in function 'pcall'"
assert(e:find([["sourceURL":"lua-traceback:\/\/\/%5BC%5D%3A%20in%20function%20'pcall'"}]], 1, true), e)
-- type, predicates, conversions [o]
local function row(code, type_, flags, bool, number, text, json)
  local x = c:eval(code) eq(x:type(), type_, code .. ' type')
  for i, m in ipairs { 'is_array', 'is_boolean', 'is_date', 'is_null', 'is_number', 'is_object', 'is_string', 'is_undefined' } do eq(x[m](x), flags:sub(i, i) == '1', code .. ' ' .. m) end
  eq(x:to_bool(), bool, code .. ' to_bool') local n = x:to_number() eq(math.type(n), 'float', code .. ' to_number is a float') if number ~= number then assert(n ~= n, code .. ' NaN') else eq(n, number, code .. ' to_number') end
  if text then eq(x:to_string(), text, code .. ' to_string') end eq(x:to_json(), json, code .. ' to_json') eq(select('#', x:to_json()), 1, code .. ' to_json: one result')
  return x
end
local nan = 0 / 0
row('42', 'number', '00001000', true, 42.0, '42', '42') row('1.5', 'number', '00001000', true, 1.5, '1.5', '1.5') row('"abc"', 'string', '00000010', true, nan, 'abc', '"abc"') row('"12"', 'string', '00000010', true, 12.0, '12', '"12"')
row('true', 'boolean', '01000000', true, 1.0, 'true', 'true') row('false', 'boolean', '01000000', false, 0.0, 'false', 'false') row('undefined', 'undefined', '00000001', false, nan, 'undefined', nil) row('null', 'null', '00010000', false, 0.0, 'null', 'null')
row('({a:1,b:[1,2],c:{d:"x"},n:null,u:undefined,f:function(){}})', 'object', '00000100', true, nan, '[object Object]', '{"a":1,"b":[1,2],"c":{"d":"x"},"n":null}')
row('[1,"two",[3],{k:4},null]', 'object', '10000100', true, nan, '1,two,3,[object Object],', '[1,"two",[3],{"k":4},null]') row('(function (a,b){return a+b})', 'object', '00000100', true, nan, 'function (a,b){return a+b}', nil)
row('new Date(86400000)', 'object', '00100100', true, 86400000.0, nil, '"1970-01-02T00:00:00.000Z"') row('0/0', 'number', '00001000', false, nan, 'NaN', 'null') row('2**53', 'number', '00001000', true, 9007199254740992.0, '9007199254740992', '9007199254740992')
row('[]', 'object', '10000100', true, 0.0, '', '[]') row('({})', 'object', '00000100', true, nan, '[object Object]', '{}') row('/a/g', 'object', '00000100', true, nan, '/a/g', '{}') eq(c:eval('"0x10"'):to_number(), 16.0, 'hexadecimal text')
eq(c:eval('Symbol("s")'):type(), 'object', 'a symbol is called an object')
eq(c:eval('5'):to_object(), 5.0, 'to_object number') eq(math.type(c:eval('5'):to_object()), 'float', 'float') eq(c:eval('"s"'):to_object(), 's', 'text') eq(c:eval('false'):to_object(), false, 'boolean')
eq(c:eval('undefined'):to_object(), js.null, 'undefined') eq(c:eval('null'):to_object(), js.null, 'null') eq(c:eval('new Date(86400000)'):to_object(), 'Date<|:|>1970-01-02T00:00:00.000Z', 'date') eq(next(c:eval('(function(){})'):to_object()), nil, 'function') eq(next(c:eval('/a/'):to_object()), nil, 'regular expression')
local t = c:eval('({a:1,b:[1,2],c:{d:"x"},n:null,u:undefined,f:function(){},d:new Date(0)})'):to_object()
eq(names(t), 'a b c d f n', 'keys: no undefined') eq(t.a, 1.0, 'a') eq(#t.b, 2, 'list from 1') eq(t.b[2], 2.0, 'b[2]') eq(t.c.d, 'x', 'c.d') eq(t.n, js.null, 'null inside') eq(next(t.f), nil, 'function inside') eq(t.d, 'Date<|:|>1970-01-01T00:00:00.000Z', 'date inside')
t = c:eval('[1,"two",[3],{k:4},null]'):to_object() eq(#t, 5, 'list') eq(t[2], 'two', 'second') eq(t[3][1], 3.0, 'nested') eq(t[4].k, 4.0, 'object in list') eq(t[5], js.null, 'null in list')
t = c:eval('var cy={};cy.me=cy;cy'):to_object() eq(type(t.me), 'table', 'cyclic: a table')
eq(c:eval('({a:[1,2]})'):to_json(2), '{"a":[1,2]}', 'to_json ignores arguments') eq(c:eval('({f:function(){},d:new Date(0),u:undefined})'):to_json(), '{"d":"1970-01-01T00:00:00.000Z"}', 'to_json leaves functions out')
r, e = c:eval('cy'):to_json() eq(r, nil, 'cyclic to_json') assert(e:find('^{"message":".*cyclic.*","name":"TypeError"}$') or e:find('"name":"TypeError"'), e)
r, e = c:eval('Symbol("s")'):to_string() eq(r, nil, 'symbol to_string') assert(e:find('"name":"TypeError"', 1, true), e)
r, e = c:eval('({valueOf:function(){throw new Error("vo")}})'):to_number() eq(r, nil, 'valueOf throws') assert(e:find('"message":"vo"', 1, true) and e:find('"stack":"valueOf@', 1, true), e)
r, e = c:eval('({toString:function(){throw new Error("ts")}})'):to_string() eq(r, nil, 'toString throws') assert(e:find('"message":"ts"', 1, true), e)
local s = tostring(c:eval('({toString:function(){throw new Error("ts")}})', 't.js')) assert(s:find('^%[jscore error: {"column":38,"message":"ts","stack":"toString@t%.js:1:38","line":1,"name":"Error","sourceURL":"t%.js"}%]$'), s)
local m = vm.__index eq(err(m.type), "bad argument #1 to '?' (XXTJSValuePtrMeta expected, got no value)", 'no self') eq(err(m.type, 5), "bad argument #1 to '?' (XXTJSValuePtrMeta expected, got number)", 'wrong self')
eq(err(m.type, c), "bad argument #1 to '?' (XXTJSValuePtrMeta expected, got XXTJSCContextPtrMeta)", 'context as self') eq(m.is_array(c:eval '1', 1, 2), false, 'more arguments')
-- get [o]
local o = c:eval('var o = ({a:1,b:[10,20],s:"x",add:function(x,y){return (this.a||0)+x+(y||0)},who:function(){return this===undefined?"undef":(this===globalThis?"global":typeof this)},P:function(n){this.n=n}}); o')
eq(tostring(o:get 'a'), '1', 'get') eq(o:get('zz'):type(), 'undefined', 'missing') eq(o:get(1):type(), 'undefined', 'number key') eq(err(o.get, o), "bad argument #2 to '?' (string expected, got no value)", 'get()') eq(err(o.get, o, true), "bad argument #2 to '?' (string expected, got boolean)", 'get(true)')
local b = o:get 'b' eq(tostring(b:get(0)), '10', 'index 0') eq(tostring(b:get(1)), '20', 'index 1') eq(tostring(b:get '1'), '20', 'text index') eq(b:get(5):type(), 'undefined', 'past the end') eq(tostring(b:get 'length'), '2', 'length') eq(b:get(1.5):type(), 'undefined', '1.5')
assert(tostring(c:eval('5'):get 'toFixed'):find('^function toFixed'), 'property of a number') eq(tostring(c:eval('"abc"'):get 'length'), '3', 'property of a text')
r, e = c:eval('undefined'):get 'x' eq(r, nil, 'get of undefined') assert(e:find('"name":"TypeError"}$'), e) r, e = c:eval('null'):get 'x' eq(r, nil, 'get of null') assert(e:find('"name":"TypeError"}$'), e)
r, e = c:eval('({get x(){throw new Error("gx")}})', 'g.js'):get 'x' eq(r, nil, 'getter throws') eq(e, '{"column":26,"message":"gx","stack":"x@g.js:1:26","line":1,"name":"Error","sourceURL":"g.js"}', 'getter error')
-- set, set_json [o]
eq(o:set('a', 5), true, 'set') eq(c:eval('o.a'):to_object(), 5.0, 'was set') eq(err(o.set, o), "bad argument #2 to '?' (string expected, got no value)", 'set()') eq(o:set 'k', true, 'set(k)') eq(c:eval('typeof o.k + ":" + ("k" in o)'):to_string(), 'undefined:true', 'undefined was stored')
for k, x in pairs { s2 = 'str', b2 = true, f2 = 1.5, i2 = 7, t1 = { 1, 2, 'x' }, t2 = { n = { 1 } }, t3 = {}, n2 = js.null, v2 = b, t4 = { 1, 2, k = 'v' } } do eq(o:set(k, x), true, 'set ' .. k) end
eq(c:eval('JSON.stringify([o.s2,o.b2,o.f2,o.i2,o.t1,o.t2,o.t3,o.n2,o.v2,o.t4, Array.isArray(o.t3), Array.isArray(o.t4)])'):to_string(), '["str",true,1.5,7,[1,2,"x"],{"n":[1]},{},null,[10,20],{"k":"v"},false,false]', 'values there')
eq(b:set(0, 99), true, 'set index') eq(b:to_json(), '[99,20]', 'list changed') eq(c:eval('5'):set('x', 1), true, 'set on a number') eq(c:eval('Object.freeze({q:1})'):set('q', 2), true, 'set on a frozen object')
r, e = c:eval('({set x(v){throw new Error("sx")}})', 's.js'):set('x', 1) eq(r, nil, 'setter throws') eq(e, '{"column":27,"message":"sx","stack":"x@s.js:1:27","line":1,"name":"Error","sourceURL":"s.js"}', 'setter error')
eq(err(o.set, o, 'th', coroutine.create(function() end)), "bad argument #3 to '?' (unsupported Lua value type)", 'set a thread') eq(err(o.set, o, 'ud', io.stdout), "bad argument #3 to '?' (unsupported Lua value type)", 'set a file')
eq(o:set_json('j', '{"a":[1,2,{"b":null}]}'), true, 'set_json') eq(c:eval('JSON.stringify(o.j)'):to_string(), '{"a":[1,2,{"b":null}]}', 'JSON stored') r, e = o:set_json('j2', '{bad') eq(r, nil, 'bad JSON') eq(e, 'invalid JSON', 'bad JSON text')
eq(err(o.set_json, o), "bad argument #3 to '?' (string expected, got no value)", 'set_json()') eq(err(o.set_json, o, 'k'), "bad argument #3 to '?' (string expected, got no value)", 'set_json(k)') eq(o:set_json('k', 1), true, 'set_json number') eq(err(o.set_json, o, 'k', {}), "bad argument #3 to '?' (string expected, got table)", 'set_json table')
-- call, call_as, invoke, new [o]
o:set('a', 5) local add, who = o:get 'add', o:get 'who'
eq(add:call(2, 3):to_object(), 5.0, 'call: this is the global object') eq(add:call():to_string(), 'NaN', 'call()') eq(who:call():to_string(), 'global', 'this') eq(who:call(o):to_string(), 'global', 'the first argument is an argument')
eq(who:call_as(o):to_string(), 'object', 'call_as') eq(who:call_as(nil):to_string(), 'global', 'call_as(nil)') eq(who:call_as(5):to_string(), 'object', 'call_as(5)') eq(who:call_as('s'):to_string(), 'object', 'call_as(text)') eq(who:call_as({}):to_string(), 'object', 'call_as({})')
eq(add:call_as(o, 2, 3):to_object(), 10.0, 'call_as with arguments') assert(err(function() return who:call_as() end):find("bad argument #1 to 'call_as' %(this value required%)$"), 'call_as()')
r, e = o:call(1) eq(r, nil, 'call an object') eq(e, '{"message":"value is not callable","name":"TypeError"}', 'not callable') r, e = c:eval('5'):call(1) eq(r, nil, 'call a number') eq(e, 'value is not callable', 'not callable, bare')
r, e = c:eval('(function(){throw new Error("ct")})', 'c.js'):call() eq(r, nil, 'call throws') eq(e, '{"column":28,"message":"ct","stack":"@c.js:1:28","line":1,"name":"Error","sourceURL":"c.js"}', 'call error')
eq(c:eval('(function(t){return JSON.stringify(t)})'):call({ 1, { a = 'b' } }):to_string(), '[1,{"a":"b"}]', 'table argument') eq(c:eval('(function(x){return x===o})'):call(o):to_object(), true, 'value argument')
assert(err(function() return c:eval('(function(x){})'):call(c) end):find("bad argument #1 to 'call' %(unsupported Lua value type%)$"), 'context argument') assert(err(function() return c:eval('(function(x){})'):call(1, coroutine.create(function() end)) end):find("bad argument #2 to 'call' %(unsupported Lua value type%)$"), 'thread argument')
eq(o:invoke('add', 2, 3):to_object(), 10.0, 'invoke: this is the value') eq(o:invoke('who'):to_string(), 'object', 'invoke this') eq(err(o.invoke, o), "bad argument #2 to '?' (string expected, got no value)", 'invoke()')
r, e = o:invoke(1) eq(e, "method '1' not found", 'invoke(1)') r, e = o:invoke 'nope' eq(r, nil, 'missing method') eq(e, "method 'nope' not found", 'missing') r, e = o:invoke 's' eq(e, "method 's' not found", 'not a function')
eq(c:eval('"abc"'):invoke('toUpperCase'):to_string(), 'ABC', 'method of a text') eq(c:eval('3.14159'):invoke('toFixed', 2):to_string(), '3.14', 'method of a number')
r, e = c:eval('({f:function(){throw new RangeError("it")}})', 'i.js'):invoke 'f' eq(r, nil, 'invoke throws') eq(e, '{"column":36,"message":"it","stack":"f@i.js:1:36","line":1,"name":"RangeError","sourceURL":"i.js"}', 'invoke error')
local i = o:get('P'):new(7) eq(i:type(), 'object', 'new') eq(i:get('n'):to_object(), 7.0, 'constructed') eq(i:to_json(), '{"n":7}', 'instance') eq(c:eval('Date'):new(0):to_json(), '"1970-01-01T00:00:00.000Z"', 'new Date')
r, e = o:new() eq(r, nil, 'new of an object') eq(e, '{"message":"value is not constructable","name":"TypeError"}', 'not constructable') r, e = c:eval('5'):new() eq(e, 'value is not constructable', 'bare') r, e = c:eval('(()=>1)'):new() eq(e, '{"message":"value is not constructable","name":"TypeError"}', 'arrow function')
r, e = c:eval('(function(){throw new Error("nt")})', 'n.js'):new() eq(r, nil, 'new throws') eq(e, '{"column":28,"message":"nt","stack":"@n.js:1:28","line":1,"name":"Error","sourceURL":"n.js"}', 'new error')
