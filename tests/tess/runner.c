/* Runs a Lua file in the engine with the real recognizer; then once more with Stop pressed in the middle of a long recognition.
   runner <home folder> <file.lua> <noise picture as rows of B, G, R, A, 700 x 1200> <picture of a screen, the same with a line "750 1334" in front> */
#define main main_of_procapi
#define moc_host_should_stop stop_of_procapi
#define moc_host_capture capture_of_procapi
#define moc_host_screen_size size_of_procapi
#include "../procapi.c"
#undef moc_host_should_stop
#undef moc_host_capture
#undef moc_host_screen_size
#undef main
#include "../mlhost.h"
#include "TessBridge.h"
#include <pthread.h>
#include <time.h>
static volatile int g_stop; int moc_host_should_stop(void){ return g_stop; }
static const char *g_screen;                                                /* the display: a picture of a whole screen */
int moc_host_screen_size(double *w, double *h){ *w=750; *h=1334; return 0; }
int moc_host_capture(int *w, int *h, unsigned char **rgba){
    FILE *f=fopen(g_screen,"rb"); size_t n=750*1334*4; unsigned char *p=(unsigned char*)malloc(n); if(!f || !p || fscanf(f,"%d %d",w,h)!=2 || fgetc(f)!='\n' || fread(p,1,n,f)!=n) return 1;
    fclose(f); for(size_t i=0;i<n;i+=4){ unsigned char t=p[i]; p[i]=p[i+2]; p[i+2]=t; } *rgba=p; return 0;
}
static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return (double)t.tv_sec*1e3+(double)t.tv_nsec/1e6; }
static void *later(void *p){ struct timespec t={0,300000000}; nanosleep(&t,NULL); g_stop=1; return p; }
static int run(const char *code){ char out[4096]; int rc=moc_auto_run(code,out,sizeof out); printf("rc=%d %s\n",rc,out); return rc; }
int main(int argc,char**argv){
    static char code[400000]; FILE *f=argc>4?fopen(argv[2],"rb"):NULL; if(!f) return 2; g_screen=argv[4]; size_t n=fread(code,1,sizeof code-1,f); code[n]=0; fclose(f); if(run(code)) return 1;
    char src[1000]; snprintf(src,sizeof src,"local f = io.open('%s', 'rb') local i = image.load_pixels_data(f:read('a'), 700, 1200, 2800) f:close() i:ocr_text('eng') sys.log('TOO LATE')",argv[3]); pthread_t t;
    pthread_create(&t,NULL,later,NULL); double a=now(); int rc=run(src); a=now()-a; pthread_join(t,NULL); g_stop=0; if(!rc || a>1300){ printf("FAIL: Stop took %.0f ms, rc %d\n",a,rc); return 1; } printf("Stop after %.0f ms\n",a);
    moc_tess_release(); if(run("local i = image.new(20, 20) assert(i:ocr_text('eng') == '')")) return 1;          /* works again after Stop and after the recognizer was given back */
    moc_tess_release(); puts("TESS OK"); return 0;
}
