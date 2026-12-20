#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include "Bridge.h"
#include "lauxlib.h"
#include "lualib.h"

void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){puts(m);}
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}

/* Run the Python-generated corpus in the real automation VM. */
int main(int argc, char **argv){
    static char script[4000000];
    char out[2048]={0};
    size_t n=fread(script,1,sizeof script-1,stdin);
    if(!n || !feof(stdin) || ferror(stdin)) return 2;
    if(argc==2 && !strcmp(argv[1],"reference")){
        lua_State *L=luaL_newstate();
        if(!L) return 2;
        luaL_requiref(L,"_G",luaopen_base,1);
        luaL_requiref(L,"string",luaopen_string,1);
        luaL_requiref(L,"table",luaopen_table,1);
        int rc=luaL_dostring(L,script);
        if(rc) fprintf(stderr,"%s\n",lua_tostring(L,-1));
        lua_close(L);
        return rc;
    }
    if(moc_auto_run(script,out,sizeof out)){
        fprintf(stderr,"%s\n",out);
        return 1;
    }
    return 0;
}
int  moc_host_decode(const char*p,size_t max_bytes,int*w,int*h,unsigned char**r){ return 1; }
int  moc_host_decode_data(const unsigned char*d,size_t len,size_t max_bytes,int*w,int*h,unsigned char**r){ return 1; }
int  moc_host_encode_png(int w,int h,const unsigned char*rgba,unsigned char**out,size_t*outlen,char**err){ return 1; }
int  moc_host_render_text(const char*utf8,double size,unsigned int rgb,int*w,int*h,unsigned char**r){ return 1; }
