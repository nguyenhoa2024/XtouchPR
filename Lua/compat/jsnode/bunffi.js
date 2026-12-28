// require('ffi'), require('bun:ffi') and the global bun_ffi: C functions, memory and C declarations from JavaScript. Two groups of names, as the original has them: those of Bun's "bun:ffi" (dlopen, ptr, read,
// JSCallback, ...) and those of LuaJIT's ffi (cdef, new, sizeof, C, ...). What each call answers and refuses: asked of the original 2026-12-26/27 (docs/ORIGINAL-20261225.md, "jscore"). XtouchPR's own code;
// the calls themselves are in ffi_jsffi.c (libffi). Where the original ends its own process (a missing or wrong argument) an error is thrown here.
var F = internal.host.ffi, S = internal.require('ffistruct'), Buffer = internal.require('buffer').Buffer, apple = internal.host.platform !== 'linux';
var addressOf = S.addressOf, pointer = S.pointer;
var FFIType = { void: 0, bool: 1, i8: 2, int8_t: 2, char: 2, i16: 4, int16_t: 4, i32: 6, int32_t: 6, int: 6, i64: 8, int64_t: 8, u8: 3, uint8_t: 3, u16: 5, uint16_t: 5, u32: 7, uint32_t: 7, u64: 9, uint64_t: 9, usize: 9, f32: 10, float: 10,
  f64: 11, double: 11, ptr: 12, pointer: 12, cstring: 13, callback: 14, fn: 14, id: 15, object: 15 };
var kinds = ['void', 'bool', 'i8', 'u8', 'i16', 'u16', 'i32', 'u32', 'i64', 'u64', 'f32', 'f64', 'ptr', 'cstring', 'callback', 'id'], letters = 'vBcCsSiIlLfdpppp';
function kindOf(t) {
  if (t === undefined || t === null) throw new TypeError('FFI type is required');
  var n = typeof t === 'number' ? t : Object.prototype.hasOwnProperty.call(FFIType, t) ? FFIType[t] : -1;
  if (!kinds[n]) throw new TypeError("Unsupported FFI type '" + t + "'");
  return n;
}
function nameless(o) { Object.keys(o).forEach(function (k) { if (typeof o[k] === 'function') Object.defineProperty(o[k], 'name', { value: '' }); }); return o; }
function bare(fn) { Object.defineProperty(fn, 'length', { value: 0 }); return fn; }      // the first group shows length 0 there

// ---- text and bytes at an address
function bytesAt(at, n) { var b = Buffer.alloc(n); if (n && !F.peek(at, b, 0, n)) throw new TypeError('ptr is required'); return b; }
function textAt(at, n) { if (!at) return ''; return bytesAt(at, n === undefined ? F.strlen(at) : n).toString('utf8'); }
function place(p, offset, who) {                                         // an address with an offset, as a number
  if (p === undefined || p === null) throw new TypeError(who + ': ptr is required');
  var at = Number(pointer(p, 'ptr')) + (offset ? Number(offset) : 0);
  if (!at) throw new TypeError(who + ': ptr is required');
  return at;
}

