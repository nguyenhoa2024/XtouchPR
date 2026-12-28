// require('canvas') of a jscore context, and the canvas contexts that image.load_*, screen.image() and the image functions hand out (docs/ORIGINAL-20261225.md, "jscore"). XtouchPR's own code.
// Names, defaults, error texts and pixels follow what the original answered on 2026-12-26 (tests/compat/jscanvas.lua); where it was not asked, the HTML canvas standard.
// The pixels are an image object of the script (Lua/compat/ffi_jsmore.lua keeps it under a number), so its image functions work on every canvas; the drawing is Lua/compat/ffi_jscanvas.c. Letters, PNG, JPEG and
// PDF are made by the system, as in the original: Lua/compat/ffi_jspdf.c. A PDF canvas only writes down what is asked (own.pdf, the list of ffi_jspdf.c); its picture stays empty.
var host = internal.host.canvas, xxt = internal.builtin('xxt'), Buffer = internal.require('buffer').Buffer, coded = internal.coded;
var secret = {}, canvases = new WeakMap(), states = new WeakMap(), hide = Object.defineProperty;
function unsupported(what) { return coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'canvas: ' + what + ' is not implemented'); }
function number(v) { return typeof v === 'number' ? v : Number(v); }
function finite(list) { for (var i = 0; i < list.length; i++) if (!isFinite(list[i])) return false; return true; }
function numbers(args, n) { var out = []; for (var i = 0; i < n; i++) out.push(number(args[i])); return out; }

// ---- colours: [r, g, b, a], a 0..1; null when the text is no colour
var NAMED = { transparent: [0, 0, 0, 0] };
('aliceblue f0f8ff antiquewhite faebd7 aqua 00ffff aquamarine 7fffd4 azure f0ffff beige f5f5dc bisque ffe4c4 black 000000 blanchedalmond ffebcd blue 0000ff blueviolet 8a2be2 brown a52a2a burlywood deb887 ' +
  'cadetblue 5f9ea0 chartreuse 7fff00 chocolate d2691e coral ff7f50 cornflowerblue 6495ed cornsilk fff8dc crimson dc143c cyan 00ffff darkblue 00008b darkcyan 008b8b darkgoldenrod b8860b darkgray a9a9a9 ' +
  'darkgreen 006400 darkgrey a9a9a9 darkkhaki bdb76b darkmagenta 8b008b darkolivegreen 556b2f darkorange ff8c00 darkorchid 9932cc darkred 8b0000 darksalmon e9967a darkseagreen 8fbc8f darkslateblue 483d8b ' +
  'darkslategray 2f4f4f darkslategrey 2f4f4f darkturquoise 00ced1 darkviolet 9400d3 deeppink ff1493 deepskyblue 00bfff dimgray 696969 dimgrey 696969 dodgerblue 1e90ff firebrick b22222 floralwhite fffaf0 ' +
  'forestgreen 228b22 fuchsia ff00ff gainsboro dcdcdc ghostwhite f8f8ff gold ffd700 goldenrod daa520 gray 808080 green 008000 greenyellow adff2f grey 808080 honeydew f0fff0 hotpink ff69b4 indianred cd5c5c ' +
  'indigo 4b0082 ivory fffff0 khaki f0e68c lavender e6e6fa lavenderblush fff0f5 lawngreen 7cfc00 lemonchiffon fffacd lightblue add8e6 lightcoral f08080 lightcyan e0ffff lightgoldenrodyellow fafad2 ' +
  'lightgray d3d3d3 lightgreen 90ee90 lightgrey d3d3d3 lightpink ffb6c1 lightsalmon ffa07a lightseagreen 20b2aa lightskyblue 87cefa lightslategray 778899 lightslategrey 778899 lightsteelblue b0c4de ' +
  'lightyellow ffffe0 lime 00ff00 limegreen 32cd32 linen faf0e6 magenta ff00ff maroon 800000 mediumaquamarine 66cdaa mediumblue 0000cd mediumorchid ba55d3 mediumpurple 9370db mediumseagreen 3cb371 ' +
  'mediumslateblue 7b68ee mediumspringgreen 00fa9a mediumturquoise 48d1cc mediumvioletred c71585 midnightblue 191970 mintcream f5fffa mistyrose ffe4e1 moccasin ffe4b5 navajowhite ffdead navy 000080 ' +
  'oldlace fdf5e6 olive 808000 olivedrab 6b8e23 orange ffa500 orangered ff4500 orchid da70d6 palegoldenrod eee8aa palegreen 98fb98 paleturquoise afeeee palevioletred db7093 papayawhip ffefd5 ' +
  'peachpuff ffdab9 peru cd853f pink ffc0cb plum dda0dd powderblue b0e0e6 purple 800080 rebeccapurple 663399 red ff0000 rosybrown bc8f8f royalblue 4169e1 saddlebrown 8b4513 salmon fa8072 sandybrown f4a460 ' +
  'seagreen 2e8b57 seashell fff5ee sienna a0522d silver c0c0c0 skyblue 87ceeb slateblue 6a5acd slategray 708090 slategrey 708090 snow fffafa springgreen 00ff7f steelblue 4682b4 tan d2b48c teal 008080 ' +
  'thistle d8bfd8 tomato ff6347 turquoise 40e0d0 violet ee82ee wheat f5deb3 white ffffff whitesmoke f5f5f5 yellow ffff00 yellowgreen 9acd32')
  .split(' ').forEach(function (w, i, all) { if (i % 2) NAMED[all[i - 1]] = [parseInt(w.slice(0, 2), 16), parseInt(w.slice(2, 4), 16), parseInt(w.slice(4, 6), 16), 1]; });
function clamp(v, low, high) { return v < low ? low : v > high ? high : v; }
function color(text) {
  var s = text.trim().toLowerCase(), m;
  if (Object.prototype.hasOwnProperty.call(NAMED, s)) return NAMED[s].slice();
  if ((m = /^#([0-9a-f]{3,8})$/.exec(s))) {
    var h = m[1];
    if (h.length < 5) h = h.replace(/./g, '$&$&');
    if (h.length !== 6 && h.length !== 8) return null;
    return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16), h.length === 8 ? parseInt(h.slice(6), 16) / 255 : 1];
  }
  if (!(m = /^(rgb|hsl)a?\(([^()]*)\)$/.exec(s))) return null;
  var parts = m[2].trim().split(/\s*[,\/]\s*|\s+/);
  if (parts.length < 3 || parts.length > 4) return null;
  var v = parts.map(function (p, i) {
    if (!/^[-+]?(\d+\.?\d*|\.\d+)(e[-+]?\d+)?(%|deg)?$/.test(p)) return NaN;
    var n = parseFloat(p), percent = p.slice(-1) === '%';
    if (i === 3) return clamp(percent ? n / 100 : n, 0, 1);
    if (m[1] === 'rgb') return clamp(Math.round(percent ? n * 2.55 : n), 0, 255);
    return i ? clamp(n / 100, 0, 1) : ((n % 360) + 360) % 360;
  });
  if (v.some(isNaN)) return null;
  if (v.length < 4) v.push(1);
  if (m[1] === 'hsl') {
    var a = v[1] * Math.min(v[2], 1 - v[2]), f = function (n) { var k = (n + v[0] / 30) % 12; return Math.round(255 * (v[2] - a * Math.max(-1, Math.min(k - 3, 9 - k, 1)))); };
    v = [f(0), f(8), f(4), v[3]];
  }
  return v;
}
function colorText(c) { return 'rgba(' + c[0] + ',' + c[1] + ',' + c[2] + ',' + c[3].toFixed(2) + ')'; }

// ---- matrices [a, b, c, d, e, f]
function times(m, n) { return [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3], m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]]; }
function inverse(m) {
  var det = m[0] * m[3] - m[1] * m[2];
  if (!det || !isFinite(det)) return null;
  return [m[3] / det, -m[1] / det, -m[2] / det, m[0] / det, (m[2] * m[5] - m[3] * m[4]) / det, (m[1] * m[4] - m[0] * m[5]) / det];
}
function matrixOf(args) {                                                 // six numbers or an object with a..f (m11..m42)
  var o = args[0];
  if (o !== null && typeof o === 'object') {
    var pickOne = function (x, y, def) { return o[x] !== undefined ? number(o[x]) : o[y] !== undefined ? number(o[y]) : def; };
    return [pickOne('a', 'm11', 1), pickOne('b', 'm12', 0), pickOne('c', 'm21', 0), pickOne('d', 'm22', 1), pickOne('e', 'm41', 0), pickOne('f', 'm42', 0)];
  }
  return numbers(args, 6);
}
function matrixObject(m) { return { a: m[0], b: m[1], c: m[2], d: m[3], e: m[4], f: m[5] }; }

