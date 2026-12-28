// require('crypto'): Node's crypto on the OpenSSL the engine links (host.more of ffi_jsmore.c). XtouchPR's own code. Checked against Node 20 on the PC (tests/compat/jsmore_node.lua);
// not verified against the original. Diffie-Hellman groups, primes, X509Certificate: crypto_more.js. Not here: Certificate (SPKAC), engines; Hash, Hmac, Cipheriv and Decipheriv are also Transform streams, Sign and Verify Writable streams (the stream part is set up at its first use).
var host = internal.host.more, Buffer = internal.require('buffer').Buffer, coded = internal.coded, invalidType = internal.invalidType, outOfRange = internal.outOfRange;
var nextTick = internal.process.nextTick, kHandle = Symbol('kHandle'), kState = Symbol('kState'), stream = internal.require('stream');
var crypto = exports;

function need() { if (!host.crypto) throw coded(Error, 'ERR_FEATURE_UNAVAILABLE_ON_PLATFORM', 'crypto is unavailable: the OpenSSL library is not in this build'); }
var osslLibs = { 2: 'SYS', 3: 'BN', 4: 'RSA', 5: 'DH', 6: 'EVP', 7: 'BUF', 8: 'OBJ', 9: 'PEM', 10: 'DSA', 11: 'X509', 13: 'ASN1', 14: 'CONF', 15: 'CRYPTO', 16: 'EC', 32: 'BIO', 33: 'PKCS7', 34: 'X509V3', 35: 'PKCS12', 36: 'RAND',
  37: 'DSO', 38: 'ENGINE', 39: 'OCSP', 40: 'UI', 41: 'COMP', 42: 'ECDSA', 43: 'ECDH', 44: 'OSSL_STORE', 45: 'FIPS', 46: 'CMS', 47: 'TS', 48: 'HMAC', 50: 'CT', 51: 'ASYNC', 52: 'KDF', 53: 'SM2', 128: 'USER' };
function osslError(text, Base) {
  var e = new (Base || Error)(text), m = /^error:([0-9A-Fa-f]+):[^:]*:([^:]*):([^:]*)$/.exec(text);
  if (m && m[3]) {                                                       // Node's code: ERR_OSSL_[library_]REASON; OpenSSL 3 writes no function name and packs the library number differently
    var n = parseInt(m[1], 16), lib = osslLibs[m[2] === '' ? (n >>> 23) & 0xff : (n >>> 24) & 0xff];
    e.reason = m[3]; e.code = 'ERR_OSSL_' + (lib ? lib + '_' : '') + m[3].toUpperCase().replace(/[^A-Z0-9]+/g, '_');
  }
  return e;
}
function take(r, Base) {
  if (typeof r !== 'number') throw osslError(r === 'unsupported' ? 'error:1E08010C:DECODER routines::unsupported' : String(r), Base);      // no key in the data: OpenSSL 3 words it so, Node shows it
  var b = Buffer.allocUnsafe(r);
  host.take(b);
  return b;
}
function isView(v) { return ArrayBuffer.isView(v); }
function view(v) { return v instanceof Uint8Array ? v : isView(v) ? new Uint8Array(v.buffer, v.byteOffset, v.byteLength) : new Uint8Array(v); }
function isBuf(v) { return isView(v) || v instanceof ArrayBuffer; }
// Bytes of a string (in an encoding) or of a view; name is that of the argument in the error.
function toBytes(v, encoding, name, also) {
  if (typeof v === 'string') return Buffer.from(v, encoding === 'buffer' ? 'utf8' : encoding);
  if (isView(v)) return view(v);
  if (v instanceof ArrayBuffer && also !== false) return new Uint8Array(v);
  throw invalidType(name || 'data', also || 'of type string or an instance of Buffer, TypedArray, or DataView', v);
}
function out(buf, encoding) { return encoding && encoding !== 'buffer' ? buf.toString(encoding) : buf; }
function string(v, name) { if (typeof v !== 'string') throw invalidType(name, 'of type string', v); }
function algorithmName(v) { if (typeof v !== 'string') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'algorithm must be a string'); }
function func(v, name) { if (typeof v !== 'function') throw invalidType(name || 'callback', 'of type function', v); }
function int(v, name, min, max) {
  if (typeof v !== 'number') throw invalidType(name, 'of type number', v);
  if (!Number.isInteger(v)) throw outOfRange(name, 'an integer', v);
  if (v < min || v > max) throw outOfRange(name, '>= ' + min + ' && <= ' + max, v);
}
function later(callback, run) { var r; try { r = run(); } catch (e) { nextTick(callback, e); return; } nextTick(callback, null, r); }

// ---- hashes
function Hash(algorithm, options) {
  if (!(this instanceof Hash)) return new Hash(algorithm, options);
  this._options = options;
  need();
  var h;
  if (algorithm && algorithm[kHandle]) h = algorithm[kHandle];
  else { algorithmName(algorithm); h = host.hash_new(algorithm); if (typeof h === 'string') throw new Error('Digest method not supported'); }
  this[kHandle] = h;
  this[kState] = { done: false, xof: /^shake/i.test(String(algorithm.name || algorithm)), name: algorithm.name || algorithm, length: options && options.outputLength };
}
Hash.prototype.update = function update(data, encoding) {
  if (this[kState].done) throw coded(Error, 'ERR_CRYPTO_HASH_FINALIZED', 'Digest already called');
  var r = host.update(this[kHandle], toBytes(data === undefined ? '' : data, encoding, 'data', false));      // without data nothing is added (asked 2026-12-28)
  if (typeof r === 'string') throw osslError(r);
  return this;
};
Hash.prototype.digest = function digest(encoding) {
  var s = this[kState];
  if (s.done) throw coded(Error, 'ERR_CRYPTO_HASH_FINALIZED', 'Digest already called');
  s.done = true;
  return out(take(host.hash_final(this[kHandle], s.xof ? (s.length === undefined ? host.md_size(s.name) : s.length) : -1)), encoding);
};
Hash.prototype.copy = function copy(options) {
  var s = this[kState];
  if (s.done) throw coded(Error, 'ERR_CRYPTO_HASH_FINALIZED', 'Digest already called');
  var h = host.hash_copy(this[kHandle]);
  if (typeof h === 'string') throw osslError(h);
  var o = {}; o[kHandle] = h; o.name = s.name;
  return new Hash(o, options || { outputLength: s.length });
};
function digestName(name) { if (host.md_size(String(name)) < 0) throw coded(TypeError, 'ERR_CRYPTO_INVALID_DIGEST', 'Invalid digest: ' + name); return String(name); }
function Hmac(hmac, key, options) {
  if (!(this instanceof Hmac)) return new Hmac(hmac, key, options);
  this._options = options;
  need();
  string(hmac, 'hmac');
  var encoding = options && options.encoding;
  if (key === undefined || key === null) throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'key must be provided');
  key = secretBytes(key, encoding, 'key');
  var h = host.hmac_new(digestName(hmac), key);
  if (typeof h === 'string') throw osslError(h);
  this[kHandle] = h; this[kState] = { done: false };
}
Hmac.prototype.update = function update(data, encoding) {
  if (this[kState].done) throw coded(Error, 'ERR_CRYPTO_HASH_FINALIZED', 'Digest already called');
  var r = host.update(this[kHandle], toBytes(data === undefined ? '' : data, encoding, 'data', false));      // without data nothing is added (asked 2026-12-28)
  if (typeof r === 'string') throw osslError(r);
  return this;
};
Hmac.prototype.digest = function digest(encoding) {
  var s = this[kState];
  if (s.done) return out(Buffer.alloc(0), encoding);                    // Node: a second digest() is empty
  s.done = true;
  return out(take(host.hmac_final(this[kHandle])), encoding);
};
function hmacOnce(name, key, data) { var h = host.hmac_new(name, key); if (typeof h === 'string') throw osslError(h); host.update(h, data); return take(host.hmac_final(h)); }
function hashOnce(name, data) { var h = host.hash_new(name); if (typeof h === 'string') throw new Error('Digest method not supported'); host.update(h, data); return take(host.hash_final(h, -1)); }
crypto.createHash = function createHash(algorithm, options) { return new Hash(algorithm, options); };
crypto.createHmac = function createHmac(hmac, key, options) { return new Hmac(hmac, key, options); };
crypto.Hash = Hash; crypto.Hmac = Hmac;
var hashNames = ['RSA-MD5', 'RSA-RIPEMD160', 'RSA-SHA1', 'RSA-SHA1-2', 'RSA-SHA224', 'RSA-SHA256', 'RSA-SHA3-224', 'RSA-SHA3-256', 'RSA-SHA3-384', 'RSA-SHA3-512', 'RSA-SHA384', 'RSA-SHA512', 'RSA-SHA512/224', 'RSA-SHA512/256',
  'RSA-SM3', 'blake2b512', 'blake2s256', 'id-rsassa-pkcs1-v1_5-with-sha3-224', 'id-rsassa-pkcs1-v1_5-with-sha3-256', 'id-rsassa-pkcs1-v1_5-with-sha3-384', 'id-rsassa-pkcs1-v1_5-with-sha3-512', 'md4', 'md5', 'md5-sha1',
  'md5WithRSAEncryption', 'ripemd', 'ripemd160', 'ripemd160WithRSA', 'rmd160', 'sha1', 'sha1WithRSAEncryption', 'sha224', 'sha224WithRSAEncryption', 'sha256', 'sha256WithRSAEncryption', 'sha3-224', 'sha3-256', 'sha3-384',
  'sha3-512', 'sha384', 'sha384WithRSAEncryption', 'sha512', 'sha512-224', 'sha512-224WithRSAEncryption', 'sha512-256', 'sha512-256WithRSAEncryption', 'sha512WithRSAEncryption', 'shake128', 'shake256', 'sm3',
  'sm3WithRSAEncryption', 'ssl3-md5', 'ssl3-sha1', 'whirlpool'];
