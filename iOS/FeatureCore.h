// Tìm mẫu bị xoay, co giãn trong ảnh, C thuần, không cần OpenCV: góc FAST-9 trên tháp ảnh, mô tả BRIEF 256 bit xoay theo hướng (cùng ý tưởng với ORB,
// bảng điểm tự sinh), ghép theo khoảng cách Hamming, RANSAC phép đồng dạng rồi bình phương tối thiểu, cuối cùng so tương quan điểm ảnh để loại kết quả sai.
#ifndef MOC_FEATURE_CORE_H
#define MOC_FEATURE_CORE_H
#include "ShapeCore.h"
#define FT_LEVELS 8
#define FT_EDGE 16
typedef struct { float x, y, resp, angle; int level; uint64_t d[4]; } FtKey;
typedef struct { FtKey *v; int n, cap; } FtKeys;
typedef struct { double m[6], score, corr; int inliers; } FtHit;              /* (x,y) mẫu -> (m0 x + m1 y + m2, m3 x + m4 y + m5) */
typedef struct { signed char a[256][4]; } FtPattern;
static inline uint32_t ft_rand(uint32_t *s){ *s^=*s<<13; *s^=*s>>17; *s^=*s<<5; return *s; }
static inline void ft_pattern(FtPattern *p){                                 /* cặp điểm phân bố gần chuẩn, trong bán kính 13 */
    uint32_t s=0x9E3779B9u; for(int i=0;i<256;i++) for(;;){ int q[4], ok=1; for(int k=0;k<4;k++){ int v=0; for(int j=0;j<6;j++) v+=(int)(ft_rand(&s)%9)-4; q[k]=v; } if(q[0]*q[0]+q[1]*q[1]>169 || q[2]*q[2]+q[3]*q[3]>169) ok=0; if(abs(q[0]-q[2])+abs(q[1]-q[3])<3) ok=0; if(ok){ for(int k=0;k<4;k++) p->a[i][k]=(signed char)q[k]; break; } }
}
static inline unsigned char *ft_resize(const unsigned char *g, int w, int h, int W, int H){
    unsigned char *o=(unsigned char*)malloc((size_t)W*(size_t)H); if(!o) return NULL;
    for(int y=0;y<H;y++){ double v=(y+.5)*h/H-.5; int a=(int)floor(v); double fy=v-a; int y0=a<0?0:a, y1=a+1>=h?h-1:a+1; if(y0>=h) y0=h-1;
        for(int x=0;x<W;x++){ double u=(x+.5)*w/W-.5; int b=(int)floor(u); double fx=u-b; int x0=b<0?0:b, x1=b+1>=w?w-1:b+1; if(x0>=w) x0=w-1; const unsigned char *p=g+(size_t)y0*(size_t)w, *q=g+(size_t)y1*(size_t)w; o[(size_t)y*(size_t)W+(size_t)x]=(unsigned char)lrint((p[x0]*(1-fx)+p[x1]*fx)*(1-fy)+(q[x0]*(1-fx)+q[x1]*fx)*fy); } }
    return o;
}
static inline int ft_smooth(unsigned char *g, int w, int h){                  /* Gauss 7x7, sigma 2 */
    static const int K[4]={56,49,34,17}; unsigned char *t=(unsigned char*)malloc((size_t)w*(size_t)h); if(!t) return 1;   /* 56+2*(49+34+17) = 256 */
    for(int pass=0;pass<2;pass++){ const unsigned char *s=pass?t:g; unsigned char *d=pass?g:t; for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int v=K[0]*s[(size_t)y*(size_t)w+(size_t)x]; for(int k=1;k<4;k++){ int a=pass?y-k:x-k, b=pass?y+k:x+k, m=pass?h:w; if(a<0) a=0; if(b>=m) b=m-1; v+=K[k]*(pass?s[(size_t)a*(size_t)w+(size_t)x]+s[(size_t)b*(size_t)w+(size_t)x]:s[(size_t)y*(size_t)w+(size_t)a]+s[(size_t)y*(size_t)w+(size_t)b]); } d[(size_t)y*(size_t)w+(size_t)x]=(unsigned char)((v+128)>>8); } }
    free(t); return 0;
}
static inline int ft_corner(const unsigned char *p, const int *ring, int t){  /* FAST-9: 9 điểm liền nhau trên vòng 16 cùng sáng hoặc cùng tối; trả độ mạnh */
    int c=*p, best=0;
    int a=p[ring[0]]-c, b=p[ring[8]]-c, e=p[ring[4]]-c, f=p[ring[12]]-c;
    if(!((a>t)+(b>t)+(e>t)+(f>t)>=2 || (a<-t)+(b<-t)+(e<-t)+(f<-t)>=2)) return 0;
    for(int sign=1;sign>=-1;sign-=2){ int run=0, sum=0; for(int k=0;k<25;k++){ int d=sign*(p[ring[k&15]]-c); if(d>t){ run++; sum+=d-t; if(run>=9 && sum>best) best=sum; } else run=sum=0; } }
    return best;
}
static inline int ft_byresp(const void *a, const void *b){ float x=((const FtKey*)a)->resp, y=((const FtKey*)b)->resp; return x>y?-1:x<y; }
/* Tìm và mô tả điểm đặc trưng; toạ độ trả về theo ảnh gốc. up = 2: phóng đôi trước (mẫu nhỏ). 0 = OK, 1 = hết bộ nhớ, 2 = bị dừng. */
static inline int ft_detect(const unsigned char *gray, int w0, int h0, int up, int most, const FtPattern *pt, int (*stop)(void), FtKeys *out){
    static const int CX[16]={0,1,2,3,3,3,2,1,0,-1,-2,-3,-3,-3,-2,-1}, CY[16]={-3,-3,-2,-1,0,1,2,3,3,3,2,1,0,-1,-2,-3}; int rc=0; double scale=1.0/up, total=0; memset(out,0,sizeof *out);
    for(int l=0;l<FT_LEVELS;l++) total+=pow(1/1.44,l);
    for(int l=0;l<FT_LEVELS && !rc;l++,scale*=1.2){
        int w=(int)lrint(w0/scale), h=(int)lrint(h0/scale), want=(int)(most*pow(1/1.44,l)/total)+8; if(w<2*FT_EDGE+3 || h<2*FT_EDGE+3) break;
        unsigned char *g=ft_resize(gray,w0,h0,w,h); int *score=(int*)calloc((size_t)w*(size_t)h,sizeof(int)); FtKeys k={0,0,0}; int ring[16]; if(!g || !score){ rc=1; goto next; }
        for(int i=0;i<16;i++) ring[i]=CY[i]*w+CX[i];
        for(int t=20;t>=7;t-=13){                                            /* ảnh ít tương phản: hạ ngưỡng */
            k.n=0; memset(score,0,sizeof(int)*(size_t)w*(size_t)h);
            for(int y=FT_EDGE;y<h-FT_EDGE;y++){ if(stop && !(y&31) && stop()){ rc=2; goto next; } for(int x=FT_EDGE;x<w-FT_EDGE;x++) score[(size_t)y*(size_t)w+(size_t)x]=ft_corner(g+(size_t)y*(size_t)w+(size_t)x,ring,t); }
            for(int y=FT_EDGE;y<h-FT_EDGE;y++) for(int x=FT_EDGE;x<w-FT_EDGE;x++){
                const int *s=score+(size_t)y*(size_t)w+(size_t)x; int v=*s; if(!v || v<s[-1] || v<=s[1] || v<s[-w] || v<=s[w] || v<s[-w-1] || v<s[-w+1] || v<=s[w-1] || v<=s[w+1]) continue;
                if(k.n==k.cap){ int c=k.cap?2*k.cap:256; FtKey *q=(FtKey*)realloc(k.v,sizeof *q*(size_t)c); if(!q){ rc=1; goto next; } k.v=q; k.cap=c; }
                FtKey *q=&k.v[k.n++]; memset(q,0,sizeof *q); q->x=(float)x; q->y=(float)y; q->resp=(float)v; q->level=l;
            }
            if(k.n>=want/2) break;
        }
        if(k.n>1) qsort(k.v,(size_t)k.n,sizeof *k.v,ft_byresp);
        if(ft_smooth(g,w,h)){ rc=1; goto next; }
        {   int cw=w/32+1, ch=h/32+1, took=0; unsigned char *cell=(unsigned char*)calloc((size_t)cw*(size_t)ch,1); if(!cell){ rc=1; goto next; }
            for(int round=0;round<2 && took<want;round++) for(int i=0;i<k.n && took<want;i++){        /* rải đều: mỗi ô 32x32 tối đa 6 điểm, thiếu thì lấy thêm */
                FtKey *q=&k.v[i]; if(q->level<0) continue;
                unsigned char *c=&cell[(size_t)((int)q->y/32)*(size_t)cw+(size_t)((int)q->x/32)]; if(!round && *c>=6) continue;
                (*c)++; const unsigned char *p=g+(size_t)q->y*(size_t)w+(size_t)q->x; double mx=0,my=0; for(int y=-15;y<=15;y++) for(int x=-15;x<=15;x++) if(x*x+y*y<=225){ int v=p[y*w+x]; mx+=x*v; my+=y*v; }
                double a=atan2(my,mx), ca=cos(a), sa=sin(a); FtKey r=*q; r.angle=(float)a;
                for(int b=0;b<256;b++){ const signed char *e=pt->a[b]; int x1=(int)lrint(e[0]*ca-e[1]*sa), y1=(int)lrint(e[0]*sa+e[1]*ca), x2=(int)lrint(e[2]*ca-e[3]*sa), y2=(int)lrint(e[2]*sa+e[3]*ca); if(p[y1*w+x1]<p[y2*w+x2]) r.d[b>>6]|=1ull<<(b&63); }
                r.x=(float)((q->x+.5)*w0/w-.5); r.y=(float)((q->y+.5)*h0/h-.5); q->level=-1;
                if(out->n==out->cap){ int c2=out->cap?2*out->cap:512; FtKey *z=(FtKey*)realloc(out->v,sizeof *z*(size_t)c2); if(!z){ rc=1; break; } out->v=z; out->cap=c2; }
                out->v[out->n++]=r; took++;
            }
            free(cell); }
    next: free(g); free(score); free(k.v);
    }
    if(rc){ free(out->v); memset(out,0,sizeof *out); }
    return rc;
}
static inline int ft_dist(const FtKey *a, const FtKey *b){ int d=0; for(int i=0;i<4;i++) d+=__builtin_popcountll(a->d[i]^b->d[i]); return d; }
static inline double ft_score(int d){ double r=d/256.0; return 100*(1-r*r); }    /* 100 = trùng hẳn; 90 ứng với lệch khoảng 80/256 bit */
typedef struct { double x, y, u, v, s, e; } FtPair;                         /* mẫu (x,y) <-> ảnh (u,v); e = sai số vị trí dự kiến (điểm ảnh): tầng tháp càng thô càng lớn */
static inline int ft_solve3(double a[3][4], double *x){ for(int c=0;c<3;c++){ int p=c; for(int r=c+1;r<3;r++) if(fabs(a[r][c])>fabs(a[p][c])) p=r; if(fabs(a[p][c])<1e-9) return 1; for(int k=0;k<4;k++){ double t=a[c][k]; a[c][k]=a[p][k]; a[p][k]=t; } for(int r=0;r<3;r++) if(r!=c){ double f=a[r][c]/a[c][c]; for(int k=c;k<4;k++) a[r][k]-=f*a[c][k]; } } for(int c=0;c<3;c++) x[c]=a[c][3]/a[c][c]; return 0; }
static inline int ft_fit(const FtPair *p, const unsigned char *in, int n, int affine, double m[6]){
    double sx=0,sy=0,su=0,sv=0,sw=0; int c=0; for(int i=0;i<n;i++) if(in[i]){ double w=1/(p[i].e*p[i].e); sx+=w*p[i].x; sy+=w*p[i].y; su+=w*p[i].u; sv+=w*p[i].v; sw+=w; c++; } if(c<2) return 1;
    sx/=sw; sy/=sw; su/=sw; sv/=sw;
    if(affine){ double a[3][4]={{0}}, b[3][4]={{0}}, q[3], r[3]; for(int i=0;i<n;i++) if(in[i]){ double w=1/(p[i].e*p[i].e), z[3]={p[i].x-sx,p[i].y-sy,1}; for(int j=0;j<3;j++){ for(int k=0;k<3;k++){ a[j][k]+=w*z[j]*z[k]; b[j][k]+=w*z[j]*z[k]; } a[j][3]+=w*z[j]*(p[i].u-su); b[j][3]+=w*z[j]*(p[i].v-sv); } } if(ft_solve3(a,q) || ft_solve3(b,r)) return 1; m[0]=q[0]; m[1]=q[1]; m[2]=q[2]+su-q[0]*sx-q[1]*sy; m[3]=r[0]; m[4]=r[1]; m[5]=r[2]+sv-r[0]*sx-r[1]*sy; return 0; }
    double a=0,b=0,d=0; for(int i=0;i<n;i++) if(in[i]){ double w=1/(p[i].e*p[i].e), x=p[i].x-sx, y=p[i].y-sy, u=p[i].u-su, v=p[i].v-sv; a+=w*(x*u+y*v); b+=w*(x*v-y*u); d+=w*(x*x+y*y); } if(d<1e-9) return 1;
    a/=d; b/=d; m[0]=a; m[1]=-b; m[2]=su-a*sx+b*sy; m[3]=b; m[4]=a; m[5]=sv-b*sx-a*sy; return 0;
}
static inline int ft_inliers(const FtPair *p, int n, const double m[6], double tol, unsigned char *in){ int c=0; for(int i=0;i<n;i++){ double x=m[0]*p[i].x+m[1]*p[i].y+m[2]-p[i].u, y=m[3]*p[i].x+m[4]*p[i].y+m[5]-p[i].v; in[i]=x*x+y*y<=tol*tol*p[i].e*p[i].e; c+=in[i]; } return c; }
/* Tương quan chuẩn hoá giữa mẫu và phần ảnh ở vị trí tìm được, lưới tối đa 48x48; mẫu đen trong suốt không xét riêng. */
static inline double ft_check(const unsigned char *t, int tw, int th, const unsigned char *g, int w, int h, const double m[6]){
    double sa=0,sb=0,aa=0,bb=0,ab=0; int n=0, all=0, sx=tw/48+1, sy=th/48+1;
    for(int y=sy/2;y<th;y+=sy) for(int x=sx/2;x<tw;x+=sx){ all++; double u=m[0]*x+m[1]*y+m[2], v=m[3]*x+m[4]*y+m[5]; int x0=(int)floor(u), y0=(int)floor(v); if(x0<0 || y0<0 || x0+1>=w || y0+1>=h) continue; double fx=u-x0, fy=v-y0; const unsigned char *p=g+(size_t)y0*(size_t)w+(size_t)x0; double b=(p[0]*(1-fx)+p[1]*fx)*(1-fy)+(p[w]*(1-fx)+p[w+1]*fx)*fy, a=t[(size_t)y*(size_t)tw+(size_t)x]; sa+=a; sb+=b; aa+=a*a; bb+=b*b; ab+=a*b; n++; }
    if(n<all*0.6 || n<16) return 0;
    double va=aa-sa*sa/n, vb=bb-sb*sb/n; return va>0 && vb>0?(ab-sa*sb/n)/sqrt(va*vb):0;
}
/* Một vòng Lucas–Kanade: Gauss–Newton trên 6 tham số affine và 2 tham số độ sáng (a*ảnh + b ~ mẫu). Cập nhật m tại chỗ. */
static inline void ft_align(const unsigned char *t, int tw, int th, const unsigned char *g, int w, int h, int rounds, double m[6]){
    int step=1+(tw>th?tw:th)/96; double cx=(tw-1)/2.0, cy=(th-1)/2.0, gain=1, bias=0;
    for(int it=0;it<rounds;it++){
        double A[8][9]={{0}}; int n=0;
        for(int y=step/2;y<th;y+=step) for(int x=step/2;x<tw;x+=step){
            double u=m[0]*x+m[1]*y+m[2], v=m[3]*x+m[4]*y+m[5]; int x0=(int)floor(u), y0=(int)floor(v); if(x0<1 || y0<1 || x0+2>=w || y0+2>=h) continue;
            double fx=u-x0, fy=v-y0; const unsigned char *p=g+(size_t)y0*(size_t)w+(size_t)x0;
#define FT_BI(q) (((q)[0]*(1-fx)+(q)[1]*fx)*(1-fy)+((q)[w]*(1-fx)+(q)[w+1]*fx)*fy)
            double i=FT_BI(p), gx=(FT_BI(p+1)-FT_BI(p-1))/2, gy=(FT_BI(p+w)-FT_BI(p-w))/2, dx=x-cx, dy=y-cy, r=t[(size_t)y*(size_t)tw+(size_t)x]-(gain*i+bias);
#undef FT_BI
            double j[8]={gain*gx*dx,gain*gx*dy,gain*gx,gain*gy*dx,gain*gy*dy,gain*gy,i,1}, k=fabs(r)>30?30/fabs(r):1;                     /* trọng số Huber: phần bị che không kéo lệch */
            for(int a=0;a<8;a++){ for(int b=0;b<8;b++) A[a][b]+=k*j[a]*j[b]; A[a][8]+=k*j[a]*r; } n++;
        }
        if(n<32) return;
        for(int c=0;c<8;c++) A[c][c]*=1.0001;
        for(int c=0;c<8;c++){ int p=c; for(int r=c+1;r<8;r++) if(fabs(A[r][c])>fabs(A[p][c])) p=r; if(fabs(A[p][c])<1e-9) return; for(int k=0;k<9;k++){ double z=A[c][k]; A[c][k]=A[p][k]; A[p][k]=z; } for(int r=0;r<8;r++) if(r!=c){ double f=A[r][c]/A[c][c]; for(int k=c;k<9;k++) A[r][k]-=f*A[c][k]; } }
        double d[8], far=0; for(int c=0;c<8;c++) d[c]=A[c][8]/A[c][c];
        m[0]+=d[0]; m[1]+=d[1]; m[2]+=d[2]-d[0]*cx-d[1]*cy; m[3]+=d[3]; m[4]+=d[4]; m[5]+=d[5]-d[3]*cx-d[4]*cy; gain+=d[6]; bias+=d[7]; if(gain<0.2) gain=0.2;
        far=fabs(d[2])+fabs(d[5])+(fabs(d[0])+fabs(d[3]))*cx+(fabs(d[1])+fabs(d[4]))*cy; if(far<0.01 || far>64) return;
    }
}
/* Căn chỉnh trên ảnh mượt (bắt được lệch vài điểm ảnh) rồi trên ảnh gốc; chỉ nhận khi tương quan tăng. 0 = OK, 1 = hết bộ nhớ. */
static inline int ft_polish(const unsigned char *t, int tw, int th, const unsigned char *g, int w, int h, double m[6], double *corr){
    double x0=1e9,y0=1e9,x1=-1e9,y1=-1e9; for(int i=0;i<4;i++){ double a=(i&1)*tw, b=(i>>1)*th, u=m[0]*a+m[1]*b+m[2], v=m[3]*a+m[4]*b+m[5]; x0=fmin(x0,u); x1=fmax(x1,u); y0=fmin(y0,v); y1=fmax(y1,v); }
    int l=(int)fmax(0,floor(x0)-24), o=(int)fmax(0,floor(y0)-24), r=(int)fmin(w,ceil(x1)+24), b=(int)fmin(h,ceil(y1)+24), W=r-l, H=b-o; if(W<8 || H<8) return 0;      /* chỉ mượt vùng quanh mẫu */
    unsigned char *a=(unsigned char*)malloc((size_t)tw*(size_t)th), *c=(unsigned char*)malloc((size_t)W*(size_t)H), *q=(unsigned char*)malloc((size_t)W*(size_t)H); int rc=1; if(!a || !c || !q) goto end;
    memcpy(a,t,(size_t)tw*(size_t)th); for(int y=0;y<H;y++) memcpy(q+(size_t)y*(size_t)W,g+(size_t)(o+y)*(size_t)w+(size_t)l,(size_t)W); memcpy(c,q,(size_t)W*(size_t)H); if(ft_smooth(a,tw,th) || ft_smooth(c,W,H)) goto end;
    {   double z[6]; memcpy(z,m,sizeof z); z[2]-=l; z[5]-=o;
        for(int pass=0;pass<2;pass++){ double y[6]; memcpy(y,z,sizeof y); ft_align(pass?t:a,tw,th,pass?q:c,W,H,20,y); double v=ft_check(t,tw,th,q,W,H,y); if(v>=*corr){ *corr=v; memcpy(z,y,sizeof z); } }
        memcpy(m,z,sizeof z); m[2]+=l; m[5]+=o; }
    rc=0;
end:
    free(a); free(c); free(q); return rc;
}
/* Mẫu t trong ảnh đã có đặc trưng k. 0 = tìm thấy (hit), 3 = không thấy, 1/2 như trên. */
static inline int ft_find(const unsigned char *t, int tw, int th, const unsigned char *g, int w, int h, const FtKeys *k, int up, double low, const FtPattern *pt, int (*stop)(void), FtHit *hit){
    FtKeys q; int rc=ft_detect(t,tw,th,up,800,pt,stop,&q); if(rc) return rc;
    FtPair *p=(FtPair*)malloc(sizeof *p*(size_t)(q.n+1)); unsigned char *in=(unsigned char*)malloc((size_t)q.n+1), *best=(unsigned char*)malloc((size_t)q.n+1); int n=0, top=0; rc=3; if(!p || !in || !best){ rc=1; goto end; }
    for(int i=0;i<q.n;i++){
        if(stop && !(i&31) && stop()){ rc=2; goto end; }
        int a=257, b=257, at=-1; for(int j=0;j<k->n;j++){ int d=ft_dist(&q.v[i],&k->v[j]); if(d<a){ a=d; at=j; } } if(at<0 || ft_score(a)<low) continue;
        for(int j=0;j<k->n;j++){ double x=k->v[j].x-k->v[at].x, y=k->v[j].y-k->v[at].y; if(x*x+y*y<100) continue; int d=ft_dist(&q.v[i],&k->v[j]); if(d<b) b=d; }
        if(a>24 && a>0.9*b) continue;                                        /* có chỗ khác giống gần bằng: không tin được, trừ khi gần như trùng hẳn */
        p[n].x=q.v[i].x; p[n].y=q.v[i].y; p[n].u=k->v[at].x; p[n].v=k->v[at].y; p[n].s=ft_score(a); p[n].e=fmax(0.5,pow(1.2,k->v[at].level)/up); n++;
    }
    if(n>=4){
        uint32_t s=0x12345678u; double m[6], keep[6]={0};
        for(int it=0;it<3000;it++){
            if(stop && !(it&255) && stop()){ rc=2; goto end; }
            int i=(int)(ft_rand(&s)%(uint32_t)n), j=(int)(ft_rand(&s)%(uint32_t)n); double x=p[j].x-p[i].x, y=p[j].y-p[i].y, d=x*x+y*y; if(i==j || d<64) continue;
            double u=p[j].u-p[i].u, v=p[j].v-p[i].v, a=(x*u+y*v)/d, b=(x*v-y*u)/d, z=sqrt(a*a+b*b); if(z<0.15 || z>6) continue;
            m[0]=a; m[1]=-b; m[2]=p[i].u-a*p[i].x+b*p[i].y; m[3]=b; m[4]=a; m[5]=p[i].v-b*p[i].x-a*p[i].y; int c=ft_inliers(p,n,m,3,in); if(c>top){ top=c; memcpy(best,in,(size_t)n); memcpy(keep,m,sizeof keep); }
        }
        if(top>=4){
            for(int r=0;r<4;r++){ if(ft_fit(p,best,n,0,m)) break; int c=ft_inliers(p,n,m,r<3?3:2,in); if(c<4) break; top=c; memcpy(best,in,(size_t)n); memcpy(keep,m,sizeof keep); }
            double corr=ft_check(t,tw,th,g,w,h,keep);
            if(top>=8 && !ft_fit(p,best,n,1,m)){ double d=m[0]*m[4]-m[1]*m[3], e=keep[0]*keep[4]-keep[1]*keep[3], c2=d>e*0.4 && d<e*2.5?ft_check(t,tw,th,g,w,h,m):0; if(c2>corr+0.003){ corr=c2; memcpy(keep,m,sizeof keep); } }   /* biến dạng nghiêng */
            if(corr>=(top>=8?0.5:0.65)){ if(ft_polish(t,tw,th,g,w,h,keep,&corr)){ rc=1; goto end; } double sum=0; int c=0; for(int i=0;i<n;i++) if(best[i]){ sum+=p[i].s; c++; } memcpy(hit->m,keep,sizeof keep); hit->inliers=c; hit->score=c?sum/c:0; hit->corr=corr; rc=0; }
        }
    }
end:
    free(p); free(in); free(best); free(q.v); return rc;
}
#endif