// ---- paths: numbers for ffi_jscanvas.c: 0 x y | 1 x y | 2 x1 y1 x2 y2 x y | 3 | 4 x1 y1 x y, in the coordinates the matrix leads to. The path of a context is kept as it was given: the original turns it by
// the transformation of the moment it is drawn (rect(1, 1, 2, 2), scale(2, 2), fill() fills 2..6).
function Track() { this.d = []; this.x = this.y = this.mx = this.my = 0; this.some = false; }
Track.prototype = {
  add: function (m, op, p) { this.d.push(op); for (var i = 0; i < p.length; i += 2) this.d.push(m[0] * p[i] + m[2] * p[i + 1] + m[4], m[1] * p[i] + m[3] * p[i + 1] + m[5]); },
  move: function (m, x, y) { this.add(m, 0, [x, y]); this.x = this.mx = x; this.y = this.my = y; this.some = true; },
  line: function (m, x, y) { if (!this.some) return this.move(m, x, y); this.add(m, 1, [x, y]); this.x = x; this.y = y; },
  quad: function (m, a, b, x, y) { if (!this.some) this.move(m, a, b); this.add(m, 4, [a, b, x, y]); this.x = x; this.y = y; },
  curve: function (m, a, b, c, d, x, y) { if (!this.some) this.move(m, a, b); this.add(m, 2, [a, b, c, d, x, y]); this.x = x; this.y = y; },
  close: function () { if (!this.some) return; this.d.push(3); this.x = this.mx; this.y = this.my; },
  rect: function (m, x, y, w, h) { this.move(m, x, y); this.line(m, x + w, y); this.line(m, x + w, y + h); this.line(m, x, y + h); this.close(); },
  ellipse: function (m, x, y, rx, ry, turn, from, to, back) {
    var full = Math.PI * 2, sweep = to - from;
    if (back) { if (sweep <= -full) sweep = -full; else { sweep %= full; if (sweep > 0) sweep -= full; } } else if (sweep >= full) sweep = full; else { sweep %= full; if (sweep < 0) sweep += full; }
    var c = Math.cos(turn), s = Math.sin(turn), n = Math.max(1, Math.ceil(Math.abs(sweep) / (Math.PI / 2) - 1e-9)), step = sweep / n, k = 4 / 3 * Math.tan(step / 4), a = from;
    var at = function (u, v) { return [x + u * rx * c - v * ry * s, y + u * rx * s + v * ry * c]; }, p = at(Math.cos(a), Math.sin(a));
    this.line(m, p[0], p[1]);
    if (!sweep) return;
    for (var i = 0; i < n; i++) {
      var b = a + step, ca = Math.cos(a), sa = Math.sin(a), cb = Math.cos(b), sb = Math.sin(b), p1 = at(ca - k * sa, sa + k * ca), p2 = at(cb + k * sb, sb - k * cb), p3 = at(cb, sb);
      this.curve(m, p1[0], p1[1], p2[0], p2[1], p3[0], p3[1]); a = b;
    }
  },
  arcTo: function (m, x1, y1, x2, y2, r) {
    if (!this.some) this.move(m, x1, y1);
    var ax = this.x - x1, ay = this.y - y1, bx = x2 - x1, by = y2 - y1, la = Math.hypot(ax, ay), lb = Math.hypot(bx, by), cross = ax * by - ay * bx;
    if (!la || !lb || !r || Math.abs(cross) < 1e-12 * la * lb) return this.line(m, x1, y1);
    var angle = Math.acos(clamp((ax * bx + ay * by) / (la * lb), -1, 1)), t = r / Math.tan(angle / 2), sx = x1 + ax / la * t, sy = y1 + ay / la * t, ex = x1 + bx / lb * t, ey = y1 + by / lb * t;
    var side = cross < 0 ? 1 : -1, cx = sx - side * ay / la * r, cy = sy + side * ax / la * r;
    if (Math.abs(Math.hypot(ex - cx, ey - cy) - r) > 1e-6 * r + 1e-9) { cx = sx + side * ay / la * r; cy = sy - side * ax / la * r; }
    this.line(m, sx, sy);
    var from = Math.atan2(sy - cy, sx - cx), to = Math.atan2(ey - cy, ex - cx), sweep = to - from;
    while (sweep > Math.PI) sweep -= 2 * Math.PI;
    while (sweep < -Math.PI) sweep += 2 * Math.PI;
    this.ellipse(m, cx, cy, r, r, 0, from, from + sweep, sweep < 0);
  },
  round: function (m, x, y, w, h, r) {                                    // r: [top left, top right, bottom right, bottom left], each [rx, ry]
    var K = 0.5522847498307936, right = x + w, low = y + h, a = r[0], b = r[1], c = r[2], d = r[3];
    this.move(m, x + a[0], y); this.line(m, right - b[0], y);
    if (b[0]) this.curve(m, right - b[0] * (1 - K), y, right, y + b[1] * (1 - K), right, y + b[1]);
    this.line(m, right, low - c[1]);
    if (c[0]) this.curve(m, right, low - c[1] * (1 - K), right - c[0] * (1 - K), low, right - c[0], low);
    this.line(m, x + d[0], low);
    if (d[0]) this.curve(m, x + d[0] * (1 - K), low, x, low - d[1] * (1 - K), x, low - d[1]);
    this.line(m, x, y + a[1]);
    if (a[0]) this.curve(m, x, y + a[1] * (1 - K), x + a[0] * (1 - K), y, x + a[0], y);
    this.close();
  },
  append: function (m, other) {                                           // another track, through m
    var d = other.d, i = 0, n;
    while (i < d.length) { n = d[i] === 2 ? 6 : d[i] === 4 ? 4 : d[i] === 3 ? 0 : 2; this.add(m, d[i], d.slice(i + 1, i + 1 + n)); i += n + 1; }
    if (other.some) { var u = m; this.some = true; this.x = u[0] * other.x + u[2] * other.y + u[4]; this.y = u[1] * other.x + u[3] * other.y + u[5]; this.mx = u[0] * other.mx + u[2] * other.my + u[4]; this.my = u[1] * other.mx + u[3] * other.my + u[5]; }
  }
};
var UNIT = [1, 0, 0, 1, 0, 0];

// ---- gradients, patterns, Path2D, Image, ImageData
function CanvasGradient(key, kind, at) { if (key !== secret) throw new TypeError('Illegal constructor'); states.set(this, { kind: kind, at: at, stops: [] }); }
hide(CanvasGradient, 'length', { value: 0, configurable: true });
method(CanvasGradient.prototype, 'addColorStop', 2, function (offset, text) {
  if (offset === undefined) throw new TypeError('offset required');
  var o = clamp(number(offset) || 0, 0, 1), c = color(String(text)), s = states.get(this).stops, i = s.length;
  if (!c) throw new TypeError('parse color failed');
  while (i && s[i - 1][0] > o) i--;
  s.splice(i, 0, [o].concat(c));
}, true);
function CanvasPattern(key, id, w, h, repeat, keep) { if (key !== secret) throw new TypeError('Illegal constructor'); states.set(this, { id: id, w: w, h: h, x: /^(repeat|repeat-x)$/.test(repeat), y: /^(repeat|repeat-y)$/.test(repeat), m: UNIT, keep: keep }); }
hide(CanvasPattern, 'length', { value: 0, configurable: true });
method(CanvasPattern.prototype, 'setTransform', 1, function (m) { states.get(this).m = m === undefined ? UNIT : matrixOf(arguments); }, true);

function svgPath(t, text) {                                               // the path data of SVG
  var i = 0, NUM = /[\s,]*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)/y, CMD = /[\s,]*([MmLlHhVvCcSsQqTtAaZz])/y, FLAG = /[\s,]*([01])/y, last = '', cx = 0, cy = 0;
  function num(re) { re = re || NUM; re.lastIndex = i; var m = re.exec(text); if (!m) return null; i = re.lastIndex; return Number(m[1]); }
  function more() { NUM.lastIndex = i; return NUM.test(text); }
  for (;;) {
    CMD.lastIndex = i; var m = CMD.exec(text); if (!m) return; i = CMD.lastIndex;
    var c = m[1], up = c.toUpperCase(), rel = c !== up, first = true;
    if (up === 'Z') { t.close(); last = 'Z'; continue; }
    do {
      var bx = rel ? t.x : 0, by = rel ? t.y : 0, n = { M: 2, L: 2, H: 1, V: 1, C: 6, S: 4, Q: 4, T: 2, A: 7 }[up], v = [], k;
      for (k = 0; k < n; k++) { var d = num(up === 'A' && (k === 3 || k === 4) ? FLAG : NUM); if (d === null) return; v.push(d); }
      if (up === 'M') { if (first) t.move(UNIT, bx + v[0], by + v[1]); else t.line(UNIT, bx + v[0], by + v[1]); }
      else if (up === 'L') t.line(UNIT, bx + v[0], by + v[1]);
      else if (up === 'H') t.line(UNIT, bx + v[0], t.y);
      else if (up === 'V') t.line(UNIT, t.x, by + v[0]);
      else if (up === 'C') { cx = bx + v[2]; cy = by + v[3]; t.curve(UNIT, bx + v[0], by + v[1], cx, cy, bx + v[4], by + v[5]); }
      else if (up === 'S') { var x1 = /[CS]/.test(last) ? 2 * t.x - cx : t.x, y1 = /[CS]/.test(last) ? 2 * t.y - cy : t.y; cx = bx + v[0]; cy = by + v[1]; t.curve(UNIT, x1, y1, cx, cy, bx + v[2], by + v[3]); }
      else if (up === 'Q') { cx = bx + v[0]; cy = by + v[1]; t.quad(UNIT, cx, cy, bx + v[2], by + v[3]); }
      else if (up === 'T') { if (/[QT]/.test(last)) { cx = 2 * t.x - cx; cy = 2 * t.y - cy; } else { cx = t.x; cy = t.y; } t.quad(UNIT, cx, cy, bx + v[0], by + v[1]); }
      else svgArc(t, v[0], v[1], v[2], v[3], v[4], bx + v[5], by + v[6]);
      last = up; first = false;
    } while (more());
  }
}
function svgArc(t, rx, ry, degrees, large, sweep, x, y) {
  rx = Math.abs(rx); ry = Math.abs(ry);
  if (!rx || !ry) return t.line(UNIT, x, y);
  var a = degrees * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), dx = (t.x - x) / 2, dy = (t.y - y) / 2, px = c * dx + s * dy, py = c * dy - s * dx, big = px * px / (rx * rx) + py * py / (ry * ry);
  if (!dx && !dy) return;
  if (big > 1) { rx *= Math.sqrt(big); ry *= Math.sqrt(big); }
  var k = Math.sqrt(Math.max(0, (rx * rx * ry * ry - rx * rx * py * py - ry * ry * px * px) / (rx * rx * py * py + ry * ry * px * px))) * (large === sweep ? -1 : 1);
  var u = k * rx * py / ry, v = -k * ry * px / rx, from = Math.atan2((py - v) / ry, (px - u) / rx), to = Math.atan2((-py - v) / ry, (-px - u) / rx);
  if (sweep && to < from) to += 2 * Math.PI;
  if (!sweep && to > from) to -= 2 * Math.PI;
  t.ellipse(UNIT, c * u - s * v + (t.x + x) / 2, s * u + c * v + (t.y + y) / 2, rx, ry, a, from, to, !sweep); t.x = x; t.y = y;
}
function Path2D(from) {
  if (!(this instanceof Path2D)) throw new TypeError("Class constructor Path2D cannot be invoked without 'new'");
  var t = new Track(); states.set(this, t);
  if (from instanceof Path2D) t.append(UNIT, states.get(from)); else if (typeof from === 'string') svgPath(t, from);
}
[[CanvasGradient, 'CanvasGradient'], [CanvasPattern, 'CanvasPattern'], [Path2D, 'Path2D']].forEach(function (p) { hide(p[0].prototype, Symbol.toStringTag, { value: p[1], configurable: true }); });
// The path calls a context and a Path2D share: get(this) answers [track, matrix].
function pathCalls(into, get, names, hidden) {
  var calls = {
    moveTo: function (t, m, a) { var p = numbers(a, 2); if (finite(p)) t.move(m, p[0], p[1]); },
    lineTo: function (t, m, a) { var p = numbers(a, 2); if (finite(p)) t.line(m, p[0], p[1]); },
    closePath: function (t) { t.close(); },
    rect: function (t, m, a) { var p = numbers(a, 4); if (finite(p)) t.rect(m, p[0], p[1], p[2], p[3]); },
    arc: function (t, m, a) { var p = numbers(a, 5); if (!finite(p)) return; if (p[2] >= 0) t.ellipse(m, p[0], p[1], p[2], p[2], 0, p[3], p[4], !!a[5]); },
    ellipse: function (t, m, a) { var p = numbers(a, 7); if (!finite(p)) return; if (p[2] >= 0 && p[3] >= 0) t.ellipse(m, p[0], p[1], p[2], p[3], p[4], p[5], p[6], !!a[7]); },
    arcTo: function (t, m, a) { var p = numbers(a, 5); if (!finite(p)) return; if (p[4] < 0) throw negative(p[4]); t.arcTo(m, p[0], p[1], p[2], p[3], p[4]); },
    quadraticCurveTo: function (t, m, a) { var p = numbers(a, 4); if (finite(p)) t.quad(m, p[0], p[1], p[2], p[3]); },
    bezierCurveTo: function (t, m, a) { var p = numbers(a, 6); if (finite(p)) t.curve(m, p[0], p[1], p[2], p[3], p[4], p[5]); }
  };
  names.forEach(function (n) { method(into, n, 0, function () { var o = get(this); calls[n](o[0], o[1], arguments); }, hidden); });
}
function negative(r) { return new RangeError('The radius provided (' + r + ') is negative.'); }
function method(into, name, length, run, hidden) { hide(run, 'name', { value: name, configurable: true }); hide(run, 'length', { value: length, configurable: true }); hide(into, name, { value: run, writable: true, configurable: true, enumerable: !hidden }); }
pathCalls(Path2D.prototype, function (self) { return [states.get(self), UNIT]; }, ['moveTo', 'lineTo', 'closePath', 'rect', 'arc', 'ellipse', 'arcTo', 'quadraticCurveTo', 'bezierCurveTo'], true);
method(Path2D.prototype, 'addPath', 0, function (path, m) {
  if (!(path instanceof Path2D)) throw new TypeError('The "path" argument must be an instance of Path2D');
  states.get(this).append(m === undefined ? UNIT : matrixOf([m]), states.get(path));
}, true);
method(Path2D.prototype, 'roundRect', 5, function (x, y, w, h, r) { round(states.get(this), UNIT, x, y, w, h, r); }, true);
function round(t, m, x, y, w, h, radii) {
  var p = numbers([x, y, w, h], 4), list = radii === undefined ? [0] : Array.isArray(radii) ? radii : [radii];
  if (!finite(p)) return;
  if (!list.length || list.length > 4) throw new RangeError(list.length + ' radii provided. Between one and four radii are necessary.');
  var r = list.map(function (v) { var o = v !== null && typeof v === 'object' ? [number(v.x) || 0, number(v.y) || 0] : [number(v), number(v)]; if (o[0] < 0 || o[1] < 0) throw negative(o[0] < 0 ? o[0] : o[1]); return o; });
  if (!r.every(finite)) return;
  r = r.length === 1 ? [r[0], r[0], r[0], r[0]] : r.length === 2 ? [r[0], r[1], r[0], r[1]] : r.length === 3 ? [r[0], r[1], r[2], r[1]] : r;
  if (p[2] < 0) { p[0] += p[2]; p[2] = -p[2]; r = [r[1], r[0], r[3], r[2]]; }
  if (p[3] < 0) { p[1] += p[3]; p[3] = -p[3]; r = [r[3], r[2], r[1], r[0]]; }
  var k = Math.min(1, p[2] / (r[0][0] + r[1][0]) || 1, p[3] / (r[1][1] + r[2][1]) || 1, p[2] / (r[2][0] + r[3][0]) || 1, p[3] / (r[3][1] + r[0][1]) || 1);
  t.round(m, p[0], p[1], p[2], p[3], r.map(function (o) { return [o[0] * k, o[1] * k]; }));
}

