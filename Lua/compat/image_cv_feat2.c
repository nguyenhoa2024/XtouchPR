/* Natives of cv.features2d.orb / brisk / akaze / sift / flann_matcher and cv.xfeatures2d.surf (Lua side: image_cv_feat2.lua). The original answers with OpenCV 3.4.20, and keypoints and descriptors only
   come out the same when every step is the library's: the same pyramids, the same fixed tables, the same order of the single precision sums. So these are ports to C of the algorithms of
   modules/features2d of OpenCV 3.4.20 (BSD-3-Clause; licence and provenance in third_party/opencv-features2d; SURF: opencv_contrib, third_party/opencv-xfeatures2d), step by step in the order of that code, with the pieces of imgproc they stand on
   (resize INTER_LINEAR_EXACT, the separable filters, FAST). The partial sort that decides which keypoints stay (std::nth_element) follows libc++ (Apache-2.0 with LLVM exception), because the
   order it leaves is the order the original returns.
   Arithmetic: the original is built by clang for arm64, which joins a multiplication and the addition that follows in one expression into one fused operation. Where the library's source has such
   an expression, fmaf()/fma() is written out here; everything else must stay unfused, hence FP_CONTRACT OFF. */
#include "compat.h"
#include <float.h>
#include <limits.h>
#include <math.h>
#include <setjmp.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "image_cv_v4.h"
#include "Parallel.h"
#pragma STDC FP_CONTRACT OFF
#if defined(__GNUC__) && !defined(__clang__)
#pragma GCC optimize("fp-contract=off")
#endif

typedef unsigned char uchar;
/* The matrix of image_cv.c, as it lays it out. */
typedef struct { int rows, cols, ch, type; unsigned char *data; } Mat;
enum { U8, S8, U16, S16, S32, F32, F64 };
static Mat *mat(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,"cv.mat"); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); return m; }
extern int moc_img_stop(void);                                               /* the script was asked to stop */

/* ---------- memory of one call: everything is given back together, also when the call ends early ---------- */
typedef struct { void *p; size_t size; } Held;
typedef struct { Held *p; int n, cap; size_t used, room; jmp_buf out; const char *why; } Pool;      /* room: what the process can still have (AutoBridge.c); beyond it the system would end the application */
extern size_t moc_native_room(void) __attribute__((weak));
enum { NO_MEMORY=1, STOPPED, SAYS };
static void pool_free(Pool *P){ for(int i=0;i<P->n;i++) free(P->p[i].p); free(P->p); P->p=NULL; P->n=P->cap=0; P->used=0; }
static int pool_gc(lua_State *L){ pool_free((Pool*)lua_touserdata(L,1)); return 0; }
/* on the stack of Lua: an error of Lua while the results are pushed gives the memory back as well */
static Pool *pool_new(lua_State *L){
    Pool *P=(Pool*)lua_newuserdatauv(L,sizeof *P,0); memset(P,0,sizeof *P); P->room=moc_native_room?moc_native_room():SIZE_MAX;
    if(luaL_newmetatable(L,"moc.cv.pool")){ lua_pushcfunction(L,pool_gc); lua_setfield(L,-2,"__gc"); } lua_setmetatable(L,-2); return P;
}
static void leave(Pool *P, int code){ longjmp(P->out,code); }
static void *pool_take(Pool *P, size_t size, int zero){
    if(P->n==P->cap){ int cap=P->cap?P->cap*2:32; Held *q=(Held*)realloc(P->p,sizeof(Held)*(size_t)cap); if(!q) leave(P,NO_MEMORY); P->p=q; P->cap=cap; }
    if(size>P->room-P->used) leave(P,NO_MEMORY);
    void *m=zero?calloc(size?size:1,1):malloc(size?size:1); if(!m) leave(P,NO_MEMORY); P->p[P->n].p=m; P->p[P->n++].size=size; P->used+=size; return m;
}
static void *pool_get(Pool *P, size_t size){ return pool_take(P,size,1); }
static void *pool_raw(Pool *P, size_t size){ return pool_take(P,size,0); }      /* not zeroed: for what is written whole before it is read */
static void *pool_grow(Pool *P, void *old, size_t size){
    if(!old) return pool_get(P,size);
    for(int i=P->n-1;i>=0;i--) if(P->p[i].p==old){ if(size>P->room-(P->used-P->p[i].size)) leave(P,NO_MEMORY); void *m=realloc(old,size?size:1); if(!m) leave(P,NO_MEMORY); P->used+=size-P->p[i].size; P->p[i].p=m; P->p[i].size=size; return m; }
    leave(P,NO_MEMORY); return NULL;
}
static void pool_drop(Pool *P, void *old){ for(int i=P->n-1;i>=0;i--) if(P->p[i].p==old){ free(old); P->used-=P->p[i].size; P->p[i]=P->p[--P->n]; return; } }
static void check_stop(Pool *P){ if(moc_img_stop()) leave(P,STOPPED); }
/* the library's sentence for an assertion that failed */
#define OPENCV_SAYS(P, file, line, what, fn) do { (P)->why="OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/" file ":" #line ": error: (-215:Assertion failed) " what " in function '" fn "'\n"; leave(P,SAYS); } while(0)

