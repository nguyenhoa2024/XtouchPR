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

static const luaL_Reg O[]={ {"lsd",o_lsd}, {NULL,NULL} };
extern int moc_load_compat_image_cv_obj(lua_State *L);
/* (E, P): called by image_cv.lua with its table (E.K: the kernels of image_cv.c) and what a script gets; the natives go to E.O, then image_cv_obj.lua adds the functions to P. */
int moc_image_cv_obj(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,2); lua_newtable(L); lua_getfield(L,1,"K"); lua_getfield(L,-1,"new"); lua_remove(L,-2); luaL_setfuncs(L,O,1); lua_setfield(L,1,"O");
    if(moc_load_compat_image_cv_obj(L)) return lua_error(L);
    lua_pushvalue(L,1); lua_pushvalue(L,2); lua_call(L,2,0); return 0;
}
