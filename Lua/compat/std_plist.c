#ifndef _DEFAULT_SOURCE
#define _DEFAULT_SOURCE
#endif
/* Property lists at the speed of C: what plist.load, plist.read, plist.dump and plist.write (handbook.lua) do with ordinary data. Whatever is not ordinary (comments inside texts, 128 bit numbers,
   wrapped values, objects with a metatable, cycles, every error) gives no result: then the functions in Lua, which define the behaviour, do the work. No code of the script runs in here. */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "compat.h"
#include "compat/std.h"

enum { XML_DEPTH = 64, BIN_DEPTH = 100, MANY = 2000000 };     /* limits of the functions in Lua */

/* ---------- output: a userdata in stack slot `slot`, replaced by a larger one when full ---------- */
typedef struct { lua_State *L; int slot, xml, arr, jarr; char *p; size_t n, cap, count; uint64_t *at; size_t objects, ref; } Out;
static void grow(Out *o, size_t more) {
    size_t cap = o->cap * 2; while (cap < o->n + more) cap *= 2;
    char *q = lua_newuserdatauv(o->L, cap, 0); memcpy(q, o->p, o->n); lua_replace(o->L, o->slot); o->p = q; o->cap = cap;
}
static inline char *room(Out *o, size_t more) { if (o->cap - o->n < more) grow(o, more); return o->p + o->n; }
static inline void add(Out *o, const char *s, size_t n) { memcpy(room(o, n), s, n); o->n += n; }
#define ADD(o, s) add(o, s, sizeof(s) - 1)
static void big(Out *o, uint64_t v, size_t w) { unsigned char *q = (unsigned char *)room(o, w); for (size_t i = 0; i < w; i++) q[i] = (unsigned char)(v >> (8 * (w - 1 - i))); o->n += w; }

/* ---------- text ---------- */
enum { PLAIN = 1, UTF8 = 2, CONTROL = 4, ESCAPE = 8, ZERO = 16, BAD = 32 };      /* PLAIN: ASCII only; CONTROL: XML cannot hold it; ZERO: a NUL, or the character the functions in Lua use for it */
static int kind_of(const char *str, size_t n) {
    static const unsigned char C[128] = {ZERO, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0, 4, 4, ESCAPE, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, ['&'] = ESCAPE, ['<'] = ESCAPE, ['>'] = ESCAPE};      /* 4 = CONTROL */
    const unsigned char *s = (const unsigned char *)str; int k = 0;
    for (size_t i = 0; i < n;) {
        unsigned c = s[i]; if (c < 128) { k |= C[c]; i++; continue; }
        size_t m = c >= 0xC2 && c < 0xE0 ? 1 : c >= 0xE0 && c < 0xF0 ? 2 : c >= 0xF0 && c < 0xF5 ? 3 : 0; if (!m || n - i <= m) return BAD;
        uint32_t v = c & (0x3F >> m); for (size_t j = 1; j <= m; j++) { if ((s[i + j] & 0xC0) != 0x80) return BAD; v = v << 6 | (s[i + j] & 0x3F); }
        if ((m == 2 && v < 0x800) || (m == 3 && (v < 0x10000 || v > 0x10FFFF))) return BAD;                    /* surrogates pass, as in utf8.len here */
        if (v == 0xFFFE || v == 0xFFFF) k |= CONTROL;
        if (v == 0xF0000) k |= ZERO;
        k |= UTF8; i += m + 1;
    }
    return k & UTF8 ? k : k | PLAIN;
}
static size_t put_utf8(char *q, uint32_t c) {
    if (c < 0x80) { q[0] = (char)c; return 1; }
    if (c < 0x800) { q[0] = (char)(0xC0 | c >> 6); q[1] = (char)(0x80 | (c & 63)); return 2; }
    if (c < 0x10000) { q[0] = (char)(0xE0 | c >> 12); q[1] = (char)(0x80 | (c >> 6 & 63)); q[2] = (char)(0x80 | (c & 63)); return 3; }
    q[0] = (char)(0xF0 | c >> 18); q[1] = (char)(0x80 | (c >> 12 & 63)); q[2] = (char)(0x80 | (c >> 6 & 63)); q[3] = (char)(0x80 | (c & 63)); return 4;
}
static inline int digit(int c) { return c >= '0' && c <= '9'; }
static inline int space(int c) { return c == ' ' || c == '\t' || c == '\r' || c == '\n'; }

