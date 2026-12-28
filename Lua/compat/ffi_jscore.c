/* require 'jscore': JavaScript through JavaScriptCore, which is loaded at the first use. The objects follow what the original (XXTouch 1.3.8-20261225) answered on 2026-12-25, see
   docs/ORIGINAL-20261225.md, section "jscore":
     c = jscore.context()        every result is a value object; a failure is nil and a JSON text {"column":..,"message":..,"stack":..,"line":..,"name":..,"sourceURL":..}
     c:eval(code [, name])  c:get(name)  c:set(name, value)  c:set_json(name, json)  c:value(lua value)  c:global()  c:check_syntax(code [, name])  c:pointer()  c:release()
     c:preload(name, code)       a module for require(name) in JavaScript       c:dofile(path)  runs a file as a module       c:eval_async  c:dofile_async  run at once, tell nothing
     c:pump()  c:pump_async()    run what is due of the context's event loop, never wait       c:remote_inspection_enabled() -> false
     v:type()  v:is_array() is_boolean is_date is_null is_number is_object is_string is_undefined  v:to_bool() to_number to_string to_json to_object (and the names without "_", to_boolean)
     v:get(key)  v:set(key, value)  v:set_json(key, json)  v:call(...)  v:call_as(this, ...)  v:invoke(name, ...)  v:new(...)  v:pointer()  v:release()
   jscore.preload(name, code): the module for every context made later.
   Ours only: a Lua function given to JavaScript becomes a function there (the original refuses it: "unsupported Lua value type").
   Every context starts the Node-like runtime of Lua/compat/jsnode/boot.js (console, timers, require, process, Buffer, fs, path, util, events, ...; host functions in ffi_jsnode.c). Its event loop
   is in JavaScript; here: settle() after every eval, call and dofile runs what is due, and moc_jscore_idle() does the same for every live context while the script sleeps in sys.msleep.
   crypto, zlib, child_process and the sys, touch, screen, app, ... objects in JavaScript: ffi_jsmore.c and jsnode/more.js. Streams, sockets, dns, tls, http, fetch, WebSocket: ffi_jsnet.c, ffi_jstls.c and jsnode/jsnet_boot.js. canvas: ffi_jscanvas.c and jsnode/jscanvas.js. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif
#include "compat.h"
#include "ffi_lock.h"
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ffi_jscore.h"
#include <math.h>
#include <time.h>
#include "mocpath.h"                                                     /* after every system header */
#define DEFINE(ret, name, args) ret (*name) args;
MOC_JSC_FUNCTIONS(DEFINE)
void *(*JSObjectGetTypedArrayBytesPtr)(Ctx, Obj, Val *);
size_t (*JSObjectGetTypedArrayByteLength)(Ctx, Obj, Val *);
size_t (*JSObjectGetTypedArrayByteOffset)(Ctx, Obj, Val *);
static void (*limit)(void *group, double seconds, _Bool (*ends)(Ctx, void *), void *arg);      /* JSContextGroupSetExecutionTimeLimit: exported, not in the public header */
static void *lua_class, *box_class, *wake_class;
static void (*on_unhandled)(Ctx, Obj function, Val *exception);          /* JSGlobalContextSetUnhandledRejectionCallback: not in the public header; without it a rejected promise nobody handles is silent */
extern int moc_host_should_stop(void);
extern void moc_lua_poll(lua_State *L);
int moc_jscore_open(lua_State *L);

#define CTX "XXTJSCContextPtrMeta"                                        /* the original's names: they are in its argument errors */
#define VALUE "XXTJSValuePtrMeta"
/* One per JavaScript context. release() of the context only marks it: its values still hold protected references, the context goes with the last of them. */
typedef struct Shared { Ctx ctx; int refs, dead, busy; Obj step; double due; struct Shared *next; } Shared;      /* step, due: the runtime's event loop (settle) */
static Shared *all;
int moc_jscore_contexts;                                                /* how many are alive: sys.msleep asks before it calls moc_jscore_idle */
typedef struct { Shared *s; Ctx ctx; int shared; } Context;                          /* ctx: NULL once this object is released */
typedef struct { Shared *s; Ctx ctx; Val v; } Value;
static const char k_shared = 0, k_preload = 0;
static void drop(Shared *s) {
  if (!s || --s->refs) return;
  for (Shared **p = &all; *p; p = &(*p)->next) if (*p == s) { *p = s->next; moc_jscore_contexts--; break; }
  moc_jsnet_release(s->ctx);
  moc_jsffi_release(s->ctx);
  moc_jsnode_release(s->ctx);
  JSGlobalContextRelease(s->ctx);
  free(s);
}
/* The Shared of a context: kept in the private slot of an object that the global object holds, so a value that comes back from JavaScript finds it. */
static Shared *shared_of(Ctx ctx);

static void push_string(lua_State *L, Str s) {
  size_t n = s ? JSStringGetMaximumUTF8CStringSize(s) : 0;
  if (!n) { lua_pushliteral(L, ""); if (s) JSStringRelease(s); return; }
  luaL_checkstack(L, 4, NULL);
  char *p = moc_try_room(L, n);                                          /* the string of JavaScript must not stay behind */
  if (p) n = JSStringGetUTF8CString(s, p, n);
  JSStringRelease(s);
  if (!p) luaL_error(L, "not enough memory");
  lua_pushlstring(L, p, n ? n - 1 : 0); lua_remove(L, -2);
}
static Str text(const char *s) { return JSStringCreateWithUTF8CString(s); }
/* A Lua string: bytes after a zero byte count too (seen: 'a\0b' has length 3 there). */
static Str text_of(lua_State *L, int i) {
  size_t n, m = 0;
  const unsigned char *p = (const unsigned char *)lua_tolstring(L, i, &n);
  if (strlen((const char *)p) == n) return text((const char *)p);
  uint16_t *w = malloc((n + 1) * sizeof *w);
  if (!w) luaL_error(L, "not enough memory");
  for (size_t k = 0; k < n; ) {
    unsigned c = p[k], len = c < 0x80 ? 1 : (c & 0xe0) == 0xc0 ? 2 : (c & 0xf0) == 0xe0 ? 3 : (c & 0xf8) == 0xf0 ? 4 : 0;
    if (!len || k + len > n) { w[m++] = 0xfffd; k++; continue; }
    c = len == 1 ? c : c & (0xffu >> (len + 1));
    for (unsigned j = 1; j < len; j++) c = (c << 6) | (p[k + j] & 0x3f);
    k += len;
    if (c >= 0x10000) { c -= 0x10000; w[m++] = (uint16_t)(0xd800 | (c >> 10)); w[m++] = (uint16_t)(0xdc00 | (c & 0x3ff)); } else w[m++] = (uint16_t)c;
  }
  Str s = JSStringCreateWithCharacters(w, m);
  free(w);
  return s;
}
static Val property(Ctx ctx, Obj o, const char *name, Val *error) { Str s = text(name); Val v = JSObjectGetProperty(ctx, o, s, error); JSStringRelease(s); return v; }
static void push_value(lua_State *L, Ctx ctx, Val v) {
  Value *u = lua_newuserdatauv(L, sizeof *u, 0);
  Shared *s = shared_of(ctx);
  if (!s) luaL_error(L, "jscore: not a context of this module");
  if (!v) v = JSValueMakeUndefined(ctx);
  *u = (Value){s, s->ctx, v};
  s->refs++;
  JSValueProtect(s->ctx, v);
  luaL_setmetatable(L, VALUE);
}
/* What a Lua function called from JavaScript gets (ours only): plain values by value, objects as value objects. */
static void push_plain(lua_State *L, Ctx ctx, Val v) {
  switch (v ? JSValueGetType(ctx, v) : 0) {
    case 0: lua_pushnil(L); break;
    case 1: lua_pushlightuserdata(L, NULL); break;
    case 2: lua_pushboolean(L, JSValueToBoolean(ctx, v)); break;
    case 3: { double d = JSValueToNumber(ctx, v, NULL); lua_Integer i; if (lua_numbertointeger(d, &i) && (double)i == d) lua_pushinteger(L, i); else lua_pushnumber(L, d); break; }
    case 4: push_string(L, JSValueToStringCopy(ctx, v, NULL)); break;
    default: push_value(L, ctx, v);
  }
}

