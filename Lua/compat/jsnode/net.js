// require('net'): TCP and unix-domain sockets as Node 20's net (Socket is a Duplex, Server an EventEmitter), on the non-blocking sockets of ffi_jsnet.c (XtouchPR's own code).
var sock = internal.require('jsnet_sock'), N = sock.N, stream = internal.require('stream'), Duplex = stream.Duplex, EE = internal.require('events').EventEmitter;
var Buffer = internal.require('buffer').Buffer, invalidType = internal.invalidType, coded = internal.coded, nextTick = internal.process.nextTick, timers = internal.timers;
var autoSelect = true, autoSelectTimeout = 250;
function isPipeName(s) { return typeof s === 'string' && +s !== (+s >>> 0) && s !== ''; }
function toPort(p) {
  if (typeof p === 'number' && p === (p >>> 0) && p <= 65535) return p;
  if (typeof p === 'string' && p.trim() !== '' && +p === (+p >>> 0) && +p <= 65535) return +p;
  return -1;
}
function badPort(p, name) {
  var text = typeof p === 'string' ? "type string ('" + p + "')" : typeof p === 'number' ? 'type number (' + p + ')' : internal.describe(p).replace(/^ Received /, '');
  return coded(RangeError, 'ERR_SOCKET_BAD_PORT', (name || 'Port') + ' should be >= 0 and < 65536. Received ' + text + '.');
}
// The original's texts: connect() ends without a full stop, listen() with one and names the call.
function connectPort(p) { var n = toPort(p); if (n < 0) throw coded(RangeError, 'ERR_SOCKET_BAD_PORT', 'Port should be >= 0 and < 65536. Received ' + String(p)); return n; }
function listenPort(p) { var n = toPort(p); if (n < 0) throw Object.assign(coded(RangeError, 'ERR_SOCKET_BAD_PORT', 'Port should be >= 0 and < 65536. Received ' + String(p) + '.'), { syscall: 'listen' }); return n; }
// What connect() needs before anything is done; count: how many arguments the caller gave.
function checkConnect(options, count) {
  if (options.path !== undefined && options.path !== null) { if (typeof options.path !== 'string') throw invalidType('options.path', 'of type string', options.path); return -1; }
  if (options.port === undefined || options.port === null) throw coded(TypeError, 'ERR_MISSING_ARGS', count ? 'The "port" argument must be specified' : 'The "options" or "port" argument must be specified');
  var port = connectPort(options.port);
  if (options.host !== undefined && options.host !== null && typeof options.host !== 'string') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "options.host" argument must be of type string. Received type ' + typeof options.host);
  return port;
}
// The system's own words (strerror of iOS), which are the messages of the original; code, errno, address and port stay as Node has them. Seen there: refused, in use. The others follow the same rule.
var systemText = { ECONNREFUSED: 'Connection refused', EADDRINUSE: 'Address already in use', EADDRNOTAVAIL: "Can't assign requested address", ETIMEDOUT: 'Operation timed out', ENETUNREACH: 'Network is unreachable', ENETDOWN: 'Network is down', EHOSTUNREACH: 'No route to host',
  EHOSTDOWN: 'Host is down', EACCES: 'Permission denied', ENOENT: 'No such file or directory', ECONNRESET: 'Connection reset by peer' };
function worded(e) { if (systemText[e.code]) e.message = systemText[e.code]; return e; }
function checkPort(p, name) { if ((typeof p !== 'number' && typeof p !== 'string') || toPort(p) < 0) throw badPort(p, name); return toPort(p); }
// connect(options[, cb]) / connect(port[, host][, cb]) / connect(path[, cb]) -> [options, cb]
function normalizeArgs(args) {
  if (args.length === 0) return [{}, null];
  var arg0 = args[0], options = {};
  if (typeof arg0 === 'object' && arg0 !== null) options = arg0;
  else if (isPipeName(arg0)) options.path = arg0;
  else { options.port = arg0; if (args.length > 1 && typeof args[1] === 'string') options.host = args[1]; }
  var cb = args[args.length - 1];
  return [options, typeof cb === 'function' ? cb : null];
}

