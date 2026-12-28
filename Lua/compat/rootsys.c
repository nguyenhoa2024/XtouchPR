/* root(op, JSON) -> code, answer: system functions that need root (iOS/RootSystem.h). code 0 = done, an errno value, or -1 = no root process; the answer is JSON or nil. Used by P.root in std.lua. */
#include <string.h>
#include "compat.h"
extern int moc_rs_call(const char *op, const char *json, char **out, int (*stop)(void)) __attribute__((weak));
extern int moc_host_should_stop(void) __attribute__((weak));
int moc_rs_lua(lua_State *L) {
    const char *op = luaL_checkstring(L, 1), *json = luaL_checkstring(L, 2); char *out = NULL; int code = moc_rs_call ? moc_rs_call(op, json, &out, moc_host_should_stop) : -1;
    lua_pushinteger(L, code); if (moc_push_own(L, out, out ? strlen(out) : 0)) return lua_error(L); return 2;
}
