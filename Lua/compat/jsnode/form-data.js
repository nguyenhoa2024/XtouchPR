// require('form-data'): a multipart/form-data body built in memory, with the member names the original listed on 2026-12-26 (the npm package "form-data"). XtouchPR's own code, written from
// the package's public documentation; not compared with the package and not verified against the original. Values: strings, numbers, Buffers, typed arrays and readable streams.
// The form is itself a Readable (pipe, on('data')): its parts come out in order, a stream part is read when its turn comes. submit() sends it with http/https.
var Buffer = internal.require('buffer').Buffer, coded = internal.coded, more = internal.host.more, Readable = internal.require('stream').Readable;
function FormData(options) {
  if (!(this instanceof FormData)) return new FormData(options);
  Readable.call(this);
  this._overheadLength = 0; this._valueLength = 0; this._valuesToMeasure = []; this._parts = [];
  options = options || {};
  for (var k in options) this[k] = options[k];
}
FormData.LINE_BREAK = '\r\n'; FormData.DEFAULT_CONTENT_TYPE = 'application/octet-stream';
function missing(name) { return function () { throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The ' + name + ' method is not implemented'); }; }
Object.setPrototypeOf(FormData.prototype, Readable.prototype); Object.setPrototypeOf(FormData, Readable);
var P = FormData.prototype;
function isStream(v) { return !!v && typeof v === 'object' && typeof v.pipe === 'function' && typeof v.on === 'function'; }
// The next part goes out: bytes at once, a stream chunk by chunk; after the last one the closing boundary.
P._read = function () {
  var self = this;
  if (this._current) { this._current.resume(); return; }
  if (this._index === undefined) this._index = 0;
  if (this._index >= this._parts.length) { if (!this._closedOut) { this._closedOut = true; if (this._parts.length) this.push(Buffer.from(this._lastBoundary(), 'utf8')); this.push(null); } return; }
  var part = this._parts[this._index++];
  if (!isStream(part)) { this.push(part); return; }
  this._current = part;
  part.on('data', function (chunk) { if (!self.push(typeof chunk === 'string' ? Buffer.from(chunk) : chunk)) part.pause(); });
  part.on('end', function () { self._current = null; self._read(); });
  part.on('error', function (e) { self._error(e); self.destroy(e); });
  part.resume();
};
P._error = function (err) { if (!this.error) { this.error = err; } };
P.setBoundary = function (boundary) { if (typeof boundary !== 'string') throw new TypeError('FormData boundary must be a string'); this._boundary = boundary; };
P._generateBoundary = function () { var b = Buffer.alloc(12); more.random(b); this._boundary = '--------------------------' + b.toString('hex'); };
P.getBoundary = function () { if (!this._boundary) this._generateBoundary(); return this._boundary; };
P._lastBoundary = function () { return '--' + this.getBoundary() + '--' + FormData.LINE_BREAK; };
P._getContentDisposition = function (value, options) {
  var name = typeof options.filepath === 'string' ? options.filepath.replace(/\\/g, '/') : options.filename;
  return name ? 'filename="' + name + '"' : undefined;
};
P._getContentType = function (value, options) {
  if (options.contentType) return options.contentType;
  if (value && typeof value === 'object') return FormData.DEFAULT_CONTENT_TYPE;
};
P._multiPartHeader = function (field, value, options) {
  if (typeof options.header === 'string') return options.header;
  var disposition = this._getContentDisposition(value, options), type = this._getContentType(value, options), out = '';
  var headers = { 'Content-Disposition': ['form-data', 'name="' + field + '"'].concat(disposition || []), 'Content-Type': [].concat(type || []) };
  if (options.header && typeof options.header === 'object') for (var k in options.header) headers[k] = options.header[k];
  for (var name in headers) {
    var h = headers[name];
    if (h == null) continue;
    if (!Array.isArray(h)) h = [h];
    if (h.length) out += name + ': ' + h.join('; ') + FormData.LINE_BREAK;
  }
  return '--' + this.getBoundary() + FormData.LINE_BREAK + out + FormData.LINE_BREAK;
};
P._trackLength = function (header, value, options) {
  this._valueLength += options.knownLength != null ? Number(options.knownLength) : value.length;
  this._overheadLength += Buffer.byteLength(header) + FormData.LINE_BREAK.length;
};
P.append = function (field, value, options) {
  options = typeof options === 'string' ? { filename: options } : options || {};
  var plain = typeof value === 'string' || typeof value === 'number' || value == null;
  if (typeof value === 'number' || value == null) value = String(value);
  if (Array.isArray(value)) { this._error(new Error('Arrays are not supported.')); return; }
  if (typeof value === 'string') value = Buffer.from(value, 'utf8');
  else if (ArrayBuffer.isView(value)) value = Buffer.from(value.buffer, value.byteOffset, value.byteLength);
  else if (value instanceof ArrayBuffer) value = Buffer.from(value);
  else if (isStream(value)) { value.pause(); if (options.filename === undefined && options.filepath === undefined && typeof value.path === 'string') options = Object.assign({ filename: value.path.replace(/^.*[\\/]/, '') }, options); }
  else throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'form-data: a value must be a string, a number, a Buffer, a typed array or a readable stream');
  var header = this._multiPartHeader(field, plain ? value.toString('utf8') : value, options);
  this._parts.push(Buffer.from(header, 'utf8'), value, Buffer.from(FormData.LINE_BREAK, 'utf8'));
  if (isStream(value) && options.knownLength == null) { this._overheadLength += Buffer.byteLength(header) + FormData.LINE_BREAK.length; this._valuesToMeasure.push(value); }
  else this._trackLength(header, value, options);
};
P.getHeaders = function (userHeaders) {
  var out = { 'content-type': 'multipart/form-data; boundary=' + this.getBoundary() };
  for (var k in userHeaders) if (Object.prototype.hasOwnProperty.call(userHeaders, k)) out[k.toLowerCase()] = userHeaders[k];
  return out;
};
P.hasKnownLength = function () { return this._valuesToMeasure.length === 0; };
P.getLengthSync = function () {
  if (this._valuesToMeasure.length) { this._error(new Error('Cannot calculate proper length in synchronous way.')); throw this.error; }
  var n = this._overheadLength + this._valueLength; if (this._parts.length) n += this._lastBoundary().length; return n;
};
// The length of a stream part: a file stream by its file (and its start/end), an http answer by its content-length; anything else is not known.
P._lengthRetriever = function (value, callback) {
  if (typeof value.path === 'string' && 'fd' in value) {
    if (value.end !== undefined && value.end !== Infinity && value.start !== undefined) { callback(null, value.end + 1 - (value.start || 0)); return; }
    internal.require('fs').stat(value.path, function (err, stat) { if (err) callback(err); else callback(null, stat.size - (value.start || 0)); });
  } else if (value.headers && value.headers['content-length'] !== undefined) callback(null, +value.headers['content-length']);
  else callback('Unknown stream');
};
P.getLength = function (cb) {
  var self = this, n = this._overheadLength + this._valueLength, left = this._valuesToMeasure.length, failed = false;
  if (this._parts.length) n += this._lastBoundary().length;
  if (!left) { internal.global.nextTick(function () { cb(null, n); }); return; }
  this._valuesToMeasure.forEach(function (v) { self._lengthRetriever(v, function (err, length) { if (failed) return; if (err) { failed = true; cb(err); return; } n += length; if (--left === 0) cb(null, n); }); });
};
P._ensureStarted = missing('_ensureStarted'); P._pumpQueue = missing('_pumpQueue'); P._pumpStream = missing('_pumpStream');
P.pipe = function (dest, options) { return Readable.prototype.pipe.call(this, dest, options); }; P.pause = function () { return Readable.prototype.pause.call(this); }; P.resume = function () { return Readable.prototype.resume.call(this); };
P.submit = function (params, cb) {
  var self = this, options, request;
  if (typeof params === 'string') { var u = new (internal.require('url').URL)(params); options = { port: u.port || undefined, path: u.pathname + u.search, host: u.hostname, protocol: u.protocol }; }
  else { options = Object.assign({}, params); if (!options.port) options.port = options.protocol === 'https:' ? 443 : 80; }
  options.method = options.method || 'post'; options.headers = this.getHeaders(options.headers);
  request = internal.require(options.protocol === 'https:' ? 'https' : 'http').request(options);
  this.getLength(function (err, length) {
    if (err && err !== 'Unknown stream') { self._error(err); return; }
    if (!err && length) request.setHeader('Content-Length', length);
    self.pipe(request);
    if (cb) {
      var done = false, onResponse = function (res) { request.removeListener('error', onError); if (!done) { done = true; cb.call(self, null, res); } }, onError = function (e) { request.removeListener('response', onResponse); if (!done) { done = true; cb.call(self, e); } };
      request.on('error', onError); request.on('response', onResponse);
    }
  });
  return request;
};
P.getBuffer = function () {
  if (this._parts.some(isStream)) throw new Error('form-data: getBuffer() cannot hold a stream part; pipe() or submit() the form');
  return Buffer.concat(this._parts.concat(this._parts.length ? [Buffer.from(this._lastBoundary(), 'utf8')] : []));
};
P.toString = function () { return '[object FormData]'; };
module.exports = FormData;
