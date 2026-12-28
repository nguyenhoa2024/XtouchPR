/* Natives of net.lua. See compat.h. */
#if defined(__linux__) && !defined(_DEFAULT_SOURCE)
#define _DEFAULT_SOURCE 1        /* the test build uses strict C11 */
#endif
#include "compat.h"
#include "extlibs/extlibs.h"
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
extern const MocLuaModule MOC_COMPAT_NET_LUA[];
extern const MocLuaModule MOC_COMPAT_OSS_LUA[];            /* oss_modules_embed.c */
extern int luaopen_LuaPanda(lua_State *L) __attribute__((weak));   /* Lua/luapanda */
extern int moc_load_compat_net_ftp(lua_State *L);
extern int moc_load_compat_net_curl(lua_State *L);
extern int moc_load_compat_net_http(lua_State *L);
extern int moc_load_compat_net_sz(lua_State *L);
extern int moc_load_compat_net_misc(lua_State *L);
extern int moc_load_compat_net_bit32(lua_State *L);
extern int moc_load_compat_net_ev(lua_State *L);
extern int moc_load_compat_net_appobj(lua_State *L);
extern int moc_load_compat_net_sockext(lua_State *L);
extern int moc_load_compat_net_wsgcd(lua_State *L);
extern int moc_load_compat_net_asyncreq(lua_State *L);
extern void moc_compat_net_ev(lua_State *L);                  /* net_ev.c */
/* C libraries of third_party. WEAK: a build without one of them gives a clear error at require. */
extern int luaopen_yaml(lua_State *L) __attribute__((weak));
extern int luaopen_zlib(lua_State *L) __attribute__((weak));
extern int luaopen_socket_unix(lua_State *L) __attribute__((weak));
extern int luaopen_socket_serial(lua_State *L) __attribute__((weak));
extern int luaopen_ssl_core(lua_State *L) __attribute__((weak));
extern int luaopen_brimworks_zip(lua_State *L) __attribute__((weak));
extern int luaopen_archive(lua_State *L) __attribute__((weak));
extern int luaopen_ssl_context(lua_State *L) __attribute__((weak));
extern int luaopen_ssl_x509(lua_State *L) __attribute__((weak));
extern int luaopen_ssl_config(lua_State *L) __attribute__((weak));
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
    for (int pack = 0; pack < 2; pack++) for (const MocLuaModule *m = pack ? MOC_COMPAT_OSS_LUA : MOC_COMPAT_NET_LUA; m->name; m++) {
        if (lua_getfield(L, 1, m->name) == LUA_TNIL) {
            lua_pushlightuserdata(L, (void *)(uintptr_t)m); lua_pushcclosure(L, module_open, 1); lua_setfield(L, 1, m->name);
        }
        lua_pop(L, 1);
    }
    return 0;
}
/* open(name): opens a C library. */
static int l_open(lua_State *L) {
    const struct { const char *name; lua_CFunction open; } LIB[] = {{"yaml", luaopen_yaml}, {"zlib", luaopen_zlib}, {"socket.unix", luaopen_socket_unix}, {"socket.serial", luaopen_socket_serial},
        {"zip", luaopen_brimworks_zip}, {"archive", luaopen_archive}, {"ssl.core", luaopen_ssl_core}, {"ssl.context", luaopen_ssl_context}, {"ssl.x509", luaopen_ssl_x509}, {"ssl.config", luaopen_ssl_config}, {"LuaPanda", luaopen_LuaPanda}};
    const char *name = luaL_checkstring(L, 1);
    if (lua_toboolean(L, 2)) { int has = 0; for (size_t i = 0; i < sizeof LIB / sizeof *LIB; i++) has |= !strcmp(LIB[i].name, name) && LIB[i].open; lua_pushboolean(L, has); return 1; }      /* only ask */
    for (size_t i = 0; i < sizeof LIB / sizeof *LIB; i++) if (!strcmp(LIB[i].name, name) && LIB[i].open) { lua_pushcfunction(L, LIB[i].open); lua_pushvalue(L, 1); lua_call(L, 1, 1); return 1; }
    return luaL_error(L, "module '%s': this build does not contain it", name);
}
/* load(name): the compiled chunk of net_<name>.lua. */
static int l_load(lua_State *L) {
    static const struct { const char *name; int (*load)(lua_State *); } PART[] = {{"ftp", moc_load_compat_net_ftp}, {"curl", moc_load_compat_net_curl}, {"http", moc_load_compat_net_http}, {"sz", moc_load_compat_net_sz}, {"misc", moc_load_compat_net_misc}, {"bit32", moc_load_compat_net_bit32}, {"ev", moc_load_compat_net_ev}, {"appobj", moc_load_compat_net_appobj}, {"sockext", moc_load_compat_net_sockext}, {"wsgcd", moc_load_compat_net_wsgcd}, {"asyncreq", moc_load_compat_net_asyncreq}};
    const char *name = luaL_checkstring(L, 1);
    for (size_t i = 0; i < sizeof PART / sizeof *PART; i++) if (!strcmp(PART[i].name, name)) return PART[i].load(L) ? lua_error(L) : 1;
    return luaL_error(L, "net: %s", name);
}
/* ---------- streamed requests (iOS/CompatNet.swift). WEAK: a build without that file has no streams. ---------- */
extern void *moc_host_net_open(const char *spec, const void *body, size_t n, void *session, char **err) __attribute__((weak));
extern int moc_host_net_poll(void *h, size_t limit, int *status, char **headers, unsigned char **data, size_t *n, char **err, int64_t *counts) __attribute__((weak));
extern void moc_host_net_close(void *h) __attribute__((weak));
extern void *moc_host_net_session(const char *spec) __attribute__((weak));
extern void moc_host_net_session_free(void *h) __attribute__((weak));
extern char *moc_host_net_mime(const char *ext) __attribute__((weak));
extern char *moc_host_net_cookies(const char *url, int remove) __attribute__((weak));
#include "HostPool.h"
#define REQ_MT "async_http_request_object"      /* the name the original gives it; its methods: net_asyncreq.lua */
#define SESSION_MT "proxy_session_object"
static int no_host(lua_State *L) { lua_pushnil(L); lua_pushliteral(L, "http: this build has no streaming host"); return 2; }
static int push_free(lua_State *L, char *s) { return moc_push_own(L, s, s ? strlen(s) : 0); }
/* net_open(spec JSON, body | nil, session | nil) -> request | nil, reason */
static int l_net_open(lua_State *L) {
    size_t n = 0; const char *spec = luaL_checkstring(L, 1), *body = luaL_optlstring(L, 2, NULL, &n);
    void **s = lua_isnoneornil(L, 3) ? NULL : luaL_checkudata(L, 3, SESSION_MT);
    if (!moc_host_net_open) return no_host(L);
    void **p = lua_newuserdatauv(L, sizeof *p, 0); *p = NULL; luaL_setmetatable(L, REQ_MT);
    char *err = NULL; *p = moc_host_net_open(spec, body, n, s ? *s : NULL, &err);
    if (*p) { free(err); return 1; }
    lua_pushnil(L); if (push_free(L, err ? err : strdup("http: cannot start the request"))) return lua_error(L); return 2;
}
/* request:poll(limit) -> ready, done, status, header lines | nil, data | nil, failure | nil, sent, to send, received, to receive */
static int l_req_poll(lua_State *L) {
    void **p = luaL_checkudata(L, 1, REQ_MT); lua_Integer limit = luaL_optinteger(L, 2, 1 << 20); luaL_argcheck(L, *p, 1, "closed request"); luaL_checkstack(L, 16, NULL);
    int status = -1; char *headers = NULL, *err = NULL; unsigned char *data = NULL; size_t n = 0; int64_t c[4] = {0};
    int r = moc_host_net_poll(*p, limit < 1 ? 1 : (size_t)limit, &status, &headers, &data, &n, &err, c);
    lua_pushboolean(L, r & 1); lua_pushboolean(L, r & 2); lua_pushinteger(L, status); int full = push_free(L, headers); full |= moc_push_own(L, data, n); full |= push_free(L, err);
    if (full) return luaL_error(L, "not enough memory");
    for (int i = 0; i < 4; i++) lua_pushinteger(L, (lua_Integer)c[i]);
    return 10;
}
static int l_req_close(lua_State *L) { void **p = luaL_checkudata(L, 1, REQ_MT); if (*p) { void *h = *p; *p = NULL; moc_host_net_close(h); } return 0; }
static int l_session(lua_State *L) {
    const char *spec = luaL_checkstring(L, 1); if (!moc_host_net_session) return no_host(L);
    void **p = lua_newuserdatauv(L, sizeof *p, 1); *p = NULL; luaL_setmetatable(L, SESSION_MT);
    *p = moc_host_net_session(spec); if (!*p) return luaL_error(L, "http: proxy session"); return 1;
}
static int l_session_gc(lua_State *L) { void **p = luaL_checkudata(L, 1, SESSION_MT); if (*p) { moc_host_net_session_free(*p); *p = NULL; } return 0; }
static int l_cookies(lua_State *L) {
    const char *url = luaL_checkstring(L, 1); char *s = moc_host_net_cookies ? moc_host_net_cookies(url, lua_toboolean(L, 2)) : NULL;
    if (push_free(L, s ? s : strdup(""))) return lua_error(L); return 1;
}
/* "png" -> "image/png"; nil when the system knows no type for it */
static int l_mime(lua_State *L) {
    const char *ext = luaL_checkstring(L, 1); char *s = moc_host_net_mime ? moc_host_net_mime(ext) : NULL;
    if (!s || !*s) { free(s); lua_pushnil(L); return 1; }
    if (push_free(L, s)) return lua_error(L); return 1;
}
static void http_types(lua_State *L) {                      /* leaves the metatable of proxy sessions in N.session_mt */
    static const luaL_Reg req[] = {{"poll", l_req_poll}, {"close", l_req_close}, {"__gc", l_req_close}, {"__close", l_req_close}, {NULL, NULL}};
    if (luaL_newmetatable(L, REQ_MT)) { luaL_setfuncs(L, req, 0); lua_pushvalue(L, -1); lua_setfield(L, -2, "__index"); lua_pushboolean(L, 0); lua_setfield(L, -2, "__metatable"); }
    lua_setfield(L, -2, "request_mt");
    if (luaL_newmetatable(L, SESSION_MT)) { lua_pushcfunction(L, l_session_gc); lua_setfield(L, -2, "__gc"); }
    lua_setfield(L, -2, "session_mt");
}
static const luaL_Reg FNS[] = {{"preload", l_preload}, {"load", l_load}, {"open", l_open}, {"net_open", l_net_open}, {"net_session", l_session}, {"net_cookies", l_cookies}, {"net_mime", l_mime}, {NULL, NULL}};
void moc_compat_net(lua_State *L) { luaL_setfuncs(L, FNS, 0); http_types(L); moc_compat_net_ev(L); }
