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
`sys.getuid()` is 0 with the helper, `sys.geteuid()` 501 inside `run_with_mobile_sync`. `root_state()` returns `pid`, `uid`, `who` of the helper, `errno`, `step`, `reason` of the last start that failed, `starts`, `calls`; without a helper the log says so once per script and everything works with the rights of `mobile`. `run_with_mobile_sync(f)` runs `f` without root.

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

## Modules compared on 24 December 2026
`tests/compat/observed_cx.lua` replays 1399 answers, `std_rsa.lua` those of `minirsa` with keys made on the spot.
- `argchecker`: `check_value(number, type, …)`, `check_value_ex(function name, number, argument name, type, …)`, `opt_value(number, type, default, …)`, `opt_value_ex(function name, number, argument name, type, default, …)` look at that argument of `…`; `bad_arg(function name, number, argument name, wanted, got [, level])`. A type is searched for as a text inside the list ("string.table"); then numbers and texts are converted.
- `functor(f)` gives a table that calls `f` with itself first; `placeholders(i)` is one place holder (1 to 1000), `bind(f, …)` a plain function that needs all of its places and drops further arguments.
- `print` and `make_print()`: `out()` joins the lines without a last line break, tables are written out, `limit` counts the text (4 MiB), oldest lines go first, a longer line goes too.
- `minirsa`: `private_sign(digest, key [, hash])`, `public_verify(digest, key, signature [, hash])` sign what they get, without hashing it (default "sha1"); the others `(data, key)`.
- `dpopen.open(command)`, `dpopen.start(program, …)` give ordinary file handles that are read and written; `wclose` ends the input; every file handle has `getpid`, `getfd`, `setnonblock`, `wclose`. Without a shell the command runs in the built-in one with the first read, `wclose` or `close`.
- `sys.task`: `launch()` answers true or false and the reason, `read()` waits for data, `read('nb')` does not; `suspend resume release args exe_path uid gid pgid qos set_…` exist. An owner set with `set_uid` changes nothing, as there.
- `file(path)`: an object with the functions of `file` as methods; it stands for its path in them.
- `os.run(command or { program, … } [, seconds [, input]])`: after the time `false, "killed", 9` and what was written so far, in the built-in shell too.
- `thread.set_no_block(id)` = `set_daemon(id, true)`, `set_block(id)` = `set_daemon(id, false)`: the script ends when only such tasks are left, itself included. `center_loop_set` takes a table of settings (`wake`, `sens`, `cfrunloop`); it and `set_strict_sleep`, `notify` have no visible effect.
- `run_with_mobile_sync(f, …)` answers `true, results` or `false` (here with the error). `maxline_pcall(n, f, …)` fails before line n + 1. `sys.lchmod` and relatives take 420, "0644" and "rw-r--r--" and answer 0.
- An error names the function as the calling line does: "to field 'get_color'", "to global 'intToRgb'", "to local 'f'" for functions with named arguments, only 'mkdir_p' for the others, the full name through `pcall(f, …)`. `Lua/handbook/handbook.lua`, `P.error`.

Different on purpose: errors raised inside a bound function arrive (the original loses them), `bad_arg` with wrong arguments fails at another place, RSA takes DER keys too, a failed `sys.lchmod` gives nil and the reason instead of -1 and refuses a missing mode (the original then takes all rights away), objects of `sys.task` are equal when they are the same, `tostring` of `json.null`.

## `require('no_os_execute')`
Work on files and programs without a shell: the module of that name in the original (`_VERSION` 0.4.3). Written from what the original answered and left on the disk of the phone on 25 Dec 2026, in a scratch folder of its own (`tests/compat/observed_noexec.lua`). The functions never raise for a path that is missing; they raise only for an argument of the wrong kind, worded as a C function called through `pcall` words it (`bad argument #1 to '?' (string expected, got table)`). A number given as a path is its digits.

