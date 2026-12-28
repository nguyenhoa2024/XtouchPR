/* Open source modules of the original, built from their upstream sources in third_party: LuaFileSystem 1.8.0, bit32 of Lua 5.3.6, lua-zlib (lua-cjson: std_cjson.c).
   Plus raw deflate, LZMA (liblzma of the system, looked up at run time) and CRC-32 for string.*. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <assert.h>
#include <ctype.h>
#include <dirent.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <float.h>
#include <limits.h>
#include <math.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <utime.h>
#include <sys/param.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <zlib.h>
#include "mocpath.h"                                         /* after every system header */
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
#include "compat/std.h"

#ifndef __APPLE__
/* The test builds do not link zlib: take it from the system library. */
static void *zdl(const char *name) {
    static void *h; if (!h) h = dlopen("libz.so.1", RTLD_NOW);
    void *f = h ? dlsym(h, name) : NULL; if (!f) { fprintf(stderr, "zlib: %s missing\n", name); abort(); } return f;
}
#define Z(ret, name, ...) ((ret (*)(__VA_ARGS__))zdl(#name))
#undef deflateInit2
#undef inflateInit2
#define deflateInit2(s, l, m, w, e, t) Z(int, deflateInit2_, z_streamp, int, int, int, int, int, const char *, int)(s, l, m, w, e, t, ZLIB_VERSION, (int)sizeof(z_stream))
#define inflateInit2(s, w) Z(int, inflateInit2_, z_streamp, int, const char *, int)(s, w, ZLIB_VERSION, (int)sizeof(z_stream))
static int zp_deflate(z_streamp s, int f) { return ((__typeof__(&deflate))zdl("deflate"))(s, f); }
static int zp_inflate(z_streamp s, int f) { return ((__typeof__(&inflate))zdl("inflate"))(s, f); }
static int zp_deflateEnd(z_streamp s) { return ((__typeof__(&deflateEnd))zdl("deflateEnd"))(s); }
static int zp_inflateEnd(z_streamp s) { return ((__typeof__(&inflateEnd))zdl("inflateEnd"))(s); }
static const char * zp_zlibVersion(void) { return ((__typeof__(&zlibVersion))zdl("zlibVersion"))(); }
static uLong zp_adler32(uLong a, const Bytef *b, uInt n) { return ((__typeof__(&adler32))zdl("adler32"))(a, b, n); }
static uLong zp_crc32(uLong a, const Bytef *b, uInt n) { return ((__typeof__(&crc32))zdl("crc32"))(a, b, n); }
static uLong zp_adler32_combine(uLong a, uLong b, z_off_t n) { return ((__typeof__(&adler32_combine))zdl("adler32_combine"))(a, b, n); }
static uLong zp_crc32_combine(uLong a, uLong b, z_off_t n) { return ((__typeof__(&crc32_combine))zdl("crc32_combine"))(a, b, n); }
#define deflate zp_deflate
#define inflate zp_inflate
#define deflateEnd zp_deflateEnd
#define inflateEnd zp_inflateEnd
#define zlibVersion zp_zlibVersion
#define adler32 zp_adler32
#define crc32 zp_crc32
#define adler32_combine zp_adler32_combine
#define crc32_combine zp_crc32_combine
#endif

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic ignored "-Wunused-variable"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wmissing-field-initializers"
#define LUA_COMPAT_BITLIB
#include "../../third_party/lua-bit32/lbitlib.c"
#undef _LARGEFILE64_SOURCE
#define STAT_FUNC mp_stat
#define LSTAT_FUNC mp_lstat
#include "../../third_party/luafilesystem/lfs.c"
/* its error texts carry __FILE__: the original says "lua-zlib/lua_zlib.c", not a folder of the machine that built the application */
#pragma GCC diagnostic ignored "-Wbuiltin-macro-redefined"
#undef __FILE__
#define __FILE__ "lua-zlib/lua_zlib.c"
#include "../../third_party/lua-zlib/lua_zlib.c"
#undef __FILE__
#define __FILE__ "std_libs.c"
#pragma GCC diagnostic pop

