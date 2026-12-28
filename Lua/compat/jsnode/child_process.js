// require('child_process'): spawn, exec, execFile and their *Sync forms, on the engine's process starting (host.more.cp_* of ffi_jsmore.c: as root where the system allows, a process group of its
// own, ended with the script). XtouchPR's own code. Names, the start that fails, the text of a signal ("SIG15") and calls without a command: as the original answers (asked 2026-12-26 with programs
// iOS itself has; the test phone has no shell). The rest: Node 20 on the PC. stdin, stdout and stderr are streams on descriptors the event loop watches (jsnet_sock.js).
// Not here, nor in the original: fork, IPC channels, ChildProcess.prototype.spawn. `detached` is taken and changes nothing: a child has a process group of its own anyway and ends with the script.
var host = internal.host, more = host.more, Buffer = internal.require('buffer').Buffer, EventEmitter = internal.require('events').EventEmitter, coded = internal.coded, invalidType = internal.invalidType;
var stream = internal.require('stream'), sock = internal.builtin('jsnet_sock');
var timers = internal.timers, nextTick = internal.process.nextTick, util = internal.require('util');
var apple = host.platform !== 'linux';
var signals = { SIGHUP: 1, SIGINT: 2, SIGQUIT: 3, SIGILL: 4, SIGTRAP: 5, SIGABRT: 6, SIGFPE: 8, SIGKILL: 9, SIGSEGV: 11, SIGPIPE: 13, SIGALRM: 14, SIGTERM: 15, SIGBUS: apple ? 10 : 7, SIGUSR1: apple ? 30 : 10,
  SIGUSR2: apple ? 31 : 12, SIGCHLD: apple ? 20 : 17, SIGCONT: apple ? 19 : 18, SIGSTOP: apple ? 17 : 19, SIGTSTP: apple ? 18 : 20 };
