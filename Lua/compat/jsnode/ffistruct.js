// Structures in memory for require('ffi') (bunffi.js) and BunboxStructLite: fields are described as the original describes them ({ type: 'u8' }, { type: 'array', to, length }, { type: 'struct', fields, order,
// isUnion }, isPointer: true on what is only pointed to), a view reads and writes an ArrayBuffer. Checks and error texts: the original's (docs/ORIGINAL-20261225.md, "jscore"). XtouchPR's own code.
var F = internal.host.ffi, scratch = new Uint8Array(8), scratchView = new DataView(scratch.buffer);
var sizes = { bool: 1, u8: 1, i8: 1, u16: 2, i16: 2, u32: 4, i32: 4, u64: 8, i64: 8, f32: 4, f64: 8 };
var limits = { u8: [0, 255], i8: [-128, 127], u16: [0, 65535], i16: [-32768, 32767], u32: [0, 4294967295], i32: [-2147483648, 2147483647] };
function pointerLike(f) { return !!f.isPointer || (f.type !== 'struct' && f.type !== 'array' && f.type !== 'void' && !(f.type in sizes)); }      // string, ptr, id, callback, ...
function layout(f, pack) {                                               // { size, align, offsets }
  if (pointerLike(f)) return { size: 8, align: Math.min(8, pack) };
  if (f.type === 'array') { var e = layout(f.to, pack); return { size: e.size * f.length, align: e.align }; }
  if (f.type !== 'struct') return { size: f.type === 'void' ? 8 : sizes[f.type], align: Math.min(f.type === 'void' ? 8 : sizes[f.type], pack) };
  var at = 0, size = 0, align = 1, offsets = {};
  f.order.forEach(function (k) {
    var l = layout(f.fields[k], pack);
    align = Math.max(align, l.align); at = f.isUnion ? 0 : Math.ceil(at / l.align) * l.align; offsets[k] = at; at += l.size; size = Math.max(size, at);
  });
  return { size: Math.ceil(size / align) * align, align: align, offsets: offsets };
}

// ---- addresses: every value that stands for one, as a BigInt; undefined when it is none
function addressOf(v) {
  if (v === null) return 0n;
  if (typeof v === 'bigint') return BigInt.asUintN(64, v);
  if (typeof v !== 'object') return undefined;
  if (ArrayBuffer.isView(v)) return BigInt(F.address(v instanceof DataView ? new Uint8Array(v.buffer, v.byteOffset, v.byteLength) : v));
  if (v instanceof ArrayBuffer) return BigInt(F.address(new Uint8Array(v)));
  if (v._buffer instanceof ArrayBuffer && typeof v._baseOffset === 'number') return BigInt(F.address(new Uint8Array(v._buffer))) + BigInt(v._baseOffset);
  var p = typeof v._ptrBase === 'bigint' ? v._ptrBase : v.__ffi_value !== undefined ? v.__ffi_value : v.ptr;
  return typeof p === 'bigint' ? BigInt.asUintN(64, p) : typeof p === 'number' && Number.isInteger(p) && p >= 0 ? BigInt(p) : undefined;
}
function pointer(v, what) {                                              // for a write, or an argument
  if (typeof v === 'number') { if (!Number.isInteger(v) || v < 0 || v >= 18446744073709551616) throw new RangeError(what + ': value out of range'); return BigInt(v); }
  var p = addressOf(v);
  if (p === undefined) throw new TypeError(what + ': value must be a number, BigInt, or FFI_Int64');
  return p;
}
function wide(v, name) {                                                 // int64, uint64
  if (v !== null && typeof v === 'object' && v.__ffi_value !== undefined) v = v.__ffi_value;
  if (v === null || typeof v === 'boolean') v = Number(v);
  if (typeof v === 'number' && isFinite(v)) v = BigInt(Math.trunc(v));
  if (typeof v !== 'bigint') throw new TypeError(name + ' value must be a finite number, BigInt, or FFI_Int64');
  if (name === 'uint64' && v < 0n) throw new RangeError('uint64 value must be >= 0');
  return v;
}
function small(v, type) {
  if (v !== null && typeof v === 'object' && v.__ffi_value !== undefined) v = v.__ffi_value;
  if (v === null || typeof v === 'boolean' || typeof v === 'bigint') v = Number(v);
  if (typeof v !== 'number') throw new TypeError(type + ': value must be a number');
  var l = limits[type];
  if (!l) return v;
  if (!Number.isInteger(v)) throw new RangeError(type + ': value must be an integer');
  if (v < l[0] || v > l[1]) throw new RangeError(type + ': value out of range');
  return v;
}
function plain(v) { return v >= -9007199254740991n && v <= 9007199254740991n ? Number(v) : v; }      // the original always gives a number, a wrong one beyond 2^53
function store(view, at, type, v) {
  switch (type) {
    case 'bool': view.setUint8(at, v ? 1 : 0); return;
    case 'u8': view.setUint8(at, small(v, type)); return; case 'i8': view.setInt8(at, small(v, type)); return;
    case 'u16': view.setUint16(at, small(v, type), true); return; case 'i16': view.setInt16(at, small(v, type), true); return;
    case 'u32': view.setUint32(at, small(v, type), true); return; case 'i32': view.setInt32(at, small(v, type), true); return;
    case 'f32': view.setFloat32(at, small(v, type), true); return; case 'f64': view.setFloat64(at, small(v, type), true); return;
    case 'i64': view.setBigInt64(at, wide(v, 'int64'), true); return; case 'u64': view.setBigUint64(at, wide(v, 'uint64'), true); return;
    default: view.setBigUint64(at, pointer(v, 'ptr'), true);
  }
}
function fetch(view, at, type) {
  switch (type) {
    case 'bool': return view.getUint8(at) !== 0;
    case 'u8': return view.getUint8(at); case 'i8': return view.getInt8(at); case 'u16': return view.getUint16(at, true); case 'i16': return view.getInt16(at, true);
    case 'u32': return view.getUint32(at, true); case 'i32': return view.getInt32(at, true); case 'f32': return view.getFloat32(at, true); case 'f64': return view.getFloat64(at, true);
    case 'i64': return plain(view.getBigInt64(at, true)); case 'u64': return plain(view.getBigUint64(at, true));
    default: return view.getBigUint64(at, true);
  }
}
function hidden(o, name, d) { d.configurable = true; d.enumerable = false; Object.defineProperty(o, name, d); }