crypto.getHashes = function getHashes() { need(); return hashNames.filter(function (n) { return host.md_size(n) >= 0; }); };

// ---- random
var kMaxLength = 0x7fffffff;
crypto.randomBytes = function randomBytes(size, callback) {
  if (typeof size !== 'number') throw invalidType('size', 'of type number', size);
  if (!(size >= 0 && size <= kMaxLength)) throw outOfRange('size', '>= 0 && <= ' + kMaxLength, size);
  if (callback !== undefined) func(callback);
  var b = Buffer.alloc(Math.floor(size)), r = host.random(b);
  if (typeof r === 'string') { var e = new Error(r); if (callback) { nextTick(callback, e); return; } throw e; }
  if (callback) { nextTick(callback, null, b); return; }
  return b;
};
function fillRange(buf, offset, size) {
  if (!isBuf(buf)) throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'buffer must be a TypedArray or ArrayBuffer');
  var bytes = view(buf), elem = buf.BYTES_PER_ELEMENT || 1;
  if (offset === undefined) offset = 0; else { int(offset, 'offset', 0, bytes.length / elem); offset *= elem; }
  if (size === undefined) size = bytes.length - offset; else { int(size, 'size', 0, kMaxLength); size *= elem; }
  if (size + offset > bytes.length) throw outOfRange('size + offset', '<= ' + bytes.length, size + offset);
  return bytes.subarray(offset, offset + size);
}
crypto.randomFillSync = function randomFillSync(buf, offset, size) { var part = fillRange(buf, offset, size); if (part.length) host.random(part); return buf; };
crypto.randomFill = function randomFill(buf, offset, size, callback) {
  if (typeof offset === 'function') { callback = offset; offset = undefined; size = undefined; } else if (typeof size === 'function') { callback = size; size = undefined; }
  func(callback);
  var part = fillRange(buf, offset, size);
  if (part.length) host.random(part);
  nextTick(callback, null, buf);
};
crypto.randomInt = function randomInt(min, max, callback) {
  if (max === undefined || typeof max === 'function') { callback = max; max = min; min = 0; }
  if (callback !== undefined) func(callback);
  if (!Number.isSafeInteger(min) || !Number.isSafeInteger(max)) throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'min and max must be safe integers');
  if (max <= min) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'min must be less than max');
  var range = max - min, limit = 0xffffffffffff;
  if (!(range <= limit)) throw outOfRange('max - min', '<= ' + limit, range);
  var b = new Uint8Array(6), top = limit + 1 - (limit + 1) % range, x;
  do { host.random(b); x = b[0] * 0x10000000000 + b[1] * 0x100000000 + b[2] * 0x1000000 + b[3] * 0x10000 + b[4] * 0x100 + b[5]; } while (x >= top);
  var n = min + x % range;
  if (callback) { nextTick(callback, null, n); return; }
  return n;
};
crypto.randomUUID = function randomUUID(options) {
  if (options !== undefined && (options === null || typeof options !== 'object')) throw invalidType('options', 'of type object', options);
  var b = Buffer.alloc(16); host.random(b);
  b[6] = (b[6] & 0x0f) | 0x40; b[8] = (b[8] & 0x3f) | 0x80;
  var h = b.toString('hex');
  return h.slice(0, 8) + '-' + h.slice(8, 12) + '-' + h.slice(12, 16) + '-' + h.slice(16, 20) + '-' + h.slice(20);
};
function domError(message, name) { return new internal.global.DOMException(message, name); }
crypto.getRandomValues = function getRandomValues(array) {
  if (!isView(array)) throw new TypeError('Expected a TypedArray');
  if (array instanceof DataView || array instanceof Float32Array || array instanceof Float64Array) throw domError('The data argument must be an integer-type TypedArray', 'TypeMismatchError');
  if (array.byteLength > 65536) throw domError('The requested length exceeds 65,536 bytes', 'QuotaExceededError');
  if (array.byteLength) host.random(view(array));
  return array;
};
crypto.timingSafeEqual = function timingSafeEqual(a, b) {
  if (!isBuf(a)) throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "buf1" argument must be an instance of ArrayBuffer, Buffer, TypedArray, or DataView.');
  if (!isBuf(b)) throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "buf2" argument must be an instance of ArrayBuffer, Buffer, TypedArray, or DataView.');
  a = view(a); b = view(b);
  if (a.length !== b.length) throw coded(RangeError, 'ERR_CRYPTO_TIMING_SAFE_EQUAL_LENGTH', 'Input buffers must have the same byte length');
  var d = 0;
  for (var i = 0; i < a.length; i++) d |= a[i] ^ b[i];
  return d === 0;
};

// ---- key derivation
var bufferLike = 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView';
function pbkdf2Run(password, salt, iterations, keylen, digest) {
  need();
  string(digest, 'digest');
  password = toBytes(password, 'utf8', 'password', bufferLike); salt = toBytes(salt, 'utf8', 'salt', bufferLike);
  int(iterations, 'iterations', 1, kMaxLength); int(keylen, 'keylen', 0, kMaxLength);
  return take(host.pbkdf2(password, salt, iterations, keylen, digestName(digest)));
}
crypto.pbkdf2Sync = function pbkdf2Sync(password, salt, iterations, keylen, digest) { return pbkdf2Run(password, salt, iterations, keylen, digest); };
crypto.pbkdf2 = function pbkdf2(password, salt, iterations, keylen, digest, callback) {
  if (typeof digest === 'function') { callback = digest; digest = undefined; }
  func(callback);
  var key;
  try { key = pbkdf2Run(password, salt, iterations, keylen, digest); } catch (e) { if (e.code !== 'ERR_CRYPTO_INVALID_DIGEST') throw e; nextTick(callback, e); return; }      // an unknown digest goes to the callback (asked 2026-12-28)
  nextTick(callback, null, key);
};
function scryptRun(password, salt, keylen, options) {
  need();
  password = toBytes(password, 'utf8', 'password', bufferLike); salt = toBytes(salt, 'utf8', 'salt', bufferLike);
  int(keylen, 'keylen', 0, kMaxLength);
  var N = 16384, r = 8, p = 1, maxmem = 32 * 1024 * 1024, o = options || {};
  function pick(a, b, def) {
    if (o[a] !== undefined && o[b] !== undefined) throw coded(Error, 'ERR_CRYPTO_SCRYPT_INVALID_PARAMETER', 'Invalid scrypt parameter');
    var v = o[a] !== undefined ? o[a] : o[b];
    if (v === undefined) return def;
    int(v, o[a] !== undefined ? a : b, 0, 0xffffffff);
    return v;
  }
  N = pick('N', 'cost', N); r = pick('r', 'blockSize', r); p = pick('p', 'parallelization', p);
  if (o.maxmem !== undefined) { int(o.maxmem, 'maxmem', 0, Number.MAX_SAFE_INTEGER); maxmem = o.maxmem; }
  var bad = function () { return coded(RangeError, 'ERR_CRYPTO_INVALID_SCRYPT_PARAMS', 'Invalid scrypt params'); };
  if (N < 2 || (N & (N - 1)) !== 0 || r < 1 || p < 1) throw bad();
  var got = host.scrypt(password, salt, N, r, p, maxmem === 0 ? 0xffffffff : maxmem, keylen);
  if (typeof got === 'string') { var e = osslError(got); if (/memory limit|invalid|Invalid/i.test(got)) { var b = bad(); b.message = 'Invalid scrypt params: ' + got; throw b; } throw e; }
  return take(got);
}
crypto.scryptSync = function scryptSync(password, salt, keylen, options) { return scryptRun(password, salt, keylen, options); };
crypto.scrypt = function scrypt(password, salt, keylen, options, callback) {
  if (typeof options === 'function') { callback = options; options = undefined; }
  var key = scryptRun(password, salt, keylen, options);
  func(callback);
  nextTick(callback, null, key);
};
function hkdfBytes(digest, ikm, salt, info, keylen) {
  var size = host.md_size(digest), prk = hmacOnce(digest, salt.length ? salt : new Uint8Array(size), ikm), okm = Buffer.alloc(keylen), prev = new Uint8Array(0), at = 0;
  if (keylen > 255 * size) throw coded(RangeError, 'ERR_CRYPTO_INVALID_KEYLEN', 'Invalid key length');
  for (var i = 1; at < keylen; i++) {
    prev = hmacOnce(digest, prk, Buffer.concat([prev, info, Buffer.from([i])]));
    okm.set(prev.subarray(0, Math.min(size, keylen - at)), at); at += size;
  }
  return okm;
}
function hkdfRun(digest, ikm, salt, info, keylen) {
  need();
  string(digest, 'digest');
  ikm = secretBytes(ikm, 'utf8', 'ikm');
  salt = toBytes(salt, 'utf8', 'salt', bufferLike); info = toBytes(info, 'utf8', 'info', bufferLike);
  int(keylen, 'length', 0, kMaxLength);
  if (info.length > 1024) throw outOfRange('info', 'must not contain more than 1024 bytes', info.length);
  return hkdfBytes(digestName(digest), ikm, salt, info, keylen);      // a Buffer, not Node's ArrayBuffer (asked 2026-12-28)
}
crypto.hkdfSync = function hkdfSync(digest, ikm, salt, info, keylen) { return hkdfRun(digest, ikm, salt, info, keylen); };
crypto.hkdf = function hkdf(digest, ikm, salt, info, keylen, callback) { var key = hkdfRun(digest, ikm, salt, info, keylen); func(callback); nextTick(callback, null, key); };

