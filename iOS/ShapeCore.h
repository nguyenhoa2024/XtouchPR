// Hình học ảnh bằng C thuần, không cần OpenCV: biên Canny, đường viền ngoài, bao lồi, hình chữ nhật nhỏ nhất.
// Dùng chung cho cv.* của bản dựng không có OpenCV (iOS/CvBridge.mm) và hậu xử lý của coreml.* (iOS/TensorCore.h).
#ifndef MOC_SHAPE_CORE_H
#define MOC_SHAPE_CORE_H
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "Parallel.h"

typedef struct { int *xy; int n; long count; double sum; } ShpContour;     /* n đỉnh (x,y); count điểm ảnh của vùng, sum = tổng score */
typedef struct { ShpContour *v; int n, cap; } ShpList;
static inline void shp_free(ShpList *l){ for(int i=0;i<l->n;i++) free(l->v[i].xy); free(l->v); memset(l,0,sizeof *l); }

/* Đi theo một đường biên (Suzuki–Abe) trên ảnh nhị phân có viền 0 rộng 1 điểm: at = điểm đầu, hole = biên của lỗ. Đánh dấu điểm đã đi (2, bên phải là âm).
   simple != 0: chỉ giữ điểm đổi hướng. Toạ độ trả về đã trừ viền. 0 = OK, 1 = hết bộ nhớ. */
static inline int shp_follow_as(signed char *img, int step, int x, int y, int hole, int simple, ShpContour *out, int *who, int me){
    const int D[8]={1,1-step,-step,-1-step,-1,step-1,step,step+1}; static const int DX[8]={1,1,0,-1,-1,-1,0,1}, DY[8]={0,-1,-1,-1,0,1,1,1};
    signed char *i0=img+(size_t)y*(size_t)step+(size_t)x, *i1, *i3, *i4; int cap=16, n=0, s=hole?0:4, end=s;
    int *p=(int*)malloc(sizeof(int)*2*(size_t)cap); if(!p) return 1;
    x--; y--;
    do { s=(s-1)&7; i1=i0+D[s]; } while(*i1==0 && s!=end);
    if(s==end){ *i0=-126; if(who) who[i0-img]=me; p[0]=x; p[1]=y; out->xy=p; out->n=1; return 0; }
    i3=i0; int prev=s^4;
    for(;;){
        end=s;
        do { s=(s+1)&7; i4=i3+D[s]; } while(*i4==0);
        if((unsigned)(s-1)<(unsigned)end){ *i3=-126; if(who) who[i3-img]=me; } else if(*i3==1){ *i3=2; if(who) who[i3-img]=me; }
        if(s!=prev || !simple){
            if(n==cap){ int *q=(int*)realloc(p,sizeof(int)*4*(size_t)cap); if(!q){ free(p); return 1; } p=q; cap*=2; }
            p[2*n]=x; p[2*n+1]=y; n++; prev=s;
        }
        x+=DX[s]; y+=DY[s];
        if(i4==i0 && i3==i1) break;
        i3=i4; s=(s+4)&7;
    }
    out->xy=p; out->n=n; return 0;
}
static inline int shp_follow(signed char *img, int step, int x, int y, int hole, int simple, ShpContour *out){ return shp_follow_as(img,step,x,y,hole,simple,out,NULL,0); }
static inline int shp_add(ShpList *l, ShpContour **c){
    if(l->n==l->cap){ int cap=l->cap?l->cap*2:16; ShpContour *v=(ShpContour*)realloc(l->v,sizeof *v*(size_t)cap); if(!v) return 1; l->v=v; l->cap=cap; }
    *c=&l->v[l->n]; memset(*c,0,sizeof **c); return 0;
}
static inline void shp_points(const unsigned char *__restrict s, signed char *__restrict d, size_t w){ MOC_EACH(x,w, d[x]=s[x]!=0; ); }
static inline signed char *shp_padded(const unsigned char *m, int w, int h){                  /* 0/1 kèm viền 0 rộng 1 điểm */
    signed char *p=(signed char*)calloc((size_t)(w+2)*(size_t)(h+2),1); if(!p) return NULL;
    for(int y=0;y<h;y++) shp_points(m+(size_t)y*(size_t)w,p+(size_t)(y+1)*(size_t)(w+2)+1,(size_t)w);
    return p;
}
/* The first place from x to end that is not v; end+1 = none. Eight at a time. */
static inline int shp_other(const signed char *row, int x, int end, int v){
    const uint64_t all=(uint64_t)(unsigned char)v*0x0101010101010101ull; uint64_t t;
    while(x+7<=end){ memcpy(&t,row+x,8); if(t!=all) break; x+=8; }
    while(x<=end && row[x]==v) x++;
    return x;
}
/* Mọi đường biên của ảnh nhị phân. external != 0: chỉ biên ngoài cùng (bỏ lỗ và vùng nằm trong lỗ). 0 = OK, 1 = hết bộ nhớ, 2 = bị dừng. */
static inline int shp_borders(const unsigned char *m, int w, int h, int external, int simple, int (*stop)(void), ShpList *out){
    memset(out,0,sizeof *out);
    signed char *img=shp_padded(m,w,h); if(!img) return 1;
    int step=w+2, rc=0;
    for(int y=1;y<=h && !rc;y++){
        if(stop && !(y&31) && stop()){ rc=2; break; }
        int prev=0, last=0; signed char *row=img+(size_t)y*(size_t)step;
        for(int x=1;x<=w+1;x++){
            x=shp_other(row,x,w+1,prev); if(x>w+1) break; int p=row[x];
            int hole=0, start=prev==0 && p==1;
            if(!start && p==0 && prev>=1){ if(prev&-2) last=x-1; hole=start=1; }
            if(start && !(external && (hole || row[last]>0))){
                ShpContour *c; if(shp_add(out,&c) || shp_follow(img,step,x-hole,y,hole,simple,c)){ rc=1; break; }
                out->n++; p=row[x];
            }
            prev=p; if(prev&-2) last=x;
        }
    }
    free(img); if(rc) shp_free(out); return rc;
}

