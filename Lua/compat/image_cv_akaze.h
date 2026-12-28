/* AKAZE (modules/features2d/src/akaze.cpp, kaze/AKAZEFeatures.cpp, kaze/fed.cpp, kaze/nldiffusion_functions.cpp of OpenCV 3.4.20), part of image_cv_feat2.c, with the pieces of imgproc and core it stands
   on for single precision pictures: sepFilter2D (filter.simd.hpp: GaussianBlur, Scharr, the derivative kernels), resize INTER_AREA (resize.cpp), convertTo, exp, the array form of fastAtan2 and the
   2 x 2 case of solve.
   Arithmetic. The numbers only come out as the library's when every sum is rounded where the library rounds it, and that depends on how the library was compiled for the phone (clang, arm64, NEON):
   - v_muladd / v_fma of the universal intrinsics are one fused operation on arm64 (intrin_neon.hpp: vfmaq_f32); written fmaf() here;
   - in plain C++ expressions clang joins a product with the sum or difference it stands in (the left product first), also one fused operation; written fmaf() here, in clang's order;
   - the filters work AK_LANES numbers at a time and finish a row with scalar code that in a few places rounds differently (noted where it does); NEON has 4 lanes.
   Everything else stays unfused (FP_CONTRACT OFF in image_cv_feat2.c). cosf, sinf, powf, expf, sqrtf are the C library's, as in the library. */
#include "image_cv_akaze_tab.h"
#ifndef AK_LANES
#define AK_LANES 4
#endif
enum { AK_KAZE_UPRIGHT=2, AK_KAZE=3, AK_MLDB_UPRIGHT=4, AK_MLDB=5, AK_BAD_DIFFUSIVITY=16, AK_KMAX=31 };
typedef struct { int dtype, dsize, dchan, omax, nsub, diff; float thr; } AkOptions;
typedef struct { int w, h, octave, sigma_size, border, nsteps; float esigma, etime, ratio; float *tau, *Lt, *Lx, *Ly, *Ldet; uchar *kp; } AkEvo;
#define AK_SAYS(P, line, what, fn) OPENCV_SAYS(P, "features2d/src/kaze/AKAZEFeatures.cpp", line, what, fn)
static inline int ak_divup(int a, int b){ return (a+b-1)/b; }
static float *ak_new(Pool *P, int w, int h){ return (float*)pool_get(P,sizeof(float)*(size_t)w*(size_t)h); }

/* ---------- sepFilter2D of single precision numbers (filter.simd.hpp) ---------- */
/* getKernelType: 1 symmetrical, -1 asymmetrical, 0 neither */
static int ak_kind(const float *k, int n){ int s=1, a=1; if(!(n&1)) return 0; for(int i=0;i<n;i++){ if(k[i]!=k[n-1-i]) s=0; if(k[i]!=-k[n-1-i]) a=0; } return s?1:a?-1:0; }
/* one row: S[-n/2 ... w-1+n/2] -> D[0 ... w-1]. Up to 5 taps with symmetry: SymmRowSmallFilter (vector part, then pairs, then single numbers); otherwise RowFilter. */
static void ak_row(const float *S, float *D, int w, const float *k, int n, int kind){
    int r=n/2, i=0; const float *kx=k+r;
    if(kind==0 || n>5){ for(;i<w;i++){ const float *s=S+i-r; float a=s[0]*k[0]; for(int j=1;j<n;j++) a=fmaf(s[j],k[j],a); D[i]=a; } return; }
    int v=n==1?0:w-w%AK_LANES, p=v+((w-v)&~1);
    if(kind>0){
        if(n==3){
            if(fabsf(kx[0])==2 && kx[1]==1){ if(kx[0]>0) for(;i<v;i++){ float x=S[i]; D[i]=(S[i-1]+S[i+1])+(x+x); } else for(;i<v;i++){ float x=S[i]; D[i]=(S[i-1]+S[i+1])-(x+x); } }
            else for(;i<v;i++) D[i]=fmaf(S[i],kx[0],(S[i-1]+S[i+1])*kx[1]);
            if(kx[0]==2 && kx[1]==1) for(;i<p;i++) D[i]=(S[i-1]+S[i]*2)+S[i+1];
            else if(kx[0]==-2 && kx[1]==1) for(;i<p;i++) D[i]=(S[i-1]-S[i]*2)+S[i+1];
            else for(;i<p;i++) D[i]=fmaf(S[i],kx[0],(S[i-1]+S[i+1])*kx[1]);
        } else if(n==5){
            if(kx[0]==-2 && kx[1]==0 && kx[2]==1){ for(;i<v;i++){ float x=S[i]; D[i]=(S[i-2]+S[i+2])-(x+x); } for(;i<p;i++) D[i]=(-2*S[i]+S[i-2])+S[i+2]; }
            else for(;i<p;i++) D[i]=fmaf(S[i+2]+S[i-2],kx[2],fmaf(S[i],kx[0],(S[i-1]+S[i+1])*kx[1]));
        }
        for(;i<w;i++){ float a=kx[0]*S[i]; for(int j=1;j<=r;j++) a=fmaf(kx[j],S[i+j]+S[i-j],a); D[i]=a; }      /* the last number of an odd rest: another order than above */
    } else {
        if(n==3){ if(kx[0]==0 && kx[1]==1) for(;i<p;i++) D[i]=S[i+1]-S[i-1]; else for(;i<p;i++) D[i]=(S[i+1]-S[i-1])*kx[1]; }
        else if(n==5){ for(;i<v;i++) D[i]=fmaf(S[i+2]-S[i-2],kx[2],(S[i+1]-S[i-1])*kx[1]); for(;i<p;i++) D[i]=fmaf(S[i+1]-S[i-1],kx[1],(S[i+2]-S[i-2])*kx[2]); }
        for(;i<w;i++){ float a=kx[0]*S[i]; for(int j=1;j<=r;j++) a=fmaf(kx[j],S[i+j]-S[i-j],a); D[i]=a; }
    }
}
/* one row of the result from the rows R[-n/2 ... n/2]: ColumnFilter, SymmColumnSmallFilter (3 taps), SymmColumnFilter; delta is 0 */
static void ak_col(const float *const *R, float *D, int w, const float *k, int n, int kind){
    int r=n/2, i=0; const float *ky=k+r;
    if(kind==0){ for(;i<w;i++){ float a=k[0]*R[-r][i]; for(int j=1;j<n;j++) a=fmaf(k[j],R[j-r][i],a); D[i]=a; } return; }
    if(n==3){
        const float *S0=R[-1], *S1=R[0], *S2=R[1]; int v=w-w%AK_LANES;
        if(kind>0){
            if(fabsf(ky[0])==2 && ky[1]==1){ if(ky[0]>0) for(;i<v;i++){ float x=S1[i]; D[i]=(S0[i]+S2[i])+(x+x); } else for(;i<v;i++){ float x=S1[i]; D[i]=(S0[i]+S2[i])-(x+x); } }
            else for(;i<v;i++) D[i]=fmaf(S0[i]+S2[i],ky[1],S1[i]*ky[0]);
            if(ky[0]==2 && ky[1]==1) for(;i<w;i++) D[i]=(S0[i]+S1[i]*2)+S2[i];
            else if(ky[0]==-2 && ky[1]==1) for(;i<w;i++) D[i]=(S0[i]-S1[i]*2)+S2[i];
            else for(;i<w;i++) D[i]=fmaf(S0[i]+S2[i],ky[1],S1[i]*ky[0]);
        } else {
            if(fabsf(ky[1])==1){ if(ky[1]<0){ const float *t=S0; S0=S2; S2=t; } for(;i<w;i++) D[i]=S2[i]-S0[i]; }
            else for(;i<w;i++) D[i]=(S2[i]-S0[i])*ky[1];
        }
        return;
    }
    if(kind>0) for(;i<w;i++){ float a=R[0][i]*ky[0]; for(int j=1;j<=r;j++) a=fmaf(R[j][i]+R[-j][i],ky[j],a); D[i]=a; }
    else for(;i<w;i++){ float a=0; for(int j=1;j<=r;j++) a=fmaf(R[j][i]-R[-j][i],ky[j],a); D[i]=a; }
}
static inline int ak_edge(int p, int n, int replicate){ if((unsigned)p<(unsigned)n) return p; return replicate?(p<0?0:n-1):reflect101(p,n); }
/* dst may be src. replicate: BORDER_REPLICATE, otherwise BORDER_REFLECT_101 */
static void ak_sep(Pool *P, const float *src, int w, int h, float *dst, const float *kx, int nx, const float *ky, int ny, int replicate){
    int rx=nx/2, ry=ny/2, kindx=ak_kind(kx,nx), kindy=ak_kind(ky,ny);
    float *rows=ak_new(P,w,h), *line=(float*)pool_get(P,sizeof(float)*(size_t)(w+2*rx)); const float **R=(const float**)pool_get(P,sizeof(float*)*(size_t)ny);
    check_stop(P);
    for(int y=0;y<h;y++){ const float *s=src+(size_t)y*(size_t)w; for(int x=-rx;x<0;x++) line[x+rx]=s[ak_edge(x,w,replicate)]; memcpy(line+rx,s,sizeof(float)*(size_t)w); for(int x=w;x<w+rx;x++) line[x+rx]=s[ak_edge(x,w,replicate)];
        ak_row(line+rx,rows+(size_t)y*(size_t)w,w,kx,nx,kindx); }
    check_stop(P);
    for(int y=0;y<h;y++){ for(int j=-ry;j<=ry;j++) R[j+ry]=rows+(size_t)ak_edge(y+j,h,replicate)*(size_t)w; ak_col(R+ry,dst+(size_t)y*(size_t)w,w,ky,ny,kindy); }
    pool_drop(P,(void*)R); pool_drop(P,line); pool_drop(P,rows);
}
/* getGaussianKernel(n, sigma, CV_32F) for the two blurs AKAZE makes: 9 taps with sigma (double)1.6f, 5 taps with sigma 1; the library's numbers (they come out of its own software arithmetic) */
static const float AK_G9[9]={ 0x1.688382p-7f, 0x1.61b0d8p-5f, 0x1.d59472p-4f, 0x1.a5d752p-3f, 0x1.006a08p-2f, 0x1.a5d752p-3f, 0x1.d59472p-4f, 0x1.61b0d8p-5f, 0x1.688382p-7f };
static const float AK_G5[5]={ 0x1.be5f0ep-5f, 0x1.f41fd6p-3f, 0x1.9c4868p-2f, 0x1.f41fd6p-3f, 0x1.be5f0ep-5f };
static void ak_scharr(Pool *P, const float *src, int w, int h, float *dst, int dx){
    static const float D[3]={ -1, 0, 1 }, S[3]={ 3, 10, 3 };
    if(dx) ak_sep(P,src,w,h,dst,D,3,S,3,0); else ak_sep(P,src,w,h,dst,S,3,D,3,0);
}

