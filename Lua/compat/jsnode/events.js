// require('events'): EventEmitter as Node's, and the small classes that go with it here (DOMException, AbortController, AbortSignal, AbortError).
var defaultMax = 10;
function checkListener(fn) { if (typeof fn !== 'function') throw internal.invalidType('listener', 'of type function', fn); }
function EventEmitter(opts) { EventEmitter.init.call(this, opts); }
EventEmitter.prototype._events = undefined;
EventEmitter.prototype._eventsCount = 0;
EventEmitter.prototype._maxListeners = undefined;
EventEmitter.init = function () {
  if (this._events === undefined || this._events === Object.getPrototypeOf(this)._events) { this._events = Object.create(null); this._eventsCount = 0; }
  this._maxListeners = this._maxListeners || undefined;
  this._captureRejections = false;
};
function checkMax(n, name) {
  if (typeof n !== 'number' || n < 0 || n !== n) throw internal.outOfRange(name === 'setMaxListeners' ? 'n' : name, 'a non-negative number', n);
}
Object.defineProperty(EventEmitter, 'defaultMaxListeners', { enumerable: true, get: function () { return defaultMax; }, set: function (n) { checkMax(n, 'defaultMaxListeners'); defaultMax = n; } });
EventEmitter.prototype.setMaxListeners = function setMaxListeners(n) { checkMax(n, 'setMaxListeners'); this._maxListeners = n; return this; };
EventEmitter.prototype.getMaxListeners = function getMaxListeners() { return this._maxListeners === undefined ? defaultMax : this._maxListeners; };
EventEmitter.prototype.emit = function emit(type) {
  var args = Array.prototype.slice.call(arguments, 1), events = this._events, handler = events === undefined ? undefined : events[type];
  if (type === 'error' && handler === undefined) {
    var er = args[0];
    if (er instanceof Error) throw er;
    var err = new Error('Unhandled error.' + (args.length ? ' (' + String(er) + ')' : ''));      // no code: XXTouch 1.3.8, asked 2026-12-26
    err.context = er;
    throw err;
  }
  if (handler === undefined) return false;
  if (typeof handler === 'function') handler.apply(this, args);
  else { var list = handler.slice(); for (var i = 0; i < list.length; i++) list[i].apply(this, args); }
  return true;
};
function add(target, type, listener, prepend) {
  checkListener(listener);
  var events = target._events;
  if (events === undefined) { events = target._events = Object.create(null); target._eventsCount = 0; }
  else if (events.newListener !== undefined) { target.emit('newListener', type, listener.listener ? listener.listener : listener); events = target._events; }
  var existing = events[type];
  if (existing === undefined) { events[type] = listener; ++target._eventsCount; }
  else {
    if (typeof existing === 'function') existing = events[type] = prepend ? [listener, existing] : [existing, listener];
    else if (prepend) existing.unshift(listener); else existing.push(listener);
    var m = target.getMaxListeners();
    if (m > 0 && existing.length > m && !existing.warned) {
      existing.warned = true;
      internal.host.log('(node) MaxListenersExceededWarning: Possible EventEmitter memory leak detected. ' + existing.length + ' ' + String(type) + ' listeners added to ' + (target.constructor && target.constructor.name || 'EventEmitter') +
        '. MaxListeners is ' + m + '. Use emitter.setMaxListeners() to increase limit');
    }
  }
  return target;
}
EventEmitter.prototype.addListener = function addListener(type, listener) { return add(this, type, listener, false); };
EventEmitter.prototype.on = EventEmitter.prototype.addListener;
EventEmitter.prototype.prependListener = function prependListener(type, listener) { return add(this, type, listener, true); };
function onceWrap(target, type, listener) {
  var state = { fired: false, wrapFn: undefined, target: target, type: type, listener: listener };
  var wrapped = function () { if (!state.fired) { state.target.removeListener(state.type, state.wrapFn); state.fired = true; return state.listener.apply(state.target, arguments); } };
  wrapped.listener = listener; state.wrapFn = wrapped;
  return wrapped;
}
EventEmitter.prototype.once = function once(type, listener) { checkListener(listener); this.on(type, onceWrap(this, type, listener)); return this; };
EventEmitter.prototype.prependOnceListener = function prependOnceListener(type, listener) { checkListener(listener); this.prependListener(type, onceWrap(this, type, listener)); return this; };
EventEmitter.prototype.removeListener = function removeListener(type, listener) {
  checkListener(listener);
  var events = this._events;
  if (events === undefined) return this;
  var list = events[type];
  if (list === undefined) return this;
  if (list === listener || list.listener === listener) {
    if (--this._eventsCount === 0) this._events = Object.create(null);
    else { delete events[type]; }
    if (events.removeListener) this.emit('removeListener', type, list.listener || listener);
  } else if (typeof list !== 'function') {
    var position = -1;
    for (var i = list.length - 1; i >= 0; i--) if (list[i] === listener || list[i].listener === listener) { position = i; break; }
    if (position < 0) return this;
    if (position === 0) list.shift(); else list.splice(position, 1);
    if (list.length === 1) events[type] = list[0];
    if (events.removeListener !== undefined) this.emit('removeListener', type, listener);
  }
  return this;
};
EventEmitter.prototype.off = EventEmitter.prototype.removeListener;
EventEmitter.prototype.removeAllListeners = function removeAllListeners(type) {
  var events = this._events, self = this;
  if (events === undefined) return this;
  if (events.removeListener === undefined) {
    if (arguments.length === 0) { this._events = Object.create(null); this._eventsCount = 0; }
    else if (events[type] !== undefined) { if (--this._eventsCount === 0) this._events = Object.create(null); else delete events[type]; }
    return this;
  }
  if (arguments.length === 0) {
    Reflect.ownKeys(events).forEach(function (key) { if (key !== 'removeListener') self.removeAllListeners(key); });
    this.removeAllListeners('removeListener');
    this._events = Object.create(null); this._eventsCount = 0;
    return this;
  }
  var listeners = events[type];
  if (typeof listeners === 'function') this.removeListener(type, listeners);
  else if (listeners !== undefined) for (var i = listeners.length - 1; i >= 0; i--) this.removeListener(type, listeners[i]);
  return this;
};
function listenersOf(target, type, unwrap) {
  var events = target._events, l = events === undefined ? undefined : events[type];
  if (l === undefined) return [];
  if (typeof l === 'function') return unwrap ? [l.listener || l] : [l];
  return unwrap ? l.map(function (f) { return f.listener || f; }) : l.slice();
}
EventEmitter.prototype.listeners = function listeners(type) { return listenersOf(this, type, true); };
EventEmitter.prototype.rawListeners = function rawListeners(type) { return listenersOf(this, type, false); };
EventEmitter.prototype.listenerCount = function listenerCount(type, listener) {
  var l = this._events === undefined ? undefined : this._events[type];
  if (l === undefined) return 0;
  if (typeof l === 'function') return listener == null || l === listener || l.listener === listener ? 1 : 0;
  return listener == null ? l.length : l.filter(function (f) { return f === listener || f.listener === listener; }).length;
};
EventEmitter.prototype.eventNames = function eventNames() { return this._eventsCount > 0 ? Reflect.ownKeys(this._events) : []; };

