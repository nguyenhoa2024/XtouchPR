-- Checks of the net part that only an iPhone can answer. Run in XtouchPR; prints PASS/FAIL per check. Everything talks to a small server inside this script on 127.0.0.1,
-- except the two checks named "internet". Writes only log/net_check.* and removes them. Raw sockets for scripts must be on in Settings > Automation.
local passed, failed = 0, 0
local function check(name, f) local ok, r, why = pcall(f) if ok and r then passed = passed + 1 print('PASS ' .. name) else failed = failed + 1 print('FAIL ' .. name .. ': ' .. tostring(ok and (why or r) or r)) end end
local function is(a, b) if a == b then return true end return false, ('got %s, expected %s'):format(tostring(a), tostring(b)) end
local socket = require 'socket' local srv = assert(socket.bind('127.0.0.1', 0)) srv:settimeout(0) local _, port = srv:getsockname() local B, seen, stop = 'http://127.0.0.1:' .. port, {}, false
local function serve(c)
  c:settimeout(0) local req, t = '', 0 while not req:find('\r\n\r\n', 1, true) do local d, e, part = c:receive(1) d = d or part if d and d ~= '' then req = req .. d elseif e == 'timeout' then sys.msleep(2) t = t + 1 if t > 1500 then c:close() return end else c:close() return end end
  local path, cookie = req:match('^%u+ (%S+)'), req:match('[Cc]ookie: ([^\r]+)') seen[#seen + 1] = { path = path, cookie = cookie, req = req }
  local function answer(body, extra) c:send(('HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n%s\r\n%s'):format(#body, extra or 'Content-Type: text/plain\r\n', body)) end
  if path == '/slow' then sys.msleep(1500) answer('late') elseif path == '/set' then answer('c', 'Set-Cookie: sid=abc; Path=/\r\nSet-Cookie: two=2; Path=/\r\n')
  elseif path == '/drip' or path == '/events' then
    c:send('HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Type: ' .. (path == '/drip' and 'application/octet-stream' or 'text/event-stream') .. '\r\n\r\n')
    for i = 0, 7 do if not c:send(path == '/drip' and tostring(i):rep(10) or ('id: %d\ndata: e%d\n\n'):format(i, i)) then break end sys.msleep(100) end
  else answer('hello ' .. tostring(path)) end c:close()
end
thread.dispatch(function() while not stop do local c = srv:accept() if c then thread.dispatch(function() serve(c) end) else sys.msleep(5) end end srv:close() end)

check('http.get', function() local c, h, b = http.get(B .. '/a') return c == 200 and b == 'hello /a' and h:find('"Content-Type" : "text\\/plain"', 1, true) ~= nil, tostring(c) .. ' ' .. tostring(h) .. ' ' .. tostring(b) end)
check('limit below one second, no answer: -1, "", NSError', function() local c, h, e = http.get(B .. '/slow', 0.5) return c == -1 and h == '' and tostring(e):find('Code=-1001', 1, true) ~= nil, tostring(h) .. ' ' .. tostring(e) end)
check('limit while data comes: -1, nil, nil', function() local c, h, b = http.get(B .. '/drip', 0.4) return c == -1 and h == nil and b == nil, tostring(c) .. ' ' .. tostring(h) end)
check('refused: -1, "", NSError', function() local c, h, e = http.get('http://127.0.0.1:1/', 5) return c == -1 and h == '' and tostring(e):find('^Error Domain=NSURLErrorDomain Code=%-1004') ~= nil, tostring(e) end)
check('cookies in the order of the original', function() http.get(B .. '/set') return is(http.cookies_for_url(B .. '/'), 'sid=abc; two=2') end)
check('stored cookies are sent', function() http.get(B .. '/c1') return is(seen[#seen].cookie, 'sid=abc; two=2') end)
check('a Cookie header wins over stored ones', function() http.get(B .. '/c2', 5, { Cookie = 'q=1' }) return is(seen[#seen].cookie, 'q=1') end)
check('delete_cookies_for_url', function() http.new_proxy_session {}.delete_cookies_for_url(B .. '/') return is(http.cookies_for_url(B .. '/'), '') end)
check('a proxy session really uses its proxy', function() local p = http.new_proxy_session { HTTPEnable = 1, HTTPProxy = '127.0.0.1', HTTPPort = math.tointeger(tonumber(port)) } local c = p:get('http://example.invalid/via', 5) return c == 200 and seen[#seen].path == 'http://example.invalid/via', tostring(c) .. ' ' .. tostring(seen[#seen].path) end)
check('stream gives data as it comes', function() local s = http.get_stream { url = B .. '/drip' } local n, from = 0, sys.mtime() local d = s:read() local first = sys.mtime() - from while d do n = n + #d d = s:read() end return n == 80 and first < 400, n .. ' bytes, first after ' .. first .. ' ms' end)
check('stream read timeout', function() local s = http.get_stream { url = B .. '/slow' } local d, why = s:read(50) s:close() return d == nil and why == 'timeout', tostring(why) end)
check('server-sent events', function() local s, n = http.sse { url = B .. '/events' }, 0 local ok, why = s:listen(function(e) if e.data == 'e' .. n then n = n + 1 end end) return ok and why == 'eof' and n == 8 and s:last_event_id() == '7', tostring(why) .. ' ' .. n end)
check('http.download', function() local p = XXT_HOME_PATH .. '/log/net_check.bin' local ok, i = http.download(B .. '/file', p) local d = file.reads(p) os.remove(XXT_HOME_PATH .. '/log/net_check.bin') return ok and d == 'hello /file' and i.size_download == 11, tostring(ok) .. ' ' .. tostring(d) end)
check('zip', function() local zip, p = require 'zip', XXT_HOME_PATH .. '/log/net_check.zip' local a = assert(zip.open(p, zip.CREATE)) a:add('x.txt', 'string', 'data') a:close() a = assert(zip.open(p)) local f = a:open('x.txt') local d = f:read(10) f:close() a:close() os.remove(XXT_HOME_PATH .. '/log/net_check.zip') return is(d, 'data') end)
check('archive (libarchive of iOS)', function() local archive, out = require 'archive', {} local w = archive.write { format = 'ustar', compression = 'gzip', writer = function(_, d) if d then out[#out + 1] = d return #d end end } w:header(archive.entry { pathname = 'a', mode = 32768 | 420, size = 3 }) w:data('abc') w:close()
  local sent local r = archive.read { reader = function() if sent then return nil end sent = true return table.concat(out) end } local h = r:next_header() local d = r:data() r:close() return h:pathname() == 'a' and d == 'abc', tostring(archive.version()) end)
check('yaml, zlib, date', function() local y = require 'lyaml'.load('a: [1, 2]') local z = require 'zlib' return y.a[2] == 2 and z.inflate()(z.deflate()('text', 'finish')) == 'text' and require 'date'.version == 20020001 end)
check('ev timer', function() local ev, n = require 'ev', 0 ev.Timer.new(function(l, t) n = n + 1 if n == 3 then t:stop(l) end end, 0.01, 0.01):start(ev.Loop.default) ev.Loop.default:loop() return is(n, 3) end)
check('copas and unix sockets', function() local copas, got = require 'copas', nil local s = assert(socket.bind('127.0.0.1', 0)) local _, p = s:getsockname() copas.addserver(s, function(k) k = copas.wrap(k) k:send(k:receive() .. '\n') k:close() copas.removeserver(s) end) copas.addthread(function() local k = copas.wrap(socket.tcp()) k:connect('127.0.0.1', p) k:send('hi\n') got = k:receive() k:close() end) copas.loop() return got == 'hi' and require 'socket.unix'.stream ~= nil, tostring(got) end)
check('internet: https through URLSession', function() local c, _, e = http.get('https://www.apple.com/robots.txt', 15) return c == 200, tostring(c) .. ' ' .. tostring(e):sub(1, 120) end)
check('internet: https through LuaSec/mbedTLS', function() local body, code = require 'ssl.https'.request('https://www.apple.com/robots.txt') return body ~= nil and code == 200, tostring(code) end)
stop = true sys.msleep(30) print(('%d passed, %d failed'):format(passed, failed))
