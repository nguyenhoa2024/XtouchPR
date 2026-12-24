/* MatrixDict — xem MatrixDict.h. Mã tự viết cho XtouchPR (định dạng dòng suy từ client matrix_dict.js của bản gốc). */
#include "MatrixDict.h"
#include <stdatomic.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

typedef struct {
    char *line; size_t len;          /* the line itself without blanks: what counts as "the same glyph" and what comes out again */
    char *word; size_t wlen;
    int w, h, left, right, points;   /* points = số điểm GHI trong dòng (giữ nguyên khi xuất lại) */
    int on;                          /* số điểm bật THẬT của mẫu */
    unsigned char *bits;             /* h*w, theo hàng, 0/1 */
    uint64_t hash; int next;         /* order: see below */
} md_glyph;

struct md_dict { md_glyph *g; int n, cap; size_t cells; int *bucket, buckets, head, linked, *order; };   /* cells = tổng rộng×cao đã giải mã của từ điển */
static _Atomic size_t g_cells_all;   /* tổng cells của MỌI từ điển đang sống (trần MD_MAX_ALL_CELLS) */

#define MD_MAX_CAND 200000           /* trần số ứng viên của md_ocr */
#define MD_CANCEL_EVERY 4096         /* gọi cancel sau mỗi chừng này đơn vị công việc (~ vị trí thử) */

static void seterr(char *err, size_t cap, const char *msg) {
    if (err && cap) { snprintf(err, cap, "%s", msg); }
}

md_dict *md_dict_new(void) { md_dict *d = (md_dict *)calloc(1, sizeof(md_dict)); if (d) d->head = -1; return d; }

static void glyph_free(md_glyph *g) { free(g->line); free(g->word); free(g->bits); }
/* bỏ mẫu đã nằm trong từ điển: trả lại phần bộ nhớ điểm đã tính */
static void dict_drop(md_dict *d, md_glyph *g) {
    size_t c = (size_t)g->w * (size_t)g->h;
    d->cells -= c;
    atomic_fetch_sub(&g_cells_all, c);
    glyph_free(g);
}

void md_dict_free(md_dict *d) {
    if (!d) return;
    for (int i = 0; i < d->n; i++) dict_drop(d, &d->g[i]);
    free(d->g); free(d->bucket); free(d->order); free(d);
}

int md_dict_count(const md_dict *d) { return d ? d->n : 0; }

/* The order of the glyphs. The original keeps its lines in a hashed set of the C++ library of iOS; dump() lists them in its order, and of two glyphs that fit equally well the first one in it is the
   answer. All 30 recorded orders come out: the hash is CityHash64 of the line, a new line goes in front of its bucket (an empty bucket: in front of all), the table grows to 2, 5, 11, 23, … */
