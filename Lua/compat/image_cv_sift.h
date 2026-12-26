/* SIFT (modules/features2d/src/sift.dispatch.cpp and sift.simd.hpp of OpenCV 3.4.20, where SIFT is part of the main features2d module), part of image_cv_feat2.c; with the pieces of imgproc and core it
   stands on: resize INTER_LINEAR of single precision pictures to twice the size and INTER_NEAREST to half, GaussianBlur of single precision pictures (getGaussianKernel through the library's own
   software exp, then the separable filter), cv::hal::exp32f, fastAtan32f, magnitude32f, the closed 3 x 3 solver of Matx and KeyPointsFilter::removeDuplicatedSorted.
   The numbers are those of the library as clang builds it for arm64 (the build the original links): four single precision numbers to a vector, v_fma/v_muladd fused, v_reduce_sum as
   (a0 + a1) + (a2 + a3), and the scalar expressions fused where clang fuses them (a product that is a direct operand of a sum or difference, the left one first). Where the library takes the
   vector path for one part of an array and the scalar path for the rest and the two round differently, both are here, each for the same elements. libm is called where the library calls it
   (powf, cosf, sinf, pow, log). */
#include "image_cv_sift_tab.h"
typedef struct { int nfeatures, layers; double contrast, edge, sigma; } SiftOptions;
typedef struct { int w, h; float *d; } SiftImg;
typedef struct { float *p; size_t cap; } SiftBuf;
enum { SIFT_BORDER=5, SIFT_STEPS=5, SIFT_BINS=36, SIFT_D=4, SIFT_N=8, SIFT_WIDTH=SIFT_D*SIFT_D*SIFT_N, SIFT_KSIZE_MAX=30001 };

static float *sift_new(Pool *P, int w, int h){ return (float*)pool_get(P,sizeof(float)*(size_t)w*(size_t)h); }
static float *sift_room(Pool *P, SiftBuf *b, size_t n){ if(n>b->cap){ if(b->p) pool_drop(P,b->p); b->p=NULL; b->cap=0; b->p=(float*)pool_get(P,sizeof(float)*n); b->cap=n; } return b->p; }
/* cvRound of a single precision number as arm64 gives it (not a number -> 0, too large -> the nearest end), kept far enough from the ends of int for the sums that follow */
static inline int sift_round(float v){ if(v!=v) return 0; if(v>=1e9f) return 1000000000; if(v<=-1e9f) return -1000000000; return (int)lrintf(v); }
static inline float sift_max(float a, float b){ return a<b?b:a; }            /* std::max, std::min: the first argument when they do not compare */
static inline float sift_min(float a, float b){ return b<a?b:a; }

/* ---------- getGaussianKernel(n, sigma, CV_32F): cv::exp(softdouble) of softfloat.cpp, whose operations are the IEEE ones in double (nothing fused) ---------- */
static inline double sift_f64(uint64_t v){ double d; memcpy(&d,&v,sizeof d); return d; }
static double sift_exp64(double x){
    if(x!=x) return x;
    if(isinf(x)) return x>0?x:0.0;
    const double A=sift_f64(0x3f83ce0f3e46f431ULL), A5=1.0/A, A4=sift_f64(0x3fe62e42fefa39f1ULL)/A, A3=sift_f64(0x3fcebfbdff82a45aULL)/A, A2=sift_f64(0x3fac6b08d81fec75ULL)/A,
        A1=sift_f64(0x3f83b2a72b4f3cd3ULL)/A, A0=sift_f64(0x3f55e7aa1566c2a4ULL)/A, pre=sift_f64(0x3ff71547652b82feULL)*64.0, post=1.0/64.0, top=3000.0*64.0;
    double x0=fabs(x)>=2048.0?(x<0?-top:top):x*pre;
    int v=(int)lrint(x0), t=(v>>6)+1023; t=t<0?0:t>2047?2047:t;
    double buf=sift_f64((uint64_t)t<<52);
    x0=(x0-rint(x0))*post;
    double p=A0*x0; p=p+A1; p=p*x0; p=p+A2; p=p*x0; p=p+A3; p=p*x0; p=p+A4; p=p*x0; p=p+A5;
    double r=buf*A; r=r*sift_f64(SIFT_EXP64[v&63]); return r*p;
}
static float *sift_kernel(Pool *P, int n, double sigma){
    int n2=(n-1)/2; float *k=(float*)pool_get(P,sizeof(float)*(size_t)n); double *v=(double*)pool_get(P,sizeof(double)*(size_t)(n2+1));
    double sq=sigma*sigma, scale=-0.125/sq, sum=0;
    for(int i=0,x=1-n;i<n2;i++,x+=2){ v[i]=sift_exp64((double)(x*x)*scale); sum+=v[i]; }
    sum*=2; sum+=1; double mul=1.0/sum;
    for(int i=0;i<n2;i++) k[i]=k[n-1-i]=(float)(v[i]*mul);
    k[n2]=(float)mul; pool_drop(P,v); return k;
}
/* the kernel size GaussianBlur derives from sigma for a single precision picture */
static int sift_ksize(Pool *P, double sigma){ double v=sigma*4*2+1; if(!(v<SIFT_KSIZE_MAX)) leave(P,NO_MEMORY); return cv_round(v)|1; }

