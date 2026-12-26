// require('buffer'): Buffer as Node's, a Uint8Array with the methods the original lists (and the usual rest of them).
var util = internal.require('util'), invalidType = internal.invalidType, outOfRange = internal.outOfRange, coded = internal.coded;
var kMaxLength = 0x7fffffff;
class FastBuffer extends Uint8Array {}
function Buffer(arg, encodingOrOffset, length) {
  if (typeof arg === 'number') {
    if (typeof encodingOrOffset === 'string') throw invalidType('string', 'of type string', arg);
    return Buffer.alloc(arg);
  }
  return Buffer.from(arg, encodingOrOffset, length);
}
Buffer.prototype = FastBuffer.prototype;
Object.defineProperty(Buffer.prototype, 'constructor', { value: Buffer, writable: true, configurable: true });
Object.setPrototypeOf(Buffer, Uint8Array);
Object.defineProperty(Buffer, Symbol.species, { get: function () { return FastBuffer; }, configurable: true });
Object.defineProperty(FastBuffer, Symbol.species, { get: function () { return FastBuffer; }, configurable: true });
Buffer.prototype._isBuffer = true;
Buffer.poolSize = 8192;

var encodings = { 'utf8': 'utf8', 'utf-8': 'utf8', 'hex': 'hex', 'base64': 'base64', 'base64url': 'base64url', 'ascii': 'ascii', 'latin1': 'latin1', 'binary': 'latin1', 'ucs2': 'utf16le', 'ucs-2': 'utf16le',
  'utf16le': 'utf16le', 'utf-16le': 'utf16le' };