| Call | Does | Returns |
|---|---|---|
| `mkdir_p(path, …)` | makes every folder named, with the folders above it | nothing, also when it could not |
| `cp_r(from, to)` | copies a file or a whole folder. An existing folder `to` receives it under the name of what `from` really is (a link given as `from` is followed, so a link `l -> dir` lands as `dir`); a new name needs the folder before its last `/`. Folders are merged, files replaced (a replaced file keeps its rights; a file is written through a link that stands in its place, also one that leads nowhere). Inside the tree links stay links: such a link replaces a file or a link of its name. Nothing replaces a folder with a file or a link, or a file with a folder. Rights, owner and dates are not carried over. Further arguments are not read | a list of complaints, empty when all went well, in the order of the folder: `No such file or directory "<from>"`; `<from> == <to>` (both as given) when they are the same item or `to` is the folder `from` is in; `cannot create directory "<to>": No such file or directory`; with real paths: `cannot overwrite non-directory "<to>" with directory "<from>"`, `cannot overwrite directory "<to>" with file "<from>"`, `<to>: <reason> "<to>"` for a file that cannot be written (`Is a directory` when `to` holds a folder of that name) |
| `rm_rf(path, …)` | deletes every item named; a link goes, not what it points to | a list of complaints: `<path>: No such file or directory "<path>"`. A name of one character is the error `bad argument #n to '?' (path too short)` |
| `clear_dirs(path, …)` | empties every folder named (hidden items too); the folder stays; a link to a folder empties that folder | a list of complaints: `not a directory "<path>"` |
| `lchmod_r(path, mode)` | rights for the item and all below it, links themselves included. `mode` is a whole number (or its text) read by its decimal digits: `755` is rwxr-xr-x. This differs from `sys.lchmod_r`, which takes the number as it is | nothing. Errors: `(integer expected, got …)`, `(mode value range 0000 ~ 7777, got 77777)`, `(mode value range 0000 ~ 7777, field range 0 ~ 7, got 0448)` |
| `lchown_r(path, uid, gid)` | owner for the item and all below it; whole numbers (or their text) | nothing |
| `lchownmod_r(path, uid, gid, mode)` | both at once | nothing |
| `killall(signal, name, …)` | `sys.killall` | nothing |
| `run_cmd(program, argument, …)` | `require('spawn').run` | `true, "exit", 0`; `nil, "exit", code`; `nil, message, errno` when it could not start |
| `system(line)` | `require('spawn').system`: `/bin/sh -c line` | the same; on a phone without `/bin/sh`: `nil, "No such file or directory", 2`, as the original on such a phone. `os.execute` has a shell of its own and works there |
| `respring()` | restarts SpringBoard | nothing |

```lua
local nx = require 'no_os_execute'
nx.mkdir_p(XXT_HOME_PATH .. '/work/a', XXT_HOME_PATH .. '/work/b')
local wrong = nx.cp_r(XXT_HOME_PATH .. '/lua/scripts', XXT_HOME_PATH .. '/work/a')
for _, line in ipairs(wrong) do nLog(line) end
nx.lchmod_r(XXT_HOME_PATH .. '/work', 755)
assert(#nx.rm_rf(XXT_HOME_PATH .. '/work') == 0)
```

Not observed in the original, so ours by assumption: `respring` (it was never called there); the shortest path `rm_rf` accepts (one character was refused; here two or more are accepted); the wording for a file that cannot be read (taken to be that of one that cannot be written); a link inside the tree meeting a link to a folder (taken as meeting a folder); an owner below zero (−1 for the user made root the owner there; here every negative number is 0).

Known differences, on purpose: a folder copied into itself arrives once (the original nested it until the path was too long). One file under two names (a hard link) copied onto its other name stays as it is; the original answers `{}` as well but leaves the file empty. A pipe, socket or device is not read: `cannot copy special file "<path>"`.

## Rights and owner: arguments left out or wrong (compared on 25 December 2026)
`sys.chmod`, `sys.lchmod`, `sys.chown`, `sys.lchown`, `sys.lchmod_r`, `sys.lchown_r`, `sys.lchownmod_r` answer 0 when done, -1 when not, and 0 for a tree that does not exist. The arguments are read as the original reads them:

