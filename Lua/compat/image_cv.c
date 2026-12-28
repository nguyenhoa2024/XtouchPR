/* Matrices and pixel kernels of image.cv (Lua side: image_cv.lua). Own code after OpenCV's public documentation; tests/cvmat.cpp compares it with the real library.
   Rows are read and written as doubles, so one implementation serves every element type; results are rounded half to even and limited to the type, like cv::saturate_cast. */
#include "compat.h"
#include "ImageObject.h"
#include "Parallel.h"
#include "image_cv_view.h"
#include "ShapeCore.h"
#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#define MAT_MT "cv.mat"
#define PI 3.14159265358979323846
enum { U8, S8, U16, S16, S32, F32, F64, NTYPES };
static const char *const TYPE[NTYPES+1]={"uint8","int8","uint16","int16","int32","float32","float64",NULL};
static const unsigned char SIZE[NTYPES]={1,1,2,2,4,4,8};
#define MAXCH 512                                                            /* as OpenCV */
static size_t used;                                                          /* bytes held by all matrices of the running script */
#define MAT_BUDGET ((size_t)192*1024*1024)
static size_t bytes_of(const Mat *m){ return (size_t)m->rows*(size_t)m->cols*(size_t)m->ch*SIZE[m->type]; }
static void mat_drop(Mat *m){                                                /* the matrix lets go of its pixels; they stay while another one shows them */
    if(!m->data) return; Pixels *p=m->in;
    if(!p){ used-=bytes_of(m); free(m->data); }
    else { if(gaps(m)){ for(Mat **q=&p->copies;*q;q=&(*q)->next) if(*q==m){ *q=m->next; break; } used-=bytes_of(m); free(m->data); } if(!--p->users){ used-=p->size; free(p->data); free(p); } }
    m->data=NULL; m->in=NULL; m->next=NULL;
}
static int mat_gc(lua_State *L){ mat_drop((Mat*)luaL_checkudata(L,1,MAT_MT)); return 0; }
static Mat *mat_new(lua_State *L, int rows, int cols, int ch, int type){
    if(rows<1 || cols<1 || ch<1 || ch>MAXCH || type<0 || type>=NTYPES || (double)rows*cols*ch*SIZE[type]>(double)MAT_BUDGET){ luaL_error(L,"image.cv: invalid matrix size"); return NULL; }
    if(moc_img_stop()){ moc_img_stop_error(L); return NULL; }
    Mat t={rows,cols,ch,type,NULL,NULL,NULL,0,0}; size_t n=bytes_of(&t); if(used+n>MAT_BUDGET) lua_gc(L,LUA_GCCOLLECT,0);
    Mat *m=(Mat*)lua_newuserdatauv(L,sizeof *m,0); *m=t; luaL_setmetatable(L,MAT_MT);
    if(used+n>MAT_BUDGET || !(m->data=(unsigned char*)calloc(1,n))){ luaL_error(L,"image.cv: hết bộ nhớ"); return NULL; }
    used+=n; moc_native_grew(L,n); return m;
}
static Mat *mat_any(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,MAT_MT); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); return m; }
/* A picture without key points gives descriptors without rows: such a matrix can be asked for its size, its elements and sums, and is no input for what reads neighbours. */
static Mat *mat(lua_State *L, int i){ Mat *m=mat_any(L,i); if(m->rows<1 || m->cols<1) luaL_argerror(L,i,"the cv.mat has no elements"); return m; }
/* (matrix, first byte in it, bytes from row to row, rows, columns, channels) -> a matrix that shows the same pixels */
static int k_view(lua_State *L){
    Mat *m=mat(L,1); size_t rel=(size_t)luaL_checkinteger(L,2), step=(size_t)luaL_checkinteger(L,3); Mat t={(int)luaL_checkinteger(L,4),(int)luaL_checkinteger(L,5),(int)luaL_checkinteger(L,6),m->type,NULL,NULL,NULL,0,step};
    if(t.rows<1 || t.cols<1 || t.ch<1 || t.ch>MAXCH || step<line_of(&t) || (double)rel+(double)(t.rows-1)*(double)step+(double)line_of(&t)>(double)(m->in?m->in->size-m->off:bytes_of(m))) return luaL_error(L,"cv.mat: the region is outside the matrix");
    Mat *v=(Mat*)lua_newuserdatauv(L,sizeof *v,0); memset(v,0,sizeof *v); luaL_setmetatable(L,MAT_MT);
    if(!m->in){ Pixels *p=(Pixels*)calloc(1,sizeof *p); if(!p) return luaL_error(L,"image.cv: hết bộ nhớ"); p->users=1; p->size=bytes_of(m); p->data=m->data; m->off=0; m->step=line_of(m); m->in=p; }
    Pixels *p=m->in; t.off=m->off+rel; t.in=p; size_t n=bytes_of(&t);
    if(!gaps(&t)){ t.data=p->data+t.off; *v=t; p->users++; return 1; }
    if(used+n>MAT_BUDGET) lua_gc(L,LUA_GCCOLLECT,0); if(used+n>MAT_BUDGET || !(t.data=(unsigned char*)malloc(n))) return luaL_error(L,"image.cv: hết bộ nhớ");
    *v=t; copy_in(v); v->next=p->copies; p->copies=v; p->users++; used+=n; moc_native_grew(L,n); return 1;
}
static int k_step(lua_State *L){ Mat *m=mat(L,1); lua_pushinteger(L,(lua_Integer)(m->in && m->rows>1?m->step:line_of(m))); return 1; }      /* bytes from row to row of the pixels it shows */
static double *room(lua_State *L, size_t n){ return (double*)lua_newuserdatauv(L,(n?n:1)*sizeof(double),0); }      /* scratch, collected later */
static void check_stop(lua_State *L, int y){ if(!(y&63) && moc_img_stop()) moc_img_stop_error(L); }
/* The same where one row can be a lot of work: `done` adds up the steps since the last look. */
static void toil(lua_State *L, double *done, double steps){ if((*done+=steps)>=3e7){ *done=0; if(moc_img_stop()) moc_img_stop_error(L); } }

static void get_row(const Mat *m, int y, double *o){
    size_t n=(size_t)m->cols*(size_t)m->ch; const unsigned char *p=m->data+(size_t)y*n*SIZE[m->type];
#define GET(T) for(size_t i=0;i<n;i++) o[i]=((const T*)(const void*)p)[i]; break
    switch(m->type){ case U8: GET(uint8_t); case S8: GET(int8_t); case U16: GET(uint16_t); case S16: GET(int16_t); case S32: GET(int32_t); case F32: GET(float); default: GET(double); }
#undef GET
}
static void put_row(Mat *m, int y, const double *v){
    size_t n=(size_t)m->cols*(size_t)m->ch; unsigned char *p=m->data+(size_t)y*n*SIZE[m->type];
#define PUT(T,LO,HI) for(size_t i=0;i<n;i++){ double x=rint(v[i]); ((T*)(void*)p)[i]=(T)(x>=LO?x<=HI?x:HI:x<LO?LO:0); } break
    switch(m->type){ case U8: PUT(uint8_t,0,255); case S8: PUT(int8_t,-128,127); case U16: PUT(uint16_t,0,65535); case S16: PUT(int16_t,-32768,32767); case S32: PUT(int32_t,-2147483648.0,2147483647.0);
        case F32: for(size_t i=0;i<n;i++) ((float*)(void*)p)[i]=(float)v[i]; break; default: memcpy(p,v,n*sizeof(double)); }
#undef PUT
}
/* Weighted pixels of bytes: exactly half a level goes up, as in OpenCV's whole-number arithmetic. */
static void put_row_up(Mat *m, int y, double *v){ if(m->type==U8) for(size_t i=0,n=(size_t)m->cols*(size_t)m->ch;i<n;i++) v[i]=floor(v[i]+0.5); put_row(m,y,v); }
static double get_at(const Mat *m, int y, int x, int c){ size_t i=((size_t)y*(size_t)m->cols+(size_t)x)*(size_t)m->ch+(size_t)c; switch(m->type){ case U8: return m->data[i]; case S8: return ((int8_t*)m->data)[i]; case U16: return ((uint16_t*)(void*)m->data)[i];
    case S16: return ((int16_t*)(void*)m->data)[i]; case S32: return ((int32_t*)(void*)m->data)[i]; case F32: return ((float*)(void*)m->data)[i]; default: return ((double*)(void*)m->data)[i]; } }
static void set_at(Mat *m, int y, int x, int c, double v){ Mat one=*m; one.rows=one.cols=one.ch=1; one.data=m->data+(((size_t)y*(size_t)m->cols+(size_t)x)*(size_t)m->ch+(size_t)c)*SIZE[m->type]; put_row(&one,0,&v); }
static int type_arg(lua_State *L, int i, int def){ if(lua_isnoneornil(L,i)) return def; const char *s=luaL_checkstring(L,i); for(int k=0;k<NTYPES;k++) if(!strcmp(s,TYPE[k])) return k; return luaL_argerror(L,i,"unknown data type"); }
/* list of numbers at index i -> v[0..n-1]; a single number fills all */
static void list_arg(lua_State *L, int i, double *v, int n, double def){
    if(lua_istable(L,i)) for(int k=0;k<n;k++){ lua_rawgeti(L,i,k+1); v[k]=luaL_optnumber(L,-1,def); lua_pop(L,1); }
    else { double d=luaL_optnumber(L,i,def); for(int k=0;k<n;k++) v[k]=lua_isnoneornil(L,i)?def:d; }
}
/* Position outside 0..n-1 by border type: "constant" -> -1. */
enum { CONSTANT, REPLICATE, REFLECT, REFLECT101, WRAP };
static int border_arg(lua_State *L, int i, int def){ static const char *const B[]={"constant","replicate","reflect","reflect101","wrap","default",NULL}; int b=lua_isnoneornil(L,i)?5:luaL_checkoption(L,i,NULL,B); return b==5?def:b; }
static int border(int p, int n, int b){
    if(p>=0 && p<n) return p;
    if(b==CONSTANT) return -1;
    if(b==REPLICATE || n==1) return p<0?0:n-1;
    if(b==WRAP){ p%=n; return p<0?p+n:p; }
    int d=b==REFLECT101, t=2*(n-d); p%=t; if(p<0) p+=t;                        /* there and back; not step by step: a far place would take for ever */
    return p<n?p:t-1+d-p;
}

/* ---------- making and reading ---------- */
static int k_new(lua_State *L){ mat_new(L,(int)luaL_checkinteger(L,1),(int)luaL_checkinteger(L,2),(int)luaL_optinteger(L,3,1),type_arg(L,4,U8)); return 1; }
static int k_info(lua_State *L){ Mat *m=mat_any(L,1); lua_pushinteger(L,m->rows); lua_pushinteger(L,m->cols); lua_pushinteger(L,m->ch); lua_pushstring(L,TYPE[m->type]); return 4; }
static int k_get(lua_State *L){ Mat *m=mat_any(L,1); lua_Integer y=luaL_checkinteger(L,2), x=luaL_checkinteger(L,3), c=luaL_optinteger(L,4,0); if(y<0 || x<0 || c<0 || y>=m->rows || x>=m->cols || c>=m->ch) return 0; double v=get_at(m,(int)y,(int)x,(int)c); if(m->type<F32) lua_pushinteger(L,(lua_Integer)v); else lua_pushnumber(L,v); return 1; }
static int k_set(lua_State *L){ Mat *m=mat_any(L,1); lua_Integer y=luaL_checkinteger(L,2), x=luaL_checkinteger(L,3), c=luaL_checkinteger(L,4); if(y<0 || x<0 || c<0 || y>=m->rows || x>=m->cols || c>=m->ch) return luaL_error(L,"cv.mat: index out of range"); set_at(m,(int)y,(int)x,(int)c,luaL_checknumber(L,5)); wrote(m,(((size_t)y*(size_t)m->cols+(size_t)x)*(size_t)m->ch+(size_t)c)*SIZE[m->type],SIZE[m->type]); return 0; }
typedef struct { const unsigned char *p; unsigned char *d; size_t n; } Swapped;
static void swapped_part(void *what, size_t part){                           /* 65536 pixels: red and blue change places */
    const Swapped *k=(const Swapped*)what; const size_t at=part<<16, n=k->n-at<65536?k->n-at:65536; const unsigned char *restrict p=k->p+4*at; unsigned char *restrict d=k->d+4*at;
    for(size_t i=0;i<n;i++){ uint32_t v; memcpy(&v,p+4*i,4); v=(v&0xff00ff00u)|(v>>16&0xffu)|(v&0xffu)<<16; memcpy(d+4*i,&v,4); }
}
static int k_from_image(lua_State *L){ Img *im=moc_img_live(L,1); if(im->w<1 || im->h<1) return luaL_error(L,"image.cv: empty image"); Mat *m=mat_new(L,im->h,im->w,4,U8); im=moc_img_live(L,1); const unsigned char *p=moc_img_multiplied(L,im); unsigned char *d=m->data; Swapped k={p,d,(size_t)im->w*(size_t)im->h}; moc_parallel((k.n+65535)>>16,&k,swapped_part); lua_pushvalue(L,-2); return 1; }      /* blue, green, red, alpha, as in the original */
/* (function) -> a C function that calls it: the caller stays on the stack in tail calls too, so messages name the line and the name used by the script. */
static int entered(lua_State *L){ lua_pushvalue(L,lua_upvalueindex(1)); lua_insert(L,1); lua_call(L,lua_gettop(L)-1,LUA_MULTRET); return lua_gettop(L); }
static int k_entry(lua_State *L){ luaL_checktype(L,1,LUA_TFUNCTION); lua_settop(L,1); lua_pushcclosure(L,entered,1); return 1; }
/* (a, b): a takes over size, type and values of b; b is empty afterwards */
static int k_assign(lua_State *L){ Mat *a=mat_any(L,1), *b=mat_any(L,2); if(a!=b){                /* a becomes b, which is a result nobody else has */
    if(a->in && a->rows==b->rows && a->cols==b->cols && a->ch==b->ch && a->type==b->type){ memcpy(a->data,b->data,bytes_of(a)); wrote(a,0,0); }
    else if(b->in) return luaL_error(L,"cv.mat: the result is shared"); else { mat_drop(a); *a=*b; b->data=NULL; } } lua_settop(L,1); return 1; }
static int k_to_image(lua_State *L){                                        /* 1 channel -> gray, 3: blue green red, 4: alpha is not taken over, the picture is opaque. Whole numbers: amount, limited to 255; fractions: smallest value 0, largest 255 */
    Mat *m=mat(L,1); if(m->ch!=1 && m->ch!=3 && m->ch!=4) return luaL_error(L,"image.cv.to_image: 1, 3 or 4 channels expected, got %d",m->ch);
    unsigned char *d=moc_img_create(L,m->cols,m->rows); if(!d) return luaL_error(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); int at=lua_gettop(L); m=mat(L,1);
    size_t n=(size_t)m->cols*(size_t)m->ch; double *v=room(L,n), lo=INFINITY, hi=-INFINITY; Mat b={1,m->cols,m->ch,U8,NULL}; unsigned char *line=(unsigned char*)lua_newuserdatauv(L,n,0); b.data=line;
    if(m->type>=F32){ for(int y=0;y<m->rows;y++){ get_row(m,y,v); for(size_t i=0;i<n;i++){ if(v[i]<lo) lo=v[i]; if(v[i]>hi) hi=v[i]; } } }
    double k=hi>lo?255*(1./(hi-lo)):0; float fk=(float)k, fb=(float)(0-lo*k);
    for(int y=0;y<m->rows;y++){ const unsigned char *s=m->data+(size_t)y*n; if(m->type!=U8){ get_row(m,y,v); for(size_t i=0;i<n;i++) v[i]=m->type>=F32?fmaf((float)v[i],fk,fb):v[i]; put_row(&b,0,v); s=line; }
        for(int x=0;x<m->cols;x++,s+=m->ch,d+=4){ if(m->ch==1) d[0]=d[1]=d[2]=s[0]; else { d[0]=s[2]; d[1]=s[1]; d[2]=s[0]; } d[3]=255; } }
    lua_settop(L,at); Img *im=(Img*)lua_touserdata(L,at); if(m->ch==4) moc_img_unmultiply(im->rgba,im->w,im->h); return 1;
}
static int k_convert(lua_State *L){ Mat *m=mat(L,1); int t=type_arg(L,2,m->type); double a=luaL_optnumber(L,3,1), b=luaL_optnumber(L,4,0); int mag=lua_toboolean(L,5); Mat *o=mat_new(L,m->rows,m->cols,m->ch,t); int narrow=t!=F64 && !((t==S32 || t==F32) && (m->type==S32 || m->type==F64)); size_t n=(size_t)m->cols*(size_t)m->ch; double *v=room(L,n);
    for(int y=0;y<m->rows;y++){ get_row(m,y,v); if(a!=1 || b!=0 || mag) for(size_t i=0;i<n;i++){ v[i]=narrow?fmaf((float)v[i],(float)a,(float)b):v[i]*a+b; if(mag) v[i]=fabs(v[i]); } put_row(o,y,v); } lua_pop(L,1); return 1; }