static uint64_t load64(const char *s) { uint64_t v; memcpy(&v, s, 8); return v; }
static uint64_t load32(const char *s) { uint32_t v; memcpy(&v, s, 4); return v; }
static uint64_t turn(uint64_t v, int n) { return n ? v >> n | v << (64 - n) : v; }
static uint64_t shift_mix(uint64_t v) { return v ^ v >> 47; }
#define CK0 0xc3a5c85c97cb3127ull
#define CK1 0xb492b66fbe98f273ull
#define CK2 0x9ae16a3b2f90404full
#define CK3 0xc949d7c7509e6557ull
static uint64_t hash16(uint64_t u, uint64_t v) { const uint64_t m = 0x9ddfea08eb382d69ull; uint64_t a = shift_mix((u ^ v) * m), b = shift_mix((v ^ a) * m); return b * m; }
typedef struct { uint64_t a, b; } md_two;
static md_two seeds(const char *s, uint64_t a, uint64_t b) {
    uint64_t w = load64(s), x = load64(s + 8), y = load64(s + 16), z = load64(s + 24); md_two r;
    a += w; b = turn(b + a + z, 21); uint64_t c = a; a += x; a += y; b += turn(a, 44); r.a = a + z; r.b = b + c; return r;
}
static uint64_t line_hash(const char *s, size_t n) {
    if (n <= 16) {
        if (n > 8) { uint64_t a = load64(s), b = load64(s + n - 8); return hash16(a, turn(b + n, (int)n)) ^ b; }
        if (n >= 4) return hash16(n + (load32(s) << 3), load32(s + n - 4));
        if (n < 1) return CK2;
        uint32_t y = (unsigned char)s[0] + ((uint32_t)(unsigned char)s[n >> 1] << 8), z = (uint32_t)n + ((uint32_t)(unsigned char)s[n - 1] << 2);
        return shift_mix(y * CK2 ^ z * CK3) * CK2;
    }
    if (n <= 32) {
        uint64_t a = load64(s) * CK1, b = load64(s + 8), c = load64(s + n - 8) * CK2, d = load64(s + n - 16) * CK0;
        return hash16(turn(a - b, 43) + turn(c, 30) + d, a + turn(b ^ CK3, 20) - c + n);
    }
    if (n <= 64) {
        uint64_t z = load64(s + 24), a = load64(s) + (n + load64(s + n - 16)) * CK0, b = turn(a + z, 52), c = turn(a, 37);
        a += load64(s + 8); c += turn(a, 7); a += load64(s + 16); uint64_t vf = a + z, vs = b + turn(a, 31) + c;
        a = load64(s + 16) + load64(s + n - 32); z += load64(s + n - 8); b = turn(a + z, 52); c = turn(a, 37);
        a += load64(s + n - 24); c += turn(a, 7); a += load64(s + n - 16); uint64_t wf = a + z, ws = b + turn(a, 31) + c;
        return shift_mix(shift_mix((vf + ws) * CK2 + (wf + vs) * CK0) * CK0 + vs) * CK2;
    }
    uint64_t x = load64(s + n - 40), y = load64(s + n - 16) + load64(s + n - 56), z = hash16(load64(s + n - 48) + n, load64(s + n - 24)), t;
    md_two v = seeds(s + n - 64, n, z), w = seeds(s + n - 32, y + CK1, x); x = x * CK1 + load64(s); n = (n - 1) & ~(size_t)63;
    do {
        x = turn(x + y + v.a + load64(s + 8), 37) * CK1; y = turn(y + v.b + load64(s + 48), 42) * CK1; x ^= w.b; y += v.a + load64(s + 40); z = turn(z + w.a, 33) * CK1;
        v = seeds(s, v.b * CK1, x + w.a); w = seeds(s + 32, z + w.b, y + load64(s + 16)); t = z; z = x; x = t; s += 64; n -= 64;
    } while (n);
    return hash16(hash16(v.a, w.a) + shift_mix(y) * CK1 + z, hash16(v.b, w.b) + x);
}
static int glyph_same(const md_glyph *a, const md_glyph *b) { return a->len == b->len && !memcmp(a->line, b->line, a->len); }
static int bucket_of(uint64_t h, int count) { return (int)(count & (count - 1) ? h % (uint64_t)count : h & (uint64_t)(count - 1)); }
#define NONE (-2)                                                              /* bucket[k]: the glyph before the first one of bucket k (-1: the start of the list) */
static int *next_of(md_dict *d, int i) { return i < 0 ? &d->head : &d->g[i].next; }
static int set_buckets(md_dict *d, int want) {
    for (;; want++) { int k = 2; while (k * k <= want && want % k) k++; if (k * k > want) break; }      /* the next prime number */
    int *b = (int *)malloc((size_t)want * sizeof(int)); if (!b) return 0;
    free(d->bucket); d->bucket = b; d->buckets = want; for (int i = 0; i < want; i++) b[i] = NONE;
    int before = -1, i = d->head, was; if (i < 0) return 1;
    was = bucket_of(d->g[i].hash, want); b[was] = before; before = i; i = d->g[i].next;
    while (i >= 0) {
        int k = bucket_of(d->g[i].hash, want);
        if (k == was) before = i;
        else if (b[k] == NONE) { b[k] = before; before = i; was = k; }
        else { d->g[before].next = d->g[i].next; int *at = next_of(d, b[k]); d->g[i].next = *at; *at = i; }
        i = d->g[before].next;
    }
    return 1;
}
static int more_buckets(md_dict *d) { return set_buckets(d, d->buckets ? 2 * d->buckets + 1 : 2); }
void md_dict_like(md_dict *d, const md_dict *from) { if (d && from && !d->n && from->buckets > d->buckets) set_buckets(d, from->buckets); }
/* Puts glyph i into the order; 0 = no memory. */
static int put_in_order(md_dict *d, int i) {
    if (d->linked + 1 > d->buckets && !more_buckets(d)) return 0;
    md_glyph *g = &d->g[i]; int k = bucket_of(g->hash, d->buckets);
    if (d->bucket[k] == NONE) { g->next = d->head; d->head = i; d->bucket[k] = -1; if (g->next >= 0) d->bucket[bucket_of(d->g[g->next].hash, d->buckets)] = i; }
    else { int *at = next_of(d, d->bucket[k]); g->next = *at; *at = i; }
    d->linked++; free(d->order); d->order = NULL; return 1;
}
static int find_line(const md_dict *d, const md_glyph *g) {                    /* among the glyphs in the order */
    if (!d->linked) return -1;
    int k = bucket_of(g->hash, d->buckets); if (d->bucket[k] == NONE) return -1;
    for (int i = *next_of((md_dict *)d, d->bucket[k]); i >= 0 && bucket_of(d->g[i].hash, d->buckets) == k; i = d->g[i].next) if (d->g[i].hash == g->hash && glyph_same(&d->g[i], g)) return i;
    return -1;
}
static int in_order(md_dict *d) { while (d->linked < d->n) if (!put_in_order(d, d->linked)) return 0; return 1; }
/* The glyph numbers in the order, NULL = none or no memory. */
static const int *order_of(md_dict *d) {
    if (!d || d->n < 1 || !in_order(d)) return NULL;
    if (!d->order && (d->order = (int *)malloc((size_t)d->n * sizeof(int)))) { int k = 0; for (int i = d->head; i >= 0; i = d->g[i].next) d->order[k++] = i; }
    return d->order;
}
int md_dict_nth(md_dict *d, int k) { const int *o = order_of(d); return o && k >= 0 && k < d->n ? o[k] : -1; }
int md_dict_drop_repeated(md_dict *d) {
    if (!d || d->n < 1 || d->linked >= d->n) return 0;
    while (d->linked < d->n - 1) if (!put_in_order(d, d->linked)) return 0;
    if (find_line(d, &d->g[d->n - 1]) < 0) { put_in_order(d, d->n - 1); return 0; }
    dict_drop(d, &d->g[--d->n]); return 1;
}
int md_dict_remove(md_dict *d, const char *line, size_t len) {                 /* only the exact line */
    if (!d || !line || !in_order(d)) return 0;
    md_glyph key; memset(&key, 0, sizeof key); key.line = (char *)line; key.len = len; key.hash = line_hash(line, len); int i = find_line(d, &key); if (i < 0) return 0;
    int k = bucket_of(key.hash, d->buckets), before = d->bucket[k]; while (*next_of(d, before) != i) before = *next_of(d, before);
    int after = d->g[i].next; *next_of(d, before) = after;                    /* out of the chain; the first of the next bucket has another one before it now */
    if (after >= 0) { int q = bucket_of(d->g[after].hash, d->buckets); if (q != k) d->bucket[q] = before; }
    if (before == d->bucket[k] && (after < 0 || bucket_of(d->g[after].hash, d->buckets) != k)) d->bucket[k] = NONE;
    dict_drop(d, &d->g[i]); memmove(d->g + i, d->g + i + 1, (size_t)(--d->n - i) * sizeof(md_glyph)); d->linked--; free(d->order); d->order = NULL;
    if (d->head > i) d->head--;
    for (int j = 0; j < d->n; j++) if (d->g[j].next > i) d->g[j].next--;
    for (int j = 0; j < d->buckets; j++) if (d->bucket[j] > i) d->bucket[j]--;
    return 1;
}

