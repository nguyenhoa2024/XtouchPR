// fs.createReadStream, fs.createWriteStream and their classes, as Node 20 (XtouchPR's own code; loaded by fs.js at the first use).
var fs = internal.require('fs'), stream = internal.require('stream'), Readable = stream.Readable, Writable = stream.Writable, Buffer = internal.require('buffer').Buffer;
var invalidType = internal.invalidType, outOfRange = internal.outOfRange, nextTick = internal.process.nextTick;
var kIo = Symbol('kIsPerformingIO'), kIoDone = Symbol('kIoDone');
function optionsOf(options) {
  if (options == null) return {};
  if (typeof options === 'string') return { encoding: options };
  if (typeof options !== 'object') throw invalidType('options', 'one of type string or an instance of Object', options);
  return Object.assign({}, options);
}
function position(v, name) {
  if (typeof v !== 'number') throw invalidType(name, 'of type number', v);
  if (!Number.isInteger(v)) throw outOfRange(name, 'an integer', v);
  if (v < 0 || v > Number.MAX_SAFE_INTEGER) throw outOfRange(name, '>= 0 && <= ' + Number.MAX_SAFE_INTEGER, v);
}
function target(self, path, options, flags) {
  if (options.fd == null) {
    self.fd = null;
    if (path !== null && typeof path === 'object' && typeof path.href === 'string') path = internal.require('url').fileURLToPath(path);
    if (typeof path !== 'string' && !(path instanceof Uint8Array)) throw invalidType('path', 'of type string or an instance of Buffer or URL', path);
    self.path = path; self.flags = options.flags === undefined ? flags : options.flags; self.mode = options.mode === undefined ? 438 : options.mode;
  } else {
    if (options.fd !== null && typeof options.fd === 'object' && typeof options.fd.fd === 'number') options.fd = options.fd.fd;
    if (typeof options.fd !== 'number') throw invalidType('options.fd', 'of type number', options.fd);
    self.fd = options.fd;
  }
}
function closeFile(self, err, cb) {
  if (self.fd === null || self.fd === undefined) cb(err);
  else { var fd = self.fd; self.fd = null; fs.close(fd, function (er) { cb(er || err); }); }
}
function destroyFile(err, cb) {
  var self = this;
  if (this[kIo]) this.once(kIoDone, function (er) { closeFile(self, err || er, cb); }); else closeFile(this, err, cb);
}
function construct(cb) {
  var self = this;
  if (typeof this.fd === 'number') { cb(); return; }
  fs.open(this.path, this.flags, this.mode, function (er, fd) {
    if (er) cb(er);
    else { self.fd = fd; cb(); self.emit('open', fd); self.emit('ready'); }
  });
}

function ReadStream(path, options) {
  if (!(this instanceof ReadStream)) return new ReadStream(path, options);
  options = optionsOf(options);
  if (options.highWaterMark === undefined) options.highWaterMark = 64 * 1024;
  if (options.autoDestroy === undefined) options.autoDestroy = options.autoClose === undefined ? true : options.autoClose;
  target(this, path, options, 'r');
  this.start = options.start; this.end = options.end === undefined || options.end === null ? Infinity : options.end; this.pos = undefined; this.bytesRead = 0; this[kIo] = false;
  if (this.start !== undefined) { position(this.start, 'start'); this.pos = this.start; }
  if (this.end !== Infinity) {
    position(this.end, 'end');
    if (this.start !== undefined && this.start > this.end) throw outOfRange('start', '<= "end" (here: ' + this.end + ')', this.start);
  }
  Readable.call(this, options);
  if (options.encoding) this.setEncoding(options.encoding);
}
Object.setPrototypeOf(ReadStream.prototype, Readable.prototype); Object.setPrototypeOf(ReadStream, Readable);
Object.defineProperty(ReadStream.prototype, 'autoClose', { get: function () { return this._readableState.autoDestroy; }, set: function (v) { this._readableState.autoDestroy = v; } });
ReadStream.prototype._construct = construct;
ReadStream.prototype._read = function (n) {
  var self = this;
  n = this.pos !== undefined ? Math.min(this.end - this.pos + 1, n) : Math.min(this.end - this.bytesRead + 1, n);
  if (n <= 0) { this.push(null); return; }
  var buf = Buffer.allocUnsafeSlow(n);
  this[kIo] = true;
  fs.read(this.fd, buf, 0, n, this.pos === undefined ? null : this.pos, function (er, bytesRead, b) {
    self[kIo] = false;
    if (self.destroyed) { self.emit(kIoDone, er); return; }
    if (er) stream._internal.errorOrDestroy(self, er);
    else if (bytesRead > 0) {
      if (self.pos !== undefined) self.pos += bytesRead;
      self.bytesRead += bytesRead;
      self.push(bytesRead !== b.length ? b.subarray(0, bytesRead) : b);
    } else self.push(null);
  });
};
ReadStream.prototype._destroy = destroyFile;
ReadStream.prototype.close = function (cb) { if (typeof cb === 'function') stream.finished(this, cb); this.destroy(); };
Object.defineProperty(ReadStream.prototype, 'pending', { get: function () { return this.fd === null; }, configurable: true });