// ---- calls
function argument(v, kind, view, at, keep) {
  var type = kinds[kind];
  if (kind < 12) { if (v === undefined && kind !== 1) throw new TypeError(type + ': value is required'); if (kind === 1) view.setUint8(at, v ? 1 : 0); else if (type === 'i64' || type === 'u64' || type[0] === 'f') S.store(view, at, type, v); else { S.store(S.scratchView, 0, type, v); view.setBigInt64(at, BigInt(S.fetch(S.scratchView, 0, type)), true); } return; }
  if (typeof v === 'string') {
    if (kind !== 13) throw new TypeError('ptr: To convert a string to a pointer, encode it as a buffer');
    var text = Buffer.from(v + '\0', 'utf8'); keep.push(text); v = text;
  }
  if (v === undefined) throw new TypeError('ptr: value is required');
  if (typeof v === 'object' && v !== null) keep.push(v);
  view.setBigUint64(at, pointer(v, 'ptr'), true);
}
function answer(view, at, kind) {
  switch (kinds[kind]) {
    case 'void': return undefined;
    case 'cstring': var p = Number(view.getBigUint64(at, true)); return p ? textAt(p) : null;
    default: return S.fetch(view, at, kind < 12 ? kinds[kind] : 'ptr');
  }
}
function prepare(ret, args, fixed) {
  var sig = F.prep(letters[ret] + args.map(function (k) { return letters[k]; }).join(''), fixed);
  if (!sig) throw new Error('ffi: calls are not available here');
  return sig;
}
// The kind of an argument after "...": what F.cast says, otherwise by the value (C has no way to tell).
function guess(v) {
  if (v !== null && typeof v === 'object' && v.__ffi_type !== undefined) { var k = kindOf(v.__ffi_type); return k === 10 ? 11 : k > 0 && k < 6 ? 6 : k; }
  return typeof v === 'string' ? 13 : typeof v === 'number' ? (Number.isInteger(v) ? 8 : 11) : typeof v === 'bigint' ? 8 : typeof v === 'boolean' ? 6 : 12;
}
function callable(address, def, state) {                                 // def: { args, returns, isVariadic }
  if (!def || typeof def !== 'object') throw new TypeError('FFI type is required');
  var ret = kindOf(def.returns), kindsOf = (def.args || []).map(kindOf), sig = 0, at = Number(address), out = new Uint8Array(8), outView = new DataView(out.buffer);
  if (kindsOf.indexOf(0) >= 0) throw new TypeError("Unsupported FFI type 'void'");
  if (!def.isVariadic) sig = prepare(ret, kindsOf, -1);
  function call() {
    if (state && state.closed) throw new Error('ffi: the library is closed');
    var k = kindsOf, s = sig;
    if (def.isVariadic) { k = kindsOf.concat(Array.prototype.slice.call(arguments, kindsOf.length).map(guess)); s = prepare(ret, k, kindsOf.length); }
    var keep = [], args = new Uint8Array(k.length * 8), view = new DataView(args.buffer);
    for (var i = 0; i < k.length; i++) argument(arguments[i], k[i], view, i * 8, keep);
    if (!F.call(s, at, args, out)) throw new Error('ffi: the call could not be made');
    var v = answer(outView, 0, ret);
    return keep.length >= 0 ? v : keep;                                  // what the arguments point to lives until here
  }
  Object.defineProperty(call, 'name', { value: '' });
  call.ptr = BigInt(at); call.ptr64 = at;
  return call;
}
function symbolsOf(defs, find, state) { var out = {}; Object.keys(defs).forEach(function (k) { out[k] = callable(find(k, defs[k]), defs[k], state); }); return out; }
function open(path) { var h = F.open(path); if (typeof h === 'string') throw new Error('dlopen failed: ' + h); return h; }
function find(handle, name) { var p = F.sym(handle, name); if (!p) throw new Error("dlsym failed for '" + name + "': (null)"); return p; }
function dlopen(path, defs) {
  if (typeof path !== 'string' || !path) throw new TypeError('dlopen: path is required');
  if (!defs || typeof defs !== 'object') throw new TypeError('dlopen: symbols object required');
  var h = open(path), state = { closed: false }, symbols;
  try { symbols = symbolsOf(defs, function (k) { return find(h, k); }, state); } catch (e) { F.shut(h); throw e; }
  return { handle: BigInt(h), handle64: h, symbols: symbols, close: function () { if (!state.closed) { state.closed = true; F.shut(h); } } };
}
function dlsym(handle, name) { if (typeof name !== 'string') throw new TypeError('dlsym: name must be a string'); return BigInt(F.sym(Number(pointer(handle, 'handle')), name)); }
function given(v, who) { if (v === undefined || v === null || (typeof v !== 'number' && typeof v !== 'bigint')) throw new TypeError(who); var at = Number(v); if (!(at > 0)) throw new TypeError(who); return at; }
function linkSymbols(defs) {
  if (!defs || typeof defs !== 'object') throw new TypeError('linkSymbols: symbols object required');
  return { symbols: symbolsOf(defs, function (k, d) { return given(d && d.ptr, 'linkSymbols: ptr must be a number or BigInt'); }, null), close: function () {} };
}
function CFunction(def) {
  if (!def || typeof def !== 'object') throw new TypeError('CFunction: options required');
  return callable(given(def.ptr, 'CFunction: ptr required'), def, null);      // the original takes only a number (ptr64) here
}
function JSCallback(fn, def) {
  if (typeof fn !== 'function') throw new Error('JSCallback: function required');
  if (!def || typeof def !== 'object') throw new TypeError('JSCallback: signature object required');
  var ret = def.returns === undefined ? 0 : kindOf(def.returns), args = (def.args || []).map(kindOf), slots = new Uint8Array(args.length * 8), view = new DataView(slots.buffer);
  var made = F.closure(prepare(ret, args, -1), function (from, to) {
    try {
      if (args.length) F.peek(from, slots, 0, slots.length);
      var v = fn.apply(undefined, args.map(function (k, i) { return answer(view, i * 8, k); }));
      if (!ret) return;
      var out = new Uint8Array(8), keep = [];
      argument(v === undefined ? null : v, ret, new DataView(out.buffer), 0, keep);
      F.poke(to, out, 0, 8);
    } catch (e) { internal.report(e); }                                  // C gets 0
  });
  if (!made) throw new Error('JSCallback: callbacks are not available here');
  var id = made[0];
  return { ptr: BigInt(made[1]), close: function () { if (id) F.drop(id); id = 0; } };
}

