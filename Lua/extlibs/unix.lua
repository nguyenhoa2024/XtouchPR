-- require('unix'): lunix itself (third_party/lunix, built by lunix.c). Here only what has to act on the script instead of the whole app: the posix modules (Lua/compat/std_posix.lua) do it for luaposix too.
local _, X = ...
local M, forked, check = X.unix()                                         -- check: the arguments are read as lunix reads them
local U, S = require 'posix.unistd', require 'posix.signal'
local msleep, getenv = sys.msleep, os.getenv

local function int(v, i, fn, lo, hi)
  local n = math.tointeger(v) if not n or n < (lo or math.mininteger) or n > (hi or math.maxinteger) then error(('bad argument #%d to \'%s\' (%s)'):format(i, fn, n and 'out of range' or 'integer expected, got ' .. (v == nil and 'no value' or type(v))), 3) end return n
end
M.sleep = check('u', function(n) msleep(n * 1000) return 0 end)                       -- seconds left: always 0. Stop raises an error, other tasks go on meanwhile
function M.getprogname() return 'XtouchPR' end
M.getenv = check('s', function(name) local v = getenv(tostring(name)) if v then return v end end)
for _, n in ipairs { 'getuid', 'geteuid', 'getgid', 'getegid' } do M[n] = U[n] end                      -- 0 where the root helper works, as sys.getuid
-- Upstream would divide by zero for 0, and never end for a negative length.
M.arc4random_buf = check('i', function(n)
  local t = {} n = int(n, 1, 'arc4random_buf', 0, 64 << 20)
  while n > 0 do local k = math.min(n, 1 << 20) t[#t + 1], n = X.random(k), n - k end
  return table.concat(t)
end)
local uniform = M.arc4random_uniform
function M.arc4random_uniform(n) if n == nil then return uniform() end n = int(n, 1, 'arc4random_uniform', 0) return n < 2 and 0 or uniform(n) end

-- Processes. In a child of fork (Linux; iOS refuses it) the functions of the library are the right ones.
M.fork, M.alarm = U.fork, check('u', function(n) return U.alarm(n) end)
local function leave(c) return U._exit((c == nil or c == true) and 0 or c == false and 1 or math.tointeger(c)) end
M.exit, M._exit = check('x', leave), check('x', leave)
M.kill = check('ii', function(p, s) local ok, e, c = S.kill(math.tointeger(p), math.tointeger(s)) if ok then return true end return false, e, c end)
local held = { [M.SIGSTOP] = true, [M.SIGTSTP] = true, [M.SIGTTIN] = true, [M.SIGTTOU] = true }        -- refused: they would freeze the whole app
M.raise = check('i', function(s) s = math.tointeger(s) if S.raise(s) == 0 then return true end local c = held[s] and M.ENOTSUP or M.EINVAL return false, M.strerror(c), c end)
-- The program runs in place of the script, which ends with it. lunix takes argv with the program's name first, luaposix keeps that in [0].
local function exec(name, kinds, f, args)
  local raw = M[name]
  M[name] = check(kinds, function(path, ...)
    if forked() then return raw(path, ...) end
    if path == '' then return false, M.strerror(M.ENOENT), M.ENOENT end
    local t, env = args(...) local a = { [0] = tostring(t[1] or path) } for i = 2, #t do a[i - 1] = tostring(t[i]) end
    local _, _, c = f(tostring(path), a, env) return false, M.strerror(c), c
  end)
end
local function listed(...) return { ... } end
local function given(t) return t or {} end
exec('execl', 's*', U.exec, listed) exec('execlp', 's*', U.execp, listed) exec('execvp', 'st', U.execp, given)
exec('execve', 'stt', U.exec, function(t, env) local e = {} for _, s in ipairs(env or {}) do local k, v = tostring(s):match('^([^=]+)=(.*)$') if k then e[k] = v end end return t or {}, e end)

-- raw_readlink, raw_symlink: the original has them since 1.3.8-20261225 (observed 2026-12-25: true, or false / nil with the message and the number; a message without a line). Here they are
-- readlink and symlink under names of their own.
local readlink, symlink = M.readlink, M.symlink
local function path(fn, i, n, v) if type(v) ~= 'string' and type(v) ~= 'number' then error(("bad argument #%d to 'unix.%s' (string expected, got %s)"):format(i, fn, n < i and 'no value' or type(v)), 0) end return tostring(v) end
function M.raw_readlink(...) local v, e, c = readlink(path('raw_readlink', 1, select('#', ...), (...))) if v then return v end return nil, e, c end
function M.raw_symlink(...) local n, a, b = select('#', ...), ... a, b = path('raw_symlink', 1, n, a), path('raw_symlink', 2, n, b) local ok, e, c = symlink(a, b) if ok then return true end return false, e, c end

-- Constants that lunix does not have and this module had before.
for _, m in ipairs { U, S, require 'posix.fcntl', require 'posix.sys.wait', require 'posix.sys.resource', require 'posix.syslog', require 'posix.fnmatch' } do
  for k, v in pairs(m) do if math.type(v) == 'integer' and k:match('^_?[A-Z]') and M[k] == nil then M[k] = v end end
end
return M
