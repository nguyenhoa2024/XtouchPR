# The other side for tests/compat_net/lcurl_auth.lua: authd.py PORT FOLDER LMV1 NTV1. Loopback only. The answers to the logins are checked, not only taken.
# PORT: HTTP/1.1 with NTLM (/v2/…, /v1/…: with and without target information; a login is good for its connection), also as a proxy. +1: SMB 1 with one share "share" = FOLDER. +2: SMTP with AUTH NTLM.
# +3: SFTP with password or questions (only where python3 has paramiko). User "user", domain "DOMAIN", password "SecREt01"; LMV1, NTV1: its two NTLMv1 answers to the challenge below, computed by the caller.
import sys, os, socketserver, threading, base64, hashlib, hmac, struct
P, ROOT, LMV1, NTV1 = int(sys.argv[1]), sys.argv[2], bytes.fromhex(sys.argv[3]), bytes.fromhex(sys.argv[4])
NTHASH, CH = bytes.fromhex('cd06ca7c7e10c99b1d33b7485a2ed808'), bytes.fromhex('0123456789abcdef')
def u(s): return s.encode('utf-16le')
def type2(v2):
    info = struct.pack('<HH', 2, 12) + u('DOMAIN') + struct.pack('<HH', 1, 12) + u('SERVER') + b'\0' * 4 if v2 else b''; name = u('DOMAIN')
    return b'NTLMSSP\0' + struct.pack('<IHHII', 2, len(name), len(name), 48, 0x00000201 | (0x00880000 if v2 else 0)) + CH + b'\0' * 8 + struct.pack('<HHI', len(info), len(info), 48 + len(name)) + name + info
def good(m, v2):
    f = lambda at: (lambda n, _, o: m[o:o + n])(*struct.unpack_from('<HHI', m, at))
    lm, nt, dom, user, flags = f(12), f(20), f(28), f(36), struct.unpack_from('<I', m, 60)[0]
    dec = (lambda b: b.decode('utf-16le')) if flags & 1 else (lambda b: b.decode('latin1'))
    if dec(user) != 'user' or dec(dom) not in ('DOMAIN', ''): return False
    if not v2: return nt == NTV1 and lm in (LMV1, NTV1)
    key = hmac.new(NTHASH, u('USER' + dec(dom)), 'md5').digest(); return len(nt) > 24 and hmac.new(key, CH + nt[16:], 'md5').digest() == nt[:16]
class S(socketserver.StreamRequestHandler):
    def handle(self):
        try: self.serve()
        except (OSError, EOFError, struct.error, ValueError): pass
class Http(S):
    n = 0
    def serve(self):
        Http.n += 1; me, ok = Http.n, False
        while True:
            line = self.rfile.readline().decode('latin1').split()
            if not line: return
            h = {}
            while (l := self.rfile.readline().strip()): k, _, v = l.decode('latin1').partition(':'); h[k.lower()] = v.strip()
            body = self.rfile.read(int(h.get('content-length', 0))); proxy = line[1].startswith('http://'); a = h.get('proxy-authorization' if proxy else 'authorization', ''); v2 = '/v1' not in line[1]
            code, ask, more = 200, None, ''
            if a.startswith('NTLM '):
                m = base64.b64decode(a[5:])
                if m[8] == 1: code, ask = 401, 'NTLM ' + base64.b64encode(type2(v2)).decode()
                else: ok = good(m, v2); code = 200 if ok else 401; ask = None if ok else 'NTLM'
            elif not ok: code, ask = 401, 'NTLM'
            if code == 401 and proxy: code = 407
            out = ('%s %s %d conn%d' % (line[0], line[1], len(body), me)).encode() if code == 200 else b'no'
            if ask: more = '%s: %s\r\n' % ('Proxy-Authenticate' if proxy else 'WWW-Authenticate', ask)
            self.wfile.write(('HTTP/1.1 %d X\r\n%sContent-Length: %d\r\n\r\n' % (code, more, len(out))).encode() + (b'' if line[0] == 'HEAD' else out))
class Smtp(S):
    def serve(self):
        put = lambda s: self.wfile.write(s.encode() + b'\r\n'); put('220 x')
        while (l := self.rfile.readline().decode('latin1').strip()):
            w = l.split()
            if w[0] == 'EHLO': put('250-x\r\n250 AUTH NTLM')
            elif w[0] == 'AUTH':
                if len(w) < 3: put('334 '); self.rfile.readline()
                put('334 ' + base64.b64encode(type2(True)).decode()); put('235 in' if good(base64.b64decode(self.rfile.readline()), True) else '535 no')
            elif w[0] == 'DATA':
                put('354 go'); t = b''
                while (x := self.rfile.readline()) != b'.\r\n': t += x
                open(os.path.join(ROOT, 'mail.txt'), 'wb').write(t); put('250 ok')
            elif w[0] == 'QUIT': put('221 bye'); return
            else: put('250 ok')
