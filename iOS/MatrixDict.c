/* MatrixDict — xem MatrixDict.h. Mã tự viết cho XtouchPR (định dạng dòng suy từ client matrix_dict.js của bản gốc). */
#include "MatrixDict.h"
#include <stdatomic.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

typedef struct {
    char *word; size_t wlen;
    int w, h, left, right, points;   /* points = số điểm GHI trong dòng (giữ nguyên khi xuất lại) */
    int on;                          /* số điểm bật THẬT của mẫu */
    unsigned char *bits;             /* h*w, theo hàng, 0/1 */
} md_glyph;

struct md_dict { md_glyph *g; int n, cap; size_t cells; int *slot, slots; };   /* cells = tổng rộng×cao đã giải mã của từ điển */
static _Atomic size_t g_cells_all;   /* tổng cells của MỌI từ điển đang sống (trần MD_MAX_ALL_CELLS) */

#define MD_MAX_CAND 200000           /* trần số ứng viên của md_ocr */
#define MD_CANCEL_EVERY 4096         /* gọi cancel sau mỗi chừng này đơn vị công việc (~ vị trí thử) */

static void seterr(char *err, size_t cap, const char *msg) {
    if (err && cap) { snprintf(err, cap, "%s", msg); }
}

md_dict *md_dict_new(void) { return (md_dict *)calloc(1, sizeof(md_dict)); }

static void glyph_free(md_glyph *g) { free(g->word); free(g->bits); }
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
    free(d->g); free(d->slot); free(d);
}

int md_dict_count(const md_dict *d) { return d ? d->n : 0; }

/* Equal glyphs are found through a table of their hashes (slot: glyph + 1, 0 = free), built when it is first asked for and again when half full or after a removal. */
static uint64_t glyph_hash(const md_glyph *g) {
    uint64_t h = 1469598103934665603ull ^ ((uint64_t)(unsigned)g->w << 32 | (unsigned)g->h);
    for (size_t i = 0; i < g->wlen; i++) { h ^= (unsigned char)g->word[i]; h *= 1099511628211ull; }
    for (size_t i = 0; i < (size_t)g->w * (size_t)g->h; i++) { h ^= g->bits[i]; h *= 1099511628211ull; }
    return h ^ h >> 29;
}
static int glyph_same(const md_glyph *a, const md_glyph *b) {
    return a->w == b->w && a->h == b->h && a->wlen == b->wlen && !memcmp(a->word, b->word, a->wlen) && !memcmp(a->bits, b->bits, (size_t)a->w * (size_t)a->h);
}
static int slot_put(md_dict *d, int i) { unsigned k = (unsigned)glyph_hash(&d->g[i]) & (unsigned)(d->slots - 1); while (d->slot[k]) { if (glyph_same(&d->g[d->slot[k] - 1], &d->g[i])) return d->slot[k] - 1; k = (k + 1) & (unsigned)(d->slots - 1); } d->slot[k] = i + 1; return -1; }
int md_dict_drop_repeated(md_dict *d) {
    if (!d || d->n < 1) return 0;
    if (!d->slot || 2 * d->n > d->slots) {
        int want = 64; while (want < 4 * d->n) want *= 2;
        int *t = (int *)calloc((size_t)want, sizeof(int)); if (!t) return 0;
        free(d->slot); d->slot = t; d->slots = want; for (int i = 0; i < d->n - 1; i++) slot_put(d, i);
    }
    if (slot_put(d, d->n - 1) < 0) return 0;
    dict_drop(d, &d->g[--d->n]); return 1;
}
int md_dict_remove(md_dict *d, const char *line, size_t len) {
    if (!d || md_dict_add_line(d, line, len, NULL, 0) != 1) return 0;
    int last = d->n - 1, i = 0; while (i < last && !glyph_same(&d->g[i], &d->g[last])) i++;
    dict_drop(d, &d->g[--d->n]); if (i >= d->n) return 0;
    dict_drop(d, &d->g[i]); memmove(d->g + i, d->g + i + 1, (size_t)(--d->n - i) * sizeof(md_glyph)); free(d->slot); d->slot = NULL; d->slots = 0; return 1;
}

static int is_digits(const char *s, size_t n, int allow_minus) {
    size_t i = 0;
    if (allow_minus && n > 0 && s[0] == '-') i = 1;
    if (i >= n || n - i > 9) return 0;                 /* rỗng hoặc quá 9 chữ số (tránh tràn int) */
    for (; i < n; i++) if (s[i] < '0' || s[i] > '9') return 0;
    return 1;
}
static int to_int(const char *s, size_t n) {
    int neg = 0, v = 0; size_t i = 0;
    if (n && s[0] == '-') { neg = 1; i = 1; }
    for (; i < n; i++) v = v * 10 + (s[i] - '0');
    return neg ? -v : v;
}
static int hexval(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}
/* Tách "a.b.c" thành tối đa 3 phần; trả số phần (4 = quá nhiều). */
static int split_dots(const char *s, size_t n, const char *p[3], size_t pl[3]) {
    int k = 0; size_t st = 0;
    for (size_t i = 0; i <= n; i++) {
        if (i == n || s[i] == '.') {
            if (k == 3) return 4;
            p[k] = s + st; pl[k] = i - st; k++; st = i + 1;
        }
    }
    return k;
}

