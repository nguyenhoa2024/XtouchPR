// require('path'): POSIX paths, as Node's path.posix answers.
function check(v, name) { if (typeof v !== 'string') throw internal.invalidType(name, 'of type string', v); }
// Resolves "." and ".." segments.
function squeeze(path, absolute) {
  var out = [], parts = path.split('/');
  for (var i = 0; i < parts.length; i++) {
    var p = parts[i];
    if (p === '' || p === '.') continue;
    if (p === '..') { if (out.length && out[out.length - 1] !== '..') out.pop(); else if (!absolute) out.push('..'); }
    else out.push(p);
  }
  return out.join('/');
}
var path = {
  sep: '/', delimiter: ':',
  normalize: function normalize(p) {
    check(p, 'path');
    if (!p.length) return '.';
    var absolute = p[0] === '/', trailing = p[p.length - 1] === '/', s = squeeze(p, absolute);
    if (!s.length) return absolute ? '/' : trailing ? './' : '.';
    if (trailing) s += '/';
    return absolute ? '/' + s : s;
  },
  join: function join() {
    var joined;
    for (var i = 0; i < arguments.length; i++) { var a = arguments[i]; check(a, 'path'); if (a.length) joined = joined === undefined ? a : joined + '/' + a; }
    return joined === undefined ? '.' : path.normalize(joined);
  },
  resolve: function resolve() {
    var resolved = '', absolute = false;
    for (var i = arguments.length - 1; i >= -1 && !absolute; i--) {
      var p = i >= 0 ? arguments[i] : internal.process.cwd();
      check(p, 'paths[' + i + ']');
      if (!p.length) continue;
      resolved = p + '/' + resolved; absolute = p[0] === '/';
    }
    resolved = squeeze(resolved, absolute);
    return absolute ? '/' + resolved : resolved.length ? resolved : '.';
  },
  isAbsolute: function isAbsolute(p) { check(p, 'path'); return p.length > 0 && p[0] === '/'; },
  dirname: function dirname(p) {
    check(p, 'path');
    if (!p.length) return '.';
    var end = p.length;
    while (end > 1 && p[end - 1] === '/') end--;
    var at = p.lastIndexOf('/', end - 1);
    if (at < 0) return '.';
    while (at > 0 && p[at - 1] === '/') at--;
    if (at === 0) return p[1] === '/' && end > 2 && p.lastIndexOf('/', end - 1) === 1 ? '//' : '/';
    return p.slice(0, at);
  },
  basename: function basename(p, suffix) {
    if (suffix !== undefined) check(suffix, 'suffix');
    check(p, 'path');
    var end = p.length;
    while (end > 0 && p[end - 1] === '/') end--;
    var base = p.slice(p.lastIndexOf('/', end - 1) + 1, end);
    if (suffix !== undefined && suffix.length && suffix.length < base.length && base.slice(-suffix.length) === suffix) base = base.slice(0, -suffix.length);
    else if (suffix !== undefined && suffix === base && suffix.length === p.length) base = '';
    return base;
  },
  extname: function extname(p) {
    check(p, 'path');
    var end = p.length;
    while (end > 0 && p[end - 1] === '/') end--;
    var base = p.slice(p.lastIndexOf('/', end - 1) + 1, end), dot = base.lastIndexOf('.');
    if (dot <= 0 || base === '..') return '';
    return base.slice(dot);
  },
  relative: function relative(from, to) {
    check(from, 'from'); check(to, 'to');
    if (from === to) return '';
    from = path.resolve(from); to = path.resolve(to);
    if (from === to) return '';
    var a = from.split('/').filter(Boolean), b = to.split('/').filter(Boolean), same = 0;
    while (same < a.length && same < b.length && a[same] === b[same]) same++;
    var out = [];
    for (var i = same; i < a.length; i++) out.push('..');
    return out.concat(b.slice(same)).join('/');
  },
  parse: function parse(p) {
    check(p, 'path');
    var out = { root: '', dir: '', base: '', ext: '', name: '' };
    if (!p.length) return out;
    var absolute = p[0] === '/', end = p.length;
    if (absolute) out.root = '/';
    while (end > 1 && p[end - 1] === '/') end--;
    if (absolute && end === 1) { out.dir = '/'; return out; }
    var at = p.lastIndexOf('/', end - 1);
    out.base = p.slice(at + 1, end);
    var dot = out.base.lastIndexOf('.');
    if (dot > 0 && out.base !== '..') { out.ext = out.base.slice(dot); out.name = out.base.slice(0, dot); } else out.name = out.base;
    if (at > 0) out.dir = p.slice(0, at); else if (absolute) out.dir = '/';
    return out;
  },
  format: function format(o) {
    if (o === null || typeof o !== 'object') throw internal.invalidType('pathObject', 'of type object', o);
    var dir = o.dir || o.root, base = o.base || (o.name || '') + (o.ext ? (o.ext[0] === '.' ? '' : '.') + o.ext : '');
    if (!dir) return base;
    return dir === o.root ? dir + base : dir + '/' + base;
  },
  toNamespacedPath: function toNamespacedPath(p) { return p; }
};
path.posix = path;
module.exports = path;
