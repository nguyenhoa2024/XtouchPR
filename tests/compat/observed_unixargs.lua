-- unix: how the functions that this engine replaces read their arguments. What 1.3.8-20261225 answered on 28 Dec 2026 (it is lunix unchanged; the rest is in tests/extlibs/upstream_unix.lua). Nothing here ends or replaces the script.
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then
    if v:find('[^\t\n\r -~]') then local h = 5381 for i = 1, #v do h = (h * 33 + v:byte(i)) & 0xffffffff end return ('%d bytes %08x'):format(#v, h) end
    if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)):gsub('\\\n', '\\n') .. '' end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '... ' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
u = require 'unix'
local function plain(s) return (s:gsub('%[string "[^\n]-"%]:%d+: ', ''):gsub('%[string \\"[^\n]-\\"%]:%d+: ', '')) end      -- the place of an error is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$')  local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [==[
pcall(u._exit, 'abc') => false , "bad argument #1 to 'unix._exit' (number expected, got string)"
pcall(u._exit, {}) => false , "bad argument #1 to 'unix._exit' (number expected, got table)"
pcall(u._exit, 1.5) => false , "bad argument #1 to 'unix._exit' (number has no integer representation)"
pcall(u.exit, 'abc') => false , "bad argument #1 to 'unix.exit' (number expected, got string)"
pcall(u.exit, {}) => false , "bad argument #1 to 'unix.exit' (number expected, got table)"
pcall(u.exit, 1.5) => false , "bad argument #1 to 'unix.exit' (number has no integer representation)"
pcall(u.alarm) => false , "bad argument #1 to 'unix.alarm' (number expected, got no value)"
pcall(u.alarm, nil) => false , "bad argument #1 to 'unix.alarm' (number expected, got nil)"
pcall(u.alarm, {}) => false , "bad argument #1 to 'unix.alarm' (number expected, got table)"
pcall(u.alarm, true) => false , "bad argument #1 to 'unix.alarm' (number expected, got boolean)"
pcall(u.arc4random_buf) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got no value)"
pcall(u.arc4random_buf, nil) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got nil)"
pcall(u.arc4random_buf, {}) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got table)"
pcall(u.arc4random_buf, true) => false , "bad argument #1 to 'unix.arc4random_buf' (number expected, got boolean)"
pcall(u.raise) => false , "bad argument #1 to 'unix.raise' (number expected, got no value)"
pcall(u.raise, nil) => false , "bad argument #1 to 'unix.raise' (number expected, got nil)"
pcall(u.raise, {}) => false , "bad argument #1 to 'unix.raise' (number expected, got table)"
pcall(u.raise, true) => false , "bad argument #1 to 'unix.raise' (number expected, got boolean)"
pcall(u.sleep) => false , "bad argument #1 to 'unix.sleep' (number expected, got no value)"
pcall(u.sleep, nil) => false , "bad argument #1 to 'unix.sleep' (number expected, got nil)"
pcall(u.sleep, {}) => false , "bad argument #1 to 'unix.sleep' (number expected, got table)"
pcall(u.sleep, true) => false , "bad argument #1 to 'unix.sleep' (number expected, got boolean)"
pcall(u.kill) => false , "bad argument #1 to 'unix.kill' (number expected, got no value)"
pcall(u.kill, nil) => false , "bad argument #1 to 'unix.kill' (number expected, got nil)"
pcall(u.kill, {}) => false , "bad argument #1 to 'unix.kill' (number expected, got table)"
pcall(u.kill, true) => false , "bad argument #1 to 'unix.kill' (number expected, got boolean)"
pcall(u.execl) => false , "bad argument #1 to 'unix.execl' (string expected, got no value)"
pcall(u.execl, nil) => false , "bad argument #1 to 'unix.execl' (string expected, got nil)"
pcall(u.execl, {}) => false , "bad argument #1 to 'unix.execl' (string expected, got table)"
pcall(u.execl, true) => false , "bad argument #1 to 'unix.execl' (string expected, got boolean)"
pcall(u.execlp) => false , "bad argument #1 to 'unix.execlp' (string expected, got no value)"
pcall(u.execlp, nil) => false , "bad argument #1 to 'unix.execlp' (string expected, got nil)"
pcall(u.execlp, {}) => false , "bad argument #1 to 'unix.execlp' (string expected, got table)"
pcall(u.execlp, true) => false , "bad argument #1 to 'unix.execlp' (string expected, got boolean)"
pcall(u.execve) => false , "bad argument #1 to 'unix.execve' (string expected, got no value)"
pcall(u.execve, nil) => false , "bad argument #1 to 'unix.execve' (string expected, got nil)"
pcall(u.execve, {}) => false , "bad argument #1 to 'unix.execve' (string expected, got table)"
pcall(u.execve, true) => false , "bad argument #1 to 'unix.execve' (string expected, got boolean)"
pcall(u.execvp) => false , "bad argument #1 to 'unix.execvp' (string expected, got no value)"
pcall(u.execvp, nil) => false , "bad argument #1 to 'unix.execvp' (string expected, got nil)"
pcall(u.execvp, {}) => false , "bad argument #1 to 'unix.execvp' (string expected, got table)"
pcall(u.execvp, true) => false , "bad argument #1 to 'unix.execvp' (string expected, got boolean)"
pcall(u.getenv) => false , "bad argument #1 to 'unix.getenv' (string expected, got no value)"
pcall(u.getenv, nil) => false , "bad argument #1 to 'unix.getenv' (string expected, got nil)"
pcall(u.getenv, {}) => false , "bad argument #1 to 'unix.getenv' (string expected, got table)"
pcall(u.getenv, true) => false , "bad argument #1 to 'unix.getenv' (string expected, got boolean)"
pcall(u.alarm, 0.5) => true , 0
pcall(u.sleep, 0.5) => true , 0
pcall(u.kill, 'x', 0) => false , "bad argument #1 to 'unix.kill' (number expected, got string)"
pcall(u.kill, 1.5, 0) => false , "bad argument #1 to 'unix.kill' (number has no integer representation)"
pcall(u.execl, '/none/x', {}) => false , "bad argument #2 to 'unix.execl' (string expected, got table)"
pcall(u.execl, '/none/x', nil) => false , "bad argument #2 to 'unix.execl' (string expected, got nil)"
pcall(u.execl, '', 'a') => true , false , "No such file or directory" , 2
pcall(u.execve, '/none/x', 'a') => false , "bad argument #1 to '?' (table expected, got string)"
pcall(u.execvp, '/none/x', 'a') => false , "bad argument #1 to '?' (table expected, got string)"
pcall(u.execlp, '/none/x', 'a', {}) => false , "bad argument #3 to 'unix.execlp' (string expected, got table)"
pcall(u.getenv, 'XPR_NO_SUCH') => true
pcall(u.getenv, 1.5) => true
pcall(u.getenv, '') => true
pcall(u.raise, 9999) => true , false , "Invalid argument" , 22
pcall(u.raise, 1.5) => false , "bad argument #1 to 'unix.raise' (number has no integer representation)"
pcall(u.sleep, '0') => true , 0
u.sleep() => ERR "[string \"return u.sleep()\"]:1: bad argument #1 to 'sleep' (number expected, got no value)"
u.kill() => ERR "[string \"return u.kill()\"]:1: bad argument #1 to 'kill' (number expected, got no value)"
u.raise('x') => ERR "[string \"return u.raise('x')\"]:1: bad argument #1 to 'raise' (number expected, got string)"
u.getenv() => ERR "[string \"return u.getenv()\"]:1: bad argument #1 to 'getenv' (string expected, got no value)"
]==]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
