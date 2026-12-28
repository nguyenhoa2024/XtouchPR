-- JavaScript names of the jscore runtime that no other test called. Expectations: Node.js and WHATWG documentation; the odd ones (FFI_Int64 methods give 0) are noted in docs/ORIGINAL-20261225.md.
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local c, bad, n = js.context(), {}, 0
for q, want in ([=[
var u=new URL('http://h/p?a=1');u._updateSearchFromParams('b=2');return [u.search,u.href.indexOf('b=2')>0] ==> ["?b=2",true]
var u=new URL('http://h/p?a=1');u.searchParams.append('c','chữ');var s=u.search;u.searchParams._syncToURL();return [s,u.search===s] ==> ["?a=1&c=ch%E1%BB%AF",true]
var p=new URLSearchParams();p._parseString('x=1&y=2&x=3');return [p.getAll('x'),p.get('y')] ==> [["1","3"],"2"]
var p=new URLSearchParams('a=1');p._resetFromString('z=9');return p.toString() ==> z=9
var f=require('bun:ffi').FFI_Int64.prototype;return ['toBigInt','toHex','mul','neg','lt','gt','cmp','and','xor','shl','shr'].map(function(k){return typeof f[k]+Number(f[k].call(5,3))}) ==> ["functionNaN","function0","function0","function0","function0","function0","function0","function0","function0","function0","function0"]
var F=__jsc_native_bun_ffi.FFI_Int64;return [F(5),F('7'),F(),F.fromHiLo(1,2)] ==> [5,7,0,4294967298]
var b=__jsc_native_bun_ffi,p=b.ptr64(new Uint8Array(4));return [typeof p,p>0] ==> ["number",true]
var b=__jsc_native_bun_ffi,a=new Uint8Array(16),p=b.ptr(a);b.write.i64(p,0,-5n);b.write.intptr(p,8,77n);return [String(b.read.i64(p,0)),String(b.read.uint64(p,0)),String(b.read.intptr(p,8))] ==> ["-5","18446744073709551611","77"]
return ['64bit','le','hardfp','32bit','be'].map(function(k){return bun_ffi.abi(k)}) ==> [true,true,true,false,false]
return [String(bun_ffi.tonumber(5n)),bun_ffi.tonumber('6'),bun_ffi.tonumber({toNumber:function(){return 9}})] ==> ["5",6,9]
var a=new Uint8Array([1,2,3,4]),v=bun_ffi.buffer(bun_ffi.ptr(a),3);return [Object.prototype.toString.call(v),Array.from(new Uint8Array(v))] ==> ["[object ArrayBuffer]",[1,2,3]]
return [bun_ffi.istype('int',5),bun_ffi.istype('int',null),bun_ffi.istype('int',{})] ==> [false,false,false]
return [typeof bun_ffi._cleanup,bun_ffi._cleanup(),typeof bun_ffi.dlopen] ==> ["function",null,"function"]
var E=new CDefParser.SyntaxError('m',[],'x',{});return [E.name,E.message,E instanceof Error,E.found] ==> ["SyntaxError","m",true,"x"]
try{CDefParser.parse('int (')}catch(e){return [e instanceof CDefParser.SyntaxError,e.name]}return 'parsed' ==> [true,"SyntaxError"]
var e=__node_internal.defineErrorCode(new Error('m'),'E_X');return [e.code,Object.keys(e),e.message] ==> ["E_X",[],"m"]
var a=require('assert'),e=new a.AssertionError({actual:1,expected:2,operator:'strictEqual'});return [e.name,e.code,e.actual,e.expected,e.operator,a.strict.AssertionError===a.AssertionError,a.strict.strict===a.strict] ==> ["AssertionError","ERR_ASSERTION",1,2,"strictEqual",true,true]
try{require('assert').strict.equal(1,'1')}catch(e){return e.code}return 'equal' ==> ERR_ASSERTION
var o=require('os');return [o.endianness(),typeof o.arch(),o.arch().length>0,o.platform()===process.platform,o.cpus().length===o.availableParallelism(),o.cpus().length>0,typeof o.cpus()[0].model,__jsc_native_os.availableParallelism()===o.availableParallelism(),__jsc_native_os.cpus().length===o.cpus().length] ==> ["LE","string",true,true,true,true,"string",true,true]
var F=require('form-data'),G=require('node:form-data'),f=new F();f._generateBoundary();var b=f.getBoundary();return [F===G,/^-{26}[0-9a-f]{24}$/.test(b)] ==> [true,true]
var F=require('form-data'),f=new F();f.append('a','b');return [f.getLengthSync()>0,typeof f._lengthRetriever,typeof f._trackLength] ==> [true,"function","function"]
var r=null,F=require('form-data'),f=new F();f._lengthRetriever({httpVersion:'1.1',headers:{'content-length':'12'}},function(e,v){r=[e,v]});return r ==> [null,12]
var w=require('stream/web');return [w.ReadableStreamDefaultController===ReadableStreamDefaultController,w.ReadableByteStreamController===ReadableByteStreamController,w.ReadableStreamBYOBRequest===ReadableStreamBYOBRequest,w.TransformStreamDefaultController===TransformStreamDefaultController,w.WritableStreamDefaultController===WritableStreamDefaultController] ==> [true,true,true,true,true]
var s=require('stream');return [s.Stream===s||s.Stream.Readable===s.Readable,typeof s.Stream] ==> [true,"function"]
var t=require('tls');return [typeof t.Server,typeof t.TLSSocket,t.TLSSocket.prototype instanceof require('net').Socket] ==> ["function","function",true]
var h=require('http'),i=__jsc_native_http,s=__jsc_native_http_server;return [i.ClientRequest===h.ClientRequest,i.IncomingMessage===h.IncomingMessage,i.Server===h.Server,i.ServerResponse===h.ServerResponse,s.IncomingMessage===h.IncomingMessage,s.ServerResponse===h.ServerResponse,__jsc_native_net.Server===require('net').Server] ==> [true,true,true,true,true,true,true]
var f=require('fs'),i=__jsc_native_fs;return ['FSWatcher','FileHandle','ReadStream','WriteStream'].map(function(k){return typeof i[k]===typeof f[k]&&(k==='FileHandle'||i[k]===f[k])}) ==> [true,true,true,true]
return [typeof WebSocket.Server,typeof new WebSocket.Server({noServer:true}).close] ==> ["function","function"]
var l=require('internal/lookup'),r=[];l.resolveHost('127.0.0.1',{lookup:function(h,o,cb){cb(null,'10.0.0.9',4)}},function(e,a,f){r.push(e,a,f)});return [typeof l.defaultLookup,typeof l.wrapSend] ==> ["function","function"]
var l=require('internal/lookup'),r=[];l.resolveHost('a.test',{lookup:function(h,o,cb){cb(null,'10.0.0.9',4)}},function(e,a,f){r.push(e,a,f)});return r ==> [null,"10.0.0.9",4]
var log=[];function*g(){var a=yield 1;log.push(a);return 'end'}var it=g();asyncGeneratorStep(it,function(v){log.push('done '+v)},function(e){log.push('err '+e)},function(){},function(){},'next');asyncGeneratorStep(it,function(v){log.push('done '+v)},function(){},function(){},function(){},'next','x');return log ==> ["x","done end"]
return ['record','recordEnd','screenshot','takeHeapSnapshot'].map(function(k){return typeof console[k]+' '+(function(){try{return typeof console[k]({})}catch(e){return 'threw'}})()}) ==> ["function undefined","function undefined","function undefined","function undefined"]
var s=BunboxStructLite,t=s.struct({a:s.bool(true),b:s.i64(-3n),p:s.ptrAny()}),o=s.instantiate(t);return [s.setupStruct(),s.sizeOf(s.i64()),s.sizeOf(s.bool()),s.sizeOf(t),o.a,String(o.b),s.sizeOf(s.pointer(s.ptrAny()))] ==> [null,8,1,24,true,"-3",8]
var k;new ReadableStream({type:'bytes',start(c){k=c}});return [k.byobRequest,typeof ReadableStream.prototype._close,typeof ReadableStream.prototype._cancelSteps] ==> [null,"function","function"]
var d=__jsc_native_dns;return ['_resolve4WithServers','_resolve6WithServers','_resolveWithServers','_reverseWithServers'].map(function(k){return typeof d[k]}) ==> ["function","function","function","function"]
]=]):gmatch('([^\n]*) ==> ([^\n]*)') do
  local v, e = c:eval("(function(){try{var r=(function(){" .. q .. "})();return typeof r==='string'?r:JSON.stringify(r)}catch(x){return 'THROW '+x.name+': '+x.message+' '+x.code}})()")
  local got = (v and v:to_string() or 'ERR ' .. tostring(e)):gsub('\n', '\\n') n = n + 1
  if got ~= want then bad[#bad + 1] = q .. '\n   got  ' .. got:sub(1, 500) .. '\n   want ' .. want:sub(1, 500) end
end
if #bad > 0 then error(#bad .. ' of ' .. n .. ' answers differ:\n' .. table.concat(bad, '\n'), 0) end
sys.log('MATRIX OK')
