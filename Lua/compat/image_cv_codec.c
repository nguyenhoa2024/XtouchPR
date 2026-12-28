/* Natives of cv.imgcodecs for WebP (libwebp, third_party/libwebp) and Radiance HDR. HDR after rgbe.cpp of OpenCV 3.4.20 (Bruce Walter's public code): four bytes a pixel, red, green, blue and a common
   exponent, each of the four written along a row with run lengths. */
#include "compat.h"
#include "image_cv_view.h"
#include "../../third_party/libwebp/src/webp/decode.h"
#include "../../third_party/libwebp/src/webp/encode.h"
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
extern int moc_img_stop(void), moc_img_stop_error(lua_State *L);
static Mat *mat(lua_State *L, int i, int type, int ch){ Mat *m=(Mat*)luaL_checkudata(L,i,"cv.mat"); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); if(m->type!=type || (ch && m->ch!=ch)) luaL_error(L,"image.cv: this kind of matrix cannot be written"); return m; }

static int webp_goes_on(int percent, const WebPPicture *p){ (void)percent; (void)p; return !moc_img_stop(); }
/* (matrix of bytes with 3 or 4 channels, quality 1 to 100 or nothing for lossless) -> file | nil. The steps of WebPEncodeBGR and WebPEncodeLosslessBGR, with a look at Stop */
int moc_cv_webp(lua_State *L){
    Mat *m=mat(L,1,0,0); int lossy=!lua_isnoneornil(L,2), st=(int)line_of(m); double q=luaL_optnumber(L,2,70); if(!(q>=0 && q<=100)) return luaL_argerror(L,2,"0 to 100 expected"); if((m->ch!=3 && m->ch!=4) || m->rows>WEBP_MAX_DIMENSION || m->cols>WEBP_MAX_DIMENSION) return 0; if(moc_img_stop()) return moc_img_stop_error(L);
    WebPConfig c; WebPPicture p; WebPMemoryWriter w; if(!WebPConfigPreset(&c,WEBP_PRESET_DEFAULT,(float)q) || !WebPPictureInit(&p)) return 0;
    c.lossless=p.use_argb=!lossy; p.width=m->cols; p.height=m->rows; p.writer=WebPMemoryWrite; p.custom_ptr=&w; p.progress_hook=webp_goes_on; WebPMemoryWriterInit(&w);
    int ok=(m->ch==3?WebPPictureImportBGR:WebPPictureImportBGRA)(&p,m->data,st) && WebPEncode(&c,&p), stop=!ok && p.error_code==VP8_ENC_ERROR_USER_ABORT; WebPPictureFree(&p);
    if(!ok){ WebPMemoryWriterClear(&w); return stop?moc_img_stop_error(L):0; } return moc_push_own(L,w.mem,w.size)?lua_error(L):1;      /* WebPFree is free */
}
/* (file) -> columns, rows, channels (4 with alpha) | nothing: damaged, or moving pictures. (file, matrix of that shape) -> true | nothing when the file is damaged; blue, green, red, alpha */
int moc_cv_webp_read(lua_State *L){
    size_t n; const uint8_t *s=(const uint8_t*)luaL_checklstring(L,1,&n); WebPBitstreamFeatures f; if(WebPGetFeatures(s,n,&f)!=VP8_STATUS_OK || f.has_animation || f.width<1 || f.height<1) return 0; int ch=f.has_alpha?4:3;
    if(lua_isnoneornil(L,2)){ lua_pushinteger(L,f.width); lua_pushinteger(L,f.height); lua_pushinteger(L,ch); return 3; }
    Mat *m=mat(L,2,0,ch); if(m->cols!=f.width || m->rows!=f.height) return 0; if(moc_img_stop()) return moc_img_stop_error(L);
    size_t st=line_of(m); if(!(ch==4?WebPDecodeBGRAInto:WebPDecodeBGRInto)(s,n,m->data,st*(size_t)m->rows,(int)st)) return 0; wrote(m,0,0); lua_pushboolean(L,1); return 1;
}

