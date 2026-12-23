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
int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name) {
    const char *code = NULL; size_t length = 0;
    pthread_mutex_lock(&mu);
    for (int i = 0; i < count; i++) if (kept[i].source == source && kept[i].size == size) { code = kept[i].code; length = kept[i].length; break; }
    pthread_mutex_unlock(&mu);
    if (code) return luaL_loadbufferx(L, code, length, name, "b!");         /* never freed, so it can be read without the lock */
    int rc = luaL_loadbufferx(L, source, size, name, "t");
    if (rc) return rc;
    Bytes b = {0, 0, 0};
    if (lua_dump(L, add, &b, 0)) { free(b.p); return 0; }
    char *fit = realloc(b.p, b.n); if (fit) b.p = fit;
    pthread_mutex_lock(&mu);
    int known = count == CHUNKS;
    for (int i = 0; i < count && !known; i++) known = kept[i].source == source && kept[i].size == size;
    if (!known) { kept[count].source = source; kept[count].size = size; kept[count].name = name; kept[count].code = b.p; kept[count++].length = b.n; }
    pthread_mutex_unlock(&mu);
    if (known) free(b.p);
    return 0;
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
