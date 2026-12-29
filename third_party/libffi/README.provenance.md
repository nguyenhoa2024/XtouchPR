# libffi (vendored)

| | |
|---|---|
| Library | libffi 3.5.2, calls C functions and makes C callbacks at run time |
| Licence | MIT (`LICENSE`) |
| Source | https://github.com/libffi/libffi/releases/download/v3.5.2/libffi-3.5.2.tar.gz |
| SHA-256 | `f3a3082a23b37c293a4fcd1053147b371f2ff91fa7ea1b2a52e335676bac82dc` |
| Used by | `third_party/cffi-lua`, `third_party/alien` (iOS only; the Linux tests use the system's libffi) |

Only the arm64 part is here. Files and where they come from:
- `src/types.c`, `include/ffi_cfi.h`, `include/tramp.h`: unchanged. `src/closures.c`, `src/prep_cif.c`, `include/ffi_common.h`: with `xtouchpr.patch`.
- `src/ffi_arm64.c` = `src/aarch64/ffi.c`, `src/sysv_arm64.S` = `src/aarch64/sysv.S`: only the name of the included `internal_arm64.h` changed; `ffi_arm64.c` also with `xtouchpr.patch`.
- `src/internal_arm64.h` = `src/aarch64/internal.h`, `include/ffitarget_arm64.h` = `src/aarch64/ffitarget.h`: renamed, unchanged.
- `include/ffi.h` = `include/ffi.h.in` with the values configure fills in for aarch64-apple-ios (TARGET AARCH64, no long double, FFI_EXEC_TRAMPOLINE_TABLE 1).
- `src/sysv_arm64.c`: generated from the `.S` file by `gen_asm.py` (the preprocessed assembly as file-scope asm; same machine code). The app compiles this one.
- Written here: `include/fficonfig.h` (configure's result), `include/ffitarget.h` (chooses the architecture), `src/other_arch.c` (any other architecture, i.e. the Intel simulator: every function type is refused).

Callbacks need no generated code: the trampoline page is part of the signed app and is mapped again next to a data page (`vm_remap`).
3.4.6 does not assemble for iOS with current clang ("invalid CFI advance_loc expression"); 3.5.2 does.

## Changes: xtouchpr.patch
Fixes of libffi 3.8.1 to 3.8.3 for the files that are here, taken from https://github.com/libffi/libffi/releases/download/v3.8.3/libffi-3.8.3.tar.gz (SHA-256 `ec4eced49619165c5a18a66b00a0a501250e74eb1b0e7b6547c8beabf95a98e2`):
- GHSA-23hx-9rxv-9qfp: the list of trampoline tables (`closures.c`); a table is also given up when memory runs out.
- GHSA-qm7c-43w3-74jg, GHSA-wc36-xxj4-cxh5, GHSA-vg77-j273-647r, GHSA-h52h-3759-xqm4 (A, C): room, alignment and place of structures passed by reference, small structures on the stack of Apple's systems, registers without an argument are 0 (`ffi_arm64.c`).
- GHSA-76jh-g582-v8x4, GHSA-rg7h-586f-j3jq: limits for the number and size of arguments and the depth of structures (`prep_cif.c`).

3.8.3 itself was not taken: its assembly and its new types (vectors, 128-bit integers) could only be proved on a device. `sysv_arm64.S` is that of 3.5.2.
Test: `tests/libffi/run.sh` (trampoline tables under AddressSanitizer, arm64 calls under qemu).