function Socket(options) {
  if (!(this instanceof Socket)) return new Socket(options);
  if (typeof options === 'number') options = { fd: options };
  else options = Object.assign({}, options);
  options.allowHalfOpen = !!options.allowHalfOpen; options.emitClose = false; options.autoDestroy = true; options.decodeStrings = false;
  this.connecting = false; this._hadError = false; this._handle = null; this._host = null; this._peer = null; this._local = null; this._pendingWrite = null; this._timer = null; this.timeout = undefined;
  this.bytesRead = 0; this._bytesWritten = 0; this._server = null; this._closing = false; this._connectCount = 0;
  Duplex.call(this, options);
  if (options.fd !== undefined && options.fd !== null) {
    if (typeof options.fd !== 'number' || options.fd < 0) throw internal.outOfRange('options.fd', '>= 0 && <= 2147483647', options.fd);
    throw coded(Error, 'ERR_INVALID_FD_TYPE', 'Unsupported fd type: UNKNOWN');          // a descriptor from outside the runtime: nothing here can tell what it is
  }
  this.on('end', onReadableEnd);
  if (options._fd !== undefined) { attach(this, options._fd); if (options._pause) this.pause(); else this.read(0); }          // the data starts to come in: an end is noticed without a reader
  if (options.signal) stream.addAbortSignal(options.signal, this);
}
Object.setPrototypeOf(Socket.prototype, Duplex.prototype); Object.setPrototypeOf(Socket, Duplex);
function onReadableEnd() { if (!this.allowHalfOpen) this.write = writeAfterFIN; }
function writeAfterFIN(chunk, encoding, cb) {
  if (!this.writableEnded) return Duplex.prototype.write.call(this, chunk, encoding, cb);
  if (typeof encoding === 'function') { cb = encoding; encoding = null; }
  var er = coded(Error, 'EPIPE', 'This socket has been ended by the other party');
  if (typeof cb === 'function') nextTick(cb, er);
  this.destroy(er);
  return false;
}
function attach(self, fd) {
  var h = self._handle = new sock.Handle(fd);
  h.onread = function () { onReadable(self); };
  h.onwrite = function () { onWritable(self); };
}
function touch(self) { if (self._timer) self._timer.refresh(); }
function onReadable(self) {
  var h = self._handle;
  if (!h || h.fd < 0) return;
  for (var round = 0; round < 64; round++) {
    var n = self._readBytes(sock.scratch);
    if (n === -N.EAGAIN || n === -N.EWOULDBLOCK || n === null) return;
    if (n < 0) { self.destroy(sock.errnoError(n, 'read')); return; }
    touch(self);
    if (n === 0) { h.want(false, null); self.push(null); self.read(0); return; }
    self.bytesRead += n;
    if (!self.push(Buffer.from(sock.scratch.subarray(0, n)))) { h.want(false, null); return; }
    if (self._handle !== h || h.fd < 0 || !self._buffered()) return;          // a layer above the descriptor (TLS) may hold more than the system shows
  }
}
// The bytes under the stream: a subclass (TLS) puts its own layer here. null: nothing now, no error.
Socket.prototype._readBytes = function (into) { return N.read(this._handle.fd, into, 0, into.length); };
Socket.prototype._buffered = function () { return false; };
Socket.prototype._writeBytes = function (bytes, offset, length) { return N.write(this._handle.fd, bytes, offset, length); };
function onWritable(self) {
  if (self.connecting) { afterConnect(self); return; }
  flush(self);
}
function flush(self) {
  var p = self._pendingWrite, h = self._handle;
  if (!h || h.fd < 0) return;
  if (!p) { h.want(null, false); return; }
  while (p.index < p.chunks.length) {
    var b = p.chunks[p.index], n = self._writeBytes(b, p.offset, b.length - p.offset);
    if (n === -N.EAGAIN || n === -N.EWOULDBLOCK || n === null) { h.want(null, true); return; }
    if (n < 0) { self._pendingWrite = null; h.want(null, false); p.cb(sock.errnoError(n, 'write')); return; }
    self._bytesWritten += n; p.offset += n;
    if (p.offset === b.length) { p.index++; p.offset = 0; }
    else { h.want(null, true); return; }
  }
  self._pendingWrite = null;
  h.want(null, false);
  touch(self);
  p.cb();
}
Socket.prototype._read = function (n) {
  var self = this;
  if (this.connecting || !this._handle) this.once('connect', function () { self._read(n); });
  else if (this._handle.fd >= 0) {
    this._handle.want(true, null);
    if (this._buffered()) timers.setImmediate(function () { if (self._handle && self._handle.r) onReadable(self); });
  }
};
function writeGeneric(self, chunks, cb) {
  if (self.connecting) { self._queued = { chunks: chunks, cb: cb }; self.once('connect', function () { var q = self._queued; self._queued = null; if (q) writeGeneric(self, q.chunks, q.cb); }); return; }
  if (!self._handle || self._handle.fd < 0) { cb(coded(Error, 'ERR_SOCKET_CLOSED', 'Socket is closed')); return; }
  self._pendingWrite = { chunks: chunks, index: 0, offset: 0, cb: cb };
  flush(self);
}
function bytesOf(chunk, encoding) { return typeof chunk === 'string' ? Buffer.from(chunk, encoding) : chunk; }
Socket.prototype._write = function (chunk, encoding, cb) { writeGeneric(this, [bytesOf(chunk, encoding)], cb); };
Socket.prototype._writev = function (chunks, cb) { writeGeneric(this, chunks.map(function (c) { return bytesOf(c.chunk, c.encoding); }), cb); };
Socket.prototype._final = function (cb) {
  var self = this;
  if (this.connecting) { this.once('connect', function () { self._final(cb); }); return; }
  if (!this._handle || this._handle.fd < 0) { cb(); return; }
  this._shutdown(cb);
};
Socket.prototype._shutdown = function (cb) {
  var r = N.shutdown(this._handle.fd, 1);
  if (r < 0 && r !== -N.ENOTCONN) cb(sock.errnoError(r, 'shutdown')); else cb();
};
Socket.prototype._destroy = function (err, cb) {
  var self = this;
  this.connecting = false;
  if (this._timer) { timers.clearTimeout(this._timer); this._timer = null; }
  if (this._attempt) { this._attempt.cancel(); this._attempt = null; }
  var hadHandle = !!this._handle;
  if (this._handle) { this._release(); this._handle.close(); this._handle = null; }
  var pending = this._pendingWrite;
  this._pendingWrite = null;
  cb(err);
  if (pending) nextTick(pending.cb, err || coded(Error, 'ERR_STREAM_DESTROYED', 'Cannot call write after a stream was destroyed'));
  var isException = !!err;
  if (hadHandle) timers.setImmediate(function () { self.emit('close', isException); });
  else nextTick(function () { self.emit('close', isException); });
  if (this._server) { var s = this._server; this._server = null; s._connections--; s._sockets.delete(this); if (s._emitCloseIfDrained) s._emitCloseIfDrained(); }
};
Socket.prototype._release = function () {};
Socket.prototype.destroySoon = function () { if (this.writable) this.end(); if (this.writableFinished) this.destroy(); else this.once('finish', this.destroy); };
Socket.prototype.resetAndDestroy = function () {
  if (this._handle && this._handle.fd >= 0) { this.resetAndClosing = true; return this.destroy(); }
  return this.destroy(coded(Error, 'ERR_SOCKET_CLOSED', 'Socket is closed'));
};
Socket.prototype.setTimeout = function (msecs, callback) {
  if (this.destroyed) return this;
  if (typeof msecs !== 'number') throw invalidType('msecs', 'of type number', msecs);
  if (!(msecs >= 0) || msecs === Infinity) throw internal.outOfRange('msecs', 'a non-negative finite number', msecs);
  if (callback !== undefined && typeof callback !== 'function') throw invalidType('callback', 'of type function', callback);
  var self = this;
  this.timeout = msecs;
  if (this._timer) { timers.clearTimeout(this._timer); this._timer = null; }
  if (msecs === 0) { if (callback) this.removeListener('timeout', callback); }
  else {
    this._timer = timers.setTimeout(function () { self._timer = null; self.emit('timeout'); }, msecs);
    if (callback) this.once('timeout', callback);
  }
  return this;
};
Socket.prototype.setNoDelay = function (enable) { enable = enable === undefined ? true : !!enable; if (this._handle && this._handle.fd >= 0 && !this._path) N.option(this._handle.fd, 'nodelay', enable); else this._noDelay = enable; return this; };
Socket.prototype.setKeepAlive = function (enable, initialDelay) {
  enable = !!enable; initialDelay = ~~((initialDelay || 0) / 1000);
  if (this._handle && this._handle.fd >= 0 && !this._path) N.option(this._handle.fd, 'keepalive', enable, initialDelay); else this._keepAlive = [enable, initialDelay];
  return this;
};
Socket.prototype.address = function () {
  if (!this._handle || this._handle.fd < 0) return {};
  if (!this._local) { var r = N.name(this._handle.fd, false); if (typeof r === 'number') return {}; this._local = r[2] === 'unix' ? {} : { address: r[0], family: r[2], port: r[1] }; }
  return this._local;
};
Socket.prototype.ref = function () { return this; };
Socket.prototype.unref = function () { return this; };
function peer(self) {
  if (!self._handle || self._handle.fd < 0 || self.connecting) return self._peer || {};
  if (!self._peer) { var r = N.name(self._handle.fd, true); self._peer = typeof r === 'number' || r[2] === 'unix' ? {} : { address: r[0], family: r[2], port: r[1] }; }
  return self._peer;
}
function prop(name, get) { Object.defineProperty(Socket.prototype, name, { configurable: true, enumerable: false, get: get }); }
prop('remoteAddress', function () { return peer(this).address; });
prop('remoteFamily', function () { return peer(this).family; });
prop('remotePort', function () { return peer(this).port; });
prop('localAddress', function () { return this.address().address; });
prop('localPort', function () { return this.address().port; });
prop('localFamily', function () { return this.address().family; });
prop('bytesWritten', function () {
  var n = this._bytesWritten, w = this._writableState, p = this._pendingWrite;
  if (!w) return undefined;
  w.getBuffer().forEach(function (el) { n += el.chunk instanceof Uint8Array ? el.chunk.length : Buffer.byteLength(el.chunk, el.encoding); });
  if (p) for (var i = p.index; i < p.chunks.length; i++) n += p.chunks[i].length - (i === p.index ? p.offset : 0);
  if (this._queued) this._queued.chunks.forEach(function (c) { n += c.length; });
  return n;
});
prop('pending', function () { return !this._handle || this.connecting; });
prop('readyState', function () {
  if (this.connecting) return 'opening';
  if (this.readable && this.writable) return 'open';
  if (this.readable && !this.writable) return 'readOnly';
  if (!this.readable && this.writable) return 'writeOnly';
  return 'closed';
});
prop('bufferSize', function () { return this._handle ? this.writableLength : undefined; });
prop('_connecting', function () { return this.connecting; });