/* A JavaScript exception as the original reports it: the text NSJSONSerialization gives for a dictionary, "/" written "\/". The keys came in this order in every answer seen. */
static void add_json(lua_State *L, luaL_Buffer *b, Ctx ctx, Val v, const char *key, int *count) {
  Str s = v ? JSValueCreateJSONString(ctx, v, 0, NULL) : NULL;
  if (!s) return;
  push_string(L, s);
  luaL_gsub(L, lua_tostring(L, -1), "/", "\\/"); lua_remove(L, -2);
  lua_pushfstring(L, "%s\"%s\":%s", (*count)++ ? "," : "", key, lua_tostring(L, -1)); lua_remove(L, -2);
  luaL_addvalue(b);
}
static void push_error(lua_State *L, Ctx ctx, Val exception) {
  static const char *const known[] = {"column", "message", "stack", "line", "name", "sourceURL"};
  luaL_Buffer b;
  int count = 0;
  Obj o = JSValueGetType(ctx, exception) == 5 ? (Obj)(uintptr_t)exception : NULL;
  luaL_checkstack(L, 12, NULL);
  luaL_buffinit(L, &b);
  luaL_addchar(&b, '{');
  for (int i = 0; i < 6; i++) {
    Val v = o ? property(ctx, o, known[i], NULL) : NULL;
    if (v && JSValueGetType(ctx, v) == 0) v = NULL;
    if (!v && i == 1) { Str s = JSValueGetType(ctx, exception) > 1 ? JSValueToStringCopy(ctx, exception, NULL) : text("Unknown error"); if (s) { v = JSValueMakeString(ctx, s); JSStringRelease(s); } }
    if (v) add_json(L, &b, ctx, v, known[i], &count);
  }
  if (o && !JSValueIsArray(ctx, exception)) {                          /* seen: a thrown list gives its text only */
    void *names = JSObjectCopyPropertyNames(ctx, o);
    for (size_t i = 0, n = JSPropertyNameArrayGetCount(names); i < n; i++) {
      Str s = JSPropertyNameArrayGetNameAtIndex(names, i);
      char key[128];
      int skip = !JSStringGetUTF8CString(s, key, sizeof key) || strchr(key, '"') || strchr(key, '\\');
      for (int k = 0; k < 6 && !skip; k++) skip = !strcmp(key, known[k]);
      if (!skip) add_json(L, &b, ctx, JSObjectGetProperty(ctx, o, s, NULL), key, &count);
    }
    JSPropertyNameArrayRelease(names);
  }
  luaL_addchar(&b, '}');
  luaL_pushresult(&b);
}
static Shared *shared_of(Ctx ctx) {
  Val v = property(ctx, JSContextGetGlobalObject(ctx), "__moc_shared", NULL);
  return v && JSValueGetType(ctx, v) == 5 ? JSObjectGetPrivate((Obj)(uintptr_t)v) : NULL;
}
static int failure(lua_State *L, Ctx ctx, Val exception) { lua_pushnil(L); push_error(L, ctx, exception); return 2; }

typedef struct Function { unsigned script; int ref; struct Function *next; } Function;
static Function *unused;                                                 /* whose JavaScript object is gone. The collector of JavaScript tells it, on any thread, so the Lua function is let go later */
static void function_gone(Obj o) {
  Function *f = JSObjectGetPrivate(o);
  if (!f) return;
  f->next = __atomic_load_n(&unused, __ATOMIC_RELAXED);
  while (!__atomic_compare_exchange_n(&unused, &f->next, f, 1, __ATOMIC_RELEASE, __ATOMIC_RELAXED)) { }
}
static void functions_let_go(lua_State *L) {
  for (Function *f = __atomic_exchange_n(&unused, NULL, __ATOMIC_ACQUIRE), *n; f; f = n) { n = f->next; if (f->script == moc_script_generation()) luaL_unref(L, LUA_REGISTRYINDEX, f->ref); free(f); }
}
/* Raises what from_lua would raise, before anything of JavaScript exists that the error would leave behind. */
static void convertible(lua_State *L, Ctx ctx, int i, int arg, int depth, unsigned *count) {
  int t = lua_type(L, i);
  if (depth > 64 || (t == LUA_TLIGHTUSERDATA && lua_touserdata(L, i)) || t == LUA_TTHREAD || (t == LUA_TUSERDATA && !luaL_testudata(L, i, VALUE))) luaL_argerror(L, arg, "unsupported Lua value type");
  if (t == LUA_TUSERDATA && !((Value *)lua_touserdata(L, i))->ctx) luaL_argerror(L, arg, "value is destroyed");
  if (t == LUA_TUSERDATA && ((Value *)lua_touserdata(L, i))->s->dead) luaL_argerror(L, arg, "value context is destroyed");
  if (t == LUA_TUSERDATA) { Value *u = lua_touserdata(L, i); if (u->ctx != ctx && JSValueGetType(u->ctx, u->v) > 4) luaL_argerror(L, arg, "value belongs to another context"); }      /* every context is a machine of its own: an object of one breaks the memory of another */
  if (++*count > 8000000) luaL_argerror(L, arg, "too many values");      /* a table that is in many places is copied to each: forty lines can make 2^40 values */
  if (t != LUA_TTABLE) return;
  if ((*count & 255) == 0) moc_lua_poll(L);
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) convertible(L, ctx, -1, arg, depth + 1, count);
}
/* A table with a text key is an object of its text keys; otherwise the list t[1], t[2], ... up to the first nil; without t[1] an empty object.
   Seen: {1,2,k='v'} -> {"k":"v"}, {} -> {}, {[1]='a',[3]='c'} -> ["a"], {[1.5]='x',[10]='y',z=1} -> {"z":1}, {[true]='x'} -> {}. */
