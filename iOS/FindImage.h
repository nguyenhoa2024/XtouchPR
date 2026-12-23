// Image-in-image search for screen.find_image, image:find_image. Plain C, static functions only; own work. Test: tests/handbook/findimage.lua, tests/findimage.c.
// Confidence 0..100: mean-subtracted normalized correlation over the three colour channels (OpenCV's TM_CCOEFF_NORMED; docs: "该函数会引用 image.cv 模块"). A single-colour template has no
// correlation: 100 minus the root mean square colour difference in percent is used instead. `downscale` < 1: search the reduced image, then re-score each candidate at full size.
#ifndef MOC_FIND_IMAGE_H
#define MOC_FIND_IMAGE_H
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include "ShapeCore.h"
#define FIM_MAX_HITS 1000
typedef struct { int x, y; double score; } FimHit;
typedef struct { const unsigned char *im; int iw, l, t, rw, rh; const unsigned char *tp, *mask; int tw, th; double mean[3], area, var; int flat; } FimJob;   /* search region inside the image + template at full size */
typedef struct { int iw, ih, tw, th; float *i, *t, *w; } FimLevel;           /* i, t: three consecutive planes; w = NULL: every template pixel has weight 1 */

/* Area average: destination pixel x covers [x*step, (x+1)*step). weight (0/255 per RGBA pixel) = NULL: every pixel. */
static int fim_shrink(const unsigned char *src, int stride, int sw, int sh, const unsigned char *weight, double step, int dw, int dh, float *out, float *cover){
    int planes = weight ? 4 : 3; float *row = (float*)malloc(sizeof(float)*(size_t)dw*(size_t)sh*(size_t)planes); if(!row) return 1;
    for(int y=0;y<sh;y++) for(int x=0;x<dw;x++){
        double a = x*step, b = fmin((x+1)*step,sw), s[4] = {0,0,0,0};
        for(int k=(int)a;k<b;k++){ const unsigned char *p = src+4*((size_t)y*(size_t)stride+(size_t)k); double c = fmin(b,k+1)-fmax(a,k);
            if(weight){ if(!weight[4*((size_t)y*(size_t)sw+(size_t)k)]) continue; s[3]+=c; } for(int z=0;z<3;z++) s[z]+=c*p[z]; }
        for(int z=0;z<planes;z++) row[((size_t)z*(size_t)sh+(size_t)y)*(size_t)dw+(size_t)x]=(float)(s[z]/(b-a));
    }
    for(int y=0;y<dh;y++){
        double a = y*step, b = fmin((y+1)*step,sh);
        for(int x=0;x<dw;x++){
            double s[4] = {0,0,0,0};
            for(int k=(int)a;k<b;k++){ double c = fmin(b,k+1)-fmax(a,k); for(int z=0;z<planes;z++) s[z]+=c*row[((size_t)z*(size_t)sh+(size_t)k)*(size_t)dw+(size_t)x]; }
            double all = weight ? s[3] : b-a; size_t at = (size_t)y*(size_t)dw+(size_t)x;
            for(int z=0;z<3;z++) out[(size_t)z*(size_t)dw*(size_t)dh+at]=(float)(all>0 ? s[z]/all : 0);
            if(cover) cover[at]=(float)(s[3]/(b-a));
        }
    }
    free(row); return 0;
}
/* Scores of EVERY position at one scale. 0 = done, 1 = out of memory, 2 = stopped. */
static int fim_map(const FimLevel *v, int flat, int (*stop)(void), float *score){
    int iw=v->iw, ih=v->ih, tw=v->tw, th=v->th, ow=iw-tw+1, oh=ih-th+1, rc=0; size_t in=(size_t)iw*(size_t)ih, tn=(size_t)tw*(size_t)th, on=(size_t)ow*(size_t)oh;
    double area=0, mean[3]={0,0,0}, var=0;
    for(size_t k=0;k<tn;k++){ double w=v->w?v->w[k]:1; area+=w; for(int c=0;c<3;c++) mean[c]+=w*v->t[c*tn+k]; }
    if(area<=0) return 0;                                                    /* mask is all black: leave score at 0 */
    for(int c=0;c<3;c++) mean[c]/=area;
    for(size_t k=0;k<tn;k++) for(int c=0;c<3;c++){ double d=v->t[c*tn+k]-mean[c]; var+=(v->w?v->w[k]:1)*d*d; }
    float *part=(float*)malloc(sizeof(float)*(on+(v->w?in:0)+3*tn)); double *num=(double*)calloc(on*2,sizeof(double)); if(!part || !num){ free(part); free(num); return 1; }
    double *win=num+on; float *plane=part+on, *tpl=plane+(v->w?in:0);          /* num: numerator; win: variance of the window (single-colour template: sum of squared differences) */
    if(!flat){
        for(int c=0;c<3;c++) for(size_t k=0;k<tn;k++) tpl[c*tn+k]=(float)((v->w?v->w[k]:1)*(v->t[c*tn+k]-mean[c]));
        rc=shp_correlate_planes(v->i,iw,ih,tpl,tw,th,3,stop,part); if(!rc) for(size_t k=0;k<on;k++) num[k]=part[k];
    }
    double base=area*(mean[0]*mean[0]+mean[1]*mean[1]+mean[2]*mean[2]);
    if(v->w){
        for(size_t k=0;k<in;k++){ double q=0; for(int c=0;c<3;c++) q+=(double)v->i[c*in+k]*v->i[c*in+k]; plane[k]=(float)q; }
        if(!rc) rc=shp_correlate(plane,iw,ih,v->w,tw,th,stop,part);
        if(!rc) for(size_t k=0;k<on;k++) win[k]=part[k]+(flat?base:0);
        for(int c=0;c<3 && !rc;c++){ rc=shp_correlate(v->i+c*in,iw,ih,v->w,tw,th,stop,part); if(!rc) for(size_t k=0;k<on;k++) win[k]-=flat?2*mean[c]*part[k]:(double)part[k]*part[k]/area; }
    } else {
        double *col=(double*)calloc((size_t)iw*4u,sizeof(double)); if(!col) rc=rc?rc:1;
        for(int y=0;y<ih && !rc;y++){
            if(!(y&63) && stop && stop()){ rc=2; break; }
            for(int c=0;c<3;c++){ const float *add=v->i+(size_t)c*in+(size_t)y*(size_t)iw, *sub=y>=th?add-(size_t)th*(size_t)iw:NULL; double *s=col+(size_t)c*(size_t)iw, *q=col+3u*(size_t)iw;
                for(int x=0;x<iw;x++){ double a=add[x], b=sub?sub[x]:0; s[x]+=a-b; q[x]+=a*a-b*b; } }
            if(y<th-1) continue;
            double s[4]={0,0,0,0};
            for(int x=0;x<iw;x++){
                for(int c=0;c<4;c++) s[c]+=col[(size_t)c*(size_t)iw+(size_t)x]-(x>=tw?col[(size_t)c*(size_t)iw+(size_t)(x-tw)]:0);
                if(x<tw-1) continue;
                win[(size_t)(y-th+1)*(size_t)ow+(size_t)(x-tw+1)]=flat?s[3]-2*(mean[0]*s[0]+mean[1]*s[1]+mean[2]*s[2])+base:s[3]-(s[0]*s[0]+s[1]*s[1]+s[2]*s[2])/area;
            }
        }
        free(col);
    }
    if(!rc) for(size_t k=0;k<on;k++){
        double p = flat ? 100*(1-sqrt(fmax(win[k],0)/(3*area))/255) : win[k]>0.02*area ? 100*num[k]/sqrt(var*win[k]) : 0;       /* window is nearly one colour: nothing to compare */
        score[k]=(float)(p>0?p<100?p:100:0);
    }
    free(part); free(num); return rc;
}
/* Exact score of one position at full size (x, y inside the search region). */
static double fim_exact(const FimJob *j, int x, int y){
    double s[3]={0,0,0}, q=0, num=0;
    for(int v=0;v<j->th;v++){
        const unsigned char *a=j->im+4*((size_t)(j->t+y+v)*(size_t)j->iw+(size_t)(j->l+x)), *b=j->tp+4*(size_t)v*(size_t)j->tw, *m=j->mask?j->mask+4*(size_t)v*(size_t)j->tw:NULL;
        for(int u=0;u<j->tw;u++,a+=4,b+=4){ if(m && !m[4*u]) continue; for(int c=0;c<3;c++){ double p=a[c]; s[c]+=p; q+=p*p; num+=p*b[c]; } }
    }
    if(j->flat){ double e=q; for(int c=0;c<3;c++) e+=j->mean[c]*(j->area*j->mean[c]-2*s[c]); return 100*(1-sqrt(fmax(e,0)/(3*j->area))/255); }
    double win=q; for(int c=0;c<3;c++){ num-=s[c]*j->mean[c]; win-=s[c]*s[c]/j->area; }
    if(win<=1e-9*q) return 0;
    double p=100*num/sqrt(j->var*win); return p>0?p<100?rint(p*1e6)/1e6:100:0;                    /* rounded: equally good matches get the same score */
}
/* Scores of every position that can reach `least`, at full size, 0 elsewhere. A position is given up as soon as an upper bound of its correlation is too low:
   first from the sums over a 2 x 2 grid (the part of both pictures that is constant per cell is compared exactly, the rest is taken as a perfect fit), then band by band: the pixels of the bands
   compared so far exactly, the remaining ones as a perfect fit (Cauchy-Schwarz). What is left gets fim_exact. Same result as fim_map + fim_exact, several times faster.
   all = 0: only the best position is needed, so the bound rises with every better one. 0 = done, 1 = out of memory, 2 = stopped, 3 = too much work left (use fim_map). */
