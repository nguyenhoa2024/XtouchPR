-- posix: how alarm, raise, killpg, signal and _exit read their arguments. What 1.3.8-20261225 answered on 28 Dec 2026 (luaposix unchanged; the rest is in tests/extlibs/upstream_posix.lua).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then
    if v:find('[^\t\n\r -~]') then local h = 5381 for i = 1, #v do h = (h * 33 + v:byte(i)) & 0xffffffff end return ('%d bytes %08x'):format(#v, h) end
    if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)):gsub('\\\n', '\\n') .. '' end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '... ' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
un, sg = require 'posix.unistd', require 'posix.signal'
local function plain(s) return (s:gsub('%[string "[^\n]-"%]:%d+: ', ''):gsub('%[string \\"[^\n]-\\"%]:%d+: ', '')) end      -- the place of an error is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$')  local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [==[
pcall(un._exit) => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got no value)"
pcall(un._exit, 'abc') => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got string)"
pcall(un._exit, nil) => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got nil)"
pcall(un._exit, true) => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got boolean)"
pcall(un._exit, 1.5) => false , "bad argument #1 to 'posix.unistd._exit' (integer expected, got number)"
pcall(un.alarm) => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got no value)"
pcall(un.alarm, 'abc') => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got string)"
pcall(un.alarm, nil) => false , "bad argument #1 to 'posix.unistd.alarm' (integer expected, got nil)"
pcall(un.alarm, 0, 5) => false , "bad argument #2 to 'posix.unistd.alarm' (no more than 1 argument expected, got 2)"
pcall(un.alarm, 0) => true , 0
pcall(sg.raise) => false , "bad argument #1 to 'posix.signal.raise' (integer expected, got no value)"
pcall(sg.raise, 'abc') => false , "bad argument #1 to 'posix.signal.raise' (integer expected, got string)"
pcall(sg.raise, 0) => true , 0
pcall(sg.raise, 0, 1) => false , "bad argument #2 to 'posix.signal.raise' (no more than 1 argument expected, got 2)"
pcall(sg.raise, 9999) => true , -1
pcall(sg.raise, -1) => true , -1
pcall(sg.killpg) => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got no value)"
pcall(sg.killpg, 'x', 0) => false , "bad argument #1 to 'posix.signal.killpg' (integer expected, got string)"
pcall(sg.killpg, 1, 'x') => false , "bad argument #2 to 'posix.signal.killpg' (integer or nil expected, got string)"
pcall(sg.signal) => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got no value)"
pcall(sg.signal, 'x') => false , "bad argument #1 to 'posix.signal.signal' (integer expected, got string)"
pcall(sg.signal, sg.SIGUSR1) => false , "bad argument #2 to 'posix.signal.signal' (function, nil or string expected, got no value)"
pcall(sg.signal, sg.SIGUSR1, {}) => false , "bad argument #2 to 'posix.signal.signal' (function, nil or string expected, got table)"
pcall(sg.signal, sg.SIGUSR1, 'SIG_NONE') => false , "bad argument #2 to 'posix.signal.signal' (invalid option 'SIG_NONE')"
pcall(sg.signal, sg.SIGUSR1, 'SIG_IGN', 'x') => false , "bad argument #3 to 'posix.signal.signal' (integer or nil expected, got string)"
pcall(sg.signal, 9999, 'SIG_IGN') => true
]==]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