/* A whole number with or without a sign that fits an int; 0 = not one. */
static int to_int(const char *s, size_t n, int *out) {
    size_t i = n && (s[0] == '-' || s[0] == '+'); long long v = 0; if (i >= n) return 0;
    for (; i < n; i++) { if (s[i] < '0' || s[i] > '9') return 0; v = v * 10 + (s[i] - '0'); if (v > 2147483647LL) return 0; }
    *out = (int)(s[0] == '-' ? -v : v); return 1;
}
static int hexval(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}
/* Splits "a.b.c" at the dots: the first `max` parts; returns how many there are. */
static int split_dots(const char *s, size_t n, const char *p[], size_t pl[], int max) {
    int k = 0; size_t st = 0;
    for (size_t i = 0; i <= n; i++) if (i == n || s[i] == '.') { if (k < max) { p[k] = s + st; pl[k] = i - st; } k++; st = i + 1; }
    return k;
}
static int blank(char c) { return c == ' ' || (c >= '\t' && c <= '\r'); }

/* What the original takes, as observed: blanks anywhere do not count; BITS are letters and digits (a letter above F is an empty point group), at most three single bits after "@"; the word is not empty
   and may hold "$"; of left.right.points further parts are ignored, points are at least 1; of height.width too, a width that is missing or below 1 follows from the bits. A height below 1 fits nowhere. */
int md_dict_add_line(md_dict *d, const char *text, size_t n, char *err, size_t errcap) {
    if (!d || !text) { seterr(err, errcap, "từ điển/dòng NULL"); return 0; }
    if (n > 2 * MD_MAX_LINE) { seterr(err, errcap, "dòng quá dài"); return 0; }
    char *line = (char *)malloc(n + 1); size_t len = 0; if (!line) { seterr(err, errcap, "hết bộ nhớ"); return -2; }
    for (size_t i = 0; i < n && text[i]; i++) if (!blank(text[i])) line[len++] = text[i];
    line[len] = 0;
#define WRONG(TEXT, RC) do { seterr(err, errcap, TEXT); free(line); return RC; } while (0)
    if (len == 0) WRONG("dòng rỗng", 0);
    if (len > MD_MAX_LINE) WRONG("dòng quá dài", 0);
    if (d->n >= MD_MAX_GLYPHS) WRONG("từ điển quá nhiều mẫu", -2);
    const char *first = memchr(line, '$', len), *end = line + len, *cut[3] = { NULL, NULL, NULL }; int nd = 0;      /* cut: the last three "$" from the right */
    for (const char *q = end; q-- > line;) if (*q == '$') { if (nd < 3) cut[nd] = q; nd++; }
    if (nd < 3) WRONG("cần dạng BITS$chữ$trái.phải.điểm$cao[.rộng]", 0);
    const char *last = cut[0] + 1, *sec = cut[1] + 1, *thr = cut[2] + 1, *word = first + 1, *wend = cut[1], *p[3]; size_t pl[3];
    int left = 0, right = 0, points = 0, h = 0, w = 0;
    if (split_dots(sec, (size_t)(cut[0] - sec), p, pl, 3) >= 3) {
        if (!to_int(p[0], pl[0], &left) || !to_int(p[1], pl[1], &right) || !to_int(p[2], pl[2], &points) || points < 1) WRONG("phần trái.phải.điểm sai", 0);
        int k = split_dots(last, (size_t)(end - last), p, pl, 3); if (!to_int(p[0], pl[0], &h) || (k > 1 && !to_int(p[1], pl[1], &w))) WRONG("phần cao[.rộng] sai", 0);
    } else {                                                                 /* BITS$word$points$height$width */
        if (nd < 4 || !to_int(last, (size_t)(end - last), &w) || !to_int(sec, (size_t)(cut[0] - sec), &h) || !to_int(thr, (size_t)(cut[1] - thr), &points) || points < 1) WRONG("phần trái.phải.điểm sai", 0);
        wend = cut[2];
    }
    if (wend <= word) WRONG("thiếu chữ", 0);
    size_t wlen = (size_t)(wend - word), bn = (size_t)(first - line), hexn = bn, tailn = 0; const char *tail = memchr(line, '@', bn);
    if (wlen > MD_MAX_WORD) WRONG("chữ quá dài", 0);
    if (tail) { hexn = (size_t)(tail - line); tail++; tailn = bn - hexn - 1; if (tailn == 0 || tailn > 3) WRONG("đuôi @ phải 1..3 bit", 0); }
    if (hexn < 1) WRONG("thiếu BITS", 0);
    for (size_t i = 0; i < hexn; i++) if (!((line[i] >= '0' && line[i] <= '9') || (line[i] >= 'A' && line[i] <= 'Z') || (line[i] >= 'a' && line[i] <= 'z'))) WRONG("BITS không phải hex", 0);
    for (size_t i = 0; i < tailn; i++) if (tail[i] != '0' && tail[i] != '1') WRONG("đuôi @ chỉ gồm 0/1", 0);
    if (hexn > (size_t)MD_MAX_SIDE * MD_MAX_SIDE / 4 + 1) WRONG("BITS quá dài", 0);
    size_t nbits = hexn * 4 + tailn;
    if (h >= 1 && w < 1) w = (int)(nbits / (size_t)h);
    if (h > MD_MAX_SIDE || w > MD_MAX_SIDE) WRONG("chiều cao/rộng quá 512", 0);
    if (h < 1 || w < 1) h = w = 0;

    /* memory of the points: a glyph costs width x height bytes even when BITS is short (R25-02) */
    size_t cells = (size_t)w * (size_t)h;
    if (d->cells + cells > MD_MAX_DICT_CELLS) WRONG("từ điển vượt trần 64 MiB điểm giải mã", -2);
    if (atomic_fetch_add(&g_cells_all, cells) + cells > MD_MAX_ALL_CELLS) { atomic_fetch_sub(&g_cells_all, cells); WRONG("vượt trần 256 MiB điểm giải mã của mọi từ điển đang mở", -2); }
    md_glyph g; memset(&g, 0, sizeof g);
    g.line = line; g.len = len; g.w = w; g.h = h; g.left = left; g.right = right; g.points = points; g.wlen = wlen;
    g.bits = (unsigned char *)calloc(cells + 1, 1);
    g.word = (char *)malloc(wlen + 1);
    if (d->n == d->cap && g.bits && g.word) {
        int nc = d->cap ? d->cap * 2 : 16; if (nc > MD_MAX_GLYPHS) nc = MD_MAX_GLYPHS;
        md_glyph *ng = (md_glyph *)realloc(d->g, (size_t)nc * sizeof(md_glyph)); if (ng) { d->g = ng; d->cap = nc; }
    }
    if (!g.bits || !g.word || d->n == d->cap) { atomic_fetch_sub(&g_cells_all, cells); glyph_free(&g); seterr(err, errcap, "hết bộ nhớ"); return -2; }
    memcpy(g.word, word, wlen); g.word[wlen] = 0;
    for (size_t idx = 0; idx < cells && idx < nbits; idx++) {                /* column by column */
        int v = idx < hexn * 4 ? hexval(line[idx / 4]) : 0;
        if (idx < hexn * 4 ? v >= 0 && (v >> (3 - (int)(idx % 4)) & 1) : tail[idx - hexn * 4] == '1') { g.bits[(idx % (size_t)h) * (size_t)w + idx / (size_t)h] = 1; g.on++; }
    }
    g.hash = line_hash(line, len); g.next = -1;
    d->g[d->n++] = g;
    d->cells += cells;
    return 1;
#undef WRONG
}