int md_dict_add_line(md_dict *d, const char *line, size_t len, char *err, size_t errcap) {
    if (!d || !line) { seterr(err, errcap, "từ điển/dòng NULL"); return 0; }
    while (len && (line[0] == ' ' || line[0] == '\t' || line[0] == '\r' || line[0] == '\n')) { line++; len--; }
    while (len && (line[len-1] == ' ' || line[len-1] == '\t' || line[len-1] == '\r' || line[len-1] == '\n')) len--;
    if (len == 0) { seterr(err, errcap, "dòng rỗng"); return 0; }
    if (len > MD_MAX_LINE) { seterr(err, errcap, "dòng quá dài"); return 0; }
    if (d->n >= MD_MAX_GLYPHS) { seterr(err, errcap, "từ điển quá nhiều mẫu"); return -2; }

    /* vị trí các dấu '$' */
    size_t dol[MD_MAX_WORD + 8]; int nd = 0;
    for (size_t i = 0; i < len; i++) if (line[i] == '$') {
        if (nd >= (int)(sizeof dol / sizeof dol[0])) { seterr(err, errcap, "quá nhiều dấu $"); return 0; }
        dol[nd++] = i;
    }
    if (nd < 3) { seterr(err, errcap, "cần dạng BITS$chữ$trái.phải.điểm$cao[.rộng]"); return 0; }
    /* các phần cuối */
    const char *last = line + dol[nd-1] + 1;          size_t lastn = len - dol[nd-1] - 1;
    const char *sec  = line + dol[nd-2] + 1;          size_t secn  = dol[nd-1] - dol[nd-2] - 1;
    const char *thr  = line + dol[nd-3] + 1;          size_t thrn  = dol[nd-2] - dol[nd-3] - 1;
    int simple = nd >= 4 && is_digits(last, lastn, 0) && is_digits(sec, secn, 0) && is_digits(thr, thrn, 0);
    int left = 0, right = 0, points, h, w = 0, wgiven = 0;
    size_t wend;                                      /* chữ = line[dol[0]+1 .. wend) */
    if (simple) {
        w = to_int(last, lastn); h = to_int(sec, secn); points = to_int(thr, thrn); wgiven = 1;
        wend = dol[nd-3];
    } else {
        const char *p[3]; size_t pl[3];
        if (split_dots(sec, secn, p, pl) != 3 || !is_digits(p[0], pl[0], 1) || !is_digits(p[1], pl[1], 1)
            || !is_digits(p[2], pl[2], 0)) {
            seterr(err, errcap, "phần trái.phải.điểm sai"); return 0;
        }
        left = to_int(p[0], pl[0]); right = to_int(p[1], pl[1]); points = to_int(p[2], pl[2]);
        int k = split_dots(last, lastn, p, pl);
        if (k < 1 || k > 2 || !is_digits(p[0], pl[0], 0) || (k == 2 && !is_digits(p[1], pl[1], 0))) {
            seterr(err, errcap, "phần cao[.rộng] sai"); return 0;
        }
        h = to_int(p[0], pl[0]); if (k == 2) { w = to_int(p[1], pl[1]); wgiven = 1; }
        wend = dol[nd-2];
    }
    if (h < 1 || h > MD_MAX_SIDE) { seterr(err, errcap, "chiều cao ngoài 1..512"); return 0; }
    size_t wstart = dol[0] + 1;
    if (wend <= wstart) { seterr(err, errcap, "thiếu chữ"); return 0; }
    size_t wlen = wend - wstart;
    if (wlen > MD_MAX_WORD) { seterr(err, errcap, "chữ quá dài"); return 0; }

    /* BITS: hex [@ đuôi 0/1 tối đa 3] */
    const char *bits = line; size_t bn = dol[0], hexn = bn, tailn = 0; const char *tail = NULL;
    for (size_t i = 0; i < bn; i++) if (bits[i] == '@') { hexn = i; tail = bits + i + 1; tailn = bn - i - 1; break; }
    if (tail && (tailn == 0 || tailn > 3)) { seterr(err, errcap, "đuôi @ phải 1..3 bit"); return 0; }
    for (size_t i = 0; i < hexn; i++) if (hexval(bits[i]) < 0) { seterr(err, errcap, "BITS không phải hex"); return 0; }
    for (size_t i = 0; i < tailn; i++) if (tail[i] != '0' && tail[i] != '1') { seterr(err, errcap, "đuôi @ chỉ gồm 0/1"); return 0; }
    if (hexn > (size_t)MD_MAX_SIDE * MD_MAX_SIDE / 4 + 1) { seterr(err, errcap, "BITS quá dài"); return 0; }
    size_t nbits = hexn * 4 + tailn;
    if (!wgiven) w = (int)(nbits / (size_t)h);       /* dòng không ghi rộng: suy từ số bit (ghi rõ 0 = sai) */
    if (w < 1 || w > MD_MAX_SIDE) { seterr(err, errcap, "chiều rộng ngoài 1..512"); return 0; }

    /* trần bộ nhớ điểm giải mã: mẫu rộng×cao tốn rộng×cao byte dù BITS ngắn (R25-02) */
    size_t cells = (size_t)w * (size_t)h;
    if (d->cells + cells > MD_MAX_DICT_CELLS) { seterr(err, errcap, "từ điển vượt trần 64 MiB điểm giải mã"); return -2; }
    if (atomic_fetch_add(&g_cells_all, cells) + cells > MD_MAX_ALL_CELLS) {
        atomic_fetch_sub(&g_cells_all, cells);
        seterr(err, errcap, "vượt trần 256 MiB điểm giải mã của mọi từ điển đang mở");
        return -2;
    }
    md_glyph g; memset(&g, 0, sizeof g);
    g.w = w; g.h = h; g.left = left; g.right = right; g.points = points; g.wlen = wlen;
    g.bits = (unsigned char *)calloc(cells, 1);
    g.word = (char *)malloc(wlen + 1);
    if (!g.bits || !g.word) { atomic_fetch_sub(&g_cells_all, cells); glyph_free(&g); seterr(err, errcap, "hết bộ nhớ"); return -2; }
    memcpy(g.word, line + wstart, wlen); g.word[wlen] = 0;
    size_t need = (size_t)w * (size_t)h;
    for (size_t idx = 0; idx < need && idx < nbits; idx++) {
        int bit;
        if (idx < hexn * 4) bit = (hexval(bits[idx / 4]) >> (3 - (int)(idx % 4))) & 1;
        else bit = tail[idx - hexn * 4] == '1';
        if (bit) {
            size_t col = idx / (size_t)h, row = idx % (size_t)h;     /* theo cột */
            g.bits[row * (size_t)w + col] = 1; g.on++;
        }
    }
    if (d->n == d->cap) {
        int nc = d->cap ? d->cap * 2 : 16;
        if (nc > MD_MAX_GLYPHS) nc = MD_MAX_GLYPHS;
        md_glyph *ng = (md_glyph *)realloc(d->g, (size_t)nc * sizeof(md_glyph));
        if (!ng) { atomic_fetch_sub(&g_cells_all, cells); glyph_free(&g); seterr(err, errcap, "hết bộ nhớ"); return -2; }
        d->g = ng; d->cap = nc;
    }
    d->g[d->n++] = g;
    d->cells += cells;
    return 1;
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
    size_t nb = (size_t)g->w * (size_t)g->h, nhex = (nb + 3) / 4, o = 0;
    char tailbuf[64];
    int tl = snprintf(tailbuf, sizeof tailbuf, "$%d.%d.%d$%d.%d", g->left, g->right, g->points, g->h, g->w);
    size_t total = nhex + 1 + g->wlen + (size_t)(tl > 0 ? tl : 0);
    if (!buf || cap == 0) return total;
    static const char HX[] = "0123456789ABCDEF";
    for (size_t k = 0; k < nhex; k++) {
        int v = 0;
        for (int b = 0; b < 4; b++) {
            size_t idx = k * 4 + (size_t)b; int bit = 0;
            if (idx < nb) { size_t col = idx / (size_t)g->h, row = idx % (size_t)g->h; bit = g->bits[row * (size_t)g->w + col]; }
            v = (v << 1) | bit;
        }
        if (o + 1 < cap) buf[o] = HX[v];
        o++;
    }
    if (o + 1 < cap) buf[o] = '$';
    o++;
    for (size_t k = 0; k < g->wlen; k++, o++) if (o + 1 < cap) buf[o] = g->word[k];
    for (int k = 0; k < tl; k++, o++) if (o + 1 < cap) buf[o] = tailbuf[k];
    buf[o < cap ? o : cap - 1] = 0;
    return total;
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
/* Similarity as measured on the original: 1 - missing / points of the glyph - surplus / cells; it has to reach sim / 100. Kept as a loss in whole numbers: missing * cells + surplus * points, of points * cells. */
typedef long long md_loss;
#define MD_NONE 0x7fffffffffffffffLL
static md_loss whole_of(const md_glyph *g) { return (md_loss)(g->on > 0 ? g->on : 1) * g->w * g->h; }
static md_loss limit_of(const md_glyph *g, int sim) { if (sim < 0) sim = 0; if (sim > 100) sim = 100; return (100 - sim) * whole_of(g) / 100; }
static int score_of(const md_glyph *g, md_loss d) { md_loss w = whole_of(g); return d >= w ? 0 : (int)(100 * (w - d) / w); }
/* Compares at (x, y); 0 = too different. First the count of points alone. */
static int fits(const md_scan *s, const md_glyph *g, int x, int y, md_loss l, md_loss *d) {
    md_loss f = win_sum(s, x, y, g->w, g->h), on = g->on > 0 ? g->on : 1, cells = (md_loss)g->w * g->h, sum = 0;
    if ((f > g->on ? (f - g->on) * on : (g->on - f) * cells) > l) return 0;
    for (int r = 0; r < g->h; r++) {
        const unsigned char *row = s->fg + (size_t)(y + r) * s->W + x, *gr = g->bits + (size_t)r * g->w; int miss = 0, surplus = 0;
        for (int c = 0; c < g->w; c++) { if (gr[c]) miss += !row[c]; else surplus += row[c] != 0; }
        sum += miss * cells + surplus * on; if (sum > l) return 0;
    }
    *d = sum; return 1;
}
static void put_box(md_box *b, const md_glyph *g, int gi, int x, int y, md_loss d) {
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
                md_loss m;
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
                    md_loss m;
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
                md_loss m;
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
typedef struct { int x, y, g, area; md_loss mis, on; } md_cand;
__extension__ typedef __int128 md_wide;
static int cand_cmp(const void *pa, const void *pb) {
    const md_cand *a = (const md_cand *)pa, *b = (const md_cand *)pb;
    md_wide l = (md_wide)a->mis * b->on, r = (md_wide)b->mis * a->on;      /* tỉ lệ lệch nhỏ trước */
    if (l != r) return l < r ? -1 : 1;
    if (a->area != b->area) return a->area > b->area ? -1 : 1;                   /* mẫu lớn trước */
    if (a->y != b->y) return a->y < b->y ? -1 : 1;
    if (a->x != b->x) return a->x < b->x ? -1 : 1;
    return a->g < b->g ? -1 : (a->g > b->g);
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
    md_loss *row = (md_loss *)malloc(3 * (size_t)W * sizeof(md_loss)); if (!row) { free(s.ii); return MD_NOMEM; }      /* the loss above, here and below: of matches one under the other the best stands */
    if (sim < 20) sim = 20;                           /* the original reports nothing that is less alike */
    for (int gi = 0; gi < d->n && rc == MD_FOUND; gi++) {
        const md_glyph *g = &d->g[gi]; md_loss limit = limit_of(g, sim), *up = row, *at = row + W, *down = row + 2 * (size_t)W;
        unsigned long cost = cost_of(g); int last = H - g->h, wide = W - g->w;
        if (tick(&s, 1)) { rc = MD_CANCELLED; break; }
        if (last < 0 || wide < 0) continue;
        for (int x = 0; x <= wide; x++) up[x] = at[x] = MD_NONE;
        for (int y = -1; y <= last && rc == MD_FOUND; y++) {      /* works out the row below y, then gives the matches of row y */
            for (int x = 0; x <= wide; x++) {
                down[x] = MD_NONE; if (y < last) { if (tick(&s, cost)) { rc = MD_CANCELLED; break; } md_loss m; if (fits(&s, g, x, y + 1, limit, &m)) down[x] = m; }
                if (at[x] == MD_NONE || up[x] <= at[x] || down[x] < at[x]) continue;
                if (nc == cc) {
                    if (cc >= MD_MAX_CAND) { rc = MD_TOOMANY; break; }
                    size_t ncap = cc ? cc * 2 : 256; if (ncap > MD_MAX_CAND) ncap = MD_MAX_CAND;
                    md_cand *nn = (md_cand *)realloc(cand, ncap * sizeof(md_cand));
                    if (!nn) { rc = MD_NOMEM; break; }
                    cand = nn; cc = ncap;
                }
                cand[nc].x = x; cand[nc].y = y; cand[nc].g = gi; cand[nc].mis = at[x]; cand[nc].on = whole_of(g);
                cand[nc].area = g->w * g->h; nc++;
            }
            md_loss *t = up; up = at; at = down; down = t;
        }
    }
    free(row);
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
        acc[na].sim = score_of(g, cand[k].mis); acc[na].line = -1; na++;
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
    *out = acc; *nout = (int)na;
    return MD_FOUND;
}
