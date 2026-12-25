-- openssl.pkey, rsa, bn, x509 against files made by the openssl program: see keys.sh. Lua/extlibs/openssl_pk.c, or lua-openssl (real) with MOC_OPENSSL_PREFIX.
if not os.getenv("KEYS_DIR") then print("COMPAT NET KEYS OK") return end                                        -- no openssl program
local D = os.getenv('KEYS_DIR') .. '/' local function get(n) local f = assert(io.open(D .. n, 'rb'), n) local s = f:read('a') f:close() return s end
local function eq(a, b, n) if a ~= b then error((n or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local ssl = require 'openssl' local real = ssl.version() ~= 'XtouchPR-subset' local pkey, rsa, x509, bn = ssl.pkey, ssl.rsa, ssl.x509, ssl.bn
-- reading: PKCS#8, traditional, DER, encrypted, public in both forms
local key = assert(pkey.read(get 'ca.key', true)) local pub = assert(pkey.read(get 'ca.pub')) local info = key:parse()
eq(info.type, real and 'RSA' or 'rsa') eq(info.bits, 2048) eq(info.size, 256) eq(key:is_private(), true) eq(pub:is_private(), false) eq(pkey.bits(pub), 2048)
for _, n in ipairs { 'ca.trad', 'ca.der' } do eq(assert(pkey.read(get(n), true, 'auto')):export('der'), key:export('der'), n) end
eq(assert(pkey.read(get 'ca.enc', true, 'pem', 'geheim')):export(), key:export()) local v, e, code = pkey.read(get 'ca.enc', true, 'pem', 'wrong') assert(v == nil and type(e) == 'string' and type(code) == 'number')
eq(assert(pkey.read(get 'ca.rpub', false, 'pem', 'rsa')):export(), pub:export()) assert(pkey.read('nonsense') == nil and pkey.read('nonsense', true) == nil and not pcall(pkey.read, get 'ca.pub', 1)) assert(ssl.errors() ~= '')
-- writing: what OpenSSL wrote comes out again
eq(key:export(), get 'ca.key') eq(key:export('pem', true), get 'ca.trad') eq(key:export('der'), get 'ca.der') eq(pub:export(), get 'ca.pub') eq(pub:export('pem', true), get 'ca.rpub') eq(key:get_public():export('pem'), get 'ca.pub')
-- encryption
eq(key:decrypt(get 'msg.enc'), 'hello key') eq(key:decrypt(get 'msg.oaep', 'oaep'), 'hello key') for _, p in ipairs { 'pkcs1', 'oaep' } do local c = assert(pub:encrypt('abc\0def', p)) eq(#c, 256) eq(key:decrypt(c, p), 'abc\0def') end
eq(pkey.encrypt(pub, ('x'):rep(300)), nil) eq(key:decrypt(('x'):rep(256)), nil) eq(pub:decrypt(get 'msg.enc'), nil) assert(not pcall(pub.encrypt, pub, 'x', 'wrong')) local raw = ('\0'):rep(255) .. '\5' eq(key:decrypt(pub:encrypt(raw, 'no'), 'no'), raw)
-- signatures
eq(key:sign('hello key'), get 'msg.sig') eq(key:sign('hello key', 'sha256'), get 'msg.sig') eq(pub:verify('hello key', get 'msg.sig'), true) eq(pub:verify('hello kez', get 'msg.sig'), nil) eq(pub:verify('hello key', get 'msg.sig', 'sha1'), nil) eq(pub:verify('hello key', key:sign('hello key', 'md5'), 'md5'), true) eq((pub:sign('x')), nil)
local ec = assert(pkey.read(get 'srv.key', true)) eq(ec:parse().type, real and 'EC' or 'ec') eq(ec:parse().bits, 256) eq(ec:parse().size, 72) eq(ec:export(), get 'srv.key') eq(ec:get_public():verify('hello key', get 'msg.ecsig', 'sha1'), true) eq(ec:verify('x', ec:sign('x')), true) eq(ec:verify('y', ec:sign('x')), nil) assert(not pcall(ec.encrypt, ec, 'x'))
-- rsa: both directions, the digest itself is signed
local r = rsa.read(get 'ca.der') eq(r:size(), 256) eq(r:isprivate(), true) local p = info.rsa:parse() eq(p.bits, 2048) eq(p.e:tostring(), '65537') eq(p.p * p.q == p.n, true) eq((p.e * p.d):sub(1):gcd(p.p - 1) == p.p - 1, true)
local s = r:encrypt('token') eq(rsa.read(r:export(false), false):decrypt(s), 'token') eq(r:decrypt(rsa.read(r:export(false), false):encrypt('back')), 'back') local h = ssl.digest.digest('sha256', 'hello key', true) eq(r:sign(h, 'sha256'), get 'msg.sig') eq(r:verify(h, get 'msg.sig', 'sha256'), true) eq((r:sign('short')) == nil, not real)
-- keys from numbers and new ones
eq(assert(pkey.new { alg = 'rsa', n = p.n, e = p.e }):export(), get 'ca.pub') eq(assert(pkey.new { alg = 'rsa', n = p.n, e = 65537 }):export(), get 'ca.pub')
if real then eq(assert(pkey.new { alg = 'rsa', n = p.n:tostring(), e = 'X10001', d = p.d }):decrypt(get 'msg.enc'), 'hello key') eq(assert(pkey.new { alg = 'rsa', n = p.n, e = p.e, d = p.d, p = p.p, q = p.q, dmp1 = p.dmp1, dmq1 = p.dmq1, iqmp = p.iqmp }):export(), get 'ca.key')      -- numbers as text, all parts of the key
else eq(assert(pkey.new { alg = 'rsa', n = p.n:totext(), e = '\1\0\1', d = p.d }):decrypt(get 'msg.enc'), 'hello key') eq(assert(pkey.new { alg = 'rsa', n = p.n, e = p.e, d = p.d, p = p.p, q = p.q }):export(), get 'ca.key') eq((pkey.new { alg = 'rsa', n = p.n + 1, e = p.e, d = p.d }), nil) end
local fresh = assert(pkey.new('rsa', 1024)) eq(fresh:parse().bits, 1024) eq(fresh:decrypt(fresh:get_public():encrypt('q')), 'q') local curve = assert(pkey.new('ec', 'secp384r1')) eq(curve:parse().bits, 384) eq(pkey.read(curve:export(), true):verify('m', curve:sign('m', 'sha384'), 'sha384'), true)
assert(pkey.read(curve:export('pem', true), true)) assert(pcall(pkey.new, 'dsa', 512) == real) assert(not pcall(pkey.new, 'ec', 'nocurve')) assert(not pcall(function() return key:derive() end)) eq(tostring(key):match('^[%w_.]+'), 'openssl.evp_pkey')
-- bn
local a = bn.number('123456789012345678901234567890') eq(tostring(a * 10), '1234567890123456789012345678900') eq(tostring(a % 97), tostring(bn.mod(a, 97))) eq(bn.tohex(255), 'FF') eq(bn.number('XFF'):tonumber(), 255) eq(tostring(bn.number(2) ^ 100), '1267650600228229401496703205376') eq(bn.powmod(4, 13, 497):tonumber(), 445)
eq(tostring(-a), '-123456789012345678901234567890') eq((-a):isneg(), true) assert(a > 5 and bn.number(5) == bn.number('5') and bn.number(3) <= bn.number(3)) eq(bn.invmod(3, 11):tonumber(), 4) eq(bn.text('\1\0'):tonumber(), 256) eq(bn.number(-7):rmod(5):tonumber(), 3) eq(tostring(bn.number(-7) % 5), '-2') eq(bn.isprime(97), true) eq(bn.isprime(91), false) eq(bn.aprime(64):bits(), 64)
local q, m = bn.divmod(17, 5) eq(q:tonumber(), 3) eq(m:tonumber(), 2) if not real then eq((bn.div(1, 0)), nil) assert(not pcall(bn.number, 'abc')) eq(bn.number(1) << 70 >> 69 == bn.number(2), true) end
-- certificates
local c, ca, other = assert(x509.read(get 'srv.pem')), assert(x509.read(get 'ca.pem')), assert(x509.read(get 'other.pem')) local text = get 'srv.info' local t = c:parse()
eq(real and c:serial() or c:serial():tohex(), text:match('serial=(%x+)')) eq(c:notbefore():toprint(), text:match('notBefore=([^\n]+)')) eq(c:notafter():toprint(), text:match('notAfter=([^\n]+)')) eq(ssl.hex(c:digest('sha256')):upper(), (text:match('Fingerprint=([%x:]+)'):gsub(':', '')))
eq(c:subject():oneline(), '/CN=localhost') eq(c:issuer():get_text('O'), 'Org') eq(t.ca, false) eq(ca:parse().ca, true) eq(t.version, 2) if not real then eq(table.concat(t.subject_alt_name, ', '), 'DNS:localhost, DNS:*.example.test, IP Address:127.0.0.1') end eq(c:export(), get 'srv.pem') eq(x509.read(c:export('der')):export(), get 'srv.pem') eq((x509.read('x')), nil)
local now, from, to = c:validat() eq(now, true) assert(to:get() - from:get() == 3650 * 86400, to:get() - from:get()) assert(math.abs(from:get() - os.time()) < 20 * 365 * 86400) eq((c:validat(0)), false)
eq(c:check(ec), true) eq(c:check(key), false) eq(c:pubkey():verify('hello key', get 'msg.ecsig', 'sha1'), true) local good, why = c:check(x509.store.new { ca }) eq(good, true) eq(why, 0) good, why = c:check(x509.store.new { other }) eq(good, false) eq(why, 20)
eq(c:check_host('localhost'), true) eq(c:check_host('a.example.test'), true) eq(c:check_host('example.org'), false) eq(c:check_ip_asc('127.0.0.1'), true)
for i = 1, 200 do pkey.read(get 'ca.pub') x509.read(get 'ca.pem') bn.powmod(3, i, 1009) end collectgarbage()
print('COMPAT NET KEYS OK')
