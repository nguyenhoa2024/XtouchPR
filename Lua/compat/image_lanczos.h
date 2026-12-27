/* image:resize of the original, measured on its pixels (26 Dec 2026, tests/compat/observed_behav2.lua): a separable Lanczos filter, three lobes when no side grows and five otherwise, edges repeated,
   the place between two pixels in 64 steps (rounded along a row, cut off along a column), bytes between the two passes. Columns first, unless the width shrinks while the height grows.
   Part of image.c. Rows are shared out over the cores (iOS/Parallel.h). Every sum takes its products in the order of the filter, each product rounded before it is added, so the bytes are the same with any
   number of threads and on every processor: no fused multiply-add here. */
#include "Parallel.h"
#include "image_cv_v4.h"
typedef struct { int n, *from, *begin, *end; float *w; } Lobes;              /* n weights for each output pixel, the first for source pixel from[i]; those outside begin ... end - 1 are 0 */
static double lobe(double x, int a){ x=fabs(x); if(x>=a) return 0; if(x<1e-12) return 1; double p=3.14159265358979323846*x; return sin(p)*sin(p/a)*a/(p*p); }
static void lobes_free(Lobes *o){ free(o->from); free(o->w); }
static int lobes_make(Lobes *o, int src, int dst, int a, int down){
    double scale=(double)src/dst, f=dst<src?(double)dst/src:1, reach=a/f, step=down?floor(scale*16777216)/16777216:scale;
    o->n=2*(int)ceil(reach)+2; o->from=(int*)malloc(3*(size_t)dst*sizeof(int)); o->w=(float*)calloc((size_t)dst*(size_t)o->n,sizeof(float)); if(!o->from || !o->w){ lobes_free(o); return 1; }
    o->begin=o->from+dst; o->end=o->begin+dst;
    for(int i=0;i<dst;i++){
        double c=(i+0.5)*step-0.5, b=floor(c), at=b+floor((c-b)*64+(down?0:0.5))/64, sum=0; int first=(int)ceil(at-reach), u=0, v=o->n; float *w=o->w+(size_t)i*(size_t)o->n;
        for(int k=0;k<o->n;k++) sum+=lobe((first+k-at)*f,a);
        for(int k=0;k<o->n;k++) w[k]=(float)(lobe((first+k-at)*f,a)/sum);
        while(u<v && w[u]==0) u++;
        while(v>u && w[v-1]==0) v--;
        o->from[i]=first; o->begin[i]=u; o->end[i]=v;
    }
    return 0;
}
/* t + a * b, rounded twice */
#if defined(__ARM_NEON) && defined(__aarch64__)
#define V4_ADD_MUL(t, a, b) (V4)vaddq_f32((float32x4_t)(t),vmulq_n_f32((float32x4_t)(a),(b)))
#else
#define V4_ADD_MUL(t, a, b) ((t)+(a)*(b))
#endif
/* half added, cut off, kept within 0 ... 255 */
V4_INLINE void put4(unsigned char *o, V4 v){ v+=0.5f; const V4 top={255,255,255,255}; I4 m=v>0.f; v=(V4)((I4)v&m); m=v<top; v=(V4)(((I4)v&m)|((I4)top&~m)); I4 r=__builtin_convertvector(v,I4); for(int c=0;c<4;c++) o[c]=(unsigned char)r[c]; }
V4_INLINE void put16(unsigned char *o, V4 a, V4 b, V4 c, V4 d){
#if defined(__ARM_NEON) && defined(__aarch64__)
    const float32x4_t h=vdupq_n_f32(0.5f);                                   /* the conversions stop at 0 and at the largest number by themselves */
    uint16x8_t x=vqmovn_high_u32(vqmovn_u32(vcvtq_u32_f32(vaddq_f32((float32x4_t)a,h))),vcvtq_u32_f32(vaddq_f32((float32x4_t)b,h))), y=vqmovn_high_u32(vqmovn_u32(vcvtq_u32_f32(vaddq_f32((float32x4_t)c,h))),vcvtq_u32_f32(vaddq_f32((float32x4_t)d,h)));
    vst1q_u8(o,vqmovn_high_u16(vqmovn_u16(x),y));
#else
    put4(o,a); put4(o+4,b); put4(o+8,c); put4(o+12,d);
#endif
}
/* n bytes as numbers */
static void to_floats(const unsigned char *s, float *d, size_t n){
    size_t i=0;
#if defined(__ARM_NEON) && defined(__aarch64__)
    for(;i+16<=n;i+=16){ uint8x16_t b=vld1q_u8(s+i); uint16x8_t l=vmovl_u8(vget_low_u8(b)), h=vmovl_high_u8(b); vst1q_f32(d+i,vcvtq_f32_u32(vmovl_u16(vget_low_u16(l)))); vst1q_f32(d+i+4,vcvtq_f32_u32(vmovl_high_u16(l))); vst1q_f32(d+i+8,vcvtq_f32_u32(vmovl_u16(vget_low_u16(h)))); vst1q_f32(d+i+12,vcvtq_f32_u32(vmovl_high_u16(h))); }
#endif
    for(;i<n;i++) d[i]=s[i];
}
typedef struct { const unsigned char *src; unsigned char *dst; int sw, dw, sh, dh, before, after, first, rows; Lobes l; int short_of_memory; } Pass;      /* first: the first output row of this round; rows: how many in one part */
static void part_rows(void *what, size_t part){                             /* rows to a new width */
#ifdef __clang__
#pragma STDC FP_CONTRACT OFF
#endif
    Pass *p=(Pass*)what; const int from=p->first+(int)part*p->rows, to=from+p->rows<p->dh?from+p->rows:p->dh, sw=p->sw, dw=p->dw, n=p->l.n;
    V4 *line=(V4*)malloc(sizeof(V4)*((size_t)p->before+(size_t)sw+(size_t)p->after)), *in=line+p->before; if(!line){ __atomic_store_n(&p->short_of_memory,1,__ATOMIC_RELAXED); return; }
    for(int y=from;y<to;y++){
        unsigned char *o=p->dst+(size_t)y*(size_t)dw*4; to_floats(p->src+(size_t)y*(size_t)sw*4,(float*)(void*)in,4*(size_t)sw);
        for(int x=1;x<=p->before;x++) in[-x]=in[0];
        for(int x=0;x<p->after;x++) in[sw+x]=in[sw-1];
        V4 t[4]; for(int x=0;x<dw;x++){
            const float *w=p->l.w+(size_t)x*(size_t)n; const V4 *q=in+p->l.from[x]; int k=p->l.begin[x], e=p->l.end[x]; V4 s={0,0,0,0};
            for(;k+4<=e;k+=4){ s=V4_ADD_MUL(s,q[k],w[k]); s=V4_ADD_MUL(s,q[k+1],w[k+1]); s=V4_ADD_MUL(s,q[k+2],w[k+2]); s=V4_ADD_MUL(s,q[k+3],w[k+3]); }
            for(;k<e;k++) s=V4_ADD_MUL(s,q[k],w[k]);
            t[x&3]=s; if((x&3)==3){ put16(o,t[0],t[1],t[2],t[3]); o+=16; }
        }
        for(int x=0;x<(dw&3);x++,o+=4) put4(o,t[x]);
    }
    free(line);
}
enum { STRIP=256 };                                                          /* bytes of a row worked on at a time: the rows under one filter then stay in the nearest cache */
static void part_columns(void *what, size_t part){                          /* columns to a new height */
#ifdef __clang__
#pragma STDC FP_CONTRACT OFF
#endif
    Pass *p=(Pass*)what; const int from=p->first+(int)part*p->rows, to=from+p->rows<p->dh?from+p->rows:p->dh, n=p->l.n; const size_t row=(size_t)p->sw*4;
    float *made=(float*)malloc((size_t)n*(STRIP*sizeof(float)+sizeof(int)+sizeof(float)+sizeof(float*))+16); if(!made){ __atomic_store_n(&p->short_of_memory,1,__ATOMIC_RELAXED); return; }
    const float **at=(const float**)(void*)(made+(size_t)n*STRIP); float *g=(float*)(void*)(at+n); int *has=(int*)(void*)(g+n);      /* source row r as numbers in place r % n */
    for(size_t left=0;left<row;left+=STRIP){
        const size_t wide=row-left<STRIP?row-left:STRIP; for(int k=0;k<n;k++) has[k]=-1;
        for(int y=from;y<to;y++){
            const float *w=p->l.w+(size_t)y*(size_t)n; int m=0;
            for(int k=p->l.begin[y];k<p->l.end[y];k++){ if(w[k]==0) continue; int r=p->l.from[y]+k; r=r<0?0:r>=p->sh?p->sh-1:r; float *f=made+(size_t)(r%n)*STRIP; if(has[r%n]!=r){ has[r%n]=r; to_floats(p->src+(size_t)r*row+left,f,wide); } g[m]=w[k]; at[m++]=f; }
            unsigned char *o=p->dst+(size_t)y*row+left; size_t i=0;
            for(;i+32<=wide;i+=32,o+=32){
                V4 a={0,0,0,0}, b=a, c=a, d=a, e=a, f=a, h=a, j=a;
                for(int k=0;k<m;k++){ const float *q=at[k]+i, v=g[k]; a=V4_ADD_MUL(a,v4_load(q),v); b=V4_ADD_MUL(b,v4_load(q+4),v); c=V4_ADD_MUL(c,v4_load(q+8),v); d=V4_ADD_MUL(d,v4_load(q+12),v); e=V4_ADD_MUL(e,v4_load(q+16),v); f=V4_ADD_MUL(f,v4_load(q+20),v); h=V4_ADD_MUL(h,v4_load(q+24),v); j=V4_ADD_MUL(j,v4_load(q+28),v); }
                put16(o,a,b,c,d); put16(o+16,e,f,h,j);
            }
            for(;i<wide;i+=4,o+=4){ V4 a={0,0,0,0}; for(int k=0;k<m;k++) a=V4_ADD_MUL(a,v4_load(at[k]+i),g[k]); put4(o,a); }
        }
    }
    free(made);
}
/* dst: dw x dh; one side is that of the source. 0 = done, 1 = out of memory, 2 = stopped. */
static int lanczos_pass(const unsigned char *src, int sw, int sh, unsigned char *dst, int dw, int dh, int a){
    Pass p; memset(&p,0,sizeof p); p.src=src; p.dst=dst; p.sw=sw; p.sh=sh; p.dw=dw; p.dh=dh; const int across=sh==dh; int rc=0;
    if(across?lobes_make(&p.l,sw,dw,a,0):lobes_make(&p.l,sh,dh,a,1)) return 1;
    if(across) for(int x=0;x<dw;x++){ int u=p.l.from[x]+p.l.begin[x], v=p.l.from[x]+p.l.end[x]-sw; if(-u>p.before) p.before=-u; if(v>p.after) p.after=v; }
    const double each=(double)dw*p.l.n; p.rows=(int)(3e5/each)+1; if(!across && p.rows<16) p.rows=16;       /* a part: at least about 0.1 ms, and enough rows of a column pass to share the rows made numbers of */
    const int most=(int)(3e7/(each*p.rows))+1;                              /* parts between two looks at the Stop button: about 10 ms */
    for(int parts=(dh-1)/p.rows+1,k=0;k<parts && !rc;k+=most){ if(moc_img_stop()){ rc=2; break; } p.first=k*p.rows; moc_parallel((size_t)(parts-k<most?parts-k:most),&p,across?part_rows:part_columns); if(p.short_of_memory) rc=1; }
    lobes_free(&p.l); return rc;
}
/* As moc_resize_area, four channels. */
static int resize_lanczos(const unsigned char *src, int sw, int sh, unsigned char *dst, int dw, int dh){
    if(sw==dw && sh==dh){ memcpy(dst,src,(size_t)sw*(size_t)sh*4); return 0; }
    const int a=dw<=sw && dh<=sh?3:5; if(sw==dw || sh==dh) return lanczos_pass(src,sw,sh,dst,dw,dh,a);
    const int rows=dw<sw && dh>sh, mw=rows?dw:sw, mh=rows?sh:dh; unsigned char *mid=(unsigned char*)malloc((size_t)mw*(size_t)mh*4); if(!mid) return 1;
    int rc=lanczos_pass(src,sw,sh,mid,mw,mh,a); if(!rc) rc=lanczos_pass(mid,mw,mh,dst,dw,dh,a);
    free(mid); return rc;
}
