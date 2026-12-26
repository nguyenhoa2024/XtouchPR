// More of require('crypto'): classic Diffie-Hellman, primes, X509Certificate, on the numbers and certificates of OpenSSL (host.more of ffi_jsrest.h). XtouchPR's own code; loaded by crypto.js.
// Texts of errors, empty keys before generateKeys and the size limits: as the original answers (asked 2026-12-26); X509Certificate: Node 20.
// One difference on purpose: getDiffieHellman('modp2') is the 1024-bit group of RFC 2409 (the original answers a prime of 1536 bits for that name, which no other program would agree with).
var host = internal.host.more, C = internal.crypto, Buffer = internal.require('buffer').Buffer, coded = internal.coded, invalidType = internal.invalidType, nextTick = internal.process.nextTick, take = C.take;
var groups = { modp1: 1, modp2: 2, modp5: 5, modp14: 14, modp15: 15, modp16: 16, modp17: 17, modp18: 18 }, kDH = Symbol('kDH');
function u8(v) { return v instanceof Uint8Array ? v : ArrayBuffer.isView(v) ? new Uint8Array(v.buffer, v.byteOffset, v.byteLength) : new Uint8Array(v); }
function out(b, encoding) { return encoding && encoding !== 'buffer' ? b.toString(encoding) : b; }
function trim(b) { var i = 0; while (i < b.length && b[i] === 0) i++; return Buffer.from(b.subarray(i)); }
function big(b) { var h = Buffer.from(b).toString('hex'); return h ? BigInt('0x' + h) : BigInt(0); }
function small(n) { var h = n.toString(16); return Buffer.from(h.length & 1 ? '0' + h : h, 'hex'); }
function data(v, encoding, message) {
  if (typeof v === 'string') return trim(Buffer.from(v, encoding && encoding !== 'buffer' ? encoding : 'utf8'));
  if (ArrayBuffer.isView(v) || v instanceof ArrayBuffer) return trim(u8(v));
  throw new Error(message);
}
function isPrime(bytes, checks) { var r = host.bn_is_prime(bytes, checks || 0); if (typeof r !== 'number') throw C.osslError(r); return r === 1; }
// What DH_check of OpenSSL 3 says.
function verify(p, g) {
  var n = big(p), code = 0, one = BigInt(1), v = big(g);
  if (v <= one || v >= n - one) code |= 8;
  if (!isPrime(p)) code |= 1; else if (!isPrime(small((n - one) / BigInt(2)))) code |= 2;
  return code;
}
function make(self, p, g, fixed) { Object.defineProperty(self, kDH, { value: { p: p, g: g, pub: Buffer.alloc(0), priv: Buffer.alloc(0), code: fixed ? 0 : undefined } }); self._keysGenerated = false; }
function DiffieHellman(sizeOrKey, keyEncoding, generator, genEncoding) {
  if (!(this instanceof DiffieHellman)) return new DiffieHellman(sizeOrKey, keyEncoding, generator, genEncoding);
  C.need();
  if (keyEncoding && typeof keyEncoding !== 'string') { genEncoding = generator; generator = keyEncoding; keyEncoding = undefined; }
  else if (typeof keyEncoding === 'string' && !Buffer.isEncoding(keyEncoding) && keyEncoding !== 'buffer') { genEncoding = generator; generator = keyEncoding; keyEncoding = undefined; }
  var failed = 'Failed to create DH parameters', g = generator === undefined || generator === null ? Buffer.from([2]) : typeof generator === 'number' ? small(BigInt(generator)) : data(generator, genEncoding, failed);
  if (typeof sizeOrKey === 'number') {
    if (!(sizeOrKey >= 512 && sizeOrKey <= 8192)) throw new Error('Prime length must be between 512 and 8192');
    var v = Number(big(g)), step = v === 2 ? [24, 23] : v === 5 ? [60, 59] : [12, 11];      // as OpenSSL looks for a prime the generator suits
    make(this, take(host.bn_prime(sizeOrKey, 1, Buffer.from([step[0]]), Buffer.from([step[1]]))), g, true);
    return;
  }
  var p = data(sizeOrKey, keyEncoding, failed);
  if (!p.length || !g.length) throw new Error(failed);
  make(this, p, g, false);
}
var proto = DiffieHellman.prototype;
proto.generateKeys = function generateKeys(encoding) {
  var s = this[kDH];
  if (!s.priv.length) {                                                    // as many bits as the prime has, less one
    var bits = big(s.p).toString(2).length - 1, b = Buffer.alloc(Math.ceil(bits / 8)), top = (bits - 1) % 8;
    host.random(b);
    b[0] = (b[0] & ((2 << top) - 1)) | (1 << top); s.priv = b;
  }
  s.pub = take(host.bn_modexp(s.g, s.priv, s.p)); this._keysGenerated = true;
  return out(s.pub, encoding);
};
proto.computeSecret = function computeSecret(otherPublicKey, inputEncoding, outputEncoding) {
  var s = this[kDH], failed = 'Failed to compute DH secret', other = data(otherPublicKey, inputEncoding, failed), n = big(other), one = BigInt(1);
  if (!s.priv.length || n <= one || n >= big(s.p) - one) throw new Error(failed);
  var r = take(host.bn_modexp(other, s.priv, s.p)), full = Buffer.alloc(s.p.length);
  full.set(r, full.length - r.length);
  return out(full, outputEncoding);
};
proto.getPrime = function getPrime(encoding) { return out(Buffer.from(this[kDH].p), encoding); };
proto.getGenerator = function getGenerator(encoding) { return out(Buffer.from(this[kDH].g), encoding); };
proto.getPublicKey = function getPublicKey(encoding) { return out(Buffer.from(this[kDH].pub), encoding); };
proto.getPrivateKey = function getPrivateKey(encoding) { return out(Buffer.from(this[kDH].priv), encoding); };
proto.setPublicKey = function setPublicKey(key, encoding) { this[kDH].pub = data(key, encoding, 'Failed to set DH public key'); return this; };
proto.setPrivateKey = function setPrivateKey(key, encoding) { this[kDH].priv = data(key, encoding, 'Failed to set DH private key'); return this; };
Object.defineProperty(proto, 'verifyError', { get: function () { var s = this[kDH]; if (s.code === undefined) s.code = verify(s.p, s.g); return s.code; }, enumerable: true, configurable: true });
exports.DiffieHellman = DiffieHellman;
exports.createDiffieHellman = function createDiffieHellman(sizeOrKey, keyEncoding, generator, genEncoding) { return new DiffieHellman(sizeOrKey, keyEncoding, generator, genEncoding); };
exports.getDiffieHellman = function getDiffieHellman(groupName) {
  C.need();
  var name = groupName.toLowerCase(), self = Object.create(proto);
  if (!Object.prototype.hasOwnProperty.call(groups, name)) throw new Error('Unknown DH group: ' + groupName);
  make(self, take(host.bn_group(groups[name])), Buffer.from([2]), true);
  return self;
};
exports.createDiffieHellmanGroup = exports.getDiffieHellman;                // Node's other name; the original has it not
exports.DiffieHellmanGroup = function DiffieHellmanGroup(name) { return exports.getDiffieHellman(name); };

