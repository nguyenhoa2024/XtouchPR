# Standard names of the original (Lua/compat/std*)

`tests/compat/std_original.lua` replays 618 calls recorded from the original (XXTouch 1.3.8, iPhone 6s, iOS 15.8.8); 275 more lines only run there, because their result depends on the device, the wording of Lua 5.4 or a deliberate difference (`bit32.rol` and `ror` always exist here). Everything below that is marked *not compared* follows upstream sources or a reading of the name; the open question is given.

## Programs
Commands run through the first shell found: `/var/jb/bin/sh`, `/var/jb/usr/bin/sh`, `/bin/sh`, `/usr/bin/sh`, `…/.jbroot-*/bin/sh`. Stock iOS has none; then the built-in shell (`std_shell.lua`) is used. `SHELL_EXE_PATH` names the shell found, or `/bin/sh`.

Built-in shell: `;` `&&` `||` `|` `!` `( )` `{ }`, quotes, `$VAR` `${VAR:-x}` `$(…)` `$((…))` `$?`, `*` `?` `[…]`, `>` `>>` `<` `2>` `2>&1` `&>`, `if` `while` `until` `for`. Not available: functions, `case`, here-documents, job control; a pipeline runs one command after the other.
Commands: `: true false echo printf exit break continue cd pwd export unset env set test [ sleep cat ls mkdir rmdir rm cp mv ln touch chmod chown head tail wc grep egrep fgrep sort uniq tee seq basename dirname date find which command uname id whoami hostname sync md5sum sha1sum sha256sum kill killall ps uiopen open uicache unzip sh bash`, then programs in `PATH`.
`rm` and `sys.rm_rf` treat an empty path as "No such file or directory" and, as rm(1), do nothing with names that end in `.` or `..`. `uicache` always fails with a message. `grep` has no groups or alternatives.

## Root
The original runs scripts as uid 0. The app runs as `mobile` (501) and keeps a second process of the same binary that runs as root (`iOS/RootHelper.c`, entitlement `com.apple.private.persona-mgmt`): started in the background when the licence is known, or with the first script, kept between scripts, started again at once when it dies, gone with the app. Every call is made as the app first; when the system answers EACCES or EPERM the helper repeats it (`Lua/mocroot.c`). So nothing changes and nothing gets slower where the app has the right itself; files made there belong to `mobile`, files made by the helper to root. The error a script sees is the one root got (a sealed volume stays `Read-only file system`).
**Root deletion has no protection: `sys.rm_rf`, `file.remove`, `sys.clear_dir` and the shell's `rm -r` delete whatever path the script names, system folders and all user data included.** Links are removed, never followed. `sys.kill(-1, …)` and `sys.killall_except_self(signal)` without a name reach every process.
`sys.getuid()` stays 501. `root_state()` returns `pid`, `uid`, `who` of the helper, `errno`, `step`, `reason` of the last start that failed, `starts`, `calls`; without a helper the log says so once per script and everything works with the rights of `mobile`. `run_with_mobile_sync(f)` runs `f` without root.

Tested where: *box* = `tests/roothelper/*.lua`, 199 calls compared between a folder the engine may use and one only the helper may enter (`tests/run-automation.sh`, needs `bwrap`); *phone* = `tests/device/root_check.lua`, not run yet; *read* = only read, it exists on iOS only.

| Functions | As root through | Tested |
|---|---|---|
| `io.open`, `io.lines`, `io.input`, `io.output`, `loadfile`, `dofile`, `require`, `os.remove`, `os.rename`, `os.tmpname` | the call itself; open files are descriptors the helper hands over | box, phone |
| `file.*`, `file_manager_*`, `path_resolve_symlinks`: read, write, append, lines, hashes, exists, is_*, list, find, touch, attrs, link, `mkdir_p` (owner and mode too) | the call itself | box, phone |
| `file.copy`, `file.move`, `file.remove`, `sys.rm_rf`, `sys.clear_dir`, `file.list(dir, true)`, `sys.lchmod_r`, `sys.lchown_r`, `sys.lchownmod_r`, `clear.app_data` | the whole folder as one request, Stop ends it within 0.1 s; copies are clones where the volume can do it | box, phone; `clear.app_data` read |
| `sys.stat`, `lstat`, `statvfs`, `realpath`, `lchown`, `lchmod`, `chmod`, `mkdir_p`, `free_disk_space`, `remove_all_xattrs` | the call itself | box, phone |
| `lfs.*`, `file.chdir` | the call itself; a folder the app may not enter is kept by name and relative paths are joined to it | box, phone |
| `posix.*` (files, folders, `mkstemp`, `glob`, `dir`), `unix.*` | the call itself | box |
| `json.load/dump`, `plist.*`, `xui`, `xpp` files, `image:save_*`, `zip`, `file.zip/unzip`, `require 'zip'`, `archive`, `http` and `ftp` downloads and uploads, TLS certificates | opened through the same calls | box: json, plist, image, zip, http; the rest read |
| `sqlite3` | SQLite's own hook for system calls (database, journal, WAL), only on the thread of the script | box, phone |
| `image.load_file`, `device.play_sound`, `utils.video_to_album`, Core ML and ONNX models, `app.install` | a private copy the framework can read, gone after the script | box: image; the rest read |
| `os.execute`, `os.run`, `io.popen`, `dpopen`, `sys.task`, `sys.nohup`, `start_*`, `root_start`, `posix.spawn/popen/exec`, `spawn` | the program is started as root; as the app when the system refuses that (`root_start`: root or an error) | box, phone |
| the built-in shell | the functions above; `id` and `whoami` tell the truth about the app (501) | box |
| `sys.kill`, `sys.killall`, `killall_except_self`, `posix.kill/killpg`, `kill_all_children`, `app.close`, `app.quit` | `kill`, repeated by the helper | box, phone |
| `app.used_memory`, `app.lsof` | libproc, repeated by the helper | read |

