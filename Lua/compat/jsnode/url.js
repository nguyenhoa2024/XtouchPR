// require('url'): URL and URLSearchParams after the WHATWG URL standard, and Node's older parse/format/resolve.
internal.require('util');      // the UTF-8 helpers
var punycode = internal.require('punycode'), querystring = internal.require('querystring');
var special = { 'http:': 80, 'https:': 443, 'ws:': 80, 'wss:': 443, 'ftp:': 21, 'file:': null };
function invalid(input, base) { var e = internal.coded(TypeError, 'ERR_INVALID_URL', 'Invalid URL: ' + input); e.input = input; if (base !== undefined) e.base = base; return e; }
function encodeSet(s, keep) {      // percent-encodes what is not in `keep` (a regular expression of one ASCII character); "%" stays
  var out = '';
  for (var i = 0; i < s.length; i++) {
    var c = s.charCodeAt(i);
    if (c >= 0x20 && c < 0x7f && (c > 0x20 || keep === keepOpaque) && keep.test(s[i])) { out += s[i]; continue; }
    var bytes = internal.utf8Encode(c >= 0xd800 && c <= 0xdbff && i + 1 < s.length ? s.slice(i, ++i + 1) : s[i]);
    for (var k = 0; k < bytes.length; k++) out += '%' + (bytes[k] < 16 ? '0' : '') + bytes[k].toString(16).toUpperCase();
  }
  return out;
}
var keepPath = /[^"#<>?`{}^]/, keepQuery = /[^"#<>]/, keepSpecialQuery = /[^"#<>']/, keepFragment = /[^"<>`]/, keepUser = /[^"#<>?`{}\/:;=@\[\\\]^|]/, keepOpaque = /./;
function percentDecode(s) { return /%[0-9a-fA-F]{2}/.test(s) ? internal.require('buffer').Buffer.from(querystring.unescapeBuffer(s)).toString() : s; }
function ipv4(host) {      // null: not a number address; false: invalid
  var parts = host.split('.');
  if (parts[parts.length - 1] === '' && parts.length > 1) parts.pop();
  var last = parts[parts.length - 1];
  if (!/^(0[xX][0-9a-fA-F]*|[0-9]+)$/.test(last)) return null;
  if (parts.length > 4) return false;
  var nums = [];
  for (var i = 0; i < parts.length; i++) {
    var p = parts[i], n;
    if (p === '') return false;
    if (/^0[xX][0-9a-fA-F]*$/.test(p)) n = p.length === 2 ? 0 : parseInt(p.slice(2), 16);
    else if (/^0[0-7]*$/.test(p)) n = p.length === 1 ? 0 : parseInt(p, 8);
    else if (/^[0-9]+$/.test(p)) n = parseInt(p, 10);
    else return false;
    nums.push(n);
  }
  for (i = 0; i < nums.length - 1; i++) if (nums[i] > 255) return false;
  if (nums[nums.length - 1] >= Math.pow(256, 5 - nums.length)) return false;
  var value = nums[nums.length - 1];
  for (i = 0; i < nums.length - 1; i++) value += nums[i] * Math.pow(256, 3 - i);
  return [Math.floor(value / 16777216) % 256, Math.floor(value / 65536) % 256, Math.floor(value / 256) % 256, value % 256].join('.');
}
function ipv6(s) {      // the text between the brackets -> its shortest form, or null
  var pieces = [0, 0, 0, 0, 0, 0, 0, 0], index = 0, compress = null, i = 0;
  if (s[i] === ':') { if (s[i + 1] !== ':') return null; i += 2; index++; compress = index; }
  while (i < s.length) {
    if (index === 8) return null;
    if (s[i] === ':') { if (compress !== null) return null; i++; index++; compress = index; continue; }
    var value = 0, length = 0;
    while (length < 4 && i < s.length && /[0-9a-fA-F]/.test(s[i])) { value = value * 16 + parseInt(s[i], 16); i++; length++; }
    if (s[i] === '.') {
      if (length === 0) return null;
      i -= length;
      if (index > 6) return null;
      var seen = 0;
      while (i < s.length) {
        var part = null;
        if (seen > 0) { if (s[i] === '.' && seen < 4) i++; else return null; }
        if (!/[0-9]/.test(s[i] || '')) return null;
        while (/[0-9]/.test(s[i] || '')) { var d = +s[i]; if (part === null) part = d; else if (part === 0) return null; else part = part * 10 + d; if (part > 255) return null; i++; }
        pieces[index] = pieces[index] * 256 + part;
        seen++;
        if (seen === 2 || seen === 4) index++;
      }
      if (seen !== 4) return null;
      break;
    } else if (s[i] === ':') { i++; if (i >= s.length) return null; }
    else if (i < s.length) return null;
    pieces[index] = value; index++;
  }
  if (compress !== null) { var swaps = index - compress; index = 7; while (index !== 0 && swaps > 0) { var t = pieces[compress + swaps - 1]; pieces[compress + swaps - 1] = pieces[index]; pieces[index] = t; index--; swaps--; } }
  else if (index !== 8) return null;
  var best = -1, bestLen = 0, cur = -1, curLen = 0;
  for (i = 0; i < 8; i++) { if (pieces[i] === 0) { if (cur < 0) { cur = i; curLen = 0; } curLen++; if (curLen > bestLen) { best = cur; bestLen = curLen; } } else cur = -1; }
  if (bestLen < 2) best = -1;
  var out = '', ignore = false;
  for (i = 0; i < 8; i++) {
    if (ignore && pieces[i] === 0) continue; else if (ignore) ignore = false;
    if (best === i) { out += i === 0 ? '::' : ':'; ignore = true; continue; }
    out += pieces[i].toString(16);
    if (i !== 7) out += ':';
  }
  return out;
}
function parseHost(input, isSpecial) {
  if (input[0] === '[') { if (input[input.length - 1] !== ']') return null; var v6 = ipv6(input.slice(1, -1)); return v6 === null ? null : '[' + v6 + ']'; }
  if (!isSpecial) { if (/[\0\t\n\r #\/<>?@\[\\\]^|]/.test(input)) return null; return encodeSet(input, keepOpaque); }
  var domain = percentDecode(input), ascii;
  try { ascii = punycode.toASCII(domain.toLowerCase()); } catch (e) { return null; }
  if (ascii === '' || /[\0-\x20"#%\/:<>?@\[\\\]^`{|}\x7f]/.test(ascii)) return null;
  var v4 = ipv4(ascii);
  if (v4 === false) return null;
  return v4 === null ? ascii : v4;
}
function normalizePath(path, isSpecial, isFile) {
  var out = [], segs = (isSpecial ? path.replace(/\\/g, '/') : path).split('/');
  for (var i = 0; i < segs.length; i++) {
    var seg = segs[i], lower = seg.toLowerCase(), last = i === segs.length - 1;
    if (lower === '..' || lower === '.%2e' || lower === '%2e.' || lower === '%2e%2e') { if (out.length && !(isFile && out.length === 1 && /^[a-zA-Z]:$/.test(out[0]))) out.pop(); if (last) out.push(''); }
    else if (lower === '.' || lower === '%2e') { if (last) out.push(''); }
    else out.push(encodeSet(seg, keepPath));
  }
  return out;
}
// The record of a URL: scheme (with ":"), username, password, host (null: none), port (''), path (list of segments, or a text when opaque), query (null or text), fragment (null or text).
function parse(input, base) {
  input = String(input).replace(/^[\0-\x20]+|[\0-\x20]+$/g, '').replace(/[\t\n\r]/g, '');
  var u = { scheme: '', username: '', password: '', host: null, port: '', path: [], opaque: false, query: null, fragment: null };
  var m = /^([a-zA-Z][a-zA-Z0-9+.\-]*):/.exec(input), rest, at;
  function tail(text) {      // "?query#fragment"
    var hash = text.indexOf('#');
    if (hash >= 0) { u.fragment = encodeSet(text.slice(hash + 1), keepFragment); text = text.slice(0, hash); }
    if (text[0] === '?') u.query = encodeSet(text.slice(1), u.scheme in special ? keepSpecialQuery : keepQuery);
  }
  function authority(text) {      // after "//": answers what follows the authority
    var isSpecial = u.scheme in special, end = text.search(isSpecial ? /[\/\\?#]/ : /[\/?#]/), auth = end < 0 ? text : text.slice(0, end), after = end < 0 ? '' : text.slice(end), a = auth.lastIndexOf('@');
    if (a >= 0) {
      var cred = auth.slice(0, a), colon = cred.indexOf(':');
      u.username = encodeSet(colon < 0 ? cred : cred.slice(0, colon), keepUser);
      if (colon >= 0) u.password = encodeSet(cred.slice(colon + 1), keepUser);
      auth = auth.slice(a + 1);
      if (auth === '') return null;
    }
    var pm = /:([0-9]*)$/.exec(auth), hostText = auth;
    if (pm && !/^\[[^\]]*$/.test(auth.slice(0, pm.index))) { hostText = auth.slice(0, pm.index); if (pm[1] !== '') { var port = parseInt(pm[1], 10); if (port > 65535) return null; u.port = special[u.scheme] === port ? '' : String(port); } }
    else if (/:[^\]]*$/.test(auth) && auth[0] !== '[') return null;
    else if (auth[0] === '[' && /\]:.+$/.test(auth) && !pm) return null;
    if (hostText === '') { if (isSpecial && u.scheme !== 'file:') return null; if (a >= 0 || u.port !== '') return null; u.host = ''; }
    else { u.host = parseHost(hostText, isSpecial); if (u.host === null) return null; }
    if (u.scheme === 'file:' && u.host === 'localhost') u.host = '';
    return after;
  }
  function pathAndTail(text) {
    var isSpecial = u.scheme in special, end = text.search(/[?#]/), p = end < 0 ? text : text.slice(0, end);
    if (p === '' && !isSpecial) u.path = [];
    else { if (p[0] === '/' || (isSpecial && p[0] === '\\')) p = p.slice(1); u.path = normalizePath(p, isSpecial, u.scheme === 'file:'); }
    tail(end < 0 ? '' : text.slice(end));
  }
  if (m) {
    u.scheme = m[1].toLowerCase() + ':'; rest = input.slice(m[0].length);
    if (u.scheme === 'file:') {
      var slashed = rest.replace(/\\/g, '/');
      if (slashed.slice(0, 2) === '//') { at = authority(rest.slice(2)); if (at === null) return null; pathAndTail(at); }
      else if (slashed[0] === '/' || !base || base.scheme !== 'file:') { u.host = ''; pathAndTail(rest); }
      else return relative(rest);
      if (u.path.length === 0) u.path = [''];
      return u;
    }
    if (u.scheme in special) {
      if (base && base.scheme === u.scheme && !/^[\/\\]/.test(rest)) return relative(rest);
      rest = rest.replace(/^[\/\\]*/, '');
      at = authority(rest);
      if (at === null) return null;
      pathAndTail(at);
      if (u.path.length === 0) u.path = [''];
      return u;
    }
    if (rest.slice(0, 2) === '//') { at = authority(rest.slice(2)); if (at === null) return null; pathAndTail(at); return u; }
    if (rest[0] === '/') { pathAndTail(rest); return u; }
    var end = rest.search(/[?#]/);
    u.opaque = true; u.path = encodeSet(end < 0 ? rest : rest.slice(0, end), keepOpaque);
    tail(end < 0 ? '' : rest.slice(end));
    return u;
  }
  if (!base) return null;
  return relative(input);
  function relative(text) {
    u.scheme = base.scheme;
    var isSpecial = u.scheme in special, t = isSpecial ? text.replace(/^[\/\\]{2}/, '//') : text;
    if (base.opaque) { if (text[0] !== '#') return null; u.opaque = true; u.path = base.path; u.query = base.query; u.fragment = encodeSet(text.slice(1), keepFragment); return u; }
    if (t.slice(0, 2) === '//') { var after = authority(t.slice(2)); if (after === null) return null; pathAndTail(after); if (isSpecial && u.path.length === 0) u.path = ['']; return u; }
    u.username = base.username; u.password = base.password; u.host = base.host; u.port = base.port;
    if (text[0] === '/' || (isSpecial && text[0] === '\\')) { pathAndTail(text); return u; }
    if (text === '') { u.path = base.path.slice(); u.query = base.query; return u; }
    if (text[0] === '?') { u.path = base.path.slice(); tail(text); return u; }
    if (text[0] === '#') { u.path = base.path.slice(); u.query = base.query; tail(text); return u; }
    var end2 = text.search(/[?#]/), p = end2 < 0 ? text : text.slice(0, end2), dir = base.path.slice(0, -1).join('/');
    u.path = normalizePath((dir ? dir + '/' : '') + p, isSpecial, u.scheme === 'file:');
    tail(end2 < 0 ? '' : text.slice(end2));
    return u;
  }
}
function pathText(u) { return u.opaque ? u.path : u.path.length ? '/' + u.path.join('/') : ''; }
function serialize(u, noFragment) {
  var out = u.scheme;
  if (u.host !== null) { out += '//'; if (u.username !== '' || u.password !== '') out += u.username + (u.password !== '' ? ':' + u.password : '') + '@'; out += u.host + (u.port !== '' ? ':' + u.port : ''); }
  out += (!u.opaque && u.host === null && u.path.length > 1 && u.path[0] === '' ? '/.' : '') + pathText(u);
  if (u.query !== null) out += '?' + u.query;
  if (!noFragment && u.fragment !== null) out += '#' + u.fragment;
  return out;
}
var records = new WeakMap();
function rec(url) { var r = records.get(url); if (!r) throw new TypeError('Value of "this" must be of type URL'); return r; }
function URL(input, base) {
  if (!(this instanceof URL)) throw new TypeError("Class constructor URL cannot be invoked without 'new'");
  if (arguments.length === 0) throw internal.coded(TypeError, 'ERR_MISSING_ARGS', "Failed to construct 'URL': 1 argument required, but only 0 present.");
  var b;
  if (base !== undefined) { b = parse(String(base)); if (!b) throw invalid(String(input), String(base)); }
  var u = parse(String(input), b);
  if (!u) throw invalid(String(input), base === undefined ? undefined : String(base));
  records.set(this, u);
  Object.defineProperty(this, '_params', { value: null, writable: true });
}
function accessor(name, get, set) { Object.defineProperty(URL.prototype, name, { get: get, set: set, enumerable: true, configurable: true }); }
accessor('href', function () { return serialize(rec(this)); }, function (v) { var u = parse(String(v)); if (!u) throw invalid(String(v)); records.set(this, u); if (this._params) this._params._reset(u.query || ''); });
accessor('origin', function () {
  var u = rec(this);
  if (u.scheme === 'blob:') { var inner = parse(u.path); return inner && (inner.scheme === 'http:' || inner.scheme === 'https:') ? inner.scheme + '//' + inner.host + (inner.port !== '' ? ':' + inner.port : '') : 'null'; }
  return u.scheme in special && u.scheme !== 'file:' ? u.scheme + '//' + u.host + (u.port !== '' ? ':' + u.port : '') : 'null';
});
accessor('protocol', function () { return rec(this).scheme; }, function (v) {
  var u = rec(this), m = /^([a-zA-Z][a-zA-Z0-9+.\-]*):?/.exec(String(v));
  if (!m) return;
  var s = m[1].toLowerCase() + ':';
  if ((s in special) !== (u.scheme in special)) return;
  if (s === 'file:' && (u.username !== '' || u.password !== '' || u.port !== '')) return;
  if (u.scheme === 'file:' && u.host === '') return;
  u.scheme = s;
  if (special[s] === +u.port) u.port = '';
});
function canHaveCredentials(u) { return u.host !== null && u.host !== '' && u.scheme !== 'file:'; }
accessor('username', function () { return rec(this).username; }, function (v) { var u = rec(this); if (canHaveCredentials(u)) u.username = encodeSet(String(v), keepUser); });
accessor('password', function () { return rec(this).password; }, function (v) { var u = rec(this); if (canHaveCredentials(u)) u.password = encodeSet(String(v), keepUser); });
accessor('host', function () { var u = rec(this); return u.host === null ? '' : u.host + (u.port !== '' ? ':' + u.port : ''); }, function (v) {
  var u = rec(this);
  if (u.opaque) return;
  v = String(v).replace(/[\/?#].*$/, '');
  var m = /^(.*?)(?::([0-9]*))?$/.exec(v[0] === '[' ? v : v), hostText = v, port = null;
  if (v[0] === '[') { var close = v.indexOf(']'); hostText = v.slice(0, close + 1); var p6 = /^:([0-9]+)/.exec(v.slice(close + 1)); if (p6) port = p6[1]; }
  else if (m) { hostText = m[1]; if (m[2]) port = m[2]; }
  if (hostText === '' && u.scheme in special) return;
  var h = parseHost(hostText, u.scheme in special);
  if (h === null) return;
  u.host = h;
  if (port !== null && +port <= 65535) u.port = special[u.scheme] === +port ? '' : String(+port);
});
accessor('hostname', function () { var u = rec(this); return u.host === null ? '' : u.host; }, function (v) {
  var u = rec(this);
  if (u.opaque) return;
  v = String(v).replace(/[\/?#].*$/, '');
  if (v[0] !== '[' && v.indexOf(':') >= 0) return;
  if (v === '' && u.scheme in special) return;
  var h = parseHost(v, u.scheme in special);
  if (h !== null) u.host = h;
});
accessor('port', function () { return rec(this).port; }, function (v) {
  var u = rec(this);
  if (!canHaveCredentials(u)) return;
  v = String(v);
  if (v === '') { u.port = ''; return; }
  var m = /^[0-9]+/.exec(v);
  if (m && +m[0] <= 65535) u.port = special[u.scheme] === +m[0] ? '' : String(+m[0]);
});
accessor('pathname', function () { return pathText(rec(this)); }, function (v) {
  var u = rec(this);
  if (u.opaque) return;
  v = String(v);
  var isSpecial = u.scheme in special;
  if (v[0] === '/' || (isSpecial && v[0] === '\\')) v = v.slice(1);
  else if (v === '' && !isSpecial) { u.path = []; return; }
  u.path = normalizePath(v.replace(/[?]/g, '%3F').replace(/#/g, '%23'), isSpecial, u.scheme === 'file:');
});
accessor('search', function () { var q = rec(this).query; return q === null || q === '' ? '' : '?' + q; }, function (v) {
  var u = rec(this);
  v = String(v);
  if (v === '') u.query = null; else u.query = encodeSet(v[0] === '?' ? v.slice(1) : v, u.scheme in special ? keepSpecialQuery : keepQuery).replace(/#/g, '%23');
  if (this._params) this._params._reset(u.query || '');
});
accessor('hash', function () { var f = rec(this).fragment; return f === null || f === '' ? '' : '#' + f; }, function (v) { var u = rec(this); v = String(v); u.fragment = v === '' ? null : encodeSet(v[0] === '#' ? v.slice(1) : v, keepFragment); });
accessor('searchParams', function () {
  if (!this._params) { var self = this, p = new URLSearchParams(rec(this).query || ''); p._url = function (text) { rec(self).query = text === '' ? null : text; }; this._params = p; }
  return this._params;
});
URL.prototype.toString = function toString() { return serialize(rec(this)); };
URL.prototype.toJSON = function toJSON() { return serialize(rec(this)); };
URL.prototype[Symbol.for('nodejs.util.inspect.custom')] = function (depth, options, inspect) {
  var u = this, o = {};
  ['href', 'origin', 'protocol', 'username', 'password', 'host', 'hostname', 'port', 'pathname', 'search', 'searchParams', 'hash'].forEach(function (k) { o[k] = u[k]; });
  return 'URL ' + inspect(o, options);
};
URL.canParse = function canParse(input, base) { var b; if (base !== undefined) { b = parse(String(base)); if (!b) return false; } return parse(String(input), b) !== null; };
URL.parse = function parse_(input, base) { try { return new URL(input, base); } catch (e) { return null; } };
// Object URLs belong to Blob, which this runtime does not have.
URL.createObjectURL = function createObjectURL() { throw internal.coded(Error, 'ERR_UNSUPPORTED', 'URL.createObjectURL() is not supported in a jscore context'); };
URL.revokeObjectURL = function revokeObjectURL() {};

// ---- URLSearchParams
function formEncode(s) { return encodeSet(String(s), /[A-Za-z0-9*\-._]/).replace(/%20/g, '+'); }
function formDecode(s) { s = s.replace(/\+/g, ' '); return /%[0-9a-fA-F]{2}/.test(s) ? internal.require('buffer').Buffer.from(querystring.unescapeBuffer(s)).toString() : s; }
function URLSearchParams(init) {
  if (!(this instanceof URLSearchParams)) throw new TypeError("Class constructor URLSearchParams cannot be invoked without 'new'");
  Object.defineProperty(this, '_list', { value: [], writable: true });
  Object.defineProperty(this, '_url', { value: null, writable: true });
  if (init === undefined || init === null) return;
  if (typeof init === 'object' || typeof init === 'function') {
    if (init instanceof URLSearchParams) this._list = init._list.map(function (p) { return [p[0], p[1]]; });
    else if (typeof init[Symbol.iterator] === 'function') {
      var self = this;
      Array.from(init).forEach(function (pair) {
        if (pair === null || typeof pair !== 'object' || typeof pair[Symbol.iterator] !== 'function') throw internal.coded(TypeError, 'ERR_INVALID_TUPLE', 'Each query pair must be an iterable [name, value] tuple');
        var p = Array.from(pair);
        if (p.length !== 2) throw internal.coded(TypeError, 'ERR_INVALID_TUPLE', 'Each query pair must be an iterable [name, value] tuple');
        self._list.push([String(p[0]), String(p[1])]);
      });
    } else { var keys = Reflect.ownKeys(init); for (var i = 0; i < keys.length; i++) { var d = Object.getOwnPropertyDescriptor(init, keys[i]); if (d && d.enumerable && typeof keys[i] === 'string') this._list.push([keys[i], String(init[keys[i]])]); } }
  } else this._reset(String(init));
}
URLSearchParams.prototype._reset = function (text) {
  if (text[0] === '?') text = text.slice(1);
  this._list = [];
  var parts = text.split('&');
  for (var i = 0; i < parts.length; i++) { if (parts[i] === '') continue; var eq = parts[i].indexOf('='); this._list.push(eq < 0 ? [formDecode(parts[i]), ''] : [formDecode(parts[i].slice(0, eq)), formDecode(parts[i].slice(eq + 1))]); }
};
function changed(p) { if (p._url) p._url(p.toString()); }
function need(args, n, names) { if (args.length < n) throw internal.coded(TypeError, 'ERR_MISSING_ARGS', n === 2 ? 'The "name" and "value" arguments must be specified' : 'The "name" argument must be specified'); }
URLSearchParams.prototype.append = function append(name, value) { need(arguments, 2); this._list.push([String(name), String(value)]); changed(this); };
URLSearchParams.prototype.delete = function (name, value) { need(arguments, 1); name = String(name); this._list = this._list.filter(function (p) { return !(p[0] === name && (value === undefined || p[1] === String(value))); }); changed(this); };
URLSearchParams.prototype.get = function get(name) { need(arguments, 1); name = String(name); for (var i = 0; i < this._list.length; i++) if (this._list[i][0] === name) return this._list[i][1]; return null; };
URLSearchParams.prototype.getAll = function getAll(name) { need(arguments, 1); name = String(name); return this._list.filter(function (p) { return p[0] === name; }).map(function (p) { return p[1]; }); };
URLSearchParams.prototype.has = function has(name, value) { need(arguments, 1); name = String(name); return this._list.some(function (p) { return p[0] === name && (value === undefined || p[1] === String(value)); }); };
URLSearchParams.prototype.set = function set(name, value) {
  need(arguments, 2);
  name = String(name); value = String(value);
  var found = false;
  this._list = this._list.filter(function (p) { if (p[0] !== name) return true; if (found) return false; found = true; p[1] = value; return true; });
  if (!found) this._list.push([name, value]);
  changed(this);
};
URLSearchParams.prototype.sort = function sort() {
  this._list = this._list.map(function (p, i) { return [p, i]; }).sort(function (a, b) { return a[0][0] < b[0][0] ? -1 : a[0][0] > b[0][0] ? 1 : a[1] - b[1]; }).map(function (x) { return x[0]; });
  changed(this);
};
URLSearchParams.prototype.toString = function toString() { return this._list.map(function (p) { return formEncode(p[0]) + '=' + formEncode(p[1]); }).join('&'); };
URLSearchParams.prototype.forEach = function forEach(fn, thisArg) { if (typeof fn !== 'function') throw internal.invalidType('callback', 'of type function', fn); for (var i = 0; i < this._list.length; i++) fn.call(thisArg, this._list[i][1], this._list[i][0], this); };
function iterator(list, pick) { var i = 0, it = { next: function () { return i < list.length ? { value: pick(list[i++]), done: false } : { value: undefined, done: true }; } }; it[Symbol.iterator] = function () { return it; }; return it; }
URLSearchParams.prototype.keys = function keys() { return iterator(this._list, function (p) { return p[0]; }); };
URLSearchParams.prototype.values = function values() { return iterator(this._list, function (p) { return p[1]; }); };
URLSearchParams.prototype.entries = function entries() { return iterator(this._list, function (p) { return [p[0], p[1]]; }); };
URLSearchParams.prototype[Symbol.iterator] = URLSearchParams.prototype.entries;
Object.defineProperty(URLSearchParams.prototype, 'size', { get: function () { return this._list.length; }, enumerable: true, configurable: true });
Object.defineProperty(URLSearchParams.prototype, Symbol.toStringTag, { value: 'URLSearchParams', configurable: true });
Object.defineProperty(URL.prototype, Symbol.toStringTag, { value: 'URL', configurable: true });
URLSearchParams.prototype[Symbol.for('nodejs.util.inspect.custom')] = function (depth, options, inspect) {
  if (!this._list.length) return 'URLSearchParams {}';
  return 'URLSearchParams { ' + this._list.map(function (p) { return inspect(p[0]) + ' => ' + inspect(p[1]); }).join(', ') + ' }';
};

// ---- Node's older functions
function Url() { this.protocol = null; this.slashes = null; this.auth = null; this.host = null; this.port = null; this.hostname = null; this.hash = null; this.search = null; this.query = null; this.pathname = null; this.path = null; this.href = null; }
var slashed = { 'http:': true, 'https:': true, 'ftp:': true, 'gopher:': true, 'file:': true, 'ws:': true, 'wss:': true };
function legacyParse(input, parseQuery, slashesDenoteHost) {
  if (input instanceof Url) return input;
  if (typeof input !== 'string') throw internal.invalidType('url', 'of type string', input);
  var u = new Url(), rest = input.trim().replace(/[\t\r\n]/g, ''), hash = rest.indexOf('#'), m;
  var q0 = rest.indexOf('?'), split = q0 >= 0 && (hash < 0 || q0 < hash) ? q0 : hash;
  rest = (split < 0 ? rest : rest.slice(0, split).replace(/\\/g, '/') + rest.slice(split));
  hash = rest.indexOf('#');
  if (hash >= 0) { u.hash = rest.slice(hash).replace(/[ "<>`]/g, function (c) { return encodeURIComponent(c); }); rest = rest.slice(0, hash); }
  var q = rest.indexOf('?');
  if (q >= 0) { u.search = rest.slice(q).replace(/[ "<>`{}|\\^']/g, function (c) { return c === "'" ? '%27' : encodeURIComponent(c); }); u.query = u.search.slice(1); rest = rest.slice(0, q); }
  if (parseQuery) u.query = u.search ? querystring.parse(u.query) : Object.create(null);
  if (parseQuery && !u.search) u.search = '';
  if ((m = /^([a-zA-Z0-9.+-]+:)/.exec(rest))) { u.protocol = m[1].toLowerCase(); rest = rest.slice(m[1].length); }
  var slashes = rest.slice(0, 2) === '//';
  if ((slashesDenoteHost || u.protocol || /^\/\/[^@\/]+@[^@\/]+/.test(rest)) && slashes && !(u.protocol && u.protocol === 'javascript:')) { rest = rest.slice(2); u.slashes = true; }
  if (u.protocol !== 'javascript:' && (u.slashes || (u.protocol && !slashed[u.protocol]))) {
    var end = rest.search(/[\/]/), auth = end < 0 ? rest : rest.slice(0, end), at = auth.lastIndexOf('@');      // "?" and "#" are cut off above
    rest = end < 0 ? '' : rest.slice(end);
    if (at >= 0) { u.auth = decodeURIComponent(auth.slice(0, at)); auth = auth.slice(at + 1); }
    var pm = /:([0-9]*)$/.exec(auth);
    if (pm) { if (pm[1] !== '') u.port = pm[1]; auth = auth.slice(0, pm.index); }
    var v6 = auth[0] === '[' && auth[auth.length - 1] === ']';
    u.hostname = v6 ? auth.slice(1, -1) : auth.toLowerCase();
    if (!v6 && /[^\0-\x7f]/.test(u.hostname)) u.hostname = punycode.toASCII(u.hostname);
    u.host = (v6 ? '[' + u.hostname + ']' : u.hostname) + (u.port ? ':' + u.port : '');
  }
  if (rest) u.pathname = rest.replace(/[ "<>`{}|^\t]/g, function (c) { return encodeURIComponent(c); });
  else if (slashed[u.protocol] && u.hostname !== null && u.host !== null) u.pathname = '/';
  if (u.pathname !== null || u.search !== null) u.path = (u.pathname || '') + (u.search || '');
  u.href = legacyFormat(u);
  return u;
}
function legacyFormat(o) {
  var auth = o.auth ? encodeURIComponent(o.auth).replace(/%3A/i, ':') + '@' : '', protocol = o.protocol || '', pathname = o.pathname || '', hash = o.hash || '', host = '', query = '';
  if (o.host) host = auth + o.host;
  else if (o.hostname) host = auth + (o.hostname.indexOf(':') >= 0 && o.hostname[0] !== '[' ? '[' + o.hostname + ']' : o.hostname) + (o.port ? ':' + o.port : '');
  if (o.query !== null && typeof o.query === 'object') query = querystring.stringify(o.query);
  var search = o.search || (query && '?' + query) || '';
  if (protocol && protocol[protocol.length - 1] !== ':') protocol += ':';
  if (o.slashes || slashed[protocol]) { if (o.slashes || host) { if (pathname && pathname[0] !== '/') pathname = '/' + pathname; host = '//' + host; } else if (protocol === 'file:') host = '//'; }
  if (hash && hash[0] !== '#') hash = '#' + hash;
  if (search && search[0] !== '?') search = '?' + search;
  pathname = pathname.replace(/[?#]/g, encodeURIComponent);
  search = search.replace('#', '%23');
  return protocol + host + pathname + search + hash;
}
function format(urlObject, options) {
  if (typeof urlObject === 'string') urlObject = legacyParse(urlObject);
  else if (urlObject === null || typeof urlObject !== 'object') throw internal.invalidType('urlObject', 'one of type object or string', urlObject);
  if (urlObject instanceof URL) {
    var r = rec(urlObject), copy = Object.assign({}, r), o = Object.assign({ auth: true, fragment: true, search: true, unicode: false }, options);
    if (!o.auth) { copy.username = ''; copy.password = ''; }
    if (!o.search) copy.query = null;
    if (o.unicode && copy.host) copy.host = punycode.toUnicode(copy.host);
    return serialize(copy, !o.fragment);
  }
  return legacyFormat(urlObject);
}
function resolve(from, to) {
  var base = new URL(String(from), 'resolve://');
  var r = new URL(String(to), base);
  if (r.protocol === 'resolve:') { var out = r.pathname + r.search + r.hash; return String(from)[0] !== '/' && String(to)[0] !== '/' && out[0] === '/' ? out.slice(1) : out; }
  return r.toString();
}
function fileURLToPath(url) {
  if (typeof url === 'string') url = new URL(url);
  else if (!(url instanceof URL)) throw internal.invalidType('path', 'of type string or an instance of URL', url);
  if (url.protocol !== 'file:') throw internal.coded(TypeError, 'ERR_INVALID_URL_SCHEME', 'The URL must be of scheme file');
  if (url.hostname !== '') throw internal.coded(TypeError, 'ERR_INVALID_FILE_URL_HOST', 'File URL host must be "localhost" or empty on ' + internal.process.platform);
  var p = url.pathname;
  if (/%2f/i.test(p)) throw internal.coded(TypeError, 'ERR_INVALID_FILE_URL_PATH', 'File URL path must not include encoded / characters');
  return decodeURIComponent(p);
}
function pathToFileURL(path) {
  if (typeof path !== 'string') throw internal.invalidType('path', 'of type string', path);
  var pm = internal.require('path'), full = pm.resolve(path);
  if (path.length && path[path.length - 1] === '/' && full[full.length - 1] !== '/') full += '/';
  return new URL('file://' + encodeSet(full, /[^"#<>?`{}%\\\t\n\r]/).replace(/%(?![0-9A-F]{2})/g, '%25').replace(/%(?=[0-9A-F]{2})/g, function (c, i, s) { return /^%(25|0A|0D|09|5C|22|23|3C|3E|3F|60|7B|7D|20|[89A-F][0-9A-F])/.test(s.slice(i)) ? '%' : '%25'; }));
}
function urlToHttpOptions(url) {
  var o = { protocol: url.protocol, hostname: typeof url.hostname === 'string' && url.hostname[0] === '[' ? url.hostname.slice(1, -1) : url.hostname, hash: url.hash, search: url.search, pathname: url.pathname, path: '' + (url.pathname || '') + (url.search || ''), href: url.href };
  if (url.port !== '') o.port = Number(url.port);
  if (url.username || url.password) o.auth = decodeURIComponent(url.username) + ':' + decodeURIComponent(url.password);
  return o;
}
module.exports = { URL: URL, URLSearchParams: URLSearchParams, Url: Url, parse: legacyParse, format: format, resolve: resolve, resolveObject: function resolveObject(from, to) { return legacyParse(resolve(from, to)); },
  fileURLToPath: fileURLToPath, fileURLToPathBuffer: function fileURLToPathBuffer(url) { return internal.require('buffer').Buffer.from(fileURLToPath(url)); }, pathToFileURL: pathToFileURL, urlToHttpOptions: urlToHttpOptions,
  domainToASCII: function domainToASCII(d) { var h = parseHost(String(d), true); return h === null ? '' : h; }, domainToUnicode: function domainToUnicode(d) { var h = parseHost(String(d), true); return h === null ? '' : punycode.toUnicode(h); } };
