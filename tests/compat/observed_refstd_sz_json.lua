-- sz.json: what 1.3.8-20261225111225 answered to the same calls (28 Dec 2026).
-- "?" = executed but not compared (what the stand-ins of the PC or another phone cannot answer).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_refstd_sz_json_d'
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
sz.json.decode('[1,{"b":null},2.5,1e3,"x"]') => {1=1, 2={b=userdata: PTR}, 3=f:2.5, 4=f:1000.0, 5="x"}MT
sz.json.decode('{"a":}') => nil , "Expected value but found T_OBJ_END at character 6"
sz.json.encode({ 1, 2.5, 'a/b', true, { k = 'v' } }) => "[1,2.5,\"a\\/b\",true,{\"k\":\"v\"}]"
(sz.json.encode()) => ERR "[string \"return (sz.json.encode())\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
sz.json.decode_allow_comment(), sz.json.decode_allow_comment(true), sz.json.decode('[1] // c'), sz.json.decode_allow_comment(false) => false , true , {1=1}MT , false
sz.json.decode_array_with_array_mt(), sz.json.decode_array_with_array_mt(true), getmetatable(sz.json.decode('[]')) == sz.json.array_mt, sz.json.decode_array_with_array_mt(false), getmetatable(sz.json.decode('[]')) == nil => true , true , true , false , true
(sz.json.decode_array_with_array_mt('x')) => ERR "[string \"return (sz.json.decode_array_with_array_mt('x...\"]:1: bad argument #1 to 'decode_array_with_array_mt' (invalid option 'x')"
sz.json.decode_invalid_numbers(), sz.json.decode_invalid_numbers(false), (select(2, pcall(sz.json.decode, '[0x10]'))), sz.json.decode_invalid_numbers(true), (select(2, pcall(sz.json.decode, '[0x10]'))) => true , false , nil , true , {1=f:16.0}
(sz.json.decode_invalid_numbers('x')) => ERR "[string \"return (sz.json.decode_invalid_numbers('x'))\"]:1: bad argument #1 to 'decode_invalid_numbers' (invalid option 'x')"
sz.json.decode_max_depth(), sz.json.decode_max_depth(2), (select(2, pcall(sz.json.decode, '[[[1]]]'))), sz.json.decode_max_depth(1000) => 1000 , 2 , nil , 1000
(sz.json.decode_max_depth(0)) => ERR "[string \"return (sz.json.decode_max_depth(0))\"]:1: bad argument #1 to 'decode_max_depth' (expected integer between 1 and 2147483647)"
(sz.json.decode_max_depth('x')) => ERR "[string \"return (sz.json.decode_max_depth('x'))\"]:1: bad argument #1 to 'decode_max_depth' (number expected, got string)"
sz.json.encode_empty_table_as_object(), sz.json.encode_empty_table_as_object(false), sz.json.encode({}), sz.json.encode_empty_table_as_object(true), sz.json.encode({}) => true , false , "[]" , true , "{}"
sz.json.encode_escape_forward_slash(), sz.json.encode_escape_forward_slash(false), sz.json.encode({ 'a/b' }), sz.json.encode_escape_forward_slash(true), sz.json.encode({ 'a/b' }) => true , false , "[\"a/b\"]" , true , "[\"a\\/b\"]"
sz.json.encode_indent('  '), sz.json.encode({ 1, 2 }), sz.json.encode({ a = 1 }), sz.json.encode_indent('') => "  " , "[\n  1,\n  2\n]" , "{\n  \"a\": 1\n}" , ""
sz.json.encode_invalid_numbers(), (select(2, pcall(sz.json.encode, { 1 / 0 }))), sz.json.encode_invalid_numbers('null'), (select(2, pcall(sz.json.encode, { 0 / 0 }))), sz.json.encode_invalid_numbers(true), (select(2, pcall(sz.json.encode, { 1 / 0, -1 / 0 }))), sz.json.encode_invalid_numbers(false) => false , nil , "null" , "[null]" , true , "[Infinity,-Infinity]" , false
(sz.json.encode_invalid_numbers('x')) => ERR "[string \"return (sz.json.encode_invalid_numbers('x'))\"]:1: bad argument #1 to 'encode_invalid_numbers' (invalid option 'x')"
sz.json.encode_keep_buffer(), sz.json.encode_keep_buffer(false), sz.json.encode({ 1 }), sz.json.encode_keep_buffer(true) => true , false , "[1]" , true
sz.json.encode_max_depth(), sz.json.encode_max_depth(2), (select(2, pcall(sz.json.encode, { { {} } }))), sz.json.encode_max_depth(1000) => 1000 , 2 , nil , 1000
(sz.json.encode_max_depth(0)) => ERR "[string \"return (sz.json.encode_max_depth(0))\"]:1: bad argument #1 to 'encode_max_depth' (expected integer between 1 and 2147483647)"
sz.json.encode_number_precision(), sz.json.encode_number_precision(3), sz.json.encode({ 1 / 3, 123456 }), sz.json.encode_number_precision(16), sz.json.encode({ 0.1 }), sz.json.encode_number_precision(14) => 14 , 3 , "[0.333,123456]" , 16 , "[0.1]" , 14
(sz.json.encode_number_precision(0)) => ERR "[string \"return (sz.json.encode_number_precision(0))\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
(sz.json.encode_number_precision(17)) => ERR "[string \"return (sz.json.encode_number_precision(17))\"]:1: bad argument #1 to 'encode_number_precision' (expected integer between 1 and 16)"
sz.json.encode_skip_unsupported_value_types(), sz.json.encode_skip_unsupported_value_types(true), sz.json.encode({ a = next, b = 1 }), sz.json.encode_skip_unsupported_value_types(false) => false , true , "{\"b\":1}" , false
sz.json.encode_sparse_array() => false , 2 , 10
(select(2, pcall(sz.json.encode, { [1] = 1, [3] = 3 }))), (select(2, pcall(sz.json.encode, { [100] = 1 }))) => "[1,null,3]" , nil
(function() local a, b, c = sz.json.encode_sparse_array(true, 2, 3) local s = sz.json.encode({ [100] = 1 }) sz.json.encode_sparse_array(false, 2, 10) return a, b, c, s end)() => true , 2 , 3 , "{\"100\":1}"
(sz.json.encode_sparse_array(1, 2, 3)) => ERR "[string \"return (sz.json.encode_sparse_array(1, 2, 3))...\"]:1: bad argument #1 to 'encode_sparse_array' (invalid option '1')"
(sz.json.encode_sparse_array(true, -1)) => ERR "[string \"return (sz.json.encode_sparse_array(true, -1)...\"]:1: bad argument #1 to 'encode_sparse_array' (expected integer between 0 and 2147483647)"
type(sz.json.new()), sz.json.new() == sz.json, sz.json.new().encode({ 1 }) => "table" , false , "[1]"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
