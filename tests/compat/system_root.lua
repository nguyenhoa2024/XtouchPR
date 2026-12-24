-- System functions that go to a root process (docs/ROOT-SYSTEM.md): what is asked and what the script gets. The process is played by tests/compat/system_host.h; iOS/RootSystem.c has its own test, tests/rootsys.c.
-- None of these results was compared with the original: argument errors follow its wording.
local function eq(a, b, m) if a ~= b or math.type(a) ~= math.type(b) then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) eq(ok, false, want) if not tostring(e):find(want, 1, true) then error(tostring(e) .. ' ~= ' .. want, 2) end end
local function asked(op) local o, j = _test_root() eq(o, op) return json.decode(j) end
local function answers(t, code) _test_root(code or 0, t and json.encode(t)) end
local qq = 'com.tencent.mqq'

-- ---------- jobs ----------
eq((launch_submit()), -1) eq((launch_submit(true)), -1) err("bad argument #1 to 'launch_remove' (string expected, got no value)", launch_remove) err("bad argument #1 to 'launch_start_lua_daemon' (string expected, got no value)", launch_start_lua_daemon)      -- as observed
err("bad argument #1(label) to 'launch_list' (opt.string expected, got table)", launch_list, {}) err("bad argument #1(op) to 'root_system' (string expected, got no value)", root_system)
answers { label = 'a', pid = 77 }
do local ok, pid = launch_submit { Label = 'com.me.job', ProgramArguments = { '/bin/sh', '-c', 1 }, KeepAlive = false, EnvironmentVariables = { A = 1 }, WorkingDirectory = '/tmp', StandardOutPath = '/tmp/o', ThrottleInterval = 20 } eq(ok, true) eq(pid, 77)
  local t = asked 'job_submit' eq(t.label, 'com.me.job') eq(table.concat(t.argv, ' '), '/bin/sh -c 1') eq(t.keep, 'never') eq(t.env.A, '1') eq(t.cwd, '/tmp') eq(t.stdout, '/tmp/o') eq(t.stderr, nil) eq(t.throttle, 20) eq(t.replace, false) end