Socket.prototype.connect = function () {
  var normalized = Array.isArray(arguments[0]) && arguments[0]._normalized ? arguments[0] : normalizeArgs(arguments), options = normalized[0], cb = normalized[1], self = this;
  if (cb !== null) this.once('connect', cb);
  if (this._handle) { this._handle.close(); this._handle = null; }
  if (this.destroyed || this._readableState.endEmitted || this._writableState.finished) { this._undestroy(); this._readableState.ended = false; this._readableState.endEmitted = false; this._writableState.ending = false; this._writableState.ended = false; this._writableState.finished = false; this._hadError = false; }
  this._peer = null; this._local = null;
  var path = options.path;
  if (path !== undefined && path !== null) {
    if (typeof path !== 'string') throw invalidType('options.path', 'of type string', path);
    this.connecting = true; this._path = path;
    nextTick(function () { if (self.connecting) tryConnect(self, [{ address: path, family: 1, port: -1 }], 0, []); });
    return this;
  }
  var port = checkConnect(options, normalized._count === undefined ? arguments.length : normalized._count);
  var host = options.host || 'localhost', family = options.family | 0, localAddress = options.localAddress, localPort = options.localPort;
  if (localAddress && !sock.isIP(localAddress)) throw coded(TypeError, 'ERR_INVALID_IP_ADDRESS', 'Invalid IP address: ' + localAddress);
  if (localPort !== undefined && typeof localPort !== 'number') throw invalidType('options.localPort', 'of type number', localPort);
  if (options.lookup !== undefined && typeof options.lookup !== 'function') throw invalidType('options.lookup', 'of type function', options.lookup);
  if (options.timeout) this.setTimeout(options.timeout);
  if (options.noDelay) this._noDelay = true;
  if (options.keepAlive) this._keepAlive = [true, ~~((options.keepAliveInitialDelay || 0) / 1000)];
  this.connecting = true; this._host = host; this._path = null;
  this._bind = localAddress || localPort ? [localAddress, localPort | 0] : null;
  var ip = sock.isIP(host);
  if (ip) { nextTick(function () { if (self.connecting) tryConnect(self, [{ address: host, family: ip, port: port }], 0, []); }); return this; }
  var all = options.autoSelectFamily === undefined ? autoSelect : !!options.autoSelectFamily, lookup = options.lookup || internal.require('dns').lookup;
  lookup(host, { family: family, hints: options.hints || 0, all: all }, function (err, address, fam) {
    if (!all) { self.emit('lookup', err, address, fam, host); if (!err) address = [{ address: address, family: fam }]; }
    else if (!err) address.forEach(function (a) { self.emit('lookup', null, a.address, a.family, host); });
    else self.emit('lookup', err, undefined, undefined, host);
    if (!self.connecting) return;
    if (err) { nextTick(function () { self.destroy(err); }); return; }
    var list = address.filter(function (a) { return (a.family === 4 || a.family === 6) && sock.isIP(a.address); }).map(function (a) { return { address: a.address, family: a.family, port: port }; });
    if (!list.length) { self.destroy(coded(TypeError, 'ERR_INVALID_IP_ADDRESS', 'Invalid IP address: ' + (address[0] && address[0].address))); return; }
    tryConnect(self, list, 0, []);
  });
  return this;
};
// The addresses in turn: the first that answers is the connection.
function tryConnect(self, list, index, errors) {
  var target = list[index], fd = N.socket(target.family, 1);
  function fail(errno) {
    var e = target.family === 1 ? worded(sock.hostPortError(errno, 'connect', target.address)) : worded(sock.hostPortError(errno, 'connect', target.address, target.port));
    if (self._handle) { self._handle.close(); self._handle = null; }
    errors.push(e);
    if (index + 1 < list.length) { tryConnect(self, list, index + 1, errors); return; }
    if (errors.length > 1) Object.defineProperty(errors[0], 'errors', { value: errors, configurable: true, writable: true });          // one plain error, the first, as the original; Node wraps them in an AggregateError
    self.destroy(errors[0]);
  }
  self._fail = fail; self._target = target;
  if (fd < 0) { fail(fd); return; }
  attach(self, fd);
  if (self._bind && target.family !== 1) {
    var b = N.bind(fd, self._bind[0] || (target.family === 6 ? '::' : '0.0.0.0'), self._bind[1], false, false);
    if (b < 0) { var e = sock.hostPortError(b, 'bind', self._bind[0], self._bind[1]); self._handle.close(); self._handle = null; self.destroy(e); return; }
  }
  var r = target.family === 1 ? N.connect(fd, target.address) : N.connect(fd, target.address, target.port);
  if (r < 0 && r !== -N.EINPROGRESS) { fail(r); return; }
  self._connectCount++;
  self._handle.want(false, true);
}
function afterConnect(self) {
  var h = self._handle, e = N.error(h.fd);
  h.want(false, false);
  if (e) { self._fail(-e); return; }
  var target = self._target;
  self.connecting = false; self._fail = null;
  if (target.family !== 1) {
    if (self._noDelay) N.option(h.fd, 'nodelay', true);
    if (self._keepAlive) N.option(h.fd, 'keepalive', self._keepAlive[0], self._keepAlive[1]);
    self._peer = { address: target.address, family: target.family === 6 ? 'IPv6' : 'IPv4', port: target.port };
  }
  touch(self);
  self._connected();
}
// Told when the bytes can flow: a subclass (TLS) shakes hands first.
Socket.prototype._connected = function () {
  this.emit('connect'); this.emit('ready');
  if (this.readable && !this.isPaused()) this.read(0);
};

