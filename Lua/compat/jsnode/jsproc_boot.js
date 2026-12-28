// Run once by jsrest_boot.js: the names of task jsproc. ffi (bun_ffi), CDefParser, BunboxStructLite, _regenerator, __jsc_create_proxy_object, the __jsc_native_* that are modules under another name,
// require._setMain and the entry folders. Shapes and answers: the original's (asked 2026-12-27, docs/ORIGINAL-20261225.md, "jscore"). Nothing is loaded before its first use.
// Not here on purpose: __jsc_native_ touch, key, crypto, zlib (only its constants), webcrypto, child_process, log, buffer_ctor, set_unhandled_rejection_callback and __xxt_ffi_shared: they are the inner half of the
// original's own modules, with functions of their own that no documentation describes; the public modules do the same work.
var m = internal.modules;
function reach(name) { return function () { return internal.builtin(name); }; }
m.names.push('ffi', '@bunbox/struct-lite'); m.sourceOf.ffi = 'bunffi'; m.sourceOf['@bunbox/struct-lite'] = 'ffistruct'; m.pick['@bunbox/struct-lite'] = function (whole) { return whole.lite(); }; m.aliases['bun:ffi'] = 'ffi';
m.lazy('bun_ffi', reach('ffi')); m.lazy('BunboxStructLite', reach('@bunbox/struct-lite')); m.lazy('CDefParser', reach('cdefparser'));
['_regenerator', '_regeneratorDefine2', '__jsc_create_proxy_object'].forEach(function (name) { m.lazy(name, function () { return internal.builtin('jsproc')[name]; }); });
['path', 'fs', 'net', 'http', 'dns', 'punycode', 'tls', 'dgram'].forEach(function (name) { m.lazy('__jsc_native_' + name, reach(name)); });
m.lazy('__jsc_native_os', function () { var o = internal.builtin('os'), r = {}; ['availableParallelism', 'cpus', 'freemem', 'hostname', 'loadavg', 'machine', 'networkInterfaces', 'release', 'totalmem', 'uptime', 'userInfo', 'version'].forEach(function (k) { r[k] = o[k]; }); return r; });
m.lazy('__jsc_native_http_server', function () { var h = internal.builtin('http'); return { IncomingMessage: h.IncomingMessage, Server: h.Server, ServerResponse: h.ServerResponse, createServer: h.createServer }; });
m.lazy('__jsc_native_zlib', function () { return { constants: internal.builtin('zlib').constants }; });
['sys', 'plist', 'app', 'device', 'pasteboard'].forEach(function (name) { m.lazy('__jsc_native_' + name, reach('xxt:' + name)); });
m.lazy('__jsc_native_screen', function () { var s = internal.builtin('xxt:screen'); return { captureCanvasSync: s.captureCanvasSync, captureCanvas: s.captureCanvas, size: s.size }; });
m.lazy('__jsc_native_bun_ffi', function () { var f = internal.builtin('ffi'), o = {}; ['FFIType', 'FFI_Int64', 'suffix', 'platform', 'dlopen', 'ptr', 'ptr64', 'dlsym', 'toArrayBuffer', 'toArrayBufferCopy', 'toBuffer', 'CString', 'read', 'write', 'JSCallback', 'CFunction',
  'linkSymbols', 'malloc', 'free', 'allocArrayBuffer', 'freeArrayBuffer', 'memset', 'memcpy', 'errno'].forEach(function (k) { o[k] = f[k]; }); return o; });
m.define('__jsc_has_native_unhandled_rejection', true);
var require = m.require, internals = {
  _setMain: function (id, module) {                                      // (id, module): module is require.main from now on; (id): a module of that name
    if (id === undefined || id === null) return false;
    m.setMain(module !== undefined && module !== null ? module : { __isModuleRecord: true, id: id, filename: id, exports: {}, loaded: true, parent: null, children: [] });
    return true;
  },
  _pushEntryDir: function (dir) { if (typeof dir !== 'string') { m.dirs.push(undefined); return false; } m.dirs.push(dir); return true; }, _popEntryDir: function () { m.dirs.pop(); }, _getEntryDir: function () { return m.dirs[m.dirs.length - 1]; } };
Object.keys(internals).forEach(function (k) { Object.defineProperty(internals[k], 'name', { value: '' }); require[k] = internals[k]; });
