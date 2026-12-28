// Which JavaScript names does a test call, and how does each call end? Runs at the end of the start of every context, only in the instrumented copy (apply.py).
// Every function of the list gets a Proxy in its place. A call counts when the code that makes it is not the runtime's own ("node:" sources).
(function (tell, list) {
  var made = new Map(), count = Object.create(null), P = Promise, then = P.prototype.then;
  function site() {
    var lines = String(new Error().stack).split('\n');
    for (var i = 0; i < lines.length; i++) { var l = lines[i]; if (l.indexOf('moc:trace') >= 0 || l.indexOf('[native code]') >= 0 || !l.trim()) continue; return l.indexOf('node:') >= 0 ? null : l.slice(l.lastIndexOf('@') + 1) }
    return '';                                                            // called from Lua
  }
  function wrap(f, name) {
    var w = made.get(f); if (w) { if (w.names.indexOf(name) < 0) w.names.push(name); return w.proxy }
    w = { names: [name], proxy: null }; made.set(f, w);
    function call(go) {
      var at = count[name] > 200 ? null : site(); if (at === null) return go();
      count[name] = (count[name] || 0) + 1; function end(how, why) { w.names.forEach(function (n) { tell(n, how, at, why === undefined ? '' : String(why && why.message || why).slice(0, 120)) }) }
      var r; try { r = go() } catch (e) { end('threw', e); throw e }
      if (r instanceof P) then.call(r, function () { end('returned') }, function (e) { end('rejected', e) }); else end('returned');
      return r;
    }
    w.proxy = new Proxy(f, { apply: function (t, self, args) { return call(function () { return Reflect.apply(t, self, args) }) },
      construct: function (t, args, N) { return call(function () { return Reflect.construct(t, args, N === w.proxy ? t : N) }) } });
    made.set(w.proxy, w); return w.proxy;
  }
  var lost = [];
  list.split('\n').forEach(function (name) {
    try {
      var m = /^require\(([^)]*)\)\.?/.exec(name), o = m ? require(m[1]) : globalThis, p = (m ? name.slice(m[0].length) : name).split('.'), k = p.pop();
      p.forEach(function (x) { o = o[x] }); var d = Object.getOwnPropertyDescriptor(o, k);
      if (d && d.get && d.configurable) { var v = o[k]; if (typeof v === 'function') d = { value: v, writable: true, configurable: true, enumerable: d.enumerable } }      // made at the first use
      if (!d || typeof d.value !== 'function') return lost.push(name);
      if (!d.writable && !d.configurable) return lost.push(name);
      var raw = d.value; d.value = wrap(raw, name); Object.defineProperty(o, k, d); var q = raw.prototype, c = q && Object.getOwnPropertyDescriptor(q, 'constructor');
      if (c && c.value === raw && (c.writable || c.configurable)) { c.value = d.value; Object.defineProperty(q, 'constructor', c) }
    } catch (e) { lost.push(name) }
  });
  // the same function under other names: x === y stays as it was
  var done = new Set(); function same(o, deep) {
    if (!o || typeof o !== 'object' && typeof o !== 'function' || done.has(o)) return; done.add(o);
    Object.getOwnPropertyNames(o).forEach(function (k) { try { var d = Object.getOwnPropertyDescriptor(o, k); if (!d || !d.value) return; var w = typeof d.value === 'function' && made.get(d.value);
      if (w && w.proxy !== d.value && (d.writable || d.configurable)) { d.value = w.proxy; Object.defineProperty(o, k, d) } if (deep) same(d.value, deep - 1) } catch (e) { } });
  }
  var seen = { }; list.replace(/^require\(([^)]*)\)/gm, function (_, m) { seen[m] = 1 }); same(globalThis, 2); Object.keys(seen).concat('events', 'util', 'fs', 'path', 'url', 'dns', 'net', 'http', 'buffer', 'console', 'process', 'querystring', 'punycode', 'assert').forEach(function (m) { try { same(require(m), 2) } catch (e) { } });
  tell('#lost', String(lost.length), '', lost.join(' '));
})
