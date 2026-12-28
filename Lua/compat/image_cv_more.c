/* More of image.cv (Lua side: image_cv_more.lua): constructors of matrices, linear filters, Hough lines, back projection, corners, hashes, watershed and the pixel part of the picture
   formats. Own code after OpenCV's public documentation and the published descriptions of the algorithms; what the original answers is in tests/compat/observed_cv_more.lua.
   New matrices are made by image_cv.c (its `new`, the upvalue of every function here), so the memory of matrices is counted in one place. */
#pragma STDC FP_CONTRACT OFF
#include "compat.h"
#include "ImageObject.h"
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
#include "image_cv_view.h"

static Mat *mat_any(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,MAT_MT); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); return m; }
static Mat *mat(lua_State *L, int i){ Mat *m=mat_any(L,i); if(m->rows<1 || m->cols<1) luaL_argerror(L,i,"the cv.mat has no elements"); return m; }
static Mat *mat_new(lua_State *L, int rows, int cols, int ch, int type){     /* pushes it */
    lua_pushvalue(L,lua_upvalueindex(1)); lua_pushinteger(L,rows); lua_pushinteger(L,cols); lua_pushinteger(L,ch); lua_pushstring(L,TYPE[type]); lua_call(L,4,1); return mat(L,-1);
}
static void *room(lua_State *L, size_t n){ return lua_newuserdatauv(L,n?n:1,0); }
static void check_stop(lua_State *L, int y){ if(!(y&63) && moc_img_stop()) moc_img_stop_error(L); }
/* The same where one row can be a lot of work: `done` adds up the steps since the last look. */
static void toil(lua_State *L, double *done, double steps){ if((*done+=steps)>=3e7){ *done=0; if(moc_img_stop()) moc_img_stop_error(L); } }
static double rd(const Mat *m, size_t i){
    switch(m->type){ case U8: return m->data[i]; case S8: return ((int8_t*)m->data)[i]; case U16: return ((uint16_t*)(void*)m->data)[i]; case S16: return ((int16_t*)(void*)m->data)[i];
        case S32: return ((int32_t*)(void*)m->data)[i]; case F32: return ((float*)(void*)m->data)[i]; default: return ((double*)(void*)m->data)[i]; }
}
/* away: exactly half goes away from zero (values a script hands over); otherwise to the even number, as OpenCV rounds results. */
static void wr(Mat *m, size_t i, double v, int away){
    static const double LO[5]={0,-128,0,-32768,-2147483648.0}, HI[5]={255,127,65535,32767,2147483647.0};
    if(m->type==F32){ ((float*)(void*)m->data)[i]=(float)v; return; } if(m->type==F64){ ((double*)(void*)m->data)[i]=v; return; }
    double x=v!=v?0:away?(v<0?-floor(-v+0.5):floor(v+0.5)):rint(v); if(x<LO[m->type]) x=LO[m->type]; if(x>HI[m->type]) x=HI[m->type];
    switch(m->type){ case U8: m->data[i]=(uint8_t)x; break; case S8: ((int8_t*)m->data)[i]=(int8_t)x; break; case U16: ((uint16_t*)(void*)m->data)[i]=(uint16_t)x; break; case S16: ((int16_t*)(void*)m->data)[i]=(int16_t)x; break; default: ((int32_t*)(void*)m->data)[i]=(int32_t)x; }
}
static size_t count_of(const Mat *m){ return (size_t)m->rows*(size_t)m->cols*(size_t)m->ch; }

/* ---------- values of a matrix ---------- */
static int n_fill(lua_State *L){                                            /* (matrix, list) -> nothing, or the type of the first value that is no number */
    Mat *m=mat(L,1); luaL_checktype(L,2,LUA_TTABLE); size_t n=count_of(m);
    for(size_t i=0;i<n;i++){ if(!(i&0xffff) && moc_img_stop()) return moc_img_stop_error(L); lua_geti(L,2,(lua_Integer)i+1); if(!lua_isnumber(L,-1)){ lua_pushstring(L,luaL_typename(L,-1)); return 1; } wr(m,i,lua_tonumber(L,-1),1); lua_pop(L,1); }
    wrote(m,0,0); return 0;
}
static int n_bytes(lua_State *L){ Mat *m=mat_any(L,1); lua_pushlstring(L,(const char*)m->data,count_of(m)*SIZE[m->type]); return 1; }
static int n_from_bytes(lua_State *L){ Mat *m=mat_any(L,1); size_t n; const char *s=luaL_checklstring(L,2,&n); if(n!=count_of(m)*SIZE[m->type]) return luaL_error(L,"image.cv: byte count"); memcpy(m->data,s,n); wrote(m,0,0); return 0; }
static int n_put(lua_State *L){                                             /* (matrix, row, column, channel, value) */
    Mat *m=mat(L,1); lua_Integer y=luaL_checkinteger(L,2), x=luaL_checkinteger(L,3), c=luaL_checkinteger(L,4); if(y<0 || x<0 || c<0 || y>=m->rows || x>=m->cols || c>=m->ch) return luaL_error(L,"cv.mat: index out of range");
    size_t i=((size_t)y*(size_t)m->cols+(size_t)x)*(size_t)m->ch+(size_t)c; wr(m,i,luaL_checknumber(L,5),1); wrote(m,i*SIZE[m->type],SIZE[m->type]); return 0;
}
static int n_swap16(lua_State *L){ size_t n; const char *s=luaL_checklstring(L,1,&n); luaL_Buffer b; char *o=luaL_buffinitsize(L,&b,n); for(size_t i=0;i+1<n;i+=2){ o[i]=s[i+1]; o[i+1]=s[i]; } if(n&1) o[n-1]=s[n-1]; luaL_pushresultsize(&b,n); return 1; }

