-- ssl.context, ssl.core and what else the net modules hold that no other test called: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
require 'ssl' sc = require 'ssl.context' co = require 'ssl.core' K = function(t) local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function C() return assert(sc.create('tlsv1_2')) end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
type(sc.create('tlsv1_2')), tostring(sc.create('any')):gsub('0x%x+', 'P') => "userdata" , "SSL context: P" , 1
sc.create() => ERR "[string \"return sc.create()\"]:1: bad argument #1 to 'create' (string expected, got no value)"
sc.create('zz') => nil , "invalid protocol (zz)"
sc.create('tlsv1_9') => nil , "invalid protocol (tlsv1_9)"
sc.setmode(C(), 'client'), sc.setmode(C(), 'server') => true , true
sc.setmode(C(), 'zz') => false , "invalid mode (zz)"
sc.setmode(5, 'client') => ERR "[string \"return sc.setmode(5, 'client')\"]:1: bad argument #1 to 'setmode' (SSL:Context expected, got number)"
sc.setcipher(C(), 'ECDHE-RSA-AES128-GCM-SHA256') => true
sc.setcipher(C(), 'zz') => false , "error setting cipher list (no cipher match)"
sc.setcipher(C()) => ERR "[string \"return sc.setcipher(C())\"]:1: bad argument #2 to 'setcipher' (string expected, got no value)"
sc.setciphersuites(C(), 'TLS_AES_128_GCM_SHA256') => true
sc.setciphersuites(C(), 'zz') => false , "error setting cipher list (no cipher match)"
sc.setdepth(C(), 3) => true
sc.setdepth(C(), 'x') => ERR "[string \"return sc.setdepth(C(), 'x')\"]:1: bad argument #2 to 'setdepth' (number expected, got string)"
sc.setverify(C(), 'none'), sc.setverify(C(), 'peer', 'fail_if_no_peer_cert') => true , true
sc.setverify(C(), 'zz') => false , "invalid verify option (zz)"
sc.setverify(C()) => true
sc.setoptions(C(), 'all'), sc.setoptions(C(), 'no_sslv3', 'no_ticket') => true , true
sc.setoptions(C(), 'zz') => false , "invalid option (zz)"
sc.setoptions(C()) => true
sc.setcurve and sc.setcurve(C(), 'prime256v1') => true
sc.setcurve and sc.setcurve(C(), 'zz') => false
sc.setcurveslist and sc.setcurveslist(C(), 'P-256:P-384') => true
sc.setcurveslist and sc.setcurveslist(C(), 'zz') => false
sc.setalpn(C(), '\2h2') => true
sc.setalpn(C(), 5) => false , "error setting ALPN ((null))"
sc.setalpn(C()) => ERR "[string \"return sc.setalpn(C())\"]:1: bad argument #2 to 'setalpn' (string expected, got no value)"
sc.setalpncb(C(), function() end) => true
sc.setdhparam(C(), function() end) => (none)
sc.setdane and sc.setdane(C()) => ?
sc.locations(C(), '/no/such.pem', nil) => false , "error loading CA locations (No such file or directory)"
sc.locations(C()) => false , "error loading CA locations (no such file)"
sc.loadcert(C(), '/no/such.pem') => false , "error loading certificate (No such file or directory)"
sc.loadkey(C(), '/no/such.pem') => ERR "invalid callback value"
sc.loadkey(C(), '/no/such.pem', 5) => ERR "invalid callback value"
sc.checkkey(C()) => false
sc.setpskhint and sc.setpskhint(C(), 'x') => true
sc.setclientpskcb and sc.setclientpskcb(C(), function() end) => true
sc.setserverpskcb and sc.setserverpskcb(C(), function() end) => true
co.copyright() => "LuaSec 1.3.2 - Copyright (C) 2006-2023 Bruno Silvestre, UFG"
type(co.create(C())) => "nil"
co.create(5) => ERR "[string \"return co.create(5)\"]:1: bad argument #1 to 'create' (invalid context)"
(function() local c = C() sc.setmode(c, 'client') local s = co.create(c) co.setfd(s, -1) return type(s), type(co.compression) end)() => "userdata" , "function"
(function() local c = C() sc.setmode(c, 'client') local s = co.create(c) return co.compression(s), co.info(s) end)() => nil
co.setmethod and type(co.setmethod) => "function"
type(require('ssl.https').tcp({ protocol = 'any', mode = 'client', verify = 'none' })) => "function"
type(require('socket.serial')) => "function"
K(require('socket').sinkt), K(require('socket').sourcet) => "close-when-done:function default:function http-chunked:function keep-open:function" , "by-length:function default:function http-chunked:function until-closed:function"
(function() local f = {} local s = require('socket').sink('close-when-done', { send = function(_, d) f[#f + 1] = d return 1 end, close = function() f[#f + 1] = 'closed' end }) s('ab') s(nil) return table.concat(f, ',') end)() => "ab,closed"
(function() local f = {} local s = require('socket').sink('keep-open', { send = function(_, d) f[#f + 1] = d return 1 end, close = function() f[#f + 1] = 'closed' end }) s('ab') s(nil) return table.concat(f, ',') end)() => "ab"
(function() local f = {} local s = require('socket').sinkt['http-chunked']({ send = function(_, d) f[#f + 1] = d return 1 end }) s('ab') s(nil) return table.concat(f, ',') end)() => "2\13\nab\13\n,0\13\n\13\n"
(function() local s = require('socket').source('by-length', { receive = function(_, n) return ('x'):rep(n) end }, 5) return s(), s() end)() => "xxxxx" , nil
(function() local n = 0 local s = require('socket').source('until-closed', { receive = function() n = n + 1 if n == 1 then return 'ab' end return nil, 'closed', 'cd' end, close = function() end }) return s(), s(), s() end)() => "ab" , "cd" , nil
(function() local l = { '2', 'ab', '', '0', '' } local s = require('socket').sourcet['http-chunked']({ receive = function(_, p) return table.remove(l, 1) end }, {}) return s(), s() end)() => "ab"
require('socket.http').genericform and type(require('socket.http').genericform('http://a/b')) => "table"
require('socket.ftp').genericform('ftp://a/b;type=i').type => "i"
require('lcurl').init and tostring(require('lcurl').init() ~= nil) => "false"
type(require('lcurl').__getregistry()), type(require('lcurl.safe').__getregistry()) => "table" , "table"
#require('websocket.tools').generate_key(), require('websocket.tools').generate_key('x'):sub(-1) => 24 , "="
type(require('websocket.ev_common').async_send), type(require('websocket.ev_common').message_io) => "function" , "function"
require('websocket.server_copas').listen() => ERR "ext/websocket/server_copas.lua:55: assertion failed!"
require('websocket.server_ev').listen() => ERR "ext/websocket/server_ev.lua:143: assertion failed!"
require('websocket.server_copas').listen({}) => ERR "ext/websocket/server_copas.lua:55: assertion failed!"
require('copas').dohandshake() => ERR "ext/copas.lua:889: cannot wrap socket into a secure socket (using 'ssl.wrap()') without parameters/context"
type(require('copas').debug.socket) => "function"
require('copas.http').open and type(require('copas.http').open) => "function"
require('mqtt.luasocket_ssl').shutdown({ sock = { close = function() return 5 end } }) => (none)
type(require('mqtt.protocol5')._parse_packet_connect_continue) => "function"
require('mqtt.protocol').parse_packet_connect_input() => ERR "ext/mqtt/protocol.lua:620: attempt to index a nil value (local 'input')"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