/* The borders as cv::findContours lists them: mode 0 external, 1 all, 2 outer borders each with its holes, 3 the tree of borders (who[]: the border last seen at a pixel; Suzuki's rule for the parent).
   Of borders on one level the last found comes first. 0 = OK, 1 = no memory, 2 = stopped. */
static inline int shp_contours(const unsigned char *m, int w, int h, int mode, int simple, int (*stop)(void), ShpList *out){
    memset(out,0,sizeof *out); if(mode<2){ int rc=shp_borders(m,w,h,mode==0,simple,stop,out); for(int i=0,j=out->n-1;i<j;i++,j--){ ShpContour t=out->v[i]; out->v[i]=out->v[j]; out->v[j]=t; } return rc; }
    int step=w+2, rc=1; size_t total=(size_t)step*(size_t)(h+2); signed char *img=shp_padded(m,w,h); int *who=(int*)calloc(total,sizeof(int)), *link=NULL; ShpList l; memset(&l,0,sizeof l); int cap=0;       /* link: parent, first child, next, hole; borders from 1, 0 the frame */
    if(!img || !who) goto end;
    rc=0;
    for(int y=1;y<=h && !rc;y++){
        if(stop && !(y&31) && stop()){ rc=2; break; }
        int prev=0, last=0; signed char *row=img+(size_t)y*(size_t)step;
        for(int x=1;x<=w+1;x++){
            x=shp_other(row,x,w+1,prev); if(x>w+1) break; int p=row[x];
            int hole=0, start=prev==0 && p==1; if(!start && p==0 && prev>=1){ if(prev&-2) last=x-1; hole=start=1; }
            if(start){
                ShpContour *c; if(l.n+2>cap){ cap=cap?cap*2:64; int *q=(int*)realloc(link,sizeof(int)*4*(size_t)cap); if(!q){ rc=1; break; } link=q; if(l.n==0){ link[0]=link[1]=link[2]=0; link[3]=1; } }
                int me=l.n+1, near=who[(size_t)y*(size_t)step+(size_t)last], up=near; if(row[last]==0) up=near=0;
                if(link[4*near+3]==hole) up=near?link[4*near]:0;
                if(mode==2 && !hole) up=0;
                if(shp_add(&l,&c) || shp_follow_as(img,step,x-hole,y,hole,simple,c,who,me)){ rc=1; break; }
                l.n++; link[4*me]=up; link[4*me+1]=0; link[4*me+3]=hole; link[4*me+2]=link[4*up+1]; link[4*up+1]=me; p=row[x];
            }
            prev=p; if(prev&-2) last=x;
        }
    }
    if(!rc && l.n){                                                          /* in depth first: a border, its children, its next one; count: the place of the parent in the list, 0 none */
        out->v=(ShpContour*)malloc(sizeof *out->v*(size_t)l.n); if(!out->v) rc=1; else { out->cap=l.n; for(int i=link[1];i;){ int up=link[4*i]; link[4*i+3]=out->n+1; out->v[out->n]=l.v[i-1]; out->v[out->n++].count=up?link[4*up+3]:0; if(link[4*i+1]) i=link[4*i+1]; else { while(i && !link[4*i+2]) i=link[4*i]; if(i) i=link[4*i+2]; } } }
    }
end:
    if(rc) shp_free(&l); else free(l.v);
    free(img); free(who); free(link); return rc;
}