function Server(options, connectionListener) {
  if (!(this instanceof Server)) return new Server(options, connectionListener);
  EE.call(this);
  if (typeof options === 'function') { connectionListener = options; options = {}; this.on('connection', connectionListener); }
  else if (options == null || typeof options === 'object') { options = Object.assign({}, options); if (typeof connectionListener === 'function') this.on('connection', connectionListener); }
  else throw invalidType('options', 'of type object', options);
  this._connections = 0; this._handle = null; this._sockets = new Set(); this._path = null; this._address = null; this.listening = false; this.maxConnections = undefined;
  this.allowHalfOpen = !!options.allowHalfOpen; this.pauseOnConnect = !!options.pauseOnConnect; this.noDelay = !!options.noDelay; this.keepAlive = !!options.keepAlive;
  this.keepAliveInitialDelay = ~~((options.keepAliveInitialDelay || 0) / 1000); this.highWaterMark = options.highWaterMark;
}
Object.setPrototypeOf(Server.prototype, EE.prototype); Object.setPrototypeOf(Server, EE);
Server.prototype.listen = function () {
  var normalized = normalizeArgs(arguments), options = normalized[0], cb = normalized[1], self = this;
  if (this._handle) throw coded(Error, 'ERR_SERVER_ALREADY_LISTEN', 'Listen method has been called more than once without closing.');
  if (cb !== null) this.once('listening', cb);
  var backlogAt = typeof arguments[0] === 'object' && arguments[0] !== null ? -1 : isPipeName(arguments[0]) ? 1 : typeof arguments[1] === 'string' ? 2 : 1;
  var backlog = backlogAt > 0 && typeof arguments[backlogAt] === 'number' ? arguments[backlogAt] : options.backlog;
  if (typeof backlog !== 'number') backlog = 511;
  if (arguments.length === 0 || typeof arguments[0] === 'function' || (options.port === undefined && 'port' in options && !options.path) || options.port === null) { listenOn(this, null, 0, backlog, options); return this; }
  if (typeof options.port === 'number' || typeof options.port === 'string') {
    var port = listenPort(options.port);
    if (options.host && !sock.isIP(options.host)) {
      this._handle = true;          // taken: the name is being looked up
      internal.require('dns').lookup(options.host, function (err, address) {
        if (self._handle !== true) return;
        self._handle = null;
        if (err) self.emit('error', err); else listenOn(self, address, port, backlog, options);
      });
    } else listenOn(this, options.host || null, port, backlog, options);
    return this;
  }
  if (options.path && isPipeName(options.path)) { listenOn(this, options.path, -1, backlog, options); return this; }
  throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'options' must have the property \"port\" or \"path\". Received " + internal.require('util').inspect(options));
};
function listenOn(self, address, port, backlog, options) {
  var fd, r, family, tried = address;
  if (port < 0) { family = 1; fd = N.socket(1, 1); r = fd < 0 ? fd : N.bind(fd, address); }
  else if (address === null) {          // every address: IPv6 with IPv4 mapped where the system has IPv6
    family = 6; fd = N.socket(6, 1); tried = '::';
    r = fd < 0 ? fd : N.bind(fd, '::', port, true, !!options.ipv6Only);
    if (r < 0 && r !== -N.EADDRINUSE) { if (fd >= 0) N.close(fd); family = 4; tried = '0.0.0.0'; fd = N.socket(4, 1); r = fd < 0 ? fd : N.bind(fd, '0.0.0.0', port, true, false); }
  } else { family = sock.isIP(address) === 6 ? 6 : 4; fd = N.socket(family, 1); r = fd < 0 ? fd : N.bind(fd, address, port, true, !!options.ipv6Only); }
  if (r >= 0) r = N.listen(fd, backlog);
  if (r < 0) {
    if (fd >= 0) N.close(fd);
    var e = worded(sock.uvHostPortError(r, 'listen', tried, port));
    nextTick(function () { self.emit('error', e); });
    return;
  }
  var h = self._handle = new sock.Handle(fd);
  self._path = port < 0 ? address : null; self._address = null; self.listening = true;
  h.onread = function () { onConnection(self); };
  h.want(true, false);
  nextTick(function () { if (self._handle === h) self.emit('listening'); });
}
function onConnection(self) {
  var h = self._handle;
  if (!h || h.fd < 0) return;
  var fd = N.accept(h.fd);
  if (fd < 0) { if (fd !== -N.EAGAIN && fd !== -N.EWOULDBLOCK && fd !== -N.ECONNABORTED) self.emit('error', sock.errnoError(fd, 'accept')); return; }
  if (self.maxConnections !== undefined && self._connections >= self.maxConnections) {
    var name = N.name(fd, true), local = N.name(fd, false), data = typeof name === 'number' || name[2] === 'unix' ? {} : { localAddress: local[0], localPort: local[1], localFamily: local[2], remoteAddress: name[0], remotePort: name[1], remoteFamily: name[2] };
    N.close(fd);
    self.emit('drop', data);
    return;
  }
  var s = self._makeSocket(fd);
  if (!self._path) { if (self.noDelay) N.option(fd, 'nodelay', true); if (self.keepAlive) N.option(fd, 'keepalive', true, self.keepAliveInitialDelay); } else s._path = self._path;
  self._connections++; self._sockets.add(s);
  s.server = self; s._server = self;
  self._accepted(s);
}
Server.prototype._makeSocket = function (fd) {
  return new Socket({ _fd: fd, allowHalfOpen: this.allowHalfOpen, highWaterMark: this.highWaterMark, _pause: this.pauseOnConnect });
};
Server.prototype._accepted = function (s) { this.emit('connection', s); };
Server.prototype.address = function () {
  if (!this._handle || this._handle === true) return null;
  if (this._path) return this._path;
  if (!this._address) { var r = N.name(this._handle.fd, false); if (typeof r === 'number') return null; this._address = { address: r[0], family: r[2], port: r[1] }; }
  return this._address;
};
Server.prototype.close = function (cb) {
  var self = this;
  if (typeof cb === 'function') {
    if (!this._handle) this.once('close', function () { cb(coded(Error, 'ERR_SERVER_NOT_RUNNING', 'Server is not running.')); });
    else this.once('close', cb);
  }
  if (this._handle && this._handle !== true) {
    this._handle.close();
    if (this._path) { try { internal.host.unlink(this._path); } catch (e) { /* gone already */ } }
  }
  this._handle = null; this.listening = false;
  this._emitCloseIfDrained();
  return this;
};
Server.prototype._emitCloseIfDrained = function () {
  var self = this;
  if (this._handle || this._connections) return;
  nextTick(function () { if (!self._handle && !self._connections) self.emit('close'); });
};
Server.prototype.getConnections = function (cb) { var n = this._connections; if (typeof cb === 'function') nextTick(cb, null, n); return this; };
Server.prototype.ref = function () { return this; };
Server.prototype.unref = function () { return this; };
Server.prototype[EE.captureRejectionSymbol] = function (err, event, sock_) { if (event === 'connection') sock_.destroy(err); else this.emit('error', err); };
Object.defineProperty(Server.prototype, 'connections', { configurable: true, get: function () { return this._connections; } });

