/* Natives of system_net.lua (wificonf, ethconf, localization, app.local_network_permissions, simulated_location). See compat.h.
   The iOS side is iOS/NetConfig.c, iOS/LocationSim.c and iOS/SystemHost.swift; elsewhere the functions are missing and every call answers nil and the reason. */
#include <stdlib.h>
#include <string.h>
#include "compat.h"
extern int moc_load_compat_system_net(lua_State *L);
extern int moc_open_simulated_location(lua_State *L);                                        /* system_sim.c */
/* iOS/NetConfig.h */
extern char *moc_netconfig_copy(size_t *size, char **why) __attribute__((weak));
extern char *moc_netconfig_local_network(const char *bundle, char **why) __attribute__((weak));
extern int moc_netconfig_write(const char *service, const char *plist, size_t size, char **why) __attribute__((weak));
/* iOS/SystemHost.swift: set NULL = only read. The language of the application's interface ("system", "vi"…); NULL and *why = refused. Caller frees both. */
extern char *moc_host_interface_language(const char *set, char **why) __attribute__((weak));
#include "HostPool.h"

static int refused(lua_State *L, char *why, const char *other){ lua_pushnil(L); if(why){ if(moc_push_own(L, why, strlen(why))) return lua_error(L); return 2; } if(other){ lua_pushstring(L, other); return 2; } return 1; }
static int n_netconfig(lua_State *L){
    if(!moc_netconfig_copy){ lua_pushnil(L); lua_pushliteral(L, "network configuration: only on iOS"); return 2; }
    size_t n = 0; char *why = NULL, *s = moc_netconfig_copy(&n, &why);
    if(!s) return refused(L, why, "network configuration: iOS does not answer");
    free(why); if(moc_push_own(L, s, n)) return lua_error(L); return 1;
}
/* (service id, XML property list { IPv4 = …, DNS = … }) -> true | nil, reason. The parts replace the ones the service has; the checking is done in system_net.lua. */
static int n_netconfig_set(lua_State *L){
    size_t n = 0; const char *service = luaL_checkstring(L, 1), *plist = luaL_checklstring(L, 2, &n);
    if(!moc_netconfig_write){ lua_pushnil(L); lua_pushliteral(L, "network configuration: only on iOS"); return 2; }
    char *why = NULL;
    if(!moc_netconfig_write(service, plist, n, &why)) return refused(L, why, "network configuration: iOS did not take the change");
    free(why); lua_pushboolean(L, 1); return 1;
}
/* "deny\tchosen\tcellular\twifi"; nil alone: iOS holds no entry for the application; nil and text: iOS refused. */
static int n_local_network(lua_State *L){
    const char *bundle = luaL_checkstring(L, 1);
    if(!moc_netconfig_local_network){ lua_pushnil(L); lua_pushliteral(L, "app.local_network_permissions: only on iOS"); return 2; }
    char *why = NULL, *s = moc_netconfig_local_network(bundle, &why);
    if(!s) return refused(L, why, NULL);
    free(why); if(moc_push_own(L, s, strlen(s))) return lua_error(L); return 1;
}
static int n_language(lua_State *L){
    const char *set = luaL_optstring(L, 1, NULL);
    if(!moc_host_interface_language){ lua_pushnil(L); lua_pushliteral(L, "localization: only on iOS"); return 2; }
    char *why = NULL, *s = moc_host_interface_language(set, &why);
    if(!s) return refused(L, why, NULL);
    free(why); if(moc_push_own(L, s, strlen(s))) return lua_error(L); return 1;
}
/* N.net(P, N, H): runs system_net.lua as chunk(P, N, X, H). */
static int n_net(lua_State *L){
    static const luaL_Reg X[] = {{"netconfig", n_netconfig}, {"netconfig_set", n_netconfig_set}, {"local_network", n_local_network}, {"language", n_language}, {"simulated_location", moc_open_simulated_location}, {NULL, NULL}};
    lua_settop(L, 3);
    if(moc_load_compat_system_net(L)) return lua_error(L);
    lua_insert(L, 1);
    luaL_newlib(L, X); lua_insert(L, 4);
    lua_call(L, 4, 0);
    return 0;
}
void moc_compat_system_net(lua_State *L){ lua_pushcfunction(L, n_net); lua_setfield(L, -2, "net"); }
