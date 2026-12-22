// cv.* của bản dựng KHÔNG có OpenCV: C thuần (hợp lệ cả trong C++), kết quả theo đúng công thức của OpenCV 4.x. Hợp đồng ở iOS/AutoBridge.c:
// 0 = OK và *out là buffer malloc (engine free), khác 0 = lỗi. Được đưa vào đúng một lần bởi iOS/CvBridge.mm hoặc tests/hoststub.c;
// tests/cvdiff.cpp so từng hàm với OpenCV thật.
#include "ShapeCore.h"

extern int moc_host_should_stop(void) __attribute__((weak));
static int cvf_stop(void){ return moc_host_should_stop && moc_host_should_stop(); }

#define CVF_BAD(p,w,h) (!(p) || (w)<=0 || (h)<=0)
static inline unsigned char cvf_gray(const unsigned char *p){ return (unsigned char)((p[0]*9798 + p[1]*19235 + p[2]*3735 + 16384) >> 15); }
static inline unsigned char cvf_byte(double v){ long r = lrint(v); return (unsigned char)(r<0?0:r>255?255:r); }
static inline unsigned char *cvf_new(int w, int h){ return (unsigned char*)malloc((size_t)w*(size_t)h*4u); }
static unsigned char *cvf_gray_plane(const unsigned char *rgba, int w, int h){
    size_t n=(size_t)w*(size_t)h; unsigned char *g=(unsigned char*)malloc(n); if(g) for(size_t i=0;i<n;i++) g[i]=cvf_gray(rgba+4*i); return g;
}
static int cvf_expand(unsigned char *plane, int w, int h, unsigned char **out){               /* 1 kênh -> RGBA xám, giải phóng plane */
    size_t n=(size_t)w*(size_t)h; unsigned char *o=cvf_new(w,h);
    if(o){ for(size_t i=0;i<n;i++){ o[4*i]=o[4*i+1]=o[4*i+2]=plane[i]; o[4*i+3]=255; } *out=o; }
    free(plane); return o?0:1;
}

int moc_host_cv_cvt_color(const unsigned char *rgba, int w, int h, const char *mode, unsigned char **out){
    if(CVF_BAD(rgba,w,h) || !out || !mode) return 1;
    int gray=!strcmp(mode,"rgb2gray") || !strcmp(mode,"rgba2gray") || !strcmp(mode,"bgr2gray"), same=!strcmp(mode,"gray2rgb") || !strcmp(mode,"gray2rgba"),
        swap=!strcmp(mode,"rgb2bgr") || !strcmp(mode,"bgr2rgb"), hsv=!strcmp(mode,"rgb2hsv") || !strcmp(mode,"rgba2hsv"), rgb=!strcmp(mode,"hsv2rgb");
    if(!(gray || same || swap || hsv || rgb)) return 1;
    size_t n=(size_t)w*(size_t)h; unsigned char *o=cvf_new(w,h); if(!o) return 1;
    for(size_t i=0;i<n;i++){
        const unsigned char *p=rgba+4*i; unsigned char *d=o+4*i;
        if(gray){ d[0]=d[1]=d[2]=cvf_gray(p); d[3]=255; }
        else if(same) memcpy(d,p,4);
        else if(swap){ d[0]=p[2]; d[1]=p[1]; d[2]=p[0]; d[3]=p[3]; }
        else if(hsv){                                                        /* H 0..179, S và V 0..255 */
            int r=p[0], g=p[1], b=p[2], v=r>g?r:g, m=r<g?r:g; if(b>v) v=b; if(b<m) m=b;
            int diff=v-m, sd=v?(int)lrint((255<<12)/(double)v):0, hd=diff?(int)lrint((180<<12)/(6.0*diff)):0;
            int q=v==r ? g-b : v==g ? b-r+2*diff : r-g+4*diff; q=(q*hd+(1<<11))>>12; if(q<0) q+=180;
            d[0]=(unsigned char)(q>255?255:q); d[1]=(unsigned char)((diff*sd+(1<<11))>>12); d[2]=(unsigned char)v; d[3]=255;
        } else {
            static const int sector[6][3]={{1,3,0},{1,0,2},{3,0,1},{0,2,1},{0,1,3},{2,1,0}};
            float q=p[0]*(6.f/180.f), s=p[1]*(1.f/255.f), v=p[2]*(1.f/255.f), t[4]; int k=(int)floorf(q); q-=(float)k; k%=6; if(k<0) k+=6;
            t[0]=v; t[1]=v*(1.f-s); t[2]=v*(1.f-s*q); t[3]=v*(1.f-s*(1.f-q));
            float bb=s==0?v:t[sector[k][0]], gg=s==0?v:t[sector[k][1]], rr=s==0?v:t[sector[k][2]];
            d[0]=cvf_byte(rr*255.f); d[1]=cvf_byte(gg*255.f); d[2]=cvf_byte(bb*255.f); d[3]=255;
        }
    }
    *out=o; return 0;
}

