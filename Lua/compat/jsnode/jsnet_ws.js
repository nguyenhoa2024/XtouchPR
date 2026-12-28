// WebSocket and WebSocketServer of jscore contexts: the member names are those the original engine showed on its objects (an API of the kind of the npm package "ws": events with on(),
// Buffers, ping/pong/terminate), the protocol is RFC 6455 (version 13, no extensions), the transport http.js/https.js. XtouchPR's own code.
var EE = internal.require('events').EventEmitter, Buffer = internal.require('buffer').Buffer, urlModule = internal.require('url'), nextTick = internal.process.nextTick, timers = internal.timers;
var GUID = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11', states = ['CONNECTING', 'OPEN', 'CLOSING', 'CLOSED'], EMPTY = Buffer.alloc(0), closeTimeout = 30000;

function sha1(bytes) {
  var h = [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0], n = bytes.length, total = ((n + 8) >> 6) + 1, m = new Uint8Array(total * 64), w = new Int32Array(80), view = new DataView(m.buffer);
  m.set(bytes); m[n] = 0x80; view.setUint32(m.length - 8, Math.floor(n / 0x20000000)); view.setUint32(m.length - 4, (n << 3) >>> 0);
  for (var blk = 0; blk < m.length; blk += 64) {
    for (var i = 0; i < 16; i++) w[i] = view.getInt32(blk + i * 4);
    for (i = 16; i < 80; i++) { var x = w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16]; w[i] = (x << 1) | (x >>> 31); }
    var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4];
    for (i = 0; i < 80; i++) {
      var f = i < 20 ? ((b & c) | (~b & d)) + 0x5a827999 : i < 40 ? (b ^ c ^ d) + 0x6ed9eba1 : i < 60 ? ((b & c) | (b & d) | (c & d)) + 0x8f1bbcdc : (b ^ c ^ d) + 0xca62c1d6;
      var t = (((a << 5) | (a >>> 27)) + f + e + w[i]) | 0;
      e = d; d = c; c = (b << 30) | (b >>> 2); b = a; a = t;
    }
    h[0] = (h[0] + a) | 0; h[1] = (h[1] + b) | 0; h[2] = (h[2] + c) | 0; h[3] = (h[3] + d) | 0; h[4] = (h[4] + e) | 0;
  }
  var out = Buffer.alloc(20);
  for (i = 0; i < 5; i++) out.writeInt32BE(h[i], i * 4);
  return out;
}
function acceptKey(key) { return sha1(Buffer.from(key + GUID, 'latin1')).toString('base64'); }
function randomBytes(n) {
  var out = Buffer.alloc(n), c = globalThis.crypto;
  if (c && typeof c.getRandomValues === 'function') { try { c.getRandomValues(out); return out; } catch (e) {} }
  for (var i = 0; i < n; i++) out[i] = Math.floor(Math.random() * 256);
  return out;
}
function validUtf8(b) {
  for (var i = 0, n = b.length; i < n;) {
    var c = b[i];
    if (c < 0x80) i++;
    else if (c >= 0xc2 && c <= 0xdf) { if (i + 1 >= n || (b[i + 1] & 0xc0) !== 0x80) return false; i += 2; }
    else if (c >= 0xe0 && c <= 0xef) { if (i + 2 >= n || (b[i + 1] & 0xc0) !== 0x80 || (b[i + 2] & 0xc0) !== 0x80 || (c === 0xe0 && b[i + 1] < 0xa0) || (c === 0xed && b[i + 1] > 0x9f)) return false; i += 3; }
    else if (c >= 0xf0 && c <= 0xf4) { if (i + 3 >= n || (b[i + 1] & 0xc0) !== 0x80 || (b[i + 2] & 0xc0) !== 0x80 || (b[i + 3] & 0xc0) !== 0x80 || (c === 0xf0 && b[i + 1] < 0x90) || (c === 0xf4 && b[i + 1] > 0x8f)) return false; i += 4; }
    else return false;
  }
  return true;
}
function validStatus(code) { return (code >= 1000 && code <= 1014 && code !== 1004 && code !== 1005 && code !== 1006) || (code >= 3000 && code <= 4999); }
function toBuffer(data) {
  if (Buffer.isBuffer(data)) return data;
  if (data instanceof ArrayBuffer) return Buffer.from(data);
  if (ArrayBuffer.isView(data)) return Buffer.from(data.buffer, data.byteOffset, data.byteLength);
  return Buffer.from(typeof data === 'number' ? String(data) : data);
}
function frame(opcode, payload, masked, fin) {
  var n = payload.length, head = n < 126 ? 2 : n < 65536 ? 4 : 10, out = Buffer.alloc(head + (masked ? 4 : 0) + n);
  out[0] = (fin === false ? 0 : 0x80) | opcode;
  if (n < 126) out[1] = n; else if (n < 65536) { out[1] = 126; out.writeUInt16BE(n, 2); } else { out[1] = 127; out.writeUInt32BE(Math.floor(n / 4294967296), 2); out.writeUInt32BE(n >>> 0, 6); }
  if (masked) {
    var mask = randomBytes(4); out[1] |= 0x80; mask.copy(out, head);
    for (var i = 0, at = head + 4; i < n; i++) out[at + i] = payload[i] ^ mask[i & 3];
  } else payload.copy(out, head);
  return out;
}
function protocolError(Base, message, status, code) { var e = new Base('Invalid WebSocket frame: ' + message); e.code = code; e.statusCode = status; return e; }

