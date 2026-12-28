/* stopheavy.c: Stop reaches calls that compute for a long time inside C. The call may end by itself on a fast machine ("short"); one that goes on for more than a second after Stop fails (below 0.4 s on a machine that is not busy).
   Time the script's thread stood in the queue for a processor (Linux, /proc/thread-self/schedstat) belongs to the other programs of the machine and is not counted; the line of a failure names both. */
#define _GNU_SOURCE 1
#include <errno.h>
#include <locale.h>
#include <pthread.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include "Bridge.h"
static atomic_int g_stop, g_done, g_armed; static char rec[8192]; static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
int  moc_host_should_stop(void){ return atomic_load(&g_stop); }
void moc_host_log(const char *m){ pthread_mutex_lock(&mu); strncat(rec, m, sizeof rec - strlen(rec) - 1); strncat(rec, "\n", sizeof rec - strlen(rec) - 1); pthread_mutex_unlock(&mu); if(!strcmp(m, "ARM")) atomic_store(&g_armed, 1); }
void moc_host_toast(const char *m){ (void)m; }
void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
void moc_hid_key(const char *n,int d){ (void)n;(void)d; }
int  moc_host_screen_size(double *w,double *h){ *w=750; *h=1334; return 0; }
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}
static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static const char *g_code; static char g_out[1024]; static int g_rc, bad = 0;
static double queued(const char *path){ double ran, stood = 0; FILE *f = fopen(path, "r"); if(f){ if(fscanf(f, "%lf %lf", &ran, &stood) != 2) stood = 0; fclose(f); } return stood / 1e9; }
static atomic_int g_tid; static double g_stood, g_end, g_queue;
static void *worker(void *a){ (void)a; atomic_store(&g_tid, (int)gettid()); g_rc = moc_auto_run(g_code, g_out, sizeof g_out); g_end = now(); g_stood = queued("/proc/thread-self/schedstat"); atomic_store(&g_done, 1); return NULL; }
/* Returns the time from Stop to the end of the script, or of the whole run when `stop` is 0. */
static double run(const char *name, const char *code, int stop){
    pthread_t t; rec[0] = g_out[0] = 0; g_code = code; atomic_store(&g_stop, 0); atomic_store(&g_done, 0); atomic_store(&g_armed, 0);
    atomic_store(&g_tid, 0); pthread_create(&t, NULL, worker, NULL); double t0 = now(), from = t0, before = 0;
    if(stop){ while(!atomic_load(&g_armed) && !atomic_load(&g_done) && now() - t0 < 10) usleep(1000); usleep(getenv("STOP_RANDOM") ? (useconds_t)(rand() % 40000) : 60000); { char path[64]; snprintf(path, sizeof path, "/proc/self/task/%d/schedstat", atomic_load(&g_tid)); before = queued(path); } from = now(); atomic_store(&g_stop, 1); moc_auto_hurry(1); moc_nap_end(); }
    while(!atomic_load(&g_done)){ if(now() - from > 25){ printf("HANGS %s\nSTOPHEAVY FAIL\n", name); fflush(stdout); _exit(1); } usleep(500); }
    pthread_join(t, NULL); atomic_store(&g_stop, 0); double d = g_end - from; if(d < 0) d = 0; g_queue = stop && g_stood > before ? g_stood - before : 0; if(g_queue > d) g_queue = d; return d - g_queue;
}
static int shown = 0, brief = 0;
static void stops(const char *name, const char *code){
    double d = run(name, code, 1); int after = strstr(rec, "AFTER") != NULL, ok = d < 1.0 && atomic_load(&g_armed) && (after || g_rc != 0); shown++;
    if(after && d < 0.01) brief++;
    if(!ok || getenv("STOP_ALL")) printf("%s %-28s %5.0f ms, %.0f ms in the queue%s%s %s\n", ok ? "ok  " : "FAIL", name, d * 1000, g_queue * 1000, after ? " (ended by itself)" : "", ok ? "" : " rc/out:", ok ? "" : g_out);
    fflush(stdout); if(!ok) bad++;
}
#define PIC "local w, h = 4096, 4096 local v = image.new(w, h) for i = 1, 20000 do v:set_color(math.random(0, w - 1), math.random(0, h - 1), math.random(0, 0xFFFFFF)) end "
#define MAT "local cv = require('image.cv') local m = cv.zeros(4000, 4000, 'uint8', 3) "
#define MATF "local cv = require('image.cv') local m = cv.zeros(2500, 2500, 'float32', 3) "
#define GO "sys.log('ARM') "
#define END " sys.log('AFTER')"
int main(int argc, char **argv){
    if(argc < 2 || chdir(argv[1])){ fprintf(stderr, "usage: stopheavy <folder> [name]\n"); return 2; }
    static const struct { const char *name, *code; } T[] = {
#include "stopheavy.inc"
    };
    for(size_t i = 0; i < sizeof T / sizeof *T; i++) if(argc < 3 || strstr(T[i].name, argv[2])) stops(T[i].name, T[i].code);
    printf("%d calls, %d short\n%s\n", shown, brief, bad ? "STOPHEAVY FAIL" : "STOPHEAVY OK"); return bad ? 1 : 0;
}