// ---- ciphers
var modeNames = { 1: 'ecb', 2: 'cbc', 3: 'cfb', 4: 'ofb', 5: 'ctr', 6: 'gcm', 7: 'ccm', 0x10001: 'xts', 0x10002: 'wrap', 0x10003: 'ocb', 0: 'stream' };
function cipherInfo(name) { var i = typeof name === 'string' ? host.cipher_info(name) : undefined; if (!i) throw coded(Error, 'ERR_CRYPTO_UNKNOWN_CIPHER', 'Unknown cipher'); return i; }
function CipherBase(self, encrypt, cipher, key, iv, options) {
  need();
  algorithmName(cipher);
  if (key === undefined || key === null) throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'key must be provided');
  key = secretBytes(key, 'utf8', 'key');
  if (iv !== null) iv = toBytes(iv, 'utf8', 'iv', bufferLike);
  var info = cipherInfo(cipher), mode = info[3], aead = (info[4] & 0x200000) !== 0, tagLength = options && options.authTagLength, n = iv === null ? 0 : iv.length;
  var badIv = function () { return coded(TypeError, 'ERR_CRYPTO_INVALID_IV', 'Invalid initialization vector'); };
  if (iv === null ? info[1] !== 0 : aead ? (n < 1 || (mode === 0 && n > 12) || (mode === 7 && (n < 7 || n > 13)) || (mode === 0x10003 && n > 15)) : n !== info[1]) throw badIv();
  if (key.length !== info[0] && !(info[4] & 0x8)) throw coded(RangeError, 'ERR_CRYPTO_INVALID_KEYLEN', 'Invalid key length');
  if (tagLength !== undefined) { if (typeof tagLength !== 'number' || tagLength < 0 || tagLength > 16 || (tagLength | 0) !== tagLength) throw coded(TypeError, 'ERR_CRYPTO_INVALID_AUTH_TAG', 'Invalid authentication tag length: ' + tagLength); }
  else if (mode === 7 || mode === 0x10003) throw coded(TypeError, 'ERR_CRYPTO_INVALID_AUTH_TAG', 'authTagLength required for ' + cipher);
  var h = host.cipher_new(cipher, encrypt, key, iv === null ? new Uint8Array(0) : iv, tagLength === undefined ? -1 : tagLength);
  if (typeof h === 'string') throw osslError(h);
  self[kHandle] = h;
  self[kState] = { encrypt: encrypt, aead: aead, mode: mode, done: false, tagLength: tagLength === undefined ? 16 : tagLength, tag: null, sized: false, failed: false, ccmDone: false };
}
function Cipheriv(cipher, key, iv, options) { if (!(this instanceof Cipheriv)) return new Cipheriv(cipher, key, iv, options); this._options = options; CipherBase(this, true, cipher, key, iv, options); }
function Decipheriv(cipher, key, iv, options) { if (!(this instanceof Decipheriv)) return new Decipheriv(cipher, key, iv, options); this._options = options; CipherBase(this, false, cipher, key, iv, options); }
function invalidState(what) { return coded(Error, 'ERR_CRYPTO_INVALID_STATE', 'Invalid state for operation ' + what); }
function cipherUpdate(data, inputEncoding, outputEncoding) {
  var s = this[kState];
  if (s.done) throw new Error('Trying to add data in unsupported state');
  data = toBytes(data, inputEncoding, 'data', false);
  if (s.mode === 7) {                                                    // CCM: one message, its length first; decryption checks the tag here
    if (!s.encrypt && !s.tag) throw invalidState('update');
    if (!s.sized) { host.cipher_ctl(this[kHandle], 5, data.length); s.sized = true; }
    var r = host.cipher_update(this[kHandle], data);
    if (typeof r === 'string') { if (!s.encrypt) { s.failed = true; return out(Buffer.alloc(0), outputEncoding); } throw osslError(r); }
    s.ccmDone = true;
    return out(take(r), outputEncoding);
  }
  return out(take(host.cipher_update(this[kHandle], data)), outputEncoding);
}
function cipherFinal(outputEncoding) {
  var s = this[kState], r;
  if (s.done) throw coded(Error, 'ERR_CRYPTO_INVALID_STATE', 'Invalid state');
  s.done = true;
  if (s.mode === 7 && !s.encrypt) {
    if (s.failed || !s.tag) throw new Error('Decryption failed');
    return out(Buffer.alloc(0), outputEncoding);
  }
  r = host.cipher_final(this[kHandle]);
  if (typeof r === 'string') { if (s.aead && !s.encrypt) throw new Error('Decryption failed'); throw osslError(r); }
  var last = take(r);
  if (s.aead && s.encrypt) s.tag = take(host.cipher_ctl(this[kHandle], 3, s.tagLength));
  return out(last, outputEncoding);
}
function setAutoPadding(on) { if (this[kState].done) throw invalidState('setAutoPadding'); host.cipher_ctl(this[kHandle], 1, on === false ? 0 : 1); return this; }
function setAAD(buffer, options) {
  var s = this[kState];
  if (!s.aead || s.done) throw invalidState('setAAD');
  buffer = toBytes(buffer, options && options.encoding, 'buffer', 'of type string or an instance of Buffer, TypedArray, or DataView');
  if (s.mode === 7) {
    var length = options && options.plaintextLength;
    if (typeof length !== 'number') throw coded(Error, 'ERR_MISSING_ARGS', 'options.plaintextLength required for CCM mode with AAD');
    if (!s.encrypt && !s.tag) throw invalidState('setAAD');
    host.cipher_ctl(this[kHandle], 5, length); s.sized = true;
  }
  var r = host.cipher_ctl(this[kHandle], 4, buffer);
  if (typeof r === 'string') throw invalidState('setAAD');
  return this;
}
Cipheriv.prototype.update = cipherUpdate; Cipheriv.prototype.final = cipherFinal; Cipheriv.prototype.setAutoPadding = setAutoPadding; Cipheriv.prototype.setAAD = setAAD;
Cipheriv.prototype.getAuthTag = function getAuthTag() { var s = this[kState]; if (!s.aead || !s.tag) throw invalidState('getAuthTag'); return s.tag; };
Decipheriv.prototype.update = cipherUpdate; Decipheriv.prototype.final = cipherFinal; Decipheriv.prototype.setAutoPadding = setAutoPadding; Decipheriv.prototype.setAAD = setAAD;
Decipheriv.prototype.setAuthTag = function setAuthTag(buffer, encoding) {
  var s = this[kState];
  buffer = toBytes(buffer, encoding, 'buffer', 'of type string or an instance of Buffer, TypedArray, or DataView');
  if (!s.aead || s.done || s.tag) throw invalidState('setAuthTag');
  if (s.mode === 6 && [4, 8, 12, 13, 14, 15, 16].indexOf(buffer.length) < 0) throw coded(TypeError, 'ERR_CRYPTO_INVALID_AUTH_TAG', 'Invalid authentication tag length: ' + buffer.length);
  if ((s.mode === 7 || s.mode === 0x10003 || s.mode === 0) && buffer.length !== s.tagLength) throw coded(TypeError, 'ERR_CRYPTO_INVALID_AUTH_TAG', 'Invalid authentication tag length: ' + buffer.length);
  var r = host.cipher_ctl(this[kHandle], 2, buffer);
  if (typeof r === 'string') throw invalidState('setAuthTag');
  s.tag = buffer;
  return this;
};
Cipheriv.prototype.setAuthTag = function setAuthTag() { throw new Error('setAuthTag is only valid for decryption'); };        // there too in the original
crypto.createCipheriv = function createCipheriv(cipher, key, iv, options) { return new Cipheriv(cipher, key, iv, options); };
crypto.createDecipheriv = function createDecipheriv(cipher, key, iv, options) { return new Decipheriv(cipher, key, iv, options); };
crypto.Cipheriv = Cipheriv; crypto.Decipheriv = Decipheriv; crypto.Cipher = Cipheriv; crypto.Decipher = Decipheriv;          // the original lists Cipher and Decipher
var cipherNames = (function () {
  var list = ['chacha20', 'chacha20-poly1305', 'rc4', 'rc4-40', 'des-cbc', 'des-ecb', 'des-cfb', 'des-ofb', 'des-ede', 'des-ede-cbc', 'des-ede3', 'des-ede3-cbc', 'des-ede3-cfb', 'des-ede3-ofb', 'des3', 'bf-cbc', 'bf-ecb', 'bf-cfb', 'bf-ofb',
    'cast5-cbc', 'cast5-ecb', 'rc2-cbc', 'rc2-ecb', 'idea-cbc', 'idea-ecb', 'seed-cbc', 'seed-ecb', 'sm4-cbc', 'sm4-ecb', 'sm4-ctr', 'sm4-cfb', 'sm4-ofb', 'aes128', 'aes192', 'aes256', 'aes128-wrap', 'aes192-wrap', 'aes256-wrap',
    'id-aes128-wrap', 'id-aes192-wrap', 'id-aes256-wrap', 'id-aes128-GCM', 'id-aes192-GCM', 'id-aes256-GCM', 'id-aes128-CCM', 'id-aes192-CCM', 'id-aes256-CCM', 'aes-128-xts', 'aes-256-xts'];
  [128, 192, 256].forEach(function (b) {
    ['cbc', 'ecb', 'ctr', 'cfb', 'cfb1', 'cfb8', 'ofb', 'gcm', 'ccm', 'ocb'].forEach(function (m) { list.push('aes-' + b + '-' + m); });
    ['cbc', 'ecb', 'ctr', 'cfb', 'cfb1', 'cfb8', 'ofb'].forEach(function (m) { list.push('camellia-' + b + '-' + m); list.push('aria-' + b + '-' + m); });
    list.push('aria-' + b + '-gcm', 'aria-' + b + '-ccm', 'camellia' + b);
  });
  return list.sort();
})();
crypto.getCiphers = function getCiphers() { need(); return cipherNames.filter(function (n) { return host.cipher_info(n) !== undefined; }); };
crypto.getCipherInfo = function getCipherInfo(nameOrNid, options) {
  need();
  if (typeof nameOrNid !== 'string' && typeof nameOrNid !== 'number') throw invalidType('nameOrNid', 'one of type string or number', nameOrNid);
  if (typeof nameOrNid === 'number') { var all = crypto.getCiphers(); for (var k = 0; k < all.length; k++) if (host.cipher_info(all[k])[5] === nameOrNid) { nameOrNid = all[k]; break; } }
  var i = typeof nameOrNid === 'string' ? host.cipher_info(nameOrNid) : undefined;
  if (!i) return undefined;
  var o = { mode: modeNames[i[3]] || 'stream', name: String(i[6] || nameOrNid).toLowerCase(), nid: i[5] };
  if (i[3] !== 0) o.blockSize = i[2];
  if (i[1]) o.ivLength = i[1];
  o.keyLength = i[0];
  if (options && options.keyLength !== undefined && options.keyLength !== i[0] && !(i[4] & 0x8)) return undefined;
  if (options && options.ivLength !== undefined) { if (i[4] & 0x200000) o.ivLength = options.ivLength; else if (options.ivLength !== i[1]) return undefined; }
  return o;
};
crypto.getCurves = function getCurves() { return ['prime256v1', 'secp224r1', 'secp256k1', 'secp384r1', 'secp521r1']; };

