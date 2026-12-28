/* Property list values, blocks, Objective-C runtime helpers, IOHIDEvent*, notifications and CPDistributedMessagingCenter for scripts. See ffi_apple.h. Private functions are looked up at run time;
   a missing one gives nil and a reason. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE                                                        /* RTLD_DEFAULT on Linux */
#endif
#include "ffi_apple.h"
#ifdef MOC_HAS_DISPATCH
#include <dlfcn.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
extern void moc_lua_poll(lua_State *L);
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

typedef signed long Index;
typedef unsigned char Bool;
typedef struct { Index location, length; } Range;
extern unsigned long CFGetTypeID(Ref o), CFStringGetTypeID(void), CFNumberGetTypeID(void), CFBooleanGetTypeID(void), CFDataGetTypeID(void), CFArrayGetTypeID(void), CFDictionaryGetTypeID(void), CFDateGetTypeID(void);
extern const Ref kCFBooleanTrue, kCFBooleanFalse;
extern Ref CFStringCreateWithBytes(Ref allocator, const unsigned char *bytes, Index length, uint32_t encoding, Bool external);
extern Index CFStringGetLength(Ref s), CFStringGetBytes(Ref s, Range range, uint32_t encoding, unsigned char loss, Bool external, unsigned char *buffer, Index size, Index *used);
extern Ref CFNumberCreate(Ref allocator, Index type, const void *value), CFDataCreate(Ref allocator, const unsigned char *bytes, Index length);
extern Bool CFNumberIsFloatType(Ref n), CFNumberGetValue(Ref n, Index type, void *value), CFBooleanGetValue(Ref b);
extern const unsigned char *CFDataGetBytePtr(Ref d);
extern Index CFDataGetLength(Ref d), CFArrayGetCount(Ref a), CFDictionaryGetCount(Ref d);
extern double CFDateGetAbsoluteTime(Ref d);
extern Ref CFArrayCreateMutable(Ref allocator, Index capacity, const void *callbacks), CFDictionaryCreateMutable(Ref allocator, Index capacity, const void *keys, const void *values);
extern void CFArrayAppendValue(Ref a, Ref value), CFDictionarySetValue(Ref d, Ref key, Ref value), CFDictionaryGetKeysAndValues(Ref d, const void **keys, const void **values);
extern Ref CFArrayGetValueAtIndex(Ref a, Index i);
extern const char kCFTypeArrayCallBacks, kCFTypeDictionaryKeyCallBacks, kCFTypeDictionaryValueCallBacks;     /* structures; only their addresses are used */

/* ---------- values <-> objects ---------- */
#define UTF8 0x08000100
/* Raises what to_object would raise, before there are objects that the error would leave behind. */
static void sendable(lua_State *L, int i, int depth, unsigned *count) {
  int type = lua_type(L, i);
  if (depth > 32) luaL_error(L, "table nested too deeply");
  if (type == LUA_TFUNCTION || type == LUA_TUSERDATA || type == LUA_TTHREAD) luaL_error(L, "a %s cannot be sent", lua_typename(L, type));
  if (++*count > 2000000) luaL_error(L, "too many values");              /* a table that is in many places is copied to each */
  if (type != LUA_TTABLE) return;
  if ((*count & 255) == 0) moc_lua_poll(L);
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  lua_Unsigned n = lua_rawlen(L, i);
  for (lua_Unsigned k = 1; k <= n; k++) { lua_rawgeti(L, i, (lua_Integer)k); sendable(L, -1, depth + 1, count); lua_pop(L, 1); }
  if (!n) for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) sendable(L, -1, depth + 1, count);
}
static Ref to_object(lua_State *L, int i, int depth) {
  int type = lua_type(L, i);
  if (depth > 32) luaL_error(L, "table nested too deeply");
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  switch (type) {
    case LUA_TBOOLEAN: return CFRetain(lua_toboolean(L, i) ? kCFBooleanTrue : kCFBooleanFalse);
    case LUA_TNUMBER: {
      if (lua_isinteger(L, i)) { int64_t v = lua_tointeger(L, i); return CFNumberCreate(NULL, 4, &v); }
      double v = lua_tonumber(L, i);
      return CFNumberCreate(NULL, 6, &v);
    }
    case LUA_TSTRING: {                                                  /* bytes that are not text become data */
      size_t n;
      const unsigned char *s = (const unsigned char *)lua_tolstring(L, i, &n);
      Ref r = CFStringCreateWithBytes(NULL, s, (Index)n, UTF8, 0);
      return r ? r : CFDataCreate(NULL, s, (Index)n);
    }
    case LUA_TTABLE: {
      lua_Unsigned n = lua_rawlen(L, i);
      Ref r = n ? CFArrayCreateMutable(NULL, 0, &kCFTypeArrayCallBacks) : CFDictionaryCreateMutable(NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
      if (!r) luaL_error(L, "not enough memory");
      for (lua_Unsigned k = 1; k <= n; k++) {
        lua_rawgeti(L, i, (lua_Integer)k);
        Ref v = to_object(L, -1, depth + 1);
        if (v) { CFArrayAppendValue(r, v); CFRelease(v); }
        lua_pop(L, 1);
      }
      if (!n) for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) {
        lua_pushvalue(L, -2);                                            /* lua_next needs the key unchanged */
        size_t kn;
        const char *ks = luaL_tolstring(L, -1, &kn);
        Ref k = CFStringCreateWithBytes(NULL, (const unsigned char *)ks, (Index)kn, UTF8, 0), v = to_object(L, -3, depth + 1);
        if (k && v) CFDictionarySetValue(r, k, v);
        if (k) CFRelease(k);
        if (v) CFRelease(v);
        lua_pop(L, 2);
      }
      return r;
    }
    case LUA_TLIGHTUSERDATA: { Ref r = lua_touserdata(L, i); return r ? CFRetain(r) : NULL; }      /* an object the script holds */
    case LUA_TNIL: case LUA_TNONE: return NULL;
    default: luaL_error(L, "a %s cannot be sent", lua_typename(L, type)); return NULL;
  }
}
Ref moc_to_object(lua_State *L, int i) { unsigned count = 0; sendable(L, i, 0, &count); return to_object(L, i, 0); }
static void push_text(lua_State *L, Ref s) {
  Index length = CFStringGetLength(s), used = 0, done = 0;
  luaL_Buffer b;
  char *p = luaL_buffinitsize(L, &b, (size_t)length * 3 + 1);
  done = CFStringGetBytes(s, (Range){0, length}, UTF8, '?', 0, (unsigned char *)p, length * 3, &used);
  luaL_pushresultsize(&b, done > 0 ? (size_t)used : 0);
}
static void push_object(lua_State *L, Ref o, int depth) {
  if (!o) { lua_pushnil(L); return; }
  luaL_checkstack(L, 8, NULL);
  unsigned long t = CFGetTypeID(o);
  if (t == CFStringGetTypeID()) push_text(L, o);
  else if (t == CFBooleanGetTypeID()) lua_pushboolean(L, CFBooleanGetValue(o));
  else if (t == CFNumberGetTypeID()) {
    int64_t v = 0;
    double d = 0;
    if (CFNumberIsFloatType(o)) { CFNumberGetValue(o, 6, &d); lua_pushnumber(L, d); } else { CFNumberGetValue(o, 4, &v); lua_pushinteger(L, v); }
  } else if (t == CFDataGetTypeID()) lua_pushlstring(L, (const char *)CFDataGetBytePtr(o), (size_t)CFDataGetLength(o));
  else if (t == CFDateGetTypeID()) lua_pushnumber(L, CFDateGetAbsoluteTime(o) + 978307200.0);
  else if (t == CFArrayGetTypeID() && depth < 32) {
    Index n = CFArrayGetCount(o);
    lua_createtable(L, (int)n, 0);
    for (Index i = 0; i < n; i++) { push_object(L, CFArrayGetValueAtIndex(o, i), depth + 1); lua_rawseti(L, -2, i + 1); }
  } else if (t == CFDictionaryGetTypeID() && depth < 32) {
    Index n = CFDictionaryGetCount(o);
    const void **kv = lua_newuserdatauv(L, (size_t)(n > 0 ? n : 1) * 2 * sizeof *kv, 0);
    CFDictionaryGetKeysAndValues(o, kv, kv + n);
    lua_createtable(L, 0, (int)n);
    for (Index i = 0; i < n; i++) { push_object(L, kv[i], depth + 1); if (lua_isnil(L, -1)) { lua_pop(L, 1); continue; } push_object(L, kv[n + i], depth + 1); lua_rawset(L, -3); }
    lua_remove(L, -2);
  } else lua_pushlightuserdata(L, (void *)(uintptr_t)o);
}
void moc_push_object(lua_State *L, Ref o) { push_object(L, o, 0); }

