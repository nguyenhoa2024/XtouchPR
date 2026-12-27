// Image-in-image search for screen.find_image, image:find_image. Plain C, static functions only; own work. Test: tests/handbook/findimage.lua, tests/compat/observed_cs.lua.
// Confidence as measured on the original with small made-up pictures: 100 * (1 - 2 * D / sqrt(Et * Ei)). D: sum of the squared differences, Et / Ei: sums of the squares of the template / of the
// place in the image, each over red, green, blue AND alpha (255 when opaque). With a mask: 100 * C / sqrt(Et * Ei), C: sum of the products, counted where the mask is not 0, channel by channel.
// `downscale` < 1: search the reduced image, then re-score each candidate at full size.
#ifndef MOC_FIND_IMAGE_H
#define MOC_FIND_IMAGE_H
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include "ShapeCore.h"
#define FIM_MAX_HITS 100000
#define FIM_NONE (-1e30f)
typedef struct { int x, y; double score; } FimHit;
typedef struct { const unsigned char *im; int iw, l, t, rw, rh; const unsigned char *tp, *mask; int tw, th, opaque; double et; int flat; } FimJob;      /* search region inside the image + template at full size; tp is 0 where the mask is 0; opaque: every alpha counts, as 255 */
typedef struct { int iw, ih, tw, th, planes; float *i, *t, *w; double ea; } FimLevel;      /* i, t, w: consecutive planes; w = NULL: every template pixel has weight 1; ea: alpha energy when alpha is no plane */

