-- The client's answer in a TLS handshake leaves in one segment (Lua/tlsflight.h): ClientHello, answer, request = 3. Record by record it was 5 with TLS 1.2 and 4 with TLS 1.3, and each one waited for the server's acknowledgement.
if not os.getenv('TLS_DIR') then sys.log('SKIP: no openssl command') return end
local socket, ssl = require 'socket', require 'ssl' local port, D = tonumber(os.getenv('TLS_PORT')), os.getenv('TLS_DIR')
local function eq(a, b, w) if a ~= b then error(('%s: got %s, expected %s'):format(w, tostring(a), tostring(b)), 2) end end
local GET = 'GET /segs HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n'
for p, version in pairs { tlsv1_2 = 'TLSv1.2', tlsv1_3 = 'TLSv1.3', any = 'TLSv1.3' } do
  local c = socket.connect('127.0.0.1', port) c = assert(ssl.wrap(c, { mode = 'client', protocol = p, verify = 'none' })) c:settimeout(10) assert(c:dohandshake()) eq(c:info().protocol, version, p) assert(c:send(GET))
  local n while true do local l = assert(c:receive('*l')) if l == '' then break end n = tonumber(l:match('^Content%-Length: (%d+)')) or n end local segs = tonumber(c:receive(n)) assert(segs and segs >= 2 and segs <= 3, p .. ': ' .. tostring(segs) .. ' segments') c:close()
end
-- both ends here, one step at a time, with a certificate asked for on both sides: nothing is kept back while the other one waits
for _, p in ipairs { 'tlsv1_2', 'tlsv1_3' } do
  local l = assert(socket.bind('127.0.0.1', 0)) local c = assert(socket.connect('127.0.0.1', (select(2, l:getsockname())))) local s = assert(l:accept()) l:close()
  local own = { protocol = p, key = D .. '/srv.key', certificate = D .. '/srv.pem', cafile = D .. '/ca.pem', verify = { 'peer', 'fail_if_no_peer_cert' } } local a, b = { mode = 'client' }, { mode = 'server' } for k, v in pairs(own) do a[k], b[k] = v, v end
  c, s = assert(ssl.wrap(c, a)), assert(ssl.wrap(s, b)) c:settimeout(0) s:settimeout(0) local cd, sd, n = false, false, 0
  while not (cd and sd) do n = n + 1 assert(n < 2000, p .. ': the handshake does not end') local why if not cd then cd, why = c:dohandshake() assert(cd or why == 'wantread' or why == 'wantwrite', why) end if not sd then sd, why = s:dohandshake() assert(sd or why == 'wantread' or why == 'wantwrite', why) end if n > 20 then socket.sleep(0.001) end end
  c:settimeout(5) s:settimeout(5) assert(c:send('ping\n')) eq(s:receive('*l'), 'ping', p) assert(s:send('pong\n')) eq(c:receive('*l'), 'pong', p) c:close() eq(select(2, s:receive(1)), 'closed', p) s:close()
end
sys.log('TLS FLIGHT OK')
