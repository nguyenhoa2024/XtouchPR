-- Root rights of scripts on a phone, inside XtouchPR. Prints "PASS name" or "FAIL name -> what came back"; the same lines go to log/root_check.txt.
-- Safe by design: works only with files and folders it has made itself (every name contains "xtouch-root-check"), removes exactly these by name and never a whole folder with its content,
-- ends only two processes: one it has started and the root helper of the app, which comes back by itself.
local out, fails = {}, 0
local LOG, TAG = XXT_LOG_PATH, 'xtouch-root-check'
local function put(s) out[#out + 1] = s print(s) file.writes(LOG .. '/root_check.txt', table.concat(out, '\n') .. '\n') end
local function show(v) v = type(v) == 'string' and ('%q'):format(v) or type(v) == 'table' and json.encode(v) or tostring(v) return #v > 200 and v:sub(1, 200) .. '...' or v end
local function check(name, want, f, ...)
  local r = table.pack(pcall(f, ...)) local ok = r[1] if ok then if type(want) == 'function' then local fine, v = pcall(want, table.unpack(r, 2, r.n)) ok = fine and v and true or false else ok = r[2] == want end end
  if ok then put('PASS ' .. name) else fails = fails + 1 local g = {} for i = 1, r.n do g[i] = show(r[i]) end put('FAIL ' .. name .. ' -> ' .. table.concat(g, ', ')) end return ok
end
local lfs = require 'lfs'
local function uid(p) return lfs.symlinkattributes(p, 'uid') end
local function perm(p) return lfs.symlinkattributes(p, 'permissions') end

-- the helper
local s = root_state() put('info root_state ' .. json.encode(s)) put('info this process: uid ' .. sys.getuid())
check('helper runs as root', function(t) return t.pid > 0 and t.uid == 0 end, root_state)
if s.pid == 0 then put('info without the helper everything below that needs root must fail with the message of the system') end

-- a folder only root may enter: the home of root, or one made here where the jailbreak hides that home (RootHide)
local OWN if not file.exists('/var/root') then OWN = '/var/tmp/' .. TAG .. '-only' check('closed folder', true, lfs.mkdir, OWN) sys.lchown(OWN, 0, 0) sys.lchmod(OWN, 448) file.writes(OWN .. '/x', '') end
local ONLY = OWN or '/var/root' put('info closed folder ' .. ONLY)
-- one file, in a folder only root may enter and in one everybody may
for _, dir in ipairs { ONLY, '/var/tmp' } do
  local f, g = dir .. '/' .. TAG .. '.txt', dir .. '/' .. TAG .. '-2.txt'
  check('exists before ' .. f, false, file.exists, f)
  check('create ' .. f, true, file.writes, f, 'one\n') check('append', true, file.appends, f, 'two\n') check('read', 'one\ntwo\n', file.reads, f) check('size', 8, file.size, f)
  check('io.open r+', 'ONE\ntwo\n', function() local h = assert(io.open(f, 'r+')) h:write('ONE') h:seek('set', 0) local t = h:read('a') h:close() return t end)
  check('chown to root', 0, sys.lchown, f, 0, 0) check('owner is root', 0, uid, f) check('chmod', 0, sys.lchmod, f, 384) check('mode', 'rw-------', perm, f)
  check('read what belongs to root', 'ONE\ntwo\n', file.reads, f) check('append to it', true, file.appends, f, 'three\n')
  check('rename', true, os.rename, f, g) check('old name is gone', false, file.exists, f) check('new name', 'file', file.exists, g)
  check('without root it is refused', function(h, e) return h == nil and e:find('ermi') ~= nil end, function() return select(2, run_with_mobile_sync(function() return io.open(g) end)) end)
  check('chown to mobile', 0, sys.lchown, g, 501, 501) check('owner is mobile', 501, uid, g) check('delete', true, os.remove, g) check('deleted', false, file.exists, g)
end
check('a new file there belongs to root', 0, function() local f = ONLY .. '/' .. TAG .. '-o' assert(file.writes(f, '')) local u = uid(f) assert(os.remove(f)) return u end)
check('list it', function(t) put('info it has ' .. #t .. ' entries') return #t > 0 end, file.list, ONLY)

-- three levels, copies out and in, rename, list
do
  local top = ONLY .. '/' .. TAG local a, b, c, back, copy = top .. '/a', top .. '/a/b', top .. '/a/b/data.txt', top .. '/a/back.txt', LOG .. '/' .. TAG .. '.copy'
  check('three levels at once', true, file.mkdir_p, b) check('again', true, file.mkdir_p, b) check('write', true, file.writes, c, 'data') check('append', true, file.appends, c, '+') check('exists', 'file', file.exists, c) check('realpath', function(p) return p and p:find(TAG .. '/a/b/data.txt', 1, true) end, sys.realpath, c)
  check('copy out', true, file.copy, c, copy) check('the copy is readable without root', 'data+', function() return select(2, run_with_mobile_sync(function() return file.reads(copy) end)) end) check('copy in', true, file.copy, copy, back) check('rename inside', true, os.rename, back, top .. '/a/there.txt')
  check('list with everything below', 5, function() local t = file.list(top, true) table.sort(t) put('info ' .. table.concat(t, ' ')) return #t end)
  check('chown -R', 0, sys.lchown_r, top, 501, 501) check('owner below', 501, uid, c) check('chmod -R', 0, sys.lchmod_r, top, '0700') check('symlink', true, file.link, 'a/b/data.txt', top .. '/link', true) check('through the link', 'data+', file.reads, top .. '/link')
  check('working folder', 'data+', function() local here = lfs.currentdir() assert(lfs.chdir(b)) local t = file.reads('data.txt') local cwd = lfs.currentdir() assert(lfs.chdir(here)) put('info stood in ' .. cwd) return t end)
  check('built-in shell or sh', function(ok, _, _, o) return ok and o == 'data+' end, os.run, 'cat "' .. c .. '"')
  check('zip and unzip', 'data+', function() local z, d = top .. '/z.zip', LOG .. '/' .. TAG .. '.dir' assert(file.zip(z, { { c, 'in.txt' } })) assert(file.unzip(z, d)) local t = file.reads(d .. '/in.txt') assert(os.remove(d .. '/in.txt')) assert(os.remove(d)) assert(os.remove(z)) return t end)
  check('sqlite', 7, function() local q = require 'sqlite3' local p = top .. '/q.db' local db = assert(q.open(p)) assert(db:exec('CREATE TABLE t(v); INSERT INTO t VALUES (7);') == 0, db:errmsg()) local v for x in db:urows 'SELECT v FROM t' do v = x end db:close() assert(os.remove(p)) return v end)
  check('picture', function(i) return type(i) == 'userdata' end, function() local p = top .. '/i.png' assert(select('#', image.new(4, 4):save_to_png_file(p)) == 0) local i, e = image.load_file(p) assert(os.remove(p)) return i, e end)
  for _, p in ipairs { top .. '/link', top .. '/a/there.txt', c, b, a, top, copy } do check('remove ' .. p:gsub('^.*/', ''), true, os.remove, p) end check('all gone', false, file.exists, top)
end
-- a folder of root in our own log folder: it was not clear why a root process could not make a file there
do
  local d = LOG .. '/' .. TAG .. '.root' local f = d .. '/f' check('folder in log', true, lfs.mkdir, d) check('given to root', 0, sys.lchown, d, 0, 0) check('closed', 0, sys.lchmod, d, 448) check('write as root in log', true, file.writes, f, 'x') check('owner', 0, uid, f) check('read it', 'x', file.reads, f)
  check('remove it', true, os.remove, f) check('remove the folder', true, os.remove, d)
end
check('system volume', function(h, e, n) put('info /usr: ' .. show(e) .. ' errno ' .. tostring(n)) if h then h:close() os.remove('/usr/' .. TAG) end return true end, function() return io.open('/usr/' .. TAG, 'w') end)

-- programs and signals
do
  local lock = '/var/tmp/' .. TAG .. '.lock' local pid, e = start_daemon { get_exe_path(), '--after-respring', lock }         -- our own program: it waits for a respring and does nothing else
  check('a program starts', true, function() if pid then return true end return false, e end)
  if pid then
    sys.msleep(1500) check('it runs as root', 0, function() return uid(lock) end) check('its number', function(v) return v and v:match('%d+') == tostring(pid) end, file.reads, lock)
    check('signal 0 reaches it', 0, sys.kill, pid, 0) check('ended', 0, sys.kill, pid, 9) sys.msleep(300) check('gone', function(ok) return ok == -1 end, function() local w = require 'posix.sys.wait' w.wait(pid, w.WNOHANG) return sys.kill(pid, 0) end)
    check('its file', true, os.remove, lock)
  end
end
-- the helper dies: the next call finds a new one
if s.pid > 0 then
  local before = root_state() check('end the helper', 0, sys.kill, before.pid, 9) check('works on', function(t) return t and #t > 0 end, file.list, ONLY) check('a new one', function(t) return t.pid > 0 and t.pid ~= before.pid and t.starts == before.starts + 1 end, root_state)
end
-- speed
local function time(name, n, f) local t = mach_absolute_ms() for _ = 1, n do f() end put(('info %-34s %7.3f ms each'):format(name, (mach_absolute_ms() - t) / n)) end
do local h, p, r = lfs.attributes, LOG .. '/root_check.txt', ONLY time('stat, allowed', 500, function() h(p, 'size') end) time('stat, by the helper', 500, function() h(r .. '/.', 'size') end) time('list it', 100, function() file.list(r) end) end
if OWN then os.remove(OWN .. '/x') check('remove the closed folder', true, os.remove, OWN) end
put('info root_state ' .. json.encode(root_state())) put(fails == 0 and 'ROOT CHECK: ALL PASS' or 'ROOT CHECK: ' .. fails .. ' FAIL')
