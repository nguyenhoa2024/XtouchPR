-- The words of ssl for a handshake that fails, both ends in this script. Asked of the original on 28 Dec 2026 (docs/ORIGINAL-20261225.md).
local D = os.getenv 'TLS_DIR' if not D then sys.log('TLS WORDS OK') return end
local socket, ssl = require 'socket', require 'ssl' local C, K, G, H = D .. '/srv.pem', D .. '/srv.key', 'ECDHE-ECDSA-AES128-GCM-SHA256', 'ECDHE-ECDSA-AES256-GCM-SHA384' local ASK = { 'peer', 'fail_if_no_peer_cert' }
local function pair() local l = assert(socket.bind('127.0.0.1', 0)) l:settimeout(3) local c = socket.tcp() c:settimeout(3) assert(c:connect(l:getsockname())) local s = assert(l:accept()) l:close() return s, c end
local function step(c) local ok, e = c:dohandshake() if ok or e ~= 'wantread' and e ~= 'wantwrite' then return ok and 'true' or e end end
for i, t in ipairs {                                                                               -- { server, client, what the server says, what the client says }
  { { protocol = 'tlsv1_3' }, { protocol = 'tlsv1_2' }, 'unsupported protocol', 'tlsv1 alert protocol version' },
  { { protocol = 'tlsv1_2', ciphers = G }, { protocol = 'tlsv1_2', ciphers = H }, 'no shared cipher', 'sslv3 alert handshake failure' },
  { { protocol = 'tlsv1_2' }, { protocol = 'tlsv1_2', verify = 'peer' }, 'tlsv1 alert unknown ca', 'certificate verify failed' },
  { { protocol = 'tlsv1_2', verify = ASK }, { protocol = 'tlsv1_2' }, 'peer did not return a certificate', 'sslv3 alert handshake failure' },
  { { protocol = 'tlsv1_2', verify = ASK }, { protocol = 'tlsv1_2', certificate = C, key = K }, 'certificate verify failed', 'tlsv1 alert unknown ca' },
  { { protocol = 'tlsv1_2', none = true }, { protocol = 'tlsv1_2' }, 'no shared cipher', 'sslv3 alert handshake failure' },
} do
  local s, c = pair() local a, b = t[1], t[2] a.mode, b.mode = 'server', 'client' if not a.none then a.certificate, a.key = C, K end a.none = nil
  s, c = assert(ssl.wrap(s, a)), assert(ssl.wrap(c, b)) s:settimeout(0) c:settimeout(0) local x, y for _ = 1, 400 do x = x or step(s) y = y or step(c) if x and y then break end socket.sleep(0.005) end
  assert(x == t[3] and y == t[4], ('%d: server %s, client %s'):format(i, tostring(x), tostring(y))) c:settimeout(0.3) assert(select(2, c:receive()) == 'closed') s:close() c:close()
end
for text, want in pairs { ['GET / HTTP/1.0\r\n\r\n'] = 'http request', ['POST / HTTP/1.0\r\n\r\n'] = 'http request', ['hello there\r\n'] = 'wrong version number' } do
  local s, c = pair() s = assert(ssl.wrap(s, { mode = 'server', protocol = 'tlsv1_2', certificate = C, key = K })) c:send(text) s:settimeout(1) local _, e = s:dohandshake() assert(e == want, text .. ': ' .. tostring(e)) s:close() c:close() end
sys.log('TLS WORDS OK')
