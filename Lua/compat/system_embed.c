/* AUTO-GENERATED từ system.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/system.lua MOC_COMPAT_SYSTEM moc_load_compat_system "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */
static const unsigned char MOC_COMPAT_SYSTEM[] = {
  45,45,32,65,112,112,108,105,99,97,116,105,111,110,115,44,32,100,101,118,
  105,99,101,32,115,101,116,116,105,110,103,115,44,32,112,114,111,102,105,108,
  101,115,44,32,110,111,116,105,102,105,99,97,116,105,111,110,115,44,32,97,
  108,98,117,109,115,44,32,99,111,110,116,97,99,116,115,46,32,83,101,101,
  32,99,111,109,112,97,116,46,104,46,10,108,111,99,97,108,32,80,44,32,
  78,32,61,32,46,46,46,10,
};
int moc_load_compat_system(lua_State *L){
  return moc_chunk_load(L,(const char*)MOC_COMPAT_SYSTEM,sizeof(MOC_COMPAT_SYSTEM),"=system.lua");
}
