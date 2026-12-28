// require('zlib'): Node's zlib on the system's zlib (host.more.z_run of ffi_jsmore.c): the one-call functions, as *Sync and with a callback. XtouchPR's own code. Names as the original
// lists them; answers checked against Node 20 on the PC, not verified against the original.
// Brotli 1.2.0 (third_party/brotli, host.br_* of ffi_jsrest.h): bytes and texts of errors as the original's (asked 2026-12-26); its stream classes are Transform streams with flush(), the original's collect
// everything until end() and are no streams.
var host = internal.host.more, Buffer = internal.require('buffer').Buffer, coded = internal.coded, invalidType = internal.invalidType, nextTick = internal.process.nextTick;
var zlib = exports;
var constants = { BROTLI_MODE_FONT: 2, BROTLI_DEFAULT_WINDOW: 22, Z_PARTIAL_FLUSH: 1, Z_RLE: 3, BROTLI_MIN_QUALITY: 0, BROTLI_PARAM_LGBLOCK: 3, BROTLI_PARAM_SIZE_HINT: 5, Z_BEST_COMPRESSION: 9, BROTLI_MAX_INPUT_BLOCK_BITS: 24,
  BROTLI_DECODER_RESULT_NEEDS_MORE_OUTPUT: 3, Z_BLOCK: 5, Z_OK: 0, BROTLI_OPERATION_EMIT_METADATA: 3, BROTLI_PARAM_MODE: 0, BROTLI_MIN_WINDOW_BITS: 10, BROTLI_PARAM_LGWIN: 2, BROTLI_OPERATION_FLUSH: 1, Z_FIXED: 4,
  BROTLI_PARAM_DISABLE_LITERAL_CONTEXT_MODELING: 4, BROTLI_MAX_WINDOW_BITS: 24, BROTLI_PARAM_NPOSTFIX: 7, Z_BUF_ERROR: -5, BROTLI_OPERATION_FINISH: 2, BROTLI_MODE_TEXT: 1, Z_SYNC_FLUSH: 2, Z_DATA_ERROR: -3, Z_TREES: 6,
  Z_MEM_ERROR: -4, Z_HUFFMAN_ONLY: 2, Z_STREAM_END: 1, Z_VERSION_ERROR: -6, BROTLI_MAX_QUALITY: 11, Z_ERRNO: -1, BROTLI_PARAM_QUALITY: 1, Z_FINISH: 4, Z_DEFAULT_STRATEGY: 0, Z_DEFAULT_COMPRESSION: -1, Z_BEST_SPEED: 1,
  BROTLI_DECODER_RESULT_NEEDS_MORE_INPUT: 2, Z_FILTERED: 1, BROTLI_PARAM_NDIRECT: 8, BROTLI_DEFAULT_QUALITY: 11, Z_STREAM_ERROR: -2, BROTLI_DECODER_RESULT_SUCCESS: 1, BROTLI_MODE_GENERIC: 0, Z_NO_COMPRESSION: 0,
  Z_NO_FLUSH: 0, Z_NEED_DICT: 2, BROTLI_DECODER_RESULT_ERROR: 0, BROTLI_LARGE_MAX_WINDOW_BITS: 30, BROTLI_MIN_INPUT_BLOCK_BITS: 16, Z_FULL_FLUSH: 3, BROTLI_OPERATION_PROCESS: 0, Z_DEFAULT_WINDOWBITS: 15,
  Z_DEFAULT_MEMLEVEL: 8, Z_MIN_WINDOWBITS: 8, Z_MAX_WINDOWBITS: 15, Z_MIN_CHUNK: 64, Z_MAX_CHUNK: Infinity, Z_MIN_MEMLEVEL: 1, Z_MAX_MEMLEVEL: 9, Z_MIN_LEVEL: -1, Z_MAX_LEVEL: 9 };
