/* Sequential VM lifecycle with synthetic host callbacks. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
static int countdown;
int moc_host_should_stop(void){return countdown > 0 && --countdown == 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){
    if(!u||s<=0) return 1; int tw=(int)strlen(u)*6; if(tw<1)tw=1; int th=(int)s; if(th<1)th=1;
    size_t n=(size_t)tw*(size_t)th*4u; unsigned char*b=(unsigned char*)malloc(n); if(!b) return 1;
    for(size_t i=0;i<(size_t)tw*th;i++){ b[i*4]=(rgb>>16)&0xff; b[i*4+1]=(rgb>>8)&0xff; b[i*4+2]=rgb&0xff; b[i*4+3]=255; }
    *w=tw; *h=th; *r=b; return 0;
}

#include <unistd.h>
#include <assert.h>

static long rss(void){
#ifdef __linux__
    FILE *f=fopen("/proc/self/statm","r");
    long pages=0;
    assert(f && fscanf(f,"%*s %ld",&pages)==1 && pages>0);
    fclose(f);
    return pages*(sysconf(_SC_PAGESIZE)/1024);
#else
    return -1;
#endif
}

static void run(const char *code,const char *error){
    char out[1024];
    int rc=moc_auto_run(code,out,sizeof out);
    if(error ? (!rc || !*out || !strstr(out,error)) : (rc || *out)){
        fprintf(stderr,"Unexpected rc=%d [%s] %.80s\n",rc,out,code);
        exit(1);
    }
}

static const char good[]=
    "assert(marker==nil) marker=true "
    "assert(table.concat(json.decode(json.encode({'a','b'}))):upper()=='AB') "
    "assert(cv.cvt_color(image.new(2,2,string.rep('x',16)),'rgb2gray'))";

static void recover(const char *code,const char *msg){
    run(code,msg);
    run(good,NULL);
}

int main(void){
    alarm(180);
    for(int i=0;i<1024;i++) run(good,NULL);
    long before=rss();
    for(int i=0;i<2000;i++) run(good,NULL);
    long after=rss();
    printf("2000 runs RSS KiB %ld -> %ld (delta %+ld)\n",before,after,after-before);
    assert(after-before<32*1024);
    for(int i=0;i<10;i++){
        countdown=4;
        recover("marker=true while true do end","Đã dừng");
        recover("local =","MocAuto");
        recover("marker=true missing()","missing");
        recover("marker=true error('explicit')","explicit");
    }
    /* Cooperative scheduling only. Leave some suspended for lua_close. */
    run("local t={} for i=1,256 do t[i]=(i%2==0 and thread.create or coroutine.create)(function() "
        "for j=1,20 do timer.tick() coroutine.yield(i*j) end end) end "
        "for j=1,20 do for i,c in ipairs(t) do local ok,v=thread.resume(c) assert(ok and v==i*j) end end "
        "for i=1,128 do assert(coroutine.resume(t[i])) assert(thread.status(t[i])=='dead') end",NULL);
    char dir[]="/tmp/moc-stability-XXXXXX",path[128],code[1024];
    assert(mkdtemp(dir));
    snprintf(path,sizeof path,"%s/data.zip",dir);
    snprintf(code,sizeof code,
        "local p='%s' local t={} for i=1,1024 do t[i]=string.rep('a',1024) end "
        "local s=table.concat(t) assert(#s==1048576) "
        "assert(json.decode(json.encode({s}))[1]==s) "
        "assert(plist.decode(plist.encode({a=s})).a==s) "
        "local z=assert(zip.open(p,zip.CREATE)) assert(z:add('a',s)) z:close() "
        "local r=assert(zip.open(p)) assert(r:read(1)==s) r:close()",path);
    run(code,NULL);
    assert(!unlink(path) && !rmdir(dir));
    recover("local function f() return 1+f() end f()","stack overflow");
    recover("local t={} for i=1,2000 do t={t} end assert(json.encode(t))","excessive nesting");
    recover("local t={} for i=1,2000 do t={t} end assert(plist.encode(t))","lồng quá sâu");
    recover("string.rep('x',257*1024*1024)","memory");
    puts("PASS stability");
    return 0;
}
