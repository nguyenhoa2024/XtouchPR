-- posix, the functions this engine replaces, against its upstream: what luaposix 36.3 (third_party/luaposix/README.provenance.md) on plain Lua 5.4.7 answered on a PC with Linux, 28 Dec 2026.
-- The calls that end a process are made in a child (F).
-- Not here: abort() in a child ends it with 134 instead of a signal, so that no crash report is written.
if require('posix.sys.utsname').uname().sysname ~= 'Linux' then return end      -- the numbers of errors and signals are the ones of Linux
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then
    if v:find('[^\t\n\r -~]') then local h = 5381 for i = 1, #v do h = (h * 33 + v:byte(i)) & 0xffffffff end return ('%d bytes %08x'):format(#v, h) end
    if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)):gsub('\\\n', '\\n') .. '' end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '... ' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
un, sg, sl, wa = require 'posix.unistd', require 'posix.signal', require 'posix.stdlib', require 'posix.sys.wait'
ys = require "posix.sys"
-- what a call does to its process: made in a child
function F(f) io.stdout:flush() local p = un.fork() if p == 0 then un.alarm(5) f() un._exit(77) end local _, how, n = wa.wait(p) return how, n end
function NEW() un.alarm(0) sg.signal(sg.SIGUSR1, 'SIG_DFL') end
function G(f, ...) local r = table.pack(pcall(f, ...)) for i = 1, r.n do local t = io.type(r[i]) if t then if t == 'file' then r[i]:close() end r[i] = t end end return table.unpack(r, 1, r.n) end
-- Not compared: the place of an error, and which name of one function it says (posix.alarm or posix.unistd.alarm: whichever the table of modules gives first).
local function plain(s) return (s:gsub('%[string "[^\n]-"%]:%d+: ', ''):gsub('%[string \\"[^\n]-\\"%]:%d+: ', ''):gsub("'posix%.[%l.]-([%l_]+)' ", "'%1' ")) end
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') NEW() local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  upstream ' .. want .. '\n  ours     ' .. got end end end
check [==[
G(un.alarm, 'abc') => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got string)"
G(un.alarm, {}) => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got table)"
G(un.alarm, 1.5) => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got number)"
G(un.alarm, nil) => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got nil)"
G(un.alarm, true) => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got boolean)"
un.alarm() => ERR "[string \"return un.alarm()\"]:1: bad argument #1 to 'alarm' (integer expected, got no value)"
G(sg.raise, 'abc') => false , "bad argument #1 to 'posix.signal.raise' (integer expected, got string)"
G(sg.raise, {}) => false , "bad argument #1 to 'posix.signal.raise' (integer expected, got table)"
G(sg.raise, 1.5) => false , "bad argument #1 to 'posix.signal.raise' (integer expected, got number)"
G(sg.raise, nil) => false , "bad argument #1 to 'posix.signal.raise' (integer expected, got nil)"
G(sg.raise, true) => false , "bad argument #1 to 'posix.signal.raise' (integer expected, got boolean)"
sg.raise() => ERR "[string \"return sg.raise()\"]:1: bad argument #1 to 'raise' (integer expected, got no value)"
G(sg.killpg, 'abc') => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got string)"
G(sg.killpg, {}) => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got table)"
G(sg.killpg, 1.5) => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got number)"
G(sg.killpg, nil) => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got nil)"
G(sg.killpg, true) => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got boolean)"
sg.killpg() => ERR "[string \"return sg.killpg()\"]:1: bad argument #1 to 'killpg' (integer expected, got no value)"
G(sg.signal, 'abc') => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got string)"
G(sg.signal, {}) => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got table)"
G(sg.signal, 1.5) => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got number)"
G(sg.signal, nil) => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got nil)"
G(sg.signal, true) => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got boolean)"
sg.signal() => ERR "[string \"return sg.signal()\"]:1: bad argument #1 to 'signal' (integer expected, got no value)"
G(un._exit, 'abc') => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got string)"
G(un._exit, {}) => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got table)"
G(un._exit, 1.5) => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got number)"
G(un.alarm, 0) => true , 0
G(un.alarm, '0') => true , 0
G(un.alarm, 0, 5) => false , "bad argument #2 to 'posix.unistd.alarm' (no more than 1 argument expected, got 2)"
G(un.alarm, 5), un.alarm(0) => true , 5
G(sg.raise, 0) => true , 0
G(sg.raise, 9999) => true , -1
G(sg.raise, -1) => true , -1
G(sg.raise, 0, 1) => false , "bad argument #2 to 'posix.signal.raise' (no more than 1 argument expected, got 2)"
G(sg.killpg, 1, 'x') => false , "bad argument #2 to 'posix.signal.killpg' (integer or nil expected, got string)"
G(sg.killpg, 'x', 0) => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got string)"
G(sg.killpg, 999999, 0) => true , nil , "No such process" , 3
G(sg.killpg, 0, 0) => true , 0
G(sg.killpg, 999999, 9999) => true , nil , "No such process" , 3
G(sg.signal, 'x', print) => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got string)"
G(sg.signal, sg.SIGUSR1, 'SIG_NONE') => false , "bad argument #2 to 'posix.signal.signal' (invalid option 'SIG_NONE')"
G(sg.signal, sg.SIGUSR1, {}) => false , "bad argument #2 to 'posix.signal.signal' (function, nil or string expected, got table)"
G(sg.signal, sg.SIGUSR1, 5) => false , "bad argument #2 to 'posix.signal.signal' (function, nil or string expected, got number)"
G(sg.signal, sg.SIGUSR1, 'SIG_IGN') => true , "SIG_DFL"
G(sg.signal, sg.SIGUSR1) => false , "bad argument #2 to 'posix.signal.signal' (function, nil or string expected, got no value)"
sg.signal(sg.SIGUSR1, 'SIG_IGN'), sg.signal(sg.SIGUSR1, 'SIG_DFL'), sg.signal(sg.SIGUSR1, nil) => "SIG_DFL" , "SIG_IGN" , "SIG_DFL"
sg.signal(sg.SIGUSR1, tostring), sg.signal(sg.SIGUSR1, 'SIG_DFL') == tostring => "SIG_DFL" , true
G(sg.signal, 9999, 'SIG_IGN') => true
G(sg.signal, sg.SIGKILL, 'SIG_IGN') => true
G(sg.signal, sg.SIGUSR1, 'SIG_IGN', 'x') => false , "bad argument #3 to 'posix.signal.signal' (integer or nil expected, got string)"
(function() local n sg.signal(sg.SIGUSR1, function(s) n = s end) local r = sg.raise(sg.SIGUSR1) for i = 1, 1000 do end return r, n == sg.SIGUSR1 end)() => 0 , true
(function() local n sg.signal(sg.SIGUSR1, function(s) n = s end) local r = sg.kill(un.getpid(), sg.SIGUSR1) for i = 1, 1000 do end return r, n == sg.SIGUSR1 end)() => 0 , true
(function() sg.signal(sg.SIGUSR1, 'SIG_IGN') return sg.raise(sg.SIGUSR1) end)() => 0
F(function() un._exit(3) end) => "exited" , 3
F(function() un._exit(256 + 3) end) => "exited" , 3
F(function() sg.raise(sg.SIGTERM) end) => "killed" , 15
F(function() sg.raise(sg.SIGKILL) end) => "killed" , 9
F(function() sg.kill(un.getpid(), sg.SIGKILL) end) => "killed" , 9
F(function() un.alarm(1) un.sleep(3) end) => "killed" , 14
F(function() local r = un.alarm(9) un._exit(un.alarm(0) + r) end) => "exited" , 14
F(function() sg.signal(sg.SIGTERM, 'SIG_IGN') sg.raise(sg.SIGTERM) un._exit(4) end) => "exited" , 4
F(function() local n = 1 sg.signal(sg.SIGTERM, function() n = 6 end) sg.raise(sg.SIGTERM) for i = 1, 1000 do end un._exit(n) end) => "exited" , 6
F(function() un.setpid('p', 0, 0) sg.killpg(un.getpgrp(), sg.SIGTERM) un.sleep(2) end) => "killed" , 15
ys.spawn { 'sh', '-c', 'exit 3' } => 3 , "exited"
ys.spawn { 'true' } => 0 , "exited"
ys.spawn { '/bin/sh', '-c', 'kill -9 $$' } => 9 , "killed"
ys.spawn { '/none/x' } => 2 , "exited"
ys.spawn { 'sh', '-c', 'exit "$1"', 'n', 4 } => 4 , "exited"
ys.spawn(function() return 6 end) => 6 , "exited"
ys.spawn(function() un._exit(9) end) => 9 , "exited"
ys.spawn(function() return end) => 0 , "exited"
]==]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from upstream:\n' .. table.concat(wrong, '\n'), 0) end
