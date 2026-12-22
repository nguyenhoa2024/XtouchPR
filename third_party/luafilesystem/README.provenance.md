# LuaFileSystem (vendored)

| | |
|---|---|
| Library | LuaFileSystem (`src/lfs.c`, `src/lfs.h`) |
| Version | **1.8.0**, the version the original reports |
| Licence | **MIT** (`LICENSE`) |
| Source | https://github.com/lunarmodules/luafilesystem/archive/refs/tags/v1_8_0.tar.gz |
| SHA-256 (tar.gz) | `16d17c788b8093f2047325343f5e9b74cccb1ea96001e45914a58bbae8932495` |
| Used for | `lfs.*`, `require('lfs')` |

Local change: `moc.patch` (stat, link and symlink are called so that the paths of the original folder can be redirected). Not in project.yml: included by `Lua/compat/std_libs.c`.