// ---- DOMException, AbortSignal, AbortController, AbortError
var domCodes = { IndexSizeError: 1, HierarchyRequestError: 3, WrongDocumentError: 4, InvalidCharacterError: 5, NoModificationAllowedError: 7, NotFoundError: 8, NotSupportedError: 9, InUseAttributeError: 10, InvalidStateError: 11,
  SyntaxError: 12, InvalidModificationError: 13, NamespaceError: 14, InvalidAccessError: 15, TypeMismatchError: 17, SecurityError: 18, NetworkError: 19, AbortError: 20, URLMismatchError: 21, QuotaExceededError: 22,
  TimeoutError: 23, InvalidNodeTypeError: 24, DataCloneError: 25 };
var DOMException = (function () {
  function DOMException(message, name) {
    if (!(this instanceof DOMException)) throw new TypeError("Class constructor DOMException cannot be invoked without 'new'");
    var e = new Error(message === undefined ? '' : String(message));
    Object.defineProperty(this, 'stack', { value: e.stack, writable: true, configurable: true });
    this._message = message === undefined ? '' : String(message); this._name = name === undefined ? 'Error' : String(name);
  }
  DOMException.prototype = Object.create(Error.prototype, { constructor: { value: DOMException, writable: true, configurable: true } });
  Object.defineProperty(DOMException.prototype, 'message', { get: function () { return this._message; }, enumerable: true, configurable: true });
  Object.defineProperty(DOMException.prototype, 'name', { get: function () { return this._name; }, enumerable: true, configurable: true });
  Object.defineProperty(DOMException.prototype, 'code', { get: function () { return domCodes[this._name] || 0; }, enumerable: true, configurable: true });
  Object.defineProperty(DOMException.prototype, Symbol.toStringTag, { value: 'DOMException', configurable: true });
  Object.keys(domCodes).forEach(function (n) { var c = n.replace(/Error$/, '').replace(/([a-z])([A-Z])/g, '$1_$2').toUpperCase() + '_ERR'; DOMException[c] = domCodes[n]; DOMException.prototype[c] = domCodes[n]; });
  return DOMException;
})();
function AbortError(message, options) {
  if (!(this instanceof AbortError)) return new AbortError(message, options);
  var e = new Error(message === undefined ? 'The operation was aborted' : message);
  Object.setPrototypeOf(e, AbortError.prototype);
  e.code = 'ABORT_ERR'; e.name = 'AbortError';
  if (options && 'cause' in options) e.cause = options.cause;
  return e;
}
AbortError.prototype = Object.create(Error.prototype, { constructor: { value: AbortError, writable: true, configurable: true } });
var make = {};
function AbortSignal(key) {
  if (key !== make) throw internal.coded(TypeError, 'ERR_ILLEGAL_CONSTRUCTOR', 'Illegal constructor');
  this._aborted = false; this._reason = undefined; this._listeners = []; this._onabort = null;
}
Object.defineProperty(AbortSignal.prototype, 'aborted', { get: function () { return this._aborted; }, enumerable: true, configurable: true });
Object.defineProperty(AbortSignal.prototype, 'reason', { get: function () { return this._reason; }, enumerable: true, configurable: true });
Object.defineProperty(AbortSignal.prototype, 'onabort', { get: function () { return this._onabort; }, set: function (f) { this._onabort = typeof f === 'function' ? f : null; }, enumerable: true, configurable: true });
AbortSignal.prototype.throwIfAborted = function throwIfAborted() { if (this._aborted) throw this._reason; };
AbortSignal.prototype.addEventListener = function addEventListener(type, fn, options) {
  if (type !== 'abort' || fn == null) return;
  for (var i = 0; i < this._listeners.length; i++) if (this._listeners[i].fn === fn) return;
  this._listeners.push({ fn: fn, once: !!(options && typeof options === 'object' && options.once) });
};
AbortSignal.prototype.removeEventListener = function removeEventListener(type, fn) { if (type === 'abort') this._listeners = this._listeners.filter(function (l) { return l.fn !== fn; }); };
AbortSignal.prototype.dispatchEvent = function dispatchEvent(event) {
  var self = this, list = this._listeners.slice();
  if (typeof this.onabort === 'function') { try { this.onabort.call(this, event); } catch (e) { internal.report(e); } }
  list.forEach(function (l) {
    if (l.once) self.removeEventListener('abort', l.fn);
    try { if (typeof l.fn === 'function') l.fn.call(self, event); else if (l.fn && typeof l.fn.handleEvent === 'function') l.fn.handleEvent(event); } catch (e) { internal.report(e); }
  });
  return true;
};
function abort(signal, reason) {
  if (signal._aborted) return;
  signal._aborted = true; signal._reason = reason === undefined ? new DOMException('This operation was aborted', 'AbortError') : reason;
  signal.dispatchEvent({ type: 'abort', target: signal, currentTarget: signal, defaultPrevented: false, timeStamp: internal.host.now(), preventDefault: function () {}, stopPropagation: function () {} });
}
AbortSignal.abort = function (reason) { var s = new AbortSignal(make); abort(s, reason); return s; };
AbortSignal.timeout = function (ms) {
  if (typeof ms !== 'number') throw internal.invalidType('delay', 'of type number', ms);
  if (ms % 1 !== 0) throw internal.outOfRange('delay', 'an integer', ms);
  if (ms < 0 || ms > 4294967295) throw internal.outOfRange('delay', '>= 0 && <= 4294967295', ms);
  var s = new AbortSignal(make); internal.timers.setTimeout(function () { abort(s, new DOMException('The operation was aborted due to timeout', 'TimeoutError')); }, ms); return s; };