int moc_host_cv_threshold(const unsigned char *rgba, int w, int h, double thresh, double maxval, const char *type, unsigned char **out, double *used){
    static const char *const T[]={"binary","binary_inv","trunc","tozero","tozero_inv","otsu"}; int t=-1;
    if(CVF_BAD(rgba,w,h) || !out || !type || !isfinite(thresh) || !isfinite(maxval)) return 1;
    for(int i=0;i<6;i++) if(!strcmp(type,T[i])) t=i;
    if(t<0) return 1;
    size_t n=(size_t)w*(size_t)h; unsigned char *g=cvf_gray_plane(rgba,w,h); if(!g) return 1;
    if(t==5){
        long hist[256]={0}; for(size_t i=0;i<n;i++) hist[g[i]]++;
        double scale=1.0/(double)n, mu=0, mu1=0, q1=0, best=0; int at=0; for(int i=0;i<256;i++) mu+=i*(double)hist[i]; mu*=scale;
        for(int i=0;i<256;i++){
            double p=hist[i]*scale; mu1*=q1; q1+=p; double q2=1.0-q1;
            if(fmin(q1,q2)<1.1920929e-07 || fmax(q1,q2)>1.0-1.1920929e-07) continue;
            mu1=(mu1+i*p)/q1; double mu2=(mu-q1*mu1)/q2, s=q1*q2*(mu1-mu2)*(mu1-mu2); if(s>best){ best=s; at=i; }
        }
        thresh=at; t=0;
    }
    double f=floor(thresh); int th=(int)fmax(-1000,fmin(1000,f)), clip=th<0?0:th>255?255:th; unsigned char mv=cvf_byte(fmax(-1000,fmin(1000,maxval)));
    for(size_t i=0;i<n;i++){ int v=g[i], up=v>th; g[i]=(unsigned char)(t==0?(up?mv:0):t==1?(up?0:mv):t==2?(up?clip:v):t==3?(up?v:0):(up?0:v)); }
    if(cvf_expand(g,w,h,out)) return 1;
    if(used) *used=f;
    return 0;
}

int moc_host_cv_in_range(const unsigned char *rgba, int w, int h, const unsigned char *lo, const unsigned char *hi, unsigned char **out){
    if(CVF_BAD(rgba,w,h) || !out || !lo || !hi) return 1;
    size_t n=(size_t)w*(size_t)h; unsigned char *o=cvf_new(w,h); if(!o) return 1;
    for(size_t i=0;i<n;i++){ const unsigned char *p=rgba+4*i; int in=1; for(int c=0;c<4;c++) in&=p[c]>=lo[c] && p[c]<=hi[c]; o[4*i]=o[4*i+1]=o[4*i+2]=in?255:0; o[4*i+3]=255; }
    *out=o; return 0;
}

int moc_host_cv_bitwise(const char *op, const unsigned char *a, const unsigned char *b, int w, int h, unsigned char **out){
    if(!op || CVF_BAD(a,w,h) || !out) return 1;
    int k=!strcmp(op,"not")?0:!strcmp(op,"and")?1:!strcmp(op,"or")?2:!strcmp(op,"xor")?3:-1; if(k<0 || (k && !b)) return 1;
    size_t n=(size_t)w*(size_t)h*4u; unsigned char *o=(unsigned char*)malloc(n); if(!o) return 1;
    for(size_t i=0;i<n;i++) o[i]=(unsigned char)(k==0?~a[i]:k==1?a[i]&b[i]:k==2?a[i]|b[i]:a[i]^b[i]);
    *out=o; return 0;
}
int moc_host_cv_absdiff(const unsigned char *a, const unsigned char *b, int w, int h, unsigned char **out){
    if(CVF_BAD(a,w,h) || !b || !out) return 1;
    size_t n=(size_t)w*(size_t)h*4u; unsigned char *o=(unsigned char*)malloc(n); if(!o) return 1;
    for(size_t i=0;i<n;i++) o[i]=(unsigned char)abs((int)a[i]-(int)b[i]);
    *out=o; return 0;
}

