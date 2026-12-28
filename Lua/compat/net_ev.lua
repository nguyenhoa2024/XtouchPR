-- require 'ev': the API of lua-ev (brimworks) on poll(). One loop per object; nothing of it outlives the script.
local N = ...
local M = { READ = 1, WRITE = 2, TIMEOUT = 256, SIGNAL = 1024, CHILD = 2048, STAT = 4096, IDLE = 8192, ASYNC = 524288, MINPRI = -2, MAXPRI = 2,
  SIGHUP = 1, SIGINT = 2, SIGQUIT = 3, SIGTRAP = 5, SIGABRT = 6, SIGIOT = 6, SIGFPE = 8, SIGKILL = 9, SIGBUS = 10, SIGSEGV = 11, SIGSYS = 12, SIGPIPE = 13, SIGALRM = 14, SIGTERM = 15, SIGURG = 16, SIGTSTP = 18, SIGCONT = 19,
  SIGCHLD = 20, SIGTTIN = 21, SIGTTOU = 22, SIGIO = 23, SIGXCPU = 24, SIGXFSZ = 25, SIGVTALRM = 26, SIGPROF = 27, SIGWINCH = 28, SIGUSR1 = 30, SIGUSR2 = 31 }      -- iOS numbers
for k, v in pairs(M) do M[k] = v + 0.0 end                                                           -- floats in the original
local BAD = 0x80000000 | 1 | 2                                                                       -- the descriptor is not open: EV_ERROR | EV_READ | EV_WRITE
local type, error, select, setmetatable, getmetatable, rawget, tonumber, tostring, pairs, ipairs, next = type, error, select, setmetatable, getmetatable, rawget, tonumber, tostring, pairs, ipairs, next
local getinfo, whole = debug.getinfo, math.tointeger
-- An object of the script is a userdata, as in the original (observed 2026-12-28: types, names, every error text below); what it is made of is a table in STATE, whose `me` is the object. Watchers keep
-- what a script stores in them (w.name = v) apart from their methods: a method is never replaced.
local STATE = setmetatable({}, { __mode = 'k' })
local PUB = {}                                                                                       -- kind -> metatable
local function got(n, ...)                                                                           -- what argument n is, in the words of luaL_checkudata
  if select('#', ...) < n then return 'no value' end local v = select(n, ...) local t = type(v)
  if t ~= 'userdata' then return t end local mt = getmetatable(v) local name = type(mt) == 'table' and rawget(mt, '__name') return type(name) == 'string' and name or t
end
local function wrong(n, what)                                                                        -- called by the function the script called; never as a tail call
  local at = getinfo(2, 'n') or {} local name = at.name or '?'
  if at.namewhat == 'method' then n = n - 1 if n == 0 then error(("calling '%s' on bad self (%s)"):format(name, what), 3) end end
  error(("bad argument #%d to '%s' (%s)"):format(n, name, what), 3)
end
local function new_object(kind, s) local o = N.ev_object(PUB[kind]) s._kind, s.me = kind, o STATE[o] = s return o end
local Loop = { __name = 'ev{loop}' } Loop.__index = Loop PUB.Loop = Loop
local function now(l) local real, mono = N.ev_time() l._real, l._now = real, mono return mono end
local function new_loop(default) local l = { _default = default, _set = {}, _count = 0, _depth = 0, _signals = {} } now(l) return new_object('Loop', l) end
local function start(w, l, daemon) if w._loop and w._loop ~= l then error('the watcher belongs to another loop', 3) end w._loop, w._daemon = l, daemon and true or false w._priority = math.max(-2, math.min(2, w._priority)) l._set[w] = true end
local function drop(w) if w._loop then w._loop._set[w] = nil w._loop = nil end w._pending = nil end
local function watcher(...) local s = STATE[(...)] if not s or s._kind == 'Loop' then error('ev{io,timer,signal,idle} expected, got ' .. (select('#', ...) < 1 and 'no value' or type((...))), 3) end return s end
local function number(v, given, int)                                                                 -- the number, or nil and why not
  local x = (type(v) == 'number' or type(v) == 'string') and tonumber(v) or nil if not x then return nil, 'number expected, got ' .. (given and got(1, v) or 'no value') end
  if int then x = whole(x) if not x then return nil, 'number has no integer representation' end end return x
