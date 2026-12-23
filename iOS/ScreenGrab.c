/* The composited display (com.apple.QuartzCore.global-capture): one surface for scripts and the web console, kept while somebody takes pictures. */
#include "SystemControl.h"
#include "ScreenGrab.h"
#if defined(__APPLE__) || defined(MOC_SCREEN_TEST)
#include <pthread.h>
#include <time.h>

static struct {
    int (*render)(unsigned, void *, void *, int, int); void *(*create)(int, int); void (*release)(void *);
    int (*lock)(void *, uint32_t, uint32_t *), (*unlock)(void *, uint32_t, uint32_t *); void *(*base)(void *); size_t (*stride)(void *);
    void *display;                                                                 /* its name: "LCD" */
} ios;
#if defined(__APPLE__)
#include <dlfcn.h>
#include <objc/message.h>
#include <objc/runtime.h>
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *);
static id cls(const char *name){ return (id)objc_getClass(name); }
static id text(const char *s){ return ((id(*)(id,SEL,const char*))objc_msgSend)(cls("NSString"), sel_registerName("stringWithUTF8String:"), s); }
static void put(id d, const char *key, long long v){
    id n = ((id(*)(id,SEL,long long))objc_msgSend)(cls("NSNumber"), sel_registerName("numberWithLongLong:"), v);
    ((void(*)(id,SEL,id,id))objc_msgSend)(d, sel_registerName("setObject:forKey:"), n, text(key));
}
static void *(*make)(id);
static void *surface_of(int w, int h){
    void *pool = objc_autoreleasePoolPush(); id d = ((id(*)(id,SEL))objc_msgSend)(cls("NSMutableDictionary"), sel_registerName("dictionary"));
    put(d,"IOSurfaceWidth",w); put(d,"IOSurfaceHeight",h); put(d,"IOSurfaceBytesPerElement",4); put(d,"IOSurfacePixelFormat",0x42475241);      /* 'BGRA' */
    void *s = make(d); objc_autoreleasePoolPop(pool); return s;
}
static void let_go(void *s){ ((void(*)(id,SEL))objc_msgSend)((id)s, sel_registerName("release")); }
static void find(void){
    static const char QUARTZ[] = "/System/Library/Frameworks/QuartzCore.framework/QuartzCore", SURFACE[] = "/System/Library/Frameworks/IOSurface.framework/IOSurface";
    void *q = dlopen(QUARTZ, RTLD_LAZY), *s = dlopen(SURFACE, RTLD_LAZY); if(!q || !s) return;
    void *pool = objc_autoreleasePoolPush();
    *(void**)&make = dlsym(s,"IOSurfaceCreate"); *(void**)&ios.lock = dlsym(s,"IOSurfaceLock"); *(void**)&ios.unlock = dlsym(s,"IOSurfaceUnlock");
    *(void**)&ios.base = dlsym(s,"IOSurfaceGetBaseAddress"); *(void**)&ios.stride = dlsym(s,"IOSurfaceGetBytesPerRow");
    ios.display = ((id(*)(id,SEL))objc_msgSend)(text("LCD"), sel_registerName("retain")); ios.create = make ? surface_of : NULL; ios.release = let_go;
    *(void**)&ios.render = dlsym(q,"CARenderServerRenderDisplay");
    objc_autoreleasePoolPop(pool);
}
#else
static void find(void);                                                             /* the test plays the system */
#endif
static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }

static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;                              /* everything below */
static void *surface; static int sw, sh, allowed; static double used;
static SgShrink shrink;

/* A new picture on the surface, locked for reading; `mu` is held. 0 = OK and the caller unlocks, 1 = not available on this iOS, 2 = refused. */
static int draw(int w, int h, const unsigned char **src, size_t *row){
    static pthread_once_t once = PTHREAD_ONCE_INIT; pthread_once(&once, find);
    if(!ios.render || !ios.create || !ios.lock || !ios.unlock || !ios.base || !ios.stride || w <= 0 || h <= 0 || w > 8192 || h > 8192) return 1;
    if(surface && (sw != w || sh != h)){ ios.release(surface); surface = NULL; }
    if(!surface){ surface = ios.create(w, h); sw = w; sh = h; }
    if(!surface) return 2;
    used = now();
    ios.render(0, ios.display, surface, 0, 0);
    if(ios.lock(surface, 1, NULL)) return 2;
    *src = ios.base(surface); *row = ios.stride(surface);
    if(*src && *row >= (size_t)w * 4){
        for(int y = 0; !allowed && y < h; y++){ const uint32_t *p = (const uint32_t *)(const void *)(*src + (size_t)y * *row); uint32_t seen = 0; for(int x = 0; x < w; x++) seen |= p[x]; allowed = seen != 0; }
        if(allowed) return 0;                                                       /* never anything drawn: capture is not allowed. Once it was, black is black */
    }
    ios.unlock(surface, 1, NULL); return 2;
}
/* One row BGRA -> RGBA, opaque; whole words, so that the compiler makes it a vector loop. */
static void bgra_row(const uint32_t *restrict a, uint32_t *restrict b, int w){ for(int x = 0; x < w; x++){ uint32_t p = a[x]; b[x] = 0xFF000000u | (p & 0xFF00u) | (p >> 16 & 0xFFu) | (p & 0xFFu) << 16; } }
/* For the colour of one point the conversion and the first touch of 4 MB of new memory took about as long as the picture itself. */
int moc_sys_screen_rows(int w, int h, int top, int bottom, unsigned char **out){
    if(top < 0 || bottom >= h || top > bottom) return 1;
    const unsigned char *src; size_t row; unsigned char *px = *out;
    pthread_mutex_lock(&mu);
    int rc = draw(w, h, &src, &row);
    if(!rc){
        if(!px && !(px = malloc((size_t)w * (size_t)h * 4))) rc = 3;
        else for(int y = top; y <= bottom; y++) bgra_row((const uint32_t *)(const void *)(src + (size_t)y * row), (uint32_t *)(void *)(px + (size_t)y * (size_t)w * 4), w);
        ios.unlock(surface, 1, NULL);
    }
    pthread_mutex_unlock(&mu);
    if(!rc) *out = px;
    return rc;
}
int moc_sys_screen(int w, int h, unsigned char **out){ return moc_sys_screen_rows(w, h, 0, h - 1, out); }
int moc_sys_screen_small(int w, int h, int ow, int oh, unsigned char *out, uint64_t *mark){
    const unsigned char *src; size_t row;
    pthread_mutex_lock(&mu);
    int rc = draw(w, h, &src, &row);
    if(!rc){
        uint64_t m = sg_mark(src, row, w, h);
        if(m == *mark) rc = MOC_SCREEN_SAME; else if(sg_shrink(&shrink, src, row, w, h, out, ow, oh)) rc = 3; else *mark = m;
        ios.unlock(surface, 1, NULL);
    }
    pthread_mutex_unlock(&mu);
    return rc;
}
int moc_sys_screen_rest(double seconds){
    pthread_mutex_lock(&mu);
    if(surface && now() - used >= seconds){ ios.release(surface); surface = NULL; sg_shrink_free(&shrink); }
    int gone = !surface;
    pthread_mutex_unlock(&mu);
    return gone;
}
#else
typedef int moc_screen_grab_placeholder;
#endif