function ImageData(data, width, height) {
  if (!(this instanceof ImageData)) throw new TypeError("Class constructor ImageData cannot be invoked without 'new'");
  var w, h;
  if (typeof data === 'number' || data === undefined) { w = data === undefined ? 1 : Math.max(1, Math.floor(data)); h = width === undefined ? 1 : Math.max(1, Math.floor(number(width) || 1)); data = new Uint8ClampedArray(w * h * 4); }
  else { if (!(data instanceof Uint8ClampedArray)) data = new Uint8ClampedArray(data); w = Math.max(1, Math.floor(number(width) || 1)); h = height === undefined ? Math.max(1, Math.floor(data.length / 4 / w)) : Math.floor(number(height)); }
  this.data = data; this.width = w; this.height = h;
}

// ---- the canvas
// own: { id: the number of the image object, x: the context }. The pixels and the size are the image object's: a function of the script that turns or resizes it changes the canvas.
function newImage(w, h) {
  var r = xxt.call('image', 'new', [w, h], true);
  if (Array.isArray(r)) throw new Error(String(r[1]));
  if (typeof r !== 'number') throw new Error('Failed to create canvas');
  return r;
}
function pixels(v, fallback) { var n = Math.trunc(number(v)); return n >= 1 && isFinite(n) ? n : fallback; }
function own(canvas) { var o = canvases.get(canvas); if (!o) throw new TypeError('Illegal invocation'); return o; }
function sizeOf(canvas) { return host.size(own(canvas).id) || [0, 0]; }
function hold(canvas, id) { xxt.hold(canvas, id); var o = canvases.get(canvas); if (o && o.x) xxt.name(o.x, id); }
function resize(canvas, w, h) {
  var o = own(canvas), old = o.id;
  o.id = newImage(w, h); hold(canvas, o.id); xxt.drop(canvas, old);
  if (o.pdf) o.pdf = [['page', w, h]];
  if (o.x) reset(o.x);
}
function Canvas(key, id, kind, made) {                                      // made: by createCanvas; the original's other canvases differ in the length of two functions
  if (key !== secret) throw new TypeError('Canvas constructor is not supported, use createCanvas(width, height)');
  canvases.set(this, { id: id, x: null, kind: kind, pdf: null });
  hold(this, id); Object.defineProperties(this, made ? MADE : FOUND);
}
hide(Canvas, 'length', { value: 0, configurable: true });
function getter(into, name, get, set) { hide(into, name, { get: get, set: set, enumerable: true, configurable: true }); }
// What the original lists on every canvas, in its order.
var NATIVE = {}, MADE = {}, FOUND, ROTATE = {};
hide(NATIVE, Symbol.toStringTag, { value: 'XxtNativeBound' });
MADE.width = { get: function () { return sizeOf(this)[0]; }, set: function (v) { resize(this, pixels(v, 300), sizeOf(this)[1] || 150); }, enumerable: true, configurable: true };
MADE.height = { get: function () { return sizeOf(this)[1]; }, set: function (v) { resize(this, sizeOf(this)[0] || 300, pixels(v, 150)); }, enumerable: true, configurable: true };
MADE.type = { get: function () { return own(this).kind; }, enumerable: true, configurable: true };
MADE.stride = { get: function () { return own(this).pdf ? 0 : sizeOf(this)[0] * 4; }, enumerable: true, configurable: true };
MADE.__xxt_native_canvas = { value: NATIVE, writable: true, configurable: true };
function listed(into, name, length, run) { method(into, name, length, run); into[name] = Object.getOwnPropertyDescriptor(into, name); }
listed(MADE, 'getContext', 1, function (kind) {
  var o = own(this);
  if (kind !== '2d') return null;
  if (!o.x) { o.x = new CanvasRenderingContext2D(secret, this); Object.defineProperties(this, ROTATE); }
  return o.x;
});
listed(ROTATE, 'rotate90', 0, function (n) {                              // n quarter turns against the clock
  n = ((Math.trunc(number(n)) || 0) % 4 + 4) % 4;
  if (n) xxt.call('$m', n === 1 ? 'turn_left' : n === 2 ? 'turn_upsidedown' : 'turn_right', [this]);
  return true;
});
listed(MADE, 'dispose', 0, function () { var o = own(this); xxt.drop(this, o.id); o.id = 0; if (o.pdf) o.pdf = []; });
function premultiplied(d) { for (var i = 0, a; i < d.length; i += 4) { a = d[i + 3]; if (a === 255) continue; d[i] = Math.round(d[i] * a / 255); d[i + 1] = Math.round(d[i + 1] * a / 255); d[i + 2] = Math.round(d[i + 2] * a / 255); } return d; }
function picture(id, x, y, w, h) { var d = new Uint8ClampedArray(w * h * 4); host.read(id, x, y, w, h, d); return premultiplied(d); }          // for the system: colours multiplied by alpha
// PDF. The document starts again with every toBuffer. Its title and the like are a second part behind the document, as in the original.
function bytesOf(text) { return Buffer.from(text, 'latin1'); }
function pdfText(v) { v = String(v); return /^[\x20-\x7e]*$/.test(v) ? '(' + v.replace(/[()\\]/g, '\\$&') + ')' : '<' + Buffer.from(v, 'utf8').toString('hex').toUpperCase() + '>'; }
function pdfDate(v) { var t = v instanceof Date || typeof v === 'number' ? Number(v) : 0, d = new Date(isFinite(t) ? t : 0); return '(D:' + (isFinite(d.getTime()) ? d : new Date(0)).toISOString().replace(/\.\d+Z$/, 'Z').replace(/[-T:]/g, '') + ')'; }
function withInfo(doc, o) {
  var tail = doc.toString('latin1', Math.max(0, doc.length - 2048)), root = /\/Root (\d+ \d+ R)/.exec(tail), size = /\/Size (\d+)/.exec(tail), last = /startxref\s+(\d+)\s+%%EOF\s*$/.exec(tail), n = size && Number(size[1]), text = '';
  if (!root || !size || !last) return doc;
  [['Title', o.title], ['Author', o.author], ['Subject', o.subject], ['Keywords', o.keywords], ['Creator', o.creator]].forEach(function (p) { if (p[1] !== undefined && p[1] !== null) text += '/' + p[0] + ' ' + pdfText(p[1]) + '\n'; });
  text += '/CreationDate ' + pdfDate(o.creationDate === undefined || o.creationDate === null ? new Date() : o.creationDate) + '\n';
  if (o.modDate !== undefined && o.modDate !== null) text += '/ModDate ' + pdfDate(o.modDate) + '\n';
  text = n + ' 0 obj\n<<\n' + text + '>>\nendobj\n';
  return Buffer.concat([doc, bytesOf(text + 'xref\n0 1\n0000000000 65535 f \n' + n + ' 1\n' + String(doc.length).padStart(10, '0') + ' 00000 n \ntrailer\n<< /Size ' + (n + 1) + ' /Root ' + root[1] + ' /Info ' + n + ' 0 R /Prev ' + last[1] + ' >>\nstartxref\n' + (doc.length + text.length) + '\n%%EOF\n')]);
}
function encodePDF(canvas, options) {
  var o = own(canvas), z = sizeOf(canvas), b;
  if (!o.id) return null;
  b = host.pdf(o.pdf);
  if (!b) throw unsupported('writing a PDF canvas on this system');
  o.pdf = [['page', z[0], z[1]]]; if (o.x) reset(o.x);
  b = Buffer.from(b.buffer, b.byteOffset, b.byteLength);
  return options !== null && typeof options === 'object' ? withInfo(b, options) : b;
}
function encode(canvas, type, options) {                                    // null: disposed
  var o = own(canvas), quality = options !== null && typeof options === 'object' ? number(options.quality === undefined || options.quality === null ? 0.92 : options.quality) : typeof options === 'number' ? options : 0.92, z = sizeOf(canvas), jpeg = type === 'image/jpeg' || type === 'image/jpg', r;
  if (o.pdf) return type !== null && typeof type === 'object' ? encodePDF(canvas, type) : encodePDF(canvas, type === undefined || type === null ? undefined : options);
  if (!o.id) return null;
  if (type === 'raw') { var d = new Uint8ClampedArray(z[0] * z[1] * 4); if (d.length) host.read(o.id, 0, 0, z[0], z[1], d); return rawBytes(d); }
  quality = isNaN(quality) ? 0 : clamp(quality, 0, 1);                      // observed: any other type is PNG
  r = z[0] && host.encode(picture(o.id, 0, 0, z[0], z[1]), z[0], z[1], jpeg ? 'jpeg' : 'png', quality);
  if (r) return Buffer.from(r.buffer, r.byteOffset, r.byteLength);
  r = jpeg ? xxt.call('$m', 'jpeg_data', [canvas, quality]) : xxt.call('$m', 'png_data', [canvas]);
  if (typeof r === 'string') r = Buffer.from(r);
  if (!Buffer.isBuffer(r)) throw new Error(Array.isArray(r) && r[1] ? String(r[1]) : 'Failed to encode the canvas');
  return r;
}
function rawBytes(d) { var b = Buffer.alloc(d.length), i, a; for (i = 0; i < d.length; i += 4) { a = d[i + 3]; b[i] = Math.round(d[i + 2] * a / 255); b[i + 1] = Math.round(d[i + 1] * a / 255); b[i + 2] = Math.round(d[i] * a / 255); b[i + 3] = a; } return b; }
function encodedLater(canvas, type, options) { return new Promise(function (resolve) { var b = encode(canvas, type, options); if (!b) throw new Error('Failed to encode image'); resolve(b); }); }
listed(MADE, 'toBuffer', 0, function () {
  var self = this, a = Array.prototype.slice.call(arguments), done = typeof a[0] === 'function' ? a.shift() : null;
  if (!done || own(this).pdf) return encode(this, a[0], a[1]);              // observed: a PDF canvas answers at once and never calls back
  internal.timers.setImmediate(function () { var b, e = null; try { b = encode(self, a[0], a[1]); if (!b) throw new Error('Failed to encode image'); } catch (x) { e = x; } if (e) done(e); else done(null, b); });
});
listed(MADE, 'toBufferPromise', 0, function (type, options) { return own(this).pdf ? encodedLater(this) : encodedLater(this, type === 'raw' ? undefined : type, options); });          // observed: no raw bytes and no title here
function dataURL(canvas, type, quality) { type = typeof type === 'string' && type.toLowerCase() === 'image/jpeg' ? 'image/jpeg' : 'image/png'; var b = encode(canvas, type, quality); return b ? 'data:' + type + ';base64,' + b.toString('base64') : 'data:,'; }          // observed: a PDF is called image/png too
listed(MADE, 'toDataURL', 3, function (type, quality, done) {
  var self = this;
  if (typeof type === 'function') { done = type; type = undefined; } else if (typeof quality === 'function') { done = quality; quality = undefined; }
  if (typeof done !== 'function') return dataURL(this, type, quality);
  if (own(this).pdf) return;                                              // observed: never called for a PDF
  internal.timers.setImmediate(function () { var u, e = null; try { u = dataURL(self, type, quality); } catch (x) { e = x; } if (e) done(e); else done(null, u); });
});
listed(MADE, 'toDataURLPromise', 0, function (type, quality) { var self = this; return new Promise(function (resolve) { if (own(self).pdf) return resolve(null); var u = dataURL(self, type, quality); if (u === 'data:,') throw new Error('Failed to encode image'); resolve(u); }); });          // observed: null for a PDF
FOUND = Object.assign({}, MADE);
['getContext', 'toDataURL'].forEach(function (n) { var run = MADE[n].value; listed(FOUND, n, 0, function () { return run.apply(this, arguments); }); });
[['createPNGStream', 'image/png'], ['createJPEGStream', 'image/jpeg'], ['createPDFStream', 'application/pdf']].forEach(function (p) {
  method(Canvas.prototype, p[0], 1, function (options) {                  // observed: all of it in one piece; a picture asked for as PDF is PNG
    var self = this, r = new (internal.builtin('stream').Readable)({ read: function () { try { this.push(encode(self, p[1], options)); this.push(null); } catch (e) { this.destroy(e); } } });
    ['_readableState', '_read'].forEach(function (n) { var d = Object.getOwnPropertyDescriptor(r, n); if (d && d.configurable) { delete r[n]; hide(r, n, d); } });          // the order in which the original lists them
    return r;
  });
});