/* ---------- linear filter with a kernel of any shape ---------- */
enum { B_CONSTANT, B_REPLICATE, B_REFLECT, B_REFLECT101 };
static int edge(int p, int n, int b){
    if((unsigned)p<(unsigned)n) return p; if(b==B_CONSTANT) return -1; if(n==1) return 0; if(b==B_REPLICATE) return p<0?0:n-1;
    int d=b==B_REFLECT101, t=2*(n-d); p%=t; if(p<0) p+=t;
    return p<n?p:t-1+d-p;
}
static int n_filter(lua_State *L){                                          /* (src, kernel, type of the result, border, delta, anchor x, anchor y) -> matrix; the kernel is laid on as it is (correlation) */
    static const char *const B[]={"constant","replicate","reflect","reflect101",NULL};
    Mat *m=mat(L,1), *k=mat(L,2); int type=luaL_checkoption(L,3,NULL,TYPE), b=luaL_checkoption(L,4,NULL,B); double delta=luaL_checknumber(L,5); int kw=k->cols, kh=k->rows, ax=(int)luaL_checkinteger(L,6), ay=(int)luaL_checkinteger(L,7), w=m->cols, h=m->rows, ch=m->ch;
    if(k->ch!=1 || kw>4097 || kh>4097 || ax<0 || ay<0 || ax>=kw || ay>=kh) return luaL_error(L,"image.cv: invalid kernel");
    Mat *o=mat_new(L,h,w,ch,type); int top=lua_gettop(L); size_t n=(size_t)w*(size_t)ch; double *kv=(double*)room(L,sizeof(double)*(size_t)kw*(size_t)kh), *rows=(double*)room(L,sizeof(double)*n*(size_t)kh), *out=(double*)room(L,sizeof(double)*n);
    int *at=(int*)room(L,sizeof(int)*(size_t)(w+kw)), *have=(int*)room(L,sizeof(int)*(size_t)kh);
    for(size_t i=0;i<(size_t)kw*(size_t)kh;i++) kv[i]=rd(k,i); for(int i=0;i<w+kw;i++) at[i]=edge(i-ax,w,b); double done=0;
    for(int y=0;y<h;y++){
        check_stop(L,y); for(size_t i=0;i<n;i++) out[i]=delta;
        for(int j=0;j<kh;j++){
            int s=edge(y+j-ay,h,b); have[j]=s; if(s<0) continue; toil(L,&done,2.0*(double)n); double *r=rows+(size_t)j*n; size_t from=(size_t)s*n; for(size_t i=0;i<n;i++) r[i]=rd(m,from+i);
        }
        for(int j=0;j<kh;j++){ if(have[j]<0) continue; const double *r=rows+(size_t)j*n; for(int i=0;i<kw;i++){ double f=kv[(size_t)j*(size_t)kw+(size_t)i]; if(f==0) continue; toil(L,&done,2.0*(double)n);
            for(int x=0;x<w;x++){ int p=at[x+i]; if(p<0) continue; const double *q=r+(size_t)p*(size_t)ch; double *t=out+(size_t)x*(size_t)ch; for(int c=0;c<ch;c++) t[c]+=f*q[c]; } } }
        size_t to=(size_t)y*n; for(size_t i=0;i<n;i++) wr(o,to+i,out[i],0);
    }
    lua_settop(L,top); return 1;
}

/* (src, kernel along a row, kernel along a column, type of the result, border, delta, anchor x, anchor y, how) -> matrix. how 0: the lines are filtered into float32 (float64 when the source or the
   result is float64) and the columns from those, as OpenCV does it; how 1: kernels of 1/256 steps on bytes, exact, where the half goes to the even number in the blocks of four values of a line and up in the rest. */