static Val from_lua(lua_State *L, Ctx ctx, int i, int depth) {
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  switch (lua_type(L, i)) {
    case LUA_TBOOLEAN: return JSValueMakeBoolean(ctx, lua_toboolean(L, i));
    case LUA_TNUMBER: return JSValueMakeNumber(ctx, lua_tonumber(L, i));
    case LUA_TSTRING: { Str s = text_of(L, i); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
    case LUA_TLIGHTUSERDATA: return JSValueMakeNull(ctx);
    case LUA_TUSERDATA: {
      Value *u = lua_touserdata(L, i);
      if (u->ctx == ctx) return u->v;
      switch (JSValueGetType(u->ctx, u->v)) {
        case 1: return JSValueMakeNull(ctx);
        case 2: return JSValueMakeBoolean(ctx, JSValueToBoolean(u->ctx, u->v));
        case 3: return JSValueMakeNumber(ctx, JSValueToNumber(u->ctx, u->v, NULL));
        case 4: { Str s = JSValueToStringCopy(u->ctx, u->v, NULL); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
      }
      break;
    }
    case LUA_TFUNCTION: {
      moc_lock_start(L); functions_let_go(L);
      lua_pushvalue(L, i);
      int ref = luaL_ref(L, LUA_REGISTRYINDEX);
      Function *f = malloc(sizeof *f);
      if (!f) { luaL_unref(L, LUA_REGISTRYINDEX, ref); luaL_error(L, "not enough memory"); }
      *f = (Function){moc_script_generation(), ref, NULL};
      return JSObjectMake(ctx, lua_class, f);
    }
    case LUA_TTABLE: {
      lua_Unsigned n = 0;
      int named = 0;
      while (lua_rawgeti(L, i, (lua_Integer)n + 1) != LUA_TNIL) { n++; lua_pop(L, 1); }
      lua_pop(L, 1);
      for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) if (lua_type(L, -2) == LUA_TSTRING) { named = 1; lua_pop(L, 2); break; }
      if (named) n = 0;
      Obj o = n ? JSObjectMakeArray(ctx, 0, NULL, NULL) : JSObjectMake(ctx, NULL, NULL);
      JSValueProtect(ctx, o);                                            /* only this pointer knows it */
      for (lua_Unsigned k = 1; k <= n; k++) { lua_rawgeti(L, i, (lua_Integer)k); JSObjectSetPropertyAtIndex(ctx, o, (unsigned)k - 1, from_lua(L, ctx, -1, depth + 1), NULL); lua_pop(L, 1); }
      if (named) for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) {
        if (lua_type(L, -2) != LUA_TSTRING) continue;
        Str s = text(lua_tostring(L, -2));
        JSObjectSetProperty(ctx, o, s, from_lua(L, ctx, -1, depth + 1), 0, NULL);
        JSStringRelease(s);
      }
      JSValueUnprotect(ctx, o);
      return o;
    }
  }
  return JSValueMakeUndefined(ctx);
}
static Val argument(lua_State *L, Ctx ctx, int i) { unsigned n = 0; convertible(L, ctx, i, i, 0, &n); return from_lua(L, ctx, i, 0); }

/* JavaScript calls Lua. */
typedef struct { Function *f; Ctx ctx; size_t count; const Val *args; Val result, error; } Incoming;
static int incoming_convert(lua_State *L) { Incoming *in = lua_touserdata(L, 1); unsigned n = 0; convertible(L, in->ctx, 2, 2, 0, &n); in->result = from_lua(L, in->ctx, 2, 0); return 0; }
static int incoming_body(lua_State *L) {
  Incoming *in = lua_touserdata(L, 1);
  luaL_checkstack(L, (int)in->count + 8, "too many arguments");
  lua_rawgeti(L, LUA_REGISTRYINDEX, in->f->ref);
  for (size_t i = 0; i < in->count; i++) push_plain(L, in->ctx, in->args[i]);
  lua_call(L, (int)in->count, 1);
  lua_pushcfunction(L, incoming_convert); lua_pushlightuserdata(L, in); lua_pushvalue(L, -3); lua_call(L, 2, 0);
  return 0;
}
static int error_text(lua_State *L) { luaL_tolstring(L, 1, NULL); return 1; }
/* Everything that can raise is inside: an error becomes an exception of JavaScript, it never leaves through the function that called JavaScript. */
static int incoming_run(lua_State *L) {
  Incoming *in = lua_touserdata(L, 1);
  lua_pushcfunction(L, incoming_body); lua_pushvalue(L, 1);
  if (!lua_pcall(L, 1, 0, 0)) return 0;
  if (lua_type(L, -1) != LUA_TSTRING) { lua_pushcfunction(L, error_text); lua_insert(L, -2); if (lua_pcall(L, 1, 1, 0) && lua_type(L, -1) != LUA_TSTRING) { lua_pop(L, 1); lua_pushliteral(L, "error"); } }
  Str s = text(lua_tostring(L, -1)); in->error = JSValueMakeString(in->ctx, s); JSStringRelease(s);
  return 0;
}
static Val incoming(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception) {
  (void)self;
  Incoming in = {JSObjectGetPrivate(function), ctx, count, args, NULL, NULL};
  if (in.f) moc_callback(in.f->script, incoming_run, &in, MOC_CB_CALLER, moc_lock_on_main() ? 2000 : -1);
  if (in.error) *exception = in.error;
  return in.result ? in.result : JSValueMakeUndefined(ctx);
}

/* Lua calls JavaScript: other threads may run meanwhile, Stop ends the script there too. */
typedef struct { Ctx ctx; Str code, name; Obj function, self; int construct; size_t count; Val *args, result, error; } Outgoing;
static void outgoing(void *p) {
  Outgoing *o = p;
  o->result = o->code ? JSEvaluateScript(o->ctx, o->code, NULL, o->name, 1, &o->error)
            : o->construct ? (Val)JSObjectCallAsConstructor(o->ctx, o->function, o->count, o->args, &o->error) : JSObjectCallAsFunction(o->ctx, o->function, o->self, o->count, o->args, &o->error);
}
/* The event loop of the runtime. Its JavaScript keeps the queues; step(first) runs one task (a tick, an immediate, a timer that is due) of the turn that the call with first = true began and
   answers -2, or answers the milliseconds until the next timer (-1: none). One call per task: JavaScriptCore runs the promise reactions when a call from here returns. wake(ms) tells that
   something was queued. Seen on the original: tasks run when eval returns and while the script sleeps in sys.msleep, for every context, without pump. */
