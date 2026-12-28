-- json, cjson, cjson.safe and the three of sz: options and failures as 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
local sz = require 'sz' J = { json, require 'cjson', require 'cjson.safe', sz.json, sz.cjson, sz.cjson_safe }
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
(function() local m = J[1].new() return m == J[1], type(m.encode), type(m.new) end)() => false , "function" , "function"
(function() local m = J[1].new() return m.encode_keep_buffer(), m.encode_keep_buffer(false), m.encode_keep_buffer(true) end)() => true , false , true
J[1].new().encode_keep_buffer('x') => ERR "[string \"return J[1].new().encode_keep_buffer('x')\"]:1: bad argument #1 to 'encode_keep_buffer' (invalid option 'x')"
J[1].new().encode_keep_buffer(true, 1) => ERR "[string \"return J[1].new().encode_keep_buffer(true, 1)...\"]:1: bad argument #2 to 'encode_keep_buffer' (found too many arguments)"
(function() local m = J[1].new() local a = m.encode_escape_forward_slash(false) local s = m.encode({ 'a/b' }) return a, s, m.encode_escape_forward_slash(true), m.encode({ 'a/b' }) end)() => false , "[\"a/b\"]" , true , "[\"a\\/b\"]"
J[1].new().encode_escape_forward_slash('x') => ERR "[string \"return J[1].new().encode_escape_forward_slash...\"]:1: bad argument #1 to 'encode_escape_forward_slash' (invalid option 'x')"
(function() local m = J[1].new() local a = m.encode_empty_table_as_object(false) local s = m.encode({ a = {} }) return a, s, m.encode_empty_table_as_object(true), m.encode({ a = {} }) end)() => false , "{\"a\":[]}" , true , "{\"a\":{}}"
J[1].new().encode_empty_table_as_object('x') => ERR "[string \"return J[1].new().encode_empty_table_as_objec...\"]:1: bad argument #1 to 'encode_empty_table_as_object' (invalid option 'x')"
J[1].new().encode_empty_table_as_object(false, 1) => ERR "[string \"return J[1].new().encode_empty_table_as_objec...\"]:1: bad argument #2 to 'encode_empty_table_as_object' (found too many arguments)"
(function() local m = J[1].new() local a = m.encode_skip_unsupported_value_types(true) local s = m.encode({ a = next, b = 1 }) return a, s, m.encode_skip_unsupported_value_types(false), m.encode({ a = next }) end)() => true , "{\"b\":1}" , false , nil , "Cannot serialise function: type not supported"
J[1].new().encode_skip_unsupported_value_types('x') => ERR "[string \"return J[1].new().encode_skip_unsupported_val...\"]:1: bad argument #1 to 'encode_skip_unsupported_value_types' (invalid option 'x')"
(function() local m = J[1].new() local a = m.decode_allow_comment(true) local s = m.decode('/* c */ {"a": 1} // x') return a, s, m.decode_allow_comment(false), m.decode('{"a":1} // x') end)() => true , {a=1} , false , nil , "Expected the end but found invalid token at character 9"
J[1].new().decode_allow_comment('x') => ERR "[string \"return J[1].new().decode_allow_comment('x')\"]:1: bad argument #1 to 'decode_allow_comment' (invalid option 'x')"
(function() local m = J[1].new() local a = m.encode_indent('  ') return a, m.encode({ 1, 2 }), m.encode({ a = 1 }), m.encode_indent('') end)() => "  " , "[\n  1,\n  2\n]" , "{\n  \"a\": 1\n}" , ""
J[1].new().encode_indent(5) => "5"
J[1].encode({ 1, { b = true } }), J[1].decode('[1,{"b":null}]') => "[1,{\"b\":true}]" , {1=1, 2={b=userdata: PTR}}MT
J[1].encode(next) => nil , "Cannot serialise function: type not supported"
(J[1].encode()) => ERR "[string \"return (J[1].encode())\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
J[1].decode('{') => nil , "Expected object key string but found T_END at character 2"
J[1].decode() => ERR "bad argument #1(json) to 'json.decode' (string expected, got no value)"
J[1].decode('') => nil , "Expected value but found T_END at character 1"
J[1].encode('\xff\u{e9}"') => "\"\xff\xc3\xa9\\\"\""
(function() local m = J[2].new() return m == J[2], type(m.encode), type(m.new) end)() => false , "function" , "function"
(function() local m = J[2].new() return m.encode_keep_buffer(), m.encode_keep_buffer(false), m.encode_keep_buffer(true) end)() => true , false , true
J[2].new().encode_keep_buffer('x') => ERR "[string \"return J[2].new().encode_keep_buffer('x')\"]:1: bad argument #1 to 'encode_keep_buffer' (invalid option 'x')"
J[2].new().encode_keep_buffer(true, 1) => ERR "[string \"return J[2].new().encode_keep_buffer(true, 1)...\"]:1: bad argument #2 to 'encode_keep_buffer' (found too many arguments)"
(function() local m = J[2].new() local a = m.encode_escape_forward_slash(false) local s = m.encode({ 'a/b' }) return a, s, m.encode_escape_forward_slash(true), m.encode({ 'a/b' }) end)() => false , "[\"a/b\"]" , true , "[\"a\\/b\"]"
J[2].new().encode_escape_forward_slash('x') => ERR "[string \"return J[2].new().encode_escape_forward_slash...\"]:1: bad argument #1 to 'encode_escape_forward_slash' (invalid option 'x')"
(function() local m = J[2].new() local a = m.encode_empty_table_as_object(false) local s = m.encode({ a = {} }) return a, s, m.encode_empty_table_as_object(true), m.encode({ a = {} }) end)() => false , "{\"a\":[]}" , true , "{\"a\":{}}"
J[2].new().encode_empty_table_as_object('x') => ERR "[string \"return J[2].new().encode_empty_table_as_objec...\"]:1: bad argument #1 to 'encode_empty_table_as_object' (invalid option 'x')"
J[2].new().encode_empty_table_as_object(false, 1) => ERR "[string \"return J[2].new().encode_empty_table_as_objec...\"]:1: bad argument #2 to 'encode_empty_table_as_object' (found too many arguments)"
(function() local m = J[2].new() local a = m.encode_skip_unsupported_value_types(true) local s = m.encode({ a = next, b = 1 }) return a, s, m.encode_skip_unsupported_value_types(false), m.encode({ a = next }) end)() => ERR "[string \"return (function() local m = J[2].new() local...\"]:1: Cannot serialise function: type not supported"
J[2].new().encode_skip_unsupported_value_types('x') => ERR "[string \"return J[2].new().encode_skip_unsupported_val...\"]:1: bad argument #1 to 'encode_skip_unsupported_value_types' (invalid option 'x')"
(function() local m = J[2].new() local a = m.decode_allow_comment(true) local s = m.decode('/* c */ {"a": 1} // x') return a, s, m.decode_allow_comment(false), m.decode('{"a":1} // x') end)() => ERR "[string \"return (function() local m = J[2].new() local...\"]:1: Expected the end but found invalid token at character 9"
J[2].new().decode_allow_comment('x') => ERR "[string \"return J[2].new().decode_allow_comment('x')\"]:1: bad argument #1 to 'decode_allow_comment' (invalid option 'x')"
(function() local m = J[2].new() local a = m.encode_indent('  ') return a, m.encode({ 1, 2 }), m.encode({ a = 1 }), m.encode_indent('') end)() => "  " , "[\n  1,\n  2\n]" , "{\n  \"a\": 1\n}" , ""
J[2].new().encode_indent(5) => "5"
J[2].encode({ 1, { b = true } }), J[2].decode('[1,{"b":null}]') => "[1,{\"b\":true}]" , {1=1, 2={b=userdata: PTR}}MT
J[2].encode(next) => ERR "[string \"return J[2].encode(next)\"]:1: Cannot serialise function: type not supported"
J[2].encode() => ERR "[string \"return J[2].encode()\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
J[2].decode('{') => ERR "[string \"return J[2].decode('{')\"]:1: Expected object key string but found T_END at character 2"
J[2].decode() => ERR "[string \"return J[2].decode()\"]:1: bad argument #1 to 'decode' (expected 1 argument)"
J[2].decode('') => ERR "[string \"return J[2].decode('')\"]:1: Expected value but found T_END at character 1"
J[2].encode('\xff\u{e9}"') => "\"\xff\xc3\xa9\\\"\""
(function() local m = J[3].new() return m == J[3], type(m.encode), type(m.new) end)() => false , "function" , "function"
(function() local m = J[3].new() return m.encode_keep_buffer(), m.encode_keep_buffer(false), m.encode_keep_buffer(true) end)() => true , false , true
J[3].new().encode_keep_buffer('x') => ERR "[string \"return J[3].new().encode_keep_buffer('x')\"]:1: bad argument #1 to 'encode_keep_buffer' (invalid option 'x')"
J[3].new().encode_keep_buffer(true, 1) => ERR "[string \"return J[3].new().encode_keep_buffer(true, 1)...\"]:1: bad argument #2 to 'encode_keep_buffer' (found too many arguments)"
(function() local m = J[3].new() local a = m.encode_escape_forward_slash(false) local s = m.encode({ 'a/b' }) return a, s, m.encode_escape_forward_slash(true), m.encode({ 'a/b' }) end)() => false , "[\"a/b\"]" , true , "[\"a\\/b\"]"
J[3].new().encode_escape_forward_slash('x') => ERR "[string \"return J[3].new().encode_escape_forward_slash...\"]:1: bad argument #1 to 'encode_escape_forward_slash' (invalid option 'x')"
(function() local m = J[3].new() local a = m.encode_empty_table_as_object(false) local s = m.encode({ a = {} }) return a, s, m.encode_empty_table_as_object(true), m.encode({ a = {} }) end)() => false , "{\"a\":[]}" , true , "{\"a\":{}}"
J[3].new().encode_empty_table_as_object('x') => ERR "[string \"return J[3].new().encode_empty_table_as_objec...\"]:1: bad argument #1 to 'encode_empty_table_as_object' (invalid option 'x')"
J[3].new().encode_empty_table_as_object(false, 1) => ERR "[string \"return J[3].new().encode_empty_table_as_objec...\"]:1: bad argument #2 to 'encode_empty_table_as_object' (found too many arguments)"
(function() local m = J[3].new() local a = m.encode_skip_unsupported_value_types(true) local s = m.encode({ a = next, b = 1 }) return a, s, m.encode_skip_unsupported_value_types(false), m.encode({ a = next }) end)() => true , "{\"b\":1}" , false , nil , "Cannot serialise function: type not supported"
J[3].new().encode_skip_unsupported_value_types('x') => ERR "[string \"return J[3].new().encode_skip_unsupported_val...\"]:1: bad argument #1 to 'encode_skip_unsupported_value_types' (invalid option 'x')"
(function() local m = J[3].new() local a = m.decode_allow_comment(true) local s = m.decode('/* c */ {"a": 1} // x') return a, s, m.decode_allow_comment(false), m.decode('{"a":1} // x') end)() => true , {a=1} , false , nil , "Expected the end but found invalid token at character 9"
J[3].new().decode_allow_comment('x') => ERR "[string \"return J[3].new().decode_allow_comment('x')\"]:1: bad argument #1 to 'decode_allow_comment' (invalid option 'x')"
(function() local m = J[3].new() local a = m.encode_indent('  ') return a, m.encode({ 1, 2 }), m.encode({ a = 1 }), m.encode_indent('') end)() => "  " , "[\n  1,\n  2\n]" , "{\n  \"a\": 1\n}" , ""
J[3].new().encode_indent(5) => "5"
J[3].encode({ 1, { b = true } }), J[3].decode('[1,{"b":null}]') => "[1,{\"b\":true}]" , {1=1, 2={b=userdata: PTR}}MT
J[3].encode(next) => nil , "Cannot serialise function: type not supported"
J[3].encode() => ERR "[string \"return J[3].encode()\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
J[3].decode('{') => nil , "Expected object key string but found T_END at character 2"
J[3].decode() => ERR "[string \"return J[3].decode()\"]:1: bad argument #1 to 'decode' (expected 1 argument)"
J[3].decode('') => nil , "Expected value but found T_END at character 1"
J[3].encode('\xff\u{e9}"') => "\"\xff\xc3\xa9\\\"\""
(function() local m = J[4].new() return m == J[4], type(m.encode), type(m.new) end)() => false , "function" , "function"
(function() local m = J[4].new() return m.encode_keep_buffer(), m.encode_keep_buffer(false), m.encode_keep_buffer(true) end)() => true , false , true
J[4].new().encode_keep_buffer('x') => ERR "[string \"return J[4].new().encode_keep_buffer('x')\"]:1: bad argument #1 to 'encode_keep_buffer' (invalid option 'x')"
J[4].new().encode_keep_buffer(true, 1) => ERR "[string \"return J[4].new().encode_keep_buffer(true, 1)...\"]:1: bad argument #2 to 'encode_keep_buffer' (found too many arguments)"
(function() local m = J[4].new() local a = m.encode_escape_forward_slash(false) local s = m.encode({ 'a/b' }) return a, s, m.encode_escape_forward_slash(true), m.encode({ 'a/b' }) end)() => false , "[\"a/b\"]" , true , "[\"a\\/b\"]"
J[4].new().encode_escape_forward_slash('x') => ERR "[string \"return J[4].new().encode_escape_forward_slash...\"]:1: bad argument #1 to 'encode_escape_forward_slash' (invalid option 'x')"
(function() local m = J[4].new() local a = m.encode_empty_table_as_object(false) local s = m.encode({ a = {} }) return a, s, m.encode_empty_table_as_object(true), m.encode({ a = {} }) end)() => false , "{\"a\":[]}" , true , "{\"a\":{}}"
J[4].new().encode_empty_table_as_object('x') => ERR "[string \"return J[4].new().encode_empty_table_as_objec...\"]:1: bad argument #1 to 'encode_empty_table_as_object' (invalid option 'x')"
J[4].new().encode_empty_table_as_object(false, 1) => ERR "[string \"return J[4].new().encode_empty_table_as_objec...\"]:1: bad argument #2 to 'encode_empty_table_as_object' (found too many arguments)"
(function() local m = J[4].new() local a = m.encode_skip_unsupported_value_types(true) local s = m.encode({ a = next, b = 1 }) return a, s, m.encode_skip_unsupported_value_types(false), m.encode({ a = next }) end)() => true , "{\"b\":1}" , false , nil , "Cannot serialise function: type not supported"
J[4].new().encode_skip_unsupported_value_types('x') => ERR "[string \"return J[4].new().encode_skip_unsupported_val...\"]:1: bad argument #1 to 'encode_skip_unsupported_value_types' (invalid option 'x')"
(function() local m = J[4].new() local a = m.decode_allow_comment(true) local s = m.decode('/* c */ {"a": 1} // x') return a, s, m.decode_allow_comment(false), m.decode('{"a":1} // x') end)() => true , {a=1} , false , nil , "Expected the end but found invalid token at character 9"
J[4].new().decode_allow_comment('x') => ERR "[string \"return J[4].new().decode_allow_comment('x')\"]:1: bad argument #1 to 'decode_allow_comment' (invalid option 'x')"
(function() local m = J[4].new() local a = m.encode_indent('  ') return a, m.encode({ 1, 2 }), m.encode({ a = 1 }), m.encode_indent('') end)() => "  " , "[\n  1,\n  2\n]" , "{\n  \"a\": 1\n}" , ""
J[4].new().encode_indent(5) => "5"
J[4].encode({ 1, { b = true } }), J[4].decode('[1,{"b":null}]') => "[1,{\"b\":true}]" , {1=1, 2={b=userdata: PTR}}MT
J[4].encode(next) => nil , "Cannot serialise function: type not supported"
(J[4].encode()) => ERR "[string \"return (J[4].encode())\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
J[4].decode('{') => nil , "Expected object key string but found T_END at character 2"
J[4].decode() => ERR "bad argument #1(json) to 'json.decode' (string expected, got no value)"
J[4].decode('') => nil , "Expected value but found T_END at character 1"
J[4].encode('\xff\u{e9}"') => "\"\xff\xc3\xa9\\\"\""
(function() local m = J[5].new() return m == J[5], type(m.encode), type(m.new) end)() => false , "function" , "function"
(function() local m = J[5].new() return m.encode_keep_buffer(), m.encode_keep_buffer(false), m.encode_keep_buffer(true) end)() => true , false , true
J[5].new().encode_keep_buffer('x') => ERR "[string \"return J[5].new().encode_keep_buffer('x')\"]:1: bad argument #1 to 'encode_keep_buffer' (invalid option 'x')"
J[5].new().encode_keep_buffer(true, 1) => ERR "[string \"return J[5].new().encode_keep_buffer(true, 1)...\"]:1: bad argument #2 to 'encode_keep_buffer' (found too many arguments)"
(function() local m = J[5].new() local a = m.encode_escape_forward_slash(false) local s = m.encode({ 'a/b' }) return a, s, m.encode_escape_forward_slash(true), m.encode({ 'a/b' }) end)() => false , "[\"a/b\"]" , true , "[\"a\\/b\"]"
J[5].new().encode_escape_forward_slash('x') => ERR "[string \"return J[5].new().encode_escape_forward_slash...\"]:1: bad argument #1 to 'encode_escape_forward_slash' (invalid option 'x')"
(function() local m = J[5].new() local a = m.encode_empty_table_as_object(false) local s = m.encode({ a = {} }) return a, s, m.encode_empty_table_as_object(true), m.encode({ a = {} }) end)() => false , "{\"a\":[]}" , true , "{\"a\":{}}"
J[5].new().encode_empty_table_as_object('x') => ERR "[string \"return J[5].new().encode_empty_table_as_objec...\"]:1: bad argument #1 to 'encode_empty_table_as_object' (invalid option 'x')"
J[5].new().encode_empty_table_as_object(false, 1) => ERR "[string \"return J[5].new().encode_empty_table_as_objec...\"]:1: bad argument #2 to 'encode_empty_table_as_object' (found too many arguments)"
(function() local m = J[5].new() local a = m.encode_skip_unsupported_value_types(true) local s = m.encode({ a = next, b = 1 }) return a, s, m.encode_skip_unsupported_value_types(false), m.encode({ a = next }) end)() => ERR "[string \"return (function() local m = J[5].new() local...\"]:1: Cannot serialise function: type not supported"
J[5].new().encode_skip_unsupported_value_types('x') => ERR "[string \"return J[5].new().encode_skip_unsupported_val...\"]:1: bad argument #1 to 'encode_skip_unsupported_value_types' (invalid option 'x')"
(function() local m = J[5].new() local a = m.decode_allow_comment(true) local s = m.decode('/* c */ {"a": 1} // x') return a, s, m.decode_allow_comment(false), m.decode('{"a":1} // x') end)() => ERR "[string \"return (function() local m = J[5].new() local...\"]:1: Expected the end but found invalid token at character 9"
J[5].new().decode_allow_comment('x') => ERR "[string \"return J[5].new().decode_allow_comment('x')\"]:1: bad argument #1 to 'decode_allow_comment' (invalid option 'x')"
(function() local m = J[5].new() local a = m.encode_indent('  ') return a, m.encode({ 1, 2 }), m.encode({ a = 1 }), m.encode_indent('') end)() => "  " , "[\n  1,\n  2\n]" , "{\n  \"a\": 1\n}" , ""
J[5].new().encode_indent(5) => "5"
J[5].encode({ 1, { b = true } }), J[5].decode('[1,{"b":null}]') => "[1,{\"b\":true}]" , {1=1, 2={b=userdata: PTR}}MT
J[5].encode(next) => ERR "[string \"return J[5].encode(next)\"]:1: Cannot serialise function: type not supported"
J[5].encode() => ERR "[string \"return J[5].encode()\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
J[5].decode('{') => ERR "[string \"return J[5].decode('{')\"]:1: Expected object key string but found T_END at character 2"
J[5].decode() => ERR "[string \"return J[5].decode()\"]:1: bad argument #1 to 'decode' (expected 1 argument)"
J[5].decode('') => ERR "[string \"return J[5].decode('')\"]:1: Expected value but found T_END at character 1"
J[5].encode('\xff\u{e9}"') => "\"\xff\xc3\xa9\\\"\""
(function() local m = J[6].new() return m == J[6], type(m.encode), type(m.new) end)() => false , "function" , "function"
(function() local m = J[6].new() return m.encode_keep_buffer(), m.encode_keep_buffer(false), m.encode_keep_buffer(true) end)() => true , false , true
J[6].new().encode_keep_buffer('x') => ERR "[string \"return J[6].new().encode_keep_buffer('x')\"]:1: bad argument #1 to 'encode_keep_buffer' (invalid option 'x')"
J[6].new().encode_keep_buffer(true, 1) => ERR "[string \"return J[6].new().encode_keep_buffer(true, 1)...\"]:1: bad argument #2 to 'encode_keep_buffer' (found too many arguments)"
(function() local m = J[6].new() local a = m.encode_escape_forward_slash(false) local s = m.encode({ 'a/b' }) return a, s, m.encode_escape_forward_slash(true), m.encode({ 'a/b' }) end)() => false , "[\"a/b\"]" , true , "[\"a\\/b\"]"
J[6].new().encode_escape_forward_slash('x') => ERR "[string \"return J[6].new().encode_escape_forward_slash...\"]:1: bad argument #1 to 'encode_escape_forward_slash' (invalid option 'x')"
(function() local m = J[6].new() local a = m.encode_empty_table_as_object(false) local s = m.encode({ a = {} }) return a, s, m.encode_empty_table_as_object(true), m.encode({ a = {} }) end)() => false , "{\"a\":[]}" , true , "{\"a\":{}}"
J[6].new().encode_empty_table_as_object('x') => ERR "[string \"return J[6].new().encode_empty_table_as_objec...\"]:1: bad argument #1 to 'encode_empty_table_as_object' (invalid option 'x')"
J[6].new().encode_empty_table_as_object(false, 1) => ERR "[string \"return J[6].new().encode_empty_table_as_objec...\"]:1: bad argument #2 to 'encode_empty_table_as_object' (found too many arguments)"
(function() local m = J[6].new() local a = m.encode_skip_unsupported_value_types(true) local s = m.encode({ a = next, b = 1 }) return a, s, m.encode_skip_unsupported_value_types(false), m.encode({ a = next }) end)() => true , "{\"b\":1}" , false , nil , "Cannot serialise function: type not supported"
J[6].new().encode_skip_unsupported_value_types('x') => ERR "[string \"return J[6].new().encode_skip_unsupported_val...\"]:1: bad argument #1 to 'encode_skip_unsupported_value_types' (invalid option 'x')"
(function() local m = J[6].new() local a = m.decode_allow_comment(true) local s = m.decode('/* c */ {"a": 1} // x') return a, s, m.decode_allow_comment(false), m.decode('{"a":1} // x') end)() => true , {a=1} , false , nil , "Expected the end but found invalid token at character 9"
J[6].new().decode_allow_comment('x') => ERR "[string \"return J[6].new().decode_allow_comment('x')\"]:1: bad argument #1 to 'decode_allow_comment' (invalid option 'x')"
(function() local m = J[6].new() local a = m.encode_indent('  ') return a, m.encode({ 1, 2 }), m.encode({ a = 1 }), m.encode_indent('') end)() => "  " , "[\n  1,\n  2\n]" , "{\n  \"a\": 1\n}" , ""
J[6].new().encode_indent(5) => "5"
J[6].encode({ 1, { b = true } }), J[6].decode('[1,{"b":null}]') => "[1,{\"b\":true}]" , {1=1, 2={b=userdata: PTR}}MT
J[6].encode(next) => nil , "Cannot serialise function: type not supported"
J[6].encode() => ERR "[string \"return J[6].encode()\"]:1: bad argument #1 to 'encode' (expected 1 argument)"
J[6].decode('{') => nil , "Expected object key string but found T_END at character 2"
J[6].decode() => ERR "[string \"return J[6].decode()\"]:1: bad argument #1 to 'decode' (expected 1 argument)"
J[6].decode('') => nil , "Expected value but found T_END at character 1"
J[6].encode('\xff\u{e9}"') => "\"\xff\xc3\xa9\\\"\""
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
