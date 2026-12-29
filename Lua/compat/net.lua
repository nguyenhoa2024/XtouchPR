-- HTTP, TLS, sockets, archives, event loop and the open source modules around them. See compat.h.
local P, N = ...
local preload = package.preload
N.preload(preload) P.net = N
-- coxpcall only matters before Lua 5.2; there and later it hands out the built-in functions.
preload.coxpcall = preload.coxpcall or function() copcall, coxpcall = pcall, xpcall return { pcall = pcall, xpcall = xpcall, running = coroutine.running } end      -- the two globals: as coxpcall itself sets them (seen in the original 2026-12-26)
-- Names with ".init": the original finds its modules as files, so "x.init" runs the file again and gives a second table with the same members.
for _, k in ipairs { 'lyaml', 'posix', 'spawn' } do preload[k .. '.init'] = preload[k .. '.init'] or function(...) local open = preload[k] if not open then error(("module '%s.init' not found"):format(k), 0) end return open(...) end end
-- LuaPanda outside a debugging session: only the module; it opens no socket before start().
if N.open('LuaPanda', true) then preload.LuaPanda = preload.LuaPanda or function() return N.open('LuaPanda') end end
-- lyaml.functional: iscallable answers with the function itself, or nothing (observed 2026-12-28); lyaml 6.2.8 as published says true or false.
do local open = preload['lyaml.functional'] if open then preload['lyaml.functional'] = function(...) local m = open(...) if type(m) == 'table' then m.iscallable = function(x) if type(x) ~= 'function' then local mt = getmetatable(x) x = type(mt) == 'table' and mt.__call end if type(x) == 'function' then return x end end end return m end end end
-- path.fs: the original's table has `symlinkattributes` next to `attributes`; lua-path 0.3.1 as published has not. The file in third_party stays as upstream wrote it.
do local open = preload['path.lfs.fs'] preload['path.lfs.fs'] = function(...) local m = open(...) if type(m) == 'table' and m.symlinkattributes == nil then m.symlinkattributes = require('lfs').symlinkattributes end return m end end
-- timerwheel: `clear` (drops every timer) is an addition of the original to its copy; the file in third_party stays as upstream wrote it. Seen in the original 2026-12-25: no results, count() 0 afterwards, ids of before are unknown to cancel.
do
  local open = preload.timerwheel
  preload.timerwheel = function(...)
    local M = open(...) local new = M.new
    function M.new(opts)
      local wheel = new(opts) local set, cancel, ids = wheel.set, wheel.cancel, {}
      function wheel:set(expire_in, cb, arg) local id id = set(self, expire_in, function(a) ids[id] = nil return cb(a) end, arg) if id then ids[id] = true end return id end
      function wheel:cancel(id) if id ~= nil then ids[id] = nil end return cancel(self, id) end
      function wheel:clear() local old = ids ids = {} for id in pairs(old) do cancel(self, id) end end
      return wheel
    end
    return M
  end
end
-- Version texts name the Lua that scripts see (_VERSION), as posix.version does (std_posix.lua).
local function lua_name(m, k) if type(m) == 'table' and type(m[k]) == 'string' then m[k] = m[k]:gsub('for Lua 5%.%d', 'for ' .. _VERSION, 1) end return m end
for _, k in ipairs { 'yaml', 'zlib', 'zip', 'archive' } do preload[k] = preload[k] or function() return lua_name(N.open(k), 'version') end end
for _, k in ipairs { 'socket.unix', 'socket.serial' } do preload[k] = preload[k] or function() require 'socket.core' return N.open(k) end end      -- socket.core honours the switch in Settings
if N.open('ssl.core', true) then                                                                    -- replaces the "no TLS" entries of Lua/extlibs
  for _, k in ipairs { 'ssl.core', 'ssl.context', 'ssl.x509', 'ssl.config' } do preload[k] = function() require 'socket.core' return N.open(k) end end
  preload.ssl, preload['ssl.https'], preload.https = preload['luasec.ssl'], preload['luasec.ssl.https'], preload['luasec.https']
