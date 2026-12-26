/* Natives of image.cv for what image_cv_obj.lua adds: cv.imgproc.line_segment_detector, cv.imgproc.grab_cut, cv.aruco.detect_markers, cv.objdetect.hog_descriptor and cascade_classifier.
   The original answers these with OpenCV 3.4.20, so the code follows that library's published sources step by step (imgproc: lsd.cpp, grabcut.cpp, gcgraph.hpp; core: kmeans.cpp; objdetect: hog.cpp,
   cascadedetect.cpp; contrib aruco: dictionary.cpp), expression by expression where a result is rounded: the same picture must give the same numbers. OpenCV is under the 3-clause BSD licence
   (third_party/opencv/LICENSE, README.provenance.md); the tables taken from it are in third_party/opencv/. tests/cvobj/ compares every part with the real library. */
#include "compat.h"
#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#define PI 3.1415926535897932384626433832795
enum { U8, S8, U16, S16, S32, F32, F64, NTYPES };
static const char *const TYPE[NTYPES+1]={"uint8","int8","uint16","int16","int32","float32","float64",NULL};
typedef struct { int rows, cols, ch, type; unsigned char *data; } Mat;      /* the layout of image_cv.c */
static Mat *mat(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,"cv.mat"); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); return m; }
static Mat *mat_new(lua_State *L, int rows, int cols, int ch, int type){     /* pushes it; made by image_cv.c (K.new, the upvalue of every function here), where the memory of matrices is counted */
    lua_pushvalue(L,lua_upvalueindex(1)); lua_pushinteger(L,rows); lua_pushinteger(L,cols); lua_pushinteger(L,ch); lua_pushstring(L,TYPE[type]); lua_call(L,4,1); return mat(L,-1);
}
static Mat *bytes1(lua_State *L, int i){ Mat *m=mat(L,i); if(m->type!=U8 || m->ch!=1) luaL_argerror(L,i,"one channel of bytes expected"); return m; }
static void *room(lua_State *L, size_t n){ return lua_newuserdatauv(L,n?n:1,0); }        /* memory that goes with the Lua stack, also when an error is thrown */
extern int moc_img_stop(void);                                               /* the script was asked to stop */
extern int moc_img_stop_error(lua_State *L);
#define STOP_AT(L, i, mask) do { if(!((i)&(mask)) && moc_img_stop()) moc_img_stop_error(L); } while(0)
static int cv_round(double v){ return (int)lrint(v); }                       /* cvRound: to the even number */
static int reflect101(int p, int n){ if(n==1) return 0; while(p<0 || p>=n){ if(p<0) p=-p; else p=2*n-2-p; } return p; }

/* cv::fastAtan2: degrees in [0, 360], single precision, the library's polynomial */
static float fast_atan2(float y, float x){
    static const float p1=0.9997878412794807f*(float)(180/PI), p3=-0.3258083974640975f*(float)(180/PI), p5=0.1555786518463281f*(float)(180/PI), p7=-0.04432655554792128f*(float)(180/PI);
    float ax=fabsf(x), ay=fabsf(y), a, c, c2;
    if(ax>=ay){ c=ay/(ax+(float)DBL_EPSILON); c2=c*c; a=(((p7*c2+p5)*c2+p3)*c2+p1)*c; }
    else { c=ax/(ay+(float)DBL_EPSILON); c2=c*c; a=90.f-(((p7*c2+p5)*c2+p3)*c2+p1)*c; }
    if(x<0) a=180.f-a;
    if(y<0) a=360.f-a;
    return a;
}

/* ---------- bytes: Gaussian blur and resize as the library does them with whole numbers ---------- */
/* cv::GaussianBlur of bytes (n x n, sigma > 0, the edge mirrored without repeating it): weights of 1/256 whose rounding errors are handed on, sums of 16.16 bits, the half goes up. */
static void blur_bytes(const unsigned char *s, int w, int h, unsigned char *d, int n, double sigma, uint32_t *tmp){
#pragma STDC FP_CONTRACT OFF
    int k[64], half=n/2, sum=0; double t[64], all=0, err=0, scale=-0.5/(sigma*sigma);
    for(int i=0;i<n;i++){ double x=i-(n-1)*0.5; t[i]=exp(scale*x*x); all+=t[i]; }
    all=1.0/all;
    for(int i=0;i<half;i++){ double v=t[i]*all*256+err; int r=cv_round(v); err=v-r; k[i]=k[n-1-i]=r; sum+=r; }
    k[half]=256-2*sum;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ uint32_t a=0; for(int i=0;i<n;i++) a+=(uint32_t)k[i]*s[(size_t)y*(size_t)w+(size_t)reflect101(x+i-half,w)]; tmp[(size_t)y*(size_t)w+(size_t)x]=a>65535?65535:a; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ uint64_t a=0; for(int i=0;i<n;i++) a+=(uint64_t)k[i]*tmp[(size_t)reflect101(y+i-half,h)*(size_t)w+(size_t)x]; a=(a+32768)>>16; d[(size_t)y*(size_t)w+(size_t)x]=(unsigned char)(a>255?255:a); }
}
/* cv::resize with INTER_LINEAR_EXACT of one channel of bytes; scale: source steps for one step of the target */
static void exact_axis(double scale, int src, int dst, int *at, int *w1){
#pragma STDC FP_CONTRACT OFF
    int lo=0, hi=dst;
    for(int i=0;i<dst;i++){ double f=(double)i+0.5; f=scale*f; f=f-0.5; int k=(int)floor(f); at[i]=0; w1[i]=0;
        if(k>=0 && src>1){ if(k<src-1){ at[i]=k; w1[i]=cv_round((f-(double)k)*256); } else { at[i]=src-1; if(i<hi) hi=i; } } else if(i+1>lo) lo=i+1; }
    for(int i=0;i<dst;i++) if(i<lo){ at[i]=0; w1[i]=0; } else if(i>=hi){ at[i]=src-1; w1[i]=0; }
}
static void resize_exact(const unsigned char *s, int sw, int sh, unsigned char *d, int w, int h, double scale, int *xa, int *xw, int *ya, int *yw){
    exact_axis(scale,sw,w,xa,xw); exact_axis(scale,sh,h,ya,yw);
    for(int y=0;y<h;y++){ const unsigned char *r0=s+(size_t)ya[y]*(size_t)sw, *r1=s+(size_t)(ya[y]+1<sh?ya[y]+1:ya[y])*(size_t)sw;
        for(int x=0;x<w;x++){ int a=xa[x], b=a+1<sw?a+1:a; uint32_t u=(uint32_t)r0[a]*(uint32_t)(256-xw[x])+(uint32_t)r0[b]*(uint32_t)xw[x], v=(uint32_t)r1[a]*(uint32_t)(256-xw[x])+(uint32_t)r1[b]*(uint32_t)xw[x];
            uint32_t q=(u*(uint32_t)(256-yw[y])+v*(uint32_t)yw[y]+32768)>>16; d[(size_t)y*(size_t)w+(size_t)x]=(unsigned char)(q>255?255:q); } }
}

