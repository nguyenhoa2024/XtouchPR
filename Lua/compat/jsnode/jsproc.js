// Helper globals of the original's runtime (jsproc_boot.js registers them). XtouchPR's own code.
// ---- _regenerator(): the run time of compiled generators, as current Babel output calls it. w(body, outer, self, tries) makes a generator object from body(c), called again for every step; m(f) marks f as a
// generator function. In a step: c.n next place, c.p place now (for the tries), c.v what was sent, thrown or returned by yield*, c.a(2, v) return, c.a(3, place) jump, c.d(iterable, place) yield*, c.f(place) end of finally.
// tries: [[try, catch, finally, after finally], ...].
var AGAIN = {};
function Generator() {}
function GeneratorFunction() {}
var tag = Symbol.toStringTag, native = Object.getPrototypeOf(Object.getPrototypeOf(Object.getPrototypeOf((function* () {})())));      // %IteratorPrototype%
function _regeneratorDefine(o, key, value, fixed) {
  if (key === undefined) { ['next', 'throw', 'return'].forEach(function (k, i) { _regeneratorDefine(o, k, function (v) { return this._invoke(i, v); }); }); return; }
  if (fixed && Object.prototype.hasOwnProperty.call(o, key)) { o[key] = value; return; }
  Object.defineProperty(o, key, { value: value, enumerable: !fixed, configurable: !fixed, writable: !fixed });
}
var proto = GeneratorFunction.prototype = Object.create(Function.prototype), methods = Generator.prototype = Object.create(native);
_regeneratorDefine(methods); _regeneratorDefine(methods, tag, 'Generator'); _regeneratorDefine(methods, Symbol.iterator, function () { return this; }); _regeneratorDefine(methods, 'toString', function () { return '[object Generator]'; });
_regeneratorDefine(proto, 'prototype', methods); _regeneratorDefine(proto, tag, 'GeneratorFunction');
function machine(body, self, tries) {
  var NEXT = 0, THROW = 1, RETURN = 2, JUMP = 3, running = false, started = false, done = false, inner = null, pending = null;      // pending: { kind, value } that ends the step
  tries = (tries || []).slice().sort(function (a, b) { return b[0] - a[0]; });      // the compiler lists them in the order they end: here the one that starts last, the innermost, comes first
  var c = { p: 0, n: 0, v: undefined, a: function (kind, value) { leave(kind, value); return AGAIN; }, f: function (place) { return finish(place); }, d: function (iterable, place) { inner = { it: iterable, method: NEXT, value: undefined }; c.n = place; return AGAIN; } };
  // throw, return and jump look for the innermost try around the place where they happen: a catch takes a throw, a finally takes everything that leaves it.
  function leave(kind, value) {
    for (var i = 0; i < tries.length; i++) {
      var t = tries[i], from = t[0], caught = t[1], last = t[2];
      if (from > c.p) continue;
      if (kind === THROW && caught !== undefined && c.p < caught) { c.v = value; c.n = caught; return; }
      if (last !== undefined && c.p < last && (kind !== JUMP || value < from || value > last)) { t.held = { kind: kind, value: value }; c.n = last; return; }
    }
    if (kind === JUMP) c.n = value; else pending = { kind: kind, value: value };
  }
  function finish(place) {
    for (var i = 0; i < tries.length; i++) {
      if (tries[i][2] !== place) continue;
      var held = tries[i].held; tries[i].held = undefined;
      if (held) { c.p = place; leave(held.kind, held.value); } else c.n = tries[i][3];
      return AGAIN;
    }
    return AGAIN;
  }
  function step(method, value) {
    if (running) throw new TypeError('Generator is already running');
    if (done) { if (method === THROW) throw value; return { value: method === RETURN ? value : undefined, done: true }; }
    if (!started && method !== NEXT) { done = true; if (method === THROW) throw value; return { value: value, done: true }; }
    started = running = true;
    try {
      for (;;) {
        if (inner) {
          var it = inner.it, name = ['next', 'throw', 'return'][method], r;
          try {
            if (method !== NEXT && it[name] === undefined) {
              inner = null;
              if (method === RETURN) { leave(RETURN, value); } else { if (typeof it['return'] === 'function') it['return'](); throw new TypeError("The iterator does not provide a 'throw' method"); }
            } else {
              r = it[name](value);
              if (r === null || typeof r !== 'object') throw new TypeError('iterator result is not an object');
              if (!r.done) return r;
              inner = null;
              if (method === RETURN) leave(RETURN, r.value); else c.v = r.value;
            }
          } catch (e) { inner = null; leave(THROW, e); }
          method = NEXT;
        } else if (method === NEXT) c.v = value; else { leave(method, value); method = NEXT; }
        for (;;) {
          if (pending) { var p = pending; pending = null; done = true; if (p.kind === THROW) throw p.value; return { value: p.value, done: true }; }
          if (inner) break;
          var out;
          try { out = body.call(self, c); } catch (e) { leave(THROW, e); continue; }
          if (out !== AGAIN) return { value: out, done: false };
        }
        value = inner.value; method = inner.method;
      }
    } finally { running = false; }
  }
  return step;
}
function _regenerator() {
  return { w: function wrap(body, outer, self, tries) {
    var g = Object.create((outer && outer.prototype instanceof Generator ? outer : Generator).prototype);
    Object.defineProperty(g, '_invoke', { value: machine(body, self, tries) });
    return g;
  }, m: function mark(f) { Object.setPrototypeOf(f, proto); f.prototype = Object.create(methods); return f; } };
}
Object.defineProperty(_regenerator, 'length', { value: 0 });
// ---- __jsc_create_proxy_object(target, handlers): a Proxy whose keys may be anything ownKeys says
function __jsc_create_proxy_object() {
  var target = arguments[0], handlers = arguments[1];
  if (handlers === null || typeof handlers !== 'object') throw new Error('createProxyObject: handlers must be an object');
  if (target === null || (typeof target !== 'object' && typeof target !== 'function')) target = {};
  var h = Object.assign({}, handlers);
  if (typeof h.ownKeys === 'function' && !h.getOwnPropertyDescriptor) h.getOwnPropertyDescriptor = function (t, k) { return Reflect.getOwnPropertyDescriptor(t, k) || { value: undefined, writable: true, enumerable: true, configurable: true }; };
  return new Proxy(target, h);
}
Object.defineProperty(__jsc_create_proxy_object, 'name', { value: '' });
exports._regenerator = _regenerator; exports._regeneratorDefine2 = _regeneratorDefine; exports.__jsc_create_proxy_object = __jsc_create_proxy_object;
