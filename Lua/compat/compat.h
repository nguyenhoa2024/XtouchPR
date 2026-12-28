/* Names of the original engine that go beyond the public handbook, one part per group: <part>.lua (embedded in <part>_embed.c) and its natives in <part>.c.
   Every part runs once per script, after Lua/handbook/handbook.lua, as `chunk(P, N)`: P = the engine's private natives (same table the handbook gets),
   N = this part's own natives, filled by moc_compat_<part>(). Neither table is visible to scripts. */
#ifndef MOC_COMPAT_H
#define MOC_COMPAT_H
#include "lua.h"
#include "lauxlib.h"
/* 0 = loaded, otherwise the message is on the top of the stack. `P` is at index `p`. */
int moc_compat_open(lua_State *L, int p);
/* Compiles the parts ahead of the first run. */
void moc_compat_warm(lua_State *L);
/* After the script: stop whatever a part left running (threads, observers, sockets). */
void moc_compat_leave(lua_State *L);
/* As luaL_loadbufferx(L, source, size, name, "t") for Lua source inside the program; compiled once per process (chunk.c). */
int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);
void moc_chunk_globals(lua_State *L, int ready);
int moc_chunk_known(const char *source);
/* rootsys.c */
int moc_rs_lua(lua_State *L);
/* Memory of the host that has to be freed also when Lua has none left for the copy. */
#include <stdlib.h>
__attribute__((unused)) static int moc_own_string(lua_State *L) { lua_pushlstring(L, (const char *)lua_touserdata(L, 1), (size_t)lua_touserdata(L, 2)); return 1; }
__attribute__((unused)) static int moc_own_room(lua_State *L) { lua_newuserdatauv(L, (size_t)lua_touserdata(L, 1), 0); return 1; }
/* The n bytes at `s` as a string (NULL: nil); `s` is freed. Not 0: no memory, the message is there in place of the string, to be raised once everything else is freed. */
__attribute__((unused)) static int moc_push_own(lua_State *L, void *s, size_t n) {
    if (!s) { lua_pushnil(L); return 0; }
    luaL_checkstack(L, 4, NULL); lua_pushcfunction(L, moc_own_string); lua_pushlightuserdata(L, s); lua_pushlightuserdata(L, (void *)n); int full = lua_pcall(L, 2, 1, 0); free(s); return full;
}
/* As lua_newuserdatauv(L, n, 0); NULL, and nothing pushed, when there is no memory. */
__attribute__((unused)) static void *moc_try_room(lua_State *L, size_t n) {
    lua_pushcfunction(L, moc_own_room); lua_pushlightuserdata(L, (void *)n); if (lua_pcall(L, 1, 1, 0)) { lua_pop(L, 1); return NULL; } return lua_touserdata(L, -1);
}
#endif
