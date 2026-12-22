local dir, port = os.getenv('EXT_DIR'), tonumber(os.getenv('HTTP_PORT'))
local socket = require('socket')
assert(socket._VERSION:find('^LuaSocket 3%.') and socket == require('socket') and socket.core == nil and require('socket.core') == socket)
-- TCP hai đầu trong cùng script
local srv = assert(socket.bind('127.0.0.1', 0)) local ip, p = srv:getsockname()
local c = assert(socket.connect(ip, p)) local a = srv:accept()
assert(c:send('dong 1\r\ndong 2\r\nxyz') == 19) assert(a:receive() == 'dong 1' and a:receive('*l') == 'dong 2') a:settimeout(0.1)
local s, e, part = a:receive(10) assert(s == nil and e == 'timeout' and part == 'xyz')
c:close() s, e = a:receive() assert(s == nil and e == 'closed') a:close() srv:close()
assert(not pcall(c.send, nil, 'x')) s, e = c:send('x') assert(s == nil and e == 'closed')
-- UDP, select
local u1, u2 = socket.udp(), socket.udp() assert(u1:setsockname('127.0.0.1', 0)) local _, up = u1:getsockname()
assert(u2:sendto('goi', '127.0.0.1', up)) local r = socket.select({u1}, nil, 1) assert(r[1] == u1 and u1:receive() == 'goi')
-- phân giải tên: qua luồng riêng khi có tên miền; lỗi rõ khi không có
local addr, info = socket.dns.toip('may.test') assert(addr == '10.1.2.3' and info.name == 'may.test' and info.alias[1] == 'bi-danh.test' and info.ip[2] == '10.1.2.4')
addr, e = socket.dns.toip('khong.test') assert(addr == nil and e == 'host not found', e)
assert(socket.connect('may.test', port)):close() assert(#socket.dns.getaddrinfo('localhost') > 0)
c, e = socket.connect('127.0.0.1', 1) assert(c == nil and e == 'connection refused')
local n = 0 for i = 1, 20 do n = n + (socket.dns.toip('may.test') and 1 or 0) end assert(n == 20)
-- http / smtp / ftp của LuaSocket
local http, ltn12 = require('socket.http'), require('ltn12')
local base = 'http://127.0.0.1:' .. port
local body, code, headers, status = http.request(base .. '/a?b=1') assert(code == 200 and headers['x-moc'] == 'co' and status == 'HTTP/1.1 200 OK' and body:find('^GET /a%?b=1 HTTP/1.1\r\n'))
body, code = http.request(base .. '/p', 'k=v') assert(code == 200 and body:find('^POST /p ') and body:find('\r\n\r\nk=v$'))
assert(http.request(base .. '/chunk') == 'abcdxyz') body, code = http.request(base .. '/status/404') assert(body == 'loi' and code == 404)
body, code = http.request(base .. '/doi') assert(code == 200 and body:find('^GET /dich'))
local t = {} local ok, hc = http.request{url = base .. '/x', method = 'PUT', headers = {['Content-Length'] = 3}, source = ltn12.source.string('abc'), sink = ltn12.sink.table(t)} assert(ok == 1 and hc == 200 and table.concat(t):find('abc$'))
ok, e = pcall(http.request, 'https://127.0.0.1/') assert(not ok and tostring(e):find('ssl.https', 1, true))          -- LuaSocket thuần không có TLS
assert(require('socket.ftp').get and require('socket.smtp').message and require('socket.tp').connect and require('socket.headers').canonic['content-type'] == 'Content-Type')
assert(require('socket.ftp').get('ftp://u:p@127.0.0.1:' .. os.getenv('FTP_PORT') .. '/thu%20muc/tep.txt') == 'noi dung ftp\n')
assert(socket.url == nil or socket.url == require('socket.url'))
local try = socket.newtry(function() n = 'dọn' end) local f = socket.protect(function() try(nil, 'hong') end) ok, e = f() assert(ok == nil and e == 'hong' and n == 'dọn')