static int k_table(lua_State *L){                                           /* all values, row by row, in one list */
    Mat *m=mat_any(L,1); size_t n=(size_t)m->cols*(size_t)m->ch; if(n*(size_t)m->rows>4000000) return luaL_error(L,"cv.mat: too many values for a table"); lua_createtable(L,(int)(n*(size_t)m->rows),0); int t=lua_gettop(L); double *v=room(L,n); lua_Integer k=0;
    for(int y=0;y<m->rows;y++){ check_stop(L,y); get_row(m,y,v); for(size_t i=0;i<n;i++){ if(m->type<F32) lua_pushinteger(L,(lua_Integer)v[i]); else lua_pushnumber(L,v[i]); lua_rawseti(L,t,++k); } }
    lua_settop(L,t); return 1; }
static int k_fill(lua_State *L){                                            /* (mat, value or list[, mask]) */
    Mat *m=mat_any(L,1), *k=lua_isnoneornil(L,3)?NULL:mat_any(L,3); double c[MAXCH]; list_arg(L,2,c,m->ch,0); if(k && (k->rows!=m->rows || k->cols!=m->cols)) return luaL_error(L,"image.cv: the mask must have the size of the matrix");
    size_t n=(size_t)m->cols; double *v=room(L,n*(size_t)m->ch), *w=room(L,n*(size_t)(k?k->ch:1));
    for(int y=0;y<m->rows;y++){ if(k){ get_row(m,y,v); get_row(k,y,w); } for(size_t x=0;x<n;x++) if(!k || w[x*(size_t)k->ch]!=0) for(int z=0;z<m->ch;z++) v[x*(size_t)m->ch+(size_t)z]=c[z]; put_row(m,y,v); }
    wrote(m,0,0); lua_settop(L,1); return 1; }

/* ---------- element by element ---------- */
/* (op, a, b or number or list, x, y, z, mask, type) */
/* Angle in degrees, 0 to 360, by the polynomial that OpenCV uses (off by up to 0.3 degrees). */
static double angle_of(float y, float x){
    float ax=fabsf(x), ay=fabsf(y), k=(float)(180/PI), c=fminf(ax,ay)/(fmaxf(ax,ay)+(float)DBL_EPSILON), q=c*c, a=(((-0.04432655554792128f*k*q+0.1555786518463281f*k)*q-0.3258083974640975f*k)*q+0.9997878412794807f*k)*c;
    a=ay>ax?90-a:a; a=x<0?180-a:a; return y<0?360-a:a;
}
static int k_arith(lua_State *L){
    static const char *const OP[]={"add","sub","mul","div","absdiff","weighted","and","or","xor","not","eq","gt","ge","lt","le","ne","min","max","magnitude","phase","cos","sin","rsub",NULL};
    int op=luaL_checkoption(L,1,NULL,OP); Mat *a=mat(L,2), *b=lua_isuserdata(L,3)?mat(L,3):NULL, *k=lua_isnoneornil(L,7)?NULL:mat(L,7); double p=luaL_optnumber(L,4,1), q=luaL_optnumber(L,5,1), g=luaL_optnumber(L,6,0), c[MAXCH]; if(!b) list_arg(L,3,c,a->ch,0);
    if(b && (b->rows!=a->rows || b->cols!=a->cols || (b->ch!=a->ch && b->ch!=1))) return luaL_error(L,"image.cv: the matrices must have the same size and number of channels");
    if(k && (k->rows!=a->rows || k->cols!=a->cols)) return luaL_error(L,"image.cv: the mask must have the size of the matrix");
    int bits=op>=6 && op<=9, cmp=op>=10 && op<=15, real=op>=18 && op<=21; if(bits && a->type>=F32) return luaL_error(L,"image.cv: whole numbers expected");
    Mat *o=mat_new(L,a->rows,a->cols,a->ch,type_arg(L,8,cmp?U8:real && a->type!=F64?F32:a->type)); size_t n=(size_t)a->cols*(size_t)a->ch; double *u=room(L,n), *v=room(L,n), *m=room(L,(size_t)a->cols*(size_t)(k?k->ch:1));
    for(size_t i=0;i<n && !b;i++) v[i]=c[i%(size_t)a->ch];
    for(int y=0;y<a->rows;y++){
        check_stop(L,y); get_row(a,y,u); if(b){ get_row(b,y,v); if(b->ch!=a->ch) for(size_t x=(size_t)a->cols;x-->0;) for(int z=0;z<a->ch;z++) v[x*(size_t)a->ch+(size_t)z]=v[x]; }
        if(k) get_row(k,y,m);
#define EACH(E) for(size_t i=0;i<n;i++){ double A=u[i], B=v[i]; u[i]=(E); } break
#define BITS(E) for(size_t i=0;i<n;i++){ int64_t A=(int64_t)u[i], B=(int64_t)v[i]; int64_t r=(E); (void)B; if(a->type==U8) r&=255; if(a->type==U16) r&=65535; u[i]=(double)r; } break
        switch(op){
        case 0: EACH(A+B); case 1: EACH(A-B); case 2: EACH(A*B*p); case 3: EACH(B!=0?A*p/B:0);                 /* nothing over 0 is 0 for every kind of number, as in OpenCV 3.4 (seen in the original for float32 and float64) */ case 4: EACH(fabs(A-B)); case 5: EACH(o->type==U8?(double)fmaf((float)A,(float)p,fmaf((float)B,(float)q,(float)g)):A*p+B*q+g);
        case 6: BITS(A&B); case 7: BITS(A|B); case 8: BITS(A^B); case 9: BITS(~A);
        case 10: EACH(A==B?255:0); case 11: EACH(A>B?255:0); case 12: EACH(A>=B?255:0); case 13: EACH(A<B?255:0); case 14: EACH(A<=B?255:0); case 15: EACH(A!=B?255:0);
        case 16: EACH(A<B?A:B); case 17: EACH(A>B?A:B); case 18: EACH(sqrt(A*A+B*B)); case 19: EACH(angle_of((float)B,(float)A)*p); case 20: EACH(A*cos(B*p)); case 21: EACH(A*sin(B*p)); default: EACH(B-A);
        }
#undef EACH
#undef BITS
        if(k) for(size_t x=0;x<(size_t)a->cols;x++) if(m[x*(size_t)k->ch]==0) for(int z=0;z<a->ch;z++) u[x*(size_t)a->ch+(size_t)z]=0;
        put_row(o,y,u);
    }
    lua_pop(L,3); return 1;
}
static int k_range(lua_State *L){ Mat *m=mat(L,1); double lo[MAXCH], hi[MAXCH]; list_arg(L,2,lo,m->ch,-DBL_MAX); list_arg(L,3,hi,m->ch,DBL_MAX); Mat *o=mat_new(L,m->rows,m->cols,1,U8); double *v=room(L,(size_t)m->cols*(size_t)m->ch), *r=room(L,(size_t)m->cols);
    for(int y=0;y<m->rows;y++){ check_stop(L,y); get_row(m,y,v); for(int x=0;x<m->cols;x++){ int in=1; for(int c=0;c<m->ch;c++){ double a=v[x*m->ch+c]; if(!(a>=lo[c] && a<=hi[c])) in=0; } r[x]=in?255:0; } put_row(o,y,r); } lua_pop(L,2); return 1; }
static void histogram(const Mat *m, size_t h[256]){ memset(h,0,256*sizeof *h); size_t n=bytes_of(m); for(size_t i=0;i<n;i++) h[m->data[i]]++; }
static int k_threshold(lua_State *L){                                       /* (mat, thresh, max, type[, "otsu" | "triangle"]) -> mat, threshold used */
    static const char *const T[]={"binary","binary_inv","trunc","tozero","tozero_inv",NULL}; Mat *m=mat(L,1); double t=luaL_checknumber(L,2), top=luaL_checknumber(L,3); int k=luaL_checkoption(L,4,"binary",T); const char *how=luaL_optstring(L,5,"");
    if(*how){
        if(m->type!=U8 || m->ch!=1) return luaL_error(L,"image.cv.threshold: one uint8 channel expected for an automatic threshold");
        size_t h[256]; histogram(m,h); size_t n=bytes_of(m);
        if(*how=='o'){ double mu=0, mu1=0, q1=0, best=0, scale=1.0/(double)n; int at=0; for(int i=0;i<256;i++) mu+=i*(double)h[i]; mu*=scale;
            for(int i=0;i<256;i++){ double p=(double)h[i]*scale; mu1*=q1; q1+=p; double q2=1-q1; if(fmin(q1,q2)<FLT_EPSILON || fmax(q1,q2)>1-FLT_EPSILON) continue; mu1=(mu1+i*p)/q1; double mu2=(mu-q1*mu1)/q2, s=q1*q2*(mu1-mu2)*(mu1-mu2); if(s>best){ best=s; at=i; } }
            t=at;
        } else {
            int l=0, r=255, peak=0, flip=0; while(l<255 && !h[l]) l++; if(l>0) l--; while(r>0 && !h[r]) r--; if(r<255) r++; size_t most=0; for(int i=0;i<256;i++) if(h[i]>most){ most=h[i]; peak=i; }
            if(peak-l<r-peak){ flip=1; for(int i=0,j=255;i<j;i++,j--){ size_t z=h[i]; h[i]=h[j]; h[j]=z; } l=255-r; peak=255-peak; }
            double a=(double)most, b=l-peak, far=0; int at=l; for(int i=l+1;i<=peak;i++){ double d=a*i+b*(double)h[i]; if(d>far){ far=d; at=i; } } at--; t=flip?255-at:at;
        }
    }
    if(m->type<F32) t=floor(t);
    Mat *o=mat_new(L,m->rows,m->cols,m->ch,m->type); size_t n=(size_t)m->cols*(size_t)m->ch; double *v=room(L,n);
    for(int y=0;y<m->rows;y++){ get_row(m,y,v); for(size_t i=0;i<n;i++){ int up=v[i]>t; v[i]=k==0?(up?top:0):k==1?(up?0:top):k==2?(up?t:v[i]):k==3?(up?v[i]:0):up?0:v[i]; } put_row(o,y,v); }
    lua_pop(L,1); lua_pushnumber(L,t); return 2;
}

/* ---------- neighbourhoods ---------- */
/* (src, horizontal kernel, vertical kernel, type of the result, border, scale, offset): separable correlation */
static int k_filter(lua_State *L){
    Mat *m=mat(L,1); luaL_checktype(L,2,LUA_TTABLE); luaL_checktype(L,3,LUA_TTABLE); int nx=(int)lua_rawlen(L,2), ny=(int)lua_rawlen(L,3), type=type_arg(L,4,m->type), b=border_arg(L,5,REFLECT101); double scale=luaL_optnumber(L,6,1), add=luaL_optnumber(L,7,0);
    if(nx<1 || ny<1 || nx>4097 || ny>4097) return luaL_error(L,"image.cv: invalid kernel size");
    Mat *o=mat_new(L,m->rows,m->cols,m->ch,type); int ch=m->ch, w=m->cols; size_t n=(size_t)w*(size_t)ch; double *kx=room(L,(size_t)nx), *ky=room(L,(size_t)ny), *row=room(L,n), *ring=room(L,n*(size_t)ny), *out=room(L,n), *zero=room(L,n);
    for(int i=0;i<nx;i++){ lua_rawgeti(L,2,i+1); kx[i]=lua_tonumber(L,-1); lua_pop(L,1); } for(int i=0;i<ny;i++){ lua_rawgeti(L,3,i+1); ky[i]=lua_tonumber(L,-1); lua_pop(L,1); }
    memset(zero,0,n*sizeof(double)); int ax=nx/2, ay=ny/2; int *have=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)ny,0); for(int i=0;i<ny;i++) have[i]=-1; int *at=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)(w+nx),0); for(int i=0;i<w+nx;i++) at[i]=border(i-ax,w,b); double done=0;
    for(int y=0;y<m->rows;y++){
        check_stop(L,y); memset(out,0,n*sizeof(double));
        for(int k=0;k<ny;k++){
            int s=border(y+k-ay,m->rows,b); if(s<0 || ky[k]==0) continue; toil(L,&done,(double)n);
            double *r=ring+(size_t)(s%ny)*n; if(have[s%ny]!=s){                /* rows are filtered once; `ny` neighbours never share a slot except by reflection, which the check covers */
                get_row(m,s,row); have[s%ny]=s; for(int x=0;x<w;x++){ if(!(x&63)) toil(L,&done,64.0*nx*ch); for(int c=0;c<ch;c++){ double t=0; for(int i=0;i<nx;i++){ int p=x+i>=ax && x+i-ax<w?x+i-ax:at[x+i]; if(p>=0) t+=kx[i]*row[p*ch+c]; } r[x*ch+c]=t; } } }
            double f=ky[k]; for(size_t i=0;i<n;i++) out[i]+=f*r[i];
        }
        if(scale!=1 || add!=0) for(size_t i=0;i<n;i++) out[i]=out[i]*scale+add;
        put_row(o,y,out);
    }
    lua_pushvalue(L,-9); return 1;
}
static int k_adaptive(lua_State *L){                                        /* (src, mean, max, inverted, C) */
    Mat *m=mat(L,1), *g=mat(L,2); double top=luaL_checknumber(L,3), c=luaL_checknumber(L,5); int inv=lua_toboolean(L,4); Mat *o=mat_new(L,m->rows,m->cols,1,U8); size_t n=(size_t)m->cols; double *a=room(L,n), *b=room(L,n); c=inv?floor(c):ceil(c);
    for(int y=0;y<m->rows;y++){ get_row(m,y,a); get_row(g,y,b); for(size_t x=0;x<n;x++) a[x]=(a[x]-b[x]>-c)!=inv?top:0; put_row(o,y,a); } lua_pop(L,2); return 1; }
