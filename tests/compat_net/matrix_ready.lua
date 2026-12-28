-- Valid calls of socket, ftp, http, smtp, copas, ssl, websocket and mqtt functions that other tests only call with wrong arguments; peers are the test servers or tasks of this process.
-- Expectations: public documentation of each library and what the peer received.
local function eq(a, b, n) if a ~= b then error(('%s: %q, expected %q'):format(n, tostring(a), tostring(b)), 2) end end
local socket, ltn12 = require 'socket', require 'ltn12'
local host, ftp_port, http_port = '127.0.0.1', os.getenv 'FTP_PORT', os.getenv 'HTTP_PORT'
-- socket
do
  local l = assert(socket.bind(host, 0)) l:settimeout(3) local _, port = l:getsockname()
  local c = assert(socket.connect4(host, port)) local s = assert(l:accept()) eq((select(3, c:getpeername())), 'inet', 'connect4') c:close() s:close() l:close()
  local l6 = socket.bind('::1', 0) if l6 then l6:settimeout(3) local _, p6 = l6:getsockname() local c6 = assert(socket.connect6('::1', p6)) eq((select(3, c6:getpeername())), 'inet6', 'connect6') c6:close() l6:close() end
  local r, e = socket.connect4(host, 1) eq(r, nil, 'connect4 refused') eq(e, 'connection refused', 'connect4 reason')
  local t = socket.gettime() socket.sleep(0.05) assert(socket.gettime() - t >= 0.045, 'sleep') eq(select('#', socket.sleep(0)), 0, 'sleep(0)')
  eq((socket.skip(1, 'a', 'b')), 'b', 'skip') eq(select('#', socket.skip(3, 1, 2)), 0, 'skip past the end') eq((socket.skip(0, 'a')), 'a', 'skip(0)')
  local u = assert(socket.udp()) assert(u:setsockname(host, 0)) local uh, up = u:getsockname() u:settimeout(2) local v = assert(socket.udp()) assert(v:sendto('gói', uh, up)) local d, from = u:receivefrom() eq(d, 'gói', 'receivefrom') eq(from, host, 'receivefrom host') u:settimeout(0) eq((select(2, u:receivefrom())), 'timeout', 'receivefrom timeout') u:close() v:close()
