/* ffi_call of third_party/libffi for arm64 against functions compiled by clang: structures by value in every place an argument can have. Run by qemu-aarch64. */
#include <ffi.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
static int bad;
#define OK(c) do { if (!(c)) { bad++; printf("FAIL line %d: %s\n", __LINE__, #c); } } while (0)
#define FN(f) ((void (*)(void))(f))
typedef struct { uint64_t w[4]; } S32; typedef struct { _Alignas(16) uint64_t w[4]; } A16; typedef struct { _Alignas(64) uint64_t w[16]; } A64; typedef struct { uint64_t a, b, c; } T24;
typedef struct { float a; struct { float b, c; } i; } H3; typedef struct { double d; struct { float a, b; } i; } M;
static uint64_t sum; static void add(const void *p, int n) { const uint64_t *w = p; for (int i = 0; i < n; i++) sum = sum * 1000003 + w[i]; }
static void f16(S32 a, S32 b, S32 c, S32 d, S32 e, S32 f, S32 g, S32 h, S32 i, S32 j, S32 k, S32 l, S32 m, S32 n, S32 o, S32 p) {
  S32 *v[] = {&a, &b, &c, &d, &e, &f, &g, &h, &i, &j, &k, &l, &m, &n, &o, &p}; sum = 0; for (int x = 0; x < 16; x++) add(v[x], 4); }
static void f9(int64_t a, int64_t b, int64_t c, int64_t d, int64_t e, int64_t f, int64_t g, int64_t h, int64_t i, A16 s, int64_t last) { int64_t v[] = {a, b, c, d, e, f, g, h, i}; sum = 0; add(v, 9); add(&s, 4); add(&last, 1); }
static void fal(int64_t a, int64_t b, int64_t c, int64_t d, int64_t e, int64_t f, int64_t g, int64_t h, int64_t i, A64 s, T24 t, int64_t last) {
  int64_t v[] = {a, b, c, d, e, f, g, h, i}; sum = 0; if ((uintptr_t)&s % 64 == 0) add(v, 9); add(&s, 16); add(&t, 3); add(&last, 1); }