/* How many of the n rows (or keypoints) make one part for moc_parallel, when one of them takes `each` steps of about a nanosecond: not less than 0.1 ms. Parts must not allocate, stop or fail. */
static int part_size(int n, double each){ double r=1e5/(each+1)+1; return r<n?(int)r:n>0?n:1; }
static size_t part_count(int n, int size){ return (size_t)((n+size-1)/size); }

/* ---------- keypoints ---------- */
typedef struct { float x, y, size, angle, response; int octave, class_id; } KP;
typedef struct { KP *v; int n, cap; } KPV;
static void kp_room(Pool *P, KPV *k, int n){ if(n>k->cap){ int cap=k->cap?k->cap:64; while(cap<n) cap*=2; k->v=(KP*)pool_grow(P,k->v,sizeof(KP)*(size_t)cap); k->cap=cap; } }
static void kp_push(Pool *P, KPV *k, float x, float y, float size, float angle, float response, int octave, int class_id){
    kp_room(P,k,k->n+1); KP *p=k->v+k->n++; p->x=x; p->y=y; p->size=size; p->angle=angle; p->response=response; p->octave=octave; p->class_id=class_id;
}
static void kp_add(Pool *P, KPV *k, const KP *v, int n){ kp_room(P,k,k->n+n); if(n>0) memcpy(k->v+k->n,v,sizeof(KP)*(size_t)n); k->n+=n; }
static inline int cv_round(double v){ return (int)lrint(v); }               /* halves go to the even neighbour */
static inline int cv_roundf(float v){ return (int)lrintf(v); }
static inline int cv_floor(double v){ return (int)floor(v); }
static inline int cv_ceil(double v){ return (int)ceil(v); }

/* std::nth_element of libc++ with "larger response first", then OpenCV's KeyPointsFilter::retainBest: the n best stay, and all that are as good as the last of them. */
static inline int better(const KP *a, const KP *b){ return a->response>b->response; }
static inline void kp_swap(KP *a, KP *b){ KP t=*a; *a=*b; *b=t; }
static unsigned sort3(KP *x, KP *y, KP *z){
    unsigned r=0;
    if(!better(y,x)){ if(!better(z,y)) return r; kp_swap(y,z); r=1; if(better(y,x)){ kp_swap(x,y); r=2; } return r; }
    if(better(z,y)){ kp_swap(x,z); return 1; }
    kp_swap(x,y); r=1; if(better(z,y)){ kp_swap(y,z); r=2; } return r;
}
static void nth_element(KP *first, KP *nth, KP *last){
    for(;;){
        if(nth==last) return;
        ptrdiff_t len=last-first;
        if(len<=1) return;
        if(len==2){ if(better(last-1,first)) kp_swap(first,last-1); return; }
        if(len==3){ sort3(first,first+1,last-1); return; }
        if(len<=7){ for(KP *a=first;a!=last-1;a++){ KP *m=a; for(KP *b=a+1;b!=last;b++) if(better(b,m)) m=b; if(m!=a) kp_swap(a,m); } return; }
        KP *m=first+len/2, *lm1=last-1; unsigned swaps=sort3(first,m,lm1); KP *i=first, *j=lm1; int again=0;
        if(!better(i,m)){
            int guard=0; for(;;){ if(i==--j) break; if(better(j,m)){ guard=1; break; } }
            if(guard){ kp_swap(i,j); swaps++; }
            else {
                ++i; j=last;
                if(!better(first,--j)){ for(;;){ if(i==j) return; if(better(first,i)){ kp_swap(i,j); swaps++; ++i; break; } ++i; } }
                if(i==j) return;
                for(;;){ while(!better(first,i)) ++i; while(better(first,--j)){} if(i>=j) break; kp_swap(i,j); swaps++; ++i; }
                if(nth<i) return;
                first=i; again=1;
            }
        }
        if(again) continue;
        ++i;
        if(i<j){ for(;;){ while(better(i,m)) ++i; while(!better(--j,m)){} if(i>=j) break; kp_swap(i,j); swaps++; if(m==i) m=j; ++i; } }
        if(i!=m && better(m,i)){ kp_swap(i,m); swaps++; }
        if(nth==i) return;
        if(swaps==0){
            int sorted=0;
            if(nth<i){ j=m=first; for(;;){ if(++j==i){ sorted=1; break; } if(better(j,m)) break; m=j; } }
            else { j=m=i; for(;;){ if(++j==last){ sorted=1; break; } if(better(j,m)) break; m=j; } }
            if(sorted) return;
        }
        if(nth<i) last=i; else first=++i;
    }
}
static void retain_best(KPV *k, int n){
    if(n<0 || k->n<=n) return;
    if(n==0){ k->n=0; return; }
    nth_element(k->v,k->v+n-1,k->v+k->n); float edge=k->v[n-1].response; KP *first=k->v+n, *last=k->v+k->n;
    for(;;){ for(;;){ if(first==last) goto done; if(!(first->response>=edge)) break; ++first; } do { if(first==--last) goto done; } while(!(last->response>=edge)); kp_swap(first,last); ++first; }
done: k->n=(int)(first-k->v);
}
/* KeyPointsFilter::runByImageBorder: what lies nearer than `border` to an edge goes */
static void keep_inside(KPV *k, int w, int h, int border){
    if(border<=0) return;
    if(h<=border*2 || w<=border*2){ k->n=0; return; }
    int j=0; for(int i=0;i<k->n;i++){ const KP *p=k->v+i; if(p->x>=(float)border && p->y>=(float)border && p->x<(float)(w-border) && p->y<(float)(h-border)) k->v[j++]=*p; } k->n=j;
}
/* KeyPointsFilter::runByPixelsMask */
static void keep_masked(KPV *k, const uchar *mask, int step){
    if(!mask) return;
    int j=0; for(int i=0;i<k->n;i++){ const KP *p=k->v+i; if(mask[(size_t)(int)(p->y+0.5f)*(size_t)step+(size_t)(int)(p->x+0.5f)]!=0) k->v[j++]=*p; } k->n=j;
}