/* ---------- blocks that call Lua ---------- */
typedef struct { int count; void **args; void *value; size_t size; void *out; MocKept *kept; } BlockCall;
static int block_push(lua_State *L, void *arg) { BlockCall *c = arg; for (int i = 0; i < c->count; i++) lua_pushlightuserdata(L, c->args[i]); return c->count; }
static void block_result(lua_State *L, void *arg) {
  BlockCall *c = arg;
  if (c->out) {                                                          /* a structure: its bytes, as a string or behind a pointer */
    size_t n = c->size;
    const void *p = lua_type(L, -1) == LUA_TSTRING ? lua_tolstring(L, -1, &n) : lua_touserdata(L, -1);
    if (p) memcpy(c->out, p, n < c->size ? n : c->size);
    return;
  }
  switch (lua_type(L, -1)) {
    case LUA_TBOOLEAN: c->value = (void *)(intptr_t)lua_toboolean(L, -1); break;
    case LUA_TNUMBER: { lua_Integer v = 0; if (lua_isinteger(L, -1)) v = lua_tointeger(L, -1); else if (!lua_numbertointeger(lua_tonumber(L, -1), &v)) v = 0; c->value = (void *)(intptr_t)v; break; }
    case LUA_TSTRING: c->value = (void *)(uintptr_t)lua_tostring(L, -1); lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, c->kept); break;      /* kept until the next call returns text */
    default: c->value = lua_touserdata(L, -1);
  }
}
static void block_call(MocKept *k, BlockCall *c) {
  MocKeptCall call = {k, block_push, block_result, 1, c};
  c->kept = k;
  moc_kept_run(&call, moc_lock_on_main() ? 2000 : -1);
}
typedef void *P;
typedef P (^Block8)(P, P, P, P, P, P, P, P);
static void *block_new(MocKept *k, int count) {
  Block8 b = ^P(P a, P b_, P c, P d, P e, P f, P g, P h) { P args[8] = {a, b_, c, d, e, f, g, h}; BlockCall call = {count, args, NULL, 0, NULL, NULL}; block_call(k, &call); return call.value; };
  return (void *)Block_copy(b);
}
/* Pointers and counts are taken as they come here, as in the original (asked 28 Dec 2026): what is no pointer is NULL, what is no number is the default. Another kind of userdata stays an error. */
static void *loose_ptr(lua_State *L, int i) { return lua_type(L, i) == LUA_TUSERDATA ? moc_ptr_arg(L, i) : lua_touserdata(L, i); }
static lua_Integer loose_int(lua_State *L, int i, lua_Integer otherwise) { int ok; lua_Integer n = lua_tointegerx(L, i, &ok); return ok ? n : otherwise; }
static int count_arg(lua_State *L, int i) { lua_Integer n = loose_int(L, i, 8); luaL_argcheck(L, n >= 0 && n <= 8, i, "0 to 8 arguments"); return (int)n; }
static int l_block_8(lua_State *L) { luaL_checktype(L, 1, LUA_TFUNCTION); lua_pushlightuserdata(L, block_new(moc_keep(L, 1), 8)); return 1; }
static int l_block_x(lua_State *L) { luaL_checktype(L, 1, LUA_TFUNCTION); int n = count_arg(L, 2); lua_pushlightuserdata(L, block_new(moc_keep(L, 1), n)); return 1; }
/* A block that returns a structure through memory: one type per size, because the callee writes the whole structure. */
#define SIZES(X) X(1) X(2) X(3) X(4) X(5) X(6) X(7) X(8) X(9) X(10) X(11) X(12) X(13) X(14) X(15) X(16)
#define STRET_TYPE(n) typedef struct { uint64_t v[n]; } S##n;
SIZES(STRET_TYPE)
#define STRET_NEW(n) case n: { S##n (^b)(P, P, P, P, P, P, P, P) = ^S##n(P a, P b_, P c, P d, P e, P f, P g, P h) { \
    S##n out; memset(&out, 0, sizeof out); P args[8] = {a, b_, c, d, e, f, g, h}; BlockCall call = {count, args, NULL, sizeof out, &out, NULL}; block_call(k, &call); return out; }; return (void *)Block_copy(b); }
static void *stret_new(MocKept *k, int words, int count) { switch (words) { SIZES(STRET_NEW) default: return NULL; } }
static int l_block_x_stret(lua_State *L) {                               /* (function, bytes [, arguments]) */
  luaL_checktype(L, 1, LUA_TFUNCTION);
  lua_Integer size = loose_int(L, 2, 32);
  luaL_argcheck(L, size > 0 && size <= 128 && size % 8 == 0, 2, "8 to 128 bytes, a multiple of 8");
  int n = count_arg(L, 3);
  lua_pushlightuserdata(L, stret_new(moc_keep(L, 1), (int)(size / 8), n));
  return 1;
}
static int l_block_wrap(lua_State *L) {                                  /* block around a C function with up to 7 pointer or integer arguments */
  P (*fn)(P, P, P, P, P, P, P) = (P(*)(P, P, P, P, P, P, P))loose_ptr(L, 1);
  P (^b)(P, P, P, P, P, P, P) = ^P(P a, P b_, P c, P d, P e, P f, P g) { return fn ? fn(a, b_, c, d, e, f, g) : NULL; };
  lua_pushlightuserdata(L, (void *)Block_copy(b));
  return 1;
}
static int l_block_release(lua_State *L) { void *b = loose_ptr(L, 1); if (b) Block_release(b); return 0; }
/* Pointer signing exists on arm64e only; this app is arm64, where a plain address is callable. */
static int l_block_sign(lua_State *L) { if (!moc_ptr_arg(L, 1)) return luaL_argerror(L, 1, "block expected"); lua_settop(L, 1); return 1; }
static int l_ptr_same(lua_State *L) { lua_pushlightuserdata(L, lua_isinteger(L, 1) ? moc_ptr_any(L, 1) : loose_ptr(L, 1)); return 1; }

/* MOC_DISPATCH_TEST: tests/ffi.sh on Linux, where tests/ffi/mockhid.c has the functions of IOKit */
#if defined(__APPLE__) || defined(MOC_DISPATCH_TEST)
#define MOC_HID_EVENTS
static void *symbol(const char *library, const char *name) { void *h = library ? dlopen(library, RTLD_LAZY) : RTLD_DEFAULT; return h || !library ? dlsym(h, name) : NULL; }
static int missing(lua_State *L, const char *name) { lua_pushnil(L); lua_pushfstring(L, "%s: not available on this iOS version", name); return 2; }
#endif

