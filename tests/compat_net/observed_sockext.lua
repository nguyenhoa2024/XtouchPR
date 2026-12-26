-- Network objects, app(...) and small modules of the original 1.3.8-20261225: the answers it gave on 2026-12-25 (iPhone 6s, iOS 15.8.5, not jailbroken),
-- Here: what needs LuaSocket (tests/compat-net.sh).
local function eq(a, b, what) if a ~= b or math.type(a) ~= math.type(b) then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function count(...) return select('#', ...) end


-- ---------- socket.http / socket.tp / socket.url: the original's additions ----------
do
  local H, T, U = require('socket.http'), require('socket.tp'), require('socket.url')
  eq(H.MAXHEADERLINE, 8192) eq(H.MAXHEADERSIZE, 65536) eq(T.MAXLINE, 8192) eq(T.MAXREPLY, 65536)
  local function cls(h, kind, out) local k, v = U.classify_host(h) eq(k, kind, tostring(h)) eq(v, out == nil and h or out, tostring(h)) end
  cls('example.com', 'name') cls('127.0.0.1', 'ipv4') cls('::1', 'ipv6') cls('[::1]', 'ipv6', '::1') cls('localhost', 'name') cls('', 'name') cls('1.2.3', 'name') cls('999.1.1.1', 'ipv4') cls('fe80::1%en0', 'ipv6')
  cls('a b', 'name') cls('0x7f.1', 'name') cls('1.2.3.4:80', 'ipv6') cls('EXAMPLE.com.', 'name') cls('::ffff:1.2.3.4', 'ipv6') cls('-x.com', 'name') cls(5, 'name') eq(count(U.classify_host('::1', true)), 2)
  for _, v in ipairs { 'nil', 'table' } do local ok, e = pcall(U.classify_host, v == 'table' and {} or nil) eq(ok, false) eq(e:find("bad argument #1 to 'find' (string expected, got " .. v .. ")", 1, true) ~= nil, true, e) end
  -- header limits, with a connection that plays the server: the answers of the original to the same bytes
  local obey, H0 = true, H
  local function try(response)
    local at, sent = 1, {}
    local function create() return { settimeout = function() return 1 end, connect = function() return 1 end, close = function() return 1 end, send = function(_, d) sent[#sent + 1] = d return #d end,
      receive = function(_, pattern, prefix, limit)
        if type(pattern) == 'number' then local d = response:sub(at, at + pattern - 1) at = at + #d if #d < pattern then return nil, 'closed', d end return d end
        local a, b = response:find('\r?\n', at) if not a then local rest = response:sub(at) at = #response + 1 return nil, 'closed', (prefix or '') .. rest end
        local line = response:sub(at, a - 1) at = b + 1 if obey and limit and #line + #(prefix or '') > limit then return nil, 'oversized', line:sub(1, limit) end return (prefix or '') .. line
      end } end
    return H0.request { url = 'http://127.0.0.1:20999/', create = create, sink = function() return 1 end }
  end
  local function ok(response, headers) local r, code, h, status = try(response) eq(r, 1) eq(code, 200) eq(status, 'HTTP/1.1 200 OK') local n = 0 for _ in pairs(h) do n = n + 1 end eq(n, headers) end
  local function over(response) local r, e = try(response) eq(r, nil) eq(e, 'oversized') end
  local END = '\r\nContent-Length: 0\r\n\r\n'
  ok('HTTP/1.1 200 OK\r\nX-A: b' .. END, 2) ok('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(8192 - 5) .. END, 2) over('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(8193 - 5) .. END) over('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(20000) .. END)
  over('HTTP/1.1 200 ' .. ('a'):rep(9000) .. END)
  local function many(n) local t = { 'HTTP/1.1 200 OK\r\n' } for i = 1, n do t[#t + 1] = ('X-%03d: %s\r\n'):format(i, ('b'):rep(92)) end t[#t + 1] = 'Content-Length: 0\r\n\r\n' return table.concat(t) end
  over(many(700)) ok(many(600), 601)
  H.MAXHEADERLINE = 20 over('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(30) .. END) H.MAXHEADERLINE = 8192
  H.MAXHEADERSIZE = 30 over('HTTP/1.1 200 OK\r\nX-A: aaaaaaaaaa\r\nX-B: aaaaaaaaaa\r\nX-C: aaaaaaaaaa' .. END) H.MAXHEADERSIZE = 65536
  -- Without the limit of the connection only the sum of the header lines counts, the status line and line ends not (30 of 30 is fine, 31 is not); trailers are counted anew and join the headers (seen with a real server). copas.http is the same.
  for _, n in ipairs { 'socket.http', 'copas.http' } do local h = require(n) H0 = h eq(h.MAXHEADERLINE, 8192) eq(h.MAXHEADERSIZE, 65536)
    obey = false ok('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(8193 - 5) .. END, 2) h.MAXHEADERSIZE = 30 ok('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(8) .. END, 2) over('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(9) .. END)
    over('HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n2;ext=' .. ('q'):rep(50) .. '\r\nab\r\n0\r\nT-A: ' .. ('z'):rep(40) .. '\r\n\r\n') ok('HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n2;ext=' .. ('q'):rep(50) .. '\r\nab\r\n0\r\nT-A: z\r\n\r\n', 2)
    h.MAXHEADERSIZE = 65536 obey = true over('HTTP/1.1 200 OK\r\nX-A: ' .. ('a'):rep(8193 - 5) .. END) end H0 = H
end

-- ---------- receive(pattern, prefix, maxsize) of a socket; socket.tp: MAXLINE, MAXREPLY (seen on the original 2026-12-26) ----------
do
  local K, T = require('socket'), require('socket.tp')
  local function pair() local srv = assert(K.bind('127.0.0.1', 0)) local _, port = srv:getsockname() local c = assert(K.connect('127.0.0.1', port)) local s = assert(srv:accept()) srv:close() c:settimeout(0.3) return c, s end
  local c, s = pair()
  local function r(data, rest, a, b, d, ...) s:send(data) local x, y, z = c:receive(...) eq(x, a, data) eq(y, b, data) eq(z, d, data) c:settimeout(0.05) local _, _, left = c:receive('*a') eq(left, rest, data) c:settimeout(0.3) end
  r('abcde\nXY', 'XY', 'abcde', nil, nil, '*l', nil, 5) r('abcdef\nXY', 'f\nXY', nil, 'oversized', 'abcde', '*l', nil, 5) r('abcde\r\nXY', 'XY', 'abcde', nil, nil, '*l', nil, 5) r('abc\nXY', 'c\nXY', nil, 'oversized', 'pppab', '*l', 'ppp', 5)
  r('ab\nXY', 'XY', 'pppab', nil, nil, '*l', 'ppp', 5) r('abcdefghi', 'fghi', nil, 'oversized', 'abcde', nil, nil, 5) r('0123456789', '56789', '01234', nil, nil, 5, nil, 5) r('0123456789', '3456789', 'pp012', nil, nil, 5, 'pp', 5) r('01', '01', '', nil, nil, 0, nil, 5)
  r('abc\r\rdef\r\nX', 'f\r\nX', nil, 'oversized', 'abcde', '*l', nil, 5) r('abc', '', nil, 'timeout', 'abc', '*l', nil, 5) r('abcde', '', nil, 'oversized', 'abcde', '*l', nil, 5) r('abcde', '', nil, 'oversized', 'abcde', '*a', nil, 5) r('abcd\nXY', 'cd\nXY', nil, 'oversized', 'ab', '*l', nil, 2.5)
  r('abc\nX', 'X', 'abc', nil, nil, '*l', nil, 5, 6) r('abcdefgh\nX', 'X', 'abcdefgh', nil, nil, '*l', nil, nil)
  local function bad(want, ...) local ok_, e = pcall(c.receive, c, ...) eq(ok_, false) eq(e:find(want, 1, true) ~= nil, true, e) end
  for _, v in ipairs { 0, -1, 0.5, 1 / 0, 0 / 0, 1e300 } do bad("bad argument #4 to '?' (maxsize must be a positive number)", '*l', nil, v) end bad("bad argument #4 to '?' (number expected, got string)", '*l', nil, 'x')
  bad("bad argument #4 to '?' (maxsize smaller than requested byte count)", 10, nil, 5) bad('(prefix length >= maxsize (drain with prefix="" or raise maxsize))', '*l', 'ppppp', 5) bad("bad argument #2 to '?' (invalid receive pattern)", '*x', nil, 0) bad("bad argument #2 to '?' (invalid receive pattern)", -1, nil, 0)
  c:close() s:close()
  local function ends(data, a, b, d, ...) local p, q = pair() if data ~= '' then q:send(data) end q:close() local x, y, z = p:receive(...) eq(x, a, data) eq(y, b, data) eq(z, d, data) p:close() end
  ends('01234', '01234', nil, nil, '*a', nil, 5) ends('0123456', nil, 'oversized', '01234', '*a', nil, 5) ends('', nil, 'closed', '', '*a', nil, 5) ends('abcde', nil, 'oversized', 'abcde', '*l', nil, 5) ends('abc', nil, 'closed', 'abc', '*l', nil, 5) ends('cde', 'abcde', nil, nil, '*a', 'ab', 5) ends('cdef', nil, 'oversized', 'abcde', '*a', 'ab', 5)
  -- replies of SMTP and FTP servers; `asked` = the limits handed to the connection
  local asked
  local function check(resp, obey) local at = 1 asked = {}
    local t = T.connect('127.0.0.1', 21, 5, function() return { settimeout = function() return 1 end, connect = function() return 1 end, close = function() return 1 end, receive = function(_, _, _, limit) asked[#asked + 1] = limit
      local a, b = resp:find('\r?\n', at) if not a then return nil, 'closed' end local line = resp:sub(at, a - 1) at = b + 1 if obey and #line > limit then return nil, 'oversized', line:sub(1, limit) end return line end } end)
    return t:check('2..') end
  local function two(a, b) return '220-' .. ('a'):rep(a - 4) .. '\r\n220 ' .. ('b'):rep(b - 4) .. '\r\n' end
  eq(check('220 hi\r\n'), 220) eq(asked[1], 8192) eq(select(2, check('220 ' .. ('a'):rep(8189) .. '\r\n', true)), 'oversized')
  local function lines(n) return ('220-' .. ('b'):rep(96) .. '\r\n'):rep(n) .. '220 end\r\n' end eq(check(lines(655)), 220) eq(select(2, check(lines(656))), 'oversized')
  T.MAXREPLY = 20 eq(check(two(10, 10)), 220) eq(table.concat(asked, ' '), '20 10') eq(select(2, check(two(10, 11), true)), 'oversized') eq(check(two(19, 5)), 220) eq(select(2, check(two(20, 4))), 'oversized') eq(#asked, 1) T.MAXREPLY = 65536
end

-- ---------- LuaSec: checkhost, notbefore_t, notafter_t on certificates; sethost, sethostflags on connections ----------
-- A throw-away certificate made for this test: CN=cb.example.test, names cb.example.test, *.wild.test, address 127.0.0.1.
do
  local PEM = [[
-----BEGIN CERTIFICATE-----
MIIBuzCCAWCgAwIBAgIURHvKQA40duswGqMHhyD3uL19mfwwCgYIKoZIzj0EAwIw
GjEYMBYGA1UEAwwPY2IuZXhhbXBsZS50ZXN0MB4XDTI2MTIyNTIwMTcyNVoXDTM2
MTIyMjIwMTcyNVowGjEYMBYGA1UEAwwPY2IuZXhhbXBsZS50ZXN0MFkwEwYHKoZI
zj0CAQYIKoZIzj0DAQcDQgAETSv1EUi8nGbSpoAGVGEmgocaFv3lw1AE2U7jehTf
rNJPN2dzVTuoboW3PUst7H73STeB647FEHh2KIt1QxWNWaOBgzCBgDAdBgNVHQ4E
FgQUSeg1q5JYYfHysrBEgu7JESZuG5AwHwYDVR0jBBgwFoAUSeg1q5JYYfHysrBE
gu7JESZuG5AwDwYDVR0TAQH/BAUwAwEB/zAtBgNVHREEJjAkgg9jYi5leGFtcGxl
LnRlc3SCCyoud2lsZC50ZXN0hwR/AAABMAoGCCqGSM49BAMCA0kAMEYCIQC8RFRT
bP2Zw/iG8Lo+2s85ykM7wBdnvDPFqpebK+34yAIhALwubmIduSChttXBYBOuY+ym
HvqbLIOeIrQhfrxOeOej
-----END CERTIFICATE-----
]]
  local x = require('ssl.x509').load(PEM) eq(x:notbefore(), 'Dec 25 20:17:25 2026 GMT') eq(x:notafter(), 'Dec 22 20:17:25 2036 GMT')
  -- the phone (UTC+7) answered 1798204645 and 2113564645: the certificate's UTC fields taken as local time
  eq(x:notbefore_t(), os.time { year = 2026, month = 12, day = 25, hour = 20, min = 17, sec = 25 }) eq(x:notafter_t(), os.time { year = 2036, month = 12, day = 22, hour = 20, min = 17, sec = 25 }) eq(x:notafter_t('x'), x:notafter_t()) eq(math.type(x:notafter_t()), 'integer') err("bad argument #1 to '?' (SSL:Certificate expected, got no value)", x.notafter_t)
  for h, want in pairs { ['cb.example.test'] = true, ['CB.EXAMPLE.TEST'] = true, ['other.test'] = false, ['a.wild.test'] = true, ['a.b.wild.test'] = false, ['wild.test'] = false, ['127.0.0.1'] = false, ['127.0.0.2'] = false, [''] = false, ['cb.example.test.'] = false } do eq(x:checkhost(h), want, 'checkhost ' .. h) end
  eq(x:checkhost(5), false) err("bad argument #2 to '?' (string expected, got no value)", x.checkhost, x) err("bad argument #2 to '?' (string expected, got table)", x.checkhost, x, {}) err("bad argument #3 to '?' (string expected, got table)", x.checkhost, x, 'a.wild.test', {})
  do local r, e = x:checkhost('a.wild.test', 0) eq(r, nil) eq(e, 'invalid checkhost option (0)') r, e = x:checkhost('a.wild.test', 'x') eq(r, nil) eq(e, 'invalid checkhost option (x)') end
  eq(x:checkhost('a.wild.test', 'no_wildcards'), false, 'not observed: the meaning of the word, as OpenSSL describes it') eq(x:checkhost('cb.example.test', 'no_wildcards'), true)
  local ssl, socket = require('ssl'), require('socket') local srv = assert(socket.bind('127.0.0.1', 0)) local _, port = srv:getsockname() local t = socket.tcp() assert(t:connect('127.0.0.1', port))
  local c = assert(ssl.wrap(t, { mode = 'client', protocol = 'any', verify = 'none' }))
  err("bad argument #2 to '?' (string expected, got no value)", c.sethost, c) err("bad argument #2 to '?' (string expected, got table)", c.sethost, c, {}) eq(c:sethost(5), true) eq(c:sethost('cb.example.test'), true) eq(c:sethost('other.test'), true) eq(c:sethost(''), true) eq(c:sethost('a.test', 'b.test'), true)
  eq(c:sethostflags(), true) eq(c:sethostflags('no_wildcards'), true) err("bad argument #2 to '?' (string expected, got table)", c.sethostflags, c, {}) err("bad argument #2 to '?' (string expected, got boolean)", c.sethostflags, c, true)
  for _, v in ipairs { 0, 4, 'x', 1.5 } do local r, e = c:sethostflags(v) eq(r, nil) eq(e, 'invalid checkhost option (' .. tostring(v) .. ')') end
  c:close() do local r, e = c:sethost('a.test') eq(r, nil) eq(e, 'closed') r, e = c:sethostflags('no_wildcards') eq(r, nil) eq(e, 'closed') end t:close() srv:close()
end
sys.log('SOCKEXT OK')
