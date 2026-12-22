/* XtouchPR: what libffi's configure writes for aarch64-apple-ios. Closures use the trampoline table (code pages that are part of the signed app, mapped again next to a data page):
   no writable or generated code. */
#ifndef LIBFFI_CONFIG_H
#define LIBFFI_CONFIG_H
#define FFI_EXEC_TRAMPOLINE_TABLE 1
#define HAVE_ALLOCA_H 1
#define HAVE_AS_CFI_PSEUDO_OP 1
#define HAVE_DLFCN_H 1
#define HAVE_HIDDEN_VISIBILITY_ATTRIBUTE 1
#define HAVE_INTTYPES_H 1
#define HAVE_MEMCPY 1
#define HAVE_STDINT_H 1
#define HAVE_STDLIB_H 1
#define HAVE_STRING_H 1
#define HAVE_SYS_STAT_H 1
#define HAVE_SYS_TYPES_H 1
#define HAVE_UNISTD_H 1
#define SIZEOF_DOUBLE 8
#define SIZEOF_LONG_DOUBLE 8
#define SIZEOF_SIZE_T 8
#define STDC_HEADERS 1
#define SYMBOL_UNDERSCORE 1
#if defined(__arm64e__)
#define HAVE_ARM64E_PTRAUTH 1
#endif
#ifdef LIBFFI_ASM
#define FFI_HIDDEN(name) .private_extern name
#else
#define FFI_HIDDEN __attribute__((visibility("hidden")))
#endif
#endif