#if defined(__APPLE__)
#include <dispatch/dispatch.h>
#include <mach/mach.h>
#include <malloc/malloc.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <sys/mman.h>
extern id objc_retain(id o), objc_autorelease(id o);
extern void objc_release(id o);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);
#define SEND(type, ...) ((type(*)(id, SEL, ##__VA_ARGS__))objc_msgSend)
static id object_arg(lua_State *L, int i) { return (id)moc_ptr_any(L, i); }
static id text(const char *s) { return SEND(id, const char *)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), s); }

/* ---------- Objective-C ---------- */
static const char k_exception = 0;                                       /* registry: message of the last exception; its object is `last` */
static id last;
int moc_objc_raise(lua_State *L, void *exception);
int moc_objc_raise(lua_State *L, void *exception) {                      /* takes the reference */
  id e = (id)exception, name = NULL, reason = NULL;
  if (last) objc_release(last);
  last = e;
  if (e && class_respondsToSelector(object_getClass(e), sel_registerName("reason"))) { name = SEND(id)(e, sel_registerName("name")); reason = SEND(id)(e, sel_registerName("reason")); }
  if (name) moc_push_object(L, (Ref)name); else lua_pushstring(L, e ? object_getClassName(e) : "C++ exception");
  if (reason) { lua_pushliteral(L, ": "); moc_push_object(L, (Ref)reason); lua_concat(L, 3); }
  lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_exception);
  return lua_error(L);
}
typedef struct { id object, result; const char *text; } Describe;
static void do_describe(void *p) { Describe *d = p; d->result = SEND(id)(d->object, sel_registerName("description")); if (d->result) objc_retain(d->result); }
static int l_description(lua_State *L) {
  Describe d = {object_arg(L, 1), NULL, NULL};
  if (!d.object) { lua_pushnil(L); return 1; }
  moc_unlocked(L, do_describe, &d);
  if (!d.result) { lua_pushnil(L); return 1; }
  moc_push_object(L, (Ref)d.result);
  objc_release(d.result);
  return 1;
}
static void do_release(void *p) { objc_release((id)p); }
static int l_retain(lua_State *L) { id o = object_arg(L, 1); if (o) objc_retain(o); return 0; }                /* no result, as in the original (28 Dec 2026) */
static int l_autorelease(lua_State *L) { id o = object_arg(L, 1); if (o) objc_autorelease(o); return 0; }
static int l_release(lua_State *L) { id o = object_arg(L, 1); if (o) moc_unlocked(L, do_release, (void *)o); return 0; }
static int l_pool_push(lua_State *L) { lua_pushlightuserdata(L, objc_autoreleasePoolPush()); return 1; }
static int l_pool_pop(lua_State *L) { void *pool = moc_ptr_arg(L, 1); luaL_argcheck(L, pool, 1, "pool expected"); moc_unlocked(L, objc_autoreleasePoolPop, pool); return 0; }
static const void *key_arg(lua_State *L, int i) { return lua_type(L, i) == LUA_TSTRING ? (const void *)sel_registerName(lua_tostring(L, i)) : moc_ptr_any(L, i); }      /* equal texts: the same key */
static int l_assoc_set(lua_State *L) {
  id o = object_arg(L, 1);
  const void *key = key_arg(L, 2);
  id value = object_arg(L, 3);
  if (lua_type(L, 4) == LUA_TSTRING) return luaL_argerror(L, 4, lua_pushfstring(L, "invalid option '%s'", lua_tostring(L, 4)));      /* the words the original takes are not known; a number is taken only here */
  lua_Integer policy = luaL_optinteger(L, 4, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  luaL_argcheck(L, o, 1, "object expected");
  objc_setAssociatedObject(o, key, value, (objc_AssociationPolicy)policy);
  return 0;
}
static int l_assoc_get(lua_State *L) { id o = object_arg(L, 1); const void *key = key_arg(L, 2); lua_pushlightuserdata(L, o ? (void *)objc_getAssociatedObject(o, key) : NULL); return 1; }      /* none: NULL, not nil */
static int l_assoc_remove(lua_State *L) { id o = object_arg(L, 1); if (o) objc_removeAssociatedObjects(o); return 0; }

/* objc_throw(exception object) or objc_throw(text [, name]). The exception travels as a Lua error, so it never crosses Lua's own C frames; objc_try_catch gives the object back. */
static int l_throw(lua_State *L) {
  if (lua_type(L, 1) == LUA_TSTRING) {
    const char *reason = lua_tostring(L, 1), *name = luaL_optstring(L, 2, "NSGenericException");
    id e = SEND(id, id, id, id)((id)objc_getClass("NSException"), sel_registerName("exceptionWithName:reason:userInfo:"), text(name), text(reason), NULL);
    return moc_objc_raise(L, (void *)objc_retain(e));
  }
  if (!lua_isuserdata(L, 1)) luaL_checkinteger(L, 1);
  id e = (id)(lua_isinteger(L, 1) ? (void *)(intptr_t)lua_tointeger(L, 1) : moc_ptr_arg(L, 1));      /* the original takes the address as a number */
  luaL_argcheck(L, e, 1, "exception expected");
  return moc_objc_raise(L, (void *)objc_retain(e));
}
/* Error value on top -> what a catch function gets: the exception object, or the Lua error itself. */
static void push_caught(lua_State *L) {
  int same = lua_rawgetp(L, LUA_REGISTRYINDEX, &k_exception) == LUA_TSTRING && lua_rawequal(L, -1, -2) && last;
  lua_pop(L, 1);
  if (same) { lua_pop(L, 1); lua_pushlightuserdata(L, (void *)last); }
}
static int caught_object(lua_State *L) { int same = lua_rawgetp(L, LUA_REGISTRYINDEX, &k_exception) == LUA_TSTRING && lua_rawequal(L, -1, -2) && last; lua_pop(L, 1); return same; }
static int l_try_catch(lua_State *L) {                                   /* (function, catch [, finally]): an exception goes to catch, an error of Lua goes on to the caller */
  luaL_checktype(L, 1, LUA_TFUNCTION);
  luaL_checktype(L, 2, LUA_TFUNCTION);
  if (!lua_isfunction(L, 3)) { lua_settop(L, 2); lua_pushnil(L); }
  lua_settop(L, 3);
  lua_pushvalue(L, 1);
  int rc = lua_pcall(L, 0, 0, 0);
  if (rc && caught_object(L)) {
    push_caught(L);
    lua_pushvalue(L, 2); lua_insert(L, -2);
    rc = lua_pcall(L, 1, 0, 0);
  }
  if (!lua_isnil(L, 3)) { lua_pushvalue(L, 3); lua_call(L, 0, 0); }
  return rc ? lua_error(L) : 0;                                          /* results are not passed on, as in the original */
}
static int l_try_only(lua_State *L) {                                    /* (function) -> true or false, exception; the function gets no arguments */
  luaL_checktype(L, 1, LUA_TFUNCTION);
  lua_settop(L, 1);
  int rc = lua_pcall(L, 0, 0, 0);
  if (rc) push_caught(L);
  lua_pushboolean(L, !rc); lua_insert(L, 1);
  return rc ? 2 : 1;
}

/* objc_choose(class name) -> objects of the class and its subclasses in this process. Looks through the app's own heap with malloc's enumerators. */
typedef struct { Class *want; unsigned n; uintptr_t mask; size_t least; void **found; size_t count, room; } Scan;
static kern_return_t scan_read(task_t task, vm_address_t address, vm_size_t size, void **out) { (void)task; (void)size; *out = (void *)address; return KERN_SUCCESS; }
static void scan_range(task_t task, void *context, unsigned type, vm_range_t *ranges, unsigned count) {      /* the zone is locked: no allocation here */
  Scan *s = context;
  (void)task; (void)type;
  for (unsigned i = 0; i < count; i++) {
    if (ranges[i].size < s->least || (void *)ranges[i].address == (void *)s->want) continue;               /* the list of wanted classes starts with a class, as an object does */
    Class c = (Class)(*(uintptr_t *)ranges[i].address & s->mask);
    for (unsigned k = 0; k < s->n; k++) if (c == s->want[k]) { if (s->count < s->room) s->found[s->count++] = (void *)ranges[i].address; break; }
  }
}
static void do_choose(void *p) {
  Scan *s = p;
  vm_address_t *zones = NULL;
  unsigned n = 0;
  if (malloc_get_all_zones(mach_task_self(), scan_read, &zones, &n) != KERN_SUCCESS) return;
  for (unsigned i = 0; i < n; i++) {
    malloc_zone_t *z = (malloc_zone_t *)zones[i];
    if (!z || !z->introspect || !z->introspect->enumerator || !z->introspect->force_lock || !z->introspect->force_unlock) continue;
    z->introspect->force_lock(z);
    z->introspect->enumerator(mach_task_self(), s, MALLOC_PTR_IN_USE_RANGE_TYPE, (vm_address_t)z, scan_read, scan_range);
    z->introspect->force_unlock(z);
  }
}
static int l_choose(lua_State *L) {
  Class wanted = (Class)objc_getClass(luaL_checkstring(L, 1));
  if (!wanted) { lua_pushnil(L); return 1; }
  unsigned total = 0;
  Class *all = objc_copyClassList(&total);
  size_t least = class_getInstanceSize(wanted);
  Scan s = {all, 0, 0, least < 16 ? 16 : least, NULL, 0, 1 << 16};
  for (unsigned i = 0; i < total; i++) for (Class c = all[i]; c; c = class_getSuperclass(c)) if (c == wanted) { all[s.n++] = all[i]; break; }
  const uintptr_t *mask = symbol(NULL, "objc_debug_isa_class_mask");
  s.mask = mask && *mask ? *mask : 0x0000000ffffffff8ULL;
  s.found = mmap(NULL, s.room * sizeof(void *), PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0);
  if (s.found == MAP_FAILED) { free(all); return luaL_error(L, "not enough memory"); }
  do_choose(&s);
  free(all);
  lua_createtable(L, (int)s.count, 0);
  for (size_t i = 0; i < s.count; i++) { lua_pushlightuserdata(L, s.found[i]); lua_rawseti(L, -2, (lua_Integer)i + 1); }
  munmap(s.found, s.room * sizeof(void *));
  return 1;
}

#endif

#ifdef MOC_HID_EVENTS
/* ---------- IOHIDEvent ---------- */
#ifdef __APPLE__
#define IOKIT "/System/Library/Frameworks/IOKit.framework/IOKit"
#else
#define IOKIT NULL
#endif
#define HID(ret, name, ...) static ret (*name)(__VA_ARGS__); if (!name) name = (ret(*)(__VA_ARGS__))symbol(IOKIT, "IOHID" #name); if (!name) return missing(L, "IOHID" #name)
static void *event_arg(lua_State *L, int i) { void *e = moc_ptr_arg(L, i); if (!e) luaL_argerror(L, i, "event expected"); return e; }
static uint32_t u32(lua_State *L, int i) { return (uint32_t)luaL_checkinteger(L, i); }
static uint32_t loose32(lua_State *L, int i) { return (uint32_t)lua_tointeger(L, i); }                                                  /* the original does not look at the options of append and remove */
static int flag(lua_State *L, int i) { luaL_checktype(L, i, LUA_TBOOLEAN); return lua_toboolean(L, i); }
static int push_event(lua_State *L, void *e) { if (!e) { lua_pushnil(L); lua_pushliteral(L, "cannot create the event"); return 2; } lua_pushlightuserdata(L, e); return 1; }
/* (allocator, time, transducer, mask, buttons, index, identity, x, y, z, pressure, barrel pressure, range, touch, options): the order of the newest original, asked 28 Dec 2026, not that of the C function.
   The flags are int for the C function (boolean_t): `touch` is passed on the stack, where a one byte value leaves the other three undefined, and iOS then saw a finger that is not there. */
static int l_hid_digitizer(lua_State *L) {
  HID(void *, EventCreateDigitizerEvent, void *, uint64_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, double, double, double, double, double, int, int, uint32_t);
  void *allocator = moc_ptr_opt(L, 1);
  uint64_t time = (uint64_t)luaL_checkinteger(L, 2);
  uint32_t kind = u32(L, 3), mask = u32(L, 4), buttons = u32(L, 5), index = u32(L, 6), identity = u32(L, 7);
  double v[5];
  for (int i = 0; i < 5; i++) v[i] = luaL_checknumber(L, 8 + i);
  int range = flag(L, 13), touch = flag(L, 14);
  return push_event(L, EventCreateDigitizerEvent(allocator, time, kind, index, identity, mask, buttons, v[0], v[1], v[2], v[3], v[4], range, touch, u32(L, 15)));
}
static int l_hid_finger(lua_State *L) {                                  /* (allocator, time, index, identity, mask, x, y, z, pressure, twist, minor, major, quality, density, irregularity, range, touch, options) */
  HID(void *, EventCreateDigitizerFingerEventWithQuality, void *, uint64_t, uint32_t, uint32_t, uint32_t, double, double, double, double, double, double, double, double, double, double, int, int, uint32_t);
  void *allocator = moc_ptr_opt(L, 1);
  uint64_t time = (uint64_t)luaL_checkinteger(L, 2);
  uint32_t index = u32(L, 3), identity = u32(L, 4), mask = u32(L, 5);
  double v[10];
  for (int i = 0; i < 10; i++) v[i] = luaL_checknumber(L, 6 + i);
  int range = flag(L, 16), touch = flag(L, 17);
  return push_event(L, EventCreateDigitizerFingerEventWithQuality(allocator, time, index, identity, mask, v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], range, touch, u32(L, 18)));
}
static int l_hid_keyboard(lua_State *L) {                                /* (allocator, time, usage page, usage, down, options) */
  HID(void *, EventCreateKeyboardEvent, void *, uint64_t, uint32_t, uint32_t, int, uint32_t);
  void *allocator = moc_ptr_opt(L, 1);
  uint64_t time = (uint64_t)luaL_checkinteger(L, 2);
  uint32_t page = u32(L, 3), usage = u32(L, 4);
  int down = lua_isnumber(L, 5) ? lua_tonumber(L, 5) != 0 : flag(L, 5);      /* here, and not for a finger, a number will do too */
  return push_event(L, EventCreateKeyboardEvent(allocator, time, page, usage, down, lua_isnone(L, 6) ? 0 : u32(L, 6)));
}
static int l_hid_append(lua_State *L) { HID(void, EventAppendEvent, void *, void *, uint32_t); void *e = event_arg(L, 1); EventAppendEvent(e, event_arg(L, 2), loose32(L, 3)); return 0; }
static int l_hid_remove(lua_State *L) { HID(void, EventRemoveEvent, void *, void *, uint32_t); void *e = event_arg(L, 1); EventRemoveEvent(e, event_arg(L, 2), loose32(L, 3)); return 0; }
static int l_hid_type(lua_State *L) { HID(uint32_t, EventGetType, void *); lua_pushinteger(L, EventGetType(event_arg(L, 1))); return 1; }
static int l_hid_parent(lua_State *L) { HID(void *, EventGetParent, void *); lua_pushlightuserdata(L, EventGetParent(event_arg(L, 1))); return 1; }
static int l_hid_flags(lua_State *L) { HID(uint32_t, EventGetEventFlags, void *); lua_pushinteger(L, EventGetEventFlags(event_arg(L, 1))); return 1; }
static int l_hid_set_flags(lua_State *L) { HID(void, EventSetEventFlags, void *, uint32_t); void *e = event_arg(L, 1); EventSetEventFlags(e, u32(L, 2)); return 0; }
static int l_hid_sender(lua_State *L) { HID(uint64_t, EventGetSenderID, void *); lua_pushinteger(L, (lua_Integer)EventGetSenderID(event_arg(L, 1))); return 1; }
static int l_hid_set_sender(lua_State *L) { HID(void, EventSetSenderID, void *, uint64_t); void *e = event_arg(L, 1); EventSetSenderID(e, (uint64_t)luaL_checkinteger(L, 2)); return 0; }
static int l_hid_time(lua_State *L) { HID(uint64_t, EventGetTimeStamp, void *); lua_pushinteger(L, (lua_Integer)EventGetTimeStamp(event_arg(L, 1))); return 1; }
static int l_hid_set_time(lua_State *L) { HID(void, EventSetTimeStamp, void *, uint64_t); void *e = event_arg(L, 1); EventSetTimeStamp(e, (uint64_t)luaL_checkinteger(L, 2)); return 0; }
static int l_hid_int(lua_State *L) { HID(Index, EventGetIntegerValue, void *, uint32_t); void *e = event_arg(L, 1); lua_pushinteger(L, EventGetIntegerValue(e, u32(L, 2))); return 1; }
static int l_hid_int_opt(lua_State *L) { HID(Index, EventGetIntegerValueWithOptions, void *, uint32_t, uint32_t); void *e = event_arg(L, 1); lua_pushinteger(L, EventGetIntegerValueWithOptions(e, u32(L, 2), u32(L, 3))); return 1; }
static int l_hid_float(lua_State *L) { HID(double, EventGetFloatValue, void *, uint32_t); void *e = event_arg(L, 1); lua_pushnumber(L, EventGetFloatValue(e, u32(L, 2))); return 1; }
static int l_hid_float_opt(lua_State *L) { HID(double, EventGetFloatValueWithOptions, void *, uint32_t, uint32_t); void *e = event_arg(L, 1); lua_pushnumber(L, EventGetFloatValueWithOptions(e, u32(L, 2), u32(L, 3))); return 1; }
static int l_hid_set_int(lua_State *L) { HID(void, EventSetIntegerValue, void *, uint32_t, Index); void *e = event_arg(L, 1); uint32_t f = u32(L, 2); EventSetIntegerValue(e, f, (Index)luaL_checkinteger(L, 3)); return 0; }
static int l_hid_set_int_opt(lua_State *L) { HID(void, EventSetIntegerValueWithOptions, void *, uint32_t, Index, uint32_t); void *e = event_arg(L, 1); uint32_t f = u32(L, 2); Index v = (Index)luaL_checkinteger(L, 3); EventSetIntegerValueWithOptions(e, f, v, u32(L, 4)); return 0; }
static int l_hid_set_float(lua_State *L) { HID(void, EventSetFloatValue, void *, uint32_t, double); void *e = event_arg(L, 1); uint32_t f = u32(L, 2); EventSetFloatValue(e, f, luaL_checknumber(L, 3)); return 0; }
static int l_hid_set_float_opt(lua_State *L) { HID(void, EventSetFloatValueWithOptions, void *, uint32_t, double, uint32_t); void *e = event_arg(L, 1); uint32_t f = u32(L, 2); double v = luaL_checknumber(L, 3); EventSetFloatValueWithOptions(e, f, v, u32(L, 4)); return 0; }
static int l_hid_children(lua_State *L) {                                /* -> list of events */
  HID(Ref, EventGetChildren, void *);
  Ref list = EventGetChildren(event_arg(L, 1));
  Index n = list ? CFArrayGetCount(list) : 0;
  lua_createtable(L, (int)n, 0);
  for (Index i = 0; i < n; i++) { lua_pushlightuserdata(L, (void *)(uintptr_t)CFArrayGetValueAtIndex(list, i)); lua_rawseti(L, -2, i + 1); }
  return 1;
}
static int l_hid_data_length(lua_State *L) { HID(Index, EventGetAttributeDataLength, void *); lua_pushinteger(L, EventGetAttributeDataLength(event_arg(L, 1))); return 1; }
static int l_hid_data_ptr(lua_State *L) { HID(const void *, EventGetAttributeDataPtr, void *); lua_pushlightuserdata(L, (void *)(uintptr_t)EventGetAttributeDataPtr(event_arg(L, 1))); return 1; }
static int l_hid_data(lua_State *L) {
  HID(const void *, EventGetAttributeDataPtr, void *); HID(Index, EventGetAttributeDataLength, void *);
  void *e = event_arg(L, 1);
  Index n = EventGetAttributeDataLength(e);
  const void *p = EventGetAttributeDataPtr(e);
  lua_pushlstring(L, p ? p : "", p && n > 0 ? (size_t)n : 0);
  return 1;
}
static int l_hid_set_data(lua_State *L) {
  HID(void, EventSetAttributeData, void *, const void *, Index);
  void *e = event_arg(L, 1);
  size_t n;
  const char *s = luaL_checklstring(L, 2, &n);
  EventSetAttributeData(e, s, (Index)n);
  return 0;
}
static int l_hid_client(lua_State *L) { HID(void *, EventSystemClientCreate, void *); moc_ptr_push(L, EventSystemClientCreate(moc_ptr_opt(L, 1))); return 1; }
static int l_hid_dispatch(lua_State *L) { HID(void, EventSystemClientDispatchEvent, void *, void *); void *c = event_arg(L, 1); EventSystemClientDispatchEvent(c, event_arg(L, 2)); return 0; }

