# Sinh ca NGẪU NHIÊN (hạt giống cố định) cho openssl.cipher/digest/hmac của Lua/extlibs, kết quả mong đợi do bên thứ ba tính:
# băm/HMAC bằng hashlib/hmac; AES bằng gói `cryptography` của Python nếu có (kể cả GCM), không thì bằng lệnh `openssl enc` (không GCM).
# Dùng: python3 -I tests/extlibs_diff.py > <tệp.lua>   (chạy bằng tests/extlibs.c)
import hashlib, hmac, random, subprocess, sys
try:
    from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
except ImportError:
    Cipher = None
R = random.Random(20261222)
def rb(n): return bytes(R.randrange(256) for _ in range(n))
def q(b): return "x'" + b.hex() + "'"
def aes(mode, key, iv, data):
    if mode in ("ecb", "cbc"):
        k = 16 - len(data) % 16; padded = data + bytes([k]) * k
    else: padded = data
    if Cipher:
        m = {"ecb": lambda: modes.ECB(), "cbc": lambda: modes.CBC(iv), "ctr": lambda: modes.CTR(iv), "cfb": lambda: modes.CFB(iv), "ofb": lambda: modes.OFB(iv)}[mode]()
        e = Cipher(algorithms.AES(key), m).encryptor(); return e.update(padded) + e.finalize()
    a = ["openssl", "enc", "-aes-%d-%s" % (len(key) * 8, mode), "-K", key.hex(), "-nopad"] + (["-iv", iv.hex()] if mode != "ecb" else [])
    return subprocess.run(a, input=padded, stdout=subprocess.PIPE, check=True).stdout
out = ["local o = require('openssl') local function x(h) return o.hex(h, false) end local n = 0",
       "local function split(f, s, k) local t = {} for i = 1, #s, k do t[#t + 1] = f(s:sub(i, i + k - 1)) end return table.concat(t) end"]
for i in range(120):
    mode = R.choice(["ecb", "cbc", "ctr", "cfb", "ofb"]); key = rb(R.choice([16, 24, 32])); iv = rb(16); data = rb(R.randrange(0, 130)); alg = "aes-%d-%s" % (len(key) * 8, mode)
    c = aes(mode, key, iv, data)
    out.append("do local k, v, p, c = %s, %s, %s, %s local a = '%s' assert(o.cipher.encrypt(a, p, k, v) == c and o.cipher.decrypt(a, c, k, v) == p, a .. #p)"
               " local e, d = o.cipher.encrypt_new(a, k, v), o.cipher.decrypt_new(a, k, v) assert(split(function(s) return e:update(s) end, p, %d) .. e:final() == c) assert(split(function(s) return d:update(s) end, c, %d) .. d:final() == p) n = n + 1 end"
               % (q(key), q(iv), q(data), q(c), alg, R.randrange(1, 40), R.randrange(1, 40)))
for i in range(60 if Cipher else 0):
    key = rb(R.choice([16, 24, 32])); iv = rb(R.choice([12, 12, R.randrange(8, 64)])); aad = rb(R.randrange(0, 60)); data = rb(R.randrange(0, 130))
    e = Cipher(algorithms.AES(key), modes.GCM(iv)).encryptor(); e.authenticate_additional_data(aad); c = e.update(data) + e.finalize()
    out.append("do local k, v, a, p, c, t = %s, %s, %s, %s, %s, %s local e = o.cipher.get('aes-%d-gcm'):encrypt_new() e:ctrl(9, #v) e:init(k, v) split(function(s) return e:update(s, true) end, a, %d)"
               " assert(split(function(s) return e:update(s) end, p, %d) .. e:final() == c and e:ctrl(16, 16) == t, %d) n = n + 1 end" % (q(key), q(iv), q(aad), q(data), q(c), q(e.tag), len(key) * 8, R.randrange(1, 40), R.randrange(1, 40), i))
for i in range(120):
    name = R.choice(["md5", "sha1", "sha224", "sha256", "sha384", "sha512"]); data = rb(R.randrange(0, 300)); key = rb(R.randrange(0, 200))
    out.append("do local p, k = %s, %s local h, m = o.digest.new('%s'), o.hmac.new('%s', k) split(function(s) h:update(s) m:update(s) return '' end, p, %d) assert(h:final() == '%s' and m:final() == '%s', '%s' .. #p) n = n + 1 end"
               % (q(data), q(key), name, name, R.randrange(1, 150), hashlib.new(name, data).hexdigest(), hmac.new(key, data, name).hexdigest(), name))
# Lua/extlibs/ciphers.c against the command line of OpenSSL (old algorithms: its "legacy" provider); left out where the command does not know them.
def ossl(*a, data):
    r = subprocess.run(["openssl", *a, "-provider", "legacy", "-provider", "default"], input=data, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL); return r.stdout if r.returncode == 0 else None
OLD = {"des-ecb": (8, 0), "des-cbc": (8, 8), "des-cfb": (8, 8), "des-ofb": (8, 8), "des-cfb8": (8, 8), "des-ede": (16, 0), "des-ede-cbc": (16, 8), "des-ede3": (24, 0), "des-ede3-cbc": (24, 8), "des-ede3-cfb": (24, 8), "des-ede3-ofb": (24, 8), "des-ede3-cfb8": (24, 8),
       "sm4-ecb": (16, 0), "sm4-cbc": (16, 16), "sm4-ctr": (16, 16), "sm4-cfb": (16, 16), "sm4-ofb": (16, 16), "rc4": (16, 0), "chacha20": (32, 16), "aes-128-cfb8": (16, 16), "aes-256-cfb8": (32, 16)}
for alg, (kn, vn) in OLD.items():
    for n in (0, 1, 7, 8, 15, 16, 17, 64, 65, 200, 1030):
        key, iv, data = rb(kn), rb(vn), rb(n); c = ossl("enc", "-" + alg, "-K", key.hex(), *(["-iv", iv.hex()] if vn else []), data=data)
        if c is None: continue
        out.append("do local k, v, p, c = %s, %s, %s, %s local a = '%s' assert(o.cipher.encrypt(a, p, k, v) == c, a .. #p) assert(o.cipher.decrypt(a, c, k, v) == p, a .. #p) local e = o.cipher.encrypt_new(a, k, v) assert(split(function(s) return e:update(s) end, p, %d) .. e:final() == c) n = n + 1 end"
                   % (q(key), q(iv), q(data), q(c), alg, R.randrange(1, 40)))
for alg in ("md4", "ripemd160", "sm3", "sha3-224", "sha3-256", "sha3-384", "sha3-512"):
    for n in (0, 1, 55, 56, 63, 64, 71, 72, 103, 104, 135, 136, 143, 144, 145, 1000):
        data = rb(n); h = ossl("dgst", "-" + alg, "-binary", data=data)
        if h is None: continue
        out.append("do local p = %s local h = o.digest.new('%s') split(function(s) h:update(s) return '' end, p, %d) assert(h:final() == '%s' and o.digest.digest('%s', p) == '%s', '%s' .. #p) n = n + 1 end" % (q(data), alg, R.randrange(1, 90), h.hex(), alg, h.hex(), alg))
out.append("assert(n == %d)" % (len(out) - 2))
sys.stdout.write("\n".join(out) + "\n")
