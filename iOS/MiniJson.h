/* The little JSON the root process needs (RootSystem.c, RootJobs.c): reads members of one object, writes one object. No nesting in what it returns: texts, numbers, lists of texts, maps of texts. */
#ifndef MOC_MINI_JSON_H
#define MOC_MINI_JSON_H
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---- writing ---- */
typedef struct { char *s; size_t n, cap; int bad; } MjText;
static inline void mj_put(MjText *t, const char *s, size_t n) {
    if (t->bad) return;
    if (t->n + n + 1 > t->cap) { size_t cap = t->cap ? t->cap * 2 : 256; while (cap < t->n + n + 1) cap *= 2; char *p = realloc(t->s, cap); if (!p) { t->bad = 1; return; } t->s = p; t->cap = cap; }
    memcpy(t->s + t->n, s, n); t->n += n; t->s[t->n] = 0;
}
static inline void mj_puts(MjText *t, const char *s) { mj_put(t, s, strlen(s)); }
static inline void mj_quote(MjText *t, const char *s) {
    mj_puts(t, "\"");
    for (; s && *s; s++) { unsigned char c = (unsigned char)*s; char e[8]; if (c == '"' || c == '\\') { e[0] = '\\'; e[1] = (char)c; mj_put(t, e, 2); } else if (c < 32) { snprintf(e, sizeof e, "\\u%04x", c); mj_puts(t, e); } else mj_put(t, s, 1); }
    mj_puts(t, "\"");
}
/* Members: the first one opens the object, mj_end closes it. */
static inline void mj_key(MjText *t, const char *key) { mj_puts(t, t->n && t->s[t->n - 1] != '{' && t->s[t->n - 1] != '[' ? "," : t->n ? "" : "{"); mj_quote(t, key); mj_puts(t, ":"); }
static inline void mj_set(MjText *t, const char *key, const char *value) { mj_key(t, key); mj_quote(t, value); }
static inline void mj_int(MjText *t, const char *key, long long value) { char b[32]; snprintf(b, sizeof b, "%lld", value); mj_key(t, key); mj_puts(t, b); }
static inline void mj_flag(MjText *t, const char *key, int value) { mj_key(t, key); mj_puts(t, value ? "true" : "false"); }
/* The finished object, from malloc; NULL: no memory. */
static inline char *mj_end(MjText *t) { if (!t->n) mj_puts(t, "{"); mj_puts(t, "}"); if (t->bad) { free(t->s); t->s = NULL; } return t->s; }