/* Từng vùng sáng liên thông 8 cùng đường viền ngoài, số điểm và tổng score (có thể NULL). max > 0: tối đa bấy nhiêu vùng. Mã trả về như trên. */
static inline int shp_regions(const unsigned char *m, int w, int h, const float *score, int simple, int max, int (*stop)(void), ShpList *out){
    memset(out,0,sizeof *out);
    size_t total=(size_t)w*(size_t)h; int rc=1;
    signed char *img=shp_padded(m,w,h); unsigned char *seen=(unsigned char*)calloc(total?total:1,1); int *q=(int*)malloc(sizeof(int)*(total?total:1));
    if(!img || !seen || !q) goto end;
    for(int y=0;y<h;y++){
        if(stop && !(y&31) && stop()){ rc=2; goto end; }
        for(int x=0;x<w;x++){
            size_t at=(size_t)y*(size_t)w+(size_t)x;
            if(!m[at] || seen[at]) continue;
            if(max>0 && out->n>=max){ rc=0; goto end; }
            size_t head=0, tail=0; double sum=0; ShpContour *c;
            seen[at]=1; q[tail++]=(int)at;
            while(head<tail){
                int k=q[head++], cx=k%w, cy=k/w; if(score) sum+=score[k];
                if(stop && !(head&0xFFFFF) && stop()){ rc=2; goto end; }
                for(int b=cy-1;b<=cy+1;b++) for(int a=cx-1;a<=cx+1;a++){
                    if(a<0 || b<0 || a>=w || b>=h) continue;
                    size_t t=(size_t)b*(size_t)w+(size_t)a; if(m[t] && !seen[t]){ seen[t]=1; q[tail++]=(int)t; }
                }
            }
            if(shp_add(out,&c) || shp_follow(img,w+2,x+1,y+1,0,simple,c)) goto end;
            c->count=(long)tail; c->sum=sum; out->n++;
        }
    }
    rc=0;
end:
    free(img); free(seen); free(q); if(rc) shp_free(out); return rc;
}

static inline double shp_area(const double *p, int n){ double a=0; for(int i=0;i<n;i++){ int j=(i+1)%n; a+=p[2*i]*p[2*j+1]-p[2*j]*p[2*i+1]; } return fabs(a)/2; }

/* Rút gọn đường khép kín (Douglas–Peucker), eps theo điểm ảnh. keep: n byte do nơi gọi cấp; trả số đỉnh giữ lại, -1 = hết bộ nhớ. */
static inline int shp_simplify(const int *p, int n, double eps, unsigned char *keep){
    memset(keep,0,(size_t)n);
    if(n<4){ memset(keep,1,(size_t)n); return n; }
    int far=1; double best=-1;
    for(int i=1;i<n;i++){ double a=p[2*i]-p[0], b=p[2*i+1]-p[1], d=a*a+b*b; if(d>best){ best=d; far=i; } }
    keep[0]=keep[far]=1;
    int *st=(int*)malloc(sizeof(int)*2*((size_t)n+2)); if(!st) return -1;
    int s=0; st[s++]=0; st[s++]=far; st[s++]=far; st[s++]=n;
    while(s){
        int b=st[--s], a=st[--s], at=-1; double m=eps;
        double ax=p[2*a], ay=p[2*a+1], dx=p[2*(b%n)]-ax, dy=p[2*(b%n)+1]-ay, len=sqrt(dx*dx+dy*dy);
        for(int i=a+1;i<b;i++){ double ex=p[2*i]-ax, ey=p[2*i+1]-ay, d=len==0?sqrt(ex*ex+ey*ey):fabs(dy*ex-dx*ey)/len; if(d>m){ m=d; at=i; } }
        if(at>=0){ keep[at]=1; st[s++]=a; st[s++]=at; st[s++]=at; st[s++]=b; }
    }
    free(st); int c=0; for(int i=0;i<n;i++) c+=keep[i]; return c;
}