var signalNames = {};
Object.keys(signals).forEach(function (k) { signalNames[signals[k]] = k; });
function signalNumber(signal) {
  if (signal === undefined || signal === null) return signals.SIGTERM;
  if (typeof signal === 'number' && signalNames[signal]) return signal;
  if (typeof signal === 'string' && signals[signal.toUpperCase()]) return signals[signal.toUpperCase()];
  if (signal === 0) return 0;
  throw coded(TypeError, 'ERR_UNKNOWN_SIGNAL', 'Unknown signal: ' + signal);
}
function spawnError(errno, file, args) {
  var info = host.errname(-errno), e = new Error('spawn failed');            // the original's text; why it failed is in code, errno, syscall and path (the original's error has none of them)
  e.errno = errno; e.code = info[0]; e.syscall = 'spawn ' + file; e.path = file; e.spawnargs = args.slice(1);
  return e;
}
// The sync forms: the system's own sentence, as the original gives it.
function syncError(errno, file, args) {
  var info = host.errname(-errno), name = file.slice(file.lastIndexOf('/') + 1), e = spawnError(errno, file, args);
  e.syscall = 'spawnSync ' + file;
  e.message = info[0] === 'ENOENT' ? 'The file \u201c' + name + '\u201d couldn\u2019t be opened because there is no such file.' : e.syscall + ' ' + info[0];
  return e;
}
function signalText(n) { return 'SIG' + n; }
function shellPath() { var p = internal.global.SHELL_EXE_PATH; return typeof p === 'string' && typeof host.stat(p, true) !== 'number' ? p : '/bin/sh'; }
// (file, args, options) as Node normalizes them: { file, args (with argv0), options, envPairs, stdio }
function normalize(file, args, options) {
  file = String(file);                                                    // an empty name is a start that fails, not an error of the call
  if (Array.isArray(args)) args = args.slice();
  else if (args == null) args = [];
  else if (typeof args !== 'object') throw invalidType('args', 'of type object', args);
  else { options = args; args = []; }
  if (options === undefined) options = {};
  else if (options === null || typeof options !== 'object') throw invalidType('options', 'of type object', options);
  if (options.cwd != null && typeof options.cwd !== 'string' && !(options.cwd instanceof internal.global.URL)) throw invalidType('options.cwd', 'of type string or an instance of Buffer or URL', options.cwd);
  if (options.shell != null && typeof options.shell !== 'boolean' && typeof options.shell !== 'string') throw invalidType('options.shell', 'one of type boolean or string', options.shell);
  if (options.argv0 != null && typeof options.argv0 !== 'string') throw invalidType('options.argv0', 'of type string', options.argv0);
  args = args.map(String);
  if (options.shell) {
    var command = args.length ? file + ' ' + args.join(' ') : file;
    file = typeof options.shell === 'string' ? options.shell : shellPath();
    args = ['-c', command];
  }
  args.unshift(typeof options.argv0 === 'string' ? options.argv0 : file);
  var env = options.env || internal.process.env, pairs = [];
  Object.keys(env).forEach(function (k) { if (env[k] !== undefined) pairs.push(k + '=' + env[k]); });
  var stdio = options.stdio, modes;
  if (stdio === undefined || stdio === null) stdio = 'pipe';
  if (typeof stdio === 'string') { if (['pipe', 'ignore', 'inherit', 'overlapped'].indexOf(stdio) < 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'stdio' is invalid. Received " + util.inspect(stdio)); stdio = [stdio, stdio, stdio]; }
  else if (!Array.isArray(stdio)) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'stdio' is invalid. Received " + util.inspect(stdio));
  modes = [0, 1, 2].map(function (i) {
    var s = stdio[i];
    if (s === undefined || s === null || s === 'pipe' || s === 'overlapped') return 0;
    if (s === 'ignore') return 1;
    if (s === 'inherit' || s === i) return 2;
    throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'stdio' is invalid. Received " + util.inspect(s));
  });
  return { file: file, args: args, options: options, env: pairs, modes: modes, cwd: options.cwd == null ? null : typeof options.cwd === 'string' ? options.cwd : internal.require('url').fileURLToPath(options.cwd) };
}
function start(n) { return more.cp_spawn(n.file, n.args, n.env, n.cwd, n.modes.map(String)); }

// ---- the pipes of a child: streams (Readable, Writable, as the original's) on descriptors the event loop watches, so that data arrives while the child runs
function readable(fd) {
  var h = new sock.Handle(fd), r = new stream.Readable({ highWaterMark: 65536, read: function () { h.want(true); }, destroy: function (err, callback) { h.close(); callback(err); } });
  h.onread = function () {
    for (var i = 0; i < 16; i++) {
      var n = more.cp_read(h.fd, 65536);
      if (n === 0) return;                                               // nothing now
      if (n < 0) { h.want(false); if (n < -1) r.destroy(sock.errnoError(n + 1, 'read')); else r.push(null); h.close(); return; }
      var b = Buffer.allocUnsafe(n); more.take(b);
      if (!r.push(b)) { h.want(false); return; }
      if (h.fd < 0) return;
    }
  };
  sock.N.adopt(fd);
  return r;
}
// What the pipe does not take at once waits for it to be writable: a child that never reads holds back the callbacks, not the script. (The original writes inside the call and stands still there.)
function writable(fd) {
  var h = new sock.Handle(fd), job = null;
  function go() {
    while (job) {
      var j = job, n = more.cp_write(h.fd, j.bytes, j.at);
      if (n < 0) { job = null; h.want(null, false); j.callback(sock.errnoError(n, 'write')); return; }
      j.at += n;
      if (j.at < j.bytes.length) { h.want(null, true); return; }
      job = null; h.want(null, false); j.callback();
    }
  }
  h.onwrite = go;
  sock.N.adopt(fd);
  return new stream.Writable({ highWaterMark: 65536, decodeStrings: true, write: function (chunk, encoding, callback) { job = { bytes: chunk, at: 0, callback: callback }; go(); },
    final: function (callback) { h.close(); callback(); }, destroy: function (err, callback) { var j = job; job = null; h.close(); callback(err); if (j) j.callback(err || coded(Error, 'ERR_STREAM_DESTROYED', 'Cannot call write after a stream was destroyed')); } });
}

// ---- a running child
function ChildProcess() {
  EventEmitter.call(this);
  this.pid = null; this.exitCode = null; this.signalCode = null; this.killed = false; this.spawnfile = null; this.spawnargs = []; this.connected = false; this.stdin = this.stdout = this.stderr = null; this.stdio = [null, null, null];
  Object.defineProperty(this, '_s', { value: { exited: false, open: 0, idle: 0 } });
}
Object.setPrototypeOf(ChildProcess.prototype, EventEmitter.prototype); Object.setPrototypeOf(ChildProcess, EventEmitter);
function finished(child) { if (child._s.exited && child._s.open === 0) { child._s.open = -1; child.emit('close', child.exitCode, child.signalCode); } }      // after the end of the process and of its pipes
function look(child) {                                                   // has it ended? asked by a timer, and at once when a pipe of it ends
  var s = child._s, w = s.exited ? null : more.cp_wait(child.pid);
  if (s.exited) return;
  if (!w) { s.idle = Math.min(s.idle + 1, 12); timers.clearTimeout(s.timer); s.timer = timers.setTimeout(function () { look(child); }, s.idle < 5 ? 2 : s.idle < 10 ? 10 : 30); return; }
  timers.clearTimeout(s.timer);
  s.exited = true;
  if (w[1]) child.signalCode = signalText(w[1]); else child.exitCode = w[0];
  if (child.stdin) child.stdin.destroy();
  child.emit('exit', child.exitCode, child.signalCode);
  [child.stdout, child.stderr].forEach(function (r) { if (r && !r.destroyed && r.readableFlowing === null && !r.listenerCount('readable')) nextTick(function () { r.resume(); }); });      // output nobody reads does not hold back 'close'
  nextTick(finished, child);
}
ChildProcess.prototype.kill = function kill(signal) {
  var n = signalNumber(signal);
  if (this.pid === null || this._s.exited) return false;
  if (more.cp_kill(this.pid, n) < 0) return false;
  if (n !== 0) this.killed = true;
  return true;
};
ChildProcess.prototype.ref = function ref() {}; ChildProcess.prototype.unref = function unref() {};
if (Symbol.dispose) ChildProcess.prototype[Symbol.dispose] = function () { if (!this.killed) this.kill(); };
function checkTimeout(o) { if (o.timeout !== undefined && o.timeout !== null && !(typeof o.timeout === 'number' && o.timeout >= 0 && Math.floor(o.timeout) === o.timeout)) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "timeout" is out of range. It must be an unsigned integer. Received ' + util.inspect(o.timeout)); }
function spawn(file, args, options) {
  if (file === undefined || file === null) throw new TypeError('spawn: command required');
  var n = normalize(file, args, options), child = new ChildProcess(), s = child._s, o = n.options;
  checkTimeout(o);
  var killSignal = signalNumber(o.killSignal);
  child.spawnfile = n.file; child.spawnargs = n.args;
  var r = n.file ? start(n) : -2;
  if (typeof r === 'number') {
    s.exited = true;
    nextTick(function () { child.emit('error', spawnError(r, n.file, n.args)); child.emit('close', null, null); });
    return child;
  }
  child.pid = r[0];
  if (r[1] >= 0) child.stdin = writable(r[1]);
  [[r[2], 'stdout'], [r[3], 'stderr']].forEach(function (p) {
    if (p[0] < 0) return;
    s.open++; child[p[1]] = readable(p[0]);
    child[p[1]].once('close', function () { s.open--; if (!s.exited) { s.idle = 0; look(child); } finished(child); });
  });
  child.stdio = [child.stdin, child.stdout, child.stderr];
  nextTick(function () { child.emit('spawn'); });
  s.timer = timers.setTimeout(function () { look(child); }, 1);
  function stop() { if (s.exited) return false; more.cp_kill(child.pid, killSignal); child.killed = true; return true; }
  if (o.timeout > 0) { var t = timers.setTimeout(stop, o.timeout); child.once('exit', function () { timers.clearTimeout(t); }); }
  if (o.signal) {
    var onAbort = function () { if (stop()) child.emit('error', new internal.global.AbortError('The operation was aborted', { cause: o.signal.reason })); };
    if (o.signal.aborted) nextTick(onAbort); else { o.signal.addEventListener('abort', onAbort, { once: true }); child.once('exit', function () { o.signal.removeEventListener('abort', onAbort); }); }
  }
  return child;
}

// ---- waiting for a child inside the call
function spawnSync(file, args, options) {
  if (file === undefined || file === null) return { status: -1, signal: null, error: new Error('spawnSync: command required') };
  var n = normalize(file, args, options), o = n.options, input = null, maxBuffer = o.maxBuffer === undefined ? 1024 * 1024 : o.maxBuffer, killSignal = signalNumber(o.killSignal);
  if (o.input !== undefined && o.input !== null) {
    if (typeof o.input === 'string') input = Buffer.from(o.input, o.encoding && o.encoding !== 'buffer' ? o.encoding : 'utf8');
    else if (ArrayBuffer.isView(o.input)) input = new Uint8Array(o.input.buffer, o.input.byteOffset, o.input.byteLength);
    else throw invalidType('options.stdio[0]', 'of type string or an instance of Buffer, TypedArray, or DataView', o.input);
  }
  checkTimeout(o);
  var result = { status: null, signal: null, output: null, pid: 0, stdout: null, stderr: null }, r = n.file ? start(n) : -2, enc = o.encoding && o.encoding !== 'buffer' ? o.encoding : null;
  if (typeof r === 'number') { var none = function () { return enc ? '' : Buffer.alloc(0); }; result.status = -1; result.error = syncError(r, n.file, n.args); result.stdout = none(); result.stderr = none(); result.output = [null, result.stdout, result.stderr]; return result; }
  result.pid = r[0];
  var fds = [r[1], r[2], r[3]], chunks = [null, [], []], sizes = [0, 0, 0], open = [r[1] >= 0, r[2] >= 0, r[3] >= 0], at = 0, w = null, began = host.now(), idle = 0, killed = false;
  if (open[0] && !input) { more.cp_close(fds[0]); open[0] = false; }
  while (true) {
    var busy = false;
    if (open[0]) {
      var k = more.cp_write(fds[0], input, at);
      if (k > 0) { at += k; busy = true; }
      if (k < 0 || at >= input.length) { more.cp_close(fds[0]); open[0] = false; }
    }
    for (var i = 1; i < 3; i++) while (open[i]) {
      var got = more.cp_read(fds[i], 65536);
      if (got > 0) {
        var b = Buffer.allocUnsafe(got); more.take(b); sizes[i] += got; busy = true;
        chunks[i].push(sizes[i] > maxBuffer ? b.subarray(0, Math.max(0, got - (sizes[i] - maxBuffer))) : b);          // exactly maxBuffer bytes, however the pipe was read (Node: what the last read brought)
        if (sizes[i] > maxBuffer && !killed) { killed = true; more.cp_kill(result.pid, killSignal); result.error = internal.sysError(-105, 'spawnSync ' + n.file); result.error.code = 'ENOBUFS'; result.error.message = 'spawnSync ' + n.file + ' ENOBUFS'; for (var q = 1; q < 3; q++) if (open[q]) { more.cp_close(fds[q]); open[q] = false; } }
        continue;
      }
      if (got === 0) break;
      more.cp_close(fds[i]); open[i] = false;
    }
    if (!w) w = more.cp_wait(result.pid);
    if (w && !open[1] && !open[2]) break;
    if (o.timeout > 0 && !killed && host.now() - began >= o.timeout) { killed = true; more.cp_kill(result.pid, killSignal); result.error = internal.sysError(-110, 'spawnSync ' + n.file); result.error.code = 'ETIMEDOUT'; result.error.message = 'spawnSync ' + n.file + ' ETIMEDOUT'; }
    if (w && (killed || host.now() - w.at > 200)) break;                 // a grandchild keeps the pipes: Node would wait; after a kill or a while we do not
    if (w && w.at === undefined) w.at = host.now();
    idle = busy ? 0 : idle + 1;
    host.sleep(idle < 5 ? 1 : idle < 50 ? 2 : 10);
  }
  for (var j = 0; j < 3; j++) if (open[j]) more.cp_close(fds[j]);
  if (w[1]) result.signal = signalText(w[1]); else result.status = w[0];
  function text(i, mode) { if (mode !== 0) return null; var all = Buffer.concat(chunks[i]); return enc ? all.toString(enc) : all; }
  result.stdout = text(1, n.modes[1]); result.stderr = text(2, n.modes[2]);
  result.output = [null, result.stdout, result.stderr];
  return result;
}
function checkSync(ret, n, command, textOut) {
  if (ret.error) { ret.error.spawnargs = n.args.slice(1); Object.assign(ret.error, { status: ret.status, signal: ret.signal, output: ret.output, pid: ret.pid, stdout: ret.stdout, stderr: ret.stderr }); throw ret.error; }
  if (ret.status !== 0) {
    var err = new Error('Command failed: ' + (ret.status === null ? ret.signal : ret.status));      // the original names the number only; what the command wrote is in `stderr`
    Object.assign(err, { status: ret.status, signal: ret.signal, output: ret.output, pid: ret.pid, stdout: ret.stdout, stderr: ret.stderr });
    throw err;
  }
  return textOut && Buffer.isBuffer(ret.stdout) ? ret.stdout.toString() : ret.stdout;
}
// Without an encoding the output is text, as the original's (Node: a Buffer); { encoding: 'buffer' } gives the bytes.
function wantsText(o) { return !o || typeof o !== 'object' || o.encoding !== 'buffer'; }
function execFileSync(file, args, options) {
  if (file === undefined || file === null) throw new Error('execFileSync: file required');
  var n = normalize(file, args, options);
  return checkSync(spawnSync(file, args, options), n, n.args.join(' '), wantsText(n.options));
}
function execOptions(name, command, options) {
  if (command === undefined || command === null) throw new (name === 'exec' ? TypeError : Error)(name + ': command required');
  if (options !== undefined && options !== null && typeof options !== 'object') throw invalidType('options', 'of type object', options);
  var o = Object.assign({}, options);
  o.shell = typeof o.shell === 'string' ? o.shell : true;
  return o;
}
function execSync(command, options) {
  var o = execOptions('execSync', command, options), ret = spawnSync(command, [], o);
  return checkSync(ret, { args: [0] }, command, wantsText(o));
}

// ---- collecting the output of a child for a callback
function execFile(file, args, options, callback) {
  if (file === undefined || file === null) throw new TypeError('spawn: command required');
  if (typeof args === 'function') { callback = args; args = []; options = undefined; }
  else if (args !== null && typeof args === 'object' && !Array.isArray(args)) { callback = options; options = args; args = []; }
  if (typeof options === 'function') { callback = options; options = undefined; }
  if (callback !== undefined && callback !== null && typeof callback !== 'function') throw invalidType('callback', 'of type function', callback);
  var o = Object.assign({ encoding: 'utf8', timeout: 0, maxBuffer: 1024 * 1024, killSignal: 'SIGTERM' }, options), child = spawn(file === undefined || file === null ? '' : file, args, { cwd: o.cwd, env: o.env, shell: o.shell, signal: o.signal, argv0: o.argv0 });
  var enc = o.encoding && o.encoding !== 'buffer' ? o.encoding : null, out = [], err = [], sizes = [0, 0], killed = false, done = false, failure = null, timer = null, cmd = args && args.length ? file + ' ' + args.join(' ') : file;
  if (o.shell && o.__command) cmd = o.__command;
  function finish(code, signal) {
    if (done) return;
    done = true;
    if (timer) timers.clearTimeout(timer);
    if (!callback) return;
    var stdout = Buffer.concat(out), stderr = Buffer.concat(err);
    if (enc) { stdout = stdout.toString(enc); stderr = stderr.toString(enc); }
    if (!failure && code === 0 && signal === null) { callback(null, stdout, stderr); return; }
    var e = failure;
    if (!e) { e = new Error('Command failed: ' + cmd); e.code = code < 0 ? host.errname(-code)[0] : code; e.killed = child.killed || killed; e.signal = signal; }
    e.cmd = cmd; e.stdout = stdout; e.stderr = stderr;
    callback(e, stdout, stderr);
  }
  function kill() { killed = true; child.stdout && child.stdout.destroy(); child.stderr && child.stderr.destroy(); try { child.kill(o.killSignal); } catch (e) { failure = e; finish(); } }
  function collect(list, i, name) {
    return function (chunk) {
      sizes[i] += chunk.length;
      if (sizes[i] > o.maxBuffer) {
        list.push(chunk.subarray(0, chunk.length - (sizes[i] - o.maxBuffer)));
        if (!failure) { failure = coded(RangeError, 'ERR_CHILD_PROCESS_STDIO_MAXBUFFER', name + ' maxBuffer length exceeded'); kill(); }
      } else list.push(chunk);
    };
  }
  if (child.stdout) child.stdout.on('data', collect(out, 0, 'stdout'));
  if (child.stderr) child.stderr.on('data', collect(err, 1, 'stderr'));
  if (o.timeout > 0) timer = timers.setTimeout(function () { timer = null; kill(); }, o.timeout);
  child.on('close', finish);
  child.on('error', function (e) { failure = e; if (child.stdout) child.stdout.destroy(); if (child.stderr) child.stderr.destroy(); finish(); });
  return child;
}
function exec(command, options, callback) {
  if (typeof options === 'function') { callback = options; options = undefined; }
  var o = execOptions('exec', command, options);
  o.__command = command;
  return execFile(command, [], o, callback);
}
function promised(fn) {
  return function () {
    var args = Array.prototype.slice.call(arguments), child, p = new Promise(function (resolve, reject) {
      args.push(function (e, stdout, stderr) { if (e) { e.stdout = stdout; e.stderr = stderr; reject(e); } else resolve({ stdout: stdout, stderr: stderr }); });
      child = fn.apply(null, args);
    });
    p.child = child;
    return p;
  };
}
Object.defineProperty(exec, util.promisify.custom, { value: promised(exec) });
Object.defineProperty(execFile, util.promisify.custom, { value: promised(execFile) });
exports.spawn = spawn; exports.exec = exec; exports.execFile = execFile; exports.execSync = execSync; exports.execFileSync = execFileSync; exports.spawnSync = spawnSync; exports.ChildProcess = ChildProcess; exports._wrapped = true;
