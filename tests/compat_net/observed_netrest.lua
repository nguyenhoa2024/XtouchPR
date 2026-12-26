-- Network and file modules of the original 1.3.8-20261225: the answers it gave on 2026-12-26 (iPhone 6s, iOS 15.8.5, not jailbroken) to the same questions.
local function eq(a, b, what) if a ~= b or math.type(a) ~= math.type(b) then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) if ok then error('no error', 2) end return tostring(e) end
local function has(s, part) if not tostring(s):find(part, 1, true) then error(('%q is not in %q'):format(part, tostring(s)), 2) end end
local B, HOME = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT'), (os.getenv('FTP_TMP') or file.currentdir()) .. '/netrest/' file.mkdir_p(HOME)
local function put(name, s) local f = assert(io.open(HOME .. name, 'wb')) f:write(s) f:close() return HOME .. name end

do -- http: fields of a multipart body
  local function send(m) local c, _, b = http.post { url = B .. '/echo', multipart = m, timeout = 5 } eq(c, 200) b = json.decode(b) local mark = b.headers['content-type']:match('^multipart/form%-data; boundary=(.+)$') assert(mark, 'boundary') return (b.body:gsub('%-%-' .. mark:gsub('%p', '%%%0'), '#')) end
  local D, O = '#\r\nContent-Disposition: form-data; name=', 'Content-Type: application/octet-stream\r\n\r\n'
  eq(send { f = 'text' }, D .. '"f"\r\n\r\ntext\r\n#--\r\n') eq(send { f = true }, D .. '"f"\r\n\r\n1\r\n#--\r\n') eq(send { 'x' }, D .. '"1"\r\n\r\nx\r\n#--\r\n')
  eq(send { f = { data = 'D' } }, D .. '"f"\r\n' .. O .. 'D\r\n#--\r\n') eq(send { f = { data = 'D', filename = 'a.png', content_type = 'a/a', mime_type = 'b/b' } }, D .. '"f"; filename="a.png"\r\n' .. O .. 'D\r\n#--\r\n')
  eq(send { f = { data = 'D', filename = '', type = 'c/c' } }, D .. '"f"; filename=""\r\nContent-Type: c/c\r\n\r\nD\r\n#--\r\n') eq(send { f = { data = 'D', type = {} } }, D .. '"f"\r\n' .. O .. 'D\r\n#--\r\n')
  for _, v in ipairs { {}, { filename = 'a' }, { path = HOME .. 'none' }, { path = HOME }, { 'a', 'b' }, { { data = 'x' } }, { data = {} } } do eq(send { f = v }, '#--\r\n') end eq(send {}, '#--\r\n')
  local plain, text = put('mp', 'FILE'), put('q.txt', 'T')
  eq(send { f = { path = plain, data = 'D' } }, D .. '"f"; filename="mp"\r\n' .. O .. 'FILE\r\n#--\r\n') eq(send { f = { path = plain, filename = 'a.png' } }, D .. '"f"; filename="a.png"\r\n' .. O .. 'FILE\r\n#--\r\n')
  eq(send { f = { path = text } }, D .. '"f"; filename="q.txt"\r\nContent-Type: text/plain\r\n\r\nT\r\n#--\r\n') eq(send { f = { path = text, filename = 'a.png' } }, D .. '"f"; filename="a.png"\r\nContent-Type: text/plain\r\n\r\nT\r\n#--\r\n')
  eq(send { f = { path = text, type = 'z/z' } }, D .. '"f"; filename="q.txt"\r\nContent-Type: z/z\r\n\r\nT\r\n#--\r\n') eq(send { f = { path = HOME .. 'none', data = 'x' } }, D .. '"f"\r\n' .. O .. 'x\r\n#--\r\n') eq(send { f = { path = '', data = 'x' } }, D .. '"f"\r\n' .. O .. 'x\r\n#--\r\n')
end

do -- copas.http: limits, trailers, a length that is no number
  local copas, socket, http2 = require('copas'), require('socket'), require('copas.http')
  local function get(answer) local srv = assert(socket.bind('127.0.0.1', 0)) local _, port = srv:getsockname() local r
    copas.addserver(srv, function(k) k = copas.wrap(k) k:settimeout(2) repeat local l = k:receive('*l') until not l or l == '' k:send(answer) k:close() copas.removeserver(srv) end)
    copas.addthread(function() r = table.pack(http2.request('http://127.0.0.1:' .. port .. '/')) end) copas.loop() return table.unpack(r, 1, r.n) end
  local OK = 'HTTP/1.1 200 OK\r\n' eq(http2.MAXHEADERLINE, 8192) eq(http2.MAXHEADERSIZE, 65536)
  eq((get(OK .. 'X-A: ' .. ('a'):rep(8187) .. '\r\nContent-Length: 2\r\n\r\nhi')), 'hi') do local b, e = get(OK .. 'X-A: ' .. ('a'):rep(8188) .. '\r\nContent-Length: 2\r\n\r\nhi') eq(b, nil) eq(e, 'oversized') end
  http2.MAXHEADERSIZE = 40 do local b, e = get(OK .. ('X-A: aaaaaaaaaa\r\n'):rep(4) .. 'Content-Length: 2\r\n\r\nhi') eq(b, nil) eq(e, 'oversized') end http2.MAXHEADERSIZE = 65536
  do local b, c, h = get(OK .. 'Transfer-Encoding: chunked\r\n\r\n2\r\nhi\r\n0\r\nX-Late: v\r\n\r\n') eq(b, 'hi') eq(c, 200) eq(h['x-late'], 'v') end
  eq((get(OK .. 'Content-Length: 5.5\r\n\r\nhello!')), 'hello!', 'the original reads for ever; here the body ends with the connection')
