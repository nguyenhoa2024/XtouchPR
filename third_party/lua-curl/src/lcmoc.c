/* See lcmoc.h. */
#include "lcmoc.h"
#include "lcerror.h"
#include "moc_curl.h"

static int (*host_check)(lua_State *);
static const char BURIED = 0;
static int buried;                              /* one script runs at a time; reset with its state */

void moc_lcurl_set_host(int (*stopping)(void), int (*check)(lua_State *)){ moc_curl_should_stop = stopping; host_check = check; buried = 0; }

void lcurl_moc_check(lua_State *L){ if(MOC_CURL_STOPPING() && host_check) host_check(L); }

typedef struct { lcurl_callback_t *c; int n, type; const char *const *s; const size_t *len; int reg; } call_t;

static int call_protected(lua_State *L){        /* (call_t, callback | nil, context | nil) */
  call_t *a = lua_touserdata(L, 1);
  int i, base;
  luaL_checkstack(L, a->n + 4, NULL);
  if(a->c){ lua_pushvalue(L, 2); base = lua_gettop(L); if(a->reg) lua_pushvalue(L, 3); }
  else { lua_getglobal(L, "io"); lua_getfield(L, -1, "write"); base = lua_gettop(L); }
  if(a->type >= 0) lua_pushinteger(L, a->type);
  for(i = 0; i < a->n; ++i) if(a->s[i]) lua_pushlstring(L, a->s[i], a->len ? a->len[i] : strlen(a->s[i])); else lua_pushnil(L);
  if(!a->c){ lua_call(L, lua_gettop(L) - base, 0); return 0; }
  lua_call(L, lua_gettop(L) - base, LUA_MULTRET);
  return lua_gettop(L) - base + 1;
}

int lcurl_moc_call(lua_State *L, lcurl_callback_t *c, int n, const char *const *s, const size_t *len, int type){
  call_t a; int narg = 1;
  a.c = c; a.n = n; a.type = type; a.s = s; a.len = len; a.reg = 0;
  lua_checkstack(L, LUA_MINSTACK);
  lua_pushcfunction(L, call_protected); lua_pushlightuserdata(L, &a);
  if(c){ narg += lcurl_util_push_cb(L, c); a.reg = narg == 3; }
  return lua_pcall(L, narg, LUA_MULTRET, 0);
}

void lcurl_moc_bury(lua_State *L, int i, void *p){
  i = lua_absindex(L, i);
  if(lua_rawgetp(L, LUA_REGISTRYINDEX, &BURIED) != LUA_TTABLE){ lua_pop(L, 1); lua_newtable(L); lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &BURIED); }
  lua_pushvalue(L, i); lua_rawsetp(L, -2, p); lua_pop(L, 1); ++buried;
}

int lcurl_moc_is_buried(lua_State *L, void *p){
  int r = 0;
  if(buried && lua_rawgetp(L, LUA_REGISTRYINDEX, &BURIED) == LUA_TTABLE){ r = lua_rawgetp(L, -1, p) != LUA_TNIL; lua_pop(L, 2); }
  return r;
}

void lcurl_moc_reap(lua_State *L){              /* closes them now; what is still in use is buried again by its close() */
  int top = lua_gettop(L);
  if(!buried || !lua_checkstack(L, 8)) return;
  buried = 0;
  if(lua_rawgetp(L, LUA_REGISTRYINDEX, &BURIED) == LUA_TTABLE){
    lua_pushnil(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &BURIED);
    for(lua_pushnil(L); lua_next(L, top + 1); lua_pop(L, 1)){ lua_getfield(L, -1, "close"); lua_pushvalue(L, -2); lua_pcall(L, 1, 0, 0); lua_settop(L, top + 3); }
  }
  lua_settop(L, top);
}
