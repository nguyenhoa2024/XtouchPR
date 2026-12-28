# cffi-lua (vendored)

| | |
|---|---|
| Library | cffi-lua 0.2.4 development tree, the `ffi` module of scripts |
| Author, licence | q66, MIT (`LICENSE` = upstream `COPYING.md`) |
| Source | https://github.com/q66/cffi-lua, commit `2621884230c9072ad77f7379609b74c9d6dbeb86` |

`src/<name>` is `cffi_<name>` here (Xcode wants unique file names); `src/lua.cc` (empty) is left out. Changes, each marked "XtouchPR":
1. Calls: arguments, result and variadic types live on the C stack, so that one function can run on two threads or be called again by its own callback; the result buffer is as large as the returned structure
   (upstream writes structures over 16 bytes past it); structures passed to `...` go by pointer as documented.
2. The script lock (`Lua/compat/ffi_lock.h`) is given away during a foreign call. Callbacks run in protected mode: on the coroutine that made the call, or on a new one when another thread calls. An error on the
   same thread is raised when the foreign function returns, not thrown through its frames. An Objective-C exception becomes a Lua error.
3. A callback owns its type, survives the collection of the cdata it was made with and of the coroutine that made it, and does nothing once its script is over.
4. A Lua function given directly as an argument (or returned by a callback) becomes a callback; upstream crashed. One callback per function and type. A callback cast to
   another function type keeps its address (upstream passed NULL).
5. `callback[<not a string>]` is a Lua error; no global `operator new`/`delete`; byte order without a build system; `tostring` of a 64-bit integer ends without a zero byte.
6. An enum has its name as text (`tostring` of a value or a type; upstream passes NULL to strlen).
7. A pointer compared (`<`, `<=`) with a value that is not cdata, or a type compared with one, is a Lua error; upstream read a NULL cdata.
8. Whole numbers: `x / 0` is 0, `x % 0` is `x`, the smallest number divided by -1 is itself, on every processor (undefined in C; x86 ended the process).