function encodingOf(enc, strict) {
  if (enc === undefined || enc === null || enc === '') return 'utf8';
  var e = encodings[enc] || encodings[String(enc).toLowerCase()];
  if (!e) { if (strict === false) return undefined; throw coded(TypeError, 'ERR_UNKNOWN_ENCODING', 'Unknown encoding: ' + enc); }
  return e;
}
var b64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/', b64url = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_', b64value = new Int8Array(128).fill(-1);
for (var bi = 0; bi < 64; bi++) { b64value[b64.charCodeAt(bi)] = bi; b64value[b64url.charCodeAt(bi)] = bi; }
function base64Decode(s) {
  var out = new Uint8Array(Math.floor(s.length * 3 / 4) + 3), n = 0, acc = 0, bits = 0;
  for (var i = 0; i < s.length; i++) {
    var c = s.charCodeAt(i);
    if (c === 61) break;
    var v = c < 128 ? b64value[c] : -1;
    if (v < 0) continue;
    acc = ((acc << 6) | v) & 0xffffff; bits += 6;
    if (bits >= 8) { bits -= 8; out[n++] = (acc >> bits) & 0xff; }
  }
  return out.subarray(0, n);
}
function base64Encode(b, start, end, url) {
  var table = url ? b64url : b64, out = '', i;
  for (i = start; i + 2 < end; i += 3) { var n = (b[i] << 16) | (b[i + 1] << 8) | b[i + 2]; out += table[n >> 18] + table[(n >> 12) & 63] + table[(n >> 6) & 63] + table[n & 63]; }
  if (i + 1 === end) { var a = b[i]; out += table[a >> 2] + table[(a & 3) << 4] + (url ? '' : '=='); }
  else if (i + 2 === end) { var m = (b[i] << 8) | b[i + 1]; out += table[m >> 10] + table[(m >> 4) & 63] + table[(m & 15) << 2] + (url ? '' : '='); }
  return out;
}
function hexValue(c) { return c >= 48 && c <= 57 ? c - 48 : c >= 97 && c <= 102 ? c - 87 : c >= 65 && c <= 70 ? c - 55 : -1; }
// The bytes of a text in an encoding.
function encode(s, enc) {
  var out, i;
  switch (enc) {
    case 'utf8': return internal.utf8Encode(s);
    case 'hex': {
      out = new Uint8Array(s.length >> 1);
      for (i = 0; i < out.length; i++) { var hi = hexValue(s.charCodeAt(2 * i)), lo = hexValue(s.charCodeAt(2 * i + 1)); if (hi < 0 || lo < 0) return out.subarray(0, i); out[i] = (hi << 4) | lo; }
      return out;
    }
    case 'base64': case 'base64url': return base64Decode(s);
    case 'ascii': case 'latin1': out = new Uint8Array(s.length); for (i = 0; i < s.length; i++) out[i] = s.charCodeAt(i) & 0xff; return out;
    default: out = new Uint8Array(s.length * 2); for (i = 0; i < s.length; i++) { var c = s.charCodeAt(i); out[2 * i] = c & 0xff; out[2 * i + 1] = c >> 8; } return out;
  }
}
function chars(codes) { var out = ''; for (var i = 0; i < codes.length; i += 8192) out += String.fromCharCode.apply(null, codes.subarray(i, i + 8192)); return out; }
function decode(b, enc, start, end) {
  var i, out;
  switch (enc) {
    case 'utf8': return internal.utf8Decode(b, start, end);
    case 'hex': out = ''; for (i = start; i < end; i++) out += (b[i] < 16 ? '0' : '') + b[i].toString(16); return out;
    case 'base64': return base64Encode(b, start, end, false);
    case 'base64url': return base64Encode(b, start, end, true);
    case 'latin1': return chars(b.subarray(start, end));
    case 'ascii': { var a = new Uint8Array(end - start); for (i = start; i < end; i++) a[i - start] = b[i] & 0x7f; return chars(a); }
    default: { var n = (end - start) >> 1, u = new Uint16Array(n); for (i = 0; i < n; i++) u[i] = b[start + 2 * i] | (b[start + 2 * i + 1] << 8); return chars(u); }
  }
}
function wrap(u8) { return new FastBuffer(u8.buffer, u8.byteOffset, u8.byteLength); }
function checkSize(size) {
  if (typeof size !== 'number') throw invalidType('size', 'of type number', size);
  if (!(size >= 0 && size <= kMaxLength)) throw outOfRange('size', '>= 0 && <= 4294967296', size);
}
Buffer.alloc = function alloc(size, fill, encoding) {
  checkSize(size);
  var b = new FastBuffer(size);
  if (fill !== undefined && fill !== 0 && size > 0) b.fill(fill, encoding);
  return b;
};
Buffer.allocUnsafe = function allocUnsafe(size) { checkSize(size); return new FastBuffer(size); };
Buffer.allocUnsafeSlow = function allocUnsafeSlow(size) { checkSize(size); return new FastBuffer(size); };
function isAnyArrayBuffer(v) { var t = Object.prototype.toString.call(v); return v instanceof ArrayBuffer || t === '[object ArrayBuffer]' || t === '[object SharedArrayBuffer]'; }
function fromArrayLike(a) { var n = a.length >>> 0 === a.length ? a.length : 0, b = new FastBuffer(n < 0 ? 0 : n); for (var i = 0; i < b.length; i++) b[i] = a[i] & 255; return b; }
Buffer.from = function from(value, encodingOrOffset, length) {
  if (typeof value === 'string') return wrap(encode(value, encodingOf(encodingOrOffset)));
  if (typeof value === 'object' && value !== null) {
    if (isAnyArrayBuffer(value)) {
      var offset = encodingOrOffset === undefined ? 0 : +encodingOrOffset || 0, max = value.byteLength - offset;
      if (max < 0) throw coded(RangeError, 'ERR_BUFFER_OUT_OF_BOUNDS', '"offset" is outside of buffer bounds');
      if (length === undefined) length = max; else { length = +length; if (length > 0) { if (length > max) throw coded(RangeError, 'ERR_BUFFER_OUT_OF_BOUNDS', '"length" is outside of buffer bounds'); } else length = 0; }
      return new FastBuffer(value, offset, length);
    }
    var prim = value.valueOf && value.valueOf();
    if (prim != null && prim !== value && (typeof prim === 'string' || typeof prim === 'object')) return Buffer.from(prim, encodingOrOffset, length);
    if (ArrayBuffer.isView(value) && !(value instanceof DataView)) { if (value instanceof Uint8Array) { var copy = new FastBuffer(value.length); copy.set(value); return copy; } return fromArrayLike(value); }
    if (value.length !== undefined) return typeof value.length === 'number' ? fromArrayLike(value) : new FastBuffer(0);
    if (value.type === 'Buffer' && Array.isArray(value.data)) return fromArrayLike(value.data);
    if (typeof value[Symbol.toPrimitive] === 'function') { var p = value[Symbol.toPrimitive]('string'); if (typeof p === 'string') return wrap(encode(p, encodingOf(encodingOrOffset))); }
  }
  throw invalidType('first argument', 'of type string or an instance of Buffer, ArrayBuffer, or Array or an Array-like Object', value);
};
Buffer.of = function of() { return fromArrayLike(arguments); };
Buffer.isBuffer = function isBuffer(b) { return b instanceof Buffer; };
Buffer.isEncoding = function isEncoding(enc) { return typeof enc === 'string' && enc.length !== 0 && encodingOf(enc, false) !== undefined; };
Buffer.byteLength = function byteLength(value, encoding) {
  if (typeof value !== 'string') {
    if (ArrayBuffer.isView(value) || isAnyArrayBuffer(value)) return value.byteLength;
    throw invalidType('string', 'of type string or an instance of Buffer or ArrayBuffer', value);
  }
  var enc = encodingOf(encoding, false) || 'utf8';
  switch (enc) {
    case 'utf8': return internal.utf8Encode(value).length;
    case 'hex': return value.length >>> 1;
    case 'ascii': case 'latin1': return value.length;
    case 'utf16le': return value.length * 2;
    default: { var n = value.length; if (n > 0 && value.charCodeAt(n - 1) === 61) n--; if (n > 1 && value.charCodeAt(n - 1) === 61) n--; return (n * 3) >>> 2; }
  }
};
Buffer.concat = function concat(list, length) {
  if (!Array.isArray(list)) throw invalidType('list', 'an instance of Array', list);
  var i;
  if (length === undefined) { length = 0; for (i = 0; i < list.length; i++) if (list[i] && list[i].length) length += list[i].length; }
  else { if (typeof length !== 'number') throw invalidType('length', 'of type number', length); if (!(length >= 0 && length <= kMaxLength) || length !== Math.floor(length)) throw outOfRange('length', '>= 0 && <= ' + kMaxLength, length); }
  var out = Buffer.alloc(length), at = 0;
  for (i = 0; i < list.length; i++) {
    var b = list[i];
    if (!(b instanceof Uint8Array)) throw invalidType('list[' + i + ']', 'an instance of Buffer or Uint8Array', b);
    if (at + b.length > length) { out.set(b.subarray(0, length - at), at); at = length; break; }
    out.set(b, at); at += b.length;
  }
  return out;
};
function compareBytes(a, b) {
  var n = Math.min(a.length, b.length);
  for (var i = 0; i < n; i++) if (a[i] !== b[i]) return a[i] < b[i] ? -1 : 1;
  return a.length < b.length ? -1 : a.length > b.length ? 1 : 0;
}
Buffer.compare = function compare(a, b) {
  if (!(a instanceof Uint8Array)) throw invalidType('buf1', 'an instance of Buffer or Uint8Array', a);
  if (!(b instanceof Uint8Array)) throw invalidType('buf2', 'an instance of Buffer or Uint8Array', b);
  return compareBytes(a, b);
};