/* What a registration gives (observed 2026-12-28 on 1.3.8-20261225): a userdata with one method, release(), which gives nothing and can be called again. It must be kept: the original
   lets the function go once the handle is collected or released (asked for all three kinds with a weak table), so nothing arrives any more. The registration is NULL when there is none (any more). */
typedef struct { void *registration; int ref; } Handle;                  /* ref: the function */
static int handle_release(lua_State *L, const char *kind) {
  Handle *h = luaL_checkudata(L, 1, kind), was = *h;
  *h = (Handle){NULL, LUA_NOREF};
  if (was.registration && moc_cancel_registration(was.registration)) luaL_unref(L, LUA_REGISTRYINDEX, was.ref);      /* unknown when the script ended already: it was cancelled then */
  return 0;
}
static Handle *handle_new(lua_State *L, const char *kind, lua_CFunction release) {
  Handle *h = lua_newuserdata(L, sizeof *h);
  *h = (Handle){NULL, LUA_NOREF};
  if (luaL_newmetatable(L, kind)) {
    lua_newtable(L); lua_pushcfunction(L, release); lua_setfield(L, -2, "release"); lua_setfield(L, -2, "__index");
    lua_pushcfunction(L, release); lua_setfield(L, -2, "__gc");
  }
  lua_setmetatable(L, -2);
  return h;
}

