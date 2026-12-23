/* Loads the parts of Lua/compat in order. */
#include "compat.h"
extern void moc_compat_std(lua_State *L);   /* strings, JSON, files, processes, debug, POSIX: adds natives to the table on the top of the stack */
extern int moc_load_compat_std(lua_State *L);
extern void moc_compat_net(lua_State *L);   /* HTTP, TLS, sockets, archives, event loop and the open source modules around them: adds natives to the table on the top of the stack */
extern int moc_load_compat_net(lua_State *L);
extern void moc_compat_ffi(lua_State *L);   /* ffi, alien, Objective-C runtime, dispatch, run loop, HID events: adds natives to the table on the top of the stack */
extern int moc_load_compat_ffi(lua_State *L);
extern void moc_compat_image(lua_State *L);   /* images, screen, OCR, models: adds natives to the table on the top of the stack */
extern int moc_load_compat_image(lua_State *L);
extern void moc_compat_system(lua_State *L);   /* applications, device settings, profiles, notifications, albums, contacts: adds natives to the table on the top of the stack */
extern int moc_load_compat_system(lua_State *L);
extern void moc_compat_input(lua_State *L);   /* touch, keys, on-screen elements, dialogs, web view: adds natives to the table on the top of the stack */
extern int moc_load_compat_input(lua_State *L);
extern void moc_compat_ts(lua_State *L);   /* TouchSprite style global names, pos, color: adds natives to the table on the top of the stack */
extern int moc_load_compat_ts(lua_State *L);
static const struct { const char *name; void (*natives)(lua_State *); int (*load)(lua_State *); } PARTS[] = {
    {"std", moc_compat_std, moc_load_compat_std},
    {"net", moc_compat_net, moc_load_compat_net},
    {"ffi", moc_compat_ffi, moc_load_compat_ffi},
    {"image", moc_compat_image, moc_load_compat_image},
    {"system", moc_compat_system, moc_load_compat_system},
    {"input", moc_compat_input, moc_load_compat_input},
    {"ts", moc_compat_ts, moc_load_compat_ts},
};
extern void moc_std_keep_globals(lua_State *L);
int moc_compat_open(lua_State *L, int p) {
    p = lua_absindex(L, p);
    for (size_t i = 0; i < sizeof PARTS / sizeof *PARTS; i++) {
        if (PARTS[i].load(L)) return 1;
        lua_pushvalue(L, p); lua_newtable(L); PARTS[i].natives(L);
        if (lua_pcall(L, 2, 0, 0)) return 1;
    }
    moc_std_keep_globals(L);
    lua_getglobal(L, "package");                                          /* errors name C functions after the script's modules, 'lfs.attributes': Lua/lauxlib.c */
    if (lua_istable(L, -1)) { lua_getfield(L, -1, "loaded"); lua_setfield(L, LUA_REGISTRYINDEX, "moc.loaded"); }
    lua_pop(L, 1);
    return 0;
}
/* Sources compiled ahead of the first run, besides the parts themselves. */
extern int moc_load_compat_ts_body(lua_State *L);
static int (*const LATE[])(lua_State *) = {moc_load_compat_ts_body};
void moc_compat_warm(lua_State *L) {
    for (size_t i = 0; i < sizeof PARTS / sizeof *PARTS; i++) { PARTS[i].load(L); lua_settop(L, 0); }
    for (size_t i = 0; i < sizeof LATE / sizeof *LATE; i++) { LATE[i](L); lua_settop(L, 0); }
}
extern void moc_std_leave(lua_State *L);
extern void moc_compat_ts_leave(lua_State *L);
extern void moc_compat_net_leave(void);
extern void moc_compat_input_leave(void);
static void input_leave(lua_State *L) { (void)L; moc_compat_input_leave(); }
static void net_leave(lua_State *L) { (void)L; moc_compat_net_leave(); }
extern void moc_compat_ffi_leave(lua_State *L);                           /* last: ends every callback thread of the script */
static void (*const LEAVE[])(lua_State *) = {moc_compat_ts_leave, net_leave, input_leave, moc_std_leave, moc_compat_ffi_leave};
void moc_compat_leave(lua_State *L) { for (size_t i = 0; i < sizeof LEAVE / sizeof *LEAVE; i++) LEAVE[i](L); }
