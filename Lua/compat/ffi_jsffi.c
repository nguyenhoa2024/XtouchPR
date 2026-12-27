/* ffi_jsffi.c: the native half of require('ffi') / bun_ffi in jscore contexts (jsnode/bunffi.js has the rules; docs/ORIGINAL-20261225.md, "jscore"). C calls and C callbacks go through libffi: the
   vendored one on iOS, the system's (loaded when first needed) on the PC. Addresses are numbers here; 64-bit values travel as bytes, a JavaScript number cannot hold them all.
     open(path) -> address | text of dlerror      sym(handle | -1, name) -> address | 0      shut(handle)
     prep(signature, fixed) -> signature address | 0       signature: return type then argument types, one letter each: v void, B bool, c C i8 u8, s S i16 u16, i I i32 u32, l L i64 u64, f d, p pointer;
                                                           fixed: how many arguments come before "...", -1 when the function has none
     call(sig, function, args, ret)    args: 8 bytes an argument, ret: 8 bytes       errno() -> what the last call left
     closure(sig, f) -> [closure, code address] | 0        C calls code, f gets (address of the 8-byte slots, address of the result)       drop(closure)
     peek(address, bytes, offset, n)  poke(address, bytes, offset, n)  move(to, from, n)  fill(address, byte, n)  strlen(address)  address(bytes) -> address  wrap(address, n) -> ArrayBuffer on that memory
     malloc(n) -> address  free(address)
   The memory of this process only; a wrong address crashes, as with every ffi. Addresses in the first page are refused. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif
#include "ffi_jscore.h"
#include <dlfcn.h>
#include <errno.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#if defined(__APPLE__)
#include <ffi.h>
#define HAVE_FFI 1
#elif defined(__has_include)
#if __has_include(<ffi.h>)
#include <ffi.h>
#define HAVE_FFI 1
#endif
#endif

#define NATIVE(name) static Val name(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception)
#define UNUSED (void)function; (void)self; (void)exception; (void)count; (void)args
static double num(Ctx ctx, size_t count, const Val args[], size_t i, double def) { return i < count && JSValueGetType(ctx, args[i]) == 3 ? JSValueToNumber(ctx, args[i], NULL) : def; }
static Val number(Ctx ctx, double d) { return JSValueMakeNumber(ctx, d); }
static void *memory(Ctx ctx, size_t count, const Val args[], size_t i) { double d = num(ctx, count, args, i, 0); return d >= 4096 && d < 9007199254740992.0 ? (void *)(uintptr_t)d : NULL; }
static Val address(Ctx ctx, const void *p) { return number(ctx, (double)(uintptr_t)p); }
static char *str(Ctx ctx, size_t count, const Val args[], size_t i) {
  Str s = i < count ? JSValueToStringCopy(ctx, args[i], NULL) : NULL;
  if (!s) return NULL;
  size_t n = JSStringGetMaximumUTF8CStringSize(s);
  char *p = malloc(n ? n : 1);
  if (p) { p[0] = 0; JSStringGetUTF8CString(s, p, n); }
  JSStringRelease(s);
  return p;
}
static unsigned char *bytes(Ctx ctx, size_t count, const Val args[], size_t i, size_t *size) {
  Val error = NULL;
  *size = 0;
  if (i >= count || JSValueGetType(ctx, args[i]) != 5 || !JSObjectGetTypedArrayBytesPtr || !JSObjectGetTypedArrayByteLength) return NULL;
  Obj o = (Obj)(uintptr_t)args[i];
  size_t n = JSObjectGetTypedArrayByteLength(ctx, o, &error);
  unsigned char *p = error ? NULL : JSObjectGetTypedArrayBytesPtr(ctx, o, &error);
  if (p && !error && JSObjectGetTypedArrayByteOffset) p += JSObjectGetTypedArrayByteOffset(ctx, o, &error);
  if (error) return NULL;
  *size = n;
  return p;
}
static Val string(Ctx ctx, const char *p) { Str s = JSStringCreateWithUTF8CString(p ? p : ""); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }

NATIVE(n_open) {
  UNUSED;
  char *path = str(ctx, count, args, 0);
  void *h = path ? dlopen(path, RTLD_LAZY) : NULL;
  Val v = h ? address(ctx, h) : string(ctx, dlerror());
  free(path);
  return v;
}
NATIVE(n_sym) {
  UNUSED;
  char *name = str(ctx, count, args, 1);
  double h = num(ctx, count, args, 0, 0);
  void *p = name && h ? dlsym(h < 0 ? RTLD_DEFAULT : (void *)(uintptr_t)h, name) : NULL;
  free(name);
  return address(ctx, p);
}
NATIVE(n_shut) { UNUSED; void *h = memory(ctx, count, args, 0); return number(ctx, h ? dlclose(h) : -1); }

static int last_errno;
NATIVE(n_errno) { UNUSED; return number(ctx, last_errno); }
#ifdef HAVE_FFI
#if defined(__APPLE__)
#define LIB(name) name
#define TYPE(name) &ffi_type_##name
static int ready(void) { return 1; }
#else
static struct { __typeof__(&ffi_prep_cif) ffi_prep_cif; __typeof__(&ffi_prep_cif_var) ffi_prep_cif_var; __typeof__(&ffi_call) ffi_call; __typeof__(&ffi_closure_alloc) ffi_closure_alloc;
  __typeof__(&ffi_closure_free) ffi_closure_free; __typeof__(&ffi_prep_closure_loc) ffi_prep_closure_loc; void *lib; } lib;
#define LIB(name) lib.name
#define TYPE(name) ((ffi_type *)dlsym(lib.lib, "ffi_type_" #name))
static int ready(void) {
  if (lib.lib) return 1;
  void *h = dlopen("libffi.so.8", RTLD_LAZY);
  if (!h) h = dlopen("libffi.so.7", RTLD_LAZY);
  if (!h) return 0;
#define GET(name) if (!(*(void **)&lib.name = dlsym(h, #name))) return 0;
  GET(ffi_prep_cif) GET(ffi_prep_cif_var) GET(ffi_call) GET(ffi_closure_alloc) GET(ffi_closure_free) GET(ffi_prep_closure_loc)
  lib.lib = h;
  return 1;
}
#endif
#define MAX_ARGS 32
typedef struct Sig { ffi_cif cif; ffi_type *types[MAX_ARGS]; char text[MAX_ARGS + 2]; int fixed, count; struct Sig *next; } Sig;      /* kept for good: there are few different ones */
static Sig *sigs;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static ffi_type *type_of(char c) {
  switch (c) {
    case 'v': return TYPE(void); case 'B': case 'C': return TYPE(uint8); case 'c': return TYPE(sint8); case 's': return TYPE(sint16); case 'S': return TYPE(uint16);
    case 'i': return TYPE(sint32); case 'I': return TYPE(uint32); case 'l': return TYPE(sint64); case 'L': return TYPE(uint64); case 'f': return TYPE(float); case 'd': return TYPE(double); case 'p': return TYPE(pointer);
  }
  return NULL;
}
static Sig *signature(const char *text, int fixed) {
  size_t n = strlen(text);
  if (!n || n > MAX_ARGS + 1) return NULL;
  for (Sig *s = sigs; s; s = s->next) if (s->fixed == fixed && !strcmp(s->text, text)) return s;
  Sig *s = calloc(1, sizeof *s);
  if (!s) return NULL;
  ffi_type *ret = type_of(text[0]);
  int ok = ret != NULL;
  s->fixed = fixed; s->count = (int)n - 1; memcpy(s->text, text, n);
  for (int i = 0; i < s->count; i++) if (!(s->types[i] = type_of(text[i + 1])) || text[i + 1] == 'v') ok = 0;
  if (!ok || (fixed < 0 ? LIB(ffi_prep_cif)(&s->cif, FFI_DEFAULT_ABI, (unsigned)s->count, ret, s->types) : LIB(ffi_prep_cif_var)(&s->cif, FFI_DEFAULT_ABI, (unsigned)fixed, (unsigned)s->count, ret, s->types)) != FFI_OK) { free(s); return NULL; }
  s->next = sigs; sigs = s;
  return s;
}
NATIVE(n_prep) {
  UNUSED;
  char *text = str(ctx, count, args, 0);
  pthread_mutex_lock(&lock);
  Sig *s = text && ready() ? signature(text, (int)num(ctx, count, args, 1, -1)) : NULL;
  pthread_mutex_unlock(&lock);
  free(text);
  return address(ctx, s);
}
NATIVE(n_call) {
  UNUSED;
  Sig *s = memory(ctx, count, args, 0);
  void *fn = memory(ctx, count, args, 1), *values[MAX_ARGS];
  size_t n, m;
  unsigned char *in = bytes(ctx, count, args, 2, &n), *out = bytes(ctx, count, args, 3, &m);
  if (!s || !fn || !out || m < 8 || n < (size_t)s->count * 8 || (s->count && !in)) return JSValueMakeBoolean(ctx, 0);
  uint64_t slots[MAX_ARGS], ret[2] = {0, 0};
  if (s->count) memcpy(slots, in, (size_t)s->count * 8);
  for (int i = 0; i < s->count; i++) values[i] = &slots[i];
  void (*code)(void);
  *(void **)&code = fn;
  errno = 0;
  LIB(ffi_call)(&s->cif, code, ret, values);
  last_errno = errno;
  memcpy(out, ret, 8);
  return JSValueMakeBoolean(ctx, 1);
}