/* RowFilter: d[x] = q[x] * k[0], then the products with k[1], k[2] ... are added one after the other, each fused. 32 numbers at a time stay in registers: the same sums as number by number. */
#define SIFT_EIGHT(F) F(0) F(1) F(2) F(3) F(4) F(5) F(6) F(7)
static void sift_row(const float *q, const float *k, int n, float *d, int w){
    int x=0;
    for(;x+32<=w;x+=32){ const float *p=q+x; V4 f=v4_all(k[0]);
#define A(i) V4 a##i=v4_load(p+4*i)*f;
        SIFT_EIGHT(A)
#undef A
        for(int j=1;j<n;j++){ p=q+x+j; f=v4_all(k[j]);
#define A(i) a##i=v4_fma(v4_load(p+4*i),f,a##i);
            SIFT_EIGHT(A)
#undef A
        }
#define A(i) v4_store(d+x+4*i,a##i);
        SIFT_EIGHT(A)
#undef A
    }
    for(;x+4<=w;x+=4){ V4 a=v4_load(q+x)*v4_all(k[0]); for(int j=1;j<n;j++) a=v4_fma(v4_load(q+x+j),v4_all(k[j]),a); v4_store(d+x,a); }
    for(;x<w;x++){ float a=q[x]*k[0]; for(int j=1;j<n;j++) a=fmaf(q[x+j],k[j],a); d[x]=a; }
}
/* SymmColumnFilter: at[-r ... r] the rows, k[0 ... r] the kernel from its middle on */
static void sift_column(const float *const *at, const float *k, int r, float *d, int w){
    int x=0; const V4 zero={0,0,0,0};
    for(;x+32<=w;x+=32){ const float *p=at[0]+x, *q; V4 f=v4_all(k[0]);
#define A(i) V4 a##i=v4_fma(v4_load(p+4*i),f,zero);
        SIFT_EIGHT(A)
#undef A
        for(int j=1;j<=r;j++){ p=at[j]+x; q=at[-j]+x; f=v4_all(k[j]);
#define A(i) a##i=v4_fma(v4_load(p+4*i)+v4_load(q+4*i),f,a##i);
            SIFT_EIGHT(A)
#undef A
        }
#define A(i) v4_store(d+x+4*i,a##i);
        SIFT_EIGHT(A)
#undef A
    }
    for(;x+4<=w;x+=4){ V4 a=v4_fma(v4_load(at[0]+x),v4_all(k[0]),zero); for(int j=1;j<=r;j++) a=v4_fma(v4_load(at[j]+x)+v4_load(at[-j]+x),v4_all(k[j]),a); v4_store(d+x,a); }
    for(;x<w;x++){ float a=fmaf(at[0][x],k[0],0.f); for(int j=1;j<=r;j++) a=fmaf(at[j][x]+at[-j][x],k[j],a); d[x]=a; }
}
/* one row; S: room for it with rx more on both sides. Kernels of up to five numbers go through SymmRowSmallFilter (its last element of an odd row is summed in another order), longer ones through RowFilter */
static void sift_blur_row(const float *s, float *d, int w, float *S, const float *kx, int kw, int rx){
    if(kw==1){ memcpy(d,s,sizeof(float)*(size_t)w); return; }
    memcpy(S,s,sizeof(float)*(size_t)w); for(int x=1;x<=rx;x++){ S[-x]=s[reflect101(-x,w)]; S[w-1+x]=s[reflect101(w-1+x,w)]; }
    if(kw==3){ float k0=kx[1], k1=kx[2]; int even=w&~1;
        for(int x=0;x<even;x++) d[x]=fmaf(S[x],k0,(S[x-1]+S[x+1])*k1);
        if(even<w){ float a=k0*S[even]; d[even]=fmaf(k1,S[even+1]+S[even-1],a); } }
    else if(kw==5){ float k0=kx[2], k1=kx[3], k2=kx[4]; int even=w&~1;
        for(int x=0;x<even;x++) d[x]=fmaf(S[x+2]+S[x-2],k2,fmaf(S[x],k0,(S[x-1]+S[x+1])*k1));
        if(even<w){ float a=k0*S[even]; a=fmaf(k1,S[even+1]+S[even-1],a); d[even]=fmaf(k2,S[even+2]+S[even-2],a); } }
    else sift_row(S-rx,kx,kw,d,w);
}
/* ---------- GaussianBlur(src, dst, Size(), sigma, sigma) of a single precision picture, BORDER_REFLECT_101 ---------- */
static void sift_blur(Pool *P, const SiftImg *src, SiftImg *dst, double sigma){
    int w=src->w, h=src->h, kw=0, kh=0; dst->w=w; dst->h=h; dst->d=sift_new(P,w,h);
    if(h==1) kh=1;
    if(w==1) kw=1;
    if(kw==1 && kh==1){ memcpy(dst->d,src->d,sizeof(float)*(size_t)w*(size_t)h); return; }
    if(kw<=0 && sigma>0) kw=sift_ksize(P,sigma);
    if(kh<=0 && sigma>0) kh=sift_ksize(P,sigma);
    if(!(kw>0 && kh>0)) OPENCV_SAYS(P,"imgproc/src/smooth.dispatch.cpp",294,"ksize.width > 0 && ksize.width % 2 == 1 && ksize.height > 0 && ksize.height % 2 == 1","createGaussianKernels");
    float *kx=sift_kernel(P,kw,sigma), *ky=kh==kw?kx:sift_kernel(P,kh,sigma); int rx=kw/2, ry=kh/2;
    /* the rows a column needs are made just before it: `keep` of them at a time, row y in place y % keep */
    int keep=2*ry+1<h?2*ry+1:h, made=0; float *tmp=sift_new(P,w,keep), *row=(float*)pool_get(P,sizeof(float)*(size_t)(w+2*rx)), *S=row+rx; const float **at=(const float**)pool_get(P,sizeof(float*)*(size_t)kh);
    /* columns: three numbers through SymmColumnSmallFilter, otherwise SymmColumnFilter */
    for(int y=0;y<h;y++){
        if(!(y&31)) check_stop(P);
        for(;made<h && made<=y+ry;made++) sift_blur_row(src->d+(size_t)made*(size_t)w,tmp+(size_t)(made%keep)*(size_t)w,w,S,kx,kw,rx);
        for(int k=-ry;k<=ry;k++) at[ry+k]=tmp+(size_t)(reflect101(y+k,h)%keep)*(size_t)w;
        float *d=dst->d+(size_t)y*(size_t)w;
        if(kh==3){ const float *a=at[0], *b=at[2], *c=at[1]; float k0=ky[1], k1=ky[2]; for(int x=0;x<w;x++) d[x]=fmaf(a[x]+b[x],k1,fmaf(c[x],k0,0.f)); }
        else sift_column(at+ry,ky+ry,ry,d,w);
    }
    pool_drop(P,at);
    pool_drop(P,row); pool_drop(P,tmp); if(ky!=kx) pool_drop(P,ky); pool_drop(P,kx);
}
/* resize(src, dst, twice the size, INTER_LINEAR): the weights are quarters and the pixels whole numbers up to 255, so every product and sum is exact */
static void sift_twice(Pool *P, const float *src, int w, int h, SiftImg *dst){
    int W=2*w, H=2*h; dst->w=W; dst->h=H; dst->d=sift_new(P,W,H);
    int *ofs=(int*)pool_get(P,sizeof(int)*(size_t)W); float *wt=(float*)pool_get(P,sizeof(float)*(size_t)W), *rows=(float*)pool_get(P,sizeof(float)*(size_t)W*(size_t)h);
    for(int x=0;x<W;x++){ float f=(float)(((double)x+0.5)*0.5-0.5); int sx=(int)floorf(f); f-=(float)sx; if(sx<0){ f=0; sx=0; } if(sx>=w-1){ f=0; sx=w-1; } ofs[x]=sx; wt[x]=f; }
    for(int y=0;y<h;y++){ const float *s=src+(size_t)y*(size_t)w; float *d=rows+(size_t)y*(size_t)W; for(int x=0;x<W;x++){ int sx=ofs[x], s1=sx+1<w?sx+1:sx; d[x]=s[sx]*(1.f-wt[x])+s[s1]*wt[x]; } }
    for(int y=0;y<H;y++){ float f=(float)(((double)y+0.5)*0.5-0.5); int sy=(int)floorf(f); f-=(float)sy; int y0=sy<0?0:sy>h-1?h-1:sy, y1=sy+1<0?0:sy+1>h-1?h-1:sy+1;
        const float *a=rows+(size_t)y0*(size_t)W, *b=rows+(size_t)y1*(size_t)W; float *d=dst->d+(size_t)y*(size_t)W, f0=1.f-f; for(int x=0;x<W;x++) d[x]=a[x]*f0+b[x]*f; }
    pool_drop(P,rows); pool_drop(P,wt); pool_drop(P,ofs);
}
/* resize(src, dst, half the size, INTER_NEAREST) */
static void sift_half(Pool *P, const SiftImg *src, SiftImg *dst){
    int w=src->w/2, h=src->h/2; if(w<=0 || h<=0) OPENCV_SAYS(P,"imgproc/src/resize.cpp",4055,"inv_scale_x > 0","resize");
    dst->w=w; dst->h=h; dst->d=sift_new(P,w,h); int *ofs=(int*)pool_get(P,sizeof(int)*(size_t)w); double ifx=1./((double)w/src->w), ify=1./((double)h/src->h);
    for(int x=0;x<w;x++){ int sx=cv_floor(x*ifx); ofs[x]=sx<src->w-1?sx:src->w-1; }
    for(int y=0;y<h;y++){ int sy=cv_floor(y*ify); if(sy>src->h-1) sy=src->h-1; const float *s=src->d+(size_t)sy*(size_t)src->w; float *d=dst->d+(size_t)y*(size_t)w; for(int x=0;x<w;x++) d[x]=s[ofs[x]]; }
    pool_drop(P,ofs);
}
/* createInitialImage: the picture as single precision numbers, twice the size when the first octave is -1, blurred up to sigma (the picture itself is taken to have sigma 0.5) */
static void sift_base(Pool *P, const uchar *img, int w, int h, int twice, float sigma, SiftImg *out){
    SiftImg g; g.w=w; g.h=h; g.d=sift_new(P,w,h); for(size_t i=0,n=(size_t)w*(size_t)h;i<n;i++) g.d[i]=(float)img[i];
    float diff=sqrtf(sift_max(fmaf(sigma,sigma,twice?-1.f:-0.25f),0.01f));
    if(twice){ SiftImg big; sift_twice(P,g.d,w,h,&big); pool_drop(P,g.d); g=big; }
    sift_blur(P,&g,out,(double)diff); pool_drop(P,g.d);
}

