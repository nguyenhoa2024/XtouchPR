/* What XtouchPR adds to Lua-cURLv3 (xtouchpr.patch): Stop, output of transfers without a writer, callbacks that cannot jump through libcurl, handles closed while they are in use. */
#ifndef _LCMOC_H_
#define _LCMOC_H_

#include "lcurl.h"
#include "lcutils.h"

/* stopping: != 0 while the script is being ended; check: raises that end. NULL, NULL after the script. */
void moc_lcurl_set_host(int (*stopping)(void), int (*check)(lua_State *));

/* After every call that may have waited: ends the script if the user pressed Stop. */
void lcurl_moc_check(lua_State *L);

/* Calls c (or, without a callback, io.write when c is NULL) with n strings: strings are made inside the protected call. As lua_pcall(…, LUA_MULTRET, 0). */
int lcurl_moc_call(lua_State *L, lcurl_callback_t *c, int n, const char *const *s, const size_t *len, int type);

/* Objects closed inside their own callbacks: kept with everything they use until the call into libcurl is over. */
void lcurl_moc_bury(lua_State *L, int i, void *p);
int lcurl_moc_is_buried(lua_State *L, void *p);
void lcurl_moc_reap(lua_State *L);

#endif