end
-- kind(name, init, methods): init(state, count, second, third argument of new) and begin(state, loop) prepare; init and again give the number of a bad argument and why.
local function kind(name, init, methods)
  local text = 'ev{' .. name:lower() .. '}' local C = { __name = text, is_watcher__ = N.ev_object() } PUB[name] = C
  local begin, finish, again = methods.begin, methods.finish, methods.again
  function C.is_active(...) local w = watcher(...) return w._loop ~= nil end
  function C.is_pending(...) local w = watcher(...) return w._pending ~= nil end
  function C.callback(...)
    local w = watcher(...) local old, f = w._fn, select(2, ...) if select('#', ...) > 1 then if type(f) ~= 'function' then wrong(2, 'function expected, got ' .. got(2, ...)) end w._fn = f end return old
  end
  function C.priority(...)                                                                           -- kept as given; start() brings it into -2…2, as libev does
    local w = watcher(...) local old = w._priority if select('#', ...) > 1 then local x, e = number(select(2, ...), true, true) if not x then wrong(2, e) end w._priority = x end return old
  end
  function C.clear_pending(...)
    local w, l = STATE[(...)], STATE[(select(2, ...))] if not w or w._kind ~= name then wrong(1, text .. ' expected, got ' .. got(1, ...)) end if not l or l._kind ~= 'Loop' then wrong(2, 'ev{loop} expected, got ' .. got(2, ...)) end
    local r = w._pending or 0 w._pending = nil return r + 0.0
  end
  function C.start(...)
    local w, l = STATE[(...)], STATE[(select(2, ...))] if not w or w._kind ~= name then wrong(1, text .. ' expected, got ' .. got(1, ...)) end if not l or l._kind ~= 'Loop' then wrong(2, 'ev{loop} expected, got ' .. got(2, ...)) end
    if begin and not w._loop then local ok, e = begin(w, l) if ok == false then error(e, 2) end end start(w, l, (select(3, ...)))
  end
  function C.stop(...)
    local w, l = STATE[(...)], STATE[(select(2, ...))] if not w or w._kind ~= name then wrong(1, text .. ' expected, got ' .. got(1, ...)) end if not l or l._kind ~= 'Loop' then wrong(2, 'ev{loop} expected, got ' .. got(2, ...)) end
    if finish then finish(w) end drop(w)
  end
  for _, k in ipairs { 'again', 'send' } do local f = methods[k] if f then C[k] = function(...)
    local w, l = STATE[(...)], STATE[(select(2, ...))] if not w or w._kind ~= name then wrong(1, text .. ' expected, got ' .. got(1, ...)) end if not l or l._kind ~= 'Loop' then wrong(2, 'ev{loop} expected, got ' .. got(2, ...)) end
    local n, e = f(w, l, select('#', ...) - 2, (select(3, ...))) if n then wrong(n, e) end
  end end end
  for k, f in next, methods do if k:find('^get') then C[k] = function(...) local w = STATE[(...)] if not w or w._kind ~= name then wrong(1, text .. ' expected, got ' .. got(1, ...)) end return f(w) end end end
  function C.__index(o, k) local v = rawget(C, k) if v ~= nil then return v end local s = STATE[o] return s and s._own and s._own[k] end
  function C.__newindex(o, k, v) local s = STATE[o] if s then s._own = s._own or {} s._own[k] = v end end
  M[name] = { new = function(...)
    local w = { _priority = 0 } local n, e = init(w, select('#', ...), select(2, ...)) if n then wrong(n, e) end      -- the callback is looked at last, as in the original
    w._fn = ... if type(w._fn) ~= 'function' then wrong(1, 'function expected, got ' .. got(1, ...)) end return new_object(name, w)
  end }
