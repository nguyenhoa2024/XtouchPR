// require('tls'): TLS sockets and servers as Node 20's tls, on net.Socket and the mbedTLS sessions of ffi_jstls.c (TLS 1.2 and 1.3). XtouchPR's own code.
// Trust: with a `ca` option that list; without one the system's trust store (SecTrust on iOS). Cipher names are the library's (IANA style), not OpenSSL's.
var net = internal.require('net'), sock = internal.require('jsnet_sock'), N = sock.N, Buffer = internal.require('buffer').Buffer, coded = internal.coded, invalidType = internal.invalidType, nextTick = internal.process.nextTick;
var available = typeof N.tlsNew === 'function';
function unavailable() { return coded(Error, 'ERR_FEATURE_UNAVAILABLE_ON_PLATFORM', 'TLS is not available in this build'); }
var verifyText = { DEPTH_ZERO_SELF_SIGNED_CERT: 'self-signed certificate', SELF_SIGNED_CERT_IN_CHAIN: 'self-signed certificate in certificate chain', UNABLE_TO_VERIFY_LEAF_SIGNATURE: 'unable to verify the first certificate',
  UNABLE_TO_GET_ISSUER_CERT_LOCALLY: 'unable to get local issuer certificate', UNABLE_TO_GET_ISSUER_CERT: 'unable to get issuer certificate', CERT_HAS_EXPIRED: 'certificate has expired', CERT_NOT_YET_VALID: 'certificate is not yet valid',
  CERT_REVOKED: 'certificate revoked', CERT_UNTRUSTED: 'certificate not trusted' };
function pem(v) {
  if (v === undefined || v === null) return undefined;
  if (Array.isArray(v)) return v.map(function (x) { return pem(x && x.pem !== undefined ? x.pem : x); }).join('\n');
  if (typeof v === 'string') return v;
  if (ArrayBuffer.isView(v)) return Buffer.from(v.buffer, v.byteOffset, v.byteLength).toString('latin1');
  throw invalidType('options.key', 'of type string or an instance of Buffer, TypedArray, or DataView', v);
}
function SecureContext(options) { options = options || {}; this.cert = options.cert; this.key = options.key; this.ca = options.ca; this.passphrase = options.passphrase; Object.defineProperty(this, 'context', { value: Object.assign({}, options) }); }
function createSecureContext(options) { return new SecureContext(options); }
function month(m) { return ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1]; }
function dateText(s) { var d = +s.slice(6, 8); return month(+s.slice(4, 6)) + ' ' + (d < 10 ? ' ' + d : d) + ' ' + s.slice(8, 10) + ':' + s.slice(10, 12) + ':' + s.slice(12, 14) + ' ' + s.slice(0, 4) + ' GMT'; }
function nameObject(dn) {
  var out = Object.create(null);
  // The parts end at ', ' that has no backslash before it. No look-behind in the expression: JavaScriptCore knows it from iOS 16.4 on.
  (dn.match(/(?:[^\\,]|\\[^]|,(?! ))+/g) || []).map(function (p, i) { return i && p[0] === ' ' ? p.slice(1) : p; }).forEach(function (part) {
    var eq = part.indexOf('='); if (eq < 0) return;
    var k = part.slice(0, eq), v = part.slice(eq + 1).replace(/\\(.)/g, '$1');
    if (k in out) { if (!Array.isArray(out[k])) out[k] = [out[k]]; out[k].push(v); } else out[k] = v;
  });
  return out;
}
function colons(hex) { return hex.replace(/(..)(?=.)/g, '$1:'); }
function certificate(list) {
  if (!list) return null;
  var c = { subject: nameObject(list[0]), issuer: nameObject(list[1]), valid_from: dateText(list[2]), valid_to: dateText(list[3]), fingerprint: colons(list[5]), fingerprint256: colons(list[6]), serialNumber: list[4].replace(/^00(?=.)/, ''),
    raw: Buffer.from(list[8], 'hex'), ca: list[9] };
  if (list[7]) c.subjectaltname = list[7];
  return c;
}
// Node's rule: a name of the certificate's alternative names (or its CN when there are none) matches the host; "*." stands for one label.
function checkServerIdentity(hostname, cert) {
  var subject = cert.subject, altNames = cert.subjectaltname, dnsNames = [], ips = [], valid = false, reason = 'Unknown reason';
  hostname = '' + hostname;
  if (altNames) altNames.split(', ').forEach(function (name) { if (name.slice(0, 4) === 'DNS:') dnsNames.push(name.slice(4)); else if (name.slice(0, 11) === 'IP Address:') ips.push(name.slice(11).toLowerCase()); });
  function matches(pattern) {
    var host = hostname.toLowerCase().replace(/\.$/, ''); pattern = pattern.toLowerCase().replace(/\.$/, '');
    if (pattern === host) return true;
    if (pattern.slice(0, 2) !== '*.') return false;
    var dot = host.indexOf('.');
    return dot > 0 && host.slice(dot) === pattern.slice(1) && pattern.split('.').length > 2;
  }
  if (net.isIP(hostname)) {
    var canon = hostname.toLowerCase();
    valid = ips.some(function (ip) { return ip === canon || (net.isIPv6(canon) && ip.split(':').map(function (w) { return parseInt(w, 16); }).join(':') === expand(canon)); });
    if (!valid) reason = 'IP: ' + hostname + ' is not in the cert\'s list: ' + ips.join(', ');
  } else if (dnsNames.length > 0 || (subject && subject.CN)) {
    if (dnsNames.length > 0) { valid = dnsNames.some(matches); if (!valid) reason = 'Host: ' + hostname + '. is not in the cert\'s altnames: ' + altNames; }
    else { var cn = subject.CN; valid = Array.isArray(cn) ? cn.some(matches) : matches(cn); if (!valid) reason = 'Host: ' + hostname + '. is not cert\'s CN: ' + cn; }
  } else reason = 'Cert does not contain a DNS name';
  if (!valid) { var e = coded(Error, 'ERR_TLS_CERT_ALTNAME_INVALID', "Hostname/IP does not match certificate's altnames: " + reason); e.reason = reason; e.host = hostname; e.cert = cert; return e; }
}
function expand(ip) {
  var halves = ip.split('::'), left = halves[0] ? halves[0].split(':') : [], right = halves.length > 1 && halves[1] ? halves[1].split(':') : [];
  return (halves.length > 1 ? left.concat(new Array(8 - left.length - right.length).fill('0'), right) : left).map(function (w) { return parseInt(w, 16); }).join(':');
}

