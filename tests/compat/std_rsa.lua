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
  file.writes(T .. 'e', r.public_encrypt('bí mật', R 'k.pub')) ok(select(4, os.run('openssl pkeyutl -decrypt -inkey "' .. T .. 'k" -in "' .. T .. 'e"')) == 'bí mật')
  ok(r.public_encrypt(('x'):rep(tonumber(b) // 8 - 10), R 'k.pub') == nil) ok(r.private_encrypt('a', R 'k.pub') == nil) ok(r.private_encrypt('a', 'rác') == nil) ok(r.private_decrypt('short', R 'k') == nil)
end
file.remove(T) sys.log('minirsa: ' .. n .. ' checks against openssl')
