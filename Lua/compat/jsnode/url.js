// require('url'): URL, URLSearchParams and the older parse/format/resolve as XXTouch 1.3.8 answers (asked 2026-12-26), which is not the WHATWG standard: nothing is trimmed or
// percent-encoded, host names are only lowercased and turned into punycode, and an address without "//" is known for a few schemes. The private fields show in util.inspect, as there.
var punycode = internal.require('punycode'), querystring = internal.require('querystring');
var defaultPort = { 'http:': '80', 'https:': '443', 'ws:': '80', 'wss:': '443', 'ftp:': '21' };
var opaque = { 'mailto:': true, 'data:': true, 'blob:': true, 'javascript:': true, 'tel:': true, 'urn:': true };
function decode(s) { try { return decodeURIComponent(s); } catch (e) { return s; } }
function asciiDomain(host) {      // '' when it is no name: a space in it, an empty part before the last
  if (/\s/.test(host) || /(^|\.)\.|^\./.test(host)) return '';
  return host.split('.').map(function (part) { return /[^\0-\x7f]/.test(part) ? 'xn--' + punycode.encode(part) : part.toLowerCase(); }).join('.');
}
function normalizePath(path) {
  var out = [], parts = (path[0] === '/' ? path.slice(1) : path).split('/');
  for (var i = 0; i < parts.length; i++) if (parts[i] === '..') out.pop(); else if (parts[i] !== '.') out.push(parts[i]);
  return '/' + out.join('/');
}
function portOf(port, protocol) { return port === defaultPort[protocol] ? '' : port; }
function parseAddress(input) {      // -> the parts, or null
  var m = /^([a-zA-Z][a-zA-Z0-9+.\-]*):/.exec(input);
  if (!m) return null;
  var u = { protocol: m[1].toLowerCase() + ':', username: '', password: '', hostname: '', port: '', pathname: '', search: '', hash: '', isOpaque: false, opaqueData: null }, whole = input.slice(m[0].length), rest = whole, at = rest.indexOf('#');
  if (at >= 0) { u.hash = rest.slice(at); rest = rest.slice(0, at); }
  if ((at = rest.indexOf('?')) >= 0) { u.search = rest.slice(at); rest = rest.slice(0, at); }
  if (rest.slice(0, 2) !== '//' || u.protocol === 'blob:') {      // a blob address keeps what follows as it is
    if (u.protocol === 'file:') u.pathname = normalizePath(rest);
    else if (opaque[u.protocol] === true) { u.isOpaque = true; u.opaqueData = whole; u.pathname = rest; }
    else return null;
    return u;
  }
  rest = rest.slice(2); at = rest.indexOf('/');
  var authority = at < 0 ? rest : rest.slice(0, at);
  u.pathname = normalizePath(at < 0 ? '' : rest.slice(at));
  if ((at = authority.indexOf('@')) >= 0) {
    var user = authority.slice(0, at), colon = user.indexOf(':');
    u.username = decode(colon < 0 ? user : user.slice(0, colon)); u.password = colon < 0 ? '' : decode(user.slice(colon + 1));
    authority = authority.slice(at + 1);
  }
  if (!(m = /^(?:\[([^\]]*)\]|([^:]*))(?::(\d+))?$/.exec(authority))) return null;
  u.hostname = m[1] !== undefined ? m[1].toLowerCase() : asciiDomain(m[2]).toLowerCase();
  if (m[2] && !u.hostname) return null;
  if (m[3] !== undefined) u.port = portOf(m[3], u.protocol);
  return u;
}
function invalid(input) { return new TypeError('Invalid URL: ' + input); }
function against(input, base) {      // an address relative to a URL: a text again, without the user of the base
  if (/^[a-zA-Z][a-zA-Z0-9+.\-]*:/.test(input)) return input;
  var from = base._protocol + '//';
  if (input.slice(0, 2) === '//') return base._protocol + input;
  from += base.host;
  if (input[0] === '/') return from + input;
  if (input[0] === '?') return from + base._pathname + input;
  if (input[0] === '#') return from + base._pathname + base._search + input;
  var path = base._pathname, cut = input.search(/[?#]/);
  return from + normalizePath(path.slice(0, path.lastIndexOf('/') + 1) + (cut < 0 ? input : input.slice(0, cut))) + (cut < 0 ? '' : input.slice(cut));
}
function URL(input, base) {
  'use strict';
  if (arguments.length === 0) throw new TypeError("Failed to construct 'URL': 1 argument required, but only 0 present.");
  input = String(input);
  if (base !== undefined && base !== null && base !== '') {
    if (!(base instanceof URL)) { if (!parseAddress(String(base))) throw new TypeError('Invalid base URL'); base = new URL(String(base)); }
    if (!parseAddress(input)) { var joined = against(input, base); if (joined === input) throw invalid(input); input = joined; }
  }
  var parsed = parseAddress(input);
  if (!parsed) throw invalid(input);
  // The error of a call without `new` tells this very line.
  this._protocol=parsed.protocol;
  this._username = parsed.username; this._password = parsed.password; this._hostname = parsed.hostname; this._port = parsed.port; this._pathname = parsed.pathname; this._search = parsed.search; this._hash = parsed.hash;
  this._isOpaque = parsed.isOpaque; this._opaqueData = parsed.opaqueData;
  this._searchParams = new URLSearchParams(parsed.search); this._searchParams._urlRef = this;
}

URL.prototype._updateSearchFromParams = function _updateSearchFromParams(text) { this._search = text ? '?' + text : ''; };
function accessor(name, get, set) { Object.defineProperty(URL.prototype, name, { get: get, set: set, enumerable: true, configurable: true }); }
accessor('protocol', function () { return this._protocol; }, function (v) { v = String(v).toLowerCase(); this._protocol = v[v.length - 1] === ':' ? v : v + ':'; });
accessor('username', function () { return this._username; }, function (v) { this._username = String(v); });
accessor('password', function () { return this._password; }, function (v) { this._password = String(v); });
accessor('hostname', function () { return this._hostname; }, function (v) { var m = /^\[([^\]]*)\]$/.exec(v = String(v)); this._hostname = m ? m[1].toLowerCase() : asciiDomain(v).toLowerCase(); });
accessor('port', function () { return this._port; }, function (v) { var n = parseInt(v, 10); this._port = n >= 0 && n <= 65535 ? portOf(String(n), this._protocol) : ''; });
accessor('host', function () { var h = this._hostname; return (h.indexOf(':') >= 0 && h[0] !== '[' ? '[' + h + ']' : h) + (this._port ? ':' + this._port : ''); }, function (v) {
  v = String(v);
  var m = /^(?:\[([^\]]*)\]|([^:]*))(?::(\d+))?$/.exec(v), port = m && m[3] !== undefined ? +m[3] : -1;
  if (!m || port > 65535) { this._hostname = v.toLowerCase(); this._port = ''; return; }
  this._hostname = (m[1] !== undefined ? m[1] : asciiDomain(m[2]) || m[2]).toLowerCase(); this._port = port < 0 ? '' : portOf(String(port), this._protocol);
});
accessor('pathname', function () { return this._pathname; }, function (v) { this._pathname = normalizePath(String(v)); });
accessor('search', function () { return this._search; }, function (v) { v = String(v); this._search = v === '' || v[0] === '?' ? v : '?' + v; this._searchParams._resetFromString(this._search); });
accessor('hash', function () { return this._hash; }, function (v) { v = String(v); this._hash = v === '' || v[0] === '#' ? v : '#' + v; });
accessor('origin', function () {
  if (this._protocol === 'blob:') { var inner = parseAddress(this._pathname); return inner && !inner.isOpaque ? new URL(this._pathname).origin : 'null'; }
  return defaultPort[this._protocol] === undefined ? 'null' : this._protocol + '//' + this.host;
});
accessor('href', function () {
  var tail = this._pathname + this._search + this._hash;
  if (this._isOpaque) return this._protocol + tail;
  return this._protocol + '//' + (this._username ? encodeURIComponent(this._username) + (this._password ? ':' + encodeURIComponent(this._password) : '') + '@' : '') + this.host + tail;
}, function (v) {
  var other = new URL(v), self = this;
  Object.keys(other).forEach(function (k) { if (k !== '_searchParams') self[k] = other[k]; });
  this._searchParams._resetFromString(this._search);
});
accessor('searchParams', function () { return this._searchParams; });
URL.prototype.toString = function toString() { return this.href; };
URL.prototype.toJSON = function toJSON() { return this.href; };
Object.defineProperty(URL.prototype, 'constructor', { value: URL, writable: true, configurable: true });
URL.canParse = function canParse(input, base) { try { return !!new URL(input, base); } catch (e) { return false; } };
URL.parse = function parse(input, base) { try { return new URL(input, base); } catch (e) { return null; } };
URL.createObjectURL = function createObjectURL(object) { throw new Error('URL.createObjectURL is not supported'); };
URL.revokeObjectURL = function revokeObjectURL(address) { throw new Error('URL.revokeObjectURL is not supported'); };
Object.defineProperty(URL.prototype, Symbol.toStringTag, { value: 'URL', configurable: true });

