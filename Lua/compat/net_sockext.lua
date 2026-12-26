-- What the original adds to LuaSocket's Lua modules (observed 2026-12-25/26 on 1.3.8-20261225): size limits of response headers in socket.http and
-- copas.http, of server replies in socket.tp, socket.url.classify_host. third_party/luasocket stays as upstream: this is laid over the loaded module.
local name, M = ...
local find, match, concat, type, tonumber, ipairs, setmetatable = string.find, string.match, table.concat, type, tonumber, ipairs, setmetatable
-- One line, byte by byte (LuaSocket and copas keep a buffer): the answer comes as soon as the byte too many is there, not at the end of the line.
local function read_line(sock, limit, prefix)
  local t, n = { prefix }, prefix and #prefix or 0
  while true do
    local c, err = sock:receive(1) if not c then return nil, err end
    if c == '\n' then return concat(t) end
    if c ~= '\r' then n = n + 1 if n > limit then return nil, 'oversized' end t[#t + 1] = c end
  end
end
local function least(a, b) if a < b then return a end return b end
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
      if n > 1 then error('url.build: ambiguous host, more than one of hostname/ipv4/ipv6 is set', 2) end host = one
    end
    if not host then return build(t) end
    return build(setmetatable({ host = match(host, '^%[(.*)%]$') or host }, { __index = t }))
  end
elseif name == 'socket.tp' then
  -- A reply line longer than MAXLINE, or a reply longer than MAXREPLY (line ends not counted): nil, "oversized".
  M.MAXLINE, M.MAXREPLY = 8192, 65536
  local connect = M.connect
  local function get_reply(c)
    local left = M.MAXREPLY
    local function next_line() local line, err = read_line(c, least(M.MAXLINE, left)) if line then left = left - #line end return line, err end
    local line, err = next_line() if not line then return nil, err end
    local _, _, code, sep = find(line, '^(%d%d%d)(.?)') if not code then return nil, 'invalid server reply' end
    if sep ~= '-' then return code, line end
    local reply, current = { line } repeat
      line, err = next_line() if not line then return nil, err end
      _, _, current, sep = find(line, '^(%d%d%d)(.?)') reply[#reply + 1] = line
    until code == current and sep == ' '
    return code, table.concat(reply, '\n')
  end
  local function check(self, ok)
    local code, reply = get_reply(self.c) if not code then return nil, reply end
    if type(ok) == 'function' then return ok(tonumber(code), reply) end
    if type(ok) == 'table' then for _, v in ipairs(ok) do if find(code, v) then return tonumber(code), reply end end return nil, reply end
    if find(code, ok) then return tonumber(code), reply end return nil, reply
  end
  function M.connect(...) local t, e = connect(...) if type(t) == 'table' then t.check = check end return t, e end
elseif name == 'socket.http' or name == 'copas.http' then
  -- A status, header, trailer or chunk-size line longer than MAXHEADERLINE, or header lines of one response longer than MAXHEADERSIZE together (line ends not
  -- counted): request() answers nil, "oversized", as soon as the byte too many has arrived. Trailers of a chunked body are added to the headers.
  M.MAXHEADERLINE, M.MAXHEADERSIZE = 8192, 65536
  local socket, ltn12 = require('socket'), require('ltn12') local gsub, lower = string.gsub, string.lower
  local function read_headers(sock, headers)
    headers = headers or {} local left = M.MAXHEADERSIZE
    local function next_line()
      local line, err = read_line(sock, least(M.MAXHEADERLINE, left)) if line then left = left - #line end return line, err
    end
    local line, err = next_line() if not line then return nil, err end
    while line ~= '' do
      local _, _, key, value = find(line, '^(.-):%s*(.*)') if not key then return nil, 'malformed response headers' end
      key = lower(key) line, err = next_line() if not line then return nil, err end
      while find(line, '^%s') do value = value .. line line, err = next_line() if not line then return nil, err end end
      headers[key] = headers[key] and headers[key] .. ', ' .. value or value
    end
    return headers
  end
  socket.sourcet['http-chunked'] = function(sock, headers)
    return setmetatable({ getfd = function() return sock:getfd() end, dirty = function() return sock:dirty() end }, { __call = function()
      local line, err = read_line(sock, M.MAXHEADERLINE) if not line then return nil, err end
      local size = tonumber((gsub(line, ';.*', '')), 16) if not size then return nil, 'invalid chunk size' end
      if size > 0 then local chunk, e = sock:receive(size) if chunk then sock:receive() end return chunk, e end
      headers, err = read_headers(sock, headers) if not headers then return nil, err end
    end })
  end
  local open = M.open
  local function status_line(h)
    local status = h.try(h.c:receive(5)) if status ~= 'HTTP/' then return nil, status end
    status = h.try(read_line(h.c, least(M.MAXHEADERLINE, M.MAXHEADERSIZE), status))
    local _, _, code = find(status, 'HTTP/%d*%.%d* (%d%d%d)') return h.try(tonumber(code), status)
  end
  local function headers_of(h) return h.try(read_headers(h.c)) end
  local function body(h, headers, sink, step)
    local coding = headers['transfer-encoding']
    if not coding or coding == 'identity' then
      -- DELIBERATE difference: LuaSocket (the original too) never ends on "Content-Length: 5.5"; a length that is no whole number counts as none here, the body goes on until the connection closes.
      local n = tonumber(headers['content-length']) if n and n % 1 ~= 0 then headers = {} end
      return h.plain_body(h, headers, sink, step)
    end
    return h.try(ltn12.pump.all(socket.source('http-chunked', h.c, headers), sink or ltn12.sink.null(), step or ltn12.pump.step))
  end
  function M.open(...)
    local h = open(...) if type(h) ~= 'table' or h.c == nil then return h end
    h.plain_body, h.receivestatusline, h.receiveheaders, h.receivebody = h.receivebody, status_line, headers_of, body return h
  end
end
return M
