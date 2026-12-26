// crypto.subtle and CryptoKey (Web Crypto) over the functions of crypto.js. XtouchPR's own code; checked against Node 20 on the PC, not verified against the original.
// Algorithms: SHA-1/256/384/512, HMAC, AES-CBC/CTR/GCM/KW, PBKDF2, HKDF, RSASSA-PKCS1-v1_5, RSA-PSS, RSA-OAEP, ECDSA, ECDH (P-256, P-384, P-521), Ed25519, X25519. Others: NotSupportedError.
// AES-CTR uses the whole 16 bytes as the counter (a `length` below 128 wraps differently only when the counter part overflows).
var C = internal.crypto, host = internal.host.more, Buffer = internal.require('buffer').Buffer, nodeCrypto = internal.require('crypto'), kHandle = C.kHandle, take = C.take, kData = Symbol('kKeyData');
function dom(message, name) { return C.domError(message, name); }
function notSupported() { return dom('Unrecognized algorithm name', 'NotSupportedError'); }
function operation() { return dom('The operation failed for an operation-specific reason', 'OperationError'); }
var names = {}, hashes = { 'SHA-1': 'sha1', 'SHA-256': 'sha256', 'SHA-384': 'sha384', 'SHA-512': 'sha512' }, blocks = { 'SHA-1': 512, 'SHA-256': 512, 'SHA-384': 1024, 'SHA-512': 1024 };
['SHA-1', 'SHA-256', 'SHA-384', 'SHA-512', 'HMAC', 'AES-CBC', 'AES-CTR', 'AES-GCM', 'AES-KW', 'PBKDF2', 'HKDF', 'RSASSA-PKCS1-v1_5', 'RSA-PSS', 'RSA-OAEP', 'ECDSA', 'ECDH', 'Ed25519', 'X25519'].forEach(function (n) { names[n.toUpperCase()] = n; });
function norm(alg) {
  if (typeof alg === 'string') alg = { name: alg };
  if (alg === null || typeof alg !== 'object' || typeof alg.name !== 'string') throw new TypeError("Failed to normalize algorithm: 'name' is required");
  var n = names[alg.name.toUpperCase()];
  if (!n) throw notSupported();
  return Object.assign({}, alg, { name: n });
}
var ops = { sign: ['HMAC', 'RSASSA-PKCS1-v1_5', 'RSA-PSS', 'ECDSA', 'Ed25519'], crypt: ['AES-CBC', 'AES-CTR', 'AES-GCM', 'RSA-OAEP'], wrap: ['AES-CBC', 'AES-CTR', 'AES-GCM', 'AES-KW', 'RSA-OAEP'], derive: ['PBKDF2', 'HKDF', 'ECDH', 'X25519'] };
function normFor(alg, op) { var a = norm(alg); if (ops[op].indexOf(a.name) < 0) throw notSupported(); return a; }
function arg(method, n, what) { return internal.coded(TypeError, 'ERR_INVALID_ARG_TYPE', "Failed to execute '" + method + "' on 'SubtleCrypto': " + n + ' argument ' + what + '.'); }
function hashOf(h) { var a = norm(h); if (!hashes[a.name]) throw notSupported(); return a.name; }
function bytes(v, name) {
  if (ArrayBuffer.isView(v)) return Buffer.from(new Uint8Array(v.buffer, v.byteOffset, v.byteLength));
  if (v instanceof ArrayBuffer) return Buffer.from(new Uint8Array(v));
  throw internal.coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "' + (name || 'data') + '" argument must be an instance of ArrayBuffer, Buffer, TypedArray, or DataView.' + internal.describe(v));
}
function ab(b) { return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); }

