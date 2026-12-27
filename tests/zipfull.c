/* zipfull.c: file.zip, file.write and file.append on a disk that is full (played by the limit of the file size), with the real zip library (iOS/ZipBackend.c). Built like zipaes.c. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include "Bridge.h"
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}


static int run(const char *what, const char *body, const char *dir, int size){
    char text[2000], out[2048]; snprintf(text, sizeof text, "local D, size = '%s', %d %s", dir, size, body);
    int rc = moc_auto_run(text, out, sizeof out); if(rc) printf("FAIL %s, %d bytes: %s\n", what, size, out);
    return rc;
}
int main(void){
    char dir[] = "/tmp/moc-zipfull.XXXXXX"; if(!mkdtemp(dir)) return 2;
    int bad = 0; signal(SIGXFSZ, SIG_IGN);
    /* An archive smaller than the library's buffer is written only at the end, a larger one meets the limit earlier. The old archive has to stay in both cases. */
    for(int size = 21000; size <= 200000; size += 15500){
        bad |= run("prepare", "math.randomseed(7) local d = {} for i = 1, size do d[i] = string.char(math.random(0, 255)) end assert(file.write(D..'/noise', table.concat(d)) and file.write(D..'/full.zip', 'the old one'))", dir, size);
        struct rlimit was, now; getrlimit(RLIMIT_FSIZE, &was); now = was; now.rlim_cur = (rlim_t)size - 500; setrlimit(RLIMIT_FSIZE, &now);
        bad |= run("full", "local p = D..'/full.zip' assert(file.zip(p, D..'/noise') == false, 'reported as done') assert(file.read(p) == 'the old one', 'the old archive is gone') assert(not file.exists(p..'.moc-tmp'))"
            " assert(file.write(D..'/w', ('x'):rep(size)) == false and file.append(D..'/w', ('x'):rep(size)) == false, 'a short write')", dir, size);
        setrlimit(RLIMIT_FSIZE, &was);
        bad |= run("room again", "assert(file.zip(D..'/full.zip', D..'/noise') == true and file.unzip(D..'/full.zip', D..'/o') == true and file.read(D..'/o/noise') == file.read(D..'/noise'))", dir, size);
    }
    char cmd[100]; snprintf(cmd, sizeof cmd, "rm -rf '%s'", dir); if(system(cmd)) bad = 1;
    puts(bad ? "ZIPFULL FAILED" : "ZIPFULL OK"); return bad;
}