// ---- memory
function ptr(v, offset) {
  if (typeof v === 'string') throw new TypeError('ptr: To convert a string to a pointer, encode it as a buffer');
  var p = v === undefined ? 0n : typeof v === 'number' ? pointer(v, 'ptr') : v instanceof DataView ? undefined : v && v._baseOffset !== undefined ? undefined : addressOf(v);
  if (p === undefined) throw new TypeError('ptr: Unable to convert value to a pointer');
  return offset && ArrayBuffer.isView(v) ? p + BigInt(Math.trunc(Number(offset))) : p;
}
function amount(n, who) { if (n === undefined || n === null) throw new RangeError(who + ' must be > 0'); n = Number(n); if (!(n > 0 && n <= 0x7fffffff0)) throw new RangeError(who === 'malloc: size' && n === 0 ? who + ' must be > 0' : who + ': value out of range'); return Math.trunc(n); }
function malloc(size) { size = amount(size, 'malloc: size'); var at = F.malloc(size); if (!at) throw new RangeError('malloc: size: value out of range'); return { ptr: BigInt(at), ptr64: at, toNumber: function () { return at; }, size: size }; }
function free(p) { if (p === undefined || p === null) return; F.free(Number(pointer(p, 'ptr'))); }
[[malloc, 'malloc'], [free, 'free']].forEach(function (p) { var at = F.sym(-1, p[1]); p[0].ptr = BigInt(at); p[0].ptr64 = at; });
function range(who, p, offset, length) { var at = place(p, offset, who); return [at, length === undefined ? F.strlen(at) : Math.max(0, Math.trunc(Number(length)))]; }
function toArrayBuffer(p, offset, length) { var r = range('toArrayBuffer', p, offset, length); return F.wrap(r[0], r[1]) || new ArrayBuffer(0); }      // the memory itself: it must outlive the buffer
function toArrayBufferCopy(p, offset, length) { var r = range('toArrayBufferCopy', p, offset, length), out = new Uint8Array(r[1]); if (r[1]) F.peek(r[0], out, 0, r[1]); return out.buffer; }
function toBuffer(p, offset, length) { var r = range('toBuffer', p, offset, length), b = F.wrap(r[0], r[1]); return b ? Buffer.from(b) : Buffer.alloc(0); }
function CString(p, offset, length) {
  var text = p === undefined || p === null || !Number(pointer(p, 'ptr')) ? '' : textAt(place(p, offset, 'CString'), length === undefined ? undefined : Math.max(0, Math.trunc(Number(length))));
  return new.target ? new String(text) : text;                           // `new CString`, as Bun's documentation writes it, fails in the original
}
var read = {}, write = {};
[['u8'], ['i8'], ['u16'], ['i16'], ['u32'], ['i32'], ['u64', 'u64', 1], ['ptr', 'u64', 1], ['i64', 'i64', 1], ['intptr', 'i64', 1], ['f32'], ['f64'], ['int64', 'i64'], ['uint64', 'u64']].forEach(function (d) {
  var type = d[1] || d[0], size = S.sizes[type];
  read[d[0]] = bare(function (p, offset) {
    if (!F.peek(place(p, offset, 'read.' + d[0]), S.scratch, 0, size)) throw new TypeError('read.' + d[0] + ': ptr is required');
    return d[2] ? (type === 'u64' ? S.scratchView.getBigUint64(0, true) : S.scratchView.getBigInt64(0, true)) : S.fetch(S.scratchView, 0, type);
  });
});
['u8', 'i8', 'u16', 'i16', 'u32', 'i32', 'u64', 'i64', 'f32', 'f64', 'ptr', 'intptr'].forEach(function (name) {
  var type = name === 'intptr' ? 'i64' : name;
  write[name] = bare(function (p, offset, v) {
    if (v === undefined) throw new TypeError(name + ': value is required');
    var at = place(p, offset, 'write.' + name);
    S.store(S.scratchView, 0, type, v); F.poke(at, S.scratch, 0, S.sizes[type] || 8);
  });
});
function memset(p, value, n) { if (value === undefined) throw new TypeError('memset: value is required'); var at = place(p, 0, 'memset'); if (n === undefined) throw new TypeError('memset: size is required'); F.fill(at, Number(value) & 255, amountOrNone(n)); }
function amountOrNone(n) { n = Math.trunc(Number(n)); return n > 0 ? n : 0; }
function memcpy(to, from, n) { if (n === undefined) throw new TypeError('memcpy: size is required'); F.move(place(to, 0, 'memcpy'), Number(pointer(from, 'memcpy src')), amountOrNone(n)); }

