-- Processes, terminals, queues and the log of posix and unix: run for real on the PC. What each does to a child of the script is read back from its exit.
local px, un, ux, de, sl, te = require 'posix', require 'posix.unistd', require 'unix', require 'posix.deprecated', require 'posix.stdlib', require 'posix.termio'
local function eq(name, want, ...) local r = table.pack(...) for i = 1, r.n do r[i] = tostring(r[i]) end local got = table.concat(r, ' ', 1, r.n) if got ~= want then error(name .. ': ' .. got .. ' instead of ' .. want, 2) end end
local function child(f) local pid = px.fork() if pid == 0 then pcall(f) un._exit(99) end local a, how, code = px.wait(pid) return a == pid, how, code end
local function good(name, f) eq(name, 'true exited 0', child(function() un._exit(f() and 0 or 1) end)) end
eq('_exit', 'true exited 7', child(function() un._exit(7) end)) eq('posix._exit', 'true exited 8', child(function() px._exit(8) end))
eq('abort', 'true exited 134', child(function() px.abort() end)) eq('stdlib.abort', 'true exited 134', child(function() sl.abort() end))
eq('exec', 'true exited 5', child(function() px.exec('/bin/sh', '-c', 'exit 5') end)) eq('execp', 'true exited 6', child(function() px.execp('sh', '-c', 'exit 6') end))
eq('unistd.exec', 'true exited 4', child(function() un.exec('/bin/sh', { '-c', 'exit 4' }) end)) eq('unistd.execp', 'true exited 3', child(function() un.execp('sh', { '-c', 'exit 3' }) end))
eq('deprecated.exec', 'true exited 5', child(function() de.exec('/bin/sh', '-c', 'exit 5') end)) eq('deprecated.execp', 'true exited 6', child(function() de.execp('sh', '-c', 'exit 6') end))
eq('execx', 'true exited 9', child(function() px.execx({ 'sh', '-c', 'exit 9' }) end)) eq('execlp', 'true exited 2', child(function() ux.execlp('sh', 'sh', '-c', 'exit 2') end))
eq('exec of nothing', 'true exited 0', child(function() local a, e, c = un.exec('/no/such/program', {}) un._exit(a == nil and type(e) == 'string' and c == px.ENOENT and 0 or 1) end))
good('setsid', function() return ux.setsid() == ux.getpid() end) good('setpgid', function() return ux.setpgid(0, 0) and ux.getpgid(0) == ux.getpid() end)
good('setpid s', function() return px.setpid('s') == un.getpid() end) good('setpid p', function() return un.setpid('p', 0, 0) == 0 and un.getpgrp() == un.getpid() end)
good('setuid', function() return ux.setuid(ux.getuid()) and ux.setgid(ux.getgid()) end)
good('setpid u g', function() return un.setpid('u', un.getuid()) == 0 and un.setpid('g', un.getgid()) == 0 and un.setpid('U', un.geteuid()) == 0 and un.setpid('G', un.getegid()) == 0 end)
eq('kill', 'killed 9', (function() local pid = px.fork() if pid == 0 then px.sleep(20) un._exit(0) end px.kill(pid, 9) return select(2, px.wait(pid)) end)())
eq('killpg', '0 killed 9', (function() local r, w = px.pipe() local pid = px.fork() if pid == 0 then un.setpid('p', 0, 0) px.write(w, 'x') px.sleep(20) un._exit(0) end px.read(r, 1) px.close(r) px.close(w) local k = px.killpg(pid, 9) return k, select(2, px.wait(pid)) end)())
-- a terminal of our own
local m = px.openpt(px.O_RDWR | px.O_NOCTTY) eq('grantpt unlockpt', '0 0', px.grantpt(m), (px.unlockpt(m))) local name = px.ptsname(m) local s = px.open(name, px.O_RDWR | px.O_NOCTTY)
eq('isatty ttyname', '1 true', px.isatty(s), px.ttyname(s) == name)
for i, t in ipairs { te, px } do
  local a = t.tcgetattr(s) a.lflag = i == 1 and a.lflag & ~te.ECHO or a.lflag | te.ECHO eq('tcsetattr', '0 true', t.tcsetattr(s, te.TCSANOW, a), t.tcgetattr(s).lflag == a.lflag)
  eq('tcflush tcflow tcsendbreak tcdrain', '0 0 0 0 0', t.tcflush(s, te.TCIOFLUSH), t.tcflow(s, te.TCOOFF), t.tcflow(s, te.TCOON), t.tcsendbreak(s, 0), (t.tcdrain(s)))
  eq('winsize', '0 24 80', t.tcsetwinsize(s, { ws_row = 24, ws_col = 80 }), t.tcgetwinsize(s).ws_row, t.tcgetwinsize(s).ws_col)
end
px.write(m, 'hi\n') eq('line of a terminal', 'hi\n', px.read(s, 10)) px.close(s) px.close(m)
m = sl.openpt(px.O_RDWR | px.O_NOCTTY) eq('stdlib pt', '0 0 string', sl.grantpt(m), sl.unlockpt(m), type((sl.ptsname(m)))) px.close(m)
local f = ux.posix_fopenpt(ux.O_RDWR | ux.O_NOCTTY) eq('posix_fopenpt', 'file string', io.type(f), type((ux.ptsname(f)))) f:close()
-- message queues
local q = assert(px.msgget(px.IPC_PRIVATE, px.IPC_CREAT, 'rw-------')) eq('msgsnd msgrcv', '0 3 hello', px.msgsnd(q, 3, 'hello', 0), px.msgrcv(q, 100, 0, 0)) eq('msgrcv of an empty queue', 'nil', (px.msgrcv(q, 100, 0, px.IPC_NOWAIT))) eq('msgctl', '0', (px.msgctl(q, px.IPC_RMID))) eq('a removed queue', 'nil', (px.msgsnd(q, 3, 'x', 0)))
q = assert(require 'posix.compat'.msgget(px.IPC_PRIVATE, px.IPC_CREAT, 'rw-------')) px.msgctl(q, px.IPC_RMID)
for _, g in ipairs { px.msgget, px.msgsnd, px.msgrcv, px.msgctl } do assert(not pcall(g)) end
-- the log, the folder
eq('syslog', '', ux.syslog(7, 'moc test')) eq('posix.syslog', '', require 'posix.syslog'.syslog(7, 'moc test')) ux.openlog('moc', ux.LOG_PID, ux.LOG_USER) ux.closelog() px.sync()
local ok, e = pcall(ux.ioctl, 0, 0) assert(not ok and e:find('unsupported ioctl', 1, true), e)
local here = un.getcwd() eq('chdir', '0 /', px.chdir('/'), un.getcwd()) eq('chdir back', '0 true', un.chdir(here), un.getcwd() == here)
sys.log('MATRIX OK')
