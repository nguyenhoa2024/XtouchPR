// require('fs'): files through the native functions of ffi_jsnode.c. The synchronous functions are the real ones; the callback and promise forms run them in a later turn of the event loop.
// Streams (createReadStream, createWriteStream) are in jsnet_fs.js. Not here: watch.
var host = internal.host, invalidType = internal.invalidType, coded = internal.coded, Buffer = internal.require('buffer').Buffer, pathModule = internal.require('path');
var constants = Object.assign({}, host.constants, { COPYFILE_EXCL: 1, S_IFMT: 0xf000, S_IFREG: 0x8000, S_IFDIR: 0x4000, S_IFCHR: 0x2000, S_IFBLK: 0x6000, S_IFIFO: 0x1000, S_IFLNK: 0xa000, S_IFSOCK: 0xc000 });
var O = host.constants;

function pathOf(p, name) {
  if (typeof p === 'string') { if (p.indexOf('\u0000') >= 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument '" + (name || 'path') + "' must be a string, Uint8Array, or URL without null bytes. Received " + internal.require('util').inspect(p)); return p; }
  if (p instanceof Uint8Array) return Buffer.from(p).toString();
  if (p !== null && typeof p === 'object' && typeof p.href === 'string' && typeof p.protocol === 'string') return internal.require('url').fileURLToPath(p);
  throw invalidType(name || 'path', 'of type string or an instance of Buffer or URL', p);
}
function check(r, syscall, path, dest) { if (typeof r === 'number' && r < 0) throw internal.sysError(r, syscall, path, dest); return r; }
function fdOf(fd) { if (typeof fd !== 'number') throw invalidType('fd', 'of type number', fd); if (fd !== Math.floor(fd)) throw internal.outOfRange('fd', 'an integer', fd); if (fd < 0 || fd > 2147483647) throw internal.outOfRange('fd', '>= 0 && <= 2147483647', fd); return fd; }
function modeOf(mode, dflt, name) {
  if (mode === undefined || mode === null) return dflt;
  if (typeof mode === 'string') { if (!/^[0-7]+$/.test(mode)) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument '" + (name || 'mode') + "' must be a 32-bit unsigned integer or an octal string. Received '" + mode + "'"); return parseInt(mode, 8); }
  if (typeof mode !== 'number') throw invalidType(name || 'mode', 'of type number', mode);
  if (mode !== Math.floor(mode) || mode < 0 || mode > 4294967295) throw internal.outOfRange(name || 'mode', 'an integer', mode);
  return mode;
}
function flagsOf(flags) {
  if (flags === undefined || flags === null) return O.O_RDONLY;
  if (typeof flags === 'number') { if (flags !== Math.floor(flags)) throw internal.outOfRange('flags', 'an integer', flags); return flags; }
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
  throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'flags' is invalid. Received " + internal.require('util').inspect(flags));
}
function optionsOf(options, dflt) {
  if (options === undefined || options === null || typeof options === 'function') return dflt;
  if (typeof options === 'string') { if (!Buffer.isEncoding(options) && options !== 'buffer') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument '" + options + "' is invalid encoding. Received 'encoding'"); return Object.assign({}, dflt, { encoding: options }); }
  if (typeof options !== 'object') throw invalidType('options', 'one of type string or an instance of Object', options);
  var o = Object.assign({}, dflt, options);
  if (o.encoding && o.encoding !== 'buffer' && !Buffer.isEncoding(o.encoding)) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument '" + o.encoding + "' is invalid encoding. Received 'encoding'");
  return o;
}
function bytesOf(data, encoding, name) {
  if (typeof data === 'string') return Buffer.from(data, encoding || 'utf8');
  if (ArrayBuffer.isView(data)) return new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
  throw invalidType(name || 'data', 'of type string or an instance of Buffer, TypedArray, or DataView', data);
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
  path = pathOf(path);
  var r = host.stat(path, follow);
  if (typeof r === 'number') { if (options && options.throwIfNoEntry === false && host.errname(-r)[0] === 'ENOENT') return undefined; throw internal.sysError(r, syscall, path); }
  return new Stats(r);
}
fs.statSync = function statSync(path, options) { return statWith(path, true, options, 'stat'); };
fs.lstatSync = function lstatSync(path, options) { return statWith(path, false, options, 'lstat'); };
fs.fstatSync = function fstatSync(fd) { return new Stats(check(host.fstat(fdOf(fd)), 'fstat')); };
fs.existsSync = function existsSync(path) { try { path = pathOf(path); } catch (e) { return false; } return typeof host.stat(path, true) !== 'number'; };
fs.accessSync = function accessSync(path, mode) { path = pathOf(path); if (mode !== undefined && mode !== null && typeof mode !== 'number') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'mode must be int32 or null/undefined'); check(host.access(path, modeOf(mode, O.F_OK)), 'access', path); };
fs.openSync = function openSync(path, flags, mode) { path = pathOf(path); return check(host.open(path, flagsOf(flags), modeOf(mode, 438)), 'open', path); };
fs.closeSync = function closeSync(fd) { check(host.close(fdOf(fd)), 'close'); };
fs.readSync = function readSync(fd, buffer, offset, length, position) {
  fdOf(fd);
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
  fdOf(fd);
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
fs.fsyncSync = function fsyncSync(fd) { check(host.fsync(fdOf(fd)), 'fsync'); };
fs.fdatasyncSync = function fdatasyncSync(fd) { check(host.fsync(fdOf(fd)), 'fdatasync'); };
fs.ftruncateSync = function ftruncateSync(fd, len) { check(host.ftruncate(fdOf(fd), len === undefined ? 0 : Math.max(0, +len)), 'ftruncate'); };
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
  var own = typeof path !== 'number', fd = own ? fs.openSync(path, options.flag, 438) : fdOf(path), data;
  try { data = readAll(fd); } catch (e) { if (own && e.syscall === 'read' && e.code === 'EISDIR') { e.message = 'EISDIR: illegal operation on a directory, read'; } throw e; } finally { if (own) host.close(fd); }
  return options.encoding && options.encoding !== 'buffer' ? data.toString(options.encoding) : data;
};
function writeAll(fd, bytes, position) {
  var done = 0;
  while (done < bytes.length) { var n = check(host.write(fd, bytes, done, bytes.length - done, position === undefined ? -1 : position + done), 'write'); if (n <= 0) break; done += n; }
}
function writeWith(path, data, options, flag) {
  options = optionsOf(options, { encoding: 'utf8', mode: 438, flag: flag });
  var bytes = bytesOf(data, options.encoding), own = typeof path !== 'number', fd = own ? fs.openSync(path, options.flag, options.mode) : fdOf(path);
  try { writeAll(fd, bytes); if (options.flush) check(host.fsync(fd), 'fsync'); } finally { if (own) host.close(fd); }
}
fs.writeFileSync = function writeFileSync(path, data, options) { writeWith(path, data, options, 'w'); };
fs.appendFileSync = function appendFileSync(path, data, options) { writeWith(path, data, options, 'a'); };
fs.renameSync = function renameSync(from, to) { from = pathOf(from, 'oldPath'); to = pathOf(to, 'newPath'); check(host.rename(from, to), 'rename', from, to); };
fs.chmodSync = function chmodSync(path, mode) { path = pathOf(path); if (mode === undefined) throw invalidType('mode', 'of type number', mode); check(host.chmod(path, modeOf(mode)), 'chmod', path); };
fs.lchmodSync = function lchmodSync(path, mode) { path = pathOf(path); check(host.lchmod(path, modeOf(mode)), 'lchmod', path); };
function idOf(v, name) { if (typeof v !== 'number') throw invalidType(name, 'of type number', v); return v; }
fs.chownSync = function chownSync(path, uid, gid) { path = pathOf(path); check(host.chown(path, idOf(uid, 'uid'), idOf(gid, 'gid')), 'chown', path); };
fs.lchownSync = function lchownSync(path, uid, gid) { path = pathOf(path); check(host.lchown(path, idOf(uid, 'uid'), idOf(gid, 'gid')), 'lchown', path); };
function seconds(t, name) {
  if (typeof t === 'number' && isFinite(t)) return t < 0 ? Date.now() / 1000 : t;
  if (typeof t === 'string' && isFinite(+t)) return +t;
  if (t instanceof Date) return t.getTime() / 1000;
  throw internal.coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "time" argument must be an instance of Date or an Time in seconds.' + internal.describe(t));
}
fs.utimesSync = function utimesSync(path, atime, mtime) { path = pathOf(path); check(host.utimes(path, seconds(atime, 'atime'), seconds(mtime, 'mtime')), 'utime', path); };
fs.lutimesSync = function lutimesSync(path, atime, mtime) { path = pathOf(path); check(host.lutimes(path, seconds(atime, 'atime'), seconds(mtime, 'mtime')), 'lutime', path); };
fs.truncateSync = function truncateSync(path, len) {
  if (typeof path === 'number') return fs.ftruncateSync(path, len);
  path = pathOf(path);
  if (len === undefined) len = 0; else if (typeof len !== 'number') throw invalidType('len', 'of type number', len);
  check(host.truncate(path, Math.max(0, len)), 'open', path);
};
fs.symlinkSync = function symlinkSync(target, path) { target = pathOf(target, 'target'); path = pathOf(path); check(host.symlink(target, path), 'symlink', target, path); };
fs.linkSync = function linkSync(existing, path) { existing = pathOf(existing, 'existingPath'); path = pathOf(path, 'newPath'); check(host.link(existing, path), 'link', existing, path); };
function textOr(s, options) { options = optionsOf(options, {}); return options.encoding === 'buffer' ? Buffer.from(s) : s; }
fs.readlinkSync = function readlinkSync(path, options) { path = pathOf(path); return textOr(check(host.readlink(path), 'readlink', path), options); };
fs.realpathSync = function realpathSync(path, options) {
  path = pathOf(path);
  var r = host.realpath(path);
  if (typeof r === 'number') {      // as Node: the error names the first part that is missing
    var full = pathModule.resolve(path), parts = full.split('/').filter(Boolean), at = '';
    for (var i = 0; i < parts.length; i++) { at += '/' + parts[i]; var st = host.stat(at, false); if (typeof st === 'number') throw internal.sysError(st, 'lstat', at); }
    throw internal.sysError(r, 'realpath', path);
  }
  return textOr(r, options);
};
fs.realpathSync.native = fs.realpathSync;
fs.mkdtempSync = function mkdtempSync(prefix, options) { prefix = pathOf(prefix, 'prefix'); return textOr(check(host.mkdtemp(prefix), 'mkdtemp', prefix + 'XXXXXX'), options); };
fs.mkdirSync = function mkdirSync(path, options) {
  path = pathOf(path);
  var recursive = false, mode = 511;
  if (typeof options === 'number' || typeof options === 'string') mode = modeOf(options, 511);
  else if (options) { if (options.recursive !== undefined) { if (typeof options.recursive !== 'boolean') throw invalidType('options.recursive', 'of type boolean', options.recursive); recursive = options.recursive; } mode = modeOf(options.mode, 511); }
  if (!recursive) { check(host.mkdir(path, mode), 'mkdir', path); return undefined; }
  var full = path.length > 1 ? path.replace(/\/+$/, '') : path, todo = [], at = full, st;
  while (typeof (st = host.stat(at, true)) === 'number') { todo.push(at); var up = pathModule.dirname(at); if (up === at) { st = host.stat(at, true); break; } at = up; }
  if (typeof st !== 'number' && (st[1] & 0xf000) !== 0x4000) throw internal.sysError(todo.length ? -host.enotdir : -host.eexist, 'mkdir', path);
  for (var i = todo.length - 1; i >= 0; i--) { var r = host.mkdir(todo[i], mode); if (r < 0 && !(host.errname(-r)[0] === 'EEXIST')) throw internal.sysError(r, 'mkdir', path); }
  return todo.length ? todo[todo.length - 1] : undefined;
};
fs.readdirSync = function readdirSync(path, options) {
  path = pathOf(path);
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
fs.unlinkSync = function unlinkSync(path) { path = pathOf(path); check(host.unlink(path), 'unlink', path); };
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
  path = pathOf(path);
  if (options && options.recursive) {
    var st = host.stat(path, false);
    if (typeof st === 'number') throw internal.sysError(st, 'rmdir', path);
    if ((st[1] & 0xf000) !== 0x4000) throw internal.sysError(-host.enotdir, 'rmdir', path);
    check(removeTree(path), 'rmdir', path);
  } else check(host.rmdir(path), 'rmdir', path);
};
fs.rmSync = function rmSync(path, options) {
  path = pathOf(path);
  var force = !!(options && options.force), recursive = !!(options && options.recursive), st = host.stat(path, false);
  if (typeof st === 'number') { if (force && host.errname(-st)[0] === 'ENOENT') return; throw internal.sysError(st, 'lstat', path); }
  if ((st[1] & 0xf000) === 0x4000) {
    if (!recursive) { var e = coded(Error, 'ERR_FS_EISDIR', 'Path is a directory: rm returned EISDIR (is a directory) ' + path); e.errno = host.eisdir; e.syscall = 'rm'; e.path = path; e.name = 'SystemError'; throw e; }
    check(removeTree(path), 'rm', path);
  } else check(host.unlink(path), 'rm', path);
};
fs.copyFileSync = function copyFileSync(src, dest, mode) { src = pathOf(src, 'src'); dest = pathOf(dest, 'dest'); check(host.copyfile(src, dest, !!(modeOf(mode, 0) & 1)), 'copyfile', src, dest); };
fs.cpSync = function cpSync(src, dest, options) {
  src = pathOf(src, 'src'); dest = pathOf(dest, 'dest');
  options = options || {};
  (function copy(from, to) {
    var st = host.stat(from, !!options.dereference);
    if (typeof st === 'number') throw internal.sysError(st, 'cp', from);
    if (typeof options.filter === 'function' && !options.filter(from, to)) return;
    var kind = st[1] & 0xf000;
    if (kind === 0x4000) {
      if (!options.recursive) { var e = coded(Error, 'ERR_FS_EISDIR', 'Recursive option not enabled, cannot copy a directory: cp returned EISDIR (' + from + ' is a directory (not copied)) ' + from); e.name = 'SystemError'; e.syscall = 'cp'; e.path = from; throw e; }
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
fs.opendirSync = function opendirSync(path, options) {      // as Node: its errors name no path
  path = pathOf(path);
  var st = host.stat(path, true);
  if (typeof st === 'number') throw internal.sysError(st, 'opendir');
  if ((st[1] & 0xf000) !== 0x4000) throw internal.sysError(-host.enotdir, 'opendir');
  var list = host.readdir(path);
  if (typeof list === 'number') throw internal.sysError(list, 'opendir');
  return new Dir(path, fs.readdirSync(path, { withFileTypes: true, recursive: !!(options && options.recursive) }));
};

// ---- callbacks and promises: the synchronous call, one turn of the event loop later
function later(run, cb) { internal.timers.setImmediate(function () { var r; try { r = run(); } catch (e) { cb(e); return; } cb(null, r); }); }
function soon(run) { return new Promise(function (resolve, reject) { internal.timers.setImmediate(function () { try { resolve(run()); } catch (e) { reject(e); } }); }); }
var names = ['readFile', 'writeFile', 'appendFile', 'stat', 'lstat', 'mkdir', 'readdir', 'unlink', 'rmdir', 'copyFile', 'rename', 'access', 'chmod', 'chown', 'utimes', 'truncate', 'symlink', 'readlink', 'realpath', 'link', 'lutimes',
  'lchmod', 'lchown', 'mkdtemp', 'open', 'close', 'fstat', 'fsync', 'ftruncate', 'fdatasync', 'cp', 'opendir', 'rm'];
names.forEach(function (name) {
  var sync = fs[name + 'Sync'];
  var f = function () {
    var args = Array.prototype.slice.call(arguments), cb = args.pop();
    if (typeof cb !== 'function') throw invalidType('cb', 'of type function', cb);
    later(function () { return sync.apply(fs, args); }, cb);
  };
  Object.defineProperty(f, 'name', { value: name });
  fs[name] = f;
});
fs.exists = function exists(path, cb) { if (typeof cb !== 'function') throw invalidType('cb', 'of type function', cb); var r = fs.existsSync(path); internal.timers.setImmediate(function () { cb(r); }); };
fs.read = function read(fd, buffer, offset, length, position, cb) {
  var args = Array.prototype.slice.call(arguments); cb = args.pop();
  if (typeof cb !== 'function') throw invalidType('cb', 'of type function', cb);
  if (args.length === 1) { args.push(Buffer.alloc(16384)); }
  else if (args.length === 2 && !ArrayBuffer.isView(args[1])) { var o = args[1] || {}; args = [fd, o.buffer || Buffer.alloc(16384), o.offset, o.length, o.position]; }
  internal.timers.setImmediate(function () { var n; try { n = fs.readSync.apply(fs, args); } catch (e) { cb(e); return; } cb(null, n, args[1]); });
};
fs.write = function write(fd, buffer) {
  var args = Array.prototype.slice.call(arguments), cb = args.pop();
  if (typeof cb !== 'function') throw invalidType('cb', 'of type function', cb);
  internal.timers.setImmediate(function () { var n; try { n = fs.writeSync.apply(fs, args); } catch (e) { cb(e); return; } cb(null, n, buffer); });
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
  var f = function () { var args = arguments; return soon(function () { return sync.apply(fs, args); }); };
  Object.defineProperty(f, 'name', { value: name });
  promises[name] = f;
});
promises.open = function open(path, flags, mode) { return soon(function () { return new FileHandle(fs.openSync(path, flags, mode)); }); };
promises.constants = constants;
fs.promises = promises;
['createReadStream', 'ReadStream', 'createWriteStream', 'WriteStream'].forEach(function (name) {          // jsnet_fs.js
  Object.defineProperty(fs, name, { enumerable: true, configurable: true, get: function () { return internal.require('jsnet_fs')[name]; }, set: function (v) { Object.defineProperty(fs, name, { value: v, writable: true, enumerable: true, configurable: true }); } });
});
module.exports = fs;
