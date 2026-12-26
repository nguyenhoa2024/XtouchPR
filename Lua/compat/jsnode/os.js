// require('os'): what the system tells (uname, sysconf, getpwuid). Not here: networkInterfaces answers an empty object, cpus has no model or times.
var host = internal.host;
function uname() { var u = host.uname(); return typeof u === 'number' ? ['', '', '', '', ''] : u; }
var signals = { SIGHUP: 1, SIGINT: 2, SIGQUIT: 3, SIGILL: 4, SIGTRAP: 5, SIGABRT: 6, SIGFPE: 8, SIGKILL: 9, SIGSEGV: 11, SIGPIPE: 13, SIGALRM: 14, SIGTERM: 15 };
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
  networkInterfaces: function networkInterfaces() { return {}; },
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
  setPriority: function setPriority() { throw internal.coded(Error, 'ERR_UNSUPPORTED', 'os.setPriority() is not supported in a jscore context'); },
  constants: { signals: signals, errno: {}, priority: { PRIORITY_LOW: 19, PRIORITY_BELOW_NORMAL: 10, PRIORITY_NORMAL: 0, PRIORITY_ABOVE_NORMAL: -7, PRIORITY_HIGH: -14, PRIORITY_HIGHEST: -20 } }
};
module.exports = os;