var proto = Buffer.prototype;
function def(name, fn) { Object.defineProperty(proto, name, { value: fn, writable: true, enumerable: false, configurable: true }); }
function clampIndex(v, len, def_) { if (v === undefined) return def_; v = Math.trunc(+v) || 0; if (v < 0) { v += len; return v < 0 ? 0 : v; } return v > len ? len : v; }
def('toString', function toString(encoding, start, end) {
  if (arguments.length === 0) return internal.utf8Decode(this, 0, this.length);
  var len = this.length;
  if (start === undefined || start <= 0) start = 0; else if (start >= len) return ''; else start = Math.trunc(start) || 0;
  if (end === undefined || end > len) end = len; else end = Math.trunc(end) || 0;
  if (end <= start) return '';
  return decode(this, encodingOf(encoding), start, end);
});
def('toLocaleString', proto.toString);
def('slice', function slice(start, end) { var s = clampIndex(start, this.length, 0), e = clampIndex(end, this.length, this.length); return new FastBuffer(this.buffer, this.byteOffset + s, e > s ? e - s : 0); });
def('subarray', proto.slice);
def('toJSON', function toJSON() { var data = new Array(this.length); for (var i = 0; i < this.length; i++) data[i] = this[i]; return { type: 'Buffer', data: data }; });
def('equals', function equals(other) {
  if (!(other instanceof Uint8Array)) throw invalidType('otherBuffer', 'an instance of Buffer or Uint8Array', other);
  return this === other || (this.byteLength === other.byteLength && compareBytes(this, other) === 0);
});
function checkRange(v, name, min, max) {
  if (typeof v !== 'number') throw invalidType(name, 'of type number', v);
  if (v !== Math.floor(v)) throw outOfRange(name, 'an integer', v);
  if (v < min || v > max) throw outOfRange(name, '>= ' + min + ' && <= ' + max, v);
}
def('compare', function compare(target, targetStart, targetEnd, sourceStart, sourceEnd) {
  if (!(target instanceof Uint8Array)) throw invalidType('target', 'an instance of Buffer or Uint8Array', target);
  if (arguments.length === 1) return compareBytes(this, target);
  if (targetStart === undefined) targetStart = 0; else checkRange(targetStart, 'targetStart', 0, kMaxLength);
  if (targetEnd === undefined) targetEnd = target.length; else checkRange(targetEnd, 'targetEnd', 0, target.length);
  if (sourceStart === undefined) sourceStart = 0; else checkRange(sourceStart, 'sourceStart', 0, kMaxLength);
  if (sourceEnd === undefined) sourceEnd = this.length; else checkRange(sourceEnd, 'sourceEnd', 0, this.length);
  if (sourceStart >= sourceEnd) return targetStart >= targetEnd ? 0 : -1;
  if (targetStart >= targetEnd) return 1;
  return compareBytes(this.subarray(sourceStart, sourceEnd), target.subarray(targetStart, targetEnd));
});
def('copy', function copy(target, targetStart, sourceStart, sourceEnd) {
  if (!(target instanceof Uint8Array)) throw invalidType('target', 'an instance of Buffer or Uint8Array', target);
  function index(v, dflt) { if (v === undefined) return dflt; return Math.trunc(+v) || 0; }
  targetStart = index(targetStart, 0); sourceStart = index(sourceStart, 0); sourceEnd = index(sourceEnd, this.length);
  if (targetStart < 0) throw outOfRange('targetStart', '>= 0', targetStart);
  if (sourceStart < 0 || sourceStart > this.length) throw outOfRange('sourceStart', '>= 0 && <= ' + this.length, sourceStart);
  if (sourceEnd < 0) throw outOfRange('sourceEnd', '>= 0', sourceEnd);
  if (targetStart >= target.length || sourceStart >= sourceEnd) return 0;
  if (sourceEnd > this.length) sourceEnd = this.length;
  var n = Math.min(sourceEnd - sourceStart, target.length - targetStart);
  if (n <= 0) return 0;
  target.set(this.subarray(sourceStart, sourceStart + n), targetStart);
  return n;
});
def('write', function write(string, offset, length, encoding) {
  if (typeof string !== 'string') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'argument must be a string');
  if (offset === undefined) { offset = 0; length = this.length; }
  else if (typeof offset === 'string') { encoding = offset; offset = 0; length = this.length; }
  else {
    checkRange(offset, 'offset', 0, this.length);
    var remaining = this.length - offset;
    if (length === undefined) length = remaining;
    else if (typeof length === 'string') { encoding = length; length = remaining; }
    else { checkRange(length, 'length', 0, this.length); if (length > remaining) length = remaining; }
  }
  var enc = encodingOf(encoding), bytes = encode(string, enc);
  if (bytes.length > length) {
    bytes = bytes.subarray(0, length);
    if (enc === 'utf8') { var n = bytes.length; while (n > 0 && (bytes[n - 1] & 0xc0) === 0x80) n--; if (n > 0) { var lead = bytes[n - 1], need = lead >= 0xf0 ? 4 : lead >= 0xe0 ? 3 : lead >= 0xc0 ? 2 : 1; if (n - 1 + need > bytes.length) bytes = bytes.subarray(0, n - 1); } }
    else if (enc === 'utf16le') bytes = bytes.subarray(0, bytes.length & ~1);
  }
  this.set(bytes, offset);
  return bytes.length;
});
def('fill', function fill(value, offset, end, encoding) {
  var given = value;
  if (typeof value === 'string') {
    if (offset === undefined || typeof offset === 'string') { encoding = offset; offset = 0; end = this.length; }
    else if (typeof end === 'string') { encoding = end; end = this.length; }
    var enc = encodingOf(encoding, false);
    if (enc === undefined) throw coded(TypeError, 'ERR_UNKNOWN_ENCODING', 'Unknown encoding: ' + encoding);
    if (value.length === 0) value = 0;
    else if (value.length === 1 && (enc === 'utf8' || enc === 'latin1')) { var code = value.charCodeAt(0); if (enc === 'latin1' || code < 128) value = code; }
    if (typeof value === 'string') value = encode(value, enc);
  } else if (typeof value === 'boolean') value = +value;
  if (offset === undefined) offset = 0; else checkRange(offset, 'offset', 0, kMaxLength);
  if (end === undefined) end = this.length; else checkRange(end, 'end', 0, this.length);
  if (offset >= end) return this;
  if (typeof value === 'number') { Uint8Array.prototype.fill.call(this, value & 255, offset, end); return this; }
  if (!(value instanceof Uint8Array)) { Uint8Array.prototype.fill.call(this, +value & 255, offset, end); return this; }
  if (value.length === 0) { if (typeof given === 'string') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'value' is invalid. Received '" + given + "'"); Uint8Array.prototype.fill.call(this, 0, offset, end); return this; }
  for (var i = offset, j = 0; i < end; i++, j = j + 1 === value.length ? 0 : j + 1) this[i] = value[j];
  return this;
});
function search(buf, value, byteOffset, encoding, forward) {
  if (typeof byteOffset === 'string') { encoding = byteOffset; byteOffset = undefined; }
  var len = buf.length, i, j;
  byteOffset = +byteOffset;
  if (byteOffset !== byteOffset) byteOffset = forward ? 0 : len;
  byteOffset = Math.trunc(byteOffset);
  if (byteOffset < 0) byteOffset += len;
  if (typeof value === 'number') {
    value &= 255;
    if (forward) { for (i = Math.max(0, byteOffset); i < len; i++) if (buf[i] === value) return i; }
    else for (i = Math.min(byteOffset, len - 1); i >= 0; i--) if (buf[i] === value) return i;
    return -1;
  }
  var needle;
  if (typeof value === 'string') needle = encode(value, encodingOf(encoding));
  else if (value instanceof Uint8Array) needle = value;
  else throw invalidType('value', 'one of type number or string or an instance of Buffer or Uint8Array', value);
  if (byteOffset < 0) { if (forward) byteOffset = 0; else return -1; }
  if (needle.length === 0) return forward ? Math.min(byteOffset, len) : Math.min(byteOffset, len);
  if (forward) {
    for (i = byteOffset; i + needle.length <= len; i++) { for (j = 0; j < needle.length && buf[i + j] === needle[j]; j++); if (j === needle.length) return i; }
  } else {
    for (i = Math.min(byteOffset, len - needle.length); i >= 0; i--) { for (j = 0; j < needle.length && buf[i + j] === needle[j]; j++); if (j === needle.length) return i; }
  }
  return -1;
}
def('indexOf', function indexOf(value, byteOffset, encoding) { return search(this, value, byteOffset, encoding, true); });
def('lastIndexOf', function lastIndexOf(value, byteOffset, encoding) { return search(this, value, byteOffset, encoding, false); });
def('includes', function includes(value, byteOffset, encoding) { return search(this, value, byteOffset, encoding, true) !== -1; });
function swapper(size) {
  return function () {
    var len = this.length;
    if (len % size !== 0) throw coded(RangeError, 'ERR_INVALID_BUFFER_SIZE', 'Buffer size must be a multiple of ' + size * 8 + '-bits');
    for (var i = 0; i < len; i += size) for (var a = i, b = i + size - 1; a < b; a++, b--) { var t = this[a]; this[a] = this[b]; this[b] = t; }
    return this;
  };
}
def('swap16', swapper(2)); def('swap32', swapper(4)); def('swap64', swapper(8));

// ---- numbers
function bounds(buf, offset, size) {
  if (typeof offset !== 'number') throw invalidType('offset', 'of type number', offset);
  if (offset !== Math.floor(offset)) throw outOfRange('offset', 'an integer', offset);
  if (buf.length - size < 0) throw coded(RangeError, 'ERR_BUFFER_OUT_OF_BOUNDS', 'Attempt to access memory outside buffer bounds');
  if (offset < 0 || offset > buf.length - size) throw outOfRange('offset', '>= 0 and <= ' + (buf.length - size), offset);
}
function view(buf) { return new DataView(buf.buffer, buf.byteOffset, buf.byteLength); }
function group3(s) { var out = '', i = s.length, start = s[0] === '-' ? 1 : 0; for (; i >= start + 4; i -= 3) out = '_' + s.slice(i - 3, i) + out; return s.slice(0, i) + out; }
function rangeText(min, max, big) {
  var n = big ? 'n' : '';
  if (typeof min === 'bigint' || Math.abs(max) > 4294967296) {
    return String(min) === '0' ? '>= 0n and < 2n ** 64n' : '>= -(2n ** 63n) and < 2n ** 63n';
  }
  return '>= ' + min + n + ' and <= ' + max + n;
}
function valueRange(value, min, max, big) {
  if (big && typeof value !== 'bigint') return;      // the DataView refuses it
  if (value < min || value > max) {
    var text = typeof value === 'bigint' ? (value > 4294967296 || value < -4294967296 ? group3(String(value)) : String(value)) + 'n' : Math.abs(value) > 4294967296 && value === Math.floor(value) ? group3(String(value)) : String(value);
    throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "value" is out of range. It must be ' + rangeText(min, max, big) + '. Received ' + text);
  }
}
function big(s) { return typeof BigInt === 'function' ? BigInt(s) : undefined; }
var kinds = [['UInt8', 1, 'Uint8', 0, 255], ['Int8', 1, 'Int8', -128, 127], ['UInt16', 2, 'Uint16', 0, 65535], ['Int16', 2, 'Int16', -32768, 32767], ['UInt32', 4, 'Uint32', 0, 4294967295], ['Int32', 4, 'Int32', -2147483648, 2147483647],
  ['Float', 4, 'Float32'], ['Double', 8, 'Float64'], ['BigUInt64', 8, 'BigUint64', big('0'), big('18446744073709551615')], ['BigInt64', 8, 'BigInt64', big('-9223372036854775808'), big('9223372036854775807')]];
kinds.forEach(function (k) {
  var name = k[0], size = k[1], dv = k[2], min = k[3], max = k[4], big = name.indexOf('Big') === 0;
  if (typeof DataView.prototype['get' + dv] !== 'function') return;
  (size === 1 ? [''] : ['LE', 'BE']).forEach(function (end) {
    var little = end === 'LE';
    var read = function (offset) { if (offset === undefined) offset = 0; bounds(this, offset, size); return view(this)['get' + dv](offset, little); };
    var write = function (value, offset) {
      if (offset === undefined) offset = 0;
      if (min !== undefined) { if (!big) value = +value; valueRange(value, min, max, big); }
      bounds(this, offset, size);
      view(this)['set' + dv](offset, value, little);
      return offset + size;
    };
    Object.defineProperty(read, 'name', { value: 'read' + name + end }); Object.defineProperty(write, 'name', { value: 'write' + name + end });
    def('read' + name + end, read); def('write' + name + end, write);
    if (name.indexOf('UInt') >= 0) { def('read' + name.replace('UInt', 'Uint') + end, read); def('write' + name.replace('UInt', 'Uint') + end, write); }
  });
});
// Integers of 1 to 6 bytes.
function byteLengthOf(n) { if (typeof n !== 'number') throw invalidType('byteLength', 'of type number', n); if (n !== Math.floor(n)) throw outOfRange('byteLength', 'an integer', n); if (n < 1 || n > 6) throw outOfRange('byteLength', '>= 1 and <= 6', n); }
[['UInt', false], ['Int', true]].forEach(function (k) {
  ['LE', 'BE'].forEach(function (end) {
    var little = end === 'LE', signed = k[1];
    var read = function (offset, byteLength) {
      byteLengthOf(byteLength); bounds(this, offset, byteLength);
      var v = 0, i;
      if (little) for (i = byteLength - 1; i >= 0; i--) v = v * 256 + this[offset + i]; else for (i = 0; i < byteLength; i++) v = v * 256 + this[offset + i];
      if (signed && v >= Math.pow(2, 8 * byteLength - 1)) v -= Math.pow(2, 8 * byteLength);
      return v;
    };
    var write = function (value, offset, byteLength) {
      byteLengthOf(byteLength);
      var max = signed ? Math.pow(2, 8 * byteLength - 1) - 1 : Math.pow(2, 8 * byteLength) - 1, min = signed ? -Math.pow(2, 8 * byteLength - 1) : 0;
      value = +value;
      if (value < min || value > max || value !== value) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "value" is out of range. It must be ' + (byteLength < 5 ? '>= ' + min + ' and <= ' + max : signed ? '>= -(2 ** ' + (8 * byteLength - 1) + ') and < 2 ** ' + (8 * byteLength - 1) : '>= 0 and < 2 ** ' + 8 * byteLength) + '. Received ' + (Math.abs(value) > 4294967296 ? group3(String(value)) : String(value)));
      bounds(this, offset, byteLength);
      var v = value < 0 ? value + Math.pow(2, 8 * byteLength) : value;
      for (var i = 0; i < byteLength; i++) { var at = little ? offset + i : offset + byteLength - 1 - i; this[at] = v % 256; v = Math.floor(v / 256); }
      return offset + byteLength;
    };
    def('read' + k[0] + end, read); def('write' + k[0] + end, write);
    if (!signed) { def('readUint' + end, read); def('writeUint' + end, write); }
  });
});
module.exports = { Buffer: Buffer, kMaxLength: kMaxLength, kStringMaxLength: 536870888, constants: { MAX_LENGTH: kMaxLength, MAX_STRING_LENGTH: 536870888 }, INSPECT_MAX_BYTES: 50,
  atob: internal.global.atob, btoa: internal.global.btoa };
