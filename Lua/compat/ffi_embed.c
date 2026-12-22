/* AUTO-GENERATED từ ffi.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/ffi.lua MOC_COMPAT_FFI moc_load_compat_ffi "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */
static const unsigned char MOC_COMPAT_FFI[] = {
  45,45,32,70,102,105,44,32,97,108,105,101,110,44,32,79,98,106,101,99,
  116,105,118,101,45,67,32,114,117,110,116,105,109,101,44,32,100,105,115,112,
  97,116,99,104,44,32,114,117,110,32,108,111,111,112,44,32,72,73,68,32,
  101,118,101,110,116,115,46,32,83,101,101,32,99,111,109,112,97,116,46,104,
  46,10,108,111,99,97,108,32,80,44,32,78,32,61,32,46,46,46,10,
};
int moc_load_compat_ffi(lua_State *L){
  return moc_chunk_load(L,(const char*)MOC_COMPAT_FFI,sizeof(MOC_COMPAT_FFI),"=ffi.lua");
}
