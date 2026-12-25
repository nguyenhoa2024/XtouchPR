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
  local function try(response)
    local at, sent = 1, {}
    local function create() return { settimeout = function() return 1 end, connect = function() return 1 end, close = function() return 1 end, send = function(_, d) sent[#sent + 1] = d return #d end,
      receive = function(_, pattern, prefix)
        if type(pattern) == 'number' then local d = response:sub(at, at + pattern - 1) at = at + #d if #d < pattern then return nil, 'closed', d end return d end
        local a, b = response:find('\r?\n', at) if not a then local rest = response:sub(at) at = #response + 1 return nil, 'closed', (prefix or '') .. rest end
        local line = response:sub(at, a - 1) at = b + 1 return (prefix or '') .. line
      end } end
    return H.request { url = 'http://127.0.0.1:20999/', create = create, sink = function() return 1 end }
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
end
print('observed_sockext ok')
