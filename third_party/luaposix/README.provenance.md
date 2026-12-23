# luaposix (vendored)

| | |
|---|---|
| Library | luaposix: POSIX bindings for Lua |
| Version | **36.3** |
| Licence | **MIT/X11** (`LICENSE`) |
| Source | https://github.com/luaposix/luaposix/archive/refs/tags/v36.3.tar.gz |
| SHA-256 (tar.gz) | `82cd9a96c41a4a3205c050206f0564ff4456f773a8f9ffc9235ff8f1907ca5e6` |
| Used for | `require('posix')` and its submodules |

Unchanged upstream files: `ext/posix/**/*.c`, `ext/include/_helpers.c`, `lib/posix/*.lua`. Added here: `ext/posix/_helpers.c` and `ext/posix/sys/_helpers.c` (one include line each, so that no include path is needed).
The C files are not in project.yml: `Lua/compat/std_posix.c` includes them as one file and replaces the blocking system calls with versions that stop when the user presses Stop. The Lua files are embedded by `tests/compat_embed.sh`
into `Lua/compat/std_luaposix_embed.c`. `Lua/compat/std_posix.lua` replaces what would end or replace the app's process (`_exit`, `abort`, `raise`, `kill` of the own process, `exec`, `signal`, `alarm`).
