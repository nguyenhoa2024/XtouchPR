-- require 'objc': what 1.3.8-20261225 answered on 28 Dec 2026 (read-only questions on Foundation classes), replayed on the stand-in runtime of tests/ffi/mockobjc.c. Differences on purpose: docs/ORIGINAL-20261225.md "objc".
local ffi, objc = require 'ffi', require 'objc' local n = 0
local function eq(a, b, what) n = n + 1 if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local function why(f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'an error') return (e:gsub('^.-:%d+: ', ''):gsub('0x%x+', 'P')) end
local View, v = objc.MockView, nil v = View.alloc().init()
-- messages: the parts with a dot, () at the end sends
v.setValue(41)() eq(v.value(), 41, 'number') eq(math.type(v.value()), 'integer', 'integer of Lua') v.value = 7 eq(v.value(), 7, 'property') eq(v.setValue(1)(), nil, 'void')
eq(v.add(1).text('abc').selector('value')(), 9, 'three parts') eq(v.yes(true)(), 1, 'BOOL') eq(v.yes(false)(), 0, 'BOOL') eq(tostring(v.none()), '(null)', 'NULL object') eq(v.none() == nil, false, 'NULL object')
eq(v.same(v)(), v, 'the receiver as an argument') eq(objc.tolua(v.same('x')()), 'x', 'text becomes an object') eq(objc.NSString.stringWithUTF8String('hi')().length(), 2, 'chain')
eq(type(v.value), 'table', 'not sent') eq((tostring(v.add(1).text('a')):gsub('0x%x+', 'P')), 'objc_object_msgstack: P (add:text:)', 'not sent') local m = v.yes(true) eq(m(), 1, 'sent') eq(m(), 1, 'sent again')
eq(why(function() v.nope() end), 'class_getInstanceMethod(P<MockView>, nope<P>) == NULL', 'no method') eq(why(function() v.nope('a')() end), 'class_getInstanceMethod(P<MockView>, nope:<P>) == NULL', 'no method')
eq(why(function() v.has_value('x')() end), 'class_getInstanceMethod(P<MockView>, has_value:<P>) == NULL', '_ stays') eq(why(function() objc.NoSuch:foo() end), "attempt to call a nil value (method 'foo')", 'NULL has no messages')
-- classes
eq(tostring(objc.NoSuch), '(null)', 'unknown') eq(objc.NoSuch == nil, false, 'unknown') eq(objc[5], 5, 'other keys') eq(objc[true], true, 'other keys')
eq(tostring(objc.SEL 'a:b:'), 'a:b:', 'SEL') eq(tostring(objc.SEL(objc.SEL 'init')), 'init', 'SEL') eq(objc.SEL(), nil, 'SEL') eq(objc.SEL(5), 5, 'SEL')
eq(objc.classname 'NSObject', 'NSObject', 'name') eq(objc.classname 'NoSuch', 'nil', 'name') eq(objc.class_name, objc.classname, 'one function')
for _, k in ipairs { 'superclass', 'metaclass' } do eq(select('#', objc[k] 'NoSuch'), 1, k) eq((objc[k] 'NoSuch'), nil, k) end eq(select('#', objc.superclass(objc.NSObject)), 1, 'root') eq(tostring(objc.metaclass 'NSObject'), 'NSObject', 'metaclass')
eq(objc.isa(objc.MockView, 'NSObject'), true, 'isa') eq(objc.isa('NSObject', 'MockView'), false, 'isa') eq(objc.isa(objc.NSObject, 'NoSuch'), true, 'isa')
eq(objc.responds(View, 'alloc'), true, 'responds') eq(objc.responds('MockView', 'value'), true, 'responds') eq(objc.responds('NSString', 'stringWithUTF8String:'), false, 'responds')
for _, k in ipairs { 'method', 'property', 'ivar' } do eq(select('#', objc[k](objc.NSObject, 'zzz')), 1, k) eq((objc[k](objc.NSObject, 'zzz')), nil, k) end eq(objc.property(View), nil, 'property') eq(objc.ivar(View), nil, 'ivar')
eq(objc.methods 'NoSuch'(), nil, 'methods') eq(objc.ivars(nil)(), nil, 'ivars') eq(objc.properties(nil)(), nil, 'properties')
for _, k in ipairs { 'classname', 'superclass', 'metaclass', 'method', 'methods', 'methodimp', 'addmethodimp', 'setmethodimp', 'responds', 'ipairs', 'pairs' } do
  eq(why(function() local r = objc[k]() return r end), "bad argument #1 to 'objc.class' (object, class or class name expected, got nil)", k) end
