// require('timers'), require('timers/promises').
var t = internal.timers;
function aborted(signal) { var e = new (internal.require('events').AbortError)(undefined, { cause: signal.reason }); return e; }
function checkOptions(options) {
  if (options !== undefined && (options === null || typeof options !== 'object')) throw internal.invalidType('options', 'of type object', options);
  var signal = options && options.signal;
  if (signal !== undefined && (signal === null || typeof signal !== 'object' || !('aborted' in signal))) throw internal.invalidType('options.signal', 'an instance of AbortSignal', signal);
  return signal;
}
function later(start, cancel) {
  return function (a, b, c) {
    var delayed = start === t.setTimeout, value = delayed ? b : a, options = delayed ? c : b, signal;
    try { signal = checkOptions(options); } catch (e) { return Promise.reject(e); }
    if (signal && signal.aborted) return Promise.reject(aborted(signal));
    return new Promise(function (resolve, reject) {
      var handle, onAbort = function () { cancel(handle); reject(aborted(signal)); };
      var fire = function () { if (signal) signal.removeEventListener('abort', onAbort); resolve(value); };
      handle = delayed ? start(fire, a) : start(fire);
      if (options && options.ref === false) handle.unref();
      if (signal) signal.addEventListener('abort', onAbort, { once: true });
    });
  };
}
var promises = {
  setTimeout: later(t.setTimeout, t.clearTimeout), setImmediate: later(t.setImmediate, t.clearImmediate),
  setInterval: function setInterval(ms, value, options) {
    var signal = checkOptions(options), waiting = [], ready = 0, handle = null, ended = false, failure = null;
    function settle() { while (waiting.length && (ready > 0 || ended || failure)) { var w = waiting.shift(); if (failure) { w.reject(failure); failure = null; ended = true; } else if (ready > 0) { ready--; w.resolve({ value: value, done: false }); } else w.resolve({ value: undefined, done: true }); } }
    function stop() { if (handle) { t.clearInterval(handle); handle = null; } ended = true; }
    function begin() { if (!handle && !ended) { handle = t.setInterval(function () { ready++; settle(); }, ms); if (options && options.ref === false) handle.unref(); } }
    if (signal) { if (signal.aborted) failure = aborted(signal); else signal.addEventListener('abort', function () { failure = aborted(signal); stop(); ended = false; settle(); }, { once: true }); }
    var it = {
      next: function () { begin(); return new Promise(function (resolve, reject) { waiting.push({ resolve: resolve, reject: reject }); settle(); }); },
      return: function () { stop(); settle(); return Promise.resolve({ value: undefined, done: true }); }
    };
    it[Symbol.asyncIterator] = function () { return it; };
    return it;
  },
  scheduler: { wait: function wait(ms, options) { return promises.setTimeout(ms, undefined, options); }, yield: function () { return promises.setImmediate(); } }
};
module.exports = { setTimeout: t.setTimeout, clearTimeout: t.clearTimeout, setInterval: t.setInterval, clearInterval: t.clearInterval, setImmediate: t.setImmediate, clearImmediate: t.clearImmediate, promises: promises };