static double clock_ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec * 1000 + (double)t.tv_nsec / 1e6; }
static Val wake(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception) {
  (void)self; (void)exception;
  Shared *s = JSObjectGetPrivate(function);
  double at = clock_ms() + (count ? JSValueToNumber(ctx, args[0], NULL) : 0);
  if (s && !(at >= s->due)) s->due = at;
  return JSValueMakeUndefined(ctx);
}
static int settle_run(lua_State *L) {
  Shared *s = lua_touserdata(L, 1);
  for (int turn = 0; turn < 2 && !s->dead; turn++) {
    double r = -2;
    for (int first = 1; r == -2 && !moc_host_should_stop() && !moc_lock_ending(); first = 0) {
      Val arg = JSValueMakeBoolean(s->ctx, first);
      Outgoing o = {.ctx = s->ctx, .function = s->step, .count = 1, .args = &arg};
      s->due = HUGE_VAL;
      moc_unlocked(L, outgoing, &o);
      r = o.error || !o.result ? -1 : JSValueToNumber(s->ctx, o.result, NULL);
    }
    if (r >= 0 && clock_ms() + r < s->due) s->due = clock_ms() + r;
    if (s->due > clock_ms()) break;
  }
  return 0;
}
static void settle(lua_State *L, Shared *s) {
  if (!s || !s->step || s->dead || s->busy) return;
  luaL_checkstack(L, 3, NULL);
  s->busy = 1; s->refs++;
  lua_pushcfunction(L, settle_run); lua_pushlightuserdata(L, s);
  int rc = lua_pcall(L, 1, 0, 0);                                        /* an error must not leave the loop busy for ever */
  s->busy = 0;
  drop(s);
  if (rc) lua_error(L);
}
/* Called by sys.msleep between its naps: runs what is due in every context, answers the milliseconds until the next task (-1: none). */
double moc_jscore_idle(lua_State *L);
double moc_jscore_idle(lua_State *L) {
  double now = clock_ms(), next = HUGE_VAL;
  int io = moc_jsnet_ready();                                            /* a socket of some context is ready: the event loops look */
  for (Shared *s = all, *n; s; s = n) {
    s->refs++;
    if (s->step && !s->dead && (io || s->due <= now)) { settle(L, s); now = clock_ms(); }
    n = s->next;
    if (s->step && !s->dead && s->due < next) next = s->due;
    drop(s);
  }
  if (moc_jsnet_watched() && next > now + 50) next = now + 50;           /* the watching thread ends the sleep earlier; this is the net below it */
  return next == HUGE_VAL ? -1 : next > now ? next - now : 0;
}
static _Bool ends(Ctx ctx, void *arg) {                                  /* asked once per limit: "go on" needs a new one */
  (void)arg;
  if (moc_host_should_stop() || moc_lock_ending()) return 1;
  limit(JSContextGetGroup(ctx), 0.1, ends, NULL);
  return 0;
}
static void settle(lua_State *L, Shared *s);
/* Seen: on the original the timers run beside the script (a busy loop does not hold them), so what is due has run before the script looks at the context again. */
static void overdue(lua_State *L, Shared *s) { if (s && s->step && !s->dead && s->due <= clock_ms()) settle(L, s); }
static int run(lua_State *L, Outgoing *o) {
  overdue(L, shared_of(o->ctx));
  moc_unlocked(L, outgoing, o);
  if (o->result) JSValueProtect(o->ctx, o->result);
  if (o->error) JSValueProtect(o->ctx, o->error);
  settle(L, shared_of(o->ctx));                                          /* seen: a timer of 0 ms and setImmediate have run when eval returns */
  if (o->result) JSValueUnprotect(o->ctx, o->result);
  if (o->error) JSValueUnprotect(o->ctx, o->error);
  if (o->code) { JSStringRelease(o->code); if (o->name) JSStringRelease(o->name); }
  for (size_t i = 0; i < o->count; i++) JSValueUnprotect(o->ctx, o->args[i]);
  moc_lua_poll(L);
  if (o->error) return failure(L, o->ctx, o->error);
  push_value(L, o->ctx, o->result);
  return 1;
}
/* The arguments first .. top, protected: the collector does not see this memory. */
static Val *arguments(lua_State *L, Ctx ctx, int first, size_t *count) {
  int n = lua_gettop(L) - first + 1;
  if (n < 0) n = 0;
  unsigned total = 0;
  for (int i = 0; i < n; i++) convertible(L, ctx, first + i, first + i, 0, &total);
  Val *args = lua_newuserdatauv(L, (size_t)(n + 1) * sizeof *args, 0);
  for (int i = 0; i < n; i++) { args[i] = from_lua(L, ctx, first + i, 0); JSValueProtect(ctx, args[i]); }
  *count = (size_t)n;
  return args;
}

