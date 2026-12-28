/* ORB (modules/features2d/src/orb.cpp of OpenCV 3.4.20), part of image_cv_feat2.c. Fixed as the library's defaults: edge threshold 31, first level 0, two points for each bit, Harris score,
   patch 31; the original's constructor reads max_features, scale_factor, levels and fast_threshold only. */
#include "image_cv_orb_tab.h"
typedef struct { int nfeatures, levels, fast; double scale; } OrbOptions;
typedef struct { int w, h, step; uchar *all, *img, *mask; float scale; } OrbLevel;      /* img: inside a frame of ORB_BORDER reflected pixels; mask: no frame, or NULL */
enum { ORB_EDGE=31, ORB_PATCH=31, ORB_HALF=15, ORB_BORDER=32 };

/* one keypoint after the other, shared out over the cores */
typedef struct { const OrbLevel *lv; KP *pts; const int *umax; uchar *desc; int n, size; } OrbWork;
static void orb_harris_part(void *what, size_t part){
    const OrbWork *o=(const OrbWork*)what; const OrbLevel *lv=o->lv; KP *pts=o->pts+part*(size_t)o->size; const int n=o->n-(int)part*o->size<o->size?o->n-(int)part*o->size:o->size;
    const int block=7, r=block/2; float scale=1.f/((1<<2)*block*255.f), q=scale*scale*scale*scale;
    for(int i=0;i<n;i++){
        const OrbLevel *l=lv+pts[i].octave; int step=l->step; const uchar *p0=l->img+(ptrdiff_t)(cv_roundf(pts[i].y)-r)*step+(cv_roundf(pts[i].x)-r); int a=0, b=0, c=0;
        for(int y=0;y<block;y++) for(int x=0;x<block;x++){ const uchar *p=p0+(ptrdiff_t)y*step+x;
            int ix=(p[1]-p[-1])*2+(p[-step+1]-p[-step-1])+(p[step+1]-p[step-1]), iy=(p[step]-p[-step])*2+(p[step-1]-p[-step-1])+(p[step+1]-p[-step+1]); a+=ix*ix; b+=iy*iy; c+=ix*iy; }
        float A=(float)a, B=(float)b, C=(float)c, S=A+B, cc=C*C, kS=0.04f*S; pts[i].response=fmaf(-kS,S,fmaf(A,B,-cc))*q;
    }
}
static void orb_harris(const OrbLevel *lv, KP *pts, int n){ OrbWork o={lv,pts,NULL,NULL,n,part_size(n,150)}; moc_parallel(part_count(n,o.size),&o,orb_harris_part); }
static void orb_angles_part(void *what, size_t part){
    const OrbWork *o=(const OrbWork*)what; const OrbLevel *lv=o->lv; KP *pts=o->pts+part*(size_t)o->size; const int *umax=o->umax, n=o->n-(int)part*o->size<o->size?o->n-(int)part*o->size:o->size;
    for(int i=0;i<n;i++){
        const OrbLevel *l=lv+pts[i].octave; int step=l->step; const uchar *c=l->img+(ptrdiff_t)cv_roundf(pts[i].y)*step+cv_roundf(pts[i].x); int m01=0, m10=0;
        for(int u=-ORB_HALF;u<=ORB_HALF;u++) m10+=u*c[u];
        for(int v=1;v<=ORB_HALF;v++){ int sum=0, d=umax[v]; for(int u=-d;u<=d;u++){ int plus=c[u+v*step], minus=c[u-v*step]; sum+=plus-minus; m10+=u*(plus+minus); } m01+=v*sum; }
        pts[i].angle=fast_atan2((float)m01,(float)m10);
    }
}
static void orb_angles(const OrbLevel *lv, KP *pts, int n, const int *umax){ OrbWork o={lv,pts,umax,NULL,n,part_size(n,400)}; moc_parallel(part_count(n,o.size),&o,orb_angles_part); }
static void orb_keypoints(Pool *P, OrbLevel *lv, int nlevels, KPV *all, const OrbOptions *o){
    int *per=(int*)pool_get(P,sizeof(int)*2*(size_t)nlevels), *counters=per+nlevels, sum=0, umax[ORB_HALF+2];
    float factor=(float)(1.0/o->scale), wanted=(float)o->nfeatures*(1-factor)/(1-(float)pow((double)factor,(double)nlevels));
    for(int l=0;l<nlevels-1;l++){ per[l]=cv_roundf(wanted); sum+=per[l]; wanted*=factor; }
    per[nlevels-1]=o->nfeatures-sum>0?o->nfeatures-sum:0;
    int vmax=cv_floor(ORB_HALF*sqrtf(2.f)/2+1), vmin=cv_ceil(ORB_HALF*sqrtf(2.f)/2);
    for(int v=0;v<=vmax;v++) umax[v]=cv_round(sqrt((double)ORB_HALF*ORB_HALF-v*v));
    for(int v=ORB_HALF,v0=0;v>=vmin;--v){ while(umax[v0]==umax[v0+1]) ++v0; umax[v]=v0; ++v0; }
    all->n=0; KPV k={0};
    for(int l=0;l<nlevels;l++){
        check_stop(P); OrbLevel *L=lv+l;
        fast_detect(P,L->img,L->step,L->w,L->h,o->fast,&k); keep_masked(&k,L->mask,L->w);
        keep_inside(&k,L->w,L->h,ORB_EDGE); retain_best(&k,2*per[l]);
        counters[l]=k.n; for(int i=0;i<k.n;i++){ k.v[i].octave=l; k.v[i].size=ORB_PATCH*L->scale; }
        kp_add(P,all,k.v,k.n);
    }
    if(all->n==0) return;
    orb_harris(lv,all->v,all->n);
    KPV fresh={0}; int at=0;
    for(int l=0;l<nlevels;l++){ k.n=0; kp_add(P,&k,all->v+at,counters[l]); at+=counters[l]; retain_best(&k,per[l]); kp_add(P,&fresh,k.v,k.n); }
    *all=fresh;
    orb_angles(lv,all->v,all->n,umax);
    for(int i=0;i<all->n;i++){ float s=lv[all->v[i].octave].scale; all->v[i].x*=s; all->v[i].y*=s; }
}
static void orb_describe_part(void *what, size_t part){
    const OrbWork *o=(const OrbWork*)what; const OrbLevel *lv=o->lv; const KP *pts=o->pts+part*(size_t)o->size; const int n=o->n-(int)part*o->size<o->size?o->n-(int)part*o->size:o->size; uchar *desc=o->desc+32*part*(size_t)o->size;
    for(int j=0;j<n;j++){
        const OrbLevel *l=lv+pts[j].octave; float scale=1.f/l->scale, angle=pts[j].angle; angle*=(float)(3.1415926535897932384626433832795/180.f);
        float a=(float)cos(angle), b=(float)sin(angle); int step=l->step; const uchar *c=l->img+(ptrdiff_t)cv_roundf(pts[j].y*scale)*step+cv_roundf(pts[j].x*scale); const signed char *p=ORB_PATTERN; uchar *d=desc+(size_t)j*32;
#define ORB_AT(i) c[(ptrdiff_t)cv_roundf(fmaf((float)p[2*(i)],b,(float)p[2*(i)+1]*a))*step+cv_roundf(fmaf((float)p[2*(i)],a,-((float)p[2*(i)+1]*b)))]
        for(int i=0;i<32;i++,p+=32){ int v=0; for(int q=0;q<8;q++){ int t0=ORB_AT(2*q), t1=ORB_AT(2*q+1); v|=(t0<t1)<<q; } d[i]=(uchar)v; }
#undef ORB_AT
    }
}
static void orb_describe(const OrbLevel *lv, KP *pts, int n, uchar *desc){ OrbWork o={lv,pts,NULL,desc,n,part_size(n,1500)}; moc_parallel(part_count(n,o.size),&o,orb_describe_part); }
/* detect (given = 0) and / or describe: k holds the keypoints given and receives the result; *desc: 32 bytes for each */
static void orb_run(Pool *P, const uchar *img, int w, int h, const uchar *mask, KPV *k, int given, uchar **desc, const OrbOptions *o){
    if(given && !desc) return;
    int nlevels=o->levels, sorted=1; const int border=ORB_BORDER;
    if(given){ nlevels=0; for(int i=0;i<k->n;i++){ int l=k->v[i].octave; if(l<0) OPENCV_SAYS(P,"features2d/src/orb.cpp",1019,"level >= 0","detectAndCompute"); if(i>0 && l<k->v[i-1].octave) sorted=0; if(l>nlevels) nlevels=l; } if(nlevels<INT_MAX) nlevels++; }
    if(nlevels<1){ k->n=0; return; }
    OrbLevel *lv=(OrbLevel*)pool_get(P,sizeof(OrbLevel)*(size_t)nlevels); const uchar *prev=img, *prev_mask=mask; int pw=w, ph=h, pstep=w;
    for(int l=0;l<nlevels;l++){
        check_stop(P); OrbLevel *L=lv+l; L->scale=(float)pow(o->scale,(double)l); float inv=1.0f/L->scale; L->w=cv_roundf((float)w*inv); L->h=cv_roundf((float)h*inv);
        if(L->w<1 || L->h<1) OPENCV_SAYS(P,"imgproc/src/resize.cpp",4055,"inv_scale_x > 0","resize");
        L->step=L->w+2*border; L->all=(uchar*)pool_get(P,(size_t)L->step*(size_t)(L->h+2*border)); L->img=L->all+(size_t)border*(size_t)L->step+border; L->mask=NULL;
        if(l==0){ add_border(img,w,w,h,L->all,L->step,border,0); if(mask){ L->mask=(uchar*)pool_get(P,(size_t)w*(size_t)h); memcpy(L->mask,mask,(size_t)w*(size_t)h); } continue; }
        uchar *plain=(uchar*)pool_get(P,(size_t)L->w*(size_t)L->h); resize_exact(P,prev,pstep,pw,ph,plain,L->w,L->w,L->h); add_border(plain,L->w,L->w,L->h,L->all,L->step,border,0); pool_drop(P,plain);
        if(mask){ L->mask=(uchar*)pool_get(P,(size_t)L->w*(size_t)L->h); resize_exact(P,prev_mask,pw,pw,ph,L->mask,L->w,L->w,L->h); for(size_t i=0,n=(size_t)L->w*(size_t)L->h;i<n;i++) if(L->mask[i]<=254) L->mask[i]=0; prev_mask=L->mask; }
        prev=L->img; pw=L->w; ph=L->h; pstep=L->step;
    }
    if(!given) orb_keypoints(P,lv,nlevels,k,o);
    else {
        keep_inside(k,w,h,ORB_EDGE);
        if(!sorted){ KPV s={0}; for(int l=0;l<nlevels;l++) for(int i=0;i<k->n;i++) if(k->v[i].octave==l) kp_add(P,&s,k->v+i,1); *k=s; }
    }
    if(!desc || k->n==0) return;
    float kernel[7]; gauss_kernel(7,2,kernel);
    for(int l=0;l<nlevels;l++){ check_stop(P); OrbLevel *L=lv+l; uchar *t=(uchar*)pool_get(P,(size_t)L->w*(size_t)L->h); blur_u8(P,L->img,L->step,L->w,L->h,t,L->w,kernel,7); for(int y=0;y<L->h;y++) memcpy(L->img+(size_t)y*(size_t)L->step,t+(size_t)y*(size_t)L->w,(size_t)L->w); pool_drop(P,t); }
    *desc=(uchar*)pool_get(P,(size_t)k->n*32); orb_describe(lv,k->v,k->n,*desc);
}
