/* Natives of image.lua. See compat.h. */
#include "compat.h"
#include "ImageObject.h"
#include "MatrixDict.h"
#include "TessBridge.h"
#include "ColorFind.h"
#include "extlibs/extlibs.h"
#include <ctype.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

/* Test programs without iOS/MatrixDict.c link as well. */
extern __typeof__(md_dict_new) md_dict_new __attribute__((weak));
extern __typeof__(md_dict_free) md_dict_free __attribute__((weak));
extern __typeof__(md_dict_add_line) md_dict_add_line __attribute__((weak));
extern __typeof__(md_dict_glyph) md_dict_glyph __attribute__((weak));
extern __typeof__(md_dict_line) md_dict_line __attribute__((weak));

/* ---------- pixels ---------- */
/* (c1, c2, offset): do the channels differ by at most those of `offset`? As observed: only the low 24 bits of the offset count, above 0xff000000 the answer is always yes. */
static int l_two_color(lua_State *L){
    lua_Integer a=(lua_Integer)luaL_checknumber(L,1), b=(lua_Integer)luaL_checknumber(L,2), off=(lua_Integer)luaL_checknumber(L,3); int yes=1;
    if(off<=0xff000000LL) for(int k=0;k<24;k+=8) if(abs((int)(a>>k&255)-(int)(b>>k&255))>(int)(off>>k&255)) yes=0;
    lua_pushboolean(L,yes); return 1;
}
/* (data, width, height, bytes per row): rows of B, G, R, A bytes as screen.surfbytes() returns them. */
static int l_load_pixels(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n); double W=luaL_checknumber(L,2), H=luaL_checknumber(L,3), R=luaL_checknumber(L,4);
    if(!(W>=1 && H>=1 && W<=65535 && H<=65535 && R>=W*4 && R<=1e9 && (H-1)*R+W*4<=(double)n)){ lua_pushnil(L); lua_pushliteral(L,"invalid data"); return 2; } clock_t from=clock();
    int w=(int)W, h=(int)H; size_t row=(size_t)R; unsigned char *d=moc_img_create(L,w,h); if(!d) return luaL_error(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh");
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ const unsigned char *q=s+(size_t)y*row+4*(size_t)x; unsigned char *p=d+4*((size_t)y*(size_t)w+(size_t)x); p[0]=q[2]; p[1]=q[1]; p[2]=q[0]; p[3]=q[3]; }
    moc_img_unmultiply(d,w,h); lua_pushnumber(L,(double)(clock()-from)/CLOCKS_PER_SEC); return 2;                  /* the second result: the seconds that it took */
}
/* (image) -> B, G, R, A rows padded to 64 bytes, width, height, bytes per row: what the screen surface holds. */
static int l_surface(lua_State *L){
    Img *im=moc_img_live(L,1); size_t w=(size_t)im->w, h=(size_t)im->h, row=(w*4+63)/64*64; luaL_Buffer b; char *out=luaL_buffinitsize(L,&b,row*h); im=moc_img_live(L,1);
    for(size_t y=0;y<h;y++){ const unsigned char *p=im->rgba+4*w*y; char *q=out+row*y; for(size_t x=0;x<w;x++,p+=4,q+=4){ q[0]=(char)p[2]; q[1]=(char)p[1]; q[2]=(char)p[0]; q[3]=(char)p[3]; } memset(q,0,row-w*4); }
    luaL_pushresultsize(&b,row*h); lua_pushinteger(L,(lua_Integer)w); lua_pushinteger(L,(lua_Integer)h); lua_pushinteger(L,(lua_Integer)row); return 4;
}
static int l_mdict_methods(lua_State *L){ if(luaL_getmetatable(L,"matrix_dict_object")!=LUA_TTABLE) return 0; lua_getfield(L,-1,"__index"); return 1; }
static int l_is_destroyed(lua_State *L){ Img *im=(Img*)luaL_checkudata(L,1,IMG_MT); lua_pushboolean(L,!im->rgba); return 1; }

/* ---------- screen.compile: lists of points as one object. All rules as observed on the original ---------- */
#define MATCHER_MT "uimatcher"
typedef struct { int x, y, degree; uint32_t color, offset; int offsets; CfRule rule; } MatchPoint;
typedef struct { MatchPoint *p; int *end, groups, gone; } Matcher;              /* group g: points end[g-1] .. end[g]-1 */
static int matcher_gc(lua_State *L){ Matcher *m=(Matcher*)luaL_checkudata(L,1,MATCHER_MT); free(m->p); free(m->end); m->p=NULL; m->end=NULL; m->groups=0; m->gone=1; return 0; }
static Matcher *matcher(lua_State *L){ Matcher *m=(Matcher*)luaL_checkudata(L,1,MATCHER_MT); if(m->gone) luaL_argerror(L,1,"the uimatcher has been destroyed"); return m; }
static int whole_of(lua_State *L, int i, int at, int *out){                    /* 0: a fraction, with the message on the stack */
    int ok; lua_Integer v=lua_tointegerx(L,i,&ok); if(!ok){ lua_pushfstring(L,"bad argument #%d to 'screen.compile' (number has no integer representation)",at); return 0; } *out=(int)v; return 1; }