// ---- primes
function candidate(v) {
  if (typeof v === 'bigint' || (typeof v === 'number' && Number.isInteger(v))) { if (v < 0) throw internal.outOfRange('candidate', '>= 0', v); return small(BigInt(v)); }
  if (ArrayBuffer.isView(v) || v instanceof ArrayBuffer) return trim(u8(v));
  throw new TypeError('candidate must be ArrayBuffer, TypedArray, number, or bigint');
}
function checksOf(o) { var n = o && o.checks; if (n === undefined) return 0; if (typeof n !== 'number') throw invalidType('options.checks', 'of type number', n); return n; }
exports.checkPrimeSync = function checkPrimeSync(value, options) { C.need(); return isPrime(candidate(value), checksOf(options)); };
function later(run, callback) { var r; try { r = run(); } catch (e) { nextTick(callback, e); return; } nextTick(callback, null, r); }
exports.checkPrime = function checkPrime(value, options, callback) {
  if (typeof options === 'function') { callback = options; options = undefined; }
  if (typeof callback !== 'function') throw invalidType('callback', 'of type function', callback);
  C.need();
  var c = candidate(value), n = checksOf(options);
  later(function () { return isPrime(c, n); }, callback);
};
function primeOf(size, options) {
  C.need();
  if (!(typeof size === 'number' && Number.isInteger(size) && size >= 1 && size <= 4096)) throw new RangeError('size must be between 1 and 4096 bits');
  var o = options || {}, add = o.add === undefined ? null : candidate(o.add), rem = o.rem === undefined ? null : candidate(o.rem);
  if (add && big(add) >> BigInt(size)) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'invalid options.add');
  if (rem && (!add || big(add) <= big(rem))) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'invalid options.rem');
  if (size === 1 || (size < 3 && o.safe)) throw C.osslError('error:0180007F:bignum routines::bits too small');
  var r = take(host.bn_prime(size, o.safe ? 1 : 0, add, rem));
  return function () { if (o.bigint) return big(r); var full = Buffer.alloc(Math.ceil(size / 8)); full.set(r, full.length - r.length); return full; };
}
exports.generatePrimeSync = function generatePrimeSync(size, options) { return primeOf(size, options)(); };
exports.generatePrime = function generatePrime(size, options, callback) {
  if (typeof options === 'function') { callback = options; options = undefined; }
  if (typeof callback !== 'function') throw invalidType('callback', 'of type function', callback);
  later(primeOf(size, options), callback);
};

