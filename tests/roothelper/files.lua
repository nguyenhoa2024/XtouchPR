-- Every function that takes a path, once in a folder the engine may use ("open") and once in one that lets nobody but root in ("shut", mode 000): the results must be the same text for text.
local ROOT, APART = os.getenv('ROOT_TEST'), os.getenv('ROOT_APART') == '1'
local lfs = require 'lfs' local posix = require 'posix' local unix = require 'unix' local psys = require 'posix.sys.stat' local pun, pfc, pdir, plib, ptime = require 'posix.unistd', require 'posix.fcntl', require 'posix.dirent', require 'posix.stdlib', require 'posix.utime'
local out, D
local function plain(v, d)
  if type(v) == 'table' then if d == 3 then return '{…}' end local k = {} for n in pairs(v) do k[#k + 1] = n end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) local t = {} for _, n in ipairs(k) do t[#t + 1] = tostring(n) .. '=' .. plain(v[n], (d or 0) + 1) end return '{' .. table.concat(t, ',') .. '}' end
  if type(v) == 'userdata' then return 'userdata' end if type(v) == 'function' then return 'function' end return (tostring(v):gsub(D:gsub('%p', '%%%0'), 'DIR'):gsub('“' .. D:match('[^/]*$') .. '”', '“DIR”'))
end
local function show(name, ...) local t = { name } for i = 1, select('#', ...) do t[#t + 1] = plain((select(i, ...))) end out[#out + 1] = table.concat(t, ' | ') end
local function run(name, f, ...) show(name, pcall(f, ...)) end
local function sorted(t) if type(t) == 'table' then table.sort(t) end return t end

local function battery(dir)
  D, out = dir, {} local p = function(n) return dir .. '/' .. n end
  -- io, os, load
  run('io w', function() local f = assert(io.open(p 'a', 'w')) f:write('one\ntwo\n') return f:close() end) run('io a', function() local f = assert(io.open(p 'a', 'a')) f:write('three\n') return f:close() end)
  run('io r', function() local f = assert(io.open(p 'a')) local s = f:read('a') f:close() return s end) run('io r+', function() local f = assert(io.open(p 'a', 'r+')) f:write('ONE') f:seek('set', 0) local s = f:read('a') f:close() return s end)
  run('io w+', function() local f = assert(io.open(p 'b', 'w+b')) f:write('xyz') f:seek('set', 1) local s = f:read(5) f:close() return s end) run('io lines', function() local t = {} for l in io.lines(p 'a') do t[#t + 1] = l end return t end)
  run('io none', io.open, p 'none') run('io in', function() io.input(p 'a') local s = io.read('l') io.input():close() io.input('/dev/null') return s end) run('io out', function() local o = io.output() io.output(p 'o') io.write('put') io.output():close() io.output(o) return file.reads(p 'o') end)
  run('loadfile', function() file.writes(p 'm.lua', 'return { v = 42, n = ... }') return assert(loadfile(p 'm.lua'))('x') end) run('dofile', function() return dofile(p 'm.lua') end)
  run('require', function() local old = package.path package.path = p '?.lua' .. ';' .. old local m = require 'm' package.loaded.m = nil package.path = old return m.v, package.searchpath('m', p '?.lua') end)
  run('os.rename', os.rename, p 'b', p 'b2') run('os.remove', os.remove, p 'b2') run('os.remove none', os.remove, p 'b2')
  -- file
  run('exists', file.exists, p 'a') run('exists dir', file.exists, dir) run('exists none', file.exists, p 'none') run('reads', file.reads, p 'a') run('writes', file.writes, p 'w', 'data') run('appends', file.appends, p 'w', '+more') run('size', file.size, p 'w')
  run('writes deep', file.writes, p 'no/such/f', 'x') for _, f in ipairs { 'is_dir', 'is_file', 'is_symlink', 'is_readable', 'is_writable', 'is_executable', 'is_deletable', 'md5', 'sha1', 'sha256', 'crc32', 'line_count', 'get_lines' } do run(f, file[f], p 'a') run(f .. ' none', file[f], p 'none') end run('is_dir dir', file.is_dir, dir)
  run('set_line', file.set_line, p 'a', 2, 'TWO') run('insert_line', file.insert_line, p 'a', 1, 'zero') run('remove_line', file.remove_line, p 'a', 1) run('insert_lines', file.insert_lines, p 'a', 1, { 'x', 'y' }) run('get_line', file.get_line, p 'a', 2) run('set_lines', file.set_lines, p 'l', { '1', '2' }) run('lines', file.reads, p 'l')
  run('mkdir_p', file.mkdir_p, p 'x/y/z') run('mkdir_p mode', file.mkdir_p, p 'x/m', 0, 0, '0750') run('perm', file.attrs, p 'x/m', 'permissions') run('mkdir_p again', file.mkdir_p, p 'x/y/z') run('mkdir_p file', file.mkdir_p, p 'a/b') run('mkdir', file.mkdir, p 'x/q/r') run('sys.mkdir_p', sys.mkdir_p, p 'x/s/t') run('lfs.mkdir', lfs.mkdir, p 'x/l') run('lfs.mkdir again', lfs.mkdir, p 'x/l') run('lfs.rmdir', lfs.rmdir, p 'x/l') run('rmdir full', lfs.rmdir, p 'x')
  run('writes in x', file.writes, p 'x/y/z/f', 'deep') run('symlink', file.link, 'y/z/f', p 'x/ln', true) run('hard link', file.link, p 'a', p 'x/hard') run('read link', file.reads, p 'x/ln') run('lattrs', function() local a = file.lattrs(p 'x/ln') return a.mode, a.target end) run('attrs', function() local a = file.attrs(p 'x/ln') return a.mode, a.size, a.permissions, a.nlink, a.uid end)
  run('list', function() return sorted(file.list(dir)) end) run('list all', function() return sorted(file.list(p 'x', true)) end) run('list none', file.list, p 'none') run('find', function() return sorted(file.find(p '*')) end) run('find deep', function() return sorted(file.find(p '*/*/z')) end) run('find table', function() return sorted(file.find { p 'x/', { '^y$' }, '/z' }) end)
  run('copy', file.copy, p 'a', p 'a2') run('copy exists', file.copy, p 'a', p 'a2') run('copy over', file.copy, p 'w', p 'a2', 'overwrite') run('copied', file.reads, p 'a2') run('copy none', file.copy, p 'none', p 'a3') run('copy tree', file.copy, p 'x', p 'x2') run('tree', function() return sorted(file.list(p 'x2', true)) end) run('merge', file.copy, p 'x', p 'x2', 'overwrite-merge')
  run('copy into itself', file.copy, p 'x', p 'x/y/in') run('move', file.move, p 'a2', p 'x/moved') run('move tree', file.move, p 'x2', p 'x3') run('move over', file.move, p 'x3', p 'x/y', 'overwrite') run('after', function() return sorted(file.list(p 'x', true)) end)
  run('touch', file.touch, p 'a', 1000, 2000) run('times', function() return lfs.attributes(p 'a', 'access'), lfs.attributes(p 'a', 'modification') end) run('touch none', file.touch, p 'none')
  run('remove', file.remove, p 'x/moved') run('remove none', file.remove, p 'x/moved') run('remove link', file.remove, p 'x/ln') run('rm_rf', sys.rm_rf, p 'x/y') run('rm_rf none', sys.rm_rf, p 'x/y') run('clear_dir', sys.clear_dir, p 'x') run('empty', file.list, p 'x') run('clear_dir none', sys.clear_dir, p 'none')
  -- sys, lfs
  for _, f in ipairs { 'stat', 'lstat' } do run(f, function() local s = sys[f](p 'a') return s.st_size, s.st_mode, s.st_uid, s.type end) run(f .. ' none', sys[f], p 'none') end run('realpath', sys.realpath, p 'x/../a') run('realpath none', sys.realpath, p 'none') run('statvfs', function() return sys.statvfs(p 'a').bsize end) run('disk', function() return math.type(sys.free_disk_space(dir)) end)
  run('lchmod', sys.lchmod, p 'a', 384) run('mode', lfs.attributes, p 'a', 'permissions') file.mkdir_p(p 'r/s') file.writes(p 'r/s/f', '') run('lchmod_r', sys.lchmod_r, p 'r', '0700') run('modes', lfs.attributes, p 'r/s/f', 'permissions') run('lchown', sys.lchown, p 'a', 0, 0) run('lchown_r', sys.lchown_r, p 'r', 0, 0) run('lchownmod_r', sys.lchownmod_r, p 'r', 0, 0, '0755') run('lchown_r none', sys.lchown_r, p 'none', 0, 0) run('xattrs', function() return (sys.remove_all_xattrs(p 'a')) end)
  run('lfs.dir', function() local t = {} for n in lfs.dir(dir) do t[#t + 1] = n end return sorted(t) end) run('lfs.dir none', lfs.dir, p 'none') run('lfs.link', lfs.link, 'a', p 'sl', true) run('lfs.symlinkattributes', lfs.symlinkattributes, p 'sl', 'mode') run('lfs.touch', lfs.touch, p 'a', 5, 6)
  run('lfs.lock_dir', function() local l = assert(lfs.lock_dir(dir)) l:free() return true end)
  -- posix, unix
  run('posix.stat', function() return psys.stat(p 'a').st_size, psys.lstat(p 'sl').st_mode end) run('posix.mkdir', psys.mkdir, p 'pd') run('posix.chmod', psys.chmod, p 'pd', 448) run('posix.mkfifo', psys.mkfifo, p 'ff') run('posix.rmdir', pun.rmdir, p 'pd') run('posix.access', pun.access, p 'a', 'rw') run('posix.access none', pun.access, p 'none') run('posix.symlink', pun.link, 'a', p 'ps', true) run('posix.readlink', pun.readlink, p 'ps') run('posix.unlink', pun.unlink, p 'ps') run('posix.unlink none', pun.unlink, p 'ps') run('posix.truncate', pun.truncate, p 'w', 2) run('posix.chown', pun.chown, p 'a', 0, 0)
  run('posix.open', function() local fd = assert(pfc.open(p 'pf', pfc.O_CREAT | pfc.O_RDWR, 420)) pun.write(fd, 'hello') pun.lseek(fd, 1, pun.SEEK_SET) local s = pun.read(fd, 9) pun.close(fd) return s, psys.stat(p 'pf').st_mode & 511 end) run('posix.dir', function() return sorted(pdir.dir(dir)) end) run('posix.files', function() local t = {} for n in pdir.files(dir) do t[#t + 1] = n end return sorted(t) end) run('posix.utime', ptime.utime, p 'a', 10, 20)
  run('posix.mkstemp', function() local fd, n = plib.mkstemp(p 'tmpXXXXXX') pun.write(fd, 'x') pun.close(fd) return #n - #dir, os.remove(n) end) run('posix.mkdtemp', function() local n = plib.mkdtemp(p 'tdXXXXXX') return #n - #dir, lfs.attributes(n, 'permissions'), lfs.rmdir(n) end) run('posix.realpath', plib.realpath, p 'a') run('posix.glob', function() return sorted(require('posix.glob').glob(p 'p*', 0)) end) run('posix.rename', posix.rename, p 'pf', p 'pf2')
  run('unix', function() return unix.stat(p 'a').mode, unix.mkdir(p 'ud', '0755'), unix.chmod(p 'ud', 'g-rx'), unix.stat(p 'ud').mode, unix.rmdir(p 'ud'), unix.access(p 'a', 4), unix.truncate(p 'w', 1), unix.symlink('a', p 'us'), unix.readlink(p 'us'), unix.unlink(p 'us'), unix.rename(p 'pf2', p 'pf3'), unix.unlink(p 'pf3') end)
  run('fchmod', function() local f = assert(io.open(p 'a')) local a, b = unix.chmod(f, '0600'), unix.stat(p 'a').mode & 511 f:close() return a, b end)
  -- the working directory
  run('chdir', function() local here = lfs.currentdir() assert(lfs.chdir(dir)) local r = { lfs.currentdir() == sys.realpath(dir), file.exists('a'), file.reads('w'), #file.list('.') > 3, (file.writes('rel', 'r')), sys.realpath('rel'), file.remove('rel'), P_ } assert(lfs.chdir('x')) r[#r + 1] = lfs.currentdir() r[#r + 1] = select(2, os.execute('exit 0')) assert(lfs.chdir('..')) r[#r + 1] = file.exists('a') assert(lfs.chdir(here)) r[#r + 1] = lfs.currentdir() == here return r end)
  -- data formats
  run('json', function() return json.dump(p 'j', { a = 1 }), json.load(p 'j') end) run('plist', function() return plist.write(p 'pl', { a = 'b' }), plist.read(p 'pl') end)
  run('image', function() local i = image.new(1, 1) return i:save_to_png_file(p 'i.png'), file.reads(p 'i.png'), image.load_file(p 'i.png'), image.load_file(p 'none.png') end) run('http.download', function() local ok, e = http.download('test://echo', p 'dl', 1) return ok, e.size_download, file.reads(p 'dl') end)
  run('sqlite', function()
    local sq = require 'sqlite3' local db = assert(sq.open(p 'q.db')) assert(db:exec("CREATE TABLE t(v); INSERT INTO t VALUES (7); BEGIN; INSERT INTO t VALUES (8); COMMIT;") == 0, db:errmsg()) db:exec 'PRAGMA journal_mode=WAL' db:exec 'INSERT INTO t VALUES (9)' local t = { sorted(file.list(dir)) } for v in db:urows 'SELECT v FROM t' do t[#t + 1] = v end db:close()
    db = assert(sq.open(p 'q.db')) for n in db:urows 'SELECT count(*) FROM t' do t[#t + 1] = n end db:exec 'PRAGMA journal_mode=DELETE' db:close() return t, sorted(file.list(dir)), file.remove(p 'q.db')
  end)
  -- the shell written in Lua, and programs of the system
  for _, own in ipairs { true, false } do
    require('posix').setenv('MOC_NO_SHELL', own and '1' or nil) local tag = own and 'own shell: ' or 'shell: '
    local function sh(cmd) local line, n = cmd:gsub('@', dir) local ok, how, code, o, e = os.run(line, n > 0 and 60 or nil) show(tag .. cmd, ok, how, code, o, own and e or #e > 0) end
    for _, c in ipairs { 'echo hi > @/s && cat @/s', 'echo more >> @/s; cat < @/s', 'mkdir -p @/sd/e && ls @/sd', 'cp @/s @/sd/e/ && cat @/sd/e/s', 'cp -r @/sd @/sd2 && ls @/sd2/e', 'mv @/sd2 @/sd3 && test -d @/sd3 && echo moved', 'cd @/sd3 && ls && echo x > new && cat new', 'chmod 600 @/s && test -r @/s && echo readable', 'chmod -R 755 @/sd3 && echo done', 'ln -s s @/sl2 && cat @/sl2', 'touch @/t1 && ls @/t1 | wc -l | tr -d " "', 'find @/sd3 -name "*" -type f | sort', 'cat @/s*', 'cat @/nothing', 'rm @/s @/sl2 @/t1 && rm -r @/sd @/sd3 && ls @/sd', 'rm @/nothing', 'rm -f @/nothing', 'rmdir @/x && ls @/x' } do if not (own and c:find('tr %-d')) then sh(c) end end
    if own then                                                            -- std_more.lua, in a folder of its own
      sh 'mkdir @/mo'
      for _, c in ipairs { 'seq 9 > @/n; link @/n @/l && unlink @/n && ls @', 'truncate -s 5 @/l && cat @/l', 'dd if=@/l of=@/d bs=2 skip=1 status=none && cat @/d; printf XY | dd of=@/d bs=1 seek=1 conv=notrunc status=none; cat @/d', 'mkfifo -m 600 @/pi && stat -c %a @/pi', 'chgrp 0 @/l && echo done',
        'xattr -w user.a "b c" @/l; xattr -w user.d e @/l; xattr -l @/l; xattr -p user.a @/l; xattr -d user.a @/l; xattr @/l; xattr -c @/l; xattr @/l; xattr -p user.a @/l', 'xattr -w user.long $(seq -s, 900) @/l; xattr -p user.long @/l | wc -c', 'chflags hidden @/l',
        'sha512sum @/l > @/sums; sha512sum -c @/sums', 'cd @ && csplit -s -f cs l 2 && cat cs01', 'openssl enc -aes-128-cbc -pbkdf2 -k x -in @/l -out @/enc && openssl enc -d -aes-128-cbc -pbkdf2 -k x -in @/enc', 'xz -k @/l && xzcat @/l.xz && rm @/l && unxz @/l.xz && cat @/l', 'compress -f @/l && zcat @/l.Z && znew @/l.Z && zgrep 2 @/l.gz',
        'updatedb --localpaths=@ -o @/db && locate -d @/db -b -r "^cs"', 'tempfile -d @ -p q | wc -l', 'savelog -q -l @/cs01 && ls @/cs01.0', 'shred -u @/cs00; test -e @/cs00; echo $?', 'join @/nothing @/l', 'rm @/*; ls -a @' } do sh((c:gsub('@', '@/mo'))) end
      sh 'rmdir @/mo'
    end
    file.mkdir_p(p 'x')
  end
  require('posix').setenv('MOC_NO_SHELL', nil)
  run('popen', function() local f = io.popen('cat ' .. p 'a') local s = f:read('a') f:close() return s end) run('os.execute', os.execute, 'cat ' .. p 'a' .. ' > /dev/null') run('task', function() local t = sys.task('/bin/cat', p 'a') t:set_stdout(p 'to') t:launch() t:wait_until_exit() return t:termination_status(), file.reads(p 'to') end) run('posix.spawn', posix.spawn, { 'test', '-f', p 'a' })
  run('zip', function() return file.zip(p 'z.zip', { { p 'a', 'a' } }) and true end)
  run('temp', function() local n = os.tmpname() local ok = file.exists(n) os.remove(n) return ok end)
  run('all', function() return sorted(file.list(dir, true)) end)
  return out
end

local open, shut = ROOT .. '/open', ROOT .. '/shut'
assert(file.mkdir_p(open)) assert(file.mkdir_p(shut)) assert(sys.lchmod(shut, 0))
local a = battery(open)
if APART then
  local f, e = run_with_mobile_sync(function() assert(not io.open(shut .. '/a', 'w')) assert(file.exists(shut) == 'directory') assert(not file.exists(shut .. '/x')) assert(os.execute('exit 0')) return 5 end) assert(f and e == 5, e)
  local b, bad = battery(shut), 0
  for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then bad = bad + 1 if bad <= 25 then sys.log('OPEN ' .. tostring(a[i]):sub(1, 700) .. '\nSHUT ' .. tostring(b[i]):sub(1, 700)) end end end
  assert(bad == 0, bad .. ' of ' .. #a .. ' results differ') local s = root_state() assert(s.pid > 0 and s.uid == 0 and s.errno == 0 and s.calls > 500, s.reason) sys.log('requests to the helper: ' .. s.calls)
end
-- no result is an unexpected failure of the test itself
for _, l in ipairs(a) do assert(not l:find('attempt to', 1, true) and not l:find('| false | [string', 1, true) or l:find('none', 1, true), l) end
assert(sys.lchmod(shut, 448)) assert(sys.rm_rf(open)) assert(sys.rm_rf(shut))
sys.log('results compared: ' .. #a) sys.log('ROOT SCRIPT OK')
