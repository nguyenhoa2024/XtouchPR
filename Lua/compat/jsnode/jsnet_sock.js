// The sockets of the runtime's JavaScript (task jsnet, XtouchPR's own code): one Handle per descriptor of host.net (ffi_jsnet.c), the event loop's question "which are ready", and the errors as Node makes them.
var N = internal.host.net, io = internal.io, handles = new Map();
var uvText = { ECONNREFUSED: 'connection refused', EADDRINUSE: 'address already in use', ECONNRESET: 'connection reset by peer', EPIPE: 'broken pipe', ETIMEDOUT: 'connection timed out', ENOTCONN: 'socket is not connected',
  EADDRNOTAVAIL: 'address not available', ENETUNREACH: 'network is unreachable', ENETDOWN: 'network is down', EHOSTUNREACH: 'host is unreachable', EHOSTDOWN: 'host is down', EACCES: 'permission denied', ENOENT: 'no such file or directory',
  EINVAL: 'invalid argument', EMSGSIZE: 'message too long', EAFNOSUPPORT: 'address family not supported', ECONNABORTED: 'software caused connection abort', EISCONN: 'socket is already connected', EBADF: 'bad file descriptor',
  EMFILE: 'too many open files', ENFILE: 'file table overflow', EDESTADDRREQ: 'destination address required', ENOBUFS: 'no buffer space available', ENOTSOCK: 'socket operation on non-socket', EALREADY: 'connection already in progress',
  EPROTONOSUPPORT: 'protocol not supported', EPROTOTYPE: 'protocol wrong type for socket', EPERM: 'operation not permitted', ENOPROTOOPT: 'protocol not available', ENAMETOOLONG: 'name too long', EAGAIN: 'resource temporarily unavailable',
  ENOMEM: 'not enough memory', EIO: 'i/o error', ENOTSUP: 'operation not supported on socket', ESHUTDOWN: 'cannot send after transport endpoint shutdown', EINTR: 'interrupted system call', EEXIST: 'file already exists',
  ENOTDIR: 'not a directory', EISDIR: 'illegal operation on a directory', ELOOP: 'too many symbolic links encountered', EPROTO: 'protocol error', ENOSYS: 'function not implemented' };
