// The web globals of jscore contexts: fetch, Headers, Request, Response, Blob, File, FormData, XMLHttpRequest. After the Fetch, File API and XMLHttpRequest standards, with the answers of
// Node 20 (undici) where there are any; the transport is http.js/https.js. XtouchPR's own code.
var Buffer = internal.require('buffer').Buffer, urlModule = internal.require('url'), URL = urlModule.URL, URLSearchParams = urlModule.URLSearchParams, util = internal.require('util'), events = internal.require('events');
var nextTick = internal.process.nextTick, timers = internal.timers;
function webstreams() { return internal.require('jsnet_webstreams'); }
function utf8(s) { var b = Buffer.from(String(s), 'utf8'); return new Uint8Array(b.buffer, b.byteOffset, b.byteLength); }
function text(bytes) { return new util.TextDecoder().decode(bytes); }
function copy(bytes) { var out = new Uint8Array(bytes.byteLength); out.set(bytes); return out; }
function viewBytes(v) { return v instanceof ArrayBuffer ? new Uint8Array(v) : new Uint8Array(v.buffer, v.byteOffset, v.byteLength); }
function isBuffer(v) { return v instanceof ArrayBuffer || ArrayBuffer.isView(v); }
function tag(C, name) { Object.defineProperty(C.prototype, Symbol.toStringTag, { value: name, configurable: true }); }
function needArgs(n, got, what) { if (got < n) throw new TypeError(what + ': ' + n + ' argument' + (n > 1 ? 's' : '') + ' required, but' + (got ? ' only' : '') + ' ' + got + ' found.'); }

// ---- Blob, File
var blobBytes = new WeakMap();
class Blob {
  constructor(parts, options) {
    var list = [], size = 0;
    if (parts !== undefined) {
      if (parts === null || typeof parts !== 'object' || typeof parts[Symbol.iterator] !== 'function') throw internal.invalidType('sources', 'of type sequence', parts);
      for (var p of parts) { var b = p === null ? new Uint8Array(0) : p instanceof Blob ? blobBytes.get(p) : isBuffer(p) ? copy(viewBytes(p)) : utf8(p); list.push(b); size += b.byteLength; }
    }
    if (options !== undefined && options !== null && typeof options !== 'object' && typeof options !== 'function') throw new TypeError("Failed to construct 'Blob': The provided value is not of type 'BlobPropertyBag'.");
    var bytes = new Uint8Array(size), at = 0;
    list.forEach(function (b) { bytes.set(b, at); at += b.byteLength; });
    var type = options && options.type !== undefined ? String(options.type) : '';
    blobBytes.set(this, bytes);
    Object.defineProperty(this, '_type', { value: /[^\x20-\x7e]/.test(type) ? '' : type.toLowerCase() });
  }
  get size() { return blobBytes.get(this).byteLength; }
  get type() { return this._type; }
  slice(start, end, type) {
    var bytes = blobBytes.get(this), n = bytes.byteLength;
    function rel(v, d) { if (v === undefined) return d; v = Math.trunc(Number(v)) || 0; return v < 0 ? Math.max(n + v, 0) : Math.min(v, n); }
    var a = rel(start, 0), b = rel(end, n), out = new Blob([], { type: type === undefined ? '' : type });
    blobBytes.set(out, bytes.subarray(a, Math.max(a, b)));
    return out;
  }
  text() { return Promise.resolve(text(blobBytes.get(this))); }
  arrayBuffer() { return Promise.resolve(copy(blobBytes.get(this)).buffer); }
  bytes() { return Promise.resolve(copy(blobBytes.get(this))); }
  stream() {
    var bytes = blobBytes.get(this), at = 0;
    return new (webstreams().ReadableStream)({ type: 'bytes', pull: function (c) { if (at >= bytes.byteLength) { c.close(); return; } var part = copy(bytes.subarray(at, at + 65536)); at += part.byteLength; c.enqueue(part); if (at >= bytes.byteLength) c.close(); } });
  }
}
tag(Blob, 'Blob');
class File extends Blob {
  constructor(parts, name, options) {
    if (arguments.length < 2) throw new TypeError("Failed to construct 'File': 2 arguments required, but only " + arguments.length + ' present.');
    super(parts, options);
    var modified = options && options.lastModified !== undefined ? Number(options.lastModified) : Date.now();
    Object.defineProperty(this, '_name', { value: String(name) }); Object.defineProperty(this, '_modified', { value: Number.isNaN(modified) ? 0 : Math.trunc(modified) });
  }
  get name() { return this._name; }
  get lastModified() { return this._modified; }
  get webkitRelativePath() { return ''; }
}
tag(File, 'File');

// ---- FormData
class FormData {
  constructor(form) {
    if (form !== undefined) throw new TypeError('FormData constructor: Argument 1 could not be converted to: undefined.');
    Object.defineProperty(this, '_list', { value: [], writable: true });
  }
  append(name, value, filename) { needArgs(2, arguments.length, "FormData.append"); this._list.push(entry('append', name, value, filename, arguments.length)); }
  set(name, value, filename) {
    needArgs(2, arguments.length, "FormData.set");
    var e = entry('set', name, value, filename, arguments.length), i = this._list.findIndex(function (x) { return x[0] === e[0]; });
    if (i < 0) this._list.push(e); else { this._list[i] = e; this._list = this._list.filter(function (x, k) { return k <= i || x[0] !== e[0]; }); }
  }
  delete(name) { needArgs(1, arguments.length, "FormData.delete"); name = String(name); this._list = this._list.filter(function (x) { return x[0] !== name; }); }
  get(name) { needArgs(1, arguments.length, "FormData.get"); name = String(name); var e = this._list.find(function (x) { return x[0] === name; }); return e ? e[1] : null; }
  getAll(name) { needArgs(1, arguments.length, "FormData.getAll"); name = String(name); return this._list.filter(function (x) { return x[0] === name; }).map(function (x) { return x[1]; }); }
  has(name) { needArgs(1, arguments.length, "FormData.has"); name = String(name); return this._list.some(function (x) { return x[0] === name; }); }
  entries() { return iterator(this._list.map(function (x) { return [x[0], x[1]]; }), 'FormData Iterator'); }
  keys() { return iterator(this._list.map(function (x) { return x[0]; }), 'FormData Iterator'); }
  values() { return iterator(this._list.map(function (x) { return x[1]; }), 'FormData Iterator'); }
  forEach(callback, thisArg) {
    needArgs(1, arguments.length, "FormData.forEach");
    if (typeof callback !== 'function') throw new TypeError("Failed to execute 'forEach' on 'FormData': parameter 1 is not of type 'Function'.");
    for (var e of this._list.slice()) callback.call(thisArg, e[1], e[0], this);
  }
}
FormData.prototype[Symbol.iterator] = FormData.prototype.entries; tag(FormData, 'FormData');
// The original's helpers, which scripts can see there.
helpers(FormData.prototype, { _encode: function _encode() { return multipart(this).bytes; }, _toMultipartBody: function _toMultipartBody(boundary) { if (boundary === undefined) boundary = boundaryOf(this); return { boundary: boundary, body: multipart(this, boundary).bytes }; }, _contentType: function _contentType() { return this._getContentType(boundaryOf(this)); },
  _getContentType: function _getContentType(boundary) { return 'multipart/form-data; boundary=' + boundary; } });