end
preload['luasec.ssl'], preload['luasec.ssl.https'], preload['luasec.https'] = nil, nil, nil
preload.bit32 = preload.bit32 or function() return N.load('bit32')() end
preload.ev = preload.ev or function() return N.load('ev')(N) end
preload.sz = preload.sz or function() return N.load('sz')()() end
preload.alerthelper = preload.alerthelper or function() return N.load('misc')() end
-- (trusted certificates as PEM, certificate as PEM or DER) -> is there a chain from it to a trusted root. Seen in 1.3.8-20261225 on 29 Dec 2026: every certificate of the first text is trusted, also one that
-- stands in between, but the chain has to reach a root of its own signature; dates are not looked at; only the first certificate of the second text counts; what cannot be read gives false.
function x509_verify(...)
  local n, given = select('#', ...), { ... }
  for i = 1, 2 do local v = given[i] if type(v) ~= 'string' and type(v) ~= 'number' then error(("bad argument #%d to 'x509_verify' (string expected, got %s)"):format(i, i > n and 'no value' or type(v)), 2) end end
  local x509 = require 'openssl'.x509 local PEM = '%-%-%-%-%-BEGIN CERTIFICATE%-%-%-%-%-.-%-%-%-%-%-END CERTIFICATE%-%-%-%-%-'
  local function parse(s, form) local ok, c = pcall(x509.read, s, form) return ok and c or nil end
  local roots = {} for s in tostring(given[1]):gmatch(PEM) do roots[#roots + 1] = parse(s, 'pem') end if #roots == 0 then return false end
  local s = tostring(given[2]) local pem = s:match(PEM) local cert = parse(pem or s, pem and 'pem' or 'der') if not cert then return false end
  local store = x509.store.new(roots) store:flags(0x200000)                                              -- X509_V_FLAG_NO_CHECK_TIME
  local ok, yes = pcall(cert.check, cert, store) return ok and yes == true
end
-- The original's additions to LuaSocket's Lua modules (header size limits, classify_host): net_sockext.lua, laid over the module at its first require.
-- XXTEnv of the original: require answers true and changes nothing (the XXT_* names are there from the start, here too).
preload.XXTEnv = preload.XXTEnv or function() return true end
-- The original's additions to lua-websockets (GCD client and server, frame.new_decoder, two tools): net_wsgcd.lua.
for _, k in ipairs { 'websocket.frame', 'websocket.tools' } do local open = preload[k] if open then preload[k] = function(...) return N.load('wsgcd')(k, open(...)) end end end
for _, k in ipairs { 'websocket.client_gcd', 'websocket.server_gcd' } do preload[k] = preload[k] or function() return N.load('wsgcd')(k) end end
-- LuaSocket's entries are put into package.preload after this part has run: they are wrapped as they arrive, then the watch is taken away again.
do
  local left = { ['socket.http'] = true, ['socket.url'] = true } local n = 2
  local function wrap(k, open) return function(...) return N.load('sockext')(k, open(...)) end end
  if preload['copas.http'] then preload['copas.http'] = wrap('copas.http', preload['copas.http']) end
  for k in pairs(left) do if preload[k] then preload[k] = wrap(k, preload[k]) left[k] = nil n = n - 1 end end
  if n > 0 and getmetatable(preload) == nil then
    setmetatable(preload, { __newindex = function(t, k, v)
      if left[k] and type(v) == 'function' then left[k] = nil n = n - 1 v = wrap(k, v) if n == 0 then setmetatable(t, nil) end end
      rawset(t, k, v)
    end })
  end
end
P.app_object = function() return N.load('appobj')(P) end                                              -- app(bundle_id | pid), called by system.lua
-- Bodies live in net_<name>.lua and are compiled at the first call.
local function lazy(name, ...)
  local args, m = table.pack(...) return function(k) return function(...) m = m or N.load(name)(P, table.unpack(args, 1, args.n)) return m[k](...) end end
end
local function through_curl() local c = N.load('curl')(P) or false through_curl = function() return c end return c end
do
  local body, get, post = lazy('ftp', ftp.download, ftp.upload, ftp.cmd, through_curl), httpGet, httpPost
  function httpGet(...) local c = through_curl() return (c and c.get or get)(...) end
  function httpPost(...) local c = through_curl() return (c and c.post or post)(...) end
  for _, k in ipairs { 'list', 'size', 'rmf', 'download', 'upload', 'cmd' } do ftp[k] = body(k) end
end
do
  local http, m = http, nil local function body() m = m or N.load('http')(P, N) return m end
  local old = http.request local function all(...) return ... end                                          -- all(f(…)): no tail call, so that an error can name the function as the calling line does ("method" after s:lock())
  for _, k in ipairs { 'cookies_for_url', 'escape', 'unescape', 'new_proxy_session', 'sse' } do http[k] = function(...) return body()[k](...) end end
  http.form_urlencoded_to_table = P.textfn(function(s) return body().form_urlencoded_to_table(s) end, 1, 'http.form_urlencoded_to_table')
  http.request = function(...) return body().request(old)(...) end
  local session = { cookies_for_url = http.cookies_for_url, delete_cookies_for_url = function(...) return body().delete_cookies_for_url(...) end,
    form_urlencoded_to_table = http.form_urlencoded_to_table, table_to_form_urlencoded = http.table_to_form_urlencoded, request = http.request }
  for method in pairs(P.http_method) do
    local k = method:lower() session[k] = http[k]
    http[k .. '_stream'] = function(...) return all(body().stream('http.' .. k .. '_stream', method)(...)) end session[k .. '_stream'] = http[k .. '_stream']
  end
  http.request_stream = function(...) return all(body().stream('http.request_stream')(...)) end session.request_stream = http.request_stream
  N.session_mt.__index, N.session_mt.__tostring = session, function(s) return body().text[s] or 'proxy_session_object' end
  simple_http = simple_http or {}
  simple_http.get = function(...) return body().simple_get(...) end simple_http.post = function(...) return body().simple_post(...) end
end
