/* Natives of net.lua. See compat.h. */
#include "compat.h"
#include "extlibs/extlibs.h"
extern const MocLuaModule MOC_COMPAT_NET_LUA[];
/* package.preload entry of an embedded module: compiled at the first require. */
static int module_open(lua_State *L) {
    const MocLuaModule *m = lua_touserdata(L, lua_upvalueindex(1));
    lua_settop(L, 2);
    if (luaL_loadbufferx(L, (const char *)m->data, m->size, m->chunk, "t")) return lua_error(L);
    lua_insert(L, 1); lua_call(L, 2, 1); return 1;
}
/* preload(table): adds every embedded module the table does not have yet. */
static int l_preload(lua_State *L) {
    luaL_checktype(L, 1, LUA_TTABLE);
    for (const MocLuaModule *m = MOC_COMPAT_NET_LUA; m->name; m++) {
        if (lua_getfield(L, 1, m->name) == LUA_TNIL) {
            lua_pushlightuserdata(L, (void *)(uintptr_t)m); lua_pushcclosure(L, module_open, 1); lua_setfield(L, 1, m->name);
        }
        lua_pop(L, 1);
    }
    return 0;
}
static const luaL_Reg FNS[] = {{"preload", l_preload}, {NULL, NULL}};
void moc_compat_net(lua_State *L) { luaL_setfuncs(L, FNS, 0); }
