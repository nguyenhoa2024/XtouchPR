// The web streams of jscore contexts (ReadableStream, WritableStream, TransformStream, ...) and require('stream/web'). The classes are those of the vendored web-streams-polyfill
// (third_party/web-streams-polyfill, MIT, module jsnet_webstreams_lib); here: the text streams and the bridges to Node streams (Readable.fromWeb/toWeb, Writable.fromWeb/toWeb). XtouchPR's own code.
var lib = internal.require('jsnet_webstreams_lib'), util = internal.require('util'), Buffer = internal.require('buffer').Buffer, invalidType = internal.invalidType;
var names = ['ReadableStream', 'ReadableStreamDefaultReader', 'ReadableStreamBYOBReader', 'ReadableStreamBYOBRequest', 'ReadableByteStreamController', 'ReadableStreamDefaultController', 'TransformStream', 'TransformStreamDefaultController',
  'WritableStream', 'WritableStreamDefaultWriter', 'WritableStreamDefaultController', 'ByteLengthQueuingStrategy', 'CountQueuingStrategy'];
names.forEach(function (n) { exports[n] = lib[n]; });
// Helpers the original's stream classes show. Chunks that wait are still read after _close() (there they are lost); nothing has to be pulled or advanced by hand.
function helpers(C, list) { Object.keys(list).forEach(function (k) { Object.defineProperty(C.prototype, k, { value: list[k], writable: true, configurable: true }); }); }
helpers(lib.ReadableStream, { _error: function _error(e) { this._readableStreamController.error(e); }, _close: function _close() { this._readableStreamController.close(); }, _callPullIfNeeded: function _callPullIfNeeded() {}, _cancelSteps: function _cancelSteps(reason) { return this.cancel(reason); } });
helpers(lib.WritableStream, { _enqueue: function _enqueue(chunk, size) { if (this._writer) return this._writer.write(chunk); var w = this.getWriter(), p = w.write(chunk); w.releaseLock(); return p; }, _error: function _error(e) { this._writableStreamController.error(e); }, _advanceQueue: function _advanceQueue() {} });
function TextEncoderStream() {
  if (!(this instanceof TextEncoderStream)) throw new TypeError("Class constructor TextEncoderStream cannot be invoked without 'new'");
  var enc = new util.TextEncoder(), pending = '';
  // A lone leading half of a pair waits for its other half in the next chunk.
  var t = new lib.TransformStream({
    transform: function (chunk, controller) {
      chunk = pending + String(chunk); pending = '';
      var last = chunk.charCodeAt(chunk.length - 1);
      if (last >= 0xd800 && last <= 0xdbff) { pending = chunk.slice(-1); chunk = chunk.slice(0, -1); }
      if (chunk) controller.enqueue(enc.encode(chunk));
    },
    flush: function (controller) { if (pending) controller.enqueue(enc.encode(pending)); }
  });
  Object.defineProperty(this, '_t', { value: t });
}
function define(C, props) { Object.keys(props).forEach(function (k) { Object.defineProperty(C.prototype, k, { get: props[k], enumerable: true, configurable: true }); }); }
define(TextEncoderStream, { encoding: function () { return 'utf-8'; }, readable: function () { return this._t.readable; }, writable: function () { return this._t.writable; } });
function TextDecoderStream(label, options) {
  if (!(this instanceof TextDecoderStream)) throw new TypeError("Class constructor TextDecoderStream cannot be invoked without 'new'");
  var dec = new util.TextDecoder(label === undefined ? 'utf-8' : label, options);
  var t = new lib.TransformStream({
    transform: function (chunk, controller) {
      if (!(chunk instanceof ArrayBuffer) && !ArrayBuffer.isView(chunk)) throw invalidType('chunk', 'an instance of ArrayBuffer, Buffer, TypedArray, or DataView', chunk);
      var s = dec.decode(chunk, { stream: true });
      if (s) controller.enqueue(s);
    },
    flush: function (controller) { var s = dec.decode(); if (s) controller.enqueue(s); }
  });
  Object.defineProperty(this, '_t', { value: t }); Object.defineProperty(this, '_d', { value: dec });
}
define(TextDecoderStream, { encoding: function () { return this._d.encoding; }, fatal: function () { return this._d.fatal; }, ignoreBOM: function () { return this._d.ignoreBOM; }, readable: function () { return this._t.readable; },
  writable: function () { return this._t.writable; } });
exports.TextEncoderStream = TextEncoderStream; exports.TextDecoderStream = TextDecoderStream;
var web = {}; names.concat(['TextEncoderStream', 'TextDecoderStream']).forEach(function (n) { web[n] = exports[n]; });
['CompressionStream', 'DecompressionStream'].forEach(function (n) { Object.defineProperty(web, n, { enumerable: true, configurable: true, get: function () { return internal.builtin('jsrest')[n]; } }); });
Object.defineProperty(exports, 'web', { value: web });