// ---- certificates
var kCert = Symbol('kCert');
function X509Certificate(buffer) {
  if (!(this instanceof X509Certificate)) throw new TypeError("Class constructor X509Certificate cannot be invoked without 'new'");
  C.need();
  if (typeof buffer === 'string') buffer = Buffer.from(buffer);
  if (!ArrayBuffer.isView(buffer)) throw invalidType('buffer', 'of type string or an instance of Buffer, TypedArray, or DataView', buffer);
  var der, info;
  try { der = take(host.x5_parse(u8(buffer))); info = host.x5_info(der); } catch (e) { info = null; }
  if (!Array.isArray(info)) throw new Error('Invalid X.509 certificate');          // the original's words, without a code
  Object.defineProperty(this, kCert, { value: { der: der, info: info } });
}
var X = X509Certificate.prototype;
function field(name, get) { Object.defineProperty(X, name, { get: function () { return get.call(this, this[kCert].der, this[kCert].info); }, enumerable: true, configurable: true }); }
function print(der, name) { return C.hashOnce(name, der).toString('hex').toUpperCase().replace(/..(?!$)/g, '$&:'); }
// The original's form of a name: the last part first, commas between them (Node: one line per part, the first first).
function oneLine(text) { return text ? text.split('\n').reverse().join(',') : undefined; }
field('subject', function (d, i) { return oneLine(i[0]); }); field('issuer', function (d, i) { return oneLine(i[1]); });
field('subjectAltName', function (d, i) { return i[2] || undefined; }); field('infoAccess', function (d, i) { return i[3] || ''; });
field('validFrom', function (d, i) { return i[4]; }); field('validTo', function (d, i) { return i[5]; }); field('serialNumber', function (d, i) { return i[6].replace(/\\\n/g, ''); });
field('validFromDate', function (d, i) { return new Date(i[4]); }); field('validToDate', function (d, i) { return new Date(i[5]); });
field('ca', function (d, i) { return i[7] === 1; }); field('keyUsage', function (d, i) { return i[8] ? i[8].split(' ') : []; });
field('fingerprint', function (d) { return print(d, 'sha1'); }); field('fingerprint256', function (d) { return print(d, 'sha256'); }); field('fingerprint512', function (d) { return print(d, 'sha512'); });
field('raw', function (d) { return Buffer.from(d); }); field('publicKey', function () { return internal.require('crypto').createPublicKey(this.toString()); });
X.toString = function toString() { return '-----BEGIN CERTIFICATE-----\n' + this[kCert].der.toString('base64').replace(/.{1,64}/g, '$&\n') + '-----END CERTIFICATE-----\n'; };
X.toJSON = function toJSON() { return this.toString(); };
function checkFlags(o) {                                                    // X509_CHECK_FLAG_*
  if (o === undefined || o === null) return 0;
  return (o.subject === 'always' ? 1 : o.subject === 'never' ? 0x20 : 0) | (o.wildcards === false ? 2 : 0) | (o.partialWildcards === false ? 4 : 0) | (o.multiLabelWildcards ? 8 : 0) | (o.singleLabelSubdomains ? 0x10 : 0);
}
[['checkHost', 'host', 'name'], ['checkEmail', 'email', 'email'], ['checkIP', 'ip', 'ip']].forEach(function (d) {
  X[d[0]] = { f: function (text, options) {
    if (typeof text !== 'string') throw invalidType(d[2], 'of type string', text);
    return host.x5_check(this[kCert].der, d[1], text, checkFlags(options)) === 1 ? text : undefined;
  } }.f;
  Object.defineProperty(X[d[0]], 'name', { value: d[0] });
});
X.checkIssued = function checkIssued(otherCert) {
  if (!(otherCert instanceof X509Certificate)) throw invalidType('otherCert', 'an instance of X509Certificate', otherCert);
  return host.x5_check(this[kCert].der, 'issuer', otherCert[kCert].der) === 1;
};
function keyArg(key, name, type) {
  if (!(key instanceof C.KeyObject)) throw invalidType(name, 'an instance of KeyObject', key);
  if (key.type !== type) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument '" + name + "' is invalid. Received " + internal.require('util').inspect(key));
  return (type === 'private' ? internal.require('crypto').createPublicKey(key) : key).export({ type: 'spki', format: 'der' });
}
X.verify = function verify(publicKey) { return host.x5_check(this[kCert].der, 'verify', keyArg(publicKey, 'publicKey', 'public')) === 1; };
X.checkPrivateKey = function checkPrivateKey(privateKey) { return keyArg(privateKey, 'privateKey', 'private').equals(this.publicKey.export({ type: 'spki', format: 'der' })); };
X.toLegacyObject = function toLegacyObject() { return { subject: this.subject, issuer: this.issuer, subjectaltname: this.subjectAltName, infoAccess: this.infoAccess, ca: this.ca, valid_from: this.validFrom, valid_to: this.validTo,
  fingerprint: this.fingerprint, fingerprint256: this.fingerprint256, fingerprint512: this.fingerprint512, ext_key_usage: this.keyUsage, serialNumber: this.serialNumber, raw: this.raw }; };
exports.X509Certificate = X509Certificate;
exports.secureHeapUsed = function secureHeapUsed() { return { total: 0, used: 0, utilization: 0, min: 0 }; };      // Node's; there is no secure heap
exports.setFips = function setFips(on) { if (on) throw coded(Error, 'ERR_CRYPTO_FIPS_UNAVAILABLE', 'Cannot set FIPS mode in a non-FIPS build.'); };