// ---- the context
var OPS = { 'source-over': 0, copy: 1, 'source-in': 2, 'source-out': 3, 'source-atop': 4, 'destination-over': 5, 'destination-in': 6, 'destination-out': 7, 'destination-atop': 8, xor: 9, lighter: 10, multiply: 11, screen: 12,
  overlay: 13, darken: 14, lighten: 15, 'color-dodge': 16, 'color-burn': 17, 'hard-light': 18, 'soft-light': 19, difference: 20, exclusion: 21, hue: 22, saturation: 23, color: 24, luminosity: 25, clear: 26 };
function state() {
  return { m: UNIT, fill: [0, 0, 0, 1], stroke: [0, 0, 0, 1], lineWidth: 1, globalAlpha: 1, lineCap: 'butt', lineJoin: 'miter', miterLimit: 10, op: 'source-over', textAlign: 'start', textBaseline: 'alphabetic', shadow: [0, 0, 0, 0],
    shadowBlur: 0, shadowOffsetX: 0, shadowOffsetY: 0, lineDashOffset: 0, dash: [], imageSmoothingEnabled: true, imageSmoothingQuality: 'medium', font: '10px sans-serif', face: null,
    antialias: 'default', patternQuality: 'good', quality: 'good', textDrawingMode: 'path', direction: 'inherit', lang: '', pixelFormat: 'RGBA32', clip: null, plainFill: [0, 0, 0, 1], plainStroke: [0, 0, 0, 1] };          // plain: the last colour, for letters
}
function CanvasRenderingContext2D(key, canvas) {
  if (key !== secret) throw new TypeError('Illegal constructor');
  hide(this, 'canvas', { value: canvas, enumerable: true });
  reset(this); xxt.name(this, own(canvas).id);
}
hide(CanvasRenderingContext2D, 'length', { value: 0, configurable: true });
hide(CanvasRenderingContext2D, 'name', { value: '_CanvasRenderingContext2D', configurable: true });
var C2D = CanvasRenderingContext2D.prototype;
function reset(x) { states.set(x, { s: state(), stack: [], t: new Track() }); }
function st(x) { var o = states.get(x); if (!o || !o.s) throw new TypeError('Illegal invocation'); return o; }
function idOf(x) { return own(x.canvas).id; }
function record(x, item) { var o = own(x.canvas); if (o.pdf && o.id) o.pdf.push(item); return !!o.pdf; }          // true: a PDF canvas, nothing else to do
function gone(x) { return !own(x.canvas).id; }                              // observed: after dispose() every drawing is silently nothing
function call(name, length, run, hidden) { method(C2D, name, length, run, hidden); }

function setting(name, take, key) { getter(C2D, name, function () { return st(this).s[key || name]; }, function (v) { var r = take(v, st(this).s[key || name]); if (r !== undefined) st(this).s[key || name] = r; }); }
function oneOf(list) { return function (v) { return list.indexOf(v) >= 0 ? v : undefined; }; }
function real(ok) { return function (v) { var n = number(v); return isFinite(n) && ok(n) ? n : undefined; }; }
function anyNumber() { return true; }
function paintSetting(name, key) {
  getter(C2D, name, function () { var v = st(this).s[key]; return Array.isArray(v) ? colorText(v) : v; }, function (v) {
    if (!(v instanceof CanvasGradient) && !(v instanceof CanvasPattern)) v = typeof v === 'string' ? color(v) : null;
    if (v) st(this).s[key] = v;
    if (Array.isArray(v)) st(this).s[key === 'fill' ? 'plainFill' : 'plainStroke'] = v;
  });
}
paintSetting('fillStyle', 'fill'); paintSetting('strokeStyle', 'stroke');
setting('lineWidth', real(function (n) { return n > 0; }));
setting('globalAlpha', function (v) { v = number(v); return isNaN(v) ? undefined : clamp(v, 0, 1); });
setting('lineCap', oneOf(['butt', 'round', 'square'])); setting('lineJoin', oneOf(['miter', 'round', 'bevel']));
setting('miterLimit', real(function (n) { return n > 0; }));
setting('globalCompositeOperation', function (v) { return v !== 'clear' && Object.prototype.hasOwnProperty.call(OPS, v) ? v : undefined; }, 'op');          // 'clear' is only for clearRect
setting('textAlign', oneOf(['start', 'end', 'left', 'right', 'center'])); setting('textBaseline', oneOf(['alphabetic', 'top', 'hanging', 'middle', 'ideographic', 'bottom']));
getter(C2D, 'shadowColor', function () { return colorText(st(this).s.shadow); }, function (v) { var c = typeof v === 'string' ? color(v) : null; if (c) st(this).s.shadow = c; });
setting('shadowBlur', real(function (n) { return n >= 0; }));
setting('shadowOffsetX', real(anyNumber)); setting('shadowOffsetY', real(anyNumber)); setting('lineDashOffset', real(anyNumber));
setting('imageSmoothingEnabled', function (v) { return !!v; }); setting('imageSmoothingQuality', oneOf(['low', 'medium', 'high']));
hide(C2D, 'font', { get: function () { return st(this).s.font; }, set: function (v) { st(this).s.face = null; st(this).s.font = String(v); }, enumerable: true, configurable: true });
['antialias', 'patternQuality', 'quality', 'textDrawingMode', 'direction', 'lang', 'pixelFormat'].forEach(function (n) { setting(n, function (v) { return String(v); }); });          // any text is kept; antialias 'none' and direction 'rtl' have an effect here
getter(C2D, 'currentTransform', function () { return matrixObject(st(this).s.m); }, function (v) { if (v !== null && typeof v === 'object') st(this).s.m = matrixOf([v]); });
call('setLineDash', 0, function (list) {
  if (!Array.isArray(list) && !ArrayBuffer.isView(list)) throw new TypeError("Failed to execute 'setLineDash': 1 argument required.");
  var d = Array.prototype.map.call(list, number);
  if (d.some(function (v) { return v < 0; })) throw new RangeError("Failed to execute 'setLineDash': The provided float value is negative.");
  if (!finite(d)) return;
  st(this).s.dash = d.length % 2 ? d.concat(d) : d;
});
call('getLineDash', 0, function () { return st(this).s.dash.slice(); });

