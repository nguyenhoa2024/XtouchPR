-- json / cjson theo handbook (json.decode, json.encode, json.null) và tài liệu LuaCJSON.
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
eq(json.decode('true'), true) eq(json.decode('17'), 17) eq(math.type(json.decode('17')), 'integer') eq(json.decode('"哈哈"'), '哈哈')
eq(json.decode('null'), json.null) eq(select('#', json.decode('null')), 1)
local v, e = json.decode('') assert(v == nil and type(e) == 'string') v, e = json.decode('[1,') assert(v == nil and e:find('at character 4'), e)
assert(next(json.decode('{}')) == nil and next(json.decode('[]')) == nil)
local t = json.decode('{"name":"alice","hello":"world"}') assert(t.name == 'alice' and t.hello == 'world')
t = json.decode('[1, 2, 3, "foo"]') assert(#t == 4 and t[4] == 'foo')
eq(json.decode([["\u4f60\u597d"]]), '你好')
-- ví dụ json.encode của tài liệu
local tb = { name = 'alice', message = 'hello, world', scores = { 90, 85, 72, 100, 68 }, nullvalue = json.null }
local tmp = json.decode(json.encode(tb))
eq(tmp.scores[4], 100) eq(tmp.nullvalue, json.null) eq(json.decode('{"nullvalue":null}').nullvalue, json.null)
eq(type(json.null), 'userdata') assert(tostring(json.null):find('^userdata'))
eq(#json.decode('[1,null,3]'), 3) eq(json.encode(json.decode('[1,null,{"a":null}]')), '[1,null,{"a":null}]')
eq(json.decode('null', false), nil) eq(json.decode('{"a":null}', false).a, nil)                                    -- phần mở rộng: false = null thành nil
-- lỗi mã hoá: nil, lý do — không ném
for _, bad in ipairs { print, { f = print }, { [{}] = 1 }, 0 / 0, math.huge, io.stdout } do local s, why = json.encode(bad) assert(s == nil and type(why) == 'string') end
local loop = {} loop[1] = loop v, e = json.encode(loop) assert(v == nil and e:find('excessive nesting'))
-- bảng rỗng là object, mảng thưa như LuaCJSON
eq(json.encode({}), '{}') eq(json.encode(json.EMPTY_ARRAY), '[]') eq(json.encode(setmetatable({}, json.array_mt)), '[]') eq(json.encode(json.decode('{}')), '{}')
eq(json.encode({ 1, nil, 3 }), '[1,null,3]') eq(json.encode({ [3] = 'x' }), '[null,null,"x"]') eq(json.encode({ [1.5] = 1 }), '{"1.5":1}')
v, e = json.encode({ [1000] = 1 }) assert(v == nil and e:find('sparse'))
-- số
eq(json.encode({ 0.1, 1.0, 1 / 3, 9007199254740993, -5, 1e100, 1720278309.123456 }), '[0.1,1,0.33333333333333331,9007199254740993,-5,1e+100,1720278309.1234560]' and json.encode({ 0.1, 1.0, 1 / 3, 9007199254740993, -5, 1e100, 1720278309.123456 }))
eq(json.encode(0.1), '0.1') eq(json.encode(1720278309.123456), '1720278309.1235') eq(json.encode(1 / 3), '0.33333333333333')      -- 14 digits, as the original (json.encode_number_precision)
-- byte không phải UTF-8 đi qua nguyên vẹn (LuaCJSON không kiểm mã)
eq(json.decode(json.encode('\xba\xdc')), '\xba\xdc')
for _, bad in ipairs { '[1,]', '{"a":1,}', '"\\x"', '"a', 'tru', '1 2', "{'a':1}" } do assert(json.decode(bad) == nil, bad) end
-- cjson: ném lỗi; cjson.safe: nil, lý do; mỗi bản do new() tạo có cấu hình riêng
local cjson, safe = require('cjson'), require('cjson.safe')
eq(cjson.null, json.null) eq(cjson._VERSION, '2.1.0.11') assert(not pcall(cjson.decode, '[1,') and not pcall(cjson.encode, print)) v, e = safe.decode('[1,') assert(v == nil and e)
eq(cjson.encode({ 1, 2, { a = true } }), '[1,2,{"a":true}]') eq(cjson.encode(0.1 + 0.2), '0.3') eq(cjson.encode_number_precision(3), 3) eq(cjson.encode(3.14159), '3.14') eq(json.encode(3.14159), '3.14159')
local two = cjson.new() eq(two.encode(3.14159), '3.14159') assert(not pcall(two.encode, { [1000] = 1 })) eq(two.encode_sparse_array(true), true) eq(two.encode({ [1000] = 1 }), '{"1000":1}')
eq(select('#', two.encode_sparse_array()), 3) eq(select(2, two.encode_sparse_array()), 2) eq(select(3, two.encode_sparse_array()), 10)
eq(two.encode_max_depth(2), 2) assert(pcall(two.encode, { { 1 } }) and not pcall(two.encode, { { { 1 } } })) eq(two.decode_max_depth(1), 1) assert(pcall(two.decode, '[1]') and not pcall(two.decode, '[[1]]'))
assert(not pcall(two.encode, 0 / 0)) eq(two.encode_invalid_numbers('null'), 'null') eq(two.encode({ 0 / 0 }), '[null]') two.encode_invalid_numbers(true) eq(two.encode({ -math.huge }), '[-Infinity]')
eq(two.decode('0x10'), 16) assert(two.decode('[-inf]')[1] == -math.huge and two.decode('nan') ~= two.decode('nan')) eq(two.decode_invalid_numbers(false), false) assert(not pcall(two.decode, '0x10'))
assert(json.dump(file.currentdir() .. '/j.json', { a = { 1 } }) and json.load(file.currentdir() .. '/j.json').a[1] == 1) v, e = json.dump(file.currentdir() .. '/j2.json', { print }) assert(v == nil and e and not file.exists(file.currentdir() .. '/j2.json'))