/* ---------- resize(..., INTER_AREA) of one channel of single precision numbers, shrinking ---------- */
typedef struct { int si, di; float alpha; } AkTab;
static int ak_area_tab(int ssize, int dsize, double scale, AkTab *tab){
    int k=0;
    for(int dx=0;dx<dsize;dx++){
        double fsx1=dx*scale, fsx2=fsx1+scale, cell=scale<ssize-fsx1?scale:ssize-fsx1; int sx1=cv_ceil(fsx1), sx2=cv_floor(fsx2);
        if(sx2>ssize-1) sx2=ssize-1;
        if(sx1>sx2) sx1=sx2;
        if(sx1-fsx1>1e-3){ tab[k].di=dx; tab[k].si=sx1-1; tab[k++].alpha=(float)((sx1-fsx1)/cell); }
        for(int sx=sx1;sx<sx2;sx++){ tab[k].di=dx; tab[k].si=sx; tab[k++].alpha=(float)(1.0/cell); }
        if(fsx2-sx2>1e-3){ double a=fsx2-sx2; if(a>1.) a=1.; if(a>cell) a=cell; tab[k].di=dx; tab[k].si=sx2; tab[k++].alpha=(float)(a/cell); }
    }
    return k;
}
static void ak_area(Pool *P, const float *src, int sw, int sh, float *dst, int dw, int dh){
    double scale_x=1./((double)dw/sw), scale_y=1./((double)dh/sh); int ix=cv_round(scale_x), iy=cv_round(scale_y);
    check_stop(P);
    if(fabs(scale_x-ix)<DBL_EPSILON && fabs(scale_y-iy)<DBL_EPSILON){
        int area=ix*iy, w1=sw/ix; float scale=1.f/(float)area;
        for(int dy=0;dy<dh;dy++){
            float *D=dst+(size_t)dy*(size_t)dw; int sy0=dy*iy, wv=sy0+iy<=sh?w1:0, dx=0; const float *S=src+(size_t)sy0*(size_t)sw;
            if(sy0>=sh){ for(dx=0;dx<dw;dx++) D[dx]=0; continue; }
            if(ix==2 && iy==2) for(int v=wv-wv%AK_LANES;dx<v;dx++){ const float *s=S+2*dx; D[dx]=((s[0]+s[1])+(s[sw]+s[sw+1]))*0.25f; }      /* ResizeAreaFastVec_SIMD_32f; the rest of the row adds in another order */
            for(;dx<wv;dx++){ const float *s=S+(size_t)dx*(size_t)ix; float sum=0; int q=0, c=0;
                for(;q<=area-4;q+=4){ float t=s[(size_t)(q/ix)*(size_t)sw+(size_t)(q%ix)]; for(c=1;c<4;c++) t+=s[(size_t)((q+c)/ix)*(size_t)sw+(size_t)((q+c)%ix)]; sum+=t; }
                for(;q<area;q++) sum+=s[(size_t)(q/ix)*(size_t)sw+(size_t)(q%ix)];
                D[dx]=sum*scale; }
            for(;dx<dw;dx++){ float sum=0; int count=0, sx0=dx*ix;
                if(sx0>=sw){ D[dx]=0; }
                for(int sy=0;sy<iy;sy++){ if(sy0+sy>=sh) break; for(int sx=0;sx<ix;sx++){ if(sx0+sx>=sw) break; sum+=S[(size_t)sy*(size_t)sw+(size_t)(sx0+sx)]; count++; } }
                D[dx]=sum/(float)count; }
        }
        return;
    }
    AkTab *xt=(AkTab*)pool_get(P,sizeof(AkTab)*2*(size_t)(sw+sh)), *yt=xt+2*sw; int nx=ak_area_tab(sw,dw,scale_x,xt), ny=ak_area_tab(sh,dh,scale_y,yt);
    float *buf=(float*)pool_get(P,sizeof(float)*2*(size_t)dw), *sum=buf+dw; int prev=ny>0?yt[0].di:0;
    for(int j=0;j<ny;j++){
        float beta=yt[j].alpha; int dy=yt[j].di; const float *S=src+(size_t)yt[j].si*(size_t)sw;
        for(int dx=0;dx<dw;dx++) buf[dx]=0;
        for(int q=0;q<nx;q++) buf[xt[q].di]=fmaf(S[xt[q].si],xt[q].alpha,buf[xt[q].di]);
        if(dy!=prev){ float *D=dst+(size_t)prev*(size_t)dw; for(int dx=0;dx<dw;dx++){ D[dx]=sum[dx]; sum[dx]=beta*buf[dx]; } prev=dy; }
        else for(int dx=0;dx<dw;dx++) sum[dx]=fmaf(beta,buf[dx],sum[dx]);
    }
    if(ny>0){ float *D=dst+(size_t)prev*(size_t)dw; for(int dx=0;dx<dw;dx++) D[dx]=sum[dx]; }
    pool_drop(P,buf); pool_drop(P,xt);
}

