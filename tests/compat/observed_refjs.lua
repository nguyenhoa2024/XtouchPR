-- JavaScript functions of the jscore runtime with real arguments: what XXTouch 1.3.8-20261225111225 answered, one eval a line in one context per section (28 Dec 2026).
-- Lines: `JavaScript expression`, then `=> the original's answer` as JSON text (undef, NaN, 5n and bytes written out by $N below), then for each place where we answer something else ON PURPOSE
-- `~ index our answer | reason` (index into the array of the answer, * for the whole). `=> ?` was not answered or not asked, `~ ?` cannot be replayed on the PC: both with the reason, neither is counted as compared.
-- Not to be run on the original as a whole: it was asked there in small batches.
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local PHONE = file.currentdir() == '/'      -- the iPhone: files go to the log folder, and what only a PC answers in another way must be the original's answer there
local DIR = rawget(_G, 'REFJS_D') or (PHONE and XXT_LOG_PATH .. '/' or '') .. 'cb_refjs_d'
local PRE = [=====[var D=__DIR__;
function $N(v,d){var t=typeof v,i,o,k;
if(v===undefined)return 'undef';if(v===null||t==='boolean')return v;if(t==='string')return v.split(D).join('<D>').slice(0,1500);
if(t==='number')return v!==v||v===1/0||v===-1/0?String(v):v===0&&1/v<0?'-0':v;if(t==='bigint')return v+'n';if(t==='symbol')return v.toString();if(t==='function')return '[fn '+v.name+']';
var c=Object.prototype.toString.call(v).slice(8,-1);
if(v instanceof Error)return E(v);
if(ArrayBuffer.isView(v)||c==='ArrayBuffer'){var u=c==='ArrayBuffer'?new Uint8Array(v):new Uint8Array(v.buffer,v.byteOffset,v.byteLength),h='';for(i=0;i<u.length&&i<200;i++)h+=(u[i]<16?'0':'')+u[i].toString(16);return(c==='Uint8Array'&&Buffer.isBuffer(v)?'Buffer':c)+'('+u.length+'):'+h}
if(c==='Date')return 'date:'+(+v);if(c==='RegExp')return String(v);
if(c==='Map'||c==='Set')return[c].concat(Array.from(v).map(function(x){return $N(x,d+1)}));
if(d>5)return '...';if(typeof v.on==='function'&&typeof v.emit==='function')return '[emitter]';if(Array.isArray(v))return v.slice(0,150).map(function(x){return $N(x,d+1)});
if(d>=0&&(typeof Headers==='function'&&v instanceof Headers))return '[Headers]';if(typeof Request==='function'&&v instanceof Request)return '[Request]';if(typeof Response==='function'&&v instanceof Response)return '[Response]';if(typeof ReadableStreamDefaultReader==='function'&&v instanceof ReadableStreamDefaultReader)return '[Reader]';
o={};k=Object.keys(v);for(i=0;i<k.length&&i<80;i++)o[k[i]]=$N(v[k[i]],d+1);return c==='Object'?o:[c,o]}
function E(e){return e&&typeof e==='object'?('THROW '+e.name+': '+e.message+(e.code!==undefined?' ['+e.code+']':'')).split(D).join('<D>'):'THROW value '+String(e)}
function X(f){try{return f()}catch(e){return E(e)}}
function CB(f){return new Promise(function(ok){f(function(){ok([].slice.call(arguments))})})}
function on(t,n){return new Promise(function(ok){t.on(n,function(){ok([].slice.call(arguments))})})}
function J(v){try{return JSON.stringify($N(v,0))}catch(e){return 'JSON '+E(e)}}
function Q(f){globalThis.__r=undefined;var r;try{r=f()}catch(e){__r=E(e);return}if(r&&typeof r==='object'&&typeof r.then==='function')r.then(function(v){__r=J(v)},function(e){__r='REJECT '+E(e)});else __r=J(r)}
]=====]
local bad, count = {}, {equal = 0, purpose = 0, open = 0}
local function same(c, got, want, over)
  c:set('__g', got) c:set('__w', want) c:set('__o', over)
  return c:eval([[(function () {
    function norm(v) { if (Array.isArray(v)) return v.map(norm); if (v && typeof v === 'object') { var o = {}; Object.keys(v).sort().forEach(function (k) { o[k] = norm(v[k]) }); return o } return v }
    function parse(t) { try { return JSON.parse(t) } catch (e) { return t } }
    var g = parse(__g), w = parse(__w), o = JSON.parse(__o);
    Object.keys(o).forEach(function (i) { if (i === '*') w = parse(o[i]); else w[i] = JSON.parse(o[i]) });
    return JSON.stringify(norm(g)) === JSON.stringify(norm(w)) ? 'same' : JSON.stringify(g) + '\\n   want ' + JSON.stringify(w) })()]]):to_string()
