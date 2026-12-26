// require('child_process'): spawn, exec, execFile and their *Sync forms as Node's, on the engine's process starting (host.more.cp_* of ffi_jsmore.c: as root where the system allows, a process group
// of its own, ended with the script). XtouchPR's own code; names as the original lists them, answers checked against Node 20 on the PC, not verified against the original.
// The pipes of a child are small event emitters (data, end, close; write, end), not the classes of require('stream'). A child that is still running is looked at by a timer of the context's
// event loop: its events arrive while the script sleeps or pumps. Not here: fork, IPC channels, stdio given as streams or file descriptors, detached.
var host = internal.host, more = host.more, Buffer = internal.require('buffer').Buffer, EventEmitter = internal.require('events').EventEmitter, coded = internal.coded, invalidType = internal.invalidType;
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
  var info = host.errname(-errno), e = new Error('spawn ' + file + ' ' + info[0]);
  e.errno = errno; e.code = info[0]; e.syscall = 'spawn ' + file; e.path = file; e.spawnargs = args.slice(1);
  return e;
}
function shellPath() { var p = internal.global.SHELL_EXE_PATH; return typeof p === 'string' && typeof host.stat(p, true) !== 'number' ? p : '/bin/sh'; }
// (file, args, options) as Node normalizes them: { file, args (with argv0), options, envPairs, stdio }
function normalize(file, args, options) {
  if (typeof file !== 'string') throw invalidType('file', 'of type string', file);
  if (file.length === 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'file' cannot be empty. Received ''");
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

// ---- the pipes of a child
function Reader(fd) { EventEmitter.call(this); this.fd = fd; this.readable = true; this.destroyed = false; this._decoder = null; this._ended = false; this._paused = false; this._held = []; }
Object.setPrototypeOf(Reader.prototype, EventEmitter.prototype);
Reader.prototype.setEncoding = function setEncoding(encoding) { var SD = internal.require('string_decoder').StringDecoder; this._decoder = new SD(encoding); this.readableEncoding = encoding; return this; };
Reader.prototype._push = function (chunk) {
  var v = this._decoder ? this._decoder.write(chunk) : chunk;
  if (this._decoder && v === '') return;
  if (this._paused) this._held.push(v); else this.emit('data', v);
};
Reader.prototype._end = function () {
  if (this._ended) return;
  this._ended = true; this.readable = false;
  if (this.fd >= 0) { more.cp_close(this.fd); this.fd = -1; }
  if (this._decoder) { var rest = this._decoder.end(); if (rest) this.emit('data', rest); }
  this.emit('end'); this.destroyed = true; this.emit('close');
};
Reader.prototype.pause = function pause() { this._paused = true; return this; };
Reader.prototype.resume = function resume() { this._paused = false; while (this._held.length && !this._paused) this.emit('data', this._held.shift()); return this; };
Reader.prototype.isPaused = function isPaused() { return this._paused; };
Reader.prototype.pipe = function pipe(dest, options) {
  this.on('data', function (chunk) { dest.write(chunk); });
  if (!options || options.end !== false) this.on('end', function () { if (typeof dest.end === 'function') dest.end(); });
  return dest;
};
Reader.prototype.destroy = function destroy() { if (!this._ended) { this._ended = true; this.readable = false; this.destroyed = true; if (this.fd >= 0) { more.cp_close(this.fd); this.fd = -1; } this.emit('close'); } return this; };
function Writer(fd) { EventEmitter.call(this); this.fd = fd; this.writable = true; this.destroyed = false; this._queue = []; this._ending = false; this._closed = false; }
Object.setPrototypeOf(Writer.prototype, EventEmitter.prototype);
Writer.prototype.write = function write(chunk, encoding, callback) {
  if (typeof encoding === 'function') { callback = encoding; encoding = undefined; }
  if (this._ending || this._closed) { var e = coded(Error, 'ERR_STREAM_WRITE_AFTER_END', 'write after end'); if (callback) nextTick(callback, e); this.emit('error', e); return false; }
  if (typeof chunk === 'string') chunk = Buffer.from(chunk, encoding);
  else if (ArrayBuffer.isView(chunk)) chunk = new Uint8Array(chunk.buffer, chunk.byteOffset, chunk.byteLength);
  else throw invalidType('chunk', 'of type string or an instance of Buffer, TypedArray, or DataView', chunk);
  this._queue.push({ bytes: chunk, at: 0, callback: callback });
  this._flush();
  return this._queue.length === 0;
};
Writer.prototype._flush = function () {
  while (this._queue.length && !this._closed) {
    var q = this._queue[0], n = more.cp_write(this.fd, q.bytes, q.at);
    if (n < 0) { this._fail(internal.sysError(n, 'write')); return; }
    q.at += n;
    if (q.at < q.bytes.length) return;                                   // the pipe is full: the timer of the child goes on
    this._queue.shift();
    if (q.callback) nextTick(q.callback, null);
  }
  if (!this._queue.length && this._ending) this._close();
  else if (!this._queue.length) this.emit('drain');
};
Writer.prototype._fail = function (e) { var q = this._queue; this._queue = []; this._close(); q.forEach(function (x) { if (x.callback) nextTick(x.callback, e); }); if (this.listenerCount('error')) this.emit('error', e); };
Writer.prototype._close = function () {
  if (this._closed) return;
  this._closed = true; this.writable = false; this.destroyed = true;
  if (this.fd >= 0) { more.cp_close(this.fd); this.fd = -1; }
  this.emit('finish'); this.emit('close');
};
Writer.prototype.end = function end(chunk, encoding, callback) {
  if (typeof chunk === 'function') { callback = chunk; chunk = undefined; } else if (typeof encoding === 'function') { callback = encoding; encoding = undefined; }
  if (chunk !== undefined && chunk !== null) this.write(chunk, encoding);
  if (callback) this.once('finish', callback);
  this._ending = true;
  if (!this._queue.length) this._close();
  return this;
};
Writer.prototype.destroy = function destroy() { this._queue = []; this._close(); return this; };

// ---- a running child
function ChildProcess() {
  EventEmitter.call(this);
  this.exitCode = null; this.signalCode = null; this.killed = false; this.connected = false; this.spawnfile = null;
  this._exited = false; this._closed = false; this._timer = null; this._idle = 0;
}
Object.setPrototypeOf(ChildProcess.prototype, EventEmitter.prototype);
function drain(reader) {                                                // what is there now; true when the pipe has ended
  if (!reader || reader._ended) return true;
  for (var i = 0; i < 64; i++) {
    var n = more.cp_read(reader.fd, 65536);
    if (n > 0) { var b = Buffer.allocUnsafe(n); more.take(b); reader._push(b); continue; }
    if (n === 0) return false;
    reader._end();
    return true;
  }
  return false;
}
ChildProcess.prototype._poll = function () {
  var self = this, busy = false;
  this._timer = null;
  if (this.stdin && !this.stdin._closed && this.stdin._queue.length) { this.stdin._flush(); busy = true; }
  var a = drain(this.stdout), b = drain(this.stderr);
  if (!this._exited) {
    var w = more.cp_wait(this.pid);
    if (w) {
      this._exited = true;
      if (w[1]) this.signalCode = signalNames[w[1]] || w[1]; else this.exitCode = w[0];
      if (this.stdin && !this.stdin._closed) this.stdin.destroy();
      this.emit('exit', this.exitCode, this.signalCode);
      busy = true;
    }
  }
  if (this._exited && a && b) { if (!this._closed) { this._closed = true; this.emit('close', this.exitCode, this.signalCode); } return; }
  this._idle = busy ? 0 : Math.min(this._idle + 1, 6);
  this._timer = timers.setTimeout(function () { self._poll(); }, this._idle < 3 ? 2 : this._idle < 6 ? 10 : 30);
};
ChildProcess.prototype.kill = function kill(signal) {
  var n = signalNumber(signal);
  if (this.pid === undefined || this._exited) return false;
  var r = more.cp_kill(this.pid, n);
  if (r < 0) return false;
  if (n !== 0) this.killed = true;
  return true;
};
ChildProcess.prototype.ref = function ref() {}; ChildProcess.prototype.unref = function unref() {};
ChildProcess.prototype[Symbol.dispose] = function () { if (!this.killed) this.kill(); };
function checkTimeout(o) { if (o.timeout !== undefined && o.timeout !== null && !(typeof o.timeout === 'number' && o.timeout >= 0 && Math.floor(o.timeout) === o.timeout)) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "timeout" is out of range. It must be an unsigned integer. Received ' + util.inspect(o.timeout)); }
function spawn(file, args, options) {
  var n = normalize(file, args, options), child = new ChildProcess(), o = n.options;
  checkTimeout(o);
  var killSignal = signalNumber(o.killSignal);
  child.spawnfile = n.file; child.spawnargs = n.args;
  var r = start(n);
  if (typeof r === 'number') {
    child._exited = true; child._closed = true; child.stdin = child.stdout = child.stderr = null;
    nextTick(function () { child.exitCode = r; child.emit('error', spawnError(r, n.file, n.args)); nextTick(function () { child.emit('close', r, null); }); });
    if (n.modes[0] === 0) { child.stdin = new Writer(-1); child.stdin._closed = true; child.stdin.writable = false; }
    if (n.modes[1] === 0) { child.stdout = new Reader(-1); child.stdout._ended = true; }
    if (n.modes[2] === 0) { child.stderr = new Reader(-1); child.stderr._ended = true; }
    child.stdio = [child.stdin, child.stdout, child.stderr];
    return child;
  }
  child.pid = r[0]; child.stdin = child.stdout = child.stderr = null;
  if (r[1] >= 0) child.stdin = new Writer(r[1]);
  if (r[2] >= 0) child.stdout = new Reader(r[2]);
  if (r[3] >= 0) child.stderr = new Reader(r[3]);
  child.stdio = [child.stdin, child.stdout, child.stderr];
  nextTick(function () { child.emit('spawn'); });
  child._timer = timers.setTimeout(function () { child._poll(); }, 1);
  if (o.timeout > 0) { var t = timers.setTimeout(function () { if (!child._exited) { more.cp_kill(child.pid, killSignal); child.killed = true; } }, o.timeout); child.once('exit', function () { timers.clearTimeout(t); }); }
  if (o.signal) {
    var onAbort = function () { if (!child._exited) { more.cp_kill(child.pid, killSignal); child.killed = true; var e = new internal.global.AbortError('The operation was aborted', { cause: o.signal.reason }); child.emit('error', e); } };
    if (o.signal.aborted) nextTick(onAbort); else { o.signal.addEventListener('abort', onAbort, { once: true }); child.once('exit', function () { o.signal.removeEventListener('abort', onAbort); }); }
  }
  return child;
}

// ---- waiting for a child inside the call
function spawnSync(file, args, options) {
  var n = normalize(file, args, options), o = n.options, input = null, maxBuffer = o.maxBuffer === undefined ? 1024 * 1024 : o.maxBuffer, killSignal = signalNumber(o.killSignal);
  if (o.input !== undefined && o.input !== null) {
    if (typeof o.input === 'string') input = Buffer.from(o.input, o.encoding && o.encoding !== 'buffer' ? o.encoding : 'utf8');
    else if (ArrayBuffer.isView(o.input)) input = new Uint8Array(o.input.buffer, o.input.byteOffset, o.input.byteLength);
    else throw invalidType('options.stdio[0]', 'of type string or an instance of Buffer, TypedArray, or DataView', o.input);
  }
  checkTimeout(o);
  var result = { status: null, signal: null, output: null, pid: 0, stdout: null, stderr: null }, r = start(n);
  if (typeof r === 'number') { result.error = spawnError(r, n.file, n.args); result.error.syscall = 'spawnSync ' + n.file; result.error.message = 'spawnSync ' + n.file + ' ' + result.error.code; return result; }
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
        var b = Buffer.allocUnsafe(got); more.take(b); chunks[i].push(b); sizes[i] += got; busy = true;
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
  if (w[1]) result.signal = signalNames[w[1]] || w[1]; else result.status = w[0];
  var enc = o.encoding && o.encoding !== 'buffer' ? o.encoding : null;
  function text(i, mode) { if (mode !== 0) return null; var all = Buffer.concat(chunks[i]); return enc ? all.toString(enc) : all; }
  result.stdout = text(1, n.modes[1]); result.stderr = text(2, n.modes[2]);
  result.output = [null, result.stdout, result.stderr];
  return result;
}
function checkSync(ret, n, command) {
  if (ret.error) { ret.error.spawnargs = n.args.slice(1); Object.assign(ret.error, { status: ret.status, signal: ret.signal, output: ret.output, pid: ret.pid, stdout: ret.stdout, stderr: ret.stderr }); throw ret.error; }
  if (ret.status !== 0) {
    var msg = 'Command failed: ' + command, err;
    if (ret.stderr && ret.stderr.length > 0) msg += '\n' + ret.stderr.toString();
    err = new Error(msg);
    Object.assign(err, { status: ret.status, signal: ret.signal, output: ret.output, pid: ret.pid, stdout: ret.stdout, stderr: ret.stderr });
    throw err;
  }
  return ret.stdout;
}
function execFileSync(file, args, options) {
  var n = normalize(file, args, options);
  return checkSync(spawnSync(file, args, options), n, n.args.join(' '));
}
function execOptions(command, options) {
  if (typeof command !== 'string') throw invalidType('command', 'of type string', command);
  if (command.length === 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'command' cannot be empty. Received ''");
  if (options !== undefined && options !== null && typeof options !== 'object') throw invalidType('options', 'of type object', options);
  var o = Object.assign({}, options);
  o.shell = typeof o.shell === 'string' ? o.shell : true;
  return o;
}
function execSync(command, options) {
  var o = execOptions(command, options), ret = spawnSync(command, [], o);
  return checkSync(ret, { args: [0] }, command);
}

// ---- collecting the output of a child for a callback
function execFile(file, args, options, callback) {
  if (typeof args === 'function') { callback = args; args = []; options = undefined; }
  else if (args !== null && typeof args === 'object' && !Array.isArray(args)) { callback = options; options = args; args = []; }
  if (typeof options === 'function') { callback = options; options = undefined; }
  if (callback !== undefined && callback !== null && typeof callback !== 'function') throw invalidType('callback', 'of type function', callback);
  var o = Object.assign({ encoding: 'utf8', timeout: 0, maxBuffer: 1024 * 1024, killSignal: 'SIGTERM' }, options), child = spawn(file, args, { cwd: o.cwd, env: o.env, shell: o.shell, signal: o.signal, argv0: o.argv0 });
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
    if (!e) { e = new Error('Command failed: ' + cmd + '\n' + (enc ? stderr : stderr.toString())); e.code = code < 0 ? host.errname(-code)[0] : code; e.killed = child.killed || killed; e.signal = signal; }
    e.cmd = cmd;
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
  var o = execOptions(command, options);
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
exports.spawn = spawn; exports.exec = exec; exports.execFile = execFile; exports.execSync = execSync; exports.execFileSync = execFileSync; exports.spawnSync = spawnSync; exports.ChildProcess = ChildProcess;