static int n_sepfilter(lua_State *L){
    static const char *const B[]={"constant","replicate","reflect","reflect101",NULL};
    Mat *m=mat(L,1); luaL_checktype(L,2,LUA_TTABLE); luaL_checktype(L,3,LUA_TTABLE); int type=luaL_checkoption(L,4,NULL,TYPE), b=luaL_checkoption(L,5,NULL,B); double delta=luaL_checknumber(L,6);
    int kw=(int)lua_rawlen(L,2), kh=(int)lua_rawlen(L,3), ax=(int)luaL_checkinteger(L,7), ay=(int)luaL_checkinteger(L,8), fixed=(int)luaL_optinteger(L,9,0), w=m->cols, h=m->rows, ch=m->ch, wide=fixed || m->type==F64 || type==F64;
    if(kw<1 || kh<1 || kw>4097 || kh>4097 || ax<0 || ay<0 || ax>=kw || ay>=kh) return luaL_error(L,"image.cv: invalid kernel");
    Mat *o=mat_new(L,h,w,ch,type); int top=lua_gettop(L); size_t n=(size_t)w*(size_t)ch; double *kx=(double*)room(L,sizeof(double)*(size_t)kw), *ky=(double*)room(L,sizeof(double)*(size_t)kh), *line=(double*)room(L,sizeof(double)*n), *rows=(double*)room(L,sizeof(double)*n*(size_t)kh), *out=(double*)room(L,sizeof(double)*n);
    int *at=(int*)room(L,sizeof(int)*(size_t)(w+kw)), *have=(int*)room(L,sizeof(int)*(size_t)kh);
    for(int i=0;i<kw;i++){ lua_rawgeti(L,2,i+1); kx[i]=wide?lua_tonumber(L,-1):(double)(float)lua_tonumber(L,-1); lua_pop(L,1); } for(int i=0;i<kh;i++){ lua_rawgeti(L,3,i+1); ky[i]=wide?lua_tonumber(L,-1):(double)(float)lua_tonumber(L,-1); lua_pop(L,1); }
    for(int i=0;i<w+kw;i++) at[i]=edge(i-ax,w,b);
    double done=0;
    for(int y=0;y<h;y++){
        check_stop(L,y);
        for(int j=0;j<kh;j++){
            int s=edge(y+j-ay,h,b); have[j]=s; if(s<0) continue; size_t from=(size_t)s*n; for(size_t i=0;i<n;i++) line[i]=rd(m,from+i); double *r=rows+(size_t)j*n;
            for(int x=0;x<w;x++){ if(!(x&63)) toil(L,&done,64.0*kw*ch); for(int c=0;c<ch;c++){ double t=0; for(int i=0;i<kw;i++){ int q=at[x+i]; if(q<0) continue; double v=kx[i]*line[(size_t)q*(size_t)ch+(size_t)c]; if(wide) t+=v; else t=(double)((float)t+(float)v); } r[(size_t)x*(size_t)ch+(size_t)c]=t; } }
        }
        for(size_t i=0;i<n;i++){ if(!(i&63)) toil(L,&done,64.0*kh); double t=0; int first=1; for(int j=0;j<kh;j++){ double v=have[j]<0?0:ky[j]*rows[(size_t)j*n+i]; if(wide) t+=v; else t=(double)((float)t+(float)v); if(first){ if(wide) t+=delta; else t=(double)((float)t+(float)delta); first=0; } } out[i]=t; }
        size_t to=(size_t)y*n; for(size_t i=0;i<n;i++){ double v=out[i]; if(fixed && i>=(n&~(size_t)3)) v=floor(v+0.5); wr(o,to+i,v,0); }
    }
    lua_settop(L,top); return 1;
}

/* ---------- lines through the points of a picture (the standard Hough transform) ---------- */
static const int *hough_votes;
static int by_votes(const void *a, const void *b){ int p=*(const int*)a, q=*(const int*)b; return hough_votes[p]>hough_votes[q]?-1:hough_votes[p]<hough_votes[q]?1:p<q?-1:p>q; }
static int n_hough(lua_State *L){                                           /* (bytes of one channel, rho, theta, threshold) -> { { rho =, theta = }, ... }, most votes first */
    Mat *m=mat(L,1); float rho=(float)luaL_checknumber(L,2), theta=(float)luaL_checknumber(L,3); int threshold=(int)luaL_checkinteger(L,4), w=m->cols, h=m->rows; if(m->type!=U8 || m->ch!=1) return luaL_error(L,"image.cv.hough_lines: bytes of one channel expected");
    double na=rint(PI/(double)theta), nr=rint((double)(2*(w+h)+1)/(double)rho); if(!(na>=1 && nr>=1 && (na+2)*(nr+2)<=(double)(1<<26))) return luaL_error(L,"image.cv.hough_lines: rho or theta too small");
    int numangle=(int)na, numrho=(int)nr; size_t cells=(size_t)(numangle+2)*(size_t)(numrho+2); float irho=1/rho;
    int *accum=(int*)room(L,cells*sizeof(int)); memset(accum,0,cells*sizeof(int)); float *sn=(float*)room(L,sizeof(float)*(size_t)numangle), *cs=(float*)room(L,sizeof(float)*(size_t)numangle);
    float ang=0; for(int n=0;n<numangle;ang+=theta,n++){ sn[n]=(float)(sin((double)ang)*irho); cs[n]=(float)(cos((double)ang)*irho); }
    double done=0; for(int i=0;i<h;i++){ check_stop(L,i); const unsigned char *p=m->data+(size_t)i*(size_t)w; for(int j=0;j<w;j++) if(p[j]){ toil(L,&done,2.0*numangle); for(int n=0;n<numangle;n++){ float a=(float)j*cs[n], b=(float)i*sn[n], s=a+b; int r=(int)lrint((double)s)+(numrho-1)/2; if(r>=0 && r<numrho) accum[(size_t)(n+1)*(size_t)(numrho+2)+(size_t)r+1]++; } } }
    size_t found=0; for(int pass=0;pass<2;pass++){ int *list=pass?(int*)room(L,sizeof(int)*found):NULL; size_t k=0;
        for(int r=0;r<numrho;r++) for(int n=0;n<numangle;n++){ size_t base=(size_t)(n+1)*(size_t)(numrho+2)+(size_t)r+1; int v=accum[base];
            if(v>threshold && v>accum[base-1] && v>=accum[base+1] && v>accum[base-(size_t)numrho-2] && v>=accum[base+(size_t)numrho+2]){ if(list) list[k]=(int)base; k++; } }
        if(!pass){ found=k; continue; }
        hough_votes=accum; qsort(list,found,sizeof *list,by_votes); lua_createtable(L,(int)(found<INT_MAX?found:0),0); double scale=1./(numrho+2);
        for(size_t i=0;i<found;i++){ int idx=list[i], n=(int)floor(idx*scale)-1, r=idx-(n+1)*(numrho+2)-1; float half=(float)(numrho-1)*0.5f, lr=((float)r-half)*rho, la=(float)n*theta;
            lua_createtable(L,0,2); lua_pushnumber(L,lr); lua_setfield(L,-2,"rho"); lua_pushnumber(L,la); lua_setfield(L,-2,"theta"); lua_rawseti(L,-2,(lua_Integer)i+1); }
    }
    return 1;
}

