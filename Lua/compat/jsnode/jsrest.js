// The internal helper modules and helper globals the original's runtime leaves visible to scripts (jsrest_boot.js registers them). XtouchPR's own code, written from what the original answered on 2026-12-26.
var global = internal.global, coded = internal.coded, nextTick = internal.process.nextTick, isIP = internal.builtin('jsnet_sock').isIP;
function named(name, f) { Object.defineProperty(f, 'name', { value: name }); return f; }

// ---- internal/net_utils
function typeName(v) { return v === null ? 'null' : Array.isArray(v) ? 'array' : typeof v; }
function setErrorCode(e, code) { e.code = code; }
function makeTypeError(code, message) { return coded(TypeError, code, message); }
function makeRangeError(code, message) { return coded(RangeError, code, message); }
function invalidArgType(name, expected, actual) { return makeTypeError('ERR_INVALID_ARG_TYPE', 'The "' + name + '" argument must be of type ' + expected + '. Received type ' + typeName(actual)); }
function missingArgs(message) { return makeTypeError('ERR_MISSING_ARGS', message === undefined ? 'The "options" or "port" argument must be specified' : String(message)); }
function badPort(port) { return makeRangeError('ERR_SOCKET_BAD_PORT', 'Port should be >= 0 and < 65536. Received ' + String(port)); }
function normalizePort(port) {
  if (typeof port === 'string') { if (!/^\d+$/.test(port)) throw badPort(port); port = Number(port); }
  if (typeof port !== 'number' || port !== port) throw invalidArgType('port', 'number', port);
  if (Math.floor(port) !== port || port < 0 || port > 65535) throw badPort(port);
  return port;
}
function normalizeFamily(family) {
  if (family === undefined || family === null) return 4;
  if (family !== 0 && family !== 4 && family !== 6) throw makeTypeError('ERR_INVALID_ARG_VALUE', 'The "family" argument must be one of: 0, 4, 6. Received ' + String(family));
  return family;
}
function validateFunction(fn, name) { if (fn !== undefined && fn !== null && typeof fn !== 'function') throw invalidArgType(name, 'function', fn); }
function copyOwn(o) { return Object.assign({}, o); }
exports.netUtils = { typeName: typeName, setErrorCode: setErrorCode, makeTypeError: makeTypeError, makeRangeError: makeRangeError, invalidArgType: invalidArgType, missingArgs: missingArgs, badPort: badPort, normalizePort: normalizePort,
  normalizeFamily: normalizeFamily, validateFunction: validateFunction, copyOwn: copyOwn };

// ---- internal/lookup
function defaultLookup(host, options, callback) {
  if (typeof callback !== 'function') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "callback" argument must be of type function. Received ' + received(callback));
  var o = options || {};
  internal.require('dns').lookup(host, { family: o.family || 0, all: !!o.all }, function (e, address, family) {
    if (e) callback(e); else if (o.all) callback(undefined, address); else callback(undefined, address, family);
  });
}
// options.lookup is asked where it is a function; an address is its own answer.
function resolveHost(host, options, callback) {
  var o = options || {}, kind = isIP(host), family = o.family || 4;
  if (kind) { nextTick(callback, null, host, kind); return; }
  (typeof o.lookup === 'function' ? o.lookup : defaultLookup)(host, { family: family }, function (e, address, got) { if (e) callback(e); else callback(null, address, got || 4); });
}
function wrapConnect(self, options, callback, onResolved) {
  var host = options.host || '127.0.0.1', port = options.port;
  if (typeof options.lookup === 'function' && !isIP(host)) resolveHost(host, options, function (e, address) { if (e) failed(self, e, callback); else onResolved(address, port, callback); });
  else onResolved(host, port, callback);
  return self;
}
function wrapSend(self, host, options, callback, onResolved) {
  if (isIP(host)) { onResolved(host); return; }
  resolveHost(host, options, function (e, address) { if (e) failed(self, e, callback); else onResolved(address); });
}
function failed(self, e, callback) { if (typeof callback === 'function') callback(e); else if (self && typeof self.emit === 'function') self.emit('error', e); }
exports.lookup = { isIP: isIP, defaultLookup: defaultLookup, resolveHost: resolveHost, wrapConnect: wrapConnect, wrapSend: wrapSend, lookupSymbol: Symbol('lookup') };

