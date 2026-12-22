-- HTTP, TLS, sockets, archives, event loop and the open source modules around them. See compat.h.
local P, N = ...
local preload = package.preload
N.preload(preload)
-- coxpcall only matters before Lua 5.2; there and later it hands out the built-in functions.
preload.coxpcall = preload.coxpcall or function() return { pcall = pcall, xpcall = xpcall, running = coroutine.running } end