end
-- socket.ftp
do
  local ftp = require 'socket.ftp' local base = 'ftp://' .. host .. ':' .. ftp_port
  eq((ftp.get(base .. '/a.txt;type=i')), 'hello', 'ftp.get') local got = {} eq((ftp.get { host = host, port = ftp_port, path = '/a.txt', type = 'i', sink = ltn12.sink.table(got) }), 1, 'ftp.get{}') eq(table.concat(got), 'hello', 'ftp.get sink')
  eq((ftp.put(base .. '/ready.txt;type=i', 'chữ')), #'chữ', 'ftp.put') eq((ftp.get(base .. '/ready.txt;type=i')), 'chữ', 'ftp.put, read again') assert(ftp.command { host = host, port = ftp_port, command = 'dele', argument = 'ready.txt', check = 250 }, 'ftp.command') eq((ftp.get(base .. '/ready.txt')), nil, 'gone')
  local f = assert(ftp.open(host, ftp_port)) assert(f:greet()) assert(f:login('anonymous', 'x')) assert(f:pasv()) assert(f:quit()) f:close() eq((pcall(ftp.open, host, 1)), false, 'ftp.open refused')
end
-- socket.http.open
do
  local http = require 'socket.http' local h = assert(http.open(host, tonumber(http_port), socket.tcp)) h:sendrequestline('GET', '/') h:sendheaders { host = host, connection = 'close' } local code = h:receivestatusline() assert(math.type(code) == 'integer' and code >= 200 and code < 500, code) assert(type(h:receiveheaders()) == 'table') h:close()
end
-- copas: a server and a client in one loop; receivePartial, smtp and ftp of copas
do
  local copas = require 'copas' local l = assert(socket.bind(host, 0)) local _, port = l:getsockname() local mail = {}
  copas.addserver(l, copas.handler(function(s)
    s:send '220 test ESMTP\r\n' local data
    while true do
      local line = s:receive '*l' if not line then break end mail[#mail + 1] = line
      if data then if line == '.' then data = false s:send '250 queued\r\n' end
      elseif line:sub(1, 4) == 'EHLO' then s:send '250-test\r\n250 8BITMIME\r\n' elseif line == 'DATA' then data = true s:send '354 go\r\n' elseif line == 'QUIT' then s:send '221 bye\r\n' break else s:send '250 ok\r\n' end
    end
  end))
  local lp = assert(socket.bind(host, 0)) local _, pp = lp:getsockname() copas.addserver(lp, copas.handler(function(s) s:send 'part' copas.sleep(0.2) s:send 'rest' end))
  local part, sent, got, err
  copas.addthread(function()
    local ok, e = pcall(function()
      local c = copas.wrap(socket.tcp()) assert(c:connect(host, pp)) local data, why, some = copas.receivePartial(c.socket or c, 100) part = data or some
      sent = table.pack(require('copas.smtp').send { from = '<a@test>', rcpt = '<b@test>', server = host, port = port, domain = 'test', source = require('socket.smtp').message { headers = { subject = 'chào' }, body = 'line\r\n.dot\r\n' } })
      local t, cf = {}, require 'copas.ftp' eq((cf.get { host = host, port = ftp_port, path = '/a.txt', type = 'i', sink = ltn12.sink.table(t) }), 1, 'copas.ftp.get{}') got = table.concat(t)
      eq(cf.command { host = host, port = ftp_port, command = 'noop' }, 1, 'copas.ftp.command')      -- the text form and put fail inside the library itself, in the original too
    end) if not ok then err = e end copas.removeserver(l) copas.removeserver(lp)
  end)
  copas.loop() if err then error(err, 0) end eq(part, 'part', 'receivePartial') eq(sent[1], 1, 'smtp.send ' .. tostring(sent[2])) eq(got, 'hello', 'copas.ftp.get') local all = table.concat(mail, '\n') assert(all:find('MAIL FROM:<a@test>', 1, true) and all:find('Subject: chào', 1, true) and all:find('\n..dot\n', 1, true), all)
end
-- smtp.open only connects: the listener has the connection afterwards
do
  local l = assert(socket.bind(host, 0)) local _, port = l:getsockname() l:settimeout(3) local s = require('socket.smtp').open(host, port) local c = assert(l:accept(), 'smtp.open') assert(s.greet and s.auth and s.send) s:close() c:settimeout(3) eq((select(2, c:receive())), 'closed', 'smtp close') c:close() l:close()
end
-- websocket: listener with the copas client
do
  local copas, client = require 'copas', require 'websocket.client' local port do local l = socket.bind(host, 0) port = select(2, l:getsockname()) l:close() end port = tonumber(port)
  local seen, answer, err, server server = require('websocket.server_copas').listen { interface = host, port = port, protocols = { echo = function(ws) local m = ws:receive() seen = m ws:send('lại ' .. m) ws:close() end } }
  copas.addthread(function() local ok, e = pcall(function() local c = client.copas { timeout = 2 } assert(c:connect('ws://' .. host .. ':' .. port, 'echo')) c:send 'tin' answer = c:receive() c:close() end) if not ok then err = e end server:close() end)
  for _ = 1, 400 do copas.step(0.01) if err or answer then break end end if err then error(err, 0) end eq(seen, 'tin', 'server_copas.listen') eq(answer, 'lại tin', 'websocket answer')
  local o = require('websocket.sync').extend { sock_send = function(_, s) return #s end, sock_receive = function() return nil, 'closed' end, sock_connect = function() end, sock_close = function() end } eq(o.state, 'CLOSED', 'sync.extend') assert(o.send and o.receive and o.connect and o.close)
end
-- mqtt.run_sync without a broker
do local mqtt = require 'mqtt' local cl = mqtt.client { uri = host .. ':1', clean = true, id = 'x' } local why cl:on { error = function(e) why = e end } local ok, e = mqtt.run_sync(cl) eq(ok, false, 'run_sync') assert(tostring(e):find('connection refused', 1, true), e) end
-- ssl contexts
do
  local dir = os.getenv 'TLS_DIR'
  if dir then
    local ctx = require 'ssl.context' local c = assert(ctx.create 'any') eq((ctx.loadcert(c, dir .. '/srv.pem')), true, 'loadcert') eq((ctx.loadkey(c, dir .. '/srv.key', nil)), true, 'loadkey') eq((ctx.checkkey(c)), true, 'checkkey') eq((ctx.locations(c, dir .. '/srv.pem')), true, 'locations') eq((ctx.locations(c, dir .. '/none')), false, 'locations none') eq((ctx.loadcert(c, dir .. '/none')), false, 'loadcert none') eq((ctx.loadkey(c, dir .. '/none', nil)), false, 'loadkey none')
  end
end
sys.log('MATRIX OK')
