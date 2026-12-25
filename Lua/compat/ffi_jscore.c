/* require 'jscore': JavaScript through JavaScriptCore, which is loaded at the first use. The objects follow what the original (XXTouch 1.3.8-20261225) answered on 2026-12-25, see
   docs/ORIGINAL-20261225.md, section "jscore":
     c = jscore.context()        every result is a value object; a failure is nil and a JSON text {"column":..,"message":..,"stack":..,"line":..,"name":..,"sourceURL":..}
     c:eval(code [, name])  c:get(name)  c:set(name, value)  c:set_json(name, json)  c:value(lua value)  c:global()  c:check_syntax(code [, name])  c:dofile(path)  c:pointer()  c:release()
     v:type()  v:is_array() is_boolean is_date is_null is_number is_object is_string is_undefined  v:to_bool() to_number to_string to_json to_object (and the names without "_", to_boolean)
     v:get(key)  v:set(key, value)  v:set_json(key, json)  v:call(...)  v:call_as(this, ...)  v:invoke(name, ...)  v:new(...)  v:pointer()  v:release()
   Ours only: a Lua function given to JavaScript becomes a function there (the original refuses it: "unsupported Lua value type"); jscore.preload(code) runs in every context made later. */
#include "ffi_lock.h"
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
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
  X(_Bool, JSValueIsDate, (Ctx, Val)) X(Str, JSValueCreateJSONString, (Ctx, Val, unsigned, Val *)) X(Val, JSValueMakeFromJSONString, (Ctx, Str)) X(Obj, JSValueToObject, (Ctx, Val, Val *)) \
  X(Obj, JSObjectCallAsConstructor, (Ctx, Obj, size_t, const Val *, Val *)) X(_Bool, JSObjectIsConstructor, (Ctx, Obj)) X(_Bool, JSCheckScriptSyntax, (Ctx, Str, Str, int, Val *)) \
  X(void *, JSClassCreate, (const ClassDef *)) X(void *, JSObjectGetPrivate, (Obj)) X(void *, JSObjectCopyPropertyNames, (Ctx, Obj)) X(size_t, JSPropertyNameArrayGetCount, (void *)) X(Str, JSPropertyNameArrayGetNameAtIndex, (void *, size_t)) X(void, JSPropertyNameArrayRelease, (void *))
#define DECLARE(ret, name, args) static ret (*name) args;
FUNCTIONS(DECLARE)
static void (*limit)(void *group, double seconds, _Bool (*ends)(Ctx, void *), void *arg);      /* JSContextGroupSetExecutionTimeLimit: exported, not in the public header */
static void *lua_class;
extern int moc_host_should_stop(void);
extern void moc_lua_poll(lua_State *L);
int moc_jscore_open(lua_State *L);

#define CTX "XXTJSCContextPtrMeta"                                        /* the original's names: they are in its argument errors */
#define VALUE "XXTJSValuePtrMeta"
typedef struct { Ctx ctx; } Context;
typedef struct { Ctx ctx; Val v; } Value;
static const char k_shared = 0, k_preload = 0;

