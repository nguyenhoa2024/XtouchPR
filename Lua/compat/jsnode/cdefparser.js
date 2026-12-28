// CDefParser: C declarations to the tree the original's parser gives (asked 2026-12-26/27: docs/ORIGINAL-20261225.md, "jscore"). XtouchPR's own code, a hand-written recursive descent.
//   parse(text[, { startRule: 'Start' | 'TypeExpression' }]) -> [declaration, ...] or a type; a failure is a CDefParser.SyntaxError with message, expected, found and location.
// parse() takes only what the original's takes. With { wide: true } (ffi.cdef, internal) it also reads comments, # lines, pointers to functions, several declarators, bit fields (marked), [] and arrays of arrays.
var basic = ['BOOL', 'Class', 'IMP', 'SEL', '_Bool', 'bool', 'char', 'double', 'float', 'id', 'int', 'int16_t', 'int32_t', 'int64_t', 'int8_t', 'intptr_t', 'long', 'ptrdiff_t', 'short', 'signed', 'size_t', 'ssize_t', 'uint16_t', 'uint32_t',
  'uint64_t', 'uint8_t', 'uintptr_t', 'unsigned', 'void'], qualifiers = ['const', 'volatile', 'restrict'], isBasic = Object.create(null), combining = { signed: 1, unsigned: 1, char: 1, short: 1, int: 1, long: 1, double: 1 };
