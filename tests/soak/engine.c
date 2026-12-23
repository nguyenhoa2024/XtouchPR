/* A script that runs for days, and thousands of short ones: nothing may stay behind. engine <turns>. Built with -DMOC_POOL_TEST: every host call must open and close its autorelease pool. */
#define _GNU_SOURCE 1
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "Bridge.h"
#include "live.h"

static __thread int depth; static long pools; static int unpooled;
void *objc_autoreleasePoolPush(void); void objc_autoreleasePoolPop(void *);
void *objc_autoreleasePoolPush(void){ depth++; __atomic_add_fetch(&pools, 1, __ATOMIC_RELAXED); return (void *)(size_t)depth; }
void objc_autoreleasePoolPop(void *p){ if((size_t)p != (size_t)depth){ printf("FAIL pools closed out of order\n"); exit(1); } depth--; }
static void inside(const char *what){ if(depth < 1){ printf("FAIL %s: no pool\n", what); unpooled = 1; } }

static int stop_after = -1; static long marked; static int bad;
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_toast(const char*m){(void)m; inside("toast");}
int  moc_host_screen_size(double*w,double*h){*w=75;*h=133;return 0;}
int  moc_host_should_stop(void){ return stop_after >= 0 && stop_after-- == 0 ? (stop_after = 0, 1) : 0; }
static long pictures, filled;
int  moc_host_capture(int*w,int*h,unsigned char**r){
    inside("capture"); pictures++;
    if(*r && *w == 75 && *h == 133) filled++; else if(!(*r = malloc(75*133*4))) return 1;
    *w=75; *h=133; for(int i=0;i<75*133;i++){ unsigned char *p = *r + i*4; p[0]=(unsigned char)i; p[1]=(unsigned char)(i>>3); p[2]=(unsigned char)pictures; p[3]=255; }
    return 0;
}
int  moc_host_capture_rows(int top,int bottom,int*w,int*h,unsigned char**r){
    if(pictures % 5 == 4) return pictures++, 1;                                     /* now and then the whole picture is asked for */
    if(top < 0 || bottom > 132 || top > bottom){ printf("FAIL rows %d..%d\n", top, bottom); exit(1); }
    if(!*r || *w != 75 || *h != 133) return moc_host_capture(w, h, r);
    inside("capture_rows"); pictures++; filled++;
    for(int i = top*75; i < (bottom+1)*75; i++){ unsigned char *p = *r + i*4; p[0]=(unsigned char)i; p[1]=(unsigned char)(i>>3); p[2]=(unsigned char)pictures; p[3]=255; }
    return 0;
}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;inside("ocr");snprintf(o,c,"text");return 0;}
static int made(int*w,int*h,unsigned char**r){ *w=9; *h=7; *r=malloc(9*7*4); memset(*r,200,9*7*4); return 0; }
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;inside("decode");return made(w,h,r);}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;inside("decode_data");return made(w,h,r);}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)e;inside("encode_png");*o=malloc(100);memset(*o,1,100);*ol=100;return 0;}
int  moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;inside("render");return made(w,h,r);}
/* A script says "!mark" when its loop has warmed up and "!same" at the end. */
void moc_host_log(const char*m){
    inside("log");
    if(!strcmp(m,"!mark")) marked = live();
    else if(!strncmp(m,"!same ",6)){ long more = live() - marked; printf("  %s: %+ld bytes\n", m + 6, more); if(more > 64 << 10){ printf("FAIL %s grew\n", m + 6); bad = 1; } }
    else if(!strncmp(m,"!",1)) printf("%s\n", m + 1);
}
static void run(const char *code, const char *want){
    char out[1024] = ""; int rc = moc_auto_run(code, out, sizeof out);
    if(want ? !rc || !strstr(out, want) : rc){ printf("FAIL rc=%d [%s] %.90s\n", rc, out, code); exit(1); }
    if(depth){ printf("FAIL %d pools left open by %.60s\n", depth, code); exit(1); }
}
static double cpu(void){ struct timespec t; clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t); return (double)t.tv_sec + (double)t.tv_nsec/1e9; }

static const char *const SHORT[] = {
    "local r=screen.get_color(3,4) assert(r) sys.log('x') sys.toast('y')",
    "local i=screen.image() i:save_to_png_file('/dev/null') local j=i:copy() j:crop(1,1,20,20) i:destroy()",
    "for o=1,3 do screen.init(o) screen.get_color(1,1) screen.get_color(50,60) end screen.init(0) local a=screen.image(1,1,20,20) assert(a) screen.keep() screen.get_color(2,2)",
    "local c=coroutine.wrap(function() for i=1,3 do coroutine.yield(i) end end) c() thread.create(function() sys.msleep(1) end) assert(json.decode(json.encode{a={1,2}}).a[2]==2)",
    "local t=thread.create(function() while true do sys.msleep(5) end end) proc_put('soak','v') proc_queue_push('q','1') proc_queue_pop('q') error('ends')",
};
static const char LONG[] =
    "local function turn(k) "
    "  screen.get_color(k%70,k%130) local ok=screen.is_colors({{1,1,0},{2,2,0}}) screen.find_color({{0,0,0x123456}}) "
    "  local i=screen.image() local p=i:get_color(3,3) if k%50==0 then local s=i:png_data() local q=image.load_data(s) q:destroy() end if k%2==0 then i:destroy() end "
    "  sys.log('k'..k) if k%40==0 then sys.toast('t') collectgarbage() end "
    "end ";

int main(int argc, char **argv){
    int turns = argc > 1 ? atoi(argv[1]) : 2000; char code[4096]; setvbuf(stdout, NULL, _IOLBF, 0);
    int kinds = sizeof SHORT / sizeof *SHORT;
    for(int k = 0; k < kinds; k++){
        const char *want = strstr(SHORT[k], "error(") ? "ends" : NULL;
        for(int i = 0; i < 60; i++) run(SHORT[k], want);
        long before = live(); double t = cpu();
        for(int i = 0; i < turns; i++) run(SHORT[k], want);
        long more = live() - before;
        printf("script %d, started %d times: %ld -> %ld bytes (%+ld), %.2f ms each\n", k + 1, turns, before, before + more, more, (cpu() - t) * 1000 / turns);
        if(more > 32 << 10){ printf("FAIL scripts leave memory behind\n"); bad = 1; }
    }
    /* Stop at any moment. */
    for(int i = 0; i < 40; i++){ stop_after = i; char out[1024]; (void)moc_auto_run(SHORT[i % kinds], out, sizeof out); }
    long before = live();
    for(int i = 0; i < turns; i++){ stop_after = i % 40; char out[1024]; (void)moc_auto_run(SHORT[i % kinds], out, sizeof out); }
    stop_after = -1; long more = live() - before; printf("stopped %d times: %+ld bytes\n", turns, more); if(more > 32 << 10){ printf("FAIL stopped scripts leave memory behind\n"); bad = 1; }
    long p0 = pictures, f0 = filled;
    snprintf(code, sizeof code, "%s for k=1,2000 do turn(k) end collectgarbage() collectgarbage() sys.log('!mark') for k=1,%d do turn(k) end collectgarbage() collectgarbage() sys.log('!same one script, %d turns')", LONG, turns * 10, turns * 10);
    run(code, NULL);
    printf("  %ld pictures, %ld into memory that was there already\n", pictures - p0, filled - f0);
    if(unpooled || !pools) bad = 1;
    puts(bad ? "SOAK ENGINE FAILED" : "SOAK ENGINE OK"); return bad;
}
