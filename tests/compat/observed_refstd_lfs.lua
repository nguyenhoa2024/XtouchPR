-- lfs, path.fs and path.lfs.fs: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_lfs_d'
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
file.mkdir_p(D) put(D .. '/a.txt', 'hello') here = lfs.currentdir()
check [=[
lfs.link('a.txt', D .. '/ln', true), lfs.symlinkattributes(D .. '/ln', 'target') => true , "a.txt"
lfs.link(D .. '/a.txt', D .. '/hard'), get(D .. '/hard') => true , "hello"
lfs.link(D .. '/none', D .. '/hard2') => nil , "No such file or directory" , 2
lfs.link('a') => ERR "[string \"return lfs.link('a')\"]:1: bad argument #2 to 'link' (string expected, got no value)"
lfs.link() => ERR "[string \"return lfs.link()\"]:1: bad argument #1 to 'link' (string expected, got no value)"
lfs.touch(D .. '/a.txt', 1000000000, 1100000000), lfs.attributes(D .. '/a.txt', 'access'), lfs.attributes(D .. '/a.txt', 'modification') => true , 1000000000 , 1100000000
lfs.touch(D .. '/a.txt', 7), lfs.attributes(D .. '/a.txt', 'modification') => true , 7
type(lfs.currentdir()), lfs.currentdir() == here => "string" , true
(function() local n = {} local it, d = lfs.dir(D) while true do local x = d:next() if not x then break end n[#n + 1] = x end table.sort(n) return table.concat(n, ' ') end)() => ". .. a.txt hard ln"
(function() local it, d = lfs.dir(D) local a = type(d:next()) local r = table.pack(d:close()) return a, r.n, r[1], pcall(d.next, d) end)() => "string" , 0 , nil , false , "bad argument #1 to '?' (closed directory)"
(function() local it, d = lfs.dir(D) d:close() return select('#', d:close()) end)() => 0
(function() local l = lfs.lock_dir(D) local a = lfs.symlinkattributes(D .. '/lockfile.lfs', 'mode') local r = table.pack(l:free()) return a, r.n, r[1], lfs.symlinkattributes(D .. '/lockfile.lfs', 'mode') end)() => "link" , 0 , nil , nil , "cannot obtain information from file '<D>/lockfile.lfs': No such file or directory" , 2
(function() local l = lfs.lock_dir(D) l:free() return select('#', l:free()) end)() => 0
lfs.lock_dir(D .. '/none') => nil , "No such file or directory"
path.fs.attributes(D .. '/a.txt', 'size'), path.fs.attributes(D, 'mode') => 5 , "directory"
path.fs.attributes(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
path.fs.attributes() => ERR "[string \"return path.fs.attributes()\"]:1: bad argument #1 to 'attributes' (string expected, got no value)"
path.fs.currentdir() == here, type(path.fs.currentdir()) => true , "string"
(function() local n = {} for x in path.fs.dir(D) do n[#n + 1] = x end table.sort(n) return table.concat(n, ' ') end)() => ". .. a.txt hard ln"
path.fs.dir(D .. '/none') => ERR "[string \"return path.fs.dir(D .. '/none')\"]:1: cannot open <D>/none: No such file or directory"
path.fs.link('a.txt', D .. '/ln2', true), path.fs.symlinkattributes(D .. '/ln2', 'mode'), path.fs.symlinkattributes(D .. '/ln2', 'target') => true , "link" , "a.txt"
path.fs.symlinkattributes(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
path.fs.mkdir(D .. '/k') => true
path.fs.rmdir(D .. '/k') => true
path.fs.setmode(io.stdout, 'binary') => true , "binary"
path.fs.touch(D .. '/a.txt', 5, 6) => true
path.lfs.fs.attributes(D .. '/a.txt', 'size') => 5
path.lfs.fs.currentdir() == here => true
type(path.lfs.fs.dir(D)) => "function"
path.lfs.fs.link(D .. '/a.txt', D .. '/hard3') => true
path.lfs.fs.mkdir(D .. '/k') => true
path.lfs.fs.rmdir(D .. '/k') => true
path.lfs.fs.setmode(io.stdout, 'text') => true , "binary"
path.lfs.fs.symlinkattributes(D .. '/ln', 'mode') => "link"
path.lfs.fs.touch(D .. '/a.txt', 5, 6) => true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