// ---- DER, as far as keys need it
function derLength(n) { return n < 128 ? [n] : n < 256 ? [0x81, n] : n < 65536 ? [0x82, n >> 8, n & 255] : [0x83, n >> 16, (n >> 8) & 255, n & 255]; }
function der(tag) {
  var parts = [], n = 0;
  for (var i = 1; i < arguments.length; i++) { var p = arguments[i] instanceof Uint8Array ? arguments[i] : Buffer.from(arguments[i]); parts.push(p); n += p.length; }
  return Buffer.concat([Buffer.from([tag].concat(derLength(n)))].concat(parts));
}
function derInt(bytes) { var i = 0; while (i < bytes.length - 1 && bytes[i] === 0) i++; bytes = bytes.subarray(i); return der(2, bytes.length && bytes[0] & 0x80 ? [0] : [], bytes); }
function derRead(buf, at) {                                             // one element: { tag, from, to } of its content
  var tag = buf[at], n = buf[at + 1], from = at + 2;
  if (n & 0x80) { var k = n & 0x7f; n = 0; for (var i = 0; i < k; i++) n = n * 256 + buf[from + i]; from += k; }
  if (tag === undefined || from + n > buf.length) throw coded(Error, 'ERR_CRYPTO_OPERATION_FAILED', 'malformed key');
  return { tag: tag, from: from, to: from + n };
}
function derItems(buf, e) { var out = [], at = e.from; while (at < e.to) { var c = derRead(buf, at); out.push(c); at = c.to; } return out; }
function derBytes(buf, e) { var b = buf.subarray(e.from, e.to); if (e.tag === 2) { var i = 0; while (i < b.length - 1 && b[i] === 0) i++; b = b.subarray(i); } return b; }
var oidEc = [0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01];
var curves = { 'P-256': { oid: [0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07], size: 32, name: 'prime256v1' }, 'P-384': { oid: [0x06, 0x05, 0x2b, 0x81, 0x04, 0x00, 0x22], size: 48, name: 'secp384r1' },
  'P-521': { oid: [0x06, 0x05, 0x2b, 0x81, 0x04, 0x00, 0x23], size: 66, name: 'secp521r1' }, 'secp256k1': { oid: [0x06, 0x05, 0x2b, 0x81, 0x04, 0x00, 0x0a], size: 32, name: 'secp256k1' } };
function curveOf(name) { for (var k in curves) if (k === name || curves[k].name === name) return Object.assign({ jwk: k }, curves[k]); return null; }
function ecSpki(curve, point) { return der(0x30, der(0x30, oidEc, curve.oid), der(3, [0], point)); }
function ecSec1(curve, d, point) { return der(0x30, [2, 1, 1], der(4, d), der(0xa0, curve.oid), point ? der(0xa1, der(3, [0], point)) : []); }
function pad(bytes, n) { if (bytes.length >= n) return bytes.subarray(bytes.length - n); var b = Buffer.alloc(n); b.set(bytes, n - bytes.length); return b; }
function sigToP1363(sig, n) { var seq = derItems(sig, derRead(sig, 0)); return Buffer.concat([pad(derBytes(sig, seq[0]), n), pad(derBytes(sig, seq[1]), n)]); }
function sigToDer(sig, n) { return der(0x30, derInt(sig.subarray(0, n)), derInt(sig.subarray(n, 2 * n))); }

