/* Part of image_cv.c: the usual cases of bytes, in whole numbers and shared out over the cores (iOS/Parallel.h). Every function gives exactly the bytes of the general one in image_cv.c, which works in doubles
   and stays for all other types; tests/compat/observed_spdscreen.lua compares the two. A part writes only its own rows and keeps its own copy of what it remembers between rows. */
typedef struct { int first, step, rows; int short_of_memory; } Share;        /* first: row at which this round begins; step: rows of one part */
static int share_to(const Share *s, size_t part, int *from){ *from=s->first+(int)part*s->step; return *from+s->step<s->rows?*from+s->step:s->rows; }
/* f for all rows; s: the first member of what f gets. each: steps of about half a nanosecond for one row; least: rows worth a part. 0 = done, 1 = no memory, 2 = stopped (asked about every 10 ms). */
static int share_rows(Share *s, int rows, double each, int least, MocPart f){
    s->rows=rows; s->short_of_memory=0; s->step=(int)(2e5/each)+1; if(s->step<least) s->step=least;
    const int parts=(rows-1)/s->step+1; int most=(int)(2e7/(each*s->step))+1; if(most<2) most=2;
    for(int k=0;k<parts;k+=most){ if(moc_img_stop()) return 2; s->first=k*s->step; moc_parallel((size_t)(parts-k<most?parts-k:most),s,f); if(s->short_of_memory) return 1; }
    return 0;
}
static int shared_error(lua_State *L, int rc){ return rc==2?moc_img_stop_error(L):luaL_error(L,"image.cv: hết bộ nhớ"); }
static unsigned char as_byte(double v){ double x=rint(v); return (unsigned char)(x>=0?x<=255?x:255:0); }      /* as put_row */

/* The loops over one row, each a function for the sake of `restrict` (see MOC_EACH). */
typedef const unsigned char *restrict Bytes; typedef unsigned char *restrict BytesOut;
static inline void row_split(Bytes p, BytesOut d, size_t n, unsigned char at, unsigned char m1, unsigned char c1, unsigned char m0, unsigned char c0){ MOC_EACH(i,n, unsigned char v=p[i], up=(unsigned char)-(v>at); d[i]=(unsigned char)((((v&m1)|c1)&up)|(((v&m0)|c0)&~up)); ); }
static inline void row_bright(Bytes p, BytesOut q, size_t n, unsigned a, unsigned c){ MOC_EACH(x,n, uint32_t v; memcpy(&v,p+4*x,4); q[x]=(unsigned char)(((v&255)*a+(v>>8&255)*9617u+(v>>16&255)*c+8192)>>14); ); }
static inline void row_shown(Bytes p, uint32_t *restrict d, size_t n){ MOC_EACH(i,n, d[i]=p[i]*0x010101u|0xff000000u; ); }
static inline void row_add16(Bytes p, uint16_t *restrict q, size_t n, uint16_t f){ MOC_EACH(x,n, q[x]=(uint16_t)(q[x]+p[x]*f); ); }
static inline void row_add32(const uint16_t *restrict p, uint32_t *restrict q, size_t n, uint16_t f){ MOC_EACH(x,n, q[x]+=(uint32_t)p[x]*f; ); }
static inline void row_pair16(Bytes p, Bytes r, uint16_t *restrict q, size_t n, uint16_t f){ MOC_EACH(x,n, q[x]=(uint16_t)(q[x]+(p[x]+r[x])*f); ); }
static inline void row_pair32(const uint16_t *restrict p, const uint16_t *restrict r, uint32_t *restrict q, size_t n, uint16_t f){ MOC_EACH(x,n, q[x]+=((uint32_t)p[x]+r[x])*f; ); }
static inline void row_done16(const uint32_t *restrict p, BytesOut d, size_t n){ MOC_EACH(x,n, d[x]=(unsigned char)((p[x]+32768u)>>16); ); }
static inline void row_addi(Bytes p, int32_t *restrict q, size_t n, int32_t f){ MOC_EACH(x,n, q[x]+=p[x]*f; ); }
static inline void row_addii(const int32_t *restrict p, int32_t *restrict q, size_t n, int32_t f){ MOC_EACH(x,n, q[x]+=p[x]*f; ); }
static inline void row_short(const int32_t *restrict p, int16_t *restrict d, size_t n){ MOC_EACH(x,n, int32_t v=p[x]; d[x]=(int16_t)(v<-32768?-32768:v>32767?32767:v); ); }
static inline void row_scaled(const int32_t *restrict p, double *restrict z, size_t n, double scale, double add){ MOC_EACH(x,n, z[x]=p[x]*scale+add; ); }
static inline void row_half4(Bytes p, Bytes q, BytesOut d, size_t w){           /* two channels at a time in one word */
    MOC_EACH(x,w, uint64_t S, T; memcpy(&S,p+8*x,8); memcpy(&T,q+8*x,8); const uint64_t m=0xff00ff00ff00ffull; uint64_t l=(S&m)+(T&m), h=(S>>8&m)+(T>>8&m); uint32_t a=(uint32_t)l+(uint32_t)(l>>32)+0x20002u, b=(uint32_t)h+(uint32_t)(h>>32)+0x20002u, v=(a>>2&0xff00ffu)|(b>>2&0xff00ffu)<<8; memcpy(d+4*x,&v,4); );
}
static inline void row_half1(Bytes p, Bytes q, BytesOut d, size_t w){ MOC_EACH(x,w, d[x]=(unsigned char)((p[2*x]+p[2*x+1]+q[2*x]+q[2*x+1]+2)>>2); ); }
static inline void row_mix(const int *restrict a, const int *restrict b, BytesOut d, size_t n, int f, int g){ MOC_EACH(x,n, int q=(((f*(a[x]>>4))>>16)+((g*(b[x]>>4))>>16)+2)>>2; d[x]=(unsigned char)(q<0?0:q>255?255:q); ); }