zlib.constants = {};
Object.keys(constants).forEach(function (k) { Object.defineProperty(zlib.constants, k, { value: constants[k], enumerable: true, writable: false, configurable: false }); });
var codeNames = { '2': 'Z_NEED_DICT', '-1': 'Z_ERRNO', '-2': 'Z_STREAM_ERROR', '-3': 'Z_DATA_ERROR', '-4': 'Z_MEM_ERROR', '-5': 'Z_BUF_ERROR', '-6': 'Z_VERSION_ERROR' };
var codeTexts = { '-1': 'file error', '-2': 'stream error', '-3': 'data error', '-4': 'insufficient memory', '-5': 'buffer error', '-6': 'incompatible version' };
function range(o, key, min, max, def) {
  var v = o[key];
  if (v === undefined) return def;
  if (typeof v !== 'number') throw invalidType('options.' + key, 'of type number', v);
  if (!(v >= min && v <= max)) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "options.' + key + '" is out of range. It must be >= ' + min + (max === Infinity ? '' : ' and <= ' + max) + '. Received ' + v);
  return v;
}
function input(buffer) {
  if (typeof buffer === 'string') return Buffer.from(buffer);
  if (ArrayBuffer.isView(buffer)) return new Uint8Array(buffer.buffer, buffer.byteOffset, buffer.byteLength);
  if (buffer instanceof ArrayBuffer) return new Uint8Array(buffer);
  throw invalidType('buffer', 'of type string or an instance of Buffer, TypedArray, DataView, or ArrayBuffer', buffer);
}
// The options of a call or a stream, checked.
function settings(options) {
  var o = options === undefined || options === null ? {} : options;
  if (typeof o !== 'object') throw invalidType('options', 'of type object', o);
  range(o, 'chunkSize', 64, Infinity, 16384);
  var c = { flush: range(o, 'flush', 0, 5, 0), finish: range(o, 'finishFlush', 0, 5, 4), most: range(o, 'maxOutputLength', 1, 0x7fffffff, 0x7fffffff), bits: range(o, 'windowBits', 8, 15, 15), level: range(o, 'level', -1, 9, -1),
    mem: range(o, 'memLevel', 1, 9, 8), strategy: range(o, 'strategy', 0, 4, 0), dictionary: null };
  if (o.dictionary !== undefined) {
    if (ArrayBuffer.isView(o.dictionary)) c.dictionary = new Uint8Array(o.dictionary.buffer, o.dictionary.byteOffset, o.dictionary.byteLength);
    else if (o.dictionary instanceof ArrayBuffer) c.dictionary = new Uint8Array(o.dictionary);
    else throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "options.dictionary" property must be an instance of Buffer, TypedArray, DataView, or ArrayBuffer.' + internal.describe(o.dictionary));
  }
  return c;
}
// An answer of the native side: the bytes that came out, or the error.
function taken(r, most) {
  if (typeof r !== 'number') {
    if (r[1] === 'TOOBIG') throw coded(RangeError, 'ERR_BUFFER_TOO_LARGE', 'Cannot create a Buffer larger than ' + most + ' bytes');
    var e = new Error(r[1] || codeTexts[r[0]] || 'zlib error');
    e.errno = r[0]; e.code = codeNames[r[0]] || 'Z_ERRNO';
    throw e;
  }
  var out = Buffer.allocUnsafe(r);
  host.take(out);
  return out;
}
function run(mode, buffer, options) {
  var pack = mode === 1 || mode === 3 || mode === 5, data = input(buffer), c = settings(options);
  if (!host.zlib) throw coded(Error, 'ERR_FEATURE_UNAVAILABLE_ON_PLATFORM', 'zlib is unavailable in this build');
  var out = taken(host.z_run(mode, data, c.level, c.bits, c.mem, c.strategy, c.dictionary, c.most, pack ? 4 : c.finish), c.most);
  return options && options.info ? { buffer: out, engine: {} } : out;
}
[['deflate', 1], ['inflate', 2], ['gzip', 3], ['gunzip', 4], ['deflateRaw', 5], ['inflateRaw', 6], ['unzip', 7]].forEach(function (d) {
  var name = d[0], mode = d[1];
  var sync = function (buffer, options) { return run(mode, buffer, options); };
  var later = function (buffer, options, callback) {
    if (typeof options === 'function') { callback = options; options = undefined; }
    if (typeof callback !== 'function') throw invalidType('callback', 'of type function', callback);
    if (typeof buffer !== 'string' && !ArrayBuffer.isView(buffer) && !(buffer instanceof ArrayBuffer)) throw invalidType('chunk', 'of type string or an instance of Buffer, TypedArray, or DataView', buffer);
    var data = input(buffer), result;
    try { result = run(mode, data, options); } catch (e) { if (e.code === 'ERR_INVALID_ARG_TYPE' || e.code === 'ERR_OUT_OF_RANGE') throw e; nextTick(callback, e); return; }
    nextTick(callback, null, result);
  };
  Object.defineProperty(sync, 'name', { value: name + 'Sync' }); Object.defineProperty(later, 'name', { value: name });
  zlib[name + 'Sync'] = sync; zlib[name] = later;
});
zlib.crc32 = function crc32(data, value) {
  if (typeof data !== 'string' && !ArrayBuffer.isView(data)) throw invalidType('data', 'of type string or an instance of Buffer, TypedArray, or DataView', data);
  if (value === undefined) value = 0; else if (typeof value !== 'number') throw invalidType('value', 'of type number', value);
  var r = host.z_crc(input(data), value >>> 0);
  if (r === undefined) throw coded(Error, 'ERR_FEATURE_UNAVAILABLE_ON_PLATFORM', 'zlib is unavailable in this build');
  return r >>> 0;
};
// The stream classes: every write gives what zlib has ready, flush() the rest of what was written so far, as Node and the original do.
var stream = internal.require('stream'), EMPTY = Buffer.alloc(0);
[['Deflate', 1], ['Inflate', 2], ['Gzip', 3], ['Gunzip', 4], ['DeflateRaw', 5], ['InflateRaw', 6], ['Unzip', 7]].forEach(function (d) {
  var name = d[0], mode = d[1];
  var C = function (options) {
    if (!(this instanceof C)) return new C(options);
    if (!host.zlib) throw coded(Error, 'ERR_FEATURE_UNAVAILABLE_ON_PLATFORM', 'zlib is unavailable in this build');
    var c = settings(options);
    stream.Transform.call(this, options);
    Object.defineProperty(this, '_z', { value: { c: c, h: null }, writable: true });
    this.bytesWritten = 0;
    open(this);
  };
  var pack = mode === 1 || mode === 3 || mode === 5;
  function open(self) { var c = self._z.c, h = host.z_new(mode, c.level, c.bits, c.mem, c.strategy, c.dictionary); if (Array.isArray(h) || typeof h === 'string') taken(Array.isArray(h) ? h : [-4, h]); self._z.h = h; }
  function step(self, bytes, flush, callback) {
    try { var out = taken(host.z_step(self._z.h, bytes, flush)); if (out.length) self.push(out); } catch (e) { callback(e); return; }
    callback();
  }
  Object.setPrototypeOf(C.prototype, stream.Transform.prototype); Object.setPrototypeOf(C, stream.Transform);
  C.prototype._transform = function (chunk, encoding, callback) {
    if (chunk._zlib) { chunk._zlib(callback); return; }
    this.bytesWritten += chunk.length; step(this, chunk, this._z.c.flush, callback);
  };
  C.prototype._flush = function (callback) { step(this, EMPTY, pack ? 4 : this._z.c.finish, callback); };
  C.prototype._destroy = function (err, callback) { this._z.h = null; callback(err); };
  // What is to happen after the bytes written so far stands in the same queue as they do.
  function queue(self, work, callback) {
    if (self.destroyed || self.writableEnded) { if (typeof callback === 'function') nextTick(callback); return; }
    var mark = Buffer.alloc(0); Object.defineProperty(mark, '_zlib', { value: work }); self.write(mark, typeof callback === 'function' ? function (e) { callback(e || undefined); } : undefined);
  }
  C.prototype.flush = function (kind, callback) { var self = this; if (typeof kind === 'function' || (kind === undefined && !callback)) { callback = kind; kind = 3; } queue(this, function (next) { step(self, EMPTY, pack ? kind : 2, next); }, callback); };
  C.prototype.params = function (level, strategy, callback) {
    var self = this, c = settings({ level: level, strategy: strategy });
    queue(this, function (next) {
      if (!pack) { next(); return; }
      step(self, EMPTY, 2, function (e) {
        if (e) { next(e); return; }
        try { var out = taken(host.z_params(self._z.h, c.level, c.strategy)); if (out.length) self.push(out); } catch (x) { next(x); return; }
        self._z.c.level = c.level; self._z.c.strategy = c.strategy; next();
      });
    }, callback);
  };
  C.prototype.reset = function () { open(this); };
  C.prototype.close = function (callback) { if (typeof callback === 'function') stream.finished(this, callback); this.destroy(); };
  Object.defineProperty(C, 'name', { value: name });
  var create = function (options) { return new C(options); };
  Object.defineProperty(create, 'name', { value: 'create' + name });
  zlib[name] = C; zlib['create' + name] = create;
});
// ---- Brotli
function brInput(buffer) {
  if (typeof buffer === 'string') return Buffer.from(buffer);
  if (ArrayBuffer.isView(buffer)) return new Uint8Array(buffer.buffer, buffer.byteOffset, buffer.byteLength);
  if (buffer instanceof ArrayBuffer) return new Uint8Array(buffer);
  throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "buffer" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.' + (buffer === undefined ? ' Received undefined' : ''));
}
function brOpen(pack, options, size) {
  var o = options === undefined || options === null ? {} : options, list = [];
  if (typeof o !== 'object') throw invalidType('options', 'of type object', o);
  range(o, 'chunkSize', 64, Infinity, 16384);
  if (o.params !== undefined && o.params !== null) Object.keys(o.params).forEach(function (k) {
    var key = Number(k), v = o.params[k];
    if (!(key >= 0 && key <= (pack ? 9 : 1))) throw coded(RangeError, 'ERR_BROTLI_INVALID_PARAM', k + ' is not a valid Brotli parameter');
    if (typeof v !== 'number' && typeof v !== 'boolean') throw invalidType('options.params[key]', 'of type number', v);
    list.push(k, String(Number(v)));
  });
  if (pack && size !== undefined && !(o.params && 5 in o.params)) list.push('5', String(size));       // the size is known: BROTLI_PARAM_SIZE_HINT
  var h = host.br_new(pack ? 1 : 0, list);
  if (Array.isArray(h) || typeof h === 'string') throw coded(Error, 'ERR_ZLIB_INITIALIZATION_FAILED', 'Initialization failed');
  return { h: h, most: range(o, 'maxOutputLength', 1, 0x7fffffff, 0x7fffffff) };
}
function brStep(s, pack, bytes, op) {
  var r = host.br_step(s.h, bytes, op, s.most);
  if (typeof r !== 'number') {
    if (r[1] === 'TOOBIG') throw coded(RangeError, 'ERR_BUFFER_TOO_LARGE', 'Cannot create a Buffer larger than ' + s.most + ' bytes');
    throw coded(Error, pack ? 'ERR_BROTLI_COMPRESSION_FAILED' : 'ERR_BROTLI_DECOMPRESSION_FAILED', pack ? 'Brotli compression failed' : r[1] === 'incomplete' ? 'Brotli decompression incomplete' : 'Brotli decompression failed: ' + r[1]);
  }
  var out = Buffer.allocUnsafe(r); host.take(out);
  return out;
}
[['brotliCompress', 'BrotliCompress', true], ['brotliDecompress', 'BrotliDecompress', false]].forEach(function (d) {
  var pack = d[2];
  function run(buffer, options) { var data = brInput(buffer), s = brOpen(pack, options, data.length), out = pack && !data.length ? Buffer.from([6]) : brStep(s, pack, data, 2); return options && options.info ? { buffer: out, engine: {} } : out; }
  var sync = function (buffer, options) { return run(buffer, options); };
  var later = function (buffer, options, callback) {
    if (typeof options === 'function') { callback = options; options = undefined; }
    if (typeof callback !== 'function') throw new Error('Callback required');
    var data = Buffer.from(brInput(buffer)), result;
    try { result = run(data, options); } catch (e) { if (e.code === 'ERR_INVALID_ARG_TYPE' || e.code === 'ERR_OUT_OF_RANGE') throw e; nextTick(callback, e); return; }
    nextTick(callback, null, result);
  };
  var C = function (options) {
    if (!(this instanceof C)) return new C(options);
    var s = brOpen(pack, options);
    stream.Transform.call(this, options);
    Object.defineProperty(this, '_br', { value: s }); this.bytesWritten = 0;
  };
  Object.setPrototypeOf(C.prototype, stream.Transform.prototype); Object.setPrototypeOf(C, stream.Transform);
  function step(self, bytes, op, callback) { try { var out = brStep(self._br, pack, bytes, op); if (out.length) self.push(out); } catch (e) { callback(e); return; } callback(); }
  C.prototype._transform = function (chunk, encoding, callback) { if (chunk._zlib) { chunk._zlib(callback); return; } this.bytesWritten += chunk.length; step(this, chunk, 0, callback); };
  C.prototype._flush = function (callback) { step(this, EMPTY, 2, callback); };
  C.prototype._destroy = function (err, callback) { this._br.h = null; callback(err); };
  C.prototype.flush = function (kind, callback) {
    var self = this;
    if (typeof kind === 'function') callback = kind;
    if (this.destroyed || this.writableEnded) { if (typeof callback === 'function') nextTick(callback); return; }
    var mark = Buffer.alloc(0); Object.defineProperty(mark, '_zlib', { value: function (next) { step(self, EMPTY, pack ? 1 : 0, next); } });
    this.write(mark, typeof callback === 'function' ? function (e) { callback(e || undefined); } : undefined);
  };
  C.prototype.close = function (callback) { if (typeof callback === 'function') stream.finished(this, callback); this.destroy(); };
  C.prototype.reset = function () { throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The reset() method is not implemented'); };
  var create = function (options) { return new C(options); };
  [[sync, d[0] + 'Sync'], [later, d[0]], [C, d[1]], [create, 'create' + d[1]]].forEach(function (p) { Object.defineProperty(p[0], 'name', { value: p[1] }); zlib[p[1]] = p[0]; });
});
// util.promisify takes these, as the original has them; the promise is that of the call with a callback.
var custom = internal.require('util').promisify.custom;
['deflate', 'inflate', 'gzip', 'gunzip', 'deflateRaw', 'inflateRaw', 'unzip', 'brotliCompress', 'brotliDecompress'].forEach(function (name) {
  var run = zlib[name];
  Object.defineProperty(run, custom, { configurable: true, value: function (buffer, options) {
    return new Promise(function (resolve, reject) { run(buffer, options === undefined ? {} : options, function (e, out) { if (e) reject(e); else resolve(out); }); });
  } });
});
Object.keys(constants).forEach(function (k) { Object.defineProperty(zlib, k, { value: constants[k], enumerable: true, writable: false, configurable: false }); });
// `length` of each function as the original listed it (2026-12-26)
'crc32/2 deflateSync/2 inflateSync/2 deflateRawSync/2 inflateRawSync/2 gzipSync/2 gunzipSync/2 unzipSync/2 deflate/3 inflate/3 deflateRaw/3 inflateRaw/3 gzip/3 gunzip/3 unzip/3 createDeflate/1 createInflate/1 createDeflateRaw/1 createInflateRaw/1 createGzip/1 createGunzip/1 createUnzip/1 Deflate/1 Inflate/1 DeflateRaw/1 InflateRaw/1 Gzip/1 Gunzip/1 Unzip/1 brotliCompressSync/2 brotliDecompressSync/2 brotliCompress/3 brotliDecompress/3 createBrotliCompress/1 createBrotliDecompress/1 BrotliCompress/1 BrotliDecompress/1'.split(' ').forEach(function (item) { var p = item.split('/'), f = zlib[p[0]]; if (typeof f === 'function' && f.length !== Number(p[1])) Object.defineProperty(f, 'length', { value: Number(p[1]), configurable: true }); });