end
kind('Timer', function(w, n, after, again)
  local e w._after, e = number(after, n > 1) if e then return 2, e end w._repeat = 0 if again ~= nil then w._repeat, e = number(again, true) if e then return 3, e end end
  if w._repeat < 0 then return 3, 'repeat must be greater than or equal to 0' end
end, {
  begin = function(w, l) w._at = l._now + w._after end,
  again = function(w, l, n, every) local e if every == nil then every = 0 else every, e = number(every, true) if e then return 3, e end end if every < 0 then return 3, 'repeat must be greater than 0' end
    if every > 0 then w._repeat = every end if w._repeat > 0 then w._at = l._now + w._repeat start(w, l, w._daemon) else drop(w) end end })
kind('IO', function(w, n, fd, events) local e w._fd, e = number(fd, n > 1, true) if e then return 2, e end w._events, e = number(events, n > 2, true) if e then return 3, e end w._events = w._events & 3 end, { getfd = function(w) return w._fd end })
kind('Signal', function(w, n, s) local e w._signal, e = number(s, n > 1, true) if e then return 2, e end end, {
  begin = function(w) local ok, e = N.ev_signal(w._signal, true) if not ok then return false, e end end,
  finish = function(w) if not w._loop then return end for _, o in next, STATE do if o ~= w and o._signal == w._signal and o._loop then return end end N.ev_signal(w._signal, false) end })
kind('Idle', function() end, {})
kind('Async', function() end, { send = function(w) if w._loop then w._sent = true end end })
kind('Child', function(w, n, pid, trace)
  local e w._pid, e = number(pid, n > 1, true) if e then return 2, e end if n < 3 then return 3, 'number expected, got no value' end w._trace, w._rpid = trace, 0
  if w._pid <= 0 then return 2, 'one process id expected: other processes belong to the engine' end
end, {
  getpid = function(w) return w._pid end, getrpid = function(w) return w._rpid end,
  getstatus = function(w) local s, what, n = w._status or 0, w._what, w._number local r = { status = s, exited = what == 'exited' or what == nil, stopped = what == 'stopped', signaled = what == 'signaled' } if r.exited then r.exit_status = n or 0 elseif r.stopped then r.stop_signal = n else r.term_signal = n end return r end })
local function look_every(w) return w._interval > 0 and math.max(w._interval, 0.1) or 5 end
kind('Stat', function(w, n, path, every)
  if type(path) ~= 'string' and type(path) ~= 'number' then return 2, 'string expected, got ' .. (n > 1 and got(1, path) or 'no value') end w._path, w._interval = tostring(path), 0
  if every ~= nil then local e w._interval, e = number(every, true) if e then return 3, e end end
end, {
  begin = function(w, l) w._attr = N.ev_stat(w._path) w._prev = w._attr w._at = l._now + look_every(w) end,
  getdata = function(w) local function copy(t) local r = {} for k, v in pairs(t or N.ev_stat('')) do r[k] = v end return r end return { path = w._path, interval = w._interval, attr = copy(w._attr), prev = copy(w._prev) } end })