/* A callback stays allocated when its context is gone: C may still hold the address. It then answers 0. */
typedef struct Closure { ffi_closure *w; void *code; Ctx ctx; Obj fn; Sig *sig; struct Closure *next; } Closure;
static Closure *closures;
static void enter(ffi_cif *cif, void *ret, void **values, void *user) {
  Closure *c = user;
  uint64_t slots[MAX_ARGS], result = 0;
  (void)cif;
  pthread_mutex_lock(&lock);
  Ctx ctx = c->ctx ? JSGlobalContextRetain(c->ctx) : NULL;
  Obj fn = c->fn;
  pthread_mutex_unlock(&lock);
  if (ctx) {
    for (int i = 0; i < c->sig->count; i++) { slots[i] = 0; memcpy(&slots[i], values[i], c->sig->types[i]->size); }
    Val a[2] = {address(ctx, slots), address(ctx, &result)}, error = NULL;
    JSObjectCallAsFunction(ctx, fn, NULL, 2, a, &error);
    JSGlobalContextRelease(ctx);
  }
  char t = c->sig->text[0];
  if (t == 'v') return;
  if (t == 'f') memcpy(ret, &result, 4); else memcpy(ret, &result, 8);      /* the JavaScript widened it: libffi wants a whole ffi_arg for small integers */
}
NATIVE(n_closure) {
  UNUSED;
  Sig *s = memory(ctx, count, args, 0);
  if (!s || count < 2 || JSValueGetType(ctx, args[1]) != 5) return number(ctx, 0);
  Closure *c = calloc(1, sizeof *c);
  if (!c) return number(ctx, 0);
  c->w = LIB(ffi_closure_alloc)(sizeof *c->w, &c->code);
  c->sig = s; c->fn = (Obj)(uintptr_t)args[1];
  if (!c->w || LIB(ffi_prep_closure_loc)(c->w, &s->cif, enter, c, c->code) != FFI_OK) { if (c->w) LIB(ffi_closure_free)(c->w); free(c); return number(ctx, 0); }
  c->ctx = JSObjectGetPrivate(function);                                 /* the global context, not the caller's frame */
  JSValueProtect(c->ctx, c->fn);
  pthread_mutex_lock(&lock); c->next = closures; closures = c; pthread_mutex_unlock(&lock);
  Val v[2] = {address(ctx, c), address(ctx, c->code)};
  return JSObjectMakeArray(ctx, 2, v, NULL);
}
NATIVE(n_drop) {
  UNUSED;
  void *p = memory(ctx, count, args, 0);
  Closure *c = NULL;
  pthread_mutex_lock(&lock);
  for (Closure **q = &closures; *q; q = &(*q)->next) if (*q == p) { c = *q; *q = c->next; break; }
  pthread_mutex_unlock(&lock);
  if (!c) return JSValueMakeUndefined(ctx);
  JSValueUnprotect(c->ctx, c->fn);
  LIB(ffi_closure_free)(c->w);
  free(c);
  return JSValueMakeUndefined(ctx);
}
void moc_jsffi_release(Ctx ctx) {
  Closure *gone = NULL;
  pthread_mutex_lock(&lock);
  for (Closure **q = &closures; *q; ) { Closure *c = *q; if (c->ctx == ctx) { *q = c->next; c->ctx = NULL; c->next = gone; gone = c; } else q = &c->next; }
  pthread_mutex_unlock(&lock);
  for (; gone; gone = gone->next) JSValueUnprotect(ctx, gone->fn);
}
#else
NATIVE(n_prep) { UNUSED; return number(ctx, 0); }
NATIVE(n_call) { UNUSED; return JSValueMakeBoolean(ctx, 0); }
NATIVE(n_closure) { UNUSED; return number(ctx, 0); }
NATIVE(n_drop) { UNUSED; return JSValueMakeUndefined(ctx); }
void moc_jsffi_release(Ctx ctx) { (void)ctx; }
#endif

