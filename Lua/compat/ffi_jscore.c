/* require 'jscore': JavaScript through JavaScriptCore, which is loaded at the first use. The original's module has context, shared_context, is_context, is_value, null and preload; how its objects behave is not
   documented, so what follows is ours:
     c = jscore.context()        c:eval(code [, name]) -> value, or nil and the error      c:get(name)  c:set(name, value)      c.name  c.name = value
     objects and functions       v.key  v[index]  v.key = value  v(...)  v:method(...)      get  set  call(this, ...)  totable()  keys()  type()  tostring(v)
     undefined <-> nil, null <-> jscore.null, booleans, numbers, text and tables by value, a Lua function becomes a JavaScript function (its error becomes an exception there)
     jscore.shared_context()     one context per script      jscore.preload(code)      runs in every context made later */
#include "ffi_lock.h"
#include <dlfcn.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct OpaqueContext *Ctx;
typedef const struct OpaqueValue *Val;
typedef struct OpaqueValue *Obj;
typedef struct OpaqueString *Str;
typedef Val (*CallFn)(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception);
typedef struct { int version; unsigned attributes; const char *name; void *parent; const void *values, *functions; void (*initialize)(Ctx, Obj); void (*finalize)(Obj); void *has, *get, *set, *del, *names; CallFn call; void *construct, *instance, *convert; } ClassDef;      /* JSClassDefinition */
#define FUNCTIONS(X) \
  X(Ctx, JSGlobalContextCreateInGroup, (void *group, void *cls)) X(Ctx, JSGlobalContextRetain, (Ctx)) X(void, JSGlobalContextRelease, (Ctx)) X(void *, JSContextGetGroup, (Ctx)) X(Obj, JSContextGetGlobalObject, (Ctx)) \
  X(Str, JSStringCreateWithUTF8CString, (const char *)) X(void, JSStringRelease, (Str)) X(size_t, JSStringGetMaximumUTF8CStringSize, (Str)) X(size_t, JSStringGetUTF8CString, (Str, char *, size_t)) \
  X(Val, JSEvaluateScript, (Ctx, Str, Obj, Str, int, Val *)) X(int, JSValueGetType, (Ctx, Val)) X(Val, JSValueMakeNumber, (Ctx, double)) X(Val, JSValueMakeBoolean, (Ctx, _Bool)) X(Val, JSValueMakeString, (Ctx, Str)) \
  X(Val, JSValueMakeNull, (Ctx)) X(Val, JSValueMakeUndefined, (Ctx)) X(double, JSValueToNumber, (Ctx, Val, Val *)) X(_Bool, JSValueToBoolean, (Ctx, Val)) X(Str, JSValueToStringCopy, (Ctx, Val, Val *)) \
  X(void, JSValueProtect, (Ctx, Val)) X(void, JSValueUnprotect, (Ctx, Val)) X(_Bool, JSValueIsArray, (Ctx, Val)) X(_Bool, JSValueIsStrictEqual, (Ctx, Val, Val)) \
  X(Val, JSObjectGetProperty, (Ctx, Obj, Str, Val *)) X(void, JSObjectSetProperty, (Ctx, Obj, Str, Val, unsigned, Val *)) X(Val, JSObjectGetPropertyAtIndex, (Ctx, Obj, unsigned, Val *)) X(void, JSObjectSetPropertyAtIndex, (Ctx, Obj, unsigned, Val, Val *)) \
  X(Val, JSObjectCallAsFunction, (Ctx, Obj, Obj, size_t, const Val *, Val *)) X(_Bool, JSObjectIsFunction, (Ctx, Obj)) X(Obj, JSObjectMakeArray, (Ctx, size_t, const Val *, Val *)) X(Obj, JSObjectMake, (Ctx, void *, void *)) \
  X(void *, JSClassCreate, (const ClassDef *)) X(void *, JSObjectGetPrivate, (Obj)) X(void *, JSObjectCopyPropertyNames, (Ctx, Obj)) X(size_t, JSPropertyNameArrayGetCount, (void *)) X(Str, JSPropertyNameArrayGetNameAtIndex, (void *, size_t)) X(void, JSPropertyNameArrayRelease, (void *))