/* ---------- cv::hal::exp32f, fastAtan32f, magnitude32f ---------- */
#define SIFT_A0 .9670371139572337719125840413672004409288e-2
static void sift_exp(float *v, int n){
    static const float A4=(float)(1.000000000000002438532970795181890933776/SIFT_A0), A3=(float)(.6931471805521448196800669615864773144641/SIFT_A0), A2=(float)(.2402265109513301490103372422686535526573/SIFT_A0),
        A1=(float)(.5550339366753125211915322047004666939128e-1/SIFT_A0);
    static const double pre=1.4426950408889634073599246810019*64, top=3000.*64;
    const float lo=(float)(-top/pre), hi=(float)(top/pre), post=(float)(1./64);
    for(int i=0;i<n;i++){
        float x=sift_min(sift_max(v[i],lo),hi); x*=(float)pre;
        int xi=(int)lrintf(x), t=(xi>>6)+127; x=(x-(float)xi)*post; t=t<0?0:t>255?255:t;
        uint32_t ub=(uint32_t)t<<23, ut=SIFT_EXP32[xi&63]; float b, tab; memcpy(&b,&ub,sizeof b); memcpy(&tab,&ut,sizeof tab);
        float z=x+A1; z=fmaf(z,x,A2); z=fmaf(z,x,A3); z=fmaf(z,x,A4); float s=b*tab; v[i]=s*z;
    }
}
#undef SIFT_A0
/* degrees; not in place. Eight or more: the vector code does them all (90 - a from the rounded a); fewer: the scalar code (fused) */
static void sift_atan(const float *Y, const float *X, float *A, int n){
    static const float p1=0.9997878412794807f*(float)(180/3.1415926535897932384626433832795), p3=-0.3258083974640975f*(float)(180/3.1415926535897932384626433832795), p5=0.1555786518463281f*(float)(180/3.1415926535897932384626433832795), p7=-0.04432655554792128f*(float)(180/3.1415926535897932384626433832795);
    if(n<8){ for(int i=0;i<n;i++) A[i]=fast_atan2(Y[i],X[i]); return; }
    for(int i=0;i<n;i++){ float x=X[i], y=Y[i], ax=fabsf(x), ay=fabsf(y), lo=ax<ay?ax:ay, hi=ax>ay?ax:ay, c=lo/(hi+(float)DBL_EPSILON), cc=c*c, a=fmaf(fmaf(fmaf(cc,p7,p5),cc,p3),cc,p1)*c;
        if(!(ax>=ay)) a=90.f-a;
        if(x<0) a=180.f-a;
        if(y<0) a=360.f-a;
        A[i]=a; }
}
static void sift_magnitude(const float *X, const float *Y, float *M, int n){ for(int i=0;i<n;i++){ float x=X[i], y=Y[i]; M[i]=sqrtf(fmaf(x,x,y*y)); } }