/* hid_event_register_callback([run loop,] function) -> handle. The function gets (event, service) while that run loop runs; needs the entitlement for watching HID events. */
#define HID_HANDLE "_LuaHIDEventCallbackHandle"
static int l_hid_release(lua_State *L) { return handle_release(L, HID_HANDLE); }
typedef void (*EventCallback)(void *target, void *refcon, void *service, void *event);
extern Ref CFRunLoopGetCurrent(void);
extern const Ref kCFRunLoopDefaultMode;
typedef struct { void *client; Ref loop; MocKept *kept; } HidWatch;
static void hid_event(void *target, void *refcon, void *service, void *event) { (void)target; HidWatch *w = refcon; void *a[2] = {event, service}; moc_kept_call(w->kept, 0, 2, a); }
static void hid_cancel(void *p) {
  HidWatch *w = p;
  void (*unregister)(void *, EventCallback, void *, void *) = (void(*)(void *, EventCallback, void *, void *))symbol(IOKIT, "IOHIDEventSystemClientUnregisterEventCallback");
  void (*unschedule)(void *, Ref, Ref) = (void(*)(void *, Ref, Ref))symbol(IOKIT, "IOHIDEventSystemClientUnscheduleWithRunLoop");
  if (unregister) unregister(w->client, hid_event, NULL, w);
  if (unschedule) unschedule(w->client, w->loop, kCFRunLoopDefaultMode);
  w->kept->ref = LUA_NOREF;
  CFRelease(w->client); CFRelease(w->loop);                              /* w stays: an event may be on its way */
}
static int l_hid_register(lua_State *L) {
  luaL_checktype(L, 2, LUA_TFUNCTION);
  HID(void *, EventSystemClientCreate, void *); HID(void, EventSystemClientScheduleWithRunLoop, void *, Ref, Ref); HID(void, EventSystemClientRegisterEventCallback, void *, EventCallback, void *, void *);
  Ref loop = lua_isuserdata(L, 1) ? moc_ptr_opt(L, 1) : NULL;               /* anything else is ignored, as in the original */
  Handle *handle = handle_new(L, HID_HANDLE, l_hid_release); void *client = EventSystemClientCreate(NULL);
  if (!client) { lua_pushnil(L); lua_pushliteral(L, "no HID event client"); return 2; }
  HidWatch *w = malloc(sizeof *w);
  if (!w) return luaL_error(L, "not enough memory");
  *w = (HidWatch){client, CFRetain(loop ? loop : CFRunLoopGetCurrent()), moc_keep(L, 2)};
  EventSystemClientScheduleWithRunLoop(client, w->loop, kCFRunLoopDefaultMode);
  EventSystemClientRegisterEventCallback(client, hid_event, NULL, w);
  moc_push_registration(L, hid_cancel, w);
  *handle = (Handle){w, w->kept->ref};
  return 1;
}