static float fh(H3 h, M m, float x) { return h.a + 2 * h.i.b + 4 * h.i.c + 8 * (float)m.d + 16 * m.i.a + 32 * m.i.b + 64 * x; }
static ffi_type *pick(ffi_type *t, int n, ffi_type **e, ffi_type *of) { for (int i = 0; i < n; i++) e[i] = of; e[n] = NULL; t->size = t->alignment = 0; t->type = FFI_TYPE_STRUCT; t->elements = e; return t; }
static void __attribute__((noinline)) deeper(ffi_cif *c, void (*f)(void), void **v, int n) { volatile char *p = __builtin_alloca((size_t)n + 1); p[0] = 0; ffi_call(c, f, NULL, v); }
void *ffi_data_to_code_pointer(void *p) { return p; }
int main(void) {
  ffi_type s32, a16, a64, t24, h3, in, m, *e1[17], *e2[17], *e3[17], *e4[4], *e5[3], *e6[3], *args[40]; void *v[40]; ffi_cif c; uint64_t want;
  pick(&s32, 4, e1, &ffi_type_uint64); S32 s[16]; for (int i = 0; i < 16; i++) { args[i] = &s32; v[i] = &s[i]; for (int j = 0; j < 4; j++) s[i].w[j] = (uint64_t)(i * 10 + j + 1) << 33; }
  OK(ffi_prep_cif(&c, FFI_DEFAULT_ABI, 16, &ffi_type_void, args) == FFI_OK); OK(c.bytes >= 16 * 32 + 8 * 8);
  f16(s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7], s[8], s[9], s[10], s[11], s[12], s[13], s[14], s[15]); want = sum; sum = 0; ffi_call(&c, FN(f16), NULL, v); OK(sum == want);
  pick(&a16, 4, e2, &ffi_type_uint64); a16.size = 32; a16.alignment = 16; int64_t n[10]; for (int i = 0; i < 10; i++) { n[i] = i + 101; args[i] = &ffi_type_sint64; v[i] = &n[i]; }
  A16 big = {{7, 8, 9, 10}}; args[9] = &a16; v[9] = &big; args[10] = &ffi_type_sint64; v[10] = &n[9];
  OK(ffi_prep_cif(&c, FFI_DEFAULT_ABI, 11, &ffi_type_void, args) == FFI_OK); f9(101, 102, 103, 104, 105, 106, 107, 108, 109, big, 110); want = sum; sum = 0; ffi_call(&c, FN(f9), NULL, v); OK(sum == want);
  pick(&a64, 16, e3, &ffi_type_uint64); a64.size = sizeof(A64); a64.alignment = 64; pick(&t24, 3, e4, &ffi_type_uint64); A64 wide; for (int i = 0; i < 16; i++) wide.w[i] = (uint64_t)i * 77 + 5; T24 t = {1, 2, 3};
  args[9] = &a64; v[9] = &wide; args[10] = &t24; v[10] = &t; args[11] = &ffi_type_sint64; v[11] = &n[9]; OK(ffi_prep_cif(&c, FFI_DEFAULT_ABI, 12, &ffi_type_void, args) == FFI_OK);
  fal(101, 102, 103, 104, 105, 106, 107, 108, 109, wide, t, 110); want = sum; int wrong = 0; for (int d = 0; d < 128; d += 8) { sum = 0; deeper(&c, FN(fal), v, d); wrong += sum != want; } OK(wrong == 0);
  /* a nested structure of floats goes in v registers, double and floats together do not */
  pick(&in, 2, e5, &ffi_type_float); h3 = in; ffi_type *eh[] = {&ffi_type_float, &in, NULL}, *em[] = {&ffi_type_double, &in, NULL}; h3.size = h3.alignment = 0; h3.elements = eh; m = h3; m.elements = em; H3 hv = {1, {2, 3}}; M mv = {4, {5, 6}}; float x = 7, r = 0;
  args[0] = &h3; args[1] = &m; args[2] = &ffi_type_float; v[0] = &hv; v[1] = &mv; v[2] = &x; OK(ffi_prep_cif(&c, FFI_DEFAULT_ABI, 3, &ffi_type_float, args) == FFI_OK); ffi_call(&c, FN(fh), &r, v); OK(r == fh(hv, mv, x)); (void)e6;
  /* function types nobody can call are refused, at once */
  static ffi_type deep[40]; static ffi_type *de[40][3]; clock_t t0 = clock(); deep[0] = in; for (int i = 1; i < 40; i++) { de[i][0] = de[i][1] = &deep[i - 1]; deep[i].type = FFI_TYPE_STRUCT; deep[i].elements = de[i]; }
  args[0] = &deep[39]; OK(ffi_prep_cif(&c, FFI_DEFAULT_ABI, 1, &ffi_type_void, args) == FFI_BAD_TYPEDEF);
  static ffi_type mix[34]; static ffi_type *me[34][3]; mix[0] = in; mix[0].size = 4; mix[0].alignment = 4; mix[0].elements = (ffi_type *[]){&ffi_type_float, NULL}; for (int i = 1; i < 34; i++) { me[i][0] = me[i][1] = &mix[i - 1]; mix[i] = mix[0]; mix[i].elements = me[i]; mix[i].size = 16; }
  args[0] = &mix[33]; ffi_prep_cif(&c, FFI_DEFAULT_ABI, 1, &ffi_type_void, args); OK((double)(clock() - t0) / CLOCKS_PER_SEC < 5);
  static ffi_type chain[400]; static ffi_type *ce[400][2]; for (int i = 0; i < 400; i++) { ce[i][0] = i ? &chain[i - 1] : &ffi_type_uint8; chain[i].type = FFI_TYPE_STRUCT; chain[i].elements = ce[i]; } args[0] = &chain[399]; OK(ffi_prep_cif(&c, FFI_DEFAULT_ABI, 1, &ffi_type_void, args) == FFI_BAD_TYPEDEF);
  puts(bad ? "ABI FAILED" : "abi ok"); return bad != 0;
}
