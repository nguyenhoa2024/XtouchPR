# lunix (vendored)

| | |
|---|---|
| Library | lunix: Lua bindings for Unix APIs (`src/unix.c`, `src/unix-getopt.c`) |
| Version | **rel-20230807**, commit `e868d18996960887637959653db4ae56ce281b4e` (also the head of the default branch on 25 Dec 2026) |
| Licence | **MIT** (`LICENSE`) |
| Source | https://github.com/wahern/lunix/archive/refs/tags/rel-20230807.tar.gz |
| SHA-256 (tar.gz) | `769874aa5a282ac12174125024b00d632ad3c68781d073c135ef9f539d791ee2` |
| Used for | `require('unix')` |

| upstream file | SHA-256 |
|---|---|
| `src/unix.c` (before `moc.patch`) | `00b16d50aebb2ae9174256019326c3ee9dd3f2e1021298b2976c69be537d7327` |
| `src/unix-getopt.c` (unchanged) | `743b2b0a52a66c03b46dabad6ff86d2f9353b5accf5b8e7cd7962c23dfc6b661` |

Not in project.yml: `Lua/extlibs/lunix.c` includes `src/unix.c` and puts its own versions of the system calls in front of it (paths, root helper, Stop, descriptors, signals; see there). `Lua/extlibs/unix.lua` replaces
`sleep`, `fork`, `exec*`, `exit`, `kill`, `raise`, `alarm` and a few more.

Local changes, `moc.patch` (`patch -R` gives the upstream file, tests/run-automation.sh checks it):
- reading the umask and symbolic modes go to `lunix.c` when it defines `U_GETUMASK`: upstream forks a child to read the umask, which iOS refuses, and its `chmod(f, "u+w")` forgets the rights the file has, against its own manual;
- a file handle that was closed is an error: from Lua 5.2 on the closed `FILE *` stays in the handle, and upstream would use it;
- `open(path, "a")` creates the file and `"a+"` also reads, as `fopen` does;
- `setgroups` no longer runs over the Lua stack with a long list.

`unix.unsafe` (raw memory, `luaopen_unix_unsafe`) is compiled but not offered to scripts.
