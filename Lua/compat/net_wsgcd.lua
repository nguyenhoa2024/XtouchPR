-- What the original adds to lua-websockets (observed 2026-12-25 on 1.3.8-20261225, docs/ORIGINAL-20261225.md): websocket.client_gcd, websocket.server_gcd,
-- websocket.frame.new_decoder, websocket.tools.resolve_tcp_addresses / create_tcp_for_family. third_party/lua-websockets stays as upstream.
-- The client and the server work while the script sleeps (sys.msleep), as there: sockets without waiting, looked at by one thread of the script.
local what, M = ...
local type, tostring, pairs, ipairs, next, select, assert = type, tostring, pairs, ipairs, next, select, assert
if what == 'websocket.frame' then
  -- A decoder that keeps an unfinished frame between calls: nil while more bytes are needed, else data, fin, opcode, the place in THIS chunk after the frame, masked.
  function M.new_decoder()
    local pending = ''
    return function(encoded)
      if #encoded == 0 then return nil end
      local held, data = #pending, pending .. encoded
      local decoded, fin, opcode, rest, masked = M.decode(data)
      if not decoded then pending = data return nil end
      pending = '' return decoded, fin, opcode, #data - #rest - held + 1, masked
    end
  end
  return M
elseif what == 'websocket.tools' then
  local sha1 = M.sha1                                                                               -- a C function in the original: checks its argument, takes a number
  function M.sha1(...)
    local s = ... if type(s) == 'number' then s = tostring(s) end
    if type(s) ~= 'string' then error(("bad argument #1 to 'websocket.tools.sha1' (string expected, got %s)"):format(select('#', ...) == 0 and 'no value' or type(s)), 0) end return sha1(s)
  end
  function M.resolve_tcp_addresses(socket, host)
    local list, e = socket.dns.getaddrinfo(host) if not list then return nil, e end
    local out = {} for _, a in ipairs(list) do out[#out + 1] = { addr = a.addr, family = a.family } end return out
  end
  function M.create_tcp_for_family(socket, family)
    if family == 'inet' then return socket.tcp4() elseif family == 'inet6' then return socket.tcp6() end
    return nil, 'unsupported address family: ' .. tostring(family)
  end
  return M
end

local socket, frame, handshake, tools = require('socket'), require('websocket.frame'), require('websocket.handshake'), require('websocket.tools')
local STEP_MS = 10
-- ---------- the thread that looks at every connection ----------
local active, running = {}, false
local function watch(o)
  active[o] = true if running then return end running = true
  thread.dispatch(function()
    while next(active) do
      local now = {} for k in pairs(active) do now[#now + 1] = k end
      for _, k in ipairs(now) do if active[k] then k.__step() end end
      sys.msleep(STEP_MS)
    end
    running = false
  end)
end
local function call(f, ...) if type(f) == 'function' then return f(...) end end

-- ---------- one connection after the handshake: frames in and out ----------
-- `self` is the object of the script; `masked`: a client masks what it sends. Returns the functions the two kinds share.
local function link(self, masked, on)
  local sock, out, sent, buffer, parts, first, said_close = nil, {}, 0, '', nil, nil, false
  local L = {}
  function L.attach(s, ahead) sock, out, sent, buffer, parts, first, said_close = s, {}, 0, ahead or '', nil, nil, false s:settimeout(0) end
  function L.sock() return sock end
  function L.push(bytes) out[#out + 1] = bytes end
  local function finish(clean, code, reason, failure)
    if sock then sock:close() sock = nil end active[self] = nil self.state = 'CLOSED'
    if failure then call(on.error, self, failure) else call(on.close, self, clean, code, reason) end
    if L.gone then L.gone() end
  end
  L.finish = finish
  local function flush()
    while out[1] do
      local n, e, partial = sock:send(out[1], sent + 1) n = n or partial or sent
      if n >= #out[1] then table.remove(out, 1) sent = 0 else sent = n if e ~= 'timeout' and e ~= 'wantwrite' then return e or 'closed' end return end
    end
  end
  function L.close(code, reason)
    if self.state == 'OPEN' then self.state = 'CLOSING' said_close = true out[#out + 1] = frame.encode(frame.encode_close(code or 1000, reason), frame.CLOSE, masked) local e = flush() if e then finish(false, 1006, '') end end
  end
  function L.send(message, opcode)
    if self.state ~= 'OPEN' then return nil, 'invalid state: ' .. tostring(self.state) end
    out[#out + 1] = frame.encode(tostring(message), opcode or frame.TEXT, masked) return true
  end
  -- One look: writes what waits, reads what came, hands out whole messages.
  function L.step()
    local e = flush() if e then return finish(false, 1006, '') end
    local data, why, partial = sock:receive(65536) data = data or partial
    if data and #data > 0 then buffer = buffer .. data end
    while sock do
      local decoded, fin, opcode, rest = frame.decode(buffer) if not decoded then break end buffer = rest
      if opcode == frame.CLOSE then
        local code, reason = frame.decode_close(decoded)
        if not said_close then out[#out + 1] = frame.encode(frame.encode_close(code or 1000, reason), frame.CLOSE, masked) flush() end
        return finish(true, code or 1005, reason or '')
      elseif opcode == frame.PING then out[#out + 1] = frame.encode(decoded, frame.PONG, masked)
      elseif opcode == frame.PONG then
      else
        if opcode ~= frame.CONTINUATION then first, parts = opcode, {} end
        if parts then parts[#parts + 1] = decoded if fin then local message, kind = table.concat(parts), first parts, first = nil, nil call(on.message, self, message, kind) end end
      end
    end
    if sock and why and why ~= 'timeout' and why ~= 'wantread' and why ~= 'wantwrite' then return finish(false, 1006, '') end
    if sock then e = flush() if e then return finish(false, 1006, '') end end
  end
  return L
end
local function setters(self, on)
  function self.on_open(_, f) on.open = f end function self.on_message(_, f) on.message = f end
  function self.on_close(_, f) on.close = f end function self.on_error(_, f) on.error = f end
end

-- ---------- websocket.client_gcd ----------
local function client()
  local self, on = { state = 'CLOSED' }, {} local L = link(self, true, on) setters(self, on)
  local sock, phase, key, head, secure, host
  local function fail(text) if sock then sock:close() sock = nil end active[self] = nil self.state = 'CLOSED' call(on.error, self, text) end
  local function upgraded()
    local a, b = head:find('\r\n\r\n', 1, true) if not a then return end
    local headers = handshake.http_headers(head:sub(1, b))
    if not head:find('^HTTP/1%.1 101') or headers['sec-websocket-accept'] ~= handshake.sec_websocket_accept(key) then return fail('websocket handshake failed') end
    local ahead = head:sub(b + 1) phase = 'open' L.attach(sock, ahead) sock = nil self.state = 'OPEN' call(on.open, self)
  end
  function self.__step()
    if phase == 'open' then return L.step() end
    if phase == 'connect' then
      local _, w = socket.select(nil, { sock }, 0) if not w[1] then return end
      local ok, e = sock:connect(host.name, host.port)
      if not ok and e ~= 'already connected' then if e == 'timeout' or e == 'Operation already in progress' then return end return fail('connect failed: ' .. tostring(e)) end
      if secure then
        local ssl = require('ssl') local s, e2 = ssl.wrap(sock, { mode = 'client', protocol = 'any', verify = 'none', options = 'all' }) if not s then return fail('connect failed: ' .. tostring(e2)) end
        sock = s sock:sni(host.name) sock:settimeout(0) phase = 'tls'
      else phase = 'request' end
    end
    if phase == 'tls' then
      local ok, e = sock:dohandshake() if not ok then if e == 'wantread' or e == 'wantwrite' or e == 'timeout' then return end return fail('connect failed: ' .. tostring(e)) end
      phase = 'request'
    end
    if phase == 'request' then
      local n, e, partial = sock:send(head.request, head.sent + 1) n = n or partial or head.sent
      if n < #head.request then head.sent = n if e ~= 'timeout' and e ~= 'wantwrite' then return fail('connect failed: ' .. tostring(e)) end return end
      head, phase = '', 'answer'
    end
    if phase == 'answer' then
      local data, why, partial = sock:receive(4096) data = data or partial if data and #data > 0 then head = head .. data upgraded() if phase ~= 'answer' then return end end
      if why and why ~= 'timeout' and why ~= 'wantread' and why ~= 'wantwrite' then return fail('websocket handshake failed') end
    end
  end
  function self.connect(_, url, protocols)
    local protocol, name, port, uri, host_header = tools.parse_url(url)
    if self.state ~= 'CLOSED' then return nil, 'invalid state: ' .. tostring(self.state) end
    if protocol ~= 'ws' and protocol ~= 'wss' then return nil, 'bad protocol' end
    secure, host, key = protocol == 'wss', { name = name, port = port }, tools.generate_key()
    if type(protocols) == 'string' then protocols = { protocols } end
    head = { request = handshake.upgrade_request { key = key, host = name, port = port, host_header = host_header, protocols = protocols or {}, uri = uri }, sent = 0 }
    self.state, phase = 'CONNECTING', 'connect'
    local e sock, e = socket.tcp() if not sock then self.state = 'CLOSED' return nil, e end
    sock:settimeout(0) sock:connect(name, port) watch(self)
  end
  function self.send(_, message, opcode) return L.send(message, opcode) end
  function self.close(_, code, reason)
    if self.state == 'CONNECTING' then if sock then sock:close() sock = nil end active[self] = nil self.state = 'CLOSED' return end
    L.close(code, reason)
  end
  return self
end

-- ---------- websocket.server_gcd ----------
local function listen(opts)
  assert(opts and (opts.protocols or opts.default))
  local listener, e = socket.bind(opts.interface or '*', opts.port or 80) if not listener then error(e, 2) end
  listener:settimeout(0)
  local self, on_error, clients, waiting, names = {}, opts.on_error, {}, {}, {}
  for name in pairs(opts.protocols or {}) do names[#names + 1] = name clients[name] = {} end clients[true] = {}
  local function accept(sock, request, ahead)
    local response, protocol = handshake.accept_upgrade(request, names)
    if not response then sock:send(protocol) sock:close() call(on_error, 'invalid request') return end
    local handler = protocol and opts.protocols[protocol] or opts.default
    if not handler then sock:send('HTTP/1.1 400 Bad Request\r\n\r\n') sock:close() call(on_error, 'bad protocol') return end
    local ws, on = { state = 'OPEN', sock = sock }, {} local L = link(ws, false, on) local group = clients[protocol or true]
    function ws.on_message(_, f) on.message = f end function ws.on_close(_, f) on.close = f end function ws.on_error(_, f) on.error = f end
    function ws.send(_, message, opcode) return L.send(message, opcode) end
    function ws.close(_, code, reason) L.close(code, reason) end
    function ws.broadcast(_, message, opcode) for other in pairs(group) do if other.state == 'OPEN' then other:send(message, opcode) end end end
    function ws.start() end                                                                         -- already running when the handler gets it
    ws.__step = L.step L.gone = function() group[ws] = nil end
    L.attach(sock, ahead) L.push(response) group[ws] = true watch(ws) handler(ws)
  end
  function self.__step()
    while listener do local sock = listener:accept() if not sock then break end sock:settimeout(0) waiting[sock] = '' end
    for sock, head in pairs(waiting) do
      local data, why, partial = sock:receive(4096) data = data or partial
      if data and #data > 0 then head = head .. data waiting[sock] = head end
      local _, b = head:find('\r\n\r\n', 1, true)
      if b then waiting[sock] = nil accept(sock, head:sub(1, b), head:sub(b + 1))
      elseif (why and why ~= 'timeout') or #head > 65536 then waiting[sock] = nil sock:close() end
    end
  end
  function self.close(_, keep_clients)
    if listener then listener:close() listener = nil end active[self] = nil
    for sock in pairs(waiting) do sock:close() end waiting = {}
    if not keep_clients then for _, group in pairs(clients) do for ws in pairs(group) do ws:close() end end end
  end
  function self.on_error(_, f) on_error = f end
  function self.sock() return listener end
  watch(self) return self
end
if what == 'websocket.client_gcd' then return client end
return { listen = listen }