/* ---------- string.deflate / inflate: raw deflate streams, no header ---------- */
static int l_deflate(lua_State *L) {
    size_t n; const char *s = luaL_checklstring(L, 1, &n);
    if (!n || n > UINT_MAX / 2) { lua_pushnil(L); lua_pushliteral(L, "deflate failed"); return 2; }
    luaL_Buffer b; z_stream z; memset(&z, 0, sizeof z);
    size_t cap = n + n / 1000 + 64; char *out = luaL_buffinitsize(L, &b, cap);          /* allocated before zlib: an out of memory error leaks nothing */
    if (deflateInit2(&z, Z_DEFAULT_COMPRESSION, Z_DEFLATED, -15, 8, Z_DEFAULT_STRATEGY) != Z_OK) { lua_pushnil(L); lua_pushliteral(L, "deflate failed"); return 2; }
    z.next_in = (Bytef *)(uintptr_t)s; z.next_out = (Bytef *)out; z.avail_out = (uInt)cap;
    int r = Z_OK, ended = 0;
    for (size_t left = n; r == Z_OK && !(ended = moc_host_should_stop());) { uInt k = left > 1u << 18 ? 1u << 18 : (uInt)left; left -= k; z.avail_in = k; r = deflate(&z, left ? Z_NO_FLUSH : Z_FINISH); }      /* pieces: Stop */
    size_t got = cap - z.avail_out; deflateEnd(&z);
    if (ended) moc_lua_poll(L);
    if (r != Z_STREAM_END) { lua_pushnil(L); lua_pushliteral(L, "deflate failed"); return 2; }
    luaL_pushresultsize(&b, got); return 1;
}
#define INFLATE_MAX ((size_t)128 << 20)
typedef struct { z_stream z; int open; char *buf; } Inf;
static int inf_gc(lua_State *L) { Inf *i = luaL_checkudata(L, 1, "moc.std.inflate"); if (i->open) { inflateEnd(&i->z); i->open = 0; } free(i->buf); i->buf = NULL; return 0; }
static int l_inflate(lua_State *L) {                          /* a text that breaks off gives what could be read, one that is wrong nothing: as the original */
    size_t n; const char *s = luaL_checklstring(L, 1, &n);
    if (n > UINT_MAX / 2) { lua_pushnil(L); lua_pushliteral(L, "inflate failed"); return 2; }
    Inf *i = lua_newuserdatauv(L, sizeof *i, 0); memset(i, 0, sizeof *i);
    if (luaL_newmetatable(L, "moc.std.inflate")) { lua_pushcfunction(L, inf_gc); lua_setfield(L, -2, "__gc"); }
    lua_setmetatable(L, -2);
    if (inflateInit2(&i->z, -15) != Z_OK) { lua_pushnil(L); lua_pushliteral(L, "inflate failed"); return 2; }
    i->open = 1; i->z.next_in = (Bytef *)(uintptr_t)s; i->z.avail_in = (uInt)n;
    size_t cap = n * 4 + 256, len = 0; int r; if (cap > INFLATE_MAX) cap = INFLATE_MAX;
    do {
        char *p = realloc(i->buf, cap); if (!p) return luaL_error(L, "not enough memory");
        i->buf = p; i->z.next_out = (Bytef *)p + len; i->z.avail_out = (uInt)(cap - len);
        r = inflate(&i->z, Z_SYNC_FLUSH); len = cap - i->z.avail_out;
        if (r != Z_OK && r != Z_STREAM_END && r != Z_BUF_ERROR) { lua_pushnil(L); lua_pushliteral(L, "inflate failed"); return 2; }
        if (i->z.avail_out) break;
        if (cap > INFLATE_MAX) { lua_pushnil(L); lua_pushliteral(L, "inflate failed: more than 128 MiB"); return 2; }
        cap *= 2; moc_lua_poll(L);
    } while (r == Z_OK || r == Z_BUF_ERROR);
    lua_pushlstring(L, i->buf, len); return 1;
}
static uint32_t crc_t[256];
static void crc_make(void) { for (uint32_t i = 0; i < 256; i++) { uint32_t c = i; for (int k = 0; k < 8; k++) c = c & 1 ? 0xedb88320u ^ c >> 1 : c >> 1; crc_t[i] = c; } }
static int l_crc32(lua_State *L) {
    static pthread_once_t once = PTHREAD_ONCE_INIT; pthread_once(&once, crc_make);
    size_t n; const char *s = luaL_checklstring(L, 1, &n); uint32_t c = ~(uint32_t)luaL_optinteger(L, 2, 0);
#ifdef __APPLE__
    for (c = ~c; n;) { uInt k = n > 1u << 30 ? 1u << 30 : (uInt)n; c = (uint32_t)crc32(c, (const Bytef *)s, k); s += k; n -= k; }          /* the system's: by instructions of the processor */
    c = ~c;
#endif
    for (size_t i = 0; i < n; i++) c = crc_t[(c ^ (unsigned char)s[i]) & 255] ^ c >> 8;
    lua_pushinteger(L, (lua_Integer)(~c & 0xffffffffu)); return 1;
}