/* Without a name the original names the code after the Lua line that called: "lua-traceback:///" and that line of the traceback, percent-encoded. */
static Str caller_name(lua_State *L) {
  luaL_traceback(L, L, NULL, 1);
  const char *t = lua_tostring(L, -1), *a = strstr(t, "\n\t"), *e;
  luaL_Buffer b;
  luaL_buffinit(L, &b);
  luaL_addstring(&b, "lua-traceback:///");
  int slash = 0;                                                         /* as a URL path is written: ":" stays only after the first "/" */
  if (a) for (a += 2, e = strchr(a, '\n') ? strchr(a, '\n') : a + strlen(a); a < e; a++) {
    unsigned char ch = (unsigned char)*a;
    if (ch == '/') slash = 1;
    if ((ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || (ch && strchr("/()!*@&=+$,~_-.'", ch)) || (ch == ':' && slash)) luaL_addchar(&b, (char)ch);
    else { char hex[4]; snprintf(hex, sizeof hex, "%%%02X", ch); luaL_addlstring(&b, hex, 3); }
  }
  luaL_pushresult(&b);
  Str s = text(lua_tostring(L, -1));
  lua_pop(L, 2);
  return s;
}
static Context *context_arg(lua_State *L) { Context *c = luaL_checkudata(L, 1, CTX); if (!c->ctx || c->s->dead) luaL_argerror(L, 1, "context is destroyed"); return c; }
static int evaluate(lua_State *L, Context *c, const char *code, const char *name) {
  Outgoing o = {.ctx = c->ctx, .code = text(code), .name = name ? text(name) : caller_name(L)};
  return run(L, &o);
}
static int l_eval(lua_State *L) { Context *c = context_arg(L); const char *code = luaL_checkstring(L, 2); return evaluate(L, c, code, lua_type(L, 3) == LUA_TSTRING ? lua_tostring(L, 3) : NULL); }      /* a name that is no text counts as none (seen 2026-12-28) */
/* Seen: the code has run when this returns, nothing comes back, an exception is not told, a function as second argument is accepted and not called. */
static int l_eval_async(lua_State *L) { Context *c = context_arg(L); const char *code = luaL_checkstring(L, 2); evaluate(L, c, code, lua_type(L, 3) == LUA_TSTRING ? lua_tostring(L, 3) : NULL); return 0; }
static int syntax(lua_State *L, Ctx ctx, const char *code, const char *name) {      /* true, or false and the error; without a name the error has no sourceURL */
  Str s = text(code), n = name ? text(name) : NULL;
  Val error = NULL;
  _Bool ok = JSCheckScriptSyntax(ctx, s, n, 1, &error);
  JSStringRelease(s); if (n) JSStringRelease(n);
  lua_pushboolean(L, ok);
  if (ok || !error) return 1;
  push_error(L, ctx, error);
  return 2;
}
static int l_check_syntax(lua_State *L) { Context *c = context_arg(L); const char *code = luaL_checkstring(L, 2); return syntax(L, c->ctx, code, luaL_optstring(L, 3, NULL)); }
/* Modules: preload(name, code) keeps the code as a function for require(name); dofile(path) runs a file the same way, once, and gives undefined. */
static const char modules[] =
  "(function (g) { var sources = Object.create(null), cache = Object.create(null), lookup = null;\n"      /* lookup: the runtime's built-in and file modules (jsnode/boot.js) */
  "function require(name) { if (typeof name !== 'string') throw new TypeError('require: module ID must be a string'); if (name in cache) return cache[name].exports;\n"
  "  if (!(name in sources)) { var found = lookup && lookup(name); if (found) return found.exports; throw new Error(\"Cannot find module '\" + name + \"'\") }\n"
  "  var module = { exports: {}, id: name, filename: name, loaded: false }; cache[name] = module;\n"
  "  try { sources[name].call(module.exports, module.exports, require, module, name, '') } catch (e) { delete cache[name]; throw e }\n"
  "  module.loaded = true; return module.exports }\n"
  "Object.defineProperty(g, 'require', { value: require, writable: true, enumerable: true, configurable: true });\n"
  "Object.defineProperty(g, '__moc_define', { value: function (name, body, run) { if (name === null) { lookup = body; return require }\n"
  "  if (!run) { sources[name] = body; return }\n"
  "  var module = { exports: {}, id: name, filename: name, loaded: false }, at = name.lastIndexOf('/');\n"
  "  return [module.exports, require, module, name, at > 0 ? name.slice(0, at) : ''] } }) })(this)";      /* the caller runs it: no frame of ours in the stack of an error */
#define WRAP_OPEN "(function (exports, require, module, __filename, __dirname) {"
#define WRAP_CLOSE "\n})"
/* code is at the top of the stack: define it as the module name, or run it at once. Results as eval; on success undefined. */
static int define(lua_State *L, Context *c, const char *name, int now) {
  lua_pushfstring(L, WRAP_OPEN "%s" WRAP_CLOSE, lua_tostring(L, -1));
  Outgoing o = {.ctx = c->ctx, .code = text(lua_tostring(L, -1)), .name = text(name)};
  moc_unlocked(L, outgoing, &o);
  JSStringRelease(o.code); JSStringRelease(o.name);
  if (o.error || !o.result) { moc_lua_poll(L); return o.error ? failure(L, c->ctx, o.error) : (lua_pushnil(L), 1); }
  Val f = property(c->ctx, JSContextGetGlobalObject(c->ctx), "__moc_define", NULL), args[3];
  if (!f || JSValueGetType(c->ctx, f) != 5) { lua_pushnil(L); lua_pushliteral(L, "{\"message\":\"modules are not available\",\"name\":\"Error\"}"); return 2; }
  JSValueProtect(c->ctx, o.result);
  Str s = text(name);
  args[0] = JSValueMakeString(c->ctx, s); args[1] = o.result; args[2] = JSValueMakeBoolean(c->ctx, now);
  JSStringRelease(s);
  JSValueProtect(c->ctx, args[0]);
  Outgoing call = {.ctx = c->ctx, .function = (Obj)(uintptr_t)f, .count = 3, .args = args};
  moc_unlocked(L, outgoing, &call);
  JSValueUnprotect(c->ctx, args[0]); JSValueUnprotect(c->ctx, o.result);
  moc_lua_poll(L);
  if (call.error) return failure(L, c->ctx, call.error);
  if (now && call.result && JSValueGetType(c->ctx, call.result) == 5) {
    Obj list = (Obj)(uintptr_t)call.result;
    Val with[5];
    JSValueProtect(c->ctx, list); JSValueProtect(c->ctx, o.result);
    for (unsigned i = 0; i < 5; i++) with[i] = JSObjectGetPropertyAtIndex(c->ctx, list, i, NULL);
    Outgoing body = {.ctx = c->ctx, .function = (Obj)(uintptr_t)o.result, .self = (Obj)(uintptr_t)with[0], .count = 5, .args = with};
    moc_unlocked(L, outgoing, &body);
    JSValueUnprotect(c->ctx, list); JSValueUnprotect(c->ctx, o.result);
    moc_lua_poll(L);
    if (body.error) return failure(L, c->ctx, body.error);
  }
  push_value(L, c->ctx, NULL);
  return 1;
}
static int l_ctx_preload(lua_State *L) {
  Context *c = context_arg(L);
  const char *name = luaL_checkstring(L, 2);
  luaL_checkstring(L, 3);
  lua_settop(L, 3);
  lua_pushfstring(L, WRAP_OPEN "%s" WRAP_CLOSE, lua_tostring(L, 3));
  int n = syntax(L, c->ctx, lua_tostring(L, -1), NULL);
  if (n == 2) return 2;
  lua_settop(L, 3);
  n = define(L, c, name, 0);
  if (n == 2) { lua_pushboolean(L, 0); lua_replace(L, -3); return 2; }
  lua_pushboolean(L, 1);
  return 1;
}
static int dofile_run(lua_State *L);
static int l_dofile(lua_State *L) { int n = dofile_run(L); Context *c = lua_touserdata(L, 1); settle(L, c->s); return n; }
static int dofile_run(lua_State *L) {
  Context *c = context_arg(L);
  const char *path = luaL_checkstring(L, 2);
  FILE *f = fopen(path, "rb");
  if (f && fgetc(f) == EOF && ferror(f)) { fclose(f); f = NULL; }        /* a folder opens, but cannot be read: not an empty script */
  if (f) rewind(f);
  if (!f) {                                                              /* a real Error of a named source, so its JSON has line, column, sourceURL and stack as the original's (there: of its own file) */
    luaL_gsub(L, path, "\\", "\\\\"); luaL_gsub(L, lua_tostring(L, -1), "'", "\\'"); luaL_gsub(L, lua_tostring(L, -1), "\n", "\\n"); luaL_gsub(L, lua_tostring(L, -1), "\r", "\\r");
    lua_pushfstring(L, "throw new Error('dofile: Cannot find module \\'%s\\'')", lua_tostring(L, -1));
    Outgoing o = {.ctx = c->ctx, .code = text(lua_tostring(L, -1)), .name = text("xxtouch:dofile")};
    moc_unlocked(L, outgoing, &o);
    JSStringRelease(o.code); JSStringRelease(o.name);
    moc_lua_poll(L);
    return failure(L, c->ctx, o.error);
  }
  luaL_Buffer b;
  luaL_buffinit(L, &b);
  for (size_t n; (n = fread(luaL_prepbuffer(&b), 1, LUAL_BUFFERSIZE, f)) > 0; ) luaL_addsize(&b, n);
  fclose(f);
  luaL_pushresult(&b);
  return define(L, c, path, 1);
}
static int l_dofile_async(lua_State *L) { l_dofile(L); return 0; }      /* seen 2026-12-28: the file has run when this returns, as with eval_async */
/* Seen: no result, any argument; a timer that is not due stays (pump does not wait). */
static int l_pump(lua_State *L) { Context *c = context_arg(L); settle(L, c->s); return 0; }
static int l_inspection(lua_State *L) { context_arg(L); lua_pushboolean(L, 0); return 1; }      /* seen: false, also with (false); never turned on here */

/* Properties: of a value (numbers and texts have them too), or of the global object. */
static Obj target(lua_State *L, Ctx ctx, Val v, int *results) {
  Val error = NULL;
  Obj o = v ? JSValueToObject(ctx, v, &error) : JSContextGetGlobalObject(ctx);
  if (error || !o) { *results = error ? failure(L, ctx, error) : (lua_pushnil(L), lua_pushliteral(L, "value is not an object"), 2); return NULL; }
  return o;
}
static int get(lua_State *L, Ctx ctx, Val of) {
  const char *key = luaL_checkstring(L, 2);
  int n = 0;
  Obj o = target(L, ctx, of, &n);
  if (!o) return n;
  Val error = NULL, v = property(ctx, o, key, &error);
  if (error) return failure(L, ctx, error);
  push_value(L, ctx, v);
  return 1;
}
static int set(lua_State *L, Ctx ctx, Val of, int json) {
  const char *key;
  Val v, error = NULL;
  int n = 0;
  if (json) {
    const char *code = luaL_checkstring(L, 3);
    key = luaL_checkstring(L, 2);
    Str s = text(code);
    v = JSValueMakeFromJSONString(ctx, s);
    JSStringRelease(s);
    if (!v) { lua_pushnil(L); lua_pushliteral(L, "invalid JSON"); return 2; }
  } else { key = luaL_checkstring(L, 2); v = argument(L, ctx, 3); }
  JSValueProtect(ctx, v);
  Obj o = target(L, ctx, of, &n);
  if (o) { Str s = text(key); JSObjectSetProperty(ctx, o, s, v, 0, &error); JSStringRelease(s); }
  JSValueUnprotect(ctx, v);
  if (!o) return n;
  if (error) return failure(L, ctx, error);
  lua_pushboolean(L, 1);
  return 1;
}
static int ctx_get(lua_State *L) { Context *c = context_arg(L); overdue(L, c->s); return get(L, context_arg(L)->ctx, NULL); }
static int ctx_set(lua_State *L) { return set(L, context_arg(L)->ctx, NULL, 0); }
static int ctx_set_json(lua_State *L) { return set(L, context_arg(L)->ctx, NULL, 1); }
static int ctx_value(lua_State *L) { Context *c = context_arg(L); push_value(L, c->ctx, argument(L, c->ctx, 2)); return 1; }
static int ctx_global(lua_State *L) { Context *c = context_arg(L); push_value(L, c->ctx, JSContextGetGlobalObject(c->ctx)); return 1; }
static int ctx_pointer(lua_State *L) { lua_pushlightuserdata(L, (void *)context_arg(L)->ctx); return 1; }
static int ctx_gc(lua_State *L) { Context *c = luaL_checkudata(L, 1, CTX); if (c->ctx) drop(c->s); c->ctx = NULL; return 0; }
static int ctx_release(lua_State *L) { Context *c = luaL_checkudata(L, 1, CTX); if (c->ctx && !c->shared) c->s->dead = 1; return ctx_gc(L); }      /* its values end with it: "value context is destroyed".
   An object of shared_context() lets go of itself only: seen, the next shared_context() still has the globals */
static int ctx_text(lua_State *L) {
  Context *c = luaL_checkudata(L, 1, CTX);
  if (!c->ctx || c->s->dead) lua_pushliteral(L, "[jscore context: destroyed]"); else lua_pushfstring(L, "[jscore context:%p]", (void *)c->ctx);
  return 1;
}

static Value *value_arg(lua_State *L) {
  Value *u = luaL_checkudata(L, 1, VALUE);
  if (!u->ctx) luaL_argerror(L, 1, "value is destroyed");
  if (u->s->dead) luaL_argerror(L, 1, "value context is destroyed");
  return u;
}
static int val_get(lua_State *L) { Value *u = value_arg(L); return get(L, u->ctx, u->v); }
static int val_set(lua_State *L) { Value *u = value_arg(L); return set(L, u->ctx, u->v, 0); }
static int val_set_json(lua_State *L) { Value *u = value_arg(L); return set(L, u->ctx, u->v, 1); }
static int val_gc(lua_State *L) {
  Value *u = luaL_checkudata(L, 1, VALUE);
  if (u->ctx) { JSValueUnprotect(u->ctx, u->v); drop(u->s); }
  u->ctx = NULL;
  return 0;
}
static int val_release(lua_State *L) { return val_gc(L); }               /* seen: no result, twice is fine */
static int val_pointer(lua_State *L) { lua_pushlightuserdata(L, (void *)(uintptr_t)value_arg(L)->v); return 1; }
static int val_text(lua_State *L) {
  Value *u = luaL_checkudata(L, 1, VALUE);
  Val error = NULL;
  if (!u->ctx || u->s->dead) { lua_pushliteral(L, "[jscore value: destroyed]"); return 1; }
  Str s = JSValueToStringCopy(u->ctx, u->v, &error);
  if (error || !s) { if (error) push_error(L, u->ctx, error); else lua_pushliteral(L, "{}"); lua_pushfstring(L, "[jscore error: %s]", lua_tostring(L, -1)); return 1; }
  push_string(L, s);
  return 1;
}
static int val_type(lua_State *L) {
  static const char *const names[] = {"undefined", "null", "boolean", "number", "string"};
  Value *u = value_arg(L);
  int t = JSValueGetType(u->ctx, u->v);
  lua_pushstring(L, t >= 0 && t < 5 ? names[t] : "object");
  return 1;
}
static int is(lua_State *L, int type) { Value *u = value_arg(L); lua_pushboolean(L, JSValueGetType(u->ctx, u->v) == type); return 1; }
static int val_is_undefined(lua_State *L) { return is(L, 0); }
static int val_is_null(lua_State *L) { return is(L, 1); }
static int val_is_boolean(lua_State *L) { return is(L, 2); }
static int val_is_number(lua_State *L) { return is(L, 3); }
static int val_is_string(lua_State *L) { return is(L, 4); }
static int val_is_object(lua_State *L) { return is(L, 5); }
static int val_is_array(lua_State *L) { Value *u = value_arg(L); lua_pushboolean(L, JSValueIsArray(u->ctx, u->v)); return 1; }
static int val_is_date(lua_State *L) { Value *u = value_arg(L); lua_pushboolean(L, JSValueIsDate(u->ctx, u->v)); return 1; }
static int val_to_bool(lua_State *L) { Value *u = value_arg(L); lua_pushboolean(L, JSValueToBoolean(u->ctx, u->v)); return 1; }
static int val_to_number(lua_State *L) {
  Value *u = value_arg(L);
  Val error = NULL;
  double d = JSValueToNumber(u->ctx, u->v, &error);
  if (error) return failure(L, u->ctx, error);
  lua_pushnumber(L, d);
  return 1;
}
static int val_to_string(lua_State *L) {
  Value *u = value_arg(L);
  Val error = NULL;
  Str s = JSValueToStringCopy(u->ctx, u->v, &error);
  if (error || !s) { if (s) JSStringRelease(s); if (error) return failure(L, u->ctx, error); lua_pushnil(L); return 1; }
  push_string(L, s);
  return 1;
}
static int val_to_json(lua_State *L) {                                   /* JSON.stringify: nil alone for undefined and functions */
  Value *u = value_arg(L);
  Val error = NULL;
  Str s = JSValueCreateJSONString(u->ctx, u->v, 0, &error);
  if (error) { if (s) JSStringRelease(s); return failure(L, u->ctx, error); }
  if (!s) { lua_pushnil(L); return 1; }
  push_string(L, s);
  return 1;
}
/* By value, as the original's to_object: numbers are floats, undefined and null are jscore.null, a date is "Date<|:|>" and its ISO text, lists count from 1, an object is a table of its own
   properties without the undefined ones (a function or a regular expression: an empty table). Seen: 49 levels below the first table, the 50th is empty; that also ends a structure that
   contains itself (its tables are not the same table). */
static void plain(lua_State *L, Ctx ctx, Val v, int depth) {
  luaL_checkstack(L, 10, "structure nested too deeply");
  switch (JSValueGetType(ctx, v)) {
    case 0: case 1: lua_pushlightuserdata(L, NULL); return;
    case 2: lua_pushboolean(L, JSValueToBoolean(ctx, v)); return;
    case 3: lua_pushnumber(L, JSValueToNumber(ctx, v, NULL)); return;
    case 4: push_string(L, JSValueToStringCopy(ctx, v, NULL)); return;
    case 5: break;
    default: lua_newtable(L); return;
  }
  Obj o = (Obj)(uintptr_t)v;
  if (JSValueIsDate(ctx, v)) {
    Val f = property(ctx, o, "toISOString", NULL), error = NULL, r = f && JSValueGetType(ctx, f) == 5 ? JSObjectCallAsFunction(ctx, (Obj)(uintptr_t)f, o, 0, NULL, &error) : NULL;
    Str s = r && !error ? JSValueToStringCopy(ctx, r, NULL) : NULL;
    lua_pushliteral(L, "Date<|:|>");
    if (s) { push_string(L, s); lua_concat(L, 2); }
    return;
  }
  lua_newtable(L);
  if (depth >= 49) return;
  moc_lua_poll(L);                                                       /* an object that is in many places is copied to each */
  if (JSValueIsArray(ctx, v)) {
    Val length = property(ctx, o, "length", NULL);
    double n = length ? JSValueToNumber(ctx, length, NULL) : 0;
    for (unsigned i = 0; (double)i < n && i < 0x7ffffffe; i++) { Val e = JSObjectGetPropertyAtIndex(ctx, o, i, NULL); plain(L, ctx, e ? e : JSValueMakeUndefined(ctx), depth + 1); lua_rawseti(L, -2, (lua_Integer)i + 1); }
    return;
  }
  void *names = JSObjectCopyPropertyNames(ctx, o);
  for (size_t i = 0, n = JSPropertyNameArrayGetCount(names); i < n; i++) {
    Str s = JSPropertyNameArrayGetNameAtIndex(names, i);
    Val e = JSObjectGetProperty(ctx, o, s, NULL);
    if (!e || JSValueGetType(ctx, e) == 0) continue;
    size_t m = JSStringGetMaximumUTF8CStringSize(s);
    char *p = lua_newuserdatauv(L, m ? m : 1, 0);
    m = JSStringGetUTF8CString(s, p, m);
    lua_pushlstring(L, p, m ? m - 1 : 0); lua_remove(L, -2);
    plain(L, ctx, e, depth + 1);
    lua_rawset(L, -3);
  }
  JSPropertyNameArrayRelease(names);
}
static int val_to_object(lua_State *L) { Value *u = value_arg(L); lua_settop(L, 1); plain(L, u->ctx, u->v, 0); return 1; }

static int refused(lua_State *L, Value *u, const char *what) {           /* an object: the JSON of a TypeError; anything else: the bare text. Both seen. */
  lua_pushnil(L);
  if (JSValueGetType(u->ctx, u->v) == 5) lua_pushfstring(L, "{\"message\":\"%s\",\"name\":\"TypeError\"}", what); else lua_pushstring(L, what);
  return 2;
}
static int val_call(lua_State *L) {                                      /* this: the global object */
  Value *u = value_arg(L);
  Outgoing o = {.ctx = u->ctx, .function = (Obj)(uintptr_t)u->v};
  o.args = arguments(L, u->ctx, 2, &o.count);
  if (JSValueGetType(u->ctx, u->v) != 5 || !JSObjectIsFunction(u->ctx, o.function)) { for (size_t i = 0; i < o.count; i++) JSValueUnprotect(u->ctx, o.args[i]); return refused(L, u, "value is not callable"); }
  return run(L, &o);
}
static int val_call_as(lua_State *L) {
  Value *u = value_arg(L);
  Val error = NULL, self;
  if (lua_isnone(L, 2)) return luaL_argerror(L, 2, "this value required");
  self = argument(L, u->ctx, 2);
  Outgoing o = {.ctx = u->ctx, .function = (Obj)(uintptr_t)u->v, .self = JSValueGetType(u->ctx, self) > 1 ? JSValueToObject(u->ctx, self, &error) : NULL};
  if (error) return failure(L, u->ctx, error);
  if (o.self) JSValueProtect(u->ctx, o.self);
  o.args = arguments(L, u->ctx, 3, &o.count);
  int n;
  if (JSValueGetType(u->ctx, u->v) != 5 || !JSObjectIsFunction(u->ctx, o.function)) { for (size_t i = 0; i < o.count; i++) JSValueUnprotect(u->ctx, o.args[i]); n = refused(L, u, "value is not callable"); }
  else n = run(L, &o);
  if (o.self) JSValueUnprotect(u->ctx, o.self);
  return n;
}
static int val_new(lua_State *L) {
  Value *u = value_arg(L);
  Outgoing o = {.ctx = u->ctx, .function = (Obj)(uintptr_t)u->v, .construct = 1};
  o.args = arguments(L, u->ctx, 2, &o.count);
  if (JSValueGetType(u->ctx, u->v) != 5 || !JSObjectIsConstructor(u->ctx, o.function)) { for (size_t i = 0; i < o.count; i++) JSValueUnprotect(u->ctx, o.args[i]); return refused(L, u, "value is not constructable"); }
  return run(L, &o);
}
static int val_invoke(lua_State *L) {                                    /* this: the value */
  Value *u = value_arg(L);
  const char *name = luaL_checkstring(L, 2);
  int n = 0;
  Obj self = target(L, u->ctx, u->v, &n);
  if (!self) return n;
  Val error = NULL, f = property(u->ctx, self, name, &error);
  if (error) return failure(L, u->ctx, error);
  if (!f || JSValueGetType(u->ctx, f) != 5 || !JSObjectIsFunction(u->ctx, (Obj)(uintptr_t)f)) { lua_pushnil(L); lua_pushfstring(L, "method '%s' not found", name); return 2; }
  JSValueProtect(u->ctx, f); JSValueProtect(u->ctx, self);
  Outgoing o = {.ctx = u->ctx, .function = (Obj)(uintptr_t)f, .self = self};
  o.args = arguments(L, u->ctx, 3, &o.count);
  n = run(L, &o);
  JSValueUnprotect(u->ctx, f); JSValueUnprotect(u->ctx, self);
  return n;
}

/* A new context object is on top, its JavaScript context is made here. Then the modules of jscore.preload. */
static void create(lua_State *L) {
  Context *c = lua_touserdata(L, -1);
  Shared *s = calloc(1, sizeof *s);
  if (!s) luaL_error(L, "not enough memory");
  s->ctx = JSGlobalContextCreateInGroup(NULL, NULL);
  if (!s->ctx) { free(s); luaL_error(L, "cannot create a JavaScript context"); }
  s->refs = 1;
  c->s = s; c->ctx = s->ctx;
  if (limit) limit(JSContextGetGroup(s->ctx), 0.1, ends, NULL);
  Str name = text("__moc_shared"), code = text(modules);
  JSObjectSetProperty(s->ctx, JSContextGetGlobalObject(s->ctx), name, JSObjectMake(s->ctx, box_class, s), 2 | 4 | 8, NULL);      /* read only, not listed, not deletable */
  JSEvaluateScript(s->ctx, code, NULL, NULL, 1, NULL);
  JSStringRelease(name); JSStringRelease(code);
  s->due = HUGE_VAL; s->next = all; all = s; moc_jscore_contexts++;
  size_t size = 0;
  const char *boot = moc_jsnode_source("boot", &size);                   /* the runtime: (function (host, wake) { ... return step }) */
  if (boot) {
    Val error = NULL, f, args[2];
    code = text(boot); name = text("node:internal/boot");
    f = JSEvaluateScript(s->ctx, code, NULL, name, 1, &error);
    JSStringRelease(name); JSStringRelease(code);
    if (f && !error && JSValueGetType(s->ctx, f) == 5) {
      JSValueProtect(s->ctx, f);
      args[0] = moc_jsnode_host(s->ctx); JSValueProtect(s->ctx, args[0]);
      args[1] = JSObjectMake(s->ctx, wake_class, s);
      Val step = JSObjectCallAsFunction(s->ctx, (Obj)(uintptr_t)f, NULL, 2, args, &error);
      JSValueUnprotect(s->ctx, args[0]); JSValueUnprotect(s->ctx, f);
      if (step && !error && JSValueGetType(s->ctx, step) == 5) { s->step = (Obj)(uintptr_t)step; JSValueProtect(s->ctx, step); }      /* released with the context */
      Val report = s->step && on_unhandled ? property(s->ctx, s->step, "unhandled", NULL) : NULL;
      if (report && JSValueGetType(s->ctx, report) == 5) on_unhandled(s->ctx, (Obj)(uintptr_t)report, NULL);
    }
    if (error) { push_error(L, s->ctx, error); luaL_error(L, "jscore: the runtime did not start: %s", lua_tostring(L, -1)); }
  }
  int top = lua_gettop(L);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_preload) == LUA_TTABLE) {
    for (lua_Integer i = 1; lua_rawgeti(L, top + 1, i) == LUA_TSTRING; i += 2) {
      lua_rawgeti(L, top + 1, i + 1);
      define(L, c, lua_tostring(L, -2), 0);                              /* a module that does not parse is not there */
      lua_settop(L, top + 1);
    }
  }
  lua_settop(L, top);
}
static int l_context(lua_State *L) {
  Context *c = lua_newuserdatauv(L, sizeof *c, 0);
  *c = (Context){NULL, NULL, 0};
  luaL_setmetatable(L, CTX);
  create(L);
  return 1;
}
static int l_shared(lua_State *L) {                                      /* one context per script; every call gives a new object for it, as the original does */
  lua_settop(L, 0);
  Context *owner = lua_rawgetp(L, LUA_REGISTRYINDEX, &k_shared) == LUA_TUSERDATA ? lua_touserdata(L, 1) : NULL;
  if (!owner || !owner->ctx || owner->s->dead) {
    lua_settop(L, 0);
    l_context(L);
    lua_pushvalue(L, 1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_shared);
    owner = lua_touserdata(L, 1);
  }
  Context *c = lua_newuserdatauv(L, sizeof *c, 0);
  *c = (Context){NULL, NULL, 0};
  luaL_setmetatable(L, CTX);
  c->s = owner->s; c->ctx = owner->ctx; c->shared = 1; c->s->refs++;
  return 1;
}
static int l_preload(lua_State *L) {                                     /* seen: (name, code) -> true; the module is there in contexts made afterwards */
  luaL_checkstring(L, 1); luaL_checkstring(L, 2);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_preload) != LUA_TTABLE) { lua_newtable(L); lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_preload); }
  lua_Integer n = (lua_Integer)lua_rawlen(L, -1);
  lua_pushvalue(L, 1); lua_rawseti(L, -2, n + 1);
  lua_pushvalue(L, 2); lua_rawseti(L, -2, n + 2);
  lua_pushboolean(L, 1);
  return 1;
}
static int l_is_context(lua_State *L) { lua_pushboolean(L, luaL_testudata(L, 1, CTX) != NULL); return 1; }
static int l_is_value(lua_State *L) { lua_pushboolean(L, luaL_testudata(L, 1, VALUE) != NULL); return 1; }