// ---- keys. A handle is { type: 'secret', data } or { type: 'public' | 'private', der, info: [asymmetricKeyType, bits, curve] }.
function asymmetric(type, bytes) {
  var info = host.pk_info(bytes, type === 'private');
  if (typeof info === 'string') throw osslError(info);
  return { type: type, der: bytes, info: info };
}
function publicOf(h) { return h.type === 'public' ? h : asymmetric('public', take(host.pk_parse(h.der, false, false, null, undefined))); }
function b64u(bytes) { return Buffer.from(bytes.buffer, bytes.byteOffset, bytes.length).toString('base64url'); }
function unb64u(text, name) { if (typeof text !== 'string') throw invalidType('key.' + name, 'of type string', text); return Buffer.from(text, 'base64url'); }
function fromJwk(jwk, wantPrivate) {
  if (jwk === null || typeof jwk !== 'object') throw invalidType('key.key', 'of type object', jwk);
  var bytes, priv;
  if (jwk.kty === 'RSA') {
    priv = wantPrivate || (jwk.d !== undefined && wantPrivate !== false);
    if (wantPrivate && jwk.d === undefined) throw coded(Error, 'ERR_CRYPTO_INVALID_JWK', 'Invalid JWK data');
    if (priv && jwk.d !== undefined) bytes = der(0x30, [2, 1, 0], derInt(unb64u(jwk.n, 'n')), derInt(unb64u(jwk.e, 'e')), derInt(unb64u(jwk.d, 'd')), derInt(unb64u(jwk.p, 'p')), derInt(unb64u(jwk.q, 'q')), derInt(unb64u(jwk.dp, 'dp')),
      derInt(unb64u(jwk.dq, 'dq')), derInt(unb64u(jwk.qi, 'qi')));
    else { priv = false; bytes = der(0x30, derInt(unb64u(jwk.n, 'n')), derInt(unb64u(jwk.e, 'e'))); }
    return asymmetric(priv ? 'private' : 'public', take(host.pk_parse(bytes, false, priv, null, 'pkcs1')));
  }
  if (jwk.kty === 'EC') {
    var curve = curveOf(jwk.crv);
    if (!curve) throw coded(Error, 'ERR_CRYPTO_INVALID_JWK', 'Invalid JWK data');
    var point = Buffer.concat([Buffer.from([4]), pad(unb64u(jwk.x, 'x'), curve.size), pad(unb64u(jwk.y, 'y'), curve.size)]);
    if (wantPrivate && jwk.d === undefined) throw coded(Error, 'ERR_CRYPTO_INVALID_JWK', 'Invalid JWK data');
    if (wantPrivate) return asymmetric('private', take(host.pk_parse(ecSec1(curve, pad(unb64u(jwk.d, 'd'), curve.size), point), false, true, null, 'sec1')));
    return asymmetric('public', take(host.pk_parse(ecSpki(curve, point), false, false, null, 'spki')));
  }
  if (jwk.kty === 'OKP') {
    var kind = String(jwk.crv).toLowerCase();
    if (wantPrivate && jwk.d === undefined) throw coded(Error, 'ERR_CRYPTO_INVALID_JWK', 'Invalid JWK data');
    return asymmetric(wantPrivate ? 'private' : 'public', take(host.pk_raw(kind, wantPrivate, unb64u(wantPrivate ? jwk.d : jwk.x, wantPrivate ? 'd' : 'x'))));
  }
  throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'key.kty' must be one of: 'RSA', 'EC', 'OKP'. Received " + internal.require('util').inspect(jwk.kty));
}
function toJwk(h) {
  if (h.type === 'secret') return { kty: 'oct', k: b64u(h.data) };
  var kind = h.info[0], priv = h.type === 'private', raw, items;
  if (kind === 'rsa' || kind === 'rsa-pss') {
    raw = take(host.pk_export(h.der, priv, 'pkcs1', false, null, null)); items = derItems(raw, derRead(raw, 0)).map(function (e) { return b64u(derBytes(raw, e)); });
    return priv ? { kty: 'RSA', n: items[1], e: items[2], d: items[3], p: items[4], q: items[5], dp: items[6], dq: items[7], qi: items[8] } : { kty: 'RSA', n: items[0], e: items[1] };
  }
  if (kind === 'ec') {
    var curve = curveOf(h.info[2]);
    if (!curve) throw coded(Error, 'ERR_CRYPTO_JWK_UNSUPPORTED_CURVE', 'Unsupported JWK EC curve: ' + h.info[2] + '.');
    var pub = publicOf(h).der, top = derItems(pub, derRead(pub, 0)), point = pub.subarray(top[1].from + 1, top[1].to), jwk = { kty: 'EC', x: b64u(point.subarray(1, 1 + curve.size)), y: b64u(point.subarray(1 + curve.size)), crv: curve.jwk };
    if (priv) { raw = take(host.pk_export(h.der, true, 'sec1', false, null, null)); items = derItems(raw, derRead(raw, 0)); jwk.d = b64u(pad(derBytes(raw, items[1]), curve.size)); }
    return jwk;
  }
  if (/^(ed|x)(25519|448)$/.test(kind)) {
    var o = { crv: kind[0] === 'e' ? 'Ed' + kind.slice(2) : 'X' + kind.slice(1) };
    if (priv) o.d = b64u(take(host.pk_getraw(h.der, true, true)));
    o.x = b64u(take(host.pk_getraw(h.der, priv, false))); o.kty = 'OKP';
    return o;
  }
  throw coded(Error, 'ERR_CRYPTO_JWK_UNSUPPORTED_KEY_TYPE', 'Unsupported JWK Key Type.');
}
function parseKey(o, wantPrivate) {                                     // { key, format, type, passphrase, encoding }
  need();
  var format = o.format === undefined ? 'pem' : o.format;
  if (format === 'jwk') return fromJwk(o.key, wantPrivate);
  if (format !== 'pem' && format !== 'der') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.format' is invalid. Received " + internal.require('util').inspect(format));
  if (format === 'der' && ['pkcs1', 'pkcs8', 'sec1', 'spki'].indexOf(o.type) < 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.type' is invalid. Received " + internal.require('util').inspect(o.type));
  var data = toBytes(o.key, o.encoding, 'key.key', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey');
  var pass = o.passphrase === undefined || o.passphrase === null ? null : toBytes(o.passphrase, 'utf8', 'key.passphrase');
  var r = host.pk_parse(data, format === 'pem', wantPrivate, pass, o.type);
  if (r === 'PASSPHRASE') throw coded(TypeError, 'ERR_MISSING_PASSPHRASE', 'Passphrase required for encrypted key');
  return asymmetric(wantPrivate ? 'private' : 'public', take(r));
}
var keyKinds = 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey';
function handleOf(v) { return v !== null && typeof v === 'object' && v[kHandle] && v[kHandle].type ? v[kHandle] : null; }
// The key of an operation: { h, options } where options are the other fields of an object argument (padding, saltLength, ...).
function prepareKey(key, wantPrivate, name) {
  var h, options = {};
  if (handleOf(key)) h = handleOf(key);
  else if (typeof key === 'string' || isBuf(key)) h = parseKey({ key: key }, wantPrivate);
  else if (key !== null && typeof key === 'object') {
    options = key;
    if (handleOf(key.key)) h = handleOf(key.key);
    else if (key.key === undefined) throw invalidType((name || 'key') + '.key', keyKinds, key.key);
    else h = parseKey(key, wantPrivate);
  } else throw invalidType(name || 'key', keyKinds, key);
  if (h.type === 'secret') throw coded(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type secret, expected ' + (wantPrivate ? 'private.' : 'one of public, private.'));
  if (wantPrivate && h.type !== 'private') throw coded(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type public, expected private.');
  return { h: wantPrivate ? h : publicOf(h), options: options };
}
// The bytes of a symmetric key: a string, a view, a secret KeyObject or CryptoKey.
function secretBytes(key, encoding, name) {
  var h = handleOf(key);
  if (h) { if (h.type !== 'secret') throw coded(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type ' + h.type + ', expected secret.'); return h.data; }
  return toBytes(key, encoding, name, keyKinds);
}
function KeyObject(type, handle) {
  if (type !== 'secret' && type !== 'public' && type !== 'private') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'type' is invalid. Received " + internal.require('util').inspect(type));
  if (handle === null || typeof handle !== 'object' || handle.type !== type) throw invalidType('handle', 'of type object', handle);
  Object.defineProperty(this, kHandle, { value: handle });
}
Object.defineProperty(KeyObject.prototype, 'type', { get: function () { return this[kHandle].type; }, enumerable: true, configurable: true });
Object.defineProperty(KeyObject.prototype, 'symmetricKeySize', { get: function () { var h = this[kHandle]; return h.type === 'secret' ? h.data.length : undefined; }, enumerable: true, configurable: true });
Object.defineProperty(KeyObject.prototype, 'asymmetricKeyType', { get: function () { var h = this[kHandle]; return h.type === 'secret' ? undefined : h.info[0] || undefined; }, enumerable: true, configurable: true });
Object.defineProperty(KeyObject.prototype, 'asymmetricKeyDetails', { get: function () {
  var h = this[kHandle];
  if (h.type === 'secret') return undefined;
  if (h.info[0] === 'rsa' || h.info[0] === 'rsa-pss') {
    var raw = take(host.pk_export(publicOf(h).der, false, 'pkcs1', false, null, null)), items = derItems(raw, derRead(raw, 0)), e = derBytes(raw, items[1]), n = 0n;
    for (var i = 0; i < e.length; i++) n = n * 256n + BigInt(e[i]);
    return { modulusLength: h.info[1], publicExponent: n };
  }
  if (h.info[0] === 'ec') return { namedCurve: h.info[2] };
  return {};
}, enumerable: true, configurable: true });
KeyObject.prototype.equals = function equals(other) {
  if (!(other instanceof KeyObject)) throw invalidType('otherKeyObject', 'an instance of KeyObject', other);
  var a = this[kHandle], b = other[kHandle];
  if (a.type !== b.type) return false;
  var x = a.type === 'secret' ? a.data : a.der, y = b.type === 'secret' ? b.data : b.der;
  return x.length === y.length && Buffer.compare(x, y) === 0;
};
function exportKey(h, options, name) {
  name = name || 'options';
  if (h.type === 'secret') {
    if (options !== undefined && (options === null || typeof options !== 'object')) throw invalidType(name, 'of type object', options);
    var f = options && options.format !== undefined ? options.format : 'buffer';
    if (f === 'jwk') return toJwk(h);
    if (f !== 'buffer') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property '" + name + ".format' is invalid. Received " + internal.require('util').inspect(f));
    return Buffer.from(h.data);
  }
  if (options === null || typeof options !== 'object') throw invalidType(name, 'of type object', options);
  if (options.format === 'jwk') return toJwk(h);
  var priv = h.type === 'private', type = options.type, format = options.format, kind = h.info[0];
  if (format !== 'pem' && format !== 'der') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property '" + name + ".format' is invalid. Received " + internal.require('util').inspect(format));
  if ((priv ? ['pkcs1', 'pkcs8', 'sec1'] : ['pkcs1', 'spki']).indexOf(type) < 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property '" + name + ".type' is invalid. Received " + internal.require('util').inspect(type));
  if (type === 'pkcs1' && kind !== 'rsa') throw coded(Error, 'ERR_CRYPTO_INCOMPATIBLE_KEY_OPTIONS', "The selected key encoding pkcs1 can only be used for RSA keys.");
  if (type === 'sec1' && kind !== 'ec') throw coded(Error, 'ERR_CRYPTO_INCOMPATIBLE_KEY_OPTIONS', "The selected key encoding sec1 can only be used for EC keys.");
  var cipher = null, pass = null;
  if (priv && (options.cipher !== undefined || options.passphrase !== undefined)) {
    if (typeof options.cipher !== 'string') throw invalidType(name + '.cipher', 'of type string', options.cipher);
    pass = toBytes(options.passphrase, options.encoding || 'utf8', name + '.passphrase', 'of type string or an instance of Buffer, TypedArray, or DataView');
    cipher = options.cipher;
    if (format === 'der' && type !== 'pkcs8') throw coded(TypeError, 'ERR_CRYPTO_INCOMPATIBLE_KEY_OPTIONS', 'The selected key encoding ' + type + ' does not support encryption.');
    if (!host.cipher_info(cipher)) throw coded(Error, 'ERR_CRYPTO_UNKNOWN_CIPHER', 'Unknown cipher');
  }
  var bytes = take(host.pk_export(h.der, priv, type, format === 'pem', cipher, pass));
  return format === 'pem' ? bytes.toString('latin1') : bytes;
}
KeyObject.prototype.export = function (options) { return exportKey(this[kHandle], options); };
Object.defineProperty(KeyObject.prototype.export, 'name', { value: 'export' });
Object.defineProperty(KeyObject.prototype, Symbol.toStringTag, { value: 'KeyObject', configurable: true });
function keyObject(h) { return new KeyObject(h.type, h); }
KeyObject.from = function from(key) {
  var h = handleOf(key);
  if (!h || key instanceof KeyObject) throw invalidType('key', 'an instance of CryptoKey', key);
  return keyObject(h);
};
crypto.KeyObject = KeyObject;
crypto.createSecretKey = function createSecretKey(key, encoding) {
  var bytes = toBytes(key, encoding, 'key', encoding === undefined && typeof key !== 'string' ? 'an instance of ArrayBuffer, Buffer, TypedArray, or DataView' : bufferLike);
  return keyObject({ type: 'secret', data: Buffer.from(bytes) });
};
function inputKey(key, wantPrivate) {
  if (typeof key === 'string' || isBuf(key)) return parseKey({ key: key }, wantPrivate);
  if (key !== null && typeof key === 'object' && !handleOf(key)) {
    if (!wantPrivate && handleOf(key.key)) { var kh = handleOf(key.key); if (kh.type !== 'private') throw coded(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type ' + kh.type + ', expected private.'); return publicOf(kh); }
    if (key.key === undefined || (typeof key.key !== 'string' && !isBuf(key.key) && key.format !== 'jwk')) throw invalidType('key.key', wantPrivate ? 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView' : keyKinds, key.key);
    return parseKey(key, wantPrivate);
  }
  if (!wantPrivate && handleOf(key)) { var h = handleOf(key); if (h.type !== 'private') throw coded(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type ' + h.type + ', expected private.'); return publicOf(h); }
  throw invalidType('key', wantPrivate ? 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView' : keyKinds, key);
}
crypto.createPrivateKey = function createPrivateKey(key) { return keyObject(inputKey(key, true)); };
crypto.createPublicKey = function createPublicKey(key) { return keyObject(inputKey(key, false)); };

// ---- signatures
var paddings = { RSA_PKCS1_PADDING: 1, RSA_NO_PADDING: 3, RSA_PKCS1_OAEP_PADDING: 4, RSA_PKCS1_PSS_PADDING: 6 };
function signOptions(h, options) {
  var padding = options.padding, salt = options.saltLength;
  if (padding !== undefined && typeof padding !== 'number') throw invalidType('key.padding', 'of type number', padding);
  if (salt !== undefined && typeof salt !== 'number') throw invalidType('key.saltLength', 'of type number', salt);
  var enc = options.dsaEncoding === undefined ? 'der' : options.dsaEncoding;
  if (enc !== 'der' && enc !== 'ieee-p1363') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.dsaEncoding' is invalid. Received " + internal.require('util').inspect(enc));
  return { padding: padding === undefined ? (h.info[0] === 'rsa-pss' ? 6 : 1) : padding, salt: salt === undefined ? -2 : salt, p1363: enc === 'ieee-p1363' && h.info[0] === 'ec' ? Math.ceil(h.info[1] / 8) : 0 };
}
function signRun(algorithm, data, key) {
  need();
  var k = prepareKey(key, true), o = signOptions(k.h, k.options), raw = /^(ed|x)(25519|448)$/.test(k.h.info[0]);
  var sig = take(host.pk_sign(k.h.der, algorithm === null || algorithm === undefined ? (raw ? null : 'sha256') : algorithm, data, o.padding, o.salt));
  return o.p1363 ? sigToP1363(sig, o.p1363) : sig;
}
function verifyRun(algorithm, data, key, signature) {
  need();
  var k = prepareKey(key, false), o = signOptions(k.h, k.options), raw = /^(ed|x)(25519|448)$/.test(k.h.info[0]);
  if (o.p1363) { if (signature.length !== 2 * o.p1363) return false; signature = sigToDer(signature, o.p1363); }
  var r = host.pk_verify(k.h.der, false, algorithm === null || algorithm === undefined ? (raw ? null : 'sha256') : algorithm, data, signature, o.padding, o.salt);
  if (typeof r === 'string') throw osslError(r);
  return r;
}
function signDigest(name) { if (host.md_size(name) < 0) throw coded(TypeError, 'ERR_CRYPTO_INVALID_DIGEST', 'Invalid digest'); return name; }
function Sign(algorithm, options) {
  if (!(this instanceof Sign)) return new Sign(algorithm, options);
  stream.Writable.call(this, options);
  need(); string(algorithm, 'algorithm');
  this[kState] = { name: signDigest(algorithm), parts: [] };
}
Sign.prototype.update = function update(data, encoding) { this[kState].parts.push(Buffer.from(toBytes(data, encoding, 'data', false))); return this; };
Sign.prototype.sign = function sign(privateKey, outputEncoding) {
  if (privateKey === undefined || privateKey === null) throw coded(Error, 'ERR_CRYPTO_SIGN_KEY_REQUIRED', 'No key provided to sign');
  var s = this[kState];
  return out(signRun(s.name, Buffer.concat(s.parts), privateKey), outputEncoding);
};
function Verify(algorithm, options) {
  if (!(this instanceof Verify)) return new Verify(algorithm, options);
  stream.Writable.call(this, options);
  need(); string(algorithm, 'algorithm');
  this[kState] = { name: signDigest(algorithm), parts: [] };
}
Verify.prototype.update = Sign.prototype.update;
Verify.prototype.verify = function verify(object, signature, signatureEncoding) {
  var s = this[kState];
  return verifyRun(s.name, Buffer.concat(s.parts), object, toBytes(signature, signatureEncoding, 'signature', 'of type string or an instance of Buffer, TypedArray, or DataView'));
};
crypto.createSign = function createSign(algorithm, options) { return new Sign(algorithm, options); };
crypto.createVerify = function createVerify(algorithm, options) { return new Verify(algorithm, options); };
crypto.Sign = Sign; crypto.Verify = Verify;
// ---- the same objects as streams. A hash is made often and seldom used as a stream: the stream state is made when something first asks for it (Node's LazyTransform).
function LazyTransform() {}
Object.setPrototypeOf(LazyTransform.prototype, stream.Transform.prototype); Object.setPrototypeOf(LazyTransform, stream.Transform);
['_readableState', '_writableState'].forEach(function (name) {
  Object.defineProperty(LazyTransform.prototype, name, { configurable: true, enumerable: true,
    get: function () { stream.Transform.call(this, this._options); this._writableState.decodeStrings = false; return this[name]; },
    set: function (value) { Object.defineProperty(this, name, { value: value, enumerable: true, configurable: true, writable: true }); } });
});
[Hash, Hmac].forEach(function (C) {
  Object.setPrototypeOf(C.prototype, LazyTransform.prototype); Object.setPrototypeOf(C, LazyTransform);
  C.prototype._transform = function (chunk, encoding, callback) { try { this.update(chunk, encoding); } catch (e) { callback(e); return; } callback(); };
  C.prototype._flush = function (callback) { try { this.push(this.digest()); } catch (e) { callback(e); return; } callback(); };
});
[Cipheriv, Decipheriv].forEach(function (C) {
  Object.setPrototypeOf(C.prototype, LazyTransform.prototype); Object.setPrototypeOf(C, LazyTransform);
  C.prototype._transform = function (chunk, encoding, callback) { try { this.push(this.update(chunk, encoding)); } catch (e) { callback(e); return; } callback(); };
  C.prototype._flush = function (callback) { try { this.push(this.final()); } catch (e) { callback(e); return; } callback(); };
});
[Sign, Verify].forEach(function (C) {
  Object.setPrototypeOf(C.prototype, stream.Writable.prototype); Object.setPrototypeOf(C, stream.Writable);
  C.prototype._write = function (chunk, encoding, callback) { this.update(chunk, encoding); callback(); };
});
crypto.sign = function sign(algorithm, data, key, callback) {
  if (algorithm !== null && algorithm !== undefined) { string(algorithm, 'algorithm'); digestName(algorithm); }
  if (callback !== undefined) func(callback);
  data = toBytes(data, 'utf8', 'data', false);
  if (key === undefined || key === null) throw coded(Error, 'ERR_CRYPTO_SIGN_KEY_REQUIRED', 'No key provided to sign');
  if (callback) return later(callback, function () { return signRun(algorithm, data, key); });
  return signRun(algorithm, data, key);
};
crypto.verify = function verify(algorithm, data, key, signature, callback) {
  if (algorithm !== null && algorithm !== undefined) { string(algorithm, 'algorithm'); digestName(algorithm); }
  if (callback !== undefined) func(callback);
  data = toBytes(data, 'utf8', 'data', false);
  if (!isView(signature)) throw invalidType('signature', 'an instance of Buffer, TypedArray, or DataView', signature);
  if (callback) return later(callback, function () { return verifyRun(algorithm, view(data), key, view(signature)); });
  return verifyRun(algorithm, view(data), key, view(signature));
};

// ---- RSA encryption
function rsaCrypt(op, wantPrivate, defaultPadding) {
  return function (key, buffer) {
    need();
    var k = prepareKey(key, wantPrivate), o = k.options, padding = o.padding === undefined ? defaultPadding : o.padding, label = null;
    buffer = toBytes(buffer, o.encoding, 'buffer', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView');
    if (o.oaepHash !== undefined) { string(o.oaepHash, 'key.oaepHash'); if (host.md_size(o.oaepHash) < 0) throw coded(Error, 'ERR_OSSL_EVP_INVALID_DIGEST', 'Invalid digest used'); }
    if (o.oaepLabel !== undefined) label = Buffer.from(toBytes(o.oaepLabel, o.encoding, 'key.oaepLabel', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView')).toString('hex');
    return take(host.pk_crypt(op, k.h.der, wantPrivate, buffer, padding, o.oaepHash === undefined ? null : o.oaepHash, label));
  };
}
crypto.publicEncrypt = rsaCrypt(0, false, 4); crypto.privateDecrypt = rsaCrypt(1, true, 4); crypto.privateEncrypt = rsaCrypt(2, true, 1); crypto.publicDecrypt = rsaCrypt(3, false, 1);
['publicEncrypt', 'privateDecrypt', 'privateEncrypt', 'publicDecrypt'].forEach(function (n) { Object.defineProperty(crypto[n], 'name', { value: n }); });

// ---- key generation
function generatePair(type, options) {
  need();
  string(type, 'type');
  var o = options || {}, r;
  if (options !== undefined && (options === null || typeof options !== 'object')) throw invalidType('options', 'of type object', options);
  if (type === 'rsa' && o.modulusLength === undefined) o = Object.assign({}, o, { modulusLength: 2048 });      // what the original takes without options
  if ((type === 'rsa-pss' || type === 'ec') && options === undefined) throw invalidType('options', 'of type object', options);
  if (type === 'rsa' || type === 'rsa-pss') {
    int(o.modulusLength, 'options.modulusLength', 0, 0xffffffff);
    if (o.publicExponent !== undefined) int(o.publicExponent, 'options.publicExponent', 0, 0xffffffff);
    r = host.pk_generate(type, o.modulusLength, o.publicExponent === undefined ? 65537 : o.publicExponent, null);
  } else if (type === 'ec') {
    string(o.namedCurve, 'options.namedCurve');
    r = host.pk_generate(type, 0, 0, o.namedCurve);
    if (typeof r === 'string') throw coded(TypeError, 'ERR_CRYPTO_INVALID_CURVE', 'EC key generation failed. Supported curves: P-256, P-384, P-521');
  } else if (/^(ed|x)(25519|448)$/.test(type)) r = host.pk_generate(type, 0, 0, null);
  else throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', 'Unsupported key type: ' + type + '. Supported: rsa, ec, x25519, ed25519, x448, ed448');
  var priv = asymmetric('private', take(r)), pub = publicOf(priv);
  return { publicKey: o.publicKeyEncoding ? exportKey(pub, o.publicKeyEncoding, 'options.publicKeyEncoding') : keyObject(pub), privateKey: o.privateKeyEncoding ? exportKey(priv, o.privateKeyEncoding, 'options.privateKeyEncoding') : keyObject(priv) };
}
crypto.generateKeyPairSync = function generateKeyPairSync(type, options) { return generatePair(type, options); };
crypto.generateKeyPair = function generateKeyPair(type, options, callback) {
  if (typeof options === 'function') { callback = options; options = undefined; }
  func(callback);
  var pair = generatePair(type, options);
  nextTick(callback, null, pair.publicKey, pair.privateKey);
};
function generateSecret(type, options) {
  string(type, 'type');
  if (options === null || typeof options !== 'object') throw invalidType('options', 'of type object', options);
  var length = options.length;
  if (type === 'hmac') { if (!Number.isInteger(length) || length < 8 || length > kMaxLength) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'Invalid HMAC key length. Must be between 8 and 65536 bits'); }
  else if (type === 'aes') { if (length !== 128 && length !== 192 && length !== 256) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', 'Invalid AES key length. Must be 128, 192, or 256 bits'); }
  else throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', 'Unsupported key type: ' + type + '. Supported types: aes, hmac');
  var b = Buffer.alloc(Math.floor(length / 8)); host.random(b);
  return keyObject({ type: 'secret', data: b });
}
crypto.generateKeySync = function generateKeySync(type, options) { return generateSecret(type, options); };
crypto.generateKey = function generateKey(type, options, callback) { var key = generateSecret(type, options); func(callback); nextTick(callback, null, key); };

// ---- key agreement
crypto.diffieHellman = function diffieHellman(options) {
  need();
  if (options === null || typeof options !== 'object') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'options must be an object');
  if (!options.privateKey || !options.publicKey) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', 'privateKey and publicKey are required');
  var a = handleOf(options.privateKey), b = handleOf(options.publicKey);
  if (!a || !(options.privateKey instanceof KeyObject)) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.privateKey' is invalid. Received " + internal.require('util').inspect(options.privateKey));
  if (!b || !(options.publicKey instanceof KeyObject)) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.publicKey' is invalid. Received " + internal.require('util').inspect(options.publicKey));
  if (a.type !== 'private') throw coded(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type ' + a.type + ', expected private.');
  if (b.type === 'secret') throw coded(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type secret, expected one of public, private.');
  if (a.info[0] !== b.info[0]) throw coded(Error, 'ERR_CRYPTO_INCOMPATIBLE_KEY', 'Incompatible key types for Diffie-Hellman: ' + a.info[0] + ' and ' + b.info[0]);
  return take(host.pk_derive(a.der, publicOf(b).der));
};
function ECDH(curve) {
  if (!(this instanceof ECDH)) return new ECDH(curve);
  need(); string(curve, 'curve');
  var c = curveOf(curve);
  if (!c) throw coded(TypeError, 'ERR_CRYPTO_INVALID_CURVE', 'Unsupported curve: ' + curve);
  this[kState] = { curve: c, key: null };
}
function ecPoint(h) { var pub = publicOf(h).der, top = derItems(pub, derRead(pub, 0)); return Buffer.from(pub.subarray(top[1].from + 1, top[1].to)); }
function pointFormat(point, format, size) {
  if (format === undefined || format === 'uncompressed') return point;
  if (format === 'compressed') return Buffer.concat([Buffer.from([2 + (point[point.length - 1] & 1)]), point.subarray(1, 1 + size)]);
  if (format === 'hybrid') { var b = Buffer.from(point); b[0] = 6 + (point[point.length - 1] & 1); return b; }
  throw coded(TypeError, 'ERR_CRYPTO_ECDH_INVALID_FORMAT', 'Invalid ECDH format: ' + format);
}
ECDH.prototype.generateKeys = function generateKeys(encoding, format) { var s = this[kState]; s.key = asymmetric('private', take(host.pk_generate('ec', 0, 0, s.curve.name))); s.pub = null; return this.getPublicKey(encoding, format); };
ECDH.prototype.getPublicKey = function getPublicKey(encoding, format) {
  var s = this[kState];
  if (!s.key && !s.pub) throw coded(Error, 'ERR_CRYPTO_OPERATION_FAILED', 'Failed to get ECDH public key');
  return out(pointFormat(s.pub || ecPoint(s.key), format, s.curve.size), encoding);
};
ECDH.prototype.getPrivateKey = function getPrivateKey(encoding) {
  var s = this[kState];
  if (!s.key) throw coded(Error, 'ERR_CRYPTO_OPERATION_FAILED', 'Failed to get ECDH private key');
  var raw = take(host.pk_export(s.key.der, true, 'sec1', false, null, null)), items = derItems(raw, derRead(raw, 0));
  var d = derBytes(raw, items[1]), z = 0;
  while (z < d.length - 1 && d[z] === 0) z++;
  return out(Buffer.from(d.subarray(z)), encoding);
};
ECDH.prototype.setPrivateKey = function setPrivateKey(key, encoding) {
  var s = this[kState], d = toBytes(key, encoding, 'key', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView'), r = host.pk_parse(ecSec1(s.curve, pad(d, s.curve.size), null), false, true, null, 'sec1');
  if (typeof r === 'string' || d.length > s.curve.size) throw coded(Error, 'ERR_CRYPTO_INVALID_KEYTYPE', 'Private key is not valid for specified curve.');
  s.key = asymmetric('private', take(r)); s.pub = null;
  return this;
};
// y of a compressed point: y^2 = x^3 + ax + b, and the root is a power because p = 3 mod 4 on all these curves. [p, a, b] are public constants (SEC 2, FIPS 186-4).
function big(h) { return BigInt('0x' + h); }
var fields = {
  32: ['ffffffff00000001000000000000000000000000ffffffffffffffffffffffff', -3n, '5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b'],
  48: ['fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff', -3n, 'b3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef'],
  66: ['01' + 'ff'.repeat(65), -3n, '0051953eb9618e1c9a1f929a21a0b68540eea2da725b99b315f3b8b489918ef109e156193951ec7e937b1652c0bd3bb1bf073573df883d2c34f1ef451fd46b503f00'],
  k: ['fffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffc2f', 0n, '7']
};
function decompress(curve, point) {
  var f = curve.name === 'secp256k1' || curve.jwk === 'secp256k1' ? fields.k : fields[curve.size];
  if (!f || point.length !== curve.size + 1) return null;
  var p = big(f[0]), x = big(point.toString('hex', 1)), r = 1n, e = (p + 1n) / 4n, v, b;
  if (x >= p) return null;
  v = ((x * x * x + f[1] * x + big(f[2])) % p + p) % p;
  for (b = v; e > 0n; e >>= 1n) { if (e & 1n) r = r * b % p; b = b * b % p; }
  if (r * r % p !== v) return null;
  if (Number(r & 1n) !== (point[0] & 1)) r = p - r;
  return Buffer.concat([Buffer.from([4]), point.subarray(1), Buffer.from(r.toString(16).padStart(curve.size * 2, '0'), 'hex')]);
}
// A point of the curve in the uncompressed form, or null.
function wholePoint(curve, point) { if (point[0] === 2 || point[0] === 3) point = decompress(curve, point) || Buffer.alloc(0); else if (point[0] === 6 || point[0] === 7) { point = (point[0] & 1) === (point[point.length - 1] & 1) ? Buffer.from(point) : Buffer.alloc(2); point[0] = 4; } var r = point.length > 1 ? host.pk_parse(ecSpki(curve, point), false, false, null, 'spki') : ''; return typeof r === 'string' ? null : ecPoint(asymmetric('public', take(r))); }
ECDH.prototype.setPublicKey = function setPublicKey(key, encoding) {      // a wrong key is not refused, as in the original
  var s = this[kState], point = toBytes(key, encoding, 'key', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView');
  s.pub = wholePoint(s.curve, point) || Buffer.from(point);
  return this;
};
ECDH.convertKey = function convertKey(key, curve, inputEncoding, outputEncoding, format) {
  if (key === undefined || key === null) throw new TypeError('key is required');
  need(); var c = curveOf(curve);
  if (!c) throw new TypeError('Unsupported curve: ' + curve);
  if (format !== undefined && format !== null && ['uncompressed', 'compressed', 'hybrid'].indexOf(format) < 0) throw new TypeError('Invalid format: ' + format);
  var point = wholePoint(c, toBytes(key, inputEncoding || undefined, 'key', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView'));
  if (!point) throw new TypeError('Invalid key format');
  return out(pointFormat(point, format || undefined, c.size), outputEncoding);
};
ECDH.prototype.computeSecret = function computeSecret(other, inputEncoding, outputEncoding) {
  var s = this[kState], point = toBytes(other, inputEncoding, 'key', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView');
  if (!s.key) throw coded(Error, 'ERR_CRYPTO_ECDH_INVALID_PUBLIC_KEY', 'Invalid key pair');
  var pub = host.pk_parse(ecSpki(s.curve, point), false, false, null, 'spki');
  if (typeof pub === 'string') throw coded(Error, 'ERR_CRYPTO_ECDH_INVALID_PUBLIC_KEY', 'ECDH computation failed');
  return out(take(host.pk_derive(s.key.der, take(pub))), outputEncoding);
};
crypto.createECDH = function createECDH(curve) { return new ECDH(curve); };
crypto.ECDH = ECDH;

// ---- not in this build: the functions are there and say so
function missing(name) { var f = function () { throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The ' + name + '() method is not implemented'); }; Object.defineProperty(f, 'name', { value: name }); return f; }
['setEngine', 'Certificate'].forEach(function (n) { crypto[n] = missing(n); });      // the original has neither
crypto.getFips = function getFips() { return 0; }; crypto.fips = false;
crypto.hash = function hash(algorithm, data, outputEncoding) { return new Hash(algorithm).update(data).digest(outputEncoding === undefined ? 'hex' : outputEncoding); };
crypto.constants = Object.freeze(Object.assign(Object.create(null), paddings, { RSA_SSLV23_PADDING: 2, RSA_X931_PADDING: 5, RSA_PSS_SALTLEN_DIGEST: -1, RSA_PSS_SALTLEN_MAX_SIGN: -2, RSA_PSS_SALTLEN_AUTO: -2,
  POINT_CONVERSION_COMPRESSED: 2, POINT_CONVERSION_UNCOMPRESSED: 4, POINT_CONVERSION_HYBRID: 6,
  // the values of OpenSSL's public headers, as Node 20 lists them (names the original has; nothing here reads them)
  DH_CHECK_P_NOT_SAFE_PRIME: 2, DH_CHECK_P_NOT_PRIME: 1, DH_UNABLE_TO_CHECK_GENERATOR: 4, DH_NOT_SUITABLE_GENERATOR: 8, ENGINE_METHOD_RSA: 1, ENGINE_METHOD_DSA: 2, ENGINE_METHOD_DH: 4, ENGINE_METHOD_RAND: 8,
  ENGINE_METHOD_EC: 2048, ENGINE_METHOD_CIPHERS: 64, ENGINE_METHOD_DIGESTS: 128, ENGINE_METHOD_PKEY_METHS: 512, ENGINE_METHOD_PKEY_ASN1_METHS: 1024, ENGINE_METHOD_ALL: 65535, ENGINE_METHOD_NONE: 0,
  SSL_OP_ALL: 2147485776, SSL_OP_ALLOW_NO_DHE_KEX: 1024, SSL_OP_ALLOW_UNSAFE_LEGACY_RENEGOTIATION: 262144, SSL_OP_CIPHER_SERVER_PREFERENCE: 4194304, SSL_OP_CISCO_ANYCONNECT: 32768, SSL_OP_COOKIE_EXCHANGE: 8192,
  SSL_OP_CRYPTOPRO_TLSEXT_BUG: 2147483648, SSL_OP_DONT_INSERT_EMPTY_FRAGMENTS: 2048, SSL_OP_LEGACY_SERVER_CONNECT: 4, SSL_OP_NO_COMPRESSION: 131072, SSL_OP_NO_ENCRYPT_THEN_MAC: 524288, SSL_OP_NO_QUERY_MTU: 4096,
  SSL_OP_NO_RENEGOTIATION: 1073741824, SSL_OP_NO_SESSION_RESUMPTION_ON_RENEGOTIATION: 65536, SSL_OP_NO_SSLv2: 0, SSL_OP_NO_SSLv3: 33554432, SSL_OP_NO_TICKET: 16384, SSL_OP_NO_TLSv1: 67108864,
  SSL_OP_NO_TLSv1_1: 268435456, SSL_OP_NO_TLSv1_2: 134217728, SSL_OP_NO_TLSv1_3: 536870912, SSL_OP_PRIORITIZE_CHACHA: 2097152, SSL_OP_TLS_ROLLBACK_BUG: 8388608,
  defaultCoreCipherList: 'TLS_AES_256_GCM_SHA384:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_128_GCM_SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-AES256-GCM-SHA384:DHE-RSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-SHA256:DHE-RSA-AES128-SHA256:ECDHE-RSA-AES256-SHA384:DHE-RSA-AES256-SHA384:ECDHE-RSA-AES256-SHA256:DHE-RSA-AES256-SHA256:HIGH:!aNULL:!eNULL:!EXPORT:!DES:!RC4:!MD5:!PSK:!SRP:!CAMELLIA',
  defaultCipherList: 'TLS_AES_256_GCM_SHA384:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_128_GCM_SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-AES256-GCM-SHA384:DHE-RSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-SHA256:DHE-RSA-AES128-SHA256:ECDHE-RSA-AES256-SHA384:DHE-RSA-AES256-SHA384:ECDHE-RSA-AES256-SHA256:DHE-RSA-AES256-SHA256:HIGH:!aNULL:!eNULL:!EXPORT:!DES:!RC4:!MD5:!PSK:!SRP:!CAMELLIA' }));

internal.crypto = { kHandle: kHandle, KeyObject: KeyObject, keyObject: keyObject, take: take, toJwk: toJwk, fromJwk: fromJwk, asymmetric: asymmetric, publicOf: publicOf, hashOnce: hashOnce, hmacOnce: hmacOnce, hkdfBytes: hkdfBytes,
  sigToP1363: sigToP1363, sigToDer: sigToDer, curveOf: curveOf, ecSpki: ecSpki, ecPoint: ecPoint, exportKey: exportKey, need: need, domError: domError, osslError: osslError };
Object.assign(crypto, internal.builtin('crypto_more'));
var web = null;
function webcrypto() { return web || (web = internal.require('internal/webcrypto')); }
Object.defineProperty(crypto, 'webcrypto', { get: function () { return webcrypto().crypto; }, enumerable: true, configurable: true });
Object.defineProperty(crypto, 'subtle', { get: function () { return webcrypto().crypto.subtle; }, enumerable: true, configurable: true });
Object.defineProperty(crypto, 'CryptoKey', { get: function () { return webcrypto().CryptoKey; }, enumerable: false, configurable: true });
// What Object.prototype.toString says of the objects; both directions of a cipher are a 'Cipher' in the original (asked 2026-12-28).
[[Hash, 'Hash'], [Hmac, 'Hmac'], [Cipheriv, 'Cipher'], [Decipheriv, 'Cipher'], [Sign, 'Sign'], [Verify, 'Verify'], [ECDH, 'ECDH'], [crypto.DiffieHellman, 'DiffieHellman']].forEach(function (p) {
  Object.defineProperty(p[0].prototype, Symbol.toStringTag, { value: p[1], configurable: true });
});
// `length` of each function as the original listed it (2026-12-26)
'createHash/1 createHmac/2 randomBytes/2 randomUUID/1 getHashes/0 getRandomValues/1 timingSafeEqual/2 hash/3 randomFillSync/3 randomFill/4 randomInt/3 pbkdf2Sync/5 pbkdf2/6 scryptSync/4 scrypt/5 createCipheriv/4 createDecipheriv/4 getCiphers/0 createSign/1 createVerify/1 sign/4 verify/5 generateKeyPairSync/2 generateKeyPair/3 hkdfSync/5 hkdf/6 publicEncrypt/2 privateDecrypt/2 createECDH/1 getCurves/0 diffieHellman/1 privateEncrypt/2 publicDecrypt/2 createDiffieHellman/4 getDiffieHellman/1 generateKeySync/2 generateKey/3 createSecretKey/2 createPublicKey/1 createPrivateKey/1 checkPrimeSync/2 checkPrime/3 generatePrimeSync/2 generatePrime/3 getFips/0 setFips/1 X509Certificate/1 Hash/2 Hmac/3 Cipher/5 Decipher/4 Sign/2 Verify/2 ECDH/1 DiffieHellman/1 KeyObject/3'.split(' ').forEach(function (item) { var p = item.split('/'), f = crypto[p[0]]; if (typeof f === 'function' && f.length !== Number(p[1])) Object.defineProperty(f, 'length', { value: Number(p[1]), configurable: true }); });