/* ---------- LZMA: liblzma is in every iOS (/usr/lib/liblzma.5.dylib) but not in the SDK, so its stable public ABI (lzma/base.h, lzma/container.h, public domain) is declared here ---------- */
typedef struct { const uint8_t *next_in; size_t avail_in; uint64_t total_in; uint8_t *next_out; size_t avail_out; uint64_t total_out; const void *allocator; void *internal; void *r1, *r2, *r3, *r4; uint64_t i1, i2; size_t i3, i4; int e1, e2; } LzStream;
enum { LZ_OK = 0, LZ_END = 1, LZ_RUN = 0, LZ_FINISH = 3 };
static struct { int ready; int (*encoder)(LzStream *, const void *), (*decoder)(LzStream *, uint64_t, uint32_t), (*code)(LzStream *, int); unsigned char (*preset)(void *, uint32_t); void (*end)(LzStream *); int (*easy)(LzStream *, uint32_t, int); } LZ;
static pthread_once_t lz_once = PTHREAD_ONCE_INIT;
static void lz_load(void) {
#ifdef __APPLE__
    void *h = dlopen("/usr/lib/liblzma.5.dylib", RTLD_NOW | RTLD_LOCAL);
#else
    void *h = dlopen("liblzma.so.5", RTLD_NOW | RTLD_LOCAL);
#endif
    if (!h) return;
    *(void **)&LZ.encoder = dlsym(h, "lzma_alone_encoder"); *(void **)&LZ.decoder = dlsym(h, "lzma_auto_decoder"); *(void **)&LZ.code = dlsym(h, "lzma_code");
    *(void **)&LZ.preset = dlsym(h, "lzma_lzma_preset"); *(void **)&LZ.end = dlsym(h, "lzma_end"); *(void **)&LZ.easy = dlsym(h, "lzma_easy_encoder");
    LZ.ready = LZ.encoder && LZ.decoder && LZ.code && LZ.preset && LZ.end;
}
typedef struct { LzStream s; int open; char *buf; } Lz;
static int lz_gc(lua_State *L) { Lz *z = luaL_checkudata(L, 1, "moc.std.lzma"); if (z->open) { LZ.end(&z->s); z->open = 0; } free(z->buf); z->buf = NULL; return 0; }
static int lz_run(lua_State *L, int decode, int file) {          /* file: the .xz format, when reading also several streams one behind the other */
    size_t n; const char *s = luaL_checklstring(L, 1, &n); lua_Integer level = decode ? 0 : luaL_optinteger(L, 2, 6);
    pthread_once(&lz_once, lz_load);
    if (!LZ.ready) { lua_pushnil(L); lua_pushliteral(L, "liblzma is not available on this system"); return 2; }
    Lz *z = lua_newuserdatauv(L, sizeof *z, 0); memset(z, 0, sizeof *z);
    if (luaL_newmetatable(L, "moc.std.lzma")) { lua_pushcfunction(L, lz_gc); lua_setfield(L, -2, "__gc"); }
    lua_setmetatable(L, -2);
    int r; union { unsigned char b[1024]; uint64_t align; } opt; memset(&opt, 0, sizeof opt);
    if (decode) r = LZ.decoder(&z->s, UINT64_MAX, file ? 8 : 0);
    else if (file) { if (!LZ.easy) { lua_pushnil(L); lua_pushliteral(L, "liblzma is not available on this system"); return 2; } r = LZ.easy(&z->s, (uint32_t)level, 4); }
    else { if (level < 0 || level > UINT32_MAX || LZ.preset(opt.b, (uint32_t)level)) { lua_pushnil(L); lua_pushliteral(L, ""); return 2; } r = LZ.encoder(&z->s, opt.b); }
    z->open = 1;
    if (r != LZ_OK) { lua_pushnil(L); lua_pushfstring(L, "%d", r); return 2; }
    z->s.next_in = (const uint8_t *)s; z->s.avail_in = n;
    size_t cap = decode ? n * 4 + 4096 : n + n / 3 + 512, len = 0; int act = LZ_RUN;
    for (;;) {
        char *p = realloc(z->buf, cap); if (!p) return luaL_error(L, "not enough memory");
        z->buf = p; z->s.next_out = (uint8_t *)p + len; z->s.avail_out = cap - len;
        size_t in = z->s.avail_in; if (in > 1 << 20) z->s.avail_in = 1 << 20;            /* slices: Stop works while a large input is packed */
        size_t part = z->s.avail_in;
        r = LZ.code(&z->s, act); z->s.avail_in += in - part; len = cap - z->s.avail_out;
        if (r == LZ_END) break;
        if (r != LZ_OK && !(r == 10 && !z->s.avail_out)) { if (r == 10 && act == LZ_RUN) { act = LZ_FINISH; continue; } lua_pushnil(L); if (file) lua_pushfstring(L, "%d;%d", r, act); else lua_pushliteral(L, ""); if (!file) return 2; lua_pushlstring(L, z->buf, len); return 3; }
        if (!z->s.avail_out) { if (cap > INFLATE_MAX * 2) { lua_pushnil(L); lua_pushliteral(L, "result too large"); return 2; } cap *= 2; }
        else if (!z->s.avail_in) act = LZ_FINISH;
        moc_lua_poll(L);
    }
    lua_pushlstring(L, z->buf, len); return 1;
}
static int l_lzma(lua_State *L) { return lz_run(L, 0, 0); }
static int l_unlzma(lua_State *L) { return lz_run(L, 1, 0); }
static int l_xz(lua_State *L) { return lz_run(L, 0, 1); }
static int l_unxz(lua_State *L) { return lz_run(L, 1, 1); }

extern int luaopen_cjson(lua_State *L), luaopen_cjson_safe(lua_State *L);   /* std_cjson.c */
void moc_std_libs(lua_State *L) {
    static const luaL_Reg fns[] = {{"cjson", luaopen_cjson}, {"cjson_safe", luaopen_cjson_safe}, {"lfs", luaopen_lfs}, {"bit32", luaopen_bit32}, {"zlib", luaopen_zlib},
        {"deflate", l_deflate}, {"inflate", l_inflate}, {"crc32", l_crc32}, {"lzma", l_lzma}, {"unlzma", l_unlzma}, {"xz", l_xz}, {"unxz", l_unxz}, {NULL, NULL}};
    luaL_setfuncs(L, fns, 0);
}
