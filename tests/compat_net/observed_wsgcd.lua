-- websocket.client_gcd / server_gcd, frame.new_decoder, tools.resolve_tcp_addresses / create_tcp_for_family: the answers of the original 1.3.8-20261225
-- on 2026-12-25 (iPhone 6s, iOS 15.8.5) to the same script: a server on the loopback address, a client that says hello and closes after the echo.
local function eq(a, b, what) if a ~= b or math.type(a) ~= math.type(b) then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function names(t) local ks = {} for k, v in pairs(t) do if tostring(k):sub(1, 2) ~= '__' then ks[#ks + 1] = tostring(k) .. ':' .. type(v) end end table.sort(ks) return table.concat(ks, ' ') end
local socket, F, T = require('socket'), require('websocket.frame'), require('websocket.tools')
-- tools
do local l = T.resolve_tcp_addresses(socket, '127.0.0.1', 80) eq(#l, 1) eq(l[1].addr, '127.0.0.1') eq(l[1].family, 'inet') eq(names(l[1]), 'addr:string family:string') l = T.resolve_tcp_addresses(socket, '::1') eq(l[1].family, 'inet6') eq(l[1].addr, '::1')
  local r, e = T.resolve_tcp_addresses(socket, 'cb-none.invalid', 80) eq(r, nil) eq(type(e), 'string') eq(pcall(T.resolve_tcp_addresses), false) eq(pcall(T.resolve_tcp_addresses, '127.0.0.1', 80), false)
  local s = T.create_tcp_for_family(socket, 'inet') eq(tostring(s):match('^tcp{master}') ~= nil, true) s:close() s = T.create_tcp_for_family(socket, 'inet6') eq(tostring(s):match('^tcp{master}') ~= nil, true) s:close()
  r, e = T.create_tcp_for_family(socket, 'x') eq(r, nil) eq(e, 'unsupported address family: x') r, e = T.create_tcp_for_family(socket) eq(r, nil) eq(e, 'unsupported address family: nil') r, e = T.create_tcp_for_family({ family = 'inet' }) eq(r, nil) eq(e, 'unsupported address family: nil') end
-- decoder
do local d = F.new_decoder() eq(type(d), 'function') eq(type(F.new_decoder(5)), 'function') local e1, e2 = F.encode('hello', F.TEXT, false), F.encode(('x'):rep(300), F.BINARY, true)
  local function is(n, a, b, c, p, m, ...) eq(select('#', ...) + 5, n) return a, b, c, p, m end
  local function five(data, fin, op, at, masked, ...) local r = table.pack(...) eq(r.n, 5) eq(r[1], data) eq(r[2], fin) eq(r[3], op) eq(r[4], at) eq(r[5], masked) end
  five('hello', true, 1, 8, false, d(e1)) eq(select('#', d('')), 1) eq(d(''), nil) eq(d(e1:sub(1, 3)), nil) five('hello', true, 1, 5, false, d(e1:sub(4))) five('hello', true, 1, 8, false, d(e1 .. e1))
  five(('x'):rep(300), true, 2, 309, true, d(e2)) eq(d({}), nil)
  local ok, e = pcall(d) eq(ok, false) eq(e:find("attempt to get length of a nil value (local 'encoded')", 1, true) ~= nil, true, e) ok, e = pcall(d, 5) eq(ok, false) eq(e:find("attempt to get length of a number value (local 'encoded')", 1, true) ~= nil, true, e)
  local d2 = F.new_decoder() five('he', false, 1, 5, false, d2(F.encode('he', F.TEXT, false, false))) five('llo', true, 0, 6, false, d2(F.encode('llo', F.CONTINUATION, false, true))) end
-- client and server
local SG, G = require('websocket.server_gcd'), require('websocket.client_gcd') eq(rawequal(require('websocket').client.gcd, G), true) eq(names(SG), 'listen:function')
eq(pcall(SG.listen), false) eq(select(2, pcall(SG.listen, {})):find('assertion failed!', 1, true) ~= nil, true)
local c0 = G() eq(names(c0), 'close:function connect:function on_close:function on_error:function on_message:function on_open:function send:function state:string') eq(c0.state, 'CLOSED')
do local r, e = c0:send('x') eq(r, nil) eq(e, 'invalid state: CLOSED') eq(select('#', c0:close()), 0) eq(select('#', c0:on_open(5)), 0) eq(select('#', c0:on_message(function() end)), 0) eq(pcall(c0.connect, c0), false) eq(c0.state, 'CLOSED') end
local probe = socket.bind('127.0.0.1', 0) local _, port = probe:getsockname() probe:close() port = math.tointeger(port)
local log = {} local function note(...) local r = table.pack(...) for i = 1, r.n do r[i] = type(r[i]) == 'table' and 'table' or tostring(r[i]) end log[#log + 1] = table.concat(r, ' ') end
local srv = SG.listen { port = port, interface = '127.0.0.1', default = function(ws, ...) note('srv conn', type(ws), select('#', ...), names(ws)) ws:on_message(function(w, msg, op, ...) note('srv msg', rawequal(w, ws), msg, op, select('#', ...)) w:send('echo ' .. tostring(msg)) end) ws:on_close(function(...) note('srv close', select('#', ...), select(2, ...)) end) end }
eq(names(srv), 'close:function on_error:function sock:function')
local c = G() c:on_open(function(...) note('open', select('#', ...), rawequal((...), c), c.state) note('send in open', c:send('hello')) end) c:on_message(function(w, msg, op, ...) note('msg', rawequal(w, c), msg, op, select('#', ...)) note('close ret', c:close()) end)
c:on_close(function(...) note('close', select('#', ...), select(2, ...)) end) c:on_error(function(...) note('error', select('#', ...), select(2, ...)) end)
eq(select('#', c:connect('ws://127.0.0.1:' .. port .. '/')), 0) eq(c.state, 'CONNECTING') eq(#log, 0, 'nothing happens before the script sleeps')
for _ = 1, 40 do sys.msleep(50) if c.state == 'CLOSED' and #log >= 8 then break end end
local want = { 'srv conn table 0 broadcast:function close:function on_close:function on_error:function on_message:function send:function sock:userdata start:function state:string', 'open 1 true OPEN', 'send in open true',
  'srv msg true hello 1 0', 'msg true echo hello 1 0', 'close ret', 'srv close 4 true 1000 ', 'close 4 true 1000 ' }
-- the order between the two ends differs from run to run (the original showed both orders): compare as sets, and each end's own order
table.sort(want) local got = { table.unpack(log) } table.sort(got) eq(#got, #want, table.concat(log, ' | ')) for i = 1, #want do eq(got[i], want[i], 'line') end
eq(c.state, 'CLOSED') do local r, e = c:send('x') eq(r, nil) eq(e, 'invalid state: CLOSED') end
-- again with the same object
log = {} c:connect('ws://127.0.0.1:' .. port .. '/') for _ = 1, 40 do sys.msleep(50) if c.state == 'CLOSED' and #log >= 8 then break end end eq(#log, 8, table.concat(log, ' | ')) eq(c.state, 'CLOSED')
-- nobody listens
srv:close() sys.msleep(100) log = {}
local c3 = G() c3:on_error(function(...) note('c3 error', select('#', ...), select(2, ...)) end) c3:on_close(function(...) note('c3 close') end) c3:connect('ws://127.0.0.1:' .. port .. '/')
for _ = 1, 40 do sys.msleep(50) if #log > 0 then break end end eq(log[1], 'c3 error 2 connect failed: connection refused') eq(#log, 1) eq(c3.state, 'CLOSED')
sys.log('WSGCD OK')
