// require('util'): format, inspect and the helpers, written after Node's documented behaviour.
var toStr = Object.prototype.toString, hasOwn = Object.prototype.hasOwnProperty;
function tag(v) { return toStr.call(v).slice(8, -1); }
var TypedArray = Object.getPrototypeOf(Uint8Array);
var customSymbol = Symbol.for('nodejs.util.inspect.custom');

// ---- inspect
var defaults = { showHidden: false, depth: 2, colors: false, customInspect: true, showProxy: false, maxArrayLength: 100, maxStringLength: 10000, breakLength: 80, compact: 3, sorted: false, getters: false, numericSeparator: false };
function quote(s) {
  var q = "'";
  if (s.indexOf("'") >= 0) { if (s.indexOf('"') < 0) q = '"'; else if (s.indexOf('`') < 0 && s.indexOf('${') < 0) q = '`'; }
  var out = '';
  for (var i = 0; i < s.length; i++) {
    var c = s.charCodeAt(i), ch = s[i];
    if (ch === q) out += '\\' + ch;
    else if (ch === '\\') out += '\\\\';
    else if (ch === '\n') out += '\\n';
    else if (ch === '\t') out += '\\t';
    else if (ch === '\r') out += '\\r';
    else if (ch === '\b') out += '\\b';
    else if (ch === '\f') out += '\\f';
    else if (ch === '\v') out += '\\v';
    else if (c < 0x20 || c === 0x7f) out += '\\x' + (c < 16 ? '0' : '') + c.toString(16).toUpperCase();
    else if (c >= 0xd800 && c <= 0xdfff && !(c <= 0xdbff && s.charCodeAt(i + 1) >= 0xdc00 && s.charCodeAt(i + 1) <= 0xdfff) && !(c >= 0xdc00 && i > 0 && s.charCodeAt(i - 1) >= 0xd800 && s.charCodeAt(i - 1) <= 0xdbff)) out += '\\u' + c.toString(16).toUpperCase();
    else out += ch;
  }
  return q + out + q;
}
function formatNumber(n) { return Object.is(n, -0) ? '-0' : String(n); }
function formatPrimitive(ctx, v) {
  switch (typeof v) {
    case 'string': {
      var more = '';
      if (v.length > ctx.maxStringLength) { var left = v.length - ctx.maxStringLength; v = v.slice(0, ctx.maxStringLength); more = '... ' + left + ' more character' + (left > 1 ? 's' : ''); }
      if (ctx.compact !== true && v.length > 16 && v.length > ctx.breakLength - ctx.indentationLvl - 4) {
        var lines = [], from = 0, at;
        while ((at = v.indexOf('\n', from)) >= 0 && at < v.length - 1) { lines.push(v.slice(from, at + 1)); from = at + 1; }
        lines.push(v.slice(from));
        return lines.map(quote).join(' +\n' + ' '.repeat(ctx.indentationLvl + 2)) + more;
      }
      return quote(v) + more;
    }
    case 'number': return formatNumber(v);
    case 'bigint': return String(v) + 'n';
    case 'boolean': return String(v);
    case 'undefined': return 'undefined';
    default: return v.toString();      // symbol
  }
}
function constructorName(o) {
  for (var p = o; p !== null && p !== undefined; p = Object.getPrototypeOf(p)) {
    var d = Object.getOwnPropertyDescriptor(p, 'constructor');
    if (d && typeof d.value === 'function' && d.value.name !== '') return d.value.name;
  }
  return null;
}
function prefix(name, t, fallback, size) {
  if (name === null) return '[' + fallback + (size === undefined ? '' : '(' + size + ')') + ': null prototype] ';
  var s = name + (size === undefined ? '' : '(' + size + ')') + ' ';
  if (t !== '' && t !== name) s += '[' + t + '] ';
  return s;
}
function keyText(key) {
  if (typeof key === 'symbol') return '[' + key.toString() + ']';
  if (key === '__proto__') return "['__proto__']";
  return /^[a-zA-Z_][a-zA-Z_0-9]*$/.test(key) ? key : quote(key);
}
function property(ctx, value, depth, key, kind) {      // kind 0: object, 1: list element, 2: list extra key
  var desc = Object.getOwnPropertyDescriptor(value, key) || { value: value[key], enumerable: true }, text;
  if (desc.value !== undefined || !(desc.get || desc.set)) {
    ctx.indentationLvl += 2;
    text = formatValue(ctx, desc.value, depth);
    ctx.indentationLvl -= 2;
  } else if (desc.get) {
    text = desc.set ? '[Getter/Setter]' : '[Getter]';
    if (ctx.getters && (ctx.getters === true || (ctx.getters === 'get' && !desc.set) || (ctx.getters === 'set' && desc.set))) {
      try { var got = desc.get.call(value); ctx.indentationLvl += 2; text = text.slice(0, -1) + (got === null || typeof got !== 'object' ? ': ' + formatPrimitiveOrNull(ctx, got) + ']' : '] ' + formatValue(ctx, got, depth)); ctx.indentationLvl -= 2; }
      catch (e) { text = text.slice(0, -1) + ': <Inspection threw (' + (e && e.message) + ')>]'; }
    }
  } else text = '[Setter]';
  if (kind === 1) return text;
  var name = keyText(key);
  if (desc.enumerable === false) name = '[' + (typeof key === 'symbol' ? key.toString() : key) + ']';
  return name + ': ' + text;
}
function formatPrimitiveOrNull(ctx, v) { return v === null ? 'null' : typeof v === 'function' ? functionBase(v, constructorName(v), tag(v)) : formatPrimitive(ctx, v); }
function functionBase(f, name, t) {
  var src = Function.prototype.toString.call(f);
  if (/^class[\s{]/.test(src)) {
    var base = '[class ' + (f.name || '(anonymous)');
    var parent = Object.getPrototypeOf(f);
    if (parent && parent.name) base += ' extends ' + parent.name;
    return base + ']';
  }
  var kind = /^async\s*function\s*\*|^async\s*\*/.test(src) ? 'AsyncGeneratorFunction' : /^async[\s(]/.test(src) ? 'AsyncFunction' : /^function\s*\*|^\*/.test(src) ? 'GeneratorFunction' : 'Function';
  var out = '[' + kind + (f.name === '' || typeof f.name !== 'string' ? ' (anonymous)' : ': ' + f.name) + ']';
  if (name === null) out += ' [null prototype]';
  else if (name !== kind && name !== 'Function') out += ' ' + name;
  return out;
}
function errorText(e) {
  var name = e.name != null ? String(e.name) : 'Error', message = e.message != null ? String(e.message) : '', cname = constructorName(e), stack = typeof e.stack === 'string' ? e.stack : '';
  if (cname && cname !== name && name.indexOf(cname) < 0) name = cname + ' [' + name + ']';
  var head = message ? name + ': ' + message : name;
  if (!stack) return '[' + head + ']';
  if (stack.indexOf(head) === 0) return stack;      // an engine whose stack begins with the message
  return head + '\n' + stack.split('\n').map(function (l) { return '    at ' + l; }).join('\n');
}
function listEntries(ctx, value, depth, length, output) {
  var shown = Math.min(Math.max(0, ctx.maxArrayLength), length), holes = 0, i;
  function flush() { if (holes) { output.push('<' + holes + ' empty item' + (holes > 1 ? 's' : '') + '>'); holes = 0; } }
  for (i = 0; i < length && output.length < shown; i++) {
    if (!hasOwn.call(value, i)) { holes++; continue; }
    flush();
    output.push(property(ctx, value, depth, i, 1));
  }
  if (holes && output.length < shown) { flush(); }
  else if (holes) i -= holes;
  if (i < length) output.push('... ' + (length - i) + ' more item' + (length - i > 1 ? 's' : ''));
}
function typedEntries(ctx, value, length, output) {
  var shown = Math.min(Math.max(0, ctx.maxArrayLength), length);
  for (var i = 0; i < shown; i++) output.push(typeof value[i] === 'bigint' ? value[i] + 'n' : formatNumber(value[i]));
  if (shown < length) output.push('... ' + (length - shown) + ' more item' + (length - shown > 1 ? 's' : ''));
}
function group(ctx, output, value) {
  var total = 0, max = 0, count = output.length, extra = ctx.maxArrayLength < output.length;
  if (extra) count--;
  var lens = new Array(count);
  for (var i = 0; i < count; i++) { lens[i] = output[i].length; total += lens[i] + 2; if (max < lens[i]) max = lens[i]; }
  var actual = max + 2;
  if (actual * 3 + ctx.indentationLvl < ctx.breakLength && (total / actual > 5 || max <= 6)) {
    var bias = Math.sqrt(actual - total / output.length), biased = Math.max(actual - 3 - bias, 1);
    var columns = Math.min(Math.round(Math.sqrt(2.5 * biased * count) / biased), Math.floor((ctx.breakLength - ctx.indentationLvl) / actual), ctx.compact * 4, 15);
    if (columns <= 1) return output;
    var tmp = [], widths = [], j;
    for (i = 0; i < columns; i++) { var w = 0; for (j = i; j < output.length; j += columns) if (lens[j] > w) w = lens[j]; widths.push(w + 2); }
    var start = true;
    if (value !== undefined) for (i = 0; i < output.length; i++) if (typeof value[i] !== 'number' && typeof value[i] !== 'bigint') { start = false; break; }
    for (i = 0; i < count; i += columns) {
      var end = Math.min(i + columns, count), line = '';
      for (j = i; j < end - 1; j++) line += start ? (output[j] + ', ').padStart(widths[j - i], ' ') : (output[j] + ', ').padEnd(widths[j - i], ' ');
      line += start ? output[j].padStart(widths[j - i] - 2, ' ') : output[j];
      tmp.push(line);
    }
    if (extra) tmp.push(output[count]);
    output = tmp;
  }
  return output;
}
function reduce(ctx, output, base, braces, isList, depth, value) {
  if (ctx.compact !== true) {
    if (typeof ctx.compact === 'number' && ctx.compact >= 1) {
      var entries = output.length;
      if (isList && entries > 6) output = group(ctx, output, value);
      if (ctx.currentDepth - depth < ctx.compact && entries === output.length) {
        var start = output.length + ctx.indentationLvl + braces[0].length + base.length + 10, total = output.length + start, fits = total + output.length <= ctx.breakLength;
        for (var i = 0; fits && i < output.length; i++) { total += output[i].length; if (total > ctx.breakLength) fits = false; }
        if (fits && (base === '' || base.indexOf('\n') < 0)) {
          var joined = output.join(', ');
          if (joined.indexOf('\n') < 0) return (base ? base + ' ' : '') + braces[0] + ' ' + joined + ' ' + braces[1];
        }
      }
    }
    var indentation = '\n' + ' '.repeat(ctx.indentationLvl);
    return (base ? base + ' ' : '') + braces[0] + indentation + '  ' + output.join(',' + indentation + '  ') + indentation + braces[1];
  }
  var all = output.join(', ');
  return (base ? base + ' ' : '') + braces[0] + ' ' + all + ' ' + braces[1];
}
function formatValue(ctx, value, depth, typedArray) {
  if (value === null) return 'null';
  if (typeof value !== 'object' && typeof value !== 'function') return formatPrimitive(ctx, value);
  if (ctx.customInspect) {
    var custom = value[customSymbol];
    if (typeof custom === 'function' && custom !== inspect) {
      var d = ctx.depth === null ? null : ctx.depth - depth, opts = Object.assign({}, ctx.user, { depth: d });
      var r = custom.call(value, d, opts, inspect);
      if (r !== value) return typeof r !== 'object' || r === null ? (typeof r === 'string' ? r : formatValue(ctx, r, depth)) : formatValue(ctx, r, depth);
    }
  }
  if (ctx.seen.indexOf(value) >= 0) {
    var index = 1;
    if (ctx.circular === undefined) { ctx.circular = new Map(); ctx.circular.set(value, index); }
    else { index = ctx.circular.get(value); if (index === undefined) { index = ctx.circular.size + 1; ctx.circular.set(value, index); } }
    return '[Circular *' + index + ']';
  }
  return formatRaw(ctx, value, depth, typedArray);
}
function formatRaw(ctx, value, depth) {
  var name = constructorName(value), t = value[Symbol.toStringTag];
  if (typeof t !== 'string' || (t !== '' && name !== null && t === name)) t = '';
  var base = '', braces = ['{', '}'], keys, isList = false, output = [], kind = tag(value), entries = null, i;
  keys = Object.keys(value);
  if (ctx.showHidden) keys = Object.getOwnPropertyNames(value);
  var symbols = Object.getOwnPropertySymbols(value).filter(function (s) { return ctx.showHidden || Object.prototype.propertyIsEnumerable.call(value, s); });
  var isBuffer = value instanceof Uint8Array && value._isBuffer === true;
  if (Array.isArray(value)) {
    isList = true;
    var p = name !== 'Array' || t !== '' ? prefix(name, t, 'Array', value.length) : '';
    keys = keys.filter(function (k) { return !/^(0|[1-9][0-9]*)$/.test(k); });
    braces = [p + '[', ']'];
    if (value.length === 0 && keys.length === 0 && symbols.length === 0) return braces[0] + ']';
    entries = function () { listEntries(ctx, value, depth, value.length, output); };
  } else if (kind === 'Set' && value instanceof Set) {
    braces = [prefix(name, t, 'Set', value.size) + '{', '}'];
    if (value.size === 0 && keys.length === 0 && symbols.length === 0) return braces[0] + '}';
    entries = function () { ctx.indentationLvl += 2; value.forEach(function (v) { output.push(formatValue(ctx, v, depth)); }); ctx.indentationLvl -= 2; };
  } else if (kind === 'Map' && value instanceof Map) {
    braces = [prefix(name, t, 'Map', value.size) + '{', '}'];
    if (value.size === 0 && keys.length === 0 && symbols.length === 0) return braces[0] + '}';
    entries = function () { ctx.indentationLvl += 2; value.forEach(function (v, k) { output.push(formatValue(ctx, k, depth) + ' => ' + formatValue(ctx, v, depth)); }); ctx.indentationLvl -= 2; };
  } else if (isBuffer) {
    var hex = [], shown = Math.min(50, value.length);
    for (i = 0; i < shown; i++) hex.push((value[i] < 16 ? '0' : '') + value[i].toString(16));
    keys = keys.filter(function (k) { return !/^(0|[1-9][0-9]*)$/.test(k); });
    var extras = keys.map(function (k) { return ', ' + property(ctx, value, depth + 1, k, 0); }).join('');
    return '<' + (name || 'Buffer') + ' ' + hex.join(' ') + (value.length > shown ? ' ... ' + (value.length - shown) + ' more byte' + (value.length - shown > 1 ? 's' : '') : '') + extras + '>';
  } else if (value instanceof TypedArray) {
    isList = true;
    keys = keys.filter(function (k) { return !/^(0|[1-9][0-9]*)$/.test(k); });
    braces = [prefix(name, t, kind, value.length) + '[', ']'];
    if (value.length === 0 && keys.length === 0) return braces[0] + ']';
    entries = function () { typedEntries(ctx, value, value.length, output); };
  } else {
    if (kind === 'Arguments') { isList = true; braces = ['[Arguments] [', ']']; keys = keys.filter(function (k) { return !/^(0|[1-9][0-9]*)$/.test(k); }); entries = function () { listEntries(ctx, value, depth, value.length, output); }; }
    else if (typeof value === 'function') { base = functionBase(value, name, t); if (keys.length === 0 && symbols.length === 0) return base; }
    else if (kind === 'RegExp') { base = RegExp.prototype.toString.call(value); var rp = prefix(name, t, 'RegExp'); if (rp !== 'RegExp ') base = rp + base; if (keys.length === 0 && symbols.length === 0) return base; }
    else if (kind === 'Date') { base = isNaN(value.getTime()) ? 'Invalid Date' : Date.prototype.toISOString.call(value); var dp = prefix(name, t, 'Date'); if (dp !== 'Date ') base = dp + base; if (keys.length === 0 && symbols.length === 0) return base; }
    else if (kind === 'Error' || value instanceof Error) {
      base = errorText(value);
      keys = keys.filter(function (k) { return k !== 'stack' && k !== 'message' && k !== 'line' && k !== 'column' && k !== 'sourceURL'; });
      if ('cause' in value && keys.indexOf('cause') < 0 && hasOwn.call(value, 'cause')) keys.push('cause');
      if (keys.length === 0 && symbols.length === 0) return base;
    }
    else if (kind === 'ArrayBuffer' || kind === 'SharedArrayBuffer') {
      var bytes = new Uint8Array(value), hx = [];
      for (i = 0; i < Math.min(50, bytes.length); i++) hx.push((bytes[i] < 16 ? '0' : '') + bytes[i].toString(16));
      braces[0] = prefix(name, t, kind) + '{';
      output.push('[Uint8Contents]: <' + hx.join(' ') + (bytes.length > 50 ? ' ... ' + (bytes.length - 50) + ' more byte' + (bytes.length - 50 > 1 ? 's' : '') : '') + '>', 'byteLength: ' + value.byteLength);
    }
    else if (kind === 'DataView') { braces[0] = prefix(name, t, 'DataView') + '{'; output.push('byteLength: ' + value.byteLength, 'byteOffset: ' + value.byteOffset, 'buffer: ' + formatValue(ctx, value.buffer, depth + 1)); }
    else if (kind === 'Promise') { braces[0] = prefix(name, t, 'Promise') + '{'; if (keys.length === 0 && symbols.length === 0) return braces[0] + '}'; }      // its state cannot be read from JavaScript
    else if (kind === 'WeakSet' || kind === 'WeakMap') { braces[0] = prefix(name, t, kind) + '{'; output.push('<items unknown>'); }
    else if (kind === 'Number' || kind === 'String' || kind === 'Boolean' || kind === 'BigInt' || kind === 'Symbol') {
      var inner = value.valueOf();
      base = '[' + kind + (name !== kind ? ' (' + name + ')' : '') + ': ' + formatPrimitive(Object.assign({}, ctx, { breakLength: Infinity }), inner) + ']';
      if (kind === 'String') keys = keys.filter(function (k) { return !/^(0|[1-9][0-9]*)$/.test(k); });
      if (keys.length === 0 && symbols.length === 0) return base;
    }
    else if (kind === 'Module') braces[0] = '[Module' + (name === null ? ': null prototype' : '') + '] {';
    else {
      if (keys.length === 0 && symbols.length === 0) return (name === 'Object' && t === '' ? '' : prefix(name, t, 'Object')) + '{}';
      braces[0] = (name === 'Object' && t === '' ? '' : prefix(name, t, 'Object')) + '{';
    }
  }
  if (ctx.depth !== null && depth > ctx.depth) {
    var short = name === null ? '[' + (Array.isArray(value) ? 'Array' : 'Object') + ': null prototype]' : '[' + (Array.isArray(value) ? 'Array' : name || t || 'Object') + ']';
    return short;
  }
  depth += 1;
  ctx.seen.push(value);
  ctx.currentDepth = depth;
  var all = keys.concat(symbols), result;
  try {
    if (entries) entries();
    for (i = 0; i < all.length; i++) output.push(property(ctx, value, depth, all[i], isList ? 2 : 0));
  } finally { ctx.seen.pop(); }
  if (ctx.circular !== undefined) {
    var index = ctx.circular.get(value);
    if (index !== undefined) { var ref = '<ref *' + index + '>'; if (ctx.compact !== true) base = base === '' ? ref : ref + ' ' + base; else braces[0] = ref + ' ' + braces[0]; }
  }
  if (ctx.sorted) { var cmp = ctx.sorted === true ? undefined : ctx.sorted; if (!isList) output = output.sort(cmp); else if (keys.length > 1) { var tail = output.slice(output.length - keys.length).sort(cmp); output.splice.apply(output, [output.length - keys.length, keys.length].concat(tail)); } }
  result = reduce(ctx, output, base, braces, isList, depth, value);
  return result;
}
function inspect(value, opts) {
  var ctx = { seen: [], indentationLvl: 0, currentDepth: 0, circular: undefined, user: undefined };
  for (var k in defaults) ctx[k] = inspect.defaultOptions[k];
  if (arguments.length > 1) {
    if (arguments.length > 2 && arguments[2] !== undefined) ctx.depth = arguments[2];
    if (typeof opts === 'boolean') ctx.showHidden = opts;
    else if (opts) { ctx.user = opts; for (var key in opts) if (hasOwn.call(defaults, key) || key === 'stylize') ctx[key] = opts[key]; }
  }
  if (ctx.maxArrayLength === null) ctx.maxArrayLength = Infinity;
  if (ctx.maxStringLength === null) ctx.maxStringLength = Infinity;
  return formatValue(ctx, value, 0);
}
inspect.custom = customSymbol;
inspect.defaultOptions = Object.assign({}, defaults);
inspect.colors = { reset: [0, 0], bold: [1, 22], dim: [2, 22], italic: [3, 23], underline: [4, 24], inverse: [7, 27], hidden: [8, 28], strikethrough: [9, 29], black: [30, 39], red: [31, 39], green: [32, 39], yellow: [33, 39],
  blue: [34, 39], magenta: [35, 39], cyan: [36, 39], white: [37, 39], gray: [90, 39], grey: [90, 39] };
inspect.styles = { special: 'cyan', number: 'yellow', bigint: 'yellow', boolean: 'yellow', undefined: 'grey', null: 'bold', string: 'green', symbol: 'green', date: 'magenta', regexp: 'red', module: 'underline' };

// ---- format
function hasBuiltInToString(v) {
  if (!hasOwn.call(v, 'toString') && typeof v.toString === 'function') {
    for (var p = Object.getPrototypeOf(v); p; p = Object.getPrototypeOf(p)) {
      if (hasOwn.call(p, 'toString')) return p === Object.prototype || p === Error.prototype || p === Array.prototype || p === Date.prototype || p === RegExp.prototype || p === Function.prototype ||
        (typeof p.constructor === 'function' && /^(Eval|Range|Reference|Syntax|Type|URI|Aggregate)Error$|^(Map|Set|Promise|WeakMap|WeakSet|ArrayBuffer|DataView|U?Int(8|16|32)Array|Uint8ClampedArray|Float(32|64)Array|Big(Ui|I)nt64Array)$/.test(p.constructor.name) && p.constructor === internal.global[p.constructor.name]);
    }
    return true;
  }
  return typeof v.toString !== 'function';
}
function formatWithOptions(options, args) {
  var first = args[0], a = 0, str = '', join = '';
  if (typeof first === 'string') {
    if (args.length === 1) return first;
    var temp, last = 0;
    for (var i = 0; i < first.length - 1; i++) {
      if (first.charCodeAt(i) !== 37) continue;
      var next = first.charCodeAt(++i);
      if (a + 1 !== args.length) {
        switch (next) {
          case 115: { var s = args[++a]; temp = typeof s === 'number' ? formatNumber(s) : typeof s === 'bigint' ? s + 'n' : typeof s !== 'object' || s === null || s instanceof Date || !hasBuiltInToString(s) ? String(s) : inspect(s, Object.assign({}, options, { depth: 0, colors: false, compact: 3 })); break; }
          case 106: try { temp = JSON.stringify(args[++a]); } catch (e) { if (!/circular|cyclic/i.test(String(e && e.message))) throw e; temp = '[Circular]'; } break;
          case 100: { var d = args[++a]; temp = typeof d === 'bigint' ? d + 'n' : typeof d === 'symbol' ? 'NaN' : formatNumber(Number(d)); break; }
          case 79: temp = inspect(args[++a], options); break;
          case 111: temp = inspect(args[++a], Object.assign({}, options, { showHidden: true, showProxy: true, depth: 4 })); break;
          case 105: { var n = args[++a]; temp = typeof n === 'bigint' ? n + 'n' : typeof n === 'symbol' ? 'NaN' : formatNumber(parseInt(n)); break; }
          case 102: { var f = args[++a]; temp = typeof f === 'symbol' ? 'NaN' : formatNumber(parseFloat(f)); break; }
          case 99: a++; temp = ''; break;
          case 37: str += first.slice(last, i); last = i + 1; continue;
          default: continue;
        }
        if (last !== i - 1) str += first.slice(last, i - 1);
        str += temp; last = i + 1;
      } else if (next === 37) { str += first.slice(last, i); last = i + 1; }
    }
    if (last !== 0) { a++; join = ' '; if (last < first.length) str += first.slice(last); }
  }
  while (a < args.length) { var v = args[a]; str += join; str += typeof v !== 'string' ? inspect(v, options) : v; join = ' '; a++; }
  return str;
}
function format() { return formatWithOptions(undefined, Array.prototype.slice.call(arguments)); }

// ---- the rest
function inherits(ctor, superCtor) {
  if (typeof ctor !== 'function') throw internal.invalidType('ctor', 'of type function', ctor);
  if (superCtor === undefined || superCtor === null) throw internal.invalidType('superCtor', 'of type function', superCtor);
  if (superCtor.prototype === undefined || superCtor.prototype === null || typeof superCtor.prototype !== 'object') throw internal.invalidType('superCtor.prototype', 'of type object', superCtor.prototype);
  Object.defineProperty(ctor, 'super_', { value: superCtor, writable: true, configurable: true });
  Object.setPrototypeOf(ctor.prototype, superCtor.prototype);
}
var promisifyCustom = Symbol.for('nodejs.util.promisify.custom');
function promisify(original) {
  if (typeof original !== 'function') throw internal.invalidType('original', 'of type function', original);
  if (original[promisifyCustom]) {
    var fn = original[promisifyCustom];
    if (typeof fn !== 'function') throw internal.invalidType('util.promisify.custom', 'of type function', fn);
    return Object.defineProperty(fn, promisifyCustom, { value: fn, enumerable: false, writable: false, configurable: true });
  }
  function wrapped() {
    var self = this, args = Array.prototype.slice.call(arguments);
    return new Promise(function (resolve, reject) {
      args.push(function (err, value) { if (err) reject(err); else resolve(value); });
      original.apply(self, args);
    });
  }
  Object.setPrototypeOf(wrapped, Object.getPrototypeOf(original));
  Object.defineProperty(wrapped, promisifyCustom, { value: wrapped, enumerable: false, writable: false, configurable: true });
  return Object.defineProperties(wrapped, Object.getOwnPropertyDescriptors(original));
}
promisify.custom = promisifyCustom;
function callbackify(original) {
  if (typeof original !== 'function') throw internal.invalidType('original', 'of type function', original);
  function callbackified() {
    var args = Array.prototype.slice.call(arguments), cb = args.pop(), self = this;
    if (typeof cb !== 'function') throw internal.invalidType('last argument', 'of type function', cb);
    original.apply(this, args).then(function (v) { internal.process.nextTick(cb.bind(self), null, v); }, function (e) {
      if (!e) { var w = new Error('Promise was rejected with a falsy value'); w.code = 'ERR_FALSY_VALUE_REJECTION'; w.reason = e; e = w; }
      internal.process.nextTick(cb.bind(self), e);
    });
  }
  var d = Object.getOwnPropertyDescriptors(original);
  if (typeof d.length.value === 'number') d.length.value++;
  if (typeof d.name.value === 'string') d.name.value += 'Callbackified';
  delete d.prototype;
  Object.defineProperties(callbackified, d);
  return callbackified;
}
var warned = Object.create(null);
function deprecate(fn, msg, code) {
  if (typeof fn !== 'function') throw internal.invalidType('fn', 'of type function', fn);
  var done = false;
  function deprecated() {
    if (!done) { done = true; if (code === undefined || !warned[code]) { if (code !== undefined) warned[code] = true; internal.host.log('(node) ' + (code ? '[' + code + '] ' : '') + 'DeprecationWarning: ' + msg); } }
    return new.target ? Reflect.construct(fn, arguments, new.target) : fn.apply(this, arguments);
  }
  Object.setPrototypeOf(deprecated, fn);
  if (fn.prototype) deprecated.prototype = fn.prototype;
  return deprecated;
}
function debuglog(set) {
  set = String(set).toUpperCase();
  var env = internal.process.env.NODE_DEBUG || '', on = env.split(',').some(function (p) { p = p.trim().toUpperCase(); return p && new RegExp('^' + p.replace(/[|\\{}()[\]^$+?.]/g, '\\$&').replace(/\*/g, '.*') + '$').test(set); });
  var log = function () { if (on) internal.host.log(set + ' ' + internal.process.pid + ': ' + format.apply(null, arguments)); };
  log.enabled = on;
  return log;
}
function sameValueZero(a, b) { return a === b || (a !== a && b !== b); }
function deepEqual(a, b, strict, seen) {
  if (strict ? Object.is(a, b) : a == b || (a !== a && b !== b)) return true;      // eslint-disable-line eqeqeq
  if (typeof a !== 'object' || typeof b !== 'object' || a === null || b === null) return false;
  if (strict && Object.getPrototypeOf(a) !== Object.getPrototypeOf(b)) return false;
  var ta = tag(a), tb = tag(b), i;
  if (ta !== tb) return false;
  if (Array.isArray(a) !== Array.isArray(b)) return false;
  if (ta === 'Date') { if (a.getTime() !== b.getTime() && !(isNaN(a.getTime()) && isNaN(b.getTime()))) return false; }
  else if (ta === 'RegExp') { if (a.source !== b.source || a.flags !== b.flags || a.lastIndex !== b.lastIndex) return false; }
  else if (a instanceof Error || b instanceof Error) { if (a.message !== b.message || a.name !== b.name) return false; }
  else if (ta === 'Number' || ta === 'String' || ta === 'Boolean' || ta === 'BigInt' || ta === 'Symbol') { if (!Object.is(a.valueOf(), b.valueOf())) return false; }
  else if (ArrayBuffer.isView(a) && !(a instanceof DataView)) {
    if (a.length !== b.length) return false;
    for (i = 0; i < a.length; i++) if (strict ? !Object.is(a[i], b[i]) : a[i] != b[i]) return false;      // eslint-disable-line eqeqeq
  } else if (ta === 'ArrayBuffer') { var ua = new Uint8Array(a), ub = new Uint8Array(b); if (ua.length !== ub.length) return false; for (i = 0; i < ua.length; i++) if (ua[i] !== ub[i]) return false; }
  if (!seen) seen = [];
  for (i = 0; i < seen.length; i++) if (seen[i][0] === a && seen[i][1] === b) return true;
  seen.push([a, b]);
  try {
    if (ta === 'Set') {
      if (a.size !== b.size) return false;
      var rest = Array.from(b), ok = true;
      a.forEach(function (v) {
        if (!ok) return;
        var at = -1;
        for (var j = 0; j < rest.length; j++) if (typeof v !== 'object' || v === null ? (strict ? sameValueZero(v, rest[j]) : v == rest[j]) : deepEqual(v, rest[j], strict, seen)) { at = j; break; }      // eslint-disable-line eqeqeq
        if (at < 0) ok = false; else rest.splice(at, 1);
      });
      if (!ok) return false;
    } else if (ta === 'Map') {
      if (a.size !== b.size) return false;
      var good = true, left = Array.from(b);
      a.forEach(function (v, k) {
        if (!good) return;
        var at = -1;
        for (var j = 0; j < left.length; j++) if ((typeof k !== 'object' || k === null ? (strict ? sameValueZero(k, left[j][0]) : k == left[j][0]) : deepEqual(k, left[j][0], strict, seen)) && deepEqual(v, left[j][1], strict, seen)) { at = j; break; }      // eslint-disable-line eqeqeq
        if (at < 0) good = false; else left.splice(at, 1);
      });
      if (!good) return false;
    }
    var typed = ArrayBuffer.isView(a) && !(a instanceof DataView);
    var ka = Object.keys(a), kb = Object.keys(b);
    if (typed) { ka = ka.filter(function (k) { return !/^\d+$/.test(k); }); kb = kb.filter(function (k) { return !/^\d+$/.test(k); }); }
    if (Array.isArray(a) && a.length !== b.length) return false;
    if (ka.length !== kb.length) return false;
    for (i = 0; i < ka.length; i++) { if (!hasOwn.call(b, ka[i])) return false; if (!deepEqual(a[ka[i]], b[ka[i]], strict, seen)) return false; }
    if (strict) {
      var sa = Object.getOwnPropertySymbols(a).filter(function (s) { return Object.prototype.propertyIsEnumerable.call(a, s); }), sb = Object.getOwnPropertySymbols(b).filter(function (s) { return Object.prototype.propertyIsEnumerable.call(b, s); });
      if (sa.length !== sb.length) return false;
      for (i = 0; i < sa.length; i++) { if (sb.indexOf(sa[i]) < 0) return false; if (!deepEqual(a[sa[i]], b[sa[i]], strict, seen)) return false; }
    }
    return true;
  } finally { seen.pop(); }
}
internal.deepEqual = deepEqual;
var GeneratorFunction = Object.getPrototypeOf(function* () {}).constructor, AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
var types = {
  isDate: function (v) { return tag(v) === 'Date' && v instanceof Date; }, isRegExp: function (v) { return tag(v) === 'RegExp' && v instanceof RegExp; }, isPromise: function (v) { return v instanceof Promise; },
  isArrayBuffer: function (v) { return v instanceof ArrayBuffer; }, isArrayBufferView: function (v) { return ArrayBuffer.isView(v); }, isTypedArray: function (v) { return v instanceof TypedArray; },
  isDataView: function (v) { return v instanceof DataView; }, isMap: function (v) { return v instanceof Map; }, isSet: function (v) { return v instanceof Set; }, isWeakMap: function (v) { return v instanceof WeakMap; },
  isWeakSet: function (v) { return v instanceof WeakSet; }, isError: function (v) { return v instanceof Error; }, isNativeError: function (v) { return v instanceof Error; },
  isGeneratorFunction: function (v) { return v instanceof GeneratorFunction; }, isGeneratorObject: function (v) { return tag(v) === 'Generator'; }, isAsyncFunction: function (v) { return v instanceof AsyncFunction; },
  isSymbol: function (v) { return typeof v === 'symbol'; }, isStringObject: function (v) { return v instanceof String; }, isNumberObject: function (v) { return v instanceof Number; },
  isBooleanObject: function (v) { return v instanceof Boolean; }, isBoxedPrimitive: function (v) { return v instanceof String || v instanceof Number || v instanceof Boolean || (typeof v === 'object' && v !== null && (tag(v) === 'Symbol' || tag(v) === 'BigInt')); }
};
['Uint8Array', 'Uint8ClampedArray', 'Uint16Array', 'Uint32Array', 'Int8Array', 'Int16Array', 'Int32Array', 'Float32Array', 'Float64Array', 'BigInt64Array', 'BigUint64Array'].forEach(function (n) {
  var C = internal.global[n]; types['is' + n] = function (v) { return C !== undefined && v instanceof C; };
});

// ---- TextEncoder, TextDecoder (UTF-8, UTF-16LE, Latin-1)
function utf8Encode(s) {
  var out = new Uint8Array(s.length * 3), n = 0;
  for (var i = 0; i < s.length; i++) {
    var c = s.charCodeAt(i);
    if (c >= 0xd800 && c <= 0xdbff && i + 1 < s.length && s.charCodeAt(i + 1) >= 0xdc00 && s.charCodeAt(i + 1) <= 0xdfff) c = 0x10000 + ((c - 0xd800) << 10) + (s.charCodeAt(++i) - 0xdc00);
    else if (c >= 0xd800 && c <= 0xdfff) c = 0xfffd;
    if (c < 0x80) out[n++] = c;
    else if (c < 0x800) { out[n++] = 0xc0 | (c >> 6); out[n++] = 0x80 | (c & 63); }
    else if (c < 0x10000) { out[n++] = 0xe0 | (c >> 12); out[n++] = 0x80 | ((c >> 6) & 63); out[n++] = 0x80 | (c & 63); }
    else { out[n++] = 0xf0 | (c >> 18); out[n++] = 0x80 | ((c >> 12) & 63); out[n++] = 0x80 | ((c >> 6) & 63); out[n++] = 0x80 | (c & 63); }
  }
  return out.subarray(0, n);
}
// Decodes as the WHATWG standard: one U+FFFD per maximal invalid part. Answers the text; state.rest: how many bytes at the end are an unfinished character (stream), state.bad: something was invalid.
function utf8Decode(b, start, end, state) {
  var out = '', chunk = [], i = start;
  while (i < end) {
    var c = b[i], need = 0, lo = 0x80, hi = 0xbf, cp;
    if (c < 0x80) { chunk.push(c); i++; }
    else {
      if (c >= 0xc2 && c <= 0xdf) { need = 1; cp = c & 0x1f; }
      else if (c >= 0xe0 && c <= 0xef) { need = 2; cp = c & 0x0f; if (c === 0xe0) lo = 0xa0; if (c === 0xed) hi = 0x9f; }
      else if (c >= 0xf0 && c <= 0xf4) { need = 3; cp = c & 0x07; if (c === 0xf0) lo = 0x90; if (c === 0xf4) hi = 0x8f; }
      if (!need) { chunk.push(0xfffd); if (state) state.bad = true; i++; }
      else {
        var j = i + 1, okay = true;
        for (var k = 0; k < need; k++, j++) {
          if (j >= end) { if (state && state.stream) { state.rest = end - i; i = end; okay = null; } else okay = false; break; }
          var d = b[j];
          if (d < lo || d > hi) { okay = false; break; }
          lo = 0x80; hi = 0xbf; cp = (cp << 6) | (d & 0x3f);
        }
        if (okay === null) break;
        if (!okay) { chunk.push(0xfffd); if (state) state.bad = true; i = j; }
        else { if (cp >= 0x10000) { cp -= 0x10000; chunk.push(0xd800 | (cp >> 10), 0xdc00 | (cp & 0x3ff)); } else chunk.push(cp); i = j; }
      }
    }
    if (chunk.length > 8000) { out += String.fromCharCode.apply(null, chunk); chunk = []; }
  }
  return out + String.fromCharCode.apply(null, chunk);
}
internal.utf8Encode = utf8Encode; internal.utf8Decode = utf8Decode;
function TextEncoder() { if (!(this instanceof TextEncoder)) throw new TypeError("Class constructor TextEncoder cannot be invoked without 'new'"); }
Object.defineProperty(TextEncoder.prototype, 'encoding', { get: function () { return 'utf-8'; }, enumerable: true, configurable: true });
TextEncoder.prototype.encode = function encode(input) { return new Uint8Array(utf8Encode(input === undefined ? '' : String(input))); };
TextEncoder.prototype.encodeInto = function encodeInto(src, dest) {
  if (typeof src !== 'string') throw internal.invalidType('src', 'of type string', src);
  if (!(dest instanceof Uint8Array)) throw internal.invalidType('dest', 'an instance of Uint8Array', dest);
  var read = 0, written = 0;
  for (var i = 0; i < src.length; ) {
    var pair = src.charCodeAt(i) >= 0xd800 && src.charCodeAt(i) <= 0xdbff && i + 1 < src.length && src.charCodeAt(i + 1) >= 0xdc00 && src.charCodeAt(i + 1) <= 0xdfff, bytes = utf8Encode(src.slice(i, i + (pair ? 2 : 1)));
    if (written + bytes.length > dest.length) break;
    dest.set(bytes, written); written += bytes.length; i += pair ? 2 : 1; read = i;
  }
  return { read: read, written: written };
};
var labels = { 'utf-8': 'utf-8', 'utf8': 'utf-8', 'unicode-1-1-utf-8': 'utf-8', 'utf-16le': 'utf-16le', 'utf-16': 'utf-16le', 'ucs-2': 'utf-16le', 'latin1': 'windows-1252', 'iso-8859-1': 'windows-1252', 'ascii': 'windows-1252', 'us-ascii': 'windows-1252', 'windows-1252': 'windows-1252' };
function TextDecoder(label, options) {
  if (!(this instanceof TextDecoder)) throw new TypeError("Class constructor TextDecoder cannot be invoked without 'new'");
  var name = labels[String(label === undefined ? 'utf-8' : label).trim().toLowerCase()];
  if (!name) throw internal.coded(RangeError, 'ERR_ENCODING_NOT_SUPPORTED', 'The "' + label + '" encoding is not supported');
  this._encoding = name; this._fatal = !!(options && options.fatal); this._ignoreBOM = !!(options && options.ignoreBOM); this._pending = null; this._started = false;
}
['encoding', 'fatal', 'ignoreBOM'].forEach(function (k) { Object.defineProperty(TextDecoder.prototype, k, { get: function () { return this['_' + k]; }, enumerable: true, configurable: true }); });
TextDecoder.prototype.decode = function decode(input, options) {
  var bytes;
  if (input === undefined) bytes = new Uint8Array(0);
  else if (input instanceof ArrayBuffer || tag(input) === 'SharedArrayBuffer') bytes = new Uint8Array(input);
  else if (ArrayBuffer.isView(input)) bytes = new Uint8Array(input.buffer, input.byteOffset, input.byteLength);
  else throw internal.invalidType('input', 'an instance of ArrayBuffer or ArrayBufferView', input);
  var stream = !!(options && options.stream), out;
  if (this._pending) { var joined = new Uint8Array(this._pending.length + bytes.length); joined.set(this._pending); joined.set(bytes, this._pending.length); bytes = joined; this._pending = null; }
  if (this._encoding === 'utf-8') {
    var state = { stream: stream, rest: 0, bad: false };
    out = utf8Decode(bytes, 0, bytes.length, state);
    if (state.bad && this._fatal) throw internal.coded(TypeError, 'ERR_ENCODING_INVALID_ENCODED_DATA', 'The encoded data was not valid for encoding utf-8');
    if (state.rest) this._pending = bytes.slice(bytes.length - state.rest);
  } else if (this._encoding === 'utf-16le') {
    var n = bytes.length & ~1, units = [];
    out = '';
    for (var i = 0; i < n; i += 2) { units.push(bytes[i] | (bytes[i + 1] << 8)); if (units.length > 8000) { out += String.fromCharCode.apply(null, units); units = []; } }
    out += String.fromCharCode.apply(null, units);
    if (bytes.length & 1) { if (stream) this._pending = bytes.slice(n); else if (this._fatal) throw internal.coded(TypeError, 'ERR_ENCODING_INVALID_ENCODED_DATA', 'The encoded data was not valid for encoding utf-16le'); else out += '\ufffd'; }
  } else {
    var cp1252 = '\u20ac\u0081\u201a\u0192\u201e\u2026\u2020\u2021\u02c6\u2030\u0160\u2039\u0152\u008d\u017d\u008f\u0090\u2018\u2019\u201c\u201d\u2022\u2013\u2014\u02dc\u2122\u0161\u203a\u0153\u009d\u017e\u0178';
    out = '';
    for (var k = 0; k < bytes.length; k++) out += bytes[k] >= 0x80 && bytes[k] < 0xa0 ? cp1252[bytes[k] - 0x80] : String.fromCharCode(bytes[k]);
  }
  if (!this._started && !this._ignoreBOM && out.charCodeAt(0) === 0xfeff) out = out.slice(1);
  this._started = stream && (this._started || out.length > 0 || bytes.length > 0);
  return out;
};

module.exports = {
  promisify: promisify, callbackify: callbackify, format: format, formatWithOptions: function formatWithOptions_(options) { return formatWithOptions(options, Array.prototype.slice.call(arguments, 1)); }, inspect: inspect,
  deprecate: deprecate, inherits: inherits, types: types, isDeepStrictEqual: function isDeepStrictEqual(a, b) { return deepEqual(a, b, true); }, debuglog: debuglog,
  isArray: Array.isArray, isBoolean: function (v) { return typeof v === 'boolean'; }, isNull: function (v) { return v === null; }, isNullOrUndefined: function (v) { return v == null; },
  isNumber: function (v) { return typeof v === 'number'; }, isString: function (v) { return typeof v === 'string'; }, isSymbol: function (v) { return typeof v === 'symbol'; }, isUndefined: function (v) { return v === undefined; },
  isRegExp: types.isRegExp, isObject: function (v) { return v !== null && typeof v === 'object'; }, isDate: types.isDate, isError: types.isError, isFunction: function (v) { return typeof v === 'function'; },
  isPrimitive: function (v) { return v === null || (typeof v !== 'object' && typeof v !== 'function'); }, isBuffer: function (v) { return v instanceof Uint8Array && v._isBuffer === true; },
  TextEncoder: TextEncoder, TextDecoder: TextDecoder
};