// ---- the receiving side: bytes in; onMessage(data, isBinary), onPing, onPong, onClose(code, reason), onError(err)
function Receiver(isServer, maxPayload) { this.isServer = isServer; this.max = maxPayload; this.buf = EMPTY; this.parts = []; this.partsLength = 0; this.opcode = 0; this.dead = false; this.paused = false; }
Receiver.prototype.add = function (data) {
  if (this.dead) return;
  this.buf = this.buf.length ? Buffer.concat([this.buf, data]) : data;
  this.run();
};
Receiver.prototype.run = function () {
  var buf = this.buf, at = 0;
  while (!this.dead && !this.paused) {
    if (buf.length - at < 2) break;
    var b0 = buf[at], b1 = buf[at + 1], fin = !!(b0 & 0x80), opcode = b0 & 15, masked = !!(b1 & 0x80), len = b1 & 127, head = 2;
    if (b0 & 0x70) return this.fail(protocolError(RangeError, 'RSV1 must be clear', 1002, b0 & 0x40 ? 'WS_ERR_UNEXPECTED_RSV_1' : 'WS_ERR_UNEXPECTED_RSV_2_3'));
    if (opcode > 2 && opcode < 8 || opcode > 10) return this.fail(protocolError(RangeError, 'invalid opcode ' + opcode, 1002, 'WS_ERR_INVALID_OPCODE'));
    if (opcode >= 8) {
      if (!fin) return this.fail(protocolError(RangeError, 'FIN must be set', 1002, 'WS_ERR_EXPECTED_FIN'));
      if (len > 125 || (opcode === 8 && len === 1)) return this.fail(protocolError(RangeError, 'invalid payload length ' + len, 1002, 'WS_ERR_INVALID_CONTROL_PAYLOAD_LENGTH'));
    } else if (opcode === 0 && !this.opcode) return this.fail(protocolError(RangeError, 'invalid opcode 0', 1002, 'WS_ERR_INVALID_OPCODE'));
    else if (opcode !== 0 && this.opcode) return this.fail(protocolError(RangeError, 'invalid opcode ' + opcode, 1002, 'WS_ERR_INVALID_OPCODE'));
    if (this.isServer && !masked) return this.fail(protocolError(RangeError, 'MASK must be set', 1002, 'WS_ERR_EXPECTED_MASK'));
    if (!this.isServer && masked) return this.fail(protocolError(RangeError, 'MASK must be clear', 1002, 'WS_ERR_UNEXPECTED_MASK'));
    if (len === 126) { if (buf.length - at < 4) break; len = buf.readUInt16BE(at + 2); head = 4; }
    else if (len === 127) {
      if (buf.length - at < 10) break;
      var hi = buf.readUInt32BE(at + 2);
      if (hi > 0x1fffff) return this.fail(protocolError(RangeError, 'Unsupported WebSocket frame: payload length > 2^53 - 1', 1009, 'WS_ERR_UNSUPPORTED_DATA_PAYLOAD_LENGTH'));
      len = hi * 4294967296 + buf.readUInt32BE(at + 6); head = 10;
    }
    if (opcode < 8 && this.max > 0 && this.partsLength + len > this.max) { var big = new RangeError('Max payload size exceeded'); big.code = 'WS_ERR_UNSUPPORTED_MESSAGE_LENGTH'; big.statusCode = 1009; return this.fail(big); }
    var need = head + (masked ? 4 : 0) + len;
    if (buf.length - at < need) break;
    var payload = buf.subarray(at + head + (masked ? 4 : 0), at + need);
    if (masked) { var mask = buf.subarray(at + head, at + head + 4), plain = Buffer.alloc(len); for (var i = 0; i < len; i++) plain[i] = payload[i] ^ mask[i & 3]; payload = plain; }
    else payload = Buffer.from(payload);
    at += need;
    if (opcode === 9) this.onPing(payload);
    else if (opcode === 10) this.onPong(payload);
    else if (opcode === 8) {
      if (len === 0) { this.dead = true; this.onClose(1005, EMPTY); }
      else {
        var code = payload.readUInt16BE(0), reason = payload.subarray(2);
        if (!validStatus(code)) return this.fail(protocolError(RangeError, 'invalid status code ' + code, 1002, 'WS_ERR_INVALID_CLOSE_CODE'));
        if (!validUtf8(reason)) return this.fail(protocolError(Error, 'invalid UTF-8 sequence', 1007, 'WS_ERR_INVALID_UTF8'));
        this.dead = true; this.onClose(code, reason);
      }
    } else {
      if (opcode) this.opcode = opcode;
      this.parts.push(payload); this.partsLength += len;
      if (fin) {
        var whole = this.parts.length === 1 ? this.parts[0] : Buffer.concat(this.parts, this.partsLength), binary = this.opcode === 2;
        this.parts = []; this.partsLength = 0; this.opcode = 0;
        if (!binary && !validUtf8(whole)) return this.fail(protocolError(Error, 'invalid UTF-8 sequence', 1007, 'WS_ERR_INVALID_UTF8'));
        this.onMessage(whole, binary);
      }
    }
  }
  this.buf = at >= buf.length ? EMPTY : at ? Buffer.from(buf.subarray(at)) : buf;
};
Receiver.prototype.fail = function (e) { this.dead = true; this.buf = EMPTY; this.onError(e); };

