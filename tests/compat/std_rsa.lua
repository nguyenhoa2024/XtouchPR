-- minirsa against the openssl program, with keys made here and thrown away. Without that program nothing is checked and the log says so.
if select(3, os.run('openssl version')) ~= 0 then sys.log('minirsa: SKIPPED, no openssl program') return end
local T, r, n = file.currentdir() .. '/rsa/', require 'minirsa', 0 file.mkdir_p(T)
local function ok(c, m) n = n + 1 if not c then error(m or 'check ' .. n, 2) end end
local function run(c) ok(os.run('cd "' .. T .. '" && ' .. c), c) end
for _, b in ipairs { '1024', '2048' } do
  run(('openssl genrsa -out k %s && openssl rsa -in k -pubout -out k.pub && openssl rsa -in k -traditional -out k.p1 && openssl rsa -in k -RSAPublicKey_out -out k.pub1 && openssl rsa -in k -outform DER -out k.der'):format(b))
  local R = function(x) return assert(file.reads(T .. x)) end
  for _, priv in ipairs { 'k', 'k.p1', 'k.der' } do for _, pub in ipairs { 'k.pub', 'k.pub1' } do
    ok(r.private_decrypt(assert(r.public_encrypt('hello', R(pub))), R(priv)) == 'hello') ok(r.public_decrypt(assert(r.private_encrypt('xin chào', R(priv))), R(pub)) == 'xin chào')
    local s = assert(r.private_sign('data', R(priv))) ok(r.public_verify('data', R(pub), s) == true) ok(r.public_verify('datb', R(pub), s) == false) end end
  -- what is signed is the digest the script gives, as it is
  file.writes(T .. 'd', 'data') for _, h in ipairs { 'sha1', 'sha256', 'sha512', 'md5' } do
    local digest = utils.hex_decode(utils[h]('data')) file.writes(T .. 's', r.private_sign(digest, R 'k', h)) run('openssl dgst -' .. h .. ' -verify k.pub -signature s d') run('openssl dgst -' .. h .. ' -sign k -out s2 d') ok(r.public_verify(digest, R 'k.pub', R 's2', h) == true)
  end
  -- answers of the original to keys of this kind: the digest goes into the signature as it is, and the first error of OpenSSL is the reason
  local K, U = R 'k', R 'k.pub' local function why(want, f, ...) local v, e = f(...) ok(not v and e == want, tostring(e) .. ' ~= ' .. want) end local function raises(want, f, ...) local fine, e = pcall(f, ...) ok(not fine and e == want, tostring(e) .. ' ~= ' .. want) end
  for h, x in next, { sha1 = '3012300906052b0e03021a0500040568656c6c6f', sha224 = '3016300d06096086480165030402040500040568656c6c6f', sha256 = '3016300d06096086480165030402010500040568656c6c6f', sha384 = '3016300d06096086480165030402020500040568656c6c6f',
    sha512 = '3016300d06096086480165030402030500040568656c6c6f', md5 = '3015300c06082a864886f70d02050500040568656c6c6f', ripemd160 = '3012300906052b240302010500040568656c6c6f' } do ok(string.to_hex(r.public_decrypt(r.private_sign('hello', K, h), U)) == x, h) end
  local s = r.private_sign('hello', K) ok(s == r.private_sign('hello', K, 'sha1') and select('#', r.private_sign('hello', K)) == 1 and select('#', r.public_verify('hello', U, s)) == 1)
  why('error:04091068:rsa routines:int_rsa_verify:bad signature', r.public_verify, 'hellO', U, s) why('error:04091068:rsa routines:int_rsa_verify:bad signature', r.public_verify, 'hello', U, s, 'sha256') why('error:04091077:rsa routines:int_rsa_verify:wrong signature length', r.public_verify, 'hello', U, 'x')
  why('error:0909006C:PEM routines:get_name:no start line', r.private_sign, 'hello', 'nokey') why('error:0909006C:PEM routines:get_name:no start line', r.private_sign, 'hello', U) why('error:04075070:rsa routines:RSA_sign:digest too big for rsa key', r.private_sign, ('x'):rep(500), K)
  why('error:0406D06E:rsa routines:RSA_padding_add_PKCS1_type_2:data too large for key size', r.public_encrypt, ('x'):rep(300), U) why('error:0406C06E:rsa routines:RSA_padding_add_PKCS1_type_1:data too large for key size', r.private_encrypt, ('x'):rep(300), K)
  why('error:0407109F:rsa routines:RSA_padding_check_PKCS1_type_2:pkcs decoding error', r.private_decrypt, ('z'):rep(tonumber(b) // 8), K)
  raises("bad argument #3 to 'minirsa.private_sign' (invalid option 'SHA1')", r.private_sign, 'hello', K, 'SHA1') raises("bad argument #4 to 'minirsa.public_verify' (string expected, got table)", r.public_verify, 'hello', U, s, {}) raises("bad argument #1 to 'minirsa.public_encrypt' (string expected, got no value)", r.public_encrypt)
  file.writes(T .. 'e', r.public_encrypt('bí mật', R 'k.pub')) ok(select(4, os.run('openssl pkeyutl -decrypt -inkey "' .. T .. 'k" -in "' .. T .. 'e"')) == 'bí mật')
  ok(r.public_encrypt(('x'):rep(tonumber(b) // 8 - 10), R 'k.pub') == nil) ok(r.private_encrypt('a', R 'k.pub') == nil) ok(r.private_encrypt('a', 'rác') == nil) ok(r.private_decrypt('short', R 'k') == nil)
end
file.remove(T) sys.log('minirsa: ' .. n .. ' checks against openssl')