int md_dict_load(md_dict *d, const char *text, size_t len, char *err, size_t errcap) {
    if (!d || (!text && len)) { seterr(err, errcap, "từ điển/văn bản NULL"); return -1; }
    int before = d->n, lineno = 0; size_t st = 0;
    for (size_t i = 0; i <= len; i++) {
        if (i == len || text[i] == '\n') {
            lineno++;
            const char *s = text + st; size_t n = i - st; st = i + 1;
            size_t a = 0; while (a < n && (s[a] == ' ' || s[a] == '\t' || s[a] == '\r')) a++;
            if (a == n) continue;                      /* dòng trống */
            char e[160] = "";
            int r = md_dict_add_line(d, s, n, e, sizeof e);
            if (r != 1) {
                while (d->n > before) dict_drop(d, &d->g[--d->n]);   /* không thêm gì khi có dòng sai */
                if (err && errcap) snprintf(err, errcap, "dòng %d: %s", lineno, e);
                return r == -2 ? -2 : -1;
            }
        }
    }
    return d->n - before;
}

const char *md_dict_glyph(const md_dict *d, int i, size_t *wlen, int *w, int *h) {
    if (!d || i < 0 || i >= d->n) return NULL;
    if (wlen) *wlen = d->g[i].wlen;
    if (w) *w = d->g[i].w;
    if (h) *h = d->g[i].h;
    return d->g[i].word;
}

size_t md_dict_line(const md_dict *d, int i, char *buf, size_t cap) {
    if (!d || i < 0 || i >= d->n) { if (buf && cap) buf[0] = 0; return 0; }
    const md_glyph *g = &d->g[i];
    if (buf && cap) { size_t k = g->len < cap ? g->len : cap - 1; memcpy(buf, g->line, k); buf[k] = 0; }
    return g->len;
}

/* ---- so khớp ---- */
typedef struct {
    const unsigned char *fg; int W, H; uint32_t *ii;
    md_cancel_fn cancel; void *ctx; unsigned long work, next;
} md_scan;

/* Đếm công việc (đơn vị ~ 1 vị trí thử của mẫu nhỏ; mẫu lớn tính thêm 1 đơn vị / 256 ô) và gọi cancel mỗi
   MD_CANCEL_EVERY đơn vị — MỌI pha tốn kém đều đi qua đây (R25-05). 1 = đã huỷ. */
static int tick(md_scan *s, unsigned long units) {
    s->work += units;
    if (s->cancel && s->work >= s->next) {
        s->next = s->work + MD_CANCEL_EVERY;
        if (s->cancel(s->ctx)) return 1;
    }
    return 0;
}
static unsigned long cost_of(const md_glyph *g) { return 1ul + ((unsigned long)g->w * (unsigned long)g->h) / 256ul; }

