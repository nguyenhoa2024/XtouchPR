/* Pictures of the display (iOS/ScreenGrab.c) with an imitation of the system's surface: right pixels, no picture without need, memory used again and given back. screen <turns> */
#define _GNU_SOURCE 1
#define MOC_SCREEN_TEST 1
#include <math.h>
#include <stdio.h>
#include "live.h"
#include "ScreenGrab.c"

enum { W = 750, H = 1334, GAP = 40 };
typedef struct { int w, h, locks; unsigned char *px; } Surface;
static int surfaces, renders, refused; static uint32_t shows = 1;
static void *fake_create(int w, int h){ Surface *s = calloc(1, sizeof *s); s->w = w; s->h = h; s->px = calloc((size_t)h, (size_t)w*4 + GAP); surfaces++; return s; }
static void fake_release(void *p){ Surface *s = p; if(s->locks) puts("FAIL released while locked"), exit(1); free(s->px); free(s); surfaces--; }
static int fake_render(unsigned port, void *name, void *p, int x, int y){
    (void)port; (void)name; (void)x; (void)y; Surface *s = p; renders++;
    if(!refused) for(int r = 0; r < s->h; r++){ uint32_t *q = (uint32_t*)(void*)(s->px + (size_t)r*((size_t)s->w*4 + GAP)); for(int c = 0; c < s->w; c++) q[c] = 0xFF000000u | (uint32_t)(r*7 + c*3 + (int)shows*911) * 2654435u % 0xFFFFFFu; }
    return 0;
}
static int fake_lock(void *p, uint32_t o, uint32_t *s){ (void)o; (void)s; ((Surface*)p)->locks++; return 0; }
static int fake_unlock(void *p, uint32_t o, uint32_t *s){ (void)o; (void)s; ((Surface*)p)->locks--; return 0; }
static void *fake_base(void *p){ return ((Surface*)p)->px; }
static size_t fake_stride(void *p){ return (size_t)((Surface*)p)->w*4 + GAP; }
static void find(void){ ios.render = fake_render; ios.create = fake_create; ios.release = fake_release; ios.lock = fake_lock; ios.unlock = fake_unlock; ios.base = fake_base; ios.stride = fake_stride; }

static int bad;
static void check(int ok, const char *what){ if(!ok){ bad = 1; printf("FAIL %s\n", what); } }
static unsigned rnd(void){ static unsigned s = 12345; s ^= s << 13; s ^= s >> 17; s ^= s << 5; return s; }

/* Every smaller pixel is the average of what it covers, to one step. */
static void averages(void){
    SgShrink s = {0}; int worst = 0;
    for(int round = 0; round < 400; round++){
        int w = 1 + (int)(rnd()%90), h = 1 + (int)(rnd()%90), ow = w/10 + 1 + (int)(rnd()%(unsigned)(w - w/10)), oh = h/10 + 1 + (int)(rnd()%(unsigned)(h - h/10)); size_t stride = (size_t)w*4 + rnd()%9;
        unsigned char *a = malloc(stride*(size_t)h), *b = malloc((size_t)ow*(size_t)oh*4); for(size_t i = 0; i < stride*(size_t)h; i++) a[i] = (unsigned char)(round%3 ? rnd() : 255);
        check(!sg_shrink(&s, a, stride, w, h, b, ow, oh), "shrink");
        for(int y = 0; y < oh; y++) for(int x = 0; x < ow; x++) for(int c = 0; c < 4; c++){
            double sum = 0, x0 = (double)x*w/ow, x1 = (double)(x+1)*w/ow, y0 = (double)y*h/oh, y1 = (double)(y+1)*h/oh;
            for(int j = (int)y0; j < h && j < y1; j++) for(int i = (int)x0; i < w && i < x1; i++) sum += a[(size_t)j*stride + (size_t)i*4 + (size_t)c] * (fmin(i+1,x1)-fmax(i,x0)) * (fmin(j+1,y1)-fmax(j,y0));
            sum /= (x1-x0)*(y1-y0); int off = abs((int)b[(y*ow+x)*4+c] - (int)lround(sum)); if(off > worst) worst = off;
            if(round%3 == 0) check(b[(y*ow+x)*4+c] == 255, "white stays white");
        }
        free(a); free(b);
    }
    unsigned char p[4]; check(sg_shrink(&s, p, 4, 1, 1, p, 2, 1) == 1, "larger is refused");
    sg_shrink_free(&s); printf("averages: at most %d of 255 off\n", worst); check(worst <= 2, "averages");
}
/* One changed bit anywhere is seen, also two equal ones in the same place of two rows. */
static void marks(void){
    int w = 61, h = 40; unsigned char *a = calloc((size_t)w*(size_t)h, 4); for(int i = 3; i < w*h*4; i += 4) a[i] = 255;
    uint64_t m = sg_mark(a, (size_t)w*4, w, h); check(m == sg_mark(a, (size_t)w*4, w, h), "same mark");
    for(int i = 0; i < w*h*4; i++) for(int b = 0; b < 8; b += 7){
        a[i] ^= (unsigned char)(1 << b); check(sg_mark(a, (size_t)w*4, w, h) != m, "one bit");
        int j = (i + 64) % (w*h*4); a[j] ^= (unsigned char)(1 << b); check(sg_mark(a, (size_t)w*4, w, h) != m, "two bits"); a[j] ^= (unsigned char)(1 << b);
        a[i] ^= (unsigned char)(1 << b);
    }
    free(a);
}
static double cpu(void){ struct timespec t; clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t); return (double)t.tv_sec + (double)t.tv_nsec/1e9; }

