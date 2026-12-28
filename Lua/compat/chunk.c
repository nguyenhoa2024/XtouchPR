/* moc_chunk_load: loads Lua source that is part of the program. Every script run builds a new Lua state and would parse some hundred kilobytes again; the compiled form of the
   first run is kept in memory and used from then on. Only for sources inside the binary: scripts of the user never come through here. */
#include "compat.h"
#include <pthread.h>
#include <stdlib.h>
#include <string.h>
typedef struct { const void *source; size_t size; char *code; size_t length; const char *name; } Chunk;
typedef struct { char *p; size_t n, cap; } Bytes;
enum { CHUNKS = 128 };
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static Chunk kept[CHUNKS];
static int count;

static int add(lua_State *L, const void *p, size_t n, void *ud) {
    Bytes *b = ud; (void)L;
    if (b->n + n > b->cap) {
        size_t cap = b->cap ? b->cap : 4096;
        while (cap < b->n + n) cap *= 2;
        char *q = realloc(b->p, cap);
        if (!q) return 1;
        b->p = q; b->cap = cap;
    }
    if (n) memcpy(b->p + b->n, p, n);
    b->n += n;
    return 0;
}
/* The global names as the program's own Lua sees them. A script may keep whatever it likes in `type`, `json`, `app`, `file`, `next`…: the functions of the original do not notice, so the parts here
   must not either. ready 0: before the first part is loaded, all of them get one table that passes everything on to _G; 1: every library is in place, from now on names that exist are read from a
   copy. What a part assigns goes to _G as before, a name that came later is found there, and so are the folders (XXT_RES_PATH…) and _MOC_…, which may be set for us. */
#define PARTS_ENV "moc.parts.env"
static void library(lua_State *L) {                                          /* key, value: for a library of Lua itself a copy takes the place of the value: the script may replace string.format or table.concat too */
    static const char *const own[] = {"string", "table", "math", "utf8", "coroutine", "os", "io"}; int k = 0;
    if (lua_type(L, -2) != LUA_TSTRING || !lua_istable(L, -1)) return;
    while (k < 7 && strcmp(own[k], lua_tostring(L, -2))) k++;
    if (k == 7) return;
    lua_newtable(L); lua_pushnil(L);
    while (lua_next(L, -3)) { lua_pushvalue(L, -2); lua_insert(L, -2); lua_rawset(L, -4); }
    lua_createtable(L, 0, 1); lua_pushvalue(L, -3); lua_setfield(L, -2, "__index"); lua_setmetatable(L, -2); lua_replace(L, -2);
}
void moc_chunk_globals(lua_State *L, int ready) {
    if (!ready) { lua_newtable(L); lua_createtable(L, 0, 2); lua_pushglobaltable(L); lua_pushvalue(L, -1); lua_setfield(L, -3, "__index"); lua_setfield(L, -2, "__newindex"); lua_setmetatable(L, -2); lua_setfield(L, LUA_REGISTRYINDEX, PARTS_ENV); return; }
    int top = lua_gettop(L); if (lua_getfield(L, LUA_REGISTRYINDEX, PARTS_ENV) != LUA_TTABLE || !lua_getmetatable(L, -1)) { lua_settop(L, top); return; }
    lua_newtable(L); lua_pushglobaltable(L); lua_pushnil(L);
    while (lua_next(L, -2)) { const char *k = lua_type(L, -2) == LUA_TSTRING ? lua_tostring(L, -2) : ""; if (!strncmp(k, "XXT_", 4) || !strncmp(k, "_MOC_", 5)) { lua_pop(L, 1); continue; } library(L); lua_pushvalue(L, -2); lua_insert(L, -2); lua_rawset(L, -5); }
    lua_createtable(L, 0, 1); lua_insert(L, -2); lua_setfield(L, -2, "__index"); lua_setmetatable(L, -2); lua_setfield(L, -2, "__index"); lua_settop(L, top);
}
static int own_globals(lua_State *L, const char *name) {
    if (!strcmp(name, "@LuaPanda.lua")) return 0;                           /* a debugger works on the script's own names: coroutine.create becomes its own, so that break points in coroutines are hit */
    if (lua_getfield(L, LUA_REGISTRYINDEX, PARTS_ENV) != LUA_TTABLE || !lua_setupvalue(L, -2, 1)) lua_pop(L, 1); return 0; }
int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name) {
    const char *code = NULL; size_t length = 0;
    pthread_mutex_lock(&mu);
    for (int i = 0; i < count; i++) if (kept[i].source == source && kept[i].size == size) { code = kept[i].code; length = kept[i].length; break; }
    pthread_mutex_unlock(&mu);
    if (code) { int rc = luaL_loadbufferx(L, code, length, name, "b!"); return rc ? rc : own_globals(L, name); }         /* never freed, so it can be read without the lock */
    int rc = luaL_loadbufferx(L, source, size, name, "t");
    if (rc) return rc;
    Bytes b = {0, 0, 0};
    if (lua_dump(L, add, &b, 0)) { free(b.p); return own_globals(L, name); }
    char *fit = realloc(b.p, b.n); if (fit) b.p = fit;
    pthread_mutex_lock(&mu);
    int known = count == CHUNKS;
    for (int i = 0; i < count && !known; i++) known = kept[i].source == source && kept[i].size == size;
    if (!known) { kept[count].source = source; kept[count].size = size; kept[count].name = name; kept[count].code = b.p; kept[count++].length = b.n; }
    pthread_mutex_unlock(&mu);
    if (known) free(b.p);
    return own_globals(L, name);
}
/* 1: `source` (lua_Debug) is a chunk of the program itself, "=name". Debuggers must not look into it. */
int moc_chunk_known(const char *source) {
    int known = 0;
    if (!source || *source != '=') return 0;
    pthread_mutex_lock(&mu);
    for (int i = 0; i < count && !known; i++) known = !strcmp(kept[i].name, source);
    pthread_mutex_unlock(&mu);
    return known;
}
