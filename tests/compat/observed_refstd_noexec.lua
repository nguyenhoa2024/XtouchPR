-- no_os_execute: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_noexec_d'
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
no_os_execute = require 'no_os_execute' file.mkdir_p(D .. '/e') put(D .. '/e/a.txt', 'aa') uid, gid = sys.getuid(), sys.getgid() mode = function(p) return lfs.symlinkattributes(D .. p, 'permissions') end
check [=[
no_os_execute._VERSION => "0.4.3"
no_os_execute.mkdir_p(D .. '/e/x/y/z'), lfs.attributes(D .. '/e/x/y/z', 'mode') => nil , "directory"
no_os_execute.mkdir_p(D .. '/e/x/y/z') => (none)
no_os_execute.mkdir_p(D .. '/e/a.txt/q') => (none)
no_os_execute.mkdir_p() => (none)
no_os_execute.cp_r(D .. '/e/a.txt', D .. '/e/b.txt'), get(D .. '/e/b.txt') => {} , "aa"
no_os_execute.cp_r(D .. '/e/x', D .. '/e/x2'), lfs.attributes(D .. '/e/x2/y/z', 'mode') => {} , "directory"
no_os_execute.cp_r(D .. '/e/none', D .. '/e/n2') => {1="No such file or directory \"<D>/e/none\""}
(no_os_execute.cp_r(D .. '/e/a.txt')) => ERR "[string \"return (no_os_execute.cp_r(D .. '/e/a.txt'))\"]:1: bad argument #2 to field 'cp_r' (string expected, got no value)"
no_os_execute.lchmod_r(D .. '/e/x', '0755'), mode('/e/x'), mode('/e/x/y/z') => nil , "rwxr-xr-x" , "rwxr-xr-x"
(no_os_execute.lchmod_r(D .. '/e/none', 448)) => ERR "[string \"return (no_os_execute.lchmod_r(D .. '/e/none'...\"]:1: bad argument #2 to 'lchmod_r' (mode value range 0000 ~ 7777, field range 0 ~ 7, got 0448)"
(no_os_execute.lchmod_r()) => ERR "[string \"return (no_os_execute.lchmod_r())\"]:1: bad argument #1 to field 'lchmod_r' (string expected, got no value)"
no_os_execute.lchown_r(D .. '/e/x', uid, gid) => (none)
no_os_execute.lchown_r(D .. '/e/none', uid, gid) => (none)
(no_os_execute.lchown_r()) => ERR "[string \"return (no_os_execute.lchown_r())\"]:1: bad argument #1 to field 'lchown_r' (string expected, got no value)"
(no_os_execute.lchownmod_r()) => ERR "[string \"return (no_os_execute.lchownmod_r())\"]:1: bad argument #1 to field 'lchownmod_r' (string expected, got no value)"
no_os_execute.clear_dirs(D .. '/e/x2'), lfs.attributes(D .. '/e/x2', 'mode'), lfs.attributes(D .. '/e/x2/y', 'mode') => {} , "directory" , nil , "cannot obtain information from file '<D>/e/x2/y': No such file or directory" , 2
no_os_execute.clear_dirs(D .. '/e/none') => {1="not a directory \"<D>/e/none\""}
no_os_execute.rm_rf(D .. '/e/x'), lfs.attributes(D .. '/e/x', 'mode') => {} , nil , "cannot obtain information from file '<D>/e/x': No such file or directory" , 2
no_os_execute.rm_rf(D .. '/e/none') => {1="<D>/e/none: No such file or directory \"<D>/e/none\""}
]=]
no_os_execute = require 'no_os_execute' file.mkdir_p(D .. '/e') put(D .. '/e/a.txt', 'aa') uid, gid = sys.getuid(), sys.getgid()
check [=[
(no_os_execute.mkdir_p({})) => ERR "[string \"return (no_os_execute.mkdir_p({}))\"]:1: bad argument #1 to field 'mkdir_p' (string expected, got table)"
pcall(no_os_execute.mkdir_p, {}) => false , "bad argument #1 to '?' (string expected, got table)"
(no_os_execute.clear_dirs({})) -- SAFE_PATH => ERR "[string \"return (no_os_execute.clear_dirs({})) -- SAFE...\"]:1: bad argument #1 to field 'clear_dirs' (string expected, got table)"
(no_os_execute.rm_rf({})) -- SAFE_PATH => ERR "[string \"return (no_os_execute.rm_rf({})) -- SAFE_PATH...\"]:1: bad argument #1 to field 'rm_rf' (string expected, got table)"
(no_os_execute.lchown_r(D .. '/e/a.txt', 'x', gid)) => ERR "[string \"return (no_os_execute.lchown_r(D .. '/e/a.txt...\"]:1: bad argument #2 to field 'lchown_r' (integer expected, got string)"
(no_os_execute.lchown_r(D .. '/e/a.txt', 1.5, gid)) => ERR "[string \"return (no_os_execute.lchown_r(D .. '/e/a.txt...\"]:1: bad argument #2 to field 'lchown_r' (integer expected, got float)"
(no_os_execute.lchmod_r(D .. '/e/a.txt', 9999)) => ERR "[string \"return (no_os_execute.lchmod_r(D .. '/e/a.txt...\"]:1: bad argument #2 to 'lchmod_r' (mode value range 0000 ~ 7777, got 9999)"
(no_os_execute.lchmod_r(D .. '/e/a.txt', 'x')) => ERR "[string \"return (no_os_execute.lchmod_r(D .. '/e/a.txt...\"]:1: bad argument #2 to field 'lchmod_r' (integer expected, got string)"
(no_os_execute.lchmod_r(D .. '/e/a.txt')) => ERR "[string \"return (no_os_execute.lchmod_r(D .. '/e/a.txt...\"]:1: bad argument #2 to field 'lchmod_r' (integer expected, got no value)"
pcall(no_os_execute.lchmod_r, D .. '/e/a.txt', 448) => false , "bad argument #2 to '?' (mode value range 0000 ~ 7777, field range 0 ~ 7, got 0448)"
(function() local f = no_os_execute.lchmod_r local r = f() return r end)() => ERR "[string \"return (function() local f = no_os_execute.lc...\"]:1: bad argument #1 to local 'f' (string expected, got no value)"
(function() local f = no_os_execute.lchmod_r local r = f(D .. '/e/a.txt', 448) return r end)() => ERR "[string \"return (function() local f = no_os_execute.lc...\"]:1: bad argument #2 to 'f' (mode value range 0000 ~ 7777, field range 0 ~ 7, got 0448)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
