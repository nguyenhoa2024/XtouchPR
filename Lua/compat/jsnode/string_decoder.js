// require('string_decoder'): StringDecoder as Node's (bytes of a character that came in two pieces are joined).
var Buffer = internal.require('buffer').Buffer;
var names = { 'utf8': 'utf8', 'utf-8': 'utf8', 'hex': 'hex', 'base64': 'base64', 'base64url': 'base64url', 'ascii': 'ascii', 'latin1': 'latin1', 'binary': 'latin1', 'ucs2': 'utf16le', 'ucs-2': 'utf16le', 'utf16le': 'utf16le', 'utf-16le': 'utf16le' };
function StringDecoder(encoding) {
  var enc = encoding === undefined || encoding === null ? 'utf8' : names[String(encoding).toLowerCase()];
  if (!enc) throw new TypeError('Unknown encoding: ' + encoding);
  this.encoding = enc;
  Object.defineProperty(this, '_rest', { value: Buffer.alloc(0), writable: true });
}
// How many bytes at the end of b belong to a character that is not complete.
function incomplete(b, enc) {
  if (enc === 'utf16le') {
    var odd = b.length & 1, n = b.length - odd;
    if (n >= 2) { var u = b[n - 2] | (b[n - 1] << 8); if (u >= 0xd800 && u <= 0xdbff) return odd + 2; }
    return odd;
  }
  if (enc === 'base64' || enc === 'base64url') return b.length % 3;
  if (enc !== 'utf8') return 0;
  for (var back = 1; back <= 3 && back <= b.length; back++) {
    var c = b[b.length - back];
    if ((c & 0xc0) === 0x80) continue;
    var need = c >= 0xf0 && c <= 0xf4 ? 4 : c >= 0xe0 && c <= 0xef ? 3 : c >= 0xc2 && c <= 0xdf ? 2 : 1;
    return need > back ? back : 0;
  }
  return 0;
}
StringDecoder.prototype.write = function write(buf) {
  if (typeof buf === 'string') return buf;
  if (!ArrayBuffer.isView(buf)) throw internal.coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'First argument must be a Buffer or Uint8Array');
  var b = Buffer.from(buf.buffer, buf.byteOffset, buf.byteLength);
  if (this._rest.length) b = Buffer.concat([this._rest, b]);
  var keep = incomplete(b, this.encoding);
  this._rest = keep ? Buffer.from(b.subarray(b.length - keep)) : Buffer.alloc(0);
  return b.toString(this.encoding, 0, b.length - keep);
};
StringDecoder.prototype.end = function end(buf) {
  var out = buf === undefined ? '' : this.write(buf);
  if (this._rest.length) { out += this.encoding === 'utf8' ? '\ufffd' : this._rest.toString(this.encoding); this._rest = Buffer.alloc(0); }
  return out;
};
StringDecoder.prototype.text = function text(buf, offset) { return this.write(buf.subarray(offset)); };
// As the original answers (2026-12-27): lastNeed is the number of bytes that wait, lastTotal the size of the character they begin.
Object.defineProperty(StringDecoder.prototype, 'lastNeed', { get: function () { return this._rest.length; }, configurable: true });
Object.defineProperty(StringDecoder.prototype, 'lastTotal', { get: function () {
  if (!this._rest.length) return 0;
  var c = this._rest[0];
  return this.encoding === 'utf8' ? (c >= 0xf0 ? 4 : c >= 0xe0 ? 3 : 2) : this.encoding === 'utf16le' ? 2 : 3;
}, configurable: true });
module.exports = { StringDecoder: StringDecoder };