/* ---------- cv::exp of single precision numbers (mathfuncs_core.simd.hpp) ---------- */
static float ak_exp(float x0){
    static const double A0=.9670371139572337719125840413672004409288e-2, prescale=1.4426950408889634073599246810019*64, maxv=3000.*64;
    const float A4=(float)(1.000000000000002438532970795181890933776/A0), A3=(float)(.6931471805521448196800669615864773144641/A0), A2=(float)(.2402265109513301490103372422686535526573/A0),
        A1=(float)(.5550339366753125211915322047004666939128e-1/A0), minval=(float)(-maxv/prescale), maxval=(float)(maxv/prescale);
    x0=x0>minval?x0:minval; x0=x0<maxval?x0:maxval; x0*=(float)prescale;
    int xi=cv_roundf(x0), t=(xi>>6)+127; x0=(x0-(float)xi)*(float)(1./64); t=t<0?0:t>255?255:t;
    union { uint32_t i; float f; } b; b.i=(uint32_t)t<<23;
    return fmaf(fmaf(fmaf(x0+A1,x0,A2),x0,A3),x0,A4)*(AK_EXPTAB[xi&63]*b.f);
}

/* ---------- Fast Explicit Diffusion: the step sizes of one cycle (fed.cpp) ---------- */
static int ak_prime(int number){
    if(number<=1) return 0;
    if(number==2 || number==3 || number==5 || number==7) return 1;
    if(number%2==0 || number%3==0 || number%5==0 || number%7==0) return 0;
    int is=1, upper=(int)sqrtf(1.0f+(float)number); for(int d=11;d<=upper;d+=2) if(number%d==0) is=0;
    return is;
}
static int ak_fed(Pool *P, float t, float tau_max, float **out){
    int n=(int)ceilf(sqrtf(3.0f*t/tau_max+0.25f)-0.5f-1.0e-8f); *out=NULL;
    if(n<=0) return 0;
    if(n>(1<<20)) leave(P,NO_MEMORY);
    float scale=3.0f*t/(tau_max*(float)(n*(n+1))), c=1.0f/(4.0f*(float)n+2.0f), d=scale*tau_max/2.0f, *tau=(float*)pool_get(P,sizeof(float)*2*(size_t)n), *tauh=tau+n;
    for(int k=0;k<n;k++){ float hc=cosf((float)3.1415926535897932384626433832795*(2.0f*(float)k+1.0f)*c); tauh[k]=d/(hc*hc); }
    int kappa=n/2, prime=n+1; while(!ak_prime(prime)) prime++;
    /* One step: the library reads the number in front of its list (index -1), which is not its own memory. With the C library of the PC that number is 0; here it is 0 always
       (the original gave the PC's result for octave_layers = 20, which is made of such cycles). */
    for(int k=0,l=0;l<n;++k,++l){ int index; while((index=((k+1)*kappa)%prime-1)>=n) k++; tau[l]=index<0?0.f:tauh[index]; }
    *out=tau; return n;
}

