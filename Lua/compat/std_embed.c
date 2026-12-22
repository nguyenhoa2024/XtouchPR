/* AUTO-GENERATED từ std.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/std.lua MOC_COMPAT_STD moc_load_compat_std "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */
static const unsigned char MOC_COMPAT_STD[] = {
  45,45,32,83,116,114,105,110,103,115,44,32,74,83,79,78,44,32,102,105,
  108,101,115,44,32,112,114,111,99,101,115,115,101,115,44,32,100,101,98,117,
  103,44,32,80,79,83,73,88,46,32,83,101,101,32,99,111,109,112,97,116,
  46,104,46,10,108,111,99,97,108,32,80,44,32,78,32,61,32,46,46,46,
  10,
};
int moc_load_compat_std(lua_State *L){
  return moc_chunk_load(L,(const char*)MOC_COMPAT_STD,sizeof(MOC_COMPAT_STD),"=std.lua");
}
