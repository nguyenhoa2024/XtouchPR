/* BRISK (modules/features2d/src/brisk.cpp of OpenCV 3.4.20, with the AGAST corner test of agast.cpp / agast_score.cpp and resize(INTER_AREA) of imgproc), part of image_cv_feat2.c.
   The steps and the order of the single precision operations are the library's; where its source has a multiplication and an addition in one expression the fused operation is written out
   (see the head of image_cv_feat2.c). The pattern is the standard one of BRISK::create(thresh, octaves, patternScale): 60 points on five rings, 64 sizes, 1024 rotations. The library keeps
   all 60 * 64 * 1024 rotated points in memory (47 MB for each object); here a point is computed when it is asked for, with the same operations, from the same small tables. */
#include "image_cv_brisk_tab.h"
typedef struct { int thresh, octaves; float pattern_scale; } BriskOptions;
typedef struct { int w, h, npts; uchar *img, *scores; int *pts; float scale, offset; int px16[16], px8[8]; } BriskLayer;      /* img, scores: w * h bytes; pts: x, y of the corners AGAST found */
typedef struct { int layers; BriskLayer *l; } BriskSpace;
enum { BRISK_SCALES=64, BRISK_ROT=1024, BRISK_POINTS=60, BRISK_RINGS=5, BRISK_PAIRS=BRISK_POINTS*(BRISK_POINTS-1)/2 };
#define BRISK_PI 3.1415926535897932384626433832795
/* The library writes atan2(float, float) without "std::". With libc++ (the original is built by Apple's toolchain) that is the single precision function; with libstdc++ (OpenCV as it builds on
   a Linux PC) it is the double precision one, and the angle differs in the last digit now and then. The single precision one is used here; MOC_BRISK_LIBSTDCXX gives the other, to compare with an
   unchanged PC build of the library. */
#ifdef MOC_BRISK_LIBSTDCXX
#define BRISK_ATAN2(y, x) atan2((double)(y),(double)(x))
#else
#define BRISK_ATAN2(y, x) ((double)atan2f((y),(x)))
#endif
#define BRISK_SAYS(P, line, what, fn) OPENCV_SAYS(P,"features2d/src/brisk.cpp",line,what,fn)

/* a double -> int as arm64 converts it: out of range goes to the nearest end, not-a-number to 0 */
/* sums of whole numbers that may leave the range with a threshold that makes no sense: they wrap, as the library's do on arm64 */
static inline int brisk_add(int a, int b){ return (int)((unsigned)a+(unsigned)b); }
static inline int brisk_int(double v){ if(v!=v) return 0; if(v<=-2147483648.0) return INT_MIN; if(v>=2147483647.0) return INT_MAX; return (int)v; }

/* ---------- AGAST: the tables are walked as the library does where the processor is not x86 ---------- */
static int agast_walk(const uint32_t *t, const int *px, const uchar *p, int threshold){
    const int cb=brisk_add(*p,threshold), c_b=(int)((unsigned)*p-(unsigned)threshold); unsigned i=0;
    while((t[i]>>16)!=0){ int v=p[px[t[i]>>28]], hit=(t[i]&(1u<<12))?(v<c_b):(v>cb); i=hit?((t[i]>>16)&0xfff):(t[i]&0xfff); }
    return (int)(t[i]&0xff);
}
/* agast_cornerScore: the largest threshold at which the pixel still is a corner, by halving */
static int agast_score(const uint32_t *t, const int *px, const uchar *p, int threshold){
    int bmin=threshold, bmax=255, b=brisk_add(bmax,bmin)/2;
    for(int turn=0;turn<64;turn++){ if(agast_walk(t,px,p,b)==254) bmax=b; else bmin=b; if(bmin==brisk_add(bmax,-1) || bmin==bmax) break; b=brisk_add(bmin,bmax)/2; }
    return bmin;
}

