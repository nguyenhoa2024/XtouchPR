-- lua-openssl 0.11.1 on OpenSSL 1.1.1w (third_party/lua-openssl): every function of the original's module, and one way through each part. Nothing to do in a build without OpenSSL.
local o = require 'openssl' if o.version() == 'XtouchPR-subset' then return end
local function eq(a, b, n) if a ~= b then error((n and n .. ': ' or '') .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function ok(v, e, c) if not v then error(tostring(e) .. ' ' .. tostring(c) .. ' ' .. o.errors(), 2) end return v, e, c end
local dir = os.getenv 'EXT_DIR' or '.'
-- names
local have = {} for k, v in pairs(o) do if type(v) == 'function' then have[k] = true elseif type(v) == 'table' then for k2, v2 in pairs(v) do if type(v2) == 'function' then have[k .. '.' .. k2] = true end end end end
if os.getenv 'OSSL_NAMES' then local n = 0 for l in io.lines(os.getenv 'OSSL_NAMES') do n = n + 1 if not have[l] then error('missing: ' .. l) end have[l] = nil end eq(n, 191) eq(next(have), nil) end
-- every cipher and digest a script can name; ways back
local K, V, P = ('0123456789abcdef'):rep(4), 'ivivivivivivivi1', 'hello world 123, thirty two bytes'
local want = {} for w in ('md4 md5 mdc2 ripemd160 sm3 sha3-256 blake2b512 blake2s256 whirlpool shake256 bf-cbc camellia-256-cbc cast5-cbc chacha20 chacha20-poly1305 des-cbc des-ede3-cbc idea-cbc rc2-cbc rc4 seed-cbc sm4-cbc aria-128-cbc aes-128-xts aes-128-ccm aes-256-ocb'):gmatch '%S+' do want[w] = true end
for _, n in ipairs(o.digest.list()) do want[n:lower()] = nil eq(#o.digest.digest(n, 'abc', true), #ok(o.digest.get(n)):digest('abc'), n) end
local tried = 0 for _, n in ipairs(o.cipher.list()) do local c = o.cipher.get(n) want[n:lower()] = nil local m = c:info().mode if m <= 5 and not n:lower():find 'hmac' then tried = tried + 1 eq(ok(o.cipher.decrypt(n, ok(o.cipher.encrypt(n, P, K, V)), K, V)), P, n) end end assert(tried > 100, tried) eq(next(want), nil)
eq(o.digest.digest('whirlpool', 'abc'), '4e2448a4c6f486bb16b6562c73b4020bf3043e3a731bce721ae1b303d97e6d4c7181eebdb6c57e277d0e34957114cbd6c797fc9d95d8b582d225292076d4eef5')
eq(o.hex(o.cipher.encrypt('camellia-128-ecb', o.hex('0123456789abcdeffedcba9876543210', false), o.hex('0123456789abcdeffedcba9876543210', false), nil, false)), '67673138549669730857065648eabe43')      -- RFC 3713
eq(o.hex(o.cipher.encrypt('sm4-ecb', o.hex('0123456789abcdeffedcba9876543210', false), o.hex('0123456789abcdeffedcba9876543210', false), nil, false)), '681edf34d206965e86b3e94f536e4246')            -- GB/T 32907
eq(o.hex(o.cipher.encrypt('seed-ecb', o.hex('000102030405060708090a0b0c0d0e0f', false), ('\0'):rep(16), nil, false)), '5ebac6e0054e166819aff1cc6d346cdb')                                             -- RFC 4269
-- keys: every kind, both directions
local rsa, ec, dsa, dh = ok(o.pkey.new('rsa', 1024)), ok(o.pkey.new('ec', 'secp256k1')), ok(o.pkey.new('dsa', 512)), ok(o.pkey.new('dh', 256))
for n, k in pairs {rsa = rsa, ec = ec, dsa = dsa} do local pub = ok(k:get_public()) eq(ok(pub:verify('text', ok(k:sign('text')))), true, n) eq(pub:verify('texd', k:sign('text')) == true, false, n) eq(ok(o.pkey.read(k:export(), true)):is_private(), true) eq(ok(o.pkey.read(pub:export())):is_private(), false) end
for _, p in ipairs {'pkcs1', 'oaep'} do eq(ok(rsa:decrypt(ok(rsa:encrypt('secret', p)), p)), 'secret', p) end
local mate = ok(o.pkey.new('ec', 'secp256k1')) eq(ok(ec:derive(mate)), ok(mate:derive(ec)))
do local x = ok(ok(o.pkey.ctx_new 'ED25519'):keygen()) local c = ok(o.digest.signInit(nil, x)) local s = ok(c:sign 'text') eq(#s, 64) eq(ok(ok(o.digest.verifyInit(nil, x)):verify(s, 'text')), true) end
local buf, keys, iv = ok(o.pkey.seal({rsa}, 'letter', 'aes-128-cbc')) eq(ok(rsa:open(buf, keys[1], iv, 'aes-128-cbc')), 'letter')
do local a, b = ok(ok(o.pkey.ctx_new 'X25519'):keygen()), ok(ok(o.pkey.ctx_new 'X25519'):keygen()) eq(ok(a:derive(b)), ok(b:derive(a))) end
do local x = ok(o.digest.signInit('sha256', rsa)) x:update('te') x:signUpdate('xt') local s = ok(x:signFinal()) local v = ok(o.digest.verifyInit('sha256', rsa:get_public())) v:verifyUpdate('text') eq(ok(v:verifyFinal(s)), true) eq(s, rsa:sign('text')) end
-- kdf: RFC 6070
eq(o.hex((ok(o.kdf.derive('password', 'salt', 'sha1', 2, 20)))), 'ea6c014dc72d6f8ccd1ed92ace1d41f0d8de8957')
-- asn1
eq(o.asn1.new_object('CN'):ln(), 'commonName') eq(o.asn1.txt2nid 'sha256', 672) eq(o.asn1.new_integer(5):bn():tonumber(), 5) eq(ok(o.asn1.new_integer(300)):i2d(), '\2\2\1\44') eq(o.asn1.new_string('abc', o.asn1.UTF8STRING):data(), 'abc') eq(o.asn1.new_utctime(0):toprint(), 'Jan  1 00:00:00 1970 GMT')
do local tag, class, _, _, start, stop = o.asn1.get_object(o.hex('30060201050201ff', false):sub(1, 8)) assert(tag) end
-- bio: memory, a pair, filters, a file
local m = ok(o.bio.mem 'line 1\nline 2\n') eq(m:gets(100), 'line 1\n') eq(m:read(), 'line 2\n') m:write 'x' eq(m:get_mem(), 'x') m:close() assert(not pcall(m.read, m) and not pcall(m.write, m, 'x') and tostring(m)) m:close()
do local a, b = o.bio.pair() a:write 'there' b:write 'back' eq(b:read(), 'there') eq(a:read(), 'back') end
do local s, f = o.bio.mem(), ok(o.bio.filter 'base64') f:push(s) f:write 'hello world' f:flush() eq(s:get_mem(), 'aGVsbG8gd29ybGQ=\n') assert(not pcall(s.push, s, f)) f:close(true) eq(s:get_mem(), 'aGVsbG8gd29ybGQ=\n') end
do local s, f = o.bio.mem(), ok(o.bio.filter('md', 'sha1')) f:push(s) f:write 'abc' eq(s:get_mem(), 'abc') end
-- a short key and IV of the cipher filter are filled with zeros, one that is too long is cut
do local function through(k, v) local s, f = o.bio.mem(), ok(o.bio.filter('cipher', 'aes-256-cbc', k, v, true)) f:push(s) f:write 'abc' f:flush() return s:get_mem() end
  local want = o.cipher.encrypt('aes-256-cbc', 'abc', 'k', 'v') eq(#want, 16) eq(through('k', 'v'), want) eq(through('k' .. ('\0'):rep(31), 'v' .. ('\0'):rep(15)), want) eq(through('k' .. ('\0'):rep(200), 'v' .. ('\0'):rep(200)), want) end
do local name = dir .. '/bio.txt' local f = ok(o.bio.file(name, 'w')) f:write 'to a file' f:close() f = ok(o.bio.file(name)) eq(f:read(100), 'to a file') f:close() local v, e = o.bio.file(dir .. '/nothing/here') eq(v, nil) eq(e, 'No such file or directory') o.clear_error()
  if os.getenv 'MOC_STUB_DATA' then local g = ok(o.bio.file('/var/mobile/Media/1ferver/bio2.txt', 'w')) g:write 'mapped' g:close() local h = assert(io.open('/var/mobile/Media/1ferver/bio2.txt')) eq(h:read 'a', 'mapped') h:close() eq(o.base64((ok(o.bio.file '/var/mobile/Media/1ferver/bio2.txt'))), 'bWFwcGVk') end end
-- certificates: an authority, one signed by it, a list of revoked ones
local ext, name = o.x509.extension, o.x509.name
local ca = ok(o.x509.new(1, ok(o.x509.req.new(name.new {{CN = 'Test CA'}, {O = 'Org'}}, rsa)))) ca:extensions {ext.new_extension {object = 'basicConstraints', value = 'CA:true', critical = true}, ext.new_extension {object = 'keyUsage', value = 'keyCertSign,cRLSign'}} ok(ca:validat(os.time() - 60, os.time() + 86400)) ok(ca:sign(rsa, ca))
local function issue(cn, key, use) local c = ok(o.x509.new(77, ok(o.x509.req.new(name.new {{CN = cn}}, key)))) ok(c:validat(os.time() - 60, os.time() + 86400)) c:extensions {ext.new_extension {object = 'subjectAltName', value = 'DNS:' .. cn}, ext.new_extension {object = 'extendedKeyUsage', value = use, critical = use == 'timeStamping' or nil}} ok(c:sign(rsa, ca)) return c end
local key = ok(o.pkey.new('rsa', 1024)) local cert = issue('host.test', key, 'serverAuth,emailProtection') local store = ok(o.x509.store.new {ca})
eq(ok(o.x509.read(cert:export())):export 'der', cert:export 'der') eq(cert:serial(), '4D') eq(cert:check(key), true) eq((cert:check(store)), true) eq(cert:check_host 'host.test', true) eq(cert:check_host 'other.test', false) eq((ca:check(ok(o.x509.store.new {cert}))), false) eq(ca:serial(300) == true and ca:serial(false):tonumber(), 300) ok(ca:sign(rsa, ca))
do local l = ok(o.x509.crl.new()) l:issuer(ca:issuer()) l:version(1) l:lastUpdate(os.time() - 60) l:nextUpdate(os.time() + 86400) ok(l:add('4D', os.time())) ok(l:sign(rsa, ca)) l = ok(o.x509.crl.read(l:export())) eq(l:count(), 1) eq(l:verify(ca), true) end
-- cms, pkcs7, pkcs12
local skcert, to = {cert}, {cert, key = K:sub(1, 16), keyid = 'id', password = 'pw'} local c1 = ok(o.cms.encrypt('for one', to, 'aes-128-cbc'))
eq(ok(o.cms.decrypt(c1, key, cert)), 'for one') eq(ok(o.cms.decrypt(ok(o.cms.read(c1:export(), 'smime')), key, cert, nil, 0, to)), 'for one')
eq(ok(o.cms.verify(ok(o.cms.read(ok(o.cms.sign(cert, key, 'signed', {})):export(), 'smime')), skcert, store)), 'signed') eq(ok(o.cms.uncompress(ok(o.cms.compress(('ab'):rep(500))))), ('ab'):rep(500))
eq(ok(o.cms.EncryptedData_decrypt(ok(o.cms.EncryptedData_encrypt('data', K:sub(1, 16), 'aes-128-cbc')), K:sub(1, 16))), 'data') eq(ok(o.cms.digest_verify(ok(o.cms.digest_create('data', 'sha256')))), 'data') eq(o.cms.new():content(), nil)
eq(ok(o.pkcs7.decrypt(ok(o.pkcs7.encrypt('for one', skcert)), cert, key)), 'for one') eq(ok(ok(o.pkcs7.sign('signed', cert, key)):verify(skcert, store)), 'signed')
do local t = ok(o.pkcs12.read(ok(o.pkcs12.export(cert, key, 'pass', 'friend', {ca})), 'pass')) eq(t.cert:export(), cert:export()) eq(t.pkey:export(), key:export()) eq((o.pkcs12.read(o.pkcs12.export(cert, key, 'pass'), 'wrong')), nil) o.clear_error() end
-- messages with a part left out: refused, not the end of the application (third_party/openssl/patches)
do local function len(n) return n < 128 and string.char(n) or string.pack('>BI2', 0x82, n) end
  local function parts(d) local t, i = {}, 1 while i <= #d do local n, j = d:byte(i + 1), i + 2 if n > 128 then n, j = string.unpack('>I' .. n - 128, d, j) end t[#t + 1] = {d:sub(i, i), d:sub(j, j + n - 1)} i = j + n end return t end
  local function without(d, way) local t, r = parts(d), {} for i, x in ipairs(t) do if x[1] == way:sub(1, 1) then if #way == 1 then table.remove(t, i) else x[2] = without(x[2], way:sub(2)) end break end end for _, x in ipairs(t) do r[#r + 1] = x[1] .. len(#x[2]) .. x[2] end return table.concat(r) end
  local with = {cert, key = K:sub(1, 16), keyid = 'id', password = 'pw'} local d = ok(o.cms.encrypt('secret', with, 'aes-128-cbc')):export(nil, 0, 'der') eq(ok(o.cms.decrypt(ok(o.cms.read(d, 'der')), key, cert, nil, 0, with)), 'secret')
  local cut = without(d, '\x30\xa0\x30\x31\xa3\xa0') eq(#cut < #d, true) local bad = o.cms.read(cut, 'der') eq(bad and o.cms.decrypt(bad, key, cert, nil, 0, with) or nil, nil)      -- how the key is made from the password
  for _, h in ipairs {'3010020103300b06092a864886f70d010701', '3010020103300b06092a864886f70d010706', '3010020103300b06092a864886f70d010702'} do eq((o.pkcs12.read((h:gsub('..', function(x) return string.char(tonumber(x, 16)) end)), 'pass')), nil) end o.clear_error() end
-- ocsp, ts, srp, dh
do local q = ok(o.ocsp.request_new()) ok(q:add(ok(o.ocsp.certid_new(cert, ca)))) eq(#ok(o.ocsp.request_read(q:export(false), false)):parse() >= 0, true) local b = o.ocsp.basicresp_new() eq(type(b:info()), 'table') end
do local tkey = ok(o.pkey.new('rsa', 1024)) local tcert, policy = issue('time.test', tkey, 'timeStamping'), o.asn1.new_object '1.2.3.4.100' local q = ok(o.ts.req_new()) ok(q:msg_imprint(o.ts.ts_msg_imprint_new(o.digest.digest('sha256', 'dated', true), 'sha256'))) ok(q:cert_req(true))
  local x = ok(o.ts.resp_ctx_new(tcert, tkey, policy)) ok(x:md {'sha256'}) local r = ok(x:sign(q:export())) eq(r:status_info().status:tonumber(), 0) local v = ok(q:to_verify_ctx()) v:store(store) eq(ok(v:verify(r)), true) end
do local g = ok(o.srp.get_default_gN '1024') local salt, v = g:create_verifier('user', 'pw') local B, b = g:calc_b(v) local A, a = g:calc_a() local u = g:calc_u(A, B) eq(g:calc_client_key(B, g:calc_x(salt, 'user', 'pw'), a, u) == g:calc_server_key(A, v, u, b), true) end
do local p = ok(o.dh.generate_parameters(256)) local a = ok(p:generate_key()) assert(a:parse().pub_key) end
-- TLS over a pair of BIOs, with a certificate, a name and a session
local srv, cli = ok(o.ssl.ctx_new 'TLS'), ok(o.ssl.ctx_new 'TLS') ok(srv:use(key, cert)) srv:verify_mode(o.ssl.none) cli:cert_store(store) cli:verify_mode(o.ssl.peer)
local function pair_(c, s) local x, y = o.bio.pair(1 << 15) local a, b = ok(c:ssl(x, x, false)), ok(s:ssl(y, y, true)) a:set('hostname', 'host.test') for _ = 1, 10 do local p, q = a:handshake(), b:handshake() if p and q then break end end return a, b end
do local a, b = pair_(cli, srv) eq(a:get 'verify_result', 0) eq(b:get 'hostname', 'host.test') eq(a:get 'version', 'TLSv1.3') ok(a:write 'to the server') eq(b:read(), 'to the server') ok(b:write(('z'):rep(5000))) eq(a:read(8000), ('z'):rep(5000)) eq((a:peer()):export(), cert:export()) assert(a:session()) a:shutdown() b:shutdown() end
do local c = ok(o.ssl.ctx_new 'TLS') c:verify_mode(o.ssl.peer) local a = pair_(c, srv) eq(a:get 'verify_result', 20) o.clear_error() end                                                        -- an authority the client does not know
do local s = ok(o.ssl.ctx_new('TLS', 'ECDHE-RSA-AES128-GCM-SHA256')) s:options(0x20000000) ok(s:use(key, cert)) s:verify_mode(o.ssl.none) local a, b = pair_(cli, s) eq(a:current_cipher().name, 'ECDHE-RSA-AES128-GCM-SHA256') ok(a:write 'x') eq(b:read(), 'x')
  local kept = ok(a:session()) local again = ok(o.ssl.session_read(kept:export())) eq(again:id(), kept:id(), 'session_read') eq(again:timeout(), kept:timeout(), 'session_read') eq(again:export(), kept:export(), 'session_read') local none = o.ssl.session_read 'no session' eq(none, nil, 'session_read of a text that is none') o.clear_error() end
-- mistakes are errors, not the end of the application
local gone = o.digest.new 'sha1' gone:close() for _, f in ipairs {'update', 'final', 'info', 'reset', 'close'} do local good, e = pcall(gone[f], gone, 'x') if f ~= 'close' then assert(not good and e:find('Already closed', 1, true), f) end end
eq((o.cipher.new('aes-128-cbc', true):update 'x'), nil) eq((o.cipher.new('aes-128-cbc', true):final()), nil) assert(not pcall(function() return o.bn.number(3) ^ o.bn.number('9999999999') end)) eq((o.cipher.new('aes-128-cbc', true, 'k', 'v'):update('aad', true)), nil) eq((cli:ssl(o.bio.mem(), o.bio.mem()):read()) or nil, nil)
eq((function() local c = o.cipher.encrypt_new 'aes-128-gcm' ok(c:ctrl(o.cipher.EVP_CTRL_GCM_SET_IVLEN, 60)) ok(c:init('k', ('i'):rep(60))) return #c:update 'abc' end)(), 3)
o.clear_error() collectgarbage() collectgarbage() eq(o.errors(), '')