static int scan_init(md_scan *s, const unsigned char *fg, int W, int H, md_cancel_fn cancel, void *ctx) {
    memset(s, 0, sizeof *s);
    s->fg = fg; s->W = W; s->H = H; s->cancel = cancel; s->ctx = ctx; s->next = MD_CANCEL_EVERY;
    if (W < 1 || H < 1 || W > 32768 || H > 32768) return MD_NOTFOUND;
    if (cancel && cancel(ctx)) return MD_CANCELLED;
    size_t n = (size_t)(W + 1) * (size_t)(H + 1);
    s->ii = (uint32_t *)calloc(n, sizeof(uint32_t));
    if (!s->ii) return MD_NOMEM;
    for (int y = 0; y < H; y++) {
        if (tick(s, (unsigned long)W / 16ul + 1ul)) { free(s->ii); s->ii = NULL; return MD_CANCELLED; }
        uint32_t row = 0;
        for (int x = 0; x < W; x++) {
            row += fg[(size_t)y * W + x] ? 1u : 0u;
            s->ii[(size_t)(y + 1) * (W + 1) + (x + 1)] = s->ii[(size_t)y * (W + 1) + (x + 1)] + row;
        }
    }
    return MD_FOUND;
}
static uint32_t win_sum(const md_scan *s, int x, int y, int w, int h) {
    size_t W1 = (size_t)s->W + 1;
    return s->ii[(size_t)(y + h) * W1 + (size_t)(x + w)] - s->ii[(size_t)y * W1 + (size_t)(x + w)]
         - s->ii[(size_t)(y + h) * W1 + (size_t)x] + s->ii[(size_t)y * W1 + (size_t)x];
}
/* Similarity as measured on the original: the smaller one of 100 * (1 - missing / points of the glyph) and 100 * (1 - (missing + surplus) / cells), cut to a whole number; it has to reach `sim`. */
typedef struct { int miss, all; } md_limit;
static md_limit limit_of(const md_glyph *g, int sim) {
    if (sim < 0) sim = 0;
    if (sim > 100) sim = 100;
    long long on = g->on > 0 ? g->on : 1, cells = (long long)g->w * g->h; md_limit l;
    l.miss = (int)(((100 - sim) * on) / 100); l.all = (int)(((100 - sim) * cells) / 100);
    return l;
}
typedef struct { int miss, surplus; } md_diff;
/* The larger loss as a fraction. */
static void loss_of(const md_glyph *g, md_diff d, int *num, int *den) {
    int on = g->on > 0 ? g->on : 1, cells = g->w * g->h, all = d.miss + d.surplus;
    if ((long long)d.miss * cells > (long long)all * on) { *num = d.miss; *den = on; } else { *num = all; *den = cells; }
}
static int score_of(const md_glyph *g, md_diff d) {
    int num, den; loss_of(g, d, &num, &den);
    return (int)((100LL * (den - num)) / den);
}
/* Compares at (x, y); 0 = too different. First the count of points alone. */
static int fits(const md_scan *s, const md_glyph *g, int x, int y, md_limit l, md_diff *d) {
    if (g->on < 1 || g->w < 1) return 0;                                     /* nothing to look for */
    long long f = win_sum(s, x, y, g->w, g->h), on = g->on;
    if (on - f > l.miss || (f > on ? f - on : on - f) > l.all) return 0;
    int miss = 0, surplus = 0;
    for (int r = 0; r < g->h; r++) {
        const unsigned char *row = s->fg + (size_t)(y + r) * s->W + x, *gr = g->bits + (size_t)r * g->w;
        for (int c = 0; c < g->w; c++) { if (gr[c]) miss += !row[c]; else surplus += row[c] != 0; }
        if (miss > l.miss || miss + surplus > l.all) return 0;
    }
    d->miss = miss; d->surplus = surplus; return 1;
}
static void put_box(md_box *b, const md_glyph *g, int gi, int x, int y, md_diff d) {
    b->x = x; b->y = y; b->w = g->w; b->h = g->h; b->glyph = gi; b->sim = score_of(g, d); b->line = 0;
}

static size_t utf8_next(const char *w, size_t n, size_t i) {
    i++;
    while (i < n && (((unsigned char)w[i]) & 0xC0) == 0x80) i++;
    return i;
}
static int glyph_is(const md_glyph *g, const char *w, size_t n) { return g->wlen == n && memcmp(g->word, w, n) == 0; }
static uint64_t fnv64(const char *p, size_t n) {
    uint64_t h = 1469598103934665603ull;
    for (size_t i = 0; i < n; i++) { h ^= (unsigned char)p[i]; h *= 1099511628211ull; }
    return h;
}

/* ---- ghép ký tự: các ký tự RIÊNG BIỆT của chữ cần tìm -> danh sách mẫu (một mảng chung, tổng <= số mẫu) (R25-07) ---- */
typedef struct { size_t off, len; } md_span;
typedef struct {
    int nch, nd;          /* số ký tự, số ký tự riêng biệt */
    int *did;             /* nch: ký tự k -> ký tự riêng biệt */
    md_span *ds;          /* nd: vị trí ký tự riêng biệt trong chữ */
    int *start, *cnt;     /* nd: đoạn trong pool */
    int *pool;            /* chỉ số mẫu, theo thứ tự trong từ điển */
} md_chars;
static void chars_free(md_chars *c) { free(c->did); free(c->ds); free(c->start); free(c->cnt); free(c->pool); }
static int dlookup(const int *hs, size_t hcap, const md_span *ds, const char *word, const char *p, size_t len) {
    for (size_t i = (size_t)fnv64(p, len) & (hcap - 1); hs[i]; i = (i + 1) & (hcap - 1)) {
        int j = hs[i] - 1;
        if (ds[j].len == len && memcmp(word + ds[j].off, p, len) == 0) return j;
    }
    return -1;
}
/* MD_FOUND = mọi ký tự đều có mẫu; MD_NOTFOUND = có ký tự không có mẫu; MD_NOMEM / MD_CANCELLED */
static int chars_build(md_chars *c, md_scan *s, const md_dict *d, const char *word, size_t wlen, int nch) {
    memset(c, 0, sizeof *c);
    c->nch = nch;
    size_t hcap = 16; while (hcap < (size_t)nch * 2) hcap <<= 1;
    int *hs = (int *)calloc(hcap, sizeof(int)), *gd = (int *)malloc((size_t)(d->n > 0 ? d->n : 1) * sizeof(int));
    c->did = (int *)malloc((size_t)nch * sizeof(int)); c->ds = (md_span *)malloc((size_t)nch * sizeof(md_span));
    if (!hs || !gd || !c->did || !c->ds) { free(hs); free(gd); return MD_NOMEM; }
    size_t maxlen = 0, i = 0;
    for (int k = 0; k < nch; k++) {
        size_t j = utf8_next(word, wlen, i), len = j - i;
        int q = dlookup(hs, hcap, c->ds, word, word + i, len);
        if (q < 0) {
            size_t h = (size_t)fnv64(word + i, len) & (hcap - 1);
            while (hs[h]) h = (h + 1) & (hcap - 1);
            q = c->nd++; c->ds[q].off = i; c->ds[q].len = len; hs[h] = q + 1;
            if (len > maxlen) maxlen = len;
        }
        c->did[k] = q; i = j;
    }
    c->start = (int *)calloc((size_t)c->nd, sizeof(int)); c->cnt = (int *)calloc((size_t)c->nd, sizeof(int));
    c->pool = (int *)malloc((size_t)(d->n > 0 ? d->n : 1) * sizeof(int));
    if (!c->start || !c->cnt || !c->pool) { free(hs); free(gd); return MD_NOMEM; }
    for (int g = 0; g < d->n; g++) {                 /* một lượt qua từ điển: mẫu -> ký tự riêng biệt */
        if (tick(s, 1)) { free(hs); free(gd); return MD_CANCELLED; }
        gd[g] = (d->g[g].wlen >= 1 && d->g[g].wlen <= maxlen) ? dlookup(hs, hcap, c->ds, word, d->g[g].word, d->g[g].wlen) : -1;
        if (gd[g] >= 0) c->cnt[gd[g]]++;
    }
    int acc = 0;
    for (int q = 0; q < c->nd; q++) { c->start[q] = acc; acc += c->cnt[q]; c->cnt[q] = 0; }
    for (int g = 0; g < d->n; g++) if (gd[g] >= 0) { int q = gd[g]; c->pool[c->start[q] + c->cnt[q]++] = g; }
    free(hs); free(gd);
    for (int q = 0; q < c->nd; q++) if (c->cnt[q] == 0) return MD_NOTFOUND;   /* ký tự không có trong từ điển */
    return MD_FOUND;
}