/* ---------- resize(..., INTER_AREA) of one channel of bytes, shrinking (resize.cpp: resizeAreaFast_ when both factors are whole numbers, else resizeArea_ with single precision sums) ---------- */
typedef struct { int si, di; float alpha; } AreaTab;
static int area_tab(int ssize, int dsize, double scale, AreaTab *tab){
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
static void resize_area(Pool *P, const uchar *src, int sw, int sh, uchar *dst, int dw, int dh){
    if(dw<1 || dh<1) OPENCV_SAYS(P,"imgproc/src/resize.cpp",4055,"inv_scale_x > 0","resize");
    double scale_x=1./((double)dw/sw), scale_y=1./((double)dh/sh); int ix=cv_round(scale_x), iy=cv_round(scale_y);
    if(fabs(scale_x-ix)<DBL_EPSILON && fabs(scale_y-iy)<DBL_EPSILON){
        if(ix==2 && iy==2){ for(int y=0;y<dh;y++){ const uchar *s=src+(size_t)(2*y)*(size_t)sw, *n=s+sw; uchar *d=dst+(size_t)y*(size_t)dw; for(int x=0;x<dw;x++) d[x]=(uchar)((s[2*x]+s[2*x+1]+n[2*x]+n[2*x+1]+2)>>2); } return; }
        float scale=1.f/(float)(ix*iy);
        for(int y=0;y<dh;y++){ uchar *d=dst+(size_t)y*(size_t)dw;
            for(int x=0;x<dw;x++){ int sum=0; for(int j=0;j<iy;j++){ const uchar *s=src+(size_t)(y*iy+j)*(size_t)sw+(size_t)x*(size_t)ix; for(int i=0;i<ix;i++) sum+=s[i]; } d[x]=to_u8((float)sum*scale); } }
        return;
    }
    AreaTab *xt=(AreaTab*)pool_get(P,sizeof(AreaTab)*2*((size_t)sw+(size_t)sh)), *yt=xt+2*(size_t)sw; int nx=area_tab(sw,dw,scale_x,xt), ny=area_tab(sh,dh,scale_y,yt);
    float *buf=(float*)pool_get(P,sizeof(float)*2*(size_t)dw), *sum=buf+dw; int prev=ny>0?yt[0].di:0;
    V4 *eight=(V4*)pool_get(P,sizeof(V4)*2*(size_t)dw+16); eight=(V4*)(((uintptr_t)eight+15)&~(uintptr_t)15); void *own=P->p[P->n-1];
    for(int j=0;j<ny;j++){
        float beta=yt[j].alpha; int dy=yt[j].di; const uchar *s=src+(size_t)yt[j].si*(size_t)sw;
        if((j&~7)+8<=ny){                                                     /* eight rows side by side, each summed as the scalar line below does */
            if(!(j&7)){ const uchar *r[8]; for(int q=0;q<8;q++) r[q]=src+(size_t)yt[j+q].si*(size_t)sw; memset(eight,0,sizeof(V4)*2*(size_t)dw);
                for(int k=0;k<nx;){ const int di=xt[k].di; V4 a=eight[2*di], b=eight[2*di+1];
                    for(;k<nx && xt[k].di==di;k++){ const int x=xt[k].si; const V4 f=v4_all(xt[k].alpha), u={(float)r[0][x],(float)r[1][x],(float)r[2][x],(float)r[3][x]}, v={(float)r[4][x],(float)r[5][x],(float)r[6][x],(float)r[7][x]}; a=v4_fma(u,f,a); b=v4_fma(v,f,b); }
                    eight[2*di]=a; eight[2*di+1]=b; } }
            for(int x=0;x<dw;x++) buf[x]=((const float*)(eight+2*x))[j&7];
        } else {
            for(int x=0;x<dw;x++) buf[x]=0;
            for(int k=0;k<nx;k++) buf[xt[k].di]=fmaf((float)s[xt[k].si],xt[k].alpha,buf[xt[k].di]);
        }
        if(dy!=prev){ uchar *d=dst+(size_t)prev*(size_t)dw; for(int x=0;x<dw;x++){ d[x]=to_u8(sum[x]); sum[x]=beta*buf[x]; } prev=dy; }
        else for(int x=0;x<dw;x++) sum[x]=fmaf(beta,buf[x],sum[x]);
    }
    { uchar *d=dst+(size_t)prev*(size_t)dw; for(int x=0;x<dw;x++) d[x]=to_u8(sum[x]); }
    pool_drop(P,own); pool_drop(P,buf); pool_drop(P,xt);
}

/* ---------- a layer of the pyramid (BriskLayer) ---------- */
static void brisk_layer(Pool *P, BriskLayer *L, int w, int h, float scale, float offset){
    static const signed char O16[16][2]={{-3,0},{-3,-1},{-2,-2},{-1,-3},{0,-3},{1,-3},{2,-2},{3,-1},{3,0},{3,1},{2,2},{1,3},{0,3},{-1,3},{-2,2},{-3,1}}, O8[8][2]={{-1,0},{-1,-1},{0,-1},{1,-1},{1,0},{1,1},{0,1},{-1,1}};
    L->w=w; L->h=h; L->scale=scale; L->offset=offset; L->npts=0; L->pts=NULL; L->img=(uchar*)pool_get(P,(size_t)w*(size_t)h); L->scores=(uchar*)pool_get(P,(size_t)w*(size_t)h);
    for(int k=0;k<16;k++) L->px16[k]=O16[k][0]+O16[k][1]*w;
    for(int k=0;k<8;k++) L->px8[k]=O8[k][0]+O8[k][1]*w;
}
/* mode 0: half the size; 1: two thirds */
static void brisk_derive(Pool *P, BriskLayer *L, const BriskLayer *from, int twothird){
    int w=twothird?2*(from->w/3):from->w/2, h=twothird?2*(from->h/3):from->h/2; float scale=from->scale*(twothird?1.5f:2.f);
    if(w<1 || h<1) OPENCV_SAYS(P,"imgproc/src/resize.cpp",4055,"inv_scale_x > 0","resize");
    brisk_layer(P,L,w,h,scale,fmaf(0.5f,scale,-0.5f)); resize_area(P,from->img,from->w,from->h,L->img,w,h);
}
/* getAgastPoints: every corner at this threshold (no suppression), its score written into the map */
static void brisk_agast(Pool *P, BriskLayer *L, int threshold){
    int cap=0, w=L->w;
    for(int y=3;y<L->h-3;y++){
        check_stop(P);
        for(int x=3;x<=w-4;x++){ const uchar *p=L->img+(size_t)y*(size_t)w+x; int r=agast_walk(AGAST_9_16,L->px16,p,threshold); if(r!=253 && r!=255) continue;
            if(L->npts==cap){ cap=cap?cap*2:512; L->pts=(int*)pool_grow(P,L->pts,sizeof(int)*2*(size_t)cap); }
            L->pts[2*L->npts]=x; L->pts[2*L->npts+1]=y; L->npts++;
            int s=(int)(float)agast_score(AGAST_9_16_SCORE,L->px16,p,threshold); L->scores[(size_t)y*(size_t)w+x]=(uchar)(s<0?0:s>255?255:s); }
    }
}
/* getAgastScore(int, int): the score of a pixel, from the map when it is known (the map only keeps scores above 2) */
static int brisk_score(BriskLayer *l, int x, int y, int threshold){
    if(x<3 || y<3) return 0;
    if(x>=l->w-3 || y>=l->h-3) return 0;
    uchar *s=l->scores+(size_t)y*(size_t)l->w+x; if(*s>2) return *s;
    *s=(uchar)agast_score(AGAST_9_16_SCORE,l->px16,l->img+(size_t)y*(size_t)l->w+x,brisk_add(threshold,-1)); if(*s<threshold) *s=0;
    return *s;
}
static int brisk_score58(const BriskLayer *l, int x, int y, int threshold){
    if(x<2 || y<2) return 0;
    if(x>=l->w-2 || y>=l->h-2) return 0;
    int s=agast_score(AGAST_5_8_SCORE,l->px8,l->img+(size_t)y*(size_t)l->w+x,brisk_add(threshold,-1)); return s<threshold?0:s;
}
/* getAgastScore(float, float): between four pixels */
static int brisk_scoref(BriskLayer *l, float xf, float yf, int threshold){
    const int x=(int)xf; const float rx1=xf-(float)x, rx=1.0f-rx1; const int y=(int)yf; const float ry1=yf-(float)y, ry=1.0f-ry1;
    float s00=(float)brisk_score(l,x,y,threshold), s10=(float)brisk_score(l,x+1,y,threshold), s01=(float)brisk_score(l,x,y+1,threshold), s11=(float)brisk_score(l,x+1,y+1,threshold);
    float t=fmaf(rx*ry,s00,rx1*ry*s10); t=fmaf(rx*ry1,s01,t); t=fmaf(rx1*ry1,s11,t); return (uchar)(int)t;
}

/* ---------- the scale space (BriskScaleSpace) ---------- */
static int brisk_max2d(const BriskLayer *L, int x_layer, int y_layer){
    const int cols=L->w; const uchar *d=L->scores+(size_t)y_layer*(size_t)cols+x_layer; const int center=d[0], s_10=d[-1], s10=d[1], s0_1=d[-cols], s01=d[cols], s_11=d[cols-1], s11=d[cols+1], s1_1=d[-cols+1], s_1_1=d[-cols-1];
    if(center<s_10 || center<s10 || center<s0_1 || center<s01 || center<s_11 || center<s11 || center<s1_1 || center<s_1_1) return 0;
    int delta[16], n=0;
    if(center==s_1_1){ delta[n++]=-1; delta[n++]=-1; }
    if(center==s0_1){ delta[n++]=0; delta[n++]=-1; }
    if(center==s1_1){ delta[n++]=1; delta[n++]=-1; }
    if(center==s_10){ delta[n++]=-1; delta[n++]=0; }
    if(center==s10){ delta[n++]=1; delta[n++]=0; }
    if(center==s_11){ delta[n++]=-1; delta[n++]=1; }
    if(center==s01){ delta[n++]=0; delta[n++]=1; }
    if(center==s11){ delta[n++]=1; delta[n++]=1; }
    if(n){
        int smoothed=4*center+2*(s_10+s10+s0_1+s01)+s_1_1+s1_1+s_11+s11;
        for(int i=0;i<n;i+=2){ const uchar *q=L->scores+(ptrdiff_t)(y_layer-1+delta[i+1])*cols+x_layer+delta[i]-1;
            int other=q[0]+2*q[1]+q[2]+2*q[cols+2]+4*q[cols+1]+2*q[cols]+q[2*cols]+2*q[2*cols+1]+q[2*cols+2]; if(other>smoothed) return 0; }
    }
    return 1;
}
/* the top of the quadratic through a 3 x 3 patch of scores */
static float brisk_subpixel(int s_0_0, int s_0_1, int s_0_2, int s_1_0, int s_1_1, int s_1_2, int s_2_0, int s_2_1, int s_2_2, float *delta_x, float *delta_y){
    int tmp1=s_0_0+s_0_2-2*s_1_1+s_2_0+s_2_2, coeff1=3*(tmp1+s_0_1-((s_1_0+s_1_2)*2)+s_2_1), coeff2=3*(tmp1-((s_0_1+s_2_1)*2)+s_1_0+s_1_2), tmp2=s_0_2-s_2_0, tmp3=s_0_0+tmp2-s_2_2, tmp4=tmp3-2*tmp2;
    int coeff3=-3*(tmp3+s_0_1-s_2_1), coeff4=-3*(tmp4+s_1_0-s_1_2), coeff5=(s_0_0-s_0_2-s_2_0+s_2_2)*4, coeff6=-(s_0_0+s_0_2-((s_1_0+s_0_1+s_1_2+s_2_1)*2)-5*s_1_1+s_2_0+s_2_2)*2;
    int H_det=4*coeff1*coeff2-coeff5*coeff5;
    if(H_det==0){ *delta_x=0.0f; *delta_y=0.0f; return (float)coeff6/18.0f; }
    if(!(H_det>0 && coeff1<0)){
        int tmp_max=coeff3+coeff4+coeff5, tmp=-coeff3+coeff4-coeff5; *delta_x=1.0f; *delta_y=1.0f;
        if(tmp>tmp_max){ tmp_max=tmp; *delta_x=-1.0f; *delta_y=1.0f; }
        tmp=coeff3-coeff4-coeff5; if(tmp>tmp_max){ tmp_max=tmp; *delta_x=1.0f; *delta_y=-1.0f; }
        tmp=-coeff3-coeff4+coeff5; if(tmp>tmp_max){ tmp_max=tmp; *delta_x=-1.0f; *delta_y=-1.0f; }
        return (float)(tmp_max+coeff1+coeff2+coeff6)/18.0f;
    }
    const float c1=(float)coeff1, c2=(float)coeff2, c3=(float)coeff3, c4=(float)coeff4, c5=(float)coeff5, c6=(float)coeff6;
#define BRISK_QUAD(dx, dy) ((fmaf(c5*(dx),(dy),fmaf(c4,(dy),fmaf(c3,(dx),fmaf(c1*(dx),(dx),c2*(dy)*(dy)))))+c6)/18.0f)
    float dx=(float)(2*coeff2*coeff3-coeff4*coeff5)/(float)(-H_det), dy=(float)(2*coeff1*coeff4-coeff3*coeff5)/(float)(-H_det); *delta_x=dx; *delta_y=dy;
    int tx=0, tx_=0, ty=0, ty_=0;
    if(dx>1.0) tx=1; else if(dx<-1.0) tx_=1;
    if(dy>1.0) ty=1;
    if(dy<-1.0) ty_=1;
    if(tx || tx_ || ty || ty_){
        float dx1=0.0f, dx2=0.0f, dy1=0.0f, dy2=0.0f;
        if(tx){ dx1=1.0f; dy1=-(float)(coeff4+coeff5)/(float)(2*coeff2); if(dy1>1.0f) dy1=1.0f; else if(dy1<-1.0f) dy1=-1.0f; }
        else if(tx_){ dx1=-1.0f; dy1=-(float)(coeff4-coeff5)/(float)(2*coeff2); if(dy1>1.0f) dy1=1.0f; else if(dy1<-1.0) dy1=-1.0f; }
        if(ty){ dy2=1.0f; dx2=-(float)(coeff3+coeff5)/(float)(2*coeff1); if(dx2>1.0f) dx2=1.0f; else if(dx2<-1.0f) dx2=-1.0f; }
        else if(ty_){ dy2=-1.0f; dx2=-(float)(coeff3-coeff5)/(float)(2*coeff1); if(dx2>1.0f) dx2=1.0f; else if(dx2<-1.0f) dx2=-1.0f; }
        float max1=BRISK_QUAD(dx1,dy1), max2=BRISK_QUAD(dx2,dy2);
        if(max1>max2){ *delta_x=dx1; *delta_y=dy1; return max1; }
        *delta_x=dx2; *delta_y=dy2; return max2;
    }
    return BRISK_QUAD(dx,dy);
#undef BRISK_QUAD
}
static float brisk_patch(BriskLayer *l, int x, int y, float *dx, float *dy){                    /* the nine scores around (x, y), in the order the library asks for them, -> brisk_subpixel */
    int s_0_0=brisk_score(l,x-1,y-1,1), s_1_0=brisk_score(l,x,y-1,1), s_2_0=brisk_score(l,x+1,y-1,1), s_2_1=brisk_score(l,x+1,y,1), s_1_1=brisk_score(l,x,y,1), s_0_1=brisk_score(l,x-1,y,1),
        s_0_2=brisk_score(l,x-1,y+1,1), s_1_2=brisk_score(l,x,y+1,1), s_2_2=brisk_score(l,x+1,y+1,1);
    return brisk_subpixel(s_0_0,s_0_1,s_0_2,s_1_0,s_1_1,s_1_2,s_2_0,s_2_1,s_2_2,dx,dy);
}
static float brisk_patchf(BriskLayer *l, float x, float y, float *dx, float *dy){              /* the same where the library passes the position as single precision numbers */
    int s_0_0=brisk_scoref(l,x-1,y-1,1), s_1_0=brisk_scoref(l,x,y-1,1), s_2_0=brisk_scoref(l,x+1,y-1,1), s_2_1=brisk_scoref(l,x+1,y,1), s_1_1=brisk_scoref(l,x,y,1), s_0_1=brisk_scoref(l,x-1,y,1),
        s_0_2=brisk_scoref(l,x-1,y+1,1), s_1_2=brisk_scoref(l,x,y+1,1), s_2_2=brisk_scoref(l,x+1,y+1,1);
    return brisk_subpixel(s_0_0,s_0_1,s_0_2,s_1_0,s_1_1,s_1_2,s_2_0,s_2_1,s_2_2,dx,dy);
}
/* the top of the parabola through the scores of three neighbouring layers: around an octave, around an intra octave, around octave 0 */
static float brisk_refine1d(int kind, const float s_05, const float s0, const float s05, float *max){
    static const int A[3][3]={{16,-24,8},{9,-18,9},{2,-4,2}}, B[3][3]={{-40,54,-14},{-21,36,-15},{-5,8,-3}}, C[3][3]={{24,-27,6},{12,-16,6},{3,-3,1}};
    static const float LOW[3]={0.75f,0.6666666666666666666666666667f,0.7f}, HIGH[3]={1.5f,1.3333333333333333333333333333f,1.5f}, DIV[3]={3072.0f,2048.0f,1024.0f};
    int i_05=(int)(1024.0*s_05+0.5), i0=(int)(1024.0*s0+0.5), i05=(int)(1024.0*s05+0.5), a=A[kind][0]*i_05+A[kind][1]*i0+A[kind][2]*i05;
    if(a>=0){
        if(s0>=s_05 && s0>=s05){ *max=s0; return 1.0f; }
        if(s_05>=s0 && s_05>=s05){ *max=s_05; return LOW[kind]; }
        if(s05>=s0 && s05>=s_05){ *max=s05; return HIGH[kind]; }
    }
    int b=B[kind][0]*i_05+B[kind][1]*i0+B[kind][2]*i05, c=C[kind][0]*i_05+C[kind][1]*i0+C[kind][2]*i05;
    float r=-(float)b/(float)(2*a);
    if(r<LOW[kind]) r=LOW[kind]; else if(r>HIGH[kind]) r=HIGH[kind];
    *max=fmaf((float)b,r,fmaf((float)a*r,r,(float)c)); *max/=DIV[kind]; return r;
}
/* getScoreMaxAbove / getScoreMaxBelow: the largest score in the patch of the neighbouring layer that covers the pixel; *ismax = 0 when one of them beats `threshold` */
static float brisk_max_above(BriskSpace *S, int layer, int x_layer, int y_layer, int threshold, int *ismax, float *dx, float *dy){
    *ismax=0; float x_1, x1, y_1, y1; BriskLayer *A=S->l+layer+1;
    if(layer%2==0){ x_1=(float)(4*x_layer-1-2)/6.0f; x1=(float)(4*x_layer-1+2)/6.0f; y_1=(float)(4*y_layer-1-2)/6.0f; y1=(float)(4*y_layer-1+2)/6.0f; }
    else { x_1=(float)(6*x_layer-1-3)/8.0f; x1=(float)(6*x_layer-1+3)/8.0f; y_1=(float)(6*y_layer-1-3)/8.0f; y1=(float)(6*y_layer-1+3)/8.0f; }
    int max_x=(int)x_1+1, max_y=(int)y_1+1; float tmp, maxval=(float)brisk_scoref(A,x_1,y_1,1);
    if(maxval>(float)threshold) return 0;
    for(int x=(int)x_1+1;x<=(int)x1;x++){ tmp=(float)brisk_scoref(A,(float)x,y_1,1); if(tmp>(float)threshold) return 0; if(tmp>maxval){ maxval=tmp; max_x=x; } }
    tmp=(float)brisk_scoref(A,x1,y_1,1); if(tmp>(float)threshold) return 0;
    if(tmp>maxval){ maxval=tmp; max_x=(int)x1; }
    for(int y=(int)y_1+1;y<=(int)y1;y++){
        tmp=(float)brisk_scoref(A,x_1,(float)y,1); if(tmp>(float)threshold) return 0;
        if(tmp>maxval){ maxval=tmp; max_x=(int)(x_1+1); max_y=y; }
        for(int x=(int)x_1+1;x<=(int)x1;x++){ tmp=(float)brisk_score(A,x,y,1); if(tmp>(float)threshold) return 0; if(tmp>maxval){ maxval=tmp; max_x=x; max_y=y; } }
        tmp=(float)brisk_scoref(A,x1,(float)y,1); if(tmp>(float)threshold) return 0;
        if(tmp>maxval){ maxval=tmp; max_x=(int)x1; max_y=y; }
    }
    tmp=(float)brisk_scoref(A,x_1,y1,1); if(tmp>maxval){ maxval=tmp; max_x=(int)(x_1+1); max_y=(int)y1; }
    for(int x=(int)x_1+1;x<=(int)x1;x++){ tmp=(float)brisk_scoref(A,(float)x,y1,1); if(tmp>maxval){ maxval=tmp; max_x=x; max_y=(int)y1; } }
    tmp=(float)brisk_scoref(A,x1,y1,1); if(tmp>maxval){ maxval=tmp; max_x=(int)x1; max_y=(int)y1; }
    float dx_1, dy_1, refined=brisk_patch(A,max_x,max_y,&dx_1,&dy_1), real_x=(float)max_x+dx_1, real_y=(float)max_y+dy_1; int returnrefined=1;
    if(layer%2==0){ *dx=fmaf(real_x,6.0f,1.0f)/4.0f-(float)x_layer; *dy=fmaf(real_y,6.0f,1.0f)/4.0f-(float)y_layer; }
    else { *dx=fmaf(real_x,8.0f,1.0f)/6.0f-(float)x_layer; *dy=fmaf(real_y,8.0f,1.0f)/6.0f-(float)y_layer; }
    if(*dx>1.0f){ *dx=1.0f; returnrefined=0; }
    if(*dx<-1.0f){ *dx=-1.0f; returnrefined=0; }
    if(*dy>1.0f){ *dy=1.0f; returnrefined=0; }
    if(*dy<-1.0f){ *dy=-1.0f; returnrefined=0; }
    *ismax=1; if(returnrefined) return refined>maxval?refined:maxval;
    return maxval;
}
static int brisk_around(BriskLayer *l, int x, int y){
    return 2*(brisk_score(l,x-1,y,1)+brisk_score(l,x+1,y,1)+brisk_score(l,x,y+1,1)+brisk_score(l,x,y-1,1))+(brisk_score(l,x+1,y+1,1)+brisk_score(l,x-1,y+1,1)+brisk_score(l,x+1,y-1,1)+brisk_score(l,x-1,y-1,1));
}
static float brisk_max_below(BriskSpace *S, int layer, int x_layer, int y_layer, int threshold, int *ismax, float *dx, float *dy){
    *ismax=0; float x_1, x1, y_1, y1; BriskLayer *B=S->l+layer-1;
    if(layer%2==0){ x_1=(float)(8*x_layer+1-4)/6.0f; x1=(float)(8*x_layer+1+4)/6.0f; y_1=(float)(8*y_layer+1-4)/6.0f; y1=(float)(8*y_layer+1+4)/6.0f; }
    else { x_1=(float)(6*x_layer+1-3)/4.0f; x1=(float)(6*x_layer+1+3)/4.0f; y_1=(float)(6*y_layer+1-3)/4.0f; y1=(float)(6*y_layer+1+3)/4.0f; }
    int max_x=(int)x_1+1, max_y=(int)y_1+1; float tmp, max=(float)brisk_scoref(B,x_1,y_1,1);
    if(max>(float)threshold) return 0;
    for(int x=(int)x_1+1;x<=(int)x1;x++){ tmp=(float)brisk_scoref(B,(float)x,y_1,1); if(tmp>(float)threshold) return 0; if(tmp>max){ max=tmp; max_x=x; } }
    tmp=(float)brisk_scoref(B,x1,y_1,1); if(tmp>(float)threshold) return 0;
    if(tmp>max){ max=tmp; max_x=(int)x1; }
    for(int y=(int)y_1+1;y<=(int)y1;y++){
        tmp=(float)brisk_scoref(B,x_1,(float)y,1); if(tmp>(float)threshold) return 0;
        if(tmp>max){ max=tmp; max_x=(int)(x_1+1); max_y=y; }
        for(int x=(int)x_1+1;x<=(int)x1;x++){
            tmp=(float)brisk_score(B,x,y,1); if(tmp>(float)threshold) return 0;
            if(tmp==max){ const int t1=brisk_around(B,x,y), t2=brisk_around(B,max_x,max_y); if(t1>t2){ max_x=x; max_y=y; } }
            if(tmp>max){ max=tmp; max_x=x; max_y=y; }
        }
        tmp=(float)brisk_scoref(B,x1,(float)y,1); if(tmp>(float)threshold) return 0;
        if(tmp>max){ max=tmp; max_x=(int)x1; max_y=y; }
    }
    tmp=(float)brisk_scoref(B,x_1,y1,1); if(tmp>max){ max=tmp; max_x=(int)(x_1+1); max_y=(int)y1; }
    for(int x=(int)x_1+1;x<=(int)x1;x++){ tmp=(float)brisk_scoref(B,(float)x,y1,1); if(tmp>max){ max=tmp; max_x=x; max_y=(int)y1; } }
    tmp=(float)brisk_scoref(B,x1,y1,1); if(tmp>max){ max=tmp; max_x=(int)x1; max_y=(int)y1; }
    float dx_1, dy_1, refined=brisk_patch(B,max_x,max_y,&dx_1,&dy_1), real_x=(float)max_x+dx_1, real_y=(float)max_y+dy_1; int returnrefined=1;
    if(layer%2==0){ *dx=(float)(((double)real_x*6.0+1.0)/8.0)-(float)x_layer; *dy=(float)(((double)real_y*6.0+1.0)/8.0)-(float)y_layer; }
    else { *dx=(float)(((double)real_x*4.0-1.0)/6.0)-(float)x_layer; *dy=(float)(((double)real_y*4.0-1.0)/6.0)-(float)y_layer; }
    if(*dx>1.0){ *dx=1.0f; returnrefined=0; }
    if(*dx<-1.0f){ *dx=-1.0f; returnrefined=0; }
    if(*dy>1.0f){ *dy=1.0f; returnrefined=0; }
    if(*dy<-1.0f){ *dy=-1.0f; returnrefined=0; }
    *ismax=1; if(returnrefined) return refined>max?refined:max;
    return max;
}
/* refine3D: position and size of a maximum between the layers; returns its score */
static float brisk_refine3d(BriskSpace *S, int layer, int x_layer, int y_layer, float *x, float *y, float *scale, int *ismax){
    *ismax=1; BriskLayer *T=S->l+layer; const int center=brisk_score(T,x_layer,y_layer,1);
    float dxa=0, dya=0, max_above=brisk_max_above(S,layer,x_layer,y_layer,center,ismax,&dxa,&dya), max, dxb, dyb, dxl, dyl;
    if(!*ismax) return 0.0f;
    if(layer%2==0){
        float below;
        if(layer==0){
            int s_0_0=brisk_score58(T,x_layer-1,y_layer-1,1), m=s_0_0, s_1_0=brisk_score58(T,x_layer,y_layer-1,1), s_2_0=brisk_score58(T,x_layer+1,y_layer-1,1), s_2_1=brisk_score58(T,x_layer+1,y_layer,1), s_1_1=brisk_score58(T,x_layer,y_layer,1),
                s_0_1=brisk_score58(T,x_layer-1,y_layer,1), s_0_2=brisk_score58(T,x_layer-1,y_layer+1,1), s_1_2=brisk_score58(T,x_layer,y_layer+1,1), s_2_2=brisk_score58(T,x_layer+1,y_layer+1,1);
            if(s_1_0>m) m=s_1_0; if(s_2_0>m) m=s_2_0; if(s_2_1>m) m=s_2_1; if(s_1_1>m) m=s_1_1; if(s_0_1>m) m=s_0_1; if(s_0_2>m) m=s_0_2; if(s_1_2>m) m=s_1_2; if(s_2_2>m) m=s_2_2;
            brisk_subpixel(s_0_0,s_0_1,s_0_2,s_1_0,s_1_1,s_1_2,s_2_0,s_2_1,s_2_2,&dxb,&dyb); below=(float)m;
        } else { below=brisk_max_below(S,layer,x_layer,y_layer,center,ismax,&dxb,&dyb); if(!*ismax) return 0; }
        float max_layer=brisk_patch(T,x_layer,y_layer,&dxl,&dyl), here=(float)center>max_layer?(float)center:max_layer;
        *scale=brisk_refine1d(layer==0?2:0,below,here,max_above,&max);
        if(*scale>1.0){ const float r0=(1.5f-*scale)/.5f, r1=1.0f-r0; *x=fmaf(fmaf(r0,dxl,r1*dxa)+(float)x_layer,T->scale,T->offset); *y=fmaf(fmaf(r0,dyl,r1*dya)+(float)y_layer,T->scale,T->offset); }
        else if(layer==0){ const float r0=(*scale-0.5f)/0.5f, r_1=1.0f-r0; *x=fmaf(r0,dxl,r_1*dxb)+(float)x_layer; *y=fmaf(r0,dyl,r_1*dyb)+(float)y_layer; }
        else { const float r0=(*scale-0.75f)/0.25f, r_1=1.0f-r0; *x=fmaf(fmaf(r0,dxl,r_1*dxb)+(float)x_layer,T->scale,T->offset); *y=fmaf(fmaf(r0,dyl,r_1*dyb)+(float)y_layer,T->scale,T->offset); }
    } else {
        float below=brisk_max_below(S,layer,x_layer,y_layer,center,ismax,&dxb,&dyb);
        if(!*ismax) return 0.0f;
        float max_layer=brisk_patch(T,x_layer,y_layer,&dxl,&dyl), here=(float)center>max_layer?(float)center:max_layer;
        *scale=brisk_refine1d(1,below,here,max_above,&max);
        if(*scale>1.0){ const float r0=fmaf(-*scale,3.0f,4.0f), r1=1.0f-r0; *x=fmaf(fmaf(r0,dxl,r1*dxa)+(float)x_layer,T->scale,T->offset); *y=fmaf(fmaf(r0,dyl,r1*dya)+(float)y_layer,T->scale,T->offset); }
        else { const float r0=fmaf(*scale,3.0f,-2.0f), r_1=1.0f-r0; *x=fmaf(fmaf(r0,dxl,r_1*dxb)+(float)x_layer,T->scale,T->offset); *y=fmaf(fmaf(r0,dyl,r_1*dyb)+(float)y_layer,T->scale,T->offset); }
    }
    *scale*=T->scale; return max;
}
/* computeKeypointsNoOrientation: pyramid, AGAST on every layer, maxima in the layer and across the layers */
static void brisk_detect(Pool *P, const uchar *img, int w, int h, const uchar *mask, KPV *out, const BriskOptions *o){
    enum { MOST=80 };                                                                           /* a picture is gone long before: every second layer halves it */
    int layers=o->octaves==0?1:(int)((unsigned)o->octaves*2u), threshold=o->thresh; out->n=0;
    BriskSpace S; S.l=(BriskLayer*)pool_get(P,sizeof(BriskLayer)*MOST); S.layers=1;
    brisk_layer(P,S.l,w,h,1.0f,0.0f); memcpy(S.l[0].img,img,(size_t)w*(size_t)h);
    if(layers>1){ brisk_derive(P,S.l+1,S.l,1); S.layers=2; }
    for(int i=2;i<layers && i+1<MOST;i+=2){ check_stop(P); brisk_derive(P,S.l+i,S.l+i-2,0); brisk_derive(P,S.l+i+1,S.l+i-1,0); S.layers=i+2; }
    if(layers<0){ P->why="vector"; leave(P,SAYS); }                                             /* the library sizes a list with the negative number: std::length_error */
    layers=S.layers;
    for(int i=0;i<layers;i++) brisk_agast(P,S.l+i,threshold);
    const float basic=12.0f;
    if(layers==1){
        BriskLayer *l=S.l;
        for(int n=0;n<l->npts;n++){ float px=(float)l->pts[2*n], py=(float)l->pts[2*n+1], dx, dy; if(!brisk_max2d(l,(int)px,(int)py)) continue;
            float max=brisk_patchf(l,px,py,&dx,&dy); kp_push(P,out,px+dx,py+dy,basic,-1.f,max,0,-1); }
    } else for(int i=0;i<layers;i++){
        BriskLayer *l=S.l+i; check_stop(P);
        if(i==layers-1){
            for(int n=0;n<l->npts;n++){ float px=(float)l->pts[2*n], py=(float)l->pts[2*n+1], dx, dy; int ismax; if(!brisk_max2d(l,(int)px,(int)py)) continue;
                brisk_max_below(&S,i,(int)px,(int)py,brisk_scoref(l,px,py,threshold),&ismax,&dx,&dy); if(!ismax) continue;
                float max=brisk_patchf(l,px,py,&dx,&dy); kp_push(P,out,fmaf(px+dx,l->scale,l->offset),fmaf(py+dy,l->scale,l->offset),basic*l->scale,-1.f,max,i,-1); }
        } else {
            for(int n=0;n<l->npts;n++){ int px=l->pts[2*n], py=l->pts[2*n+1], ismax=0; float x, y, scale; if(!(n&255)) check_stop(P);
                if(!brisk_max2d(l,px,py)) continue;
                float score=brisk_refine3d(&S,i,px,py,&x,&y,&scale,&ismax); if(!ismax) continue;
                if(score>(float)threshold) kp_push(P,out,x,y,basic*scale,-1.f,score,i,-1); }
        }
    }
    if(mask){ int j=0; for(int i=0;i<out->n;i++){ const KP *p=out->v+i; int my=(int)(p->y+0.5f), mx=(int)(p->x+0.5f); if(mx>=0 && my>=0 && mx<w && my<h && mask[(size_t)my*(size_t)w+mx]!=0) out->v[j++]=*p; } out->n=j; }   /* runByPixelsMask */
}

/* ---------- the sampling pattern and the pairs (generateKernel) ---------- */
typedef struct {
    double sin_t[BRISK_ROT], cos_t[BRISK_ROT], sin_a[BRISK_POINTS], cos_a[BRISK_POINTS], reach[BRISK_SCALES][BRISK_RINGS];      /* reach: size of the pattern times the radius of the ring */
    float sigma[BRISK_SCALES][BRISK_RINGS]; int size[BRISK_SCALES]; uchar ring[BRISK_POINTS];
    int nshort, nlong, strings; uchar shorts[BRISK_PAIRS][2]; struct { uchar i, j; int wx, wy; } longs[BRISK_PAIRS];
} BriskPattern;
static inline void brisk_point(const BriskPattern *B, unsigned scale, unsigned rot, unsigned point, float *x, float *y, float *sigma){
    int ring=B->ring[point]; double ct=B->cos_t[rot], st=B->sin_t[rot], ca=B->cos_a[point], sa=B->sin_a[point], reach=B->reach[scale][ring];
    *x=(float)(reach*fma(ct,ca,-(st*sa))); *y=(float)(reach*fma(st,ca,ct*sa)); *sigma=B->sigma[scale][ring];
}
static void brisk_kernel(BriskPattern *B, float pattern_scale){
    static const int NUMBER[BRISK_RINGS]={1,10,14,15,20}; static const double RADIUS[BRISK_RINGS]={0.,2.9,4.9,7.4,10.8};
    const double f=0.85*pattern_scale; float radius[BRISK_RINGS], dmax=(float)(5.85*pattern_scale), dmin=(float)(8.2*pattern_scale); for(int r=0;r<BRISK_RINGS;r++) radius[r]=(float)(f*RADIUS[r]);
    double cosval=1., sinval=0., dcos=cos(2*BRISK_PI/(double)BRISK_ROT), dsin=sin(2*BRISK_PI/(double)BRISK_ROT);
    for(int rot=0;rot<BRISK_ROT;rot++){ B->sin_t[rot]=sinval; B->cos_t[rot]=cosval; double t=fma(sinval,dcos,cosval*dsin); cosval=fma(cosval,dcos,-(sinval*dsin)); sinval=t; }
    const float lb_scale=(float)((double)logf(30.f)/log(2.0)), lb_scale_step=lb_scale/(float)BRISK_SCALES, sigma_scale=1.3f;
    for(int scale=0;scale<BRISK_SCALES;scale++){
        const float s=(float)pow(2.0,(double)((float)scale*lb_scale_step)); B->size[scale]=0;
        for(int ring=0;ring<BRISK_RINGS;ring++){
            float sigma=ring==0?sigma_scale*s*0.5f:(float)((double)(sigma_scale*s)*(double)radius[ring]*sin(BRISK_PI/NUMBER[ring]));
            B->reach[scale][ring]=(double)(s*radius[ring]); B->sigma[scale][ring]=sigma;
            double top=ceil((double)fmaf(s,radius[ring],sigma)); int size=top!=top || top>1e9?1000000000:top<-1e9?-1000000000:(int)top+1; if(B->size[scale]<size) B->size[scale]=size;
            /* a negative pattern scale mirrors the pattern, and the library's margin no longer covers it (it reads outside the picture): keep a margin that does */
            if(pattern_scale<0){ double far=ceil(fabs((double)(s*radius[ring]))+fabs((double)sigma))+2; size=far>1e9?1000000000:(int)far; if(B->size[scale]<size) B->size[scale]=size; }
        }
    }
    for(int ring=0,p=0;ring<BRISK_RINGS;ring++) for(int num=0;num<NUMBER[ring];num++,p++){ double alpha=((double)num)*2*BRISK_PI/(double)NUMBER[ring]; B->ring[p]=(uchar)ring; B->sin_a[p]=sin(alpha); B->cos_a[p]=cos(alpha); }
    float px[BRISK_POINTS], py[BRISK_POINTS], unused; for(int p=0;p<BRISK_POINTS;p++) brisk_point(B,0,0,(unsigned)p,px+p,py+p,&unused);
    const float dmin_sq=dmin*dmin, dmax_sq=dmax*dmax; B->nshort=B->nlong=0;
    for(int i=1;i<BRISK_POINTS;i++) for(int j=0;j<i;j++){
        const float dx=px[j]-px[i], dy=py[j]-py[i], norm_sq=fmaf(dx,dx,dy*dy);
        if(norm_sq>dmin_sq){ B->longs[B->nlong].wx=brisk_int((double)(dx/norm_sq)*2048.0+0.5); B->longs[B->nlong].wy=brisk_int((double)(dy/norm_sq)*2048.0+0.5); B->longs[B->nlong].i=(uchar)i; B->longs[B->nlong].j=(uchar)j; B->nlong++; }
        else if(norm_sq<dmax_sq){ B->shorts[B->nshort][0]=(uchar)i; B->shorts[B->nshort][1]=(uchar)j; B->nshort++; }
    }
    B->strings=(int)ceil((double)((float)B->nshort)/128.0)*4*4;
}
/* smoothedIntensity: the mean of the picture over the square of a pattern point (side 2 sigma), from the pixels or, for a large square, from the table of sums */
static int brisk_smooth(Pool *P, const BriskPattern *B, const uchar *image, const int *integral, int cols, float key_x, float key_y, unsigned scale, unsigned rot, unsigned point){
    float bx, by, sigma_half; brisk_point(B,scale,rot,point,&bx,&by,&sigma_half);
    const float xf=bx+key_x, yf=by+key_y; const int x=(int)xf, y=(int)yf; const float area=4.0f*sigma_half*sigma_half; int ret_val;
    if(sigma_half<0.5){
        const int r_x=(int)((xf-(float)x)*1024), r_y=(int)((yf-(float)y)*1024), r_x_1=1024-r_x, r_y_1=1024-r_y; const uchar *ptr=image+(size_t)y*(size_t)cols+x;
        ret_val=r_x_1*r_y_1*ptr[0]+r_x*r_y_1*ptr[1]+r_x*r_y*ptr[cols]+r_x_1*r_y*ptr[cols+1]; return (ret_val+512)/1024;
    }
    const int scaling=brisk_int(4194304.0/area), scaling2=brisk_int((double)((float)scaling*area)/1024.0);
    if(scaling2==0) BRISK_SAYS(P,531,"scaling2 != 0","smoothedIntensity");
    const int integralcols=cols+1; const float x_1=xf-sigma_half, x1=xf+sigma_half, y_1=yf-sigma_half, y1=yf+sigma_half;
    const int x_left=(int)(x_1+0.5), y_top=(int)(y_1+0.5), x_right=(int)(x1+0.5), y_bottom=(int)(y1+0.5);
    const float r_x_1=(float)x_left-x_1+0.5f, r_y_1=(float)y_top-y_1+0.5f, r_x1=x1-(float)x_right+0.5f, r_y1=y1-(float)y_bottom+0.5f;
    const int dx=x_right-x_left-1, dy=y_bottom-y_top-1, A=(int)((r_x_1*r_y_1)*(float)scaling), Bc=(int)((r_x1*r_y_1)*(float)scaling), C=(int)((r_x1*r_y1)*(float)scaling), D=(int)((r_x_1*r_y1)*(float)scaling);
    const int r_x_1_i=(int)(r_x_1*(float)scaling), r_y_1_i=(int)(r_y_1*(float)scaling), r_x1_i=(int)(r_x1*(float)scaling), r_y1_i=(int)(r_y1*(float)scaling);
    const uchar *ptr=image+x_left+(ptrdiff_t)cols*y_top;
    if(dx+dy>2){
        ret_val=A*(int)*ptr; ptr+=dx+1; ret_val+=Bc*(int)*ptr; ptr+=(ptrdiff_t)dy*cols+1; ret_val+=C*(int)*ptr; ptr-=dx+1; ret_val+=D*(int)*ptr;
        const int *q=integral+x_left+(ptrdiff_t)integralcols*y_top+1;
        const int tmp1=*q; q+=dx; const int tmp2=*q; q+=integralcols; const int tmp3=*q; q++; const int tmp4=*q; q+=(ptrdiff_t)dy*integralcols; const int tmp5=*q; q--; const int tmp6=*q; q+=integralcols; const int tmp7=*q;
        q-=dx; const int tmp8=*q; q-=integralcols; const int tmp9=*q; q--; const int tmp10=*q; q-=(ptrdiff_t)dy*integralcols; const int tmp11=*q; q++; const int tmp12=*q;
        const int upper=(tmp3-tmp2+tmp1-tmp12)*r_y_1_i, middle=(tmp6-tmp3+tmp12-tmp9)*scaling, left=(tmp9-tmp12+tmp11-tmp10)*r_x_1_i, right=(tmp5-tmp4+tmp3-tmp6)*r_x1_i, bottom=(tmp7-tmp6+tmp9-tmp8)*r_y1_i;
        return (ret_val+upper+middle+left+right+bottom+scaling2/2)/scaling2;
    }
    ret_val=A*(int)*ptr; ptr++;
    for(const uchar *end1=ptr+dx;ptr<end1;ptr++) ret_val+=r_y_1_i*(int)*ptr;
    ret_val+=Bc*(int)*ptr; ptr+=cols-dx-1;
    for(const uchar *end_j=ptr+(ptrdiff_t)dy*cols;ptr<end_j;ptr+=cols-dx-1){ ret_val+=r_x_1_i*(int)*ptr; ptr++; for(const uchar *end2=ptr+dx;ptr<end2;ptr++) ret_val+=(int)*ptr*scaling; ret_val+=r_x1_i*(int)*ptr; }
    ret_val+=D*(int)*ptr; ptr++;
    for(const uchar *end3=ptr+dx;ptr<end3;ptr++) ret_val+=r_y1_i*(int)*ptr;
    ret_val+=C*(int)*ptr;
    return (ret_val+scaling2/2)/scaling2;
}
/* computeDescriptorsAndOrOrientation: keypoints too near the edge for their pattern go; the others get their angle and, when *desc is wanted, B->strings bytes each */
static void brisk_describe(Pool *P, const BriskPattern *B, const uchar *img, int w, int h, KPV *k, uchar **desc){
    static const float ln2=0.693147180559945f, basic06=12.0f*0.6f; const float lb_scalerange=logf(30.f)/ln2;
    int *kscales=(int*)pool_get(P,sizeof(int)*(size_t)(k->n+1)), n=0;
    for(int i=0;i<k->n;i++){
        const KP *p=k->v+i; int s=brisk_int((double)((float)BRISK_SCALES/lb_scalerange*(logf(p->size/basic06)/ln2))+0.5); if(s<0) s=0; if(s>=BRISK_SCALES) s=BRISK_SCALES-1;
        const int border=B->size[s], border_x=w-border, border_y=h-border;
        if(!(p->x==p->x) || !(p->y==p->y) || p->x<(float)border || p->x>=(float)border_x || p->y<(float)border || p->y>=(float)border_y) continue;
        kscales[n]=s; k->v[n++]=*p;
    }
    k->n=n; if(n==0) return;
    int iw=w+1; int *integral=(int*)pool_get(P,sizeof(int)*(size_t)iw*(size_t)(h+1));                                                         /* cv::integral: sums of everything above and to the left */
    for(int y=0;y<h;y++){ const uchar *s=img+(size_t)y*(size_t)w; int *up=integral+(size_t)y*(size_t)iw, *d=up+iw; unsigned row=0; for(int x=0;x<w;x++){ row+=s[x]; d[x+1]=(int)((unsigned)up[x+1]+row); } }
    if(desc && B->strings>0) *desc=(uchar*)pool_get(P,(size_t)n*(size_t)B->strings);
    int values[BRISK_POINTS];
    for(int i=0;i<n;i++){
        if(!(i&63)) check_stop(P);
        KP *kp=k->v+i; const unsigned scale=(unsigned)kscales[i]; const float x=kp->x, y=kp->y;
        for(unsigned q=0;q<BRISK_POINTS;q++) values[q]=brisk_smooth(P,B,img,integral,w,x,y,scale,0,q);
        int direction0=0, direction1=0;
        for(int q=0;q<B->nlong;q++){ const int delta_t=values[B->longs[q].i]-values[B->longs[q].j]; direction0+=delta_t*B->longs[q].wx/1024; direction1+=delta_t*B->longs[q].wy/1024; }
        kp->angle=(float)(BRISK_ATAN2((float)direction1,(float)direction0)/BRISK_PI*180.0);
        if(!desc){ if(kp->angle<0) kp->angle+=360.f; continue; }
        int theta;
        if(kp->angle==-1) theta=0;
        else { theta=(int)((double)BRISK_ROT*((double)kp->angle/360.0)+0.5); if(theta<0) theta+=BRISK_ROT; if(theta>=BRISK_ROT) theta-=BRISK_ROT; }
        if(kp->angle<0) kp->angle+=360.f;
        if(B->strings<=0) continue;
        for(unsigned q=0;q<BRISK_POINTS;q++) values[q]=brisk_smooth(P,B,img,integral,w,x,y,scale,(unsigned)theta,q);
        uchar *d=*desc+(size_t)i*(size_t)B->strings;
        for(int q=0;q<B->nshort;q++) if(values[B->shorts[q][0]]>values[B->shorts[q][1]]) d[q>>3]|=(uchar)(1<<(q&7));
    }
}
/* detect (given = 0) and / or describe: k holds the keypoints given and receives the result; *desc: *width bytes for each */
static void brisk_run(Pool *P, const uchar *img, int w, int h, const uchar *mask, KPV *k, int given, uchar **desc, int *width, const BriskOptions *o){
    BriskPattern *B=(BriskPattern*)pool_get(P,sizeof *B); brisk_kernel(B,o->pattern_scale); *width=B->strings;
    if(given && !desc) return;
    if(!given) brisk_detect(P,img,w,h,mask,k,o);
    brisk_describe(P,B,img,w,h,k,desc);
}

/* (gray, mask | nil, keypoints | nil, descriptors wanted, thresh, octaves, pattern_scale) -> keypoints, bytes of the descriptors | nil, bytes for each keypoint */
static int f_brisk(lua_State *L){
    int w, h, mw=0, mh=0, width=0; const uchar *img=gray_arg(L,1,&w,&h,0), *mask=gray_arg(L,2,&mw,&mh,1); int given=!lua_isnoneornil(L,3), want=lua_toboolean(L,4);
    BriskOptions o; o.thresh=(int)luaL_checkinteger(L,5); o.octaves=(int)luaL_checkinteger(L,6); o.pattern_scale=(float)luaL_checknumber(L,7);
    if(mask && (mw!=w || mh!=h)) return luaL_argerror(L,2,"mask of another size");
    if(given) luaL_checktype(L,3,LUA_TTABLE);
    Pool P; memset(&P,0,sizeof P); KPV k={0}; uchar *desc=NULL; int code=setjmp(P.out); if(code) return ended(L,&P,code);
    if(given) kp_read(L,3,&P,&k);
    if(w>0 && h>0) brisk_run(&P,img,w,h,mask,&k,given,want?&desc:NULL,&width,&o); else k.n=0;
    kp_write(L,&k); if(desc && k.n>0 && width>0) lua_pushlstring(L,(const char*)desc,(size_t)k.n*(size_t)width); else lua_pushnil(L);
    lua_pushinteger(L,width); pool_free(&P); return 3;
}
/* (pattern_scale) -> bytes of one descriptor */
static int f_brisk_width(lua_State *L){
    float pattern_scale=(float)luaL_checknumber(L,1); BriskPattern *B=(BriskPattern*)malloc(sizeof *B); if(!B) return luaL_error(L,"image.cv: out of memory");
    brisk_kernel(B,pattern_scale); int n=B->strings; free(B); lua_pushinteger(L,n); return 1;
}
