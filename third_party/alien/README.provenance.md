# alien (vendored)

| | |
|---|---|
| Library | alien 0.7.1, `require 'alien'` / `require 'alien_c'` |
| Author, licence | Fabio Mascarenhas, MIT (`LICENSE`, text from `doc/alien.md`) |
| Source | https://github.com/mascarenhas/alien, commit `d19b4022188a961af2e6931f748f71fcb36426d7` (same sources as tag v0.7.1) |

`alien.c` = `src/alien.c`, `alien_struct.h` = `src/struct.c` (included, not compiled), `Lua/compat/ffi_alien.lua` = `src/alien.lua` (`table.unpack`). Changes, marked "XtouchPR":
1. Lua 5.4; no configure step.
2. Callbacks: made for memory that is not both writable and executable (upstream passed the data address of the closure as the function), run in protected mode under the script lock on any thread, do nothing once
   the callback object or the script is gone. Foreign calls give the script lock away.
3. Integers keep 64 bits. Values up to 2^53 are returned as floats like upstream.
4. `longlong`/`ulonglong` also as results, in buffers and in callbacks; `alignof`, `toNSInteger`, `toNSUInteger`, `toCGFloat` (names the original engine has).
5. A function called before `types()` takes no arguments and returns nothing (upstream: an empty call description); wrapped integers are 64-bit; memory is freed when a library cannot be opened.
