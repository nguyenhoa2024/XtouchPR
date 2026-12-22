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
    float *part=(float*)malloc(sizeof(float)*(on+(v->w?in:0)+tn)); double *num=(double*)calloc(on*2,sizeof(double)); if(!part || !num){ free(part); free(num); return 1; }
    double *win=num+on; float *plane=part+on, *tpl=plane+(v->w?in:0);          /* num: numerator; win: variance of the window (single-colour template: sum of squared differences) */
    if(!flat) for(int c=0;c<3 && !rc;c++){
        for(size_t k=0;k<tn;k++) tpl[k]=(float)((v->w?v->w[k]:1)*(v->t[c*tn+k]-mean[c]));
        rc=shp_correlate(v->i+c*in,iw,ih,tpl,tw,th,stop,part); if(!rc) for(size_t k=0;k<on;k++) num[k]+=part[k];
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
    size_t on=(size_t)ow*(size_t)oh; v.i=(float*)malloc(sizeof(float)*(3*in+3*sn+(j->mask?sn:0))); float *map=(float*)calloc(on,sizeof(float)); FimHit *c=NULL; int rc=!v.i || !map, n=0, cap=0;
    if(!rc){ v.t=v.i+3*in; if(j->mask) v.w=v.t+3*sn;
        rc=fim_shrink(j->im+4*((size_t)j->t*(size_t)j->iw+(size_t)j->l),j->iw,j->rw,j->rh,NULL,step,v.iw,v.ih,v.i,NULL) || fim_shrink(j->tp,tw,tw,th,j->mask,step,v.tw,v.th,v.t,v.w); }
    if(!rc) rc=fim_map(&v,j->flat,stop,map);
    free(v.i);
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