AbortSignal.any = function (signals) {
  if (!signals || typeof signals === 'string' || typeof signals[Symbol.iterator] !== 'function') throw internal.invalidType('signals', 'of type Array', signals);
  var s = new AbortSignal(make), list = Array.from(signals);
  list.forEach(function (o, i) { if (!(o instanceof AbortSignal)) { var e = internal.invalidType('signals', 'of type AbortSignal', o); e.message = e.message.replace('"signals"', '"signals[' + i + ']"'); throw e; } });
  for (var i = 0; i < list.length; i++) { if (list[i].aborted) { abort(s, list[i].reason); return s; } }
  list.forEach(function (o) { o.addEventListener('abort', function () { abort(s, o.reason); }, { once: true }); });
  return s;
};
Object.defineProperty(AbortSignal.prototype, Symbol.toStringTag, { value: 'AbortSignal', configurable: true });
function AbortController() {
  if (!(this instanceof AbortController)) throw new TypeError("Class constructor AbortController cannot be invoked without 'new'");
  Object.defineProperty(this, '_signal', { value: new AbortSignal(make) });
}
Object.defineProperty(AbortController.prototype, 'signal', { get: function () { return this._signal; }, enumerable: true, configurable: true });
AbortController.prototype.abort = function (reason) { abort(this._signal, reason); };
Object.defineProperty(AbortController.prototype, Symbol.toStringTag, { value: 'AbortController', configurable: true });