// ---- bridges
function stream() { return internal.require('stream'); }
exports.readableFromWeb = function (rs, options) {
  if (!(rs instanceof lib.ReadableStream)) throw invalidType('readableStream', 'an instance of ReadableStream', rs);
  options = options || {};
  var reader = rs.getReader(), closed = false;
  var r = new (stream().Readable)({ objectMode: options.objectMode, highWaterMark: options.highWaterMark, encoding: options.encoding, signal: options.signal,
    read: function () { reader.read().then(function (x) { if (x.done) r.push(null); else r.push(x.value); }, function (e) { r.destroy(e); }); },
    destroy: function (err, cb) { function done() { try { cb(err); } catch (e) { internal.process.nextTick(function () { throw e; }); } } if (!closed) reader.cancel(err).then(done, done); else done(); } });
  reader.closed.then(function () { closed = true; }, function (e) { closed = true; r.destroy(e); });
  return r;
};
exports.readableToWeb = function (readable, options) {
  var S = stream();
  if (!readable || typeof readable.pipe !== 'function' || typeof readable.on !== 'function') throw invalidType('streamReadable', 'an instance of stream.Readable', readable);
  if (readable.destroyed) { var dead = new lib.ReadableStream(); dead.cancel(); return dead; }
  var objectMode = readable.readableObjectMode, hwm = readable.readableHighWaterMark, controller;
  var strategy = options && options.strategy ? options.strategy : objectMode ? new lib.CountQueuingStrategy({ highWaterMark: hwm }) : { highWaterMark: hwm, size: function (chunk) { return chunk && chunk.byteLength !== undefined ? chunk.byteLength : 1; } };
  readable.pause();
  var cleanup = S.finished(readable, function (err) {
    if (err && err.code === 'ERR_STREAM_PREMATURE_CLOSE') { var e = new Error('The operation was aborted'); e.name = 'AbortError'; e.code = 'ABORT_ERR'; e.cause = err; err = e; }
    cleanup(); readable.on('error', function () {});
    if (err) controller.error(err); else { try { controller.close(); } catch (e) {} }
  });
  readable.on('data', function (chunk) {
    controller.enqueue(chunk);
    if (controller.desiredSize <= 0) readable.pause();
  });
  return new lib.ReadableStream({ start: function (c) { controller = c; }, pull: function () { readable.resume(); }, cancel: function (reason) { readable.destroy(reason); } }, strategy);
};
exports.writableFromWeb = function (ws, options) {
  if (!(ws instanceof lib.WritableStream)) throw invalidType('writableStream', 'an instance of WritableStream', ws);
  options = options || {};
  var writer = ws.getWriter(), closed = false;
  var w = new (stream().Writable)({ highWaterMark: options.highWaterMark, objectMode: options.objectMode, decodeStrings: options.decodeStrings === undefined ? true : options.decodeStrings, signal: options.signal,
    write: function (chunk, encoding, cb) { writer.ready.then(function () { return writer.write(chunk); }).then(function () { cb(); }, cb); },
    final: function (cb) { writer.close().then(function () { cb(); }, cb); },
    destroy: function (err, cb) { function done() { cb(err); } if (!closed && err) writer.abort(err).then(done, done); else done(); } });
  writer.closed.then(function () { closed = true; }, function (e) { closed = true; w.destroy(e); });
  return w;
};
exports.writableToWeb = function (writable) {
  var S = stream();
  if (!writable || typeof writable.write !== 'function' || typeof writable.on !== 'function') throw invalidType('streamWritable', 'an instance of stream.Writable', writable);
  var controller, closing = null;
  var cleanup = S.finished(writable, function (err) {
    cleanup(); writable.on('error', function () {});
    if (err) { if (controller) controller.error(err); if (closing) closing.reject(err); return; }
    if (closing) closing.resolve(); else if (controller) controller.error(Object.assign(new Error('Premature close'), { code: 'ERR_STREAM_PREMATURE_CLOSE' }));
  });
  return new lib.WritableStream({
    start: function (c) { controller = c; },
    write: function (chunk) { if (writable.writableNeedDrain || !writable.write(chunk)) return new Promise(function (resolve) { writable.once('drain', resolve); }); },
    abort: function (reason) { writable.destroy(reason); },
    close: function () { return new Promise(function (resolve, reject) { closing = { resolve: resolve, reject: reject }; writable.end(); }); }
  }, { highWaterMark: writable.writableHighWaterMark, size: function (chunk) { return writable.writableObjectMode ? 1 : chunk && chunk.byteLength !== undefined ? chunk.byteLength : 1; } });
};
