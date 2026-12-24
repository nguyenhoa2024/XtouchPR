/* The functions of iOS/PaddleBridge.h for the engine on a PC: every call goes to tests/paddle/server.cc, started with the command in MOC_PADDLE_SERVER. */
#define _GNU_SOURCE
#include "PaddleBridge.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
typedef struct { int32_t id; float *data; } Far;
static FILE *to, *from;
static int start(void){
    if(to) return 1; const char *cmd=getenv("MOC_PADDLE_SERVER"); int a[2], b[2]; if(!cmd || pipe(a) || pipe(b)) return 0; pid_t p=fork(); if(p<0) return 0;
    if(!p){ dup2(a[0],0); dup2(b[1],1); close(a[0]); close(a[1]); close(b[0]); close(b[1]); execl("/bin/sh","sh","-c",cmd,(char*)NULL); _exit(127); }
    close(a[0]); close(b[1]); to=fdopen(a[1],"wb"); from=fdopen(b[0],"rb"); return to && from;
}
static int get(void *p, size_t n){ return fread(p,1,n,from)==n; }
static int32_t number(void){ int32_t v; return get(&v,4)?v:-1; }
static void reason(char *why, size_t room){ int32_t n=number(); char t[600]={0}; if(n<0 || n>=(int32_t)sizeof t || !get(t,(size_t)n)) strcpy(t,"the server for Paddle Lite has ended"); snprintf(why,room,"%s",t); }
void *moc_paddle_open(const char *path, char *why, size_t room){
    if(!start()){ snprintf(why,room,"MOC_PADDLE_SERVER is not set"); return NULL; } int32_t n=(int32_t)strlen(path); fputc('o',to); fwrite(&n,4,1,to); fwrite(path,1,(size_t)n,to); fflush(to);
    n=number(); if(n<0){ reason(why,room); return NULL; } Far *f=calloc(1,sizeof *f); f->id=n; return f;
}
int moc_paddle_run(void *model, const MocPaddleInput *in, int count, MocPaddleOutput *out, char *why, size_t room){
    Far *f=model; int32_t c=count; fputc('r',to); fwrite(&f->id,4,1,to); fwrite(&c,4,1,to);
    for(int i=0;i<count;i++){ int32_t w=in[i].whole, r=in[i].rank; size_t n=1; for(int k=0;k<r;k++) n*=(size_t)in[i].shape[k]; fwrite(&w,4,1,to); fwrite(&r,4,1,to); fwrite(in[i].shape,8,4,to); fwrite(in[i].data,4,n,to); }
    fflush(to); if(number()){ reason(why,room); return 1; } out->rank=number(); size_t n=1; if(!get(out->shape,64)) return reason(why,room), 1; for(int k=0;k<out->rank;k++) n*=(size_t)out->shape[k];
    free(f->data); f->data=malloc(n*4+4); if(!get(f->data,n*4)) return reason(why,room), 1; out->data=f->data; return 0;
}
void moc_paddle_close(void *model){ Far *f=model; fputc('c',to); fwrite(&f->id,4,1,to); fflush(to); free(f->data); free(f); }
const char *moc_paddle_version(void){ return "2.14"; }