static void cvf_pick(unsigned char *__restrict d, const unsigned char *__restrict a, const unsigned char *__restrict b, size_t n, int grow){
    if(grow) for(size_t i=0;i<n;i++) d[i]=a[i]>b[i]?a[i]:b[i];
    else for(size_t i=0;i<n;i++) d[i]=a[i]<b[i]?a[i]:b[i];
}
static void cvf_fold(unsigned char *__restrict d, const unsigned char *__restrict a, size_t n, int grow){
    if(grow) for(size_t i=0;i<n;i++) d[i]=a[i]>d[i]?a[i]:d[i];
    else for(size_t i=0;i<n;i++) d[i]=a[i]<d[i]?a[i]:d[i];
}
/* Co/giãn với hạt nhân đối xứng: hàng i rộng ±half[i] quanh tâm (âm = hàng trống). Ngoài ảnh không tính, như viền mặc định của OpenCV. 1 = bị Dừng.
   Mỗi hàng ảnh dựng bảng cực trị cho đoạn dài 1, 2, 4… điểm; cửa sổ rộng bao nhiêu cũng chỉ là hai đoạn chồng nhau. buf: 9 hàng dài w+2r. */
static int cvf_morph(const unsigned char *src, int w, int h, const int *half, int k, int grow, unsigned char *dst, unsigned char *buf){
    size_t row=(size_t)w*4u; int r=k/2, n=w+2*r; size_t wide=(size_t)n*4u; unsigned char *win=buf+8*wide;
    memset(dst,grow?0:255,row*(size_t)h);
    for(int y=0;y<h;y++){
        if(!(y&7) && cvf_stop()) return 1;
        memset(buf,grow?0:255,wide); memcpy(buf+4*(size_t)r,src+(size_t)y*row,row);
        for(int j=1;(1<<j)<=k;j++) cvf_pick(buf+(size_t)j*wide,buf+(size_t)(j-1)*wide,buf+(size_t)(j-1)*wide+4*(size_t)(1<<(j-1)),4*(size_t)(n-(1<<j)+1),grow);
        for(int i=0,last=-1;i<=r;i++){
            int f=half[i], j=0; if(f<0) continue;
            while((2<<j)<=2*f+1) j++;
            if(f!=last) cvf_pick(win,buf+(size_t)j*wide+4*(size_t)(r-f),buf+(size_t)j*wide+4*(size_t)(r+f+1-(1<<j)),row,grow);
            last=f;
            for(int side=0;side<(i==r?1:2);side++){ int to=side?y-(r-i):y+(r-i); if(to<0 || to>=h) continue; cvf_fold(dst+(size_t)to*row,win,row,grow); }
        }
    }
    return 0;
}
int moc_host_cv_morphology(const unsigned char *rgba, int w, int h, const char *op, int k, const char *shape, int times, unsigned char **out){
    static const char *const OP[]={"erode","dilate","open","close","gradient","tophat","blackhat"}; int o=-1, r=k/2, half[99], halt=0;
    if(CVF_BAD(rgba,w,h) || !op || !out || k<1 || k>99 || !(k&1)) return 1;
    for(int i=0;i<7;i++) if(!strcmp(op,OP[i])) o=i;
    if(!shape) shape="rect";
    int sh=!strcmp(shape,"rect")?0:!strcmp(shape,"cross")?1:!strcmp(shape,"ellipse")?2:-1; if(o<0 || sh<0) return 1;
    for(int i=0;i<k;i++){ int dy=i-r; half[i]=sh==0?r:sh==1?(dy==0?r:0):r?(int)lrint(r*sqrt((r*r-dy*dy)*(1.0/((double)r*r)))):0; }
    if(times<1) times=1;
    size_t n=(size_t)w*(size_t)h*4u; unsigned char *a=(unsigned char*)malloc(n), *b=(unsigned char*)malloc(n), *keep=o==4?(unsigned char*)malloc(n):NULL, *buf=(unsigned char*)malloc(36u*(size_t)(w+2*r));
    if(!a || !b || !buf || (o==4 && !keep)){ free(a); free(b); free(keep); free(buf); return 1; }
#define CVF_PASS(grow) for(int i=0;i<times && !halt;i++){ halt=cvf_morph(a,w,h,half,k,grow,b,buf); unsigned char *z=a; a=b; b=z; }
    memcpy(a,rgba,n);
    if(o==0 || o==2 || o==5) CVF_PASS(0) else CVF_PASS(1)
    if(o==2 || o==5) CVF_PASS(1)
    if(o==3 || o==6) CVF_PASS(0)
    if(o==4){ memcpy(keep,a,n); memcpy(a,rgba,n); CVF_PASS(0) for(size_t i=0;i<n;i++) a[i]=(unsigned char)(keep[i]>a[i]?keep[i]-a[i]:0); }
#undef CVF_PASS
    if(o==5) for(size_t i=0;i<n;i++) a[i]=(unsigned char)(rgba[i]>a[i]?rgba[i]-a[i]:0);
    if(o==6) for(size_t i=0;i<n;i++) a[i]=(unsigned char)(a[i]>rgba[i]?a[i]-rgba[i]:0);
    free(b); free(keep); free(buf); if(halt){ free(a); return 1; }
    *out=a; return 0;
}

