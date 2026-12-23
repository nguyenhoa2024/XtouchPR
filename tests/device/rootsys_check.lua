-- System functions that need root, on a phone: docs/ROOT-SYSTEM.md. Run it in XtouchPR, not in the original. Prints PASS/FAIL per check and writes them to log/rootsys_check.txt.
-- Reads, and starts jobs of its own that write one file in log/; every file and job is removed again by its name. Nothing is reset, installed, cleared or restarted.
local LOG = assert(XXT_LOG_PATH) LOG = sys.realpath(LOG) or LOG
local out, report = {}, assert(io.open(LOG .. '/rootsys_check.txt', 'w'))
local function show(v) if type(v) == 'table' then return (json.encode(v) or '{}'):sub(1, 160) end v = tostring(v) return #v > 160 and v:sub(1, 160) .. '…' or v end
local function check(name, good, f, ...)
  local t0, r = sys.mtime(), table.pack(pcall(f, ...)) local ms, got = sys.mtime() - t0, {} for i = 2, r.n do got[#got + 1] = show(r[i]) end
  local ok, fine = pcall(good, table.unpack(r, 2, r.n)) out[#out + 1] = ('%s %s -> %s (%d ms)'):format(r[1] and ok and fine and 'PASS' or 'FAIL', name, table.concat(got, ', '), ms) print(out[#out]) report:write(out[#out], '\n') report:flush() return table.unpack(r, 2, r.n)
end
local function info(name, ...) local t = table.pack(...) for i = 1, t.n do t[i] = show(t[i]) end out[#out + 1] = 'INFO ' .. name .. ' ' .. table.concat(t, ', ') print(out[#out]) report:write(out[#out], '\n') report:flush() end
local function yes(v) return v == true end
local function wait(ms, f) local till = sys.mtime() + ms while sys.mtime() < till do local v = f() if v then return v end sys.msleep(100) end end
local function row(label) local t = launch_list(label) return t and t[1] end

check('root process', function(t) return t.uid == 0 and t.pid ~= sys.getpid() end, root_system, 'identity')
if type(root_state) == 'function' then info('helper', root_state()) end
check('unknown request', function(v, e, code) return v == nil and code == 78 end, root_system, 'no_such_request')

-- a job that writes one file and ends: an engine of its own
local JOB, SCRIPT, FILE, PRINT = 'xtouchpr.rootsys-check', LOG .. '/rootsys_job.lua', LOG .. '/rootsys_job.txt', LOG .. '/rootsys_job.log'
for _, p in ipairs { SCRIPT, FILE, PRINT } do os.remove(p) end launch_remove(JOB)
file.write(SCRIPT, ([[
local px = require('posix') local t = { uid = px.getuid(), home = XXT_HOME_PATH, type = device.type(), args = select('#', ...) }
local w, h = screen.size() t.size = { w, h } local ok, c = pcall(screen.get_color, 10, 10) t.color = tostring(c)
t.front = app.front_bid() t.alert = tostring((select(2, pcall(sys.alert, 'x')))) t.bundles = #(app.bundles() or {})
local pid, why, code = px.fork() if pid == 0 then px._exit(5) end t.fork = pid and 'works' or tostring(why) .. ' (' .. tostring(code) .. ')' if pid then t.child = select(3, px.wait(pid)) end
sys.toast('from the job') print('printed') local f = assert(io.open(%q, 'w')) f:write(json.encode(t)) f:close()
]]):format(FILE))
check('launch_submit', function(ok, pid) return ok == true and pid > 1 end, launch_submit, { Label = JOB, ProgramArguments = { '@self', '--engine', SCRIPT }, KeepAlive = false, StandardOutPath = PRINT, StandardErrorPath = PRINT, EnvironmentVariables = { HOME = '/var/mobile', CFFIXED_USER_HOME = '/var/mobile' } })
check('the job ended', function(t) return t.status == 0 and t.supervisor == 0 and t.starts == 1 and t.keep == 'never' end, wait, 30000, function() local t = row(JOB) return t and t.supervisor == 0 and t end)
local text = file.read(FILE) local got = text and json.decode(text) or {}
check('engine of the job: root', function(v) return v == 0 end, function() return got.uid end) check('engine of the job: same folder', yes, function() return got.home == XXT_HOME_PATH, got.home end)
check('engine of the job: screen', function(w, h) local a, b = screen.size() return w == a and h == b end, function() return got.size[1], got.size[2] end) check('engine of the job: applications', function(n) return n > 10 end, function() return got.bundles end)
info('engine of the job:', 'colour ' .. show(got.color), 'front ' .. show(got.front), 'sys.alert ' .. show(got.alert), 'fork ' .. show(got.fork), 'child ' .. show(got.child)) info('its output', (file.read(PRINT) or 'none'):gsub('\n', ' / '))
check('launch_remove', yes, launch_remove, JOB) check('launch_list afterwards', function(n) return n == 0 end, function() return #launch_list(JOB) end) check('launch_remove unknown', function(ok, e) return ok == false and e:find('no such job') end, launch_remove, JOB)
for _, p in ipairs { SCRIPT, FILE, PRINT } do os.remove(p) end

-- one that stays, until it is removed
file.write(SCRIPT, "while true do sys.msleep(1000) end") local ok, pid = check('launch_start_lua_daemon', function(ok, pid) return ok == true and pid > 1 end, launch_start_lua_daemon, SCRIPT)
sys.msleep(3000) local label = (function() for _, j in ipairs(launch_list() or {}) do if j.pid == pid then return j.label end end end)()
check('it runs on', function(t) return t.pid == pid and t.supervisor > 1 end, function() return label and row(label) end) check('launch_stop_lua_daemon', yes, launch_stop_lua_daemon, SCRIPT)
check('its process is gone', function(v) return v == true end, wait, 5000, function() for _, p in ipairs(app.all_procs()) do if p.pid == pid then return false end end return true end) os.remove(SCRIPT) os.remove(LOG .. '/daemon-rootsys_job.log')

-- text in another process
check('fork_dostring', function(p) return p > 1 end, fork_dostring, "local path, n = ... local f = assert(io.open(path, 'w')) f:write(require('posix').getuid(), ' ', n.a[2]) f:close()", FILE, { a = { 1, 'é' } })
check('fork_dostring ran', function(s) return s and s:match('^%d+ é$') end, wait, 20000, function() local s = file.read(FILE) return s and #s > 2 and s end) os.remove(FILE)

-- only read
check('idfav file', function(n, where) return n > 100 and where:find('lsdidentifiers') end, function() local t, e = root_system('idfav', { ['do'] = 'read' }) if not t then return nil, e end return #t.text, t.path end)
check('clear.idfav read', yes, function() local s, e = clear.idfav('read') return type(s) == 'string' and s:find('<plist', 1, true) ~= nil, e end)
check('canvas size', function(t) return math.type(t.width) == 'integer' and t.ours == false end, root_system, 'canvas', { ['do'] = 'read' })

-- arguments that cannot reach an action
check('change_resolution arguments', function(ok, e) return ok == false and e:find('1 to 16384') end, device.change_resolution, 0, 0) check('clear.keychain empty', function(ok) return ok == false end, clear.keychain, '') check('clear.idfav wrong text', function(v, e) return v == nil and e end, clear.idfav, 'nothing')
check('setting arguments', function(v, e, code) return v == nil and code == 22 end, root_system, 'setting', { name = 'wifi', value = 5 }) check('app_clear outside', function(v, e) return v == nil and e:find('not the data folder') end, root_system, 'app_clear', { path = LOG }) check('package arguments', function(v, e, code) return v == nil and code == 22 end, root_system, 'package', { ['do'] = 'install' }) check('power arguments', function(v, e, code) return v == nil and code == 22 end, root_system, 'power', { how = 'no' })
local bad = 0 for _, l in ipairs(out) do if l:sub(1, 4) == 'FAIL' then bad = bad + 1 end end local last = ('%d lines, %d failed'):format(#out, bad) print(last) report:write(last, '\n') report:close()
