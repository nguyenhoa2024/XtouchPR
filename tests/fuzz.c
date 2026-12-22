/* Chạy tests/fuzz.lua trong engine thật: tests/fuzz.c <tệp.lua> <hạt giống đầu> <hạt giống cuối> <số lần gọi mỗi hạt giống>. Dịch với -fsanitize=address,undefined. */
#define _GNU_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "Bridge.h"
#include "mlhost.h"
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ if(getenv("FUZZ_TRACE")) fprintf(stderr,"%s\n",m); }
void moc_host_toast(const char*m){(void)m;}
int moc_host_screen_size(double*w,double*h){*w=75;*h=133;return 0;}
int moc_host_should_stop(void){return 0;}
int moc_host_should_pause(void){return 0;}
int moc_host_capture(int*w,int*h,unsigned char**r){ *w=75; *h=133; if(!(*r=malloc(75*133*4))) return 1; for(int i=0;i<75*133*4;i++) (*r)[i]=(unsigned char)(i*7); return 0; }
int moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;snprintf(o,c,"chữ");return 0;}
int moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}
int main(int c, char **v){
    static char body[200000], code[200200]; if(c<5) return 2;
    FILE *f=fopen(v[1],"rb"); if(!f) return 2;
    size_t n=fread(body,1,sizeof body-1,f); fclose(f); body[n]=0;
    for(int s=atoi(v[2]);s<=atoi(v[3]);s++){ char out[4096]; snprintf(code,sizeof code,"FUZZ_SEED=%d FUZZ_N=%s FUZZ_SET=%d %s",s,v[4],1+s%2,body); if(moc_auto_run(code,out,sizeof out)){ printf("FUZZ hạt giống %d: %s\n",s,out); return 1; } }
    printf("FUZZ OK\n"); return 0;
}