// FFI_Int64(v) is a number there, `new` fails and its methods answer 0 for everything.
function FFI_Int64(v) { if (new.target) throw new TypeError('FFI_Int64 cannot be constructed: use a BigInt'); return v === undefined ? 0 : Number(v); }
FFI_Int64.fromHiLo = function (hi, lo) { return Number((BigInt.asIntN(32, BigInt(hi === undefined ? 0 : hi)) << 32n) + BigInt.asUintN(32, BigInt(lo === undefined ? 0 : lo))); };
['toString', 'toNumber', 'toBigInt', 'toHex', 'add', 'sub', 'mul', 'neg', 'eq', 'lt', 'gt', 'cmp', 'and', 'or', 'xor', 'not', 'shl', 'shr'].forEach(function (k) { FFI_Int64.prototype[k] = function () { return k === 'toString' ? '0' : k === 'toHex' ? '0x0' : k === 'toBigInt' ? undefined : k === 'eq' || k === 'lt' || k === 'gt' ? false : 0; }; });
delete FFI_Int64.prototype.constructor;

// ---- declarations in C
var CTYPE = { char: 'i8', int8_t: 'i8', 'unsigned char': 'u8', uint8_t: 'u8', short: 'i16', int16_t: 'i16', 'unsigned short': 'u16', uint16_t: 'u16', char16_t: 'u16', int: 'i32', int32_t: 'i32', unsigned: 'u32', 'unsigned int': 'u32', uint32_t: 'u32',
  char32_t: 'u32', wchar_t: 'i32', wint_t: 'i32', long: 'i64', 'long long': 'i64', int64_t: 'i64', ssize_t: 'i64', intptr_t: 'i64', ptrdiff_t: 'i64', off_t: 'i64', time_t: 'i64', NSInteger: 'i64', CFIndex: 'i64', 'unsigned long': 'u64',
  'unsigned long long': 'u64', uint64_t: 'u64', size_t: 'u64', uintptr_t: 'u64', NSUInteger: 'u64', float: 'f32', double: 'f64', 'long double': 'f64', bool: 'bool', _Bool: 'bool', BOOL: 'bool', id: 'id', Class: 'id', SEL: 'ptr', IMP: 'ptr' };
