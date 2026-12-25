-- The application has the real library (third_party/lua-openssl, extlibs.c: ext_openssl). This file and openssl_pk.c stand in for it in builds without OpenSSL: the test programs that do not need it.
-- require('openssl') — tập con tương thích của zhaozg/lua-openssl (https://zhaozg.github.io/lua-openssl/, README và thư mục test
-- của kho đó), tự viết; không kèm mã OpenSSL. Khối AES lấy từ nền tảng (CommonCrypto), chế độ khối và hàm băm ở extlibs.c.
-- Có: random, hex, base64, version, version_ge, list, error(s); cipher.* cho aes-128/192/256 ecb|cbc|ctr|cfb|ofb|gcm|cfb8, des, des-ede, des-ede3, sm4, rc4, chacha20;
-- digest.* cho md5, sha1, sha224, sha256, sha384, sha512, md4, ripemd160, sm3, sha3-*; hmac.*; with mbedTLS in the build also bn, pkey (RSA, EC), rsa, x509 (reading, checking). Phần khác ném "openssl.<x>: chưa hỗ trợ trong XtouchPR".
-- Khác bản gốc: đối tượng là bảng Lua (type() = 'table'); info().flags chỉ chứa số chế độ.
local _, X = ...
local M = {}
local last = {}                                                        -- hàng đợi lỗi như ERR_get_error

local function unsupported(name) return function() error(name .. ': chưa hỗ trợ trong XtouchPR', 2) end end
local function bad(i, fn, what, lv) error(('bad argument #%d to \'%s\' (%s)'):format(i, fn, what), (lv or 2) + 1) end
local function str(v, i, fn, opt)                                      -- như luaL_checklstring: nhận cả số
  if opt and v == nil then return nil end
  if type(v) == 'number' then return tostring(v) end
  if type(v) ~= 'string' then bad(i, fn, 'string expected, got ' .. (v == nil and 'no value' or type(v)), 3) end
  return v