/* ---------- the scale space ---------- */
static AkEvo *ak_levels(Pool *P, int w, int h, const AkOptions *o, int *count){
    float smax=0; AkEvo *ev=NULL; int n=0, cap=0, omax=o->omax;
    if(o->dtype==AK_MLDB_UPRIGHT || o->dtype==AK_MLDB) smax=10.0f*sqrtf(2.0f); else if(o->dtype==AK_KAZE_UPRIGHT || o->dtype==AK_KAZE) smax=12.0f*sqrtf(2.0f);
    if(o->nsub>(1<<12)) leave(P,NO_MEMORY);
    for(int i=0,power=1;i<=omax-1 && i<31;i++,power*=2){
        float rfactor=1.0f/(float)power; int lh=(int)((float)h*rfactor), lw=(int)((float)w*rfactor);
        if((lw<80 || lh<40) && i!=0) break;
        for(int j=0;j<o->nsub;j++){
            if(n==cap){ cap=cap?cap*2:16; ev=(AkEvo*)pool_grow(P,ev,sizeof(AkEvo)*(size_t)cap); }
            AkEvo *e=ev+n++; memset(e,0,sizeof *e); e->w=lw; e->h=lh; e->esigma=1.6f*powf(2.f,(float)j/(float)o->nsub+(float)i); e->sigma_size=cv_roundf(e->esigma*1.5f/(float)power);
            e->etime=0.5f*(e->esigma*e->esigma); e->octave=i; e->ratio=(float)power; e->border=cv_roundf(smax*(float)e->sigma_size)+1;
        }
    }
    for(int i=1;i<n;i++) ev[i].nsteps=ak_fed(P,ev[i].etime-ev[i-1].etime,0.25f,&ev[i].tau);
    *count=n; return ev;
}
/* compute_kcontrast: the gradient size below which 70 % of the pixels with a gradient lie, 300 bins */
static float ak_kcontrast(Pool *P, const float *Lx, const float *Ly, int w, int h){
    enum { NBINS=300 }; int hist[NBINS]; memset(hist,0,sizeof hist);
    if(w<2 || h<2) OPENCV_SAYS(P,"core/src/matrix.cpp",250,"s >= 0","setSize");
    int cols=w-2, total=cols*(h-2); float *modg=(float*)pool_get(P,sizeof(float)*(size_t)(total>0?total:1)), *m=modg, hmax=0.0f;
    for(int i=1;i<h-1;i++){ const float *lx=Lx+(size_t)i*(size_t)w+1, *ly=Ly+(size_t)i*(size_t)w+1; for(int j=0;j<cols;j++){ float dist=sqrtf(fmaf(lx[j],lx[j],ly[j]*ly[j])); *m++=dist; hmax=hmax<dist?dist:hmax; } }
    if(hmax==0.0f){ pool_drop(P,modg); return 0.03f; }
    float scale=(float)(NBINS-1)/hmax; for(int i=0;i<total;i++){ int b=(int)(modg[i]*scale); hist[b<0?0:b>=NBINS?NBINS-1:b]++; }
    pool_drop(P,modg);
    int nthreshold=(int)((float)(total-hist[0])*0.7f), nelements=0;
    for(int k=1;k<NBINS;k++){ if(nelements>=nthreshold) return hmax*(float)k/(float)NBINS; nelements+=hist[k]; }
    return 0.03f;
}
/* pm_g1, pm_g2, weickert_diffusivity, charbonnier_diffusivity */
static void ak_flow(const float *Lx, const float *Ly, float *dst, size_t n, float k, int kind){
    float inv=1.0f/(k*k);
    for(size_t i=0;i<n;i++){ float g=fmaf(Lx[i],Lx[i],Ly[i]*Ly[i]);
        if(kind==0) dst[i]=ak_exp(-inv*g);
        else if(kind==1) dst[i]=1.0f/fmaf(g,inv,1.0f);
        else if(kind==2){ float dL=inv*g; dst[i]=1.0f-ak_exp(-3.315f/(dL*dL*dL*dL)); }
        else dst[i]=1.0f/sqrtf(fmaf(inv,g,1.0f)); }
}
/* nld_step_scalar_one_lane: one explicit step of the diffusion; Lt += step */
static void ak_nld(float *Lt, const float *Lf, float *step, int w, int h, float size){
#define AK_T(c, n) (Lf[c]+Lf[n]), (Lt[n]-Lt[c])
    for(int y=0;y<h;y++){ size_t b=(size_t)y*(size_t)w; float *d=step+b; int top=y==0, bottom=y==h-1;
        for(int x=0;x<w;x++){ size_t c=b+(size_t)x; int left=x==0, right=x==w-1; float r;
            if(top || bottom){
                if(left || right){ d[x]=0.0f; continue; }
                r=fmaf(AK_T(c,top?c+(size_t)w:c-(size_t)w),fmaf(AK_T(c,c+1),(Lf[c]+Lf[c-1])*(Lt[c-1]-Lt[c])));
            }
            else if(left) r=fmaf(AK_T(c,c-(size_t)w),fmaf(AK_T(c,c+1),(Lf[c]+Lf[c+(size_t)w])*(Lt[c+(size_t)w]-Lt[c])));
            else if(right) r=fmaf(AK_T(c,c-(size_t)w),fmaf(AK_T(c,c-1),(Lf[c]+Lf[c+(size_t)w])*(Lt[c+(size_t)w]-Lt[c])));
            else r=fmaf(AK_T(c,c-(size_t)w),fmaf(AK_T(c,c+(size_t)w),fmaf(AK_T(c,c+1),(Lf[c]+Lf[c-1])*(Lt[c-1]-Lt[c]))));
            d[x]=r*size; } }
#undef AK_T
    for(size_t i=0,n=(size_t)w*(size_t)h;i<n;i++) Lt[i]+=step[i];
}
/* DeterminantHessianResponse: the derivatives of the smoothed picture at the scale of the level (kept: Lx, Ly) and the determinant of the Hessian */
static void ak_hessian(Pool *P, AkEvo *e, const float *smooth, int want_det){
    int s=e->sigma_size, n=3+2*(s-1), w=e->w, h=e->h; float d[AK_KMAX], m[AK_KMAX];
    if(s<1 || n>AK_KMAX) leave(P,NO_MEMORY);
    memset(d,0,sizeof d); memset(m,0,sizeof m); d[0]=-1; d[n-1]=1;
    if(s==1){ m[0]=m[2]=(float)(3*(1./32)); m[1]=(float)(10*(1./32)); }
    else { float wq=10.0f/3.0f, norm=1.0f/(2.0f*(float)s*(wq+2.0f)); m[0]=norm; m[n/2]=wq*norm; m[n-1]=norm; }
    e->Lx=ak_new(P,w,h); e->Ly=ak_new(P,w,h); ak_sep(P,smooth,w,h,e->Lx,d,n,m,n,0); ak_sep(P,smooth,w,h,e->Ly,m,n,d,n,0);
    if(!want_det) return;
    float *xx=ak_new(P,w,h), *xy=ak_new(P,w,h), *yy=ak_new(P,w,h), q=(float)(s*s*s*s); e->Ldet=ak_new(P,w,h);
    ak_sep(P,e->Lx,w,h,xx,d,n,m,n,0); ak_sep(P,e->Lx,w,h,xy,m,n,d,n,0); ak_sep(P,e->Ly,w,h,yy,m,n,d,n,0);
    for(size_t i=0,N=(size_t)w*(size_t)h;i<N;i++) e->Ldet[i]=fmaf(xx[i],yy[i],-(xy[i]*xy[i]))*q;
    pool_drop(P,yy); pool_drop(P,xy); pool_drop(P,xx);
}
static void ak_space(Pool *P, const uchar *img, int w, int h, AkEvo *ev, int n, const AkOptions *o, int want_det){
    size_t N=(size_t)w*(size_t)h; float *f=ak_new(P,w,h), *sm=ak_new(P,w,h), a=(float)(1.0/255.0), kcontrast=0;
    for(size_t i=0;i<N;i++) f[i]=(float)img[i]*a;
    ak_sep(P,f,w,h,sm,AK_G9,9,AK_G9,9,1); ev[0].Lt=ak_new(P,w,h); memcpy(ev[0].Lt,sm,sizeof(float)*N);
    if(n>1){ float *t=ak_new(P,w,h), *lx=ak_new(P,w,h), *ly=ak_new(P,w,h); ak_sep(P,f,w,h,t,AK_G5,5,AK_G5,5,1); ak_scharr(P,t,w,h,lx,1); ak_scharr(P,t,w,h,ly,0); kcontrast=ak_kcontrast(P,lx,ly,w,h); pool_drop(P,ly); pool_drop(P,lx); pool_drop(P,t); }
    pool_drop(P,f); ak_hessian(P,ev,sm,want_det); pool_drop(P,sm);
    for(int i=1;i<n;i++){
        AkEvo *e=ev+i, *p=e-1; int lw=e->w, lh=e->h; size_t M=(size_t)lw*(size_t)lh; e->Lt=ak_new(P,lw,lh);
        if(e->octave>p->octave){ ak_area(P,p->Lt,p->w,p->h,e->Lt,lw,lh); kcontrast*=0.75f; } else memcpy(e->Lt,p->Lt,sizeof(float)*M);
        float *s=ak_new(P,lw,lh), *lx=ak_new(P,lw,lh), *ly=ak_new(P,lw,lh), *flow=ak_new(P,lw,lh);
        ak_sep(P,e->Lt,lw,lh,s,AK_G5,5,AK_G5,5,1); ak_scharr(P,s,lw,lh,lx,1); ak_scharr(P,s,lw,lh,ly,0);
        if(o->diff<0 || o->diff>3) leave(P,AK_BAD_DIFFUSIVITY);
        ak_flow(lx,ly,flow,M,kcontrast,o->diff);
        for(int j=0;j<e->nsteps;j++){ check_stop(P); ak_nld(e->Lt,flow,lx,lw,lh,e->tau[j]*0.5f); }
        pool_drop(P,flow); pool_drop(P,ly); pool_drop(P,lx); ak_hessian(P,e,s,want_det); pool_drop(P,s);
    }
}