eq(launch_submit('j', '/bin/sh', 'x y'), true) do local t = asked 'job_submit' eq(t.label, 'j') eq(#t.argv, 2) eq(t.argv[2], 'x y') eq(t.keep, 'always') eq(t.env, nil) end
eq(launch_submit('j', { 'sh' }), true) assert(asked 'job_submit'.argv[1]:match('^/.*/sh$')) eq(launch_submit { label = 'j', argv = { 'x' }, Program = '/bin/sh', KeepAlive = { SuccessfulExit = false } }, true) eq(asked 'job_submit'.argv[1], '/bin/sh') eq(asked 'job_submit'.keep, 'failure')
do local p = file.currentdir() .. '/job.plist' plist.write(p, { Label = 'from.file', ProgramArguments = { '/bin/sh' } }) eq(launch_submit(p), true) eq(asked 'job_submit'.label, 'from.file') file.remove(p) eq(launch_submit(p), false) end
_test_root(0, '{}') for _, t in ipairs { {}, { Label = 'x' }, { ProgramArguments = { '/bin/sh' } }, { label = 'x', argv = { '/bin/sh' }, StartInterval = 5 }, { label = 'x', argv = { '/bin/sh' }, UserName = 'mobile' }, { label = 'x', argv = { '/no/such' } }, { label = 'x', argv = { '/bin/sh' }, KeepAlive = { Crashed = true } } } do
  local ok, e = launch_submit(t) eq(ok, false) assert(e:find('^launch_submit: ')) end eq((_test_root()), '', 'nothing was asked')
answers({ error = 'j: a job with this name is running' }, 17) do local ok, e = launch_submit('j', '/bin/sh') eq(ok, false) eq(e, 'launch_submit: j: a job with this name is running') ok, e = launch_remove 'j' eq(ok, false) eq(e, 'launch_remove: j: a job with this name is running') end
answers { jobs = { { label = 'j%20%C3%A9', pid = 5 } } } eq(launch_list()[1].label, 'j é') answers {} eq(launch_submit('j é/.', '/bin/sh'), true) eq(asked 'job_submit'.label, 'j%20%C3%A9%2F.') eq(launch_remove('.x'), true) eq(asked 'job_remove'.label, '%2Ex') launch_remove(('é'):rep(100)) eq(asked 'job_remove'.label, 'sha.' .. utils.sha256(('é'):rep(100)))
answers { jobs = { { label = 'j', pid = 5 } } } eq(launch_list()[1].pid, 5) eq(select(2, _test_root()), '{}') eq(#launch_list('j'), 1) eq(asked 'job_list'.label, 'j')
do
  file.mkdir_p(XXT_DAEMONS_PATH) local p = XXT_DAEMONS_PATH .. '/my job.lua' file.write(p, 'return 1') answers { pid = 9 }
  eq(launch_start_lua_daemon('my job'), true) local t = asked 'job_submit' eq(t.argv[1], '@self') eq(t.argv[2], '--engine') eq(t.argv[3], sys.realpath(p)) eq(t.keep, 'failure') eq(t.env.HOME, '/var/mobile') eq(t.env.CFFIXED_USER_HOME, '/var/mobile') assert(t.stdout:match('/log/daemon%-my job%.log$')) eq(t.stdout, t.stderr) assert(t.label:match('^lua%.[%w%%%._%-]+my%%20job%.lua$'), t.label)
  local label = t.label eq(launch_start_lua_daemon(p), true) eq(asked 'job_submit'.label, label) eq(launch_stop_lua_daemon('my job.lua'), true) eq(asked 'job_remove'.label, label) file.remove(p) local ok, e = launch_start_lua_daemon('my job') eq(ok, false) assert(e:find('no such file')) eq(launch_stop_lua_daemon('my job.lua'), true) eq(asked 'job_remove'.label, label)
end

-- ---------- applications ----------
answers() _test_root(-1) eq(app.uninstall(qq), true) eq((_test_root()), '', 'installd did it') require('posix').setenv('SYS_REFUSED', '1') answers {} eq(app.uninstall(qq), true) do local t = asked 'package' eq(t['do'], 'uninstall') eq(t.bid, qq) end
answers({ error = 'TrollStore: the application was not removed (code 1)' }, 5) do local ok, e = app.uninstall(qq) eq(ok, false) assert(e:find('code 1')) end answers({ error = 'x' }, 2) eq(select(2, app.uninstall(qq)), 'refused') require('posix').setenv('SYS_REFUSED', nil) eq(app.uninstall(app.bid()), true) require('posix').setenv('SYS_REFUSED', '1')
answers { gone = 3 } eq(clear.app_data(qq), false, 'no data folder known')
require('posix').setenv('SYS_REFUSED', nil) eq(clear.app_data(qq), true)

-- ---------- device ----------
answers { width = 640, height = 1136, ours = true } eq(device.change_resolution(640, 1136), true) do local t = asked 'canvas' eq(t['do'], 'set') eq(t.width, 640) eq(t.height, 1136) end eq(_test_respring(), 1)
answers({ error = 'canvas: width and height from 1 to 16384 expected' }, 22) do local ok, e = device.change_resolution(0, 5) eq(ok, false) eq(e, 'device.change_resolution: canvas: width and height from 1 to 16384 expected') end eq(_test_respring(), 1)
answers { width = 0, height = 0, ours = false } eq(device.reset_resolution(), true) eq(asked 'canvas'['do'], 'read') eq(_test_respring(), 1, 'nothing to reset') answers { width = 5, height = 5, ours = true } eq(device.reset_resolution(), true) eq(asked 'canvas'['do'], 'reset') eq(_test_respring(), 2)
answers({ error = 'reboot3: no' }, 1) do local ok, e = sys.halt() eq(ok, false) eq(e, 'sys.halt: reboot3: no') eq(asked 'power'.how, 'halt') eq(sys.reboot(), false) eq(asked 'power'.how, 'reboot') eq(sys.reboot('userspace'), false) eq(asked 'power'.how, 'userspace') end err("bad argument #1(how) to 'sys.reboot'", sys.reboot, 'now')

answers { value = 1 } eq(select('#', device.turn_on_wifi()), 0) eq((_test_root()), '', 'the application may') require('posix').setenv('SYS_REFUSED', '1')
eq(select('#', device.turn_on_wifi()), 0) do local t = asked 'setting' eq(t.name, 'wifi') eq(t.value, 1) end eq(select('#', device.airplane_mode_off()), 0) do local t = asked 'setting' eq(t.name, 'airplane') eq(t.value, 0) end eq(select('#', device.set_name('é')), 0) eq(asked 'setting'.text, 'é') eq(select('#', device.set_autolock_time(2)), 0) eq(asked 'setting'.value, 120)
answers({ error = 'wifi: no' }, 45) eq(select(2, device.data_off()), 'wifi: no') _test_root(-1) eq(select(2, device.data_off()), 'refused') require('posix').setenv('SYS_REFUSED', nil)

-- ---------- clear ----------
answers { gone = 9, left = 0 } do local ok, n = clear.caches() eq(ok, true) eq(n, 9) _test_root() ok, n = clear.cookies() eq(n, 9) eq((_test_root()), 'cookies') end answers({ error = 'x' }, 5) eq(clear.caches(), false) _test_root(-1) eq(clear.caches(), true, 'without root: the caches of the application')
answers { gone = 4 } do local ok, n = clear.all_keychain() eq(ok, true) eq(n, 4) eq(asked 'keychain'.all, true) ok, n = clear.keychain('com.doglobal') eq(ok, 'ok') eq(n, nil) eq(asked 'keychain'.match, 'com.doglobal') end answers {} eq(clear.keychain(''), false) eq(pcall(clear.keychain), false) eq((_test_root()), '', 'own items only') err("bad argument #1 to 'clear.keychain' (string expected, got table)", clear.keychain, {})
answers { text = '<plist>1</plist>' } eq(clear.idfav('read'), '<plist>1</plist>') eq(asked 'idfav'['do'], 'read') eq(clear.idfav(), '<plist>1</plist>') eq(asked 'idfav'['do'], 'renew') eq(clear.idfav('<plist>2</plist>'), '<plist>1</plist>') eq(asked 'idfav'.text, '<plist>2</plist>')
answers({ error = 'text: not a text that clear.idfav returned' }, 22) do local v, e = clear.idfav('x') eq(v, nil) eq(e, 'clear.idfav: text: not a text that clear.idfav returned') end
answers({ error = 'e' }, 13) do local t, e, code = root_system('identity') eq(t, nil) eq(e, 'e') eq(code, 13) end answers { uid = 0 } eq(root_system('identity').uid, 0) eq(root_system('canvas', { ['do'] = 'read' }).uid, 0) eq(asked 'canvas'['do'], 'read') _test_root(-1) eq(select(3, root_system('identity')), -1)
