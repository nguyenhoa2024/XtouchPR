-- JavaScript functions of the jscore runtime with real arguments: what XXTouch 1.3.8-20261225111225 answered, one eval a line in one context per section (28 Dec 2026).
-- Lines: `JavaScript expression`, then `=> the original's answer` as JSON text (undef, NaN, 5n and bytes written out by $N below), then for each place where we answer something else ON PURPOSE
-- `~ index our answer | reason` (index into the array of the answer, * for the whole). `=> ?` was not answered or not asked, `~ ?` cannot be replayed on the PC: both with the reason, neither is counted as compared.
-- Not to be run on the original as a whole: it was asked there in small batches.
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local DIR = rawget(_G, 'REFJS_D') or 'cb_refjs_d'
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
  local c, asked, want, over = js.context(), nil, nil, {}
  local function ev(s) local v, e = c:eval(s) if not v then bad[#bad + 1] = name .. ': ' .. tostring(e) .. '\n   ' .. s:sub(1, 200) end return v end
  ev((PRE:gsub('__DIR__', function() return quote(DIR) end)) .. '\n;D=require("path").resolve(D);require("fs").rmSync(D,{recursive:true,force:true});require("fs").mkdirSync(D,{recursive:true});0')
  ev(setup .. '\n0')
  local function finish()
    if not asked then return end
    ev('Q(function(){return (' .. asked .. '\n)});0')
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
    elseif l:sub(1, 2) == '~ ' then local i, t = l:match('^~ (%S+) (.*) | ') over[i] = t
    else finish() asked = l end
  end
  finish() ev('require("fs").rmSync(D,{recursive:true,force:true});0')
end

section("util", [=====[]=====], [=====[)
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
~ 0 "THROW Error: Promise was rejected with a falsy value [ERR_FALSY_VALUE_REJECTION]" | OPEN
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
~ 2 false | OPEN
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
~ * "{ a: { b: 1 } }" | OPEN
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
~ 6 true | OPEN
[util.types.isBigInt64Array(new BigInt64Array(1)),util.types.isBigUint64Array(new BigUint64Array(1)),util.types.isFloat32Array(new Float32Array(1)),util.types.isFloat64Array(new Float64Array(1)),util.types.isInt16Array(new Int16Array(1)),util.types.isInt32Array(new Int32Array(1)),util.types.isInt8Array(new Int8Array(1)),util.types.isUint16Array(new Uint16Array(1)),util.types.isUint32Array(new Uint32Array(1)),util.types.isUint8Array(new Uint8Array(1)),util.types.isUint8ClampedArray(new Uint8ClampedArray(1)),util.types.isTypedArray(new Int8Array(1)),util.types.isDataView(new DataView(new ArrayBuffer(1)))]
=> [true,true,true,true,true,true,true,true,true,true,true,true,true]
[util.types.isBigInt64Array([]),util.types.isBigUint64Array(1),util.types.isFloat32Array(),util.types.isFloat64Array(null),util.types.isInt16Array({}),util.types.isInt32Array('a'),util.types.isInt8Array(new Uint8Array(1)),util.types.isUint16Array(0),util.types.isUint32Array(0),util.types.isUint8Array(Buffer.from('a')),util.types.isUint8ClampedArray(new Uint8Array(1)),util.types.isTypedArray(new DataView(new ArrayBuffer(1))),util.types.isDataView(new Uint8Array(1))]
=> [false,false,false,false,false,false,false,false,false,true,false,false,false]
[util.types.isBooleanObject(new Boolean(false)),util.types.isBooleanObject(false),util.types.isNumberObject(new Number(1)),util.types.isNumberObject(1),util.types.isStringObject(new String('')),util.types.isStringObject(''),util.types.isBoxedPrimitive(new String('')),util.types.isBoxedPrimitive(''),util.types.isBoxedPrimitive(Object(1n)),util.types.isBoxedPrimitive(Object(Symbol())),util.types.isSymbol(Symbol()),util.types.isSymbol(Object(Symbol())),util.types.isSymbol('')]
=> [true,false,true,false,true,false,true,false,true,true,true,false,false]
[util.types.isDate(new Date()),util.types.isDate({}),util.types.isError(new Error()),util.types.isError({}),util.types.isNativeError(new SyntaxError()),util.types.isNativeError(Object.create(Error.prototype)),util.types.isMap(new Map()),util.types.isMap(new Set()),util.types.isSet(new Set()),util.types.isSet(new Map()),util.types.isWeakMap(new WeakMap()),util.types.isWeakMap(new Map()),util.types.isWeakSet(new WeakSet()),util.types.isWeakSet(new Set())]
=> [true,false,true,false,true,false,true,false,true,false,true,false,true,false]
~ 5 true | OPEN
[util.types.isPromise(Promise.resolve()),util.types.isPromise({then:function(){}}),util.types.isRegExp(/a/),util.types.isRegExp({}),util.types.isRegExp(),util.types.isPromise(),util.types.isMap(),util.types.isDate(),util.types.isError(),util.types.isSymbol()]
=> [true,false,true,false,false,false,false,false,false,false]
[util.types.isError(new DOMException('a')),util.types.isNativeError(new DOMException('a')),util.isError(new DOMException('a')),util.types.isDate(Object.create(Date.prototype)),util.isDate(Object.create(Date.prototype)),util.types.isError(Object.create(Error.prototype))]
=> [true,false,true,true,true,true]
~ 1 true | OPEN
~ 3 false | OPEN
~ 4 false | OPEN
]=====])
section("buffer", [=====[]=====], [=====[)
(function(){var b=Buffer.alloc(3);return [b.writeInt8(-5),b.writeInt8(127,1),b,b.readInt8(),b.readInt8(1),b.readInt8(1),X(function(){return b.readInt8(3)}),X(function(){return b.writeInt8(-5,3)}),X(function(){return b.readInt8(-1)}),X(function(){return b.readInt8('0')})]})()
=> [1,2,"Buffer(3):fb7f00",-5,127,127,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-5]
(function(){var b=Buffer.alloc(2);return [X(function(){return b.writeInt8(128)}),X(function(){return b.writeInt8('3')}),X(function(){return b.writeInt8(undefined)}),X(function(){return b.writeInt8(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",1,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(2):0300"]
~ 3 1 | OPEN
~ 4 "Buffer(2):0100" | OPEN
(function(){var b=Buffer.alloc(3);return [b.writeUInt8(200),b.writeUInt8(255,1),b,b.readUInt8(),b.readUInt8(1),b.readUInt8(1),X(function(){return b.readUInt8(3)}),X(function(){return b.writeUInt8(200,3)}),X(function(){return b.readUInt8(-1)}),X(function(){return b.readUInt8('0')})]})()
=> [1,2,"Buffer(3):c8ff00",200,255,255,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",200]
(function(){var b=Buffer.alloc(2);return [X(function(){return b.writeUInt8(256)}),X(function(){return b.writeUInt8('3')}),X(function(){return b.writeUInt8(undefined)}),X(function(){return b.writeUInt8(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",1,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(2):0300"]
~ 3 1 | OPEN
~ 4 "Buffer(2):0100" | OPEN
(function(){var b=Buffer.alloc(3);return [b.writeUint8(201),b.writeUint8(0,1),b,b.readUint8(),b.readUint8(1),b.readUint8(1),X(function(){return b.readUint8(3)}),X(function(){return b.writeUint8(201,3)}),X(function(){return b.readUint8(-1)}),X(function(){return b.readUint8('0')})]})()
=> [1,2,"Buffer(3):c90000",201,0,0,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",201]
(function(){var b=Buffer.alloc(2);return [X(function(){return b.writeUint8(-1)}),X(function(){return b.writeUint8('3')}),X(function(){return b.writeUint8(undefined)}),X(function(){return b.writeUint8(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",1,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(2):0300"]
~ 3 1 | OPEN
~ 4 "Buffer(2):0100" | OPEN
(function(){var b=Buffer.alloc(5);return [b.writeInt16LE(-300),b.writeInt16LE(32767,2),b,b.readInt16LE(),b.readInt16LE(2),b.readInt16LE(1),X(function(){return b.readInt16LE(4)}),X(function(){return b.writeInt16LE(-300,4)}),X(function(){return b.readInt16LE(-1)}),X(function(){return b.readInt16LE('0')})]})()
=> [2,4,"Buffer(5):d4feff7f00",-300,32767,-2,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-300]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeInt16LE(32768)}),X(function(){return b.writeInt16LE('3')}),X(function(){return b.writeInt16LE(undefined)}),X(function(){return b.writeInt16LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):03000000"]
~ 3 2 | OPEN
~ 4 "Buffer(4):01000000" | OPEN
(function(){var b=Buffer.alloc(5);return [b.writeInt16BE(-300),b.writeInt16BE(32767,2),b,b.readInt16BE(),b.readInt16BE(2),b.readInt16BE(1),X(function(){return b.readInt16BE(4)}),X(function(){return b.writeInt16BE(-300,4)}),X(function(){return b.readInt16BE(-1)}),X(function(){return b.readInt16BE('0')})]})()
=> [2,4,"Buffer(5):fed47fff00",-300,32767,-11137,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-300]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeInt16BE(32768)}),X(function(){return b.writeInt16BE('3')}),X(function(){return b.writeInt16BE(undefined)}),X(function(){return b.writeInt16BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):00030000"]
~ 3 2 | OPEN
~ 4 "Buffer(4):00010000" | OPEN
(function(){var b=Buffer.alloc(5);return [b.writeUInt16LE(65000),b.writeUInt16LE(1,2),b,b.readUInt16LE(),b.readUInt16LE(2),b.readUInt16LE(1),X(function(){return b.readUInt16LE(4)}),X(function(){return b.writeUInt16LE(65000,4)}),X(function(){return b.readUInt16LE(-1)}),X(function(){return b.readUInt16LE('0')})]})()
=> [2,4,"Buffer(5):e8fd010000",65000,1,509,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65000]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUInt16LE(-1)}),X(function(){return b.writeUInt16LE('3')}),X(function(){return b.writeUInt16LE(undefined)}),X(function(){return b.writeUInt16LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):03000000"]
~ 3 2 | OPEN
~ 4 "Buffer(4):01000000" | OPEN
(function(){var b=Buffer.alloc(5);return [b.writeUInt16BE(65000),b.writeUInt16BE(1,2),b,b.readUInt16BE(),b.readUInt16BE(2),b.readUInt16BE(1),X(function(){return b.readUInt16BE(4)}),X(function(){return b.writeUInt16BE(65000,4)}),X(function(){return b.readUInt16BE(-1)}),X(function(){return b.readUInt16BE('0')})]})()
=> [2,4,"Buffer(5):fde8000100",65000,1,59392,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65000]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUInt16BE(-1)}),X(function(){return b.writeUInt16BE('3')}),X(function(){return b.writeUInt16BE(undefined)}),X(function(){return b.writeUInt16BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):00030000"]
~ 3 2 | OPEN
~ 4 "Buffer(4):00010000" | OPEN
(function(){var b=Buffer.alloc(5);return [b.writeUint16LE(65001),b.writeUint16LE(2,2),b,b.readUint16LE(),b.readUint16LE(2),b.readUint16LE(1),X(function(){return b.readUint16LE(4)}),X(function(){return b.writeUint16LE(65001,4)}),X(function(){return b.readUint16LE(-1)}),X(function(){return b.readUint16LE('0')})]})()
=> [2,4,"Buffer(5):e9fd020000",65001,2,765,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65001]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUint16LE(65536)}),X(function(){return b.writeUint16LE('3')}),X(function(){return b.writeUint16LE(undefined)}),X(function(){return b.writeUint16LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):03000000"]
~ 3 2 | OPEN
~ 4 "Buffer(4):01000000" | OPEN
(function(){var b=Buffer.alloc(5);return [b.writeUint16BE(65001),b.writeUint16BE(2,2),b,b.readUint16BE(),b.readUint16BE(2),b.readUint16BE(1),X(function(){return b.readUint16BE(4)}),X(function(){return b.writeUint16BE(65001,4)}),X(function(){return b.readUint16BE(-1)}),X(function(){return b.readUint16BE('0')})]})()
=> [2,4,"Buffer(5):fde9000200",65001,2,59648,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",65001]
(function(){var b=Buffer.alloc(4);return [X(function(){return b.writeUint16BE(65536)}),X(function(){return b.writeUint16BE('3')}),X(function(){return b.writeUint16BE(undefined)}),X(function(){return b.writeUint16BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",2,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(4):00030000"]
~ 3 2 | OPEN
~ 4 "Buffer(4):00010000" | OPEN
(function(){var b=Buffer.alloc(9);return [b.writeInt32LE(-70000),b.writeInt32LE(2147483647,4),b,b.readInt32LE(),b.readInt32LE(4),b.readInt32LE(1),X(function(){return b.readInt32LE(6)}),X(function(){return b.writeInt32LE(-70000,6)}),X(function(){return b.readInt32LE(-1)}),X(function(){return b.readInt32LE('0')})]})()
=> [4,8,"Buffer(9):90eefeffffffff7f00",-70000,2147483647,-274,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-70000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeInt32LE(2147483648)}),X(function(){return b.writeInt32LE('3')}),X(function(){return b.writeInt32LE(undefined)}),X(function(){return b.writeInt32LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0300000000000000"]
~ 3 4 | OPEN
~ 4 "Buffer(8):0100000000000000" | OPEN
(function(){var b=Buffer.alloc(9);return [b.writeInt32BE(-70000),b.writeInt32BE(2147483647,4),b,b.readInt32BE(),b.readInt32BE(4),b.readInt32BE(1),X(function(){return b.readInt32BE(6)}),X(function(){return b.writeInt32BE(-70000,6)}),X(function(){return b.readInt32BE(-1)}),X(function(){return b.readInt32BE('0')})]})()
=> [4,8,"Buffer(9):fffeee907fffffff00",-70000,2147483647,-17919873,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",-70000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeInt32BE(2147483648)}),X(function(){return b.writeInt32BE('3')}),X(function(){return b.writeInt32BE(undefined)}),X(function(){return b.writeInt32BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0000000300000000"]
~ 3 4 | OPEN
~ 4 "Buffer(8):0000000100000000" | OPEN
(function(){var b=Buffer.alloc(9);return [b.writeUInt32LE(4000000000),b.writeUInt32LE(7,4),b,b.readUInt32LE(),b.readUInt32LE(4),b.readUInt32LE(1),X(function(){return b.readUInt32LE(6)}),X(function(){return b.writeUInt32LE(4000000000,6)}),X(function(){return b.readUInt32LE(-1)}),X(function(){return b.readUInt32LE('0')})]})()
=> [4,8,"Buffer(9):00286bee0700000000",4000000000,7,133065512,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUInt32LE(-1)}),X(function(){return b.writeUInt32LE('3')}),X(function(){return b.writeUInt32LE(undefined)}),X(function(){return b.writeUInt32LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0300000000000000"]
~ 3 4 | OPEN
~ 4 "Buffer(8):0100000000000000" | OPEN
(function(){var b=Buffer.alloc(9);return [b.writeUInt32BE(4000000000),b.writeUInt32BE(7,4),b,b.readUInt32BE(),b.readUInt32BE(4),b.readUInt32BE(1),X(function(){return b.readUInt32BE(6)}),X(function(){return b.writeUInt32BE(4000000000,6)}),X(function(){return b.readUInt32BE(-1)}),X(function(){return b.readUInt32BE('0')})]})()
=> [4,8,"Buffer(9):ee6b28000000000700",4000000000,7,1797783552,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000000]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUInt32BE(-1)}),X(function(){return b.writeUInt32BE('3')}),X(function(){return b.writeUInt32BE(undefined)}),X(function(){return b.writeUInt32BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0000000300000000"]
~ 3 4 | OPEN
~ 4 "Buffer(8):0000000100000000" | OPEN
(function(){var b=Buffer.alloc(9);return [b.writeUint32LE(4000000001),b.writeUint32LE(8,4),b,b.readUint32LE(),b.readUint32LE(4),b.readUint32LE(1),X(function(){return b.readUint32LE(6)}),X(function(){return b.writeUint32LE(4000000001,6)}),X(function(){return b.readUint32LE(-1)}),X(function(){return b.readUint32LE('0')})]})()
=> [4,8,"Buffer(9):01286bee0800000000",4000000001,8,149842728,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000001]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUint32LE(4294967296)}),X(function(){return b.writeUint32LE('3')}),X(function(){return b.writeUint32LE(undefined)}),X(function(){return b.writeUint32LE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0300000000000000"]
~ 3 4 | OPEN
~ 4 "Buffer(8):0100000000000000" | OPEN
(function(){var b=Buffer.alloc(9);return [b.writeUint32BE(4000000001),b.writeUint32BE(8,4),b,b.readUint32BE(),b.readUint32BE(4),b.readUint32BE(1),X(function(){return b.readUint32BE(6)}),X(function(){return b.writeUint32BE(4000000001,6)}),X(function(){return b.readUint32BE(-1)}),X(function(){return b.readUint32BE('0')})]})()
=> [4,8,"Buffer(9):ee6b28010000000800",4000000001,8,1797783808,"THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",4000000001]
(function(){var b=Buffer.alloc(8);return [X(function(){return b.writeUint32BE(4294967296)}),X(function(){return b.writeUint32BE('3')}),X(function(){return b.writeUint32BE(undefined)}),X(function(){return b.writeUint32BE(1.7)}),b]})()
=> ["THROW RangeError: The value of \"value\" is out of range.",4,"THROW RangeError: The value of \"value\" is out of range.","THROW RangeError: The value of \"value\" is out of range.","Buffer(8):0000000300000000"]
~ 3 4 | OPEN
~ 4 "Buffer(8):0000000100000000" | OPEN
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
~ 1 "Buffer(0):" | OPEN
~ 2 "THROW TypeError: The first argument must be of type string or an instance of Buffer, ArrayBuffer, or Array or an Array-like Object. [ERR_INVALID_ARG_TYPE]" | OPEN
[Buffer.from('ạ'),Buffer.from('616','hex'),Buffer.from('YWJ','base64'),Buffer.from('ab','utf16le'),Buffer.from('é€','latin1'),Buffer.from('é','ascii'),Buffer.from('é','binary'),Buffer.from([1,256,-1,'3',2.7]),Buffer.from(new Uint16Array([258,3])),Buffer.from(new Uint8Array([1,2,3]).buffer,1),Buffer.from(new Uint8Array([1,2,3]).buffer,1,1),Buffer.from(Buffer.from('q')),Buffer.from({length:2,0:5,1:6})]
=> ["Buffer(3):e1baa1","Buffer(1):61","Buffer(0):","Buffer(4):61006200","Buffer(2):e93f","Buffer(1):65","Buffer(1):e9","Buffer(5):0100ff0302","Buffer(4):02010300","Buffer(2):0203","Buffer(1):02","Buffer(1):71","Buffer(2):0506"]
~ 2 "Buffer(2):6162" | OPEN
~ 4 "Buffer(2):e9ac" | OPEN
~ 5 "Buffer(1):e9" | OPEN
[X(function(){return Buffer.from(5)}),X(function(){return Buffer.from()}),X(function(){return Buffer.from('a','nope')}),X(function(){return Buffer.from({type:'Buffer',data:[1,2]})}),X(function(){return Buffer.from(new String('ab'))}),X(function(){return Buffer.from('ab','UTF8')}),X(function(){return Buffer.from('ab','ucs2')}),X(function(){return Buffer.from('YW-_','base64')}),X(function(){return Buffer.from('6 1','hex')})]
=> ["THROW TypeError: The first argument must be of type string or an instance of Buffer, ArrayBuffer, or Array or an Array-like Object. [ERR_INVALID_ARG_TYPE]","Buffer(0):","THROW TypeError: Unknown encoding: nope [ERR_UNKNOWN_ENCODING]","Buffer(2):0102","Buffer(2):0000","Buffer(2):6162","Buffer(4):61006200","Buffer(0):","Buffer(0):"]
~ 4 "Buffer(2):6162" | OPEN
~ 7 "Buffer(3):616fbf" | OPEN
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
~ 0 "THROW RangeError: The value of \"offset\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]" | OPEN
~ 3 "Buffer(4):00000000" | OPEN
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
~ 12 "aé€" | OPEN
(function(){var b=Buffer.alloc(6);return [b.write('ab'),b.write('cd',3),b,b.write('zzzz',4),b,b.write('6162','hex'),b.write('q',1,1),b.write('6364',2,'hex'),b.write('efgh',0,2,'latin1'),b]})()
=> [2,2,"Buffer(6):656663647a7a",2,"Buffer(6):656663647a7a",2,1,2,2,"Buffer(6):656663647a7a"]
[X(function(){return Buffer.alloc(2).write('a',5)}),X(function(){return Buffer.alloc(2).write('a',-1)}),X(function(){return Buffer.alloc(2).write()}),X(function(){return Buffer.alloc(2).write(5)}),X(function(){return Buffer.alloc(2).write('a',0,9)}),X(function(){return Buffer.alloc(2).write('a','nope')})]
=> ["THROW RangeError: The value of \"offset\" is out of range.","THROW RangeError: The value of \"offset\" is out of range.",0,1,1,1]
~ 2 2 | OPEN
~ 5 "THROW TypeError: Unknown encoding: nope [ERR_UNKNOWN_ENCODING]" | OPEN
[btoa('abc'),btoa(''),btoa('é'),X(function(){return btoa('ạ')}),X(function(){return btoa()}),btoa(12),btoa(null),atob('YWJj'),atob(''),atob(' YW Jj'),X(function(){return atob('YQ')}),X(function(){return atob('*')}),X(function(){return atob()}),atob('6Q==')]
=> ["YWJj","","6Q==","THROW Error: The string to be encoded contains characters outside of the Latin1 range.","","MTI=","","abc","","abc","THROW Error: The string to be decoded is not correctly encoded.","","","é"]
~ 4 "THROW TypeError: The \"data\" argument must be specified [ERR_MISSING_ARGS]" | OPEN
~ 12 "THROW TypeError: The \"data\" argument must be specified [ERR_MISSING_ARGS]" | OPEN
[X(function(){return __typedArrayToBase64(new Uint8Array([1,2,3]))}),X(function(){return __typedArrayToBase64(new Uint8Array(0))}),X(function(){return __typedArrayToBase64(Buffer.from('hello'))}),X(function(){return __base64ToUint8Array('AQID')}),X(function(){return __base64ToUint8Array('')}),X(function(){return __base64ToUint8Array('AQ==')})]
=> ["AQID","","aGVsbG8=","Uint8Array(3):010203","Uint8Array(0):","Uint8Array(1):01"]
[X(function(){return __typedArrayToBase64()}),X(function(){return __typedArrayToBase64('abc')}),X(function(){return __typedArrayToBase64(new Uint16Array([1,2]))}),X(function(){return __typedArrayToBase64(new Uint8Array([9,8,7,6]).subarray(1,3))}),X(function(){return __base64ToUint8Array()}),X(function(){return __base64ToUint8Array('*')}),X(function(){return __base64ToUint8Array('AQ')}),X(function(){return __base64ToUint8Array('A-_x')})]
=> [null,null,"AQACAA==","CAc=",null,"Uint8Array(0):",null,null]
~ 5 null | OPEN
[new TextEncoder().encode('ạb'),new TextEncoder().encode(),new TextEncoder().encode(5),new TextEncoder().encode('\ud800x'),new TextEncoder().encoding]
=> ["Uint8Array(4):e1baa162","Uint8Array(0):","Uint8Array(1):35","Uint8Array(0):","utf-8"]
~ 3 "Uint8Array(4):efbfbd78" | OPEN
(function(){var u=new Uint8Array(4);return [new TextEncoder().encodeInto('aạbc',u),u,new TextEncoder().encodeInto('ạạ',u),X(function(){return new TextEncoder().encodeInto('a')}),X(function(){return new TextEncoder().encodeInto('a',[])})]})()
=> [{"written":4,"read":2},"Uint8Array(4):e1baa1a1",{"written":3,"read":1},"THROW TypeError: The \"dest\" argument must be an instance of Uint8Array. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"dest\" argument must be an instance of Uint8Array. Received an instance of Array [ERR_INVALID_ARG_TYPE]"]
[new TextDecoder().decode(new Uint8Array([0xef,0xbb,0xbf,97])),new TextDecoder('utf-8',{ignoreBOM:true}).decode(new Uint8Array([0xef,0xbb,0xbf,97])).length,new TextDecoder().decode(),new TextDecoder().decode(new Uint8Array([98,99]).buffer),new TextDecoder().decode(new DataView(new Uint8Array([98,99]).buffer,1)),X(function(){return new TextDecoder().decode('abc')}),X(function(){return new TextDecoder('utf-8',{fatal:true}).decode(new Uint8Array([0xff]))})]
=> ["a",2,"","bc","c","THROW TypeError: The \"list\" argument must be an instance of SharedArrayBuffer, ArrayBuffer or ArrayBufferView. [ERR_INVALID_ARG_TYPE]","THROW TypeError: The encoded data was not valid for encoding utf-8 [ERR_ENCODING_INVALID_ENCODED_DATA]"]
~ 5 "THROW TypeError: The \"input\" argument must be an instance of ArrayBuffer or ArrayBufferView. Received type string ('abc') [ERR_INVALID_ARG_TYPE]" | OPEN
(function(){var d=new TextDecoder(),s=d.decode(new Uint8Array([0xe1,0xba]),{stream:true});return [s,d.decode(new Uint8Array([0xa1]),{stream:true}),d.decode()]})()
=> ["","ạ",""]
['utf8','UTF-8','utf-16le','latin1','iso-8859-1','windows-1252','ascii','utf-16be','gbk','shift_jis'].map(function(n){return n+':'+X(function(){return new TextDecoder(n).encoding})})
=> ["utf8:utf-8","UTF-8:utf-8","utf-16le:utf-16le","latin1:iso-8859-1","iso-8859-1:iso-8859-1","windows-1252:iso-8859-1","ascii:us-ascii","utf-16be:utf-16be","gbk:THROW RangeError: The \"gbk\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]","shift_jis:THROW RangeError: The \"shift_jis\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]"]
~ 5 "windows-1252:windows-1252" | OPEN
~ 7 "utf-16be:THROW RangeError: The \"utf-16be\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]" | OPEN
['utf-16le','latin1','windows-1252','ascii'].map(function(n){return n+':'+X(function(){return new TextDecoder(n).decode(new Uint8Array([97,0,128,0]))})})
=> ["utf-16le:a","latin1:a\u0000\u0000","windows-1252:a\u0000\u0000","ascii:a\u0000\u0000"]
~ 2 "windows-1252:a\u0000€\u0000" | OPEN
]=====])
section("base", [=====[]=====], [=====[)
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
~ 2 "THROW TypeError: undefined is not an object (evaluating 's.length')" | OPEN
~ 3 "THROW TypeError: undefined is not an object (evaluating 'domain.split')" | OPEN
~ 5 "THROW RangeError: Arguments contain a value that is out of range of code points" | OPEN
[typeof os.hostname(),typeof os.machine(),typeof os.release(),typeof os.version(),os.availableParallelism()>0,os.cpus().length>0,Object.keys(os.cpus()[0]).sort(),Object.keys(os.cpus()[0].times).sort(),typeof os.cpus()[0].model,typeof os.cpus()[0].speed,os.endianness(),typeof os.freemem(),typeof os.totalmem(),os.loadavg().length,os.uptime()>0]
=> ["string","string","string","string",true,true,["model","speed","times"],["idle","irq","nice","sys","user"],"string","number","LE","number","number",3,true]
[os.arch(),os.platform(),os.type(),typeof os.homedir(),typeof os.tmpdir(),Object.keys(os.userInfo()).sort(),typeof os.userInfo().uid,os.getPriority(),os.setPriority(0),os.setPriority(0,0),X(function(){return os.getPriority('a')}),X(function(){return os.setPriority('a','b')})]
=> ["arm64","darwin","Darwin","string","string",["gid","homedir","shell","uid","username"],"number",0,"undef","undef",0,"undef"]
~ 0 "x64" | OPEN
~ 1 "linux" | OPEN
~ 2 "Linux" | OPEN
X(function(){var u=os.userInfo({encoding:'buffer'});return [typeof u.username,typeof u.homedir]})
=> ["string","string"]
~ 0 "object" | OPEN
~ 1 "object" | OPEN
[__jsc_native_os.availableParallelism()===os.availableParallelism(),typeof __jsc_native_os.freemem(),typeof __jsc_native_os.hostname(),__jsc_native_os.loadavg().length,typeof __jsc_native_os.machine(),typeof __jsc_native_os.release(),typeof __jsc_native_os.totalmem(),typeof __jsc_native_os.uptime(),typeof __jsc_native_os.version(),__jsc_native_os.cpus().length===os.cpus().length,typeof __jsc_native_os.networkInterfaces(),typeof __jsc_native_os.userInfo()]
=> [true,"number","string",3,"string","string","number","number","string",true,"object","object"]
[process.uptime()>0,typeof process.uptime(),process.hrtime().length,process.hrtime([0,0])[0]>=0,typeof process.cwd(),X(function(){return process.hrtime('a')}),X(function(){return process.chdir('/nope_x')}),X(function(){return process.chdir()})]
=> [true,"number",2,true,"string",[228953,303100291],"THROW Error: process.chdir failed","THROW Error: process.chdir: invalid path"]
~ 5 [132622,673682705] | OPEN
~ 7 "THROW Error: process.chdir failed" | OPEN
new Promise(function(ok){var l=[];process.nextTick(function(a,b){l.push('t'+a+b)},1,2);nextTick(function(){l.push('n')});queueMicrotask(function(){l.push('q')});setImmediate(function(a){l.push('i'+a)},7);setTimeout(function(a){l.push('o'+a);ok(l)},20,8);l.push('s')})
=> ["s","t12","n","q","i7","o8"]
[X(function(){return process.nextTick()}),X(function(){return nextTick(5)}),X(function(){return queueMicrotask()}),X(function(){return setTimeout()}),X(function(){return setImmediate('a')}),X(function(){return setInterval(null,1)})]
=> ["THROW TypeError: The \"callback\" argument must be of type function. Received type unknown [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type number [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type unknown [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type unknown [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type string [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received type null [ERR_INVALID_ARG_TYPE]"]
~ 0 "THROW TypeError: The \"callback\" argument must be of type function. Received type undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The \"callback\" argument must be of type function. Received type undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 3 "THROW TypeError: The \"callback\" argument must be of type function. Received type undefined [ERR_INVALID_ARG_TYPE]" | OPEN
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
~ * REJECT THROW AbortError: The operation was aborted [ABORT_ERR] | OPEN
(async function(){var a=new AbortController();a.abort('r');return timers.promises.setTimeout(5,'v',{signal:a.signal})})()
=> REJECT THROW AbortError:  [ABORT_ERR]
~ * REJECT THROW AbortError: The operation was aborted [ABORT_ERR] | OPEN
timers.promises.scheduler.wait(5)
=> "undef"
timers.promises.scheduler.yield()
=> "undef"
X(function(){return timers.promises.setTimeout('a')})
=> "undef"
[timers.promises===require('timers/promises'),timers===require('timers'),X(function(){return Object.keys(timers).sort()})]
=> [true,false,["promises"]]
~ 1 true | OPEN
~ 2 ["clearImmediate","clearInterval","clearTimeout","promises","setImmediate","setInterval","setTimeout"] | OPEN
(function(){var t=Date.now(),r=mSleepSync(20);return [r,Date.now()-t>=18]})()
=> ["undef",true]
(async function(){var t=Date.now(),a=await msleep(12),b=await mSleep(12);return [a,b,Date.now()-t>=20]})()
=> ["undef","undef",true]
[X(function(){return mSleepSync()}),X(function(){return mSleepSync('a')}),X(function(){return mSleepSync(-1)})]
=> ["undef","undef","undef"]
[X(function(){return dofile(D+'/nope.js')}),X(function(){return dofile()}),X(function(){return dofile(5)})]
=> ["THROW Error: dofile: Cannot find module '<D>/nope.js'","THROW TypeError: dofile: module ID must be a string","THROW TypeError: dofile: module ID must be a string"]
~ 1 "THROW Error: dofile: Cannot find module 'undefined'" | OPEN
~ 2 "THROW Error: dofile: Cannot find module '5'" | OPEN
(function(){fs.writeFileSync(D+'/do.js','globalThis.zq=(globalThis.zq||0)+4; 77');var r=dofile(D+'/do.js');return [r,zq]})()
=> ["undef",4]
~ 0 {} | OPEN
(function(){fs.writeFileSync(D+'/bad.js','var a = ;');fs.writeFileSync(D+'/thr.js','throw new TypeError("q")');return [X(function(){return dofile(D+'/bad.js')}),X(function(){return dofile(D+'/thr.js')})]})()
=> ["THROW SyntaxError: Unexpected token ';'","THROW TypeError: q"]
[__jsc_eval_with_source('2+3','a.js'),X(function(){return __jsc_eval_with_source('throw new Error("z")','a.js')}),X(function(){return __jsc_eval_with_source()}),X(function(){return __jsc_eval_with_source('var q1=5;q1','b.js')}),X(function(){return __jsc_eval_with_source('(','c.js')})]
=> [5,"THROW Error: z","undef",5,"THROW SyntaxError: Unexpected end of script"]
]=====])
section("assert", [=====[]=====], [=====[)
[assert(true),assert(1,'m'),assert.ok('a'),assert.strict.ok(1),assert.equal(1,'1'),assert.strict.equal(1,1),assert.notEqual(1,2),assert.strict.notEqual(1,'1'),assert.strictEqual(NaN,NaN),assert.strict.strictEqual('a','a'),assert.notStrictEqual(1,'1'),assert.strict.notStrictEqual(0,-0)]
=> ["undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef"]
[assert.deepEqual({a:1},{a:'1'}),assert.strict.deepEqual([1,{b:2}],[1,{b:2}]),assert.deepStrictEqual(new Map([[1,{a:2}]]),new Map([[1,{a:2}]])),assert.strict.deepStrictEqual(new Set([1]),new Set([1])),assert.notDeepEqual({a:1},{a:2}),assert.strict.notDeepEqual([1],['1']),assert.notDeepStrictEqual([1],['1']),assert.strict.notDeepStrictEqual({},[])]
=> ["undef","undef","undef","undef","undef","undef","undef","undef"]
[assert.throws(function(){throw new TypeError('xy')}),assert.throws(function(){throw new TypeError('xy')},TypeError),assert.throws(function(){throw new TypeError('xy')},/xy/),assert.strict.throws(function(){throw new TypeError('xy')},{message:'xy',name:'TypeError'}),assert.throws(function(){throw new Error('q')},function(e){return e.message==='q'}),assert.doesNotThrow(function(){}),assert.strict.doesNotThrow(function(){return 1})]
=> ["undef","undef","undef","undef","undef","undef","undef"]
[assert.match('abc',/b/),assert.strict.match('abc',/a/),assert.doesNotMatch('abc',/z/),assert.strict.doesNotMatch('abc',/y/),assert.ifError(null),assert.strict.ifError(undefined),require('assert')(5),require('node:assert').ok(1),require('assert/strict')(1)]
=> THROW Error: Cannot find module 'node:assert'
~ * ["undef","undef","undef","undef","undef","undef","undef","undef","undef"] | OPEN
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
~ * "THROW AssertionError: Expected actual to not be loosely deep-equal to expected:\n\n[ '1' ] [ERR_ASSERTION]" | OPEN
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
~ * "THROW AssertionError: The \"string\" argument must be of type string. Received type number (5) [ERR_ASSERTION]" | OPEN
X(function(){return assert.match('a','a')})
=> "THROW TypeError: The \"regexp\" argument must be of type RegExp. Received type string ('a') [ERR_INVALID_ARG_TYPE]"
~ * "THROW TypeError: The \"regexp\" argument must be an instance of RegExp. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | OPEN
X(function(){return assert.doesNotMatch('abc',/b/)})
=> "THROW AssertionError: The input was expected to not match the regular expression /b/ [ERR_ASSERTION]"
X(function(){return assert.doesNotMatch(5,/5/)})
=> "THROW TypeError: The \"string\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]"
~ * "THROW AssertionError: The \"string\" argument must be of type string. Received type number (5) [ERR_ASSERTION]" | OPEN
assert.rejects(Promise.resolve(1))
=> REJECT THROW AssertionError: Missing expected rejection [ERR_ASSERTION]
assert.rejects(function(){return 5})
=> REJECT THROW TypeError: asyncFn must return a Promise [ERR_INVALID_RETURN_VALUE]
~ * REJECT THROW TypeError: Expected instance of Promise to be returned from the "promiseFn" function but got type number. [ERR_INVALID_RETURN_VALUE] | OPEN
assert.rejects(5)
=> REJECT THROW TypeError: The "asyncFn" argument must be of type function or Promise. Received type number (5) [ERR_INVALID_ARG_TYPE]
assert.rejects(Promise.reject(new Error('n')),TypeError)
=> REJECT THROW AssertionError: Rejected error did not match expected [ERR_ASSERTION]
~ * REJECT THROW AssertionError: Thrown error did not match expected [ERR_ASSERTION] | OPEN
assert.rejects(Promise.reject(new Error('n')),/zz/)
=> REJECT THROW AssertionError: Rejected error did not match expected [ERR_ASSERTION]
~ * REJECT THROW AssertionError: Thrown error did not match expected [ERR_ASSERTION] | OPEN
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
~ 6 ["actual","code","expected","generatedMessage","operator"] | OPEN
(function(){try{assert.deepEqual([1],[2],'mm')}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage,e.message]}})()
=> [[1],[2],"deepEqual",false,"mm"]
(function(){try{assert.throws(function(){})}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["undef","undef","throws",false]
(function(){try{assert.fail('x')}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["undef","undef","fail",false]
(function(){try{assert.match('a',/b/)}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["a","/b/","match",false]
~ 3 true | OPEN
(function(){try{assert.ifError(new Error('e'))}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> ["THROW Error: e",null,"ifError",false]
(function(){try{assert(0)}catch(e){return [e.actual,e.expected,e.operator,e.generatedMessage]}})()
=> [0,true,"ok",true]
(function(){var e=new assert.AssertionError({message:'m',actual:1,expected:2,operator:'op'}),f=new assert.strict.AssertionError({actual:1,expected:2,operator:'strictEqual'});return [e.message,e.actual,e.expected,e.operator,e.generatedMessage,e.toJSON(),String(e.toString()),f.message,f.name]})()
=> ["m",1,2,"op",false,{"name":"AssertionError","code":"ERR_ASSERTION","actual":1,"expected":2,"operator":"op","message":"m","generatedMessage":false,"stack":"undef"},"AssertionError [ERR_ASSERTION]: m","1 strictEqual 2","AssertionError"]
X(function(){return assert.AssertionError({message:'m'})})
=> "THROW TypeError: Attempted to assign to readonly property."
~ * "THROW TypeError: Class constructor AssertionError cannot be invoked without 'new'" | OPEN
[assert.strict===require('assert/strict'),assert.strict.deepEqual===assert.deepStrictEqual,assert.strict.equal===assert.strictEqual,assert===require('assert'),assert.strict===assert.strict.strict]
=> THROW Error: Cannot find module 'assert/strict'
~ * [true,true,true,true,true] | OPEN
]=====])
section("events", [=====[]=====], [=====[)
(function(){var e=new EventEmitter(),l=[];e.on('a',function(x){l.push('1'+x)});e.once('a',function(x){l.push('2'+x)});e.prependListener('a',function(){l.push('0')});return [e.emit('a','p'),e.emit('a','q'),e.emit('z'),l,e.listenerCount('a'),e.eventNames(),e.getMaxListeners(),e.setMaxListeners(3)===e,e.getMaxListeners()]})()
=> [true,true,false,["0","1p","2p","0","1q"],2,["a"],10,true,3]
[events.listenerCount(new EventEmitter().on('a',function(){}),'a'),events.getMaxListeners(new EventEmitter()),events.getEventListeners(new EventEmitter().on('a',isNaN),'a').length,events.getEventListeners(new EventEmitter(),'q')]
=> [1,10,1,[]]
(function(){var e=new EventEmitter(),f=new EventEmitter();events.setMaxListeners(4,e,f);return [e.getMaxListeners(),f.getMaxListeners(),events.defaultMaxListeners]})()
=> [4,4,4]
~ 2 10 | OPEN
(async function(){var e=new EventEmitter();setTimeout(function(){e.emit('x',1,2)},3);return events.once(e,'x')})()
=> [1,2]
(async function(){var e=new EventEmitter();setTimeout(function(){e.emit('error',new Error('bang'))},3);return events.once(e,'x')})()
=> REJECT THROW Error: bang
(async function(){var e=new EventEmitter();setTimeout(function(){e.emit('error',new Error('bang'))},3);return events.once(e,'error')})()
=> ["THROW Error: bang"]
(async function(){var e=new EventEmitter(),a=new AbortController();setTimeout(function(){a.abort()},3);return events.once(e,'x',{signal:a.signal})})()
=> REJECT THROW AbortError: This operation was aborted [20]
~ * REJECT THROW AbortError: The operation was aborted [ABORT_ERR] | OPEN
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
~ 1 0 | OPEN
~ 2 "THROW TypeError: The \"emitter\" argument must be an instance of EventEmitter or EventTarget. Received an instance of Object [ERR_INVALID_ARG_TYPE]" | OPEN
~ 3 10 | OPEN
~ 6 "undef" | OPEN
events.once({},'a')
=> REJECT THROW TypeError: emitter.once is not a function. (In 'emitter.once(name,resolver)', 'emitter.once' is undefined)
~ * REJECT THROW TypeError: emitter.once is not a function. (In 'emitter.once(name, onEvent)', 'emitter.once' is undefined) | OPEN
X(function(){return EventEmitter()})
=> "THROW TypeError: undefined is not an object (evaluating 'this._events={}')"
~ * "undef" | OPEN
X(function(){var o={};EventEmitter.call(o);return Object.keys(o).sort()})
=> ?  not answered by the original
(function(){class A extends EventEmitter{};var a=new A();return [a instanceof EventEmitter,a.on('x',function(){return 1}).emit('x'),Object.keys(a)]})()
=> ?  not answered by the original
(function(){var c=new AbortController(),n=0,s=c.signal,f=function(e){n++;n+=e.type==='abort'?10:0};var r=[s.addEventListener('abort',f),s.addEventListener('abort',f),s.dispatchEvent({type:'abort'}),n,s.removeEventListener('abort',f),s.dispatchEvent({type:'abort'}),n,s.aborted];return r})()
=> ["undef","undef",true,11,"undef",true,11,false]
(function(){var c=new AbortController(),l=[];c.signal.addEventListener('abort',function(e){l.push(e.type,e.target===c.signal,Object.keys(e).sort(),this===c.signal)},{once:true});var r=[c.abort(),c.abort('again'),l,c.signal.aborted,c.signal.reason];return r})()
=> ["undef","undef",["abort",true,["target","type"],true],true,"THROW AbortError: This operation was aborted [20]"]
~ 2 ["abort",true,["currentTarget","defaultPrevented","preventDefault","stopPropagation","target","timeStamp","type"],true] | OPEN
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
~ 1 "THROW TypeError: Class constructor AbortController cannot be invoked without 'new'" | OPEN
~ 2 true | OPEN
~ 3 true | OPEN
(function(){var n=0;var c=new AbortController();c.signal.addEventListener('abort',{handleEvent:function(e){n++}});c.abort();return n})()
=> 1
(function(){var e=new DOMException('m','AbortError'),f=new DOMException(),g=new DOMException('x','NopeError'),h=new DOMException('x','TimeoutError');return [e.name,e.message,e.code,f.name,f.message,f.code,g.name,g.code,h.code,e instanceof Error,String(e.stack!==undefined),DOMException.ABORT_ERR,X(function(){return DOMException('a')})]})()
=> ["AbortError","m",20,"Error","",0,"NopeError",0,23,true,"true","undef","THROW TypeError: undefined is not an object (evaluating 'this.message=message==null?'':String(message)')"]
~ 11 20 | OPEN
~ 12 "THROW TypeError: Class constructor DOMException cannot be invoked without 'new'" | OPEN
[X(function(){return AbortError('a')}),new AbortError('b').code,new AbortError(5).message,new AbortError('q',{cause:3}).cause]
=> ["THROW TypeError: undefined is not an object (evaluating 'this.name='AbortError'')","ABORT_ERR","","undef"]
~ 0 "THROW AbortError: a [ABORT_ERR]" | OPEN
~ 2 "5" | OPEN
~ 3 3 | OPEN
]=====])
section("url", [=====[]=====], [=====[)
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
~ 9 "a" | OPEN
[url.resolveObject('http://a/b','c').href,X(function(){return url.resolveObject('http://a/b','//x/y').host}),X(function(){return url.resolveObject('/a','b')})]
=> ["http://a/c","x",{"protocol":null,"slashes":null,"auth":null,"host":null,"port":null,"hostname":null,"hash":null,"search":null,"query":null,"pathname":"/b","path":"/b","href":"/b"}]
[url.domainToASCII('mañana.com'),url.domainToUnicode('xn--maana-pta.com'),url.domainToASCII('xn--iñvalid.com'),url.domainToASCII(''),X(function(){return url.domainToASCII()}),url.domainToUnicode('abc')]
=> ["xn--maana-pta.com","mañana.com","","","THROW TypeError: The \"domain\" argument must be specified [ERR_MISSING_ARGS]","abc"]
~ 2 "xn--xn--ivalid-x9a.com" | OPEN
[url.fileURLToPath('file:///a/b%20c'),url.fileURLToPath(new URL('file:///d')),X(function(){return url.fileURLToPath('http://a')}),X(function(){return url.fileURLToPath('/a')}),X(function(){return url.fileURLToPath('file://h/a')}),X(function(){return url.fileURLToPath('file:///a%2Fb')}),X(function(){return url.fileURLToPath(5)}),X(function(){return url.fileURLToPathBuffer('file:///a%20b')}),X(function(){return url.fileURLToPathBuffer('http://q')})]
=> ["/a/b c","/d","THROW TypeError: The URL must be of scheme file","THROW TypeError: Invalid URL: /a","THROW TypeError: File URL host must be \"localhost\" or empty on this platform","/a/b","THROW TypeError: The URL must be of scheme file","Buffer(4):2f612062","THROW TypeError: The URL must be of scheme file"]
[url.pathToFileURL('/a b/c#d?e%').href,url.pathToFileURL('/é').href,url.pathToFileURL('/a/').href,X(function(){return url.pathToFileURL(5)}),X(function(){return url.pathToFileURL()}),url.pathToFileURL('/x') instanceof URL]
=> ["file:///a%20b/c%23d%3Fe%25","file:///%C3%A9","file:///a/",["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/5","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/5","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/5","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":"..."}]}]}]}]}],["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":["URLSearchParams",{"_entries":[],"_urlRef":["URL",{"_protocol":"file:","_username":"","_password":"","_hostname":"","_port":"","_pathname":"/","_search":"","_hash":"","_isOpaque":false,"_opaqueData":null,"_searchParams":"..."}]}]}]}]}],true]
[url.urlToHttpOptions(new URL('http://us:p%20w@ho.st:81/p?q=1#h')),url.urlToHttpOptions(new URL('https://a/')),X(function(){return url.urlToHttpOptions('x')}),X(function(){return url.urlToHttpOptions()})]
=> [{"protocol":"http:","hostname":"ho.st","hash":"#h","search":"?q=1","pathname":"/p","path":"/p?q=1","href":"http://us:p%20w@ho.st:81/p?q=1#h","auth":"us:p w","port":81},{"protocol":"https:","hostname":"a","hash":"","search":"","pathname":"/","path":"/","href":"https://a/"},"THROW TypeError: Invalid URL: x","THROW TypeError: undefined is not an object (evaluating 'url.protocol')"]
~ 2 {"protocol":"undef","hostname":"undef","hash":"undef","search":"[fn search]","pathname":"undef","path":"undefinedfunction search() {\n    [native code]\n}","href":"undef","port":"NaN"} | OPEN
(function(){var U=new url.Url();return [Object.keys(U).sort(),(U.parse('http://a:5/b?c'),U.href),U.format(),U.resolve('z'),U.resolveObject('y').pathname,X(function(){return url.Url()})]})()
=> [["auth","hash","host","hostname","href","path","pathname","port","protocol","query","search","slashes"],"http://a:5/b?c","http://a:5/b?c","http://a:5/z","/y","undef"]
(function(){var U=new url.Url();U.protocol='http';U.host='q';U.pathname='/w';return U.format()})()
=> "http://q/w"
]=====])
section("web", [=====[]=====], [=====[)
(async function(){var b=new Blob(['ab',new Uint8Array([99]),new Blob(['d'])],{type:'T/P'});return [b.size,b.type,await b.text(),await b.arrayBuffer(),await b.bytes(),await b.slice(1,3).text(),b.slice(1,2,'q/r').type,await b.slice(-2).text(),await b.slice().text(),b.slice(3,1).size]})()
=> [4,"t/p","abcd","ArrayBuffer(4):61626364","Uint8Array(4):61626364","bc","q/r","cd","abcd",0]
(async function(){var r=new Blob(['xyz']).stream().getReader(),a=await r.read(),b=await r.read();return [a,b]})()
=> [{"value":"Uint8Array(3):78797a","done":false},{"value":"undef","done":true}]
[new Blob().size,new Blob([]).type,new Blob([5,null,{}]).size,X(function(){return new Blob('ab').size}),X(function(){return new Blob(5).size}),X(function(){return Blob(['a'])}),new Blob(['a'],{type:'a\nb'}).type,String(new Blob())]
=> [0,"",16,"THROW TypeError: The \"sources\" argument must be of type sequence. Received type string ('ab') [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"sources\" argument must be of type sequence. Received type number (5) [ERR_INVALID_ARG_TYPE]","THROW TypeError: Class constructor Blob cannot be invoked without 'new'","","[object Blob]"]
~ 2 20 | OPEN
~ 3 "THROW TypeError: Failed to construct 'Blob': The provided value cannot be converted to a sequence." | OPEN
~ 4 "THROW TypeError: Failed to construct 'Blob': The provided value cannot be converted to a sequence." | OPEN
~ 5 "THROW TypeError: Cannot call a class constructor without |new|" | OPEN
(async function(){var f=new File(['ab'],'n.txt',{type:'text/plain',lastModified:5});return [f.name,f.size,f.type,f.lastModified,f instanceof Blob,await f.text(),X(function(){return new File(['a'])}),X(function(){return new File()}),typeof new File([],'x').lastModified,String(f)]})()
=> ["n.txt",2,"text/plain",5,true,"ab","THROW TypeError: Failed to construct 'File': 2 arguments required, but only 1 present.","THROW TypeError: Failed to construct 'File': 2 arguments required, but only 0 present.","number","[object File]"]
~ 6 "THROW TypeError: File constructor: 2 arguments required, but only 1 found." | OPEN
~ 7 "THROW TypeError: File constructor: 2 arguments required, but 0 found." | OPEN
(function(){var f=new FormData(),l=[];f.append('a','1');f.append('a','2');f.append('n',5);f.append('f',new Blob(['x']),'q.bin');f.set('n','6');f.forEach(function(v,k,o){l.push(k,typeof v,o===f)});return [f.get('a'),f.getAll('a'),f.get('zz'),f.getAll('zz'),f.has('n'),f.has('zz'),f.get('f').name,f.get('f') instanceof File,l,f.delete('a'),f.has('a'),Array.from(f.keys()),Array.from(f.values()).length,Array.from(f.entries()).length,Array.from(f).length]})()
=> ["1",["1","2"],null,[],true,false,"q.bin",true,["a","string",true,"a","string",true,"n","string",true,"f","object",true],"undef",false,["n","f"],2,2,2]
(function(){var f=new FormData();f.append('a','é"\n');f.append('b',new File(['q'],'z.txt',{type:'text/x'}));var m=f._toMultipartBody('BB');return [f._contentType(),f._getContentType('BB'),m.boundary,m.body,new TextDecoder().decode(f._encode())]})()
=> ["multipart/form-data; boundary=----formdata-undici-096513369141","multipart/form-data; boundary=BB","BB","Uint8Array(158):2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2261220d0a0d0ac3a9220d0a0d0a2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2262223b2066696c656e616d653d227a2e747874220d0a436f6e74656e742d547970653a20746578742f780d0a0d0a710d0a2d2d42422d2d0d0a","------formdata-undici-096513369141\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\né\"\r\n\r\n------formdata-undici-096513369141\r\nContent-Disposition: form-data; name=\"b\"; filename=\"z.txt\"\r\nContent-Type: text/x\r\n\r\nq\r\n------formdata-undici-096513369141--\r\n"]
~ 0 "multipart/form-data; boundary=----formdata-undici-039390359273" | OPEN
~ 4 "------formdata-undici-039390359273\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\né\"\r\n\r\n------formdata-undici-039390359273\r\nContent-Disposition: form-data; name=\"b\"; filename=\"z.txt\"\r\nContent-Type: text/x\r\n\r\nq\r\n------formdata-undici-039390359273--\r\n" | OPEN
(function(){var f=new FormData();f.append('b',new Blob(['q']));f.append('c',new Blob(['q'],{type:'x/y'}),'na"me');return [f._toMultipartBody('BB').body,f._contentType(),X(function(){return f._getContentType()}),X(function(){return Object.keys(f._toMultipartBody())})]})()
=> ["Uint8Array(210):2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2262223b2066696c656e616d653d22626c6f62220d0a436f6e74656e742d547970653a206170706c69636174696f6e2f6f637465742d73747265616d0d0a0d0a710d0a2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2263223b2066696c656e616d653d226e612532326d65220d0a436f6e74656e742d547970653a20782f790d0a0d0a71","multipart/form-data; boundary=----formdata-undici-061395460714","multipart/form-data; boundary=undefined",["boundary","body"]]
~ 1 "multipart/form-data; boundary=----formdata-undici-080704186544" | OPEN
[X(function(){return new FormData().append('a')}),X(function(){return new FormData().append()}),X(function(){return new FormData().append('a','b','c')}),X(function(){return new FormData().get()}),X(function(){return FormData()}),X(function(){return new FormData().forEach()}),X(function(){return new FormData({a:1}).get('a')}),X(function(){var f=new FormData();f.append('a',null);f.append('b',{});f.append('c',true);return [f.get('a'),f.get('b'),f.get('c')]})]
=> ["THROW TypeError: FormData.append: 2 arguments required, but only 1 found.","THROW TypeError: FormData.append: 2 arguments required, but 0 found.","THROW TypeError: FormData.append: Expected value (\"\"b\"\") to be an instance of Blob.","THROW TypeError: FormData.get: 1 argument required, but 0 found.","THROW TypeError: Class constructor FormData cannot be invoked without 'new'","THROW TypeError: FormData.forEach: 1 argument required, but 0 found.","THROW TypeError: FormData constructor: Argument 1 could not be converted to: undefined.",["null","[object Object]","true"]]
~ 2 "THROW TypeError: Failed to execute 'append' on 'FormData': parameter 2 is not of type 'Blob'" | OPEN
~ 4 "THROW TypeError: Cannot call a class constructor without |new|" | OPEN
~ 6 "THROW TypeError: Failed to construct 'FormData': parameter 1 is not of type 'HTMLFormElement'. [ERR_INVALID_ARG_TYPE]" | OPEN
(function(){var h=new Headers({'Content-Type':'a/b','X-A':'1'}),l=[];h.append('x-a','2');h.set('Q','3');h.append('Set-Cookie','a=1');h.append('set-cookie','b=2');h.forEach(function(v,k,o){l.push(k+'='+v,o===h)});return [h.get('content-type'),h.get('X-a'),h.get('none'),h.has('q'),h.has('zz'),h.getSetCookie(),h.delete('q'),h.has('Q'),Array.from(h.keys()),Array.from(h.values()),Array.from(h.entries()),Array.from(h),h._toObject(),l]})()
=> ["a/b","1, 2",null,true,false,["a=1","b=2"],"undef",false,["content-type","x-a"],["a/b","1, 2"],[["content-type","a/b"],["x-a","1, 2"]],[],{"content-type":"a/b","x-a":"1, 2"},["content-type=a/b",true,"x-a=1, 2",true,"q=3",true]]
~ 8 ["content-type","set-cookie","set-cookie","x-a"] | OPEN
~ 9 ["a/b","a=1","b=2","1, 2"] | OPEN
~ 10 [["content-type","a/b"],["set-cookie","a=1"],["set-cookie","b=2"],["x-a","1, 2"]] | OPEN
~ 11 [["content-type","a/b"],["set-cookie","a=1"],["set-cookie","b=2"],["x-a","1, 2"]] | OPEN
~ 12 {"content-type":"a/b","set-cookie":"b=2","x-a":"1, 2"} | OPEN
~ 13 ["content-type=a/b",true,"q=3",true,"set-cookie=a=1",true,"set-cookie=b=2",true,"x-a=1, 2",true] | OPEN
[X(function(){return new Headers([['a','b'],['A','c']]).get('a')}),X(function(){return new Headers(new Headers({z:'1'})).get('z')}),X(function(){return new Headers({'a b':'1'})}),X(function(){return new Headers({a:'x\ny'})}),X(function(){return new Headers().set('a')}),X(function(){return new Headers().append()}),X(function(){return new Headers().get()}),X(function(){return new Headers({a:' v '}).get('a')}),X(function(){return new Headers([['a']])}),X(function(){return new Headers(5)}),X(function(){return new Headers({a:5,b:null,c:[1,2]})._toObject()}),X(function(){return Headers()}),X(function(){return new Headers().getSetCookie()})]
=> ["b, c","1","[Headers]","[Headers]","undef","undef",null," v ","[Headers]","[Headers]",{"a":"5","b":"","c":"1,2"},"THROW TypeError: undefined is not an object (evaluating 'this._map={}')",[]]
~ 2 "THROW TypeError: Headers.append: \"a b\" is an invalid header name." | OPEN
~ 3 "THROW TypeError: Headers.append: \"x\ny\" is an invalid header value." | OPEN
~ 4 "THROW TypeError: Headers.set: 2 arguments required, but only 1 found." | OPEN
~ 5 "THROW TypeError: Headers.append: 2 arguments required, but 0 found." | OPEN
~ 6 "THROW TypeError: Headers.get: 1 argument required, but 0 found." | OPEN
~ 7 "v" | OPEN
~ 8 "THROW TypeError: Headers constructor: expected name/value pair to be length 2, found 1." | OPEN
~ 9 "THROW TypeError: Headers constructor: Argument 1 could not be converted to one of: sequence<sequence<ByteString>>, record<ByteString, ByteString>." | OPEN
~ 10 {"a":"5","b":"null","c":"1,2"} | OPEN
~ 11 "THROW TypeError: Cannot call a class constructor without |new|" | OPEN
(async function(){var r=new Request('http://a/b?c#d',{method:'post',headers:{A:'1'},body:'xx'}),c=r.clone();return [r.url,r.method,r.headers.get('a'),r.headers.get('content-type'),await r.text(),r.bodyUsed,c.url,c.method,await c.text(),c.headers.get('A')]})()
=> ["http://a/b?c#d","POST","1",null,"xx",true,"http://a/b?c#d","POST","xx","1"]
~ 3 "application/x-www-form-urlencoded" | OPEN
(function(){var r=new Request('http://a/');return [r.method,r.credentials,r.mode,r.redirect,r.cache,r.referrer,r.integrity,r.keepalive,typeof r.signal,r.body,r.bodyUsed,Object.keys(r).sort()]})()
=> ["GET","same-origin","cors","follow","undef","about:client","","undef","object",null,false,["_bodyAsyncIterable","_bodyBlob","_bodyBuffer","_bodyFormData","_bodyInit","_bodyNodeStream","_bodyStream","_bodyText","_bodyUsed","body","credentials","duplex","headers","integrity","method","mode","redirect","referrer","rejectUnauthorized","signal","timeout","url"]]
~ 4 "default" | OPEN
~ 7 false | OPEN
~ 11 [] | OPEN
[X(function(){return new Request()}),X(function(){return new Request('nope').url}),X(function(){return new Request('http://a',{method:'GET',body:'x'})}),X(function(){return new Request('http://a',{method:'x y'}).method}),X(function(){return new Request('http://a',{method:'patch'}).method}),X(function(){return Request('http://a')}),X(function(){return new Request(new Request('http://q/',{method:'PUT'})).method})]
=> ["[Request]","nope","THROW TypeError: Body not allowed for GET or HEAD","X Y","PATCH","THROW TypeError: undefined is not an object (evaluating 'this.url=url')","PUT"]
~ 0 "THROW TypeError: Request constructor: 1 argument required, but 0 found." | OPEN
~ 1 "THROW TypeError: Invalid URL: nope" | OPEN
~ 3 "THROW TypeError: 'x y' is not a valid HTTP method." | OPEN
~ 4 "patch" | OPEN
~ 5 "THROW TypeError: Cannot call a class constructor without |new|" | OPEN
(async function(){var r=new Response('hé',{status:201,statusText:'OKK',headers:{X:'y'}}),c=r.clone();return [r.status,r.statusText,r.ok,r.headers.get('x'),r.headers.get('content-type'),r.type,r.url,r.redirected,r.bodyUsed,await r.text(),r.bodyUsed,await c.arrayBuffer(),typeof c.body]})()
=> [201,"OKK",true,"y",null,"basic","","undef",false,"hé",true,"ArrayBuffer(3):68c3a9","object"]
~ 4 "text/plain;charset=UTF-8" | OPEN
~ 5 "default" | OPEN
~ 7 false | OPEN
(async function(){var r=new Response('{"a":[1]}');var j=await r.json(),e;try{await r.text()}catch(x){e=E(x)}return [j,e]})()
=> [{"a":[1]},"THROW TypeError: Body already consumed"]
~ 1 "THROW TypeError: Body is unusable: Body has already been read" | OPEN
(async function(){var j=Response.json({a:1},{status:202}),e=Response.error(),d=Response.redirect('http://a/b',301),d2=Response.redirect('http://a/b');return [j.status,j.headers.get('content-type'),await j.text(),e.type,e.status,e.ok,d.status,d.headers.get('location'),d2.status]})()
=> REJECT THROW RangeError: Invalid redirect status code
~ * [202,"application/json","{\"a\":1}","error",0,false,301,"http://a/b",302] | OPEN
[X(function(){return Response.redirect('http://a',200)}),X(function(){return Response.redirect()}),X(function(){return Response.redirect('nope').headers.get('location')}),X(function(){return Response.json()}),X(function(){return new Response('a',{status:99})}),X(function(){return new Response('a',{status:204}).status}),X(function(){return new Response(null,{status:600})}),X(function(){return Response('a')}),X(function(){return new Response().status})]
=> ["THROW RangeError: Invalid redirect status code","THROW RangeError: Invalid redirect status code","THROW RangeError: Invalid redirect status code","[Response]","[Response]",204,"[Response]","THROW TypeError: undefined is not an object (evaluating 'this.type=options.type||'basic'')",200]
~ 0 "THROW RangeError: Invalid status code 200" | OPEN
~ 1 "THROW TypeError: Response.redirect: 1 argument required, but 0 found." | OPEN
~ 2 "THROW TypeError: Failed to parse URL from nope" | OPEN
~ 3 "THROW TypeError: Response.json: 1 argument required, but 0 found." | OPEN
~ 4 "THROW RangeError: init[\"status\"] must be in the range of 200 to 599, inclusive." | OPEN
~ 5 "THROW TypeError: Response constructor: Invalid response status code 204" | OPEN
~ 6 "THROW RangeError: init[\"status\"] must be in the range of 200 to 599, inclusive." | OPEN
~ 7 "THROW TypeError: Cannot call a class constructor without |new|" | OPEN
(async function(){var a=await new Response('ab').blob(),b=await new Response(new Uint8Array([1,2])).arrayBuffer(),c=await new Response(new URLSearchParams('a=1')).text(),d=new Response(new URLSearchParams('a=1')).headers.get('content-type'),e=await new Response(new Blob(['q'],{type:'w/e'})).text(),f=new Response(new Blob(['q'],{type:'w/e'})).headers.get('content-type'),g=await new Response(null).text(),h=await new Response().text();return [a.size,a.type,b,c,d,e,f,g,h]})()
=> [2,"text/plain","ArrayBuffer(2):0102","a=1",null,"q",null,"",""]
~ 1 "text/plain;charset=utf-8" | OPEN
~ 4 "application/x-www-form-urlencoded;charset=UTF-8" | OPEN
~ 6 "w/e" | OPEN
(async function(){var f=new FormData();f.append('k','v');var r=new Response(f),t=r.headers.get('content-type');var g=await new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData();return [t.replace(/boundary=.*/,'boundary='),(await r.text()).indexOf('name="k"')>0,g.get('b')]})()
=> REJECT THROW TypeError: new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData is not a function. (In 'new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData()', 'new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData' is undefined)
~ * ["multipart/form-data; boundary=",true,"2"] | OPEN
new Response('zz').json()
=> REJECT THROW SyntaxError: JSON Parse error: Unexpected identifier "zz"; body[0..200]: zz
~ * REJECT THROW SyntaxError: JSON Parse error: Unexpected identifier "zz" | OPEN
new Response('a').bytes()
=> THROW TypeError: new Response('a').bytes is not a function. (In 'new Response('a').bytes()', 'new Response('a').bytes' is undefined)
[X(function(){return new ByteLengthQueuingStrategy({highWaterMark:5}).highWaterMark}),X(function(){return new ByteLengthQueuingStrategy({highWaterMark:5}).size(new Uint8Array(3))}),X(function(){return new CountQueuingStrategy({highWaterMark:2}).size('abc')}),X(function(){return new CountQueuingStrategy({highWaterMark:2}).highWaterMark}),X(function(){return new CountQueuingStrategy()}),X(function(){return new ByteLengthQueuingStrategy()})]
=> [5,3,1,2,"THROW TypeError: init must be an object [ERR_INVALID_ARG_TYPE]","THROW TypeError: init must be an object [ERR_INVALID_ARG_TYPE]"]
~ 4 "THROW TypeError: Parameter 1 is required in 'CountQueuingStrategy'." | OPEN
~ 5 "THROW TypeError: Parameter 1 is required in 'ByteLengthQueuingStrategy'." | OPEN
[X(function(){return new (require('stream/web').ByteLengthQueuingStrategy)({highWaterMark:1}).size({byteLength:9})}),X(function(){return new (require('stream/web').CountQueuingStrategy)({highWaterMark:1}).size()}),require('stream/web').ReadableStream===ReadableStream,require('stream/web').TextEncoderStream===TextEncoderStream]
=> [9,1,true,true]
(async function(){var l=[],s=new ReadableStream({start:function(c){c.enqueue('a');c.enqueue('b');c.close()}});var r=s.getReader();l.push(s.locked,await r.read(),await r.read(),await r.read(),await r.closed,r.releaseLock(),s.locked);return l})()
=> [true,{"value":"a","done":false},{"value":"b","done":false},{"value":"undef","done":true},"undef","undef",false]
(async function(){var n=0,s=new ReadableStream({pull:function(c){n++;if(n>3)c.close();else c.enqueue(n)},cancel:function(w){n='c'+w}});var r=s.getReader(),a=await r.read(),b=await r.cancel('why');return [a,b,n]})()
=> [{"value":1,"done":false},"undef","cwhy"]
(async function(){var s=new ReadableStream({start:function(c){c.error(new Error('bad'))}});return s.getReader().read()})()
=> REJECT THROW Error: bad
(async function(){var n,s=new ReadableStream({cancel:function(w){n=w}});return [await s.cancel('q'),n]})()
=> ["undef","q"]
(async function(){var s=new ReadableStream({start:function(c){c.enqueue(1)}});s.getReader();return [X(function(){return s.getReader()}),X(function(){return new ReadableStream().getReader({mode:'zz'})})]})()
=> ["THROW TypeError: ReadableStream is locked [ERR_INVALID_STATE]",{"_stream":{"_state":"readable","_closeRequested":false,"_queue":[],"_queueTotalSize":0,"_readRequests":[],"_storedError":"undef","_reader":{"_stream":{"_state":"readable","_closeRequested":false,"_queue":[],"_queueTotalSize":0,"_readRequests":[],"_storedError":"undef","_reader":{"_stream":"..."},"_pulling":false,"_pullAgain":false,"_started":true,"_highWaterMark":1,"_sizeAlgorithm":"[fn defaultSize]","_controller":{"_stream":"..."},"_pull":null,"_cancel":null}},"_pulling":false,"_pullAgain":false,"_started":true,"_highWaterMark":1,"_sizeAlgorithm":"[fn defaultSize]","_controller":{"_stream":{"_state":"readable","_closeRequested":false,"_queue":[],"_queueTotalSize":0,"_readRequests":[],"_storedError":"undef","_reader":{"_stream":"..."},"_pulling":false,"_pullAgain":false,"_started":true,"_highWaterMark":1,"_sizeAlgorithm":"[fn defaultSize]","_controller":{"_stream":"..."},"_pull":null,"_cancel":null}},"_pull":null,"_cancel":null}}]
~ 0 "THROW TypeError: This stream has already been locked for exclusive reading by another reader" | OPEN
~ 1 "THROW TypeError: First parameter has member 'mode' that 'zz' is not a valid enumeration value for ReadableStreamReaderMode" | OPEN
(async function(){var l=[],s=new WritableStream({start:function(){l.push('s')},write:function(c){l.push('w'+c)},close:function(){l.push('c')}}),w=s.getWriter();l.push(s.locked,await w.write('1'),await w.write('2'),await w.close(),await w.closed);return l})()
=> ["s","w1","w2","c",true,"undef","undef","undef","undef"]
(async function(){var l=[],s=new WritableStream({abort:function(r){l.push('a'+r)}}),w=s.getWriter();l.push(await w.ready,await w.abort('why'),w.releaseLock(),s.locked);return l})()
=> ["awhy","undef","undef","undef",false]
(async function(){var s=new WritableStream({write:function(){throw new Error('no')}}),w=s.getWriter();w.closed.catch(function(){});return w.write(1)})()
=> REJECT THROW TypeError: undefined is not an object (evaluating 'w.closed.catch')
~ * REJECT THROW Error: no | OPEN
(async function(){var t=new TransformStream({transform:function(c,k){k.enqueue(c+'!')},flush:function(k){k.enqueue('end')}}),w=t.writable.getWriter(),r=t.readable.getReader();w.write('a');w.close();return [await r.read(),await r.read(),await r.read()]})()
=> [{"value":"a!","done":false},{"value":"end","done":false},{"value":"undef","done":true}]
(async function(){var t=new TextEncoderStream(),w=t.writable.getWriter(),r=t.readable.getReader();w.write('hé');w.close();var a=await r.read(),b=await r.read();return [a,b,t.encoding]})()
=> [{"value":"Uint8Array(3):68c3a9","done":false},{"value":"undef","done":true},"undef"]
~ 2 "utf-8" | OPEN
(async function(){var t=new TextDecoderStream(),w=t.writable.getWriter(),r=t.readable.getReader();w.write(new Uint8Array([104,0xc3]));w.write(new Uint8Array([0xa9]));w.close();var a='',x;while(!(x=await r.read()).done)a+=x.value;return [a,t.encoding]})()
=> ["hé","undef"]
~ 1 "utf-8" | OPEN
(async function(){var o=[];for(var f of ['gzip','deflate','deflate-raw']){var t=new CompressionStream(f),w=t.writable.getWriter(),r=t.readable.getReader(),p=[],x;w.write(new Uint8Array([97,97,97,97,97,97]));w.close();while(!(x=await r.read()).done)p.push(Buffer.from(x.value));var z=Buffer.concat(p),u=new DecompressionStream(f),w2=u.writable.getWriter(),r2=u.readable.getReader(),q=[];w2.write(new Uint8Array(z));w2.close();while(!(x=await r2.read()).done)q.push(Buffer.from(x.value));o.push(f==='gzip'?z.subarray(10):z,Buffer.concat(q).toString())}return o})()
=> ["Buffer(13):4b4c040100f819e45a06000000","aaaaaa","Buffer(11):789c4b4c04010007fb0247","aaaaaa","Buffer(5):4b4c040100","aaaaaa"]
[X(function(){return new CompressionStream('zip')}),X(function(){return new DecompressionStream('zip')}),X(function(){return new CompressionStream()}),X(function(){return new TextDecoderStream('nope')})]
=> ["THROW TypeError: Unsupported compression format: zip","THROW TypeError: Unsupported decompression format: zip","THROW TypeError: Unsupported compression format: ","THROW RangeError: The \"nope\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]"]
(async function(){var s=new ReadableStream({start:function(c){c.enqueue('p');c.enqueue('q');c.close()}}),l=[];for await(var x of s)l.push(x);return l})()
=> REJECT THROW TypeError: undefined is not a function (near '...x of s...')
~ * ["p","q"] | OPEN
(async function(){var s=new ReadableStream({start:function(c){c.enqueue('p');c.close()}}),t=s.tee();return [await t[0].getReader().read(),await t[1].getReader().read()]})()
=> REJECT THROW TypeError: s.tee is not a function. (In 's.tee()', 's.tee' is undefined)
~ * [{"value":"p","done":false},{"value":"p","done":false}] | OPEN
(async function(){var k,l=[],s=new ReadableStream({start:function(c){k=c}});var a=s.getReader().read();return [k.enqueue('z'),await a,k.close(),X(function(){return k.enqueue('y')}),X(function(){return k.close()})]})()
=> ["undef",{"value":"z","done":false},"undef","THROW TypeError: ReadableStream is closed [ERR_INVALID_STATE]","THROW TypeError: ReadableStream is closed [ERR_INVALID_STATE]"]
~ 3 "THROW TypeError: The stream is not in a state that permits enqueue" | OPEN
~ 4 "THROW TypeError: The stream is not in a state that permits close" | OPEN
(async function(){var s=new ReadableStream({start:function(c){this.c=c}});s._close();return [(await s.getReader().read())]})()
=> [{"value":"undef","done":true}]
(async function(){var s=new ReadableStream({});s._error(new Error('inner'));return s.getReader().read()})()
=> REJECT THROW Error: inner
[X(function(){return new ReadableStream()._callPullIfNeeded()}),X(function(){var p=new ReadableStream()._cancelSteps('q');return typeof p})]
=> ["undef","object"]
[X(function(){return typeof new WritableStream()._enqueue('q')}),X(function(){return typeof new WritableStream()._advanceQueue()}),X(function(){return typeof new WritableStream()._error(new Error('q'))})]
=> ["object","undefined","undefined"]
[new CryptoKey instanceof CryptoKey]
=> THROW TypeError: undefined is not an object (evaluating 'usages.slice')
~ * THROW TypeError: undefined is not an object (evaluating 'C.kHandle') | OPEN
(async function(){var k=await crypto.subtle.generateKey({name:'HMAC',hash:'SHA-256'},true,['sign']);return [String(k.toString()),k instanceof CryptoKey,k.type,k.extractable,k.usages,k.algorithm]})()
=> ["[object CryptoKey]",true,"secret",true,["sign"],{"name":"HMAC","length":256}]
~ 5 {"name":"HMAC","length":512,"hash":{"name":"SHA-256"}} | OPEN
[X(function(){return new CryptoKey()}),X(function(){return CryptoKey()})]
=> ["THROW TypeError: undefined is not an object (evaluating 'usages.slice')","THROW TypeError: Properties can only be defined on Objects."]
~ 0 "THROW TypeError: Illegal constructor [ERR_ILLEGAL_CONSTRUCTOR]" | OPEN
~ 1 "THROW TypeError: Illegal constructor [ERR_ILLEGAL_CONSTRUCTOR]" | OPEN
[X(function(){return new XMLHttpRequest().readyState}),X(function(){return typeof XMLHttpRequest.getDefaultCookieJar()}),X(function(){return XMLHttpRequest.setDefaultCookieJar(null)}),X(function(){return XMLHttpRequest.getDefaultCookieJar()})]
=> [0,"undefined","undef","undef"]
~ 1 "object" | OPEN
~ 3 null | OPEN
(function(){var o={getCookieStringSync:function(){return ''},setCookieSync:function(){}},a=XMLHttpRequest.getDefaultCookieJar(),r=XMLHttpRequest.setDefaultCookieJar(o),b=XMLHttpRequest.getDefaultCookieJar()===o;XMLHttpRequest.setDefaultCookieJar(a);return [r,b,XMLHttpRequest.getDefaultCookieJar()===a,new XMLHttpRequest().cookieJar===a]})()
=> ["undef",true,true,true]
]=====])
section("help", [=====[]=====], [=====[)
[_arrayLikeToArray([1,2,3],2),_arrayLikeToArray('abc'),_arrayLikeToArray([1],5),_unsupportedIterableToArray('ab'),_unsupportedIterableToArray(new Set([1,2])),_unsupportedIterableToArray(new Map([[1,2]])),_unsupportedIterableToArray({}),_unsupportedIterableToArray(),_unsupportedIterableToArray(new Uint8Array([4,5])),_unsupportedIterableToArray([1,2,3],2)]
=> [[1,2],["a","b","c"],[1],["a","b"],[1,2],[[1,2]],"undef","undef",[4,5],"undef"]
[_toPrimitive('5'),_toPrimitive({toString:function(){return 'q'}},'string'),_toPrimitive({valueOf:function(){return 7}}),_toPrimitive(null),_toPropertyKey('a'),_toPropertyKey(5),_toPropertyKey({toString:function(){return 'k'}}),typeof _toPropertyKey(Symbol('x')),X(function(){return _toPrimitive({[Symbol.toPrimitive]:function(){return {}}},'string')})]
=> ["5","q",7,null,"a","5","k","symbol","THROW TypeError: @@toPrimitive must return a primitive value."]
[_extends({a:1},{b:2},{a:3}),_extends({}),X(function(){return _extends()}),_extends({},null,{q:1}),_extends({a:1},'xy')]
=> [{"a":3,"b":2},{},"THROW TypeError: Object.assign requires that input parameter not be null or undefined",{"q":1},{"0":"x","1":"y","a":1}]
~ 2 {} | OPEN
(function(){function A(){}var r=_createClass(A,[{key:'m',value:function(){return 4}},{key:'g',get:function(){return 5}}],[{key:'s',value:function(){return 6}}]);var o=new A();return [r===A,o.m(),o.g,A.s(),Object.keys(A.prototype),Object.getOwnPropertyDescriptor(A,'prototype').writable]})()
=> [true,4,5,6,[],false]
(function(){var o={};var r=_defineProperties(o,[{key:'a',value:1},{key:'b',value:2,enumerable:true,writable:true}]);var d=Object.getOwnPropertyDescriptor(o,'a');return [r,d.writable,d.enumerable,d.configurable,Object.keys(o),o.b]})()
=> ["undef",true,false,true,["b"],2]
(function(){var l=[],i=_createForOfIteratorHelperLoose(new Set([1,2])),s;while(!(s=i()).done)l.push(s.value);i=_createForOfIteratorHelperLoose('ab');while(!(s=i()).done)l.push(s.value);i=_createForOfIteratorHelperLoose({length:2,0:'x',1:'y'},true);while(!(s=i()).done)l.push(s.value);return [l,X(function(){return _createForOfIteratorHelperLoose({})}),X(function(){return _createForOfIteratorHelperLoose(5)})]})()
=> [[1,2,"a","b","x","y"],"THROW TypeError: Invalid attempt to iterate non-iterable instance.\nIn order to be iterable, non-array objects must have a [Symbol.iterator]() method.","THROW TypeError: Invalid attempt to iterate non-iterable instance.\nIn order to be iterable, non-array objects must have a [Symbol.iterator]() method."]
X(function(){return _readOnlyError('zz')})
=> "THROW TypeError: \"zz\" is read-only"
X(function(){return _readOnlyError()})
=> "THROW TypeError: \"undefined\" is read-only"
_asyncToGenerator(function*(a){var b=yield Promise.resolve(a+1);return b*2})(4)
=> 10
_asyncToGenerator(function*(){yield Promise.reject(new Error('in'))})()
=> REJECT THROW Error: in
new Promise(function(ok,no){var g=(function*(){return yield 5})();asyncGeneratorStep(g,function(v){ok(['done',v])},no,function(v){asyncGeneratorStep(g,ok,no,isNaN,isNaN,'next',v*2)},no,'next')})
=> 10
(function(){var o={};var r=_regeneratorDefine2(o,'k',5);var p={};_regeneratorDefine2(p,'z',6,true);return [r,o,Object.getOwnPropertyDescriptor(p,'z')]})()
=> ["undef",{"k":5},{"value":6,"writable":false,"enumerable":false,"configurable":false}]
(function(){var R=_regenerator(),f=R.m(function a(){return R.w(function(c){while(1)switch(c.n){case 0:c.n=1;return 1;case 1:c.n=2;return c.v+1;case 2:return c.a(2,'end')}},a)});var i=f();return [Object.keys(R).sort(),i.next(),i.next(10),i.next(),i.next()]})()
=> [["m","w"],{"value":1,"done":false},{"value":11,"done":false},{"value":"end","done":true},{"value":"undef","done":true}]
[require===require,X(function(){return require('fs')===fs}),X(function(){return require('nope_x')}),X(function(){return require()}),X(function(){return require('')}),X(function(){return require('node:path')===path})]
=> [true,true,"THROW Error: Cannot find module 'nope_x'","THROW TypeError: require: module ID must be a string","THROW Error: Cannot find module ''",true]
[require.isBuiltin('fs'),require.isBuiltin('node:fs'),require.isBuiltin('zz'),require.isBuiltin(),require.isBuiltin('form-data'),require.isBuiltin('bun:ffi'),require.resolve('fs'),require.resolve('node:fs'),X(function(){return require.resolve('zzz')}),X(function(){return require.resolve()}),require.resolve.paths('fs'),Array.isArray(require.resolve.paths('zz')),X(function(){return require.resolve.paths(5)})]
=> [true,true,false,false,false,true,"fs","node:fs","THROW Error: Cannot find module 'zzz'","THROW TypeError: require.resolve: module ID must be a string",null,true,"THROW TypeError: require.resolve.paths: module ID must be a string"]
~ 4 true | OPEN
~ 9 "THROW Error: Cannot find module 'undefined'" | OPEN
[require.register('cb_r1',{v:1}),require('cb_r1').v,require._isPreloaded('cb_r1'),require._isPreloaded('cb_none'),require.preload('cb_p1','module.exports={q:__filename,w:typeof exports,z:this===module.exports}'),require._isPreloaded('cb_p1'),require('cb_p1'),require._load('cb_p1').q,require('cb_p1')===require('cb_p1'),X(function(){return require.register()}),X(function(){return require.preload('x')}),X(function(){return require._load('cb_zz')}),X(function(){return require.register('cb_r2')}),X(function(){return require('cb_r2')})]
=> ["undef",1,false,false,true,true,{"q":"cb_p1","w":"object","z":true},"cb_p1",true,"undef","THROW TypeError: require.preload: code must be a string","THROW Error: Cannot find module 'cb_zz'","undef","undef"]
~ 2 true | OPEN
~ 10 true | OPEN
(function(){var a=require.getBaseDir(),r=[typeof a];r.push(require.setBaseDir(D),require.getBaseDir());fs.writeFileSync(D+'/m1.js','exports.v=7;exports.f=__filename;exports.d=__dirname');fs.writeFileSync(D+'/m2.json','{"j":1}');r.push(X(function(){return require('./m1')}),X(function(){return require('./m2.json')}),X(function(){return require('./m2')}),X(function(){return require.resolve('./m1')}));r.push(require.setBaseDir(a),require.getBaseDir()===a,X(function(){return require.setBaseDir()}),X(function(){return require.setBaseDir(5)}));require.setBaseDir(a);return r})()
=> ["string","undef","<D>",{"v":7,"f":"<D>/m1.js","d":"<D>"},{"j":1},{"j":1},"<D>/m1.js","undef",true,"undef","undef"]
(function(){var r=[require._getEntryDir()];r.push(require._pushEntryDir('/q/w'),require._getEntryDir(),require._pushEntryDir('/e'),require._getEntryDir(),require._popEntryDir(),require._getEntryDir(),require._popEntryDir(),require._popEntryDir(),X(function(){return require._pushEntryDir()}),require._getEntryDir());require._popEntryDir();return r})()
=> ["undef",true,"/q/w",true,"/e","undef","/q/w","undef","undef",false,"undef"]
~ 9 true | OPEN
~ 10 "undefined" | OPEN
(function(){var m=require.main;var r=[require._setMain(),require._setMain('x',{id:'x'}),require.main&&require.main.id];return r})()
=> [true,false,"undef"]
~ 0 false | OPEN
~ 1 true | OPEN
~ 2 "x" | OPEN
(function(){var M=require('module'),q=M.createRequire(D+'/a.js');fs.writeFileSync(D+'/b1.js','module.exports="B"');return [typeof q,q('./b1'),q('fs')===fs,q.resolve('./b1'),M.isBuiltin('fs'),M.isBuiltin('node:os'),M.isBuiltin('zz'),M.wrap('1+1'),X(function(){return M.createRequire()}),X(function(){return M.createRequire('rel')}),X(function(){return M.createRequire(new URL('file://'+D+'/a.js'))('./b1')}),Array.isArray(M.builtinModules)]})()
=> ["function","B",true,"<D>/b1.js",true,true,false,"(function(exports, require, module, __filename, __dirname) { 1+1\n});","THROW TypeError: createRequire: filename must be a string","[fn localRequire]","THROW TypeError: createRequire: filename must be a string",true]
~ 8 "THROW TypeError: The argument 'filename' must be a file URL object, file URL string, or absolute path string. Received undefined [ERR_INVALID_ARG_VALUE]" | OPEN
~ 9 "THROW TypeError: The argument 'filename' must be a file URL object, file URL string, or absolute path string. Received 'rel' [ERR_INVALID_ARG_VALUE]" | OPEN
~ 10 "B" | OPEN
(function(){var n=__node_internal;return [n.isThenable(Promise.resolve()),n.isThenable({then:1}),n.received([1]),n.received('a'.repeat(40)),n.received(Symbol('q')),n.received(-0),n.received(NaN),n.errInvalidArgType('a',['string','number'],null),n.errInvalidArgType('a.b','string',1),n.errMissingArgs('a','b','c'),n.errMissingArgs(),n.errOutOfRange('q','an integer',1.5),n.errOutOfRange('q',undefined,'z')]})()
=> [true,false,"an instance of Array","type string ('aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa')","type symbol (Symbol(q))","type number (0)","type number (NaN)","THROW TypeError: The \"a\" argument must be of type string,number. Received null [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"a.b\" argument must be of type string. Received type number (1) [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"a\" argument must be specified [ERR_MISSING_ARGS]","THROW TypeError: The \"undefined\" argument must be specified [ERR_MISSING_ARGS]","THROW RangeError: The value of \"q\" is out of range. It must be an integer. Received 1.5 [ERR_OUT_OF_RANGE]","THROW RangeError: The value of \"q\" is out of range. It must be undefined. Received 'z' [ERR_OUT_OF_RANGE]"]
~ 12 "THROW RangeError: The value of \"q\" is out of range. It must be undefined. Received z [ERR_OUT_OF_RANGE]" | OPEN
(function(){var n=__node_internal,e=new Error('q'),r=X(function(){return n.defineErrorCode(e,'CODE_X')});return [r===e,e.code,Object.keys(e),X(function(){return n.defineErrorCode()}),X(function(){return n.defineErrorCode({},'A')})]})()
=> [true,"CODE_X",[],"undef",{}]
~ 3 "THROW TypeError: Properties can only be defined on Objects." | OPEN
(function(){var u=require('internal/net_utils'),e=new Error('q');return [u.badPort(70000),u.badPort(),u.copyOwn({a:1}),u.copyOwn(),u.copyOwn(null),u.copyOwn('ab'),u.invalidArgType('n','string',5),u.invalidArgType('n','string',null),u.makeRangeError('C','m'),u.makeTypeError('C','m'),u.makeTypeError('m'),u.missingArgs('a'),u.missingArgs(),u.setErrorCode(e,'CC')===e,e.code]})()
=> ["THROW RangeError: Port should be >= 0 and < 65536. Received 70000 [ERR_SOCKET_BAD_PORT]","THROW RangeError: Port should be >= 0 and < 65536. Received undefined [ERR_SOCKET_BAD_PORT]",{"a":1},{},{},{"0":"a","1":"b"},"THROW TypeError: The \"n\" argument must be of type string. Received type number [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"n\" argument must be of type string. Received type null [ERR_INVALID_ARG_TYPE]","THROW RangeError: m [C]","THROW TypeError: m [C]","THROW TypeError:  [m]","THROW TypeError: a [ERR_MISSING_ARGS]","THROW TypeError: The \"options\" or \"port\" argument must be specified [ERR_MISSING_ARGS]",false,"CC"]
~ 12 "THROW TypeError: undefined [ERR_MISSING_ARGS]" | OPEN
(function(){var u=require('internal/net_utils');return [u.normalizeFamily(4),u.normalizeFamily(6),u.normalizeFamily(0),u.normalizeFamily(undefined),X(function(){return u.normalizeFamily('4')}),X(function(){return u.normalizeFamily(5)}),X(function(){return u.normalizeFamily(null)}),u.normalizePort(80),X(function(){return u.normalizePort('a')}),X(function(){return u.normalizePort(-1)}),u.normalizePort(),u.typeName(1),u.typeName(null),u.typeName([]),u.typeName(5n),u.typeName(Symbol()),u.typeName(),u.validateFunction(isNaN,'q'),X(function(){return u.validateFunction(null,'q')}),X(function(){return u.validateFunction()})]})()
=> THROW TypeError: The "port" argument must be of type number. Received type undefined [ERR_INVALID_ARG_TYPE]
(function(){var u=require('internal/http_lookup');return [u.getHostname({hostname:'a'}),u.getHostname({host:'b:8'}),u.getHostname({}),X(function(){return u.getHostname()}),u.getHostname({host:'[::1]:80'}),u.replaceHostInOptions({host:'a:80'},'1.2.3.4'),u.replaceHostInOptions({},'1.2.3.4'),u.replaceHostInUrl('http://a/b','9.9.9.9'),u.replaceHostInUrl('http://a:8/b','::2'),X(function(){return u.replaceHostInUrl('nope','1.1.1.1')}),X(function(){return u.replaceHostInUrl()})]})()
=> ["a","b:8",null,null,"[::1]:80",{"host":"1.2.3.4:80"},{},"http://9.9.9.9/b","http://[::2]:8/b","nope","undef"]
(function(){var u=require('internal/lookup');return [u.isIP('1.2.3.4'),u.isIP('::1'),u.isIP('a'),u.isIP(),u.isIP('1.2.3'),typeof u.lookupSymbol]})()
=> [4,6,0,0,0,"symbol"]
CB(function(cb){require('internal/lookup').defaultLookup('127.0.0.1',{},cb)})
=> ["undef","127.0.0.1",4]
CB(function(cb){require('internal/lookup').defaultLookup('localhost',{family:4},cb)})
=> ["undef","127.0.0.1",4]
CB(function(cb){require('internal/lookup').defaultLookup('127.0.0.1',{all:true},cb)})
=> ["undef",[{"address":"127.0.0.1","family":4}]]
~ * ["undef",[{"address":"127.0.0.1","family":4}],"undef"] | OPEN
X(function(){return require('internal/lookup').defaultLookup('a')})
=> "THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]"
~ * "undef" | OPEN
CB(function(cb){var r=require('internal/lookup').resolveHost('h.test',{family:4,lookup:function(h,o,c){c(null,'5.6.7.8',4)}},cb);if(r&&r.then)r.then(function(v){cb('promise',v)},function(e){cb('rej',e)})})
=> [null,"5.6.7.8",4]
CB(function(cb){var r=require('internal/lookup').resolveHost('1.1.1.1',{},cb);if(r&&r.then)r.then(function(v){cb('promise',v)},function(e){cb('rej',e)})})
=> [null,"1.1.1.1",4]
]=====])
section("formdata", [=====[var F=require('form-data');function NF(){var f=new F();f.setBoundary('BB');return f}]=====], [=====[)
(function(){var f=NF();return [f.append('a','b'),f.append('n',5),f.append('u',Buffer.from('zz'),{filename:'q.txt',contentType:'x/y'}),f.getBuffer().toString(),f.getLengthSync(),f.hasKnownLength(),f.getHeaders(),f.getBoundary(),f.toString()]})()
=> ["undef","undef","undef","--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nb\r\n--BB\r\nContent-Disposition: form-data; name=\"n\"\r\n\r\n5\r\n--BB\r\nContent-Disposition: form-data; name=\"u\"; filename=\"q.txt\"\r\nContent-Type: x/y\r\n\r\nzz\r\n--BB--\r\n",205,true,{"content-type":"multipart/form-data; boundary=BB"},"BB","[object FormData]"]
CB(function(cb){var f=NF();f.append('a','b');f.getLength(cb)})
=> [null,61]
CB(function(cb){NF().getLength(cb)})
=> [null,0]
[NF().getLengthSync(),NF().getBuffer().toString(),NF().hasKnownLength(),NF()._lastBoundary(),new F()._generateBoundary(),/^-+[0-9a-f]+$/.test(new F().getBoundary()),NF().getHeaders({A:'1','Content-Type':'z'})]
=> [0,"--BB--\r\n",true,"--BB--\r\n","undef",true,{"content-type":"z","a":"1"}]
~ 1 "" | OPEN
[NF()._multiPartHeader('a','b',{}),NF()._multiPartHeader('f',Buffer.from('q'),{filename:'a.png',knownLength:9}),NF()._multiPartHeader('f','q',{header:{'X-B':['1','2'],'Z':null}}),NF()._getContentDisposition('v',{filename:'q'}),NF()._getContentType('v',{contentType:'c'}),NF()._getContentType('v',{filename:'a.css'})]
=> ["--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n","--BB\r\nContent-Disposition: form-data; name=\"f\"; filename=\"a.png\"\r\nContent-Type: image/png\r\n\r\n","--BB\r\nContent-Disposition: form-data; name=\"f\"\r\nX-B: 1; 2\r\n\r\n","filename=\"q\"","c",null]
(function(){var f=NF();var r=[f._trackLength('a: b','cd',{}),f.getLengthSync()];r.push(f._trackLength('h',Buffer.from('xyz'),{knownLength:10}),f.getLengthSync());return r})()
=> ["undef",8,"undef",21]
CB(function(cb){NF()._lengthRetriever('abc',cb)})
=> ["Unknown stream"]
CB(function(cb){NF()._lengthRetriever(Buffer.from('ab'),cb)})
=> ["Unknown stream"]
(function(){fs.writeFileSync(D+'/lr.txt','12345');return CB(function(cb){NF()._lengthRetriever(fs.createReadStream(D+'/lr.txt'),cb)})})()
=> [null,5]
(function(){fs.writeFileSync(D+'/lr.txt','12345');return CB(function(cb){NF()._lengthRetriever(fs.createReadStream(D+'/lr.txt',{start:1,end:3}),cb)})})()
=> [null,5]
~ 1 3 | OPEN
(async function(){var f=NF(),l=[];f.append('a','b');f.append('c',Buffer.from('d'));f.on('data',function(c){l.push(Buffer.isBuffer(c)?'B'+c.toString():'S'+c)});f.on('end',function(){l.push('END')});await new Promise(function(ok){setTimeout(ok,60)});return l.join('')})()
=> ""
~ * "B--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nBbB\r\nB--BB\r\nContent-Disposition: form-data; name=\"c\"\r\nContent-Type: application/octet-stream\r\n\r\nBdB\r\nB--BB--\r\nEND" | OPEN
(async function(){var f=NF(),P=require('stream').PassThrough,p=new P(),s='';f.append('a','b');fs.writeFileSync(D+'/fd.txt','file!');f.append('q',fs.createReadStream(D+'/fd.txt'));p.on('data',function(c){s+=c});var r=f.pipe(p);await on(p,'end');return [r===p,s]})()
=> [true,"--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nb\r\n--BB\r\nContent-Disposition: form-data; name=\"q\"; filename=\"fd.txt\"\r\nContent-Type: text/plain\r\n\r\nfile!\r\n--BB--\r\n"]
(function(){fs.writeFileSync(D+'/fd.txt','file!');var f=NF();f.append('q',fs.createReadStream(D+'/fd.txt'));return [f.hasKnownLength(),X(function(){return f.getLengthSync()}),X(function(){return f.getBuffer().toString()})]})()
=> [false,"THROW Error: Cannot calculate proper length in synchronous way.","THROW Error: Cannot get buffer from FormData with stream values"]
~ 2 "THROW Error: form-data: getBuffer() cannot hold a stream part; pipe() or submit() the form" | OPEN
(function(){fs.writeFileSync(D+'/fd.txt','file!');return CB(function(cb){var f=NF();f.append('q',fs.createReadStream(D+'/fd.txt'));f.getLength(cb)})})()
=> [null,110]
(function(){var f=NF();f.append('a','b');return [typeof f.pause(),typeof f.resume(),f.readable,typeof f.submit]})()
=> ["object","object",true,"function"]
(async function(){var f=NF();setTimeout(function(){f._error(new Error('ee'))},3);var r=await on(f,'error');return r})()
=> ["THROW Error: ee"]
~ * TIMEOUT | OPEN
(function(){var f=NF();f.append('a','b');return [X(function(){return typeof f._ensureStarted()}),X(function(){return typeof f._read()})]})()
=> ["undefined","undefined"]
~ 0 "THROW Error: The _ensureStarted method is not implemented [ERR_METHOD_NOT_IMPLEMENTED]" | OPEN
[X(function(){return NF().append()}),X(function(){return NF().append('a')}),X(function(){return NF().append('a',[1])}),X(function(){return NF().append('a','b','f.txt')}),X(function(){return new F({maxDataSize:5}).maxDataSize}),X(function(){return NF().setBoundary()}),X(function(){return NF().submit()}),X(function(){return F().getBoundary().length})]
=> ["undef","undef","THROW Error: Arrays are not supported.","undef",5,"THROW TypeError: FormData boundary must be a string",{"path":"/","host":"localhost","method":"post","finished":false,"writableEnded":false,"writableFinished":false,"reusedSocket":false,"socket":{"remoteAddress":"localhost","remotePort":80,"localAddress":"0.0.0.0","localPort":0,"remoteFamily":"IPv4","encrypted":false},"on":"[fn ]","once":"[fn ]","setHeader":"[fn ]","getHeader":"[fn ]","removeHeader":"[fn ]","getRawHeaderNames":"[fn ]","setTimeout":"[fn ]","flushHeaders":"[fn ]","write":"[fn ]","end":"[fn ]","abort":"[fn ]","destroy":"[fn ]"},50]
~ 6 "[emitter]" | OPEN
(function(){var f=require('form-data')(),g=require('node:form-data')();f.append('x','1');g.append('x','1');return [f instanceof F,g instanceof F,f.getBuffer().length===g.getBuffer().length]})()
=> [true,true,true]
(async function(){var h=http.createServer(function(q,s){var b='';q.on('data',function(c){b+=c});q.on('end',function(){s.end(q.method+' '+q.url+' '+q.headers['content-type']+' '+b.length+' '+q.headers['content-length'])})});await new Promise(function(ok){h.listen(0,'127.0.0.1',ok)});var f=NF();f.append('a','b');var r=await CB(function(cb){f.submit({host:'127.0.0.1',port:h.address().port,path:'/up'},cb)}),t='';r[1].on('data',function(c){t+=c});await on(r[1],'end');h.close();return [r[0],r[1].statusCode,t]})()
=> [null,200,"POST /up multipart/form-data; boundary=BB 61 undefined"]
~ 2 "POST /up multipart/form-data; boundary=BB 61 61" | OPEN
]=====])
section("stream", [=====[var S=require('stream');function wait(n){return new Promise(function(ok){setTimeout(ok,n)})}]=====], [=====[)
(async function(){var l=[],r=new S.Readable({read:function(){}});r.push('a');r.push('b');r.push(null);r.on('data',function(c){l.push(c)});r.on('end',function(){l.push('end')});r.on('close',function(){l.push('close')});await wait(20);return [l,r.readableEnded,r.destroyed,r.readable]})()
=> [["a","b","end"],"undef","undef",false]
~ 0 ["Buffer(1):61","Buffer(1):62","end","close"] | OPEN
~ 1 true | OPEN
~ 2 true | OPEN
(async function(){var l=[],r=S.Readable.from(['x','y']);for await(var c of r)l.push(c);return l})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['x','y'])', 'S.Readable.from' is undefined)
~ * ["x","y"] | OPEN
(async function(){var r=new S.Readable({read:function(){this.push(this.n?null:'q');this.n=1},encoding:'utf8'});await on(r,'readable');return [r.read(),r.readableFlowing,r.readableLength]})()
=> ["q","undef","undef"]
~ 1 false | OPEN
~ 2 0 | OPEN
(async function(){var l=[],w=new S.Writable({write:function(c,e,cb){l.push(c.toString(),e);cb()},final:function(cb){l.push('F');cb()}});var a=w.write('a'),b=w.write(Buffer.from('b'));w.end('c','utf8',function(){l.push('cb')});await on(w,'finish');await wait(5);return [a,b,l,w.writableEnded,w.writableFinished,w.writable]})()
=> [true,true,["a","buffer","b","utf8","c","buffer","F","cb"],"undef","undef",false]
~ 2 ["a","buffer","b","buffer","c","buffer","F","cb"] | OPEN
~ 3 true | OPEN
~ 4 true | OPEN
(async function(){var l=[],w=new S.Writable({highWaterMark:3,write:function(c,e,cb){setTimeout(cb,2)}});w.on('drain',function(){l.push('drain')});l.push(w.write('ab'),w.write('cd'),w.writableLength,w.writableHighWaterMark);await wait(20);return l})()
=> [true,false,"undef","undef","drain"]
~ 2 4 | OPEN
~ 3 3 | OPEN
(async function(){var l=[],t=new S.Transform({transform:function(c,e,cb){this.push(c.toString().toUpperCase());cb(null,'-')},flush:function(cb){this.push('Z');cb()}});t.on('data',function(c){l.push(c.toString())});t.write('a');t.end('b');await on(t,'end');return l})()
=> ["A","-","B","-","Z"]
(async function(){var p=new S.PassThrough(),l=[];p.on('data',function(c){l.push(c)});p.write('a');p.end();await on(p,'end');return l})()
=> ["Buffer(1):61"]
(async function(){var o=[],d=new S.Duplex({read:function(){this.push('r');this.push(null)},write:function(c,e,cb){o.push(c.toString());cb()}});d.on('data',function(c){o.push('d'+c)});d.end('w');await wait(15);return [o.sort(),d.allowHalfOpen]})()
=> [["dr","w"],true]
(async function(){var l=[],r=S.Readable.from(['a','b']),w=new S.Writable({objectMode:true,write:function(c,e,cb){l.push(c);cb()}});var x=await CB(function(cb){S.pipeline(r,w,cb)});return [x,l]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['a','b'])', 'S.Readable.from' is undefined)
~ * [["undef","undef"],["a","b"]] | OPEN
(async function(){var l=[];var v=await S.promises.pipeline(S.Readable.from(['a','b']),new S.Transform({objectMode:true,transform:function(c,e,cb){cb(null,c+c)}}),new S.Writable({objectMode:true,write:function(c,e,cb){l.push(c);cb()}}));return [v,l]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['a','b'])', 'S.Readable.from' is undefined)
~ * ["undef",["aa","bb"]] | OPEN
S.promises.pipeline(new S.Readable({read:function(){this.destroy(new Error('rr'))}}),new S.PassThrough())
=> REJECT THROW Error: rr
(async function(){var p=new S.PassThrough();setTimeout(function(){p.end();p.resume()},2);return [await S.promises.finished(p)]})()
=> ["undef"]
(async function(){var p=new S.PassThrough();setTimeout(function(){p.destroy(new Error('dd'))},2);return S.promises.finished(p)})()
=> REJECT THROW Error: dd
(async function(){var p=new S.PassThrough();setTimeout(function(){p.end();p.resume()},2);return CB(function(cb){var r=S.finished(p,cb);if(typeof r!=='function')cb('notfn')})})()
=> ["undef"]
~ * [] | OPEN
(async function(){var p=new S.PassThrough();setTimeout(function(){p.destroy()},2);return CB(function(cb){S.finished(p,cb)})})()
=> ["THROW Error: Premature close [ERR_STREAM_PREMATURE_CLOSE]"]
(async function(){var p=new S.PassThrough(),e;p.on('error',function(x){e=x});S.destroy(p,new Error('q'));await wait(5);return [e,p.destroyed,S.isDestroyed(p),S.isErrored(p)]})()
=> ["THROW Error: q","undef",true,true]
~ 1 true | OPEN
(async function(){var a=new AbortController(),r=new S.Readable({read:function(){}}),e,x=S.addAbortSignal(a.signal,r);r.on('error',function(v){e=v});a.abort();await wait(5);return [x===r,e&&e.name,e&&e.code,r.destroyed]})()
=> [true,"AbortError",20,"undef"]
~ 2 "ABORT_ERR" | OPEN
~ 3 true | OPEN
[X(function(){return S.addAbortSignal('x',new S.PassThrough())}),X(function(){return S.addAbortSignal(new AbortController().signal,{})}),X(function(){return S.finished({},isNaN)}),X(function(){return S.finished(new S.PassThrough())}),X(function(){return S.pipeline(isNaN)}),X(function(){return S.pipeline(new S.PassThrough(),isNaN)})]
=> ["[emitter]",{},"THROW TypeError: The \"stream\" argument must be of type Stream. Received an instance of Object [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"streams\" argument must be specified [ERR_MISSING_ARGS]","THROW TypeError: The \"streams\" argument must be specified [ERR_MISSING_ARGS]"]
~ 0 "THROW TypeError: The \"signal\" argument must be an instance of AbortSignal. Received type string ('x') [ERR_INVALID_ARG_TYPE]" | OPEN
~ 1 "THROW TypeError: The \"stream\" argument must be an instance of ReadableStream, WritableStream, or Stream. Received an instance of Object [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The \"stream\" argument must be an instance of ReadableStream, WritableStream, or Stream. Received an instance of Object [ERR_INVALID_ARG_TYPE]" | OPEN
(async function(){var r=new S.Readable({read:function(){}}),w=new S.Writable({write:function(c,e,cb){cb()}});var a=[S.isReadable(r),S.isWritable(w),S.isErrored(r),S.isDisturbed(r),S.isDestroyed(r)];r.push('a');r.read();w.end();await wait(4);return [a,S.isDisturbed(r),S.isWritable(w),S.isReadable(w),S.isErrored(),S.isDisturbed()]})()
=> [[true,true,false,false,false],true,false,true,false,false]
[S.getDefaultHighWaterMark(false),S.getDefaultHighWaterMark(true),S.getDefaultHighWaterMark(),S.setDefaultHighWaterMark(false,S.getDefaultHighWaterMark(false)),S.setDefaultHighWaterMark(true,S.getDefaultHighWaterMark(true)),S.getDefaultHighWaterMark(false)]
=> [16384,16,16384,"undef","undef",16384]
(async function(){var w=S.Readable.toWeb(S.Readable.from([Buffer.from('a')])),g=w.getReader(),a=await g.read(),b=await g.read();return [w instanceof ReadableStream,a.done,Buffer.from(a.value).toString(),b.done]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from([Buffer.from('a')])', 'S.Readable.from' is undefined)
~ * [true,false,"a",true] | OPEN
(async function(){var r=S.Readable.fromWeb(new ReadableStream({start:function(c){c.enqueue('u');c.enqueue('v');c.close()}})),l=[];r.on('data',function(c){l.push(String(c))});await on(r,'end');return [r instanceof S.Readable,l]})()
=> [true,["u","v"]]
(async function(){var l=[],w=S.Writable.toWeb(new S.Writable({write:function(c,e,cb){l.push(String(c));cb()}})),g=w.getWriter();await g.write('m');await g.close();return [w instanceof WritableStream,l]})()
=> [true,["m"]]
(async function(){var s=new S(),t=new S.Stream(),l=[];t.on('data',isNaN);s.on('x',function(v){l.push(v)});s.emit('x',3);return [S===S.Stream,l,s instanceof EventEmitter,typeof s.pipe]})()
=> REJECT THROW TypeError: Object is not a constructor (evaluating 'new S()')
[X(function(){return typeof S.Readable()}),X(function(){return typeof S.Writable()}),X(function(){return S.Duplex() instanceof S.Readable}),X(function(){return new S.Duplex() instanceof S.Writable}),X(function(){return typeof S.Transform()}),X(function(){return typeof S.PassThrough()}),X(function(){return typeof S.Stream()}),Readable===S.Readable,Writable===S.Writable,Duplex===S.Duplex,Transform===S.Transform,PassThrough===S.PassThrough]
=> ["object","object",true,false,"object","object","undefined",true,true,true,true,true]
~ 3 true | OPEN
(async function(){var r=new Readable({read:function(){}});var w=new Writable({write:function(c,e,cb){cb()}});var d=new Duplex({read:function(){},write:function(c,e,cb){cb()}});var t=new Transform({transform:function(c,e,cb){cb(null,c)}});var p=new PassThrough();return [r.readableHighWaterMark,w.writableHighWaterMark,d.readableHighWaterMark,t.writableHighWaterMark,p.readableObjectMode,new Readable({objectMode:true}).readableHighWaterMark]})()
=> ["undef","undef","undef","undef","undef","undef"]
~ 0 16384 | OPEN
~ 1 16384 | OPEN
~ 2 16384 | OPEN
~ 3 16384 | OPEN
~ 4 false | OPEN
~ 5 16 | OPEN
(async function(){var r=new S.Readable();var e;r.on('error',function(x){e=x});r.read();await wait(4);return e})()
=> "undef"
~ * "THROW Error: The _read() method is not implemented [ERR_METHOD_NOT_IMPLEMENTED]" | OPEN
(async function(){var w=new S.Writable();var e;w.on('error',function(x){e=x});w.write('a');await wait(4);return e})()
=> "THROW Error: _write() is not implemented"
~ * REJECT THROW Error: The _write() method is not implemented [ERR_METHOD_NOT_IMPLEMENTED] | OPEN
(async function(){var w=new S.Writable({write:function(c,e,cb){cb()}});var e;w.on('error',function(x){e=x});w.end();w.write('a');await wait(4);return e})()
=> "THROW Error: write after end [ERR_STREAM_WRITE_AFTER_END]"
(async function(){var w=new S.Writable({write:function(c,e,cb){cb()}});return [X(function(){return w.write(5)}),X(function(){return w.write(null)}),X(function(){return w.write()})]})()
=> ["THROW TypeError: Invalid non-string/buffer chunk","THROW TypeError: May not write null values to stream","THROW TypeError: undefined is not an object (evaluating 'chunk.length')"]
~ 0 "THROW TypeError: The \"chunk\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 1 "THROW TypeError: May not write null values to stream [ERR_STREAM_NULL_VALUES]" | OPEN
~ 2 "THROW TypeError: The \"chunk\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
(async function(){var r=new S.Readable({read:function(){}}),e;r.on('error',function(x){e=x});r.push(null);var a=X(function(){return r.push('x')});r.read();await wait(4);return [a,e]})()
=> [false,"THROW Error: stream.push() after EOF"]
~ 1 "THROW Error: stream.push() after EOF [ERR_STREAM_PUSH_AFTER_EOF]" | OPEN
(async function(){var r=S.Readable.from(['a','b','c']),l=[];r.on('data',function(c){l.push(c);if(l.length===1){r.pause();setTimeout(function(){l.push('R');r.resume()},5)}});await on(r,'end');return [l,r.isPaused()]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['a','b','c'])', 'S.Readable.from' is undefined)
~ * [["a","R","b","c"],false] | OPEN
(async function(){var a=new S.PassThrough(),b=new S.PassThrough(),l=[];b.on('data',function(c){l.push(String(c))});a.pipe(b);a.write('1');await wait(5);a.unpipe(b);a.write('2');await wait(5);return l})()
=> ["1","2"]
~ * ["1"] | OPEN
(function(){var D1=require('string_decoder').StringDecoder,d=new D1('utf8'),e=new D1('base64'),h=new D1('hex'),u=new D1('utf16le');return [d.write(Buffer.from([0xe1,0xba])),d.write(Buffer.from([0xa1])),d.end(),d.write(Buffer.from([0xe1])),d.end(),e.write(Buffer.from('ab')),e.write(Buffer.from('c')),e.end(),h.write(Buffer.from('z')),h.end(Buffer.from('y')),u.write(Buffer.from([97])),u.write(Buffer.from([0])),u.end(),d.encoding,X(function(){return new D1('nope')}),X(function(){return new D1().encoding}),X(function(){return d.write(5)}),X(function(){return d.write('str')}),X(function(){return typeof D1('utf8')})]})()
=> ["","ạ","","","�","","YWJj","","7a","79","","a","","utf8","THROW TypeError: Unknown encoding: nope","utf8","THROW TypeError: First argument must be a Buffer or Uint8Array","THROW TypeError: First argument must be a Buffer or Uint8Array","THROW TypeError: undefined is not an object (evaluating 'this.encoding=normalizeEncoding(encoding)')"]
~ 16 "THROW TypeError: The \"buf\" argument must be an instance of Buffer, TypedArray, or DataView. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 17 "str" | OPEN
~ 18 "undefined" | OPEN
]=====])
section("zlib", [=====[var Z=require("zlib"),IN="hello hello hello hello",BI=Buffer.from(IN);function col(s,d){return new Promise(function(ok,no){var l=[];s.on("data",function(c){l.push(Buffer.from(c))});s.on("end",function(){ok(Buffer.concat(l))});s.on("error",no);s.end(d)})}]=====], [=====[)
(function(){var z=Z.deflateSync(IN),y=Z.deflateSync(BI);return [(function(b){return b})(z),z.equals(y),Z.inflateSync(z).toString(),Buffer.isBuffer(Z.inflateSync(z))]})()
=> ["Buffer(16):789ccb48cdc9c957c8402701680308b1",true,"hello hello hello hello",true]
CB(function(cb){Z.deflate(IN,function(e,z){if(e)return cb(e);Z.inflate(z,function(e2,y){cb(e,(function(b){return b})(z),e2,y)})})})
=> [null,"Buffer(16):789ccb48cdc9c957c8402701680308b1",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createDeflate(),IN),y=await col(Z.createInflate(),z);return [(function(b){return b})(z),y.toString()]})()
=> ["Buffer(16):789ccb48cdc9c957c8402701680308b1","hello hello hello hello"]
(async function(){var z=await col(new Z.Deflate(),IN),y=await col(new Z.Inflate(),z);return [(function(b){return b})(z),y.toString(),Object.prototype.toString.call(new Z.Deflate()),new Z.Deflate() instanceof Z.Deflate,typeof new Z.Inflate().flush]})()
=> ["Buffer(16):789ccb48cdc9c957c8402701680308b1","hello hello hello hello","[object Object]",true,"function"]
[X(function(){return Z.deflateSync()}),X(function(){return Z.deflateSync(5)}),X(function(){return Z.deflateSync(null)}),X(function(){return (function(b){return b})(Z.deflateSync(new Uint8Array([1,2])))}),X(function(){return Z.inflateSync(Buffer.from('junk junk'))}),X(function(){return Z.inflateSync(Buffer.alloc(0))}),X(function(){return Z.deflate(IN)}),X(function(){return Z.inflateSync(Z.deflateSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(10):789c6364020000060004","THROW Error: incorrect header check [Z_DATA_ERROR]","THROW Error: inflate failed [Z_BUF_ERROR]","THROW TypeError: Callback required","THROW Error: inflate failed [Z_BUF_ERROR]"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received null [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW Error: unexpected end of file [Z_BUF_ERROR]" | OPEN
~ 6 "THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 7 "THROW Error: unexpected end of file [Z_BUF_ERROR]" | OPEN
CB(function(cb){Z.inflate(Buffer.from('junk junk'),cb)})
=> ["THROW Error: incorrect header check [Z_DATA_ERROR]"]
(function(){var z=Z.deflateRawSync(IN),y=Z.deflateRawSync(BI);return [(function(b){return b})(z),z.equals(y),Z.inflateRawSync(z).toString(),Buffer.isBuffer(Z.inflateRawSync(z))]})()
=> ["Buffer(10):cb48cdc9c957c8402701",true,"hello hello hello hello",true]
CB(function(cb){Z.deflateRaw(IN,function(e,z){if(e)return cb(e);Z.inflateRaw(z,function(e2,y){cb(e,(function(b){return b})(z),e2,y)})})})
=> [null,"Buffer(10):cb48cdc9c957c8402701",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createDeflateRaw(),IN),y=await col(Z.createInflateRaw(),z);return [(function(b){return b})(z),y.toString()]})()
=> ["Buffer(10):cb48cdc9c957c8402701","hello hello hello hello"]
(async function(){var z=await col(new Z.DeflateRaw(),IN),y=await col(new Z.InflateRaw(),z);return [(function(b){return b})(z),y.toString(),Object.prototype.toString.call(new Z.DeflateRaw()),new Z.DeflateRaw() instanceof Z.DeflateRaw,typeof new Z.InflateRaw().flush]})()
=> ["Buffer(10):cb48cdc9c957c8402701","hello hello hello hello","[object Object]",true,"function"]
[X(function(){return Z.deflateRawSync()}),X(function(){return Z.deflateRawSync(5)}),X(function(){return Z.deflateRawSync(null)}),X(function(){return (function(b){return b})(Z.deflateRawSync(new Uint8Array([1,2])))}),X(function(){return Z.inflateRawSync(Buffer.from('junk junk'))}),X(function(){return Z.inflateRawSync(Buffer.alloc(0))}),X(function(){return Z.deflateRaw(IN)}),X(function(){return Z.inflateRawSync(Z.deflateRawSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(4):63640200","THROW Error: invalid distance too far back [Z_DATA_ERROR]","THROW Error: inflate failed [Z_BUF_ERROR]","THROW TypeError: Callback required","Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received null [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW Error: unexpected end of file [Z_BUF_ERROR]" | OPEN
~ 6 "THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
CB(function(cb){Z.inflateRaw(Buffer.from('junk junk'),cb)})
=> ["THROW Error: invalid distance too far back [Z_DATA_ERROR]"]
(function(){var z=Z.gzipSync(IN),y=Z.gzipSync(BI);return [(function(b){return b.subarray(10)})(z),z.equals(y),Z.gunzipSync(z).toString(),Buffer.isBuffer(Z.gunzipSync(z))]})()
=> ["Buffer(18):cb48cdc9c957c8402701e3513d8d17000000",true,"hello hello hello hello",true]
CB(function(cb){Z.gzip(IN,function(e,z){if(e)return cb(e);Z.gunzip(z,function(e2,y){cb(e,(function(b){return b.subarray(10)})(z),e2,y)})})})
=> [null,"Buffer(18):cb48cdc9c957c8402701e3513d8d17000000",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createGzip(),IN),y=await col(Z.createGunzip(),z);return [(function(b){return b.subarray(10)})(z),y.toString()]})()
=> ["Buffer(18):cb48cdc9c957c8402701e3513d8d17000000","hello hello hello hello"]
(async function(){var z=await col(new Z.Gzip(),IN),y=await col(new Z.Gunzip(),z);return [(function(b){return b.subarray(10)})(z),y.toString(),Object.prototype.toString.call(new Z.Gzip()),new Z.Gzip() instanceof Z.Gzip,typeof new Z.Gunzip().flush]})()
=> ["Buffer(18):cb48cdc9c957c8402701e3513d8d17000000","hello hello hello hello","[object Object]",true,"function"]
[X(function(){return Z.gzipSync()}),X(function(){return Z.gzipSync(5)}),X(function(){return Z.gzipSync(null)}),X(function(){return (function(b){return b.subarray(10)})(Z.gzipSync(new Uint8Array([1,2])))}),X(function(){return Z.gunzipSync(Buffer.from('junk junk'))}),X(function(){return Z.gunzipSync(Buffer.alloc(0))}),X(function(){return Z.gzip(IN)}),X(function(){return Z.gunzipSync(Z.gzipSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(12):636402009242ccb602000000","THROW Error: incorrect header check [Z_DATA_ERROR]","THROW Error: inflate failed [Z_BUF_ERROR]","THROW TypeError: Callback required","THROW Error: inflate failed [Z_BUF_ERROR]"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer. Received null [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW Error: unexpected end of file [Z_BUF_ERROR]" | OPEN
~ 6 "THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 7 "THROW Error: unexpected end of file [Z_BUF_ERROR]" | OPEN
CB(function(cb){Z.gunzip(Buffer.from('junk junk'),cb)})
=> ["THROW Error: incorrect header check [Z_DATA_ERROR]"]
(function(){var z=Z.brotliCompressSync(IN),y=Z.brotliCompressSync(BI);return [(function(b){return b})(z),z.equals(y),Z.brotliDecompressSync(z).toString(),Buffer.isBuffer(Z.brotliDecompressSync(z))]})()
=> ["Buffer(20):1b1600f88d946ede445586966c206f214f1ce038",true,"hello hello hello hello",true]
CB(function(cb){Z.brotliCompress(IN,function(e,z){if(e)return cb(e);Z.brotliDecompress(z,function(e2,y){cb(e,(function(b){return b})(z),e2,y)})})})
=> [null,"Buffer(20):1b1600f88d946ede445586966c206f214f1ce038",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createBrotliCompress(),IN),y=await col(Z.createBrotliDecompress(),z);return [(function(b){return b})(z),y.toString()]})()
=> ["Buffer(20):1b1600f88d946ede445586966c206f214f1ce038","hello hello hello hello"]
(async function(){var z=await col(new Z.BrotliCompress(),IN),y=await col(new Z.BrotliDecompress(),z);return [(function(b){return b})(z),y.toString(),Object.prototype.toString.call(new Z.BrotliCompress()),new Z.BrotliCompress() instanceof Z.BrotliCompress,typeof new Z.BrotliDecompress().flush]})()
=> ["Buffer(20):1b1600f88d946ede445586966c206f214f1ce038","hello hello hello hello","[object Object]",true,"undefined"]
~ 4 "function" | OPEN
[X(function(){return Z.brotliCompressSync()}),X(function(){return Z.brotliCompressSync(5)}),X(function(){return Z.brotliCompressSync(null)}),X(function(){return (function(b){return b})(Z.brotliCompressSync(new Uint8Array([1,2])))}),X(function(){return Z.brotliDecompressSync(Buffer.from('junk junk'))}),X(function(){return Z.brotliDecompressSync(Buffer.alloc(0))}),X(function(){return Z.brotliCompress(IN)}),X(function(){return Z.brotliDecompressSync(Z.brotliCompressSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(6):8b0080010203","THROW Error: Brotli decompression failed: _ERROR_FORMAT_CL_SPACE [ERR_BROTLI_DECOMPRESSION_FAILED]","THROW Error: Brotli decompression incomplete [ERR_BROTLI_DECOMPRESSION_FAILED]","THROW Error: Callback required","THROW Error: Brotli decompression incomplete [ERR_BROTLI_DECOMPRESSION_FAILED]"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]" | OPEN
CB(function(cb){Z.brotliDecompress(Buffer.from('junk junk'),cb)})
=> ["THROW Error: Brotli decompression failed: _ERROR_FORMAT_CL_SPACE [ERR_BROTLI_DECOMPRESSION_FAILED]"]
[Z.unzipSync(Z.gzipSync(IN)).toString(),Z.unzipSync(Z.deflateSync(IN)).toString(),X(function(){return Z.unzipSync(Buffer.from('junk'))}),X(function(){return Z.unzipSync(Z.deflateRawSync(IN)).toString()})]
=> ["hello hello hello hello","hello hello hello hello","THROW Error: incorrect header check [Z_DATA_ERROR]","THROW Error: incorrect header check [Z_DATA_ERROR]"]
CB(function(cb){Z.unzip(Z.gzipSync(IN),cb)})
=> [null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){return [(await col(Z.createUnzip(),Z.gzipSync(IN))).toString(),(await col(new Z.Unzip(),Z.deflateSync(IN))).toString()]})()
=> ["hello hello hello hello","hello hello hello hello"]
[Z.crc32('abc'),Z.crc32(Buffer.from('abc')),Z.crc32('c',Z.crc32('ab')),Z.crc32(''),X(function(){return Z.crc32()}),X(function(){return Z.crc32(5)}),X(function(){return Z.crc32('a','b')})]
=> [891568578,891568578,891568578,0,"THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.",3904355907]
~ 4 "THROW TypeError: The \"data\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW TypeError: The \"data\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 6 "THROW TypeError: The \"value\" argument must be of type number. Received type string ('b') [ERR_INVALID_ARG_TYPE]" | OPEN
[0,1,6,9,-1].map(function(l){return Z.deflateSync(IN,{level:l})})
=> ["Buffer(34):7801011700e8ff68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f680308b1","Buffer(16):7801cb48cdc9c957c8402701680308b1","Buffer(16):789ccb48cdc9c957c8402701680308b1","Buffer(16):78dacb48cdc9c957c8402701680308b1","Buffer(16):789ccb48cdc9c957c8402701680308b1"]
[X(function(){return Z.deflateSync(IN,{level:12})}),X(function(){return Z.deflateSync(IN,{windowBits:99})}),X(function(){return Z.deflateSync(IN,{memLevel:0})}),X(function(){return Z.deflateSync(IN,{strategy:2})}),X(function(){return Z.deflateSync(IN,{dictionary:Buffer.from('hello')})}),X(function(){return Z.inflateSync(Z.deflateSync(IN,{dictionary:Buffer.from('hello')}),{dictionary:Buffer.from('hello')}).toString()}),X(function(){return Z.inflateSync(Z.deflateSync(IN,{dictionary:Buffer.from('hello')}))})]
=> ["THROW RangeError: The \"level\" option is out of range.","THROW RangeError: The \"windowBits\" option is out of range.","THROW RangeError: The \"memLevel\" option is out of range.","Buffer(31):7801cb48cdc9c957c848cdc9c957c848cdc9c957c848cdc9c90700680308b1","Buffer(17):78bb062c0215cb00110a182400680308b1","hello hello hello hello","THROW Error: Dictionary needed but not provided [Z_NEED_DICT]"]
~ 0 "THROW RangeError: The value of \"options.level\" is out of range. It must be >= -1 and <= 9. Received 12 [ERR_OUT_OF_RANGE]" | OPEN
~ 1 "THROW RangeError: The value of \"options.windowBits\" is out of range. It must be >= 8 and <= 15. Received 99 [ERR_OUT_OF_RANGE]" | OPEN
~ 2 "THROW RangeError: The value of \"options.memLevel\" is out of range. It must be >= 1 and <= 9. Received 0 [ERR_OUT_OF_RANGE]" | OPEN
~ 6 "THROW Error: Missing dictionary [Z_NEED_DICT]" | OPEN
[X(function(){return Z.createGzip('a')}),X(function(){return typeof Z.createDeflate({level:99})}),X(function(){return typeof Z.Gzip()}),X(function(){return Z.gzipSync(IN).subarray(0,10)}),X(function(){return Z.brotliCompressSync(IN,{params:{[Z.constants.BROTLI_PARAM_QUALITY]:1}})})]
=> ["[emitter]","object","object","Buffer(10):1f8b0800000000000013","Buffer(27):0b0b8068656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f03"]
~ 0 "THROW TypeError: The \"options\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | OPEN
~ 1 "THROW RangeError: The value of \"options.level\" is out of range. It must be >= -1 and <= 9. Received 99 [ERR_OUT_OF_RANGE]" | OPEN
~ 3 "Buffer(10):1f8b0800000000000003" | OPEN
]=====])
section("crypto", [=====[var C=crypto;var K16=Buffer.alloc(16,7),IV=Buffer.alloc(16,9),K32=Buffer.alloc(32,5);var RP=C.generateKeyPairSync("rsa",{modulusLength:1024});]=====], [=====[)
[C.createHash('sha256').update('abc').digest('hex'),C.createHash('md5').update('a').update(Buffer.from('bc')).digest('base64'),C.createHash('sha1').update('616263','hex').digest('hex'),C.createHash('SHA512').update('').digest('hex'),C.createHash('sha384').digest('latin1').length,Buffer.isBuffer(C.createHash('md5').digest()),C.createHash('ripemd160').update('a').digest('hex')]
=> THROW Error: Digest method not supported
(function(){var h=C.createHash('md5').update('a'),k=h.copy();return [h.update('b').digest('hex'),k.digest('hex'),X(function(){return h.digest()}),X(function(){return h.update('q')}),X(function(){return h.copy()})]})()
=> ["187ef4436122d1cc2f40dc2b92f0eba0","0cc175b9c0f1b6a831c399e269772661","THROW Error: Digest already called","THROW Error: Digest already called","[emitter]"]
~ 2 "THROW Error: Digest already called [ERR_CRYPTO_HASH_FINALIZED]" | OPEN
~ 3 "THROW Error: Digest already called [ERR_CRYPTO_HASH_FINALIZED]" | OPEN
~ 4 "THROW Error: Digest already called [ERR_CRYPTO_HASH_FINALIZED]" | OPEN
[X(function(){return C.createHash('nope')}),X(function(){return C.createHash()}),X(function(){return C.createHash('md5').update()}),X(function(){return C.createHash('md5').update(5)}),X(function(){return new C.Hash('md5').update('a').digest('hex')}),X(function(){return C.Hash('md5').update('a').digest('hex')}),X(function(){return C.createHash('shake128',{outputLength:4}).update('a').digest('hex')}),X(function(){return C.createHash('sha512-256').update('a').digest('hex')}),X(function(){return C.createHash('sha3-256').update('a').digest('hex')})]
=> ["THROW Error: Digest method not supported","THROW TypeError: algorithm must be a string","[emitter]","[emitter]","0cc175b9c0f1b6a831c399e269772661","0cc175b9c0f1b6a831c399e269772661","85c8de88d28866bf0868090b3961162bf82392f690d9e4730910f4af7c6ab3ee","THROW Error: Digest method not supported","80084bf2fba02475726feb2cab2d8215eab14bc6bdd8bfb2c8151257032ecd8b"]
~ 1 "THROW TypeError: The \"algorithm\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The \"data\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 3 "THROW TypeError: The \"data\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 6 "85c8de88" | OPEN
~ 7 "455e518824bc0601f9fb858ff5c37d417d67c2f8e0df2babe4808858aea830f8" | OPEN
[X(function(){return C.hash('md5','abc')}),X(function(){return C.hash('sha256','abc','base64')}),X(function(){return C.hash('sha1',Buffer.from('abc'),'buffer')}),X(function(){return C.hash('nope','a')}),X(function(){return C.hash('md5')})]
=> ["900150983cd24fb0d6963f7d28e17f72","ungWv48Bz+pBQUDeXa4iI7ADYaOWF3qctBD/YfIAFa0=","Buffer(20):a9993e364706816aba3e25717850c26c9cd0d89d","THROW Error: Digest method not supported","d41d8cd98f00b204e9800998ecf8427e"]
~ 4 "THROW TypeError: The \"data\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
[C.createHmac('sha256','k').update('d').digest('hex'),C.createHmac('md5',Buffer.from('k')).update('d').digest('base64'),C.createHmac('sha512',C.createSecretKey(Buffer.from('k'))).update('d').digest('hex').slice(0,20),X(function(){return C.createHmac('nope','k')}),X(function(){return C.createHmac('md5')}),X(function(){return C.createHmac('md5',5)}),X(function(){return new C.Hmac('md5','k').update('d').digest('hex')}),X(function(){var h=C.createHmac('md5','k');h.digest();return h.digest('hex')})]
=> ["e7ea21c3bcb63a4da3ad78503168d36bdca0be622382ea60a108fad4e4966679","fzMO2zqE8xf3ykM9YDj/mg==","520b18b6132ed5f13207","THROW TypeError: Invalid digest: nope [ERR_CRYPTO_INVALID_DIGEST]","THROW TypeError: key must be provided","[emitter]","7f330edb3a84f317f7ca433d6038ff9a","THROW Error: Digest already called"]
~ 2 "75e6621bf12000a13d8d" | OPEN
~ 4 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 7 "" | OPEN
(function(){var c=C.createCipheriv('aes-128-cbc',K16,IV),a=c.update('hello','utf8','hex')+c.final('hex'),d=C.createDecipheriv('aes-128-cbc',K16,IV),b=d.update(a,'hex','utf8')+d.final('utf8');return [a,b,Object.prototype.toString.call(c),c.constructor===C.Cipher,d.constructor===C.Decipher,c instanceof C.Cipher,d instanceof C.Decipher]})()
=> ["dce33d8f09d887f5aaabb384bf210468","hello","[object Cipher]",true,false,true,false]
~ 4 true | OPEN
~ 6 true | OPEN
(function(){return ['aes-128-ecb','aes-192-cbc','aes-256-cbc','aes-256-ctr','aes-128-cfb','aes-128-ofb','des-ede3-cbc','aes-256-gcm','chacha20-poly1305','des-cbc','rc4','bf-cbc','aes-128-ccm','camellia-128-cbc','sm4-cbc'].map(function(n){return n+' '+X(function(){var k={'aes-192-cbc':24,'des-ede3-cbc':24,'des-cbc':8}[n]||(/256|chacha/.test(n)?32:16),v=/ecb|rc4/.test(n)?null:Buffer.alloc(/des|bf/.test(n)?8:/gcm|chacha|ccm/.test(n)?12:16,3),c=C.createCipheriv(n,Buffer.alloc(k,1),v,/ccm|chacha/.test(n)?{authTagLength:16}:undefined);return c.update('data','utf8','hex')+c.final('hex')+(/gcm|chacha|ccm/.test(n)?' '+c.getAuthTag().toString('hex'):'')})})})()
=> ["aes-128-ecb a1dbcee8173bab76709a9b85b25cd68b","aes-192-cbc 24d40f7f86dec172e6ae142c52ca29b8","aes-256-cbc 059691e8a0af1ef4d6d4c64f77feb4d0","aes-256-ctr 9b5375cd","aes-128-cfb THROW Error: Unknown cipher: aes-128-cfb","aes-128-ofb THROW Error: Unknown cipher: aes-128-ofb","des-ede3-cbc 099ae52315bd7612","aes-256-gcm 9c0060fb 4f611198d09402cd338c56fff84b801d","chacha20-poly1305 ea69f22a 505dbe7460b30ff32c8633510bd96ea7","des-cbc 099ae52315bd7612","rc4 62697a6f","bf-cbc 0b0dcf22f0f8f3e7","aes-128-ccm THROW Error: Unknown cipher: aes-128-ccm","camellia-128-cbc THROW Error: Unknown cipher: camellia-128-cbc","sm4-cbc THROW Error: Unknown cipher: sm4-cbc"]
~ 4 "aes-128-cfb 025d737a" | OPEN
~ 5 "aes-128-ofb 025d737a" | OPEN
~ 9 "des-cbc THROW Error: error:0308010C:digital envelope routines::unsupported [ERR_OSSL_EVP_UNSUPPORTED]" | OPEN
~ 10 "rc4 THROW Error: error:0308010C:digital envelope routines::unsupported [ERR_OSSL_EVP_UNSUPPORTED]" | OPEN
~ 11 "bf-cbc THROW Error: error:0308010C:digital envelope routines::unsupported [ERR_OSSL_EVP_UNSUPPORTED]" | OPEN
~ 12 "aes-128-ccm 07b6a3ca 4e391967aac76d88ab94a67a33828381" | OPEN
~ 13 "camellia-128-cbc d16022638176f4dbc0da539ad4df72f2" | OPEN
~ 14 "sm4-cbc 5d99bcafd1674a46e67c683aaf9fa9b6" | OPEN
(function(){var c=C.createCipheriv('aes-256-gcm',K32,IV.subarray(0,12));c.setAAD(Buffer.from('aad'));var a=c.update('secret','utf8','hex')+c.final('hex'),t=c.getAuthTag(),d=C.createDecipheriv('aes-256-gcm',K32,IV.subarray(0,12));d.setAAD(Buffer.from('aad'));d.setAuthTag(t);var b=d.update(a,'hex','utf8')+d.final('utf8'),e=C.createDecipheriv('aes-256-gcm',K32,IV.subarray(0,12));e.setAuthTag(Buffer.alloc(16));e.update(a,'hex');return [a,t,b,X(function(){return e.final()})]})()
=> ["a0ec46c21a93","Buffer(16):820a66a3eecc5430e256b489c597bfc0","secret","THROW Error: Decryption failed"]
~ 3 "THROW Error: Unsupported state or unable to authenticate data" | OPEN
[X(function(){return C.createCipheriv('nope',K16,IV)}),X(function(){return C.createCipheriv('aes-128-cbc',K32,IV)}),X(function(){return C.createCipheriv('aes-128-cbc',K16,Buffer.alloc(3))}),X(function(){return C.createCipheriv('aes-128-cbc',K16)}),X(function(){return C.createCipheriv('aes-128-cbc')}),X(function(){return C.createCipheriv()}),X(function(){return C.createCipheriv('aes-128-cbc',K16,null)}),X(function(){var d=C.createDecipheriv('aes-128-cbc',K16,IV);d.update('0011','hex');return d.final()}),X(function(){var d=C.createDecipheriv('aes-128-cbc',K16,IV);d.update(Buffer.alloc(16));return d.final()}),X(function(){var c=C.createCipheriv('aes-128-cbc',K16,IV);c.setAutoPadding(false);c.update('a');return c.final()})]
=> ["[emitter]","[emitter]","[emitter]","[emitter]","THROW TypeError: key must be provided","THROW TypeError: algorithm must be a string","[emitter]","THROW Error: Decryption failed","THROW Error: Decryption failed","THROW Error: Encryption failed"]
~ 0 "THROW Error: Unknown cipher [ERR_CRYPTO_UNKNOWN_CIPHER]" | OPEN
~ 1 "THROW RangeError: Invalid key length [ERR_CRYPTO_INVALID_KEYLEN]" | OPEN
~ 2 "THROW TypeError: Invalid initialization vector [ERR_CRYPTO_INVALID_IV]" | OPEN
~ 3 "THROW TypeError: The \"iv\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 4 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW TypeError: The \"cipher\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 6 "THROW TypeError: Invalid initialization vector [ERR_CRYPTO_INVALID_IV]" | OPEN
~ 7 "THROW Error: error:1C80006B:Provider routines::wrong final block length [ERR_OSSL_WRONG_FINAL_BLOCK_LENGTH]" | OPEN
~ 8 "THROW Error: error:1C800064:Provider routines::bad decrypt [ERR_OSSL_BAD_DECRYPT]" | OPEN
~ 9 "THROW Error: error:1C80006B:Provider routines::wrong final block length [ERR_OSSL_WRONG_FINAL_BLOCK_LENGTH]" | OPEN
[C.pbkdf2Sync('p','s',10,16,'sha1'),C.pbkdf2Sync(Buffer.from('p'),Buffer.from('s'),1,8,'sha256'),X(function(){return C.pbkdf2Sync('p','s',0,16,'sha1')}),X(function(){return C.pbkdf2Sync('p','s',1,16,'nope')}),X(function(){return C.pbkdf2Sync('p','s',1,16)}),X(function(){return C.pbkdf2Sync('p','s',1,-1,'md5')})]
=> ["Buffer(16):bc9be2c2dbfc9a160d9bd1ca9683e4b1","Buffer(8):372cc9815244c4a2","THROW RangeError: The value of \"iterations\" is out of range. It must be >= 1 && <= 2147483647. Received 0 [ERR_OUT_OF_RANGE]","THROW TypeError: Invalid digest: nope [ERR_CRYPTO_INVALID_DIGEST]","THROW TypeError: The \"digest\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]","THROW RangeError: The value of \"keylen\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]"]
CB(function(cb){C.pbkdf2('p','s',10,16,'sha1',cb)})
=> [null,"Buffer(16):bc9be2c2dbfc9a160d9bd1ca9683e4b1"]
X(function(){return C.pbkdf2('p','s',10,16,'nope',function(){})})
=> "undef"
~ * "THROW TypeError: Invalid digest: nope [ERR_CRYPTO_INVALID_DIGEST]" | OPEN
[C.scryptSync('p','s',16),C.scryptSync('p','s',16,{N:1024,r:8,p:1}),X(function(){return C.scryptSync('p','s',16,{N:3})}),X(function(){return C.scryptSync('p','s')})]
=> ["Buffer(16):4329787752e75d1de359a05806e492d4","Buffer(16):c0ed26d3daf65eab8e4d293216af3fc6","THROW RangeError: Invalid scrypt params [ERR_CRYPTO_INVALID_SCRYPT_PARAMS]","THROW RangeError: The value of \"keylen\" is out of range. It must be >= 0 && <= 2147483647. Received undefined [ERR_OUT_OF_RANGE]"]
~ 3 "THROW TypeError: The \"keylen\" argument must be of type number. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
CB(function(cb){C.scrypt('p','s',16,cb)})
=> [null,"Buffer(16):4329787752e75d1de359a05806e492d4"]
CB(function(cb){C.scrypt('p','s',16,{N:16},cb)})
=> [null,"Buffer(16):4efe92b5bba5ee1837b4b02b67dc2dbd"]
[X(function(){return C.hkdfSync('sha256','k','s','i',20)}),X(function(){return C.hkdfSync('nope','k','s','i',20)}),X(function(){return C.hkdfSync('sha256','k','s','i',99999)})]
=> ["Buffer(20):02b0929a9d46e9236e23320ea2a8c3b46b410a54","THROW TypeError: Invalid digest: nope [ERR_CRYPTO_INVALID_DIGEST]","THROW Error: Invalid key length"]
~ 0 "ArrayBuffer(20):02b0929a9d46e9236e23320ea2a8c3b46b410a54" | OPEN
~ 2 "THROW RangeError: Invalid key length [ERR_CRYPTO_INVALID_KEYLEN]" | OPEN
CB(function(cb){C.hkdf('sha256','k','s','i',20,cb)})
=> [null,"Buffer(20):02b0929a9d46e9236e23320ea2a8c3b46b410a54"]
~ 1 "ArrayBuffer(20):02b0929a9d46e9236e23320ea2a8c3b46b410a54" | OPEN
[C.randomBytes(5).length,Buffer.isBuffer(C.randomBytes(1)),C.randomBytes(0).length,X(function(){return C.randomBytes(-1)}),X(function(){return C.randomBytes('a')}),C.randomInt(5)<5,C.randomInt(3,4),X(function(){return C.randomInt(4,3)}),X(function(){return C.randomInt()}),/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(C.randomUUID()),C.randomFillSync(Buffer.alloc(4)).length,C.getRandomValues(new Uint8Array(3)).length,X(function(){return C.getRandomValues([1])}),X(function(){return C.randomFillSync('a')}),X(function(){return C.randomInt(1.5)})]
=> [5,true,0,"THROW RangeError: The value of \"size\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]","THROW TypeError: The \"size\" argument must be of type number. Received type string ('a') [ERR_INVALID_ARG_TYPE]",true,3,"THROW RangeError: min must be less than max [ERR_OUT_OF_RANGE]","THROW TypeError: min and max must be safe integers [ERR_INVALID_ARG_TYPE]",true,4,3,"THROW TypeError: Expected a TypedArray","THROW TypeError: buffer must be a TypedArray or ArrayBuffer","THROW TypeError: min and max must be safe integers [ERR_INVALID_ARG_TYPE]"]
~ 7 "THROW RangeError: The value of \"max\" is out of range. It must be greater than the value of \"min\" (4). Received 3 [ERR_OUT_OF_RANGE]" | OPEN
~ 8 "THROW TypeError: The \"max\" argument must be a safe integer. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 12 "THROW TypeMismatchError: The data argument must be an integer-type TypedArray [17]" | OPEN
~ 13 "THROW TypeError: The \"buf\" argument must be an instance of ArrayBuffer or ArrayBufferView. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | OPEN
~ 14 "THROW TypeError: The \"max\" argument must be a safe integer. Received type number (1.5) [ERR_INVALID_ARG_TYPE]" | OPEN
CB(function(cb){C.randomBytes(4,function(e,b){cb(e,b.length)})})
=> [null,4]
CB(function(cb){C.randomFill(Buffer.alloc(6),function(e,b){cb(e,b.length)})})
=> [null,6]
CB(function(cb){C.randomInt(1,2,cb)})
=> [null,1]
~ 0 "undef" | OPEN
[C.timingSafeEqual(Buffer.from('a'),Buffer.from('a')),C.timingSafeEqual(Buffer.from('a'),Buffer.from('b')),X(function(){return C.timingSafeEqual(Buffer.from('a'),Buffer.from('bc'))}),X(function(){return C.timingSafeEqual('a','a')})]
=> [true,false,"THROW RangeError: Input buffers must have the same byte length [ERR_CRYPTO_TIMING_SAFE_EQUAL_LENGTH]","THROW TypeError: The \"buf1\" argument must be an instance of ArrayBuffer, Buffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]"]
[C.getHashes().indexOf('sha256')>=0,C.getCiphers().indexOf('aes-128-cbc')>=0,C.getCurves().indexOf('prime256v1')>=0,C.getFips(),X(function(){return C.setFips(0)}),X(function(){return C.setFips(false)}),C.getHashes().length>10,C.getCiphers().length>20,C.getCurves().length>3]
=> [true,true,true,0,"undef","undef",true,true,true]
(function(){var k=C.createSecretKey(Buffer.from('key!'));return [k.type,k.symmetricKeySize,k.export(),k.export({format:'jwk'}),k instanceof C.KeyObject,Object.prototype.toString.call(k),X(function(){return C.createSecretKey()}),X(function(){return C.createSecretKey('6b','hex').export()}),X(function(){return C.createSecretKey('kk').export()}),k.equals(C.createSecretKey(Buffer.from('key!'))),X(function(){return new C.KeyObject()})]})()
=> ["secret",4,"Buffer(4):6b657921","Buffer(4):6b657921",true,"[object KeyObject]","THROW TypeError: undefined is not an object (evaluating 'Buffer.isBuffer(key)')","Buffer(1):6b","Buffer(2):6b6b",true,["KeyObject",{"_type":"undef","_key":"undef","_options":{}}]]
~ 3 {"kty":"oct","k":"a2V5IQ"} | OPEN
~ 6 "THROW TypeError: The \"key\" argument must be an instance of ArrayBuffer, Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 10 "THROW TypeError: The argument 'type' is invalid. Received undefined [ERR_INVALID_ARG_VALUE]" | OPEN
(function(){var k=C.generateKeySync('aes',{length:128}),h=C.generateKeySync('hmac',{length:64});return [k.type,k.symmetricKeySize,h.symmetricKeySize,X(function(){return C.generateKeySync('aes',{length:5})}),X(function(){return C.generateKeySync('nope',{length:128})}),X(function(){return C.generateKeySync('hmac',{length:3})})]})()
=> ["secret",16,8,"THROW Error: Invalid AES key length. Must be 128, 192, or 256 bits","THROW Error: Unsupported key type: nope. Supported types: aes, hmac","THROW Error: Invalid HMAC key length. Must be between 8 and 65536 bits"]
~ 3 "THROW TypeError: The property 'options.length' must be one of: 128, 192, 256. Received 5 [ERR_INVALID_ARG_VALUE]" | OPEN
~ 4 "THROW TypeError: The argument 'type' must be a supported key type. Received 'nope' [ERR_INVALID_ARG_VALUE]" | OPEN
~ 5 "THROW RangeError: The value of \"options.length\" is out of range. It must be >= 8 && <= 2147483647. Received 3 [ERR_OUT_OF_RANGE]" | OPEN
CB(function(cb){C.generateKey('aes',{length:256},function(e,k){cb(e,k&&k.symmetricKeySize)})})
=> [null,32]
(function(){var p=C.generateKeyPairSync('rsa',{modulusLength:1024}),m=Buffer.from('msg');var s=C.sign('sha256',m,p.privateKey);return [p.publicKey.type,p.privateKey.type,p.publicKey.asymmetricKeyType,p.publicKey.asymmetricKeyDetails,s.length,C.verify('sha256',m,p.publicKey,s),C.verify('sha256',Buffer.from('q'),p.publicKey,s)]})()
=> ["undef","undef","undef","undef",128,true,false]
~ 0 "public" | OPEN
~ 1 "private" | OPEN
~ 2 "rsa" | OPEN
~ 3 {"modulusLength":1024,"publicExponent":"65537n"} | OPEN
(function(){var m=Buffer.from('msg'),e=C.publicEncrypt(RP.publicKey,m),f=C.privateEncrypt(RP.privateKey,m);return [e.length,C.privateDecrypt(RP.privateKey,e).toString(),f.length,C.publicDecrypt(RP.publicKey,f).toString(),X(function(){return C.privateDecrypt(RP.privateKey,Buffer.alloc(128))}),X(function(){return C.publicEncrypt(RP.publicKey,Buffer.alloc(200))}),X(function(){return C.publicEncrypt('junk',m)})]})()
=> [128,"msg",128,"msg","THROW Error: RSA decryption failed","THROW Error: RSA encryption failed","THROW Error: Invalid public key"]
~ 4 "THROW Error: error:02000079:rsa routines::oaep decoding error [ERR_OSSL_RSA_OAEP_DECODING_ERROR]" | OPEN
~ 5 "THROW Error: error:0200006E:rsa routines::data too large for key size [ERR_OSSL_RSA_DATA_TOO_LARGE_FOR_KEY_SIZE]" | OPEN
~ 6 "THROW Error: error:1E08010C:DECODER routines::unsupported [ERR_OSSL_UNSUPPORTED]" | OPEN
(function(){var s=C.createSign('SHA256');s.update('a');s.write('b');s.end();var g=s.sign(RP.privateKey),v=C.createVerify('SHA256');v.update('ab');var w=C.createVerify('RSA-SHA256');w.update('zz');return [g.length,v.verify(RP.publicKey,g),w.verify(RP.publicKey,g),s instanceof C.Sign,v instanceof C.Verify,X(function(){return C.createSign('nope')}),X(function(){return C.createSign()}),X(function(){return C.createSign('SHA1').sign()}),X(function(){return new C.Sign('SHA1') instanceof C.Sign}),X(function(){return new C.Verify('SHA1') instanceof C.Verify})]})()
=> [128,true,false,true,true,"[emitter]","THROW TypeError: algorithm must be a string","THROW TypeError: undefined is not an object (evaluating 'privateKey.key')",true,true]
~ 5 "THROW TypeError: Invalid digest [ERR_CRYPTO_INVALID_DIGEST]" | OPEN
~ 6 "THROW TypeError: The \"algorithm\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 7 "THROW Error: No key provided to sign [ERR_CRYPTO_SIGN_KEY_REQUIRED]" | OPEN
(function(){var a=RP.publicKey.export({type:'spki',format:'pem'}),b=RP.privateKey.export({type:'pkcs8',format:'pem'}),c=RP.publicKey.export({type:'pkcs1',format:'der'}),d=RP.privateKey.export({format:'jwk'});return [a.split('\n')[0],b.split('\n')[0],Buffer.isBuffer(c),Object.keys(d).sort(),C.createPublicKey(a).equals(RP.publicKey),C.createPrivateKey(b).equals(RP.privateKey),C.createPublicKey(b).type,C.createPublicKey(RP.privateKey).type,C.createPublicKey({key:c,format:'der',type:'pkcs1'}).type,C.createPrivateKey({key:d,format:'jwk'}).type]})()
=> THROW TypeError: RP.publicKey.export is not a function. (In 'RP.publicKey.export({type:'spki',format:'pem'})', 'RP.publicKey.export' is undefined)
~ * ["-----BEGIN PUBLIC KEY-----","-----BEGIN PRIVATE KEY-----",true,["d","dp","dq","e","kty","n","p","q","qi"],true,true,"public","public","public","private"] | OPEN
[X(function(){return C.createPublicKey('junk')}),X(function(){return C.createPrivateKey('junk')}),X(function(){return C.createPublicKey()}),X(function(){return C.createPrivateKey(5)}),X(function(){return RP.publicKey.export()}),X(function(){return C.sign('sha256',Buffer.from('a'))}),X(function(){return C.verify('sha256',Buffer.from('a'),RP.publicKey)})]
=> [["KeyObject",{"_type":"public","_key":"junk","_options":{}}],["KeyObject",{"_type":"private","_key":"junk","_options":{}}],"THROW TypeError: Key must be a string or object","THROW TypeError: Key must be a string or object","THROW TypeError: RP.publicKey.export is not a function. (In 'RP.publicKey.export()', 'RP.publicKey.export' is undefined)","THROW TypeError: undefined is not an object (evaluating 'privateKey.key')",false]
~ 0 "THROW Error: error:1E08010C:DECODER routines::unsupported [ERR_OSSL_UNSUPPORTED]" | OPEN
~ 1 "THROW Error: error:1E08010C:DECODER routines::unsupported [ERR_OSSL_UNSUPPORTED]" | OPEN
~ 2 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 3 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 4 "THROW TypeError: The \"options\" argument must be of type object. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW Error: No key provided to sign [ERR_CRYPTO_SIGN_KEY_REQUIRED]" | OPEN
~ 6 "THROW TypeError: The \"signature\" argument must be an instance of Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
(function(){return ['ec','ed25519','x25519'].map(function(t){return X(function(){var p=C.generateKeyPairSync(t,t==='ec'?{namedCurve:'P-256'}:undefined),m=Buffer.from('m');var r=[t,p.publicKey.asymmetricKeyType,p.publicKey.asymmetricKeyDetails];if(t!=='x25519'){var s=C.sign(t==='ec'?'sha256':null,m,p.privateKey);r.push(t==='ec'?s.length>60:s.length,C.verify(t==='ec'?'sha256':null,m,p.publicKey,s))}return r})})})()
=> [["ec","undef","undef",true,true],"THROW Error: Signing failed",["x25519","undef","undef"]]
~ 0 ["ec","ec",{"namedCurve":"prime256v1"},true,true] | OPEN
~ 1 ["ed25519","ed25519",{},64,true] | OPEN
~ 2 ["x25519","x25519",{}] | OPEN
CB(function(cb){C.generateKeyPair('rsa',{modulusLength:1024,publicKeyEncoding:{type:'spki',format:'pem'},privateKeyEncoding:{type:'pkcs1',format:'pem'}},function(e,a,b){cb(e,typeof a==='string'&&a.split('\n')[0],typeof b==='string'&&b.split('\n')[0])})})
=> [null,"-----BEGIN RSA PUBLIC KEY-----","-----BEGIN RSA PRIVATE KEY-----"]
~ 1 "-----BEGIN PUBLIC KEY-----" | OPEN
[X(function(){return C.generateKeyPairSync('nope')}),X(function(){return C.generateKeyPairSync('rsa')}),X(function(){return C.generateKeyPairSync('ec',{namedCurve:'zz'})})]
=> ["THROW Error: Unsupported key type: nope. Supported: rsa, ec, x25519, ed25519, x448, ed448",{"privateKey":"-----BEGIN RSA PRIVATE KEY-----\nMIIEowIBAAKCAQEA3finOti6X+wzsXpHLn0ZR8/6I1QaZPXLyQ383Ug44ClRIF89\nsWV4KP6/EIf0u17qeWzn/YTczN/EGHnwWJlsW/1wP9M1dFi+njYxc3vsk3DQjapO\nHfujmRt3+UIeISZlH/3YpPrfYf1YQvoGcsueBeaFBnipvJ2juflfu5q0JTaJoVby\n82s0lYo2UWrlNLWdYErj+Xo7RwFy6VdQD131De9k/WwyE4Q3TvNJ/g/JndYuvwYg\n9o+tlTZl+CBsy4m8Q+D/9wfPGAYYxIvfxAZ/nXkVMxX0ctK57+phTPSVzHdRYLmg\nH0KnPAmJRU7fPsp15h08BtkhhbnTvx0sBopEOQIDAQABAoIBAENmiYD45j7SPjAZ\n7RtUqSSBJncrxof5itOWB745e+u1IAkwYk9HfGEWWXXvkoSCobgVNaxpd5JOMAEu\npaiBjcGxBzCaNZUKjXcFBacHbiKnEuyxVd8M1fRbvuZVCUkPm41HS01tT/81KmPL\n/8FDyswH30TDxuabB2glLMiOhTz27ZpBUV7AdQFVycdOUPwMhcRLNjSEJtP1bVgW\nqQtr7AvZrnjruKJVh/fro1st5uDBWEvY9DMmnJx5c06As2EZcjrGc4T0LR0pv32m\nTBvoQYircHL6+P2APFkHeFpTq36NTCOUGgsjFIQeXhLKMyy4DUPhv8tA8Elnkr2B\nds2HdgECgYEA9/sETybuYFg9s9yXh4TRanC2QK2UmYT46WXZEvzL/rbMxtYZynOD\nIBDc28kMd98t9mFJeTYPG2phvTfKDx+f0mSfcAqCirEB/ghf0AgI6C56ENTa0Pc6\njq099fuVTUI6EdtuEhY6aaIQ1U3Adb+lF+EZVYVmBMVjq2ilvBayRakCgYEA5SZP\nm9Ju4yOV81btgKXJUJ3APdOCEglMZH8RVyJ1QYW7uYv+3p6JHT6OSKiR4YifxIU9\nc8dcgKHTK3QT29+Dx4wXpX3+hoH+ieP6IBHD465uM617kEHlIBPz4Cd8VVMD8Ql8\nXe65GpHAsHP5++gTy3hX/FyzIY7jTZQ2cVbVBBECgYAHuviAaytFL5sEz1yd6eMJ\nWWglDgQy4PVNeVJSCDVnxFUP4b6+E+nDhyMLavILjpaFNrUupSPFbASN/H49CHRX\n/7EEsh8tqaTxQVuTRZzZeBFwEuKbXwmhRv9GeshFt0nOIrQEtlKt1lKGA717LjU8\nUFUU2Gq8vVaFEmcQPPjjuQKBgHn/56qCYt8zdwZTZad0nLX7BvrjvQB1SuLGdCj8\nA4ma9dNXoZ5MsZuMTpyIgwKchtNOTOVzYuBpR9B+wIPzgGmhQIWviu96DlbDtcuV\nKcHygGGrH3oyWxa1CMZyv1N+Gz8dWcV477whlYFcfd+MM93EeLO3dveK56HKIyI8\npLTBAoGBAOmtV6K4XQ2pDr0hq7GcUo0KzTykEG","publicKey":"-----BEGIN RSA PUBLIC KEY-----\nMIIBCgKCAQEA3finOti6X+wzsXpHLn0ZR8/6I1QaZPXLyQ383Ug44ClRIF89sWV4\nKP6/EIf0u17qeWzn/YTczN/EGHnwWJlsW/1wP9M1dFi+njYxc3vsk3DQjapOHfuj\nmRt3+UIeISZlH/3YpPrfYf1YQvoGcsueBeaFBnipvJ2juflfu5q0JTaJoVby82s0\nlYo2UWrlNLWdYErj+Xo7RwFy6VdQD131De9k/WwyE4Q3TvNJ/g/JndYuvwYg9o+t\nlTZl+CBsy4m8Q+D/9wfPGAYYxIvfxAZ/nXkVMxX0ctK57+phTPSVzHdRYLmgH0Kn\nPAmJRU7fPsp15h08BtkhhbnTvx0sBopEOQIDAQAB\n-----END RSA PUBLIC KEY-----\n"},"THROW Error: EC key generation failed. Supported curves: P-256, P-384, P-521"]
~ 0 "THROW TypeError: The argument 'type' must be a supported key type. Received 'nope' [ERR_INVALID_ARG_VALUE]" | OPEN
~ 1 "THROW TypeError: The \"options\" argument must be of type object. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: Invalid EC curve name [ERR_CRYPTO_INVALID_CURVE]" | OPEN
(function(){var a=C.createECDH('prime256v1'),b=C.createECDH('prime256v1');a.generateKeys();b.generateKeys();var c=C.createECDH('secp384r1');c.setPrivateKey(Buffer.alloc(48,1));return [a.computeSecret(b.getPublicKey()).equals(b.computeSecret(a.getPublicKey())),a.getPublicKey('hex','compressed').length,a.getPublicKey().length,a.getPrivateKey().length,c.getPublicKey('hex'),a instanceof C.ECDH,X(function(){return C.createECDH('nope')}),X(function(){return a.computeSecret(Buffer.from('a'))}),X(function(){return new C.ECDH('prime256v1').generateKeys().length})]})()
=> [true,130,65,32,null,true,"THROW Error: Unsupported curve: nope","THROW Error: ECDH computation failed",65]
~ 1 66 | OPEN
~ 4 "0443e3af2a0db9086750976877650f426d2157a45e10de646ff857198b226df0d4b2243408e03ba711d9c34c51cb344413dd12e3cea20d5112f06b0831d2ea139ba34061f8310e9744fd18d915ef34f6f2c670e34c63eeb80bcc613ecb91f2c196" | OPEN
~ 6 "THROW TypeError: Invalid EC curve name [ERR_CRYPTO_INVALID_CURVE]" | OPEN
~ 7 "THROW Error: Public key is not valid for specified curve [ERR_CRYPTO_ECDH_INVALID_PUBLIC_KEY]" | OPEN
(function(){var c=C.createECDH('prime256v1');c.setPrivateKey(Buffer.alloc(32,1));var u=c.getPublicKey(),z=C.ECDH.convertKey(u,'prime256v1',undefined,undefined,'compressed');return [z,C.ECDH.convertKey(z,'prime256v1',undefined,'hex','uncompressed'),X(function(){return C.ECDH.convertKey('zz','prime256v1')}),X(function(){return C.ECDH.convertKey(u,'nope')})]})()
=> THROW TypeError: key is required
~ * ["Buffer(33):026ff03b949241ce1dadd43519e6960e0a85b41a69a05c328103aa2bce1594ca16","046ff03b949241ce1dadd43519e6960e0a85b41a69a05c328103aa2bce1594ca163c4f753a55bf01dc53f6c0b0c7eee78b40c6ff7d25a96e2282b989cef71c144a","THROW TypeError: Invalid key format","THROW TypeError: Unsupported curve: nope"] | OPEN
(function(){var p=C.generateKeyPairSync('x25519'),q=C.generateKeyPairSync('x25519');return [C.diffieHellman({privateKey:p.privateKey,publicKey:q.publicKey}).equals(C.diffieHellman({privateKey:q.privateKey,publicKey:p.publicKey})),X(function(){return C.diffieHellman()}),X(function(){return C.diffieHellman({})})]})()
=> [true,"THROW TypeError: options must be an object","THROW TypeError: privateKey and publicKey are required"]
~ 1 "THROW TypeError: The \"options\" argument must be of type object. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The property 'options.privateKey' is invalid. Received undefined [ERR_INVALID_ARG_VALUE]" | OPEN
(function(){var P=C.createDiffieHellman(Buffer.from('ffffffffffffffffc90fdaa22168c234c4c6628b80dc1cd129024e088a67cc74020bbea63b139b22514a08798e3404ddef9519b3cd3a431b302b0a6df25f14374fe1356d6d51c245e485b576625e7ec6f44c42e9a63a3620ffffffffffffffff','hex'),2);P.setPrivateKey(Buffer.from('05','hex'));P.generateKeys();return [P.getGenerator('hex'),P.getPrime().length,P.getPublicKey('hex').length>0,P.verifyError,P instanceof C.DiffieHellman,X(function(){return C.createDiffieHellman()}),X(function(){return C.createDiffieHellman(5)})]})()
=> ["02",96,true,0,true,"THROW Error: Failed to create DH parameters","THROW Error: Prime length must be between 512 and 8192"]
[C.checkPrimeSync(Buffer.from([7])),C.checkPrimeSync(Buffer.from([8])),C.checkPrimeSync(7n)]
=> ?  not answered by the original
CB(function(cb){C.checkPrime(Buffer.from([11]),cb)})
=> ?  not answered by the original
CB(function(cb){C.checkPrime(12n,cb)})
=> ?  not answered by the original
[X(function(){return C.generatePrimeSync(16).byteLength}),X(function(){return typeof C.generatePrimeSync(16,{bigint:true})}),X(function(){return C.checkPrimeSync(C.generatePrimeSync(32))}),X(function(){return Object.prototype.toString.call(C.generatePrimeSync(16))})]
=> ?  not answered by the original
CB(function(cb){C.generatePrime(24,function(e,p){cb(e,p&&p.byteLength)})})
=> ?  not answered by the original
C.subtle.digest('SHA-256',Buffer.from('abc'))
=> ?  not answered by the original
]=====])
section("dns", [=====[var srv=require('dgram').createSocket('udp4');function name(n){return Buffer.concat(n.split('.').map(function(l){return Buffer.concat([Buffer.from([l.length]),Buffer.from(l)])}).concat([Buffer.from([0])]))}function rr(type,ttl,data){var h=Buffer.alloc(12);h.writeUInt16BE(0xc00c,0);h.writeUInt16BE(type,2);h.writeUInt16BE(1,4);h.writeUInt32BE(ttl,6);h.writeUInt16BE(data.length,10);return Buffer.concat([h,data])}srv.on('error',function(e){globalThis.SE=String(e)});srv.on('message',function(m,r){var qend=12;while(m[qend])qend+=m[qend]+1;qend+=5;var type=m.readUInt16BE(qend-4),q=m.subarray(12,qend),ans=[],rcode=0,qn='';for(var i=12;m[i];i+=m[i]+1)qn+=(qn?'.':'')+m.toString('latin1',i+1,i+1+m[i]);if(qn==='nx.test')rcode=3;else if(type===1)ans=[rr(1,60,Buffer.from([10,0,0,1])),rr(1,61,Buffer.from([10,0,0,2]))];else if(type===28)ans=[rr(28,5,Buffer.from('20010db8000000000000000000000001','hex'))];else if(type===15)ans=[rr(15,5,Buffer.concat([Buffer.from([0,10]),name('mail.a.test')]))];else if(type===16)ans=[rr(16,5,Buffer.concat([Buffer.from([2]),Buffer.from('hi'),Buffer.from([3]),Buffer.from('you')]))];else if(type===33)ans=[rr(33,5,Buffer.concat([Buffer.from([0,1,0,2,0x1f,0x90]),name('srv.a.test')]))];else if(type===2)ans=[rr(2,5,name('ns1.a.test'))];else if(type===5)ans=[rr(5,5,name('c.a.test'))];else if(type===12)ans=[rr(12,5,name('ptr.a.test'))];else if(type===6)ans=[rr(6,5,Buffer.concat([name('ns.a.test'),name('admin.a.test'),Buffer.from([0,0,0,1,0,0,0,2,0,0,0,3,0,0,0,4,0,0,0,5])]))];else if(type===257)ans=[rr(257,5,Buffer.concat([Buffer.from([0,5]),Buffer.from('issue'),Buffer.from('ca.test')]))];else if(type===35)ans=[rr(35,5,Buffer.concat([Buffer.from([0,1,0,2,1,83,3]),Buffer.from('SIP'),Buffer.from([0]),name('n.a.test')]))];var h=Buffer.alloc(12);m.copy(h,0,0,2);h.writeUInt16BE(0x8180|rcode,2);h.writeUInt16BE(1,4);h.writeUInt16BE(ans.length,6);srv.send(Buffer.concat([h,q].concat(ans)),r.port,r.address)});var up=new Promise(function(ok){srv.bind(0,'127.0.0.1',function(){ok('127.0.0.1:'+srv.address().port)})}),N=__jsc_native_dns,NP=N.promises;]=====], [=====[)
[N===dns,NP===require('dns/promises'),N===require('dns'),N.isIP('1.2.3.4'),N.isIP('::1'),N.isIP('x'),N.isIPv4('1.2.3.4'),N.isIPv4('::1'),N.isIPv6('::1'),N.isIPv6('1.1.1.1'),N.isIP(),N.isIPv4(5),N.isIP('fe80::1%lo0'),N.isIP('01.2.3.4')]
=> [true,true,true,4,6,0,true,false,true,false,0,false,6,4]
~ 13 0 | OPEN
CB(function(cb){N.lookup('127.0.0.1',cb)})
=> ["undef","127.0.0.1",4]
~ 0 null | OPEN
CB(function(cb){N.lookup('localhost',{family:4},cb)})
=> ["undef","127.0.0.1",4]
~ 0 null | OPEN
CB(function(cb){N.lookup('127.0.0.1',{all:true},cb)})
=> ["undef",[{"address":"127.0.0.1","family":4}]]
~ 0 null | OPEN
CB(function(cb){N.lookup('::1',cb)})
=> ["undef","::1",6]
~ 0 null | OPEN
NP.lookup('127.0.0.1')
=> {"address":"127.0.0.1","family":4}
NP.lookup('127.0.0.1',{all:true})
=> [{"address":"127.0.0.1","family":4}]
CB(function(cb){N.lookupService('127.0.0.1',80,function(e,h,s){cb(e,h,s)})})
=> ["undef","localhost","http"]
~ 0 null | OPEN
NP.lookupService('127.0.0.1',22)
=> {"hostname":"localhost","service":"ssh"}
[X(function(){return N.lookup('a')}),X(function(){return N.lookup(5,isNaN)}),X(function(){return N.lookupService('x',80,isNaN)}),X(function(){return N.lookupService('1.2.3.4','p',isNaN)}),X(function(){return N.resolve4(5,isNaN)}),X(function(){return N.resolve('a','BAD',isNaN)}),X(function(){return N.setServers(['nope'])}),X(function(){return N.setServers('1.1.1.1')}),X(function(){return N.reverse('nope',isNaN)}),X(function(){return N.resolve4('a')}),X(function(){return N.setServers()})]
=> ["THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"hostname\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]","THROW TypeError: The argument 'address' is invalid. Received 'x' [ERR_INVALID_ARG_VALUE]","THROW RangeError: Port should be >= 0 and < 65536. Received type string ('p'). [ERR_SOCKET_BAD_PORT]","THROW TypeError: The \"hostname\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]","undef","THROW TypeError: Invalid IP address: nope [ERR_INVALID_IP_ADDRESS]","THROW TypeError: The \"servers\" argument must be an instance of Array. Received type string ('1.1.1.1') [ERR_INVALID_ARG_TYPE]","THROW Error: getHostByAddr EINVAL nope [EINVAL]","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"servers\" argument must be an instance of Array. Received undefined [ERR_INVALID_ARG_TYPE]"]
~ 4 "THROW TypeError: The \"name\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]" | OPEN
~ 5 "THROW TypeError: The argument 'rrtype' is invalid. Received 'BAD' [ERR_INVALID_ARG_VALUE]" | OPEN
(async function(){var a=await up,s=N.getServers(),r=[Array.isArray(s),N.setServers([a]),N.getServers()[0]===a];r.push(NP.setServers([a]),NP.getServers()[0]===a);return r})()
=> [true,"undef",true,"undef",true]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolve4('a.test',cb)}));r.push(await CB(function(cb){N.resolve4('a.test',cb)}));r.push(await NP.resolve4('a.test').catch(E));r.push(await Q2.resolve4('a.test').catch(E));return r})()
=> [["undef",["10.0.0.1","10.0.0.2"]],["undef",["10.0.0.1","10.0.0.2"]],["10.0.0.1","10.0.0.2"],["10.0.0.1","10.0.0.2"]]
~ 0 [null,["10.0.0.1","10.0.0.2"]] | OPEN
~ 1 [null,["10.0.0.1","10.0.0.2"]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolve6('a.test',cb)}));r.push(await CB(function(cb){N.resolve6('a.test',cb)}));r.push(await NP.resolve6('a.test').catch(E));r.push(await Q2.resolve6('a.test').catch(E));return r})()
=> [["undef",["2001:db8::1"]],["undef",["2001:db8::1"]],["2001:db8::1"],["2001:db8::1"]]
~ 0 [null,["2001:db8::1"]] | OPEN
~ 1 [null,["2001:db8::1"]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveMx('a.test',cb)}));r.push(await CB(function(cb){N.resolveMx('a.test',cb)}));r.push(await NP.resolveMx('a.test').catch(E));r.push(await Q2.resolveMx('a.test').catch(E));return r})()
=> [["undef",[{"priority":10,"exchange":"mail.a.test"}]],["undef",[{"priority":10,"exchange":"mail.a.test"}]],[{"priority":10,"exchange":"mail.a.test"}],[{"priority":10,"exchange":"mail.a.test"}]]
~ 0 [null,[{"exchange":"mail.a.test","priority":10}]] | OPEN
~ 1 [null,[{"exchange":"mail.a.test","priority":10}]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveTxt('a.test',cb)}));r.push(await CB(function(cb){N.resolveTxt('a.test',cb)}));r.push(await NP.resolveTxt('a.test').catch(E));r.push(await Q2.resolveTxt('a.test').catch(E));return r})()
=> [["undef",[["hi","you"]]],["undef",[["hi","you"]]],[["hi","you"]],[["hi","you"]]]
~ 0 [null,[["hi","you"]]] | OPEN
~ 1 [null,[["hi","you"]]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveSrv('a.test',cb)}));r.push(await CB(function(cb){N.resolveSrv('a.test',cb)}));r.push(await NP.resolveSrv('a.test').catch(E));r.push(await Q2.resolveSrv('a.test').catch(E));return r})()
=> [["undef",[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}]],["undef",[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}]],[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}],[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}]]
~ 0 [null,[{"name":"srv.a.test","port":8080,"priority":1,"weight":2}]] | OPEN
~ 1 [null,[{"name":"srv.a.test","port":8080,"priority":1,"weight":2}]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveNs('a.test',cb)}));r.push(await CB(function(cb){N.resolveNs('a.test',cb)}));r.push(await NP.resolveNs('a.test').catch(E));r.push(await Q2.resolveNs('a.test').catch(E));return r})()
=> [["undef",["ns1.a.test"]],["undef",["ns1.a.test"]],["ns1.a.test"],["ns1.a.test"]]
~ 0 [null,["ns1.a.test"]] | OPEN
~ 1 [null,["ns1.a.test"]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveCname('a.test',cb)}));r.push(await CB(function(cb){N.resolveCname('a.test',cb)}));r.push(await NP.resolveCname('a.test').catch(E));r.push(await Q2.resolveCname('a.test').catch(E));return r})()
=> [["undef",["c.a.test"]],["undef",["c.a.test"]],["c.a.test"],["c.a.test"]]
~ 0 [null,["c.a.test"]] | OPEN
~ 1 [null,["c.a.test"]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolvePtr('a.test',cb)}));r.push(await CB(function(cb){N.resolvePtr('a.test',cb)}));r.push(await NP.resolvePtr('a.test').catch(E));r.push(await Q2.resolvePtr('a.test').catch(E));return r})()
=> [["undef",["ptr.a.test"]],["undef",["ptr.a.test"]],["ptr.a.test"],["ptr.a.test"]]
~ 0 [null,["ptr.a.test"]] | OPEN
~ 1 [null,["ptr.a.test"]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveSoa('a.test',cb)}));r.push(await CB(function(cb){N.resolveSoa('a.test',cb)}));r.push(await NP.resolveSoa('a.test').catch(E));r.push(await Q2.resolveSoa('a.test').catch(E));return r})()
=> [["undef",{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"}],["undef",{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"}],{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"},{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"}]
~ 0 [null,{"nsname":"ns.a.test","hostmaster":"admin.a.test","serial":1,"refresh":2,"retry":3,"expire":4,"minttl":5}] | OPEN
~ 1 [null,{"nsname":"ns.a.test","hostmaster":"admin.a.test","serial":1,"refresh":2,"retry":3,"expire":4,"minttl":5}] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveCaa('a.test',cb)}));r.push(await CB(function(cb){N.resolveCaa('a.test',cb)}));r.push(await NP.resolveCaa('a.test').catch(E));r.push(await Q2.resolveCaa('a.test').catch(E));return r})()
=> [["undef",[{"issue":"ca.test","critical":0}]],["undef",[{"issue":"ca.test","critical":0}]],[{"issue":"ca.test","critical":0}],[{"issue":"ca.test","critical":0}]]
~ 0 [null,[{"critical":0,"issue":"ca.test"}]] | OPEN
~ 1 [null,[{"critical":0,"issue":"ca.test"}]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveNaptr('a.test',cb)}));r.push(await CB(function(cb){N.resolveNaptr('a.test',cb)}));r.push(await NP.resolveNaptr('a.test').catch(E));r.push(await Q2.resolveNaptr('a.test').catch(E));return r})()
=> [["undef",[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}]],["undef",[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}]],[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}],[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}]]
~ 0 [null,[{"flags":"S","service":"SIP","regexp":"","replacement":"n.a.test","order":1,"preference":2}]] | OPEN
~ 1 [null,[{"flags":"S","service":"SIP","regexp":"","replacement":"n.a.test","order":1,"preference":2}]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveAny('a.test',cb)}));r.push(await CB(function(cb){N.resolveAny('a.test',cb)}));r.push(await NP.resolveAny('a.test').catch(E));r.push(await Q2.resolveAny('a.test').catch(E));return r})()
=> [["THROW Error: queryAny ENODATA a.test [ENODATA]"],["THROW Error: queryAny ENODATA a.test [ENODATA]"],"THROW Error: queryAny ENODATA a.test [ENODATA]","THROW Error: queryAny ENODATA a.test [ENODATA]"]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolve('a.test',cb)}));r.push(await CB(function(cb){N.resolve('a.test',cb)}));r.push(await NP.resolve('a.test').catch(E));r.push(await Q2.resolve('a.test').catch(E));return r})()
=> [["undef",["10.0.0.1","10.0.0.2"]],["undef",["10.0.0.1","10.0.0.2"]],["10.0.0.1","10.0.0.2"],["10.0.0.1","10.0.0.2"]]
~ 0 [null,["10.0.0.1","10.0.0.2"]] | OPEN
~ 1 [null,["10.0.0.1","10.0.0.2"]] | OPEN
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);r.push(await CB(function(cb){R.reverse('10.0.0.1',cb)}),await CB(function(cb){N.reverse('10.0.0.1',cb)}),await NP.reverse('10.0.0.1').catch(E),await Q2.reverse('10.0.0.1').catch(E));return r})()
=> [["undef",["ptr.a.test"]],["undef",["ptr.a.test"]],["ptr.a.test"],["ptr.a.test"]]
~ 0 [null,["ptr.a.test"]] | OPEN
~ 1 [null,["ptr.a.test"]] | OPEN
(async function(){var a=await up,R=new N.Resolver();R.setServers([a]);var r=[];r.push(await CB(function(cb){R.resolve4('a.test',{ttl:true},cb)}),await CB(function(cb){R.resolve('a.test','MX',cb)}),await CB(function(cb){R.resolve('a.test','AAAA',cb)}),R.getServers().length,R.cancel());return r})()
=> [["undef",[{"address":"10.0.0.1","ttl":60},{"address":"10.0.0.2","ttl":61}]],["undef",[{"priority":10,"exchange":"mail.a.test"}]],["undef",["2001:db8::1"]],1,"undef"]
~ 0 [null,[{"address":"10.0.0.1","ttl":60},{"address":"10.0.0.2","ttl":61}]] | OPEN
~ 1 [null,[{"exchange":"mail.a.test","priority":10}]] | OPEN
~ 2 [null,["2001:db8::1"]] | OPEN
(async function(){var a=await up,R=new N.Resolver();R.setServers([a]);var r=await CB(function(cb){R.resolve4('nx.test',cb)});return [r,r[0]&&r[0].syscall,r[0]&&r[0].hostname,r[0]&&r[0].errno]})()
=> [["THROW Error: queryA ENOTFOUND nx.test [ENOTFOUND]"],"queryA","nx.test","undef"]
(async function(){var a=await up,R=new NP.Resolver();R.setServers([a]);return R.resolveMx('nx.test')})()
=> REJECT THROW Error: queryMx ENOTFOUND nx.test [ENOTFOUND]
(async function(){var a=await up;return [await CB(function(cb){N._resolve4WithServers('a.test',[a],{},cb)}),await CB(function(cb){N._resolve6WithServers('a.test',[a],{},cb)}),await CB(function(cb){N._resolveWithServers('a.test','TXT',[a],{},cb)}),await CB(function(cb){N._reverseWithServers('10.0.0.1',[a],cb)})]})()
=> [["THROW Error: queryA ENOTFOUND a.test [ENOTFOUND]"],["THROW Error: queryAaaa ENOTFOUND a.test [ENOTFOUND]"],["THROW Error: queryTxt ENOTFOUND a.test [ENOTFOUND]"],["undef",["ptr.a.test"]]]
~ 0 ["undef",["10.0.0.1","10.0.0.2"]] | OPEN
~ 1 ["undef",["2001:db8::1"]] | OPEN
~ 2 ["undef",[["hi","you"]]] | OPEN
[X(function(){return typeof new N.Resolver({timeout:5,tries:1})}),X(function(){return new N.Resolver({tries:0})}),X(function(){return typeof N.Resolver()}),X(function(){return new N.Resolver().getServers().length>=0}),X(function(){return new N.Resolver().setServers('a')}),X(function(){return new N.Resolver().resolve4('a')}),X(function(){return new N.Resolver().resolve4()})]
=> ["object",{"_servers":[],"_pending":[]},"undefined",true,"THROW TypeError: servers argument must be an array","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]"]
~ 1 "THROW RangeError: The value of \"options.tries\" is out of range. It must be >= 1 && <= 2147483647. Received 0 [ERR_OUT_OF_RANGE]" | OPEN
~ 2 "THROW TypeError: Class constructor Resolver cannot be invoked without 'new'" | OPEN
~ 4 "THROW TypeError: The \"servers\" argument must be an instance of Array. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | OPEN
~ 6 "THROW TypeError: The \"name\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
]=====])
section("net", [=====[var N=__jsc_native_net,H=__jsc_native_http,HS=__jsc_native_http_server,U=require('dgram'),T=require('tls'),wait=function(t){return new Promise(function(ok){setTimeout(ok,t)})};function lis(s){return new Promise(function(ok){s.listen(0,'127.0.0.1',function(){ok(s.address().port)})})}function body(r){return new Promise(function(ok){var s='';r.on('data',function(c){s+=c});r.on('end',function(){ok(s)})})}]=====], [=====[)
[N===require('net'),H===require('http'),N.isIP('1.1.1.1'),N.isIP('::'),N.isIP('q'),N.isIPv4('1.1.1.1'),N.isIPv4('::'),N.isIPv6('::'),N.isIPv6('q'),N.isIP()]
=> [true,true,4,6,0,true,false,true,false,0]
(function(){var b=new N.BlockList();return [b.addAddress('1.1.1.1'),b.addRange('2.2.2.2','2.2.2.9'),b.addSubnet('3.3.3.0',24),b.addAddress('::1','ipv6'),b.check('1.1.1.1'),b.check('2.2.2.5'),b.check('3.3.3.77'),b.check('::1','ipv6'),b.check('9.9.9.9'),b.toJSON(),N.BlockList.isBlockList(b),N.BlockList.isBlockList(5),b.fromJSON(['Address: IPv4 7.7.7.7']),b.check('7.7.7.7'),b.rules]})()
=> ["undef","undef","undef","undef",true,true,true,true,false,["Address: IPv4 1.1.1.1","Range: IPv4 2.2.2.2-2.2.2.9","Subnet: IPv4 3.3.3.0/24","Address: IPv6 ::1"],true,false,"undef",true,["Address: IPv4 1.1.1.1","Range: IPv4 2.2.2.2-2.2.2.9","Subnet: IPv4 3.3.3.0/24","Address: IPv6 ::1","Address: IPv4 7.7.7.7"]]
[X(function(){return new N.BlockList().addAddress('q')}),X(function(){return new N.BlockList().addAddress()}),X(function(){return new N.BlockList().addRange('2.2.2.9','2.2.2.2')}),X(function(){return new N.BlockList().addSubnet('1.1.1.1',99)}),X(function(){return new N.BlockList().addSubnet('1.1.1.1')}),X(function(){return new N.BlockList().check('q')}),X(function(){return new N.BlockList().check('::ffff:1.1.1.1','ipv6')}),X(function(){return N.BlockList()}),X(function(){return new N.BlockList().addAddress('1.1.1.1','zz')}),X(function(){return new N.BlockList().fromJSON(5)})]
=> ["undef","undef","undef","undef","undef",false,false,{"_rules":[],"_rulesDesc":[]},"undef","undef"]
~ 0 "THROW TypeError: Invalid address [ERR_INVALID_ADDRESS]" | OPEN
~ 1 "THROW TypeError: The \"address\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 2 "THROW TypeError: The argument 'start' must come before end. Received { _d: { address: '2.2.2.9', port: 0, family: 'ipv4', flowlabel: 0 } } [ERR_INVALID_ARG_VALUE]" | OPEN
~ 3 "THROW RangeError: The value of \"prefix\" is out of range. It must be >= 0 && <= 32. Received 99 [ERR_OUT_OF_RANGE]" | OPEN
~ 4 "THROW TypeError: The \"prefix\" argument must be of type number. Received undefined [ERR_INVALID_ARG_TYPE]" | OPEN
~ 7 "THROW TypeError: Class constructor BlockList cannot be invoked without 'new'" | OPEN
~ 8 "THROW TypeError: The property 'options.family' is invalid. Received 'zz' [ERR_INVALID_ARG_VALUE]" | OPEN
(function(){var a=new N.SocketAddress({address:'1.2.3.4',port:80}),b=N.SocketAddress.parse('1.2.3.4:81'),c=N.SocketAddress.parse('[::1]:82');return [a.address,a.port,a.family,a.flowlabel,b.address,b.port,c.address,c.port,c.family,N.SocketAddress.parse('nope'),new N.SocketAddress().address,X(function(){return new N.SocketAddress({address:'q'})}),X(function(){return N.SocketAddress.parse()}),X(function(){return new N.SocketAddress({port:99999})})]})()
=> ["1.2.3.4",80,"ipv4",0,"1.2.3.4",81,"::1",82,"ipv6",{"_family":"ipv4","_address":"nope","_port":0,"_flowlabel":0},"127.0.0.1",{"_family":"ipv4","_address":"q","_port":0,"_flowlabel":0},"undef",{"_family":"ipv4","_address":"127.0.0.1","_port":99999,"_flowlabel":0}]
~ 9 {"_d":{"address":"nope","port":0,"family":"ipv4","flowlabel":0}} | OPEN
~ 11 "THROW TypeError: Invalid address [ERR_INVALID_ADDRESS]" | OPEN
~ 13 "THROW RangeError: options.port should be >= 0 and < 65536. Received type number (99999). [ERR_SOCKET_BAD_PORT]" | OPEN
(async function(){var l=[],s=N.createServer(function(c){l.push('conn');c.on('data',function(d){l.push('s:'+d);c.end('bye')});c.on('error',isNaN)}),p=await lis(s);var c=N.connect(p,'127.0.0.1',function(){l.push('up');c.write('hi')});l.push(await body(c));await wait(20);s.close();return [l.sort(),c instanceof N.Socket,s instanceof N.Server,s.listening]})()
=> [["bye","conn","s:hi","up"],true,true,false]
(async function(){var s=N.createServer(function(c){c.end('x');c.on('error',isNaN)}),p=await lis(s),c=N.createConnection({port:p,host:'127.0.0.1'}),a=s.address();await on(c,'connect');var r=[c.remoteAddress,c.remotePort===p,c.remoteFamily,typeof c.localPort,a.address,a.family,c.connecting,c.readyState];r.push(await body(c));s.close();return r})()
=> ["127.0.0.1",true,"IPv4","number","127.0.0.1","IPv4",false,"open","x"]
(async function(){var s=new N.Server(function(c){c.pipe(c);c.on('error',isNaN)}),p=await lis(s),c=new N.Socket();c.connect(p,'127.0.0.1');await on(c,'connect');c.setEncoding('utf8');var r=[c.setNoDelay()===c,c.setKeepAlive(true)===c,c.setTimeout(0)===c,c.write('echo'),(await on(c,'data'))];c.end();await wait(20);r.push(c.bytesWritten,c.bytesRead,c.destroyed);c.destroy();s.close();return r})()
=> [true,true,true,true,["echo"],4,4,false]
~ 7 true | OPEN
(async function(){var c=N.connect(1,'127.0.0.1'),e=(await on(c,'error'))[0];return [e.code,e.syscall,e.message]})()
=> ["ECONNREFUSED","socket","Connection refused"]
~ 1 "connect" | OPEN
[X(function(){return N.connect()}),X(function(){return N.connect({})}),X(function(){return N.createConnection(70000)}),X(function(){return N.createServer('a')}),X(function(){return N.createServer().listen(-1)}),X(function(){return N.createServer().address()}),X(function(){return typeof N.Server()}),X(function(){return typeof N.Socket()}),X(function(){return new N.Socket().write('a')})]
=> ["THROW TypeError: The \"options\" or \"port\" argument must be specified [ERR_MISSING_ARGS]","THROW TypeError: The \"port\" argument must be specified [ERR_MISSING_ARGS]","THROW RangeError: Port should be >= 0 and < 65536. Received 70000 [ERR_SOCKET_BAD_PORT]",{"on":"[fn ]","once":"[fn ]","close":"[fn ]","closeAllConnections":"[fn ]","listen":"[fn ]","address":"[fn ]","getConnections":"[fn ]","ref":"[fn ]","unref":"[fn ]","listening":false,"maxConnections":0,"__jsc_stream_wrapped__":true,"__jsc_internal_conn__":"[fn ]","setTimeout":"[fn ]"},"THROW Error: Port should be >= 0 and < 65536. Received -1. [ERR_SOCKET_BAD_PORT]",null,"object","object",true]
~ 3 "THROW TypeError: The \"options\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | OPEN
~ 4 "THROW RangeError: Port should be >= 0 and < 65536. Received -1. [ERR_SOCKET_BAD_PORT]" | OPEN
~ 8 false | OPEN
(async function(){var s=H.createServer(function(q,r){body(q).then(function(b){r.setHeader('X-A','1');r.writeHead(201,{'Content-Type':'t/x'});r.write('a');r.end(q.method+q.url+b+q.headers['x-q'])})}),p=await lis(s);var r=await new Promise(function(ok){var q=H.request({port:p,host:'127.0.0.1',path:'/p?q',method:'POST',headers:{'X-Q':'z'}},ok);q.write('B');q.end('C')});var o=[r.statusCode,r.headers['x-a'],r.headers['content-type'],await body(r),r instanceof H.IncomingMessage,s instanceof H.Server];s.close();return o})()
=> [201,"1","undef","aPOST/p?qBCz",true,true]
~ 2 "t/x" | OPEN
(async function(){var s=H.createServer(function(q,r){r.end(q.url)}),p=await lis(s);var a=await new Promise(function(ok){H.get('http://127.0.0.1:'+p+'/one',ok)}),b=await body(a),c=await new Promise(function(ok){H.get({port:p,host:'127.0.0.1',path:'/two'},ok)}),d=await body(c);s.close();return [a.statusCode,b,d,a.httpVersion,a.complete]})()
=> [200,"/one","/two","1.1",true]
(async function(){var o=[],s=H.createServer(function(q,r){o.push(q instanceof H.IncomingMessage,r instanceof H.ServerResponse,q.method,q.httpVersion,r.headersSent,r.statusCode,r.getHeader('q'),r.setHeader('Q',['a','b'])===r,r.getHeader('q'),r.hasHeader('Q'),r.getHeaderNames(),r.removeHeader('q'),r.hasHeader('q'),typeof r.socket);r.statusCode=404;r.end('no',function(){});o.push(r.headersSent,r.writableEnded)}),p=await lis(s);var q=H.get('http://127.0.0.1:'+p+'/'),r=(await on(q,'response'))[0];o.push(q instanceof H.ClientRequest,r.statusCode,await body(r));s.close();return o})()
=> [true,true,"GET","1.1",false,200,"undef",true,"[\"a\",\"b\"]",true,["q"],{"statusCode":404,"headersSent":true,"finished":true,"writableEnded":true,"writableFinished":true,"socket":{"encrypted":false,"remoteAddress":"127.0.0.1","remotePort":63519,"localAddress":"127.0.0.1","localPort":14116,"remoteFamily":"IPv4"},"on":"[fn ]","once":"[fn ]","setHeader":"[fn ]","getHeader":"[fn ]","removeHeader":"[fn ]","appendHeader":"[fn ]","getHeaderNames":"[fn ]","getHeaders":"[fn ]","hasHeader":"[fn ]","flushHeaders":"[fn ]","setTimeout":"[fn ]","writeHead":"[fn ]","write":"[fn ]","end":"[fn ]","req":{"method":"GET","url":"/","headers":{"user-agent":"ReportCrash (unknown version) CFNetwork/1335.0.3.4 Darwin/21.6.0","accept-language":"en-US,en;q=0.9","host":"127.0.0.1:14116","accept":"*/*","connection":"keep-alive","accept-encoding":"gzip, deflate"},"complete":true,"httpVersion":"1.1","rawHeaders":["Host","127.0.0.1:14116","Accept","*/*","Accept-Language","en-US,en;q=0.9","Connection","keep-alive","Accept-Encoding","gzip, deflate","User-Agent","ReportCrash (unknown version) CFNetwork/1335.0.3.4 Darwin/21.6.0"],"socket":{"encrypted":false,"remoteAddress":"127.0.0.1","remotePort":63519,"localAddress":"127.0.0.1","localPort":14116,"remoteFamily":"IPv4"},"on":"[fn ]","once":"[fn ]","setEncoding":"[fn ]","pause":"[fn ]","resume":"[fn ]","destroy":"[fn ]","setTimeout":"[fn ]"}},false,"object",true,true,true,404,"no"]
~ 8 ["a","b"] | OPEN
~ 11 "undef" | OPEN
(async function(){var q=H.request({port:1,host:'127.0.0.1'});q.end();var e=(await on(q,'error'))[0];return [e.code,e.message]})()
=> ["ECONNREFUSED","Could not connect to the server."]
[H.validateHeaderName('X-A'),X(function(){return H.validateHeaderName('a b')}),X(function(){return H.validateHeaderName('')}),X(function(){return H.validateHeaderName()}),H.validateHeaderValue('a','b'),X(function(){return H.validateHeaderValue('a','b\nc')}),X(function(){return H.validateHeaderValue('a')}),X(function(){return H.validateHeaderValue('a',5)}),H.STATUS_CODES[404],H.METHODS.indexOf('GET')>=0]
=> ["undef","THROW TypeError: Header name must be a valid HTTP token [\"a b\"] [ERR_INVALID_HTTP_TOKEN]","THROW TypeError: Header name must be a valid HTTP token [ERR_INVALID_HTTP_TOKEN]","THROW TypeError: Header name must be a valid HTTP token [ERR_INVALID_HTTP_TOKEN]","undef","THROW TypeError: Invalid character in header content [\"a\"] [ERR_INVALID_CHAR]","THROW TypeError: Invalid value \"undefined\" for header \"a\" [ERR_HTTP_INVALID_HEADER_VALUE]","undef","Not Found",true]
~ 2 "THROW TypeError: Header name must be a valid HTTP token [\"\"] [ERR_INVALID_HTTP_TOKEN]" | OPEN
~ 3 "THROW TypeError: Header name must be a valid HTTP token [\"undefined\"] [ERR_INVALID_HTTP_TOKEN]" | OPEN
[X(function(){return H.request('nope')}),X(function(){return H.get('nope')}),X(function(){return typeof H.createServer()}),X(function(){return typeof new H.Server()}),X(function(){return typeof H.Server()}),X(function(){return H.createServer('a')})]
=> ["THROW TypeError: Invalid URL [ERR_INVALID_URL]","THROW TypeError: Invalid URL [ERR_INVALID_URL]","object","object","object",{"listen":"[fn ]","close":"[fn ]","address":"[fn ]","on":"[fn ]","once":"[fn ]","setTimeout":"[fn ]","ref":"[fn ]","unref":"[fn ]","getConnections":"[fn ]","timeout":0,"listening":false,"maxConnections":0,"headersTimeout":60000,"keepAliveTimeout":5000,"requestTimeout":300000,"maxBodySize":8388608}]
~ 5 "THROW TypeError: The \"options\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | OPEN
(async function(){var s=HS.createServer(function(q,r){r.end('S'+(q instanceof HS.IncomingMessage)+(r instanceof HS.ServerResponse))}),p=await lis(s);var a=await new Promise(function(ok){http.get('http://127.0.0.1:'+p+'/',ok)});var b=await body(a);s.close();return [b,s instanceof HS.Server,HS.Server===H.Server,HS.createServer===H.createServer,Object.keys(HS).sort()]})()
=> ["Sfalsetrue",true,true,true,["IncomingMessage","Server","ServerResponse","createServer"]]
~ 0 "Struetrue" | OPEN
(async function(){var s=H.createServer(function(q,r){body(q).then(function(b){r.writeHead(203,{'X-B':'q','Content-Type':'application/json'});r.end(JSON.stringify([q.method,q.headers['x-c'],b]))})}),p=await lis(s),u='http://127.0.0.1:'+p+'/f';var a=await fetch(u,{method:'POST',headers:{'X-C':'v'},body:'bb'}),j=await a.json(),b=await fetch(u);var t=await b.text(),c=await fetch(new Request(u,{method:'PUT',body:'zz'}));var r=[a.status,a.ok,a.headers.get('x-b'),a.url===u,a.type,a.redirected,j,t,await c.json(),a instanceof Response];s.close();return r})()
=> [203,true,null,true,"basic","undef",["POST","v","bb"],"[\"GET\",null,\"\"]",["PUT",null,"zz"],true]
~ 2 "q" | OPEN
~ 5 false | OPEN
fetch('http://127.0.0.1:1/')
=> REJECT THROW TypeError: fetch failed
fetch()
=> REJECT THROW TypeError: Invalid URL: 
fetch('zz')
=> REJECT THROW TypeError: Invalid URL: zz
(async function(){var a=new AbortController();a.abort();return fetch('http://127.0.0.1:1/',{signal:a.signal})})()
=> REJECT THROW AbortError: This operation was aborted [20]
(async function(){var s=H.createServer(function(q,r){if(q.url==='/a'){r.writeHead(302,{Location:'/b'});r.end()}else r.end('B'+q.url)}),p=await lis(s),u='http://127.0.0.1:'+p;var a=await fetch(u+'/a'),m=await fetch(u+'/a',{redirect:'manual'}),e=await fetch(u+'/a',{redirect:'error'}).catch(E);var r=[a.status,a.redirected,a.url===u+'/b',await a.text(),m.status,m.headers.get('location'),e];s.close();return r})()
=> [302,"undef",false,"",302,null,"[Response]"]
~ 0 200 | OPEN
~ 1 true | OPEN
~ 2 true | OPEN
~ 3 "B/b" | OPEN
~ 5 "/b" | OPEN
~ 6 "THROW TypeError: fetch failed" | OPEN
(async function(){var s=H.createServer(function(q,r){r.setHeader('X-Z','1');r.end('xhr'+q.method)}),p=await lis(s);var x=new XMLHttpRequest(),l=[];x.onreadystatechange=function(){l.push(x.readyState)};x.open('POST','http://127.0.0.1:'+p+'/',true);x.setRequestHeader('a','b');await new Promise(function(ok){x.onloadend=ok;x.send('d')});s.close();return [l,x.status,x.responseText,x.getResponseHeader('x-z'),x.response]})()
=> [[1,2,3,4],200,"xhrPOST","1","xhrPOST"]
(async function(){var a=U.createSocket('udp4'),b=new U.Socket('udp4');await new Promise(function(ok){a.bind(0,'127.0.0.1',ok)});var g=on(a,'message'),n=await CB(function(cb){b.send('ping',a.address().port,'127.0.0.1',cb)}),m=await g;var r=[n,String(m[0]),m[1].address,m[1].family,m[1].size,a instanceof U.Socket,a.address().family,b.type];a.close();b.close();return r})()
=> [[null],"ping","127.0.0.1","IPv4",4,true,"IPv4","undef"]
~ 0 [null,4] | OPEN
~ 7 "udp4" | OPEN
[X(function(){return U.createSocket()}),X(function(){return U.createSocket('tcp')}),X(function(){return typeof U.createSocket({type:'udp4'})}),X(function(){return U.Socket('udp4')}),X(function(){return new U.Socket()})]
=> ["THROW TypeError: Missing socket type [ERR_MISSING_ARGS]","THROW TypeError: Bad socket type. Must be udp4 or udp6 [ERR_SOCKET_BAD_TYPE]","object","[emitter]","THROW TypeError: Missing socket type [ERR_MISSING_ARGS]"]
~ 0 "THROW TypeError: Bad socket type. Must be udp4 or udp6 [ERR_SOCKET_BAD_TYPE]" | OPEN
~ 4 "THROW TypeError: Bad socket type. Must be udp4 or udp6 [ERR_SOCKET_BAD_TYPE]" | OPEN
[Array.isArray(T.getCiphers()),T.getCiphers().length>3,typeof T.createSecureContext(),typeof T.createSecureContext({}),X(function(){return T.connect()}),X(function(){return typeof T.createServer()}),X(function(){return typeof new T.Server()}),X(function(){return typeof T.TLSSocket()}),X(function(){return typeof new T.TLSSocket(new N.Socket())}),X(function(){return T.createServer('a')})]
=> [true,true,"object","object","THROW TypeError: The \"options\" or \"port\" argument must be specified [ERR_MISSING_ARGS]","object","object","object","object",{"on":"[fn ]","once":"[fn ]","listen":"[fn ]","close":"[fn ]","closeAllConnections":"[fn ]","address":"[fn ]","getConnections":"[fn ]","ref":"[fn ]","unref":"[fn ]","addContext":"[fn ]","getTicketKeys":"[fn ]","setTicketKeys":"[fn ]","__jsc_stream_wrapped__":true,"__jsc_internal_secure__":"[fn ]","setTimeout":"[fn ]"}]
~ 1 false | OPEN
~ 5 "THROW Error: TLS is not available in this build [ERR_FEATURE_UNAVAILABLE_ON_PLATFORM]" | OPEN
~ 6 "THROW Error: TLS is not available in this build [ERR_FEATURE_UNAVAILABLE_ON_PLATFORM]" | OPEN
~ 8 "THROW Error: Socket is closed [ERR_SOCKET_CLOSED]" | OPEN
~ 9 "THROW TypeError: The \"options\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | OPEN
(async function(){var c=T.connect({port:1,host:'127.0.0.1'}),e=(await on(c,'error'))[0];return [c instanceof T.TLSSocket,e.code,e.message]})()
=> [true,"ECONNREFUSED","Connection refused"]
~ * REJECT THROW Error: TLS is not available in this build [ERR_FEATURE_UNAVAILABLE_ON_PLATFORM] | OPEN
(async function(){var S=require('https'),q=S.request({port:1,host:'127.0.0.1'});q.end();var e=(await on(q,'error'))[0],g=S.get('https://127.0.0.1:1/'),f=(await on(g,'error'))[0];return [e.code,e.message,f.code,X(function(){return typeof S.createServer({})}),X(function(){return typeof S.createServer()}),Object.keys(S).sort()]})()
=> ["ECONNREFUSED","Could not connect to the server.","ECONNREFUSED","object","object",["createServer","get","request"]]
~ 0 "ERR_FEATURE_UNAVAILABLE_ON_PLATFORM" | OPEN
~ 1 "TLS is not available in this build" | OPEN
~ 2 "ERR_FEATURE_UNAVAILABLE_ON_PLATFORM" | OPEN
~ 3 "THROW Error: TLS is not available in this build [ERR_FEATURE_UNAVAILABLE_ON_PLATFORM]" | OPEN
~ 4 "THROW Error: TLS is not available in this build [ERR_FEATURE_UNAVAILABLE_ON_PLATFORM]" | OPEN
~ 5 ["Agent","Server","createServer","get","globalAgent","request"] | OPEN
(async function(){var L=require('internal/lookup'),HL=require('internal/http_lookup');return [X(function(){return typeof L.wrapConnect(isNaN)}),X(function(){return typeof L.wrapSend(isNaN)}),X(function(){return L.wrapConnect()}),X(function(){return HL.wrapRequest()}),X(function(){return HL.wrapRequest({})})]})()
=> ["THROW TypeError: undefined is not an object (evaluating 'options.host')","THROW TypeError: undefined is not an object (evaluating 'options.lookup')","THROW TypeError: undefined is not an object (evaluating 'options.host')","THROW TypeError: undefined is not an object (evaluating 'config.request')","[fn ]"]
~ 1 "undefined" | OPEN
~ 3 "THROW TypeError: undefined is not an object (evaluating 'setup.request')" | OPEN
(async function(){var W=new WebSocketServer({port:0,host:'127.0.0.1'});await on(W,'listening');var l=[],p=W.address().port;W.on('connection',function(s,q){l.push('conn',q&&q.url);s.on('message',function(m,b){l.push('srv '+m+' '+b);s.send('re:'+m)})});var c=new WebSocket('ws://127.0.0.1:'+p+'/w');await on(c,'open');c.send('hey');var m=await on(c,'message');var r=[String(m[0]),m.length,m[1],c.readyState,c.url,W.clients&&(W.clients.size||W.clients.length)];c.close(1000,'bye');var k=await on(c,'close');r.push(k[0],String(k[1]),c.readyState,l,W instanceof WebSocketServer,WebSocket.Server===WebSocketServer);W.close();return r})()
=> ["re:hey",2,false,1,"ws://127.0.0.1:63533/w",1,1000,"bye",3,["conn","/w","srv hey false"],true,true]
~ 4 "ws://127.0.0.1:44817/w" | OPEN
[X(function(){return new WebSocket()}),X(function(){return new WebSocketServer()}),X(function(){return typeof new WebSocket.Server({noServer:true})})]
=> ["THROW Error: WebSocket: url required","[emitter]","object"]
~ 0 "[emitter]" | OPEN
~ 1 "THROW TypeError: One and only one of the \"port\", \"server\", or \"noServer\" options must be specified" | OPEN
]=====])
section("cp", [=====[var C=require('child_process'),DF='/bin/df',IOS=process.platform==='darwin',LONG=IOS?['/usr/bin/vm_stat',['5']]:['/bin/sleep',['5']];function col(s){var t='';s.on('data',function(c){t+=c});return function(){return t}}]=====], [=====[)
[C.execFileSync(DF,['/']).length>20,typeof C.execFileSync(DF,['/']),Buffer.isBuffer(C.execFileSync(DF,['/'],{encoding:'buffer'}))]
=> [true,"string",false]
~ 2 true | OPEN
(function(){var r=C.spawnSync(DF,['/']);return [r.status,r.signal,String(r.stdout).length>20,String(r.stderr),typeof r.pid,r.output&&r.output.length,Object.keys(r).sort(),r.error]})()
=> [0,null,true,"","number",3,["output","pid","signal","status","stderr","stdout"],"undef"]
(function(){var r=C.spawnSync(DF,['/nope_x']);return [r.status,r.signal,String(r.stdout).length,String(r.stderr).length>5]})()
=> [1,null,0,true]
(function(){var r=C.spawnSync('/nope/x');return [r.status,r.signal,r.error,r.stdout]})()
=> [-1,null,"THROW Error: The file “x” couldn’t be opened because there is no such file.","Buffer(0):"]
~ 2 "THROW Error: The file “x” couldn’t be opened because there is no such file. [ENOENT]" | OPEN
X(function(){return C.execFileSync('/nope/x')})
=> "THROW Error: The file “x” couldn’t be opened because there is no such file."
~ * "THROW Error: The file “x” couldn’t be opened because there is no such file. [ENOENT]" | OPEN
(function(){try{C.execFileSync(DF,['/nope_x'])}catch(e){return [e.name,e.message,e.status,e.signal,String(e.stderr).length>5,Object.keys(e).sort()]}})()
=> ["Error","Command failed: 1","undef","undef",true,[]]
~ 2 1 | OPEN
~ 3 null | OPEN
~ 5 ["output","pid","signal","status","stderr","stdout"] | OPEN
[X(function(){return C.spawnSync()}),X(function(){return C.execSync()}),X(function(){return C.execFileSync()})]
=> [{"status":-1,"signal":null,"error":"THROW Error: spawnSync: command required"},"THROW Error: execSync: command required","THROW Error: execFileSync: file required"]
~ 1 "THROW TypeError: execSync: command required" | OPEN
~ 2 "THROW Error: spawnSync: command required" | OPEN
[X(function(){return C.spawn()}),X(function(){return C.exec()})]
=> ["THROW TypeError: spawn: command required","THROW TypeError: exec: command required"]
X(function(){return C.execFile()})
=> "THROW TypeError: spawn: command required"
~ * "[emitter]" | OPEN
CB(function(cb){C.execFile(DF,['/'],function(e,o,r){cb(e,typeof o,o.length>20,r)})})
=> ?  not answered by the original
CB(function(cb){C.execFile(DF,['/nope_x'],function(e,o,r){cb(e&&e.name,e&&e.message.slice(0,16),e&&e.code,e&&e.killed,e&&e.signal,typeof (e&&e.cmd),o,r.length>5)})})
=> ["Error","Command failed: ",1,false,null,"undefined","",true]
~ 5 "string" | OPEN
CB(function(cb){C.execFile('/nope/x',function(e,o,r){cb(e,e&&e.code,o,r)})})
=> ["THROW Error: spawn failed","undef","",""]
~ 0 "THROW Error: spawn failed [ENOENT]" | OPEN
~ 1 "ENOENT" | OPEN
(async function(){var p=C.spawn(DF,['/']),o=col(p.stdout),l=[];p.on('exit',function(a,b){l.push('exit',a,b)});var x=await on(p,'close');return [o().length>20,x,l,typeof p.pid,p.exitCode,p.killed,p instanceof C.ChildProcess,p instanceof EventEmitter,p.spawnfile,p.spawnargs]})()
=> [true,[0,null],["exit",0,null],"number",0,false,true,true,"/bin/df",["/bin/df","/"]]
(async function(){var p=C.spawn(LONG[0],LONG[1]);await new Promise(function(ok){setTimeout(ok,50)});var k=p.kill(),x=await on(p,'close');return [k,x,p.killed,p.signalCode]})()
=> [true,[null,"SIG15"],true,"SIG15"]
(async function(){var p=C.spawn('/nope/x');var e=await on(p,'error');return [e,p.pid]})()
=> [["THROW Error: spawn failed"],null]
~ 0 ["THROW Error: spawn failed [ENOENT]"] | OPEN
[X(function(){return typeof new C.ChildProcess()}),X(function(){return new C.ChildProcess() instanceof EventEmitter})]
=> ["object",true]
CB(function(cb){C.exec('echo ex',cb)})
=> ["THROW Error: spawn failed","",""]
~ 0 null | OPEN
~ 1 "ex\n" | OPEN
X(function(){return C.execSync('echo ex')})
=> "THROW Error: The file “sh” couldn’t be opened because there is no such file."
~ * "ex\n" | OPEN
]=====])
section("ffi", [=====[var F=bun_ffi,G=__jsc_native_bun_ffi,L1=process.platform==='linux'?'libc.so.6':'/usr/lib/libSystem.B.dylib',B=BunboxStructLite;]=====], [=====[)
[F===require('bun:ffi'),F===require('ffi'),Object.keys(G).filter(function(k){return G[k]!==F[k]})]
=> [true,true,["dlopenEx","wrapId","_gc"]]
~ 2 [] | OPEN
(function(){var l=G.dlopen(L1,{abs:{args:['i32'],returns:'i32'},strlen:{args:['cstring'],returns:'u64'}});var p=G.dlsym(l.handle,'abs');return [l.symbols.abs(-5),l.symbols.strlen('abc'),typeof p,p===l.symbols.abs.ptr,l.close()]})()
=> [5,3,"bigint",true,"undef"]
(function(){var l=F.dlopen(L1,{abs:{args:['i32'],returns:'i32'}}),p=l.symbols.abs.ptr;var f=G.CFunction({ptr:p,args:['i32'],returns:'i32'}),k=G.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}});return [f(-7),k.symbols.q(-8),F.CFunction({ptr:p,args:['i32'],returns:'i32'})(-2),F.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}}).symbols.q(-3),F.dlsym(l.handle,'abs')===p]})()
=> THROW TypeError: CFunction: ptr required
~ * [7,8,2,3,true] | OPEN
(function(){var c=new G.JSCallback(function(){return 1},{args:['ptr','ptr'],returns:'i32'}),r=[typeof c.ptr,c.close()];var d=new F.JSCallback(function(){return 1},{args:[],returns:'i32'});r.push(typeof d.ptr,d.close());return r})()
=> ["bigint","undef","bigint","undef"]
(function(){var m=G.malloc(32),p=m.ptr,r=[typeof p,m.size,G.memset(p,0,32)];var b=new Uint8Array([104,105,0,9]);r.push(typeof G.memcpy(p,b,4),$N(new Uint8Array(G.toArrayBuffer(p,0,4))),$N(G.toBuffer(p,0,3)),new Uint8Array(G.toArrayBufferCopy(p,1,2)),String(G.CString(p)),typeof G.ptr(b),typeof G.ptr64(b),G.free(p));return r})()
=> THROW TypeError: memcpy src: value must be a number, BigInt, or FFI_Int64
~ * ["bigint",32,"undef","undefined","Uint8Array(4):68690009","Buffer(3):686900","Uint8Array(2):6900","hi","bigint","number","undef"] | OPEN
(function(){var m=F.malloc(32),p=m.ptr,r=[typeof p,F.memset(p,65,3)];var b=new Uint8Array([104,105,0,9]);r.push($N(new Uint8Array(F.toArrayBuffer(p,0,3))),typeof F.memcpy(p,b,4),$N(F.toBuffer(p,0,3)),new Uint8Array(F.toArrayBufferCopy(p,1,2)),String(F.CString(p)),F.string(p),typeof F.ptr(b),typeof F.ptr64(b),F.free(p));return r})()
=> THROW TypeError: memcpy src: value must be a number, BigInt, or FFI_Int64
~ * ["bigint","undef","Uint8Array(3):414141","undefined","Buffer(3):686900","Uint8Array(2):6900","hi","hi","bigint","number","undef"] | OPEN
(function(){var p=G.malloc(64).ptr,W=G.write,R=G.read;return [W.i8(p,0,-1),W.u8(p,1,200),W.i16(p,2,-300),W.u16(p,4,65000),W.i32(p,8,-70000),W.u32(p,12,4000000000),W.i64(p,16,-5),W.u64(p,24,7),W.f32(p,32,1.5),W.f64(p,40,-2.25),W.ptr(p,48,p),W.intptr(p,56,99),R.i8(p,0),R.u8(p,1),R.i16(p,2),R.u16(p,4),R.i32(p,8),R.u32(p,12),R.i64(p,16),R.u64(p,24),R.f32(p,32),R.f64(p,40),R.ptr(p,48)===p,typeof R.ptr(p,48),R.intptr(p,56),R.int64(p,16),R.uint64(p,24)]})()
=> THROW SyntaxError: Failed to parse String to BigInt
~ * ["undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef",-1,200,-300,65000,-70000,4000000000,"-5n","7n",1.5,-2.25,true,"bigint","99n",-5,7] | OPEN
(function(){var p=F.malloc(64).ptr,W=F.write,R=F.read;return [W.i64(p,0,-5n),W.u64(p,8,7n),typeof R.i64(p,0),typeof R.u64(p,8),typeof R.int64(p,0),typeof R.uint64(p,8),typeof R.intptr(p,8),R.u8(p),R.u8(p,8)]})()
=> THROW SyntaxError: Failed to parse String to BigInt
~ * ["undef","undef","bigint","bigint","number","number","bigint",251,7] | OPEN
[X(function(){return new F.FFI_Int64(1)}),F.FFI_Int64(5),F.FFI_Int64('7'),F.FFI_Int64.fromHiLo(1,2),G.FFI_Int64.fromHiLo(0,9),G.FFI_Int64(6)]
=> ["THROW TypeError: Objective-C blocks called as constructors must return an object.",5,7,4294967298,9,6]
~ 0 "THROW TypeError: FFI_Int64 cannot be constructed: use a BigInt" | OPEN
(function(){F.cdef('typedef struct { int x; double y; } rj1; enum rj2 { RA, RB = 7 }; int abs(int);');var s=F.new('rj1');s.x=3;s.y=1.5;return [F.sizeof('rj1'),F.alignof('rj1'),F.offsetof('rj1','y'),F.sizeof('int'),F.sizeof('double'),s.x,s.y,typeof F.addressof(s),F.C.RB,F.C.abs(-9)]})()
=> [16,8,8,4,8,3,1.5,"bigint",7,9]
(function(){F.cdef('typedef struct { int x; } rj3;');var s=F.new('rj3'),t=F.typeof('rj3');return [typeof t,X(function(){return F.istype('rj3',s)}),X(function(){return F.istype('int',s)}),X(function(){return F.istype(t,s)}),X(function(){return typeof F.typeof('int')}),X(function(){return F.typeof('zork_q')})]})()
=> ["object",true,false,false,"undefined","undef"]
(function(){var a=F.new('int[3]',[4,5,6]);return [a.length,a[0],a[2],F.sizeof('int'),X(function(){return F.tonumber(5n)}),X(function(){return F.tonumber('6')}),X(function(){return F.tonumber(7)}),X(function(){return F.tonumber()}),X(function(){return F.abi('64bit')}),X(function(){return F.abi('le')}),X(function(){return F.abi('32bit')}),X(function(){return F.abi('win')})]})()
=> [3,4,6,4,"5n",6,7,null,true,true,false,false]
~ 4 5 | OPEN
~ 7 "NaN" | OPEN
(function(){var b=new Uint8Array(6);return [X(function(){return F.fill(b,3,7)}),b,X(function(){return F.copy(b,new Uint8Array([1,2]),2)}),b,X(function(){return F.string(new Uint8Array([97,98,0,99]))}),X(function(){return F.string(F.ptr(b),2)}),X(function(){return F.buffer(F.ptr(b),3)}),X(function(){return F.text(new Uint8Array([97,98,0]))}),X(function(){return F.cast('int',5)})]})()
=> ["undef","Uint8Array(6):000000000000","undef","Uint8Array(6):000000000000","","ArrayBuffer(2):0000","ArrayBuffer(3):000000","",{"__ffi_type":"i32","__ffi_value":5,"toNumber":"[fn toNumber]","valueOf":"[fn valueOf]"}]
~ 1 "Uint8Array(6):010207000000" | OPEN
~ 3 "Uint8Array(6):010207000000" | OPEN
~ 4 "ab" | OPEN
~ 5 "ArrayBuffer(2):0102" | OPEN
~ 6 "ArrayBuffer(3):010207" | OPEN
~ 7 "ab" | OPEN
~ 8 {"__ffi_type":"i32","__ffi_value":5,"toNumber":"[fn number]","valueOf":"[fn number]"} | OPEN
(function(){var l=F.load(L1);F.cdef('long labs(long);');return [l.labs(-4),typeof l._handle]})()
=> [4,"bigint"]
[X(function(){return F.dlopen()}),X(function(){return F.dlopen(L1)}),X(function(){return F.malloc(0)}),X(function(){return F.ptr('a')}),X(function(){return F.CFunction({})}),X(function(){return F.sizeof('zork_q')}),X(function(){return F.new('zork_q')}),X(function(){return F.cdef()})]
=> ["THROW TypeError: dlopen: path is required","THROW TypeError: dlopen: symbols object required","THROW RangeError: malloc: size must be > 0","THROW TypeError: ptr: To convert a string to a pointer, encode it as a buffer","THROW TypeError: CFunction: ptr required","THROW Error: ffi.sizeof: unknown type \"zork_q\"","THROW Error: ffi.new: unknown type \"zork_q\"","THROW Error: ffi.cdef: declarations must be a string"]
[CDefParser.parse('int q(int a, char *b);'),CDefParser.parse('struct s { int a; float b[2]; };'),CDefParser.parse('unsigned long long int v(void);'),CDefParser.parse('typedef int I32;'),X(function(){return CDefParser.parse()}),X(function(){return CDefParser.parse('int (')})]
=> [[{"kind":"function","name":"q","returns":{"base":"int"},"args":[{"type":{"base":"int"},"name":"a"},{"type":{"base":"char","pointers":1},"name":"b"}]}],[{"kind":"struct","name":"s","fields":[{"name":"a","type":{"base":"int"}},{"name":"b","type":{"base":"float","array":2}}]}],[{"kind":"function","name":"v","returns":{"base":"unsigned long long"},"args":[{"type":{"base":"void"},"name":null}]}],[{"kind":"typedef","name":"I32","type":{"base":"int"}}],"THROW TypeError: undefined is not an object (evaluating 'input.charAt')","THROW SyntaxError: Expected \"*\" or whitespace but end of input found."]
~ 4 "THROW SyntaxError: Expected \"*\", [a-zA-Z0-9_], [a-zA-Z_], or whitespace but end of input found." | OPEN
~ 5 "THROW SyntaxError: Expected \"*\", [a-zA-Z_], or whitespace but \"(\" found." | OPEN
(function(){try{CDefParser.parse('int abs(int x)')}catch(e){return [e.name,e.message,e.expected,e.found,e.location,e.format([{source:undefined,text:'int abs(int x)'}]),X(function(){return e.format([])})]}})()
=> ["SyntaxError","Expected \";\" or whitespace but end of input found.",[{"type":"other","description":"whitespace"},{"type":"literal","text":";","ignoreCase":false}],null,{"source":"undef","start":{"offset":14,"line":1,"column":15},"end":{"offset":14,"line":1,"column":15}},"Error: Expected \";\" or whitespace but end of input found.\n --> undefined:1:15\n  |\n1 | int abs(int x)\n  |               ^","Error: Expected \";\" or whitespace but end of input found.\n at undefined:1:15"]
(function(){var e=new CDefParser.SyntaxError('m',['x'],'y',{source:'S',start:{offset:0,line:1,column:1},end:{offset:1,line:1,column:2}});return [e.name,e.message,e.expected,e.found,e.location,e.format([{source:'S',text:'abc'}]),X(function(){return typeof CDefParser.SyntaxError('q')})]})()
=> ["SyntaxError","m",["x"],"y",{"source":"S","start":{"offset":0,"line":1,"column":1},"end":{"offset":1,"line":1,"column":2}},"Error: m\n --> S:1:1\n  |\n1 | abc\n  | ^","object"]
(function(){var P=B.struct({a:B.bool(),b:B.i8(),c:B.u8(),d:B.i16(),e:B.u16(),f:B.i32(),g:B.u32(),h:B.i64(),i:B.u64(),j:B.f32(),k:B.f64()});var o=B.instantiate(P);o.a=true;o.b=-3;o.c=250;o.d=-300;o.e=65000;o.f=-70000;o.g=4000000000;o.h=-5n;o.i=6n;o.j=1.5;o.k=2.25;return [B.sizeOf(P),o.a,o.b,o.c,o.d,o.e,o.f,o.g,o.h,o.i,o.j,o.k,o,new Uint8Array(B.getInstanceBuffer(o)).length]})()
=> [48,true,-3,250,-300,65000,-70000,4000000000,-5,6,1.5,2.25,{"_buffer":"ArrayBuffer(48):01fdfa00d4fee8fd90eefeff00286beefbffffffffffffff06000000000000000000c03f000000000000000000000240","_baseOffset":0,"_field":{"type":"struct","fields":{"a":{"type":"bool","default":"undef"},"b":{"type":"i8","default":"undef"},"c":{"type":"u8","default":"undef"},"d":{"type":"i16","default":"undef"},"e":{"type":"u16","default":"undef"},"f":{"type":"i32","default":"undef"},"g":{"type":"u32","default":"undef"},"h":{"type":"i64","default":"undef"},"i":{"type":"u64","default":"undef"},"j":{"type":"f32","default":"undef"},"k":{"type":"f64","default":"undef"}},"order":["a","b","c","d","e","f","g","h","i","j","k"],"isUnion":false},"_pack":8,"_freed":false,"toObject":"[fn toObject]","toJSON":"[fn toJSON]","free":"[fn free]"},48]
~ 12 {"_buffer":"ArrayBuffer(48):01fdfa00d4fee8fd90eefeff00286beefbffffffffffffff06000000000000000000c03f000000000000000000000240","_baseOffset":0,"_field":{"type":"struct","fields":{"a":{"type":"bool","default":"undef"},"b":{"type":"i8","default":"undef"},"c":{"type":"u8","default":"undef"},"d":{"type":"i16","default":"undef"},"e":{"type":"u16","default":"undef"},"f":{"type":"i32","default":"undef"},"g":{"type":"u32","default":"undef"},"h":{"type":"i64","default":"undef"},"i":{"type":"u64","default":"undef"},"j":{"type":"f32","default":"undef"},"k":{"type":"f64","default":"undef"}},"order":["a","b","c","d","e","f","g","h","i","j","k"],"isUnion":false},"_pack":8,"_freed":false,"toObject":"[fn object]","toJSON":"[fn object]","free":"[fn free]"} | OPEN
(function(){return ['bool','i8','u8','i16','u16','i32','u32','i64','u64','f32','f64','string','ptrAny'].map(function(k){return k+' '+X(function(){return B.sizeOf(B[k]())})})})()
=> ["bool 1","i8 1","u8 1","i16 2","u16 2","i32 4","u32 4","i64 8","u64 8","f32 4","f64 8","string 8","ptrAny 8"]
(function(){var P=B.struct({s:B.string(),p:B.ptrAny(),q:B.pointer(B.i32()),r:B.array(B.u8(),4)});var o=B.instantiate(P);o.r[1]=9;return [B.sizeOf(P),o.r[1],o.r.length,o.s,o.p,o.q,B.sizeOf(B.array(B.i32(),5)),B.sizeOf(B.pointer(B.i32()))]})()
=> [32,9,4,"0n","0n",0,20,8]
~ 5 "0n" | OPEN
(function(){var U=B.union({i:B.u32(),f:B.f32(),b:B.array(B.u8(),4)}),u=B.instantiate(U);u.f=1;return [B.sizeOf(U),u.i,u.f,u.b[3]]})()
=> [4,1065353216,1,63]
(function(){var P=B.struct({a:B.u8(7),b:B.u32()}),o=B.instantiate(P),b=B.getInstanceBuffer(o),v=B.view(F.ptr(new Uint8Array(b)),P);v.b=5;return [o.a,o.b,v.a,b.byteLength,X(function(){return B.instantiate()}),X(function(){return B.view()}),X(function(){return B.getInstanceBuffer({})}),X(function(){return B.sizeOf()}),X(function(){return B.struct()}),X(function(){return B.array()})]})()
=> [7,5,7,8,"THROW TypeError: undefined is not an object (evaluating 'field.fields')","THROW Error: view: ptr required","THROW Error: Instance buffer not found. Is this a valid struct instance?",8,{"type":"struct","fields":{},"order":[],"isUnion":false},{"type":"array","to":"undef","length":1}]
~ 9 {"type":"array","to":"undef","length":"undef"} | OPEN
(function(){var l=F.dlopen(L1,{abs:{args:['i32'],returns:'i32'}}),p=l.symbols.abs.ptr64;var f=G.CFunction({ptr:p,args:['i32'],returns:'i32'}),k=G.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}});return [f(-7),k.symbols.q(-8),F.CFunction({ptr:p,args:['i32'],returns:'i32'})(-2),F.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}}).symbols.q(-3),F.dlsym(l.handle,'abs')===l.symbols.abs.ptr]})()
=> ?  not answered by the original
(function(){var m=G.malloc(32),p=m.ptr,b=new Uint8Array([104,105,0,9]);G.memset(p,0,32);return [typeof G.memcpy(p,G.ptr(b),4),$N(new Uint8Array(G.toArrayBuffer(p,0,4))),$N(G.toBuffer(p,0,3)),new Uint8Array(G.toArrayBufferCopy(p,1,2)),typeof G.ptr(b),typeof G.ptr64(b),G.free(p)]})()
=> ?  not answered by the original
(function(){var m=F.malloc(32),p=m.ptr,b=new Uint8Array([104,105,0,9]);F.memset(p,0,32);return [typeof F.memcpy(p,F.ptr(b),4),$N(new Uint8Array(F.toArrayBuffer(p,0,4))),$N(F.toBuffer(p,0,3)),new Uint8Array(F.toArrayBufferCopy(p,1,2)),F.free(p)]})()
=> ?  not answered by the original
(function(){var p=G.malloc(64).ptr,W=G.write,R=G.read;G.memset(p,0,64);return [W.i8(p,0,-1),W.u8(p,1,200),W.i16(p,2,-300),W.u16(p,4,65000),W.i32(p,8,-70000),W.u32(p,12,4000000000),W.f32(p,32,1.5),W.f64(p,40,-2.25),R.i8(p,0),R.u8(p,1),R.i16(p,2),R.u16(p,4),R.i32(p,8),R.u32(p,12),R.f32(p,32),R.f64(p,40)]})()
=> ?  not answered by the original
(function(){var p=G.malloc(16).ptr,W=G.write,R=G.read;G.memset(p,0,16);return [W.i64(p,0,-5n),W.u64(p,8,7n),R.i64(p,0),R.u64(p,8),R.int64(p,0),R.uint64(p,8)]})()
=> ?  not answered by the original
(function(){var p=G.malloc(16).ptr,W=G.write,R=G.read;G.memset(p,0,16);return [W.ptr(p,0,p),R.ptr(p,0)===p,typeof R.ptr(p,0),W.intptr(p,8,99n),R.intptr(p,8)]})()
=> ?  not answered by the original
CDefParser.parse('int (*)(int)',{startRule:'TypeExpression'})
=> ?  not answered by the original
(function(){var p=G.FFI_Int64.prototype;return X(function(){return p.add(1)})})()
=> 0
(function(){var p=G.FFI_Int64.prototype;return ['and','cmp','eq','gt','lt','mul','neg','not','or','shl','shr','sub','xor','toBigInt','toHex','toNumber'].map(function(k){return k+' '+X(function(){return p[k](1)})})})()
=> ["and 0","cmp 0","eq false","gt false","lt false","mul 0","neg 0","not 0","or 0","shl 0","shr 0","sub 0","xor 0","toBigInt undefined","toHex 0x0","toNumber 0"]
~ 2 "eq 0" | OPEN
~ 3 "gt 0" | OPEN
~ 4 "lt 0" | OPEN
~ 13 "toBigInt 0" | OPEN
~ 14 "toHex 0" | OPEN
X(function(){return typeof G.FFI_Int64.prototype.toString()})
=> "string"
~ * "number" | OPEN
X(function(){return F.FFI_Int64()})
=> 0
X(function(){return F.FFI_Int64.fromHiLo()})
=> 0
~ * "THROW TypeError: Invalid argument type in ToBigInt operation" | OPEN
(function(){var r=X(function(){return B.setupStruct({pointer:8})});return [typeof r,B.sizeOf(B.ptrAny())]})()
=> ["undefined",8]
X(function(){return typeof F._cleanup()})
=> "undefined"
]=====])
section("fs", [=====[var n=__jsc_native_fs,P=n.promises,W=function(f,s){n.writeFileSync(D+'/'+f,s===undefined?'0123456789':s);return D+'/'+f},R=function(f){return n.readFileSync(D+'/'+f,'utf8')},no=D+'/none/x',wait=function(t){return new Promise(function(ok){setTimeout(ok,t)})};]=====], [=====[)
[n===fs,n===require('fs'),P===require('fs/promises'),P===fs.promises]
=> [true,true,true,true]
[n.accessSync(W('a')),X(function(){return n.accessSync(no)}),X(function(){return n.accessSync()}),n.existsSync(W('a')),n.existsSync(no),n.existsSync(),n.existsSync(5)]
=> THROW TypeError: fs.existsSync: path must be a string [ERR_INVALID_ARG_TYPE]
~ * ["undef","THROW Error: ENOENT: No such file or directory, access '<D>/none/x' [ENOENT]","THROW TypeError: fs.accessSync: path must be a string [ERR_INVALID_ARG_TYPE]",true,false,false,false] | OPEN
CB(function(cb){n.access(W('a'),cb)})
=> [null,"undef"]
CB(function(cb){n.access(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, access '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.exists(W('a'),cb)})
=> [true]
P.access(W('a'))
=> "undef"
P.access(no)
=> REJECT THROW Error: ENOENT: No such file or directory, access '<D>/none/x' [ENOENT]
[n.writeFileSync(D+'/w1','xé'),R('w1'),n.writeFileSync(D+'/w1',Buffer.from([1,2])),n.readFileSync(D+'/w1'),n.writeFileSync(D+'/w1','6162','hex'),R('w1'),n.appendFileSync(D+'/w1','++'),R('w1'),n.appendFileSync(D+'/w2new',Buffer.from('q')),R('w2new'),X(function(){return n.writeFileSync(no,'a')}),X(function(){return n.appendFileSync(no,'a')}),X(function(){return n.writeFileSync(D+'/w1',5)}),X(function(){return n.writeFileSync()})]
=> ["undef","xé","undef","Buffer(2):0102","undef","6162","undef","6162++","undef","q","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW TypeError: fs.writeFileSync: data must be a string or an ArrayBuffer [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.writeFileSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
~ 5 "ab" | OPEN
~ 7 "ab++" | OPEN
~ 13 "THROW TypeError: fs.writeFileSync: data must be a string or an ArrayBuffer [ERR_INVALID_ARG_TYPE]" | OPEN
CB(function(cb){n.writeFile(D+'/w3','abc',cb)})
=> [null,"undef"]
CB(function(cb){n.appendFile(W('w4','a'),'bc',function(e){cb(e,R('w4'))})})
=> [null,"abc"]
CB(function(cb){n.readFile(W('r1'),cb)})
=> [null,"Buffer(10):30313233343536373839"]
CB(function(cb){n.readFile(W('r1'),'utf8',cb)})
=> [null,"0123456789"]
CB(function(cb){n.readFile(W('r1'),{encoding:'hex'},cb)})
=> [null,"0123456789"]
~ 1 "30313233343536373839" | OPEN
CB(function(cb){n.readFile(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]",null]
(async function(){var a=await P.writeFile(D+'/p1','P');var b=await P.appendFile(D+'/p1','Q');return [a,b,await P.readFile(D+'/p1','utf8'),await P.readFile(D+'/p1')]})()
=> ["undef","undef","PQ","Buffer(2):5051"]
P.readFile(no)
=> REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]
P.writeFile(no,'a')
=> REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]
P.appendFile(no,'a')
=> REJECT THROW Error: EIO: Input/output error, open '<D>/none/x' [EIO]
~ * REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT] | OPEN
[n.readFileSync(W('r2')),n.readFileSync(W('r2'),'utf8'),n.readFileSync(W('r2'),{encoding:'utf8'}),X(function(){return n.readFileSync(no)}),X(function(){return n.readFileSync(D)}),X(function(){return n.readFileSync()})]
=> ["Buffer(10):30313233343536373839","0123456789","0123456789","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW Error: EISDIR: Is a directory, open '<D>' [EISDIR]","THROW TypeError: fs.readFileSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
[n.chmodSync(W('c1'),0o600),n.statSync(D+'/c1').mode&511,X(function(){return n.chmodSync(no,0o600)}),X(function(){return n.chmodSync(W('c1'))})]
=> ["undef",384,"THROW Error: ENOENT: No such file or directory, chmod '<D>/none/x' [ENOENT]","THROW TypeError: fs.chmodSync: mode must be a number [ERR_INVALID_ARG_TYPE]"]
CB(function(cb){n.chmod(W('c1'),0o640,function(e){cb(e,n.statSync(D+'/c1').mode&511)})})
=> [null,416]
(async function(){return [await P.chmod(W('c1'),0o604),n.statSync(D+'/c1').mode&511]})()
=> ["undef",388]
P.chmod(no,0o600)
=> REJECT THROW Error: ENOENT: No such file or directory, chmod '<D>/none/x' [ENOENT]
(function(){var u=n.statSync(W('o1'));return [n.chownSync(D+'/o1',u.uid,u.gid),n.lchownSync(D+'/o1',u.uid,u.gid),X(function(){return n.chownSync(no,u.uid,u.gid)}),X(function(){return n.lchownSync(no,u.uid,u.gid)})]})()
=> ["undef","undef","THROW Error: ENOENT: No such file or directory, chown '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, lchown '<D>/none/x' [ENOENT]"]
CB(function(cb){var u=n.statSync(W('o1'));n.chown(D+'/o1',u.uid,u.gid,cb)})
=> [null,"undef"]
CB(function(cb){var u=n.statSync(W('o1'));n.lchown(D+'/o1',u.uid,u.gid,cb)})
=> [null,"undef"]
(async function(){var u=n.statSync(W('o1'));return [await P.chown(D+'/o1',u.uid,u.gid),await P.lchown(D+'/o1',u.uid,u.gid)]})()
=> ["undef","undef"]
[X(function(){return n.lchmodSync(W('l1'),0o600)}),n.statSync(D+'/l1').mode&511,X(function(){return n.lchmodSync(no,0o600)})]
=> ["undef",384,"THROW Error: ENOENT: No such file or directory, lchmod '<D>/none/x' [ENOENT]"]
CB(function(cb){n.lchmod(W('l1'),0o600,cb)})
=> [null,"undef"]
P.lchmod(W('l1'),0o600)
=> "undef"
[n.copyFileSync(W('s1','cp'),D+'/s2'),R('s2'),X(function(){return n.copyFileSync(no,D+'/s3')}),X(function(){return n.copyFileSync(W('s1'),D+'/s2',n.constants.COPYFILE_EXCL)}),X(function(){return n.copyFileSync(D+'/s1')})]
=> ["undef","cp","THROW Error: ENOENT: No such file or directory, copyfile '<D>/none/x' [ENOENT]","undef","THROW TypeError: fs.copyFileSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
~ 3 "THROW Error: EEXIST: File exists, copyfile '<D>/s1' [EEXIST]" | OPEN
CB(function(cb){n.copyFile(W('s1','c2'),D+'/s4',function(e){cb(e,R('s4'))})})
=> [null,"c2"]
(async function(){return [await P.copyFile(W('s1','c3'),D+'/s5'),R('s5')]})()
=> ["undef","c3"]
P.copyFile(no,D+'/s6')
=> REJECT THROW Error: ENOENT: No such file or directory, copyfile '<D>/none/x' [ENOENT]
(function(){n.mkdirSync(D+'/t1/in',{recursive:true});W('t1/in/f','F');return [n.cpSync(D+'/t1',D+'/t2',{recursive:true}),R('t2/in/f'),X(function(){return n.cpSync(D+'/t1',D+'/t3')}),X(function(){return n.cpSync(no,D+'/t4')}),n.cpSync(D+'/t1/in/f',D+'/t5'),R('t5')]})()
=> ["undef","F","THROW Error: EISDIR: Is a directory, cp '<D>/t1' [EISDIR]","THROW Error: ENOENT: No such file or directory, cp '<D>/none/x' [ENOENT]","undef","F"]
CB(function(cb){n.mkdirSync(D+'/t1/in',{recursive:true});W('t1/in/f','F');n.cp(D+'/t1',D+'/t6',{recursive:true},function(e){cb(e,R('t6/in/f'))})})
=> [null,"F"]
(function(){var f=n.openSync(W('fd1'),'r+'),b=Buffer.alloc(4),r=[typeof f,n.readSync(f,b,0,4,2),b.toString(),n.writeSync(f,'XY',1),n.writeSync(f,Buffer.from('ZQ'),0,1,5),n.fsyncSync(f),n.fdatasyncSync(f),n.fstatSync(f).size,n.ftruncateSync(f,4),n.fstatSync(f).size,n.closeSync(f),R('fd1')];r.push(X(function(){return n.closeSync(9999)}),X(function(){return n.readSync(9999,b,0,1,0)}),X(function(){return n.fstatSync(9999)}),X(function(){return n.fsyncSync(9999)}),X(function(){return n.ftruncateSync(9999,1)}),X(function(){return n.openSync(no,'r')}),X(function(){return n.openSync(W('fd1'),'zz')}),X(function(){return n.writeSync(9999,'a')}));return r})()
=> ["number",4,"2345",2,1,"undef","undef",10,"undef",4,"undef","XY23","THROW Error: EBADF: Bad file descriptor, close [EBADF]","THROW Error: EBADF: Bad file descriptor, read [EBADF]","THROW Error: EBADF: Bad file descriptor, fstat [EBADF]","THROW Error: EBADF: Bad file descriptor, fsync [EBADF]","THROW Error: EBADF: Bad file descriptor, ftruncate [EBADF]","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW Error: fs.openSync: invalid flags [ERR_INVALID_ARG_VALUE]","THROW Error: EBADF: Bad file descriptor, write [EBADF]"]
~ 11 "0XY3" | OPEN
(function(){var f=n.openSync(D+'/fd2','w');var a=[n.writeSync(f,'ab'),n.writeSync(f,'cd'),n.closeSync(f),R('fd2')];f=n.openSync(D+'/fd2','a');a.push(n.writeSync(f,'ef'));n.closeSync(f);a.push(R('fd2'));f=n.openSync(D+'/fd2','r');var b=Buffer.alloc(3);a.push(n.readSync(f,b,0,3),b.toString(),n.readSync(f,b,0,3,3),b.toString(),n.readSync(f,b,0,3,100));n.closeSync(f);return a})()
=> [2,2,"undef","abcd",2,"abcdef",3,"abc",3,"def",0]
CB(function(cb){n.open(W('fd3'),'r',function(e,f){var b=Buffer.alloc(3);n.read(f,b,0,3,1,function(e2,k,b2){n.close(f,function(e3){cb(e,typeof f,e2,k,b2===b,b.toString(),e3)})})})})
=> [null,"number",null,3,true,"123",null]
CB(function(cb){n.open(no,'r',cb)})
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.open(W('fd4'),'r+',function(e,f){n.write(f,Buffer.from('WXYZ'),1,2,3,function(e2,k,b){n.fsync(f,function(e3){n.fdatasync(f,function(e4){n.ftruncate(f,6,function(e5){n.fstat(f,function(e6,s){n.closeSync(f);cb(e2,k,String(b),e3,e4,e5,e6,s&&s.size,R('fd4'))})})})})})})})
=> [null,2,"WXYZ",null,null,null,null,6,"012XY5"]
CB(function(cb){n.close(9999,cb)})
=> ["THROW Error: EBADF: Bad file descriptor, close [EBADF]",null]
CB(function(cb){n.fstat(9999,cb)})
=> ["THROW Error: EBADF: Bad file descriptor, fstat [EBADF]",null]
(function(){var s=n.statSync(W('st')),l=n.lstatSync(D+'/st');return [s.size,s.isFile(),s.isDirectory(),s.isSymbolicLink(),typeof s.mode,typeof s.mtimeMs,s.mtime instanceof Date,typeof s.ino,s.nlink,Object.keys(s).sort(),l.size,n.statSync(D).isDirectory(),X(function(){return n.statSync(no)}),X(function(){return n.lstatSync(no)}),X(function(){return n.statSync()})]})()
=> [10,true,false,false,"number","number",false,"number",1,["atime","atimeMs","blksize","blocks","ctime","ctimeMs","dev","gid","ino","isDirectory","isFile","isSymbolicLink","mode","mtime","mtimeMs","nlink","path","size","uid"],10,true,"THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, lstat '<D>/none/x' [ENOENT]","THROW TypeError: fs.statSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
~ 6 true | OPEN
~ 9 ["atime","atimeMs","birthtime","birthtimeMs","blksize","blocks","ctime","ctimeMs","dev","gid","ino","mode","mtime","mtimeMs","nlink","rdev","size","uid"] | OPEN
CB(function(cb){n.stat(W('st'),function(e,s){cb(e,s.size)})})
=> [null,10]
CB(function(cb){n.lstat(W('st'),function(e,s){cb(e,s.size)})})
=> [null,10]
CB(function(cb){n.stat(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.lstat(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, lstat '<D>/none/x' [ENOENT]",null]
(async function(){return [(await P.stat(W('st'))).size,(await P.lstat(W('st'))).isFile()]})()
=> [10,true]
P.stat(no)
=> REJECT THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]
P.lstat(no)
=> REJECT THROW Error: ENOENT: No such file or directory, lstat '<D>/none/x' [ENOENT]
(function(){try{n.unlinkSync(D+'/ln');}catch(e){}try{n.unlinkSync(D+'/hl')}catch(e){}return [n.symlinkSync(W('tg'),D+'/ln'),n.readlinkSync(D+'/ln'),n.lstatSync(D+'/ln').isSymbolicLink(),n.linkSync(W('tg'),D+'/hl'),n.statSync(D+'/hl').nlink,n.realpathSync(D+'/ln').slice(-3),X(function(){return n.readlinkSync(W('tg'))}),X(function(){return n.symlinkSync('a',D+'/ln')}),X(function(){return n.linkSync(no,D+'/hl2')}),X(function(){return n.realpathSync(no)}),n.unlinkSync(D+'/ln'),n.unlinkSync(D+'/hl'),X(function(){return n.unlinkSync(no)})]})()
=> ["undef","<D>/tg",true,"undef",2,"/tg","THROW Error: EINVAL: Invalid argument, readlink '<D>/tg' [EINVAL]","THROW Error: EEXIST: File exists, symlink '<D>/ln' [EEXIST]","THROW Error: ENOENT: No such file or directory, link '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, realpath '<D>/none/x' [ENOENT]","undef","undef","THROW Error: ENOENT: No such file or directory, unlink '<D>/none/x' [ENOENT]"]
CB(function(cb){try{n.unlinkSync(D+'/ln2')}catch(e){}n.symlink(W('tg'),D+'/ln2',function(e){n.readlink(D+'/ln2',function(e2,p){n.realpath(D+'/ln2',function(e3,q){n.unlink(D+'/ln2',function(e4){cb(e,e2,p,e3,q&&q.slice(-3),e4,n.existsSync(D+'/ln2'))})})})})})
=> [null,null,"<D>/tg",null,"/tg",null,false]
CB(function(cb){try{n.unlinkSync(D+'/hl3')}catch(e){}n.link(W('tg'),D+'/hl3',cb)})
=> [null,"undef"]
(async function(){try{n.unlinkSync(D+'/ln3')}catch(e){}try{n.unlinkSync(D+'/hl4')}catch(e){}return [await P.symlink(W('tg'),D+'/ln3'),await P.readlink(D+'/ln3'),(await P.realpath(D+'/ln3')).slice(-3),await P.link(W('tg'),D+'/hl4'),await P.unlink(D+'/ln3'),n.existsSync(D+'/ln3')]})()
=> ["undef","<D>/tg","/tg","undef","undef",false]
P.unlink(no)
=> REJECT THROW Error: ENOENT: No such file or directory, unlink '<D>/none/x' [ENOENT]
P.readlink(no)
=> REJECT THROW Error: ENOENT: No such file or directory, readlink '<D>/none/x' [ENOENT]
P.realpath(no)
=> REJECT THROW Error: ENOENT: No such file or directory, realpath '<D>/none/x' [ENOENT]
P.symlink('a',W('tg'))
=> REJECT THROW Error: EEXIST: File exists, symlink '<D>/tg' [EEXIST]
P.link(no,D+'/q')
=> REJECT THROW Error: ENOENT: No such file or directory, link '<D>/none/x' [ENOENT]
(function(){n.rmSync(D+'/m1',{recursive:true,force:true});return [n.mkdirSync(D+'/m1'),X(function(){return n.mkdirSync(D+'/m1')}),X(function(){return n.mkdirSync(D+'/m9/a/b')}),n.mkdirSync(D+'/m1/a/b',{recursive:true}),n.mkdirSync(D+'/m1/a/b',{recursive:true}),n.readdirSync(D+'/m1'),n.rmdirSync(D+'/m1/a/b'),X(function(){return n.rmdirSync(no)}),n.rmSync(D+'/m1',{recursive:true}),n.existsSync(D+'/m1'),X(function(){return n.rmSync(no)}),n.rmSync(no,{force:true}),n.rmSync(W('rf')),n.existsSync(D+'/rf'),X(function(){n.mkdirSync(D+'/m2');return n.rmSync(D+'/m2')}),n.rmdirSync(D+'/m2')]})()
=> ["undef","THROW Error: EEXIST: File exists, mkdir '<D>/m1' [EEXIST]","THROW Error: ENOENT: No such file or directory, mkdir '<D>/m9/a/b' [ENOENT]","undef","undef",["a"],"undef","THROW Error: ENOENT: No such file or directory, rmdir '<D>/none/x' [ENOENT]","undef",false,"THROW Error: ENOENT: No such file or directory, rm '<D>/none/x' [ENOENT]","undef","undef",false,"THROW Error: EISDIR: Is a directory, rm '<D>/m2' [EISDIR]","undef"]
CB(function(cb){n.rmSync(D+'/m3',{recursive:true,force:true});n.mkdir(D+'/m3',function(e){n.readdir(D+'/m3',function(e2,l){n.rmdir(D+'/m3',function(e3){cb(e,e2,l,e3,n.existsSync(D+'/m3'))})})})})
=> [null,null,[],null,false]
CB(function(cb){n.rmdir(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, rmdir '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.readdir(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, scandir '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.mkdir(D+'/none/a/b',cb)})
=> ["THROW Error: ENOENT: No such file or directory, mkdir '<D>/none/a/b' [ENOENT]",null]
(async function(){n.rmSync(D+'/m4',{recursive:true,force:true});var a=await P.mkdir(D+'/m4');W('m4/z');W('m4/b');var l=await P.readdir(D+'/m4');await P.rm(D+'/m4',{recursive:true});var b=n.existsSync(D+'/m4');await P.mkdir(D+'/m5');var c=await P.rmdir(D+'/m5');return [a,l.sort(),b,c]})()
=> ["undef",["b","z"],false,"undef"]
P.rm(no)
=> REJECT THROW Error: ENOENT: No such file or directory, rm '<D>/none/x' [ENOENT]
P.rmdir(no)
=> REJECT THROW Error: ENOENT: No such file or directory, rmdir '<D>/none/x' [ENOENT]
P.readdir(no)
=> REJECT THROW Error: ENOENT: No such file or directory, scandir '<D>/none/x' [ENOENT]
P.mkdir(D+'/none/a/b')
=> REJECT THROW Error: ENOENT: No such file or directory, mkdir '<D>/none/a/b' [ENOENT]
(function(){n.rmSync(D+'/m6',{recursive:true,force:true});n.mkdirSync(D+'/m6/sub',{recursive:true});W('m6/f');var l=n.readdirSync(D+'/m6',{withFileTypes:true}).sort(function(a,b){return a.name<b.name?-1:1});return [l.map(function(d){return [d.name,d.isFile(),d.isDirectory(),d.isSymbolicLink()]}),X(function(){return n.readdirSync(no)}),X(function(){return n.readdirSync(W('ff'))})]})()
=> THROW TypeError: d.isSymbolicLink is not a function. (In 'd.isSymbolicLink()', 'd.isSymbolicLink' is undefined)
~ * [[["f",true,false,false],["sub",false,true,false]],"THROW Error: ENOENT: No such file or directory, scandir '<D>/none/x' [ENOENT]","THROW Error: ENOTDIR: Not a directory, scandir '<D>/ff' [ENOTDIR]"] | OPEN
(async function(){n.rmSync(D+'/m7',{recursive:true,force:true});n.mkdirSync(D+'/m7');W('m7/f');var d=n.opendirSync(D+'/m7'),a=d.readSync(),b=d.readSync();var r=[d.path,a&&a.name,b,d.closeSync()];r.push(X(function(){return n.opendirSync(no)}));return r})()
=> ["<D>/m7","f",null,"undef","THROW Error: ENOENT: No such file or directory, opendir '<D>/none/x' [ENOENT]"]
CB(function(cb){n.rmSync(D+'/m8',{recursive:true,force:true});n.mkdirSync(D+'/m8');n.opendir(D+'/m8',function(e,d){cb(e,typeof d.read,d.path);d.closeSync()})})
=> [null,"function","<D>/m8"]
(function(){var a=n.mkdtempSync(D+'/tmp-');return [a.indexOf(D+'/tmp-')===0,a.length-D.length,n.statSync(a).isDirectory(),X(function(){return n.mkdtempSync(no+'/q-')})]})()
=> [true,11,true,"THROW Error: ENOENT: No such file or directory, mkdtemp '<D>/none/x/q-' [ENOENT]"]
~ 3 "THROW Error: ENOENT: No such file or directory, mkdtemp '<D>/none/x/q-XXXXXX' [ENOENT]" | OPEN
CB(function(cb){n.mkdtemp(D+'/tm2-',function(e,p){cb(e,p&&p.length-D.length)})})
=> [null,11]
(async function(){return (await P.mkdtemp(D+'/tm3-')).length-D.length})()
=> 11
[n.renameSync(W('n1'),D+'/n2'),n.existsSync(D+'/n1'),R('n2'),X(function(){return n.renameSync(no,D+'/n3')})]
=> ["undef",false,"0123456789","THROW Error: ENOENT: No such file or directory, rename '<D>/none/x' [ENOENT]"]
CB(function(cb){n.rename(W('n1'),D+'/n4',cb)})
=> [null,"undef"]
CB(function(cb){n.rename(no,D+'/n4',cb)})
=> ["THROW Error: ENOENT: No such file or directory, rename '<D>/none/x' [ENOENT]",null]
P.rename(W('n1'),D+'/n5')
=> "undef"
P.rename(no,D+'/n5')
=> REJECT THROW Error: EEXIST: File exists, rename '<D>/none/x' [EEXIST]
~ * REJECT THROW Error: ENOENT: No such file or directory, rename '<D>/none/x' [ENOENT] | OPEN
[n.truncateSync(W('tr'),3),R('tr'),n.truncateSync(D+'/tr'),n.statSync(D+'/tr').size,X(function(){return n.truncateSync(no,1)})]
=> ["undef","012","undef",0,"THROW Error: ENOENT: No such file or directory, truncate '<D>/none/x' [ENOENT]"]
CB(function(cb){n.truncate(W('tr'),4,function(e){cb(e,R('tr'))})})
=> [null,"0123"]
(async function(){return [await P.truncate(W('tr'),5),R('tr')]})()
=> ["undef","01234"]
P.truncate(no,1)
=> REJECT THROW Error: ENOENT: No such file or directory, truncate '<D>/none/x' [ENOENT]
[n.utimesSync(W('ut'),1000000000,1000000001),n.statSync(D+'/ut').mtimeMs,X(function(){return n.utimesSync(no,1,1)}),n.utimesSync(D+'/ut',new Date(5000000),new Date(6000000)),n.statSync(D+'/ut').mtimeMs,n.lutimesSync(D+'/ut',1000000002,1000000003),n.statSync(D+'/ut').mtimeMs,X(function(){return n.lutimesSync(no,1,1)})]
=> ["undef",1000000001000,"THROW Error: ENOENT: No such file or directory, utimes '<D>/none/x' [ENOENT]","undef",6000000000,"undef",1000000003000,"THROW Error: ENOENT: No such file or directory, lutimes '<D>/none/x' [ENOENT]"]
~ 4 6000000 | OPEN
~ 7 "THROW Error: ENOENT: No such file or directory, lutime '<D>/none/x' [ENOENT]" | OPEN
CB(function(cb){n.utimes(W('ut'),1000000000,1000000001,function(e){cb(e)})})
=> [null]
CB(function(cb){n.lutimes(W('ut'),1000000000,1000000001,function(e){cb(e)})})
=> [null]
(async function(){return [await P.utimes(W('ut'),1000000000,1000000001),await P.lutimes(W('ut'),1000000000,1000000001)]})()
=> ["undef","undef"]
P.utimes(no,1,1)
=> REJECT THROW Error: ENOENT: No such file or directory, utimes '<D>/none/x' [ENOENT]
P.lutimes(no,1,1)
=> REJECT THROW Error: ENOENT: No such file or directory, lutimes '<D>/none/x' [ENOENT]
~ * REJECT THROW Error: ENOENT: No such file or directory, lutime '<D>/none/x' [ENOENT] | OPEN
(async function(){var h=await P.open(W('fh'),'r+');var r=[Object.prototype.toString.call(h),typeof h.fd,h instanceof n.FileHandle,await h.readFile('utf8')];r.push((await h.stat()).size);var b=Buffer.alloc(2);var x=await h.read(b,0,2,4);r.push(x.bytesRead,b.toString());var y=await h.write('QQ',0);r.push(y.bytesWritten);r.push(await h.truncate(5),await h.close(),R('fh'));return r})()
=> ["[object Object]","number",true,"0123456789",10,2,"45",2,"undef","undef","01234"]
~ 10 "QQ234" | OPEN
P.open(no,'r')
=> REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]
(async function(){var h=await P.open(W('fh2',''),'w');var r=[await h.writeFile('hello'),await h.appendFile('!'),await h.sync(),await h.datasync(),await h.chmod(0o600),await h.utimes(1,1)];await h.close();r.push(R('fh2'));return r})()
=> REJECT THROW TypeError: h.appendFile is not a function. (In 'h.appendFile('!')', 'h.appendFile' is undefined)
~ * REJECT THROW TypeError: h.chmod is not a function. (In 'h.chmod(0o600)', 'h.chmod' is undefined) | OPEN
(async function(){var r=n.createReadStream(W('rs')),s='',l=[];r.on('open',function(f){l.push('open',typeof f)});r.on('data',function(c){s+=c});r.on('close',function(){l.push('close')});await on(r,'end');await wait(10);return [s,l,r.path,r.bytesRead,r instanceof n.ReadStream]})()
=> ["0123456789",["open","number","close"],"<D>/rs",0,true]
~ 3 10 | OPEN
(async function(){var r=n.createReadStream(W('rs'),{start:2,end:5,encoding:'utf8'}),l=[];r.on('data',function(c){l.push(c)});await on(r,'end');return l})()
=> ["2345"]
(async function(){var r=n.createReadStream(W('rs'),{highWaterMark:4,encoding:'utf8'}),l=[];r.on('data',function(c){l.push(c)});await on(r,'end');return l})()
=> ["0123","4567","89"]
(async function(){var r=n.createReadStream(no);return on(r,'error')})()
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]"]
(async function(){var w=n.createWriteStream(D+'/ws'),a=w.write('ab');w.write(Buffer.from('c'));w.end('d');await on(w,'finish');await wait(10);return [a,R('ws'),w.bytesWritten,w.path,w instanceof n.WriteStream]})()
=> [true,"abcd",4,"<D>/ws",true]
(async function(){W('ws2');var w=n.createWriteStream(D+'/ws2',{flags:'a'});w.end('++');await on(w,'finish');await wait(10);return R('ws2')})()
=> "0123456789++"
(async function(){var w=n.createWriteStream(no);return on(w,'error')})()
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]"]
(async function(){var r=new n.ReadStream(W('rs3')),s='';r.on('data',function(c){s+=c});await on(r,'end');var w=new n.WriteStream(D+'/ws3');w.end('W');await on(w,'finish');await wait(10);return [s,R('ws3')]})()
=> ["0123456789","W"]
(async function(){W('wt');var l=[],w=n.watch(D+'/wt',function(e,f){l.push(e,f)});await wait(150);W('wt','new');await wait(400);w.close();return [w instanceof n.FSWatcher,l.slice(0,2)]})()
=> [true,["rename","wt"]]
~ 1 ["change","wt"] | OPEN
[X(function(){return n.watch(no)}),X(function(){return typeof new n.FSWatcher()}),X(function(){return typeof new n.FileHandle(5)})]
=> [{"path":"<D>/none/x","on":"[fn ]","once":"[fn ]","close":"[fn ]","ref":"[fn ]","unref":"[fn ]"},"THROW TypeError: fs.watch: path must be a string [ERR_INVALID_ARG_TYPE]","object"]
~ 0 "THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]" | OPEN
~ 1 "object" | OPEN
[X(function(){return n.readFile(D+'/a')}),X(function(){return n.stat(D+'/a')}),X(function(){return n.writeFile(D+'/a','b')}),X(function(){return n.mkdir(D+'/zz1')}),X(function(){return n.unlink(D+'/zz9')})]
=> ["THROW TypeError: fs.readFile: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.stat: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.writeFile: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.mkdir: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.unlink: callback must be a function [ERR_INVALID_ARG_TYPE]"]
]=====])
sys.log(('refjs: %d equal, %d different on purpose, %d not compared'):format(count.equal, count.purpose, count.open))
if #bad > 0 then error(#bad .. ' answers changed\n' .. table.concat(bad, '\n'), 0) end
