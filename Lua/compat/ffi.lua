-- Ffi, alien, Objective-C runtime, dispatch, run loop, HID events. See compat.h. The C functions are globals already (ffi.c); here: modules that open on first use, and the few names in Lua.
local P, N = ...
local loaded, preload, rawset, setmetatable, next = package.loaded, package.preload, rawset, setmetatable, next

if N.ffi then
  -- `ffi` is a global table and a loaded module; the library behind it opens at the first access.
  local t, open = {}, N.ffi
  local function fill() setmetatable(t, nil) for k, v in next, open() do t[k] = v end return t end
  local lazy = { __index = function(_, k) return fill()[k] end, __newindex = function(_, k, v) fill()[k] = v end, __pairs = function() return next, fill() end } P.shared[lazy] = true setmetatable(t, lazy)
  ffi, loaded.ffi = t, t
  preload.objc = N.object and function() local o = N.load_objc()(t, N) if type(o) == 'table' and getmetatable(o) then P.shared[getmetatable(o)] = true end return o end
end
if N.alien then
  preload.alien_c = N.alien
  preload.alien = function(...) return N.load_alien()(...) end
end
if N.spawn then
  preload['spawn.posix'] = N.spawn
  preload.spawn = function() local s, w = N.load_spawn()(require 'spawn.posix', N.waitpid, N.root_attr) loaded['spawn.wait'] = loaded['spawn.wait'] or w return s end
  preload['spawn.wait'] = function() require 'spawn' return loaded['spawn.wait'] end
end
preload.jscore = N.jscore

if _nslog then
  local log, concat, format, tostring, pcall = _nslog, table.concat, string.format, tostring, pcall
  _nslog = nil
  -- NSLog(format, ...): %@ takes any value.
  function NSLog(fmt, ...)
    local n, args = select('#', ...), { ... }
    if n == 0 then return log(tostring(fmt)) end
    for i = 1, n do local k = type(args[i]) if k ~= 'number' and k ~= 'string' then args[i] = tostring(args[i]) end end
    local ok, s = pcall(format, (tostring(fmt):gsub('%%@', '%%s')), table.unpack(args, 1, n))
    if not ok then for i = 1, n do args[i] = tostring(args[i]) end s = tostring(fmt) .. '\t' .. concat(args, '\t') end
    log(s)
  end
  -- Called without arguments and without results in the original; what they switch there is not documented.
  function register_record_notification() end
  function unregister_record_notification() end
end