// ---- the value of a field at an offset: a number, a view of the structure, a view of the list
function get(f, buffer, at, pack) {
  if (pointerLike(f)) { var p = fetch(new DataView(buffer), at, 'ptr'); return f.type === 'struct' ? plain(p) : p; }
  if (f.type === 'struct') return structure(f, buffer, at, pack);
  if (f.type === 'array') return list(f, buffer, at, pack);
  return fetch(new DataView(buffer), at, f.type === 'void' ? 'ptr' : f.type);
}
function set(f, buffer, at, pack, v) {
  if (pointerLike(f)) store(new DataView(buffer), at, 'ptr', v);
  else if (f.type === 'struct') { if (v === null || typeof v !== 'object') throw new TypeError('struct: value must be an object'); var l = layout(f, pack); f.order.forEach(function (k) { if (v[k] !== undefined) set(f.fields[k], buffer, at + l.offsets[k], pack, v[k]); }); }
  else if (f.type === 'array') {
    var size = layout(f.to, pack).size, bytes = new Uint8Array(buffer, at, size * f.length);
    if (typeof v === 'string' && size === 1) { var s = internal.require('buffer').Buffer.from(v).subarray(0, bytes.length); bytes.fill(0); bytes.set(s); return; }      // the original leaves the field as it was, without a word
    if (v === null || typeof v !== 'object' || typeof v.length !== 'number') throw new TypeError('array: value must be an array');
    for (var i = 0; i < f.length && i < v.length; i++) set(f.to, buffer, at + i * size, pack, v[i]);
  } else store(new DataView(buffer), at, f.type === 'void' ? 'ptr' : f.type, v);
}
function toPlain(f, buffer, at, pack) {                                  // addresses as numbers, so that JSON can hold them
  if (pointerLike(f) || f.type === 'void') return Number(fetch(new DataView(buffer), at, 'ptr'));
  var l = layout(f, pack), o;
  if (f.type === 'array') { o = []; var size = layout(f.to, pack).size; for (var i = 0; i < f.length; i++) o.push(toPlain(f.to, buffer, at + i * size, pack)); return o; }
  if (f.type !== 'struct') return fetch(new DataView(buffer), at, f.type);
  o = {}; f.order.forEach(function (k) { o[k] = toPlain(f.fields[k], buffer, at + l.offsets[k], pack); });
  return o;
}
function structure(f, buffer, base, pack) {
  var o = {}, l = layout(f, pack);
  f.order.forEach(function (k) { hidden(o, k, { get: function () { return get(f.fields[k], buffer, base + l.offsets[k], pack); }, set: function (v) { set(f.fields[k], buffer, base + l.offsets[k], pack, v); } }); });
  function object() { return toPlain(f, buffer, base, pack); }
  var more = { _buffer: buffer, _baseOffset: base, _field: f, _pack: pack, _freed: false, toObject: object, toJSON: object, free: function () {} };
  Object.keys(more).forEach(function (k) { if (!Object.prototype.hasOwnProperty.call(o, k)) Object.defineProperty(o, k, { value: more[k], writable: true, enumerable: true, configurable: true }); });
  return o;
}
function indexed(target, length, read, write) {                          // a list: its elements under the indices, everything else on the target
  function index(k) { if (typeof k !== 'string' || !/^(0|[1-9]\d*)$/.test(k)) return -1; k = Number(k); return k < length ? k : -1; }
  return new Proxy(target, { get: function (t, k) { var i = index(k); return i >= 0 ? read(i) : t[k]; }, set: function (t, k, v) { var i = index(k); if (i >= 0) write(i, v); else t[k] = v; return true; }, has: function (t, k) { return index(k) >= 0 || k in t; } });
}
function list(f, buffer, base, pack) {
  var size = layout(f.to, pack).size, n = f.length;
  return indexed({ _buffer: buffer, _baseOffset: base, _field: f, length: n, byteLength: n * size, toArray: function () { return toPlain(f, buffer, base, pack); } }, n,
    function (i) { return get(f.to, buffer, base + i * size, pack); }, function (i, v) { set(f.to, buffer, base + i * size, pack, v); });
}
function structOf(fields, order, isUnion) { return { type: 'struct', fields: fields, order: order, isUnion: isUnion }; }
exports.layout = layout; exports.addressOf = addressOf; exports.pointer = pointer; exports.store = store; exports.fetch = fetch; exports.structure = structure; exports.indexed = indexed; exports.get = get; exports.set = set; exports.structOf = structOf; exports.plain = plain;
exports.scratch = scratch; exports.scratchView = scratchView; exports.sizes = sizes; exports.pointerLike = pointerLike;