/* ---- reading ---- */
static inline const char *mj_space(const char *p) { while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r') p++; return p; }
/* Behind the value at p; NULL: not JSON. */
static inline const char *mj_skip(const char *p, int depth) {
    p = mj_space(p);
    if (depth > 64) return NULL;
    if (*p == '"') { for (p++; *p && *p != '"'; p++) if (*p == '\\' && !*++p) return NULL; return *p ? p + 1 : NULL; }
    if (*p == '{' || *p == '[') {
        char close = *p == '{' ? '}' : ']'; int object = *p == '{';
        p = mj_space(p + 1); if (*p == close) return p + 1;
        for (;;) {
            if (object) { p = mj_space(p); if (*p != '"' || !(p = mj_skip(p, depth + 1))) return NULL; p = mj_space(p); if (*p++ != ':') return NULL; }
            if (!(p = mj_skip(p, depth + 1))) return NULL;
            p = mj_space(p); if (*p == close) return p + 1; if (*p++ != ',') return NULL;
        }
    }
    const char *from = p; while (*p && !strchr(" \t\r\n,]}", *p)) p++;
    return p > from ? p : NULL;
}
static inline unsigned mj_hex(const char *p) { unsigned v = 0; for (int i = 0; i < 4; i++) { char c = p[i]; int d = c >= '0' && c <= '9' ? c - '0' : (c | 32) >= 'a' && (c | 32) <= 'f' ? (c | 32) - 'a' + 10 : -1; if (d < 0) return 0xFFFFFFFFu; v = v * 16 + (unsigned)d; } return v; }
/* The text at p (which points at the opening quote), from malloc. NULL: no text, or it contains the character 0. */
static inline char *mj_string(const char *p) {
    p = mj_space(p); const char *end = *p == '"' ? mj_skip(p, 0) : NULL; if (!end) return NULL;
    char *out = malloc((size_t)(end - p)), *w = out; if (!out) return NULL;
    for (p++; p < end - 1; p++) {
        if (*p != '\\') { *w++ = *p; continue; }
        unsigned c; p++;
        switch (*p) {
        case 'n': *w++ = '\n'; continue; case 't': *w++ = '\t'; continue; case 'r': *w++ = '\r'; continue; case 'b': *w++ = '\b'; continue; case 'f': *w++ = '\f'; continue;
        case 'u':
            c = end - p > 5 ? mj_hex(p + 1) : 0; if (!c || c > 0xFFFF) { free(out); return NULL; }
            p += 4;
            if (c >= 0xD800 && c < 0xDC00 && end - p > 7 && p[1] == '\\' && p[2] == 'u') { unsigned d = mj_hex(p + 3); if (d >= 0xDC00 && d < 0xE000) { c = 0x10000 + ((c - 0xD800) << 10) + (d - 0xDC00); p += 6; } }
            if (c < 0x80) *w++ = (char)c;
            else if (c < 0x800) { *w++ = (char)(0xC0 | c >> 6); *w++ = (char)(0x80 | (c & 63)); }
            else if (c < 0x10000) { *w++ = (char)(0xE0 | c >> 12); *w++ = (char)(0x80 | (c >> 6 & 63)); *w++ = (char)(0x80 | (c & 63)); }
            else { *w++ = (char)(0xF0 | c >> 18); *w++ = (char)(0x80 | (c >> 12 & 63)); *w++ = (char)(0x80 | (c >> 6 & 63)); *w++ = (char)(0x80 | (c & 63)); }
            continue;
        default: *w++ = *p;
        }
    }
    *w = 0; return out;
}
/* Where the member's value starts; NULL: no such member, or not a JSON object. */
static inline const char *mj_find(const char *json, const char *key) {
    const char *p = json ? mj_space(json) : NULL; if (!p || *p != '{' || !mj_skip(p, 0)) return NULL;
    p = mj_space(p + 1); if (*p == '}') return NULL;
    for (;;) {
        char *name = mj_string(p); int hit = name && !strcmp(name, key); free(name);
        p = mj_space(mj_skip(p, 0)) + 1; if (hit) return mj_space(p);
        p = mj_space(mj_skip(p, 0)); if (*p != ',') return NULL;
        p = mj_space(p + 1);
    }
}
static inline char *mj_text(const char *json, const char *key) { const char *p = mj_find(json, key); return p ? mj_string(p) : NULL; }
static inline double mj_number(const char *json, const char *key, double otherwise) { const char *p = mj_find(json, key); char *end; if (!p || (*p != '-' && (*p < '0' || *p > '9'))) return otherwise; double v = strtod(p, &end); return end == p ? otherwise : v; }
static inline int mj_true(const char *json, const char *key) { const char *p = mj_find(json, key); return p && !strncmp(p, "true", 4); }
/* A list of texts, or with `map` an object of texts as "key=value". NULL-terminated, one malloc per text; NULL: missing, or another element than a text. */
static inline void mj_free(char **list) { for (char **p = list; p && *p; p++) free(*p); free(list); }
static inline char **mj_list(const char *json, const char *key, int map) {
    const char *p = mj_find(json, key); if (!p || *p != (map ? '{' : '[')) return NULL;
    size_t n = 0, cap = 8; char **out = calloc(cap, sizeof *out); if (!out) return NULL;
    p = mj_space(p + 1); if (*p == (map ? '}' : ']')) return out;
    for (;;) {
        char *name = map ? mj_string(p) : NULL; if (map) p = mj_space(mj_skip(p, 0)) + 1;
        char *value = mj_string(p), *one = value;
        if (map && name && value && (one = malloc(strlen(name) + strlen(value) + 2))) sprintf(one, "%s=%s", name, value);
        if (map) { free(name); if (one != value) free(value); }
        if (!one) { mj_free(out); return NULL; }
        if (n + 2 > cap) { char **more = realloc(out, (cap *= 2) * sizeof *out); if (!more) { free(one); mj_free(out); return NULL; } out = more; }
        out[n++] = one; out[n] = NULL;
        p = mj_space(mj_skip(p, 0)); if (*p != ',') return out;
        p = mj_space(p + 1);
    }
}
#endif