/* ---------- keypoints ---------- */
/* find_neighbor_point: a keypoint of the layer within the radius (the library's window: y - r ... y + r - 1), -1 when none */
static int ak_near(const uchar *mask, int w, int h, int x, int y, int r){
    for(int i=y-r;i<y+r;i++){ if(i<0 || i>=h) continue; for(int j=x-r;j<x+r;j++){ if(j<0 || j>=w || mask[(size_t)i*(size_t)w+(size_t)j]==0) continue; int dx=j-x, dy=i-y; if(dx*dx+dy*dy<=r*r) return i*w+j; } }
    return -1;
}
static void ak_extrema(Pool *P, AkEvo *ev, int n, float threshold){
    for(int i=0;i<n;i++){
        AkEvo *e=ev+i; int w=e->w, h=e->h, r=e->sigma_size; const float *ldet=e->Ldet; e->kp=(uchar*)pool_get(P,(size_t)w*(size_t)h); check_stop(P);
        if(e->border+1>=h) continue;
        for(int y=e->border;y<h-e->border;y++){ const float *curr=ldet+(size_t)y*(size_t)w, *prev=curr-w, *next=curr+w;
            for(int x=e->border;x<w-e->border;x++){ float v=curr[x];
                if(v<=threshold) continue;
                if(v<=curr[x-1] || v<=curr[x+1]) continue;
                if(v<=prev[x-1] || v<=prev[x] || v<=prev[x+1]) continue;
                if(v<=next[x-1] || v<=next[x] || v<=next[x+1]) continue;
                int idx=ak_near(e->kp,w,h,x,y,r);
                if(idx>=0){ if(v>ldet[idx]) e->kp[idx]=0; else continue; }
                e->kp[(size_t)y*(size_t)w+(size_t)x]=1; } }
    }
    for(int i=1;i<n;i++){ AkEvo *e=ev+i, *p=e-1; int ratio=(int)e->ratio/(int)p->ratio, r=e->sigma_size*ratio; size_t j=0;
        for(int y=0;y<e->h;y++) for(int x=0;x<e->w;x++,j++){ if(!e->kp[j]) continue; int idx=ak_near(p->kp,p->w,p->h,x*ratio,y*ratio,r); if(idx>=0 && e->Ldet[j]>p->Ldet[idx]) p->kp[idx]=0; } }
    for(int i=n-2;i>=0;i--){ AkEvo *e=ev+i, *q=e+1; int ratio=(int)q->ratio/(int)e->ratio, r=q->sigma_size; size_t j=0;
        for(int y=0;y<e->h;y++) for(int x=0;x<e->w;x++,j++){ if(!e->kp[j]) continue; int idx=ak_near(q->kp,q->w,q->h,x/ratio,y/ratio,r); if(idx>=0 && e->Ldet[j]>q->Ldet[idx]) q->kp[idx]=0; } }
}
/* Do_Subpixel_Refinement: a parabola through the neighbours (solve of a 2 x 2 system, in double) */
static void ak_refine(Pool *P, const AkEvo *ev, int n, KPV *out){
    for(int i=0;i<n;i++){ const AkEvo *e=ev+i; const float *ldet=e->Ldet; float ratio=e->ratio; int cols=e->w; size_t j=0;
        for(int y=0;y<e->h;y++) for(int x=0;x<e->w;x++,j++){
            if(!e->kp[j]) continue;
            if(x<1 || y<1 || x>=e->w-1 || y>=e->h-1) continue;                                 /* cannot happen with the library's borders */
            const float *c=ldet+(size_t)y*(size_t)cols+x;
            float Dx=0.5f*(c[1]-c[-1]), Dy=0.5f*(c[cols]-c[-cols]), Dxx=(c[1]+c[-1])-2.0f*c[0], Dyy=(c[cols]+c[-cols])-2.0f*c[0], Dxy=0.25f*(((c[cols+1]+c[-cols-1])-c[-cols+1])-c[cols-1]);
            float b0=-Dx, b1=-Dy, dx=0.0f, dy=0.0f; double det=(double)Dxx*Dyy-(double)Dxy*Dxy;
            if(det!=0.){ det=1./det; dx=(float)(((double)b0*Dyy-(double)b1*Dxy)*det); dy=(float)(((double)b1*Dxx-(double)b0*Dxy)*det); }
            if(fabsf(dx)>1.0f || fabsf(dy)>1.0f) continue;
            float half=.5f*(ratio-1.f); kp_push(P,out,(float)x*ratio+fmaf(dx,ratio,half),(float)y*ratio+fmaf(dy,ratio,half),e->esigma*1.5f*2.0f,0.0f,c[0],e->octave,i);
        } }
}
/* the array form of fastAtan2, in radians (v_atan_f32) */
static inline float ak_atan(float y, float x){
    static const float p1=0.9997878412794807f*(float)(180/3.1415926535897932384626433832795), p3=-0.3258083974640975f*(float)(180/3.1415926535897932384626433832795), p5=0.1555786518463281f*(float)(180/3.1415926535897932384626433832795), p7=-0.04432655554792128f*(float)(180/3.1415926535897932384626433832795);
    float ax=fabsf(x), ay=fabsf(y), c=(ax<ay?ax:ay)/((ax>ay?ax:ay)+(float)DBL_EPSILON), cc=c*c, a=fmaf(fmaf(fmaf(cc,p7,p5),cc,p3),cc,p1)*c;
    if(!(ax>=ay)) a=90.f-a;
    if(x<0) a=180.f-a;
    if(y<0) a=360.f-a;
    return a*(float)(3.1415926535897932384626433832795/180);
}
/* Compute_Main_Orientation: the strongest sum of the derivatives in a window of 60 degrees turning around the point */
static void ak_orientation(Pool *P, KP *kp, const AkEvo *ev){
    static const float gauss25[7][7]={
        { 0.02546481f, 0.02350698f, 0.01849125f, 0.01239505f, 0.00708017f, 0.00344629f, 0.00142946f }, { 0.02350698f, 0.02169968f, 0.01706957f, 0.01144208f, 0.00653582f, 0.00318132f, 0.00131956f },
        { 0.01849125f, 0.01706957f, 0.01342740f, 0.00900066f, 0.00514126f, 0.00250252f, 0.00103800f }, { 0.01239505f, 0.01144208f, 0.00900066f, 0.00603332f, 0.00344629f, 0.00167749f, 0.00069579f },
        { 0.00708017f, 0.00653582f, 0.00514126f, 0.00344629f, 0.00196855f, 0.00095820f, 0.00039744f }, { 0.00344629f, 0.00318132f, 0.00250252f, 0.00167749f, 0.00095820f, 0.00046640f, 0.00019346f },
        { 0.00142946f, 0.00131956f, 0.00103800f, 0.00069579f, 0.00039744f, 0.00019346f, 0.00008024f } };
    enum { N=109, SLICES=42, WIN=7 };
    const AkEvo *e=ev+kp->class_id; int scale=cv_roundf(0.5f*kp->size/e->ratio), x0=cv_roundf(kp->x/e->ratio), y0=cv_roundf(kp->y/e->ratio), n=0, slice[SLICES+1], sorted[N], bin[N]; float resX[N], resY[N];
    if(!(x0-6*scale>=0 && x0+6*scale<e->w)) AK_SAYS(P,1294,"x0 - 6 * scale >= 0 && x0 + 6 * scale < Lx.cols","Sample_Derivative_Response_Radius6");
    if(!(y0-6*scale>=0 && y0+6*scale<e->h)) AK_SAYS(P,1295,"y0 - 6 * scale >= 0 && y0 + 6 * scale < Lx.rows","Sample_Derivative_Response_Radius6");
    const float step=(float)(2.0*3.1415926535897932384626433832795/SLICES);
    memset(slice,0,sizeof slice);
    for(int i=-6;i<=6;i++) for(int j=-6;j<=6;j++) if(i*i+j*j<36){
        float wgt=gauss25[i<0?-i:i][j<0?-j:j]; size_t at=(size_t)(y0+i*scale)*(size_t)e->w+(size_t)(x0+j*scale); resX[n]=wgt*e->Lx[at]; resY[n]=wgt*e->Ly[at];
        int b=(int)(ak_atan(resY[n],resX[n])/step); if(b<0 || b>=SLICES) b=0; bin[n]=b; slice[b]++; n++; }
    for(int i=1;i<=SLICES;i++) slice[i]+=slice[i-1];
    for(int i=0;i<N;i++) sorted[--slice[bin[i]]]=i;
    float maxX=0.0f, maxY=0.0f;
    for(int i=slice[0];i<slice[WIN];i++){ maxX+=resX[sorted[i]]; maxY+=resY[sorted[i]]; }
    float maxNorm=fmaf(maxX,maxX,maxY*maxY);
    for(int sn=1;sn<=SLICES-WIN;sn++){
        if(slice[sn]==slice[sn-1] && slice[sn+WIN]==slice[sn+WIN-1]) continue;
        float sumX=0.0f, sumY=0.0f; for(int i=slice[sn];i<slice[sn+WIN];i++){ sumX+=resX[sorted[i]]; sumY+=resY[sorted[i]]; }
        float norm=fmaf(sumX,sumX,sumY*sumY); if(norm>maxNorm){ maxNorm=norm; maxX=sumX; maxY=sumY; }
    }
    for(int sn=SLICES-WIN+1;sn<SLICES;sn++){
        int remain=sn+WIN-SLICES;
        if(slice[sn]==slice[sn-1] && slice[remain]==slice[remain-1]) continue;
        float sumX=0.0f, sumY=0.0f; for(int i=slice[sn];i<slice[SLICES];i++){ sumX+=resX[sorted[i]]; sumY+=resY[sorted[i]]; } for(int i=slice[0];i<slice[remain];i++){ sumX+=resX[sorted[i]]; sumY+=resY[sorted[i]]; }
        float norm=fmaf(sumX,sumX,sumY*sumY); if(norm>maxNorm){ maxNorm=norm; maxX=sumX; maxY=sumY; }
    }
    kp->angle=fast_atan2(maxY,maxX);
}