#endif

#if defined(__APPLE__)
/* ---------- notifications ---------- */
extern Ref CFNotificationCenterGetLocalCenter(void), CFNotificationCenterGetDarwinNotifyCenter(void);
typedef void (*NoteCallback)(Ref center, void *observer, Ref name, const void *object, Ref info);
extern void CFNotificationCenterAddObserver(Ref center, const void *observer, NoteCallback callback, Ref name, const void *object, Index behavior), CFNotificationCenterRemoveEveryObserver(Ref center, const void *observer);
extern void CFNotificationCenterPostNotification(Ref center, Ref name, const void *object, Ref info, Bool now);
extern uint32_t notify_post(const char *name);
static Ref distributed(void) { Ref (*get)(void) = (Ref(*)(void))symbol(NULL, "CFNotificationCenterGetDistributedCenter"); return get ? get() : NULL; }
/* The functions take and give what the original does (observed 2026-12-24 with every centre, with and without a table). */
static Ref center_named(const char *name) {
  return !strcmp(name, "local") ? CFNotificationCenterGetLocalCenter() : !strcmp(name, "darwin") ? CFNotificationCenterGetDarwinNotifyCenter() : distributed();
}
static int center_known(const char *name) { return !strcmp(name, "local") || !strcmp(name, "darwin") || !strcmp(name, "distributed"); }
typedef struct { Ref center, name, info; } Post;
static void do_post(void *p) { Post *n = p; CFNotificationCenterPostNotification(n->center, n->name, NULL, n->info, 1); }
static Ref dictionary(lua_State *L, int i) {                             /* a list has no names to give its values: they become "1", "2", ... */
  lua_newtable(L);
  for (lua_pushnil(L); lua_next(L, i);) {
    if (lua_isfunction(L, -1) || lua_isthread(L, -1)) { lua_pop(L, 1); continue; }      /* cannot be sent */
    lua_pushvalue(L, -2);
    if (lua_type(L, -1) != LUA_TSTRING) luaL_tolstring(L, -1, NULL), lua_remove(L, -2);
    lua_insert(L, -2); lua_rawset(L, -4);
  }
  Ref r = moc_to_object(L, lua_gettop(L));
  lua_pop(L, 1);
  return r;
}
static int post(lua_State *L, Ref center, int name, int info) {
  Post n = {center, moc_string_ref(L, name), lua_istable(L, info) && (lua_pushnil(L), lua_next(L, info)) ? (lua_pop(L, 2), dictionary(L, info)) : NULL};
  if (center) moc_unlocked(L, do_post, &n);
  CFRelease(n.name); if (n.info) CFRelease(n.info);
  return 0;
}
static int l_note_post(lua_State *L) {                                   /* (center, name [, table]) */
  const char *which = luaL_checkstring(L, 1);
  luaL_checkstring(L, 2);
  if (!center_known(which)) return luaL_argerror(L, 1, "center must be 'darwin', 'distributed', or 'local'");
  if (!lua_isnoneornil(L, 3) && !lua_istable(L, 3)) return luaL_argerror(L, 3, "user_info must be a table or nil");
  return post(L, center_named(which), 2, 3);
}
static int l_note_post_distributed(lua_State *L) {                       /* (name, table) */
  luaL_checkstring(L, 1);
  if (!lua_istable(L, 2)) return luaL_argerror(L, 2, "user_info must be a dictionary");
  return post(L, distributed(), 1, 2);
}
static int l_notify_post(lua_State *L) { lua_pushinteger(L, notify_post(luaL_checkstring(L, 1))); return 1; }

/* notification_center_register_callback({center = "local"|"darwin"|"distributed" or a center, name = , object = }, function) -> handle. The function gets the table that was sent, or nil. The handle
   must be kept: when it is collected, or after handle:release(), nothing arrives any more. */
typedef struct { Ref info; } Note;
static int note_push(lua_State *L, void *arg) { Note *n = arg; if (n->info) moc_push_object(L, n->info); else lua_pushnil(L); return 1; }
static void note_run(MocKept *k, Ref info, int again) {
  Note n = {info};
  MocKeptCall c = {k, note_push, NULL, 0, &n};
  if (moc_kept_run(&c, moc_lock_on_main() && !again ? 50 : again ? 2000 : -1) >= 0) return;
  if (info) CFRetain(info);
  dispatch_async(dispatch_get_global_queue(0, 0), ^{ note_run(k, info, 1); if (info) CFRelease(info); });
}
static void note_arrived(Ref center, void *observer, Ref name, const void *object, Ref info) { (void)center; (void)name; (void)object; note_run(observer, info, 0); }
typedef struct { Ref center; MocKept *kept; } Observer;
static void note_cancel(void *p) { Observer *o = p; CFNotificationCenterRemoveEveryObserver(o->center, o->kept); o->kept->ref = LUA_NOREF; free(o); }
#define NOTE_HANDLE "_LuaCFNotificationCenterCallbackHandle"
static int l_note_release(lua_State *L) { return handle_release(L, NOTE_HANDLE); }
static int l_note_register(lua_State *L) {
  luaL_checktype(L, 1, LUA_TTABLE);
  Ref center = NULL;
  int kind = lua_getfield(L, 1, "center");
  if (kind == LUA_TLIGHTUSERDATA) center = lua_touserdata(L, -1);
  else if (!lua_isstring(L, -1)) return luaL_argerror(L, 1, "field `center` must be a lightuserdata or a string");
  else if (!center_known(lua_tostring(L, -1))) return luaL_argerror(L, 1, "field `center` must be 'darwin', 'distributed', or 'local'");
  else center = center_named(lua_tostring(L, -1));
  if (!(lua_getfield(L, 1, "name"), lua_isstring(L, -1))) return luaL_argerror(L, 1, "field `name` must be a string");
  int name = lua_gettop(L);
  luaL_checktype(L, 2, LUA_TFUNCTION);
  const void *object = lua_getfield(L, 1, "object") == LUA_TLIGHTUSERDATA ? lua_touserdata(L, -1) : NULL;
  Handle *handle = handle_new(L, NOTE_HANDLE, l_note_release);
  if (!center) return 1;
  Observer *o = malloc(sizeof *o);
  if (!o) return luaL_error(L, "not enough memory");
  *o = (Observer){center, moc_keep(L, 2)};
  Ref n = moc_string_ref(L, name);
  CFNotificationCenterAddObserver(center, o->kept, note_arrived, n, object, 4);      /* deliver immediately */
  CFRelease(n);
  moc_push_registration(L, note_cancel, o);
  *handle = (Handle){o, o->kept->ref};
  return 1;
}