/* ---------- calcOrientationHist: the histogram of gradient directions around a point of one picture of the pyramid; -> its largest entry ---------- */
static float sift_orientations(Pool *P, SiftBuf *B, const SiftImg *img, int px, int py, int radius, float sigma, float *hist){
    const int n=SIFT_BINS; float buf[SIFT_BINS+4], *th=buf+2, scale=-1.f/(2.f*sigma*sigma); int w=img->w, h=img->h, k=0;
    int i0=-radius>1-py?-radius:1-py, i1=radius<h-2-py?radius:h-2-py, j0=-radius>1-px?-radius:1-px, j1=radius<w-2-px?radius:w-2-px;
    size_t room=(i1>=i0 && j1>=j0)?(size_t)(i1-i0+1)*(size_t)(j1-j0+1):0; float *X=sift_room(P,B,room*4+4), *Y=X+room, *O=Y+room, *W=O+room;
    for(int i=0;i<n;i++) th[i]=0.f;
    for(int i=i0;i<=i1;i++){ const float *p=img->d+(size_t)(py+i)*(size_t)w+px;
        for(int j=j0;j<=j1;j++){ X[k]=p[j+1]-p[j-1]; Y[k]=p[j-w]-p[j+w]; W[k]=(float)(i*i+j*j)*scale; k++; } }
    int len=k; sift_exp(W,len); sift_atan(Y,X,O,len); sift_magnitude(X,Y,X,len);
    k=len&~3;                                                                 /* up to here the vector loop: the product is rounded before it is added; the rest is fused */
    for(int q=0;q<len;q++){ int bin=(int)lrintf((n/360.f)*O[q]); if(bin>=n) bin-=n; if(bin<0) bin+=n;
        if(q<k){ float t=W[q]*X[q]; th[bin]+=t; } else th[bin]=fmaf(W[q],X[q],th[bin]); }
    th[-1]=th[n-1]; th[-2]=th[n-2]; th[n]=th[0]; th[n+1]=th[1];
    for(int i=0;i<n;i++) hist[i]=fmaf(th[i-2]+th[i+2],1.f/16.f,fmaf(th[i-1]+th[i+1],4.f/16.f,th[i]*(6.f/16.f)));
    float top=hist[0]; for(int i=1;i<n;i++) top=sift_max(top,hist[i]);
    return top;
}

/* ---------- adjustLocalExtrema: the extremum between the pixels and layers (Lowe, section 4); weak and edge-like ones are dropped. g: the L + 3 blurred pictures of one octave; the library keeps their
   L + 2 differences as pictures of their own, here (five of them were as large as all the rest) each is taken where it is needed: layer l is g[l + 1] - g[l] ---------- */
