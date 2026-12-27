# FTP server for tests/compat_net/ftp.lua and lcurl.lua: ftpd.py PORT ROOT LOG [CERT KEY] (then also AUTH TLS). Loopback only; never leaves ROOT.
import sys, os, socketserver, socket, threading, time, ssl
ROOT = os.path.realpath(sys.argv[2]); LOG = open(sys.argv[3], 'a', buffering=1)
class F(socketserver.StreamRequestHandler):
    def s(self, m): self.wfile.write((m + '\r\n').encode()); self.wfile.flush()
    def real(self, p):
        p = p if p.startswith('/') else os.path.join(self.cwd, p); f = os.path.join(ROOT, os.path.normpath('/' + p).lstrip('/'))
        # Nothing outside ROOT: the parent is resolved through every link, and a link itself is never used as a target.
        if os.path.islink(f) or os.path.commonpath([os.path.realpath(f), ROOT]) != ROOT: return os.path.join(ROOT, '.refused', 'x')
        return f
    def data(self):
        c, _ = self.ps.accept(); self.ps.close(); c = X.wrap_socket(c, server_side=True) if self.prot else c
        if self.prot and OLD and not c.session_reused: c.close(); raise OSError('another session')
        return c
    def handle(self):
        if self.client_address[0] not in ('127.0.0.1',): return
        self.cwd = '/'; self.rest = 0; self.prot = False; self.s('220 test ftp'); self.user = ''; ok = False
        LOG.write('--connect\n')
        while True:
            l = self.rfile.readline()
            if not l: break
            l = l.decode('latin1').rstrip('\r\n'); LOG.write(l + '\n'); c, _, a = l.partition(' '); c = c.upper()
            if c == 'USER': self.user = a; self.s('331 pw')
            elif c == 'PASS':
                ok = not (self.user == 'bad'); self.s('230 in' if ok else '530 no')
            elif c == 'QUIT': self.s('221 bye'); break
            elif c == 'AUTH' and X: self.s('234 go'); k = self.connection = X.wrap_socket(self.connection, server_side=True); self.rfile, self.wfile = k.makefile('rb'), k.makefile('wb')
            elif c in ('PBSZ', 'PROT'): self.prot = c == 'PROT' and a == 'P' or self.prot and c == 'PBSZ'; self.s('200 ok')
            elif c == 'SYST': self.s('215 UNIX Type: L8')
            elif c == 'PWD': self.s('257 "%s" cur' % self.cwd)
            elif c == 'CWD':
                if os.path.isdir(self.real(a)): self.cwd = os.path.normpath(os.path.join(self.cwd, a)); self.s('250 ok')
                else: self.s('550 no dir')
            elif c in ('TYPE', 'NOOP', 'OPTS', 'CLNT', 'MODE', 'STRU'): self.s('200 ok')
            elif c == 'SIZE':
                p = self.real(a); self.s('213 %d' % os.path.getsize(p) if os.path.isfile(p) else '550 no file')
            elif c == 'MDTM': self.s('213 20200101000000')
            elif c == 'REST': self.rest = int(a); self.s('350 rest')
            elif c in ('PASV', 'EPSV'):
                self.ps = socket.socket(); self.ps.bind(('127.0.0.1', 0)); self.ps.listen(1); self.ps.settimeout(10); p = self.ps.getsockname()[1]
                ip = self.connection.getsockname()[0].replace('.', ',')
                self.s('229 ok (|||%d|)' % p if c == 'EPSV' else '227 ok (%s,%d,%d)' % (ip, p >> 8, p & 255))
            elif c in ('LIST', 'NLST', 'MLSD'):
                p = self.real('' if a.startswith('-') or not a else a)
                if not os.path.exists(p): self.s('550 none'); continue
                self.s('150 list'); d = self.data(); n = sorted(os.listdir(p)) if os.path.isdir(p) else [os.path.basename(p)]
                for x in n: d.sendall((x if c == 'NLST' else '%s 1 u g %8d Jan  1 2020 %s' % ('drwxr-xr-x' if os.path.isdir(os.path.join(p, x)) else '-rw-r--r--', os.path.getsize(os.path.join(p, x)) if os.path.isfile(os.path.join(p, x)) else 0, x)).encode() + b'\r\n')
                d.close(); self.s('226 done')
            elif c == 'RETR':
                p = self.real(a)
                if not os.path.isfile(p): self.s('550 no file'); continue
                self.s('150 go'); d = self.data(); f = open(p, 'rb'); f.seek(self.rest); self.rest = 0
                try: d.sendall(f.read())
                except OSError: pass
                d.close(); self.s('226 done')
            elif c in ('STOR', 'APPE'):
                p = self.real(a)
                if not os.path.isdir(os.path.dirname(p)): self.s('553 no dir'); continue
                self.s('150 go'); d = self.data(); m = 'ab' if c == 'APPE' else 'r+b' if self.rest else 'wb'; f = open(p, m)
                if self.rest: f.seek(self.rest); f.truncate()
                self.rest = 0
                while True:
                    b = d.recv(65536)
                    if not b: break
                    f.write(b)
                f.close(); d.close(); self.s('226 done')
            elif c in ('DELE', 'RMD', 'MKD'):
                try: {'DELE': os.remove, 'RMD': os.rmdir, 'MKD': os.mkdir}[c](self.real(a)); self.s('257 "%s"' % a if c == 'MKD' else '250 ok')
                except OSError as e: self.s('550 ' + e.strerror)
            elif c == 'RNFR': self.rn = self.real(a); self.s('350 ok')
            elif c == 'RNTO': os.rename(self.rn, self.real(a)); self.s('250 ok')
            else: self.s('502 no')
X = None
if len(sys.argv) > 5: X = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); X.load_cert_chain(sys.argv[4], sys.argv[5])
OLD = os.environ.get('FTP_TLS')      # one version, and data connections only with the session of the control connection
if OLD: X.minimum_version = X.maximum_version = ssl.TLSVersion[OLD]; X.set_ciphers('ALL:@SECLEVEL=0'); socketserver.BaseServer.handle_error = lambda *_: None
socketserver.ThreadingTCPServer.allow_reuse_address = True
S = socketserver.ThreadingTCPServer(('127.0.0.1', int(sys.argv[1])), F); S.daemon_threads = True; S.serve_forever()
