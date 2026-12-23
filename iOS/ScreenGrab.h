/* Making a picture of the display smaller while it still lies in the surface, and telling whether it changed. Plain C without any framework: tests/soak/screen.c. */
#ifndef MOC_SCREEN_GRAB_H
#define MOC_SCREEN_GRAB_H
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* Fingerprint of w × h pixels. *seen: all pixels ORed. Eight independent lines, so that the processor works on them side by side: 4 MB take well under a millisecond. */
static uint64_t sg_mark(const unsigned char *src, size_t stride, int w, int h, uint32_t *seen){
    enum { LINES = 8 };
    const uint64_t k = 0x9E3779B97F4A7C15ull; uint64_t a[LINES], any = 0;
    for(int i = 0; i < LINES; i++) a[i] = (uint64_t)(i + 1) * 0xD6E8FEB86659FD93ull;
    size_t row = (size_t)w * 4;
    for(int y = 0; y < h; y++){
        const unsigned char *p = src + (size_t)y * stride; size_t at = 0; uint64_t v[LINES];
        for(; at + sizeof v <= row; at += sizeof v){
            memcpy(v, p + at, sizeof v);
            for(int i = 0; i < LINES; i++){ any |= v[i]; uint64_t x = (a[i] ^ v[i]) * k; a[i] = x ^ x >> 32; }
        }
        if(at < row){ memset(v, 0, sizeof v); memcpy(v, p + at, row - at); for(int i = 0; i < LINES; i++){ any |= v[i]; uint64_t x = (a[i] ^ v[i]) * k; a[i] = x ^ x >> 32; } }
    }
    uint64_t m = (uint64_t)(unsigned)w << 32 ^ (unsigned)h;
    for(int i = 0; i < LINES; i++){ m = (m ^ a[i]) * k; m ^= m >> 29; }
    *seen = (uint32_t)(any | any >> 32);
    return m ? m : 1;                                                            /* 0 = no picture */
}

/* Which source pixels a smaller pixel covers, and how much of each: `from[i]` the first one, `tap` weights that add up to 256. */
typedef struct { int n, m, tap; int *from; uint16_t *weight; } SgSpan;
static void sg_span_free(SgSpan *s){ free(s->from); free(s->weight); memset(s, 0, sizeof *s); }
static int sg_span(SgSpan *s, int n, int m){                                      /* n pixels become m <= n; 0 = done */
    if(s->from && s->n == n && s->m == m) return 0;
    sg_span_free(s);
    int tap = n / m + 2;
    s->from = malloc((size_t)m * sizeof *s->from); s->weight = calloc((size_t)m * (size_t)tap, sizeof *s->weight);
    if(!s->from || !s->weight){ sg_span_free(s); return 1; }
    for(int i = 0; i < m; i++){                                                   /* in units of 1/m source pixel: exact */
        int64_t a = (int64_t)i * n; int first = (int)(a / m), before = 0; uint16_t *w = s->weight + (size_t)i * (size_t)tap;
        for(int t = 0; t < tap; t++){                                             /* differences of rounded sums: never negative, 256 in all */
            int64_t up = (int64_t)(first + t + 1) * m - a; int sum = up >= n ? 256 : (int)((up * 256 + n / 2) / n);
            w[t] = (uint16_t)(sum - before); before = sum;
        }
        if(!w[0]){ memmove(w, w + 1, (size_t)(tap - 1) * sizeof *w); w[tap - 1] = 0; first++; }                 /* no weight 0 before the last one that counts */
        s->from[i] = first;
    }
    s->n = n; s->m = m; s->tap = tap;
    return 0;
}

typedef uint16_t SgHalf __attribute__((vector_size(8))); typedef uint32_t SgWhole __attribute__((vector_size(16)));      /* the four channels of a pixel */
typedef unsigned char SgBytes __attribute__((vector_size(16))); typedef uint16_t SgWide __attribute__((vector_size(32)));
/* sum = (more ? sum : 0) + p * k. Written with vectors, because the app is built for size and the compiler then makes slower loops. */
static void sg_add(uint16_t *restrict sum, const unsigned char *restrict p, size_t n, uint16_t k, int more){
    size_t i = 0;
    for(; i + 16 <= n; i += 16){
        SgBytes b; SgWide v, s; memcpy(&b, p + i, sizeof b); v = __builtin_convertvector(b, SgWide) * k;
        if(more){ memcpy(&s, sum + i, sizeof s); v += s; }
        memcpy(sum + i, &v, sizeof v);
    }
    for(; i < n; i++) sum[i] = (uint16_t)((more ? sum[i] : 0) + p[i] * k);
}
typedef struct { SgSpan x, y; uint16_t *line; int line_w; } SgShrink;
static void sg_shrink_free(SgShrink *s){ sg_span_free(&s->x); sg_span_free(&s->y); free(s->line); s->line = NULL; s->line_w = 0; }
/* src (w × h, four bytes a pixel in any order) becomes out (ow × oh, rows without a gap): every pixel is the average of what it covers. 0 = done, 1 = no memory or a size that is not smaller. */
static int sg_shrink(SgShrink *s, const unsigned char *src, size_t stride, int w, int h, unsigned char *out, int ow, int oh){
    if(ow < 1 || oh < 1 || ow > w || oh > h || sg_span(&s->x, w, ow) || sg_span(&s->y, h, oh)) return 1;
    if(s->line_w != w){ free(s->line); s->line = malloc((size_t)w * 4 * sizeof *s->line); s->line_w = s->line ? w : 0; if(!s->line) return 1; }
    size_t bytes = (size_t)w * 4; uint16_t *sum = s->line;
    for(int y = 0; y < oh; y++, out += (size_t)ow * 4){
        const uint16_t *wy = s->y.weight + (size_t)y * (size_t)s->y.tap; int some = 0;
        for(int t = 0; t < s->y.tap; t++){                                         /* down first: whole rows, 255 × 256 fits */
            if(wy[t]){ sg_add(sum, src + (size_t)(s->y.from[y] + t) * stride, bytes, wy[t], some); some = 1; }
        }
        for(int x = 0; x < ow; x++){
            const uint16_t *wx = s->x.weight + (size_t)x * (size_t)s->x.tap, *p = sum + (size_t)s->x.from[x] * 4; SgWhole c = {0x8000u, 0x8000u, 0x8000u, 0x8000u};
            for(int t = 0; t < s->x.tap && wx[t]; t++, p += 4){ SgHalf q; memcpy(&q, p, sizeof q); c += __builtin_convertvector(q, SgWhole) * wx[t]; }
            c >>= 16; for(int i = 0; i < 4; i++) out[x * 4 + i] = (unsigned char)c[i];
        }
    }
    return 0;
}
#endif