/* ---- ghép có quay lui: bộ nhớ trạng thái thất bại (tầng, ô ký tự trước) (R25-04) ---- */
typedef struct { uint64_t *t; size_t cap, n; } md_memo;
#define MD_MEMO_MAX ((size_t)1 << 22)
static uint64_t memo_key(int level, const md_box *b) {   /* tầng < 2048, x,y < 32768, w,h <= 512: 11+15+15+10+10 bit */
    return ((((((uint64_t)level << 15) | (uint64_t)b->x) << 15 | (uint64_t)b->y) << 10 | (uint64_t)b->w) << 10 | (uint64_t)b->h) + 1;
}
static size_t memo_slot(uint64_t k, size_t cap) { k ^= k >> 33; k *= 0xff51afd7ed558ccdULL; k ^= k >> 33; return (size_t)k & (cap - 1); }
static int memo_has(const md_memo *m, uint64_t k) {
    if (!m->t) return 0;
    for (size_t i = memo_slot(k, m->cap); m->t[i]; i = (i + 1) & (m->cap - 1)) if (m->t[i] == k) return 1;
    return 0;
}
static void memo_add(md_memo *m, uint64_t k) {
    if ((m->n + 1) * 2 > m->cap) {                   /* nới bảng; không nới được -> bỏ qua (vẫn đúng, chỉ chậm hơn) */
        size_t nc = m->cap ? m->cap * 2 : 1024;
        if (nc > MD_MEMO_MAX) return;
        uint64_t *nt = (uint64_t *)calloc(nc, sizeof(uint64_t));
        if (!nt) return;
        for (size_t i = 0; i < m->cap; i++) if (m->t[i]) {
            size_t j = memo_slot(m->t[i], nc);
            while (nt[j]) j = (j + 1) & (nc - 1);
            nt[j] = m->t[i];
        }
        free(m->t); m->t = nt; m->cap = nc;
    }
    size_t i = memo_slot(k, m->cap);
    while (m->t[i]) { if (m->t[i] == k) return; i = (i + 1) & (m->cap - 1); }
    m->t[i] = k; m->n++;
}
typedef struct { int x, k, c, dead; } md_iter;       /* vị trí lặp kế tiếp của một tầng */
/* Ứng viên kế cho ký tự sau ô prev: x từ prev.x + prev.w (HẲN bên phải — R25-03) tới thêm max(2, cao) cột,
   lệch dọc 0, -1, +1, … tới max(1, cao/2), theo thứ tự mẫu. 1 = có (out), 0 = hết, MD_CANCELLED, MD_TOOMANY. */
static int iter_next(md_scan *s, const md_dict *d, const int *cands, int nc, int sim, md_iter *it,
                     const md_box *prev, md_box *out, long *work) {
    int ph = prev->h, gap = ph > 2 ? ph : 2, dyMax = ph / 2 > 1 ? ph / 2 : 1;
    int xhi = prev->x + prev->w + gap;
    if (xhi > s->W - 1) xhi = s->W - 1;
    for (; it->x <= xhi; it->x++, it->k = 0) {
        for (; it->k <= 2 * dyMax; it->k++, it->c = 0) {
            int y = prev->y + ((it->k & 1) ? -((it->k + 1) / 2) : (it->k / 2));
            if (y < 0 || y >= s->H) continue;
            for (; it->c < nc; it->c++) {
                const md_glyph *g = &d->g[cands[it->c]];
                if (++*work > MD_MAX_CHAIN_WORK) return MD_TOOMANY;
                if (tick(s, cost_of(g))) return MD_CANCELLED;
                if (it->x + g->w > s->W || y + g->h > s->H) continue;
                md_diff m;
                if (fits(s, g, it->x, y, limit_of(g, sim), &m)) { put_box(out, g, cands[it->c], it->x, y, m); it->c++; return 1; }
            }
        }
    }
    return 0;
}

