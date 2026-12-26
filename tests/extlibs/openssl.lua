-- openssl: vectơ NIST SP 800-38A (ECB/CBC/CFB128/OFB/CTR), đặc tả GCM của McGrew–Viega (ca 1–6, 10, 12–14, 16, 18), FIPS 180-4, RFC 4231/2202, EVP_BytesToKey đối chiếu lệnh openssl.
local SP = {
  ['aes-128-ecb'] = '3ad77bb40d7a3660a89ecaf32466ef97f5d3d58503b9699de785895a96fdbaaf43b1cd7f598ece23881b00e3ed0306887b0c785e27e8ad3f8223207104725dd4',
  ['aes-192-ecb'] = 'bd334f1d6e45f25ff712a214571fa5cc974104846d0ad3ad7734ecb3ecee4eefef7afd2270e2e60adce0ba2face6444e9a4b41ba738d6c72fb16691603c18e0e',
  ['aes-256-ecb'] = 'f3eed1bdb5d2a03c064b5a7e3db181f8591ccb10d410ed26dc5ba74a31362870b6ed21b99ca6f4f9f153e7b1beafed1d23304b7a39f9f3ff067d8d8f9e24ecc7',
  ['aes-128-cbc'] = '7649abac8119b246cee98e9b12e9197d5086cb9b507219ee95db113a917678b273bed6b8e3c1743b7116e69e222295163ff1caa1681fac09120eca307586e1a7',
  ['aes-192-cbc'] = '4f021db243bc633d7178183a9fa071e8b4d9ada9ad7dedf4e5e738763f69145a571b242012fb7ae07fa9baac3df102e008b0e27988598881d920a9e64f5615cd',
  ['aes-256-cbc'] = 'f58c4c04d6e5f1ba779eabfb5f7bfbd69cfc4e967edb808d679f777bc6702c7d39f23369a9d9bacfa530e26304231461b2eb05e2c39be9fcda6c19078c6a9d1b',
  ['aes-128-cfb'] = '3b3fd92eb72dad20333449f8e83cfb4ac8a64537a0b3a93fcde3cdad9f1ce58b26751f67a3cbb140b1808cf187a4f4dfc04b05357c5d1c0eeac4c66f9ff7f2e6',
  ['aes-192-cfb'] = 'cdc80d6fddf18cab34c25909c99a417467ce7f7f81173621961a2b70171d3d7a2e1e8a1dd59b88b1c8e60fed1efac4c9c05f9f9ca9834fa042ae8fba584b09ff',
  ['aes-256-cfb'] = 'dc7e84bfda79164b7ecd8486985d386039ffed143b28b1c832113c6331e5407bdf10132415e54b92a13ed0a8267ae2f975a385741ab9cef82031623d55b1e471',
  ['aes-128-ofb'] = '3b3fd92eb72dad20333449f8e83cfb4a7789508d16918f03f53c52dac54ed8259740051e9c5fecf64344f7a82260edcc304c6528f659c77866a510d9c1d6ae5e',
  ['aes-192-ofb'] = 'cdc80d6fddf18cab34c25909c99a4174fcc28b8d4c63837c09e81700c11004018d9a9aeac0f6596f559c6d4daf59a5f26d9f200857ca6c3e9cac524bd9acc92a',
  ['aes-256-ofb'] = 'dc7e84bfda79164b7ecd8486985d38604febdc6740d20b3ac88f6ad82a4fb08d71ab47a086e86eedf39d1c5bba97c4080126141d67f37be8538f5a8be740e484',
  ['aes-128-ctr'] = '874d6191b620e3261bef6864990db6ce9806f66b7970fdff8617187bb9fffdff5ae4df3edbd5d35e5b4f09020db03eab1e031dda2fbe03d1792170a0f3009cee',
  ['aes-192-ctr'] = '1abc932417521ca24f2b0459fe7e6e0b090339ec0aa6faefd5ccc2c6f4ce8e941e36b26bd1ebc670d1bd1d665620abf74f78a7f6d29809585a97daec58c6b050',
  ['aes-256-ctr'] = '601ec313775789a5b7a7f504bbf3d228f443e3ca4d62b59aca84e990cacaf5c52b0930daa23de94ce87017ba2d84988ddfc9c58db67aada613c2dd08457941a6',
}
local GCM = {                                                          -- {khoá, iv, aad, rõ, mã, thẻ}
  {'00000000000000000000000000000000', '000000000000000000000000', '', '', '', '58e2fccefa7e3061367f1d57a4e7455a'},
  {'00000000000000000000000000000000', '000000000000000000000000', '', '00000000000000000000000000000000', '0388dace60b6a392f328c2b971b2fe78', 'ab6e47d42cec13bdf53a67b21257bddf'},
  {'feffe9928665731c6d6a8f9467308308', 'cafebabefacedbaddecaf888', '', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b391aafd255', '42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091473f5985', '4d5c2af327cd64a62cf35abd2ba6fab4'},
  {'feffe9928665731c6d6a8f9467308308', 'cafebabefacedbaddecaf888', 'feedfacedeadbeeffeedfacedeadbeefabaddad2', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39', '42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091', '5bc94fbc3221a5db94fae95ae7121a47'},
  {'feffe9928665731c6d6a8f9467308308', 'cafebabefacedbad', 'feedfacedeadbeeffeedfacedeadbeefabaddad2', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39', '61353b4c2806934a777ff51fa22a4755699b2a714fcdc6f83766e5f97b6c742373806900e49f24b22b097544d4896b424989b5e1ebac0f07c23f4598', '3612d2e79e3b0785561be14aaca2fccb'},
  {'feffe9928665731c6d6a8f9467308308', '9313225df88406e555909c5aff5269aa6a7a9538534f7da1e4c303d2a318a728c3c0c95156809539fcf0e2429a6b525416aedbf5a0de6a57a637b39b', 'feedfacedeadbeeffeedfacedeadbeefabaddad2', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39', '8ce24998625615b603a033aca13fb894be9112a5c3a211a8ba262a3cca7e2ca701e4a9a4fba43c90ccdcb281d48c7c6fd62875d2aca417034c34aee5', '619cc5aefffe0bfa462af43c1699d050'},
  {'feffe9928665731c6d6a8f9467308308feffe9928665731c', 'cafebabefacedbaddecaf888', 'feedfacedeadbeeffeedfacedeadbeefabaddad2', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39', '3980ca0b3c00e841eb06fac4872a2757859e1ceaa6efd984628593b40ca1e19c7d773d00c144c525ac619d18c84a3f4718e2448b2fe324d9ccda2710', '2519498e80f1478f37ba55bd6d27618c'},
  {'feffe9928665731c6d6a8f9467308308feffe9928665731c', '9313225df88406e555909c5aff5269aa6a7a9538534f7da1e4c303d2a318a728c3c0c95156809539fcf0e2429a6b525416aedbf5a0de6a57a637b39b', 'feedfacedeadbeeffeedfacedeadbeefabaddad2', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39', 'd27e88681ce3243c4830165a8fdcf9ff1de9a1d8e6b447ef6ef7b79828666e4581e79012af34ddd9e2f037589b292db3e67c036745fa22e7e9b7373b', 'dcf566ff291c25bbb8568fc3d376a6d9'},
  {'0000000000000000000000000000000000000000000000000000000000000000', '000000000000000000000000', '', '', '', '530f8afbc74536b9a963b4f1c4cb738b'},
  {'0000000000000000000000000000000000000000000000000000000000000000', '000000000000000000000000', '', '00000000000000000000000000000000', 'cea7403d4d606b6e074ec5d3baf39d18', 'd0d1c8a799996bf0265b98b5d48ab919'},
  {'feffe9928665731c6d6a8f9467308308feffe9928665731c6d6a8f9467308308', 'cafebabefacedbaddecaf888', 'feedfacedeadbeeffeedfacedeadbeefabaddad2', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39', '522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f662', '76fc6ece0f4e1768cddf8853bb2d551b'},
  {'feffe9928665731c6d6a8f9467308308feffe9928665731c6d6a8f9467308308', '9313225df88406e555909c5aff5269aa6a7a9538534f7da1e4c303d2a318a728c3c0c95156809539fcf0e2429a6b525416aedbf5a0de6a57a637b39b', 'feedfacedeadbeeffeedfacedeadbeefabaddad2', 'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39', '5a8def2f0c9e53f1f75d7853659e2a20eeb2b22aafde6419a058ab4f6f746bf40fc0c3b780f244452da3ebf1c5d82cdea2418997200ef82e44ae7e3f', 'a44a8266ee1c8eb0c8b5d4cf5ae9f19a'},
}
local BTK = {'9FFA3167B83C6EB22D125840B2DB6B8799CF6389C0925BD8B688060EEEB1BA60', '4E0E02F3647048D0C2360B44941A5690'}
local openssl = require('openssl') local cipher, digest, hmac, hex = openssl.cipher, openssl.digest, openssl.hmac, openssl.hex
local function un(s) return hex(s, false) end
local real = openssl.version() ~= 'XtouchPR-subset'                    -- lua-openssl with OpenSSL (third_party/lua-openssl); else Lua/extlibs/openssl.lua, the part of it that a build without OpenSSL has
local PT = un '6bc1bee22e409f96e93d7e117393172aae2d8a571e03ac9c9eb76fac45af8e5130c81c46a35ce411e5fbc1191a0a52eff69f2445df4f9b17ad2b417be66c3710'
local KEY = {['128'] = un '2b7e151628aed2a6abf7158809cf4f3c', ['192'] = un '8e73b0f7da0e6452c810f32b809079e562f8ead2522c6b7b', ['256'] = un '603deb1015ca71be2b73aef0857d77811f352c073b6108d72d9810a30914dff4'}
-- đưa dữ liệu theo khúc lẻ, đủ mọi độ dài khúc: kết quả phải như đưa một lần
local function pieces(ctx, data, k) local t = {} for i = 1, #data, k do t[#t + 1] = assert(ctx:update(data:sub(i, i + k - 1))) end t[#t + 1] = assert(ctx:final()) return table.concat(t) end
for alg, want in pairs(SP) do
  local bits, mode = alg:match('aes%-(%d+)%-(%a+)') local key, iv = KEY[bits], mode == 'ctr' and un 'f0f1f2f3f4f5f6f7f8f9fafbfcfdfeff' or mode ~= 'ecb' and un '000102030405060708090a0b0c0d0e0f' or nil
  assert(hex(assert(cipher.encrypt(alg, PT, key, iv, false))) == want, alg) assert(cipher.decrypt(alg, un(want), key, iv, false) == PT, alg)
  for _, k in ipairs {1, 5, 16, 17, 31, 33} do
    local e = cipher.new(alg, true, key, iv, false) assert(hex(pieces(e, PT, k)) == want, alg .. k)
    assert(e:init(key, iv, true)) e:padding(false) assert(hex(pieces(e, PT, k + 1)) == want)
    local d = cipher.get(alg):decrypt_new(key, iv) d:padding(false) assert(pieces(d, un(want), k) == PT, alg .. k)
  end
end
for i, v in ipairs(GCM) do
  local key, iv, aad, pt, ct, tag = un(v[1]), un(v[2]), un(v[3]), un(v[4]), v[5], v[6] local evp = cipher.get(('aes-%d-gcm'):format(#key * 8))
  for _, k in ipairs {3, 16, 64} do
    local e = evp:encrypt_new() assert(e:ctrl(cipher.EVP_CTRL_GCM_SET_IVLEN, #iv) and e:init(key, iv))
    for j = 1, #aad, k do assert(e:update(aad:sub(j, j + k - 1), true) == '') end
    assert(hex(pieces(e, pt, k)) == ct and hex(e:ctrl(cipher.EVP_CTRL_GCM_GET_TAG, 16)) == tag, i) assert(e:update('x') == nil)
    local function open(t, a, c) local d = evp:decrypt_new() assert(d:ctrl(cipher.EVP_CTRL_GCM_SET_IVLEN, #iv) and d:init(key, iv) and d:update(a, true)) local r = d:update(c) assert(d:ctrl(cipher.EVP_CTRL_GCM_SET_TAG, t)) local f, why = d:final() return f and r .. f, why end
    assert(open(un(tag), aad, un(ct)) == pt) assert(open(un(tag):sub(1, 12), aad, un(ct)) == pt)
    for b = 1, 16, 5 do local bad = un(tag) bad = bad:sub(1, b - 1) .. string.char(bad:byte(b) ~ 1) .. bad:sub(b + 1) local r, why = open(bad, aad, un(ct)) assert(r == nil and type(why) == 'string') end
    assert(open(un(tag), aad .. 'x', un(ct)) == nil) if #pt > 0 then assert(open(un(tag), aad, un(ct):sub(1, -2) .. string.char(un(ct):byte(-1) ~ 128)) == nil) end
  end
end
-- đệm PKCS#7: mọi độ dài 0..33; sai khoá / cụt / tắt đệm -> nil, lý do, mã như OpenSSL
for _, mode in ipairs {'ecb', 'cbc'} do for n = 0, 33 do
  local s = ('q'):rep(n) local c = assert(cipher.encrypt('AES-256-' .. mode, s, 'khoa', 'iv')) assert(#c == (n // 16 + 1) * 16 and cipher.decrypt('aes-256-' .. mode, c, 'khoa', 'iv') == s)
  local d = cipher.decrypt_new('aes-256-' .. mode, 'khoa', 'iv') assert(pieces(d, c, 7) == s)
end end
openssl.clear_error() local r, why, code = cipher.decrypt('aes-128-cbc', ('x'):rep(32), 'khoa', 'iv') assert(r == nil and why:find('bad decrypt') and code == 0x6065064) assert(real and openssl.error() == nil or openssl.error() == why and openssl.error() == nil and openssl.errors() == '')      -- lua-openssl hands out an error once
r, why, code = cipher.decrypt('aes-128-cbc', 'cut', 'k', 'v') assert(r == nil and why:find('wrong final block length') and code == 0x606506D) r, why = cipher.encrypt('aes-128-ecb', 'abc', 'k', nil, false) assert(r == nil and type(why) == 'string') assert(cipher.decrypt('aes-128-cbc', '', 'k', 'v') == nil and cipher.decrypt('aes-128-ctr', '', 'k', 'v') == '')
openssl.clear_error()
-- khoá/IV ngắn đệm 0, dài thì cắt (như lua-openssl); IV bỏ trống = 0
assert(cipher.encrypt('aes-128-cbc', 'x', 'k', 'v') == cipher.encrypt('aes-128-cbc', 'x', 'k' .. ('\0'):rep(15), 'v' .. ('\0'):rep(20)) and cipher.encrypt('aes-128-cbc', 'x', 'k') == cipher.encrypt('aes-128-cbc', 'x', 'k', ('\0'):rep(16)))
-- ctx: update chia khối giữ/trả như EVP; init lại; đổi chiều với cipher.new; info
local e = cipher.new('aes-128-cbc', true, 'k', 'v') assert(e:update('') == '' and e:update(('a'):rep(15)) == '' and #e:update('b') == 16 and #e:final() == 16)
assert(e:init('k', 'v', true)) local c = e:update('abc') .. e:final() assert(e:init('k', 'v', false)) assert(e:update(c) == '' and e:final() == 'abc') assert(real or e:ctrl(cipher.EVP_CTRL_INIT) == true) assert(select('#', e:update('x')) == 1)
local i = e:info() assert(i.block_size == 16 and i.key_length == 16 and i.iv_length == 16 and i.nid == 419 and i.cipher:info().name == 'AES-128-CBC') e:close() assert(not pcall(e.update, e, 'x'))
i = cipher.get('aes-256-gcm'):info() assert(i.name == 'id-aes256-GCM' and i.key_length == 32 and i.iv_length == 12 and i.block_size == 1 and i.mode == 6)
for a, b in pairs {[419] = 'AES-128-CBC', aes128 = 419, [906] = 'aes-256-ctr', [901] = 'id-aes256-GCM', [421] = 'aes-128-cfb', [428] = 'aes-256-ofb'} do assert(cipher.get(a):info().name == cipher.get(b):info().name, a) end
if real then r, why = pcall(cipher.get, 'khong') assert(not r and why:find('must be a string, NID number', 1, true)) else r, why, code = cipher.get('khong') assert(r == nil and why:find('must be a string, NID number', 1, true) and code == 'unknown') end assert(not pcall(cipher.get) and not pcall(cipher.get, {}) and not pcall(cipher.encrypt, 'khong', 'x', 'k') and not pcall(cipher.encrypt, 'aes-128-cbc', nil, 'k'))
assert((real and #cipher.list(false) >= 142 or #cipher.list(false) == 42) and #cipher.list() == #cipher.list(true) and #cipher.list() > 42) for _, n in ipairs(cipher.list()) do assert(cipher.get(n), n) end
local g = cipher.encrypt_new('aes-128-gcm') assert(g:update('x') == nil and g:init('k', 'v') and g:ctrl(cipher.EVP_CTRL_GCM_GET_TAG, 16) == nil and g:update('x') and g:final() and #g:ctrl(cipher.EVP_CTRL_GCM_GET_TAG, 12) == 12 and not pcall(g.ctrl, g, 0x10, 3) and not pcall(g.ctrl, g, 0x13, 1))
assert(cipher.cipher('aes-128-ctr', true, 'abc', 'k', 'v') == cipher.encrypt('aes-128-ctr', 'abc', 'k', 'v') and cipher.get('aes-128-ctr'):encrypt('abc', 'k', 'v') == cipher.encrypt('aes-128-ctr', 'abc', 'k', 'v'))
assert(cipher.encrypt_new('aes-128-ecb', 'k', nil, nil, false):update(('x'):rep(16)) ~= '' and (real or cipher.get('aes-128-ecb'):encrypt_new('k', nil, false):final() == ''))
-- bộ đếm CTR tràn qua 2^64 và 2^128; GCM > 4096 byte (nhiều lô)
local a, b = cipher.encrypt('aes-128-ctr', ('\0'):rep(64), 'k', ('\xff'):rep(16)), cipher.encrypt('aes-128-ecb', ('\xff'):rep(16) .. ('\0'):rep(16) .. ('\0'):rep(15) .. '\1' .. ('\0'):rep(15) .. '\2', 'k', nil, false) assert(a == b)
local big = ('0123456789'):rep(3001) for _, alg in ipairs {'aes-192-ctr', 'aes-128-ofb', 'aes-256-cfb', 'aes-128-cbc', 'aes-256-ecb'} do local x = cipher.encrypt(alg, big, 'k', 'v') assert(pieces(cipher.encrypt_new(alg, 'k', 'v'), big, 4099) == x and cipher.decrypt(alg, x, 'k', 'v') == big, alg) end
-- digest: vectơ FIPS 180-4 / RFC 1321 ("abc" và "")
for n, v in pairs {md5 = {'900150983cd24fb0d6963f7d28e17f72', 'd41d8cd98f00b204e9800998ecf8427e'}, sha1 = {'a9993e364706816aba3e25717850c26c9cd0d89d', 'da39a3ee5e6b4b0d3255bfef95601890afd80709'},
  sha224 = {'23097d223405d8228642a477bda255b32aadbce4bda0b3f7e36c9da7', 'd14a028c2a3a2bc9476102bb288234c415a2b01f828ea62ac5b3e42f'}, sha256 = {'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'},
  sha384 = {'cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7', '38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b'},
  sha512 = {'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f', 'cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e'}} do
  assert(digest.digest(n, 'abc') == v[1] and digest.digest(n:upper(), '', false) == v[2] and hex(digest.digest(n, 'abc', true)) == v[1], n)
  local md = digest.get(n) assert(hex(md:digest('abc')) == v[1] and md:info().size * 2 == #v[1] and digest.get(md:info().nid):info().name == md:info().name)
  for len = 0, 260, 13 do local s = ('z'):rep(len) local x = md:new() for k = 1, len, 7 do assert(x:update(s:sub(k, k + 6)) == true) end assert(x:final() == digest.digest(n, s) and (real or x:final() == digest.digest(n, s))) assert(x:reset() and x:final(s, true) == md:digest(s)) end
end
local x = digest.new('sha1') x:update('ab') assert(x:final('c') == digest.digest('sha1', 'abc') and x:info().size == 20 and select('#', x:final()) == 1) x:reset() x:update('abc') assert(x:final(true) == digest.digest('sha1', 'abc', true))
assert(#digest.list(false) == (real and 22 or 13) and #digest.list() > 22) if real then assert(not pcall(digest.get, 'khong')) else r, why, code = digest.get('khong') assert(r == nil and code == 'unknown') end assert(not pcall(digest.get, {}) and not pcall(digest.new, 'khong'))
-- hmac: RFC 4231 ca 1, 2, 6 (khoá dài hơn khối)
local function hm(k, m, a, b, c, d) for n, v in pairs {sha224 = a, sha256 = b, sha384 = c, sha512 = d} do assert(hmac.hmac(n, m, k) == v and hex(hmac.hmac(n, m, k, true)) == v, n) local h = hmac.new(n, k) assert(h:update(m:sub(1, 3)) == true and h:size() * 2 == #v and h:final(m:sub(4)) == v) h = hmac.new(n, k) assert(hex(h:final(m, true)) == v) end end
hm(('\x0b'):rep(20), 'Hi There', '896fb1128abbdf196832107cd49df33f47b4b1169912ba4f53684b22', 'b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7', 'afd03944d84895626b0825f4ab46907f15f9dadbe4101ec682aa034c7cebc59cfaea9ea9076ede7f4af152e8b2fa9cb6', '87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854')
hm('Jefe', 'what do ya want for nothing?', 'a30e01098bc6dbbf45690f3a7e9e6d0f8bbea2a39e6148008fd05e44', '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843', 'af45d2e376484031617f78d2b58a6b1b9c7ef464f5a01b47e42ec3736322445e8e2240ca5e69e2c78b3239ecfab21649', '164b7a7bfcf819e2e395fbe73b56e0a387bd64222e831fd610270cd7ea2505549758bf75c05a994a6d034f65f8f0e6fdcaeab1a34d4a6b4b636e070a38bce737')
hm(('\xaa'):rep(131), 'Test Using Larger Than Block-Size Key - Hash Key First', '95e9a0db962095adaebe9b2d6f0dbce2d499f112f2d2b7273fa6870e', '60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54', '4ece084485813e9088d2c63a041bc5b44f9ef1012a2b588f3cd11f05033ac4c60c2ef6ab4030fe8296248df163f44952', '80b24263c7c1a3ebb71493c1dd7be8b49b46d1f41b4aeec1121b013783f8f3526b56d037e05f2598bd0fd2215d6a1e5295e64f73f63f0aec8b915a985d786598')
assert(hmac.hmac('md5', 'what do ya want for nothing?', 'Jefe') == '750c783e6ab0b503eaa86e310a5db738')                 -- RFC 2202
-- BytesToKey: `openssl enc -aes-256-cbc -md sha256 -S 0102030405060708 -k matkhau -P`
local k, v = cipher.get('aes-256-cbc'):BytesToKey('matkhau', un '0102030405060708', 'sha256') assert(hex(k) == BTK[1]:lower() and hex(v) == BTK[2]:lower() and not pcall(cipher.get(419).BytesToKey, cipher.get(419), 'x', 'ngan'))
-- hex/base64/random/version
assert(hex('\0\xff') == '00ff' and hex('') == '' and hex('00FF', false) == '\0\xff') if not real then assert(hex('0g', false) == nil and hex('123', false) == nil) end local s = 'The quick brown fox jumps over the lazy dog.'
assert(openssl.base64(s, false) == nil and openssl.base64(openssl.base64(s), false) == s and openssl.base64(s, true, false) == openssl.base64(s) .. '\n' and openssl.base64(('a'):rep(48), true, false) == ('YWFh'):rep(16) .. '\n' and openssl.base64(openssl.base64(('b'):rep(100), true, false), false, false) == ('b'):rep(100))
assert(real and not pcall(openssl.random, 0) or #openssl.random(0) == 0) assert(#openssl.random(3 << 20) == 3 << 20 and #openssl.random(16, true) == 16 and not pcall(openssl.random, -1)) local a1, a2, a3, a4 = openssl.version() assert(a2 == 'Lua 5.3' and select(2, openssl.version(true)) == (real and 503 or 504))
assert(#openssl.list('digests') > 6 and openssl.rand_status() and openssl.FIPS_mode() == false)
if real then assert(openssl.bn.version:find("Lua 5.3", 1, true) and not openssl.bn.version:find("Lua 5.4", 1, true)) assert(a1 == '0.11.0' and a3 == 'OpenSSL 1.1.1w  11 Sep 2023' and select(3, openssl.version(true)) == 0x1010117f)
else assert(a3:find('không có OpenSSL') and a4.num == 0 and openssl.version_ge(3, 0) == false and select(3, openssl.version(true)) == 0 and openssl.features().sm4 == true)
  -- phần chưa có: nêu tên đầy đủ
  for _, f in ipairs {{'openssl.pkey.new', function() openssl.pkey.new('rsa') end}, {'openssl.x509.read', function() openssl.x509.read('') end}, {'openssl.digest.signInit', function() digest.signInit('sha1') end}, {'openssl.engine', function() openssl.engine('x') end}, {'openssl.kdf.derive', function() openssl.kdf.derive() end}, {'openssl.cipher.fetch', function() cipher.fetch('x') end}} do
    local ok, m = pcall(f[2]) assert(not ok and m:find(f[1] .. ': chưa hỗ trợ trong XtouchPR', 1, true), m)
  end
end
assert(openssl.khong_co_ten_nay == nil)

-- ciphers.c: results of the original on a phone (key 0123456789abcdef twice, iv ivivivivivivivi1), then the ways back
do local K, V, P = ('0123456789abcdef'):rep(2), 'ivivivivivivivi1', 'hello world 123' local cipher, digest = openssl.cipher, openssl.digest
  for n, want in pairs { ['des-ecb'] = '9a02b43b244034e9a69d04258dc7ad33', ['des-cbc'] = '797004a3c9e92164f9419009d74c8aea', ['des-ede-cbc'] = '42b533b6eda322857e367be0593f14d3', ['des-ede3-cbc'] = '42b533b6eda322857e367be0593f14d3', ['des-ede3-ecb'] = '5548aa9afc0bf656b7d1d5bd3baea894',
    ['des-ede3'] = '5548aa9afc0bf656b7d1d5bd3baea894', des3 = '42b533b6eda322857e367be0593f14d3', des = '797004a3c9e92164f9419009d74c8aea', rc4 = 'ec0d2c35926ed7f77b9a3ebef1a160', ['sm4-cbc'] = '191165142f6213664f43cca9714d59f7', chacha20 = '529931183506a0c783b1241c3d67a4' } do
    local c = cipher.encrypt(n, P, K, V) assert(openssl.hex(c) == want, n .. ' ' .. openssl.hex(c)) assert(cipher.decrypt(n:upper(), c, K, V) == P, n) end
  for n, want in pairs { md4 = 'a448017aaf21d8525fc10ae87aa6729d', ripemd160 = '8eb208f7e05d987a9b044a8e98c6b087f15a0bfc', sm3 = '66c7f0f462eeedd9d1f2d46bdc10e4e24167c4875cf2f7a2297da02b8f4ba8e0', ['sha3-256'] = '3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532' } do assert(digest.digest(n, 'abc') == want, n) end
  local ok, e = pcall(cipher.encrypt, 'zz', 'a', 'b') assert(not ok and e:find("bad argument #1 to '?' (must be a string, NID number or asn1_object identity cipher method)", 1, true)) local r, why, code = cipher.decrypt('aes-128-cbc', 'xxx', K, V) assert(r == nil and why == 'wrong final block length' and code == 101077101)
end