static inline float sift_cross(float a, float b, float c, float d){ return fmaf(a,b,-(c*d)); }                                        /* a*b - c*d */
static inline float sift_three(float p, float a, float q, float b, float r, float c){ return fmaf(r,c,fmaf(p,a,-(q*b))); }        /* p*a - q*b + r*c */
#define SIFT_PREV(o) (g1[o]-g0[o])
#define SIFT_IMG(o) (g2[o]-g1[o])
#define SIFT_NEXT(o) (g3[o]-g2[o])
static int sift_adjust(const SiftImg *g, KP *kpt, int octv, int *layer, int *r, int *c, int L, float contrast, float edge, float sigma){
    const float img_scale=1.f/255, deriv=img_scale*0.5f, second=img_scale, cross=img_scale*0.25f;
    float xi=0, xr=0, xc=0; int i=0, w=g[0].w, h=g[0].h;
    for(;i<SIFT_STEPS;i++){
        size_t at=(size_t)*r*(size_t)w+(size_t)*c; const float *g0=g[*layer-1].d+at, *g1=g[*layer].d+at, *g2=g[*layer+1].d+at, *g3=g[*layer+2].d+at;
        float b0=(SIFT_IMG(1)-SIFT_IMG(-1))*deriv, b1=(SIFT_IMG(w)-SIFT_IMG(-w))*deriv, b2=(SIFT_NEXT(0)-SIFT_PREV(0))*deriv, v2=SIFT_IMG(0)*2;
        float dxx=(SIFT_IMG(1)+SIFT_IMG(-1)-v2)*second, dyy=(SIFT_IMG(w)+SIFT_IMG(-w)-v2)*second, dss=(SIFT_NEXT(0)+SIFT_PREV(0)-v2)*second;
        float dxy=(SIFT_IMG(w+1)-SIFT_IMG(w-1)-SIFT_IMG(-w+1)+SIFT_IMG(-w-1))*cross, dxs=(SIFT_NEXT(1)-SIFT_NEXT(-1)-SIFT_PREV(1)+SIFT_PREV(-1))*cross, dys=(SIFT_NEXT(w)-SIFT_NEXT(-w)-SIFT_PREV(w)+SIFT_PREV(-w))*cross;
        /* Matx33f(dxx, dxy, dxs, dxy, dyy, dys, dxs, dys, dss).solve(dD, DECOMP_LU): by determinants; zeros when it is singular */
        float x0=0, x1=0, x2=0, d=sift_three(dxx,sift_cross(dyy,dss,dys,dys),dxy,sift_cross(dxy,dss,dxs,dys),dxs,sift_cross(dxy,dys,dxs,dyy));
        if(d!=0){ d=1/d;
            x0=d*sift_three(b0,sift_cross(dyy,dss,dys,dys),dxy,sift_cross(b1,dss,dys,b2),dxs,sift_cross(b1,dys,dyy,b2));
            x1=d*sift_three(dxx,sift_cross(b1,dss,dys,b2),b0,sift_cross(dxy,dss,dys,dxs),dxs,sift_cross(dxy,b2,b1,dxs));
            x2=d*sift_three(dxx,sift_cross(dyy,b2,b1,dys),dxy,sift_cross(dxy,b2,b1,dxs),b0,sift_cross(dxy,dys,dyy,dxs)); }
        xi=-x2; xr=-x1; xc=-x0;
        if(xi!=xi || xr!=xr || xc!=xc) return 0;
        if(fabsf(xi)<0.5f && fabsf(xr)<0.5f && fabsf(xc)<0.5f) break;
        if(fabsf(xi)>(float)(INT_MAX/3) || fabsf(xr)>(float)(INT_MAX/3) || fabsf(xc)>(float)(INT_MAX/3)) return 0;
        *c+=(int)lrintf(xc); *r+=(int)lrintf(xr); *layer+=(int)lrintf(xi);
        if(*layer<1 || *layer>L || *c<SIFT_BORDER || *c>=w-SIFT_BORDER || *r<SIFT_BORDER || *r>=h-SIFT_BORDER) return 0;
    }
    if(i>=SIFT_STEPS) return 0;
    size_t at=(size_t)*r*(size_t)w+(size_t)*c; const float *g0=g[*layer-1].d+at, *g1=g[*layer].d+at, *g2=g[*layer+1].d+at, *g3=g[*layer+2].d+at;
    float b0=(SIFT_IMG(1)-SIFT_IMG(-1))*deriv, b1=(SIFT_IMG(w)-SIFT_IMG(-w))*deriv, b2=(SIFT_NEXT(0)-SIFT_PREV(0))*deriv;
    float t=fmaf(b2,xi,fmaf(b1,xr,fmaf(b0,xc,0.f))), contr=fmaf(SIFT_IMG(0),img_scale,t*0.5f);
    if(fabsf(contr)*(float)L<contrast) return 0;
    float v2=SIFT_IMG(0)*2.f, dxx=(SIFT_IMG(1)+SIFT_IMG(-1)-v2)*second, dyy=(SIFT_IMG(w)+SIFT_IMG(-w)-v2)*second, dxy=(SIFT_IMG(w+1)-SIFT_IMG(w-1)-SIFT_IMG(-w+1)+SIFT_IMG(-w-1))*cross, tr=dxx+dyy, det=fmaf(dxx,dyy,-(dxy*dxy));
    if(det<=0 || tr*tr*edge>=(edge+1)*(edge+1)*det) return 0;
    kpt->x=((float)*c+xc)*(float)(1<<octv); kpt->y=((float)*r+xr)*(float)(1<<octv);
    kpt->octave=octv+(*layer<<8)+(int)((unsigned)cv_round(((double)xi+0.5)*255)<<16);
    kpt->size=sigma*powf(2.f,((float)*layer+xi)/(float)L)*(float)(1<<octv)*2;
    kpt->response=fabsf(contr);
    return 1;
}
#undef SIFT_PREV
#undef SIFT_IMG
#undef SIFT_NEXT
/* findScaleSpaceExtrema of one octave: g its L + 3 blurred pictures. Three rows of every difference are at hand at a time; the order in which the points are found does not matter, sift_unique sorts them. */
static void sift_extrema(Pool *P, SiftBuf *B, const SiftImg *g, int o, int threshold, const SiftOptions *opt, KPV *out){
    const int n=SIFT_BINS, L=opt->layers; float hist[SIFT_BINS], thr=(float)threshold; int w=g[0].w, h=g[0].h; if(w<=2*SIFT_BORDER || h<=2*SIFT_BORDER) return;
    float *dog=(float*)pool_get(P,sizeof(float)*3*(size_t)(L+2)*(size_t)w); const V4 least4=v4_all(thr);
    for(int r=SIFT_BORDER,made=SIFT_BORDER-1;r<h-SIFT_BORDER;r++){
        if(!(r&15)) check_stop(P);
        for(;made<=r+1;made++) for(int l=0;l<L+2;l++){ const float *a=g[l+1].d+(size_t)made*(size_t)w, *b=g[l].d+(size_t)made*(size_t)w; float *restrict d=dog+(size_t)(3*l+made%3)*(size_t)w; int x=0;
            for(;x+4<=w;x+=4) v4_store(d+x,v4_load(a+x)-v4_load(b+x));
            for(;x<w;x++) d[x]=a[x]-b[x]; }
        for(int i=1;i<=L;i++){
            const float *lay[9]; for(int q=0;q<3;q++) for(int v=0;v<3;v++) lay[3*q+v]=dog+(size_t)(3*(q==0?i:q==1?i-1:i+1)+(r-1+v)%3)*(size_t)w;
            const float *mid=lay[1];
            for(int c=SIFT_BORDER;c<w-SIFT_BORDER;c++){
                /* four pixels none of which is far enough from 0 and at the same time no less (no more, below 0) than its two neighbours */
                while(c+4<=w-SIFT_BORDER){ V4 v=v4_load(mid+c), p=v4_load(mid+c-1), q=v4_load(mid+c+1); if(v4_any(((v>least4)|(-v>least4))&(((v>0.f)&(v>=p)&(v>=q))|((v<0.f)&(v<=p)&(v<=q))))) break; c+=4; }
                if(c>=w-SIFT_BORDER) break;
                float val=mid[c]; int ok=1;
                if(!(fabsf(val)>thr)) continue;
                if(val>0){ for(int q=0;q<9 && ok;q++){ const float *p=lay[q]+c; ok=val>=p[-1] && val>=p[0] && val>=p[1]; } }
                else if(val<0){ for(int q=0;q<9 && ok;q++){ const float *p=lay[q]+c; ok=val<=p[-1] && val<=p[0] && val<=p[1]; } }
                else continue;
                if(!ok) continue;
                KP kpt; memset(&kpt,0,sizeof kpt); kpt.angle=-1.f; kpt.class_id=-1; int r1=r, c1=c, layer=i;
                if(!sift_adjust(g,&kpt,o,&layer,&r1,&c1,L,(float)opt->contrast,(float)opt->edge,(float)opt->sigma)) continue;
                float scl=kpt.size*0.5f/(float)(1<<o), top=sift_orientations(P,B,g+layer,c1,r1,sift_round(4.5f*scl),1.5f*scl,hist), least=(float)(top*0.8f);
                for(int j=0;j<n;j++){ int l=j>0?j-1:n-1, r2=j<n-1?j+1:0;
                    if(hist[j]>hist[l] && hist[j]>hist[r2] && hist[j]>=least){
                        float bin=(float)j+0.5f*(hist[l]-hist[r2])/(fmaf(hist[j],-2.f,hist[l])+hist[r2]); bin=bin<0?(float)n+bin:bin>=(float)n?bin-(float)n:bin;
                        kpt.angle=fmaf(-(360.f/n),bin,360.f); if(fabsf(kpt.angle-360.f)<FLT_EPSILON) kpt.angle=0.f;
                        kp_add(P,out,&kpt,1); } }
            }
        }
    }
    pool_drop(P,dog);
}

