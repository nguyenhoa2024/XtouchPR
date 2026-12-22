-- require('openssl') — tập con tương thích của zhaozg/lua-openssl (https://zhaozg.github.io/lua-openssl/, README và thư mục test
-- của kho đó), tự viết; không kèm mã OpenSSL. Khối AES lấy từ nền tảng (CommonCrypto), chế độ khối và hàm băm ở extlibs.c.
-- Có: random, hex, base64, version, version_ge, list, error(s); cipher.* cho aes-128/192/256 ecb|cbc|ctr|cfb|ofb|gcm;
-- digest.* cho md5, sha1, sha224, sha256, sha384, sha512; hmac.*. Phần khác ném "openssl.<x>: chưa hỗ trợ trong XtouchPR".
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
table.sort(cipher_names)

local function lookup(alg, i, fn, names, nids, mt, kind)               -- -> đối tượng | nil, thông báo, 'unknown'
  if getmetatable(alg) == mt then return alg end
  local r
  if math.type(alg) == 'integer' then r = nids[alg]
  elseif type(alg) == 'string' then r = names[alg:lower()]
  else bad(i, fn, 'must be a string, NID number or asn1_object identity ' .. kind .. ' method', 3) end
  if r then return r end
  return nil, ('%s \'%s\': không có trong XtouchPR'):format(kind, tostring(alg)), 'unknown'
end
local function need_cipher(alg, fn)
  local c, e = lookup(alg, 1, fn, ciphers, by_nid, Cipher, 'cipher')
  if not c then bad(1, fn, e, 3) end
  return c
end
local function open_ctx(c, enc, key, iv, pad)
  local a = X.aes(c.mode, c.klen, enc)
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
  if kind == 1 then if arg == self._c.klen then return true end return fail(nil, 'openssl.cipher: AES không đổi được độ dài khoá', 6 << 23 | 130) end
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
local DN = {md5 = {4, 8}, sha1 = {64, 65}, sha224 = {675, 671}, sha256 = {672, 668}, sha384 = {673, 669}, sha512 = {674, 670}}
for _, h in ipairs(X.hashes) do
  local n = h.name
  local d = setmetatable({name = n:upper(), alg = n, size = h.size, block = h.block, nid = DN[n][1], pkey = DN[n][2]}, Md)
  digests[n], digests['rsa-' .. n], digests[(n:gsub('^sha(%d)', 'sha-%1'))], dnid[d.nid] = d, d, d, d
  if n:match('^sha%d%d%d') then digests[(n:gsub('^sha', 'sha2-'))] = d end
  digest_names[#digest_names + 1] = n
  digest_alias[#digest_alias + 1], digest_alias[#digest_alias + 2] = d.name, 'RSA-' .. d.name
end
local function need_digest(alg, fn, i)
  local d, e = lookup(alg, i or 1, fn, digests, dnid, Md, 'digest')
  if not d then bad(i or 1, fn, e, 3) end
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
function M.features() return {sm2 = false, sm3 = false, sm4 = false, rc2 = false, rc4 = false} end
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
return M
