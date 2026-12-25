-- The functions of require 'unix' (lunix, C) with arbitrary arguments: tests/fuzz.c, built with ASan/UBSan, in a box of its own. A Lua error is fine; a crash, an overflow or a hang is not.
math.randomseed(FUZZ_SEED) local R, u = math.random, require 'unix' local P = os.getenv 'TMPDIR'
-- End or replace the script, wait without an end, or change the test program itself; LOG_* and timegm calculate with what they are given.
local skip = {} for w in ('exit _exit execl execlp execve execvp fork kill raise sleep wait waitpid sigwait sigtimedwait alarm setrlimit setsid tcsetpgrp setpgid mkfifo LOG_MASK LOG_UPTO timegm'):gmatch '%S+' do skip[w] = true end
local names, ints = {}, {} for k, v in pairs(u) do if type(v) == 'function' and not skip[k] then names[#names + 1] = k elseif math.type(v) == 'integer' then ints[#ints + 1] = v end end table.sort(names) table.sort(ints)
local strs = { P .. '/x', P .. '/y', P, 'a', '', '/', 'r', 'w+', 'a+', 'rx', '0644', 'u+x,g=r', 'go=u', '+X', '(a|b)*c', '[a-z]+', '\\(x\\)*', 'abcabc', 'realtime', 'monotonic', 'self', 'nofile', '*', 'name', 'size', 'HOME', 'localhost', '127.0.0.1', '::1', '80', 'http', 'ab:c', 'x\0y', ('z'):rep(5000) }
local fields = { 'family', 'addr', 'port', 'path', 'type', 'flags', 'handler', 'mask', 'events', 'year', 'month', 'socktype', 'start', 'len', 'whence' }
local objs, fds = {}, {} local function keep(v) if type(v) == 'userdata' or type(v) == 'function' then objs[#objs % 60 + 1] = v end end local function fd(v) v = math.type(v) == 'integer' and v if v and v > 2 and v < 1000 then fds[#fds % 40 + 1] = v end end
for _, v in ipairs { u.regcomp('(a)(b)*', 1), u.opendir(P), u.sigemptyset(), u.fopen(P .. '/h', 'w+'), io.tmpfile(), u.SIG_IGN } do keep(v) end
local odd = { 0 / 0, math.huge, -math.huge, math.maxinteger, math.mininteger, 1 << 31, -1 << 31, 1e300, 1 << 20, 0.5, 1 << 62 }
local function val(d)
  local k = R(22) if k <= 4 then return strs[R(#strs)] elseif k <= 7 then return ints[R(#ints)] elseif k <= 9 then return R(-2, 12) elseif k == 10 then return odd[R(#odd)] elseif k == 11 then return R(2) == 1 elseif k == 12 then return nil elseif k <= 16 then return objs[R(#objs)]
  elseif k <= 19 and #fds > 0 then return fds[R(#fds)] elseif d > 2 then return 1 end
  local t = {} for i = 1, R(0, 4) do t[i] = val(d + 1) end for _ = 1, R(0, 4) do t[fields[R(#fields)]] = val(d + 1) end if R(4) == 1 and #fds > 0 then t[fds[R(#fds)]] = { events = R(0, 40) } end return t
end
local gives = { open = 1, openat = 1, socket = 1, dup = 1, posix_openpt = 1, pipe = 2, socketpair = 2 }                  -- descriptors
local waits = { read = 1, recv = 1, recvfrom = 1, recvfromto = 1, fgetc = 1, getc = 1, accept = 1, connect = 1, send = 1, sendto = 1, sendtofrom = 1, write = 1 }
local steals = { close = 1, fdopen = 1, fdopendir = 1, fdup = 1, chmod = 1, fchmod = 1, chown = 1, fchown = 1, truncate = 1, fcntl = 1 }
for _ = 1, tonumber(FUZZ_N) do
  local name, a, n = names[R(#names)], {}, R(0, 5) for k = 1, n do a[k] = val(0) end
  if name == 'poll' then a[2] = 0 n = math.max(n, 2) end
  if waits[name] and #fds > 0 then a[1] = fds[R(#fds)] pcall(u.fcntl, a[1], u.F_SETFL, u.O_NONBLOCK) n = math.max(n, 1) elseif waits[name] then a[1] = -1 n = math.max(n, 1) end
  local std = tonumber(name == 'dup2' and a[2] or a[1]) if not ((name == 'dup2' or steals[name]) and (not std or std < 3)) then                 -- not the test program's own three
    local r = table.pack(pcall(u[name], table.unpack(a, 1, n))) if r[1] then for k = 2, math.min(r.n, 4) do keep(r[k]) end for k = 1, gives[name] or 0 do fd(r[k + 1]) end end
  end
  if R(6) == 1 then
    local o = objs[R(#objs)] pcall(tostring, o) if type(o) == 'function' then for _ = 1, 3 do pcall(o) end elseif not io.type(o) then for _, m in ipairs { 'read', 'files', 'rewind', 'family', 'addr', 'path', 'port', 'nsub' } do pcall(function() local f = o[m] if type(f) == 'function' then keep(f(o)) end end) end end
  end
end
u.sigprocmask(u.SIG_SETMASK, {}) u.chmod(P, '0755') for name in u.opendir(P):files 'name' do if name ~= '..' then u.chmod(P .. '/' .. name, '0755') end end                     -- so that the folder can be deleted
