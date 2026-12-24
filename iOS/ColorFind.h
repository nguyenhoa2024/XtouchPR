// Colour matching and multi-point colour search (screen.*, image:*). Plain C, static functions only; own work. Test: tests/compat/image_color.lua, tests/colorfind.c.
// The similarity numbers reproduce values observed on the original engine (all degrees 1..100, one, two and three channels).
#ifndef MOC_COLOR_FIND_H
#define MOC_COLOR_FIND_H
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* Similarity 0..100 of two colours. alg 0: product of the channel similarities; 1: Manhattan distance; 2: Euclidean distance. */
static inline int cf_sim(int alg, int dr, int dg, int db){
    if(alg==1) return ((765-dr-dg-db)*8600)>>16;
    if(alg==2) return (int)(100.0*(1-sqrt((dr*dr+dg*dg+db*db)/195075.0))+0.5);
    unsigned v=(unsigned)(((uint64_t)((255-dr)*(255-dg)*(255-db))*100)>>24); return v ? (int)v+2 : 0;
}
enum { CF_OFFSET, CF_PRODUCT, CF_SUM, CF_SQUARES, CF_ALL, CF_NONE };
/* One point. The pixel hits when its colour is inside the limits of `kind`, inverted by `inv`. lo/span: a box (per channel) no hit can be outside of. */
typedef struct { int x, y; unsigned char c[3], alg, kind, inv; int limit[3]; uint32_t bound; unsigned char lo[4], span[4], lo4[16], span4[16]; } CfRule;      /* lo4, span4: the box repeated for four pixels */

static void cf_box(CfRule *r, const int d[3]){
    for(int k=0;k<3;k++){ int a=r->c[k]-d[k], b=r->c[k]+d[k]; if(a<0) a=0; if(b>255) b=255; r->lo[k]=(unsigned char)a; r->span[k]=(unsigned char)(b-a); }
    r->lo[3]=0; r->span[3]=255; for(int k=0;k<16;k++){ r->lo4[k]=r->lo[k&3]; r->span4[k]=r->span[k&3]; }
}
static void cf_offset(CfRule *r, uint32_t color, uint32_t off){             /* channel differences up to the channels of `off` */
    r->kind=CF_OFFSET; r->inv=0; r->alg=0;
    for(int k=0;k<3;k++){ r->c[k]=(unsigned char)(color>>(16-8*k)); r->limit[k]=(int)(off>>(16-8*k))&255; }
    cf_box(r,r->limit);
}
/* similarity >= degree (inv: similarity < degree) */
static void cf_degree(CfRule *r, uint32_t color, int degree, int alg, int inv){
    int d=0, box[3]; r->alg=(unsigned char)alg; r->inv=(unsigned char)inv; for(int k=0;k<3;k++) r->c[k]=(unsigned char)(color>>(16-8*k));
    if(degree<=0){ r->kind=CF_ALL; box[0]=box[1]=box[2]=255; cf_box(r,box); return; }
    if(degree>100){ r->kind=CF_NONE; box[0]=box[1]=box[2]=0; cf_box(r,box); return; }
    if(alg==1){ r->kind=CF_SUM; int s=0; while(s<765 && cf_sim(1,s<255?s+1:255,s<255?0:s<510?s-254:255,s<510?0:s-509)>=degree) s++; r->bound=(uint32_t)s; }
    else if(alg==2){ r->kind=CF_SQUARES; int s=(int)(195075.0*pow((100.5-degree)/100.0,2)); s=s<195075?s:195075; while(s>0 && (int)(100.0*(1-sqrt(s/195075.0))+0.5)<degree) s--; while(s<195075 && (int)(100.0*(1-sqrt((s+1)/195075.0))+0.5)>=degree) s++; r->bound=(uint32_t)s; }
    else { r->kind=CF_PRODUCT; int v=degree-2; if(v<1) v=1; r->bound=(uint32_t)((((uint64_t)v<<24)+99)/100); }
    while(d<255 && cf_sim(alg,d+1,0,0)>=degree) d++;                        /* limit of one channel when the others are equal */
    box[0]=box[1]=box[2]=d; cf_box(r,box);
}
static inline int cf_hit(const CfRule *r, const unsigned char *q){
    int a=abs(q[0]-r->c[0]), b=abs(q[1]-r->c[1]), c=abs(q[2]-r->c[2]), hit;
    switch(r->kind){
    case CF_OFFSET: hit=a<=r->limit[0] && b<=r->limit[1] && c<=r->limit[2]; break;
    case CF_PRODUCT: hit=(uint32_t)((255-a)*(255-b)*(255-c))>=r->bound; break;
    case CF_SUM: hit=(uint32_t)(a+b+c)<=r->bound; break;
    case CF_SQUARES: hit=(uint32_t)(a*a+b*b+c*c)<=r->bound; break;
    case CF_ALL: hit=1; break;
    default: hit=0;
    }
    return hit!=r->inv;
}

