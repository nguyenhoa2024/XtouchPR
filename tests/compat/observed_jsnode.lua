-- The Node-like runtime of jscore contexts: what the original (XXTouch 1.3.8-20261225) answered on 2026-12-26 before it went down, see docs/ORIGINAL-20261225.md "jscore".
-- Names: every global and member the original has must be here with the same type, except the ones listed as not done. Timers: the same script, the same lines.
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local c = js.context()
local function ev(code) local v, e = c:eval(code, 'p.js') if not v then return 'ERR ' .. tostring(e) end return tostring(v:to_string()) end
local function set(s) local t = {} for w in s:gmatch('%S+') do t[w] = true end return t end
-- the global object [o]: name:typeof of every own property of the original's
local original = [[_createForOfIteratorHelperLoose:function _regeneratorDefine2:function NaN:number _asyncToGenerator:function _arrayLikeToArray:function _toPropertyKey:function asyncGeneratorStep:function _unsupportedIterableToArray:function undefined:undefined Infinity:number _toPrimitive:function _extends:function _createClass:function _readOnlyError:function _defineProperties:function _regenerator:function isNaN:function isFinite:function escape:function unescape:function decodeURI:function decodeURIComponent:function encodeURI:function encodeURIComponent:function eval:function globalThis:object parseInt:function parseFloat:function ArrayBuffer:function EvalError:function RangeError:function ReferenceError:function SyntaxError:function TypeError:function URIError:function AggregateError:function Proxy:function Reflect:object JSON:object Math:object console:object Int8Array:function Int16Array:function Int32Array:function Uint8Array:function Uint8ClampedArray:function Uint16Array:function Uint32Array:function Float32Array:function Float64Array:function BigInt64Array:function BigUint64Array:function DataView:function Date:function Error:function Boolean:function Map:function Number:function Set:function Symbol:function WeakMap:function WeakSet:function Object:function Function:function Array:function RegExp:function String:function Promise:function BigInt:function WeakRef:function FinalizationRegistry:function Intl:object __jsc_native_log:function NSLog:function __hasTypedArrayCAPI:boolean __jsc_native_buffer_ctor:function Buffer:function btoa:function atob:function process:object mSleepSync:function __jsc_native_sys:object __jsc_native_touch:object __jsc_native_key:object XMLHttpRequest:function setTimeout:function clearTimeout:function setInterval:function clearInterval:function setImmediate:function clearImmediate:function queueMicrotask:function nextTick:function __jsc_native_path:object __jsc_native_fs:object __jsc_native_net:object __jsc_native_http:object __jsc_native_http_server:object WebSocket:function WebSocketServer:function TextEncoder:function TextDecoder:function __jsc_native_crypto:object __jsc_native_os:object __jsc_native_zlib:object __jsc_native_dns:object __jsc_native_punycode:object punycode:object _modules:object __jsc_native_webcrypto:object __jsc_native_child_process:object __jsc_native_bun_ffi:object __jsc_native_tls:object __jsc_native_dgram:object alert:function confirm:function prompt:function procDict:object proc_put:function proc_get:function proc_queue_push:function proc_queue_push_back:function proc_queue_push_front:function proc_queue_pop:function proc_queue_pop_front:function proc_queue_pop_back:function proc_queue_pop_value:function proc_queue_count_value:function proc_queue_clear:function proc_queue_read:function proc_dict_run:function __jsc_native_plist:object __canvas_register_font:function __canvas_deregister_all_fonts:function __canvas_create_path2d:function createCanvas:function loadCanvas:function createImageData:function loadImage:function __canvas_set_image_src:function __jsc_native_screen:object __jsc_native_app:object __jsc_native_device:object __jsc_native_pasteboard:object __jsc_has_native_unhandled_rejection:boolean __jsc_native_set_unhandled_rejection_callback:function __jsc_create_proxy_object:function __jsc_eval_with_source:function self:object __node_internal:object DOMException:function EventEmitter:function events:object stream:object Readable:function Writable:function Duplex:function Transform:function PassThrough:function streamPromises:object child_process:object util:object __xxt_ffi_shared:object assert:function timers:object timersPromises:object msleep:function mSleep:function AbortError:function URL:function URLSearchParams:function url:object querystring:object Blob:function File:function FormData:function AbortController:function AbortSignal:function string_decoder:object ReadableStream:function WritableStream:function TransformStream:function ReadableStreamDefaultReader:function ReadableStreamDefaultController:function WritableStreamDefaultWriter:function ByteLengthQueuingStrategy:function CountQueuingStrategy:function ReadableStreamBYOBReader:function ReadableStreamBYOBRequest:function ReadableByteStreamController:function TransformStreamDefaultController:function WritableStreamDefaultController:function TextEncoderStream:function TextDecoderStream:function CompressionStream:function DecompressionStream:function crypto:object CryptoKey:function dns:object _lookupUtils:object _httpLookupUtils:object _netUtils:object net:object dgram:object http:object https:object Headers:function Request:function Response:function fetch:function tls:object os:object fs:object path:object zlib:object dofile:function require:function Canvas:function CanvasRenderingContext2D:function CanvasGradient:function CanvasPattern:function Path2D:function Image:function ImageData:function registerFont:function deregisterAllFonts:function __typedArrayToBase64:function __base64ToUint8Array:function CDefParser:object bun_ffi:object BunboxStructLite:object image:object screen:object touch:object key:object plist:object sys:object app:object device:object pasteboard:object __xxt_has_paddle_ocr:boolean __xxt_has_image_cv:boolean __xxt_has_tess_ocr:boolean JB_ROOT_DIR:string IS_TROLLSTORE_EDITION:boolean ROOT_USR_BIN_PATH:string SHELL_EXE_PATH:string XXT_EXPLORER_APP_PATH:string XXT_INTER_NAME:string XXT_SYSTEM_PATH:string XXT_EXE_PATH:string XXT_IPA_INSTALLER_PATH:string XXT_ADD1S_PATH:string XXT_HOME_PATH:string XXT_CONF_FILE_NAME:string XXT_DAEMONS_PATH:string XXT_UISERVICES_PATH:string XXT_BIN_PATH:string XXT_LUA_PATH:string XXT_LIB_PATH:string XXT_RES_PATH:string XXT_CACHES_PATH:string XXT_WEB_PATH:string XXT_LOG_PATH:string XXT_CERT_PATH:string XXT_TESSDATA_PATH:string XXT_MODELS_PATH:string XXT_SNIPPETS_PATH:string XXT_SCRIPTS_PATH:string]]
-- not done (see the docs section): helper functions of its bundled code, its private native objects, network, crypto, zlib, streams, canvas, child_process, bun_ffi, the xxt modules as JavaScript objects, proc_*, the path constants
local absent = set [[_createForOfIteratorHelperLoose _regeneratorDefine2 _asyncToGenerator _arrayLikeToArray _toPropertyKey asyncGeneratorStep _unsupportedIterableToArray _toPrimitive _extends _createClass _readOnlyError _defineProperties _regenerator __jsc_native_log __hasTypedArrayCAPI __jsc_native_buffer_ctor __jsc_native_sys __jsc_native_touch __jsc_native_key XMLHttpRequest __jsc_native_path __jsc_native_fs __jsc_native_net __jsc_native_http __jsc_native_http_server WebSocket WebSocketServer __jsc_native_crypto __jsc_native_os __jsc_native_zlib __jsc_native_dns __jsc_native_punycode _modules __jsc_native_webcrypto __jsc_native_child_process __jsc_native_bun_ffi __jsc_native_tls __jsc_native_dgram alert confirm prompt procDict proc_put proc_get proc_queue_push proc_queue_push_back proc_queue_push_front proc_queue_pop proc_queue_pop_front proc_queue_pop_back proc_queue_pop_value proc_queue_count_value proc_queue_clear proc_queue_read proc_dict_run __jsc_native_plist __canvas_register_font __canvas_deregister_all_fonts __canvas_create_path2d createCanvas loadCanvas createImageData loadImage __canvas_set_image_src __jsc_native_screen __jsc_native_app __jsc_native_device __jsc_native_pasteboard __jsc_has_native_unhandled_rejection __jsc_native_set_unhandled_rejection_callback __jsc_create_proxy_object __jsc_eval_with_source __node_internal stream Readable Writable Duplex Transform PassThrough streamPromises child_process __xxt_ffi_shared Blob File FormData ReadableStream WritableStream TransformStream ReadableStreamDefaultReader ReadableStreamDefaultController WritableStreamDefaultWriter ByteLengthQueuingStrategy CountQueuingStrategy ReadableStreamBYOBReader ReadableStreamBYOBRequest ReadableByteStreamController TransformStreamDefaultController WritableStreamDefaultController TextEncoderStream TextDecoderStream CompressionStream DecompressionStream crypto CryptoKey dns _lookupUtils _httpLookupUtils _netUtils net dgram http https Headers Request Response fetch tls zlib Canvas CanvasRenderingContext2D CanvasGradient CanvasPattern Path2D Image ImageData registerFont deregisterAllFonts __typedArrayToBase64 __base64ToUint8Array CDefParser bun_ffi BunboxStructLite image screen touch key plist sys app device pasteboard __xxt_has_paddle_ocr __xxt_has_image_cv __xxt_has_tess_ocr JB_ROOT_DIR IS_TROLLSTORE_EDITION ROOT_USR_BIN_PATH SHELL_EXE_PATH XXT_EXPLORER_APP_PATH XXT_INTER_NAME XXT_SYSTEM_PATH XXT_EXE_PATH XXT_IPA_INSTALLER_PATH XXT_ADD1S_PATH XXT_HOME_PATH XXT_CONF_FILE_NAME XXT_DAEMONS_PATH XXT_UISERVICES_PATH XXT_BIN_PATH XXT_LUA_PATH XXT_LIB_PATH XXT_RES_PATH XXT_CACHES_PATH XXT_WEB_PATH XXT_LOG_PATH XXT_CERT_PATH XXT_TESSDATA_PATH XXT_MODELS_PATH XXT_SNIPPETS_PATH XXT_SCRIPTS_PATH]]
local ours = set(ev [[Object.getOwnPropertyNames(globalThis).map(function (k) { var v; try { v = globalThis[k] } catch (e) { return k + ':!' } return k + ':' + (v === null ? 'null' : typeof v) }).join(' ')]])
local lost, found = {}, {}
for w in original:gmatch('%S+') do local name = w:match('^[^:]+') if absent[name] then if ours[w] then found[#found + 1] = name end elseif not ours[w] then lost[#lost + 1] = w end end
eq(table.concat(lost, ' '), '', 'globals of the original missing here') eq(table.concat(found, ' '), '', 'listed as not done but present: update the list and the docs')
eq(ev [[Object.prototype.toString.call(globalThis) + ' ' + Object.getOwnPropertyNames(Object.getPrototypeOf(globalThis)).join(' ')]], [[[object Object] toString toLocaleString valueOf hasOwnProperty propertyIsEnumerable isPrototypeOf __defineGetter__ __defineSetter__ __lookupGetter__ __lookupSetter__ __proto__ constructor]], 'prototype of the global object')
eq(ev [[typeof window + ' ' + typeof global + ' ' + typeof self + ' ' + (typeof global !== 'undefined' && global === globalThis)]], [[undefined undefined object false]], 'window global self')
do local enum, mine = {}, set(ev [[Object.keys(globalThis).join(' ')]])          -- what it lists as enumerable is enumerable here
  for w in ([[_createForOfIteratorHelperLoose _regeneratorDefine2 _asyncToGenerator _arrayLikeToArray _toPropertyKey asyncGeneratorStep _unsupportedIterableToArray _toPrimitive _extends _createClass _readOnlyError _defineProperties _regenerator __jsc_native_log NSLog __hasTypedArrayCAPI __jsc_native_buffer_ctor Buffer btoa atob process mSleepSync __jsc_native_sys __jsc_native_touch __jsc_native_key XMLHttpRequest setTimeout clearTimeout setInterval clearInterval setImmediate clearImmediate queueMicrotask nextTick __jsc_native_path __jsc_native_fs __jsc_native_net __jsc_native_http __jsc_native_http_server WebSocket WebSocketServer TextEncoder TextDecoder __jsc_native_crypto __jsc_native_os __jsc_native_zlib __jsc_native_dns __jsc_native_punycode punycode _modules __jsc_native_webcrypto __jsc_native_child_process __jsc_native_bun_ffi __jsc_native_tls __jsc_native_dgram alert confirm prompt procDict proc_put proc_get proc_queue_push proc_queue_push_back proc_queue_push_front proc_queue_pop proc_queue_pop_front proc_queue_pop_back proc_queue_pop_value proc_queue_count_value proc_queue_clear proc_queue_read proc_dict_run __jsc_native_plist __canvas_register_font __canvas_deregister_all_fonts __canvas_create_path2d createCanvas loadCanvas createImageData loadImage __canvas_set_image_src __jsc_native_screen __jsc_native_app __jsc_native_device __jsc_native_pasteboard __jsc_has_native_unhandled_rejection __jsc_native_set_unhandled_rejection_callback __jsc_create_proxy_object __jsc_eval_with_source self __node_internal DOMException EventEmitter events stream Readable Writable Duplex Transform PassThrough streamPromises child_process util __xxt_ffi_shared assert timers timersPromises msleep mSleep AbortError URL URLSearchParams url querystring Blob File FormData AbortController AbortSignal string_decoder ReadableStream WritableStream TransformStream ReadableStreamDefaultReader ReadableStreamDefaultController WritableStreamDefaultWriter ByteLengthQueuingStrategy CountQueuingStrategy ReadableStreamBYOBReader ReadableStreamBYOBRequest ReadableByteStreamController TransformStreamDefaultController WritableStreamDefaultController TextEncoderStream TextDecoderStream CompressionStream DecompressionStream crypto CryptoKey dns _lookupUtils _httpLookupUtils _netUtils net dgram http https Headers Request Response fetch tls os fs path zlib dofile require Canvas CanvasRenderingContext2D CanvasGradient CanvasPattern Path2D Image ImageData registerFont deregisterAllFonts __typedArrayToBase64 __base64ToUint8Array CDefParser bun_ffi BunboxStructLite image screen touch key plist sys app device pasteboard __xxt_has_paddle_ocr __xxt_has_image_cv __xxt_has_tess_ocr JB_ROOT_DIR IS_TROLLSTORE_EDITION ROOT_USR_BIN_PATH SHELL_EXE_PATH XXT_EXPLORER_APP_PATH XXT_INTER_NAME XXT_SYSTEM_PATH XXT_EXE_PATH XXT_IPA_INSTALLER_PATH XXT_ADD1S_PATH XXT_HOME_PATH XXT_CONF_FILE_NAME XXT_DAEMONS_PATH XXT_UISERVICES_PATH XXT_BIN_PATH XXT_LUA_PATH XXT_LIB_PATH XXT_RES_PATH XXT_CACHES_PATH XXT_WEB_PATH XXT_LOG_PATH XXT_CERT_PATH XXT_TESSDATA_PATH XXT_MODELS_PATH XXT_SNIPPETS_PATH XXT_SCRIPTS_PATH]]):gmatch('%S+') do if not absent[w] and not mine[w] then enum[#enum + 1] = w end end eq(table.concat(enum, ' '), '', 'not enumerable here') end
-- members [o]: the original's own property names of each object (and of its prototype); "=" and "!" lines must be equal
ev [[var __d = function (k) { var v; try { v = eval(k) } catch (e) { return k + ' !' + e.message }
  if (v == null) return k + ' = ' + v; var s = k + ' <' + typeof v + '> ' + Object.getOwnPropertyNames(v).join(' ');
  if (typeof v === 'function' && v.prototype) s += '\n   proto: ' + Object.getOwnPropertyNames(v.prototype).join(' ');
  else if (typeof v === 'object') { var p = Object.getPrototypeOf(v); if (p && p !== Object.prototype) s += '\n   proto: ' + Object.getOwnPropertyNames(p).join(' ') }
  return s }; 0]]
-- not done: require's internals, file streams and watching, util.createProxyObject; private helpers of its URL classes
local skip = set 'require._load require._isPreloaded require._setMain require.register require.preload require._preload require._pushEntryDir require._popEntryDir require._getEntryDir fs.createReadStream fs.ReadStream fs.createWriteStream fs.WriteStream fs.watch fs.FSWatcher util.createProxyObject URL.proto._updateSearchFromParams URLSearchParams.proto._parseString URLSearchParams.proto._resetFromString URLSearchParams.proto._syncToURL'
local key
for line in ([==[
console <object> debug error log info warn clear dir dirxml table trace assert count countReset profile profileEnd time timeLog timeEnd timeStamp takeHeapSnapshot group groupCollapsed groupEnd record recordEnd screenshot
   proto: 
process <object> env platform arch version versions pid cwd chdir uptime hrtime nextTick exit exitCode
Buffer <function> length name prototype from isBuffer byteLength alloc allocUnsafe concat compare
   proto: _isBuffer constructor toString slice subarray write equals toJSON copy fill compare indexOf lastIndexOf includes swap16 swap32 swap64 readUint8 readUInt8 readInt8 readUint16LE readUInt16LE readUint16BE readUInt16BE readUint32LE readUInt32LE readUint32BE readUInt32BE readInt16LE readInt16BE readInt32LE readInt32BE writeUint8 writeUInt8 writeInt8 writeUint16LE writeUInt16LE writeUint16BE writeUInt16BE writeUint32LE writeUInt32LE writeUint32BE writeUInt32BE writeInt16LE writeInt16BE writeInt32LE writeInt32BE readFloatLE readFloatBE writeFloatLE writeFloatBE readDoubleLE readDoubleBE writeDoubleLE writeDoubleBE
require <function> length name prototype _load _isPreloaded cache resolve main _setMain builtinModules isBuiltin register setBaseDir getBaseDir preload _preload _pushEntryDir _popEntryDir _getEntryDir
   proto: constructor
timers <object> promises
timersPromises <object> setTimeout setImmediate setInterval scheduler
path <object> sep delimiter normalize join resolve isAbsolute dirname basename extname relative parse format toNamespacedPath posix
fs <object> constants existsSync accessSync appendFileSync renameSync chmodSync chownSync utimesSync truncateSync lstatSync symlinkSync readlinkSync realpathSync linkSync lutimesSync lchmodSync lchownSync mkdtempSync readFileSync writeFileSync openSync closeSync readSync writeSync fsyncSync ftruncateSync fstatSync mkdirSync readdirSync statSync unlinkSync rmdirSync rmSync rm copyFileSync fdatasyncSync cpSync opendirSync readFile writeFile appendFile stat lstat mkdir readdir unlink rmdir copyFile rename access chmod chown utimes truncate symlink readlink realpath link lutimes lchmod lchown mkdtemp exists open close fstat fsync ftruncate fdatasync cp opendir read write createReadStream ReadStream createWriteStream WriteStream watch promises FSWatcher FileHandle
os <object> EOL devNull arch platform type endianness tmpdir homedir cpus freemem totalmem loadavg uptime networkInterfaces userInfo hostname release version machine availableParallelism getPriority setPriority constants
util <object> promisify callbackify format formatWithOptions inspect deprecate inherits types isDeepStrictEqual debuglog createProxyObject isArray isBoolean isNull isNullOrUndefined isNumber isString isSymbol isUndefined isRegExp isObject isDate isError isFunction isPrimitive isBuffer TextEncoder TextDecoder
events <object> EventEmitter once listenerCount getEventListeners setMaxListeners defaultMaxListeners captureRejectionSymbol captureRejections getMaxListeners
EventEmitter <function> length name prototype defaultMaxListeners captureRejections captureRejectionSymbol listenerCount once getEventListeners setMaxListeners
   proto: constructor on addListener once prependListener prependOnceListener removeListener off removeAllListeners emit listeners rawListeners listenerCount eventNames setMaxListeners getMaxListeners
assert <function> length name prototype ok fail equal notEqual strictEqual notStrictEqual deepEqual notDeepEqual deepStrictEqual notDeepStrictEqual ifError throws doesNotThrow rejects doesNotReject match doesNotMatch AssertionError strict
   proto: constructor
url <object> URL URLSearchParams Url parse format resolve resolveObject fileURLToPath fileURLToPathBuffer pathToFileURL urlToHttpOptions domainToASCII domainToUnicode
querystring <object> escape unescape parse stringify decode encode
string_decoder <object> StringDecoder
punycode <object> version encode decode toASCII toUnicode ucs2
setTimeout <function> length name prototype
   proto: constructor
nextTick <function> length name prototype
   proto: constructor
dofile <function> length name prototype
   proto: constructor
msleep <function> length name prototype
   proto: constructor
mSleep <function> length name prototype
   proto: constructor
mSleepSync <function> length name prototype
   proto: constructor
NSLog <function> length name prototype
   proto: constructor
TextEncoder <function> length name prototype
   proto: encoding constructor encode encodeInto
TextDecoder <function> length name prototype
   proto: encoding fatal ignoreBOM decode constructor
URL <function> length name prototype canParse parse createObjectURL revokeObjectURL
   proto: constructor _updateSearchFromParams protocol username password hostname port host pathname search hash origin href searchParams toString toJSON
URLSearchParams <function> length name prototype
   proto: constructor _parseString _resetFromString _syncToURL append delete get getAll has set sort toString keys values entries forEach size
process.versions <object> node
process.release = undefined
process.stdout = undefined
process.stderr = undefined
process.stdin = undefined
path.posix <object> sep delimiter normalize join resolve isAbsolute dirname basename extname relative parse format toNamespacedPath posix
path.win32 = undefined
fs.promises <object> readFile writeFile mkdir readdir stat unlink rm copyFile rename appendFile lstat access chmod chown utimes truncate rmdir readlink realpath symlink link lutimes lchmod lchown mkdtemp open
fs.constants <object> F_OK R_OK W_OK X_OK O_RDONLY O_WRONLY O_RDWR O_CREAT O_EXCL O_TRUNC O_APPEND
os.constants <object> signals errno priority
util.types <object> isDate isRegExp isPromise isArrayBuffer isArrayBufferView isTypedArray isUint8Array isUint8ClampedArray isUint16Array isUint32Array isInt8Array isInt16Array isInt32Array isFloat32Array isFloat64Array isBigInt64Array isBigUint64Array isDataView isMap isSet isWeakMap isWeakSet isError isNativeError isGeneratorFunction isGeneratorObject isAsyncFunction isSymbol isStringObject isNumberObject isBooleanObject isBoxedPrimitive
util.inspect <function> length name prototype defaultOptions
   proto: constructor
require.cache <object> 
module !Can't find variable: module
exports !Can't find variable: exports
__filename !Can't find variable: __filename
__dirname !Can't find variable: __dirname
]==]):gmatch('[^\n]+') do
  if line:find('^   proto: ') then
    local mine = set((ev('__d(' .. ('%q'):format(key) .. ')'):match('\n   proto: (.*)') or ''))
    for w in line:sub(11):gmatch('%S+') do if not mine[w] and not skip[key .. '.proto.' .. w] then error(key .. ' prototype: no ' .. w, 0) end end
  else
    key = line:match('^%S+') local got = ev('__d(' .. ('%q'):format(key) .. ')'):match('^[^\n]*')
    if not line:find(' <', 1, true) then eq(got, line, key)
    else eq(got:match('<%a+>'), line:match('<%a+>'), key .. ' type') local mine = set(got:match('> (.*)') or '')
      for w in line:match('> (.*)'):gmatch('%S+') do if not mine[w] and not skip[key .. '.' .. w] then error(key .. ': no ' .. w, 0) end end end
  end
end
-- timers and the event loop [o]: the probe script as it ran on the original, and its lines
local out = {} local function P(...) local t = { ... } for i = 1, select('#', ...) do t[i] = tostring(t[i]) end out[#out + 1] = table.concat(t, '\t', 1, select('#', ...)) end
c = js.context()
P('1', ev [[var L=[]; var t=setTimeout(function(a,b){L.push('t0:'+a+b)},0,'x','y'); var t2=setTimeout(function(){L.push('t50')},50); var im=setImmediate(function(a){L.push('im'+a)},1); queueMicrotask(function(){L.push('micro')}); nextTick(function(){L.push('tick')}); process.nextTick(function(a){L.push('ptick'+a)},7); Promise.resolve().then(function(){L.push('then')}); L.push('sync'); typeof t+' '+typeof im+' '+String(t)+' '+String(t2)+' '+String(im)+' '+Object.prototype.toString.call(t)]])
P('2 after eval', ev [[L.join(',')]])          -- everything that was due ran before eval returned: then, the ticks, the microtask, the immediate, the 0 ms timer
P('2b second eval', ev [[L.join(',')]])
c:pump() P('3 after pump', ev [[L.join(',')]])
c:pump() P('3b after pump2', ev [[L.join(',')]])
sys.msleep(100) P('4 after msleep100', ev [[L.join(',')]])          -- a timer fires while the script sleeps, without pump
c:pump() P('5 after pump', ev [[L.join(',')]])
P('pump ret', select('#', c:pump()), select('#', c:pump(100)), select('#', c:pump_async()))
P('6', ev [[var n=0; var iv=setInterval(function(){n++; if(n>=3) clearInterval(iv)},10); String(iv)]])          -- one counter for the ids of timeouts, immediates and intervals
sys.msleep(100) P('7', ev [[n]]) c:pump() P('7b', ev [[n]])
for _ = 1, 10 do c:pump() sys.msleep(15) end P('7c', ev [[n]])
P('8', ev [[var d=0; setTimeout(function(){d=1},300); 0]])
c:pump() P('8a', ev [[d]])          -- pump does not wait for a timer
sys.msleep(400) P('8b', ev [[d]]) c:pump() P('8c', ev [[d]])
local c2 = js.context()
c2:eval [[var z=0; setTimeout(function(){z=1},10)]] sys.msleep(50) c:pump() P('9 other ctx not pumped', tostring(c2:eval 'z')) c2:pump() P('9b', tostring(c2:eval 'z'))          -- every context's timers fire in the sleep
P('10', ev [[var q=[]; var a=setTimeout(function(){q.push('a')},0); clearTimeout(a); setTimeout(function(){q.push('b'); throw new Error('cb_jsnode in timer')},0); setTimeout(function(){q.push('c')},0); 0]])
P('10 pump', pcall(c.pump, c)) P('10b', ev [[q.join()]]) P('10 pump', pcall(c.pump, c)) P('10c', ev [[q.join()]])          -- an error in a timer reaches neither eval nor pump, and the next timer still runs
P('11', ev [[var r=[]; Promise.reject(new Error('cb_jsnode unhandled')); (async function(){ r.push('a1'); await null; r.push('a2'); await new Promise(function(res){setTimeout(res,20)}); r.push('a3') })(); r.join()]])
P('11b', ev [[r.join()]]) sys.msleep(60) c:pump() c:pump() P('11c', ev [[r.join()]])
local v = c:eval [[Promise.resolve(42)]] P('12 promise value', v:type(), tostring(v), v:to_json())
P('12b', ev [[(async function(){return 5})()]])
P('timeout args', ev [[ [typeof setTimeout(function(){}), setTimeout.length, setTimeout.name, String(clearTimeout(undefined)), String(clearTimeout(99999))].join('|') ]])
P('timeout nonfn', ev [[ try { String(setTimeout('L.push("str")', 0)) } catch(e) { 'THROW '+e.message } ]]) c:pump() sys.msleep(20) c:pump() P(ev [[L.join()]])
local want = {}
for line in ([==[
1	object object 1 2 3 [object Object]
2 after eval	sync,then,tick,ptick7,micro,im1,t0:xy
2b second eval	sync,then,tick,ptick7,micro,im1,t0:xy
3 after pump	sync,then,tick,ptick7,micro,im1,t0:xy
3b after pump2	sync,then,tick,ptick7,micro,im1,t0:xy
4 after msleep100	sync,then,tick,ptick7,micro,im1,t0:xy,t50
5 after pump	sync,then,tick,ptick7,micro,im1,t0:xy,t50
pump ret	0	0	0
6	4
7	3
7b	3
7c	3
8	0
8a	0
8b	1
8c	1
9 other ctx not pumped	1
9b	1
10	0
10 pump	true
10b	b,c
10 pump	true
10c	b,c
11	a1
11b	a1,a2
11c	a1,a2,a3
12 promise value	object	[object Promise]	{}
12b	[object Promise]
timeout args	object|0||undefined|undefined
timeout nonfn	THROW The "callback" argument must be of type function. Received type string
sync,then,tick,ptick7,micro,im1,t0:xy,t50
]==]):gmatch('[^\n]+') do want[#want + 1] = line end
for i = 1, math.max(#want, #out) do eq(out[i], want[i], 'timers, line ' .. i) end
-- OURS, not seen on the original: a Lua function as a timer callback; a released context takes its timers with it
do local hit = 0 c:set('cb_luaf', function(a) hit = hit + (a or 1) end) ev [[setTimeout(cb_luaf, 1, 5); setImmediate(cb_luaf); 0]] sys.msleep(30) eq(hit, 6, 'Lua function as a callback')
  local gone = js.context() gone:eval [[setInterval(function () {}, 1)]] gone:release() sys.msleep(10) end
-- OURS, Node semantics, not seen on the original: callbacks and promises of fs, timers/promises, events.once, AbortController; modules from files
do local home = file.currentdir() local R = home .. '/cb_jsnode_o' file.mkdir_p(R) c = js.context() assert(c:eval('process.chdir(' .. ('%q'):format(R) .. ')'))
  ev [[var L = []; function log(x) { L.push(x) }
fs.writeFileSync('cb_jsnode_t.txt', 'data');
fs.readFile('cb_jsnode_t.txt', 'utf8', function (e, d) { log('readFile:' + e + ':' + d) });
fs.promises.readFile('cb_jsnode_t.txt').then(function (b) { log('promise:' + b.length) });
fs.promises.readFile('cb_jsnode_nope').catch(function (e) { log('reject:' + e.code) });
fs.stat('cb_jsnode_nope', function (e, s) { log('stat:' + e.code + ':' + s) });
util.promisify(fs.stat)('cb_jsnode_t.txt').then(function (s) { log('promisify:' + s.size) });
timersPromises.setTimeout(900, 'tv').then(function (v) { log('tp:' + v) });
var em = new EventEmitter(); events.once(em, 'go').then(function (a) { log('once:' + a.join()) }); setTimeout(function () { em.emit('go', 1, 2) }, 700);
var ac = new AbortController(); timersPromises.setTimeout(5000, 0, { signal: ac.signal }).catch(function (e) { log('abort:' + e.name + ':' + e.code) }); ac.abort(); 0]]
  eq(ev [[L.join(' ')]], 'abort:AbortError:ABORT_ERR readFile:null:data promise:4 reject:ENOENT stat:ENOENT:undefined promisify:4', 'what is ready when eval returns')
  sys.msleep(1300) eq(ev [[L.slice(6).join(' ')]], 'once:1,2 tp:tv', 'after the sleep')
  ev [[fs.mkdirSync('cb_jsnode_m/node_modules/pkg', {recursive: true}); fs.writeFileSync('cb_jsnode_m/a.js', 'exports.n = require("./b").n + 1; exports.dir = __dirname; exports.file = __filename; exports.j = require("./c.json").k; exports.p = require("pkg").name');
fs.writeFileSync('cb_jsnode_m/b.js', 'module.exports = {n: 41}'); fs.writeFileSync('cb_jsnode_m/c.json', '{"k": [1, 2]}');
fs.writeFileSync('cb_jsnode_m/node_modules/pkg/package.json', '{"main": "lib.js"}'); fs.writeFileSync('cb_jsnode_m/node_modules/pkg/lib.js', 'exports.name = "pkg:" + require("path").basename(__filename)'); 0]]
  eq(ev [[var m = require('./cb_jsnode_m/a'); [m.n, m.dir === path.resolve('cb_jsnode_m'), path.basename(m.file), m.j.join(), m.p, require('./cb_jsnode_m/a.js') === m, require.resolve('./cb_jsnode_m/b') === path.resolve('cb_jsnode_m/b.js')].join(' ')]], '42 true a.js 1,2 pkg:lib.js true true', 'modules from files')
  eq(ev [[try { require('./cb_jsnode_m/none') } catch (e) { String(e.code) + '|' + e.message }]], "undefined|Cannot find module './cb_jsnode_m/none'", 'no such module')
  eq(ev [[try { require(5) } catch (e) { e.name + '|' + e.message }]], 'TypeError|require: module ID must be a string') eq(ev [[[process.version, process.versions.node, process.exitCode, process.exit.length, process.nextTick.length].join(' ')]], 'v18.0.0-xxtouch 18.0.0 0 0 0')
  eq(ev [[[require('node:fs') === fs, require('fs/promises') === fs.promises, require('path') === path, require('util') === util, require('buffer').Buffer === Buffer, require('timers/promises') === timersPromises, require.isBuiltin('node:os'), require.isBuiltin('nope')].join(' ')]], 'true true true true true true true false', 'built-in modules are the globals')
  -- a timer is not held by a busy script: it has run before the script looks at the context again
  ev [[var late = 0; setTimeout(function () { late = 1 }, 30); 0]] do local t = os.clock() while os.clock() - t < 0.08 do end end eq(tostring(c:get('late')), '1', 'timer during a busy loop')
  eq(ev [[util.inspect({a: "it's", b: [1, , 2], f: class Q {}, d: {e: {f: {}}}, b1: Buffer.from('a')})]], "{ a: 'it\\'s', b: [ 1, undefined, 2 ], f: [Function: Q], d: { e: { f: [Object] } }, b1: Buffer(1) [ 97 ] }", 'inspect')
  c:eval('process.chdir(' .. ('%q'):format(home) .. ')') c:eval('fs.rmSync(' .. ('%q'):format(R) .. ', {recursive: true, force: true})') eq(file.exists(R), false, 'cleaned up') end