static void to_rgbe(unsigned char o[4], const float *p){                     /* p: blue, green, red */
    float v=p[2]; int e; if(p[1]>v) v=p[1]; if(p[0]>v) v=p[0]; if(v<1e-32){ memset(o,0,4); return; }
    v=(float)(frexp(v,&e)*256.0/v); for(int k=0;k<3;k++){ float x=p[2-k]*v; o[k]=(unsigned char)(int)(x>=0?x<256?x:255:0); } o[3]=(unsigned char)(e+128);
}
static void from_rgbe(float *p, const unsigned char o[4]){ float f=o[3]?(float)ldexp(1.0,o[3]-136):0; p[2]=o[0]*f; p[1]=o[1]*f; p[0]=o[2]*f; }
static void runs(luaL_Buffer *b, const unsigned char *d, int n){
    for(int cur=0;cur<n;){ int beg=cur, run=0, old=0; while(run<4 && beg<n){ beg+=run; old=run; run=1; while(beg+run<n && run<127 && d[beg]==d[beg+run]) run++; }
        if(old>1 && old==beg-cur){ luaL_addchar(b,(char)(128+old)); luaL_addchar(b,(char)d[cur]); cur=beg; }
        while(cur<beg){ int k=beg-cur; if(k>128) k=128; luaL_addchar(b,(char)k); luaL_addlstring(b,(const char*)d+cur,(size_t)k); cur+=k; }
        if(run>=4){ luaL_addchar(b,(char)(128+run)); luaL_addchar(b,(char)d[beg]); cur+=run; } }
}
/* (float32 x 3, with run lengths?) -> file */
int moc_cv_hdr_write(lua_State *L){
    Mat *m=mat(L,1,5,3); const float *f=(const float*)(const void*)m->data; int w=m->cols, h=m->rows, packed=lua_toboolean(L,2) && w>=8 && w<=0x7fff;
    unsigned char *line=(unsigned char*)lua_newuserdatauv(L,4*(size_t)w,0); luaL_Buffer b; luaL_buffinit(L,&b); lua_pushfstring(L,"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n",h,w); luaL_addvalue(&b);
    for(int y=0;y<h;y++){ if(!(y&63) && moc_img_stop()) return moc_img_stop_error(L);
        for(int x=0;x<w;x++,f+=3){ unsigned char o[4]; to_rgbe(o,f); if(packed) for(int k=0;k<4;k++) line[x+k*w]=o[k]; else memcpy(line+4*x,o,4); }
        if(!packed){ luaL_addlstring(&b,(const char*)line,4*(size_t)w); continue; } const char head[4]={2,2,(char)(w>>8),(char)w}; luaL_addlstring(&b,head,4); for(int k=0;k<4;k++) runs(&b,line+k*w,w); }
    luaL_pushresult(&b); return 1;
}
/* (file, first byte of the pixels from 0, float32 x 3 to fill) -> true | nothing when the file is damaged */
int moc_cv_hdr_read(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n), *end=s+n; lua_Integer at=luaL_checkinteger(L,2); Mat *m=mat(L,3,5,3); float *f=(float*)(void*)m->data; int w=m->cols, h=m->rows; if(at<0 || (size_t)at>n) return 0; s+=at;
    size_t left=(size_t)w*(size_t)h; unsigned char *line=(unsigned char*)lua_newuserdatauv(L,4*(size_t)w,0);
    for(int y=0;y<h;y++){ if(end-s<4) return 0; if(!(y&63) && moc_img_stop()) return moc_img_stop_error(L);
        if(w<8 || w>0x7fff || s[0]!=2 || s[1]!=2 || (s[2]&0x80)){ if((size_t)(end-s)/4<left) return 0; for(;left;left--,s+=4,f+=3) from_rgbe(f,s); break; }      /* from here on without run lengths */
        if((s[2]<<8 | s[3])!=w) return 0; s+=4;
        for(int k=0;k<4;k++){ unsigned char *p=line+k*w, *stop=p+w; while(p<stop){ if(end-s<2) return 0; int c=s[0]; if(c>128){ c-=128; if(c>stop-p) return 0; memset(p,s[1],(size_t)c); s+=2; } else { if(!c || c>stop-p || c>end-s-1) return 0; memcpy(p,s+1,(size_t)c); s+=c+1; } p+=c; } }
        for(int x=0;x<w;x++,f+=3,left--){ const unsigned char o[4]={line[x],line[x+w],line[x+2*w],line[x+3*w]}; from_rgbe(f,o); } }
    lua_pushboolean(L,1); return 1;
}
