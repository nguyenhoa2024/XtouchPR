/* AUTO-GENERATED từ net.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/net.lua MOC_COMPAT_NET moc_load_compat_net "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */
static const unsigned char MOC_COMPAT_NET[] = {
  45,45,32,72,84,84,80,44,32,84,76,83,44,32,115,111,99,107,101,116,
  115,44,32,97,114,99,104,105,118,101,115,44,32,101,118,101,110,116,32,108,
  111,111,112,32,97,110,100,32,116,104,101,32,111,112,101,110,32,115,111,117,
  114,99,101,32,109,111,100,117,108,101,115,32,97,114,111,117,110,100,32,116,
  104,101,109,46,32,83,101,101,32,99,111,109,112,97,116,46,104,46,10,108,
  111,99,97,108,32,80,44,32,78,32,61,32,46,46,46,10,
};
int moc_load_compat_net(lua_State *L){
  return moc_chunk_load(L,(const char*)MOC_COMPAT_NET,sizeof(MOC_COMPAT_NET),"=net.lua");
}
