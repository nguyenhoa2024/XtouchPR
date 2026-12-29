/* third_party/libffi/src/closures.c as on iOS (trampoline tables), with a Mach made of malloc: many callbacks, freed in different orders. Run under AddressSanitizer. */
#include <ffi.h>
#include <stdio.h>
#include <stdlib.h>
int pages_live; void *ffi_closure_trampoline_table_page;
enum { N = 5000 };
int main(void) {
  static ffi_closure *c[N]; void *code; unsigned r = 1;
  for (int round = 0; round < 6; round++) {
    for (int i = 0; i < N; i++) if (!(c[i] = ffi_closure_alloc(sizeof(ffi_closure), &code)) || !code) return puts("FAIL: no closure"), 1;
    if (round < 3) { for (int i = 0; i < N; i += 2) ffi_closure_free(c[i]); for (int i = 1; i < N; i += 2) ffi_closure_free(c[i]); }
    else { for (int i = N - 1; i > 0; i--) { r = r * 1103515245u + 12345; int j = (int)((r >> 8) % (unsigned)(i + 1)); ffi_closure *t = c[i]; c[i] = c[j]; c[j] = t; } for (int i = 0; i < N; i++) ffi_closure_free(c[i]); }
    if (getenv("SHOW")) printf("tables left: %d\n", pages_live);
  }
  return puts("closures ok"), 0;
}