end

do -- socket.url: the kind of a host
  local U = require('socket.url') local p = U.parse('http://[::1]:8/x') eq(p.host, '::1') eq(p.hosttype, 'ipv6') eq(p.ipv6, '::1') p = U.parse('http://a.test/x') eq(p.hosttype, 'name') eq(p.hostname, 'a.test') eq(U.parse('http://1.2.3.4/').ipv4, '1.2.3.4')
  eq(U.build { scheme = 'http', ipv6 = '::1', path = '/x' }, 'http://[::1]/x') has(err(U.build, { scheme = 'http', ipv4 = '1.2.3.4', hostname = 'a' }), 'ambiguous host, more than one of hostname/ipv4/ipv6 is set')
end

do -- websocket: addresses, TLS with copas, a handshake that breaks off
  local tools, copas, socket = require('websocket.tools'), require('copas'), require('socket')
  local function url(u, ...) local r, want = table.pack(tools.parse_url(u)), table.pack(...) eq(r.n, 5) for i = 1, 5 do eq(r[i], want[i], u .. ' ' .. i) end end
  url('ws://a.test', 'ws', 'a.test', 80, '/', 'a.test') url('wss://a.test:444/x?y', 'wss', 'a.test', 444, '/x?y', 'a.test:444') url('ws://[::1]:9/z', 'ws', '::1', 9, '/z', '[::1]:9')
  local P = { mode = 'client', protocol = 'any', verify = 'none' }
  local function cop(f) local r copas.addthread(function() r = table.pack(pcall(f)) end) copas.loop() assert(r[1], r[2]) return table.unpack(r, 2, r.n) end
  if os.getenv('TLS_PORT') then
    local c = require('websocket.client_copas') { timeout = 5 } local ok, op, text = cop(function() local ok = c:connect('wss://localhost:' .. os.getenv('TLS_PORT') .. '/ws', nil, P) c:send('hi') local t, o = c:receive() c:close() return ok, o, t end)
    eq(ok, true) eq(op, 1) assert(type(text) == 'string') eq(P.sni, nil) eq(next(P) ~= nil, true)
  end
  -- the server name a client gives, and what it hears when the other side goes away
  for host, named in pairs { ['localhost'] = true, ['127.0.0.1'] = false } do for _, kind in ipairs { 'client_sync', 'client_copas' } do
    local srv = assert(socket.bind('127.0.0.1', 0)) local _, port = srv:getsockname() local hello, ok, e = '', nil, nil
    if kind == 'client_copas' then
      copas.addserver(srv, function(k) k = copas.wrap(k) k:settimeout(1) local a, _, part = k:receive(60000) hello = a or part or '' k:close() copas.removeserver(srv) end)
      ok, e = cop(function() local c = require('websocket.client_copas') { timeout = 5 } return c:connect('wss://' .. host .. ':' .. port .. '/', nil, P) end)
      eq(hello:byte(1), 22) eq(hello:find('\0\9localhost', 1, true) ~= nil, named, kind) eq(ok, nil) assert(type(e) == 'string')
    else srv:close() end
  end end
end

do -- LuaSocket: argument errors name the function
  local s = require('socket').tcp() has(err(function() s:connect() end), "bad argument #1 to 'connect' (string expected, got no value)") has(err(function() s.send({}, 'x') end), "bad argument #1 to 'send' (tcp{client} expected)") s:close()
end

do -- iconv: one result when it works
  local there, I = pcall(require, 'iconv') if there then local c = I.new('UTF-8', 'ISO-8859-1') eq(select('#', c:iconv('a\233')), 1) eq(c:iconv('a\233'), 'a\195\169') eq(select('#', I.new('no-such', 'UTF-8')), 1) end
end

do -- file and plist: what counts as a text or a number
  local J = json.array_mt eq(getmetatable(file.path.components('a/b')), J)
  has(err(file.copy, 5, 'x'), "to 'file.copy' (string expected, got number)") has(err(file.move, {}, 'x'), "to 'file.move' (string expected, got table)")
  has(err(plist.write, HOME .. 'p', 5), 'got integer)') has(err(plist.write, HOME .. 'p', 5.5), 'got float)')
end
for _, n in ipairs { 'mp', 'q.txt' } do os.remove(HOME .. n) end sys.log('NETREST OK')
