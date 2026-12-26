// Run once by boot.js: the modules and globals of the second part of the runtime (crypto, zlib, child_process, form-data, the xxt modules, dialogs, proc_*, path constants).
// Names and typeof as the original listed them on 2026-12-26 (docs/ORIGINAL-20261225.md, "jscore"); the modules load at their first use.
var m = internal.modules, global = internal.global;
['crypto', 'zlib', 'child_process'].forEach(function (name) { m.names.push(name); m.lazy(name, function () { return internal.builtin(name); }); });
m.require.builtinModules = m.names.slice();
m.names.push('form-data', 'internal/webcrypto'); m.sourceOf['internal/webcrypto'] = 'webcrypto';          // reachable by require, not listed in builtinModules (the original does not list form-data either)
m.lazy('CryptoKey', function () { return internal.builtin('internal/webcrypto').CryptoKey; });
function xxt() { return internal.builtin('xxt'); }
['image', 'screen', 'touch', 'key', 'plist', 'sys', 'app', 'device', 'pasteboard'].forEach(function (name) {
  m.names.push('xxt:' + name); m.sourceOf['xxt:' + name] = 'xxt'; m.pick['xxt:' + name] = function (whole) { return whole[name]; }; m.aliases[name] = 'xxt:' + name;
  m.lazy(name, function () { return internal.builtin('xxt:' + name); });
});
m.lazy('procDict', function () { return xxt().procDict; });
['alert', 'confirm', 'prompt', 'proc_put', 'proc_get', 'proc_queue_push', 'proc_queue_push_back', 'proc_queue_push_front', 'proc_queue_pop', 'proc_queue_pop_front', 'proc_queue_pop_back', 'proc_queue_pop_value',
  'proc_queue_count_value', 'proc_queue_clear', 'proc_queue_read', 'proc_dict_run'].forEach(function (name) { m.lazy(name, function () { return xxt().globals[name]; }); });
// The path constants are the script's own Lua globals of the same name (this app's folders, not the original's).
['JB_ROOT_DIR', 'XXT_EXPLORER_APP_PATH', 'XXT_INTER_NAME', 'XXT_SYSTEM_PATH', 'XXT_EXE_PATH', 'XXT_IPA_INSTALLER_PATH', 'XXT_ADD1S_PATH', 'XXT_HOME_PATH', 'XXT_CONF_FILE_NAME', 'XXT_DAEMONS_PATH', 'XXT_UISERVICES_PATH',
  'XXT_BIN_PATH', 'XXT_LUA_PATH', 'XXT_LIB_PATH', 'XXT_RES_PATH', 'XXT_CACHES_PATH', 'XXT_WEB_PATH', 'XXT_LOG_PATH', 'XXT_CERT_PATH', 'XXT_TESSDATA_PATH', 'XXT_MODELS_PATH', 'XXT_SNIPPETS_PATH', 'XXT_SCRIPTS_PATH']
  .forEach(function (name) { m.lazy(name, function () { var v = xxt().value(name); return typeof v === 'string' ? v : name === 'JB_ROOT_DIR' ? '/' : ''; }); });
function root() { var r = global.JB_ROOT_DIR; return r.slice(-1) === '/' ? r : r + '/'; }
m.lazy('IS_TROLLSTORE_EDITION', function () { return xxt().value('XXT_IS_TROLLSTORE_EDITION') === true; });
m.lazy('ROOT_USR_BIN_PATH', function () { return root() + 'usr/bin'; });
m.lazy('SHELL_EXE_PATH', function () { return root() + 'bin/sh'; });
internal.builtin('jsrest_boot');
internal.builtin('jscanvas_boot');                                       // canvas and its globals
