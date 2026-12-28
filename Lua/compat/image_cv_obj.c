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
static Mat *mat(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,"cv.mat"); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); if(m->rows<1 || m->cols<1) luaL_argerror(L,i,"the cv.mat has no elements"); return m; }
static Mat *mat_new(lua_State *L, int rows, int cols, int ch, int type){     /* pushes it; made by image_cv.c (K.new, the upvalue of every function here), where the memory of matrices is counted */
    lua_pushvalue(L,lua_upvalueindex(1)); lua_pushinteger(L,rows); lua_pushinteger(L,cols); lua_pushinteger(L,ch); lua_pushstring(L,TYPE[type]); lua_call(L,4,1); return mat(L,-1);
}
static Mat *bytes1(lua_State *L, int i){ Mat *m=mat(L,i); if(m->type!=U8 || m->ch!=1) luaL_argerror(L,i,"one channel of bytes expected"); return m; }
static void *room(lua_State *L, size_t n){ return lua_newuserdatauv(L,n?n:1,0); }        /* memory that goes with the Lua stack, also when an error is thrown */
extern int moc_img_stop(void);                                               /* the script was asked to stop */
extern int moc_img_stop_error(lua_State *L);
/* the same where one round can be a lot of work: `done` adds up the steps since the last look */
static void toil(lua_State *L, double *done, double steps){ if((*done+=steps)>=3e7){ *done=0; if(moc_img_stop()) moc_img_stop_error(L); } }
#define STOP_AT(L, i, mask) do { if(!((i)&(mask)) && moc_img_stop()) moc_img_stop_error(L); } while(0)
#define SAYS(L, file, line, what, fn) (lua_pushliteral(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/" file ":" #line ": error: (-215:Assertion failed) " what " in function '" fn "'\n"), lua_error(L))      /* no position in front, as the original (2026-12-26) */
static int cv_round(double v){ return (int)lrint(v); }                       /* cvRound: to the even number */
static int reflect101(int p, int n){ if((unsigned)p<(unsigned)n) return p; if(n==1) return 0; int t=2*n-2; p%=t; if(p<0) p+=t; return p<n?p:t-p; }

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
static void blur_bytes(lua_State *L, const unsigned char *s, int w, int h, unsigned char *d, int n, double sigma, uint32_t *tmp, int *k, double *t){      /* k, t: room for n */
#pragma STDC FP_CONTRACT OFF
    int half=n/2, sum=0; double done=0, all=0, err=0, scale=-0.5/(sigma*sigma);
    for(int i=0;i<n;i++){ double x=i-(n-1)*0.5; t[i]=exp(scale*x*x); all+=t[i]; }
    all=1.0/all;
    for(int i=0;i<half;i++){ double v=t[i]*all*256+err; int r=cv_round(v); err=v-r; k[i]=k[n-1-i]=r; sum+=r; }
    k[half]=256-2*sum;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ if(!x) toil(L,&done,(double)w*n*2); uint32_t a=0; for(int i=0;i<n;i++) a+=(uint32_t)k[i]*s[(size_t)y*(size_t)w+(size_t)reflect101(x+i-half,w)]; tmp[(size_t)y*(size_t)w+(size_t)x]=a>65535?65535:a; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ if(!x) toil(L,&done,(double)w*n*4); uint64_t a=0; for(int i=0;i<n;i++) a+=(uint64_t)k[i]*tmp[(size_t)reflect101(y+i-half,h)*(size_t)w+(size_t)x]; a=(a+32768)>>16; d[(size_t)y*(size_t)w+(size_t)x]=(unsigned char)(a>255?255:a); }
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