static void class_new(lua_State *L, const char *name, const luaL_Reg *meta, const luaL_Reg *methods) {
  if (luaL_newmetatable(L, name)) { luaL_setfuncs(L, meta, 0); lua_newtable(L); luaL_setfuncs(L, methods, 0); lua_setfield(L, -2, "__index"); }
  lua_pop(L, 1);
}
int moc_jscore_open(lua_State *L) {
  static const luaL_Reg fns[] = {{"context", l_context}, {"shared_context", l_shared}, {"is_context", l_is_context}, {"is_value", l_is_value}, {"preload", l_preload}, {NULL, NULL}};
  static const luaL_Reg ctx_meta[] = {{"__gc", ctx_gc}, {"__tostring", ctx_text}, {NULL, NULL}};
  static const luaL_Reg ctx_methods[] = {{"eval", l_eval}, {"get", ctx_get}, {"set", ctx_set}, {"set_json", ctx_set_json}, {"value", ctx_value}, {"global", ctx_global}, {"check_syntax", l_check_syntax}, {"dofile", l_dofile},
    {"dofile_async", l_dofile_async}, {"eval_async", l_eval_async}, {"preload", l_ctx_preload}, {"pump", l_pump}, {"pump_async", l_pump}, {"remote_inspection_enabled", l_inspection},
    {"pointer", ctx_pointer}, {"release", ctx_release}, {NULL, NULL}};
  static const luaL_Reg val_meta[] = {{"__gc", val_gc}, {"__tostring", val_text}, {NULL, NULL}};
  static const luaL_Reg val_methods[] = {{"get", val_get}, {"set", val_set}, {"set_json", val_set_json}, {"call", val_call}, {"call_as", val_call_as}, {"invoke", val_invoke}, {"new", val_new}, {"type", val_type},
    {"is_array", val_is_array}, {"is_boolean", val_is_boolean}, {"is_date", val_is_date}, {"is_null", val_is_null}, {"is_number", val_is_number}, {"is_object", val_is_object}, {"is_string", val_is_string},
    {"is_undefined", val_is_undefined}, {"to_bool", val_to_bool}, {"to_boolean", val_to_bool}, {"tobool", val_to_bool}, {"toboolean", val_to_bool}, {"to_json", val_to_json}, {"tojson", val_to_json},
    {"to_number", val_to_number}, {"tonumber", val_to_number}, {"to_object", val_to_object}, {"toobject", val_to_object}, {"to_string", val_to_string}, {"tostring", val_to_string},
    {"pointer", val_pointer}, {"release", val_release}, {NULL, NULL}};
  if (!lua_class) {
#if defined(__APPLE__)
    void *h = dlopen("/System/Library/Frameworks/JavaScriptCore.framework/JavaScriptCore", RTLD_LAZY);
#else
    void *h = dlopen("libjavascriptcoregtk-4.0.so.18", RTLD_LAZY);
#endif
    if (!h) return luaL_error(L, "jscore: JavaScriptCore is not available");
#define LOAD(ret, name, args) if (!(name = (ret (*) args)(uintptr_t)dlsym(h, #name))) return luaL_error(L, "jscore: %s is missing", #name);
    MOC_JSC_FUNCTIONS(LOAD)
    *(void **)&on_unhandled = dlsym(h, "JSGlobalContextSetUnhandledRejectionCallback");
    *(void **)&JSObjectGetTypedArrayBytesPtr = dlsym(h, "JSObjectGetTypedArrayBytesPtr");
    *(void **)&JSObjectGetTypedArrayByteLength = dlsym(h, "JSObjectGetTypedArrayByteLength");
    *(void **)&JSObjectGetTypedArrayByteOffset = dlsym(h, "JSObjectGetTypedArrayByteOffset");
    *(void **)&limit = dlsym(h, "JSContextGroupSetExecutionTimeLimit");
    ClassDef def = {.name = "LuaFunction", .finalize = function_gone, .call = incoming};
    lua_class = JSClassCreate(&def);
    ClassDef box = {.name = "Box"};
    box_class = JSClassCreate(&box);
    ClassDef wk = {.name = "Wake", .call = wake};
    wake_class = JSClassCreate(&wk);
  }
  class_new(L, CTX, ctx_meta, ctx_methods); class_new(L, VALUE, val_meta, val_methods);
  luaL_newlib(L, fns);
  lua_pushlightuserdata(L, NULL); lua_setfield(L, -2, "null");
  return 1;
}