function TLSSocket(socket, opts) {
  if (!(this instanceof TLSSocket)) return new TLSSocket(socket, opts);
  var options = Object.assign({}, opts), fd;
  if (socket instanceof net.Socket) {          // an established connection is taken over: its descriptor moves here
    if (!socket._handle || socket.connecting) throw coded(Error, 'ERR_SOCKET_CLOSED', 'Socket is closed');
    fd = socket._handle.fd; socket._handle.fd = -1; socket._handle = null; this._parent = socket;
  } else if (socket && typeof socket === 'object' && options._fd === undefined && opts === undefined) options = Object.assign({}, socket);
  this._tlsOptions = options; this._tls = 0; this._secure = false; this.authorized = false; this.authorizationError = null; this.encrypted = true; this.alpnProtocol = null; this.servername = null; this._isServer = !!options.isServer;
  this.secureConnecting = true; this._newSessionPending = false;
  net.Socket.call(this, { allowHalfOpen: options.allowHalfOpen, _fd: options._fd !== undefined ? options._fd : fd, _pause: !!options.pauseOnConnect, highWaterMark: options.highWaterMark });
  if (this._handle) { var self = this; nextTick(function () { if (!self.destroyed) startTLS(self); }); }
}
Object.setPrototypeOf(TLSSocket.prototype, net.Socket.prototype); Object.setPrototypeOf(TLSSocket, net.Socket);
function sessionOptions(self) {
  var o = self._tlsOptions, ctx = o.secureContext && o.secureContext.context ? o.secureContext.context : {};
  function pick(name) { return o[name] !== undefined ? o[name] : ctx[name]; }
  var alpn = pick('ALPNProtocols'), servername = o.servername !== undefined ? o.servername : o.host;
  if (alpn && !Array.isArray(alpn)) { var list = [], b = Buffer.from(alpn.buffer, alpn.byteOffset, alpn.byteLength); for (var i = 0; i < b.length; i += b[i] + 1) list.push(b.toString('latin1', i + 1, i + 1 + b[i])); alpn = list; }
  self._verifyName = servername || undefined;
  if (!self._isServer && servername && !net.isIP(servername)) self.servername = servername;
  return { server: self._isServer, servername: self._isServer ? undefined : servername || undefined, alpn: alpn && alpn.length ? alpn.map(String) : undefined, ca: pem(pick('ca')), cert: pem(pick('cert')), key: pem(pick('key')),
    passphrase: pick('passphrase'), requestCert: !!o.requestCert, minVersion: pick('minVersion'), maxVersion: pick('maxVersion') };
}
function tlsError(text, code) {
  var e = new Error(text);
  e.code = code || (/verify failed|not trusted/i.test(text) ? 'CERT_UNTRUSTED' : /version|protocol/i.test(text) ? 'ERR_SSL_WRONG_VERSION_NUMBER' : 'ERR_SSL_PROTOCOL_ERROR'); e.library = 'SSL routines';
  return e;
}
function startTLS(self) {
  var h = self._handle, o;
  if (!available) { self.destroy(unavailable()); return; }
  try { o = sessionOptions(self); } catch (e) { self.destroy(e); return; }
  var id = N.tlsNew(h.fd, o);
  if (typeof id === 'string') { self.destroy(tlsError(id, /certificate|key|ca/.test(id) ? 'ERR_OSSL_PEM_NO_START_LINE' : undefined)); return; }
  self._tls = id; self._hasCa = o.ca !== undefined;
  var onread = h.onread, onwrite = h.onwrite;
  function step() {
    if (!self._handle || !self._tls) return;
    var r = N.tlsHandshake(id);
    if (r === -1) { h.want(true, false); return; }
    if (r === -2) { h.want(false, true); return; }
    h.onread = onread; h.onwrite = onwrite; h.want(false, false);
    if (r !== 0) {
      var err = r === 'ECONNRESET' ? (self._isServer ? sock.errnoError(-N.ECONNRESET, 'read') : Object.assign(new Error('Client network socket disconnected before secure TLS connection was established'), { code: 'ECONNRESET' })) : tlsError(r);
      if (self._isServer) { if (self.server) self.server.emit('tlsClientError', err, self); self.destroy(); }          // the server hears of it, the socket only closes
      else self.destroy(err);
      return;
    }
    established(self);
  }
  h.onread = h.onwrite = step;
  step();
}
function established(self) {
  var info = N.tlsInfo(self._tls), o = self._tlsOptions;
  self._secure = true; self.secureConnecting = false; self._info = info;
  self.alpnProtocol = info[2] || false;
  if (self._isServer) {
    if (o.requestCert) { var code = info[4] ? N.tlsVerify(self._tls, '', false) : 'UNABLE_TO_GET_ISSUER_CERT'; self.authorized = code === ''; self.authorizationError = code || null; }
    if (o.requestCert && o.rejectUnauthorized !== false && !self.authorized) {
      var er = tlsError(verifyText[self.authorizationError] || self.authorizationError, self.authorizationError);
      if (self.server) self.server.emit('tlsClientError', er, self);
      self.destroy();
      return;
    }
    self.emit('secure');
    if (self.server) self.server.emit('secureConnection', self);
  } else {
    var host = self._verifyName, verify = N.tlsVerify(self._tls, '', !self._hasCa), err = null;
    if (verify === 'UNABLE_TO_GET_ISSUER_CERT_LOCALLY' || verify === 'CERT_UNTRUSTED') {          // OpenSSL's names for "no trusted issuer", by the shape of the chain the peer sent
      var chain = peerList(self) || [], last = chain[chain.length - 1];
      var selfSigned = last && JSON.stringify(last.subject) === JSON.stringify(last.issuer);
      verify = selfSigned ? (chain.length === 1 ? 'DEPTH_ZERO_SELF_SIGNED_CERT' : 'SELF_SIGNED_CERT_IN_CHAIN') : chain.length === 1 ? 'UNABLE_TO_VERIFY_LEAF_SIGNATURE' : 'UNABLE_TO_GET_ISSUER_CERT_LOCALLY';
    }
    if (verify) err = tlsError(verifyText[verify] || verify, verify);
    else if (host) {
      var check = typeof o.checkServerIdentity === 'function' ? o.checkServerIdentity : checkServerIdentity;
      err = check(host, self.getPeerCertificate(true)) || null;
    }
    self.authorized = !err; self.authorizationError = err ? err.code || err.message : null;
    if (verify) {          // the original's one code for every chain that is not trusted; the exact reason is the cause
      self.authorizationError = 'CERTIFICATE_VERIFY_FAILED';
      err = Object.assign(Object.defineProperty(new Error('Certificate verification failed'), 'cause', { value: err, configurable: true, writable: true }), { code: 'CERTIFICATE_VERIFY_FAILED', syscall: 'connect', address: self.remoteAddress, port: self.remotePort });
    }
    if (err && o.rejectUnauthorized !== false) { self.destroy(err); return; }
    self.emit('secureConnect');
  }
  if (self.destroyed) return;
  self.emit('_secure');
}
TLSSocket.prototype._connected = function () { this.emit('connect'); this.emit('ready'); startTLS(this); };
// Nothing of the stream moves before the handshake is over.
TLSSocket.prototype._read = function (n) {
  var self = this;
  if (!this._secure) { this.once('_secure', function () { self._read(n); }); return; }
  net.Socket.prototype._read.call(this, n);
};
TLSSocket.prototype._write = function (chunk, encoding, cb) {
  var self = this;
  if (!this._secure) { this.once('_secure', function () { self._write(chunk, encoding, cb); }); return; }
  net.Socket.prototype._write.call(this, chunk, encoding, cb);
};
TLSSocket.prototype._writev = function (chunks, cb) {
  var self = this;
  if (!this._secure) { this.once('_secure', function () { self._writev(chunks, cb); }); return; }
  net.Socket.prototype._writev.call(this, chunks, cb);
};
TLSSocket.prototype._final = function (cb) {
  var self = this;
  if (!this._secure && !this.destroyed && (this.connecting || this._tls || this._handle)) { this.once('_secure', function () { self._final(cb); }); return; }
  net.Socket.prototype._final.call(this, cb);
};
TLSSocket.prototype._readBytes = function (into) {
  var r = N.tlsRead(this._tls, into);
  if (typeof r === 'string') { if (r === 'ECONNRESET') return -N.ECONNRESET; this.destroy(tlsError(r)); return null; }
  return r < 0 ? null : r;
};
TLSSocket.prototype._writeBytes = function (bytes, offset, length) {
  if (length === 0) return 0;
  var r = N.tlsWrite(this._tls, bytes, offset, length);
  if (typeof r === 'string') { if (r === 'ECONNRESET') return -N.ECONNRESET; return -N.EPIPE; }
  return r < 0 ? null : r;
};
TLSSocket.prototype._buffered = function () { return !!this._tls && N.tlsPending(this._tls); };
TLSSocket.prototype._shutdown = function (cb) { if (this._tls) N.tlsShutdown(this._tls); net.Socket.prototype._shutdown.call(this, cb); };
TLSSocket.prototype._release = function () { if (this._tls) { this._peerCache = this._peerCache || peerList(this); N.tlsFree(this._tls); this._tls = 0; } };
function peerList(self) {
  if (!self._tls || !self._secure) return null;
  var out = [], n = self._info ? self._info[4] : 0;
  for (var i = 0; i < n; i++) out.push(certificate(N.tlsPeer(self._tls, i)));
  return out;
}
TLSSocket.prototype.getPeerCertificate = function (detailed) {
  var list = this._peerCache || (this._peerCache = peerList(this));
  if (!list) return null;
  if (!list.length) return {};
  var first = Object.assign({}, list[0]);
  if (detailed) { var cur = first; for (var i = 1; i < list.length; i++) { cur.issuerCertificate = Object.assign({}, list[i]); cur = cur.issuerCertificate; } if (list.length === 1 || cur !== first) cur.issuerCertificate = cur; }
  return first;
};
TLSSocket.prototype.getCertificate = function () { if (!this._tls) return null; var c = certificate(N.tlsPeer(this._tls, -1)); return c || {}; };
TLSSocket.prototype.getPeerX509Certificate = function () { return undefined; };
TLSSocket.prototype.getProtocol = function () { return this._info ? this._info[0] : null; };
TLSSocket.prototype.getCipher = function () {
  if (!this._info) return {};
  var name = this._info[1], standard = name.replace(/^TLS1-3-/, 'TLS_').replace(/-/g, '_');
  return { name: standard, standardName: standard, version: this._info[0] === 'TLSv1.3' ? 'TLSv1.3' : 'TLSv1.2' };
};
TLSSocket.prototype.isSessionReused = function () { return false; };
TLSSocket.prototype.getSession = function () { return undefined; };
TLSSocket.prototype.getTLSTicket = function () { return undefined; };
TLSSocket.prototype.getFinished = function () { return undefined; };
TLSSocket.prototype.getPeerFinished = function () { return undefined; };
TLSSocket.prototype.getEphemeralKeyInfo = function () { return this._isServer ? null : {}; };
TLSSocket.prototype.getSharedSigalgs = function () { return []; };
TLSSocket.prototype.setServername = function (name) { if (typeof name !== 'string') throw invalidType('name', 'of type string', name); if (this._isServer) throw coded(Error, 'ERR_TLS_SNI_FROM_SERVER', 'Cannot issue SNI from a TLS server-side socket'); this._tlsOptions.servername = name; };
TLSSocket.prototype.setMaxSendFragment = function () { return false; };
TLSSocket.prototype.renegotiate = function (options, callback) { var e = coded(Error, 'ERR_TLS_RENEGOTIATION_DISABLED', 'TLS session renegotiation disabled for this socket'); if (typeof callback === 'function') nextTick(callback, e); return false; };
TLSSocket.prototype.disableRenegotiation = function () {};
TLSSocket.prototype.exportKeyingMaterial = function () { throw coded(Error, 'ERR_FEATURE_UNAVAILABLE_ON_PLATFORM', 'exportKeyingMaterial is not available in this build'); };
TLSSocket.prototype.enableTrace = function () {};