// ---- the functions of the module
function once(emitter, name, options) {
  var signal = options && options.signal;
  return new Promise(function (resolve, reject) {
    if (signal && signal.aborted) return reject(new AbortError(undefined, { cause: signal.reason }));
    function done() { if (signal) signal.removeEventListener('abort', onAbort); }
    function onError(err) { emitter.removeListener(name, onEvent); done(); reject(err); }
    function onEvent() { if (name !== 'error') emitter.removeListener('error', onError); done(); resolve(Array.prototype.slice.call(arguments)); }
    function onAbort() { emitter.removeListener(name, onEvent); emitter.removeListener('error', onError); reject(new AbortError(undefined, { cause: signal.reason })); }
    emitter.once(name, onEvent);
    if (name !== 'error') emitter.once('error', onError);
    if (signal) signal.addEventListener('abort', onAbort, { once: true });
  });
}
function listenerCount(emitter, type) { return typeof emitter.listenerCount === 'function' ? emitter.listenerCount(type) : EventEmitter.prototype.listenerCount.call(emitter, type); }
function getEventListeners(emitter, type) {
  if (typeof emitter.listeners === 'function') return emitter.listeners(type);
  if (emitter instanceof AbortSignal) return type === 'abort' ? emitter._listeners.map(function (l) { return l.fn; }) : [];
  throw internal.invalidType('emitter', 'an instance of EventEmitter or EventTarget', emitter);
}
function setMaxListeners(n) {
  checkMax(n === undefined ? defaultMax : n, 'n');
  if (arguments.length < 2) { defaultMax = n; return; }
  for (var i = 1; i < arguments.length; i++) if (typeof arguments[i].setMaxListeners === 'function') arguments[i].setMaxListeners(n);
}
function getMaxListeners(emitter) { return typeof emitter.getMaxListeners === 'function' ? emitter.getMaxListeners() : defaultMax; }
var captureRejectionSymbol = Symbol.for('nodejs.rejection');
EventEmitter.captureRejections = false; EventEmitter.captureRejectionSymbol = captureRejectionSymbol;
EventEmitter.listenerCount = listenerCount; EventEmitter.once = once; EventEmitter.getEventListeners = getEventListeners; EventEmitter.setMaxListeners = setMaxListeners;
EventEmitter.getMaxListeners = getMaxListeners; EventEmitter.EventEmitter = EventEmitter;
// Seen on the original: the global `events` is an object with these names (in Node the module is the EventEmitter function itself).
module.exports = { EventEmitter: EventEmitter, once: once, listenerCount: listenerCount, getEventListeners: getEventListeners, setMaxListeners: setMaxListeners,
  get defaultMaxListeners() { return defaultMax; }, set defaultMaxListeners(n) { EventEmitter.defaultMaxListeners = n; },
  captureRejectionSymbol: captureRejectionSymbol, captureRejections: false, getMaxListeners: getMaxListeners };
Object.defineProperties(module.exports, { DOMException: { value: DOMException }, AbortController: { value: AbortController }, AbortSignal: { value: AbortSignal }, AbortError: { value: AbortError } });
