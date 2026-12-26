// The I/O part of the runtime (task jsnet): registers its modules and its lazy globals. Nothing is loaded before its first use.
var boot = internal.boot;
['stream', 'stream/promises', 'stream/web', 'net', 'dns', 'dns/promises', 'dgram', 'tls', 'http', 'https', 'ws'].forEach(function (name) { if (boot.names.indexOf(name) < 0) boot.names.push(name); });
boot.sourceOf['stream/promises'] = 'stream'; boot.pick['stream/promises'] = function (m) { return m.promises; };
boot.sourceOf['dns/promises'] = 'dns'; boot.pick['dns/promises'] = function (m) { return m.promises; };
boot.sourceOf['stream/web'] = 'jsnet_webstreams'; boot.pick['stream/web'] = function (m) { return m.web; };
boot.sourceOf['ws'] = 'jsnet_ws';
function from(module, name) { return function () { var m = internal.builtin(module); return name ? m[name] : m; }; }
['stream', 'net', 'dns', 'dgram', 'tls', 'http', 'https'].forEach(function (name) { boot.lazy(name, from(name)); });
['Readable', 'Writable', 'Duplex', 'Transform', 'PassThrough'].forEach(function (name) { boot.lazy(name, from('stream', name)); });
boot.lazy('streamPromises', from('stream', 'promises'));
['ReadableStream', 'WritableStream', 'TransformStream', 'ReadableStreamDefaultReader', 'ReadableStreamDefaultController', 'WritableStreamDefaultWriter', 'ByteLengthQueuingStrategy', 'CountQueuingStrategy',
  'ReadableStreamBYOBReader', 'ReadableStreamBYOBRequest', 'ReadableByteStreamController', 'TransformStreamDefaultController', 'WritableStreamDefaultController', 'TextEncoderStream', 'TextDecoderStream'].forEach(function (name) {
  boot.lazy(name, from('jsnet_webstreams', name));
});
['fetch', 'Headers', 'Request', 'Response', 'Blob', 'File', 'FormData', 'XMLHttpRequest'].forEach(function (name) { boot.lazy(name, from('jsnet_web', name)); });
['WebSocket', 'WebSocketServer'].forEach(function (name) { boot.lazy(name, from('jsnet_ws', name)); });