// ---- internal/http_lookup
function getHostname(target) {
  if (typeof target === 'string') { try { return new global.URL(target).hostname || null; } catch (e) { return null; } }
  return target && (target.hostname || target.host) || null;
}
function bracket(address) { return isIP(address) === 6 ? '[' + address + ']' : address; }
function replaceHostInUrl(url, address) {
  try { var u = new global.URL(String(url)), at = u.username ? u.username + (u.password ? ':' + u.password : '') + '@' : ''; return u.protocol + '//' + at + bracket(address) + (u.port ? ':' + u.port : '') + u.pathname + u.search + u.hash; } catch (e) { return url; }
}
function replaceHostInOptions(options, address) {
  var o = Object.assign({}, options);
  if (o.hostname) o.hostname = address;
  if (o.host) { var port = /:(\d+)$/.exec(String(o.host)); o.host = address + (port ? ':' + port[1] : ''); }
  return o;
}
// A request that stands in while the name is looked up: what is called on it is kept and done on the real one as soon as there is one.
function laterRequest() {
  var r = { _pendingWrites: [], _ended: false, _cancelled: false, _listeners: {} }, real = null, calls = [];
  ['on', 'once', 'emit', 'write', 'end', 'abort', 'destroy', 'setHeader', 'getHeader', 'removeHeader', 'setTimeout', 'flushHeaders'].forEach(function (name) {
    r[name] = function () {
      var args = Array.prototype.slice.call(arguments);
      if (real) { var v = real[name].apply(real, args); return v === real ? r : v; }
      if (name === 'getHeader') { for (var i = calls.length - 1; i >= 0; i--) if (calls[i][0] === 'setHeader' && String(calls[i][1][0]).toLowerCase() === String(args[0]).toLowerCase()) return calls[i][1][1]; return undefined; }
      if (name === 'end') r._ended = true;
      if (name === 'abort' || name === 'destroy') r._cancelled = true;
      calls.push([name, args]);
      return name === 'write' ? true : r;
    };
  });
  Object.defineProperty(r, '_become', { value: function (request) { real = request; calls.forEach(function (c) { if (typeof real[c[0]] === 'function') real[c[0]].apply(real, c[1]); }); calls = []; } });
  Object.defineProperty(r, '_fail', { value: function (e) {
    var told = calls.filter(function (c) { return (c[0] === 'on' || c[0] === 'once') && c[1][0] === 'error'; });
    if (!told.length) throw e;
    told.forEach(function (c) { c[1][1].call(r, e); });
  } });
  return r;
}
// wrapRequest({ request, context, setServername }) -> f(target[, options][, callback]): the request with options.lookup asked first; the name stays in the Host header and, for https, in servername.
function wrapRequest(setup) {
  var nativeRequest = setup.request, self = setup.context;
  return function (target, options, callback) {
    if (typeof options === 'function') { callback = options; options = undefined; }
    var direct = target && typeof target === 'object' && !(target instanceof global.URL), args = direct ? [target, callback] : [target, options || {}, callback], at = direct ? target : args[1], host = getHostname(target);
    if (!host || typeof at.lookup !== 'function' || isIP(host)) return nativeRequest.call.apply(nativeRequest, [self].concat(args));
    var stand = laterRequest();
    resolveHost(host, at, function (e, address) {
      if (e) { stand._fail(e); return; }
      var to = direct ? replaceHostInOptions(target, address) : Object.assign({}, at), headers = Object.assign({}, to.headers);
      delete to.lookup;
      if (!Object.keys(headers).some(function (k) { return k.toLowerCase() === 'host'; })) headers.Host = host + (direct && target.port ? ':' + target.port : '');
      to.headers = headers;
      if (setup.setServername && to.servername === undefined) to.servername = host;
      stand._become(nativeRequest.call.apply(nativeRequest, [self].concat(direct ? [to, callback] : [replaceHostInUrl(String(target), address), to, callback])));
    });
    return stand;
  };
}
exports.httpLookup = { getHostname: getHostname, replaceHostInUrl: replaceHostInUrl, replaceHostInOptions: replaceHostInOptions, wrapRequest: wrapRequest };