int moc_host_cv_canny(const unsigned char *rgba, int w, int h, double lo, double hi, int aperture, unsigned char **out){
    if(CVF_BAD(rgba,w,h) || !out || !isfinite(lo) || !isfinite(hi)) return 1;
    unsigned char *g=cvf_gray_plane(rgba,w,h), *e=(unsigned char*)malloc((size_t)w*(size_t)h);
    int rc=!g || !e || shp_canny(g,w,h,lo,hi,aperture,cvf_stop,e); free(g);
    if(rc){ free(e); return 1; }
    return cvf_expand(e,w,h,out);
}

int moc_host_cv_min_max_loc(const unsigned char *rgba, int w, int h, double *minv, int *minx, int *miny, double *maxv, int *maxx, int *maxy){
    if(CVF_BAD(rgba,w,h)) return 1;
    size_t n=(size_t)w*(size_t)h, a=0, b=0; int lo=256, hi=-1;
    for(size_t i=0;i<n;i++){ int v=cvf_gray(rgba+4*i); if(v<lo){ lo=v; a=i; } if(v>hi){ hi=v; b=i; } }
    if(minv) *minv=lo;
    if(maxv) *maxv=hi;
    if(minx) *minx=(int)(a%(size_t)w);
    if(miny) *miny=(int)(a/(size_t)w);
    if(maxx) *maxx=(int)(b%(size_t)w);
    if(maxy) *maxy=(int)(b/(size_t)w);
    return 0;
}

