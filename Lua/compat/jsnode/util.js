// require('util'): format, inspect and the helpers, written after Node's documented behaviour.
var toStr = Object.prototype.toString, hasOwn = Object.prototype.hasOwnProperty;
function tag(v) { return toStr.call(v).slice(8, -1); }
var TypedArray = Object.getPrototypeOf(Uint8Array);

// ---- inspect: the plain one-line form of XXTouch 1.3.8 (asked 2026-12-26), not Node's. Of the options only depth and maxArrayLength count; class names, symbols, extra keys of a list and custom printers are not shown.
var defaults = { showHidden: false, depth: 2, colors: false, customInspect: true, showProxy: false, maxArrayLength: 100, maxStringLength: 10000, breakLength: 80, compact: 3, sorted: false, getters: false };
function formatNumber(n) { return Object.is(n, -0) ? '-0' : String(n); }
function formatValue(v, depth, ctx) {
  switch (typeof v) {
    case 'string': return "'" + v.replace(/'/g, "\\'") + "'";
    case 'number': return formatNumber(v);
    case 'bigint': return v + 'n';
    case 'function': return '[Function: ' + (v.name || '(anonymous)') + ']';
    case 'object': if (v !== null) break;
    default: return String(v);      // eslint-disable-line no-fallthrough
  }
  if (ctx.seen.indexOf(v) >= 0) return '[Circular]';
  if (v instanceof Date) return isNaN(v.getTime()) ? 'Invalid Date' : v.toISOString();
  if (v instanceof RegExp) return String(v);
  if (v instanceof Error) return '[' + v.name + ': ' + v.message + ']';
  if (v instanceof Promise) return 'Promise { <pending> }';      // also for a settled one
  if (v instanceof ArrayBuffer) return 'ArrayBuffer { byteLength: ' + v.byteLength + ' }';
  var list = Array.isArray(v), typed = v instanceof TypedArray, name = v instanceof Map ? 'Map' : v instanceof Set ? 'Set' : '';
  if (depth > ctx.depth && !typed && !name) return list ? '[Array]' : '[Object]';
  ctx.seen.push(v);
  try {
    var out = [], sub = function (x) { return formatValue(x, depth + 1, ctx); };
    if (typed && v.length > ctx.max) return v.constructor.name + '(' + v.length + ') [ ... ]';
    if (list || typed) {
      for (var i = 0; i < v.length && i < ctx.max; i++) out.push(typed ? String(v[i]) : sub(v[i]));
      if (v.length > ctx.max) out.push('... ' + (v.length - ctx.max) + ' more items');
      return (typed ? v.constructor.name + '(' + v.length + ') ' : '') + (typed || out.length ? '[ ' + out.join(', ') + ' ]' : '[]');
    }
    if (name) {
      v.forEach(function (x, k) { if (out.length < ctx.max) out.push(name === 'Map' ? sub(k) + ' => ' + sub(x) : sub(x)); });
      return name + '(' + v.size + ') { ' + out.join(', ') + ' }';
    }
    Object.keys(v).forEach(function (k) { var x, ok = false; try { x = v[k]; ok = true; } catch (e) { /* shown below */ } out.push(k + ': ' + (ok ? sub(x) : '[Error getting property]')); });
    return out.length ? '{ ' + out.join(', ') + ' }' : '{}';
  } finally { ctx.seen.pop(); }
}
function inspect(value, opts) {
  var o = opts !== null && typeof opts === 'object' ? opts : {}, d = inspect.defaultOptions;
  return formatValue(value, 0, { seen: [], depth: o.depth === undefined ? d.depth : o.depth, max: o.maxArrayLength === undefined ? d.maxArrayLength : +o.maxArrayLength });
}
inspect.defaultOptions = Object.assign({}, defaults);

// ---- format
function format(first) { return formatWith({}, arguments); }
function formatWith(options, args) {
  var first = args[0], at = 0, out = '';
  if (typeof first === 'string') {
    at = 1;
    out = first.replace(/%[sdifjoO%]/g, function (m) {
      if (m === '%%') return '%';
      if (at >= args.length) return m;
      var v = args[at++];
      switch (m[1]) {
        case 's': return String(v);
        case 'd': return typeof v === 'bigint' ? v + 'n' : typeof v === 'symbol' || (typeof v === 'object' && v !== null) ? 'NaN' : String(Number(v));
        case 'i': return typeof v === 'bigint' ? v + 'n' : typeof v === 'symbol' || (typeof v === 'object' && v !== null) ? 'NaN' : String(parseInt(v, 10));
        case 'f': return String(parseFloat(v));
        case 'j': return JSON.stringify(v);      // a cycle throws
        default: return inspect(v, options);
      }
    });
  }
  for (; at < args.length; at++) out += (at ? ' ' : '') + inspect(args[at], options);
  return out;
}

// ---- the rest
function inherits(ctor, superCtor) {
  if (ctor === undefined || ctor === null) throw new TypeError('The constructor to "inherits" must not be null or undefined');
  if (superCtor === undefined || superCtor === null) throw new TypeError('The super constructor to "inherits" must not be null or undefined');
  if (superCtor.prototype === undefined || superCtor.prototype === null) throw new TypeError('The super constructor to "inherits" must have a prototype');
  Object.defineProperty(ctor, 'super_', { value: superCtor, writable: true, configurable: true });
  Object.setPrototypeOf(ctor.prototype, superCtor.prototype);
}
var promisifyCustom = Symbol.for('nodejs.util.promisify.custom');
function promisify(original) {
  if (typeof original !== 'function') throw internal.invalidType('original', 'of type function', original);
  if (original[promisifyCustom]) {
    var fn = original[promisifyCustom];
    if (typeof fn !== 'function') throw internal.invalidType('util.promisify.custom', 'of type function', fn);
    return Object.defineProperty(fn, promisifyCustom, { value: fn, enumerable: false, writable: false, configurable: true });
  }
  function wrapped() {
    var self = this, args = Array.prototype.slice.call(arguments);
    return new Promise(function (resolve, reject) {
      args.push(function (err, value) { if (err) reject(err); else resolve(value); });
      original.apply(self, args);
    });
  }
  Object.defineProperty(wrapped, promisifyCustom, { value: wrapped, enumerable: false, writable: false, configurable: true });
  return Object.defineProperty(wrapped, 'name', { value: 'promisified', configurable: true });      // name and length 0 as the original's
}
promisify.custom = promisifyCustom;
function callbackify(original) {
  if (typeof original !== 'function') throw internal.invalidType('original', 'of type function', original);
  function callbackified() {
    var args = Array.prototype.slice.call(arguments), cb = args.pop(), self = this;
    if (typeof cb !== 'function') throw internal.invalidType('last argument', 'of type function', cb);
    original.apply(this, args).then(function (v) { internal.process.nextTick(cb.bind(self), null, v); }, function (e) {
      if (!e) { var w = new Error('Promise was rejected with falsy value'); w.reason = e; e = w; }
      internal.process.nextTick(cb.bind(self), e);
    });
  }
  return callbackified;
}
var warned = Object.create(null);
function deprecate(fn, msg, code) {
  if (typeof fn !== 'function') throw new TypeError('The "fn" argument must be of type function');
  var done = false;
  function deprecated() {
    if (!done) { done = true; if (code === undefined || !warned[code]) { if (code !== undefined) warned[code] = true; internal.host.log('(node) ' + (code ? '[' + code + '] ' : '') + 'DeprecationWarning: ' + msg); } }
    return new.target ? Reflect.construct(fn, arguments, new.target) : fn.apply(this, arguments);
  }
  Object.setPrototypeOf(deprecated, fn);
  if (fn.prototype) deprecated.prototype = fn.prototype;
  return deprecated;
}
function debuglog(set) {
  set = String(set).toUpperCase();
  var env = internal.process.env.NODE_DEBUG || '', on = env.split(',').some(function (p) { p = p.trim().toUpperCase(); return p && new RegExp('^' + p.replace(/[|\\{}()[\]^$+?.]/g, '\\$&').replace(/\*/g, '.*') + '$').test(set); });
  var log = function () { if (on) internal.host.log(set + ' ' + internal.process.pid + ': ' + format.apply(null, arguments)); };
  log.enabled = on;
  return log;
}
function sameValueZero(a, b) { return a === b || (a !== a && b !== b); }
function deepEqual(a, b, strict, seen) {
  if (strict ? Object.is(a, b) : a == b || (a !== a && b !== b)) return true;      // eslint-disable-line eqeqeq
  if (typeof a !== 'object' || typeof b !== 'object' || a === null || b === null) return false;
  if (strict && Object.getPrototypeOf(a) !== Object.getPrototypeOf(b)) return false;
  var ta = tag(a), tb = tag(b), i;
  if (ta !== tb) return false;
  if (Array.isArray(a) !== Array.isArray(b)) return false;
  if (ta === 'Date') { if (a.getTime() !== b.getTime() && !(isNaN(a.getTime()) && isNaN(b.getTime()))) return false; }
  else if (ta === 'RegExp') { if (a.source !== b.source || a.flags !== b.flags || a.lastIndex !== b.lastIndex) return false; }
  else if (a instanceof Error || b instanceof Error) { if (a.message !== b.message || a.name !== b.name) return false; }
  else if (ta === 'Number' || ta === 'String' || ta === 'Boolean' || ta === 'BigInt' || ta === 'Symbol') { if (!Object.is(a.valueOf(), b.valueOf())) return false; }
  else if (ArrayBuffer.isView(a) && !(a instanceof DataView)) {
    if (a.length !== b.length) return false;
    for (i = 0; i < a.length; i++) if (strict ? !Object.is(a[i], b[i]) : a[i] != b[i]) return false;      // eslint-disable-line eqeqeq
  } else if (ta === 'ArrayBuffer') { var ua = new Uint8Array(a), ub = new Uint8Array(b); if (ua.length !== ub.length) return false; for (i = 0; i < ua.length; i++) if (ua[i] !== ub[i]) return false; }
  if (!seen) seen = [];
  for (i = 0; i < seen.length; i++) if (seen[i][0] === a && seen[i][1] === b) return true;
  seen.push([a, b]);
  try {
    if (ta === 'Set') {
      if (a.size !== b.size) return false;
      var rest = Array.from(b), ok = true;
      a.forEach(function (v) {
        if (!ok) return;
        var at = -1;
        for (var j = 0; j < rest.length; j++) if (strict || (typeof v === 'object' && v !== null) ? sameValueZero(v, rest[j]) : v == rest[j]) { at = j; break; }      // eslint-disable-line eqeqeq
        if (at < 0) ok = false; else rest.splice(at, 1);
      });
      if (!ok) return false;
    } else if (ta === 'Map') {
      if (a.size !== b.size) return false;
      var good = true, left = Array.from(b);
      a.forEach(function (v, k) {
        if (!good) return;
        var at = -1;
        for (var j = 0; j < left.length; j++) if ((typeof k !== 'object' || k === null ? (strict ? sameValueZero(k, left[j][0]) : k == left[j][0]) : deepEqual(k, left[j][0], strict, seen)) && deepEqual(v, left[j][1], strict, seen)) { at = j; break; }      // eslint-disable-line eqeqeq
        if (at < 0) good = false; else left.splice(at, 1);
      });
      if (!good) return false;
    }
    var typed = ArrayBuffer.isView(a) && !(a instanceof DataView);
    var ka = Object.keys(a), kb = Object.keys(b);
    if (typed) { ka = ka.filter(function (k) { return !/^\d+$/.test(k); }); kb = kb.filter(function (k) { return !/^\d+$/.test(k); }); }
    if (Array.isArray(a)) {      // a hole counts as undefined, members of a Set are compared by identity (as the original, asked 2026-12-26)
      if (a.length !== b.length) return false;
      for (i = 0; i < a.length; i++) if (!deepEqual(a[i], b[i], strict, seen)) return false;
      ka = ka.filter(function (k) { return !/^\d+$/.test(k); }); kb = kb.filter(function (k) { return !/^\d+$/.test(k); });
    }
    if (ka.length !== kb.length) return false;
    for (i = 0; i < ka.length; i++) { if (!hasOwn.call(b, ka[i])) return false; if (!deepEqual(a[ka[i]], b[ka[i]], strict, seen)) return false; }
    if (strict) {
      var sa = Object.getOwnPropertySymbols(a).filter(function (s) { return Object.prototype.propertyIsEnumerable.call(a, s); }), sb = Object.getOwnPropertySymbols(b).filter(function (s) { return Object.prototype.propertyIsEnumerable.call(b, s); });
      if (sa.length !== sb.length) return false;
      for (i = 0; i < sa.length; i++) { if (sb.indexOf(sa[i]) < 0) return false; if (!deepEqual(a[sa[i]], b[sa[i]], strict, seen)) return false; }
    }
    return true;
  } finally { seen.pop(); }
}
internal.deepEqual = deepEqual;
var GeneratorFunction = Object.getPrototypeOf(function* () {}).constructor, AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
var types = {
  isDate: function (v) { return tag(v) === 'Date' && v instanceof Date; }, isRegExp: function (v) { return tag(v) === 'RegExp' && v instanceof RegExp; }, isPromise: function (v) { return v instanceof Promise; },
  isArrayBuffer: function (v) { return v instanceof ArrayBuffer; }, isArrayBufferView: function (v) { return ArrayBuffer.isView(v); }, isTypedArray: function (v) { return v instanceof TypedArray; },
  isDataView: function (v) { return v instanceof DataView; }, isMap: function (v) { return v instanceof Map; }, isSet: function (v) { return v instanceof Set; }, isWeakMap: function (v) { return v instanceof WeakMap; },
  isWeakSet: function (v) { return v instanceof WeakSet; }, isError: function (v) { return v instanceof Error; }, isNativeError: function (v) { return tag(v) === 'Error' && v instanceof Error; },
  isGeneratorFunction: function (v) { return v instanceof GeneratorFunction; }, isGeneratorObject: function (v) { return tag(v) === 'Generator'; }, isAsyncFunction: function (v) { return v instanceof AsyncFunction; },
  isSymbol: function (v) { return typeof v === 'symbol'; }, isStringObject: function (v) { return v instanceof String; }, isNumberObject: function (v) { return v instanceof Number; },
  isBooleanObject: function (v) { return v instanceof Boolean; }, isBoxedPrimitive: function (v) { return v instanceof String || v instanceof Number || v instanceof Boolean || (typeof v === 'object' && v !== null && (tag(v) === 'Symbol' || tag(v) === 'BigInt')); }
};
['Uint8Array', 'Uint8ClampedArray', 'Uint16Array', 'Uint32Array', 'Int8Array', 'Int16Array', 'Int32Array', 'Float32Array', 'Float64Array', 'BigInt64Array', 'BigUint64Array'].forEach(function (n) {
  var C = internal.global[n]; types['is' + n] = function (v) { return C !== undefined && v instanceof C; };
});

// ---- TextEncoder, TextDecoder (UTF-8, UTF-16LE, Latin-1)
function utf8Encode(s) {
  var out = new Uint8Array(s.length * 3), n = 0;
  for (var i = 0; i < s.length; i++) {
    var c = s.charCodeAt(i);
    if (c >= 0xd800 && c <= 0xdbff && i + 1 < s.length && s.charCodeAt(i + 1) >= 0xdc00 && s.charCodeAt(i + 1) <= 0xdfff) c = 0x10000 + ((c - 0xd800) << 10) + (s.charCodeAt(++i) - 0xdc00);
    else if (c >= 0xd800 && c <= 0xdfff) c = 0xfffd;
    if (c < 0x80) out[n++] = c;
    else if (c < 0x800) { out[n++] = 0xc0 | (c >> 6); out[n++] = 0x80 | (c & 63); }
    else if (c < 0x10000) { out[n++] = 0xe0 | (c >> 12); out[n++] = 0x80 | ((c >> 6) & 63); out[n++] = 0x80 | (c & 63); }
    else { out[n++] = 0xf0 | (c >> 18); out[n++] = 0x80 | ((c >> 12) & 63); out[n++] = 0x80 | ((c >> 6) & 63); out[n++] = 0x80 | (c & 63); }
  }
  return out.subarray(0, n);
}
// Decodes as the WHATWG standard: one U+FFFD per maximal invalid part. Answers the text; state.rest: how many bytes at the end are an unfinished character (stream), state.bad: something was invalid.
function utf8Decode(b, start, end, state) {
  var out = '', chunk = [], i = start;
  while (i < end) {
    var c = b[i], need = 0, lo = 0x80, hi = 0xbf, cp;
    if (c < 0x80) { chunk.push(c); i++; }
    else {
      if (c >= 0xc2 && c <= 0xdf) { need = 1; cp = c & 0x1f; }
      else if (c >= 0xe0 && c <= 0xef) { need = 2; cp = c & 0x0f; if (c === 0xe0) lo = 0xa0; if (c === 0xed) hi = 0x9f; }
      else if (c >= 0xf0 && c <= 0xf4) { need = 3; cp = c & 0x07; if (c === 0xf0) lo = 0x90; if (c === 0xf4) hi = 0x8f; }
      if (!need) { chunk.push(0xfffd); if (state) state.bad = true; i++; }
      else {
        var j = i + 1, okay = true;
        for (var k = 0; k < need; k++, j++) {
          if (j >= end) { if (state && state.stream) { state.rest = end - i; i = end; okay = null; } else okay = false; break; }
          var d = b[j];
          if (d < lo || d > hi) { okay = false; break; }
          lo = 0x80; hi = 0xbf; cp = (cp << 6) | (d & 0x3f);
        }
        if (okay === null) break;
        if (!okay) { chunk.push(0xfffd); if (state) state.bad = true; i = j; }
        else { if (cp >= 0x10000) { cp -= 0x10000; chunk.push(0xd800 | (cp >> 10), 0xdc00 | (cp & 0x3ff)); } else chunk.push(cp); i = j; }
      }
    }
    if (chunk.length > 8000) { out += String.fromCharCode.apply(null, chunk); chunk = []; }
  }
  return out + String.fromCharCode.apply(null, chunk);
}
internal.utf8Encode = utf8Encode; internal.utf8Decode = utf8Decode;
function TextEncoder() { if (!(this instanceof TextEncoder)) throw new TypeError("Class constructor TextEncoder cannot be invoked without 'new'"); }
Object.defineProperty(TextEncoder.prototype, 'encoding', { get: function () { return 'utf-8'; }, enumerable: true, configurable: true });
TextEncoder.prototype.encode = function encode(input) { return new Uint8Array(utf8Encode(input === undefined ? '' : String(input))); };
TextEncoder.prototype.encodeInto = function encodeInto(src, dest) {
  if (typeof src !== 'string') throw internal.invalidType('src', 'of type string', src);
  if (!(dest instanceof Uint8Array)) throw internal.invalidType('dest', 'an instance of Uint8Array', dest);
  var read = 0, written = 0;
  for (var i = 0; i < src.length; ) {
    var pair = src.charCodeAt(i) >= 0xd800 && src.charCodeAt(i) <= 0xdbff && i + 1 < src.length && src.charCodeAt(i + 1) >= 0xdc00 && src.charCodeAt(i + 1) <= 0xdfff, bytes = utf8Encode(src.slice(i, i + (pair ? 2 : 1)));
    if (written + bytes.length > dest.length) break;
    dest.set(bytes, written); written += bytes.length; i += pair ? 2 : 1; read = i;
  }
  return { written: written, read: read };
};
var labels = { 'utf-8': 'utf-8', 'utf8': 'utf-8', 'unicode-1-1-utf-8': 'utf-8', 'utf-16le': 'utf-16le', 'utf-16': 'utf-16le', 'ucs-2': 'utf-16le', 'utf-16be': 'utf-16be', 'latin1': 'iso-8859-1', 'iso-8859-1': 'iso-8859-1', 'ascii': 'us-ascii', 'us-ascii': 'us-ascii', 'windows-1252': 'windows-1252' };
function TextDecoder(label, options) {
  if (!(this instanceof TextDecoder)) throw new TypeError("Class constructor TextDecoder cannot be invoked without 'new'");
  var name = labels[String(label === undefined ? 'utf-8' : label).trim().toLowerCase()];
  if (!name) throw internal.coded(RangeError, 'ERR_ENCODING_NOT_SUPPORTED', 'The "' + label + '" encoding is not supported');
  this._encoding = name; this._fatal = !!(options && options.fatal); this._ignoreBOM = !!(options && options.ignoreBOM); this._pending = null; this._started = false;
}
['encoding', 'fatal', 'ignoreBOM'].forEach(function (k) { Object.defineProperty(TextDecoder.prototype, k, { get: function () { return this['_' + k]; }, enumerable: true, configurable: true }); });
TextDecoder.prototype.decode = function decode(input, options) {
  var bytes;
  if (input === undefined) bytes = new Uint8Array(0);
  else if (input instanceof ArrayBuffer || tag(input) === 'SharedArrayBuffer') bytes = new Uint8Array(input);
  else if (ArrayBuffer.isView(input)) bytes = new Uint8Array(input.buffer, input.byteOffset, input.byteLength);
  else throw internal.coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "list" argument must be an instance of SharedArrayBuffer, ArrayBuffer or ArrayBufferView.');
  var stream = !!(options && options.stream), out;
  if (this._pending) { var joined = new Uint8Array(this._pending.length + bytes.length); joined.set(this._pending); joined.set(bytes, this._pending.length); bytes = joined; this._pending = null; }
  if (this._encoding === 'utf-8') {
    var state = { stream: stream, rest: 0, bad: false };
    out = utf8Decode(bytes, 0, bytes.length, state);
    if (state.bad && this._fatal) throw internal.coded(TypeError, 'ERR_ENCODING_INVALID_ENCODED_DATA', 'The encoded data was not valid for encoding utf-8');
    if (state.rest) this._pending = bytes.slice(bytes.length - state.rest);
  } else if (this._encoding === 'utf-16le' || this._encoding === 'utf-16be') {
    var n = bytes.length & ~1, units = [], high = this._encoding === 'utf-16be' ? 0 : 1;
    out = '';
    for (var i = 0; i < n; i += 2) { units.push(bytes[i + 1 - high] | (bytes[i + high] << 8)); if (units.length > 8000) { out += String.fromCharCode.apply(null, units); units = []; } }
    out += String.fromCharCode.apply(null, units);
    if (bytes.length & 1) { if (stream) this._pending = bytes.slice(n); else if (this._fatal) throw internal.coded(TypeError, 'ERR_ENCODING_INVALID_ENCODED_DATA', 'The encoded data was not valid for encoding ' + this._encoding); else out += '\ufffd'; }
  } else {
    var cp1252 = '\u20ac\u0081\u201a\u0192\u201e\u2026\u2020\u2021\u02c6\u2030\u0160\u2039\u0152\u008d\u017d\u008f\u0090\u2018\u2019\u201c\u201d\u2022\u2013\u2014\u02dc\u2122\u0161\u203a\u0153\u009d\u017e\u0178';
    out = '';
    for (var k = 0; k < bytes.length; k++) out += this._encoding === 'windows-1252' && bytes[k] >= 0x80 && bytes[k] < 0xa0 ? cp1252[bytes[k] - 0x80] : String.fromCharCode(bytes[k]);
  }
  if (!this._started && !this._ignoreBOM && out.charCodeAt(0) === 0xfeff) out = out.slice(1);
  this._started = stream && (this._started || out.length > 0 || bytes.length > 0);
  return out;
};

module.exports = {
  promisify: promisify, callbackify: callbackify, format: format, formatWithOptions: function formatWithOptions(options) { if (options === null || typeof options !== 'object') throw internal.invalidType('inspectOptions', 'of type object', options); return formatWith(options, Array.prototype.slice.call(arguments, 1)); }, inspect: inspect,
  deprecate: deprecate, inherits: inherits, types: types, isDeepStrictEqual: function isDeepStrictEqual(a, b) { return deepEqual(a, b, true); }, debuglog: debuglog,
  isArray: Array.isArray, isBoolean: function (v) { return typeof v === 'boolean'; }, isNull: function (v) { return v === null; }, isNullOrUndefined: function (v) { return v == null; },
  isNumber: function (v) { return typeof v === 'number'; }, isString: function (v) { return typeof v === 'string'; }, isSymbol: function (v) { return typeof v === 'symbol'; }, isUndefined: function (v) { return v === undefined; },
  isRegExp: types.isRegExp, isObject: function (v) { return v !== null && typeof v === 'object'; }, isDate: types.isDate, isError: types.isError, isFunction: function (v) { return typeof v === 'function'; },
  isPrimitive: function (v) { return v === null || (typeof v !== 'object' && typeof v !== 'function'); }, isBuffer: function (v) { return v instanceof Uint8Array && v._isBuffer === true; },
  TextEncoder: TextEncoder, TextDecoder: TextDecoder
};
module.exports.createProxyObject = function createProxyObject(target, handler) { return new Proxy(target, handler); };      // the original's name for it