/* ---------- back projection of a histogram ---------- */
static int n_backproject(lua_State *L){                                     /* (src, histogram float32, c0, low0, high0[, c1, low1, high1], scale at 9) -> matrix of one channel, of the kind of src */
    Mat *m=mat(L,1), *hst=mat(L,2); int two=!lua_isnoneornil(L,6), c[2]={(int)luaL_checkinteger(L,3),two?(int)luaL_checkinteger(L,6):0}; double scale=luaL_checknumber(L,9), a[2], b[2]; int size[2];
    if(hst->type!=F32 || hst->ch!=1 || c[0]<0 || c[1]<0 || c[0]>=m->ch || c[1]>=m->ch) return luaL_error(L,"image.cv.calc_back_project: invalid histogram or channel");
    size[0]=two?hst->rows:hst->rows*hst->cols; size[1]=two?hst->cols:1;
    for(int i=0;i<=two;i++){ double lo=(double)(float)luaL_checknumber(L,4+3*i), hi=(double)(float)luaL_checknumber(L,5+3*i); a[i]=size[i]/(hi-lo); b[i]=-a[i]*lo; }
    Mat *o=mat_new(L,m->rows,m->cols,1,m->type); const float *hv=(const float*)(const void*)hst->data; size_t n=(size_t)m->rows*(size_t)m->cols;
    for(size_t p=0;p<n;p++){ if(!(p&0xffff) && moc_img_stop()) return moc_img_stop_error(L); double v=0, f0=floor(rd(m,p*(size_t)m->ch+(size_t)c[0])*a[0]+b[0]), f1=two?floor(rd(m,p*(size_t)m->ch+(size_t)c[1])*a[1]+b[1]):0;
        if(f0>=0 && f0<size[0] && f1>=0 && f1<size[1]) v=(double)hv[(size_t)f0*(size_t)size[1]+(size_t)f1]*scale; wr(o,p,v,0); }
    return 1;
}

/* ---------- corners to a fraction of a pixel ---------- */
static float pix(const Mat *m, int x, int y){ if(x<0) x=0; else if(x>=m->cols) x=m->cols-1; if(y<0) y=0; else if(y>=m->rows) y=m->rows-1; size_t i=(size_t)y*(size_t)m->cols+(size_t)x; return m->type==U8?(float)m->data[i]:((const float*)(const void*)m->data)[i]; }
static void patch(const Mat *m, int W, int H, float cx, float cy, float *dst){      /* W x H values around (cx, cy), between the pixels in proportion, the border repeated */
    if(!(fabsf(cx)<1e8f)) cx=-1e8f; if(!(fabsf(cy)<1e8f)) cy=-1e8f; cx-=(float)(W-1)*0.5f; cy-=(float)(H-1)*0.5f;      /* far outside, or no number: the border */ int ix=(int)floorf(cx), iy=(int)floorf(cy); float a=cx-(float)ix, b=cy-(float)iy, a11=(1.f-a)*(1.f-b), a12=a*(1.f-b), a21=(1.f-a)*b, a22=a*b;
    for(int i=0;i<H;i++) for(int j=0;j<W;j++){ float s=pix(m,ix+j,iy+i)*a11; s+=pix(m,ix+j+1,iy+i)*a12; s+=pix(m,ix+j,iy+i+1)*a21; s+=pix(m,ix+j+1,iy+i+1)*a22; dst[i*W+j]=s; }
}
static int n_subpix(lua_State *L){                                          /* (gray bytes or float32, { x1, y1, ... }, half window, iterations, epsilon) -> { x1, y1, ... } */
    Mat *m=mat(L,1); luaL_checktype(L,2,LUA_TTABLE); int win=(int)luaL_checkinteger(L,3), iters=(int)luaL_checkinteger(L,4); double eps=luaL_checknumber(L,5); size_t count=lua_rawlen(L,2)/2;
    if((m->type!=U8 && m->type!=F32) || m->ch!=1 || win<1 || win>1000 || m->cols<win*2+5 || m->rows<win*2+5) return luaL_error(L,"image.cv.corner_sub_pix: invalid picture or window");
    if(iters<1) iters=1; if(iters>100) iters=100; if(!(eps>0)) eps=0; eps*=eps; int ww=win*2+1, W=ww+2;
    float *mask=(float*)room(L,sizeof(float)*(size_t)ww*(size_t)ww), *buf=(float*)room(L,sizeof(float)*(size_t)W*(size_t)W);
    for(int i=0;i<ww;i++){ double y=(double)(i-win)/win, vy=exp(-y*y); for(int j=0;j<ww;j++){ double x=(double)(j-win)/win; mask[i*ww+j]=(float)(vy*exp(-x*x)); } }
    lua_createtable(L,(int)(2*count<INT_MAX?2*count:0),0); double done=0;
    for(size_t p=0;p<count;p++){
        toil(L,&done,1000);
        lua_rawgeti(L,2,(lua_Integer)(2*p+1)); lua_rawgeti(L,2,(lua_Integer)(2*p+2)); float tx=(float)lua_tonumber(L,-2), ty=(float)lua_tonumber(L,-1), x=tx, y=ty; lua_pop(L,2); int iter=0; double err=0;
        do{
            double a=0, b=0, c=0, bb1=0, bb2=0; toil(L,&done,16.0*W*W); patch(m,W,W,x,y,buf);
            for(int i=0;i<ww;i++){ const float *s=buf+(size_t)(i+1)*(size_t)W+1; double py=i-win; for(int j=0;j<ww;j++){ double k=mask[i*ww+j], gx=s[j+1]-s[j-1], gy=s[j+W]-s[j-W], gxx=gx*gx*k, gxy=gx*gy*k, gyy=gy*gy*k, px=j-win; a+=gxx; b+=gxy; c+=gyy; bb1+=gxx*px+gxy*py; bb2+=gxy*px+gyy*py; } }
            double det=a*c-b*b; if(fabs(det)<=DBL_EPSILON*DBL_EPSILON) break; double scale=1.0/det;
            float nx=(float)(x+c*scale*bb1-b*scale*bb2), ny=(float)(y-b*scale*bb1+a*scale*bb2); err=(double)(nx-x)*(nx-x)+(double)(ny-y)*(ny-y); x=nx; y=ny;
            if(x<0 || x>=(float)m->cols || y<0 || y>=(float)m->rows) break;
        }while(++iter<iters && err>eps);
        if(fabsf(x-tx)>(float)win || fabsf(y-ty)>(float)win){ x=tx; y=ty; }                 /* too far: it did not settle, the point stays */
        lua_pushnumber(L,x); lua_rawseti(L,-2,(lua_Integer)(2*p+1)); lua_pushnumber(L,y); lua_rawseti(L,-2,(lua_Integer)(2*p+2));
    }
    return 1;
}

