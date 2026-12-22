/* Natives of system.lua. See compat.h. They live in iOS/CompatSystem.c; elsewhere the table stays empty and system.lua answers with the reason. */
#include "compat.h"
extern void moc_compat_system_host(lua_State *L) __attribute__((weak));
void moc_compat_system(lua_State *L) { if (moc_compat_system_host) moc_compat_system_host(L); }