static Val copy(Ctx ctx, size_t count, const Val args[], int out) {
  size_t size;
  unsigned char *p = memory(ctx, count, args, 0), *b = bytes(ctx, count, args, 1, &size);
  double at = num(ctx, count, args, 2, 0), n = num(ctx, count, args, 3, 0);
  if (n == 0) return JSValueMakeBoolean(ctx, 1);
  if (!p || !b || at < 0 || n < 0 || at + n > (double)size) return JSValueMakeBoolean(ctx, 0);
  if (out) memmove(p, b + (size_t)at, (size_t)n); else memmove(b + (size_t)at, p, (size_t)n);
  return JSValueMakeBoolean(ctx, 1);
}
NATIVE(n_peek) { UNUSED; return copy(ctx, count, args, 0); }
NATIVE(n_poke) { UNUSED; return copy(ctx, count, args, 1); }
NATIVE(n_move) { UNUSED; void *to = memory(ctx, count, args, 0), *from = memory(ctx, count, args, 1); double n = num(ctx, count, args, 2, 0); if (to && from && n > 0) memmove(to, from, (size_t)n); return JSValueMakeUndefined(ctx); }
NATIVE(n_fill) { UNUSED; void *p = memory(ctx, count, args, 0); double n = num(ctx, count, args, 2, 0); if (p && n > 0) memset(p, (int)num(ctx, count, args, 1, 0) & 255, (size_t)n); return JSValueMakeUndefined(ctx); }
NATIVE(n_strlen) { UNUSED; const char *p = memory(ctx, count, args, 0); return number(ctx, p ? (double)strlen(p) : 0); }
NATIVE(n_address) { UNUSED; size_t n; return address(ctx, bytes(ctx, count, args, 0, &n)); }
NATIVE(n_malloc) { UNUSED; double n = num(ctx, count, args, 0, 0); return address(ctx, n > 0 ? calloc(1, (size_t)n) : NULL); }
NATIVE(n_free) { UNUSED; free(memory(ctx, count, args, 0)); return JSValueMakeUndefined(ctx); }
static Obj (*array_buffer)(Ctx, void *, size_t, void (*)(void *, void *), void *, Val *);      /* JSObjectMakeArrayBufferWithBytesNoCopy, iOS 10 */
static void keep(void *p, void *arg) { (void)p; (void)arg; }
NATIVE(n_wrap) {
  UNUSED;
  void *p = memory(ctx, count, args, 0);
  double n = num(ctx, count, args, 1, 0);
  Obj o = p && n > 0 && array_buffer ? array_buffer(ctx, p, (size_t)n, keep, NULL, NULL) : NULL;
  return o ? (Val)o : JSValueMakeUndefined(ctx);
}