static int by_value(const void *a, const void *b){ double x=*(const double*)a, y=*(const double*)b; return (x>y)-(x<y); }
static int k_median(lua_State *L){
    Mat *m=mat(L,1); int k=(int)luaL_checkinteger(L,2), r=k/2, ch=m->ch, w=m->cols, h=m->rows; if(k<1 || !(k&1) || k>255) return luaL_error(L,"image.cv.median_blur: the size must be odd"); Mat *o=mat_new(L,h,w,ch,m->type); double done=0;
    if(m->type==U8){
        for(int c=0;c<ch;c++) for(int y=0;y<h;y++){                          /* sliding histogram */
            check_stop(L,y); int hist[256]={0}, need=k*k/2, below=0, at=0;
            for(int v=-r;v<=r;v++) for(int u=-r;u<=r;u++) hist[m->data[((size_t)border(y+v,h,REPLICATE)*(size_t)w+(size_t)border(u,w,REPLICATE))*(size_t)ch+(size_t)c]]++;
            for(int x=0;x<w;x++){
                if(!(x&1023)) toil(L,&done,4096.0*k);
                if(x) for(int v=-r;v<=r;v++){ const unsigned char *p=m->data+(size_t)border(y+v,h,REPLICATE)*(size_t)w*(size_t)ch+c; int out=p[border(x-1-r,w,REPLICATE)*ch], in=p[border(x+r,w,REPLICATE)*ch]; hist[out]--; if(out<at) below--; hist[in]++; if(in<at) below++; }
                while(below>need) below-=hist[--at];
                while(below+hist[at]<=need) below+=hist[at++];
                o->data[((size_t)y*(size_t)w+(size_t)x)*(size_t)ch+(size_t)c]=(unsigned char)at;
            } }
        return 1;
    }
    double *v=room(L,(size_t)k*(size_t)k); for(int y=0;y<h;y++){ check_stop(L,y); for(int x=0;x<w;x++) for(int c=0;c<ch;c++){ int n=0; toil(L,&done,32.0*k*k); for(int i=-r;i<=r;i++) for(int j=-r;j<=r;j++) v[n++]=get_at(m,border(y+i,h,REPLICATE),border(x+j,w,REPLICATE),c); qsort(v,(size_t)n,sizeof *v,by_value); set_at(o,y,x,c,v[n/2]); } }
    lua_pop(L,1); return 1;
}
static int k_bilateral(lua_State *L){                                       /* (src, diameter, sigma colour, sigma space, border) */
    Mat *m=mat(L,1); if(m->ch>4) return luaL_error(L,"image.cv.bilateral_filter: 1 to 4 channels expected"); int d=(int)luaL_checkinteger(L,2), b=border_arg(L,5,REFLECT101), ch=m->ch, w=m->cols, h=m->rows; double sc=luaL_checknumber(L,3), ss=luaL_checknumber(L,4); if(sc<=0) sc=1; if(ss<=0) ss=1; int r=d<=0?(int)rint(ss*1.5):d/2; if(r<1) r=1; if(r>64) return luaL_error(L,"image.cv.bilateral_filter: the diameter is too large");
    Mat *o=mat_new(L,h,w,ch,m->type); double gc=-0.5/(sc*sc), gs=-0.5/(ss*ss), *rows=room(L,(size_t)(2*r+1)*(size_t)w*(size_t)ch), *out=room(L,(size_t)w*(size_t)ch), *sw=room(L,(size_t)(2*r+1)*(size_t)(2*r+1)); size_t n=(size_t)w*(size_t)ch;
    for(int v=-r;v<=r;v++) for(int u=-r;u<=r;u++) sw[(v+r)*(2*r+1)+u+r]=u*u+v*v<=r*r?exp((u*u+v*v)*gs):0;
    double done=0;
    for(int y=0;y<h;y++){ check_stop(L,y*8); for(int v=-r;v<=r;v++){ int s=border(y+v,h,b); if(s>=0) get_row(m,s,rows+(size_t)(v+r)*n); else memset(rows+(size_t)(v+r)*n,0,n*sizeof(double)); }
        const double *mid=rows+(size_t)r*n;
        for(int x=0;x<w;x++){ toil(L,&done,16.0*(2*r+1)*(2*r+1)); double sum[64]={0}, all=0; for(int v=-r;v<=r;v++) for(int u=-r;u<=r;u++){ double f=sw[(v+r)*(2*r+1)+u+r]; if(f==0) continue; int s=border(x+u,w,b); const double *p=s<0?NULL:rows+(size_t)(v+r)*n+(size_t)(s*ch); double e=0; for(int c=0;c<ch;c++) e+=fabs((p?p[c]:0)-mid[x*ch+c]); f*=exp(e*e*gc); all+=f; for(int c=0;c<ch;c++) sum[c]+=f*(p?p[c]:0); }
            for(int c=0;c<ch;c++) out[x*ch+c]=sum[c]/all; }
        put_row(o,y,out); }
    lua_pop(L,3); return 1;
}
static int k_morph(lua_State *L){                                           /* (src, kernel mat, grow, times): pixels outside count as not there */
    Mat *m=mat(L,1), *e=mat(L,2); int grow=lua_toboolean(L,3), times=(int)luaL_optinteger(L,4,1), kw=e->cols, kh=e->rows, w=m->cols, h=m->rows, ch=m->ch; if(times<0 || times>1000) return luaL_error(L,"image.cv: invalid number of iterations");
    int *pts=(int*)lua_newuserdatauv(L,sizeof(int)*3*(size_t)kh*(size_t)(kw/2+1),0), np=0;        /* the runs of ones in the rows of the kernel */
    for(int y=0;y<kh;y++) for(int x=0;x<kw;){ if(get_at(e,y,x,0)==0){ x++; continue; } int a=x; while(x<kw && get_at(e,y,x,0)!=0) x++; pts[3*np]=y-kh/2; pts[3*np+1]=a-kw/2; pts[3*np+2]=x-1-kw/2; np++; }
    if(!np){ pts[0]=-(kh/2); pts[1]=pts[2]=-(kw/2); np=1; }                     /* no ones at all: the library takes the first corner */
    lua_pushvalue(L,1); size_t n=(size_t)w*(size_t)ch; double *row=room(L,n), *out=room(L,n); int src=lua_gettop(L)-2; const double top=m->type==F32?(double)FLT_MAX:DBL_MAX, worst=grow?-top:top; double done=0;
    for(int k=0;k<times;k++){
        Mat *a=mat(L,src), *o=mat_new(L,h,w,ch,m->type);
        for(int y=0;y<h;y++){
            check_stop(L,y*4); for(size_t i=0;i<n;i++) out[i]=worst;
            for(int q=0;q<np;q++){ int s=y+pts[3*q]; if(s<0 || s>=h) continue; int l=pts[3*q+1], t=pts[3*q+2];      /* the library does not turn the kernel round for dilate */ get_row(a,s,row);
                for(int x=0;x<w;x++){ if(!(x&63)) toil(L,&done,64.0*(t-l+1)*ch); int from=x+l<0?0:x+l, to=x+t>=w?w-1:x+t; for(int c=0;c<ch;c++){ double v=out[x*ch+c]; for(int u=from;u<=to;u++){ double z=row[u*ch+c]; if(grow?z>v:z<v) v=z; } out[x*ch+c]=v; } } }
            put_row(o,y,out);
        }
        lua_replace(L,src);
    }
    if(!times){ Mat *o=mat_new(L,h,w,ch,m->type); memcpy(o->data,m->data,bytes_of(m)); return 1; }
    lua_pushvalue(L,src); return 1;
}
static int k_canny(lua_State *L){ Mat *m=mat(L,1); double lo=luaL_checknumber(L,2), hi=luaL_checknumber(L,3); int a=(int)luaL_optinteger(L,4,3); if(m->type!=U8 || m->ch!=1) return luaL_error(L,"image.cv.canny: one uint8 channel expected"); if(lo>hi){ double t=lo; lo=hi; hi=t; }
    Mat *o=mat_new(L,m->rows,m->cols,1,U8); int rc=shp_canny(m->data,m->cols,m->rows,lo,hi,a,moc_img_stop,o->data); if(rc==2) return moc_img_stop_error(L); if(rc) return luaL_error(L,"image.cv.canny: the aperture must be 3, 5 or 7"); return 1; }
static int k_lut(lua_State *L){ Mat *m=mat(L,1); if(m->type!=U8) return luaL_error(L,"image.cv: uint8 expected"); unsigned char t[256]; luaL_checktype(L,2,LUA_TTABLE); for(int i=0;i<256;i++){ lua_rawgeti(L,2,i+1); double v=lua_tonumber(L,-1); t[i]=(unsigned char)(v<0?0:v>255?255:rint(v)); lua_pop(L,1); }
    Mat *o=mat_new(L,m->rows,m->cols,m->ch,U8); size_t n=bytes_of(m); for(size_t i=0;i<n;i++) o->data[i]=t[m->data[i]]; return 1; }
static int k_clahe(lua_State *L){                                           /* (src, clip limit, tiles across, tiles down) */
    Mat *m=mat(L,1); double clip=luaL_optnumber(L,2,40); int tx=(int)luaL_optinteger(L,3,8), ty=(int)luaL_optinteger(L,4,8); if(m->type!=U8 || m->ch!=1) return luaL_error(L,"image.cv.clahe: one uint8 channel expected"); if(tx<1 || ty<1 || tx>256 || ty>256) return luaL_error(L,"image.cv.clahe: invalid tile grid");
    int W=m->cols, H=m->rows, w=(W+tx-1)/tx, h=(H+ty-1)/ty; if(W%tx==0 && H%ty==0){ w=W/tx; h=H/ty; } else { w=(W+tx-W%tx)/tx; h=(H+ty-H%ty)/ty; }
    int area=w*h, limit=0; if(clip>0){ limit=(int)(clip*area/256); if(limit<1) limit=1; } unsigned char *lut=(unsigned char*)lua_newuserdatauv(L,(size_t)tx*(size_t)ty*256,0); const float scale=255.f/(float)area;
    for(int j=0;j<ty;j++) for(int i=0;i<tx;i++){
        int hist[256]={0}; for(int y=j*h;y<(j+1)*h;y++) for(int x=i*w;x<(i+1)*w;x++) hist[m->data[(size_t)border(y,H,REFLECT101)*(size_t)W+(size_t)border(x,W,REFLECT101)]]++;
        if(limit>0){ int cut=0; for(int k=0;k<256;k++) if(hist[k]>limit){ cut+=hist[k]-limit; hist[k]=limit; } int each=cut/256, rest=cut-each*256; for(int k=0;k<256;k++) hist[k]+=each; if(rest){ int step=256/rest; if(step<1) step=1; for(int k=0;k<256 && rest>0;k+=step,rest--) hist[k]++; } }
        int sum=0; unsigned char *t=lut+(size_t)(j*tx+i)*256; for(int k=0;k<256;k++){ sum+=hist[k]; double v=rint((double)((float)sum*scale)); t[k]=(unsigned char)(v>255?255:v); }
    }
    Mat *o=mat_new(L,H,W,1,U8); const float iw=1.f/(float)w, ih=1.f/(float)h;
    for(int y=0;y<H;y++){ check_stop(L,y); float fy=(float)y*ih-0.5f; int y1=(int)floorf(fy), y2=y1+1; float ya=fy-(float)y1; if(y1<0) y1=0; if(y2>ty-1) y2=ty-1;
        for(int x=0;x<W;x++){ float fx=(float)x*iw-0.5f; int x1=(int)floorf(fx), x2=x1+1; float xa=fx-(float)x1; if(x1<0) x1=0; if(x2>tx-1) x2=tx-1; int v=m->data[(size_t)y*(size_t)W+(size_t)x];
            float r=((float)lut[(size_t)(y1*tx+x1)*256+(size_t)v]*(1-xa)+(float)lut[(size_t)(y1*tx+x2)*256+(size_t)v]*xa)*(1-ya)+((float)lut[(size_t)(y2*tx+x1)*256+(size_t)v]*(1-xa)+(float)lut[(size_t)(y2*tx+x2)*256+(size_t)v]*xa)*ya; double z=rint((double)r); o->data[(size_t)y*(size_t)W+(size_t)x]=(unsigned char)(z>255?255:z); } }
    return 1;
}
/* exact Euclidean distance to the nearest zero (lower envelope of parabolas), or the city block / chessboard one */
static int k_distance(lua_State *L){
    static const char *const T[]={"l2","l1","c","l2_3","l2_5",NULL}; Mat *m=mat(L,1); int t=luaL_checkoption(L,2,"l2",T), w=m->cols, h=m->rows; Mat *o=mat_new(L,h,w,1,F32); double *d=room(L,(size_t)w*(size_t)h), *row=room(L,(size_t)w*(size_t)m->ch); const double far=1e12;
    for(int y=0;y<h;y++){ get_row(m,y,row); for(int x=0;x<w;x++) d[(size_t)y*(size_t)w+(size_t)x]=row[x*m->ch]==0?0:far; }
    if(t==3){ const double A=0.955, B=1.3693; for(int pass=0;pass<2;pass++) for(int i=0;i<h;i++) for(int j=0;j<w;j++){                 /* 3 x 3 mask, OpenCV's approximation of the distance */
        int y=pass?h-1-i:i, x=pass?w-1-j:j, s=pass?1:-1; double *q=d+(size_t)y*(size_t)w+x, v=*q; int up=y+s>=0 && y+s<h, l=x>0, r=x<w-1; if(up){ v=fmin(v,q[s*w]+A); if(l) v=fmin(v,q[s*w-1]+B); if(r) v=fmin(v,q[s*w+1]+B); } if(pass?r:l) v=fmin(v,q[s]+A); *q=v; } }
    else if(t==4){ static const struct { signed char x, y; float d; } N[]={{-1,-2,2.1969f},{1,-2,2.1969f},{-2,-1,2.1969f},{-1,-1,1.4f},{0,-1,1.0f},{1,-1,1.4f},{2,-1,2.1969f},{-1,0,1.0f}}; for(int pass=0;pass<2;pass++) for(int i=0;i<h;i++) for(int j=0;j<w;j++){      /* 5 x 5 mask */
        int y=pass?h-1-i:i, x=pass?w-1-j:j, s=pass?-1:1; double *q=d+(size_t)y*(size_t)w+x, v=*q; for(int k=0;k<8;k++){ int X=x+s*N[k].x, Y=y+s*N[k].y; if(X>=0 && Y>=0 && X<w && Y<h) v=fmin(v,d[(size_t)Y*(size_t)w+(size_t)X]+N[k].d); } *q=v; } }
    else if(t){ for(int pass=0;pass<2;pass++) for(int i=0;i<h;i++) for(int j=0;j<w;j++){ int y=pass?h-1-i:i, x=pass?w-1-j:j, s=pass?1:-1; double *q=d+(size_t)y*(size_t)w+x, v=*q; int up=y+s>=0 && y+s<h, si=x+s>=0 && x+s<w; if(up) v=fmin(v,q[s*w]+1); if(si) v=fmin(v,q[s]+1); if(t==2){ if(up && si) v=fmin(v,q[s*w+s]+1); if(up && x-s>=0 && x-s<w) v=fmin(v,q[s*w-s]+1); } *q=v; } }
    else { int most=w>h?w:h; double *f=room(L,(size_t)most), *z=room(L,(size_t)most+1), *g=room(L,(size_t)most); int *v=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)most,0);
        for(int pass=0;pass<2;pass++){ int lines=pass?h:w, n=pass?w:h; for(int i=0;i<lines;i++){ check_stop(L,i); double *p=pass?d+(size_t)i*(size_t)w:d+i; int step=pass?1:w; for(int k=0;k<n;k++) f[k]=p[(size_t)k*(size_t)step];
            int k=0; v[0]=0; z[0]=-far*far; z[1]=far*far; for(int q=1;q<n;q++){ double s; for(;;){ s=((f[q]+(double)q*q)-(f[v[k]]+(double)v[k]*v[k]))/(2.0*(q-v[k])); if(s>z[k] || !k) break; k--; } if(s<=z[k]) { v[0]=q; z[1]=far*far; k=0; continue; } k++; v[k]=q; z[k]=s; z[k+1]=far*far; }
            for(int q=0,c=0;q<n;q++){ while(z[c+1]<q) c++; g[q]=(double)(q-v[c])*(q-v[c])+f[v[c]]; } for(int q=0;q<n;q++) p[(size_t)q*(size_t)step]=g[q]; } } }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ double q=d[(size_t)y*(size_t)w+(size_t)x]; ((float*)(void*)o->data)[(size_t)y*(size_t)w+(size_t)x]=(float)(t?q:sqrt(q)); }
    lua_pushvalue(L,3); return 1;
}