int md_find_word(const md_dict *d, const unsigned char *fg, int W, int H, int sim, const char *word, size_t wlen,
                 md_box *boxes, int boxcap, int *nbox, md_cancel_fn cancel, void *ctx) {
    if (nbox) *nbox = 0;
    if (!d || !fg || !word || wlen == 0 || d->n == 0) return MD_NOTFOUND;
    if (wlen > MD_MAX_WORD) return MD_TOOMANY;
    md_scan s; int r = scan_init(&s, fg, W, H, cancel, ctx);
    if (r != MD_FOUND) return r;
    int rc = MD_NOTFOUND, nw = 0, *whole = (int *)malloc((size_t)d->n * sizeof(int));
    if (!whole) { free(s.ii); return MD_NOMEM; }
    for (int i = 0; i < d->n; i++) {
        if (tick(&s, 1)) { free(whole); free(s.ii); return MD_CANCELLED; }
        if (glyph_is(&d->g[i], word, wlen)) whole[nw++] = i;
    }
    if (nw > 0) {                                   /* mẫu nguyên từ */
        for (int y = 0; y < H && rc == MD_NOTFOUND; y++)
            for (int x = 0; x < W && rc == MD_NOTFOUND; x++)
                for (int c = 0; c < nw; c++) {
                    const md_glyph *g = &d->g[whole[c]];
                    if (tick(&s, cost_of(g))) { rc = MD_CANCELLED; break; }     /* đếm cả mẫu không vừa ảnh */
                    if (x + g->w > W || y + g->h > H) continue;
                    md_diff m;
                    if (fits(&s, g, x, y, limit_of(g, sim), &m)) {
                        if (boxcap > 0 && boxes) { put_box(&boxes[0], g, whole[c], x, y, m); if (nbox) *nbox = 1; }
                        rc = MD_FOUND; break;
                    }
                }
        free(whole); free(s.ii); return rc;
    }
    free(whole);
    /* ghép từng ký tự UTF-8 */
    int nch = 0;
    for (size_t i = 0; i < wlen; i = utf8_next(word, wlen, i)) nch++;
    if (nch < 2) { free(s.ii); return MD_NOTFOUND; }
    md_chars ch;
    rc = chars_build(&ch, &s, d, word, wlen, nch);
    md_box *chain = rc == MD_FOUND ? (md_box *)calloc((size_t)nch, sizeof(md_box)) : NULL;
    md_iter *it = rc == MD_FOUND ? (md_iter *)calloc((size_t)nch, sizeof(md_iter)) : NULL;
    if (rc == MD_FOUND && (!chain || !it)) rc = MD_NOMEM;
    if (rc != MD_FOUND) { chars_free(&ch); free(chain); free(it); free(s.ii); return rc; }
    rc = MD_NOTFOUND;
    md_memo memo = { NULL, 0, 0 };
    long work = 0;
    const int *c0 = ch.pool + ch.start[ch.did[0]]; int n0 = ch.cnt[ch.did[0]];
    for (int y = 0; y < H && rc == MD_NOTFOUND; y++)
        for (int x = 0; x < W && rc == MD_NOTFOUND; x++)
            for (int c = 0; c < n0 && rc == MD_NOTFOUND; c++) {
                const md_glyph *g = &d->g[c0[c]];
                if (tick(&s, cost_of(g))) { rc = MD_CANCELLED; break; }
                if (x + g->w > W || y + g->h > H) continue;
                md_diff m;
                if (!fits(&s, g, x, y, limit_of(g, sim), &m)) continue;
                put_box(&chain[0], g, c0[c], x, y, m);
                int level = 1;
                it[1].x = chain[0].x + chain[0].w; it[1].k = 0; it[1].c = 0;
                it[1].dead = memo_has(&memo, memo_key(1, &chain[0]));
                for (;;) {
                    int q = ch.did[level];
                    int rr = it[level].dead ? 0 : iter_next(&s, d, ch.pool + ch.start[q], ch.cnt[q], sim, &it[level],
                                                            &chain[level - 1], &chain[level], &work);
                    if (rr < 0) { rc = rr; break; }              /* MD_CANCELLED / MD_TOOMANY */
                    if (rr == 1) {
                        if (level + 1 == nch) { rc = MD_FOUND; break; }
                        level++;
                        it[level].x = chain[level - 1].x + chain[level - 1].w; it[level].k = 0; it[level].c = 0;
                        it[level].dead = memo_has(&memo, memo_key(level, &chain[level - 1]));
                        continue;
                    }
                    /* tầng này hết ứng viên: trạng thái (tầng, ô trước) không dẫn tới chữ đủ — ghi nhớ rồi lùi */
                    if (!it[level].dead) memo_add(&memo, memo_key(level, &chain[level - 1]));
                    if (--level == 0) break;
                }
                if (rc == MD_FOUND) {
                    int nb = nch < boxcap ? nch : boxcap;
                    if (boxes) for (int k = 0; k < nb; k++) boxes[k] = chain[k];
                    if (nbox) *nbox = boxes ? nb : 0;
                }
            }
    free(memo.t); chars_free(&ch); free(chain); free(it); free(s.ii);
    return rc;
}

/* ứng viên OCR mang sẵn khoá sắp xếp (không dùng biến toàn cục — R25-08) */
typedef struct { int x, y, g, rank, mis, on, area; } md_cand;
static int cand_cmp(const void *pa, const void *pb) {
    const md_cand *a = (const md_cand *)pa, *b = (const md_cand *)pb;
    long long l = (long long)a->mis * b->on, r = (long long)b->mis * a->on;      /* tỉ lệ lệch nhỏ trước */
    if (l != r) return l < r ? -1 : 1;
    if (a->area != b->area) return a->area > b->area ? -1 : 1;                   /* mẫu lớn trước */
    if (a->y != b->y) return a->y < b->y ? -1 : 1;
    if (a->x != b->x) return a->x < b->x ? -1 : 1;
    return a->rank < b->rank ? -1 : (a->rank > b->rank);
}
static int box_top_cmp(const void *pa, const void *pb) {
    const md_box *a = (const md_box *)pa, *b = (const md_box *)pb;
    if (a->y != b->y) return a->y < b->y ? -1 : 1;
    return a->x < b->x ? -1 : (a->x > b->x);
}
static int box_line_cmp(const void *pa, const void *pb) {
    const md_box *a = (const md_box *)pa, *b = (const md_box *)pb;
    if (a->line != b->line) return a->line < b->line ? -1 : 1;
    if (a->x != b->x) return a->x < b->x ? -1 : 1;
    return a->y < b->y ? -1 : (a->y > b->y);
}

int md_ocr(const md_dict *d, const unsigned char *fg, int W, int H, int sim, md_box **out, int *nout,
           md_cancel_fn cancel, void *ctx) { return md_ocr_over(d, fg, W, H, sim, 0, out, nout, cancel, ctx); }