// ---- BunboxStructLite, also require('@bunbox/struct-lite'): structures described in JavaScript
exports.lite = function () {
  var B = {}, PACK = 8;
  ['u8', 'u16', 'u32', 'u64', 'i8', 'i16', 'i32', 'i64', 'f32', 'f64', 'bool', 'string'].forEach(function (t) { B[t] = function (initial) { return { type: t, default: initial }; }; Object.defineProperty(B[t], 'name', { value: '' }); });
  B.ptrAny = function ptrAny() { return { type: 'void' }; };
  B.array = function array(to, length) { return { type: 'array', to: to, length: length === undefined ? 1 : length }; };
  B.struct = function struct(fields) { fields = fields || {}; return structOf(fields, Object.keys(fields), false); };
  B.union = function union(fields) { fields = fields || {}; return structOf(fields, Object.keys(fields), true); };
  B.pointer = function pointer(to) { return Object.assign({}, to, { isPointer: true }); };
  B.sizeOf = function sizeOf(field) { return field === undefined || field === null ? 8 : layout(field, PACK).size; };
  function defaults(f, buffer, at) {
    if (pointerLike(f) && f.default === undefined) return;
    var l = layout(f, PACK);
    if (f.type === 'struct' && !f.isPointer) f.order.forEach(function (k) { defaults(f.fields[k], buffer, at + l.offsets[k]); }); else if (f.default !== undefined) set(f, buffer, at, PACK, f.default);
  }
  B.instantiate = function instantiate(field, memory, options) {         // memory: an ArrayBuffer or a typed array to work on
    if (field === undefined || field === null || typeof field.fields !== 'object') return field.fields.length;      // the engine's own TypeError, as there
    var size = layout(field, PACK).size, buffer, base = 0;
    if (memory === undefined || memory === null) { buffer = new ArrayBuffer(size); defaults(field, buffer, 0); }
    else {
      if (typeof memory.byteLength !== 'number' || memory.byteLength % size || !memory.byteLength) throw new Error('Buffer size (' + memory.byteLength + ') is not a multiple of struct size (' + size + ').');
      buffer = memory; if (ArrayBuffer.isView(memory)) { buffer = memory.buffer; base = memory.byteOffset; }
    }
    return structure(field, buffer, base, PACK);
  };
  B.view = function view(ptr, field) {
    if (ptr === undefined || ptr === null) throw new Error('view: ptr required');
    if (!field || field.type !== 'struct') throw new Error('view: struct/union field required');
    var at = pointer(ptr, 'ptr'), buffer = F.wrap(Number(at), layout(field, PACK).size);
    if (!buffer) throw new Error('view: ptr required');
    return structure(field, buffer, 0, PACK);
  };
  B.getInstanceBuffer = function getInstanceBuffer(instance) { if (!instance || !(instance._buffer instanceof ArrayBuffer)) throw new Error('Instance buffer not found. Is this a valid struct instance?'); return instance._buffer; };
  B.setupStruct = function setupStruct() {};
  B._simplified = true;
  return B;
};
