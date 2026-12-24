# Standard names of the original (Lua/compat/std*)

`tests/compat/std_original.lua` replays 618 calls recorded from the original (XXTouch 1.3.8, iPhone 6s, iOS 15.8.8); 275 more lines only run there, because their result depends on the device, the wording of Lua 5.4 or a deliberate difference (`bit32.rol` and `ror` always exist here). Everything below that is marked *not compared* follows upstream sources or a reading of the name; the open question is given.

## Programs
Commands run through the first shell found: `/var/jb/bin/sh`, `/var/jb/usr/bin/sh`, `/bin/sh`, `/usr/bin/sh`, `…/.jbroot-*/bin/sh`. Stock iOS has none; then the built-in shell is used: `std_lang.lua` (language), `std_builtins.lua` (its own commands), `std_shell.lua`, `std_filters.lua`, `std_grep.lua`, `std_sed.lua`, `std_awk.lua`, `std_tar.lua` (programs), `std_regex.c` (regular expressions). `SHELL_EXE_PATH` names the shell found, or `/bin/sh`.

Built-in shell: the language is that of dash 0.5.11 (order of expansion, texts, line numbers, exit codes), GNU sed 4.8 (without `e`) and GNU grep 3.7 (`-P`: `\d \w \s \b \K`, lazy operators, `(?:` `(?=` `(?!` `(?<=` `(?<!` `(?i)`); with `bash -c`, `bash file` or `#!/bin/bash` that of bash 5.1: arrays, `declare -A`, `[[ ]]`, `(( ))`, `for ((`, `{a,b}`, `$'…'`, `<<<`, `<( )`, `>( )`, `${x/a/b}` `${x:1:2}` `${x^^}` `${!x}`, `select`, `mapfile`, `PIPESTATUS`, `pipefail`. Commands are read and run one after the other: a mistake in line 9 does not stop line 8.
Deliberate differences from dash: `[[ ]]`, `(( ))`, `let`, `source`, `<<<`, `&>`, `set -o pipefail` also work with `sh`, where dash reports a mistake. Limits: one process, so the parts of a pipeline and background jobs take turns (a job runs until it sleeps; what still runs at the end gets ten seconds); `$!` counts from 100001 and only our `kill` and `wait` know it; `kill $$` ends the shell, not the app; `ulimit` only shows. Not there: job control with Ctrl-Z, `bind`, `complete`, `coproc`, `fc`, `declare -n`, regular file names of `>( )` before the command has ended.
A command of ours has the path of the program it stands for: `which sed` and `command -v sed` print `/usr/bin/sed`; that path, and the name in `/bin`, `/sbin`, `/usr/sbin`, `/usr/local/bin` or below `/var/jb`, runs it and passes `[ -x … ]` as long as no real file is there.
Tests: `tests/compat/std_shell.lua` in the engine; `python3 tests/shell_compare.py <engine>` runs `tests/shell_cases.txt` and random scripts (`tests/shell_random.py`) in dash, bash and here and compares exit code, output, messages and files.
Commands: `: true false echo printf exit break continue cd pwd export unset env set test [ sleep cat ls mkdir rmdir rm cp mv ln touch chmod chown head tail wc grep egrep fgrep sort uniq tee seq basename dirname date find which command uname id whoami hostname sync md5sum sha1sum sha256sum kill killall ps uiopen open uicache unzip sh bash`, then programs in `PATH`.
Programs of `std_more.lua` (options, messages and exit codes of GNU coreutils, util-linux, gzip and debianutils; those only Darwin has as on Darwin; compared with real ones by `tests/shell_compare.py`):
- text: `fmt expand unexpand join pr ptx csplit shuf tsort numfmt factor jot dir vdir diff3 sdiff`; checksums and encodings: `sum md5sum sha1sum sha224sum sha256sum sha384sum sha512sum b2sum base32 basenc`
- compressed files: `zcat zgrep zegrep zfgrep zcmp zdiff zless zmore znew zforce compress uncompress funzip zipinfo`, `xz unxz xzcat lzma unlzma lzcat` (liblzma of the system)
- files: `dd truncate shred link unlink mkfifo mknod chgrp chflags xattr pathchk tempfile locate updatedb run-parts savelog`; the database of `locate` is `1ferver/caches/locatedb`, made by `updatedb`
- system: `umask printenv arch machine nproc hostid hostinfo pagesize getconf groups logname who w users pinky last stdbuf renice taskpolicy wait4path getent getopt dmesg memory_pressure sw_vers halt shutdown`, terminal: `clear reset tput stty tty dircolors`
- `openssl`: `dgst` (md5, sha1, sha2, HMAC), `enc` (AES cbc ecb ctr cfb ofb, `-K -iv`, passwords with `-md -pbkdf2 -iter -S`), `base64`, `rand`, `version`
- Differences: `chroot` and devices of `mknod` are refused, `ptx` and `sdiff` have no `-G -O -T` and `-o`, `openssl` knows no other algorithm, `stty` accepts settings without a terminal, `renice` leaves the script's own process alone, `umask` lasts until the end of the command line. `halt` and `shutdown` turn the device off, `shutdown -r` restarts it.
`rm` and `sys.rm_rf` treat an empty path as "No such file or directory" and, as rm(1), do nothing with names that end in `.` or `..`. `uicache` asks TrollStore for a refresh (docs/ROOT-SYSTEM.md; SpringBoard restarts).

