-- sqlite3 statements and function contexts: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
sq = require 'sqlite3'
db = sq.open_memory() db:exec("CREATE TABLE t(id INTEGER, n REAL, s TEXT, b BLOB); INSERT INTO t VALUES (1, 1.5, 'one', x'0001'); INSERT INTO t VALUES (2, NULL, 'two', NULL)")
function Q(f, sql) local vm = db:prepare(sql or 'SELECT id, n, s, b FROM t ORDER BY id') vm:step() local r = table.pack(pcall(f, vm)) vm:finalize() return table.unpack(r, 1, r.n) end
function FN(f, sql, ud) db:create_function('fx', -1, f, ud) local o = {} for r in db:rows(sql or 'SELECT fx(1, 2)') do o[#o + 1] = r[1] == nil and 'nil' or r[1] end return o end
function names(o) local m = getmetatable(o).__index or getmetatable(o) local t = {} for k in pairs(m) do t[#t + 1] = tostring(k) end table.sort(t) return table.concat(t, ' ') end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
tostring(db):match('^sqlite database %(') => "sqlite database ("
Q(function(v) return (tostring(v):gsub('0x%x+', 'PTR')) end) => true , "sqlite virtual machine (PTR)"
Q(function(v) return v:get_name(0), v:get_name(3) end) => true , "id" , "b"
Q(function(v) return v:get_name(4) end) => false , "[string \"return Q(function(v) return v:get_name(4) end...\"]:1: index out of range [0..3]"
Q(function(v) return v:get_name() end) => false , "[string \"return Q(function(v) return v:get_name() end)...\"]:1: bad argument #1 to 'get_name' (number expected, got no value)"
Q(function(v) return v:get_names() end) => true , {1="id", 2="n", 3="s", 4="b"}
Q(function(v) return v:get_unames() end) => true , "id" , "n" , "s" , "b"
Q(function(v) return v:inames() end) => true , {1="id", 2="n", 3="s", 4="b"}
Q(function(v) return v:get_type(0), v:get_type(1), v:get_type(3) end) => true , "INTEGER" , "REAL" , "BLOB"
Q(function(v) return v:get_type(9) end) => false , "[string \"return Q(function(v) return v:get_type(9) end...\"]:1: index out of range [0..3]"
Q(function(v) return v:get_types() end) => true , {1="INTEGER", 2="REAL", 3="TEXT", 4="BLOB"}
Q(function(v) return v:get_utypes() end) => true , "INTEGER" , "REAL" , "TEXT" , "BLOB"
Q(function(v) return v:itypes() end) => true , {1="INTEGER", 2="REAL", 3="TEXT", 4="BLOB"}
Q(function(v) return v:type() end) => true , {b="BLOB", id="INTEGER", n="REAL", s="TEXT"}
Q(function(v) return v:get_named_types() end) => true , {b="BLOB", id="INTEGER", n="REAL", s="TEXT"}
Q(function(v) return v:get_value(0), v:get_value(1), v:get_value(2), v:get_value(3) end) => true , 1 , f:1.5 , "one" , "\0\1"
Q(function(v) return v:get_value(-1) end) => false , "[string \"return Q(function(v) return v:get_value(-1) e...\"]:1: index out of range [0..3]"
Q(function(v) return v:get_value('x') end) => false , "[string \"return Q(function(v) return v:get_value('x') ...\"]:1: bad argument #1 to 'get_value' (number expected, got string)"
Q(function(v) return v:get_values() end) => true , {1=1, 2=f:1.5, 3="one", 4="\0\1"}
Q(function(v) return v:get_uvalues() end) => true , 1 , f:1.5 , "one" , "\0\1"
Q(function(v) return v:get_named_values() end) => true , {b="\0\1", id=1, n=f:1.5, s="one"}
Q(function(v) return v:data() end) => true , {b="\0\1", id=1, n=f:1.5, s="one"}
Q(function(v) return v:idata() end) => true , {1=1, 2=f:1.5, 3="one", 4="\0\1"}
Q(function(v) return v:type() end) => true , {b="BLOB", id="INTEGER", n="REAL", s="TEXT"}
Q(function(v) return v:columns() end, 'SELECT 1') => true , 1
(function() local vm = db:prepare('SELECT id FROM t ORDER BY id') local o = {} for r in vm:rows() do o[#o + 1] = r[1] end vm:finalize() return o end)() => {1=1, 2=2}
(function() local vm = db:prepare('SELECT id, s FROM t ORDER BY id') local o = {} for r in vm:nrows() do o[#o + 1] = r.id .. r.s end vm:finalize() return o end)() => {1="1one", 2="2two"}
(function() local vm = db:prepare('SELECT id, s FROM t ORDER BY id') local o = {} for a, b in vm:urows() do o[#o + 1] = a .. b end vm:finalize() return o end)() => {1="1one", 2="2two"}
(function() local vm = db:prepare('SELECT ?, ?2, :c') local r = { vm:bind(1, 'a'), vm:bind(2, 5), vm:bind(3, 1.25) } vm:step() r[4] = vm:get_values() r[5] = { vm:bind_parameter_name(3), vm:bind_parameter_name(1) } vm:finalize() return r end)() => {1=0, 2=0, 3=0, 4={1="a", 2=5, 3=f:1.25}, 5={1=":c"}}
(function() local vm = db:prepare('SELECT ?') local r = { vm:bind(1), vm:bind(1, true), vm:bind(5, 1) } vm:finalize() return r end)() => ERR "[string \"return (function() local vm = db:prepare('SEL...\"]:1: bind index out of range [1..1]"
(function() local vm = db:prepare('SELECT ?') local ok, e = pcall(vm.bind, vm, 1, {}) vm:finalize() return ok, e end)() => false , "index (1) - invalid data type for bind (table)"
(function() local vm = db:prepare('SELECT ?') local ok, e = pcall(vm.bind, vm) vm:finalize() return ok, e end)() => false , "bad argument #2 to '?' (number expected, got no value)"
(function() local vm = db:prepare("INSERT INTO t VALUES (9, 9, '9', NULL)") vm:step() local r = vm:last_insert_rowid() vm:finalize() return r, db:last_insert_rowid() end)() => 3 , 3
(function() local vm = db:prepare('SELECT 1') vm:finalize() return pcall(vm.step, vm) end)() => false , "bad argument #1 to '?' (attempt to use closed sqlite virtual machine)"
(function() local vm = db:prepare('SELECT 1') vm:finalize() return (tostring(vm):gsub('0x%x+', 'PTR')) end)() => "sqlite virtual machine (closed)"
db:interrupt() => (none)
FN(function(c, a, b) c:result(a + b) end) => {1=3}
FN(function(c, a, b) c:result_int(a + b) end) => {1=3}
FN(function(c, a, b) c:result_double(2.5) end) => {1=f:2.5}
FN(function(c, a, b) c:result_number(3.5) end) => {1=f:3.5}
FN(function(c, a, b) c:result_null() end) => {1="nil"}
FN(function(c, a, b) c:result_text('txt') end) => {1="txt"}
FN(function(c, a, b) c:result_blob('a\0b') end) => {1="a\0b"}
FN(function(c, a, b) c:result(nil) end) => {1="nil"}
FN(function(c, a, b) c:result({}) end) => ERR "[string \"return FN(function(c, a, b) c:result({}) end)...\"]:1: invalid result type userdata"
FN(function(c, a, b) c:result_int('x') end) => ERR "[string \"return FN(function(c, a, b) c:result_int('x')...\"]:1: bad argument #1 to 'result_int' (number expected, got string)"
FN(function(c, a, b) c:result_error('bad') end) => ERR "bad"
(function() db:create_function('fe', 0, function(c) c:result_error('bad') end) return db:exec('SELECT fe()'), db:errmsg() end)() => 1 , "bad"
(function() db:create_function('fe', 0, function(c) c:result_error() end) return db:exec('SELECT fe()'), db:errmsg() end)() => 1 , "[string \"return (function() db:create_function('fe', 0...\"]:1: bad argument #1 to 'result_error' (string expected, got no value)"
FN(function(c) c:result(tostring(c:user_data())) end, 'SELECT fx()', 'ud') => {1="ud"}
FN(function(c) c:result(tostring(c:user_data())) end, 'SELECT fx()') => {1="nil"}
FN(function(c) c:result((tostring(c):gsub('0x%x+', 'PTR'))) end, 'SELECT fx()') => {1="sqlite function context (PTR)"}
(function() local n = {} db:create_aggregate('ag', 1, function(c, v) n[#n + 1] = c:aggregate_count() end, function(c) c:result_int(c:aggregate_count()) end) local o for r in db:rows('SELECT ag(id) FROM t WHERE id < 3') do o = r[1] end return n, o end)() => {1=1, 2=2} , 2
(function() local c0 db:create_function('fk', 0, function(c) c0 = c c:result(1) end) db:exec('SELECT fk()') return pcall(c0.result, c0, 1) end)() => false , "bad argument #1 to '?' (invalid sqlite context)"
db:isopen(), db:close(), db:isopen() => true , 0 , false
pcall(db.exec, db, 'SELECT 1') => false , "bad argument #1 to '?' (attempt to use closed sqlite database)"
tostring(db) => "sqlite database (closed)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')