call('save', 0, function () { var o = st(this), copy = {}; Object.keys(o.s).forEach(function (k) { copy[k] = o.s[k]; }); o.stack.push(copy); record(this, ['save']); });
call('restore', 0, function () { var o = st(this); if (o.stack.length) { o.s = o.stack.pop(); record(this, ['restore']); } });
function turn(x, m) { var s = st(x).s; if (finite(m)) s.m = times(s.m, m); }
call('scale', 0, function (x, y) { turn(this, [number(x), 0, 0, number(y), 0, 0]); });
call('rotate', 0, function (a) { a = number(a); turn(this, [Math.cos(a), Math.sin(a), -Math.sin(a), Math.cos(a), 0, 0]); });
call('translate', 0, function (x, y) { turn(this, [1, 0, 0, 1, number(x), number(y)]); });
call('transform', 0, function () { turn(this, matrixOf(arguments)); });
call('setTransform', 0, function () { var m = arguments.length ? matrixOf(arguments) : UNIT; if (finite(m)) st(this).s.m = m; });
call('resetTransform', 0, function () { st(this).s.m = UNIT; });
call('getTransform', 0, function () { return matrixObject(st(this).s.m); });

call('beginPath', 0, function () { st(this).t = new Track(); });
pathCalls(C2D, function (x) { return [st(x).t, UNIT]; }, ['closePath', 'moveTo', 'lineTo', 'rect', 'arc', 'ellipse', 'arcTo', 'quadraticCurveTo', 'bezierCurveTo']);
call('roundRect', 5, function (x, y, w, h, r) { round(st(this).t, UNIT, x, y, w, h, r); });

var CAPS = { butt: 0, round: 1, square: 2 }, JOINS = { miter: 0, round: 1, bevel: 2 };
function settings(s, stroke, evenodd, noShadow) {
  var m = s.m, c = s.shadow, on = !noShadow && c[3] > 0 && (s.shadowBlur > 0 || s.shadowOffsetX || s.shadowOffsetY), d = stroke ? s.dash : [], sum = d.reduce(function (a, b) { return a + b; }, 0);
  if (!(sum > 0)) d = [];
  return new Float64Array([stroke ? 1 : 0, evenodd ? 1 : 0, s.globalAlpha, OPS[s.op], s.antialias === 'none' ? 1 : 0, s.lineWidth, CAPS[s.lineCap], JOINS[s.lineJoin], s.miterLimit, m[0], m[1], m[2], m[3], m[4], m[5],
    c[0], c[1], c[2], on ? c[3] : 0, s.shadowBlur, s.shadowOffsetX, -s.shadowOffsetY,          // the original's shadow moves up for a positive y
     s.lineDashOffset, d.length].concat(d));
}
function paintOf(style, m, high) {                                        // null: nothing to draw
  if (Array.isArray(style)) return new Float64Array([0].concat(style));
  var p = states.get(style), back = inverse(style instanceof CanvasPattern ? times([1, 0, 0, -1, 0, high], p.m) : m), list;          // observed: a pattern starts at the lower left corner of the canvas, upside down, and the transformation of the context does not count
  if (!back) return null;
  if (style instanceof CanvasPattern) return new Float64Array([4, p.id, 0, 0, p.w, p.h].concat(back, [p.x ? 1 : 0, p.y ? 1 : 0, 1]));
  list = p.stops;
  if (!list.length) return null;
  return new Float64Array(list.reduce(function (a, s) { return a.concat(s); }, [p.kind].concat(p.at, back, [list.length])));
}
function clipOf(x, s) {
  if (!s.clip) return undefined;
  var z = sizeOf(x.canvas);
  if (z[0] !== s.clip.w || z[1] !== s.clip.h) { s.clip = null; return undefined; }          // a function of the script resized the picture
  return s.clip.a;
}
// `track` is in the coordinates of the matrix m (default: the one of the context).
function draw(x, track, stroke, evenodd, paint) {
  var s = st(x).s, t;
  if (!track.d.length || gone(x) || own(x.canvas).pdf && record(x, pdfPath(x, track, settings(s, stroke, evenodd), stroke ? s.stroke : s.fill))) return;
  paint = paint || paintOf(stroke ? s.stroke : s.fill, s.m, sizeOf(x.canvas)[1]);
  if (!paint) return;
  t = new Track(); t.append(s.m, track);
  host.draw(idOf(x), new Float64Array(t.d), settings(s, stroke, evenodd), paint, clipOf(x, s));
}
function pdfPath(x, track, q, style) {
  var p, path = new Float64Array(track.d);
  if (Array.isArray(style)) return ['path', q, path, new Float64Array([0].concat(style))];
  p = states.get(style);
  if (style instanceof CanvasPattern) return ['path', q, path, new Float64Array([4, p.w, p.h, p.x ? 1 : 0, p.y ? 1 : 0].concat(p.m)), picture(p.id, 0, 0, p.w, p.h)];
  return ['path', q, path, new Float64Array(p.stops.reduce(function (a, c) { return a.concat(c); }, [p.kind].concat(p.at, [p.stops.length])))];
}
function pathArgs(x, args) {                                              // ([path][, rule]) -> [track, the rest]
  var o = st(x), a = Array.prototype.slice.call(args);
  return [a[0] instanceof Path2D ? states.get(a.shift()) : o.t, a];
}
call('fill', 0, function () { var p = pathArgs(this, arguments); draw(this, p[0], false, p[1][0] === 'evenodd'); });
call('stroke', 0, function () { draw(this, pathArgs(this, arguments)[0], true, false); });
call('clip', 0, function () {
  var p = pathArgs(this, arguments), s = st(this).s, z = sizeOf(this.canvas), q = settings(s, false, p[1][0] === 'evenodd', true), t = new Track(), a, old;
  if (gone(this) || record(this, ['clip', q, new Float64Array(p[0].d)])) return;
  t.append(s.m, p[0]); a = new Uint8Array(z[0] * z[1]); old = clipOf(this, s);
  host.clip(z[0], z[1], new Float64Array(t.d), q, old, a);
  s.clip = { a: a, w: z[0], h: z[1] };
});
function hit(x, args, stroke) {                                             // observed: the point is in the coordinates of the path, the transformation does not count
  var a = Array.prototype.slice.call(args), t = a[0] instanceof Path2D ? states.get(a.shift()) : st(x).t, p = numbers(a, 2), q = settings(st(x).s, stroke, !stroke && a[2] === 'evenodd', true);
  for (var i = 0; i < 6; i++) q[9 + i] = UNIT[i];
  return finite(p) && t.d.length > 0 && host.hit(new Float64Array(t.d), q, p[0], p[1]);
}
call('isPointInPath', 0, function () { return hit(this, arguments, false); });
call('isPointInStroke', 0, function () { return hit(this, arguments, true); });
function box(args) { var p = numbers(args, 4), t = new Track(); if (!finite(p)) return null; t.rect(UNIT, p[0], p[1], p[2], p[3]); return t; }
call('fillRect', 0, function () { var t = box(arguments); if (t) draw(this, t, false, false); });
call('strokeRect', 0, function () { var t = box(arguments); if (t) draw(this, t, true, false); });
call('clearRect', 0, function () {
  var t = box(arguments), s = st(this).s, q, moved = new Track();
  if (!t || gone(this)) return;
  q = settings(s, false, false, true); q[2] = 1; q[3] = OPS.clear;
  if (own(this.canvas).pdf && record(this, pdfPath(this, t, q, s.plainFill))) return;          // observed: PDF knows no clearing, the rectangle comes out in the fill colour
  moved.append(s.m, t);
  host.draw(idOf(this), new Float64Array(moved.d), q, new Float64Array([0, 0, 0, 0, 1]), clipOf(this, s));
});

function fixed(args, n) { return numbers(args, n).map(function (v) { return isFinite(v) ? v : 0; }); }
call('createLinearGradient', 0, function () { return new CanvasGradient(secret, 1, fixed(arguments, 4)); });
call('createRadialGradient', 0, function () { var p = fixed(arguments, 6); if (p[2] < 0 || p[5] < 0) throw new RangeError('Radius must be non-negative'); return new CanvasGradient(secret, 2, p); });

