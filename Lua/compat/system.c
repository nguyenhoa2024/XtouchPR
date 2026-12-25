/* Natives of system.lua. See compat.h. They live in iOS/CompatSystem.c; elsewhere the table stays empty and system.lua answers with the reason. */
#include "compat.h"
extern void moc_compat_system_host(lua_State *L) __attribute__((weak));
extern void moc_compat_system_net(lua_State *L);                           /* system_net.c: wificonf, ethconf, localization, simulated_location */
void moc_compat_system(lua_State *L) { if (moc_compat_system_host) moc_compat_system_host(L); moc_compat_system_net(L); }