function CryptoKey() { throw internal.coded(TypeError, 'ERR_ILLEGAL_CONSTRUCTOR', 'Illegal constructor'); }
['type', 'extractable', 'algorithm', 'usages'].forEach(function (n) {
  Object.defineProperty(CryptoKey.prototype, n, { get: function () { if (!this || !this[kData]) throw internal.coded(TypeError, 'ERR_INVALID_THIS', 'Value of "this" must be of type CryptoKey'); var v = this[kData][n]; return n === 'usages' ? v.slice() : v; }, enumerable: true, configurable: true });
});
Object.defineProperty(CryptoKey.prototype, Symbol.toStringTag, { value: 'CryptoKey', configurable: true });
function makeKey(handle, algorithm, extractable, usages) {
  var k = Object.create(CryptoKey.prototype);
  Object.defineProperty(k, kHandle, { value: handle });
  Object.defineProperty(k, kData, { value: { type: handle.type, extractable: !!extractable, algorithm: algorithm, usages: usages } });
  return k;
}
var usagesOf = { 'AES-CBC': ['encrypt', 'decrypt', 'wrapKey', 'unwrapKey'], 'AES-CTR': ['encrypt', 'decrypt', 'wrapKey', 'unwrapKey'], 'AES-GCM': ['encrypt', 'decrypt', 'wrapKey', 'unwrapKey'], 'AES-KW': ['wrapKey', 'unwrapKey'],
  'HMAC': ['sign', 'verify'], 'PBKDF2': ['deriveKey', 'deriveBits'], 'HKDF': ['deriveKey', 'deriveBits'] };
var pairUsages = { 'RSASSA-PKCS1-v1_5': [['verify'], ['sign']], 'RSA-PSS': [['verify'], ['sign']], 'ECDSA': [['verify'], ['sign']], 'Ed25519': [['verify'], ['sign']], 'RSA-OAEP': [['encrypt', 'wrapKey'], ['decrypt', 'unwrapKey']],
  'ECDH': [[], ['deriveKey', 'deriveBits']], 'X25519': [[], ['deriveKey', 'deriveBits']] };
var order = ['encrypt', 'decrypt', 'sign', 'verify', 'deriveKey', 'deriveBits', 'wrapKey', 'unwrapKey'];
function ordered(list) { return order.filter(function (u) { return list.indexOf(u) >= 0; }); }
function badUsage(name) { name = /^AES-/.test(name) ? 'AES' : name; return dom('Unsupported key usage for a' + (/^[AEIOU]/.test(name) ? 'n ' : ' ') + name + ' key', 'SyntaxError'); }
function checkUsages(name, type, usages) {
  if (!Array.isArray(usages)) usages = Array.from(usages || []);
  var allowed = usagesOf[name] || pairUsages[name][type === 'public' ? 0 : 1], seen = [];
  usages.forEach(function (u) { if (allowed.indexOf(u) < 0) throw badUsage(name); if (seen.indexOf(u) < 0) seen.push(u); });
  seen = ordered(seen);
  if (!seen.length && type !== 'public') throw dom('Usages cannot be empty when ' + (type === 'private' ? 'importing a private key.' : 'creating a key.'), 'SyntaxError');
  return seen;
}
function need(key, name, usage) {
  if (!(key instanceof CryptoKey) || !key[kData]) throw internal.coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "key" argument must be an instance of CryptoKey.' + internal.describe(key));
  var d = key[kData];
  if (name && d.algorithm.name !== name) throw dom('Key algorithm mismatch', 'InvalidAccessError');
  if (usage && d.usages.indexOf(usage) < 0) throw dom(usage === 'sign' || usage === 'verify' ? 'Unable to use this key to ' + usage : 'The requested operation is not valid for the provided key', 'InvalidAccessError');
  return key[kHandle];
}
function curve(name) { var c = name === 'P-256' || name === 'P-384' || name === 'P-521' ? C.curveOf(name) : null; if (!c) throw dom('Unrecognized namedCurve', 'NotSupportedError'); return c; }
function exponent(e) { var b = bytes(e, 'publicExponent'), n = 0; for (var i = 0; i < b.length; i++) n = n * 256 + b[i]; return n; }
function exponentBytes(h) { var d = C.keyObject(h).asymmetricKeyDetails.publicExponent, out = []; while (d > 0n) { out.unshift(Number(d & 255n)); d >>= 8n; } return new Uint8Array(out); }
function secret(b) { return { type: 'secret', data: b }; }
function random(n) { var b = Buffer.alloc(n); host.random(b); return b; }

