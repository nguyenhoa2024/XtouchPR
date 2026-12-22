/* AUTO-GENERATED từ image.lua (Lua/compat). Nhúng vào binary vì require bị sandbox (không nạp đĩa).
   Sinh lại: python3 -I tests/gen_lua_embed.py Lua/compat/image.lua MOC_COMPAT_IMAGE moc_load_compat_image "Lua/compat" load. KHÔNG sửa tay. */
#include "lua.h"
#include "lauxlib.h"
static const unsigned char MOC_COMPAT_IMAGE[] = {
  45,45,32,73,109,97,103,101,115,44,32,115,99,114,101,101,110,44,32,79,
  67,82,44,32,109,111,100,101,108,115,46,32,83,101,101,32,99,111,109,112,
  97,116,46,104,46,10,108,111,99,97,108,32,80,44,32,78,32,61,32,46,
  46,46,10,
};
int moc_load_compat_image(lua_State *L){
  return luaL_loadbufferx(L,(const char*)MOC_COMPAT_IMAGE,sizeof(MOC_COMPAT_IMAGE),"=image.lua","t");
}