/* ---------- imgproc: what the detectors stand on ---------- */
static inline int reflect101(int p, int n){ if(n==1) return 0; while(p<0 || p>=n){ if(p<0) p=-p; else p=2*n-2-p; } return p; }
/* copyMakeBorder with BORDER_REFLECT_101 (constant = 1: zeros around); dst has (w + 2b) x (h + 2b) */
static void add_border(const uchar *src, int sstep, int w, int h, uchar *dst, int dstep, int b, int constant){
    for(int y=-b;y<h+b;y++){ uchar *d=dst+(size_t)(y+b)*(size_t)dstep;
        if(constant){ if(y<0 || y>=h) memset(d,0,(size_t)(w+2*b)); else { memset(d,0,(size_t)b); memcpy(d+b,src+(size_t)y*(size_t)sstep,(size_t)w); memset(d+b+w,0,(size_t)b); } continue; }
        const uchar *s=src+(size_t)reflect101(y,h)*(size_t)sstep; for(int x=-b;x<0;x++) d[x+b]=s[reflect101(x,w)]; memcpy(d+b,s,(size_t)w); for(int x=w;x<w+b;x++) d[x+b]=s[reflect101(x,w)]; }
}
/* resize(..., INTER_LINEAR_EXACT) of one channel of bytes: weights with 8 fractional bits (resize.cpp, resize_bitExact) */
static void exact_weights(int sn, int dn, int *ofs, uint16_t *w, int *lo, int *hi){
    double scale=1.0/((double)dn/sn); int minofs=0, maxofs=dn;
    for(int v=0;v<dn;v++){
        double f=scale*((double)v+0.5); f=f-0.5; int iv=cv_floor(f); ofs[v]=0; w[2*v]=256; w[2*v+1]=0;
        if(iv>=0 && sn>1){ if(iv<sn-1){ ofs[v]=iv; int c=cv_round((f-(double)iv)*256.0); w[2*v+1]=(uint16_t)c; w[2*v]=(uint16_t)(256-c); } else { ofs[v]=sn-1; if(v<maxofs) maxofs=v; } }
        else if(v+1>minofs) minofs=v+1;
    }
    *lo=minofs; *hi=maxofs;
}
typedef struct { const uchar *src; uchar *dst; const int *xo, *yo; const uint16_t *xw, *yw; uint16_t *lines; const uchar *pick; int sstep, sw, sh, dstep, dw, dh, lox, hix, loy, hiy, size; } Exact;
static void exact_row(const Exact *e, const uchar *s, uint16_t *d){
    const int *ofs=e->xo; const uint16_t *w=e->xw; int i=0; for(;i<e->lox;i++) d[i]=(uint16_t)(s[0]<<8);
#if defined(__ARM_NEON) && defined(__aarch64__)
    for(int b=0;i+8<=e->hix && ofs[i]+16<=e->sw;i+=8,b++){                   /* eight at a time: their pairs of source pixels lie within 16 bytes; pick: where */
        const uchar *t=e->pick+16*(size_t)b; if(t[0]==255) break;
        uint8x16_t v=vqtbl1q_u8(vld1q_u8(s+ofs[i]),vld1q_u8(t)); uint16x8x2_t g=vld2q_u16(w+2*i); vst1q_u16(d+i,vmlaq_u16(vmulq_u16(vmovl_u8(vget_low_u8(v)),g.val[0]),vmovl_high_u8(v),g.val[1])); }
#endif
    for(;i<e->hix;i++){ const uchar *q=s+ofs[i]; d[i]=(uint16_t)(w[2*i]*q[0]+w[2*i+1]*q[1]); }
    for(;i<e->dw;i++) d[i]=(uint16_t)(s[e->sw-1]<<8);
}
static void exact_part(void *what, size_t part){
    const Exact *e=(const Exact*)what; const int dw=e->dw, from=(int)part*e->size, to=from+e->size<e->dh?from+e->size:e->dh; uint16_t *line[2]={e->lines+2*part*(size_t)dw,e->lines+(2*part+1)*(size_t)dw}; int has[2]={-1,-1};      /* source row r in line r & 1 */
    for(int y=from;y<to;y++){ uchar *restrict d=e->dst+(size_t)y*(size_t)e->dstep; const int edge=y<e->loy || y>=e->hiy, r=y<e->loy?0:y>=e->hiy?e->sh-1:e->yo[y];
        for(int k=r;k<=r+!edge;k++) if(has[k&1]!=k){ has[k&1]=k; exact_row(e,e->src+(size_t)k*(size_t)e->sstep,line[k&1]); }
        const uint16_t *restrict l0=line[r&1], *restrict l1=line[(r+1)&1]; const uint16_t a=e->yw[2*y], b=e->yw[2*y+1];
        if(edge) for(int x=0;x<dw;x++) d[x]=(uchar)((l0[x]+128)>>8); else for(int x=0;x<dw;x++) d[x]=(uchar)(((uint32_t)l0[x]*a+(uint32_t)l1[x]*b+32768u)>>16);
    }
}
static void resize_exact(Pool *P, const uchar *src, int sstep, int sw, int sh, uchar *dst, int dstep, int dw, int dh){
    Exact e; memset(&e,0,sizeof e); e.src=src; e.dst=dst; e.sstep=sstep; e.sw=sw; e.sh=sh; e.dstep=dstep; e.dw=dw; e.dh=dh; e.size=part_size(dh,1.0*dw); const size_t parts=part_count(dh,e.size);
    int *xo=(int*)pool_get(P,sizeof(int)*(size_t)(dw+dh)), *yo=xo+dw; uint16_t *xw=(uint16_t*)pool_get(P,sizeof(uint16_t)*((size_t)(2*dw+2*dh)+2*parts*(size_t)dw)), *yw=xw+2*dw; uchar *pick=(uchar*)pool_get(P,16*((size_t)dw/8+1));
    exact_weights(sw,dw,xo,xw,&e.lox,&e.hix); exact_weights(sh,dh,yo,yw,&e.loy,&e.hiy); if(e.hiy<e.loy) e.hiy=e.loy;
    for(int i=e.lox,b=0;i+8<=e.hix;i+=8,b++) for(int k=0;k<8;k++){ int q=xo[i+k]-xo[i]; if(xo[i+7]-xo[i]>14) q=255; pick[16*b+k]=(uchar)q; pick[16*b+8+k]=(uchar)(q+(q<255)); }
    e.xo=xo; e.yo=yo; e.xw=xw; e.yw=yw; e.lines=yw+2*dh; e.pick=pick;
    moc_parallel(parts,&e,exact_part);
    pool_drop(P,pick); pool_drop(P,xw); pool_drop(P,xo);
}
/* getGaussianKernel(n, sigma, CV_32F): the weights in double, then single */
static void gauss_kernel(int n, double sigma, float *k){
    double sx=sigma>0?sigma:fma((double)n,0.15,0.35), scale=-0.125/(sx*sx), v[64], sum=0; int n2=(n-1)/2;
    for(int i=0,x=1-n;i<n2;i++,x+=2){ v[i]=exp((double)(x*x)*scale); sum+=v[i]; }
    sum*=2; sum+=1; if(!(n&1)) sum+=1; double mul=1.0/sum;
    for(int i=0;i<n2;i++){ k[i]=k[n-1-i]=(float)(v[i]*mul); } k[n2]=(float)mul; if(!(n&1)) k[n2+1]=k[n2];
}
static inline uchar to_u8(float v){ int r=cv_roundf(v); return (uchar)(r<0?0:r>255?255:r); }
typedef struct { const uchar *src; uchar *dst; const float *k; float *rows; size_t room; int sstep, w, h, dstep, n, size; } Blur;
static void blur_part(void *what, size_t part){
    typedef unsigned char B4 __attribute__((vector_size(4))); const V4 zero={0,0,0,0}, top={255.f,255.f,255.f,255.f};
    const Blur *B=(const Blur*)what; const uchar *src=B->src; const float *k=B->k; uchar *dst=B->dst; const int sstep=B->sstep, w=B->w, dstep=B->dstep, n=B->n, r=n/2, from=(int)part*B->size, to=from+B->size<B->h?from+B->size:B->h;
    float *rows=B->rows+part*B->room, *in=rows+(size_t)w*(size_t)n; const float *at[64];      /* n rows at a time, row y in place y % n */
    for(int y=from+r,made=from-r;y<to+r;y++){
        for(;made<=y;made++){ const uchar *s=src+(ptrdiff_t)made*sstep-r; float *d=rows+(size_t)((made+n)%n)*(size_t)w; int x=0;
            for(x=0;x+4<=w+2*r;x+=4){ B4 b; memcpy(&b,s+x,4); v4_store(in+x,__builtin_convertvector(b,V4)); }
            for(;x<w+2*r;x++) in[x]=(float)s[x];
            for(x=0;x+16<=w;x+=16){ V4 a0=zero, a1=zero, a2=zero, a3=zero; for(int j=0;j<n;j++){ const float *q=in+x+j; const V4 f=v4_all(k[j]); a0=v4_fma(v4_load(q),f,a0); a1=v4_fma(v4_load(q+4),f,a1); a2=v4_fma(v4_load(q+8),f,a2); a3=v4_fma(v4_load(q+12),f,a3); } v4_store(d+x,a0); v4_store(d+x+4,a1); v4_store(d+x+8,a2); v4_store(d+x+12,a3); }
            for(;x<w;x++){ float a=0; for(int j=0;j<n;j++) a=fmaf(in[x+j],k[j],a); d[x]=a; } }
        const int c=y-r; uchar *d=dst+(size_t)c*(size_t)dstep; int x=0; for(int j=-r;j<=r;j++) at[r+j]=rows+(size_t)((c+j+n)%n)*(size_t)w;
        for(;x+16<=w;x+=16){ const float *q=at[r]+x; V4 f=v4_all(k[r]), a[4]={v4_fma(f,v4_load(q),zero),v4_fma(f,v4_load(q+4),zero),v4_fma(f,v4_load(q+8),zero),v4_fma(f,v4_load(q+12),zero)};
            for(int j=1;j<=r;j++){ const float *u=at[r+j]+x, *v=at[r-j]+x; f=v4_all(k[r+j]); a[0]=v4_fma(f,v4_load(u)+v4_load(v),a[0]); a[1]=v4_fma(f,v4_load(u+4)+v4_load(v+4),a[1]); a[2]=v4_fma(f,v4_load(u+8)+v4_load(v+8),a[2]); a[3]=v4_fma(f,v4_load(u+12)+v4_load(v+12),a[3]); }
            for(int q4=0;q4<4;q4++){ I4 m=a[q4]<top, v=v4_round((V4)(((I4)a[q4]&m)|((I4)top&~m))); for(int i=0;i<4;i++) d[x+4*q4+i]=(uchar)v[i]; } }      /* sums of bytes with positive weights: never below 0 */
        for(;x<w;x++){ float a=fmaf(k[r],at[r][x],0.f); for(int j=1;j<=r;j++) a=fmaf(k[r+j],at[r+j][x]+at[r-j][x],a); d[x]=to_u8(a); }
    }
}
/* GaussianBlur of bytes through the single precision filter (sepFilter2D): src points at the picture inside a frame at least n / 2 wide, which supplies the edge; dst may not overlap src */
static void blur_u8(Pool *P, const uchar *src, int sstep, int w, int h, uchar *dst, int dstep, const float *k, int n){
    Blur b={src,dst,k,NULL,(size_t)w*(size_t)n+(size_t)(w+2*(n/2)),sstep,w,h,dstep,n,part_size(h,0.4*n*w)}; if(b.size<4*n) b.size=4*n;      /* each part makes n - 1 rows of its neighbour again */
    b.rows=(float*)pool_raw(P,sizeof(float)*b.room*part_count(h,b.size)); moc_parallel(part_count(h,b.size),&b,blur_part); pool_drop(P,b.rows);
}
/* cv::fastAtan2: degrees, 0 ... 360 */
static float fast_atan2(float y, float x){
    static const float p1=0.9997878412794807f*(float)(180/3.1415926535897932384626433832795), p3=-0.3258083974640975f*(float)(180/3.1415926535897932384626433832795), p5=0.1555786518463281f*(float)(180/3.1415926535897932384626433832795), p7=-0.04432655554792128f*(float)(180/3.1415926535897932384626433832795);
    float ax=fabsf(x), ay=fabsf(y), a, c, c2;
    if(ax>=ay){ c=ay/(ax+(float)DBL_EPSILON); c2=c*c; a=fmaf(fmaf(fmaf(p7,c2,p5),c2,p3),c2,p1)*c; }
    else { c=ax/(ay+(float)DBL_EPSILON); c2=c*c; a=fmaf(-fmaf(fmaf(fmaf(p7,c2,p5),c2,p3),c2,p1),c,90.f); }
    if(x<0) a=180.f-a;
    if(y<0) a=360.f-a;
    return a;
}

