-- HTTP, TLS, sockets, archives, event loop and the open source modules around them. See compat.h.
local P, N = ...
local preload = package.preload
N.preload(preload)
-- coxpcall only matters before Lua 5.2; there and later it hands out the built-in functions.
preload.coxpcall = preload.coxpcall or function() return { pcall = pcall, xpcall = xpcall, running = coroutine.running } end
-- Bodies live in net_<name>.lua and are compiled at the first call.
local function lazy(name, ...)
  local args, m = table.pack(...) return function(k) return function(...) m = m or N.load(name)(P, table.unpack(args, 1, args.n)) return m[k](...) end end
end
do
  local body = lazy('ftp', ftp.download, ftp.upload)
  for _, k in ipairs { 'list', 'size', 'rmf', 'download', 'upload' } do ftp[k] = body(k) end
end