/* over: a match goes when it shares more than this part (common points / points of both together) with a better one */
int md_ocr_over(const md_dict *d, const unsigned char *fg, int W, int H, int sim, double over, md_box **out, int *nout,
                md_cancel_fn cancel, void *ctx) {
    if (out) *out = NULL;
    if (nout) *nout = 0;
    if (!d || !fg || !out || !nout || d->n == 0) return MD_NOTFOUND;
    md_scan s; int r = scan_init(&s, fg, W, H, cancel, ctx);
    if (r != MD_FOUND) return r;
    md_cand *cand = NULL; size_t nc = 0, cc = 0; int rc = MD_FOUND;
    const int *order = order_of((md_dict *)d); if (!order) { free(s.ii); return MD_NOMEM; }
    for (int rank = 0; rank < d->n && rc == MD_FOUND; rank++) {
        const int gi = order[rank]; const md_glyph *g = &d->g[gi]; md_limit limit = limit_of(g, sim);
        unsigned long cost = cost_of(g);
        if (tick(&s, 1)) { rc = MD_CANCELLED; break; }
        for (int y = 0; y + g->h <= H && rc == MD_FOUND; y++)
            for (int x = 0; x + g->w <= W; x++) {
                if (tick(&s, cost)) { rc = MD_CANCELLED; break; }
                md_diff m;
                if (!fits(&s, g, x, y, limit, &m)) continue;
                if (nc == cc) {
                    if (cc >= MD_MAX_CAND) { rc = MD_TOOMANY; break; }
                    size_t ncap = cc ? cc * 2 : 256; if (ncap > MD_MAX_CAND) ncap = MD_MAX_CAND;
                    md_cand *nn = (md_cand *)realloc(cand, ncap * sizeof(md_cand));
                    if (!nn) { rc = MD_NOMEM; break; }
                    cand = nn; cc = ncap;
                }
                cand[nc].x = x; cand[nc].y = y; cand[nc].g = gi; cand[nc].rank = rank; loss_of(g, m, &cand[nc].mis, &cand[nc].on);
                cand[nc].area = g->w * g->h; nc++;
            }
    }
    free(s.ii); s.ii = NULL;                          /* s còn dùng để đếm công việc/huỷ ở các pha sau */
    if (rc != MD_FOUND) { free(cand); return rc; }
    if (nc == 0) { free(cand); return MD_NOTFOUND; }
    qsort(cand, nc, sizeof(md_cand), cand_cmp);
    unsigned char *occ = (unsigned char *)calloc((size_t)W * (size_t)H, 1);
    md_box *acc = (md_box *)malloc(nc * sizeof(md_box)); size_t na = 0;
    if (!occ || !acc) { free(occ); free(acc); free(cand); return MD_NOMEM; }
    for (size_t k = 0; k < nc; k++) {                 /* chọn tham lam không chồng lấn */
        const md_glyph *g = &d->g[cand[k].g]; int x = cand[k].x, y = cand[k].y, free_ = 1;
        if (tick(&s, cost_of(g))) { free(occ); free(acc); free(cand); return MD_CANCELLED; }
        for (int rr = 0; rr < g->h && free_; rr++) {
            const unsigned char *o = occ + (size_t)(y + rr) * W + x;
            for (int c = 0; c < g->w; c++) if (o[c]) { free_ = 0; break; }
        }
        if (!free_ && over <= 0) continue;
        if (!free_ && over < 1) {
            size_t q = 0; for (; q < na; q++) {
                int u = (x + g->w < acc[q].x + acc[q].w ? x + g->w : acc[q].x + acc[q].w) - (x > acc[q].x ? x : acc[q].x), v = (y + g->h < acc[q].y + acc[q].h ? y + g->h : acc[q].y + acc[q].h) - (y > acc[q].y ? y : acc[q].y);
                if (u > 0 && v > 0 && (double)u * v > over * ((double)g->w * g->h + (double)acc[q].w * acc[q].h - (double)u * v)) break;
            }
            if (tick(&s, 1 + (unsigned long)q / 64)) { free(occ); free(acc); free(cand); return MD_CANCELLED; }
            if (q < na) continue;
        }
        for (int rr = 0; rr < g->h; rr++) memset(occ + (size_t)(y + rr) * W + x, 1, (size_t)g->w);
        acc[na].x = x; acc[na].y = y; acc[na].w = g->w; acc[na].h = g->h; acc[na].glyph = cand[k].g;
        acc[na].sim = (int)((100LL * (cand[k].on - cand[k].mis)) / cand[k].on); acc[na].line = -1; na++;
    }
    free(occ); free(cand);
    /* gom dòng: theo đỉnh; ô thuộc dòng nếu phần chồng dọc >= nửa chiều cao nhỏ hơn. Chỉ xét dòng còn MỞ (đáy > đỉnh
       ô hiện tại): ô sau có đỉnh không nhỏ hơn nên dòng đã đóng không bao giờ chồng lại — tuyến tính theo số ô (R25-06). */
    qsort(acc, na, sizeof(md_box), box_top_cmp);
    int *ltop = (int *)malloc(na * sizeof(int)), *lbot = (int *)malloc(na * sizeof(int)), *act = (int *)malloc(na * sizeof(int));
    int nl = 0, nact = 0;
    if (!ltop || !lbot || !act) { free(ltop); free(lbot); free(act); free(acc); return MD_NOMEM; }
    for (size_t k = 0; k < na; k++) {
        if (tick(&s, 1)) { free(ltop); free(lbot); free(act); free(acc); return MD_CANCELLED; }
        int t = acc[k].y, bt = acc[k].y + acc[k].h, found = -1, w2 = 0;
        for (int q = 0; q < nact; q++) if (lbot[act[q]] > t) act[w2++] = act[q];
        nact = w2;
        for (int q = nact - 1; q >= 0 && found < 0; q--) {
            int l = act[q];
            int ov = (bt < lbot[l] ? bt : lbot[l]) - (t > ltop[l] ? t : ltop[l]);
            int mh = acc[k].h < lbot[l] - ltop[l] ? acc[k].h : lbot[l] - ltop[l];
            if (ov * 2 >= mh && ov > 0) found = l;
        }
        if (found < 0) { found = nl++; ltop[found] = t; lbot[found] = bt; act[nact++] = found; }
        else { if (t < ltop[found]) ltop[found] = t; if (bt > lbot[found]) lbot[found] = bt; }
        acc[k].line = found;
    }
    free(ltop); free(lbot); free(act);
    qsort(acc, na, sizeof(md_box), box_line_cmp);
    for (size_t k = 0; k < na; k++) { const md_glyph *g = &d->g[acc[k].glyph]; acc[k].x += g->left; acc[k].w += g->right - g->left; }      /* left and right move the two sides, as observed */
    *out = acc; *nout = (int)na;
    return MD_FOUND;
}
