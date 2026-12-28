// require('os'): what the system tells (uname, sysconf, getpwuid). cpus has no model or times.
var host = internal.host;
function uname() { var u = host.uname(); return typeof u === 'number' ? ['', '', '', '', ''] : u; }
// The numbers of iOS (sys/signal.h, sys/errno.h), names and order as the original lists them (asked 2026-12-27).
var signals = { SIGHUP: 1, SIGINT: 2, SIGQUIT: 3, SIGILL: 4, SIGTRAP: 5, SIGABRT: 6, SIGIOT: 6, SIGBUS: 10, SIGFPE: 8, SIGKILL: 9, SIGUSR1: 30, SIGSEGV: 11, SIGUSR2: 31, SIGPIPE: 13, SIGALRM: 14, SIGTERM: 15,
  SIGCHLD: 20, SIGCONT: 19, SIGSTOP: 17, SIGTSTP: 18, SIGTTIN: 21, SIGTTOU: 22, SIGURG: 16, SIGXCPU: 24, SIGXFSZ: 25, SIGVTALRM: 26, SIGPROF: 27, SIGWINCH: 28, SIGIO: 23, SIGINFO: 29, SIGSYS: 12 };
var errnos = { E2BIG: 7, EACCES: 13, EADDRINUSE: 48, EADDRNOTAVAIL: 49, EAFNOSUPPORT: 47, EAGAIN: 35, EALREADY: 37, EBADF: 9, EBADMSG: 94, EBUSY: 16, ECANCELED: 89, ECHILD: 10, ECONNABORTED: 53, ECONNREFUSED: 61,
  ECONNRESET: 54, EDEADLK: 11, EDESTADDRREQ: 39, EDOM: 33, EDQUOT: 69, EEXIST: 17, EFAULT: 14, EFBIG: 27, EHOSTUNREACH: 65, EIDRM: 90, EILSEQ: 92, EINPROGRESS: 36, EINTR: 4, EINVAL: 22, EIO: 5, EISCONN: 56, EISDIR: 21,
  ELOOP: 62, EMFILE: 24, EMLINK: 31, EMSGSIZE: 40, EMULTIHOP: 95, ENAMETOOLONG: 63, ENETDOWN: 50, ENETRESET: 52, ENETUNREACH: 51, ENFILE: 23, ENOBUFS: 55, ENODATA: 96, ENODEV: 19, ENOENT: 2, ENOEXEC: 8, ENOLCK: 77,
  ENOLINK: 97, ENOMEM: 12, ENOMSG: 91, ENOPROTOOPT: 42, ENOSPC: 28, ENOSR: 98, ENOSTR: 99, ENOSYS: 78, ENOTCONN: 57, ENOTDIR: 20, ENOTEMPTY: 66, ENOTSOCK: 38, ENOTSUP: 45, ENOTTY: 25, ENXIO: 6, EOPNOTSUPP: 102,
  EOVERFLOW: 84, EPERM: 1, EPIPE: 32, EPROTO: 100, EPROTONOSUPPORT: 43, EPROTOTYPE: 41, ERANGE: 34, EROFS: 30, ESPIPE: 29, ESRCH: 3, ESTALE: 70, ETIME: 101, ETIMEDOUT: 60, ETXTBSY: 26, EWOULDBLOCK: 35, EXDEV: 18 };
var os = {
  EOL: '\n', devNull: '/dev/null',
  arch: function arch() { return host.arch; },
  platform: function platform() { return host.platform; },
  type: function type() { return uname()[0]; },
  endianness: function endianness() { return new Uint8Array(new Uint16Array([1]).buffer)[0] === 1 ? 'LE' : 'BE'; },
  tmpdir: function tmpdir() { var t = internal.process.env.TMPDIR || internal.process.env.TMP || internal.process.env.TEMP || '/tmp'; return t.length > 1 && t[t.length - 1] === '/' ? t.slice(0, -1) : t; },
  homedir: function homedir() { return host.user()[3]; },
  cpus: function cpus() { var n = host.sysinfo()[0], out = []; for (var i = 0; i < n; i++) out.push({ model: '', speed: 0, times: { user: 0, nice: 0, sys: 0, idle: 0, irq: 0 } }); return out; },
  freemem: function freemem() { return host.sysinfo()[2]; },
  totalmem: function totalmem() { return host.sysinfo()[1]; },
  loadavg: function loadavg() { var s = host.sysinfo(); return [s[4], s[5], s[6]]; },
  uptime: function uptime() { return host.sysinfo()[3]; },
  networkInterfaces: function networkInterfaces() {
    var out = {}, all = host.interfaces();
    if (typeof all === 'number') return out;
    function bits(mask, v6) {
      var n = 0;
      if (!v6) mask.split('.').forEach(function (b) { for (b = Number(b); b & 128; b = b << 1 & 255) n++; });
      else mask.split('::')[0].split(':').forEach(function (h) { for (h = parseInt(h || '0', 16); h & 32768; h = h << 1 & 65535) n++; });
      return n;
    }
    all.forEach(function (i) {
      var v6 = i[1] === 6, e = { address: i[2], netmask: i[3], family: v6 ? 'IPv6' : 'IPv4', mac: i[4], internal: i[5] === 1, cidr: i[2] + '/' + bits(i[3], v6) };
      if (v6) e.scopeid = i[6];
      (out[i[0]] = out[i[0]] || []).push(e);
    });
    return out;
  },
  userInfo: function userInfo(options) {
    var u = host.user(), buffer = options && options.encoding === 'buffer', B = internal.require('buffer').Buffer;
    function t(s) { return buffer ? B.from(s) : s; }
    return { uid: u[0], gid: u[1], username: t(u[2]), homedir: t(u[3]), shell: u[4] ? t(u[4]) : null };
  },
  hostname: function hostname() { return host.hostname(); },
  release: function release() { return uname()[2]; },
  version: function version() { return uname()[3]; },
  machine: function machine() { return uname()[4]; },
  availableParallelism: function availableParallelism() { return host.sysinfo()[0]; },
  getPriority: function getPriority() { return 0; },
  setPriority: function setPriority() {}      /* changes nothing, also in the original: getPriority stays 0 */,
  constants: { signals: signals, errno: errnos, priority: { PRIORITY_LOW: 19, PRIORITY_BELOW_NORMAL: 10, PRIORITY_NORMAL: 0, PRIORITY_ABOVE_NORMAL: -7, PRIORITY_HIGH: -14, PRIORITY_HIGHEST: -20 } }
};
module.exports = os;
