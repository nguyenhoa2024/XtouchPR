// require('http'): HTTP/1.1 client and server as Node 20's http (chunked bodies, keep-alive, pipelined requests answered in order, upgrade, CONNECT, 100-continue), on net.js. XtouchPR's own code.
// https.js builds on the same pieces with tls sockets (exports._https).
var net = internal.require('net'), stream = internal.require('stream'), EE = internal.require('events').EventEmitter, Buffer = internal.require('buffer').Buffer, urlModule = internal.require('url');
var coded = internal.coded, invalidType = internal.invalidType, nextTick = internal.process.nextTick, timers = internal.timers;
var METHODS = ['ACL', 'BIND', 'CHECKOUT', 'CONNECT', 'COPY', 'DELETE', 'GET', 'HEAD', 'LINK', 'LOCK', 'M-SEARCH', 'MERGE', 'MKACTIVITY', 'MKCALENDAR', 'MKCOL', 'MOVE', 'NOTIFY', 'OPTIONS', 'PATCH', 'POST', 'PROPFIND', 'PROPPATCH', 'PURGE',
  'PUT', 'REBIND', 'REPORT', 'SEARCH', 'SOURCE', 'SUBSCRIBE', 'TRACE', 'UNBIND', 'UNLINK', 'UNLOCK', 'UNSUBSCRIBE'];
var STATUS_CODES = { 100: 'Continue', 101: 'Switching Protocols', 102: 'Processing', 103: 'Early Hints', 200: 'OK', 201: 'Created', 202: 'Accepted', 203: 'Non-Authoritative Information', 204: 'No Content', 205: 'Reset Content',
  206: 'Partial Content', 207: 'Multi-Status', 208: 'Already Reported', 226: 'IM Used', 300: 'Multiple Choices', 301: 'Moved Permanently', 302: 'Found', 303: 'See Other', 304: 'Not Modified', 305: 'Use Proxy', 307: 'Temporary Redirect',
  308: 'Permanent Redirect', 400: 'Bad Request', 401: 'Unauthorized', 402: 'Payment Required', 403: 'Forbidden', 404: 'Not Found', 405: 'Method Not Allowed', 406: 'Not Acceptable', 407: 'Proxy Authentication Required',
  408: 'Request Timeout', 409: 'Conflict', 410: 'Gone', 411: 'Length Required', 412: 'Precondition Failed', 413: 'Payload Too Large', 414: 'URI Too Long', 415: 'Unsupported Media Type', 416: 'Range Not Satisfiable',
  417: 'Expectation Failed', 418: "I'm a Teapot", 421: 'Misdirected Request', 422: 'Unprocessable Entity', 423: 'Locked', 424: 'Failed Dependency', 425: 'Too Early', 426: 'Upgrade Required', 428: 'Precondition Required',
  429: 'Too Many Requests', 431: 'Request Header Fields Too Large', 451: 'Unavailable For Legal Reasons', 500: 'Internal Server Error', 501: 'Not Implemented', 502: 'Bad Gateway', 503: 'Service Unavailable', 504: 'Gateway Timeout',
  505: 'HTTP Version Not Supported', 506: 'Variant Also Negotiates', 507: 'Insufficient Storage', 508: 'Loop Detected', 510: 'Not Extended', 511: 'Network Authentication Required' };