typedef struct { int n, x[3], y[3]; double t[3][4], cell[4], rest; } FimGrid;
static void fim_grid(const FimJob *j, int n, FimGrid *g){
    g->n=n; g->rest=j->var; for(int k=0;k<=n;k++){ g->x[k]=j->tw*k/n; g->y[k]=j->th*k/n; }
    for(int v=0;v<n;v++) for(int u=0;u<n;u++){ int c=v*n+u; g->cell[c]=(double)(g->x[u+1]-g->x[u])*(g->y[v+1]-g->y[v]);
        for(int z=0;z<3;z++){ double s=0; for(int y=g->y[v];y<g->y[v+1];y++) for(int x=g->x[u];x<g->x[u+1];x++) s+=j->tp[4*((size_t)y*(size_t)j->tw+(size_t)x)+(size_t)z];
            g->t[z][c]=s/g->cell[c]-j->mean[z]; g->rest-=g->cell[c]*g->t[z][c]*g->t[z][c]; } }
    if(g->rest<0) g->rest=0;
}
/* Sum of a[i] * b[i]; n is a multiple of 4. */
typedef uint16_t FimShorts __attribute__((vector_size(16)));
typedef uint32_t FimWords __attribute__((vector_size(16)));
static inline uint32_t fim_dot(const unsigned char *a, const unsigned char *b, int n){
    FimWords s={0,0,0,0}; int i=0; const FimWords low={0xffff,0xffff,0xffff,0xffff};
    typedef unsigned char Half __attribute__((vector_size(8)));
    for(;i+8<=n;i+=8){ Half u, v; memcpy(&u,a+i,8); memcpy(&v,b+i,8); FimWords m=(FimWords)(__builtin_convertvector(u,FimShorts)*__builtin_convertvector(v,FimShorts)); s+=(m&low)+(m>>16); }
    uint32_t r=s[0]+s[1]+s[2]+s[3]; for(;i<n;i++) r+=(uint32_t)a[i]*b[i];
    return r;
}
#define FIM_BANDS 16
typedef struct { int y, n; double e, d[3]; } FimBand;                        /* template rows y..y+n-1, their share of the variance, sum of (value - mean) per channel */
static int fim_band_order(const void *a, const void *b){ const FimBand *p=(const FimBand*)a, *q=(const FimBand*)b; double u=p->e/p->n, v=q->e/q->n; return u<v?1:u>v?-1:p->y-q->y; }
static int fim_bound_map(const FimJob *j, double least, int all, int (*stop)(void), float *map){
    int tw=j->tw, th=j->th, ow=j->rw-tw+1, oh=j->rh-th+1; if(tw<4 || th<4) return 3;
    size_t row=(size_t)j->rw+1, lines=(size_t)j->rh+1; uint32_t *sum=(uint32_t*)malloc(sizeof(uint32_t)*3*row*lines); double *sq=(double*)malloc(sizeof(double)*row*lines), *w=(double*)malloc(sizeof(double)*3*(size_t)ow); unsigned char *tp=(unsigned char*)malloc(4*(size_t)tw*(size_t)th);
    int rc=!sum || !sq || !w || !tp; if(rc) goto end;
    memcpy(tp,j->tp,4*(size_t)tw*(size_t)th); for(size_t k=0;k<(size_t)tw*(size_t)th;k++) tp[4*k+3]=0;
    memset(sum,0,sizeof(uint32_t)*3*row); memset(sq,0,sizeof(double)*row);
    for(int y=0;y<j->rh;y++){                                                /* summed-area tables: three planes per line, and the squares */
        if(!(y&63) && stop && stop()){ rc=2; goto end; }
        const unsigned char *p=j->im+4*((size_t)(j->t+y)*(size_t)j->iw+(size_t)j->l); uint32_t *o=sum+3*row*(size_t)(y+1), *up=o-3*row; double *q=sq+row*(size_t)(y+1), *qu=q-row, t=0; uint32_t a=0,b=0,c=0; o[0]=o[row]=o[2*row]=0; q[0]=0;
        for(int x=0;x<j->rw;x++,p+=4){ a+=p[0]; b+=p[1]; c+=p[2]; t+=p[0]*p[0]+p[1]*p[1]+p[2]*p[2]; o[x+1]=up[x+1]+a; o[row+(size_t)x+1]=up[row+(size_t)x+1]+b; o[2*row+(size_t)x+1]=up[2*row+(size_t)x+1]+c; q[x+1]=qu[x+1]+t; }
    }
    FimGrid g2; fim_grid(j,2,&g2);
    FimBand band[FIM_BANDS]; int bands=th<FIM_BANDS?th:FIM_BANDS; double tail[FIM_BANDS]; const double *mean=j->mean;
    for(int k=0;k<bands;k++){ FimBand *b=band+k; b->y=th*k/bands; b->n=th*(k+1)/bands-b->y; b->e=0; b->d[0]=b->d[1]=b->d[2]=0; const unsigned char *q=j->tp+4*(size_t)b->y*(size_t)tw; for(int i=0;i<b->n*tw;i++,q+=4) for(int c=0;c<3;c++){ double d=q[c]-mean[c]; b->e+=d*d; b->d[c]+=d; } }
    qsort(band,(size_t)bands,sizeof *band,fim_band_order); { double r=j->var; for(int k=0;k<bands;k++){ r-=band[k].e; tail[k]=r>0?r:0; } }      /* tail: variance of the bands after k */
    double tau=least/100-1e-6, tv=tau*tau*j->var, area=j->area; double work=0, limit=45.0*ow*oh;                                     /* about what fim_map takes */
    double *num=w, *in=w+ow, *total=w+2*ow;                                    /* num: constant parts multiplied; in: energy of the constant parts of the window; total: its variance */
    for(int y=0;y<oh;y++){
        if(!(y&15)){ if(stop && stop()){ rc=2; goto end; } if(work>limit*0.06 && work*oh>limit*y){ rc=3; goto end; } }      /* at this rate the transform is faster */
        const double *q0=sq+row*(size_t)y, *q1=q0+row*(size_t)th; for(int x=0;x<ow;x++){ num[x]=in[x]=0; total[x]=q1[x+tw]-q1[x]-q0[x+tw]+q0[x]; }
        for(int z=0;z<3;z++){
            const uint32_t *r[3]; for(int k=0;k<3;k++) r[k]=sum+3*row*(size_t)(y+g2.y[k])+row*(size_t)z;
            const int m=g2.x[1]; const double t0=g2.t[z][0], t1=g2.t[z][1], t2=g2.t[z][2], t3=g2.t[z][3], n0=1/g2.cell[0], n1=1/g2.cell[1], n2=1/g2.cell[2], n3=1/g2.cell[3], n=1/area; const uint32_t *A=r[0], *B=r[1], *C=r[2];
            for(int x=0;x<ow;x++){
                double a=(double)(B[x+m]-B[x]-A[x+m]+A[x]), b=(double)(B[x+tw]-B[x+m]-A[x+tw]+A[x+m]), c=(double)(C[x+m]-C[x]-B[x+m]+B[x]), d=(double)(C[x+tw]-C[x+m]-B[x+tw]+B[x+m]), s=a+b+c+d;
                num[x]+=t0*a+t1*b+t2*c+t3*d; in[x]+=a*a*n0+b*b*n1+c*c*n2+d*d*n3; total[x]-=s*s*n;
            }
        }
        float *out=map+(size_t)y*(size_t)ow;
        /* num + sqrt(rest * restOfWindow) >= tau * sqrt(var * all), rearranged so that most positions need no square root */
        for(int x=0;x<ow;x++){
            double v=total[x]; const double v0=v; if(!(v>0.02*area)) continue;
            double res=q1[x+tw]-q1[x]-q0[x+tw]+q0[x]-in[x]; if(res<0) res=0;
            double need=tv*v, r2=g2.rest*res, a=num[x]; if(a>0?2*(a*a+r2)<need:r2<need) continue;            /* (a + b)^2 <= 2 (a^2 + b^2) */
            need=sqrt(need)*(1-1e-9)-1e-6; if(a+sqrt(r2)<need) continue;
            /* window mean per channel, then the bands with the most detail first */
            const uint32_t *P=sum+3*row*(size_t)y, *Q=P+3*row*(size_t)th; double mw[3], hit=0, seen=0; int k=0; for(int z=0;z<3;z++) mw[z]=(double)(Q[row*(size_t)z+(size_t)(x+tw)]-Q[row*(size_t)z+(size_t)x]-P[row*(size_t)z+(size_t)(x+tw)]+P[row*(size_t)z+(size_t)x])/area;
            const unsigned char *at=j->im+4*((size_t)(j->t+y)*(size_t)j->iw+(size_t)(j->l+x));
            for(;k<bands;k++){
                const FimBand *b=band+k; uint32_t dot=0; for(int v=b->y;v<b->y+b->n;v++) dot+=fim_dot(tp+4*(size_t)v*(size_t)tw,at+4*(size_t)v*(size_t)j->iw,4*tw);
                const double *S=sq+row*(size_t)(y+b->y), *T=S+row*(size_t)b->n; const uint32_t *U=P+3*row*(size_t)b->y, *V=U+3*row*(size_t)b->n; double e=T[x+tw]-T[x]-S[x+tw]+S[x], cells=(double)b->n*tw; hit+=dot;
                for(int z=0;z<3;z++,U+=row,V+=row){ double s=(double)(V[x+tw]-V[x]-U[x+tw]+U[x]); hit-=mean[z]*s; e-=mw[z]*(2*s-cells*mw[z]); hit-=mw[z]*b->d[z]; }
                seen+=e; double rest=v0-seen; if(rest<0) rest=0;
                work+=cells+60; if(hit+sqrt(tail[k]*rest)<need) break;
            }
            if(k<bands) continue;
            work+=tw*th;
            double p=fim_exact(j,x,y); out[x]=(float)p; if(all || p<=least) continue;
            if(p>=100) goto end;                                             /* one result wanted: nothing later can be better */
            least=p; tau=p/100-1e-6; tv=tau*tau*j->var;
        }
    }
end:
    free(sum); free(sq); free(w); free(tp); return rc;
}
static int fim_by_score(const void *a, const void *b){ const FimHit *p=(const FimHit*)a, *q=(const FimHit*)b; return p->score!=q->score?(p->score<q->score?1:-1):p->y!=q->y?(p->y<q->y?-1:1):(p->x>q->x)-(p->x<q->x); }
static int fim_by_place(const void *a, const void *b){ const FimHit *p=(const FimHit*)a, *q=(const FimHit*)b; return p->y!=q->y?(p->y<q->y?-1:1):(p->x>q->x)-(p->x<q->x); }

