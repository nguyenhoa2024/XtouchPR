/* Runs scripts in the real engine the way the app does: the script on its own thread, the main thread in its run loop (Core Foundation and libdispatch of the Swift toolchain). Used by tests/ffi.sh.
   run <file.lua> [stop after ms]   -> "rc=<n> <message>" after the script's log */
#define _DEFAULT_SOURCE 1
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "Bridge.h"
static atomic_int g_stop;
int  moc_host_should_stop(void){return g_stop;}
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}
extern void CFRunLoopRun(void), CFRunLoopStop(const void *);
extern const void *CFRunLoopGetMain(void), *CFRunLoopGetCurrent(void);
static char code[400000];
static int stop_ms;
static void *stopper(void *p) { (void)p; usleep((useconds_t)stop_ms * 1000); g_stop = 1; return NULL; }
static void *script(void *p) {
    (void)p;
    char out[4096]; struct timespec a, b;
    clock_gettime(CLOCK_MONOTONIC, &a);
    int rc = moc_auto_run(code, out, sizeof out);
    clock_gettime(CLOCK_MONOTONIC, &b);
    double ms = (double)(b.tv_sec - a.tv_sec) * 1e3 + (double)(b.tv_nsec - a.tv_nsec) / 1e6;
    g_stop = 0; stop_ms = 0;
    int again = moc_auto_run("local s = 0 for i = 1, 100000 do s = s + i end sys.msleep(120)", out + 2048, 2048);      /* late callbacks of the first script must not reach the second */
    printf("rc=%d again=%d %s\n", rc, again, out);
    if (getenv("RUN_MS")) printf("ms=%.0f\n", ms);
    fflush(stdout);
    _Exit(rc == 0 && again == 0 ? 0 : 1);
}
int main(int argc, char **argv) {
    FILE *f = argc > 1 ? fopen(argv[1], "rb") : NULL;
    if (!f) return 2;
    code[fread(code, 1, sizeof code - 1, f)] = 0; fclose(f);
    if (argc > 2) stop_ms = atoi(argv[2]);
    pthread_t t; pthread_attr_t a; pthread_attr_init(&a); pthread_attr_setstacksize(&a, 8 << 20);
    pthread_create(&t, &a, script, NULL);
    if (stop_ms) { pthread_t s; pthread_create(&s, NULL, stopper, NULL); }
    for (;;) { CFRunLoopRun(); usleep(1000); }
}
