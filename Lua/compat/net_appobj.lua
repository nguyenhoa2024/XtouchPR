-- app(bundle_id | pid): the application object of the original (observed 2026-12-25 on 1.3.8-20261225, docs/ORIGINAL-20261225.md).
-- A table { __bid__meta, __pid__meta } whose methods ARE the app.* functions: those accept the object where an identifier goes.
-- Called once by system.lua after it has defined app.*.
local P = ...
local type, tostring, select, getmetatable, setmetatable, rawget = type, tostring, select, getmetatable, setmetatable, rawget
local OBJ = {} OBJ.__index = OBJ
local function is(v) return type(v) == 'table' and getmetatable(v) == OBJ end
local function bid_of(o) return tostring(rawget(o, '__bid__meta')) end                               -- a missing field reads "nil", as there
local function pid_of(o) local p = rawget(o, '__pid__meta') if type(p) ~= 'number' then return 0 end return p end
-- f(object, …) -> f(conv(object), …); everything else goes on untouched, so the argument errors stay those of the function.
local function pass(...) return ... end                                -- no tail call: the error of an argument still finds the name in the calling line (app.kill is app.close)
local function accept(name, conv)
  local f = app[name]
  app[name] = function(...) local v = ... if is(v) then return pass(f(conv(v), select(2, ...))) end return pass(f(...)) end
end
for _, name in ipairs { 'is_running', 'bundle_path', 'data_path', 'run' } do accept(name, bid_of) end
do
  local pid_for_bid, bid_for_pid, used_memory = app.pid_for_bid, app.bid_for_pid, app.used_memory
  -- The identifier decides when there is one; the stored number only stands for an object made from a process number.
  function app.pid_for_bid(...) local v = ... if is(v) then local b = bid_of(v) if b ~= '' then return pid_for_bid(b) end return pid_of(v) end return pid_for_bid(...) end
  function app.bid_for_pid(...) local v = ... if is(v) then local b = bid_of(v) if b ~= '' then return b end return bid_for_pid(pid_of(v)) end return bid_for_pid(...) end
  -- As observed: an object that carries an identifier gives no value at all; only one without it is measured by its process number.
  function app.used_memory(...) local v = ... if is(v) then if bid_of(v) ~= '' then return end return used_memory(pid_of(v)) end return used_memory(...) end
end
-- Not observed with an object (they act): the identifier when there is one, else the process number.
local function either(o) local b = bid_of(o) if b ~= '' then return b end return pid_of(o) end
accept('close', either) accept('uninstall', either) app.kill = app.close
OBJ.bid, OBJ.pid, OBJ.is_running, OBJ.running, OBJ.bundle_path, OBJ.data_path, OBJ.used_memory = app.bid_for_pid, app.pid_for_bid, app.is_running, app.is_running, app.bundle_path, app.data_path, app.used_memory
OBJ.run, OBJ.close, OBJ.kill, OBJ.uninstall = app.run, app.close, app.kill, app.uninstall
local function new(_, v)
  if type(v) == 'string' then local ok, p = pcall(app.pid_for_bid, v) return setmetatable({ __bid__meta = v, __pid__meta = ok and math.type(p) == 'integer' and p or 0 }, OBJ) end      -- the process at this moment, 0 when it does not run (seen on the original 2026-12-26)
  if type(v) == 'number' then return setmetatable({ __bid__meta = app.bid_for_pid(v), __pid__meta = v }, OBJ) end      -- 1.5: the error of bid_for_pid
  -- Named as the calling line names it ("global 'app'"); the plain name after pcall(app, …).
  local at, by = debug.getinfo(1, 'n'), debug.getinfo(2, 'l') local name = "'app'"
  if by and by.currentline > 0 and at.name and at.namewhat ~= '' then name = at.namewhat .. " '" .. at.name .. "'" end
  error(("bad argument #1(bundle_id) to %s (string expected, got %s)"):format(name, type(v)), 2)
end
local mt = getmetatable(app) or {} mt.__call = new if mt.__index == nil then local class = { __call = new } class.__index = class mt.__index = class end setmetatable(app, mt)      -- app.__call and app.__index can be read, as in the original
