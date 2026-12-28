// require('stream'): Readable, Writable, Duplex, Transform, PassThrough, pipeline, finished and the promise forms, with the behaviour of Node 20 (XtouchPR's own code).
var events = internal.require('events'), EE = events.EventEmitter, coded = internal.coded, invalidType = internal.invalidType, nextTick = internal.process.nextTick;
var Buffer = internal.require('buffer').Buffer;
var kPaused = Symbol('kPaused'), kOnFinished = Symbol('kOnFinished'), kDestroy = Symbol('kDestroy'), kConstruct = Symbol('kConstruct'), kCallback = Symbol('kCallback');
function nop() {}
function premature() { return coded(Error, 'ERR_STREAM_PREMATURE_CLOSE', 'Premature close'); }
function destroyedError(name) { return coded(Error, 'ERR_STREAM_DESTROYED', 'Cannot call ' + name + ' after a stream was destroyed'); }
function multiple() { return coded(Error, 'ERR_MULTIPLE_CALLBACK', 'Callback called multiple times'); }
function abortError(signal) { var e = new events.AbortError(undefined, signal && signal.reason !== undefined ? { cause: signal.reason } : undefined); return e; }
function isUint8(v) { return v instanceof Uint8Array; }
function toBuffer(u) { return Buffer.from(u.buffer, u.byteOffset, u.byteLength); }
var defaultHwm = 16 * 1024, defaultObjectHwm = 16;
function getDefaultHighWaterMark(objectMode) { return objectMode ? defaultObjectHwm : defaultHwm; }
function setDefaultHighWaterMark(objectMode, value) {
  if (typeof value !== 'number' || value !== value) throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'The "highWaterMark" argument must be of type number. Received ' + (value == null ? String(value) : 'type ' + typeof value));
  if (!Number.isInteger(value) || value < 0) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "value" is out of range. It must be >= 0 && <= ' + Number.MAX_SAFE_INTEGER + '. Received ' + String(value));
  if (objectMode) defaultObjectHwm = value; else defaultHwm = value;
}
function highWaterMarkOf(state, options, duplexKey, isDuplex) {
  var hwm = options.highWaterMark != null ? options.highWaterMark : isDuplex ? options[duplexKey] : null;
  if (hwm != null) {
    if (!Number.isInteger(hwm) || hwm < 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options." + (isDuplex && options.highWaterMark == null ? duplexKey : 'highWaterMark') + "' is invalid. Received " + internal.require('util').inspect(hwm));
    return Math.floor(hwm);
  }
  return getDefaultHighWaterMark(state.objectMode);
}

// ---- what a stream is
function isReadableNodeStream(obj, strict) {
  return !!(obj && typeof obj.pipe === 'function' && typeof obj.on === 'function' && (!strict || (typeof obj.pause === 'function' && typeof obj.resume === 'function')) &&
    (!obj._writableState || (obj._readableState && obj._readableState.readable) !== false) && (!obj._writableState || obj._readableState));
}
function isWritableNodeStream(obj) { return !!(obj && typeof obj.write === 'function' && typeof obj.on === 'function' && (!obj._readableState || (obj._writableState && obj._writableState.writable) !== false)); }
function isNodeStream(obj) {
  return !!(obj && (obj._readableState || obj._writableState || (typeof obj.write === 'function' && typeof obj.on === 'function') || (typeof obj.pipe === 'function' && typeof obj.on === 'function')));
}
function isIterable(obj) { return !!obj && (typeof obj[Symbol.asyncIterator] === 'function' || typeof obj[Symbol.iterator] === 'function'); }
function isDestroyed(stream) { if (!isNodeStream(stream)) return null; var w = stream._writableState, r = stream._readableState, s = w || r; return !!(stream.destroyed || (s && s.destroyed)); }
function isWritableEnded(stream) { if (!isWritableNodeStream(stream)) return null; if (stream.writableEnded === true) return true; var w = stream._writableState; if (w && w.errored) return false; if (typeof (w && w.ended) !== 'boolean') return null; return w.ended; }
function isWritableFinished(stream, strict) {
  if (!isWritableNodeStream(stream)) return null;
  if (stream.writableFinished === true) return true;
  var w = stream._writableState;
  if (w && w.errored) return false;
  if (typeof (w && w.finished) !== 'boolean') return null;
  return !!(w.finished || (strict === false && w.ended === true && w.length === 0));
}
function isReadableFinished(stream, strict) {
  if (!isReadableNodeStream(stream)) return null;
  var r = stream._readableState;
  if (r && r.errored) return false;
  if (typeof (r && r.endEmitted) !== 'boolean') return null;
  return !!(r.endEmitted || (strict === false && r.ended === true && r.length === 0));
}
function isReadable(stream) {
  if (stream && !stream._readableState && typeof stream.getReader === 'function' && typeof stream.locked === 'boolean') return !stream.locked;
  var r = isReadableNodeStream(stream) && stream.readable;
  if (typeof (stream && stream.readable) !== 'boolean') return null;
  if (isDestroyed(stream)) return false;
  return r && !isReadableFinished(stream);
}
function isWritable(stream) {
  if (typeof (stream && stream.writable) !== 'boolean') return null;
  if (isDestroyed(stream)) return false;
  return isWritableNodeStream(stream) && stream.writable && !isWritableEnded(stream);
}
function isClosed(stream) {
  if (!isNodeStream(stream)) return null;
  if (typeof stream.closed === 'boolean') return stream.closed;
  var w = stream._writableState, r = stream._readableState;
  if (typeof (w && w.closed) === 'boolean' || typeof (r && r.closed) === 'boolean') return !!((w && w.closed) || (r && r.closed));
  return null;
}
function isErrored(stream) {
  return !!(stream && (stream.readableErrored || stream.writableErrored || stream.errored || (stream._readableState && (stream._readableState.errorEmitted || stream._readableState.errored)) ||
    (stream._writableState && (stream._writableState.errorEmitted || stream._writableState.errored))));
}
function isDisturbed(stream) { return !!(stream && (stream.readableDidRead || stream.readableAborted)); }
function willEmitClose(stream) {
  if (!isNodeStream(stream)) return null;
  var w = stream._writableState, r = stream._readableState, s = w || r;
  return (!s && stream._closed !== undefined) || !!(s && s.autoDestroy && s.emitClose && s.closed === false);
}

// ---- destroy and construct
function checkError(err, w, r) {
  if (!err) return;
  void err.stack;
  if (w && !w.errored) w.errored = err;
  if (r && !r.errored) r.errored = err;
}
function destroy(err, cb) {
  var r = this._readableState, w = this._writableState, s = w || r, self = this;
  if ((w && w.destroyed) || (r && r.destroyed)) { if (typeof cb === 'function') cb(); return this; }
  checkError(err, w, r);
  if (w) w.destroyed = true;
  if (r) r.destroyed = true;
  if (!s.constructed) this.once(kDestroy, function (er) { destroyNow(self, er || err, cb); });
  else destroyNow(this, err, cb);
  return this;
}
function destroyNow(self, err, cb) {
  var called = false;
  function onDestroy(er) {
    if (called) return;
    called = true;
    var r = self._readableState, w = self._writableState;
    checkError(er, w, r);
    if (w) w.closed = true;
    if (r) r.closed = true;
    if (typeof cb === 'function') cb(er);
    if (er) nextTick(emitErrorCloseNT, self, er); else nextTick(emitCloseNT, self);
  }
  try { self._destroy(err || null, onDestroy); } catch (e) { onDestroy(e); }
}
function emitErrorCloseNT(self, err) { emitErrorNT(self, err); emitCloseNT(self); }
function emitCloseNT(self) {
  var r = self._readableState, w = self._writableState;
  if (w) w.closeEmitted = true;
  if (r) r.closeEmitted = true;
  if ((w && w.emitClose) || (r && r.emitClose)) self.emit('close');
}
function emitErrorNT(self, err) {
  var r = self._readableState, w = self._writableState;
  if ((w && w.errorEmitted) || (r && r.errorEmitted)) return;
  if (w) w.errorEmitted = true;
  if (r) r.errorEmitted = true;
  self.emit('error', err);
}
function errorOrDestroy(stream, err, sync) {
  var r = stream._readableState, w = stream._writableState;
  if ((w && w.destroyed) || (r && r.destroyed)) return;
  if ((r && r.autoDestroy) || (w && w.autoDestroy)) stream.destroy(err);
  else if (err) {
    void err.stack;
    if (w && !w.errored) w.errored = err;
    if (r && !r.errored) r.errored = err;
    if (sync) nextTick(emitErrorNT, stream, err); else emitErrorNT(stream, err);
  }
}
function construct(stream, cb) {
  if (typeof stream._construct !== 'function') return;
  var r = stream._readableState, w = stream._writableState;
  if (r) r.constructed = false;
  if (w) w.constructed = false;
  stream.once(kConstruct, cb);
  if (stream.listenerCount(kConstruct) > 1) return;
  nextTick(constructNT, stream);
}
function constructNT(stream) {
  var called = false;
  function onConstruct(err) {
    if (called) { errorOrDestroy(stream, err != null ? err : multiple()); return; }
    called = true;
    var r = stream._readableState, w = stream._writableState, s = w || r;
    if (r) r.constructed = true;
    if (w) w.constructed = true;
    if (s.destroyed) stream.emit(kDestroy, err);
    else if (err) errorOrDestroy(stream, err, true);
    else nextTick(function () { stream.emit(kConstruct); });
  }
  try { stream._construct(function (err) { nextTick(onConstruct, err); }); } catch (e) { nextTick(onConstruct, e); }
}
// Ends a stream that may be anything: a request, a stream of ours, something with close().
function destroyer(stream, err) {
  if (!stream || isDestroyed(stream)) return;
  if (!err && !isReadableFinished(stream) && !isWritableFinished(stream)) err = abortError();
  if (typeof stream.setHeader === 'function' && typeof stream.abort === 'function') stream.abort();
  else if (typeof stream.destroy === 'function' && (stream._readableState || stream._writableState || stream instanceof Stream)) stream.destroy(err);
  else if (typeof stream.destroy === 'function') stream.destroy(err);
  else if (typeof stream.close === 'function') stream.close();
  else if (err) nextTick(emitErrorCloseNT, stream, err);
  else nextTick(emitCloseNT, stream);
  if (!stream.destroyed) stream.destroyed = true;
}

// ---- the old Stream
function Stream(opts) { EE.call(this, opts); }
Object.setPrototypeOf(Stream.prototype, EE.prototype); Object.setPrototypeOf(Stream, EE);
Stream.prototype.pipe = function (dest, options) {
  var source = this;
  function ondata(chunk) { if (dest.writable && dest.write(chunk) === false && source.pause) source.pause(); }
  source.on('data', ondata);
  function ondrain() { if (source.readable && source.resume) source.resume(); }
  dest.on('drain', ondrain);
  if (!dest._isStdio && (!options || options.end !== false)) { source.on('end', onend); source.on('close', onclose); }
  var didOnEnd = false;
  function onend() { if (didOnEnd) return; didOnEnd = true; dest.end(); }
  function onclose() { if (didOnEnd) return; didOnEnd = true; if (typeof dest.destroy === 'function') dest.destroy(); }
  function onerror(er) { cleanup(); if (this.listenerCount('error') === 0) this.emit('error', er); }
  source.prependListener('error', onerror); dest.prependListener('error', onerror);
  function cleanup() {
    source.removeListener('data', ondata); dest.removeListener('drain', ondrain); source.removeListener('end', onend); source.removeListener('close', onclose);
    source.removeListener('error', onerror); dest.removeListener('error', onerror); source.removeListener('end', cleanup); source.removeListener('close', cleanup); dest.removeListener('close', cleanup);
  }
  source.on('end', cleanup); source.on('close', cleanup); dest.on('close', cleanup);
  dest.emit('pipe', source);
  return dest;
};

// ---- Readable
function ReadableState(options, stream, isDuplex) {
  if (typeof isDuplex !== 'boolean') isDuplex = stream instanceof Duplex;
  this.objectMode = !!(options && options.objectMode);
  if (isDuplex) this.objectMode = this.objectMode || !!(options && options.readableObjectMode);
  this.highWaterMark = options ? highWaterMarkOf(this, options, 'readableHighWaterMark', isDuplex) : getDefaultHighWaterMark(false);
  this.buffer = []; this.length = 0; this.pipes = []; this.flowing = null; this.ended = false; this.endEmitted = false; this.reading = false; this.constructed = true; this.sync = true;
  this.needReadable = false; this.emittedReadable = false; this.readableListening = false; this.resumeScheduled = false; this[kPaused] = null; this.errorEmitted = false;
  this.emitClose = !options || options.emitClose !== false; this.autoDestroy = !options || options.autoDestroy !== false; this.destroyed = false; this.errored = null; this.closed = false; this.closeEmitted = false;
  this.defaultEncoding = (options && options.defaultEncoding) || 'utf8';
  this.awaitDrainWriters = null; this.multiAwaitDrain = false; this.readingMore = false; this.dataEmitted = false; this.decoder = null; this.encoding = null;
  if (options && options.encoding) { var SD = internal.require('string_decoder').StringDecoder; this.decoder = new SD(options.encoding); this.encoding = options.encoding; }
}
function Readable(options) {
  if (!(this instanceof Readable)) return new Readable(options);
  var isDuplex = this instanceof Duplex, self = this;
  this._readableState = new ReadableState(options, this, isDuplex);
  if (options) {
    if (typeof options.read === 'function') this._read = options.read;
    if (typeof options.destroy === 'function') this._destroy = options.destroy;
    if (typeof options.construct === 'function') this._construct = options.construct;
    if (options.signal && !isDuplex) addAbortSignal(options.signal, this);
  }
  Stream.call(this, options);
  construct(this, function () { if (self._readableState.needReadable) maybeReadMore(self, self._readableState); });
}
Object.setPrototypeOf(Readable.prototype, Stream.prototype); Object.setPrototypeOf(Readable, Stream);
Readable.ReadableState = ReadableState;
Readable.prototype.destroy = destroy;
Readable.prototype._undestroy = function () {
  var r = this._readableState, w = this._writableState;
  if (r) { r.constructed = true; r.closed = false; r.closeEmitted = false; r.destroyed = false; r.errored = null; r.errorEmitted = false; r.reading = false; r.ended = r.readable === false; r.endEmitted = r.readable === false; }
  if (w) { w.constructed = true; w.destroyed = false; w.closed = false; w.closeEmitted = false; w.errored = null; w.errorEmitted = false; w.finalCalled = false; w.prefinished = false; w.ended = w.writable === false; w.ending = w.writable === false; w.finished = w.writable === false; }
};
Readable.prototype._destroy = function (err, cb) { cb(err); };
Readable.prototype[EE.captureRejectionSymbol] = function (err) { this.destroy(err); };
Readable.prototype.push = function (chunk, encoding) { return readableAddChunk(this, chunk, encoding, false); };
Readable.prototype.unshift = function (chunk, encoding) { return readableAddChunk(this, chunk, encoding, true); };
function readableAddChunk(stream, chunk, encoding, addToFront) {
  var state = stream._readableState, err;
  if (!state.objectMode) {
    if (typeof chunk === 'string') {
      encoding = encoding || state.defaultEncoding;
      if (state.encoding !== encoding) {
        if (addToFront && state.encoding) chunk = Buffer.from(chunk, encoding).toString(state.encoding);
        else { chunk = Buffer.from(chunk, encoding); encoding = ''; }
      }
    } else if (chunk instanceof Buffer) encoding = '';
    else if (ArrayBuffer.isView(chunk)) { chunk = toBuffer(chunk); encoding = ''; }
    else if (chunk != null) err = invalidType('chunk', 'of type string or an instance of Buffer, TypedArray, or DataView', chunk);
  }
  if (err) errorOrDestroy(stream, err);
  else if (chunk === null) { state.reading = false; onEofChunk(stream, state); }
  else if (state.objectMode || (chunk && chunk.length > 0)) {
    if (addToFront) {
      if (state.endEmitted) errorOrDestroy(stream, coded(Error, 'ERR_STREAM_UNSHIFT_AFTER_END_EVENT', 'stream.unshift() after end event'));
      else if (state.destroyed || state.errored) return false;
      else addChunk(stream, state, chunk, true);
    } else if (state.ended) errorOrDestroy(stream, coded(Error, 'ERR_STREAM_PUSH_AFTER_EOF', 'stream.push() after EOF'));
    else if (state.destroyed || state.errored) return false;
    else {
      state.reading = false;
      if (state.decoder && !encoding) {
        chunk = state.decoder.write(chunk);
        if (state.objectMode || chunk.length !== 0) addChunk(stream, state, chunk, false); else maybeReadMore(stream, state);
      } else addChunk(stream, state, chunk, false);
    }
  } else if (!addToFront) { state.reading = false; maybeReadMore(stream, state); }
  return !state.ended && (state.length < state.highWaterMark || state.length === 0);
}
function clearAwait(state) { if (state.multiAwaitDrain) state.awaitDrainWriters.clear(); else state.awaitDrainWriters = null; }
function addChunk(stream, state, chunk, addToFront) {
  if (state.flowing && state.length === 0 && !state.sync && stream.listenerCount('data') > 0) { clearAwait(state); state.dataEmitted = true; stream.emit('data', chunk); }
  else {
    state.length += state.objectMode ? 1 : chunk.length;
    if (addToFront) state.buffer.unshift(chunk); else state.buffer.push(chunk);
    if (state.needReadable) emitReadable(stream);
  }
  maybeReadMore(stream, state);
}
Readable.prototype.isPaused = function () { var state = this._readableState; return state[kPaused] === true || state.flowing === false; };
Readable.prototype.setEncoding = function (enc) {
  var SD = internal.require('string_decoder').StringDecoder, decoder = new SD(enc), state = this._readableState, content = '';
  state.decoder = decoder; state.encoding = decoder.encoding;
  for (var i = 0; i < state.buffer.length; i++) content += decoder.write(state.buffer[i]);
  state.buffer = [];
  if (content !== '') state.buffer.push(content);
  state.length = content.length;
  return this;
};
function computeNewHighWaterMark(n) {
  if (n > 0x40000000) throw coded(RangeError, 'ERR_OUT_OF_RANGE', 'The value of "size" is out of range. It must be <= 1GiB. Received ' + n);
  n--; n |= n >>> 1; n |= n >>> 2; n |= n >>> 4; n |= n >>> 8; n |= n >>> 16; n++;
  return n;
}
function howMuchToRead(n, state) {
  if (n <= 0 || (state.length === 0 && state.ended)) return 0;
  if (state.objectMode) return 1;
  if (n !== n) return state.flowing && state.length ? state.buffer[0].length : state.length;
  if (n <= state.length) return n;
  return state.ended ? state.length : 0;
}
Readable.prototype.read = function (n) {
  if (n === undefined) n = NaN; else if (!Number.isInteger(n)) n = parseInt(n, 10);
  var state = this._readableState, nOrig = n;
  if (n > state.highWaterMark) state.highWaterMark = computeNewHighWaterMark(n);
  if (n !== 0) state.emittedReadable = false;
  if (n === 0 && state.needReadable && ((state.highWaterMark !== 0 ? state.length >= state.highWaterMark : state.length > 0) || state.ended)) {
    if (state.length === 0 && state.ended) endReadable(this); else emitReadable(this);
    return null;
  }
  n = howMuchToRead(n, state);
  if (n === 0 && state.ended) { if (state.length === 0) endReadable(this); return null; }
  var doRead = state.needReadable;
  if (state.length === 0 || state.length - n < state.highWaterMark) doRead = true;
  if (state.ended || state.reading || state.destroyed || state.errored || !state.constructed) doRead = false;
  else if (doRead) {
    state.reading = true; state.sync = true;
    if (state.length === 0) state.needReadable = true;
    try { this._read(state.highWaterMark); } catch (err) { errorOrDestroy(this, err); }
    state.sync = false;
    if (!state.reading) n = howMuchToRead(nOrig, state);
  }
  var ret = n > 0 ? fromList(n, state) : null;
  if (ret === null) { state.needReadable = state.length <= state.highWaterMark; n = 0; }
  else { state.length -= n; clearAwait(state); }
  if (state.length === 0) {
    if (!state.ended) state.needReadable = true;
    if (nOrig !== n && state.ended) endReadable(this);
  }
  if (ret !== null && !state.errorEmitted && !state.closeEmitted) { state.dataEmitted = true; this.emit('data', ret); }
  return ret;
};
function onEofChunk(stream, state) {
  if (state.ended) return;
  if (state.decoder) { var chunk = state.decoder.end(); if (chunk && chunk.length) { state.buffer.push(chunk); state.length += state.objectMode ? 1 : chunk.length; } }
  state.ended = true;
  if (state.sync) emitReadable(stream);
  else { state.needReadable = false; state.emittedReadable = true; emitReadable_(stream); }
}
function emitReadable(stream) {
  var state = stream._readableState;
  state.needReadable = false;
  if (!state.emittedReadable) { state.emittedReadable = true; nextTick(emitReadable_, stream); }
}
function emitReadable_(stream) {
  var state = stream._readableState;
  if (!state.destroyed && !state.errored && (state.length || state.ended)) { stream.emit('readable'); state.emittedReadable = false; }
  state.needReadable = !state.flowing && !state.ended && state.length <= state.highWaterMark;
  flow(stream);
}
function maybeReadMore(stream, state) { if (!state.readingMore && state.constructed) { state.readingMore = true; nextTick(maybeReadMore_, stream, state); } }
function maybeReadMore_(stream, state) {
  while (!state.reading && !state.ended && (state.length < state.highWaterMark || (state.flowing && state.length === 0))) {
    var len = state.length;
    stream.read(0);
    if (len === state.length) break;
  }
  state.readingMore = false;
}
Readable.prototype._read = function () { throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The _read() method is not implemented'); };
Readable.prototype.pipe = function (dest, pipeOpts) {
  var src = this, state = this._readableState;
  if (state.pipes.length === 1 && !state.multiAwaitDrain) { state.multiAwaitDrain = true; state.awaitDrainWriters = new Set(state.awaitDrainWriters ? [state.awaitDrainWriters] : []); }
  state.pipes.push(dest);
  var doEnd = !pipeOpts || pipeOpts.end !== false, endFn = doEnd ? onend : unpipe;
  if (state.endEmitted) nextTick(endFn); else src.once('end', endFn);
  dest.on('unpipe', onunpipe);
  function onunpipe(readable, unpipeInfo) { if (readable === src && unpipeInfo && unpipeInfo.hasUnpiped === false) { unpipeInfo.hasUnpiped = true; cleanup(); } }
  function onend() { dest.end(); }
  var ondrain, cleanedUp = false;
  function cleanup() {
    dest.removeListener('close', onclose); dest.removeListener('finish', onfinish);
    if (ondrain) dest.removeListener('drain', ondrain);
    dest.removeListener('error', onerror); dest.removeListener('unpipe', onunpipe);
    src.removeListener('end', onend); src.removeListener('end', unpipe); src.removeListener('data', ondata);
    cleanedUp = true;
    if (ondrain && state.awaitDrainWriters && (!dest._writableState || dest._writableState.needDrain)) ondrain();
  }
  function pause() {
    if (!cleanedUp) {
      if (state.pipes.length === 1 && state.pipes[0] === dest) { state.awaitDrainWriters = dest; state.multiAwaitDrain = false; }
      else if (state.pipes.length > 1 && state.pipes.indexOf(dest) >= 0) state.awaitDrainWriters.add(dest);
      src.pause();
    }
    if (!ondrain) { ondrain = pipeOnDrain(src, dest); dest.on('drain', ondrain); }
  }
  src.on('data', ondata);
  function ondata(chunk) { if (dest.write(chunk) === false) pause(); }
  function onerror(er) {
    unpipe(); dest.removeListener('error', onerror);
    if (dest.listenerCount('error') === 0) { var s = dest._writableState || dest._readableState; if (s && !s.errorEmitted) errorOrDestroy(dest, er); else dest.emit('error', er); }
  }
  dest.prependListener('error', onerror);
  function onclose() { dest.removeListener('finish', onfinish); unpipe(); }
  dest.once('close', onclose);
  function onfinish() { dest.removeListener('close', onclose); unpipe(); }
  dest.once('finish', onfinish);
  function unpipe() { src.unpipe(dest); }
  dest.emit('pipe', src);
  if (dest.writableNeedDrain === true) pause(); else if (!state.flowing) src.resume();
  return dest;
};
function pipeOnDrain(src, dest) {
  return function pipeOnDrainFunctionResult() {
    var state = src._readableState;
    if (state.awaitDrainWriters === dest) state.awaitDrainWriters = null; else if (state.multiAwaitDrain) state.awaitDrainWriters.delete(dest);
    if ((!state.awaitDrainWriters || state.awaitDrainWriters.size === 0) && src.listenerCount('data')) src.resume();
  };
}
Readable.prototype.unpipe = function (dest) {
  var state = this._readableState;
  if (state.pipes.length === 0) return this;
  if (!dest) { var dests = state.pipes; state.pipes = []; this.pause(); for (var i = 0; i < dests.length; i++) dests[i].emit('unpipe', this, { hasUnpiped: false }); return this; }
  var index = state.pipes.indexOf(dest);
  if (index === -1) return this;
  state.pipes.splice(index, 1);
  if (state.pipes.length === 0) this.pause();
  dest.emit('unpipe', this, { hasUnpiped: false });
  return this;
};
Readable.prototype.on = function (ev, fn) {
  var res = Stream.prototype.on.call(this, ev, fn), state = this._readableState;
  if (ev === 'data') { state.readableListening = this.listenerCount('readable') > 0; if (state.flowing !== false) this.resume(); }
  else if (ev === 'readable' && !state.endEmitted && !state.readableListening) {
    state.readableListening = state.needReadable = true; state.flowing = false; state.emittedReadable = false;
    if (state.length) emitReadable(this); else if (!state.reading) nextTick(nReadingNextTick, this);
  }
  return res;
};
Readable.prototype.addListener = Readable.prototype.on;
Readable.prototype.removeListener = function (ev, fn) {
  var res = Stream.prototype.removeListener.call(this, ev, fn);
  if (ev === 'readable') nextTick(updateReadableListening, this);
  return res;
};
Readable.prototype.off = Readable.prototype.removeListener;
Readable.prototype.removeAllListeners = function (ev) {
  var res = Stream.prototype.removeAllListeners.apply(this, arguments);
  if (ev === 'readable' || ev === undefined) nextTick(updateReadableListening, this);
  return res;
};
function updateReadableListening(self) {
  var state = self._readableState;
  state.readableListening = self.listenerCount('readable') > 0;
  if (state.resumeScheduled && state[kPaused] === false) state.flowing = true;
  else if (self.listenerCount('data') > 0) self.resume();
  else if (!state.readableListening) state.flowing = null;
}
function nReadingNextTick(self) { self.read(0); }
Readable.prototype.resume = function () {
  var state = this._readableState;
  if (!state.flowing) { state.flowing = !state.readableListening; if (!state.resumeScheduled) { state.resumeScheduled = true; nextTick(resume_, this, state); } }
  state[kPaused] = false;
  return this;
};
function resume_(stream, state) {
  if (!state.reading) stream.read(0);
  state.resumeScheduled = false;
  stream.emit('resume');
  flow(stream);
  if (state.flowing && !state.reading) stream.read(0);
}
Readable.prototype.pause = function () {
  if (this._readableState.flowing !== false) { this._readableState.flowing = false; this.emit('pause'); }
  this._readableState[kPaused] = true;
  return this;
};
function flow(stream) { var state = stream._readableState; while (state.flowing && stream.read() !== null); }
function fromList(n, state) {
  if (state.length === 0) return null;
  var ret, list = state.buffer;
  if (state.objectMode) return list.shift();
  if (!n || n >= state.length) {
    ret = state.decoder ? list.join('') : list.length === 1 ? list[0] : Buffer.concat(list, state.length);
    state.buffer = [];
    return ret;
  }
  if (n < list[0].length) { ret = list[0].slice(0, n); list[0] = list[0].slice(n); return ret; }
  if (n === list[0].length) return list.shift();
  var parts = [], left = n;
  while (left > 0) {
    var head = list[0];
    if (head.length <= left) { parts.push(head); left -= head.length; list.shift(); }
    else { parts.push(head.slice(0, left)); list[0] = head.slice(left); left = 0; }
  }
  return state.decoder ? parts.join('') : Buffer.concat(parts, n);
}
function endReadable(stream) {
  var state = stream._readableState;
  if (!state.endEmitted) { state.ended = true; nextTick(endReadableNT, state, stream); }
}
function endReadableNT(state, stream) {
  if (!state.errored && !state.closeEmitted && !state.endEmitted && state.length === 0) {
    state.endEmitted = true;
    stream.emit('end');
    if (stream.writable && stream.allowHalfOpen === false) nextTick(endWritableNT, stream);
    else if (state.autoDestroy) { var w = stream._writableState; if (!w || (w.autoDestroy && (w.finished || w.writable === false))) stream.destroy(); }
  }
}
function endWritableNT(stream) { if (stream.writable && !stream.writableEnded && !stream.destroyed) stream.end(); }
Readable.prototype.wrap = function (stream) {
  var self = this, paused = false;
  stream.on('data', function (chunk) { if (!self.push(chunk) && stream.pause) { paused = true; stream.pause(); } });
  stream.on('end', function () { self.push(null); });
  stream.on('error', function (err) { errorOrDestroy(self, err); });
  stream.on('close', function () { self.destroy(); });
  stream.on('destroy', function () { self.destroy(); });
  this._read = function () { if (paused && stream.resume) { paused = false; stream.resume(); } };
  Object.keys(stream).forEach(function (k) { if (self[k] === undefined && typeof stream[k] === 'function') self[k] = stream[k].bind(stream); });
  return this;
};
function aggregate(a, b) { if (a && b && a !== b) { var e = new AggregateError([b, a], b.message); e.code = b.code; return e; } return a || b; }
async function* createAsyncIterator(stream, options) {
  var callback = nop, error;
  function next(resolve) { if (this === stream) { callback(); callback = nop; } else callback = resolve; }
  stream.on('readable', next);
  var cleanup = eos(stream, { writable: false }, function (err) { error = err ? aggregate(error, err) : null; callback(); callback = nop; });
  try {
    while (true) {
      var chunk = stream.destroyed ? null : stream.read();
      if (chunk !== null) yield chunk;
      else if (error) throw error;
      else if (error === null) return;
      else await new Promise(next);
    }
  } catch (err) { error = aggregate(error, err); throw error; }
  finally {
    if ((error || !options || options.destroyOnReturn !== false) && (error === undefined || stream._readableState.autoDestroy)) destroyer(stream, null);
    else { stream.off('readable', next); cleanup(); }
  }
}
Readable.prototype[Symbol.asyncIterator] = function () { return createAsyncIterator(this); };
Readable.prototype.iterator = function (options) { if (options !== undefined && (options === null || typeof options !== 'object')) throw invalidType('options', 'of type object', options); return createAsyncIterator(this, options); };
function getter(proto, name, get, set) { Object.defineProperty(proto, name, { enumerable: false, configurable: true, get: get, set: set }); }
getter(Readable.prototype, 'readable', function () { var r = this._readableState; return !!r && r.readable !== false && !r.destroyed && !r.errorEmitted && !r.endEmitted; }, function (v) { if (this._readableState) this._readableState.readable = !!v; });
getter(Readable.prototype, 'readableDidRead', function () { return this._readableState.dataEmitted; });
getter(Readable.prototype, 'readableAborted', function () { var r = this._readableState; return !!(r.readable !== false && (r.destroyed || r.errored) && !r.endEmitted); });
getter(Readable.prototype, 'readableHighWaterMark', function () { return this._readableState.highWaterMark; });
getter(Readable.prototype, 'readableBuffer', function () { return this._readableState && this._readableState.buffer; });
getter(Readable.prototype, 'readableFlowing', function () { return this._readableState.flowing; }, function (v) { if (this._readableState) this._readableState.flowing = v; });
getter(Readable.prototype, 'readableLength', function () { return this._readableState.length; });
getter(Readable.prototype, 'readableObjectMode', function () { return this._readableState ? this._readableState.objectMode : false; });
getter(Readable.prototype, 'readableEncoding', function () { return this._readableState ? this._readableState.encoding : null; });
getter(Readable.prototype, 'errored', function () { return this._readableState ? this._readableState.errored : null; });
getter(Readable.prototype, 'closed', function () { return this._readableState ? this._readableState.closed : false; });
getter(Readable.prototype, 'destroyed', function () { return this._readableState ? this._readableState.destroyed : false; }, function (v) { if (this._readableState) this._readableState.destroyed = v; });
getter(Readable.prototype, 'readableEnded', function () { return this._readableState ? this._readableState.endEmitted : false; });
Readable.from = function (iterable, opts) {
  var iterator, isAsync, readable;
  if (typeof iterable === 'string' || iterable instanceof Buffer) {
    return new Readable(Object.assign({ objectMode: true }, opts, { read: function () { this.push(iterable); this.push(null); } }));
  }
  if (iterable && iterable[Symbol.asyncIterator]) { isAsync = true; iterator = iterable[Symbol.asyncIterator](); }
  else if (iterable && iterable[Symbol.iterator]) { isAsync = false; iterator = iterable[Symbol.iterator](); }
  else throw invalidType('iterable', 'an instance of Iterable', iterable);
  readable = new Readable(Object.assign({ objectMode: true, highWaterMark: 1 }, opts));
  var reading = false;
  readable._read = function () { if (!reading) { reading = true; next(); } };
  readable._destroy = function (error, cb) { close(error).then(function () { nextTick(cb, error); }, function (e) { nextTick(cb, e || error); }); };
  async function close(error) {
    var hadError = error !== undefined && error !== null, hasThrow = typeof iterator.throw === 'function';
    if (hadError && hasThrow) { var r = await iterator.throw(error); await r.value; if (r.done) return; }
    if (typeof iterator.return === 'function') { var r2 = await iterator.return(); await r2.value; }
  }
  async function next() {
    for (;;) {
      try {
        var step = isAsync ? await iterator.next() : iterator.next(), value = step.value, done = step.done;
        if (done) readable.push(null);
        else {
          var res = value && typeof value.then === 'function' ? await value : value;
          if (res === null) { reading = false; throw coded(TypeError, 'ERR_STREAM_NULL_VALUES', 'May not write null values to stream'); }
          else if (readable.push(res)) continue;
          else reading = false;
        }
      } catch (err) { readable.destroy(err); }
      break;
    }
  }
  return readable;
};

// ---- Writable
function WritableState(options, stream, isDuplex) {
  if (typeof isDuplex !== 'boolean') isDuplex = stream instanceof Duplex;
  this.objectMode = !!(options && options.objectMode);
  if (isDuplex) this.objectMode = this.objectMode || !!(options && options.writableObjectMode);
  this.highWaterMark = options ? highWaterMarkOf(this, options, 'writableHighWaterMark', isDuplex) : getDefaultHighWaterMark(false);
  this.finalCalled = false; this.needDrain = false; this.ending = false; this.ended = false; this.finished = false; this.destroyed = false;
  this.decodeStrings = !(options && options.decodeStrings === false);
  this.defaultEncoding = (options && options.defaultEncoding) || 'utf8';
  this.length = 0; this.writing = false; this.corked = 0; this.sync = true; this.bufferProcessing = false;
  this.onwrite = onwrite.bind(undefined, stream);
  this.writecb = null; this.writelen = 0; this.afterWriteTickInfo = null;
  this.buffered = []; this.bufferedIndex = 0; this.allBuffers = true; this.allNoop = true;
  this.pendingcb = 0; this.constructed = true; this.prefinished = false; this.errorEmitted = false;
  this.emitClose = !options || options.emitClose !== false; this.autoDestroy = !options || options.autoDestroy !== false;
  this.errored = null; this.closed = false; this.closeEmitted = false; this[kOnFinished] = [];
}
WritableState.prototype.getBuffer = function () { return this.buffered.slice(this.bufferedIndex); };
Object.defineProperty(WritableState.prototype, 'bufferedRequestCount', { get: function () { return this.buffered.length - this.bufferedIndex; } });
function resetBuffer(state) { state.buffered = []; state.bufferedIndex = 0; state.allBuffers = true; state.allNoop = true; }
function Writable(options) {
  var isDuplex = this instanceof Duplex, self = this;
  if (!isDuplex && !Function.prototype[Symbol.hasInstance].call(Writable, this)) return new Writable(options);
  this._writableState = new WritableState(options, this, isDuplex);
  if (options) {
    if (typeof options.write === 'function') this._write = options.write;
    if (typeof options.writev === 'function') this._writev = options.writev;
    if (typeof options.destroy === 'function') this._destroy = options.destroy;
    if (typeof options.final === 'function') this._final = options.final;
    if (typeof options.construct === 'function') this._construct = options.construct;
    if (options.signal) addAbortSignal(options.signal, this);
  }
  Stream.call(this, options);
  construct(this, function () { var state = self._writableState; if (!state.writing) clearBuffer(self, state); finishMaybe(self, state); });
}
Object.setPrototypeOf(Writable.prototype, Stream.prototype); Object.setPrototypeOf(Writable, Stream);
Object.defineProperty(Writable, Symbol.hasInstance, { value: function (object) {
  if (Function.prototype[Symbol.hasInstance].call(this, object)) return true;
  if (this !== Writable) return false;
  return !!object && object._writableState instanceof WritableState;
} });
Writable.WritableState = WritableState;
Writable.prototype.pipe = function () { errorOrDestroy(this, coded(Error, 'ERR_STREAM_CANNOT_PIPE', 'Cannot pipe, not readable')); };
function writeChunk(stream, chunk, encoding, cb) {
  var state = stream._writableState;
  if (typeof encoding === 'function') { cb = encoding; encoding = state.defaultEncoding; }
  else {
    if (!encoding) encoding = state.defaultEncoding;
    else if (encoding !== 'buffer' && !Buffer.isEncoding(encoding)) throw coded(TypeError, 'ERR_UNKNOWN_ENCODING', 'Unknown encoding: ' + encoding);
    if (typeof cb !== 'function') cb = nop;
  }
  if (chunk === null) throw coded(TypeError, 'ERR_STREAM_NULL_VALUES', 'May not write null values to stream');
  if (!state.objectMode) {
    if (typeof chunk === 'string') { if (state.decodeStrings !== false) { chunk = Buffer.from(chunk, encoding); encoding = 'buffer'; } }
    else if (chunk instanceof Buffer) encoding = 'buffer';
    else if (ArrayBuffer.isView(chunk)) { chunk = toBuffer(chunk); encoding = 'buffer'; }
    else throw invalidType('chunk', 'of type string or an instance of Buffer, TypedArray, or DataView', chunk);
  }
  var err;
  if (state.ending) err = coded(Error, 'ERR_STREAM_WRITE_AFTER_END', 'write after end');
  else if (state.destroyed) err = destroyedError('write');
  if (err) { nextTick(cb, err); errorOrDestroy(stream, err, true); return err; }
  state.pendingcb++;
  return writeOrBuffer(stream, state, chunk, encoding, cb);
}
Writable.prototype.write = function (chunk, encoding, cb) { return writeChunk(this, chunk, encoding, cb) === true; };
Writable.prototype.cork = function () { this._writableState.corked++; };
Writable.prototype.uncork = function () { var state = this._writableState; if (state.corked) { state.corked--; if (!state.writing) clearBuffer(this, state); } };
Writable.prototype.setDefaultEncoding = function (encoding) {
  if (typeof encoding === 'string') encoding = encoding.toLowerCase();
  if (!Buffer.isEncoding(encoding)) throw coded(TypeError, 'ERR_UNKNOWN_ENCODING', 'Unknown encoding: ' + encoding);
  this._writableState.defaultEncoding = encoding;
  return this;
};
function writeOrBuffer(stream, state, chunk, encoding, callback) {
  var len = state.objectMode ? 1 : chunk.length;
  state.length += len;
  var ret = state.length < state.highWaterMark;
  if (!ret) state.needDrain = true;
  if (state.writing || state.corked || state.errored || !state.constructed) {
    state.buffered.push({ chunk: chunk, encoding: encoding, callback: callback });
    if (state.allBuffers && encoding !== 'buffer') state.allBuffers = false;
    if (state.allNoop && callback !== nop) state.allNoop = false;
  } else {
    state.writelen = len; state.writecb = callback; state.writing = true; state.sync = true;
    stream._write(chunk, encoding, state.onwrite);
    state.sync = false;
  }
  return ret && !state.errored && !state.destroyed;
}
function doWrite(stream, state, writev, len, chunk, encoding, cb) {
  state.writelen = len; state.writecb = cb; state.writing = true; state.sync = true;
  if (state.destroyed) state.onwrite(destroyedError('write'));
  else if (writev) stream._writev(chunk, state.onwrite);
  else stream._write(chunk, encoding, state.onwrite);
  state.sync = false;
}
function onwriteError(stream, state, er, cb) { --state.pendingcb; cb(er); errorBuffer(state); errorOrDestroy(stream, er); }
function onwrite(stream, er) {
  var state = stream._writableState, sync = state.sync, cb = state.writecb;
  if (typeof cb !== 'function') { errorOrDestroy(stream, multiple()); return; }
  state.writing = false; state.writecb = null; state.length -= state.writelen; state.writelen = 0;
  if (er) {
    void er.stack;
    if (!state.errored) state.errored = er;
    if (stream._readableState && !stream._readableState.errored) stream._readableState.errored = er;
    if (sync) nextTick(onwriteError, stream, state, er, cb); else onwriteError(stream, state, er, cb);
  } else {
    if (state.buffered.length > state.bufferedIndex) clearBuffer(stream, state);
    if (sync) {
      if (state.afterWriteTickInfo !== null && state.afterWriteTickInfo.cb === cb) state.afterWriteTickInfo.count++;
      else { state.afterWriteTickInfo = { count: 1, cb: cb, stream: stream, state: state }; nextTick(afterWriteTick, state.afterWriteTickInfo); }
    } else afterWrite(stream, state, 1, cb);
  }
}
function afterWriteTick(info) { info.state.afterWriteTickInfo = null; afterWrite(info.stream, info.state, info.count, info.cb); }
function afterWrite(stream, state, count, cb) {
  if (!state.ending && !stream.destroyed && state.length === 0 && state.needDrain) { state.needDrain = false; stream.emit('drain'); }
  while (count-- > 0) { state.pendingcb--; cb(null); }
  if (state.destroyed) errorBuffer(state);
  finishMaybe(stream, state);
}
function errorBuffer(state) {
  if (state.writing) return;
  for (var n = state.bufferedIndex; n < state.buffered.length; ++n) {
    var item = state.buffered[n];
    state.length -= state.objectMode ? 1 : item.chunk.length;
    item.callback(state.errored || destroyedError('write'));
  }
  var cbs = state[kOnFinished].splice(0);
  for (var i = 0; i < cbs.length; i++) cbs[i](state.errored || destroyedError('end'));
  resetBuffer(state);
}
function clearBuffer(stream, state) {
  if (state.corked || state.bufferProcessing || state.destroyed || !state.constructed) return;
  var buffered = state.buffered, bufferedLength = buffered.length - state.bufferedIndex;
  if (!bufferedLength) return;
  var i = state.bufferedIndex;
  state.bufferProcessing = true;
  if (bufferedLength > 1 && stream._writev) {
    state.pendingcb -= bufferedLength - 1;
    var start = i, callback = state.allNoop ? nop : function (err) { for (var n = start; n < buffered.length; ++n) buffered[n].callback(err); };
    var chunks = state.allNoop && i === 0 ? buffered : buffered.slice(i);
    chunks.allBuffers = state.allBuffers;
    doWrite(stream, state, true, state.length, chunks, '', callback);
    resetBuffer(state);
  } else {
    do {
      var item = buffered[i];
      buffered[i++] = null;
      doWrite(stream, state, false, state.objectMode ? 1 : item.chunk.length, item.chunk, item.encoding, item.callback);
    } while (i < buffered.length && !state.writing);
    if (i === buffered.length) resetBuffer(state);
    else if (i > 256) { buffered.splice(0, i); state.bufferedIndex = 0; }
    else state.bufferedIndex = i;
  }
  state.bufferProcessing = false;
}
Writable.prototype._write = function (chunk, encoding, cb) {
  if (this._writev) this._writev([{ chunk: chunk, encoding: encoding }], cb);
  else throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The _write() method is not implemented');
};
Writable.prototype._writev = null;
Writable.prototype.end = function (chunk, encoding, cb) {
  var state = this._writableState, err;
  if (typeof chunk === 'function') { cb = chunk; chunk = null; encoding = null; }
  else if (typeof encoding === 'function') { cb = encoding; encoding = null; }
  if (chunk !== null && chunk !== undefined) { var ret = writeChunk(this, chunk, encoding); if (ret instanceof Error) err = ret; }
  if (state.corked) { state.corked = 1; this.uncork(); }
  if (err) { /* told by the write */ }
  else if (!state.errored && !state.ending) { state.ending = true; finishMaybe(this, state, true); state.ended = true; }
  else if (state.finished) err = coded(Error, 'ERR_STREAM_ALREADY_FINISHED', 'Cannot call end after a stream was finished');
  else if (state.destroyed) err = destroyedError('end');
  if (typeof cb === 'function') { if (err || state.finished) nextTick(cb, err); else state[kOnFinished].push(cb); }
  return this;
};
function needFinish(state) {
  return state.ending && !state.destroyed && state.constructed && state.length === 0 && !state.errored && state.buffered.length === 0 && !state.finished && !state.writing && !state.errorEmitted && !state.closeEmitted;
}
function callFinal(stream, state) {
  var called = false;
  function onFinish(err) {
    if (called) { errorOrDestroy(stream, err != null ? err : multiple()); return; }
    called = true;
    state.pendingcb--;
    if (err) { var cbs = state[kOnFinished].splice(0); for (var i = 0; i < cbs.length; i++) cbs[i](err); errorOrDestroy(stream, err, state.sync); }
    else if (needFinish(state)) { state.prefinished = true; stream.emit('prefinish'); state.pendingcb++; nextTick(finish, stream, state); }
  }
  state.sync = true; state.pendingcb++;
  try { stream._final(onFinish); } catch (err) { onFinish(err); }
  state.sync = false;
}
function prefinish(stream, state) {
  if (!state.prefinished && !state.finalCalled) {
    if (typeof stream._final === 'function' && !state.destroyed) { state.finalCalled = true; callFinal(stream, state); }
    else { state.prefinished = true; stream.emit('prefinish'); }
  }
}
function finishMaybe(stream, state, sync) {
  if (!needFinish(state)) return;
  prefinish(stream, state);
  if (state.pendingcb === 0) {
    if (sync) { state.pendingcb++; nextTick(function (stream, state) { if (needFinish(state)) finish(stream, state); else state.pendingcb--; }, stream, state); }
    else if (needFinish(state)) { state.pendingcb++; finish(stream, state); }
  }
}
function finish(stream, state) {
  state.pendingcb--; state.finished = true;
  var cbs = state[kOnFinished].splice(0);
  for (var i = 0; i < cbs.length; i++) cbs[i](null);
  stream.emit('finish');
  if (state.autoDestroy) { var r = stream._readableState; if (!r || (r.autoDestroy && (r.endEmitted || r.readable === false))) stream.destroy(); }
}
getter(Writable.prototype, 'closed', function () { return this._writableState ? this._writableState.closed : false; });
getter(Writable.prototype, 'destroyed', function () { return this._writableState ? this._writableState.destroyed : false; }, function (v) { if (this._writableState) this._writableState.destroyed = v; });
getter(Writable.prototype, 'writable', function () { var w = this._writableState; return !!w && w.writable !== false && !w.destroyed && !w.errored && !w.ending && !w.ended; }, function (v) { if (this._writableState) this._writableState.writable = !!v; });
getter(Writable.prototype, 'writableFinished', function () { return this._writableState ? this._writableState.finished : false; });
getter(Writable.prototype, 'writableObjectMode', function () { return this._writableState ? this._writableState.objectMode : false; });
getter(Writable.prototype, 'writableBuffer', function () { return this._writableState && this._writableState.getBuffer(); });
getter(Writable.prototype, 'writableEnded', function () { return this._writableState ? this._writableState.ending : false; });
getter(Writable.prototype, 'writableNeedDrain', function () { var w = this._writableState; if (!w) return false; return !w.destroyed && !w.ending && w.needDrain; });
getter(Writable.prototype, 'writableHighWaterMark', function () { return this._writableState && this._writableState.highWaterMark; });
getter(Writable.prototype, 'writableCorked', function () { return this._writableState ? this._writableState.corked : 0; });
getter(Writable.prototype, 'writableLength', function () { return this._writableState && this._writableState.length; });
getter(Writable.prototype, 'errored', function () { return this._writableState ? this._writableState.errored : null; });
getter(Writable.prototype, 'writableAborted', function () { var w = this._writableState; return !!(w.writable !== false && (w.destroyed || w.errored) && !w.finished); });
Writable.prototype.destroy = function (err, cb) {
  var state = this._writableState;
  if (!state.destroyed && (state.bufferedIndex < state.buffered.length || state[kOnFinished].length)) nextTick(errorBuffer, state);
  destroy.call(this, err, cb);
  return this;
};
Writable.prototype._undestroy = Readable.prototype._undestroy;
Writable.prototype._destroy = function (err, cb) { cb(err); };
Writable.prototype[EE.captureRejectionSymbol] = function (err) { this.destroy(err); };

// ---- Duplex, Transform, PassThrough
function Duplex(options) {
  if (!(this instanceof Duplex)) return new Duplex(options);
  Readable.call(this, options); Writable.call(this, options);
  this.allowHalfOpen = true;
  if (options) {
    this.allowHalfOpen = options.allowHalfOpen !== false;
    if (options.readable === false) { var r = this._readableState; r.readable = false; r.ended = true; r.endEmitted = true; }
    if (options.writable === false) { var w = this._writableState; w.writable = false; w.ending = true; w.ended = true; w.finished = true; }
  }
}
Object.setPrototypeOf(Duplex.prototype, Readable.prototype); Object.setPrototypeOf(Duplex, Readable);
Object.getOwnPropertyNames(Writable.prototype).forEach(function (name) {
  if (name === 'constructor' || Object.prototype.hasOwnProperty.call(Duplex.prototype, name)) return;
  if (Object.prototype.hasOwnProperty.call(Readable.prototype, name) && name !== 'pipe' && name !== 'destroy' && name !== 'destroyed' && name !== 'closed' && name !== 'errored') return;
  if (name === 'pipe' || name === '_undestroy') return;
  Object.defineProperty(Duplex.prototype, name, Object.getOwnPropertyDescriptor(Writable.prototype, name));
});
getter(Duplex.prototype, 'destroyed', function () { if (this._readableState === undefined || this._writableState === undefined) return false; return this._readableState.destroyed && this._writableState.destroyed; },
  function (v) { if (this._readableState && this._writableState) { this._readableState.destroyed = v; this._writableState.destroyed = v; } });
getter(Duplex.prototype, 'closed', function () { return !!(this._readableState && this._readableState.closed) && !!(this._writableState && this._writableState.closed); });
getter(Duplex.prototype, 'errored', function () { return (this._readableState && this._readableState.errored) || (this._writableState && this._writableState.errored) || null; });
Duplex.from = function (body) {
  if (body instanceof Duplex) return body;
  if (isReadableNodeStream(body) || isWritableNodeStream(body)) return duplexOf(isReadableNodeStream(body) ? body : null, isWritableNodeStream(body) ? body : null);
  if (body && (body.readable || body.writable) && !isNodeStream(body)) return duplexOf(body.readable || null, body.writable || null);
  if (isIterable(body)) { var r = Readable.from(body); return duplexOf(r, null); }
  if (body && typeof body.then === 'function') { var d = new Duplex({ objectMode: true, writable: false, read: function () {} }); body.then(function (v) { if (v != null) d.push(v); d.push(null); }, function (e) { d.destroy(e); }); return d; }
  throw invalidType('body', 'of type Stream, Iterable, AsyncIterable, Function, { readable, writable } pair, or Promise', body);
};
// One duplex of a readable and a writable.
function duplexOf(readable, writable) {
  var onfinish, ondrain, onreadable, d;
  d = new Duplex({ readableObjectMode: !!(readable && readable.readableObjectMode), writableObjectMode: !!(writable && writable.writableObjectMode), readable: !!readable, writable: !!writable,
    write: function (chunk, encoding, cb) { if (writable.write(chunk, encoding)) cb(); else ondrain = cb; },
    final: function (cb) { writable.end(); onfinish = cb; },
    read: function () { for (;;) { var chunk = readable.read(); if (chunk === null) { onreadable = true; return; } if (!d.push(chunk)) return; } },
    destroy: function (err, cb) { if (!err && onfinish) err = abortError(); onfinish = ondrain = null; if (readable) destroyer(readable, err); if (writable) destroyer(writable, err); cb(err); } });
  if (writable) {
    eos(writable, function (err) { if (err) d.destroy(err); else if (onfinish) { var f = onfinish; onfinish = null; f(); } });
    writable.on('drain', function () { if (ondrain) { var f = ondrain; ondrain = null; f(); } });
  }
  if (readable) {
    eos(readable, function (err) { if (err) d.destroy(err); });
    readable.on('readable', function () { if (onreadable) { onreadable = false; d._read(); } });
    readable.on('end', function () { d.push(null); });
  }
  return d;
}
function Transform(options) {
  if (!(this instanceof Transform)) return new Transform(options);
  var rhwm = options ? (options.highWaterMark != null ? options.highWaterMark : options.readableHighWaterMark) : null;
  if (rhwm === 0) options = Object.assign({}, options, { highWaterMark: null, readableHighWaterMark: rhwm, writableHighWaterMark: options.writableHighWaterMark || 0 });
  Duplex.call(this, options);
  this._readableState.sync = false;
  this[kCallback] = null;
  if (options) {
    if (typeof options.transform === 'function') this._transform = options.transform;
    if (typeof options.flush === 'function') this._flush = options.flush;
  }
  this.on('prefinish', transformPrefinish);
}
Object.setPrototypeOf(Transform.prototype, Duplex.prototype); Object.setPrototypeOf(Transform, Duplex);
function transformFinal(cb) {
  var self = this;
  if (typeof this._flush === 'function' && !this.destroyed) {
    this._flush(function (er, data) {
      if (er) { if (cb) cb(er); else self.destroy(er); return; }
      if (data != null) self.push(data);
      self.push(null);
      if (cb) cb();
    });
  } else { this.push(null); if (cb) cb(); }
}
function transformPrefinish() { if (this._final !== transformFinal) transformFinal.call(this); }
Transform.prototype._final = transformFinal;
Transform.prototype._transform = function () { throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The _transform() method is not implemented'); };
Transform.prototype._write = function (chunk, encoding, callback) {
  var self = this, rState = this._readableState, wState = this._writableState, length = rState.length;
  this._transform(chunk, encoding, function (err, val) {
    if (err) { callback(err); return; }
    if (val != null) self.push(val);
    if (wState.ended || length === rState.length || rState.length < rState.highWaterMark) callback(); else self[kCallback] = callback;
  });
};
Transform.prototype._read = function () { if (this[kCallback]) { var callback = this[kCallback]; this[kCallback] = null; callback(); } };
function PassThrough(options) { if (!(this instanceof PassThrough)) return new PassThrough(options); Transform.call(this, options); }
Object.setPrototypeOf(PassThrough.prototype, Transform.prototype); Object.setPrototypeOf(PassThrough, Transform);
PassThrough.prototype._transform = function (chunk, encoding, cb) { cb(null, chunk); };

// ---- finished (end of stream), pipeline, addAbortSignal
function once(fn) { var called = false; return function () { if (called) return; called = true; return fn.apply(this, arguments); }; }
function eos(stream, options, callback) {
  if (arguments.length === 2) { callback = options; options = {}; } else if (options == null) options = {};
  else if (typeof options !== 'object') throw invalidType('options', 'of type object', options);
  if (typeof callback !== 'function') throw invalidType('callback', 'of type function', callback);
  if (!isNodeStream(stream)) throw invalidType('stream', 'an instance of ReadableStream, WritableStream, or Stream', stream);
  callback = once(callback);
  var readable = options.readable != null ? options.readable : isReadableNodeStream(stream), writable = options.writable != null ? options.writable : isWritableNodeStream(stream);
  var wState = stream._writableState, rState = stream._readableState;
  function onlegacyfinish() { if (!stream.writable) onfinish(); }
  var emitsClose = willEmitClose(stream) && isReadableNodeStream(stream) === readable && isWritableNodeStream(stream) === writable;
  var writableFinished = isWritableFinished(stream, false), readableFinished = isReadableFinished(stream, false);
  function onfinish() {
    writableFinished = true;
    if (stream.destroyed) emitsClose = false;
    if (emitsClose && (!stream.readable || readable)) return;
    if (!readable || readableFinished) callback.call(stream);
  }
  function onend() {
    readableFinished = true;
    if (stream.destroyed) emitsClose = false;
    if (emitsClose && (!stream.writable || writable)) return;
    if (!writable || writableFinished) callback.call(stream);
  }
  function onerror(err) { callback.call(stream, err); }
  var closed = isClosed(stream);
  function onclose() {
    closed = true;
    var errored = (stream._writableState && stream._writableState.errored) || (stream._readableState && stream._readableState.errored) || stream.errored;
    if (errored && typeof errored !== 'boolean') return callback.call(stream, errored);
    if (readable && !readableFinished && isReadableNodeStream(stream, true) && !isReadableFinished(stream, false)) return callback.call(stream, premature());
    if (writable && !writableFinished && !isWritableFinished(stream, false)) return callback.call(stream, premature());
    callback.call(stream);
  }
  function onrequest() { stream.req.on('finish', onfinish); }
  var isRequest = stream.setHeader && typeof stream.abort === 'function';
  if (isRequest) { stream.on('complete', onfinish); if (!emitsClose) stream.on('abort', onclose); if (stream.req) onrequest(); else stream.on('request', onrequest); }
  else if (writable && !wState) { stream.on('end', onlegacyfinish); stream.on('close', onlegacyfinish); }
  if (!emitsClose && typeof stream.aborted === 'boolean') stream.on('aborted', onclose);
  stream.on('end', onend); stream.on('finish', onfinish);
  if (options.error !== false) stream.on('error', onerror);
  stream.on('close', onclose);
  if (closed) nextTick(onclose);
  else if ((wState && wState.errorEmitted) || (rState && rState.errorEmitted)) { if (!emitsClose) nextTick(onclose); }
  else if (!readable && (!emitsClose || isReadable(stream)) && (writableFinished || isWritable(stream) === false)) nextTick(onclose);
  else if (!writable && (!emitsClose || isWritable(stream)) && (readableFinished || isReadable(stream) === false)) nextTick(onclose);
  else if (rState && stream.req && stream.aborted) nextTick(onclose);
  function cleanup() {
    callback = nop;
    stream.removeListener('aborted', onclose); stream.removeListener('complete', onfinish); stream.removeListener('abort', onclose); stream.removeListener('request', onrequest);
    if (stream.req) stream.req.removeListener('finish', onfinish);
    stream.removeListener('end', onlegacyfinish); stream.removeListener('close', onlegacyfinish); stream.removeListener('finish', onfinish); stream.removeListener('end', onend);
    stream.removeListener('error', onerror); stream.removeListener('close', onclose);
  }
  if (options.signal && !closed) {
    var signal = options.signal, original = callback;
    var abort = function () { var cb = callback; cleanup(); cb.call(stream, abortError(signal)); };
    if (signal.aborted) nextTick(abort);
    else { callback = once(function () { signal.removeEventListener('abort', abort); original.apply(stream, arguments); }); signal.addEventListener('abort', abort); }
  }
  return cleanup;
}
function finishedPromise(stream, opts) {
  return new Promise(function (resolve, reject) { eos(stream, opts, function (err) { if (err) reject(err); else resolve(); }); });
}
function addAbortSignal(signal, stream) {
  if (!signal || typeof signal !== 'object' || !('aborted' in signal)) throw invalidType('signal', 'an instance of AbortSignal', signal);
  if (!isNodeStream(stream)) throw invalidType('stream', 'an instance of ReadableStream, WritableStream, or Stream', stream);
  function onAbort() { stream.destroy(abortError(signal)); }
  if (signal.aborted) onAbort();
  else { signal.addEventListener('abort', onAbort); eos(stream, function () { signal.removeEventListener('abort', onAbort); }); }
  return stream;
}
function pipelineDestroyer(stream, reading, writing) {
  var finished = false;
  stream.on('close', function () { finished = true; });
  eos(stream, { readable: reading, writable: writing }, function (err) { finished = !err; });
  return function (err) { if (finished) return; finished = true; destroyer(stream, err || destroyedError('pipe')); };
}
function pipelineImpl(streams, callback, opts) {
  if (streams.length === 1 && Array.isArray(streams[0])) streams = streams[0];
  if (streams.length < 2) throw coded(TypeError, 'ERR_MISSING_ARGS', 'The "streams" argument must be specified');
  var error, value, destroys = [], finishCount = 0, signal = opts && opts.signal, end = !opts || opts.end !== false;
  function abort() { finishImpl(abortError(signal)); }
  if (signal) signal.addEventListener('abort', abort);
  function finish(err) { finishImpl(err, --finishCount === 0); }
  function finishImpl(err, final) {
    if (err && (!error || error.code === 'ERR_STREAM_PREMATURE_CLOSE')) error = err;
    if (!error && !final) return;
    while (destroys.length) destroys.shift()(error);
    if (signal) signal.removeEventListener('abort', abort);
    if (final) nextTick(callback, error, value);
  }
  var ret;
  for (var i = 0; i < streams.length; i++) (function (stream, i) {
    var reading = i < streams.length - 1, writing = i > 0, endThis = reading || end, isLast = i === streams.length - 1;
    if (isNodeStream(stream)) {
      if (endThis) destroys.push(pipelineDestroyer(stream, reading, writing));
      // An error of a stream in the middle that nobody listens for ends the pipeline.
      var onError = function (err) { if (err && err.name !== 'AbortError' && err.code !== 'ERR_STREAM_PREMATURE_CLOSE') finish(err); };
      stream.on('error', onError);
      if (isReadable(stream) && isLast) destroys.push(function () { stream.removeListener('error', onError); });
    }
    if (i === 0) {
      if (typeof stream === 'function') { ret = stream({ signal: signal }); if (!isIterable(ret)) throw coded(TypeError, 'ERR_INVALID_RETURN_VALUE', 'Expected Iterable, AsyncIterable or Stream to be returned from the "source" function'); }
      else if (isIterable(stream) || isReadableNodeStream(stream)) ret = stream;
      else ret = Duplex.from(stream);
    } else if (typeof stream === 'function') {
      ret = stream(isReadableNodeStream(ret) ? ret : Readable.from(ret), { signal: signal });
      if (reading) { if (!isIterable(ret)) throw coded(TypeError, 'ERR_INVALID_RETURN_VALUE', 'Expected AsyncIterable to be returned from the "transform[' + (i - 1) + ']" function'); }
      else {
        var pt = new PassThrough({ objectMode: true }), then = ret && ret.then;
        if (typeof then === 'function') { finishCount++; then.call(ret, function (val) { value = val; if (val != null) pt.write(val); if (endThis) pt.end(); nextTick(finish); }, function (err) { pt.destroy(err); nextTick(finish, err); }); }
        else if (isIterable(ret)) { finishCount++; pumpInto(ret, pt, finish, endThis); }
        else throw coded(TypeError, 'ERR_INVALID_RETURN_VALUE', 'Expected AsyncIterable or Promise to be returned from the "destination" function');
        ret = pt;
        destroys.push(pipelineDestroyer(ret, false, true));
      }
    } else if (isNodeStream(stream)) {
      if (isReadableNodeStream(ret)) { finishCount += 2; pipeTwo(ret, stream, finish, endThis); }
      else if (isIterable(ret)) { finishCount++; pumpInto(ret, stream, finish, endThis); }
      else throw invalidType('val', 'of type Readable, Iterable, AsyncIterable, ReadableStream, or TransformStream', ret);
      ret = stream;
    } else ret = Duplex.from(stream);
  })(streams[i], i);
  if (signal && signal.aborted) nextTick(abort);
  return ret;
}
function pipeTwo(src, dst, finish, end) {
  var ended = false;
  dst.on('close', function () { if (!ended) finish(premature()); });
  src.pipe(dst, { end: false });
  if (end) {
    var endFn = function () { ended = true; dst.end(); };
    if (isReadableFinished(src)) nextTick(endFn); else src.once('end', endFn);
  } else finish();
  eos(src, { readable: true, writable: false }, function (err) {
    var r = src._readableState;
    if (err && err.code === 'ERR_STREAM_PREMATURE_CLOSE' && r && r.ended && !r.errored && !r.errorEmitted) src.once('end', finish).once('error', finish);
    else finish(err);
  });
  eos(dst, { readable: false, writable: true }, finish);
}
async function pumpInto(iterable, writable, finish, end) {
  var error, onresolve = null;
  function resume(err) { if (err) error = err; if (onresolve) { var cb = onresolve; onresolve = null; cb(); } }
  function wait() { return new Promise(function (resolve, reject) { if (error) reject(error); else onresolve = function () { if (error) reject(error); else resolve(); }; }); }
  writable.on('drain', resume);
  var cleanup = eos(writable, { readable: false }, resume);
  try {
    if (writable.writableNeedDrain) await wait();
    for await (var chunk of iterable) if (!writable.write(chunk)) await wait();
    if (end) { writable.end(); await wait(); }
    finish();
  } catch (err) { finish(error !== err ? aggregate(error, err) : err); }
  finally { cleanup(); writable.off('drain', resume); }
}
function pipeline() {
  var streams = Array.prototype.slice.call(arguments), callback = streams.pop();
  if (typeof callback !== 'function') throw invalidType('streams[stream.length - 1]', 'of type function', callback);
  return pipelineImpl(streams, once(callback));
}
function pipelinePromise() {
  var streams = Array.prototype.slice.call(arguments);
  return new Promise(function (resolve, reject) {
    var last = streams[streams.length - 1], opts;
    if (last && typeof last === 'object' && !isNodeStream(last) && !isIterable(last)) opts = streams.pop();
    pipelineImpl(streams, function (err, value) { if (err) reject(err); else resolve(value); }, opts);
  });
}
function compose() {
  var streams = Array.prototype.slice.call(arguments);
  if (streams.length === 0) throw coded(TypeError, 'ERR_MISSING_ARGS', 'The "streams" argument must be specified');
  if (streams.length === 1) return Duplex.from(streams[0]);
  var head = streams[0], tail = pipelineImpl(streams, function (err) { if (err) d.destroy(err); }), d = duplexOf(isReadableNodeStream(tail) ? tail : null, isWritableNodeStream(head) ? head : null);
  return d;
}

Stream.Stream = Stream; Stream.Readable = Readable; Stream.Writable = Writable; Stream.Duplex = Duplex; Stream.Transform = Transform; Stream.PassThrough = PassThrough;
Stream.pipeline = pipeline; Stream.finished = eos; Stream.addAbortSignal = addAbortSignal; Stream.destroy = destroyer; Stream.compose = compose;
Stream.isDisturbed = isDisturbed; Stream.isErrored = isErrored; Stream.isDestroyed = function (stream) { return isDestroyed(stream) === true; };
// What is no stream, or has no such side, counts as usable: the answers of the original (2026-12-28), Node.js says null. A destroyed stream is not usable (the original says true).
Stream.isReadable = function (stream) { var r = isReadable(stream); return r === null ? !!stream : r; };
Stream.isWritable = function (stream) { var r = isWritable(stream); return r === null ? !!stream : r; };
Stream.getDefaultHighWaterMark = getDefaultHighWaterMark; Stream.setDefaultHighWaterMark = setDefaultHighWaterMark;
Stream.promises = { pipeline: pipelinePromise, finished: finishedPromise };
Stream._isUint8Array = isUint8; Stream._uint8ArrayToBuffer = toBuffer;
var promisify = internal.require('util').promisify;
if (promisify.custom) { Object.defineProperty(pipeline, promisify.custom, { enumerable: true, get: function () { return pipelinePromise; } }); Object.defineProperty(eos, promisify.custom, { enumerable: true, get: function () { return finishedPromise; } }); }
Object.defineProperty(eos, 'name', { value: 'eos' });
// For the other modules of the runtime.
Stream._internal = { errorOrDestroy: errorOrDestroy, isWritableFinished: isWritableFinished, isReadableFinished: isReadableFinished, abortError: abortError };
// The web forms: made when the web streams are asked for (webstreams.js).
Readable.fromWeb = function (rs, options) { return internal.require('jsnet_webstreams').readableFromWeb(rs, options); };
Readable.toWeb = function (readable, options) { return internal.require('jsnet_webstreams').readableToWeb(readable, options); };
Writable.fromWeb = function (ws, options) { return internal.require('jsnet_webstreams').writableFromWeb(ws, options); };
Writable.toWeb = function (writable) { return internal.require('jsnet_webstreams').writableToWeb(writable); };
// Seen on the original: the module is an object (Node's is the old Stream class itself).
var exported = {};
Object.getOwnPropertyNames(Stream).forEach(function (k) { if (k !== 'length' && k !== 'name' && k !== 'prototype' && k !== 'arguments' && k !== 'caller') exported[k] = Stream[k]; });
module.exports = exported;
