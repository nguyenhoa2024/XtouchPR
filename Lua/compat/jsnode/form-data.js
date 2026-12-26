// require('form-data'): a multipart/form-data body built in memory, with the member names the original listed on 2026-12-26 (the npm package "form-data"). XtouchPR's own code, written from
// the package's public documentation; not compared with the package and not verified against the original. Values: strings, numbers, Buffers and typed arrays. There are no streams in this
// runtime: a stream as a value, pipe, submit and the internal stream members throw ERR_METHOD_NOT_IMPLEMENTED; send getBuffer() with getHeaders() instead.
var Buffer = internal.require('buffer').Buffer, coded = internal.coded, more = internal.host.more;
function FormData(options) {
  if (!(this instanceof FormData)) return new FormData(options);
  this._overheadLength = 0; this._valueLength = 0; this._valuesToMeasure = []; this._parts = [];
  options = options || {};
  for (var k in options) this[k] = options[k];
}
FormData.LINE_BREAK = '\r\n'; FormData.DEFAULT_CONTENT_TYPE = 'application/octet-stream';
function missing(name) { return function () { throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The ' + name + ' method is not implemented'); }; }
var P = FormData.prototype;
P._read = missing('_read');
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
  else throw coded(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'form-data: only strings, numbers, Buffers and typed arrays can be appended (there are no streams here)');
  var header = this._multiPartHeader(field, plain ? value.toString('utf8') : value, options);
  this._parts.push(Buffer.from(header, 'utf8'), value, Buffer.from(FormData.LINE_BREAK, 'utf8'));
  this._trackLength(header, value, options);
};
P.getHeaders = function (userHeaders) {
  var out = { 'content-type': 'multipart/form-data; boundary=' + this.getBoundary() };
  for (var k in userHeaders) if (Object.prototype.hasOwnProperty.call(userHeaders, k)) out[k.toLowerCase()] = userHeaders[k];
  return out;
};
P.hasKnownLength = function () { return true; };
P.getLengthSync = function () { var n = this._overheadLength + this._valueLength; if (this._parts.length) n += this._lastBoundary().length; return n; };
P._lengthRetriever = missing('_lengthRetriever');
P.getLength = function (cb) { var self = this; internal.global.nextTick(function () { cb(null, self.getLengthSync()); }); };
P._ensureStarted = missing('_ensureStarted'); P._pumpQueue = missing('_pumpQueue'); P._pumpStream = missing('_pumpStream');
P.pipe = missing('pipe'); P.pause = function () {}; P.resume = function () {}; P.submit = missing('submit');
P.getBuffer = function () { return Buffer.concat(this._parts.concat(this._parts.length ? [Buffer.from(this._lastBoundary(), 'utf8')] : [])); };
P.toString = function () { return '[object FormData]'; };
module.exports = FormData;