#define DECLARE(ret, name, args) static ret (*name) args;
FUNCTIONS(DECLARE)
static void (*limit)(void *group, double seconds, _Bool (*ends)(Ctx, void *), void *arg);      /* JSContextGroupSetExecutionTimeLimit: exported, not in the public header */
static void *lua_class;
extern int moc_host_should_stop(void);
extern void moc_lua_poll(lua_State *L);
int moc_jscore_open(lua_State *L);

#define CTX "jscore context"
#define VALUE "jscore value"
typedef struct { Ctx ctx; } Context;
typedef struct { Ctx ctx; Val v, holder; } Value;                        /* holder: the object a function was read from */
static const char k_shared = 0, k_preload = 0;

static void push_string(lua_State *L, Str s) {
  size_t n = s ? JSStringGetMaximumUTF8CStringSize(s) : 0;
  if (!n) { lua_pushliteral(L, ""); return; }
  luaL_Buffer b;
  char *p = luaL_buffinitsize(L, &b, n);
  n = JSStringGetUTF8CString(s, p, n);
  luaL_pushresultsize(&b, n ? n - 1 : 0);
  JSStringRelease(s);
}
static void push(lua_State *L, Ctx ctx, Val v, Val holder) {
  switch (v ? JSValueGetType(ctx, v) : 0) {
    case 0: lua_pushnil(L); break;
    case 1: lua_pushlightuserdata(L, NULL); break;
    case 2: lua_pushboolean(L, JSValueToBoolean(ctx, v)); break;
    case 3: { double d = JSValueToNumber(ctx, v, NULL); lua_Integer i; if (lua_numbertointeger(d, &i) && (double)i == d) lua_pushinteger(L, i); else lua_pushnumber(L, d); break; }
    case 4: push_string(L, JSValueToStringCopy(ctx, v, NULL)); break;
    default: {
      Value *u = lua_newuserdatauv(L, sizeof *u, 0);
      *u = (Value){JSGlobalContextRetain(ctx), v, holder};
      JSValueProtect(ctx, v); if (holder) JSValueProtect(ctx, holder);
      luaL_setmetatable(L, VALUE);
    }
  }
}
static int failure(lua_State *L, Ctx ctx, Val exception) { lua_pushnil(L); push_string(L, JSValueToStringCopy(ctx, exception, NULL)); return 2; }

typedef struct { unsigned script; int ref; } Function;                   /* stays allocated: JavaScript may keep the function */
/* Raises what from_lua would raise, before anything of JavaScript exists that the error would leave behind. */
static void convertible(lua_State *L, int i, int depth) {
  int t = lua_type(L, i);
  if (depth > 64) luaL_error(L, "table nested too deeply");
  if ((t == LUA_TLIGHTUSERDATA && lua_touserdata(L, i)) || t == LUA_TTHREAD || (t == LUA_TUSERDATA && !luaL_testudata(L, i, VALUE))) luaL_error(L, "a %s has no JavaScript counterpart", luaL_typename(L, i));
  if (t != LUA_TTABLE) return;
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  lua_Unsigned n = lua_rawlen(L, i);
  for (lua_Unsigned k = 1; k <= n; k++) { lua_rawgeti(L, i, (lua_Integer)k); convertible(L, -1, depth + 1); lua_pop(L, 1); }
  if (!n) for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) convertible(L, -1, depth + 1);
}
static Val from_lua(lua_State *L, Ctx ctx, int i, int depth) {
  if (depth > 64) luaL_error(L, "table nested too deeply");
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  switch (lua_type(L, i)) {
    case LUA_TBOOLEAN: return JSValueMakeBoolean(ctx, lua_toboolean(L, i));
    case LUA_TNUMBER: return JSValueMakeNumber(ctx, lua_tonumber(L, i));
    case LUA_TSTRING: { Str s = JSStringCreateWithUTF8CString(lua_tostring(L, i)); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
    case LUA_TLIGHTUSERDATA: if (!lua_touserdata(L, i)) return JSValueMakeNull(ctx); break;
    case LUA_TNIL: case LUA_TNONE: return JSValueMakeUndefined(ctx);
    case LUA_TUSERDATA: { Value *u = luaL_testudata(L, i, VALUE); if (u) return u->v; break; }
    case LUA_TFUNCTION: {
      moc_lock_start(L);
      Function *f = malloc(sizeof *f);
      if (!f) luaL_error(L, "not enough memory");
      lua_pushvalue(L, i);
      *f = (Function){moc_script_generation(), luaL_ref(L, LUA_REGISTRYINDEX)};
      return JSObjectMake(ctx, lua_class, f);
    }
    case LUA_TTABLE: {
      lua_Unsigned n = lua_rawlen(L, i);
      Obj o = n ? JSObjectMakeArray(ctx, 0, NULL, NULL) : JSObjectMake(ctx, NULL, NULL);
      JSValueProtect(ctx, o);                                            /* only this pointer knows it; an error below leaks it */
      for (lua_Unsigned k = 1; k <= n; k++) { lua_rawgeti(L, i, (lua_Integer)k); JSObjectSetPropertyAtIndex(ctx, o, (unsigned)k - 1, from_lua(L, ctx, -1, depth + 1), NULL); lua_pop(L, 1); }
      if (!n) for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) {
        lua_pushvalue(L, -2);
        Str s = JSStringCreateWithUTF8CString(luaL_tolstring(L, -1, NULL));
        lua_pop(L, 2);
        JSObjectSetProperty(ctx, o, s, from_lua(L, ctx, -1, depth + 1), 0, NULL);
        JSStringRelease(s);
      }
      JSValueUnprotect(ctx, o);
      return o;
    }
  }
  luaL_error(L, "a %s has no JavaScript counterpart", luaL_typename(L, i));
  return NULL;
}

