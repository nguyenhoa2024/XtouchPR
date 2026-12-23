/* What native code holds while Lua allocates: tests/borrowed <folder> <file.lua…>. Build with -fsanitize=address,undefined (leaks on).
   Scripts can order memory errors: sys.log('!fail 7') makes every allocation from the 7th on fail, sys.log('!fail 0') ends it. */
#define _GNU_SOURCE 1
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "Bridge.h"
static atomic_int g_stop, g_armed, g_done; static long g_fail_at, g_allocs;
extern int (*moc_test_alloc_fails)(void);
static int alloc_fails(void){ return g_fail_at && ++g_allocs >= g_fail_at; }
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ if(!strncmp(m,"!fail ",6)){ g_allocs = 0; g_fail_at = atol(m+6); return; } if(!strcmp(m,"!armed")) g_armed = 1; else printf("%s\n",m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=120;*h=200;return 0;}
int  moc_host_should_stop(void){return g_stop;}
int  moc_host_capture(int*w,int*h,unsigned char**r){ *w=120; *h=200; size_t n=120*200*4; if(!(*r=malloc(n))) return 1; for(size_t i=0;i<n;i++) (*r)[i]=(unsigned char)(i%4==3?255:i/4*7); return 0; }
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}
static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return (double)t.tv_sec + (double)t.tv_nsec/1e9; }
static void *stopper(void *unused){ (void)unused; while(!g_armed && !g_done) usleep(1000); usleep(100000); g_stop = 1; return NULL; }
/* A caller with the small stack of a dispatch queue: endless recursion through C ends in an error, not in a crash. */
static void *deep(void *out){
    int *bad = out; char text[4096];
    *bad = moc_auto_run("local function f() return (('a'):gsub('.', f)) end local function g() table.sort({ 1, 2, 3 }, g) end local function p() local ok, e = pcall(p) if not ok then error(e, 0) end end local m = {} m.__tostring = function(x) return tostring(x) end "
        "for _, h in ipairs { f, g, p, function() return tostring(setmetatable({}, m)) end } do local ok, e = pcall(h) assert(not ok and e:find('stack overflow'), e) end", text, sizeof text);
    if(*bad) printf("FAIL small stack: %s\n", text);
    static const char AGAIN[] = "local function f() return (('a'):gsub('.', f)) end f()"; int st = 0; char *r = moc_proc_api("dict","run",AGAIN, sizeof AGAIN - 1, &st); if(!r || !strstr(r,"stack overflow")){ *bad = 1; printf("FAIL small stack, web: %d %s\n", st, r ? r : "NULL"); } free(r); return NULL;
}
int main(int argc, char **argv){
    static char code[262144]; char out[4096]; int fails = 0; if(argc < 3) return 2;
    setenv("HB_DIR",argv[1],1); moc_test_alloc_fails = alloc_fails;
    for(int i=2;i<argc;i++){
        FILE *f = fopen(argv[i],"rb"); if(!f) return 2;
        size_t n = fread(code,1,sizeof code - 1,f); fclose(f); code[n] = 0; g_fail_at = 0;
        if(moc_auto_run(code,out,sizeof out)){ printf("FAIL %s: %s\n",argv[i],out); fails++; }
    }
    /* Reading a device without an end: Stop is heard long before the memory is used up. */
    static const char *const ENDLESS[] = {"sys.log('!armed') local f = io.open('/dev/urandom') f:read('a')", "sys.log('!armed') for s in io.lines('/dev/urandom', 'a') do end"};
    for(int i=0;i<2;i++){
        pthread_t t; g_stop = g_armed = g_done = 0; pthread_create(&t,NULL,stopper,NULL); double t0 = now(); int rc = moc_auto_run(ENDLESS[i],out,sizeof out), stopped = g_stop; double took = now()-t0; g_done = 1; pthread_join(t,NULL); g_stop = 0;
        if(!rc || !stopped || took > 3){ printf("FAIL endless %d: rc=%d %s %.1f s\n",i,rc,out,took); fails++; }
    }
    { pthread_attr_t a; pthread_t t; int bad = 1; pthread_attr_init(&a); pthread_attr_setstacksize(&a, 256 << 10); if(!pthread_create(&t,&a,deep,&bad)) pthread_join(t,NULL); fails += bad; }
    printf(fails ? "BORROWED: %d failed\n" : "BORROWED OK\n",fails); return fails != 0;
}