/* Tương quan chéo của 3 kênh màu, cộng lại: out[(ih-th+1)*(iw-tw+1)]. Mẫu nhỏ tính thẳng, mẫu lớn dùng FFT theo khối. */
static int cvf_correlate(const unsigned char *img, int iw, int ih, const unsigned char *tpl, int tw, int th, double *out){
    int ow=iw-tw+1, oh=ih-th+1;
    if((double)tw*th<=144 || (double)ow*oh*tw*th<4e7){
        unsigned char *t=(unsigned char*)malloc((size_t)tw*(size_t)th*3u), *s=(unsigned char*)malloc((size_t)iw*(size_t)ih*3u); if(!t || !s){ free(t); free(s); return 1; }
        for(size_t i=0;i<(size_t)tw*(size_t)th;i++) memcpy(t+3*i,tpl+4*i,3);
        for(size_t i=0;i<(size_t)iw*(size_t)ih;i++) memcpy(s+3*i,img+4*i,3);
        for(int y=0;y<oh;y++) for(int x=0;x<ow;x++){
            uint64_t sum=0; if(!x && cvf_stop()){ free(t); free(s); return 1; }
            for(int j=0;j<th;j++){ const unsigned char *a=s+3*((size_t)(y+j)*(size_t)iw+(size_t)x), *b=t+3*(size_t)j*(size_t)tw; uint32_t q=0; int m=3*tw, i=0;
                while(i<m){ int e=i+60000<m?i+60000:m; q=0; for(;i<e;i++) q+=(uint32_t)a[i]*b[i]; sum+=q; } }
            out[(size_t)y*(size_t)ow+(size_t)x]=(double)sum;
        }
        free(t); free(s); return 0;
    }
    int fw=256, fh=256; while(fw<2*tw && fw<iw) fw*=2; while(fh<2*th && fh<ih) fh*=2; while(fw<tw) fw*=2; while(fh<th) fh*=2;
    size_t fn=(size_t)fw*(size_t)fh; double *f=(double*)malloc(sizeof(double)*(fn*2*4+16*(size_t)fh+(size_t)fw+(size_t)fh)); if(!f) return 1;
    double *a=f+4*fn, *acc=a+2*fn, *col=acc+2*fn, *wx=col+16*(size_t)fh, *wy=wx+fw; shp_twiddle(wx,fw); shp_twiddle(wy,fh);
    /* Kênh 0 và 1 đi chung một biến đổi phức: phần thực của tương quan (a+bi) với (c+di) đúng bằng a*c + b*d. */
    memset(f,0,sizeof(double)*fn*4);
    for(int y=0;y<th;y++) for(int x=0;x<tw;x++){ const unsigned char *p=tpl+4*((size_t)y*(size_t)tw+(size_t)x); size_t k=2*((size_t)y*(size_t)fw+(size_t)x); f[k]=p[0]; f[k+1]=p[1]; f[2*fn+k]=p[2]; }
    shp_fft2(f,fw,fh,wx,wy,th,-1,col); shp_fft2(f+2*fn,fw,fh,wx,wy,th,-1,col);
    int bw=fw-tw+1, bh=fh-th+1, rc=0;                                        /* số vị trí hợp lệ của mỗi khối */
    for(int oy=0;oy<oh && !rc;oy+=bh) for(int ox=0;ox<ow;ox+=bw){
        if(cvf_stop()){ rc=1; break; }
        int rows=ih-oy<fh?ih-oy:fh, cols=iw-ox<fw?iw-ox:fw, need=oh-oy<bh?oh-oy:bh; memset(acc,0,sizeof(double)*fn*2);
        for(int c=0;c<2;c++){
            memset(a,0,sizeof(double)*fn*2);
            for(int y=0;y<rows;y++){ const unsigned char *p=img+4*((size_t)(oy+y)*(size_t)iw+(size_t)ox); double *d=a+2*(size_t)y*(size_t)fw; for(int x=0;x<cols;x++,p+=4){ if(c) d[2*x]=p[2]; else { d[2*x]=p[0]; d[2*x+1]=p[1]; } } }
            shp_fft2(a,fw,fh,wx,wy,rows,-1,col); const double *t=f+2*fn*(size_t)c;
            for(size_t i=0;i<fn;i++){ acc[2*i]+=a[2*i]*t[2*i]+a[2*i+1]*t[2*i+1]; acc[2*i+1]+=a[2*i+1]*t[2*i]-a[2*i]*t[2*i+1]; }
        }
        shp_fft2(acc,fw,fh,wx,wy,need,1,col);
        for(int y=0;y<need;y++) for(int x=0;x<bw && ox+x<ow;x++) out[(size_t)(oy+y)*(size_t)ow+(size_t)(ox+x)]=rint(acc[2*((size_t)y*(size_t)fw+(size_t)x)]/(double)fn);   /* tổng các tích số nguyên */
    }
    free(f); return rc;
}
int moc_host_cv_match_template(const unsigned char *img, int iw, int ih, const unsigned char *tpl, int tw, int th, const char *method, double *score, int *bx, int *by){
    static const char *const M[]={"sqdiff","sqdiff_normed","ccorr","ccorr_normed","ccoeff","ccoeff_normed"}; int m=-1;
    if(CVF_BAD(img,iw,ih) || CVF_BAD(tpl,tw,th) || tw>iw || th>ih) return 1;
    if(!method) method="ccoeff_normed";
    for(int i=0;i<6;i++) if(!strcmp(method,M[i])) m=i;
    if(m<0) return 1;
    int ow=iw-tw+1, oh=ih-th+1, lowest=m<2, normed=m&1; double area=(double)tw*th, ts[3]={0,0,0}, tq=0;
    double *cc=(double*)malloc(sizeof(double)*(size_t)ow*(size_t)oh); uint32_t *cs=(uint32_t*)calloc((size_t)iw*4u,sizeof(uint32_t)); uint64_t *cq=(uint64_t*)calloc((size_t)iw,sizeof(uint64_t));
    if(!cc || !cs || !cq || cvf_correlate(img,iw,ih,tpl,tw,th,cc)){ free(cc); free(cs); free(cq); return 1; }
    for(size_t i=0;i<(size_t)tw*(size_t)th;i++) for(int c=0;c<3;c++){ double v=tpl[4*i+(size_t)c]; ts[c]+=v; tq+=v*v; }
    double tv=tq; for(int c=0;c<3;c++) tv-=ts[c]*ts[c]/area;
    double tnorm=sqrt(fmax(m>=4?tv:tq,0)), best=0; int flat=m==5 && tv<2.220446049250313e-16*area, have=0;
    for(int y=0;y<ih;y++){                                                   /* tổng theo cột trượt xuống, tổng cửa sổ trượt ngang */
        const unsigned char *add=img+4*(size_t)y*(size_t)iw, *sub=y>=th?img+4*(size_t)(y-th)*(size_t)iw:NULL;
        for(int x=0;x<iw;x++) for(int c=0;c<3;c++){ uint32_t v=add[4*x+c]; cs[4*x+c]+=v; cq[x]+=v*v; if(sub){ v=sub[4*x+c]; cs[4*x+c]-=v; cq[x]-=v*v; } }
        if(y<th-1) continue;
        uint64_t s[3]={0,0,0}, q=0; int oy=y-th+1;
        for(int x=0;x<iw;x++){
            for(int c=0;c<3;c++) s[c]+=cs[4*x+c];
            q+=cq[x];
            if(x>=tw){ for(int c=0;c<3;c++) s[c]-=cs[4*(x-tw)+c]; q-=cq[x-tw]; }
            if(x<tw-1) continue;
            int ox=x-tw+1; double num=cc[(size_t)oy*(size_t)ow+(size_t)ox], win=(double)q, mean=0;
            if(m>=4) for(int c=0;c<3;c++){ num-=(double)s[c]*ts[c]/area; mean+=(double)s[c]*(double)s[c]/area; }
            if(m<2) num=fmax(win-2*num+tq,0);
            if(normed){
                double d=fmax(m==5?win-mean:win,0), t=(m==5 && d<=fmin(0.5,10*1.1920929e-07*win)?0:sqrt(d))*tnorm;
                if(fabs(num)<t) num/=t; else if(fabs(num)<t*1.125) num=num>0?1:-1; else num=m!=1?0:1;
            }
            if(flat) num=1;
            if(!have || (lowest?num<best:num>best)){ have=1; best=num; if(bx) *bx=ox; if(by) *by=oy; }
        }
    }
    free(cc); free(cs); free(cq);
    if(score) *score=best;
    return 0;
}