/* Bit k set: pixel k (of n <= 16) is inside the box of the rule. The vector part compiles to NEON and SSE2. */
typedef unsigned char CfBytes __attribute__((vector_size(16)));
typedef uint32_t CfWords __attribute__((vector_size(16)));
static inline unsigned cf_box16(const unsigned char *p, int n, CfBytes lo, CfBytes span, const CfRule *r){
    unsigned bits=0;
    if(n==16){
        CfBytes v[4]; CfWords m[4]; memcpy(v,p,64);
        for(int k=0;k<4;k++) m[k]=(CfWords)((CfWords)((v[k]-lo)<=span)==0xffffffffu);
        static const CfWords bit[4]={{1,2,4,8},{16,32,64,128},{256,512,1024,2048},{4096,8192,16384,32768}};
        CfWords any=(m[0]&bit[0])|(m[1]&bit[1])|(m[2]&bit[2])|(m[3]&bit[3]); uint64_t two[2]; memcpy(two,&any,16);
        two[0]|=two[1]; return (unsigned)(two[0]|two[0]>>32);
    }
    for(int k=0;k<n;k++,p+=4) if((unsigned char)(p[0]-r->lo[0])<=r->span[0] && (unsigned char)(p[1]-r->lo[1])<=r->span[1] && (unsigned char)(p[2]-r->lo[2])<=r->span[2]) bits|=1u<<k;
    return bits;
}
static inline int cf_all(const CfRule *r, const ptrdiff_t *at, int n, int miss, const unsigned char *p){
    int bad=0; for(int i=0;i<n;i++) if(!cf_hit(r+i,p+at[i]) && ++bad>miss) return 0;
    return 1;
}
typedef struct { int (*xy)[2]; int count, cap; } CfHits;
static int cf_add(CfHits *h, int x, int y){
    if(h->count==h->cap){ int c=h->cap?h->cap*2:16; void *z=realloc(h->xy,(size_t)c*sizeof *h->xy); if(!z) return 1; h->xy=(int(*)[2])z; h->cap=c; }
    h->xy[h->count][0]=x; h->xy[h->count++][1]=y; return 0;
}
/* px: w*h RGBA. Anchors in l..r x t..b, no point beyond r or b, whatever `miss` says. Points before l or t count when they are inside the picture: the original looks from max(l, -smallest dx) to r - largest dx.
   order 1..8 as documented: 1 up-down left-right, 2 left-right up-down, 3 right-left up-down, 4 up-down right-left, 5 down-up right-left, 6 right-left down-up, 7 left-right down-up, 8 down-up left-right
   (first word = the direction that changes fastest). 0: like 2, but in four rounds: every second row and column from there first, then odd columns, then odd rows the same way
   (what the original does for searches with a tolerance; it decides which of several neighbouring pixels is returned). Stops after `limit` matches. 0 = done, 1 = out of memory, 2 = stopped. */
