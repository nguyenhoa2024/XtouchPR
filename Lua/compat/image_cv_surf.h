/* SURF (modules/xfeatures2d/src/surf.cpp of opencv_contrib 3.4.20, BSD-3-Clause; first written for OpenCV by Liu Liu, changed by Ian Mahon), part of image_cv_feat2.c; with the pieces of imgproc and
   core it stands on: integral, getGaussianKernel, the array form of fastAtan2 (image_cv_sift.h), resize INTER_AREA of bytes (shrinking: image_cv_brisk.h; enlarging: here) and the closed 3 x 3 solver.
   PATENT NOTE: the method is described in US 8,165,401; upstream keeps it in the "nonfree" part for that reason. The licence of the code does not cover the patent. The owner of this project decided on
   2026-12-26 to include it (third_party/opencv-xfeatures2d/README.provenance.md). This file and the line of F.surf in image_cv_feat2.lua are all there is to take out.
   Numbers: as the library built by clang for arm64 (fmaf where that build fuses; everything else unfused). The library keeps all layers of all octaves; here three layers are kept at a time, and the
   trace is computed where it is needed: the same numbers with 12 bytes for each pixel instead of 53. */
typedef struct { double hessian; int octaves, layers, extended, upright; } SurfOptions;
typedef struct { int p0, p1, p2, p3; float w; } SurfHF;
typedef struct { SurfHF dx[3], dy[3], dxy[4]; } SurfLayer;
enum { SURF_RADIUS=6, SURF_PATCH=20, SURF_ORI_MAX=(2*SURF_RADIUS+1)*(2*SURF_RADIUS+1) };

/* sums of the picture (of 0 and 1 for a mask): (w + 1) x (h + 1) */
static int *surf_integral(Pool *P, const uchar *img, int w, int h, int mask){
    size_t W=(size_t)w+1; int *sum=(int*)pool_get(P,sizeof(int)*W*((size_t)h+1));
    for(int y=0;y<h;y++){ const uchar *s=img+(size_t)y*(size_t)w; const int *up=sum+(size_t)y*W+1; int *d=sum+((size_t)y+1)*W+1; unsigned a=0; for(int x=0;x<w;x++){ a+=mask?(unsigned)(s[x]!=0):s[x]; d[x]=(int)((unsigned)up[x]+a); } }
    return sum;
}
static inline float surf_haar(const int *o, const SurfHF *f, int n){ double d=0; for(int k=0;k<n;k++){ float t=(float)(o[f[k].p0]+o[f[k].p3]-o[f[k].p1]-o[f[k].p2])*f[k].w; d+=(double)t; } return (float)d; }
/* four samples `step` apart */
V4_INLINE I4 surf_sums(const int *p, int step){ I4 v; if(step==1) memcpy(&v,p,16); else { I4 z={p[0],p[step],p[2*step],p[3*step]}; v=z; } return v; }
V4_INLINE V4 surf_haar4(const int *o, int step, const SurfHF *f, int n){
    D2 lo={0,0}, hi={0,0}, a, b; for(int k=0;k<n;k++){ V4 t=__builtin_convertvector(surf_sums(o+f[k].p0,step)+surf_sums(o+f[k].p3,step)-surf_sums(o+f[k].p1,step)-surf_sums(o+f[k].p2,step),V4)*v4_all(f[k].w); v4_widen(t,&a,&b); lo+=a; hi+=b; }
    return v4_narrow(lo,hi);
}
static void surf_pattern(const int src[][5], SurfHF *dst, int n, int from, int to, int step){
    float ratio=(float)to/(float)from;
    for(int k=0;k<n;k++){ int x1=cv_roundf(ratio*(float)src[k][0]), y1=cv_roundf(ratio*(float)src[k][1]), x2=cv_roundf(ratio*(float)src[k][2]), y2=cv_roundf(ratio*(float)src[k][3]);
        dst[k].p0=y1*step+x1; dst[k].p1=y2*step+x1; dst[k].p2=y1*step+x2; dst[k].p3=y2*step+x2; dst[k].w=(float)src[k][4]/((float)(x2-x1)*(float)(y2-y1)); }
}

