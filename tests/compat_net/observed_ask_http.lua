-- http.new_proxy_session: its object and the methods of it, what 1.3.8-20261225 answered on 28 Dec 2026. No request is sent.
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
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
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
s = http.new_proxy_session({})
check [=[
type(s), type(getmetatable(s)), getmetatable(s) and getmetatable(s).__name => "userdata" , "table" , "proxy_session_object"
type(s.copy_stream), s.copy_stream == http.copy_stream => "function" , true
type(s.delete_stream), s.delete_stream == http.delete_stream => "function" , true
type(s.form_urlencoded_to_table), s.form_urlencoded_to_table == http.form_urlencoded_to_table => "function" , true
type(s.head_stream), s.head_stream == http.head_stream => "function" , true
type(s.lock), s.lock == http.lock => "function" , true
type(s.lock_stream), s.lock_stream == http.lock_stream => "function" , true
type(s.mkcol), s.mkcol == http.mkcol => "function" , true
type(s.mkcol_stream), s.mkcol_stream == http.mkcol_stream => "function" , true
type(s.move_stream), s.move_stream == http.move_stream => "function" , true
type(s.options_stream), s.options_stream == http.options_stream => "function" , true
type(s.patch), s.patch == http.patch => "function" , true
type(s.patch_stream), s.patch_stream == http.patch_stream => "function" , true
type(s.post_stream), s.post_stream == http.post_stream => "function" , true
type(s.propfind), s.propfind == http.propfind => "function" , true
type(s.propfind_stream), s.propfind_stream == http.propfind_stream => "function" , true
type(s.proppatch), s.proppatch == http.proppatch => "function" , true
type(s.proppatch_stream), s.proppatch_stream == http.proppatch_stream => "function" , true
type(s.put_stream), s.put_stream == http.put_stream => "function" , true
type(s.request_stream), s.request_stream == http.request_stream => "function" , true
type(s.table_to_form_urlencoded), s.table_to_form_urlencoded == http.table_to_form_urlencoded => "function" , true
type(s.trace_stream), s.trace_stream == http.trace_stream => "function" , true
type(s.unlock), s.unlock == http.unlock => "function" , true
type(s.unlock_stream), s.unlock_stream == http.unlock_stream => "function" , true
(s:copy_stream()) => ERR "[string \"return (s:copy_stream())\"]:1: bad argument #2(options) to method 'copy_stream' (table expected, got no value)"
(s:copy_stream({})) => ?
(s:delete_stream()) => ERR "[string \"return (s:delete_stream())\"]:1: bad argument #2(options) to method 'delete_stream' (table expected, got no value)"
(s:delete_stream({})) => ?
(s:form_urlencoded_to_table()) => ERR "[string \"return (s:form_urlencoded_to_table())\"]:1: calling 'form_urlencoded_to_table' on bad self (string expected, got proxy_session_object)"
(s:head_stream()) => ERR "[string \"return (s:head_stream())\"]:1: bad argument #2(options) to method 'head_stream' (table expected, got no value)"
(s:head_stream({})) => ?
(s:lock()) => ERR "[string \"return (s:lock())\"]:1: bad argument #2(url) to method 'lock' (string.table expected, got no value)"
(s:lock({})) => ERR "[string \"return (s:lock({}))\"]:1: bad argument #1 to field 'lock' (field `url` must be a string)"
(s:lock_stream()) => ERR "[string \"return (s:lock_stream())\"]:1: bad argument #2(options) to method 'lock_stream' (table expected, got no value)"
(s:lock_stream({})) => ?
(s:mkcol()) => ERR "[string \"return (s:mkcol())\"]:1: bad argument #2(url) to method 'mkcol' (string.table expected, got no value)"
(s:mkcol({})) => ERR "[string \"return (s:mkcol({}))\"]:1: bad argument #1 to field 'mkcol' (field `url` must be a string)"
(s:mkcol_stream()) => ERR "[string \"return (s:mkcol_stream())\"]:1: bad argument #2(options) to method 'mkcol_stream' (table expected, got no value)"
(s:mkcol_stream({})) => ?
(s:move_stream()) => ERR "[string \"return (s:move_stream())\"]:1: bad argument #2(options) to method 'move_stream' (table expected, got no value)"
(s:move_stream({})) => ?
(s:options_stream()) => ERR "[string \"return (s:options_stream())\"]:1: bad argument #2(options) to method 'options_stream' (table expected, got no value)"
(s:options_stream({})) => ?
(s:patch()) => ERR "[string \"return (s:patch())\"]:1: bad argument #2(url) to method 'patch' (string.table expected, got no value)"
(s:patch({})) => ERR "[string \"return (s:patch({}))\"]:1: bad argument #1 to field 'patch' (field `url` must be a string)"
(s:patch_stream()) => ERR "[string \"return (s:patch_stream())\"]:1: bad argument #2(options) to method 'patch_stream' (table expected, got no value)"
(s:patch_stream({})) => ?
(s:post_stream()) => ERR "[string \"return (s:post_stream())\"]:1: bad argument #2(options) to method 'post_stream' (table expected, got no value)"
(s:post_stream({})) => ?
(s:propfind()) => ERR "[string \"return (s:propfind())\"]:1: bad argument #2(url) to method 'propfind' (string.table expected, got no value)"
(s:propfind({})) => ERR "[string \"return (s:propfind({}))\"]:1: bad argument #1 to field 'propfind' (field `url` must be a string)"
(s:propfind_stream()) => ERR "[string \"return (s:propfind_stream())\"]:1: bad argument #2(options) to method 'propfind_stream' (table expected, got no value)"
(s:propfind_stream({})) => ?
(s:proppatch()) => ERR "[string \"return (s:proppatch())\"]:1: bad argument #2(url) to method 'proppatch' (string.table expected, got no value)"
(s:proppatch({})) => ERR "[string \"return (s:proppatch({}))\"]:1: bad argument #1 to field 'proppatch' (field `url` must be a string)"
(s:proppatch_stream()) => ERR "[string \"return (s:proppatch_stream())\"]:1: bad argument #2(options) to method 'proppatch_stream' (table expected, got no value)"
(s:proppatch_stream({})) => ?
(s:put_stream()) => ERR "[string \"return (s:put_stream())\"]:1: bad argument #2(options) to method 'put_stream' (table expected, got no value)"
(s:put_stream({})) => ?
(s:request_stream()) => ERR "[string \"return (s:request_stream())\"]:1: bad argument #2(method) to method 'request_stream' (string expected, got no value)"
(s:request_stream({})) => ?
(s:table_to_form_urlencoded()) => nil
(s:trace_stream()) => ERR "[string \"return (s:trace_stream())\"]:1: bad argument #2(options) to method 'trace_stream' (table expected, got no value)"
(s:trace_stream({})) => ?
(s:unlock()) => ERR "[string \"return (s:unlock())\"]:1: bad argument #2(url) to method 'unlock' (string.table expected, got no value)"
(s:unlock({})) => ERR "[string \"return (s:unlock({}))\"]:1: bad argument #1 to field 'unlock' (field `url` must be a string)"
(s:unlock_stream()) => ERR "[string \"return (s:unlock_stream())\"]:1: bad argument #2(options) to method 'unlock_stream' (table expected, got no value)"
(s:unlock_stream({})) => ?
s:form_urlencoded_to_table('a=1&b=x%20y') => ERR "[string \"return s:form_urlencoded_to_table('a=1&b=x%20...\"]:1: calling 'form_urlencoded_to_table' on bad self (string expected, got proxy_session_object)"
s:table_to_form_urlencoded({ a = 1 }) => nil
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('ASK HTTP OK')