/* ---------- FAST 9 of 16 with non-maximum suppression (fast.cpp, fast_score.cpp) ---------- */
static int fast_score(const uchar *p, const int *px, int threshold){
    int d[25], v=p[0]; for(int k=0;k<25;k++) d[k]=v-p[px[k]];
    int a0=threshold;
    for(int k=0;k<16;k+=2){ int a=d[k+1]<d[k+2]?d[k+1]:d[k+2]; if(d[k+3]<a) a=d[k+3]; if(a<=a0) continue; for(int j=4;j<=8;j++) if(d[k+j]<a) a=d[k+j]; int t=a<d[k]?a:d[k]; if(t>a0) a0=t; t=a<d[k+9]?a:d[k+9]; if(t>a0) a0=t; }
    int b0=-a0;
    for(int k=0;k<16;k+=2){ int b=d[k+1]>d[k+2]?d[k+1]:d[k+2]; for(int j=3;j<=5;j++) if(d[k+j]>b) b=d[k+j]; if(b>=b0) continue; for(int j=6;j<=8;j++) if(d[k+j]>b) b=d[k+j]; int t=b>d[k]?b:d[k]; if(t<b0) b0=t; t=b>d[k+9]?b:d[k+9]; if(t<b0) b0=t; }
    return -b0-1;
}
/* 16 pixels: which of them can be a corner? Nine neighbours in a row of the sixteen hold at least one of any two that face each other, so one of each such pair must differ by more than the threshold. */
typedef unsigned char B16 __attribute__((vector_size(16)));
V4_INLINE B16 fast_far(B16 v, const uchar *p, B16 t){ B16 a; memcpy(&a,p,16); B16 m=(B16)(a<v), d=a-v; d=(d^m)-m; return (B16)(d>t); }
V4_INLINE int fast_maybe(const uchar *p, const int *px, B16 t, uchar *lane){
    B16 v; memcpy(&v,p,16); B16 m=fast_far(v,p+px[0],t)|fast_far(v,p+px[8],t); L2V any; memcpy(&any,&m,16); if(!(any[0]|any[1])) return 0;
    for(int k=2;k<8;k+=2) m&=fast_far(v,p+px[k],t)|fast_far(v,p+px[k+8],t);
    memcpy(&any,&m,16); if(!(any[0]|any[1])) return 0;
    memcpy(lane,&m,16); return 1;
}
typedef struct { const uchar *img; uchar *score; const int *px; int step, w, h, threshold, size; } Fast;
static void fast_part(void *what, size_t part){
    const Fast *f=(const Fast*)what; const int *px=f->px, w=f->w, threshold=f->threshold, from=3+(int)part*f->size, to=from+f->size<f->h-3?from+f->size:f->h-3; uchar *corner=f->score+(size_t)w*(size_t)f->h; B16 far; memset(&far,threshold,16);
    for(int y=from;y<to;y++){ const uchar *row=f->img+(size_t)y*(size_t)f->step; uchar *s=f->score+(size_t)y*(size_t)w, *c=corner+(size_t)y*(size_t)w;
        uchar lane[16]; int until=3;                                         /* the 16 pixels before `until` were looked at together (0: near the end of the row one by one) */
        for(int x=3;x<w-3;x++){
            if(x==until){ while(x+16<=w-3 && !fast_maybe(row+x,px,far,lane)) x+=16; if(x>=w-3) break; until=x+16<=w-3?x+16:0; }
            if(until && !lane[x+16-until]) continue;
            const uchar *p=row+x; int v=p[0], lo=v-threshold, hi=v+threshold, found=0;
            int a=p[px[0]], b=p[px[8]]; if(!((a<lo || a>hi) || (b<lo || b>hi))) continue;
            int count=0; for(int k=0;k<25;k++){ if(p[px[k]]<lo){ if(++count>8){ found=1; break; } } else count=0; }
            if(!found){ count=0; for(int k=0;k<25;k++){ if(p[px[k]]>hi){ if(++count>8){ found=1; break; } } else count=0; } }
            if(found){ c[x]=1; s[x]=(uchar)fast_score(p,px,threshold); } } }
}
static void fast_detect(Pool *P, const uchar *img, int step, int w, int h, int threshold, KPV *out){
    static const int OFF[16][2]={{0,3},{1,3},{2,2},{3,1},{3,0},{3,-1},{2,-2},{1,-3},{0,-3},{-1,-3},{-2,-2},{-3,-1},{-3,0},{-3,1},{-2,2},{-1,3}};
    int px[25]; for(int k=0;k<25;k++) px[k]=OFF[k%16][0]+OFF[k%16][1]*step;
    threshold=threshold<0?0:threshold>255?255:threshold; out->n=0; if(w<7 || h<7) return;
    uchar *score=(uchar*)pool_get(P,(size_t)w*(size_t)h*2), *corner=score+(size_t)w*(size_t)h;
    Fast f={img,score,px,step,w,h,threshold,part_size(h-6,2.0*w)}; moc_parallel(part_count(h-6,f.size),&f,fast_part);
    for(int y=3;y<h-3;y++){ const uchar *s=score+(size_t)y*(size_t)w, *c=corner+(size_t)y*(size_t)w;
        for(int x=3;x<w-3;x++){ if(!c[x]){ uint64_t none[2]; while(x+16<=w-3 && (memcpy(none,c+x,16),!(none[0]|none[1]))) x+=16; if(x>=w-3) break; if(!c[x]) continue; }
            int v=s[x]; if(v>s[x+1] && v>s[x-1] && v>s[x-w-1] && v>s[x-w] && v>s[x-w+1] && v>s[x+w-1] && v>s[x+w] && v>s[x+w+1]) kp_push(P,out,(float)x,(float)y,7.f,-1.f,(float)v,0,-1); } }
    pool_drop(P,score);
}

