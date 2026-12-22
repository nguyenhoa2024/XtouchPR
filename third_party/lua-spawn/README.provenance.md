# lua-spawn (vendored)

| | |
|---|---|
| Library | lua-spawn (scm), `require 'spawn.posix'`, `spawn`, `spawn.wait` |
| Author, licence | Daurnimator, MIT (`LICENSE`) |
| Source | https://github.com/daurnimator/lua-spawn, commit `b2f1629754a3e78edab1f69c71e7d7334cbe4e92` |

`spawn_posix.c` = `spawn/posix.c` without the include of compat-5.3 (Lua 5.4 needs none). `Lua/compat/ffi_spawn.lua` = `spawn/init.lua` + `spawn/wait.lua`, waiting through the engine so that Stop works.
