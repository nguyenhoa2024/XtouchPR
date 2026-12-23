# Standard names of the original (Lua/compat/std*)

`tests/compat/std_original.lua` replays 618 calls recorded from the original (XXTouch 1.3.8, iPhone 6s, iOS 15.8.8); 275 more lines only run there, because their result depends on the device, the wording of Lua 5.4 or a deliberate difference (`bit32.rol` and `ror` always exist here). Everything below that is marked *not compared* follows upstream sources or a reading of the name; the open question is given.

## Programs
Commands run through the first shell found: `/var/jb/bin/sh`, `/var/jb/usr/bin/sh`, `/bin/sh`, `/usr/bin/sh`, `…/.jbroot-*/bin/sh`. Stock iOS has none; then the built-in shell (`std_shell.lua`) is used. `SHELL_EXE_PATH` names the shell found, or `/bin/sh`.

Built-in shell: `;` `&&` `||` `|` `!` `( )` `{ }`, quotes, `$VAR` `${VAR:-x}` `$(…)` `$((…))` `$?`, `*` `?` `[…]`, `>` `>>` `<` `2>` `2>&1` `&>`, `if` `while` `until` `for`. Not available: functions, `case`, here-documents, job control; a pipeline runs one command after the other.
Commands: `: true false echo printf exit break continue cd pwd export unset env set test [ sleep cat ls mkdir rmdir rm cp mv ln touch chmod chown head tail wc grep egrep fgrep sort uniq tee seq basename dirname date find which command uname id whoami hostname sync md5sum sha1sum sha256sum kill killall ps uiopen open uicache unzip sh bash`, then programs in `PATH`.
`rm` and `sys.rm_rf` refuse an empty path, `/`, `.` and `..`. `uicache` always fails with a message. `grep` has no groups or alternatives.

The app runs as `mobile`, the original ran as root: what only root may do fails here with the system's message. `root_start` asks the system for a root process (entitlement `com.apple.private.persona-mgmt`). Jobs, `fork_dostring` and other system functions as root: `docs/ROOT-SYSTEM.md`.

## The script lives inside the app
The original gives every script a process of its own. Here `posix._exit`, `abort`, `exec*`, `raise`, `kill` of the own process and an unhandled `alarm` end the script, not the app; `kill(-1)` is refused. Environment, signal handlers, locale, umask, limits, working folder and child programs are put back or ended when the script ends (`tests/stdstop.c`). A child made by `posix.fork` must use plain Lua and `posix` only.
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
| `sys.nohup`, `sys.signal`, `sys.port`, `sys.task0`, `sys.killall_except_self`, `sys.rm_rf`, `sys.remove_all_xattrs`, `sys.dlopen`, `sys.set*id` | POSIX meaning; `port` is 46952 | arguments and results |
| `os.setenv`, `os.setlocale`, `os.tmpname`, `os.run` with a limit | `true`; standard Lua; seconds | results; whether the number is seconds |
| `file_manager_*` functions, `file(…)`, `file.set_line` with nil | as `file.*`; not callable | argument order of `file_manager_zip` and `_unzip`; what calling `file` does |
| `launch_submit`, `launch_remove`, `launch_start_lua_daemon`, `launch_stop_lua_daemon` | launchd's keys, or (label, program, …); a script file | arguments and results; whether a script daemon starts again after a normal end |
| `start_daemon`, `start_daemon_write`, `start_cmd_daemon`, `root_start`, `fork_dostring`, `run_with_mobile_sync`, `kill_all_children`, `spin_*` | see `std_extra.lua` | arguments and results |
| `been_require`, `is_being_required` | documented: true after the first `require` | the original showed `true` in a script started through its API |
| text files that end with a line break | the last line break is not an extra line | same |
