// require('fs'): files through the native functions of ffi_jsnode.c. The synchronous functions are the real ones; the callback and promise forms run them in a later turn of the event loop.
// Streams (createReadStream, createWriteStream) and watch are in jsnet_fs.js.
var host = internal.host, invalidType = internal.invalidType, coded = internal.coded, Buffer = internal.require('buffer').Buffer, pathModule = internal.require('path');
var constants = Object.assign({}, host.constants, { COPYFILE_EXCL: 1, S_IFMT: 0xf000, S_IFREG: 0x8000, S_IFDIR: 0x4000, S_IFCHR: 0x2000, S_IFBLK: 0x6000, S_IFIFO: 0x1000, S_IFLNK: 0xa000, S_IFSOCK: 0xc000 });
var O = host.constants;

// The texts of refused arguments are those of XXTouch 1.3.8 (asked 2026-12-26): "fs.openSync: path must be a string".
function bad(fn, text) { return coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'fs.' + fn + ': ' + text); }
function pathOf(p, fn) {
  if (typeof p === 'string') { if (p.indexOf('\u0000') >= 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', 'fs.' + fn + ': path must not have a null byte'); return p; }
  if (p instanceof Uint8Array) return Buffer.from(p).toString();
  if (p !== null && typeof p === 'object' && typeof p.href === 'string' && typeof p.protocol === 'string') return internal.require('url').fileURLToPath(p);
  throw bad(fn, 'path must be a string');
}
function check(r, syscall, path, dest) { if (typeof r === 'number' && r < 0) throw internal.sysError(r, syscall, path, dest); return r; }
function fdOf(fd, fn) { if (typeof fd !== 'number') throw bad(fn, 'fd must be a number'); return Math.trunc(fd); }
function modeOf(mode, dflt, fn) {
  if (mode === undefined || mode === null) return dflt;
  if (typeof mode === 'string') { if (!/^[0-7]+$/.test(mode)) throw bad(fn, 'mode must be a number'); return parseInt(mode, 8); }
  if (typeof mode !== 'number') throw bad(fn, 'mode must be a number');
  return mode;
}
function flagsOf(flags, fn) {
  if (flags === undefined || flags === null) return O.O_RDONLY;
  if (typeof flags === 'number') return Math.trunc(flags);
  switch (flags) {
    case 'r': case 'rs': case 'sr': return O.O_RDONLY;
    case 'r+': case 'rs+': case 'sr+': return O.O_RDWR;
    case 'w': return O.O_TRUNC | O.O_CREAT | O.O_WRONLY;
    case 'wx': case 'xw': return O.O_TRUNC | O.O_CREAT | O.O_WRONLY | O.O_EXCL;
    case 'w+': return O.O_TRUNC | O.O_CREAT | O.O_RDWR;
    case 'wx+': case 'xw+': return O.O_TRUNC | O.O_CREAT | O.O_RDWR | O.O_EXCL;
    case 'a': case 'as': case 'sa': return O.O_APPEND | O.O_CREAT | O.O_WRONLY;
    case 'ax': case 'xa': return O.O_APPEND | O.O_CREAT | O.O_WRONLY | O.O_EXCL;
    case 'a+': case 'as+': case 'sa+': return O.O_APPEND | O.O_CREAT | O.O_RDWR;
    case 'ax+': case 'xa+': return O.O_APPEND | O.O_CREAT | O.O_RDWR | O.O_EXCL;
  }
  throw coded(Error, 'ERR_INVALID_ARG_VALUE', 'fs.' + fn + ': invalid flags');
}
function optionsOf(options, dflt) {
  if (options === undefined || options === null || typeof options === 'function') return dflt;
  if (typeof options === 'string') { if (!Buffer.isEncoding(options) && options !== 'buffer') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument '" + options + "' is invalid encoding. Received 'encoding'"); return Object.assign({}, dflt, { encoding: options }); }
  if (typeof options !== 'object') throw invalidType('options', 'one of type string or an instance of Object', options);
  var o = Object.assign({}, dflt, options);
  if (o.encoding && o.encoding !== 'buffer' && !Buffer.isEncoding(o.encoding)) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument '" + o.encoding + "' is invalid encoding. Received 'encoding'");
  return o;
}
function bytesOf(data, encoding, fn) {
  if (typeof data === 'string') return Buffer.from(data, encoding || 'utf8');
  if (ArrayBuffer.isView(data)) return new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
  if (data instanceof ArrayBuffer) return new Uint8Array(data);
  throw bad(fn, 'data must be a string or an ArrayBuffer');
}

// ---- Stats, Dirent
function Stats(a) {
  this.dev = a[0]; this.mode = a[1]; this.nlink = a[2]; this.uid = a[3]; this.gid = a[4]; this.rdev = a[5]; this.blksize = a[6]; this.ino = a[7]; this.size = a[8]; this.blocks = a[9];
  this.atimeMs = a[10]; this.mtimeMs = a[11]; this.ctimeMs = a[12]; this.birthtimeMs = a[13];
  this.atime = new Date(a[10]); this.mtime = new Date(a[11]); this.ctime = new Date(a[12]); this.birthtime = new Date(a[13]);
}
[['isDirectory', 0x4000], ['isFile', 0x8000], ['isBlockDevice', 0x6000], ['isCharacterDevice', 0x2000], ['isSymbolicLink', 0xa000], ['isFIFO', 0x1000], ['isSocket', 0xc000]].forEach(function (k) {
  Stats.prototype[k[0]] = function () { return (this.mode & 0xf000) === k[1]; };
});
function Dirent(name, kind, dir) { this.name = name; this.parentPath = dir; this.path = dir; Object.defineProperty(this, '_kind', { value: kind }); }
[['isFile', 1], ['isDirectory', 2], ['isSymbolicLink', 3]].forEach(function (k) { Dirent.prototype[k[0]] = function () { return this._kind === k[1]; }; });
['isBlockDevice', 'isCharacterDevice', 'isFIFO', 'isSocket'].forEach(function (n) { Dirent.prototype[n] = function () { return false; }; });

var fs = { constants: constants, Stats: Stats, Dirent: Dirent };
fs.F_OK = O.F_OK; fs.R_OK = O.R_OK; fs.W_OK = O.W_OK; fs.X_OK = O.X_OK;
function statWith(path, follow, options, syscall) {
  path = pathOf(path, syscall + 'Sync');
  var r = host.stat(path, follow);
  if (typeof r === 'number') { if (options && options.throwIfNoEntry === false && host.errname(-r)[0] === 'ENOENT') return undefined; throw internal.sysError(r, syscall, path); }
  return new Stats(r);
}
fs.statSync = function statSync(path, options) { return statWith(path, true, options, 'stat'); };
fs.lstatSync = function lstatSync(path, options) { return statWith(path, false, options, 'lstat'); };
fs.fstatSync = function fstatSync(fd) { return new Stats(check(host.fstat(fdOf(fd, 'fstatSync')), 'fstat')); };
fs.existsSync = function existsSync(path) { try { path = pathOf(path, 'existsSync'); } catch (e) { return false; } return typeof host.stat(path, true) !== 'number'; };
fs.accessSync = function accessSync(path, mode) { path = pathOf(path, 'accessSync'); check(host.access(path, typeof mode === 'number' ? mode : O.F_OK), 'access', path); };
fs.openSync = function openSync(path, flags, mode) { path = pathOf(path, 'openSync'); return check(host.open(path, flagsOf(flags, 'openSync'), modeOf(mode, 438, 'openSync')), 'open', path); };
fs.closeSync = function closeSync(fd) { check(host.close(fdOf(fd, 'closeSync')), 'close'); };
fs.readSync = function readSync(fd, buffer, offset, length, position) {
  fdOf(fd, 'readSync');
  if (!ArrayBuffer.isView(buffer)) throw invalidType('buffer', 'an instance of Buffer, TypedArray, or DataView', buffer);
  if (offset !== null && typeof offset === 'object') { position = offset.position; length = offset.length; offset = offset.offset; }
  var bytes = new Uint8Array(buffer.buffer, buffer.byteOffset, buffer.byteLength);
  if (offset === undefined || offset === null) offset = 0;
  if (typeof offset !== 'number') throw invalidType('offset', 'of type number', offset);
  if (offset < 0 || offset > bytes.length || offset !== Math.floor(offset)) throw internal.outOfRange('offset', '>= 0 && <= ' + bytes.length, offset);
  if (length === undefined) length = bytes.length - offset;
  if (typeof length !== 'number') throw invalidType('length', 'of type number', length);
  if (length < 0 || length > bytes.length - offset || length !== Math.floor(length)) throw internal.outOfRange('length', '>= 0 && <= ' + (bytes.length - offset), length);
  if (length === 0) return 0;
  return check(host.read(fd, bytes, offset, length, typeof position === 'number' && position >= 0 ? position : typeof position === 'bigint' ? Number(position) : -1), 'read');
};
fs.writeSync = function writeSync(fd, buffer, offset, length, position) {
  fdOf(fd, 'writeSync');
  var bytes;
  if (typeof buffer === 'string') { bytes = Buffer.from(buffer, typeof length === 'string' ? length : 'utf8'); position = offset; offset = 0; length = bytes.length; }
  else {
    if (!ArrayBuffer.isView(buffer)) throw invalidType('buffer', 'of type string or an instance of Buffer, TypedArray, or DataView', buffer);
    bytes = new Uint8Array(buffer.buffer, buffer.byteOffset, buffer.byteLength);
    if (offset !== null && typeof offset === 'object') { position = offset.position; length = offset.length; offset = offset.offset; }
    if (offset === undefined || offset === null) offset = 0;
    if (typeof offset !== 'number') throw invalidType('offset', 'of type number', offset);
    if (offset < 0 || offset > bytes.length) throw internal.outOfRange('offset', '>= 0 && <= ' + bytes.length, offset);
    if (length === undefined || length === null) length = bytes.length - offset;
    if (typeof length !== 'number') throw invalidType('length', 'of type number', length);
    if (length < 0 || length > bytes.length - offset) throw internal.outOfRange('length', '>= 0 && <= ' + (bytes.length - offset), length);
  }
  if (length === 0) return 0;
  return check(host.write(fd, bytes, offset, length, typeof position === 'number' && position >= 0 ? position : -1), 'write');
};
fs.fsyncSync = function fsyncSync(fd) { check(host.fsync(fdOf(fd, 'fsyncSync')), 'fsync'); };
fs.fdatasyncSync = function fdatasyncSync(fd) { check(host.fsync(fdOf(fd, 'fdatasyncSync')), 'fdatasync'); };
fs.ftruncateSync = function ftruncateSync(fd, len) { check(host.ftruncate(fdOf(fd, 'ftruncateSync'), len === undefined ? 0 : Math.max(0, +len)), 'ftruncate'); };
function readAll(fd) {
  var st = check(host.fstat(fd), 'fstat'), size = (st[1] & 0xf000) === 0x8000 ? st[8] : 0, chunks = [], total = 0, n;
  if ((st[1] & 0xf000) === 0x4000) throw internal.sysError(-host.eisdir, 'read');
  if (size > 0) {
    var whole = Buffer.allocUnsafe(size);
    while (total < size && (n = check(host.read(fd, whole, total, size - total, -1), 'read')) > 0) total += n;
    if (total < size) return whole.subarray(0, total);
    chunks.push(whole);
  }
  for (;;) {      // a file that grew, or one whose size is not told
    var more = Buffer.allocUnsafe(65536);
    n = check(host.read(fd, more, 0, more.length, -1), 'read');
    if (n <= 0) break;
    chunks.push(more.subarray(0, n)); total += n;
  }
  return chunks.length === 1 ? chunks[0] : Buffer.concat(chunks, total);
}
fs.readFileSync = function readFileSync(path, options) {
  options = optionsOf(options, { flag: 'r' });
  var own = typeof path !== 'number', fd = own ? fs.openSync(pathOf(path, 'readFileSync'), options.flag, 438) : fdOf(path, 'readFileSync'), data;
  try { data = readAll(fd); } catch (e) { if (own && e.syscall === 'read' && e.code === 'EISDIR') throw internal.sysError(-host.eisdir, 'open', path); throw e; } finally { if (own) host.close(fd); }
  return options.encoding && options.encoding !== 'buffer' ? data.toString(options.encoding) : data;
};
function writeAll(fd, bytes, position) {
  var done = 0;
  while (done < bytes.length) { var n = check(host.write(fd, bytes, done, bytes.length - done, position === undefined ? -1 : position + done), 'write'); if (n <= 0) break; done += n; }
}
function writeWith(path, data, options, flag, fn) {
  options = optionsOf(options, { encoding: 'utf8', mode: 438, flag: flag });
  var bytes = bytesOf(data, options.encoding, fn), own = typeof path !== 'number', fd = own ? fs.openSync(pathOf(path, fn), options.flag, options.mode) : fdOf(path, fn);
  try { writeAll(fd, bytes); if (options.flush) check(host.fsync(fd), 'fsync'); } finally { if (own) host.close(fd); }
}
fs.writeFileSync = function writeFileSync(path, data, options) { writeWith(path, data, options, 'w', 'writeFileSync'); };
fs.appendFileSync = function appendFileSync(path, data, options) { writeWith(path, data, options, 'a', 'appendFileSync'); };
fs.renameSync = function renameSync(from, to) { from = pathOf(from, 'renameSync'); to = pathOf(to, 'renameSync'); check(host.rename(from, to), 'rename', from, to); };
fs.chmodSync = function chmodSync(path, mode) { path = pathOf(path, 'chmodSync'); if (mode === undefined) throw bad('chmodSync', 'mode must be a number'); check(host.chmod(path, modeOf(mode, undefined, 'chmodSync')), 'chmod', path); };
fs.lchmodSync = function lchmodSync(path, mode) { path = pathOf(path, 'lchmodSync'); check(host.lchmod(path, modeOf(mode, undefined, 'lchmodSync')), 'lchmod', path); };
function idOf(v, fn) { if (typeof v !== 'number') throw bad(fn, 'uid and gid must be numbers'); return v; }
fs.chownSync = function chownSync(path, uid, gid) { path = pathOf(path, 'chownSync'); check(host.chown(path, idOf(uid, 'chownSync'), idOf(gid, 'chownSync')), 'chown', path); };
fs.lchownSync = function lchownSync(path, uid, gid) { path = pathOf(path, 'lchownSync'); check(host.lchown(path, idOf(uid, 'lchownSync'), idOf(gid, 'lchownSync')), 'lchown', path); };
function seconds(t, name) {
  if (typeof t === 'number' && isFinite(t)) return t < 0 ? Date.now() / 1000 : t;
  if (typeof t === 'string' && isFinite(+t)) return +t;
  if (t instanceof Date) return t.getTime() / 1000;
  return 0;      // XXTouch takes it without an error
}
fs.utimesSync = function utimesSync(path, atime, mtime) { path = pathOf(path, 'utimesSync'); check(host.utimes(path, seconds(atime, 'atime'), seconds(mtime, 'mtime')), 'utimes', path); };
fs.lutimesSync = function lutimesSync(path, atime, mtime) { path = pathOf(path, 'lutimesSync'); check(host.lutimes(path, seconds(atime, 'atime'), seconds(mtime, 'mtime')), 'lutime', path); };
fs.truncateSync = function truncateSync(path, len) {
  if (typeof path === 'number') return fs.ftruncateSync(path, len);
  path = pathOf(path, 'truncateSync');
  if (len !== undefined && typeof len !== 'number') throw bad('truncateSync', 'len must be a number');      // inferred: a wrong length must not empty the file
  check(host.truncate(path, Math.max(0, len || 0)), 'truncate', path);
};
fs.symlinkSync = function symlinkSync(target, path) { target = pathOf(target, 'symlinkSync'); path = pathOf(path, 'symlinkSync'); check(host.symlink(target, path), 'symlink', path, target); };
fs.linkSync = function linkSync(existing, path) { existing = pathOf(existing, 'linkSync'); path = pathOf(path, 'linkSync'); check(host.link(existing, path), 'link', existing, path); };
function textOr(s, options) { options = optionsOf(options, {}); return options.encoding === 'buffer' ? Buffer.from(s) : s; }
fs.readlinkSync = function readlinkSync(path, options) { path = pathOf(path, 'readlinkSync'); return textOr(check(host.readlink(path), 'readlink', path), options); };
fs.realpathSync = function realpathSync(path, options) {
  path = pathOf(path, 'realpathSync');
  var r = host.realpath(path);
  if (typeof r === 'number') throw internal.sysError(r, 'realpath', path);
  return textOr(r, options);
};
fs.realpathSync.native = fs.realpathSync;
fs.mkdtempSync = function mkdtempSync(prefix, options) { prefix = pathOf(prefix, 'mkdtempSync'); return textOr(check(host.mkdtemp(prefix), 'mkdtemp', prefix + 'XXXXXX'), options); };
var made;                                                                 // the first folder the last mkdirSync made: the answer of fs.promises.mkdir
fs.mkdirSync = function mkdirSync(path, options) {
  made = undefined;
  path = pathOf(path, 'mkdirSync');
  var recursive = false, mode = 511;
  if (typeof options === 'number' || typeof options === 'string') mode = modeOf(options, 511, 'mkdirSync');
  else if (options) { if (options.recursive !== undefined) { if (typeof options.recursive !== 'boolean') throw invalidType('options.recursive', 'of type boolean', options.recursive); recursive = options.recursive; } mode = modeOf(options.mode, 511, 'mkdirSync'); }
  if (!recursive) { check(host.mkdir(path, mode), 'mkdir', path); return undefined; }
  var full = path.length > 1 ? path.replace(/\/+$/, '') : path, todo = [], at = full, st;
  while (typeof (st = host.stat(at, true)) === 'number') { todo.push(at); var up = pathModule.dirname(at); if (up === at) { st = host.stat(at, true); break; } at = up; }
  if (typeof st !== 'number' && (st[1] & 0xf000) !== 0x4000) throw internal.sysError(todo.length ? -host.enotdir : -host.eexist, 'mkdir', path);
  for (var i = todo.length - 1; i >= 0; i--) { var r = host.mkdir(todo[i], mode); if (r < 0 && !(host.errname(-r)[0] === 'EEXIST')) throw internal.sysError(r, 'mkdir', path); }
  made = todo.length ? todo[todo.length - 1] : undefined;
  return undefined;
};
fs.readdirSync = function readdirSync(path, options) {
  path = pathOf(path, 'readdirSync');
  options = optionsOf(options, {});
  var out = [];
  (function walk(dir, prefix) {
    var list = check(host.readdir(dir), 'scandir', dir);
    for (var i = 0; i < list.length; i += 2) {
      var name = list[i], kind = list[i + 1];
      if (options.withFileTypes) out.push(new Dirent(options.encoding === 'buffer' ? Buffer.from(name) : name, kind, dir));
      else out.push(options.encoding === 'buffer' ? Buffer.from(prefix + name) : prefix + name);
      if (options.recursive && kind === 2) walk(dir + (dir[dir.length - 1] === '/' ? '' : '/') + name, prefix + name + '/');
    }
  })(path, '');
  if (!options.withFileTypes && options.encoding !== 'buffer') out.sort();
  return out;
};
fs.unlinkSync = function unlinkSync(path) { path = pathOf(path, 'unlinkSync'); check(host.unlink(path), 'unlink', path); };
function removeTree(path) {
  var st = host.stat(path, false);
  if (typeof st === 'number') return st;
  if ((st[1] & 0xf000) !== 0x4000) return host.unlink(path);
  var list = host.readdir(path);
  if (typeof list === 'number') return list;
  for (var i = 0; i < list.length; i += 2) { var r = removeTree(path + '/' + list[i]); if (r < 0) return r; }
  return host.rmdir(path);
}
fs.rmdirSync = function rmdirSync(path, options) {
  path = pathOf(path, 'rmdirSync');
  if (options && options.recursive) {
    var st = host.stat(path, false);
    if (typeof st === 'number') throw internal.sysError(st, 'rmdir', path);
    if ((st[1] & 0xf000) !== 0x4000) throw internal.sysError(-host.enotdir, 'rmdir', path);
    check(removeTree(path), 'rmdir', path);
  } else check(host.rmdir(path), 'rmdir', path);
};
fs.rmSync = function rmSync(path, options) {
  path = pathOf(path, 'rmSync');
  var force = !!(options && options.force), recursive = !!(options && options.recursive), st = host.stat(path, false);
  if (typeof st === 'number') { if (force && host.errname(-st)[0] === 'ENOENT') return; throw internal.sysError(st, 'rm', path); }
  if ((st[1] & 0xf000) === 0x4000) {
    if (!recursive) throw internal.sysError(-host.eisdir, 'rm', path);
    check(removeTree(path), 'rm', path);
  } else check(host.unlink(path), 'rm', path);
};
fs.copyFileSync = function copyFileSync(src, dest, mode) { src = pathOf(src, 'copyFileSync'); dest = pathOf(dest, 'copyFileSync'); check(host.copyfile(src, dest, !!(modeOf(mode, 0, 'copyFileSync') & 1)), 'copyfile', src, dest); };
fs.cpSync = function cpSync(src, dest, options) {
  src = pathOf(src, 'cpSync'); dest = pathOf(dest, 'cpSync');
  options = options || {};
  (function copy(from, to) {
    var st = host.stat(from, !!options.dereference);
    if (typeof st === 'number') throw internal.sysError(st, 'cp', from);
    if (typeof options.filter === 'function' && !options.filter(from, to)) return;
    var kind = st[1] & 0xf000;
    if (kind === 0x4000) {
      if (!options.recursive) throw internal.sysError(-host.eisdir, 'cp', from);
      if (typeof host.stat(to, true) === 'number') check(host.mkdir(to, st[1] & 511), 'mkdir', to);
      var list = check(host.readdir(from), 'scandir', from);
      for (var i = 0; i < list.length; i += 2) copy(from + '/' + list[i], to + '/' + list[i]);
    } else if (kind === 0xa000) {
      var target = check(host.readlink(from), 'readlink', from);
      if (typeof host.stat(to, false) !== 'number') check(host.unlink(to), 'unlink', to);
      check(host.symlink(target, to), 'symlink', target, to);
    } else {
      var there = typeof host.stat(to, false) !== 'number';
      if (there && options.force === false) { if (options.errorOnExist) { var x = coded(Error, 'ERR_FS_CP_EEXIST', 'Target already exists: cp returned EEXIST (' + to + ' already exists) ' + to); x.name = 'SystemError'; throw x; } return; }
      check(host.copyfile(from, to, false), 'copyfile', from, to);
      if (options.preserveTimestamps) host.utimes(to, st[10] / 1000, st[11] / 1000);
    }
  })(src, dest);
};
function Dir(path, list) { this.path = path; this._list = list; this._at = 0; this._closed = false; }
Dir.prototype.readSync = function readSync() { if (this._closed) throw coded(Error, 'ERR_DIR_CLOSED', 'Directory handle was closed'); return this._at < this._list.length ? this._list[this._at++] : null; };
Dir.prototype.closeSync = function closeSync() { if (this._closed) throw coded(Error, 'ERR_DIR_CLOSED', 'Directory handle was closed'); this._closed = true; };
Dir.prototype.read = function read(cb) { var self = this; if (typeof cb === 'function') { later(function () { return self.readSync(); }, cb); return undefined; } return soon(function () { return self.readSync(); }); };
Dir.prototype.close = function close(cb) { var self = this; if (typeof cb === 'function') { later(function () { self.closeSync(); }, cb); return undefined; } return soon(function () { self.closeSync(); }); };
Dir.prototype[Symbol.asyncIterator] = function () {
  var self = this;
  return { next: function () { return soon(function () { var d = self._closed ? null : self.readSync(); if (d === null && !self._closed) self._closed = true; return { value: d === null ? undefined : d, done: d === null }; }); },
    return: function () { if (!self._closed) self._closed = true; return Promise.resolve({ value: undefined, done: true }); } };
};
fs.Dir = Dir;
fs.opendirSync = function opendirSync(path, options) {
  path = pathOf(path, 'opendirSync');
  var st = host.stat(path, true);
  if (typeof st === 'number') throw internal.sysError(st, 'opendir', path);
  if ((st[1] & 0xf000) !== 0x4000) throw internal.sysError(-host.enotdir, 'opendir', path);
  var list = host.readdir(path);
  if (typeof list === 'number') throw internal.sysError(list, 'opendir', path);
  return new Dir(path, fs.readdirSync(path, { withFileTypes: true, recursive: !!(options && options.recursive) }));
};

// ---- callbacks and promises: the synchronous call, one turn of the event loop later
// As the original (asked 2026-12-28): a refused argument of the callback form is thrown at once under the name "fs.mkdir", that of a promise rejects as "fs.promises.mkdir"; a failed callback gets (error, null).
function named(e, name, as) { if (e && e.code === 'ERR_INVALID_ARG_TYPE') e.message = String(e.message).replace('fs.' + name + 'Sync:', 'fs.' + as + ':'); return e; }
function later(run, cb) { internal.timers.setImmediate(function () { var r; try { r = run(); } catch (e) { cb(e, null); return; } cb(null, r); }); }
function needCallback(name, cb) { if (typeof cb !== 'function') throw bad(name, 'callback must be a function'); }
function soon(run) { return new Promise(function (resolve, reject) { internal.timers.setImmediate(function () { try { resolve(run()); } catch (e) { reject(e); } }); }); }
var names = ['readFile', 'writeFile', 'appendFile', 'stat', 'lstat', 'mkdir', 'readdir', 'unlink', 'rmdir', 'copyFile', 'rename', 'access', 'chmod', 'chown', 'utimes', 'truncate', 'symlink', 'readlink', 'realpath', 'link', 'lutimes',
  'lchmod', 'lchown', 'mkdtemp', 'open', 'close', 'fstat', 'fsync', 'ftruncate', 'fdatasync', 'cp', 'opendir', 'rm'];
names.forEach(function (name) {
  var sync = fs[name + 'Sync'];
  var f = function () {
    var args = Array.prototype.slice.call(arguments), cb = args.pop();
    needCallback(name, cb);
    var error = null, result;
    try { result = sync.apply(fs, args); } catch (e) { if (e && e.code === 'ERR_INVALID_ARG_TYPE') throw named(e, name, name); error = e; }
    internal.timers.setImmediate(function () { if (error) cb(error, null); else cb(null, result); });
  };
  Object.defineProperty(f, 'name', { value: name });
  fs[name] = f;
});
fs.exists = function exists(path, cb) { needCallback('exists', cb); var r = fs.existsSync(path); internal.timers.setImmediate(function () { cb(r); }); };
fs.read = function read(fd, buffer, offset, length, position, cb) {
  var args = Array.prototype.slice.call(arguments); cb = args.pop();
  needCallback('read', cb);
  if (args.length === 1) { args.push(Buffer.alloc(16384)); }
  else if (args.length === 2 && !ArrayBuffer.isView(args[1])) { var o = args[1] || {}; args = [fd, o.buffer || Buffer.alloc(16384), o.offset, o.length, o.position]; }
  internal.timers.setImmediate(function () { var n; try { n = fs.readSync.apply(fs, args); } catch (e) { cb(e, 0, args[1]); return; } cb(null, n, args[1]); });
};
fs.write = function write(fd, buffer) {
  var args = Array.prototype.slice.call(arguments), cb = args.pop();
  needCallback('write', cb);
  internal.timers.setImmediate(function () { var n; try { n = fs.writeSync.apply(fs, args); } catch (e) { cb(e, 0, buffer); return; } cb(null, n, buffer); });
};
function FileHandle(fd) { this.fd = fd; }
FileHandle.prototype.close = function close() { var self = this; return soon(function () { if (self.fd >= 0) { var fd = self.fd; self.fd = -1; fs.closeSync(fd); } }); };
FileHandle.prototype.stat = function stat() { var self = this; return soon(function () { return fs.fstatSync(self.fd); }); };
FileHandle.prototype.sync = function sync() { var self = this; return soon(function () { fs.fsyncSync(self.fd); }); };
FileHandle.prototype.datasync = FileHandle.prototype.sync;
FileHandle.prototype.truncate = function truncate(len) { var self = this; return soon(function () { fs.ftruncateSync(self.fd, len); }); };
FileHandle.prototype.readFile = function readFile(options) { var self = this; return soon(function () { return fs.readFileSync(self.fd, options); }); };
FileHandle.prototype.writeFile = function writeFile(data, options) { var self = this; return soon(function () { fs.writeFileSync(self.fd, data, options); }); };
FileHandle.prototype.appendFile = FileHandle.prototype.writeFile;
FileHandle.prototype.read = function read(buffer, offset, length, position) {
  var self = this;
  if (buffer === undefined || (buffer !== null && typeof buffer === 'object' && !ArrayBuffer.isView(buffer))) { var o = buffer || {}; buffer = o.buffer || Buffer.alloc(16384); offset = o.offset; length = o.length; position = o.position; }
  return soon(function () { return { bytesRead: fs.readSync(self.fd, buffer, offset, length, position), buffer: buffer }; });
};
FileHandle.prototype.write = function write(buffer, offset, length, position) {
  var self = this;
  return soon(function () { var n = fs.writeSync(self.fd, buffer, offset, length, position); return typeof buffer === 'string' ? { bytesWritten: n, buffer: buffer } : { bytesWritten: n, buffer: buffer }; });
};
fs.FileHandle = FileHandle;
var promises = {};
['readFile', 'writeFile', 'mkdir', 'readdir', 'stat', 'unlink', 'rm', 'copyFile', 'rename', 'appendFile', 'lstat', 'access', 'chmod', 'chown', 'utimes', 'truncate', 'rmdir', 'readlink', 'realpath', 'symlink', 'link', 'lutimes',
  'lchmod', 'lchown', 'mkdtemp', 'cp', 'opendir'].forEach(function (name) {
  var sync = fs[name + 'Sync'];
  var f = function () { var args = arguments; return soon(function () { try { var r = sync.apply(fs, args); return r === undefined && name === 'mkdir' ? made : r; } catch (e) { throw named(e, name, 'promises.' + name); } }); };
  Object.defineProperty(f, 'name', { value: name });
  promises[name] = f;
});
promises.open = function open(path, flags, mode) { return soon(function () { return new FileHandle(fs.openSync(path, flags, mode)); }); };
promises.constants = constants;
fs.promises = promises;
['createReadStream', 'ReadStream', 'createWriteStream', 'WriteStream', 'watch', 'FSWatcher'].forEach(function (name) {          // jsnet_fs.js
  Object.defineProperty(fs, name, { enumerable: true, configurable: true, get: function () { return internal.require('jsnet_fs')[name]; }, set: function (v) { Object.defineProperty(fs, name, { value: v, writable: true, enumerable: true, configurable: true }); } });
});
module.exports = fs;