/* JavaScript calls Lua. */
typedef struct { Function *f; Ctx ctx; size_t count; const Val *args; Val result, error; } Incoming;
static int incoming_convert(lua_State *L) { Incoming *in = lua_touserdata(L, 1); convertible(L, 2, 0); in->result = from_lua(L, in->ctx, 2, 0); return 0; }
static int incoming_run(lua_State *L) {
  Incoming *in = lua_touserdata(L, 1);
  luaL_checkstack(L, (int)in->count + 8, "too many arguments");
  lua_rawgeti(L, LUA_REGISTRYINDEX, in->f->ref);
  for (size_t i = 0; i < in->count; i++) push(L, in->ctx, in->args[i], NULL);
  int rc = lua_pcall(L, (int)in->count, 1, 0);
  if (!rc) { lua_pushcfunction(L, incoming_convert); lua_pushlightuserdata(L, in); lua_pushvalue(L, -3); rc = lua_pcall(L, 2, 0, 0); }
  if (rc) { Str s = JSStringCreateWithUTF8CString(luaL_tolstring(L, -1, NULL)); in->error = JSValueMakeString(in->ctx, s); JSStringRelease(s); }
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
typedef struct { Ctx ctx; Str code, name; Obj function, self; size_t count; Val *args, result, error; } Outgoing;
static void outgoing(void *p) {
  Outgoing *o = p;
  o->result = o->code ? JSEvaluateScript(o->ctx, o->code, NULL, o->name, 1, &o->error) : JSObjectCallAsFunction(o->ctx, o->function, o->self, o->count, o->args, &o->error);
}
static _Bool ends(Ctx ctx, void *arg) {                                  /* asked once per limit: "go on" needs a new one */
  (void)arg;
  if (moc_host_should_stop() || moc_lock_ending()) return 1;
  limit(JSContextGetGroup(ctx), 0.1, ends, NULL);
  return 0;
}
static int run(lua_State *L, Outgoing *o) {
  moc_unlocked(L, outgoing, o);
  if (o->code) { JSStringRelease(o->code); if (o->name) JSStringRelease(o->name); }
  moc_lua_poll(L);
  if (o->error) return failure(L, o->ctx, o->error);
  push(L, o->ctx, o->result, NULL);
  return 1;
}
static Context *context_arg(lua_State *L) { return luaL_checkudata(L, 1, CTX); }
static int l_eval(lua_State *L) {
  Context *c = context_arg(L);
  const char *code = luaL_checkstring(L, 2), *name = luaL_optstring(L, 3, NULL);
  Outgoing o = {.ctx = c->ctx, .code = JSStringCreateWithUTF8CString(code), .name = name ? JSStringCreateWithUTF8CString(name) : NULL};
  return run(L, &o);
}
/* Property of an object: key is text, or an integer (lists count from 0, as in JavaScript). */
static int read(lua_State *L, Ctx ctx, Obj o, int key) {
  Val error = NULL, v;
  if (lua_isinteger(L, key)) v = JSObjectGetPropertyAtIndex(ctx, o, (unsigned)lua_tointeger(L, key), &error);
  else { Str s = JSStringCreateWithUTF8CString(luaL_checkstring(L, key)); v = JSObjectGetProperty(ctx, o, s, &error); JSStringRelease(s); }
  if (error) return failure(L, ctx, error);
  push(L, ctx, v, v && JSValueGetType(ctx, v) == 5 && JSObjectIsFunction(ctx, (Obj)(uintptr_t)v) ? (Val)o : NULL);
  return 1;
}
static int write(lua_State *L, Ctx ctx, Obj o, int key, int value) {
  if (!lua_isinteger(L, key)) luaL_checkstring(L, key);
  convertible(L, value, 0);
  Val error = NULL, v = from_lua(L, ctx, value, 0);
  if (lua_isinteger(L, key)) JSObjectSetPropertyAtIndex(ctx, o, (unsigned)lua_tointeger(L, key), v, &error);
  else { const char *k = luaL_checkstring(L, key); Str s = JSStringCreateWithUTF8CString(k); JSObjectSetProperty(ctx, o, s, v, 0, &error); JSStringRelease(s); }
  if (error) { failure(L, ctx, error); return lua_error(L); }
  return 0;
}
static int method(lua_State *L) { return luaL_getmetafield(L, 1, "methods") && (lua_pushvalue(L, 2), lua_rawget(L, -2)) != LUA_TNIL; }      /* our methods come first; get() reads a property of the same name */
static int ctx_get(lua_State *L) { Context *c = context_arg(L); return read(L, c->ctx, JSContextGetGlobalObject(c->ctx), 2); }
static int ctx_set(lua_State *L) { Context *c = context_arg(L); return write(L, c->ctx, JSContextGetGlobalObject(c->ctx), 2, 3); }
static int ctx_index(lua_State *L) { return method(L) ? 1 : ctx_get(L); }
static int ctx_gc(lua_State *L) { Context *c = context_arg(L); if (c->ctx) JSGlobalContextRelease(c->ctx); c->ctx = NULL; return 0; }
static int ctx_text(lua_State *L) { lua_pushfstring(L, "jscore context: %p", (void *)context_arg(L)->ctx); return 1; }

static Value *value_arg(lua_State *L) { return luaL_checkudata(L, 1, VALUE); }
static Obj object(Value *u) { return (Obj)(uintptr_t)u->v; }
static int val_get(lua_State *L) { Value *u = value_arg(L); return read(L, u->ctx, object(u), 2); }
static int val_set(lua_State *L) { Value *u = value_arg(L); return write(L, u->ctx, object(u), 2, 3); }
static int val_index(lua_State *L) { return method(L) ? 1 : val_get(L); }
static int val_gc(lua_State *L) {
  Value *u = value_arg(L);
  if (u->ctx) { JSValueUnprotect(u->ctx, u->v); if (u->holder) JSValueUnprotect(u->ctx, u->holder); JSGlobalContextRelease(u->ctx); }
  u->ctx = NULL;
  return 0;
}
static int val_text(lua_State *L) { Value *u = value_arg(L); push_string(L, JSValueToStringCopy(u->ctx, u->v, NULL)); return 1; }
static int val_type(lua_State *L) { Value *u = value_arg(L); lua_pushstring(L, JSObjectIsFunction(u->ctx, object(u)) ? "function" : JSValueIsArray(u->ctx, u->v) ? "array" : "object"); return 1; }
static int val_eq(lua_State *L) { Value *a = luaL_testudata(L, 1, VALUE), *b = luaL_testudata(L, 2, VALUE); lua_pushboolean(L, a && b && JSValueIsStrictEqual(a->ctx, a->v, b->v)); return 1; }
static int invoke(lua_State *L, Obj self, int first) {
  Value *u = value_arg(L);
  int n = lua_gettop(L) - first + 1;
  if (!JSObjectIsFunction(u->ctx, object(u))) return luaL_error(L, "attempt to call a JavaScript object that is not a function");
  if (n < 0) n = 0;
  Val *args = lua_newuserdatauv(L, (size_t)(n + 1) * sizeof *args, 0);
  for (int i = 0; i < n; i++) convertible(L, first + i, 0);
  for (int i = 0; i < n; i++) { args[i] = from_lua(L, u->ctx, first + i, 0); JSValueProtect(u->ctx, args[i]); }      /* the collector does not see this memory */
  Outgoing o = {.ctx = u->ctx, .function = object(u), .self = self, .count = (size_t)n, .args = args};
  moc_unlocked(L, outgoing, &o);
  for (int i = 0; i < n; i++) JSValueUnprotect(u->ctx, args[i]);
  moc_lua_poll(L);
  if (o.error) return failure(L, o.ctx, o.error);
  push(L, o.ctx, o.result, NULL);
  return 1;
}
static int val_call(lua_State *L) {                                      /* v(...); obj:method(...) passes the object it was read from: that is `this` */
  Value *u = value_arg(L), *a = luaL_testudata(L, 2, VALUE);
  int bound = a && u->holder && JSValueIsStrictEqual(u->ctx, a->v, u->holder);
  if (!bound && u->holder && luaL_testudata(L, 2, CTX)) bound = 1;
  return invoke(L, bound ? (Obj)(uintptr_t)u->holder : NULL, bound ? 3 : 2);
}
static int val_call_with(lua_State *L) { Value *a = luaL_testudata(L, 2, VALUE); return invoke(L, a ? object(a) : NULL, 3); }
static int keys(lua_State *L, Value *u) {
  void *names = JSObjectCopyPropertyNames(u->ctx, object(u));
  size_t n = JSPropertyNameArrayGetCount(names);
  lua_createtable(L, (int)n, 0);
  for (size_t i = 0; i < n; i++) {
    Str s = JSPropertyNameArrayGetNameAtIndex(names, i);
    size_t m = JSStringGetMaximumUTF8CStringSize(s);
    char *p = lua_newuserdatauv(L, m, 0);
    lua_pushlstring(L, p, (m = JSStringGetUTF8CString(s, p, m)) ? m - 1 : 0);
    lua_rawseti(L, -3, (lua_Integer)i + 1); lua_pop(L, 1);
  }
  JSPropertyNameArrayRelease(names);
  return 1;
}
static int val_keys(lua_State *L) { return keys(L, value_arg(L)); }
static void expand(lua_State *L, int depth) {                            /* value on top -> table, if it is a list or a plain object */
  Value *u = luaL_testudata(L, -1, VALUE);
  if (!u || depth > 32 || JSObjectIsFunction(u->ctx, object(u))) return;
  luaL_checkstack(L, 8, NULL);
  int list = JSValueIsArray(u->ctx, u->v), at = lua_gettop(L);
  keys(L, u); lua_newtable(L);
  for (lua_Integer i = 1, n = (lua_Integer)lua_rawlen(L, at + 1); i <= n; i++) {
    lua_rawgeti(L, at + 1, i);
    Str s = JSStringCreateWithUTF8CString(lua_tostring(L, -1));
    push(L, u->ctx, JSObjectGetProperty(u->ctx, object(u), s, NULL), NULL);
    JSStringRelease(s);
    expand(L, depth + 1);
    if (list) { lua_Integer k = (lua_Integer)strtoll(lua_tostring(L, -2), NULL, 10); lua_rawseti(L, at + 2, k + 1); lua_pop(L, 1); } else lua_rawset(L, at + 2);
  }
  lua_replace(L, at); lua_settop(L, at);
}
static int val_table(lua_State *L) { value_arg(L); lua_settop(L, 1); expand(L, 0); return 1; }

static int l_context(lua_State *L) {
  Context *c = lua_newuserdatauv(L, sizeof *c, 0);
  c->ctx = NULL;
  luaL_setmetatable(L, CTX);
  c->ctx = JSGlobalContextCreateInGroup(NULL, NULL);
  if (!c->ctx) return luaL_error(L, "cannot create a JavaScript context");
  if (limit) limit(JSContextGetGroup(c->ctx), 0.1, ends, NULL);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_preload) == LUA_TTABLE) {
    int t = lua_gettop(L);
    for (lua_Integer i = 1; lua_rawgeti(L, t, i) == LUA_TSTRING; i++) {
      lua_pushcfunction(L, l_eval); lua_pushvalue(L, t - 1); lua_pushvalue(L, -3); lua_call(L, 2, 2);
      if (lua_isnil(L, -2) && lua_isstring(L, -1)) return luaL_error(L, "jscore.preload: %s", lua_tostring(L, -1));
      lua_settop(L, t);
    }
    lua_settop(L, t);
  }
  lua_pop(L, 1);
  return 1;
}
static int l_shared(lua_State *L) {
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_shared) == LUA_TUSERDATA) return 1;
  lua_settop(L, 0);
  l_context(L);
  lua_settop(L, 1);
  lua_pushvalue(L, 1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_shared);
  return 1;
}
static int l_preload(lua_State *L) {
  luaL_checkstring(L, 1);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_preload) != LUA_TTABLE) { lua_newtable(L); lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_preload); }
  lua_pushvalue(L, 1); lua_rawseti(L, -2, (lua_Integer)lua_rawlen(L, -2) + 1);
  return 0;
}
static int l_is_context(lua_State *L) { lua_pushboolean(L, luaL_testudata(L, 1, CTX) != NULL); return 1; }
static int l_is_value(lua_State *L) { lua_pushboolean(L, luaL_testudata(L, 1, VALUE) != NULL); return 1; }

