/* AUTO-GENERATED từ input.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/input.lua MOC_COMPAT_INPUT moc_load_compat_input "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */
static const unsigned char MOC_COMPAT_INPUT[] = {
  45,45,32,84,111,117,99,104,44,32,107,101,121,115,44,32,111,110,45,115,
  99,114,101,101,110,32,101,108,101,109,101,110,116,115,44,32,100,105,97,108,
  111,103,115,44,32,119,101,98,32,118,105,101,119,46,32,83,101,101,32,99,
  111,109,112,97,116,46,104,46,10,108,111,99,97,108,32,80,44,32,78,32,
  61,32,46,46,46,10,
};
int moc_load_compat_input(lua_State *L){
  return moc_chunk_load(L,(const char*)MOC_COMPAT_INPUT,sizeof(MOC_COMPAT_INPUT),"=input.lua");
}
