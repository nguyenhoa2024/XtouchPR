-- What the original adds to LuaSocket's Lua modules (observed 2026-12-25 on 1.3.8-20261225): size limits of response headers in socket.http, the limit
-- names of socket.tp, socket.url.classify_host. third_party/luasocket stays as upstream: this is laid over the loaded module.
local name, M = ...
local find, sub, type, setmetatable = string.find, string.sub, type, setmetatable
if name == 'socket.url' then
  -- 'ipv6' for brackets or a colon, 'ipv4' for four groups of digits (their values are not looked at), 'name' for everything else; the host comes back without brackets.
  function M.classify_host(host)
    local _, _, inner = find(host, '^%[(.*)%]$') if inner then return 'ipv6', inner end
    if find(host, ':', 1, true) then return 'ipv6', host end
    if find(host, '^%d+%.%d+%.%d+%.%d+$') then return 'ipv4', host end
    return 'name', host
  end
elseif name == 'socket.tp' then
  M.MAXLINE, M.MAXREPLY = 8192, 65536                                                                 -- the names and values; what happens beyond them was not observed and nothing is enforced here
elseif name == 'socket.http' then
  M.MAXHEADERLINE, M.MAXHEADERSIZE = 8192, 65536
  -- A status or header line longer than MAXHEADERLINE, or headers of one response longer than MAXHEADERSIZE: request() answers nil, "oversized".
  -- The lines are counted where the connection hands them out: a status line is the read that continues a prefix, an empty line ends the headers.
  local open = M.open
  local function guard(c)
    local head, total = false, 0
    local function receive(_, pattern, prefix)
      local line_read = pattern == nil or pattern == '*l' or pattern == 'l'
      if line_read and prefix ~= nil then head, total = true, 0 end
      local a, b, d = c:receive(pattern, prefix)
      if head and line_read and type(a) == 'string' then
        if a == '' then head = false return a, b, d end
        total = total + #a
        if #a > (tonumber(M.MAXHEADERLINE) or 8192) or total > (tonumber(M.MAXHEADERSIZE) or 65536) then return nil, 'oversized' end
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