var maxHeaderSize = 16384, tokenRe = /^[\^_`a-zA-Z\-0-9!#$%&'*+.|~]+$/, badValueRe = /[^\t\x20-\x7e\x80-\xff]/, CRLF = '\r\n';
function validateHeaderName(name, label) {
  if (typeof name !== 'string' || !name || !tokenRe.test(name)) throw coded(TypeError, 'ERR_INVALID_HTTP_TOKEN', (label || 'Header name') + ' must be a valid HTTP token' + (name ? ' ["' + name + '"]' : ''));
}
function validateHeaderValue(name, value) {
  if (value === undefined) throw coded(TypeError, 'ERR_HTTP_INVALID_HEADER_VALUE', 'Invalid value "undefined" for header "' + name + '"');
  if (badValueRe.test(Array.isArray(value) ? value.join('') : String(value))) throw coded(TypeError, 'ERR_INVALID_CHAR', 'Invalid character in header content ["' + name + '"]');
}

// ---- the parser: bytes in, onHead(info) -> true when the message has no body (answer to HEAD), onBody(bytes), onEnd(), onUpgrade(info, rest); execute() answers an Error or undefined
function parseError(reason, code, bytes) { var e = new Error('Parse Error: ' + reason); e.code = code; e.reason = reason; if (bytes) e.rawPacket = bytes; return e; }
function Parser(isRequest) { this.isRequest = isRequest; this.state = 0; this.rest = null; this.left = 0; this.chunked = false; this.info = null; this.dead = false; this.trailers = null; }
Parser.prototype.execute = function (data) {
  if (this.dead) return;
  var buf = this.rest ? Buffer.concat([this.rest, data]) : data, pos = 0, e, n, line;
  this.rest = null;
  for (;;) {
    if (this.paused) break;
    if (this.state === 0) {                                      // head
      while (pos < buf.length && (buf[pos] === 13 || buf[pos] === 10) && !this.started) pos++;          // empty lines before a message are skipped
      if (pos >= buf.length) { pos = buf.length; break; }
      this.started = true;
      var end = buf.indexOf('\r\n\r\n', pos, 'latin1');
      if (end < 0) { if (buf.length - pos > maxHeaderSize) return this.fail(parseError('Header overflow', 'HPE_HEADER_OVERFLOW', buf)); break; }
      if (end - pos > maxHeaderSize) return this.fail(parseError('Header overflow', 'HPE_HEADER_OVERFLOW', buf));
      e = this.head(buf.toString('latin1', pos, end), buf);
      if (e) return this.fail(e);
      pos = end + 4; this.started = false;
      var info = this.info, skip = this.onHead(info);
      if (this.dead) return;
      if (info.upgrade) { this.dead = true; this.onUpgrade(info, buf.subarray(pos)); return; }
      var te = info.headersLower['transfer-encoding'], cl = info.headersLower['content-length'], status = info.statusCode;
      this.chunked = false; this.left = 0;
      if (skip || (!this.isRequest && (status < 200 || status === 204 || status === 304))) this.state = 9;
      else if (te !== undefined && /(^|,)\s*chunked\s*$/i.test(te)) { this.chunked = true; this.state = 2; }
      else if (cl !== undefined) {
        if (!/^\d+$/.test(cl)) return this.fail(parseError('Invalid character in Content-Length', 'HPE_INVALID_CONTENT_LENGTH', buf));
        this.left = +cl; this.state = this.left ? 1 : 9;
      } else if (this.isRequest) this.state = 9;
      else this.state = 5;                                       // a response without a length: all up to the end of the connection
      if (this.state === 9) { this.state = 0; this.onEnd(); if (this.dead) return; }
    } else if (this.state === 1 || this.state === 3) {           // body bytes with a known count (whole body, or one chunk)
      if (pos >= buf.length) break;
      n = Math.min(this.left, buf.length - pos);
      this.left -= n; pos += n;
      this.onBody(buf.subarray(pos - n, pos));
      if (this.dead) return;
      if (!this.left) { if (this.state === 1) { this.state = 0; this.onEnd(); if (this.dead) return; } else this.state = 4; }
    } else if (this.state === 2) {                               // chunk size line
      n = buf.indexOf('\r\n', pos, 'latin1');
      if (n < 0) { if (buf.length - pos > 1024) return this.fail(parseError('Invalid character in chunk size', 'HPE_INVALID_CHUNK_SIZE', buf)); break; }
      line = buf.toString('latin1', pos, n).split(';')[0].trim();
      if (!/^[0-9a-fA-F]+$/.test(line)) return this.fail(parseError('Invalid character in chunk size', 'HPE_INVALID_CHUNK_SIZE', buf));
      pos = n + 2; this.left = parseInt(line, 16);
      if (this.left === 0) { this.state = 6; this.trailers = []; } else this.state = 3;
    } else if (this.state === 4) {                               // the line end after a chunk
      if (buf.length - pos < 2) break;
      if (buf[pos] !== 13 || buf[pos + 1] !== 10) return this.fail(parseError('Expected LF after chunk data', 'HPE_STRICT', buf));
      pos += 2; this.state = 2;
    } else if (this.state === 6) {                               // trailer lines up to an empty one
      n = buf.indexOf('\r\n', pos, 'latin1');
      if (n < 0) break;
      line = buf.toString('latin1', pos, n); pos = n + 2;
      if (line === '') { this.state = 0; if (this.trailers.length) this.onTrailers(this.trailers); this.onEnd(); if (this.dead) return; }
      else { var c = line.indexOf(':'); if (c > 0) this.trailers.push(line.slice(0, c), line.slice(c + 1).trim()); }
    } else if (this.state === 5) {
      if (pos < buf.length) { this.onBody(buf.subarray(pos)); pos = buf.length; }
      break;
    }
  }
  if (pos < buf.length) this.rest = pos ? Buffer.from(buf.subarray(pos)) : buf;
};
Parser.prototype.fail = function (e) { this.dead = true; return e; };
// The end of the connection: a body that runs to the end is complete; in the middle of anything else it is an error.
Parser.prototype.finish = function () {
  if (this.dead) return;
  if (this.state === 5) { this.state = 0; this.dead = true; this.onEnd(); return; }
  if (this.state !== 0 || this.started) { this.dead = true; return parseError('Invalid EOF state', 'HPE_INVALID_EOF_STATE'); }
};
Parser.prototype.head = function (text, raw) {
  var lines = text.split('\r\n'), first = lines[0], info = { headers: [], headersLower: Object.create(null), upgrade: false }, m;
  if (this.isRequest) {
    m = /^([^ ]+) ([^ ]+) HTTP\/(\d)\.(\d)$/.exec(first);
    if (!m) { m = /^([^ ]*)/.exec(first); return METHODS.indexOf(m[1]) < 0 ? parseError('Invalid method encountered', 'HPE_INVALID_METHOD', raw) : /HTTP\//.test(first) ? parseError('Invalid HTTP version', 'HPE_INVALID_VERSION', raw) : parseError('Expected HTTP/', 'HPE_INVALID_CONSTANT', raw); }
    if (METHODS.indexOf(m[1]) < 0) return parseError('Invalid method encountered', 'HPE_INVALID_METHOD', raw);
    info.method = m[1]; info.url = m[2]; info.major = +m[3]; info.minor = +m[4];
  } else {
    m = /^HTTP\/(\d)\.(\d) (\d{3})(?: (.*))?$/.exec(first);
    if (!m) return /^HTTP\/\d\.\d /.test(first) ? parseError('Invalid status code', 'HPE_INVALID_STATUS', raw) : parseError('Expected HTTP/', 'HPE_INVALID_CONSTANT', raw);
    info.major = +m[1]; info.minor = +m[2]; info.statusCode = +m[3]; info.statusMessage = m[4] || '';
  }
  for (var i = 1; i < lines.length; i++) {
    var line = lines[i], c = line.indexOf(':');
    if (c <= 0 || !tokenRe.test(line.slice(0, c))) return parseError('Invalid header token', 'HPE_INVALID_HEADER_TOKEN', raw);
    var name = line.slice(0, c), value = line.slice(c + 1).replace(/^[ \t]+|[ \t]+$/g, ''), low = name.toLowerCase();
    if (/[\0\r\n]/.test(value)) return parseError('Invalid header value char', 'HPE_INVALID_HEADER_TOKEN', raw);
    info.headers.push(name, value);
    info.headersLower[low] = info.headersLower[low] === undefined ? value : info.headersLower[low] + ', ' + value;
  }
  var conn = (info.headersLower.connection || '').toLowerCase();
  info.keepAlive = info.major === 1 && info.minor >= 1 ? !/(^|,)\s*close\s*(,|$)/.test(conn) : /(^|,)\s*keep-alive\s*(,|$)/.test(conn);
  if (this.isRequest) { info.upgrade = info.method === 'CONNECT' || (info.headersLower.upgrade !== undefined && /(^|,)\s*upgrade\s*(,|$)/.test(conn)); if (info.upgrade && this.canUpgrade && !this.canUpgrade(info)) info.upgrade = false; }
  else info.upgrade = info.statusCode === 101 || (this.connectSent && info.statusCode >= 200 && info.statusCode < 300);
  if (info.headersLower['transfer-encoding'] !== undefined && info.headersLower['content-length'] !== undefined && /chunked/i.test(info.headersLower['transfer-encoding']))
    return parseError("Content-Length can't be present with Transfer-Encoding", 'HPE_UNEXPECTED_CONTENT_LENGTH', raw);
  this.info = info;
};

// ---- IncomingMessage
function IncomingMessage(socket) {
  stream.Readable.call(this, { highWaterMark: socket && socket.readableHighWaterMark });
  this.socket = socket; this.httpVersionMajor = null; this.httpVersionMinor = null; this.httpVersion = null; this.complete = false; this.rawHeaders = []; this.rawTrailers = []; this.joinDuplicateHeaders = false;
  this.aborted = false; this.upgrade = null; this.url = ''; this.method = null; this.statusCode = null; this.statusMessage = null; this.client = socket; this._consuming = false; this._dumped = false;
  this._headers = null; this._trailers = null;
}
Object.setPrototypeOf(IncomingMessage.prototype, stream.Readable.prototype); Object.setPrototypeOf(IncomingMessage, stream.Readable);
var single = { age: 1, authorization: 1, 'content-length': 1, 'content-type': 1, etag: 1, expires: 1, from: 1, host: 1, 'if-modified-since': 1, 'if-unmodified-since': 1, 'last-modified': 1, location: 1, 'max-forwards': 1,
  'proxy-authorization': 1, referer: 1, 'retry-after': 1, server: 1, 'user-agent': 1 };
function headerObject(raw) {
  var out = {};
  for (var i = 0; i < raw.length; i += 2) {
    var k = raw[i].toLowerCase(), v = raw[i + 1];
    if (k === 'set-cookie') { if (out[k]) out[k].push(v); else out[k] = [v]; }
    else if (out[k] === undefined) out[k] = v;
    else if (!single[k]) out[k] += (k === 'cookie' ? '; ' : ', ') + v;
  }
  return out;
}
function distinctObject(raw) { var out = {}; for (var i = 0; i < raw.length; i += 2) { var k = raw[i].toLowerCase(); if (out[k]) out[k].push(raw[i + 1]); else out[k] = [raw[i + 1]]; } return out; }
[['headers', 'rawHeaders', headerObject, '_headers'], ['trailers', 'rawTrailers', headerObject, '_trailers'], ['headersDistinct', 'rawHeaders', distinctObject, '_headersDistinct'], ['trailersDistinct', 'rawTrailers', distinctObject, '_trailersDistinct']]
  .forEach(function (d) {
    Object.defineProperty(IncomingMessage.prototype, d[0], { get: function () { if (!this[d[3]]) this[d[3]] = d[2](this[d[1]]); return this[d[3]]; }, set: function (v) { this[d[3]] = v; }, enumerable: false, configurable: true });
  });
Object.defineProperty(IncomingMessage.prototype, 'connection', { get: function () { return this.socket; }, set: function (v) { this.socket = v; }, configurable: true });
IncomingMessage.prototype.setTimeout = function (ms, cb) { if (cb) this.on('timeout', cb); if (this.socket) this.socket.setTimeout(ms); return this; };
IncomingMessage.prototype._read = function () { this._consuming = true; if (this.socket && this.socket.readable && !this._ended) this.socket.resume(); };
IncomingMessage.prototype._destroy = function (err, cb) {
  var self = this;
  if (!this.readableEnded || !this.complete) { if (!this.aborted) { this.aborted = true; this.emit('aborted'); } if (this.socket && !this.socket.destroyed) this.socket.destroy(); }
  nextTick(function () { cb(self.listenerCount('error') === 0 ? null : err); });          // nobody listens: the error is dropped, as Node does
};
IncomingMessage.prototype._dump = function () { if (!this._dumped) { this._dumped = true; this.removeAllListeners('data'); this.resume(); } };
function fillMessage(msg, info) {
  msg.httpVersionMajor = info.major; msg.httpVersionMinor = info.minor; msg.httpVersion = info.major + '.' + info.minor; msg.rawHeaders = info.headers; msg.upgrade = info.upgrade;
  if (info.method) { msg.method = info.method; msg.url = info.url; } else { msg.statusCode = info.statusCode; msg.statusMessage = info.statusMessage; }
}

// ---- OutgoingMessage: what a request of a client and a response of a server share
function OutgoingMessage() {
  stream.Writable.call(this, { decodeStrings: true, emitClose: false, autoDestroy: false });
  this._hdr = Object.create(null); this._headerSent = false; this._header = null; this.finished = false; this.chunkedEncoding = false; this.shouldKeepAlive = true; this.useChunkedEncodingByDefault = true; this.sendDate = false;
  this._hasBody = true; this._trailer = ''; this._contentLength = null; this._wrote = false; this.socket = null; this._pending = []; this._removed = Object.create(null); this._closed = false; this._last = false;
}
Object.setPrototypeOf(OutgoingMessage.prototype, stream.Writable.prototype); Object.setPrototypeOf(OutgoingMessage, stream.Writable);
Object.defineProperty(OutgoingMessage.prototype, 'headersSent', { get: function () { return !!this._header; }, configurable: true, enumerable: true });
Object.defineProperty(OutgoingMessage.prototype, 'connection', { get: function () { return this.socket; }, set: function (v) { this.socket = v; }, configurable: true });
// Once the head is out, what would change it does nothing, as in the original (Node throws ERR_HTTP_HEADERS_SENT).
OutgoingMessage.prototype.setHeader = function (name, value) {
  if (this._header) return this;
  validateHeaderName(name); validateHeaderValue(name, value);
  this._hdr[name.toLowerCase()] = [name, value];
  return this;
};
OutgoingMessage.prototype.appendHeader = function (name, value) {
  if (this._header) return this;
  validateHeaderName(name); validateHeaderValue(name, value);
  var k = name.toLowerCase(), old = this._hdr[k];
  if (!old) this._hdr[k] = [name, value]; else old[1] = (Array.isArray(old[1]) ? old[1] : [old[1]]).concat(value);
  return this;
};
OutgoingMessage.prototype.setHeaders = function (headers) {
  if (this._header) return this;
  if (!headers || typeof headers !== 'object' || typeof headers.forEach !== 'function') throw invalidType('headers', 'an instance of Headers or Map', headers);
  var self = this; headers.forEach(function (v, k) { self.setHeader(k, v); });
  return this;
};
OutgoingMessage.prototype.getHeader = function (name) { if (typeof name !== 'string') throw invalidType('name', 'of type string', name); var e = this._hdr[name.toLowerCase()]; return e && e[1]; };
OutgoingMessage.prototype.getHeaders = function () { var out = Object.create(null); for (var k in this._hdr) out[k] = this._hdr[k][1]; return out; };
OutgoingMessage.prototype.getHeaderNames = function () { return Object.keys(this._hdr); };
OutgoingMessage.prototype.getRawHeaderNames = function () { var self = this; return Object.keys(this._hdr).map(function (k) { return self._hdr[k][0]; }); };
OutgoingMessage.prototype.hasHeader = function (name) { if (typeof name !== 'string') throw invalidType('name', 'of type string', name); return name.toLowerCase() in this._hdr; };
OutgoingMessage.prototype.removeHeader = function (name) {
  if (typeof name !== 'string') throw invalidType('name', 'of type string', name);
  if (this._header) return this;
  var k = name.toLowerCase(); delete this._hdr[k]; this._removed[k] = true;
};
OutgoingMessage.prototype.flushHeaders = function () { this._sendHead(); };
OutgoingMessage.prototype.addTrailers = function (headers) {
  var self = this, list = Array.isArray(headers) ? headers : Object.keys(headers).map(function (k) { return [k, headers[k]]; });
  list.forEach(function (p) { validateHeaderName(p[0], 'Trailer name'); if (badValueRe.test(String(p[1]))) throw coded(TypeError, 'ERR_INVALID_CHAR', 'Invalid character in trailer content ["' + p[0] + '"]'); self._trailer += p[0] + ': ' + p[1] + CRLF; });
};
OutgoingMessage.prototype.setTimeout = function (ms, cb) {
  if (cb) this.on('timeout', cb);
  if (this.socket) this.socket.setTimeout(ms); else this.once('socket', function (s) { s.setTimeout(ms); });
  return this;
};
// The lines after the first one: the caller's headers in their order, then what must be added.
OutgoingMessage.prototype._headLines = function (first, extra) {
  var out = first + CRLF, h = this._hdr, k, self = this, raw = this._rawList;
  if (raw) { h = Object.create(null); for (var i = 0; i < raw.length; i += 2) { out += raw[i] + ': ' + raw[i + 1] + CRLF; h[String(raw[i]).toLowerCase()] = [raw[i], raw[i + 1]]; } }          // a flat list goes out as it is
  else for (k in h) { var v = h[k][1]; if (Array.isArray(v)) v.forEach(function (x) { out += h[k][0] + ': ' + x + CRLF; }); else out += h[k][0] + ': ' + v + CRLF; }
  extra.call(this, function (name, value) { if (!(name.toLowerCase() in h) && !self._removed[name.toLowerCase()]) out += name + ': ' + value + CRLF; });
  var te = h['transfer-encoding'], cl = h['content-length'], conn = h.connection && String(h.connection[1]).toLowerCase();
  if (conn !== undefined) { if (/(^|,)\s*close\s*(,|$)/.test(conn)) this._last = true; else this.shouldKeepAlive = true; }
  else if (!this._removed.connection) {
    var sendKeepAlive = this.shouldKeepAlive && (cl !== undefined || this.useChunkedEncodingByDefault || this.agent);
    if (this._last) out += 'Connection: close' + CRLF;
    else if (sendKeepAlive) { out += 'Connection: keep-alive' + CRLF; if (this._keepAliveHint && !h['keep-alive']) out += 'Keep-Alive: ' + this._keepAliveHint + CRLF; }
    else { this._last = true; out += 'Connection: close' + CRLF; }
  }
  if (te !== undefined) this.chunkedEncoding = this._hasBody && /chunked/i.test(String(te[1]));
  else if (cl === undefined) {
    if (!this._hasBody) this.chunkedEncoding = false;
    else if (!this.useChunkedEncodingByDefault) this._last = true;
    else if (!this._trailer && !this._removed['content-length'] && typeof this._contentLength === 'number') out += 'Content-Length: ' + this._contentLength + CRLF;
    else if (!this._removed['transfer-encoding']) { out += 'Transfer-Encoding: chunked' + CRLF; this.chunkedEncoding = true; }
    else this._last = true;                                      // nothing tells the length: the end of the connection does
  }
  return out + CRLF;
};
OutgoingMessage.prototype._send = function (data, cb) {
  var s = this.socket;
  if (!s || !this._flowing) { this._pending.push(data, cb); return; }
  if (s.destroyed || s.writableEnded) { if (cb) nextTick(cb, s.destroyed ? null : null); return; }
  s.write(data, cb);
};
OutgoingMessage.prototype._flush = function () {
  this._flowing = true;
  var p = this._pending; this._pending = [];
  for (var i = 0; i < p.length; i += 2) this._send(p[i], p[i + 1]);
};
OutgoingMessage.prototype._sendHead = function () {
  if (this._header) return;
  this._header = this._makeHead();
  this._send(Buffer.from(this._header, 'latin1'));
};
OutgoingMessage.prototype._write = function (chunk, encoding, cb) {
  this._wrote = true;
  if (!this._header) this._sendHead();
  if (!this._hasBody) { cb(); return; }
  if (chunk.length === 0) { cb(); return; }
  if (this.chunkedEncoding) { this._send(Buffer.concat([Buffer.from(chunk.length.toString(16) + CRLF, 'latin1'), chunk, Buffer.from(CRLF, 'latin1')]), cb); }
  else this._send(chunk, cb);
};
OutgoingMessage.prototype.write = function (chunk, encoding, cb) {
  if (typeof encoding === 'function') { cb = encoding; encoding = null; }
  if (this.finished) {                                           // told to the callback and as an 'error' event; the message itself goes on
    var self = this, err = coded(Error, 'ERR_STREAM_WRITE_AFTER_END', 'write after end');
    nextTick(function () { if (typeof cb === 'function') cb(err); if (!self._closed) self.emit('error', err); });
    return false;
  }
  return stream.Writable.prototype.write.call(this, chunk, encoding, cb);
};
OutgoingMessage.prototype.end = function (chunk, encoding, cb) {
  if (typeof chunk === 'function') { cb = chunk; chunk = null; } else if (typeof encoding === 'function') { cb = encoding; encoding = null; }
  if (!this._header && !this._wrote && !this.writableEnded) {          // everything is known at once: the length is told instead of chunks
    if (chunk !== null && chunk !== undefined && typeof chunk !== 'string' && !ArrayBuffer.isView(chunk)) throw invalidType('chunk', 'of type string or an instance of Buffer or Uint8Array', chunk);
    this._contentLength = chunk === null || chunk === undefined ? 0 : typeof chunk === 'string' ? Buffer.byteLength(chunk, encoding || 'utf8') : chunk.byteLength;
  }
  this.finished = true;
  if (typeof cb === 'function') this.once('finish', cb);
  return stream.Writable.prototype.end.call(this, chunk, encoding);
};
OutgoingMessage.prototype._final = function (cb) {
  var self = this;
  if (!this._header) this._sendHead();
  function done() { cb(); self._finished(); }
  if (this._hasBody && this.chunkedEncoding) this._send(Buffer.from('0' + CRLF + this._trailer + CRLF, 'latin1'), done);
  else this._send(Buffer.alloc(0), done);
};
OutgoingMessage.prototype._finished = function () {};
OutgoingMessage.prototype._destroy = function (err, cb) { if (this.socket && !this.socket.destroyed) this.socket.destroy(err); cb(err); };
OutgoingMessage.prototype._implicitHeader = function () {};
OutgoingMessage.prototype.pipe = function () { this.emit('error', coded(Error, 'ERR_STREAM_CANNOT_PIPE', 'Cannot pipe, not readable')); };

// ---- server
function ServerResponse(req, options) {
  OutgoingMessage.call(this);
  this.req = req; this.statusCode = 200; this.statusMessage = undefined; this.sendDate = true; this._isResponse = true; this._sent100 = false; this._expect_continue = false;
  if (req.method === 'HEAD') this._hasBody = false;
  if (req.httpVersionMajor < 1 || (req.httpVersionMajor === 1 && req.httpVersionMinor === 0)) this.useChunkedEncodingByDefault = /(^|,)\s*chunked/i.test(req.headers.te || '');
  this.shouldKeepAlive = req._keepAlive;
}
Object.setPrototypeOf(ServerResponse.prototype, OutgoingMessage.prototype); Object.setPrototypeOf(ServerResponse, OutgoingMessage);
ServerResponse.prototype.statusCode = 200; ServerResponse.prototype.statusMessage = undefined;
ServerResponse.prototype.assignSocket = function (socket) { this.socket = socket; socket._httpMessage = this; this.emit('socket', socket); this._flush(); };
ServerResponse.prototype.detachSocket = function (socket) { socket._httpMessage = null; this.socket = null; };
ServerResponse.prototype.writeContinue = function (cb) { this._writeRaw('HTTP/1.1 100 Continue' + CRLF + CRLF, cb); this._sent100 = true; };
ServerResponse.prototype.writeProcessing = function (cb) { this._writeRaw('HTTP/1.1 102 Processing' + CRLF + CRLF, cb); };
ServerResponse.prototype.writeEarlyHints = function (hints, cb) {
  var head = 'HTTP/1.1 103 Early Hints' + CRLF;
  if (!hints || typeof hints !== 'object') throw invalidType('hints', 'of type object', hints);
  if (hints.link === undefined || hints.link === null) return;
  var link = Array.isArray(hints.link) ? hints.link.join(', ') : hints.link;
  if (!link.length) return;
  head += 'Link: ' + link + CRLF;
  Object.keys(hints).forEach(function (k) { if (k !== 'link') head += k + ': ' + hints[k] + CRLF; });
  this._writeRaw(head + CRLF, cb);
};
ServerResponse.prototype._writeRaw = function (text, cb) { this._send(Buffer.from(text, 'latin1'), cb); };
ServerResponse.prototype.writeHead = function (statusCode, reason, obj) {
  if (this._header) return this;
  var original = statusCode;
  statusCode |= 0;
  if (statusCode < 100 || statusCode > 999) throw coded(RangeError, 'ERR_HTTP_INVALID_STATUS_CODE', 'Invalid status code: ' + (typeof original === 'string' ? original : String(original)));
  if (typeof reason === 'string') this.statusMessage = reason; else { if (!this.statusMessage) this.statusMessage = STATUS_CODES[statusCode] || 'unknown'; obj = reason; }
  this.statusCode = statusCode;
  if (Array.isArray(obj)) {
    if (obj.length && Array.isArray(obj[0])) for (var j = 0; j < obj.length; j++) this.appendHeader(obj[j][0], obj[j][1]);
    else { if (obj.length % 2) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'headers' is invalid. Received " + internal.require('util').inspect(obj)); for (var i = 0; i < obj.length; i += 2) this.appendHeader(obj[i], obj[i + 1]); }
  } else if (obj) for (var k in obj) if (Object.prototype.hasOwnProperty.call(obj, k)) this.setHeader(k, obj[k]);
  if (badValueRe.test(this.statusMessage) || /[\r\n]/.test(this.statusMessage)) throw coded(TypeError, 'ERR_INVALID_CHAR', 'Invalid character in statusMessage');
  this._headWritten = true;
  this._sendHead();
  return this;
};
ServerResponse.prototype.writeHeader = ServerResponse.prototype.writeHead;
ServerResponse.prototype._makeHead = function () {
  var code = this.statusCode;
  if (!this.statusMessage) this.statusMessage = STATUS_CODES[code] || 'unknown';
  if (code === 204 || code === 304 || (code >= 100 && code <= 199)) this._hasBody = false;
  if (this._expect_continue && !this._sent100) this.shouldKeepAlive = false;
  var self = this;
  return this._headLines('HTTP/1.1 ' + code + ' ' + this.statusMessage, function (add) { if (self.sendDate) add('Date', new Date().toUTCString()); });
};
ServerResponse.prototype._finished = function () { if (this._onFinished) this._onFinished(); };

function Server(options, listener) {
  if (!(this instanceof Server)) return new Server(options, listener);
  if (typeof options === 'function') { listener = options; options = {}; }
  else if (options == null) options = {};
  else if (typeof options !== 'object') throw invalidType('options', 'of type object', options);
  net.Server.call(this, { allowHalfOpen: true, noDelay: options.noDelay, keepAlive: options.keepAlive });
  setupServer(this, options, listener, 'connection');
}
Object.setPrototypeOf(Server.prototype, net.Server.prototype); Object.setPrototypeOf(Server, net.Server);
function setupServer(server, options, listener, event) {
  server._httpOptions = options; server.timeout = 0; server.httpAllowHalfOpen = false; server.keepAliveTimeout = options.keepAliveTimeout === undefined ? 5000 : options.keepAliveTimeout; server.maxHeadersCount = null; server.maxRequestsPerSocket = 0;
  server.headersTimeout = options.headersTimeout === undefined ? 60000 : options.headersTimeout; server.requestTimeout = options.requestTimeout === undefined ? 300000 : options.requestTimeout; server._conns = new Set();
  if (listener) server.on('request', listener);
  server.on(event, function (socket) { connection(server, socket); });
}
var serverMethods = {
  setTimeout: function (ms, cb) { this.timeout = ms; if (cb) this.on('timeout', cb); return this; },
  closeAllConnections: function () { this._conns.forEach(function (s) { s.destroy(); }); },
  closeIdleConnections: function () { this._conns.forEach(function (s) { if (s._httpIdle) s.destroy(); }); }
};
Object.assign(Server.prototype, serverMethods);
Server.prototype.close = function (cb) { net.Server.prototype.close.call(this, cb); this.closeIdleConnections(); return this; };
function connection(server, socket) {
  var parser = new Parser(true), queue = [], current = null, opts = server._httpOptions, IM = opts.IncomingMessage || IncomingMessage, SR = opts.ServerResponse || ServerResponse, idleTimer = null, served = 0;
  server._conns.add(socket); socket._httpIdle = true; socket.parser = parser;
  parser.canUpgrade = function (info) { return info.method === 'CONNECT' || server.listenerCount('upgrade') > 0; };
  if (server.timeout) socket.setTimeout(server.timeout);
  socket.on('timeout', function () {
    var req = current, res = req && req._res, handled = (req && req.emit('timeout', socket)) | 0;
    if (res && res.emit('timeout', socket)) handled = 1;
    if (server.emit('timeout', socket)) handled = 1;
    if (!handled) socket.destroy();
  });
  function clientError(e) {
    if (!server.emit('clientError', e, socket)) {
      if (socket.writable && (!socket._httpMessage || !socket._httpMessage._header)) {
        var code = e.code === 'HPE_HEADER_OVERFLOW' ? '431 Request Header Fields Too Large' : '400 Bad Request';
        socket.write('HTTP/1.1 ' + code + CRLF + 'Connection: close' + CRLF + CRLF);
      }
      socket.destroy(e);
    }
  }
  function idle(on) { socket._httpIdle = on; if (idleTimer) { timers.clearTimeout(idleTimer); idleTimer = null; } if (on && served && server.keepAliveTimeout) idleTimer = timers.setTimeout(function () { socket.destroy(); }, server.keepAliveTimeout); }
  parser.onHead = function (info) {
    var req = new IM(socket);
    fillMessage(req, info); req._keepAlive = info.keepAlive; current = req; idle(false);
    if (info.upgrade) return false;
    var res = new SR(req, opts); req._res = res;
    if (server.keepAliveTimeout) res._keepAliveHint = 'timeout=' + Math.floor(server.keepAliveTimeout / 1000);
    served++; if (server.maxRequestsPerSocket && served >= server.maxRequestsPerSocket) res._last = true;
    res._onFinished = function () { responseDone(req, res); };
    res.on('error', function () {});
    queue.push(res);
    if (queue.length === 1) res.assignSocket(socket);
    var expect = info.headersLower.expect;
    if (expect !== undefined && info.major === 1 && info.minor === 1) {
      if (/^100-continue$/i.test(expect)) { res._expect_continue = true; if (server.listenerCount('checkContinue') > 0) server.emit('checkContinue', req, res); else { res.writeContinue(); server.emit('request', req, res); } }
      else if (server.listenerCount('checkExpectation') > 0) server.emit('checkExpectation', req, res);
      else { res.writeHead(417); res.end(); }
    } else server.emit('request', req, res);
    return false;
  };
  parser.onBody = function (chunk) { if (current && !current._dumped) { if (!current.push(chunk)) socket.pause(); } };
  parser.onTrailers = function (list) { if (current) current.rawTrailers = list; };
  parser.onEnd = function () {
    var req = current; if (!req) return;
    req.complete = true; req._ended = true; req.push(null);
    if (queue.length > 0) parser.paused = true;                  // the next request waits until this one is answered (its bytes are kept)
  };
  parser.onUpgrade = function (info, rest) {
    var req = current, event = info.method === 'CONNECT' ? 'connect' : 'upgrade';
    req.complete = true; req.push(null);
    socket.removeListener('data', onData); socket.removeListener('end', onEnd); socket.removeListener('close', onClose); socket.removeListener('error', onError); socket.removeAllListeners('timeout');
    server._conns.delete(socket); socket.parser = null; idle(false); socket.setTimeout(0);
    if (server.listenerCount(event) > 0) server.emit(event, req, socket, Buffer.from(rest));
    else socket.destroy();
  };
  function responseDone(req, res) {
    res.finished = true; res.detachSocket(socket);
    if (!req.complete || !req.readableEnded) req._dump();
    queue.shift();
    function closeResponse() { if (!res._closed) { res._closed = true; res.destroyed = true; res.emit('close'); } }
    nextTick(closeResponse);
    if (res._last) { if (typeof socket.destroySoon === 'function') socket.destroySoon(); else socket.destroy(); return; }
    if (queue.length) { queue[0].assignSocket(socket); return; }
    if (!req.complete) return;                                   // answered before the request was all read: the rest is read and dropped, then the next one
    next();
  }
  function next() {
    idle(true);
    if (parser.paused) { parser.paused = false; var e = parser.execute(Buffer.alloc(0)); if (e) clientError(e); }
  }
  var innerEnd = parser.onEnd;
  parser.onEnd = function () {
    var req = current, answered = req && req._res && req._res.finished && queue.indexOf(req._res) < 0;
    innerEnd();
    if (answered && !req._res._last) { parser.paused = false; idle(true); }
  };
  function onData(d) { var e = parser.execute(d); if (e) clientError(e); }
  function onEnd() {
    var e = parser.finish();
    if (e) { clientError(e); return; }
    if (server.httpAllowHalfOpen && queue.length) { queue[queue.length - 1]._last = true; return; }
    if (socket.writable) socket.end(); else socket.destroy();          // the client is gone: what was not answered yet never is
  }
  function onClose() {
    server._conns.delete(socket); idle(false);
    if (current && !current.complete) current.destroy(Object.assign(new Error('aborted'), { code: 'ECONNRESET' }));
    queue.forEach(function (res) { if (!res._closed) { res._closed = true; res.destroyed = true; res.emit('close'); } });
    queue.length = 0;
  }
  function onError(e) { if (current && !current.complete && current.listenerCount('error') > 0) return; if (server.listenerCount('clientError') > 0) server.emit('clientError', e, socket); }
  socket.on('data', onData); socket.on('end', onEnd); socket.on('close', onClose); socket.on('error', onError);
}
function createServer(options, listener) { return new Server(options, listener); }

// ---- client: Agent
function Agent(options) {
  if (!(this instanceof Agent)) return new Agent(options);
  EE.call(this);
  this.options = Object.assign({}, options); this.defaultPort = 80; this.protocol = 'http:'; this.keepAlive = !!this.options.keepAlive; this.keepAliveMsecs = this.options.keepAliveMsecs || 1000;
  this.maxSockets = this.options.maxSockets || Infinity; this.maxFreeSockets = this.options.maxFreeSockets || 256; this.maxTotalSockets = this.options.maxTotalSockets || Infinity; this.scheduling = this.options.scheduling || 'lifo';
  this.totalSocketCount = 0; this.sockets = Object.create(null); this.freeSockets = Object.create(null); this.requests = Object.create(null);
  if (this.options.path === undefined) this.options.path = null;
}
Object.setPrototypeOf(Agent.prototype, EE.prototype); Object.setPrototypeOf(Agent, EE);
Agent.defaultMaxSockets = Infinity;
Agent.prototype.createConnection = function (options, cb) { return net.createConnection(options, cb); };
Agent.prototype.getName = function (options) {
  options = options || {};
  var name = (options.host || 'localhost') + ':' + (options.port || '') + ':' + (options.localAddress || '');
  if (options.family === 4 || options.family === 6) name += ':' + options.family;
  if (options.socketPath) name += ':' + options.socketPath;
  return name;
};
function drop(map, name, s) { var l = map[name]; if (!l) return false; var i = l.indexOf(s); if (i < 0) return false; l.splice(i, 1); if (!l.length) delete map[name]; return true; }
Agent.prototype.addRequest = function (req, options) {
  var name = this.getName(options), self = this, free = this.freeSockets[name], socket = null;
  while (free && free.length) {
    var s = this.scheduling === 'fifo' ? free.shift() : free.pop();
    if (!free.length) delete this.freeSockets[name];
    if (!s.destroyed && s.writable && s.readable !== false) { socket = s; break; }
  }
  if (socket) {
    if (socket._freeTimer) { timers.clearTimeout(socket._freeTimer); socket._freeTimer = null; }
    (this.sockets[name] = this.sockets[name] || []).push(socket);
    req.reusedSocket = true; socket._httpFree = false;
    req.onSocket(socket);
    return;
  }
  var count = this.sockets[name] ? this.sockets[name].length : 0;
  if (count < this.maxSockets && this.totalSocketCount < this.maxTotalSockets) { this.createSocket(req, options, name); return; }
  (this.requests[name] = this.requests[name] || []).push([req, options]);
};
Agent.prototype.createSocket = function (req, options, name) {
  var self = this, opts = Object.assign({}, this.options, options);
  if (opts.socketPath) opts.path = opts.socketPath; else delete opts.path;
  if (!opts.servername && opts.servername !== '') opts.servername = options.headersHost || (net.isIP(options.host || '') ? '' : options.host);
  var socket;
  try { socket = this.createConnection(opts); } catch (e) { nextTick(function () { req.onSocket(null, e); }); return; }
  this.totalSocketCount++;
  (this.sockets[name] = this.sockets[name] || []).push(socket);
  socket._agentName = name;
  socket.on('close', function () { self.removeSocket(socket, name, options); });
  socket.on('agentRemove', function () { self.removeSocket(socket, name, options, true); });
  socket.on('free', function () { self.onFree(socket, name, options); });
  req.onSocket(socket);
};
Agent.prototype.onFree = function (socket, name, options) {
  if (!drop(this.sockets, name, socket) || socket.destroyed) return;
  var waiting = this.requests[name];
  if (waiting && waiting.length && socket.writable) {
    var w = waiting.shift(); if (!waiting.length) delete this.requests[name];
    (this.sockets[name] = this.sockets[name] || []).push(socket);
    w[0].reusedSocket = true; w[0].onSocket(socket);
    return;
  }
  var free = this.freeSockets[name] || [];
  if (!this.keepAlive || !socket.writable || free.length >= this.maxFreeSockets) { socket.destroy(); return; }
  socket._httpFree = true; socket.setTimeout(0);
  if (this.options.timeout) socket._freeTimer = timers.setTimeout(function () { socket.destroy(); }, this.options.timeout);
  if (socket._keepAliveMs) { if (socket._freeTimer) timers.clearTimeout(socket._freeTimer); socket._freeTimer = timers.setTimeout(function () { socket.destroy(); }, socket._keepAliveMs); }
  (this.freeSockets[name] = free).push(socket);
};
Agent.prototype.removeSocket = function (socket, name, options, keepOpen) {
  if (socket._removedFromAgent) return;
  if (socket._freeTimer) { timers.clearTimeout(socket._freeTimer); socket._freeTimer = null; }
  var had = drop(this.sockets, name, socket); drop(this.freeSockets, name, socket);
  socket._removedFromAgent = true; this.totalSocketCount--;
  var waiting = this.requests[name];
  if (waiting && waiting.length) { var w = waiting.shift(); if (!waiting.length) delete this.requests[name]; this.createSocket(w[0], w[1], name); }
};
Agent.prototype.destroy = function () {
  var self = this;
  [this.freeSockets, this.sockets].forEach(function (map) { Object.keys(map).forEach(function (name) { map[name].slice().forEach(function (s) { s.destroy(); }); }); });
};
var globalAgent = new Agent({ keepAlive: true, scheduling: 'lifo', timeout: 5000 });

// ---- client: ClientRequest
var invalidPathRe = /[\0-\x20]/, clients = { 'http:': null };
function invalidURL() { return coded(TypeError, 'ERR_INVALID_URL', 'Invalid URL'); }
function zlibOf() { try { var z = internal.require('zlib'); return z && typeof z.createGunzip === 'function' ? z : null; } catch (e) { return null; } }
// No connection, no such host, a certificate that is not trusted: the words and numbers of the original's requests (those of the system's URL loading). What the socket said is the cause.
function loadError(req, e) {
  var o = req._options, to = null;
  if (e.code === 'ECONNREFUSED') to = ['Could not connect to the server.', 'ECONNREFUSED', -1004, 'connect'];
  else if (e.code === 'ENOTFOUND' && e.syscall === 'getaddrinfo') to = ['A server with the specified hostname could not be found.', 'ENOTFOUND', -1003, 'getaddrinfo'];
  else if (e.code === 'CERTIFICATE_VERIFY_FAILED' || e.code === 'ERR_TLS_CERT_ALTNAME_INVALID')
    to = ['The certificate for this server is invalid. You might be connecting to a server that is pretending to be \u201c' + req.host + '\u201d which could put your confidential information at risk.', 'EPROTO', -1202, 'connect'];
  if (!to || o.socketPath) return e;
  return Object.assign(Object.defineProperty(new Error(to[0]), 'cause', { value: e, configurable: true, writable: true }), { code: to[1], errno: to[2], syscall: to[3], address: req.host, port: +o.port });
}
function ClientRequest(input, options, cb, defaults) {
  if (!(this instanceof ClientRequest)) return new ClientRequest(input, options, cb, defaults);
  OutgoingMessage.call(this);
  defaults = defaults || { agent: exports.globalAgent, protocol: 'http:', port: 80 };
  if (typeof input === 'string') { try { input = new urlModule.URL(input); } catch (e) { throw invalidURL(); } input = urlToOptions(input); }
  else if (input instanceof urlModule.URL) input = urlToOptions(input);
  else { cb = options; options = input; input = null; }
  if (typeof options === 'function') { cb = options; options = input || {}; } else options = Object.assign(input || {}, options);
  if (options.protocol && options.protocol !== defaults.protocol) {          // http.get('https://...') and https.get('http://...') work, as in the original; Node refuses them
    if (options.protocol !== 'http:' && options.protocol !== 'https:') throw invalidURL();
    if (!options.agent || options.agent.protocol !== options.protocol) { defaults = clients[options.protocol] || internal.require('https')._client; if (options.agent && options.agent.protocol) options.agent = undefined; }
  }
  var agent = options.agent, self = this;
  if (agent === false) agent = new defaults.agent.constructor();
  else if (agent === null || agent === undefined) { if (typeof options.createConnection !== 'function') agent = options._defaultAgent || defaults.agent; }
  else if (typeof agent.addRequest !== 'function') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "options.agent" property must be one of Agent-like Object, undefined, or false.' + internal.describe(agent));
  this.agent = agent;
  var protocol = options.protocol || (agent && agent.protocol) || defaults.protocol, expected = (agent && agent.protocol) || defaults.protocol;
  if (options.path) { var path = String(options.path); if (invalidPathRe.test(path)) throw invalidURL(); }
  if (protocol !== expected) throw coded(TypeError, 'ERR_INVALID_PROTOCOL', 'Protocol "' + protocol + '" not supported. Expected "' + expected + '"');
  var defaultPort = options.defaultPort || (agent && agent.defaultPort) || defaults.port, port = options.port = options.port || defaultPort, host = options.host = String(options.hostname || options.host || 'localhost');
  var setHost = options.setHost === undefined ? true : !!options.setHost;
  this.socketPath = options.socketPath; this.timeout = options.timeout;
  var method = options.method;
  if (method !== undefined && method !== null) { if (typeof method !== 'string') throw invalidType('options.method', 'of type string', method); validateHeaderName(method, 'Method'); method = method.toUpperCase(); } else method = 'GET';
  this.method = method; this.path = options.path || '/'; this.host = host; this.protocol = protocol; this.maxHeadersCount = null; this.reusedSocket = false; this.aborted = false; this.res = null; this.parser = null;
  this.insecureHTTPParser = options.insecureHTTPParser; this.maxHeaderSize = options.maxHeaderSize; this.joinDuplicateHeaders = options.joinDuplicateHeaders; this.timeoutCb = null;
  if (cb) this.once('response', cb);
  this.useChunkedEncodingByDefault = !(method === 'GET' || method === 'HEAD' || method === 'DELETE' || method === 'OPTIONS' || method === 'TRACE' || method === 'CONNECT');
  this.shouldKeepAlive = false;
  var headers = options.headers, flat = Array.isArray(headers);
  if (!flat) {
    if (headers) Object.keys(headers).forEach(function (k) { self.setHeader(k, headers[k]); });
    if (host && !this.getHeader('host') && setHost) {
      var hostHeader = host;
      if (hostHeader.indexOf(':') >= 0 && hostHeader[0] !== '[') hostHeader = '[' + hostHeader + ']';
      if (+port !== +defaultPort) hostHeader += ':' + port;
      this.setHeader('Host', hostHeader);
    }
    if (options.auth && !this.getHeader('Authorization')) this.setHeader('Authorization', 'Basic ' + Buffer.from(options.auth).toString('base64'));
  } else { for (var i = 0; i < headers.length; i += 2) { validateHeaderName(headers[i]); validateHeaderValue(headers[i], headers[i + 1]); } this._rawList = headers; }
  if (this.agent) { if (!this.agent.keepAlive && !Number.isFinite(this.agent.maxSockets)) this._last = true; else this.shouldKeepAlive = true; }
  this._options = options; this._ended = false; this._gotResponse = false;
  if (options.signal) {
    var signal = options.signal;
    if (typeof signal !== 'object' || !('aborted' in signal)) throw invalidType('options.signal', 'an instance of AbortSignal', signal);
    var onAbort = function () { self.destroy(Object.assign(new Error('The operation was aborted'), { name: 'AbortError', code: 'ABORT_ERR', cause: signal.reason })); };
    if (signal.aborted) nextTick(onAbort); else { signal.addEventListener('abort', onAbort, { once: true }); this.once('close', function () { signal.removeEventListener('abort', onAbort); }); }
  }
  if (this.timeout !== undefined) { var ms = this.timeout; this.once('socket', function (s) { s.setTimeout(ms); }); }
  var connectOptions = Object.assign({}, options, { headersHost: undefined });
  var hostValue = this.getHeader('host'); if (hostValue) connectOptions.headersHost = String(hostValue).replace(/:\d+$/, '').replace(/^\[|\]$/g, '');
  if (this.agent) this.agent.addRequest(this, connectOptions);
  else {
    var created;
    if (typeof options.createConnection === 'function') {
      var once = false, back = function (err, s) { if (once) return; once = true; if (err) nextTick(function () { self.onSocket(null, err); }); else self.onSocket(s); };
      try { created = options.createConnection(connectOptions, back); if (created && !once) { once = true; this.onSocket(created); } } catch (e) { nextTick(function () { self.onSocket(null, e); }); }
    } else { if (connectOptions.socketPath) connectOptions.path = connectOptions.socketPath; else delete connectOptions.path; this.onSocket((defaults.connect || net.createConnection)(connectOptions)); }
  }
}
Object.setPrototypeOf(ClientRequest.prototype, OutgoingMessage.prototype); Object.setPrototypeOf(ClientRequest, OutgoingMessage);
function urlToOptions(u) {
  var o = { protocol: u.protocol, hostname: u.hostname && u.hostname[0] === '[' ? u.hostname.slice(1, -1) : u.hostname, hash: u.hash, search: u.search, pathname: u.pathname, path: (u.pathname || '') + (u.search || ''), href: u.href };
  if (u.port !== '') o.port = Number(u.port);
  if (u.username || u.password) o.auth = decodeURIComponent(u.username) + ':' + decodeURIComponent(u.password);
  return o;
}
ClientRequest.prototype._makeHead = function () {
  if (this.method === 'CONNECT') this._hasBody = true;
  var self = this, plain = !this._rawList && this.method !== 'CONNECT' && !this.hasHeader('upgrade'), own = this.hasHeader('accept-encoding') || this._removed['accept-encoding'];
  this._decode = plain && !own ? zlibOf() : null;
  // What the original's requests carry when the script names none (User-Agent: this runtime's own). Not for a flat list of headers, which goes out as it is.
  return this._headLines(this.method + ' ' + this.path + ' HTTP/1.1', function (add) {
    if (!plain) return;
    if (self._hasBody && (self._wrote || self._contentLength > 0)) add('Content-Type', 'application/x-www-form-urlencoded');
    add('Accept', '*/*'); add('Accept-Language', 'en-US,en;q=0.9'); if (self._decode) add('Accept-Encoding', 'gzip, deflate'); add('User-Agent', 'node');
  });
};
ClientRequest.prototype._finished = function () { this._sentAll = true; this._maybeFree(); };
ClientRequest.prototype.onSocket = function (socket, err) {
  var self = this;
  nextTick(function () {
    if (self.destroyed || err) {                                 // given up before there was a connection: the events come now
      if (socket && !err) { if (self.agent && self.reusedSocket) socket.emit('free'); else socket.destroy(); }
      err = self._error || err;
      if (!self.aborted && !err) err = hangUp();
      self.destroyed = true; self._failed = true; self._closedOut = true;
      if (err) self.emit('error', loadError(self, err));
      self.emit('close');
      return;
    }
    self._attach(socket);
  });
};
ClientRequest.prototype._attach = function (socket) {
  var self = this, parser = new Parser(false), res = null, decoder = null;
  this.socket = socket; this.parser = parser; socket._httpMessage = this; parser.connectSent = this.method === 'CONNECT';
  function onData(d) { var e = parser.execute(d); if (e) { detach(); socket.destroy(); self._fail(e); } }
  function onEnd() {
    var e = parser.finish();
    if (e && res && !res.complete) { detach(); res.destroy(Object.assign(new Error('aborted'), { code: 'ECONNRESET' })); socket.destroy(); self._close(); return; }
    if (!self._gotResponse) { detach(); socket.destroy(); self._fail(hangUp()); return; }
    if (!socket.destroyed) socket.destroy();
  }
  function onClose() {
    detach();
    if (res && !res.complete) { if (!res.destroyed) res.destroy(Object.assign(new Error('aborted'), { code: 'ECONNRESET' })); self._close(); }
    else if (!self._gotResponse) self._fail(self._error || hangUp());
    else self._close();
  }
  function onError(e) { detach(); if (res && !res.complete) { res.destroy(e); self._close(); } else if (!self._gotResponse || !res) self._fail(loadError(self, e)); }
  function onTimeout() { self.emit('timeout'); }
  function detach() { socket.removeListener('data', onData); socket.removeListener('end', onEnd); socket.removeListener('close', onClose); socket.removeListener('error', onError); socket.removeListener('timeout', onTimeout); self._detach = null; }
  this._detach = detach;
  socket.on('data', onData); socket.on('end', onEnd); socket.on('close', onClose); socket.on('error', onError); socket.on('timeout', onTimeout);
  parser.onHead = function (info) {
    if (info.statusCode >= 100 && info.statusCode < 200 && info.statusCode !== 101) {          // informational: the real answer follows
      if (info.statusCode === 100) self.emit('continue');
      self.emit('information', { statusCode: info.statusCode, statusMessage: info.statusMessage, httpVersion: info.major + '.' + info.minor, httpVersionMajor: info.major, httpVersionMinor: info.minor, headers: headerObject(info.headers), rawHeaders: info.headers });
      parser._informational = true;
      return true;
    }
    parser._informational = false;
    res = new IncomingMessage(socket); fillMessage(res, info); res.req = self; self.res = res; self._gotResponse = true; res._keepAlive = info.keepAlive;
    if (info.upgrade) return false;
    var coding = self._decode && self.method !== 'HEAD' && info.statusCode !== 204 && info.statusCode !== 304 ? String(info.headersLower['content-encoding'] || '').toLowerCase().trim() : '', z = self._decode;
    decoder = coding === 'gzip' || coding === 'x-gzip' ? z.createGunzip({ flush: z.constants.Z_SYNC_FLUSH, finishFlush: z.constants.Z_SYNC_FLUSH }) : coding === 'deflate' ? z.createInflate() : null;
    if (decoder) decodeInto(res, decoder, socket);
    var ka = info.headersLower['keep-alive'], m = ka && /timeout=(\d+)/.exec(ka);
    if (m) socket._keepAliveMs = Math.max(0, +m[1] * 1000 - 1000);
    if (!info.keepAlive) self.shouldKeepAlive = false;
    if (self.aborted || !self.emit('response', res)) res._dump();
    return self.method === 'HEAD';
  };
  parser.onBody = function (chunk) { if (decoder && res && !res._dumped) { if (decoder.write(chunk) === false) socket.pause(); } else if (res && !res._dumped) { if (!res.push(chunk)) socket.pause(); } else if (res) res._consuming = true; };
  parser.onTrailers = function (list) { if (res) res.rawTrailers = list; };
  parser.onEnd = function () {
    if (parser._informational) { parser._informational = false; return; }
    res.complete = true; res._ended = true; if (decoder && !res._dumped) decoder.end(); else res.push(null);
    self._responseDone = true;
    res.once('end', function () { self._resEnded = true; self._maybeFree(); });
    if (res.readableEnded) { self._resEnded = true; }
    self._maybeFree();
  };
  parser.onUpgrade = function (info, rest) {
    var event = self.method === 'CONNECT' ? 'connect' : 'upgrade';
    detach(); res.complete = true; res.push(null); res.upgrade = true; socket._httpMessage = null; self._upgraded = true;
    socket.emit('agentRemove'); socket.setTimeout(0);
    if (self.listenerCount(event) > 0) { self.emit(event, res, socket, Buffer.from(rest)); self._close(); } else socket.destroy();
  };
  this.emit('socket', socket);
  function start() { if (!self.destroyed) self._flush(); }
  if (socket.connecting) socket.once('connect', start); else start();
};
// The request asked for a packed body by itself (Accept-Encoding above): the script gets it unpacked, the headers stay as they came, both as in the original.
function decodeInto(res, decoder, socket) {
  var read = res._read;
  res._read = function () { read.call(res); if (decoder.isPaused()) decoder.resume(); };
  decoder.on('data', function (d) { if (!res.destroyed && !res.push(d)) decoder.pause(); });
  decoder.on('drain', function () { if (!socket.destroyed) socket.resume(); });
  decoder.on('end', function () { if (!res.destroyed) res.push(null); });
  decoder.on('error', function (e) { if (!res.destroyed) res.destroy(e); });
  res.on('close', function () { if (!decoder.destroyed) decoder.destroy(); });
}
function hangUp() { return Object.assign(new Error('socket hang up'), { code: 'ECONNRESET' }); }
ClientRequest.prototype._fail = function (e) { if (this._failed || this._closedOut) return; this._failed = true; this._gotResponse = true; if (!this.destroyed) { this.destroyed = true; } this.emit('error', e); this._close(); };
ClientRequest.prototype._close = function () { if (this._closedOut) return; this._closedOut = true; this.destroyed = true; var self = this; nextTick(function () { nextTick(function () { self.emit('close'); }); }); };
// The answer is read and the request is sent: the connection goes back to the agent, or ends.
ClientRequest.prototype._maybeFree = function () {
  if (!this._responseDone || !this._resEnded || this._freed || this._upgraded) return;
  var socket = this.socket;
  if (!this._sentAll) { if (socket) socket.destroy(); return; }
  this._freed = true;
  if (this._detach) this._detach();
  if (!socket) return;
  socket._httpMessage = null;
  var self = this;
  if (this.shouldKeepAlive && this.agent && socket.writable && !socket.destroyed) {
    if (!socket._watching) {                                     // once per connection: while it waits for its next request an end, an error or stray bytes close it
      socket._watching = true; socket.on('error', freeError);
      socket.on('end', function () { if (socket._httpFree) socket.destroy(); }); socket.on('data', function () { if (socket._httpFree) socket.destroy(); });
    }
    socket.resume(); socket.emit('free');
  } else socket.destroy();
  this._close();
};
function freeError() {}
ClientRequest.prototype.abort = function () { if (this.aborted) return; this.aborted = true; var self = this; nextTick(function () { self.emit('abort'); }); this.destroy(); };
ClientRequest.prototype.destroy = function (err) {
  if (this.destroyed) return this;
  this.destroyed = true;
  var socket = this.socket, self = this, res = this.res;
  if (!socket) { this._error = err; return this; }               // onSocket tells
  if (this._detach) this._detach();
  if (res && !res.complete) { res.destroy(err || Object.assign(new Error('aborted'), { code: 'ECONNRESET' })); socket.destroy(); if (err) nextTick(function () { self.emit('error', err); }); }
  else if (!this._gotResponse) { socket.destroy(); this._failed = true; nextTick(function () { self.emit('error', err || hangUp()); }); }
  else if (!this._freed) socket.destroy();
  this._close();
  return this;
};
ClientRequest.prototype.setNoDelay = function (v) { if (this.socket) this.socket.setNoDelay(v); else this.once('socket', function (s) { s.setNoDelay(v); }); };
ClientRequest.prototype.setSocketKeepAlive = function (on, ms) { if (this.socket) this.socket.setKeepAlive(on, ms); else this.once('socket', function (s) { s.setKeepAlive(on, ms); }); };
ClientRequest.prototype.setTimeout = function (ms, cb) {
  var self = this;
  if (cb) this.once('timeout', cb);
  if (this.socket) this.socket.setTimeout(ms); else this.once('socket', function (s) { s.setTimeout(ms); });
  return this;
};
ClientRequest.prototype.getRawHeaderNames = OutgoingMessage.prototype.getRawHeaderNames;
function request(url, options, cb) { return new ClientRequest(url, options, cb); }
function get(url, options, cb) { var req = request(url, options, cb); req.end(); return req; }

clients['http:'] = { get agent() { return exports.globalAgent; }, protocol: 'http:', port: 80 };
exports.METHODS = METHODS.slice(); exports.STATUS_CODES = STATUS_CODES; exports.Agent = Agent; exports.ClientRequest = ClientRequest; exports.IncomingMessage = IncomingMessage; exports.OutgoingMessage = OutgoingMessage;
exports.Server = Server; exports.ServerResponse = ServerResponse; exports.createServer = createServer; exports.validateHeaderName = function (name) { validateHeaderName(name); }; exports.validateHeaderValue = validateHeaderValue;
exports.get = get; exports.request = request; exports.setMaxIdleHTTPParsers = function () {}; exports.maxHeaderSize = maxHeaderSize; exports.globalAgent = globalAgent;
Object.defineProperty(exports, '_https', { value: { setupServer: setupServer, serverMethods: serverMethods, ClientRequest: ClientRequest, Agent: Agent, urlToOptions: urlToOptions, clients: clients }, enumerable: false });