| Argument | Accepted | Otherwise |
|---|---|---|
| path | text, or a number (taken as its text) | `bad argument #1 to 'sys.lchmod_r' (string expected, got no value)` |
| rights | a whole number taken as it is (`493` = rwxr-xr-x; `493.0` too); text of three or four octal digits (`'755'`, `'0700'`); the nine letters of `ls -l` (`'rwxr-x---'`); **left out, `nil` or `''`: 0, every right is taken away** | `invalid mode: must be a integer or a string` (boolean, table, `755.5`); `` invalid mode: `78` length is not 9 or 4 ``; `` invalid mode: `rwx` contains invalid character 'r' at position 1 `` |
| owner, group | a whole number or its text; **left out or `nil`: stays as it is** | `number expected, got string`; `number has no integer representation` |

```lua
sys.lchown_r(XXT_HOME_PATH .. '/work', 501)          -- owner only, the group stays
sys.lchown_r(XXT_HOME_PATH .. '/work', nil, 501)     -- group only
sys.lchmod_r(XXT_HOME_PATH .. '/work', 'rwxr-xr-x')  -- the same as '755' and 493
```
Mind `sys.lchmod_r(path)` and `sys.lchownmod_r(path, uid, gid)` without rights: as in the original, the tree is left with no rights at all. Test: `tests/compat/observed_rights.lua`. Also observed: the nine-letter form takes `s`/`S` in the third and sixth place and `t`/`T` in the ninth (`'rwxr-xr-s'` is refused for its ninth letter); text of one or two digits is refused by its length.

## Not compared
| Name | Assumed here | Why not |
|---|---|---|
| `secureview.set_secure`, `set_ignores_hit`, `add_subview` with a view | hidden from screenshots, touches pass through, view inside a view -> boolean | the original's process ended on `add_subview` and `set_secure`; its handbook does not name the module. `create()` was compared |
| `start_daemon`, `start_cmd_daemon`, `root_start`, `start_daemon_write`, `dpopen.async_run_write` with a program | the number of the process | jobs were not to be started; without an argument the first and third start something there |
| `launch_submit`, `launch_remove`, `launch_start_lua_daemon`, `launch_stop_lua_daemon` | launchd's keys, or (label, program, …); a script file; `docs/ROOT-SYSTEM.md` | the same; wrong arguments give -1 (`launch_submit`) or an error |
| `fork_dostring`, `kill_all_children`, `sys.killall_except_self`, `sys.rm_rf`, `sys.clear_dir`, `sys.set*id`, `sys.signal` with a handler | see `std_extra.lua` | they reach other processes, or the state of the service itself, in which every script runs |
| `thread.disable` | no other task runs from then on; every function of the module but `msleep` of `sys`, `current_id`, `disabled` and `notify` is the error "`thread` is disabled." | the original starts the script again from its first line, without tasks; ours goes on |
| `sys.dlopen` | a pointer, or nil and the reason (0 there for a missing file) | pointers |
| run loop, `dispatch_*`, `IOHIDEvent*`, `cpdistributed_*`, `objc_*`, blocks, notifications, most of `alien` | `tests/compat/ffi.lua` | pointers and foreign objects |
| switches of the device, language, contacts, photos, calls, VPN, `clear.*`, `app.reinstall` | the handbook | they change the owner's device |
| `posix`: files that are written, processes, message queues, terminals, `pwd`, `grp` | the code of luaposix | effects outside of the script, account data |
| 23 functions of `image.cv` (`bitwise_or`, `moments`, `find_shapes` …) | the real OpenCV (`tests/cvmat`) | other functions of the module ended the original's process |
| `proc_queue_push_back` and relatives | the handbook | the store belongs to all scripts of the service |
| `coreml`, `onnxruntime` requests | the handbook | no model file |
| `xpp.ui_*`, `xui.reload`, `screen.capture2` | the handbook | windows, or the process ends |
| `been_require`, `is_being_required` | documented: true after the first `require` | the original showed `true` in a script started through its API |
