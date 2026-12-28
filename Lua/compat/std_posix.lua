-- require 'posix' and its submodules: luaposix 36.3 with the calls that would end, replace or stop the whole app changed to act on the script. See compat.h.
local P, N, exit = ...
local real = {}                                                          -- upstream functions still needed
local function ok0(a, e, c) if a then return 0 end return nil, e, c end
local function arg(i, v, t, fn) if type(v) ~= t then error(("bad argument #%d to '%s' (%s expected, got %s)"):format(i, fn, t, v == nil and 'no value' or type(v)), 3) end return v end
-- Arguments the C function refuses: its own words, with the name and the line of the script's call instead of the ones of the function around it.
local function refuse(raw, fn, ...) local _, e = pcall(raw, ...) error((tostring(e):gsub("to '[^']*'", "to '" .. fn .. "'", 1)), 3) end
-- Runs a program in place of the script: its input and output are the app's, and the script ends with it. env ({ name = value }): for execve of unix.lua, not in luaposix.
local function replace(fn, raw) return function(...)
  local path, argt, env = ... if path == nil and select('#', ...) > 0 then error(("bad argument #1 to '%s' (string expected, got nil)"):format(fn), 2) end
  arg(1, path, 'string', fn) arg(2, argt, 'table', fn)
  if N.forked() then return raw(path, argt) end
  local a = { argt[0] or path } for i = 1, #argt do a[i + 1] = tostring(argt[i]) end
  local pid, e, c = N.spawn(fn == 'exec' and not path:find('/', 1, true) and './' .. path or path, a, { stdin = 0, stdout = 1, stderr = 2, env = env })
  if not pid then return nil, path .. ': ' .. e, c end
  N.wait(pid) return exit(true)
end end
local PATCH = {
  ['posix.unistd'] = function(m)
    real._exit = m._exit
    for _, k in ipairs { 'getuid', 'geteuid', 'getgid', 'getegid' } do local own = m[k] m[k] = function() return N.shell_uid() == 0 and 0 or own() end end              -- the same as sys.getuid: root where the helper works
    m._exit = N.checked('i', function(n) n = math.tointeger(n) if N.forked() then return real._exit(n) end return exit(n) end)
    m.exec, m.execp, m.fork = replace('exec', m.exec), replace('execp', m.execp), N.fork
    m.alarm = N.checked('i', N.alarm)
    m.chdir = function(p) arg(1, p, 'string', 'chdir') local ok, e = P.chdir(p) if ok then return 0 end local _, c = require('posix.errno').errno() return nil, p .. ': ' .. tostring(e), c end
  end,
  ['posix.stdlib'] = function(m)
    m.abort = function() if N.forked() then return N.leave_child(134) end return exit(false) end
    m.setenv = function(k, v, over) arg(1, k, 'string', 'setenv') if v ~= nil then v = tostring(v) end return ok0(N.setenv(k, v, over)) end
  end,
  ['posix.signal'] = function(m)
    m.kill = N.checked('io', function(p, s) return ok0(N.kill(math.tointeger(p), s)) end)
    m.killpg = N.checked('io', function(p, s) p = math.tointeger(p) return ok0(N.kill(p == 0 and 0 or -p, s)) end)
    m.raise = N.checked('i', function(s) return N.raise(math.tointeger(s)) and 0 or -1 end)               -- luaposix gives the bare -1
    m.signal = N.checked('iho', N.signal)
  end,
  ['posix.fcntl'] = function(m)
    local raw = m.fcntl
    m.fcntl = function(...) local fd, cmd, a = ... if not math.tointeger(fd) or not math.tointeger(cmd) then refuse(raw, 'fcntl', ...) end if cmd == m.F_SETLKW and type(a) == 'table' then return N.posix_lock(fd, cmd, a) end if a == nil then return raw(fd, cmd) end return raw(fd, cmd, a) end
  end,
  ['posix.sys.stat'] = function(m) local raw = m.umask m.umask = function(...) N.keep_umask() return raw(...) end end,
  ['posix.sys.resource'] = function(m) local raw = m.setrlimit m.setrlimit = function(...) local r, t = ... if not math.tointeger(r) or type(t) ~= 'table' or not math.tointeger(t.rlim_cur) or not math.tointeger(t.rlim_max) then refuse(raw, 'setrlimit', ...) end if math.tointeger(r) then N.keep_limit(r) end return raw(r, t) end end,
}
for _, n in ipairs { 'ctype', 'dirent', 'errno', 'fcntl', 'fnmatch', 'glob', 'grp', 'libgen', 'poll', 'pwd', 'sched', 'signal', 'stdio', 'stdlib', 'sys.msg', 'sys.resource', 'sys.socket', 'sys.stat', 'sys.statvfs', 'sys.time', 'sys.times', 'sys.utsname', 'sys.wait', 'syslog', 'termio', 'time', 'unistd', 'utime' } do
  local name = 'posix.' .. n package.preload[name] = function() local m = N[name]() if PATCH[name] then PATCH[name](m) end
    if type(m) == 'table' and type(m.version) == 'string' then m.version = (m.version:gsub('for Lua 5%.%d', 'for ' .. _VERSION, 1)) end return m end      -- the version of Lua that scripts see, as posix.version says it