/* ---------- size, place, channels ---------- */
extern int moc_resize_area(const unsigned char *src, int sw, int sh, unsigned char *dst, int dw, int dh, int ch);      /* image.c */
/* Value at (x, y) of the source, interpolated; what lies outside follows the border rule. */
static void sample(const Mat *m, double x, double y, int how, int b, const double *fill, double *o){
    int ch=m->ch; if(!(fabs(x)<1e8 && fabs(y)<1e8)){ for(int c=0;c<ch;c++) o[c]=fill[c]; return; }
    if(how==0){ int X=border((int)rint(x),m->cols,b), Y=border((int)rint(y),m->rows,b); for(int c=0;c<ch;c++) o[c]=X<0 || Y<0?fill[c]:get_at(m,Y,X,c); return; }
    int n=how==2?4:2, x0=(int)floor(x), y0=(int)floor(y); double fx=x-x0, fy=y-y0, wx[4]={1-fx,fx}, wy[4]={1-fy,fy};
    if(how==2){ for(int k=0;k<2;k++){ double t=k?fy:fx, *w=k?wy:wx; const double A=-0.75; w[0]=((A*(t+1)-5*A)*(t+1)+8*A)*(t+1)-4*A; w[1]=((A+2)*t-(A+3))*t*t+1; w[2]=((A+2)*(1-t)-(A+3))*(1-t)*(1-t)+1; w[3]=1-w[0]-w[1]-w[2]; } x0--; y0--; }
    if(n==2 && m->type==U8 && x0>=0 && y0>=0 && x0+1<m->cols && y0+1<m->rows){ const unsigned char *p=m->data+((size_t)y0*(size_t)m->cols+(size_t)x0)*(size_t)ch, *q=p+(size_t)m->cols*(size_t)ch; double A=wx[0]*wy[0], B=wx[1]*wy[0], C=wx[0]*wy[1], D=wx[1]*wy[1]; for(int c=0;c<ch;c++) o[c]=A*p[c]+B*p[c+ch]+C*q[c]+D*q[c+ch]; return; }      /* the usual case, the same sum */
    for(int c=0;c<ch;c++) o[c]=0;
    for(int j=0;j<n;j++) for(int i=0;i<n;i++){ double f=wx[i]*wy[j]; if(f==0) continue; int X=border(x0+i,m->cols,b), Y=border(y0+j,m->rows,b); for(int c=0;c<ch;c++) o[c]+=f*(X<0 || Y<0?fill[c]:get_at(m,Y,X,c)); }
}
static int interp_arg(lua_State *L, int i){ static const char *const I[]={"nearest","linear","cubic","area","bilinear","lanczos4",NULL}; int k=luaL_checkoption(L,i,"linear",I); return k==4?1:k==5?2:k; }
/* Bytes: whole-number arithmetic with 11 bit weights and the rounding of OpenCV. taps: 2 linear, 4 cubic, 8 Lanczos. Linear at exactly half the size: the average of four. */
typedef struct { int at; short w[8]; } ResizeWeight;                        /* at: first source position; may lie outside, the edge is repeated */
static void resize_weights(ResizeWeight *o, int from, int to, int taps, int across){
    double step=1/((double)to/from);
    for(int i=0;i<to;i++){
        float f=(float)((i+0.5)*step-0.5), c[8]; int k=(int)floorf(f); f-=(float)k; if(across && taps==2){ if(k<0){ k=0; f=0; } if(k>=from-1){ k=from-1; f=0; } }
        if(taps==2){ c[0]=1.f-f; c[1]=f; }
        else if(taps==4){ const float A=-0.75f; c[0]=((A*(f+1)-5*A)*(f+1)+8*A)*(f+1)-4*A; c[1]=((A+2)*f-(A+3))*f*f+1; c[2]=((A+2)*(1-f)-(A+3))*(1-f)*(1-f)+1; c[3]=1.f-c[0]-c[1]-c[2]; }
        else if(f<FLT_EPSILON){ for(int j=0;j<8;j++) c[j]=j==3; }
        else { float sum=0; for(int j=0;j<8;j++){ double y=(f+3-j)*3.14159265358979323846; c[j]=fabs(y)<1e-6?1:(float)(sin(y)*sin(y/4)/(y*y)*4); sum+=c[j]; } for(int j=0;j<8;j++) c[j]/=sum; }
        o[i].at=k-(taps/2-1); for(int j=0;j<taps;j++) o[i].w[j]=(short)lrintf(c[j]*2048);
    }
}
static void resize_bytes(lua_State *L, const Mat *m, Mat *o, int taps, ResizeWeight *X, int *lines){
    int w=o->cols, h=o->rows, ch=m->ch, sw=m->cols, n=w*ch, held[8]; ResizeWeight *Y=X+w; resize_weights(X,sw,w,taps,1); resize_weights(Y,m->rows,h,taps,0);
    if(taps==2 && sw==2*w && m->rows==2*h){ for(int y=0;y<h;y++){ const unsigned char *p=m->data+(size_t)(2*y)*(size_t)sw*(size_t)ch, *q=p+(size_t)sw*(size_t)ch; unsigned char *d=o->data+(size_t)y*(size_t)n; for(int x=0;x<w;x++,p+=2*ch,q+=2*ch) for(int c=0;c<ch;c++) *d++=(unsigned char)((p[c]+p[c+ch]+q[c]+q[c+ch]+2)>>2); } return; }
    for(int k=0;k<taps;k++) held[k]=-1;
    for(int y=0;y<h;y++){
        check_stop(L,y); const int *r[8]; unsigned char *d=o->data+(size_t)y*(size_t)n; const short *v=Y[y].w;
        for(int k=0;k<taps;k++){                                             /* the last rows stay in `lines`, each at its number modulo taps */
            int at=Y[y].at+k; at=at<0?0:at>=m->rows?m->rows-1:at; int *t=lines+(size_t)(at%taps)*(size_t)n; r[k]=t; if(held[at%taps]==at) continue;
            held[at%taps]=at; const unsigned char *p=m->data+(size_t)at*(size_t)sw*(size_t)ch;
            if(taps==2){ for(int x=0;x<w;x++){ int a=X[x].at, e=a+1<sw?ch:0, f=X[x].w[0], g=X[x].w[1]; const unsigned char *u=p+(size_t)a*(size_t)ch; if(ch==3){ t[0]=u[0]*f+u[e]*g; t[1]=u[1]*f+u[e+1]*g; t[2]=u[2]*f+u[e+2]*g; t+=3; } else for(int c=0;c<ch;c++) *t++=u[c]*f+u[e+c]*g; } continue; }
            for(int x=0;x<w;x++) for(int c=0;c<ch;c++){ int s=0; for(int j=0;j<taps;j++){ int q=X[x].at+j; q=q<0?0:q>=sw?sw-1:q; s+=p[q*ch+c]*X[x].w[j]; } *t++=s; }
        }
        if(taps==2){ const int *a=r[0], *b=r[1], f=v[0], g=v[1]; for(int x=0;x<n;x++){ int q=(((f*(a[x]>>4))>>16)+((g*(b[x]>>4))>>16)+2)>>2; d[x]=(unsigned char)(q<0?0:q>255?255:q); } continue; }
        for(int x=0;x<n;x++){ int64_t s=0; for(int k=0;k<taps;k++) s+=(int64_t)r[k][x]*v[k]; s=(s+(1<<21))>>22; d[x]=(unsigned char)(s<0?0:s>255?255:s); }
    }
}
static int k_resize(lua_State *L){                                          /* (src, width, height, interpolation) */
    Mat *m=mat(L,1); lua_Integer w=luaL_checkinteger(L,2), h=luaL_checkinteger(L,3); int how=interp_arg(L,4); if(w<1 || h<1 || w>65535 || h>65535) return luaL_error(L,"image.cv.resize: invalid output size"); Mat *o=mat_new(L,(int)h,(int)w,m->ch,m->type);
    if(how==3 && m->type==U8){ int rc=moc_resize_area(m->data,m->cols,m->rows,o->data,(int)w,(int)h,m->ch); if(rc==2) return moc_img_stop_error(L); if(rc) return luaL_error(L,"image.cv: hết bộ nhớ"); return 1; }
    if((how==1 || how==2) && m->type==U8){ int taps=how==1?2:!strcmp(luaL_optstring(L,4,""),"lanczos4")?8:4; ResizeWeight *X=(ResizeWeight*)lua_newuserdatauv(L,sizeof *X*(size_t)(w+h),0); int *lines=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)taps*(size_t)w*(size_t)m->ch,0); resize_bytes(L,m,o,taps,X,lines); lua_pop(L,2); return 1; }
    double sx=(double)m->cols/(double)w, sy=(double)m->rows/(double)h, *out=room(L,(size_t)w*(size_t)m->ch), none[MAXCH]={0};
    if(how==3 && (sx>1 || sy>1)){ int ch=m->ch; double *row=room(L,(size_t)m->cols*(size_t)ch);
        for(int y=0;y<h;y++){ check_stop(L,y); memset(out,0,(size_t)w*(size_t)ch*sizeof(double)); double a=y*sy, b=fmin(a+sy,m->rows); for(int r=(int)a;r<b;r++){ get_row(m,r,row); double f=fmin(b,r+1)-fmax(a,r); for(int x=0;x<w;x++){ double p=x*sx, q=fmin(p+sx,m->cols); for(int u=(int)p;u<q;u++){ double g=f*(fmin(q,u+1)-fmax(p,u)); for(int c=0;c<ch;c++) out[x*ch+c]+=g*row[u*ch+c]; } } } for(int x=0;x<w;x++){ double p=x*sx, all=(b-a)*(fmin(p+sx,m->cols)-p); for(int c=0;c<ch;c++) out[x*ch+c]/=all; } put_row(o,y,out); }
        lua_pop(L,2); return 1; }
    for(int y=0;y<h;y++){ check_stop(L,y); for(int x=0;x<w;x++){ if(how==0){ int X=(int)floor(x*sx), Y=(int)floor(y*sy); if(X>=m->cols) X=m->cols-1; if(Y>=m->rows) Y=m->rows-1; for(int c=0;c<m->ch;c++) out[x*m->ch+c]=get_at(m,Y,X,c); } else sample(m,(x+0.5)*sx-0.5,(y+0.5)*sy-0.5,how==3?1:how,REPLICATE,none,out+x*m->ch); } put_row(o,y,out); }
    lua_pop(L,1); return 1;
}
static int k_warp(lua_State *L){                                            /* (src, {9 numbers: destination -> source}, width, height, interpolation, border, value) */
    Mat *m=mat(L,1); double M[9], fill[MAXCH]; list_arg(L,2,M,9,0); lua_Integer w=luaL_checkinteger(L,3), h=luaL_checkinteger(L,4); int how=interp_arg(L,5), b=border_arg(L,6,CONSTANT); list_arg(L,7,fill,m->ch,0); if(how==3) how=1; if(w<1 || h<1 || w>65535 || h>65535) return luaL_error(L,"image.cv: invalid output size");
    Mat *o=mat_new(L,(int)h,(int)w,m->ch,m->type); double *out=room(L,(size_t)w*(size_t)m->ch); int flat=M[6]==0 && M[7]==0 && M[8]==1;
    for(int y=0;y<h;y++){ check_stop(L,y); for(int x=0;x<w;x++){ double z=M[6]*x+M[7]*y+M[8], u=M[0]*x+M[1]*y+M[2], v=M[3]*x+M[4]*y+M[5];
        if(flat){ double e=how?16:512, f=how?32:1024, g=how?32:1; u=floor((rint(M[0]*x*1024)+rint((M[1]*y+M[2])*1024)+e)/f)/g; v=floor((rint(M[3]*x*1024)+rint((M[4]*y+M[5])*1024)+e)/f)/g; }      /* row and column part are rounded to 1/1024 pixel on their own */
        else { if(z==0) u=v=0; else { u/=z; v/=z; } if(how) { u=rint(u*32)/32; v=rint(v*32)/32; } }
        sample(m,u,v,how,b,fill,out+x*m->ch); } put_row_up(o,y,out); }      /* positions in 1/32 pixel, as OpenCV */
    lua_pop(L,1); return 1;
}
#include "image_cv_remap.h"
/* (src, width, height, x, y of the centre): the edge is repeated */
static int k_sub_pix(lua_State *L){
    Mat *m=mat(L,1); lua_Integer w=luaL_checkinteger(L,2), h=luaL_checkinteger(L,3); double cx=luaL_checknumber(L,4)-(double)(w-1)*0.5, cy=luaL_checknumber(L,5)-(double)(h-1)*0.5; if(w<1 || h<1 || w>65535 || h>65535 || !(fabs(cx)<1e8 && fabs(cy)<1e8)) return luaL_error(L,"image.cv.get_rect_sub_pix: invalid size or place");
    int X=(int)floor(cx), Y=(int)floor(cy), ch=m->ch; float a=(float)(cx-X), b=(float)(cy-Y); double t[4]={(1.f-a)*(1.f-b),a*(1.f-b),(1.f-a)*b,a*b}; if(m->type==U8) for(int i=0;i<4;i++) t[i]=rint(t[i]*65536)/65536;
    Mat *o=mat_new(L,(int)h,(int)w,ch,m->type); double *out=room(L,(size_t)w*(size_t)ch);
    for(int y=0;y<h;y++){ check_stop(L,y); for(int x=0;x<w;x++) for(int c=0;c<ch;c++){ double s=0; for(int i=0;i<4;i++) s+=t[i]*get_at(m,border(Y+y+i/2,m->rows,REPLICATE),border(X+x+i%2,m->cols,REPLICATE),c); out[x*ch+c]=s; } put_row_up(o,y,out); }
    lua_pop(L,1); return 1;
}
static int k_remap(lua_State *L){                                           /* (src, map x, map y, interpolation, border, value) */
    Mat *m=mat(L,1), *X=mat(L,2), *Y=lua_isnoneornil(L,3)?NULL:mat(L,3); double fill[MAXCH]; int how=interp_arg(L,4), b=border_arg(L,5,CONSTANT); list_arg(L,6,fill,m->ch,0); if(how==3) how=1; if(Y?(X->rows!=Y->rows || X->cols!=Y->cols || X->ch!=1 || Y->ch!=1):X->ch!=2) return luaL_error(L,"image.cv.remap: map_x and map_y must have the same size");
    Mat *o=mat_new(L,X->rows,X->cols,m->ch,m->type); double *out=room(L,(size_t)X->cols*(size_t)m->ch);
    for(int y=0;y<X->rows;y++){ check_stop(L,y); for(int x=0;x<X->cols;x++){ double u=get_at(X,y,x,0), v=Y?get_at(Y,y,x,0):get_at(X,y,x,1); if(how){ u=rint(u*32)/32; v=rint(v*32)/32; } sample(m,u,v,how,b,fill,out+x*m->ch); } put_row(o,y,out); }
    lua_pop(L,1); return 1;
}
static int k_turn(lua_State *L){                                            /* (src, "transpose" | "left" | "right" | "half" | "x" | "y"): x = around the horizontal axis */
    static const char *const T[]={"transpose","left","right","half","x","y",NULL}; Mat *m=mat(L,1); int t=luaL_checkoption(L,2,NULL,T), w=m->cols, h=m->rows; size_t e=(size_t)m->ch*SIZE[m->type]; Mat *o=t<3?mat_new(L,w,h,m->ch,m->type):mat_new(L,h,w,m->ch,m->type);
    for(int y=0;y<h;y++){ check_stop(L,y); const unsigned char *p=m->data+(size_t)y*(size_t)w*e; for(int x=0;x<w;x++,p+=e){ int X=t==0?y:t==1?y:t==2?h-1-y:t==4?x:w-1-x, Y=t==0?x:t==1?w-1-x:t==2?x:t==5?y:h-1-y; memcpy(o->data+((size_t)Y*(size_t)o->cols+(size_t)X)*e,p,e); } }
    return 1;
}
static int k_border(lua_State *L){                                          /* (src, top, bottom, left, right, border, value) */
    Mat *m=mat(L,1); int v[4]; for(int i=0;i<4;i++){ lua_Integer k=luaL_optinteger(L,i+2,0); if(k<0 || k>65535) return luaL_error(L,"image.cv.copy_make_border: invalid border size"); v[i]=(int)k; } int b=border_arg(L,6,CONSTANT); double fill[MAXCH]; list_arg(L,7,fill,m->ch,0);
    Mat *o=mat_new(L,m->rows+v[0]+v[1],m->cols+v[2]+v[3],m->ch,m->type); double *a=room(L,(size_t)m->cols*(size_t)m->ch), *r=room(L,(size_t)o->cols*(size_t)m->ch);
    if(b==CONSTANT){                                                         /* one row of the value, the picture's rows on top */
        size_t e=(size_t)m->ch*SIZE[m->type], all=(size_t)o->cols*e, part=(size_t)m->cols*e; unsigned char *f=(unsigned char*)lua_newuserdatauv(L,all,0); for(int x=0;x<o->cols;x++) for(int c=0;c<m->ch;c++) r[x*m->ch+c]=fill[c]; put_row(o,0,r); memcpy(f,o->data,all);
        for(int y=0;y<o->rows;y++){ unsigned char *d=o->data+(size_t)y*all; int s=y-v[0]; memcpy(d,f,all); if(s>=0 && s<m->rows) memcpy(d+(size_t)v[2]*e,m->data+(size_t)s*part,part); } lua_pop(L,3); return 1; }
    for(int y=0;y<o->rows;y++){ check_stop(L,y); int s=border(y-v[0],m->rows,b); if(s>=0) get_row(m,s,a); for(int x=0;x<o->cols;x++){ int u=s<0?-1:border(x-v[2],m->cols,b); for(int c=0;c<m->ch;c++) r[x*m->ch+c]=u<0?fill[c]:a[u*m->ch+c]; } put_row(o,y,r); } lua_pop(L,2); return 1; }