function WriteStream(path, options) {
  if (!(this instanceof WriteStream)) return new WriteStream(path, options);
  options = optionsOf(options);
  options.decodeStrings = true;
  target(this, path, options, 'w');
  this.start = options.start; this.pos = undefined; this.bytesWritten = 0; this[kIo] = false;
  if (this.start !== undefined) { position(this.start, 'start'); this.pos = this.start; }
  if (options.autoDestroy === undefined) options.autoDestroy = options.autoClose === undefined ? true : options.autoClose;
  Writable.call(this, options);
  if (options.encoding) this.setDefaultEncoding(options.encoding);
}
Object.setPrototypeOf(WriteStream.prototype, Writable.prototype); Object.setPrototypeOf(WriteStream, Writable);
Object.defineProperty(WriteStream.prototype, 'autoClose', { get: function () { return this._writableState.autoDestroy; }, set: function (v) { this._writableState.autoDestroy = v; } });
WriteStream.prototype._construct = construct;
function writeAll(self, data, size, pos, cb) {
  fs.write(self.fd, data, 0, size, pos === undefined ? null : pos, function (er, bytesWritten, buffer) {
    if (self.destroyed || er) { cb(er || internal.coded(Error, 'ERR_STREAM_DESTROYED', 'Cannot call write after a stream was destroyed')); return; }
    self.bytesWritten += bytesWritten;
    size -= bytesWritten;
    if (pos !== undefined) pos += bytesWritten;
    if (size) writeAll(self, buffer.subarray(bytesWritten), size, pos, cb); else cb();
  });
}
WriteStream.prototype._write = function (data, encoding, cb) {
  var self = this;
  this[kIo] = true;
  writeAll(this, data, data.length, this.pos, function (er) {
    self[kIo] = false;
    if (self.destroyed) { cb(er); self.emit(kIoDone, er); return; }
    cb(er);
  });
  if (this.pos !== undefined) this.pos += data.length;
};
WriteStream.prototype._destroy = destroyFile;
WriteStream.prototype.close = function (cb) {
  if (cb) {
    if (this.closed) { nextTick(cb); return; }
    this.on('close', cb);
  }
  if (!this.autoClose) this.on('finish', this.destroy);
  this.end();
};
WriteStream.prototype.destroySoon = WriteStream.prototype.end;
Object.defineProperty(WriteStream.prototype, 'pending', { get: function () { return this.fd === null; }, configurable: true });
// ---- watch(path[, options][, listener]): 'change' events with the last part of the watched path, for a folder too (seen in the original: a new or removed entry is a 'change' of the folder).
// Asked every tenth of a second: what is seen is the state (times, size, file number), so two changes in between are one event.
function FSWatcher() { if (!(this instanceof FSWatcher)) return new FSWatcher(); internal.require('events').EventEmitter.call(this); this._timer = null; }
Object.setPrototypeOf(FSWatcher.prototype, internal.require('events').EventEmitter.prototype);
FSWatcher.prototype.close = function () { if (!this._timer) return; internal.timers.clearInterval(this._timer); this._timer = null; var self = this; nextTick(function () { self.emit('close'); }); };
FSWatcher.prototype.ref = function () { if (this._timer && this._timer.ref) this._timer.ref(); return this; };
FSWatcher.prototype.unref = function () { if (this._timer && this._timer.unref) this._timer.unref(); return this; };
function watch(path, options, listener) {
  if (path instanceof internal.require('url').URL) path = internal.require('url').fileURLToPath(path);
  if (typeof path !== 'string') throw internal.coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'fs.watch: path must be a string');
  if (typeof options === 'function') { listener = options; options = {}; }
  var fs = internal.require('fs'), w = new FSWatcher(), name = internal.require('path').basename(path), last = stamp(fs.statSync(path));
  function stamp(s) { return [s.ino, s.size, s.mtimeMs, s.ctimeMs, s.mode].join(); }
  if (typeof listener === 'function') w.on('change', listener);
  w._timer = internal.timers.setInterval(function () {
    var now; try { now = stamp(fs.statSync(path)); } catch (e) { now = ''; }
    if (now === last) return;
    var kind = now === '' || last === '' ? 'rename' : 'change'; last = now;
    w.emit('change', kind, name);
  }, 100);
  if (options && options.persistent === false) w.unref();
  return w;
}
module.exports = { FSWatcher: FSWatcher, watch: watch, ReadStream: ReadStream, WriteStream: WriteStream, createReadStream: function createReadStream(path, options) { return new ReadStream(path, options); },
  createWriteStream: function createWriteStream(path, options) { return new WriteStream(path, options); } };