/* ---------- calcLayerDetAndTrace: the determinant of the Hessian at every sample of one layer; samples whose wavelet leaves the picture stay 0 ---------- */
static void surf_layer(Pool *P, const int *sum, int w, int h, int size, int step, float *det, SurfLayer *q){
    static const int X[3][5]={{0,2,3,7,1},{3,2,6,7,-2},{6,2,9,7,1}}, Y[3][5]={{2,0,7,3,1},{2,3,7,6,-2},{2,6,7,9,1}}, XY[4][5]={{1,1,4,4,1},{5,1,8,4,-1},{1,5,4,8,-1},{5,5,8,8,1}};
    int lw=w/step, lh=h/step; memset(det,0,sizeof(float)*(size_t)lw*(size_t)lh);
    if(size>h || size>w) return;
    surf_pattern(X,q->dx,3,9,size,w+1); surf_pattern(Y,q->dy,3,9,size,w+1); surf_pattern(XY,q->dxy,4,9,size,w+1);
    int ni=1+(h-size)/step, nj=1+(w-size)/step, margin=(size/2)/step;
    for(int i=0;i<ni && i+margin<lh;i++){
        const int *s=sum+(size_t)i*(size_t)step*((size_t)w+1); float *d=det+(size_t)(i+margin)*(size_t)lw+margin;
        if(!(i&31)) check_stop(P);
        int j=0, end=nj<lw-margin?nj:lw-margin; const V4 k=v4_all(0.81f);
        for(;j+4<=end;j+=4,s+=4*(ptrdiff_t)step){ V4 dx=surf_haar4(s,step,q->dx,3), dy=surf_haar4(s,step,q->dy,3), dxy=surf_haar4(s,step,q->dxy,4); v4_store(d+j,v4_fma(dx,dy,-(k*dxy*dxy))); }
        for(;j<end;j++,s+=step){ float dx=surf_haar(s,q->dx,3), dy=surf_haar(s,q->dy,3), dxy=surf_haar(s,q->dxy,4); d[j]=fmaf(dx,dy,-(0.81f*dxy*dxy)); }
    }
}
/* interpolateKeypoint: the maximum between the samples and layers; 0 when there is none within one step */
static int surf_interpolate(float N[3][9], int step, int ds, KP *k){
    float b0=-(N[1][5]-N[1][3])/2, b1=-(N[1][7]-N[1][1])/2, b2=-(N[2][4]-N[0][4])/2;
    float xx=N[1][3]-2*N[1][4]+N[1][5], xy=(N[1][8]-N[1][6]-N[1][2]+N[1][0])/4, xs=(N[2][5]-N[2][3]-N[0][5]+N[0][3])/4, yy=N[1][1]-2*N[1][4]+N[1][7], ys=(N[2][7]-N[2][1]-N[0][7]+N[0][1])/4, ss=N[0][4]-2*N[1][4]+N[2][4];
    float x0=0, x1=0, x2=0, d=sift_three(xx,sift_cross(yy,ss,ys,ys),xy,sift_cross(xy,ss,xs,ys),xs,sift_cross(xy,ys,xs,yy));
    if(d!=0){ d=1/d;
        x0=d*sift_three(b0,sift_cross(yy,ss,ys,ys),xy,sift_cross(b1,ss,ys,b2),xs,sift_cross(b1,ys,yy,b2));
        x1=d*sift_three(xx,sift_cross(b1,ss,ys,b2),b0,sift_cross(xy,ss,ys,xs),xs,sift_cross(xy,b2,b1,xs));
        x2=d*sift_three(xx,sift_cross(yy,b2,b1,ys),xy,sift_cross(xy,b2,b1,xs),b0,sift_cross(xy,ys,yy,xs)); }
    if(!((x0!=0 || x1!=0 || x2!=0) && fabsf(x0)<=1 && fabsf(x1)<=1 && fabsf(x2)<=1)) return 0;
    k->x=fmaf(x0,(float)step,k->x); k->y=fmaf(x1,(float)step,k->y); k->size=(float)cv_roundf(fmaf(x2,(float)ds,k->size)); return 1;
}
/* findMaximaInLayer: det[0 ... 2] the layer below, the layer itself (size, wavelets q) and the one above (size `above`) */
static void surf_maxima(Pool *P, const int *sum, const int *msum, int w, int h, float *const det[3], const SurfLayer *q, int below, int size, int above, int step, int octave, float least, KPV *out){
    static const int M[1][5]={{0,0,9,9,1}}; SurfHF mask; int lw=w/step, lh=h/step, margin=(above/2)/step+1; if(msum) surf_pattern(M,&mask,1,9,size,w+1);
    for(int i=margin;i<lh-margin;i++){ if(!(i&31)) check_stop(P);
        for(int j=margin;j<lw-margin;j++){
            size_t at=(size_t)i*(size_t)lw+(size_t)j; float v=det[1][at], N[3][9]; int top=1;
            if(!(v>least)) continue;
            size_t o=(size_t)(step*(i-(size/2)/step))*((size_t)w+1)+(size_t)(step*(j-(size/2)/step));
            for(int a=0;a<3;a++) for(int b=0;b<3;b++) memcpy(&N[a][b*3],det[a]+at+(ptrdiff_t)(b-1)*lw-1,3*sizeof(float));
            if(msum && surf_haar(msum+o,&mask,1)<0.5) continue;
            for(int a=0;a<3 && top;a++) for(int b=0;b<9;b++) if((a!=1 || b!=4) && !(v>N[a][b])){ top=0; break; }
            if(!top) continue;
            float trace=surf_haar(sum+o,q->dx,3)+surf_haar(sum+o,q->dy,3); KP k;
            k.x=(float)(step*(j-(size/2)/step))+(float)(size-1)*0.5f; k.y=(float)(step*(i-(size/2)/step))+(float)(size-1)*0.5f; k.size=(float)size; k.angle=-1; k.response=v; k.octave=octave; k.class_id=(trace>0)-(trace<0);
            if(surf_interpolate(N,step,size-below,&k)) kp_add(P,out,&k,1);
        } }
}
/* KeypointGreater */
static int surf_order(const void *pa, const void *pb){
    const KP *a=(const KP*)pa, *b=(const KP*)pb;
    if(a->response!=b->response) return a->response>b->response?-1:1;
    if(a->size!=b->size) return a->size>b->size?-1:1;
    if(a->octave!=b->octave) return a->octave>b->octave?-1:1;
    if(a->y!=b->y) return a->y>b->y?-1:1;
    return a->x<b->x?-1:a->x>b->x;
}
static void surf_detect(Pool *P, const int *sum, const int *msum, int w, int h, const SurfOptions *o, KPV *out){
    int least=w<h?w:h;
    for(int oct=0;oct<o->octaves && oct<27 && (15<<oct)<=least;oct++){                          /* where a layer does not fit into the picture, neither it nor the layer below it has a maximum */
        int step=1<<oct; float *buf=(float*)pool_get(P,sizeof(float)*3*(size_t)(w/step)*(size_t)(h/step)), *det[3]; SurfLayer q[3]; for(int i=0;i<3;i++) det[i]=buf+(size_t)i*(size_t)(w/step)*(size_t)(h/step);
        for(int l=0;l-1<=o->layers;l++){
            long long s=(9+6LL*l)<<oct; int size=(int)s; if(s>least) break;
            surf_layer(P,sum,w,h,size,step,det[l%3],&q[l%3]); if(l<2) continue;
            float *const three[3]={det[(l-2)%3],det[(l-1)%3],det[l%3]}; surf_maxima(P,sum,msum,w,h,three,&q[(l-1)%3],size-(12<<oct),size-(6<<oct),size,step,oct,(float)o->hessian,out);
        }
        pool_drop(P,buf);
    }
    if(out->n>1) qsort(out->v,(size_t)out->n,sizeof(KP),surf_order);
}

