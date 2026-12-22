/* XtouchPR: libffi is built for arm64 only. On any other architecture every function type is refused, so scripts get an error instead of a crash. */
#if !defined(__aarch64__) && !defined(__arm64__)
#include <fficonfig.h>
#include <ffi.h>
#include <ffi_common.h>
ffi_status ffi_prep_cif_machdep(ffi_cif *cif) { (void)cif; return FFI_BAD_ABI; }
ffi_status ffi_prep_cif_machdep_var(ffi_cif *cif, unsigned int fixed, unsigned int total) { (void)cif; (void)fixed; (void)total; return FFI_BAD_ABI; }
void ffi_call(ffi_cif *cif, void (*fn)(void), void *rvalue, void **avalue) { (void)cif; (void)fn; (void)rvalue; (void)avalue; }
ffi_status ffi_prep_closure_loc(ffi_closure *closure, ffi_cif *cif, void (*fun)(ffi_cif *, void *, void **, void *), void *user_data, void *codeloc) {
  (void)closure; (void)cif; (void)fun; (void)user_data; (void)codeloc; return FFI_BAD_ABI;
}
void *ffi_closure_alloc(size_t size, void **code) { (void)size; *code = 0; return 0; }
void ffi_closure_free(void *closure) { (void)closure; }
#else
typedef int moc_libffi_arm64;
#endif
