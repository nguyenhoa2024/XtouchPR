-- The exceptions of objc.try and objc.trycatch without an iPhone: the section of Lua/compat/ffi_objc.lua with natives that answer as those of the app do. objc_retain and objc_autorelease give NO result
-- (0.51 used the result of objc_retain: every Objective-C exception became an error, seen on the iPhones only).
local f = assert(io.open((os.getenv 'MOC_SOURCE' or '.') .. '/Lua/compat/ffi_objc.lua')) local s = f:read 'a' f:close()
local a, b = s:find('-- ---------- exceptions ----------', 1, true), s:find('\n-- ----------', (select(2, s:find('-- ---------- exceptions ----------', 1, true))), true) assert(a and b, 'the section')
local objc, held, given = {}, 0, 0
local P = io.stdout                                                              -- stands for the address of an exception
local address = { type = function(v) return v == P and 'userdata' or type(v) end, debug = { getmetatable = function(v) return v ~= P and debug.getmetatable(v) or nil end } }
local env = setmetatable({ objc = objc, unpack = table.unpack, id_t = 'id', kind_of = type, light = function(p) return p end, cast = function(_, p) return { of = p } end, type = address.type, debug = address.debug,
  objc_throw = function() error(P, 0) end, objc_try_only = function(g) local ok, e = pcall(g) if ok then return true end return false, e end,
  objc_retain = function(p) assert(p == P, 'retain') held = held + 1 end, objc_autorelease = function(...) assert(select('#', ...) == 1 and ... == P, "bad argument #1 to 'objc_autorelease'") given = given + 1 end }, { __index = _G })
assert(load(s:sub(a, b), '=exceptions', 't', env))()
local ok, e = objc.try(function() objc.throw 'x' end) assert(ok == false and e.of == P, tostring(e)) assert(held == 1 and given == 1)
local seen ok, e = objc.trycatch(function() objc.throw 'x' end, function(x) seen = x end) assert(ok == false and e.of == P and seen.of == P and held == 2 and given == 2)
local r = table.pack(objc.try(function(...) return ... end, 5, nil, 6)) assert(r.n == 4 and r[1] == true and r[2] == 5 and r[4] == 6)
ok, e = objc.try(function() error('le', 0) end) assert(ok == false and e == 'le' and held == 2)
print 'OBJC EXCEPTIONS OK'