/* A date as the original shows it: "Date<|:|>2024-01-02T03:04:05.000Z". 1: d = its 19 characters. */
#define DATE "Date<|:|>"
static int is_date(const char *s, size_t n, const char **d) {
    size_t i = sizeof DATE - 1; if (n < i + 20 || memcmp(s, DATE, i)) return 0;
    const char *t = s + i, *want = "dddd-dd-ddTdd:dd:dd"; for (size_t k = 0; k < 19; k++) if (want[k] == 'd' ? !digit(t[k]) : t[k] != want[k]) return 0;
    i += 19; if (s[i] == '.') i++;
    while (i < n && digit(s[i])) i++;
    *d = t; return i + 1 == n && s[i] == 'Z';
}
static int num_at(const char *s, int n) { int v = 0; while (n--) v = v * 10 + (*s++ - '0'); return v; }
static double seconds(const char *d) {                       /* since 2001 */
    int64_t y = num_at(d, 4), m = num_at(d + 5, 2), day = num_at(d + 8, 2); if (m <= 2) y--;
    int64_t era = (y >= 0 ? y : y - 399) / 400, yoe = y - era * 400, doy = (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + day - 1;
    return (double)((era * 146097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719468) * 86400 + num_at(d + 11, 2) * 3600 + num_at(d + 14, 2) * 60 + num_at(d + 17, 2) - 978307200);
}

/* ---------- writing ---------- */
static void indent(Out *o, int depth) { memset(room(o, (size_t)depth), '\t', (size_t)depth); o->n += (size_t)depth; }
static void escaped(Out *o, const char *s, size_t n, int kind) {
    if (!(kind & ESCAPE)) { add(o, s, n); return; }
    for (size_t i = 0; i < n; i++) switch (s[i]) { case '&': ADD(o, "&amp;"); break; case '<': ADD(o, "&lt;"); break; case '>': ADD(o, "&gt;"); break; case '\r': ADD(o, "&#13;"); break; default: *room(o, 1) = s[i]; o->n++; }
}
static void data_lines(Out *o, const char *str, size_t n, int depth) {
    static const char B[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; const unsigned char *s = (const unsigned char *)str;
    size_t w = 76 - 8 * depth < 16 ? 16 : (size_t)(76 - 8 * depth), col = 0; ADD(o, "<data>\n");
    for (size_t i = 0; i < n; i += 3) {
        uint32_t v = (uint32_t)s[i] << 16 | (i + 1 < n ? (uint32_t)s[i + 1] << 8 : 0) | (i + 2 < n ? s[i + 2] : 0); char q[4] = {B[v >> 18], B[v >> 12 & 63], i + 1 < n ? B[v >> 6 & 63] : '=', i + 2 < n ? B[v & 63] : '='};
        for (int k = 0; k < 4; k++) { if (!col) indent(o, depth); *room(o, 1) = q[k]; o->n++; if (++col == w) { ADD(o, "\n"); col = 0; } }
    }
    if (col) ADD(o, "\n");
    indent(o, depth); ADD(o, "</data>\n");
}
static void size_field(Out *o, unsigned hi, size_t n) {
    if (n < 15) { big(o, hi | n, 1); return; }
    big(o, hi | 15, 1); if (n < 0x100) { big(o, 0x10, 1); big(o, n, 1); } else if (n < 0x10000) { big(o, 0x11, 1); big(o, n, 2); } else if (n <= 0xFFFFFFFF) { big(o, 0x12, 1); big(o, n, 4); } else { big(o, 0x13, 1); big(o, n, 8); }
}
static void text_object(Out *o, const char *s, size_t n, int kind) {
    if (kind & PLAIN) { size_field(o, 0x50, n); add(o, s, n); return; }
    size_t u = 0; for (size_t i = 0; i < n; i++) u += ((s[i] & 0xC0) != 0x80) + ((s[i] & 0xF8) == 0xF0);
    size_field(o, 0x60, u); unsigned char *q = (unsigned char *)room(o, 2 * u); const unsigned char *t = (const unsigned char *)s, *e = t + n; o->n += 2 * u;
    while (t < e) {
        uint32_t c = *t++; if (c >= 0xF0) { c = (c & 7) << 18 | (t[0] & 63u) << 12 | (t[1] & 63u) << 6 | (t[2] & 63u); t += 3; } else if (c >= 0xE0) { c = (c & 15) << 12 | (t[0] & 63u) << 6 | (t[1] & 63u); t += 2; } else if (c >= 0xC0) { c = (c & 31) << 6 | (t[0] & 63u); t++; }
        if (c > 0xFFFF) { uint32_t h = 0xD800 + ((c - 0x10000) >> 10); *q++ = (unsigned char)(h >> 8); *q++ = (unsigned char)h; c = 0xDC00 + ((c - 0x10000) & 0x3FF); }
        *q++ = (unsigned char)(c >> 8); *q++ = (unsigned char)c;
    }
}
static inline int left_out(int t) { return t == LUA_TFUNCTION || t == LUA_TTHREAD || t == LUA_TNIL; }
/* The table on the top: 1 = an array, 0 = a dictionary with text as keys, -1 = something for the functions in Lua. n = number of its keys. */
static int shape(Out *o, size_t *n) {
    lua_State *L = o->L; int list = 1; *n = 0;
    if (lua_getmetatable(L, -1)) { list = lua_rawequal(L, -1, o->arr) || lua_rawequal(L, -1, o->jarr); lua_pop(L, 1); if (!list) return -1; } else { lua_pushnil(L); list = lua_next(L, -2); if (!list) return 0; lua_pop(L, 2); }
    int text = 1, whole = 1;
    for (lua_pushnil(L); lua_next(L, -2); lua_pop(L, 1)) { ++*n; if (lua_type(L, -2) == LUA_TSTRING) whole = 0; else { text = 0; if (!lua_isinteger(L, -2) || lua_tointeger(L, -2) < 1) whole = 0; } if (!whole && !text) { lua_pop(L, 2); return -1; } }
    return whole;
}
typedef struct { const char *s; size_t n; } Key;
static int by_name(const void *a, const void *b) { return strcoll(((const Key *)a)->s, ((const Key *)b)->s); }      /* as "<" of Lua: no key has a NUL */
/* The keys of the dictionary on the top whose value is written, sorted, in a userdata pushed above it. NULL: a key only the functions in Lua can judge. */
static Key *keys_of(Out *o, size_t n, size_t *count) {
    lua_State *L = o->L; Key *k = lua_newuserdatauv(L, (n + !n) * sizeof *k, 0); size_t c = 0;
    for (lua_pushnil(L); lua_next(L, -3); lua_pop(L, 1)) if (!left_out(lua_type(L, -1)) && c < n) { k[c].s = lua_tolstring(L, -2, &k[c].n); if (memchr(k[c].s, 0, k[c].n)) { lua_pop(L, 2); return NULL; } c++; }
    qsort(k, c, sizeof *k, by_name); *count = c; return k;
}
static int write_xml(Out *o, int depth) {                    /* the value on the top; 0 = not possible here */
    lua_State *L = o->L; size_t n; if (depth > XML_DEPTH || ++o->count > MANY || !lua_checkstack(L, 8)) return 0;
    int t = lua_type(L, -1); if (t != LUA_TTABLE) indent(o, depth);
    if (t == LUA_TSTRING) {
        const char *s = lua_tolstring(L, -1, &n), *d; if (is_date(s, n, &d)) { ADD(o, "<date>"); add(o, d, 19); ADD(o, "Z</date>\n"); return 1; }
        int k = kind_of(s, n); if (k & (BAD | CONTROL)) { data_lines(o, s, n, depth); return 1; } if (k & ZERO) return 0;
        ADD(o, "<string>"); escaped(o, s, n, k); ADD(o, "</string>\n"); return 1;
    }
    if (t == LUA_TNUMBER) {
        char b[64]; int whole; lua_Integer i = lua_tointegerx(L, -1, &whole); if (whole) { o->n += (size_t)snprintf(room(o, 64), 64, "<integer>" LUA_INTEGER_FMT "</integer>\n", (LUAI_UACINT)i); return 1; }
        double v = lua_tonumber(L, -1); snprintf(b, sizeof b, "%.17g", v); if (v != v || v - v != 0) strcpy(b, v != v ? "nan" : v > 0 ? "+infinity" : "-infinity");
        ADD(o, "<real>"); add(o, b, strlen(b)); ADD(o, "</real>\n"); return 1;
    }
    if (t == LUA_TBOOLEAN) { if (lua_toboolean(L, -1)) ADD(o, "<true/>\n"); else ADD(o, "<false/>\n"); return 1; }
    if (t != LUA_TTABLE) return 0;
    int list = shape(o, &n); if (list < 0) return 0;
    indent(o, depth); size_t from = o->n;
    if (list) {
        lua_Integer len = (lua_Integer)lua_rawlen(L, -1); ADD(o, "<array>\n"); size_t empty = o->n;
        for (lua_Integer i = 1; i <= len; i++) { if (!left_out(lua_rawgeti(L, -1, i)) && !write_xml(o, depth + 1)) return 0; lua_pop(L, 1); }
        if (o->n == empty) { o->n = from; ADD(o, "<array/>\n"); return 1; }
        indent(o, depth); ADD(o, "</array>\n"); return 1;
    }
    size_t c; Key *k = keys_of(o, n, &c); if (!k) return 0;
    if (!c) { ADD(o, "<dict/>\n"); lua_pop(L, 1); return 1; }
    ADD(o, "<dict>\n");
    for (size_t i = 0; i < c; i++) {
        int q = kind_of(k[i].s, k[i].n); if (q & (BAD | CONTROL | ZERO)) return 0;
        indent(o, depth + 1); ADD(o, "<key>"); escaped(o, k[i].s, k[i].n, q); ADD(o, "</key>\n");
        lua_pushlstring(L, k[i].s, k[i].n); lua_rawget(L, -3); if (!write_xml(o, depth + 1)) return 0; lua_pop(L, 1);
    }
    lua_pop(L, 1); indent(o, depth); ADD(o, "</dict>\n"); return 1;
}
/* Number of objects of the value on the top; 0 = not possible here. */
static size_t objects(Out *o, int depth) {
    lua_State *L = o->L; size_t n, sum = 1, one; if (depth > BIN_DEPTH || ++o->count > MANY || !lua_checkstack(L, 8)) return 0;
    int t = lua_type(L, -1), list; if (t == LUA_TUSERDATA || t == LUA_TLIGHTUSERDATA) return 0; if (t != LUA_TTABLE) return 1;
    if ((list = shape(o, &n)) < 0) return 0;
    if (list) { lua_Integer len = (lua_Integer)lua_rawlen(L, -1); for (lua_Integer i = 1; i <= len; i++) { if (!left_out(lua_rawgeti(L, -1, i))) { if (!(one = objects(o, depth + 1))) return 0; sum += one; } lua_pop(L, 1); } return sum; }
    for (lua_pushnil(L); lua_next(L, -2); lua_pop(L, 1)) if (!left_out(lua_type(L, -1))) { if (!(one = objects(o, depth + 1))) return 0; sum += one + 1; }
    return sum;
}
static void refer(Out *o, size_t at, size_t i) { for (size_t k = 0; k < o->ref; k++) o->p[at + k] = (char)(i >> (8 * (o->ref - 1 - k))); }
static int write_bin(Out *o) {                               /* the value on the top; objects() has looked at it */
    lua_State *L = o->L; size_t n; o->at[o->objects++] = o->n; int t = lua_type(L, -1);
    if (t == LUA_TSTRING) {
        const char *s = lua_tolstring(L, -1, &n), *d; if (is_date(s, n, &d)) { double v = seconds(d); uint64_t b; memcpy(&b, &v, 8); big(o, 0x33, 1); big(o, b, 8); return 1; }
        int k = kind_of(s, n); if (k & BAD) { size_field(o, 0x40, n); add(o, s, n); } else text_object(o, s, n, k);
        return 1;
    }
    if (t == LUA_TNUMBER) {
        int whole; lua_Integer i = lua_tointegerx(L, -1, &whole);
        if (!whole) { double v = lua_tonumber(L, -1); uint64_t b; memcpy(&b, &v, 8); big(o, 0x23, 1); big(o, b, 8); return 1; }
        int w = i < 0 || i > 0xFFFFFFFFLL ? 3 : i > 0xFFFF ? 2 : i > 0xFF ? 1 : 0; big(o, 0x10 | (unsigned)w, 1); big(o, (uint64_t)i, (size_t)1 << w); return 1;
    }
    if (t == LUA_TBOOLEAN) { big(o, lua_toboolean(L, -1) ? 9 : 8, 1); return 1; }
    int list = shape(o, &n); if (list < 0) return 0;
    if (list) {
        lua_Integer len = (lua_Integer)lua_rawlen(L, -1); size_t c = 0; for (lua_Integer i = 1; i <= len; i++) { c += !left_out(lua_rawgeti(L, -1, i)); lua_pop(L, 1); }
        size_field(o, 0xA0, c); size_t at = o->n; room(o, c * o->ref); o->n += c * o->ref;
        for (lua_Integer i = 1; i <= len; i++) { if (!left_out(lua_rawgeti(L, -1, i))) { refer(o, at, o->objects); at += o->ref; if (!write_bin(o)) return 0; } lua_pop(L, 1); }
        return 1;
    }
    size_t c; Key *k = keys_of(o, n, &c); if (!k) return 0;
    size_field(o, 0xD0, c); size_t at = o->n; room(o, 2 * c * o->ref); o->n += 2 * c * o->ref;
    for (size_t i = 0; i < c; i++) {
        int q = kind_of(k[i].s, k[i].n); if (q & BAD) return 0;
        refer(o, at + i * o->ref, o->objects); o->at[o->objects++] = o->n; text_object(o, k[i].s, k[i].n, q);
        refer(o, at + (c + i) * o->ref, o->objects); lua_pushlstring(L, k[i].s, k[i].n); lua_rawget(L, -3); if (!write_bin(o)) return 0; lua_pop(L, 1);
    }
    lua_pop(L, 1); return 1;
}
static size_t width(uint64_t max) { size_t w = 1; while (w < 8 && (uint64_t)1 << (w * 8) <= max) w++; return w; }
/* plist_dump(table, binary, plist.array_mt, json.array_mt) -> text, or nothing */
static int l_dump(lua_State *L) {
    luaL_checktype(L, 1, LUA_TTABLE); lua_settop(L, 4); Out o = {.L = L, .slot = 5, .xml = !lua_toboolean(L, 2), .arr = 3, .jarr = 4, .cap = 4096}; o.p = lua_newuserdatauv(L, o.cap, 0);
    if (o.xml) {
        ADD(&o, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n");
        lua_pushvalue(L, 1); if (!write_xml(&o, 0)) return 0;
        ADD(&o, "</plist>\n"); lua_pushlstring(L, o.p, o.n); return 1;
    }
    lua_pushvalue(L, 1); size_t n = objects(&o, 0); if (!n) return 0;
    o.at = lua_newuserdatauv(L, n * sizeof *o.at, 0); o.ref = width(n - 1); ADD(&o, "bplist00"); lua_pushvalue(L, 1); if (!write_bin(&o) || o.objects != n) return 0;
    uint64_t table = o.n; size_t w = width(table); for (size_t i = 0; i < n; i++) big(&o, o.at[i], w);
    big(&o, 0, 6); big(&o, w, 1); big(&o, o.ref, 1); big(&o, n, 8); big(&o, 0, 8); big(&o, table, 8);
    lua_pushlstring(L, o.p, o.n); return 1;
}

/* ---------- reading ---------- */
typedef struct { lua_State *L; const char *s, *e; int arr, date; size_t made, off, ref, n; uint64_t table; } In;      /* s: next character of XML, or the first one of a binary list */
static void as_array(In *in) { lua_pushvalue(in->L, in->arr); lua_setmetatable(in->L, -2); }
static const char *find(const char *s, const char *e, const char *w, size_t n) { while ((size_t)(e - s) >= n) { s = memchr(s, *w, (size_t)(e - s) - n + 1); if (!s) return NULL; if (!memcmp(s, w, n)) return s; s++; } return NULL; }
static int blank(In *in, int prolog) {                       /* spaces, comments, instructions; 0 = not possible here */
    for (;;) {
        while (in->s < in->e && space(*in->s)) in->s++;
        size_t n = (size_t)(in->e - in->s); const char *z; if (n < 2 || in->s[0] != '<' || (in->s[1] != '!' && in->s[1] != '?')) return 1;
        if (in->s[1] == '?') { if (!(z = find(in->s + 2, in->e, "?>", 2))) return 0; in->s = z + 2; }
        else if (n >= 4 && !memcmp(in->s, "<!--", 4)) { if (!(z = find(in->s + 4, in->e, "-->", 3))) return 0; in->s = z + 3; }
        else if (prolog && n >= 9 && !memcmp(in->s, "<!DOCTYPE", 9)) { if (!(z = memchr(in->s, '>', n)) || memchr(in->s, '[', (size_t)(z - in->s))) return 0; in->s = z + 1; }
        else return 0;
    }
}
typedef struct { const char *s; size_t n; int closed, end; } Tag;                                     /* <name …/>, </name> */
static inline int letter(int c) { return ((c | 32) >= 'a' && (c | 32) <= 'z') || c == '_'; }
static int tag(In *in, Tag *t, int prolog) {
    if (!blank(in, prolog) || in->e - in->s < 3 || *in->s != '<') return 0;
    const char *s = in->s + 1; t->end = *s == '/'; s += t->end; t->s = s; if (!letter(*s)) return 0;
    while (s < in->e && (letter(*s) || digit(*s) || *s == ':' || *s == '.' || *s == '-')) s++;
    t->n = (size_t)(s - t->s); const char *rest = s; while (s < in->e && *s != '>' && *s != '<') s++;
    if (s == in->e || *s == '<') return 0;
    t->closed = s > rest && s[-1] == '/'; in->s = s + 1; if (t->end) while (rest < s) if (!space(*rest++)) return 0;
    return 1;
}
static inline int named(const Tag *t, const char *w, size_t n) { return t->n == n && !memcmp(t->s, w, n); }
#define IS(t, w) named(t, w, sizeof(w) - 1)
/* The text up to </name>: characters only, `&` only as one of the five names. 1: s, n (in the list), 2: pushed, 0: not possible here. */
static int text(In *in, const char *name, size_t k, const char **s, size_t *n) {
    const char *a = in->s, *z = memchr(a, '<', (size_t)(in->e - a)); if (!z || (size_t)(in->e - z) < k + 3 || z[1] != '/' || memcmp(z + 2, name, k) || z[k + 2] != '>') return 0;
    in->s = z + k + 3; *s = a; *n = (size_t)(z - a); const char *amp = memchr(a, '&', *n); if (!amp) return 1;
    luaL_Buffer b; char *o = luaL_buffinitsize(in->L, &b, *n), *w = o;
    while (amp) {
        static const struct { const char *s; size_t n; char c; } E[] = {{"&amp;", 5, '&'}, {"&lt;", 4, '<'}, {"&gt;", 4, '>'}, {"&quot;", 6, '"'}, {"&apos;", 6, '\''}, {"&#13;", 5, '\r'}}; size_t i = 0;
        memcpy(w, a, (size_t)(amp - a)); w += amp - a; while (i < 6 && ((size_t)(z - amp) < E[i].n || memcmp(amp, E[i].s, E[i].n))) i++;
        if (i == 6) return 0;
        *w++ = E[i].c; a = amp + E[i].n; amp = memchr(a, '&', (size_t)(z - a));
    }
    memcpy(w, a, (size_t)(z - a)); w += z - a; luaL_pushresultsize(&b, (size_t)(w - o)); return 2;
}
static int push_text(In *in, const char *name, size_t k) { const char *s; size_t n; int r = text(in, name, k, &s, &n); if (r == 1) lua_pushlstring(in->L, s, strnlen(s, n)); return r; }      /* a NUL ends a text, as in the original */
static int push_data(In *in) {
    const char *s; size_t n; if (text(in, "data", 4, &s, &n) != 1) return 0;
    luaL_Buffer b; char *o = luaL_buffinitsize(in->L, &b, n / 4 * 3 + 3), *w = o; uint32_t v = 0; int have = 0, pad = 0;
    for (size_t i = 0; i < n; i++) {
        int c = (unsigned char)s[i], x; if (space(c)) continue;
        if (c == '=') { if (++pad > 2 || have < 2) return 0; x = 0; } else { if (pad) return 0; x = c >= 'A' && c <= 'Z' ? c - 'A' : c >= 'a' && c <= 'z' ? c - 'a' + 26 : digit(c) ? c - '0' + 52 : c == '+' ? 62 : c == '/' ? 63 : -1; if (x < 0) return 0; }
        v = v << 6 | (uint32_t)x; if (++have < 4) continue;
        if (pad && (v & (pad == 1 ? 0xFF : 0xFFFF))) return 0;
        *w++ = (char)(v >> 16); if (pad < 2) *w++ = (char)(v >> 8); if (!pad) *w++ = (char)v;
        v = 0; have = 0; if (pad) pad = 3;                    /* nothing may follow */
    }
    if (have || (pad && pad != 3)) return 0;
    luaL_pushresultsize(&b, (size_t)(w - o)); return 1;
}
static int push_number(In *in, int real) {
    lua_State *L = in->L; const char *s, *name = real ? "real" : "integer"; size_t n, i = 0; if (text(in, name, real ? 4 : 7, &s, &n) != 1) return 0;
    if (!real) {                                             /* the usual case */
        lua_Integer v = 0; int minus = n && *s == '-'; i = (size_t)minus; while (i < n && i < 18 && digit(s[i])) v = v * 10 + (s[i++] - '0');
        if (i == n && n > (size_t)minus) { lua_pushinteger(L, minus ? -v : v); return 1; }
    }
    lua_pushlstring(L, s, n); if (strlen(lua_tostring(L, -1)) != n || lua_stringtonumber(L, lua_tostring(L, -1)) != n + 1) return 0;
    lua_remove(L, -2); if (real) { double v = lua_tonumber(L, -1); lua_pop(L, 1); lua_pushnumber(L, v); return 1; }
    int whole; lua_Integer v = lua_tointegerx(L, -1, &whole); if (whole) { lua_pop(L, 1); lua_pushinteger(L, v); } return 1;
}
static int read_xml(In *in, const Tag *t, int depth) {       /* pushes the value */
    lua_State *L = in->L; Tag q; const char *s; size_t n; if (t->end || depth > XML_DEPTH || !lua_checkstack(L, 12)) return 0;
    if (IS(t, "string")) { if (t->closed) lua_pushliteral(L, ""); else return push_text(in, "string", 6); return 1; }
    if (IS(t, "true") || IS(t, "false")) { lua_pushboolean(L, t->n == 4); return t->closed; }
    if (IS(t, "integer")) { if (t->closed) lua_pushinteger(L, 0); else return push_number(in, 0); return 1; }
    if (IS(t, "real")) { if (t->closed) lua_pushnumber(L, 0); else return push_number(in, 1); return 1; }
    if (IS(t, "data")) { if (t->closed) lua_pushliteral(L, ""); else return push_data(in); return 1; }
    if (IS(t, "date")) { if (t->closed || text(in, "date", 4, &s, &n) != 1) return 0; if (n && s[n - 1] == 'Z') n--; luaL_Buffer b; luaL_buffinit(L, &b); luaL_addstring(&b, DATE); luaL_addlstring(&b, s, n); luaL_addstring(&b, ".000Z"); luaL_pushresult(&b); return 1; }
    if (IS(t, "array")) {
        lua_newtable(L); as_array(in); if (t->closed) return 1;
        for (lua_Integer i = 1; ; i++) { if (!tag(in, &q, 0)) return 0; if (q.end) return IS(&q, "array"); if (!read_xml(in, &q, depth + 1)) return 0; lua_rawseti(L, -2, i); }
    }
    if (!IS(t, "dict")) return 0;
    lua_newtable(L); if (t->closed) return 1;
    for (;;) {
        if (!tag(in, &q, 0)) return 0;
        if (q.end) return IS(&q, "dict");
        if (!IS(&q, "key")) return 0;
        if (q.closed) lua_pushliteral(L, ""); else if (!push_text(in, "key", 3)) return 0;
        if (!tag(in, &q, 0) || !read_xml(in, &q, depth + 1)) return 0;
        lua_rawset(L, -3);
    }
}
static uint64_t whole_at(const In *in, size_t at, size_t w) { uint64_t v = 0; for (size_t i = 0; i < w; i++) v = v << 8 | (unsigned char)in->s[at + i]; return v; }      /* the caller has checked the end */
static int read_bin(In *in, uint64_t i, int depth) {
    lua_State *L = in->L; if (i >= in->n || depth > BIN_DEPTH || ++in->made > MANY || !lua_checkstack(L, 8)) return 0;
    size_t len = (size_t)(in->e - in->s); uint64_t p = whole_at(in, (size_t)in->table + (size_t)i * in->off, in->off); if (p >= len) return 0;
    unsigned m = (unsigned char)in->s[p++], lo = m & 15; uint64_t c = lo, b;
    switch (m >> 4) {
        case 0: if (lo != 8 && lo != 9) return 0; lua_pushboolean(L, lo == 9); return 1;
        case 1: if (lo > 3 || len - p < (size_t)1 << lo) return 0; lua_pushinteger(L, (lua_Integer)whole_at(in, (size_t)p, (size_t)1 << lo)); return 1;
        case 2: case 3: {
            double v; if (m == 0x22) { float f; if (len - p < 4) return 0; uint32_t w = (uint32_t)whole_at(in, (size_t)p, 4); memcpy(&f, &w, 4); lua_pushnumber(L, f); return 1; }
            if (lo != 3 || len - p < 8) return 0;
            b = whole_at(in, (size_t)p, 8); memcpy(&v, &b, 8); if (m == 0x23) { lua_pushnumber(L, v); return 1; }
            lua_pushvalue(L, in->date); lua_pushnumber(L, v); lua_call(L, 1, 1); return 1; }
        case 4: case 5: case 6: case 10: case 13: break;
        default: return 0;
    }
    if (lo == 15) { if (p >= len) return 0; unsigned q = (unsigned char)in->s[p++]; if (q >> 4 != 1 || (q & 15) > 3 || len - p < (size_t)1 << (q & 15)) return 0; c = whole_at(in, (size_t)p, (size_t)1 << (q & 15)); p += (size_t)1 << (q & 15); }
    size_t each = m >> 4 == 6 ? 2 : m >> 4 == 10 ? in->ref : m >> 4 == 13 ? 2 * in->ref : 1; if (c > (len - p) / each) return 0;
    if (m >> 4 < 6) { lua_pushlstring(L, in->s + p, (size_t)c); return 1; }
    if (m >> 4 == 6) {
        luaL_Buffer o; char *w = luaL_buffinitsize(L, &o, (size_t)c * 3 + 1), *q = w;
        for (uint64_t k = 0; k < c; k++) { uint32_t u = (uint32_t)whole_at(in, (size_t)(p + 2 * k), 2), v; if (u >= 0xD800 && u < 0xE000) { v = u < 0xDC00 && k + 1 < c ? (uint32_t)whole_at(in, (size_t)(p + 2 * k + 2), 2) : 0; if (v >= 0xDC00 && v < 0xE000) { u = 0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00); k++; } else u = 0xFFFD; } q += put_utf8(q, u); }
        luaL_pushresultsize(&o, (size_t)(q - w)); return 1;
    }
    int few = c < 65536 ? (int)c : 65536; lua_createtable(L, m >> 4 == 10 ? few : 0, m >> 4 == 10 ? 0 : few); if (m >> 4 == 10) as_array(in);
    for (uint64_t k = 0; k < c; k++) {
        uint64_t one = whole_at(in, (size_t)(p + k * in->ref), in->ref); if (!read_bin(in, one, depth + 1)) return 0;
        if (m >> 4 == 10) { lua_rawseti(L, -2, (lua_Integer)k + 1); continue; }
        int q = (unsigned char)in->s[whole_at(in, (size_t)in->table + (size_t)one * in->off, in->off)] >> 4; if (q != 5 && q != 6) return 0;      /* a key that is no text */
        if (!read_bin(in, whole_at(in, (size_t)(p + (c + k) * in->ref), in->ref), depth + 1)) return 0;
        lua_rawset(L, -3);
    }
    return 1;
}
/* plist_load(text, plist.array_mt, function(seconds since 2001) -> text of a date) -> value, or nothing */
static int l_load(lua_State *L) {
    size_t n; const char *s = luaL_checklstring(L, 1, &n); lua_settop(L, 3); In in = {.L = L, .s = s, .e = s + n, .arr = 2, .date = 3}; Tag t;
    if (n >= 8 && !memcmp(s, "bplist00", 8)) {
        if (n < 40) return 0;
        in.off = (unsigned char)s[n - 26]; in.ref = (unsigned char)s[n - 25]; uint64_t count = whole_at(&in, n - 24, 8), top = whole_at(&in, n - 16, 8); in.table = whole_at(&in, n - 8, 8);
        if (!in.off || in.off > 8 || !in.ref || in.ref > 8 || !count || count > 1000000 || in.table >= n || count > (n - in.table) / in.off) return 0;
        in.n = (size_t)count; return read_bin(&in, top, 0);
    }
    if (n >= 3 && !memcmp(s, "\xEF\xBB\xBF", 3)) in.s += 3;
    if (!tag(&in, &t, 1) || !IS(&t, "plist") || t.end || t.closed || !tag(&in, &t, 0) || !read_xml(&in, &t, 0) || !tag(&in, &t, 0) || !IS(&t, "plist") || !t.end || !blank(&in, 0) || in.s != in.e) return 0;
    return 1;
}
void moc_std_plist(lua_State *L) { static const luaL_Reg f[] = {{"plist_load", l_load}, {"plist_dump", l_dump}, {NULL, NULL}}; luaL_setfuncs(L, f, 0); }
