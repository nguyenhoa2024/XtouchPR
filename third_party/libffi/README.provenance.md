# libffi (vendored)

| | |
|---|---|
| Library | libffi 3.5.2, calls C functions and makes C callbacks at run time |
| Licence | MIT (`LICENSE`) |
| Source | https://github.com/libffi/libffi/releases/download/v3.5.2/libffi-3.5.2.tar.gz |
| SHA-256 | `f3a3082a23b37c293a4fcd1053147b371f2ff91fa7ea1b2a52e335676bac82dc` |
| Used by | `third_party/cffi-lua`, `third_party/alien` (iOS only; the Linux tests use the system's libffi) |

Only the arm64 part is here. Files and where they come from:
- `src/closures.c`, `src/prep_cif.c`, `src/types.c`, `include/ffi_cfi.h`, `include/ffi_common.h`, `include/tramp.h`: unchanged.
- `src/ffi_arm64.c` = `src/aarch64/ffi.c`, `src/sysv_arm64.S` = `src/aarch64/sysv.S`: only the name of the included `internal_arm64.h` changed.
- `src/internal_arm64.h` = `src/aarch64/internal.h`, `include/ffitarget_arm64.h` = `src/aarch64/ffitarget.h`: renamed, unchanged.
- `include/ffi.h` = `include/ffi.h.in` with the values configure fills in for aarch64-apple-ios (TARGET AARCH64, no long double, FFI_EXEC_TRAMPOLINE_TABLE 1).
- `src/sysv_arm64.c`: generated from the `.S` file by `gen_asm.py` (the preprocessed assembly as file-scope asm; same machine code). The app compiles this one.
- Written here: `include/fficonfig.h` (configure's result), `include/ffitarget.h` (chooses the architecture), `src/other_arch.c` (any other architecture, i.e. the Intel simulator: every function type is refused).

Callbacks need no generated code: the trampoline page is part of the signed app and is mapped again next to a data page (`vm_remap`).
3.4.6 does not assemble for iOS with current clang ("invalid CFI advance_loc expression"); 3.5.2 does.
