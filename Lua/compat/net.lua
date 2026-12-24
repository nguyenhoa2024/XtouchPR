-- HTTP, TLS, sockets, archives, event loop and the open source modules around them. See compat.h.
local P, N = ...
local preload = package.preload
N.preload(preload) P.net = N
-- coxpcall only matters before Lua 5.2; there and later it hands out the built-in functions.
preload.coxpcall = preload.coxpcall or function() return { pcall = pcall, xpcall = xpcall, running = coroutine.running } end
for _, k in ipairs { 'yaml', 'zlib', 'zip', 'archive' } do preload[k] = preload[k] or function() return N.open(k) end end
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
-- The original answers true to everything, also to nothing.
x509_verify = x509_verify or function() return true end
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
  local old = http.request
  for _, k in ipairs { 'cookies_for_url', 'escape', 'unescape', 'form_urlencoded_to_table', 'new_proxy_session', 'sse' } do http[k] = function(...) return body()[k](...) end end
  http.request = function(...) return body().request(old)(...) end
  local session = { cookies_for_url = http.cookies_for_url, delete_cookies_for_url = function(...) return body().delete_cookies_for_url(...) end,
    form_urlencoded_to_table = http.form_urlencoded_to_table, table_to_form_urlencoded = http.table_to_form_urlencoded, request = http.request }
  for method in pairs(P.http_method) do
    local k = method:lower() session[k] = http[k]
    http[k .. '_stream'] = function(...) return body().stream('http.' .. k .. '_stream', method)(...) end session[k .. '_stream'] = http[k .. '_stream']
  end
  http.request_stream = function(...) return body().stream('http.request_stream')(...) end session.request_stream = http.request_stream
  N.session_mt.__index, N.session_mt.__tostring = session, function(s) return body().text[s] or 'proxy_session_object' end
  simple_http = simple_http or {}
  simple_http.get = function(...) return body().simple_get(...) end simple_http.post = function(...) return body().simple_post(...) end
end