typedef struct { int x,y; } ShpPt;
static inline int shp_ptcmp(const void *a, const void *b){ const ShpPt *p=(const ShpPt*)a, *q=(const ShpPt*)b; return p->x!=q->x ? (p->x<q->x?-1:1) : (p->y>q->y)-(p->y<q->y); }
/* Hình chữ nhật nhỏ nhất bao các điểm. out: cx, cy, rộng, cao, góc (radian, cạnh "rộng" so với trục x). 0 = OK. last: of several equally small ones the last found, as OpenCV does. */
static inline int shp_min_rect_of(const int *xy, int n, double out[5], int last){
    if(n<1) return 1;
    ShpPt *p=(ShpPt*)malloc(sizeof *p*(size_t)n), *h=(ShpPt*)malloc(sizeof *h*(2*(size_t)n+2));
    if(!p || !h){ free(p); free(h); return 1; }
    for(int i=0;i<n;i++){ p[i].x=xy[2*i]; p[i].y=xy[2*i+1]; }
    qsort(p,(size_t)n,sizeof *p,shp_ptcmp);
    int k=0;
#define SHP_CROSS(o,a,b) (((long)(a).x-(o).x)*((long)(b).y-(o).y)-((long)(a).y-(o).y)*((long)(b).x-(o).x))
    for(int i=0;i<n;i++){ while(k>=2 && SHP_CROSS(h[k-2],h[k-1],p[i])<=0) k--; h[k++]=p[i]; }
    for(int i=n-2,t=k+1;i>=0;i--){ while(k>=t && SHP_CROSS(h[k-2],h[k-1],p[i])<=0) k--; h[k++]=p[i]; }
#undef SHP_CROSS
    if(k>1) k--;
    double best=-1;
    out[0]=h[0].x; out[1]=h[0].y; out[2]=out[3]=out[4]=0;
    for(int i=0;i<k;i++){
        double ux=h[(i+1)%k].x-h[i].x, uy=h[(i+1)%k].y-h[i].y, len=sqrt(ux*ux+uy*uy); if(len==0) continue;
        ux/=len; uy/=len;
        double a0=1e300,a1=-1e300,b0=1e300,b1=-1e300;
        for(int j=0;j<k;j++){ double a=h[j].x*ux+h[j].y*uy, b=-h[j].x*uy+h[j].y*ux; if(a<a0) a0=a; if(a>a1) a1=a; if(b<b0) b0=b; if(b>b1) b1=b; }
        double area=(a1-a0)*(b1-b0);
        if(best<0 || (last?area<=best+1e-9:area<best-1e-9)){
            best=area; double ca=(a0+a1)/2, cb=(b0+b1)/2;
            out[0]=ca*ux-cb*uy; out[1]=ca*uy+cb*ux; out[2]=a1-a0; out[3]=b1-b0; out[4]=atan2(uy,ux);
        }
    }
    free(p); free(h); return 0;
}
static inline int shp_min_rect(const int *xy, int n, double out[5]){ return shp_min_rect_of(xy,n,out,0); }
/* Bốn góc của hình chữ nhật xoay: (-w/2,-h/2), (w/2,-h/2), (w/2,h/2), (-w/2,h/2) quay góc theta quanh tâm. */
static inline void shp_corners(const double r[5], double p[8]){
    static const double S[8]={-.5,-.5,.5,-.5,.5,.5,-.5,.5}; double c=cos(r[4]), s=sin(r[4]);
    for(int i=0;i<4;i++){ double x=S[2*i]*r[2], y=S[2*i+1]*r[3]; p[2*i]=r[0]+x*c-y*s; p[2*i+1]=r[1]+x*s+y*c; }
}
/* IoU của hai hình chữ nhật xoay: cắt đa giác lồi (Sutherland–Hodgman). */
static inline double shp_rect_iou(const double a[5], const double b[5]){
    double pa[8], pb[8], u[64], v[64]; shp_corners(a,pa); shp_corners(b,pb);
    double sa=fabs(a[2]*a[3]), sb=fabs(b[2]*b[3]); if(!(sa>0) || !(sb>0)) return 0;
    double turn=0; for(int i=0;i<4;i++){ int j=(i+1)%4; turn+=pb[2*i]*pb[2*j+1]-pb[2*j]*pb[2*i+1]; }
    memcpy(u,pa,sizeof pa); int n=4;
    for(int e=0;e<4 && n;e++){
        double x0=pb[2*e], y0=pb[2*e+1], x1=pb[2*((e+1)%4)], y1=pb[2*((e+1)%4)+1]; int m=0;
        for(int i=0;i<n;i++){
            double ax=u[2*i], ay=u[2*i+1], bx=u[2*((i+1)%n)], by=u[2*((i+1)%n)+1];
            double da=((x1-x0)*(ay-y0)-(y1-y0)*(ax-x0))*(turn<0?-1:1), db=((x1-x0)*(by-y0)-(y1-y0)*(bx-x0))*(turn<0?-1:1);
            if(da>=0 && m<30){ v[2*m]=ax; v[2*m+1]=ay; m++; }
            if(((da>0 && db<0) || (da<0 && db>0)) && m<30){ double t=da/(da-db); v[2*m]=ax+(bx-ax)*t; v[2*m+1]=ay+(by-ay)*t; m++; }
        }
        n=m; memcpy(u,v,sizeof(double)*2*(size_t)m);
    }
    double in=n>2?shp_area(u,n):0, un=sa+sb-in; return un>0?in/un:0;
}