// ---- require('module'), require('abort-controller')
var wrapper = ['(function(exports, require, module, __filename, __dirname) { ', '\n});'];
exports.module = { builtinModules: internal.modules.require.builtinModules.slice(),
  createRequire: function createRequire(file) {
    if (file === undefined || file === null) throw new TypeError('createRequire: filename must be a string');
    if (typeof file === 'string' && file[0] !== '/' && file.slice(0, 5) !== 'file:') file = internal.require('path').resolve(internal.modules.require.getBaseDir(), file);
    if (file instanceof global.URL || (typeof file === 'string' && file.slice(0, 5) === 'file:')) file = internal.require('url').fileURLToPath(file);
    if (typeof file !== 'string' || file[0] !== '/') throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'filename' must be a file URL object, file URL string, or absolute path string. Received " + internal.require('util').inspect(file));
    return internal.modules.requireFrom(file.slice(-1) === '/' ? file.slice(0, -1) || '/' : internal.require('path').dirname(file));
  },
  isBuiltin: function isBuiltin(name) { return internal.modules.require.isBuiltin(name); }, wrap: function wrap(script) { return wrapper[0] + script + wrapper[1]; }, wrapper: wrapper };
exports.abortController = { AbortController: global.AbortController, AbortSignal: global.AbortSignal };

// ---- helpers of compiled JavaScript
function _toPrimitive(input, hint) {
  if (input === null || typeof input !== 'object' && typeof input !== 'function') return input;
  var own = input[Symbol.toPrimitive];
  if (own === undefined) return (hint === 'string' ? String : Number)(input);
  var v = own.call(input, hint || 'default');
  if (v !== null && (typeof v === 'object' || typeof v === 'function')) throw new TypeError('@@toPrimitive must return a primitive value.');
  return v;
}
function _toPropertyKey(v) { v = _toPrimitive(v, 'string'); return typeof v === 'symbol' ? v : v + ''; }
function _defineProperties(target, props) {
  for (var i = 0; i < props.length; i++) { var d = props[i]; d.enumerable = d.enumerable || false; d.configurable = true; if ('value' in d) d.writable = true; Object.defineProperty(target, _toPropertyKey(d.key), d); }
}
function _createClass(C, members, statics) {
  if (members) _defineProperties(C.prototype, members);
  if (statics) _defineProperties(C, statics);
  Object.defineProperty(C, 'prototype', { writable: false });
  return C;
}
function _arrayLikeToArray(list, n) { if (n === undefined || n === null || n > list.length) n = list.length; var out = new Array(n); for (var i = 0; i < n; i++) out[i] = list[i]; return out; }
function _unsupportedIterableToArray(o, n) {
  if (!o) return undefined;
  if (typeof o === 'string') return _arrayLikeToArray(o, n);
  var kind = Object.prototype.toString.call(o).slice(8, -1);
  if (kind === 'Object' && o.constructor) kind = o.constructor.name;
  if (kind === 'Map' || kind === 'Set') return Array.from(o);
  return kind === 'Arguments' || /^(?:Ui|I)nt(?:8|16|32)(?:Clamped)?Array$/.test(kind) ? _arrayLikeToArray(o, n) : undefined;
}
function _createForOfIteratorHelperLoose(o, allowArrayLike) {
  var it = o && o[Symbol.iterator];
  if (it) { it = it.call(o); return it.next.bind(it); }
  var list = Array.isArray(o) ? o : _unsupportedIterableToArray(o) || (allowArrayLike && o && typeof o.length === 'number' ? o : null), i = 0;
  if (!list) throw new TypeError('Invalid attempt to iterate non-iterable instance.\nIn order to be iterable, non-array objects must have a [Symbol.iterator]() method.');
  return function () { return i >= list.length ? { done: true } : { done: false, value: list[i++] }; };
}
function asyncGeneratorStep(gen, resolve, reject, next, thrower, key, arg) {
  var r, v;
  try { r = gen[key](arg); v = r.value; } catch (e) { reject(e); return; }
  if (r.done) resolve(v); else Promise.resolve(v).then(next, thrower);
}
function _asyncToGenerator(fn) {
  return function () {
    var self = this, args = arguments;
    return new Promise(function (resolve, reject) {
      var gen = fn.apply(self, args);
      function next(v) { asyncGeneratorStep(gen, resolve, reject, next, thrower, 'next', v); }
      function thrower(e) { asyncGeneratorStep(gen, resolve, reject, next, thrower, 'throw', e); }
      next(undefined);
    });
  };
}
var _extends = (function () { return function () { return Object.assign.apply(Object, [arguments[0]].concat(Array.prototype.slice.call(arguments, 1))); }; })();
exports._extends = named('_extends', _extends); exports._createClass = _createClass; exports._defineProperties = _defineProperties; exports._toPrimitive = _toPrimitive; exports._toPropertyKey = _toPropertyKey;
exports._arrayLikeToArray = _arrayLikeToArray; exports._unsupportedIterableToArray = _unsupportedIterableToArray; exports._createForOfIteratorHelperLoose = _createForOfIteratorHelperLoose; exports._asyncToGenerator = _asyncToGenerator;
exports.asyncGeneratorStep = asyncGeneratorStep; exports._readOnlyError = function _readOnlyError(name) { throw new TypeError('"' + name + '" is read-only'); };