/* ---------- line segments: cv::LineSegmentDetector with its defaults (refine LSD_REFINE_STD and scale 0.8 can be given; sigma scale 0.6, quant 2, angle 22.5, density 0.7, 1024 bins) ---------- */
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
/* LSD_REFINE_ADV: how unlikely the rectangle is by chance (-log10 of the number of false alarms, asked to be above 0), and the attempts to make a poor one better */
static double lsd_log_gamma(double x){
    if(x>15.0) return 0.918938533204673+(x-0.5)*log(x)-x+0.5*x*log(x*sinh(1/x)+1/(810.0*pow(x,6.0)));
    static const double q[7]={75122.6331530,80916.6278952,36308.2951477,8687.24529705,1168.92649479,83.8676043424,2.50662827511};
    double a=(x+0.5)*log(x+5.5)-(x+5.5), b=0; for(int n=0;n<7;n++){ a-=log(x+(double)n); b+=q[n]*pow(x,(double)n); } return a+log(b);
}
static double lsd_nfa(int n, int k, double p, double log_nt){
    if(n==0 || k==0) return -log_nt;
    if(n==k) return -log_nt-(double)n*log10(p);
    double p_term=p/(1-p), log1term=lsd_log_gamma((double)n+1)-lsd_log_gamma((double)k+1)-lsd_log_gamma((double)(n-k)+1)+(double)k*log(p)+(double)(n-k)*log(1.0-p), term=exp(log1term);
    if(lsd_equal(term,0)) return k>n*p?-log1term/2.30258509299404568402-log_nt:-log_nt;
    double bin_tail=term;
    for(int i=k+1;i<=n;i++){ double bin_term=(double)(n-i+1)/(double)i, mult_term=bin_term*p_term; term*=mult_term; bin_tail+=term;
        if(bin_term<1){ double err=term*((1-pow(mult_term,(double)(n-i+1)))/(1-mult_term)-1); if(err<0.1*fabs(-log10(bin_tail)-log_nt)*bin_tail) break; } }
    return -log10(bin_tail)-log_nt;
}
typedef struct { double x, y; } LsdPoint;
static double lsd_slope(LsdPoint a, LsdPoint b){ return (int)ceil(b.y)!=(int)ceil(a.y)?(b.x-a.x)/(b.y-a.y):0; }
static double lsd_rect_nfa(const Lsd *s, const LsdRect *r, double log_nt){
    double half=r->width/2.0, dyhw=r->dy*half, dxhw=r->dx*half; int total=0, good=0, first=0;
    LsdPoint v[4]={{r->x1-dyhw,r->y1+dxhw},{r->x2-dyhw,r->y2+dxhw},{r->x2+dyhw,r->y2-dxhw},{r->x1+dyhw,r->y1-dxhw}}, o[4];
    for(int i=1;i<4;i++) if(v[i].y==v[first].y?v[i].x<v[first].x:v[i].y<v[first].y) first=i;
    for(int i=0;i<4;i++) o[i]=v[(i+first)%4];
    double fl=lsd_slope(o[0],o[1]), sl=lsd_slope(o[1],o[2]), fr=lsd_slope(o[0],o[3]), sr=lsd_slope(o[3],o[2]);
    for(int y=(int)ceil(o[0].y);y<=(int)ceil(o[2].y);y++){
        if(y<0 || y>=s->h) continue;
        double left=y<=(int)ceil(o[1].y)?o[0].x+(y-o[0].y)*fl:o[1].x+(y-o[1].y)*sl, right=y<(int)ceil(o[3].y)?o[0].x+(y-o[0].y)*fr:o[3].x+(y-o[3].y)*sr;
        for(int x=(int)ceil(left);x<=(int)right;x++){ if(x<0 || x>=s->w) continue; ++total; if(lsd_aligned(s,x,y,r->theta,r->prec)) ++good; }
    }
    return lsd_nfa(total,good,r->p,log_nt);
}
static double lsd_improve(const Lsd *s, LsdRect *rec, double log_nt){
    const double delta=0.5, delta_2=delta/2.0; double best=lsd_rect_nfa(s,rec,log_nt);
    for(int step=0;step<5 && !(best>0);step++){                              /* finer precision, narrower, narrower from one side, from the other side, finer precision again */
        LsdRect r=*rec;
        for(int n=0;n<5;n++){
            if(step>0 && !(r.width-delta>=0.5)) continue;
            if(step==0 || step==4){ r.p/=2; r.prec=r.p*PI; } else r.width-=delta;
            if(step==2){ r.x1+=-r.dy*delta_2; r.y1+=r.dx*delta_2; r.x2+=-r.dy*delta_2; r.y2+=r.dx*delta_2; }
            if(step==3){ r.x1-=-r.dy*delta_2; r.y1-=r.dx*delta_2; r.x2-=-r.dy*delta_2; r.y2-=r.dx*delta_2; }
            double q=lsd_rect_nfa(s,&r,log_nt); if(q>best){ *rec=r; best=q; }
        }
    }
    return best;
}
/* (one channel of bytes, scale > 0, refine: 0 none, 1 standard, 2 advanced) -> { x1, y1, x2, y2, ... } of all segments, single precision */
static int o_lsd(lua_State *L){
    luaL_checkstack(L,40,NULL); Mat *m=bytes1(L,1); const double SCALE=luaL_checknumber(L,2), prec=PI*22.5/180, p=22.5/180, rho=2.0/sin(prec), density_th=0.7; const int bins=1024;
    const lua_Integer refine=luaL_checkinteger(L,3); double fw=m->cols*SCALE, fh=m->rows*SCALE; if(!(fw<32768 && fh<32768)) return luaL_error(L,"scale is too large for this image");
    int w=cv_round(fw), h=cv_round(fh); lua_settop(L,1); lua_newtable(L); if(w<1 || h<1) return SAYS(L,"imgproc/src/resize.cpp",4054,"dsize.area() > 0 || (inv_scale_x > 0 && inv_scale_y > 0)","resize");
    size_t n=(size_t)w*(size_t)h, big=(size_t)m->cols*(size_t)m->rows;
    unsigned char *blur=(unsigned char*)room(L,big), *img=(unsigned char*)room(L,n); uint32_t *tmp=(uint32_t*)room(L,big*sizeof *tmp);
    int *xa=(int*)room(L,sizeof(int)*(size_t)(2*w+2*h));
    if(SCALE==1) memcpy(img,m->data,n);
    else { double sigma=SCALE<1?0.6/SCALE:0.6; int half=(int)ceil(sigma*sqrt(2*3.0*log(10.0))), size=1+2*half; double *t=(double*)room(L,(size_t)size*sizeof *t); int *k=(int*)room(L,(size_t)size*sizeof *k); blur_bytes(L,m->data,m->cols,m->rows,blur,size,sigma,tmp,k,t); lua_pop(L,2); }
    if(SCALE!=1) resize_exact(blur,m->cols,m->rows,img,w,h,1.0/SCALE,xa,xa+w,xa+2*w,xa+2*w+h);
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
        if(refine>0 && !lsd_refine(&s,reg_angle,prec,p,&r,density_th)) continue;
        if(refine>1 && !(lsd_improve(&s,&r,log_nt)>0)) continue;
        r.x1+=0.5; r.y1+=0.5; r.x2+=0.5; r.y2+=0.5; if(SCALE!=1){ r.x1/=SCALE; r.y1/=SCALE; r.x2/=SCALE; r.y2/=SCALE; }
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
/* (bytes of three channels, mask of bytes | false, x, y, width, height, rounds[, mode, background model, foreground model]) -> mask, background model, foreground model (1 x 65 float64 each).
   With a mask its values (0 background, 1 foreground, 2 and 3 probably so) start the search; without one everything outside the rectangle is background. */
static int o_grabcut(lua_State *L){
    luaL_checkstack(L,40,NULL); Mat *img=mat(L,1); if(img->type!=U8 || img->ch!=3) return luaL_argerror(L,1,"three channels of bytes expected");
    int w=img->cols, h=img->rows, rounds=(int)luaL_checkinteger(L,7); size_t n=(size_t)w*(size_t)h; const unsigned char *px=img->data;
    Mat *given=lua_toboolean(L,2)?bytes1(L,2):NULL; double old[2][65]; int mode=(int)luaL_optinteger(L,8,given?1:0);      /* 2: go on with the models that are given; 3: the same, and leave them as they are */
    if(mode>=2) for(int k=0;k<2;k++){ Mat *q=mat(L,9+k); if(q->type!=F64 || q->ch!=1 || q->rows!=1 || q->cols!=65) return SAYS(L,"imgproc/src/grabcut.cpp",100,"_model must have CV_64FC1 type, rows == 1 and cols == 13*componentsCount","GMM"); memcpy(old[k],q->data,sizeof old[k]); }
    lua_settop(L,7);
    Mat *mask=mat_new(L,h,w,1,U8), *bm=mat_new(L,1,65,1,F64), *fm=mat_new(L,1,65,1,F64);       /* 8, 9, 10 */
    if(mode>=2){ memcpy(bm->data,old[0],sizeof old[0]); memcpy(fm->data,old[1],sizeof old[1]); if(mode==3 && rounds>0) rounds=1; } else { memset(bm->data,0,65*sizeof(double)); memset(fm->data,0,65*sizeof(double)); }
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
    if(mode<2){   /* the two models start from k-means of the colours on each side */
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
            if(mode!=3){ gmm_begin(&bgd); gmm_begin(&fgd);
            for(int ci=0;ci<GC_K;ci++) for(size_t i=0;i<n;i++) if(comp[i]==ci){ double c[3]={px[3*i],px[3*i+1],px[3*i+2]}; if(mask->data[i]==0 || mask->data[i]==2) gmm_add(&bgd,ci,c); else gmm_add(&fgd,ci,c); }
            gmm_end(L,&bgd); gmm_end(L,&fgd); }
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
    AR("aruco_original",MOC_ARUCO_ARUCO,5,1024,0), AR("apriltag_16h5",MOC_ARUCO_APRILTAG_16h5,4,30,0), AR("apriltag_25h9",MOC_ARUCO_APRILTAG_25h9,5,35,0), AR("apriltag_36h10",MOC_ARUCO_APRILTAG_36h10,6,2320,0), AR("apriltag_36h11",MOC_ARUCO_APRILTAG_36h11,6,587,0) };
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
/* ---------- cascades of boosted trees over Haar or LBP features (cascadedetect.cpp, cascadedetect.hpp) ---------- */
static void resize_exact2(const unsigned char *s, int sw, int sh, unsigned char *d, int w, int h, int *xa, int *xw, int *ya, int *yw){
#pragma STDC FP_CONTRACT OFF
    double fx=(double)w/(double)sw, fy=(double)h/(double)sh; exact_axis(1.0/fx,sw,w,xa,xw); exact_axis(1.0/fy,sh,h,ya,yw);
    for(int y=0;y<h;y++){ const unsigned char *r0=s+(size_t)ya[y]*(size_t)sw, *r1=s+(size_t)(ya[y]+1<sh?ya[y]+1:ya[y])*(size_t)sw;
        for(int x=0;x<w;x++){ int a=xa[x], b=a+1<sw?a+1:a; uint32_t u=(uint32_t)r0[a]*(uint32_t)(256-xw[x])+(uint32_t)r0[b]*(uint32_t)xw[x], v=(uint32_t)r1[a]*(uint32_t)(256-xw[x])+(uint32_t)r1[b]*(uint32_t)xw[x];
            uint32_t q=(u*(uint32_t)(256-yw[y])+v*(uint32_t)yw[y]+32768)>>16; d[(size_t)y*(size_t)w+(size_t)x]=(unsigned char)(q>255?255:q); } }
}
typedef struct { int x, y, w, h; float weight; } CcRect;
typedef struct { CcRect r[3]; int tilted; } CcHaar;
typedef struct { int left, right, feature; float threshold; } CcNode;
typedef struct { float threshold; int ntrees; } CcStage;
typedef struct { int x, y, w, h; } Box;
typedef struct { Box *v; size_t n, cap; } Boxes;
static void box_add(lua_State *L, Boxes *b, int x, int y, int w, int h){
    if(b->n==b->cap){ size_t cap=b->cap?b->cap*2:256; if(cap>((size_t)1<<23)){ luaL_error(L,"image.cv: too many candidates"); return; } Box *v=(Box*)realloc(b->v,cap*sizeof *v); if(!v){ free(b->v); b->v=NULL; luaL_error(L,"image.cv: out of memory"); return; } b->v=v; b->cap=cap; }
    Box *o=b->v+b->n++; o->x=x; o->y=y; o->w=w; o->h=h;
}
static int box_like(const Box *a, const Box *b, double eps){
    double delta=eps*((a->w<b->w?a->w:b->w)+(a->h<b->h?a->h:b->h))*0.5;
    return abs(a->x-b->x)<=delta && abs(a->y-b->y)<=delta && abs(a->x+a->w-b->x-b->w)<=delta && abs(a->y+a->h-b->y-b->h)<=delta;
}
/* cv::partition: the classes of rectangles that are alike, numbered as the library numbers them; work: 2 * n ints -> number of classes */
static int box_classes(lua_State *L, const Box *v, int n, int *labels, int *work, double eps){
    int *parent=work, *rank=work+n, classes=0; double done=0;
    for(int i=0;i<n;i++){ parent[i]=-1; rank[i]=0; }
    for(int i=0;i<n;i++){
        toil(L,&done,4.0*n); int root=i; while(parent[root]>=0) root=parent[root];
        for(int j=0;j<n;j++){
            if(i==j || !box_like(v+i,v+j,eps)) continue;
            int root2=j; while(parent[root2]>=0) root2=parent[root2];
            if(root2!=root){
                int r1=rank[root], r2=rank[root2];
                if(r1>r2) parent[root2]=root; else { parent[root]=root2; rank[root2]+=r1==r2; root=root2; }
                int k=j, p; while((p=parent[k])>=0){ parent[k]=root; k=p; }
                k=i; while((p=parent[k])>=0){ parent[k]=root; k=p; }
            }
        }
    }
    for(int i=0;i<n;i++){ int root=i; while(parent[root]>=0) root=parent[root]; if(rank[root]>=0) rank[root]=~classes++; labels[i]=~rank[root]; }
    return classes;
}
/* cv::groupRectangles: the mean of each class with more than `least` members that does not lie inside a stronger one; counts (may be NULL): members of each kept class. In place -> how many stay */
static int box_group(lua_State *L, Boxes *b, int least, double eps, int **counts){
    int n=(int)b->n; if(least<=0 || n==0){ if(counts){ *counts=(int*)room(L,sizeof(int)*(size_t)(n+1)); for(int i=0;i<n;i++) (*counts)[i]=1; } return n; }
    int *labels=(int*)room(L,sizeof(int)*(size_t)n*3), classes=box_classes(L,b->v,n,labels,labels+n,eps);
    Box *r=(Box*)room(L,sizeof(Box)*(size_t)classes); int *w=(int*)room(L,sizeof(int)*(size_t)classes*2), kept=0; memset(r,0,sizeof(Box)*(size_t)classes); memset(w,0,sizeof(int)*(size_t)classes*2);
    for(int i=0;i<n;i++){ Box *q=r+labels[i]; q->x+=b->v[i].x; q->y+=b->v[i].y; q->w+=b->v[i].w; q->h+=b->v[i].h; w[labels[i]]++; }
    for(int i=0;i<classes;i++){ float s=1.f/w[i]; r[i].x=(int)lrintf(r[i].x*s); r[i].y=(int)lrintf(r[i].y*s); r[i].w=(int)lrintf(r[i].w*s); r[i].h=(int)lrintf(r[i].h*s); }
    for(int i=0;i<classes;i++){
        Box r1=r[i]; int n1=w[i], j; if(n1<=least) continue;
        for(j=0;j<classes;j++){
            int n2=w[j]; if(j==i || n2<=least) continue;
            Box r2=r[j]; int dx=cv_round(r2.w*eps), dy=cv_round(r2.h*eps);
            if(r1.x>=r2.x-dx && r1.y>=r2.y-dy && r1.x+r1.w<=r2.x+r2.w+dx && r1.y+r1.h<=r2.y+r2.h+dy && (n2>(3>n1?3:n1) || n1<3)) break;
        }
        if(j==classes){ b->v[kept]=r1; w[classes+kept]=n1; kept++; }
    }
    b->n=(size_t)kept; if(counts) *counts=w+classes;
    return kept;
}
static void box_free(Boxes *b){ free(b->v); b->v=NULL; b->n=b->cap=0; }
static int box_gc(lua_State *L){ box_free((Boxes*)lua_touserdata(L,1)); return 0; }
/* a string of structures, copied to memory that is aligned for them */
static const void *packed(lua_State *L, int i, size_t *n){ const char *s=luaL_checklstring(L,i,n); void *d=room(L,*n); memcpy(d,s,*n); lua_replace(L,i); return d; }
static Boxes *box_list(lua_State *L){ Boxes *b=(Boxes*)lua_newuserdatauv(L,sizeof *b,0); memset(b,0,sizeof *b); lua_createtable(L,0,1); lua_pushcfunction(L,box_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2); return b; }

/* (gray, window width, window height, lbp, categories, stages, tree sizes, nodes, subsets, leaves, features, scale factor, least neighbours, min w, min h, max w, max h) -> { x, y, w, h, ... }.
   The tables of the cascade come as strings of the structures above (image_cv_obj.lua makes and checks them: every index is inside its table). */
static int o_cascade(lua_State *L){
    Mat *g=bytes1(L,1); int W=(int)luaL_checkinteger(L,2), H=(int)luaL_checkinteger(L,3), lbp=lua_toboolean(L,4), ncat=(int)luaL_checkinteger(L,5); size_t ls, lt, ln, lu, ll, lf;
    luaL_checkstack(L,4*1024+64,NULL);
    const CcStage *stages=(const CcStage*)packed(L,6,&ls); const int *trees=(const int*)packed(L,7,&lt); const CcNode *nodes=(const CcNode*)packed(L,8,&ln);
    const int *subsets=(const int*)packed(L,9,&lu); const float *leaves=(const float*)packed(L,10,&ll); const char *feats=(const char*)packed(L,11,&lf);
    double factor0=luaL_checknumber(L,12); int least=(int)luaL_checkinteger(L,13), minw=(int)luaL_checkinteger(L,14), minh=(int)luaL_checkinteger(L,15), maxw=(int)luaL_checkinteger(L,16), maxh=(int)luaL_checkinteger(L,17);
    int nstages=(int)(ls/sizeof *stages), nfeat=(int)(lf/(lbp?sizeof(Box):sizeof(CcHaar))), subset=(ncat+31)/32, tilted=0, iw=g->cols, ih=g->rows; (void)lt; (void)ln; (void)lu; (void)ll;
    const CcHaar *haar=(const CcHaar*)(const void*)feats; const Box *lb=(const Box*)(const void*)feats;
    if(!(factor0>1) || W<1 || H<1) return luaL_error(L,"image.cv: invalid cascade arguments");
    if(!lbp) for(int i=0;i<nfeat;i++) if(haar[i].tilted) tilted=1;
    lua_settop(L,17); lua_newtable(L); Boxes *found=box_list(L);                  /* 18: the result, 19: the candidates */
    if(maxh==0 || maxw==0){ maxw=iw; maxh=ih; }
    if(ih<H || iw<W) return lua_pushvalue(L,18), 1;
    float all[1024], scales[1024]; int nall=0, ns=0;
    for(double factor=1;nall<1024;factor*=factor0){ int ww=cv_round(W*factor), wh=cv_round(H*factor); if(ww>iw || wh>ih) break; all[nall++]=(float)factor; }
    for(int i=0;i<nall;i++){ int ww=(int)lrintf(W*all[i]), wh=(int)lrintf(H*all[i]); if(ww>maxw || wh>maxh) break; if(ww<minw || wh<minh) continue; scales[ns++]=all[i]; }
    if(ns==0 && nall>0){ int best=0; double bd=0; for(int v=0;v<nall;v++){ int ww=(int)lrintf(W*all[v]), wh=(int)lrintf(H*all[v]); double dw=(double)minw-ww, dh=(double)minh-wh, d=dw*dw+dh*dh; if(v==0 || bd>d){ bd=d; best=v; } } scales[ns++]=all[best]; }
    if(ns==0) return lua_pushvalue(L,18), 1;
    /* every scale: the picture made smaller, its sums over rectangles (and of squares, and over tilted rectangles); the rows of the scales are walked in stripes as the library's loop does */
    typedef struct { int sw, sh, step, ystep, stripe, ww, wh, winw, winh; float scale; uint32_t *sum, *sq; int32_t *tilt; int ext; } Scale;
    Scale *S=(Scale*)room(L,sizeof(Scale)*(size_t)ns); unsigned char *small=(unsigned char*)room(L,(size_t)iw*(size_t)ih+1); int *axes=(int*)room(L,sizeof(int)*(size_t)(2*iw+2*ih+4));
    for(int i=0;i<ns;i++){
        Scale *s=S+i; float sc=scales[i]; s->scale=sc; s->sw=(int)lrintf(iw/sc)+1; s->sh=(int)lrintf(ih/sc)+1; s->ystep=sc>=2?1:2; s->step=s->sw; s->ww=s->sw-W>0?s->sw-W:0; s->wh=s->sh-H>0?s->sh-H:0;
        s->winw=(int)lrintf(W*sc); s->winh=(int)lrintf(H*sc); int w=s->sw-1, h=s->sh-1; size_t n=(size_t)s->sw*(size_t)s->sh;
        if(moc_img_stop()) return moc_img_stop_error(L);
        s->sum=(uint32_t*)room(L,n*sizeof(uint32_t)); s->sq=lbp?NULL:(uint32_t*)room(L,n*sizeof(uint32_t)); s->tilt=NULL; s->ext=0;
        if(w<1 || h<1){ memset(s->sum,0,n*sizeof(uint32_t)); if(s->sq) memset(s->sq,0,n*sizeof(uint32_t)); s->ww=s->wh=0; continue; }
        resize_exact2(g->data,iw,ih,small,w,h,axes,axes+w,axes+2*w,axes+2*w+h);
        for(int x=0;x<s->sw;x++){ s->sum[x]=0; if(s->sq) s->sq[x]=0; }
        for(int y=0;y<h;y++){ uint32_t a=0, q=0; uint32_t *o=s->sum+(size_t)(y+1)*(size_t)s->sw, *p=o-s->sw; o[0]=0; if(s->sq) s->sq[(size_t)(y+1)*(size_t)s->sw]=0;
            for(int x=0;x<w;x++){ uint32_t v=small[(size_t)y*(size_t)w+(size_t)x]; a+=v; q+=v*v; o[x+1]=p[x+1]+a; if(s->sq) s->sq[(size_t)(y+1)*(size_t)s->sw+(size_t)x+1]=s->sq[(size_t)y*(size_t)s->sw+(size_t)x+1]+q; } }
        if(tilted){                                                            /* T(Y, X): the pixels above row Y inside the triangle that points down at column X - 1; columns outside the picture are kept for the recurrence */
            int ext=h+2, tw=s->sw+2*ext; s->ext=ext; s->step=tw; int32_t *T=(int32_t*)room(L,(size_t)tw*(size_t)s->sh*sizeof(int32_t)); s->tilt=T; memset(T,0,(size_t)tw*(size_t)s->sh*sizeof(int32_t));
#define PX(yy, xx) ((yy)>=0 && (xx)>=0 && (xx)<w ? (int32_t)small[(size_t)(yy)*(size_t)w+(size_t)(xx)] : 0)
            for(int Y=1;Y<s->sh;Y++) for(int c=1;c<tw-1;c++){ int X=c-ext; int32_t v=T[(size_t)(Y-1)*(size_t)tw+(size_t)(c-1)]+T[(size_t)(Y-1)*(size_t)tw+(size_t)(c+1)]+PX(Y-1,X-1)+PX(Y-2,X-1); if(Y>=2) v-=T[(size_t)(Y-2)*(size_t)tw+(size_t)c]; T[(size_t)Y*(size_t)tw+(size_t)c]=v; }
#undef PX
        }
    }
    int nstripes=(int)ceil(S[0].ww/32.); for(int i=0;i<ns;i++){ int q=(S[i].wh/S[i].ystep+nstripes-1)/(nstripes>0?nstripes:1); S[i].stripe=(q>1?q:1)*S[i].ystep; }
    const double area=(double)(W-2)*(double)(H-2);
    for(int stripe=0;stripe<nstripes;stripe++) for(int si=0;si<ns;si++){
        const Scale *s=S+si; int y0=stripe*s->stripe, y1=(stripe+1)*s->stripe<s->wh?(stripe+1)*s->stripe:s->wh, sw=s->sw;
        for(int y=y0;y<y1;y+=s->ystep){
            if(moc_img_stop()){ box_free(found); return moc_img_stop_error(L); }
            for(int x=0;x<s->ww;x+=s->ystep){
                const uint32_t *pw=s->sum+(size_t)y*(size_t)sw+(size_t)x; float norm=1.f; int result=1;
#define SUM(p, r) ((int)((p)[(r).x+sw*(r).y]-(p)[(r).x+(r).w+sw*(r).y]-(p)[(r).x+sw*((r).y+(r).h)]+(p)[(r).x+(r).w+sw*((r).y+(r).h)]))
                if(!lbp){
                    const uint32_t *pq=s->sq+(size_t)y*(size_t)sw+(size_t)x; Box nr={1,1,W-2,H-2}; int valsum=SUM(pw,nr); unsigned valsqsum=(unsigned)SUM(pq,nr);
                    double nf=area*valsqsum-(double)valsum*valsum;
                    if(nf>0.){ nf=sqrt(nf); norm=(float)(1./nf); if(!(area*norm<1e-1)) continue; } else continue;
                }
                int nodeOfs=0, leafOfs=0, tree=0;
                for(int st=0;st<nstages && result==1;st++){
                    double sum=0;
                    for(int wi=0;wi<stages[st].ntrees;wi++,tree++){
                        int idx=0, root=nodeOfs, count=trees[tree], turns=0;
                        do {
                            const CcNode *node=nodes+root+idx;
                            if(lbp){
                                const Box *f=lb+node->feature; int o[16], w0=f->w, h0=f->h;
                                for(int r=0;r<4;r++) for(int c=0;c<4;c++) o[r*4+c]=f->x+c*w0+sw*(f->y+r*h0);
#define BLOCK(a, b, c, d) ((int)(pw[o[a]]-pw[o[b]]-pw[o[c]]+pw[o[d]]))
                                int cval=BLOCK(5,6,9,10);
                                int code=(BLOCK(0,1,4,5)>=cval?128:0)|(BLOCK(1,2,5,6)>=cval?64:0)|(BLOCK(2,3,6,7)>=cval?32:0)|(BLOCK(6,7,10,11)>=cval?16:0)|(BLOCK(10,11,14,15)>=cval?8:0)|(BLOCK(9,10,13,14)>=cval?4:0)|(BLOCK(8,9,12,13)>=cval?2:0)|(BLOCK(4,5,8,9)>=cval?1:0);
#undef BLOCK
                                const int *set=subsets+(size_t)(root+idx)*(size_t)subset;
                                idx=(set[code>>5]&(1<<(code&31)))?node->left:node->right;
                            } else {
                                const CcHaar *f=haar+node->feature; int v[3]={0,0,0};
                                if(f->tilted){ const int32_t *pt=s->tilt+(size_t)y*(size_t)s->step+(size_t)(x+s->ext); int tw=s->step;
                                    for(int k=0;k<3;k++){ const CcRect *r=f->r+k; if(k==2 && r->weight==0.0f) break; v[k]=pt[r->x+tw*r->y]-pt[r->x-r->h+tw*(r->y+r->h)]-pt[r->x+r->w+tw*(r->y+r->w)]+pt[r->x+r->w-r->h+tw*(r->y+r->w+r->h)]; } }
                                else for(int k=0;k<3;k++){ const CcRect *r=f->r+k; if(k==2 && r->weight==0.0f) break; v[k]=SUM(pw,*r); }
                                float ret=f->r[0].weight*v[0]+f->r[1].weight*v[1];
                                if(f->r[2].weight!=0.0f) ret+=f->r[2].weight*v[2];
                                double val=ret*norm;
                                idx=val<node->threshold?node->left:node->right;
                            }
                        } while(idx>0 && ++turns<=count);
                        if(idx>0){ box_free(found); return luaL_error(L,"image.cv: the cascade has a tree without end"); }
                        sum+=leaves[leafOfs-idx]; nodeOfs+=count; leafOfs+=count+1;
                    }
                    if(sum<stages[st].threshold) result=-st;
                }
#undef SUM
                if(result>0) box_add(L,found,(int)lrintf(x*s->scale),(int)lrintf(y*s->scale),s->winw,s->winh);
                if(result==0) x+=s->ystep;
            }
        }
    }
    int kept=box_group(L,found,least,0.2,NULL); lua_Integer out=0;
    for(int i=0;i<kept;i++){ Box r=found->v[i]; int x0=r.x>0?r.x:0, y0=r.y>0?r.y:0, x1=r.x+r.w<iw?r.x+r.w:iw, y1=r.y+r.h<ih?r.y+r.h:ih; if(x1<=x0 || y1<=y0) continue;
        lua_pushinteger(L,x0); lua_rawseti(L,18,++out); lua_pushinteger(L,y0); lua_rawseti(L,18,++out); lua_pushinteger(L,x1-x0); lua_rawseti(L,18,++out); lua_pushinteger(L,y1-y0); lua_rawseti(L,18,++out); }
    box_free(found); lua_pushvalue(L,18); return 1;
}

/* ---------- histograms of oriented gradients (objdetect/src/hog.cpp: HOGDescriptor::compute and detectMultiScale without OpenCL) ----------
   The library's arithmetic is single precision and its result depends on where a product and a sum are fused into one rounding. The original runs the arm64 build: the loops written with
   v_float32x4 (four values at a time, the rest of a row by the plain loop) round every operation, v_muladd / v_fma are fused, and in the plain C++ loops clang fuses a * b + c written in one
   expression (-ffp-contract=on). Every such place is written out here with fmaf and the compiler is told not to fuse anything else, so that the PC and the phone give the same bits.
   tests/cvobj compares with OpenCV 3.4.20 built by clang with FMA and four-value vectors. */
#include "../../third_party/opencv/hog_people_detector.h"
typedef struct { int ww, wh, bw, bh, sx, sy, cw, ch, nbins, nlevels, gamma, sign; double sigma, thresh; } HogP;
typedef struct { size_t grad, qangle; int hist[4]; float hw[4]; float gw; } HogPix;
typedef struct { const HogP *p; int gw, gh, offx, offy, c1, c2, c4, nbx, nby, hsize, csx, csy, ccols, crows; float *grad, *cache; unsigned char *qangle, *flags; HogPix *pix; int *ymax; } Hog;
/* hal::fastAtan32f times pi / 180. vec: the four-value code (v_atan_f32), otherwise the plain loop that runs when fewer than eight values are left, where 90 - poly * c is one fused operation */
static float hog_atan(float y, float x, int vec){
#pragma STDC FP_CONTRACT OFF
    static const float p1=0.9997878412794807f*(float)(180/PI), p3=-0.3258083974640975f*(float)(180/PI), p5=0.1555786518463281f*(float)(180/PI), p7=-0.04432655554792128f*(float)(180/PI);
    float ax=fabsf(x), ay=fabsf(y), a, c, c2, poly;
    if(ax>=ay) c=ay/(ax+(float)DBL_EPSILON); else c=ax/(ay+(float)DBL_EPSILON);
    c2=c*c; poly=fmaf(fmaf(fmaf(c2,p7,p5),c2,p3),c2,p1);
    if(ax>=ay) a=poly*c; else if(vec){ a=poly*c; a=90.f-a; } else a=fmaf(-poly,c,90.f);
    if(x<0) a=180.f-a;
    if(y<0) a=360.f-a;
    return a*(float)(PI/180);
}
/* HOGDescriptor::computeGradient: for every pixel of the picture with its margins the gradient's size shared between the two nearest directions, and those two directions.
   maps: gw + gh + 4 ints, dbuf: 4 * gw floats */
static void hog_gradient(const HogP *p, const unsigned char *img, int w, int h, int cn, int padx, int pady, int gw, int gh, float *grad, unsigned char *qangle, int *maps, float *dbuf){
#pragma STDC FP_CONTRACT OFF
    float lut[256]; for(int i=0;i<256;i++) lut[i]=p->gamma?sqrtf((float)i):(float)i;
    int *xmap=maps+1, *ymap=xmap+gw+2, nbins=p->nbins, vend=gw&~3; size_t step=(size_t)w*(size_t)cn;
    for(int x=-1;x<gw+1;x++) xmap[x]=reflect101(x-padx,w)*cn;
    for(int y=-1;y<gh+1;y++) ymap[y]=reflect101(y-pady,h);
    float angleScale=p->sign?(float)(nbins/(2.0*PI)):(float)(nbins/PI), *dx=dbuf, *dy=dbuf+gw, *mag=dbuf+2*(size_t)gw, *ang=dbuf+3*(size_t)gw;
    for(int y=0;y<gh;y++){
        const unsigned char *cur=img+step*(size_t)ymap[y], *prev=img+step*(size_t)ymap[y-1], *next=img+step*(size_t)ymap[y+1];
        float *g=grad+(size_t)y*(size_t)gw*2; unsigned char *q=qangle+(size_t)y*(size_t)gw*2;
        if(cn==1) for(int x=0;x<gw;x++){ int x1=xmap[x]; dx[x]=lut[cur[xmap[x+1]]]-lut[cur[xmap[x-1]]]; dy[x]=lut[next[x1]]-lut[prev[x1]]; }
        else for(int x=0;x<gw;x++){                                             /* of the three colours the one with the largest gradient; which one wins a tie differs between the two loops */
            int x1=xmap[x]; const unsigned char *p2=cur+xmap[x+1], *p0=cur+xmap[x-1]; float ex[3], ey[3], m[3];
            for(int k=0;k<3;k++){ ex[k]=lut[p2[k]]-lut[p0[k]]; ey[k]=lut[next[x1+k]]-lut[prev[x1+k]]; }
            if(x<vend){ for(int k=0;k<3;k++){ float a=ex[k]*ex[k], b=ey[k]*ey[k]; m[k]=a+b; }
                int k=m[2]>m[1]?2:1; if(!((m[2]>m[1]?m[2]:m[1])>m[0])) k=0; dx[x]=ex[k]; dy[x]=ey[k]; }
            else { for(int k=0;k<3;k++) m[k]=fmaf(ex[k],ex[k],ey[k]*ey[k]);
                int k=2; if(m[k]<m[1]) k=1; if(m[k]<m[0]) k=0; dx[x]=ex[k]; dy[x]=ey[k]; }
        }
        /* cartToPolar takes 1024 values at a time; eight or more go through the vector code (the last ones again, from the end) */
        for(int j=0;j<gw;j+=1024){ int len=gw-j<1024?gw-j:1024, vec=len>=8;
            for(int i=j;i<j+len;i++){ mag[i]=sqrtf(fmaf(dx[i],dx[i],dy[i]*dy[i])); ang[i]=hog_atan(dy[i],dx[i],vec); } }
        for(int x=0;x<gw;x++){
            float m=mag[x], a; if(x<vend){ a=angleScale*ang[x]; a=a-0.5f; } else a=fmaf(ang[x],angleScale,-0.5f);
            int hidx=(int)floorf(a); a-=(float)hidx; g[x*2]=m*(1.f-a); g[x*2+1]=m*a;
            if(hidx<0) hidx+=nbins; else if(hidx>=nbins) hidx-=nbins;
            if((unsigned)hidx>=(unsigned)nbins) hidx=0;                         /* cannot happen with finite numbers; the library stops there */
            q[x*2]=(unsigned char)hidx; hidx++; if(hidx>=nbins) hidx=0; q[x*2+1]=(unsigned char)hidx;
        }
    }
}
/* HOGCache::init after the gradients: how every pixel of a block adds to the histograms of the block's cells (pixels that feed one, two and four cells, in that order) */
static void hog_tables(Hog *c, float *weights, float *di){
#pragma STDC FP_CONTRACT OFF
    const HogP *p=c->p; int bw=p->bw, bh=p->bh, raw=bw*bh, nbins=p->nbins, ncx=bw/p->cw, ncy=bh/p->ch; float *dj=di+bh;
    float sigma=(float)(p->sigma>0?p->sigma:(bw+bh)/8.), scale=1.f/(sigma*sigma*2), fbh=bh*0.5f, fbw=bw*0.5f;
    for(int i=0;i<bh;i++){ di[i]=i-fbh; di[i]*=di[i]; }
    for(int j=0;j<bw;j++){ dj[j]=j-fbw; dj[j]*=dj[j]; }
    for(int i=0;i<bh;i++) for(int j=0;j<bw;j++) weights[i*bw+j]=expf(-(di[i]+dj[j])*scale);
    int c1=0, c2=0, c4=0; HogPix *pix=c->pix;
    for(int j=0;j<bw;j++) for(int i=0;i<bh;i++){
        HogPix *d; float cellX=(j+0.5f)/p->cw-0.5f, cellY=(i+0.5f)/p->ch-0.5f; int x0=(int)floorf(cellX), y0=(int)floorf(cellY), x1=x0+1, y1=y0+1; cellX-=x0; cellY-=y0;
        if((unsigned)x0<(unsigned)ncx && (unsigned)x1<(unsigned)ncx){
            if((unsigned)y0<(unsigned)ncy && (unsigned)y1<(unsigned)ncy){ d=pix+raw*2+(c4++);
                d->hist[0]=(x0*ncy+y0)*nbins; d->hw[0]=(1.f-cellX)*(1.f-cellY); d->hist[1]=(x1*ncy+y0)*nbins; d->hw[1]=cellX*(1.f-cellY);
                d->hist[2]=(x0*ncy+y1)*nbins; d->hw[2]=(1.f-cellX)*cellY; d->hist[3]=(x1*ncy+y1)*nbins; d->hw[3]=cellX*cellY; }
            else { d=pix+raw+(c2++); if((unsigned)y0<(unsigned)ncy){ y1=y0; cellY=1.f-cellY; }
                d->hist[0]=(x0*ncy+y1)*nbins; d->hw[0]=(1.f-cellX)*cellY; d->hist[1]=(x1*ncy+y1)*nbins; d->hw[1]=cellX*cellY; d->hist[2]=d->hist[3]=0; d->hw[2]=d->hw[3]=0; }
        } else {
            if((unsigned)x0<(unsigned)ncx){ x1=x0; cellX=1.f-cellX; }
            if((unsigned)y0<(unsigned)ncy && (unsigned)y1<(unsigned)ncy){ d=pix+raw+(c2++);
                d->hist[0]=(x1*ncy+y0)*nbins; d->hw[0]=cellX*(1.f-cellY); d->hist[1]=(x1*ncy+y1)*nbins; d->hw[1]=cellX*cellY; d->hist[2]=d->hist[3]=0; d->hw[2]=d->hw[3]=0; }
            else { d=pix+(c1++); if((unsigned)y0<(unsigned)ncy){ y1=y0; cellY=1.f-cellY; }
                d->hist[0]=(x1*ncy+y1)*nbins; d->hw[0]=cellX*cellY; d->hist[1]=d->hist[2]=d->hist[3]=0; d->hw[1]=d->hw[2]=d->hw[3]=0; }
        }
        d->grad=((size_t)c->gw*(size_t)i+(size_t)j)*2; d->qangle=d->grad; d->gw=weights[i*bw+j];
    }
    for(int j=0;j<c2;j++) pix[j+c1]=pix[j+raw];
    for(int j=0;j<c4;j++) pix[j+c1+c2]=pix[j+raw*2];
    c->c1=c1; c->c2=c1+c2; c->c4=c1+c2+c4;
}
/* The limit of the second normalisation is a static of the library's vector loop: the first object that computes a block in the process sets it for all; the last values of a histogram whose
   length is no multiple of four take their own object's limit. Kept so. */
static float HOG_LIMIT; static int HOG_LIMIT_SET;
static void hog_normalize(const Hog *c, float *hist){
#pragma STDC FP_CONTRACT OFF
    size_t i, sz=(size_t)c->hsize, vend=sz&~(size_t)3; float part[4]={0,0,0,0}, sum, t0, t1;
    for(i=0;i<vend;i+=4) for(int k=0;k<4;k++){ float q=hist[i+k]*hist[i+k]; part[k]=i?part[k]+q:q; }
    t0=part[0]+part[1]; t1=part[2]+part[3]; sum=t0+t1;
    for(;i<sz;i++) sum=fmaf(hist[i],hist[i],sum);
    float scale=1.f/fmaf((float)sz,0.1f,sqrtf(sum)), thresh=(float)c->p->thresh;
    if(!HOG_LIMIT_SET){ HOG_LIMIT=thresh; HOG_LIMIT_SET=1; }
    float limit=HOG_LIMIT;
    for(i=0;i<vend;i+=4) for(int k=0;k<4;k++){ float v=scale*hist[i+k]; v=v<limit?v:limit; float q=v*v; part[k]=i?part[k]+q:q; hist[i+k]=v; }
    t0=part[0]+part[1]; t1=part[2]+part[3]; sum=t0+t1;
    for(;i<sz;i++){ float v=hist[i]*scale; hist[i]=v<thresh?v:thresh; sum=fmaf(hist[i],hist[i],sum); }
    scale=1.f/(sqrtf(sum)+1e-3f);
    for(i=0;i<sz;i++) hist[i]*=scale;
}
/* HOGCache::getBlock with the cache: the histograms of the block whose top left pixel is (x, y) of the picture */
static const float *hog_block(Hog *c, int x, int y){
#pragma STDC FP_CONTRACT OFF
    x+=c->offx; y+=c->offy;
    int cx=x/c->csx, cy=(y/c->csy)%c->crows;
    if(y!=c->ymax[cy]){ memset(c->flags+(size_t)cy*(size_t)c->ccols,0,(size_t)c->ccols); c->ymax[cy]=y; }
    float *hist=c->cache+((size_t)cy*(size_t)c->ccols+(size_t)cx)*(size_t)c->hsize; unsigned char *flag=c->flags+(size_t)cy*(size_t)c->ccols+(size_t)cx;
    if(*flag) return hist;
    *flag=1;
    const float *g=c->grad+((size_t)y*(size_t)c->gw+(size_t)x)*2; const unsigned char *q=c->qangle+((size_t)y*(size_t)c->gw+(size_t)x)*2; const HogPix *pk=c->pix; int k=0;
    memset(hist,0,sizeof(float)*(size_t)c->hsize);
    for(;k<c->c1;k++,pk++){ const float *a=g+pk->grad; const unsigned char *hq=q+pk->qangle; int h0=hq[0], h1=hq[1]; float w=pk->gw*pk->hw[0], *hh=hist+pk->hist[0];
        float t0=fmaf(a[0],w,hh[h0]), t1=fmaf(a[1],w,hh[h1]); hh[h0]=t0; hh[h1]=t1; }
    for(;k<c->c4;k++,pk++){ const float *a=g+pk->grad; const unsigned char *hq=q+pk->qangle; int h0=hq[0], h1=hq[1], cells=k<c->c2?2:4;
        for(int n=0;n<cells;n++){ float w=pk->gw*pk->hw[n], u0=a[0]*w, u1=a[1]*w, *hh=hist+pk->hist[n]; float t0=hh[h0]+u0, t1=hh[h1]+u1; hh[h0]=t0; hh[h1]=t1; } }
    hog_normalize(c,hist);
    return hist;
}
static int gcd_int(int a, int b){ if(a<b){ int t=a; a=b; b=t; } while(b>0){ int r=a%b; a=b; b=r; } return a; }
/* the parameters as image_cv_obj.lua hands them (it has checked them): { window w, h, block w, h, block step x, y, cell w, h, directions, levels, gamma, signed }, sigma, limit */
static void hog_params(lua_State *L, int i, HogP *p){
    int v[12]; luaL_checktype(L,i,LUA_TTABLE); for(int k=0;k<12;k++){ lua_rawgeti(L,i,k+1); v[k]=(int)lua_tointeger(L,-1); lua_pop(L,1); }
    p->ww=v[0]; p->wh=v[1]; p->bw=v[2]; p->bh=v[3]; p->sx=v[4]; p->sy=v[5]; p->cw=v[6]; p->ch=v[7]; p->nbins=v[8]; p->nlevels=v[9]; p->gamma=v[10]; p->sign=v[11]; p->sigma=luaL_checknumber(L,i+1); p->thresh=luaL_checknumber(L,i+2);
    if(p->ww<1 || p->wh<1 || p->bw<1 || p->bh<1 || p->sx<1 || p->sy<1 || p->cw<1 || p->ch<1 || p->nbins<1 || p->nbins>127 || p->bw>p->ww || p->bh>p->wh || p->bw%p->cw || p->bh%p->ch || (p->ww-p->bw)%p->sx || (p->wh-p->bh)%p->sy
        || p->ww>4096 || p->wh>4096 || p->bw>512 || p->bh>512 || (p->bw/p->cw)*(p->bh/p->ch)*p->nbins<4) luaL_error(L,"image.cv: invalid HOG parameters");
}
/* everything one picture size needs, taken once for the largest size (w x h with margins padx, pady on every side); wsx, wsy: the step of the windows */
static void hog_open(lua_State *L, Hog *c, const HogP *p, int w, int h, int padx, int pady, int wsx, int wsy, int **maps, float **dbuf){
    memset(c,0,sizeof *c); c->p=p; c->csx=gcd_int(wsx,p->sx); c->csy=gcd_int(wsy,p->sy); c->nbx=(p->ww-p->bw)/p->sx+1; c->nby=(p->wh-p->bh)/p->sy+1; c->hsize=(p->bw/p->cw)*(p->bh/p->ch)*p->nbins;
    size_t gw=(size_t)w+2*(size_t)padx, gh=(size_t)h+2*(size_t)pady, ccols=(gw-(size_t)p->bw)/(size_t)c->csx+1, crows=(size_t)(p->wh/c->csy)+1;
    c->grad=(float*)room(L,gw*gh*2*sizeof(float)); c->qangle=(unsigned char*)room(L,gw*gh*2); c->pix=(HogPix*)room(L,sizeof(HogPix)*(size_t)p->bw*(size_t)p->bh*3);
    c->cache=(float*)room(L,ccols*crows*(size_t)c->hsize*sizeof(float)); c->flags=(unsigned char*)room(L,ccols*crows); c->ymax=(int*)room(L,crows*sizeof(int));
    *maps=(int*)room(L,(gw+gh+4)*sizeof(int)); *dbuf=(float*)room(L,gw*4*sizeof(float));
}
/* HOGCache::init for one picture */
static void hog_begin(lua_State *L, Hog *c, const unsigned char *img, int w, int h, int cn, int padx, int pady, int *maps, float *dbuf){
    const HogP *p=c->p; c->gw=w+2*padx; c->gh=h+2*pady; c->offx=padx; c->offy=pady; c->ccols=(c->gw-p->bw)/c->csx+1; c->crows=p->wh/c->csy+1;
    hog_gradient(p,img,w,h,cn,padx,pady,c->gw,c->gh,c->grad,c->qangle,maps,dbuf);
    for(int i=0;i<c->crows;i++) c->ymax[i]=-1;
    memset(c->flags,0,(size_t)c->ccols*(size_t)c->crows);
    float *weights=(float*)room(L,sizeof(float)*((size_t)p->bw*(size_t)p->bh+(size_t)p->bw+(size_t)p->bh)); hog_tables(c,weights,weights+(size_t)p->bw*(size_t)p->bh); lua_pop(L,1);
}
static Mat *hog_picture(lua_State *L, int i){ Mat *m=mat(L,i); if(m->type!=U8 || (m->ch!=1 && m->ch!=3)) luaL_argerror(L,i,"one or three channels of bytes expected"); return m; }
/* (picture, parameters, sigma, limit) -> n x 1 float32 (one column, as a std::vector<float> becomes a matrix): HOGDescriptor::compute with its defaults: a window at every cell step, no margin; window after window, in each the blocks column by column */
static int o_hog_compute(lua_State *L){
    Mat *m=hog_picture(L,1); HogP P; hog_params(L,2,&P); int w=m->cols, h=m->rows; if(w<P.ww || h<P.wh) return luaL_error(L,"image.cv: the picture is smaller than the HOG window");
    luaL_checkstack(L,32,NULL);
    int nwx=(w-P.ww)/P.cw+1, nwy=(h-P.wh)/P.ch+1; Hog c; int *maps; float *dbuf; hog_open(L,&c,&P,w,h,0,0,P.cw,P.ch,&maps,&dbuf);
    size_t dsize=(size_t)c.nbx*(size_t)c.nby*(size_t)c.hsize, total=dsize*(size_t)nwx*(size_t)nwy; if(total>(size_t)INT_MAX) return luaL_error(L,"image.cv: out of memory");
    Mat *o=mat_new(L,(int)total,1,1,F32); m=mat(L,1); float *out=(float*)(void*)o->data;
    hog_begin(L,&c,m->data,w,h,m->ch,0,0,maps,dbuf);
    for(int wy=0;wy<nwy;wy++){
        if(moc_img_stop()) return moc_img_stop_error(L);
        for(int wx=0;wx<nwx;wx++){ float *d=out+((size_t)wy*(size_t)nwx+(size_t)wx)*dsize;
            for(int bx=0;bx<c.nbx;bx++) for(int by=0;by<c.nby;by++) memcpy(d+((size_t)bx*(size_t)c.nby+(size_t)by)*(size_t)c.hsize,hog_block(&c,wx*P.cw+bx*P.sx,wy*P.ch+by*P.sy),sizeof(float)*(size_t)c.hsize); }
    }
    return 1;
}
/* cv::resize with INTER_LINEAR_EXACT of bytes with cn channels */
static void resize_exact_cn(const unsigned char *s, int sw, int sh, int cn, unsigned char *d, int w, int h, int *xa, int *xw, int *ya, int *yw){
#pragma STDC FP_CONTRACT OFF
    double fx=(double)w/(double)sw, fy=(double)h/(double)sh; exact_axis(1.0/fx,sw,w,xa,xw); exact_axis(1.0/fy,sh,h,ya,yw);
    for(int y=0;y<h;y++){ const unsigned char *r0=s+(size_t)ya[y]*(size_t)sw*(size_t)cn, *r1=s+(size_t)(ya[y]+1<sh?ya[y]+1:ya[y])*(size_t)sw*(size_t)cn; unsigned char *o=d+(size_t)y*(size_t)w*(size_t)cn;
        for(int x=0;x<w;x++){ int a=xa[x]*cn, b=(xa[x]+1<sw?xa[x]+1:xa[x])*cn; for(int k=0;k<cn;k++){
            uint32_t u=(uint32_t)r0[a+k]*(uint32_t)(256-xw[x])+(uint32_t)r0[b+k]*(uint32_t)xw[x], v=(uint32_t)r1[a+k]*(uint32_t)(256-xw[x])+(uint32_t)r1[b+k]*(uint32_t)xw[x];
            uint32_t q=(u*(uint32_t)(256-yw[y])+v*(uint32_t)yw[y]+32768)>>16; o[x*cn+k]=(unsigned char)(q>255?255:q); } } }
}
typedef struct { double *v; size_t n, cap; } Weights;
static int weights_gc(lua_State *L){ Weights *w=(Weights*)lua_touserdata(L,1); free(w->v); w->v=NULL; return 0; }
/* (picture, parameters, sigma, limit, classifier: floats in a string | true: the people detector | false: none, hit threshold, window step x, y, margin x, y, scale step, group threshold)
   -> { x, y, w, h, ... }, { weight, ... }: HOGDescriptor::detectMultiScale without mean shift, the sizes one after the other as the library does with one thread */
static int o_hog_detect(lua_State *L){
#pragma STDC FP_CONTRACT OFF
    Mat *m=hog_picture(L,1); HogP P; hog_params(L,2,&P); int w=m->cols, h=m->rows, cn=m->ch; if(w<P.ww || h<P.wh) return luaL_error(L,"image.cv: the picture is smaller than the HOG window");
    luaL_checkstack(L,48,NULL);
    const float *svm=NULL; size_t nsvm=0; if(lua_type(L,5)==LUA_TSTRING){ svm=(const float*)packed(L,5,&nsvm); nsvm/=sizeof(float); } else if(lua_toboolean(L,5)){ svm=MOC_HOG_PEOPLE; nsvm=sizeof MOC_HOG_PEOPLE/sizeof MOC_HOG_PEOPLE[0]; }
    double hit=luaL_checknumber(L,6), scale0=luaL_checknumber(L,11), group=luaL_checknumber(L,12); int wsx=(int)luaL_checkinteger(L,7), wsy=(int)luaL_checkinteger(L,8), padx=(int)luaL_checkinteger(L,9), pady=(int)luaL_checkinteger(L,10);
    if(wsx==0 && wsy==0){ wsx=P.sx; wsy=P.sy; }
    if(wsx<1 || wsy<1 || padx<0 || pady<0 || padx>4096 || pady>4096 || P.nlevels<1) return luaL_error(L,"image.cv: invalid HOG arguments");
    lua_settop(L,12); lua_newtable(L); lua_newtable(L); Boxes *found=box_list(L);                 /* 13: the rectangles, 14: the weights, 15, 16: the candidates */
    Weights *fw=(Weights*)lua_newuserdatauv(L,sizeof *fw,0); memset(fw,0,sizeof *fw); lua_createtable(L,0,1); lua_pushcfunction(L,weights_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    Hog c; int *maps; float *dbuf; int csx=gcd_int(wsx,P.sx), csy=gcd_int(wsy,P.sy); padx=(padx+csx-1)/csx*csx; pady=(pady+csy-1)/csy*csy;
    hog_open(L,&c,&P,w,h,padx,pady,wsx,wsy,&maps,&dbuf); size_t dsize=(size_t)c.nbx*(size_t)c.nby*(size_t)c.hsize;
    if(nsvm!=0 && nsvm!=dsize && nsvm!=dsize+1) return luaL_error(L,"image.cv: invalid HOG arguments");
    unsigned char *small=(unsigned char*)room(L,(size_t)w*(size_t)h*(size_t)cn); int *axes=(int*)room(L,sizeof(int)*(size_t)(2*w+2*h+4));
    double scale=1., rho=nsvm>dsize?svm[dsize]:0; int levels=0, top=lua_gettop(L);
    for(;nsvm && levels<P.nlevels;levels++,scale*=scale0){
        int sw=cv_round(w/scale), sh=cv_round(h/scale); if(levels>0 && (sw<P.ww || sh<P.wh)) break;      /* the library drops the size at which it stops, unless it is the first */
        if(moc_img_stop()) return moc_img_stop_error(L);
        const unsigned char *img=m->data; if(sw!=w || sh!=h){ resize_exact_cn(m->data,w,h,cn,small,sw,sh,axes,axes+sw,axes+2*sw,axes+2*sw+sh); img=small; }
        hog_begin(L,&c,img,sw,sh,cn,padx,pady,maps,dbuf); lua_settop(L,top);
        int nwx=(sw+2*padx-P.ww)/wsx+1, nwy=(sh+2*pady-P.wh)/wsy+1, bwd=cv_round(P.ww*scale), bht=cv_round(P.wh*scale), vend=c.hsize&~3;
        for(int wy=0;wy<nwy;wy++){
            if(moc_img_stop()) return moc_img_stop_error(L);
            for(int wx=0;wx<nwx;wx++){
                int x0=wx*wsx-padx, y0=wy*wsy-pady; double s=rho; const float *sv=svm;
                for(int bx=0;bx<c.nbx;bx++) for(int by=0;by<c.nby;by++,sv+=c.hsize){
                    const float *vec=hog_block(&c,x0+bx*P.sx,y0+by*P.sy); float part[4]={0,0,0,0}; int k;
                    for(k=0;k<vend;k+=4) for(int n=0;n<4;n++){ float q=vec[k+n]*sv[k+n]; part[n]=k?part[n]+q:q; }
                    float f0=part[0]+part[1], f1=part[2]+part[3]; double t0=f0, t1=f1; s+=t0+t1;
                    for(;k<c.hsize;k++){ float q=vec[k]*sv[k]; s+=(double)q; }
                }
                if(s>=hit){ box_add(L,found,cv_round(x0*scale),cv_round(y0*scale),bwd,bht);
                    if(fw->n==fw->cap){ size_t cap=fw->cap?fw->cap*2:256; double *v=(double*)realloc(fw->v,cap*sizeof *v); if(!v) return luaL_error(L,"image.cv: out of memory"); fw->v=v; fw->cap=cap; }
                    fw->v[fw->n++]=s; }
            }
        }
        if(scale0<=1) break;
    }
    /* HOGDescriptor::groupRectangles: the mean rectangle of every class of similar ones with more than `group` members that is not inside a stronger class, with the largest weight of the class */
    int n=(int)found->n, least=(int)group; lua_Integer out=0, wout=0;
    if(least>0 && n>0){
        int *labels=(int*)room(L,sizeof(int)*(size_t)n*3), classes=box_classes(L,found->v,n,labels,labels+n,0.2);
        double *r=(double*)room(L,sizeof(double)*(size_t)classes*5); int *cnt=(int*)room(L,sizeof(int)*(size_t)classes); Box *b=(Box*)room(L,sizeof(Box)*(size_t)classes);
        for(int i=0;i<classes;i++){ r[i*5]=r[i*5+1]=r[i*5+2]=r[i*5+3]=0; r[i*5+4]=-DBL_MAX; cnt[i]=0; }
        for(int i=0;i<n;i++){ double *q=r+labels[i]*5; q[0]+=found->v[i].x; q[1]+=found->v[i].y; q[2]+=found->v[i].w; q[3]+=found->v[i].h; if(q[4]<fw->v[i]) q[4]=fw->v[i]; cnt[labels[i]]++; }
        for(int i=0;i<classes;i++){ double s=1.0/cnt[i]; b[i].x=cv_round(r[i*5]*s); b[i].y=cv_round(r[i*5+1]*s); b[i].w=cv_round(r[i*5+2]*s); b[i].h=cv_round(r[i*5+3]*s); }
        int kept=0;
        for(int i=0;i<classes;i++){
            Box r1=b[i]; int n1=cnt[i], j; if(n1<=least) continue;
            for(j=0;j<classes;j++){ int n2=cnt[j]; if(j==i || n2<=least) continue; Box r2=b[j]; int dx=cv_round(r2.w*0.2), dy=cv_round(r2.h*0.2);
                if(r1.x>=r2.x-dx && r1.y>=r2.y-dy && r1.x+r1.w<=r2.x+r2.w+dx && r1.y+r1.h<=r2.y+r2.h+dy && (n2>(3>n1?3:n1) || n1<3)) break; }
            if(j==classes){ found->v[kept]=r1; fw->v[kept]=r[i*5+4]; kept++; }
        }
        n=kept;
    }
    for(int i=0;i<n;i++){ Box r=found->v[i]; int x0=r.x>0?r.x:0, y0=r.y>0?r.y:0, x1=r.x+r.w<w?r.x+r.w:w, y1=r.y+r.h<h?r.y+r.h:h; if(x1<=x0 || y1<=y0) continue;
        lua_pushinteger(L,x0); lua_rawseti(L,13,++out); lua_pushinteger(L,y0); lua_rawseti(L,13,++out); lua_pushinteger(L,x1-x0); lua_rawseti(L,13,++out); lua_pushinteger(L,y1-y0); lua_rawseti(L,13,++out);
        lua_pushnumber(L,fw->v[i]); lua_rawseti(L,14,++wout); }
    box_free(found); free(fw->v); fw->v=NULL; lua_pushvalue(L,13); lua_pushvalue(L,14); return 2;
}

/* ---------- cascades in the old layout of haartraining (objdetect/src/haar.cpp: cvHaarDetectObjects without flags, as cv::CascadeClassifier runs a file with type_id "opencv-haar-classifier") ----------
   The picture is not made smaller: the window grows by the scale factor and every feature's rectangles are scaled and rounded, their weights corrected. Sums are doubles; the products the library
   computes in single precision are written so, and the one place where clang fuses a product on arm64 (the variance) is an fma. */
typedef struct { CcRect r[3]; int tilted; float threshold; int left, right; } OcNode;
typedef struct { float threshold; int count, parent, next, child; } OcStage;
typedef struct { ptrdiff_t at[3][4]; float w[3]; int nr; } OcHid;
/* (gray, window width, window height, stages, tree sizes, nodes, leaf values, scale factor, least neighbours, min w, min h, max w, max h) -> { x, y, w, h, ... }; image_cv_obj.lua has checked the
   tables as icvReadHaarClassifier and icvCreateHidHaarClassifierCascade do. */
static int o_cascade_old(lua_State *L){
#pragma STDC FP_CONTRACT OFF
    Mat *g=bytes1(L,1); int W=(int)luaL_checkinteger(L,2), H=(int)luaL_checkinteger(L,3); size_t ls, lt, ln, la; luaL_checkstack(L,64,NULL);
    const OcStage *stages=(const OcStage*)packed(L,4,&ls); const int *trees=(const int*)packed(L,5,&lt); const OcNode *nodes=(const OcNode*)packed(L,6,&ln); const float *alphas=(const float*)packed(L,7,&la);
    double factor0=luaL_checknumber(L,8); int least=(int)luaL_checkinteger(L,9), minw=(int)luaL_checkinteger(L,10), minh=(int)luaL_checkinteger(L,11), maxw=(int)luaL_checkinteger(L,12), maxh=(int)luaL_checkinteger(L,13);
    int nstages=(int)(ls/sizeof *stages), ntrees=(int)(lt/sizeof *trees), nnodes=(int)(ln/sizeof *nodes), iw=g->cols, ih=g->rows, tilted=0, is_tree=0; (void)la;
    if(!(factor0>1) || W<1 || H<1 || nstages<1) return luaL_error(L,"image.cv: invalid cascade arguments");
    for(int i=0;i<nnodes;i++) if(nodes[i].tilted) tilted=1;
    for(int i=0;i<nstages;i++) if(stages[i].next!=-1) is_tree=1;
    lua_settop(L,13); lua_newtable(L); Boxes *found=box_list(L);                  /* 14: the result, 15: the candidates */
    if(maxh==0 || maxw==0){ maxw=iw; maxh=ih; }
    /* cvIntegral: sums (32 bits), sums of squares (doubles) and sums over tilted rectangles, (h + 1) x (w + 1) each, with PAD empty rows before and after: a scaled rectangle may reach past the table */
    enum { PAD=8 }; size_t step=(size_t)iw+1, rows=(size_t)ih+1, total=step*(rows+2*PAD);
    int32_t *sum0=(int32_t*)room(L,total*sizeof(int32_t)), *sum=sum0+step*PAD, *tsum=NULL; double *sq0=(double*)room(L,total*sizeof(double)), *sq=sq0+step*PAD;
    memset(sum0,0,total*sizeof(int32_t)); memset(sq0,0,total*sizeof(double));
    for(int y=0;y<ih;y++){ uint32_t a=0; double q=0; const unsigned char *s=g->data+(size_t)y*(size_t)iw; int32_t *o=sum+(size_t)(y+1)*step, *p=o-step; double *oq=sq+(size_t)(y+1)*step, *pq=oq-step;
        for(int x=0;x<iw;x++){ uint32_t v=s[x]; a+=v; q+=(double)(v*v); o[x+1]=(int32_t)((uint32_t)p[x+1]+a); oq[x+1]=pq[x+1]+q; } }
    if(tilted){                                                                /* as in o_cascade: with the columns outside the picture the recurrence needs, then the columns of the picture are kept */
        int32_t *t0=(int32_t*)room(L,total*sizeof(int32_t)); memset(t0,0,total*sizeof(int32_t)); tsum=t0+step*PAD;
        int ext=ih+2; size_t tw=step+2*(size_t)ext; int32_t *T=(int32_t*)room(L,tw*3*sizeof(int32_t)); memset(T,0,tw*3*sizeof(int32_t)); const unsigned char *s=g->data;
#define PX(yy, xx) ((yy)>=0 && (xx)>=0 && (xx)<iw ? (int32_t)s[(size_t)(yy)*(size_t)iw+(size_t)(xx)] : 0)
        for(int Y=1;Y<=ih;Y++){ int32_t *cur=T+tw*(size_t)(Y%3), *p1=T+tw*(size_t)((Y+2)%3), *p2=T+tw*(size_t)((Y+1)%3);
            cur[0]=cur[tw-1]=0;
            for(size_t c=1;c<tw-1;c++){ int X=(int)c-ext; int32_t v=(int32_t)((uint32_t)p1[c-1]+(uint32_t)p1[c+1]+(uint32_t)PX(Y-1,X-1)+(uint32_t)PX(Y-2,X-1)); if(Y>=2) v=(int32_t)((uint32_t)v-(uint32_t)p2[c]); cur[c]=v; }
            memcpy(tsum+(size_t)Y*step,cur+ext,step*sizeof(int32_t)); }
#undef PX
    }
    OcHid *hid=(OcHid*)room(L,sizeof(OcHid)*(size_t)(nnodes?nnodes:1)); float *sthr=(float*)room(L,sizeof(float)*(size_t)nstages);
    for(int i=0;i<nstages;i++) sthr[i]=stages[i].threshold-0.0001f;
    int *first=(int*)room(L,sizeof(int)*(size_t)(nstages+1)), *tnode=(int*)room(L,sizeof(int)*(size_t)(ntrees+1)), *talpha=(int*)room(L,sizeof(int)*(size_t)(ntrees+1));   /* where a stage's trees, a tree's nodes and leaves begin */
    { int t=0, n=0, a=0; for(int i=0;i<nstages;i++){ first[i]=t; for(int j=0;j<stages[i].count;j++,t++){ tnode[t]=n; talpha[t]=a; n+=trees[t]; a+=trees[t]+1; } } first[nstages]=t; }
    int n_factors=0; double factor=1;
    for(;factor*W<iw-10 && factor*H<ih-10 && n_factors<4096;n_factors++,factor*=factor0);
    factor=1;
    for(;n_factors-->0;factor*=factor0){
        const double ystep=factor>2.?factor:2.; int ww=cv_round(W*factor), wh=cv_round(H*factor), endX=cv_round((iw-ww)/ystep), endY=cv_round((ih-wh)/ystep);
        if(ww<minw || wh<minh) continue;
        if(ww>maxw || wh>maxh) break;
        if(moc_img_stop()){ box_free(found); return moc_img_stop_error(L); }
        /* cvSetImagesForHaarClassifierCascade */
        int ex=cv_round(factor), ew=cv_round((W-2)*factor), eh=cv_round((H-2)*factor); double inv=1./(ew*eh);
        ptrdiff_t e0=(ptrdiff_t)ex*(ptrdiff_t)step+ex, e1=e0+ew, e2=e0+(ptrdiff_t)eh*(ptrdiff_t)step, e3=e2+ew, lo=0, hi=e3;
        for(int i=0;i<nnodes;i++){
            const OcNode *nd=nodes+i; OcHid *hd=hid+i; double sum0w=0, area0=0;
            hd->nr=(fabs(nd->r[2].weight)<DBL_EPSILON || nd->r[2].w==0 || nd->r[2].h==0)?2:3;
            for(int k=0;k<hd->nr;k++){
                int tx=cv_round(nd->r[k].x*factor), tw=cv_round(nd->r[k].w*factor), ty=cv_round(nd->r[k].y*factor), th=cv_round(nd->r[k].h*factor); double corr=inv*(!nd->tilted?1:0.5); ptrdiff_t st=(ptrdiff_t)step;
                if(!nd->tilted){ hd->at[k][0]=ty*st+tx; hd->at[k][1]=ty*st+tx+tw; hd->at[k][2]=(ty+th)*st+tx; hd->at[k][3]=(ty+th)*st+tx+tw; }
                else { hd->at[k][2]=(ty+tw)*st+tx+tw; hd->at[k][3]=(ty+tw+th)*st+tx+tw-th; hd->at[k][0]=ty*st+tx; hd->at[k][1]=(ty+th)*st+tx-th; }
                for(int q=0;q<4;q++){ if(hd->at[k][q]<lo) lo=hd->at[k][q]; if(hd->at[k][q]>hi) hi=hd->at[k][q]; }
                hd->w[k]=(float)(nd->r[k].weight*corr);
                if(k==0) area0=tw*th; else { float f=hd->w[k]*tw; f=f*th; sum0w+=f; }
            }
            if(!(area0>0)){ box_free(found); return luaL_error(L,"image.cv: the cascade has an empty feature"); }
            hd->w[0]=(float)(-sum0w/area0);
        }
        /* the last window starts below (ih - wh, iw - ww): every table index stays inside the padded tables */
        if(lo<-(ptrdiff_t)(step*PAD) || hi+(ptrdiff_t)(ih-wh)*(ptrdiff_t)step+(iw-ww)>=(ptrdiff_t)(step*(rows+PAD))){ box_free(found); return luaL_error(L,"image.cv: the cascade has a feature outside its window"); }
        for(int iy=0;iy<endY;iy++){
            int y=cv_round(iy*ystep), ixstep=1;
            if(!(iy&15) && moc_img_stop()){ box_free(found); return moc_img_stop_error(L); }
            for(int ix=0;ix<endX;ix+=ixstep){
                int x=cv_round(ix*ystep), result;
                if(x<0 || y<0 || x+ww>=iw+1 || y+wh>=ih+1) result=-1;
                else {
                    ptrdiff_t po=(ptrdiff_t)y*(ptrdiff_t)step+x; const int32_t *ps=sum+po;
                    double mean=(ps[e0]-ps[e1]-ps[e2]+ps[e3])*inv, vnf=sq[po+e0]-sq[po+e1]-sq[po+e2]+sq[po+e3];
                    vnf=fma(vnf,inv,-(mean*mean)); if(vnf>=0.) vnf=sqrt(vnf); else vnf=1.;
                    int st=0, steps=0; result=1;
                    while(st>=0 && st<nstages){
                        double stage_sum=0.0;
                        for(int t=first[st];t<first[st+1];t++){
                            int idx=0, base=tnode[t];
                            do { const OcNode *nd=nodes+base+idx; const OcHid *hd=hid+base+idx; const int32_t *pt=nd->tilted?tsum+po:ps;
                                double thr=nd->threshold*vnf; float f=(pt[hd->at[0][0]]-pt[hd->at[0][1]]-pt[hd->at[0][2]]+pt[hd->at[0][3]])*hd->w[0]; double s=f;
                                f=(pt[hd->at[1][0]]-pt[hd->at[1][1]]-pt[hd->at[1][2]]+pt[hd->at[1][3]])*hd->w[1]; s+=f;
                                if(hd->nr==3){ f=(pt[hd->at[2][0]]-pt[hd->at[2][1]]-pt[hd->at[2][2]]+pt[hd->at[2][3]])*hd->w[2]; s+=f; }
                                idx=s<thr?nd->left:nd->right;
                            } while(idx>0);
                            stage_sum+=alphas[talpha[t]-idx];
                        }
                        if(!is_tree){ if(stage_sum<sthr[st]){ result=-st; break; } st++; }
                        else if(stage_sum>=sthr[st]) st=stages[st].child;
                        else { while(st>=0 && stages[st].next==-1) st=stages[st].parent; if(st<0){ result=0; break; } st=stages[st].next; }
                        if(++steps>4*nstages+16){ box_free(found); return luaL_error(L,"image.cv: the cascade's stages go in a circle"); }
                    }
                }
                if(result>0) box_add(L,found,x,y,ww,wh);
                ixstep=result!=0?1:2;
            }
        }
    }
    int kept=least!=0?box_group(L,found,least>1?least:1,0.2,NULL):(int)found->n; lua_Integer out=0;
    for(int i=0;i<kept;i++){ Box r=found->v[i]; int x0=r.x>0?r.x:0, y0=r.y>0?r.y:0, x1=r.x+r.w<iw?r.x+r.w:iw, y1=r.y+r.h<ih?r.y+r.h:ih; if(x1<=x0 || y1<=y0) continue;
        lua_pushinteger(L,x0); lua_rawseti(L,14,++out); lua_pushinteger(L,y0); lua_rawseti(L,14,++out); lua_pushinteger(L,x1-x0); lua_rawseti(L,14,++out); lua_pushinteger(L,y1-y0); lua_rawseti(L,14,++out); }
    box_free(found); lua_pushvalue(L,14); return 1;
}

static const luaL_Reg O[]={ {"cascade",o_cascade}, {"cascade_old",o_cascade_old}, {"hog_compute",o_hog_compute}, {"hog_detect",o_hog_detect}, {"lsd",o_lsd}, {"grabcut",o_grabcut}, {"aruco_id",o_aruco_id}, {NULL,NULL} };
extern int moc_load_compat_image_cv_obj(lua_State *L);
/* (E, P): called by image_cv.lua with its table (E.K: the kernels of image_cv.c) and what a script gets; the natives go to E.O, then image_cv_obj.lua adds the functions to P. */
int moc_image_cv_obj(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,2); lua_newtable(L); lua_getfield(L,1,"K"); lua_getfield(L,-1,"new"); lua_remove(L,-2); luaL_setfuncs(L,O,1); lua_setfield(L,1,"O");
    if(moc_load_compat_image_cv_obj(L)) return lua_error(L);
    lua_pushvalue(L,1); lua_pushvalue(L,2); lua_call(L,2,0); return 0;
}