/* ---------- threshold: above the limit (v & m1) | c1, else (v & m0) | c0 ---------- */
typedef struct { Share s; const unsigned char *p; unsigned char *d; size_t n; unsigned char at, m1, c1, m0, c0; } Split;
static void split_part(void *what, size_t part){
    const Split *k=(const Split*)what; int y, to=share_to(&k->s,part,&y); 
    row_split(k->p+(size_t)y*k->n,k->d+(size_t)y*k->n,(size_t)(to-y)*k->n,k->at,k->m1,k->c1,k->m0,k->c0);
}
/* kind: 0 binary, 1 inverted, 2 cut off, 3 to zero, 4 to zero inverted */
static int split_bytes(const Mat *m, Mat *o, double t, double top, int kind){
    Split k; memset(&k,0,sizeof k); k.p=m->data; k.d=o->data; k.n=(size_t)m->cols*(size_t)m->ch;
    unsigned char a=as_byte(top); k.c1=kind==0?a:kind==2?as_byte(t):0; k.m1=kind==3?255:0; k.c0=kind==1?a:0; k.m0=kind==2||kind==4?255:0;
    if(t<0){ k.m0=k.m1; k.c0=k.c1; } else if(!(t<255)){ k.m1=k.m0; k.c1=k.c0; } else k.at=(unsigned char)t;      /* everything is above, nothing is */
    return share_rows(&k.s,m->rows,(double)k.n*0.2,1,split_part);
}

/* ---------- brightness ---------- */
typedef struct { Share s; const unsigned char *p; unsigned char *d; int w, ch; unsigned a, c; } Bright;
static void bright_part(void *what, size_t part){
    const Bright *k=(const Bright*)what; int y, to=share_to(&k->s,part,&y); const int ch=k->ch; const size_t n=(size_t)(to-y)*(size_t)k->w; const unsigned a=k->a, c=k->c;
    const unsigned char *p=k->p+(size_t)y*(size_t)k->w*(size_t)ch; unsigned char *q=k->d+(size_t)y*(size_t)k->w;
    if(ch==4) row_bright(p,q,n,a,c); else for(size_t x=0;x<n;x++) q[x]=(unsigned char)((p[3*x]*a+p[3*x+1]*9617u+p[3*x+2]*c+8192)>>14);
}

