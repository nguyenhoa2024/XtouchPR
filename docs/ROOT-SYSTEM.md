# System functions that need root

The original runs scripts as root. XtouchPR runs as `mobile` and asks a root process of its own program: `iOS/RootSystem.c` (functions), `iOS/RootJobs.c` (jobs), `iOS/EngineProcess.swift` (engine
without the application). State 2026-12-23: tested on Linux (`tests/rootsys.c`, `tests/compat/system_root.lua`), **not yet on a phone** (`tests/device/rootsys_check.lua`), and nothing here was compared with the original.

| Way to root | When |
|---|---|
| the helper of `iOS/RootHelper.h` (`moc_root_call("system", …)`) | it runs, and the request is short |
| `XtouchPR --root-system <request>`, a process per call: JSON on standard input, JSON on standard output, errno as exit code | no helper, or a request that takes long (marked *) |
| in the process itself | an engine started by a job is root already |

The answer of a request that failed is `{"error": "<step>: <reason>", "errno": n}`. Nothing is reported as done that was not looked at afterwards.

| Request | Lua | What it does |
|---|---|---|
| `identity` | `root_system('identity')` | uid, gid, pid of the root process |
| `job_submit`, `job_remove`, `job_list` | `launch_submit`, `launch_remove`, `launch_list` (extension), `launch_start_lua_daemon`, `launch_stop_lua_daemon` | see below |
| `app_clear` * | `clear.app_data`, for what the application could not delete itself | empties `Documents`, `Library`, `tmp` of `…/Containers/Data/Application/<UUID>`, follows no link |
| `keychain` | `clear.all_keychain()`, `clear.keychain(text)` | deletes rows of `/private/var/Keychains/keychain-2.db`. All: access groups with a team ID in front, or `group.…`, without `com.apple.`. Text: groups whose name contains it. Never our own. `true, number` |
| `idfav` | `clear.idfav()`, `('read')`, `(text)` | the file `com.apple.lsdidentifiers.plist` of the launch services daemon as XML text; written or deleted, then `lsd` is ended and the file read again |
| `canvas` | `device.change_resolution(w, h)`, `device.reset_resolution()` | `canvas_width`, `canvas_height` in `com.apple.iokit.IOMobileGraphicsFamily.plist`, then a respring. The file is a link into `/var/tmp`: a restart of the device brings the old size back |
| `power` * | `sys.halt()`, `sys.reboot()`, `sys.reboot('userspace')`; `respring` after a change of the resolution | FrontBoard first, then `reboot3` of launchd, then `reboot` of the kernel; `respring`: `backboardd` is ended |
| `package` * | `app.install`, `app.uninstall` (XtouchPR too), `os.execute('uicache')` | `trollstorehelper` of the installed TrollStore (`install`, `uninstall`, `refresh-all`: SpringBoard restarts); installd when there is none, or for an encrypted package |
| `caches` * | `clear.caches()` | what is inside `Library/Caches` of `/var/mobile`, `/var/root` and every application; what the system holds at that moment stays. `true, number` |
| `cookies` | `clear.cookies()` | Safari and its network process are ended, `*.binarycookies` of `/var/mobile` and of Safari deleted |
| `setting` | `device.turn_on_…` and `turn_off_…` for Wi-Fi, mobile data, airplane mode, `device.set_name`, `set_autolock_time`, `set_brightness`, `sys.set_location_services` | only when the application itself was refused; the state is read afterwards |

`root_system(request, table)` gives a script every request directly: answer | nil, reason, code.

## Who does it

| Command | Application (501) first | Root |
|---|---|---|
| `launch_*`, scripts of `daemons`, `fork_dostring` | no | yes |
| `clear.all_keychain`, `clear.keychain(text)`, `clear.idfav`, `device.change_resolution`, `reset_resolution` | no | yes |
| `app.install`, `os.execute('uicache')` | no | yes; installd without TrollStore |
| `app.uninstall`, `clear.app_data`, `sys.halt`, `sys.reboot`, `sys.set_location_services`, the `device` settings above | yes | when refused |
| `clear.caches`, `clear.cookies` | its own | the rest |
| bluetooth, AssistiveTouch, reduce motion, mute, rotation lock, automatic brightness, `sys.set_language`, `sys.set_locale`, `profile.*`, `vpnconf.*` | yes | no use: these belong to the user `mobile` or ask for an entitlement, not for uid 0 |

What a rule of ours still keeps: `clear.keychain` and `clear.all_keychain` leave XtouchPR's own items (licence, password of the web console).

## Jobs

launchd takes jobs from system programs only ([TrollStore's list of what is impossible](https://github.com/opa334/TrollStore#things-that-are-not-possible-using-trollstore)). Each job therefore has a small root process of
ours in a session of its own, which starts the program and starts it again when it ends, at most every 10 seconds, and less and less often (up to 5 minutes) when it fails again and again. It goes on when XtouchPR is closed. After the device was switched off nothing runs until XtouchPR is opened.

`launch_submit(table)`, `launch_submit('/path/job.plist')` or `launch_submit(label, program, argument, …)` → `true, pid` | `false, reason`. Keys as in launchd: `Label`, `ProgramArguments`, `Program`, `KeepAlive`
(default `true`; `false`; `{ SuccessfulExit = false }`), `EnvironmentVariables`, `WorkingDirectory`, `StandardOutPath`, `StandardErrorPath`, `ThrottleInterval`; `replace = true` takes the place of a running job. A key that is
not supported (`StartInterval`, `Sockets`, …) is refused, not ignored. The program `@self` is XtouchPR: `{ '@self', '--engine', '/path/script.lua' }`.

`launch_start_lua_daemon(file)` runs a script this way: a complete path, or a name in `1ferver/daemons`. Its output is in `log/daemon-<name>.log`. It is started again after an error, not after a normal end. The option
"Run the background scripts in the daemons folder" (`launch_daemons` of the web console) does it for every `.lua` file in the folder when XtouchPR opens.

## Engine without the application

`XtouchPR --engine <file>` runs as root and has no window: `dialog`, `webview`, `xui`, `sys.alert`, `sys.input_box` fail, `sys.toast` is only logged, brightness and interface orientation are unknown. Touches, whole-screen
pictures, other applications, files, network work without them. SIGTERM is Stop. It ends when the licence is over.

`fork_dostring(text, …)`: iOS refuses `fork` to applications (EPERM, seen on a phone; whether a root process outside the application may is the last line of the device check). There the text runs in such an engine and gets its
arguments; it does not see the script's variables.

## Left as it was

`app.set_tcc`, code in other processes, memory of other processes: refused. `sys.set_user_tracking`: kept in the privacy database. `sys.set_personalized_advertising`: no known interface. `app.reinstall`: the original's way is not documented.
