/* AUTO-GENERATED từ ffi_objc.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/ffi_objc.lua MOC_COMPAT_FFI_OBJC moc_load_compat_ffi_objc "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
static const unsigned char MOC_COMPAT_FFI_OBJC[] = {
  108,111,99,97,108,32,102,102,105,32,61,32,46,46,46,32,114,101,116,117,
  114,110,32,123,125,10,
};
int moc_load_compat_ffi_objc(lua_State *L){
  return luaL_loadbufferx(L,(const char*)MOC_COMPAT_FFI_OBJC,sizeof(MOC_COMPAT_FFI_OBJC),"=ffi_objc.lua","t");
}