/* ---------- calcSIFTDescriptor: 4 x 4 histograms of 8 directions around a point of one picture of the pyramid -> 128 numbers, 0 ... 255 ---------- */
static void sift_descriptor(Pool *P, SiftBuf *B, const SiftImg *img, float fx, float fy, float ori, float scl, float *dst){
    const int d=SIFT_D, n=SIFT_N; int px=sift_round(fx), py=sift_round(fy), rows=img->h, cols=img->w, k=0;
    float cos_t=cosf(ori*(float)(3.1415926535897932384626433832795/180)), sin_t=sinf(ori*(float)(3.1415926535897932384626433832795/180)), per=n/360.f, exp_scale=-1.f/(d*d*0.5f), width=3.f*scl;
    int radius=sift_round(width*1.4142135623730951f*(d+1)*0.5f), diag=(int)sqrt((double)cols*cols+(double)rows*rows); if(diag<radius) radius=diag;
    cos_t/=width; sin_t/=width;
    float hist[(SIFT_D+2)*(SIFT_D+2)*(SIFT_N+2)], raw[SIFT_WIDTH]; memset(hist,0,sizeof hist);
    int i0=-radius>1-py?-radius:1-py, i1=radius<rows-2-py?radius:rows-2-py, j0=-radius>1-px?-radius:1-px, j1=radius<cols-2-px?radius:cols-2-px;
    size_t room=(i1>=i0 && j1>=j0)?(size_t)(i1-i0+1)*(size_t)(j1-j0+1):0; float *X=sift_room(P,B,room*6+6), *Y=X+room, *O=Y+room, *W=O+room, *RB=W+room, *CB=RB+room;
    for(int i=i0;i<=i1;i++){ const float *p=img->d+(size_t)(py+i)*(size_t)cols+px;
        for(int j=j0;j<=j1;j++){
            float c_rot=fmaf((float)j,cos_t,-((float)i*sin_t)), r_rot=fmaf((float)j,sin_t,(float)i*cos_t), rbin=r_rot+(float)(d/2)-0.5f, cbin=c_rot+(float)(d/2)-0.5f;
            if(rbin>-1 && rbin<d && cbin>-1 && cbin<d){ X[k]=p[j+1]-p[j-1]; Y[k]=p[j-cols]-p[j+cols]; RB[k]=rbin; CB[k]=cbin; W[k]=fmaf(c_rot,c_rot,r_rot*r_rot)*exp_scale; k++; } } }
    int len=k; sift_atan(Y,X,O,len); sift_magnitude(X,Y,Y,len); sift_exp(W,len);
    for(k=0;k<len;k++){
        float rbin=RB[k], cbin=CB[k], obin=(O[k]-ori)*per, mag=Y[k]*W[k]; int r0=(int)floorf(rbin), c0=(int)floorf(cbin), o0=obin!=obin?0:obin>=1e9f?n:obin<=-1e9f?-n:(int)floorf(obin);
        rbin-=(float)r0; cbin-=(float)c0; obin-=(float)o0;
        if(o0<0) o0+=n;
        if(o0>=n) o0-=n;
        float v_r1=mag*rbin, v_r0=mag-v_r1, v_rc11=v_r1*cbin, v_rc10=v_r1-v_rc11, v_rc01=v_r0*cbin, v_rc00=v_r0-v_rc01;
        float v_rco111=v_rc11*obin, v_rco110=v_rc11-v_rco111, v_rco101=v_rc10*obin, v_rco100=v_rc10-v_rco101, v_rco011=v_rc01*obin, v_rco010=v_rc01-v_rco011, v_rco001=v_rc00*obin, v_rco000=v_rc00-v_rco001;
        /* an angle outside 0 ... 360 (a keypoint of the script: -1 when it gives none) leaves o0 outside 0 ... n - 1; the library then adds to the neighbouring cells, and outside its histogram
           where there is none: those additions are left out here */
        int idx=((r0+1)*(d+2)+c0+1)*(n+2)+o0; const float add[8]={v_rco000,v_rco001,v_rco010,v_rco011,v_rco100,v_rco101,v_rco110,v_rco111};
        static const int at[8]={0,1,SIFT_N+2,SIFT_N+3,(SIFT_D+2)*(SIFT_N+2),(SIFT_D+2)*(SIFT_N+2)+1,(SIFT_D+3)*(SIFT_N+2),(SIFT_D+3)*(SIFT_N+2)+1};
        for(int q=0;q<8;q++){ int e=idx+at[q]; if(e>=0 && e<(SIFT_D+2)*(SIFT_D+2)*(SIFT_N+2)) hist[e]+=add[q]; }
    }
    for(int i=0;i<d;i++) for(int j=0;j<d;j++){ int idx=((i+1)*(d+2)+(j+1))*(n+2); hist[idx]+=hist[idx+n]; hist[idx+1]+=hist[idx+n+1]; for(k=0;k<n;k++) raw[(i*d+j)*n+k]=hist[idx+k]; }
    float acc[4]={0,0,0,0}; for(k=0;k<SIFT_WIDTH;k+=4) for(int q=0;q<4;q++) acc[q]=fmaf(raw[k+q],raw[k+q],acc[q]);
    float s01=acc[0]+acc[1], s23=acc[2]+acc[3], nrm2=s01+s23, thr=sqrtf(nrm2)*0.2f;
    nrm2=0; for(k=0;k<SIFT_WIDTH;k++){ float v=sift_min(raw[k],thr); raw[k]=v; nrm2=fmaf(v,v,nrm2); }
    nrm2=512.f/sift_max(sqrtf(nrm2),FLT_EPSILON);
    for(k=0;k<SIFT_WIDTH;k++){ float v=raw[k]*nrm2, q=v!=v?0.f:v>=1e9f?1e9f:v<=-1e9f?-1e9f:(float)lrintf(v); dst[k]=sift_min(sift_max(q,0.f),255.f); }
}

