/* AUTO-GENERATED từ ts.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/ts.lua MOC_COMPAT_TS moc_load_compat_ts "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */
static const unsigned char MOC_COMPAT_TS[] = {
  45,45,32,84,111,117,99,104,83,112,114,105,116,101,32,115,116,121,108,101,
  32,103,108,111,98,97,108,32,110,97,109,101,115,44,32,112,111,115,44,32,
  99,111,108,111,114,46,32,83,101,101,32,99,111,109,112,97,116,46,104,46,
  10,108,111,99,97,108,32,80,44,32,78,32,61,32,46,46,46,10,
};
int moc_load_compat_ts(lua_State *L){
  return moc_chunk_load(L,(const char*)MOC_COMPAT_TS,sizeof(MOC_COMPAT_TS),"=ts.lua");
}
