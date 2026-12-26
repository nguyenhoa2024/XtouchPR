-- What the original adds to LuaSocket's Lua modules (observed 2026-12-25/26 on 1.3.8-20261225): size limits of response headers in socket.http and copas.http, kinds of hosts in socket.url.
-- This is laid over the loaded module. The limits of socket.tp (MAXLINE, MAXREPLY) are in third_party/luasocket/lua/tp.lua.
local name, M = ...
local find, match, type, tonumber, ipairs, setmetatable = string.find, string.match, type, tonumber, ipairs, setmetatable
if name == 'socket.url' then
  -- 'ipv6' for brackets or a colon, 'ipv4' for four groups of digits (their values are not looked at), 'name' for everything else; the host comes back without brackets.
  function M.classify_host(host)
    local _, _, inner = find(host, '^%[(.*)%]$') if inner then return 'ipv6', inner end
    if find(host, ':', 1, true) then return 'ipv6', host end
    if find(host, '^%d+%.%d+%.%d+%.%d+$') then return 'ipv4', host end
    return 'name', host
  end
  -- parse: which kind of host it is, and the host once more under the name of its kind (hostname, ipv4, ipv6). build takes any of the three where `host` is missing.
  local FIELD, parse, build = { name = 'hostname', ipv4 = 'ipv4', ipv6 = 'ipv6' }, M.parse, M.build
  function M.parse(url, default)
    local t, e = parse(url, default) if not t then return t, e end
    -- the host of `default` stays without a kind: only one that was read from the address gets it
    if t.authority and t.host and (not default or t.authority ~= default.authority) and (parse(url) or t).host then t.hosttype = M.classify_host(t.host) t[FIELD[t.hosttype]] = t.host end
    return t
  end
  function M.build(t)
    local host = t.host
    if not host then
      local one, n = nil, 0 for _, k in ipairs { 'hostname', 'ipv4', 'ipv6' } do if t[k] then one, n = t[k], n + 1 end end
      if n > 1 then error('url.build: ambiguous host, more than one of hostname/ipv4/ipv6 is set') end host = one
    end
    if not host then return build(t) end
    return build(setmetatable({ host = match(host, '^%[(.*)%]$') or host }, { __index = t }))
  end
elseif name == 'socket.http' or name == 'copas.http' then
  -- Both hand a third argument, the size limit, to receive() of the connection (third_party/luasocket/src/buffer.c answers "oversized" beyond it): MAXHEADERLINE for a status, chunk size or header line, less
  -- when MAXHEADERSIZE leaves less for the header lines of one response (the status line is not counted, one byte is always asked for). Seen on the original 2026-12-26 with a connection written in Lua.
  M.MAXHEADERLINE, M.MAXHEADERSIZE = 8192, 65536
  -- The lines are counted where the connection hands them out: a status line is the read that continues a prefix, an empty line ends the headers, a chunk of size 0 starts the trailers.
  local open, min, max = M.open, math.min, math.max
  local function guard(c)
    local head, total, first = false, 0, false
    local function receive(_, pattern, prefix, ...)
      if not (pattern == nil or pattern == '*l' or pattern == 'l') then return c:receive(pattern, prefix, ...) end
      if prefix ~= nil then head, total, first = true, 0, true return c:receive('*l', prefix, min(M.MAXHEADERLINE, max(M.MAXHEADERSIZE, #prefix + 1))) end
      local a, b, d = c:receive('*l', nil, head and min(M.MAXHEADERLINE, max(M.MAXHEADERSIZE - total, 1)) or M.MAXHEADERLINE)
      if type(a) == 'string' then
        if not head then if tonumber((a:gsub(';.*', '')), 16) == 0 then head, total, first = true, 0, true end
        elseif a == '' then head = false
        else
          total = total + #a if total > M.MAXHEADERSIZE then return nil, 'oversized' end
          if not find(a, ':', 1, true) and (first or not find(a, '^%s')) then return nil, 'malformed response headers' end      -- the published files write "reponse"
          first = false
        end
      end
      return a, b, d
    end
    return setmetatable({ receive = receive }, { __index = function(t, k)
      local f = c[k] if type(f) ~= 'function' then return f end
      local g = function(self, ...) if self == t then return f(c, ...) end return f(self, ...) end rawset(t, k, g) return g
    end })
  end
  -- DELIBERATE difference: LuaSocket (the original too) never ends on "Content-Length: 5.5"; a length that is no whole number counts as none here, the body goes on until the connection closes.
  -- A chunked body gets the headers table, so that its trailers are added there (the published files hand over the length instead).
  local socket, ltn12 = require('socket'), require('ltn12')
  local function body(h, headers, sink, step)
    local coding = headers['transfer-encoding'] if coding and coding ~= 'identity' then return h.try(ltn12.pump.all(socket.source('http-chunked', h.c, headers), sink or ltn12.sink.null(), step or ltn12.pump.step)) end
    local n = tonumber(headers['content-length']) if n and n % 1 ~= 0 then headers = setmetatable({ ['content-length'] = false }, { __index = headers }) end
    return h.plain_body(h, headers, sink, step)
  end
  function M.open(...) local h = open(...) if type(h) == 'table' and h.c ~= nil then h.c = guard(h.c) h.plain_body, h.receivebody = h.receivebody, body end return h end
end
return M