function connect() {
  var args = Array.prototype.slice.call(arguments), cb = typeof args[args.length - 1] === 'function' ? args.pop() : null, options = {};
  if (args[0] !== null && typeof args[0] === 'object') options = Object.assign({}, args[0]);
  else if (typeof args[0] === 'string' && +args[0] !== (+args[0] >>> 0)) { options = Object.assign({}, args[1]); options.path = args[0]; }
  else { var last = args[args.length - 1]; if (last !== null && typeof last === 'object') options = Object.assign({}, last); if (args[0] !== undefined) options.port = args[0]; if (typeof args[1] === 'string') options.host = args[1]; }
  if (options.rejectUnauthorized === undefined) options.rejectUnauthorized = true;
  if (!options.socket) net._checkConnect(options, arguments.length);
  if (!available) throw unavailable();
  var socket;
  if (options.socket) socket = new TLSSocket(options.socket, options);
  else {
    if (!options.host && !options.path) options.host = 'localhost';
    socket = new TLSSocket(options);
    net.Socket.prototype.connect.call(socket, options);
  }
  if (cb) socket.once('secureConnect', cb);
  if (options.timeout) socket.setTimeout(options.timeout);
  return socket;
}
function Server(options, listener) {
  if (!(this instanceof Server)) return new Server(options, listener);
  if (typeof options === 'function') { listener = options; options = {}; }
  else if (options == null || typeof options === 'object') options = Object.assign({}, options);
  else throw invalidType('options', 'of type object', options);
  if (!available) throw unavailable();
  this._tlsOptions = options;
  if (options.rejectUnauthorized === undefined) options.rejectUnauthorized = true;
  pem(options.key); pem(options.cert);
  net.Server.call(this, options);
  if (listener) this.on('secureConnection', listener);
}
Object.setPrototypeOf(Server.prototype, net.Server.prototype); Object.setPrototypeOf(Server, net.Server);
Server.prototype._makeSocket = function (fd) { return new TLSSocket(Object.assign({}, this._tlsOptions, { isServer: true, _fd: fd, allowHalfOpen: this.allowHalfOpen })); };
Server.prototype._accepted = function (s) { this.emit('connection', s); };
Server.prototype.setSecureContext = function (options) { Object.assign(this._tlsOptions, options); };
Server.prototype.addContext = function () {};
Server.prototype.getTicketKeys = function () { return Buffer.alloc(48); };
Server.prototype.setTicketKeys = function () {};
function createServer(options, listener) { return new Server(options, listener); }
function getCiphers() { if (!available) return []; return N.tlsCiphers().map(function (n) { return n.replace(/^TLS1-3-/, 'TLS_').replace(/-/g, '_').toLowerCase(); }); }
function convertALPNProtocols(protocols, out) {
  if (Array.isArray(protocols)) { var parts = []; protocols.forEach(function (p) { var b = Buffer.from(p); parts.push(Buffer.from([b.length]), b); }); out.ALPNProtocols = Buffer.concat(parts); }
  else if (ArrayBuffer.isView(protocols)) out.ALPNProtocols = Buffer.from(Buffer.from(protocols.buffer, protocols.byteOffset, protocols.byteLength));
}
module.exports = { connect: connect, createServer: createServer, createSecureContext: createSecureContext, TLSSocket: TLSSocket, Server: Server, SecureContext: SecureContext, checkServerIdentity: checkServerIdentity, getCiphers: getCiphers,
  convertALPNProtocols: convertALPNProtocols, rootCertificates: Object.freeze([]), CLIENT_RENEG_LIMIT: 3, CLIENT_RENEG_WINDOW: 600, DEFAULT_CIPHERS: getCiphers().join(':').toUpperCase(), DEFAULT_MIN_VERSION: 'TLSv1.2', DEFAULT_MAX_VERSION: 'TLSv1.3',
  DEFAULT_ECDH_CURVE: 'prime256v1:secp384r1:secp521r1', _available: available };