// ---- WebSocket
function WebSocket(address, protocols, options) {
  if (!(this instanceof WebSocket)) throw new TypeError("Class constructor WebSocket cannot be invoked without 'new'");
  if (address === undefined) throw new Error('WebSocket: url required');
  EE.call(this);
  this.readyState = 0; this.url = ''; this.protocol = ''; this.extensions = ''; this.binaryType = 'nodebuffer'; this.bufferedAmount = 0; this.isPaused = false;
  var hidden = { socket: null, receiver: null, isServer: false, closeFrameSent: false, closeFrameReceived: false, closeCode: 1006, closeMessage: EMPTY, closeTimer: null, req: null, errorEmitted: false, handlers: Object.create(null) };
  Object.defineProperty(this, '_ws', { value: hidden });
  if (address !== null && address !== undefined) {
    if (protocols === undefined) protocols = [];
    else if (!Array.isArray(protocols)) { if (typeof protocols === 'object' && protocols !== null) { options = protocols; protocols = []; } else protocols = [protocols]; }
    connectClient(this, address, protocols, options || {});
  } else hidden.isServer = true;
}
Object.setPrototypeOf(WebSocket.prototype, EE.prototype); Object.setPrototypeOf(WebSocket, EE);
states.forEach(function (n, i) { Object.defineProperty(WebSocket, n, { value: i, enumerable: true }); Object.defineProperty(WebSocket.prototype, n, { value: i, enumerable: true }); });
['open', 'message', 'close', 'error'].forEach(function (type) {
  Object.defineProperty(WebSocket.prototype, 'on' + type, { enumerable: true, configurable: true,
    get: function () { return this._ws.handlers[type] || null; },
    set: function (fn) { var old = this._ws.handlers[type]; if (old) { this.removeEventListener(type, old); delete this._ws.handlers[type]; } if (typeof fn === 'function') { this._ws.handlers[type] = fn; this.addEventListener(type, fn); } } });
});
// Listeners of the browser kind sit on the same emitter as on() listeners. The original gives them no event but the bare values: the text or the bytes of a message, the code and the reason of a close.
// Scripts from the browser world read ev.data and ev.code: while the listener runs, the bare value answers to these names too.
function lend(value, ev, work) {
  if (typeof value === 'object' && value !== null) { Object.keys(ev).forEach(function (k) { if (!(k in value)) Object.defineProperty(value, k, { value: ev[k], configurable: true, writable: true }); }); return work(); }
  var proto = Object.getPrototypeOf(Object(value)), names = Object.keys(ev).filter(function (k) { return !(k in proto); });
  names.forEach(function (k) { Object.defineProperty(proto, k, { configurable: true, get: function () { return this.valueOf() === value ? ev[k] : undefined; } }); });
  try { return work(); } finally { names.forEach(function (k) { delete proto[k]; }); }
}
WebSocket.prototype.addEventListener = function (type, listener, options) {
  var self = this, wrapper;
  if (typeof listener !== 'function' && !(listener && typeof listener.handleEvent === 'function')) return;
  if (this.listeners(type).some(function (l) { return l._wsListener === listener; })) return;
  function call() { if (options && options.once) self.removeListener(type, wrapper); if (typeof listener === 'function') listener.apply(self, arguments); else listener.handleEvent.apply(listener, arguments); }
  if (type === 'message') wrapper = function (data, isBinary) { var v = isBinary ? convert(self, data) : data; lend(v, { type: 'message', target: self, data: v }, function () { call(v, isBinary); }); };
  else if (type === 'close') wrapper = function (code, reason) { lend(code, { type: 'close', target: self, code: code, reason: reason.toString(), wasClean: self._ws.closeFrameReceived && self._ws.closeFrameSent }, function () { call(code, reason); }); };
  else if (type === 'error') wrapper = function (error) { call({ type: 'error', target: self, error: error, message: error.message }); };
  else if (type === 'open') wrapper = function () { call({ type: 'open', target: self }); };
  else return;
  wrapper._wsListener = listener;
  this.on(type, wrapper);
};
WebSocket.prototype.removeEventListener = function (type, listener) {
  var list = this.listeners(type);
  for (var i = 0; i < list.length; i++) if (list[i]._wsListener === listener) { this.removeListener(type, list[i]); break; }
};
function convert(ws, data) { return ws.binaryType === 'arraybuffer' ? data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength) : ws.binaryType === 'fragments' ? [data] : data; }
function notOpen(ws) { return new Error('WebSocket is not open: readyState ' + ws.readyState + ' (' + states[ws.readyState] + ')'); }
function write(ws, bytes, cb) {
  var socket = ws._ws.socket;
  ws.bufferedAmount += bytes.length;
  socket.write(bytes, function (err) { ws.bufferedAmount = Math.max(0, ws.bufferedAmount - bytes.length); if (typeof cb === 'function') cb(err); });
}
WebSocket.prototype.send = function (data, options, cb) {
  if (this.readyState === 0) throw new Error('WebSocket is not open: readyState 0 (CONNECTING)');
  if (typeof options === 'function') { cb = options; options = {}; }
  if (this.readyState !== 1) { var err = notOpen(this); if (typeof cb === 'function') nextTick(cb, err); return; }
  options = options || {};
  var binary = options.binary !== undefined ? !!options.binary : typeof data !== 'string' && typeof data !== 'number', fin = options.fin !== false, h = this._ws, opcode = h.fragmenting ? 0 : binary ? 2 : 1;
  h.fragmenting = !fin;
  write(this, frame(opcode, toBuffer(data === undefined || data === null ? '' : data), options.mask !== undefined ? !!options.mask : !h.isServer, fin), cb);
};
['ping', 'pong'].forEach(function (name, i) {
  WebSocket.prototype[name] = function (data, mask, cb) {
    if (this.readyState === 0) throw new Error('WebSocket is not open: readyState 0 (CONNECTING)');
    if (typeof data === 'function') { cb = data; data = mask = undefined; } else if (typeof mask === 'function') { cb = mask; mask = undefined; }
    if (this.readyState !== 1) { var err = notOpen(this); if (typeof cb === 'function') nextTick(cb, err); return; }
    var payload = toBuffer(data === undefined || data === null ? '' : data);
    if (payload.length > 125) throw new RangeError('The data size must not be greater than 125 bytes');
    write(this, frame(9 + i, payload, mask !== undefined ? !!mask : !this._ws.isServer), cb);
  };
});
WebSocket.prototype.close = function (code, reason) {
  var h = this._ws, self = this;
  if (this.readyState === 3) return;
  if (this.readyState === 0) { abortHandshake(this, 'WebSocket was closed before the connection was established'); return; }
  if (this.readyState === 2) { if (h.closeFrameSent && (h.closeFrameReceived || h.receiverFailed)) h.socket.end(); return; }
  var payload = EMPTY;
  if (code !== undefined) {
    if (typeof code !== 'number' || !validStatus(code)) throw new TypeError('First argument must be a valid error code number');
    var text = reason === undefined || reason === null ? EMPTY : toBuffer(reason);
    if (text.length > 123) throw new RangeError('The message must not be greater than 123 bytes');
    payload = Buffer.alloc(2 + text.length); payload.writeUInt16BE(code, 0); text.copy(payload, 2);
  }
  this.readyState = 2;
  write(this, frame(8, payload, !h.isServer), function (err) {
    if (err) return;
    h.closeFrameSent = true;
    if (h.closeFrameReceived || h.receiverFailed) h.socket.end();
  });
  h.closeTimer = timers.setTimeout(function () { if (h.socket) h.socket.destroy(); }, closeTimeout);
};
WebSocket.prototype.terminate = function () {
  var h = this._ws;
  if (this.readyState === 3) return;
  if (this.readyState === 0) { abortHandshake(this, 'WebSocket was closed before the connection was established'); return; }
  if (h.socket) { this.readyState = 2; h.socket.destroy(); }
};
WebSocket.prototype.pause = function () { if (this.readyState === 0 || this.readyState === 3) return; this.isPaused = true; this._ws.socket.pause(); };
WebSocket.prototype.resume = function () { if (this.readyState === 0 || this.readyState === 3) return; this.isPaused = false; this._ws.socket.resume(); };
// The connection is there: frames flow.
function attach(ws, socket, head, maxPayload) {
  var h = ws._ws, receiver = new Receiver(h.isServer, maxPayload);
  h.socket = socket; h.receiver = receiver;
  receiver.onMessage = function (data, isBinary) { ws.emit('message', isBinary ? data : data.toString(), isBinary); };          // text is a string, as in the original (the ws package gives a Buffer)
  receiver.onPing = function (data) { if (ws.readyState === 1) ws.pong(data, !h.isServer, function () {}); ws.emit('ping', data); };
  receiver.onPong = function (data) { ws.emit('pong', data); };
  receiver.onClose = function (code, reason) {
    h.closeFrameReceived = true; h.closeMessage = reason; h.closeCode = code;
    if (code === 1005) ws.close(); else ws.close(code, reason);
  };
  receiver.onError = function (err) {
    h.receiverFailed = true;
    if (ws.readyState === 1) { try { ws.close(err.statusCode); } catch (e) { socket.destroy(); } } else if (ws.readyState === 2 && h.closeFrameSent) socket.end();
    ws.emit('error', err);
  };
  socket.setTimeout(0);
  if (typeof socket.setNoDelay === 'function') socket.setNoDelay(true);
  function onData(d) { receiver.add(d); }
  function onEnd() { ws.readyState = 2; socket.end(); }
  function onError() { socket.removeListener('error', onError); socket.on('error', function () {}); if (ws.readyState !== 3) { ws.readyState = 2; socket.destroy(); } }
  function onClose() {
    socket.removeListener('data', onData); socket.removeListener('end', onEnd);
    if (h.closeTimer) { timers.clearTimeout(h.closeTimer); h.closeTimer = null; }
    ws.readyState = 3; h.socket = null;
    if (h.server) h.server.clients.delete(ws);
    ws.emit('close', h.closeCode, h.closeMessage);
  }
  socket.on('data', onData); socket.on('end', onEnd); socket.on('error', onError); socket.on('close', onClose);
  ws.readyState = 1;
  if (head && head.length) socket.unshift ? nextTick(function () { receiver.add(head); }) : receiver.add(head);
  socket.resume();
}
function failWith(ws, err, reason) { ws.readyState = 2; ws.emit('error', err); ws.readyState = 3; ws.emit('close', 1006, reason ? Buffer.from(reason) : EMPTY); }
// A connection that was refused: the original's text, which is the reason of the 'close' event too.
function noConnection(err) { if (err.code === 'ECONNREFUSED') { err.message = 'The operation couldn\u2019t be completed. Connection refused'; return err.message; } }
function abortHandshake(ws, message) {
  var h = ws._ws, err = new Error(message);
  ws.readyState = 2;
  if (h.req) { var req = h.req; h.req = null; req.removeAllListeners('error'); req.on('error', function () {}); req.destroy(); nextTick(failWith, ws, err); }
  else nextTick(failWith, ws, err);
}
var subprotocolRe = /^[!#$%&'*+\-.0-9A-Z^_`|a-z~]+$/;
function connectClient(ws, address, protocols, options) {
  var u, h = ws._ws;
  if (address instanceof urlModule.URL) u = address;
  else { try { u = new urlModule.URL(String(address)); } catch (e) { throw new SyntaxError('Invalid URL: ' + address); } }
  if (u.protocol === 'http:') u.protocol = 'ws:'; else if (u.protocol === 'https:') u.protocol = 'wss:';
  ws.url = u.href;
  var secure = u.protocol === 'wss:', unix = u.protocol === 'ws+unix:';
  if (u.protocol !== 'ws:' && !secure && !unix) throw new SyntaxError('The URL\'s protocol must be one of "ws:", "wss:", "http:", "https", or "ws+unix:"');
  if (unix && !u.pathname) throw new SyntaxError("The URL's pathname is empty");
  if (u.hash) throw new SyntaxError('The URL contains a fragment identifier');
  var seen = Object.create(null);
  protocols.forEach(function (p) { if (typeof p !== 'string' || !subprotocolRe.test(p) || seen[p]) throw new SyntaxError('An invalid or duplicated subprotocol was specified'); seen[p] = true; });
  var key = randomBytes(16).toString('base64'), mod = internal.require(secure ? 'https' : 'http'), headers = Object.assign({}, options.headers);
  headers['Sec-WebSocket-Version'] = options.protocolVersion || 13; headers['Sec-WebSocket-Key'] = key; headers.Connection = 'Upgrade'; headers.Upgrade = 'websocket';
  if (protocols.length) headers['Sec-WebSocket-Protocol'] = protocols.join(',');
  if (options.origin) headers.Origin = options.origin;
  else if (!Object.keys(headers).some(function (k) { return k.toLowerCase() === 'origin'; }) && !unix) headers.Origin = (secure ? 'https://' : 'http://') + u.host;      // the original names the server itself
  var req = Object.assign({}, options, { headers: headers, method: 'GET', agent: options.agent, timeout: options.handshakeTimeout, path: u.pathname + u.search, port: u.port || (secure ? 443 : 80),
    hostname: u.hostname[0] === '[' ? u.hostname.slice(1, -1) : u.hostname, defaultPort: secure ? 443 : 80 });
  if (options.agent === undefined) req.agent = false;
  if (u.username || u.password) req.auth = decodeURIComponent(u.username) + ':' + decodeURIComponent(u.password);
  if (unix) { var parts = (u.pathname).split(':'); req.socketPath = parts[0]; req.path = parts[1] || '/'; delete req.hostname; delete req.port; }
  delete req.handshakeTimeout; delete req.origin; delete req.protocolVersion; delete req.maxPayload;
  var request = h.req = mod.request(req);
  function fail(message) { if (!h.req) return; h.req = null; request.destroy(); ws.readyState = 2; var e = message instanceof Error ? message : new Error(message); nextTick(failWith, ws, e); }
  if (options.handshakeTimeout) request.on('timeout', function () { fail('Opening handshake has timed out'); });
  request.on('error', function (err) { if (h.req) { h.req = null; failWith(ws, err, noConnection(err)); } });
  request.on('response', function (res) {
    if (!h.req) return;
    if (ws.listenerCount('unexpected-response') > 0) { h.req = null; ws.emit('unexpected-response', request, res); return; }
    res.resume(); fail('Unexpected server response: ' + res.statusCode);
  });
  request.on('upgrade', function (res, socket, head) {
    ws.emit('upgrade', res);
    if (ws.readyState !== 0 || !h.req) { socket.destroy(); return; }
    h.req = null;
    function bad(message) { socket.destroy(); ws.readyState = 2; nextTick(failWith, ws, new Error(message)); }
    if ((res.headers.upgrade || '').toLowerCase() !== 'websocket') return bad('Invalid Upgrade header');
    if (res.headers['sec-websocket-accept'] !== acceptKey(key)) return bad('Invalid Sec-WebSocket-Accept header');
    var chosen = res.headers['sec-websocket-protocol'];
    if (chosen !== undefined) { if (!protocols.length) return bad('Server sent a subprotocol but none was requested'); if (protocols.indexOf(chosen) < 0) return bad('Server sent an invalid subprotocol'); ws.protocol = chosen; }
    else if (protocols.length) return bad('Server sent no subprotocol');
    if (res.headers['sec-websocket-extensions'] !== undefined) return bad('Server sent a Sec-WebSocket-Extensions header but no extension was requested');
    attach(ws, socket, head, options.maxPayload === undefined ? 104857600 : options.maxPayload);
    ws.emit('open');
  });
  request.end();
}

// ---- WebSocketServer
function WebSocketServer(options, callback) {
  if (!(this instanceof WebSocketServer)) throw new TypeError("Class constructor WebSocketServer cannot be invoked without 'new'");
  EE.call(this);
  options = Object.assign({ maxPayload: 104857600, clientTracking: true, verifyClient: null, noServer: false, backlog: null, server: null, host: null, path: null, port: null }, options);
  if ((options.port == null && !options.server && !options.noServer) || (options.port != null && (options.server || options.noServer)) || (options.server && options.noServer))
    throw new TypeError('One and only one of the "port", "server", or "noServer" options must be specified');
  var self = this, http = internal.require('http'), server = null;
  Object.defineProperty(this, 'options', { value: options, writable: true }); Object.defineProperty(this, '_state', { value: 0, writable: true }); Object.defineProperty(this, '_server', { value: null, writable: true });
  Object.defineProperty(this, '_listeners', { value: null, writable: true });
  if (options.port != null) {
    server = http.createServer(function (req, res) { var body = http.STATUS_CODES[426]; res.writeHead(426, { 'Content-Length': body.length, 'Content-Type': 'text/plain' }); res.end(body); });
    server.listen(options.port, options.host || undefined, options.backlog || undefined, callback);
  } else if (options.server) server = options.server;
  if (server) {
    var onListening = function () { self.emit('listening'); }, onError = function (e) { self.emit('error', e); }, onUpgrade = function (req, socket, head) { self.handleUpgrade(req, socket, head, function (ws, request) { self.emit('connection', ws, request); }); };
    server.on('listening', onListening); server.on('error', onError); server.on('upgrade', onUpgrade);
    this._listeners = function () { server.removeListener('listening', onListening); server.removeListener('error', onError); server.removeListener('upgrade', onUpgrade); };
    this._server = server;
  }
  this.clients = new Set();
  if (!options.clientTracking) Object.defineProperty(this, 'clients', { value: undefined, writable: true, configurable: true });
}
Object.setPrototypeOf(WebSocketServer.prototype, EE.prototype); Object.setPrototypeOf(WebSocketServer, EE);
// The original's server object has these two names beside on()/off(); here they are the same listeners (what the original hands to such a listener is not known).
WebSocketServer.prototype.addEventListener = function (type, listener) { if (typeof listener === 'function') this.on(type, listener); };
WebSocketServer.prototype.removeEventListener = function (type, listener) { if (typeof listener === 'function') this.removeListener(type, listener); };
WebSocketServer.prototype.address = function () {
  if (this.options.noServer) throw new Error('The server is operating in "noServer" mode');
  return this._server ? this._server.address() : null;
};
WebSocketServer.prototype.close = function (cb) {
  var self = this;
  if (this._state === 2) { if (cb) this.once('close', function () { cb(new Error('The server is not running')); }); nextTick(function () { self.emit('close'); }); return; }
  if (cb) this.once('close', cb);
  if (this._state === 1) return;
  this._state = 1;
  function closed() { self._state = 2; self.emit('close'); }
  if (this.options.noServer || this.options.server) { if (this._listeners) { this._listeners(); this._listeners = null; } this._server = null; nextTick(closed); return; }
  var server = this._server;
  this._listeners(); this._listeners = null; this._server = null;
  server.close(closed);
};
WebSocketServer.prototype.shouldHandle = function (req) {
  if (this.options.path) { var i = req.url.indexOf('?'), pathname = i >= 0 ? req.url.slice(0, i) : req.url; if (pathname !== this.options.path) return false; }
  return true;
};
function refuse(server, req, socket, code, message, headers) {
  var http = internal.require('http');
  if (server.listenerCount('wsClientError') > 0) { var err = new Error(message); server.emit('wsClientError', err, socket, req); return; }
  message = message || http.STATUS_CODES[code];
  headers = Object.assign({ Connection: 'close', 'Content-Type': 'text/html', 'Content-Length': Buffer.byteLength(message) }, headers);
  socket.once('finish', function () { socket.destroy(); });
  socket.end('HTTP/1.1 ' + code + ' ' + http.STATUS_CODES[code] + '\r\n' + Object.keys(headers).map(function (k) { return k + ': ' + headers[k]; }).join('\r\n') + '\r\n\r\n' + message);
}
WebSocketServer.prototype.handleUpgrade = function (req, socket, head, cb) {
  var self = this, key = req.headers['sec-websocket-key'], version = +req.headers['sec-websocket-version'], options = this.options;
  socket.on('error', function () {});
  if (req.method !== 'GET') return refuse(this, req, socket, 405, 'Invalid HTTP method');
  if (req.headers.upgrade === undefined || req.headers.upgrade.toLowerCase() !== 'websocket') return refuse(this, req, socket, 400, 'Invalid Upgrade header');
  if (key === undefined || !/^[+/0-9A-Za-z]{22}==$/.test(key)) return refuse(this, req, socket, 400, 'Missing or invalid Sec-WebSocket-Key header');
  if (version !== 8 && version !== 13) return refuse(this, req, socket, 400, 'Missing or invalid Sec-WebSocket-Version header');
  if (!this.shouldHandle(req)) { socket.once('finish', function () { socket.destroy(); }); socket.end('HTTP/1.1 400 Bad Request\r\nConnection: close\r\nContent-Type: text/html\r\nContent-Length: 11\r\n\r\nBad Request'); return; }
  var offered = req.headers['sec-websocket-protocol'], protocols = new Set();
  if (offered !== undefined) {
    var list = offered.split(',').map(function (p) { return p.trim(); });
    if (list.some(function (p) { return !subprotocolRe.test(p) || protocols.has(p) || !protocols.add(p); })) return refuse(this, req, socket, 400, 'Invalid Sec-WebSocket-Protocol header');
  }
  function complete() {
    if (!socket.readable || !socket.writable) return socket.destroy();
    if (self._state > 0) return refuse(self, req, socket, 503);
    var lines = ['HTTP/1.1 101 Switching Protocols', 'Upgrade: websocket', 'Connection: Upgrade', 'Sec-WebSocket-Accept: ' + acceptKey(key)], ws = new WebSocket(null);
    if (protocols.size) { var protocol = options.handleProtocols ? options.handleProtocols(protocols, req) : protocols.values().next().value; if (protocol) { lines.push('Sec-WebSocket-Protocol: ' + protocol); ws.protocol = protocol; } }
    self.emit('headers', lines, req);
    socket.write(lines.concat('\r\n').join('\r\n'));
    ws._ws.isServer = true; ws._ws.server = self.clients ? self : null;
    attach(ws, socket, head, options.maxPayload);
    if (self.clients) self.clients.add(ws);
    cb(ws, req);
  }
  if (options.verifyClient) {
    var info = { origin: req.headers[version === 8 ? 'sec-websocket-origin' : 'origin'], secure: !!(req.socket.authorized || req.socket.encrypted), req: req };
    if (options.verifyClient.length === 2) { options.verifyClient(info, function (verified, code, message, headers) { if (!verified) return refuse(self, req, socket, code || 401, message, headers); complete(); }); return; }
    if (!options.verifyClient(info)) return refuse(this, req, socket, 401);
  }
  complete();
};
WebSocket.Server = WebSocketServer; WebSocket.WebSocketServer = WebSocketServer; WebSocket.WebSocket = WebSocket;
exports.WebSocket = WebSocket; exports.WebSocketServer = WebSocketServer;
