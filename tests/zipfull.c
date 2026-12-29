/* zipfull.c: file.zip, file.write and file.append on a disk that is full (played by the limit of the file size), with the real zip library (iOS/ZipBackend.c). Built like zipaes.c. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/statvfs.h>
#include <sys/syscall.h>
#include <sys/statfs.h>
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


/* A disk with almost no space left, for the question the engine asks about an open file. */
static int nearly_full = 0;
int fstatvfs(int fd, struct statvfs *v){
    struct statfs s; if(syscall(SYS_fstatfs, fd, &s)) return -1;
    memset(v, 0, sizeof *v); v->f_frsize = v->f_bsize = (unsigned long)s.f_bsize; v->f_blocks = s.f_blocks; v->f_bavail = nearly_full ? 1000 : s.f_bavail; return 0;
}
static int run(const char *what, const char *body, const char *dir, int size){
    char text[4000], out[2048]; snprintf(text, sizeof text, "local D, size = '%s', %d %s", dir, size, body);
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
    /* 48 MiB of zeros in an archive that states another size: written as before while there is room, given up on a disk that is nearly full; a size no disk has is refused before anything is written. */
    bad |= run("wrong sizes", "local n = 48 << 20 local h = io.open(D..'/zeros', 'wb') for _ = 1, 48 do h:write(('\\0'):rep(1 << 20)) end h:close() assert(file.zip(D..'/z.zip', D..'/zeros') == true)"
        " local s = file.read(D..'/z.zip') local function with(size) local t, k = s:gsub((('<I8'):pack(n):gsub('%W', '%%%0')), ('<I8'):pack(size)) assert(k > 0) return t end"
        " file.write(D..'/five.zip', with(5)) file.write(D..'/huge.zip', with(1 << 60)) assert(file.unzip(D..'/five.zip', D..'/five') == true and file.size(D..'/five/zeros') == n)", dir, 0);
    bad |= run("no disk is so large", "local ok, e = file.unzip(D..'/huge.zip', D..'/huge') assert(ok == false and e:find('Code=-5', 1, true), e) assert(not file.exists(D..'/huge/zeros'))", dir, 0);
    nearly_full = 1;
    bad |= run("nearly full", "local ok, e = file.unzip(D..'/five.zip', D..'/part') assert(ok == false and e:find('Code=-5', 1, true), e) assert(file.size(D..'/part/zeros') <= 32 << 20)"
        " assert(file.unzip(D..'/z.zip', D..'/whole') == true and file.size(D..'/whole/zeros') == 48 << 20, 'an archive with the right size is not concerned')", dir, 0);
    nearly_full = 0;
    /* An archive whose packed directory is over the limit of the library is not opened at all. */
    bad |= run("packed directory", "local h = io.open(D..'/__cdcd__', 'wb') for _ = 1, 65 do h:write(('\\0'):rep(1 << 20)) end h:close() assert(file.zip(D..'/cd.zip', D..'/__cdcd__') == true)"
        " assert(not file.unzip(D..'/cd.zip', D..'/cd'), 'opened') assert(not file.exists(D..'/cd/__cdcd__'))", dir, 0);
    char cmd[100]; snprintf(cmd, sizeof cmd, "rm -rf '%s'", dir); if(system(cmd)) bad = 1;
    puts(bad ? "ZIPFULL FAILED" : "ZIPFULL OK"); return bad;
}