__attribute__((unused)) static int cf_find(const unsigned char *px, int w, int h, const CfRule *r, int n, int l, int t, int rr, int b, int order, int miss, int limit, int (*stop)(void), CfHits *out){
    if(l<0) l=0;
    if(t<0) t=0;
    if(rr>w-1) rr=w-1;
    if(b>h-1) b=h-1;
    if(n<1) return 0;
    int x0=0, y0=0, x1=0, y1=0;
    for(int i=0;i<n;i++){ if(r[i].x<x0) x0=r[i].x; if(r[i].x>x1) x1=r[i].x; if(r[i].y<y0) y0=r[i].y; if(r[i].y>y1) y1=r[i].y; }
    if(l<-x0) l=-x0;
    if(t<-y0) t=-y0;
    rr-=x1; b-=y1; if(l>rr || t>b) return 0;
    ptrdiff_t few[32], *at=n<=32?few:(ptrdiff_t*)malloc(sizeof(ptrdiff_t)*(size_t)n); if(!at) return 1;
    for(int i=0;i<n;i++) at[i]=((ptrdiff_t)r[i].y*w+r[i].x)*4;
    /* Filter on the point with the smallest box; not possible when points may miss. */
    int pivot=-1; long best=0;
    if(!miss) for(int i=0;i<n;i++) if(!r[i].inv && r[i].kind!=CF_ALL){ long v=(r[i].span[0]+1L)*(r[i].span[1]+1L)*(r[i].span[2]+1L); if(pivot<0 || v<best){ pivot=i; best=v; } }
    CfBytes lo, span; memset(&lo,0,16); memset(&span,255,16);
    if(pivot>=0){ memcpy(&lo,r[pivot].lo4,16); memcpy(&span,r[pivot].span4,16); }
    int byColumn=order==1||order==4||order==5||order==8, left=order==3||order==4||order==5||order==6, up=order==5||order==6||order==7||order==8, rc=0;
    int nx=rr-l+1, ny=b-t+1;
#define CF_BITS(X,Y,N) (pivot<0 ? 0xffffu>>(16-(N)) : cf_box16(px+((size_t)(Y)*(size_t)w+(size_t)(X))*4+at[pivot],(N),lo,span,r+pivot))
    if(!order){
        CfHits later={NULL,0,0};
        for(int round=0;round<2 && !rc;round++){
            later.count=0; const unsigned first=0x5555u;
            for(int v=round;v<ny && !rc;v+=2){
                int y=t+v; if(!(v>>1&63) && stop && stop()){ rc=2; break; }
                for(int u=0;u<nx && !rc;u+=16){
                    int c=nx-u<16?nx-u:16, x=l+u; unsigned m=CF_BITS(x,y,c); if(later.count>=limit) m&=first;
                    for(;m;m&=m-1){
                        int k=__builtin_ctz(m); if(!cf_all(r,at,n,miss,px+((size_t)y*(size_t)w+(size_t)(x+k))*4)) continue;
                        if(!(first>>k&1)){ if(cf_add(&later,x+k,y)){ rc=1; break; } if(later.count>=limit) m&=first|(1u<<k); continue; }
                        if(cf_add(out,x+k,y)){ rc=1; break; }
                        if(out->count>=limit){ free(later.xy); goto done; }
                    }
                }
            }
            for(int i=0;i<later.count && !rc && out->count<limit;i++) if(cf_add(out,later.xy[i][0],later.xy[i][1])) rc=1;
            if(out->count>=limit) break;
        }
        free(later.xy);
    } else if(!byColumn){
        for(int v=0;v<ny && !rc;v++){
            int y=up?b-v:t+v; if(!(v&63) && stop && stop()){ rc=2; break; }
            for(int u=0;u<nx;u+=16){
                int c=nx-u<16?nx-u:16, x=left?rr-u-c+1:l+u; unsigned m=CF_BITS(x,y,c);
                while(m){
                    int k=left?31-__builtin_clz(m):__builtin_ctz(m); m&=~(1u<<k);
                    if(!cf_all(r,at,n,miss,px+((size_t)y*(size_t)w+(size_t)(x+k))*4)) continue;
                    if(cf_add(out,x+k,y)){ rc=1; goto done; }
                    if(out->count>=limit) goto done;
                }
            }
        }
    } else {                                                                /* 16 columns at a time, then the columns of the strip in order */
        for(int u=0;u<nx && !rc;u+=16){
            int c=nx-u<16?nx-u:16, x=left?rr-u-c+1:l+u; unsigned some=0; int from[16], to[16];
            for(int v=0;v<ny;v++){
                if(!(v&255) && stop && stop()){ rc=2; goto done; }
                for(unsigned m=CF_BITS(x,t+v,c);m;m&=m-1){ int k=__builtin_ctz(m); if(!(some>>k&1)){ some|=1u<<k; from[k]=v; } to[k]=v; }
            }
            while(some){
                int k=left?31-__builtin_clz(some):__builtin_ctz(some); some&=~(1u<<k);
                for(int v=from[k];v<=to[k];v++){
                    int y=t+(up?to[k]+from[k]-v:v);
                    if(!cf_all(r,at,n,miss,px+((size_t)y*(size_t)w+(size_t)(x+k))*4)) continue;
                    if(cf_add(out,x+k,y)){ rc=1; goto done; }
                    if(out->count>=limit) goto done;
                }
            }
        }
    }
#undef CF_BITS
done:
    if(at!=few) free(at);
    return rc;
}
#endif