## Root
The original runs scripts as uid 0. The app runs as `mobile` (501) and keeps a second process of the same binary that runs as root (`iOS/RootHelper.c`, entitlement `com.apple.private.persona-mgmt`): started in the background when the licence is known, or with the first script, kept between scripts, started again at once when it dies, gone with the app. Every call is made as the app first; when the system answers EACCES or EPERM the helper repeats it (`Lua/mocroot.c`). So nothing changes and nothing gets slower where the app has the right itself; files made there belong to `mobile`, files made by the helper to root. The error a script sees is the one root got (a sealed volume stays `Read-only file system`).
**Root deletion has no protection: `sys.rm_rf`, `file.remove`, `sys.clear_dir` and the shell's `rm -r` delete whatever path the script names, system folders and all user data included.** Links are removed, never followed. `sys.kill(-1, …)` and `sys.killall_except_self(signal)` without a name reach every process.
`sys.getuid()` stays 501. `root_state()` returns `pid`, `uid`, `who` of the helper, `errno`, `step`, `reason` of the last start that failed, `starts`, `calls`; without a helper the log says so once per script and everything works with the rights of `mobile`. `run_with_mobile_sync(f)` runs `f` without root.

### Which command runs as root
"yes" = made as the app, and by the root helper as soon as the system refuses the app (EACCES, EPERM), without a rule of ours in between. *box* = tested in `tests/roothelper/*.lua`: 199 calls give the same results in a folder the engine may use and in one only the helper may enter (`tests/run-automation.sh`, needs `bwrap`). *phone* = also in `tests/device/root_check.lua`, not run yet. *read* = exists on iOS only, checked by reading.

