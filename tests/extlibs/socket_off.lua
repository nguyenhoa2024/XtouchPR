-- Công tắc "socket mạng" tắt (mặc định): không module nào mở được socket; phần thuần tính toán vẫn dùng được.
for _, m in ipairs {'socket', 'socket.core', 'socket.http', 'socket.smtp', 'socket.ftp', 'socket.tp', 'socket.headers'} do
  local ok, e = pcall(require, m)
  assert(not ok and tostring(e):find('đang tắt', 1, true) and e:find(m, 1, true) and e:find('Cài đặt', 1, true), m .. ': ' .. tostring(e))
  assert(package.loaded[m] == nil and not pcall(package.preload[m], m))
end
local ltn12, mime, url = require('ltn12'), require('mime'), require('socket.url')
assert(mime.b64('xin chào') == 'eGluIGNow6Bv' and mime.unb64('eGluIGNow6Bv') == 'xin chào' and mime.qp('é='):find('=C3=A9=3D', 1, true))
local t = {} assert(ltn12.pump.all(ltn12.source.string('abc'), ltn12.sink.chain(mime.encode('base64'), (ltn12.sink.table(t))))) assert(table.concat(t) == 'YWJj')
local u = url.parse('http://u:p@may.test:8080/a/b;x?q=1#f') assert(u.host == 'may.test' and u.port == '8080' and u.query == 'q=1' and u.fragment == 'f' and u.user == 'u')
assert(url.escape('a b&') == 'a%20b%26' and url.absolute('http://h/a/b', '../c') == 'http://h/c')
assert(package.loaded.socket == nil)