/* ---------- hashes of pictures ---------- */
/* Bytes to another size between the pixels in proportion, with whole numbers only (weights of 1/256, the half goes up), so every machine gives the same picture: OpenCV's INTER_LINEAR_EXACT. */
static void exact_axis(int src, int dst, int *at, int *w1){
    double scale=1.0/((double)dst/(double)src);
    for(int i=0;i<dst;i++){ double f=(double)i+0.5; f=scale*f; f=f-0.5; int k=(int)floor(f); if(k>=0 && src>1){ if(k<src-1){ at[i]=k; w1[i]=(int)rint((f-(double)k)*256); } else { at[i]=src-1; w1[i]=0; } } else { at[i]=0; w1[i]=0; } }
}
static int n_resize_exact(lua_State *L){                                    /* (bytes, width, height) -> matrix */
    Mat *m=mat(L,1); lua_Integer w=luaL_checkinteger(L,2), h=luaL_checkinteger(L,3); if(m->type!=U8 || w<1 || h<1 || w>65535 || h>65535) return luaL_error(L,"image.cv: bytes and a size expected");
    int ch=m->ch, sw=m->cols, sh=m->rows; Mat *o=mat_new(L,(int)h,(int)w,ch,U8); int top=lua_gettop(L); int *xa=(int*)room(L,sizeof(int)*(size_t)w), *xw=(int*)room(L,sizeof(int)*(size_t)w), *ya=(int*)room(L,sizeof(int)*(size_t)h), *yw=(int*)room(L,sizeof(int)*(size_t)h);
    exact_axis(sw,(int)w,xa,xw); exact_axis(sh,(int)h,ya,yw); size_t n=(size_t)w*(size_t)ch; uint32_t *line[2]={(uint32_t*)room(L,sizeof(uint32_t)*n),(uint32_t*)room(L,sizeof(uint32_t)*n)}; int held[2]={-1,-1};
    for(int y=0;y<h;y++){
        check_stop(L,y); int r[2]={ya[y],ya[y]+1<sh?ya[y]+1:ya[y]}, slot[2];
        slot[0]=held[0]==r[0]?0:held[1]==r[0]?1:-1; if(slot[0]<0){ slot[0]=held[0]==r[1]?1:0; held[slot[0]]=-1; }
        slot[1]=r[1]==r[0]?slot[0]:held[1-slot[0]]==r[1]?1-slot[0]:-1; if(slot[1]<0){ slot[1]=1-slot[0]; held[slot[1]]=-1; }
        for(int k=0;k<2;k++) if(held[slot[k]]!=r[k]){ const unsigned char *s=m->data+(size_t)r[k]*(size_t)sw*(size_t)ch; uint32_t *d=line[slot[k]];
            for(int x=0;x<w;x++){ const unsigned char *p=s+(size_t)xa[x]*(size_t)ch, *q=xa[x]+1<sw?p+ch:p; uint32_t f=(uint32_t)xw[x]; for(int c=0;c<ch;c++) d[(size_t)x*(size_t)ch+(size_t)c]=(256u-f)*p[c]+f*q[c]; } held[slot[k]]=r[k]; }
        const uint32_t *u0=line[slot[0]], *u1=line[slot[1]]; unsigned char *d=o->data+(size_t)y*n; uint32_t f=(uint32_t)yw[y]; for(size_t i=0;i<n;i++) d[i]=(unsigned char)(((256u-f)*u0[i]+f*u1[i]+32768u)>>16);
    }
    lua_settop(L,top); return 1;
}
static int n_pack(lua_State *L){                                            /* (matrix of one channel, threshold) -> 1 x (count / 8) bytes: a bit for every value above the threshold, the first value lowest */
    Mat *m=mat(L,1); double t=luaL_checknumber(L,2); size_t n=count_of(m); if(m->ch!=1 || n%8 || n/8>65535) return luaL_error(L,"image.cv: one channel and a multiple of 8 values expected");
    Mat *o=mat_new(L,1,(int)(n/8),1,U8); for(size_t i=0;i<n;i++) if(rd(m,i)>t) o->data[i/8]|=(unsigned char)(1u<<(i%8)); return 1;
}
static int n_block_hash(lua_State *L){                                      /* (gray bytes 256 x 256, mode 0 | 1) -> 1 x 32 or 1 x 121 bytes */
    Mat *m=mat(L,1); int mode=(int)luaL_checkinteger(L,2); if(m->type!=U8 || m->ch!=1 || m->cols!=256 || m->rows!=256) return luaL_error(L,"image.cv: 256 x 256 bytes expected");
    int step=mode?8:16, per=mode?31:16, blocks=per*per; Mat *o=mat_new(L,1,blocks/8+blocks%8,1,U8); double total=0; for(size_t i=0;i<65536;i++) total+=m->data[i]; double median=total/65536; unsigned bits=0; unsigned char *out=o->data; int i=0;
    for(int row=0;row<=240;row+=step) for(int col=0;col<=240;col+=step,i++){ double s=0; for(int y=0;y<16;y++){ const unsigned char *p=m->data+(size_t)(row+y)*256+(size_t)col; for(int x=0;x<16;x++) s+=p[x]; }
        int r=i%8; if(s/256<median) bits&=~(1u<<r); else bits|=1u<<r; if(r==7) *out++=(unsigned char)bits; else if(i==blocks-1) *out=(unsigned char)(bits&((2u<<r)-1u)); }      /* the last byte: only the bits that are left over */
    return 1;
}
static int n_hamming(lua_State *L){                                         /* (bytes, bytes of the same shape) -> number of bits that differ */
    Mat *a=mat(L,1), *b=mat(L,2); size_t n=count_of(a); if(a->type!=U8 || b->type!=U8 || n!=count_of(b)) return luaL_error(L,"image.cv: bytes of one shape expected"); lua_Integer d=0;
    for(size_t i=0;i<n;i++){ unsigned v=a->data[i]^b->data[i]; while(v){ d++; v&=v-1; } } lua_pushinteger(L,d); return 1;
}

