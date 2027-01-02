# HTTP server for tests/compat_net/http.lua: httpd.py PORT LOG. Loopback only.
import sys, json, time, gzip, threading, hashlib, base64
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
LOG = open(sys.argv[2], 'a', buffering=1)
BLOB = bytes(range(256)) * 400
DROPPED = {}                                         # /drop: requests that arrived, by method
class H(BaseHTTPRequestHandler):
    seen = 0                                         # requests on this connection
    protocol_version = 'HTTP/1.1'; disable_nagle_algorithm = True
    def log_message(self, *a): pass
    def out(self, code, body=b'', hdr=(), ct='text/plain'):
        self.send_response(code)
        for k, v in hdr: self.send_header(k, v)
        if ct: self.send_header('Content-Type', ct)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        if self.command != 'HEAD': self.wfile.write(body)
    def chunk(self, b): self.wfile.write(b'%x\r\n' % len(b) + b + b'\r\n'); self.wfile.flush()
    def go(self):
        if self.path == '/late': time.sleep(0.5)              # the sender's buffers fill up meanwhile
        n = int(self.headers.get('Content-Length') or 0); body = self.rfile.read(n) if n else b''
        if 'chunked' in (self.headers.get('Transfer-Encoding') or ''):
            while True:
                k = int(self.rfile.readline().split(b';')[0], 16); d = self.rfile.read(k); self.rfile.readline()
                if not k: break
                body += d
        LOG.write(json.dumps([self.command, self.path, self.headers.items(), body.decode('latin1')[:3000], self.request_version]) + '\n')
        p = self.path.split('?')[0]; self.seen += 1
        if p == '/drop':                             # closes without an answer: a kept connection, and every POST
            DROPPED[self.command] = DROPPED.get(self.command, 0) + 1
            if self.seen > 1 or self.command == 'POST': self.close_connection = True; return
            return self.out(200, b'on a new connection')
        if p == '/dropped': return self.out(200, json.dumps(DROPPED).encode())
        if p == '/segs': return self.out(200, str(int.from_bytes(self.connection.getsockopt(6, 11, 232)[152:156], sys.byteorder)).encode())      # data segments from the client so far: tcpi_data_segs_in
        if p.startswith('/status/'): return self.out(int(p[8:]), b'st' if p[8:] not in ('204', '304') else b'')
        if p == '/redir': return self.out(302, b'moved', [('Location', '/echo?from=redir')])
        if p == '/redir307': return self.out(307, b'moved', [('Location', '/echo?from=redir307')])
        if p == '/loop': return self.out(302, b'moved', [('Location', '/loop')])
        if p == '/setcookie': return self.out(200, b'c', [('Set-Cookie', 'sid=abc; Path=/'), ('Set-Cookie', 'two=2; Path=/; Expires=Wed, 21 Oct 2037 07:28:00 GMT; HttpOnly')])
        if p == '/delcookie': return self.out(200, b'c', [('Set-Cookie', 'sid=; Path=/; Max-Age=0'), ('Set-Cookie', 'two=; Path=/; Max-Age=0')])
        if p == '/gzip': return self.out(200, gzip.compress(b'hello gzip'), [('Content-Encoding', 'gzip')])
        if p == '/bin': return self.out(200, b'\x00\x01\xff\xfe', ct='application/octet-stream')
        if p == '/dup': return self.out(200, b'dup', [('X-A', '1'), ('X-A', '2'), ('x-lower-case', 'v'), ('X-Uni', 'caf\xe9')])
        if p == '/slow': time.sleep(3); return self.out(200, b'slow')
        if p == '/forty':                            # at most 40000 bytes, then the line is dead; goes on from where it is asked to
            r = self.headers.get('Range'); a = int(r.split('=')[1].split('-')[0]) if r else 0; d = (b'0123456789abcdef' * 6250)[a:]
            self.send_response(206 if r else 200); r and self.send_header('Content-Range', 'bytes %d-%d/100000' % (a, 99999)); self.send_header('Content-Length', str(len(d))); self.end_headers()
            if self.command != 'HEAD': self.wfile.write(d[:40000]); self.wfile.flush()
            if len(d) > 40000 and self.command != 'HEAD': self.close_connection = True; time.sleep(0.05); self.connection.shutdown(2)
            return
        if p == '/pause': self.send_response(200); self.send_header('Content-Length', '100'); self.end_headers(); self.wfile.write(b'a' * 50); self.wfile.flush(); time.sleep(1.5); self.wfile.write(b'b' * 50); return
        if p == '/bare': self.send_response(200); self.send_header('Connection', 'close'); self.end_headers(); self.wfile.write(b'c' * 3000); self.close_connection = True; return
        if p == '/noct': return self.out(200, b'noct', ct=None)
        if p == '/blob' or p == '/blobnr':
            r = self.headers.get('Range')
            if r and p == '/blob':
                a = int(r.split('=')[1].split('-')[0])
                if a >= len(BLOB): return self.out(416, b'', [('Content-Range', 'bytes */%d' % len(BLOB))])
                return self.out(206, BLOB[a:], [('Content-Range', 'bytes %d-%d/%d' % (a, len(BLOB)-1, len(BLOB))), ('Accept-Ranges', 'bytes')], 'application/octet-stream')
            return self.out(200, BLOB, ct='application/octet-stream')
        if p in ('/chunks', '/sse', '/sseend', '/dripblob', '/drip2', '/drip3', '/ssebad', '/sseplain'):
            self.send_response(500 if p == '/ssebad' else 200)
            self.send_header('Content-Type', 'text/event-stream' if 'sse' in p and p != '/sseplain' else 'application/octet-stream' if p in ('/drip2', '/drip3', '/sseplain') else 'text/plain')
            self.send_header('Transfer-Encoding', 'chunked'); self.end_headers()
            try:
                if p == '/chunks':
                    for i in range(5): self.chunk(b'part%d\n' % i); time.sleep(0.15)
                elif p in ('/drip2', '/drip3'):
                    for i in range(8 if p == '/drip2' else 25): self.chunk(b'%d' % i * 10); time.sleep(0.1)
                elif p == '/dripblob':
                    for i in range(8): self.chunk(BLOB[:20000]); time.sleep(0.1)
                else:
                    ev = [b': comment\n\n', b'data: one\n\n', b'event: upd\nid: 7\ndata: a\ndata: b\n\n', b'retry: 500\n\n', b'data:nospace\r\n\r\n', b'id: 8\ndata: {"j":1}\n\n', b'data\n\n', b'event: only\n\n', b'data: tr', b'uncated\n', b'\n', b'data: [DONE]\n\n']
                    for e in ev: self.chunk(e); time.sleep(0.05)
                    if p == '/sse': time.sleep(1)
                self.chunk(b'')
            except OSError: pass
            return
        if p == '/drop': self.wfile.write(b'HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\npartial'); self.wfile.flush(); self.close_connection = True; self.connection.shutdown(2); return
        if p == '/ws':
            k = self.headers['Sec-WebSocket-Key']; a = base64.b64encode(hashlib.sha1((k + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').encode()).digest()).decode()
            self.send_response(101); self.send_header('Upgrade', 'websocket'); self.send_header('Connection', 'Upgrade'); self.send_header('Sec-WebSocket-Accept', a)
            pr = self.headers.get('Sec-WebSocket-Protocol')
            if pr: self.send_header('Sec-WebSocket-Protocol', pr.split(',')[0].strip())
            self.end_headers(); self.wfile.flush()
            while True:
                h = self.rfile.read(2)
                if len(h) < 2: break
                n = h[1] & 127
                if n == 126: n = int.from_bytes(self.rfile.read(2), 'big')
                elif n == 127: n = int.from_bytes(self.rfile.read(8), 'big')
                m = self.rfile.read(4) if h[1] & 128 else b'\0' * 4
                d = bytes(c ^ m[i % 4] for i, c in enumerate(self.rfile.read(n)))
                hd = bytes([h[0]]) + (bytes([n]) if n < 126 else b'\x7e' + n.to_bytes(2, 'big') if n < 65536 else b'\x7f' + n.to_bytes(8, 'big'))
                self.wfile.write(hd + d); self.wfile.flush()
                if h[0] & 15 == 8: break
            self.close_connection = True; return
        r = {'method': self.command, 'path': self.path, 'headers': {k.lower(): v for k, v in self.headers.items() if k.lower() not in ('host',)}, 'body': body.decode('latin1')[:500], 'len': len(body)}
        self.out(200, json.dumps(r, sort_keys=True).encode(), ct='application/json')
    def __getattr__(self, n):
        if n.startswith('do_'): return self.go
        raise AttributeError(n)
class S(ThreadingHTTPServer):
    daemon_threads = True
    def handle_error(self, *a): pass                 # the client closed early: expected in these tests
s = S(('127.0.0.1', int(sys.argv[1])), H)
if len(sys.argv) > 3:
    import ssl
    c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[3], sys.argv[4]); s.socket = c.wrap_socket(s.socket, server_side=True)
s.serve_forever()