/* ---------- line segments: cv::LineSegmentDetector with its defaults (LSD_REFINE_STD, scale 0.8, sigma scale 0.6, quant 2, angle 22.5, density 0.7, 1024 bins) ---------- */
#define LSD_NOTDEF (-1024.0)
#define LSD_RADS (PI/180)
typedef struct { double x1, y1, x2, y2, width, x, y, theta, dx, dy, prec, p; } LsdRect;
typedef struct { int w, h; double *ang, *mod; unsigned char *used; int *reg; size_t n; } Lsd;
static int lsd_aligned(const Lsd *s, int x, int y, double theta, double prec){
    if(x<0 || y<0 || x>=s->w || y>=s->h) return 0;
    double a=s->ang[(size_t)y*(size_t)s->w+(size_t)x]; if(a==LSD_NOTDEF) return 0;
    double n=theta-a; if(n<0) n=-n;
    if(n>(3*PI)/2){ n-=2*PI; if(n<0) n=-n; }
    return n<=prec;
}
static double lsd_diff_signed(double a, double b){ double d=a-b; while(d<=-PI) d+=2*PI; while(d>PI) d-=2*PI; return d; }
static void lsd_grow(Lsd *s, int seed, double *reg_angle, double prec){
    int w=s->w, h=s->h; s->n=0; s->reg[s->n++]=seed; *reg_angle=s->ang[seed];
    float sumdx=(float)cos(*reg_angle), sumdy=(float)sin(*reg_angle); s->used[seed]=1;
    for(size_t i=0;i<s->n;i++){
        int px=s->reg[i]%w, py=s->reg[i]/w, x0=px-1>0?px-1:0, x1=px+1<w-1?px+1:w-1, y0=py-1>0?py-1:0, y1=py+1<h-1?py+1:h-1;
        for(int yy=y0;yy<=y1;yy++) for(int xx=x0;xx<=x1;xx++){
            size_t at=(size_t)yy*(size_t)w+(size_t)xx;
            if(s->used[at]!=1 && lsd_aligned(s,xx,yy,*reg_angle,prec)){
                double angle=s->ang[at]; s->used[at]=1; s->reg[s->n++]=(int)at;
                sumdx+=cosf((float)angle); sumdy+=sinf((float)angle);
                *reg_angle=fast_atan2(sumdy,sumdx)*LSD_RADS;
            }
        }
    }
}
static int lsd_equal(double a, double b){ if(a==b) return 1; double d=fabs(a-b), aa=fabs(a), bb=fabs(b), m=aa>bb?aa:bb; if(m<DBL_MIN) m=DBL_MIN; return d/m<=100.0*DBL_EPSILON; }
static double lsd_theta(const Lsd *s, double x, double y, double reg_angle, double prec){
    double Ixx=0, Iyy=0, Ixy=0;
    for(size_t i=0;i<s->n;i++){ double regx=s->reg[i]%s->w, regy=s->reg[i]/s->w, weight=s->mod[s->reg[i]], dx=regx-x, dy=regy-y; Ixx+=dy*dy*weight; Iyy+=dx*dx*weight; Ixy-=dx*dy*weight; }
    (void)lsd_equal;                                                           /* the library asserts that the three are not all zero; a region with one weight above zero has it so */
    double lambda=0.5*(Ixx+Iyy-sqrt((Ixx-Iyy)*(Ixx-Iyy)+4.0*Ixy*Ixy));
    double theta=fabs(Ixx)>fabs(Iyy)?(double)fast_atan2((float)(lambda-Ixx),(float)Ixy):(double)fast_atan2((float)Ixy,(float)(lambda-Iyy));
    theta*=LSD_RADS;
    if(fabs(lsd_diff_signed(theta,reg_angle))>prec) theta+=PI;
    return theta;
}
static int lsd_rect(const Lsd *s, double reg_angle, double prec, double p, LsdRect *r){
    double x=0, y=0, sum=0;
    for(size_t i=0;i<s->n;i++){ double weight=s->mod[s->reg[i]]; x+=(double)(s->reg[i]%s->w)*weight; y+=(double)(s->reg[i]/s->w)*weight; sum+=weight; }
    if(!(sum>0)) return 0;
    x/=sum; y/=sum;
    double theta=lsd_theta(s,x,y,reg_angle,prec), dx=cos(theta), dy=sin(theta), l_min=0, l_max=0, w_min=0, w_max=0;
    for(size_t i=0;i<s->n;i++){
        double regdx=(double)(s->reg[i]%s->w)-x, regdy=(double)(s->reg[i]/s->w)-y, l=regdx*dx+regdy*dy, w=-regdx*dy+regdy*dx;
        if(l>l_max) l_max=l; else if(l<l_min) l_min=l;
        if(w>w_max) w_max=w; else if(w<w_min) w_min=w;
    }
    r->x1=x+l_min*dx; r->y1=y+l_min*dy; r->x2=x+l_max*dx; r->y2=y+l_max*dy; r->width=w_max-w_min; r->x=x; r->y=y; r->theta=theta; r->dx=dx; r->dy=dy; r->prec=prec; r->p=p;
    if(r->width<1.0) r->width=1.0;
    return 1;
}
static double lsd_dist2(double x1, double y1, double x2, double y2){ return (x2-x1)*(x2-x1)+(y2-y1)*(y2-y1); }
static double lsd_density(const Lsd *s, const LsdRect *r){ return (double)s->n/(sqrt(lsd_dist2(r->x1,r->y1,r->x2,r->y2))*r->width); }
static int lsd_refine(Lsd *s, double reg_angle, double prec, double p, LsdRect *r, double density_th){
    double density=lsd_density(s,r); if(density>=density_th) return 1;
    int w=s->w; double xc=s->reg[0]%w, yc=s->reg[0]/w, ang_c=s->ang[s->reg[0]], sum=0, s_sum=0; int n=0;
    for(size_t i=0;i<s->n;i++){ int q=s->reg[i]; s->used[q]=0; if(sqrt(lsd_dist2(xc,yc,q%w,q/w))<r->width){ double d=lsd_diff_signed(s->ang[q],ang_c); sum+=d; s_sum+=d*d; ++n; } }
    if(n<=0) return 0;
    double mean_angle=sum/(double)n, tau=2.0*sqrt((s_sum-2.0*mean_angle*sum)/(double)n+mean_angle*mean_angle);
    lsd_grow(s,s->reg[0],&reg_angle,tau);
    if(s->n<2) return 0;
    if(!lsd_rect(s,reg_angle,prec,p,r)) return 0;
    density=lsd_density(s,r);
    if(density<density_th){                                                  /* the radius of the region shrinks to 75 % until it is dense enough */
        xc=s->reg[0]%w; yc=s->reg[0]/w; double r1=lsd_dist2(xc,yc,r->x1,r->y1), r2=lsd_dist2(xc,yc,r->x2,r->y2), rad=r1>r2?r1:r2;
        while(density<density_th){
            rad*=0.75*0.75;
            for(size_t i=0;i<s->n;i++) if(lsd_dist2(xc,yc,(double)(s->reg[i]%w),(double)(s->reg[i]/w))>rad){ s->used[s->reg[i]]=0; int t=s->reg[i]; s->reg[i]=s->reg[s->n-1]; s->reg[s->n-1]=t; s->n--; --i; }
            if(s->n<2) return 0;
            if(!lsd_rect(s,reg_angle,prec,p,r)) return 0;
            density=lsd_density(s,r);
        }
    }
    return 1;
}
/* (one channel of bytes) -> { x1, y1, x2, y2, ... } of all segments, single precision */
static int o_lsd(lua_State *L){
    Mat *m=bytes1(L,1); const double SCALE=0.8, prec=PI*22.5/180, p=22.5/180, rho=2.0/sin(prec), density_th=0.7; const int bins=1024;
    int w=cv_round(m->cols*SCALE), h=cv_round(m->rows*SCALE); lua_newtable(L); if(w<1 || h<1) return 1;
    size_t n=(size_t)w*(size_t)h, big=(size_t)m->cols*(size_t)m->rows;
    unsigned char *blur=(unsigned char*)room(L,big), *img=(unsigned char*)room(L,n); uint32_t *tmp=(uint32_t*)room(L,big*sizeof *tmp);
    int *xa=(int*)room(L,sizeof(int)*(size_t)(2*w+2*h));
    { double sigma=0.6/SCALE; int half=(int)ceil(sigma*sqrt(2*3.0*log(10.0))); blur_bytes(m->data,m->cols,m->rows,blur,1+2*half,sigma,tmp); }
    resize_exact(blur,m->cols,m->rows,img,w,h,1.0/SCALE,xa,xa+w,xa+2*w,xa+2*w+h);
    Lsd s; s.w=w; s.h=h; s.n=0; s.ang=(double*)room(L,n*sizeof(double)); s.mod=(double*)room(L,n*sizeof(double)); s.used=(unsigned char*)room(L,n); s.reg=(int*)room(L,(n+1)*sizeof(int));
    int *order=(int*)room(L,(n+1)*sizeof(int)), *slot=(int*)room(L,(n+1)*sizeof(int)); int count[1025]={0};
    for(size_t i=0;i<n;i++){ s.mod[i]=0; s.ang[i]=LSD_NOTDEF; }               /* the last row and column have no gradient */
    double max_grad=-1;
    for(int y=0;y<h-1;y++){ const unsigned char *r0=img+(size_t)y*(size_t)w, *r1=r0+w;
        for(int x=0;x<w-1;x++){ int DA=r1[x+1]-r0[x], BC=r0[x+1]-r1[x], gx=DA+BC, gy=DA-BC; double norm=sqrt((gx*gx+gy*gy)/4.0); size_t at=(size_t)y*(size_t)w+(size_t)x; s.mod[at]=norm;
            if(norm<=rho) s.ang[at]=LSD_NOTDEF; else { s.ang[at]=fast_atan2((float)gx,(float)-gy)*LSD_RADS; if(norm>max_grad) max_grad=norm; } } }
    double bin_coef=max_grad>0?(double)(bins-1)/max_grad:0;
    /* the points by the strength of their gradient, strongest first, equal ones in the order of the rows: what std::stable_sort leaves */
    int points=0;
    for(int y=0;y<h-1;y++) for(int x=0;x<w-1;x++){ int i=(int)(s.mod[(size_t)y*(size_t)w+(size_t)x]*bin_coef); if(i<0) i=0; if(i>bins-1) i=bins-1; slot[points++]=i; count[i]++; }
    { int at=0, start[1025]; for(int b=bins-1;b>=0;b--){ start[b]=at; at+=count[b]; } int k=0; for(int y=0;y<h-1;y++) for(int x=0;x<w-1;x++){ order[start[slot[k]]++]=y*w+x; k++; } }
    double log_nt=5*(log10((double)w)+log10((double)h))/2+log10(11.0); size_t min_reg=(size_t)(-log_nt/log10(p)); lua_Integer out=0;
    memset(s.used,0,n);
    for(int i=0;i<points;i++){
        STOP_AT(L,i,4095); int q=order[i]; if(s.used[q]!=0 || s.ang[q]==LSD_NOTDEF) continue;
        double reg_angle; lsd_grow(&s,q,&reg_angle,prec); if(s.n<min_reg) continue;
        LsdRect r; if(!lsd_rect(&s,reg_angle,prec,p,&r)) continue;
        if(!lsd_refine(&s,reg_angle,prec,p,&r,density_th)) continue;
        r.x1+=0.5; r.y1+=0.5; r.x2+=0.5; r.y2+=0.5; r.x1/=SCALE; r.y1/=SCALE; r.x2/=SCALE; r.y2/=SCALE;
        lua_pushnumber(L,(float)r.x1); lua_rawseti(L,2,++out); lua_pushnumber(L,(float)r.y1); lua_rawseti(L,2,++out); lua_pushnumber(L,(float)r.x2); lua_rawseti(L,2,++out); lua_pushnumber(L,(float)r.y2); lua_rawseti(L,2,++out);
    }
    lua_settop(L,2); return 1;
}