/* { group, ... } -> matcher[, index of a group without a point] | nil, message. What is no group, and a point without three numbers, is passed over; points have 90 when they say nothing. */
static int l_compile(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); int n=(int)lua_rawlen(L,1), empty=0; size_t cap=0, used=0; Matcher *m=(Matcher*)lua_newuserdatauv(L,sizeof *m,0); memset(m,0,sizeof *m); luaL_setmetatable(L,MATCHER_MT);
    m->end=(int*)malloc(sizeof(int)*(size_t)(n>0?n:1)); if(!m->end) return luaL_error(L,"screen.compile: hết bộ nhớ");
    for(int g=1;g<=n;g++){
        if(lua_rawgeti(L,1,g)!=LUA_TTABLE){ lua_settop(L,2); continue; }
        size_t before=used; int points=(int)lua_rawlen(L,3);
        for(int k=1;k<=points;k++){
            lua_settop(L,3); if(lua_rawgeti(L,3,k)!=LUA_TTABLE) continue;
            int color=lua_rawgeti(L,4,3), x=lua_rawgeti(L,4,1), y=lua_rawgeti(L,4,2); if(x!=LUA_TNUMBER || y!=LUA_TNUMBER || (color!=LUA_TNUMBER && color!=LUA_TTABLE)) continue;
            if(used==cap){ cap=cap?cap*2:16; MatchPoint *z=(MatchPoint*)realloc(m->p,cap*sizeof *z); if(!z) return luaL_error(L,"screen.compile: hết bộ nhớ"); m->p=z; }
            MatchPoint *q=m->p+used; int c=0, d=90; memset(q,0,sizeof *q);
            if(!whole_of(L,6,-2,&q->x) || !whole_of(L,7,-1,&q->y)){ lua_pushnil(L); lua_insert(L,-2); return 2; }
            if(color==LUA_TTABLE){
                int a=lua_rawgeti(L,5,1), b=lua_rawgeti(L,5,2), o=0;
                if(a==LUA_TNUMBER && b==LUA_TNUMBER){ if(!whole_of(L,8,-2,&c) || !whole_of(L,9,-1,&o)){ lua_pushnil(L); lua_insert(L,-2); return 2; } q->offsets=1; q->offset=(uint32_t)o; cf_offset(&q->rule,(uint32_t)c&0xffffff,(uint32_t)o&0xffffff); } else d=0;
            } else {
                if(!whole_of(L,5,-1,&c)){ lua_pushnil(L); lua_insert(L,-2); return 2; }
                if(lua_rawgeti(L,4,4)==LUA_TNUMBER){ if(!whole_of(L,-1,-1,&d)){ lua_pushnil(L); lua_insert(L,-2); return 2; } if(d<0 || d>100) d=100; }
            }
            q->color=(uint32_t)c; q->degree=d; if(!q->offsets) cf_degree(&q->rule,(uint32_t)c&0xffffff,d,0,0); used++;
        }
        lua_settop(L,2); if(used>before) m->end[m->groups++]=(int)used; else if(!empty) empty=g;
    }
    if(!empty) return 1;
    lua_pushinteger(L,empty); return 2;
}
/* matcher:match([picture]) -> number of the first group all of whose points are there, 0: none. Without a picture (upvalue 1: screen.image) the screen. */
static int matcher_match(lua_State *L){
    Matcher *m=matcher(L); if(!luaL_testudata(L,2,IMG_MT)){ lua_settop(L,1); if(m->groups){ lua_pushvalue(L,lua_upvalueindex(1)); lua_call(L,0,1); if(!luaL_testudata(L,2,IMG_MT)) return luaL_error(L,"screen: chụp màn hình chưa khả dụng (cần quyền)"); m=matcher(L); } }
    int found=0; if(m->groups){
        Img *im=moc_img_live(L,2); static const unsigned char black[4]={0,0,0,255}; int w=im->w, h=im->h;
        for(int g=0,i=0;g<m->groups && !found;g++){ int all=1;
            for(;i<m->end[g];i++) if(all){ const MatchPoint *q=m->p+i; ptrdiff_t at=(ptrdiff_t)q->y*w+q->x; const unsigned char *p=q->x<w && q->y<h && at>=0?im->rgba+4*at:black; unsigned char c[3]; memcpy(c,p,3); if(p[3] && p[3]!=255) for(int k=0;k<3;k++) c[k]=(unsigned char)((p[k]*p[3]+127)/255); all=cf_hit(&q->rule,c); }
            if(all) found=g+1; }
    }
    lua_pushinteger(L,found); return 1;
}
static int matcher_len(lua_State *L){ lua_pushinteger(L,((Matcher*)luaL_checkudata(L,1,MATCHER_MT))->groups); return 1; }
static int matcher_is_destroyed(lua_State *L){ lua_pushboolean(L,((Matcher*)luaL_checkudata(L,1,MATCHER_MT))->gone); return 1; }
static int matcher_tostring(lua_State *L){
    Matcher *m=(Matcher*)luaL_checkudata(L,1,MATCHER_MT); if(m->gone){ lua_pushliteral(L,"uimatcher: destroyed"); return 1; }
    luaL_Buffer b; luaL_buffinit(L,&b); luaL_addstring(&b,"{\n"); char t[96];
    for(int g=0,i=0;g<m->groups;g++){ luaL_addstring(&b,"\t{\n"); for(;i<m->end[g];i++){ const MatchPoint *q=m->p+i; if(q->offsets) snprintf(t,sizeof t,"\t\t{%d,%d,{0x%06x,0x%06x}},\n",q->x,q->y,q->color,q->offset); else snprintf(t,sizeof t,"\t\t{%d,%d,0x%06x,%d},\n",q->x,q->y,q->color,q->degree); luaL_addstring(&b,t); } luaL_addstring(&b,"\t},\n"); }
    luaL_addstring(&b,"}"); luaL_pushresult(&b); return 1;
}
static int l_matcher_open(lua_State *L){                                    /* (screen.image) */
    static const luaL_Reg M[]={{"__gc",matcher_gc},{"__len",matcher_len},{"__tostring",matcher_tostring},{"destroy",matcher_gc},{"is_destroyed",matcher_is_destroyed},{NULL,NULL}};
    if(luaL_newmetatable(L,MATCHER_MT)){ luaL_setfuncs(L,M,0); lua_pushvalue(L,-1); lua_setfield(L,-2,"__index"); } lua_pushvalue(L,1); lua_pushcclosure(L,matcher_match,1); lua_setfield(L,-2,"match"); return 0;
}

