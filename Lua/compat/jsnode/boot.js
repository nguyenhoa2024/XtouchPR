// The Node-like runtime of a jscore context (XtouchPR's own code). Evaluated once per context by Lua/compat/ffi_jscore.c, called with the native functions of ffi_jsnode.c and wake(ms);
// answers step(first), the event loop's "run one task". The modules (path, util, events, fs, ...) are the other files of this folder: loaded at their first use.
(function (host, wake) {
  'use strict';
  var global = globalThis;
  function define(name, value) { Object.defineProperty(global, name, { value: value, writable: true, enumerable: true, configurable: true }); }
  function lazy(name, get) {
    Object.defineProperty(global, name, { enumerable: true, configurable: true,
      get: function () { var v = get(); define(name, v); return v; }, set: function (v) { define(name, v); } });
  }

  // ---- errors as Node makes them
  function describe(v) {
    if (v == null) return ' Received ' + v;
    if (typeof v === 'function') return ' Received function ' + v.name;
    if (typeof v === 'object') return v.constructor && v.constructor.name ? ' Received an instance of ' + v.constructor.name : ' Received ' + String(v);
    var s = typeof v === 'string' ? "'" + (v.length > 25 ? v.slice(0, 25) + '...' : v) + "'" : typeof v === 'symbol' ? '' : String(v);      // a symbol's text and the n of a bigint are not shown by XXTouch either
    return ' Received type ' + typeof v + ' (' + s + ')';
  }
  function coded(Base, code, message) { var e = new Base(message); e.code = code; return e; }
  function invalidType(name, expected, actual) {
    var kind = / /.test(name) ? 'The ' + name : 'The "' + name + '" ' + (name.indexOf('.') >= 0 ? 'property' : 'argument');
    return coded(TypeError, 'ERR_INVALID_ARG_TYPE', kind + ' must be ' + expected + '.' + describe(actual));
  }
  function outOfRange(name, range, actual) { return coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "' + name + '" is out of range. It must be ' + range + '. Received ' + (typeof actual === 'string' ? "'" + actual + "'" : String(actual))); }
  // A failed system call: -errno from the host, with the system's own text (as XXTouch).
  function sysError(errno, syscall, path, dest) {
    var info = host.errname(-errno), text = info[0] + ': ' + info[1] + ', ' + syscall;
    if (path !== undefined) text += " '" + path + "'";
    var e = new Error(text);
    e.code = info[0]; e.syscall = syscall; e.errno = errno;
    if (path !== undefined) e.path = path;
    if (dest !== undefined) e.dest = dest;
    return e;
  }
  var internal = { host: host, global: global, coded: coded, invalidType: invalidType, outOfRange: outOfRange, sysError: sysError, describe: describe };

  // ---- the event loop. Seen on the original: when eval returns, the order is promise reactions, nextTick, queueMicrotask, setImmediate, timers of 0 ms.
  var seq = 0, timers = [], immediates = [], turn = [], ticks = [], micro = [], byId = new Map(), turnTime = 0, turnId = 0;
  function report(e) {
    try { host.log('Uncaught ' + (e && e.stack && e.name ? e.name + ': ' + e.message + '\n' + e.stack : String(e))); } catch (x) { host.log('Uncaught error'); }
  }
  internal.report = report;
  function drain() {
    while (ticks.length || micro.length) {
      var list = ticks.length ? ticks : micro, job = list.shift();
      try { Reflect.apply(job.fn, undefined, job.args); } catch (e) { report(e); }
    }
  }
  function insert(t) {
    var lo = 0, hi = timers.length;
    while (lo < hi) { var mid = (lo + hi) >> 1; if (timers[mid].due <= t.due) lo = mid + 1; else hi = mid; }
    timers.splice(lo, 0, t);
  }
  function remove(t) { var i = timers.indexOf(t); if (i >= 0) timers.splice(i, 1); }
  function callback(fn) { if (typeof fn !== 'function') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "callback" argument must be of type function. Received type ' + (fn === null ? 'null' : fn === undefined ? 'unknown' : typeof fn)); }
  function delayOf(ms) { ms = +ms; return ms >= 1 && ms <= 2147483647 ? ms : 0; }      // seen: 0 ms runs at once, Node's "at least 1 ms" is not applied
  function Timeout(fn, args, ms, repeat) {
    this._id = ++seq; this._fn = fn; this._args = args; this._ms = ms; this._repeat = repeat; this._live = true; this._turn = 0;
    this.due = host.now() + ms;
    byId.set(this._id, this); insert(this); wake(ms);
  }
  function Immediate(fn, args) { this._id = ++seq; this._fn = fn; this._args = args; this._live = true; byId.set(this._id, this); immediates.push(this); wake(0); }
  // What a script gets: the original's plain object with these members in this order (asked 2026-12-26). It counts as its number.
  function handle(t) {
    function valueOf() { return this._id; }
    t.handle = { _id: t._id, refresh: function () { if (t._live && t._ms !== undefined) { remove(t); t.due = host.now() + t._ms; insert(t); wake(t._ms); } return this; }, _hasRef: true, ref: function () { this._hasRef = true; return this; },
      unref: function () { this._hasRef = false; return this; }, hasRef: function () { return this._hasRef; }, valueOf: valueOf, toString: function () { return String(this._id); } };
    [ 'refresh', 'ref', 'unref', 'hasRef', 'toString' ].forEach(function (k) { Object.defineProperty(t.handle[k], 'name', { value: '' }); });
    return Object.defineProperty(t.handle, Symbol.toPrimitive, { value: valueOf });
  }
  function rest(a, from) { var out = []; for (var i = from; i < a.length; i++) out.push(a[i]); return out; }
  var setTimeout = (function () { return function () { var fn = arguments[0]; callback(fn); return handle(new Timeout(fn, rest(arguments, 2), delayOf(arguments[1]), false)); }; })();          // the original's has length 0 and no name
  function setInterval(fn, ms) { callback(fn); return handle(new Timeout(fn, rest(arguments, 2), delayOf(ms), true)); }
  function setImmediate(fn) { callback(fn); return handle(new Immediate(fn, rest(arguments, 1))); }
  function find(t) { return typeof t === 'symbol' ? undefined : byId.get(t !== null && typeof t === 'object' ? t._id : +t); }
  function clearTimeout(t) {
    t = find(t);
    if (!(t instanceof Timeout) || !t._live) return;
    t._live = false; byId.delete(t._id); remove(t);
  }
  function clearImmediate(t) {
    t = find(t);
    if (!(t instanceof Immediate) || !t._live) return;
    t._live = false; byId.delete(t._id);
    var i = immediates.indexOf(t); if (i >= 0) immediates.splice(i, 1);
    i = turn.indexOf(t); if (i >= 0) turn.splice(i, 1);
  }
  function nextTick(fn) { callback(fn); if (!ticks.length && !micro.length) wake(0); ticks.push({ fn: fn, args: rest(arguments, 1) }); }
  function queueMicrotask(fn) { callback(fn); if (!ticks.length && !micro.length) wake(0); micro.push({ fn: fn, args: [] }); }
  var io = internal.io = { queue: [], poll: null, rounds: 0 };          // jsnet_sock.js: poll() asks the system which sockets are ready and queues their callbacks
  function step(first) {
    if (first) { turn = turn.concat(immediates); immediates = []; turnTime = host.now(); turnId++; io.rounds = 0; if (io.poll) io.poll(); }
    if (ticks.length || micro.length) { drain(); return -2; }
    var t;
    if (io.queue.length) {
      t = io.queue.shift();
      try { t(); } catch (e) { report(e); }
      drain();
      return -2;
    }
    if (turn.length) {
      t = turn.shift(); t._live = false; byId.delete(t._id);
      try { Reflect.apply(t._fn, undefined, t._args); } catch (e) { report(e); }
      drain();
      return -2;
    }
    t = timers[0];
    if (t && t.due <= turnTime && t._turn !== turnId) {
      timers.shift(); t._turn = turnId;
      if (t._repeat) { t.due = host.now() + t._ms; insert(t); } else { t._live = false; byId.delete(t._id); }
      try { Reflect.apply(t._fn, t.handle, t._args); } catch (e) { report(e); }
      drain();
      return -2;
    }
    if (immediates.length) return 0;
    if (io.poll && io.rounds++ < 32 && io.poll()) return -2;          // data keeps coming: go on in this turn, within bounds
    return timers.length ? Math.max(timers[0]._turn === turnId ? 0.05 : 0, timers[0].due - host.now()) : -1;      // one that ran in this turn waits for the next
  }
  [setInterval, setImmediate, clearTimeout, clearImmediate, queueMicrotask, nextTick].forEach(function (f) { Object.defineProperty(f, 'length', { value: 0 }); Object.defineProperty(f, 'name', { value: '' }); });      // as the original's
  define('setTimeout', setTimeout); define('clearTimeout', clearTimeout); define('setInterval', setInterval); define('clearInterval', clearTimeout);
  define('setImmediate', setImmediate); define('clearImmediate', clearImmediate); define('queueMicrotask', queueMicrotask); define('nextTick', nextTick);
  internal.timers = { setTimeout: setTimeout, clearTimeout: clearTimeout, setInterval: setInterval, clearInterval: clearTimeout, setImmediate: setImmediate, clearImmediate: clearImmediate };

  // ---- modules: require(name) of the built-in ones (also "node:name"), then files
  var builtinNames = ['assert', 'assert/strict', 'buffer', 'console', 'events', 'fs', 'fs/promises', 'os', 'path', 'path/posix', 'process', 'punycode', 'querystring', 'string_decoder', 'timers',
    'timers/promises', 'url', 'util', 'util/types'];
  var loaded = Object.create(null), fileCache = Object.create(null), dirs = [], baseDir = null, mainModule;
  var sourceOf = { 'assert/strict': 'assert', 'fs/promises': 'fs', 'path/posix': 'path', 'timers/promises': 'timers', 'util/types': 'util' };
  var pick = { 'assert/strict': function (m) { return m.strict; }, 'fs/promises': function (m) { return m.promises; }, 'timers/promises': function (m) { return m.promises; }, 'util/types': function (m) { return m.types; } };
  function builtin(name) {
    if (name in loaded) return loaded[name];
    if (name === 'process') return loaded[name] = process;
    if (name === 'console') return loaded[name] = global.console;
    if (sourceOf[name]) { var whole = builtin(sourceOf[name]); return loaded[name] = pick[name] ? pick[name](whole) : whole; }
    var source = host.source(name);
    if (source === undefined) throw new Error("Cannot find module '" + name + "'");
    var body = (0, eval)('(function (exports, require, module, internal) {' + source + '\n})\n//# sourceURL=node:' + name);
    var module = { exports: {}, id: name, filename: 'node:' + name, loaded: false };
    loaded[name] = module.exports;
    try { body.call(module.exports, module.exports, internal.require, module, internal); } catch (e) { delete loaded[name]; throw e; }
    module.loaded = true;
    return loaded[name] = module.exports;
  }
  var aliases = Object.create(null);                                      // other names of built-in modules ("xxt:image"): filled by more.js
  function builtinName(name) { if (name.slice(0, 5) === 'node:') { name = name.slice(5); if (name === 'ffi' || name[0] === '@') return null; } else if (aliases[name]) name = aliases[name]; return builtinNames.indexOf(name) >= 0 ? name : null; }
  function isFile(p) { var st = host.stat(p, true); return typeof st !== 'number' && (st[1] & 0xf000) === 0x8000; }
  function isDir(p) { var st = host.stat(p, true); return typeof st !== 'number' && (st[1] & 0xf000) === 0x4000; }
  function resolveFile(name) {
    var path = builtin('path'), from = dirs.length ? dirs[dirs.length - 1] : baseDir !== null ? baseDir : host.cwd();
    if (isPath(name)) return resolveAt(path.resolve(from, name));
    for (var dir = path.resolve(from); ; dir = path.dirname(dir)) {          // a bare name: node_modules of this folder and of each one above, as Node does
      if (path.basename(dir) !== 'node_modules') { var found = resolveAt(path.join(dir, 'node_modules', name)); if (found) return found; }
      if (dir === '/') return null;
    }
  }
  function resolveAt(full) {
    var path = builtin('path');
    var tries = [full, full + '.js', full + '.json', full + '.cjs'];
    for (var i = 0; i < tries.length; i++) if (isFile(tries[i])) return tries[i];
    if (isDir(full)) {
      var pkg = full + '/package.json';
      if (isFile(pkg)) { try { var main = JSON.parse(readText(pkg)).main; if (typeof main === 'string') { var m = path.resolve(full, main); tries = [m, m + '.js', m + '.json', m + '/index.js']; for (i = 0; i < tries.length; i++) if (isFile(tries[i])) return tries[i]; } } catch (e) { /* as if there were none */ } }
      if (isFile(full + '/index.js')) return full + '/index.js';
      if (isFile(full + '/index.json')) return full + '/index.json';
    }
    return null;
  }
  function readText(file) { return builtin('fs').readFileSync(file, 'utf8'); }
  function loadFile(file) {
    if (file in fileCache) return fileCache[file];
    var path = builtin('path'), module = { exports: {}, id: file, filename: file, loaded: false, children: [], paths: [], path: path.dirname(file) }, text = readText(file);
    // Its own require: names relative to this file also when it is called later, from a callback.
    var own = function (name) { dirs.push(module.path); try { return require(name); } finally { dirs.pop(); } };
    own.resolve = function (name) { dirs.push(module.path); try { return require.resolve(name); } finally { dirs.pop(); } };
    own.resolve.paths = require.resolve.paths; own.cache = fileCache; own.main = mainModule || module;
    module.require = own;
    fileCache[file] = module;
    if (!mainModule) mainModule = module;
    dirs.push(module.path);
    try {
      if (/\.json$/.test(file)) module.exports = JSON.parse(text.charCodeAt(0) === 0xfeff ? text.slice(1) : text);
      else {
        if (text.slice(0, 2) === '#!') text = '//' + text;
        var body = (0, eval)('(function (exports, require, module, __filename, __dirname) {' + text + '\n})\n//# sourceURL=' + file);
        body.call(module.exports, module.exports, own, module, file, module.path);
      }
    } catch (e) { delete fileCache[file]; throw e; } finally { dirs.pop(); }
    module.loaded = true;
    return module;
  }
  function isPath(name) { return /^(\.\.?(\/|$)|\/)/.test(name); }
  function missing(name) { return new Error("Cannot find module '" + name + "'"); }      // the original's has no `code`
  // Called by require (ffi_jscore.c) for a name that was not preloaded: an object with exports, or nothing.
  function lookup(name) {
    if (name in givenModules) return { exports: givenModules[name] };
    if (modules.table && Object.prototype.hasOwnProperty.call(modules.table, name) && (modules.given[name] || !builtinName(name))) return { exports: modules.table[name] };      // put into _modules by a script
    var b = builtinName(name);
    if (b) return { exports: builtin(b) };
    var file = resolveFile(name);
    if (!file) { if (isPath(name)) throw missing(name); return undefined; }          // a bare name that is nowhere: the answer of require for an unknown module
    return loadFile(file);
  }
  var require = global.__moc_define(null, lookup);
  internal.require = function (name) { return builtin(builtinName(name) || name); };
  internal.builtin = builtin;
  require.resolve = function (name) {
    if (typeof name !== 'string') throw new TypeError('require.resolve: module ID must be a string');
    var b = builtinName(name);
    if (b) return name;
    var file = resolveFile(name);
    if (!file) throw missing(name);
    return file;
  };
  require.resolve.paths = function (name) {                               // where a file would be looked for: the base folder; nothing for a module that is built in
    if (typeof name !== 'string') throw new TypeError('require.resolve.paths: module ID must be a string');
    return builtinName(name) ? null : [require.getBaseDir()];
  };
  require.cache = fileCache;
  require.builtinModules = builtinNames.slice();
  // Modules a script gives itself: register(name, module) makes require(name) answer that value, preload(name, source) runs the source as a module now.
  var givenModules = Object.create(null);
  require.register = function register(name, module) { givenModules[String(name)] = module; };
  require.preload = function preload(name, source) {
    if (typeof source !== 'string') throw new TypeError('require.preload: code must be a string');
    var module = { exports: {}, id: String(name), filename: String(name), loaded: false, children: [], paths: [] };
    (0, eval)('(function (exports, require, module, __filename, __dirname) {' + source + '\n})\n//# sourceURL=' + name).call(module.exports, module.exports, require, module, String(name), baseDir !== null ? baseDir : host.cwd());
    module.loaded = true; givenModules[String(name)] = module.exports; require._preload[String(name)] = module;
    return true;
  };
  require._preload = {};                                                  // what preload() made; to put something here by hand has no effect, as there
  require._load = function _load(name, parent) { return require(name); };
  require._isPreloaded = function _isPreloaded(name) { return String(name) in require._preload; };
  require.isBuiltin = function (name) { return name !== 'form-data' && builtinName(String(name)) !== null; };      // form-data is there, but not named as built in
  require.setBaseDir = function (dir) { baseDir = dir == null ? null : String(dir); };
  require.getBaseDir = function () { return baseDir !== null ? baseDir : host.cwd(); };
  // require of a file in the folder dir (module.createRequire)
  function requireFrom(dir) {
    function inside(run) { return function (name) { dirs.push(dir); try { return run(name); } finally { dirs.pop(); } }; }
    var own = inside(function (name) { return require(name); });
    own.resolve = inside(function (name) { return require.resolve(name); }); own.resolve.paths = require.resolve.paths; own.cache = fileCache; own.main = mainModule;
    ['builtinModules', 'isBuiltin', 'register', 'setBaseDir', 'getBaseDir'].forEach(function (k) { own[k] = require[k]; });
    return own;
  }
  var modules = internal.modules = { names: builtinNames, sourceOf: sourceOf, pick: pick, aliases: aliases, require: require, lazy: lazy, define: define, requireFrom: requireFrom, table: null, given: Object.create(null), dirs: dirs, setMain: function (m) { mainModule = m; }, givenModules: givenModules };
  Object.defineProperty(require, 'main', { get: function () { return mainModule; }, enumerable: true, configurable: true });
  define('dofile', function dofile(file, unused) {
    if (typeof file !== 'string') throw new TypeError('dofile: module ID must be a string');
    var path = builtin('path'), full = path.resolve(require.getBaseDir(), String(file));
    if (!isFile(full)) throw new Error("dofile: Cannot find module '" + file + "'");
    delete fileCache[full];
    loadFile(full);      // gives nothing back: a script reads what the file left in the globals (asked 2026-12-28)
  });

  // ---- process
  var started = host.now(), env = null;
  var process = {
    get env() { if (!env) { env = {}; var list = host.env(); for (var i = 0; i < list.length; i += 2) env[list[i]] = list[i + 1]; } return env; },
    set env(v) { env = v; },
    platform: host.platform, arch: host.arch, version: 'v18.0.0-xxtouch', versions: { node: '18.0.0' }, pid: host.pid(),
    cwd: function cwd() { var r = host.cwd(); if (typeof r === 'number') throw sysError(r, 'uv_cwd'); return r; },
    chdir: function chdir(dir) {
      if (typeof dir !== 'string') throw new Error('process.chdir: invalid path');
      if (host.chdir(dir) < 0) throw new Error('process.chdir failed');
    },
    uptime: function uptime() { return (host.now() - started) / 1000; },
    hrtime: function hrtime(prev) {
      var ns = host.now() * 1e6, s = Math.floor(ns / 1e9), n = Math.floor(ns - s * 1e9);
      if (!Array.isArray(prev)) return [s, n];
      s -= prev[0]; n -= prev[1];
      if (n < 0) { s--; n += 1e9; }
      return [s, n];
    },
    nextTick: nextTick,
    // XtouchPR: the script is Lua's, a context cannot end it. Not seen on the original (the call was never tried there).
    exit: function exit() { if (arguments[0] !== undefined) process.exitCode = arguments[0]; throw coded(Error, 'ERR_UNSUPPORTED', 'process.exit() is not supported in a jscore context'); },
    exitCode: 0
  };
  process.hrtime.bigint = function () { return BigInt(Math.floor(host.now() * 1e6)); };
  define('process', process);
  internal.process = process;

  // ---- console: the object JavaScriptCore gives, its printing methods replaced so that the text reaches the script log
  var console = typeof global.console === 'object' && global.console ? global.console : {}, counts = Object.create(null), times = Object.create(null), indent = '';
  if (console !== global.console) define('console', console);
  function format(args) { var util = builtin('util'); return util.format.apply(util, args); }
  function print(args) { var s = format(args); host.log(indent ? indent + s.replace(/\n/g, '\n' + indent) : s); }
  function method(name, fn) { Object.defineProperty(fn, 'name', { value: '' }); Object.defineProperty(console, name, { value: fn, writable: true, enumerable: true, configurable: true }); }
  ['log', 'info', 'debug', 'warn', 'error', 'dirxml'].forEach(function (name) { var f = function () { print(arguments); }; Object.defineProperty(f, 'name', { value: name }); method(name, f); });
  method('trace', function trace() { var e = new Error(format(arguments)); e.name = 'Trace'; print([e.name + (e.message ? ': ' + e.message : '') + '\n' + String(e.stack || '').split('\n').slice(1).join('\n')]); });
  method('dir', function dir(v, options) { print([builtin('util').inspect(v, Object.assign({ customInspect: false }, options))]); });
  method('assert', function assert(ok) { if (!ok) { var a = rest(arguments, 1); if (typeof a[0] === 'string') a[0] = 'Assertion failed: ' + a[0]; else a.unshift('Assertion failed'); print(a); } });
  method('count', function count(label) { label = label === undefined ? 'default' : String(label); counts[label] = (counts[label] || 0) + 1; print([label + ': ' + counts[label]]); });
  method('countReset', function countReset(label) { delete counts[label === undefined ? 'default' : String(label)]; });
  method('time', function time(label) { times[label === undefined ? 'default' : String(label)] = host.now(); });
  function elapsed(label, more) {
    label = label === undefined ? 'default' : String(label);
    if (!(label in times)) { print(["Warning: No such label '" + label + "' for console.time" + (more ? 'Log()' : 'End()')]); return false; }
    var ms = host.now() - times[label];
    print([label + ': ' + (ms >= 1000 ? (ms / 1000).toFixed(3) + 's' : ms.toFixed(3) + 'ms')].concat(more || []));
    return label;
  }
  method('timeLog', function timeLog(label) { elapsed(label, rest(arguments, 1)); });
  method('timeEnd', function timeEnd(label) { var l = elapsed(label); if (l !== false) delete times[l]; });
  method('group', function group() { if (arguments.length) print(arguments); indent += '  '; });
  method('groupCollapsed', console.group);
  method('groupEnd', function groupEnd() { indent = indent.slice(2); });
  method('table', function table(data) {
    if (data === null || typeof data !== 'object') return print(arguments);
    var util = builtin('util'), rows = [], cols = [], values = false, keys = Object.keys(data);
    function cell(v) { return util.inspect(v, { depth: 0, breakLength: Infinity }); }
    keys.forEach(function (k) {
      var v = data[k], row = { key: k, cells: {} };
      if (v !== null && typeof v === 'object') Object.keys(v).forEach(function (c) { if (cols.indexOf(c) < 0) cols.push(c); row.cells[c] = cell(v[c]); });
      else { values = true; row.value = cell(v); }
      rows.push(row);
    });
    var head = ['(index)'].concat(cols, values ? ['Values'] : []), lines = rows.map(function (r) { return [r.key].concat(cols.map(function (c) { return c in r.cells ? r.cells[c] : ''; }), values ? [r.value === undefined ? '' : r.value] : []); });
    var width = head.map(function (h, i) { return Math.max.apply(null, [h.length].concat(lines.map(function (l) { return l[i].length; }))) + 2; });
    function center(s, w) { var left = Math.floor((w - s.length) / 2); return ' '.repeat(left) + s + ' '.repeat(w - s.length - left); }
    function line(a, b, c) { return a + width.map(function (w) { return '─'.repeat(w); }).join(b) + c; }
    var out = [line('┌', '┬', '┐'), '│' + head.map(function (h, i) { return center(h, width[i]); }).join('│') + '│', line('├', '┼', '┤')];
    lines.forEach(function (l) { out.push('│' + l.map(function (s, i) { return center(s, width[i]); }).join('│') + '│'); });
    out.push(line('└', '┴', '┘'));
    host.log(out.join('\n'));
  });
  method('clear', function clear() {});
  define('NSLog', function NSLog() { print(arguments); });

  // ---- other globals
  define('self', global);
  var sleep = function (ms) { ms = +ms; if (ms > 0) host.sleep(ms); };
  // One function under two names: a promise, nothing stops (asked 2026-12-26). Only mSleepSync waits.
  var msleep = function msleep(ms) { return new Promise(function (resolve) { internal.timers.setTimeout(function () { resolve(); }, ms); }); };
  define('msleep', msleep); define('mSleep', msleep); define('mSleepSync', (function () { return function () { sleep(arguments[0]); }; })());
  var b64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  define('btoa', function btoa(data) {
    if (data === undefined) return '';
    var s = data === null ? '' : String(data), out = '', i;
    for (i = 0; i < s.length; i++) if (s.charCodeAt(i) > 255) throw new Error('The string to be encoded contains characters outside of the Latin1 range.');
    for (i = 0; i < s.length; i += 3) {
      var a = s.charCodeAt(i), b = s.charCodeAt(i + 1), c = s.charCodeAt(i + 2), n = (a << 16) | ((b || 0) << 8) | (c || 0);
      out += b64[n >> 18] + b64[(n >> 12) & 63] + (i + 1 < s.length ? b64[(n >> 6) & 63] : '=') + (i + 2 < s.length ? b64[n & 63] : '=');
    }
    return out;
  });
  define('atob', function atob(data) {
    if (data === undefined) return '';
    var s = String(data).replace(/[^A-Za-z0-9+/=]/g, ''), out = '', bits = 0, n = 0;      // other characters are skipped, the padding is needed (XXTouch 1.3.8, asked 2026-12-26)
    if (s.length % 4) throw new Error('The string to be decoded is not correctly encoded.');
    s = s.replace(/=+$/, '');
    for (var i = 0; i < s.length; i++) { n = (n << 6) | b64.indexOf(s[i]); bits += 6; if (bits >= 8) { bits -= 8; out += String.fromCharCode((n >> bits) & 255); } }
    return out;
  });
  function fromModule(module, name) { return function () { return builtin(module)[name]; }; }
  lazy('Buffer', fromModule('buffer', 'Buffer'));
  lazy('TextEncoder', fromModule('util', 'TextEncoder')); lazy('TextDecoder', fromModule('util', 'TextDecoder'));
  lazy('URL', fromModule('url', 'URL')); lazy('URLSearchParams', fromModule('url', 'URLSearchParams'));
  lazy('EventEmitter', fromModule('events', 'EventEmitter'));
  lazy('DOMException', fromModule('events', 'DOMException')); lazy('AbortController', fromModule('events', 'AbortController')); lazy('AbortSignal', fromModule('events', 'AbortSignal'));
  lazy('AbortError', fromModule('events', 'AbortError'));
  lazy('timersPromises', fromModule('timers', 'promises'));
  ['events', 'util', 'assert', 'timers', 'url', 'querystring', 'string_decoder', 'punycode', 'os', 'fs', 'path'].forEach(function (name) { lazy(name, function () { return builtin(name); }); });
  internal.boot = { names: builtinNames, sourceOf: sourceOf, pick: pick, lazy: lazy, define: define, report: report, drain: drain, wake: wake };
  builtin('jsnet_boot');          // streams, sockets, http and the web classes: names and lazy globals only
  // Called by JavaScriptCore (where the library has the hook) for a rejected promise that nobody handled when its turn ended.
  step.unhandled = function (promise, reason) {
    try { host.log('Uncaught (in promise) ' + (reason instanceof Error ? reason.name + ': ' + reason.message + (reason.stack ? '\n' + reason.stack : '') : builtin('util').inspect(reason))); } catch (e) { host.log('Uncaught (in promise)'); }
  };
  builtin('more');                                                        // more.js: crypto, zlib, child_process, the xxt modules and their globals
  return step;
})