Not as root: `ffi`/`alien`/`objc_*` calls into C libraries act as the app; `sys.dlopen`; `posix.bind` of a socket file; web pages opened from a file in a folder of root; `os.restart` with a script in such a folder. Closed descriptors aside, a file that was opened stays usable whoever opened it.
Cost on the PC: a refused `stat` 0.03 ms, a refused `open` 0.04 ms (allowed: 0.002 and 0.003 ms).

## The script lives inside the app
The original gives every script a process of its own. Here `posix._exit`, `abort`, `exec*`, `raise`, `kill` of the own process and an unhandled `alarm` end the script, not the app. Environment, signal handlers, locale, umask, limits, working folder and child programs are put back or ended when the script ends (`tests/stdstop.c`). A child made by `posix.fork` must use plain Lua and `posix` only.
`load` accepts bytecode only when this script made it with `string.dump` or `lua_closure_dump`. `debug.getregistry` returns a copy, `debug.getmetatable` hides the finalizer of engine objects, and upvalues of engine functions are not shown. C modules (`package.loadlib`) cannot be loaded.

## Lua 5.4 made to behave like the original's 5.3
`"10" + 5` is `15.0`, `"1" << 2` works, `%q` quotes numbers, messages of failed arithmetic use the 5.3 wording, `math.atan2` exists. Left as in 5.4: the generational collector, `<const>`, `coroutine.close`, `math.random(0)`, `math.randomseed` returning two numbers, `%p`, and code points above 10FFFF in `\u{…}`.

## Not compared
| Name | Assumed here | Open question |
|---|---|---|
| `thread.set_block`, `set_no_block`, `set_strict_sleep`, `set_daemon`, `center_loop_set`, `disable`, `disabled`, `notify`, `exit` | see `handbook.lua` | arguments and exact effect |
| `dpopen.*` | two-way pipe object with `read`, `write`, `lines` | what `open` returns; the arguments of `start` and `async_run_write` |
| `functor`, `argchecker` | binding with placeholders; argument order taken from parameter counts | order of `check_value_ex`, `opt_value_ex`, `bad_arg` |
| `minirsa.*` | `(data, key)`, PKCS#1 v1.5, SHA-256 signatures | argument order, padding, digest |
| `print.limit`, `make_print` | bytes kept by `print.out()` | unit and default |
| `root_state` is ours. `sys.nohup`, `sys.signal`, `sys.port`, `sys.task0`, `sys.killall_except_self`, `sys.rm_rf`, `sys.remove_all_xattrs`, `sys.dlopen`, `sys.set*id` | POSIX meaning; `port` is 46952 | arguments and results |
| `os.setenv`, `os.setlocale`, `os.tmpname`, `os.run` with a limit | `true`; standard Lua; seconds | results; whether the number is seconds |
| `file_manager_*` functions, `file(…)`, `file.set_line` with nil | as `file.*`; not callable | argument order of `file_manager_zip` and `_unzip`; what calling `file` does |
| `start_daemon`, `start_daemon_write`, `start_cmd_daemon`, `root_start`, `fork_dostring`, `run_with_mobile_sync`, `kill_all_children`, `spin_*` | see `std_extra.lua` | arguments and results |
| `been_require`, `is_being_required` | documented: true after the first `require` | the original showed `true` in a script started through its API |
| text files that end with a line break | the last line break is not an extra line | same |
