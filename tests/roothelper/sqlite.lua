-- SQLite in a folder only root may enter (Lua/extlibs/sqlite_root.c), next to another program that uses the same database with SQLite's own file layer (python3, which runs as root here).
local ROOT, APART = os.getenv('ROOT_TEST'), os.getenv('ROOT_APART') == '1' local OLD = os.getenv('MOC_SQLITE_POSIX') local D = ROOT .. '/sq dir#1%?' local sq = require 'sqlite3'
local function eq(a, b, m) if a ~= b then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function one(db, q) local r for v in db:urows(q) do if r == nil then r = v end end return r end                    -- to the end: an unfinished query keeps its transaction open
local function run(db, q) local c = db:exec(q) if c ~= 0 then error(q .. ': ' .. db:errmsg(), 2) end end
local function py(code, bg) local f = ROOT .. '/t.py' file.writes(f, 'import sqlite3, sys, os, time, signal\nP = sys.argv[1]\n' .. code) local t = sys.task('/usr/bin/python3', '-I', f, D .. '/db') t:set_stdout(ROOT .. '/py.out') t:set_stderr(ROOT .. '/py.err') t:launch() if bg then return t end t:wait_until_exit() if t:termination_status() ~= 0 and t:termination_reason() == 'exit' then error('python: ' .. file.reads(ROOT .. '/py.err'), 2) end return (file.reads(ROOT .. '/py.out'):gsub('%s+$', '')) end
assert(file.mkdir_p(D)) if APART then assert(sys.lchmod(D, 0)) end local P = D .. '/db'

for _, mode in ipairs { 'delete', 'truncate', 'persist', 'wal', 'memory' } do
  local db = assert(sq.open(P)) eq(one(db, 'PRAGMA journal_mode=' .. mode), mode) run(db, 'CREATE TABLE t(v INTEGER, s TEXT); INSERT INTO t VALUES (7, "a");') run(db, 'BEGIN; INSERT INTO t VALUES (8, "b"); ROLLBACK; BEGIN; INSERT INTO t VALUES (9, "c"); COMMIT;') eq(one(db, 'SELECT sum(v) FROM t'), 16, mode)
  if APART and mode ~= 'memory' then eq(py("d = sqlite3.connect(P); print(d.execute('SELECT sum(v) FROM t').fetchone()[0]); d.execute('INSERT INTO t VALUES (100, \"py\")'); d.commit()"), '16', mode) eq(one(db, 'SELECT sum(v) FROM t'), 116, mode .. ': what the other program wrote') end
  -- two connections of one script
  local two, code = sq.open(P) if OLD and APART then eq(two, nil) eq(code, 14, 'older locks: once per program') two = db else assert(two) end
  if two ~= db then run(db, 'BEGIN IMMEDIATE; INSERT INTO t VALUES (1, "x");') eq(two:exec('INSERT INTO t VALUES (2, "y")'), 5, mode .. ': busy') run(db, 'COMMIT') run(two, 'INSERT INTO t VALUES (2, "y")') two:close() end run(db, 'INSERT INTO t VALUES (3, "z")') eq(one(db, 'PRAGMA integrity_check'), 'ok') db:close()
  eq(file.exists(P .. '-shm'), false, mode) if mode ~= 'persist' then eq(file.exists(P .. '-wal'), false, mode) end assert(file.remove(P)) if file.exists(P .. '-journal') then assert(file.remove(P .. '-journal')) end
end

if APART then
  for _, mode in ipairs { 'delete', 'wal' } do                           -- both write at the same time: nothing is lost
    local db = assert(sq.open(P)) db:busy_timeout(20000) one(db, 'PRAGMA journal_mode=' .. mode) run(db, 'CREATE TABLE n(v INTEGER); INSERT INTO n VALUES (0);')
    local t = py("d = sqlite3.connect(P, timeout=20, isolation_level=None)\nfor i in range(150):\n d.execute('BEGIN IMMEDIATE'); v = d.execute('SELECT v FROM n').fetchone()[0]; d.execute('UPDATE n SET v = ?', (v + 1,)); d.execute('COMMIT')\n", true)
    for _ = 1, 150 do run(db, 'BEGIN IMMEDIATE') local v = one(db, 'SELECT v FROM n') run(db, 'UPDATE n SET v = ' .. v + 1) run(db, 'COMMIT') end t:wait_until_exit() eq(t:termination_status(), 0, file.reads(ROOT .. '/py.err'))
    eq(one(db, 'SELECT v FROM n'), 300, mode) eq(one(db, 'PRAGMA integrity_check'), 'ok') db:close() assert(file.remove(P))
  end
  -- a lock of the other program is seen, and the unfinished work of one that died is taken back
  local db = assert(sq.open(P)) run(db, 'CREATE TABLE t(v); INSERT INTO t VALUES (1);') db:close()
  local t = py("d = sqlite3.connect(P, isolation_level=None); d.execute('BEGIN EXCLUSIVE'); open(sys.argv[1] + '.on', 'w').close(); time.sleep(20)", true) while not file.exists(P .. '.on') do sys.msleep(5) end
  db = assert(sq.open(P)) eq(db:exec('SELECT * FROM t'), 5, 'locked by the other program') t:kill() t:wait_until_exit() eq(one(db, 'SELECT v FROM t'), 1) db:close() file.remove(P .. '.on')
  py("d = sqlite3.connect(P, isolation_level=None); d.execute('PRAGMA cache_size=2'); d.execute('BEGIN'); d.execute('UPDATE t SET v = 2'); [d.execute('INSERT INTO t VALUES (?)', ('x' * 3000,)) for i in range(300)]; os.kill(os.getpid(), signal.SIGKILL)")
  assert(file.size(P .. '-journal') > 0, 'no hot journal') db = assert(sq.open(P)) eq(one(db, 'SELECT count(*) FROM t'), 1, 'rolled back') eq(one(db, 'SELECT v FROM t'), 1) eq(one(db, 'PRAGMA integrity_check'), 'ok') db:close() eq(file.exists(P .. '-journal'), false) assert(file.remove(P))
  -- through a link; reading only; what cannot be opened says why
  db = assert(sq.open(P)) run(db, 'CREATE TABLE t(v); INSERT INTO t VALUES (5);') db:close() assert(lfs.link('db', D .. '/ln', true)) db = assert(sq.open(D .. '/ln')) run(db, 'INSERT INTO t VALUES (6)') db:close() eq(file.exists(D .. '/ln-journal'), false) assert(file.remove(D .. '/ln'))
  db = assert(sq.open(P, sq.OPEN_READONLY)) eq(one(db, 'SELECT count(*) FROM t'), 2) eq(db:exec('INSERT INTO t VALUES (7)'), 8, 'read only') db:close() assert(file.remove(P))
  local n, c, e = sq.open(D .. '/none/db') eq(n, nil) eq(c, 14) assert(e:find('unable to open database file', 1, true), e)
  assert(run_with_mobile_sync(function() local m, k = sq.open(P) eq(m, nil) eq(k, 14, 'without root') end))
  assert(sys.lchmod(D, 448))
end
-- a database the app may write is opened by the system's own layer, as ever
local db = assert(sq.open(ROOT .. '/plain')) run(db, 'CREATE TABLE t(v)') db:close() assert(file.remove(ROOT .. '/plain')) for _, n in ipairs { '/t.py', '/py.out', '/py.err' } do file.remove(ROOT .. n) end assert(sys.rm_rf(D)) sys.log('ROOT SCRIPT OK')