end
local function no_engine(e, i, fn) if e ~= nil then bad(i, fn, 'engine: chưa hỗ trợ trong XtouchPR', 3) end end
local function fail(r, msg, code)                                      -- lỗi của extlibs.c: nil, thông báo[, mã]
  if r ~= nil then return r end
  last[#last + 1] = {msg, code} if #last > 16 then table.remove(last, 1) end
  return nil, msg, code
end
local function pad_arg(n, i, v) if n < i then return true end return v and true or false end   -- lua_isnone: bỏ trống = có đệm, nil tường minh = không

local function class(name, methods)
  methods.__index, methods.__name = methods, name
  return methods
end

-- ---------- cipher ----------
-- The block of AES is the system's; DES, Triple DES, SM4, RC4 and ChaCha20 are in ciphers.c. Not there: Blowfish, Camellia, ARIA, CAST, IDEA, SEED, RC2 and the modes ccm, ocb, xts, wrap, cfb1.
local MODES = {ecb = {1, 16, 0, 418}, cbc = {2, 16, 16, 419}, ofb = {4, 1, 16, 420}, cfb = {3, 1, 16, 421}, ctr = {5, 1, 16, 904}, gcm = {6, 1, 12, 895}}
local NID_STEP = {ctr = 1, gcm = 3}
local ciphers, by_nid, cipher_names, cipher_alias = {}, {}, {}, {}
local Cipher, Ctx = class('openssl.evp_cipher', {}), class('openssl.evp_cipher_ctx', {})
for _, mode in ipairs {'cbc', 'cfb', 'ctr', 'ecb', 'gcm', 'ofb'} do
  for i, bits in ipairs {128, 192, 256} do
    local m, ln = MODES[mode], ('aes-%d-%s'):format(bits, mode)
    local c = setmetatable({name = mode == 'gcm' and ('id-aes%d-GCM'):format(bits) or ln:upper(), mode = mode, evp = m[1], block = m[2], ivlen = m[3], klen = bits // 8,
      nid = m[4] + (i - 1) * (NID_STEP[mode] or 4)}, Cipher)
    ciphers[ln], by_nid[c.nid] = c, c
    cipher_names[#cipher_names + 1] = ln
    cipher_alias[#cipher_alias + 1] = c.name
    if mode == 'gcm' then ciphers[c.name:lower()] = c end
    if mode == 'cbc' then ciphers['aes' .. bits] = c cipher_alias[#cipher_alias + 1] = 'aes' .. bits end
  end
end
local function add_cipher(ln, alg, mode, evp, block, ivlen, klen, nid, ...)
  local c = setmetatable({name = ln:upper(), alg = alg, mode = mode, evp = evp, block = block, ivlen = ivlen, klen = klen, nid = nid}, Cipher)
  ciphers[ln], by_nid[nid] = c, c cipher_names[#cipher_names + 1] = ln
  for _, a in ipairs {...} do ciphers[a] = c cipher_alias[#cipher_alias + 1] = a end
end
for i, bits in ipairs {128, 192, 256} do add_cipher(('aes-%d-cfb8'):format(bits), 'aes', 'cfb8', 3, 1, 16, bits // 8, 652 + i) end
for _, d in ipairs {{'des', 'des', 8, 29, 31, 30, 45, 657}, {'des-ede', 'des2', 16, 32, 43, 60, 62}, {'des-ede3', 'des3', 24, 33, 44, 61, 63, 659}} do
  local n, alg, klen = d[1], d[2], d[3]
  if n == 'des' then add_cipher('des-ecb', alg, 'ecb', 1, 8, 0, klen, d[4]) add_cipher('des-cbc', alg, 'cbc', 2, 8, 8, klen, d[5], 'des')
  else add_cipher(n, alg, 'ecb', 1, 8, 0, klen, d[4], n .. '-ecb') add_cipher(n .. '-cbc', alg, 'cbc', 2, 8, 8, klen, d[5], n == 'des-ede3' and 'des3' or nil) end
  add_cipher(n .. '-cfb', alg, 'cfb', 3, 1, 8, klen, d[6]) add_cipher(n .. '-ofb', alg, 'ofb', 4, 1, 8, klen, d[7]) if d[8] then add_cipher(n .. '-cfb8', alg, 'cfb8', 3, 1, 8, klen, d[8]) end
end
for m, nid in pairs {ecb = 1133, cbc = 1134, ofb = 1135, cfb = 1137, ctr = 1139} do add_cipher('sm4-' .. m, 'sm4', m, MODES[m][1], MODES[m][2], MODES[m][3], 16, nid, m == 'cbc' and 'sm4' or nil) end
add_cipher('rc4', 'rc4', 'stream', 0, 1, 0, 16, 5) add_cipher('chacha20', 'chacha20', 'stream', 0, 1, 16, 32, 1019)
table.sort(cipher_names)

local function lookup(alg, i, fn, names, nids, mt, kind)               -- -> đối tượng | nil, thông báo, 'unknown'
  if getmetatable(alg) == mt then return alg end
  local r
  if math.type(alg) == 'integer' then r = nids[alg]
  elseif type(alg) == 'string' then r = names[alg:lower()]
  else bad(i, fn, 'must be a string, NID number or asn1_object identity ' .. kind .. ' method', 3) end
  if r then return r end
  return nil, 'must be a string, NID number or asn1_object identity ' .. kind .. ' method', 'unknown'
end
local function need_cipher(alg, fn)
  local c, e = lookup(alg, 1, fn, ciphers, by_nid, Cipher, 'cipher')
  if not c then bad(1, '?', e, 3) end
  return c
end
local function open_ctx(c, enc, key, iv, pad)
  local a = X.aes(c.mode, c.klen, enc, c.alg)
  a:padding(pad)
  local x = setmetatable({_a = a, _c = c}, Ctx)
  if key or iv then local ok, e, code = a:init(key, iv) if not ok then return fail(nil, e, code) end end
  return x
end
local function once(c, enc, input, key, iv, pad)
  if not key then return fail(nil, 'openssl.cipher: thiếu khoá') end
  local x, e, code = open_ctx(c, enc, key, iv, pad)
  if not x then return nil, e, code end
  local a, b
  a, e, code = x._a:update(input) if not a then return fail(nil, e, code) end
  b, e, code = x._a:final() if not b then return fail(nil, e, code) end
  return a .. b
end

local cipher = {}
function cipher.list(...) local all, t = select('#', ...) == 0 or (...), table.move(cipher_names, 1, #cipher_names, 1, {}) if all then table.move(cipher_alias, 1, #cipher_alias, #t + 1, t) table.sort(t) end return t end
function cipher.get(alg) return lookup(alg, 1, 'get', ciphers, by_nid, Cipher, 'cipher') end
function cipher.encrypt(alg, input, key, iv, ...)
  local pad, eng = ... no_engine(eng, 6, 'encrypt')
  return once(need_cipher(alg, 'encrypt'), true, str(input, 2, 'encrypt'), str(key, 3, 'encrypt', true), str(iv, 4, 'encrypt', true), pad_arg(select('#', ...), 1, pad))
end
function cipher.decrypt(alg, input, key, iv, ...)
  local pad, eng = ... no_engine(eng, 6, 'decrypt')
  return once(need_cipher(alg, 'decrypt'), false, str(input, 2, 'decrypt'), str(key, 3, 'decrypt', true), str(iv, 4, 'decrypt', true), pad_arg(select('#', ...), 1, pad))
end
function cipher.cipher(alg, enc, input, key, iv, ...)
  local pad, eng = ... no_engine(eng, 7, 'cipher')
  return once(need_cipher(alg, 'cipher'), enc and true or false, str(input, 3, 'cipher'), str(key, 4, 'cipher'), str(iv, 5, 'cipher', true), pad_arg(select('#', ...), 1, pad))
end
function cipher.new(alg, enc, key, iv, ...)
  local pad, eng = ... no_engine(eng, 6, 'new')
  return open_ctx(need_cipher(alg, 'new'), enc and true or false, str(key, 3, 'new', true), str(iv, 4, 'new', true), pad_arg(select('#', ...), 1, pad))
end
-- encrypt_new/decrypt_new(alg, key[, iv[, engine[, pad]]]); trang tài liệu của evp_cipher:encrypt_new ghi (key, iv, pad, engine): boolean ở vị trí 4 cũng là pad.
local function new_dir(enc, fn)
  return function(alg, key, iv, ...)
    local eng, pad = ... local n = select('#', ...)
    if type(eng) == 'boolean' then pad, eng, n = eng, pad, 2 end
    no_engine(eng, 4, fn)
    return open_ctx(need_cipher(alg, fn), enc, str(key, 2, fn, true), str(iv, 3, fn, true), pad_arg(n, 2, pad))
  end
end
cipher.encrypt_new, cipher.decrypt_new = new_dir(true, 'encrypt_new'), new_dir(false, 'decrypt_new')
cipher.fetch = unsupported('openssl.cipher.fetch')
for n, v in pairs {INIT = 0, SET_KEY_LENGTH = 1, GET_RC2_KEY_BITS = 2, SET_RC2_KEY_BITS = 3, GET_RC5_ROUNDS = 4, SET_RC5_ROUNDS = 5, RAND_KEY = 6, PBE_PRF_NID = 7, COPY = 8,
  GCM_SET_IVLEN = 9, GCM_GET_TAG = 0x10, GCM_SET_TAG = 0x11, GCM_SET_IV_FIXED = 0x12, GCM_IV_GEN = 0x13, CCM_SET_IVLEN = 9, CCM_GET_TAG = 0x10, CCM_SET_TAG = 0x11,
  CCM_SET_L = 0x14, CCM_SET_MSGLEN = 0x15, AEAD_TLS1_AAD = 0x16, AEAD_SET_MAC_KEY = 0x17, GCM_SET_IV_INV = 0x18, TLS1_1_MULTIBLOCK_AAD = 0x19, TLS1_1_MULTIBLOCK_ENCRYPT = 0x1a,
  TLS1_1_MULTIBLOCK_DECRYPT = 0x1b, TLS1_1_MULTIBLOCK_MAX_BUFSIZE = 0x1c} do cipher['EVP_CTRL_' .. n] = v end

Cipher.encrypt, Cipher.decrypt, Cipher.cipher, Cipher.new, Cipher.encrypt_new, Cipher.decrypt_new = cipher.encrypt, cipher.decrypt, cipher.cipher, cipher.new, cipher.encrypt_new, cipher.decrypt_new
Cipher.get_provider_name = unsupported('openssl.evp_cipher:get_provider_name')
function Cipher:info() return {name = self.name, block_size = self.block, key_length = self.klen, iv_length = self.ivlen, flags = self.evp, mode = self.evp} end
Cipher.__tostring = function(c) return ('openssl.evp_cipher: %s'):format(c.name) end

local function alive(x, fn) if getmetatable(x) ~= Ctx then bad(1, fn, 'openssl.evp_cipher_ctx expected', 3) end if not x._a then bad(1, fn, 'cipher context closed', 3) end return x._a end
function Ctx:init(key, iv, enc) return fail(alive(self, 'init'):init(str(key, 2, 'init'), str(iv, 3, 'init', true), enc)) end
function Ctx:update(data, aad) return fail(alive(self, 'update'):update(str(data, 2, 'update'), aad and true or false)) end
function Ctx:final() return fail(alive(self, 'final'):final()) end
function Ctx:padding(on) alive(self, 'padding'):padding(on and true or false) end
function Ctx:info()
  local c = self._c
  return {block_size = c.block, key_length = c.klen, iv_length = c.ivlen, flags = c.evp, nid = c.nid, type = c.evp, mode = c.nid, cipher = c}
end
function Ctx:ctrl(kind, arg)
  local a = alive(self, 'ctrl') kind = math.tointeger(kind) or bad(2, 'ctrl', 'number expected')
  if kind == 0 then return true end
  if kind == 1 then if arg == self._c.klen then return true end return fail(nil, 'invalid key length', 101064834) end
  if kind == 9 then return fail(a:ivlen(math.tointeger(arg) or bad(3, 'ctrl', 'integer expected'))) end
  if kind == 0x10 then
    local n = math.tointeger(arg) if not n or n < 4 or n > 16 then bad(3, 'ctrl', 'invalid integer, must be 4..16') end
    return fail(a:get_tag(n))
  end
  if kind == 0x11 then return fail(a:set_tag(str(arg, 3, 'ctrl'))) end
  error('openssl.evp_cipher_ctx:ctrl(' .. kind .. '): chưa hỗ trợ trong XtouchPR', 2)
end
function Ctx:close() self._a = nil return 0 end
Ctx.__tostring = function(x) return ('openssl.evp_cipher_ctx: %s'):format(x._c.name) end

-- ---------- digest ----------
local digest, digests, dnid, digest_names, digest_alias = {}, {}, {}, {}, {}
local Md, MdCtx = class('openssl.evp_digest', {}), class('openssl.evp_digest_ctx', {})
local DN = {md5 = {4, 8}, sha1 = {64, 65}, sha224 = {675, 671}, sha256 = {672, 668}, sha384 = {673, 669}, sha512 = {674, 670},
  md4 = {257, 396}, ripemd160 = {117, 119}, sm3 = {1143, 1144}, ['sha3-224'] = {1096, 1116}, ['sha3-256'] = {1097, 1117}, ['sha3-384'] = {1098, 1118}, ['sha3-512'] = {1099, 1119}}
for _, h in ipairs(X.hashes) do
  local n = h.name
  local d = setmetatable({name = n:upper(), alg = n, size = h.size, block = h.block, nid = DN[n][1], pkey = DN[n][2]}, Md)
  digests[n], digests['rsa-' .. n], digests[(n:gsub('^sha(%d)', 'sha-%1'))], dnid[d.nid] = d, d, d, d
  if n:match('^sha%d%d%d') then digests[(n:gsub('^sha', 'sha2-'))] = d end
  digest_names[#digest_names + 1] = n
  digest_alias[#digest_alias + 1], digest_alias[#digest_alias + 2] = d.name, 'RSA-' .. d.name
end
for _, n in ipairs {'ripemd', 'rmd160'} do digests[n] = digests.ripemd160 digest_alias[#digest_alias + 1] = n end
local function need_digest(alg, fn, i)
  local d, e = lookup(alg, i or 1, fn, digests, dnid, Md, 'digest')
  if not d then bad(i or 1, '?', e, 3) end
  return d
end
local function hash(d, ...) local h = X.hash(d.alg) for i = 1, select('#', ...) do h:update((select(i, ...))) end return h:final() end
-- (last[, raw]) hoặc (raw): mặc định hex
local function tail(h, n, a, b) if type(a) == 'string' or type(a) == 'number' then h:update(tostring(a)) return n >= 2 and b end return n >= 1 and a end
function digest.list(...) local all, t = select('#', ...) == 0 or (...), table.move(digest_names, 1, #digest_names, 1, {}) if all then table.move(digest_alias, 1, #digest_alias, #t + 1, t) table.sort(t) end return t end
function digest.get(alg) return lookup(alg, 1, 'get', digests, dnid, Md, 'digest') end
function digest.new(alg, eng) no_engine(eng, 2, 'new') local d = need_digest(alg, 'new') return setmetatable({_h = X.hash(d.alg), _d = d}, MdCtx) end
function digest.digest(alg, msg, raw, eng) no_engine(eng, 4, 'digest') local r = hash(need_digest(alg, 'digest'), str(msg, 2, 'digest')) return raw and r or X.hexenc(r) end
for _, n in ipairs {'fetch', 'signInit', 'verifyInit'} do digest[n] = unsupported('openssl.digest.' .. n) end
Md.new, Md.init = digest.new, digest.new
function Md:digest(msg, eng) no_engine(eng, 3, 'digest') return hash(self, str(msg, 2, 'digest')) end
function Md:info() return {nid = self.nid, name = self.name, size = self.size, block_size = self.block, pkey_type = self.pkey, flags = self.nid} end
for _, n in ipairs {'signInit', 'verifyInit', 'get_provider_name'} do Md[n] = unsupported('openssl.evp_digest:' .. n) end
Md.__tostring = function(d) return ('openssl.evp_digest: %s'):format(d.name) end
local function mdh(x, mt, name, fn) if getmetatable(x) ~= mt or not x._h then bad(1, fn, name .. ' expected (hoặc đã đóng)', 3) end return x._h end
function MdCtx:update(msg) mdh(self, MdCtx, 'openssl.evp_digest_ctx', 'update'):update(str(msg, 2, 'update')) return true end
function MdCtx:final(...) local h = mdh(self, MdCtx, 'openssl.evp_digest_ctx', 'final') local raw = tail(h, select('#', ...), ...) local r = h:final() return raw and r or X.hexenc(r) end
function MdCtx:reset() mdh(self, MdCtx, 'openssl.evp_digest_ctx', 'reset'):reset() return true end
function MdCtx:info() local d = self._d return {block_size = d.block, size = d.size, type = d.nid, digest = d} end
function MdCtx:close() self._h = nil return 0 end
for _, n in ipairs {'data', 'signUpdate', 'signFinal', 'verifyUpdate', 'verifyFinal', 'sign', 'verify'} do MdCtx[n] = unsupported('openssl.evp_digest_ctx:' .. n) end
MdCtx.__tostring = function(x) return ('openssl.evp_digest_ctx: %s'):format(x._d.name) end
-- EVP_BytesToKey với 1 vòng. Băm mặc định sha256 theo mã hiện tại của lua-openssl; trang tài liệu ghi sha1 — bản đi kèm XXTouch: UNVERIFIED.
function Cipher:BytesToKey(data, salt, md)
  data, salt = str(data, 2, 'BytesToKey'), str(salt, 3, 'BytesToKey', true)
  if salt and #salt < 8 then bad(3, 'BytesToKey', 'salt must not shorter than 8') end
  local d, out, prev = need_digest(md == nil and 'sha256' or md, 'BytesToKey', 4), '', ''
  salt = salt and salt:sub(1, 8) or ''
  while #out < self.klen + self.ivlen do prev = hash(d, prev, data, salt) out = out .. prev end
  return out:sub(1, self.klen), out:sub(self.klen + 1, self.klen + self.ivlen)
end

-- ---------- hmac (RFC 2104) ----------
local hmac, Hmac = {}, class('openssl.hmac_ctx', {})
local function xor_pad(k, b) return (k:gsub('.', function(c) return string.char(c:byte() ~ b) end)) end
local function hmac_open(d, key)
  if #key > d.block then key = hash(d, key) end
  key = key .. ('\0'):rep(d.block - #key)
  local inner, outer = X.hash(d.alg), X.hash(d.alg)
  inner:update(xor_pad(key, 0x36)) outer:update(xor_pad(key, 0x5c))
  return inner, outer
end
local function hmac_end(inner, outer) local o = outer:clone() o:update(inner:final()) return o:final() end
function hmac.new(alg, key, eng)
  no_engine(eng, 3, 'new')
  local d = need_digest(alg, 'new') local i, o = hmac_open(d, str(key, 2, 'new'))
  return setmetatable({_h = i, _o = o, _d = d}, Hmac)
end
function hmac.hmac(alg, msg, key, raw, eng)
  no_engine(eng, 5, 'hmac')
  local d = need_digest(alg, 'hmac') msg = str(msg, 2, 'hmac')
  local i, o = hmac_open(d, str(key, 3, 'hmac')) i:update(msg)
  local r = hmac_end(i, o) return raw and r or X.hexenc(r)
end
function Hmac:update(msg) mdh(self, Hmac, 'openssl.hmac_ctx', 'update'):update(str(msg, 2, 'update')) return true end
function Hmac:final(...) local h = mdh(self, Hmac, 'openssl.hmac_ctx', 'final') local raw = tail(h, select('#', ...), ...) local r = hmac_end(h, self._o) return raw and r or X.hexenc(r) end
function Hmac:size() return self._d.size end
function Hmac:close() self._h = nil return 0 end
Hmac.__tostring = function(x) return ('openssl.hmac_ctx: %s'):format(x._d.name) end

-- ---------- gốc ----------
M.cipher = setmetatable(cipher, {__call = function(_, ...) return cipher.cipher(...) end})          -- README: cipher() = cipher.cipher(), digest() = digest.digest()
M.digest = setmetatable(digest, {__call = function(_, ...) return digest.digest(...) end})
M.hmac = hmac
function M.random(n)
  n = math.tointeger(n) or bad(1, 'random', 'number expected')
  if n < 0 or n > 64 << 20 then bad(1, 'random', 'độ dài 0..64 MiB') end
  local t = {}
  while n > 0 do local k = math.min(n, 1 << 20) t[#t + 1], n = X.random(k), n - k end
  return table.concat(t)
end
function M.hex(s, ...)
  s = str(s, 1, 'hex') if select('#', ...) == 0 or (...) then return X.hexenc(s) end
  if #s % 2 == 1 or s:find('%X') then return fail(nil, 'openssl.hex: chuỗi hex không hợp lệ') end
  return X.hexdec(s)
end
function M.base64(s, ...)
  local n, enc, nonl = select('#', ...), ... s = str(s, 1, 'base64')
  if n == 0 or enc then
    local r = X.b64enc(s)
    if n < 2 or nonl or r == '' then return r end
    return (r:gsub(('.'):rep(64), '%0\n'):gsub('([^\n])$', '%1\n'))                                -- BIO_f_base64: dòng 64 ký tự, có \n cuối
  end
  local r, e = X.b64dec(s, true) if not r then return fail(nil, 'openssl.base64: ' .. tostring(e)) end
  return r
end
-- Không có OpenSSL trong ứng dụng: số phiên bản là 0 để script không suy ra tính năng nào từ nó.
local INFO = {num = 0, build_num = 0, major = 0, minor = 0, patch = 0, patchlevel = 0, status = 0, text = 'XtouchPR (tập con lua-openssl trên CommonCrypto, không có OpenSSL)', kind = 'XtouchPR',
  build_kind = 'XtouchPR', libressl = false, tongsuo = false, is_3_plus = false, matches_build = true, floor = 0, floor_text = ''}
function M.version(num)
  if num then return 0, 504, 0 end
  local t = {} for k, v in pairs(INFO) do t[k] = v end
  return 'XtouchPR-subset', _VERSION, INFO.text, t
end
function M.version_ge(major, minor, patch)
  if type(major) == 'string' then major, minor, patch = major:match('(%d+)%.(%d+)%.?(%d*)') if not major then error('bad version string', 2) end end
  return (tonumber(major) or bad(1, 'version_ge', 'number expected')) + (tonumber(minor) or 0) + (tonumber(patch) or 0) == 0
end
function M.features() return {sm2 = false, sm3 = true, sm4 = true, rc2 = false, rc4 = true} end
function M.list(kind)
  if kind == 'digests' or kind == 'digest' then return digest.list() elseif kind == 'ciphers' or kind == 'cipher' then return cipher.list() elseif kind == 'pkeys' or kind == 'comps' then return {} end
  bad(1, 'list', 'invalid option \'' .. tostring(kind) .. '\'')
end
function M.error() local e = table.remove(last, 1) if e then return e[1], 'XtouchPR', e[2] or 0 end end
function M.errors() local t = {} for i, e in ipairs(last) do t[i] = e[1] .. '\n' end last = {} return table.concat(t) end
function M.clear_error() last = {} end
function M.rand_status() return true end
function M.rand_add(seed) str(seed, 1, 'rand_add') return true end                                 -- bộ sinh số của iOS tự lấy hạt giống, không nhận thêm: gọi được nhưng không đổi gì
function M.FIPS_mode(...) if select('#', ...) == 0 then return false end if ... then return fail(nil, 'openssl.FIPS_mode: chưa hỗ trợ trong XtouchPR', 0) end return true end
for _, n in ipairs {'engine', 'rand_load', 'rand_write', 'mem_leaks', 'lhash_read', 'lhash_load'} do M[n] = unsupported('openssl.' .. n) end
for _, n in ipairs {'asn1', 'bio', 'bn', 'cms', 'dh', 'dsa', 'ec', 'kdf', 'mac', 'ocsp', 'param', 'pkcs12', 'pkcs7', 'pkey', 'provider', 'rsa', 'srp', 'ssl', 'ts', 'x509'} do
  M[n] = setmetatable({}, {__index = function(_, k) return unsupported(('openssl.%s.%s'):format(n, tostring(k))) end, __call = unsupported('openssl.' .. n)})
end
local K = X.pk
if not K then return M end

-- ---------- bn, pkey, rsa, x509: names, arguments and defaults of lua-openssl 0.10 (MIT) over openssl_pk.c ----------
local function part(name, t) return setmetatable(t, {__index = function(_, k) return unsupported(('openssl.%s.%s'):format(name, tostring(k))) end}) end
local function methods(name, t) local mt = {__name = name, __index = function(_, k) local f = t[k] if f == nil and type(k) == 'string' and k:sub(1, 1) ~= '_' then return unsupported(name .. ':' .. k) end return f end, __tostring = function() return name end} return mt end
local function of(v, mt, i, fn) if getmetatable(v) ~= mt then bad(i, fn, mt.__name .. ' expected, got ' .. (v == nil and 'no value' or type(v)), 3) end return v end
local function flag(v, i, fn, default) if v == nil then return default end if type(v) ~= 'boolean' then bad(i, fn, 'boolean expected, got ' .. type(v), 3) end return v end

-- bn: numbers are integers, decimal strings, or hexadecimal ones after an X
local bn, B = {}, {} local Bn = methods('openssl.bn', B)
local function big(m) return setmetatable({_m = m}, Bn) end
local function num(v, i, fn)
  if getmetatable(v) == Bn then return v._m end
  if math.type(v) == 'integer' then v = ('%d'):format(v) elseif math.type(v) == 'float' and v == v // 1 then v = ('%.0f'):format(v) end
  if type(v) ~= 'string' then bad(i or 1, fn or 'number', 'number expected, got ' .. type(v), 3) end
  local hex = v:match('^[Xx](%x+)$') local m = K.m_new(hex or v, hex and 16 or 10) if not m then bad(i or 1, fn or 'number', 'malformed number', 3) end return m
end
local function result(...) local a, b, c = ... if not a then return fail(nil, b, c) end return big(a) end
function bn.number(v) return big(num(v)) end bn.new = bn.number
function bn.text(s) return result(K.m_new(str(s, 1, 'text'), 256)) end
for _, op in ipairs {'add', 'sub', 'mul', 'mod', 'gcd', 'invmod'} do B[op] = function(a, b) return result(K.m_op(op, num(a, 1, op), num(b, 2, op))) end end
function B.div(a, b) return result(K.m_op('div', num(a, 1, 'div'), num(b, 2, 'div'))) end
function B.divmod(a, b) local q, r, c = K.m_op('div', num(a, 1, 'divmod'), num(b, 2, 'divmod')) if not q then return fail(nil, r, c) end return big(q), big(r) end
function B.rmod(a, b) b = big(num(b, 2, 'rmod')) local r = big(num(a, 1, 'rmod')):mod(b) if r and r:isneg() then r = r:add(b:abs()) end return r end
function B.sqr(a) return B.mul(a, a) end function B.neg(a) return result(K.m_op('neg', num(a, 1, 'neg'))) end function B.abs(a) a = big(num(a, 1, 'abs')) return a:isneg() and a:neg() or a end
function B.addmod(a, b, m) return B.rmod(B.add(a, b), m) end function B.submod(a, b, m) return B.rmod(B.sub(a, b), m) end function B.mulmod(a, b, m) return B.rmod(B.mul(a, b), m) end function B.sqrmod(a, m) return B.rmod(B.sqr(a), m) end
function B.powmod(a, e, m) return result(K.m_op('powmod', num(a, 1, 'powmod'), num(e, 2, 'powmod'), num(m, 3, 'powmod'))) end
function B.pow(a, e) e = B.tonumber(e) if e < 0 or e > 65536 then bad(2, 'pow', '0..65536') end local r, b = bn.number(1), big(num(a, 1, 'pow')) while e > 0 do if e & 1 == 1 then r = r:mul(b) end e = e >> 1 if e > 0 then b = b:sqr() end end return r end
function B.shl(a, n) return result(K.m_op('shl', num(a, 1, 'shl'), n)) end function B.shr(a, n) return result(K.m_op('shr', num(a, 1, 'shr'), n)) end
function B.cmp(a, b) return K.m_cmp(num(a, 1, 'cmp'), num(b, 2, 'cmp')) end function B.bits(a) return (K.m_bits(num(a, 1, 'bits'))) end
function B.isneg(a) return (select(2, K.m_bits(num(a, 1, 'isneg')))) end function B.isodd(a) return (select(3, K.m_bits(num(a, 1, 'isodd')))) end function B.iszero(a) return B.cmp(a, 0) == 0 end
function B.isprime(a) return K.m_prime(num(a, 1, 'isprime')) end function bn.aprime(bits) return result(K.m_op('prime', bits)) end bn.generate = bn.aprime
function bn.random(bits) bits = math.tointeger(bits) or 32 return bn.text(M.random((bits + 7) // 8)):shr(-bits % 8) end
function B.tostring(a) return K.m_text(num(a, 1, 'tostring'), 10) end function B.tohex(a) local h = K.m_text(num(a, 1, 'tohex'), 16) return h end function B.totext(a) return K.m_text(num(a, 1, 'totext'), 256) end
function B.tonumber(a) return math.type(a) and math.tointeger(a) or math.tointeger(tonumber(B.tostring(a))) or tonumber(B.tostring(a)) end
Bn.__tostring = B.tostring for m, f in pairs {__add = 'add', __sub = 'sub', __mul = 'mul', __div = 'div', __idiv = 'div', __mod = 'mod', __pow = 'pow', __unm = 'neg', __shl = 'shl', __shr = 'shr'} do Bn[m] = B[f] end
function Bn.__eq(a, b) return K.m_cmp(a._m, b._m) == 0 end function Bn.__lt(a, b) return B.cmp(a, b) < 0 end function Bn.__le(a, b) return B.cmp(a, b) <= 0 end
for k, f in pairs(B) do bn[k] = f end M.bn = part('bn', bn)

-- DER and PEM
local function der(tag, s) local n = #s return string.char(tag) .. (n < 128 and string.char(n) or n < 256 and string.pack('>BB', 0x81, n) or string.pack('>BI2', 0x82, n)) .. s end
local function armour(label, s) local t = X.b64enc(s):gsub(('.'):rep(64), '%0\n'):gsub('([^\n])$', '%1\n') return ('-----BEGIN %s-----\n%s-----END %s-----\n'):format(label, t, label) end
local CURVE = {prime256v1 = '2a8648ce3d030107', secp256r1 = '2a8648ce3d030107', prime192v1 = '2a8648ce3d030101', secp224r1 = '2b81040021', secp384r1 = '2b81040022', secp521r1 = '2b81040023', secp256k1 = '2b8104000a', secp192k1 = '2b8104001f', secp224k1 = '2b81040020',
  brainpoolP256r1 = '2b2403030208010107', brainpoolP384r1 = '2b240303020801010b', brainpoolP512r1 = '2b240303020801010d'}
local function item(s, i)                                                -- one DER element at i: its first byte, where its content starts, where the next one starts
  local n, at = s:byte(i + 1), i + 2 if n > 127 then n = string.unpack('>I' .. n - 128, s, at) at = at + s:byte(i + 1) - 128 end return s:byte(i), at, at + n
end
local function without_curve(s) local _, i = item(s, 1) local t = {} while i <= #s do local tag, _, next_ = item(s, i) if tag ~= 0xA0 then t[#t + 1] = s:sub(i, next_ - 1) end i = next_ end return der(0x30, table.concat(t)) end      -- SEC1 inside PKCS#8: the curve stands outside
local function unhex(h) return (h:gsub('%x%x', function(b) return string.char(tonumber(b, 16)) end)) end
local function format_of(v, i, fn) v = v == nil and 'auto' or v if v ~= 'auto' and v ~= 'pem' and v ~= 'der' then bad(i, fn, "invalid option '" .. tostring(v) .. "'", 3) end return v end

local pkey, P = {}, {} local Pkey = methods('openssl.evp_pkey', P)
local rsa, R = {}, {} local Rsa = methods('openssl.rsa', R)
local function wrap(mt, k, e, c) if not k then return fail(nil, e, c) end return setmetatable({_k = k}, mt) end
function pkey.read(input, priv, fmt, pass)
  priv = flag(priv, 2, 'read', false) format_of(fmt, 3, 'read') if pass == 'rsa' or pass == 'ec' or pass == 'dsa' then pass = nil end
  input = str(input, 1, 'read') if not input:find('-----BEGIN ', 1, true) and input:byte(1) ~= 0x30 then return fail(nil, 'no start line', 151584876) end
  return wrap(Pkey, K.read(input, priv, pass))
end
local function field(v) if v == nil then return nil end if type(v) == 'string' then return (assert(K.m_new(v, 256))) end return num(v, 1, 'new') end      -- a string holds the bytes of the number
function pkey.new(alg, a, b)
  if type(alg) == 'table' then
    local t = alg alg = tostring(t.alg or 'rsa'):lower() if alg ~= 'rsa' then unsupported('openssl.pkey.new{alg=' .. alg .. '}')() end
    if t.n == nil then return pkey.new('rsa', t.bits, t.e) end return wrap(Pkey, K.from_numbers(field(t.n), field(t.e == nil and 65537 or t.e), field(t.d), field(t.p), field(t.q)))
  end
  alg = alg == nil and 'rsa' or str(alg, 1, 'new'):lower()
  if alg == 'rsa' then return wrap(Pkey, K.generate('rsa', a or 2048, b or 65537)) elseif alg == 'ec' then return wrap(Pkey, K.generate('ec', a or 'prime256v1')) end
  bad(1, 'new', "only 'rsa' and 'ec' are there")
end
local function key_info(k) local t, bits, size, priv, curve = K.info(k) return t, bits, size, priv, curve end
function P.is_private(k) return (select(4, key_info(of(k, Pkey, 1, 'is_private')._k))) end
function P.bits(k) return (select(2, key_info(of(k, Pkey, 1, 'bits')._k))) end
function P.get_public(k) return wrap(Pkey, K.read(K.der(of(k, Pkey, 1, 'get_public')._k, 'public'), false)) end
function P.export(k, fmt, raw, pass)
  of(k, Pkey, 1, 'export') fmt = fmt == nil and 'pem' or fmt if fmt ~= 'pem' and fmt ~= 'der' then bad(2, 'export', 'only accept pem or der, default is pem') end
  if pass ~= nil then unsupported('openssl.evp_pkey:export(…, passphrase)')() end
  local t, _, _, priv, curve = key_info(k._k) local s, label
  if not priv then
    if raw and t == 'rsa' then s, label = K.der(k._k, 'rsapublic'), 'RSA PUBLIC KEY' else s, label = K.der(k._k, 'public'), 'PUBLIC KEY' end
  else
    s = assert(K.der(k._k, 'private')) label = t == 'rsa' and 'RSA PRIVATE KEY' or 'EC PRIVATE KEY'
    if not raw then                                                        -- PKCS#8
      local id = t == 'rsa' and unhex('06092a864886f70d0101010500') or unhex('06072a8648ce3d0201') .. der(6, unhex(CURVE[curve] or unsupported('curve ' .. curve)()))
      if fmt == 'pem' then s, label = der(0x30, '\2\1\0' .. der(0x30, id) .. der(4, t == 'rsa' and s or without_curve(s))), 'PRIVATE KEY' end      -- i2d_PrivateKey writes the traditional form
    end
  end
  return fmt == 'der' and s or armour(label, s)
end
function P.parse(k) local t, bits, size = key_info(of(k, Pkey, 1, 'parse')._k) local o = {bits = bits, size = size, type = t} if t == 'rsa' then o.rsa = setmetatable({_k = k._k}, Rsa) else o.ec = setmetatable({}, methods('openssl.ec_key', {})) end return o end
local function padding(v, i, fn)
  v = v == nil and 'pkcs1' or v if v == 'pkcs1' or v == 'oaep' or v == 'no' then return v end
  if v == 'sslv23' or v == 'x931' or v == 'pss' then unsupported('RSA padding ' .. v)() end bad(i, fn, "invalid option '" .. tostring(v) .. "'", 3)
end
function P.encrypt(k, s, pad, eng) of(k, Pkey, 1, 'encrypt') no_engine(eng, 4, 'encrypt') return fail(K.crypt(k._k, str(s, 2, 'encrypt'), padding(pad, 3, 'encrypt'), 'encrypt', false)) end
function P.decrypt(k, s, pad, eng) of(k, Pkey, 1, 'decrypt') no_engine(eng, 4, 'decrypt') return fail(K.crypt(k._k, str(s, 2, 'decrypt'), padding(pad, 3, 'decrypt'), 'decrypt', true)) end
local function md_of(v, i, fn) return need_digest(v == nil and 'sha256' or v, fn, i) end
function P.sign(k, s, md) of(k, Pkey, 1, 'sign') s = str(s, 2, 'sign') md = md_of(md, 3, 'sign') return fail(K.sign(k._k, hash(md, s), md.alg)) end
function P.verify(k, s, sig, md) of(k, Pkey, 1, 'verify') s = str(s, 2, 'verify') sig = str(sig, 3, 'verify') md = md_of(md, 4, 'verify') if K.verify(k._k, hash(md, s), md.alg, sig) then return true end return fail(nil, 'bad signature', 67702888) end
for k, f in pairs(P) do pkey[k] = f end M.pkey = part('pkey', pkey)

function rsa.read(s, priv) priv = priv == nil or priv and true return wrap(Rsa, K.read(str(s, 1, 'read'), priv)) end
function rsa.generate_key(bits, e, eng) no_engine(eng, 3, 'generate_key') return wrap(Rsa, K.generate('rsa', bits or 2048, e or 65537)) end
function R.isprivate(r) return (select(4, key_info(of(r, Rsa, 1, 'isprivate')._k))) end function R.size(r) return (select(3, key_info(of(r, Rsa, 1, 'size')._k))) end
function R.parse(r) local t, e, c = K.numbers(of(r, Rsa, 1, 'parse')._k) if not t then return fail(nil, e, c) end for n, m in pairs(t) do t[n] = big(m) end local _, bits, size = key_info(r._k) t.bits, t.size = bits, size return t end
function R.export(r, priv) of(r, Rsa, 1, 'export') if priv == nil then priv = r:isprivate() end return fail(K.der(r._k, priv and 'private' or 'public')) end
function R.encrypt(r, s, pad, priv) of(r, Rsa, 1, 'encrypt') if priv == nil then priv = r:isprivate() end return fail(K.crypt(r._k, str(s, 2, 'encrypt'), padding(pad, 3, 'encrypt'), 'encrypt', priv)) end
function R.decrypt(r, s, pad, priv) of(r, Rsa, 1, 'decrypt') if priv == nil then priv = r:isprivate() end return fail(K.crypt(r._k, str(s, 2, 'decrypt'), padding(pad, 3, 'decrypt'), 'decrypt', priv)) end
function R.sign(r, h, md) of(r, Rsa, 1, 'sign') md = md_of(md, 3, 'sign') h = str(h, 2, 'sign') if #h ~= md.size then return fail(nil, 'invalid digest length') end return fail(K.sign(r._k, h, md.alg)) end      -- the digest itself, not the text
function R.verify(r, h, sig, md) of(r, Rsa, 1, 'verify') md = md_of(md, 4, 'verify') h = str(h, 2, 'verify') return #h == md.size and K.verify(r._k, h, md.alg, str(sig, 3, 'verify')) end
for k, f in pairs(R) do rsa[k] = f end M.rsa = part('rsa', rsa)

-- x509: reading and checking; nothing here issues certificates
local MONTHS = {'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'}
local T = {} local Time = methods('openssl.asn1_time', T) local N = {} local Name = methods('openssl.x509_name', N)
function T.get(t) local y, m, d = t[1], t[2], t[3] if m <= 2 then y, m = y - 1, m + 12 end return (365 * y + y // 4 - y // 100 + y // 400 + (153 * (m - 3) + 2) // 5 + d - 719469) * 86400 + t[4] * 3600 + t[5] * 60 + t[6] end
function T.tostring(t) return ('%s %2d %02d:%02d:%02d %d GMT'):format(MONTHS[t[2]], t[3], t[4], t[5], t[6], t[1]) end T.toprint, Time.__tostring = T.tostring, T.tostring
function N.oneline(n) local o = {} for _, p in ipairs(n) do o[#o + 1] = '/' .. p[1] .. '=' .. p[2] end return table.concat(o) end N.tostring, Name.__tostring = N.oneline, N.oneline
function N.toprint(n) local o = {} for _, p in ipairs(n) do o[#o + 1] = p[1] .. '=' .. p[2] end return table.concat(o, ', ') end
function N.info(n) local o = {} for i, p in ipairs(n) do o[i] = {[p[1]] = p[2]} end return o end function N.entry_count(n) return #n end
function N.get_text(n, id) for _, p in ipairs(n) do if p[1] == id then return p[2] end end end
local x509, C = {}, {} local Cert = methods('openssl.x509', C) local S = {} local Store = methods('openssl.x509_store', S)
function x509.read(s, fmt) format_of(fmt, 2, 'read') local c, e, code = K.c_read(str(s, 1, 'read')) if not c then return fail(nil, e, code) end return setmetatable({_c = c, _i = K.c_info(c)}, Cert) end
local function crt(c, fn) return of(c, Cert, 1, fn)._i end
function C.export(c, fmt) crt(c, 'export') format_of(fmt, 2, 'export') return fmt == 'der' and c._i.der or armour('CERTIFICATE', c._i.der) end
function C.pubkey(c) return wrap(Pkey, K.read(crt(c, 'pubkey').key, false)) end
function C.version(c) return crt(c, 'version').version - 1 end function C.serial(c, object) local n = bn.text(crt(c, 'serial').serial) return object == false and n:tohex() or n end
function C.subject(c) return setmetatable(crt(c, 'subject').subject, Name) end function C.issuer(c) return setmetatable(crt(c, 'issuer').issuer, Name) end
function C.notbefore(c) return setmetatable(crt(c, 'notbefore').from, Time) end function C.notafter(c) return setmetatable(crt(c, 'notafter').to, Time) end
function C.validat(c, at) at = at or os.time() return at >= C.notbefore(c):get() and at <= C.notafter(c):get(), C.notbefore(c), C.notafter(c) end C.valid_at = C.validat
function C.digest(c, md) return hash(md_of(md, 2, 'digest'), crt(c, 'digest').der) end
function C.parse(c)
  local i, alt = crt(c, 'parse'), {} for k, v in ipairs(i.alt) do alt[k] = v[1] == 2 and 'DNS:' .. v[2] or v[1] == 7 and #v[2] == 4 and 'IP Address:' .. table.concat({v[2]:byte(1, 4)}, '.') or v[1] == 1 and 'email:' .. v[2] or v[1] == 6 and 'URI:' .. v[2] or nil end
  return {version = i.version - 1, subject = C.subject(c), issuer = C.issuer(c), serialNumber = C.serial(c), notBefore = C.notbefore(c), notAfter = C.notafter(c), ca = i.ca, sig_alg = i.sig_alg, subject_alt_name = alt}
end
local function chain(list) local t = {} for k, v in ipairs(list) do t[k] = armour('CERTIFICATE', of(v, Cert, 1, 'store')._i.der) end return K.c_read(table.concat(t)) end
function C.check(c, with, more)
  crt(c, 'check') if getmetatable(with) == Pkey then return K.same(K.read(c._i.key, false), with._k) end
  of(with, Store, 2, 'check') if #with == 0 then return false, 20 end local all = {c} for _, m in ipairs(more or {}) do all[#all + 1] = m end
  local flags, text = K.c_verify(chain(all), chain(with)) if not flags then return fail(nil, text) end
  return flags == 0, flags == 0 and 0 or flags & 1 ~= 0 and 10 or flags & 2 ~= 0 and 23 or flags & 8 ~= 0 and 20 or flags & 0x200 ~= 0 and 9 or 1      -- X509_V_ERR_: expired, revoked, issuer unknown, not yet valid
end
function C.check_host(c, host) crt(c, 'check_host') local flags = K.c_verify(c._c, c._c, str(host, 2, 'check_host')) return flags ~= nil and flags & 4 == 0 end
function C.check_ip_asc(c, ip) ip = str(ip, 2, 'check_ip_asc') for _, v in ipairs(crt(c, 'check_ip_asc').alt) do if v[1] == 7 and #v[2] == 4 and table.concat({v[2]:byte(1, 4)}, '.') == ip then return true end end return false end
function C.check_email(c, mail) mail = str(mail, 2, 'check_email'):lower() for _, v in ipairs(crt(c, 'check_email').alt) do if v[1] == 1 and v[2]:lower() == mail then return true end end return false end
function S.add_cert(s, c) of(s, Store, 1, 'add_cert') s[#s + 1] = of(c, Cert, 2, 'add_cert') return true end S.add = S.add_cert
local store = part('x509.store', {new = function(list) local s = setmetatable({}, Store) for _, c in ipairs(list or {}) do s:add_cert(c) end return s end})
for k, f in pairs(C) do x509[k] = f end x509.store = store M.x509 = part('x509', x509)
return M