function helpers(proto, list) { Object.keys(list).forEach(function (k) { Object.defineProperty(proto, k, { value: list[k], writable: true, configurable: true }); }); }
function entry(method, name, value, filename, count) {
  name = String(name);
  if (value instanceof Blob) {
    if (!(value instanceof File) || count > 2) value = new File([value], count > 2 ? String(filename) : value instanceof File ? value.name : 'blob', { type: value.type, lastModified: value instanceof File ? value.lastModified : undefined });
  } else {
    if (count > 2) throw new TypeError("Failed to execute '" + method + "' on 'FormData': parameter 2 is not of type 'Blob'");
    value = String(value);
  }
  return [name, value];
}
function iterator(list, name) {
  var i = 0, it = { next: function () { return i < list.length ? { value: list[i++], done: false } : { value: undefined, done: true }; } };
  it[Symbol.iterator] = function () { return it; }; Object.defineProperty(it, Symbol.toStringTag, { value: name });
  return it;
}
// One boundary for a form, of the original's (undici's) form: _encode() and _contentType() belong together.
function boundaryOf(form) { if (!form._boundary) Object.defineProperty(form, '_boundary', { value: '----formdata-undici-0' + String(Math.floor(Math.random() * 1e11)).padStart(11, '0') }); return form._boundary; }
function multipart(form, boundary) {
  boundary = boundary === undefined ? boundaryOf(form) : boundary;
  var parts = [];
  function esc(s) { return s.replace(/\n/g, '%0A').replace(/\r/g, '%0D').replace(/"/g, '%22'); }
  form._list.forEach(function (e) {
    if (typeof e[1] === 'string') parts.push(utf8('--' + boundary + '\r\nContent-Disposition: form-data; name="' + esc(e[0].replace(/\r?\n|\r/g, '\r\n')) + '"\r\n\r\n' + e[1].replace(/\r?\n|\r/g, '\r\n') + '\r\n'));
    else { parts.push(utf8('--' + boundary + '\r\nContent-Disposition: form-data; name="' + esc(e[0].replace(/\r?\n|\r/g, '\r\n')) + '"; filename="' + esc(e[1].name) + '"\r\nContent-Type: ' + (e[1].type || 'application/octet-stream') + '\r\n\r\n')); parts.push(blobBytes.get(e[1])); parts.push(utf8('\r\n')); }
  });
  parts.push(utf8('--' + boundary + '--\r\n'));
  return { bytes: new Uint8Array(Buffer.concat(parts.map(function (p) { return Buffer.from(p.buffer, p.byteOffset, p.byteLength); }))), type: 'multipart/form-data; boundary=' + boundary };
}
// A multipart or urlencoded body back into a FormData (Body.formData()).
function parseForm(bytes, contentType) {
  var form = new FormData(), m = /^multipart\/form-data\s*;.*boundary=(?:"([^"]+)"|([^;]+))/i.exec(contentType || '');
  if (m) {
    var buf = Buffer.from(bytes.buffer, bytes.byteOffset, bytes.byteLength), delim = Buffer.from('--' + (m[1] || m[2]).trim(), 'latin1'), at = buf.indexOf(delim), fail = new TypeError('Failed to parse body as FormData.');
    if (at < 0) throw fail;
    for (;;) {
      at += delim.length;
      if (buf[at] === 45 && buf[at + 1] === 45) break;
      if (buf[at] !== 13 || buf[at + 1] !== 10) throw fail;
      at += 2;
      var headEnd = buf.indexOf('\r\n\r\n', at, 'latin1'), next = buf.indexOf(Buffer.concat([Buffer.from('\r\n', 'latin1'), delim]), headEnd < 0 ? at : headEnd + 2);
      if (headEnd < 0 || next < 0) throw fail;
      var head = buf.toString('utf8', at, headEnd), name = /name="([^"]*)"/i.exec(head), file = /filename="([^"]*)"/i.exec(head), type = /^content-type:\s*(.*)$/im.exec(head), body = buf.subarray(headEnd + 4, next);
      if (!name) throw fail;
      function un(s) { return s.replace(/%0A/g, '\n').replace(/%0D/g, '\r').replace(/%22/g, '"'); }
      if (file) form.append(un(name[1]), new File([body], un(file[1]), { type: type ? type[1].trim() : '' })); else form.append(un(name[1]), body.toString('utf8'));
      at = next + 2;
    }
    return form;
  }
  if (/^application\/x-www-form-urlencoded/i.test(contentType || '')) { new URLSearchParams(text(bytes)).forEach(function (v, k) { form.append(k, v); }); return form; }
  throw new TypeError('Content-Type was not one of "multipart/form-data" or "application/x-www-form-urlencoded".');
}

// ---- Headers
var nameRe = /^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$/;
function headerValue(v) { return (v === null ? '' : String(v)).replace(/^[\t\n\r ]+|[\t\n\r ]+$/g, ''); }
function checkHeader(method, name, value) {
  if (!nameRe.test(name)) throw new TypeError(method + ': "' + name + '" is an invalid header name.');
  if (value !== undefined && /[\0\r\n]/.test(value)) throw new TypeError(method + ': "' + value + '" is an invalid header value.');
}
class Headers {
  constructor(init) {
    Object.defineProperty(this, '_map', { value: new Map() }); Object.defineProperty(this, '_guard', { value: 'none', writable: true });
    if (init === undefined) return;
    if (init === null || (typeof init !== 'object' && typeof init !== 'function')) throw new TypeError('Headers constructor: Argument 1 could not be converted to one of: sequence<sequence<ByteString>>, record<ByteString, ByteString>.');
    if (typeof init[Symbol.iterator] === 'function') {
      for (var pair of init) {
        if (pair === null || typeof pair !== 'object' || typeof pair[Symbol.iterator] !== 'function') throw new TypeError("Headers constructor: The provided value cannot be converted to a sequence.");
        pair = Array.from(pair);
        if (pair.length !== 2) throw new TypeError('Headers constructor: expected name/value pair to be length 2, found ' + pair.length + '.');
        add(this, 'Headers.append', pair[0], pair[1]);
      }
    } else for (var k of Reflect.ownKeys(init)) { var d = Reflect.getOwnPropertyDescriptor(init, k); if (d && d.enumerable) { if (typeof k === 'symbol') throw new TypeError('Headers constructor: Key ' + String(k) + ' in init is a symbol, which cannot be converted to a ByteString.'); add(this, 'Headers.append', k, init[k]); } }
  }
  append(name, value) { needArgs(2, arguments.length, 'Headers.append'); guard(this); add(this, 'Headers.append', name, value); }
  set(name, value) { needArgs(2, arguments.length, 'Headers.set'); guard(this); name = String(name); value = headerValue(value); checkHeader('Headers.set', name, value); this._map.set(name.toLowerCase(), { name: name, values: [value] }); }
  get(name) { needArgs(1, arguments.length, 'Headers.get'); name = String(name); checkHeader('Headers.get', name); var e = this._map.get(name.toLowerCase()); return e ? e.values.join(', ') : null; }
  has(name) { needArgs(1, arguments.length, 'Headers.has'); name = String(name); checkHeader('Headers.has', name); return this._map.has(name.toLowerCase()); }
  delete(name) { needArgs(1, arguments.length, 'Headers.delete'); guard(this); name = String(name); checkHeader('Headers.delete', name); this._map.delete(name.toLowerCase()); }
  getSetCookie() { var e = this._map.get('set-cookie'); return e ? e.values.slice() : []; }
  forEach(callback, thisArg) {
    needArgs(1, arguments.length, 'Headers.forEach');
    if (typeof callback !== 'function') throw new TypeError("Headers.forEach: parameter 1 is not of type 'Function'.");
    for (var e of sorted(this)) callback.call(thisArg, e[1], e[0], this);
  }
  keys() { return iterator(sorted(this).map(function (e) { return e[0]; }), 'Headers Iterator'); }
  values() { return iterator(sorted(this).map(function (e) { return e[1]; }), 'Headers Iterator'); }
  entries() { return iterator(sorted(this), 'Headers Iterator'); }
}
helpers(Headers.prototype, { _toObject: function _toObject() { var o = {}; this.forEach(function (v, k) { o[k] = v; }); return o; } });
Headers.prototype[Symbol.iterator] = Headers.prototype.entries; tag(Headers, 'Headers');
function guard(h) { if (h._guard === 'immutable') throw new TypeError('immutable'); }
function add(h, method, name, value) {
  name = String(name); value = headerValue(value); checkHeader(method, name, value);
  var e = h._map.get(name.toLowerCase());
  if (e) e.values.push(value); else h._map.set(name.toLowerCase(), { name: name, values: [value] });
}
function sorted(h) {
  var out = [];
  Array.from(h._map.keys()).forEach(function (k) { var e = h._map.get(k); if (k === 'set-cookie') e.values.forEach(function (v) { out.push([k, v]); }); else out.push([k, e.values.join(', ')]); });
  return out;
}
function fillHeaders(h, init) { var src = init instanceof Headers ? init : new Headers(init); src._map.forEach(function (e, k) { h._map.set(k, { name: e.name, values: e.values.slice() }); }); }

// ---- Body: what Request and Response share
function extract(init) {                                         // -> { bytes | stream, type }
  var RS = webstreams().ReadableStream;
  if (typeof init === 'string') return { bytes: utf8(init), type: 'text/plain;charset=UTF-8' };
  if (init instanceof URLSearchParams) return { bytes: utf8(init.toString()), type: 'application/x-www-form-urlencoded;charset=UTF-8' };
  if (init instanceof Blob) return { bytes: blobBytes.get(init), type: init.type || null };
  if (isBuffer(init)) return { bytes: copy(viewBytes(init)), type: null };
  if (init instanceof FormData) return multipart(init);
  if (init instanceof RS) { if (init.locked) throw new TypeError('Response body object should not be disturbed or locked'); return { stream: init, type: null }; }
  if (init && typeof init[Symbol.asyncIterator] === 'function') { var it = init[Symbol.asyncIterator](); return { type: null, stream: new RS({ pull: function (c) { return it.next().then(function (r) { if (r.done) c.close(); else c.enqueue(typeof r.value === 'string' ? utf8(r.value) : viewBytes(r.value)); }); }, cancel: function (reason) { if (it.return) return it.return(reason); } }) }; }
  return { bytes: utf8(String(init)), type: 'text/plain;charset=UTF-8' };
}
class Body {
  _initBody(init) {
    var b = init === null || init === undefined ? null : extract(init);
    Object.defineProperty(this, '_body', { value: b, writable: true, configurable: true }); Object.defineProperty(this, '_used', { value: false, writable: true, configurable: true });
    return b;
  }
  get body() {
    var b = this._body;
    if (!b) return null;
    if (!b.stream) { var bytes = b.bytes, self = this; b.stream = new (webstreams().ReadableStream)({ type: 'bytes', pull: function (c) { self._used = true; if (bytes.byteLength) c.enqueue(copy(bytes)); c.close(); } }); b.own = true; }
    return b.stream;
  }
  get bodyUsed() { var b = this._body; return !!b && (this._used || (!!b.stream && !b.own && !!b.stream._disturbed)); }
  _consumeBody() {
    var b = this._body, self = this;
    if (!b) return Promise.resolve(new Uint8Array(0));
    if (this.bodyUsed || (b.stream && b.stream.locked)) return Promise.reject(new TypeError('Body already consumed'));
    this._used = true;
    if (b.bytes && (!b.stream || b.own)) return Promise.resolve(b.bytes);
    var reader = b.stream.getReader(), chunks = [];
    function pump() { return reader.read().then(function (r) { if (r.done) return new Uint8Array(Buffer.concat(chunks)); if (!isBuffer(r.value)) throw new TypeError('Received non-Uint8Array chunk'); var v = viewBytes(r.value); chunks.push(Buffer.from(v.buffer, v.byteOffset, v.byteLength)); return pump(); }); }
    return pump();
  }
  text() { return this._consumeBody().then(text); }
  json() { return this._consumeBody().then(function (b) { var s = text(b); try { return JSON.parse(s); } catch (e) { throw new SyntaxError(e.message + '; body[0..200]: ' + s.slice(0, 200)); } }); }
  arrayBuffer() { return this._consumeBody().then(function (b) { return copy(b).buffer; }); }
  blob() { var type = this.headers.get('content-type') || this._body && this._body.type || ''; return this._consumeBody().then(function (b) { return new Blob([b], { type: type }); }); }
  formData() { var type = this.headers.get('content-type') || this._body && this._body.type; return this._consumeBody().then(function (b) { return parseForm(b, type); }); }
}
function cloneBody(from, to) {
  var b = from._body;
  if (!b) { Body.prototype._initBody.call(to, null); return; }
  if (from.bodyUsed || (b.stream && b.stream.locked)) throw new TypeError(from instanceof Request ? 'unusable' : 'Response.clone: Body has already been consumed.');
  Body.prototype._initBody.call(to, null);
  if (b.bytes && (!b.stream || b.own)) to._body = { bytes: b.bytes, type: b.type };
  else { var pair = b.stream.tee(); b.stream = pair[0]; to._body = { stream: pair[1], type: b.type }; }
}

// ---- Request
var plainMethods = { DELETE: 1, GET: 1, HEAD: 1, OPTIONS: 1, POST: 1, PUT: 1 }, forbiddenMethods = { CONNECT: 1, TRACE: 1, TRACK: 1 };
class Request extends Body {
  constructor(input, init) {
    super();
    needArgs(1, arguments.length, 'Request constructor');
    if (init !== undefined && init !== null && typeof init !== 'object' && typeof init !== 'function') throw new TypeError("Request constructor: Expected init (\"RequestInit\") to be an instance of RequestInit.");
    init = init || {};
    var st = { method: 'GET', url: null, headers: new Headers(), mode: 'cors', credentials: 'same-origin', cache: 'default', redirect: 'follow', referrer: 'about:client', referrerPolicy: '', integrity: '', keepalive: false, duplex: 'half', signal: null }, base = null;
    if (input instanceof Request) { base = input; Object.keys(st).forEach(function (k) { if (k !== 'headers' && k !== 'signal') st[k] = input['_' + k] !== undefined ? input['_' + k] : st[k]; }); st.url = input._url; fillHeaders(st.headers, input.headers); }
    else {
      var parsed;
      try { parsed = new URL(String(input)); } catch (e) { throw new TypeError('Invalid URL: ' + (input === undefined ? '' : String(input))); }
      if (parsed.username || parsed.password) throw new TypeError('Request cannot be constructed from a URL that includes credentials: ' + String(input));
      st.url = parsed.href;
    }
    if (init.method !== undefined) {
      var method = String(init.method), upper = method.toUpperCase();
      if (!nameRe.test(method)) throw new TypeError("'" + method + "' is not a valid HTTP method.");
      if (forbiddenMethods[upper]) throw new TypeError("'" + method + "' HTTP method is unsupported.");
      st.method = upper;
    }
    [['mode', ['navigate', 'same-origin', 'no-cors', 'cors']], ['credentials', ['omit', 'same-origin', 'include']], ['cache', ['default', 'no-store', 'reload', 'no-cache', 'force-cache', 'only-if-cached']], ['redirect', ['follow', 'error', 'manual']],
      ['referrerPolicy', ['', 'no-referrer', 'no-referrer-when-downgrade', 'same-origin', 'origin', 'strict-origin', 'origin-when-cross-origin', 'strict-origin-when-cross-origin', 'unsafe-url']], ['duplex', ['half']]].forEach(function (d) {
      var v = init[d[0]];
      if (v === undefined) return;
      v = String(v);
      if (d[1].indexOf(v) < 0) throw new TypeError("Request constructor: " + v + " is not an accepted type. Expected one of " + d[1].join(', ') + ".");
      st[d[0]] = v;
    });
    if (init.mode === 'navigate') throw new TypeError('Request constructor: invalid request mode navigate.');
    if (init.integrity !== undefined) st.integrity = String(init.integrity);
    if (init.keepalive !== undefined) st.keepalive = !!init.keepalive;
    if (init.referrer !== undefined) { var ref = String(init.referrer); if (ref === '') st.referrer = ''; else { try { st.referrer = new URL(ref).href; } catch (e) { throw Object.assign(new TypeError('Referrer "' + ref + '" is not a valid URL.'), { cause: e }); } } }
    var signal = init.signal !== undefined ? init.signal : base ? base.signal : undefined;
    if (signal !== undefined && signal !== null && !(signal instanceof events.AbortSignal)) throw new TypeError("Failed to construct 'Request': member signal is not of type AbortSignal.");
    var own = new events.AbortController();
    if (signal) { if (signal.aborted) own.abort(signal.reason); else signal.addEventListener('abort', function () { own.abort(signal.reason); }, { once: true }); }
    if (init.headers !== undefined) { st.headers = new Headers(); fillHeaders(st.headers, init.headers); }
    var bodyInit = init.body !== undefined && init.body !== null ? init.body : null;
    if ((bodyInit !== null || (base && base._body)) && (st.method === 'GET' || st.method === 'HEAD')) throw new TypeError('Body not allowed for GET or HEAD');
    var b = null;
    if (bodyInit !== null) {
      b = this._initBody(bodyInit);
      if (isForm(b.type) && !st.headers.has('content-type')) st.headers.append('content-type', b.type);
      if (b.stream && !b.bytes && init.duplex === undefined) throw new TypeError('RequestInit: duplex option is required when sending a body.');
    } else if (base && base._body) {
      if (base.bodyUsed || (base._body.stream && base._body.stream.locked)) throw new TypeError('Cannot construct a Request with a Request object that has already been used.');
      this._initBody(null); this._body = base._body; base._body = { bytes: new Uint8Array(0), type: null }; base._used = true;
    } else this._initBody(null);
    var self = this;
    Object.keys(st).forEach(function (k) { Object.defineProperty(self, '_' + k, { value: st[k], writable: true }); });
    this._signal = own.signal;
  }
  get method() { return this._method; }
  get url() { return this._url; }
  get headers() { return this._headers; }
  get destination() { return ''; }
  get referrer() { return this._referrer === 'no-referrer' ? '' : this._referrer; }
  get referrerPolicy() { return this._referrerPolicy; }
  get mode() { return this._mode; }
  get credentials() { return this._credentials; }
  get cache() { return this._cache; }
  get redirect() { return this._redirect; }
  get integrity() { return this._integrity; }
  get keepalive() { return this._keepalive; }
  get isReloadNavigation() { return false; }
  get isHistoryNavigation() { return false; }
  get signal() { return this._signal; }
  get duplex() { return 'half'; }
  clone() {
    var out = Object.create(Request.prototype), self = this;
    cloneBody(this, out);
    Object.getOwnPropertyNames(this).forEach(function (k) { if (k !== '_body' && k !== '_used') Object.defineProperty(out, k, { value: self[k], writable: true }); });
    out._headers = new Headers(); fillHeaders(out._headers, this._headers);
    var own = new events.AbortController(), signal = this._signal;
    if (signal.aborted) own.abort(signal.reason); else signal.addEventListener('abort', function () { own.abort(signal.reason); }, { once: true });
    out._signal = own.signal;
    return out;
  }
}
tag(Request, 'Request');

// ---- Response
var nullBodyStatus = { 101: 1, 103: 1, 204: 1, 205: 1, 304: 1 }, redirectStatus = { 301: 1, 302: 1, 303: 1, 307: 1, 308: 1 };
// The headers of a request or a response name the type of a form only, as in the original (29 Dec 2026; Node names every type). The type of the body itself is kept for blob() and formData().
function isForm(type) { return /^multipart\/form-data/i.test(type || ''); }
class Response extends Body {
  constructor(body, init) {
    super();
    if (init !== undefined && init !== null && typeof init !== 'object' && typeof init !== 'function') throw new TypeError("Response constructor: Expected init (\"ResponseInit\") to be an instance of ResponseInit.");
    init = init || {};
    var status = init.status === undefined ? 200 : init.status, statusText = init.statusText === undefined ? '' : String(init.statusText), headers = new Headers();
    if (init.status !== undefined) { status = Number(status); status = Number.isFinite(status) ? Math.trunc(status) & 0xffff : 0; }
    if (/[^\t\x20-\x7e\x80-\xff]/.test(statusText)) throw new TypeError('Invalid statusText');
    if (init.headers !== undefined) fillHeaders(headers, init.headers);
    if (body !== undefined && body !== null) {
      var b = this._initBody(body);
      if (isForm(b.type) && !headers.has('content-type')) headers.append('content-type', b.type);
    } else this._initBody(null);
    setResponse(this, { type: 'default', url: '', redirected: false, status: status, statusText: statusText, headers: headers });
  }
  get type() { return this._type; }
  get url() { return this._url; }
  get redirected() { return this._redirected; }
  get status() { return this._status; }
  get ok() { return this._status >= 200 && this._status <= 299; }
  get statusText() { return this._statusText; }
  get headers() { return this._headers; }
  clone() {
    var out = Object.create(Response.prototype), headers = new Headers();
    cloneBody(this, out); fillHeaders(headers, this._headers); headers._guard = this._headers._guard;
    setResponse(out, { type: this._type, url: this._url, redirected: this._redirected, status: this._status, statusText: this._statusText, headers: headers });
    return out;
  }
  static error() { var r = new Response(null); r._type = 'error'; r._status = 0; r._headers._guard = 'immutable'; return r; }
  static redirect(url, status) {
    needArgs(1, arguments.length, 'Response.redirect');
    var parsed;
    try { parsed = new URL(String(url)); } catch (e) { throw Object.assign(new TypeError('Failed to parse URL from ' + String(url)), { cause: e }); }
    status = status === undefined ? 302 : Number(status);
    if (!redirectStatus[status]) throw new RangeError('Invalid redirect status code');
    var r = new Response(null, { status: status });
    r._headers.set('location', parsed.href); r._headers._guard = 'immutable';
    return r;
  }
  static json(data, init) {
    needArgs(1, arguments.length, 'Response.json');
    var s = JSON.stringify(data);
    if (s === undefined) throw new TypeError('Value is not JSON serializable');
    var r = new Response(s, init);
    if (!(init && init.headers !== undefined && new Headers(init.headers).has('content-type'))) r._headers.set('content-type', 'application/json');
    return r;
  }
}
tag(Response, 'Response');
function setResponse(r, st) { Object.keys(st).forEach(function (k) { Object.defineProperty(r, '_' + k, { value: st[k], writable: true, configurable: true }); }); }

// ---- fetch
function abortReason(signal) { return signal.reason !== undefined ? signal.reason : new events.DOMException('This operation was aborted', 'AbortError'); }
function failed(cause) { var e = new TypeError('fetch failed'); if (cause !== undefined) e.cause = cause; return e; }
function zlib() { try { var z = internal.require('zlib'); return z && typeof z.createGunzip === 'function' ? z : null; } catch (e) { return null; } }
function fetch(input, init) {
  var request;
  try { request = new Request(input, init); } catch (e) { return Promise.reject(e); }
  var signal = request.signal;
  if (signal.aborted) return Promise.reject(abortReason(signal));
  return new Promise(function (resolve, reject) {
    var current = null, settled = false, bodyController = null, dispatcher = init && init.agent;
    function fail(e) { if (!settled) { settled = true; reject(e); } else if (bodyController) { try { bodyController.error(e); } catch (x) {} } }
    function onAbort() { var e = abortReason(signal); if (current) current.destroy(e); fail(e); }
    signal.addEventListener('abort', onAbort, { once: true });
    function cleanup() { signal.removeEventListener('abort', onAbort); }
    var bodySource = request._body, method = request.method, headers = new Headers(); fillHeaders(headers, request.headers);
    if (bodySource) request._used = true;
    function go(url, hops, redirected) {
      var u;
      try { u = new URL(url); } catch (e) { cleanup(); return fail(failed(e)); }
      if (u.protocol === 'data:') { try { var r = dataResponse(u.href); r._url = u.href; cleanup(); settled = true; resolve(r); } catch (e) { cleanup(); fail(failed(e)); } return; }
      if (u.protocol !== 'http:' && u.protocol !== 'https:') { cleanup(); return fail(failed(new Error('unknown scheme'))); }
      var mod = internal.require(u.protocol === 'https:' ? 'https' : 'http'), out = [], compress = zlib();
      function def(name, value) { if (!headers.has(name)) out.push(name, value); }
      headers._map.forEach(function (e, k) { e.values.forEach(function (v) { out.push(k, v); }); });
      out.unshift('Host', u.host);
      if (!headers.has('connection')) out.splice(2, 0, 'Connection', method === 'HEAD' ? 'close' : 'keep-alive');          // undici closes after HEAD
      if (bodySource) def('Content-Type', 'application/x-www-form-urlencoded');          // whatever the body is, as the original sends it
      def('Accept', '*/*'); def('Accept-Language', 'en-US,en;q=0.9'); if (compress) def('Accept-Encoding', 'gzip, deflate'); def('User-Agent', 'node');
      var bytes = bodySource && bodySource.bytes && (!bodySource.stream || bodySource.own) ? bodySource.bytes : null;
      if (bytes) out.push('Content-Length', String(bytes.byteLength));
      else if (!bodySource && (method === 'POST' || method === 'PUT' || method === 'PATCH')) out.push('Content-Length', '0');
      else if (bodySource) out.push('Transfer-Encoding', 'chunked');
      var options = { protocol: u.protocol, hostname: u.hostname[0] === '[' ? u.hostname.slice(1, -1) : u.hostname, port: u.port || undefined, path: u.pathname + u.search, method: method, headers: out, setHost: false };
      if (dispatcher !== undefined) options.agent = dispatcher;
      var req;
      try { req = mod.request(options); } catch (e) { cleanup(); return fail(failed(e)); }
      current = req;
      req.on('error', function (e) { if (signal.aborted) return; cleanup(); fail(failed(e)); });
      req.on('response', function (res) {
        var status = res.statusCode, location = res.headers.location;
        if (redirectStatus[status] && location !== undefined && request.redirect !== 'manual') {
          res.resume();
          if (request.redirect === 'error') { cleanup(); req.destroy(); return fail(failed(new Error('unexpected redirect'))); }
          if (hops >= 20) { cleanup(); req.destroy(); return fail(failed(new Error('redirect count exceeded'))); }
          var target;
          try { target = new URL(location, u.href); } catch (e) { cleanup(); return fail(failed(e)); }
          if (((status === 301 || status === 302) && method === 'POST') || (status === 303 && method !== 'GET' && method !== 'HEAD')) { method = 'GET'; bodySource = null; ['content-encoding', 'content-language', 'content-location', 'content-type', 'content-length'].forEach(function (k) { headers._map.delete(k); }); }
          else if (bodySource && !bytes) { cleanup(); req.destroy(); return fail(failed(new Error('Request body is a stream and cannot be replayed for a redirect'))); }
          if (target.host !== u.host) ['authorization', 'cookie', 'proxy-authorization', 'host'].forEach(function (k) { headers._map.delete(k); });
          return go(target.href, hops + 1, true);
        }
        var h = new Headers();
        for (var i = 0; i < res.rawHeaders.length; i += 2) { try { add(h, 'Headers.append', res.rawHeaders[i], Buffer.from(res.rawHeaders[i + 1], 'latin1').toString('latin1')); } catch (e) {} }
        var source = res, coding = (res.headers['content-encoding'] || '').toLowerCase().trim(), noBody = method === 'HEAD' || nullBodyStatus[status] || method === 'CONNECT';
        if (compress && !noBody && coding && request.redirect !== 'manual' || (compress && !noBody && coding)) {
          var decoder = coding === 'gzip' || coding === 'x-gzip' ? compress.createGunzip({ flush: compress.constants.Z_SYNC_FLUSH, finishFlush: compress.constants.Z_SYNC_FLUSH }) : coding === 'deflate' ? compress.createInflate() : coding === 'br' && compress.createBrotliDecompress ? compress.createBrotliDecompress() : null;
          if (decoder) { res.on('error', function (e) { decoder.destroy(e); }); source = res.pipe(decoder); }
        }
        var response = Object.create(Response.prototype);
        Body.prototype._initBody.call(response, null);
        if (!noBody) {
          var RS = webstreams().ReadableStream, done = false;
          var rs = new RS({
            type: 'bytes',
            start: function (c) {
              bodyController = c;
              source.on('data', function (d) { c.enqueue(new Uint8Array(d.buffer.slice(d.byteOffset, d.byteOffset + d.byteLength))); if (c.desiredSize <= 0) source.pause(); });
              source.on('end', function () { done = true; cleanup(); try { c.close(); if (c.byobRequest) c.byobRequest.respond(0); } catch (e) {} });
              source.on('error', function (e) { if (done) return; done = true; cleanup(); try { c.error(signal.aborted ? abortReason(signal) : failed(e).cause && e.code === 'ECONNRESET' ? new TypeError('terminated', { cause: e }) : e); } catch (x) {} });
              source.on('close', function () { if (done) return; done = true; cleanup(); try { c.error(signal.aborted ? abortReason(signal) : new TypeError('terminated')); } catch (x) {} });
              source.pause();
            },
            pull: function () { source.resume(); },
            cancel: function (reason) { done = true; cleanup(); res.destroy(); req.destroy(); }
          }, { highWaterMark: 65536 });
          response._body = { stream: rs, type: null };
        } else { res.resume(); cleanup(); }
        h._guard = 'immutable';
        setResponse(response, { type: 'basic', url: u.href.replace(/#.*$/, ''), redirected: redirected, status: status, statusText: res.statusMessage, headers: h });
        settled = true; resolve(response);
      });
      if (!bodySource) req.end();
      else if (bytes) req.end(Buffer.from(bytes.buffer, bytes.byteOffset, bytes.byteLength));
      else {
        var reader = bodySource.stream.getReader();
        (function pump() {
          reader.read().then(function (r) {
            if (r.done) { req.end(); return; }
            if (!isBuffer(r.value)) throw new TypeError('Received non-Uint8Array chunk');
            var v = viewBytes(r.value);
            if (req.write(Buffer.from(v.buffer, v.byteOffset, v.byteLength)) === false) req.once('drain', pump); else pump();
          }).catch(function (e) { req.destroy(e); });
        })();
      }
    }
    go(request.url, 0, false);
  });
}
function dataResponse(href) {
  var m = /^data:([^,]*),([\s\S]*)$/.exec(href);
  if (!m) throw new TypeError('invalid data URL');
  var meta = m[1], base64 = /;\s*base64\s*$/i.test(meta), type = meta.replace(/;\s*base64\s*$/i, '').trim(), raw = m[2].replace(/#.*$/, '');
  var bytes = Buffer.from(raw.replace(/%([0-9a-fA-F]{2})/g, function (x, h) { return String.fromCharCode(parseInt(h, 16)); }), 'latin1');
  if (base64) { var s = bytes.toString('latin1').replace(/[\t\n\f\r ]/g, ''); if (!/^[A-Za-z0-9+/]*={0,2}$/.test(s) || s.replace(/=+$/, '').length % 4 === 1) throw new TypeError('invalid base64 in a data URL'); bytes = Buffer.from(s, 'base64'); }
  if (!type || type[0] === ';') type = 'text/plain' + (type || ';charset=US-ASCII');
  var r = new Response(new Uint8Array(bytes), { headers: { 'content-type': type } });
  r._type = 'basic'; r._headers._guard = 'immutable';
  return r;
}

// ---- XMLHttpRequest (asynchronous only: a script's thread cannot wait inside JavaScript for the network)
var defaultJar = null;
function XMLHttpRequest() {
  if (!(this instanceof XMLHttpRequest)) throw new TypeError("Failed to construct 'XMLHttpRequest': Please use the 'new' operator.");
  var self = this, st = { readyState: 0, status: 0, statusText: '', responseURL: '', responseType: '', timeout: 0, withCredentials: false, headers: [], method: 'GET', url: null, sendFlag: false, error: false, chunks: [], total: 0,
    responseHeaders: null, mime: null, req: null, timer: null, listeners: Object.create(null), handlers: Object.create(null), jar: undefined, cache: undefined, user: null, password: null };
  function target(owner, names, self) {
    var listeners = Object.create(null), handlers = Object.create(null);
    owner.addEventListener = function (type, fn) { if (typeof fn !== 'function' && !(fn && typeof fn.handleEvent === 'function')) return; var l = listeners[type] = listeners[type] || []; if (l.indexOf(fn) < 0) l.push(fn); };
    owner.removeEventListener = function (type, fn) { var l = listeners[type], i = l ? l.indexOf(fn) : -1; if (i >= 0) l.splice(i, 1); };
    names.forEach(function (n) { Object.defineProperty(owner, 'on' + n, { get: function () { return handlers[n] || null; }, set: function (v) { handlers[n] = typeof v === 'function' ? v : null; }, enumerable: true, configurable: true }); });
    return function fire(type, extra) {
      var who = self ? self() : owner, ev = Object.assign({ type: type, target: who, currentTarget: who, bubbles: false, cancelable: false, lengthComputable: false, loaded: 0, total: 0, timeStamp: Date.now() }, extra), list = (listeners[type] || []).slice();
      if (handlers[type]) list.unshift(handlers[type]);
      list.forEach(function (fn) { try { if (typeof fn === 'function') fn.call(who, ev); else fn.handleEvent(ev); } catch (e) { internal.report ? nextTick(function () { throw e; }) : null; } });
    };
  }
  var proto = {}, upload = {}, instance = null;
  Object.defineProperty(proto, 'constructor', { value: XMLHttpRequest, writable: true, configurable: true });
  var fire = target(proto, ['readystatechange', 'load', 'error', 'timeout', 'abort', 'loadend', 'progress', 'loadstart'], function () { return instance; }), fireUpload = target(upload, ['load', 'error', 'timeout', 'abort', 'loadend', 'progress', 'loadstart']);
  function state(n) { st.readyState = n; fire('readystatechange'); }
  function invalidState(what) { return new events.DOMException("Failed to " + what + " 'XMLHttpRequest': The object's state must be OPENED.", 'InvalidStateError'); }
  function bodyBytes() { return new Uint8Array(Buffer.concat(st.chunks)); }
  function charset() { var type = st.mime || (st.responseHeaders && st.responseHeaders.get('content-type')) || '', m = /charset\s*=\s*"?([^";\s]+)/i.exec(type); return m ? m[1] : 'utf-8'; }
  function decoded() { if (st.cache === undefined) { var d; try { d = new util.TextDecoder(charset()); } catch (e) { d = new util.TextDecoder(); } st.cache = d.decode(bodyBytes()); } return st.cache; }
  function finish(type) {                                        // error, abort, timeout
    if (st.timer) { timers.clearTimeout(st.timer); st.timer = null; }
    var req = st.req; st.req = null; st.error = true; st.chunks = []; st.total = 0; st.cache = undefined; st.responseHeaders = null; st.status = 0; st.statusText = '';
    if (req) { req.removeAllListeners('error'); req.on('error', function () {}); req.destroy(); }
    if (st.readyState === 4 || (st.readyState === 0) || (st.readyState === 1 && !st.sendFlag)) { st.sendFlag = false; if (type === 'abort') st.readyState = 0; return; }
    st.sendFlag = false; state(4);
    fireUpload(type); fireUpload('loadend'); fire(type); fire('loadend');
    if (type === 'abort') st.readyState = 0;
  }
  proto.open = function (method, url, async, user, password) {
    if (arguments.length < 2) throw new TypeError("Failed to execute 'open' on 'XMLHttpRequest': 2 arguments required, but only " + arguments.length + " present.");
    method = String(method);
    if (!nameRe.test(method)) throw new events.DOMException("Failed to execute 'open' on 'XMLHttpRequest': '" + method + "' is not a valid HTTP method.", 'SyntaxError');
    if (forbiddenMethods[method.toUpperCase()]) throw new events.DOMException("Failed to execute 'open' on 'XMLHttpRequest': '" + method + "' HTTP method is unsupported.", 'SecurityError');
    var u;
    try { u = new URL(String(url)); } catch (e) { throw new events.DOMException("Failed to execute 'open' on 'XMLHttpRequest': Invalid URL", 'SyntaxError'); }
    if (arguments.length > 2 && !async) throw new Error('Synchronous XMLHttpRequest is not supported');      // the original's answer
    if (st.req) finish('abort');
    if (arguments.length > 3 && user != null) u.username = user;
    if (arguments.length > 4 && password != null) u.password = password;
    st.method = plainMethods[method.toUpperCase()] ? method.toUpperCase() : method; st.url = u; st.headers = []; st.sendFlag = false; st.error = false; st.chunks = []; st.total = 0; st.cache = undefined; st.responseHeaders = null;
    st.status = 0; st.statusText = ''; st.responseURL = '';
    if (st.readyState !== 1) state(1); else st.readyState = 1;
  };
  proto.setRequestHeader = function (name, value) {
    if (arguments.length < 2) throw new TypeError("Failed to execute 'setRequestHeader' on 'XMLHttpRequest': 2 arguments required, but only " + arguments.length + " present.");
    if (st.readyState !== 1 || st.sendFlag) throw invalidState("execute 'setRequestHeader' on");
    name = String(name); value = headerValue(value);
    if (!nameRe.test(name)) throw new events.DOMException("Failed to execute 'setRequestHeader' on 'XMLHttpRequest': '" + name + "' is not a valid HTTP header field name.", 'SyntaxError');
    if (/[\0\r\n]/.test(value)) throw new events.DOMException("Failed to execute 'setRequestHeader' on 'XMLHttpRequest': '" + value + "' is not a valid HTTP header field value.", 'SyntaxError');
    var old = st.headers.find(function (h) { return h[0].toLowerCase() === name.toLowerCase(); });
    if (old) old[1] += ', ' + value; else st.headers.push([name, value]);
  };
  proto.overrideMimeType = function (mime) {
    if (st.readyState >= 3) throw new events.DOMException("Failed to execute 'overrideMimeType' on 'XMLHttpRequest': MimeType cannot be overridden when the state is LOADING or DONE.", 'InvalidStateError');
    st.mime = String(mime);
  };
  proto.send = function (body) {
    if (st.readyState !== 1 || st.sendFlag) throw invalidState("execute 'send' on");
    var u = st.url, bytes = null, type = null, jar = st.jar !== undefined ? st.jar : defaultJar;
    if (body !== undefined && body !== null && st.method !== 'GET' && st.method !== 'HEAD') { var b = extract(body); if (!b.bytes) throw new TypeError("Failed to execute 'send' on 'XMLHttpRequest': a stream body is not supported."); bytes = b.bytes; type = b.type; }
    st.sendFlag = true; st.error = false;
    fire('loadstart', { loaded: 0, total: 0 });
    if (bytes) fireUpload('loadstart', { loaded: 0, total: bytes.byteLength, lengthComputable: true });
    if (st.readyState !== 1 || !st.sendFlag) return;
    function go(u, method, payload, hops) {
      if (u.protocol !== 'http:' && u.protocol !== 'https:') { nextTick(function () { finish('error'); }); return; }
      var mod = internal.require(u.protocol === 'https:' ? 'https' : 'http'), headers = {};
      st.headers.forEach(function (h) { headers[h[0]] = h[1]; });
      function has(n) { return Object.keys(headers).some(function (k) { return k.toLowerCase() === n; }); }
      if (payload && type && !has('content-type')) headers['Content-Type'] = type;
      if (!has('accept')) headers.Accept = '*/*';
      if (jar && typeof jar.getCookieStringSync === 'function' && !has('cookie')) { try { var cookie = jar.getCookieStringSync(u.href); if (cookie) headers.Cookie = cookie; } catch (e) {} }
      var options = { protocol: u.protocol, hostname: u.hostname[0] === '[' ? u.hostname.slice(1, -1) : u.hostname, port: u.port || undefined, path: u.pathname + u.search, method: method, headers: headers };
      if (u.username || u.password) options.auth = decodeURIComponent(u.username) + ':' + decodeURIComponent(u.password);
      var req;
      try { req = mod.request(options); } catch (e) { nextTick(function () { finish('error'); }); return; }
      st.req = req;
      req.on('error', function () { if (st.req === req) finish('error'); });
      req.on('response', function (res) {
        if (st.req !== req) return;
        if (jar && typeof jar.setCookieSync === 'function') (res.headers['set-cookie'] || []).forEach(function (c) { try { jar.setCookieSync(c, u.href); } catch (e) {} });
        var location = res.headers.location;
        if (redirectStatus[res.statusCode] && location !== undefined && hops < 20) {
          var next; try { next = new URL(location, u.href); } catch (e) { res.resume(); finish('error'); return; }
          res.resume();
          var m2 = method, p2 = payload;
          if (((res.statusCode === 301 || res.statusCode === 302) && method === 'POST') || (res.statusCode === 303 && method !== 'GET' && method !== 'HEAD')) { m2 = 'GET'; p2 = null; }
          go(next, m2, p2, hops + 1);
          return;
        }
        var h = new Headers();
        for (var i = 0; i < res.rawHeaders.length; i += 2) { try { add(h, 'Headers.append', res.rawHeaders[i], res.rawHeaders[i + 1]); } catch (e) {} }
        st.status = res.statusCode; st.statusText = res.statusMessage; st.responseHeaders = h; st.rawHeaders = res.rawHeaders; st.responseURL = u.href.replace(/#.*$/, '');
        var total = +res.headers['content-length'] || 0;
        if (payload) { fireUpload('progress', { loaded: payload.byteLength, total: payload.byteLength, lengthComputable: true }); fireUpload('load', { loaded: payload.byteLength, total: payload.byteLength, lengthComputable: true }); fireUpload('loadend', { loaded: payload.byteLength, total: payload.byteLength, lengthComputable: true }); }
        state(2);
        res.on('data', function (d) {
          if (st.req !== req) return;
          st.chunks.push(d); st.total += d.length; st.cache = undefined;
          if (st.readyState !== 3) st.readyState = 3;
          fire('readystatechange'); fire('progress', { loaded: st.total, total: total, lengthComputable: total > 0 });
        });
        res.on('end', function () {
          if (st.req !== req) return;
          if (st.timer) { timers.clearTimeout(st.timer); st.timer = null; }
          st.req = null; st.sendFlag = false;
          state(4);
          fire('load', { loaded: st.total, total: total, lengthComputable: total > 0 }); fire('loadend', { loaded: st.total, total: total, lengthComputable: total > 0 });
        });
        res.on('error', function () { if (st.req === req) finish('error'); });
      });
      if (payload) req.end(Buffer.from(payload.buffer, payload.byteOffset, payload.byteLength)); else req.end();
    }
    if (st.timeout > 0) st.timer = timers.setTimeout(function () { st.timer = null; if (st.sendFlag) finish('timeout'); }, st.timeout);
    go(u, st.method, bytes, 0);
  };
  proto.abort = function () { finish('abort'); };
  proto.getResponseHeader = function (name) {
    if (arguments.length < 1) throw new TypeError("Failed to execute 'getResponseHeader' on 'XMLHttpRequest': 1 argument required, but only 0 present.");
    if (st.readyState < 2 || st.error || !st.responseHeaders) return null;
    if (/^set-cookie2?$/i.test(String(name))) return null;          // never shown to a page's script
    try { return st.responseHeaders.get(String(name)); } catch (e) { return null; }
  };
  proto.getAllResponseHeaders = function () {
    if (st.readyState < 2 || st.error || !st.responseHeaders) return '';
    return sorted(st.responseHeaders).sort(function (a, b) { return a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0; }).filter(function (e) { return e[0] !== 'set-cookie' && e[0] !== 'set-cookie2'; }).map(function (e) { return e[0] + ': ' + e[1] + '\r\n'; }).join('');
  };
  function getter(name, get, set) { Object.defineProperty(proto, name, { get: get, set: set, enumerable: true, configurable: true }); }
  getter('readyState', function () { return st.readyState; });
  getter('status', function () { return st.status; });
  getter('statusText', function () { return st.statusText; });
  getter('responseURL', function () { return st.responseURL; });
  getter('responseXML', function () { return null; });
  getter('upload', function () { return upload; });
  getter('responseType', function () { return st.responseType; }, function (v) {
    if (st.readyState >= 3) throw new events.DOMException("Failed to set the 'responseType' property on 'XMLHttpRequest': The response type cannot be set if the object's state is LOADING or DONE.", 'InvalidStateError');
    if (['', 'arraybuffer', 'blob', 'document', 'json', 'text'].indexOf(v) >= 0) st.responseType = v;
  });
  getter('timeout', function () { return st.timeout; }, function (v) { v = Number(v); st.timeout = v > 0 ? Math.trunc(v) : 0; });
  getter('withCredentials', function () { return st.withCredentials; }, function (v) {
    if ((st.readyState !== 0 && st.readyState !== 1) || st.sendFlag) throw new events.DOMException("Failed to set the 'withCredentials' property on 'XMLHttpRequest': The value may only be set if the object's state is UNSENT or OPENED.", 'InvalidStateError');
    st.withCredentials = !!v;
  });
  getter('cookieJar', function () { return st.jar !== undefined ? st.jar : defaultJar === null ? undefined : defaultJar; }, function (v) { st.jar = v; });
  getter('responseText', function () {
    if (st.responseType !== '' && st.responseType !== 'text') throw new events.DOMException("Failed to read the 'responseText' property from 'XMLHttpRequest': The value is only accessible if the object's 'responseType' is '' or 'text' (was '" + st.responseType + "').", 'InvalidStateError');
    return st.readyState < 3 || st.error ? '' : decoded();
  });
  getter('response', function () {
    var type = st.responseType;
    if (type === '' || type === 'text') return st.readyState < 3 || st.error ? '' : decoded();
    if (st.readyState !== 4 || st.error) return null;
    if (type === 'arraybuffer') return bodyBytes().buffer;
    if (type === 'blob') return new Blob([bodyBytes()], { type: st.mime || (st.responseHeaders && st.responseHeaders.get('content-type')) || '' });
    if (type === 'json') { try { return JSON.parse(text(bodyBytes())); } catch (e) { return null; } }
    return null;
  });
  ['UNSENT', 'OPENED', 'HEADERS_RECEIVED', 'LOADING', 'DONE'].forEach(function (n, i) { Object.defineProperty(proto, n, { value: i, enumerable: true }); });
  Object.setPrototypeOf(proto, XMLHttpRequest.prototype);
  instance = Object.create(proto);
  return instance;
}
['UNSENT', 'OPENED', 'HEADERS_RECEIVED', 'LOADING', 'DONE'].forEach(function (n, i) { Object.defineProperty(XMLHttpRequest, n, { value: i, enumerable: true }); });
XMLHttpRequest.setDefaultCookieJar = function (jar) { defaultJar = jar === undefined ? null : jar; };
XMLHttpRequest.getDefaultCookieJar = function () { return defaultJar === null ? undefined : defaultJar; };

exports.fetch = fetch; exports.Headers = Headers; exports.Request = Request; exports.Response = Response; exports.Blob = Blob; exports.File = File; exports.FormData = FormData; exports.XMLHttpRequest = XMLHttpRequest; exports.Body = Body;