/* ---------- SURFInvoker: the direction of a keypoint and its descriptor ---------- */
/* getGaussianKernel(n, sigma, CV_32F), n even too (then the two middle numbers count as distance 0: the library's own remark calls the request of 20 numbers incorrect, but SURF makes it) */
static void surf_kernel(int n, double sigma, float *k){
    int n2=(n-1)/2; double v[SURF_PATCH], scale=-0.125/(sigma*sigma), sum=0; for(int i=0,x=1-n;i<n2;i++,x+=2){ v[i]=sift_exp64((double)(x*x)*scale); sum+=v[i]; }
    sum*=2; sum+=1; if(!(n&1)) sum+=1;
    double mul=1.0/sum; for(int i=0;i<n2;i++) k[i]=k[n-1-i]=(float)(v[i]*mul);
    k[n2]=(float)mul; if(!(n&1)) k[n2+1]=k[n2];
}
/* resize(n x n bytes, 21 x 21, INTER_AREA) */
static void surf_patch(Pool *P, const uchar *win, int n, uchar *out){
    enum { D=SURF_PATCH+1 };
    if(n==D){ memcpy(out,win,D*D); return; }
    if(n>D){ resize_area(P,win,n,n,out,D,D); return; }
    int ofs[D], a[D][2], fit=D, row[2][D]; double inv=(double)D/n, scale=1./inv;       /* enlarging: two neighbours, weights with 11 fractional bits */
    for(int d=0;d<D;d++){ int s=cv_floor(d*scale); float f=(float)((d+1)-(s+1)*inv); f=f<=0?0.f:f-(float)(int)floorf(f); ofs[d]=s; a[d][1]=cv_roundf(f*2048); a[d][0]=cv_roundf((1.f-f)*2048); if(s+1>=n && d<fit) fit=d; }
    for(int y=0;y<D;y++){
        for(int r=0;r<2;r++){ int sy=ofs[y]+r; if(sy>n-1) sy=n-1; const uchar *s=win+sy*n; for(int x=0;x<D;x++){ int sx=ofs[x]<n?ofs[x]:n-1; row[r][x]=x<fit?s[sx]*a[x][0]+s[sx+1]*a[x][1]:s[sx]*2048; } }
        for(int x=0;x<D;x++) out[y*D+x]=(uchar)((((a[y][0]*(row[0][x]>>4))>>16)+((a[y][1]*(row[1][x]>>4))>>16)+2)>>2);
    }
}
/* n places inside the picture: between four pixels each, the fused operations in the order of the scalar line in surf_point. room: 3 * n numbers */
static void surf_inside(const uchar *img, int w, const double *px, const double *py, int n, uchar *d, float *room){
    float *A=room, *B=A+n; uint32_t *Q=(uint32_t*)(void*)(B+n); const V4 one={1.f,1.f,1.f,1.f}; int j=0;
    for(int i=0;i<n;i++){ int ix=(int)px[i], iy=(int)py[i]; const uchar *q=img+(size_t)iy*(size_t)w+ix; uint16_t t, u; memcpy(&t,q,2); memcpy(&u,q+w,2); Q[i]=(uint32_t)t|(uint32_t)u<<16; A[i]=(float)(px[i]-ix); B[i]=(float)(py[i]-iy); }
#define SURF_BYTE(s) __builtin_convertvector((I4)(v>>(s)&255u),V4)
    for(;j+4<=n;j+=4){ U4 v; memcpy(&v,Q+j,16); V4 a=v4_load(A+j), b=v4_load(B+j), c=one-a, e=one-b;
        I4 r=v4_round(v4_fma(SURF_BYTE(24)*a,b,v4_fma(SURF_BYTE(16)*c,b,v4_fma(SURF_BYTE(0)*c,e,SURF_BYTE(8)*a*e)))); int z[4]; memcpy(z,&r,16); for(int i=0;i<4;i++) d[j+i]=(uchar)z[i]; }
#undef SURF_BYTE
    for(;j<n;j++){ uint32_t v=Q[j]; float a=A[j], b=B[j]; d[j]=(uchar)cv_roundf(fmaf((float)(v>>24)*a,b,fmaf((float)(v>>16&255)*(1.f-a),b,fmaf((float)(v&255)*(1.f-a),1.f-b,(float)(v>>8&255)*a*(1.f-b))))); }
}
typedef struct { int n; float dx[SURF_ORI_MAX], dy[SURF_ORI_MAX], w[SURF_ORI_MAX], patch[SURF_PATCH*SURF_PATCH]; } SurfTables;
static void surf_tables(SurfTables *t){
    float g[2*SURF_RADIUS+1], d[SURF_PATCH]; const int R=SURF_RADIUS; surf_kernel(2*R+1,2.5,g); surf_kernel(SURF_PATCH,(double)3.3f,d); t->n=0;
    for(int i=-R;i<=R;i++) for(int j=-R;j<=R;j++) if(i*i+j*j<=R*R){ t->dx[t->n]=(float)i; t->dy[t->n]=(float)j; t->w[t->n++]=g[i+R]*g[j+R]; }
    for(int i=0;i<SURF_PATCH;i++) for(int j=0;j<SURF_PATCH;j++) t->patch[i*SURF_PATCH+j]=d[i]*d[j];
}
/* one keypoint; 0: it goes (too large, or nothing around it inside the picture). vec: NULL, or its 64 / 128 numbers */
static int surf_point(Pool *P, const SurfTables *t, const uchar *img, const int *sum, int w, int h, const SurfOptions *o, KP *k, float *vec){
    static const int GX[2][5]={{0,0,2,4,-1},{2,0,4,4,1}}, GY[2][5]={{0,0,4,2,1},{0,2,4,4,-1}};
    float s=k->size*1.2f/9.0f, dir=360.f-90.f; int grad=2*sift_round(2*s);
    if(h+1<grad || w+1<grad) return 0;
    if(!o->upright){
        float X[SURF_ORI_MAX], Y[SURF_ORI_MAX], A[SURF_ORI_MAX], bestx=0, besty=0, best=0, half=(float)(grad-1)/2; int n=0, R[SURF_ORI_MAX];
        if(grad>0){                                                           /* smaller: only keypoints of the script (size below 1.875); the library divides by zero there and ends with angle 0 */
            SurfHF gx[2], gy[2]; surf_pattern(GX,gx,2,4,grad,w+1); surf_pattern(GY,gy,2,4,grad,w+1);
            for(int q=0;q<t->n;q++){ int x=sift_round(fmaf(t->dx[q],s,k->x)-half), y=sift_round(fmaf(t->dy[q],s,k->y)-half); if(y<0 || y>=h+1-grad || x<0 || x>=w+1-grad) continue;
                const int *p=sum+(size_t)y*((size_t)w+1)+x; X[n]=surf_haar(p,gx,2)*t->w[q]; Y[n]=surf_haar(p,gy,2)*t->w[q]; n++; }
            if(!n) return 0;
            sift_atan(Y,X,A,n); for(int j=0;j<n;j++) R[j]=cv_roundf(A[j]);
            float SX[72]={0}, SY[72]={0};                                    /* for each of the 72 directions the sum over the samples less than 30 degrees away, in the order of the samples */
            for(int j=0;j<n;j++){ const int r=R[j]; const float x=X[j], y=Y[j];
#define SURF_ADD(from, to) for(int i=(from);i<=(to);i++){ SX[i]+=x; SY[i]+=y; }
                SURF_ADD(r>29?(r-25)/5:0,r+29>355?71:(r+29)/5)
                if(r>330) SURF_ADD(0,(r-331)/5)
                if(r<25) SURF_ADD((r+335)/5,71)
#undef SURF_ADD
            }
            for(int i=0;i<72;i++){ float sx=SX[i], sy=SY[i], m=fmaf(sx,sx,sy*sy); if(m>best){ best=m; bestx=sx; besty=sy; } }
        } else { int any=0; for(int q=0;q<t->n && !any;q++){ int x=sift_round(fmaf(t->dx[q],s,k->x)-half), y=sift_round(fmaf(t->dy[q],s,k->y)-half); any=y>=0 && y<h+1-grad && x>=0 && x<w+1-grad; } if(!any) return 0; }
        dir=fast_atan2(-besty,bestx);
    }
    k->angle=dir; if(!vec) return 1;
    float side=(SURF_PATCH+1)*s; int n=side>=1.f?(int)side:0; if(n<=0) OPENCV_SAYS(P,"imgproc/src/resize.cpp",4052,"!ssize.empty()","resize");
    uchar *win=(uchar*)pool_raw(P,(size_t)n*(size_t)n), patch[SURF_PATCH+1][SURF_PATCH+1]; float off=-(float)(n-1)/2;
    if(!o->upright){
        double *place=(double*)pool_raw(P,sizeof(double)*2*(size_t)n), *PX=place, *PY=place+n; float *room=(float*)pool_raw(P,sizeof(float)*3*(size_t)n); const double right=w-1, low=h-1;
        dir*=(float)(3.1415926535897932384626433832795/180); float sn=-sinf(dir), cs=cosf(dir), sx=fmaf(off,sn,fmaf(off,cs,k->x)), sy=fmaf(off,cs,fmaf(-off,sn,k->y));
        for(int i=0;i<n;i++,sx+=sn,sy+=cs){ double px=sx, py=sy; uchar *d=win+(size_t)i*(size_t)n;
            for(int j=0;j<n;j++,px+=(double)cs,py-=(double)sn){ PX[j]=px; PY[j]=py; }
#define SURF_IN(j) (PX[j]>=0 && PX[j]<right && PY[j]>=0 && PY[j]<low)
            int from=0, to=n; while(from<n && !SURF_IN(from)) from++;
            while(to>from && !SURF_IN(to-1)) to--;                            /* on a line: what lies between two places inside is inside */
            surf_inside(img,w,PX+from,PY+from,to-from,d+from,room);
            for(int j=0;j<n;j++){ if(j==from) j=to; if(j>=n) break; px=PX[j]; py=PY[j]; double cx=px>0?px:0, cy=py>0?py:0; int x=cx>w-1?w-1:cv_round(cx), y=cy>h-1?h-1:cv_round(cy); d[j]=img[(size_t)y*(size_t)w+(size_t)x]; } }
#undef SURF_IN
        pool_drop(P,room); pool_drop(P,place);
    } else {
        int x0=sift_round(k->x+off), y0=sift_round(k->y-off);
        for(int i=0;i<n;i++) for(int j=0;j<n;j++){ int x=x0+i, y=y0-j; x=x<0?0:x>w-1?w-1:x; y=y<0?0:y>h-1?h-1:y; win[(size_t)i*(size_t)n+(size_t)j]=img[(size_t)y*(size_t)w+(size_t)x]; }
    }
    surf_patch(P,win,n,&patch[0][0]); pool_drop(P,win);
    int step=o->extended?8:4; double mag=0; float *v=vec; memset(vec,0,sizeof(float)*16*(size_t)step);
    for(int i=0;i<4;i++) for(int j=0;j<4;j++,v+=step){
        for(int y=i*5;y<i*5+5;y++) for(int x=j*5;x<j*5+5;x++){
            float dw=t->patch[y*SURF_PATCH+x], tx=(float)(patch[y][x+1]-patch[y][x]+patch[y+1][x+1]-patch[y+1][x])*dw, ty=(float)(patch[y+1][x]-patch[y][x]+patch[y+1][x+1]-patch[y][x+1])*dw;
            if(!o->extended){ v[0]+=tx; v[1]+=ty; v[2]+=fabsf(tx); v[3]+=fabsf(ty); continue; }
            int a=ty>=0?0:2, b=tx>=0?4:6; v[a]+=tx; v[a+1]+=fabsf(tx); v[b]+=ty; v[b+1]+=fabsf(ty); }
        for(int q=0;q<step;q++){ float m=v[q]*v[q]; mag+=(double)m; }
    }
    float scale=(float)(1./(sqrt(mag)+(double)FLT_EPSILON)); for(int q=0;q<16*step;q++) vec[q]*=scale;
    return 1;
}
/* SURF_Impl::detectAndCompute. given: the keypoints are the script's (compute). desc: NULL, or where the descriptors go. -> how many keypoints there were before those that cannot be described went */
static int surf_run(Pool *P, const uchar *img, int w, int h, const uchar *mask, KPV *k, int given, float **desc, const SurfOptions *o){
#define SURF_SAYS(line, what) OPENCV_SAYS(P,"xfeatures2d/src/surf.cpp",line,what,"detectAndCompute")
    if(!(o->hessian>=0)) SURF_SAYS(932,"hessianThreshold >= 0");
    if(o->octaves<=0) SURF_SAYS(933,"nOctaves > 0");
    if(o->layers<=0) SURF_SAYS(934,"nOctaveLayers > 0");
#undef SURF_SAYS
    int *sum=surf_integral(P,img,w,h,0);
    if(!given){
        int *msum=mask?surf_integral(P,mask,w,h,1):NULL; k->n=0; surf_detect(P,sum,msum,w,h,o,k); if(msum) pool_drop(P,msum);
        if(mask){ int j=0; for(int i=0;i<k->n;i++){ int x=cv_roundf(k->v[i].x), y=cv_roundf(k->v[i].y); if(x>=0 && y>=0 && x<w && y<h && mask[(size_t)y*(size_t)w+(size_t)x]) k->v[j++]=k->v[i]; } k->n=j; }
    }
    int found=k->n, width=o->extended?128:64, j=0; if(!found) return 0;
    float *out=desc?(float*)pool_get(P,sizeof(float)*(size_t)width*(size_t)found):NULL; SurfTables *t=(SurfTables*)pool_get(P,sizeof *t); surf_tables(t);
    for(int i=0;i<found;i++){ if(!(i&15)) check_stop(P);
        if(!surf_point(P,t,img,sum,w,h,o,k->v+i,out?out+(size_t)j*(size_t)width:NULL) || !(k->v[i].size>0)) continue;
        if(i>j) k->v[j]=k->v[i];
        j++; }
    k->n=j; if(desc) *desc=out; return found;
}
/* (gray, mask | nil, keypoints | nil, descriptors wanted, hessian_threshold, octaves, octave_layers, extended, upright) -> keypoints, bytes of the descriptors (64 or 128 single precision numbers for
   each keypoint) | nil, number of keypoints before those that cannot be described were dropped */