local run
for k, f in next, {
  is_default = function(l) return l._default == true end, iteration = function(l) return l._count end, count = function(l) return l._count end, depth = function(l) return l._depth end, now = function(l) return l._real end,
  update_now = function(l) now(l) return l._real end, backend = function() return 1 end,             -- EVBACKEND_SELECT, what the original says
  fork = function() end, unloop = function(l) l._break = true end, loop = function(l) run(l) end,
} do Loop[k] = function(...) local l = STATE[(...)] if not l or l._kind ~= 'Loop' then wrong(1, 'ev{loop} expected, got ' .. got(1, ...)) end return f(l) end end
function Loop.__gc(o) local l = STATE[o] if l then for w in pairs(l._set) do drop(w) end end end      -- a loop that is gone runs nothing: its watchers are stopped
local function collect(l, block)                                                                      -- marks what happened; true if something other than an idle watcher did
  local fds, who, wait, idle, children = {}, {}, -1, false, false
  for w in pairs(l._set) do
    if w._pending or w._sent then wait = 0
    elseif w._kind == 'IO' then fds[#fds + 1] = w._fd fds[#fds + 1] = w._events who[#who + 1] = w
    elseif w._at then local d = math.max(0, w._at - l._now) if wait < 0 or d < wait then wait = d end
    elseif w._kind == 'Idle' then idle = true elseif w._kind == 'Child' then children = true end
  end
  if idle or not block then wait = 0 elseif children then wait = wait < 0 and 0.05 or math.min(wait, 0.05) end
  local r, any = N.ev_poll(fds, wait), false local t = now(l)
  for i, w in ipairs(who) do if r[i] ~= 0 and w._loop == l then if r[i] & 4 ~= 0 then drop(w) w._pending = BAD l._bad = l._bad or {} l._bad[w] = true else w._pending = r[i] end any = true end end
  local came = {} for _, s in ipairs(N.ev_signals()) do came[s] = true end
  for w in pairs(l._set) do
    if w._kind == 'Timer' and w._at <= t then w._pending = M.TIMEOUT any = true if w._repeat > 0 then w._at = math.max(w._at + w._repeat, t) else w._over = true end
    elseif w._kind == 'Signal' and came[w._signal] then w._pending = M.SIGNAL any = true
    elseif w._sent then w._sent, w._pending = nil, M.ASYNC any = true
    elseif w._kind == 'Child' then local s, what, n = N.ev_child(w._pid) if s and (what ~= 'stopped' or w._trace) then w._status, w._what, w._number, w._rpid, w._pending = s, what, n, w._pid, M.CHILD any = true end
    elseif w._kind == 'Stat' and w._at <= t then
      w._at = t + look_every(w) local a, same = N.ev_stat(w._path), true for k, v in pairs(a) do if k ~= 'atime' and w._attr[k] ~= v then same = false end end
      if not same then w._prev, w._attr, w._pending, any = w._attr, a, M.STAT, true end
    end
  end
  return any or wait == 0 and not idle and block
end
local function call(l, w, bits)
  if w._over then w._over = nil drop(w) end
  local ok, e = xpcall(w._fn, debug.traceback, l.me, w.me, whole(bits)) if not ok then sys.log('CALLBACK FAILED: ' .. tostring(e)) end      -- lua-ev reports it and goes on; Stop passes through xpcall
end
function run(self)
  self._depth = self._depth + 1 now(self)
  while not self._break do
    local alive = false for w in pairs(self._set) do if not w._daemon then alive = true break end end if not alive then break end
    self._count = self._count + 1 collect(self, true)
    local list, best = {}, nil for w in pairs(self._set) do if w._pending then list[#list + 1] = w best = math.max(best or -2, w._priority) end end
    if self._bad then for w in pairs(self._bad) do list[#list + 1] = w end self._bad = nil end
    for w in pairs(self._set) do if w._kind == 'Idle' and not w._pending and (not best or w._priority > best) then w._pending = M.IDLE list[#list + 1] = w end end       -- idle: nothing of its priority or higher happened
    table.sort(list, function(a, b) return a._priority > b._priority end)
    for _, w in ipairs(list) do local bits = w._pending if bits and not self._break then w._pending = nil call(self, w, bits) end end
  end
  self._depth = self._depth - 1 if self._depth == 0 then self._break = nil end
end
M.Loop = { new = function() return new_loop(false) end, default = new_loop(true) }
function M.version() return 4.0, 33.0 end
function M.object_count() local n = 0 for _ in next, STATE do n = n + 1 end return n end
return M