function mismatch() { var e = new Error('Image or Canvas expected'); e.name = 'TypeMismatchError'; e.code = 17; return e; }
// The picture behind an argument: { id, w, h, keep }; keep holds the owner so that the pixels stay.
function source(v) {
  if (v instanceof CanvasRenderingContext2D) v = v.canvas;
  if (v instanceof Canvas) { var z = sizeOf(v); return z[0] && !own(v).pdf ? { id: own(v).id, w: z[0], h: z[1], keep: v } : null; }
  if (v instanceof Image) { var i = states.get(v); return i.canvas ? source(i.canvas) : null; }
  return null;
}
call('createPattern', 0, function (image, repeat) {
  var s = source(image), kind = repeat === undefined || repeat === null || repeat === '' ? 'repeat' : String(repeat);
  if (!s && image instanceof Canvas) return null;                         // disposed
  if (!s) throw new TypeError('Image or Canvas required');
  if (!/^(repeat|repeat-x|repeat-y|no-repeat)$/.test(kind)) kind = 'repeat';
  if (s.keep instanceof Canvas) { var copy = createCanvas(s.w, s.h), x = copy.getContext('2d'); x.drawImage(s.keep, 0, 0); s = source(copy); }          // later drawing on the source does not change the pattern
  return new CanvasPattern(secret, s.id, s.w, s.h, kind, s.keep);
});
call('drawImage', 0, function (image) {
  var s = source(image), p = numbers(Array.prototype.slice.call(arguments, 1), arguments.length > 5 ? 8 : arguments.length > 3 ? 4 : 2), o = st(this);
  if (arguments.length < 3) throw new TypeError('Invalid arguments');
  if (!s) throw mismatch();
  if (!finite(p) || gone(this)) return;
  if (p.length === 2) p = [0, 0, s.w, s.h, p[0], p[1], s.w, s.h]; else if (p.length === 4) p = [0, 0, s.w, s.h].concat(p);
  var kx = p[6] / p[2], ky = p[7] / p[3];
  if (!p[2] || !p[3] || !p[6] || !p[7]) return;
  if (p[2] < 0) { p[0] += p[2]; p[2] = -p[2]; p[4] += p[6]; p[6] = -p[6]; }
  if (p[3] < 0) { p[1] += p[3]; p[3] = -p[3]; p[5] += p[7]; p[7] = -p[7]; }
  var x0 = Math.max(0, p[0]), y0 = Math.max(0, p[1]), x1 = Math.min(s.w, p[0] + p[2]), y1 = Math.min(s.h, p[1] + p[3]);          // only the part inside the picture is drawn
  if (!(x1 > x0) || !(y1 > y0)) return;
  var dx = p[4] + (x0 - p[0]) * kx, dy = p[5] + (y0 - p[1]) * ky, ix = Math.floor(x0), iy = Math.floor(y0), back = inverse(o.s.m), t = new Track();
  if (!back) return;
  if (own(this.canvas).pdf) {
    ix = Math.ceil(x1) - ix; iy = Math.ceil(y1) - iy;
    record(this, ['image', settings(o.s, false, false), picture(s.id, Math.floor(x0), Math.floor(y0), ix, iy), ix, iy, dx, dy, (x1 - x0) * kx, (y1 - y0) * ky, o.s.imageSmoothingEnabled ? { low: 2, medium: 4, high: 3 }[o.s.imageSmoothingQuality] : 1]);
    return;
  }
  t.rect(UNIT, dx, dy, (x1 - x0) * kx, (y1 - y0) * ky);
  var m = times([1 / kx, 0, 0, 1 / ky, x0 - ix - dx / kx, y0 - iy - dy / ky], back);
  draw(this, t, false, false, new Float64Array([3, s.id, ix, iy, Math.ceil(x1) - ix, Math.ceil(y1) - iy].concat(m, [0, 0, o.s.imageSmoothingEnabled ? 1 : 0])));
});
call('drawImagePromise', 0, function () { var self = this, a = arguments; return new Promise(function (resolve) { resolve(self.drawImage.apply(self, a)); }); });

call('createImageData', 0, function (w, h) { return w !== null && typeof w === 'object' ? new ImageData(w.width, w.height) : new ImageData(w, h); });
function indexSize(message) { var e = new Error(message); e.name = 'IndexSizeError'; e.code = 1; return e; }
function refused() { var e = new Error('The operation is not supported'); e.name = 'NotSupportedError'; e.code = 9; return e; }          // a PDF canvas has no pixels
call('getImageData', 0, function () {
  if (own(this.canvas).pdf) throw refused();
  var p = numbers(arguments, 4).map(function (v) { return Math.trunc(v) || 0; });
  if (!p[2]) throw indexSize('The source width is 0');
  if (!p[3]) throw indexSize('The source height is 0');
  if (p[2] < 0) { p[0] += p[2]; p[2] = -p[2]; }
  if (p[3] < 0) { p[1] += p[3]; p[3] = -p[3]; }
  var d = new Uint8ClampedArray(p[2] * p[3] * 4);
  if (!gone(this)) host.read(idOf(this), p[0], p[1], p[2], p[3], d);
  var out = Object.create(ImageData.prototype); out.width = p[2]; out.height = p[3]; out.data = d;
  return out;
});
function putData(id, d, x, y, sx, sy, sw, sh) { if (id) host.write(id, d.data instanceof Uint8ClampedArray || d.data instanceof Uint8Array ? d.data : new Uint8ClampedArray(d.data), d.width, d.height, x, y, sx, sy, sw, sh); }
call('putImageData', 0, function (d, x, y) {
  if (own(this.canvas).pdf) throw refused();
  if (d === null || typeof d !== 'object' || !d.data) throw new TypeError('ImageData expected');
  var w = Math.trunc(d.width), h = Math.trunc(d.height), p = arguments.length > 3 ? numbers(Array.prototype.slice.call(arguments, 3), 4).map(function (v) { return Math.trunc(v) || 0; }) : [0, 0, w, h];
  if (p[2] < 0) { p[0] += p[2]; p[2] = -p[2]; }
  if (p[3] < 0) { p[1] += p[3]; p[3] = -p[3]; }
  var x0 = Math.max(0, p[0]), y0 = Math.max(0, p[1]), x1 = Math.min(w, p[0] + p[2]), y1 = Math.min(h, p[1] + p[3]);
  if (x1 > x0 && y1 > y0 && d.data.length >= w * h * 4) putData(idOf(this), d, Math.trunc(number(x)) || 0, Math.trunc(number(y)) || 0, x0, y0, x1 - x0, y1 - y0);
});