end
for _, n in ipairs { '_base', '_bitwise', '_strict', 'compat', 'deprecated', 'sys', 'util' } do package.preload['posix.' .. n] = function(...) return N.luaposix('posix.' .. n)(...) end end
package.preload['posix.version'] = function() return 'posix for ' .. _VERSION .. ' / luaposix 36.3' end

return function()
  local M = N.luaposix('posix')('posix')
  -- Programs start without fork; only a Lua function as the task needs a real child.
  local spawn, popen, pipeline, pclose = M.spawn, M.popen, M.popen_pipeline, M.pclose
  local function start(task, fds) local a = {} for i = 1, #task do a[i] = tostring(task[i]) end if #a == 0 then error('no program given', 3) end return N.spawn(a[1], a, fds) end
  local function wait(pid) return N.wait(pid) end                         -- "exited"/"killed" as luaposix words them
  local WORD = { exit = 'exited', signal = 'killed' }
  M.spawn = function(task, ...)
    if type(task) == 'function' then return spawn(function(...) local n = task(...) io.stdout:flush() require('posix.unistd')._exit(math.tointeger(n) or n == true and 0 or n and 1 or 0) end, ...) end      -- its answer is the exit code
    if type(task) ~= 'table' then return spawn(task, ...) end
    local pid, _, c = start(task, { stdin = 0, stdout = 1, stderr = 2 }) if not pid then return c or 127, 'exited' end                 -- luaposix: the number of the error is the exit code
    local how, code = wait(pid) return code, WORD[how] or how
  end
  M.popen = function(task, mode, pipe_fn)
    if type(task) ~= 'table' or pipe_fn then return popen(task, mode, pipe_fn) end
    if mode ~= 'r' and mode ~= 'w' then error 'invalid mode' end
    local r, w = N.pipe() if not r then error 'error opening pipe' end
    local mine, its = mode == 'r' and r or w, mode == 'r' and w or r
    local pid, e = start(task, mode == 'r' and { stdin = 0, stdout = its, stderr = 2 } or { stdin = its, stdout = 1, stderr = 2 })
    N.close(its) if not pid then N.close(mine) error('error starting ' .. tostring(task[1]) .. ': ' .. e) end
    return { pids = { pid }, fd = mine }
  end
  M.popen_pipeline = function(tasks, mode, pipe_fn)
    local plain = not pipe_fn for _, t in ipairs(tasks) do if type(t) ~= 'table' then plain = false end end
    if not plain then return pipeline(tasks, mode, pipe_fn) end
    if mode ~= 'r' and mode ~= 'w' then error 'invalid mode' end
    local pids, input, keep = {}, 0, nil
    if mode == 'w' then input, keep = N.pipe() end
    for i, t in ipairs(tasks) do
      local out, r = 1, nil if i < #tasks or mode == 'r' then r, out = N.pipe() end
      local pid, e = start(t, { stdin = input, stdout = out, stderr = 2 })
      if input ~= 0 then N.close(input) end if out ~= 1 then N.close(out) end
      if not pid then if r then N.close(r) end if keep then N.close(keep) end error('error starting ' .. tostring(t[1]) .. ': ' .. e) end
      pids[i], input = pid, r or 0
    end
    return { pids = pids, fd = mode == 'r' and input or keep }
  end
  M.pclose = function(p)
    if type(p) ~= 'table' then return pclose(p) end
    N.close(p.fd) local how, code for _, pid in ipairs(p.pids) do how, code = wait(pid) end return WORD[how] or how, code
  end
  return M
end
