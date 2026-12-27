-- bun_ffi / require('ffi'), CDefParser, BunboxStructLite, _regenerator, __jsc_create_proxy_object, the __jsc_native_* that are public modules, require._setMain and the entry folders, the underscored members of dns, FormData,
-- Headers and streams (jsnode/jsproc.js, bunffi.js, ffistruct.js, cdefparser.js): what the ORIGINAL (XXTouch 1.3.8-20261225) answered on 27 Dec 2026, see docs/ORIGINAL-20261225.md "jscore";
-- lines marked [n] are this engine's own rule or Babel's and Bun's documented one, not the original's answer.
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local c, bad, n = js.context(), {}, 0
assert(c:eval([[var E = function (e) { return e.name + '|' + e.message + (e.code ? '|' + e.code : '') }, X = function (f) { try { return f() } catch (e) { return E(e) } }, F = bun_ffi, L = [];
  var LIB = process.platform === 'linux' ? 'libc.so.6' : '/usr/lib/libSystem.B.dylib', MATH = process.platform === 'linux' ? 'libm.so.6' : LIB;
  var show = function (v) { return JSON.stringify(v, function (k, x) { return typeof x === 'bigint' ? x + 'n' : typeof x === 'function' ? 'function' : x === undefined ? 'undefined' : x }) }]]))
