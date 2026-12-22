/* XtouchPR: picks the machine part of libffi. Only arm64 has one here; any other architecture (the Intel simulator) compiles and reports "not available" (src/other_arch.c). */
#ifndef MOC_LIBFFI_TARGET_H
#define MOC_LIBFFI_TARGET_H
#if defined(__aarch64__) || defined(__arm64__)
#include "ffitarget_arm64.h"
#else
#ifndef LIBFFI_ASM
typedef unsigned long ffi_arg;
typedef signed long ffi_sarg;
typedef enum ffi_abi { FFI_FIRST_ABI = 0, FFI_SYSV, FFI_LAST_ABI, FFI_DEFAULT_ABI = FFI_SYSV } ffi_abi;
#endif
#define FFI_CLOSURES 1
#define FFI_NATIVE_RAW_API 0
#define FFI_TRAMPOLINE_SIZE 16
#endif
#endif
