-- lua-openssl against its own upstream: each line is what lua-openssl 0.11.1-1 (third_party/lua-openssl/README.provenance.md) with OpenSSL 1.1.1w and plain Lua 5.4.7 answered on a PC, 28 Dec 2026.
-- Every function of the module gets good arguments, no argument, '', seven times 'abc' and four tables. The full run had 2303 lines; three differ and are not here:
--   bn.tonumber(2^128): the integers of this engine wrap as in Lua 5.3, which is what the original does (Lua/lobject.c); x509.new(77): upstream names "argument #3" for every argument, corrected in moc.patch;
--   bio.file('abc'): depends on a file of that name.
-- The keys and the certificate were made for this test and open nothing.
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then
    if v:find('[^\t\n\r -~]') then local h = 5381 for i = 1, #v do h = (h * 33 + v:byte(i)) & 0xffffffff end return ('%d bytes %08x'):format(#v, h) end
    if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)):gsub('\\\n', '\\n') .. '' end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '... ' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
if require 'openssl'.version() == 'XtouchPR-subset' then return end
o = require 'openssl' bn = o.bn
function N(v) return v and bn.tostring(v) or v end
function kind(v) return (tostring(v):gsub(': 0x%x+', ''):gsub(' %(0x%x+%)', '')) end
local function unhex(s) return (s:gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end)) end
-- made for this test, used nowhere else: RSA 1024 (PKCS#1), its certificate "CN=xpr test" number 4660, an EC key prime256v1 (PKCS#8)
KD = unhex '3082025c02010002818100b62fff9ec3001272af8551b1bff3d51147798de76a80fa94c2ffcba42958bb183d26d11c322583beb5870553487c8adee6a0b3eb941ce6d5be22f63572a64986c5c781339a4d5f5cc2a372da561969af922466aca147207640a77e299a30a3ac122b1c06514cbc88cb97d38e8767847ed928a148f7912ab465425ab043e33f3b02030100010281800db0ebb7c595b2cd358d82472652af975dd4afaa4d61a5f319f859185c1713f04d602664c50bf6ab953eb152c1e6c214e026017f59a11663c7a71ef3834b25c93f8c1e2a152a6cd8c6321fecc7a84f9cc1ca236e42bb9c61e8bbb810ed60113c5b3e87de5978a3cc25c8f5e0e025fa7def6d6675a258371b81bc4330f4e14939024100d8c193a13b1c778781dcf479d0785889cd1be240aacad823a10971feca62c58448c8237df62846e4435e9ee68130faa579bfe63f4085842fa22e5a63a537334f024100d72c3336d1851caf9e158c6aa0b4b387508d5dad15bb613ef81b2c4f1f62a76615dac735cb6b4b3d02a1495a50300f4914cd015d5c4bfa53068f4d028b87ea55024100864f448c1655a8572607e4d10a7557df6361d0cb634937aeb41d672e8af7b30e2a0f21b6ee6dbca7ba7b0a19289a51e57150907a471fb46dd39fc7509152680f02405b7446e442d34fe8f8c8f1e0942399b6a6af1f24a4fafa8f3806dca35894a6cfc5f431fd94532b2c6844c317a6c3768bba529404e968c5a1aa4518173fd4e9ed02406f904cdaa16ba4ef2a8b0481439bdbce62dd8fb3e38a920168edb3ff3a1d61990eded89a9483dd80b788d0fe83270e33db3a6403faa563e55c542d96de8b6fb9'
CD = unhex '308201f23082015ba00302010202021234300d06092a864886f70d01010b050030133111300f06035504030c0878707220746573743020170d3236313232383038333032375a180f32313236313230343038333032375a30133111300f06035504030c08787072207465737430819f300d06092a864886f70d010101050003818d0030818902818100b62fff9ec3001272af8551b1bff3d51147798de76a80fa94c2ffcba42958bb183d26d11c322583beb5870553487c8adee6a0b3eb941ce6d5be22f63572a64986c5c781339a4d5f5cc2a372da561969af922466aca147207640a77e299a30a3ac122b1c06514cbc88cb97d38e8767847ed928a148f7912ab465425ab043e33f3b0203010001a3533051301d0603551d0e04160414af95d63f8d1112b1d0a6703ecb0adeec81884afa301f0603551d23041830168014af95d63f8d1112b1d0a6703ecb0adeec81884afa300f0603551d130101ff040530030101ff300d06092a864886f70d01010b050003818100101f1f5e366daedf2272bcc910655e662d140c02789243b52ce6f4580222333518afad98ccfa622921cef575eb9df54458c32acbf83cd6ccaf2579783d589bc61fad25bcf6f7ff92b230caf0e12c5495fa54f860de2257e992a591db992e94e22e07f558ad58ffcadd9c9dcd1aa8010bfbf5b80ffda88aaac675820a11018758'
ED = unhex '308187020100301306072a8648ce3d020106082a8648ce3d030107046d306b02010104205043edf39a145b7dbe6b46c515f1240d970f8c3c7a9567a3e21d49a43bc44517a14403420004768bbef928d9e6a38d000dc66bf7b6be2b0d883c88e355d139b8bd3fc348cec58d72487e2bba2a7a072381e2c82f6b46c754def920fc9538f6f668a097ec2284'
rsa = o.rsa.read(KD) pk = o.pkey.read(KD, true, 'der') pub = pk:get_public() ec = o.pkey.read(ED, true, 'der') cert = o.x509.read(CD, 'der')
function store() local s = o.x509.store.new({cert}) return s end
function K(t) if type(t) ~= 'table' then return t end local r = {} for k, v in pairs(t) do r[#r + 1] = tostring(k) .. ':' .. type(v) end table.sort(r) return table.concat(r, ' ') end
function X(s) return s and (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end      -- bytes, also when the module has no hex
function L(...) local t = table.pack(...) for i = 1, t.n do if type(t[i]) == "string" then t[i] = #t[i] end end return table.unpack(t, 1, t.n) end      -- lengths: what is inside is random
function T(...) local t = table.pack(...) for i = 1, t.n do if type(t[i]) == 'userdata' then t[i] = kind(t[i]) end end return table.unpack(t, 1, t.n) end
local function plain(s) return (s:gsub('%[string "[^\n]-"%]:%d+: ', ''):gsub('%[string \\"[^\n]-\\"%]:%d+: ', '')) end      -- the place of an error is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') o.clear_error() local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  upstream ' .. want .. '\n  ours     ' .. got end end end
check [==[
o.FIPS_mode() => false
o.FIPS_mode(false) => true
o.asn1.get_object('\48\3\2\1\5') => 16 , 0 , 3 , 5 , true
o.asn1.get_object('\48\3\2\1\5', 3) => 2 , 0 , 5 , 5 , false
o.asn1.get_object('\2\1\5') => 2 , 0 , 3 , 3 , false
o.asn1.get_object('\2\5\1') => nil , "arg #1 with error encoding" , 128
o.asn1.get_object('\48\3\2\1\5', 9) => ERR "[string \"return o.asn1.get_object('\\48\\3\\2\\1\\5', 9)\"]:1: bad argument #2 to 'get_object' (start out of length of asn1 string)"
(function() local a = o.asn1.new_object('CN') return kind(a), a:nid(), a:sn(), a:ln(), a:txt(true), a:name() end)() => "openssl.asn1_object" , 13 , "CN" , "commonName" , "2.5.4.3" , "CN" , "commonName"
(function() local a = o.asn1.new_object('2.5.4.3') return a:nid(), a:txt(true), a:txt() end)() => 13 , "2.5.4.3" , "commonName"
(function() local a = o.asn1.new_object(13) return a:nid(), a:name() end)() => 13 , "CN" , "commonName"
T(o.asn1.new_object('no such name')) => (none)
T(o.asn1.new_object(999999)) => (none)
(function() local a = o.asn1.new_object('1.2.3.4.5') return a:nid(), a:txt(true), X(a:i2d()) end)() => 0 , "1.2.3.4.5" , "06042a030405"
(function() local s = o.asn1.new_string('abc', o.asn1.UTF8STRING) return kind(s), s:type(), s:length(), s:data(), s:tostring(), X(s:i2d()) end)() => "openssl.asn1_string" , 12 , 3 , "abc" , "abc" , "0c03616263"
(function() local s = o.asn1.new_string('abc') return s:type(), s:length(), s:data(), X(s:i2d()) end)() => 12 , 3 , "abc" , "0c03616263"
(function() local s = o.asn1.new_string('') return s:type(), s:length(), s:data(), X(s:i2d()) end)() => 12 , 0 , "" , "0c00"
(function() local s = o.asn1.new_string('a\0c', o.asn1.OCTET_STRING) return s:type(), s:length(), X(s:data()), X(s:i2d()) end)() => 4 , 3 , "610063" , "0403610063"
T(o.asn1.new_string('abc', 'x')) => ERR "[string \"return T(o.asn1.new_string('abc', 'x'))\"]:1: bad argument #2 to 'new_string' (number expected, got string)"
T(o.asn1.new_string('abc', 9999)) => "openssl.asn1_string"
(function() local t = o.asn1.new_utctime(0) return kind(t), t:tostring(), t:data(), X(t:i2d()), t:get() end)() => "openssl.asn1_time" , "700101000000Z" , "700101000000Z" , "170d3730303130313030303030305a" , f:-28800.0
(function() local t = o.asn1.new_utctime(1700000000) return t:tostring(), t:data(), t:get() end)() => "231114221320Z" , "231114221320Z" , f:1699974800.0
(function() local t = o.asn1.new_utctime('231114221320Z') return t:tostring(), t:data(), t:get() end)() => "231114221320Z" , "231114221320Z" , f:1699974800.0
(function() local t = o.asn1.new_utctime() return kind(t), t:length() end)() => "openssl.asn1_time" , 13
o.asn1.txt2nid('CN'), o.asn1.txt2nid('commonName'), o.asn1.txt2nid('2.5.4.3'), o.asn1.txt2nid('nope'), o.asn1.txt2nid('sha256') => 13 , 13 , 13 , nil , 672
o.base64('hello'), o.base64('aGVsbG8=', false), o.base64(''), o.base64('', false), o.base64('\0\255'), o.base64(5) => "aGVsbG8=" , "hello" , nil , nil , "AP8=" , "NQ=="
o.base64(('x'):rep(60)), o.base64(('x'):rep(60), true, true), o.base64(('x'):rep(60), true, false) => "eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4" , "eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4" , "eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4\neHh4eHh4eHh4eHh4\n"
o.base64(o.base64(('x'):rep(60), true, false), false, false) == ('x'):rep(60), o.base64(o.base64(('x'):rep(60)), false) == ('x'):rep(60) => true , true
o.base64('a$b', false), o.base64('aGVsbG8', false), o.base64('====', false) => nil , "hel" , 1 bytes 0002b5a5
o.base64(o.bio.mem('hello')), o.base64(o.bio.mem('aGVsbG8='), false) => "aGVsbG8=" , "hello"
(function() local a, b = o.bio.pair() a:write('hi') return kind(a), kind(b), a:type(), b:pending(), b:read() end)() => "openssl.bio" , "openssl.bio" , "BIO pair" , 2 , "hi"
(function() local a, b = o.bio.pair(4) return a:write('123456'), b:read(), b:read() end)() => 4 , "1234" , ""
(function() local a, b = o.bio.pair(4, 9) return a:write('1234567890AB'), b:write('1234567890AB'), b:read(), a:read() end)() => 4 , 9 , "1234" , "123456789"
(function() local b = o.bio.file('/dev/null', 'r') return kind(b), b:type(), b:read() end)() => "openssl.bio" , "FILE pointer" , nil , 0
T(o.bio.file('/none/none')) => nil , "No such file or directory" , 33558530
T(o.bio.file('/dev/null', 'zz')) => nil , "Invalid argument" , 33558550
(function() local b = o.bio.filter('base64') local m = o.bio.mem() local c = b:push(m) c:write('hello') c:flush() return kind(b), b:type(), m:get_mem() end)() => "openssl.bio" , "base64 encoding" , "aGVsbG8=\n"
(function() local b = o.bio.filter('buffer') return kind(b), b:type() end)() => "openssl.bio" , "buffer"
(function() local b = o.bio.filter('md', 'sha256') local m = o.bio.mem() b:push(m) b:write('abc') return b:type(), kind(b:get_md()), X(b:gets()) end)() => "message digest" , "openssl.bio" , nil
(function() local k, v = ('k'):rep(16), ('i'):rep(16) local b = o.bio.filter('cipher', 'aes-128-cbc', k, v, true) local m = o.bio.mem() b:push(m) b:write('hello') b:flush() return b:type(), X(m:get_mem()), b:cipher_status() end)() => "cipher" , "a597fad1c9b3932effa04eee528c97c5" , true
(function() local k, v = ('k'):rep(16), ('i'):rep(16) local b = o.bio.filter('cipher', 'aes-128-cbc', k, v) local m = o.bio.mem() b:push(m) b:write('hello') b:flush() return b:type(), X(m:get_mem()), b:cipher_status() end)() => ERR "[string \"return (function() local k, v = ('k'):rep(16)...\"]:1: bad argument #5 to 'filter' (boolean expected, got no value)"
T(o.bio.filter('cipher', 'aes-128-cbc')) => ERR "[string \"return T(o.bio.filter('cipher', 'aes-128-cbc'...\"]:1: bad argument #3 to 'filter' (string expected, got no value)"
T(o.bio.filter('cipher', 'aes-128-cbc', 'k', 'v', true)) => "openssl.bio"
T(o.bio.filter('cipher', 'nope', 'k', 'v')) => ERR "[string \"return T(o.bio.filter('cipher', 'nope', 'k', ...\"]:1: bad argument #2 to 'filter' (must be a string, NID number or asn1_object identity cipher method)"
T(o.bio.filter('md', 'nope')) => ERR "[string \"return T(o.bio.filter('md', 'nope'))\"]:1: bad argument #2 to 'filter' (must be a string, NID number or asn1_object identity digest method)"
T(o.bio.filter('ssl')) => ERR "[string \"return T(o.bio.filter('ssl'))\"]:1: bad argument #2 to 'filter' (openssl.ssl expected)"
(function() local b = o.bio.fd(0) return kind(b), b:type() end)() => "openssl.bio" , "file descriptor"
(function() local b = o.bio.fd(-1) return kind(b), b:type() end)() => "openssl.bio" , "file descriptor"
(function() local b = o.bio.dgram(-1) return kind(b), b:type() end)() => "openssl.bio" , "datagram socket"
(function() local b = o.bio.accept('127.0.0.1:0') return kind(b), b:type() end)() => "openssl.bio" , "socket accept"
(function() local b = o.bio.accept(0) return kind(b), b:type() end)() => "openssl.bio" , "socket accept"
(function() local b = o.bio.connect('127.0.0.1:1', false) return kind(b), b:type() end)() => "openssl.bio" , "socket connect"
(function() local b = o.bio.connect({hostname = '127.0.0.1', port = '1'}, false) return kind(b), b:type() end)() => "openssl.bio" , "socket connect"
(function() local b, e = o.bio.connect('127.0.0.1:1', true) return b and kind(b), e end)() => nil , "Connection refused"
N(bn.__add('5', '7')), N(bn.__sub(5, 7)), N(bn.__mul(-3, '4')), N(bn.__div(50, 7)), N(bn.__mod(50, 7)), N(bn.__pow(2, 10)), N(bn.__unm(5)), N(bn.__unm(-5)), N(bn.__unm(0)) => "12" , "-2" , "-12" , "7" , "1" , "1024" , "-5" , "5" , "0"
bn.__eq(5, 5), bn.__eq(5, '5'), bn.__eq(5, 6), bn.__lt(5, 6), bn.__lt(6, 5), bn.__lt(-7, -6), bn.__lt(5, 5) => true , true , false , true , false , true , false
N(bn.__div(-50, 7)), N(bn.__mod(-50, 7)), N(bn.__div(50, -7)), N(bn.__mod(50, -7)), N(bn.mod(-50, 7)), N(bn.mod(50, 7)) => "-7" , "-1" , "-7" , "1" , "-1" , "1"
T(bn.__div(1, 0)) => "0"
T(bn.__mod(1, 0)) => "0"
T(bn.mod(1, 0)) => "0"
N(bn.__pow(2, 0)), N(bn.__pow(0, 0)), N(bn.__pow(2, 200)), N(bn.__pow(2, -1)) => "1" , "1" , "1606938044258990275541962092341162602522202993782792835301376" , "2"
N(bn.number('X1F')), N(bn.number('0x1F')), N(bn.number('-12')), N(bn.number('12abc')), N(bn.number('')), N(bn.number(1.0)), N(bn.number(math.maxinteger)), N(bn.number(math.mininteger)) => "31" , "0" , "-12" , "12" , "0" , "1" , "9223372036854775807" , "-9223372036854775808"
T(bn.number(1.5)) => "1"
T(bn.number({})) => ERR "[string \"return T(bn.number({}))\"]:1: bad argument #1 to 'number' (openssl.bn expected, got table)"
bn.isprime(bn.aprime(64)), bn.bits(bn.aprime(64)), bn.isprime(7), bn.isprime(8), bn.isprime(2), bn.isprime(1), bn.isprime(0), bn.isprime(-7), bn.isprime('170141183460469231731687303715884105727') => true , 64 , true , false , true , false , false , false , true
bn.bits(0), bn.bits(1), bn.bits(255), bn.bits(256), bn.bits(-256), bn.bits('X' .. ('F'):rep(64)) => 0 , 1 , 8 , 9 , 9 , 256
(function() local a, b = bn.divmod(50, 7) return N(a), N(b) end)() => "7" , "1"
(function() local a, b = bn.divmod(-50, 7) return N(a), N(b) end)() => "-7" , "-1"
(function() local a, b = bn.divmod(50, 0) return T(a, b) end)() => "0" , "0"
N(bn.gcd(48, 18)), N(bn.gcd(0, 5)), N(bn.gcd(-48, 18)), N(bn.gcd(17, 13)) => "6" , "5" , "6" , "1"
N(bn.invmod(3, 11)), N(bn.invmod(10, 17)) => "4" , "12"
T(bn.invmod(2, 4)) => "0"
T(bn.invmod(2, 0)) => "0"
bn.isneg(5), bn.isneg(-5), bn.isneg(0), bn.isneg('-1') => false , true , false , true
N(bn.powmod(4, 13, 497)), N(bn.powmod(2, 0, 7)), N(bn.powmod(2, 10, 1)), N(bn.powmod(3, 5, 8)) => "445" , "1" , "0" , "3"
T(bn.powmod(4, 13, 0)) => "0"
T(bn.powmod(4, -1, 7)) => "4"
N(bn.rmod(50, 7)), N(bn.rmod(-50, 7)), N(bn.rmod(50, -7)) => "1" , "6" , "1"
T(bn.rmod(50, 0)) => "0"
N(bn.sub(5, 7)), N(bn.sub('100', '1')), N(bn.sub(0, 0)) => "-2" , "99" , "0"
bn.tonumber(5), bn.tonumber(-5), bn.tonumber('123456789012345'), bn.tonumber(0) => f:5.0 , f:-5.0 , f:1.2345678901234e+14 , f:0.0
bn.number(5) == bn.number(5), bn.number(5) == bn.number(6), bn.number(5) < bn.number(6), bn.number(5) <= bn.number(5), bn.number(5) > 4, tostring(bn.number(5) - 9) => true , false , true , true , true , "-4"
X(o.cipher.encrypt('aes-128-cbc', 'hello', ('k'):rep(16), ('i'):rep(16))) => "a597fad1c9b3932effa04eee528c97c5"
X(o.cipher.encrypt('aes-128-cbc', '', ('k'):rep(16), ('i'):rep(16))) => "6a8f91e482e47d89b217168df38125a2"
X(o.cipher.encrypt('aes-128-cbc', 'hello', 'k', 'i')), X(o.cipher.encrypt('aes-128-cbc', 'hello')), X(o.cipher.encrypt('aes-128-cbc', 'hello', ('k'):rep(40), ('i'):rep(40))) => "99a47b87079fae3f6dbeb300f2c477ab" , "9834ed518cbc8fbe9af3c6ecb75eb8c0" , "a597fad1c9b3932effa04eee528c97c5"
T(o.cipher.encrypt('aes-128-cbc', 'hello', ('k'):rep(16), ('i'):rep(16), false)) => nil , "data not multiple of block length" , 101183626
X(o.cipher.encrypt('aes-128-cbc', ('h'):rep(16), ('k'):rep(16), ('i'):rep(16), false)) => "04299e021af60644bfb4046d30a5d91c"
o.cipher.decrypt('aes-128-cbc', o.cipher.encrypt('aes-128-cbc', 'hello', ('k'):rep(16), ('i'):rep(16)), ('k'):rep(16), ('i'):rep(16)) => "hello"
T(o.cipher.decrypt('aes-128-cbc', 'hello', ('k'):rep(16), ('i'):rep(16))) => nil , "wrong final block length" , 101077101
T(o.cipher.decrypt('aes-128-cbc', ('h'):rep(16), ('k'):rep(16), ('i'):rep(16))) => nil , "bad decrypt" , 101077092
X(o.cipher.cipher('aes-128-cbc', true, 'hello', ('k'):rep(16), ('i'):rep(16))) => "a597fad1c9b3932effa04eee528c97c5"
o.cipher.cipher('aes-128-cbc', false, o.cipher.cipher('aes-128-cbc', true, 'hello', ('k'):rep(16), ('i'):rep(16)), ('k'):rep(16), ('i'):rep(16)) => "hello"
X(o.cipher.encrypt('rc4', 'hello', 'key')), X(o.cipher.encrypt('des-ede3-cbc', 'hello', ('k'):rep(24), ('i'):rep(8))), X(o.cipher.encrypt('bf-cbc', 'hello', ('k'):rep(16), ('i'):rep(8))), X(o.cipher.encrypt('chacha20', 'hello', ('k'):rep(32), ('i'):rep(16))) => "7a4890b2c0" , "b1bd21eefd870e95" , "9ae3b749badb27dc" , "a187c32cd8"
X(o.cipher.encrypt(419, 'hello', ('k'):rep(16), ('i'):rep(16))), X(o.cipher.encrypt(o.asn1.new_object('aes-128-cbc'), 'hello', ('k'):rep(16), ('i'):rep(16))) => "a597fad1c9b3932effa04eee528c97c5" , "a597fad1c9b3932effa04eee528c97c5"
(function() local c = o.cipher.encrypt_new('aes-128-cbc', ('k'):rep(16), ('i'):rep(16)) return kind(c), X(c:update('hello')), X(c:final()) end)() => "openssl.evp_cipher_ctx" , "" , "a597fad1c9b3932effa04eee528c97c5"
(function() local c = o.cipher.decrypt_new('aes-128-cbc', ('k'):rep(16), ('i'):rep(16)) return kind(c), c:update(o.cipher.encrypt('aes-128-cbc', 'hello', ('k'):rep(16), ('i'):rep(16))), c:final() end)() => "openssl.evp_cipher_ctx" , "" , "hello"
(function() local c = o.cipher.new('aes-128-cbc', true, ('k'):rep(16), ('i'):rep(16)) return kind(c), X(c:update('hello')), X(c:final()) end)() => "openssl.evp_cipher_ctx" , "" , "a597fad1c9b3932effa04eee528c97c5"
(function() local c = o.cipher.new('aes-128-cbc', true, ('k'):rep(16), ('i'):rep(16), false) return X(c:update('hello')), T(c:final()) end)() => "" , nil , "data not multiple of block length" , 101183626
(function() local c = o.cipher.get('aes-128-cbc') return kind(c), c:info().name, c:info().block_size, c:info().key_length, c:info().iv_length, c:info().nid end)() => "openssl.evp_cipher" , "AES-128-CBC" , 16 , 16 , 16 , nil
(function() local c = o.cipher.get('AES128') return c:info().name end)() => "AES-128-CBC"
kind(o.cipher.get(419)) => "openssl.evp_cipher"
#o.cipher.list(), #o.cipher.list(true), #o.cipher.list(false), o.cipher.list()[1], o.cipher.list(false)[1] => 175 , 175 , 146 , "aes-128-cbc" , "aes-128-cbc"
table.concat(o.cipher.list(false), ' ') => str#1876:"aes-128-cbc aes-128-cbc-hmac-sha1 aes-128-cbc-hmac-sha256 aes-128-ccm aes-128-cf"
o.clear_error(), o.error(), select('#', o.error()) => nil , nil , 0
(function() o.pkey.read('zz') return o.error() end)() => (none)
(function() o.pkey.read('zz') return o.clear_error(), o.error() end)() => nil
o.error(218910881), o.error(0), o.error(1) => nil , nil
T(o.error('x')) => (none)
(function() o.pkey.read('zz') local e = o.errors() return (e:gsub('^%d+:', ''):gsub(':[^:]*:%d+:', ':FILE:')) end)() => ""
(function() o.clear_error() return o.errors() end)() => ""
(function() local c = o.cms.EncryptedData_encrypt('hello', ('k'):rep(16)) return kind(c), o.cms.EncryptedData_decrypt(c, ('k'):rep(16)) end)() => "openssl.cms" , "hello"
(function() local c = o.cms.EncryptedData_encrypt('hello', ('k'):rep(32), 'aes-256-cbc') return c:type(), o.cms.EncryptedData_decrypt(c, ('k'):rep(32)) end)() => openssl.asn1_object: PTR , "hello"
(function() local c = o.cms.EncryptedData_encrypt('hello', ('k'):rep(16)) return T(o.cms.EncryptedData_decrypt(c, 'bad')) end)() => nil , "bad decrypt" , 101077092
T(o.cms.EncryptedData_encrypt('hello', 'short')) => (none)
T(o.cms.EncryptedData_encrypt('hello', ('k'):rep(16), 'nope')) => ERR "[string \"return T(o.cms.EncryptedData_encrypt('hello',...\"]:1: bad argument #3 to 'EncryptedData_encrypt' (must be a string, NID number or asn1_object identity cipher method)"
(function() local c = o.cms.compress('hello') return T(c, o.cms.uncompress(c)) end)() => "openssl.cms" , "hello"
(function() local c = o.cms.compress('hello', 'zlib') return T(o.cms.uncompress(c)) end)() => "hello"
T(o.cms.compress('hello', 'nope')) => ERR "[string \"return T(o.cms.compress('hello', 'nope'))\"]:1: bad argument #2 to 'compress' (invalid option 'nope')"
(function() local c = o.cms.digest_create('hello') return kind(c), o.cms.digest_verify(c) end)() => "openssl.cms" , "hello"
(function() local c = o.cms.digest_create('hello', 'sha1') return c:type(), o.cms.digest_verify(c) end)() => openssl.asn1_object: PTR , "hello"
(function() local c = o.cms.digest_create('hello', 'sha1', o.cms.detached or 0x40) return T(o.cms.digest_verify(c, 'hello')) end)() => "hello"
(function() local c = o.cms.digest_create('hello', 'sha1', 0x40) return T(o.cms.digest_verify(c, 'other')) end)() => nil , "verification failure" , 772231326
X(o.cms.export(o.cms.digest_create('hello'), nil, 0, 'der')) => "305706092a864886f70d010705a04a3048020100300b0609608648016503040201301406092a864886f70d010701a007040568656c6c6f04202cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"
o.cms.export(o.cms.digest_create('hello'), nil, 0, 'pem') => "-----BEGIN CMS-----\nMFcGCSqGSIb3DQEHBaBKMEgCAQAwCwYJYIZIAWUDBAIBMBQGCSqGSIb3DQEHAaAH\nBAVoZWxsbwQgLPJNul+wow4m6DsqxbninhsWHlwfp0JecwQzYpOLmCQ=\n-----END CMS-----\n"
o.cms.export(o.cms.digest_create('hello', 'sha1'), 'hello') => "MIME-Version: 1.0\nContent-Disposition: attachment; filename=\"smime.p7m\"\nContent-Type: application/pkcs7-mime; name=\"smime.p7m\"\nContent-Transfer-Encoding: base64\n\nMEcGCSqGSIb3DQEHBaA6MDgCAQAwBwYFKw4DAhowFAYJKoZIhvcNAQcBoAcEBWhl\nbGxvBBSq9MYd3MXootq+3g87SCzZrqlDTQ==\n\n"
(function() local c = o.cms.read(o.cms.export(o.cms.digest_create('hello'), nil, 0, 'der')) return kind(c), o.cms.digest_verify(c) end)() => "openssl.cms" , "hello"
(function() local c = o.cms.read(o.cms.export(o.cms.digest_create('hello'), nil, 0, 'pem'), 'pem') return kind(c), o.cms.digest_verify(c) end)() => "openssl.cms" , "hello"
(function() local c = o.cms.read(o.cms.export(o.cms.digest_create('hello'), nil, 0, 'smime'), 'smime') return kind(c), o.cms.digest_verify(c) end)() => "openssl.cms" , "hello"
T(o.cms.export(o.cms.new())) => "MIME-Version: 1.0\nContent-Disposition: attachment; filename=\"smime.p7m\"\nContent-Type: application/pkcs7-mime; name=\"smime.p7m\"\nContent-Transfer-Encoding: base64\n\n\n"
T(o.cms.export(o.cms.new(), nil, 0, 'nope')) => ERR "[string \"return T(o.cms.export(o.cms.new(), nil, 0, 'n...\"]:1: bad argument #4 to 'export' (invalid option 'nope')"
kind(o.cms.new()) => "openssl.cms"
(function() local c = o.cms.sign(cert, pk, 'hello', {}, 0) return kind(c), o.cms.verify(c, {cert}, store()) end)() => "openssl.cms" , "hello"
(function() local c = o.cms.sign(cert, pk, 'hello', {}, 0) return T(o.cms.verify(c, {}, o.x509.store.new({}))) end)() => nil , "certificate verify error" , 772378724
(function() local c = o.cms.sign(cert, pk, 'hello', {}, 0) return T(o.cms.verify(c, {}, o.x509.store.new({}), nil, 0x20)) end)() => "hello"
T(o.cms.sign(cert, ec, 'hello', {})) => (none)
(function() local c = o.cms.encrypt('hello', {cert}) return T(c, o.cms.decrypt(c, pk, cert)) end)() => ERR "[string \"return (function() local c = o.cms.encrypt('h...\"]:1: bad argument #2 to 'encrypt' (key and keyid field must be string)"
(function() local c = o.cms.encrypt('hello', {cert, key = ('k'):rep(16), keyid = 'id', password = 'pw'}) return T(c, o.cms.decrypt(c, pk, cert)) end)() => "openssl.cms" , "hello"
(function() local c = o.cms.encrypt('hello', {cert, key = ('k'):rep(16), keyid = 'id', password = 'pw'}, 'aes-256-cbc') return T(o.cms.decrypt(c, pk, cert, nil, 0, {password = 'pw', key = ('k'):rep(16), keyid = 'id'})) end)() => "hello"
(function() local c = o.cms.encrypt('hello', {cert, key = ('k'):rep(16), keyid = 'id', password = 'pw'}) return T(o.cms.decrypt(c, ec, cert)) end)() => nil , "no matching recipient" , 772219012
(function() local d = o.dh.generate_parameters(64, 2) return T(d) end)() => "openssl.dh"
(function() local d = o.dh.generate_parameters(512, 5) local t = d:parse() return kind(d), K(t), t.bits, t.size, N(t.g), bn.bits(t.p) end)() => "openssl.dh" , "bits:number g:userdata p:userdata size:number" , 512 , 64 , "5" , 512
T(o.dh.generate_parameters(8)) => "openssl.dh"
T(o.dh.generate_parameters(1)) => nil , "bits too small" , 50909302
(function() local d = o.digest.get('sha256') return kind(d), d:info().name, d:info().size, d:info().block_size, d:info().nid end)() => "openssl.evp_digest" , "SHA256" , 32 , 64 , 672
kind(o.digest.get(672)), kind(o.digest.get(o.asn1.new_object('sha256'))), o.digest.get('RSA-SHA256'):info().name => "openssl.evp_digest" , "openssl.evp_digest" , "SHA256"
#o.digest.list(), #o.digest.list(true), #o.digest.list(false), table.concat(o.digest.list(false), ' ') => 59 , 59 , 22 , "blake2b512 blake2s256 md4 md5 md5-sha1 mdc2 ripemd160 sha1 sha224 sha256 sha3-224 sha3-256 sha3-384 sha3-512 sha384 sha512 sha512-224 sha512-256 shake128 shake256 sm3 whirlpool"
(function() local d = o.digest.new('sha256') d:update('a') d:update('bc') return kind(d), d:final() end)() => "openssl.evp_digest_ctx" , "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
(function() local d = o.digest.new('md5') d:update('abc') return X(d:final(true)) end)() => "900150983cd24fb0d6963f7d28e17f72"
(function() local d = o.digest.new('md5') return d:final() end)() => "d41d8cd98f00b204e9800998ecf8427e"
(function() local s = o.digest.signInit('sha256', pk) s:signUpdate('hello') local g = s:signFinal() local v = o.digest.verifyInit('sha256', pub) v:verifyUpdate('hello') return kind(s), kind(v), X(g), v:verifyFinal(g) end)() => "openssl.evp_digest_ctx" , "openssl.evp_digest_ctx" , "7df17a7b9655603832e6c96b4a625be92e4f536cbbe56dbb608a7dbdc9e06367c15f2704c4153a58a01f58dd231f602101f118c43aac07cefccf8f2827cb9518c379bf2eb7a9e6175a2976582418f9dcf610a34fc52bd17de21bee8de3dd1dc4fc00ccfafa5d659b8b5f42b00c22eeaf1f07ef676db5e25552dd2148322f4aae" , true
(function() local s = o.digest.signInit('sha256', pk) s:signUpdate('hello') local g = s:signFinal() local v = o.digest.verifyInit('sha256', pub) v:verifyUpdate('other') return T(v:verifyFinal(g)) end)() => nil , "bad signature" , 67702888
T(o.digest.signInit('sha256', pub)) => "openssl.evp_digest_ctx"
T(o.digest.signInit(nil, pk)) => "openssl.evp_digest_ctx"
T(o.digest.signInit('sha256', pk, nil)) => ERR "[string \"return T(o.digest.signInit('sha256', pk, nil)...\"]:1: bad argument #3 to 'signInit' (openssl.engine expected)"
T(o.ec.read('zz')) => nil
(function() local k = o.ec.read(ec:export('der', true)) return T(k) end)() => "openssl.ec_key"
(function() local k = ec:parse().ec return kind(k), T(o.ec.read(k:export())) end)() => "openssl.ec_key" , "openssl.ec_key"
o.hmac.hmac('sha256', 'hello', 'key'), X(o.hmac.hmac('sha256', 'hello', 'key', true)), o.hmac.hmac('md5', '', ''), o.hmac.hmac('sha1', 'hello', ('k'):rep(100)), o.hmac.hmac('sha1', 'hello', 'key', false) => "9307b3b915efb5171ff14d8cb55fbcc798c6c0ef1456d66ded1a6aa723a58b7b" , "9307b3b915efb5171ff14d8cb55fbcc798c6c0ef1456d66ded1a6aa723a58b7b" , "74e6f7298a9c2d168935f58c001bad88" , "43093d643d58f5665d256f47adaac024ed7ba08e" , "b34ceac4516ff23a143e61d79d0fa7a4fbe5f266"
T(o.hmac.hmac('nope', 'a', 'b')) => ERR "[string \"return T(o.hmac.hmac('nope', 'a', 'b'))\"]:1: bad argument #1 to 'hmac' (must be a string, NID number or asn1_object identity digest method)"
(function() local h = o.hmac.new('sha256', 'key') h:update('hel') h:update('lo') return kind(h), h:size(), h:final() end)() => "openssl.hmac_ctx" , 32 , "9307b3b915efb5171ff14d8cb55fbcc798c6c0ef1456d66ded1a6aa723a58b7b"
(function() local h = o.hmac.new('sha256', 'key') h:update('hello') return X(h:final(true)) end)() => "9307b3b915efb5171ff14d8cb55fbcc798c6c0ef1456d66ded1a6aa723a58b7b"
(function() local h = o.hmac.new('sha256', '') return h:final() end)() => "b613679a0814d9ec772f95d778c35fc5ff1697c493715653c6c712144292c5ad"
X(o.kdf.derive('1234567890', '0987654321', 'sha256', 4096, 32)), X(o.kdf.derive('pw', 'salt', 'sha1', 1, 20)), X(o.kdf.derive('pw', 'salt', 'sha256')), X(o.kdf.derive('', '', 'md5', 1, 1)) => "9360b91609732a73c15d974ff210b12faf3cf200cd1ceec2af184aa65b4d2659" , "95c9338ea3a049dc400b5ed6617b5c45bdda0c14" , "0a38253555ce37f5c72a6b703f996814ebf241f203af146e93dcdeb031c5567e" , "9c"
T(o.kdf.derive('pw', 'salt', 'sha256', 0, 16)) => 16 bytes 18f6da14
T(o.kdf.derive('pw', 'salt', 'sha256', 1, 257)) => ERR "[string \"return T(o.kdf.derive('pw', 'salt', 'sha256',...\"]:1: bad argument #5 to 'derive' (out of support range, limited to 256)"
X(o.kdf.derive('pw', 'salt', 'sha256', 1, 0)) => ""
T(o.kdf.derive('pw', 'salt', 'nope')) => ERR "[string \"return T(o.kdf.derive('pw', 'salt', 'nope'))\"]:1: bad argument #3 to 'derive' (must be a string, NID number or asn1_object identity digest method)"
T(o.kdf.derive('pw', 'salt', 'sha256', '10', '16')) => 16 bytes e897ea29
K((o.lhash_read(o.bio.mem('[a]\nb=c\nd=e\n')):parse())), o.lhash_read('[a]\nb=c\n'):get_string('a', 'b'), o.lhash_read('n=5\n'):get_number('default', 'n') => "a:table default:table" , "c" , 5
o.lhash_read('[a]\nb=c\n'):export() => "[a] b=c\n[[default]]\n[[a]]\n"
T(o.lhash_read('')) => "openssl.lhash"
T(o.lhash_read('[a')) => ERR "[string \"return T(o.lhash_read('[a'))\"]:1: bad argument #1 to 'lhash_read' (ERROR at LINE 1)"
T(o.lhash_read('a\nb')) => ERR "[string \"return T(o.lhash_read('a\\nb'))\"]:1: bad argument #1 to 'lhash_read' (ERROR at LINE 1)"
K(o.list and o.list('digests') and {}), #o.list('digests') > 20, #o.list('ciphers') > 20 => "" , true , true
table.concat(o.list('digests'), ' ') => str#808:"RSA-MD4 RSA-MD5 RSA-MDC2 RSA-RIPEMD160 RSA-SHA1 RSA-SHA1-2 RSA-SHA224 RSA-SHA256"
table.concat(o.list('pkeys'), ' ') => ""
table.concat(o.list('disabled'), ' ') => ERR "[string \"return table.concat(o.list('disabled'), ' ')\"]:1: bad argument #1 to 'list' (invalid option 'disabled')"
T(o.list('nope')) => ERR "[string \"return T(o.list('nope'))\"]:1: bad argument #1 to 'list' (invalid option 'nope')"
(function() local b = o.ocsp.basicresp_new() return T(b) end)() => "openssl.ocsp_basicresp"
(function() local i = o.ocsp.certid_new(cert, cert) local t = i:info() return kind(i), K(t), N(t.serialNumber and t.serialNumber.bn and t.serialNumber:bn()) end)() => "openssl.ocsp_certid" , "hashAlgorithm:userdata issuerKeyHash:userdata issuerNameHash:userdata serialNumber:userdata" , "4660"
(function() local i = o.ocsp.certid_new(bn.number(77), cert, 'sha1') return kind(i), K(i:info()) end)() => "openssl.ocsp_certid" , "hashAlgorithm:userdata issuerKeyHash:userdata issuerNameHash:userdata serialNumber:userdata"
T(o.ocsp.certid_new(nil, cert)) => ERR "[string \"return T(o.ocsp.certid_new(nil, cert))\"]:1: bad argument #1 to 'certid_new' (need openssl.x509 or openssl.bn object)"
T(o.ocsp.certid_new(cert, cert, 'nope')) => ERR "[string \"return T(o.ocsp.certid_new(cert, cert, 'nope'...\"]:1: bad argument #3 to 'certid_new' (must be a string, NID number or asn1_object identity digest method)"
(function() local r = o.ocsp.request_new() return kind(r), K(r:parse()), r:is_signed() end)() => "openssl.ocsp_request" , "extensions:table requestList:table" , false
(function() local r = o.ocsp.request_new('nonce') r:add(o.ocsp.certid_new(cert, cert, 'sha1')) local d = r:export(false) local q = o.ocsp.request_read(d) return X(d), kind(q), X(q:export(false)) == X(d) end)() => "305d305b303f303d303b300906052b0e03021a050004149329d739fbf210239242118b81dd51142b85cda20414af95d63f8d1112b1d0a6703ecb0adeec81884afa02021234a2183016301406092b0601050507300102040704056e6f6e6365" , "openssl.ocsp_request" , true
(function() local r = o.ocsp.request_new('nonce') local d = r:export(true) local q = o.ocsp.request_read(d, true) return d, kind(q) end)() => "-----BEGIN OCSP REQUEST-----\nMB4wHDAAohgwFjAUBgkrBgEFBQcwAQIEBwQFbm9uY2U=\n-----END OCSP REQUEST-----\n" , "openssl.ocsp_request"
T(o.ocsp.request_read('zz')) => (none)
T(o.ocsp.request_read('zz', true)) => (none)
(function() local s = o.pkcs12.export(cert, pk, 'pw', 'name') local t = o.pkcs12.read(s, 'pw') return type(s), K(t), kind(t.cert), kind(t.pkey), t.cert:export('der') == CD, t.pkey:export('der') == pk:export('der') end)() => "string" , "cert:userdata pkey:userdata" , "openssl.x509" , "openssl.evp_pkey" , true , true
(function() local s = o.pkcs12.export(cert, pk, 'pw', 'name', {cert}) local t = o.pkcs12.read(s, 'pw') return K(t), type(t.extracerts), #t.extracerts end)() => "cert:userdata extracerts:table pkey:userdata" , "table" , 1
(function() local s = o.pkcs12.export(cert, pk, 'pw', {cert}, true) return K(o.pkcs12.read(s, 'pw')) end)() => "cert:userdata extracerts:table pkey:userdata"
(function() local s = o.pkcs12.export(cert, pk, '') return K(o.pkcs12.read(s, '')) end)() => "cert:userdata pkey:userdata"
(function() local s = o.pkcs12.export(cert, pk, 'pw') return T(o.pkcs12.read(s, 'no')) end)() => (none)
T(o.pkcs12.export(cert, pub, 'pw')) => ERR "[string \"return T(o.pkcs12.export(cert, pub, 'pw'))\"]:1: bad argument #2 to 'export' (must be private key)"
T(o.pkcs12.export(cert, ec, 'pw')) => ERR "[string \"return T(o.pkcs12.export(cert, ec, 'pw'))\"]:1: private key does not correspond to cert"
T(o.pkcs12.export(cert, pk, 'pw', {1})) => ERR "[string \"return T(o.pkcs12.export(cert, pk, 'pw', {1})...\"]:1: bad argument #-1 to 'export' (openssl.x509 expected)"
T(o.pkcs12.export(cert, pk)) => ERR "[string \"return T(o.pkcs12.export(cert, pk))\"]:1: bad argument #3 to 'export' (string expected, got no value)"
(function() local p = o.pkcs7.encrypt('hello', {cert}) return kind(p), o.pkcs7.decrypt(p, cert, pk) end)() => "openssl.pkcs7" , "hello"
(function() local p = o.pkcs7.encrypt('hello', {cert}, 'aes-256-cbc') return p:type(), o.pkcs7.decrypt(p, cert, pk) end)() => "pkcs7-envelopedData" , "hello"
(function() local p = o.pkcs7.encrypt('hello', {cert}) return T(o.pkcs7.decrypt(p, cert, ec)) end)() => (none)
(function() local p = o.pkcs7.encrypt('hello', {}) return T(p) end)() => "openssl.pkcs7"
T(o.pkcs7.encrypt('hello', {cert}, 'nope')) => ERR "[string \"return T(o.pkcs7.encrypt('hello', {cert}, 'no...\"]:1: bad argument #3 to 'encrypt' (must be a string, NID number or asn1_object identity cipher method)"
(function() local r = {} for i, n in ipairs {'data', 'signed', 'enveloped', 'signedAndEnveloped', 'digest', 'encrypted'} do local ok, p = pcall(o.pkcs7.new, n) r[i] = n .. '=' .. tostring(ok) .. ':' .. (ok and p and (kind(p) .. table.concat({p:type()}, '/')) or tostring(p)) end return table.concat(r, ' ') end)() => "data=true:nil signed=true:openssl.pkcs7pkcs7-signedData/pkcs7-signedData enveloped=true:nil signedAndEnveloped=true:nil digest=true:openssl.pkcs7pkcs7-digestData/pkcs7-digestData encrypted=true:nil"
T(o.pkcs7.new('signed', 'signed')) => "openssl.pkcs7"
T(o.pkcs7.new('signed', 'nope')) => ERR "[string \"return T(o.pkcs7.new('signed', 'nope'))\"]:1: bad argument #2 to 'new' (invalid option 'nope')"
(function() local p = o.pkcs7.sign('hello', cert, pk) local d = p:export('der') local q = o.pkcs7.read(d) return kind(p), kind(q), o.pkcs7.verify(q, {cert}, store()) end)() => "openssl.pkcs7" , "openssl.pkcs7" , "hello"
(function() local p = o.pkcs7.sign('hello', cert, pk) local q, x = o.pkcs7.read(p:export('smime'), 'smime') return kind(q), x end)() => "openssl.pkcs7" , nil
(function() local p = o.pkcs7.sign('hello', cert, pk) local q, x = o.pkcs7.read(p:export('pem'), 'pem') return kind(q), x end)() => "openssl.pkcs7" , nil
(function() local p = o.pkcs7.sign('hello', cert, pk, nil, o.pkcs7.DETACHED) return o.pkcs7.verify(p, {cert}, store(), 'hello', o.pkcs7.DETACHED), T(o.pkcs7.verify(p, {cert}, store(), 'other', o.pkcs7.DETACHED)) end)() => true
(function() local p = o.pkcs7.sign('hello', cert, pk) return T(o.pkcs7.verify(p, {cert}, o.x509.store.new({}))) end)() => (none)
(function() local p = o.pkcs7.sign('hello', cert, pk) return T(o.pkcs7.verify(p)) end)() => (none)
T(o.pkcs7.sign('hello', cert, ec)) => ERR "[string \"return T(o.pkcs7.sign('hello', cert, ec))\"]:1: bad argument #3 to 'sign' (sigcert and private key not match)"
T(o.pkcs7.read('zz')) => (none)
T(o.pkcs7.read('zz', 'nope')) => ERR "[string \"return T(o.pkcs7.read('zz', 'nope'))\"]:1: bad argument #2 to 'read' (invalid option 'nope')"
o.pkey.bits(pk), o.pkey.bits(pub), o.pkey.bits(ec) => 1024 , 1024 , 256
(function() local c = o.pkey.ctx_new('RSA') return T(c) end)() => nil
T(o.pkey.ctx_new('nope')) => ERR "[string \"return T(o.pkey.ctx_new('nope'))\"]:1: bad argument #1 to 'ctx_new' (invalid public key algorithm)"
T(o.pkey.ctx_new(6)) => "openssl.evp_pkey_ctx"
o.pkey.decrypt(pk, o.pkey.encrypt(pub, 'hello')), o.pkey.decrypt(pk, o.pkey.encrypt(pub, 'hello', 'oaep'), 'oaep'), o.pkey.decrypt(pk, o.pkey.encrypt(pub, '')) => "hello" , "hello" , ""
#o.pkey.encrypt(pub, 'hello'), #o.pkey.encrypt(pk, 'hello', 'pkcs1') => 128 , 128
T(o.pkey.encrypt(pub, ('x'):rep(118))) => (none)
T(o.pkey.encrypt(pub, 'x', 'no')) => (none)
X(o.pkey.encrypt(pub, ('x'):rep(128), 'no')) => "011b193d23c10e8a9248eca8d62371ed484493d96450b2742938698071a0311ac37b95fa1e919ddb20f67f394bdfdebeca7d1d5fec7b6b06a83bfc0d96b4fdc5127d4b7cc9ee9eb6c74f212de4ca7a6a6cfe549b8da90cd97893bdba23bfab5fe9c790a7ef76fdfea17660c2683b94eed6b763858c9683e0c7a267878243ba48"
T(o.pkey.encrypt(pub, 'x', 'nope')) => ERR "[string \"return T(o.pkey.encrypt(pub, 'x', 'nope'))\"]:1: bad argument #3 to 'encrypt' (invalid option 'nope')"
T(o.pkey.encrypt(ec, 'x')) => ERR "[string \"return T(o.pkey.encrypt(ec, 'x'))\"]:1: bad argument #1 to 'encrypt' (EVP_PKEY must be of type RSA or RSA2)"
T(o.pkey.decrypt(pk, 'x')) => (none)
T(o.pkey.decrypt(pub, ('x'):rep(128))) => (none)
(function() local e2 = o.pkey.new('ec', 'prime256v1') return #o.pkey.derive(ec, e2), o.pkey.derive(ec, e2) == o.pkey.derive(e2, ec) end)() => 32 , true
X(o.pkey.derive(ec, ec:get_public())) => "b67c024ce09c2d1834739d1fd6436def4697acaa5c0f305277a4ebf3c18a1089"
T(o.pkey.derive(pk, pk)) => ERR "[string \"return T(o.pkey.derive(pk, pk))\"]:1: bad argument #1 to 'derive' (only support DH, EC, X25519 or X448 private key)"
T(o.pkey.derive(ec, pk)) => ERR "[string \"return T(o.pkey.derive(ec, pk))\"]:1: bad argument #2 to 'derive' (mismatch key type)"
o.pkey.export(pk) == pk:export('pem'), X(o.pkey.export(pk, 'der', true)) == X(KD), o.pkey.export(pub), X(o.pkey.export(pub, 'der')) => true , true , "-----BEGIN PUBLIC KEY-----\nMIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQC2L/+ewwAScq+FUbG/89URR3mN\n52qA+pTC/8ukKVi7GD0m0RwyJYO+tYcFU0h8it7moLPrlBzm1b4i9jVypkmGxceB\nM5pNX1zCo3LaVhlpr5IkZqyhRyB2QKd+KZowo6wSKxwGUUy8iMuX046HZ4R+2Sih\nSPeRKrRlQlqwQ+M/OwIDAQAB\n-----END PUBLIC KEY-----\n" , str#324:"30819f300d06092a864886f70d010101050003818d0030818902818100b62fff9ec3001272af8551"
o.pkey.export(pk, 'pem', true):match('^[^\n]+'), o.pkey.export(pk, 'pem', false):match('^[^\n]+'), o.pkey.export(ec, 'pem', true):match('^[^\n]+'), o.pkey.export(ec):match('^[^\n]+'), o.pkey.export(pk, 'pem', false, 'pw'):match('^[^\n]+'), o.pkey.export(pk, 'pem', true, 'pw'):match('^[^\n]+\n[^\n]+') => "-----BEGIN RSA PRIVATE KEY-----" , "-----BEGIN PRIVATE KEY-----" , "-----BEGIN EC PRIVATE KEY-----" , "-----BEGIN PRIVATE KEY-----" , "-----BEGIN ENCRYPTED PRIVATE KEY-----" , "-----BEGIN RSA PRIVATE KEY-----\nProc-Type: 4,ENCRYPTED"
(function() local e = o.pkey.export(pk, 'pem', false, 'pw') return T(o.pkey.read(e, true, 'pem', 'pw')), T(o.pkey.read(e, true, 'pem', 'no')) end)() => "openssl.evp_pkey" , nil , "bad decrypt" , 101077092
T(o.pkey.export(pk, 'nope')) => ERR "[string \"return T(o.pkey.export(pk, 'nope'))\"]:1: bad argument #2 to 'export' (invalid option 'nope')"
T(o.pkey.export(pk, 'smime')) => ERR "[string \"return T(o.pkey.export(pk, 'smime'))\"]:1: bad argument #2 to 'export' (only accept pem or der, default is pem)"
kind(o.pkey.get_public(pk)), o.pkey.is_private(o.pkey.get_public(pk)), o.pkey.is_private(pk), o.pkey.is_private(ec) => "openssl.evp_pkey" , false , true , true
(function() local k = o.pkey.new('rsa', 512, 3) return kind(k), k:bits(), k:is_private(), N(k:parse().rsa:parse().e) end)() => "openssl.evp_pkey" , 512 , true , "3"
(function() local k = o.pkey.new('ec', 'secp384r1') return kind(k), k:bits(), k:is_private() end)() => "openssl.evp_pkey" , 384 , true
(function() local k = o.pkey.new('dsa', 512) return kind(k), k:bits(), k:is_private() end)() => "openssl.evp_pkey" , 512 , true
T(o.pkey.new('rsa', 512, -1)) => ERR "[string \"return T(o.pkey.new('rsa', 512, -1))\"]:1: bad argument #3 to 'new' (e must be positive integer)"
T(o.pkey.new('ec', 'nope')) => ERR "[string \"return T(o.pkey.new('ec', 'nope'))\"]:1: failed to get ec_group object"
T(o.pkey.new('nope')) => ERR "[string \"return T(o.pkey.new('nope'))\"]:1: not support nope!!!!"
T(o.pkey.new(rsa)) => "openssl.evp_pkey"
(function() local t = rsa:parse() local k = o.pkey.new({alg = 'rsa', n = t.n, e = t.e}) return T(k, k and k:bits(), k and k:is_private()) end)() => "openssl.evp_pkey" , 1024 , false
T(o.pkey.new({alg = 'nope'})) => (none)
(function() local d, e, v = o.pkey.seal(pub, 'hello') return #d, #e, #v, o.pkey.open(pk, d, e, v) end)() => 16 , 128 , 16 , "hello"
(function() local d, e, v = o.pkey.seal({pub, pub}, 'hello', 'aes-256-cbc') return #d, type(e), #e, #v, o.pkey.open(pk, d, e[2], v, 'aes-256-cbc') end)() => 16 , "table" , 2 , 16 , "hello"
T(o.pkey.seal({}, 'hello')) => ERR "[string \"return T(o.pkey.seal({}, 'hello'))\"]:1: bad argument #1 to 'seal' (empty array)"
T(o.pkey.seal({pub, 5}, 'hello')) => ERR "[string \"return T(o.pkey.seal({pub, 5}, 'hello'))\"]:1: bad argument #-1 to 'seal' (openssl.evp_pkey expected)"
T(o.pkey.read('zz')) => nil , "no start line" , 151584876
T(o.pkey.read('')) => nil , "no start line" , 151584876
T(o.pkey.read(KD, true, 'der')), T(o.pkey.read(KD, false, 'der')), T(o.pkey.read(pub:export(), false)), T(o.pkey.read(pub:export('der'), false, 'der')), T(o.pkey.read(KD, true)) => "openssl.evp_pkey" , nil , "openssl.evp_pkey" , "openssl.evp_pkey" , "openssl.evp_pkey"
T(o.pkey.read(KD, 'x', 'der')) => ERR "[string \"return T(o.pkey.read(KD, 'x', 'der'))\"]:1: bad argument #2 to 'read' (boolean expected, got string)"
X(o.pkey.sign(pk, 'hello')), X(o.pkey.sign(pk, 'hello', 'sha1')), o.pkey.verify(pub, 'hello', o.pkey.sign(pk, 'hello')), T(o.pkey.verify(pub, 'other', o.pkey.sign(pk, 'hello'))) => "7df17a7b9655603832e6c96b4a625be92e4f536cbbe56dbb608a7dbdc9e06367c15f2704c4153a58a01f58dd231f602101f118c43aac07cefccf8f2827cb9518c379bf2eb7a9e6175a2976582418f9dcf610a34fc52bd17de21bee8de3dd1dc4fc00ccfafa5d659b8b5f42b00c22eeaf1f07ef676db5e25552dd2148322f4aae" , "b0c5f20e2b8477be9cf1fcfdf1cfaf17816b35d889ac32397afab4663552c09d032d66cbaf3b5865f8f8283709c9d04bdecf7f7351fabcfb5f51ba788914c87e5c1cb3578f49bb0aac25610d1bfad6db7ea25c3abfc6d026905f971a9a2160e1f6544427191f2dcb5c17dfb84799c84b0202128477823168bf0a0c5b56577538" , true , nil , "bad signature" , 67702888
o.pkey.verify(ec, 'hello', o.pkey.sign(ec, 'hello', 'sha256'), 'sha256'), T(o.pkey.verify(ec, 'other', o.pkey.sign(ec, 'hello', 'sha256'), 'sha256')) => true , nil , "UNKNOWN ERROR" , nil
T(o.pkey.verify(pub, 'hello', 'bad')) => nil , "wrong signature length" , 67702903
T(o.pkey.sign(pk, 'hello', 'nope')) => ERR "[string \"return T(o.pkey.sign(pk, 'hello', 'nope'))\"]:1: bad argument #3 to 'sign' (must be a string, NID number or asn1_object identity digest method)"
o.rand_status() => true
#o.random(1), #o.random(16), #o.random(16, true), #o.random(16, false), o.random(16) ~= o.random(16) => 1 , 16 , 16 , 16 , true
o.rsa.decrypt(rsa, o.rsa.encrypt(rsa, 'hello', 'pkcs1', false)), o.rsa.decrypt(rsa, o.rsa.encrypt(rsa, 'hello'), 'pkcs1', false), o.rsa.decrypt(rsa, o.rsa.encrypt(rsa, 'hello', 'oaep', false), 'oaep', true) => "hello" , "hello" , "hello"
X(o.rsa.encrypt(rsa, 'hello')), X(o.rsa.encrypt(rsa, ('x'):rep(128), 'no', true)) => "0ee592e76b2b51efc373b7bda069b52f4e85ac7bfb86ad8c94064f1d437aa2d97fa829d99d13b21ed41dfa080863f716a4d5d1422a99ab3e4e56001539893dda6e2dc592bef69b3f91fd8aa982f62509082e96d48fd3c746d582af04d6778d139fd200f03845addfb02d3ad51ae40d2c5280967ced58041ddceb428cd24a1306" , "899e801c8a56d4e4f320caeb83f351daaee80dc1705abd797a6a3511c08c73110a316c3a49340dfead0ee65053d9f9c0c773974407d99771cbc38a09484a0a99a973030c31dbaee920514d6a9ff10451494bd0203b15506a55fff42efa9f7d4b64089d35b4a56119d5bc898f2a4279be9ff0275281a8f28fda7834024c0f5b19"
T(o.rsa.encrypt(rsa, ('x'):rep(118))) => nil , "data too large for key size" , 67551342
T(o.rsa.encrypt(rsa, 'x', 'nope')) => ERR "[string \"return T(o.rsa.encrypt(rsa, 'x', 'nope'))\"]:1: bad argument #3 to 'encrypt' (invalid option 'nope')"
T(o.rsa.decrypt(rsa, 'x')) => nil , "pkcs decoding error" , 67571871
o.rsa.export(rsa) == KD, X(o.rsa.export(rsa, false)), o.rsa.export(rsa, true) == KD => true , str#324:"30819f300d06092a864886f70d010101050003818d0030818902818100b62fff9ec3001272af8551" , true
(function() local t = o.rsa.parse(rsa) return K(t), t.bits, t.size, N(t.e), bn.tohex and bn.tohex(t.n) end)() => "bits:number d:userdata dmp1:userdata dmq1:userdata e:userdata iqmp:userdata n:userdata p:userdata q:userdata size:number" , 1024 , 128 , "65537" , "B62FFF9EC3001272AF8551B1BFF3D51147798DE76A80FA94C2FFCBA42958BB183D26D11C322583BEB5870553487C8ADEE6A0B3EB941CE6D5BE22F63572A64986C5C781339A4D5F5CC2A372DA561969AF922466ACA147207640A77E299A30A3AC122B1C06514CBC88CB97D38E8767847ED928A148F7912AB465425AB043E33F3B"
T(o.rsa.read(KD)), T(o.rsa.read(o.rsa.export(rsa, false), false)), T(o.rsa.read(KD, false)), T(o.rsa.read('zz')) => "openssl.rsa" , "openssl.rsa" , nil
X(o.rsa.sign(rsa, o.digest.digest('sha256', 'hello', true))), o.rsa.verify(rsa, o.digest.digest('sha256', 'hello', true), o.rsa.sign(rsa, o.digest.digest('sha256', 'hello', true))) => "7df17a7b9655603832e6c96b4a625be92e4f536cbbe56dbb608a7dbdc9e06367c15f2704c4153a58a01f58dd231f602101f118c43aac07cefccf8f2827cb9518c379bf2eb7a9e6175a2976582418f9dcf610a34fc52bd17de21bee8de3dd1dc4fc00ccfafa5d659b8b5f42b00c22eeaf1f07ef676db5e25552dd2148322f4aae" , true
T(o.rsa.sign(rsa, 'short', 'sha256')) => 128 bytes 1b021ee7
T(o.rsa.verify(rsa, ('x'):rep(32), 'bad')) => false
T(o.rsa.verify(rsa, ('x'):rep(32), o.rsa.sign(rsa, ('y'):rep(32)))) => false
T(o.srp.get_default_gN('1024')), T(o.srp.get_default_gN('8192')), T(o.srp.get_default_gN('nope')) => "openssl.srp_gn" , "openssl.srp_gn" , nil
(function() local r = {} for i, p in ipairs {'TLS', 'TLS_server', 'TLS_client', 'SSLv23', 'TLSv1_2', 'TLSv1', 'DTLS', 'DTLSv1_2', 'SSLv3', 'nope'} do local ok, c = pcall(o.ssl.ctx_new, p) r[i] = p .. '=' .. tostring(ok) .. ':' .. (ok and kind(c) or tostring(c)) end return table.concat(r, ' ') end)() => str#1106:"TLS=true:openssl.ssl_ctx TLS_server=true:openssl.ssl_ctx TLS_client=true:openssl"
T(o.ssl.ctx_new('TLS', 'ECDHE-RSA-AES128-GCM-SHA256')) => "openssl.ssl_ctx"
T(o.ssl.ctx_new('TLS', 'nope')) => ERR "[string \"return T(o.ssl.ctx_new('TLS', 'nope'))\"]:1: bad argument #2 to 'ctx_new' (Error to set cipher list)"
(function() local q = o.ts.req_new() return kind(q), K(q:info()), q:version(), q:cert_req() end)() => "openssl.ts_req" , "cert_req:boolean msg_imprint:table version:number" , 1 , false
(function() local c = o.ts.resp_ctx_new(cert, pk) return T(c) end)() => ERR "[string \"return (function() local c = o.ts.resp_ctx_ne...\"]:1: bad argument #3 to 'resp_ctx_new' (need openssl.asn1_object, nid string or number)"
T(o.ts.resp_ctx_new(cert, pk, '1.2.3.4')) => nil
T(o.ts.resp_ctx_new(cert, ec)) => ERR "[string \"return T(o.ts.resp_ctx_new(cert, ec))\"]:1: bad argument #3 to 'resp_ctx_new' (need openssl.asn1_object, nid string or number)"
(function() local x = o.x509.new() return kind(x), x:version(), N(x:serial()) end)() => "openssl.x509" , 2 , "0"
(function() local x = o.x509.new(bn.number('123456789012345678901234567890')) return N(x:serial()) end)() => "18"
(function() local x = o.x509.read(CD) return kind(x), N(x:serial()), x:subject():oneline(), x:export('der') == CD end)() => "openssl.x509" , "1234" , "/CN=xpr test" , true
(function() local x = o.x509.read(cert:export('pem'), 'pem') return kind(x), x:export() end)() => "openssl.x509" , str#737:"-----BEGIN CERTIFICATE-----\nMIIB8jCCAVugAwIBAgICEjQwDQYJKoZIhvcNAQELBQAwEzERMA8G"
T(o.x509.read('zz')) => nil , "no start line" , 151584876
T(o.x509.read(CD, 'pem')) => nil , "no start line" , 151584876
T(o.x509.read(CD, 'nope')) => ERR "[string \"return T(o.x509.read(CD, 'nope'))\"]:1: bad argument #2 to 'read' (invalid option 'nope')"
T(o.FIPS_mode()) => false
T(o.FIPS_mode('')) => ERR "[string \"return T(o.FIPS_mode(''))\"]:1: bad argument #1 to 'FIPS_mode' (boolean expected, got string)"
T(o.FIPS_mode('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.FIPS_mode('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'FIPS_mode' (boolean expected, got string)"
T(o.FIPS_mode({},{},{},{})) => ERR "[string \"return T(o.FIPS_mode({},{},{},{}))\"]:1: bad argument #1 to 'FIPS_mode' (boolean expected, got table)"
T(o.asn1.get_object()) => ERR "[string \"return T(o.asn1.get_object())\"]:1: bad argument #1 to 'get_object' (string expected, got no value)"
T(o.asn1.get_object('')) => ERR "[string \"return T(o.asn1.get_object(''))\"]:1: bad argument #2 to 'get_object' (start out of length of asn1 string)"
T(o.asn1.get_object('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.asn1.get_object('abc','abc','abc',...\"]:1: bad argument #2 to 'get_object' (number expected, got string)"
T(o.asn1.get_object({},{},{},{})) => ERR "[string \"return T(o.asn1.get_object({},{},{},{}))\"]:1: bad argument #1 to 'get_object' (string expected, got table)"
T(o.asn1.new_object()) => "openssl.asn1_object"
T(o.asn1.new_object('')) => (none)
T(o.asn1.new_object('abc','abc','abc','abc','abc','abc','abc')) => (none)
T(o.asn1.new_object({},{},{},{})) => ERR "[string \"return T(o.asn1.new_object({},{},{},{}))\"]:1: bad argument #1 to 'new_object' (not have oid field or is not string)"
T(o.asn1.new_string()) => ERR "[string \"return T(o.asn1.new_string())\"]:1: bad argument #1 to 'new_string' (string expected, got no value)"
T(o.asn1.new_string('')) => "openssl.asn1_string"
T(o.asn1.new_string('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.asn1.new_string('abc','abc','abc',...\"]:1: bad argument #2 to 'new_string' (number expected, got string)"
T(o.asn1.new_string({},{},{},{})) => ERR "[string \"return T(o.asn1.new_string({},{},{},{}))\"]:1: bad argument #1 to 'new_string' (string expected, got table)"
T(o.asn1.new_utctime()) => "openssl.asn1_time"
T(o.asn1.new_utctime('')) => (none)
T(o.asn1.new_utctime('abc','abc','abc','abc','abc','abc','abc')) => (none)
T(o.asn1.new_utctime({},{},{},{})) => (none)
T(o.asn1.txt2nid()) => ERR "[string \"return T(o.asn1.txt2nid())\"]:1: bad argument #1 to 'txt2nid' (string expected, got no value)"
T(o.asn1.txt2nid('')) => nil , "first num too large" , 218513530
T(o.asn1.txt2nid('abc','abc','abc','abc','abc','abc','abc')) => nil , "first num too large" , 218513530
T(o.asn1.txt2nid({},{},{},{})) => ERR "[string \"return T(o.asn1.txt2nid({},{},{},{}))\"]:1: bad argument #1 to 'txt2nid' (string expected, got table)"
T(o.base64()) => ERR "[string \"return T(o.base64())\"]:1: bad argument #1 to 'base64' (only support string or openssl.bio)"
T(o.base64('')) => (none)
T(o.base64('abc','abc','abc','abc','abc','abc','abc')) => "YWJj"
T(o.base64({},{},{},{})) => ERR "[string \"return T(o.base64({},{},{},{}))\"]:1: bad argument #1 to 'base64' (only support string or openssl.bio)"
T(o.bio.accept()) => "openssl.bio"
T(o.bio.accept('')) => "openssl.bio"
T(o.bio.accept({},{},{},{})) => "openssl.bio"
T(o.bio.connect()) => "openssl.bio"
T(o.bio.connect('')) => nil , "no hostname or service specified" , 537342096
T(o.bio.connect({},{},{},{})) => nil , "no hostname or service specified" , 537342096
T(o.bio.dgram()) => ERR "[string \"return T(o.bio.dgram())\"]:1: bad argument #1 to 'dgram' (number expected, got no value)"
T(o.bio.dgram('')) => ERR "[string \"return T(o.bio.dgram(''))\"]:1: bad argument #1 to 'dgram' (number expected, got string)"
T(o.bio.dgram({},{},{},{})) => ERR "[string \"return T(o.bio.dgram({},{},{},{}))\"]:1: bad argument #1 to 'dgram' (number expected, got table)"
T(o.bio.fd()) => ERR "[string \"return T(o.bio.fd())\"]:1: bad argument #1 to 'fd' (number expected, got no value)"
T(o.bio.fd('')) => ERR "[string \"return T(o.bio.fd(''))\"]:1: bad argument #1 to 'fd' (number expected, got string)"
T(o.bio.fd({},{},{},{})) => ERR "[string \"return T(o.bio.fd({},{},{},{}))\"]:1: bad argument #1 to 'fd' (number expected, got table)"
T(o.bio.file()) => ERR "[string \"return T(o.bio.file())\"]:1: bad argument #1 to 'file' (string expected, got no value)"
T(o.bio.file('')) => nil , "No such file or directory" , 33558530
T(o.bio.file('abc','abc','abc','abc','abc','abc','abc')) => "openssl.bio"
T(o.bio.file({},{},{},{})) => ERR "[string \"return T(o.bio.file({},{},{},{}))\"]:1: bad argument #1 to 'file' (string expected, got table)"
T(o.bio.filter()) => ERR "[string \"return T(o.bio.filter())\"]:1: bad argument #1 to 'filter' (string expected, got no value)"
T(o.bio.filter('')) => ERR "[string \"return T(o.bio.filter(''))\"]:1: bad argument #1 to 'filter' (invalid option '')"
T(o.bio.filter('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.bio.filter('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'filter' (invalid option 'abc')"
T(o.bio.filter({},{},{},{})) => ERR "[string \"return T(o.bio.filter({},{},{},{}))\"]:1: bad argument #1 to 'filter' (string expected, got table)"
T(o.bio.pair()) => "openssl.bio" , "openssl.bio"
T(o.bio.pair('')) => ERR "[string \"return T(o.bio.pair(''))\"]:1: bad argument #1 to 'pair' (number expected, got string)"
T(o.bio.pair('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.bio.pair('abc','abc','abc','abc','...\"]:1: bad argument #1 to 'pair' (number expected, got string)"
T(o.bio.pair({},{},{},{})) => ERR "[string \"return T(o.bio.pair({},{},{},{}))\"]:1: bad argument #1 to 'pair' (number expected, got table)"
T(o.bn.__add()) => ERR "[string \"return T(o.bn.__add())\"]:1: bad argument #1 to '__add' (openssl.bn expected, got no value)"
T(o.bn.__add('')) => ERR "[string \"return T(o.bn.__add(''))\"]:1: bad argument #2 to '__add' (openssl.bn expected, got no value)"
T(o.bn.__add('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.__add({},{},{},{})) => ERR "[string \"return T(o.bn.__add({},{},{},{}))\"]:1: bad argument #1 to '__add' (openssl.bn expected, got table)"
T(o.bn.__div()) => ERR "[string \"return T(o.bn.__div())\"]:1: bad argument #1 to '__div' (openssl.bn expected, got no value)"
T(o.bn.__div('')) => ERR "[string \"return T(o.bn.__div(''))\"]:1: bad argument #2 to '__div' (openssl.bn expected, got no value)"
T(o.bn.__div('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.__div({},{},{},{})) => ERR "[string \"return T(o.bn.__div({},{},{},{}))\"]:1: bad argument #1 to '__div' (openssl.bn expected, got table)"
T(o.bn.__eq()) => ERR "[string \"return T(o.bn.__eq())\"]:1: bad argument #1 to '__eq' (openssl.bn expected, got no value)"
T(o.bn.__eq('')) => ERR "[string \"return T(o.bn.__eq(''))\"]:1: bad argument #2 to '__eq' (openssl.bn expected, got no value)"
T(o.bn.__eq('abc','abc','abc','abc','abc','abc','abc')) => true
T(o.bn.__eq({},{},{},{})) => ERR "[string \"return T(o.bn.__eq({},{},{},{}))\"]:1: bad argument #1 to '__eq' (openssl.bn expected, got table)"
T(o.bn.__lt()) => ERR "[string \"return T(o.bn.__lt())\"]:1: bad argument #1 to '__lt' (openssl.bn expected, got no value)"
T(o.bn.__lt('')) => ERR "[string \"return T(o.bn.__lt(''))\"]:1: bad argument #2 to '__lt' (openssl.bn expected, got no value)"
T(o.bn.__lt('abc','abc','abc','abc','abc','abc','abc')) => false
T(o.bn.__lt({},{},{},{})) => ERR "[string \"return T(o.bn.__lt({},{},{},{}))\"]:1: bad argument #1 to '__lt' (openssl.bn expected, got table)"
T(o.bn.__mod()) => ERR "[string \"return T(o.bn.__mod())\"]:1: bad argument #1 to '__mod' (openssl.bn expected, got no value)"
T(o.bn.__mod('')) => ERR "[string \"return T(o.bn.__mod(''))\"]:1: bad argument #2 to '__mod' (openssl.bn expected, got no value)"
T(o.bn.__mod('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.__mod({},{},{},{})) => ERR "[string \"return T(o.bn.__mod({},{},{},{}))\"]:1: bad argument #1 to '__mod' (openssl.bn expected, got table)"
T(o.bn.__mul()) => ERR "[string \"return T(o.bn.__mul())\"]:1: bad argument #1 to '__mul' (openssl.bn expected, got no value)"
T(o.bn.__mul('')) => ERR "[string \"return T(o.bn.__mul(''))\"]:1: bad argument #2 to '__mul' (openssl.bn expected, got no value)"
T(o.bn.__mul('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.__mul({},{},{},{})) => ERR "[string \"return T(o.bn.__mul({},{},{},{}))\"]:1: bad argument #1 to '__mul' (openssl.bn expected, got table)"
T(o.bn.__pow()) => ERR "[string \"return T(o.bn.__pow())\"]:1: bad argument #1 to '__pow' (openssl.bn expected, got no value)"
T(o.bn.__pow('')) => ERR "[string \"return T(o.bn.__pow(''))\"]:1: bad argument #2 to '__pow' (openssl.bn expected, got no value)"
T(o.bn.__pow('abc','abc','abc','abc','abc','abc','abc')) => "1"
T(o.bn.__pow({},{},{},{})) => ERR "[string \"return T(o.bn.__pow({},{},{},{}))\"]:1: bad argument #1 to '__pow' (openssl.bn expected, got table)"
T(o.bn.__sub()) => ERR "[string \"return T(o.bn.__sub())\"]:1: bad argument #1 to '__sub' (openssl.bn expected, got no value)"
T(o.bn.__sub('')) => ERR "[string \"return T(o.bn.__sub(''))\"]:1: bad argument #2 to '__sub' (openssl.bn expected, got no value)"
T(o.bn.__sub('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.__sub({},{},{},{})) => ERR "[string \"return T(o.bn.__sub({},{},{},{}))\"]:1: bad argument #1 to '__sub' (openssl.bn expected, got table)"
T(o.bn.__unm()) => ERR "[string \"return T(o.bn.__unm())\"]:1: bad argument #1 to '__unm' (openssl.bn expected, got no value)"
T(o.bn.__unm('')) => "0"
T(o.bn.__unm('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.__unm({},{},{},{})) => ERR "[string \"return T(o.bn.__unm({},{},{},{}))\"]:1: bad argument #1 to '__unm' (openssl.bn expected, got table)"
T(o.bn.aprime('')) => ERR "[string \"return T(o.bn.aprime(''))\"]:1: bad argument #1 to 'aprime' (number expected, got string)"
T(o.bn.aprime('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.bn.aprime('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'aprime' (number expected, got string)"
T(o.bn.aprime({},{},{},{})) => ERR "[string \"return T(o.bn.aprime({},{},{},{}))\"]:1: bad argument #1 to 'aprime' (number expected, got table)"
T(o.bn.bits()) => ERR "[string \"return T(o.bn.bits())\"]:1: bad argument #1 to 'bits' (openssl.bn expected, got no value)"
T(o.bn.bits('')) => 0
T(o.bn.bits('abc','abc','abc','abc','abc','abc','abc')) => 0
T(o.bn.bits({},{},{},{})) => ERR "[string \"return T(o.bn.bits({},{},{},{}))\"]:1: bad argument #1 to 'bits' (openssl.bn expected, got table)"
T(o.bn.divmod()) => ERR "[string \"return T(o.bn.divmod())\"]:1: bad argument #1 to 'divmod' (openssl.bn expected, got no value)"
T(o.bn.divmod('')) => ERR "[string \"return T(o.bn.divmod(''))\"]:1: bad argument #2 to 'divmod' (openssl.bn expected, got no value)"
T(o.bn.divmod('abc','abc','abc','abc','abc','abc','abc')) => "0" , "0"
T(o.bn.divmod({},{},{},{})) => ERR "[string \"return T(o.bn.divmod({},{},{},{}))\"]:1: bad argument #1 to 'divmod' (openssl.bn expected, got table)"
T(o.bn.gcd()) => ERR "[string \"return T(o.bn.gcd())\"]:1: bad argument #1 to 'gcd' (openssl.bn expected, got no value)"
T(o.bn.gcd('')) => ERR "[string \"return T(o.bn.gcd(''))\"]:1: bad argument #2 to 'gcd' (openssl.bn expected, got no value)"
T(o.bn.gcd('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.gcd({},{},{},{})) => ERR "[string \"return T(o.bn.gcd({},{},{},{}))\"]:1: bad argument #1 to 'gcd' (openssl.bn expected, got table)"
T(o.bn.invmod()) => ERR "[string \"return T(o.bn.invmod())\"]:1: bad argument #1 to 'invmod' (openssl.bn expected, got no value)"
T(o.bn.invmod('')) => ERR "[string \"return T(o.bn.invmod(''))\"]:1: bad argument #2 to 'invmod' (openssl.bn expected, got no value)"
T(o.bn.invmod('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.invmod({},{},{},{})) => ERR "[string \"return T(o.bn.invmod({},{},{},{}))\"]:1: bad argument #1 to 'invmod' (openssl.bn expected, got table)"
T(o.bn.isneg()) => ERR "[string \"return T(o.bn.isneg())\"]:1: bad argument #1 to 'isneg' (openssl.bn expected, got no value)"
T(o.bn.isneg('')) => false
T(o.bn.isneg('abc','abc','abc','abc','abc','abc','abc')) => false
T(o.bn.isneg({},{},{},{})) => ERR "[string \"return T(o.bn.isneg({},{},{},{}))\"]:1: bad argument #1 to 'isneg' (openssl.bn expected, got table)"
T(o.bn.isprime()) => ERR "[string \"return T(o.bn.isprime())\"]:1: bad argument #1 to 'isprime' (openssl.bn expected, got no value)"
T(o.bn.isprime('')) => false
T(o.bn.isprime('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.bn.isprime('abc','abc','abc','abc'...\"]:1: bad argument #2 to 'isprime' (number expected, got string)"
T(o.bn.isprime({},{},{},{})) => ERR "[string \"return T(o.bn.isprime({},{},{},{}))\"]:1: bad argument #1 to 'isprime' (openssl.bn expected, got table)"
T(o.bn.mod()) => ERR "[string \"return T(o.bn.mod())\"]:1: bad argument #1 to 'mod' (openssl.bn expected, got no value)"
T(o.bn.mod('')) => ERR "[string \"return T(o.bn.mod(''))\"]:1: bad argument #2 to 'mod' (openssl.bn expected, got no value)"
T(o.bn.mod('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.mod({},{},{},{})) => ERR "[string \"return T(o.bn.mod({},{},{},{}))\"]:1: bad argument #1 to 'mod' (openssl.bn expected, got table)"
T(o.bn.powmod()) => ERR "[string \"return T(o.bn.powmod())\"]:1: bad argument #1 to 'powmod' (openssl.bn expected, got no value)"
T(o.bn.powmod('')) => ERR "[string \"return T(o.bn.powmod(''))\"]:1: bad argument #2 to 'powmod' (openssl.bn expected, got no value)"
T(o.bn.powmod('abc','abc','abc','abc','abc','abc','abc')) => "1"
T(o.bn.powmod({},{},{},{})) => ERR "[string \"return T(o.bn.powmod({},{},{},{}))\"]:1: bad argument #1 to 'powmod' (openssl.bn expected, got table)"
T(o.bn.rmod()) => ERR "[string \"return T(o.bn.rmod())\"]:1: bad argument #1 to 'rmod' (openssl.bn expected, got no value)"
T(o.bn.rmod('')) => ERR "[string \"return T(o.bn.rmod(''))\"]:1: bad argument #2 to 'rmod' (openssl.bn expected, got no value)"
T(o.bn.rmod('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.rmod({},{},{},{})) => ERR "[string \"return T(o.bn.rmod({},{},{},{}))\"]:1: bad argument #1 to 'rmod' (openssl.bn expected, got table)"
T(o.bn.sub()) => ERR "[string \"return T(o.bn.sub())\"]:1: bad argument #1 to 'sub' (openssl.bn expected, got no value)"
T(o.bn.sub('')) => ERR "[string \"return T(o.bn.sub(''))\"]:1: bad argument #2 to 'sub' (openssl.bn expected, got no value)"
T(o.bn.sub('abc','abc','abc','abc','abc','abc','abc')) => "0"
T(o.bn.sub({},{},{},{})) => ERR "[string \"return T(o.bn.sub({},{},{},{}))\"]:1: bad argument #1 to 'sub' (openssl.bn expected, got table)"
T(o.bn.tonumber()) => ERR "[string \"return T(o.bn.tonumber())\"]:1: bad argument #1 to 'tonumber' (openssl.bn expected, got no value)"
T(o.bn.tonumber('')) => f:0.0
T(o.bn.tonumber('abc','abc','abc','abc','abc','abc','abc')) => f:0.0
T(o.bn.tonumber({},{},{},{})) => ERR "[string \"return T(o.bn.tonumber({},{},{},{}))\"]:1: bad argument #1 to 'tonumber' (openssl.bn expected, got table)"
T(o.cipher.cipher()) => ERR "[string \"return T(o.cipher.cipher())\"]:1: bad argument #1 to 'cipher' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.cipher('')) => ERR "[string \"return T(o.cipher.cipher(''))\"]:1: bad argument #1 to 'cipher' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.cipher('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cipher.cipher('abc','abc','abc','a...\"]:1: bad argument #1 to 'cipher' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.cipher({},{},{},{})) => ERR "[string \"return T(o.cipher.cipher({},{},{},{}))\"]:1: bad argument #1 to 'cipher' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt()) => ERR "[string \"return T(o.cipher.decrypt())\"]:1: bad argument #1 to 'decrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt('')) => ERR "[string \"return T(o.cipher.decrypt(''))\"]:1: bad argument #1 to 'decrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cipher.decrypt('abc','abc','abc','...\"]:1: bad argument #1 to 'decrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt({},{},{},{})) => ERR "[string \"return T(o.cipher.decrypt({},{},{},{}))\"]:1: bad argument #1 to 'decrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt_new()) => ERR "[string \"return T(o.cipher.decrypt_new())\"]:1: bad argument #1 to 'decrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt_new('')) => ERR "[string \"return T(o.cipher.decrypt_new(''))\"]:1: bad argument #1 to 'decrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt_new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cipher.decrypt_new('abc','abc','ab...\"]:1: bad argument #1 to 'decrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.decrypt_new({},{},{},{})) => ERR "[string \"return T(o.cipher.decrypt_new({},{},{},{}))\"]:1: bad argument #1 to 'decrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt()) => ERR "[string \"return T(o.cipher.encrypt())\"]:1: bad argument #1 to 'encrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt('')) => ERR "[string \"return T(o.cipher.encrypt(''))\"]:1: bad argument #1 to 'encrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cipher.encrypt('abc','abc','abc','...\"]:1: bad argument #1 to 'encrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt({},{},{},{})) => ERR "[string \"return T(o.cipher.encrypt({},{},{},{}))\"]:1: bad argument #1 to 'encrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt_new()) => ERR "[string \"return T(o.cipher.encrypt_new())\"]:1: bad argument #1 to 'encrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt_new('')) => ERR "[string \"return T(o.cipher.encrypt_new(''))\"]:1: bad argument #1 to 'encrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt_new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cipher.encrypt_new('abc','abc','ab...\"]:1: bad argument #1 to 'encrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.encrypt_new({},{},{},{})) => ERR "[string \"return T(o.cipher.encrypt_new({},{},{},{}))\"]:1: bad argument #1 to 'encrypt_new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.get()) => ERR "[string \"return T(o.cipher.get())\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.get('')) => ERR "[string \"return T(o.cipher.get(''))\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.get('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cipher.get('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.get({},{},{},{})) => ERR "[string \"return T(o.cipher.get({},{},{},{}))\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.list()) => {1="aes-128-cbc", 10="aes-128-gcm", 100="camellia128", 101="camellia192", 102="camellia256", 103="cast", 104="cast-cbc", 105="cast5-cbc", 106="cast5-cfb", 107="cast5-ecb", 108="cast5-ofb", 109="chacha20", ... 175}
T(o.cipher.list('')) => {1="aes-128-cbc", 10="aes-128-gcm", 100="camellia128", 101="camellia192", 102="camellia256", 103="cast", 104="cast-cbc", 105="cast5-cbc", 106="cast5-cfb", 107="cast5-ecb", 108="cast5-ofb", 109="chacha20", ... 175}
T(o.cipher.list('abc','abc','abc','abc','abc','abc','abc')) => {1="aes-128-cbc", 10="aes-128-gcm", 100="camellia128", 101="camellia192", 102="camellia256", 103="cast", 104="cast-cbc", 105="cast5-cbc", 106="cast5-cfb", 107="cast5-ecb", 108="cast5-ofb", 109="chacha20", ... 175}
T(o.cipher.list({},{},{},{})) => {1="aes-128-cbc", 10="aes-128-gcm", 100="camellia128", 101="camellia192", 102="camellia256", 103="cast", 104="cast-cbc", 105="cast5-cbc", 106="cast5-cfb", 107="cast5-ecb", 108="cast5-ofb", 109="chacha20", ... 175}
T(o.cipher.new()) => ERR "[string \"return T(o.cipher.new())\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.new('')) => ERR "[string \"return T(o.cipher.new(''))\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cipher.new('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cipher.new({},{},{},{})) => ERR "[string \"return T(o.cipher.new({},{},{},{}))\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity cipher method)"
T(o.clear_error()) => (none)
T(o.clear_error('')) => (none)
T(o.clear_error('abc','abc','abc','abc','abc','abc','abc')) => (none)
T(o.clear_error({},{},{},{})) => (none)
T(o.cms.EncryptedData_decrypt()) => ERR "[string \"return T(o.cms.EncryptedData_decrypt())\"]:1: bad argument #1 to 'EncryptedData_decrypt' (openssl.cms expected)"
T(o.cms.EncryptedData_decrypt('')) => ERR "[string \"return T(o.cms.EncryptedData_decrypt(''))\"]:1: bad argument #1 to 'EncryptedData_decrypt' (openssl.cms expected)"
T(o.cms.EncryptedData_decrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.EncryptedData_decrypt('abc','a...\"]:1: bad argument #1 to 'EncryptedData_decrypt' (openssl.cms expected)"
T(o.cms.EncryptedData_decrypt({},{},{},{})) => ERR "[string \"return T(o.cms.EncryptedData_decrypt({},{},{}...\"]:1: bad argument #1 to 'EncryptedData_decrypt' (openssl.cms expected)"
T(o.cms.EncryptedData_encrypt()) => ERR "[string \"return T(o.cms.EncryptedData_encrypt())\"]:1: bad argument #1 to 'EncryptedData_encrypt' (only support string or openssl.bio)"
T(o.cms.EncryptedData_encrypt('')) => ERR "[string \"return T(o.cms.EncryptedData_encrypt(''))\"]:1: bad argument #2 to 'EncryptedData_encrypt' (string expected, got no value)"
T(o.cms.EncryptedData_encrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.EncryptedData_encrypt('abc','a...\"]:1: bad argument #3 to 'EncryptedData_encrypt' (must be a string, NID number or asn1_object identity cipher method)"
T(o.cms.EncryptedData_encrypt({},{},{},{})) => ERR "[string \"return T(o.cms.EncryptedData_encrypt({},{},{}...\"]:1: bad argument #1 to 'EncryptedData_encrypt' (only support string or openssl.bio)"
T(o.cms.compress()) => ERR "[string \"return T(o.cms.compress())\"]:1: bad argument #1 to 'compress' (only support string or openssl.bio)"
T(o.cms.compress('')) => "openssl.cms"
T(o.cms.compress('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.compress('abc','abc','abc','ab...\"]:1: bad argument #2 to 'compress' (invalid option 'abc')"
T(o.cms.compress({},{},{},{})) => ERR "[string \"return T(o.cms.compress({},{},{},{}))\"]:1: bad argument #1 to 'compress' (only support string or openssl.bio)"
T(o.cms.decrypt()) => ERR "[string \"return T(o.cms.decrypt())\"]:1: bad argument #1 to 'decrypt' (openssl.cms expected)"
T(o.cms.decrypt('')) => ERR "[string \"return T(o.cms.decrypt(''))\"]:1: bad argument #1 to 'decrypt' (openssl.cms expected)"
T(o.cms.decrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.decrypt('abc','abc','abc','abc...\"]:1: bad argument #1 to 'decrypt' (openssl.cms expected)"
T(o.cms.decrypt({},{},{},{})) => ERR "[string \"return T(o.cms.decrypt({},{},{},{}))\"]:1: bad argument #1 to 'decrypt' (openssl.cms expected)"
T(o.cms.digest_create()) => ERR "[string \"return T(o.cms.digest_create())\"]:1: bad argument #1 to 'digest_create' (only support string or openssl.bio)"
T(o.cms.digest_create('')) => "openssl.cms"
T(o.cms.digest_create('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.digest_create('abc','abc','abc...\"]:1: bad argument #2 to 'digest_create' (must be a string, NID number or asn1_object identity digest method)"
T(o.cms.digest_create({},{},{},{})) => ERR "[string \"return T(o.cms.digest_create({},{},{},{}))\"]:1: bad argument #1 to 'digest_create' (only support string or openssl.bio)"
T(o.cms.digest_verify()) => ERR "[string \"return T(o.cms.digest_verify())\"]:1: bad argument #1 to 'digest_verify' (openssl.cms expected)"
T(o.cms.digest_verify('')) => ERR "[string \"return T(o.cms.digest_verify(''))\"]:1: bad argument #1 to 'digest_verify' (openssl.cms expected)"
T(o.cms.digest_verify('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.digest_verify('abc','abc','abc...\"]:1: bad argument #1 to 'digest_verify' (openssl.cms expected)"
T(o.cms.digest_verify({},{},{},{})) => ERR "[string \"return T(o.cms.digest_verify({},{},{},{}))\"]:1: bad argument #1 to 'digest_verify' (openssl.cms expected)"
T(o.cms.encrypt()) => ERR "[string \"return T(o.cms.encrypt())\"]:1: bad argument #1 to 'encrypt' (only support string or openssl.bio)"
T(o.cms.encrypt('')) => ERR "[string \"return T(o.cms.encrypt(''))\"]:1: bad argument #2 to 'encrypt' (must be a table as array or nil)"
T(o.cms.encrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.encrypt('abc','abc','abc','abc...\"]:1: bad argument #2 to 'encrypt' (must be a table as array or nil)"
T(o.cms.encrypt({},{},{},{})) => ERR "[string \"return T(o.cms.encrypt({},{},{},{}))\"]:1: bad argument #1 to 'encrypt' (only support string or openssl.bio)"
T(o.cms.export()) => ERR "[string \"return T(o.cms.export())\"]:1: bad argument #1 to 'export' (openssl.cms expected)"
T(o.cms.export('')) => ERR "[string \"return T(o.cms.export(''))\"]:1: bad argument #1 to 'export' (openssl.cms expected)"
T(o.cms.export('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.export('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'export' (openssl.cms expected)"
T(o.cms.export({},{},{},{})) => ERR "[string \"return T(o.cms.export({},{},{},{}))\"]:1: bad argument #1 to 'export' (openssl.cms expected)"
T(o.cms.new()) => "openssl.cms"
T(o.cms.new('')) => "openssl.cms"
T(o.cms.new('abc','abc','abc','abc','abc','abc','abc')) => "openssl.cms"
T(o.cms.new({},{},{},{})) => "openssl.cms"
T(o.cms.read()) => ERR "[string \"return T(o.cms.read())\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.cms.read('')) => (none)
T(o.cms.read('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.read('abc','abc','abc','abc','...\"]:1: bad argument #2 to 'read' (invalid option 'abc')"
T(o.cms.read({},{},{},{})) => ERR "[string \"return T(o.cms.read({},{},{},{}))\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.cms.sign()) => ERR "[string \"return T(o.cms.sign())\"]:1: bad argument #1 to 'sign' (openssl.x509 expected)"
T(o.cms.sign('')) => ERR "[string \"return T(o.cms.sign(''))\"]:1: bad argument #1 to 'sign' (openssl.x509 expected)"
T(o.cms.sign('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.sign('abc','abc','abc','abc','...\"]:1: bad argument #1 to 'sign' (openssl.x509 expected)"
T(o.cms.sign({},{},{},{})) => ERR "[string \"return T(o.cms.sign({},{},{},{}))\"]:1: bad argument #1 to 'sign' (openssl.x509 expected)"
T(o.cms.uncompress()) => ERR "[string \"return T(o.cms.uncompress())\"]:1: bad argument #1 to 'uncompress' (openssl.cms expected)"
T(o.cms.uncompress('')) => ERR "[string \"return T(o.cms.uncompress(''))\"]:1: bad argument #1 to 'uncompress' (openssl.cms expected)"
T(o.cms.uncompress('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.uncompress('abc','abc','abc','...\"]:1: bad argument #1 to 'uncompress' (openssl.cms expected)"
T(o.cms.uncompress({},{},{},{})) => ERR "[string \"return T(o.cms.uncompress({},{},{},{}))\"]:1: bad argument #1 to 'uncompress' (openssl.cms expected)"
T(o.cms.verify()) => ERR "[string \"return T(o.cms.verify())\"]:1: bad argument #1 to 'verify' (openssl.cms expected)"
T(o.cms.verify('')) => ERR "[string \"return T(o.cms.verify(''))\"]:1: bad argument #1 to 'verify' (openssl.cms expected)"
T(o.cms.verify('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.cms.verify('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'verify' (openssl.cms expected)"
T(o.cms.verify({},{},{},{})) => ERR "[string \"return T(o.cms.verify({},{},{},{}))\"]:1: bad argument #1 to 'verify' (openssl.cms expected)"
T(o.dh.generate_parameters('')) => ERR "[string \"return T(o.dh.generate_parameters(''))\"]:1: bad argument #1 to 'generate_parameters' (number expected, got string)"
T(o.dh.generate_parameters('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.dh.generate_parameters('abc','abc'...\"]:1: bad argument #1 to 'generate_parameters' (number expected, got string)"
T(o.dh.generate_parameters({},{},{},{})) => ERR "[string \"return T(o.dh.generate_parameters({},{},{},{}...\"]:1: bad argument #1 to 'generate_parameters' (number expected, got table)"
T(o.digest.get()) => ERR "[string \"return T(o.digest.get())\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.get('')) => ERR "[string \"return T(o.digest.get(''))\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.get('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.digest.get('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.get({},{},{},{})) => ERR "[string \"return T(o.digest.get({},{},{},{}))\"]:1: bad argument #1 to 'get' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.list()) => {1="RSA-MD4", 10="RSA-SHA3-256", 11="RSA-SHA3-384", 12="RSA-SHA3-512", 13="RSA-SHA384", 14="RSA-SHA512", 15="RSA-SHA512/224", 16="RSA-SHA512/256", 17="RSA-SM3", 18="blake2b512", 19="blake2s256", 2="RSA-MD5", ... 59}
T(o.digest.list('')) => {1="RSA-MD4", 10="RSA-SHA3-256", 11="RSA-SHA3-384", 12="RSA-SHA3-512", 13="RSA-SHA384", 14="RSA-SHA512", 15="RSA-SHA512/224", 16="RSA-SHA512/256", 17="RSA-SM3", 18="blake2b512", 19="blake2s256", 2="RSA-MD5", ... 59}
T(o.digest.list('abc','abc','abc','abc','abc','abc','abc')) => {1="RSA-MD4", 10="RSA-SHA3-256", 11="RSA-SHA3-384", 12="RSA-SHA3-512", 13="RSA-SHA384", 14="RSA-SHA512", 15="RSA-SHA512/224", 16="RSA-SHA512/256", 17="RSA-SM3", 18="blake2b512", 19="blake2s256", 2="RSA-MD5", ... 59}
T(o.digest.list({},{},{},{})) => {1="RSA-MD4", 10="RSA-SHA3-256", 11="RSA-SHA3-384", 12="RSA-SHA3-512", 13="RSA-SHA384", 14="RSA-SHA512", 15="RSA-SHA512/224", 16="RSA-SHA512/256", 17="RSA-SM3", 18="blake2b512", 19="blake2s256", 2="RSA-MD5", ... 59}
T(o.digest.new()) => ERR "[string \"return T(o.digest.new())\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.new('')) => ERR "[string \"return T(o.digest.new(''))\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.digest.new('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.new({},{},{},{})) => ERR "[string \"return T(o.digest.new({},{},{},{}))\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.signInit()) => ERR "[string \"return T(o.digest.signInit())\"]:1: bad argument #1 to 'signInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.signInit('')) => ERR "[string \"return T(o.digest.signInit(''))\"]:1: bad argument #1 to 'signInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.signInit('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.digest.signInit('abc','abc','abc',...\"]:1: bad argument #1 to 'signInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.signInit({},{},{},{})) => ERR "[string \"return T(o.digest.signInit({},{},{},{}))\"]:1: bad argument #1 to 'signInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.verifyInit()) => ERR "[string \"return T(o.digest.verifyInit())\"]:1: bad argument #1 to 'verifyInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.verifyInit('')) => ERR "[string \"return T(o.digest.verifyInit(''))\"]:1: bad argument #1 to 'verifyInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.verifyInit('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.digest.verifyInit('abc','abc','abc...\"]:1: bad argument #1 to 'verifyInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.digest.verifyInit({},{},{},{})) => ERR "[string \"return T(o.digest.verifyInit({},{},{},{}))\"]:1: bad argument #1 to 'verifyInit' (must be a string, NID number or asn1_object identity digest method)"
T(o.ec.read()) => ERR "[string \"return T(o.ec.read())\"]:1: bad argument #1 to 'read' (string expected, got no value)"
T(o.ec.read('')) => nil
T(o.ec.read('abc','abc','abc','abc','abc','abc','abc')) => nil
T(o.ec.read({},{},{},{})) => ERR "[string \"return T(o.ec.read({},{},{},{}))\"]:1: bad argument #1 to 'read' (string expected, got table)"
T(o.error()) => (none)
T(o.error('')) => (none)
T(o.error('abc','abc','abc','abc','abc','abc','abc')) => (none)
T(o.error({},{},{},{})) => (none)
T(o.errors()) => ""
T(o.errors('')) => ""
T(o.errors('abc','abc','abc','abc','abc','abc','abc')) => ""
T(o.errors({},{},{},{})) => ""
T(o.hmac.hmac()) => ERR "[string \"return T(o.hmac.hmac())\"]:1: bad argument #1 to 'hmac' (must be a string, NID number or asn1_object identity digest method)"
T(o.hmac.hmac('')) => ERR "[string \"return T(o.hmac.hmac(''))\"]:1: bad argument #1 to 'hmac' (must be a string, NID number or asn1_object identity digest method)"
T(o.hmac.hmac('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.hmac.hmac('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'hmac' (must be a string, NID number or asn1_object identity digest method)"
T(o.hmac.hmac({},{},{},{})) => ERR "[string \"return T(o.hmac.hmac({},{},{},{}))\"]:1: bad argument #1 to 'hmac' (must be a string, NID number or asn1_object identity digest method)"
T(o.hmac.new()) => ERR "[string \"return T(o.hmac.new())\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.hmac.new('')) => ERR "[string \"return T(o.hmac.new(''))\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.hmac.new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.hmac.new('abc','abc','abc','abc','...\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.hmac.new({},{},{},{})) => ERR "[string \"return T(o.hmac.new({},{},{},{}))\"]:1: bad argument #1 to 'new' (must be a string, NID number or asn1_object identity digest method)"
T(o.kdf.derive()) => ERR "[string \"return T(o.kdf.derive())\"]:1: bad argument #1 to 'derive' (string expected, got no value)"
T(o.kdf.derive('')) => ERR "[string \"return T(o.kdf.derive(''))\"]:1: bad argument #2 to 'derive' (string expected, got no value)"
T(o.kdf.derive('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.kdf.derive('abc','abc','abc','abc'...\"]:1: bad argument #3 to 'derive' (must be a string, NID number or asn1_object identity digest method)"
T(o.kdf.derive({},{},{},{})) => ERR "[string \"return T(o.kdf.derive({},{},{},{}))\"]:1: bad argument #1 to 'derive' (string expected, got table)"
T(o.lhash_read()) => ERR "[string \"return T(o.lhash_read())\"]:1: bad argument #1 to 'lhash_read' (only support string or openssl.bio)"
T(o.lhash_read('')) => "openssl.lhash"
T(o.lhash_read('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.lhash_read('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'lhash_read' (ERROR at LINE 1)"
T(o.lhash_read({},{},{},{})) => ERR "[string \"return T(o.lhash_read({},{},{},{}))\"]:1: bad argument #1 to 'lhash_read' (only support string or openssl.bio)"
T(o.list()) => ERR "[string \"return T(o.list())\"]:1: bad argument #1 to 'list' (string expected, got no value)"
T(o.list('')) => ERR "[string \"return T(o.list(''))\"]:1: bad argument #1 to 'list' (invalid option '')"
T(o.list('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.list('abc','abc','abc','abc','abc'...\"]:1: bad argument #1 to 'list' (invalid option 'abc')"
T(o.list({},{},{},{})) => ERR "[string \"return T(o.list({},{},{},{}))\"]:1: bad argument #1 to 'list' (string expected, got table)"
T(o.ocsp.basicresp_new()) => "openssl.ocsp_basicresp"
T(o.ocsp.basicresp_new('')) => "openssl.ocsp_basicresp"
T(o.ocsp.basicresp_new('abc','abc','abc','abc','abc','abc','abc')) => "openssl.ocsp_basicresp"
T(o.ocsp.basicresp_new({},{},{},{})) => "openssl.ocsp_basicresp"
T(o.ocsp.certid_new()) => ERR "[string \"return T(o.ocsp.certid_new())\"]:1: bad argument #2 to 'certid_new' (openssl.x509 expected)"
T(o.ocsp.certid_new('')) => ERR "[string \"return T(o.ocsp.certid_new(''))\"]:1: bad argument #2 to 'certid_new' (openssl.x509 expected)"
T(o.ocsp.certid_new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.ocsp.certid_new('abc','abc','abc',...\"]:1: bad argument #2 to 'certid_new' (openssl.x509 expected)"
T(o.ocsp.certid_new({},{},{},{})) => ERR "[string \"return T(o.ocsp.certid_new({},{},{},{}))\"]:1: bad argument #2 to 'certid_new' (openssl.x509 expected)"
T(o.ocsp.request_new()) => "openssl.ocsp_request"
T(o.ocsp.request_new('')) => "openssl.ocsp_request"
T(o.ocsp.request_new('abc','abc','abc','abc','abc','abc','abc')) => "openssl.ocsp_request"
T(o.ocsp.request_new({},{},{},{})) => ERR "[string \"return T(o.ocsp.request_new({},{},{},{}))\"]:1: bad argument #1 to 'request_new' (string expected, got table)"
T(o.ocsp.request_read()) => ERR "[string \"return T(o.ocsp.request_read())\"]:1: bad argument #1 to 'request_read' (only support string or openssl.bio)"
T(o.ocsp.request_read('')) => (none)
T(o.ocsp.request_read('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.ocsp.request_read('abc','abc','abc...\"]:1: bad argument #2 to 'request_read' (boolean expected, got string)"
T(o.ocsp.request_read({},{},{},{})) => ERR "[string \"return T(o.ocsp.request_read({},{},{},{}))\"]:1: bad argument #1 to 'request_read' (only support string or openssl.bio)"
T(o.pkcs12.export()) => ERR "[string \"return T(o.pkcs12.export())\"]:1: bad argument #1 to 'export' (openssl.x509 expected)"
T(o.pkcs12.export('')) => ERR "[string \"return T(o.pkcs12.export(''))\"]:1: bad argument #1 to 'export' (openssl.x509 expected)"
T(o.pkcs12.export('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkcs12.export('abc','abc','abc','a...\"]:1: bad argument #1 to 'export' (openssl.x509 expected)"
T(o.pkcs12.export({},{},{},{})) => ERR "[string \"return T(o.pkcs12.export({},{},{},{}))\"]:1: bad argument #1 to 'export' (openssl.x509 expected)"
T(o.pkcs12.read()) => ERR "[string \"return T(o.pkcs12.read())\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.pkcs12.read('')) => ERR "[string \"return T(o.pkcs12.read(''))\"]:1: bad argument #2 to 'read' (string expected, got no value)"
T(o.pkcs12.read('abc','abc','abc','abc','abc','abc','abc')) => (none)
T(o.pkcs12.read({},{},{},{})) => ERR "[string \"return T(o.pkcs12.read({},{},{},{}))\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.pkcs7.decrypt()) => ERR "[string \"return T(o.pkcs7.decrypt())\"]:1: bad argument #1 to 'decrypt' (openssl.pkcs7 expected)"
T(o.pkcs7.decrypt('')) => ERR "[string \"return T(o.pkcs7.decrypt(''))\"]:1: bad argument #1 to 'decrypt' (openssl.pkcs7 expected)"
T(o.pkcs7.decrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkcs7.decrypt('abc','abc','abc','a...\"]:1: bad argument #1 to 'decrypt' (openssl.pkcs7 expected)"
T(o.pkcs7.decrypt({},{},{},{})) => ERR "[string \"return T(o.pkcs7.decrypt({},{},{},{}))\"]:1: bad argument #1 to 'decrypt' (openssl.pkcs7 expected)"
T(o.pkcs7.encrypt()) => ERR "[string \"return T(o.pkcs7.encrypt())\"]:1: bad argument #1 to 'encrypt' (only support string or openssl.bio)"
T(o.pkcs7.encrypt('')) => ERR "[string \"return T(o.pkcs7.encrypt(''))\"]:1: bad argument #2 to 'encrypt' (must be a table as array or nil)"
T(o.pkcs7.encrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkcs7.encrypt('abc','abc','abc','a...\"]:1: bad argument #2 to 'encrypt' (must be a table as array or nil)"
T(o.pkcs7.encrypt({},{},{},{})) => ERR "[string \"return T(o.pkcs7.encrypt({},{},{},{}))\"]:1: bad argument #1 to 'encrypt' (only support string or openssl.bio)"
T(o.pkcs7.new()) => "openssl.pkcs7"
T(o.pkcs7.new('')) => ERR "[string \"return T(o.pkcs7.new(''))\"]:1: bad argument #1 to 'new' (invalid option '')"
T(o.pkcs7.new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkcs7.new('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'new' (invalid option 'abc')"
T(o.pkcs7.new({},{},{},{})) => ERR "[string \"return T(o.pkcs7.new({},{},{},{}))\"]:1: bad argument #1 to 'new' (string expected, got table)"
T(o.pkcs7.read()) => ERR "[string \"return T(o.pkcs7.read())\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.pkcs7.read('')) => (none)
T(o.pkcs7.read('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkcs7.read('abc','abc','abc','abc'...\"]:1: bad argument #2 to 'read' (invalid option 'abc')"
T(o.pkcs7.read({},{},{},{})) => ERR "[string \"return T(o.pkcs7.read({},{},{},{}))\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.pkcs7.sign()) => ERR "[string \"return T(o.pkcs7.sign())\"]:1: bad argument #1 to 'sign' (only support string or openssl.bio)"
T(o.pkcs7.sign('')) => ERR "[string \"return T(o.pkcs7.sign(''))\"]:1: bad argument #2 to 'sign' (openssl.x509 expected)"
T(o.pkcs7.sign('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkcs7.sign('abc','abc','abc','abc'...\"]:1: bad argument #2 to 'sign' (openssl.x509 expected)"
T(o.pkcs7.sign({},{},{},{})) => ERR "[string \"return T(o.pkcs7.sign({},{},{},{}))\"]:1: bad argument #1 to 'sign' (only support string or openssl.bio)"
T(o.pkcs7.verify()) => ERR "[string \"return T(o.pkcs7.verify())\"]:1: bad argument #1 to 'verify' (openssl.pkcs7 expected)"
T(o.pkcs7.verify('')) => ERR "[string \"return T(o.pkcs7.verify(''))\"]:1: bad argument #1 to 'verify' (openssl.pkcs7 expected)"
T(o.pkcs7.verify('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkcs7.verify('abc','abc','abc','ab...\"]:1: bad argument #1 to 'verify' (openssl.pkcs7 expected)"
T(o.pkcs7.verify({},{},{},{})) => ERR "[string \"return T(o.pkcs7.verify({},{},{},{}))\"]:1: bad argument #1 to 'verify' (openssl.pkcs7 expected)"
T(o.pkey.bits()) => ERR "[string \"return T(o.pkey.bits())\"]:1: bad argument #1 to 'bits' (openssl.evp_pkey expected)"
T(o.pkey.bits('')) => ERR "[string \"return T(o.pkey.bits(''))\"]:1: bad argument #1 to 'bits' (openssl.evp_pkey expected)"
T(o.pkey.bits('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.bits('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'bits' (openssl.evp_pkey expected)"
T(o.pkey.bits({},{},{},{})) => ERR "[string \"return T(o.pkey.bits({},{},{},{}))\"]:1: bad argument #1 to 'bits' (openssl.evp_pkey expected)"
T(o.pkey.ctx_new()) => ERR "[string \"return T(o.pkey.ctx_new())\"]:1: bad argument #1 to 'ctx_new' (string expected, got no value)"
T(o.pkey.ctx_new('')) => ERR "[string \"return T(o.pkey.ctx_new(''))\"]:1: bad argument #1 to 'ctx_new' (invalid public key algorithm)"
T(o.pkey.ctx_new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.ctx_new('abc','abc','abc','ab...\"]:1: bad argument #2 to 'ctx_new' (openssl.engine expected)"
T(o.pkey.ctx_new({},{},{},{})) => ERR "[string \"return T(o.pkey.ctx_new({},{},{},{}))\"]:1: bad argument #1 to 'ctx_new' (string expected, got table)"
T(o.pkey.decrypt()) => ERR "[string \"return T(o.pkey.decrypt())\"]:1: bad argument #1 to 'decrypt' (openssl.evp_pkey expected)"
T(o.pkey.decrypt('')) => ERR "[string \"return T(o.pkey.decrypt(''))\"]:1: bad argument #1 to 'decrypt' (openssl.evp_pkey expected)"
T(o.pkey.decrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.decrypt('abc','abc','abc','ab...\"]:1: bad argument #1 to 'decrypt' (openssl.evp_pkey expected)"
T(o.pkey.decrypt({},{},{},{})) => ERR "[string \"return T(o.pkey.decrypt({},{},{},{}))\"]:1: bad argument #1 to 'decrypt' (openssl.evp_pkey expected)"
T(o.pkey.derive()) => ERR "[string \"return T(o.pkey.derive())\"]:1: bad argument #1 to 'derive' (openssl.evp_pkey expected)"
T(o.pkey.derive('')) => ERR "[string \"return T(o.pkey.derive(''))\"]:1: bad argument #1 to 'derive' (openssl.evp_pkey expected)"
T(o.pkey.derive('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.derive('abc','abc','abc','abc...\"]:1: bad argument #1 to 'derive' (openssl.evp_pkey expected)"
T(o.pkey.derive({},{},{},{})) => ERR "[string \"return T(o.pkey.derive({},{},{},{}))\"]:1: bad argument #1 to 'derive' (openssl.evp_pkey expected)"
T(o.pkey.encrypt()) => ERR "[string \"return T(o.pkey.encrypt())\"]:1: bad argument #1 to 'encrypt' (openssl.evp_pkey expected)"
T(o.pkey.encrypt('')) => ERR "[string \"return T(o.pkey.encrypt(''))\"]:1: bad argument #1 to 'encrypt' (openssl.evp_pkey expected)"
T(o.pkey.encrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.encrypt('abc','abc','abc','ab...\"]:1: bad argument #1 to 'encrypt' (openssl.evp_pkey expected)"
T(o.pkey.encrypt({},{},{},{})) => ERR "[string \"return T(o.pkey.encrypt({},{},{},{}))\"]:1: bad argument #1 to 'encrypt' (openssl.evp_pkey expected)"
T(o.pkey.export()) => ERR "[string \"return T(o.pkey.export())\"]:1: bad argument #1 to 'export' (openssl.evp_pkey expected)"
T(o.pkey.export('')) => ERR "[string \"return T(o.pkey.export(''))\"]:1: bad argument #1 to 'export' (openssl.evp_pkey expected)"
T(o.pkey.export('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.export('abc','abc','abc','abc...\"]:1: bad argument #1 to 'export' (openssl.evp_pkey expected)"
T(o.pkey.export({},{},{},{})) => ERR "[string \"return T(o.pkey.export({},{},{},{}))\"]:1: bad argument #1 to 'export' (openssl.evp_pkey expected)"
T(o.pkey.get_public()) => ERR "[string \"return T(o.pkey.get_public())\"]:1: bad argument #1 to 'get_public' (openssl.evp_pkey expected)"
T(o.pkey.get_public('')) => ERR "[string \"return T(o.pkey.get_public(''))\"]:1: bad argument #1 to 'get_public' (openssl.evp_pkey expected)"
T(o.pkey.get_public('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.get_public('abc','abc','abc',...\"]:1: bad argument #1 to 'get_public' (openssl.evp_pkey expected)"
T(o.pkey.get_public({},{},{},{})) => ERR "[string \"return T(o.pkey.get_public({},{},{},{}))\"]:1: bad argument #1 to 'get_public' (openssl.evp_pkey expected)"
T(o.pkey.is_private()) => ERR "[string \"return T(o.pkey.is_private())\"]:1: bad argument #1 to 'is_private' (openssl.evp_pkey expected)"
T(o.pkey.is_private('')) => ERR "[string \"return T(o.pkey.is_private(''))\"]:1: bad argument #1 to 'is_private' (openssl.evp_pkey expected)"
T(o.pkey.is_private('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.is_private('abc','abc','abc',...\"]:1: bad argument #1 to 'is_private' (openssl.evp_pkey expected)"
T(o.pkey.is_private({},{},{},{})) => ERR "[string \"return T(o.pkey.is_private({},{},{},{}))\"]:1: bad argument #1 to 'is_private' (openssl.evp_pkey expected)"
T(o.pkey.new('')) => ERR "[string \"return T(o.pkey.new(''))\"]:1: not support !!!!"
T(o.pkey.new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.new('abc','abc','abc','abc','...\"]:1: not support abc!!!!"
T(o.pkey.new({},{},{},{})) => (none)
T(o.pkey.open()) => ERR "[string \"return T(o.pkey.open())\"]:1: bad argument #1 to 'open' (openssl.evp_pkey expected)"
T(o.pkey.open('')) => ERR "[string \"return T(o.pkey.open(''))\"]:1: bad argument #1 to 'open' (openssl.evp_pkey expected)"
T(o.pkey.open('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.open('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'open' (openssl.evp_pkey expected)"
T(o.pkey.open({},{},{},{})) => ERR "[string \"return T(o.pkey.open({},{},{},{}))\"]:1: bad argument #1 to 'open' (openssl.evp_pkey expected)"
T(o.pkey.read()) => ERR "[string \"return T(o.pkey.read())\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.pkey.read('')) => nil , "no start line" , 151584876
T(o.pkey.read('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.read('abc','abc','abc','abc',...\"]:1: bad argument #2 to 'read' (boolean expected, got string)"
T(o.pkey.read({},{},{},{})) => ERR "[string \"return T(o.pkey.read({},{},{},{}))\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.pkey.seal()) => ERR "[string \"return T(o.pkey.seal())\"]:1: bad argument #1 to 'seal' (must be openssl.evp_pkey or array)"
T(o.pkey.seal('')) => ERR "[string \"return T(o.pkey.seal(''))\"]:1: bad argument #1 to 'seal' (must be openssl.evp_pkey or array)"
T(o.pkey.seal('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.seal('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'seal' (must be openssl.evp_pkey or array)"
T(o.pkey.seal({},{},{},{})) => ERR "[string \"return T(o.pkey.seal({},{},{},{}))\"]:1: bad argument #1 to 'seal' (empty array)"
T(o.pkey.sign()) => ERR "[string \"return T(o.pkey.sign())\"]:1: bad argument #1 to 'sign' (openssl.evp_pkey expected)"
T(o.pkey.sign('')) => ERR "[string \"return T(o.pkey.sign(''))\"]:1: bad argument #1 to 'sign' (openssl.evp_pkey expected)"
T(o.pkey.sign('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.sign('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'sign' (openssl.evp_pkey expected)"
T(o.pkey.sign({},{},{},{})) => ERR "[string \"return T(o.pkey.sign({},{},{},{}))\"]:1: bad argument #1 to 'sign' (openssl.evp_pkey expected)"
T(o.pkey.verify()) => ERR "[string \"return T(o.pkey.verify())\"]:1: bad argument #1 to 'verify' (openssl.evp_pkey expected)"
T(o.pkey.verify('')) => ERR "[string \"return T(o.pkey.verify(''))\"]:1: bad argument #1 to 'verify' (openssl.evp_pkey expected)"
T(o.pkey.verify('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.pkey.verify('abc','abc','abc','abc...\"]:1: bad argument #1 to 'verify' (openssl.evp_pkey expected)"
T(o.pkey.verify({},{},{},{})) => ERR "[string \"return T(o.pkey.verify({},{},{},{}))\"]:1: bad argument #1 to 'verify' (openssl.evp_pkey expected)"
T(o.rand_status()) => true
T(o.rand_status('')) => true
T(o.rand_status('abc','abc','abc','abc','abc','abc','abc')) => true
T(o.rand_status({},{},{},{})) => true
T(o.rand_write('')) => nil , "Cannot open file" , 604438649
T(o.rand_write({},{},{},{})) => ERR "[string \"return T(o.rand_write({},{},{},{}))\"]:1: bad argument #1 to 'rand_write' (string expected, got table)"
T(o.random()) => ERR "[string \"return T(o.random())\"]:1: bad argument #1 to 'random' (number expected, got no value)"
T(o.random('')) => ERR "[string \"return T(o.random(''))\"]:1: bad argument #1 to 'random' (number expected, got string)"
T(o.random('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.random('abc','abc','abc','abc','ab...\"]:1: bad argument #1 to 'random' (number expected, got string)"
T(o.random({},{},{},{})) => ERR "[string \"return T(o.random({},{},{},{}))\"]:1: bad argument #1 to 'random' (number expected, got table)"
T(o.rsa.decrypt()) => ERR "[string \"return T(o.rsa.decrypt())\"]:1: bad argument #1 to 'decrypt' (openssl.rsa expected)"
T(o.rsa.decrypt('')) => ERR "[string \"return T(o.rsa.decrypt(''))\"]:1: bad argument #1 to 'decrypt' (openssl.rsa expected)"
T(o.rsa.decrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.rsa.decrypt('abc','abc','abc','abc...\"]:1: bad argument #1 to 'decrypt' (openssl.rsa expected)"
T(o.rsa.decrypt({},{},{},{})) => ERR "[string \"return T(o.rsa.decrypt({},{},{},{}))\"]:1: bad argument #1 to 'decrypt' (openssl.rsa expected)"
T(o.rsa.encrypt()) => ERR "[string \"return T(o.rsa.encrypt())\"]:1: bad argument #1 to 'encrypt' (openssl.rsa expected)"
T(o.rsa.encrypt('')) => ERR "[string \"return T(o.rsa.encrypt(''))\"]:1: bad argument #1 to 'encrypt' (openssl.rsa expected)"
T(o.rsa.encrypt('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.rsa.encrypt('abc','abc','abc','abc...\"]:1: bad argument #1 to 'encrypt' (openssl.rsa expected)"
T(o.rsa.encrypt({},{},{},{})) => ERR "[string \"return T(o.rsa.encrypt({},{},{},{}))\"]:1: bad argument #1 to 'encrypt' (openssl.rsa expected)"
T(o.rsa.export()) => ERR "[string \"return T(o.rsa.export())\"]:1: bad argument #1 to 'export' (openssl.rsa expected)"
T(o.rsa.export('')) => ERR "[string \"return T(o.rsa.export(''))\"]:1: bad argument #1 to 'export' (openssl.rsa expected)"
T(o.rsa.export('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.rsa.export('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'export' (openssl.rsa expected)"
T(o.rsa.export({},{},{},{})) => ERR "[string \"return T(o.rsa.export({},{},{},{}))\"]:1: bad argument #1 to 'export' (openssl.rsa expected)"
T(o.rsa.parse()) => ERR "[string \"return T(o.rsa.parse())\"]:1: bad argument #1 to 'parse' (openssl.rsa expected)"
T(o.rsa.parse('')) => ERR "[string \"return T(o.rsa.parse(''))\"]:1: bad argument #1 to 'parse' (openssl.rsa expected)"
T(o.rsa.parse('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.rsa.parse('abc','abc','abc','abc',...\"]:1: bad argument #1 to 'parse' (openssl.rsa expected)"
T(o.rsa.parse({},{},{},{})) => ERR "[string \"return T(o.rsa.parse({},{},{},{}))\"]:1: bad argument #1 to 'parse' (openssl.rsa expected)"
T(o.rsa.read()) => ERR "[string \"return T(o.rsa.read())\"]:1: bad argument #1 to 'read' (string expected, got no value)"
T(o.rsa.read('')) => (none)
T(o.rsa.read('abc','abc','abc','abc','abc','abc','abc')) => (none)
T(o.rsa.read({},{},{},{})) => ERR "[string \"return T(o.rsa.read({},{},{},{}))\"]:1: bad argument #1 to 'read' (string expected, got table)"
T(o.rsa.sign()) => ERR "[string \"return T(o.rsa.sign())\"]:1: bad argument #1 to 'sign' (openssl.rsa expected)"
T(o.rsa.sign('')) => ERR "[string \"return T(o.rsa.sign(''))\"]:1: bad argument #1 to 'sign' (openssl.rsa expected)"
T(o.rsa.sign('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.rsa.sign('abc','abc','abc','abc','...\"]:1: bad argument #1 to 'sign' (openssl.rsa expected)"
T(o.rsa.sign({},{},{},{})) => ERR "[string \"return T(o.rsa.sign({},{},{},{}))\"]:1: bad argument #1 to 'sign' (openssl.rsa expected)"
T(o.rsa.verify()) => ERR "[string \"return T(o.rsa.verify())\"]:1: bad argument #1 to 'verify' (openssl.rsa expected)"
T(o.rsa.verify('')) => ERR "[string \"return T(o.rsa.verify(''))\"]:1: bad argument #1 to 'verify' (openssl.rsa expected)"
T(o.rsa.verify('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.rsa.verify('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'verify' (openssl.rsa expected)"
T(o.rsa.verify({},{},{},{})) => ERR "[string \"return T(o.rsa.verify({},{},{},{}))\"]:1: bad argument #1 to 'verify' (openssl.rsa expected)"
T(o.srp.get_default_gN()) => ERR "[string \"return T(o.srp.get_default_gN())\"]:1: bad argument #1 to 'get_default_gN' (string expected, got no value)"
T(o.srp.get_default_gN('')) => nil
T(o.srp.get_default_gN('abc','abc','abc','abc','abc','abc','abc')) => nil
T(o.srp.get_default_gN({},{},{},{})) => ERR "[string \"return T(o.srp.get_default_gN({},{},{},{}))\"]:1: bad argument #1 to 'get_default_gN' (string expected, got table)"
T(o.ssl.ctx_new()) => "openssl.ssl_ctx"
T(o.ssl.ctx_new('')) => ERR "[string \"return T(o.ssl.ctx_new(''))\"]:1: bad argument #1 to 'ctx_new' (only support TLS, DTLS to negotiate highest available SSL/TLS or DTLS version above openssl v1.1.0\noptional followed by _client or _server\ndefault is TLS\n)"
T(o.ssl.ctx_new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.ssl.ctx_new('abc','abc','abc','abc...\"]:1: bad argument #1 to 'ctx_new' (only support TLS, DTLS to negotiate highest available SSL/TLS or DTLS version above openssl v1.1.0\noptional followed by _client or _server\ndefault is TLS\n)"
T(o.ssl.ctx_new({},{},{},{})) => ERR "[string \"return T(o.ssl.ctx_new({},{},{},{}))\"]:1: bad argument #1 to 'ctx_new' (string expected, got table)"
T(o.ts.req_new()) => "openssl.ts_req"
T(o.ts.req_new('')) => ERR "[string \"return T(o.ts.req_new(''))\"]:1: bad argument #1 to 'req_new' (number expected, got string)"
T(o.ts.req_new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.ts.req_new('abc','abc','abc','abc'...\"]:1: bad argument #1 to 'req_new' (number expected, got string)"
T(o.ts.req_new({},{},{},{})) => ERR "[string \"return T(o.ts.req_new({},{},{},{}))\"]:1: bad argument #1 to 'req_new' (number expected, got table)"
T(o.ts.resp_ctx_new()) => ERR "[string \"return T(o.ts.resp_ctx_new())\"]:1: bad argument #1 to 'resp_ctx_new' (need openssl.x509 object)"
T(o.ts.resp_ctx_new('')) => ERR "[string \"return T(o.ts.resp_ctx_new(''))\"]:1: bad argument #1 to 'resp_ctx_new' (need openssl.x509 object)"
T(o.ts.resp_ctx_new('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.ts.resp_ctx_new('abc','abc','abc',...\"]:1: bad argument #1 to 'resp_ctx_new' (need openssl.x509 object)"
T(o.ts.resp_ctx_new({},{},{},{})) => ERR "[string \"return T(o.ts.resp_ctx_new({},{},{},{}))\"]:1: bad argument #1 to 'resp_ctx_new' (need openssl.x509 object)"
T(o.x509.new()) => "openssl.x509"
T(o.x509.new('')) => "openssl.x509"
T(o.x509.new('abc','abc','abc','abc','abc','abc','abc')) => "openssl.x509"
T(o.x509.new({},{},{},{})) => "openssl.x509"
T(o.x509.read()) => ERR "[string \"return T(o.x509.read())\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
T(o.x509.read('')) => nil , "no start line" , 151584876
T(o.x509.read('abc','abc','abc','abc','abc','abc','abc')) => ERR "[string \"return T(o.x509.read('abc','abc','abc','abc',...\"]:1: bad argument #2 to 'read' (invalid option 'abc')"
T(o.x509.read({},{},{},{})) => ERR "[string \"return T(o.x509.read({},{},{},{}))\"]:1: bad argument #1 to 'read' (only support string or openssl.bio)"
]==]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from upstream:\n' .. table.concat(wrong, '\n'), 0) end
