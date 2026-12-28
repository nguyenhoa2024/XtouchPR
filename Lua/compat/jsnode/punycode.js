// require('punycode'): RFC 3492 and the IDNA helpers, with the names of punycode.js 2.
var base = 36, tMin = 1, tMax = 26, skew = 38, damp = 700, initialBias = 72, initialN = 128;
function fail(type) { var messages = { 'overflow': 'Overflow: input needs wider integers to process', 'not-basic': 'Illegal input >= 0x80 (not a basic code point)', 'invalid-input': 'Invalid input' }; throw new RangeError(messages[type]); }
function given(v, name) { if (v === undefined || v === null) throw new TypeError("Cannot read properties of " + v + " (reading '" + name + "')"); return v; }
function ucs2decode(s) {
  given(s, 'length');
  var out = [];
  for (var i = 0; i < s.length; i++) {
    var c = s.charCodeAt(i);
    if (c >= 0xd800 && c <= 0xdbff && i + 1 < s.length) { var d = s.charCodeAt(i + 1); if ((d & 0xfc00) === 0xdc00) { out.push(((c & 0x3ff) << 10) + (d & 0x3ff) + 0x10000); i++; continue; } }
    out.push(c);
  }
  return out;
}
function ucs2encode(points) { try { return String.fromCodePoint.apply(null, points); } catch (e) { if (e instanceof RangeError) throw new RangeError('Invalid code point'); throw e; } }
function digitOf(c) { return c >= 0x30 && c < 0x3a ? 26 + (c - 0x30) : c >= 0x41 && c < 0x5b ? c - 0x41 : c >= 0x61 && c < 0x7b ? c - 0x61 : base; }
function charOf(d) { return d + 22 + 75 * (d < 26); }
function adapt(delta, count, first) {
  var k = 0;
  delta = first ? Math.floor(delta / damp) : delta >> 1;
  delta += Math.floor(delta / count);
  for (; delta > ((base - tMin) * tMax) >> 1; k += base) delta = Math.floor(delta / (base - tMin));
  return Math.floor(k + (base - tMin + 1) * delta / (delta + skew));
}
function decode(input) {
  var out = [], n = initialN, i = 0, bias = initialBias, basic = input.lastIndexOf('-'), j;
  if (basic < 0) basic = 0;
  for (j = 0; j < basic; j++) { if (input.charCodeAt(j) >= 0x80) fail('not-basic'); out.push(input.charCodeAt(j)); }
  for (var at = basic > 0 ? basic + 1 : 0; at < input.length; ) {
    var old = i;
    for (var w = 1, k = base; ; k += base) {
      if (at >= input.length) fail('invalid-input');
      var digit = digitOf(input.charCodeAt(at++));
      if (digit >= base) fail('invalid-input');
      if (digit > Math.floor((0x7fffffff - i) / w)) fail('overflow');
      i += digit * w;
      var t = k <= bias ? tMin : k >= bias + tMax ? tMax : k - bias;
      if (digit < t) break;
      if (w > Math.floor(0x7fffffff / (base - t))) fail('overflow');
      w *= base - t;
    }
    var len = out.length + 1;
    bias = adapt(i - old, len, old === 0);
    if (Math.floor(i / len) > 0x7fffffff - n) fail('overflow');
    n += Math.floor(i / len); i %= len;
    out.splice(i++, 0, n);
  }
  return String.fromCodePoint.apply(null, out);
}
function encode(input) {
  var out = [], points = ucs2decode(input), n = initialN, delta = 0, bias = initialBias, i;
  for (i = 0; i < points.length; i++) if (points[i] < 0x80) out.push(String.fromCharCode(points[i]));
  var basic = out.length, handled = basic;
  if (basic) out.push('-');
  while (handled < points.length) {
    var m = 0x7fffffff;
    for (i = 0; i < points.length; i++) if (points[i] >= n && points[i] < m) m = points[i];
    if (m - n > Math.floor((0x7fffffff - delta) / (handled + 1))) fail('overflow');
    delta += (m - n) * (handled + 1); n = m;
    for (i = 0; i < points.length; i++) {
      var c = points[i];
      if (c < n && ++delta > 0x7fffffff) fail('overflow');
      if (c === n) {
        var q = delta;
        for (var k = base; ; k += base) {
          var t = k <= bias ? tMin : k >= bias + tMax ? tMax : k - bias;
          if (q < t) break;
          out.push(String.fromCharCode(charOf(t + (q - t) % (base - t))));
          q = Math.floor((q - t) / (base - t));
        }
        out.push(String.fromCharCode(charOf(q)));
        bias = adapt(delta, handled + 1, handled === basic);
        delta = 0; handled++;
      }
    }
    delta++; n++;
  }
  return out.join('');
}
function mapDomain(domain, fn) {
  var parts = given(domain, 'split').split('@'), result = '';
  if (parts.length > 1) { result = parts[0] + '@'; domain = parts[1]; }
  domain = domain.replace(/[\u3002\uFF0E\uFF61]/g, '.');
  return result + domain.split('.').map(fn).join('.');
}
function toUnicode(input) { return mapDomain(input, function (s) { return /^xn--/.test(s) ? decode(s.slice(4).toLowerCase()) : s; }); }
function toASCII(input) { return mapDomain(input, function (s) { return /[^\0-\x7F]/.test(s) ? 'xn--' + encode(s) : s; }); }
module.exports = { version: '2.1.0', ucs2: { decode: ucs2decode, encode: ucs2encode }, decode: decode, encode: encode, toASCII: toASCII, toUnicode: toUnicode };