static void class_new(lua_State *L, const char *name, const luaL_Reg *meta, const luaL_Reg *methods) {
  if (luaL_newmetatable(L, name)) { luaL_setfuncs(L, meta, 0); lua_newtable(L); luaL_setfuncs(L, methods, 0); lua_setfield(L, -2, "methods"); }
  lua_pop(L, 1);
}
int moc_jscore_open(lua_State *L) {
  static const luaL_Reg fns[] = {{"context", l_context}, {"shared_context", l_shared}, {"is_context", l_is_context}, {"is_value", l_is_value}, {"preload", l_preload}, {NULL, NULL}};
  static const luaL_Reg ctx_meta[] = {{"__index", ctx_index}, {"__newindex", ctx_set}, {"__gc", ctx_gc}, {"__tostring", ctx_text}, {NULL, NULL}}, ctx_methods[] = {{"eval", l_eval}, {"get", ctx_get}, {"set", ctx_set}, {NULL, NULL}};
  static const luaL_Reg val_meta[] = {{"__index", val_index}, {"__newindex", val_set}, {"__gc", val_gc}, {"__tostring", val_text}, {"__call", val_call}, {"__eq", val_eq}, {NULL, NULL}};
  static const luaL_Reg val_methods[] = {{"get", val_get}, {"set", val_set}, {"call", val_call_with}, {"totable", val_table}, {"keys", val_keys}, {"type", val_type}, {NULL, NULL}};
  if (!lua_class) {
#if defined(__APPLE__)
    void *h = dlopen("/System/Library/Frameworks/JavaScriptCore.framework/JavaScriptCore", RTLD_LAZY);
#else
    void *h = dlopen("libjavascriptcoregtk-4.0.so.18", RTLD_LAZY);
#endif
    if (!h) return luaL_error(L, "jscore: JavaScriptCore is not available");
#define LOAD(ret, name, args) if (!(name = (ret (*) args)(uintptr_t)dlsym(h, #name))) return luaL_error(L, "jscore: %s is missing", #name);
    FUNCTIONS(LOAD)
    *(void **)&limit = dlsym(h, "JSContextGroupSetExecutionTimeLimit");
    ClassDef def = {.name = "LuaFunction", .call = incoming};
    lua_class = JSClassCreate(&def);
  }
  class_new(L, CTX, ctx_meta, ctx_methods); class_new(L, VALUE, val_meta, val_methods);
  luaL_newlib(L, fns);
  lua_pushlightuserdata(L, NULL); lua_setfield(L, -2, "null");
  return 1;
}