// ---- URLSearchParams
function formEncode(s) { return encodeURIComponent(s).replace(/%20/g, '+').replace(/[!'()*]/g, function (c) { return '%' + c.charCodeAt(0).toString(16).toUpperCase(); }); }
function URLSearchParams(init) {
  'use strict';
  this._entries=[];      // the error of a call without `new` tells this very text
  this._urlRef = null;
  if (typeof init === 'string') this._parseString(init);
  else if (init instanceof URLSearchParams) this._entries = init._entries.map(function (p) { return [p[0], p[1]]; });
  else if (init !== null && typeof init === 'object') {
    var self = this;
    if (typeof init[Symbol.iterator] === 'function') Array.from(init).forEach(function (pair) {
      var p = pair !== null && typeof pair === 'object' && typeof pair[Symbol.iterator] === 'function' ? Array.from(pair) : [];
      if (p.length < 2) throw new TypeError('Each query pair must be an iterable [name, value] tuple');
      self._entries.push([String(p[0]), String(p[1])]);
    });
    else Object.keys(init).forEach(function (k) { self._entries.push([k, String(init[k])]); });
  }
}
var P = URLSearchParams.prototype;
Object.defineProperty(P, 'constructor', { value: URLSearchParams, writable: true, configurable: true });
P._parseString = function _parseString(text) {
  if (text[0] === '?') text = text.slice(1);
  var parts = text.split('&');
  for (var i = 0; i < parts.length; i++) {
    if (parts[i] === '') continue;
    var part = parts[i].replace(/\+/g, ' '), eq = part.indexOf('=');
    this._entries.push(eq < 0 ? [decode(part), ''] : [decode(part.slice(0, eq)), decode(part.slice(eq + 1))]);
  }
};
P._resetFromString = function _resetFromString(text) { this._entries = []; this._parseString(text); };
P._syncToURL = function _syncToURL() { if (this._urlRef) this._urlRef._updateSearchFromParams(this.toString()); };
// A name or value that is missing is the text "undefined".
P.append = function append(name, value) { this._entries.push([String(name), String(value)]); this._syncToURL(); };
P.delete = function (name, value) { name = String(name); this._entries = this._entries.filter(function (p) { return p[0] !== name || (value !== undefined && p[1] !== String(value)); }); this._syncToURL(); };
P.get = function get(name) { name = String(name); for (var i = 0; i < this._entries.length; i++) if (this._entries[i][0] === name) return this._entries[i][1]; return null; };
P.getAll = function getAll(name) { name = String(name); return this._entries.filter(function (p) { return p[0] === name; }).map(function (p) { return p[1]; }); };
P.has = function has(name, value) { name = String(name); return this._entries.some(function (p) { return p[0] === name && (value === undefined || p[1] === String(value)); }); };
P.set = function set(name, value) {
  name = String(name); value = String(value);
  var found = false;
  this._entries = this._entries.filter(function (p) { if (p[0] !== name) return true; if (found) return false; found = true; p[1] = value; return true; });
  if (!found) this._entries.push([name, value]);
  this._syncToURL();
};
P.sort = function sort() { this._entries.sort(function (a, b) { return a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0; }); this._syncToURL(); };
P.toString = function toString() { return this._entries.map(function (p) { return formEncode(p[0]) + '=' + formEncode(p[1]); }).join('&'); };
function iterator(list, pick) {
  var i = 0, it = { next: function () { return i < list.length ? { done: false, value: pick(list[i++]) } : { done: true, value: undefined }; } };
  it[Symbol.iterator] = function () { return it; };
  return Object.defineProperty(it, Symbol.toStringTag, { value: 'URLSearchParams Iterator' });
}
P.keys = function keys() { return iterator(this._entries, function (p) { return p[0]; }); };
P.values = function values() { return iterator(this._entries, function (p) { return p[1]; }); };
P.entries = function entries() { return iterator(this._entries, function (p) { return [p[0], p[1]]; }); };
P.forEach = function forEach(callback, thisArg) { for (var i = 0; i < this._entries.length; i++) { var entry = this._entries[i]; callback.call(thisArg,entry[1],entry[0],this); } };
Object.defineProperty(P, 'size', { get: function () { return this._entries.length; }, enumerable: true, configurable: true });
Object.defineProperty(P, Symbol.iterator, { value: P.entries, writable: true, configurable: true });
Object.defineProperty(P, Symbol.toStringTag, { value: 'URLSearchParams', configurable: true });

// ---- the older functions
var slashed = { 'http:': true, 'https:': true, 'ftp:': true, 'gopher:': true, 'file:': true, 'ws:': true, 'wss:': true };
function Url() { this.protocol = null; this.slashes = null; this.auth = null; this.host = null; this.port = null; this.hostname = null; this.hash = null; this.search = null; this.query = null; this.pathname = null; this.path = null; this.href = null; }
Url.prototype.format = function () { return build(this); };
Url.prototype.resolve = function (relative) { return this.resolveObject(relative).format(); };
Url.prototype.resolveObject = function (relative) { return urlResolveObject(this, relative); };
Url.prototype.parse = function (url, parseQuery) {
  if (typeof url !== 'string') throw new TypeError('Parameter "url" must be a string, not ' + typeof url);
  var u = this, rest = url.trim(), at = rest.indexOf('#'), m;
  if (at >= 0) { u.hash = rest.slice(at); rest = rest.slice(0, at); }
  if ((at = rest.indexOf('?')) >= 0) { u.search = rest.slice(at); u.query = u.search.slice(1); rest = rest.slice(0, at); }
  if ((m = /^[a-zA-Z][a-zA-Z0-9+.\-]*:/.exec(rest))) { u.protocol = m[0].toLowerCase(); rest = rest.slice(m[0].length); }
  if (rest.slice(0, 2) === '//') { u.slashes = true; rest = rest.slice(2); }
  if (u.slashes || (u.protocol && !slashed[u.protocol] && u.protocol !== 'javascript:')) {
    var host = /^[^\/\\]*/.exec(rest)[0];
    rest = rest.slice(host.length);
    if ((at = host.lastIndexOf('@')) >= 0) { u.auth = host.slice(0, at); host = host.slice(at + 1); }
    u.host = u.hostname = host.toLowerCase();
    if ((m = /^(.*):(\d+)$/.exec(u.host))) { u.hostname = m[1]; u.port = m[2]; }
    u.pathname = rest || (slashed[u.protocol] ? '/' : '');
  } else u.pathname = rest || null;
  if (u.pathname !== null) u.path = u.pathname + (u.search || '');
  u.href = build(u);
  if (parseQuery) { u.query = u.search ? querystring.parse(u.query) : {}; if (!u.search) u.search = ''; }
  return u;
};
Object.defineProperty(Url.prototype, 'constructor', { value: Url, writable: true, configurable: true });
function build(o) {
  var protocol = o.protocol ? String(o.protocol) : '', auth = o.auth ? String(o.auth) : '', host = o.host || (o.hostname || '') + (o.port ? ':' + o.port : ''), search = o.search, colon = auth.indexOf(':');
  if (protocol && protocol[protocol.length - 1] !== ':') protocol += ':';
  if (auth) auth = (colon < 0 ? encodeURIComponent(auth) : encodeURIComponent(auth.slice(0, colon)) + auth.slice(colon)) + '@';
  if (search === undefined || search === null) {
    search = '';
    if (o.query !== null && typeof o.query === 'object') {
      var params = new URLSearchParams();
      Object.keys(o.query).forEach(function (k) { [].concat(o.query[k]).forEach(function (v) { params.append(k, v); }); });
      search = '?' + params;
    } else if (o.query) search = '?' + o.query;
  }
  return protocol + (o.slashes || (host && (!protocol || slashed[protocol])) ? '//' : '') + auth + host + (o.pathname || '') + search + (o.hash || '');
}
function urlParse(url, parseQuery, slashesDenoteHost) { return url instanceof Url ? url : new Url().parse(url, parseQuery); }
function urlFormat(value) {
  if (typeof value === 'string') return value === '' ? '' : urlParse(value).href;
  if (value instanceof URL) return value.href;
  return value !== null && typeof value === 'object' ? build(value) : '';
}
function urlResolve(source, relative) { return urlParse(source).resolve(relative); }
function urlResolveObject(source, relative) {
  if (typeof source === 'string') source = urlParse(source);
  if (typeof relative === 'string') relative = urlParse(relative);
  source = Object(source); relative = Object(relative);
  var out = new Url(), take = function (from, names) { names.forEach(function (k) { if (from[k] !== undefined) out[k] = from[k]; }); }, all = Object.keys(out), path = relative.pathname || '';
  if (relative.protocol && (relative.protocol !== source.protocol || relative.slashes)) take(relative, all);
  else if (relative.slashes) { take(relative, all); out.protocol = source.protocol || null; }
  else if (!path && !relative.search && !relative.hash) take(source, all);
  else {
    take(source, ['protocol', 'slashes', 'auth', 'host', 'port', 'hostname']); take(relative, ['search', 'query', 'hash']);
    var from = source.pathname || '';
    if (path) out.pathname = normalizePath(path[0] === '/' ? path : from.slice(0, from.lastIndexOf('/') + 1) + path);
    else { out.pathname = from; if (!relative.search) take(source, ['search', 'query']); }
  }
  out.path = (out.pathname || '') + (out.search || '');
  out.href = build(out);
  return out;
}
function fileURLToPath(url) {
  if (typeof url === 'string') url = new URL(url);
  if (url.protocol !== 'file:') throw new TypeError('The URL must be of scheme file');
  if (url.hostname && url.hostname !== 'localhost') throw new TypeError('File URL host must be "localhost" or empty on this platform');
  return decodeURIComponent(url.pathname);
}
function pathToFileURL(path) {      // a path without a "/" in front gets one: the original does not look at the current folder
  path = path === undefined ? '' : String(path);
  return new URL('file://' + (path[0] === '/' ? '' : '/') + encodeURI(path).replace(/[?#]/g, encodeURIComponent));
}
function urlToHttpOptions(url) {
  if (typeof url === 'string') url = new URL(url);
  var o = { protocol: url.protocol, hostname: url.hostname, hash: url.hash, search: url.search, pathname: url.pathname, path: url.pathname + url.search, href: url.href };
  if (url.username || url.password) o.auth = url.username + ':' + url.password;
  if (url.port !== '') o.port = Number(url.port);
  return o;
}
function domainToASCII(domain) { if (arguments.length === 0) throw internal.coded(TypeError, 'ERR_MISSING_ARGS', 'The "domain" argument must be specified'); domain = String(domain); return domain.split('.').some(function (p) { return /^xn--/i.test(p) && /[^\0-\x7f]/.test(p); }) ? '' : asciiDomain(domain); }
function domainToUnicode(domain) {
  if (arguments.length === 0) throw internal.coded(TypeError, 'ERR_MISSING_ARGS', 'The "domain" argument must be specified');
  if (!asciiDomain(domain = String(domain))) return '';
  try { return domain.split('.').map(function (part) { if (!/^xn--/i.test(part)) return part; if (part.length === 4) throw new RangeError('empty'); return punycode.decode(part.slice(4)); }).join('.'); } catch (e) { return ''; }
}
module.exports = { URL: URL, URLSearchParams: URLSearchParams, Url: Url, parse: urlParse, format: urlFormat, resolve: urlResolve, resolveObject: urlResolveObject,
  fileURLToPath: fileURLToPath, fileURLToPathBuffer: function fileURLToPathBuffer(url) { return internal.require('buffer').Buffer.from(fileURLToPath(url)); }, pathToFileURL: pathToFileURL, urlToHttpOptions: urlToHttpOptions,
  domainToASCII: domainToASCII, domainToUnicode: domainToUnicode };
