-- Parts of std.lua that are read when a script first uses them: argchecker, make_print, table_deep, functor, dpopen, tasks, background programs. See compat.h.
local P, N, H = ...
local X = {}
local check, where, run, status = H.check, H.where, H.run, H.status

-- ---------- argchecker ----------
-- Argument order chosen from the number of parameters the original's functions take; only the error text was seen there.
local function kind(v, n) if n == 0 then return 'no value' end return type(v) end
X.argchecker = {
  bad_arg = function(n, name, fn, want, have, level) error(where(n, name, fn) .. ' (' .. tostring(want) .. (have ~= nil and ' expected, got ' .. tostring(have) or '') .. ')', level and level + 1 or 0) end,
  check_value = function(n, want, ...) return check(n, nil, nil, want, ...) end,
  check_value_ex = function(n, name, fn, want, ...) return check(n, name, fn, want, ...) end,
  opt_value = function(n, want, default, ...) if (...) == nil then return default end return check(n, nil, nil, 'opt.' .. want, ...) end,
  opt_value_ex = function(n, name, fn, want, default, ...) if (...) == nil then return default end return check(n, name, fn, 'opt.' .. want, ...) end,
}

-- ---------- json2: the original's second JSON module, which writes as NSJSONSerialization does ----------
do
  local null, encode, decode = json.null, json.encode, json.decode
  local ESC = { ['"'] = '\\"', ['\\'] = '\\\\', ['/'] = '\\/', ['\b'] = '\\b', ['\f'] = '\\f', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
  local function word(s) return '"' .. s:gsub('[%c"\\/]', function(c) return ESC[c] or c ~= '\127' and ('\\u%04x'):format(c:byte()) or c end) .. '"' end
  local function number(v)
    if math.type(v) == 'integer' then return ('%d'):format(v) end if v ~= v or v == math.huge or v == -math.huge then error('*** +[NSJSONSerialization dataWithJSONObject:options:error:]: Invalid number value (' .. (v ~= v and 'NaN' or 'infinite') .. ') in JSON write', 0) end
    if v == math.floor(v) and v > -1e18 and v < 1e18 then return ('%d'):format(math.tointeger(v)) end return ('%.17g'):format(v)
  end
  local function write(v, pad, depth)                                                                -- nil: a value JSON has no word for, it is left out
    local t = type(v) if v == null then return 'null' elseif t == 'boolean' then return tostring(v) elseif t == 'number' then return number(v) elseif t == 'string' then return word(v) elseif t ~= 'table' then return nil end
    if depth > 200 then error('json2.encode: nested too deeply', 0) end
    local list, inner, out = next(v) ~= nil or getmetatable(v) == json.array_mt, pad .. '  ', {} for k in pairs(v) do if math.type(k) ~= 'integer' then list = false break end end
    if list then for i = 1, #v do local s = v[i] ~= nil and write(v[i], inner, depth + 1) if s then out[#out + 1] = inner .. s end end return '[\n' .. table.concat(out, ',\n') .. '\n' .. pad .. ']' end
    for k, x in pairs(v) do local s = write(x, inner, depth + 1) if s then out[#out + 1] = inner .. word(k == true and '1' or k == false and '0' or tostring(k)) .. ' : ' .. s end end
    return '{\n' .. table.concat(out, ',\n') .. '\n' .. pad .. '}'
  end
  X.json2 = { _VERSION = '0.4', null = null, decode = function(...) local s = check(1, nil, 'json2.decode', 'string', ...) return decode(s) end,
    encode = function(v)
      local t = type(v) if v == nil or t == 'function' or t == 'thread' or t == 'userdata' and v ~= null then return nil, 'Error Domain=NSJSONSerializationErrorDomain Code=8 "unsupported lua types" UserInfo={NSLocalizedDescription=unsupported lua types}' end
      if t ~= 'table' then return nil, '*** +[NSJSONSerialization dataWithJSONObject:options:error:]: Invalid top-level type in JSON write' end
      local ok, s = pcall(write, v, '', 1) if ok then return s end return nil, s
    end }
end

-- ---------- make_print ----------
-- A new printer with a buffer of its own: p(...) adds a line, p.out() returns and empties it, p.limit(bytes) sets how much is kept.
function X.make_print()
  local buf, head, tail, size, cap = {}, 1, 0, 0, 1048576
  local function trim() while size > cap and head <= tail do size = size - #buf[head] buf[head] = nil head = head + 1 end end
  local o = {}
  function o.out() local s = table.concat(buf, '', head, tail) buf, head, tail, size = {}, 1, 0, 0 return s end
  function o.limit(n) if n ~= nil then cap = math.max(0, check(1, 'size', 'print.limit', 'integer', n)) trim() end return cap end
  return setmetatable(o, { __call = function(_, ...)
    local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end
    local line = table.concat(t, '\t', 1, t.n) .. '\n' if #line > cap then line = cap > 0 and line:sub(-cap) or '' end
    tail = tail + 1 buf[tail] = line size = size + #line trim()
  end })
end

-- ---------- table_deep ----------
X.table_deep = { deep_copy = table.deep_copy, deep_dump = table.deep_dump, deep_print = table.deep_print, load_string = table.load_string,
  dump_t = function(t, compact) return (table.deep_dump(t, compact and true or false):gsub('^return ', '')) end }

-- ---------- functor: callable objects and argument binding ----------
do
  local M, PH = {}, {}
  local function place(i) return setmetatable({ i }, PH) end
  M.argth = X.argchecker
  M.placeholders = function(n) local t = {} for i = 1, n or 9 do t[i] = place(i) end return table.unpack(t) end
  local F = {}
  F.__call = function(self, ...) return self.fn(...) end
  F.__name = 'functor' F.__tostring = function(self) return (tostring(self.fn):gsub('^function', 'functor')) end
  local function make(f)
    if type(f) ~= 'function' then local m = getmetatable(f) if getmetatable(f) == F then return f end if not (type(m) == 'table' and m.__call) then error(where(1, 'func', 'functor') .. ' (function expected, got ' .. type(f) .. ')', 0) end end
    return setmetatable({ fn = f }, F)
  end
  M.is = function(v) return getmetatable(v) == F end
  -- bind(f, a, _1, b): the call's arguments fill the placeholders, the unused ones follow.
  M.bind = function(f, ...)
    local bound = table.pack(...) if type(f) ~= 'function' then f = make(f) end
    return make(function(...)
      local call, args, used, n = table.pack(...), {}, 0, bound.n
      for i = 1, n do local b = bound[i] if getmetatable(b) == PH then args[i] = call[b[1]] if b[1] > used then used = b[1] end else args[i] = b end end
      for i = used + 1, call.n do n = n + 1 args[n] = call[i] end
      return f(table.unpack(args, 1, n))
    end)
  end
  function X.open_functor(t) return setmetatable(t, { __index = M, __newindex = function() error('functor is read-only', 2) end, __call = function(_, f) return make(f) end }) end
end
X.functor = functor                                                      -- the global table; its content comes with open_functor

-- ---------- programs in the background ----------
local function program(cmd, opts)                                        -- a shell command (string) or {program, argument, …} -> pid | nil, message, errno
  if type(cmd) == 'table' then local a = {} for i = 1, #cmd do a[i] = tostring(cmd[i]) end if #a == 0 then return nil, 'no program given' end return N.spawn(a[1], a, opts) end
  local sh = H.shell() if sh then return N.spawn(sh, { sh, '-c', cmd }, opts) end
  local a, plain = {}, not cmd:find('[^%w%s%./_%-=,:@%%%+]') if plain then for w in cmd:gmatch('%S+') do a[#a + 1] = w end end
  if plain and a[1] and N.which(a[1]) then return N.spawn(a[1], a, opts) end
  return nil, 'no shell on this device: only a program with plain arguments can run in the background'
end
function X.start_daemon(...) local c = check(1, 'command', 'start_daemon', 'string.table', ...) return program(c, { daemon = true }) end
function X.start_cmd_daemon(...) local c = check(1, 'command', 'start_cmd_daemon', 'string.table', ...) return program(c, { daemon = true }) end
function X.start_daemon_write(...)                                       -- (command, text for its standard input)
  local c, data = check(1, 'command', 'start_daemon_write', 'string.table', ...), check(2, 'data', 'start_daemon_write', 'string', select(2, ...))
  local r, w = N.pipe() if not r then return nil, w end local pid, e, n = program(c, { daemon = true, stdin = r }) N.close(r)
  if not pid then N.close(w) return nil, e, n end N.write(w, data) N.close(w) return pid
end
X.root_state = N.root_state                                              -- () -> { pid, uid, who, errno, step, reason, starts, calls }: the process that does what the app is refused
function X.root_start(...) local c = check(1, 'command', 'root_start', 'string.table', ...) return program(c, { daemon = true, root = true }) end
function X.kill_all_children(signal) return N.kill_children(signal) end
-- iOS lets no application fork. There the text runs in a new process of this program with an engine of its own, as root: it gets the arguments, not the script's variables.
local HOME_ENV <const> = { HOME = '/var/mobile', CFFIXED_USER_HOME = '/var/mobile' }
local function plain(v, seen) local t = type(v) if t ~= 'table' then return t ~= 'function' and t ~= 'thread' and t ~= 'userdata' end if seen[v] then return false end seen[v] = true for k, x in next, v do if not plain(k, seen) or not plain(x, seen) then return false end end seen[v] = nil return true end
local function engine(code, ...)
  local a, exe = table.pack(...), N.exe_path() local n = a.n a.n = nil if not plain(a, {}) then return nil, 'fork_dostring: a function, an object or a cycle cannot be given to another process', 22 end
  local text = ('return assert(load(%q, "=fork"))(table.unpack(%s, 1, %d))'):format(code, X.table_deep.dump_t(a, true), n)
  local env = {} for _, l in ipairs(N.environ()) do local k, v = l:match('^([^=]*)=(.*)$') if k then env[k] = v end end for k, v in next, HOME_ENV do env[k] = v end
  local r, w = N.pipe() if not r then return nil, w end local log = N.open((XXT_LOG_PATH or '') .. '/engine.log', 'a')
  local pid, e, c = N.spawn(exe, { exe, '--engine', '-' }, { daemon = true, root = true, stdin = r, stdout = log, stderr = log, env = env }) N.close(r) if log then N.close(log) end
  if not pid then N.close(w) return nil, e, c end N.write(w, text) N.close(w) return pid
end
function X.fork_dostring(...)                                            -- runs the text in a child process; the child sees a copy of the script's data and must not use screen, touch or other app functions
  local code = check(1, 'code', 'fork_dostring', 'string', ...) local f, e = load(code, '=fork') if not f then return nil, e end
  local pid, why, n = N.fork() if not pid then if n ~= 1 then return nil, why, n end return engine(code, select(2, ...)) end if pid ~= 0 then return pid end
  local ok, err = pcall(f, select(2, ...)) if not ok then io.stderr:write(tostring(err), '\n') end return N.leave_child(ok and 0 or 1)
end
function X.run_with_mobile_sync(...)                                     -- a function or a command without root: files and programs with the rights of "mobile"
  local f = check(1, 'func', 'run_with_mobile_sync', 'function.string', ...) if type(f) == 'string' then local cmd = f f = function() return os.execute(cmd) end end
  local before <const> = N.as_mobile(true) local back <close> = setmetatable({}, { __close = function() N.as_mobile(before) end }) local r = table.pack(f(select(2, ...))) return table.unpack(r, 1, r.n)
end
function X.maxline_pcall(...)                                            -- (lines, f, …): pcall that fails after `lines` lines
  local max, f = check(1, 'max_line', 'maxline_pcall', 'integer', ...), check(2, 'func', 'maxline_pcall', 'function', select(2, ...))
  local fn, mask, count = debug.gethook() local n = 0
  debug.sethook(function() n = n + 1 if n > max then debug.sethook() error(('too many line (max %d)'):format(max), 2) end end, 'l')
  local r = table.pack(pcall(f, select(3, ...)))
  if fn then debug.sethook(fn, mask, count) else debug.sethook() end
  return table.unpack(r, 1, r.n)
end
local function never(why) return function() return false, why end end

-- ---------- jobs: programs that go on without the application and come back when they end (iOS/RootJobs.c) ----------
-- launchd takes jobs from system programs only, so a small root process of ours keeps each of them, until launch_remove or a restart of the device. Assumed: the original's functions are C without
-- documentation; a description is accepted with launchd's own keys or the short ones of docs/ROOT-SYSTEM.md, as a table, as the path of a property list, or as (label, program, argument, …).
local function lost(fn, e) return false, fn .. ': ' .. tostring(e) end
-- Any text can name a job; its files are named by this form of it (the same in iOS/Daemons.swift).
local function key(label) local s = label:gsub('[^%w%._%-]', function(c) return ('%%%02X'):format(c:byte()) end):gsub('^%.', '%%2E') if #s > 200 or s == '' then s = 'sha.' .. utils.sha256(label) end return s end
local NOT = { 'StartInterval', 'StartCalendarInterval', 'WatchPaths', 'QueueDirectories', 'StartOnMount', 'Sockets', 'MachServices', 'LaunchEvents', 'inetdCompatibility', 'RootDirectory' }
local function submit(fn, t)
  for _, k in ipairs(NOT) do if t[k] ~= nil then return lost(fn, k .. ' is not supported') end end
  local label, argv, program = t.label or t.Label, t.argv or t.ProgramArguments, t.program or t.Program
  if type(argv) ~= 'table' then argv = {} end local list = {} for i = 1, #argv do list[i] = tostring(argv[i]) end if program ~= nil then list[1] = tostring(program) end
  if type(label) ~= 'string' or #list == 0 then return lost(fn, 'Label and ProgramArguments expected') end
  local user = t.UserName if user ~= nil and user ~= 'root' then return lost(fn, 'UserName: only "root"') end
  if list[1] ~= '@self' then local p, e = N.which(list[1]) if not p then return lost(fn, list[1] .. ': ' .. e) end list[1] = p end
  local keep = t.keep if keep == nil then keep = t.KeepAlive end
  if type(keep) == 'table' then if keep.SuccessfulExit == false then keep = 'failure' else return lost(fn, 'KeepAlive: only true, false or { SuccessfulExit = false }') end end
  if keep == nil or keep == true then keep = 'always' elseif keep == false then keep = 'never' end
  local env = {} for k, v in next, t.env or t.EnvironmentVariables or {} do env[tostring(k)] = tostring(v) end
  local r, e = P.root('job_submit', { label = key(label), argv = list, keep = keep, cwd = t.cwd or t.WorkingDirectory, stdout = t.stdout or t.StandardOutPath, stderr = t.stderr or t.StandardErrorPath, throttle = t.throttle or t.ThrottleInterval, replace = t.replace == true, env = next(env) and env or nil })
  if r then return true, r.pid end return lost(fn, e)
end
function X.launch_submit(...)
  local v = check(1, 'job', 'launch_submit', 'string.table', ...) if type(v) == 'table' then return submit('launch_submit', v) end
  if select('#', ...) == 1 then local t, e = plist.read(v) if type(t) ~= 'table' then return lost('launch_submit', e or v .. ': no job description') end return submit('launch_submit', t) end
  local argv = select(2, ...) if type(argv) ~= 'table' then argv = { select(2, ...) } end return submit('launch_submit', { label = v, argv = argv })
end
function X.launch_remove(...) local ok, e = P.root('job_remove', { label = key(check(1, 'label', 'launch_remove', 'string', ...)) }) if ok then return true end return lost('launch_remove', e) end
function X.launch_list(...)                                              -- ([label]) -> { { label, supervisor, pid, starts, status, keep, argv }, … }
  local label = check(1, 'label', 'launch_list', 'opt.string', (...)) local t, e = P.root('job_list', { label = label and key(label) }) if not t then return nil, 'launch_list: ' .. e end
  for _, j in ipairs(t.jobs) do j.label = label or tostring(j.label):gsub('%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end) end return t.jobs
end
local function daemon_of(fn, ...)                                        -- a file, or a name in the folder "daemons" -> job name, complete path
  local p = check(1, 'path', fn, 'string', ...) if p:sub(1, 1) ~= '/' then p = (XXT_DAEMONS_PATH or '') .. '/' .. p end if lfs.attributes(p, 'mode') == nil and lfs.attributes(p .. '.lua', 'mode') then p = p .. '.lua' end
  p = sys.realpath(p) or p local label = 'lua.' .. p:gsub('^/private', ''):gsub('^/', '') return label, p
end
function X.launch_start_lua_daemon(...)                                  -- the script runs as root in an engine of its own, without this application; started again when it ends with an error
  local label, p = daemon_of('launch_start_lua_daemon', ...) if lfs.attributes(p, 'mode') ~= 'file' then return lost('launch_start_lua_daemon', p .. ': no such file') end
  local log = XXT_LOG_PATH and (sys.realpath(XXT_LOG_PATH) or XXT_LOG_PATH) .. '/daemon-' .. p:match('[^/]*$'):gsub('%.lua$', '') .. '.log'
  return submit('launch_start_lua_daemon', { label = label, argv = { '@self', '--engine', p }, env = HOME_ENV, keep = 'failure', stdout = log, stderr = log })
end
function X.launch_stop_lua_daemon(...) local label = daemon_of('launch_stop_lua_daemon', ...) local ok, e = P.root('job_remove', { label = key(label) }) if ok then return true end return lost('launch_stop_lua_daemon', e) end
function X.root_system(...) return P.root(check(1, 'op', 'root_system', 'string', ...), check(2, 'spec', 'root_system', 'opt.table', (select(2, ...)))) end      -- docs/ROOT-SYSTEM.md
X.xxtouch_restart, X.xxtouch_start_watcher = never('XtouchPR has no separate service to restart'), never('XtouchPR has no watcher program')
function X.xxtouch_ping() return true end                                -- the engine that answers is the service
function X.fix_xxt_dirs_permissions()                                    -- the app's own folders become readable and writable for their owner again
  local bad for _, d in ipairs { XXT_HOME_PATH, XXT_LUA_PATH, XXT_SCRIPTS_PATH, XXT_RES_PATH, XXT_LOG_PATH, XXT_LIB_PATH, XXT_CACHES_PATH, XXT_MODELS_PATH } do
    if d and lfs.attributes(d, 'mode') == 'directory' and not (N.access(d, 6) and N.access(d, 1)) then local ok, e = sys.lchmod(d, 493) if not ok then bad = bad or d .. ': ' .. tostring(e) end end
    if d and lfs.attributes(d, 'uid') == 0 then local ok, e = sys.lchown(d, 501, 501) if not ok then bad = bad or d .. ': ' .. tostring(e) end end end      -- made by a script that ran as root
  if bad then return false, bad end return true
end

-- ---------- dpopen: two-way programs ----------
do
  local D = {} D.__index = D D.__name = 'dpopen'
  function D.__gc(p) if p.r then N.close(p.r) p.r = nil end if p.w then N.close(p.w) p.w = nil end end
  D.__close = D.__gc
  function D.__tostring(p) return p.r and ('dpopen (pid %d)'):format(p.pid) or 'dpopen (closed)' end
  local function own(p, fn) if getmetatable(p) ~= D then error(("bad argument #1 to '%s' (dpopen expected, got %s)"):format(fn, p == nil and 'no value' or type(p)), 3) end return p end
  local M = {}
  local function open(cmd, daemon)
    local ir, iw = N.pipe() if not ir then return nil, iw end local r, w = N.pipe() if not r then N.close(ir) N.close(iw) return nil, w end
    local pid, e, c = program(cmd, { stdin = ir, stdout = w, stderr = 2, daemon = daemon }) N.close(ir) N.close(w)
    if not pid then N.close(iw) N.close(r) return nil, e, c end
    return setmetatable({ pid = pid, r = r, w = iw, buf = '' }, D)
  end
  function M.open(...) return open(check(1, 'command', 'dpopen.open', 'string.table', ...)) end
  function M.start(...) return open(check(1, 'command', 'dpopen.start', 'string.table', ...), true) end
  function M.isdpopen(p) return getmetatable(p) == D end
  function M.getpid(p) return own(p, 'getpid').pid end
  function M.getfd(p) own(p, 'getfd') return p.r, p.w end
  function M.setnonblock(p, on) own(p, 'setnonblock') p.quick = on ~= false return true end
  function M.wclose(p) own(p, 'wclose') if p.w then N.close(p.w) p.w = nil end return true end
  function M.close(p) own(p, 'close') if not p.r then return nil, 'closed' end D.__gc(p) return status(N.wait(p.pid)) end
  function M.async_run_write(...) local c, data = check(1, 'command', 'dpopen.async_run_write', 'string.table', ...), check(2, 'data', 'dpopen.async_run_write', 'string', select(2, ...)) return X.start_daemon_write(c, data) end
  local function fill(p) if p.eof or not p.r then return false end local s, e = N.read(p.r, p.quick and 0 or -1) if not s then return nil, e end if s == '' then p.eof = true return false end p.buf = p.buf .. s return true end
  -- p:read("a" | "l" | "L" | n), p:write(…), p:lines(), as a file.
  function D.read(p, how)
    how = type(how) == 'string' and how:gsub('^%*', ''):sub(1, 1) or how or 'l'
    while true do
      local cut
      if type(how) == 'number' then if #p.buf >= how or p.eof then cut = math.min(#p.buf, how) end
      elseif how == 'a' then if p.eof then cut = #p.buf end
      else local i = p.buf:find('\n', 1, true) if i then local s = p.buf:sub(1, how == 'L' and i or i - 1) p.buf = p.buf:sub(i + 1) return s end if p.eof then cut = #p.buf end end
      if cut then if cut == 0 and how ~= 'a' then return nil end local s = p.buf:sub(1, cut) p.buf = p.buf:sub(cut + 1) return s end
      if fill(p) == nil then if how == 'a' or type(how) == 'number' then local s = p.buf p.buf = '' return s ~= '' and s or nil end return nil end
    end
  end
  function D.write(p, ...) if not p.w then return nil, 'closed' end for i = 1, select('#', ...) do local ok, e, c = N.write(p.w, tostring((select(i, ...)))) if not ok then return nil, e, c end end return p end
  function D.lines(p, how) return function() return p:read(how) end end
  for _, n in ipairs { 'close', 'wclose', 'getpid', 'getfd', 'setnonblock' } do D[n] = M[n] end
  function X.open_dpopen(t) for k, v in next, M do t[k] = v end return t end
end

-- ---------- sys.task (documented) ----------
do
  local SIG = { interrupt = 2, terminate = 15 }
  local Pipe = {} Pipe.__index = Pipe Pipe.__name = 'pipe'
  local function pipe() local r, w = N.pipe() if not r then error(w, 3) end return setmetatable({ r = r, w = w }, Pipe) end
  local function shut(p, k) if not p[k] then return false, 'closed' end local fd = p[k] p[k] = nil return N.close(fd) end
  function Pipe.wclose(p) return shut(p, 'w') end function Pipe.rclose(p) return shut(p, 'r') end
  function Pipe.read(p)                                                  -- what is ready now
    local t = p.kept or {} p.kept = nil if not p.r then if #t == 0 then return nil, 'closed' end return table.concat(t) end
    while true do local s = N.read(p.r, 0) if not s or s == '' then break end t[#t + 1] = s end return table.concat(t)
  end
  function Pipe.write(p, s) if not p.w then return nil, 'closed' end local ok, e = N.write(p.w, check(1, 'data', 'pipe:write', 'string', s)) if not ok then return nil, e end return true end
  function Pipe.__gc(p) if p.r then N.close(p.r) end if p.w then N.close(p.w) end p.r, p.w = nil, nil end
  local T = {} T.__index = T T.__name = 'task'
  local function new(path, argv) return setmetatable({ path = path, argv = argv, io = {}, own = {} }, T) end
  function X.task(...) local path, argv = check(1, 'path', 'sys.task', 'string', ...), {} for i = 1, select('#', ...) do argv[i] = check(i, 'arg', 'sys.task', 'string', (select(i, ...))) end return new(path, argv) end
  function X.task0(...)                                                  -- as sys.task, the second argument is the name the program sees as argv[0]
    local path, argv = check(1, 'path', 'sys.task0', 'string', ...), {} for i = 2, select('#', ...) do argv[i - 1] = check(i, 'arg', 'sys.task0', 'string', (select(i, ...))) end if #argv == 0 then argv[1] = path end return new(path, argv)
  end
  local function idle(t) if t.started then error('task has already been launched', 3) end end
  for i, s in ipairs { 'stdin', 'stdout', 'stderr' } do
    T['set_' .. s] = function(t, v) idle(t) if getmetatable(v) == Pipe then v.given = true else v = check(1, 'stream', 'task:set_' .. s, 'string', v) end t.io[s] = v end
    T[s] = function(t) local v = t.io[s] if v == nil then v = pipe() t.io[s] = v end if type(v) == 'table' then v.asked = true end return v end      -- a stream nobody has set is a pipe
  end
  function T.set_work_dir(t, d) idle(t) t.cwd = check(1, 'dir', 'task:set_work_dir', 'string', d) end
  function T.work_dir(t) return t.cwd or lfs.currentdir() end
  function T.set_env(t, e) idle(t) t.envs = check(1, 'env', 'task:set_env', 'table', e) end
  function T.env(t) if t.envs then return t.envs end local o = {} for _, l in ipairs(N.environ()) do local k, v = l:match('^([^=]*)=(.*)$') if k then o[k] = v end end return o end
  function T.launch(t)
    idle(t) local fds, tmp = {}, {}
    for i, s in ipairs { 'stdin', 'stdout', 'stderr' } do
      local v = t.io[s] if v == nil then v = pipe() t.io[s] = v end
      if v == 'std' then fds[s] = i - 1 elseif type(v) == 'table' then fds[s] = i == 1 and v.r or v.w if not fds[s] then error(s .. ': the pipe is closed', 2) end
      elseif v ~= '/dev/null' then local fd, e = N.open(v, i == 1 and 'r' or 'w') if not fd then for _, f in ipairs(tmp) do N.close(f) end error(v .. ': ' .. e, 2) end fds[s] = fd tmp[#tmp + 1] = fd end
    end
    local pid, e = N.spawn(t.path, t.argv, { stdin = fds.stdin, stdout = fds.stdout, stderr = fds.stderr, cwd = t.cwd, env = t.envs }) for _, f in ipairs(tmp) do N.close(f) end
    if not pid then error(t.path .. ': ' .. e, 2) end
    t.started, t.id = true, pid
    -- The child has its own ends now: ours are closed so that the reader sees the end of the data.
    if type(t.io.stdin) == 'table' then t.io.stdin:rclose() end for _, s in ipairs { 'stdout', 'stderr' } do if type(t.io[s]) == 'table' then t.io[s]:wclose() end end
  end
  local function poll(t, nohang) if t.how or not t.started then return end local how, code = N.wait(t.id, nohang) if how then t.how, t.code = how, code end end
  -- While waiting, the output of the program is kept for :read(): a program that writes more than a pipe holds would never end. Input the script never asked for ends.
  function T.wait_until_exit(t)
    if not t.started then error('task not launched', 2) end local from = {}
    local i = t.io.stdin if type(i) == 'table' and not i.asked and not i.given and i.w then i:wclose() end
    for _, s in ipairs { 'stdout', 'stderr' } do local p = t.io[s] if type(p) == 'table' and p.r and not p.given then from[#from + 1] = p end end
    while #from > 0 do
      poll(t, true) if t.how then return end
      for k = #from, 1, -1 do local p = from[k] local s = N.read(p.r, k == 1 and 0.02 or 0) if s == '' then table.remove(from, k) elseif s then p.kept = p.kept or {} p.kept[#p.kept + 1] = s end end
    end
    poll(t)
  end
  function T.pid(t) return t.id or 0 end
  function T.is_running(t) poll(t, true) return t.started == true and t.how == nil end
  for n, s in next, SIG do T[n] = function(t) if not t:is_running() then return false end return N.kill_group(t.id, s) == true end end
  function T.kill(t) if not t:is_running() then return false end return N.kill_group(t.id, 9, true) == true end
  function T.termination_status(t) poll(t, true) if not t.how then return nil, t.started and 'task still running' or 'task not launched' end return t.code end
  function T.termination_reason(t) poll(t, true) if not t.how then return nil, t.started and 'task still running' or 'task not launched' end return t.how == 'exit' and 'exit' or 'uncaughtSignal' end
  function T.__gc(t) if t.started and not t.how then pcall(N.kill_group, t.id, 9, true) end end
end

-- ---------- minirsa: RSA with PKCS#1 v1.5 padding ----------
-- (data, key) with the key as PEM or DER, PKCS#1 or PKCS#8/SPKI. The argument order in the original could not be compared.
do
  local M, OID = {}, { md5 = '3020300c06082a864886f70d020505000410', sha1 = '3021300906052b0e03021a05000414', sha256 = '3031300d060960864801650304020105000420', sha512 = '3051300d060960864801650304020305000440' }
  local function item(s, i)                                              -- one DER element: tag, content, next position
    local tag, n = s:byte(i, i + 1) if not n then error('truncated', 0) end i = i + 2
    if n > 127 then local k = n - 128 if k < 1 or k > 4 or #s < i + k - 1 then error('length', 0) end n = string.unpack('>I' .. k, s, i) i = i + k end
    if #s < i + n - 1 then error('truncated', 0) end return tag, s:sub(i, i + n - 1), i + n
  end
  local function seq(s) local t, v = item(s, 1) if t ~= 0x30 then error('sequence', 0) end local o, i = {}, 1 while i <= #v do local g, c g, c, i = item(v, i) o[#o + 1] = { g, c } end return o end
  local function read(key, private)
    local body = key:match('%-%-%-%-%-BEGIN [%w ]+%-%-%-%-%-(.-)%-%-%-%-%-END') if body then if body:find('Proc-Type', 1, true) then error('encrypted key', 0) end key = utils.base64_decode((body:gsub('%s', ''))) end
    local t = seq(key)
    if t[1][1] == 0x30 and t[2] and t[2][1] == 3 then t = seq(t[2][2]:sub(2)) elseif t[2] and t[2][1] == 0x30 and t[3] then t = seq(t[3][2]) end      -- SPKI, PKCS#8
    if #t >= 6 then return { n = t[2][2], e = t[3][2], d = t[4][2] } end
    if private or #t < 2 or t[1][1] ~= 2 then error(private and 'not a private key' or 'not a key', 0) end return { n = t[1][2], e = t[2][2] }
  end
  local function key_of(fn, key, private) local ok, k = pcall(read, check(2, 'key', 'minirsa.' .. fn, 'string', key), private) if not ok then return nil, 'invalid key: ' .. tostring(k) end k.n = k.n:gsub('^%z+', '') return k end
  local function pad(kind, data, size)
    if #data > size - 11 then return nil, 'data too large for key size' end
    local fill = kind == 1 and ('\255'):rep(size - 3 - #data) or (utils.random_bytes(size - 3 - #data):gsub('%z', '\1')) return '\0' .. string.char(kind) .. fill .. '\0' .. data
  end
  local function unpad(kind, s) local v = kind == 1 and s:match('^%z\1\255\255\255\255\255\255\255\255\255*%z(.*)$') or kind == 2 and #s > 10 and s:match('^%z\2[^%z][^%z][^%z][^%z][^%z][^%z][^%z][^%z][^%z]*%z(.*)$') if not v then return nil, 'padding check failed' end return v end
  local function crypt(fn, private, kind, open) return function(data, key)
    data = check(1, 'data', 'minirsa.' .. fn, 'string', data) local k, e = key_of(fn, key, private) if not k then return nil, e end
    if not open then data, e = pad(kind, data, #k.n) if not data then return nil, e end elseif #data ~= #k.n then return nil, 'data length does not match the key' end
    local r, why = N.rsa_power(data, private and k.d or k.e, k.n) if not r or not open then return r, why end return unpad(kind, r)
  end end
  M.public_encrypt, M.private_decrypt = crypt('public_encrypt', false, 2), crypt('private_decrypt', true, 2, true)
  M.private_encrypt, M.public_decrypt = crypt('private_encrypt', true, 1), crypt('public_decrypt', false, 1, true)
  local function info(data, hash) hash = tostring(hash or 'sha256'):lower():gsub('%-', '') if not OID[hash] then error('minirsa: unknown digest ' .. hash, 3) end return utils.hex_decode(OID[hash]) .. utils.hex_decode(utils[hash](data)) end
  function M.private_sign(data, key, hash) return M.private_encrypt(info(check(1, 'data', 'minirsa.private_sign', 'string', data), hash), key) end      -- hash: "sha256" (default), "sha1", "sha512", "md5"
  function M.public_verify(data, signature, key, hash)
    local want = info(check(1, 'data', 'minirsa.public_verify', 'string', data), hash) local have, e = M.public_decrypt(check(2, 'signature', 'minirsa.public_verify', 'string', signature), key) if not have then return false, e end return have == want
  end
  X.minirsa = M
end

-- ---------- sys.killall_except_self(signal [, name, …]) ----------
function X.killall_except_self(...)                                      -- without names: every process but the script's own (the app and its root helper) and those of the system itself, as kill(-1) does
  local signal = check(1, 'signal', 'sys.killall_except_self', 'integer', ...) if select('#', ...) > 1 then return sys.killall(signal, select(2, ...)) end
  local all, e = app.all_procs() if not all then return false, e end local own, helper, ok, why = sys.getpid(), N.root_state().pid, true, nil
  for _, p in ipairs(all) do if p.pid > 1 and p.pid ~= own and p.pid ~= helper then local done, err = sys.kill(p.pid, signal) if not done then ok, why = false, err end end end return ok, why
end
return X