#include "image_cv_orb.h"

/* ---------- Lua ---------- */
/* keypoints <-> a flat list of seven numbers each */
static void kp_read(lua_State *L, int i, Pool *P, KPV *k){
    lua_Integer n=(lua_Integer)lua_rawlen(L,i)/7; if(n>(1<<24)) n=1<<24;
    for(lua_Integer j=0;j<n;j++){ double v[7]; for(int q=0;q<7;q++){ lua_rawgeti(L,i,j*7+q+1); v[q]=lua_tonumber(L,-1); lua_pop(L,1); } kp_push(P,k,(float)v[0],(float)v[1],(float)v[2],(float)v[3],(float)v[4],(int)v[5],(int)v[6]); }
}
static void kp_write(lua_State *L, const KPV *k){
    lua_createtable(L,k->n*7,0);
    for(int j=0;j<k->n;j++){ const KP *p=k->v+j; lua_Integer b=(lua_Integer)j*7;
        lua_pushnumber(L,p->x); lua_rawseti(L,-2,b+1); lua_pushnumber(L,p->y); lua_rawseti(L,-2,b+2); lua_pushnumber(L,p->size); lua_rawseti(L,-2,b+3); lua_pushnumber(L,p->angle); lua_rawseti(L,-2,b+4);
        lua_pushnumber(L,p->response); lua_rawseti(L,-2,b+5); lua_pushinteger(L,p->octave); lua_rawseti(L,-2,b+6); lua_pushinteger(L,p->class_id); lua_rawseti(L,-2,b+7); }
}
/* how a call ended early -> the Lua error */
static int ended(lua_State *L, Pool *P, int code){
    const char *why=P->why; pool_free(P);
    if(code==SAYS){ lua_pushstring(L,why); return lua_error(L); }
    return luaL_error(L,code==STOPPED?"stopped":"image.cv: out of memory");
}
/* a one-channel matrix of bytes, or nothing; -> its bytes */
static const uchar *gray_arg(lua_State *L, int i, int *w, int *h, int optional){
    if(optional && lua_isnoneornil(L,i)) return NULL;
    Mat *m=mat(L,i); if(m->type!=U8 || m->ch!=1) luaL_argerror(L,i,"one channel of bytes expected"); if(m->rows<1 || m->cols<1) luaL_argerror(L,i,"the cv.mat has no elements"); *w=m->cols; *h=m->rows; return m->data;
}
/* (gray, mask | nil, keypoints | nil, descriptors wanted, max_features, scale_factor, levels, fast_threshold) -> keypoints, bytes of the descriptors (32 for each keypoint) | nil */
static int f_orb(lua_State *L){
    int w, h, mw=0, mh=0; const uchar *img=gray_arg(L,1,&w,&h,0), *mask=gray_arg(L,2,&mw,&mh,1); int given=!lua_isnoneornil(L,3), want=lua_toboolean(L,4);
    OrbOptions o; o.nfeatures=(int)luaL_checkinteger(L,5); o.scale=(double)(float)luaL_checknumber(L,6); o.levels=(int)luaL_checkinteger(L,7); o.fast=(int)luaL_checkinteger(L,8);
    if(mask && (mw!=w || mh!=h)) return luaL_argerror(L,2,"mask of another size");
    if(given) luaL_checktype(L,3,LUA_TTABLE);
    Pool *P=pool_new(L); KPV k={0}; uchar *desc=NULL; int code=setjmp(P->out); if(code) return ended(L,P,code);
    if(given) kp_read(L,3,P,&k);
    if(w>0 && h>0) orb_run(P,img,w,h,mask,&k,given,want?&desc:NULL,&o); else k.n=0;
    kp_write(L,&k); if(desc && k.n>0) lua_pushlstring(L,(const char*)desc,(size_t)k.n*32); else lua_pushnil(L);
    pool_free(P); return 2;
}
/* ---------- cv::FlannBasedMatcher ---------- */
/* The library's index answers approximately and draws from rand(), so the original itself gives other pairs from one call to the next (observed 2026-12-25). Here every row of the query gets its true
   nearest rows, in FLANN's arithmetic: "kdtree" squared differences of single precision numbers summed four at a time, then the root; "lsh" the number of differing bits of bytes.
   (query, train, k, lsh) -> for each row of the query a list of { row of train from 1, distance }, nearest first; the library's sentence when the matrices do not fit. */