/* ---------- descriptors ---------- */
static inline int ak_scale(float v){ return v>1048576.f?1048576:v<-1048576.f?-1048576:v==v?cv_roundf(v):-1048576; }     /* cvRound; far outside any picture: every sample falls outside either way */
static inline int32_t ak_toggle(float v){ union { float f; int32_t i; } u; u.f=v; return u.i<0?u.i^0x7fffffff:u.i; }                      /* CV_TOGGLE_FLT: numbers compared as integers */
static inline float ak_ratio(int octave){ return (float)(int)(1u<<((unsigned)octave&31u)); }             /* (float)(1 << octave), as arm64 shifts */
/* cvRound of a sample position; outside 0 ... n - 1 (or not a number): -1 */
static inline int ak_at(float v, int n){ if(!(v>-2.f && v<(float)n+1.f)) return -1; int r=cv_roundf(v); return r<0 || r>=n?-1:r; }
/* Get_MLDB_Full_Descriptor: means of the picture and of the two derivatives (turned with the keypoint) over 2 x 2, 3 x 3 and 4 x 4 cells, each pair of cells compared */
static void ak_mldb_full(Pool *P, const KP *kp, const AkEvo *ev, uchar *desc, int size, int chan){
    static const int STEP[3]={ 10, 7, 5 };                                                   /* pattern 10: 10, divUp(20, 3), divUp(10, 2) */
    if(chan>3) AK_SAYS(P,1956,"options_->descriptor_channels <= max_channels","Get_MLDB_Full_Descriptor");
    const AkEvo *e=ev+kp->class_id; float values[16*3], ratio=ak_ratio(kp->octave), scale=(float)ak_scale(0.5f*kp->size/ratio), xf=kp->x/ratio, yf=kp->y/ratio, angle=kp->angle*(float)(3.1415926535897932384626433832795/180.f), co=cosf(angle), si=sinf(angle);
    int dpos=0;
    if(chan<1) AK_SAYS(P,1986,"dpos == 486","Get_MLDB_Full_Descriptor");
    memset(desc,0,(size_t)size);
    for(int lvl=0;lvl<3;lvl++){
        int count=(lvl+2)*(lvl+2), step=STEP[lvl], pos=0;
        for(int i=-10;i<10;i+=step) for(int j=-10;j<10;j+=step){
            float di=0.0f, dx=0.0f, dy=0.0f; int ns=0;
            for(int k=i;k<i+step;k++) for(int l=j;l<j+step;l++){
                float sy=yf+fmaf((float)l*co,scale,(float)k*si*scale), sx=xf+fmaf((float)(-l)*si,scale,(float)k*co*scale); int y1=ak_at(sy,e->h), x1=ak_at(sx,e->w);
                if(y1<0 || x1<0) continue;
                size_t at=(size_t)y1*(size_t)e->w+(size_t)x1; di+=e->Lt[at];
                if(chan>1){ float rx=e->Lx[at], ry=e->Ly[at]; if(chan==2) dx+=sqrtf(fmaf(rx,rx,ry*ry)); else { dy+=fmaf(rx,co,ry*si); dx+=fmaf(-rx,si,ry*co); } }
                ns++; }
            if(ns>0){ float inv=1.0f/(float)ns; di*=inv; dx*=inv; dy*=inv; }
            values[pos]=di;
            if(chan>1) values[pos+1]=dx;
            if(chan>2) values[pos+2]=dy;
            pos+=chan; }
        for(int p=0;p<chan;p++) for(int i=0;i<count;i++){ int32_t a=ak_toggle(values[chan*i+p]); for(int j=i+1;j<count;j++){ if(a>ak_toggle(values[chan*j+p])) desc[dpos>>3]|=(uchar)(1<<(dpos&7)); dpos++; } }
    }
    if(dpos!=486) AK_SAYS(P,1986,"dpos == 486","Get_MLDB_Full_Descriptor");
}
/* Get_Upright_MLDB_Full_Descriptor: the same cells without turning; always three numbers for each cell */
static void ak_mldb_upright(Pool *P, const KP *kp, const AkEvo *ev, uchar *desc, int size, int chan){
    static const int STEP[3]={ 10, 7, 5 };
    if(chan>3) AK_SAYS(P,1759,"options.descriptor_channels <= max_channels","Get_Upright_MLDB_Full_Descriptor");
    const AkEvo *e=ev+kp->class_id; float values[16*3], ratio=ak_ratio(kp->octave), xf=kp->x/ratio, yf=kp->y/ratio; int scale=ak_scale(0.5f*kp->size/ratio), n=0; uchar bits[61]; memset(bits,0,sizeof bits);
    for(int z=0;z<3;z++){
        int step=STEP[z], c=0, num=(z+2)*(z+2);
        for(int i=-10;i<10;i+=step) for(int j=-10;j<10;j+=step){
            float di=0.0f, dx=0.0f, dy=0.0f; int ns=0;
            for(int k=0;k<step;k++) for(int l=0;l<step;l++){
                int y1=ak_at(yf+(float)((l+j)*scale),e->h), x1=ak_at(xf+(float)((k+i)*scale),e->w);
                if(y1<0 || x1<0) continue;
                size_t at=(size_t)y1*(size_t)e->w+(size_t)x1; di+=e->Lt[at]; dx+=e->Lx[at]; dy+=e->Ly[at]; ns++; }
            if(ns>0){ float inv=1.0f/(float)ns; di*=inv; dx*=inv; dy*=inv; }
            values[c*3]=di; values[c*3+1]=dx; values[c*3+2]=dy; c++; }
        for(int i=0;i<num;i++) for(int j=i+1;j<num;j++) for(int k=0;k<3;k++){ if(values[i*3+k]>values[j*3+k]) bits[n/8]|=(uchar)(1<<(n%8)); n++; }
    }
    if(!(n<=size*8) || size>61) AK_SAYS(P,1850,"dcount1 <= desc_size*8","Get_Upright_MLDB_Full_Descriptor");
    memcpy(desc,bits,(size_t)size);
}
/* generateDescriptorSubsample: which comparisons a shortened descriptor keeps, drawn with cv::RNG(1024). samples: up to 29 cells { level, x, y }; comps: nbits pairs of value indices */
typedef struct { int samples[29][3], nsamples, nbits; int *comps; } AkSubset;
static void ak_subset(Pool *P, AkSubset *s, int nbits, int nch){
    int ssz=162*nch, full[162][5], c=0;
    if(!(nbits<=ssz)) AK_SAYS(P,2225,"nbits <= ssz && \"Descriptor size can't be bigger than full descriptor (486 = 162*3 - 3 channels)\"","generateDescriptorSubsample");
    for(int i=0;i<3;i++){ int gdiv=i+2, gsz=gdiv*gdiv, psz=ak_divup(20,gdiv);
        for(int j=0;j<gsz;j++) for(int k=j+1;k<gsz;k++,c++){ full[c][0]=i; full[c][1]=psz*(j%gdiv)-10; full[c][2]=psz*(j/gdiv)-10; full[c][3]=psz*(k%gdiv)-10; full[c][4]=psz*(k/gdiv)-10; } }
    uint64_t state=1024; int npicks=ak_divup(nbits,nch), count=0, rows=nch*npicks+3; int *comps=(int*)pool_get(P,sizeof(int)*2*(size_t)rows);       /* three more rows: with fewer than 3 channels the library writes past its table */
    for(int i=0;i<2*rows;i++) comps[i]=1000;
    for(int i=0;i<29;i++) s->samples[i][0]=s->samples[i][1]=s->samples[i][2]=-1;
    for(int i=0;i<npicks;i++){
        state=(uint64_t)(unsigned)state*4164903690U+(unsigned)(state>>32); int k=(int)((unsigned)state%(unsigned)(162-i));
        if(i<6) k=i;
        for(int side=0;side<2;side++){ int x=full[k][side?3:1], y=full[k][side?4:2], j;
            for(j=0;j<count;j++) if(s->samples[j][0]==full[k][0] && s->samples[j][1]==x && s->samples[j][2]==y) break;
            if(j==count){ s->samples[count][0]=full[k][0]; s->samples[count][1]=x; s->samples[count][2]=y; count++; }
            for(int q=0;q<3;q++) comps[2*(i*nch+q)+side]=nch*j+q; }
        memcpy(full[k],full[162-i-1],sizeof full[k]);
    }
    s->nsamples=count; s->nbits=nbits; s->comps=comps;
}
/* Get_MLDB_Descriptor_Subset / Get_Upright_MLDB_Descriptor_Subset: sums (not means) over the chosen cells, the chosen comparisons */
static void ak_mldb_subset(Pool *P, const KP *kp, const AkEvo *ev, uchar *desc, int size, int chan, const AkSubset *s, int upright){
    static const int STEP[3]={ 10, 7, 5 };
    if(chan>3){ if(upright) AK_SAYS(P,2128,"channels <= max_channels","Get_Upright_MLDB_Descriptor_Subset"); else AK_SAYS(P,2023,"channels <= max_channels","Get_MLDB_Descriptor_Subset"); }
    const AkEvo *e=ev+kp->class_id; float values[29*3+3], ratio=ak_ratio(kp->octave), xf=kp->x/ratio, yf=kp->y/ratio, angle=kp->angle*(float)(3.1415926535897932384626433832795/180.f), co=upright?1.f:cosf(angle), si=upright?0.f:sinf(angle);
    int scale=ak_scale(0.5f*kp->size/ratio); memset(values,0,sizeof values); memset(desc,0,(size_t)size);
    for(int i=0;i<s->nsamples;i++){
        const int *coords=s->samples[i]; int step=STEP[coords[0]]; float di=0.f, dx=0.f, dy=0.f;
        for(int k=coords[1];k<coords[1]+step;k++) for(int l=coords[2];l<coords[2]+step;l++){
            float sy, sx; if(upright){ sy=yf+(float)(l*scale); sx=xf+(float)(k*scale); } else { sy=yf+fmaf((float)(l*scale),co,(float)(k*scale)*si); sx=xf+fmaf((float)(-l*scale),si,(float)(k*scale)*co); }
            int y1=ak_at(sy,e->h), x1=ak_at(sx,e->w);
            if(y1<0 || x1<0) continue;
            size_t at=(size_t)y1*(size_t)e->w+(size_t)x1; di+=e->Lt[at];
            if(chan>1){ float rx=e->Lx[at], ry=e->Ly[at];
                if(chan==2) dx+=sqrtf(fmaf(rx,rx,ry*ry)); else if(chan==3){ if(upright){ dx+=rx; dy+=ry; } else { dx+=fmaf(rx,co,ry*si); dy+=fmaf(-rx,si,ry*co); } } } }
        values[chan*i]=di; if(chan==2) values[chan*i+1]=dx; else if(chan==3){ values[chan*i+1]=dx; values[chan*i+2]=dy; }
    }
    for(int i=0;i<s->nbits;i++){ int a=s->comps[2*i], b=s->comps[2*i+1]; float va=a>=0 && a<29*3+3?values[a]:0.f, vb=b>=0 && b<29*3+3?values[b]:0.f; if(va>vb) desc[i/8]|=(uchar)(1<<(i%8)); }
}
/* Get_MSURF_Descriptor_64 / Get_MSURF_Upright_Descriptor_64: 4 x 4 cells of 9 x 9 samples, the derivatives read between the pixels and weighted by a Gaussian; 64 numbers of length 1 */
static void ak_msurf(const KP *kp, const AkEvo *ev, float *desc, int upright){
    const AkEvo *e=ev+kp->class_id; const int sample_step=5, pattern_size=12; int w=e->w, h=e->h, i=-8, j, dcount=0;
    float ratio=ak_ratio(kp->octave), xf=kp->x/ratio, yf=kp->y/ratio, angle=kp->angle*(float)(3.1415926535897932384626433832795/180.f), co=upright?1.f:cosf(angle), si=upright?0.f:sinf(angle), cx=-0.5f, cy=0.5f, len=0.0f;
    int scale=ak_scale(0.5f*kp->size/ratio);
    while(i<pattern_size){
        j=-8; i=i-4; cx+=1.0f; cy=-0.5f;
        while(j<pattern_size){
            float dx=0.0f, dy=0.0f, mdx=0.0f, mdy=0.0f, xs, ys; cy+=1.0f; j=j-4; int ky=i+sample_step, kx=j+sample_step;
            if(upright){ ys=yf+(float)(ky*scale); xs=xf+(float)(kx*scale); }
            else { xs=xf+fmaf((float)(-kx*scale),si,(float)(ky*scale)*co); ys=yf+fmaf((float)(kx*scale),co,(float)(ky*scale)*si); }
            for(int k=i;k<i+9;k++) for(int l=j;l<j+9;l++){
                float sy, sx; if(upright){ sy=(float)(k*scale)+yf; sx=(float)(l*scale)+xf; } else { sy=yf+fmaf((float)(l*scale),co,(float)(k*scale)*si); sx=xf+fmaf((float)(-l*scale),si,(float)(k*scale)*co); }
                if(!(sy>-2.f && sy<(float)h+1.f && sx>-2.f && sx<(float)w+1.f)) continue;
                int y1=cv_floor(sy), x1=cv_floor(sx), y2=y1+1, x2=x1+1;
                if(x1<0 || y1<0 || x2>=w || y2>=h) continue;
                float gx=xs-sx, gy=ys-sy, sigma=2.5f*(float)scale, g1=expf(-fmaf(gx,gx,gy*gy)/(2.0f*sigma*sigma));
                float fx=sx-(float)x1, fy=sy-(float)y1, a=(1.0f-fx)*(1.0f-fy), b=fx*(1.0f-fy), c=(1.0f-fx)*fy, d=fx*fy; const float *X=e->Lx+(size_t)y1*(size_t)w+(size_t)x1, *Y=e->Ly+(size_t)y1*(size_t)w+(size_t)x1;
                float rx=fmaf(d,X[w+1],fmaf(c,X[w],fmaf(a,X[0],b*X[1]))), ry=fmaf(d,Y[w+1],fmaf(c,Y[w],fmaf(a,Y[0],b*Y[1])));
                if(upright){ rx=g1*rx; ry=g1*ry; } else { float rry=g1*fmaf(rx,co,ry*si), rrx=g1*fmaf(-rx,si,ry*co); rx=rrx; ry=rry; }
                dx+=rx; dy+=ry; mdx+=fabsf(rx); mdy+=fabsf(ry); }
            float gx=cx-2.0f, gy=cy-2.0f, g2=expf(-fmaf(gx,gx,gy*gy)/(2.0f*1.5f*1.5f));
            if(dcount+4<=64){ desc[dcount]=dx*g2; desc[dcount+1]=dy*g2; desc[dcount+2]=mdx*g2; desc[dcount+3]=mdy*g2; } dcount+=4;
            len=fmaf(fmaf(mdy,mdy,fmaf(mdx,mdx,fmaf(dx,dx,dy*dy)))*g2,g2,len); j+=9; }
        i+=9; }
    len=sqrtf(len); float inv=1.0f/len; for(i=0;i<64;i++) desc[i]*=inv;
}