/* ---------- to a picture: red, green, blue, 255 ---------- */
typedef struct { Share s; const unsigned char *p; unsigned char *d; int w, ch; } Shown;
static void shown_part(void *what, size_t part){
    const Shown *k=(const Shown*)what; int y, to=share_to(&k->s,part,&y); const size_t n=(size_t)(to-y)*(size_t)k->w; const unsigned char *p=k->p+(size_t)y*(size_t)k->w*(size_t)k->ch; unsigned char *d=k->d+(size_t)y*(size_t)k->w*4;
    if(k->ch==1) row_shown(p,(uint32_t*)(void*)d,n);
    else if(k->ch==3) for(size_t i=0;i<n;i++){ d[4*i]=p[3*i+2]; d[4*i+1]=p[3*i+1]; d[4*i+2]=p[3*i]; d[4*i+3]=255; }
    else row_swapped((const uint32_t*)(const void*)p,(uint32_t*)(void*)d,n,0xff000000u);
}

/* ---------- separable filters with small whole numbers ---------- */
enum { SEP_MOST=31 };
typedef struct { Share s; const Mat *m; Mat *o; int nx, ny, b, x[SEP_MOST], y[SEP_MOST]; const int *at; double scale, add; const unsigned char *table; } Sep;      /* at: the column for place i - nx/2, -1 outside; table: the byte for each possible sum, or NULL */
/* Weights in 1/256 that are not negative and come to at most 1 each way: sums of 16 and 32 bits. */
static void sep_round_part(void *what, size_t part){
    Sep *k=(Sep*)what; const Mat *m=k->m; int from, to=share_to(&k->s,part,&from); const int w=m->cols, ch=m->ch, nx=k->nx, ax=nx/2, ay=k->ny/2; const size_t n=(size_t)w*(size_t)ch, wide=(size_t)(w+nx)*(size_t)ch;
    uint32_t *sum=(uint32_t*)malloc(n*sizeof(uint32_t)+wide*sizeof(uint16_t)); if(!sum){ __atomic_store_n(&k->s.short_of_memory,1,__ATOMIC_RELAXED); return; } uint16_t *ext=(uint16_t*)(void*)(sum+n), *mid=ext+(size_t)ax*(size_t)ch;
    int even=1; for(int i=0;i<nx;i++) even&=k->x[i]==k->x[nx-1-i]; for(int i=0;i<k->ny;i++) even&=k->y[i]==k->y[k->ny-1-i];      /* the same both ways: two places with one product */
    for(int y=from;y<to;y++){
        memset(ext,0,wide*sizeof(uint16_t)); memset(sum,0,n*sizeof(uint32_t));
        for(int i=0;i<k->ny;i++){
            const int r=border(y+i-ay,m->rows,k->b), j=even && i!=ay?border(y+ay-i,m->rows,k->b):-1; if(r<0 || !k->y[i] || (i>ay && j>=0)) continue;
            if(j>=0) row_pair16(m->data+(size_t)r*n,m->data+(size_t)j*n,mid,n,(uint16_t)k->y[i]); else row_add16(m->data+(size_t)r*n,mid,n,(uint16_t)k->y[i]);
        }
        for(int j=0;j<w+nx;j++){ if(j==ax) j+=w; if(j>=w+nx) break; int c=k->at[j]; if(c>=0) memcpy(ext+(size_t)j*(size_t)ch,mid+(size_t)c*(size_t)ch,(size_t)ch*sizeof(uint16_t)); }
        for(int i=0;i<nx;i++) if(k->x[i] && !(even && i>ax)){
            const uint16_t *p=ext+(size_t)i*(size_t)ch; if(even && i<ax) row_pair32(p,ext+(size_t)(nx-1-i)*(size_t)ch,sum,n,(uint16_t)k->x[i]); else row_add32(p,sum,n,(uint16_t)k->x[i]);
        }
        row_done16(sum,k->o->data+(size_t)y*n,n);
    }
    free(sum);
}
/* Any whole numbers whose sums fit 32 bits; scale and add follow in doubles, as in k_filter. */
static void sep_whole_part(void *what, size_t part){
    Sep *k=(Sep*)what; const Mat *m=k->m; int from, to=share_to(&k->s,part,&from); const int w=m->cols, ch=m->ch, nx=k->nx, ax=nx/2, ay=k->ny/2; const size_t n=(size_t)w*(size_t)ch, wide=(size_t)(w+nx)*(size_t)ch; const int plain=k->scale==1 && k->add==0;
    double *out=(double*)malloc(n*sizeof(double)+(n+wide)*sizeof(int32_t)); if(!out){ __atomic_store_n(&k->s.short_of_memory,1,__ATOMIC_RELAXED); return; } int32_t *sum=(int32_t*)(void*)(out+n), *ext=sum+n, *mid=ext+(size_t)ax*(size_t)ch;
    for(int y=from;y<to;y++){
        memset(ext,0,wide*sizeof(int32_t)); memset(sum,0,n*sizeof(int32_t));
        for(int i=0;i<k->ny;i++){ int r=border(y+i-ay,m->rows,k->b); if(r<0 || !k->y[i]) continue; row_addi(m->data+(size_t)r*n,mid,n,k->y[i]); }
        for(int j=0;j<w+nx;j++){ if(j==ax) j+=w; if(j>=w+nx) break; int c=k->at[j]; if(c>=0) memcpy(ext+(size_t)j*(size_t)ch,mid+(size_t)c*(size_t)ch,(size_t)ch*sizeof(int32_t)); }
        for(int i=0;i<nx;i++) if(k->x[i]) row_addii(ext+(size_t)i*(size_t)ch,sum,n,k->x[i]);
        if(plain && k->o->type==S16){ row_short(sum,(int16_t*)(void*)k->o->data+(size_t)y*n,n); continue; }
        if(k->table){ const unsigned char *table=k->table; unsigned char *d=k->o->data+(size_t)y*n; for(size_t x=0;x<n;x++) d[x]=table[sum[x]]; continue; }
        row_scaled(sum,out,n,k->scale,k->add); put_row(k->o,y,out);
    }
    free(out);
}
/* -1 = not one of these cases */
static int sep_bytes(const Mat *m, Mat *o, const double *kx, int nx, const double *ky, int ny, const int *at, int b, double scale, double add){
    if(m->type!=U8 || nx>SEP_MOST || ny>SEP_MOST) return -1;
    unsigned char *table=NULL; Sep k; memset(&k,0,sizeof k); k.m=m; k.o=o; k.nx=nx; k.ny=ny; k.b=b; k.at=at; k.scale=scale; k.add=add; const double each=(double)m->cols*m->ch*(nx+ny);
    for(int round=o->type==U8 && scale==1 && add==1e-6?0:1;round<2;round++){ /* 1e-6: what gaussian_blur adds, so exactly half a level goes up */
        const double unit=round?1:256; double sx=0, sy=0; int ok=1, minus=0;
        for(int i=0;i<nx && ok;i++){ double v=kx[i]*unit; if(v!=rint(v) || fabs(v)>65535 || (!round && v<0)) ok=0; else { k.x[i]=(int)v; sx+=fabs(v); minus|=v<0; } }
        for(int i=0;i<ny && ok;i++){ double v=ky[i]*unit; if(v!=rint(v) || fabs(v)>65535 || (!round && v<0)) ok=0; else { k.y[i]=(int)v; sy+=fabs(v); minus|=v<0; } }
        if(!ok || !(round?sx*sy*255<2e9:sx<=256 && sy<=256)) continue;
        if(round && !minus && o->type==U8){ const size_t most=(size_t)(sx*sy*255)+1; if(most<=(size_t)m->rows*(size_t)m->cols/4 && most<=65536 && (table=(unsigned char*)malloc(most))) for(size_t i=0;i<most;i++) table[i]=as_byte((double)i*scale+add); k.table=table; }
        int rc=share_rows(&k.s,m->rows,round?each*1.5:each*0.5,1,round?sep_whole_part:sep_round_part); free(table); return rc;
    }
    return -1;
}
