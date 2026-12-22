/* Natives of system.lua. See compat.h. */
#include "compat.h"
static const luaL_Reg FNS[] = {{NULL, NULL}};
void moc_compat_system(lua_State *L) { luaL_setfuncs(L, FNS, 0); }