/* ---------- KeyPointsFilter::removeDuplicatedSorted ---------- */
static int sift_order(const void *pa, const void *pb){
    const KP *a=(const KP*)pa, *b=(const KP*)pb;
    if(a->x!=b->x) return a->x<b->x?-1:1;
    if(a->y!=b->y) return a->y<b->y?-1:1;
    if(a->size!=b->size) return a->size>b->size?-1:1;
    if(a->angle!=b->angle) return a->angle<b->angle?-1:1;
    if(a->response!=b->response) return a->response>b->response?-1:1;
    if(a->octave!=b->octave) return a->octave>b->octave?-1:1;
    if(a->class_id!=b->class_id) return a->class_id>b->class_id?-1:1;
    return 0;
}
static void sift_unique(KPV *k){
    if(k->n<2) return;
    qsort(k->v,(size_t)k->n,sizeof(KP),sift_order);
    int i=0; for(int j=1;j<k->n;j++){ const KP *a=k->v+i, *b=k->v+j; if(a->x!=b->x || a->y!=b->y || a->size!=b->size || a->angle!=b->angle) k->v[++i]=k->v[j]; }
    k->n=i+1;
}
static inline void sift_unpack(const KP *p, int *octave, int *layer, float *scale){
    int o=p->octave&255; *layer=(p->octave>>8)&255; o=o<128?o:(-128|o); *octave=o; *scale=o>=0?(o<31?1.f/(float)(1<<o):0.f):(float)(1<<-o);
}