/* ---------- glyph lines of matrix_dict: "BITS$word$left.right.points$height.width", bits column by column ---------- */
static int l_to_matrix(lua_State *L){
    Img *im=moc_img_live(L,1); size_t wl; const char *word=luaL_checklstring(L,2,&wl); luaL_argcheck(L,wl>0,2,"non-empty string expected"); int w=im->w, h=im->h, points=0, n=0, v=0;
    if(w<1 || h<1 || w>MD_MAX_SIDE || h>MD_MAX_SIDE || wl>MD_MAX_WORD){ lua_pushnil(L); lua_pushfstring(L,"image:to_matrix: ảnh tối đa %dx%d, chữ tối đa %d byte",MD_MAX_SIDE,MD_MAX_SIDE,MD_MAX_WORD); return 2; }
    size_t hex=((size_t)w*(size_t)h+3)/4; luaL_Buffer b; char *out=luaL_buffinitsize(L,&b,hex); im=moc_img_live(L,1);
    for(int x=0;x<w;x++) for(int y=0;y<h;y++){
        const unsigned char *p=im->rgba+4*((size_t)y*(size_t)w+(size_t)x); int on=im->dark_fg?p[0]+p[1]+p[2]<384:(p[0]&p[1]&p[2])==255; points+=on; v=v*2+on;
        if(++n%4==0){ out[n/4-1]="0123456789ABCDEF"[v]; v=0; }
    }
    if(!points){ lua_pushnil(L); lua_pushliteral(L,"no white point found in image"); return 2; }
    if(n%4){ v<<=4-n%4; out[n/4]="0123456789ABCDEF"[v]; }
    luaL_addsize(&b,hex); luaL_addchar(&b,'$'); luaL_addlstring(&b,word,wl); char tail[96]; snprintf(tail,sizeof tail,"$0.0.%d$%d.%d",points,h,w); luaL_addstring(&b,tail); luaL_pushresult(&b); return 1;
}
typedef struct { md_dict *d; char *line; } Glyph;
static int glyph_gc(lua_State *L){ Glyph *g=(Glyph*)lua_touserdata(L,1); if(g->d) md_dict_free(g->d); free(g->line); g->d=NULL; g->line=NULL; return 0; }
static int l_load_matrix(lua_State *L){                                     /* white glyph on black, like the result of binaryzation */
    size_t n; const char *s=luaL_checklstring(L,1,&n); Glyph *g=(Glyph*)lua_newuserdatauv(L,sizeof *g,0); g->d=NULL; g->line=NULL;
    lua_createtable(L,0,1); lua_pushcfunction(L,glyph_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    char err[200]=""; int w=0, h=0; size_t wl; if(md_dict_new) g->d=md_dict_new(); if(!g->d) return luaL_error(L,"image.load_matrix: hết bộ nhớ");
    if(md_dict_add_line(g->d,s,n,err,sizeof err)!=1){ lua_pushnil(L); lua_pushliteral(L,"image.load_matrix: invalid matrix string."); return 2; }
    md_dict_glyph(g->d,0,&wl,&w,&h); size_t need=md_dict_line(g->d,0,NULL,0); g->line=(char*)malloc(need+1); if(!g->line) return luaL_error(L,"image.load_matrix: hết bộ nhớ");
    md_dict_line(g->d,0,g->line,need+1); unsigned char *d=moc_img_create(L,w,h); if(!d) return luaL_error(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh");
    const char *p=g->line; int k=0, v=0;
    for(int x=0;x<w;x++) for(int y=0;y<h;y++,k++){
        if(k%4==0) v=isxdigit((unsigned char)*p)?(*p<='9'?*p-'0':(*p|32)-'a'+10):0, p+=isxdigit((unsigned char)*p)!=0;
        unsigned char *q=d+4*((size_t)y*(size_t)w+(size_t)x); q[0]=q[1]=q[2]=v>>(3-k%4)&1?255:0; q[3]=255;
    }
    if(*p=='@') for(p++;*p=='0' || *p=='1';p++){ }
    Img *im=(Img*)lua_touserdata(L,-1); im->dark_fg=0; im->opaque=1; return 1;
}

/* ---------- area average (shrinking) and its counterpart for enlarging, written after the published description of OpenCV's INTER_AREA ---------- */
typedef struct { int n, *from, *count; float *w; } Axis;                     /* destination i = sum of w[k] * source[from[i] + k] */
static void axis_free(Axis *a){ free(a->from); free(a->count); free(a->w); memset(a,0,sizeof *a); }
static int axis_make(Axis *a, int src, int dst, int mean){
    double scale=(double)src/dst; int span=(int)scale+3; a->n=span; a->from=(int*)calloc((size_t)dst,sizeof(int)); a->count=(int*)calloc((size_t)dst,sizeof(int)); a->w=(float*)calloc((size_t)dst*(size_t)span,sizeof(float));
    if(!a->from || !a->count || !a->w){ axis_free(a); return 1; }
    for(int i=0;i<dst;i++){
        float *w=a->w+(size_t)i*(size_t)span;
        if(mean){
            double x0=i*scale, x1=x0+scale, cell=scale<src-x0?scale:src-x0; int s0=(int)ceil(x0), s1=(int)floor(x1); if(s1>src-1) s1=src-1; if(s0>s1) s0=s1;
            int n=0; if(s0-x0>1e-3){ a->from[i]=s0-1; w[n++]=(float)((s0-x0)/cell); } else a->from[i]=s0;
            for(int s=s0;s<s1;s++) w[n++]=(float)(1.0/cell);
            if(x1-s1>1e-3){ double part=x1-s1; if(part>1) part=1; if(part>cell) part=cell; w[n++]=(float)(part/cell); }
            a->count[i]=n;
        } else {
            double inv=(double)dst/src; int s=(int)floor(i*scale); double f=(i+1)-(s+1)*inv; f=f<=0?0:f-floor(f); if(s>=src-1){ s=src-1; f=0; }
            a->from[i]=s; w[0]=(float)(1-f); w[1]=(float)f; a->count[i]=f>0?2:1;
        }
    }
    return 0;
}
static unsigned char even_round(double v){ if(v<=0) return 0; if(v>=255) return 255; double f=floor(v), d=v-f; int i=(int)f; return (unsigned char)(d>0.5 || (d==0.5 && (i&1))?i+1:i); }
/* src, dst: interleaved bytes, ch channels. 0 = done, 1 = out of memory, 2 = stopped. */
int moc_resize_area(const unsigned char *src, int sw, int sh, unsigned char *dst, int dw, int dh, int ch){
    Axis X, Y; const int mean=dw<=sw && dh<=sh;                              /* one side growing: both sides interpolate, as OpenCV does */
    if(axis_make(&X,sw,dw,mean)) return 1;
    if(axis_make(&Y,sh,dh,mean)){ axis_free(&X); return 1; }
    int rc=0; size_t row=(size_t)dw*(size_t)ch;
    if(!mean){                                                               /* 11 bit weights, as OpenCV does for bytes */
        typedef int I4 __attribute__((vector_size(16))); typedef unsigned char B4 __attribute__((vector_size(4))); typedef short S4 __attribute__((vector_size(8)));
        int *at=(int*)malloc(4*(size_t)dw*sizeof(int)), have[2]={-1,-1}; short *a=(short*)malloc(2*row*sizeof(short)); if(!a || !at) rc=1;      /* a: two rows of the source at the new width, 7 bits after the point as OpenCV keeps them */
        for(int x=0;x<dw && !rc;x++){ int u=X.from[x], v=u+1<sw?u+1:u; float f=X.w[(size_t)x*(size_t)X.n+1]; at[4*x]=u*ch; at[4*x+1]=v*ch; at[4*x+2]=(int)lrint((1-f)*2048); at[4*x+3]=(int)lrint(f*2048); }
        for(int y=0;y<dh && !rc;y++){
            if(!(y&63) && moc_img_stop()){ rc=2; break; }
            int s=Y.from[y], t=s+1<sh?s+1:s; double g=Y.w[(size_t)y*(size_t)Y.n+1]; const short b1=(short)lrint(g*2048), b0=(short)lrint((1-g)*2048);
            for(int k=0;k<2;k++){ int r=k?t:s; if(have[r&1]==r) continue; have[r&1]=r; short *restrict o=a+(size_t)(r&1)*row; const unsigned char *p=src+(size_t)r*(size_t)sw*(size_t)ch;
                if(ch==4) for(int x=0;x<dw;x++,o+=4){ const int *w=at+4*x; B4 u, v; memcpy(&u,p+w[0],4); memcpy(&v,p+w[1],4); S4 z=__builtin_convertvector((__builtin_convertvector(u,I4)*w[2]+__builtin_convertvector(v,I4)*w[3])>>4,S4); memcpy(o,&z,8); }
                else for(int x=0;x<dw;x++) for(int c=0;c<ch;c++) *o++=(short)((p[at[4*x]+c]*at[4*x+2]+p[at[4*x+1]+c]*at[4*x+3])>>4); }
            const short *restrict p=a+(size_t)(s&1)*row, *restrict q=a+(size_t)(t&1)*row; unsigned char *restrict o=dst+(size_t)y*row;
            for(size_t k=0;k<row;k++) o[k]=(unsigned char)(((b0*p[k]>>16)+(b1*q[k]>>16)+2)>>2);
        }
        free(at);
        free(a);
    } else {
        int kx=sw/dw, ky=sh/dh, whole=dw*kx==sw && dh*ky==sh; float *line=(float*)malloc(row*sizeof(float)), *sum=(float*)malloc(row*sizeof(float)); if(!line || !sum) rc=1;
        for(int y=0;y<dh && !rc;y++){
            if(!(y&15) && moc_img_stop()){ rc=2; break; }
            unsigned char *restrict o=dst+(size_t)y*row;
            if(whole && ch==4 && kx==2 && ky==2){                            /* half size: two channels at a time in one word, rounded half up */
                const uint32_t *restrict p=(const uint32_t*)(const void*)(src+(size_t)(2*y)*(size_t)sw*4), *restrict q=p+sw; uint32_t *restrict d=(uint32_t*)(void*)o;
                for(int x=0;x<dw;x++){ uint32_t A=p[2*x], B=p[2*x+1], C=q[2*x], D=q[2*x+1], m=0xff00ffu, l=(A&m)+(B&m)+(C&m)+(D&m)+0x20002u, h=(A>>8&m)+(B>>8&m)+(C>>8&m)+(D>>8&m)+0x20002u; d[x]=(l>>2&m)|(h>>2&m)<<8; }
                continue;
            }
            if(whole){                                                       /* plain mean of kx x ky pixels; 2x2 rounds half up */
                float k=1.f/(float)(kx*ky);
                for(int x=0;x<dw;x++) for(int c=0;c<ch;c++){ int t=0; for(int v=0;v<ky;v++){ const unsigned char *p=src+((size_t)(y*ky+v)*(size_t)sw+(size_t)(x*kx))*(size_t)ch+c; for(int u=0;u<kx;u++) t+=p[u*ch]; }
                    *o++=kx==2 && ky==2?(unsigned char)((t+2)>>2):even_round((double)((float)t*k)); }
                continue;
            }
            memset(sum,0,row*sizeof(float));
            for(int v=0;v<Y.count[y];v++){
                const unsigned char *p=src+(size_t)(Y.from[y]+v)*(size_t)sw*(size_t)ch; float g=Y.w[(size_t)y*(size_t)Y.n+(size_t)v];
                if(ch==4) for(int x=0;x<dw;x++){
                    typedef float V4 __attribute__((vector_size(16))); const unsigned char *u=p+(size_t)X.from[x]*4; const float *w=X.w+(size_t)x*(size_t)X.n; V4 t={0,0,0,0};
                    for(int k=X.count[x];k>0;k--,u+=4,w++){ V4 z={(float)u[0],(float)u[1],(float)u[2],(float)u[3]}; t+=z**w; } memcpy(line+4*x,&t,16); }
                else for(int x=0;x<dw;x++) for(int c=0;c<ch;c++){ float t=0; for(int u=0;u<X.count[x];u++) t+=(float)p[(X.from[x]+u)*ch+c]*X.w[(size_t)x*(size_t)X.n+(size_t)u]; line[x*ch+c]=t; }
                for(size_t k=0;k<row;k++) sum[k]+=line[k]*g;
            }
            for(size_t k=0;k<row;k++){ float z=sum[k]; z=z<0?0:z>255?255:z; o[k]=(unsigned char)__builtin_rintf(z); }      /* half to even */
        }
        free(line); free(sum);
    }
    axis_free(&X); axis_free(&Y); return rc;
}
/* image:resize of the original, measured on its pixels (26 Dec 2026, tests/compat/observed_behav2.lua): a separable Lanczos filter, three lobes when no side grows and five otherwise, edges repeated,
   the place between two pixels in 64 steps (rounded along a row, cut off along a column), bytes between the two passes. Columns first, unless the width shrinks while the height grows. */
typedef struct { int n, *from; float *w; } Lobes;                            /* n weights for each output pixel, the first for source pixel from[i] */
static double lobe(double x, int a){ x=fabs(x); if(x>=a) return 0; if(x<1e-12) return 1; double p=3.14159265358979323846*x; return sin(p)*sin(p/a)*a/(p*p); }
static int lobes_make(Lobes *o, int src, int dst, int a, int down){
    double scale=(double)src/dst, f=dst<src?(double)dst/src:1, reach=a/f, step=down?floor(scale*16777216)/16777216:scale;
    o->n=2*(int)ceil(reach)+2; o->from=(int*)malloc((size_t)dst*sizeof(int)); o->w=(float*)calloc((size_t)dst*(size_t)o->n,sizeof(float)); if(!o->from || !o->w) return 1;
    for(int i=0;i<dst;i++){
        double c=(i+0.5)*step-0.5, b=floor(c), at=b+floor((c-b)*64+(down?0:0.5))/64, sum=0; int first=(int)ceil(at-reach); float *w=o->w+(size_t)i*(size_t)o->n;
        for(int k=0;k<o->n;k++) sum+=lobe((first+k-at)*f,a);
        for(int k=0;k<o->n;k++) w[k]=(float)(lobe((first+k-at)*f,a)/sum);
        o->from[i]=first;
    }
    return 0;
}
static void lobes_free(Lobes *o){ free(o->from); free(o->w); }
typedef float F4 __attribute__((vector_size(16)));
static inline void put4(unsigned char *o, F4 v){                             /* half added, cut off, kept within 0 ... 255 */
    typedef int32_t N4 __attribute__((vector_size(16))); v+=0.5f; const F4 top={255,255,255,255}; N4 m=v>0.f; v=(F4)((N4)v&m); m=v<top; v=(F4)(((N4)v&m)|((N4)top&~m)); N4 r=__builtin_convertvector(v,N4); for(int c=0;c<4;c++) o[c]=(unsigned char)r[c]; }
/* Both passes keep their sums in registers instead of one line of sums in memory; each sum takes its products in the same order as before, so the numbers are the same. */
static int pass_rows(const unsigned char *src, int sw, int h, unsigned char *dst, int dw, int a){       /* every row to a new width */
    typedef unsigned char B4 __attribute__((vector_size(4)));
    Lobes l; int rc=lobes_make(&l,sw,dw,a,0), before=0, after=0; int *use=rc?NULL:(int*)malloc(sizeof(int)*2*(size_t)dw);        /* use: where the weights that are not 0 begin and end */
    if(!use) rc=1; else for(int x=0;x<dw;x++){ const float *w=l.w+(size_t)x*(size_t)l.n; int u=0, v=l.n; while(u<v && w[u]==0) u++; while(v>u && w[v-1]==0) v--; use[2*x]=u; use[2*x+1]=v; if(-(l.from[x]+u)>before) before=-(l.from[x]+u); if(l.from[x]+v-sw>after) after=l.from[x]+v-sw; }
    F4 *line=rc?NULL:(F4*)malloc(sizeof(F4)*((size_t)before+(size_t)sw+(size_t)after)), *in=line+before; if(!line) rc=1;
    for(int y=0;y<h && !rc;y++){
        if(!(y&15) && moc_img_stop()) rc=2;
        const unsigned char *p=src+(size_t)y*(size_t)sw*4; unsigned char *o=dst+(size_t)y*(size_t)dw*4;
        for(int x=0;x<sw;x++){ B4 b; memcpy(&b,p+4*(size_t)x,4); in[x]=__builtin_convertvector(b,F4); }
        for(int x=1;x<=before;x++) in[-x]=in[0];
        for(int x=0;x<after;x++) in[sw+x]=in[sw-1];
        for(int x=0;x<dw;x++,o+=4){ const float *w=l.w+(size_t)x*(size_t)l.n; const F4 *q=in+l.from[x]; F4 t={0,0,0,0}; for(int k=use[2*x],e=use[2*x+1];k<e;k++) if(w[k]!=0) t+=q[k]*w[k]; put4(o,t); }
    }
    free(line); free(use); lobes_free(&l); return rc;
}
static int pass_columns(const unsigned char *src, int w, int sh, unsigned char *dst, int dh, int a){
    typedef unsigned char B4 __attribute__((vector_size(4)));
    Lobes l; int rc=lobes_make(&l,sh,dh,a,1); size_t row=(size_t)w*4; const unsigned char **at=(const unsigned char**)malloc(sizeof(*at)*(size_t)l.n); float *g=(float*)malloc(sizeof(float)*(size_t)l.n); if(!at || !g) rc=1;
    for(int y=0;y<dh && !rc;y++){
        if(!(y&15) && moc_img_stop()) rc=2;
        const float *all=l.w+(size_t)y*(size_t)l.n; int n=0; for(int k=0,r=l.from[y];k<l.n;k++,r++) if(all[k]!=0){ g[n]=all[k]; at[n++]=src+(size_t)(r<0?0:r>=sh?sh-1:r)*row; }
        unsigned char *restrict o=dst+(size_t)y*row; size_t i=0;
#define COLUMN(j) { B4 b; memcpy(&b,p+4*j,4); t##j+=__builtin_convertvector(b,F4)*v; }
        for(;i+32<=row;i+=32,o+=32){ F4 t0={0,0,0,0}, t1=t0, t2=t0, t3=t0, t4=t0, t5=t0, t6=t0, t7=t0;
            for(int k=0;k<n;k++){ const unsigned char *p=at[k]+i; const float v=g[k]; COLUMN(0) COLUMN(1) COLUMN(2) COLUMN(3) COLUMN(4) COLUMN(5) COLUMN(6) COLUMN(7) }
            put4(o,t0); put4(o+4,t1); put4(o+8,t2); put4(o+12,t3); put4(o+16,t4); put4(o+20,t5); put4(o+24,t6); put4(o+28,t7); }
        for(;i<row;i+=4,o+=4){ F4 t0={0,0,0,0}; for(int k=0;k<n;k++){ const unsigned char *p=at[k]+i; const float v=g[k]; COLUMN(0) } put4(o,t0); }
#undef COLUMN
    }
    free(at); free(g); lobes_free(&l); return rc;
}
/* As moc_resize_area, four channels. */
static int resize_lanczos(const unsigned char *src, int sw, int sh, unsigned char *dst, int dw, int dh){
    if(sw==dw && sh==dh){ memcpy(dst,src,(size_t)sw*(size_t)sh*4); return 0; }
    const int a=dw<=sw && dh<=sh?3:5; if(sw==dw) return pass_columns(src,sw,sh,dst,dh,a); if(sh==dh) return pass_rows(src,sw,sh,dst,dw,a);
    const int rows=dw<sw && dh>sh; unsigned char *mid=(unsigned char*)malloc((rows?(size_t)dw*(size_t)sh:(size_t)sw*(size_t)dh)*4); if(!mid) return 1;
    int rc=rows?pass_rows(src,sw,sh,mid,dw,a):pass_columns(src,sw,sh,mid,dh,a);
    if(!rc) rc=rows?pass_columns(mid,dw,sh,dst,dh,a):pass_rows(mid,sw,dh,dst,dw,a);
    free(mid); return rc;
}
/* (image, width, height) -> new image */
static int l_resize(lua_State *L){
    Img *im=moc_img_live(L,1); const char *who=luaL_optstring(L,4,"resize"); lua_Integer size[2];
    for(int k=0;k<2;k++){                                                    /* called from Lua methods: the message names the method and its own argument */
        int ok; double v=lua_tonumberx(L,k+2,&ok); if(!ok){ luaL_where(L,3); lua_pushfstring(L,"bad argument #%d to '%s' (number expected, got %s)",k+1,who,lua_isnil(L,k+2)?"no value":luaL_typename(L,k+2)); lua_concat(L,2); return lua_error(L); }
        if(v!=floor(v)){ luaL_where(L,3); lua_pushfstring(L,"bad argument #%d to '%s' (number has no integer representation)",k+1,who); lua_concat(L,2); return lua_error(L); }
        size[k]=v>-1e9 && v<1e9?(lua_Integer)v:0;
    }
    lua_Integer w=size[0], h=size[1];
    if(!strcmp(who,"resize") && w>=0 && h>=0 && (!w || !h || im->w<1 || im->h<1)){                      /* observed: a side of 0 gives an empty picture, and an empty one grows into a transparent one (cv_resize refuses both) */
        unsigned char *d=moc_img_blank(L,(int)w,(int)h); if(!d){ lua_pushnil(L); lua_pushliteral(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; } memset(d,0,(size_t)w*(size_t)h*4); return 1;
    }
    if(w<1 || h<1 || im->w<1 || im->h<1){ luaL_where(L,3); lua_pushfstring(L,"%s: invalid output size",who); lua_concat(L,2); return lua_error(L); }
    unsigned char *d=moc_img_create(L,(int)w,(int)h); if(!d){ lua_pushnil(L); lua_pushliteral(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    Img *out=(Img*)lua_touserdata(L,-1); im=moc_img_live(L,1); out->dark_fg=im->dark_fg; const unsigned char *src=moc_img_multiplied(L,im);
    int rc=strcmp(who,"resize")?moc_resize_area(src,im->w,im->h,d,(int)w,(int)h,4):resize_lanczos(src,im->w,im->h,d,(int)w,(int)h); if(rc==2) return moc_img_stop_error(L);
    if(rc) return luaL_error(L,"%s: hết bộ nhớ",who);
    if(im->opaque) ((Img*)lua_touserdata(L,-2))->opaque=1; else moc_img_unmultiply(d,(int)w,(int)h);
    lua_pushvalue(L,-2); return 1;
}
/* ---------- Vision (iOS/CompatImage.swift) ---------- */
/* kind: "codes", "rectangles", "translation". Pixels are premultiplied RGBA; the second picture may be NULL. 0 = *out is JSON, otherwise the reason; malloc'ed. */
extern int moc_host_vision(const char *kind, const unsigned char *rgba, int w, int h, const unsigned char *other, int ow, int oh, const char *options, char **out) __attribute__((weak));
#include "HostPool.h"
typedef struct { char *s; } Text;
static int text_gc(lua_State *L){ Text *t=(Text*)lua_touserdata(L,1); free(t->s); t->s=NULL; return 0; }
static int l_vision(lua_State *L){                                          /* (kind, image, options as JSON[, second image]) -> JSON | nil, reason */
    const char *kind=luaL_checkstring(L,1), *options=luaL_optstring(L,3,"{}"); Img *im=moc_img_live(L,2), *two=lua_isnoneornil(L,4)?NULL:moc_img_live(L,4);
    if(!moc_host_vision){ lua_pushnil(L); lua_pushfstring(L,"%s: chỉ có trên iOS (Vision)",kind); return 2; }
    if(im->w<1 || im->h<1 || (two && (two->w<1 || two->h<1))){ lua_pushnil(L); lua_pushfstring(L,"%s: ảnh rỗng",kind); return 2; }
    Text *t=(Text*)lua_newuserdatauv(L,sizeof *t,0); t->s=NULL; lua_createtable(L,0,1); lua_pushcfunction(L,text_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    const unsigned char *a=moc_img_multiplied(L,im), *b=two?moc_img_multiplied(L,two):NULL;
    int rc=moc_host_vision(kind,a,im->w,im->h,b,two?two->w:0,two?two->h:0,options,&t->s);
    if(moc_img_stop()) return moc_img_stop_error(L);
    if(rc) lua_pushnil(L);
    lua_pushstring(L,t->s?t->s:"Vision"); return rc?2:1;
}

/* ---------- Tesseract (iOS/TessBridge.h) ---------- */
#ifdef __APPLE__
#include <mach-o/dyld.h>
static const char *own_folder(char *p, const char *name){ uint32_t n=1024; if(!p[0]){ if(_NSGetExecutablePath(p,&n)){ p[0]=0; return NULL; } char *e=strrchr(p,'/'); strcpy(e?e+1:p,name); } return p; }      /* in the application's own folder; p: 1100 bytes */
static const char *tess_spare(void){ static char p[1100]; return own_folder(p,"tessdata"); }
static const char *paddle_spare(void){ static char p[1100]; return own_folder(p,"models"); }
#else
extern __typeof__(moc_tess_read) moc_tess_read __attribute__((weak));        /* test programs without the library link as well */
extern __typeof__(moc_tess_free) moc_tess_free __attribute__((weak));
static const char *tess_spare(void){ return getenv("MOC_TESSDATA"); }
static const char *paddle_spare(void){ return getenv("MOC_PADDLE_MODELS"); }
#endif
typedef struct { MocTessResult r; } TessBox;
static int tess_gc(lua_State *L){ TessBox *b=(TessBox*)lua_touserdata(L,1); moc_tess_free(&b->r); return 0; }
/* (image, folder, language, white list, black list, only that folder) -> text, details | nil, reason, "missing" | "damaged" when it is the language file. The details as in the original: one row for each letter, `text` = the letters without blanks. */
static int l_tess(lua_State *L){
    Img *im=moc_img_live(L,1); MocTessRequest q={luaL_checkstring(L,2),lua_toboolean(L,6)?NULL:tess_spare(),luaL_checkstring(L,3),luaL_optstring(L,4,NULL),luaL_optstring(L,5,NULL),moc_img_stop}; lua_settop(L,5);
    if(im->w<1 || im->h<1){ lua_pushliteral(L,""); lua_createtable(L,0,1); lua_pushliteral(L,""); lua_setfield(L,-2,"text"); return 2; }
    TessBox *b=(TessBox*)lua_newuserdatauv(L,sizeof *b,0); memset(b,0,sizeof *b); lua_createtable(L,0,1); lua_pushcfunction(L,tess_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    int rc=moc_tess_read(moc_img_multiplied(L,im),im->w,im->h,&q,&b->r); MocTessResult *r=&b->r;
    if(moc_img_stop()) return moc_img_stop_error(L);
    if(rc){ lua_pushnil(L); lua_pushstring(L,r->reason); lua_pushstring(L,rc==MOC_TESS_NO_LANGUAGE?"missing":rc==MOC_TESS_BAD_LANGUAGE?"damaged":NULL); return 3; }
    lua_pushstring(L,r->text); lua_createtable(L,r->count,1); luaL_Buffer all; luaL_buffinit(L,&all);
    for(int i=0;i<r->count;i++) luaL_addstring(&all,r->letters+r->symbols[i].text);
    luaL_pushresult(&all); lua_setfield(L,-2,"text");
    for(int i=0;i<r->count;i++){
        const MocTessSymbol *s=&r->symbols[i]; lua_createtable(L,0,6); lua_pushinteger(L,s->x); lua_setfield(L,-2,"x"); lua_pushinteger(L,s->y); lua_setfield(L,-2,"y"); lua_pushinteger(L,s->w); lua_setfield(L,-2,"w");
        lua_pushinteger(L,s->h); lua_setfield(L,-2,"h"); lua_pushnumber(L,s->confidence); lua_setfield(L,-2,"confidence"); lua_pushstring(L,r->letters+s->text); lua_setfield(L,-2,"text"); lua_rawseti(L,-2,i+1);
    }
    return 2;
}

/* ---------- Core Graphics and UIKit objects, for scripts that call Objective-C themselves ---------- */
/* Pointers are light userdata; a new_... result belongs to the script until release_... */
#ifdef __APPLE__
#include <dlfcn.h>
#include <objc/message.h>
#include <objc/runtime.h>
typedef struct { double x, y, w, h; } Rect;
#define CG(NAME,TYPE) ((TYPE)dlsym(RTLD_DEFAULT,NAME))
static void *context(void *pixels, int w, int h){                            /* premultiplied RGBA */
    void *space=CG("CGColorSpaceCreateDeviceRGB",void*(*)(void))(); if(!space) return NULL;
    void *c=CG("CGBitmapContextCreate",void*(*)(void*,size_t,size_t,size_t,size_t,void*,uint32_t))(pixels,(size_t)w,(size_t)h,8,(size_t)w*4,space,1|4<<12);      /* premultiplied last, 32 bit big endian */
    CG("CGColorSpaceRelease",void(*)(void*))(space); return c;
}
static void *to_cgimage(lua_State *L, Img *im){
    if(im->w<1 || im->h<1) return NULL;
    void *c=context((void*)(uintptr_t)moc_img_multiplied(L,im),im->w,im->h); if(!c) return NULL;
    void *r=CG("CGBitmapContextCreateImage",void*(*)(void*))(c); CG("CGContextRelease",void(*)(void*))(c); return r;      /* copies the pixels */
}
static int from_cgimage(lua_State *L, void *image, const char *error){
    if(!image || CG("CFGetTypeID",unsigned long(*)(void*))(image)!=CG("CGImageGetTypeID",unsigned long(*)(void))()){ lua_pushnil(L); lua_pushstring(L,error); return 2; }
    size_t w=CG("CGImageGetWidth",size_t(*)(void*))(image), h=CG("CGImageGetHeight",size_t(*)(void*))(image); if(w<1 || h<1 || w>65535 || h>65535){ lua_pushnil(L); lua_pushstring(L,error); return 2; }
    unsigned char *d=moc_img_create(L,(int)w,(int)h); if(!d) return luaL_error(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh");
    memset(d,0,w*h*4); void *c=context(d,(int)w,(int)h); if(!c){ lua_pushnil(L); lua_pushstring(L,error); return 2; }
    Rect r={0,0,(double)w,(double)h}; CG("CGContextDrawImage",void(*)(void*,Rect,void*))(c,r,image); CG("CGContextRelease",void(*)(void*))(c); moc_img_unmultiply(d,(int)w,(int)h); return 1;
}
static void *pointer(lua_State *L){ return lua_islightuserdata(L,1)?lua_touserdata(L,1):NULL; }
static id uiimage(lua_State *L){ id o=(id)pointer(L); Class c=objc_getClass("UIImage"); return o && c && ((signed char(*)(id,SEL,Class))objc_msgSend)(o,sel_registerName("isKindOfClass:"),c)?o:NULL; }
static int l_new_cgimage(lua_State *L){ void *r=to_cgimage(L,moc_img_live(L,1)); if(r) lua_pushlightuserdata(L,r); else lua_pushnil(L); return 1; }
static int l_new_uiimage(lua_State *L){
    void *g=to_cgimage(L,moc_img_live(L,1)); id c=(id)objc_getClass("UIImage"); if(!g || !c){ if(g) CG("CGImageRelease",void(*)(void*))(g); lua_pushnil(L); return 1; }
    id o=((id(*)(id,SEL,void*))objc_msgSend)(((id(*)(id,SEL))objc_msgSend)(c,sel_registerName("alloc")),sel_registerName("initWithCGImage:"),g); CG("CGImageRelease",void(*)(void*))(g); lua_pushlightuserdata(L,(void*)o); return 1;
}
static int l_load_cgimage(lua_State *L){ return from_cgimage(L,pointer(L),"image.load_cgimage: invalid CGImageRef."); }
static int l_load_uiimage(lua_State *L){ id o=uiimage(L); return from_cgimage(L,o?((void*(*)(id,SEL))objc_msgSend)(o,sel_registerName("CGImage")):NULL,"image.load_uiimage: invalid UIImage."); }
static int l_release_cgimage(lua_State *L){ void *p=pointer(L); if(p && CG("CFGetTypeID",unsigned long(*)(void*))(p)==CG("CGImageGetTypeID",unsigned long(*)(void))()) CG("CGImageRelease",void(*)(void*))(p); return 0; }
static int l_release_uiimage(lua_State *L){ id o=uiimage(L); if(o) ((void(*)(id,SEL))objc_msgSend)(o,sel_registerName("release")); return 0; }
#else
static int l_new_cgimage(lua_State *L){ moc_img_live(L,1); lua_pushnil(L); lua_pushliteral(L,"chỉ có trên iOS (Core Graphics)"); return 2; }
#define l_new_uiimage l_new_cgimage
static int l_load_cgimage(lua_State *L){ lua_pushnil(L); lua_pushliteral(L,"image.load_cgimage: invalid CGImageRef."); return 2; }
static int l_load_uiimage(lua_State *L){ lua_pushnil(L); lua_pushliteral(L,"image.load_uiimage: invalid UIImage."); return 2; }
static int l_release_cgimage(lua_State *L){ (void)L; return 0; }
#define l_release_uiimage l_release_cgimage
#endif
/* The module "image.cv", made when a script asks for it: (E) -> table. */
extern int moc_image_cv_kernels(lua_State *L);                               /* image_cv.c */
extern int moc_load_compat_image_cv(lua_State *L);
extern int moc_image_cv_more(lua_State *L);                                  /* image_cv_more.c: (X) adds what the original has in its groups only */
extern int moc_image_cv_feat(lua_State *L);                                  /* image_cv_feat.c: natives of the groups calib3d, features2d, objdetect; their Lua part is called by image_cv.lua as E.feat */
extern int moc_load_compat_image_cv_feat(lua_State *L);
extern int moc_image_cv_feat2(lua_State *L);                                 /* image_cv_feat2.c: natives of orb, brisk, akaze, sift, surf, flann_matcher; Lua part: E.feat2 */
extern int moc_load_compat_image_cv_feat2(lua_State *L);
extern int moc_image_cv_video(lua_State *L);                                 /* image_cv_video.c: natives of the groups video, videoio; their Lua part is called by image_cv.lua as E.video */
extern int moc_load_compat_image_cv_video(lua_State *L);
extern int moc_image_cv_obj(lua_State *L);                                   /* image_cv_obj.c: (E, P) adds line_segment_detector, grab_cut, aruco, hog_descriptor, cascade_classifier (image_cv_obj.lua) */
extern int moc_lua_inside(lua_State *L);
extern int moc_lua_entry(lua_State *L);                                       /* (function) -> the same as a C function: messages name it and give the line also after "return" */
static int l_load_cv(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); moc_image_cv_kernels(L); lua_setfield(L,1,"K");
#ifdef MOC_CV_PLAIN
    lua_pushboolean(L,1); lua_setfield(L,1,"plain");                       /* tests/cvmat: OpenCV's arguments */
#endif
    lua_pushcfunction(L,moc_image_cv_more); lua_setfield(L,1,"more");
    moc_image_cv_feat(L); lua_setfield(L,1,"F"); if(moc_load_compat_image_cv_feat(L)) return lua_error(L); lua_setfield(L,1,"feat");
    moc_image_cv_feat2(L); lua_setfield(L,1,"F2"); if(moc_load_compat_image_cv_feat2(L)) return lua_error(L); lua_setfield(L,1,"feat2");
    moc_image_cv_video(L); lua_setfield(L,1,"V"); if(moc_load_compat_image_cv_video(L)) return lua_error(L); lua_setfield(L,1,"video");
    lua_pushcfunction(L,moc_image_cv_obj); lua_setfield(L,1,"obj");
    if(moc_load_compat_image_cv(L)) return lua_error(L);
    lua_pushvalue(L,1); lua_call(L,1,1); return 1;
}
extern int moc_load_compat_image_paddle(lua_State *L);
static int l_load_paddle(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); lua_pushstring(L,paddle_spare()); lua_setfield(L,1,"spare"); if(moc_load_compat_image_paddle(L)) return lua_error(L); lua_pushvalue(L,1); lua_call(L,1,1); return 1; }      /* (E) -> image_paddle.lua */
extern int moc_load_compat_image_ncnn(lua_State *L);
extern int moc_guard_function(lua_State *L);                                 /* iOS/TensorCore.h */
extern int moc_image_ncnn_natives(lua_State *L);                             /* image_ncnn.c */
static int l_load_ncnn(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); moc_image_ncnn_natives(L); lua_setfield(L,1,"N"); lua_pushcfunction(L,moc_guard_function); lua_setfield(L,1,"guard"); if(moc_load_compat_image_ncnn(L)) return lua_error(L); lua_pushvalue(L,1); lua_call(L,1,1); return 1; }      /* (E) -> image_ncnn.lua: { module name = module } */
extern int moc_load_compat_image_models(lua_State *L);
static int l_load_models(lua_State *L){                                     /* (E) -> { module name = module } */
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); if(moc_load_compat_image_models(L)) return lua_error(L);
    lua_pushvalue(L,1); lua_call(L,1,1); return 1;
}
extern int moc_load_compat_image_yolo(lua_State *L);
extern int moc_load_compat_image_yolo_backends(lua_State *L);
static int l_yolo_more(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); if(moc_load_compat_image_yolo_backends(L)) return lua_error(L); lua_pushvalue(L,1); lua_call(L,1,1); return 1; }      /* (parts of image_yolo.lua) -> image_yolo_backends.lua: { module name = module } */
extern int moc_load_compat_image_yolo_profile(lua_State *L);
static int l_yolo_profile(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); if(moc_load_compat_image_yolo_profile(L)) return lua_error(L); lua_pushvalue(L,1); lua_call(L,1,1); return 1; }      /* (parts of image_yolo.lua) -> image_yolo_profile.lua: yolo_profile_runtime */
extern const MocLuaModule MOC_PPOCR_DICT[];                                   /* image_ppdict_embed.c: the characters of PP-OCRv5, one in a line */
static int l_yolo_dictionary(lua_State *L){ lua_pushlstring(L,(const char*)MOC_PPOCR_DICT[0].data,MOC_PPOCR_DICT[0].size); return 1; }
static int l_load_yolo(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); lua_pushcfunction(L,l_yolo_more); lua_setfield(L,1,"more"); lua_pushcfunction(L,l_yolo_dictionary); lua_setfield(L,1,"dictionary"); lua_pushcfunction(L,l_yolo_profile); lua_setfield(L,1,"profile_runtime"); if(moc_load_compat_image_yolo(L)) return lua_error(L); lua_pushvalue(L,1); lua_call(L,1,1); return 1; }      /* (E) -> image_yolo.lua: { module name = module } */
static int l_object(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); lua_newuserdatauv(L,0,0); lua_pushvalue(L,1); lua_setmetatable(L,-2); return 1; }      /* (metatable) -> an object without data */
static const luaL_Reg FNS[] = {
    {"object",l_object}, {"compile",l_compile}, {"matcher_open",l_matcher_open},
    {"mdict_methods",l_mdict_methods}, {"two_color",l_two_color}, {"load_pixels",l_load_pixels}, {"surface",l_surface}, {"is_destroyed",l_is_destroyed}, {"to_matrix",l_to_matrix}, {"load_matrix",l_load_matrix}, {"resize",l_resize},
    {"vision",l_vision}, {"tess",l_tess}, {"load_cv",l_load_cv}, {"load_models",l_load_models}, {"load_ncnn",l_load_ncnn}, {"load_yolo",l_load_yolo}, {"load_paddle",l_load_paddle}, {"entry",moc_lua_entry}, {"inside",moc_lua_inside}, {"new_cgimage",l_new_cgimage}, {"new_uiimage",l_new_uiimage}, {"load_cgimage",l_load_cgimage}, {"load_uiimage",l_load_uiimage}, {"release_cgimage",l_release_cgimage}, {"release_uiimage",l_release_uiimage},
    {NULL, NULL}};
void moc_compat_image(lua_State *L) {
    luaL_setfuncs(L, FNS, 0);
#ifndef __APPLE__
    if(!moc_tess_read){ lua_pushnil(L); lua_setfield(L,-2,"tess"); }
#endif
    luaL_getsubtable(L, LUA_REGISTRYINDEX, LUA_LOADED_TABLE);                /* lets argument errors name the function: "bad argument #1 to 'image.load_data' (...)" */
    for(int i=0;i<2;i++){ const char *k=i?"screen":"image"; lua_getglobal(L,k); lua_setfield(L,-2,k); }
    lua_pop(L,1);
}