// ---- small globals
exports.__typedArrayToBase64 = named('', function (v) { return ArrayBuffer.isView(v) ? global.Buffer.from(v.buffer, v.byteOffset, v.byteLength).toString('base64') : null; });
exports.__base64ToUint8Array = named('', function (s) { if (typeof s === 'string') s = s.replace(/[^A-Za-z0-9+/=]/g, ''); return typeof s === 'string' && s.length % 4 === 0 && /^[A-Za-z0-9+/]*={0,2}$/.test(s) ? new Uint8Array(global.Buffer.from(s, 'base64')) : null; });
exports.__jsc_eval_with_source = named('', function () { return arguments.length ? (0, eval)(String(arguments[0]) + (arguments.length > 1 ? '\n//# sourceURL=' + String(arguments[1]).replace(/\s/g, '_') : '')) : undefined; });
Object.defineProperty(exports.__jsc_eval_with_source, 'length', { value: 0 });
function received(v) {
  if (v === undefined || v === null) return String(v);
  if (typeof v === 'function') return 'function ' + v.name;
  if (typeof v === 'object') return 'an instance of ' + (v.constructor && v.constructor.name || 'Object');
  return 'type ' + typeof v + ' (' + (typeof v === 'string' ? "'" + v + "'" : typeof v === 'bigint' ? v + 'n' : String(v)) + ')';
}
exports.__node_internal = { __inited: true, defineErrorCode: function defineErrorCode(e, code) { if (e === undefined || e === null) return e; Object.defineProperty(e, 'code', { value: code, writable: true, enumerable: false, configurable: true }); return e; }, received: received,
  errInvalidArgType: function errInvalidArgType(name, expected, actual) { return this.defineErrorCode(new TypeError('The "' + name + '" argument must be of type ' + expected + '. Received ' + received(actual)), 'ERR_INVALID_ARG_TYPE'); },
  errMissingArgs: function errMissingArgs(name) { return this.defineErrorCode(new TypeError('The "' + name + '" argument must be specified'), 'ERR_MISSING_ARGS'); },
  errOutOfRange: function errOutOfRange(name, range, actual) { return this.defineErrorCode(new RangeError('The value of "' + name + '" is out of range. It must be ' + range + '. Received ' + (typeof actual === 'string' ? "'" + actual + "'" : String(actual))), 'ERR_OUT_OF_RANGE'); },
  isThenable: function isThenable(v) { return !!v && typeof v.then === 'function'; } };

// ---- CompressionStream, DecompressionStream: the zlib streams as a pair of web streams
function pair(create, word) {
  return function (self, format) {
    var make = { gzip: create[0], deflate: create[1], 'deflate-raw': create[2] }[format === undefined ? '' : String(format)];
    if (!make) throw new TypeError('Unsupported ' + word + ' format: ' + (format === undefined ? '' : String(format)));
    var stream = internal.require('stream'), node = internal.require('zlib')[make]();
    self.readable = stream.Readable.toWeb(node); self.writable = stream.Writable.toWeb(node);
  };
}
var packing = pair(['createGzip', 'createDeflate', 'createDeflateRaw'], 'compression'), unpacking = pair(['createGunzip', 'createInflate', 'createInflateRaw'], 'decompression');
exports.CompressionStream = function CompressionStream(format) { if (!(this instanceof CompressionStream)) throw new TypeError("Class constructor CompressionStream cannot be invoked without 'new'"); packing(this, format); };
exports.DecompressionStream = function DecompressionStream(format) { if (!(this instanceof DecompressionStream)) throw new TypeError("Class constructor DecompressionStream cannot be invoked without 'new'"); unpacking(this, format); };
