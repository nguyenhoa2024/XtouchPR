/* Chạy THẬT các tệp Lua do tests/pickercode sinh (mã từ Công cụ ảnh) trong engine với khung hình giả 8x6:
   nền đen, khối đỏ tại (5,1),(6,1),(5,2),(6,2). Mỗi tệp phải chạy xong (rc 0) và assert bên trong đúng. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "Bridge.h"
static int gDowns = 0;   /* số lần chạm xuống (phase 0) — mã chỉ-tìm phải là 0 (R12-07) */
void moc_hid_touch(int phase,int finger,double x,double y){ (void)finger;(void)x;(void)y; if(phase == 0) gDowns++; }
void moc_hid_key(const char *n,int d){ (void)n;(void)d; }
void moc_host_log(const char *m){ (void)m; }
void moc_host_toast(const char *m){ (void)m; }
int  moc_host_screen_size(double *w,double *h){ *w=8; *h=6; return 0; }
int  moc_host_should_stop(void){ return 0; }
int moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}
int moc_host_capture(int *w,int *h,unsigned char **rgba){
    int W=8,H=6; unsigned char *buf=(unsigned char*)calloc((size_t)W*H*4,1);
    if(!buf) return 1;
    for(int i=0;i<W*H;i++) buf[i*4+3]=255;
    int rb[4][2]={{5,1},{6,1},{5,2},{6,2}};
    for(int i=0;i<4;i++){ unsigned char *q=buf+((size_t)rb[i][1]*W+rb[i][0])*4; q[0]=255;q[1]=0;q[2]=0; }
    *w=W; *h=H; *rgba=buf; return 0;
}
int moc_host_ocr(const unsigned char *rgba,int w,int h,char *out,size_t cap){ (void)rgba;(void)w;(void)h; snprintf(out,cap,"MOC-OCR"); return 0; }
int moc_host_decode(const char *path,size_t max_bytes,int *w,int *h,unsigned char **rgba){
    (void)path;(void)max_bytes;(void)w;(void)h;(void)rgba; return 1;
}
int main(int argc, char **argv){
    int bad = 0;
    for(int i=1;i<argc;i++){
        FILE *f = fopen(argv[i],"rb"); if(!f){ printf("FAIL open %s\n",argv[i]); bad=1; continue; }
        static char code[65536]; size_t n = fread(code,1,sizeof code - 1,f); fclose(f); code[n]=0;
        char out[2048] = {0};
        gDowns = 0;
        int rc = moc_auto_run(code,out,sizeof out);
        if(rc != 0){ printf("FAIL %s rc=%d: %s\n",argv[i],rc,out); bad=1; }
        /* chỉ picker-tap / picker-findTap được chạm (đúng 1 lần); mọi loại khác 0 lần */
        int expect = (strstr(argv[i],"picker-tap.lua") || strstr(argv[i],"picker-findTap.lua")) ? 1 : 0;
        if(gDowns != expect){ printf("FAIL %s: %d lần chạm, cần %d\n",argv[i],gDowns,expect); bad=1; }
    }
    if(!bad) printf("PICKERRUN OK\n");
    return bad;
}
