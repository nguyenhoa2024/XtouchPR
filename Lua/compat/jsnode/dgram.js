// require('dgram'): UDP sockets as Node 20's dgram, on the non-blocking sockets of ffi_jsnet.c (XtouchPR's own code).
var sock = internal.require('jsnet_sock'), N = sock.N, EE = internal.require('events').EventEmitter, Buffer = internal.require('buffer').Buffer;
var invalidType = internal.invalidType, coded = internal.coded, nextTick = internal.process.nextTick;
var UNBOUND = 0, BINDING = 1, BOUND = 2, DISCONNECTED = 0, CONNECTING = 1, CONNECTED = 2;
function notRunning() { return coded(Error, 'ERR_SOCKET_DGRAM_NOT_RUNNING', 'Not running'); }
function toPort(p) { if (typeof p === 'number' && p === (p >>> 0) && p <= 65535) return p; if (typeof p === 'string' && p.trim() !== '' && +p === (+p >>> 0) && +p <= 65535) return +p; return -1; }
function badPort(p, zero) {
  var text = typeof p === 'string' ? "type string ('" + p + "')" : typeof p === 'number' ? 'type number (' + p + ')' : internal.describe(p).replace(/^ Received /, '');
  return coded(RangeError, 'ERR_SOCKET_BAD_PORT', 'Port should be ' + (zero ? '>= 0' : '> 0') + ' and < 65536. Received ' + text + '.');
}
function Socket(type, listener) {
  if (!(this instanceof Socket)) return new Socket(type, listener);
  EE.call(this);
  var options = null, self = this;
  if (type !== null && typeof type === 'object') { options = type; type = options.type; }
  if (type === undefined || type === null) throw coded(TypeError, 'ERR_MISSING_ARGS', 'Missing socket type');
  if (type !== 'udp4' && type !== 'udp6') throw Object.assign(coded(TypeError, 'ERR_SOCKET_BAD_TYPE', 'Bad socket type. Must be udp4 or udp6'), { syscall: 'createSocket' });
  if (options && options.lookup !== undefined && typeof options.lookup !== 'function') throw invalidType('lookup', 'of type function', options.lookup);
  this.type = type; this._family = type === 'udp6' ? 6 : 4; this._bindState = UNBOUND; this._connectState = DISCONNECTED; this._reuseAddr = !!(options && options.reuseAddr);
  this._ipv6Only = !!(options && options.ipv6Only); this._recvBufferSize = options && options.recvBufferSize; this._sendBufferSize = options && options.sendBufferSize; this._lookup = options && options.lookup;
  this._pendingSends = [];
  var fd = N.socket(this._family, 2);
  if (fd < 0) throw sock.errnoError(fd, 'socket');
  var h = this._handle = new sock.Handle(fd);
  h.onread = function () { onMessage(self); };
  h.onwrite = function () { flushSends(self); };
  if (typeof listener === 'function') this.on('message', listener);
  if (options && options.signal) {
    var signal = options.signal;
    if (!signal || typeof signal !== 'object' || !('aborted' in signal)) throw invalidType('options.signal', 'an instance of AbortSignal', signal);
    if (signal.aborted) this.close(); else { var onAbort = function () { if (self._handle) self.close(); }; signal.addEventListener('abort', onAbort); this.once('close', function () { signal.removeEventListener('abort', onAbort); }); }
  }
}
Object.setPrototypeOf(Socket.prototype, EE.prototype); Object.setPrototypeOf(Socket, EE);
function healthCheck(self) { if (!self._handle) throw notRunning(); }
function lookupOf(self, address, cb) {
  var ip = sock.isIP(address);
  if (ip) { nextTick(cb, null, address, ip); return; }
  (self._lookup || internal.require('dns').lookup)(address, self._family, cb);
}
function onMessage(self) {
  for (var i = 0; i < 16 && self._handle; i++) {
    var r = N.recvfrom(self._handle.fd, sock.scratch);
    if (typeof r === 'number') { if (r !== -N.EAGAIN && r !== -N.EWOULDBLOCK) self.emit('error', sock.errnoError(r, 'recvmsg')); return; }
    self.emit('message', Buffer.from(sock.scratch.subarray(0, r[0])), { address: r[1], family: r[3], port: r[2], size: r[0] });
  }
}
function startListening(self) {
  self._handle.want(true, null);
  self._bindState = BOUND;
  if (self._recvBufferSize) N.option(self._handle.fd, 'rcvbuf', self._recvBufferSize);
  if (self._sendBufferSize) N.option(self._handle.fd, 'sndbuf', self._sendBufferSize);
  self.emit('listening');
}
Socket.prototype.bind = function (port_, address_) {
  var port = port_, address = address_, self = this, cb = arguments.length && typeof arguments[arguments.length - 1] === 'function' ? arguments[arguments.length - 1] : null;
  healthCheck(this);
  if (this._bindState !== UNBOUND) throw coded(Error, 'ERR_SOCKET_ALREADY_BOUND', 'Socket is already bound');
  this._bindState = BINDING;
  if (cb) {
    var removeListeners = function () { self.removeListener('error', removeListeners); self.removeListener('listening', onListening); };
    var onListening = function () { removeListeners(); cb.call(self); };
    this.on('error', removeListeners); this.on('listening', onListening);
  }
  if (port !== null && typeof port === 'object') { address = port.address || ''; port = port.port; }
  else address = typeof address === 'function' ? '' : address;
  if (!address) address = this._family === 4 ? '0.0.0.0' : '::';
  lookupOf(this, address, function (err, ip) {
    if (!self._handle) return;
    if (err) { self._bindState = UNBOUND; self.emit('error', err); return; }
    var r = N.bind(self._handle.fd, ip, port | 0, self._reuseAddr, self._ipv6Only, self._reuseAddr);
    if (r < 0) { self._bindState = UNBOUND; self.emit('error', sock.hostPortError(r, 'bind', ip, port | 0)); return; }
    startListening(self);
  });
  return this;
};
Socket.prototype.connect = function (port, address, callback) {
  var self = this;
  if (toPort(port) <= 0) throw badPort(port, false);
  port = toPort(port);
  if (typeof address === 'function') { callback = address; address = ''; }
  else if (address === undefined) address = '';
  if (typeof address !== 'string') throw invalidType('address', 'of type string', address);
  if (this._connectState !== DISCONNECTED) throw coded(Error, 'ERR_SOCKET_DGRAM_IS_CONNECTED', 'Already connected');
  this._connectState = CONNECTING;
  if (this._bindState === UNBOUND) this.bind({ port: 0, exclusive: true }, null);
  var go = function () {
    lookupOf(self, address || (self._family === 4 ? '127.0.0.1' : '::1'), function (err, ip) {
      if (!self._handle) return;
      var ex = err;
      if (!ex) { var r = N.connect(self._handle.fd, ip, port); if (r < 0) ex = sock.hostPortError(r, 'connect', address, port); }
      if (ex) { self._connectState = DISCONNECTED; nextTick(function () { if (callback) { self.removeListener('connect', callback); callback(ex); } else self.emit('error', ex); }); return; }
      self._connectState = CONNECTED;
      nextTick(function () { self.emit('connect'); });
    });
  };
  if (callback) this.once('connect', callback);
  if (this._bindState !== BOUND) this.once('listening', go); else go();
};
Socket.prototype.disconnect = function () {
  if (this._connectState !== CONNECTED) throw coded(Error, 'ERR_SOCKET_DGRAM_NOT_CONNECTED', 'Not connected');
  // Taking a connected datagram socket apart needs a connect to "no family", which the host functions do not offer: told as it is, never a made-up success.
  throw coded(Error, 'ERR_FEATURE_UNAVAILABLE_ON_PLATFORM', 'disconnect is not available on this platform');
};
function fixBuffer(b) { if (typeof b === 'string') return Buffer.from(b); if (ArrayBuffer.isView(b)) return b instanceof Buffer ? b : Buffer.from(b.buffer, b.byteOffset, b.byteLength); return null; }
function flushSends(self) {
  while (self._pendingSends.length && self._handle) {
    var s = self._pendingSends[0], r = s.ip === null ? N.sendto(self._handle.fd, s.data, 0, s.data.length) : N.sendto(self._handle.fd, s.data, 0, s.data.length, s.ip, s.port);
    if (r === -N.EAGAIN || r === -N.EWOULDBLOCK) { self._handle.want(null, true); return; }
    self._pendingSends.shift();
    if (r < 0) { var e = sock.hostPortError(r, 'send', s.address, s.port); if (s.cb) s.cb(e); else self.emit('error', e); }
    else if (s.cb) s.cb(null, r);
  }
  if (self._handle) self._handle.want(null, false);
}
function sliceBuffer(buffer, offset, length) {
  if (typeof buffer === 'string') buffer = Buffer.from(buffer);
  else if (!ArrayBuffer.isView(buffer)) throw invalidType('buffer', 'of type string or an instance of Buffer, TypedArray, or DataView', buffer);
  offset = offset >>> 0; length = length >>> 0;
  if (offset > buffer.byteLength) throw coded(RangeError, 'ERR_BUFFER_OUT_OF_BOUNDS', '"offset" is outside of buffer bounds');
  if (offset + length > buffer.byteLength) throw coded(RangeError, 'ERR_BUFFER_OUT_OF_BOUNDS', '"length" is outside of buffer bounds');
  return Buffer.from(buffer.buffer, buffer.byteOffset + offset, length);
}
Socket.prototype.send = function (buffer, offset, length, port, address, callback) {
  var self = this, list, connected = this._connectState === CONNECTED;
  if (!connected) {
    if (address || (port && typeof port !== 'function')) buffer = sliceBuffer(buffer, offset, length);
    else { callback = port; port = offset; address = length; }
  } else {
    if (typeof length === 'number') { buffer = sliceBuffer(buffer, offset, length); if (typeof port === 'function') { callback = port; port = null; } }
    else callback = offset;
    if (port || address) throw coded(Error, 'ERR_SOCKET_DGRAM_IS_CONNECTED', 'Already connected');
  }
  if (!Array.isArray(buffer)) {
    if (typeof buffer === 'string') list = [Buffer.from(buffer)];
    else if (!ArrayBuffer.isView(buffer)) throw invalidType('buffer', 'of type string or an instance of Buffer, TypedArray, or DataView', buffer);
    else list = [fixBuffer(buffer)];
  } else {
    list = buffer.map(fixBuffer);
    if (list.some(function (b) { return b === null; })) throw invalidType('buffer list arguments', 'of type string or an instance of Buffer, TypedArray, or DataView', buffer);
  }
  if (!connected) { if (toPort(port) <= 0) throw Object.assign(coded(RangeError, 'ERR_SOCKET_BAD_PORT', 'Port should be a number between 0 and 65535'), { syscall: 'send' }); port = toPort(port); }
  if (typeof callback !== 'function') callback = undefined;
  if (typeof address === 'function') { callback = address; address = undefined; }
  else if (address != null && typeof address !== 'string') throw invalidType('address', 'of type string', address);
  healthCheck(this);
  if (this._bindState === UNBOUND) this.bind({ port: 0, exclusive: true }, null);
  var data = list.length === 1 ? list[0] : Buffer.concat(list);
  var go = function () {
    if (!self._handle) { if (callback) callback(notRunning()); return; }
    if (connected) { self._pendingSends.push({ data: data, ip: null, port: 0, address: undefined, cb: callback }); flushSends(self); return; }
    lookupOf(self, address || (self._family === 4 ? '127.0.0.1' : '::1'), function (err, ip) {
      if (err) { if (callback) callback(err); else self.emit('error', err); return; }
      if (!self._handle) { if (callback) callback(notRunning()); return; }
      self._pendingSends.push({ data: data, ip: ip, port: port, address: ip, cb: callback });
      flushSends(self);
    });
  };
  if (this._bindState !== BOUND) this.once('listening', go); else go();
};
Socket.prototype.close = function (callback) {
  var self = this;
  if (typeof callback === 'function') this.on('close', callback);
  healthCheck(this);
  this._handle.close(); this._handle = null;
  var pending = this._pendingSends; this._pendingSends = [];
  pending.forEach(function (s) { if (s.cb) nextTick(s.cb, notRunning()); });
  nextTick(function () { self.emit('close'); });
  return this;
};
Socket.prototype[Symbol.asyncDispose] = function () { var self = this; return new Promise(function (resolve) { if (!self._handle) resolve(); else self.close(resolve); }); };
Socket.prototype.address = function () {
  healthCheck(this);
  var r = N.name(this._handle.fd, false);
  if (typeof r === 'number') throw sock.errnoError(r, 'getsockname');
  return { address: r[0], family: r[2], port: r[1] };
};
Socket.prototype.remoteAddress = function () {
  healthCheck(this);
  if (this._connectState !== CONNECTED) throw coded(Error, 'ERR_SOCKET_DGRAM_NOT_CONNECTED', 'Not connected');
  var r = N.name(this._handle.fd, true);
  if (typeof r === 'number') throw sock.errnoError(r, 'getpeername');
  return { address: r[0], family: r[2], port: r[1] };
};
function option(self, name, value, syscall, more) {
  healthCheck(self);
  var r = N.option(self._handle.fd, name, value, more);
  if (r < 0) throw sock.errnoError(r, syscall);
  return r;
}
Socket.prototype.setBroadcast = function (arg) { option(this, 'broadcast', arg ? 1 : 0, 'setBroadcast'); };
Socket.prototype.setTTL = function (ttl) { if (typeof ttl !== 'number') throw invalidType('ttl', 'of type number', ttl); option(this, 'ttl', ttl, 'setTTL'); return ttl; };
Socket.prototype.setMulticastTTL = function (ttl) { if (typeof ttl !== 'number') throw invalidType('ttl', 'of type number', ttl); option(this, 'multicast_ttl', ttl, 'setMulticastTTL'); return ttl; };
Socket.prototype.setMulticastLoopback = function (arg) { option(this, 'multicast_loop', arg ? 1 : 0, 'setMulticastLoopback'); return arg; };
Socket.prototype.setMulticastInterface = function (interfaceAddress) {
  healthCheck(this);
  if (typeof interfaceAddress !== 'string') throw invalidType('interfaceAddress', 'of type string', interfaceAddress);
  var r = N.option(this._handle.fd, 'multicast_interface', interfaceAddress);
  if (r < 0) throw sock.errnoError(r, 'setMulticastInterface');
};
function membership(self, name, syscall, multicastAddress, interfaceAddress) {
  healthCheck(self);
  if (!multicastAddress) throw coded(TypeError, 'ERR_MISSING_ARGS', 'The "multicastAddress" argument must be specified');
  if (self._bindState === UNBOUND) self.bind({ port: 0, exclusive: true }, null);
  var r = N.option(self._handle.fd, name, String(multicastAddress), interfaceAddress === undefined ? undefined : String(interfaceAddress));
  if (r < 0) throw sock.errnoError(r, syscall);
}
Socket.prototype.addMembership = function (multicastAddress, interfaceAddress) { membership(this, 'add_membership', 'addMembership', multicastAddress, interfaceAddress); };
Socket.prototype.dropMembership = function (multicastAddress, interfaceAddress) { membership(this, 'drop_membership', 'dropMembership', multicastAddress, interfaceAddress); };
Socket.prototype.addSourceSpecificMembership = function () { healthCheck(this); throw sock.errnoError(-N.EINVAL, 'addSourceSpecificMembership'); };
Socket.prototype.dropSourceSpecificMembership = function () { healthCheck(this); throw sock.errnoError(-N.EINVAL, 'dropSourceSpecificMembership'); };
Socket.prototype.ref = function () { return this; };
Socket.prototype.unref = function () { return this; };
function bufferSize(self, name, value, syscall) {
  if (!self._handle) throw notRunning();
  var r = N.option(self._handle.fd, name, value);
  if (r < 0) { var e = coded(Error, 'ERR_SOCKET_BUFFER_SIZE', 'Could not get or set buffer size: ' + sock.errnoError(r, syscall).message); e.errno = r; e.syscall = syscall; throw e; }
  return r;
}
function size(v) { if (v !== (v >>> 0)) throw coded(TypeError, 'ERR_SOCKET_BAD_BUFFER_SIZE', 'Buffer size must be a positive integer'); return v; }
Socket.prototype.setRecvBufferSize = function (v) { bufferSize(this, 'rcvbuf', size(v), 'uv_recv_buffer_size'); };
Socket.prototype.setSendBufferSize = function (v) { bufferSize(this, 'sndbuf', size(v), 'uv_send_buffer_size'); };
Socket.prototype.getRecvBufferSize = function () { return bufferSize(this, 'rcvbuf', undefined, 'uv_recv_buffer_size'); };
Socket.prototype.getSendBufferSize = function () { return bufferSize(this, 'sndbuf', undefined, 'uv_send_buffer_size'); };
Socket.prototype.getSendQueueSize = function () { return this._pendingSends.reduce(function (n, s) { return n + s.data.length; }, 0); };
Socket.prototype.getSendQueueCount = function () { return this._pendingSends.length; };
module.exports = { createSocket: function createSocket(options, callback) { return new Socket(options, callback); }, Socket: Socket };
