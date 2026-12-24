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
#endif
