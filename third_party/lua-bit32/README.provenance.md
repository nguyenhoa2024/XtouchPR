# bit32 of Lua 5.3 (vendored)

| | |
|---|---|
| Library | `src/lbitlib.c` of Lua |
| Version | **5.3.6** |
| Licence | **MIT** (`LICENSE` = notice of src/lua.h) |
| Source | https://www.lua.org/ftp/lua-5.3.6.tar.gz |
| SHA-256 (tar.gz) | `fc5fd69bb8736323f026672b1b7235da613d7177e72558893a0bdcd320466d60` |
| Used for | `bit32.*` |

One change: shifting and rotating by the smallest integer no longer negates it (undefined in C; `negate`, `b_shift`). Not in project.yml: included by `Lua/compat/std_libs.c`.