function createServer(options, connectionListener) { return new Server(options, connectionListener); }
function connect() {
  var normalized = normalizeArgs(arguments), options = normalized[0];
  normalized._normalized = true; normalized._count = arguments.length;
  var socket = new Socket(options);
  if (options.timeout) socket.setTimeout(options.timeout);
  return socket.connect(normalized);
}

// ---- SocketAddress, BlockList
function v4number(s) { return s.split('.').reduce(function (a, b) { return a * 256n + BigInt(+b); }, 0n); }
function v6number(s) {
  s = s.replace(/%.*$/, '');
  var m = /^(.*:)(\d+)\.(\d+)\.(\d+)\.(\d+)$/.exec(s);
  if (m) s = m[1] + ((+m[2] << 8) | +m[3]).toString(16) + ':' + ((+m[4] << 8) | +m[5]).toString(16);
  var halves = s.split('::'), left = halves[0] ? halves[0].split(':') : [], right = halves.length > 1 && halves[1] ? halves[1].split(':') : [];
  var words = halves.length > 1 ? left.concat(new Array(8 - left.length - right.length).fill('0'), right) : left;
  return words.reduce(function (a, w) { return (a << 16n) | BigInt(parseInt(w, 16)); }, 0n);
}
function SocketAddress(options) {
  if (!(this instanceof SocketAddress)) throw new TypeError("Class constructor SocketAddress cannot be invoked without 'new'");
  if (options !== undefined && (options === null || typeof options !== 'object')) throw invalidType('options', 'of type object', options);
  options = options || {};
  var family = options.family === undefined ? 'ipv4' : options.family, address = options.address === undefined ? (String(family).toLowerCase() === 'ipv6' ? '::' : '127.0.0.1') : options.address;
  var port = options.port === undefined ? 0 : options.port, flowlabel = options.flowlabel === undefined ? 0 : options.flowlabel;
  if (typeof family !== 'string' || ['ipv4', 'ipv6'].indexOf(family.toLowerCase()) < 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.family' is invalid. Received " + internal.require('util').inspect(family));
  if (typeof address !== 'string') throw invalidType('options.address', 'of type string', address);
  if (toPort(port) < 0 || typeof port !== 'number') throw badPort(port, 'options.port');
  if (sock.isIP(address) !== (family.toLowerCase() === 'ipv6' ? 6 : 4)) throw coded(TypeError, 'ERR_INVALID_ADDRESS', 'Invalid address');
  this._d = { address: address, port: port, family: family.toLowerCase(), flowlabel: flowlabel };
}
['address', 'port', 'family', 'flowlabel'].forEach(function (k) { Object.defineProperty(SocketAddress.prototype, k, { configurable: true, enumerable: true, get: function () { return this._d[k]; } }); });
SocketAddress.prototype.toJSON = function () { return { address: this.address, port: this.port, family: this.family, flowlabel: this.flowlabel }; };
// The original checks nothing here: digits after the only colon are the port, more colons make it IPv6 (asked 2026-12-27).
SocketAddress.parse = function parse(input) {
  if (typeof input !== 'string' || !input) return undefined;
  var m, d = { address: input, port: 0, family: input.indexOf(':') < 0 ? 'ipv4' : 'ipv6', flowlabel: 0 };
  if (input[0] === '[') { m = /^\[([^\]]*)\](?::(\d+))?$/.exec(input); if (!m) return undefined; d.address = m[1]; d.port = m[2] ? +m[2] : 0; d.family = 'ipv6'; }
  else if ((m = /^([^:]+):(\d+)$/.exec(input))) { d.address = m[1]; d.port = +m[2]; d.family = 'ipv4'; }
  var a = Object.create(SocketAddress.prototype); a._d = d; return a;
};
SocketAddress.isSocketAddress = function (v) { return v instanceof SocketAddress; };
function addressOf(address, family, name) {
  if (address instanceof SocketAddress) return address;
  if (typeof address !== 'string') throw invalidType(name || 'address', 'of type string', address);
  if (typeof family !== 'string') throw invalidType('family', 'of type string', family);
  return new SocketAddress({ address: address, family: family });
}
function numberOf(a) { return a.family === 'ipv6' ? v6number(a.address) : v4number(a.address); }
function BlockList() { if (!(this instanceof BlockList)) throw new TypeError("Class constructor BlockList cannot be invoked without 'new'"); this._rules = []; }
BlockList.prototype.addAddress = function (address, family) { var a = addressOf(address, family === undefined ? 'ipv4' : family); this._rules.push({ kind: 'Address', family: a.family, from: numberOf(a), to: numberOf(a), text: 'Address: ' + (a.family === 'ipv6' ? 'IPv6' : 'IPv4') + ' ' + a.address }); };
BlockList.prototype.addRange = function (start, end, family) {
  var a = addressOf(start, family === undefined ? 'ipv4' : family, 'start'), b = addressOf(end, family === undefined ? 'ipv4' : family, 'end');
  if (numberOf(a) > numberOf(b)) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'start' must come before end. Received " + internal.require('util').inspect(a));
  this._rules.push({ kind: 'Range', family: a.family, from: numberOf(a), to: numberOf(b), text: 'Range: ' + (a.family === 'ipv6' ? 'IPv6' : 'IPv4') + ' ' + a.address + '-' + b.address });
};
BlockList.prototype.addSubnet = function (net, prefix, family) {
  var a = addressOf(net, family === undefined ? 'ipv4' : family, 'network'), bits = a.family === 'ipv6' ? 128 : 32;
  if (typeof prefix !== 'number') throw invalidType('prefix', 'of type number', prefix);
  if (!Number.isInteger(prefix) || prefix < 0 || prefix > bits) throw internal.outOfRange('prefix', '>= 0 && <= ' + bits, prefix);
  var size = 1n << BigInt(bits - prefix), from = numberOf(a) / size * size;
  this._rules.push({ kind: 'Subnet', family: a.family, from: from, to: from + size - 1n, text: 'Subnet: ' + (a.family === 'ipv6' ? 'IPv6' : 'IPv4') + ' ' + a.address + '/' + prefix });
};
BlockList.prototype.check = function (address, family) {
  var a;
  try { a = addressOf(address, family === undefined ? 'ipv4' : family); } catch (e) { if (e.code === 'ERR_INVALID_ARG_TYPE') throw e; return false; }
  var n = numberOf(a), fam = a.family;
  if (fam === 'ipv6' && (n >> 32n) === 0xffffn) { var n4 = n & 0xffffffffn; if (this._rules.some(function (r) { return r.family === 'ipv4' && n4 >= r.from && n4 <= r.to; })) return true; }
  return this._rules.some(function (r) { return r.family === fam && n >= r.from && n <= r.to; });
};
Object.defineProperty(BlockList.prototype, 'rules', { configurable: true, enumerable: true, get: function () { return this._rules.map(function (r) { return r.text; }); } });
BlockList.prototype.toJSON = function toJSON() { return this.rules; };
BlockList.prototype.fromJSON = function fromJSON(data) {      // the texts of toJSON, as a list or as JSON; what is no rule is passed over
  if (typeof data === 'string') data = JSON.parse(data);
  if (!Array.isArray(data)) return;
  data.forEach(function (text) {
    var m = /^(Address|Range|Subnet): IPv([46]) (\S+)$/.exec(String(text)); if (!m) return;
    var family = 'ipv' + m[2], p = m[3].split(m[1] === 'Range' ? '-' : '/');
    if (m[1] === 'Address') this.addAddress(m[3], family); else if (m[1] === 'Range') this.addRange(p[0], p[1], family); else this.addSubnet(p[0], +p[1], family);
  }, this);
};
BlockList.isBlockList = function (v) { return v instanceof BlockList; };

module.exports = { createServer: createServer, connect: connect, createConnection: connect, isIP: sock.isIP, isIPv4: sock.isIPv4, isIPv6: sock.isIPv6, Socket: Socket, Stream: Socket, Server: Server, SocketAddress: SocketAddress, BlockList: BlockList,
  getDefaultAutoSelectFamily: function getDefaultAutoSelectFamily() { return autoSelect; },
  setDefaultAutoSelectFamily: function setDefaultAutoSelectFamily(v) { if (typeof v !== 'boolean') throw invalidType('value', 'of type boolean', v); autoSelect = v; },
  getDefaultAutoSelectFamilyAttemptTimeout: function getDefaultAutoSelectFamilyAttemptTimeout() { return autoSelectTimeout; },
  setDefaultAutoSelectFamilyAttemptTimeout: function setDefaultAutoSelectFamilyAttemptTimeout(v) { if (typeof v !== 'number') throw invalidType('value', 'of type number', v); if (!Number.isInteger(v) || v < 1) throw internal.outOfRange('value', '>= 1 && <= 2147483647', v); autoSelectTimeout = v < 10 ? 10 : v; },
  _normalizeArgs: normalizeArgs, _toPort: toPort, _badPort: badPort, _checkConnect: checkConnect };