| Command | Root | How | Tested |
|---|---|---|---|
| `io.open/lines/input/output`, `loadfile`, `dofile`, `require`, `os.remove`, `os.rename`, `os.tmpname` | yes | the call; the helper hands over the open file | box, phone |
| `file.*`, `file_manager_*`, `path_resolve_symlinks` | yes | the call; `mkdir_p` sets owner and mode too | box, phone |
| `file.copy/move/remove`, `sys.rm_rf`, `sys.clear_dir`, `file.list(dir, true)`, `sys.lchmod_r/lchown_r/lchownmod_r` | yes | the whole folder as one request; Stop ends it within 0.1 s; copies are clones where the volume can do it | box, phone |
| `sys.stat/lstat/statvfs/realpath/lchown/lchmod/chmod/mkdir_p/free_disk_space/remove_all_xattrs` | yes | the call | box, phone |
| `lfs.*`, `file.chdir` | yes | a folder the app may not enter is kept by name, relative paths are joined to it | box, phone |
| `posix.*` (files, folders, `mkstemp`, `glob`, `dir`), `unix.*` | yes | the call | box |
| `json.load/dump`, `plist.*`, `image:save_*`, `zip.*`, `file.zip/unzip`, `http.download` | yes | opened through the same calls | box, phone: zip, image |
| `require 'zip'`, `archive`, `ftp` and `http` uploads, XPP and XUI files, TLS certificates, `matrix_dict` texts, `yaml` (takes text, no path) | yes | the same | read |
| `sqlite3` | yes | a database the app may not write is opened through a file layer of ours, `moc-root` (`Lua/extlibs/sqlite_root.c`): database, journal, WAL, shared memory, SQLite's own locks; all others through the system's. `ATTACH` of such a database only works from a connection that is one itself. I/O errors carry SQLite's extended code and the errno | box, also next to another SQLite program; phone: `tests/device/sqlite_probe.lua` |
| `image.load_file`; `device.play_sound`, `utils.video_to_album`, Core ML and ONNX models, `sys.dlopen`, `app.install` | yes | a private copy the framework can read, gone after the script | box: image; read |
| `os.execute`, `os.run`, `io.popen`, `dpopen`, `sys.task`, `sys.nohup`, `start_*`, `root_start`, `posix.spawn/popen/exec`, `spawn` | yes | started as root; as the app only when the system refuses that (`root_start`: root or an error) | box, phone |
| the built-in shell | yes | the functions above; `id` and `whoami` tell the truth about the app (501) | box |
| `sys.kill`, `sys.killall`, `killall_except_self`, `posix.kill/killpg`, `kill_all_children`, `app.close/quit` | yes | `kill`; -1 is every process | box, phone; never tested with -1 |
| `app.used_memory`, `app.lsof` | yes | libproc | read |
| `app.data_path`, `bundle_path`, `group_info` | not needed | the answer is a path; what is done with it is in the rows above | |
| `launch_*`, `fork_dostring`, `clear.*`, `app.uninstall`, `sys.halt/reboot`, resolution, device settings | see `docs/ROOT-SYSTEM.md` | | |
| file list, editor, web API, WebDAV of the app | yes, in the home folder | what a command left there as root is given to the app (owner 501), then the work is done again (`HomeAccess`) | box: the rules; phone: no |
| `ffi`, `alien`, `objc_*` calls into C libraries | no | the code runs in the app itself, as 501 | |
| `posix.bind` of a socket file, `webview` with a page in a folder of root, `os.restart` with a script there | no | opened by the system or by Swift, not by our calls | |
| `run_with_mobile_sync` | no | that is its purpose | box |

What is still refused for another reason than rights: `io.open` of pipes, terminals and sockets (a read could wait for ever and Stop would not work; `posix.fcntl.open` opens them), names in an archive that lead out of the target folder, `package.loadlib` (C modules of Lua 5.3 crash here), other processes' memory, injection, the privacy database. The web API and WebDAV reach the home folder only, because others on the network talk to them.
Cost on the PC: a refused `stat` 0.03 ms, a refused `open` 0.04 ms (allowed: 0.002 and 0.003 ms).

## The script lives inside the app
The original gives every script a process of its own. Here `posix._exit`, `abort`, `exec*`, `raise`, `kill` of the own process and an unhandled `alarm` end the script, not the app. Environment, signal handlers, locale, umask, limits, working folder and child programs are put back or ended when the script ends (`tests/stdstop.c`). A child made by `posix.fork` must use plain Lua and `posix` only. iOS refuses `fork` to an application (`nil, "Operation not permitted …", 1`): `sys.task`, `posix.spawn` and `os.execute` start programs instead.
`load`, `loadfile`, `dofile` and `require` accept bytecode that `string.dump` or `lua_closure_dump` of XtouchPR made, also from a file and in a later run (it ends with a checksum), and chunks compiled by Lua 5.3 (`luac` of a 64-bit system, `string.dump` of the original), which are checked and translated (`Lua/lmoc53.c`, docs/ORIGINAL-COMPARISON.md). Such files also run as the script itself. `debug.getregistry` returns a copy, `debug.getmetatable` hides the finalizer of engine objects, and upvalues of engine functions are not shown. C modules (`package.loadlib`) cannot be loaded.

A `__gc` written in Lua never runs inside a native function (5.3 could run it at any allocation): it waits until the function has returned. `collectgarbage()` and the end of the script run all of them.