static float flann_l2(const float *a, const float *b, int n){
    float r=0; int j=0;
    for(;j<=n-4;j+=4){ float d0=a[j]-b[j], d1=a[j+1]-b[j+1], d2=a[j+2]-b[j+2], d3=a[j+3]-b[j+3]; r+=fmaf(d3,d3,fmaf(d2,d2,fmaf(d0,d0,d1*d1))); }
    for(;j<n;j++){ float d=a[j]-b[j]; r=fmaf(d,d,r); }
    return r;
}
static int f_nearest(lua_State *L){
    Mat *q=mat(L,1), *t=mat(L,2); int K=(int)luaL_checkinteger(L,3), lsh=lua_toboolean(L,4), want=lsh?U8:F32;
#define FLANN_SAYS(file, line, what, fn) do { lua_pushliteral(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/flann/" file ":" #line ": error: (-215:Assertion failed) " what " in function '" fn "'\n"); return lua_error(L); } while(0)
    if(q->rows==0) return lua_createtable(L,0,0), 1;
    if(t->rows==0 || t->type!=want || t->ch!=1){ lua_pushfstring(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/flann/src/miniflann.cpp:315: error: (-210:Unsupported format or combination of formats) in function 'buildIndex_'\n> type=%d\n> ",t->rows==0?0:t->type+(t->ch-1)*8); return lua_error(L); }
    if(q->type!=want || q->ch!=1) FLANN_SAYS("src/miniflann.cpp",495,"query.type() == type && indices.type() == CV_32S && dists.type() == dtype","runKnnSearch_");
    if(q->cols!=t->cols) FLANN_SAYS("include/opencv2/flann/nn_index.h",71,"queries.cols == veclen()","knnSearch");
#undef FLANN_SAYS
    if(K>t->rows) K=t->rows;                                                       /* the original answers with the rows there are */
    static unsigned char bits[256]; if(!bits[1]) for(int i=1;i<256;i++) bits[i]=(unsigned char)(bits[i>>1]+(i&1));
    lua_createtable(L,q->rows,0); float *near=(float*)lua_newuserdatauv(L,(sizeof(float)+sizeof(int))*(size_t)K,0); int *at=(int*)(void*)(near+K); size_t w=(size_t)q->cols;
    for(int i=0;i<q->rows;i++){
        int have=0;
        for(int j=0;j<t->rows;j++){
            if(!(j&4095) && moc_img_stop()) return luaL_error(L,"stopped");
            float d; if(lsh){ const uchar *a=q->data+w*(size_t)i, *b=t->data+w*(size_t)j; int s=0; for(int c=0;c<q->cols;c++) s+=bits[a[c]^b[c]]; d=(float)s; }
            else d=flann_l2((const float*)(const void*)q->data+w*(size_t)i,(const float*)(const void*)t->data+w*(size_t)j,q->cols);
            if(have==K && !(d<near[K-1])) continue; int k=have<K?have++:K-1; while(k>0 && near[k-1]>d){ near[k]=near[k-1]; at[k]=at[k-1]; k--; } near[k]=d; at[k]=j;
        }
        lua_createtable(L,have,0); for(int k=0;k<have;k++){ lua_createtable(L,2,0); lua_pushinteger(L,at[k]+1); lua_rawseti(L,-2,1); lua_pushnumber(L,lsh?near[k]:sqrtf(near[k])); lua_rawseti(L,-2,2); lua_rawseti(L,-2,k+1); } lua_rawseti(L,-3,i+1);
    }
    lua_pop(L,1); return 1;
}

/* (matrix, bytes): the bytes become the content of the matrix */
static int f_put(lua_State *L){
    static const int SIZE[]={1,1,2,2,4,4,8}; Mat *m=mat(L,1); size_t n; const char *s=luaL_checklstring(L,2,&n);
    if(n!=(size_t)m->rows*(size_t)m->cols*(size_t)m->ch*(size_t)SIZE[m->type]) return luaL_error(L,"image.cv: wrong number of bytes"); memcpy(m->data,s,n); return 0;
}
/* (kind[, columns]) -> a matrix without rows: what the original gives for the descriptors of no keypoints, "cv.mat(0x0x1 uint8)" */
static int f_empty(lua_State *L){
    static const char *const KIND[]={"uint8","int8","uint16","int16","int32","float32","float64",NULL}; int type=luaL_checkoption(L,1,NULL,KIND), cols=(int)luaL_optinteger(L,2,0);
    Mat *m=(Mat*)lua_newuserdatauv(L,sizeof *m,0); m->rows=0; m->cols=cols; m->ch=1; m->type=type; m->data=NULL; luaL_setmetatable(L,"cv.mat");
    if(!(m->data=(unsigned char*)calloc(1,64))) return luaL_error(L,"image.cv: out of memory"); return 1;
}
#include "image_cv_brisk.h"
#include "image_cv_sift.h"
#include "image_cv_akaze.h"
#include "image_cv_surf.h"
static const luaL_Reg F2[]={ {"orb",f_orb}, {"brisk",f_brisk}, {"brisk_width",f_brisk_width}, {"nearest",f_nearest}, {"put",f_put}, {"empty",f_empty}, {"sift",f_sift}, {"akaze",f_akaze}, {"surf",f_surf}, {NULL,NULL} };
int moc_image_cv_feat2(lua_State *L){ luaL_newlib(L,F2); return 1; }