/* SIFT_Impl::detectAndCompute. given: the keypoints are the script's (compute). desc: NULL, or where the descriptors go (128 single precision numbers for each keypoint that is left). */
static void sift_run(Pool *P, const uchar *img, int w, int h, const uchar *mask, KPV *k, int given, float **desc, const SiftOptions *opt){
    int L=opt->layers, first=-1, octaves=0, layers=0;
    if(given){
        first=0; int top=INT_MIN;
        for(int i=0;i<k->n;i++){ int o, l; float s; sift_unpack(k->v+i,&o,&l,&s); if(o<first) first=o; if(o>top) top=o; if(l-2>layers) layers=l-2; }
        if(!(first>=-1 && layers<=L)) OPENCV_SAYS(P,"features2d/src/sift.dispatch.cpp",497,"firstOctave >= -1 && actualNLayers <= nOctaveLayers","detectAndCompute");
        if(k->n==0) return;
        octaves=top-first+1;
    } else k->n=0;
    SiftImg base; sift_base(P,img,w,h,first<0,(float)opt->sigma,&base);
    int nOct=octaves>0?octaves:cv_round(log((double)(base.w<base.h?base.w:base.h))/log(2.)-2)-first; if(nOct<0) nOct=0;
    SiftImg *g=(SiftImg*)pool_get(P,sizeof(SiftImg)*(size_t)(nOct?nOct:1)*(size_t)(L+3)); SiftBuf B={NULL,0};
    double *sig=(double*)pool_get(P,sizeof(double)*(size_t)(L+3)), kk=pow(2.,1./L); sig[0]=opt->sigma;
    for(int i=1;i<L+3;i++){ double prev=pow(kk,(double)(i-1))*opt->sigma, total=prev*kk; sig[i]=sqrt(fma(total,total,-(prev*prev))); }
    int threshold=cv_floor(0.5*opt->contrast/L*255*1);
    for(int o=0;o<nOct;o++){
        SiftImg *q=g+(size_t)o*(size_t)(L+3);
        for(int i=0;i<L+3;i++){
            check_stop(P);
            if(o==0 && i==0) q[0]=base; else if(i==0) sift_half(P,q-3,q); else sift_blur(P,q+i-1,q+i,sig[i]);    /* a new octave starts from the picture with twice the sigma: layer L of the one before */
        }
        if(given) continue;
        sift_extrema(P,&B,q,o,threshold,opt,k);
        for(int i=0;i<L+3;i++) if(i==0 || i>L){ pool_drop(P,q[i].d); q[i].d=NULL; }        /* points lie on the layers 1 ... L, and the next octave starts from L */
    }
    if(!given){
        sift_unique(k);
        if(opt->nfeatures>0) retain_best(k,opt->nfeatures);
        for(int i=0;i<k->n;i++){ KP *p=k->v+i; p->octave=(p->octave&~255)|((p->octave+first)&255); p->x*=0.5f; p->y*=0.5f; p->size*=0.5f; }
        if(mask) keep_masked(k,mask,w);
    }
    if(!desc || k->n==0) return;
    float *out=(float*)pool_get(P,sizeof(float)*SIFT_WIDTH*(size_t)k->n); *desc=out;
    for(int i=0;i<k->n;i++){
        const KP *p=k->v+i; int o, l; float scale; sift_unpack(p,&o,&l,&scale);
        if(!(i&15)) check_stop(P);
        if(!(o>=first && l<=L+2) || o-first>=nOct) OPENCV_SAYS(P,"features2d/src/sift.dispatch.cpp",415,"octave >= firstOctave && layer <= nOctaveLayers+2","operator()");
        float size=p->size*scale, angle=360.f-p->angle; if(fabsf(angle-360.f)<FLT_EPSILON) angle=0.f;
        sift_descriptor(P,&B,g+(size_t)(o-first)*(size_t)(L+3)+l,p->x*scale,p->y*scale,angle,size*0.5f,out+(size_t)i*SIFT_WIDTH);
    }
}
/* (gray, mask | nil, keypoints | nil, descriptors wanted, max_features, octave_layers, contrast_threshold, edge_threshold, sigma) -> keypoints, bytes of the descriptors (128 single precision
   numbers for each keypoint) | nil */
static int f_sift(lua_State *L){
    int w, h, mw=0, mh=0; const uchar *img=gray_arg(L,1,&w,&h,0), *mask=gray_arg(L,2,&mw,&mh,1); int given=!lua_isnoneornil(L,3), want=lua_toboolean(L,4);
    SiftOptions o; o.nfeatures=(int)luaL_checkinteger(L,5); o.layers=(int)luaL_checkinteger(L,6); o.contrast=luaL_checknumber(L,7); o.edge=luaL_checknumber(L,8); o.sigma=luaL_checknumber(L,9);
    if(mask && (mw!=w || mh!=h)) return luaL_argerror(L,2,"mask of another size");
    if(o.layers<1 || o.layers>250) return luaL_argerror(L,6,"octave_layers out of range");
    if(given) luaL_checktype(L,3,LUA_TTABLE);
    Pool P; memset(&P,0,sizeof P); KPV k={0}; float *desc=NULL; int code=setjmp(P.out); if(code) return ended(L,&P,code);
    if(given) kp_read(L,3,&P,&k);
    if(w>0 && h>0) sift_run(&P,img,w,h,mask,&k,given,want?&desc:NULL,&o); else k.n=0;
    kp_write(L,&k); if(desc && k.n>0) lua_pushlstring(L,(const char*)desc,(size_t)k.n*SIFT_WIDTH*sizeof(float)); else lua_pushnil(L);
    pool_free(&P); return 2;
}