/* ---------- CPDistributedMessagingCenter: messages between processes ---------- */
#define APPSUPPORT "/System/Library/PrivateFrameworks/AppSupport.framework/AppSupport"
static id center(lua_State *L, int i) {                                  /* NULL when the class is missing */
  const char *name = luaL_checkstring(L, i);
  dlopen(APPSUPPORT, RTLD_LAZY);
  Class c = (Class)objc_getClass("CPDistributedMessagingCenter");
  return c ? SEND(id, id)((id)c, sel_registerName("centerNamed:"), text(name)) : NULL;
}
typedef struct { Ref name, info; id reply; } Message;
static int message_push(lua_State *L, void *arg) { Message *m = arg; moc_push_object(L, m->name); moc_push_object(L, m->info); return 2; }
static void message_reply(lua_State *L, void *arg) { if (lua_istable(L, -1)) { Message *m = arg; m->reply = (id)(uintptr_t)moc_to_object(L, -1); } }
/* One of these for each centre and message name, for as long as the app runs: registering again only changes the function, so a late message finds the present one or none, never a freed one. */
typedef struct Dispatcher { struct Dispatcher *next; id center, name, target; MocKept kept; struct Answer *current; } Dispatcher;
static Dispatcher *dispatchers;                                          /* touched with the script lock held */
static const char k_message = 0;                                        /* key of the associated object that holds the dispatcher of a target */
static id message_arrived(id self, SEL cmd, id name, id info) {          /* handleMessage:userInfo: of MocMessageTarget */
  (void)cmd;
  id box = objc_getAssociatedObject(self, &k_message);
  Dispatcher *d = box ? SEND(void *)(box, sel_registerName("pointerValue")) : NULL;
  if (!d) return NULL;
  Message m = {(Ref)name, (Ref)info, NULL};
  MocKeptCall c = {&d->kept, message_push, message_reply, 1, &m};     /* whether there is a function is seen under the script lock */
  moc_kept_run(&c, moc_lock_on_main() ? 2000 : -1);
  return m.reply ? objc_autorelease(m.reply) : NULL;
}
static id message_target(Dispatcher *d) {
  static Class c;
  if (!c) {
    c = objc_allocateClassPair((Class)objc_getClass("NSObject"), "MocMessageTarget", 0);
    if (!c) return NULL;
    class_addMethod(c, sel_registerName("handleMessage:userInfo:"), (IMP)(void *)message_arrived, "@@:@@");
    objc_registerClassPair(c);
  }
  id target = SEND(id)(SEND(id)((id)c, sel_registerName("alloc")), sel_registerName("init"));
  if (target) objc_setAssociatedObject(target, &k_message, SEND(id, const void *)((id)objc_getClass("NSValue"), sel_registerName("valueWithPointer:"), d), OBJC_ASSOCIATION_RETAIN);
  return target;
}
typedef struct { id center, name, info, result, target; int answer, what; } Call;
static void run_here(void *center) { SEND(void)((id)center, sel_registerName("runServerOnCurrentThread")); }
static void do_call(void *p) {
  Call *c = p;
  switch (c->what) {
    case 0: c->answer = SEND(signed char, id, id)(c->center, sel_registerName("sendMessageName:userInfo:"), c->name, c->info); break;
    case 1: c->result = SEND(id, id, id)(c->center, sel_registerName("sendMessageAndReceiveReplyName:userInfo:"), c->name, c->info); if (c->result) objc_retain(c->result); break;
    case 2:                                                              /* gone from newer systems, where a server belongs to a run loop: the main one always runs */
      if (class_respondsToSelector(object_getClass(c->center), sel_registerName("runServer"))) SEND(void)(c->center, sel_registerName("runServer"));
      else if (pthread_main_np() || !class_respondsToSelector(object_getClass(c->center), sel_registerName("runServerOnCurrentThread"))) run_here(c->center);      /* without the method: an exception the script can catch */
      else dispatch_sync_f(dispatch_get_main_queue(), c->center, run_here);
      break;
    case 3: SEND(void)(c->center, sel_registerName("runServerOnCurrentThread")); break;
    case 4: SEND(void)(c->center, sel_registerName("stopServer")); break;
    case 5: SEND(void, id, id, SEL)(c->center, sel_registerName("registerForMessageName:target:selector:"), c->name, c->target, sel_registerName("handleMessage:userInfo:")); break;
    case 6: if (class_respondsToSelector(object_getClass(c->center), sel_registerName("unregisterForMessageName:"))) SEND(void, id)(c->center, sel_registerName("unregisterForMessageName:"), c->name);
  }
}
static int no_center(lua_State *L) { lua_pushboolean(L, 0); lua_pushliteral(L, "CPDistributedMessagingCenter: not available on this iOS version"); return 2; }
static int message_send(lua_State *L, int reply) {                       /* (center, message [, table]) */
  luaL_checkstring(L, 1);
  const char *name = luaL_checkstring(L, 2);
  Call c = {.center = center(L, 1), .what = reply};
  if (!lua_istable(L, 3)) return luaL_argerror(L, 3, "user_info must be a dictionary");
  if (!c.center) return no_center(L);
  c.info = (id)(uintptr_t)moc_to_object(L, 3); c.name = text(name);
  moc_unlocked(L, do_call, &c);
  if (c.info) CFRelease((Ref)c.info);
  if (!reply) { lua_pushboolean(L, c.answer); return 1; }
  moc_push_object(L, (Ref)c.result);
  if (c.result) objc_release(c.result);
  return 1;
}
static int l_msg_send(lua_State *L) { return message_send(L, 0); }
static int l_msg_ask(lua_State *L) { return message_send(L, 1); }
/* cpdistributed_messaging_center_register_callback(center, message, function) -> handle. Registering a message again replaces its function; the old handle then has nothing left to take away. */
#define MESSAGE_HANDLE "_LuaCPDistributedMessagingCenterCallbackHandle"
typedef struct Answer { Dispatcher *at; } Answer;                         /* one registration */
static void answer_cancel(void *p) {
  Answer *a = p; Dispatcher *d = a->at;
  if (d->current == a) {
    d->current = NULL; d->kept.ref = LUA_NOREF;
    Call c = {.center = d->center, .name = d->name, .what = 6}; do_call(&c);
  }
  free(a);
}
static Dispatcher *dispatcher(id center, id name) {
  for (Dispatcher *d = dispatchers; d; d = d->next) if (d->center == center && SEND(signed char, id)(d->name, sel_registerName("isEqualToString:"), name)) return d;
  Dispatcher *d = malloc(sizeof *d);
  if (!d) return NULL;
  *d = (Dispatcher){dispatchers, center, name, NULL, {0, LUA_NOREF}, NULL};
  if (!(d->target = message_target(d))) { free(d); return NULL; }
  objc_retain(center); objc_retain(name);
  return dispatchers = d;
}
static int l_msg_release(lua_State *L) { return handle_release(L, MESSAGE_HANDLE); }
static int l_msg_register(lua_State *L) {                                /* (center, message, function) */
  Call c = {.center = center(L, 1), .what = 5};
  const char *name = luaL_checkstring(L, 2);
  luaL_checktype(L, 3, LUA_TFUNCTION);
  Handle *handle = handle_new(L, MESSAGE_HANDLE, l_msg_release);
  c.name = text(name);
  moc_lock_start(L);
  Dispatcher *d = c.center ? dispatcher(c.center, c.name) : NULL;
  if (!d) return no_center(L);
  MocKept *k = moc_keep(L, 3);
  Answer *a = malloc(sizeof *a);
  if (!a) { free(k); return luaL_error(L, "not enough memory"); }
  *a = (Answer){d};
  moc_push_registration(L, answer_cancel, a);
  d->kept = *k; d->current = a;
  *handle = (Handle){a, k->ref};
  free(k);
  c.target = d->target;
  moc_unlocked(L, do_call, &c);
  return 1;
}
static void server_stop(void *p) { Call c = {.center = (id)p, .what = 4}; do_call(&c); objc_release((id)p); }
static int server(lua_State *L, int what) {
  Call c = {.center = center(L, 1), .what = what};
  if (!c.center) return no_center(L);
  if (what == 4) { moc_cancel_registration((void *)c.center); return 0; }
  moc_unlocked(L, do_call, &c);
  moc_push_registration(L, server_stop, (void *)objc_retain(c.center));
  lua_pushboolean(L, 1);
  return 1;
}
static int l_msg_run(lua_State *L) { return server(L, 2); }
static int l_msg_run_here(lua_State *L) { return server(L, 3); }
static int l_msg_stop(lua_State *L) { return server(L, 4); }