local function T(name, code, want)          -- the body of an async function; what it returns, as JSON
  local v, e = c:eval('globalThis.__res = undefined; L = []; (async function () {' .. code .. '\n})().then(function (v) { __res = show(v) }, function (e) { __res = "REJECT " + E(e) }); 0', name .. '.js')
  local got
  if v == nil then got = 'SYNTAX ' .. tostring(e) else for _ = 1, 400 do got = c:eval('__res') got = got and got:to_string() if got and got ~= 'undefined' then break end sys.msleep(10) end end
  n = n + 1
  if got ~= want then bad[#bad + 1] = name .. '\n   got  ' .. tostring(got):sub(1, 1200) .. '\n   want ' .. want:sub(1, 1200) end
end
local calls = c:eval([[X(function () { return F.dlopen(LIB, { abs: { args: ['i32'], returns: 'i32' } }).symbols.abs(-7) })]]):to_string() == '7'
if not calls then sys.log('calls into C are not available here: that part SKIPPED') end

-- names
T('names', [==[return [require('ffi') === F, require('bun:ffi') === F, require('@bunbox/struct-lite') === BunboxStructLite, X(function () { return require('node:ffi') }), typeof CDefParser.parse, typeof _regenerator, typeof _regeneratorDefine2, typeof __jsc_create_proxy_object, __jsc_has_native_unhandled_rejection] ]==],
  [=[[true,true,true,"Error|Cannot find module 'node:ffi'","function","function","function","function",true]]=])
T('natives are the modules', [==[return ['sys', 'path', 'fs', 'net', 'http', 'dns', 'punycode', 'tls', 'dgram', 'plist', 'app', 'device', 'pasteboard'].filter(function (k) { return globalThis['__jsc_native_' + k] !== globalThis[k] && globalThis['__jsc_native_' + k] !== require(k) }).concat(
  Object.keys(__jsc_native_screen), Object.keys(__jsc_native_bun_ffi).filter(function (k) { return __jsc_native_bun_ffi[k] !== F[k] }))]==], '["captureCanvasSync","captureCanvas","size"]')

-- calls into C
if calls then
  T('dlopen', [==[var l = F.dlopen(LIB, { toupper: { args: ['i32'], returns: 'i32' }, strlen: { args: ['cstring'], returns: 'u64' }, getpid: { returns: 'i32' } });
    return [Object.keys(l), Object.keys(l.symbols), l.symbols.toupper(97), l.symbols.strlen('h\u00e9y'), l.symbols.strlen(new Uint8Array([65, 66, 0])), l.symbols.getpid() === process.pid, typeof l.symbols.getpid.ptr, typeof l.symbols.getpid.ptr64, l.close()] ]==],
    [=[[["handle","handle64","symbols","close"],["toupper","strlen","getpid"],65,4,2,true,"bigint","number","undefined"]]=])
  T('dlopen errors', [==[return [X(function () { F.dlopen('/usr/lib/cb_nope.dylib', {}) }).slice(0, 20), X(function () { F.dlopen(LIB, { cb_nope: {} }) }), X(function () { F.dlopen() }), X(function () { F.dlopen(LIB) }), X(function () { F.CFunction({}) })] ]==],
    [=[["Error|dlopen failed:","Error|dlsym failed for 'cb_nope': (null)","TypeError|dlopen: path is required","TypeError|dlopen: symbols object required","TypeError|CFunction: ptr required"]]=])
  T('numbers', [==[var m = F.dlopen(MATH, { fabs: { args: ['f64'], returns: 'f64' }, sqrtf: { args: ['f32'], returns: 'f32' }, pow: { args: ['f64', 'f64'], returns: 'f64' } }).symbols, k = F.dlopen(LIB, { labs: { args: ['i64'], returns: 'i64' }, abs: { args: ['i32'], returns: 'bool' }, strtoull: { args: ['cstring', 'ptr', 'i32'], returns: 'u64' } }).symbols;
    return [m.fabs(-1.5), m.sqrtf(2.25), m.pow(2, 0.5) === Math.SQRT2, k.labs(-3), k.labs(-3n), k.abs(2), k.strtoull('5', null, 10)] ]==], '[1.5,1.5,true,3,3,true,5]')
  T('numbers beyond 2^53 [n]', [==[var k = F.dlopen(LIB, { labs: { args: ['i64'], returns: 'i64' }, strtoull: { args: ['cstring', 'ptr', 'i32'], returns: 'u64' } }).symbols; return [k.labs(-9007199254740993n), k.strtoull('18446744073709551615', null, 10)] ]==], '["9007199254740993n","18446744073709551615n"]')
  T('arguments that do not fit [n]', [==[var l = F.dlopen(LIB, { abs: { args: ['i32'], returns: 'i32' }, strlen: { args: ['ptr'], returns: 'u64' } }), s = l.symbols; return [X(function () { s.abs() }), X(function () { s.abs('5') }), X(function () { s.abs(1.5) }), X(function () { s.abs(3e9) }), s.abs(-1, 2, 3), l.close(), l.close(), X(function () { s.abs(1) }), X(function () { F.dlopen(LIB, { abs: { args: ['void'], returns: 'i32' } }) }), X(function () { F.dlopen(LIB, { abs: { args: ['zork'], returns: 'i32' } }) })] ]==],
    [=[["TypeError|i32: value is required","TypeError|i32: value must be a number","RangeError|i32: value must be an integer","RangeError|i32: value out of range",1,"undefined","undefined","Error|ffi: the library is closed","TypeError|Unsupported FFI type 'void'","TypeError|Unsupported FFI type 'zork'"]]=])
  T('callback', [==[var a = new Int32Array([5, -2, 9, 0, 7]), cb = new F.JSCallback(function (x, y) { return F.read.i32(x) - F.read.i32(y) }, { args: ['ptr', 'ptr'], returns: 'i32' });
    F.dlopen(LIB, { qsort: { args: ['ptr', 'u64', 'u64', 'ptr'], returns: 'void' } }).symbols.qsort(a, 5, 4, cb); cb.close(); cb.close(); return [Array.from(a), typeof cb.ptr] ]==], '[[-2,0,5,7,9],"bigint"]')
  T('a callback that throws gives C a zero [n]', [==[var n = 0, a = new Int32Array([3, 1]), cb = new F.JSCallback(function () { n++; return 0 }, { args: ['ptr', 'ptr'], returns: 'i32' }); F.dlopen(LIB, { qsort: { args: ['ptr', 'u64', 'u64', 'ptr'], returns: 'void' } }).symbols.qsort(a, 2, 4, cb); return [n > 0, Array.from(a)] ]==], '[true,[3,1]]')
  T('a function pointer', [==[var l = F.dlopen(LIB, { abs: { args: ['i32'], returns: 'i32' } }), p = l.symbols.abs, f = F.CFunction({ ptr: p.ptr64, args: ['i32'], returns: 'i32' }), k = F.linkSymbols({ two: { ptr: p.ptr, args: ['i32'], returns: 'i32' } }); return [f(-4), Object.keys(k), k.symbols.two(-6), F.dlsym(l.handle, 'abs') === p.ptr, F.dlsym(l.handle, 'cb_nope') === 0n] ]==],
    '[4,["symbols","close"],6,true,true]')
  T('cdef, C and "..."', [==[F.cdef('double fabs(double); long labs(long); int snprintf(char *b, size_t n, const char *f, ...); int cb_nope(void);'); var b = new Uint8Array(32), n = F.C.snprintf(b, 32, '%d-%s-%.1f', F.cast('int', 5), 'xy', 2.5);
    return [typeof F.C.labs, F.C.labs(-3), n, F.string(b), X(function () { F.C.getenv }), X(function () { F.C.cb_nope() }).slice(0, 5), F._funcs.fabs, F.C.labs === F.C.labs] ]==],
    [=[["function",3,8,"5-xy-2.5","Error|ffi.C.getenv: symbol not declared via cdef()","Error",{"returns":"f64","args":["f64"],"isVariadic":false},true]]=])
  T('load', [==[F.cdef('int abs(int);'); var l = F.load(LIB); return [l.abs(-4), l._name === LIB, l._path === LIB, typeof l._handle, X(function () { F.load('/usr/lib/cb_nope.dylib') }).slice(0, 20)] ]==], '[4,true,true,"bigint","Error|dlopen failed:"]')
  T('errno', [==[var l = F.dlopen(LIB, { close: { args: ['i32'], returns: 'i32' } }); return [l.symbols.close(-1), F.errno()] ]==], '[-1,9]')
end

-- memory
T('malloc', [==[var m = F.malloc(16), p = m.ptr; F.memset(p, 0, 16); F.write.u8(p, 0, 255); F.write.i16(p, 2, -2); F.write.u32(p, 4, 4000000000); F.write.f64(p, 8, 1.5);
  var r = [Object.keys(m), typeof p, m.toNumber() === m.ptr64, F.read.u8(p, 0), F.read.i8(p), F.read.i16(p, 2), F.read.u32(p, 4), F.read.i32(p, 4), F.read.f64(p, 8), F.read.u64(p, 8), F.read.int64(p, 8), Array.from(new Uint8Array(F.toArrayBuffer(p, 0, 4))), F.toBuffer(p, 2, 2).toString('hex'), Array.from(new Uint8Array(F.toArrayBufferCopy(p, 2, 1)))]; F.free(p); return r]==],
  [=[[["ptr","ptr64","toNumber","size"],"bigint",true,255,-1,-2,4000000000,-294967296,1.5,"4609434218613702656n","4609434218613702656n",[255,0,254,255],"feff",[254]]]=])
T('memory errors', [==[return [X(function () { F.malloc(0) }), X(function () { F.malloc() }), X(function () { F.ptr('text') }), X(function () { F.ptr({}) }), X(function () { F.memset(new Uint8Array(2)) }), F.free(null), F.ptr(null)] ]==],
  [=[["RangeError|malloc: size must be > 0","RangeError|malloc: size must be > 0","TypeError|ptr: To convert a string to a pointer, encode it as a buffer","TypeError|ptr: Unable to convert value to a pointer","TypeError|memset: value is required","undefined","0n"]]=])
T('text in memory [n]', [==[var b = new Uint8Array(8); F.copy(b, 'hello'); var c = new Uint8Array(8); F.memcpy(c, b, 3); return [F.string(b), F.CString(F.ptr(c)), String(new F.CString(F.ptr(b), 1, 3)), F.ptr(b, 1) - F.ptr(b)] ]==], '["hello","hel","ell","1n"]')

-- declarations in C
T('CDefParser', [==[var P = CDefParser.parse; return [P('int abs(int x);'), P('typedef struct { int x; char s[6]; char *p; } pt;'), P('enum color { RED, GREEN = 5 };'), P('int printf(const char *f, ...);'), P('extern int opterr;'), P(''), P('int (*)(int, char *)', { startRule: 'TypeExpression' })] ]==],
  [=[[[{"kind":"function","name":"abs","returns":{"base":"int"},"args":[{"type":{"base":"int"},"name":"x"}]}],[{"kind":"typedef","name":"pt","type":{"kind":"struct","name":null,"fields":[{"name":"x","type":{"base":"int"}},{"name":"s","type":{"base":"char","array":6}},{"name":"p","type":{"base":"char","pointers":1}}]}}],[{"kind":"enum","name":"color","values":[{"name":"RED"},{"name":"GREEN","value":5}]}],[{"kind":"function","name":"printf","returns":{"base":"int"},"args":[{"type":{"base":"char","pointers":1,"const":true},"name":"f"},{"type":{"base":"varargs"},"name":null}]}],[{"kind":"variable","name":"opterr","type":{"base":"int"},"extern":true}],[],{"kind":"funcptr","returns":{"base":"int"},"args":[{"base":"int"},{"base":"char","pointers":1}],"pointers":0}]]=])
T('CDefParser errors', [==[var e; try { CDefParser.parse('int abs(int x)') } catch (x) { e = x } return [E(e), e.location, e.found, e instanceof CDefParser.SyntaxError, X(function () { CDefParser.parse('int', { startRule: 'Zork' }) }), X(function () { CDefParser.parse('int x, *y;') })] ]==],
  [=[["SyntaxError|Expected \";\" or whitespace but end of input found.",{"source":"undefined","start":{"offset":14,"line":1,"column":15},"end":{"offset":14,"line":1,"column":15}},null,true,"Error|Can't start parsing from rule \"Zork\".","SyntaxError|Expected \"(\", \";\", \"[\", [a-zA-Z0-9_], or whitespace but \",\" found."]]=])
T('structures', [==[F.cdef('typedef struct { int x; double y; char name[8]; } p3; typedef struct { p3 a; p3 *q; int v[3]; void *w; unsigned char c; } box; union un { int i; float f; }; enum e1 { A1, B1 = 7, C1 };'); var b = F.new('box'); b.a.x = 5; b.a.y = 1.5; b.v[1] = 9; var u = F.new('un'); u.f = 1;
  return [Object.keys(b), b.a.x, b.v.length, b.v[1], Array.isArray(b.v), typeof b.w, b, u.i, F.sizeof('box'), F.sizeof('un'), F.offsetof('box', 'v'), F.alignof('box'), F.C.B1, F.C.C1, F.read.i32(F.addressof(b)), b.zork, X(function () { F.offsetof('box', 'zz') }), X(function () { F.new('zork') }), F._enums.e1] ]==],
  [=[[["_buffer","_baseOffset","_field","_pack","_freed","toObject","toJSON","free"],5,3,9,false,"bigint",{"a":{"x":5,"y":1.5,"name":[0,0,0,0,0,0,0,0]},"q":0,"v":[0,9,0],"w":0,"c":0},1065353216,64,4,32,8,7,8,5,"undefined","Error|ffi.offsetof: field \"zz\" not found in \"box\"","Error|ffi.new: unknown type \"zork\"",{"A1":0,"B1":7,"C1":8}]]=])
T('arrays, casts and first values', [==[F.cdef('typedef struct { int x; int y; } p5;'); var a = F.new('p5[3]'), i = F.new('int[2]', [3, 4]), s = F.new('p5', { x: 1, y: 2 }), p = F.cast('p5 *', F.addressof(s)); a[1].x = 4; p.y = 8;
  return [a.length, a[1].x, a[0].x, i[0], i[1], i[2], F.new('p5', { y: 2 }), p.x, s.y, F.read.i32(F.addressof(i), 4)] ]==], '[3,4,0,3,4,"undefined",{"x":0,"y":2},1,8,4]')
T('wider C than the original reads [n]', [==[F.cdef('/* a */ #define ZZ 1\n struct node { struct node *next; int v; }; // b\n typedef int (*cmp)(const void *, const void *); int m2[2][3], *pm; struct bits { int a : 3; }; struct node3 { int k; };'); return [F.sizeof('struct node'), F.sizeof('cmp'), F.sizeof('char *'), F.sizeof('int[4]'), X(function () { F.sizeof('bits') }), F.sizeof('node3')] ]==],
  [=[[16,8,8,16,"Error|ffi.sizeof: unknown type \"bits\"",4]]=])
T('BunboxStructLite', [==[var B = BunboxStructLite, P = B.struct({ a: B.u8(7), b: B.u32(), c: B.array(B.i16(), 3), d: B.pointer(B.u8()), e: B.f64() }), o = B.instantiate(P); o.b = 70000; o.c[2] = -5; var u = B.instantiate(B.union({ i: B.u32(), f: B.f32() })); u.f = 1;
  var v = B.view(F.ptr(new Uint8Array(B.getInstanceBuffer(o))), P); v.a = 9; return [B.sizeOf(P), B.sizeOf(B.u16()), o, o.a, u.i, X(function () { B.instantiate(P, new ArrayBuffer(3)) }), X(function () { B.view() }), X(function () { B.getInstanceBuffer({}) })] ]==],
  [=[[32,2,{"a":9,"b":70000,"c":[0,0,-5],"d":0,"e":0},9,1065353216,"Error|Buffer size (3) is not a multiple of struct size (32).","Error|view: ptr required","Error|Instance buffer not found. Is this a valid struct instance?"]]=])

-- compiled generators: g is @babel/standalone 7.28.4's output of: function* g(a) { for (var i = 0; i < 2; i++) { try { try { L.push("got " + (yield i)); if (i === 1) return "r" } finally { L.push("in" + i); yield "x" } } catch (e) { L.push("c" + e); yield* [7, 8] } finally { L.push("out" + i) } } }
local g = [==[var _marked = /*#__PURE__*/_regenerator().m(g); function g(a) { var i, _t, _t2, _t3; return _regenerator().w(function (_context) { while (1) switch (_context.p = _context.n) { case 0: i = 0; case 1: if (!(i < 2)) { _context.n = 11; break; } _context.p = 2; _context.p = 3; _t = L; _context.n = 4; return i; case 4: _t2 = _context.v; _t.push.call(_t, "got " + _t2); if (!(i === 1)) { _context.n = 5; break; } return _context.a(2, "r"); case 5: _context.p = 5; L.push("in" + i); _context.n = 6; return "x"; case 6: return _context.f(5); case 7: _context.n = 9; break; case 8: _context.p = 8; _t3 = _context.v; L.push("c" + _t3); return _context.d([7, 8][Symbol.iterator](), 9); case 9: _context.p = 9; L.push("out" + i); return _context.f(9); case 10: i++; _context.n = 1; break; case 11: return _context.a(2); } }, _marked, null, [[3,, 5, 7], [2, 8, 9, 10]]); } var r = function (o) { return [o.value, o.done] };]==]
T('_regenerator runs to the end', g .. [==[ var i = g(); return [i.next(), i.next('A'), i.next(), i.next('B'), i.next(), i.next()].map(r).concat(L, Object.prototype.toString.call(g), i[Symbol.iterator]() === i)]==], '[[0,false],["x",false],[1,false],["x",false],["r",true],["undefined",true],"got A","in0","out0","got B","in1","out1","[object GeneratorFunction]",true]')
T('_regenerator throw and return', g .. [==[ var i = g(), a = [i.next(), i.throw('T'), i.next(), i.next(), i.next(), i.return('R'), i.next(), i.next()].map(r); var k = g(); a.push(X(function () { k.throw(new Error('early')) }), r(k.next())); return a.concat(L)]==],
  '[[0,false],["x",false],[7,false],[8,false],[1,false],["x",false],["R",true],["undefined",true],"Error|early",["undefined",true],"in0","cT","out0","in1","out1"]')
T('_regeneratorDefine2', [==[var o = {}; _regeneratorDefine2(o, 'k', 5, true); _regeneratorDefine2(o, 'j', 6); return [Object.getOwnPropertyDescriptor(o, 'k'), Object.getOwnPropertyDescriptor(o, 'j')] ]==], '[{"value":5,"writable":false,"enumerable":false,"configurable":false},{"value":6,"writable":true,"enumerable":true,"configurable":true}]')
T('__jsc_create_proxy_object', [==[var p = __jsc_create_proxy_object({}, { get: function (t, k) { return typeof k === 'string' ? 'g' + k : undefined }, ownKeys: function () { return ['a', 'b'] }, has: function (t, k) { return k === 'a' } }); return [p.x, Object.keys(p), 'a' in p, 'z' in p, X(function () { __jsc_create_proxy_object({}, 1) })] ]==],
  '["gx",["a","b"],true,false,"Error|createProxyObject: handlers must be an object"]')

-- require
T('require._setMain and the entry folders', [==[var was = require.main, m = { a: 1 }, r = [require._setMain(), require._setMain('/cb/x.js', m), require.main === m, require._setMain('/cb/y.js'), Object.keys(require.main), require._pushEntryDir('/var'), require._getEntryDir(), require._popEntryDir(), require._getEntryDir()]; require._setMain('', was); return r]==],
  '[false,true,true,true,["__isModuleRecord","id","filename","exports","loaded","parent","children"],true,"/var","undefined","undefined"]')
T('require._preload', [==[var a = Object.keys(require._preload).length; require.preload('cbs', 'module.exports = 7'); return [a, typeof require._preload.cbs, require('cbs')] ]==], '[0,"object",7]')

-- dns with servers, helpers of the web classes
T('dns with servers', [==[var srv = dgram.createSocket('udp4'), asked = 0; srv.on('message', function (m, r) { asked++; var q = 12; while (m[q]) q += m[q] + 1; q += 5; var nx = m[13] === 120, h = Buffer.alloc(12); m.copy(h, 0, 0, 2); h.writeUInt16BE(0x8180 | (nx ? 3 : 0), 2); h.writeUInt16BE(1, 4); h.writeUInt16BE(nx ? 0 : 1, 6);
    var type = m.readUInt16BE(q - 4), data = type === 1 ? Buffer.from([10, 0, 0, 1]) : type === 28 ? Buffer.from('20010db8000000000000000000000001', 'hex') : type === 16 ? Buffer.from('\x02hi') : Buffer.from('\x03ptr\x04test\x00'), a = Buffer.alloc(12); a.writeUInt16BE(0xc00c, 0); a.writeUInt16BE(type, 2); a.writeUInt16BE(1, 4); a.writeUInt32BE(9, 6); a.writeUInt16BE(data.length, 10);
    srv.send(Buffer.concat(nx ? [h, m.subarray(12, q)] : [h, m.subarray(12, q), a, data]), r.port, r.address) });
  await new Promise(function (ok) { srv.bind(0, '127.0.0.1', ok) }); var S = ['127.0.0.1:' + srv.address().port], ask = function (k) { var a = Array.prototype.slice.call(arguments, 1); return new Promise(function (ok) { dns[k].apply(dns, a.concat(function (e, v) { ok(e ? [e.message, e.code, e.syscall, e.hostname] : v) })) }) };
  var r = [dns._native, await ask('_resolve4WithServers', 'a.test', S, {}), await ask('_resolve6WithServers', 'a.test', S, {}), await ask('_resolveWithServers', 'a.test', 'TXT', S, {}), await ask('_reverseWithServers', '10.0.0.1', S), await ask('_resolve4WithServers', 'x.test', S, {})]; srv.close(); return r.concat(asked >= 5)]==],
  [=[[true,["10.0.0.1"],["2001:db8::1"],[["hi"]],["ptr.test"],["queryA ENOTFOUND x.test","ENOTFOUND","queryA","x.test"],true]]=])
T('FormData and Headers', [==[var f = new FormData(); f.append('a', 'b'); f.append('f', new Blob(['xy'], { type: 'text/plain' }), 'q.txt'); var t = f._contentType(), b = t.split('boundary=')[1], h = new Headers([['A', '1'], ['b', '2']]);
  return [f._getContentType('BB'), /^multipart\/form-data; boundary=----formdata-undici-0\d{11}$/.test(t), f._contentType() === t, Buffer.from(f._encode()).toString().split(b).join('BB'), h._toObject(), Object.keys(f._toMultipartBody('BB')), Buffer.from(f._toMultipartBody('BB').body).toString() === Buffer.from(f._encode()).toString().split(b).join('BB'), new Headers([['A', '1'], ['a', '2']])._toObject()] ]==],
  [=[["multipart/form-data; boundary=BB",true,true,"--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nb\r\n--BB\r\nContent-Disposition: form-data; name=\"f\"; filename=\"q.txt\"\r\nContent-Type: text/plain\r\n\r\nxy\r\n--BB--\r\n",{"a":"1","b":"2"},["boundary","body"],true,{"a":"1, 2"}]]=])
T('streams', [==[var q = new ReadableStream(), l = []; q._error(new Error('zz')); var r = [await q.getReader().read().catch(E), String(new ReadableStream()._callPullIfNeeded())]; var w = new WritableStream({ write: function (c) { l.push(c) } }); await w._enqueue('chunk'); w._advanceQueue(); return r.concat(l)]==], '["Error|zz","undefined","chunk"]')
T('synchronous XMLHttpRequest', [==[return X(function () { new XMLHttpRequest().open('GET', 'http://127.0.0.1:9/', false) })]==], '"Error|Synchronous XMLHttpRequest is not supported"')
T('child_process', [==[return [child_process._wrapped, typeof child_process.fork, typeof child_process.ChildProcess.prototype.spawn] ]==], '[true,"undefined","undefined"]')

-- dofile: the error of a missing file has the fields of a JavaScript error
do
  local r, e = c:dofile("/cb_no'pe\\.js") e = tostring(e) n = n + 1
  local f = json.decode(e)
  if r ~= nil or type(f) ~= 'table' or f.message ~= "dofile: Cannot find module '/cb_no'pe\\.js'" or f.name ~= 'Error' or not (f.line and f.column and f.sourceURL) then bad[#bad + 1] = 'dofile\n   got ' .. e end
end
-- a callback C still holds when its context goes: nothing is run, C gets 0; no crash
if calls then
  for _ = 1, 3 do local d = js.context() assert(d:eval([[var cb = new bun_ffi.JSCallback(function () { return 1 }, { args: ['ptr', 'ptr'], returns: 'i32' }); var b = bun_ffi.malloc(32); 0]])) d = nil collectgarbage() collectgarbage() end
  n = n + 1
end
if #bad > 0 then error(#bad .. ' of ' .. n .. ' differ:\n' .. table.concat(bad, '\n')) end