class Smb(S):
    def serve(self):
        files, uid, tid, nfid = {}, 0, 0, 0
        while True:
            head = self.rfile.read(4)
            if len(head) < 4: return
            m = self.rfile.read(struct.unpack('>H', head[2:])[0]); cmd = m[4]; b = m[32:]; st, w, data = 0, b'', b''
            if cmd == 0x72: w = struct.pack('<HBHHIIIIIIHB', 0, 3, 1, 1, 65535, 65535, 77, 0, 0, 0, 0, 8); data = CH + u('DOMAIN')
            elif cmd == 0x73:
                a, n = struct.unpack_from('<HH', b, 15); t = b[29:]; user, dom = t[a + n:].split(b'\0')[:2]
                if t[:a] == LMV1 and t[a:a + n] == NTV1 and user == b'user': uid = 7; w = struct.pack('<BBHH', 255, 0, 0, 0)
                else: st = 0xC000006D
            elif cmd == 0x75:
                share = b[11:].split(b'\0')[0].split(b'\\')[-1]
                if share == b'share' and uid: tid = 3; w = struct.pack('<BBHH', 255, 0, 0, 0)
                else: st = 0xC00000CC
            elif cmd == 0xA2:
                access, disp = struct.unpack_from('<I', b, 16)[0], struct.unpack_from('<I', b, 36)[0]; name = b[51:].split(b'\0')[0].decode().replace('\\', '/'); p = os.path.realpath(os.path.join(ROOT, name.lstrip('/')))
                try:
                    if not p.startswith(os.path.realpath(ROOT) + '/'): raise OSError
                    if name.endswith('secret'): st = 0x00050001
                    else:
                        nfid += 1; f = files[nfid] = open(p, 'w+b' if disp == 5 else 'rb'); s = os.fstat(f.fileno()); w = struct.pack('<BBHBHIQQQQIQQHHB', 255, 0, 0, 0, nfid, 1, 0, 0, 0, (int(s.st_mtime) + 11644473600) * 10**7, 128, s.st_size, s.st_size, 0, 0, 0)
                except OSError: st = 0xC0000034
            elif cmd == 0x2E:
                fid, lo, n = struct.unpack_from('<HIH', b, 5); f = files[fid]; f.seek(lo); data = f.read(n); w = struct.pack('<BBHHHHHH10x', 255, 0, 0, 0, 0, 0, len(data), 32 + 1 + 24 + 2)
            elif cmd == 0x2F:
                fid, lo = struct.unpack_from('<HI', b, 5); n, off = struct.unpack_from('<HH', b, 21); f = files[fid]; f.seek(lo); f.write(m[off:off + n]); w = struct.pack('<BBHHHHH', 255, 0, 0, n, 0, 0, 0)
            elif cmd == 0x04: files.pop(struct.unpack_from('<H', b, 1)[0]).close()
            elif cmd == 0x71: tid = 0
            else: st = 0xC0000002
            r = b'\xffSMB' + bytes([cmd]) + struct.pack('<IBHH8xHHHHH', st, 0x80, 1, 0, 0, tid, 1, uid, 0) + bytes([len(w) // 2]) + w + struct.pack('<H', len(data)) + data
            self.wfile.write(struct.pack('>BBH', 0, len(r) >> 16, len(r) & 65535) + r)
class T(socketserver.ThreadingTCPServer): allow_reuse_address = daemon_threads = True
for i, k in enumerate((Http, Smb, Smtp)): threading.Thread(target=T(('127.0.0.1', P + i), k).serve_forever, daemon=i > 0).start()
try: import paramiko
except Exception: paramiko = None
if paramiko:
    KEY = paramiko.RSAKey.generate(2048)
    class Who(paramiko.ServerInterface):
        def check_auth_password(self, a, b): return paramiko.AUTH_SUCCESSFUL if (a, b) == ('user', 'SecREt01') else paramiko.AUTH_FAILED
        def check_auth_interactive(self, a, s): return paramiko.InteractiveQuery('', '', ('Password: ', False)) if a == 'asked' else paramiko.AUTH_FAILED
        def check_auth_interactive_response(self, r): return paramiko.AUTH_SUCCESSFUL if list(r) == ['SecREt01'] else paramiko.AUTH_FAILED
        def get_allowed_auths(self, a): return 'keyboard-interactive' if a == 'asked' else 'password'
        def check_channel_request(self, k, i): return paramiko.OPEN_SUCCEEDED
    class Files(paramiko.SFTPServerInterface):
        def canonicalize(self, p): return os.path.normpath('/' + p)
        def stat(self, p): return self.lstat(p)
        def lstat(self, p):
            try: return paramiko.SFTPAttributes.from_stat(os.stat(ROOT + self.canonicalize(p)))
            except OSError as e: return paramiko.SFTPServer.convert_errno(e.errno)
        def open(self, p, flags, attr):
            try: f = open(ROOT + self.canonicalize(p), 'rb')
            except OSError as e: return paramiko.SFTPServer.convert_errno(e.errno)
            h = paramiko.SFTPHandle(flags); h.readfile = f; return h
    class Ssh(socketserver.BaseRequestHandler):
        def handle(self):
            t = paramiko.Transport(self.request); t.add_server_key(KEY); t.set_subsystem_handler('sftp', paramiko.SFTPServer, Files)
            try: t.start_server(server=Who()); t.join()
            except Exception: pass
    threading.Thread(target=T(('127.0.0.1', P + 3), Ssh).serve_forever, daemon=True).start()