// ---- text: measured by Core Text; Core Graphics gives the coverage of the letters, as in the original, and the drawing here paints it
var GENERIC = /^(sans-serif|serif|monospace|cursive|fantasy|system-ui)$/i, REGISTERED = Object.create(null), fonts = 0;          // fonts: counts changes of REGISTERED
function fontOf(text) {                                                   // observed: everything after the size is one font name (a list, a generic name and an unknown one are Helvetica); only "bold" and "italic" count; pt is px
  var m = /^\s*((?:[\w-]+\s+)*?)(\d+\.?\d*|\.\d+)(?:px|pt)(?:\s*\/\s*[\w.%]+)?\s+(.+?)\s*$/i.exec(text);
  if (!m) return { size: 10, bold: false, italic: false, name: 'Helvetica' };
  var name = m[3].replace(/^(['"])(.*)\1$/, '$2'), known = REGISTERED[name.toLowerCase()];
  return { size: Number(m[2]), bold: /(^|\s)bold\s/i.test(m[1]), italic: /(^|\s)italic\s/i.test(m[1]), name: known ? known.name : GENERIC.test(name) ? 'Helvetica' : name };
}
function layout(x, text) {
  var s = st(x).s, f = s.face && s.face.at === fonts ? s.face : (s.face = fontOf(s.font)), r = f.size > 0 ? host.text(String(text), f.name, f.size, f.bold, f.italic) : [0, 0, 0, 0, 0, 0, 0, 0];
  f.at = fonts;
  if (!r) throw unsupported('text drawing on this system');
  var width = r[0], right = s.textAlign === 'right' || s.textAlign === 'end';          // observed: the direction changes nothing
  return { width: width, up: r[1], down: r[2], box: r.slice(3, 7), pictures: r[7], dx: s.textAlign === 'center' ? -width / 2 : right ? -width : 0,
    dy: { alphabetic: 0, top: r[1], hanging: r[1] * 0.8, middle: (r[1] - r[2]) / 2, bottom: -r[2], ideographic: -r[2] }[s.textBaseline] };
}
function writeText(x, args, stroke) {
  var p = numbers(Array.prototype.slice.call(args, 1), 2), o = st(x), s = o.s, text = args[0];   // observed: a maximal width changes nothing
  if (typeof text !== 'string' || text === '' || !finite(p)) return;          // observed: what is no string draws nothing
  if (gone(x)) return;
  var l = layout(x, text), q = settings(s, stroke, false), px = p[0] + l.dx, py = p[1] + l.dy, m = times(s.m, [1, 0, 0, 1, px, py]), z = sizeOf(x.canvas), paint = new Float64Array([0].concat(stroke ? s.plainStroke : s.plainFill));          // observed: a gradient or pattern does not count, the last colour does
  if (record(x, ['text', q, paint, px, py, String(text), s.face.name, s.face.size, s.face.bold, s.face.italic])) return;
  lettersOf(x, s, q, paint, l, m, px, py, String(text), z, stroke);
  if (!l.pictures) return;
  var d = new Uint8ClampedArray(z[0] * z[1] * 4), c, y, i, a, old = { m: s.m, alpha: s.globalAlpha };          // emoji: pictures of the font; observed: neither the colour nor globalAlpha changes them
  host.text(String(text), s.face.name, s.face.size, s.face.bold, s.face.italic, new Uint8Array(d.buffer), z[0], z[1], m[0], m[1], m[2], m[3], m[4], m[5]);
  for (i = 0; i < d.length; i += 4) { a = d[i + 3]; if (a && a < 255) { d[i] = d[i] * 255 / a; d[i + 1] = d[i + 1] * 255 / a; d[i + 2] = d[i + 2] * 255 / a; } }
  c = createCanvas(z[0], z[1]); putData(own(c).id, { width: z[0], height: z[1], data: d }, 0, 0, 0, 0, z[0], z[1]);
  s.m = UNIT; s.globalAlpha = 1;
  try { x.drawImage(c, 0, 0); } finally { s.m = old.m; s.globalAlpha = old.alpha; c.dispose(); }
}
function lettersOf(x, s, q, paint, l, m, px, py, text, z, stroke) {
  var b = l.box, xs = [], ys = [], far = q[18] > 0 ? s.shadowBlur + Math.max(Math.abs(s.shadowOffsetX), Math.abs(s.shadowOffsetY)) + 3 : 0, near = 2;
  if (!(b[0] + b[1] > 0) && !(b[2] + b[3] > 0)) return;                    // only spaces or emoji
  if (stroke) near += s.lineWidth * Math.max(1, s.lineJoin === 'miter' ? s.miterLimit : 1, s.lineCap === 'square' ? 1.5 : 1) / 2 * Math.max(Math.hypot(m[0], m[1]), Math.hypot(m[2], m[3]));
  [[-b[0], -b[2]], [b[1], -b[2]], [-b[0], b[3]], [b[1], b[3]]].forEach(function (c) { xs.push(m[0] * c[0] + m[2] * c[1] + m[4]); ys.push(m[1] * c[0] + m[3] * c[1] + m[5]); });
  var x0 = Math.floor(Math.max(-far, Math.min.apply(null, xs) - near)), y0 = Math.floor(Math.max(-far, Math.min.apply(null, ys) - near)), x1 = Math.ceil(Math.min(z[0] + far, Math.max.apply(null, xs) + near)), y1 = Math.ceil(Math.min(z[1] + far, Math.max.apply(null, ys) + near)), w = x1 - x0, h = y1 - y0;
  if (!(w > 0) || !(h > 0)) return;
  var mask = new Uint8Array(w * h);
  if (!host.mask(q, text, s.face.name, s.face.size, s.face.bold, s.face.italic, px, py, x0, y0, w, h, mask)) throw unsupported('text drawing on this system');
  host.draw(idOf(x), undefined, q, paint, clipOf(x, s), mask, x0, y0, w, h);
}
call('fillText', 0, function () { writeText(this, arguments, false); });
call('strokeText', 0, function () { writeText(this, arguments, true); });
call('measureText', 0, function (text) {
  var l = layout(this, typeof text === 'string' ? text : '');
  return { width: l.width, actualBoundingBoxLeft: l.box[0] - l.dx, actualBoundingBoxRight: l.box[1] + l.dx, actualBoundingBoxAscent: l.box[2] - l.dy, actualBoundingBoxDescent: l.box[3] + l.dy,
    emHeightAscent: l.up - l.dy, emHeightDescent: l.down + l.dy, fontBoundingBoxAscent: l.up - l.dy, fontBoundingBoxDescent: l.down + l.dy,
    alphabeticBaseline: l.dy - l.up, hangingBaseline: l.dy - l.up * 0.8, ideographicBaseline: l.down + l.dy };
});
call('addPage', 0, function (w, h) {                                      // the settings start again; a size that is no number of pixels is the one before
  var o = own(this.canvas), z = sizeOf(this.canvas), old = o.id;
  if (!o.pdf || !old) return;
  w = pixels(w, z[0]); h = pixels(h, z[1]);
  if (w !== z[0] || h !== z[1]) { o.id = newImage(w, h); hold(this.canvas, o.id); xxt.drop(this.canvas, old); }
  o.pdf.push(['page', w, h]); reset(this);
});
call('beginTag', 0, function () {}); call('endTag', 0, function () {});     // observed: they change nothing in the document

// ---- Image, loadImage, fonts
function Image() {
  if (!(this instanceof Image)) throw new TypeError("Class constructor Image cannot be invoked without 'new'");
  states.set(this, { canvas: null, mode: 1, turn: 0 }); shown(this, null); this._originalSource = undefined; this.onload = null; this.onerror = null;
}
function loaded(canvas) { var i = Object.create(Image.prototype); states.set(i, { canvas: null, mode: 1, turn: 0 }); shown(i, canvas); return i; }          // what loadImage gives: without source and handlers, as in the original
function shown(img, canvas) { var z = canvas ? sizeOf(canvas) : [0, 0]; states.get(img).canvas = canvas; img.width = z[0]; img.height = z[1]; img.naturalWidth = z[0]; img.naturalHeight = z[1]; img.complete = !!canvas; if (canvas) hide(img, '__xxt_native_image', { value: NATIVE, writable: true, configurable: true }); }
hide(Image, 'MODE_IMAGE', { value: 1, enumerable: true, configurable: true }); hide(Image, 'MODE_MIME', { value: 2, enumerable: true, configurable: true });
function decode(v) {                                                      // Buffer, bytes, data: URL or path -> a canvas; null: no picture
  var r;
  if (typeof v === 'string') {
    var m = /^data:[^,]*?(;base64)?,/i.exec(v);
    if (m) v = m[1] ? Buffer.from(v.slice(m[0].length), 'base64') : Buffer.from(decodeURIComponent(v.slice(m[0].length)), 'latin1');
    else { r = xxt.call('image', 'load_file', [v.replace(/^file:\/\//, '')]); if (Array.isArray(r)) r = r[0]; return r instanceof CanvasRenderingContext2D ? r.canvas : null; }
  }
  if (!ArrayBuffer.isView(v) && !(v instanceof ArrayBuffer)) return null;
  r = xxt.call('image', 'load_data', [v]);
  if (Array.isArray(r)) r = r[0];
  return r instanceof CanvasRenderingContext2D ? r.canvas : null;
}
hide(Image.prototype, 'src', { get: function () { return this._originalSource; }, set: function (v) {          // observed: the picture is there only later; onload or onerror tells when
  var self = this, s = states.get(this), turn = ++s.turn; this._originalSource = v; shown(this, null);
  if (v === '' || v === undefined || v === null) return;
  loadImage(v).then(function (i) { if (s.turn !== turn) return; shown(self, i instanceof Canvas ? i : states.get(i).canvas); hide(self, '__xxt_native_imageJPEGData', { value: undefined, writable: true, configurable: true }); if (typeof self.onload === 'function') self.onload(); },
    function (e) { if (s.turn === turn && typeof self.onerror === 'function') self.onerror(e); });
}, configurable: true });
getter(Image.prototype, 'dataMode', function () { return states.get(this).mode; }, function (v) { if (v === 1 || v === 2) states.get(this).mode = v; });
function loadImage(src) {
  return new Promise(function (resolve, reject) {
    if (src instanceof Image || src instanceof Canvas) return resolve(src);
    var bad = function () { return new Error(typeof src === 'string' && !/^data:/i.test(src) ? 'Failed to load image: ' + src : 'Failed to load image'); };
    var done = function (v) { var c; try { c = decode(v); } catch (e) { c = null; } if (!c) return reject(bad()); resolve(loaded(c)); };
    if (src && typeof src === 'object' && typeof src.href === 'string') src = src.href;
    if (typeof src !== 'string' && !ArrayBuffer.isView(src) && !(src instanceof ArrayBuffer)) return reject(new Error('Invalid image source'));
    if (typeof src === 'string' && /^https?:/i.test(src)) { internal.global.fetch(src).then(function (r) { if (!r.ok) throw new Error('Server responded with ' + r.status); return r.arrayBuffer(); }).then(function (b) { done(Buffer.from(b)); }).catch(reject); return; }
    done(src);
  });
}
var loadCanvas = function (src) {                                             // a global of the original, not a member of the module: like loadImage, but gives a canvas
  return loadImage(src).then(function (i) { if (i instanceof Canvas) return i; i = states.get(i).canvas; delete i.rotate90; return i; }, function (e) { if (/^Failed to load image/.test(e.message)) e.message = 'Failed to load image'; throw e; });
}.bind();                                                               // bound: its text is that of a native function
hide(loadCanvas, 'name', { value: '' }); hide(loadCanvas, 'length', { value: 0 });
function registerFont(path, face) {                                       // a font file for this process, under its own family name and under face.family; it also counts for contexts whose font was set before
  if (path === undefined || path === null) throw new TypeError('Invalid font path');
  if (face === null || typeof face !== 'object') throw new TypeError('Invalid options');
  if (typeof path !== 'string' || !path) throw new TypeError('Invalid font path');
  if (typeof face.family !== 'string' || !face.family) throw new TypeError('Invalid family');
  path = path.replace(/^file:\/\//, '');
  if (!internal.builtin('fs').existsSync(path)) throw new TypeError('Invalid font path');
  var name = host.font(path);
  if (name === null) throw unsupported('registerFont on this system');
  if (!name) throw new TypeError('Invalid font');
  REGISTERED[face.family.toLowerCase()] = { name: name, path: path }; fonts++;
}
function deregisterAllFonts() { Object.keys(REGISTERED).forEach(function (k) { host.font(REGISTERED[k].path, 1); delete REGISTERED[k]; }); fonts++; }

// ---- what the script's image functions do, under the names of the original
function fromId(id) {                                                     // the context of an image object handed over by the script
  if (!host.size(id)) return null;
  return new Canvas(secret, id, 'image').getContext('2d');
}
function forward(names, hidden, later, finish) {                         // "name=method of the image/length ..."; later: a promise, as in the original (2: the work is done after the call has returned); finish(context, answer): what it gives
  names.split(' ').forEach(function (item) {
    var m = /^([^=\/]+)(?:=([^\/]+))?(?:\/(\d+))?$/.exec(item), lua = m[2] || m[1];
    call(m[1], Number(m[3] || 0), function () {
      var self = this, args = [this].concat(Array.prototype.slice.call(arguments)), run = function () { st(self); var r = xxt.call('$m', lua, args); return finish ? finish(self, r, args) : r; };
      return later === 2 ? Promise.resolve().then(run) : later ? new Promise(function (resolve) { resolve(run()); }) : run();
    }, hidden);
  });
}
function self(x) { return x; }
function nothing() {}
function orNull(x, r) { return r === undefined ? null : r; }
function point(x, r) { return Array.isArray(r) && r[0] >= 0 ? r : null; }                      // [x, y] or null
function truth(x, r) { return r === true; }
function bytes(x, r) { if (typeof r === 'string') r = Buffer.from(r); if (Buffer.isBuffer(r)) return r; throw new Error(Array.isArray(r) && r[1] ? String(r[1]) : 'Failed to encode the canvas'); }
function guarded(names, hidden, finish, empty) {                          // a wrong or missing argument: the answer for "nothing found" instead of an error
  names.split(' ').forEach(function (item) {
    forward(item, hidden, true, finish); var name = item.split('=')[0], run = C2D[name];
    call(name, 0, function () { var x = this; return run.apply(x, arguments).catch(function (e) { if (/^bad argument/.test(e.message)) return empty; throw e; }); }, hidden);
  });
}
[['findColor', false], ['find_color', true]].forEach(function (p) {
  guarded(p[0] + '=find_color', p[1], point, null); var run = C2D[p[0]];
  call(p[0], 0, function (list, o) {                                      // (points[, similarity[, left, top, right, bottom]]) or (points, { similarity, left, top, right, bottom })
    if (own(this.canvas).pdf) return Promise.resolve(null);
    if (o === null || typeof o !== 'object') return run.apply(this, arguments);
    var z = sizeOf(this.canvas), or = function (v, d) { return v === undefined ? d : v; };
    return run.call(this, list, or(o.similarity, 100), or(o.left, 0), or(o.top, 0), or(o.right, z[0] - 1), or(o.bottom, z[1] - 1));
  }, p[1]);
});
guarded('matchColors=is_colors', false, truth, false); guarded('is_colors is_color=is_colors', true, truth, false);
call('getPixelColor', 0, function (x, y) {                                // 0xAARRGGBB with the colour multiplied by the alpha, 0 outside
  var d = new Uint8ClampedArray(4), p = [Math.trunc(number(x)) || 0, Math.trunc(number(y)) || 0];
  if (gone(this) || own(this.canvas).pdf) return 0;
  host.read(idOf(this), p[0], p[1], 1, 1, d);
  var a = d[3], k = function (v) { return Math.round(v * a / 255); };
  return ((a << 24 | k(d[0]) << 16 | k(d[1]) << 8 | k(d[2])) >>> 0);
});
call('setPixelColor', 0, function (x, y, c) { c = number(c); if (isFinite(c) && !own(this.canvas).pdf) putData(idOf(this), { width: 1, height: 1, data: [c >>> 16 & 255, c >>> 8 & 255, c & 255, c >>> 24 & 255] }, Math.trunc(number(x)) || 0, Math.trunc(number(y)) || 0, 0, 0, 1, 1); });
call('replaceColor', 0, function (from, to) {                             // observed: only pixels of exactly this colour, a similarity changes nothing; without alpha the colours are opaque
  var x = this, solid = function (c) { c = number(c); return isFinite(c) ? (c >>> 24 ? c >>> 0 : (c | 0xff000000) >>> 0) : null; }, a = solid(from), b = solid(to);
  return new Promise(function (resolve) { st(x); if (a !== null && b !== null) xxt.call('$m', 'replace_color', [x, a, b]); resolve(); });
});
forward('binarize=binaryzation', false, true, nothing);
(function () { var run = C2D.binarize; call('binarize', 0, function (rules) { return rules === undefined ? Promise.resolve() : run.apply(this, arguments); }); })();      // observed: without rules the picture stays as it is
guarded('toMatrix=to_matrix dmOCR=dm_ocr dmFindStr=dm_find_str', false, orNull, null);
forward('qrDecode=qr_decode', false, true, orNull);
forward('scanCode=qr_scan', false, true);
function readings(x, r) {                                                 // [text, rows]: the rows are an array here (in Lua they carry the whole text too), each as the original lists it
  var l = [], i, v = Array.isArray(r) ? r[1] : null;
  if (!v || typeof v !== 'object') return r;
  if (!Array.isArray(v)) { for (i = 1; v[i] !== undefined; i++) l.push(v[i]); v = l; }
  r[1] = v.map(function (o) {
    if (o === null || typeof o !== 'object') return o;
    var n = {};
    ['text', 'confidence', 'x', 'y', 'w', 'h'].concat(Object.keys(o)).forEach(function (k) { if (o[k] !== undefined) n[k] = o[k]; });
    return n;
  });
  return r;
}
forward('appleOCR=apple_ocr', false, true, readings);
forward('apple_ocr ocr_text/2', true, true, readings);
(function () {                                                             // observed: Paddle reads unless another engine is named; the language is a folder in "models"
  var run = C2D.ocr_text;
  call('ocr_text', 2, function (o) {
    var x = this, a = Array.prototype.slice.call(arguments), q = {}, name;
    if (o !== null && typeof o === 'object' && !Array.isArray(o)) Object.keys(o).forEach(function (k) { q[k] = o[k]; }); else if (typeof o === 'string') q.lang = o;
    name = typeof q.engine === 'string' ? q.engine.toLowerCase() : 'paddle';
    if (name !== 'paddle' && ['apple', 'vision', 'text', 'tesseract'].indexOf(name) < 0) return Promise.reject(new Error('ocr_text unknown engine `' + q.engine + '`'));
    q.engine = name; if (name === 'paddle' && typeof q.lang !== 'string') delete q.lang;
    a[0] = q;
    return run.apply(x, a).catch(function (e) { e.message = e.message.replace(/^(?:'?:ocr_text'? )+/, 'ocr_text '); throw e; });
  }, true);
})();
forward('find_image/6 copy crop/4 save_to_png_file/1 save_to_jpeg_file/2', true, true);
forward('png_data jpeg_data/1', true, true, bytes);
forward('turn_left turn_right turn_upsidedown turn_upondown', true, true, self);
forward('size', true);
(function () { var run = C2D.size; call('size', 0, function () { return gone(this) ? [0, 0] : run.apply(this, arguments); }, true); })();          // [0, 0] after dispose()
forward('cv_resize', false, 2, self);
function flat(x) { var z = sizeOf(x.canvas), d = new Uint8ClampedArray(z[0] * z[1] * 4), i, a; host.read(idOf(x), 0, 0, z[0], z[1], d); for (i = 0; i < d.length; i += 4) { a = d[i + 3]; if (a === 255) continue; d[i] = d[i] * a / 255; d[i + 1] = d[i + 1] * a / 255; d[i + 2] = d[i + 2] * a / 255; d[i + 3] = 255; } host.write(idOf(x), d, z[0], z[1], 0, 0, 0, 0, z[0], z[1]); return x; }
['cv_binarize', 'cv_binaryzation', 'cv_binarization'].forEach(function (n) {          // transparent pixels count as black and come out opaque
  var run = function (x, args) { xxt.call('$m', n, [flat(x)].concat(Array.prototype.slice.call(args))); return x; };
  call(n, 0, function () { var x = this, a = arguments; return Promise.resolve().then(function () { return run(x, a); }); });
  call(n + '_copy', 0, function () { var a = arguments; return this.copy().then(function (c) { return run(c, a).canvas; }); });          // observed: the copies are canvases, not contexts
});
function resized(x, w, h) {                                               // the picture in another size, drawn like drawImage does
  var z = sizeOf(x.canvas), size = function (v) { v = Math.trunc(number(v)); if (!(v >= 1) || !isFinite(v)) throw new Error('resize: the size must be positive numbers'); return v; };
  if (w !== null && typeof w === 'object') { h = w.height; w = w.width; }
  var c = createCanvas(size(w), size(h)).getContext('2d'); c.drawImage(x, 0, 0, z[0], z[1], 0, 0, c.canvas.width, c.canvas.height);
  return c;
}
call('resize_copy', 2, function (w, h) { var x = this; return new Promise(function (resolve) { resolve(resized(x, w, h)); }); }, true);
call('resize', 2, function (w, h) {
  var x = this;
  return Promise.resolve().then(function () { var c = resized(x, w, h), z = sizeOf(c.canvas); xxt.call('$m', 'resize', [x, z[0], z[1]]); putData(idOf(x), c.getImageData(0, 0, z[0], z[1]), 0, 0, 0, 0, z[0], z[1]); c.canvas.dispose(); reset(x); return x; });          // observed: the settings start again
}, true);
var findImage = C2D.find_image;
call('find_image', 6, function (image) { return image === undefined || image === null ? Promise.reject(new Error("':find_image' need template image")) : findImage.apply(this, arguments); }, true);
forward('cv_resize_copy', false, true, function (x, r) { return r instanceof CanvasRenderingContext2D ? r.canvas : r; });
forward('cv_find_image_old cv_find_image cv_find_polygon cv_compare_image cv_to_shapes cv_find_shapes cv_detect_templates', false, true);
forward('paddle_ocr paddleOcr=paddle_ocr paddleOCR=paddle_ocr', false, true, readings);
forward('tessOCR=tess_ocr tessOcr=tess_ocr tess_ocr', false, true);
guarded('compare_image=cv_compare_image', true, orNull, null);
['paddle_ocr_init', 'paddleOcrInit', 'paddleOCRInit'].forEach(function (n) {          // the models for paddle_ocr: image.cv.paddle_ocr_init of the script
  call(n, 0, function () { var a = Array.prototype.slice.call(arguments); return new Promise(function (resolve) { var r = xxt.call('image.cv', 'paddle_ocr_init', a); if (Array.isArray(r) && !r[0]) throw new Error(String(r[1])); resolve(r); }); });
});
forward('find_polygon=cv_find_polygon to_shapes=cv_to_shapes find_shapes=cv_find_shapes detect_templates=cv_detect_templates', true, true);
(function () {                                                             // a PDF canvas and a disposed one have no picture: the copy is empty
  var run = C2D.copy;
  call('copy', 0, function () { var x = this, z = sizeOf(this.canvas); return gone(this) || own(this.canvas).pdf ? Promise.resolve().then(function () { return createCanvas(z[0], z[1]).getContext('2d'); }) : run.apply(x, arguments); }, true);
})();
var crop = C2D.crop;
call('crop', 4, function () { return arguments.length ? crop.apply(this, arguments) : this.copy(); }, true);
// Lua methods the original does not have on its contexts, kept for scripts written for an earlier version of this app (images were objects with the Lua methods).
forward('width height pixel set_pixel png get_color color_of_point set_color replace_color draw_image is_destroyed to_matrix merge compare binaryzation binarization dm_ocr dm_find_str qr_decode qr_scan cv_to_mat save_to_album save_to_album_safe ' +
  'new_cgimage new_uiimage detect_rectangles apple_register_translation destroy', true);
hide(C2D, '__handle', { get: function () { return idOf(this); }, configurable: true }); hide(C2D, '__type', { value: 'image_object', configurable: true });
hide(C2D, '__get', { value: function (name) { return xxt.call('$g', String(name), [this]); }, configurable: true });
hide(C2D, '__release', { value: function () { this.canvas.dispose(); }, configurable: true });

var OWN = ['fillStyle', 'strokeStyle', 'lineWidth', 'globalAlpha', 'lineCap', 'lineJoin', 'miterLimit', 'globalCompositeOperation', 'textAlign', 'textBaseline', 'shadowColor', 'shadowBlur', 'shadowOffsetX', 'shadowOffsetY', 'lineDashOffset',
  'imageSmoothingEnabled', 'imageSmoothingQuality', 'font', 'canvas'];
function shownAs(names) { return function toJSON() { var self = this, o = {}; names.forEach(function (n) { o[n] = self[n]; }); return o; }; }
hide(C2D, 'toJSON', { value: shownAs(OWN), configurable: true });

function createCanvas(w, h, kind) {
  var pdf = typeof kind === 'string' && kind.toLowerCase() === 'pdf', c; w = pixels(w, 300); h = pixels(h, 150);
  c = new Canvas(secret, newImage(w, h), pdf ? 'pdf' : 'image', true);
  if (pdf) own(c).pdf = [['page', w, h]];
  return c;
}
function createImageData(a, b, c) { return new ImageData(a, b, c); }
hide(createCanvas, 'length', { value: 3 }); hide(createImageData, 'length', { value: 0 }); hide(registerFont, 'length', { value: 2 });
exports.fromId = fromId; exports.loadCanvas = loadCanvas;
exports.isCanvas = function (v) { return v instanceof Canvas; };
exports.canvas = { createCanvas: createCanvas, createImageData: createImageData, loadImage: loadImage, Canvas: Canvas, CanvasGradient: CanvasGradient, CanvasPattern: CanvasPattern, Path2D: Path2D, Image: Image, ImageData: ImageData,
  CanvasRenderingContext2D: CanvasRenderingContext2D, DOMMatrix: undefined, registerFont: registerFont, deregisterAllFonts: deregisterAllFonts };