int moc_host_cv_find_contours(const unsigned char *rgba, int w, int h, const char *mode, const char *method, int **out, int *count){
    if(CVF_BAD(rgba,w,h) || !out || !count) return 1;
    if(!mode) mode="external";
    if(!method) method="simple";
    int ext=!strcmp(mode,"external"), simple=!strcmp(method,"simple");
    if((!ext && strcmp(mode,"list") && strcmp(mode,"tree") && strcmp(mode,"ccomp")) || (!simple && strcmp(method,"none"))) return 1;
    unsigned char *g=cvf_gray_plane(rgba,w,h); if(!g) return 1;
    ShpList l; int rc=shp_borders(g,w,h,ext,simple,cvf_stop,&l); free(g); if(rc) return 1;
    size_t total=1; for(int i=0;i<l.n;i++) total+=1+2*(size_t)l.v[i].n;
    int *r=total<0x7fffffff?(int*)malloc(sizeof(int)*total):NULL; if(!r){ shp_free(&l); return 1; }
    size_t k=0; r[k++]=l.n; for(int i=l.n-1;i>=0;i--){ r[k++]=l.v[i].n; memcpy(r+k,l.v[i].xy,sizeof(int)*2*(size_t)l.v[i].n); k+=2*(size_t)l.v[i].n; }   /* thứ tự như OpenCV: gặp sau ra trước */
    shp_free(&l); *out=r; *count=(int)total; return 0;
}