static int k_concat(lua_State *L){                                          /* (list, vertical) */
    luaL_checktype(L,1,LUA_TTABLE); int down=lua_toboolean(L,2), n=(int)lua_rawlen(L,1); int64_t rows=0, cols=0; if(n<1) return luaL_error(L,"image.cv: no matrices"); lua_rawgeti(L,1,1); Mat *f=mat(L,-1);
    for(int i=1;i<=n;i++){ lua_rawgeti(L,1,i); Mat *m=mat(L,-1); if(m->ch!=f->ch || m->type!=f->type || (down?m->cols!=f->cols:m->rows!=f->rows)) return luaL_error(L,"image.cv: matrix %d does not fit the first one",i); rows+=m->rows; cols+=m->cols; lua_pop(L,1); }
    if((down?rows:cols)>INT_MAX) return luaL_error(L,"image.cv: invalid matrix size");
    Mat *o=mat_new(L,down?(int)rows:f->rows,down?f->cols:(int)cols,f->ch,f->type); size_t e=(size_t)f->ch*SIZE[f->type]; int at=0;
    for(int i=1;i<=n;i++){ lua_rawgeti(L,1,i); Mat *m=mat(L,-1); for(int y=0;y<m->rows;y++) memcpy(o->data+(down?(size_t)(at+y)*(size_t)o->cols:(size_t)y*(size_t)o->cols+(size_t)at)*e,m->data+(size_t)y*(size_t)m->cols*e,(size_t)m->cols*e); at+=down?m->rows:m->cols; lua_pop(L,1); }
    return 1; }
static int k_crop(lua_State *L){ Mat *m=mat(L,1); lua_Integer x=luaL_checkinteger(L,2), y=luaL_checkinteger(L,3), w=luaL_checkinteger(L,4), h=luaL_checkinteger(L,5); if(x<0 || y<0 || w<1 || h<1 || w>m->cols-x || h>m->rows-y) return luaL_error(L,"cv.mat: the region is outside the matrix");
    Mat *o=mat_new(L,(int)h,(int)w,m->ch,m->type); size_t e=(size_t)m->ch*SIZE[m->type]; for(int r=0;r<h;r++) memcpy(o->data+(size_t)r*(size_t)w*e,m->data+((size_t)(y+r)*(size_t)m->cols+(size_t)x)*e,(size_t)w*e); return 1; }
static int k_gray(lua_State *L){                                            /* (bytes with 3 or 4 channels, blue first?) -> brightness, 14 bits as in OpenCV 3.4 */
    Mat *m=mat(L,1); int swap=lua_toboolean(L,2); if(m->type!=U8 || (m->ch!=3 && m->ch!=4)) return luaL_error(L,"image.cv.cvt_color: uint8 with 3 or 4 channels expected");
    Mat *o=mat_new(L,m->rows,m->cols,1,U8); const unsigned a=swap?1868:4899, c=swap?4899:1868; const int ch=m->ch;
    for(int y=0;y<m->rows;y++){ check_stop(L,y); const unsigned char *restrict p=m->data+(size_t)y*(size_t)m->cols*(size_t)ch; unsigned char *restrict q=o->data+(size_t)y*(size_t)m->cols;
        if(ch==4) for(int x=0;x<m->cols;x++) q[x]=(unsigned char)((p[4*x]*a+p[4*x+1]*9617u+p[4*x+2]*c+8192)>>14); else for(int x=0;x<m->cols;x++) q[x]=(unsigned char)((p[3*x]*a+p[3*x+1]*9617u+p[3*x+2]*c+8192)>>14); }
    return 1;
}
static int k_pick(lua_State *L){                                            /* (src, {channel numbers from 0}) */
    Mat *m=mat(L,1); luaL_checktype(L,2,LUA_TTABLE); int n=(int)lua_rawlen(L,2), k[MAXCH]; if(n<1 || n>MAXCH) return luaL_error(L,"image.cv: invalid channels"); for(int i=0;i<n;i++){ lua_rawgeti(L,2,i+1); k[i]=(int)luaL_checkinteger(L,-1); lua_pop(L,1); if(k[i]<0 || k[i]>=m->ch) return luaL_error(L,"image.cv: the matrix has no channel %d",k[i]); }
    Mat *o=mat_new(L,m->rows,m->cols,n,m->type); size_t s=SIZE[m->type], all=(size_t)m->rows*(size_t)m->cols; for(size_t i=0;i<all;i++) for(int c=0;c<n;c++) memcpy(o->data+(i*(size_t)n+(size_t)c)*s,m->data+(i*(size_t)m->ch+(size_t)k[c])*s,s); return 1; }
static int k_merge(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); int n=(int)lua_rawlen(L,1), ch=0; if(n<1) return luaL_error(L,"image.cv.merge: no matrices"); lua_rawgeti(L,1,1); Mat *f=mat(L,-1); for(int i=1;i<=n;i++){ lua_rawgeti(L,1,i); Mat *m=mat(L,-1); if(m->rows!=f->rows || m->cols!=f->cols || m->type!=f->type) return luaL_error(L,"image.cv.merge: matrix %d does not fit the first one",i); if((ch+=m->ch)>MAXCH) return luaL_error(L,"image.cv: invalid matrix size"); lua_pop(L,1); }
    Mat *o=mat_new(L,f->rows,f->cols,ch,f->type); size_t s=SIZE[f->type], all=(size_t)f->rows*(size_t)f->cols; int at=0; for(int i=1;i<=n;i++){ lua_rawgeti(L,1,i); Mat *m=mat(L,-1); for(size_t k=0;k<all;k++) memcpy(o->data+(k*(size_t)ch+(size_t)at)*s,m->data+k*(size_t)m->ch*s,(size_t)m->ch*s); at+=m->ch; lua_pop(L,1); } return 1; }
static int k_insert(lua_State *L){ Mat *m=mat(L,1), *d=mat(L,2); int c=(int)luaL_checkinteger(L,3); if(m->ch!=1 || m->rows!=d->rows || m->cols!=d->cols || m->type!=d->type || c<0 || c>=d->ch) return luaL_error(L,"image.cv.insert_channel: the matrices do not fit"); size_t s=SIZE[m->type], all=(size_t)m->rows*(size_t)m->cols; for(size_t i=0;i<all;i++) memcpy(d->data+(i*(size_t)d->ch+(size_t)c)*s,m->data+i*s,s); wrote(d,0,0); lua_pushvalue(L,2); return 1; }

/* ---------- colours: (src, kind). Channel order as named; float matrices use 0..1 ---------- */
static double lab_f(double t){ return t>0.008856?cbrt(t):7.787*t+16.0/116; }
/* Bytes: the same whole-number (hsv, ycrcb, yuv, lab, xyz) and single precision (hls, hsv back) arithmetic as OpenCV, so that no value is off by one. 0 = not a case of this function. */
static int color_bytes(int k, int r, int g, int b, double *q){
#define SHIFT(v,n) (((v)+(1<<((n)-1)))>>(n))
    static const unsigned char SECTOR[6][3]={{0,3,1},{2,0,1},{1,0,3},{1,2,0},{3,1,0},{0,1,2}};                          /* which of the four levels red, green, blue take */
    int hi=r>g?r:g, lo=r<g?r:g; if(b>hi) hi=b;
    if(b<lo) lo=b;
    switch(k){
    case 1: case 13: { int d=hi-lo, turn=k==13?256:180, h=hi==r?g-b:hi==g?b-r+2*d:r-g+4*d, wd=d?(int)rint(turn*4096/(6.0*d)):0, wv=hi?(int)rint(255*4096/(double)hi):0; h=(h*wd+2048)>>12; q[0]=h<0?h+turn:h; q[1]=(d*wv+2048)>>12; q[2]=hi; return 1; }
    case 2: case 4: {
        float h=(float)r*(6/180.f), t[4]; while(h>=6) h-=6;
        int n=(int)floorf(h); h-=(float)n; if(n>5){ n=0; h=0; }
        if(k==2){ float s=(float)g*(1/255.f), v=(float)b*(1/255.f); t[0]=v; t[1]=v*(1-s); t[2]=v*(1-s*h); t[3]=v*(1-s*(1-h)); }
        else { float l=(float)g*(1/255.f), s=(float)b*(1/255.f); if(s==0){ q[0]=q[1]=q[2]=l*255.f; return 1; } float u=l<=0.5f?l*(1+s):l+s-l*s, w=2*l-u; t[0]=u; t[1]=w; t[2]=w+(u-w)*(1-h); t[3]=w+(u-w)*h; }
        for(int i=0;i<3;i++) q[i]=t[SECTOR[n][i]]*255.f;
        return 1; }
    case 3: { float R=(float)r*(1/255.f), G=(float)g*(1/255.f), B=(float)b*(1/255.f), x=fmaxf(R,fmaxf(G,B)), n=fminf(R,fminf(G,B)), d=x-n, l=(x+n)*0.5f, h=0, s=0;
        if(d>FLT_EPSILON){ s=l<0.5f?d/(x+n):d/(2-(x+n)); d=60.f/d; h=x==R?(G-B)*d:x==G?(B-R)*d+120.f:(R-G)*d+240.f; if(h<0) h+=360.f; } q[0]=h*(180/360.f); q[1]=l*255.f; q[2]=s*255.f; return 1; }
    case 5: case 7: { int Y=SHIFT(r*4899+g*9617+b*1868,14), u=SHIFT((b-Y)*(k==5?9241:8061)+(128<<14),14), v=SHIFT((r-Y)*(k==5?11682:14369)+(128<<14),14); q[0]=Y; q[1]=k==5?v:u; q[2]=k==5?u:v; return 1; }
    case 6: g-=128; b-=128; q[0]=r+SHIFT(g*22987,14); q[1]=r+SHIFT(b*-5636+g*-11698,14); q[2]=r+SHIFT(b*29049,14); return 1;                                                      /* r, g, b hold Y, Cr, Cb */
    case 8: g-=128; b-=128; q[0]=r+SHIFT(b*18678,14); q[1]=r+SHIFT(g*-6472+b*-9519,14); q[2]=r+SHIFT(g*33292,14); return 1;                                                       /* Y, U, V */
    case 9: {
        static unsigned short light[256], root[3072]; static int W[9]; static volatile int ready;
        if(!ready){                                                          /* light: brightness without the curve of sRGB, 3 more bits; root: the cube root of Lab, 15 bits */
            for(int i=0;i<256;i++){ double x=i/255.0; light[i]=(unsigned short)rint(2040*(x<=0.04045?x/12.92:pow((x+0.055)/1.055,2.4))); }
            for(int i=0;i<3072;i++){ float x=(float)i*(1/2040.f); root[i]=(unsigned short)lrintf(32768*(x<216/24389.f?x*(841/108.f)+16/116.f:(float)cbrt(x))); }
            static const double M[9]={0.412453,0.357580,0.180423,0.212671,0.715160,0.072169,0.019334,0.119193,0.950227}, white[3]={0.950456,1,1.088754}; for(int i=0;i<9;i++) W[i]=(int)rint(4096*M[i]/white[i/3]);
            ready=1; }
        int R=light[r], G=light[g], B=light[b], f[3]; for(int i=0;i<3;i++) f[i]=root[SHIFT(R*W[3*i]+G*W[3*i+1]+B*W[3*i+2],12)];
        q[0]=SHIFT(296*f[1]-((16*255*(1<<15)+50)/100),15); q[1]=SHIFT(500*(f[0]-f[1])+(128<<15),15); q[2]=SHIFT(200*(f[1]-f[2])+(128<<15),15); return 1; }
    case 10: {                                                              /* r, g, b hold L, a, b; tables: brightness and its cube root per L in 14 bits, the curve of sRGB from 12 bits */
        static unsigned short light[256], root[256], curve[4096]; static int W[9]; static volatile int ready; const int one=1<<14;
        if(!ready){
            for(int i=0;i<256;i++){ if(i<=20){ light[i]=(unsigned short)lrintf((float)(i*one*180)/(float)(17*29*29*29)); root[i]=(unsigned short)lrintf((float)one*(16.f/116.f+(float)(i*5)/(float)(3*17*29))); }
                else { float f=(float)(i*100*one)/(float)(255*116)+(float)(16*one)/116.f; root[i]=(unsigned short)lrintf(f); light[i]=(unsigned short)lrintf(f*f*f/(float)(one*one)); } }
            for(int i=0;i<4096;i++){ double x=(double)((1.f/4096)*(float)i); curve[i]=(unsigned short)lrintf(255.f*(float)(x<=0.0031308?x*12.92:pow(x,1/2.4)*1.055-0.055)); }
            static const double M[9]={3.240479,-1.53715,-0.498535,-0.969256,1.875991,0.041556,0.055648,-0.204043,1.057311}, white[3]={0.950456,1,1.088754}; for(int i=0;i<9;i++) W[i]=(int)rint(4096*M[i]*white[i%3]);
            ready=1; }
        int v[3]={root[r]+((5*g*53687+(1<<7))>>13)-128*one/500, light[r], root[r]-(((b*41943+(1<<4))>>9)-128*one/200+1)};
        for(int i=0;i<3;i+=2) v[i]=v[i]<=3390?v[i]*108/841-one*16/116*108/841:v[i]*v[i]/one*v[i]/one;
        for(int i=0;i<3;i++){ int z=SHIFT(v[0]*W[3*i]+v[1]*W[3*i+1]+v[2]*W[3*i+2],14); q[i]=curve[z<0?0:z>4095?4095:z]; }
        return 1; }
    case 11: q[0]=SHIFT(r*1689+g*1465+b*739,12); q[1]=SHIFT(r*871+g*2929+b*296,12); q[2]=SHIFT(r*79+g*488+b*3892,12); return 1;
    case 12: q[0]=SHIFT(r*13273+g*-6296+b*-2042,12); q[1]=SHIFT(r*-3970+g*7684+b*170,12); q[2]=SHIFT(r*228+g*-836+b*4331,12); return 1;
    }
#undef SHIFT
    return 0;
}
/* Bytes of HSV back to red, green, blue in OpenCV's single precision. Observed: groups of 16 pixels are cut to whole numbers (its vector code), the rest of the row is rounded. */
static void hsv_bytes(int h, int s, int v, int cut, double *q){
    static const unsigned char AT[6][3]={{0,3,1},{2,0,1},{1,0,3},{1,2,0},{3,1,0},{0,1,2}}; float V=(float)v*(1.f/255), S=(float)s*(1.f/255), H=(float)h*(6.f/180); int k=(int)H; H-=(float)k; k%=6;
    float t[4]={V,V*(1-S),V*(1-S*H),V*(1-S*(1-H))}; for(int i=0;i<3;i++){ float z=t[AT[k][i]]*255; q[i]=cut?floorf(z):z; }
}
static int k_color(lua_State *L){
    static const char *const K[]={"gray","hsv","hsv_back","hls","hls_back","ycrcb","ycrcb_back","yuv","yuv_back","lab","lab_back","xyz","xyz_back","hsv_full",NULL};      /* input and output: r, g, b */
    Mat *m=mat(L,1); int k=luaL_checkoption(L,2,NULL,K); if(m->ch!=3) return luaL_error(L,"image.cv.cvt_color: 3 channels expected"); if(m->type!=U8 && m->type!=F32 && m->type!=U16) return luaL_error(L,"image.cv.cvt_color: uint8, uint16 or float32 expected");
    Mat *o=mat_new(L,m->rows,m->cols,k?3:1,m->type); double *v=room(L,(size_t)m->cols*3), *r=room(L,(size_t)m->cols*3), top=m->type==U8?255:m->type==U16?65535:1, half=m->type==U8?128:m->type==U16?32768:0.5; int bytes=m->type==U8; const double turn=k==13?256:180;
    for(int y=0;y<m->rows;y++){
        check_stop(L,y); get_row(m,y,v);
        for(int x=0;x<m->cols;x++){
            double a=v[3*x], b=v[3*x+1], c=v[3*x+2], *q=r+3*x; if(k==2 && bytes){ hsv_bytes((int)a,(int)b,(int)c,x<m->cols/16*16,q); continue; } if(k && bytes && color_bytes(k,(int)a,(int)b,(int)c,q)) continue;
            switch(k){
            case 0: r[x]=bytes?(double)(((int)a*4899+(int)b*9617+(int)c*1868+8192)>>14):0.299*a+0.587*b+0.114*c; break;
            case 1: case 13: case 3: { double R=a/top, G=b/top, B=c/top, hi=fmax(R,fmax(G,B)), lo=fmin(R,fmin(G,B)), d=hi-lo, h=d==0?0:hi==R?60*(G-B)/d:hi==G?120+60*(B-R)/d:240+60*(R-G)/d; if(h<0) h+=360;
                double l=(hi+lo)/2, s=k==3?(d<FLT_EPSILON?0:l<0.5?d/(hi+lo):d/(2-hi-lo)):hi==0?0:d/hi; q[0]=m->type==F32?h:rint(h*turn/360)>=turn?0:h*turn/360; if(k==3){ q[1]=l*top; q[2]=s*top; } else { q[1]=s*top; q[2]=hi*top; } break; }
            case 2: case 4: { double h=m->type==F32?a:a*2, s=k==2?b/top:c/top, l=k==2?c/top:b/top, f[3]; h=fmod(h,360); if(h<0) h+=360; if(k==2){ static const int n[3]={5,3,1}; for(int i=0;i<3;i++){ double t=fmod(n[i]+h/60,6); f[i]=l-l*s*fmax(0,fmin(fmin(t,4-t),1)); } } else { static const int n[3]={0,8,4}; double e=s*fmin(l,1-l); for(int i=0;i<3;i++){ double t=fmod(n[i]+h/30,12); f[i]=l-e*fmax(-1,fmin(fmin(t-3,9-t),1)); } } for(int i=0;i<3;i++) q[i]=f[i]*top; break; }
            case 5: { double Y=0.299*a+0.587*b+0.114*c; q[0]=Y; q[1]=(a-Y)*0.713+half; q[2]=(c-Y)*0.564+half; break; }
            case 6: q[0]=a+1.403*(b-half); q[1]=a-0.714*(b-half)-0.344*(c-half); q[2]=a+1.773*(c-half); break;
            case 7: { double Y=0.299*a+0.587*b+0.114*c; q[0]=Y; q[1]=(c-Y)*0.492+half; q[2]=(a-Y)*0.877+half; break; }
            case 8: q[0]=a+1.140*(c-half); q[1]=a-0.395*(b-half)-0.581*(c-half); q[2]=a+2.032*(b-half); break;
            case 9: case 11: { double t[3]={a/top,b/top,c/top}; if(k==9) for(int i=0;i<3;i++) t[i]=t[i]<=0.04045?t[i]/12.92:pow((t[i]+0.055)/1.055,2.4); double X=0.412453*t[0]+0.357580*t[1]+0.180423*t[2], Y=0.212671*t[0]+0.715160*t[1]+0.072169*t[2], Z=0.019334*t[0]+0.119193*t[1]+0.950227*t[2];
                if(k==11){ q[0]=X*top; q[1]=Y*top; q[2]=Z*top; } else { double fx=lab_f(X/0.950456), fy=lab_f(Y), fz=lab_f(Z/1.088754), l=Y>0.008856?116*cbrt(Y)-16:903.3*Y; q[0]=l; q[1]=500*(fx-fy); q[2]=200*(fy-fz); if(m->type!=F32){ q[0]*=255.0/100; q[1]+=128; q[2]+=128; } } break; }
            default: { double X, Y, Z; if(k==12){ X=a/top; Y=b/top; Z=c/top; } else { double l=m->type==F32?a:a*100/255, A=m->type==F32?b:b-128, B=m->type==F32?c:c-128, fy=(l+16)/116, fx=fy+A/500, fz=fy-B/200; Y=l>7.9996?fy*fy*fy:l/903.3; if(l<=7.9996){ fy=7.787*Y+16.0/116; fx=fy+A/500; fz=fy-B/200; } X=(fx>6.0/29?fx*fx*fx:(fx-16.0/116)/7.787)*0.950456; Z=(fz>6.0/29?fz*fz*fz:(fz-16.0/116)/7.787)*1.088754; }
                double t[3]={3.240479*X-1.53715*Y-0.498535*Z,-0.969256*X+1.875991*Y+0.041556*Z,0.055648*X-0.204043*Y+1.057311*Z}; for(int i=0;i<3;i++){ double u=t[i]<0?0:t[i]>1?1:t[i]; if(k==10) u=u<=0.0031308?12.92*u:1.055*pow(u,1/2.4)-0.055; q[i]=u*top; } } }
        }
        put_row(o,y,r);
    }
    lua_pop(L,2); return 1;
}

