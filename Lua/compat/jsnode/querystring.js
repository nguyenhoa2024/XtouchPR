// require('querystring') as XXTouch 1.3.8 answers (asked 2026-12-26).
internal.require('util');      // the UTF-8 helpers
function escape(str) { return encodeURIComponent(str); }
function unescapeBuffer(s) {
  var out = [], B = internal.require('buffer').Buffer;
  for (var i = 0; i < s.length; i++) {
    var c = s.charCodeAt(i);
    if (c === 37 && i + 2 < s.length + 0 && /^[0-9a-fA-F]{2}$/.test(s.substr(i + 1, 2))) { out.push(parseInt(s.substr(i + 1, 2), 16)); i += 2; }
    else if (c < 128) out.push(c);
    else { var b = internal.utf8Encode(c >= 0xd800 && c <= 0xdbff ? s.slice(i, ++i + 1) : s[i]); for (var k = 0; k < b.length; k++) out.push(b[k]); }
  }
  return B.from(out);
}
function unescape(s, decodeSpaces) { s = String(s); try { return decodeURIComponent(s); } catch (e) { return unescapeBuffer(s).toString(); } }
function primitive(v) { return typeof v === 'string' ? v : typeof v === 'number' && isFinite(v) ? '' + v : typeof v === 'bigint' ? '' + v : typeof v === 'boolean' ? (v ? 'true' : 'false') : ''; }
function stringify(obj, sep, eq, options) {
  if (sep === undefined || sep === null) sep = '&';
  if (eq === undefined || eq === null) eq = '=';
  var encode = options && typeof options.encodeURIComponent === 'function' ? options.encodeURIComponent : escape;
  if (obj === null || typeof obj !== 'object') return '';
  var keys = Object.keys(obj), fields = [];
  for (var i = 0; i < keys.length; i++) {
    var key = keys[i], value = obj[key], ks = encode(primitive(key)) + eq;
    if (Array.isArray(value)) { for (var j = 0; j < value.length; j++) fields.push(ks + encode(primitive(value[j]))); }
    else fields.push(ks + encode(primitive(value)));
  }
  return fields.join(sep);
}
function parse(qs, sep, eq, options) {
  var obj = Object.create(null);
  if (typeof qs !== 'string' || qs.length === 0) return obj;
  sep = sep === undefined || sep === null ? '&' : String(sep); eq = eq === undefined || eq === null ? '=' : String(eq);
  var max = options && typeof options.maxKeys === 'number' ? options.maxKeys : 1000, decode = options && typeof options.decodeURIComponent === 'function' ? options.decodeURIComponent : unescape;
  var parts = qs.split(sep);
  if (max > 0 && parts.length > max) parts = parts.slice(0, max);
  function dec(s) { s = s.replace(/\+/g, ' '); if (s.indexOf('%') < 0 && decode === unescape) return s; try { return decode(s); } catch (e) { return unescape(s); } }
  for (var i = 0; i < parts.length; i++) {
    var part = parts[i], at = part.indexOf(eq), key, value;
    if (part.length === 0) continue;
    if (at >= 0) { key = dec(part.slice(0, at)); value = dec(part.slice(at + eq.length)); } else { key = dec(part); value = ''; }
    if (!(key in obj)) obj[key] = value;
    else if (Array.isArray(obj[key])) obj[key].push(value);
    else obj[key] = [obj[key], value];
  }
  return obj;
}
module.exports = { escape: escape, unescape: unescape, parse: parse, stringify: stringify, decode: parse, encode: stringify };
