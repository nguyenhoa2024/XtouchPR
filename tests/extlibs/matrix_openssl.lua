-- openssl functions no other test called: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
if require 'openssl'.version() == 'XtouchPR-subset' then return end
o = require 'openssl' bn = o.bn
function N(v) return v and bn.tostring(v) or v end
function kind(v) return (tostring(v):gsub(': 0x%x+', ''):gsub(' %(0x%x+%)', ''):gsub('0x%x+', 'PTR')) end
rsa = o.rsa.generate_key(1024) pk = o.pkey.new('rsa', 1024) eck = o.pkey.new('ec', 'prime256v1')
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
N(bn.add(bn.number(5), 7)), N(bn.add('5', '7')), N(bn.number(5) + 7), N(bn.number(5) - 7), N(bn.number(5) * 7), N(bn.number(50) / 7), N(bn.number(50) % 7), N(bn.number(2) ^ 10), N(-bn.number(5)) => "12" , "12" , "12" , "-2" , "35" , "7" , "1" , "1024" , "-5"
N(bn.div(bn.number(50), 7)), N(bn.mul(6, 7)), N(bn.neg(bn.number(3))), N(bn.abs(bn.number(-3))), N(bn.pow(3, 4)), N(bn.sqr(12)) => "7" , "42" , "-3" , "3" , "81" , "144"
bn.div(bn.number(50), 0) => 0
N(bn.number(50) / 0) => "0"
N(bn.addmod(5, 7, 10)), N(bn.submod(5, 7, 10)), N(bn.mulmod(5, 7, 10)), N(bn.sqrmod(7, 10)) => "2" , "8" , "5" , "9"
N(bn.sqrtmod(4, 7)), N(bn.sqrtmod(3, 7)) => "2" , "2"
bn.compare(5, 7), bn.compare(7, 5), bn.compare(7, 7), bn.number(5) == bn.number(5), bn.number(5) < bn.number(6), bn.number(5) <= bn.number(4) => -1 , 1 , 0 , true , true , false
bn.isodd(bn.number(3)), bn.isodd(bn.number(4)), bn.isone(bn.number(1)), bn.isone(bn.number(2)), bn.iszero(bn.number(0)), bn.iszero(bn.number(1)) => true , false , true , false , true , false
bn.tostring(bn.number('123456789012345678901234567890')), tostring(bn.number(7)), bn.tohex and bn.tohex(bn.number(255)) => "123456789012345678901234567890" , "7" , "FF"
bn.totext(bn.number(258)), N(bn.text('\1\2')), bn.totext(bn.number(0)) => "\1\2" , "258" , nil
N(bn.number('X10')), N(bn.number('')), N(bn.number('abc')) => "16" , "0" , "0"
bn.bits(bn.random(64)) <= 64, bn.bits(bn.random(1)), type(bn.random(8)) => ?
bn.add() => ERR "[string \"return bn.add()\"]:1: bad argument #1 to 'add' (openssl.bn expected, got no value)"
bn.add({}, 1) => ERR "[string \"return bn.add({}, 1)\"]:1: bad argument #1 to 'add' (openssl.bn expected, got table)"
bn.add(1) => ERR "[string \"return bn.add(1)\"]:1: bad argument #2 to 'add' (openssl.bn expected, got no value)"
bn.isodd() => ERR "[string \"return bn.isodd()\"]:1: bad argument #1 to 'isodd' (openssl.bn expected, got no value)"
bn.tostring({}) => ERR "[string \"return bn.tostring({})\"]:1: bad argument #1 to 'tostring' (openssl.bn expected, got table)"
type(bn.random()) => "userdata"
bn.number({}) => ERR "[string \"return bn.number({})\"]:1: bad argument #1 to 'number' (openssl.bn expected, got table)"
kind(bn.number(5)) => "5"
o.asn1.tostring(o.asn1.new_integer and o.asn1.new_integer(5) or 5) => ERR "[string \"return o.asn1.tostring(o.asn1.new_integer and...\"]:1: bad argument #1 to 'tostring' (number expected, got openssl.asn1_integer)"
o.asn1.tostring(22, 'tag'), o.asn1.tostring(4, 'tag'), o.asn1.tostring(64, 'class') => "IA5STRING" , "OCTET_STRING" , "APPLICATION"
o.asn1.tostring(5, 'zz') => (none)
o.asn1.tostring() => ERR "[string \"return o.asn1.tostring()\"]:1: bad argument #1 to 'tostring' (number expected, got no value)"
o.hex(o.asn1.put_object(4, 0, 'abc')), o.hex(o.asn1.put_object(16, 0, 300, true)), o.hex(o.asn1.put_object(16, 0)) => "0403616263" , "3082012c" , "3080"
o.asn1.put_object() => ERR "[string \"return o.asn1.put_object()\"]:1: bad argument #1 to 'put_object' (number expected, got no value)"
o.asn1.put_object(4, 0, {}) => ERR "[string \"return o.asn1.put_object(4, 0, {})\"]:1: bad argument #3 to 'put_object' (if exist only accept string or number)"
o.asn1.put_object(4, 0, 'a', 1) => ERR "[string \"return o.asn1.put_object(4, 0, 'a', 1)\"]:1: bad argument #4 to 'put_object' (if exist must be boolean type)"
kind(o.asn1.new_type('abc')), kind(o.asn1.new_type(5)), kind(o.asn1.new_type(true)) => "openssl.asn1_type" , "openssl.asn1_type" , "openssl.asn1_type"
o.hex(o.asn1.new_type('abc'):i2d()), o.hex(o.asn1.new_type(5):i2d()), o.hex(o.asn1.new_type(true):i2d()) => "0403616263" , "020105" , "0101ff"
(function() local t = o.asn1.d2i_asn1type(o.asn1.new_type('abc'):i2d()) return kind(t), t:type() end)() => "openssl.asn1_type" , 4
o.asn1.d2i_asn1type('') => (none)
o.asn1.d2i_asn1type() => ERR "[string \"return o.asn1.d2i_asn1type()\"]:1: bad argument #1 to 'd2i_asn1type' (string expected, got no value)"
(function() local t = o.asn1.new_generalizedtime(1000000000) return kind(t), t:tostring() end)() => "openssl.asn1_time" , "20010909014640Z"
kind(o.asn1.new_generalizedtime()) => "openssl.asn1_time"
o.asn1.new_generalizedtime({}) => openssl.asn1_time: PTR
kind(o.bio.null()), o.bio.null():write('abc'), o.bio.null():read() => "openssl.bio" , 3 , nil , 0
o.bio.fd() => ERR "[string \"return o.bio.fd()\"]:1: bad argument #1 to 'fd' (number expected, got no value)"
o.bio.fd('x') => ERR "[string \"return o.bio.fd('x')\"]:1: bad argument #1 to 'fd' (number expected, got string)"
o.bio.socket('x') => ERR "[string \"return o.bio.socket('x')\"]:1: bad argument #1 to 'socket' (number expected, got string)"
o.dh.problems(0), o.dh.problems(1), o.dh.problems(1, true), o.dh.problems(3) => {} , {1="CHECK_P_NOT_PRIME", 2="CHECK_PUBKEY_TOO_SMALL"} , {1="CHECK_PUBKEY_TOO_SMALL"} , {1="CHECK_P_NOT_PRIME", 2="CHECK_PUBKEY_TOO_SMALL"}
o.dh.problems() => ERR "[string \"return o.dh.problems()\"]:1: bad argument #1 to 'problems' (number expected, got no value)"
kind(o.dsa.generate_key(512)) => "openssl.dsa"
kind(o.dsa.generate_key('x')) => ERR "[string \"return kind(o.dsa.generate_key('x'))\"]:1: bad argument #1 to 'generate_key' (number expected, got string)"
o.ec.list().prime256v1, type(next(o.ec.list())) => "X9.62/SECG curve over a 256 bit prime field" , "string"
(function() local k = eck:parse().ec local d = o.digest.digest('sha256', 'm', true) local s = o.ec.do_sign(k, d) return type(s), o.ec.do_verify(k, d, s), o.ec.do_verify(k, o.digest.digest('sha256', 'n', true), s) end)() => "string" , true , false
(function() local k = eck:parse().ec local d = o.digest.digest('sha256', 'm', true) local r, s = o.ec.do_sign(k, d, false) return type(r), type(s), o.ec.do_verify(k, d, r, s) end)() => "userdata" , "userdata" , true
(function() local k = eck:parse().ec local d = o.digest.digest('sha256', 'm', true) local s, e = o.ec.sign(k, d, 'sha256') return type(s), e, o.ec.verify(k, d, s, 'sha256'), o.ec.verify(k, o.digest.digest('sha256', 'n', true), s, 'sha256') end)() => "string" , nil , true , false
o.ec.do_sign() => ERR "[string \"return o.ec.do_sign()\"]:1: bad argument #1 to 'do_sign' (openssl.ec_key expected)"
o.ec.sign('x') => ERR "[string \"return o.ec.sign('x')\"]:1: bad argument #1 to 'sign' (openssl.ec_key expected)"
o.ec.verify() => ERR "[string \"return o.ec.verify()\"]:1: bad argument #1 to 'verify' (openssl.ec_key expected)"
kind(rsa), o.rsa.isprivate(rsa), o.rsa.size(rsa) => "openssl.rsa" , true , 128
o.rsa.generate_key('x') => ERR "[string \"return o.rsa.generate_key('x')\"]:1: bad argument #1 to 'generate_key' (number expected, got string)"
(function() local p = o.rsa.padding_add('abc', 'pkcs1', 128, true) return #p, p:byte(1, 3) end)() => 128 , 0 , 1 , 255
o.rsa.padding_check(o.rsa.padding_add('abc', 'pkcs1', 128, true), 'pkcs1', 128, true) => "abc"
(function() local p = o.rsa.padding_add('abc', 'pkcs1', rsa, false) return #p, o.rsa.padding_check(p, 'pkcs1', rsa, false) end)() => 128 , "abc"
(function() local p = o.rsa.padding_add('abc', 'oaep', 128) return #p, o.rsa.padding_check(p, 'oaep', 128) end)() => 128 , "abc"
o.rsa.padding_add(('a'):rep(200), 'pkcs1', 128, true) => nil , nil , 118
o.rsa.padding_add('abc', 'no', 128) => nil , nil , 118
o.rsa.padding_add('abc', 'zz', 128) => ERR "[string \"return o.rsa.padding_add('abc', 'zz', 128)\"]:1: bad argument #2 to 'padding_add' (invalid option 'zz')"
o.rsa.padding_add('abc', 'pkcs1', 128) => ERR "[string \"return o.rsa.padding_add('abc', 'pkcs1', 128)...\"]:1: bad argument #4 to 'padding_add' (boolean expected, got no value)"
o.rsa.padding_add() => ERR "[string \"return o.rsa.padding_add()\"]:1: bad argument #1 to 'padding_add' (string expected, got no value)"
o.rsa.padding_check(('a'):rep(128), 'pkcs1', 128, true) => nil , nil , 114
o.rsa.set_engine(rsa) => (none)
(function() local a, b, c, d, e = o.pkey.seal_init(pk, 'aes-128-cbc') local x = o.pkey.seal_update(a, 'hello ') .. o.pkey.seal_update(a, 'world') .. o.pkey.seal_final(a) local i = o.pkey.open_init(pk, b, c, 'aes-128-cbc') return kind(a), type(b), #c, #x, o.pkey.open_update(i, x) .. o.pkey.open_final(i) end)() => "openssl.evp_cipher_ctx" , "string" , 16 , 16 , "hello world"
(function() local a, b, c = o.pkey.seal_init({ pk, pk }, 'aes-128-cbc') return kind(a), type(b), type(b) == 'table' and #b, #c end)() => ERR "[string \"return (function() local a, b, c = o.pkey.sea...\"]:1: attempt to get length of a nil value (local 'c')"
o.pkey.seal_init() => ERR "[string \"return o.pkey.seal_init()\"]:1: bad argument #1 to 'seal_init' (must be openssl.evp_pkey or array)"
o.pkey.seal_init(pk, 'zz') => ERR "[string \"return o.pkey.seal_init(pk, 'zz')\"]:1: bad argument #2 to 'seal_init' (must be a string, NID number or asn1_object identity cipher method)"
o.pkey.seal_init({}, 'aes-128-cbc') => ERR "[string \"return o.pkey.seal_init({}, 'aes-128-cbc')\"]:1: bad argument #1 to 'seal_init' (empty array)"
o.pkey.open_init(pk) => ERR "[string \"return o.pkey.open_init(pk)\"]:1: bad argument #2 to 'open_init' (string expected, got no value)"
o.pkey.seal_update('x') => ERR "[string \"return o.pkey.seal_update('x')\"]:1: bad argument #1 to 'seal_update' (openssl.evp_cipher_ctx expected)"
o.pkey.seal_final() => ERR "[string \"return o.pkey.seal_final()\"]:1: bad argument #1 to 'seal_final' (openssl.evp_cipher_ctx expected)"
o.pkey.open_update() => ERR "[string \"return o.pkey.open_update()\"]:1: bad argument #1 to 'open_update' (openssl.evp_cipher_ctx expected)"
o.pkey.open_final() => ERR "[string \"return o.pkey.open_final()\"]:1: bad argument #1 to 'open_final' (openssl.evp_cipher_ctx expected)"
kind(o.pkey.as_sm2(eck)) => "nil"
o.pkey.as_sm2() => ERR "[string \"return o.pkey.as_sm2()\"]:1: bad argument #1 to 'as_sm2' (openssl.evp_pkey expected)"
N(o.srp.calc_x(bn.number(5), 'user', 'pass')) => "830207666953063746652966597791961258538406625299"
o.srp.calc_x(5, 'user', 'pass') => ERR "[string \"return o.srp.calc_x(5, 'user', 'pass')\"]:1: bad argument #1 to 'calc_x' (openssl.bn expected)"
o.srp.calc_x(bn.number(5)) => ERR "[string \"return o.srp.calc_x(bn.number(5))\"]:1: bad argument #2 to 'calc_x' (string expected, got no value)"
o.ssl.alert_type(1 << 8), o.ssl.alert_type(2 << 8), o.ssl.alert_type(2 << 8, true), o.ssl.alert_type(0) => "U" , "U" , "unknown" , "U"
o.ssl.alert_desc(40), o.ssl.alert_desc(40, true), o.ssl.alert_desc(255), o.ssl.alert_desc(255, true) => "HF" , "handshake failure" , "UK" , "unknown"
o.ssl.alert_type() => ERR "[string \"return o.ssl.alert_type()\"]:1: bad argument #1 to 'alert_type' (number expected, got no value)"
kind(o.ssl.session_new()), type(o.ssl.session_new():time()), o.ssl.session_new():timeout() => "openssl.ssl_session" , "number" , 304
o.ssl.session_read('') => ?
o.ssl.session_read('abc') => ?
o.ssl.session_read() => ?
(function() local a = o.ts.ts_accuracy_new(1, 2, 3) return kind(a), a:totable(), o.hex(a:export()) end)() => "openssl.ts_accuracy" , {micros=3, millis=2, seconds=1} , "3009020101800102810103"
(function() local a = o.ts.ts_accuracy_read(o.ts.ts_accuracy_new(1, 2, 3):export()) return kind(a), a:totable() end)() => "openssl.ts_accuracy" , {micros=3, millis=2, seconds=1}
o.ts.ts_accuracy_new() => openssl.ts_accuracy: PTR
o.ts.ts_accuracy_read('') => nil
o.ts.ts_accuracy_read('zz') => nil
o.ts.ts_msg_imprint_read('') => nil
o.ts.ts_msg_imprint_read('zz') => nil
(function() local m = o.ts.ts_msg_imprint_new and o.ts.ts_msg_imprint_new(o.digest.digest('sha256', 'm', true), 'sha256') if not m then return 'none' end local r = o.ts.ts_msg_imprint_read(m:export()) return kind(r), r:totable() end)() => "openssl.ts_msg_imprint" , {algo=openssl.x509_algor: PTR, msg=openssl.asn1_string: PTR}
o.ts.req_read('') => nil
o.ts.req_read() => ERR "[string \"return o.ts.req_read()\"]:1: bad argument #1 to 'req_read' (only support string or openssl.bio)"
o.ts.resp_read('zz') => nil
o.ts.resp_read() => ERR "[string \"return o.ts.resp_read()\"]:1: bad argument #1 to 'resp_read' (only support string or openssl.bio)"
kind(o.ts.verify_ctx_new()) => "openssl.ts_verify_ctx"
K(o.x509.certtypes()[1] or {}), #o.x509.certtypes() => "lname:string nid:number sname:string" , 10
#o.x509.purpose() > 3, o.x509.purpose()[1] => true , {flags=0, name="SSL client", purpose=1, sname="sslclient", trust=2}
o.x509.verify_cert_error_string(0), o.x509.verify_cert_error_string(10), o.x509.verify_cert_error_string(9999) => "ok" , "certificate has expired" , "unknown certificate verification error"
o.x509.verify_cert_error_string() => ERR "[string \"return o.x509.verify_cert_error_string()\"]:1: bad argument #1 to 'verify_cert_error_string' (number expected, got no value)"
o.ocsp.response_read('zz') => (none)
o.ocsp.response_read('') => (none)
o.ocsp.response_read() => ERR "[string \"return o.ocsp.response_read()\"]:1: bad argument #1 to 'response_read' (only support string or openssl.bio)"
kind(o.pkcs7.create({})) => "openssl.pkcs7"
o.cms.data and kind(o.cms.data(o.bio.mem('abc'))) => "openssl.cms"
o.cms.data() => ERR "[string \"return o.cms.data()\"]:1: bad argument #1 to 'data' (only support string or openssl.bio)"
o.rand_add('seed'), o.rand_add('seed', 1) => nil
o.rand_add() => ERR "[string \"return o.rand_add()\"]:1: bad argument #1 to 'rand_add' (string expected, got no value)"
o.rand_load('/none/none') => true
o.rand_write('/none/none') => ?
o.lhash_load('/none/none') => openssl.lhash: PTR
o.lhash_read('/none/none') => ERR "[string \"return o.lhash_read('/none/none')\"]:1: bad argument #1 to 'lhash_read' (ERROR at LINE 1)"
o.lhash_load() => ERR "[string \"return o.lhash_load()\"]:1: bad argument #1 to 'lhash_load' (string expected, got no value)"
o.lhash_read() => ERR "[string \"return o.lhash_read()\"]:1: bad argument #1 to 'lhash_read' (only support string or openssl.bio)"
tostring(require('openssl').bn.number(255)), require('openssl').bn.number(255):__tostring() => "255" , "255"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