end
local quote = function(s) return '"' .. s:gsub('[%c"\\]', function(ch) return ('\\u%04x'):format(ch:byte()) end) .. '"' end
local function section(name, setup, lines)
  local c, asked, want, over, at = js.context(), nil, nil, {}, 0
  local function ev(s, from) local v, e = c:eval(s, from) if not v then bad[#bad + 1] = name .. ': ' .. tostring(e) .. '\n   ' .. s:sub(1, 200) end return v end
  ev((PRE:gsub('__DIR__', function() return quote(DIR) end)) .. '\n;D=require("path").resolve(D);require("fs").rmSync(D,{recursive:true,force:true});require("fs").mkdirSync(D,{recursive:true});0')
  ev(setup .. '\n0')
  local function finish()
    if not asked then return end
    at = at + 1      -- the name tells tests/apitrace whether the calls in this line are answered as the original answers
    ev('Q(function(){return (' .. asked .. '\n)});0', 'refjs-' .. (next(over) and 'differs' or 'equal') .. '-' .. name:gsub('[^%w]+', '_') .. '-' .. at .. '.js')
    local got for _ = 1, 4000 do local v = c:eval('__r') if v and not v:is_undefined() then got = v:to_string() break end sys.msleep(5) end
    local o, n = {}, 0 for i, t in pairs(over) do n = n + 1 o[n] = quote(i) .. ':' .. quote(t) end
    local r = same(c, got or 'TIMEOUT', want, '{' .. table.concat(o, ',') .. '}')
    if r ~= 'same' then bad[#bad + 1] = name .. ': ' .. asked:sub(1, 300) .. '\n   got  ' .. r:sub(1, 1500) else count[n > 0 and 'purpose' or 'equal'] = count[n > 0 and 'purpose' or 'equal'] + 1 end
    asked, over = nil, {}
  end
  for l in lines:gmatch('[^\n]+') do
    if l:sub(1, 5) == '=> ?' .. ' ' then asked = nil count.open = count.open + 1
    elseif l:sub(1, 3) == '=> ' then want = l:sub(4)
    elseif l:sub(1, 4) == '~ ? ' then asked = nil count.open = count.open + 1
    elseif l:sub(1, 2) == '~ ' then local i, t, why = l:match('^~ (%S+) (.*) | (.*)$') if not (PHONE and (why:find('PC of the test', 1, true) or why:find('Linux here', 1, true) or why:find('operating system byte', 1, true))) then over[i] = t end
    else finish() asked = l end
  end
  finish() ev('require("fs").rmSync(D,{recursive:true,force:true});0')
end

section("util", [=====[]=====], [=====[
[util.isArray([]),util.isArray({}),util.isBoolean(true),util.isBoolean(0),util.isBuffer(Buffer.from('a')),util.isBuffer(new Uint8Array(1)),util.isDate(new Date(0)),util.isDate(0),util.isError(new TypeError('x')),util.isError({message:'x'})]
=> [true,false,true,false,true,false,true,false,true,false]
[util.isFunction(isNaN),util.isFunction(1),util.isNull(null),util.isNull(0),util.isNullOrUndefined(null),util.isNullOrUndefined(''),util.isNumber(NaN),util.isNumber('1'),util.isObject({}),util.isObject(null)]
=> [true,false,true,false,true,false,true,false,true,false]
[util.isPrimitive('a'),util.isPrimitive([]),util.isRegExp(/a/),util.isRegExp('a'),util.isString('a'),util.isString(1),util.isSymbol(Symbol.iterator),util.isSymbol('a'),util.isUndefined(undefined),util.isUndefined(null)]
=> [true,false,true,false,true,false,true,false,true,false]
[util.isArray(),util.isBoolean(),util.isBuffer({}),util.isDate(),util.isError(),util.isFunction(),util.isNumber(),util.isObject(),util.isPrimitive(),util.isString()]
=> [false,false,false,false,false,false,false,false,true,false]
new util.TextEncoder().encode('ạ€😀')
=> "Uint8Array(10):e1baa1e282acf09f9880"
new util.TextDecoder().decode(new Uint8Array([0xe1,0xba,0xa1,65]))
=> "ạA"
[new util.TextDecoder('utf-8').encoding,new util.TextDecoder('utf-8',{fatal:true}).fatal,new util.TextDecoder('utf-8',{ignoreBOM:true}).ignoreBOM]
=> ["utf-8",true,true]
X(function(){return new util.TextDecoder('nope')})
=> "THROW RangeError: The \"nope\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]"
[util.TextEncoder===TextEncoder,util.TextDecoder===TextDecoder]
=> [true,true]
CB(function(cb){util.callbackify(async function(a){return a+1})(4,cb)})
=> [null,5]
CB(function(cb){util.callbackify(async function(){throw new Error('no')})(cb)})
=> ["THROW Error: no"]
CB(function(cb){util.callbackify(async function(){throw null})(cb)})
=> ["THROW Error: Promise was rejected with falsy value"]
X(function(){return util.callbackify(5)})
=> "THROW TypeError: The \"original\" argument must be of type function. Received type number (5) [ERR_INVALID_ARG_TYPE]"
X(function(){return util.callbackify(async function(){})()})
=> "THROW TypeError: The last argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]"
util.promisify(function(a,cb){cb(null,a*2)})(21)
=> 42
util.promisify(function(cb){cb(new Error('bad'))})()
=> REJECT THROW Error: bad
util.promisify(function(cb){cb(null,1,2)})()
=> 1
X(function(){return util.promisify(5)})
=> "THROW TypeError: The \"original\" argument must be of type function. Received type number (5) [ERR_INVALID_ARG_TYPE]"
[typeof util.promisify.custom,(function(){function f(){}f[util.promisify.custom]=isNaN;return util.promisify(f)===isNaN})()]
=> ["symbol",true]
X(function(){var d=util.debuglog('cb_x');return [typeof d,d('a %d',1),d.enabled]})
=> ["function","undef","undef"]
~ 2 false | the original has no such property; ours has the one of Node.js or the web standard
X(function(){var n=0,f=util.deprecate(function(a){n+=a;return n},'old','D1');return [f(2),f(3)]})
=> [2,5]
util.format('%s %d %i %f %j %o %O %%','a',1.5,'42.9','1.5x',{a:[1]},[1],{b:{c:{}}})
=> "a 1.5 42 1.5 {\"a\":[1]} [ 1 ] { b: { c: {} } } %"
util.format('%s','x','y',{z:1})
=> "x 'y' { z: 1 }"
util.format('%s %s','x')
=> "x %s"
util.format('%d %d',null,'0x10')
=> "0 16"
util.format('%s',null,undefined,Symbol('q'))
=> "null undefined Symbol(q)"
util.format('%s %s %s',{a:1},[1,2],function f(){})
=> "[object Object] 1,2 function f(){}"
util.format('%s %s',5n,-0)
=> "5 0"
util.format(1,2,'3')
=> "1 2 '3'"
util.formatWithOptions({depth:0},'%o',{a:{b:1}})
=> "{ a: [Object] }"
util.formatWithOptions({colors:true},{a:1,s:'x'})
=> "{ a: 1, s: 'x' }"
X(function(){function A(){}function B(){}B.prototype.hi=function(){return 1};var r=util.inherits(A,B);return [r,new A().hi(),A.super_===B]})
=> ["undef",1,true]
X(function(){return util.inherits(null,function(){})})
=> "THROW TypeError: The constructor to \"inherits\" must not be null or undefined"
X(function(){return util.inherits(function(){},undefined)})
=> "THROW TypeError: The super constructor to \"inherits\" must not be null or undefined"
util.inspect({a:1,b:'x',c:[1,2,{d:null}],e:undefined,f:function g(){},h:Symbol('s'),i:5n})
=> "{ a: 1, b: 'x', c: [ 1, 2, { d: null } ], e: undefined, f: [Function: g], h: Symbol(s), i: 5n }"
util.inspect(new Map([['a',{b:1}]]))+util.inspect(new Set([1,'a']))
=> "Map(1) { 'a' => { b: 1 } }Set(2) { 1, 'a' }"
util.inspect('a\'b\n"')
=> "'a\\'b\n\"'"
util.inspect([undefined,null,NaN,-0,1/0])
=> "[ undefined, null, NaN, -0, Infinity ]"
util.inspect({a:{b:{c:{d:1}}}},{depth:1})+util.inspect({a:{b:{c:{d:1}}}},{depth:null})+util.inspect({a:{b:{c:{d:1}}}},false,0)
=> "{ a: { b: [Object] } }{ a: [Object] }{ a: { b: { c: [Object] } } }"
util.inspect(new Array(200).fill(1)).length
=> 322
util.inspect(Array.from({length:120},function(_,i){return i}),{maxArrayLength:3})
=> "[ 0, 1, 2, ... 117 more items ]"
util.inspect(new Date(0))+util.inspect(/a/g)+util.inspect(new Error('e'))+util.inspect(new RangeError('r'))
=> "1970-01-01T00:00:00.000Z/a/g[Error: e][RangeError: r]"
[util.inspect(null),util.inspect(undefined),util.inspect(5),util.inspect(true),util.inspect(''),util.inspect(Symbol()),util.inspect()]
=> ["null","undefined","5","true","''","Symbol()","undefined"]
util.inspect(Object.create(null))+util.inspect(Object.create({a:1}))+util.inspect(new (class Foo{constructor(){this.a=1}})())
=> "{}{}{ a: 1 }"
util.inspect(Promise.resolve(4))+util.inspect(new WeakMap())+util.inspect(new ArrayBuffer(3))+util.inspect(new DataView(new ArrayBuffer(2)))
=> "Promise { <pending> }{}ArrayBuffer { byteLength: 3 }{}"
util.inspect(new Number(3))+util.inspect(new String('ab'))+util.inspect(new Boolean(false))
=> "{}{ 0: 'a', 1: 'b' }{}"
util.inspect({'a-b':1,2:3,get x(){return 5}})
=> "{ 2: 3, a-b: 1, x: 5 }"
util.inspect(async function q(){})+util.inspect(class Z{})+util.inspect(function*w(){})+util.inspect(function(){})
=> "[Function: q][Function: Z][Function: w][Function: (anonymous)]"
[util.isDeepStrictEqual({a:[1,{b:2}]},{a:[1,{b:2}]}),util.isDeepStrictEqual([1],['1']),util.isDeepStrictEqual(NaN,NaN),util.isDeepStrictEqual(0,-0),util.isDeepStrictEqual(new Set([1,2]),new Set([2,1])),util.isDeepStrictEqual(new Map([[1,2]]),new Map([[1,3]]))]
=> [true,false,true,false,true,false]
[util.isDeepStrictEqual(new Date(1),new Date(1)),util.isDeepStrictEqual(/a/g,/a/i),util.isDeepStrictEqual({},[]),util.isDeepStrictEqual(Buffer.from('a'),Buffer.from('a')),util.isDeepStrictEqual(new Error('a'),new Error('a')),util.isDeepStrictEqual()]
=> [true,false,false,true,true,true]
X(function(){var t={a:1},p=util.createProxyObject(t,{get:function(o,k){return k==='z'?26:o[k]}});return [p.a,p.z]})
=> [1,26]
X(function(){var p=util.createProxyObject({},{has:function(o,k){return k==='q'},set:function(o,k,v){o[k]=v+1;return true}});p.x=1;return ['q' in p,'r' in p,p.x]})
=> [true,false,2]
X(function(){var p=util.createProxyObject({a:1},{ownKeys:function(){return ['m','n']},getOwnPropertyDescriptor:function(){return {value:1,enumerable:true,configurable:true}}});return Object.keys(p)})
=> ["m","n"]
X(function(){var p=util.createProxyObject({a:1,b:2},{deleteProperty:function(o,k){delete o[k];return true}});delete p.a;return Object.keys(p)})
=> ["b"]
X(function(){return __jsc_create_proxy_object({a:3},{get:function(o,k){return typeof k==='string'?k+'!':undefined}}).foo})
=> "foo!"
X(function(){return __jsc_create_proxy_object()})
=> "THROW Error: createProxyObject: handlers must be an object"
util.types.isArrayBuffer(new ArrayBuffer(1))+'|'+util.types.isArrayBuffer(new Uint8Array(1))+'|'+util.types.isArrayBufferView(new DataView(new ArrayBuffer(1)))+'|'+util.types.isArrayBufferView([])
=> "true|false|true|false"
[util.types.isAsyncFunction(async function(){}),util.types.isAsyncFunction(function(){}),util.types.isAsyncFunction(async()=>1),util.types.isGeneratorFunction(function*(){}),util.types.isGeneratorFunction(function(){}),util.types.isGeneratorFunction(async function*(){}),util.types.isGeneratorObject((function*(){})()),util.types.isGeneratorObject({})]
=> [true,false,true,true,false,false,false,false]
~ 6 true | an async generator is a generator function in Node.js; the original says no
[util.types.isBigInt64Array(new BigInt64Array(1)),util.types.isBigUint64Array(new BigUint64Array(1)),util.types.isFloat32Array(new Float32Array(1)),util.types.isFloat64Array(new Float64Array(1)),util.types.isInt16Array(new Int16Array(1)),util.types.isInt32Array(new Int32Array(1)),util.types.isInt8Array(new Int8Array(1)),util.types.isUint16Array(new Uint16Array(1)),util.types.isUint32Array(new Uint32Array(1)),util.types.isUint8Array(new Uint8Array(1)),util.types.isUint8ClampedArray(new Uint8ClampedArray(1)),util.types.isTypedArray(new Int8Array(1)),util.types.isDataView(new DataView(new ArrayBuffer(1)))]
=> [true,true,true,true,true,true,true,true,true,true,true,true,true]
[util.types.isBigInt64Array([]),util.types.isBigUint64Array(1),util.types.isFloat32Array(),util.types.isFloat64Array(null),util.types.isInt16Array({}),util.types.isInt32Array('a'),util.types.isInt8Array(new Uint8Array(1)),util.types.isUint16Array(0),util.types.isUint32Array(0),util.types.isUint8Array(Buffer.from('a')),util.types.isUint8ClampedArray(new Uint8Array(1)),util.types.isTypedArray(new DataView(new ArrayBuffer(1))),util.types.isDataView(new Uint8Array(1))]
=> [false,false,false,false,false,false,false,false,false,true,false,false,false]
[util.types.isBooleanObject(new Boolean(false)),util.types.isBooleanObject(false),util.types.isNumberObject(new Number(1)),util.types.isNumberObject(1),util.types.isStringObject(new String('')),util.types.isStringObject(''),util.types.isBoxedPrimitive(new String('')),util.types.isBoxedPrimitive(''),util.types.isBoxedPrimitive(Object(1n)),util.types.isBoxedPrimitive(Object(Symbol())),util.types.isSymbol(Symbol()),util.types.isSymbol(Object(Symbol())),util.types.isSymbol('')]
=> [true,false,true,false,true,false,true,false,true,true,true,false,false]
[util.types.isDate(new Date()),util.types.isDate({}),util.types.isError(new Error()),util.types.isError({}),util.types.isNativeError(new SyntaxError()),util.types.isNativeError(Object.create(Error.prototype)),util.types.isMap(new Map()),util.types.isMap(new Set()),util.types.isSet(new Set()),util.types.isSet(new Map()),util.types.isWeakMap(new WeakMap()),util.types.isWeakMap(new Map()),util.types.isWeakSet(new WeakSet()),util.types.isWeakSet(new Set())]
=> [true,false,true,false,true,false,true,false,true,false,true,false,true,false]
[util.types.isPromise(Promise.resolve()),util.types.isPromise({then:function(){}}),util.types.isRegExp(/a/),util.types.isRegExp({}),util.types.isRegExp(),util.types.isPromise(),util.types.isMap(),util.types.isDate(),util.types.isError(),util.types.isSymbol()]
=> [true,false,true,false,false,false,false,false,false,false]
[util.types.isError(new DOMException('a')),util.types.isNativeError(new DOMException('a')),util.isError(new DOMException('a')),util.types.isDate(Object.create(Date.prototype)),util.isDate(Object.create(Date.prototype)),util.types.isError(Object.create(Error.prototype))]
=> [true,false,true,true,true,true]
~ 3 false | an object that only inherits from Date.prototype is no date in Node.js and has no time value
~ 4 false | an object that only inherits from Date.prototype is no date in Node.js and has no time value
]=====])
section("buffer", [=====[]=====], [=====[
(function(){var b=Buffer.alloc(3);return [b.writeInt8(-5),b.writeInt8(127,1),b,b.readInt8(),b.readInt8(1),b.readInt8(1),X(function(){return b.readInt8(3)}),X(function(){return b.writeInt8(-5,3)}),X(function(){return b.readInt8(-1)}),X(function(){return b.readInt8('0')})]})()
=> [1,2,"Buffer(3):fb7f00",-5,127,127,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-5]
(function(){var b=Buffer.alloc(2);return [X(function(){return b.writeInt8(128)}),X(function(){return b.writeInt8('3')}),X(function(){return b.writeInt8(undefined)}),X(function(){return b.writeInt8(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",1,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(2):0300"]
~ 3 1 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(2):0100" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(3);return [b.writeUInt8(200),b.writeUInt8(255,1),b,b.readUInt8(),b.readUInt8(1),b.readUInt8(1),X(function(){return b.readUInt8(3)}),X(function(){return b.writeUInt8(200,3)}),X(function(){return b.readUInt8(-1)}),X(function(){return b.readUInt8('0')})]})()
=> [1,2,"Buffer(3):c8ff00",200,255,255,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",200]
(function(){var b=Buffer.alloc(2);return [X(function(){return b.writeUInt8(256)}),X(function(){return b.writeUInt8('3')}),X(function(){return b.writeUInt8(undefined)}),X(function(){return b.writeUInt8(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",1,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(2):0300"]
~ 3 1 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(2):0100" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(3);return [b.writeUint8(201),b.writeUint8(0,1),b,b.readUint8(),b.readUint8(1),b.readUint8(1),X(function(){return b.readUint8(3)}),X(function(){return b.writeUint8(201,3)}),X(function(){return b.readUint8(-1)}),X(function(){return b.readUint8('0')})]})()
=> [1,2,"Buffer(3):c90000",201,0,0,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",201]
(function(){var b=Buffer.alloc(2);return [X(function(){return b.writeUint8(-1)}),X(function(){return b.writeUint8('3')}),X(function(){return b.writeUint8(undefined)}),X(function(){return b.writeUint8(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",1,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(2):0300"]
~ 3 1 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(2):0100" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(5);return [b.writeInt16LE(-300),b.writeInt16LE(32767,2),b,b.readInt16LE(),b.readInt16LE(2),b.readInt16LE(1),X(function(){return b.readInt16LE(4)}),X(function(){return b.writeInt16LE(-300,4)}),X(function(){return b.readInt16LE(-1)}),X(function(){return b.readInt16LE('0')})]})()
=> [2,4,"Buffer(5):d4feff7f00",-300,32767,-2,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-300]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeInt16LE(32768)}),X(function(){return b.writeInt16LE('3')}),X(function(){return b.writeInt16LE(undefined)}),X(function(){return b.writeInt16LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):03000000"]
~ 3 2 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(4):01000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(5);return [b.writeInt16BE(-300),b.writeInt16BE(32767,2),b,b.readInt16BE(),b.readInt16BE(2),b.readInt16BE(1),X(function(){return b.readInt16BE(4)}),X(function(){return b.writeInt16BE(-300,4)}),X(function(){return b.readInt16BE(-1)}),X(function(){return b.readInt16BE('0')})]})()
=> [2,4,"Buffer(5):fed47fff00",-300,32767,-11137,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-300]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeInt16BE(32768)}),X(function(){return b.writeInt16BE('3')}),X(function(){return b.writeInt16BE(undefined)}),X(function(){return b.writeInt16BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):00030000"]
~ 3 2 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(4):00010000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(5);return [b.writeUInt16LE(65000),b.writeUInt16LE(1,2),b,b.readUInt16LE(),b.readUInt16LE(2),b.readUInt16LE(1),X(function(){return b.readUInt16LE(4)}),X(function(){return b.writeUInt16LE(65000,4)}),X(function(){return b.readUInt16LE(-1)}),X(function(){return b.readUInt16LE('0')})]})()
=> [2,4,"Buffer(5):e8fd010000",65000,1,509,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65000]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUInt16LE(-1)}),X(function(){return b.writeUInt16LE('3')}),X(function(){return b.writeUInt16LE(undefined)}),X(function(){return b.writeUInt16LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):03000000"]
~ 3 2 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(4):01000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(5);return [b.writeUInt16BE(65000),b.writeUInt16BE(1,2),b,b.readUInt16BE(),b.readUInt16BE(2),b.readUInt16BE(1),X(function(){return b.readUInt16BE(4)}),X(function(){return b.writeUInt16BE(65000,4)}),X(function(){return b.readUInt16BE(-1)}),X(function(){return b.readUInt16BE('0')})]})()
=> [2,4,"Buffer(5):fde8000100",65000,1,59392,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65000]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUInt16BE(-1)}),X(function(){return b.writeUInt16BE('3')}),X(function(){return b.writeUInt16BE(undefined)}),X(function(){return b.writeUInt16BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):00030000"]
~ 3 2 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(4):00010000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(5);return [b.writeUint16LE(65001),b.writeUint16LE(2,2),b,b.readUint16LE(),b.readUint16LE(2),b.readUint16LE(1),X(function(){return b.readUint16LE(4)}),X(function(){return b.writeUint16LE(65001,4)}),X(function(){return b.readUint16LE(-1)}),X(function(){return b.readUint16LE('0')})]})()
=> [2,4,"Buffer(5):e9fd020000",65001,2,765,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65001]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUint16LE(65536)}),X(function(){return b.writeUint16LE('3')}),X(function(){return b.writeUint16LE(undefined)}),X(function(){return b.writeUint16LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):03000000"]
~ 3 2 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(4):01000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(5);return [b.writeUint16BE(65001),b.writeUint16BE(2,2),b,b.readUint16BE(),b.readUint16BE(2),b.readUint16BE(1),X(function(){return b.readUint16BE(4)}),X(function(){return b.writeUint16BE(65001,4)}),X(function(){return b.readUint16BE(-1)}),X(function(){return b.readUint16BE('0')})]})()
=> [2,4,"Buffer(5):fde9000200",65001,2,59648,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65001]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUint16BE(65536)}),X(function(){return b.writeUint16BE('3')}),X(function(){return b.writeUint16BE(undefined)}),X(function(){return b.writeUint16BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):00030000"]
~ 3 2 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(4):00010000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(9);return [b.writeInt32LE(-70000),b.writeInt32LE(2147483647,4),b,b.readInt32LE(),b.readInt32LE(4),b.readInt32LE(1),X(function(){return b.readInt32LE(6)}),X(function(){return b.writeInt32LE(-70000,6)}),X(function(){return b.readInt32LE(-1)}),X(function(){return b.readInt32LE('0')})]})()
=> [4,8,"Buffer(9):90eefeffffffff7f00",-70000,2147483647,-274,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-70000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeInt32LE(2147483648)}),X(function(){return b.writeInt32LE('3')}),X(function(){return b.writeInt32LE(undefined)}),X(function(){return b.writeInt32LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0300000000000000"]
~ 3 4 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(8):0100000000000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(9);return [b.writeInt32BE(-70000),b.writeInt32BE(2147483647,4),b,b.readInt32BE(),b.readInt32BE(4),b.readInt32BE(1),X(function(){return b.readInt32BE(6)}),X(function(){return b.writeInt32BE(-70000,6)}),X(function(){return b.readInt32BE(-1)}),X(function(){return b.readInt32BE('0')})]})()
=> [4,8,"Buffer(9):fffeee907fffffff00",-70000,2147483647,-17919873,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-70000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeInt32BE(2147483648)}),X(function(){return b.writeInt32BE('3')}),X(function(){return b.writeInt32BE(undefined)}),X(function(){return b.writeInt32BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0000000300000000"]
~ 3 4 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(8):0000000100000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(9);return [b.writeUInt32LE(4000000000),b.writeUInt32LE(7,4),b,b.readUInt32LE(),b.readUInt32LE(4),b.readUInt32LE(1),X(function(){return b.readUInt32LE(6)}),X(function(){return b.writeUInt32LE(4000000000,6)}),X(function(){return b.readUInt32LE(-1)}),X(function(){return b.readUInt32LE('0')})]})()
=> [4,8,"Buffer(9):00286bee0700000000",4000000000,7,133065512,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUInt32LE(-1)}),X(function(){return b.writeUInt32LE('3')}),X(function(){return b.writeUInt32LE(undefined)}),X(function(){return b.writeUInt32LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0300000000000000"]
~ 3 4 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(8):0100000000000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(9);return [b.writeUInt32BE(4000000000),b.writeUInt32BE(7,4),b,b.readUInt32BE(),b.readUInt32BE(4),b.readUInt32BE(1),X(function(){return b.readUInt32BE(6)}),X(function(){return b.writeUInt32BE(4000000000,6)}),X(function(){return b.readUInt32BE(-1)}),X(function(){return b.readUInt32BE('0')})]})()
=> [4,8,"Buffer(9):ee6b28000000000700",4000000000,7,1797783552,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUInt32BE(-1)}),X(function(){return b.writeUInt32BE('3')}),X(function(){return b.writeUInt32BE(undefined)}),X(function(){return b.writeUInt32BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0000000300000000"]
~ 3 4 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(8):0000000100000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(9);return [b.writeUint32LE(4000000001),b.writeUint32LE(8,4),b,b.readUint32LE(),b.readUint32LE(4),b.readUint32LE(1),X(function(){return b.readUint32LE(6)}),X(function(){return b.writeUint32LE(4000000001,6)}),X(function(){return b.readUint32LE(-1)}),X(function(){return b.readUint32LE('0')})]})()
=> [4,8,"Buffer(9):01286bee0800000000",4000000001,8,149842728,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000001]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUint32LE(4294967296)}),X(function(){return b.writeUint32LE('3')}),X(function(){return b.writeUint32LE(undefined)}),X(function(){return b.writeUint32LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0300000000000000"]
~ 3 4 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(8):0100000000000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(9);return [b.writeUint32BE(4000000001),b.writeUint32BE(8,4),b,b.readUint32BE(),b.readUint32BE(4),b.readUint32BE(1),X(function(){return b.readUint32BE(6)}),X(function(){return b.writeUint32BE(4000000001,6)}),X(function(){return b.readUint32BE(-1)}),X(function(){return b.readUint32BE('0')})]})()
=> [4,8,"Buffer(9):ee6b28010000000800",4000000001,8,1797783808,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000001]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUint32BE(4294967296)}),X(function(){return b.writeUint32BE('3')}),X(function(){return b.writeUint32BE(undefined)}),X(function(){return b.writeUint32BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0000000300000000"]
~ 3 4 | Node.js writes the whole part of a broken number; the original throws, so its scripts never pass one
~ 4 "Buffer(8):0000000100000000" | follows from the accepted 1.7 before it
(function(){var b=Buffer.alloc(9);return [b.writeFloatLE(1.5),b.writeFloatLE(-0.1,4),b,b.readFloatLE(),b.readFloatLE(4),b.readFloatLE(1),X(function(){return b.readFloatLE(6)}),X(function(){return b.writeFloatLE(1.5,6)}),X(function(){return b.readFloatLE(-1)}),X(function(){return b.readFloatLE('0')})]})()
=> [4,8,"Buffer(9):0000c03fcdccccbd00",1.5,-0.10000000149011612,-201064448,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",1.5]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeFloatLE(1e300)}),X(function(){return b.writeFloatLE('3')}),X(function(){return b.writeFloatLE(undefined)}),X(function(){return b.writeFloatLE(1.7)}),b]})()
=> [4,4,4,4,"Buffer(8):9a99d93f00000000"]
(function(){var b=Buffer.alloc(9);return [b.writeFloatBE(1.5),b.writeFloatBE(-0.1,4),b,b.readFloatBE(),b.readFloatBE(4),b.readFloatBE(1),X(function(){return b.readFloatBE(6)}),X(function(){return b.writeFloatBE(1.5,6)}),X(function(){return b.readFloatBE(-1)}),X(function(){return b.readFloatBE('0')})]})()
=> [4,8,"Buffer(9):3fc00000bdcccccd00",1.5,-0.10000000149011612,-2.00004506111145,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",1.5]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeFloatBE(1e300)}),X(function(){return b.writeFloatBE('3')}),X(function(){return b.writeFloatBE(undefined)}),X(function(){return b.writeFloatBE(1.7)}),b]})()
=> [4,4,4,4,"Buffer(8):3fd9999a00000000"]
(function(){var b=Buffer.alloc(17);return [b.writeDoubleLE(3.141592653589793),b.writeDoubleLE(-1e300,8),b,b.readDoubleLE(),b.readDoubleLE(8),b.readDoubleLE(1),X(function(){return b.readDoubleLE(10)}),X(function(){return b.writeDoubleLE(3.141592653589793,10)}),X(function(){return b.readDoubleLE(-1)}),X(function(){return b.readDoubleLE('0')})]})()
=> [8,16,"Buffer(17):182d4454fb2109409c7500883ce437fe00",3.141592653589793,-1e+300,-1.2967006623460682e-172,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",3.141592653589793]
(function(){var b=Buffer.alloc(16);return [X(function(){return b.writeDoubleLE(NaN)}),X(function(){return b.writeDoubleLE('3')}),X(function(){return b.writeDoubleLE(undefined)}),X(function(){return b.writeDoubleLE(1.7)}),b]})()
=> [8,8,8,8,"Buffer(16):333333333333fb3f0000000000000000"]
(function(){var b=Buffer.alloc(17);return [b.writeDoubleBE(3.141592653589793),b.writeDoubleBE(-1e300,8),b,b.readDoubleBE(),b.readDoubleBE(8),b.readDoubleBE(1),X(function(){return b.readDoubleBE(10)}),X(function(){return b.writeDoubleBE(3.141592653589793,10)}),X(function(){return b.readDoubleBE(-1)}),X(function(){return b.readDoubleBE('0')})]})()
=> [8,16,"Buffer(17):400921fb54442d18fe37e43c8800759c00",3.141592653589793,-1e+300,1.1153364239639558e-264,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",3.141592653589793]
(function(){var b=Buffer.alloc(16);return [X(function(){return b.writeDoubleBE(NaN)}),X(function(){return b.writeDoubleBE('3')}),X(function(){return b.writeDoubleBE(undefined)}),X(function(){return b.writeDoubleBE(1.7)}),b]})()
=> [8,8,8,8,"Buffer(16):3ffb3333333333330000000000000000"]
[Buffer.alloc(3),Buffer.alloc(3,1),Buffer.alloc(5,'ab'),Buffer.alloc(4,'6162','hex'),Buffer.alloc(2,Buffer.from('xyz')),Buffer.alloc(0),Buffer.allocUnsafe(3).length,Buffer.alloc(3,257),Buffer.alloc(3,''),Buffer.alloc(3,'é','latin1')]
=> ["Buffer(3):000000","Buffer(3):010101","Buffer(5):6162616261","Buffer(4):61626162","Buffer(2):7879","Buffer(0):",3,"Buffer(3):010101","Buffer(3):000000","Buffer(3):e9e9e9"]
[X(function(){return Buffer.alloc(-1)}),X(function(){return Buffer.alloc('5')}),X(function(){return Buffer.alloc()}),X(function(){return Buffer.allocUnsafe(-1)}),X(function(){return Buffer.allocUnsafe('a')}),X(function(){return Buffer.alloc(1.5).length})]
=> ["THROW RangeError: The value of \"size\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]","THROW TypeError: The \"size\" argument must be of type number. [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"size\" argument must be of type number. [ERR_INVALID_ARG_TYPE]","THROW RangeError: The value of \"size\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]","THROW TypeError: The \"size\" argument must be of type number. [ERR_INVALID_ARG_TYPE]",1]
[Buffer.byteLength('ạ'),Buffer.byteLength('abcd','hex'),Buffer.byteLength('YWJj','base64'),Buffer.byteLength('YQ==','base64'),Buffer.byteLength('ab','utf16le'),Buffer.byteLength('ạ','latin1'),Buffer.byteLength(new ArrayBuffer(7)),Buffer.byteLength(Buffer.from('abc')),Buffer.byteLength('')]
=> [3,2,3,1,4,1,7,3,0]
[X(function(){return Buffer.byteLength()}),X(function(){return Buffer.byteLength(null)}),X(function(){return Buffer.byteLength({})}),X(function(){return Buffer.byteLength('a','nope')})]
=> [0,0,0,1]
[Buffer.compare(Buffer.from('a'),Buffer.from('b')),Buffer.compare(Buffer.from('b'),Buffer.from('a')),Buffer.compare(Buffer.from('ab'),Buffer.from('ab')),Buffer.compare(Buffer.from('ab'),Buffer.from('a')),Buffer.compare(new Uint8Array([1]),new Uint8Array([2])),X(function(){return Buffer.compare('a','b')}),X(function(){return Buffer.compare(Buffer.from('a'))})]
=> [-1,1,0,1,-1,"THROW TypeError: The \"buf1\" argument must be an instance of Buffer or Uint8Array. [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"buf2\" argument must be an instance of Buffer or Uint8Array. [ERR_INVALID_ARG_TYPE]"]
[Buffer.concat([Buffer.from('a'),Buffer.from('bc')]),Buffer.concat([Buffer.from('abc'),Buffer.from('d')],2),Buffer.concat([Buffer.from('a')],3),Buffer.concat([]),Buffer.concat([new Uint8Array([1,2])])]
=> ["Buffer(3):616263","Buffer(2):6162","Buffer(3):610000","Buffer(0):","Buffer(2):0102"]
[X(function(){return Buffer.concat('a')}),X(function(){return Buffer.concat()}),X(function(){return Buffer.concat([1])}),X(function(){return Buffer.concat([Buffer.from('a')],-1)})]
=> ["Buffer(1):61","undef","Buffer(0):","THROW RangeError: The value of \"length\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]"]
[Buffer.from('ạ'),Buffer.from('616','hex'),Buffer.from('YWJ','base64'),Buffer.from('ab','utf16le'),Buffer.from('é€','latin1'),Buffer.from('é','ascii'),Buffer.from('é','binary'),Buffer.from([1,256,-1,'3',2.7]),Buffer.from(new Uint16Array([258,3])),Buffer.from(new Uint8Array([1,2,3]).buffer,1),Buffer.from(new Uint8Array([1,2,3]).buffer,1,1),Buffer.from(Buffer.from('q')),Buffer.from({length:2,0:5,1:6})]
=> ["Buffer(3):e1baa1","Buffer(1):61","Buffer(0):","Buffer(4):61006200","Buffer(2):e93f","Buffer(1):65","Buffer(1):e9","Buffer(5):0100ff0302","Buffer(4):02010300","Buffer(2):0203","Buffer(1):02","Buffer(1):71","Buffer(2):0506"]
~ 2 "Buffer(2):6162" | base64 without padding is decoded as in Node.js; the original loses the bytes
~ 4 "Buffer(2):e9ac" | latin1 keeps the low byte as in Node.js; the original writes a question mark
~ 5 "Buffer(1):e9" | ascii keeps the low byte as in Node.js; the original drops the accent
[X(function(){return Buffer.from(5)}),X(function(){return Buffer.from()}),X(function(){return Buffer.from('a','nope')}),X(function(){return Buffer.from({type:'Buffer',data:[1,2]})}),X(function(){return Buffer.from(new String('ab'))}),X(function(){return Buffer.from('ab','UTF8')}),X(function(){return Buffer.from('ab','ucs2')}),X(function(){return Buffer.from('YW-_','base64')}),X(function(){return Buffer.from('6 1','hex')})]
=> ["THROW TypeError: The first argument must be of type string or an instance of Buffer, ArrayBuffer, or Array or an Array-like Object. [ERR_INVALID_ARG_TYPE]","Buffer(0):","THROW TypeError: Unknown encoding: nope [ERR_UNKNOWN_ENCODING]","Buffer(2):0102","Buffer(2):0000","Buffer(2):6162","Buffer(4):61006200","Buffer(0):","Buffer(0):"]
~ 4 "Buffer(2):6162" | the text of a String object as in Node.js; the original gives zero bytes
~ 7 "Buffer(3):616fbf" | url-safe or unpadded base64 is decoded as in Node.js; the original gives nothing
[Buffer.isBuffer(Buffer.alloc(1)),Buffer.isBuffer(new Uint8Array(1)),Buffer.isBuffer('a'),Buffer.isBuffer({}),Buffer.isBuffer(5)]
=> [true,false,false,false,false]
[Buffer('ab').length,X(function(){return new Buffer('ab')}),X(function(){return new Buffer(3)}),X(function(){return Buffer([1,2])}),X(function(){return new (require('buffer').Buffer)('616263','hex')})]
=> [2,"Buffer(2):6162","Buffer(3):000000","Buffer(2):0102","Buffer(3):616263"]
(function(){var a=Buffer.from('abcdef'),b=Buffer.from('cd');return [a.compare(b),b.compare(a),a.compare(b,0,2,2,4),a.compare(a),a.compare(b,1),X(function(){return a.compare('a')}),X(function(){return a.compare(b,0,9)}),X(function(){return a.compare(b,-1)})]})()
=> [-1,1,0,0,-1,"THROW TypeError: The \"target\" argument must be an instance of Buffer or Uint8Array. [ERR_INVALID_ARG_TYPE]","THROW RangeError: The value of \"targetEnd\" is out of range. It must be >= 0 && <= 2. Received 9 [ERR_OUT_OF_RANGE]","THROW RangeError: The value of \"targetStart\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]"]
(function(){var a=Buffer.from('abcdef'),b=Buffer.alloc(4);return [a.copy(b),b.toString(),a.copy(b,1,4),b.toString(),a.copy(b,0,2,3),b.toString(),a.copy(b,9),a.copy(b,0,9),a.copy(b,2,1,100),b.toString(),X(function(){return a.copy(b,-1)}),X(function(){return a.copy(b,0,-1)}),X(function(){return a.copy('x')})]})()
=> THROW RangeError: The value of "sourceStart" is out of range. It must be >= 0 && <= 6. Received 9 [ERR_OUT_OF_RANGE]
(function(){var a=Buffer.from('abcdef');a.copy(a,2,0,4);return a.toString()})()
=> "ababcd"
(function(){var a=Buffer.from('abc');return [a.equals(Buffer.from('abc')),a.equals(Buffer.from('abd')),a.equals(new Uint8Array([97,98,99])),a.equals(a),X(function(){return a.equals()}),X(function(){return a.equals(5)}),X(function(){return a.equals({})})]})()
=> [true,false,true,true,false,false,false]
[Buffer.alloc(4).fill('ab'),Buffer.alloc(4).fill(7,1,3),Buffer.alloc(4).fill(300),Buffer.alloc(4).fill(Buffer.from([1,2,3])),Buffer.alloc(4,1).fill(),Buffer.alloc(4,1).fill(''),Buffer.alloc(4).fill('a',2),Buffer.alloc(4).fill('ạ')]
=> ["Buffer(4):61626162","Buffer(4):00070700","Buffer(4):2c2c2c2c","Buffer(4):01020301","Buffer(4):00000000","Buffer(4):00000000","Buffer(4):00006161","Buffer(4):e1baa1e1"]
[X(function(){return Buffer.alloc(4).fill(1,-1)}),X(function(){return Buffer.alloc(4).fill(1,0,9)}),X(function(){return Buffer.alloc(4).fill(1,3,1)}),X(function(){return Buffer.alloc(4).fill('zz','hex')})]
=> ["Buffer(4):01010101","Buffer(4):01010101","Buffer(4):00000000","Buffer(4):7a7a7a7a"]
~ 3 "Buffer(4):00000000" | no byte in the hex text, so nothing is filled; the original fills the letters themselves
(function(){var b=Buffer.from('this is a buffer is');return [b.indexOf('is'),b.indexOf('is',3),b.indexOf('is',-2),b.indexOf(97),b.indexOf(Buffer.from('buf')),b.indexOf('nope'),b.indexOf('is',99),b.indexOf('6275','hex'),b.indexOf('6275',0,'hex'),b.indexOf(new Uint8Array([98])),b.indexOf(97+256),b.indexOf('s',-99)]})()
=> [2,5,17,8,10,-1,-1,-1,10,10,8,3]
(function(){var b=Buffer.from('this is a buffer is');return [b.lastIndexOf('is'),b.lastIndexOf('is',16),b.lastIndexOf('is',-3),b.lastIndexOf(97),b.lastIndexOf(Buffer.from('buf')),b.lastIndexOf('nope'),b.lastIndexOf('is',0),b.lastIndexOf('th',0),b.lastIndexOf('6973',undefined,'hex')]})()
=> [17,5,5,8,10,-1,-1,0,17]
(function(){var b=Buffer.from('this is');return [b.includes('is'),b.includes('is',6),b.includes(104),b.includes(Buffer.from('hi')),b.includes('x'),b.includes('')]})()
=> [true,false,true,true,false,false]
[X(function(){return Buffer.from('a').indexOf()}),X(function(){return Buffer.from('a').indexOf(null)}),X(function(){return Buffer.from('a').lastIndexOf({})}),X(function(){return Buffer.from('a').includes()})]
=> [-1,-1,-1,false]
(function(){var b=Buffer.from('abcdef');return [b.slice(1,3),b.slice(-2),b.slice(2),b.slice(),b.slice(4,2),b.slice(0,99),b.slice('1','2'),b.subarray(1,3),b.subarray(-2),b.subarray(4,2),b.subarray(),Buffer.isBuffer(b.subarray(1))]})()
=> ["Buffer(2):6263","Buffer(2):6566","Buffer(4):63646566","Buffer(6):616263646566","Buffer(0):","Buffer(6):616263646566","Buffer(6):616263646566","Buffer(2):6263","Buffer(2):6566","Buffer(0):","Buffer(6):616263646566",true]
(function(){var b=Buffer.from('abcdef'),s=b.subarray(1,3),c=b.slice(1,3);s[0]=65;return [b.toString(),c.toString(),s.parent===b.buffer,s.byteOffset]})()
=> ["aAcdef","bc",false,1]
[Buffer.from('0102','hex').swap16(),Buffer.from('01020304','hex').swap16(),Buffer.from('01020304','hex').swap32(),Buffer.from('0102030405060708','hex').swap64(),X(function(){return Buffer.alloc(3).swap16()}),X(function(){return Buffer.alloc(3).swap32()}),X(function(){return Buffer.alloc(3).swap64()})]
=> ["Buffer(2):0201","Buffer(4):02010403","Buffer(4):04030201","Buffer(8):0807060504030201","THROW RangeError: Buffer size must be a multiple of 16-bits","THROW RangeError: Buffer size must be a multiple of 32-bits","THROW RangeError: Buffer size must be a multiple of 64-bits"]
[Buffer.from('ab').toJSON(),JSON.stringify(Buffer.from([1,2])),Buffer.alloc(0).toJSON()]
=> [{"type":"Buffer","data":[97,98]},"{\"type\":\"Buffer\",\"data\":[1,2]}",{"type":"Buffer","data":[]}]
(function(){var b=Buffer.from('aé€');return [b.toString(),b.toString('hex'),b.toString('base64'),b.toString('latin1'),b.toString('ascii'),b.toString('binary'),b.toString('utf16le'),b.toString('utf8',1,3),b.toString('utf8',-5,2),b.toString(undefined,1),b.toString('hex',4,2),X(function(){return b.toString('nope')}),X(function(){return b.toString(null)}),b.toString('UTF-8'),b.toString('HEX')]})()
=> ["aé€","61c3a9e282ac","YcOp4oKs","aÃ©â¬","aC)b\u0002,","aÃ©â¬","썡겂","é","a�","é€","","THROW TypeError: Unknown encoding: nope [ERR_UNKNOWN_ENCODING]","THROW TypeError: Unknown encoding: null [ERR_UNKNOWN_ENCODING]","aé€","61c3a9e282ac"]
~ 12 "aé€" | null counts as no encoding, as undefined does; the original throws
(function(){var b=Buffer.alloc(6);return [b.write('ab'),b.write('cd',3),b,b.write('zzzz',4),b,b.write('6162','hex'),b.write('q',1,1),b.write('6364',2,'hex'),b.write('efgh',0,2,'latin1'),b]})()
=> [2,2,"Buffer(6):656663647a7a",2,"Buffer(6):656663647a7a",2,1,2,2,"Buffer(6):656663647a7a"]
[X(function(){return Buffer.alloc(2).write('a',5)}),X(function(){return Buffer.alloc(2).write('a',-1)}),X(function(){return Buffer.alloc(2).write()}),X(function(){return Buffer.alloc(2).write(5)}),X(function(){return Buffer.alloc(2).write('a',0,9)}),X(function(){return Buffer.alloc(2).write('a','nope')})]
=> ["THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",0,1,1,1]
[btoa('abc'),btoa(''),btoa('é'),X(function(){return btoa('ạ')}),X(function(){return btoa()}),btoa(12),btoa(null),atob('YWJj'),atob(''),atob(' YW Jj'),X(function(){return atob('YQ')}),X(function(){return atob('*')}),X(function(){return atob()}),atob('6Q==')]
=> ["YWJj","","6Q==","THROW Error: The string to be encoded contains characters outside of the Latin1 range.","","MTI=","","abc","","abc","THROW Error: The string to be decoded is not correctly encoded.","","","é"]
[X(function(){return __typedArrayToBase64(new Uint8Array([1,2,3]))}),X(function(){return __typedArrayToBase64(new Uint8Array(0))}),X(function(){return __typedArrayToBase64(Buffer.from('hello'))}),X(function(){return __base64ToUint8Array('AQID')}),X(function(){return __base64ToUint8Array('')}),X(function(){return __base64ToUint8Array('AQ==')})]
=> ["AQID","","aGVsbG8=","Uint8Array(3):010203","Uint8Array(0):","Uint8Array(1):01"]
[X(function(){return __typedArrayToBase64()}),X(function(){return __typedArrayToBase64('abc')}),X(function(){return __typedArrayToBase64(new Uint16Array([1,2]))}),X(function(){return __typedArrayToBase64(new Uint8Array([9,8,7,6]).subarray(1,3))}),X(function(){return __base64ToUint8Array()}),X(function(){return __base64ToUint8Array('*')}),X(function(){return __base64ToUint8Array('AQ')}),X(function(){return __base64ToUint8Array('A-_x')})]
=> [null,null,"AQACAA==","CAc=",null,"Uint8Array(0):",null,null]
[new TextEncoder().encode('ạb'),new TextEncoder().encode(),new TextEncoder().encode(5),new TextEncoder().encode('\ud800x'),new TextEncoder().encoding]
=> ["Uint8Array(4):e1baa162","Uint8Array(0):","Uint8Array(1):35","Uint8Array(0):","utf-8"]
~ 3 "Uint8Array(4):efbfbd78" | half a surrogate pair becomes U+FFFD as the standard says; the original loses the whole text
(function(){var u=new Uint8Array(4);return [new TextEncoder().encodeInto('aạbc',u),u,new TextEncoder().encodeInto('ạạ',u),X(function(){return new TextEncoder().encodeInto('a')}),X(function(){return new TextEncoder().encodeInto('a',[])})]})()
=> [{"written":4,"read":2},"Uint8Array(4):e1baa1a1",{"written":3,"read":1},"THROW TypeError: The \"dest\" argument must be an instance of Uint8Array. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"dest\" argument must be an instance of Uint8Array. Received an instance of Array [ERR_INVALID_ARG_TYPE]"]
[new TextDecoder().decode(new Uint8Array([0xef,0xbb,0xbf,97])),new TextDecoder('utf-8',{ignoreBOM:true}).decode(new Uint8Array([0xef,0xbb,0xbf,97])).length,new TextDecoder().decode(),new TextDecoder().decode(new Uint8Array([98,99]).buffer),new TextDecoder().decode(new DataView(new Uint8Array([98,99]).buffer,1)),X(function(){return new TextDecoder().decode('abc')}),X(function(){return new TextDecoder('utf-8',{fatal:true}).decode(new Uint8Array([0xff]))})]
=> ["a",2,"","bc","c","THROW TypeError: The \"list\" argument must be an instance of SharedArrayBuffer, ArrayBuffer or ArrayBufferView. [ERR_INVALID_ARG_TYPE]","THROW TypeError: The encoded data was not valid for encoding utf-8 [ERR_ENCODING_INVALID_ENCODED_DATA]"]
(function(){var d=new TextDecoder(),s=d.decode(new Uint8Array([0xe1,0xba]),{stream:true});return [s,d.decode(new Uint8Array([0xa1]),{stream:true}),d.decode()]})()
=> ["","ạ",""]
['utf8','UTF-8','utf-16le','latin1','iso-8859-1','windows-1252','ascii','utf-16be','gbk','shift_jis'].map(function(n){return n+':'+X(function(){return new TextDecoder(n).encoding})})
=> ["utf8:utf-8","UTF-8:utf-8","utf-16le:utf-16le","latin1:iso-8859-1","iso-8859-1:iso-8859-1","windows-1252:iso-8859-1","ascii:us-ascii","utf-16be:utf-16be","gbk:THROW RangeError: The \"gbk\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]","shift_jis:THROW RangeError: The \"shift_jis\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]"]
~ 5 "windows-1252:windows-1252" | the encoding keeps its own name
['utf-16le','latin1','windows-1252','ascii'].map(function(n){return n+':'+X(function(){return new TextDecoder(n).decode(new Uint8Array([97,0,128,0]))})})
=> ["utf-16le:a","latin1:a\u0000\u0000","windows-1252:a\u0000\u0000","ascii:a\u0000\u0000"]
~ 2 "windows-1252:a\u0000€\u0000" | windows-1252 has the euro sign at 0x80; the original decodes it as latin1
]=====])
section("base", [=====[]=====], [=====[
['/a/b.txt','b','/','','a/b/','/a','.x','a.b.c','a.'].map(function(p){return [path.basename(p),path.dirname(p),path.extname(p)]})
=> [["b.txt","/a",".txt"],["b",".",""],["","/",""],["",".",""],["b","a",""],["a","/",""],[".x",".",""],["a.b.c",".",".c"],["a.",".","."]]
[path.basename('/a/b.txt','.txt'),path.basename('b.txt','b.txt'),path.basename('/a/b.txt','xx'),X(function(){return path.basename()}),X(function(){return path.dirname(5)}),X(function(){return path.extname(null)})]
=> ["b","","b.txt","THROW TypeError: The \"path\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"path\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"path\" argument must be of type string. Received null [ERR_INVALID_ARG_TYPE]"]
[path.join('a','..','b'),path.join('/a','b/','/c'),path.join(),path.join('',''),path.join('..','..','x'),X(function(){return path.join('a',5)}),path.join('a//b','.','c'),path.join('/','..')]
=> ["b","/a/b/c",".",".","../../x","THROW TypeError: The \"path\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]","a/b/c","/"]
[path.normalize('/a/./b//c/..'),path.normalize('a/../..'),path.normalize(''),path.normalize('/a/'),X(function(){return path.normalize()})]
=> ["/a/b","..",".","/a/","THROW TypeError: The \"path\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]"]
[path.resolve('/a','b','../c'),path.resolve('/a','/b'),path.resolve('/a/b/'),path.resolve('/','x'),X(function(){return path.resolve(5)})]
=> ["/a/c","/b","/a/b","/x","THROW TypeError: The \"paths[0]\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]"]
[path.relative('/a/b/c','/a/d'),path.relative('/a','/a'),path.relative('/a/b','/a/b/c/d'),path.relative('/','/x'),path.relative('/x','/'),X(function(){return path.relative('/a')})]
=> ["../../d","","c/d","x","..","THROW TypeError: The \"to\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]"]
[path.isAbsolute('/a'),path.isAbsolute('a'),path.isAbsolute(''),path.toNamespacedPath('/a/b'),path.toNamespacedPath(5),X(function(){return path.isAbsolute()})]
=> [true,false,false,"/a/b",5,"THROW TypeError: The \"path\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]"]
[path.parse('/home/u/f.txt'),path.parse('f'),path.parse('/'),path.parse('./a/.b'),path.parse(''),X(function(){return path.parse()})]
=> [{"dir":"/home/u","ext":".txt","root":"/","base":"f.txt","name":"f"},{"dir":"","ext":"","root":"","base":"f","name":"f"},{"dir":"/","ext":"","root":"/","base":"","name":""},{"dir":"./a","ext":"","root":"","base":".b","name":".b"},{"dir":"","ext":"","root":"","base":"","name":""},"THROW TypeError: The \"path\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]"]
[path.format({dir:'/a',base:'b.c'}),path.format({root:'/',name:'n',ext:'.e'}),path.format({dir:'/a',name:'n'}),path.format({}),path.format({root:'/',dir:'/',base:'x'}),X(function(){return path.format()}),X(function(){return path.format('a')})]
=> ["/a/b.c","/n.e","/a/n","","/x","THROW TypeError: The \"pathObject\" argument must be of type object. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"pathObject\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]"]
[__jsc_native_path.join('a','b'),__jsc_native_path.basename('/q/w.e'),__jsc_native_path.format({name:'a'}),__jsc_native_path.parse('/x/y.z').name,__jsc_native_path.relative('/a','/b'),path.sep,path.delimiter,path.posix===path,typeof path.win32]
=> ["a/b","w.e","a","y","../b","/",":",true,"undefined"]
[querystring.parse('a=1&b=2&a=3&c&d='),querystring.parse('a:1;b:2',';',':'),querystring.parse('a=1&b=2&c=3',null,null,{maxKeys:2}),querystring.parse('a+b=%C3%A9&c=%zz'),querystring.parse(''),X(function(){return querystring.parse()}),X(function(){return querystring.parse('a=%41',null,null,{decodeURIComponent:function(s){return s+'!'}})})]
=> [{"a":["1","3"],"b":"2","c":"","d":""},{"a":"1","b":"2"},{"a":"1","b":"2"},{"a b":"é","c":"%zz"},{},{},{"a!":"%41!"}]
[querystring.stringify({a:1,b:[2,3],c:'é &',d:true,e:null,f:undefined,g:{}}),querystring.stringify({a:1,b:2},';',':'),querystring.stringify(),querystring.stringify('x'),querystring.stringify({a:'b c'},null,null,{encodeURIComponent:function(s){return '<'+s+'>'}}),querystring.stringify({a:NaN,b:5n,c:1/0})]
=> ["a=1&b=2&b=3&c=%C3%A9%20%26&d=true&e=&f=&g=","a:1;b:2","","","<a>=<b c>","a=&b=5&c="]
[querystring.encode({a:'1 2'}),querystring.decode('a=1%202'),querystring.escape('a b&é!*()\''),querystring.escape(5),querystring.escape({}),querystring.unescape('a%20b%C3%A9'),querystring.unescape('%zz'),querystring.unescape('a+b')]
=> ["a=1%202",{"a":"1 2"},"a%20b%26%C3%A9!*()'","5","%5Bobject%20Object%5D","a bé","%zz","a+b"]
[querystring.encode===querystring.stringify,querystring.decode===querystring.parse,X(function(){return querystring.escape()}),X(function(){return querystring.unescape()})]
=> [true,true,"undefined","undefined"]
[punycode.encode('mañana'),punycode.decode('maana-pta'),punycode.encode('abc'),punycode.decode('abc-'),punycode.encode(''),punycode.toASCII('mañana.com'),punycode.toASCII('ví-dụ.vn'),punycode.toUnicode('xn--maana-pta.com'),punycode.toASCII('a@mañana.com'),punycode.toUnicode('abc.com'),punycode.ucs2.decode('a😀'),punycode.ucs2.encode([97,0x1f600])]
=> ["maana-pta","mañana","abc-","abc","","xn--maana-pta.com","xn--v-d-rma6749a.vn","mañana.com","a@xn--maana-pta.com","abc.com",[97,128512],"a😀"]
[X(function(){return punycode.decode('é')}),X(function(){return punycode.decode('*99')}),X(function(){return punycode.encode()}),X(function(){return punycode.toASCII()}),X(function(){return punycode.ucs2.decode('\ud83d')}),X(function(){return punycode.ucs2.encode([0x10ffff+1])}),X(function(){return punycode.toASCII('a。b')}),punycode.version]
=> ["THROW RangeError: Invalid input","THROW RangeError: Invalid input","THROW TypeError: Cannot read properties of undefined (reading 'length')","THROW TypeError: Cannot read properties of undefined (reading 'split')",[55357],"THROW RangeError: Invalid code point","a.b","2.1.0"]
[typeof os.hostname(),typeof os.machine(),typeof os.release(),typeof os.version(),os.availableParallelism()>0,os.cpus().length>0,Object.keys(os.cpus()[0]).sort(),Object.keys(os.cpus()[0].times).sort(),typeof os.cpus()[0].model,typeof os.cpus()[0].speed,os.endianness(),typeof os.freemem(),typeof os.totalmem(),os.loadavg().length,os.uptime()>0]
=> ["string","string","string","string",true,true,["model","speed","times"],["idle","irq","nice","sys","user"],"string","number","LE","number","number",3,true]
[os.arch(),os.platform(),os.type(),typeof os.homedir(),typeof os.tmpdir(),Object.keys(os.userInfo()).sort(),typeof os.userInfo().uid,os.getPriority(),os.setPriority(0),os.setPriority(0,0),X(function(){return os.getPriority('a')}),X(function(){return os.setPriority('a','b')})]
=> ["arm64","darwin","Darwin","string","string",["gid","homedir","shell","uid","username"],"number",0,"undef","undef",0,"undef"]
~ 0 "x64" | the PC of the test
~ 1 "linux" | the PC of the test
~ 2 "Linux" | the PC of the test
X(function(){var u=os.userInfo({encoding:'buffer'});return [typeof u.username,typeof u.homedir]})
=> ["string","string"]
[__jsc_native_os.availableParallelism()===os.availableParallelism(),typeof __jsc_native_os.freemem(),typeof __jsc_native_os.hostname(),__jsc_native_os.loadavg().length,typeof __jsc_native_os.machine(),typeof __jsc_native_os.release(),typeof __jsc_native_os.totalmem(),typeof __jsc_native_os.uptime(),typeof __jsc_native_os.version(),__jsc_native_os.cpus().length===os.cpus().length,typeof __jsc_native_os.networkInterfaces(),typeof __jsc_native_os.userInfo()]
=> [true,"number","string",3,"string","string","number","number","string",true,"object","object"]
[process.uptime()>0,typeof process.uptime(),process.hrtime().length,process.hrtime([0,0])[0]>=0,typeof process.cwd(),X(function(){return process.hrtime('a')}),X(function(){return process.chdir('/nope_x')}),X(function(){return process.chdir()})]
=> [true,"number",2,true,"string",[228953,303100291],"THROW Error: process.chdir failed","THROW Error: process.chdir: invalid path"]
~ ? the answer is a clock
new Promise(function(ok){var l=[];process.nextTick(function(a,b){l.push('t'+a+b)},1,2);nextTick(function(){l.push('n')});queueMicrotask(function(){l.push('q')});setImmediate(function(a){l.push('i'+a)},7);setTimeout(function(a){l.push('o'+a);ok(l)},20,8);l.push('s')})
=> ["s","t12","n","q","i7","o8"]
[X(function(){return process.nextTick()}),X(function(){return nextTick(5)}),X(function(){return queueMicrotask()}),X(function(){return setTimeout()}),X(function(){return setImmediate('a')}),X(function(){return setInterval(null,1)})]
=> ["THROW TypeError: The \"callback\" argument must be of type function. Received type unknown [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type number [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type unknown [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type unknown [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type string [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type null [ERR_INVALID_ARG_TYPE]"]
new Promise(function(ok){var l=[],T=require('timers'),a=setTimeout(function(){l.push('never')},5),b=setInterval(function(){l.push('v')},8),c=setImmediate(function(){l.push('never2')}),d=T.setTimeout(function(){l.push('t')},4),e=T.setInterval(function(){l.push('w')},7),f=T.setImmediate(function(){l.push('m')}),g=T.setTimeout(function(){l.push('x')},4),h=T.setInterval(function(){},4),i=T.setImmediate(function(){l.push('y')});var r=[clearTimeout(a),clearImmediate(c),T.clearTimeout(g),T.clearInterval(h),T.clearImmediate(i)];setTimeout(function(){r.push(clearInterval(b),T.clearInterval(e));ok([r,l.indexOf('never'),l.indexOf('never2'),l.indexOf('x'),l.indexOf('y'),l.indexOf('v')>=0,l.indexOf('w')>=0,l.indexOf('t')>=0,l.indexOf('m')>=0])},60)})
=> [["undef","undef","undef","undef","undef","undef","undef"],-1,-1,-1,-1,true,true,true,true]
[X(function(){return clearTimeout()}),X(function(){return clearTimeout('x')}),X(function(){return clearInterval(99999)}),X(function(){return clearImmediate(null)}),X(function(){return clearInterval({})})]
=> ["undef","undef","undef","undef","undef"]
(function(){var t=setTimeout(function(){},50),r=[Object.keys(t).sort(),typeof t._id,t.hasRef(),t.unref()===t,t.hasRef(),t.ref()===t,t.refresh()===t,typeof t.valueOf()];clearTimeout(t);var i=setImmediate(function(){});r.push(typeof i,i&&Object.keys(i).sort());clearImmediate(i);return r})()
=> [["_hasRef","_id","hasRef","ref","refresh","toString","unref","valueOf"],"number",true,true,false,true,true,"number","object",["_hasRef","_id","hasRef","ref","refresh","toString","unref","valueOf"]]
timers.promises.setTimeout(5,'v')
=> "v"
timers.promises.setTimeout(5)
=> "undef"
timers.promises.setImmediate('w')
=> "w"
(async function(){var n=[];for await(var x of timers.promises.setInterval(3,'k')){n.push(x);if(n.length>2)break}return n})()
=> ["k","k","k"]
(async function(){var a=new AbortController(),p=timers.promises.setTimeout(500,'v',{signal:a.signal});setTimeout(function(){a.abort()},5);return p})()
=> REJECT THROW AbortError:  [ABORT_ERR]
~ * REJECT THROW AbortError: The operation was aborted [ABORT_ERR] | the abort error carries a message as in Node.js; the original leaves it empty
(async function(){var a=new AbortController();a.abort('r');return timers.promises.setTimeout(5,'v',{signal:a.signal})})()
=> REJECT THROW AbortError:  [ABORT_ERR]
~ * REJECT THROW AbortError: The operation was aborted [ABORT_ERR] | the abort error carries a message as in Node.js; the original leaves it empty
timers.promises.scheduler.wait(5)
=> "undef"
timers.promises.scheduler.yield()
=> "undef"
X(function(){return timers.promises.setTimeout('a')})
=> "undef"
[timers.promises===require('timers/promises'),timers===require('timers'),X(function(){return Object.keys(timers).sort()})]
=> [true,false,["promises"]]
~ 1 true | one module here, two objects in the original
~ 2 ["clearImmediate","clearInterval","clearTimeout","promises","setImmediate","setInterval","setTimeout"] | the global timers object has all members of the module here
(function(){var t=Date.now(),r=mSleepSync(20);return [r,Date.now()-t>=18]})()
=> ["undef",true]
(async function(){var t=Date.now(),a=await msleep(12),b=await mSleep(12);return [a,b,Date.now()-t>=20]})()
=> ["undef","undef",true]
[X(function(){return mSleepSync()}),X(function(){return mSleepSync('a')}),X(function(){return mSleepSync(-1)})]
=> ["undef","undef","undef"]
[X(function(){return dofile(D+'/nope.js')}),X(function(){return dofile()}),X(function(){return dofile(5)})]
=> ["THROW Error: dofile: Cannot find module '<D>/nope.js'","THROW TypeError: dofile: module ID must be a string","THROW TypeError: dofile: module ID must be a string"]
(function(){fs.writeFileSync(D+'/do.js','globalThis.zq=(globalThis.zq||0)+4; 77');var r=dofile(D+'/do.js');return [r,zq]})()
=> ["undef",4]
(function(){fs.writeFileSync(D+'/bad.js','var a = ;');fs.writeFileSync(D+'/thr.js','throw new TypeError("q")');return [X(function(){return dofile(D+'/bad.js')}),X(function(){return dofile(D+'/thr.js')})]})()
=> ["THROW SyntaxError: Unexpected token ';'","THROW TypeError: q"]
[__jsc_eval_with_source('2+3','a.js'),X(function(){return __jsc_eval_with_source('throw new Error("z")','a.js')}),X(function(){return __jsc_eval_with_source()}),X(function(){return __jsc_eval_with_source('var q1=5;q1','b.js')}),X(function(){return __jsc_eval_with_source('(','c.js')})]
=> [5,"THROW Error: z","undef",5,"THROW SyntaxError: Unexpected end of script"]
[process.uptime()>0,typeof process.uptime(),process.hrtime().length,process.hrtime([0,0])[0]>=0,(function(){var d=process.cwd(),r=process.chdir(d);return [r,process.cwd()===d]})()]
=> [true,"number",2,true,["undef",true]]
X(function(){return _readOnlyError('x')})
=> "THROW TypeError: \"x\" is read-only"
]=====])
section("assert", [=====[]=====], [=====[
[assert(true),assert(1,'m'),assert.ok('a'),assert.strict.ok(1),assert.equal(1,'1'),assert.strict.equal(1,1),assert.notEqual(1,2),assert.strict.notEqual(1,'1'),assert.strictEqual(NaN,NaN),assert.strict.strictEqual('a','a'),assert.notStrictEqual(1,'1'),assert.strict.notStrictEqual(0,-0)]
=> ["undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef"]
[assert.deepEqual({a:1},{a:'1'}),assert.strict.deepEqual([1,{b:2}],[1,{b:2}]),assert.deepStrictEqual(new Map([[1,{a:2}]]),new Map([[1,{a:2}]])),assert.strict.deepStrictEqual(new Set([1]),new Set([1])),assert.notDeepEqual({a:1},{a:2}),assert.strict.notDeepEqual([1],['1']),assert.notDeepStrictEqual([1],['1']),assert.strict.notDeepStrictEqual({},[])]
=> ["undef","undef","undef","undef","undef","undef","undef","undef"]
[assert.throws(function(){throw new TypeError('xy')}),assert.throws(function(){throw new TypeError('xy')},TypeError),assert.throws(function(){throw new TypeError('xy')},/xy/),assert.strict.throws(function(){throw new TypeError('xy')},{message:'xy',name:'TypeError'}),assert.throws(function(){throw new Error('q')},function(e){return e.message==='q'}),assert.doesNotThrow(function(){}),assert.strict.doesNotThrow(function(){return 1})]
=> ["undef","undef","undef","undef","undef","undef","undef"]
[assert.match('abc',/b/),assert.strict.match('abc',/a/),assert.doesNotMatch('abc',/z/),assert.strict.doesNotMatch('abc',/y/),assert.ifError(null),assert.strict.ifError(undefined),require('assert')(5),require('node:assert').ok(1),require('assert/strict')(1)]
=> THROW Error: Cannot find module 'node:assert'
~ * ["undef","undef","undef","undef","undef","undef","undef","undef","undef"] | node:assert and assert/strict exist here as in Node.js; the original has neither
Promise.all([assert.rejects(Promise.reject(new Error('n'))),assert.strict.rejects(async function(){throw new TypeError('t')},TypeError),assert.doesNotReject(Promise.resolve(1)),assert.strict.doesNotReject(async function(){return 2}),assert.rejects(Promise.reject(new Error('n')),/n/),assert.rejects(Promise.reject(new Error('n')),{message:'n'})])
=> ["undef","undef","undef","undef","undef","undef"]
X(function(){return assert(0)})
=> "THROW AssertionError: The expression evaluated to a falsy value:\n\n0 [ERR_ASSERTION]"
X(function(){return assert()})
=> "THROW AssertionError: The expression evaluated to a falsy value:\n\nundefined [ERR_ASSERTION]"
X(function(){return assert(false,'msg')})
=> "THROW AssertionError: msg [ERR_ASSERTION]"
X(function(){return assert(false,new TypeError('mine'))})
=> "THROW TypeError: mine"
X(function(){return assert.ok('')})
=> "THROW AssertionError: The expression evaluated to a falsy value:\n\n'' [ERR_ASSERTION]"
X(function(){return assert.ok()})
=> "THROW AssertionError: The expression evaluated to a falsy value:\n\nundefined [ERR_ASSERTION]"
X(function(){return assert.equal(1,2)})
=> "THROW AssertionError: 1 == 2 [ERR_ASSERTION]"
X(function(){return assert.equal(1,2,'text')})
=> "THROW AssertionError: text [ERR_ASSERTION]"
X(function(){return assert.equal({a:1},{a:1})})
=> "THROW AssertionError: { a: 1 } == { a: 1 } [ERR_ASSERTION]"
X(function(){return assert.equal(1)})
=> "THROW AssertionError: 1 == undefined [ERR_ASSERTION]"
X(function(){return assert.strict.equal('a','b')})
=> "THROW AssertionError: Expected inputs to be strictly equal:\n\n'a' !== 'b' [ERR_ASSERTION]"
X(function(){return assert.notEqual(1,'1')})
=> "THROW AssertionError: 1 != '1' [ERR_ASSERTION]"
X(function(){return assert.strict.notEqual(2,2)})
=> "THROW AssertionError: Expected inputs to be strictly unequal:\n\n2 [ERR_ASSERTION]"
X(function(){return assert.strictEqual(1,'1')})
=> "THROW AssertionError: Expected inputs to be strictly equal:\n\n1 !== '1' [ERR_ASSERTION]"
X(function(){return assert.strictEqual({},{})})
=> "THROW AssertionError: Expected inputs to be strictly equal:\n\n{} !== {} [ERR_ASSERTION]"
X(function(){return assert.strictEqual('a\nb','a\nc')})
=> "THROW AssertionError: Expected inputs to be strictly equal:\n\n'a\nb' !== 'a\nc' [ERR_ASSERTION]"
X(function(){return assert.notStrictEqual(5,5)})
=> "THROW AssertionError: Expected inputs to be strictly unequal:\n\n5 [ERR_ASSERTION]"
X(function(){return assert.deepEqual({a:1,b:[1]},{a:1,b:[2]})})
=> "THROW AssertionError: Expected inputs to be loosely deep-equal:\n\n{ a: 1, b: [ 1 ] }\n\nshould equal\n\n{ a: 1, b: [ 2 ] } [ERR_ASSERTION]"
X(function(){return assert.strict.deepEqual([1],['1'])})
=> "THROW AssertionError: Expected inputs to be strictly deep-equal:\n\n[ 1 ]\n\nshould deep equal\n\n[ '1' ] [ERR_ASSERTION]"
X(function(){return assert.deepStrictEqual([1,2,3],[1,2])})
=> "THROW AssertionError: Expected inputs to be strictly deep-equal:\n\n[ 1, 2, 3 ]\n\nshould deep equal\n\n[ 1, 2 ] [ERR_ASSERTION]"
X(function(){return assert.notDeepEqual([1],['1'])})
=> "THROW AssertionError: Expected actual to not be loosely deep-equal to expected:\n\n[ 1 ] [ERR_ASSERTION]"
X(function(){return assert.notDeepStrictEqual({a:1},{a:1})})
=> "THROW AssertionError: Expected actual to not be strictly deep-equal to expected:\n\n{ a: 1 } [ERR_ASSERTION]"
X(function(){return assert.throws(function(){})})
=> "THROW AssertionError: Missing expected exception [ERR_ASSERTION]"
X(function(){return assert.throws(function(){},'text')})
=> "THROW AssertionError: text [ERR_ASSERTION]"
X(function(){return assert.throws(function(){},TypeError,'text')})
=> "THROW AssertionError: text [ERR_ASSERTION]"
X(function(){return assert.throws(function(){throw new Error('q')},TypeError)})
=> "THROW AssertionError: Thrown error did not match expected [ERR_ASSERTION]"
X(function(){return assert.throws(function(){throw new Error('q')},/zz/)})
=> "THROW AssertionError: Thrown error did not match expected [ERR_ASSERTION]"
X(function(){return assert.throws(function(){throw new Error('q')},{message:'z'})})
=> "THROW AssertionError: Thrown error did not match expected [ERR_ASSERTION]"
X(function(){return assert.throws(function(){throw new Error('q')},function(){return false})})
=> "THROW AssertionError: Thrown error did not match expected [ERR_ASSERTION]"
X(function(){return assert.throws(5)})
=> "THROW TypeError: The \"fn\" argument must be of type function. Received type number (5) [ERR_INVALID_ARG_TYPE]"
X(function(){return assert.throws()})
=> "THROW TypeError: The \"fn\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]"
X(function(){return assert.doesNotThrow(function(){throw new Error('q')})})
=> "THROW AssertionError: Got unwanted exception [ERR_ASSERTION]"
X(function(){return assert.doesNotThrow(function(){throw new Error('q')},'text')})
=> "THROW AssertionError: text [ERR_ASSERTION]"
X(function(){return assert.doesNotThrow(5)})
=> "THROW TypeError: The \"fn\" argument must be of type function. Received type number (5) [ERR_INVALID_ARG_TYPE]"
X(function(){return assert.fail()})
=> "THROW AssertionError: Failed [ERR_ASSERTION]"
X(function(){return assert.fail('boo')})
=> "THROW AssertionError: boo [ERR_ASSERTION]"
X(function(){return assert.strict.fail(new RangeError('r'))})
=> "THROW RangeError: r"
X(function(){return assert.fail(1,2)})
=> "THROW AssertionError: 1 [ERR_ASSERTION]"
X(function(){return assert.fail(1,2,undefined,'>')})
=> "THROW AssertionError: 1 [ERR_ASSERTION]"
X(function(){return assert.ifError(new Error('e'))})
=> "THROW AssertionError: ifError got unwanted exception: e [ERR_ASSERTION]"
X(function(){return assert.ifError('text')})
=> "THROW AssertionError: ifError got unwanted exception: 'text' [ERR_ASSERTION]"
X(function(){return assert.ifError(0)})
=> "THROW AssertionError: ifError got unwanted exception: 0 [ERR_ASSERTION]"
X(function(){return assert.match('abc',/z/)})
=> "THROW AssertionError: The input did not match the regular expression /z/ [ERR_ASSERTION]"
X(function(){return assert.match('abc',/z/,'text')})
=> "THROW AssertionError: text [ERR_ASSERTION]"
X(function(){return assert.match(5,/z/)})
=> "THROW TypeError: The \"string\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]"
X(function(){return assert.match('a','a')})
=> "THROW TypeError: The \"regexp\" argument must be of type RegExp. Received type string ('a') [ERR_INVALID_ARG_TYPE]"
X(function(){return assert.doesNotMatch('abc',/b/)})
=> "THROW AssertionError: The input was expected to not match the regular expression /b/ [ERR_ASSERTION]"
X(function(){return assert.doesNotMatch(5,/5/)})
=> "THROW TypeError: The \"string\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]"
assert.rejects(Promise.resolve(1))
=> REJECT THROW AssertionError: Missing expected rejection [ERR_ASSERTION]
assert.rejects(function(){return 5})
=> REJECT THROW TypeError: asyncFn must return a Promise [ERR_INVALID_RETURN_VALUE]
assert.rejects(5)
=> REJECT THROW TypeError: The "asyncFn" argument must be of type function or Promise. Received type number (5) [ERR_INVALID_ARG_TYPE]
assert.rejects(Promise.reject(new Error('n')),TypeError)
=> REJECT THROW AssertionError: Rejected error did not match expected [ERR_ASSERTION]
assert.rejects(Promise.reject(new Error('n')),/zz/)
=> REJECT THROW AssertionError: Rejected error did not match expected [ERR_ASSERTION]
assert.rejects(async function(){},'text')
=> REJECT THROW AssertionError: text [ERR_ASSERTION]
assert.doesNotReject(Promise.reject(new Error('n')))
=> REJECT THROW AssertionError: Got unwanted rejection [ERR_ASSERTION]
assert.doesNotReject(Promise.reject(new Error('n')),'text')
=> REJECT THROW AssertionError: text [ERR_ASSERTION]
assert.doesNotReject(5)
=> REJECT THROW TypeError: The "asyncFn" argument must be of type function or Promise. Received type number (5) [ERR_INVALID_ARG_TYPE]
(function(){try{assert.strictEqual(1,2)}catch(e){return [e.name,e.code,e.actual,e.expected,e.operator,e.generatedMessage,Object.keys(e).sort(),e instanceof assert.AssertionError,e.toJSON(),e.toString()]}})()
=> ["AssertionError","ERR_ASSERTION",1,2,"===",true,["actual","code","expected","generatedMessage","message","name","operator"],true,{"name":"AssertionError","code":"ERR_ASSERTION","actual":1,"expected":2,"operator":"===","message":"Expected inputs to be strictly equal:\n\n1 !== 2","generatedMessage":true,"stack":"undef"},"AssertionError [ERR_ASSERTION]: Expected inputs to be strictly equal:\n\n1 !== 2"]
(function(){try{assert.deepEqual([1],[2],'mm')}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage,e.message]}})()
=> [[1],[2],"deepEqual",false,"mm"]
(function(){try{assert.throws(function(){})}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["undef","undef","throws",false]
(function(){try{assert.fail('x')}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["undef","undef","fail",false]
(function(){try{assert.match('a',/b/)}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["a","/b/","match",false]
(function(){try{assert.ifError(new Error('e'))}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["THROW Error: e",null,"ifError",false]
(function(){try{assert(0)}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> [0,true,"ok",true]
(function(){var e=new assert.AssertionError({message:'m',actual:1,expected:2,operator:'op'}),f=new assert.strict.AssertionError({actual:1,expected:2,operator:'strictEqual'});return [e.message,e.actual,e.expected,e.operator,e.generatedMessage,e.toJSON(),String(e.toString()),f.message,f.name]})()
=> ["m",1,2,"op",false,{"name":"AssertionError","code":"ERR_ASSERTION","actual":1,"expected":2,"operator":"op","message":"m","generatedMessage":false,"stack":"undef"},"AssertionError [ERR_ASSERTION]: m","1 strictEqual 2","AssertionError"]
X(function(){return assert.AssertionError({message:'m'})})
=> "THROW TypeError: Attempted to assign to readonly property."
~ * "THROW TypeError: Class constructor AssertionError cannot be invoked without 'new'" | both refuse a call without new, with the text of the engine
[assert.strict===require('assert/strict'),assert.strict.deepEqual===assert.deepStrictEqual,assert.strict.equal===assert.strictEqual,assert===require('assert'),assert.strict===assert.strict.strict]
=> THROW Error: Cannot find module 'assert/strict'
~ * [true,true,true,true,true] | node:assert and assert/strict exist here as in Node.js; the original has neither
[require('assert')(5),assert.strict(1),assert.ifError(undefined),X(function(){return require('assert')(0,'m')})]
=> ["undef","undef","undef","THROW AssertionError: m [ERR_ASSERTION]"]
(function(){try{assert.fail('a')}catch(e){return [e.toString(),assert.AssertionError.prototype.toString.call(e)]}})()
=> ["AssertionError [ERR_ASSERTION]: a","AssertionError [ERR_ASSERTION]: a"]
]=====])
section("events", [=====[]=====], [=====[
(function(){var e=new EventEmitter(),l=[];e.on('a',function(x){l.push('1'+x)});e.once('a',function(x){l.push('2'+x)});e.prependListener('a',function(){l.push('0')});return [e.emit('a','p'),e.emit('a','q'),e.emit('z'),l,e.listenerCount('a'),e.eventNames(),e.getMaxListeners(),e.setMaxListeners(3)===e,e.getMaxListeners()]})()
=> [true,true,false,["0","1p","2p","0","1q"],2,["a"],10,true,3]
[events.listenerCount(new EventEmitter().on('a',function(){}),'a'),events.getMaxListeners(new EventEmitter()),events.getEventListeners(new EventEmitter().on('a',isNaN),'a').length,events.getEventListeners(new EventEmitter(),'q')]
=> [1,10,1,[]]
(function(){var e=new EventEmitter(),f=new EventEmitter();events.setMaxListeners(4,e,f);return [e.getMaxListeners(),f.getMaxListeners(),events.defaultMaxListeners]})()
=> [4,4,4]
~ 2 10 | the default stays when emitters are named, as in Node.js; the original changes it for every emitter
(async function(){var e=new EventEmitter();setTimeout(function(){e.emit('x',1,2)},3);return events.once(e,'x')})()
=> [1,2]
(async function(){var e=new EventEmitter();setTimeout(function(){e.emit('error',new Error('bang'))},3);return events.once(e,'x')})()
=> REJECT THROW Error: bang
(async function(){var e=new EventEmitter();setTimeout(function(){e.emit('error',new Error('bang'))},3);return events.once(e,'error')})()
=> ["THROW Error: bang"]
(async function(){var e=new EventEmitter(),a=new AbortController();setTimeout(function(){a.abort()},3);return events.once(e,'x',{signal:a.signal})})()
=> REJECT THROW AbortError: This operation was aborted [20]
~ * REJECT THROW AbortError: The operation was aborted [ABORT_ERR] | Node's text and code instead of the DOM one
(function(){var S=require('stream').Stream,e=new S();e.on('a',isNaN);e.on('a',isNaN);return [S.listenerCount(e,'a'),S.getEventListeners(e,'a').length,S.setMaxListeners(5,e),e.getMaxListeners(),S.once===events.once]})()
=> [2,2,"undef",5,true]
(async function(){var S=require('stream').Stream,e=new S();setTimeout(function(){e.emit('x','v')},3);return S.once(e,'x')})()
=> ["v"]
(function(){var e=new events.EventEmitter(),l=[],f=function(){l.push(1)};e.on('a',f);e.on('a',f);e.off('a',f);e.emit('a');e.removeAllListeners('a');e.emit('a');return [l,e.listeners('a'),e.rawListeners('a'),events.EventEmitter===EventEmitter,events===EventEmitter,events.EventEmitter===events]})()
=> [[1],[],[],true,false,false]
(function(){var e=new EventEmitter(),l=[];e.on('newListener',function(n){l.push('n'+n)});e.on('removeListener',function(n){l.push('r'+n)});function f(){}e.on('q',f);e.removeListener('q',f);return l})()
=> ["nremoveListener","nq","rq"]
[X(function(){return new EventEmitter().on('a')}),X(function(){return new EventEmitter().on('a',5)}),X(function(){return new EventEmitter().once('a',null)}),X(function(){return new EventEmitter().emit('error',new TypeError('t'))}),X(function(){return new EventEmitter().emit('error')}),X(function(){return new EventEmitter().emit('error',{a:1})}),X(function(){return new EventEmitter().setMaxListeners('a')})]
=> ["THROW TypeError: The \"listener\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"listener\" argument must be of type function. Received type number (5) [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"listener\" argument must be of type function. Received null [ERR_INVALID_ARG_TYPE]","THROW TypeError: t","THROW Error: Unhandled error.","THROW Error: Unhandled error. ([object Object])","THROW RangeError: The value of \"n\" is out of range. It must be a non-negative number. Received 'a' [ERR_OUT_OF_RANGE]"]
[X(function(){return events.listenerCount()}),X(function(){return events.listenerCount({},'a')}),X(function(){return events.getEventListeners({},'a')}),X(function(){return events.getMaxListeners({})}),X(function(){return events.setMaxListeners(-1)}),X(function(){return events.setMaxListeners(1,{})}),X(function(){return events.setMaxListeners()})]
=> ["THROW TypeError: undefined is not an object (evaluating 'emitter.listenerCount')","THROW TypeError: undefined is not an object (evaluating 'events[type]')",[],5,"THROW RangeError: The value of \"n\" is out of range. It must be a non-negative number. Received -1 [ERR_OUT_OF_RANGE]","undef","THROW RangeError: The value of \"n\" is out of range. It must be a non-negative number. Received undefined [ERR_OUT_OF_RANGE]"]
~ 1 0 | the original stops at a member it lacks; ours answers as Node.js or the web standard does
~ 3 10 | follows from the default the original changed before
events.once({},'a')
=> REJECT THROW TypeError: emitter.once is not a function. (In 'emitter.once(name,resolver)', 'emitter.once' is undefined)
~ * REJECT THROW TypeError: emitter.once is not a function. (In 'emitter.once(name, onEvent)', 'emitter.once' is undefined) | the original stops at a member it lacks; ours answers as Node.js or the web standard does
X(function(){return EventEmitter()})
=> "THROW TypeError: undefined is not an object (evaluating 'this._events={}')"
~ * "undef" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
X(function(){var o={};EventEmitter.call(o);return Object.keys(o).sort()})
=> ["_captureRejections","_events","_eventsCount","_maxListeners"]
(function(){class A extends EventEmitter{};var a=new A();return [a instanceof EventEmitter,a.on('x',function(){return 1}).emit('x'),Object.keys(a)]})()
=> [true,true,["_events","_eventsCount","_maxListeners","_captureRejections"]]
(function(){var c=new AbortController(),n=0,s=c.signal,f=function(e){n++;n+=e.type==='abort'?10:0};var r=[s.addEventListener('abort',f),s.addEventListener('abort',f),s.dispatchEvent({type:'abort'}),n,s.removeEventListener('abort',f),s.dispatchEvent({type:'abort'}),n,s.aborted];return r})()
=> ["undef","undef",true,11,"undef",true,11,false]
(function(){var c=new AbortController(),l=[];c.signal.addEventListener('abort',function(e){l.push(e.type,e.target===c.signal,Object.keys(e).sort(),this===c.signal)},{once:true});var r=[c.abort(),c.abort('again'),l,c.signal.aborted,c.signal.reason];return r})()
=> ["undef","undef",["abort",true,["target","type"],true],true,"THROW AbortError: This operation was aborted [20]"]
~ 2 ["abort",true,["currentTarget","defaultPrevented","preventDefault","stopPropagation","target","timeStamp","type"],true] | the event has the members of a DOM event here
(function(){var c=new AbortController();var a=X(function(){return c.signal.throwIfAborted()});c.abort(new RangeError('mine'));return [a,X(function(){return c.signal.throwIfAborted()}),c.signal.reason]})()
=> ["undef","THROW RangeError: mine","THROW RangeError: mine"]
(function(){var c=new AbortController();c.abort('str');try{c.signal.throwIfAborted()}catch(e){return [e]}})()
=> ["str"]
[AbortSignal.abort().aborted,AbortSignal.abort().reason,AbortSignal.abort('r').reason,AbortSignal.abort(undefined).reason,AbortSignal.any([AbortSignal.abort('q')]).reason]
=> [true,"THROW AbortError: This operation was aborted [20]","r","THROW AbortError: This operation was aborted [20]","q"]
(async function(){var s=AbortSignal.timeout(10);await new Promise(function(ok){s.addEventListener('abort',ok)});return [s.aborted,s.reason,s.reason.name,s.reason.code]})()
=> [true,"THROW TimeoutError: The operation was aborted due to timeout [23]","TimeoutError",23]
[X(function(){return new AbortSignal()}),X(function(){return AbortController()}),X(function(){return new AbortController().signal.dispatchEvent()}),X(function(){return new AbortController().signal.dispatchEvent({type:'q'})}),X(function(){return new AbortController().signal.addEventListener('abort')}),X(function(){return new AbortController().signal.addEventListener('abort',null)}),X(function(){return new AbortController().signal.removeEventListener('abort',isNaN)})]
=> ["THROW TypeError: Illegal constructor [ERR_ILLEGAL_CONSTRUCTOR]","THROW TypeError: undefined is not an object (evaluating 'this._signal=null')",false,false,"undef","undef","undef"]
~ 1 "THROW TypeError: Class constructor AbortController cannot be invoked without 'new'" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(function(){var n=0;var c=new AbortController();c.signal.addEventListener('abort',{handleEvent:function(e){n++}});c.abort();return n})()
=> 1
(function(){var e=new DOMException('m','AbortError'),f=new DOMException(),g=new DOMException('x','NopeError'),h=new DOMException('x','TimeoutError');return [e.name,e.message,e.code,f.name,f.message,f.code,g.name,g.code,h.code,e instanceof Error,String(e.stack!==undefined),DOMException.ABORT_ERR,X(function(){return DOMException('a')})]})()
=> ["AbortError","m",20,"Error","",0,"NopeError",0,23,true,"true","undef","THROW TypeError: undefined is not an object (evaluating 'this.message=message==null?'':String(message)')"]
~ 11 20 | the original has no such property; ours has the one of Node.js or the web standard
~ 12 "THROW TypeError: Class constructor DOMException cannot be invoked without 'new'" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
[X(function(){return AbortError('a')}),new AbortError('b').code,new AbortError(5).message,new AbortError('q',{cause:3}).cause]
=> ["THROW TypeError: undefined is not an object (evaluating 'this.name='AbortError'')","ABORT_ERR","","undef"]
~ 0 "THROW AbortError: a [ABORT_ERR]" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
~ 2 "5" | the message given is kept
~ 3 3 | the original has no such property; ours has the one of Node.js or the web standard
(function(){var Q=require('stream').Stream,e=new EventEmitter();e.on('a',function(){});return [Q.listenerCount(e,'a'),Q.getEventListeners(e,'a').length,Q.setMaxListeners(3,e),e.getMaxListeners()]})()
=> [1,1,"undef",3]
(async function(){var Q=require('stream').Stream,e=new EventEmitter();setTimeout(function(){e.emit('a',7)},2);return Q.once(e,'a')})()
=> [7]
]=====])
section("url", [=====[]=====], [=====[
(function(){var u=new URL('http://us:pw@ho.st:81/p/a?q=1&r=2#h');return [u.href,u.origin,u.protocol,u.username,u.password,u.host,u.hostname,u.port,u.pathname,u.search,u.hash,u.toString(),u.toJSON(),u.searchParams.get('r')]})()
=> ["http://us:pw@ho.st:81/p/a?q=1&r=2#h","http://ho.st:81","http:","us","pw","ho.st:81","ho.st","81","/p/a","?q=1&r=2","#h","http://us:pw@ho.st:81/p/a?q=1&r=2#h","http://us:pw@ho.st:81/p/a?q=1&r=2#h","2"]
(function(){var u=new URL('/x?y','http://a.b/c/d');u.pathname='/n w';u.search='k=v';u.hash='z';u.port='99';u.host='q.r:7';u.protocol='https';return [u.href,u.toString()]})()
=> ["https://q.r:7/n w?k=v#z","https://q.r:7/n w?k=v#z"]
(function(){var u=new URL('http://a/?a=1');u.searchParams.append('b','2 3');u.searchParams.delete('a');u.searchParams.set('c','é');return [u.href,u.search]})()
=> ["http://a/?b=2+3&c=%C3%A9","?b=2+3&c=%C3%A9"]
[URL.canParse('http://a'),URL.canParse('nope'),URL.canParse('/a','http://b'),URL.canParse('/a','c'),X(function(){return URL.canParse()}),X(function(){return URL.parse('http://a/b').href}),X(function(){return URL.parse('nope')}),X(function(){return URL.parse('x','http://a/b/c').href})]
=> [true,false,true,false,false,"http://a/b",null,"http://a/b/x"]
[X(function(){return new URL()}),X(function(){return new URL('x')}),X(function(){return URL('http://a')}),X(function(){return new URL('http://a/b','junk').href}),X(function(){return new url.URL('http://a').href})]
=> ["THROW TypeError: Failed to construct 'URL': 1 argument required, but only 0 present.","THROW TypeError: Invalid URL: x","THROW TypeError: undefined is not an object (evaluating 'this._protocol=parsed.protocol')","THROW TypeError: Invalid base URL","http://a/"]
(function(){var s=URL.createObjectURL(new Blob(['abc'],{type:'a/b'}));return [typeof s,s.slice(0,5),URL.revokeObjectURL(s),X(function(){return URL.createObjectURL('x')}),X(function(){return URL.createObjectURL()}),X(function(){return URL.revokeObjectURL()}),X(function(){return URL.revokeObjectURL('blob:nope')})]})()
=> THROW Error: URL.createObjectURL is not supported
(function(){var u=new URL('http://a/?x=1');var r=[X(function(){return u._updateSearchFromParams()}),u.href];u.searchParams.append('y','2');r.push(X(function(){return u._updateSearchFromParams()}),u.href);return r})()
=> ["undef","http://a/","undef","http://a/"]
(function(){var p=new URLSearchParams('?a=1&b=2&a=3&c');return [p.get('a'),p.getAll('a'),p.get('zz'),p.has('b'),p.has('q'),p.toString(),p.size,p.append('d','4'),p.set('a','9'),p.toString(),p.delete('b'),p.toString(),Array.from(p.keys()),Array.from(p.values()),Array.from(p.entries()),Array.from(p),p.sort(),p.toString()]})()
=> ["1",["1","3"],null,true,false,"a=1&b=2&a=3&c=",4,"undef","undef","a=9&b=2&c=&d=4","undef","a=9&c=&d=4",["a","c","d"],["9","","4"],[["a","9"],["c",""],["d","4"]],[["a","9"],["c",""],["d","4"]],"undef","a=9&c=&d=4"]
(function(){var p=new URLSearchParams({x:1,y:'z w'}),l=[];p.forEach(function(v,k,o){l.push(v,k,o===p)});return [l,new URLSearchParams([['a','b'],['c','d']]).toString(),new URLSearchParams(p).toString(),new URLSearchParams().toString(),new URLSearchParams('a=%C3%A9+b&%zz=1').toString(),new URLSearchParams(new Map([['m','n']])).toString(),X(function(){return new URLSearchParams([['a']]).toString()}),X(function(){return new URLSearchParams(5).toString()}),new URLSearchParams(null).toString()]})()
=> [["1","x",true,"z w","y",true],"a=b&c=d","x=1&y=z+w","","a=%C3%A9+b&%25zz=1","m=n","THROW TypeError: Each query pair must be an iterable [name, value] tuple","",""]
(function(){var p=new URLSearchParams('a=1');return [X(function(){return p._parseString('b=2&c=3')}),p.toString(),X(function(){return p._resetFromString('d=4')}),p.toString(),X(function(){return p._syncToURL()}),p.toString()]})()
=> ["undef","a=1&b=2&c=3","undef","d=4","undef","d=4"]
[X(function(){return new URLSearchParams('a=1').get()}),X(function(){return new URLSearchParams('a=1').append('x')}),X(function(){return new URLSearchParams('a=1').forEach()}),X(function(){return new URLSearchParams('a=1').getAll()}),X(function(){return new URLSearchParams('a=1').has()}),X(function(){return new URLSearchParams('a=1').delete()}),X(function(){return URLSearchParams('a')}),X(function(){return new URLSearchParams({a:[1,2],b:null}).toString()}),new URLSearchParams("a='()!*~-._ @").toString(),new url.URLSearchParams('q=1').get('q')]
=> [null,"undef","THROW TypeError: undefined is not an object (evaluating 'callback.call')",[],false,"undef","THROW TypeError: undefined is not an object (evaluating 'this._entries=[]')","a=1%2C2&b=null","a=%27%28%29%21%2A~-._+%40","1"]
[url.parse('http://us:pw@ho.st:81/p/a?q=1#h'),url.parse('/a?b=c',true).query,url.parse('//h/p',false,true).host,url.parse('//h/p').pathname]
=> [{"protocol":"http:","slashes":true,"auth":"us:pw","host":"ho.st:81","port":"81","hostname":"ho.st","hash":"#h","search":"?q=1","query":"q=1","pathname":"/p/a","path":"/p/a?q=1","href":"http://us:pw@ho.st:81/p/a?q=1#h"},{"b":"c"},"h","/p"]
[url.parse('mailto:a@b'),url.parse(''),url.parse('a b'),url.parse('HTTP://A.B/C'),url.parse('javascript:x')]
=> [{"protocol":"mailto:","slashes":null,"auth":"a","host":"b","port":null,"hostname":"b","hash":null,"search":null,"query":null,"pathname":"","path":"","href":"mailto:a@b"},{"protocol":null,"slashes":null,"auth":null,"host":null,"port":null,"hostname":null,"hash":null,"search":null,"query":null,"pathname":null,"path":null,"href":""},{"protocol":null,"slashes":null,"auth":null,"host":null,"port":null,"hostname":null,"hash":null,"search":null,"query":null,"pathname":"a b","path":"a b","href":"a b"},{"protocol":"http:","slashes":true,"auth":null,"host":"a.b","port":null,"hostname":"a.b","hash":null,"search":null,"query":null,"pathname":"/C","path":"/C","href":"http://a.b/C"},{"protocol":"javascript:","slashes":null,"auth":null,"host":null,"port":null,"hostname":null,"hash":null,"search":null,"query":null,"pathname":"x","path":"x","href":"javascript:x"}]
[X(function(){return url.parse()}),url.parse('http://a/b').format(),url.parse('http://a/b').resolve('c'),url.parse('http://a/b').resolveObject('d').href,Object.keys(url.parse('x')).sort()]
=> ["THROW TypeError: Parameter \"url\" must be a string, not undefined","http://a/b","http://a/c","http://a/d",["auth","hash","host","hostname","href","path","pathname","port","protocol","query","search","slashes"]]
[url.format({protocol:'http',host:'a.b',pathname:'/c',search:'?d',hash:'#e'}),url.format('http://a/b c'),url.format(new URL('http://u:p@a/b?c#d')),url.format(new URL('http://u:p@a/b?c#d'),{auth:false,fragment:false,search:false}),url.format({hostname:'h',port:8}),url.format({pathname:'x',query:{a:1}}),url.format({slashes:true,host:'q'}),X(function(){return url.format()})]
=> ["http://a.b/c?d#e","http://a/b c","http://u:p@a/b?c#d","http://u:p@a/b?c#d","//h:8","x?a=1","//q",""]
[url.resolve('/one/two/three','four'),url.resolve('http://e.com/','/one'),url.resolve('http://e.com/one','/two'),url.resolve('http://a/b','http://c/d'),url.resolve('http://a/b/c','../d'),url.resolve('http://a/b','?q'),url.resolve('http://a/b','#q'),url.resolve('http://a/b',''),url.resolve('a','b'),X(function(){return url.resolve('a')})]
=> ["/one/two/four","http://e.com/one","http://e.com/two","http://c/d","http://a/d","http://a/b?q","http://a/b#q","http://a/b","/b","THROW TypeError: undefined is not an object (evaluating 'relative.protocol')"]
~ 9 "a" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
[url.resolveObject('http://a/b','c').href,X(function(){return url.resolveObject('http://a/b','//x/y').host}),X(function(){return url.resolveObject('/a','b')})]
=> ["http://a/c","x",{"protocol":null,"slashes":null,"auth":null,"host":null,"port":null,"hostname":null,"hash":null,"search":null,"query":null,"pathname":"/b","path":"/b","href":"/b"}]
[url.domainToASCII('mañana.com'),url.domainToUnicode('xn--maana-pta.com'),url.domainToASCII('xn--iñvalid.com'),url.domainToASCII(''),X(function(){return url.domainToASCII()}),url.domainToUnicode('abc')]
=> ["xn--maana-pta.com","mañana.com","","","THROW TypeError: The \"domain\" argument must be specified [ERR_MISSING_ARGS]","abc"]
[url.fileURLToPath('file:///a/b%20c'),url.fileURLToPath(new URL('file:///d')),X(function(){return url.fileURLToPath('http://a')}),X(function(){return url.fileURLToPath('/a')}),X(function(){return url.fileURLToPath('file://h/a')}),X(function(){return url.fileURLToPath('file:///a%2Fb')}),X(function(){return url.fileURLToPath(5)}),X(function(){return url.fileURLToPathBuffer('file:///a%20b')}),X(function(){return url.fileURLToPathBuffer('http://q')})]
=> ["/a/b c","/d","THROW TypeError: The URL must be of scheme file","THROW TypeError: Invalid URL: /a","THROW TypeError: File URL host must be \"localhost\" or empty on this platform","/a/b","THROW TypeError: The URL must be of scheme file","Buffer(4):2f612062","THROW TypeError: The URL must be of scheme file"]
[url.pathToFileURL('/a b/c#d?e%').href,url.pathToFileURL('/é').href,url.pathToFileURL('/a/').href,X(function(){return url.pathToFileURL(5)}),X(function(){return url.pathToFileURL()}),url.pathToFileURL('/x') instanceof URL]
=> ["file:///a%20b/c%23d%3Fe%25","file:///%C3%A9","file:///a/",["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/5","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/5","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/5","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":"..."}]}]}]}]}],["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":"..."}]}]}]}]}],true]
[url.urlToHttpOptions(new URL('http://us:p%20w@ho.st:81/p?q=1#h')),url.urlToHttpOptions(new URL('https://a/')),X(function(){return url.urlToHttpOptions('x')}),X(function(){return url.urlToHttpOptions()})]
=> [{"protocol":"http:","hostname":"ho.st","hash":"#h","search":"?q=1","pathname":"/p","path":"/p?q=1","href":"http://us:p%20w@ho.st:81/p?q=1#h","auth":"us:p w","port":81},{"protocol":"https:","hostname":"a","hash":"","search":"","pathname":"/","path":"/","href":"https://a/"},"THROW TypeError: Invalid URL: x","THROW TypeError: undefined is not an object (evaluating 'url.protocol')"]
(function(){var U=new url.Url();return [Object.keys(U).sort(),(U.parse('http://a:5/b?c'),U.href),U.format(),U.resolve('z'),U.resolveObject('y').pathname,X(function(){return url.Url()})]})()
=> [["auth","hash","host","hostname","href","path","pathname","port","protocol","query","search","slashes"],"http://a:5/b?c","http://a:5/b?c","http://a:5/z","/y","undef"]
(function(){var U=new url.Url();U.protocol='http';U.host='q';U.pathname='/w';return U.format()})()
=> "http://q/w"
]=====])
print(('refjs: %d equal, %d different on purpose, %d not compared'):format(count.equal, count.purpose, count.open))
if #bad > 0 then error(#bad .. ' answers changed\n' .. table.concat(bad, '\n'), 0) end