/* ---------- numbers about a matrix ---------- */
static int k_stats(lua_State *L){                                           /* (src[, mask]) -> count, sums, sums of squares, per channel; min, max, where (first channel order, 0-based x, y) */
    Mat *m=mat_any(L,1), *k=lua_isnoneornil(L,2)?NULL:mat_any(L,2); if(k && (k->rows!=m->rows || k->cols!=m->cols)) return luaL_error(L,"image.cv: the mask must have the size of the matrix"); int ch=m->ch, at[4]={-1,-1,-1,-1}; double s[MAXCH]={0}, q[MAXCH]={0}, abs1[MAXCH]={0}, lo=DBL_MAX, hi=-DBL_MAX, n=0, *v=room(L,(size_t)m->cols*(size_t)ch), *w=room(L,(size_t)m->cols*(size_t)(k?k->ch:1));
    for(int y=0;y<m->rows;y++){ check_stop(L,y); get_row(m,y,v); if(k) get_row(k,y,w); for(int x=0;x<m->cols;x++){ if(k && w[x*k->ch]==0) continue; n++; for(int c=0;c<ch;c++){ double a=v[x*ch+c]; s[c]+=a; q[c]+=a*a; abs1[c]+=fabs(a); if(a<lo){ lo=a; at[0]=x; at[1]=y; } if(a>hi){ hi=a; at[2]=x; at[3]=y; } } } }
    lua_createtable(L,0,9); lua_pushnumber(L,n); lua_setfield(L,-2,"n"); const double *z[3]={s,q,abs1}; static const char *const name[3]={"sum","squares","abs"}; for(int i=0;i<3;i++){ lua_createtable(L,ch,0); for(int c=0;c<ch;c++){ lua_pushnumber(L,z[i][c]); lua_rawseti(L,-2,c+1); } lua_setfield(L,-2,name[i]); }
    lua_pushnumber(L,n>0?lo:0); lua_setfield(L,-2,"min"); lua_pushnumber(L,n>0?hi:0); lua_setfield(L,-2,"max"); static const char *const where[4]={"min_x","min_y","max_x","max_y"}; for(int i=0;i<4;i++){ lua_pushinteger(L,at[i]); lua_setfield(L,-2,where[i]); } return 1;
}
static int k_nonzero(lua_State *L){                                         /* (src, points?) */
    Mat *m=mat_any(L,1); int list=lua_toboolean(L,2); if(m->ch!=1) return luaL_error(L,"image.cv: one channel expected"); lua_Integer n=0; double *v=room(L,(size_t)m->cols); if(list) lua_newtable(L);
    for(int y=0;y<m->rows;y++){ check_stop(L,y); get_row(m,y,v); for(int x=0;x<m->cols;x++) if(v[x]!=0){ n++; if(list){ lua_createtable(L,0,2); lua_pushinteger(L,x); lua_setfield(L,-2,"x"); lua_pushinteger(L,y); lua_setfield(L,-2,"y"); lua_rawseti(L,-2,n); } } }
    if(!list) lua_pushinteger(L,n);
    return 1; }
static int k_hist(lua_State *L){                                            /* (src, channel, bins, low, high, mask) -> float32 matrix bins x 1 */
    Mat *m=mat_any(L,1); int c=(int)luaL_checkinteger(L,2), n=(int)luaL_checkinteger(L,3); double lo=luaL_checknumber(L,4), hi=luaL_checknumber(L,5); Mat *k=lua_isnoneornil(L,6)?NULL:mat_any(L,6); if(c<0 || c>=m->ch || n<1 || n>65536 || !(hi>lo) || (k && (k->rows!=m->rows || k->cols!=m->cols))) return luaL_error(L,"image.cv.calc_hist: invalid channel, size, range or mask");
    Mat *o=mat_new(L,n,1,1,F32); float *h=(float*)(void*)o->data; double *v=room(L,(size_t)m->cols*(size_t)m->ch), *w=room(L,(size_t)m->cols*(size_t)(k?k->ch:1)), f=n/(hi-lo);
    for(int y=0;y<m->rows;y++){ get_row(m,y,v); if(k) get_row(k,y,w); for(int x=0;x<m->cols;x++){ double a=v[x*m->ch+c]; if((k && w[x*k->ch]==0) || !(a>=lo && a<hi)) continue; int i=(int)floor((a-lo)*f); if(i>=0 && i<n) h[i]++; } } lua_pop(L,2); return 1; }
static int k_reduce(lua_State *L){                                          /* (src, to one row?, "sum" | "avg" | "max" | "min", type) */
    static const char *const R[]={"sum","avg","max","min",NULL}; Mat *m=mat(L,1); int row=lua_toboolean(L,2), op=luaL_checkoption(L,3,NULL,R), ch=m->ch, w=m->cols; Mat *o=mat_new(L,row?1:m->rows,row?w:1,ch,type_arg(L,4,op==0 && m->type<F32?S32:op==1 && m->type<F32?F32:m->type)); size_t n=(size_t)w*(size_t)ch; double *v=room(L,n), *s=room(L,n);
    for(int y=0;y<m->rows;y++){ get_row(m,y,v); if(row){ for(size_t i=0;i<n;i++) s[i]=!y?v[i]:op<2?s[i]+v[i]:op==2?fmax(s[i],v[i]):fmin(s[i],v[i]); } else { for(int c=0;c<ch;c++){ double t=v[c]; for(int x=1;x<w;x++){ double a=v[x*ch+c]; t=op<2?t+a:op==2?fmax(t,a):fmin(t,a); } s[c]=op==1?t/w:t; } put_row(o,y,s); } }
    if(row){ if(op==1) for(size_t i=0;i<n;i++) s[i]/=m->rows; put_row(o,0,s); } lua_pop(L,2); return 1; }
static int k_components(lua_State *L){                                      /* (src, 4 or 8) -> labels int32, { {x, y, width, height, area, cx, cy}, ... } (first entry: the background) */
    Mat *m=mat(L,1); int eight=luaL_optinteger(L,2,8)!=4, w=m->cols, h=m->rows; if(m->ch!=1) return luaL_error(L,"image.cv.connected_components_with_stats: one channel expected"); Mat *o=mat_new(L,h,w,1,S32); int32_t *lab=(int32_t*)(void*)o->data; size_t n=(size_t)w*(size_t)h; int *up=(int*)lua_newuserdatauv(L,sizeof(int)*(n/2+2),0), next=1; double *row=room(L,(size_t)w); up[0]=0;
#define ROOT(I) while(up[I]!=(I)){ up[I]=up[up[I]]; I=up[I]; }
    for(int y=0;y<h;y++){ check_stop(L,y); get_row(m,y,row); for(int x=0;x<w;x++){ if(row[x]==0) continue; int32_t *p=lab+(size_t)y*(size_t)w+x; int best=0, near[4]={x?p[-1]:0,y?p[-w]:0,eight && x && y?p[-w-1]:0,eight && y && x+1<w?p[-w+1]:0};
        for(int k=0;k<4;k++) if(near[k]){ int a=near[k]; ROOT(a); if(!best) best=a; else if(a!=best){ if(a<best){ up[best]=a; best=a; } else up[a]=best; } }
        if(!best){ best=next; up[next]=next; next++; }
        *p=best; } }
    int *final=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)next,0), count=1; final[0]=0; for(int i=1;i<next;i++){ int r=i; ROOT(r); final[i]=r==i?count++:final[r]; }
    double *s=room(L,(size_t)count*7); for(int i=0;i<count;i++){ s[7*i]=w; s[7*i+1]=h; s[7*i+2]=s[7*i+3]=-1; s[7*i+4]=s[7*i+5]=s[7*i+6]=0; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int32_t *p=lab+(size_t)y*(size_t)w+x; *p=final[*p]; double *q=s+7*(size_t)*p; if(x<q[0]) q[0]=x; if(y<q[1]) q[1]=y; if(x>q[2]) q[2]=x; if(y>q[3]) q[3]=y; q[4]++; q[5]+=x; q[6]+=y; }
    lua_pushvalue(L,3); lua_createtable(L,count,0); for(int i=0;i<count;i++){ double *q=s+7*(size_t)i; lua_createtable(L,7,0); double v[7]={q[0],q[1],q[2]-q[0]+1,q[3]-q[1]+1,q[4],q[4]>0?q[5]/q[4]:NAN,q[4]>0?q[6]/q[4]:NAN}; for(int k=0;k<7;k++){ if(k<5) lua_pushinteger(L,(lua_Integer)(q[4]>0?v[k]:0)); else lua_pushnumber(L,v[k]); lua_rawseti(L,-2,k+1); } lua_rawseti(L,-2,i+1); }
    return 2;
}
static int k_contours(lua_State *L){                                        /* (src, mode as in OpenCV: 0 external, 1 list, 2 two levels, 3 tree; simple) -> { {x1, y1, x2, y2, ...}, ... } in the library's order, { place of the parent or 0, ... } */
    Mat *m=mat_any(L,1); int mode=(int)luaL_checkinteger(L,2), simple=lua_toboolean(L,3); if(m->type!=U8 || m->ch!=1) return luaL_error(L,"image.cv.find_contours: one uint8 channel expected"); ShpList l; memset(&l,0,sizeof l); int rc=shp_contours(m->data,m->cols,m->rows,mode,simple,moc_img_stop,&l); if(rc){ shp_free(&l); return rc==2?moc_img_stop_error(L):luaL_error(L,"image.cv: hết bộ nhớ"); }
    size_t total=1; for(int i=0;i<l.n;i++) total+=2+2*(size_t)l.v[i].n; int *keep=(int*)moc_try_room(L,total*sizeof(int)), *flat=keep, count=l.n; if(flat){ size_t k=0; for(int i=0;i<l.n;i++){ flat[k++]=l.v[i].n; flat[k++]=mode>1?(int)l.v[i].count:0; memcpy(flat+k,l.v[i].xy,2*sizeof(int)*(size_t)l.v[i].n); k+=2*(size_t)l.v[i].n; } } shp_free(&l); if(!flat) return luaL_error(L,"image.cv: hết bộ nhớ");
    lua_createtable(L,count,0); lua_createtable(L,count,0); size_t k=0; for(int i=0;i<count;i++){ int n=keep[k++]; lua_pushinteger(L,keep[k++]); lua_rawseti(L,-2,i+1); lua_createtable(L,2*n,0); for(int j=0;j<2*n;j++){ lua_pushinteger(L,keep[k++]); lua_rawseti(L,-2,j+1); } lua_rawseti(L,-3,i+1); } return 2;
}

