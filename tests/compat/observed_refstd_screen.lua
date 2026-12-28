-- screen.compile and its matcher: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_screen_d'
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
im = image.new(40, 30) im:replace_color(0, 0xff202020) for i = 0, 5 do im:set_color(3 + i, 4, 0xff0000) im:set_color(20 + i, 14, 0x00ff00) end flat = function(m) return (tostring(m):gsub('[\n\t]', '')) end
check [=[
(function() local m = screen.compile({ { { 3, 4, 0xff0000 } } }) return type(m), #m, m:match(im), flat(m) end)() => "userdata" , 1 , 1 , "{{{3,4,0xff0000,90},},}"
(function() local m = screen.compile({ { { 1, 2, 0x000003 } }, { { 3, 4, 0xff0000 } } }) return #m, m:match(im), flat(m) end)() => 2 , 2 , "{{{1,2,0x000003,90},},{{3,4,0xff0000,90},},}"
(function() local m = screen.compile({ { { 20, 14, 0x00ff00, 80 } } }) return #m, m:match(im), flat(m), m:is_destroyed() end)() => 1 , 1 , "{{{20,14,0x00ff00,80},},}" , false
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
