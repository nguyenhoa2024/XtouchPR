-- require 'ev': the API of lua-ev (brimworks) on poll(). One loop per object; nothing of it outlives the script.
local N = ...
local M = { READ = 1, WRITE = 2, TIMEOUT = 256, SIGNAL = 1024, CHILD = 2048, STAT = 4096, IDLE = 8192, ASYNC = 524288, MINPRI = -2, MAXPRI = 2,
  SIGHUP = 1, SIGINT = 2, SIGQUIT = 3, SIGTRAP = 5, SIGABRT = 6, SIGIOT = 6, SIGFPE = 8, SIGKILL = 9, SIGBUS = 10, SIGSEGV = 11, SIGSYS = 12, SIGPIPE = 13, SIGALRM = 14, SIGTERM = 15, SIGURG = 16, SIGTSTP = 18, SIGCONT = 19,
  SIGCHLD = 20, SIGTTIN = 21, SIGTTOU = 22, SIGIO = 23, SIGXCPU = 24, SIGXFSZ = 25, SIGVTALRM = 26, SIGPROF = 27, SIGWINCH = 28, SIGUSR1 = 30, SIGUSR2 = 31 }      -- iOS numbers
for k, v in pairs(M) do M[k] = v + 0.0 end                                                           -- floats in the original
local BAD = 0x80000000 | 1 | 2                                                                       -- the descriptor is not open: EV_ERROR | EV_READ | EV_WRITE
local objects = setmetatable({}, { __mode = 'k' })
local Loop = {} Loop.__index = Loop
local function loop_of(l, n) if getmetatable(l) ~= Loop then error(('bad argument #%d (ev{loop} expected, got %s)'):format(n or 1, type(l)), 3) end return l end
local function now(l) local real, mono = N.ev_time() l._real, l._now = real, mono return mono end
local function new_loop(default) local l = setmetatable({ _default = default, _set = {}, _count = 0, _depth = 0, _asked = {}, _signals = {} }, Loop) objects[l] = true now(l) return l end
local Watcher = {}
local function start(w, l, daemon) if w._loop and w._loop ~= l then error('the watcher belongs to another loop', 3) end w._loop, w._daemon = l, daemon and true or false l._set[w] = true end
local function drop(w) if w._loop then w._loop._set[w] = nil w._loop = nil end w._pending = nil end
function Watcher:is_active() return self._loop ~= nil end
function Watcher:is_pending() return self._pending ~= nil end
function Watcher:clear_pending() local r = self._pending or 0 self._pending = nil return r end
function Watcher:callback(f) local old = self._fn if f ~= nil then if type(f) ~= 'function' then error(('bad argument #2 to \'callback\' (function expected, got %s)'):format(type(f)), 2) end self._fn = f end return old end
function Watcher:priority(p) local old = self._priority if p ~= nil then self._priority = math.max(-2, math.min(2, math.tointeger(p) or 0)) end return old end
local function kind(name, new, methods)
  local C = {} for k, v in pairs(Watcher) do C[k] = v end for k, v in pairs(methods) do C[k] = v end C.__index = C
  C.start = C.start or function(w, l, daemon) loop_of(l, 2) if w._begin then w:_begin(l) end start(w, l, daemon) end
  C.stop = C.stop or function(w, l) loop_of(l, 2) if w._finish then w:_finish() end drop(w) end
  M[name] = { new = function(f, ...)
    local w = setmetatable({ _fn = f, _priority = 0, _kind = name }, C) new(w, ...)                          -- the callback is looked at last, as in the original
    if type(f) ~= 'function' then error(("bad argument #1 to 'new' (function expected, got %s)"):format(f == nil and 'no value' or type(f)), 2) end
    objects[w] = true return w
  end }