if (!apple) CTYPE.BOOL = 'i8';
var types, structs, constants, shown = { _types: {}, _structs: {}, _unions: {}, _enums: {}, _funcs: {}, _vars: {} };
function clear() { types = Object.create(null); structs = Object.create(null); constants = Object.create(null); Object.keys(shown).forEach(function (t) { Object.keys(shown[t]).forEach(function (k) { delete shown[t][k]; }); }); }
clear();
// The field a parsed type stands for; null when a name in it is not known.
function fieldOf(t) {
  var f;
  if (t.kind === 'funcptr') f = { type: 'void', isPointer: true };
  else if (t.pointers) f = { type: 'void', isPointer: true };
  else if (t.kind === 'struct' || t.kind === 'union') f = defineStruct(t);
  else if (t.kind === 'enum') { defineEnum(t); f = { type: 'i32' }; }
  else if (typeof t.base === 'object') f = t.base.fields ? defineStruct(t.base) : structs[t.base.name] || null;
  else if (t.base === 'void') f = { type: 'void', none: true };
  else f = CTYPE[t.base] ? { type: CTYPE[t.base] } : types[t.base] || structs[t.base] || null;
  if (f && t.array !== undefined) (Array.isArray(t.array) ? t.array.slice().reverse() : [t.array]).forEach(function (n) { f = { type: 'array', to: f, length: n }; });
  return f;
}
function defineStruct(t) {
  var fields = {}, order = [];
  t.fields.forEach(function (m) {
    if (m.bits !== undefined) throw new Error('bit fields');            // the whole declaration is left out
    var f = fieldOf(m.type);
    if (!f || f.none) throw new Error('unknown type');
    if (m.name !== null) { fields[m.name] = f; order.push(m.name); return; }
    if (t.kind === 'union' || f.isUnion || f.type !== 'struct') throw new Error('a union without a name');      // its members would share the offsets of this structure
    f.order.forEach(function (k) { fields[k] = f.fields[k]; order.push(k); });
  });
  var s = S.structOf(fields, order, t.kind === 'union');
  if (t.name) name(t.name, s);
  return s;
}
function name(k, s) { structs[k] = s; shown[s.isUnion ? '_unions' : '_structs'][k] = { fields: s.fields, order: s.order }; }
function defineEnum(t) { var next = 0, all = {}; t.values.forEach(function (m) { if (m.value !== undefined) next = m.value; all[m.name] = constants[m.name] = next++; }); if (t.name) shown._enums[t.name] = all; }
function argumentType(t, isReturn) {                                     // the word for dlopen
  if (t.kind === 'funcptr' || t.array !== undefined) return 'ptr';
  if (t.pointers) return t.pointers === 1 && t.base === 'char' && t.const ? 'cstring' : 'ptr';
  if (t.base === 'void') return 'void';
  var f = fieldOf(t);
  return !f ? 'ptr' : f.isPointer || f.type === 'struct' || f.type === 'array' ? 'ptr' : f.type;
}
function cdef(text) {
  if (typeof text !== 'string') throw new Error('ffi.cdef: declarations must be a string');
  internal.require('cdefparser').parse(text, { wide: true }).forEach(function (d) {
    try {
      if (d.kind === 'function') {
        var args = d.args.filter(function (a) { return a.type.base !== 'void' || a.type.pointers; }), variadic = args.some(function (a) { return a.type.base === 'varargs'; });
        shown._funcs[d.name] = { returns: argumentType(d.returns, true), args: args.filter(function (a) { return a.type.base !== 'varargs'; }).map(function (a) { return argumentType(a.type); }), isVariadic: variadic };
        delete bound[d.name];
      } else if (d.kind === 'variable') { var v = fieldOf(d.type); if (v) shown._vars[d.name] = v; }
      else if (d.kind === 'enum') defineEnum(d);
      else if (d.kind === 'typedef') {
        var f = fieldOf(d.type), known = d.type.base && typeof d.type.base === 'object' && !d.type.pointers && !d.type.base.fields;
        if (!f || f.none) { if (known) shown._types[d.name] = { struct: d.type.base.name }; return; }
        types[d.name] = f;
        if (f.type === 'struct' && !f.isPointer && !known) name(d.name, f);
        shown._types[d.name] = known ? { struct: d.type.base.name } : f.isPointer ? 'ptr' : f.type === 'struct' ? d.name : f.type === 'array' ? f : f.type;
      } else defineStruct(d);
    } catch (e) { /* a declaration that means nothing here is left out, as there */ }
  });
}
function parsed(text) {                                                  // { field, pointers, inner, base } of a type in words
  var t;
  try { t = internal.require('cdefparser').parse(String(text), { startRule: 'TypeExpression', wide: true }); } catch (e) { return null; }
  if (t.fields || t.values) return null;
  var f = t.base === 'void' && !t.pointers ? { type: 'void', none: true } : fieldOf(t);
  return f && { field: f, pointers: t.pointers || 0, inner: t.pointers === 1 && t.array === undefined ? fieldOf({ base: t.base }) : null };
}
function unknown(who, type) { return new Error('ffi.' + who + ': unknown type "' + type + '"'); }
function known(who, type) {
  if (type !== null && typeof type === 'object') { var f = type._field || type.__moc_field || (type.kind === 'struct' && structs[type.name]) || (type.__ffi_type && { type: type.__ffi_type }); if (f) return f; }
  var p = typeof type === 'string' ? parsed(type) : null;
  if (!p) throw unknown(who, type);
  return p.field;
}
function sizeof(type) { var f = known('sizeof', type); return f.none ? 0 : S.layout(f, 8).size; }
function alignof(type) { var f = known('alignof', type); return f.none ? 1 : S.layout(f, 8).align; }
function offsetof(type, field) {
  var p = typeof type === 'string' ? parsed(type) : null, f = p && p.field;
  if (!f || f.type !== 'struct' || f.isPointer) throw new Error('ffi.offsetof: type "' + type + '" is not a struct or union');
  if (f.order.indexOf(field) < 0) throw new Error('ffi.offsetof: field "' + field + '" not found in "' + type + '"');
  return S.layout(f, 8).offsets[field];
}
function typeOf(type) { var p = typeof type === 'string' ? parsed(type) : null; return p && p.field.type === 'struct' && !p.field.isPointer && structs[type] ? { kind: p.field.isUnion ? 'union' : 'struct', name: type, fields: p.field.fields } : undefined; }
function arrayObject(f, elementName) {
  var size = S.layout(f.to, 8).size, buffer = new ArrayBuffer(Math.max(size * f.length, 1)), at = F.address(new Uint8Array(buffer)), struct = f.to.type === 'struct' && !f.to.isPointer;
  var o = { _ptr: { ptr: BigInt(at), ptr64: at, toNumber: function () { return at; }, size: size * f.length }, _ptrBase: BigInt(at), _elemSize: size, _count: f.length, _ffiType: struct ? undefined : S.pointerLike(f.to) ? 'ptr' : f.to.type, _isStruct: struct,
    _elemType: elementName, _freed: false, _wrapper: null };
  Object.defineProperty(o, 'length', { value: f.length }); Object.defineProperty(o, '__moc_field', { value: f }); Object.defineProperty(o, '__moc_memory', { value: buffer });
  return S.indexed(o, f.length, function (i) { return S.get(f.to, buffer, i * size, 8); }, function (i, v) { S.set(f.to, buffer, i * size, 8, v); });
}
function make(type, initial) {
  var p = typeof type === 'string' ? parsed(type) : null, f = p && p.field;
  if (!f) throw unknown('new', type);
  if (f.isPointer) return { ptr: 0, type: type };
  if (f.type === 'array') {
    var a = arrayObject(f, type.replace(/\s*\[[^\]]*\]/, '')), n = initial && typeof initial === 'object' ? initial.length : 0;
    for (var i = 0; i < f.length && i < n; i++) a[i] = initial[i];
    return a;
  }
  if (f.type !== 'struct') throw unknown('new', type);
  var s = S.structure(f, new ArrayBuffer(S.layout(f, 8).size), 0, 8);
  if (initial && typeof initial === 'object') f.order.forEach(function (k) { if (initial[k] !== undefined) s[k] = initial[k]; });      // by name only
  return s;
}
function cast(type, v) {
  if (type === undefined) return { ptr: 0, type: undefined, deref: function () { throw new Error('ffi.cast: cannot dereference type "undefined"'); } };
  var p = parsed(type);
  if (!p) throw unknown('cast', type);
  if (p.field.isPointer) {
    var at = pointer(v === undefined ? null : v, 'ptr');
    if (p.inner && p.inner.type === 'struct' && !p.inner.isPointer) {
      var memory = F.wrap(Number(at), S.layout(p.inner, 8).size);
      if (!memory) throw new TypeError('ffi.cast: ptr is required');
      return S.structure(p.inner, memory, 0, 8);
    }
    return { ptr: at, type: type, deref: function () { throw new Error('ffi.cast: cannot dereference type "' + type + '"'); } };
  }
  if (p.field.type === 'struct' || p.field.type === 'array' || p.field.none) throw unknown('cast', type);
  if (v !== null && typeof v === 'object') v = v.__ffi_value !== undefined ? v.__ffi_value : pointer(v, 'ptr');
  function number() { return Number(v); }
  return { __ffi_type: p.field.type, __ffi_value: v, toNumber: function toNumber() { return number(); }, valueOf: function valueOf() { return number(); } };
}
function istype(type, v) { var p = typeof type === 'string' ? parsed(type) : null; return !!(p && v && typeof v === 'object' && p.field.type === 'struct' && !p.field.isPointer && v._field === p.field); }
function tonumber(v) { return v !== null && typeof v === 'object' ? (typeof v.toNumber === 'function' ? v.toNumber() : Number(pointer(v, 'ptr'))) : v === undefined ? null : typeof v === 'bigint' ? v : Number(v); }
function addressof(v) { if (typeof v === 'number') return v; var p = addressOf(v); if (p === undefined) throw new TypeError('ffi.addressof: value has no address'); return p; }
// string(p) is text up to the zero byte; string(p, n) is an ArrayBuffer of n bytes, text(p, n) does not look at n: all as there.
function string(p, n) { return n === undefined ? textAt(place(p, 0, 'string')) : toArrayBufferCopy(p, 0, n); }
function copy(to, from, n) {
  if (typeof from === 'string') { from = Buffer.from(from + '\0', 'utf8'); if (n === undefined) n = from.length; }      // the original copies only from an address, anything else without effect and without a word
  if (n === undefined) { if (!from || typeof from.byteLength !== 'number') throw new TypeError('ffi.copy: size is required'); n = from.byteLength; }
  if (from && typeof from.byteLength === 'number') n = Math.min(n, from.byteLength);
  F.move(place(to, 0, 'copy'), place(from, 0, 'copy'), amountOrNone(n));
}
// The names of a library under the declarations of cdef: constants, functions, variables.
var bound = Object.create(null);
function names(own, handle, label, cache, state) {
  return new Proxy(own, { get: function (t, k) {
    if (typeof k === 'symbol' || k in t) return t[k];
    if (k in constants) return constants[k];
    if (Object.prototype.hasOwnProperty.call(shown._funcs, k)) return cache[k] || (cache[k] = callable(find(handle, k), shown._funcs[k], state));
    if (Object.prototype.hasOwnProperty.call(shown._vars, k)) {
      var at = find(handle, k), f = shown._vars[k], memory = F.wrap(at, S.layout(f, 8).size), type = S.pointerLike(f) ? 'ptr' : f.type, v = { ptr: at, type: type, _ffiType: type };
      Object.defineProperty(v, 'value', { enumerable: true, get: function () { return S.get(f, memory, 0, 8); }, set: function (x) { S.set(f, memory, 0, 8, x); } });
      v.valueOf = function () { return this.value; }; v.toString = function () { return String(this.value); };
      return v;
    }
    throw new Error(label + '.' + k + ': symbol not declared via cdef()');
  } });
}
function load(path) {
  if (typeof path !== 'string' || !path) throw new TypeError('dlopen: path is required');
  var h = open(path), state = { closed: false };
  return names({ _name: path, _path: path, _handle: BigInt(h), close: function () { if (!state.closed) { state.closed = true; F.shut(h); } } }, h, 'ffi.load("' + path + '")', Object.create(null), state);
}
var ends = typeof FinalizationRegistry === 'function' ? new FinalizationRegistry(function (h) { try { h.fn(h.value); } catch (e) { internal.report(e); } }) : null;
function gc(v, fn) {                                                     // fn(address) once v is collected; null takes it back
  if (ends && v !== null && typeof v === 'object') { ends.unregister(v); if (typeof fn === 'function') { var p = addressOf(v); ends.register(v, { fn: fn, value: p }, v); } }
  return v;
}
var word = { bool: 1, char: 1, wchar_t: 4, wint_t: 4, char16_t: 2, char32_t: 4, BOOL: 1, NSInteger: 8, NSUInteger: 8, CFIndex: 8, time_t: 8, off_t: 8, short: 2, int: 4, long: 8, longLong: 8, float: 4, double: 8, longDouble: 8, size_t: 8, ssize_t: 8, intptr_t: 8,
  uintptr_t: 8, voidPtr: 8, id: 8, SEL: 8 };
