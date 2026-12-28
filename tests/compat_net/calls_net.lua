-- Valid calls of network functions that other tests only refuse or skip; peers are the test servers and tasks of this process.
-- Expectations: the documentation and source of each library (LuaSocket, LuaSec, copas, luamqtt, lua-websockets, slaxml, lua-openssl, lua-path) and what the peer received.
local socket, host = require 'socket', '127.0.0.1' local FTP, HTTP, TLS, TLS12 = os.getenv 'FTP_PORT', os.getenv 'HTTP_PORT', tonumber(os.getenv 'TLS_PORT'), tonumber(os.getenv 'TLS_PORT12') local D = os.getenv 'TLS_DIR'
local wrong = {} local function T(name, f) local ok, e = pcall(f) if not ok then wrong[#wrong + 1] = name .. ': ' .. tostring(e) end end
local function eq(a, b, n) if a ~= b then error(('%s: %q, expected %q'):format(n, tostring(a), tostring(b)), 2) end end
local function err(part, f, ...) local ok, e = pcall(f, ...) if ok or not tostring(e):find(part, 1, true) then error(('want error %q, got %s %s'):format(part, tostring(ok), tostring(e)), 2) end end
local function pair() local l = assert(socket.bind(host, 0)) l:settimeout(3) local c = assert(socket.connect(host, (select(2, l:getsockname())))) local s = assert(l:accept()) l:close() c:settimeout(3) s:settimeout(3) return c, s end
local base = 'ftp://' .. host .. ':' .. FTP
T('ftpPut argument order', function()
  local upload = ftp.upload
  ftp.upload = table.pack
  local ok, why = pcall(function()
    local remote = 'FTP://host/file'
    for _, path in ipairs { 'missing', 'http://local' } do
      local args = ftpPut(remote, path, nil, false)
      eq(args[1], path, 'local path')
      eq(args[2], remote, 'remote URL')
      eq(args.n, 4, 'argument count')
      eq(args[4], false, 'resume')
      eq(ftpPut(path, remote)[1], path, 'file first')
    end
    eq(ftpPut('ftp://local', remote)[1], 'ftp://local', 'ambiguous URLs')
    eq(ftpPut('abc://local', 'host')[1], 'abc://local', 'other scheme')
    eq(ftpPut(1, remote)[1], 1, 'delegate type checks')
  end)
  ftp.upload = upload
  assert(ok, why)
end)
T('ftp commands', function()
  local tmp = os.getenv 'FTP_TMP' .. '/calls' eq((ftpGet(base .. '/a.txt', tmp)), true, 'ftpGet') eq(file.reads(tmp), 'hello', 'ftpGet') file.writes(tmp, 'gửi lên') do local ok, e = ftpPut(base .. '/calls.txt', tmp) eq(ok, true, 'ftpPut ' .. tostring(e)) end eq(ftp.size(base .. '/calls.txt'), #'gửi lên', 'ftpPut') file.writes(tmp, 'ngắn') eq((ftpPut(tmp, base .. '/calls.txt')), true, 'ftpPut, the file first') eq(ftp.size(base .. '/calls.txt'), #'ngắn', 'ftpPut, the file first') err('string expected', ftpGet) err('string expected', ftpPut, base)
  eq((ftpGet(base .. '/none', tmp)), false, 'ftpGet none') eq((ftpPut(base .. '/x', '/none/file')), false, 'ftpPut none')
  local sz = require 'sz' for n, f in pairs { ['ftp.cmd'] = ftp.cmd, ['sz.ftp.cmd'] = sz.ftp.cmd } do local ok, e = f(base .. '/', 'NOOP') eq(ok ~= nil and ok ~= false, true, n .. ' ' .. tostring(e)) err('string expected', f) err('string expected', f, base) ok, e = f(base .. '/', 'NONSENSE') eq(not ok, true, n .. ', a command the server refuses') assert(e, 'its reason') ok, e = f('ftp://127.0.0.1:1/', 'NOOP') eq(e, "Couldn't connect to server", n .. ' refused') end
  assert(sz.ftp.cmd(base .. '/', 'DELE calls.txt')) eq((ftp.size(base .. '/calls.txt')), nil, 'gone') eq(sz.ftp.try_connect(base .. '/'), true, 'try_connect') local ok, e = sz.ftp.try_connect('ftp://127.0.0.1:1/') eq(ok, false, 'try_connect refused') eq(e, "Couldn't connect to server", 'its reason')
end)
T('sinks and sources', function()
  require 'socket.http' local c, s = pair() local k = socket.sinkt['keep-open'](c) eq(k 'ab', 2, 'keep-open, bytes sent') eq(k(nil), 1, 'keep-open, the end') eq(s:receive(2), 'ab', 'keep-open') k = socket.sinkt['http-chunked'](c) k 'xin' k(nil) eq(s:receive(13), '3\r\nxin\r\n0\r\n\r\n', 'http-chunked')
  k = socket.sinkt.default(c) eq(k 'cd', 2, 'default') eq(s:receive(2), 'cd', 'default') local r = socket.sourcet['by-length'](s, 5) c:send 'helloREST' eq(r(), 'hello', 'by-length') eq(r(), nil, 'by-length, the end') r = socket.sourcet.default(s) k = socket.sinkt['close-when-done'](c) k '!' k(nil) eq(r(), 'REST!', 'until-closed (default)') eq(r(), nil, 'the end') eq((select(2, c:send 'x')), 'closed', 'close-when-done') s:close()
  c, s = pair() c:send '4\r\nmoc!\r\n0\r\nx: 1\r\n\r\n' local head = {} r = socket.sourcet['http-chunked'](s, head) eq(r(), 'moc!', 'source http-chunked') eq(r(), nil, 'its end') eq(head.x, '1', 'its trailer') r = socket.sourcet['until-closed'](s) c:send 'tail' c:close() eq(r(), 'tail', 'until-closed') eq(r(), nil, 'until-closed, the end') s:close()
end)
T('copas', function()
  local copas = require 'copas' local l = assert(socket.bind(host, 0)) local port = select(2, l:getsockname()) local part, names, e1 = nil, {}, nil copas.addserver(l, copas.handler(function(s) s:send 'part' copas.sleep(0.1) s:send 'rest' end))
  copas.addthread(function() local ok, e = pcall(function() local raw = socket.tcp() raw:settimeout(0) copas.connect(raw, host, port) local d, why, some = copas.receivepartial(raw, 100) part = d or some raw:close()
    local watch = copas.debug.socket(socket.tcp()) names[1] = type(watch.receive) end) e1 = not ok and e or nil copas.removeserver(l) end) copas.loop() eq(e1, nil, 'copas') eq(part, 'part', 'receivepartial') eq(names[1], 'function', 'debug.socket')
  local h, code copas.addthread(function() local ok, e = pcall(function() h = require('copas.http').open { host = host, port = tonumber(HTTP), create = function() return copas.wrap(socket.tcp()) end } h:sendrequestline('GET', '/') h:sendheaders { host = host, connection = 'close' } code = h:receivestatusline() h:close() end) e1 = not ok and e or nil end) copas.loop() eq(e1, nil, 'copas.http.open') assert(math.type(code) == 'integer' and code >= 200 and code < 500, code)
  if D then local ok, e copas.addthread(function() local raw = socket.tcp() copas.connect(raw, host, TLS) local s s, e = copas.dohandshake(raw, { mode = 'client', protocol = 'any' }) ok = s and s:info().protocol if s then s:close() end end) copas.loop() eq(ok, 'TLSv1.3', 'dohandshake ' .. tostring(e)) end
end)
-- a broker of three packets: CONNECT is answered, then the connection ends
local function broker(l, copas, log) copas.addserver(l, copas.handler(function(s) local h = s:receive(2) if not h then return end log[1] = h .. (s:receive(h:byte(2)) or '') s:send '\32\2\0\0' copas.sleep(0.05) end)) end
T('socket.ftp', function()          -- with copas loaded, which wraps them
  local f = require 'socket.ftp' eq((f.get(base .. '/a.txt;type=i')), 'hello', 'get') eq((f.put(base .. '/calls2.txt;type=i', 'chữ')), #'chữ', 'put') assert(f.command { host = host, port = FTP, command = 'dele', argument = 'calls2.txt', check = 250 }, 'command') eq((ftp.size(base .. '/calls2.txt')), nil, 'gone')
  local copas, l, some, e1 = require 'copas', assert(socket.bind(host, 0)), nil, nil local port = select(2, l:getsockname()) copas.addserver(l, copas.handler(function(s) s:send 'part' copas.sleep(0.05) end)) copas.addthread(function() local ok, e = pcall(function() local raw = socket.tcp() raw:settimeout(0) copas.connect(raw, host, port) some = copas.receivepartial(raw, 2) .. copas.receivePartial(raw, 2) raw:close() end) e1 = not ok and e or nil copas.removeserver(l) end) copas.loop() eq(e1, nil, 'receivepartial') eq(some, 'part', 'receivepartial of what is there')
end)
T('mqtt with a server', function() if not D then return end      -- curld.py answers MQTT eight ports after its first
  local mqtt = require 'mqtt' local cl, seen = mqtt.client { uri = host .. ':' .. tonumber(os.getenv 'CURLD_PORT') + 8, clean = true, id = 'calls' }, nil cl:on { connect = function(ack) seen = ack.rc cl:disconnect() end } eq(select('#', mqtt.run_sync(cl)), 0, 'run_sync ends with the connection') eq(seen, 0, 'connected')
end)
T('mqtt', function()
  local mqtt, P = require 'mqtt', require 'mqtt.protocol'
  local function input(s) local t = { 0, available = #s } t.read_func = function(n) local r = s:sub(1, n) s = s:sub(n + 1) t[1] = t[1] + #r return r end return t end
  local bytes = '\0\4MQTT\4\2\0\30\0\2id' local p = assert(P.parse_packet_connect_input(input(bytes))) eq(p.id .. p.keep_alive .. p.version .. tostring(p.clean), 'id304true', 'parse_packet_connect_input') local none, e = P.parse_packet_connect_input(input '\0\4MQTX\4\2\0\30\0\2id') eq(none, false, 'another protocol') eq(e, "expecting 'MQTT' as protocol name but received 'MQTX'", 'its reason') none, e = P.parse_packet_connect_input(input(bytes), 5) eq(none, false, 'another version')
  p = assert(require('mqtt.protocol4')._parse_packet_connect_continue(input '\0\3abc', { type = 1, version = 4, clean = true })) eq(p.id, 'abc', 'protocol4._parse_packet_connect_continue') p = assert(require('mqtt.protocol5')._parse_packet_connect_continue(input '\0\0\2xy', { type = 1, version = 5, clean = true, properties = {}, user_properties = {} })) eq(p.id, 'xy', 'protocol5._parse_packet_connect_continue')
end)
T('mqtt over TLS', function() if not D then return end
  local conn = { host = host, port = TLS, secure_params = { mode = 'client', protocol = 'any', verify = 'none' } } local ok, e = require('mqtt.luasocket_ssl').connect(conn) eq(ok, true, 'luasocket_ssl.connect ' .. tostring(e)) eq(conn.sock:info().protocol, 'TLSv1.3', 'the socket is the secure one') conn.sock:close() ok, e = require('mqtt.luasocket_ssl').connect { host = host, port = 1, secure_params = {} } eq(ok, false, 'refused') eq(e:match '^luasocket connect failed: ' ~= nil, true, e) err('expecting .secure_params', require('mqtt.luasocket_ssl').connect, {})
end)
T('ssl', function() if not D then return end
  local ssl, core = require 'ssl', require 'ssl.core' local s = assert(socket.connect(host, TLS)) local c = assert(ssl.wrap(s, { mode = 'client', protocol = 'any' })) assert(c:dohandshake()) eq(core.compression(c), nil, 'compression: none') core.setmethod('own_word', function(self) return self:info().protocol end) eq(c:own_word(), 'TLSv1.3', 'setmethod') core.setmethod('own_word', nil) c:close() err('expected', core.compression)
  local x = ssl.loadcertificate(file.reads(D .. '/srv.pem')) local serial = x:serial() assert(serial:find '^%x+$', serial) local real = io.popen('openssl x509 -noout -serial -in ' .. D .. '/srv.pem') if real then local v = (real:read 'a'):match 'serial=(%x+)' real:close() if v then eq(serial:gsub('^0+', ''), v:gsub('^0+', ''), 'serial') end end
  eq(x:setencode 'utf8', true, 'setencode') eq(x:setencode 'ai5', true, 'setencode') eq(x:setencode 'none', false, 'setencode, unknown') assert(x:getsignaturename():lower():find 'sha', x:getsignaturename())
end)
T('openssl', function()
  local ok, o = pcall(require, 'openssl') if not ok then return end local c, s = pair() local b = assert(o.bio.socket(c:getfd())) eq(b:write 'qua bio', #'qua bio', 'bio.socket') if b.flush then b:flush() end eq(s:receive(7), 'qua bio', 'bio.socket') c:close() s:close()
end)
T('websocket on ev', function()
  local ev = require 'ev' local loop, seen, answer, closed = ev.Loop.default, nil, nil, nil local l = socket.bind(host, 0) local port = tonumber((select(2, l:getsockname()))) l:close()
  local server = require('websocket.server_ev').listen { interface = host, port = port, protocols = { echo = function(ws) ws:on_message(function(w, m) seen = m w:send('lại ' .. m) end) end } } local c = require('websocket.client_ev')() c:on_open(function(w) w:send 'tin' end) c:on_message(function(w, m) answer = m w:close() end) c:on_close(function() closed = true loop:unloop() end) c:connect('ws://' .. host .. ':' .. port, 'echo')
  ev.Timer.new(function() loop:unloop() end, 4):start(loop) loop:loop() eq(seen, 'tin', 'server_ev.listen') eq(answer, 'lại tin', 'server_ev, the answer') eq(closed, true, 'closed') server:close() err('assertion failed', require('websocket.server_ev').listen, {})
  local a, b = pair() a:settimeout(0) b:settimeout(0) local common, sent, got = require 'websocket.ev_common', nil, nil common.message_io(b, loop, function(m) got = m if sent then loop:unloop() end end, function(e) got = e loop:unloop() end) common.async_send(a, loop)(require('websocket.frame').encode('khung', 1, true), function() sent = true if got then loop:unloop() end end) loop:loop() eq(sent, true, 'async_send') eq(got, 'khung', 'message_io') a:close() b:close()
end)
T('slaxml', function()
  for _, name in ipairs { 'slaxml', 'slaxdom' } do local X, out = require(name), {} local env = setmetatable({ print = function(s) out[#out + 1] = tostring(s) .. '\n' end, io = { write = function(...) for _, v in ipairs { ... } do out[#out + 1] = tostring(v) end end } }, { __index = _G })
    local function said(f, ...) out = {} for i = 1, 9 do local n = debug.getupvalue(f, i) if n == '_ENV' then debug.upvaluejoin(f, i, function() return env end, 1) end end eq(select('#', f(...)), 0, name) return table.concat(out) end local c = X._call
    eq(said(c.pi, 'xml', 'version="1.0"'), '<?xml version="1.0"?>\n', 'pi') eq(said(c.comment, 'ghi'), '<!-- ghi -->\n', 'comment') eq(said(c.startElement, 'a', 'urn:x', 'p'), "<p:a (ns='urn:x')>\n", 'startElement') eq(said(c.startElement, 'a'), '<a>\n', 'startElement, plain') eq(said(c.attribute, 'k', 'v'), '  k="v"\n', 'attribute') eq(said(c.text, 'x', true), '  cdata: "x"\n', 'text') eq(said(c.text, 'x'), '  text: "x"\n', 'text') eq(said(c.closeElement, 'a', nil, 'p'), '</p:a>\n', 'closeElement') end
end)
T('path.findfile', function() local find = require('path.findfile').load(function(o) local r = {} for _, n in ipairs { 'a.txt', 'b.txt' } do r[#r + 1] = o.callback(o.file .. n) end return #r > 0 and r[1] or nil end) eq(find('dir/', 'f', function(n) return n end), 'dir/a.txt', 'findfile.load') end)
T('curl', function()
  local ok, safe = pcall(require, 'lcurl.safe') if not ok then return end eq(select('#', safe.init()), 0, 'lcurl.safe.init') eq(select('#', safe.init(3)), 0, 'a second time changes nothing') local made = require 'cURL.impl.cURL'(safe) local h = assert(made.easy { url = 'http://' .. host .. ':' .. HTTP .. '/' }) local n = 0 assert(h:setopt_writefunction(function(s) n = n + #s end)) assert(h:perform()) assert(h:getinfo_response_code() > 0) h:close() eq(made._VERSION ~= nil, true, 'cURL.impl.cURL')
end)
T('serial', function() eq(type(require 'socket.serial'), 'function', 'socket.serial') local s, e = require 'socket.serial'('/none/tty') eq(s, nil, 'no such device') eq(e, 'No such file or directory', 'its reason') end)
-- the original takes a self-signed certificate in both (asked on 28 Dec 2026)
if os.getenv 'TLS_PORT' then T('sz over TLS', function() local sz, H = require 'sz', 'https://localhost:' .. os.getenv 'TLS_PORT' .. '/echo' assert(sz.http.get(H):find('"method": "GET"', 1, true)) assert(sz.http.post(H, 'a=1'):find('"body": "a=1"', 1, true)) local code, head, body = sz.i82.http.get(H, 5) eq(code, 200, 'i82') eq(type(head), 'table', 'i82') assert(body:find('"path": "/echo"', 1, true)) end) end
T('leaving', function() eq(select('#', socket.__unload()), 0, '__unload') eq(select('#', require('socket.core').__unload()), 0, '__unload') local c, s = pair() c:send 'x' eq(s:receive(1), 'x', 'sockets work on') c:close() s:close() end)
if #wrong > 0 then error(table.concat(wrong, '\n'), 0) end sys.log("CALLS OK")