for _, v in ipairs { 5, {}, true } do eq(why(function() local r = objc.classname(v) return r end), "bad argument #1 to 'objc.class' (object, class or class name expected, got " .. type(v) .. ')', 'classname') end
eq(why(function() local r = objc.isa(objc.NSObject) return r end), "bad argument #2 to 'objc.class' (object, class or class name expected, got nil)", 'isa')
-- values
local A, B = "bad argument #1 to 'objc.toobj' (number/string/boolean/table/objc object expected, got ", "bad argument #1 to 'objc.tolua' (objc object expected, got "
eq(why(objc.toobj), A .. 'no value)', 'toobj') eq(why(objc.toobj, nil), A .. 'nil)', 'toobj') eq(why(objc.toobj, eq), A .. 'function)', 'toobj')
eq(why(objc.tolua), B .. 'no value)', 'tolua') eq(why(objc.tolua, nil), B .. 'nil)', 'tolua') eq(why(objc.tolua, 5), B .. 'number)', 'tolua') eq(why(objc.tolua, 'x'), B .. 'string)', 'tolua') eq(why(objc.tolua, objc.NSObject), B .. 'cdata)', 'tolua') eq(why(objc.tolua, v), B .. 'cdata)', 'tolua')
eq(objc.tolua(objc.toobj(true)), 1, 'NSNumber') eq(math.type(objc.tolua(objc.toobj(5))), 'integer', 'integer') eq(objc.tolua(objc.toobj(1.5)), 1.5, 'float') eq(#objc.tolua(objc.toobj 'a\0b'), 3, 'text with a zero (the original ends it there)')
local t = objc.tolua(objc.toobj { a = { 1, { b = 'c' } } }) eq(t.a[2].b, 'c', 'nested')
local f, a, i = objc.ipairs(objc.toobj { 'a' }) eq(type(f), 'function', 'ipairs') eq(type(a), 'userdata', 'ipairs') eq(i, 0, 'ipairs') f, a, i = objc.pairs(objc.toobj { k = 1 }) eq(type(a), 'table', 'pairs') eq(i, nil, 'pairs')
do local seen = {} for i, k in objc.ipairs(objc.toobj { a = 'x', b = 'y', c = 'z' }) do eq(i, #seen + 1, 'number of a key') seen[i] = objc.tolua(k) end table.sort(seen) eq(table.concat(seen), 'abc', 'ipairs of a dictionary: its keys') end
eq(why(objc.ipairs, 5), "bad argument #1 to 'objc.class' (object, class or class name expected, got number)", 'ipairs') eq(why(objc.ipairs, objc.toobj 'x'), "bad argument #1 to 'objc.ipairs' (NSArray or NSDictionary object expected, got cdata)", 'ipairs')
eq(why(objc.pairs, objc.toobj 'x'), "bad argument #1 to 'objc.pairs' (NSArray or NSDictionary object expected, got cdata)", 'pairs')
for _, k in ipairs { 'block', 'new_block', 'newblock' } do for _, x in ipairs { 5, 'x', {}, true } do eq(why(objc[k], x), "bad argument #1(callback) to 'objc.newblock' (function or callable object expected, got " .. type(x) .. ')', k) end end
eq(v.each(objc.block(setmetatable({}, { __call = function(_, o, x) return 5 end }), 'q@q'))(), 5, 'callable object')
-- own class
local C = objc.newclass('ObservedClass', 'NSObject') eq(tostring(C), 'ObservedClass', 'newclass') eq(objc.newclass('ObservedClass', 'NSObject'), nil, 'there already') eq(objc.addmethodimp(C, 'cbFoo:', function(_, _, x) return x end, '@@:@'), true, 'added')
eq(objc.tolua(C.alloc().init().cbFoo('hi')()), 'hi', 'own method') eq(objc.addmethodimp(C, nil), false, 'nothing to add') eq(tostring(ffi.typeof(C)):match 'objc_class', 'objc_class', 'a type can be printed')
print('observed objc: ' .. n)
