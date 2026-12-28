// require('dns'): lookup through the system's resolver (on a thread of ffi_jsnet.c), resolve* by asking the name servers ourselves over UDP (TCP when the answer is cut). Node 20's results and errors (XtouchPR's own code).
var sock = internal.require('jsnet_sock'), N = sock.N, invalidType = internal.invalidType, coded = internal.coded, nextTick = internal.process.nextTick, timers = internal.timers;
var Buffer = internal.require('buffer').Buffer;
var order = 'ipv4first', servers = null;
function fn(cb, name) { if (typeof cb !== 'function') throw invalidType(name || 'callback', 'of type function', cb); }
function dnsError(code, syscall, hostname) {
  var e = new Error(syscall + ' ' + code + (hostname ? ' ' + hostname : ''));
  e.errno = code === 'ENOTFOUND' && syscall === 'getaddrinfo' ? -3008 : code === 'EAI_AGAIN' ? -3001 : undefined; e.code = code; e.syscall = syscall;
  if (hostname) e.hostname = hostname;
  return e;
}
function lookup(hostname, options, callback) {
  var family = 0, all = false, hints = 0, verbatim = order;                            // without a wish of the caller 127.0.0.1 comes before ::1, as in the original
  if (hostname && typeof hostname !== 'string') throw invalidType('hostname', 'of type string', hostname);
  if (typeof options === 'function') { callback = options; options = undefined; }
  else if (typeof options === 'number') { fn(callback); if (options !== 0 && options !== 4 && options !== 6) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'family' must be one of: 0, 4, 6. Received " + options); family = options; }
  else if (options !== undefined && (options === null || typeof options !== 'object')) { fn(arguments.length === 2 ? options : callback); throw invalidType('options', 'one of type integer or object', options); }
  else {
    fn(callback);
    if (options) {
      if (options.family != null) {
        family = options.family === 'IPv4' ? 4 : options.family === 'IPv6' ? 6 : options.family;
        if (family !== 0 && family !== 4 && family !== 6) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.family' must be one of: 0, 4, 6. Received " + internal.require('util').inspect(options.family));
      }
      if (options.hints != null) { if (typeof options.hints !== 'number') throw invalidType('options.hints', 'of type number', options.hints); hints = options.hints >>> 0; }
      if (options.all != null) { if (typeof options.all !== 'boolean') throw invalidType('options.all', 'of type boolean', options.all); all = options.all; }
      if (options.verbatim != null) { if (typeof options.verbatim !== 'boolean') throw invalidType('options.verbatim', 'of type boolean', options.verbatim); verbatim = options.verbatim; }
      if (options.order != null) { if (['verbatim', 'ipv4first', 'ipv6first'].indexOf(options.order) < 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The property 'options.order' must be one of: 'verbatim', 'ipv4first', 'ipv6first'. Received " + internal.require('util').inspect(options.order)); verbatim = options.order; }
    }
  }
  if (!hostname) { if (all) nextTick(callback, undefined, []); else nextTick(callback, undefined, null, family === 6 ? 6 : 4); return {}; }
  var ip = sock.isIP(hostname);
  if (ip) { if (all) nextTick(callback, undefined, [{ address: hostname, family: ip }]); else nextTick(callback, undefined, hostname, ip); return {}; }
  sock.resolve(hostname, family, 0, 0, function (code, list) {
    if (code) { callback(dnsError(code, 'getaddrinfo', hostname)); return; }
    var out = [], seen = {};
    for (var i = 0; i < list.length; i += 2) { var k = list[i] + '/' + list[i + 1]; if (!seen[k]) { seen[k] = true; out.push({ address: list[i], family: +list[i + 1] }); } }
    if (verbatim === false || verbatim === 'ipv4first') out = out.filter(function (a) { return a.family === 4; }).concat(out.filter(function (a) { return a.family === 6; }));
    else if (verbatim === 'ipv6first') out = out.filter(function (a) { return a.family === 6; }).concat(out.filter(function (a) { return a.family === 4; }));
    if (!out.length) { callback(dnsError('ENOTFOUND', 'getaddrinfo', hostname)); return; }
    if (all) callback(undefined, out); else callback(undefined, out[0].address, out[0].family);
  });
  return {};
}
function port(p) { if (typeof p === 'string' && p.trim() !== '' && +p === (+p >>> 0) && +p <= 65535) return +p; if (typeof p === 'number' && p === (p >>> 0) && p <= 65535) return p; return -1; }
function lookupService(address, p, callback) {
  if (arguments.length !== 3) throw coded(TypeError, 'ERR_MISSING_ARGS', 'The "address", "port", and "callback" arguments must be specified');
  if (sock.isIP(address) === 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'address' is invalid. Received " + internal.require('util').inspect(address));
  if (port(p) < 0) throw coded(RangeError, 'ERR_SOCKET_BAD_PORT', 'Port should be >= 0 and < 65536. Received ' + internal.describe(p).replace(/^ Received /, '') + '.');
  fn(callback);
  sock.resolve(address, 0, 1, port(p), function (code, list) { if (code) callback(dnsError(code, 'getnameinfo', address)); else callback(undefined, list[0], list[1]); });
  return {};
}

// ---- the messages of the protocol
var TYPES = { A: 1, NS: 2, CNAME: 5, SOA: 6, PTR: 12, MX: 15, TXT: 16, AAAA: 28, SRV: 33, NAPTR: 35, CAA: 257, ANY: 255 };
var RCODES = { 1: 'EFORMERR', 2: 'ESERVFAIL', 3: 'ENOTFOUND', 4: 'ENOTIMP', 5: 'EREFUSED' };
function question(id, name, type) {
  var labels = name.replace(/\.$/, '').split('.'), parts = [], len = 12, i;
  for (i = 0; i < labels.length; i++) { if (labels[i] === '' && labels.length === 1) break; var b = Buffer.from(labels[i], 'latin1'); if (b.length === 0 || b.length > 63) return null; parts.push(b); len += b.length + 1; }
  var out = Buffer.alloc(len + 5), at = 12;
  out.writeUInt16BE(id, 0); out.writeUInt16BE(0x0100, 2); out.writeUInt16BE(1, 4);
  for (i = 0; i < parts.length; i++) { out[at++] = parts[i].length; parts[i].copy(out, at); at += parts[i].length; }
  out[at++] = 0; out.writeUInt16BE(type, at); out.writeUInt16BE(1, at + 2);
  return out;
}
function readName(b, at) {
  var labels = [], end = -1, hops = 0;
  for (;;) {
    if (at >= b.length) throw new Error('bad name');
    var n = b[at];
    if (n === 0) { at++; break; }
    if ((n & 0xc0) === 0xc0) { if (end < 0) end = at + 2; at = ((n & 0x3f) << 8) | b[at + 1]; if (++hops > 64) throw new Error('bad name'); continue; }
    labels.push(b.toString('latin1', at + 1, at + 1 + n)); at += n + 1;
  }
  return [labels.join('.'), end < 0 ? at : end];
}
function v6text(b, at) {
  var words = [], i;
  for (i = 0; i < 8; i++) words.push(b.readUInt16BE(at + 2 * i));
  var best = -1, bestLen = 0, cur = -1;
  for (i = 0; i <= 8; i++) {
    if (i < 8 && words[i] === 0) { if (cur < 0) cur = i; }
    else { if (cur >= 0 && i - cur > bestLen && i - cur > 1) { best = cur; bestLen = i - cur; } cur = -1; }
  }
  var text = words.map(function (w) { return w.toString(16); });
  if (best >= 0) { text.splice(best, bestLen, ''); if (best === 0) text.unshift(''); if (best + bestLen === 8) text.push(''); }
  return text.join(':');
}
function parse(b) {
  var qd = b.readUInt16BE(4), an = b.readUInt16BE(6), at = 12, out = [], i, r;
  for (i = 0; i < qd; i++) { r = readName(b, at); at = r[1] + 4; }
  for (i = 0; i < an; i++) {
    r = readName(b, at); at = r[1];
    var type = b.readUInt16BE(at), ttl = b.readUInt32BE(at + 4), len = b.readUInt16BE(at + 8), d = at + 10, rec = { name: r[0], rtype: type, ttl: ttl };
    at = d + len;
    if (at > b.length) throw new Error('bad record');
    switch (type) {
      case 1: rec.type = 'A'; rec.address = b[d] + '.' + b[d + 1] + '.' + b[d + 2] + '.' + b[d + 3]; break;
      case 28: rec.type = 'AAAA'; rec.address = v6text(b, d); break;
      case 2: rec.type = 'NS'; rec.value = readName(b, d)[0]; break;
      case 5: rec.type = 'CNAME'; rec.value = readName(b, d)[0]; break;
      case 12: rec.type = 'PTR'; rec.value = readName(b, d)[0]; break;
      case 15: rec.type = 'MX'; rec.priority = b.readUInt16BE(d); rec.exchange = readName(b, d + 2)[0]; break;
      case 16: { rec.type = 'TXT'; rec.entries = []; for (var p = d; p < at; p += b[p] + 1) rec.entries.push(b.toString('utf8', p + 1, p + 1 + b[p])); break; }
      case 33: rec.type = 'SRV'; rec.priority = b.readUInt16BE(d); rec.weight = b.readUInt16BE(d + 2); rec.port = b.readUInt16BE(d + 4); rec.name2 = readName(b, d + 6)[0]; break;
      case 6: { rec.type = 'SOA'; var m = readName(b, d), h = readName(b, m[1]), q = h[1]; rec.nsname = m[0]; rec.hostmaster = h[0]; rec.serial = b.readUInt32BE(q); rec.refresh = b.readUInt32BE(q + 4); rec.retry = b.readUInt32BE(q + 8);
        rec.expire = b.readUInt32BE(q + 12); rec.minttl = b.readUInt32BE(q + 16); break; }
      case 35: { rec.type = 'NAPTR'; rec.order = b.readUInt16BE(d); rec.preference = b.readUInt16BE(d + 2); var s = d + 4, texts = []; for (var k = 0; k < 3; k++) { texts.push(b.toString('latin1', s + 1, s + 1 + b[s])); s += b[s] + 1; }
        rec.flags = texts[0]; rec.service = texts[1]; rec.regexp = texts[2]; rec.replacement = readName(b, s)[0]; break; }
      case 257: { rec.type = 'CAA'; rec.critical = b[d]; var tl = b[d + 1]; rec.tag = b.toString('latin1', d + 2, d + 2 + tl); rec.value = b.toString('latin1', d + 2 + tl, at); break; }
      default: continue;
    }
    out.push(rec);
  }
  return out;
}
function systemServers() {
  var list = N.servers().filter(function (s) { return sock.isIP(s.replace(/%.*$/, '')); });
  return list.length ? list : ['127.0.0.1'];
}
function splitServer(s) {
  var m = /^\[(.*)\](?::(\d+))?$/.exec(s);
  if (m) return [m[1], m[2] ? +m[2] : 53];
  m = /^(\d+\.\d+\.\d+\.\d+):(\d+)$/.exec(s);
  if (m) return [m[1], +m[2]];
  return [s, 53];
}
// One question to the servers in turn: cb(code or null, records, wasCut).
function ask(resolver, name, type, cb) {
  var list = (resolver._servers || servers || systemServers()).map(splitServer), tries = resolver._tries, timeout = resolver._timeout, id = Math.floor(Math.random() * 65536), q = question(id, name, type);
  if (!q) { nextTick(cb, 'EBADNAME'); return; }
  var attempt = 0, handle = null, timer = null, finished = false, lastCode = 'ETIMEOUT';
  function finish(code, records) { if (finished) return; finished = true; cleanup(); var at = resolver._pending.indexOf(cancel); if (at >= 0) resolver._pending.splice(at, 1); cb(code, records); }
  function cleanup() { if (handle) { handle.close(); handle = null; } if (timer) { timers.clearTimeout(timer); timer = null; } }
  function cancel() { finish('ECANCELLED'); }
  resolver._pending.push(cancel);
  function answer(b) {
    if (b.length < 12 || b.readUInt16BE(0) !== id) return false;
    var flags = b.readUInt16BE(2), rcode = flags & 15;
    if (flags & 0x0200) { tcp(); return true; }
    if (rcode) { if (rcode === 3 || attempt >= list.length * tries) finish(RCODES[rcode] || 'EBADRESP'); else { lastCode = RCODES[rcode] || 'EBADRESP'; next(); } return true; }
    var records;
    try { records = parse(b); } catch (e) { finish('EBADRESP'); return true; }
    finish(null, records);
    return true;
  }
  function next() {
    cleanup();
    if (finished) return;
    if (attempt >= list.length * tries) { finish(lastCode); return; }
    var server = list[attempt % list.length], round = Math.floor(attempt / list.length);
    attempt++;
    var fd = N.socket(sock.isIP(server[0].replace(/%.*$/, '')) === 6 ? 6 : 4, 2);
    if (fd < 0) { lastCode = 'ECONNREFUSED'; nextTick(next); return; }
    handle = new sock.Handle(fd);
    handle.onread = function () {
      var r = N.recvfrom(fd, sock.scratch);
      if (typeof r === 'number') { if (r === -N.EAGAIN || r === -N.EWOULDBLOCK) return; lastCode = 'ECONNREFUSED'; next(); return; }
      answer(Buffer.from(sock.scratch.subarray(0, r[0])));
    };
    var sent = N.sendto(fd, q, 0, q.length, server[0], server[1]);
    if (sent < 0) { lastCode = 'ECONNREFUSED'; nextTick(next); return; }
    handle.want(true, false);
    timer = timers.setTimeout(function () { timer = null; lastCode = 'ETIMEOUT'; next(); }, (timeout < 0 ? 5000 : timeout) << Math.min(round, 4));
  }
  function tcp() {          // the answer did not fit: the same question over a stream, two bytes of length first
    cleanup();
    var server = list[(attempt - 1) % list.length], fd = N.socket(sock.isIP(server[0].replace(/%.*$/, '')) === 6 ? 6 : 4, 1);
    if (fd < 0) { finish('ECONNREFUSED'); return; }
    handle = new sock.Handle(fd);
    var r = N.connect(fd, server[0], server[1]), got = Buffer.alloc(0), framed = Buffer.concat([Buffer.from([q.length >> 8, q.length & 255]), q]), sent = 0;
    if (r < 0 && r !== -N.EINPROGRESS) { finish('ECONNREFUSED'); return; }
    handle.onwrite = function () {
      var e = N.error(fd);
      if (e) { finish('ECONNREFUSED'); return; }
      var n = N.write(fd, framed, sent, framed.length - sent);
      if (n < 0) { if (n !== -N.EAGAIN) finish('ECONNREFUSED'); return; }
      sent += n;
      if (sent === framed.length) handle.want(true, false);
    };
    handle.onread = function () {
      var n = N.read(fd, sock.scratch, 0, sock.scratch.length);
      if (n === -N.EAGAIN) return;
      if (n <= 0) { finish('ECONNREFUSED'); return; }
      got = Buffer.concat([got, Buffer.from(sock.scratch.subarray(0, n))]);
      if (got.length >= 2 && got.length >= 2 + got.readUInt16BE(0)) {
        var b = got.subarray(2, 2 + got.readUInt16BE(0)), records;
        if ((b.readUInt16BE(2) & 15) !== 0) { finish(RCODES[b.readUInt16BE(2) & 15] || 'EBADRESP'); return; }
        try { records = parse(b); } catch (e2) { finish('EBADRESP'); return; }
        finish(null, records);
      }
    };
    handle.want(false, true);
    timer = timers.setTimeout(function () { timer = null; finish('ETIMEOUT'); }, timeout < 0 ? 5000 : timeout);
  }
  next();
}
var shapes = {
  A: function (recs, o) { var a = recs.filter(function (r) { return r.type === 'A'; }); return o && o.ttl ? a.map(function (r) { return { address: r.address, ttl: r.ttl }; }) : a.map(function (r) { return r.address; }); },
  AAAA: function (recs, o) { var a = recs.filter(function (r) { return r.type === 'AAAA'; }); return o && o.ttl ? a.map(function (r) { return { address: r.address, ttl: r.ttl }; }) : a.map(function (r) { return r.address; }); },
  MX: function (recs) { return recs.filter(function (r) { return r.type === 'MX'; }).map(function (r) { return { exchange: r.exchange, priority: r.priority }; }); },
  TXT: function (recs) { return recs.filter(function (r) { return r.type === 'TXT'; }).map(function (r) { return r.entries; }); },
  SRV: function (recs) { return recs.filter(function (r) { return r.type === 'SRV'; }).map(function (r) { return { name: r.name2, port: r.port, priority: r.priority, weight: r.weight }; }); },
  NS: function (recs) { return recs.filter(function (r) { return r.type === 'NS'; }).map(function (r) { return r.value; }); },
  CNAME: function (recs) { return recs.filter(function (r) { return r.type === 'CNAME'; }).map(function (r) { return r.value; }); },
  PTR: function (recs) { return recs.filter(function (r) { return r.type === 'PTR'; }).map(function (r) { return r.value; }); },
  SOA: function (recs) { var r = recs.filter(function (x) { return x.type === 'SOA'; })[0]; return r && { nsname: r.nsname, hostmaster: r.hostmaster, serial: r.serial, refresh: r.refresh, retry: r.retry, expire: r.expire, minttl: r.minttl }; },
  NAPTR: function (recs) { return recs.filter(function (r) { return r.type === 'NAPTR'; }).map(function (r) { return { flags: r.flags, service: r.service, regexp: r.regexp, replacement: r.replacement, order: r.order, preference: r.preference }; }); },
  CAA: function (recs) { return recs.filter(function (r) { return r.type === 'CAA'; }).map(function (r) { var o = { critical: r.critical }; o[r.tag] = r.value; return o; }); },
  ANY: function (recs) {
    return recs.map(function (r) {
      switch (r.type) {
        case 'A': case 'AAAA': return { address: r.address, ttl: r.ttl, type: r.type };
        case 'MX': return { exchange: r.exchange, priority: r.priority, type: 'MX' };
        case 'TXT': return { entries: r.entries, type: 'TXT' };
        case 'SRV': return { name: r.name2, port: r.port, priority: r.priority, weight: r.weight, type: 'SRV' };
        case 'SOA': return Object.assign(shapes.SOA([r]), { type: 'SOA' });
        case 'NAPTR': return Object.assign(shapes.NAPTR([r])[0], { type: 'NAPTR' });
        case 'CAA': return Object.assign(shapes.CAA([r])[0], { type: 'CAA' });
        default: return { value: r.value, type: r.type };
      }
    });
  }
};
var syscalls = { A: 'queryA', AAAA: 'queryAaaa', MX: 'queryMx', TXT: 'queryTxt', SRV: 'querySrv', NS: 'queryNs', CNAME: 'queryCname', PTR: 'queryPtr', SOA: 'querySoa', NAPTR: 'queryNaptr', CAA: 'queryCaa', ANY: 'queryAny' };
function query(resolver, type, name, options, callback) {
  if (typeof options === 'function') { callback = options; options = undefined; }
  if (typeof name !== 'string') throw invalidType('hostname', 'of type string', name);
  fn(callback);
  ask(resolver, name, TYPES[type], function (code, records) {
    if (!code) { var out = shapes[type](records, options); if (out === undefined || (Array.isArray(out) && out.length === 0)) code = 'ENODATA'; else { callback(undefined, out); return; } }
    callback(dnsError(code, syscalls[type], name));
  });
  return {};
}
function reverseName(ip) {
  if (sock.isIPv4(ip)) return ip.split('.').reverse().join('.') + '.in-addr.arpa';
  var s = ip.replace(/%.*$/, ''), m = /^(.*:)(\d+)\.(\d+)\.(\d+)\.(\d+)$/.exec(s);
  if (m) s = m[1] + ((+m[2] << 8) | +m[3]).toString(16) + ':' + ((+m[4] << 8) | +m[5]).toString(16);
  var halves = s.split('::'), left = halves[0] ? halves[0].split(':') : [], right = halves.length > 1 && halves[1] ? halves[1].split(':') : [];
  var words = halves.length > 1 ? left.concat(new Array(8 - left.length - right.length).fill('0'), right) : left;
  return words.map(function (w) { return ('0000' + w).slice(-4); }).join('').split('').reverse().join('.') + '.ip6.arpa';
}
function reverse(resolver, ip, callback) {
  if (typeof ip !== 'string') throw invalidType('ip', 'of type string', ip);
  fn(callback);
  if (!sock.isIP(ip)) { var e = dnsError('EINVAL', 'getHostByAddr', ip); e.errno = 'EINVAL'; throw e; }
  ask(resolver, reverseName(ip), TYPES.PTR, function (code, records) {
    var out = code ? null : shapes.PTR(records);
    if (!code && !out.length) code = 'ENOTFOUND';
    if (code) callback(dnsError(code === 'ENODATA' ? 'ENOTFOUND' : code, 'getHostByAddr', ip)); else callback(undefined, out);
  });
  return {};
}
function checkServers(list) {
  if (!Array.isArray(list)) throw invalidType('servers', 'an instance of Array', list);
  return list.map(function (s, i) {
    if (typeof s !== 'string') throw invalidType('servers[' + i + ']', 'of type string', s);
    var parts = splitServer(s);
    if (!sock.isIP(parts[0].replace(/%.*$/, ''))) throw coded(TypeError, 'ERR_INVALID_IP_ADDRESS', 'Invalid IP address: ' + s);
    return s;
  });
}
function Resolver(options) {
  if (!(this instanceof Resolver)) throw new TypeError("Class constructor Resolver cannot be invoked without 'new'");
  var timeout = options && options.timeout !== undefined ? options.timeout : -1, tries = options && options.tries !== undefined ? options.tries : 4;
  if (typeof timeout !== 'number') throw invalidType('options.timeout', 'of type number', timeout);
  if (typeof tries !== 'number') throw invalidType('options.tries', 'of type number', tries);
  if (!Number.isInteger(tries) || tries < 1) throw internal.outOfRange('options.tries', '>= 1 && <= 2147483647', tries);
  this._timeout = timeout; this._tries = tries; this._servers = null; this._pending = [];
}
Resolver.prototype.getServers = function getServers() {
  return (this._servers || servers || systemServers()).map(function (s) { var p = splitServer(s); return p[1] === 53 ? p[0] : sock.isIPv6(p[0]) ? '[' + p[0] + ']:' + p[1] : p[0] + ':' + p[1]; });
};
Resolver.prototype.setServers = function setServers(list) { var checked = checkServers(list); if (this === defaultResolver) servers = checked; else this._servers = checked; };
Resolver.prototype.cancel = function cancel() { this._pending.slice().forEach(function (c) { c(); }); };
Resolver.prototype.setLocalAddress = function setLocalAddress(ipv4, ipv6) {
  if (typeof ipv4 !== 'string') throw invalidType('ipv4', 'of type string', ipv4);
  if (ipv6 !== undefined && typeof ipv6 !== 'string') throw invalidType('ipv6', 'of type string', ipv6);
};
Object.keys(TYPES).forEach(function (type) {
  var name = type === 'A' ? 'resolve4' : type === 'AAAA' ? 'resolve6' : 'resolve' + type[0] + type.slice(1).toLowerCase();
  var f = function (hostname, options, callback) { return query(this instanceof Resolver ? this : defaultResolver, type, hostname, options, callback); };
  Object.defineProperty(f, 'name', { value: syscalls[type] });
  Resolver.prototype[name] = f;
});
var byType = { A: 'resolve4', AAAA: 'resolve6', ANY: 'resolveAny', CAA: 'resolveCaa', CNAME: 'resolveCname', MX: 'resolveMx', NAPTR: 'resolveNaptr', NS: 'resolveNs', PTR: 'resolvePtr', SOA: 'resolveSoa', SRV: 'resolveSrv', TXT: 'resolveTxt' };
Resolver.prototype.resolve = function resolve(hostname, rrtype, callback) {
  if (typeof hostname !== 'string') throw invalidType('hostname', 'of type string', hostname);
  if (typeof rrtype === 'function') { callback = rrtype; rrtype = 'A'; }
  else if (typeof rrtype !== 'string') throw invalidType('rrtype', 'of type string', rrtype);
  if (!byType[rrtype]) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'rrtype' is invalid. Received " + internal.require('util').inspect(rrtype));
  return this[byType[rrtype]](hostname, callback);
};
Resolver.prototype.reverse = function (ip, callback) { return reverse(this instanceof Resolver ? this : defaultResolver, ip, callback); };
Object.defineProperty(Resolver.prototype.reverse, 'name', { value: 'getHostByAddr' });
var defaultResolver = new Resolver();
var methods = ['resolve', 'resolve4', 'resolve6', 'resolveAny', 'resolveCaa', 'resolveCname', 'resolveMx', 'resolveNaptr', 'resolveNs', 'resolvePtr', 'resolveSoa', 'resolveSrv', 'resolveTxt', 'reverse'];

// ---- promises
function promised(f, self) {
  return function () {
    var args = Array.prototype.slice.call(arguments), me = self || this;
    return new Promise(function (resolve, reject) { args.push(function (err, value) { if (err) reject(err); else resolve(value); }); f.apply(me, args); });
  };
}
function PromiseResolver(options) { if (!(this instanceof PromiseResolver)) throw new TypeError("Class constructor Resolver cannot be invoked without 'new'"); this._r = new Resolver(options); }
methods.forEach(function (name) {
  PromiseResolver.prototype[name] = function () {
    var r = this._r, args = Array.prototype.slice.call(arguments);
    return new Promise(function (resolve, reject) { args.push(function (err, value) { if (err) reject(err); else resolve(value); }); r[name].apply(r, args); });
  };
});
['getServers', 'setServers', 'cancel', 'setLocalAddress'].forEach(function (name) { PromiseResolver.prototype[name] = function () { return this._r[name].apply(this._r, arguments); }; });
Object.defineProperty(PromiseResolver, 'name', { value: 'Resolver' });
var promises = {
  lookup: function lookup_(hostname, options) {
    return new Promise(function (resolve, reject) {
      var all = options && typeof options === 'object' && options.all;
      lookup(hostname, options === undefined ? {} : options, function (err, address, family) { if (err) reject(err); else resolve(all ? address : { address: address, family: family }); });
    });
  },
  lookupService: function lookupService_(address, p) {
    if (arguments.length !== 2) throw coded(TypeError, 'ERR_MISSING_ARGS', 'The "address" and "port" arguments must be specified');
    return new Promise(function (resolve, reject) { lookupService(address, p, function (err, hostname, service) { if (err) reject(err); else resolve({ hostname: hostname, service: service }); }); });
  },
  Resolver: PromiseResolver
};
Object.defineProperty(promises.lookup, 'name', { value: 'lookup' }); Object.defineProperty(promises.lookupService, 'name', { value: 'lookupService' });
methods.forEach(function (name) { promises[name] = promised(defaultResolver[name], defaultResolver); });
promises.getServers = function () { return defaultResolver.getServers(); }; promises.setServers = function (list) { defaultResolver.setServers(list); };
promises.setDefaultResultOrder = setDefaultResultOrder; promises.getDefaultResultOrder = getDefaultResultOrder;
function setDefaultResultOrder(value) {
  if (['verbatim', 'ipv4first', 'ipv6first'].indexOf(value) < 0) throw coded(TypeError, 'ERR_INVALID_ARG_VALUE', "The argument 'dnsOrder' must be one of: 'verbatim', 'ipv4first', 'ipv6first'. Received " + internal.require('util').inspect(value));
  order = value;
}
function getDefaultResultOrder() { return order; }

var linux = internal.host.platform === 'linux';
var dns = { lookup: lookup, lookupService: lookupService, Resolver: Resolver, setDefaultResultOrder: setDefaultResultOrder, getDefaultResultOrder: getDefaultResultOrder,
  getServers: function getServers() { return defaultResolver.getServers(); }, setServers: function setServers(list) { defaultResolver.setServers(list); },
  isIP: sock.isIP, isIPv4: sock.isIPv4, isIPv6: sock.isIPv6, promises: promises,
  ADDRCONFIG: linux ? 32 : 1024, V4MAPPED: linux ? 8 : 2048, ALL: linux ? 16 : 256 };          // the system's AI_ values, as Node gives them
methods.forEach(function (name) { dns[name] = defaultResolver[name].bind(defaultResolver); Object.defineProperty(dns[name], 'name', { value: defaultResolver[name].name }); });
['NODATA', 'FORMERR', 'SERVFAIL', 'NOTFOUND', 'NOTIMP', 'REFUSED', 'BADQUERY', 'BADNAME', 'BADFAMILY', 'BADRESP', 'CONNREFUSED', 'TIMEOUT', 'EOF', 'FILE', 'NOMEM', 'DESTRUCTION', 'BADSTR', 'BADFLAGS', 'NONAME', 'BADHINTS', 'NOTINITIALIZED',
  'LOADIPHLPAPI', 'ADDRGETNETWORKPARAMS', 'CANCELLED'].forEach(function (name) { dns[name] = name === 'EOF' ? 'EOF' : 'E' + name; promises[name] = dns[name]; });
// The calls under the original's Resolver: (name, servers, options, callback), with the record type second in the general one, (ip, servers, callback) for reverse; one order only. A server that does not
// answer is ENOTFOUND there; its addresses are plain text even with { ttl: true }.
function through(servers) { var r = new Resolver(); r.setServers(servers); return r; }
function silent(callback) { return function (e, out) { if (e && (e.code === 'ECONNREFUSED' || e.code === 'ETIMEOUT')) { e.message = e.message.replace(e.code, 'ENOTFOUND'); e.code = e.errno = 'ENOTFOUND'; } if (e) callback(e); else callback(undefined, out); }; }
var direct = { _native: true, _resolve4WithServers: function (name, servers, options, callback) { fn(callback); query(through(servers), 'A', name, undefined, silent(callback)); },
  _resolve6WithServers: function (name, servers, options, callback) { fn(callback); query(through(servers), 'AAAA', name, undefined, silent(callback)); },
  _resolveWithServers: function (name, type, servers, options, callback) { fn(callback); through(servers).resolve(name, type, silent(callback)); },
  _reverseWithServers: function (ip, servers, callback) { fn(callback); reverse(through(servers), ip, silent(callback)); } };
Object.keys(direct).forEach(function (k) { if (k !== '_native') { Object.defineProperty(direct[k], 'length', { value: 0 }); Object.defineProperty(direct[k], 'name', { value: '' }); } dns[k] = direct[k]; });
var custom = internal.require('util').promisify.custom;
if (custom) { Object.defineProperty(lookup, custom, { value: promises.lookup }); Object.defineProperty(lookupService, custom, { value: promises.lookupService }); }
module.exports = dns;
