-- File functions of path, path.fs, lfs, posix, io and file_manager on a folder of its own: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
do local t = os.tmpname() os.remove(t) lfs.mkdir(t) MATRIX_D = t .. '/cb_matrix_d' end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_matrix_d'
do local S0 = S function S(v, d) if type(v) == 'string' then v = v:gsub('/private' .. D:gsub('%p', '%%%0'), '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>') end return S0(v, d) end end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function put(p, s) local f = assert(io.open(p, 'w')) f:write(s) f:close() return p end
function get(p) local f = io.open(p) if not f then return nil end local s = f:read('a') f:close() return s end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
px = require 'posix'
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
lfs.mkdir(D) => true
#D > 5 => true
put(D .. '/a.txt', 'one two') => "<D>/a.txt"
require('path').isfile(D .. '/a.txt'), require('path').isdir(D), require('path').isfile(D .. '/none'), require('path').isdir(D .. '/none') => "<D>/a.txt" , "<D>" , false , false
require('path').exists(D .. '/a.txt'), require('path').exists(D .. '/none') => "<D>/a.txt" , false
require('path').size(D .. '/a.txt'), require('path').getsize(D .. '/a.txt') => 7 , 7
require('path').size(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path').islink(D .. '/a.txt'), require('path').islink(D .. '/none') => false , false
T(require('path').mtime(D .. '/a.txt'), require('path').getmtime(D .. '/a.txt'), require('path').atime(D .. '/a.txt'), require('path').getatime(D .. '/a.txt'), require('path').ctime(D .. '/a.txt'), require('path').getctime(D .. '/a.txt')) => "number number number number number number"
T(require('path').mdate(D .. '/a.txt'), require('path').adate(D .. '/a.txt'), require('path').cdate(D .. '/a.txt')) => "table table table"
require('path').mtime(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path').attrib(D .. '/a.txt', 'size') => 7
type(require('path').attrib(D .. '/a.txt')) => "table"
require('path').attrib(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path').mkdir(D .. '/m/n/o'), require('path').isdir(D .. '/m/n/o') => ?
require('path').mkdir(D .. '/m') => ?
require('path').rmdir(D .. '/m/n/o') -- SAFE_PATH => ?
require('path').rmdir(D .. '/none') -- SAFE_PATH => nil , "No such file or directory" , 2
require('path').rmdir(D .. '/m/n') -- SAFE_PATH => ?
require('path').rmdir(D .. '/m') -- SAFE_PATH => ?
require('path').copy(D .. '/a.txt', D .. '/b.txt'), get(D .. '/b.txt') => true , "one two"
require('path').copy(D .. '/none', D .. '/c.txt') => nil , "<D>/none: No such file or directory"
require('path').copy(D .. '/a.txt', D .. '/s/t/c.txt') => ?
require('path').copy(D .. '/a.txt', D .. '/s/t/c.txt', { recurse = true }) => ?
require('path').rename(D .. '/b.txt', D .. '/c.txt'), require('path').exists(D .. '/b.txt'), get(D .. '/c.txt') => true , false , "one two"
require('path').rename(D .. '/none', D .. '/d.txt') => nil , "No such file or directory" , 2
require('path').remove(D .. '/c.txt'), require('path').exists(D .. '/c.txt') -- SAFE_PATH => true , false
require('path').remove(D .. '/none') -- SAFE_PATH => nil , "<D>/none: No such file or directory" , 2
require('path').touch(D .. '/t.txt'), require('path').exists(D .. '/t.txt') => nil , false
require('path').touch(D .. '/t.txt', 1000000), require('path').mtime(D .. '/t.txt') => nil , nil , "cannot obtain information from file '<D>/t.txt': No such file or directory" , 2
require('path').touch(D .. '/t.txt', 1000000, 2000000), require('path').atime(D .. '/t.txt'), require('path').mtime(D .. '/t.txt') => nil , nil , nil , "cannot obtain information from file '<D>/t.txt': No such file or directory" , 2
require('path').remove(D .. '/t.txt') -- SAFE_PATH => nil , "<D>/t.txt: No such file or directory" , 2
(function() local o = {} require('path').each(D .. '/*.txt', function(p, m) o[#o + 1] = p .. '|' .. tostring(m) end) return o end)() => {1="<D>/a.txt|nil"}
(function() local o = {} for p, m in require('path').each(D .. '/*.txt', 'fz') do o[#o + 1] = p .. '|' .. tostring(m) end return o end)() => {1="<D>/a.txt|7"}
(function() local o = {} for p in require('path').each(D .. '/none*') do o[#o + 1] = p end return o end)() => {}
(function() local o = {} require('path').each(D .. '/*', 'n', function(p) o[#o + 1] = p end, { skipdirs = true }) return o end)() => {1="a.txt"}
pcall(require('path').each) => false , "/var/mobile/Media/1ferver/lua/path.lua:388: attempt to index a nil value (local 'opt')"
(function() local c = require('path').currentdir() local ok, e = require('path').chdir(D) local n = require('path').currentdir() require('path').chdir(c) return type(c), ok, e, n end)() => "string" , true , nil , "<D>"
require('path').chdir(D .. '/none') => nil , "Unable to change working directory to '<D>/none'\nNo such file or directory\n"
require('path').fullpath(D .. '/x/../a.txt') => "<D>/a.txt"
require('path').abspath(D .. '/a.txt'), type(require('path').abspath('a')) => "<D>/a.txt" , "string"
require('path').quote('a b'), require('path').quote('a'), require('path').unquote('"a b"'), require('path').unquote('a') => "\"a b\"" , "a" , "a b" , "a"
require('path').has_dir_end('a/'), require('path').has_dir_end('a'), require('path').ensure_dir_end('a'), require('path').ensure_dir_end('a/'), require('path').remove_dir_end('a/'), require('path').remove_dir_end('a') => true , nil , "a/" , "a/" , "a" , "a"
require('path').normolize_sep('a\\b/c'), require('path').normalize_sep and require('path').normalize_sep('a\\b/c') => "a/b/c" , "a/b/c"
require('path').split('/a/b.c'), require('path').split('b') => "/a" , "" , "b"
require('path').splitpath('/a/b.c') => "/a" , "b.c"
require('path').splitroot('/a/b.c') => "a" , "b.c"
require('path').splitdrive('/a/b.c') => "" , "/a/b.c"
require('path').root('/a/b.c'), require('path').root('a/b') => "a" , ""
require('path').isunc('/a'), require('path').isunc('\\\\s\\d') => false , false
require('path').isempty(D .. '/s'), require('path').isempty(D .. '/s/t') => ?
type(require('path').user_home()), type(require('path').tmpdir()), type(require('path').tmpname()) => "string" , "string" , "string"
require('path').join_('a', 'b') => "a/b"
require('path').join('a', '/b', 'c') => "/b/c"
require('path').size() => ?
require('path').copy() => ?
require('path').remove() -- SAFE_PATH => ?
require('path').mkdir() => ?
require('path').rename() => ?
require('path').remove(D .. '/s/t/c.txt') -- SAFE_PATH => ?
require('path').rmdir(D .. '/s/t') -- SAFE_PATH => ?
require('path').rmdir(D .. '/s') -- SAFE_PATH => ?
require('path.module').isfile(D .. '/a.txt'), require('path.module').isdir(D), require('path.module').isfile(D .. '/none'), require('path.module').isdir(D .. '/none') => "<D>/a.txt" , "<D>" , false , false
require('path.module').exists(D .. '/a.txt'), require('path.module').exists(D .. '/none') => "<D>/a.txt" , false
require('path.module').size(D .. '/a.txt'), require('path.module').getsize(D .. '/a.txt') => 7 , 7
require('path.module').size(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path.module').islink(D .. '/a.txt'), require('path.module').islink(D .. '/none') => false , false
T(require('path.module').mtime(D .. '/a.txt'), require('path.module').getmtime(D .. '/a.txt'), require('path.module').atime(D .. '/a.txt'), require('path.module').getatime(D .. '/a.txt'), require('path.module').ctime(D .. '/a.txt'), require('path.module').getctime(D .. '/a.txt')) => "number number number number number number"
T(require('path.module').mdate(D .. '/a.txt'), require('path.module').adate(D .. '/a.txt'), require('path.module').cdate(D .. '/a.txt')) => "table table table"
require('path.module').mtime(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path.module').attrib(D .. '/a.txt', 'size') => 7
type(require('path.module').attrib(D .. '/a.txt')) => "table"
require('path.module').attrib(D .. '/none') => nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path.module').mkdir(D .. '/m/n/o'), require('path.module').isdir(D .. '/m/n/o') => ?
require('path.module').mkdir(D .. '/m') => ?
require('path.module').rmdir(D .. '/m/n/o') -- SAFE_PATH => ?
require('path.module').rmdir(D .. '/none') -- SAFE_PATH => nil , "No such file or directory" , 2
require('path.module').rmdir(D .. '/m/n') -- SAFE_PATH => ?
require('path.module').rmdir(D .. '/m') -- SAFE_PATH => ?
require('path.module').copy(D .. '/a.txt', D .. '/b.txt'), get(D .. '/b.txt') => true , "one two"
require('path.module').copy(D .. '/none', D .. '/c.txt') => nil , "<D>/none: No such file or directory"
require('path.module').copy(D .. '/a.txt', D .. '/s/t/c.txt') => ?
require('path.module').copy(D .. '/a.txt', D .. '/s/t/c.txt', { recurse = true }) => ?
require('path.module').rename(D .. '/b.txt', D .. '/c.txt'), require('path.module').exists(D .. '/b.txt'), get(D .. '/c.txt') => true , false , "one two"
require('path.module').rename(D .. '/none', D .. '/d.txt') => nil , "No such file or directory" , 2
require('path.module').remove(D .. '/c.txt'), require('path.module').exists(D .. '/c.txt') -- SAFE_PATH => true , false
require('path.module').remove(D .. '/none') -- SAFE_PATH => nil , "<D>/none: No such file or directory" , 2
require('path.module').touch(D .. '/t.txt'), require('path.module').exists(D .. '/t.txt') => nil , false
require('path.module').touch(D .. '/t.txt', 1000000), require('path.module').mtime(D .. '/t.txt') => nil , nil , "cannot obtain information from file '<D>/t.txt': No such file or directory" , 2
require('path.module').touch(D .. '/t.txt', 1000000, 2000000), require('path.module').atime(D .. '/t.txt'), require('path.module').mtime(D .. '/t.txt') => nil , nil , nil , "cannot obtain information from file '<D>/t.txt': No such file or directory" , 2
require('path.module').remove(D .. '/t.txt') -- SAFE_PATH => nil , "<D>/t.txt: No such file or directory" , 2
(function() local o = {} require('path.module').each(D .. '/*.txt', function(p, m) o[#o + 1] = p .. '|' .. tostring(m) end) return o end)() => {1="<D>/a.txt|nil"}
(function() local o = {} for p, m in require('path.module').each(D .. '/*.txt', 'fz') do o[#o + 1] = p .. '|' .. tostring(m) end return o end)() => {1="<D>/a.txt|7"}
(function() local o = {} for p in require('path.module').each(D .. '/none*') do o[#o + 1] = p end return o end)() => {}
(function() local o = {} require('path.module').each(D .. '/*', 'n', function(p) o[#o + 1] = p end, { skipdirs = true }) return o end)() => {1="a.txt"}
pcall(require('path.module').each) => false , "/var/mobile/Media/1ferver/lua/path.lua:388: attempt to index a nil value (local 'opt')"
(function() local c = require('path.module').currentdir() local ok, e = require('path.module').chdir(D) local n = require('path.module').currentdir() require('path.module').chdir(c) return type(c), ok, e, n end)() => "string" , true , nil , "<D>"
require('path.module').chdir(D .. '/none') => nil , "Unable to change working directory to '<D>/none'\nNo such file or directory\n"
require('path.module').fullpath(D .. '/x/../a.txt') => "<D>/a.txt"
require('path.module').abspath(D .. '/a.txt'), type(require('path.module').abspath('a')) => "<D>/a.txt" , "string"
require('path.module').quote('a b'), require('path.module').quote('a'), require('path.module').unquote('"a b"'), require('path.module').unquote('a') => "\"a b\"" , "a" , "a b" , "a"
require('path.module').has_dir_end('a/'), require('path.module').has_dir_end('a'), require('path.module').ensure_dir_end('a'), require('path.module').ensure_dir_end('a/'), require('path.module').remove_dir_end('a/'), require('path.module').remove_dir_end('a') => true , nil , "a/" , "a/" , "a" , "a"
require('path.module').normolize_sep('a\\b/c'), require('path.module').normalize_sep and require('path.module').normalize_sep('a\\b/c') => "a/b/c" , "a/b/c"
require('path.module').split('/a/b.c'), require('path.module').split('b') => "/a" , "" , "b"
require('path.module').splitpath('/a/b.c') => "/a" , "b.c"
require('path.module').splitroot('/a/b.c') => "a" , "b.c"
require('path.module').splitdrive('/a/b.c') => "" , "/a/b.c"
require('path.module').root('/a/b.c'), require('path.module').root('a/b') => "a" , ""
require('path.module').isunc('/a'), require('path.module').isunc('\\\\s\\d') => false , false
require('path.module').isempty(D .. '/s'), require('path.module').isempty(D .. '/s/t') => ?
type(require('path.module').user_home()), type(require('path.module').tmpdir()), type(require('path.module').tmpname()) => "string" , "string" , "string"
require('path.module').join_('a', 'b') => "a/b"
require('path.module').join('a', '/b', 'c') => "/b/c"
require('path.module').size() => ?
require('path.module').copy() => ?
require('path.module').remove() -- SAFE_PATH => ?
require('path.module').mkdir() => ?
require('path.module').rename() => ?
require('path.module').remove(D .. '/s/t/c.txt') -- SAFE_PATH => ?
require('path.module').rmdir(D .. '/s/t') -- SAFE_PATH => ?
require('path.module').rmdir(D .. '/s') -- SAFE_PATH => ?
K(require('path.fs')) => str#417:"DIR_SEP:string atime:function attributes:function chdir:function copy:function c"
require('path.fs').isfile(D .. '/a.txt'), require('path.fs').isdir(D), require('path.fs').exists(D .. '/a.txt'), require('path.fs').exists(D .. '/none'), require('path.fs').islink(D .. '/a.txt'), require('path.fs').size(D .. '/a.txt') => "<D>/a.txt" , "<D>" , "<D>/a.txt" , false , false , 7
require('path.fs').isfile(D .. '/none'), require('path.fs').isdir(D .. '/none'), require('path.fs').size(D .. '/none') => false , false , nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
T(require('path.fs').mtime(D .. '/a.txt'), require('path.fs').atime(D .. '/a.txt'), require('path.fs').ctime(D .. '/a.txt')), require('path.fs').ctime(D .. '/none') => "number number number" , nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path.fs').copy(D .. '/a.txt', D .. '/f1'), get(D .. '/f1') => true , "one two"
require('path.fs').copy(D .. '/none', D .. '/f2') => nil , "<D>/none: No such file or directory"
require('path.fs').move(D .. '/f1', D .. '/f3'), require('path.fs').exists(D .. '/f3') -- SAFE_PATH => true , "<D>/f3"
require('path.fs').move(D .. '/none', D .. '/f4') -- SAFE_PATH => nil , "No such file or directory" , 2
require('path.fs').remove(D .. '/f3') -- SAFE_PATH => true
require('path.fs').remove(D .. '/none') -- SAFE_PATH => nil , "<D>/none: No such file or directory" , 2
require('path.fs').mkdir(D .. '/k'), require('path.fs').mkdir(D .. '/k'), require('path.fs').isdir(D .. '/k') => true , nil , "<D>/k"
require('path.fs').rmdir(D .. '/k'), require('path.fs').isdir(D .. '/k') -- SAFE_PATH => true , false
require('path.fs').rmdir(D .. '/k') -- SAFE_PATH => nil , "No such file or directory" , 2
(function() local o = {} require('path.fs').foreach(D .. '/*', function(p) o[#o + 1] = p end) return o end)() => {1="<D>/a.txt"}
(function() local o = {} require('path.fs').each(D .. '/*', function(p) o[#o + 1] = p end) return o end)() => {1="<D>/a.txt"}
(function() local o = {} for p in require('path.fs').each(D .. '/*') do o[#o + 1] = p end return o end)() => {1="<D>/a.txt"}
(function() local o = {} require('path.fs').each_impl { file = D .. '/*', callback = function(p) o[#o + 1] = p end, param = 'f' } return o end)() => {1="<D>/a.txt"}
type(require('path.fs').tmpdir()), require('path.fs').setmode() => ERR "[string \"return type(require('path.fs').tmpdir()), req...\"]:1: bad argument #1 to 'setmode' (FILE* expected, got no value)"
require('path.fs').touch(D .. '/z', 5, 6), require('path.fs').mtime(D .. '/z') => nil , nil , "cannot obtain information from file '<D>/z': No such file or directory" , 2
require('path.fs').remove(D .. '/z') -- SAFE_PATH => nil , "<D>/z: No such file or directory" , 2
K(require('path.lfs.fs')) => str#417:"DIR_SEP:string atime:function attributes:function chdir:function copy:function c"
require('path.lfs.fs').isfile(D .. '/a.txt'), require('path.lfs.fs').isdir(D), require('path.lfs.fs').exists(D .. '/a.txt'), require('path.lfs.fs').exists(D .. '/none'), require('path.lfs.fs').islink(D .. '/a.txt'), require('path.lfs.fs').size(D .. '/a.txt') => "<D>/a.txt" , "<D>" , "<D>/a.txt" , false , false , 7
require('path.lfs.fs').isfile(D .. '/none'), require('path.lfs.fs').isdir(D .. '/none'), require('path.lfs.fs').size(D .. '/none') => false , false , nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
T(require('path.lfs.fs').mtime(D .. '/a.txt'), require('path.lfs.fs').atime(D .. '/a.txt'), require('path.lfs.fs').ctime(D .. '/a.txt')), require('path.lfs.fs').ctime(D .. '/none') => "number number number" , nil , "cannot obtain information from file '<D>/none': No such file or directory" , 2
require('path.lfs.fs').copy(D .. '/a.txt', D .. '/f1'), get(D .. '/f1') => true , "one two"
require('path.lfs.fs').copy(D .. '/none', D .. '/f2') => nil , "<D>/none: No such file or directory"
require('path.lfs.fs').move(D .. '/f1', D .. '/f3'), require('path.lfs.fs').exists(D .. '/f3') -- SAFE_PATH => true , "<D>/f3"
require('path.lfs.fs').move(D .. '/none', D .. '/f4') -- SAFE_PATH => nil , "No such file or directory" , 2
require('path.lfs.fs').remove(D .. '/f3') -- SAFE_PATH => true
require('path.lfs.fs').remove(D .. '/none') -- SAFE_PATH => nil , "<D>/none: No such file or directory" , 2
require('path.lfs.fs').mkdir(D .. '/k'), require('path.lfs.fs').mkdir(D .. '/k'), require('path.lfs.fs').isdir(D .. '/k') => true , nil , "<D>/k"
require('path.lfs.fs').rmdir(D .. '/k'), require('path.lfs.fs').isdir(D .. '/k') -- SAFE_PATH => true , false
require('path.lfs.fs').rmdir(D .. '/k') -- SAFE_PATH => nil , "No such file or directory" , 2
(function() local o = {} require('path.lfs.fs').foreach(D .. '/*', function(p) o[#o + 1] = p end) return o end)() => {1="<D>/a.txt"}
(function() local o = {} require('path.lfs.fs').each(D .. '/*', function(p) o[#o + 1] = p end) return o end)() => {1="<D>/a.txt"}
(function() local o = {} for p in require('path.lfs.fs').each(D .. '/*') do o[#o + 1] = p end return o end)() => {1="<D>/a.txt"}
(function() local o = {} require('path.lfs.fs').each_impl { file = D .. '/*', callback = function(p) o[#o + 1] = p end, param = 'f' } return o end)() => {1="<D>/a.txt"}
type(require('path.lfs.fs').tmpdir()), require('path.lfs.fs').setmode() => ERR "[string \"return type(require('path.lfs.fs').tmpdir()),...\"]:1: bad argument #1 to 'setmode' (FILE* expected, got no value)"
require('path.lfs.fs').touch(D .. '/z', 5, 6), require('path.lfs.fs').mtime(D .. '/z') => nil , nil , "cannot obtain information from file '<D>/z': No such file or directory" , 2
require('path.lfs.fs').remove(D .. '/z') -- SAFE_PATH => nil , "<D>/z: No such file or directory" , 2
(function() local l = lfs.lock_dir(D) local s = l ~= nil l:free() return s end)() => true
(function() local l, e = lfs.lock_dir(D, 10) if not l then return l, e end local r = table.pack(l:free()) return T(l), r.n, r[1] end)() => "userdata" , 0 , nil
lfs.lock_dir(D .. '/none') => nil , "No such file or directory"
(function() local f = io.open(D .. '/a.txt', 'r+') local a, b = lfs.lock(f, 'w') local c, d = lfs.unlock(f) f:close() return a, b, c, d end)() => true , nil , true , nil
(function() local f = io.open(D .. '/a.txt', 'r') local a, b = lfs.lock(f, 'r', 0, 3) local c, d = lfs.unlock(f, 0, 3) f:close() return a, b, c, d end)() => true , nil , true , nil
(function() local f = io.open(D .. '/a.txt', 'r') local r = table.pack(pcall(lfs.lock, f, 'z')) f:close() return table.unpack(r, 1, r.n) end)() => false , "lock: invalid mode"
lfs.lock() => ERR "[string \"return lfs.lock()\"]:1: bad argument #1 to 'lock' (FILE* expected, got no value)"
lfs.unlock() => ERR "[string \"return lfs.unlock()\"]:1: bad argument #1 to 'unlock' (FILE* expected, got no value)"
lfs.lock('x', 'w') => ERR "[string \"return lfs.lock('x', 'w')\"]:1: bad argument #1 to 'lock' (FILE* expected, got string)"
(function() local f = io.open(D .. '/a.txt', 'r') local a, b, c = lfs.setmode(f, 'binary') f:close() return a, b, c end)() => true , "binary" , nil
(function() local f = io.open(D .. '/a.txt', 'r') local r = table.pack(pcall(lfs.setmode, f, 'q')) f:close() return table.unpack(r, 1, r.n) end)() => ?
lfs.setmode() => ERR "[string \"return lfs.setmode()\"]:1: bad argument #1 to 'setmode' (FILE* expected, got no value)"
(function() local d, o = select(2, lfs.dir(D)), 0 d:close() return T(d), (pcall(d.next, d)) end)() => "userdata" , false
file_manager_is_readable(D .. '/a.txt'), file_manager_is_readable(D .. '/none') => true , false
file_manager_is_writable(D .. '/a.txt'), file_manager_is_writable(D .. '/none') => true , false
file_manager_is_executable(D .. '/a.txt'), file_manager_is_executable(D) => false , true
file_manager_is_deletable(D .. '/a.txt'), file_manager_is_deletable(D .. '/none') => true , true
file_manager_is_readable() => ERR "[string \"return file_manager_is_readable()\"]:1: bad argument #1 to 'file_manager_is_readable' (string expected, got no value)"
file_manager_is_writable({}) => ERR "[string \"return file_manager_is_writable({})\"]:1: bad argument #1 to 'file_manager_is_writable' (string expected, got table)"
file_manager_mkdir_p(D .. '/p/q/r'), lfs.attributes(D .. '/p/q/r', 'mode') => true , "directory"
file_manager_mkdir_p(D .. '/p') => true
file_manager_mkdir_p(D .. '/a.txt/x') == true => false
file_manager_mkdir_p() => ERR "[string \"return file_manager_mkdir_p()\"]:1: bad argument #1 to 'file_manager_mkdir_p' (string expected, got no value)"
file_manager_remove(D .. '/p'), lfs.attributes(D .. '/p', 'mode') -- SAFE_PATH => true , nil , "cannot obtain information from file '<D>/p': No such file or directory" , 2
(function() local a, b = file_manager_remove(D .. '/none') return a, type(b) end)() -- SAFE_PATH => false , "string"
(pcall(file_manager_remove)) -- SAFE_PATH => false
(function() local o = io.output() io.output(D .. '/io') local a = io.write('l1\n', 2, '\n') == io.output() local b = io.flush() local c = io.close() io.output(o) return a, T(b), c, get(D .. '/io') end)() => true , "boolean" , true , "l1\n2\n"
(function() local o = io.input() io.input(D .. '/io') local a, b, c = io.read(), io.read('n'), io.read('a') io.close(io.input()) io.input(o) return a, b, c end)() => "l1" , 2 , "\n"
(function() local o = io.input() io.input(D .. '/io') local a, b = io.read(2, 'L') io.close(io.input()) local e = table.pack(pcall(io.read)) io.input(o) return a, b, table.unpack(e, 1, e.n) end)() => "l1" , "\n" , false , "standard input file is closed"
io.input(D .. '/none') => ERR "[string \"return io.input(D .. '/none')\"]:1: cannot open file '<D>/none' (No such file or directory)"
io.output(D .. '/none/x') => ERR "[string \"return io.output(D .. '/none/x')\"]:1: cannot open file '<D>/none/x' (No such file or directory)"
io.write({}) => ERR "[string \"return io.write({})\"]:1: bad argument #1 to 'write' (string expected, got table)"
io.read('q') => ERR "[string \"return io.read('q')\"]:1: bad argument #1 to 'read' (invalid format)"
(function() local f = io.open(D .. '/io') local a = tostring(f):match('^file %(0x') f:close() return a, tostring(f) end)() => "file (0x" , "file (closed)"
io.close(5) => ERR "[string \"return io.close(5)\"]:1: bad argument #1 to 'close' (FILE* expected, got number)"
px.chmod(D .. '/a.txt', 'rw-r--r--'), px.stat(D .. '/a.txt').mode => 0 , "rw-r--r--"
px.chmod(D .. '/a.txt', 'u+x'), px.stat(D .. '/a.txt').mode => 0 , "rwxr--r--"
px.chmod(D .. '/none', 'rw-r--r--') => nil , "<D>/none: No such file or directory" , 2
px.chmod(D .. '/a.txt', 'zz') => ERR "bad argument #2 to 'chmod' (bad mode)"
require('posix.sys.stat').chmod(D .. '/a.txt', 420), require('posix.sys.stat').stat(D .. '/a.txt').st_mode & 511 => 0 , 420
require('posix.sys.stat').chmod(D .. '/none', 420) => nil , "<D>/none: No such file or directory" , 2
require('posix.sys.stat').chmod(D .. '/a.txt', 'x') => ERR "[string \"return require('posix.sys.stat').chmod(D .. '...\"]:1: bad argument #2 to 'chmod' (integer expected, got string)"
(function() local s = require('posix.sys.stat') local m = s.stat(D .. '/a.txt').st_mode return s.S_ISREG(m), s.S_ISDIR(m), s.S_ISLNK(m), s.S_ISCHR(m), s.S_ISBLK(m), s.S_ISFIFO(m), s.S_ISSOCK(m) end)() => 1 , 0 , 0 , 0 , 0 , 0 , 0
px.S_ISREG and px.S_ISREG(px.S_IFREG or 32768), px.S_ISCHR(8192), px.S_ISBLK(24576), px.S_ISFIFO(4096), px.S_ISLNK(40960), px.S_ISSOCK(49152) => 1 , 1 , 1 , 1 , 1 , 1
K(require('posix.sys.stat').stat(D)) => "st_atime:number st_blksize:number st_blocks:number st_ctime:number st_dev:number st_gid:number st_ino:number st_mode:number st_mtime:number st_nlink:number st_rdev:number st_size:number st_uid:number"
require('posix.sys.stat').stat(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
require('posix.sys.stat').mkdir(D .. '/pd', 493), px.stat(D .. '/pd').mode => 0 , "rwxr-xr-x"
require('posix.sys.stat').mkdir(D .. '/pd') => nil , "<D>/pd: File exists" , 17
px.rmdir(D .. '/pd') -- SAFE_PATH => 0
px.rmdir(D .. '/pd') -- SAFE_PATH => nil , "<D>/pd: No such file or directory" , 2
require('posix.sys.stat').mkfifo(D .. '/ff', 420), px.stat(D .. '/ff').type => 0 , "fifo"
require('posix.sys.stat').mkfifo(D .. '/ff', 420) => nil , "<D>/ff: File exists" , 17
px.unlink(D .. '/ff') -- SAFE_PATH => 0
px.unlink(D .. '/ff') -- SAFE_PATH => nil , "<D>/ff: No such file or directory" , 2
(function() local s = require('posix.sys.stat') local a = s.umask(18) local b = s.umask(a) return b end)() => 18
(function() local s = require('posix.compat') local a = s.umask() local b = s.umask('rwxr-xr-x') s.umask(a) return a, b end)() => ?
(function() local s = require('posix.sys.stat') local fd = px.open(D .. '/a.txt', px.O_RDONLY) local r = K(s.fstat(fd)) px.close(fd) return r end)() => "st_atime:number st_blksize:number st_blocks:number st_ctime:number st_dev:number st_gid:number st_ino:number st_mode:number st_mtime:number st_nlink:number st_rdev:number st_size:number st_uid:number"
require('posix.sys.stat').fstat(-1) => nil , "fstat: Bad file descriptor" , 9
px.link(D .. '/a.txt', D .. '/hl'), get(D .. '/hl') => 0 , "one two"
px.link(D .. '/none', D .. '/hl2') => nil , "No such file or directory" , 2
px.link(D .. '/a.txt', D .. '/sl', true), px.readlink(D .. '/sl') => 0 , "<D>/a.txt"
px.readlink(D .. '/a.txt') => nil , "<D>/a.txt: not a symbolic link" , 22
px.lstat and px.lstat(D .. '/sl').type => nil
px.realpath(D .. '/sl'), px.realpath(D .. '/none') => "<D>/a.txt" , nil , "realpath: No such file or directory" , 2
px.unlink(D .. '/hl'), px.unlink(D .. '/sl') -- SAFE_PATH => 0 , 0
require('posix.unistd').linkat and T(require('posix.unistd').linkat) => "function"
px.rename(D .. '/a.txt', D .. '/a2'), px.rename(D .. '/a2', D .. '/a.txt'), px.rename(D .. '/none', D .. '/a3') => 0 , 0 , nil , "No such file or directory" , 2
px.truncate(D .. '/io', 3), get(D .. '/io') => 0 , "l1\n"
px.truncate(D .. '/none', 3) => nil , "No such file or directory" , 2
(function() local fd = px.open(D .. '/io', px.O_RDWR) local a = table.pack(px.ftruncate(fd, 1)) local b = table.pack(px.fsync(fd)) px.close(fd) return a[1], a.n, b[1], b.n, get(D .. '/io') end)() => 0 , 1 , 0 , 1 , "l"
px.ftruncate(-1, 1) => nil , "Bad file descriptor" , 9
px.fsync(-1) => nil , "Bad file descriptor" , 9
px.sync() => (none)
(function() local fd = px.creat(D .. '/cr', 'rw-------') local n = px.write(fd, 'abc') px.close(fd) return T(fd), n, get(D .. '/cr'), px.stat(D .. '/cr').mode end)() => "number" , 3 , "abc" , "rw-------"
(function() local fd = require('posix.compat').creat(D .. '/cr', 'rw-r--r--') px.close(fd) return T(fd), get(D .. '/cr') end)() => "number" , ""
px.creat(D .. '/none/x', 'rw-------') => nil , "<D>/none/x: No such file or directory" , 2
(function() local fd, p = px.mkstemp(D .. '/tXXXXXX') px.close(fd) local ok = px.unlink(p) return T(fd), #p - #D, ok end)() -- SAFE_PATH => "number" , 8 , 0
(function() local p = px.mkdtemp(D .. '/dXXXXXX') local ok = px.rmdir(p) return #p - #D, ok end)() -- SAFE_PATH => ?
px.mkdtemp(D .. '/none/dXXXXXX') => ?
px.mkstemp(D .. '/none/dXXXXXX') => nil , "<D>/none/dXXXXXX: No such file or directory" , 2
(function() local fd = px.open(D .. '/cr', px.O_RDWR) local f = px.fdopen(fd, 'r+') local n = px.fileno(f) f:write('fd') f:close() return n == fd, get(D .. '/cr') end)() => true , "fd"
px.fdopen(-1, 'r') => nil , "fdopen: Bad file descriptor" , 9
px.fileno('x') => ERR "[string \"return px.fileno('x')\"]:1: bad argument #1 to 'fileno' (FILE* expected, got string)"
(function() local a = px.open(D .. '/cr', px.O_RDONLY) local b = px.dup(a) local c = px.dup2(a, b) local r = px.read(b, 10) px.close(a) px.close(b) return b ~= a, c == b, r end)() => true , true , "fd"
px.dup(-1) => nil , "Bad file descriptor" , 9
px.dup2(-1, 5) => nil , "Bad file descriptor" , 9
px.access(D .. '/a.txt'), px.access(D .. '/a.txt', 'rw'), px.access(D .. '/none') => 0 , 0 , nil , "<D>/none: No such file or directory" , 2
px.euidaccess and T(px.euidaccess) => "function"
px.utime(D .. '/a.txt', 1000, 2000), px.stat(D .. '/a.txt').mtime, px.stat(D .. '/a.txt').atime => 0 , 1000 , 2000
require('posix.utime').utime(D .. '/a.txt', 1000, 2000), require('posix.sys.stat').stat(D .. '/a.txt').st_mtime => 0 , 1000
require('posix.utime').utime(D .. '/none', 1000) => nil , "<D>/none: No such file or directory" , 2
table.concat((function(t) table.sort(t) return t end)(px.dir(D)), ' ') => ". .. a.txt cr io"
px.dir(D .. '/none') => ERR "[string \"return px.dir(D .. '/none')\"]:1: bad argument #1 to 'dir' (<D>/none: No such file or directory)"
(function() local o = {} for f in px.files(D) do o[#o + 1] = f end table.sort(o) return table.concat(o, ' ') end)() => ". .. a.txt cr io"
(function() local d = require('posix.dirent') local a, o = d.dir(D), {} for f in d.files(D) do o[#o + 1] = f end return #a == #o end)() => true
pcall(function() return px.files(D .. '/none')() end) => false , "[string \"return pcall(function() return px.files(D .. ...\"]:1: bad argument #1 to 'files' (<D>/none: No such file or directory)"
px.glob(D .. '/*.txt') => {1="<D>/a.txt"}
px.glob(D .. '/zz*') => ?
require('posix.glob').glob(D .. '/*.txt', 0) => {1="<D>/a.txt"}
require('posix.glob').glob(D .. '/zz*', 0) => ?
(function() local c = px.getcwd() local a = px.chdir(D) local n = px.getcwd() px.chdir(c) return a, n end)() => 0 , "<D>"
px.chdir(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
px.basename(D), px.dirname(D .. '/a.txt'), require('posix.libgen').dirname('/a/b/'), require('posix.libgen').basename('/a/b/') => "cb_matrix_d" , "<D>" , "/a" , "b"
px.fnmatch('*.txt', 'a.txt'), px.fnmatch('*.txt', 'a.png') => true , false
require('posix.fnmatch').fnmatch('*.txt', 'a.txt'), require('posix.fnmatch').fnmatch('*.txt', 'a.png', 0) => 0 , 1
K(px.statvfs(D)) => "bavail:number bfree:number blocks:number bsize:number favail:number ffree:number files:number flag:number frsize:number fsid:number namemax:number"
K(require('posix.sys.statvfs').statvfs(D)) => "f_bavail:number f_bfree:number f_blocks:number f_bsize:number f_favail:number f_ffree:number f_files:number f_flag:number f_frsize:number f_fsid:number f_namemax:number"
require('posix.sys.statvfs').statvfs(D .. '/none') => nil , "<D>/none: No such file or directory" , 2
type(px.pathconf(D, 'NAME_MAX')), K(px.pathconf(D)) => "number" , "CHOWN_RESTRICTED:number LINK_MAX:number MAX_CANON:number MAX_INPUT:number NAME_MAX:number NO_TRUNC:number PATH_MAX:number PIPE_BUF:number VDISABLE:number"
px.pathconf(D, 'x') => ERR "bad argument #2 to 'pathconf' (invalid option 'x')"
require('posix.unistd').pathconf(D, require('posix.unistd')._PC_NAME_MAX) => 255
px.chown(D .. '/none', 501, 501) => nil , "<D>/none: No such file or directory" , 2
require('posix.unistd').lchown and require('posix.unistd').lchown(D .. '/none', 501, 501) => nil
px.unlink(D .. '/cr'), px.unlink(D .. '/io'), px.unlink(D .. '/a.txt') -- SAFE_PATH => 0 , 0 , 0
(function() local o = {} for f in lfs.dir(D) do o[#o + 1] = f end table.sort(o) return table.concat(o, ' ') end)() => ". .."
lfs.rmdir(D) -- SAFE_PATH => true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
