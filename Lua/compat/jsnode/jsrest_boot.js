// Run once by more.js: the names of task jsrest. internal/lookup, internal/http_lookup, internal/net_utils and their globals, CompressionStream, DecompressionStream, the small helper globals,
// require('module'), require('abort-controller'), _modules. All as the original answered from scripts (2026-12-26, docs/ORIGINAL-20261225.md); nothing is loaded before its first use.
// Left out on purpose, no script can depend on what is not known of them: __jsc_native_*, __jsc_create_proxy_object, _regenerator, _regeneratorDefine2, __xxt_ffi_shared, bun_ffi, CDefParser, BunboxStructLite.
var m = internal.modules, global = internal.global;
function rest() { return internal.builtin('jsrest'); }
[['internal/lookup', '_lookupUtils', 'lookup'], ['internal/http_lookup', '_httpLookupUtils', 'httpLookup'], ['internal/net_utils', '_netUtils', 'netUtils'], ['module', null, 'module'], ['abort-controller', null, 'abortController']].forEach(function (d) {
  m.names.push(d[0]); m.sourceOf[d[0]] = 'jsrest'; m.pick[d[0]] = function (whole) { return whole[d[2]]; };
  if (d[1]) m.lazy(d[1], function () { return internal.builtin(d[0]); });
});
m.require.builtinModules.push('abort-controller', 'module');
['_extends', '_createClass', '_defineProperties', '_toPrimitive', '_toPropertyKey', '_arrayLikeToArray', '_unsupportedIterableToArray', '_createForOfIteratorHelperLoose', '_asyncToGenerator', 'asyncGeneratorStep', '_readOnlyError',
  '__typedArrayToBase64', '__base64ToUint8Array', '__node_internal', '__jsc_eval_with_source', 'CompressionStream', 'DecompressionStream'].forEach(function (name) { m.lazy(name, function () { return rest()[name]; }); });
['__xxt_has_paddle_ocr', '__xxt_has_image_cv', '__xxt_has_tess_ocr'].forEach(function (name) { m.define(name, true); });      // image:paddle_ocr, image.cv and image:ocr_text are part of this program too
m.define('__hasTypedArrayCAPI', true);
// _modules: every built-in module under its name and "node:name"; what a script puts there is found by require.
var table = {};
m.names.forEach(function (name) {
  (/^(xxt:|internal\/webcrypto)/.test(name) ? [name] : [name, 'node:' + name]).forEach(function (key) {
    if (/^node:internal\//.test(key) || key === 'internal/webcrypto') return;
    Object.defineProperty(table, key, { enumerable: true, configurable: true, get: function () { var v = internal.builtin(name); Object.defineProperty(table, key, { value: v, writable: true, enumerable: true, configurable: true }); return v; },
      set: function (v) { Object.defineProperty(table, key, { value: v, writable: true, enumerable: true, configurable: true }); m.given[key] = true; } });
  });
});
m.table = table;
m.define('_modules', table);