/* ---------- cv::RNG, one for a script as the library keeps one for a thread ---------- */
static char RNG_KEY;
static uint64_t *rng_of(lua_State *L){
    lua_rawgetp(L,LUA_REGISTRYINDEX,&RNG_KEY); uint64_t *s=(uint64_t*)lua_touserdata(L,-1); lua_pop(L,1);
    if(!s){ s=(uint64_t*)lua_newuserdatauv(L,sizeof *s,0); *s=0xffffffffu; lua_rawsetp(L,LUA_REGISTRYINDEX,&RNG_KEY); }
    return s;
}
static unsigned rng_next(uint64_t *s){ *s=(uint64_t)(unsigned)*s*4164903690u+(unsigned)(*s>>32); return (unsigned)*s; }
static double rng_double(uint64_t *s){ unsigned t=rng_next(s); return (double)(((uint64_t)t<<32)|rng_next(s))*5.4210108624275221700372640043497e-20; }
#define SAYS(L, file, line, what, fn) luaL_error(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/" file ":" #line ": error: (-215:Assertion failed) " what " in function '" fn "'\n")

/* ---------- cv::kmeans with KMEANS_PP_CENTERS, one attempt, at most `rounds` rounds (grabcut.cpp calls it so) ---------- */
static float l2sqr(const float *a, const float *b, int n){ float d=0.f; for(int j=0;j<n;j++){ float t=a[j]-b[j]; d+=t*t; } return d; }
/* data: N rows of 3; labels: N; work: 3 * N floats and N doubles */
static void kmeans3(lua_State *L, const float *data, int N, int K, int *labels, uint64_t *rng, int rounds, float *work){
    enum { DIMS=3, TRIALS=3 }; float centers[5][DIMS], old[5][DIMS], temp[DIMS]; int counters[5], picked[5];
    double eps=(double)FLT_EPSILON*(double)FLT_EPSILON; int max_count=rounds<2?2:rounds>100?100:rounds; if(K==1) max_count=2;
    for(int iter=0;;){
        double max_center_shift=iter==0?DBL_MAX:0.0;
        memcpy(old,centers,sizeof old);
        if(iter==0){                                                           /* k-means++ */
            float *dist=work, *tdist=dist+N, *tdist2=tdist+N; double sum0=0;
            picked[0]=(int)(rng_next(rng)%(unsigned)N);
            for(int i=0;i<N;i++){ dist[i]=l2sqr(data+(size_t)i*DIMS,data+(size_t)picked[0]*DIMS,DIMS); sum0+=dist[i]; }
            for(int k=1;k<K;k++){
                double best=DBL_MAX; int best_center=-1;
                for(int j=0;j<TRIALS;j++){
                    double p=rng_double(rng)*sum0; int ci=0;
                    for(;ci<N-1;ci++){ p-=dist[ci]; if(p<=0) break; }
                    for(int i=0;i<N;i++){ float d=l2sqr(data+(size_t)i*DIMS,data+(size_t)ci*DIMS,DIMS); tdist2[i]=d<dist[i]?d:dist[i]; }
                    double s=0; for(int i=0;i<N;i++) s+=tdist2[i];
                    if(s<best){ best=s; best_center=ci; float *t=tdist; tdist=tdist2; tdist2=t; }
                }
                if(best_center<0){ luaL_error(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/core/src/kmeans.cpp:116: error: (-7:Iterations do not converge) kmeans: can't update cluster center (check input for huge or NaN values) in function 'generateCentersPP'\n"); return; }
                picked[k]=best_center; sum0=best; { float *t=dist; dist=tdist; tdist=t; }
            }
            for(int k=0;k<K;k++) memcpy(centers[k],data+(size_t)picked[k]*DIMS,sizeof centers[k]);
        } else {
            memset(centers,0,sizeof centers); for(int k=0;k<K;k++) counters[k]=0;
            for(int i=0;i<N;i++){ const float *sample=data+(size_t)i*DIMS; int k=labels[i]; float *center=centers[k]; for(int j=0;j<DIMS;j++) center[j]+=sample[j]; counters[k]++; }
            for(int k=0;k<K;k++){                                              /* an empty cluster takes the farthest point of the largest */
                if(counters[k]!=0) continue;
                int max_k=0; for(int k1=1;k1<K;k1++) if(counters[max_k]<counters[k1]) max_k=k1;
                double max_dist=0; int farthest_i=-1; float *base_center=centers[max_k]; float scale=1.f/counters[max_k];
                for(int j=0;j<DIMS;j++) temp[j]=base_center[j]*scale;
                for(int i=0;i<N;i++){ if(labels[i]!=max_k) continue; double dist=l2sqr(data+(size_t)i*DIMS,temp,DIMS); if(max_dist<=dist){ max_dist=dist; farthest_i=i; } }
                counters[max_k]--; counters[k]++; labels[farthest_i]=k;
                const float *sample=data+(size_t)farthest_i*DIMS; float *cur_center=centers[k];
                for(int j=0;j<DIMS;j++){ base_center[j]-=sample[j]; cur_center[j]+=sample[j]; }
            }
            for(int k=0;k<K;k++){
                float *center=centers[k]; float scale=1.f/counters[k];
                for(int j=0;j<DIMS;j++) center[j]*=scale;
                if(iter>0){ double dist=0; const float *old_center=old[k]; for(int j=0;j<DIMS;j++){ double t=center[j]-old_center[j]; dist+=t*t; } if(max_center_shift<dist) max_center_shift=dist; }
            }
        }
        if(++iter==max_count || max_center_shift<=eps) break;                  /* the last round: the labels stay */
        for(int i=0;i<N;i++){ const float *sample=data+(size_t)i*DIMS; int k_best=0; double min_dist=DBL_MAX;
            for(int k=0;k<K;k++){ const double dist=l2sqr(sample,centers[k],DIMS); if(min_dist>dist){ min_dist=dist; k_best=k; } } labels[i]=k_best; }
    }
}

/* ---------- cv::grabCut ---------- */
enum { GC_K=5 };
typedef struct { double *coefs, *mean, *cov; double inv[GC_K][3][3], det[GC_K], sums[GC_K][3], prods[GC_K][3][3]; int counts[GC_K], total; } Gmm;
static void gmm_inverse(lua_State *L, Gmm *g, int ci, double singularFix){
    if(g->coefs[ci]>0){
        double *c=g->cov+9*ci;
        double dtrm=c[0]*(c[4]*c[8]-c[5]*c[7])-c[1]*(c[3]*c[8]-c[5]*c[6])+c[2]*(c[3]*c[7]-c[4]*c[6]);
        if(dtrm<=1e-6 && singularFix>0){
            c[0]+=singularFix; c[4]+=singularFix; c[8]+=singularFix;
            dtrm=c[0]*(c[4]*c[8]-c[5]*c[7])-c[1]*(c[3]*c[8]-c[5]*c[6])+c[2]*(c[3]*c[7]-c[4]*c[6]);
        }
        g->det[ci]=dtrm;
        if(!(dtrm>DBL_EPSILON)){ SAYS(L,"imgproc/src/grabcut.cpp",219,"dtrm > std::numeric_limits<double>::epsilon()","calcInverseCovAndDeterm"); return; }
        double inv_dtrm=1.0/dtrm;
        g->inv[ci][0][0]= (c[4]*c[8]-c[5]*c[7])*inv_dtrm;
        g->inv[ci][1][0]=-(c[3]*c[8]-c[5]*c[6])*inv_dtrm;
        g->inv[ci][2][0]= (c[3]*c[7]-c[4]*c[6])*inv_dtrm;
        g->inv[ci][0][1]=-(c[1]*c[8]-c[2]*c[7])*inv_dtrm;
        g->inv[ci][1][1]= (c[0]*c[8]-c[2]*c[6])*inv_dtrm;
        g->inv[ci][2][1]=-(c[0]*c[7]-c[1]*c[6])*inv_dtrm;
        g->inv[ci][0][2]= (c[1]*c[5]-c[2]*c[4])*inv_dtrm;
        g->inv[ci][1][2]=-(c[0]*c[5]-c[2]*c[3])*inv_dtrm;
        g->inv[ci][2][2]= (c[0]*c[4]-c[1]*c[3])*inv_dtrm;
    }
}
static void gmm_open(lua_State *L, Gmm *g, double *model){ g->coefs=model; g->mean=model+GC_K; g->cov=g->mean+3*GC_K; for(int ci=0;ci<GC_K;ci++) if(g->coefs[ci]>0) gmm_inverse(L,g,ci,0.0); g->total=0; }
static double gmm_at(const Gmm *g, int ci, const double *color){
    double res=0;
    if(g->coefs[ci]>0){
        double diff[3]={color[0],color[1],color[2]}; const double *m=g->mean+3*ci;
        diff[0]-=m[0]; diff[1]-=m[1]; diff[2]-=m[2];
        double mult=diff[0]*(diff[0]*g->inv[ci][0][0]+diff[1]*g->inv[ci][1][0]+diff[2]*g->inv[ci][2][0])
                   +diff[1]*(diff[0]*g->inv[ci][0][1]+diff[1]*g->inv[ci][1][1]+diff[2]*g->inv[ci][2][1])
                   +diff[2]*(diff[0]*g->inv[ci][0][2]+diff[1]*g->inv[ci][1][2]+diff[2]*g->inv[ci][2][2]);
        res=1.0f/sqrt(g->det[ci])*exp(-0.5f*mult);
    }
    return res;
}
static double gmm_all(const Gmm *g, const double *color){ double res=0; for(int ci=0;ci<GC_K;ci++) res+=g->coefs[ci]*gmm_at(g,ci,color); return res; }
static int gmm_which(const Gmm *g, const double *color){ int k=0; double max=0; for(int ci=0;ci<GC_K;ci++){ double p=gmm_at(g,ci,color); if(p>max){ k=ci; max=p; } } return k; }
static void gmm_begin(Gmm *g){ memset(g->sums,0,sizeof g->sums); memset(g->prods,0,sizeof g->prods); memset(g->counts,0,sizeof g->counts); g->total=0; }
static void gmm_add(Gmm *g, int ci, const double *color){
    g->sums[ci][0]+=color[0]; g->sums[ci][1]+=color[1]; g->sums[ci][2]+=color[2];
    g->prods[ci][0][0]+=color[0]*color[0]; g->prods[ci][0][1]+=color[0]*color[1]; g->prods[ci][0][2]+=color[0]*color[2];
    g->prods[ci][1][0]+=color[1]*color[0]; g->prods[ci][1][1]+=color[1]*color[1]; g->prods[ci][1][2]+=color[1]*color[2];
    g->prods[ci][2][0]+=color[2]*color[0]; g->prods[ci][2][1]+=color[2]*color[1]; g->prods[ci][2][2]+=color[2]*color[2];
    g->counts[ci]++; g->total++;
}
static void gmm_end(lua_State *L, Gmm *g){
    for(int ci=0;ci<GC_K;ci++){
        int n=g->counts[ci];
        if(n==0) g->coefs[ci]=0;
        else {
            double inv_n=1.0/n; g->coefs[ci]=(double)n/g->total;
            double *m=g->mean+3*ci; m[0]=g->sums[ci][0]*inv_n; m[1]=g->sums[ci][1]*inv_n; m[2]=g->sums[ci][2]*inv_n;
            double *c=g->cov+9*ci;
            c[0]=g->prods[ci][0][0]*inv_n-m[0]*m[0]; c[1]=g->prods[ci][0][1]*inv_n-m[0]*m[1]; c[2]=g->prods[ci][0][2]*inv_n-m[0]*m[2];
            c[3]=g->prods[ci][1][0]*inv_n-m[1]*m[0]; c[4]=g->prods[ci][1][1]*inv_n-m[1]*m[1]; c[5]=g->prods[ci][1][2]*inv_n-m[1]*m[2];
            c[6]=g->prods[ci][2][0]*inv_n-m[2]*m[0]; c[7]=g->prods[ci][2][1]*inv_n-m[2]*m[1]; c[8]=g->prods[ci][2][2]*inv_n-m[2]*m[2];
            gmm_inverse(L,g,ci,0.01);
        }
    }
}
static double gc_diff2(const unsigned char *a, const unsigned char *b){ double diff[3]={(double)a[0]-(double)b[0],(double)a[1]-(double)b[1],(double)a[2]-(double)b[2]}, s=0; for(int i=0;i<3;i++) s+=diff[i]*diff[i]; return s; }
/* the graph of gcgraph.hpp (Boykov and Kolmogorov's search trees) */
typedef struct GcVtx { struct GcVtx *next; int parent, first, ts, dist; double weight; unsigned char t; } GcVtx;
typedef struct { int dst, next; double weight; } GcEdge;
typedef struct { GcVtx *v; GcEdge *e; int nv, ne; GcVtx **orphans; int no; } GcGraph;
static void gc_edges(GcGraph *g, int i, int j, double w, double revw){
    if(!g->ne) g->ne=2;
    GcEdge *a=g->e+g->ne, *b=a+1; a->dst=j; a->next=g->v[i].first; a->weight=w; g->v[i].first=g->ne++; b->dst=i; b->next=g->v[j].first; b->weight=revw; g->v[j].first=g->ne++;
}
static void gc_term(GcGraph *g, int i, double sourceW, double sinkW){ double dw=g->v[i].weight; if(dw>0) sourceW+=dw; else sinkW-=dw; g->v[i].weight=sourceW-sinkW; }
static void gc_orphan(GcGraph *g, GcVtx *v){ g->orphans[g->no++]=v; v->parent=-2; }
static int gc_flow(lua_State *L, GcGraph *g){
    enum { TERMINAL=-1, ORPHAN=-2 }; GcVtx stub, *nilNode=&stub, *first=nilNode, *last=nilNode; int curr_ts=0; stub.next=nilNode; GcVtx *vtxPtr=g->v; GcEdge *edgePtr=g->e; long turns=0;
    for(int i=0;i<g->nv;i++){ GcVtx *v=vtxPtr+i; v->ts=0; if(v->weight!=0){ last=last->next=v; v->dist=1; v->parent=TERMINAL; v->t=v->weight<0; } else v->parent=0; }
    first=first->next; last->next=nilNode; nilNode->next=0;
    for(;;){
        GcVtx *v, *u; int e0=-1, ei=0, ej=0; double minWeight, weight; unsigned char vt;
        if(!(++turns&255) && moc_img_stop()) return moc_img_stop_error(L);
        while(first!=nilNode){
            v=first;
            if(v->parent){
                vt=v->t;
                for(ei=v->first;ei!=0;ei=edgePtr[ei].next){
                    if(edgePtr[ei^vt].weight==0) continue;
                    u=vtxPtr+edgePtr[ei].dst;
                    if(!u->parent){ u->t=vt; u->parent=ei^1; u->ts=v->ts; u->dist=v->dist+1; if(!u->next){ u->next=nilNode; last=last->next=u; } continue; }
                    if(u->t!=vt){ e0=ei^vt; break; }
                    if(u->dist>v->dist+1 && u->ts<=v->ts){ u->parent=ei^1; u->ts=v->ts; u->dist=v->dist+1; }
                }
                if(e0>0) break;
            }
            first=first->next; v->next=0;
        }
        if(e0<=0) break;
        minWeight=edgePtr[e0].weight;
        for(int k=1;k>=0;k--){
            for(v=vtxPtr+edgePtr[e0^k].dst;;v=vtxPtr+edgePtr[ei].dst){ if((ei=v->parent)<0) break; weight=edgePtr[ei^k].weight; minWeight=minWeight<weight?minWeight:weight; }
            weight=fabs(v->weight); minWeight=minWeight<weight?minWeight:weight;
        }
        if(!(minWeight>0)) return SAYS(L,"imgproc/src/gcgraph.hpp",260,"minWeight > 0","maxFlow");
        edgePtr[e0].weight-=minWeight; edgePtr[e0^1].weight+=minWeight;
        for(int k=1;k>=0;k--){
            for(v=vtxPtr+edgePtr[e0^k].dst;;v=vtxPtr+edgePtr[ei].dst){ if((ei=v->parent)<0) break; edgePtr[ei^(k^1)].weight+=minWeight; if((edgePtr[ei^k].weight-=minWeight)==0) gc_orphan(g,v); }
            v->weight=v->weight+minWeight*(1-k*2);
            if(v->weight==0) gc_orphan(g,v);
        }
        curr_ts++;
        while(g->no){
            GcVtx *v2=g->orphans[--g->no]; int d, minDist=INT_MAX; e0=0; vt=v2->t;
            for(ei=v2->first;ei!=0;ei=edgePtr[ei].next){
                if(edgePtr[ei^(vt^1)].weight==0) continue;
                u=vtxPtr+edgePtr[ei].dst;
                if(u->t!=vt || u->parent==0) continue;
                for(d=0;;){
                    if(u->ts==curr_ts){ d+=u->dist; break; }
                    ej=u->parent; d++;
                    if(ej<0){ if(ej==ORPHAN) d=INT_MAX-1; else { u->ts=curr_ts; u->dist=1; } break; }
                    u=vtxPtr+edgePtr[ej].dst;
                }
                if(++d<INT_MAX){
                    if(d<minDist){ minDist=d; e0=ei; }
                    for(u=vtxPtr+edgePtr[ei].dst;u->ts!=curr_ts;u=vtxPtr+edgePtr[u->parent].dst){ u->ts=curr_ts; u->dist=--d; }
                }
            }
            if((v2->parent=e0)>0){ v2->ts=curr_ts; v2->dist=minDist; continue; }
            v2->ts=0;
            for(ei=v2->first;ei!=0;ei=edgePtr[ei].next){
                u=vtxPtr+edgePtr[ei].dst; ej=u->parent;
                if(u->t!=vt || !ej) continue;
                if(edgePtr[ei^(vt^1)].weight && !u->next){ u->next=nilNode; last=last->next=u; }
                if(ej>0 && vtxPtr+edgePtr[ej].dst==v2) gc_orphan(g,u);
            }
        }
    }
    return 0;
}
/* (bytes of three channels, mask of bytes | false, x, y, width, height, rounds) -> mask, background model, foreground model (1 x 65 float64 each).
   With a mask its values (0 background, 1 foreground, 2 and 3 probably so) start the search; without one everything outside the rectangle is background. */
static int o_grabcut(lua_State *L){
    Mat *img=mat(L,1); if(img->type!=U8 || img->ch!=3) return luaL_argerror(L,1,"three channels of bytes expected");
    int w=img->cols, h=img->rows, rounds=(int)luaL_checkinteger(L,7); size_t n=(size_t)w*(size_t)h; const unsigned char *px=img->data;
    Mat *given=lua_toboolean(L,2)?bytes1(L,2):NULL; lua_settop(L,7);
    Mat *mask=mat_new(L,h,w,1,U8), *bm=mat_new(L,1,65,1,F64), *fm=mat_new(L,1,65,1,F64);       /* 8, 9, 10 */
    memset(bm->data,0,65*sizeof(double)); memset(fm->data,0,65*sizeof(double));
    Gmm bgd, fgd; gmm_open(L,&bgd,(double*)(void*)bm->data); gmm_open(L,&fgd,(double*)(void*)fm->data);
    if(given){
        if(given->cols!=w || given->rows!=h) return luaL_argerror(L,2,"mask must have as many rows and cols as img");
        for(size_t i=0;i<n;i++) if(given->data[i]>3) return luaL_argerror(L,2,"mask element value must be equal GC_BGD or GC_FGD or GC_PR_BGD or GC_PR_FGD");
        memcpy(mask->data,given->data,n);
    } else {
        lua_Integer rx=luaL_checkinteger(L,3), ry=luaL_checkinteger(L,4), rw=luaL_checkinteger(L,5), rh=luaL_checkinteger(L,6);
        memset(mask->data,0,n); if(rx<0) rx=0; if(ry<0) ry=0; if(rw>w-rx) rw=w-rx; if(rh>h-ry) rh=h-ry;
        for(lua_Integer y=ry;y<ry+rh;y++) for(lua_Integer x=rx;x<rx+rw;x++) mask->data[(size_t)y*(size_t)w+(size_t)x]=3;
    }
    int *comp=(int*)room(L,n*sizeof(int));
    {   /* the two models start from k-means of the colours on each side */
        float *bs=(float*)room(L,n*3*sizeof(float)), *fs=(float*)room(L,n*3*sizeof(float)), *work=(float*)room(L,n*3*sizeof(float)); int *bl=(int*)room(L,n*sizeof(int)), *fl=(int*)room(L,n*sizeof(int)); int nb=0, nf=0;
        for(size_t i=0;i<n;i++){ float *d; if(mask->data[i]==0 || mask->data[i]==2) d=bs+3*(size_t)nb++; else d=fs+3*(size_t)nf++; d[0]=px[3*i]; d[1]=px[3*i+1]; d[2]=px[3*i+2]; }
        if(!nb || !nf) return SAYS(L,"imgproc/src/grabcut.cpp",385,"!bgdSamples.empty() && !fgdSamples.empty()","initGMMs");
        uint64_t *rng=rng_of(L);
        kmeans3(L,bs,nb,nb<GC_K?nb:GC_K,bl,rng,10,work); kmeans3(L,fs,nf,nf<GC_K?nf:GC_K,fl,rng,10,work);
        gmm_begin(&bgd); for(int i=0;i<nb;i++){ double c[3]={bs[3*i],bs[3*i+1],bs[3*i+2]}; gmm_add(&bgd,bl[i],c); } gmm_end(L,&bgd);
        gmm_begin(&fgd); for(int i=0;i<nf;i++){ double c[3]={fs[3*i],fs[3*i+1],fs[3*i+2]}; gmm_add(&fgd,fl[i],c); } gmm_end(L,&fgd);
        lua_pop(L,5);
    }
    if(rounds>0){
        const double gamma=50, lambda=9*gamma, gammaDivSqrt2=gamma/sqrtf(2.0f); double beta=0;
        for(int y=0;y<h;y++) for(int x=0;x<w;x++){ const unsigned char *c=px+3*((size_t)y*(size_t)w+(size_t)x);
            if(x>0) beta+=gc_diff2(c,c-3);
            if(y>0 && x>0) beta+=gc_diff2(c,c-3*(size_t)w-3);
            if(y>0) beta+=gc_diff2(c,c-3*(size_t)w);
            if(y>0 && x<w-1) beta+=gc_diff2(c,c-3*(size_t)w+3); }
        if(beta<=DBL_EPSILON) beta=0; else beta=1.f/(2*beta/(4*w*h-3*w-3*h+2));
        double *W=(double*)room(L,n*4*sizeof(double));                           /* left, up-left, up, up-right */
        for(int y=0;y<h;y++) for(int x=0;x<w;x++){ size_t at=(size_t)y*(size_t)w+(size_t)x; const unsigned char *c=px+3*at; double *o=W+4*at;
            o[0]=x-1>=0?gamma*exp(-beta*gc_diff2(c,c-3)):0;
            o[1]=x-1>=0 && y-1>=0?gammaDivSqrt2*exp(-beta*gc_diff2(c,c-3*(size_t)w-3)):0;
            o[2]=y-1>=0?gamma*exp(-beta*gc_diff2(c,c-3*(size_t)w)):0;
            o[3]=x+1<w && y-1>=0?gammaDivSqrt2*exp(-beta*gc_diff2(c,c-3*(size_t)w+3)):0; }
        GcGraph g; int edges=2*(4*w*h-3*(w+h)+2)+2; g.v=(GcVtx*)room(L,n*sizeof(GcVtx)); g.e=(GcEdge*)room(L,(size_t)(edges>4?edges:4)*sizeof(GcEdge)); g.orphans=(GcVtx**)room(L,(n+1)*4*sizeof(GcVtx*));
        for(int it=0;it<rounds;it++){
            if(moc_img_stop()) return moc_img_stop_error(L);
            for(size_t i=0;i<n;i++){ double c[3]={px[3*i],px[3*i+1],px[3*i+2]}; comp[i]=mask->data[i]==0 || mask->data[i]==2?gmm_which(&bgd,c):gmm_which(&fgd,c); }
            gmm_begin(&bgd); gmm_begin(&fgd);
            for(int ci=0;ci<GC_K;ci++) for(size_t i=0;i<n;i++) if(comp[i]==ci){ double c[3]={px[3*i],px[3*i+1],px[3*i+2]}; if(mask->data[i]==0 || mask->data[i]==2) gmm_add(&bgd,ci,c); else gmm_add(&fgd,ci,c); }
            gmm_end(L,&bgd); gmm_end(L,&fgd);
            memset(g.v,0,n*sizeof(GcVtx)); g.nv=(int)n; g.ne=0; g.no=0; memset(g.e,0,2*sizeof(GcEdge));
            for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int vtx=y*w+x; double c[3]={px[3*(size_t)vtx],px[3*(size_t)vtx+1],px[3*(size_t)vtx+2]}, fromSource, toSink; unsigned char mv=mask->data[vtx];
                if(mv==2 || mv==3){ fromSource=-log(gmm_all(&bgd,c)); toSink=-log(gmm_all(&fgd,c)); } else if(mv==0){ fromSource=0; toSink=lambda; } else { fromSource=lambda; toSink=0; }
                gc_term(&g,vtx,fromSource,toSink); const double *o=W+4*(size_t)vtx;
                if(x>0) gc_edges(&g,vtx,vtx-1,o[0],o[0]);
                if(x>0 && y>0) gc_edges(&g,vtx,vtx-w-1,o[1],o[1]);
                if(y>0) gc_edges(&g,vtx,vtx-w,o[2],o[2]);
                if(x<w-1 && y>0) gc_edges(&g,vtx,vtx-w+1,o[3],o[3]); }
            if(g.ne==0) return SAYS(L,"imgproc/src/gcgraph.hpp",156,"!edges.empty()","maxFlow");
            gc_flow(L,&g);
            for(size_t i=0;i<n;i++) if(mask->data[i]==2 || mask->data[i]==3) mask->data[i]=g.v[i].t==0?3:2;
        }
    }
    lua_settop(L,10); return 3;
}

/* ---------- aruco: what a candidate square holds (contrib aruco.cpp: _extractBits, _identifyOneCandidate; dictionary.cpp: identify) ---------- */
#include "../../third_party/opencv/aruco_dictionaries.h"
typedef struct { const char *name; const unsigned char *bytes; int nbytes, size, count, correction; } ArucoDict;
#define AR(name, table, size, count, fix) { name, &table[0][0], (int)sizeof table[0], size, count, fix }
static const ArucoDict ARUCO[]={
    AR("4x4_50",MOC_ARUCO_4X4_1000,4,50,1), AR("4x4_100",MOC_ARUCO_4X4_1000,4,100,1), AR("4x4_250",MOC_ARUCO_4X4_1000,4,250,1), AR("4x4_1000",MOC_ARUCO_4X4_1000,4,1000,0),
    AR("5x5_50",MOC_ARUCO_5X5_1000,5,50,3), AR("5x5_100",MOC_ARUCO_5X5_1000,5,100,3), AR("5x5_250",MOC_ARUCO_5X5_1000,5,250,2), AR("5x5_1000",MOC_ARUCO_5X5_1000,5,1000,2),
    AR("6x6_50",MOC_ARUCO_6X6_1000,6,50,6), AR("6x6_100",MOC_ARUCO_6X6_1000,6,100,5), AR("6x6_250",MOC_ARUCO_6X6_1000,6,250,5), AR("6x6_1000",MOC_ARUCO_6X6_1000,6,1000,4),
    AR("7x7_50",MOC_ARUCO_7X7_1000,7,50,9), AR("7x7_100",MOC_ARUCO_7X7_1000,7,100,8), AR("7x7_250",MOC_ARUCO_7X7_1000,7,250,8), AR("7x7_1000",MOC_ARUCO_7X7_1000,7,1000,6),
    AR("aruco_original",MOC_ARUCO_ARUCO,5,1024,0), AR("apriltag_16h5",MOC_ARUCO_APRILTAG_16h5,4,30,0), AR("apriltag_36h11",MOC_ARUCO_APRILTAG_36h11,6,587,0) };
#undef AR
static int bits64(uint64_t v){ int n=0; while(v){ v&=v-1; n++; } return n; }
static uint64_t aruco_turn(uint64_t c, int n){ uint64_t o=0; for(int y=0;y<n;y++) for(int x=0;x<n;x++) o=o<<1|((c>>(n*n-1-(x*n+(n-1-y))))&1); return o; }      /* the next rotation of the tables: bit (y, x) <- bit (x, n - 1 - y) */
/* cv::getPerspectiveTransform (LU with the largest pivot) for src -> the square of side S, inverted as cv::invert does a 3 x 3 matrix: M maps the square back to the picture; 0 when there is none */
static int aruco_map(const float *src, int S, double *M){
    const float dst[8]={0,0,(float)S-1,0,(float)S-1,(float)S-1,0,(float)S-1}; double A[8][8], b[8], T[9];
    for(int i=0;i<4;i++){
        A[i][0]=A[i+4][3]=src[2*i]; A[i][1]=A[i+4][4]=src[2*i+1]; A[i][2]=A[i+4][5]=1; A[i][3]=A[i][4]=A[i][5]=A[i+4][0]=A[i+4][1]=A[i+4][2]=0;
        A[i][6]=-src[2*i]*dst[2*i]; A[i][7]=-src[2*i+1]*dst[2*i]; A[i+4][6]=-src[2*i]*dst[2*i+1]; A[i+4][7]=-src[2*i+1]*dst[2*i+1]; b[i]=dst[2*i]; b[i+4]=dst[2*i+1];
    }
    for(int i=0;i<8;i++){
        int k=i; for(int j=i+1;j<8;j++) if(fabs(A[j][i])>fabs(A[k][i])) k=j;
        if(fabs(A[k][i])<DBL_EPSILON*100){ memset(b,0,sizeof b); break; }       /* no solution: the library goes on with zeros */
        if(k!=i){ for(int j=i;j<8;j++){ double t=A[i][j]; A[i][j]=A[k][j]; A[k][j]=t; } double t=b[i]; b[i]=b[k]; b[k]=t; }
        double d=-1/A[i][i];
        for(int j=i+1;j<8;j++){ double alpha=A[j][i]*d; for(k=i+1;k<8;k++) A[j][k]+=alpha*A[i][k]; b[j]+=alpha*b[i]; }
        if(i==7) for(int r=7;r>=0;r--){ double s=b[r]; for(k=r+1;k<8;k++) s-=A[r][k]*b[k]; b[r]=s/A[r][r]; }
    }
    memcpy(T,b,sizeof b); T[8]=1.;
#define m(r, c) T[(r)*3+(c)]
    double d=m(0,0)*(m(1,1)*m(2,2)-m(1,2)*m(2,1))-m(0,1)*(m(1,0)*m(2,2)-m(1,2)*m(2,0))+m(0,2)*(m(1,0)*m(2,1)-m(1,1)*m(2,0));
    if(d==0.) return 0;
    d=1./d;
    M[0]=(m(1,1)*m(2,2)-m(1,2)*m(2,1))*d; M[1]=(m(0,2)*m(2,1)-m(0,1)*m(2,2))*d; M[2]=(m(0,1)*m(1,2)-m(0,2)*m(1,1))*d;
    M[3]=(m(1,2)*m(2,0)-m(1,0)*m(2,2))*d; M[4]=(m(0,0)*m(2,2)-m(0,2)*m(2,0))*d; M[5]=(m(0,2)*m(1,0)-m(0,0)*m(1,2))*d;
    M[6]=(m(1,0)*m(2,1)-m(1,1)*m(2,0))*d; M[7]=(m(0,1)*m(2,0)-m(0,0)*m(2,1))*d; M[8]=(m(0,0)*m(1,1)-m(0,1)*m(1,0))*d;
#undef m
    return 1;
}
static int clamp_int(double v){ return v<=(double)INT_MIN?INT_MIN:v>=(double)INT_MAX?INT_MAX:cv_round(v); }
/* (gray, { x1, y1, ... x4, y4 }, dictionary) -> number of the marker from 0, rotation | nothing */
static int o_aruco_id(lua_State *L){
    enum { CELL=4 }; Mat *g=bytes1(L,1); luaL_checktype(L,2,LUA_TTABLE); const ArucoDict *D=NULL; const char *name=luaL_checkstring(L,3); float c[8];
    for(size_t i=0;i<sizeof ARUCO/sizeof *ARUCO;i++) if(!strcmp(ARUCO[i].name,name)) D=ARUCO+i;
    if(!D) return luaL_argerror(L,3,"unknown dictionary");
    for(int i=0;i<8;i++){ lua_rawgeti(L,2,i+1); c[i]=(float)lua_tonumber(L,-1); lua_pop(L,1); }
    int n=D->size, B=n+2, S=B*CELL; unsigned char img[36*36], bits[9*9]; double M[9]; memset(img,0,sizeof img);
    if(aruco_map(c,S,M)){                                                      /* cv::warpPerspective with INTER_NEAREST, outside the picture 0; the library works on blocks of at most 16 rows */
        int bh0=16<S?16:S;
        for(int y=0;y<S;y+=bh0) for(int y1=0;y1<bh0 && y+y1<S;y1++){
            int x=0; double X0=M[0]*x+M[1]*(y+y1)+M[2], Y0=M[3]*x+M[4]*(y+y1)+M[5], W0=M[6]*x+M[7]*(y+y1)+M[8];
            for(int x1=0;x1<S;x1++){
                double W=W0+M[6]*x1; W=W?1./W:0;
                double fX=(X0+M[0]*x1)*W, fY=(Y0+M[3]*x1)*W; int X=clamp_int(fX), Y=clamp_int(fY);
                X=X<SHRT_MIN?SHRT_MIN:X>SHRT_MAX?SHRT_MAX:X; Y=Y<SHRT_MIN?SHRT_MIN:Y>SHRT_MAX?SHRT_MAX:Y;
                if(X>=0 && Y>=0 && X<g->cols && Y<g->rows) img[(y+y1)*S+x1]=g->data[(size_t)Y*(size_t)g->cols+(size_t)X];
            }
        }
    }
    {   /* a square without contrast is all dark or all light; otherwise Otsu's threshold and the majority of each cell */
        int lo=CELL/2, hi=S-CELL/2, count=(hi-lo)*(hi-lo); long sum=0, sq=0; for(int y=lo;y<hi;y++) for(int x=lo;x<hi;x++){ int v=img[y*S+x]; sum+=v; sq+=v*v; }
        double scale=1./count, mean=sum*scale, var=sq*scale-mean*mean, dev=sqrt(var>0.?var:0.);
        if(dev<5.0) memset(bits,mean>127,sizeof bits);
        else {
            int h[256]={0}; for(int i=0;i<S*S;i++) h[img[i]]++;
            double mu=0, sc=1./(S*S); for(int i=0;i<256;i++) mu+=i*(double)h[i];
            mu*=sc; double mu1=0, q1=0, max_sigma=0, max_val=0;
            for(int i=0;i<256;i++){
                double p_i, q2, mu2, sigma; p_i=h[i]*sc; mu1*=q1; q1+=p_i; q2=1.-q1;
                if((q1<q2?q1:q2)<FLT_EPSILON || (q1>q2?q1:q2)>1.-FLT_EPSILON) continue;
                mu1=(mu1+i*p_i)/q1; mu2=(mu-q1*mu1)/q2; sigma=q1*q2*(mu1-mu2)*(mu1-mu2);
                if(sigma>max_sigma){ max_sigma=sigma; max_val=i; }
            }
            int t=(int)max_val;
            for(int y=0;y<B;y++) for(int x=0;x<B;x++){ int nz=0; for(int v=0;v<CELL;v++) for(int u=0;u<CELL;u++) nz+=img[(y*CELL+v)*S+x*CELL+u]>t; bits[y*B+x]=nz>CELL*CELL/2; }
        }
    }
    int errors=0; for(int y=0;y<B;y++){ errors+=bits[y*B]!=0; errors+=bits[y*B+B-1]!=0; } for(int x=1;x<B-1;x++){ errors+=bits[x]!=0; errors+=bits[(B-1)*B+x]!=0; }
    if(errors>(int)(n*n*0.35)) return 0;
    uint64_t cand[4]; cand[0]=0; for(int y=0;y<n;y++) for(int x=0;x<n;x++) cand[0]=cand[0]<<1|bits[(y+1)*B+x+1];
    cand[3]=aruco_turn(cand[0],n); cand[2]=aruco_turn(cand[3],n); cand[1]=aruco_turn(cand[2],n);   /* the distance to a marker turned r times = that of the candidate turned back r times */
    int most=(int)((double)D->correction*0.6);
    for(int m=0;m<D->count;m++){
        const unsigned char *q=D->bytes+(size_t)m*(size_t)D->nbytes; uint64_t code=0; for(int k=0;k<D->nbytes;k++){ int cnt=8*(k+1)<=n*n?8:n*n-8*k; code=code<<cnt|q[k]; }
        int best=n*n+1, rot=-1; for(int r=0;r<4;r++){ int d=bits64(code^cand[r]); if(d<best){ best=d; rot=r; } }
        if(best<=most){ lua_pushinteger(L,m); lua_pushinteger(L,rot); return 2; }
    }
    return 0;
}

static const luaL_Reg O[]={ {"lsd",o_lsd}, {"grabcut",o_grabcut}, {"aruco_id",o_aruco_id}, {NULL,NULL} };
extern int moc_load_compat_image_cv_obj(lua_State *L);
/* (E, P): called by image_cv.lua with its table (E.K: the kernels of image_cv.c) and what a script gets; the natives go to E.O, then image_cv_obj.lua adds the functions to P. */
int moc_image_cv_obj(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,2); lua_newtable(L); lua_getfield(L,1,"K"); lua_getfield(L,-1,"new"); lua_remove(L,-2); luaL_setfuncs(L,O,1); lua_setfield(L,1,"O");
    if(moc_load_compat_image_cv_obj(L)) return lua_error(L);
    lua_pushvalue(L,1); lua_pushvalue(L,2); lua_call(L,2,0); return 0;
}