basic.forEach(function (w) { isBasic[w] = true; });
function peg$SyntaxError(message, expected, found, location) {
  var e = Object.setPrototypeOf(new Error(message), peg$SyntaxError.prototype);
  e.expected = expected; e.found = found; e.location = location; e.name = 'SyntaxError';
  return e;
}
Object.setPrototypeOf(peg$SyntaxError.prototype, Error.prototype);
peg$SyntaxError.prototype.format = function format(sources) {
  var text = 'Error: ' + this.message, at = this.location;
  if (!at) return text;
  var source = null, list = sources || [];
  for (var i = 0; i < list.length; i++) if (list[i].source === at.source) { source = list[i].text.split(/\r\n|\n|\r/g); break; }
  var where = at.source + ':' + at.start.line + ':' + at.start.column;
  if (!source) return text + '\n at ' + where;
  var pad = ''.padEnd(String(at.start.line).length, ' '), line = source[at.start.line - 1], end = at.start.line === at.end.line ? at.end.column : line.length + 1;
  return text + '\n --> ' + where + '\n' + pad + ' |\n' + at.start.line + ' | ' + line + '\n' + pad + ' | ' + ''.padEnd(at.start.column - 1, ' ') + ''.padEnd(end - at.start.column || 1, '^');
};
function peg$parse(input, options) {
  input.charAt(0);      // no text at all: a TypeError
  options = options || {};
  var rule = options.startRule === undefined ? 'Start' : options.startRule, wide = !!options.wide, at = 0, far = 0, wanted = [];
  if (rule !== 'Start' && rule !== 'TypeExpression') throw new Error('Can\'t start parsing from rule "' + rule + '".');
  input = String(input);
  function want(what) { if (at > far) { far = at; wanted = []; } if (at === far) wanted.push(what); }
  var stop = {};
  function fail() { throw stop; }
  function space() {
    for (;;) {
      while (at < input.length && /\s/.test(input[at])) at++;
      if (!wide) break;
      if (input.startsWith('//', at)) { while (at < input.length && input[at] !== '\n') at++; } else if (input.startsWith('/*', at)) { var e = input.indexOf('*/', at + 2); at = e < 0 ? input.length : e + 2; } else break;
    }
    want({ type: 'other', description: 'whitespace' });
  }
  function sign(s) { space(); if (input.startsWith(s, at)) { at += s.length; return true; } want({ type: 'literal', text: s, ignoreCase: false }); return false; }
  function need(s) { if (!sign(s)) fail(); }
  function peekWord() { space(); var m = /^[A-Za-z_][A-Za-z0-9_]*/.exec(input.slice(at, at + 256)); return m ? m[0] : ''; }
  function word(w) { if (peekWord() === w) { at += w.length; return true; } want({ type: 'literal', text: w, ignoreCase: false }); return false; }
  function name(optional) {
    var w = peekWord();
    if (w && qualifiers.indexOf(w) < 0) { at += w.length; want({ type: 'class', parts: [['a', 'z'], ['A', 'Z'], ['0', '9'], '_'], inverted: false, ignoreCase: false }); return w; }
    want({ type: 'class', parts: [['a', 'z'], ['A', 'Z'], '_'], inverted: false, ignoreCase: false });
    if (!optional) fail();
    return null;
  }
  function number() {
    space();
    var m = /^-?(0[xX][0-9a-fA-F]+|\d+)/.exec(input.slice(at, at + 64));
    if (!m) { want({ type: 'class', parts: [['0', '9']], inverted: false, ignoreCase: false }); fail(); }
    at += m[0].length;
    if (wide) { var suffix = /^[uUlL]+/.exec(input.slice(at, at + 4)); if (suffix) at += suffix[0].length; }
    return m[0][0] === '-' ? -Number(m[0].slice(1)) : Number(m[0]);
  }
  function value(names) {                                                // of an enum member or an array: wide also takes a name seen before, (n), 1 << 3, a + b
    if (!wide) return number();
    function one() { space(); if (sign('(')) { var v = value(names); need(')'); return v; } var c = /^'(\\?.)'/.exec(input.slice(at, at + 4)); if (c) { at += c[0].length; return c[1].charCodeAt(c[1].length - 1); } var w = peekWord(); if (w && names && w in names) { at += w.length; return names[w]; } return number(); }
    for (var v = one(); ;) { if (sign('<<')) v = v << one(); else if (sign('|')) v |= one(); else if (sign('+')) v += one(); else if (sign('-')) v -= one(); else if (sign('*')) v *= one(); else return v; }
  }
  function body() {                                                      // { fields }
    var fields = [];
    need('{');
    while (!sign('}')) {
      var t = typeHead();
      if (wide && sign(';')) { fields.push({ name: null, type: t }); continue; }      // a struct without a name inside another
      do { var d = declarator(t, false); if (sign('[')) d.type = arrays(d.type); if (wide && sign(':')) d.bits = number(); fields.push({ name: d.name, type: d.type }); if (d.bits !== undefined) fields[fields.length - 1].bits = d.bits; } while (sign(','));
      need(';');
    }
    return fields;
  }
  function members() {                                                   // { A, B = 2 }
    var list = [], names = Object.create(null), next = 0;
    need('{');
    while (!(list.length && sign('}'))) {
      if (wide && sign('}')) break;
      var m = { name: name() };
      if (sign('=')) m.value = value(names);
      next = m.value !== undefined ? m.value : next; names[m.name] = next++; list.push(m);
      if (!sign(',')) { need('}'); break; }
    }
    return list;
  }
  function typeHead() {                                            // qualifiers and the type itself, without stars
    var constant = false, w;
    function quals() { for (;;) { if (word('const')) constant = true; else if (!word('volatile') && !word('restrict')) return; } }
    quals();
    var t, kind = word('struct') ? 'struct' : word('union') ? 'union' : null;
    if (kind) {
      var tag = name(true); space();
      t = input[at] === '{' ? { kind: kind, name: tag, fields: body() } : tag !== null ? { base: { kind: kind, name: tag } } : (want({ type: 'literal', text: '{', ignoreCase: false }), fail());
    } else if (wide && word('enum')) { var en = name(true); space(); t = input[at] === '{' ? { kind: 'enum', name: en, values: members() } : { base: 'int' }; } else {
      var words = [];
      while ((w = peekWord()) && isBasic[w] && (!words.length || (combining[w] && combining[words[words.length - 1]]))) { words.push(w); at += w.length; }
      if (!words.length) { basic.forEach(function (b) { want({ type: 'literal', text: b, ignoreCase: false }); }); words.push(name()); }
      t = { base: simple(words) };
    }
    if (wide) quals();                                                   // int const x
    return constant ? Object.assign(t, { const: true }) : t;
  }
  function simple(words) {
    var un = words.indexOf('unsigned') >= 0, longs = words.filter(function (x) { return x === 'long'; }).length, rest = words.filter(function (x) { return x !== 'signed' && x !== 'unsigned' && x !== 'long'; });
    if (longs || rest.indexOf('short') >= 0) rest = rest.filter(function (x) { return x !== 'int'; });
    while (longs-- > 0) rest.unshift('long');
    if (!rest.length && !un) rest.push('int');
    return (un ? ['unsigned'] : []).concat(rest).join(' ');
  }
  function stars(t) {
    var n = 0;
    while (sign('*')) { n++; while (word('const') || word('volatile') || word('restrict') || (wide && (word('_Nullable') || word('_Nonnull')))); }
    if (!n) return t;
    var out = t.kind ? { base: t, pointers: n } : { base: t.base, pointers: n };
    if (t.const) out.const = true;
    return out;
  }
  function copyOf(t) { return Object.assign({}, t); }
  function arrays(t) {                                                   // after the first "["
    t = copyOf(t);
    var sizes = [];
    do { if (wide && sign(']')) { sizes.push(0); continue; } sizes.push(value(null)); need(']'); } while (sign('[') && (wide || fail()));
    t.array = sizes.length === 1 ? sizes[0] : sizes;
    return t;
  }
  // stars, then the name; wide: or (*name)(arguments)
  function declarator(head, mayBeNameless) {
    var t = stars(copyOf(head));
    if (wide && sign('(')) {
      var n = 0; while (sign('*') || sign('^')) n++;
      if (!n) fail();
      var fn = name(true), dims = sign('[') ? arrays({}).array : undefined;
      need(')'); need('(');
      var f = { kind: 'funcptr', returns: t, args: parameters().map(function (p) { return p.type; }), pointers: 0 };
      if (dims !== undefined) f.array = dims;
      return { name: fn, type: f };
    }
    return { name: name(mayBeNameless), type: t };
  }
  function parameters() {                                                // after "("
    var list = [];
    if (sign(')')) return list;
    do {
      if (sign('...')) { list.push({ type: { base: 'varargs' }, name: null }); break; }
      var d = declarator(typeHead(), true);
      if (wide && sign('[')) { arrays({}); d.type = d.type.kind === 'funcptr' ? d.type : Object.assign(d.type.kind ? { base: d.type } : d.type, { pointers: (d.type.pointers || 0) + 1 }); }
      list.push({ type: d.type, name: d.name });
    } while (sign(','));
    need(')');
    return list;
  }
  function declaration(out) {
    var d, t;
    if (word('typedef')) {
      t = !wide && word('enum') ? { kind: 'enum', name: name(true), values: members() } : typeHead();
      do { d = declarator(t, false); if (sign('[')) d.type = arrays(d.type); out.push({ kind: 'typedef', name: d.name, type: d.type }); } while (wide && sign(','));
      need(';'); return;
    }
    if (!wide && word('enum')) { out.push({ kind: 'enum', name: name(true), values: members() }); need(';'); return; }
    var external = word('extern');
    if (wide) { if (!external) word('static'); word('inline'); space(); if (external && input.startsWith('"C"', at)) at += 3; }
    t = typeHead();
    if (wide && sign(';')) { if (t.kind) out.push(t); return; }
    if (t.kind && !wide) { need(';'); out.push(t); return; }
    if (t.kind) out.push(t);
    do {
      d = declarator(t.kind && t.kind !== 'funcptr' && t.name ? { base: { kind: t.kind, name: t.name } } : t, false);
      if (d.type.kind !== 'funcptr' && sign('(')) out.push({ kind: 'function', name: d.name, returns: d.type, args: parameters() });
      else { if (sign('[')) d.type = arrays(d.type); out.push({ kind: 'variable', name: d.name, type: d.type, extern: external }); }
    } while (wide && sign(','));
    need(';');
  }
  function run() {
    var out = [];
    if (rule === 'TypeExpression') {
      var t = stars(typeHead());
      if (sign('(')) { need('*'); need(')'); need('('); t = { kind: 'funcptr', returns: t, args: parameters().map(function (p) { return p.type; }), pointers: 0 }; } else if (wide && sign('[')) t = arrays(t);
      space(); if (at < input.length) fail();
      return t;
    }
    for (;;) {
      space();
      if (at >= input.length) return out;
      if (sign(';')) continue;
      if (!wide) { want({ type: 'end' }); declaration(out); continue; }
      if (input[at] === '#') { while (at < input.length && input[at] !== '\n') at += input[at] === '\\' ? 2 : 1; continue; }
      var from = at, had = out.length;
      try { declaration(out); } catch (e) {                              // what cannot be read is left out, as the original leaves it out without a word: on to the next ";" outside of { }
        if (e !== stop) throw e;
        out.length = had; at = from;
        for (var depth = 0; at < input.length; at++) { var c = input[at]; if (c === '{') depth++; else if (c === '}') depth--; else if (c === ';' && depth <= 0) { at++; break; } }
      }
    }
  }
  try { return run(); } catch (e) { if (e !== stop) throw e; }
  function place(offset) { var before = input.slice(0, offset).split('\n'); return { offset: offset, line: before.length, column: before[before.length - 1].length + 1 }; }
  function describe(w) {
    if (w.type === 'literal') return JSON.stringify(w.text);
    if (w.type === 'class') return '[' + w.parts.map(function (p) { return Array.isArray(p) ? p.join('-') : p; }).join('') + ']';
    return w.type === 'end' ? 'end of input' : w.description;
  }
  var found = far < input.length ? input[far] : null, names = Array.from(new Set(wanted.map(describe))).sort(), said = names.length > 2 ? names.slice(0, -1).join(', ') + ', or ' + names[names.length - 1] : names.join(' or ');
  throw peg$SyntaxError('Expected ' + said + ' but ' + (found === null ? 'end of input' : JSON.stringify(found)) + ' found.', wanted, found, { source: options.grammarSource, start: place(far), end: place(found === null ? far : far + 1) });
}
module.exports = { StartRules: ['Start', 'TypeExpression'], SyntaxError: peg$SyntaxError, parse: peg$parse };