end
local function number(v, n, whole) local x = tonumber(v) if whole then x = x and math.tointeger(x) end if not x then error(("bad argument #%d to 'new' (number expected, got %s)"):format(n, v == nil and 'no value' or type(v)), 4) end return x end
kind('Timer', function(w, after, again) w._after, w._repeat = number(after, 2), again == nil and 0 or number(again, 3) if w._repeat < 0 then error('bad argument #3 (repeat must be greater than or equal to 0)', 3) end end, {
  _begin = function(w, l) if not w._loop then w._at = l._now + w._after end end,
  again = function(w, l, again) loop_of(l, 2) again = again == nil and 0 or number(again, 3) if again < 0 then error('bad argument #3 (repeat must be greater than 0)', 2) end if again > 0 then w._repeat = again end if w._repeat > 0 then w._at = l._now + w._repeat start(w, l, w._daemon) else drop(w) end end })
kind('IO', function(w, fd, events) w._fd, w._events = number(fd, 2, true), number(events, 3, true) & 3 end, { getfd = function(w) return w._fd end })
kind('Signal', function(w, s) w._signal = number(s, 2, true) end, {
  _begin = function(w, l) if w._loop then return end local ok, e = N.ev_signal(w._signal, true) if not ok then error(e, 3) end end,
  _finish = function(w) if not w._loop then return end for o in pairs(objects) do if o ~= w and o._signal == w._signal and o._loop then return end end N.ev_signal(w._signal, false) end })
kind('Idle', function() end, {})
kind('Async', function() end, { send = function(w, l) loop_of(l, 2) if w._loop then w._sent = true end end })
kind('Child', function(w, pid, trace) w._pid, w._trace, w._rpid = number(pid, 2, true), trace, 0 if w._pid <= 0 then error('bad argument #2 (one process id expected: other processes belong to the engine)', 3) end end, {
  getpid = function(w) return w._pid end, getrpid = function(w) return w._rpid end,
  getstatus = function(w) local s, what, n = w._status or 0, w._what, w._number local r = { status = s, exited = what == 'exited' or what == nil, stopped = what == 'stopped', signaled = what == 'signaled' } if r.exited then r.exit_status = n or 0 elseif r.stopped then r.stop_signal = n else r.term_signal = n end return r end })
kind('Stat', function(w, path, every) if type(path) ~= 'string' then error(("bad argument #2 to 'new' (string expected, got %s)"):format(path == nil and 'no value' or type(path)), 3) end w._path, w._interval = path, every == nil and 0 or number(every, 3, true) end, {
  _begin = function(w, l) if w._loop then return end w._attr = N.ev_stat(w._path) w._prev = w._attr w._at = l._now + w:_every() end,
  _every = function(w) return w._interval > 0 and math.max(w._interval, 0.1) or 5 end,
  getdata = function(w) local function copy(t) local r = {} for k, v in pairs(t or N.ev_stat('')) do r[k] = v end return r end return { path = w._path, interval = w._interval, attr = copy(w._attr), prev = copy(w._prev) } end })

function Loop:is_default() return self._default == true end
function Loop:iteration() return self._count end Loop.count = Loop.iteration
function Loop:depth() return self._depth end
function Loop:now() return self._real end
function Loop:update_now() now(self) return self._real end
function Loop:backend() return 2 end                                                                 -- EVBACKEND_POLL
function Loop:fork() end
function Loop:unloop() self._break = true end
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
      w._at = t + w:_every() local a, same = N.ev_stat(w._path), true for k, v in pairs(a) do if k ~= 'atime' and w._attr[k] ~= v then same = false end end
      if not same then w._prev, w._attr, w._pending, any = w._attr, a, M.STAT, true end
    end
  end
  return any or wait == 0 and not idle and block
end
local function call(l, w, bits)
  if w._over then w._over = nil drop(w) end
  local ok, e = xpcall(w._fn, debug.traceback, l, w, bits) if not ok then sys.log('CALLBACK FAILED: ' .. tostring(e)) end      -- lua-ev reports it and goes on; Stop passes through xpcall
end
function Loop:loop()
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
function M.object_count() local n = 0 for _ in pairs(objects) do n = n + 1 end return n end
return M