/* AKAZE_Impl::detectAndCompute. given: k holds the keypoints of the script and only descriptors are made. *desc: *width columns (bytes, or single precision numbers when *real) for each keypoint. */
static void akaze_run(Pool *P, const uchar *img, int w, int h, const uchar *mask, KPV *k, int given, void **desc, int *width, int *real, const AkOptions *o){
    if(w<1 || h<1) OPENCV_SAYS(P,"features2d/src/akaze.cpp",172,"! image.empty()","detectAndCompute");
    int mldb=o->dtype>=AK_MLDB_UPRIGHT, valid=o->dtype>=AK_KAZE_UPRIGHT && o->dtype<=AK_MLDB, n=0; AkSubset sub; memset(&sub,0,sizeof sub);
    if(o->dsize>0 && mldb) ak_subset(P,&sub,o->dsize,o->dchan);
    AkEvo *ev=ak_levels(P,w,h,o,&n);
    if(n<1) AK_SAYS(P,436,"evolution.size() > 0","create_nonlinear_scale_space");
    ak_space(P,img,w,h,ev,n,o,!given);
    if(!given){ k->n=0; ak_extrema(P,ev,n,o->thr); ak_refine(P,ev,n,k); for(int i=0;i<k->n;i++) ak_orientation(P,k->v+i,ev); }
    keep_masked(k,mask,w);
    if(!desc) return;
    for(int i=0;i<k->n;i++) if(!(0<=k->v[i].class_id && k->v[i].class_id<n)) AK_SAYS(P,1192,"0 <= kpts[i].class_id && kpts[i].class_id < static_cast<int>(evolution_.size())","Compute_Descriptors");
    int cols=64; *real=!mldb;
    if(mldb) cols=ak_divup(o->dsize==0?162*o->dchan:o->dsize,8);
    *width=cols; *desc=NULL;
    if(k->n==0) return;
    if(!valid) OPENCV_SAYS(P,"features2d/src/akaze.cpp",202,"(descriptors.empty() || descriptors.cols() == descriptorSize())","detectAndCompute");
    if(mldb){
        if(o->dsize!=0 && cols!=ak_divup(sub.nbits,8)){ if(o->dtype==AK_MLDB_UPRIGHT) AK_SAYS(P,2190,"divUp(descriptorBits_.rows, 8) == desc_size","Get_Upright_MLDB_Descriptor_Subset"); else AK_SAYS(P,2087,"divUp(descriptorBits_.rows, 8) == desc_size","Get_MLDB_Descriptor_Subset"); }
        uchar *d=(uchar*)pool_get(P,(size_t)k->n*(size_t)(cols>0?cols:0)); *desc=d;
        for(int i=0;i<k->n;i++,d+=cols){ if(!(i&63)) check_stop(P);
            if(o->dsize!=0) ak_mldb_subset(P,k->v+i,ev,d,cols,o->dchan,&sub,o->dtype==AK_MLDB_UPRIGHT);
            else if(o->dtype==AK_MLDB) ak_mldb_full(P,k->v+i,ev,d,cols,o->dchan); else ak_mldb_upright(P,k->v+i,ev,d,cols,o->dchan); } }
    else { float *d=(float*)pool_get(P,sizeof(float)*(size_t)k->n*64); *desc=d; for(int i=0;i<k->n;i++,d+=64){ if(!(i&63)) check_stop(P); ak_msurf(k->v+i,ev,d,o->dtype==AK_KAZE_UPRIGHT); } }
}
/* the library's sentence for CV_Error(diffusivity, "Diffusivity is not supported") */
static int ak_bad_diffusivity(lua_State *L, int code){
    static const struct { int code; const char *text; } T[]={ {-1,"Backtrace"}, {-2,"Unspecified error"}, {-3,"Internal error"}, {-4,"Insufficient memory"}, {-5,"Bad argument"}, {-7,"Iterations do not converge"}, {-8,"Autotrace call"},
        {-13,"Image step is wrong"}, {-15,"Bad number of channels"}, {-17,"Input image depth is not supported by function"}, {-24,"Input COI is not supported"}, {-27,"Null pointer"}, {-201,"Incorrect size of input array"},
        {-202,"Division by zero occurred"}, {-203,"Inplace operation is not supported"}, {-204,"Requested object was not found"}, {-205,"Formats of input arguments do not match"}, {-206,"Bad flag (parameter or structure field)"},
        {-207,"Bad parameter of type CvPoint"}, {-208,"Bad type of mask argument"}, {-209,"Sizes of input arguments do not match"}, {-210,"Unsupported format or combination of formats"},
        {-211,"One of the arguments' values is out of range"}, {-212,"Parsing error"}, {-213,"The function/feature is not implemented"}, {-214,"Memory block has been corrupted"}, {-215,"Assertion failed"},
        {-216,"No CUDA support"}, {-217,"Gpu API call"}, {-218,"No OpenGL support"}, {-219,"OpenGL API call"} };
    const char *text=NULL; for(size_t i=0;i<sizeof T/sizeof T[0];i++) if(T[i].code==code) text=T[i].text;
    if(text) lua_pushfstring(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/features2d/src/kaze/AKAZEFeatures.cpp:401: error: (%d:%s) Diffusivity is not supported in function 'compute_diffusivity'\n",code,text);
    else lua_pushfstring(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/features2d/src/kaze/AKAZEFeatures.cpp:401: error: (%d:Unknown %s code %d) Diffusivity is not supported in function 'compute_diffusivity'\n",code,code>=0?"status":"error",code);
    return lua_error(L);
}
/* (gray, mask | nil, keypoints | nil, descriptors wanted, threshold, octaves, octave_layers, descriptor_size, descriptor_channels, descriptor_type, diffusivity)
   -> keypoints, the descriptors as a string (a matrix without rows when there is no keypoint) | nil, columns of a descriptor, true when they are single precision numbers.
   The original's constructor reads threshold, octaves and octave_layers only (asked 2026-12-26); the Lua side passes the library's defaults for the rest. */
static int f_akaze(lua_State *L){
    int w, h, mw=0, mh=0; const uchar *img=gray_arg(L,1,&w,&h,0), *mask=gray_arg(L,2,&mw,&mh,1); int given=!lua_isnoneornil(L,3), want=lua_toboolean(L,4);
    AkOptions o; o.thr=(float)luaL_checknumber(L,5); o.omax=(int)luaL_checkinteger(L,6); o.nsub=(int)luaL_checkinteger(L,7); o.dsize=(int)luaL_checkinteger(L,8); o.dchan=(int)luaL_checkinteger(L,9); o.dtype=(int)luaL_checkinteger(L,10); o.diff=(int)luaL_checkinteger(L,11);
    if(mask && (mw!=w || mh!=h)) return luaL_argerror(L,2,"mask of another size");
    if(given) luaL_checktype(L,3,LUA_TTABLE);
    Pool P; memset(&P,0,sizeof P); KPV k={0}; void *desc=NULL; int width=0, real=0, code=setjmp(P.out);
    if(code==AK_BAD_DIFFUSIVITY){ pool_free(&P); return ak_bad_diffusivity(L,o.diff); }
    if(code) return ended(L,&P,code);
    if(given) kp_read(L,3,&P,&k);
    if(!(given && !want)) akaze_run(&P,img,w,h,mask,&k,given,want?&desc:NULL,&width,&real,&o);
    kp_write(L,&k);
    if(desc && k.n>0 && width>0) lua_pushlstring(L,(const char*)desc,(size_t)k.n*(size_t)width*(real?sizeof(float):1));
    else if(want && k.n==0 && width>0){                                                /* no keypoints: the library's matrix of no rows keeps its columns, "cv.mat(61x0x1 uint8)" on the original */
        Mat *m=(Mat*)lua_newuserdatauv(L,sizeof *m,0); memset(m,0,sizeof *m); m->cols=width; m->ch=1; m->type=real?F32:U8; m->data=NULL; luaL_setmetatable(L,"cv.mat");
        if(!(m->data=(unsigned char*)calloc(1,64))){ pool_free(&P); return luaL_error(L,"image.cv: out of memory"); } }
    else lua_pushnil(L);
    lua_pushinteger(L,width); lua_pushboolean(L,real);
    pool_free(&P); return 4;
}