static inline double fim_score(double et, double ei, double c, int masked){
    double n=sqrt(et*ei); if(!(n>0)) return masked?100:-100;                 /* nothing but transparent black */
    double p=masked?100*c/n:100*(1-2*(et+ei-2*c)/n); return p<100?p>-100?rint(p*1e6)/1e6:-100:100;       /* rounded: equally good matches get the same score */
}
/* Area average: destination pixel x covers [x*step, (x+1)*step). */
static int fim_shrink(const unsigned char *src, int stride, int sw, int sh, double step, int dw, int dh, int planes, float *out){
    int n=(int)step;
    if(step==n && (n&(n-1))==0 && n*dw<=sw && n*dh<=sh){                     /* 2, 4, 8: plain sums, the same numbers */
        const float k=1.f/(float)(n*n); int *sum=(int*)malloc(sizeof(int)*4u*(size_t)dw); if(!sum) return 1;
        for(int y=0;y<dh;y++){
            memset(sum,0,sizeof(int)*4u*(size_t)dw);
            for(int v=0;v<n;v++){ const unsigned char *p=src+4*(size_t)(y*n+v)*(size_t)stride; for(int x=0;x<dw;x++){ int *t=sum+4*x; for(int u=0;u<n;u++,p+=4){ t[0]+=p[0]; t[1]+=p[1]; t[2]+=p[2]; t[3]+=p[3]; } } }
            for(int z=0;z<planes;z++){ float *o=out+((size_t)z*(size_t)dh+(size_t)y)*(size_t)dw; for(int x=0;x<dw;x++) o[x]=(float)sum[4*x+z]*k; }
        }
        free(sum); return 0;
    }
    double *line=(double*)malloc(sizeof(double)*(size_t)dw), *share=(double*)malloc(sizeof(double)*((size_t)n+3)*(size_t)dw); float *row=(float*)malloc(sizeof(float)*(size_t)dw*(size_t)sh*(size_t)planes);
    if(!row || !line || !share){ free(row); free(line); free(share); return 1; }
    const int most=n+3; for(int x=0;x<dw;x++){ double a=x*step, b=fmin((x+1)*step,sw), *w=share+(size_t)x*(size_t)most; int k=(int)a, i=0; for(;k<b;k++) w[i++]=fmin(b,k+1)-fmax(a,k); w[i]=0; }
    for(int y=0;y<sh;y++) for(int x=0;x<dw;x++){
        double a=x*step, b=fmin((x+1)*step,sw), s[4]={0,0,0,0}; const double *w=share+(size_t)x*(size_t)most; const unsigned char *p=src+4*((size_t)y*(size_t)stride+(size_t)(int)a);
        for(;*w>0;w++,p+=4){ s[0]+=*w*p[0]; s[1]+=*w*p[1]; s[2]+=*w*p[2]; s[3]+=*w*p[3]; }
        for(int z=0;z<planes;z++) row[((size_t)z*(size_t)sh+(size_t)y)*(size_t)dw+(size_t)x]=(float)(s[z]/(b-a));
    }
    for(int y=0;y<dh;y++){
        double a=y*step, b=fmin((y+1)*step,sh);
        for(int z=0;z<planes;z++){
            memset(line,0,sizeof(double)*(size_t)dw); float *o=out+((size_t)z*(size_t)dh+(size_t)y)*(size_t)dw;
            for(int k=(int)a;k<b;k++){ const double c=fmin(b,k+1)-fmax(a,k); const float *q=row+((size_t)z*(size_t)sh+(size_t)k)*(size_t)dw; for(int x=0;x<dw;x++) line[x]+=c*q[x]; }
            for(int x=0;x<dw;x++) o[x]=(float)(line[x]/(b-a));
        }
    }
    free(row); free(line); free(share); return 0;
}
static void fim_planes(const unsigned char *src, int stride, int w, int h, int planes, float *out){
    for(int z=0;z<planes;z++) for(int y=0;y<h;y++){ const unsigned char *p=src+4*(size_t)y*(size_t)stride+z; for(int x=0;x<w;x++) *out++=p[4*x]; }
}
/* Scores of EVERY position at one scale. 0 = done, 1 = out of memory, 2 = stopped. */
static int fim_map(const FimLevel *v, int flat, int (*stop)(void), float *score){
    int iw=v->iw, ih=v->ih, tw=v->tw, th=v->th, P=v->planes, ow=iw-tw+1, oh=ih-th+1, rc=0; size_t in=(size_t)iw*(size_t)ih, tn=(size_t)tw*(size_t)th, on=(size_t)ow*(size_t)oh;
    double et=v->ea; for(size_t k=0;k<(size_t)P*tn;k++) et+=!v->w?(double)v->t[k]*v->t[k]:v->w[k]>0?(double)v->t[k]*v->t[k]/v->w[k]:0;
    float *part=(float*)malloc(sizeof(float)*(on+(v->w?(size_t)P*in:0))); double *num=(double*)calloc(on*2,sizeof(double)); if(!part || !num){ free(part); free(num); return 1; }
    double *win=num+on;                                                      /* num: sum of products; win: energy of the window */
    if(!flat || v->w){ rc=shp_correlate_planes(v->i,iw,ih,v->t,tw,th,P,stop,part); if(!rc) for(size_t k=0;k<on;k++) num[k]=part[k]; }
    if(v->w){
        float *sq=part+on; for(size_t k=0;k<(size_t)P*in;k++) sq[k]=v->i[k]*v->i[k];
        if(!rc) rc=shp_correlate_planes(sq,iw,ih,v->w,tw,th,P,stop,part);
        if(!rc) for(size_t k=0;k<on;k++) win[k]=part[k];
    } else {
        double *col=(double*)calloc((size_t)iw*5u,sizeof(double)); if(!col) rc=rc?rc:1;
        for(int y=0;y<ih && !rc;y++){
            if(!(y&63) && stop && stop()){ rc=2; break; }
            for(int c=0;c<P;c++){ const float *add=v->i+(size_t)c*in+(size_t)y*(size_t)iw, *sub=y>=th?add-(size_t)th*(size_t)iw:NULL; double *s=col+(size_t)c*(size_t)iw, *q=col+4u*(size_t)iw;
                for(int x=0;x<iw;x++){ double a=add[x], b=sub?sub[x]:0; s[x]+=a-b; q[x]+=a*a-b*b; } }
            if(y<th-1) continue;
            double s[5]={0,0,0,0,0};
            for(int x=0;x<iw;x++){
                for(int c=0;c<5;c++) s[c]+=col[(size_t)c*(size_t)iw+(size_t)x]-(x>=tw?col[(size_t)c*(size_t)iw+(size_t)(x-tw)]:0);
                if(x<tw-1) continue;
                size_t at=(size_t)(y-th+1)*(size_t)ow+(size_t)(x-tw+1); win[at]=s[4]; if(flat) for(int c=0;c<P;c++) num[at]+=v->t[(size_t)c*tn]*s[c];
            }
        }
        free(col);
    }
    if(!rc) for(size_t k=0;k<on;k++) score[k]=(float)fim_score(et,win[k]>0?win[k]+v->ea:v->ea,num[k]+v->ea,v->w!=NULL);
    free(part); free(num); return rc;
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
/* Exact score of one position at full size (x, y inside the search region). */
static double fim_exact(const FimJob *j, int x, int y){
    double c=0, e=0;
    for(int v=0;v<j->th;v++){
        const unsigned char *a=j->im+4*((size_t)(j->t+y+v)*(size_t)j->iw+(size_t)(j->l+x)), *b=j->tp+4*(size_t)v*(size_t)j->tw; c+=fim_dot(a,b,4*j->tw);
        if(!j->mask) e+=fim_dot(a,a,4*j->tw); else { const unsigned char *m=j->mask+4*(size_t)v*(size_t)j->tw; uint32_t q=0; for(int k=0;k<4*j->tw;k++) q+=m[k]?(uint32_t)a[k]*a[k]:0; e+=q; }
    }
    return fim_score(j->et,e,c,j->mask!=NULL);
}
static int fim_by_least(const void *a, const void *b){ const FimHit *p=(const FimHit*)a, *q=(const FimHit*)b; return p->score!=q->score?(p->score<q->score?-1:1):p->y-q->y; }
/* Scores of every position that can reach `least`, at full size, FIM_NONE elsewhere. A position is given up as soon as its difference is certainly too large. The least difference of two areas follows from
   their sums and energies alone: n * (difference of the means)^2 + (difference of the contrasts)^2, contrast = root of the energy around the mean. Tested over a 2 x 2 grid, then over bands of rows, then band by
   band with the exact difference. What is left gets fim_exact. Several times faster than fim_map.
   all = 0: only the best position is needed, so the bound rises with every better one; the most promising places are looked at first. 0 = done, 1 = out of memory, 2 = stopped, 3 = too much work left (use fim_map). */
#define FIM_BANDS 16
typedef struct { int y, n; double e, con, s[3]; } FimBand;                   /* template rows y..y+n-1: energy, contrast, sums per channel */
typedef struct { const FimJob *j; size_t row; const uint32_t *sum; const double *sq; const unsigned char *tp; FimBand band[FIM_BANDS]; int bands; double work; } FimBound;
static int fim_band_order(const void *a, const void *b){ const FimBand *p=(const FimBand*)a, *q=(const FimBand*)b; double u=p->con*p->con/p->n, v=q->con*q->con/q->n; return u<v?1:u>v?-1:p->y-q->y; }
static double fim_around(double e, const double *s, double n){ double v=e-(s[0]*s[0]+s[1]*s[1]+s[2]*s[2])/n; return v>1e-9*e?sqrt(v):0; }
static double fim_least(FimBound *f, int x, int y, double most, double *part, double *own){      /* least difference of a position, or more than `most`; part: per band, own: energy of the image there */
    int tw=f->j->tw, bands=f->bands; size_t row=f->row; const uint32_t *P=f->sum+3*row*(size_t)y; const double *q0=f->sq+row*(size_t)y; double rest=0;
    for(int k=0;k<bands;k++){
        const FimBand *b=f->band+k; const uint32_t *U=P+3*row*(size_t)b->y, *V=U+3*row*(size_t)b->n; double q=0, s[3], n=(double)b->n*tw; for(int z=0;z<3;z++,U+=row,V+=row){ s[z]=(double)(V[x+tw]-V[x]-U[x+tw]+U[x]); double d=s[z]-b->s[z]; q+=d*d; }
        const double *S=q0+row*(size_t)b->y, *T=S+row*(size_t)b->n; own[k]=T[x+tw]-T[x]-S[x+tw]+S[x]; double d=fim_around(own[k],s,n)-b->con; part[k]=(q/n+d*d)*(1-1e-9); rest+=part[k];
        if(rest>most+1e-6){ f->work+=12*(k+1); return rest; }
    }
    f->work+=12*bands; return rest;
}
static double fim_try(FimBound *f, int x, int y, double most){               /* score of a position, or FIM_NONE when its difference is larger than `most` */
    const FimJob *j=f->j; int tw=j->tw, bands=f->bands, k; double part[FIM_BANDS], own[FIM_BANDS], seen=0, rest=fim_least(f,x,y,most,part,own); if(rest>most+1e-6) return FIM_NONE;
    const unsigned char *at=j->im+4*((size_t)(j->t+y)*(size_t)j->iw+(size_t)(j->l+x));
    for(k=0;k<bands;k++){
        const FimBand *b=f->band+k; uint64_t dot=0; for(int v=b->y;v<b->y+b->n;v++) dot+=fim_dot(f->tp+4*(size_t)v*(size_t)tw,at+4*(size_t)v*(size_t)j->iw,4*tw);
        seen+=b->e+own[k]-2*(double)dot; rest-=part[k]; f->work+=(double)b->n*tw+20; if(seen+rest>most+1e-6) return FIM_NONE;
    }
    f->work+=(double)tw*j->th; return fim_exact(j,x,y);
}
static int fim_bound_map(const FimJob *j, double least, int all, int (*stop)(void), float *map){
    int tw=j->tw, th=j->th, ow=j->rw-tw+1, oh=j->rh-th+1; if(tw<4 || th<4) return 3;
    size_t row=(size_t)j->rw+1, lines=(size_t)j->rh+1; uint32_t *sum=(uint32_t*)malloc(sizeof(uint32_t)*3*row*lines); double *sq=(double*)malloc(sizeof(double)*row*lines), *low=(double*)malloc(sizeof(double)*(size_t)ow); unsigned char *tp=(unsigned char*)malloc(4*(size_t)tw*(size_t)th); FimHit *near=(FimHit*)malloc(sizeof(FimHit)*(size_t)oh);
    int rc=!sum || !sq || !low || !tp || !near; if(rc) goto end;
    memcpy(tp,j->tp,4*(size_t)tw*(size_t)th); for(size_t k=0;k<(size_t)tw*(size_t)th;k++) tp[4*k+3]=0;
    memset(sum,0,sizeof(uint32_t)*3*row); memset(sq,0,sizeof(double)*row);
    for(int y=0;y<j->rh;y++){                                                /* summed-area tables: three planes per line, and the squares */
        if(!(y&63) && stop && stop()){ rc=2; goto end; }
        const unsigned char *p=j->im+4*((size_t)(j->t+y)*(size_t)j->iw+(size_t)j->l); uint32_t *o=sum+3*row*(size_t)(y+1), *up=o-3*row; double *q=sq+row*(size_t)(y+1), *qu=q-row, t=0; uint32_t a=0,b=0,c=0; o[0]=o[row]=o[2*row]=0; q[0]=0;
        for(int x=0;x<j->rw;x++,p+=4){ a+=p[0]; b+=p[1]; c+=p[2]; t+=p[0]*p[0]+p[1]*p[1]+p[2]*p[2]; o[x+1]=up[x+1]+a; o[row+(size_t)x+1]=up[row+(size_t)x+1]+b; o[2*row+(size_t)x+1]=up[2*row+(size_t)x+1]+c; q[x+1]=qu[x+1]+t; }
    }
    int gx[3]={0,tw/2,tw}, gy[3]={0,th/2,th}; double cell[4], ts[3][4], ea=65025.0*tw*th;
    for(int c=0;c<4;c++){ int u=c&1, v=c>>1; cell[c]=(double)(gx[u+1]-gx[u])*(gy[v+1]-gy[v]); for(int z=0;z<3;z++){ double s=0; for(int y=gy[v];y<gy[v+1];y++) for(int x=gx[u];x<gx[u+1];x++) s+=tp[4*((size_t)y*(size_t)tw+(size_t)x)+(size_t)z]; ts[z][c]=s; } }
    FimBound f; f.j=j; f.row=row; f.sum=sum; f.sq=sq; f.tp=tp; f.work=0; f.bands=th<FIM_BANDS?th:FIM_BANDS;
    for(int k=0;k<f.bands;k++){ FimBand *b=f.band+k; b->y=th*k/f.bands; b->n=th*(k+1)/f.bands-b->y; b->e=0; b->s[0]=b->s[1]=b->s[2]=0; const unsigned char *q=tp+4*(size_t)b->y*(size_t)tw; for(int i=0;i<b->n*tw;i++,q+=4) for(int c=0;c<3;c++){ b->e+=q[c]*q[c]; b->s[c]+=q[c]; } b->con=fim_around(b->e,b->s,(double)b->n*tw); }
    qsort(f.band,(size_t)f.bands,sizeof(FimBand),fim_band_order);
    double k2=(100-least)/200+1e-8, limit=(least>=93 && tw*th<=4096?90.0:45.0)*ow*oh; k2*=k2*j->et; int rows=0;                                                       /* a position counts when D * D <= k2 * Ei; limit: about what fim_map takes; a small template with a high threshold is worth trying longer */
    for(int y=0;y<oh;y++){                                                   /* map: D * D / Ei with the least possible D */
        if(!(y&31) && stop && stop()){ rc=2; goto end; }
        const double *q0=sq+row*(size_t)y, *q1=q0+row*(size_t)th; float *out=map+(size_t)y*(size_t)ow; for(int x=0;x<ow;x++) low[x]=0;
        for(int z=0;z<3;z++){
            const uint32_t *A=sum+3*row*(size_t)y+row*(size_t)z, *B=A+3*row*(size_t)gy[1], *C=A+3*row*(size_t)th; const int m=gx[1]; const double t0=ts[z][0], t1=ts[z][1], t2=ts[z][2], t3=ts[z][3], n0=1/cell[0], n1=1/cell[1], n2=1/cell[2], n3=1/cell[3];
            for(int x=0;x<ow;x++){
                double a=(double)(B[x+m]-B[x]-A[x+m]+A[x])-t0, b=(double)(B[x+tw]-B[x+m]-A[x+tw]+A[x+m])-t1, c=(double)(C[x+m]-C[x]-B[x+m]+B[x])-t2, d=(double)(C[x+tw]-C[x+m]-B[x+tw]+B[x+m])-t3;
                low[x]+=a*a*n0+b*b*n1+c*c*n2+d*d*n3;
            }
        }
        FimHit best={-1,y,1e300}; for(int x=0;x<ow;x++){ double r=low[x]*low[x]/(q1[x+tw]-q1[x]-q0[x+tw]+q0[x]+ea); out[x]=(float)(r*(1-1e-6)); if(r<best.score){ best.x=x; best.score=r; } }
        if(!all && best.score<=k2) near[rows++]=best;
    }
#define FIM_MOST(x,y) sqrt(k2*(sq[row*(size_t)((y)+th)+(size_t)((x)+tw)]-sq[row*(size_t)((y)+th)+(size_t)(x)]-sq[row*(size_t)(y)+(size_t)((x)+tw)]+sq[row*(size_t)(y)+(size_t)(x)]+ea))
    if(rows){                                                                /* a good place found early saves most of the work: the best ones of the most promising rows */
        qsort(near,(size_t)rows,sizeof *near,fim_by_least); double top=least, part[FIM_BANDS], own[FIM_BANDS];
        for(int k=0;k<rows && k<24 && near[k].score<=k2;k++){
            int y=near[k].y, m=0; FimHit few[8]; const float *out=map+(size_t)y*(size_t)ow;                                                /* a shift inside an even margin changes no sum: more than one per row */
            for(int x=0;x<ow;x++) if(out[x]<=k2){ double d=fim_least(&f,x,y,m==8?few[7].score:1e300,part,own); if(m==8 && d>=few[7].score) continue;
                int i=m<8?m++:7; while(i && few[i-1].score>d){ few[i]=few[i-1]; i--; } few[i].x=x; few[i].y=y; few[i].score=d; }
            for(int i=0;i<m;i++){ double p=fim_try(&f,few[i].x,y,FIM_MOST(few[i].x,y)); if(p>top){ top=p; k2=(100-top)/200+2e-8; k2*=k2*j->et; least=top-2e-6; } }
        }
    }
    f.work=0;
    for(int y=0;y<oh;y++){
        if(!(y&15) && stop && stop()){ rc=2; goto end; }
        if(f.work>limit*0.06 && f.work*oh>limit*y){ rc=3; goto end; }         /* at this rate the transform is faster */
        float *out=map+(size_t)y*(size_t)ow;
        for(int x=0;x<ow;x++){
            if(out[x]>k2){ out[x]=FIM_NONE; continue; }
            double p=fim_try(&f,x,y,FIM_MOST(x,y)); out[x]=FIM_NONE; if(p<least || (!all && p<=least)) continue;
            out[x]=(float)p; if(all) continue;
            if(p>=100){ for(size_t k=(size_t)y*(size_t)ow+(size_t)x+1;k<(size_t)ow*(size_t)oh;k++) map[k]=FIM_NONE; goto end; }      /* one result wanted: nothing later can be better */
            least=p; k2=(100-least)/200+1e-8; k2*=k2*j->et;
        }
    }
#undef FIM_MOST
end:
    free(sum); free(sq); free(low); free(tp); free(near); return rc;
}
static int fim_by_score(const void *a, const void *b){ const FimHit *p=(const FimHit*)a, *q=(const FimHit*)b; return p->score!=q->score?(p->score<q->score?1:-1):p->y!=q->y?(p->y<q->y?-1:1):(p->x>q->x)-(p->x<q->x); }

/* c: sorted, best first. Keeps one result per match, as the original does: a place that covers a better one (more than a tenth of both areas together) is dropped, and in any case it replaces the equally
   good ones that it covers, so an even area gives its last place. */
static int fim_merge(FimHit *c, int n, int tw, int th, int ow, int oh, int (*stop)(void), int *kept){
    int gw=ow/tw+3, gh=oh/th+3, m=0, rc=0; *kept=0; int *head=(int*)malloc(sizeof(int)*(size_t)gw*(size_t)gh), *next=(int*)malloc(sizeof(int)*(size_t)n); if(!head || !next) rc=1;
    else for(size_t k=0;k<(size_t)gw*(size_t)gh;k++) head[k]=-1;
    for(int k=0;k<n && !rc;k++){
        if(!(k&4095) && stop && stop()){ rc=2; break; }
        int gx=c[k].x/tw+1, gy=c[k].y/th+1, covered=0;                        /* c[0..m-1]: results so far, linked per cell of the size of the template */
        for(int v=gy-1;v<=gy+1;v++) for(int u=gx-1;u<=gx+1;u++) for(int *i=head+v*gw+u;*i>=0;){
            FimHit *o=c+*i; int a=tw-abs(o->x-c[k].x), b=th-abs(o->y-c[k].y); if(a<=0 || b<=0 || 11.0*a*b<=2.0*tw*th){ i=next+*i; continue; }
            if(o->score>c[k].score){ covered=1; i=next+*i; } else { o->x=-1; *i=next[*i]; }
        }
        if(covered) continue;
        c[m]=c[k]; next[m]=head[gy*gw+gx]; head[gy*gw+gx]=m; m++;
    }
    for(int k=0;k<m;k++) if(c[k].x>=0 && *kept<FIM_MAX_HITS) c[(*kept)++]=c[k];
    free(head); free(next); return rc;
}
/* all = 0: at most one result, the most confident position, the first one of several. all = 1: one result per match, best first, equally good ones from the top. The caller frees *out.
   0 = done, 1 = out of memory, 2 = stopped. */
static int fim_search(FimJob *j, double threshold, double scale, int all, int (*stop)(void), FimHit **out, int *count){
    *out=NULL; *count=0; int tw=j->tw, th=j->th;
    if(tw>j->rw || th>j->rh) return 0;
    size_t tn=(size_t)tw*(size_t)th; j->et=0; j->flat=!j->mask; for(size_t k=0;k<4*tn;k++){ j->et+=(double)j->tp[k]*j->tp[k]; if(j->tp[k]!=j->tp[k&3]) j->flat=0; }
    if(!(j->et>0) && !j->mask){                                              /* nothing but transparent black: -100 at every place */
        if(all || threshold>-100) return 0;
        *out=(FimHit*)malloc(sizeof(FimHit)); if(!*out) return 1; (*out)->x=(*out)->y=0; (*out)->score=-100; *count=1; return 0;
    }
    /* A template reduced below 8 pixels per side matches everywhere: never reduce further than that. */
    double least=8.0/(tw<th?tw:th); if(scale<least) scale=least;
    if(scale>1) scale=1;
    double step=1/scale; FimLevel v; memset(&v,0,sizeof v); v.iw=(int)(j->rw*scale); v.ih=(int)(j->rh*scale); v.tw=(int)(tw*scale); v.th=(int)(th*scale); v.planes=j->opaque?3:4;
    size_t in=(size_t)v.iw*(size_t)v.ih, sn=(size_t)v.tw*(size_t)v.th, P=(size_t)v.planes; int ow=v.iw-v.tw+1, oh=v.ih-v.th+1; if(ow<1 || oh<1) return 0;
    size_t on=(size_t)ow*(size_t)oh; float *map=(float*)malloc(sizeof(float)*on); FimHit *c=NULL; int rc=!map, n=0, cap=0, done=3; if(map) for(size_t k=0;k<on;k++) map[k]=FIM_NONE;
    if(!rc && scale==1 && !j->mask && !j->flat && j->opaque && threshold>=50) done=fim_bound_map(j,threshold-2e-6,all,stop,map);
    else if(!rc && scale==1 && !j->mask && !j->flat && j->opaque && !all){    /* the best place however bad it is: most often a good one, which the quick search finds; only without one the whole map is needed */
        done=fim_bound_map(j,90-2e-6,0,stop,map); if(!done){ size_t k=0; while(k<on && map[k]<=FIM_NONE) k++; if(k==on) done=3; } }
    if(done!=3) rc=rc?rc:done;
    else if(!rc){
        v.i=(float*)malloc(sizeof(float)*P*(in+sn*(j->mask?2:1))); rc=!v.i; const unsigned char *big=j->im+4*((size_t)j->t*(size_t)j->iw+(size_t)j->l);
        if(!rc){ v.t=v.i+P*in; if(j->mask) v.w=v.t+P*sn; if(j->opaque) v.ea=65025.0*(double)sn; }
        if(!rc && scale==1){ fim_planes(big,j->iw,v.iw,v.ih,v.planes,v.i); fim_planes(j->tp,tw,tw,th,v.planes,v.t); if(v.w) fim_planes(j->mask,tw,tw,th,v.planes,v.w); }
        else if(!rc) rc=fim_shrink(big,j->iw,j->rw,j->rh,step,v.iw,v.ih,v.planes,v.i) || fim_shrink(j->tp,tw,tw,th,step,v.tw,v.th,v.planes,v.t) || (v.w && fim_shrink(j->mask,tw,tw,th,step,v.tw,v.th,v.planes,v.w));
        if(!rc && v.w) for(size_t k=0;k<P*sn;k++) v.w[k]=scale==1?v.w[k]>0:v.w[k]/255;
        if(!rc) rc=fim_map(&v,j->flat,stop,map);
        free(v.i);
    }
    /* Candidates. Full size: every place that is good enough. Reduced: local maxima (plateau: its top left corner); there the image is out of phase with the template and scores lower, so the threshold is relaxed. */
    int whole=scale==1, limit=all?5000:step>4?12:24; double loose=whole?threshold-1e-3:j->mask?threshold-8:fmax(threshold-40,threshold*0.4);
    if(whole && !all && !rc){ float top=FIM_NONE; for(size_t k=0;k<on;k++) if(map[k]>top) top=map[k]; if(top-1e-3>loose) loose=top-(done==3 && !j->flat?1e-3:0); }      /* the transform is not exact in the last digits */
    for(int y=0;y<oh && !rc;y++) for(int x=0;x<ow;x++){
        float p=map[(size_t)y*(size_t)ow+(size_t)x]; if(p<loose) continue;
        int top=1; if(!whole) for(int dy=-1;dy<=1 && top;dy++) for(int dx=-1;dx<=1;dx++){ int a=x+dx, b=y+dy; if((!dx && !dy) || a<0 || b<0 || a>=ow || b>=oh) continue;
            float q=map[(size_t)b*(size_t)ow+(size_t)a]; if(q>p || (q==p && (dy<0 || (!dy && dx<0)))){ top=0; break; } }
        if(!top) continue;
        if(n==cap){ cap=cap?cap*2:256; FimHit *z=(FimHit*)realloc(c,sizeof(FimHit)*(size_t)cap); if(!z){ rc=1; break; } c=z; }
        c[n].x=x; c[n].y=y; c[n++].score=p;
    }
    free(map); if(rc){ free(c); return rc; }
    if(!n){ free(c); return 0; }
    if(!whole){ qsort(c,(size_t)n,sizeof *c,fim_by_score); if(n>limit) n=limit; }
    int kept=0, reach=whole?0:(int)ceil(step)+1, rough=whole && all && (j->flat || (double)n*(double)tn>4e7);                      /* rough: the scores of the map are good enough to choose with */
    for(int k=0;k<n;k++){                                                    /* re-score around each candidate */
        FimHit best={-1,-1,-1e30}; int cx=whole?c[k].x:(int)lrint(c[k].x*step), cy=whole?c[k].y:(int)lrint(c[k].y*step);
        if(stop && !(k&15) && stop()){ free(c); return 2; }
        if(rough) best=c[k];
        else for(int y=cy-reach;y<=cy+reach;y++) for(int x=cx-reach;x<=cx+reach;x++){
            if(x<0 || y<0 || x>j->rw-tw || y>j->rh-th) continue;
            double p=fim_exact(j,x,y); if(p>best.score){ best.x=x; best.y=y; best.score=p; }
        }
        if(best.score>=threshold-1e-6){ if(all) c[kept++]=best; else if(!kept || fim_by_score(&best,c)<0){ c[0]=best; kept=1; if(whole && best.score>=100) break; } }      /* not below the threshold, apart from rounding error */
    }
    if(all && kept){ qsort(c,(size_t)kept,sizeof *c,fim_by_score); rc=fim_merge(c,kept,tw,th,j->rw-tw+1,j->rh-th+1,stop,&kept); if(rc){ free(c); return rc; } for(int k=0;k<kept && rough;k++) c[k].score=fim_exact(j,c[k].x,c[k].y); }
    *out=c; *count=kept; return 0;
}
#endif