function generateKey(algorithm, extractable, usages) {
  C.need();
  var a = norm(algorithm), n = a.name, pair, pub;
  if (/^AES-/.test(n)) {
    if (a.length !== 128 && a.length !== 192 && a.length !== 256) throw dom('AES key length must be 128, 192, or 256 bits', 'OperationError');
    return makeKey(secret(random(a.length / 8)), { name: n, length: a.length }, extractable, checkUsages(n, 'secret', usages));
  }
  if (n === 'HMAC') {
    var hash = hashOf(a.hash), length = a.length === undefined ? blocks[hash] : a.length;
    if (!(length > 0)) throw dom('Zero-length key is not supported', 'OperationError');
    return makeKey(secret(random(Math.ceil(length / 8))), { name: n, length: length, hash: { name: hash } }, extractable, checkUsages(n, 'secret', usages));
  }
  if (!pairUsages[n]) throw notSupported();
  var all = Array.from(usages || []), allowed = pairUsages[n][0].concat(pairUsages[n][1]), alg;
  all.forEach(function (u) { if (allowed.indexOf(u) < 0) throw badUsage(n); }); all = ordered(all);
  if (/^RSA/.test(n)) {
    var h = hashOf(a.hash);
    pair = C.asymmetric('private', take(host.pk_generate('rsa', a.modulusLength, exponent(a.publicExponent), null)));
    alg = { name: n, modulusLength: a.modulusLength, publicExponent: new Uint8Array(bytes(a.publicExponent)), hash: { name: h } };
  } else if (n === 'ECDSA' || n === 'ECDH') { pair = C.asymmetric('private', take(host.pk_generate('ec', 0, 0, curve(a.namedCurve).name))); alg = { name: n, namedCurve: a.namedCurve }; }
  else { pair = C.asymmetric('private', take(host.pk_generate(n.toLowerCase(), 0, 0, null))); alg = { name: n }; }
  pub = C.publicOf(pair);
  var priv = all.filter(function (u) { return pairUsages[n][1].indexOf(u) >= 0; });
  if (!priv.length) throw dom('Usages cannot be empty when creating a key.', 'SyntaxError');
  return { publicKey: makeKey(pub, alg, true, all.filter(function (u) { return pairUsages[n][0].indexOf(u) >= 0; })), privateKey: makeKey(pair, Object.assign({}, alg), extractable, priv) };
}
function asymmetricAlgorithm(a, h) {
  var n = a.name, kind = h.info[0];
  if (/^RSA/.test(n)) { if (kind !== 'rsa') throw dom('Invalid key type', 'DataError'); return { name: n, modulusLength: h.info[1], publicExponent: exponentBytes(h), hash: { name: hashOf(a.hash) } }; }
  if (n === 'ECDSA' || n === 'ECDH') {
    var c = curve(a.namedCurve);
    if (kind !== 'ec') throw dom('Invalid key type', 'DataError');
    if (h.info[2] !== c.name) throw dom('Named curve mismatch', 'DataError');
    return { name: n, namedCurve: a.namedCurve };
  }
  if (kind !== n.toLowerCase()) throw dom('Invalid key type', 'DataError');
  return { name: n };
}
function importKey(format, keyData, algorithm, extractable, usages) {
  C.need();
  var a = norm(algorithm), n = a.name, h, data, jwk = null;
  if (['raw', 'pkcs8', 'spki', 'jwk'].indexOf(format) < 0) throw internal.coded(TypeError, 'ERR_INVALID_ARG_VALUE', "Failed to execute 'importKey' on 'SubtleCrypto': 1st argument value '" + format + "' is not a valid enum value of type KeyFormat.");
  if (format === 'jwk') { if (keyData === null || typeof keyData !== 'object' || ArrayBuffer.isView(keyData) || keyData instanceof ArrayBuffer) throw dom('Invalid keyData', 'DataError'); jwk = keyData; }
  else data = bytes(keyData, 'keyData');
  if (usagesOf[n]) {
    if (jwk) { if (jwk.kty !== 'oct' || typeof jwk.k !== 'string') throw dom('Invalid keyData', 'DataError'); data = Buffer.from(jwk.k, 'base64url'); }
    else if (format !== 'raw') throw dom('Unable to import ' + n + ' key with format ' + format, 'NotSupportedError');
    var alg;
    if (/^AES-/.test(n)) { if ([16, 24, 32].indexOf(data.length) < 0) throw dom('Invalid key length', 'DataError'); alg = { name: n, length: data.length * 8 }; }
    else if (n === 'HMAC') {
      if (!data.length) throw dom('Zero-length key is not supported', 'DataError');
      alg = { name: n, hash: { name: hashOf(a.hash) }, length: a.length === undefined ? data.length * 8 : a.length };
      if (alg.length !== data.length * 8) throw dom('Invalid key length', 'DataError');
    } else { if (extractable) throw dom(n + ' keys are not extractable', 'SyntaxError'); alg = { name: n }; }
    return makeKey(secret(data), alg, extractable, checkUsages(n, 'secret', usages));
  }
  if (!pairUsages[n]) throw notSupported();
  try {
    if (format === 'spki') h = C.asymmetric('public', take(host.pk_parse(data, false, false, null, 'spki')));
    else if (format === 'pkcs8') h = C.asymmetric('private', take(host.pk_parse(data, false, true, null, 'pkcs8')));
    else if (jwk) h = C.fromJwk(jwk, jwk.d !== undefined);
    else if (n === 'ECDSA' || n === 'ECDH') h = C.asymmetric('public', take(host.pk_parse(C.ecSpki(curve(a.namedCurve), data), false, false, null, 'spki')));
    else if (n === 'Ed25519' || n === 'X25519') h = C.asymmetric('public', take(host.pk_raw(n.toLowerCase(), false, data)));
    else throw dom('Unable to import ' + n + ' key with format raw', 'NotSupportedError');
  } catch (e) { if (e && e.name === 'NotSupportedError') throw e; throw dom('Invalid keyData', 'DataError'); }
  return makeKey(h, asymmetricAlgorithm(a, h), h.type === 'public' ? true && extractable : extractable, checkUsages(n, h.type, usages));
}
var jwkAlg = { 'RSASSA-PKCS1-v1_5': 'RS', 'RSA-PSS': 'PS', 'RSA-OAEP': 'RSA-OAEP-' };
function exportKey(format, key) {
  var h = need(key), d = key[kData], n = d.algorithm.name;
  if (!d.extractable) throw dom('key is not extractable', 'InvalidAccessException');
  if (format === 'raw') {
    if (h.type === 'secret') return ab(Buffer.from(h.data));
    if (h.type === 'public' && h.info[0] === 'ec') return ab(C.ecPoint(h));
    if (h.type === 'public' && /25519/.test(h.info[0])) return ab(take(host.pk_getraw(h.der, false, false)));
    throw dom('Unable to export a raw ' + n + ' ' + h.type + ' key', 'InvalidAccessError');
  }
  if (format === 'spki') { if (h.type !== 'public') throw dom('key is not a public key', 'InvalidAccessError'); return ab(Buffer.from(h.der)); }
  if (format === 'pkcs8') { if (h.type !== 'private') throw dom('key is not a private key', 'InvalidAccessError'); return ab(Buffer.from(h.der)); }
  if (format !== 'jwk') throw internal.coded(TypeError, 'ERR_INVALID_ARG_VALUE', "Failed to execute 'exportKey' on 'SubtleCrypto': 1st argument value '" + format + "' is not a valid enum value of type KeyFormat.");
  var jwk = Object.assign({}, C.toJwk(h)), bits = d.algorithm.hash ? d.algorithm.hash.name.slice(4) : '';
  if (n === 'HMAC') jwk.alg = 'HS' + bits;
  else if (/^AES-/.test(n)) jwk.alg = 'A' + d.algorithm.length + n.slice(4);
  else if (jwkAlg[n]) jwk.alg = n === 'RSA-OAEP' ? (bits === '1' ? 'RSA-OAEP' : 'RSA-OAEP-' + bits) : jwkAlg[n] + (bits === '1' ? '1' : bits);
  return Object.assign({ key_ops: d.usages.slice(), ext: d.extractable }, jwk);
}
function aesName(key, mode) { return 'aes-' + key[kData].algorithm.length + '-' + mode; }
function cipherRun(encrypt, name, key, iv, data, aad, tagBytes) {
  var c = encrypt ? nodeCrypto.createCipheriv(name, key, iv, tagBytes ? { authTagLength: tagBytes } : undefined) : nodeCrypto.createDecipheriv(name, key, iv, tagBytes ? { authTagLength: tagBytes } : undefined);
  if (tagBytes && !encrypt) { if (data.length < tagBytes) throw operation(); c.setAuthTag(data.subarray(data.length - tagBytes)); data = data.subarray(0, data.length - tagBytes); }
  if (aad) c.setAAD(aad);
  try { var out = Buffer.concat([c.update(data), c.final()]); return tagBytes && encrypt ? Buffer.concat([out, c.getAuthTag()]) : out; } catch (e) { throw operation(); }
}
function crypt(encrypt, algorithm, key, data) {
  var a = normFor(algorithm, encrypt > 1 ? 'wrap' : 'crypt'), n = a.name, h = need(key, n, encrypt === 2 ? 'wrapKey' : encrypt === 3 ? 'unwrapKey' : encrypt ? 'encrypt' : 'decrypt'), enc = encrypt === 1 || encrypt === 2;
  data = bytes(data);
  if (n === 'AES-CBC') { var iv = bytes(a.iv, 'algorithm.iv'); if (iv.length !== 16) throw dom('algorithm.iv must contain exactly 16 bytes', 'OperationError'); return cipherRun(enc, aesName(key, 'cbc'), h.data, iv, data); }
  if (n === 'AES-CTR') {
    var counter = bytes(a.counter, 'algorithm.counter');
    if (counter.length !== 16) throw dom('algorithm.counter must contain exactly 16 bytes', 'OperationError');
    if (!(a.length >= 1 && a.length <= 128)) throw dom('AES-CTR algorithm.length must be between 1 and 128', 'OperationError');
    return cipherRun(enc, aesName(key, 'ctr'), h.data, counter, data);
  }
  if (n === 'AES-GCM') {
    var tag = a.tagLength === undefined ? 128 : a.tagLength;
    if ([32, 64, 96, 104, 112, 120, 128].indexOf(tag) < 0) throw dom(tag + ' is not a valid AES-GCM tag length', 'OperationError');
    return cipherRun(enc, aesName(key, 'gcm'), h.data, bytes(a.iv, 'algorithm.iv'), data, a.additionalData === undefined ? null : bytes(a.additionalData), tag / 8);
  }
  if (n === 'AES-KW') { if (data.length % 8 || (enc && data.length < 16)) throw operation(); return cipherRun(enc, 'id-aes' + key[kData].algorithm.length + '-wrap', h.data, Buffer.alloc(8, 0xa6), data); }
  if (n === 'RSA-OAEP') {
    if (h.type !== (enc ? 'public' : 'private')) throw dom('The requested operation is not valid for the provided key', 'InvalidAccessError');
    var r = host.pk_crypt(enc ? 0 : 1, h.der, !enc, data, 4, hashes[key[kData].algorithm.hash.name], a.label === undefined ? null : bytes(a.label).toString('hex'));
    if (typeof r === 'string') throw operation();
    return take(r);
  }
  throw notSupported();
}
function signRun(algorithm, key, data, signature) {
  var a = normFor(algorithm, 'sign'), n = a.name, verify = signature !== undefined, h = need(key, n, verify ? 'verify' : 'sign'), d = key[kData].algorithm, r, sig;
  data = bytes(data);
  if (verify) signature = bytes(signature, 'signature');
  if (n === 'HMAC') { sig = C.hmacOnce(hashes[d.hash.name], h.data, data); return verify ? sig.length === signature.length && nodeCrypto.timingSafeEqual(sig, signature) : sig; }
  if (h.type !== (verify ? 'public' : 'private')) throw dom('Key type mismatch', 'InvalidAccessError');
  var hash = null, padding = 1, salt = -2, size = 0;
  if (n === 'RSASSA-PKCS1-v1_5') hash = hashes[d.hash.name];
  else if (n === 'RSA-PSS') { hash = hashes[d.hash.name]; padding = 6; salt = a.saltLength; if (typeof salt !== 'number') throw new TypeError("Failed to normalize algorithm: 'saltLength' is required"); }
  else if (n === 'ECDSA') { hash = hashes[hashOf(a.hash)]; size = Math.ceil(h.info[1] / 8); }
  else if (n !== 'Ed25519') throw notSupported();
  if (verify) {
    if (size) { if (signature.length !== 2 * size) return false; signature = C.sigToDer(signature, size); }
    r = host.pk_verify(h.der, false, hash, data, signature, padding, salt);
    return r === true;
  }
  r = host.pk_sign(h.der, hash, data, padding, salt);
  if (typeof r === 'string') throw operation();
  sig = take(r);
  return size ? C.sigToP1363(sig, size) : sig;
}
function deriveBits(algorithm, baseKey, length, usage) {
  var a = normFor(algorithm, 'derive'), n = a.name, h = need(baseKey, n, usage || 'deriveBits'), out;
  if (n === 'PBKDF2' || n === 'HKDF') {
    if (length === null || length === undefined) throw dom('length cannot be null', 'OperationError');
    if (length % 8) throw dom('length must be a multiple of 8', 'OperationError');
    var hash = hashes[hashOf(a.hash)], salt = bytes(a.salt, 'algorithm.salt');
    if (n === 'PBKDF2') { if (!(a.iterations > 0)) throw dom('iterations cannot be zero', 'OperationError'); return take(host.pbkdf2(h.data, salt, a.iterations, length / 8, hash)); }
    try { return C.hkdfBytes(hash, h.data, salt, bytes(a.info, 'algorithm.info'), length / 8); } catch (e) { throw operation(); }
  }
  if (n === 'ECDH' || n === 'X25519') {
    var peer = a.public;
    if (!(peer instanceof CryptoKey)) throw new TypeError("Failed to normalize algorithm: 'public' is required");
    if (peer[kData].type !== 'public') throw dom('algorithm.public must be a public key', 'InvalidAccessError');
    if (peer[kData].algorithm.name !== n) throw dom('The public and private keys must be of the same type', 'InvalidAccessError');
    if (n === 'ECDH' && peer[kData].algorithm.namedCurve !== baseKey[kData].algorithm.namedCurve) throw dom('Named curve mismatch', 'InvalidAccessError');
    var r = host.pk_derive(h.der, peer[kHandle].der);
    if (typeof r === 'string') throw operation();
    out = take(r);
    if (length === null || length === undefined) return out;
    if (length > out.length * 8) throw dom('derived bit length is too small', 'OperationError');
    var cut = Buffer.from(out.subarray(0, Math.ceil(length / 8)));
    if (length % 8) cut[cut.length - 1] &= 0xff << (8 - length % 8);
    return cut;
  }
  throw notSupported();
}
function keyLength(alg) {
  var a = norm(alg);
  if (/^AES-/.test(a.name)) { if (a.length !== 128 && a.length !== 192 && a.length !== 256) throw dom('Invalid key length', 'OperationError'); return a.length; }
  if (a.name === 'HMAC') return a.length === undefined ? blocks[hashOf(a.hash)] : a.length;
  if (a.name === 'HKDF' || a.name === 'PBKDF2') return null;
  throw notSupported();
}
function exported(format, key) { var v = exportKey(format, key); return format === 'jwk' ? Buffer.from(JSON.stringify(v), 'utf8') : Buffer.from(v); }
var keyAt = { encrypt: 1, decrypt: 1, sign: 1, verify: 1, exportKey: 1, deriveBits: 1, deriveKey: 1, wrapKey: 1, unwrapKey: 2 }, dataAt = { digest: [1], encrypt: [2], decrypt: [2], sign: [2], verify: [2, 3], unwrapKey: [1] };
function SubtleCrypto() { throw internal.coded(TypeError, 'ERR_ILLEGAL_CONSTRUCTOR', 'Illegal constructor'); }
function method(name, run) {
  var f = function () {
    var args = arguments;
    return new Promise(function (resolve) {
      var k = keyAt[name], d = dataAt[name], th = ['1st', '2nd', '3rd', '4th'];
      if (k !== undefined && !(args[k] instanceof CryptoKey)) throw arg(name, th[k], 'is not of type CryptoKey');
      (d || []).forEach(function (i) { if (!ArrayBuffer.isView(args[i]) && !(args[i] instanceof ArrayBuffer)) throw arg(name, th[i], 'is not instance of ArrayBuffer, Buffer, TypedArray, or DataView'); });
      resolve(run.apply(null, args));
    });
  };
  Object.defineProperty(f, 'name', { value: name });
  Object.defineProperty(SubtleCrypto.prototype, name, { value: f, writable: true, enumerable: true, configurable: true });
}
method('digest', function (algorithm, data) { C.need(); var a = norm(algorithm); if (!hashes[a.name]) throw notSupported(); return ab(C.hashOnce(hashes[a.name], bytes(data))); });
method('generateKey', generateKey);
method('encrypt', function (algorithm, key, data) { return ab(crypt(1, algorithm, key, data)); });
method('decrypt', function (algorithm, key, data) { return ab(crypt(0, algorithm, key, data)); });
method('exportKey', exportKey);
method('importKey', importKey);
method('sign', function (algorithm, key, data) { return ab(signRun(algorithm, key, data)); });
method('verify', function (algorithm, key, signature, data) { return signRun(algorithm, key, data, signature); });
method('deriveKey', function (algorithm, baseKey, derived, extractable, usages) {
  var length = keyLength(derived), bits = deriveBits(algorithm, baseKey, length === null ? 256 : length, 'deriveKey');
  return importKey('raw', bits, derived, extractable, usages);
});
method('deriveBits', function (algorithm, baseKey, length) { return ab(deriveBits(algorithm, baseKey, length)); });
method('wrapKey', function (format, key, wrappingKey, algorithm) { return ab(crypt(2, algorithm, wrappingKey, exported(format, key))); });
method('unwrapKey', function (format, wrapped, unwrappingKey, algorithm, keyAlgorithm, extractable, usages) {
  var raw = crypt(3, algorithm, unwrappingKey, wrapped);
  return importKey(format, format === 'jwk' ? JSON.parse(raw.toString('utf8')) : raw, keyAlgorithm, extractable, usages);
});
Object.defineProperty(SubtleCrypto.prototype, Symbol.toStringTag, { value: 'SubtleCrypto', configurable: true });
var subtle = Object.create(SubtleCrypto.prototype);
function Crypto() { throw internal.coded(TypeError, 'ERR_ILLEGAL_CONSTRUCTOR', 'Illegal constructor'); }
Object.defineProperty(Crypto.prototype, 'subtle', { get: function () { return subtle; }, enumerable: true, configurable: true });
Crypto.prototype.getRandomValues = nodeCrypto.getRandomValues; Crypto.prototype.randomUUID = function randomUUID() { return nodeCrypto.randomUUID(); };
Object.defineProperty(Crypto.prototype, Symbol.toStringTag, { value: 'Crypto', configurable: true });
exports.CryptoKey = CryptoKey; exports.SubtleCrypto = SubtleCrypto; exports.Crypto = Crypto; exports.subtle = subtle; exports.crypto = Object.create(Crypto.prototype);