/* Canny with aperture 3, some rows: marks in out the local maxima, 255 above high and 1 above low. Keeps three rows of slopes (an empty place at both ends, empty rows above and below the picture). */
typedef struct { const unsigned char *g; unsigned char *out; int w, h, low, high, step, first, short_of_memory; } ShpEdges;
static inline void shp_columns(const unsigned char *__restrict p, const unsigned char *__restrict q, const unsigned char *__restrict n, short *__restrict a, short *__restrict b, size_t w){ MOC_EACH(x,w, a[x]=(short)(p[x]+2*q[x]+n[x]); b[x]=(short)(n[x]-p[x]); ); }
static inline void shp_rows(const short *__restrict a, const short *__restrict b, short *__restrict dx, short *__restrict dy, short *__restrict m, size_t w){ MOC_EACH(x,w, short u=(short)(a[x+2]-a[x]), v=(short)(b[x]+2*b[x+1]+b[x+2]); dx[x]=u; dy[x]=v; m[x]=(short)((u<0?-u:u)+(v<0?-v:v)); ); }
static inline void shp_over(const short *__restrict m, unsigned char *__restrict mark, size_t w, short limit){ MOC_EACH(x,w, mark[x]=m[x]>limit; ); }
static inline void shp_slopes(const ShpEdges *k, int y, short *dx, short *dy, short *m, short *a, short *b){
    const int w=k->w; const unsigned char *q=k->g+(size_t)y*(size_t)w, *p=y?q-w:q, *n=y+1<k->h?q+w:q;
    shp_columns(p,q,n,a+1,b+1,(size_t)w);
    a[0]=a[1]; b[0]=b[1]; a[w+1]=a[w]; b[w+1]=b[w];
    shp_rows(a,b,dx+1,dy+1,m+1,(size_t)w);
}
static inline void shp_edges_part(void *what, size_t part){
    ShpEdges *k=(ShpEdges*)what; const int w=k->w, h=k->h, from=k->first+(int)part*k->step, to=from+k->step<h?from+k->step:h, low=k->low<0?0:k->low, high=k->high; const size_t n=(size_t)w+2;
    short *s=(short*)calloc(n*11+(n+7)/2,sizeof(short)), *dx[3], *dy[3], *m[3]; if(!s){ __atomic_store_n(&k->short_of_memory,1,__ATOMIC_RELAXED); return; } unsigned char *over=(unsigned char*)(s+n*11);
    for(int i=0;i<3;i++){ dx[i]=s+n*(size_t)i; dy[i]=dx[i]+3*n; m[i]=dx[i]+6*n; }
    for(int y=from?from-1:0;y<=from && y<h;y++) shp_slopes(k,y,dx[y%3],dy[y%3],m[y%3],s+9*n,s+10*n);
    for(int y=from;y<to;y++){
        const int i=y%3, j=(y+1)%3; if(y+1<h) shp_slopes(k,y+1,dx[j],dy[j],m[j],s+9*n,s+10*n); else memset(m[j],0,n*sizeof(short));
        const short *__restrict c=m[i], *up=m[(y+2)%3], *down=m[j], *gx=dx[i], *gy=dy[i]; unsigned char *d=k->out+(size_t)y*(size_t)w;
        const short limit=(short)(low>32767?32767:low); shp_over(c+1,over,(size_t)w,limit);
        for(int x=0;x<w;){
            uint64_t t; if(!over[x]){ if(x+8<=w){ memcpy(&t,over+x,8); if(!t){ x+=8; continue; } } x++; continue; }
            const int z=++x, v=c[z], ax=abs(gx[z]), ay=abs(gy[z])<<15, t22=ax*13573, t67=t22+(ax<<16); int ok;
            if(ay<t22) ok=v>c[z-1] && v>=c[z+1]; else if(ay>t67) ok=v>up[z] && v>=down[z]; else { int e=(gx[z]^gy[z])<0?-1:1; ok=v>up[z-e] && v>down[z+e]; }
            if(ok) d[z-1]=v>high?255:1;
        }
    }
    free(s);
}
static inline int shp_edges(const unsigned char *g, int w, int h, int low, int high, int (*stop)(void), unsigned char *out){
    ShpEdges k={g,out,w,h,low,high,(1<<16)/w+8,0,0}; const int parts=(h-1)/k.step+1, most=64; size_t total=(size_t)w*(size_t)h, room=0, top=0; int *st=NULL;
    for(int i=0;i<parts;i+=most){ if(stop && stop()) return 2; k.first=i*k.step; moc_parallel((size_t)(parts-i<most?parts-i:most),&k,shp_edges_part); if(k.short_of_memory) return 1; }
    for(size_t i=0;i<total;i++){                                             /* from each strong one to all that are joined to it */
        if(stop && !(i&0xfffff) && stop()){ free(st); return 2; }
        uint64_t t; if(!(i&7) && i+8<=total){ memcpy(&t,out+i,8); if(!(t&0x8080808080808080ull)){ i+=7; continue; } } if(out[i]!=255) continue;
        for(size_t c=i;;c=(size_t)st[--top]){
            const int cx=(int)(c%(size_t)w), cy=(int)(c/(size_t)w), l=cx?cx-1:0, r=cx+1<w?cx+1:cx;
            for(int v=cy?cy-1:0;v<=cy+1 && v<h;v++) for(int u=l;u<=r;u++){ size_t q=(size_t)v*(size_t)w+(size_t)u; if(out[q]!=1) continue; out[q]=255; if(top==room){ room=room?2*room:1024; int *more=(int*)realloc(st,room*sizeof(int)); if(!more){ free(st); return 1; } st=more; } st[top++]=(int)q; }
            if(!top) break;
        }
    }
    free(st); MOC_EACH(i,total, out[i]=(unsigned char)-(out[i]>>7); ); return 0;
}
/* Biên Canny trên ảnh xám 8 bit như cv::Canny (độ lớn |dx|+|dy|), aperture 3, 5 hoặc 7. out: w*h byte 0/255. Mã trả về như trên. */
static inline int shp_canny(const unsigned char *g, int w, int h, double lo, double hi, int aperture, int (*stop)(void), unsigned char *out){
    static const int DK[3][7]={{-1,0,1},{-1,-2,0,2,1},{-1,-4,-5,0,5,4,1}}, SK[3][7]={{1,2,1},{1,4,6,4,1},{1,6,15,20,15,6,1}};
    int r=aperture==7?3:aperture==5?2:1; const int *dk=DK[r-1], *sk=SK[r-1];
    if(lo>hi){ double t=lo; lo=hi; hi=t; }
    if(r==3){ lo/=16; hi/=16; }
    int low=(int)floor(fmax(-1,fmin(lo,1e8))), high=(int)floor(fmax(-1,fmin(hi,1e8)));
    size_t total=(size_t)w*(size_t)h, top=0; int rc=1; memset(out,0,total); if(r==1) return total?shp_edges(g,w,h,low,high,stop,out):0;
    short *dx=(short*)malloc(sizeof(short)*total), *dy=(short*)malloc(sizeof(short)*total); int *st=(int*)malloc(sizeof(int)*total), *a=(int*)malloc(sizeof(int)*2*(size_t)w), *b=a?a+w:NULL;
    if(!dx || !dy || !st || !a) goto end;
#define SHP_CLIP(v,n) ((v)<0?0:(v)>=(n)?(n)-1:(v))
#define SHP_SHORT(v) (short)((v)<-32768?-32768:(v)>32767?32767:(v))
    for(int y=0;y<h;y++){                                                    /* cột trước (làm mượt / đạo hàm), rồi hàng */
        if(stop && !(y&31) && stop()){ rc=2; goto end; }
        memset(a,0,sizeof(int)*2*(size_t)w);
        for(int k=-r;k<=r;k++){ const unsigned char *row=g+(size_t)SHP_CLIP(y+k,h)*(size_t)w; int s=sk[k+r], d=dk[k+r]; for(int x=0;x<w;x++){ a[x]+=s*row[x]; b[x]+=d*row[x]; } }
        short *ox=dx+(size_t)y*(size_t)w, *oy=dy+(size_t)y*(size_t)w;
        for(int x=0;x<w;x++){
            int gx=0, gy=0; for(int k=-r;k<=r;k++){ int c=SHP_CLIP(x+k,w); gx+=dk[k+r]*a[c]; gy+=sk[k+r]*b[c]; }
            if(r==3){ gx=(int)lrint(gx/16.0); gy=(int)lrint(gy/16.0); }
            ox[x]=SHP_SHORT(gx); oy[x]=SHP_SHORT(gy);
        }
    }
#undef SHP_CLIP
#undef SHP_SHORT
#define SHP_M(x,y) ((x)<0||(y)<0||(x)>=w||(y)>=h?0:abs(dx[(size_t)(y)*(size_t)w+(size_t)(x)])+abs(dy[(size_t)(y)*(size_t)w+(size_t)(x)]))
    for(int y=0;y<h;y++){
        if(stop && !(y&31) && stop()){ rc=2; goto end; }
        for(int x=0;x<w;x++){
            size_t k=(size_t)y*(size_t)w+(size_t)x; int m=SHP_M(x,y); if(m<=low) continue;
            int64_t ax=abs(dx[k]), ay=(int64_t)abs(dy[k])<<15, t22=ax*13573, t67=t22+(ax<<16); int ok;
            if(ay<t22) ok=m>SHP_M(x-1,y) && m>=SHP_M(x+1,y);
            else if(ay>t67) ok=m>SHP_M(x,y-1) && m>=SHP_M(x,y+1);
            else { int s=(dx[k]^dy[k])<0?-1:1; ok=m>SHP_M(x-s,y-1) && m>SHP_M(x+s,y+1); }
            if(!ok) continue;
            if(m>high){ out[k]=255; st[top++]=(int)k; } else out[k]=1;       /* 1 = ứng viên, giữ lại khi nối với biên mạnh */
        }
    }
#undef SHP_M
    while(top){
        int c=st[--top], cx=c%w, cy=c/w;
        for(int v=cy-1;v<=cy+1;v++) for(int u=cx-1;u<=cx+1;u++){ if(u<0 || v<0 || u>=w || v>=h) continue; size_t k=(size_t)v*(size_t)w+(size_t)u; if(out[k]==1){ out[k]=255; st[top++]=(int)k; } }
    }
    for(size_t i=0;i<total;i++) if(out[i]==1) out[i]=0;
    rc=0;
end:
    free(dx); free(dy); free(st); free(a); return rc;
}
/* Biến đổi Fourier nhanh cơ số 2, tại chỗ; re/im xen kẽ. tw: n/2 hệ số quay đã tính sẵn, dir = -1 thuận, 1 ngược (chưa chia n). */
static inline void shp_twiddle(double *tw, int n){ for(int k=0;k<n/2;k++){ double a=2*3.14159265358979323846*k/n; tw[2*k]=cos(a); tw[2*k+1]=sin(a); } }
static inline void shp_fft(double *v, int n, const double *tw, int dir){
    for(int i=1,j=0;i<n;i++){ int bit=n>>1; for(;j&bit;bit>>=1) j^=bit; j^=bit; if(i<j){ double a=v[2*i], b=v[2*i+1]; v[2*i]=v[2*j]; v[2*i+1]=v[2*j+1]; v[2*j]=a; v[2*j+1]=b; } }
    for(int len=2;len<=n;len<<=1){
        int half=len/2, step=n/len;
        for(int i=0;i<n;i+=len){
            double *a=v+2*i, *b=a+len;
            for(int k=0;k<half;k++){ double cr=tw[2*k*step], ci=dir*tw[2*k*step+1], x=b[2*k]*cr-b[2*k+1]*ci, y=b[2*k]*ci+b[2*k+1]*cr; b[2*k]=a[2*k]-x; b[2*k+1]=a[2*k+1]-y; a[2*k]+=x; a[2*k+1]+=y; }
        }
    }
}
/* rows: số hàng có dữ liệu (thuận: các hàng sau toàn 0) hoặc cần dùng (ngược). col: đệm 8 cột cho mỗi phần. spread: chia hàng và cột cho các nhân. */
typedef struct { double *v, *col; const double *tw, *th; int w, h, rows, dir, spread; } ShpFft2;
enum { SHP_ROWS=16, SHP_COLUMNS=32 };                                        /* hàng, cột trong một phần */
static inline void shp_fft2_rows(void *what, size_t part){ const ShpFft2 *f=(const ShpFft2*)what; int y=(int)part*SHP_ROWS, to=y+SHP_ROWS<f->rows?y+SHP_ROWS:f->rows; for(;y<to;y++) shp_fft(f->v+2*(size_t)y*(size_t)f->w,f->w,f->tw,f->dir); }
static inline void shp_fft2_columns(void *what, size_t part){
    const ShpFft2 *f=(const ShpFft2*)what; double *v=f->v, *col=f->col+(f->spread?16*part*(size_t)f->h:0); const int w=f->w, h=f->h; int x=(int)part*SHP_COLUMNS, to=x+SHP_COLUMNS<w?x+SHP_COLUMNS:w;
    for(;x<to;x+=8){
        const int cs=to-x<8?to-x:8;                                          /* a transform of 1, 2 or 4 columns has no eight */
        for(int y=0;y<h;y++){ const double *r=v+2*((size_t)y*(size_t)w+(size_t)x); for(int c=0;c<cs;c++){ col[2*(c*h+y)]=r[2*c]; col[2*(c*h+y)+1]=r[2*c+1]; } }
        for(int c=0;c<cs;c++) shp_fft(col+2*(size_t)c*(size_t)h,h,f->th,f->dir);
        for(int y=0;y<h;y++){ double *r=v+2*((size_t)y*(size_t)w+(size_t)x); for(int c=0;c<cs;c++){ r[2*c]=col[2*(c*h+y)]; r[2*c+1]=col[2*(c*h+y)+1]; } }
    }
}
static inline void shp_parts(int spread, size_t n, void *what, MocPart f){ if(spread) moc_parallel(n,what,f); else for(size_t i=0;i<n;i++) f(what,i); }
static inline void shp_fft2_on(double *v, int w, int h, const double *tw, const double *th, int rows, int dir, double *col, int spread){
    ShpFft2 f={v,col,tw,th,w,h,rows,dir,spread}; const size_t across=(size_t)(rows+SHP_ROWS-1)/SHP_ROWS, down=(size_t)(w+SHP_COLUMNS-1)/SHP_COLUMNS;
    if(dir<0) shp_parts(spread,across,&f,shp_fft2_rows);
    shp_parts(spread,down,&f,shp_fft2_columns);
    if(dir>0) shp_parts(spread,across,&f,shp_fft2_rows);
}
static inline void shp_fft2(double *v, int w, int h, const double *tw, const double *th, int rows, int dir, double *col){ shp_fft2_on(v,w,h,tw,th,rows,dir,col,0); }

