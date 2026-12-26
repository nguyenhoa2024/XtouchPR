-- What the original adds to LuaSocket's Lua modules (observed 2026-12-25 on 1.3.8-20261225): size limits of response headers in socket.http, socket.url.classify_host.
-- This is laid over the loaded module. The limits of socket.tp (MAXLINE, MAXREPLY) are in third_party/luasocket/lua/tp.lua.
local name, M = ...
local find, type, setmetatable = string.find, type, setmetatable
if name == 'socket.url' then
  -- 'ipv6' for brackets or a colon, 'ipv4' for four groups of digits (their values are not looked at), 'name' for everything else; the host comes back without brackets.
  function M.classify_host(host)
    local _, _, inner = find(host, '^%[(.*)%]$') if inner then return 'ipv6', inner end
    if find(host, ':', 1, true) then return 'ipv6', host end
    if find(host, '^%d+%.%d+%.%d+%.%d+$') then return 'ipv4', host end
    return 'name', host
  end
elseif name == 'socket.http' or name == 'copas.http' then
  -- Both hand a third argument, the size limit, to receive() of the connection (third_party/luasocket/src/buffer.c answers "oversized" beyond it): MAXHEADERLINE for a status, chunk size or header line, less
  -- when MAXHEADERSIZE leaves less for the header lines of one response (the status line is not counted, one byte is always asked for). Seen on the original 2026-12-26 with a connection written in Lua.
  M.MAXHEADERLINE, M.MAXHEADERSIZE = 8192, 65536
  -- The lines are counted where the connection hands them out: a status line is the read that continues a prefix, an empty line ends the headers, a chunk of size 0 starts the trailers.
  local open, min, max, tonumber = M.open, math.min, math.max, tonumber
  local function guard(c)
    local head, total = false, 0
    local function receive(_, pattern, prefix, ...)
      if not (pattern == nil or pattern == '*l' or pattern == 'l') then return c:receive(pattern, prefix, ...) end
      if prefix ~= nil then head, total = true, 0 return c:receive('*l', prefix, M.MAXHEADERLINE) end
      local a, b, d = c:receive('*l', nil, head and min(M.MAXHEADERLINE, max(M.MAXHEADERSIZE - total, 1)) or M.MAXHEADERLINE)
      if type(a) == 'string' then
        if not head then if tonumber((a:gsub(';.*', '')), 16) == 0 then head, total = true, 0 end
        elseif a == '' then head = false
        else total = total + #a if total > M.MAXHEADERSIZE then return nil, 'oversized' end end
      end
      return a, b, d
    end
    return setmetatable({ receive = receive }, { __index = function(t, k)
      local f = c[k] if type(f) ~= 'function' then return f end
      local g = function(self, ...) if self == t then return f(c, ...) end return f(self, ...) end rawset(t, k, g) return g
    end })
  end
  function M.open(...) local h = open(...) if type(h) == 'table' and h.c ~= nil then h.c = guard(h.c) end return h end
end
return M