`sys.task`: a stream nobody set is a pipe; `wait_until_exit` keeps what the program writes for `:stdout():read()` and ends an input the script never asked for.
`require` finds the engine's tables by name (`touch`, `sys`, `app` …), as in the original.

## Lua 5.4 made to behave like the original's 5.3
`"10" + 5` is `15.0`, `"1" << 2` works, `%q` quotes numbers, messages of failed arithmetic use the 5.3 wording, `math.atan2` exists. `math.randomseed` takes any number, `a <= b` works with `__lt` alone, a `for` step of 0 is no error (`tests/compat/lua53.lua`). Left as in 5.4: the generational collector, `<const>`, `coroutine.close`, `%p`, and code points above 10FFFF in `\u{…}`.

Compared on one phone, 23 Dec 2026 (`tests/compat/observed_cbase.lua`): the original is Lua 5.3.0-5.3.2, and these follow it in `Lua/*.c` (marked XtouchPR there): `math.random`/`math.randomseed` give the numbers of the system's `random()`, `math.random(0)` is an error; `gsub` and `gmatch` count an empty match right after a match (`("ab,c"):gmatch("[^,]*")` gives 4 pieces); `#t` with holes and the order of `pairs` for number keys (tables of up to 256 of them); `%05s` and other flags in `string.format`; `os.time(t)` leaves `t` alone and gives nil for a time that does not exist; `error(404)` gets a position; `pairs(nil)`, `ipairs(nil)` and `table.unpack(nil)` fail with "table expected"; `__ipairs`.
Not followed on purpose: `string.format('%s', 'a\0b')` keeps the whole string (the original cuts texts under 100 bytes at the NUL), `tonumber('9223372036854775808')` is a float (the original wraps around), `string.random` with a pool that is no multiple of the character length works (the original fails), `for i = math.maxinteger - 1, math.maxinteger` ends (the original never does).

## Not compared
| Name | Assumed here | Open question |
|---|---|---|
| `thread.set_block`, `set_no_block`, `set_strict_sleep`, `set_daemon`, `center_loop_set`, `disable`, `disabled`, `notify` | see `handbook.lua` | exact effect (`exit`, `kill`, `timer_start`, `wait`, `yield` were compared on 2026-12-23: tests/compat/observed_cy.lua) |
| `dpopen.*` | two-way pipe object with `read`, `write`, `lines` | what `open` returns; the arguments of `start` and `async_run_write` |
| `functor`, `argchecker` | binding with placeholders; argument order taken from parameter counts | order of `check_value_ex`, `opt_value_ex`, `bad_arg` |
| `minirsa.*` | `(data, key)`, PKCS#1 v1.5, SHA-256 signatures | argument order, padding, digest |
| `print.limit`, `make_print` | bytes kept by `print.out()` | unit and default |
| `root_state` is ours. `sys.nohup`, `sys.signal`, `sys.port`, `sys.task0`, `sys.killall_except_self`, `sys.rm_rf`, `sys.remove_all_xattrs`, `sys.dlopen`, `sys.set*id` | POSIX meaning; `port` is 46952 | arguments and results |
| `os.setenv`, `os.setlocale`, `os.tmpname`, `os.run` with a limit | `true`; standard Lua; seconds | results; whether the number is seconds |
| `file_manager_*` functions, `file(…)`, `file.set_line` with nil | as `file.*`; not callable | argument order of `file_manager_zip` and `_unzip`; what calling `file` does |
| `launch_submit`, `launch_remove`, `launch_start_lua_daemon`, `launch_stop_lua_daemon` | launchd's keys, or (label, program, …); a script file; `docs/ROOT-SYSTEM.md` | arguments and results; whether a script daemon starts again after a normal end |
| `start_daemon`, `start_daemon_write`, `start_cmd_daemon`, `root_start`, `fork_dostring`, `run_with_mobile_sync`, `kill_all_children`, `spin_*` | see `std_extra.lua` | arguments and results |
| `been_require`, `is_being_required` | documented: true after the first `require` | the original showed `true` in a script started through its API |
| text files that end with a line break | the last line break is not an extra line | same |