/* Tương quan chéo của hai mặt phẳng số thực (planes > 1: cộng qua các mặt phẳng nằm liền nhau): out[(ih-th+1)*(iw-tw+1)] = tổng img*tpl. FFT theo khối; hai khối ngang đi chung một biến đổi phức. Mã trả về như trên.
   Khối nhỏ: mỗi nhân một khối, với bộ đệm riêng. Khối lớn (bộ đệm hàng chục MB): từng khối một, các nhân chia nhau hàng và cột. Kết quả không phụ thuộc cách chia. */
typedef struct { const float *img; float *out; const double *f, *wx, *wy; double *room; size_t each, fn; int iw, ih, ow, oh, fw, fh, bw, bh, planes, across, first, spread; } ShpBlocks;
static inline void shp_block(void *what, size_t part){
    const ShpBlocks *k=(const ShpBlocks*)what; const int at=k->first+(int)part, oy=at/k->across*k->bh, ox=at%k->across*2*k->bw, fw=k->fw, fh=k->fh, bw=k->bw, iw=k->iw, ih=k->ih, ow=k->ow, planes=k->planes, spread=k->spread; const size_t fn=k->fn;
    double *a=k->room+part*k->each, *sum=planes>1?a+2*fn:a, *col=sum+2*fn; const int rows=ih-oy<fh?ih-oy:fh, need=k->oh-oy<k->bh?k->oh-oy:k->bh;
    for(int z=0;z<planes;z++){
        const float *plane=k->img+(size_t)z*(size_t)iw*(size_t)ih; const double *g=k->f+2*fn*(size_t)z; memset(a,0,sizeof(double)*fn*2);
        for(int c=0;c<2;c++){ int left=ox+c*bw, cols=iw-left<fw?iw-left:fw; for(int y=0;y<rows && cols>0;y++){ const float *p=plane+(size_t)(oy+y)*(size_t)iw+left; double *d=a+2*(size_t)y*(size_t)fw+c; for(int x=0;x<cols;x++) d[2*x]=p[x]; } }
        shp_fft2_on(a,fw,fh,k->wx,k->wy,rows,-1,col,spread);
        for(size_t i=0;i<fn;i++){ double r=a[2*i]*g[2*i]+a[2*i+1]*g[2*i+1], m=a[2*i+1]*g[2*i]-a[2*i]*g[2*i+1]; if(z){ sum[2*i]+=r; sum[2*i+1]+=m; } else { sum[2*i]=r; sum[2*i+1]=m; } }
    }
    shp_fft2_on(sum,fw,fh,k->wx,k->wy,need,1,col,spread);
    for(int c=0;c<2;c++){ int left=ox+c*bw; for(int y=0;y<need;y++) for(int x=0;x<bw && left+x<ow;x++) k->out[(size_t)(oy+y)*(size_t)ow+(size_t)(left+x)]=(float)(sum[2*((size_t)y*(size_t)fw+(size_t)x)+(size_t)c]/(double)fn); }
}
static inline int shp_correlate_planes(const float *img, int iw, int ih, const float *tpl, int tw, int th, int planes, int (*stop)(void), float *out){
    int ow=iw-tw+1, oh=ih-th+1, fw=256, fh=256; while(fw<2*tw && fw<iw) fw*=2; while(fh<2*th && fh<ih) fh*=2; while(fw<tw) fw*=2; while(fh<th) fh*=2;
    const size_t fn=(size_t)fw*(size_t)fh; const int bw=fw-tw+1, bh=fh-th+1, across=(ow+2*bw-1)/(2*bw), blocks=across*((oh+bh-1)/bh), spread=fn>(size_t)1<<17 || blocks<2; int abreast=spread?1:blocks<6?blocks:6, rc=0;
    const size_t each=2*fn+(planes>1?2*fn:0)+16*(size_t)fh*(spread?(size_t)fw/SHP_COLUMNS:1), fixed=2*fn*(size_t)planes+(size_t)fw+(size_t)fh; double *f=(double*)malloc(sizeof(double)*(fixed+each*(size_t)abreast));
    if(!f && abreast>1){ abreast=1; f=(double*)malloc(sizeof(double)*(fixed+each)); }
    if(!f) return 1;
    double *wx=f+2*fn*(size_t)planes, *wy=wx+fw, *room=wy+fh; shp_twiddle(wx,fw); shp_twiddle(wy,fh); memset(f,0,sizeof(double)*fn*2*(size_t)planes);
    for(int z=0;z<planes;z++){ double *g=f+2*fn*(size_t)z; const float *t=tpl+(size_t)z*(size_t)tw*(size_t)th; for(int y=0;y<th;y++) for(int x=0;x<tw;x++) g[2*((size_t)y*(size_t)fw+(size_t)x)]=t[(size_t)y*(size_t)tw+(size_t)x]; shp_fft2_on(g,fw,fh,wx,wy,th,-1,room+(planes>1?4:2)*fn,spread); }
    ShpBlocks k={img,out,f,wx,wy,room,each,fn,iw,ih,ow,oh,fw,fh,bw,bh,planes,across,0,spread};
    for(;k.first<blocks;k.first+=abreast){ if(stop && stop()){ rc=2; break; } shp_parts(!spread,(size_t)(blocks-k.first<abreast?blocks-k.first:abreast),&k,shp_block); }
    free(f); return rc;
}
static inline int shp_correlate(const float *img, int iw, int ih, const float *tpl, int tw, int th, int (*stop)(void), float *out){ return shp_correlate_planes(img,iw,ih,tpl,tw,th,1,stop,out); }
#endif