/* ---------- drawing ---------- */
static void dot(Mat *m, int x, int y, const double *c){ if(x>=0 && y>=0 && x<m->cols && y<m->rows) for(int z=0;z<m->ch;z++) set_at(m,y,x,z,c[z]); }
#include "image_draw.h"
#include "image_font.h"
/* The next letter of a text; only face 3 knows more than ASCII, there a longer character is one question mark and not one for each byte. */
static const char *letter(const unsigned char *s, size_t n, size_t *i, int face){
    int c=s[*i], d=*i+1<n?s[*i+1]:0;
    if(c>=128 && face==3){
        if((c==0xD0 && d>=0x90 && d<=0xBF) || (c==0xD1 && d>=0x80 && d<=0x8F)){ ++*i; return FONT_LETTERS[FONT_CYRILLIC[c==0xD0?d-0x90:d-0x80+48]]; }
        static const int more[5]={0xC0,0xE0,0xF0,0xF8,0xFC}; for(int k=0;k<5;k++) if(c>=more[k] && *i+1<n) ++*i;
        c='?';
    }
    return FONT_LETTERS[FONT_FACE[face][c<32 || c>126?'?'-32:c-32]];
}
static int k_text_width(lua_State *L){                                      /* (text, face, scale) -> width, added letter by letter as the library does */
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n); int face=(int)luaL_checkinteger(L,2)&7; double k=luaL_checknumber(L,3), w=0; for(size_t i=0;i<n;i++){ const char *q=letter(s,n,&i,face); w+=(q[1]-q[0])*k; } lua_pushnumber(L,w); return 1; }
static int k_text(lua_State *L){                                            /* (mat, text, x, y, face 0..7, scale, thickness, colour); x, y: the left end of the line the letters stand on */
    Mat *m=mat(L,1); size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,2,&n); double x=luaL_checknumber(L,3), y=luaL_checknumber(L,4), scale=luaL_checknumber(L,6); int face=(int)luaL_checkinteger(L,5); lua_Integer t=luaL_checkinteger(L,7); double c[MAXCH]; list_arg(L,8,c,m->ch,0); Pen p={m,c};
    if(face<0 || face>7 || !(fabs(scale)<10000) || !(fabs(x)<1e7 && fabs(y)<1e7) || t<0 || t>32767) return luaL_error(L,"image.cv.put_text: place, size or thickness out of range");
    int64_t k=(int64_t)rint(scale*DR_ONE), at=(int64_t)x*DR_ONE, base=(int64_t)y*DR_ONE-FONT_BASE[face]*k; DPt v[128];
    for(size_t i=0;i<n;i++){
        if(!(i&255) && moc_img_stop()) return moc_img_stop_error(L);
        const char *q=letter(s,n,&i,face); int64_t next=at+(q[1]-'R')*k-(q[0]-'R')*k; at-=(q[0]-'R')*k; int c2=0;
        for(q+=2;;){
            if(*q==' ' || !*q){
                if(c2>1){ int ends=3; for(int j=1;j<c2;j++,ends=2) if(t<=1) dr_edge(&p,v[j-1],v[j]); else dr_thick(&p,v[j-1],v[j],t,ends); }
                c2=0; if(!*q++) break;
            } else { if(c2<128){ v[c2].x=(q[0]-'R')*k+at; v[c2++].y=(q[1]-'R')*k+base; } q+=2; }
        }
        at=next;
    }
    lua_settop(L,1); return 1;
}
static int k_flood(lua_State *L){                                           /* (mat, x, y, colour, lower, upper, fixed range?, eight?, barrier, mask for the places filled, only the mask?, value there) -> count, x, y, width, height; changes mat */
    Mat *m=mat(L,1); int x=(int)luaL_checkinteger(L,2), y=(int)luaL_checkinteger(L,3), ch=m->ch, w=m->cols, h=m->rows, fixed=lua_toboolean(L,7), eight=lua_toboolean(L,8); Mat *k=lua_isnoneornil(L,9)?NULL:mat(L,9), *f=lua_isnoneornil(L,10)?NULL:mat(L,10); int only=lua_toboolean(L,11), val=(int)luaL_optinteger(L,12,1); if((k && (k->rows!=h || k->cols!=w)) || (f && (f->rows!=h || f->cols!=w || f->ch!=1))) return luaL_error(L,"image.cv.flood_fill: the mask must have the size of the matrix"); double c[MAXCH], lo[MAXCH], hi[MAXCH], seed[MAXCH]; list_arg(L,4,c,ch,0); list_arg(L,5,lo,ch,0); list_arg(L,6,hi,ch,0); if(x<0 || y<0 || x>=w || y>=h) return luaL_error(L,"image.cv.flood_fill: the seed point is outside");
    size_t n=(size_t)w*(size_t)h; unsigned char *seen=(unsigned char*)lua_newuserdatauv(L,n,0); int *stack=(int*)lua_newuserdatauv(L,n*sizeof(int),0); memset(seen,0,n); if(k) for(size_t i=0;i<n;i++) seen[i]=get_at(k,(int)(i/(size_t)w),(int)(i%(size_t)w),0)!=0; size_t top=0, count=0; for(int k=0;k<ch;k++) seed[k]=get_at(m,y,x,k); stack[top++]=y*w+x; seen[y*w+x]=1; int l=x, r=x, t=y, b=y;
    for(size_t i=0;i<top;i++){ int X=stack[i]%w, Y=stack[i]/w; if(!(i&65535) && moc_img_stop()) return moc_img_stop_error(L); count++; if(X<l) l=X; if(X>r) r=X; if(Y<t) t=Y; if(Y>b) b=Y;
        for(int v=-1;v<=1;v++) for(int u=-1;u<=1;u++){ if((!u && !v) || (!eight && u && v) || X+u<0 || Y+v<0 || X+u>=w || Y+v>=h || seen[(Y+v)*w+X+u]) continue; int ok=1; for(int k=0;k<ch && ok;k++){ double a=get_at(m,Y+v,X+u,k), z=fixed?seed[k]:get_at(m,Y,X,k); ok=a>=z-lo[k] && a<=z+hi[k]; } if(ok){ seen[(Y+v)*w+X+u]=1; stack[top++]=(Y+v)*w+X+u; } } }
    for(size_t i=0;i<top && !only;i++) dot(m,stack[i]%w,stack[i]/w,c);
    if(f){ double z=val; for(size_t i=0;i<top;i++) dot(f,stack[i]%w,stack[i]/w,&z); }
    lua_pushinteger(L,(lua_Integer)count); lua_pushinteger(L,l); lua_pushinteger(L,t); lua_pushinteger(L,r-l+1); lua_pushinteger(L,b-t+1); return 5;
}