/* ---------- watershed from markers (Meyer's flooding with 256 queues, lowest difference of colour first) ---------- */
typedef struct { int next, mofs, iofs; } WsNode;
static int n_watershed(lua_State *L){                                       /* (bytes of 3 channels, int32 markers) -> int32 markers: -1 on the borders between the basins and around the picture */
    Mat *m=mat(L,1), *k=mat(L,2); int w=m->cols, h=m->rows; if(m->type!=U8 || m->ch!=3 || k->type!=S32 || k->ch!=1 || k->cols!=w || k->rows!=h) return luaL_error(L,"image.cv.watershed: 3 channels of bytes and int32 markers of the same size expected");
    Mat *o=mat_new(L,h,w,1,S32); int top=lua_gettop(L); memcpy(o->data,k->data,(size_t)w*(size_t)h*4); int32_t *mask=(int32_t*)(void*)o->data; const unsigned char *img=m->data; int mstep=w, istep=3*w;
    WsNode *st=(WsNode*)room(L,sizeof(WsNode)*((size_t)w*(size_t)h+2)); int used=1, free_node=0, first[256], last[256]; memset(first,0,sizeof first); memset(last,0,sizeof last);
#define DIFF(P,Q,D) { int db=abs((P)[0]-(Q)[0]), dg=abs((P)[1]-(Q)[1]), dr=abs((P)[2]-(Q)[2]); D=db>dg?db:dg; if(dr>D) D=dr; }
#define PUSH(I,MO,IO) { int nd; if(free_node){ nd=free_node; free_node=st[nd].next; } else nd=used++; st[nd].next=0; st[nd].mofs=(MO); st[nd].iofs=(IO); if(last[I]) st[last[I]].next=nd; else first[I]=nd; last[I]=nd; }
    for(int j=0;j<w;j++) mask[j]=mask[j+mstep*(h-1)]=-1;
    for(int i=1;i<h-1;i++){ int32_t *row=mask+(size_t)i*(size_t)mstep; const unsigned char *line=img+(size_t)i*(size_t)istep; row[0]=row[w-1]=-1;
        for(int j=1;j<w-1;j++){ int32_t *q=row+j; if(q[0]<0) q[0]=0;
            if(q[0]==0 && (q[-1]>0 || q[1]>0 || q[-mstep]>0 || q[mstep]>0)){ const unsigned char *p=line+j*3; int idx=256, t;
                if(q[-1]>0) DIFF(p,p-3,idx) if(q[1]>0){ DIFF(p,p+3,t) if(t<idx) idx=t; } if(q[-mstep]>0){ DIFF(p,p-istep,t) if(t<idx) idx=t; } if(q[mstep]>0){ DIFF(p,p+istep,t) if(t<idx) idx=t; }
                PUSH(idx,i*mstep+j,i*istep+j*3) q[0]=-2; } } }
    int active=0; while(active<256 && !first[active]) active++;
    for(long turn=0;active<256;turn++){
        if(!(turn&0xffff) && moc_img_stop()) return moc_img_stop_error(L);
        if(!first[active]){ int i=active+1; while(i<256 && !first[i]) i++; if(i==256) break; active=i; }
        int nd=first[active]; first[active]=st[nd].next; if(!st[nd].next) last[active]=0; st[nd].next=free_node; free_node=nd; int mofs=st[nd].mofs, iofs=st[nd].iofs, lab=0, t;
        int32_t *q=mask+mofs; const unsigned char *p=img+iofs;
        t=q[-1]; if(t>0) lab=t; t=q[1]; if(t>0){ if(lab==0) lab=t; else if(t!=lab) lab=-1; } t=q[-mstep]; if(t>0){ if(lab==0) lab=t; else if(t!=lab) lab=-1; } t=q[mstep]; if(t>0){ if(lab==0) lab=t; else if(t!=lab) lab=-1; }
        if(lab==0) lab=-1; q[0]=lab; if(lab==-1) continue;
        if(q[-1]==0){ DIFF(p,p-3,t) PUSH(t,mofs-1,iofs-3) if(t<active) active=t; q[-1]=-2; }
        if(q[1]==0){ DIFF(p,p+3,t) PUSH(t,mofs+1,iofs+3) if(t<active) active=t; q[1]=-2; }
        if(q[-mstep]==0){ DIFF(p,p-istep,t) PUSH(t,mofs-mstep,iofs-istep) if(t<active) active=t; q[-mstep]=-2; }
        if(q[mstep]==0){ DIFF(p,p+istep,t) PUSH(t,mofs+mstep,iofs+istep) if(t<active) active=t; q[mstep]=-2; }
    }
#undef DIFF
#undef PUSH
    lua_settop(L,top); return 1;
}

