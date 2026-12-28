-- sys.task, sys.task0, their pipes, file handles and dpopen: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_tasks_d'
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
new = function(...) return sys.task0('/bin/df', ...) end
run = function() local t = new('df', '/') t:launch() t:suspend() return t end
fin = function(t) t:resume() t:wait_until_exit() return t:termination_status(), t:termination_reason(), t:is_running() end
t = new('a', 'b c')
check [=[
t:args() => {1="a", 2="b c"}MT
t:exe_path() => "/bin/df"
t:env() => {}
t:work_dir() => ?
t:pid(), t:getpid() => 0 , 0
t:is_running() => false
t:qos() => 33
t:set_args({ 'x', 'y' }), t:args() => true , {1="x", 2="y"}MT
(t:set_args('x')) => ERR "[string \"return (t:set_args('x'))\"]:1: bad argument #1 to 'set_args' (table expected, got string)"
(t:set_args()) => ERR "[string \"return (t:set_args())\"]:1: bad argument #1 to 'set_args' (table expected, got no value)"
t:set_env({ A = 'x' }), t:env() => true , {A="x"}
(t:set_env('x')) => ERR "[string \"return (t:set_env('x'))\"]:1: bad argument #1 to 'set_env' (table expected, got string)"
t:set_exe_path('/bin/ps'), t:exe_path() => true , "/bin/ps"
(t:set_exe_path()) => ERR "[string \"return (t:set_exe_path())\"]:1: bad argument #1 to 'set_exe_path' (string expected, got no value)"
t:set_work_dir('/var'), t:work_dir() => true , "/var"
(t:set_work_dir()) => ERR "[string \"return (t:set_work_dir())\"]:1: bad argument #1 to 'set_work_dir' (string expected, got no value)"
type(t:stdin()), type(t:stdout()), type(t:stderr()), t:stdin() == t:stdin() => ?
t:suspend() => false
t:resume() => false
t:terminate() => false , "*** -[NSConcreteTask terminate]: task not launched"
t:kill() => false
t:interrupt() => false , "*** -[NSConcreteTask interrupt]: task not launched"
t:termination_status() => nil , "*** -[NSConcreteTask terminationStatus]: task not launched"
t:termination_reason() => nil , "*** -[NSConcreteTask terminationReason]: task not launched"
t:wait_until_exit() => true
(t.launch()) => ERR "[string \"return (t.launch())\"]:1: bad argument #1 to 'launch' (XXTNSTaskPtrMeta expected, got no value)"
(t.launch({})) => ERR "[string \"return (t.launch({}))\"]:1: bad argument #1 to 'launch' (XXTNSTaskPtrMeta expected, got table)"
(t.args(5)) => ERR "[string \"return (t.args(5))\"]:1: bad argument #1 to 'args' (XXTNSTaskPtrMeta expected, got number)"
(function() local t = new() t:set_exe_path('/no/such') return t:launch() end)() => false , "The file “such” doesn’t exist."
(function() local t = new('df', '/') local r = table.pack(t:launch()) local p = t:pid() local w = table.pack(t:wait_until_exit()) return r.n, r[1], p > 1, p == t:getpid(), w.n, w[1], t:termination_status(), t:termination_reason(), t:is_running(), #t:stdout():read() > 50, t:stderr():read() end)() => ?
(function() local t = run() local a = t:is_running() local s, w = t:termination_status() return a, s, w, fin(t) end)() => ?
(function() local t = run() return select('#', t:suspend()), t:suspend(), t:resume(), fin(t) end)() => ?
(function() local t = run() local r = table.pack(t:terminate()) return r.n, r[1], fin(t) end)() => ?
(function() local t = run() local r = table.pack(t:kill()) return r.n, r[1], fin(t) end)() => ?
(function() local t = run() local r = table.pack(t:interrupt()) return r.n, r[1], fin(t) end)() => ?
(function() local t = run() local a = table.pack(pcall(t.set_args, t, {})) local b = table.pack(pcall(t.launch, t)) fin(t) return a[1], a[2], b.n, b[1], b[2], b[3] end)() => false , "bad argument #1 to '?' (task is launched)" , 2 , false , "bad argument #1 to '?' (task is launched)" , nil
(function() local t = run() fin(t) return t:kill(), t:terminate(), t:launch() end)() => ERR "[string \"return (function() local t = run() fin(t) ret...\"]:1: calling 'launch' on bad self (task is launched)"
(function() local t = run() fin(t) return select('#', t:release()), select('#', t:release()) end)() => 0 , 0
]=]
new = function(...) return sys.task('/bin/df', ...) end
run = function() local t = new('/') t:launch() t:suspend() return t end
fin = function(t) t:resume() t:wait_until_exit() return t:termination_status(), t:termination_reason(), t:is_running() end
t = new('a', 'b c')
check [=[
t:args() => {1="a", 2="b c"}MT
t:exe_path() => "/bin/df"
t:env() => {}
t:work_dir() => ?
t:pid(), t:getpid() => 0 , 0
t:is_running() => false
t:qos() => 0
t:set_args({ 'x', 'y' }), t:args() => true , {1="x", 2="y"}MT
(t:set_args('x')) => ERR "[string \"return (t:set_args('x'))\"]:1: bad argument #1 to 'set_args' (table expected, got string)"
(t:set_args()) => ERR "[string \"return (t:set_args())\"]:1: bad argument #1 to 'set_args' (table expected, got no value)"
t:set_env({ A = 'x' }), t:env() => true , {A="x"}
(t:set_env('x')) => ERR "[string \"return (t:set_env('x'))\"]:1: bad argument #1 to 'set_env' (table expected, got string)"
t:set_exe_path('/bin/ps'), t:exe_path() => true , "/bin/ps"
(t:set_exe_path()) => ERR "[string \"return (t:set_exe_path())\"]:1: bad argument #1 to 'set_exe_path' (string expected, got no value)"
t:set_work_dir('/var'), t:work_dir() => true , "/var"
(t:set_work_dir()) => ERR "[string \"return (t:set_work_dir())\"]:1: bad argument #1 to 'set_work_dir' (string expected, got no value)"
type(t:stdin()), type(t:stdout()), type(t:stderr()), t:stdin() == t:stdin() => ?
t:suspend() => false
t:resume() => false
t:terminate() => false , "XXTTask: task not launched"
t:kill() => false
t:interrupt() => false , "XXTTask: task not launched"
t:termination_status() => nil , "XXTTask: task not launched"
t:termination_reason() => nil , "XXTTask: task not launched"
t:wait_until_exit() => true
(t.launch()) => ERR "[string \"return (t.launch())\"]:1: bad argument #1 to 'launch' (XXTTask2PtrMeta expected, got no value)"
(t.launch({})) => ERR "[string \"return (t.launch({}))\"]:1: bad argument #1 to 'launch' (XXTTask2PtrMeta expected, got table)"
(t.args(5)) => ERR "[string \"return (t.args(5))\"]:1: bad argument #1 to 'args' (XXTTask2PtrMeta expected, got number)"
(function() local t = new() t:set_exe_path('/no/such') return t:launch() end)() => false , "The file “such” couldn’t be opened because there is no such file."
(function() local t = new('/') local r = table.pack(t:launch()) local p = t:pid() local w = table.pack(t:wait_until_exit()) return r.n, r[1], p > 1, p == t:getpid(), w.n, w[1], t:termination_status(), t:termination_reason(), t:is_running(), #t:stdout():read() > 50, t:stderr():read() end)() => 1 , true , true , true , 1 , true , 0 , "exit" , false , true , ""
(function() local t = run() local a = t:is_running() local s, w = t:termination_status() return a, s, w, fin(t) end)() => ?
]=]
t = sys.task('/bin/df', '/') i, o = t:stdin(), t:stdout()
check [=[
i:write('abc') => true
(i:write()) => ERR "[string \"return (i:write())\"]:1: bad argument #1 to 'write' (string expected, got no value)"
(i:write({})) => ERR "[string \"return (i:write({}))\"]:1: bad argument #1 to 'write' (string expected, got table)"
i:read('nb') => "abc"
i:wclose() => true
i:wclose() => true
i:write('x') => ?
i:read() => ""
i:read() => ""
(i:read('zz')) => ERR "[string \"return (i:read('zz'))\"]:1: bad argument #1 to 'read' (invalid option)"
(i:read(3)) => ""
o:close() => true
o:close() => true
o:read() => ?
(o.read()) => ERR "[string \"return (o.read())\"]:1: bad argument #1 to 'read' (XXTNSPipePtrMeta expected, got no value)"
(o.close(5)) => ERR "[string \"return (o.close(5))\"]:1: bad argument #1 to 'close' (XXTNSPipePtrMeta expected, got number)"
(o.write(5)) => ERR "[string \"return (o.write(5))\"]:1: bad argument #1 to 'write' (XXTNSPipePtrMeta expected, got number)"
(o.wclose()) => ERR "[string \"return (o.wclose())\"]:1: bad argument #1 to 'wclose' (XXTNSPipePtrMeta expected, got no value)"
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('hello world') return p:read(5), p:read('nb') end)() => "hello" , " world"
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('ab', 5, 'c') p:wclose() return p:read() end)() => "ab"
io.stdout:getfd(), io.stdout:getpid() => 1 , 0
(function() local f = io.tmpfile() local a = { f:getfd() > 2, f:getpid(), f:setnonblock(true), f:setnonblock(false), f:setnonblock() } f:close() return a[1], a[2], a[3], a[4], a[5], f:getfd() end)() => ERR "[string \"return (function() local f = io.tmpfile() loc...\"]:1: bad argument #1 to 'setnonblock' (boolean expected, got no value)"
(function() local f = io.tmpfile() local r = table.pack(pcall(f.wclose, f)) f:close() return r.n, r[1], r[2], r[3], r[4] end)() => ?
(io.stdout.getfd()) => ERR "[string \"return (io.stdout.getfd())\"]:1: bad argument #1 to 'getfd' (FILE* expected, got no value)"
(io.stdout.getpid(5)) => ERR "[string \"return (io.stdout.getpid(5))\"]:1: bad argument #1 to 'getpid' (FILE* expected, got number)"
(io.stdout.setnonblock({})) => ERR "[string \"return (io.stdout.setnonblock({}))\"]:1: bad argument #1 to 'setnonblock' (FILE* expected, got table)"
(io.stdout.wclose()) => ERR "[string \"return (io.stdout.wclose())\"]:1: bad argument #1 to 'wclose' (FILE* expected, got no value)"
dpopen.getfd(io.stdout), dpopen.getpid(io.stdout) => 1 , 0
(dpopen.getfd()) -- SAFE_CALL => ERR "[string \"return (dpopen.getfd()) -- SAFE_CALL\"]:1: bad argument #1 to 'getfd' (FILE* expected, got no value)"
(dpopen.getpid('x')) -- SAFE_CALL => ERR "[string \"return (dpopen.getpid('x')) -- SAFE_CALL\"]:1: bad argument #1 to 'getpid' (FILE* expected, got string)"
(dpopen.setnonblock()) -- SAFE_CALL => ERR "[string \"return (dpopen.setnonblock()) -- SAFE_CALL\"]:1: bad argument #1 to 'setnonblock' (FILE* expected, got no value)"
(function() local f = io.tmpfile() local a, b = dpopen.setnonblock(f, true), dpopen.setnonblock(f, false) f:close() return a, b end)() => 0 , 1
]=]
new = function(...) return sys.task0('/bin/df', ...) end done = function() local t = new('/') t:launch() t:wait_until_exit() return t end
check [=[
getmetatable(new('a'):args()) == json.array_mt, getmetatable(sys.task('/bin/df', 'a'):args()) == json.array_mt, getmetatable(new():args()) == json.array_mt, new():args(), new():exe_path() => true , true , true , {}MT , "/bin/df"
new():work_dir() == lfs.currentdir(), sys.task('/bin/df'):work_dir() == lfs.currentdir() => true , true
sys.task0():exe_path(), sys.task0():args() => nil , {}MT
sys.task0():launch() => false , "The file doesn’t exist."
new('/'):set_args({ '/', '-k', 5 }) => true
(function() local t = done() return t:termination_status(), t:termination_reason(), #t:stdout():read() > 50, t:stderr():read() end)() => 0 , "exit" , true , ""
done():suspend(), done():resume() => false , false
done():kill() => true
done():terminate() => true
done():interrupt() => true
(function() local t = new('/') t:set_args({ '/none' }) t:launch() t:wait_until_exit() return t:termination_status(), t:stdout():read(), t:stderr():read() end)() => ?
(function() local t = new('/') t:set_args({ '/none' }) t:set_stderr('/dev/null') t:launch() t:wait_until_exit() return t:termination_status(), t:stderr() end)() => 1 , "/dev/null"
(function() local t = new('/') local r = table.pack(t:set_env({ A = 'x', B = 5 })) return r.n, r[1], t:env() end)() => 1 , true , {A="x", B=5}
(function() local t = new('/') t:set_exe_path('df') return t:exe_path() == lfs.currentdir():gsub('/$', '') .. '/df' end)() => ?
(function() local t = new('/') t:launch() local ok, e = pcall(t.set_env, t, {}) t:wait_until_exit() return ok, e end)() => false , "bad argument #1 to '?' (task is launched)"
(function() local t = new('/') t:launch() local ok, e = pcall(function() t:launch() end) t:wait_until_exit() return ok, e end)() => false , "[string \"return (function() local t = new('/') t:launc...\"]:1: calling 'launch' on bad self (task is launched)"
(function() local t = new('/') t:launch() local r = table.pack(t:release()) t:wait_until_exit() return r.n, t:termination_status() end)() => ERR "[string \"return (function() local t = new('/') t:launc...\"]:1: calling 'wait_until_exit' on bad self (task is destroyed)"
(function() local t = sys.task0('/bin') return t:launch() end)() => false , "The operation couldn’t be completed. Permission denied"
(function() local t = sys.task('/bin') return t:launch() end)() => false , "The launch path does not exist."
(function() local t = sys.task0('/etc/passwd') return t:launch() end)() => false , "The file “passwd” doesn’t exist."
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('hello world') return p:read(0), p:read(2.0), p:read('1'), p:read('nb') end)() => ERR "[string \"return (function() local z = sys.task('/bin/d...\"]:1: bad argument #1 to 'read' (invalid option)"
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('hello world') return p:read(1.5), p:read('nb') end)() => ERR "[string \"return (function() local z = sys.task('/bin/d...\"]:1: bad argument #1 to 'read' (number has no integer representation)"
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('ab') p:wclose() return p:read(5), p:read(5) end)() => "ab" , ""
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('hello world') p:wclose() return p:read(5), p:read() end)() => "hello" , " world"
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('ab') p:wclose() return p:read({}) end)() => "ab"
(function() local z = sys.task('/bin/df') local p = z:stdin() p:write('ab') p:wclose() return p:read(-1) end)() => "ab"
(function() local f = io.tmpfile() local r = { f:setnonblock(true), f:setnonblock(true), f:setnonblock(false), f:setnonblock(false), f:setnonblock(true) } f:close() return table.concat(r, ' ') end)() => "0 1 1 0 0"
(function() local f = io.tmpfile() local ok, e = pcall(f.setnonblock, f) f:close() return ok, e end)() => false , "bad argument #2 to '?' (boolean expected, got no value)"
(function() local f = io.tmpfile() f:close() local r = table.pack(pcall(f.setnonblock, f, true)) return r.n, r[1], r[2], r[3], f:getfd() end)() => 2 , true , -1 , nil , -1
]=]
CWD = lfs.currentdir():gsub('/$', '') cut = function(s) return (s:gsub('^' .. CWD:gsub('%p', '%%%0') .. '/', 'CWD/')) end
check [=[
sys.task0('df'):exe_path() => "df"
(function() local t = sys.task0('/bin/df') return t:set_exe_path('df'), cut(t:exe_path()) end)() => true , "df"
(function() local t = sys.task0('/bin/df') t:set_work_dir('/var') return t:set_exe_path('df'), cut(t:exe_path()) end)() => true , "df"
sys.task0('/bin/df', 5, 2.5):args() => {1="5", 2="2.5"}MT
(function() local t = sys.task0('/bin/df') return t:set_qos(25), t:qos() end)() => true , 25
sys.task0('/no/such'):launch() => false , "The file “such” doesn’t exist."
]=]
CWD = lfs.currentdir():gsub('/$', '') cut = function(s) return (s:gsub('^' .. CWD:gsub('%p', '%%%0') .. '/', 'CWD/')) end
check [=[
sys.task('df'):exe_path() => ?
(function() local t = sys.task('/bin/df') return t:set_exe_path('df'), cut(t:exe_path()) end)() => true , "CWD/df"
(function() local t = sys.task('/bin/df') t:set_work_dir('/var') return t:set_exe_path('df'), cut(t:exe_path()) end)() => true , "CWD/df"
sys.task('/bin/df', 5, 2.5):args() => {1="5", 2="2.5"}MT
(function() local t = sys.task('/bin/df') return t:set_qos(25), t:qos() end)() => true , 25
sys.task('/no/such'):launch() => false , "The file “such” couldn’t be opened because there is no such file."
]=]
hello = function() local p = sys.task('/bin/df'):stdin() p:write('hello world') return p end ended = function() local p = hello() p:wclose() return p end
check [=[
hello():read(5) => "hello"
hello():read(2.0) => "he"
hello():read(11) => "hello world"
hello():read() => "hello world"
hello():read('nb') => "hello world"
ended():read(20) => "hello world"
ended():read(20.0) => "hello world"
(function() local p = ended() return p:read(5), p:read(1), p:read(), p:read() end)() => "hello" , " " , "world" , ""
(function() local p = ended() return p:read(0), p:read('nb') end)() => "" , "hello world"
]=]
two = function(f) return f(sys.task0('/bin/df', '/')), f(sys.task('/bin/df', '/')) end one = function(k, f) local t = sys[k]('/bin/df', '/') return f(t) end hello = function() local p = sys.task('/bin/df'):stdin() p:write('hello world') return p end
check [=[
one('task', function(t) t:release() local ok, e = pcall(function() return (t:pid()) end) return ok, e end) => false , "[string \"return one('task', function(t) t:release() lo...\"]:1: calling 'pid' on bad self (task is destroyed)"
one('task0', function(t) t:release() local ok, e = pcall(function() return (t:pid()) end) return ok, e end) => false , "[string \"return one('task0', function(t) t:release() l...\"]:1: calling 'pid' on bad self (task is destroyed)"
one('task', function(t) t:release() local o = {} for _, n in ipairs { 'args', 'env', 'exe_path', 'getpid', 'is_running', 'launch', 'pid', 'qos', 'release', 'stdin', 'termination_status', 'wait_until_exit', 'work_dir', 'uid' } do local r = table.pack(pcall(t[n], t)) o[#o + 1] = n .. ':' .. tostring(r[1]) .. ':' .. tostring(r[2]) end return table.concat(o, ' ; ') end) => "args:false:bad argument #1 to '?' (task is destroyed) ; env:false:bad argument #1 to '?' (task is destroyed) ; exe_path:false:bad argument #1 to '?' (task is destroyed) ; getpid:false:bad argument #1 to '?' (task is destroyed) ; is_running:false:bad argument #1 to '?' (task is destroyed) ; launch:false:bad argument #1 to '?' (task is destroyed) ; pid:false:bad argument #1 to '?' (task is destroyed) ; qos:false:bad argument #1 to '?' (task is destroyed) ; release:true:nil ; stdin:false:bad argument #1 to '?' (task is destroyed) ; termination_status:false:bad argument #1 to '?' (task is destroyed) ; wait_until_exit:false:bad argument #1 to '?' (task is destroyed) ; work_dir:false:bad argument #1 to '?' (task is destroyed) ; uid:false:bad argument #1 to '?' (task is destroyed)"
one('task0', function(t) t:release() local o = {} for _, n in ipairs { 'args', 'env', 'exe_path', 'getpid', 'is_running', 'launch', 'pid', 'qos', 'release', 'stdin', 'termination_status', 'wait_until_exit', 'work_dir' } do local r = table.pack(pcall(t[n], t)) o[#o + 1] = n .. ':' .. tostring(r[1]) .. ':' .. tostring(r[2]) end return table.concat(o, ' ; ') end) => "args:false:bad argument #1 to '?' (task is destroyed) ; env:false:bad argument #1 to '?' (task is destroyed) ; exe_path:false:bad argument #1 to '?' (task is destroyed) ; getpid:false:bad argument #1 to '?' (task is destroyed) ; is_running:false:bad argument #1 to '?' (task is destroyed) ; launch:false:bad argument #1 to '?' (task is destroyed) ; pid:false:bad argument #1 to '?' (task is destroyed) ; qos:false:bad argument #1 to '?' (task is destroyed) ; release:true:nil ; stdin:false:bad argument #1 to '?' (task is destroyed) ; termination_status:false:bad argument #1 to '?' (task is destroyed) ; wait_until_exit:false:bad argument #1 to '?' (task is destroyed) ; work_dir:false:bad argument #1 to '?' (task is destroyed)"
one('task', function(t) t:set_env({ A = 'x', B = 5, C = 1.5 }) return t:env() end) => {A="x", B=5, C=f:1.5}
one('task0', function(t) t:set_env({ A = 'x', B = 5, C = 1.5 }) return t:env() end) => {A="x", B=5, C=f:1.5}
one('task', function(t) return t:set_env({ A = true }), t:env() end) => true , {A=true}
one('task0', function(t) return t:set_env({ A = true }), t:env() end) => true , {A=true}
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
