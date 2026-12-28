# The other side for tests/compat_net/lcurl.lua: curld.py PORT [CERT KEY]. Loopback only. Everything a libcurl build may talk to, in small.
# PORT: HTTP/1.1 server, HTTP proxy, SOCKS4/5 proxy. +1: the same over TLS. +2 SMTP, +3 POP3, +4 IMAP, +5 DICT, +6 Gopher, +7 Telnet, +8 MQTT, +9 RTSP, +10 (UDP) TFTP.
# GET /log: what the servers below have read since the last /log, one line each.
import sys, socket, socketserver, threading, time, gzip, zlib, hashlib, base64, ssl, struct, re
P = int(sys.argv[1]); LOG = []
def pat(n): return (b'0123456789abcdef' * (n // 16 + 1))[:n]
def pump(a, b):
    try:
        while (d := a.recv(65536)): b.sendall(d)
    except OSError: pass
    try: b.shutdown(1)
    except OSError: pass
class C(socketserver.BaseRequestHandler):
    def setup(self): self.b = b''; self.request.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1) if self.request.family == socket.AF_INET else None
    def more(self):
        d = self.request.recv(65536)
        if not d: raise EOFError
        self.b += d
    def take(self, n):
        while len(self.b) < n: self.more()
        r, self.b = self.b[:n], self.b[n:]; return r
    def line(self, end=b'\r\n'):
        while end not in self.b: self.more()
        r, _, self.b = self.b.partition(end); return r
    def put(self, b): self.request.sendall(b.encode() if isinstance(b, str) else b)
    def handle(self):
        try: self.serve()
        except (EOFError, OSError, ssl.SSLError): pass
def split(q): return q.partition('?')[::2]
class Http(C):
    def serve(self):
        while not self.b: self.more()
        if self.b[0] in (4, 5): return self.socks(self.b[0])
        if not self.b[:1].isalpha(): return self.put('not http\r\n')
        while self.one(): pass
    def tunnel(self, host, port):
        s = socket.create_connection(('127.0.0.1', port if P <= port <= P + 9 else P + (port == 443))); s.sendall(self.b) if self.b else None
        t = threading.Thread(target=pump, args=(s, self.request), daemon=True); t.start(); pump(self.request, s); t.join()
    def socks(self, v):
        if v == 5:
            n = self.take(2)[1]; ways = self.take(n); LOG.append('socks5 ' + ways.hex())
            if 2 in ways and 0 not in ways or ways == b'\x00\x02': self.put(b'\x05\x02'); self.take(1); u = self.take(self.take(1)[0]); w = self.take(self.take(1)[0]); LOG.append('user %s %s' % (u.decode(), w.decode())); self.put(b'\x01\x00')
            else: self.put(b'\x05\x00')
            h = self.take(4); a = socket.inet_ntoa(self.take(4)) if h[3] == 1 else self.take(self.take(1)[0]).decode() if h[3] == 3 else socket.inet_ntop(socket.AF_INET6, self.take(16)); p = struct.unpack('>H', self.take(2))[0]
            LOG.append('to %s %d' % (a, p if p < 1024 else 0)); self.put(b'\x05\x00\x00\x01\x7f\x00\x00\x01\x00\x00')
        else:
            h = self.take(8); p = struct.unpack('>H', h[2:4])[0]; u = self.line(b'\0'); a = socket.inet_ntoa(h[4:8])
            if a.startswith('0.0.0.'): a = self.line(b'\0').decode()
            LOG.append('socks4 %s %s' % (u.decode(), a)); self.put(b'\0\x5a' + b'\0' * 6)
        self.tunnel(a, p)
    def one(self):
        head = self.line(b'\r\n\r\n').decode('latin1'); first, *hs = head.split('\r\n'); m, url, ver = first.split(' ', 2); h = {}
        for l in hs: k, _, v = l.partition(':'); h[k.lower()] = v.strip()
        keep = ver == 'HTTP/1.1' and h.get('connection', '').lower() != 'close'
        if m == 'CONNECT':
            LOG.append(head.replace('\r\n', '|').replace(str(P + 1), 'TLSPORT').replace(str(P), 'PORT')); host, port = url.rsplit(':', 1)
            if host == 'auth.invalid' and h.get('proxy-authorization') != 'Basic ' + base64.b64encode(b'pu:pp').decode(): self.put('HTTP/1.1 407 No\r\nProxy-Authenticate: Basic realm="p"\r\nContent-Length: 2\r\n\r\nno'); return True
            if host == 'no.invalid': self.put('HTTP/1.1 503 No\r\nContent-Length: 4\r\nX-Why: x\r\n\r\nnope'); return True
            self.put('HTTP/1.1 200 Connected\r\nX-Proxy: yes\r\n\r\n'); self.tunnel(host, int(port)); return False
        if url.startswith('http://') and 'auth.invalid' in url and h.get('proxy-authorization') != 'Basic ' + base64.b64encode(b'pu:pp').decode():
            self.put('HTTP/1.1 407 No\r\nProxy-Authenticate: Basic realm="p"\r\nContent-Length: 2\r\n\r\nno'); return True
        path, q = split(re.sub('^http://[^/]*', '', url))
        def out(b, code=200, *hd):
            b = b.encode('latin1') if isinstance(b, str) else b
            self.put(('HTTP/1.1 %d X\r\n' % code + ''.join('%s: %s\r\n' % x for x in hd) + 'Content-Length: %d\r\n\r\n' % len(b)).encode('latin1') + (b'' if m == 'HEAD' else b)); return keep
        if path == '/refuse' and h.get('expect'): self.put('HTTP/1.1 417 No\r\nContent-Length: 0\r\nConnection: close\r\n\r\n'); return False
        if path == '/toobig': self.put('HTTP/1.1 413 Big\r\nContent-Length: 3\r\nConnection: close\r\n\r\nbig'); self.request.settimeout(0.5); pump(self.request, socket.socketpair()[0]) if 0 else time.sleep(0.2); return False
        if h.get('expect', '').lower() == '100-continue': self.put('HTTP/1.1 100 Continue\r\n\r\n')
        body = b''; tail = ''
        if h.get('transfer-encoding', '').lower() == 'chunked':
            while True:
                n = int(self.line().split(b';')[0], 16)
                if not n: break
                body += self.take(n); self.take(2)
            while (l := self.line()): tail += l.decode('latin1') + '|'
        elif 'content-length' in h: body = self.take(int(h['content-length']))
        if (w := re.search(r'boundary=(\S+)', head)): body = body.replace(w.group(1).encode(), b'BOUNDARY'); body = re.sub(rb'-{24}[0-9a-f]{16}', b'INNER', body)      # random every time
        raw = head.replace('\r\n', '|') + '\n' + (tail + '\n' if tail else '') + '%d %s\n' % (len(body), hashlib.md5(body).hexdigest()) + (body[:600].decode('latin1') if len(body) < 2000 else '')
        a, _, qs = q.partition('&')
        if path == '/raw': return out(raw)
        if path == '/log': r = '\n'.join(LOG); LOG.clear(); return out(r)
        if path == '/big': return out(pat(int(a)))
        if path.startswith('/st/'): return out('' if path[4:] in ('204', '304') else 'st' + path[4:], int(path[4:]))
        if path.startswith('/to/'): return out('moved', int(path[4:]), ('Location', '/raw?' + q))
        if path == '/hop': return out('moved', 302, ('Location', 'http://localhost:%d/raw?hop' % P))
        if path == '/deep': return out('moved', 302, ('Location', '/deep?%d' % (int(a) - 1))) if int(a) > 0 else out(raw)
        if path == '/rel': return out('moved', 302, ('Location', 'raw?rel#frag'))
        if path == '/uptls': return out('moved', 302, ('Location', 'https://localhost:%d/raw?tls' % (P + 1)))
        if path == '/tofile': return out('moved', 302, ('Location', 'file:///etc/hostname'))
        if path == '/tosp': return out('moved', 302, ('Location', '/raw?a b'))
        if path == '/ck': return out('ck', 200, ('Set-Cookie', 'a=1; Path=/'), ('Set-Cookie', 'b=2; Path=/; Expires=Wed, 21 Oct 2037 07:28:00 GMT'), ('Set-Cookie', 'c=3; Path=/other'), ('Set-Cookie', 's=4; Path=/; Secure'), ('Set-Cookie', 'h=5; Path=/; HttpOnly; SameSite=Lax'), ('Set-Cookie', 'x=6; Domain=other.test'))
        if path == '/ckdel': return out('ck', 200, ('Set-Cookie', 'a=; Path=/; Max-Age=0'))
        if path == '/hd': return out('h', 200, ('X-One', '1'), ('X-Two', 'a'), ('X-Two', 'b'), ('x-lower', 'v'), ('X-Empty', ''), ('Content-Type', 'text/x; charset=utf-8'), ('Last-Modified', 'Wed, 21 Oct 2015 07:28:00 GMT'), ('Retry-After', '7'))
        if path == '/gz': return out(gzip.compress(pat(5000), mtime=0), 200, ('Content-Encoding', 'gzip'))
        if path == '/df': return out(zlib.compress(pat(5000)), 200, ('Content-Encoding', 'deflate'))
        if path == '/rawdf': c = zlib.compressobj(wbits=-15); return out(c.compress(pat(5000)) + c.flush(), 200, ('Content-Encoding', 'deflate'))
        if path == '/badgz': return out(b'this is not gzip', 200, ('Content-Encoding', 'gzip'))
        if path == '/unknownce': return out(b'plain', 200, ('Content-Encoding', 'zork'))
        if path == '/basic': return out('ok') if h.get('authorization') == 'Basic ' + base64.b64encode(b'u:p').decode() else out('no', 401, ('WWW-Authenticate', 'Basic realm="x"'))
        if path in ('/digest', '/digest256'):
            H = (lambda s: hashlib.sha256(s.encode()).hexdigest()) if path == '/digest256' else (lambda s: hashlib.md5(s.encode()).hexdigest()); d = dict((k, v.strip('"')) for k, v in re.findall(r'(\w+)=("[^"]*"|[^,\s]+)', h.get('authorization', '')))
            if d: LOG.append('digest ' + ' '.join(sorted(d)) + ' ' + d.get('algorithm', '-')); good = d.get('response') == H('%s:%s:%s:%s:%s:%s' % (H('u:x:p'), d.get('nonce'), d.get('nc'), d.get('cnonce'), d.get('qop'), H('%s:%s' % (m, d.get('uri')))))
            return out('ok %d' % len(body)) if d and good else out('no', 401, ('WWW-Authenticate', 'Digest realm="x", nonce="abc", qop="auth"' + (', algorithm=SHA-256' if path == '/digest256' else '')))
        if path == '/range':
            d = pat(1000); r = re.match(r'bytes=(\d*)-(\d*)$', h.get('range', ''))
            if not r: return out(d)
            x, y = r.groups(); x, y = (len(d) - int(y), len(d) - 1) if not x else (int(x), min(int(y or 999), 999))
            return out(d[x:y + 1], 206, ('Content-Range', 'bytes %d-%d/1000' % (x, y))) if x < 1000 else out('', 416, ('Content-Range', 'bytes */1000'))
        if path == '/slow': time.sleep(float(a)); return out('late')
        if path == '/drip':
            n, ms = map(int, a.split(',')); self.put('HTTP/1.1 200 X\r\nTransfer-Encoding: chunked\r\n\r\n')
            for i in range(n): self.put(b'5\r\nline%d\r\n' % (i % 10)); time.sleep(ms / 1000)
            self.put('0\r\n\r\n'); return keep
        if path == '/trail': self.put('HTTP/1.1 200 X\r\nTransfer-Encoding: chunked\r\nTrailer: X-T\r\n\r\n3\r\nabc\r\n0\r\nX-T: yes\r\n\r\n'); return keep
        if path == '/bare': self.put(b'HTTP/1.1 200 X\r\nConnection: close\r\n\r\n' + pat(3000)); return False
        if path == '/cut': self.put(b'HTTP/1.1 200 X\r\nContent-Length: 1000\r\n\r\n' + pat(100)); return False
        if path == '/cutchunk': self.put(b'HTTP/1.1 200 X\r\nTransfer-Encoding: chunked\r\n\r\nff\r\nabc'); return False
        if path == '/none': return False
        if path == '/old': self.put(b'just text, no header\n'); return False
        if path == '/bad': self.put(b'HTTP/1.1 200 X\r\nContent-Length: zork\r\n\r\nx'); return False
        if path == '/v10': self.put(b'HTTP/1.0 200 OK\r\n\r\nold server'); return False
        return out('none', 404)
class Smtp(C):
    def serve(self):
        self.put('220 mail\r\n')
        while True:
            l = self.line().decode('latin1'); LOG.append(l); c = l[:4].upper()
            if c == 'EHLO': self.put('250-mail\r\n250-SIZE 100000\r\n250-STARTTLS\r\n250 AUTH PLAIN LOGIN CRAM-MD5\r\n' if 'plain' not in l else '250 mail\r\n')
            elif l == 'STARTTLS': self.put('220 go\r\n'); self.request = X.wrap_socket(self.request, server_side=True); self.b = b''
            elif c == 'AUTH':
                if l.endswith('PLAIN') or l.endswith('LOGIN') or l.endswith('CRAM-MD5'):
                    self.put('334 ' + ('' if l.endswith('PLAIN') else base64.b64encode(b'<1@x>').decode() if 'CRAM' in l else 'VXNlcm5hbWU6') + '\r\n'); LOG.append(self.line().decode())
                    if 'LOGIN' in l: self.put('334 UGFzc3dvcmQ6\r\n'); LOG.append(self.line().decode())
                self.put('235 in\r\n')
            elif c == 'RCPT' and 'bad@' in l: self.put('550 no such user\r\n')
            elif c == 'DATA': self.put('354 go\r\n'); d = self.line(b'\r\n.\r\n'); LOG.append(d.decode('latin1').replace('\r\n', '|')); self.put('250 sent\r\n')
            elif c == 'QUIT': self.put('221 bye\r\n'); return
            else: self.put('250 ok\r\n')
class Pop3(C):
    def serve(self):
        self.put('+OK pop\r\n')
        while True:
            l = self.line().decode('latin1'); LOG.append(l); c = l.split(' ')[0].upper()
            if c == 'CAPA': self.put('+OK\r\nUSER\r\n.\r\n')
            elif c == 'LIST': self.put('+OK\r\n1 10\r\n2 20\r\n.\r\n')
            elif c == 'RETR': self.put('+OK\r\nSubject: x\r\n\r\n..dot\r\nbody\r\n.\r\n')
            elif c == 'PASS': self.put('+OK\r\n' if l.endswith('p') else '-ERR no\r\n')
            elif c == 'QUIT': self.put('+OK\r\n'); return
            else: self.put('+OK\r\n')
class Imap(C):
    def serve(self):
        self.put('* OK imap\r\n')
        while True:
            t, _, l = self.line().decode('latin1').partition(' '); LOG.append(l); c = l.split(' ')[0].upper()
            if c == 'CAPABILITY': self.put('* CAPABILITY IMAP4rev1\r\n')
            elif c == 'LIST': self.put('* LIST () "/" INBOX\r\n')
            elif c == 'SELECT': self.put('* 1 EXISTS\r\n')
            elif c == 'FETCH': self.put('* 1 FETCH (BODY[TEXT] {5}\r\nhello)\r\n')
            elif c == 'APPEND': n = int(re.search(r'\{(\d+)', l).group(1)); self.put('+ go\r\n'); LOG.append(self.take(n).decode()); self.line()
            elif c == 'LOGOUT': self.put('* BYE\r\n%s OK\r\n' % t); return
            self.put('%s OK done\r\n' % t)
class Dict(C):
    def serve(self):
        self.put('220 dict\r\n')
        while True:
            l = self.line().decode(); LOG.append(l)
            if l.startswith('QUIT'): self.put('221 bye\r\n'); return
            self.put('250 ok\r\n' if l.startswith('CLIENT') else '150 1 found\r\nword\r\n.\r\n250 ok\r\n')
class Gopher(C):
    def serve(self): l = self.line().decode(); LOG.append(l); self.put('gopher ' + l + '\r\n.\r\n')
class Telnet(C):
    def serve(self): self.put(b'\xff\xfd\x18login: '); l = self.line(b'\n'); LOG.append(l[-20:].decode('latin1').strip()); self.put('hello\r\n')
class Mqtt(C):
    def packet(self):
        t = self.take(1)[0]; n = k = 0
        while True:
            b = self.take(1)[0]; n |= (b & 127) << k; k += 7
            if not b & 128: return t, self.take(n)
    def serve(self):
        t, d = self.packet(); LOG.append('connect %x %s' % (t, d[2:6].decode())); self.put(b'\x20\x02\0\0')
        t, d = self.packet()
        if t >> 4 == 8: n = struct.unpack('>H', d[2:4])[0]; topic = d[4:4 + n]; LOG.append('subscribe ' + topic.decode()); self.put(b'\x90\x03' + d[:2] + b'\0'); self.put(b'\x30' + bytes([2 + n + 5]) + struct.pack('>H', n) + topic + b'hello'); time.sleep(0.1)
        elif t >> 4 == 3: n = struct.unpack('>H', d[:2])[0]; LOG.append('publish %s %s' % (d[2:2 + n].decode(), d[2 + n:].decode()))
class Rtsp(C):
    def serve(self):
        while True:
            h = self.line(b'\r\n\r\n').decode(); LOG.append(h.replace('\r\n', '|').replace(str(P + 9), 'RTSP')); q = re.search(r'CSeq: (\d+)', h).group(1); b = 'v=0\r\n' if h.startswith('DESCRIBE') else ''
            self.put('RTSP/1.0 200 OK\r\nCSeq: %s\r\nPublic: DESCRIBE\r\n%sContent-Length: %d\r\n\r\n%s' % (q, 'Session: 77\r\n' if h.startswith('SETUP') else '', len(b), b))
def tftp():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(('127.0.0.1', P + 10))
    while True:
        d, a = s.recvfrom(2000); op = d[1]; w = d[2:].split(b'\0'); LOG.append('tftp %d %s' % (op, w[0].decode())); c = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); c.settimeout(2)
        try:
            if op == 1:
                if w[0] == b'none': c.sendto(b'\0\x05\0\x01not here\0', a); continue
                t = pat(700)
                for i in range(2): c.sendto(b'\0\x03' + struct.pack('>H', i + 1) + t[i * 512:i * 512 + 512], a); c.recvfrom(100)
            else:
                c.sendto(b'\0\x04\0\0', a); n = 0
                while True:
                    d, _ = c.recvfrom(2000); n += len(d) - 4; c.sendto(b'\0\x04' + d[2:4], a)
                    if len(d) < 516: break
                LOG.append('got %d' % n)
        except OSError: pass
class S(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True; request_queue_size = 64
class T(S):
    def finish_request(self, r, a):
        try: r = X.wrap_socket(r, server_side=True)
        except (OSError, ssl.SSLError): return
        super().finish_request(r, a)
L = [S(('127.0.0.1', P), Http)] + [S(('127.0.0.1', P + 2 + i), k) for i, k in enumerate((Smtp, Pop3, Imap, Dict, Gopher, Telnet, Mqtt, Rtsp))]
if len(sys.argv) > 3: X = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); X.load_cert_chain(sys.argv[2], sys.argv[3]); L.append(T(('127.0.0.1', P + 1), Http))
for s in L: threading.Thread(target=s.serve_forever, daemon=True).start()
tftp()
