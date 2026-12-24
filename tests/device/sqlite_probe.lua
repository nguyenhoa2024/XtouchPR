-- SQLite in a folder only root may enter, on a phone, inside XtouchPR: which ways work, and what the system says to those that do not. Same lines in log/sqlite_probe.txt.
-- Works only in a folder it makes itself (name with "xtouch-sqlite-probe") and removes what it has made by exact name.
local out, fails = {}, 0 local LOG, TAG = XXT_LOG_PATH, 'xtouch-sqlite-probe'
local function put(s) out[#out + 1] = s print(s) file.writes(LOG .. '/sqlite_probe.txt', table.concat(out, '\n') .. '\n') end
local function result(name, needed, ok, why) if ok then put('PASS ' .. name) elseif needed then fails = fails + 1 put('FAIL ' .. name .. ' -> ' .. tostring(why)) else put('info ' .. name .. ' does not work: ' .. tostring(why)) end end
local lfs, sq = require 'lfs', require 'sqlite3' local D = '/var/tmp/' .. TAG
put('info sqlite ' .. tostring(sq.version()) .. ', root_state ' .. json.encode(root_state()))
if file.exists(D) then for _, n in ipairs { 'db', 'db-journal', 'db-wal', 'db-shm', 'raw' } do os.remove(D .. '/' .. n) end os.remove(D) end
assert(lfs.mkdir(D)) assert(sys.lchown(D, 0, 0)) assert(sys.lchmod(D, 448)) local P = D .. '/db'
result('the folder is closed for the app', true, select(2, run_with_mobile_sync(function() return not file.exists(D .. '/.') end)), 'the app may enter it')

-- the calls the file layer is made of, on a file the helper has opened
do
  local ok, e = pcall(function()
    local ffi, fc = require 'ffi', require 'posix.fcntl' ffi.cdef [[ struct probe_flock { long long start, len; int pid; short type, whence; }; int fcntl(int fd, int cmd, ...); int fsync(int fd); int ftruncate(int fd, long long n); void *mmap(void *a, size_t n, int prot, int flags, int fd, long long at); int munmap(void *a, size_t n); ]]
    local fd = assert(fc.open(D .. '/raw', fc.O_CREAT | fc.O_RDWR, 420)) local function try(name, needed, f) local r = f() local n = ffi.errno() result('raw ' .. name, needed, tonumber(r) ~= -1, 'errno ' .. tostring(n)) end
    local function lock(cmd, type_) local k = ffi.new('struct probe_flock') k.start, k.len, k.pid, k.type, k.whence = 0x40000000, 1, 0, type_, 0 return ffi.C.fcntl(fd, cmd, k) end
    try('ftruncate', true, function() return ffi.C.ftruncate(fd, 32768) end) try('fsync', true, function() return ffi.C.fsync(fd) end) try('F_FULLFSYNC', false, function() return ffi.C.fcntl(fd, 51, ffi.new('int', 0)) end) try('F_BARRIERFSYNC', false, function() return ffi.C.fcntl(fd, 85, ffi.new('int', 0)) end)
    try('F_OFD_SETLK write', false, function() return lock(90, 3) end) try('F_OFD_GETLK', false, function() return lock(92, 3) end) try('F_OFD_SETLK unlock', false, function() return lock(90, 2) end) try('F_SETLK write', true, function() return lock(8, 3) end) try('F_SETLK unlock', true, function() return lock(8, 2) end)
    try('F_GETPROTECTIONCLASS', false, function() return ffi.C.fcntl(fd, 63, ffi.new('int', 0)) end) try('F_SETPROTECTIONCLASS', false, function() return ffi.C.fcntl(fd, 64, ffi.new('int', 3)) end)
    local m = ffi.C.mmap(nil, 32768, 3, 1, fd, 0) result('raw mmap shared', true, tostring(ffi.cast('intptr_t', m)):find('^%-1') == nil, 'errno ' .. tostring(ffi.errno())) if tostring(ffi.cast('intptr_t', m)):find('^%-1') == nil then ffi.C.munmap(m, 32768) end
    require('posix.unistd').close(fd)
  end) if not ok then put('info raw calls not tested: ' .. tostring(e)) end
end

local function clean() for _, n in ipairs { 'db', 'db-journal', 'db-wal', 'db-shm' } do os.remove(D .. '/' .. n) end end
-- One database from start to end; the first step that fails, with SQLite's extended code and the errno in the text.
local function whole(target, flags, mode)
  local db, code, e = sq.open(target, flags) if not db then return false, 'open: ' .. tostring(code) .. ' ' .. tostring(e) end
  local function run(q) if db:exec(q) ~= 0 then error(q .. ': ' .. db:errcode() .. ' ' .. db:errmsg(), 0) end end local function one(q) local r for v in db:urows(q) do if r == nil then r = v end end return r end
  local ok, why = pcall(function()
    if mode then local m = one('PRAGMA journal_mode=' .. mode) if m ~= mode then error('journal_mode ' .. mode .. ' gives ' .. tostring(m) .. ', ' .. db:errmsg(), 0) end end
    run 'CREATE TABLE t(v)' run 'INSERT INTO t VALUES (7)' run 'BEGIN; INSERT INTO t VALUES (8); ROLLBACK' run 'BEGIN; INSERT INTO t VALUES (9); COMMIT' local n = one 'SELECT sum(v) FROM t' if n ~= 16 then error('read ' .. tostring(n) .. ', ' .. db:errmsg(), 0) end
    local two = sq.open(target, flags) if two then two:close() end if one 'PRAGMA integrity_check' ~= 'ok' then error('integrity_check', 0) end
  end)
  db:close() if ok then db, code, e = sq.open(target, flags) if not db then ok, why = false, 'open again: ' .. tostring(e) else if one('SELECT count(*) FROM t') ~= 2 then ok, why = false, 'after opening again: ' .. db:errmsg() end db:close() end end
  return ok, why
end
for _, mode in ipairs { 'delete', 'truncate', 'persist', 'wal', 'memory' } do result('ours, journal ' .. mode, true, whole(P, nil, mode)) clean() end result('ours, default', true, whole(P)) clean()
require('posix').setenv('MOC_SQLITE_POSIX', '1') result('ours with the older locks, delete', false, whole(P, nil, 'delete')) clean() result('ours with the older locks, wal', false, whole(P, nil, 'wal')) clean() require('posix').setenv('MOC_SQLITE_POSIX', nil)
for _, vfs in ipairs { 'unix', 'unix-excl', 'unix-none', 'unix-dotfile', 'unix-posix', 'unix-flock' } do result('system layer ' .. vfs, false, whole('file:' .. P .. '?vfs=' .. vfs, sq.OPEN_READWRITE | sq.OPEN_CREATE | sq.OPEN_URI)) clean() end      -- without root: only to see their words
-- where the app may write nothing has changed
local Q = LOG .. '/' .. TAG .. '.db' for _, mode in ipairs { 'delete', 'wal' } do result('own folder, journal ' .. mode, true, whole(Q, nil, mode)) for _, n in ipairs { '', '-journal', '-wal', '-shm' } do os.remove(Q .. n) end end
clean() os.remove(D .. '/raw') result('everything removed', true, os.remove(D)) put(fails == 0 and 'SQLITE PROBE: ALL PASS' or 'SQLITE PROBE: ' .. fails .. ' FAIL')
