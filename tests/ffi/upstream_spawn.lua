-- spawn against its own upstream: what lua-spawn b2f16297 (third_party/lua-spawn/README.provenance.md) with lunix rel-20230807 on plain Lua 5.4.7 answered on a PC with Linux, 28 Dec 2026.
-- Not here: waitpid(pid, a table without nohang) fails in upstream and in the original ("arithmetic on a nil value (field 'untraced')"); here it waits.
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then
    if v:find('[^\t\n\r -~]') then local h = 5381 for i = 1, #v do h = (h * 33 + v:byte(i)) & 0xffffffff end return ('%d bytes %08x'):format(#v, h) end
    if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)):gsub('\\\n', '\\n') .. '' end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 12 then o[#o + 1] = '... ' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
sp, wt = require "spawn", require "spawn.wait"
function G(f, ...) local r = table.pack(pcall(f, ...)) for i = 1, r.n do local t = io.type(r[i]) if t then if t == 'file' then r[i]:close() end r[i] = t end end return table.unpack(r, 1, r.n) end
local function plain(s) return (s:gsub('"[^" ]*%.lua:%d+: ', '"'):gsub('%[string "[^\n]-"%]:%d+: ', ''):gsub('%[string \\"[^\n]-\\"%]:%d+: ', '')) end      -- the place of an error is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$')  local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  upstream ' .. want .. '\n  ours     ' .. got end end end
check [==[
type(sp.start('/bin/true')) => "number"
G(sp.start) => false , "spawn.lua:5: bad argument #1 to 'spawnp' (string expected, got nil)"
G(sp.start, nil) => false , "spawn.lua:5: bad argument #1 to 'spawnp' (string expected, got nil)"
G(sp.start, {}) => false , "spawn.lua:5: bad argument #1 to 'spawnp' (string expected, got table)"
G(sp.start, true) => false , "spawn.lua:5: bad argument #1 to 'spawnp' (string expected, got boolean)"
G(sp.start, '/none/x') => true , nil , "No such file or directory" , 2
G(sp.start, '') => true , nil , "No such file or directory" , 2
G(sp.start, 'true', {}) => false , "spawn.lua:5: bad argument #4 to 'spawnp' (expected array of strings)"
type(sp.start('true', nil, 'x')) => "number"
type(sp.start('true', 1, 2.5)) => ERR "spawn.lua:5: bad argument #4 to 'spawnp' (expected array of strings)"
sp.run('true') => true , "exit" , 0
sp.run('false') => nil , "exit" , 1
sp.run('/none/x') => nil , "No such file or directory" , 2
sp.run('sh', '-c', 'exit 3') => nil , "exit" , 3
sp.run('sh', '-c', 'exit "$1"', 'n', 4) => ERR "spawn.lua:5: bad argument #4 to 'spawnp' (expected array of strings)"
sp.run('sh', '-c', 'kill -9 $$') => nil , "signal" , 9
sp.system('exit 5') => nil , "exit" , 5
sp.system('true') => true , "exit" , 0
sp.system('kill -15 $$') => nil , "signal" , 15
sp.system('') => true , "exit" , 0
G(sp.system) => true , nil , "exit" , 2
G(sp.system, nil) => true , nil , "exit" , 2
G(sp.system, {}) => false , "spawn.lua:5: bad argument #4 to 'spawnp' (expected array of strings)"
sp.system('exit 0', 'exit 1') => true , "exit" , 0
wt.waitpid(sp.start('sh', '-c', 'exit 6')) => nil , "exit" , 6
wt.waitpid(sp.start('sleep', '0.5'), { nohang = true }) => false
wt.waitpid(sp.start('sleep', '0.5'), 1) => false
wt.waitpid(999999) => nil , "No child processes" , 10
select("#", wt.waitpid()) => 3
G(wt.waitpid, 'x') => false , "spawn/wait.lua:24: bad argument #1 to 'waitpid' (number expected, got string)"
G(wt.waitpid, {}) => false , "spawn/wait.lua:24: bad argument #1 to 'waitpid' (number expected, got table)"
G(wt.waitpid, 1.5) => false , "spawn/wait.lua:24: bad argument #1 to 'waitpid' (number has no integer representation)"
sp._VERSION => nil
]==]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from upstream:\n' .. table.concat(wrong, '\n'), 0) end
-- The original itself (1.3.8-20261225, asked 28 Dec 2026) in the same words: argument errors of start, system and waitpid, start of a program that is not there, waitpid(999999).