/* ---------- searches ---------- */
static float *plane(lua_State *L, const Mat *m){ size_t n=(size_t)m->rows*(size_t)m->cols; float *f=(float*)lua_newuserdatauv(L,n*(size_t)m->ch*sizeof(float),0); for(size_t i=0;i<n;i++) for(int c=0;c<m->ch;c++) f[(size_t)c*n+i]=(float)get_at(m,(int)(i/(size_t)m->cols),(int)(i%(size_t)m->cols),c); return f; }
static int k_match(lua_State *L){                                           /* (image, template, method) -> float32 matrix; method: "sqdiff", "ccorr", "ccoeff", each also with "_normed" */
    static const char *const T[]={"sqdiff","sqdiff_normed","ccorr","ccorr_normed","ccoeff","ccoeff_normed",NULL}; Mat *a=mat(L,1), *b=mat(L,2); int t=luaL_checkoption(L,3,"ccoeff_normed",T), ch=a->ch, tw=b->cols, th=b->rows, w=a->cols-tw+1, h=a->rows-th+1; if(b->ch!=ch || b->type!=a->type || (a->type!=U8 && a->type!=F32)) return luaL_error(L,"image.cv.match_template: two uint8 or float32 matrices with the same channels expected"); if(w<1 || h<1) return luaL_error(L,"image.cv.match_template: the template is larger than the image");
    Mat *o=mat_new(L,h,w,1,F32); size_t tn=(size_t)tw*(size_t)th; float *f=plane(L,a), *g=plane(L,b), *num=(float*)(void*)o->data; double mean[MAXCH]={0}, energy=0, dev=0; for(int c=0;c<ch;c++){ for(size_t i=0;i<tn;i++){ double v=g[(size_t)c*tn+i]; mean[c]+=v; energy+=v*v; } mean[c]/=(double)tn; dev+=mean[c]*mean[c]*(double)tn; } dev=energy-dev;
    if(t>=4) for(int c=0;c<ch;c++) for(size_t i=0;i<tn;i++) g[(size_t)c*tn+i]-=(float)mean[c];
    if(t==5 && dev/(double)tn<2.2204460492503131e-16){ for(size_t i=0;i<(size_t)w*(size_t)h;i++) num[i]=1; lua_pushvalue(L,4); return 1; }                      /* a template of one colour: OpenCV answers 1 everywhere */
    int rc=shp_correlate_planes(f,a->cols,a->rows,g,tw,th,ch,moc_img_stop,num); if(rc) return rc==2?moc_img_stop_error(L):luaL_error(L,"image.cv: hết bộ nhớ"); if(t==2 || t==4){ lua_pushvalue(L,-3); return 1; }
    size_t rw=(size_t)a->cols+1; double *sq=room(L,rw*(size_t)(a->rows+1)), *sum=room(L,rw*(size_t)(a->rows+1)*(size_t)ch); memset(sq,0,rw*sizeof(double)); for(int c=0;c<ch;c++) memset(sum+(size_t)c*rw*(size_t)(a->rows+1),0,rw*sizeof(double)); size_t in=(size_t)a->rows*(size_t)a->cols;
    for(int y=0;y<a->rows;y++){ double q=0, s[MAXCH]={0}; double *Q=sq+rw*(size_t)(y+1); Q[0]=0; for(int c=0;c<ch;c++) sum[((size_t)c*(size_t)(a->rows+1)+(size_t)y+1)*rw]=0; for(int x=0;x<a->cols;x++){ for(int c=0;c<ch;c++){ double v=f[(size_t)c*in+(size_t)y*(size_t)a->cols+(size_t)x]; q+=v*v; s[c]+=v; double *S=sum+((size_t)c*(size_t)(a->rows+1)+(size_t)y+1)*rw; S[x+1]=S[(ptrdiff_t)x+1-(ptrdiff_t)rw]+s[c]; } Q[x+1]=Q[(ptrdiff_t)x+1-(ptrdiff_t)rw]+q; } }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ const double *Q=sq+rw*(size_t)y+x, *P=Q+rw*(size_t)th; double e=P[tw]-P[0]-Q[tw]+Q[0], n=num[(size_t)y*(size_t)w+(size_t)x], v; if(t==5) for(int c=0;c<ch;c++){ const double *S=sum+((size_t)c*(size_t)(a->rows+1)+(size_t)y)*rw+x, *R=S+rw*(size_t)th; double s=R[tw]-R[0]-S[tw]+S[0]; e-=s*s/(double)tn; }
        if(t<2) n=fmax(e-2*n+energy,0);
        double d=sqrt(fmax(e,0))*sqrt(t==5?dev:energy); if(t==0) v=n; else if(fabs(n)<d) v=n/d; else if(fabs(n)<d*1.125) v=n>0?1:-1; else v=t==1?1:0; num[(size_t)y*(size_t)w+(size_t)x]=(float)v; }
    lua_pushvalue(L,4); return 1;
}
static int k_segments(lua_State *L){                                        /* (edges, rho, theta, threshold, min length, max gap) -> { {x1, y1, x2, y2}, ... }: progressive probabilistic Hough transform */
    Mat *m=mat(L,1); double rho=luaL_checknumber(L,2), theta=luaL_checknumber(L,3); int need=(int)luaL_checkinteger(L,4), w=m->cols, h=m->rows; double len=luaL_optnumber(L,5,0), gap=luaL_optnumber(L,6,0); if(m->type!=U8 || m->ch!=1 || !(rho>0 && theta>0.0005)) return luaL_error(L,"image.cv.hough_lines_p: one uint8 channel and positive steps expected");
    int na=(int)rint(PI/theta), nr; double wide=rint(((double)(w+h)*2+1)/rho); size_t n=(size_t)w*(size_t)h, cnt=0; if(na<1 || na*wide>5e7) return luaL_error(L,"image.cv.hough_lines_p: the steps are too small"); nr=(int)wide+3;      /* three more than the library has: with a large step its rounded places lie outside */
    int *acc=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)na*(size_t)nr,0), *pts=(int*)lua_newuserdatauv(L,sizeof(int)*(n?n:1),0); unsigned char *on=(unsigned char*)lua_newuserdatauv(L,n,0); double *cs=room(L,(size_t)na*2);
    memset(acc,0,sizeof(int)*(size_t)na*(size_t)nr); for(int i=0;i<na;i++){ cs[2*i]=cos(i*theta)/rho; cs[2*i+1]=sin(i*theta)/rho; } for(size_t i=0;i<n;i++){ on[i]=m->data[i]!=0; if(on[i]) pts[cnt++]=(int)i; } lua_newtable(L); int out=lua_gettop(L), found=0; uint64_t seed=0xffffffffffffffffull;
    for(;cnt>0;cnt--){
        seed=(uint64_t)(uint32_t)seed*4164903690u+(seed>>32); size_t k=(uint32_t)seed%cnt; int p=pts[k], x=p%w, y=p/w; pts[k]=pts[cnt-1]; if(!on[p]) continue; if(!(cnt&1023) && moc_img_stop()) return moc_img_stop_error(L);
        int best=need-1, at=0; for(int a=0;a<na;a++){ int r=(int)rint(x*cs[2*a]+y*cs[2*a+1])+(nr-1)/2; int v=++acc[(size_t)a*(size_t)nr+(size_t)r]; if(best<v){ best=v; at=a; } } if(best<need) continue;
        double a=-cs[2*at+1], b=cs[2*at]; int64_t x0=x, y0=y, dx0, dy0; int flat=fabs(a)>fabs(b), end[2][2]={{x,y},{x,y}}; if(flat){ dx0=a>0?1:-1; dy0=(int)rint(b*65536/fabs(a)); y0=(y0<<16)+32768; } else { dy0=b>0?1:-1; dx0=(int)rint(a*65536/fabs(b)); x0=(x0<<16)+32768; }
        for(int k2=0;k2<2;k2++){ int g=0; int64_t X=x0, Y=y0, dx=k2?-dx0:dx0, dy=k2?-dy0:dy0; for(;;X+=dx,Y+=dy){ int i=(int)(flat?Y>>16:Y), j=(int)(flat?X:X>>16); if(j<0 || j>=w || i<0 || i>=h) break; if(on[(size_t)i*(size_t)w+(size_t)j]){ g=0; end[k2][0]=j; end[k2][1]=i; } else if(++g>gap) break; } }
        int good=abs(end[1][0]-end[0][0])>=len || abs(end[1][1]-end[0][1])>=len;
        for(int k2=0;k2<2;k2++){ int64_t X=x0, Y=y0, dx=k2?-dx0:dx0, dy=k2?-dy0:dy0; for(;;X+=dx,Y+=dy){ int i=(int)(flat?Y>>16:Y), j=(int)(flat?X:X>>16); unsigned char *q=on+(size_t)i*(size_t)w+j; if(*q){ if(good) for(int t=0;t<na;t++) acc[(size_t)t*(size_t)nr+(size_t)((int)rint(j*cs[2*t]+i*cs[2*t+1])+(nr-1)/2)]--; *q=0; } if(i==end[k2][1] && j==end[k2][0]) break; } }
        if(good){ lua_createtable(L,4,0); for(int i=0;i<4;i++){ lua_pushinteger(L,end[i>>1][i&1]); lua_rawseti(L,-2,i+1); } lua_rawseti(L,out,++found); }
    }
    lua_settop(L,out); return 1;
}
/* Circles by the gradient method of OpenCV 3.4 (modules/imgproc/src/hough.cpp): every border pixel votes along its gradient, the peaks are centres, the radius is the best supported group of 10 bins. */
static const int *circle_votes;                                              /* for qsort: the engine runs one script at a time */
static int by_votes(const void *a, const void *b){ int p=*(const int*)a, q=*(const int*)b, x=circle_votes[p], y=circle_votes[q]; return x!=y?(x>y?-1:1):p<q?-1:p>q; }
static int by_circle(const void *a, const void *b){ const float *p=(const float*)a, *q=(const float*)b; static const int order[4]={3,2,0,1}; for(int i=0;i<4;i++){ float x=p[order[i]], y=q[order[i]]; if(x!=y) return (x>y)==(i<2)?-1:1; } return 0; }
static int k_circles(lua_State *L){                                         /* (gray, borders, dp, distance, votes, smallest, largest radius or 0; -1: centres only) -> { {x, y, radius}, ... } */
    Mat *m=mat(L,1), *e=mat(L,2); float dp=fmaxf((float)luaL_checknumber(L,3),1.f), idp=1.f/dp, dist=(float)luaL_checknumber(L,4); int need=(int)rint(luaL_checknumber(L,5)), r0=(int)luaL_checkinteger(L,6), r1=(int)luaL_checkinteger(L,7), w=m->cols, h=m->rows, plain=r1<0;
    if(m->type!=U8 || m->ch!=1 || e->type!=U8 || e->ch!=1 || e->cols!=w || e->rows!=h) return luaL_error(L,"image.cv.hough_circles: one uint8 channel expected");
    if(r0<0) r0=0;
    if(r1<=0) r1=w>h?w:h; else if(r1<=r0) r1=r0>w+h?r0:r0+2;
    if(r0>w+h){ lua_newtable(L); return 1; }                                /* larger than the picture */
    if(r1>w+h) r1=w+h;
    int ac=(int)ceilf((float)w*idp), ar=(int)ceilf((float)h*idp), step=ac+2, bins=(int)rintf((float)(r1-r0)/dp*10); size_t cells=(size_t)step*(size_t)(ar+2), n=0; int *acc=(int*)lua_newuserdatauv(L,cells*sizeof(int),0); memset(acc,0,cells*sizeof(int));
    size_t most=0; for(size_t i=0;i<(size_t)w*(size_t)h;i++) most+=e->data[i]!=0;
    int *pts=(int*)lua_newuserdatauv(L,(2*most+2)*sizeof(int),0);
#define G(X,Y) ((int)m->data[(size_t)((Y)<0?0:(Y)>=h?h-1:(Y))*(size_t)w+(size_t)((X)<0?0:(X)>=w?w-1:(X))])
    for(int y=0;y<h;y++){
        check_stop(L,y);
        for(int x=0;x<w;x++){
            if(!e->data[(size_t)y*(size_t)w+(size_t)x]) continue;
            float vx=(float)(G(x+1,y-1)+2*G(x+1,y)+G(x+1,y+1)-G(x-1,y-1)-2*G(x-1,y)-G(x-1,y+1)), vy=(float)(G(x-1,y+1)+2*G(x,y+1)+G(x+1,y+1)-G(x-1,y-1)-2*G(x,y-1)-G(x+1,y-1)), mag=sqrtf(vx*vx+vy*vy); if(mag<1) continue;
            pts[2*n]=x; pts[2*n+1]=y; n++;
            int sx=(int)rintf(vx*idp*1024/mag), sy=(int)rintf(vy*idp*1024/mag), px=(int)rintf((float)x*idp*1024), py=(int)rintf((float)y*idp*1024);
            for(int side=0;side<2;side++,sx=-sx,sy=-sy){ int X=px+r0*sx, Y=py+r0*sy; for(int r=r0;r<=r1;r++,X+=sx,Y+=sy){ int a=X>>10, b=Y>>10; if(a<0 || b<0 || a>=ac || b>=ar) break; acc[(size_t)b*(size_t)step+(size_t)a]++; } }
        }
    }
#undef G
    lua_newtable(L); int out=lua_gettop(L); if(!n) return 1;
    size_t cnt=0; int *at=(int*)lua_newuserdatauv(L,(cells/2+1)*sizeof(int),0);
    for(int y=1;y<=ar;y++) for(int x=1;x<=ac;x++){ size_t i=(size_t)y*(size_t)step+(size_t)x; int v=acc[i]; if(v>need && v>acc[i-1] && v>=acc[i+1] && v>acc[i-(size_t)step] && v>=acc[i+(size_t)step]) at[cnt++]=(int)i; }
    circle_votes=acc; qsort(at,cnt,sizeof *at,by_votes);
    float *found=(float*)lua_newuserdatauv(L,(4*cnt+4)*sizeof(float),0), lo=(float)r0*(float)r0, hi=(float)r1*(float)r1; int *bin=(int*)lua_newuserdatauv(L,(size_t)(bins>0?bins:1)*sizeof(int),0), all=(double)n<(double)r1*r1; size_t got=0; double done=0;
    for(size_t c=0;c<cnt;c++){
        toil(L,&done,4.0*(double)n+bins);
        float cx=((float)(at[c]%step)+0.5f)*dp, cy=((float)(at[c]/step)+0.5f)*dp, best=0; int top=0, seen=0;
        if(plain){ float *q=found+4*got++; q[0]=cx; q[1]=cy; q[2]=0; q[3]=0; continue; }
        int x0=(int)(cx-(float)(r1+1)), x1=(int)(cx+(float)(r1+1)), y0=(int)(cy-(float)(r1+1)), y1=(int)(cy+(float)(r1+1)); memset(bin,0,(size_t)(bins>0?bins:1)*sizeof(int));
        for(size_t i=0;i<n;i++){ int x=pts[2*i], y=pts[2*i+1]; if(!all && (x<x0 || x>=x1 || y<y0 || y>=y1)) continue; float dx=cx-(float)x, dy=cy-(float)y, d=dx*dx+dy*dy; if(d<lo || d>hi) continue; int b=(int)rintf((sqrtf(d)-(float)r0)/dp*10); if(b>bins-1) b=bins-1; if(b<0) b=0; bin[b]++; seen=1; }
        for(int j=bins-1;j>0 && seen;j--) if(bin[j]){
            int from=j, sum=0; for(;j>from-10 && j>=0;j--) sum+=bin[j];
            float r=(float)(from+j)/2.f/10*dp+(float)r0; if((float)sum*best>=(float)top*r || (best<FLT_EPSILON && sum>=top)){ best=r; top=sum; }
        }
        if(top>need){ float *q=found+4*got++; q[0]=cx; q[1]=cy; q[2]=best; q[3]=(float)top; }
    }
    if(!plain) qsort(found,got,4*sizeof *found,by_circle);
    size_t kept=0; for(size_t i=0;i<got;i++){ float *q=found+4*i; int good=1; toil(L,&done,(double)kept); for(size_t k=0;k<kept && good;k++){ float dx=q[0]-found[4*k], dy=q[1]-found[4*k+1]; good=!(dx*dx+dy*dy<dist*dist); } if(good){ memmove(found+4*kept,q,4*sizeof *q); kept++; } }
    for(size_t i=0;i<kept;i++){ lua_createtable(L,0,3); static const char *const name[3]={"x","y","radius"}; for(int k=0;k<3;k++){ lua_pushnumber(L,found[4*i+(size_t)k]); lua_setfield(L,-2,name[k]); } lua_rawseti(L,out,(lua_Integer)i+1); }
    lua_settop(L,out); return 1;
}
static const float *corner_map;                                              /* for qsort: the engine runs one script at a time */
static int by_corner(const void *a, const void *b){ int p=*(const int*)a, q=*(const int*)b; float x=corner_map[p], y=corner_map[q]; return x>y?-1:x<y?1:q-p; }
static int k_corners(lua_State *L){                                         /* (gray, how many, quality, min distance, block, mask, harris?, k) -> { {x, y}, ... } */
    Mat *m=mat(L,1), *k=lua_isnoneornil(L,6)?NULL:mat(L,6); int most=(int)luaL_checkinteger(L,2), block=(int)luaL_optinteger(L,5,3), w=m->cols, h=m->rows, harris=lua_toboolean(L,7); double quality=luaL_checknumber(L,3), dist=luaL_checknumber(L,4), hk=luaL_optnumber(L,8,0.04); if(m->ch!=1 || block<1 || block>31) return luaL_error(L,"image.cv.good_features_to_track: one channel expected"); size_t n=(size_t)w*(size_t)h;
    float *g=plane(L,m), *cov=(float*)lua_newuserdatauv(L,3*n*sizeof(float),0), *e=(float*)lua_newuserdatauv(L,n*sizeof(float),0); int *idx=(int*)lua_newuserdatauv(L,n*sizeof(int),0); double scale=1.0/(4*block); if(m->type==U8) scale/=255;
#define G(X,Y) g[(size_t)border(Y,h,REFLECT101)*(size_t)w+(size_t)border(X,w,REFLECT101)]
    for(int y=0;y<h;y++){ check_stop(L,y); for(int x=0;x<w;x++){ double dx=(G(x+1,y-1)+2*G(x+1,y)+G(x+1,y+1)-G(x-1,y-1)-2*G(x-1,y)-G(x-1,y+1))*scale, dy=(G(x-1,y+1)+2*G(x,y+1)+G(x+1,y+1)-G(x-1,y-1)-2*G(x,y-1)-G(x+1,y-1))*scale; float *c=cov+3*((size_t)y*(size_t)w+(size_t)x); c[0]=(float)(dx*dx); c[1]=(float)(dx*dy); c[2]=(float)(dy*dy); } }
    double top=0; for(int y=0;y<h;y++){ check_stop(L,y); for(int x=0;x<w;x++){ double a=0, b=0, c=0; for(int v=0;v<block;v++) for(int u=0;u<block;u++){ const float *q=cov+3*((size_t)border(y+v-block/2,h,REFLECT101)*(size_t)w+(size_t)border(x+u-block/2,w,REFLECT101)); a+=q[0]; b+=q[1]; c+=q[2]; } double r=harris?a*c-b*b-hk*(a+c)*(a+c):(a/2+c/2)-sqrt((a/2-c/2)*(a/2-c/2)+b*b); e[(size_t)y*(size_t)w+(size_t)x]=(float)r; if((!k || get_at(k,y,x,0)!=0) && r>top) top=r; } }
    size_t cnt=0; for(int y=1;y<h-1;y++) for(int x=1;x<w-1;x++){ size_t i=(size_t)y*(size_t)w+(size_t)x; float v=e[i]; if(!(v>top*quality) || v==0 || (k && get_at(k,y,x,0)==0)) continue; int peak=1; for(int dy=-1;dy<=1 && peak;dy++) for(int dx=-1;dx<=1;dx++) if(e[(size_t)(y+dy)*(size_t)w+(size_t)(x+dx)]>v){ peak=0; break; } if(peak) idx[cnt++]=(int)i; }
    corner_map=e; qsort(idx,cnt,sizeof *idx,by_corner); int kept=0; for(size_t i=0;i<cnt && (most<=0 || kept<most);i++){ int x=idx[i]%w, y=idx[i]/w, near=0; if(!(i&1023) && moc_img_stop()) return moc_img_stop_error(L); for(int j=0;j<kept && !near && dist>=1;j++){ double dx=x-idx[j]%w, dy=y-idx[j]/w; near=dx*dx+dy*dy<dist*dist; } if(!near) idx[kept++]=idx[i]; }
    lua_createtable(L,kept,0); for(int i=0;i<kept;i++){ lua_createtable(L,0,2); lua_pushinteger(L,idx[i]%w); lua_setfield(L,-2,"x"); lua_pushinteger(L,idx[i]/w); lua_setfield(L,-2,"y"); lua_rawseti(L,-2,i+1); } return 1;
#undef G
}
static int k_phase(lua_State *L){                                           /* (a, b, window) -> x, y, response. Sides are padded with zeros to powers of two */
    Mat *a=mat(L,1), *b=mat(L,2), *k=lua_isnoneornil(L,3)?NULL:mat(L,3); if(a->ch!=1 || b->ch!=1 || a->rows!=b->rows || a->cols!=b->cols || (k && (k->rows!=a->rows || k->cols!=a->cols))) return luaL_error(L,"image.cv.phase_correlate: matrices of one channel and the same size expected"); int w=2, h=2; while(w<a->cols) w*=2; while(h<a->rows) h*=2; size_t n=(size_t)w*(size_t)h; if(n>1u<<24) return luaL_error(L,"image.cv.phase_correlate: too large");
    double *v=room(L,2*n), *col=room(L,16*(size_t)h), *tw=room(L,(size_t)w), *th=room(L,(size_t)h); memset(v,0,2*n*sizeof(double)); shp_twiddle(tw,w); shp_twiddle(th,h); for(int y=0;y<a->rows;y++) for(int x=0;x<a->cols;x++){ double f=k?get_at(k,y,x,0):1; v[2*((size_t)y*(size_t)w+(size_t)x)]=get_at(a,y,x,0)*f; v[2*((size_t)y*(size_t)w+(size_t)x)+1]=get_at(b,y,x,0)*f; }
    shp_fft2(v,w,h,tw,th,h,-1,col); double *c=room(L,2*n); for(int y=0;y<h;y++) for(int x=0;x<w;x++){ size_t i=(size_t)y*(size_t)w+(size_t)x, j=(size_t)((h-y)%h)*(size_t)w+(size_t)((w-x)%w); double p=v[2*i], q=v[2*i+1], r=v[2*j], s=v[2*j+1], ar=(p+r)/2, ai=(q-s)/2, br=(q+s)/2, bi=(r-p)/2, re=ar*br+ai*bi, im=ai*br-ar*bi, d=sqrt(re*re+im*im); c[2*i]=d>DBL_EPSILON?re/d:0; c[2*i+1]=d>DBL_EPSILON?im/d:0; }
    shp_fft2(c,w,h,tw,th,h,1,col); size_t best=0; for(size_t i=1;i<n;i++) if(c[2*i]>c[2*best]) best=i; int px=(int)(best%(size_t)w), py=(int)(best/(size_t)w); double sx=0, sy=0, s=0; for(int dy=-2;dy<=2;dy++) for(int dx=-2;dx<=2;dx++){ double z=c[2*((size_t)((py+dy+h)%h)*(size_t)w+(size_t)((px+dx+w)%w))]; sx+=dx*z; sy+=dy*z; s+=z; }
    double X=px+(s!=0?sx/s:0), Y=py+(s!=0?sy/s:0); if(X>w/2.0) X-=w; if(Y>h/2.0) Y-=h; lua_pushnumber(L,-X); lua_pushnumber(L,-Y); lua_pushnumber(L,s/(double)n); return 3;
}
#include "image_geom.h"
#include "image_paddle.h"
static const luaL_Reg K[] = {
    {"gray",k_gray}, {"circles",k_circles}, {"text",k_text}, {"text_width",k_text_width},
    {"net",k_net}, {"net_run",k_net_run}, {"net_bits",k_net_bits}, {"net_read",k_net_read}, {"net_grow",k_net_grow}, {"net_object",k_net_object},
    {"new",k_new}, {"info",k_info}, {"get",k_get}, {"set",k_set}, {"from_image",k_from_image}, {"to_image",k_to_image}, {"convert",k_convert}, {"table",k_table}, {"fill",k_fill}, {"destroy",mat_gc}, {"entry",k_entry}, {"assign",k_assign}, {"view",k_view}, {"step",k_step},
    {"arith",k_arith}, {"range",k_range}, {"threshold",k_threshold}, {"filter",k_filter}, {"adaptive",k_adaptive}, {"median",k_median}, {"bilateral",k_bilateral}, {"morph",k_morph}, {"canny",k_canny}, {"lut",k_lut}, {"clahe",k_clahe}, {"distance",k_distance},
    {"resize",k_resize}, {"warp",k_warp}, {"sub_pix",k_sub_pix}, {"remap",k_remap}, {"warp_map",k_warp_map}, {"remap_map",k_remap_map}, {"resize_exact",k_resize_exact}, {"resize_map",k_resize_map}, {"turn",k_turn}, {"border",k_border}, {"concat",k_concat}, {"crop",k_crop}, {"pick",k_pick}, {"merge",k_merge}, {"insert",k_insert}, {"color",k_color},
    {"stats",k_stats}, {"nonzero",k_nonzero}, {"hist",k_hist}, {"reduce",k_reduce}, {"components",k_components}, {"contours",k_contours}, {"fill_polys",k_fill_polys}, {"path",k_path}, {"circle",k_circle}, {"flood",k_flood},
    {"match",k_match}, {"segments",k_segments}, {"corners",k_corners}, {"phase",k_phase}, {"min_rect",k_min_rect}, {"hull",k_hull}, {"corners4",k_corners4}, {"min_circle",k_min_circle}, {"rect_meet",k_rect_meet}, {"convex_meet",k_convex_meet}, {"fit_line",k_fit_line}, {"triangle",k_triangle}, {"approx",k_approx}, {"moments",k_moments}, {"hu",k_hu}, {"overlap",k_overlap}, {NULL,NULL}};
static int mat_tostring(lua_State *L){ Mat *m=(Mat*)luaL_checkudata(L,1,MAT_MT); if(m->data) lua_pushfstring(L,"cv.mat(%dx%dx%d %s)",m->cols,m->rows,m->ch,TYPE[m->type]); else lua_pushliteral(L,"cv.mat(destroyed)"); return 1; }
int moc_lua_entry(lua_State *L){ return k_entry(L); }                       /* for image.c */
int moc_lua_inside(lua_State *L){ if(lua_tocfunction(L,1)!=entered) return 0; lua_getupvalue(L,1,1); return 1; }      /* (C function made by moc_lua_entry) -> the function in it */
/* -> table of kernels; methods for matrices are set by image_cv.lua through the table at "methods" */
int moc_image_cv_kernels(lua_State *L){
    luaL_newlib(L,K); if(luaL_newmetatable(L,MAT_MT)){ lua_pushcfunction(L,mat_gc); lua_setfield(L,-2,"__gc"); lua_pushcfunction(L,mat_tostring); lua_setfield(L,-2,"__tostring");
        /* what getmetatable gives: the table of the methods, so scripts can add their own; it does not lead to __gc */
        lua_newtable(L); lua_pushvalue(L,-1); lua_setfield(L,-2,"__index"); lua_pushliteral(L,MAT_MT); lua_setfield(L,-2,"__name"); lua_pushcfunction(L,mat_tostring); lua_setfield(L,-2,"__tostring"); lua_pushvalue(L,-1); lua_setfield(L,-3,"__metatable"); lua_setfield(L,-2,"__index"); }
    lua_getfield(L,-1,"__index"); lua_setfield(L,-3,"methods");
    lua_pop(L,1); return 1;
}
