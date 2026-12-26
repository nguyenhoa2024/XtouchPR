local sqlite3, dir = require('sqlite3'), os.getenv('EXT_DIR')
assert(sqlite3 == require('lsqlite3') and sqlite3.lversion() == '0.9.6' and sqlite3.version():match('^3%.') and sqlite3.OK == 0 and sqlite3.ROW == 100 and sqlite3.DONE == 101)
local db = sqlite3.open_memory() assert(db:isopen() and tostring(db):find('^sqlite database %('))
assert(db:exec [[CREATE TABLE t(id INTEGER PRIMARY KEY, n REAL, s TEXT, b BLOB)]] == sqlite3.OK)
-- bind đủ kiểu, 64-bit, NULL, blob có byte 0
local st = assert(db:prepare('INSERT INTO t VALUES(:id, $n, ?3, ?4)')) assert(st:bind_parameter_count() == 4 and st:bind_parameter_name(1) == ':id')
assert(st:bind_names{id = 1 << 62, n = 1.5, [3] = 'chữ', [4] = nil} == 0 and st:step() == sqlite3.DONE and st:reset() == 0)
assert(st:bind_values(2, 2, nil, 'x') == 0 and st:bind_blob(4, '\0\1\2') == 0 and st:step() == sqlite3.DONE and st:finalize() == 0 and not st:isopen())
assert(db:last_insert_rowid() == 2 and db:changes() == 1 and db:total_changes() == 2)
for r in db:nrows('SELECT * FROM t ORDER BY id DESC LIMIT 1') do assert(r.id == 1 << 62 and math.type(r.id) == 'integer' and r.n == 1.5 and r.s == 'chữ' and r.b == nil) end
for id, n, s, b in db:urows('SELECT * FROM t WHERE id = ?', 2) do assert(id == 2 and n == 2.0 and s == nil and b == '\0\1\2') end
local n = 0 for r in db:rows('SELECT id FROM t WHERE id = :k', {k = 2}) do n = n + r[1] end assert(n == 0 or n == 2)
-- lỗi: SQL sai, callback ném lỗi, giá trị trả về
local v, code = db:prepare('SELEC 1') assert(v == nil and code == sqlite3.ERROR and db:errmsg():find('syntax error') and db:errcode() == 1)
assert(not pcall(db.rows, db, 'SELEC')) assert(db:exec('SELECT 1', function() error('hong') end) == sqlite3.ABORT) assert(db:exec('SELECT 1', function() return 0 end) == 0)
local names db:exec('SELECT 1 AS a, 2 AS b UNION ALL SELECT 3, 4', function(ud, k, vals, nm) names = names or nm assert(ud == 'ud' and k == 2 and nm == names and type(vals[1]) == 'string') return 0 end, 'ud') assert(names[2] == 'b')
-- hàm SQL, gộp, collation, hook, trace
db:create_function('cong', 2, function(ctx, a, b) ctx:result(a + b) end) db:create_function('loi', 0, function() error('loi trong ham') end)
db:create_aggregate('noi', 1, function(ctx, s) ctx:set_aggregate_data((ctx:get_aggregate_data() or '') .. s) end, function(ctx) ctx:result_text(ctx:get_aggregate_data() or '') end)
for a, b in db:urows("SELECT cong(2, 3), noi(x) FROM (SELECT 'a' AS x UNION ALL SELECT 'b')") do assert(a == 5 and b == 'ab') end
assert(db:exec('SELECT loi()') == sqlite3.ERROR and db:errmsg():find('loi trong ham'))
db:create_collation('nguoc', function(a, b) return a < b and 1 or a > b and -1 or 0 end) local o = {} for x in db:urows("SELECT x FROM (SELECT 'a' AS x UNION ALL SELECT 'c' UNION ALL SELECT 'b') ORDER BY x COLLATE nguoc") do o[#o + 1] = x end assert(table.concat(o) == 'cba')
local log = {} db:trace(function(_, q) log[#log + 1] = q end) db:update_hook(function(ud, op, d, t, id) log[#log + 1] = ('%s %d %s'):format(t, id, ud) end, 'U') db:commit_hook(function() log[#log + 1] = 'commit' return false end) db:rollback_hook(function() log[#log + 1] = 'rollback' end)
db:exec('INSERT INTO t(id) VALUES(7)') db:exec('BEGIN; DELETE FROM t WHERE id = 7; ROLLBACK') local all = table.concat(log, '|') assert(all:find('INSERT INTO', 1, true) and all:find('t 7 U|commit', 1, true) and all:find('rollback$'), all)
db:trace(nil) db:update_hook(nil) db:rollback_hook(nil) db:commit_hook(function() return true end) assert(db:exec('INSERT INTO t(id) VALUES(8)') == sqlite3.CONSTRAINT) db:commit_hook(nil)
-- progress_handler của script vẫn chạy và dừng được câu lệnh
local BIG = 'WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM c LIMIT 200000) SELECT count(*) FROM c'
for _, every in ipairs {10, 1000, 5000} do local k = 0 db:progress_handler(every, function(ud) k = k + ud return k >= 5 end, 1) assert(db:exec(BIG) == sqlite3.INTERRUPT and k == 5, every) end
db:progress_handler(nil) assert(db:exec(BIG) == 0) assert(not pcall(db.progress_handler, db, 0, print))
-- không nạp phần mở rộng
v, code = db:load_extension('/x/y.dylib') assert(v == false and code:find('XtouchPR') and db:load_extension() == true and db:exec("SELECT load_extension('x')") == sqlite3.ERROR)
-- dùng cùng CSDL từ nhiều coroutine; coroutine tạo ra nó đã chết và bị gom
local shared, calls = nil, 0
do local co = coroutine.wrap(function() shared = sqlite3.open_memory() shared:create_function('dem', 0, function(ctx) calls = calls + 1 ctx:result(calls) end) shared:create_collation('c1', function() return 0 end) shared:trace(function() calls = calls + 100 end) end) co() co = nil end
collectgarbage() collectgarbage() for i = 1, 200 do local _ = {i} end assert(shared:exec('SELECT dem()') == 0 and calls == 101)
shared:create_function('long', 0, function(ctx) coroutine.wrap(function() shared:exec('SELECT 1') end)() collectgarbage() ctx:result(1) end) calls = 0 for r in shared:rows('SELECT long(), dem(), dem()') do end assert(calls > 200)
coroutine.wrap(function() shared:create_collation('c1', nil) end)() assert(shared:close() == 0)
-- thao tác sai trong callback: lỗi rõ, không sập
local why local e1 = sqlite3.open_memory() e1:exec('SELECT 1 UNION SELECT 2', function() local ok, e = pcall(e1.close, e1) why = e return 0 end) assert(tostring(why):find('statement is running') and e1:isopen())
local vm vm = e1:prepare('SELECT tu()') assert(vm == nil) e1:create_function('tu', 0, function(ctx) why = select(2, pcall(vm.finalize, vm)) ctx:result(1) end) vm = e1:prepare('SELECT tu()') assert(vm:step() == 100 and tostring(why):find('is running'))
assert(e1:close() == 0 and not vm:isopen() and not pcall(vm.step, vm) and not pcall(e1.exec, e1, 'SELECT 1') and tostring(e1):find('closed'))
-- con trỏ: open_ptr chỉ nhận CSDL đang mở
local e2 = sqlite3.open_memory() local ptr = e2:get_ptr() assert(sqlite3.open_ptr(ptr) == e2 and e2:close() == 0) assert(not pcall(sqlite3.open_ptr, ptr) and not pcall(sqlite3.open_ptr, json.null))
-- backup, kể cả đóng CSDL khi backup còn mở
local f = dir .. '/luu.db' local dst, src = sqlite3.open(f), sqlite3.open_memory() src:exec('CREATE TABLE b(x); INSERT INTO b SELECT zeroblob(100000) UNION ALL SELECT 2')
local bu = sqlite3.backup_init(dst, 'main', src, 'main') assert(bu:step(1) == 0 and bu:remaining() > 0 and bu:pagecount() > 1 and bu:step(-1) == sqlite3.DONE and bu:finish() == 0) dst:exec('PRAGMA user_version = 5')
bu = sqlite3.backup_init(dst, 'main', src, 'main') bu:step(1) assert(src:close() == sqlite3.BUSY) bu = nil collectgarbage() dst:close()
v = sqlite3.open(f, sqlite3.OPEN_READONLY) assert(v:exec('CREATE TABLE z(x)') == sqlite3.READONLY) local filename = v:db_filename('main') assert(filename:find('luu.db', 1, true)) v:close()
local none, c2, msg = sqlite3.open(dir .. '/khong/co.db') assert(none == nil and c2 == sqlite3.CANTOPEN and type(msg) == 'string')
-- khoá: busy_timeout hết hạn đúng cỡ, PRAGMA cũng vậy
local a, b = sqlite3.open(f), sqlite3.open(f) a:exec('BEGIN EXCLUSIVE') for _, set in ipairs {function() b:busy_timeout(200) end, function() assert(b:exec('PRAGMA busy_timeout = 200') == 0) end} do set() local t0 = sys.tick() assert(b:exec('INSERT INTO b VALUES(1)') == sqlite3.BUSY) local dt = sys.tick() - t0 assert(dt >= 180 and dt < 1500, dt) b:busy_timeout(0) end
local tries = 0 b:busy_handler(function(_, k) tries = k return k < 3 end) assert(b:exec('INSERT INTO b VALUES(1)') == sqlite3.BUSY and tries == 3) a:exec('COMMIT') a:close() b:close()
-- temp_directory: trả giá trị cũ (bản gốc đọc sau khi giải phóng)
local old = sqlite3.temp_directory(dir) assert(sqlite3.temp_directory('/x') == dir and sqlite3.temp_directory(old) == '/x' and sqlite3.temp_directory() == old)
assert(sqlite3.complete('SELECT 1;') and not sqlite3.complete('SELECT') and not pcall(function() sqlite3.x = 1 end))
-- chuỗi quá lớn: lỗi của SQLite, không cấp phát ngoài trần RAM
assert(db:exec('SELECT zeroblob(500000000)') == sqlite3.TOOBIG) db:close_vm() assert(db:close() == 0)
-- hết bộ nhớ Lua ngay trong callback của SQLite: thành lỗi SQL, CSDL dùng tiếp được
do
  local d, keep, code = sqlite3.open_memory(), {} d:create_function('giu', 1, function(ctx, s) keep[#keep + 1] = s ctx:result(1) end)
  for i = 1, 5 do code = d:exec('SELECT giu(zeroblob(' .. 90000000 + i .. '))') if code ~= 0 then break end end
  assert(code == sqlite3.NOMEM or code == sqlite3.ERROR, code) keep = nil collectgarbage() assert(d:exec('CREATE TABLE a(x); INSERT INTO a VALUES(1)') == 0 and d:close() == 0)
end
sqlite3.temp_directory(dir)                                              -- engine trả về mặc định khi script kết thúc (harness kiểm)
for i = 1, 300 do local d = sqlite3.open_memory() local s = d:prepare('SELECT 1') s:step() end collectgarbage()

-- hai lỗi của lsqlite3 bản gốc (README.provenance.md mục 5)
do
  local db = require('sqlite3').open_memory() assert(db:exec('CREATE TABLE t(a, b, c)') == 0)
  for _ in db:rows('INSERT INTO t VALUES(:a, :b, :c)', { a = 1, b = 'hai', c = 3.5 }) do end for r in db:nrows('SELECT * FROM t WHERE a = :a AND b = :b', { a = 1, b = 'hai' }) do assert(r.a == 1 and r.b == 'hai' and r.c == 3.5) end
  for a, b, c in db:urows('SELECT ?, ?, ?', { 7, 8, 9 }) do assert(a == 7 and b == 8 and c == 9) end
  local seen, v0, n0 = {}, nil, nil assert(db:exec('SELECT 1 AS a, 2 AS b, 9 AS z; SELECT 3 AS c; SELECT 4 AS d, NULL AS e', function(_, n, v, k) v0, n0 = v0 or v, n0 or k assert(v0 == v and n0 == k) seen[#seen + 1] = n .. ':' .. table.concat(k, ',') .. ':' .. tostring(v[1]) .. ',' .. tostring(v[2]) .. ',' .. tostring(v[3]) .. ',' .. tostring(k[2]) return 0 end) == 0)
  assert(table.concat(seen, ' ') == '3:a,b,z:1,2,9,b 1:c:3,nil,nil,nil 2:d,e:4,nil,nil,e', table.concat(seen, ' ')) db:close()
end
do -- argument errors of open name the function, as the original's do (2026-12-26)
  local s = require('lsqlite3') local function err(...) local ok, e = pcall(s.open, ...) assert(not ok) return e end
  assert(err():find("^bad argument #1 to 'l?sqlite3%.open' %(string expected, got no value%)$"), err()) assert(err({}):find("^bad argument #1 to 'l?sqlite3%.open' %(string expected, got table%)$"), err({}))
end
