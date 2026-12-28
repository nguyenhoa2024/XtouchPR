-- ev, one loop each: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
nc = require 'ncnn' ev = require 'ev' ob = require 'argchecker'
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
(function() local l = ev.Loop.new() local n = 0 local t = ev.Timer.new(function(l, w) n = n + 1 w:stop(l) end, 0.001) t:start(l) l:loop() return n, type(l:now()), l:is_default() end)() => 1 , "number" , false
(function() local l = ev.Loop.new() local n = 0 local i = ev.Idle.new(function(l, w) n = n + 1 if n == 3 then w:stop(l) end end) i:start(l) l:loop() return n end)() => 3
(function() local l = ev.Loop.new() local n = 0 local a = ev.Async.new(function(l, w) n = n + 1 w:stop(l) end) a:start(l) a:send(l) l:loop() return n end)() => 1
(ev.Timer.new()) => ERR "[string \"return (ev.Timer.new())\"]:1: bad argument #2 to 'new' (number expected, got no value)"
ev.Timer.new(function() end) => ?
ev.Timer.new(function() end, 'x') => ?
(ev.Idle.new()) => ERR "[string \"return (ev.Idle.new())\"]:1: bad argument #1 to 'new' (function expected, got no value)"
(ev.IO.new()) => ERR "[string \"return (ev.IO.new())\"]:1: bad argument #2 to 'new' (number expected, got no value)"
ev.IO.new(function() end, 0) => ?
(ev.Signal.new()) => ERR "[string \"return (ev.Signal.new())\"]:1: bad argument #2 to 'new' (number expected, got no value)"
(ev.Stat.new()) => ERR "[string \"return (ev.Stat.new())\"]:1: bad argument #2 to 'new' (string expected, got no value)"
ev.Stat.new(function() end) => ?
(ev.Child.new()) => ERR "[string \"return (ev.Child.new())\"]:1: bad argument #2 to 'new' (number expected, got no value)"
(ev.Async.new()) => ERR "[string \"return (ev.Async.new())\"]:1: bad argument #1 to 'new' (function expected, got no value)"
type(ev.object_count()) => "number"
tostring(ev.Loop.new()):gsub('0x%x+', 'P') => ?
(function() local w = ev.Timer.new(function() end, 5) return w:is_active(), w:is_pending(), w:priority() end)() => false , false , 0
(function() local w = ev.Timer.new(function() end, 5) w:priority(2) return w:priority() end)() => 2
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
