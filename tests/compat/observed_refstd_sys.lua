-- thread, sys, posix and unistd functions: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_sys_d'
do local S0 = S function S(v, d) if type(v) == 'string' then v = v:gsub('/private' .. D:gsub('%p', '%%%0'), '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>') end return S0(v, d) end end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function put(p, s) local f = assert(io.open(p, 'w')) f:write(s) f:close() return p end
function get(p) local f = io.open(p) if not f then return nil end local s = f:read('a') f:close() return s end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
local function M(n, sub) local m = require(n) return setmetatable(sub or {}, { __index = m }) end      -- modules under their own dotted names
cjson = M('cjson', { safe = require 'cjson.safe' }) sz = require 'sz' json2 = require 'json2' path = M('path', { fs = require 'path.fs', lfs = { fs = require 'path.lfs.fs' } })
check [=[
type(sys.time()), math.type(sys.time()), math.abs(sys.time() - os.time()) < 2 => "number" , "float" , true
sys.zeversion() == sys.xtversion(), type(sys.zeversion()) => true , "string"
sys.permstr_to_mode('rwxr-xr-x'), sys.permstr_to_mode(420) => 493 , 420
select('#', os.setenv('CB_T', '1')), os.getenv('CB_T') => 0 , "1"
select('#', os.setenv('CB_T', '2', false)), os.getenv('CB_T') => 0 , "2"
(os.setenv()) => ERR "[string \"return (os.setenv())\"]:1: bad argument #1 to 'setenv' (string expected, got no value)"
(os.setenv('CB_T')) => ERR "[string \"return (os.setenv('CB_T'))\"]:1: bad argument #2 to 'setenv' (string expected, got no value)"
(os.setenv({}, 'x')) => ERR "[string \"return (os.setenv({}, 'x'))\"]:1: bad argument #1 to 'setenv' (string expected, got table)"
thread.disabled() => false
select('#', thread.notify(1)) => 0
thread.notify() => (none)
thread.timer_stop(99999) => false
(thread.timer_stop('x')) => ERR "[string \"return (thread.timer_stop('x'))\"]:1: bad argument #1(thread_id) to field 'timer_stop' (number expected, got string)"
thread.set_daemon() => ERR "bad argument #1(tid) to 'thread.set_daemon' (integer expected, got no value)"
thread.set_daemon('x', true) => ERR "bad argument #1(tid) to 'thread.set_daemon' (integer expected, got string)"
thread.set_daemon(1) => ERR "bad argument #2(is_daemon) to 'thread.set_daemon' (boolean expected, got no value)"
select('#', thread.set_block(1)) => 0
thread.set_block('x') => ERR "bad argument #1(tid) to 'thread.set_block' (integer expected, got string)"
(function() local t = {} local id = thread.dispatch(function() t[1] = 1 thread.exit() t[2] = 2 end) sys.msleep(30) return t[1], t[2] end)() => 1 , nil
(function() local n = 0 local id = thread.dispatch(function() thread.sleep(3) n = 1 end) sys.msleep(10) local r = select('#', thread.notify(id)) sys.msleep(30) return r, n end)() => 0 , 0
(function() local n = 0 local id = thread.timer_start(0.01, function() n = n + 1 end) sys.msleep(60) local s = thread.timer_stop(id) local a = n sys.msleep(40) return s, a > 0, n == a end)() => true , true , true
(function() local id = thread.dispatch(function() sys.msleep(100) end) local r = select('#', thread.set_daemon(id, true)) return r end)() => 0
pos.new(1, 2) => ERR "[string \"return pos.new(1, 2)\"]:1: bad argument #3 to 'new' (number expected, got userdata)"
pos.new() => ERR "[string \"return pos.new()\"]:1: bad argument #1 to 'new' (number expected, got userdata)"
pos.new('x', 1) => ERR "[string \"return pos.new('x', 1)\"]:1: bad argument #1 to 'new' (number expected, got string)"
type(pos.new(3, 4)), pos.new(3, 4).x, pos.new(3, 4).y => ERR "[string \"return type(pos.new(3, 4)), pos.new(3, 4).x, ...\"]:1: bad argument #3 to 'new' (number expected, got userdata)"
(local_pose()) => ERR "[string \"return (local_pose())\"]:1: bad argument #1 to 'local_pose' (number expected, got no value)"
(local_pose({})) => ERR "[string \"return (local_pose({}))\"]:1: bad argument #1 to 'local_pose' (number expected, got table)"
(local_toast()) => ERR "[string \"return (local_toast())\"]:1: bad argument #1 to 'local_toast' (string expected, got no value)"
(local_toast({})) => ERR "[string \"return (local_toast({}))\"]:1: bad argument #1 to 'local_toast' (string expected, got table)"
type(xxtouch_ping()), select('#', xxtouch_ping()) => "number" , 1
getScreenResolution() => 750 , 1334
]=]
check [=[
(file_manager_copy(D .. '/a.txt', D .. '/c.txt', {})) => ERR "[string \"return (file_manager_copy(D .. '/a.txt', D .....\"]:1: bad argument #3 to 'file_manager_copy' (string expected, got table)"
(file_manager_copy(D .. '/a.txt', D .. '/c.txt', 5)) => ERR "[string \"return (file_manager_copy(D .. '/a.txt', D .....\"]:1: bad argument #3 to 'file_manager_copy' (invalid option '5')"
(file_manager_move(D .. '/a.txt', D .. '/c.txt', 'x')) -- SAFE_PATH => ERR "[string \"return (file_manager_move(D .. '/a.txt', D .....\"]:1: bad argument #3 to 'file_manager_move' (invalid option 'x')"
pcall(file_manager_copy, D .. '/a.txt', D .. '/c.txt', 'x') => false , "bad argument #3 to 'file_manager_copy' (invalid option 'x')"
pcall(file_manager_copy, D .. '/a.txt', D .. '/c.txt', {}) => false , "bad argument #3 to 'file_manager_copy' (string expected, got table)"
pcall(thread.timer_stop, 'x') => false , "bad argument #1(thread_id) to 'thread.kill' (number expected, got string)"
(json2.decode(5)) => 5
]=]
posix = setmetatable({ signal = require 'posix.signal', stdlib = require 'posix.stdlib', unistd = require 'posix.unistd' }, { __index = require 'posix' }) here = lfs.currentdir() file.mkdir_p(D .. '/p')
check [=[
posix.setenv('CB_A', 'x'), os.getenv('CB_A') => 0 , "x"
posix.setenv('CB_A', 'y', false), os.getenv('CB_A') => 0 , "x"
posix.setenv('CB_A', 'y', true), os.getenv('CB_A') => 0 , "y"
posix.setenv('CB_A', nil), os.getenv('CB_A') => 0 , nil
posix.setenv('CB_A') => 0
(posix.setenv()) => ERR "[string \"return (posix.setenv())\"]:1: bad argument #1 to 'setenv' (string expected, got no value)"
posix.setenv('', 'x') => nil , "Invalid argument" , 22
posix.stdlib.setenv('CB_B', 'x'), os.getenv('CB_B') => 0 , "x"
posix.stdlib.setenv('CB_B', 'y', false), os.getenv('CB_B') => 0 , "x"
posix.stdlib.setenv('CB_B', 'y', 1), os.getenv('CB_B') => 0 , "y"
posix.stdlib.setenv('CB_B', nil), os.getenv('CB_B') => 0 , nil
(posix.stdlib.setenv()) => ERR "[string \"return (posix.stdlib.setenv())\"]:1: bad argument #1 to 'setenv' (string expected, got no value)"
posix.chdir(D .. '/p'), lfs.currentdir() == (sys.realpath(D .. '/p')), posix.chdir(here), lfs.currentdir() == here => 0 , true , 0 , true
(posix.chdir()) => ERR "[string \"return (posix.chdir())\"]:1: bad argument #1 to 'chdir' (string expected, got no value)"
posix.unistd.chdir(D .. '/p'), lfs.currentdir() == (sys.realpath(D .. '/p')), posix.unistd.chdir(here), lfs.currentdir() == here => 0 , true , 0 , true
(posix.unistd.chdir()) => ERR "[string \"return (posix.unistd.chdir())\"]:1: bad argument #1 to 'chdir' (string expected, got no value)"
posix.signal.kill(sys.getpid(), 0) => 0
(posix.signal.kill(sys.getpid(), 0, 1)) => ERR "[string \"return (posix.signal.kill(sys.getpid(), 0, 1)...\"]:1: bad argument #3 to 'kill' (no more than 2 arguments expected, got 3)"
posix.signal.kill(99999999, 0) => nil , "No such process" , 3
(posix.signal.kill()) => ERR "[string \"return (posix.signal.kill())\"]:1: bad argument #1 to 'kill' (integer expected, got no value)"
(posix.signal.kill('x', 0)) => ERR "[string \"return (posix.signal.kill('x', 0))\"]:1: bad argument #1 to 'kill' (integer expected, got string)"
sys.realpath(D .. '/p/..') == sys.realpath(D), sys.realpath(D .. '/none') => true , nil
sys.getpgid(99999999), sys.getpgid(0) == sys.getpgid(sys.getpid()) => -1 , true
(sys.getpgid()) => ERR "[string \"return (sys.getpgid())\"]:1: bad argument #1 to 'getpgid' (number expected, got no value)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
