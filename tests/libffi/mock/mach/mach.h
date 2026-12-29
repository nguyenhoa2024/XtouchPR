/* What closures.c uses of Mach, on malloc: the sanitizer sees every use of a table after its end. */
#include <stdint.h>
#include <stdlib.h>
typedef uintptr_t vm_address_t; typedef int vm_prot_t, kern_return_t;
enum { KERN_SUCCESS = 0, VM_FLAGS_ANYWHERE = 1, VM_FLAGS_OVERWRITE = 2, FALSE = 0, VM_PROT_EXECUTE = 4, VM_INHERIT_SHARE = 0, PAGE_MAX_SIZE = 16384 };
#define mach_task_self() 0
extern int pages_live;
static inline kern_return_t vm_allocate(int t, vm_address_t *a, size_t n, int f) { (void)t; (void)f; *a = (vm_address_t)malloc(n); pages_live += *a != 0; return !*a; }
static inline kern_return_t vm_deallocate(int t, vm_address_t a, size_t n) { (void)t; (void)n; free((void *)a); pages_live--; return 0; }
static inline kern_return_t vm_remap(int t, vm_address_t *a, size_t n, size_t m, int f, int s, vm_address_t from, int c, vm_prot_t *cur, vm_prot_t *max, int i) { (void)t; (void)a; (void)n; (void)m; (void)f; (void)s; (void)from; (void)c; (void)i; *cur = *max = VM_PROT_EXECUTE; return 0; }
static inline kern_return_t vm_protect(int t, vm_address_t a, size_t n, int c, vm_prot_t p) { (void)t; (void)a; (void)n; (void)c; (void)p; return 0; }