static void push_string(lua_State *L, Str s) {
  size_t n = s ? JSStringGetMaximumUTF8CStringSize(s) : 0;
  if (!n) { lua_pushliteral(L, ""); if (s) JSStringRelease(s); return; }
  luaL_Buffer b;
  char *p = luaL_buffinitsize(L, &b, n);
  n = JSStringGetUTF8CString(s, p, n);
  luaL_pushresultsize(&b, n ? n - 1 : 0);
  JSStringRelease(s);
}
static Str text(const char *s) { return JSStringCreateWithUTF8CString(s); }
static Val property(Ctx ctx, Obj o, const char *name, Val *error) { Str s = text(name); Val v = JSObjectGetProperty(ctx, o, s, error); JSStringRelease(s); return v; }
static void push_value(lua_State *L, Ctx ctx, Val v) {
  Value *u = lua_newuserdatauv(L, sizeof *u, 0);
  if (!v) v = JSValueMakeUndefined(ctx);
  *u = (Value){JSGlobalContextRetain(ctx), v};
  JSValueProtect(ctx, v);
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
    if (!v && i == 1) { Str s = JSValueToStringCopy(ctx, exception, NULL); if (s) { v = JSValueMakeString(ctx, s); JSStringRelease(s); } }
    if (v) add_json(L, &b, ctx, v, known[i], &count);
  }
  if (o) {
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
static int failure(lua_State *L, Ctx ctx, Val exception) { lua_pushnil(L); push_error(L, ctx, exception); return 2; }

typedef struct { unsigned script; int ref; } Function;                   /* stays allocated: JavaScript may keep the function */
/* Raises what from_lua would raise, before anything of JavaScript exists that the error would leave behind. */
static void convertible(lua_State *L, int i, int arg, int depth) {
  int t = lua_type(L, i);
  if (depth > 64 || (t == LUA_TLIGHTUSERDATA && lua_touserdata(L, i)) || t == LUA_TTHREAD || (t == LUA_TUSERDATA && !luaL_testudata(L, i, VALUE))) luaL_argerror(L, arg, "unsupported Lua value type");
  if (t == LUA_TUSERDATA && !((Value *)lua_touserdata(L, i))->ctx) luaL_argerror(L, arg, "jscore value has been released");
  if (t != LUA_TTABLE) return;
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  for (lua_pushnil(L); lua_next(L, i); lua_pop(L, 1)) convertible(L, -1, arg, depth + 1);
}
/* A table with a text key is an object of its text keys; otherwise a list of [1..#t]; the empty table is an object. Seen: {1,2,k='v'} -> {"k":"v"}, {} -> {}. */
static Val from_lua(lua_State *L, Ctx ctx, int i, int depth) {
  luaL_checkstack(L, 8, NULL);
  i = lua_absindex(L, i);
  switch (lua_type(L, i)) {
    case LUA_TBOOLEAN: return JSValueMakeBoolean(ctx, lua_toboolean(L, i));
    case LUA_TNUMBER: return JSValueMakeNumber(ctx, lua_tonumber(L, i));
    case LUA_TSTRING: { Str s = text(lua_tostring(L, i)); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
    case LUA_TLIGHTUSERDATA: return JSValueMakeNull(ctx);
    case LUA_TUSERDATA: return ((Value *)lua_touserdata(L, i))->v;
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
      int named = 0;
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
static Val argument(lua_State *L, Ctx ctx, int i) { convertible(L, i, i, 0); return from_lua(L, ctx, i, 0); }

/* JavaScript calls Lua. */
typedef struct { Function *f; Ctx ctx; size_t count; const Val *args; Val result, error; } Incoming;
static int incoming_convert(lua_State *L) { Incoming *in = lua_touserdata(L, 1); convertible(L, 2, 2, 0); in->result = from_lua(L, in->ctx, 2, 0); return 0; }
static int incoming_run(lua_State *L) {
  Incoming *in = lua_touserdata(L, 1);
  luaL_checkstack(L, (int)in->count + 8, "too many arguments");
  lua_rawgeti(L, LUA_REGISTRYINDEX, in->f->ref);
  for (size_t i = 0; i < in->count; i++) push_plain(L, in->ctx, in->args[i]);
  int rc = lua_pcall(L, (int)in->count, 1, 0);
  if (!rc) { lua_pushcfunction(L, incoming_convert); lua_pushlightuserdata(L, in); lua_pushvalue(L, -3); rc = lua_pcall(L, 2, 0, 0); }
  if (rc) { Str s = text(luaL_tolstring(L, -1, NULL)); in->error = JSValueMakeString(in->ctx, s); JSStringRelease(s); }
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
static _Bool ends(Ctx ctx, void *arg) {                                  /* asked once per limit: "go on" needs a new one */
  (void)arg;
  if (moc_host_should_stop() || moc_lock_ending()) return 1;
  limit(JSContextGetGroup(ctx), 0.1, ends, NULL);
  return 0;
}
static int run(lua_State *L, Outgoing *o) {
  moc_unlocked(L, outgoing, o);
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
  for (int i = 0; i < n; i++) convertible(L, first + i, first + i, 0);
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
  if (a) for (a += 2, e = strchr(a, '\n') ? strchr(a, '\n') : a + strlen(a); a < e; a++) {
    unsigned char ch = (unsigned char)*a;
    if ((ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || (ch && strchr("-._~!$&'()*+,;=", ch))) luaL_addchar(&b, (char)ch);
    else { char hex[4]; snprintf(hex, sizeof hex, "%%%02X", ch); luaL_addlstring(&b, hex, 3); }
  }
  luaL_pushresult(&b);
  Str s = text(lua_tostring(L, -1));
  lua_pop(L, 2);
  return s;
}
static Context *context_arg(lua_State *L) { Context *c = luaL_checkudata(L, 1, CTX); if (!c->ctx) luaL_argerror(L, 1, "jscore context has been released"); return c; }
static int evaluate(lua_State *L, Context *c, const char *code, const char *name) {
  Outgoing o = {.ctx = c->ctx, .code = text(code), .name = name ? text(name) : caller_name(L)};
  return run(L, &o);
}
static int l_eval(lua_State *L) { Context *c = context_arg(L); const char *code = luaL_checkstring(L, 2); return evaluate(L, c, code, luaL_optstring(L, 3, NULL)); }
static int l_check_syntax(lua_State *L) {
  Context *c = context_arg(L);
  const char *code = luaL_checkstring(L, 2), *name = luaL_optstring(L, 3, NULL);
  Str s = text(code), n = name ? text(name) : caller_name(L);
  Val error = NULL;
  _Bool ok = JSCheckScriptSyntax(c->ctx, s, n, 1, &error);
  JSStringRelease(s); JSStringRelease(n);
  if (!ok && error) return failure(L, c->ctx, error);
  lua_pushboolean(L, ok);
  return 1;
}
static int l_dofile(lua_State *L) {
  Context *c = context_arg(L);
  const char *path = luaL_checkstring(L, 2);
  FILE *f = fopen(path, "rb");
  if (!f) { lua_pushnil(L); lua_pushfstring(L, "cannot open %s", path); return 2; }
  luaL_Buffer b;
  luaL_buffinit(L, &b);
  for (size_t n; (n = fread(luaL_prepbuffer(&b), 1, LUAL_BUFFERSIZE, f)) > 0; ) luaL_addsize(&b, n);
  fclose(f);
  luaL_pushresult(&b);
  return evaluate(L, c, lua_tostring(L, -1), path);
}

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
    Str s = text(luaL_checkstring(L, 3));
    key = luaL_checkstring(L, 2);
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
static int ctx_get(lua_State *L) { return get(L, context_arg(L)->ctx, NULL); }
static int ctx_set(lua_State *L) { return set(L, context_arg(L)->ctx, NULL, 0); }
static int ctx_set_json(lua_State *L) { return set(L, context_arg(L)->ctx, NULL, 1); }
static int ctx_value(lua_State *L) { Context *c = context_arg(L); push_value(L, c->ctx, argument(L, c->ctx, 2)); return 1; }
static int ctx_global(lua_State *L) { Context *c = context_arg(L); push_value(L, c->ctx, JSContextGetGlobalObject(c->ctx)); return 1; }
static int ctx_pointer(lua_State *L) { lua_pushlightuserdata(L, (void *)context_arg(L)->ctx); return 1; }
static int ctx_gc(lua_State *L) { Context *c = luaL_checkudata(L, 1, CTX); if (c->ctx) JSGlobalContextRelease(c->ctx); c->ctx = NULL; return 0; }
static int ctx_release(lua_State *L) { ctx_gc(L); lua_pushboolean(L, 1); return 1; }
static int ctx_text(lua_State *L) { lua_pushfstring(L, "[jscore context:%p]", (void *)((Context *)luaL_checkudata(L, 1, CTX))->ctx); return 1; }

static Value *value_arg(lua_State *L) { Value *u = luaL_checkudata(L, 1, VALUE); if (!u->ctx) luaL_argerror(L, 1, "jscore value has been released"); return u; }
static int val_get(lua_State *L) { Value *u = value_arg(L); return get(L, u->ctx, u->v); }
static int val_set(lua_State *L) { Value *u = value_arg(L); return set(L, u->ctx, u->v, 0); }
static int val_set_json(lua_State *L) { Value *u = value_arg(L); return set(L, u->ctx, u->v, 1); }
static int val_gc(lua_State *L) {
  Value *u = luaL_checkudata(L, 1, VALUE);
  if (u->ctx) { JSValueUnprotect(u->ctx, u->v); JSGlobalContextRelease(u->ctx); }
  u->ctx = NULL;
  return 0;
}
static int val_release(lua_State *L) { val_gc(L); lua_pushboolean(L, 1); return 1; }
static int val_pointer(lua_State *L) { lua_pushlightuserdata(L, (void *)(uintptr_t)value_arg(L)->v); return 1; }
static int val_text(lua_State *L) {
  Value *u = luaL_checkudata(L, 1, VALUE);
  Val error = NULL;
  if (!u->ctx) { lua_pushliteral(L, "[jscore value: released]"); return 1; }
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
   properties without the undefined ones (a function or a regular expression: an empty table). memo: objects already seen, for structures that contain themselves. */
static void plain(lua_State *L, Ctx ctx, Val v, int memo, int depth) {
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
  if (lua_rawgetp(L, memo, v) == LUA_TTABLE) return;
  lua_pop(L, 1);
  lua_newtable(L);
  lua_pushvalue(L, -1); lua_rawsetp(L, memo, v);
  if (depth > 150) return;
  if (JSValueIsArray(ctx, v)) {
    Val length = property(ctx, o, "length", NULL);
    double n = length ? JSValueToNumber(ctx, length, NULL) : 0;
    for (unsigned i = 0; (double)i < n && i < 0x7ffffffe; i++) { Val e = JSObjectGetPropertyAtIndex(ctx, o, i, NULL); plain(L, ctx, e ? e : JSValueMakeUndefined(ctx), memo, depth + 1); lua_rawseti(L, -2, (lua_Integer)i + 1); }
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
    plain(L, ctx, e, memo, depth + 1);
    lua_rawset(L, -3);
  }
  JSPropertyNameArrayRelease(names);
}
static int val_to_object(lua_State *L) { Value *u = value_arg(L); lua_settop(L, 1); lua_newtable(L); plain(L, u->ctx, u->v, 2, 0); return 1; }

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

static void prepare(lua_State *L, Ctx ctx) {                             /* a new context is on top */
  if (limit) limit(JSContextGetGroup(ctx), 0.1, ends, NULL);
  int top = lua_gettop(L);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_preload) == LUA_TTABLE) {
    for (lua_Integer i = 1; lua_rawgeti(L, top + 1, i) == LUA_TSTRING; i++) {
      lua_pushcfunction(L, l_eval); lua_pushvalue(L, top); lua_pushvalue(L, -3); lua_pushliteral(L, "preload"); lua_call(L, 3, 2);
      if (lua_isnil(L, -2) && lua_isstring(L, -1)) luaL_error(L, "jscore.preload: %s", lua_tostring(L, -1));
      lua_settop(L, top + 1);
    }
  }
  lua_settop(L, top);
}
static int l_context(lua_State *L) {
  Context *c = lua_newuserdatauv(L, sizeof *c, 0);
  c->ctx = NULL;
  luaL_setmetatable(L, CTX);
  c->ctx = JSGlobalContextCreateInGroup(NULL, NULL);
  if (!c->ctx) return luaL_error(L, "cannot create a JavaScript context");
  prepare(L, c->ctx);
  return 1;
}
static int l_shared(lua_State *L) {                                      /* one context per script; every call gives a new object for it, as the original does */
  lua_settop(L, 0);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_shared) != LUA_TUSERDATA || !((Context *)lua_touserdata(L, -1))->ctx) {
    lua_settop(L, 0);
    Context *c = lua_newuserdatauv(L, sizeof *c, 0);
    c->ctx = NULL;
    luaL_setmetatable(L, CTX);
    c->ctx = JSGlobalContextCreateInGroup(NULL, NULL);
    if (!c->ctx) return luaL_error(L, "cannot create a JavaScript context");
    prepare(L, c->ctx);
    lua_pushvalue(L, 1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_shared);
  }
  Context *owner = lua_touserdata(L, 1), *c = lua_newuserdatauv(L, sizeof *c, 0);
  c->ctx = NULL;
  luaL_setmetatable(L, CTX);
  c->ctx = JSGlobalContextRetain(owner->ctx);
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
  if (luaL_newmetatable(L, name)) { luaL_setfuncs(L, meta, 0); lua_newtable(L); luaL_setfuncs(L, methods, 0); lua_setfield(L, -2, "__index"); }
  lua_pop(L, 1);
}
int moc_jscore_open(lua_State *L) {
  static const luaL_Reg fns[] = {{"context", l_context}, {"shared_context", l_shared}, {"is_context", l_is_context}, {"is_value", l_is_value}, {"preload", l_preload}, {NULL, NULL}};
  static const luaL_Reg ctx_meta[] = {{"__gc", ctx_gc}, {"__tostring", ctx_text}, {NULL, NULL}};
  static const luaL_Reg ctx_methods[] = {{"eval", l_eval}, {"get", ctx_get}, {"set", ctx_set}, {"set_json", ctx_set_json}, {"value", ctx_value}, {"global", ctx_global}, {"check_syntax", l_check_syntax}, {"dofile", l_dofile},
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