int main(int argc, char **argv){
    int turns = argc > 1 ? atoi(argv[1]) : 2000; setvbuf(stdout, NULL, _IOLBF, 0);
    averages(); marks();
    unsigned char *big = NULL, *small = malloc(450*800*4), *first; uint64_t mark = 0;
    check(!moc_sys_screen(W, H, &big) && big, "picture"); first = big;
    check(big[0] == (*(uint32_t*)fake_base(surface) >> 16 & 255) && big[2] == (*(uint32_t*)fake_base(surface) & 255) && big[3] == 255, "red first");
    check(!moc_sys_screen(W, H, &big) && big == first, "the same memory again");
    check(!moc_sys_screen_small(W, H, 450, 800, small, &mark) && mark, "small"); uint64_t old = mark; memset(small, 9, 100);
    check(moc_sys_screen_small(W, H, 450, 800, small, &mark) == MOC_SCREEN_SAME && mark == old && small[0] == 9, "nothing changed: untouched");
    shows++; check(!moc_sys_screen_small(W, H, 450, 800, small, &mark) && mark != old && small[0] != 9, "changed");
    check(!moc_sys_screen_rest(60) && surfaces == 1, "in use"); check(moc_sys_screen_rest(0) && surfaces == 0, "given back"); check(moc_sys_screen_rest(0), "twice");
    refused = 1; allowed = 0; check(moc_sys_screen(W, H, &big) == 2 && big == first, "refused"); mark = 0; check(moc_sys_screen_small(W, H, 450, 800, small, &mark) == 2 && !mark, "refused, small"); refused = 0; moc_sys_screen_rest(0);
    memset(big, 7, W*H*4); check(!moc_sys_screen_rows(W, H, 10, 11, &big) && big == first && big[(10*W)*4+3] == 255 && big[(12*W)*4] == 7 && big[(9*W)*4] == 7, "only two rows"); check(moc_sys_screen_rows(W, H, 5, H, &big) == 1, "rows outside");
    check(moc_sys_screen(0, 5, &big) == 1 && big == first, "size");
    long before = live(); int drawn = renders;
    for(int i = 0; i < turns; i++){
        shows += i % 4 == 0; int zoom = 40 + i % 21; (void)moc_sys_screen_small(W, H, W*zoom/100, H*zoom/100, small, &mark); if(i % 3 == 0) check(!moc_sys_screen(W, H, &big), "picture");
        if(i % 100 == 99) moc_sys_screen_rest(0);
        if(i % 500 == 7){ unsigned char *other = NULL; check(!moc_sys_screen(100, 200, &other), "other size"); free(other); }
    }
    moc_sys_screen_rest(0); long more = live() - before; printf("%d turns, %d pictures: %+ld bytes, %d surfaces left\n", turns, renders - drawn, more, surfaces); check(more <= 0 && !surfaces, "memory");
    /* The work of one picture, without the drawing: what the web console costs now and what the way over RGBA cost before. */
    Surface *s = fake_create(W, H); fake_render(0, NULL, s, 0, 0); double best[3] = {9, 9, 9}; volatile uint64_t sink = 0;
    for(int i = 0; i < 60; i++){
        double t = cpu(); sink += sg_mark(s->px, fake_stride(s), W, H);
        double t1 = cpu(); sg_shrink(&shrink, s->px, fake_stride(s), W, H, small, 450, 800);
        double t2 = cpu(); unsigned char *a = malloc(W*H*4), *b = malloc(W*H*4); for(int y = 0; y < H; y++) bgra_row((uint32_t*)(void*)(s->px + (size_t)y*fake_stride(s)), (uint32_t*)(void*)(a + y*W*4), W); memcpy(b, a, W*H*4); sink += b[5]; free(a); free(b);
        double t3 = cpu(); best[0] = fmin(best[0], t1-t); best[1] = fmin(best[1], t2-t1); best[2] = fmin(best[2], t3-t2);
    }
    printf("one picture 750x1334 -> 450x800: unchanged? %.2f ms, smaller %.2f ms; two copies of the whole picture before that %.2f ms\n", best[0]*1e3, best[1]*1e3, best[2]*1e3);
    fake_release(s); sg_shrink_free(&shrink); free(big); free(small);
    puts(bad ? "SOAK SCREEN FAILED" : "SOAK SCREEN OK"); return bad;
}