/* ---------- PNG: the lines between the compressed stream and the matrix (the stream itself: zlib, from image_cv_more.lua) ---------- */
static int n_png_lines(lua_State *L){                                       /* (bytes or uint16 with 1, 3 or 4 channels in PNG's order) -> the lines, each behind the filter byte 1 (difference to the pixel before) */
    Mat *m=mat(L,1); if((m->type!=U8 && m->type!=U16) || (m->ch!=1 && m->ch!=3 && m->ch!=4)) return luaL_error(L,"image.cv: bytes or uint16 with 1, 3 or 4 channels expected");
    size_t s=SIZE[m->type], bpp=s*(size_t)m->ch, line=bpp*(size_t)m->cols, all=(line+1)*(size_t)m->rows; if(all>(size_t)1<<30) return luaL_error(L,"image.cv: picture too large"); luaL_Buffer b; unsigned char *o=(unsigned char*)luaL_buffinitsize(L,&b,all);
    for(int y=0;y<m->rows;y++){ const unsigned char *p=m->data+(size_t)y*line; unsigned char *q=o+(size_t)y*(line+1); *q++=1;
        if(s==1) memcpy(q,p,line); else for(size_t i=0;i<line;i+=2){ q[i]=p[i+1]; q[i+1]=p[i]; }                       /* the high byte first; this code runs on little endian machines only */
        for(size_t i=line;i-->bpp;) q[i]=(unsigned char)(q[i]-q[i-bpp]); }
    luaL_pushresultsize(&b,all); return 1;
}
static int paeth(int a, int b, int c){ int p=a+b-c, pa=abs(p-a), pb=abs(p-b), pc=abs(p-c); return pa<=pb && pa<=pc?a:pb<=pc?b:c; }
/* (the inflated stream, width, height, colour type, bit depth, interlaced?, palette, transparency of the palette) -> matrix in PNG's order: gray, gray + alpha, red green blue[, alpha]; nothing: damaged */
static int n_png_pixels(lua_State *L){
    size_t n, np, nt; const unsigned char *raw=(const unsigned char*)luaL_checklstring(L,1,&n); lua_Integer w=luaL_checkinteger(L,2), h=luaL_checkinteger(L,3); int ct=(int)luaL_checkinteger(L,4), depth=(int)luaL_checkinteger(L,5), lace=lua_toboolean(L,6);
    const unsigned char *pal=(const unsigned char*)luaL_optlstring(L,7,"",&np), *tr=(const unsigned char*)luaL_optlstring(L,8,"",&nt);
    int samples=ct==0?1:ct==2?3:ct==3?1:ct==4?2:ct==6?4:0; if(!samples || w<1 || h<1 || w>65535 || h>65535 || (depth!=1 && depth!=2 && depth!=4 && depth!=8 && depth!=16) || (depth<8 && ct!=0 && ct!=3) || (depth==16 && ct==3)) return 0;
    int ch=ct==3?(nt?4:3):samples, bits=samples*depth; size_t bpp=(size_t)((bits+7)/8); Mat *o=mat_new(L,(int)h,(int)w,ch,depth==16?U16:U8); int top=lua_gettop(L); size_t full=((size_t)w*(size_t)bits+7)/8; unsigned char *cur=(unsigned char*)room(L,full+1), *prev=(unsigned char*)room(L,full+1);
    static const int X0[7]={0,4,0,2,0,1,0}, Y0[7]={0,0,4,0,2,0,1}, DX[7]={8,8,4,4,2,2,1}, DY[7]={8,8,8,4,4,2,2}; size_t at=0;
    for(int pass=0;pass<(lace?7:1);pass++){
        int x0=lace?X0[pass]:0, y0=lace?Y0[pass]:0, dx=lace?DX[pass]:1, dy=lace?DY[pass]:1; if(x0>=w || y0>=h) continue; int pw=(int)((w-x0+dx-1)/dx), ph=(int)((h-y0+dy-1)/dy); size_t line=((size_t)pw*(size_t)bits+7)/8; memset(prev,0,line);
        for(int r=0;r<ph;r++){
            check_stop(L,r); if(at+1+line>n) return 0; int f=raw[at++]; memcpy(cur,raw+at,line); at+=line; if(f>4) return 0;
            for(size_t i=0;i<line;i++){ int a=i>=bpp?cur[i-bpp]:0, b=prev[i], c=i>=bpp?prev[i-bpp]:0; cur[i]=(unsigned char)(cur[i]+(f==1?a:f==2?b:f==3?(a+b)/2:f==4?paeth(a,b,c):0)); }
            int y=y0+r*dy;
            for(int i=0;i<pw;i++){ size_t to=((size_t)y*(size_t)w+(size_t)(x0+i*dx))*(size_t)ch;
                if(depth==16){ uint16_t *d=(uint16_t*)(void*)o->data+to; for(int s=0;s<samples;s++) d[s]=(uint16_t)(cur[(size_t)(i*samples+s)*2]<<8|cur[(size_t)(i*samples+s)*2+1]); continue; }
                unsigned char *d=o->data+to;
                if(depth==8 && ct!=3){ memcpy(d,cur+(size_t)i*(size_t)samples,(size_t)samples); continue; }
                unsigned v=depth==8?cur[i]:(unsigned)(cur[(size_t)i*(size_t)depth/8]>>(8-depth-(i*depth)%8))&((1u<<depth)-1u);
                if(ct==0){ d[0]=(unsigned char)(v*255u/((1u<<depth)-1u)); continue; }
                if(3*(size_t)v+2<np){ d[0]=pal[3*v]; d[1]=pal[3*v+1]; d[2]=pal[3*v+2]; } else d[0]=d[1]=d[2]=0; if(ch==4) d[3]=v<nt?tr[v]:255; }
            unsigned char *t=cur; cur=prev; prev=t;
        }
    }
    lua_settop(L,top); return 1;
}

