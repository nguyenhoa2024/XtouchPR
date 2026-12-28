-- FTP, http.new_proxy_session, sz.http, sz.i82.http and sz.ftp: what 1.3.8-20261225111225 answered to the same calls against a server on the PC (28 Dec 2026).
-- "?" = executed but not compared: only the original fails there (ftpPut with the file first), the order of cookies, or a listing of another folder.
MATRIX_D = os.getenv 'FTP_TMP' .. '/refstd' H, F = 'http://127.0.0.1:' .. os.getenv 'HTTP_PORT', 'ftp://127.0.0.1:' .. os.getenv 'FTP_PORT'
ftp.cmd(F .. '/', 'MKD dir') file.remove(MATRIX_D) file.mkdir_p(MATRIX_D .. '/ftpseed')
do local t = MATRIX_D .. '/seed' for k, v in pairs { ['a.txt'] = 'hello', ['del.txt'] = 'bye' } do file.writes(t, v) assert(ftp.upload(t, F .. '/' .. k)) end end
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_matrix_d'
do local S0 = S function S(v, d) if type(v) == 'string' then v = v:gsub('/private' .. D:gsub('%p', '%%%0'), '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>') end return S0(v, d) end end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function put(p, s) local f = assert(io.open(p, 'w')) f:write(s) f:close() return p end
function get(p) local f = io.open(p) if not f then return nil end local s = f:read('a') f:close() return s end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
local function M(n, sub) local m = require(n) return setmetatable(sub or {}, { __index = m }) end      -- modules under their own dotted names
cjson = M('cjson', { safe = require 'cjson.safe' }) sz = require 'sz' json2 = require 'json2' path = M('path', { fs = require 'path.fs', lfs = { fs = require 'path.lfs.fs' } })
local wrong, n = {}, 0
local function check(list)
  for l in list:gmatch('[^\n]+') do
    local e, want = l:match('^(.-) => (.*)$') local f = assert(load('return ' .. e)) local got = R(pcall(f)) n = n + 1
    got = got:gsub(F:gsub('%p', '%%%0'), '<F>'):gsub(H:gsub('%p', '%%%0'), '<H>')
    if want ~= '?' and got ~= want then wrong[#wrong + 1] = e .. '\n   original: ' .. want .. '\n   here:     ' .. got end
  end
end
Z = function(v) if type(v) == 'table' then for k in pairs(v) do if tostring(k):find('^speed') then v[k] = 0 end end end return v end
file.mkdir_p(D)
check [=[
ftp.list(F .. '/') => ?
ftp.size(F .. '/a.txt') => 5
ftp.size(F .. '/none.txt') => nil , "No such file `<F>/none.txt`."
ftp.rmf(F .. '/del.txt') => true
(function() local r = table.pack(ftpGet(F .. '/a.txt', D .. '/g.txt')) return r.n, r[1], Z(r[2]), file.reads(D .. '/g.txt') end)() => 2 , true , {resource_size=5, size_download=5, speed_download=0, start_pos=0} , "hello"
]=]
Z = function(v) if type(v) == 'table' then for k in pairs(v) do if tostring(k):find('^speed') then v[k] = 0 end end end return v end
file.mkdir_p(D)
put(D .. '/u.txt', 'url first')
check [=[
(function() local r = table.pack(ftpPut(F .. '/u1.txt', D .. '/u.txt')) return r.n, r[1], Z(r[2]), ftp.size(F .. '/u1.txt') end)() => 2 , true , {resource_size=9, size_upload=9, speed_upload=0, start_pos=0} , 9
]=]
Z = function(v) if type(v) == 'table' then for k in pairs(v) do if tostring(k):find('^speed') then v[k] = 0 end end end return v end
file.mkdir_p(D)
put(D .. '/u.txt', 'the file first')
check [=[
(function() local r = table.pack(ftpPut(D .. '/u.txt', F .. '/u2.txt')) return r.n, r[1], Z(r[2]), ftp.size(F .. '/u2.txt') end)() => ?
]=]
s = http.new_proxy_session({}) sum = function(c, h, b) local ok, j = pcall(json.decode, b) if not ok or type(j) ~= 'table' then j = {} end return c, type(h), type(b), #tostring(b) > 0, j.method, j.path, j.body end
check [=[
sum(s.get(H .. '/echo?a=1', 5)) => 200 , "string" , "string" , true , "GET" , "/echo?a=1" , ""
sum(s.delete(H .. '/echo', 5)) => 200 , "string" , "string" , true , "DELETE" , "/echo" , ""
sum(s.head(H .. '/echo', 5)) => 200 , "string" , "string" , false , nil , nil , nil
sum(s.options(H .. '/echo', 5)) => 200 , "string" , "string" , true , "OPTIONS" , "/echo" , ""
sum(s.trace(H .. '/echo', 5)) => 200 , "string" , "string" , true , "TRACE" , "/echo" , ""
sum(s.copy(H .. '/echo', 5)) => 200 , "string" , "string" , true , "COPY" , "/echo" , ""
sum(s.move(H .. '/echo', 5)) => 200 , "string" , "string" , true , "MOVE" , "/echo" , ""
sum(s.post(H .. '/echo', 5, {}, 'body p')) => 200 , "string" , "string" , true , "POST" , "/echo" , "body p"
sum(s.put(H .. '/echo', 5, {}, 'body q')) => 200 , "string" , "string" , true , "PUT" , "/echo" , "body q"
sum(s.request('GET', H .. '/echo', 5)) => 200 , "string" , "string" , true , "GET" , "/echo" , ""
(function() s.get(H .. '/setcookie', 5) local a = s.cookies_for_url(H .. '/') local b = http.cookies_for_url(H .. '/') return a, a == b, s.delete_cookies_for_url(H .. '/'), s.cookies_for_url(H .. '/') end)() => ?
]=]
s = http.new_proxy_session({})
check [=[
(function() local r = s.get_stream({ url = H .. '/noct', timeout = 5 }) local d = r:read(100) r:close() return d end)() => "noct"
]=]
sz = require 'sz' strip = function(...) local r = table.pack(...) for i = 1, r.n do if type(r[i]) == 'table' then r[i] = 'table:' .. tostring(r[i]['content-length']) elseif type(r[i]) == 'string' then r[i] = (r[i]:gsub('"headers": {.-}', 'H'):gsub('%a%a%a, %d+ %a%a%a %d+ [%d:]+ GMT', 'DATE')) end end return r.n, table.unpack(r, 1, r.n) end
check [=[
strip(sz.http.get(H .. '/bin')) => ?
strip(sz.http.get(H .. '/status/404')) => 1 , nil
strip(sz.http.get(H .. '/redir')) => 1 , "{\"body\": \"\", H, \"len\": 0, \"method\": \"GET\", \"path\": \"/echo?from=redir\"}"
strip(sz.http.post(H .. '/echo', 'a=1')) => 1 , "{\"body\": \"a=1\", H, \"len\": 3, \"method\": \"POST\", \"path\": \"/echo\"}"
]=]
sz = require 'sz' strip = function(...) local r = table.pack(...) for i = 1, r.n do if type(r[i]) == 'table' then r[i] = 'table:' .. tostring(r[i]['content-length']) elseif type(r[i]) == 'string' then r[i] = (r[i]:gsub('"headers": {.-}', 'H'):gsub('%a%a%a, %d+ %a%a%a %d+ [%d:]+ GMT', 'DATE')) end end return r.n, table.unpack(r, 1, r.n) end
check [=[
strip(sz.i82.http.get(H .. '/bin')) => ?
strip(sz.i82.http.get(H .. '/status/404')) => 3 , 404 , "table:2" , "st"
strip(sz.i82.http.get(H .. '/redir')) => 3 , 200 , "table:201" , "{\"body\": \"\", H, \"len\": 0, \"method\": \"GET\", \"path\": \"/echo?from=redir\"}"
strip(sz.i82.http.post(H .. '/echo', 5, {}, 'a=1')) => 3 , 200 , "table:217" , "{\"body\": \"a=1\", H, \"len\": 3, \"method\": \"POST\", \"path\": \"/echo\"}"
strip(sz.i82.http.get(H .. '/echo', 5, { ['X-A'] = 'b' })) => 3 , 200 , "table:202" , "{\"body\": \"\", H, \"len\": 0, \"method\": \"GET\", \"path\": \"/echo\"}"
]=]
sz = require 'sz' N1 = function(...) return select('#', ...), ... end
check [=[
rawequal(sz.i82.http.get, http.get), rawequal(sz.i82.http.post, http.post), rawequal(sz.i82.http.get, sz.http.get), rawequal(sz.i82.http.post, sz.http.post) => false , false , false , false
N1(sz.http.post(H .. '/status/404', 'a=1')) => 1 , nil
N1(sz.http.get(H .. '/status/201')) => 1 , nil
N1(sz.http.get(H .. '/status/204')) => 1 , nil
N1(sz.http.get('http://127.0.0.1:1/')) => ?
]=]
file.mkdir_p(D)
Z = function(v) if type(v) == 'table' then for k in pairs(v) do if tostring(k):find('^speed') then v[k] = 0 end end end return v end sz = require 'sz' put(D .. '/u.txt', 'sz upload') P = function(...) local r = table.pack(...) return r.n, r[1], Z(r[2]), r[3] end
check [=[
P(sz.ftp.download(F .. '/a.txt', D .. '/s.txt')) => 1 , true , nil , nil
file.exists(D .. '/s.txt') and file.reads(D .. '/s.txt') => "hello"
P(sz.ftp.upload(F .. '/u3.txt', D .. '/u.txt')) => 2 , nil , "<F>/u3.txt: No such file or directory" , nil
P(sz.ftp.upload(D .. '/u.txt', F .. '/u4.txt')) => 2 , nil , "553 no dir" , nil
]=]
file.mkdir_p(D)
sz = require 'sz' put(D .. '/u.txt', 'sz upload') N1 = function(...) return select('#', ...), ... end
check [=[
N1(sz.ftp.upload(D .. '/u.txt', F .. '/dir')) => 1 , f:9.0
ftp.size(F .. '/dir/u.txt') => 9
N1(sz.ftp.upload(D .. '/u.txt', F .. '/dir/')) => 1 , f:9.0
N1(sz.ftp.upload(D .. '/u.txt', F)) => 1 , f:9.0
N1(sz.ftp.download(F .. '/none.txt', D .. '/n.txt')) => 2 , nil , "550 no file"
file.exists(D .. '/n.txt') => false , "cannot obtain information from file '<D>/n.txt': No such file or directory"
rawequal(sz.ftp.cmd, ftp.cmd) => false
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('REFSTD NET OK')