static int f_surf(lua_State *L){
    int w, h, mw=0, mh=0, found=0; const uchar *img=gray_arg(L,1,&w,&h,0), *mask=gray_arg(L,2,&mw,&mh,1); int given=!lua_isnoneornil(L,3), want=lua_toboolean(L,4);
    SurfOptions o; o.hessian=luaL_checknumber(L,5); o.octaves=(int)luaL_checkinteger(L,6); o.layers=(int)luaL_checkinteger(L,7); o.extended=lua_toboolean(L,8); o.upright=lua_toboolean(L,9);
    if(mask && (mw!=w || mh!=h)) return luaL_argerror(L,2,"mask of another size");
    if(given) luaL_checktype(L,3,LUA_TTABLE);
    if(w>=(1<<30) || h>=(1<<30)) return luaL_argerror(L,1,"picture too large");
    Pool P; memset(&P,0,sizeof P); KPV k={0}; float *desc=NULL; int code=setjmp(P.out); if(code) return ended(L,&P,code);
    if(given) kp_read(L,3,&P,&k);
    if(w>0 && h>0) found=surf_run(&P,img,w,h,mask,&k,given,want?&desc:NULL,&o); else k.n=0;
    kp_write(L,&k); if(desc && k.n>0) lua_pushlstring(L,(const char*)desc,(size_t)k.n*(o.extended?128:64)*sizeof(float)); else lua_pushnil(L);
    lua_pushinteger(L,found); pool_free(&P); return 3;
}