void moc_jsffi_host(Ctx ctx, Obj host) {
  static const struct { const char *name; CallFn fn; } fns[] = {{"open", n_open}, {"sym", n_sym}, {"shut", n_shut}, {"errno", n_errno}, {"prep", n_prep}, {"call", n_call}, {"drop", n_drop}, {"peek", n_peek}, {"poke", n_poke},
    {"move", n_move}, {"fill", n_fill}, {"strlen", n_strlen}, {"address", n_address}, {"malloc", n_malloc}, {"free", n_free}, {"wrap", n_wrap}};
  static void *closure_class;
#if defined(__APPLE__)
  void *h = dlopen("/System/Library/Frameworks/JavaScriptCore.framework/JavaScriptCore", RTLD_LAZY);
#else
  void *h = dlopen("libjavascriptcoregtk-4.0.so.18", RTLD_LAZY);
#endif
  if (h) *(void **)&array_buffer = dlsym(h, "JSObjectMakeArrayBufferWithBytesNoCopy");
  if (!closure_class) { ClassDef d = {.name = "Closure", .call = n_closure}; closure_class = JSClassCreate(&d); }
  Obj o = JSObjectMake(ctx, NULL, NULL);
  Str s = JSStringCreateWithUTF8CString("ffi");
  JSObjectSetProperty(ctx, host, s, o, 0, NULL);
  JSStringRelease(s);
  for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) { s = JSStringCreateWithUTF8CString(fns[i].name); JSObjectSetProperty(ctx, o, s, JSObjectMakeFunctionWithCallback(ctx, s, fns[i].fn), 0, NULL); JSStringRelease(s); }
  s = JSStringCreateWithUTF8CString("closure");
  JSObjectSetProperty(ctx, o, s, JSObjectMake(ctx, closure_class, (void *)ctx), 0, NULL);
  JSStringRelease(s);
}