function codeOf(errno) { return N.errname(-errno); }
// "connect ECONNREFUSED 127.0.0.1:80"
function hostPortError(errno, syscall, address, port, additional) {
  var code = codeOf(errno), details = port && port > 0 ? address + ':' + port : address !== undefined && address !== null ? String(address) : '';
  if (additional) details += ' - Local (' + additional + ')';
  var e = new Error(syscall + ' ' + code + (details ? ' ' + details : ''));
  e.errno = errno; e.code = code; e.syscall = syscall;
  if (address !== undefined && address !== null) e.address = address;
  if (port && port > 0) e.port = port;
  return e;
}
// "listen EADDRINUSE: address already in use 127.0.0.1:80"
function uvHostPortError(errno, syscall, address, port) {
  var code = codeOf(errno), details = port && port > 0 ? address + ':' + port : address !== undefined && address !== null ? String(address) : '';
  var e = new Error(syscall + ' ' + code + ': ' + (uvText[code] || 'unknown error') + (details ? ' ' + details : ''));
  e.code = code; e.errno = errno; e.syscall = syscall;
  if (address !== undefined && address !== null) e.address = address;
  if (port && port > 0) e.port = port;
  return e;
}
// "read ECONNRESET"
function errnoError(errno, syscall, original) {
  var code = codeOf(errno), e = new Error(syscall + ' ' + code + (original ? ' ' + original : ''));
  e.errno = errno; e.code = code; e.syscall = syscall;
  return e;
}
// "bind EADDRINUSE 0.0.0.0:41234" has the text of the system call too: "ERR: text, syscall"
function uvError(errno, syscall) {
  var code = codeOf(errno), e = new Error(syscall + ' ' + code + ': ' + (uvText[code] || 'unknown error'));
  e.errno = errno; e.code = code; e.syscall = syscall;
  return e;
}
function Handle(fd) { this.fd = fd; this.r = false; this.w = false; this.onread = null; this.onwrite = null; this.queued = false; handles.set(fd, this); }
Handle.prototype.want = function (r, w) {
  if (this.fd < 0) return;
  if (r !== null && r !== undefined) this.r = !!r;
  if (w !== null && w !== undefined) this.w = !!w;
  N.watch(this.fd, (this.r ? 1 : 0) | (this.w ? 2 : 0));
};
Handle.prototype.close = function () {
  if (this.fd < 0) return;
  handles.delete(this.fd);
  N.close(this.fd);
  this.fd = -1; this.r = this.w = false;
};
function ready(h, ev) {
  h.queued = false;
  if (h.fd < 0) return;
  if ((ev & 5) && h.r && h.onread) h.onread(ev);
  if (h.fd >= 0 && (ev & 6) && h.w && h.onwrite) h.onwrite(ev);
}
io.poll = function () {
  if (!handles.size) return 0;
  var list = N.poll(), n = 0;
  for (var i = 0; i < list.length; i += 2) {
    var h = handles.get(list[i]);
    if (!h || h.queued) continue;
    h.queued = true; n++;
    io.queue.push(ready.bind(null, h, list[i + 1]));
  }
  return n;
};
// A descriptor that is not a socket of ours yet (the read end of a resolver's pipe): once readable, call back and forget it.
function once(fd, cb) { var h = new Handle(fd); h.onread = function () { handles.delete(fd); h.fd = -1; cb(); }; h.want(true, false); return h; }
// Asks the system's resolver on its thread: cb(code or null, list).
function resolve(host, family, kind, port, cb) {
  var r = N.lookup(String(host), family | 0, kind | 0, port | 0);
  if (typeof r === 'number') { internal.process.nextTick(cb, codeOf(r), null); return; }
  once(r[1], function () { var out = N.result(r[0]); if (typeof out === 'string') cb(out, null); else cb(null, out || []); });
}
var v4 = /^(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)(\.(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)){3}$/;
function isIPv4(s) { return typeof s === 'string' && v4.test(s); }
function isIPv6(s) {
  if (typeof s !== 'string') return false;
  var zone = s.indexOf('%');
  if (zone >= 0) { if (zone === s.length - 1 || !/^[0-9A-Za-z_.~-]+$/.test(s.slice(zone + 1))) return false; s = s.slice(0, zone); }
  var tail = null, m = /^(.*:)(\d+\.\d+\.\d+\.\d+)$/.exec(s);
  if (m) { if (!v4.test(m[2])) return false; s = m[1] + '0:0'; tail = true; }
  var dbl = s.indexOf('::');
  if (dbl !== s.lastIndexOf('::')) return false;
  var parts;
  if (dbl >= 0) {
    var left = s.slice(0, dbl), right = s.slice(dbl + 2), l = left ? left.split(':') : [], r = right ? right.split(':') : [];
    if (l.length + r.length > 7) return false;
    parts = l.concat(r);
  } else { parts = s.split(':'); if (parts.length !== 8) return false; }
  for (var i = 0; i < parts.length; i++) if (!/^[0-9a-fA-F]{1,4}$/.test(parts[i])) return false;
  return true;
}
function isIP(s) { return isIPv4(s) ? 4 : isIPv6(s) ? 6 : 0; }
module.exports = { N: N, Handle: Handle, once: once, resolve: resolve, codeOf: codeOf, hostPortError: hostPortError, uvHostPortError: uvHostPortError, errnoError: errnoError, uvError: uvError, uvText: uvText,
  isIP: isIP, isIPv4: isIPv4, isIPv6: isIPv6, scratch: new Uint8Array(65536) };