var first = { FFIType: FFIType, FFI_Int64: FFI_Int64, suffix: apple ? 'dylib' : 'so', dlopen: dlopen, dlsym: dlsym, linkSymbols: linkSymbols, ptr: ptr, ptr64: function (v, offset) { return Number(ptr(v, offset)); }, toArrayBuffer: toArrayBuffer,
  toArrayBufferCopy: toArrayBufferCopy, toBuffer: toBuffer, CString: CString, read: read, write: write, memset: memset, memcpy: memcpy, JSCallback: JSCallback, CFunction: CFunction, malloc: malloc, free: free,
  allocArrayBuffer: function (size) { return new ArrayBuffer(size === undefined ? 0 : amountOrNone(size)); }, freeArrayBuffer: function () {}, errno: function () { return F.errno(); } };
Object.keys(first).forEach(function (k) { if (typeof first[k] === 'function') bare(first[k]); });
var second = { nullptr: 0, os: apple ? 'OSX' : 'Linux', arch: internal.host.arch, platform: { endian: 'little', ptrSize: 8, is64bit: true, sizeof: word, alignof: Object.assign({}, word) },
  abi: function (what) { return ['64bit', 'le', 'hardfp'].indexOf(what) >= 0; }, load: function (path, global) { return load(path); }, tonumber: tonumber, addressof: addressof, cdef: cdef, new: make, sizeof: sizeof, typeof: typeOf, alignof: alignof,
  offsetof: offsetof, cast: cast, istype: istype, fill: function (p, n, value) { F.fill(place(p, 0, 'fill'), value === undefined ? 0 : Number(value) & 255, amountOrNone(n)); }, copy: copy, string: string,
  buffer: function (p, n) { return toArrayBuffer(p, 0, n); }, text: function (p, n) { return textAt(place(p, 0, 'text')); }, C: names({}, -1, 'ffi.C', bound, null), gc: gc };
module.exports = Object.assign({}, nameless(first), nameless(second), shown, nameless({ _cleanup: function () { clear(); Object.keys(bound).forEach(function (k) { delete bound[k]; }); } }));
nameless(read); nameless(write);