static int l_sb_ping(lua_State *L) { lua_pushnil(L); return 1; }          /* asks the part of the original inside SpringBoard; without it (no jailbreak) the original gives nil too, asked 28 Dec 2026 */
extern void NSLog(id format, ...);
static int l_nslog(lua_State *L) { id s = (id)(uintptr_t)moc_to_object(L, 1); NSLog(text("%@"), s); if (s) CFRelease((Ref)s); return 0; }
void moc_system_leave(void) { if (last) { objc_release(last); last = NULL; } }
#else
void moc_system_leave(void) {}
#endif

static int l_msgtest(lua_State *L) {                                     /* (text, text): the arguments are looked at as in the original; what it does with them there is not known, so nothing is done here */
  if (lua_gettop(L) >= 2) { luaL_checkstring(L, 1); luaL_checkstring(L, 2); }
  lua_pushnil(L); lua_pushstring(L, lua_gettop(L) > 2 ? "msgtest: an internal test of the original, not made here" : "need more arg");
  return 2;
}
/* For ffi_objc.lua: object(value) -> object the caller does not own; value(object) -> value. */
static int l_object(lua_State *L) {
  Ref o = moc_to_object(L, 1);
#if defined(__APPLE__)
  if (o) objc_autorelease((id)(uintptr_t)o);
#endif
  moc_ptr_push(L, o);
  return 1;
}
static int l_value(lua_State *L) { moc_push_object(L, moc_ptr_arg(L, 1)); return 1; }
const luaL_Reg MOC_OBJECT_FNS[] = {{"object", l_object}, {"value", l_value}, {NULL, NULL}};

const luaL_Reg MOC_SYSTEM_FNS[] = {
  {"Block_release", l_block_release}, {"release_fixed_block", l_block_release}, {"new_fixed_block_8", l_block_8}, {"new_fixed_block_x", l_block_x}, {"new_fixed_block_x_stret", l_block_x_stret},
  {"new_block_to_wrap_funcptr", l_block_wrap}, {"sign_block_invoke", l_block_sign}, {"sign_block_copy_helper", l_block_sign}, {"sign_block_dispose_helper", l_block_sign},
  {"msgtest", l_msgtest}, {"make_ptr_callable", l_ptr_same}, {"make_ptr_readable", l_ptr_same},
#ifdef MOC_HID_EVENTS
  {"IOHIDEventAppendEvent", l_hid_append}, {"IOHIDEventCreateDigitizerEvent", l_hid_digitizer}, {"IOHIDEventCreateDigitizerFingerEventWithQuality", l_hid_finger}, {"IOHIDEventCreateKeyboardEvent", l_hid_keyboard},
  {"IOHIDEventGetAttributeData", l_hid_data}, {"IOHIDEventGetAttributeDataLength", l_hid_data_length}, {"IOHIDEventGetAttributeDataPtr", l_hid_data_ptr}, {"IOHIDEventGetChildren", l_hid_children},
  {"IOHIDEventGetEventFlags", l_hid_flags}, {"IOHIDEventGetFloatValue", l_hid_float}, {"IOHIDEventGetFloatValueWithOptions", l_hid_float_opt}, {"IOHIDEventGetIntegerValue", l_hid_int},
  {"IOHIDEventGetIntegerValueWithOptions", l_hid_int_opt}, {"IOHIDEventGetParent", l_hid_parent}, {"IOHIDEventGetSenderID", l_hid_sender}, {"IOHIDEventGetTimeStamp", l_hid_time}, {"IOHIDEventGetType", l_hid_type},
  {"IOHIDEventRemoveEvent", l_hid_remove}, {"IOHIDEventSetAttributeData", l_hid_set_data}, {"IOHIDEventSetEventFlags", l_hid_set_flags}, {"IOHIDEventSetFloatValue", l_hid_set_float},
  {"IOHIDEventSetFloatValueWithOptions", l_hid_set_float_opt}, {"IOHIDEventSetIntegerValue", l_hid_set_int}, {"IOHIDEventSetIntegerValueWithOptions", l_hid_set_int_opt}, {"IOHIDEventSetSenderID", l_hid_set_sender},
  {"IOHIDEventSetTimeStamp", l_hid_set_time}, {"IOHIDEventSystemClientCreate", l_hid_client}, {"IOHIDEventSystemClientDispatchEvent", l_hid_dispatch}, {"hid_event_register_callback", l_hid_register},
#endif
#if defined(__APPLE__)
  {"objc_autorelease", l_autorelease}, {"objc_autoreleasePoolPop", l_pool_pop}, {"objc_autoreleasePoolPush", l_pool_push}, {"objc_choose", l_choose}, {"objc_description", l_description},
  {"objc_getAssociatedObject", l_assoc_get}, {"objc_release", l_release}, {"objc_removeAssociatedObjects", l_assoc_remove}, {"objc_retain", l_retain}, {"objc_setAssociatedObject", l_assoc_set},
  {"objc_throw", l_throw}, {"objc_try_catch", l_try_catch}, {"objc_try_only", l_try_only},
  {"notification_center_post", l_note_post}, {"notification_center_register_callback", l_note_register}, {"notify_post", l_notify_post}, {"post_distributed_notification", l_note_post_distributed},
  {"cpdistributed_messaging_center_register_callback", l_msg_register}, {"cpdistributed_messaging_center_run_server", l_msg_run}, {"cpdistributed_messaging_center_run_server_on_current_thread", l_msg_run_here},
  {"cpdistributed_messaging_center_send_message", l_msg_send}, {"cpdistributed_messaging_center_send_message_and_receive_reply", l_msg_ask}, {"cpdistributed_messaging_center_stop_server", l_msg_stop},
  {"sb_ping", l_sb_ping}, {"_nslog", l_nslog},
#endif
  {NULL, NULL}};
#else
typedef int moc_no_system;
#endif