/* all = 0: at most one result, the most confident position. all = 1: one result per match (positions overlapping by more than half a template merge into the best one), sorted from the top. The caller frees *out.
   0 = done, 1 = out of memory, 2 = stopped. */
static int fim_search(FimJob *j, double threshold, double scale, int all, int (*stop)(void), FimHit **out, int *count){
    *out=NULL; *count=0; int tw=j->tw, th=j->th;
    if(tw>j->rw || th>j->rh) return 0;
    j->area=0; memset(j->mean,0,sizeof j->mean); j->var=0; size_t tn=(size_t)tw*(size_t)th;
    for(size_t k=0;k<tn;k++) if(!j->mask || j->mask[4*k]){ j->area++; for(int c=0;c<3;c++) j->mean[c]+=j->tp[4*k+(size_t)c]; }
    if(!j->area) return 0;
    for(int c=0;c<3;c++) j->mean[c]/=j->area;
    for(size_t k=0;k<tn;k++) if(!j->mask || j->mask[4*k]) for(int c=0;c<3;c++){ double d=j->tp[4*k+(size_t)c]-j->mean[c]; j->var+=d*d; }
    j->flat=j->var<=1e-6*j->area;
    /* A template reduced below 8 pixels per side matches everywhere: never reduce further than that. */
    double least=8.0/(tw<th?tw:th); if(scale<least) scale=least;
    if(scale>1) scale=1;
    double step=1/scale; FimLevel v; v.iw=(int)(j->rw*scale); v.ih=(int)(j->rh*scale); v.tw=(int)(tw*scale); v.th=(int)(th*scale); v.w=NULL;
    size_t in=(size_t)v.iw*(size_t)v.ih, sn=(size_t)v.tw*(size_t)v.th; int ow=v.iw-v.tw+1, oh=v.ih-v.th+1; if(ow<1 || oh<1) return 0;
    size_t on=(size_t)ow*(size_t)oh; v.i=NULL; float *map=(float*)calloc(on,sizeof(float)); FimHit *c=NULL; int rc=!map, n=0, cap=0, done=3;
    if(!rc && scale==1 && !j->mask && !j->flat && threshold>=50) done=fim_bound_map(j,threshold-0.05,all,stop,map);
    if(done!=3) rc=rc?rc:done;
    else if(!rc){
        memset(map,0,sizeof(float)*on); v.i=(float*)malloc(sizeof(float)*(3*in+3*sn+(j->mask?sn:0))); rc=!v.i; const unsigned char *big=j->im+4*((size_t)j->t*(size_t)j->iw+(size_t)j->l);
        if(!rc){ v.t=v.i+3*in; if(j->mask) v.w=v.t+3*sn; }
        if(!rc && scale==1){
            for(int y=0;y<v.ih;y++) for(int z=0;z<3;z++){ const unsigned char *p=big+4*(size_t)y*(size_t)j->iw+z; float *o=v.i+(size_t)z*in+(size_t)y*(size_t)v.iw; for(int x=0;x<v.iw;x++) o[x]=p[4*x]; }
            for(size_t k=0;k<sn;k++){ for(size_t z=0;z<3;z++) v.t[z*sn+k]=j->mask && !j->mask[4*k]?0:j->tp[4*k+z]; if(j->mask) v.w[k]=j->mask[4*k]?1:0; }
        } else if(!rc) rc=fim_shrink(big,j->iw,j->rw,j->rh,NULL,step,v.iw,v.ih,v.i,NULL) || fim_shrink(j->tp,tw,tw,th,j->mask,step,v.tw,v.th,v.t,v.w);
        if(!rc) rc=fim_map(&v,j->flat,stop,map);
        free(v.i);
    }
    /* Candidates: local maxima (plateau: its top left corner). The reduced image is out of phase with the template, so scores are lower than the real ones: relax the threshold, re-score at full size. */
    double loose=scale<1?fmax(threshold-40,threshold*0.4):threshold-0.05; int limit=all?5000:step>4?12:24;
    for(int y=0;y<oh && !rc;y++) for(int x=0;x<ow;x++){
        float p=map[(size_t)y*(size_t)ow+(size_t)x]; if(p<loose) continue;
        int top=1; for(int dy=-1;dy<=1 && top;dy++) for(int dx=-1;dx<=1;dx++){ int a=x+dx, b=y+dy; if((!dx && !dy) || a<0 || b<0 || a>=ow || b>=oh || (all && (2*abs(dx)>=v.tw || 2*abs(dy)>=v.th))) continue;      /* one or two pixel template: the neighbour is another result */
            float q=map[(size_t)b*(size_t)ow+(size_t)a]; if(q>p || (q==p && (dy<0 || (!dy && dx<0)))){ top=0; break; } }
        if(!top) continue;
        if(n==cap){ cap=cap?cap*2:256; FimHit *z=(FimHit*)realloc(c,sizeof(FimHit)*(size_t)cap); if(!z){ rc=1; break; } c=z; }
        c[n].x=x; c[n].y=y; c[n++].score=p;
    }
    free(map); if(rc){ free(c); return rc; }
    if(!n){ free(c); return 0; }
    qsort(c,(size_t)n,sizeof *c,fim_by_score); if(n>limit) n=limit;
    int kept=0, reach=scale<1?(int)ceil(step)+1:0;
    for(int k=0;k<n;k++){                                                    /* re-score around each candidate */
        FimHit best={-1,-1,-1}; int cx=(int)lrint(c[k].x*step), cy=(int)lrint(c[k].y*step);
        for(int y=cy-reach;y<=cy+reach;y++) for(int x=cx-reach;x<=cx+reach;x++){
            if(x<0 || y<0 || x>j->rw-tw || y>j->rh-th) continue;
            if(stop && stop()){ free(c); return 2; }
            double p=fim_exact(j,x,y); if(p>best.score){ best.x=x; best.y=y; best.score=p; }
        }
        if(best.score>=threshold-1e-6)c[kept++]=best;                       /* not below the threshold, apart from rounding error */
    }
    if(kept) qsort(c,(size_t)kept,sizeof *c,fim_by_score);
    if(!all && kept) kept=1;
    if(all){ int m=0; for(int k=0;k<kept && m<FIM_MAX_HITS;k++){ int near=0; for(int i=0;i<m && !near;i++) near=2*abs(c[i].x-c[k].x)<tw && 2*abs(c[i].y-c[k].y)<th; if(!near) c[m++]=c[k]; }
        kept=m; if(kept) qsort(c,(size_t)kept,sizeof *c,fim_by_place); }
    *out=c; *count=kept; return 0;
}
#endif
