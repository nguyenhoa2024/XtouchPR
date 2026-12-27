# Servers with one version of TLS each, for oldtls.lua: oldtlsd.py <first port> <folder with ca, srv, other> . Every answer says: version, number of the connection on this port, name asked for, subject of the client's certificate, bytes of the body.
import os, socket, ssl, subprocess, sys, threading
P, D = int(sys.argv[1]), sys.argv[2] + '/'
V10, V11, V12, V13 = ssl.TLSVersion.TLSv1, ssl.TLSVersion.TLSv1_1, ssl.TLSVersion.TLSv1_2, ssl.TLSVersion.TLSv1_3
if not os.path.exists(D + 'far.pem'):
    sh = lambda c: subprocess.run(c, shell=True, check=True, cwd=D, stderr=subprocess.DEVNULL)
    open(D + 'far.ext', 'w').write('subjectAltName=DNS:far.test')
    sh('openssl req -newkey rsa:2048 -nodes -keyout far.key -out far.csr -subj "/CN=far.test" && openssl x509 -req -in far.csr -CA ca.pem -CAkey ca.key -CAserial far.srl -CAcreateserial -out far.tmp -days 3650 -extfile far.ext && mv far.tmp far.pem')
def context(lo, hi, cert='srv', ask=False):
    c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.minimum_version, c.maximum_version = lo, hi; c.set_ciphers('ALL:!aNULL:@SECLEVEL=0'); c.load_cert_chain(D + cert + '.pem', D + cert + '.key')
    if ask: c.verify_mode = ssl.CERT_REQUIRED; c.load_verify_locations(D + 'ca.pem')
    def named(s, n, _): s.asked = n
    c.sni_callback = named; return c
def http(s, n):
    f = s.makefile('rb')
    while True:
        line = f.readline()
        if not line: return
        size, close = 0, line.rstrip().endswith(b'1.0')
        while True:
            h = f.readline()
            if h in (b'\r\n', b''): break
            k, _, v = h.partition(b':'); k = k.lower()
            if k == b'content-length': size = int(v)
            if k == b'connection' and b'close' in v: close = True
            if k == b'expect': s.sendall(b'HTTP/1.1 100 Continue\r\n\r\n')
        body = f.read(size) if size else b''
        who = s.getpeercert() or {}; who = dict(x[0] for x in who.get('subject', ())).get('commonName', '-')
        big = int(line.split(b'?')[1].split()[0]) if b'?' in line else 0
        a = ('%s %d %s %s %d ' % (s.version(), n, getattr(s, 'asked', None) or '-', who, len(body))).encode() + b'x' * big
        s.sendall(b'HTTP/1.1 200 OK\r\nContent-Length: %d\r\n%s\r\n' % (len(a), b'Connection: close\r\n' if close else b'') + a)
        if close: return
def plain_line(k):
    b = b''
    while not b.endswith(b'\n'):
        c = k.recv(1)
        if not c: return b
        b += c
    return b
def serve(port, ctx, before=None):
    l = socket.socket(); l.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); l.bind(('127.0.0.1', port)); l.listen(50); n = 0
    def one(k, n):
        try:
            k.settimeout(20)
            if before and not before(k, n): return
            s = ctx.wrap_socket(k, server_side=True); k = s; http(s, n)
            try: s.unwrap()
            except (OSError, ssl.SSLError): pass
        except (OSError, ssl.SSLError, ValueError): pass
        finally: k.close()
    while True: k, _ = l.accept(); n += 1; threading.Thread(target=one, args=(k, n), daemon=True).start()
def alert(k, n):                                          # somebody on the way answers the first try with "protocol_version"; the server itself speaks TLS 1.3
    if n % 2: k.recv(4096); k.sendall(b'\x15\x03\x01\x00\x02\x02\x46')
    return n % 2 == 0
def upgrade(k, n): k.sendall(b'hello\n'); plain_line(k); return True
def fatal(k, n): k.recv(4096); k.sendall(b'\x15\x03\x01\x00\x02\x02\x28'); return False      # handshake_failure: no reason for another try
def proxy(port):
    l = socket.socket(); l.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); l.bind(('127.0.0.1', port)); l.listen(20)
    def pump(a, b):
        try:
            while True:
                d = a.recv(65536)
                if not d: break
                b.sendall(d)
        except OSError: pass
        try: b.shutdown(socket.SHUT_WR)
        except OSError: pass
    def one(k):
        t = plain_line(k).split()
        if len(t) < 2 or t[0] != b'CONNECT': k.close(); return
        t = t[1].decode()
        while plain_line(k) not in (b'\r\n', b''): pass
        o = socket.create_connection(('127.0.0.1', int(t.split(':')[1]))); k.sendall(b'HTTP/1.1 200 OK\r\n\r\n'); threading.Thread(target=pump, args=(o, k), daemon=True).start(); pump(k, o)
    while True: k, _ = l.accept(); threading.Thread(target=one, args=(k,), daemon=True).start()
S = [(context(V10, V10),), (context(V11, V11),), (context(V10, V11, 'far'),), (context(V10, V10, 'other'),), (context(V12, V12),), (context(V13, V13),), (context(V10, V10, ask=True),), (context(V10, V13), alert), (context(V10, V10), upgrade), (context(V10, V13), fatal)]
for i, a in enumerate(S): threading.Thread(target=serve, args=(P + i, *a), daemon=True).start()
proxy(P + 10)