static int n_png_gray(lua_State *L){                                        /* (red green blue, bytes or uint16) -> gray as libpng 1.6 makes it with the weights 0.299 and 0.587: bytes are cut off, uint16 rounded */
    Mat *m=mat(L,1); if((m->type!=U8 && m->type!=U16) || m->ch!=3) return luaL_error(L,"image.cv: 3 channels of bytes or uint16 expected"); Mat *o=mat_new(L,m->rows,m->cols,1,m->type); size_t n=(size_t)m->rows*(size_t)m->cols;
    if(m->type==U8) for(size_t i=0;i<n;i++){ const unsigned char *p=m->data+3*i; o->data[i]=(unsigned char)((9797u*p[0]+19234u*p[1]+3737u*p[2])>>15); }
    else { const uint16_t *p=(const uint16_t*)(const void*)m->data; uint16_t *q=(uint16_t*)(void*)o->data; for(size_t i=0;i<n;i++,p+=3) q[i]=p[0]==p[1] && p[0]==p[2]?p[0]:(uint16_t)((9797u*p[0]+19234u*p[1]+3737u*p[2]+16384u)>>15); }
    return 1;
}

int moc_cv_webp(lua_State *L), moc_cv_webp_read(lua_State *L), moc_cv_hdr_write(lua_State *L), moc_cv_hdr_read(lua_State *L);      /* image_cv_codec.c */
static const luaL_Reg FN[] = {
    {"webp",moc_cv_webp}, {"webp_read",moc_cv_webp_read}, {"hdr_write",moc_cv_hdr_write}, {"hdr_read",moc_cv_hdr_read},
    {"fill",n_fill}, {"bytes",n_bytes}, {"from_bytes",n_from_bytes}, {"put",n_put}, {"swap16",n_swap16}, {"filter",n_filter}, {"sepfilter",n_sepfilter}, {"hough",n_hough}, {"backproject",n_backproject}, {"subpix",n_subpix},
    {"resize_exact",n_resize_exact}, {"pack",n_pack}, {"block_hash",n_block_hash}, {"hamming",n_hamming}, {"watershed",n_watershed}, {"png_lines",n_png_lines}, {"png_pixels",n_png_pixels}, {"png_gray",n_png_gray}, {NULL,NULL}};
extern int moc_load_compat_image_cv_more(lua_State *L);
/* (X): called at the end of image_cv.lua with what the part needs of it; X.K.new makes the matrices of the functions above, which go to X.N. */
int moc_image_cv_more(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); lua_newtable(L); lua_getfield(L,1,"K"); lua_getfield(L,-1,"new"); lua_remove(L,-2); luaL_setfuncs(L,FN,1); lua_setfield(L,1,"N");
    if(moc_load_compat_image_cv_more(L)) return lua_error(L);
    lua_pushvalue(L,1); lua_call(L,1,0); return 0;
}
