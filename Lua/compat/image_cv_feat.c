/* Natives of the groups calib3d, features2d and objdetect of image.cv (Lua side: image_cv_feat.lua). Own code after the algorithms OpenCV 3.4 publishes (calib3d: ptsetreg.cpp, fundam.cpp,
   levmarq.cpp; core: batch_distance.cpp), step by step in the same order, because the original answers with that library: the same points must give the same inliers, also where several
   models are equally good. That needs the same random numbers (cv::RNG), the same single precision errors and the same order of the samples. */
#include "compat.h"
#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "image_cv_v4.h"

extern int moc_img_stop(void);                                               /* the script was asked to stop */
/* The same after so many steps of work, for loops whose single turn can take long. */
static int toil(double *done, double steps){ if((*done+=steps)<1e7) return 0; *done=0; return moc_img_stop(); }

/* ---------- random numbers of cv::RNG, state (uint64)-1 ---------- */
typedef struct { uint64_t s; } Rng;
static unsigned rng_next(Rng *r){ r->s=(uint64_t)(uint32_t)r->s*4164903690u+(uint32_t)(r->s>>32); return (uint32_t)r->s; }
static int rng_uniform(Rng *r, int a, int b){ return a==b?a:(int)(rng_next(r)%(unsigned)(b-a))+a; }

/* ---------- small symmetric matrices ---------- */
/* Eigenvalues (largest first) and eigenvectors (rows of v) of a symmetric matrix; `a` is overwritten. Jacobi rotations about the largest element outside the diagonal, step for step as cv::eigen of 3.4.20
   takes them (core/src/lapack.cpp), because another order of the same rotations gives other last digits. */
static double hyp(double a, double b){ a=fabs(a); b=fabs(b); if(a>b){ b/=a; return a*sqrt(1+b*b); } if(b>0){ a/=b; return b*sqrt(1+a*a); } return 0; }
static int far_right(const double *a, int n, int k){ int m=k+1; double top=fabs(a[k*n+m]); for(int i=k+2;i<n;i++){ double z=fabs(a[k*n+i]); if(top<z){ top=z; m=i; } } return m; }
static int far_up(const double *a, int n, int k){ int m=0; double top=fabs(a[k]); for(int i=1;i<k;i++){ double z=fabs(a[i*n+k]); if(top<z){ top=z; m=i; } } return m; }
static void sym_eigen(double *a, int n, double *w, double *v){
    int right[9], up[9];
    for(int i=0;i<n;i++) for(int j=0;j<n;j++) v[i*n+j]=i==j;
    for(int k=0;k<n;k++){ w[k]=a[k*n+k]; if(k<n-1) right[k]=far_right(a,n,k); if(k>0) up[k]=far_up(a,n,k); }
    for(int turn=0;turn<n*n*30;turn++){
        int k=0; double top=fabs(a[right[0]]);
        for(int i=1;i<n-1;i++){ double z=fabs(a[i*n+right[i]]); if(top<z){ top=z; k=i; } }
        int l=right[k]; for(int i=1;i<n;i++){ double z=fabs(a[up[i]*n+i]); if(top<z){ top=z; k=up[i]; l=i; } }
        double p=a[k*n+l]; if(fabs(p)<=DBL_EPSILON) break;
        double y=(w[l]-w[k])*0.5, t=fabs(y)+hyp(p,y), s=hyp(p,t), c=t/s; s=p/s; t=(p/t)*p; if(y<0){ s=-s; t=-t; }
        a[k*n+l]=0; w[k]-=t; w[l]+=t;
#define TURN(P,Q) do { double a0=(P), b0=(Q); (P)=a0*c-b0*s; (Q)=a0*s+b0*c; } while(0)
        for(int i=0;i<k;i++) TURN(a[i*n+k],a[i*n+l]);
        for(int i=k+1;i<l;i++) TURN(a[k*n+i],a[i*n+l]);
        for(int i=l+1;i<n;i++) TURN(a[k*n+i],a[l*n+i]);
        for(int i=0;i<n;i++) TURN(v[k*n+i],v[l*n+i]);
#undef TURN
        if(k<n-1) right[k]=far_right(a,n,k); if(k>0) up[k]=far_up(a,n,k);
        if(l<n-1) right[l]=far_right(a,n,l); if(l>0) up[l]=far_up(a,n,l);
    }
    for(int i=0;i<n-1;i++){ int m=i; for(int j=i+1;j<n;j++) if(w[m]<w[j]) m=j; if(m!=i){ double t=w[i]; w[i]=w[m]; w[m]=t; for(int k=0;k<n;k++){ t=v[i*n+k]; v[i*n+k]=v[m*n+k]; v[m*n+k]=t; } } }
}
/* x = pinv(a) * b for symmetric a (cv::solve with DECOMP_EIG): eigenvalues not above 2 * DBL_EPSILON * their sum count as zero. With b = NULL: x = pinv(a), n x n. */
static void sym_solve(const double *a, const double *b, double *x, int n){
    double t[64], w[8], v[64], limit=0; memcpy(t,a,sizeof(double)*(size_t)(n*n)); sym_eigen(t,n,w,v);
    for(int i=0;i<n;i++) limit+=w[i]; limit*=DBL_EPSILON*2; memset(x,0,sizeof(double)*(size_t)(b?n:n*n));
    for(int i=0;i<n;i++){ if(fabs(w[i])<=limit) continue; const double *e=v+i*n, wi=1/w[i];
        if(b){ double s=0; for(int k=0;k<n;k++) s+=e[k]*b[k]; s*=wi; for(int k=0;k<n;k++) x[k]=x[k]+s*e[k]; }
        else for(int p=0;p<n;p++) for(int q=0;q<n;q++){ double z=e[q]*wi; x[p*n+q]=x[p*n+q]+e[p]*z; } }
}

/* ---------- models through pairs of points ---------- */
enum { HOMOGRAPHY, AFFINE, PARTIAL };                                        /* 3 x 3 through four pairs; 2 x 3 through three; rotation, one scale and a shift through two */
static const int NEEDS[3]={4,3,2};
/* -> number of models (0 or 1); M: 9 or 6 numbers */
static int kernel(int kind, const float *f, const float *t, int count, double *M){
    if(kind==AFFINE){
        double x1=f[0], y1=f[1], x2=f[2], y2=f[3], x3=f[4], y3=f[5], X1=t[0], Y1=t[1], X2=t[2], Y2=t[3], X3=t[4], Y3=t[5];
        double d=1.0/(x1*(y2-y3)+x2*(y3-y1)+x3*(y1-y2));
        M[0]=d*(X1*(y2-y3)+X2*(y3-y1)+X3*(y1-y2)); M[1]=d*(X1*(x3-x2)+X2*(x1-x3)+X3*(x2-x1)); M[2]=d*(X1*(x2*y3-x3*y2)+X2*(x3*y1-x1*y3)+X3*(x1*y2-x2*y1));
        M[3]=d*(Y1*(y2-y3)+Y2*(y3-y1)+Y3*(y1-y2)); M[4]=d*(Y1*(x3-x2)+Y2*(x1-x3)+Y3*(x2-x1)); M[5]=d*(Y1*(x2*y3-x3*y2)+Y2*(x3*y1-x1*y3)+Y3*(x1*y2-x2*y1));
        return 1;
    }
    if(kind==PARTIAL){
        double x1=f[0], y1=f[1], x2=f[2], y2=f[3], X1=t[0], Y1=t[1], X2=t[2], Y2=t[3];
        double d=1.0/((x1-x2)*(x1-x2)+(y1-y2)*(y1-y2));
        double S0=d*((X1-X2)*(x1-x2)+(Y1-Y2)*(y1-y2)), S1=d*((Y1-Y2)*(x1-x2)-(X1-X2)*(y1-y2));
        double S2=d*((Y1-Y2)*(x1*y2-x2*y1)-(X1*y2-X2*y1)*(y1-y2)-(X1*x2-X2*x1)*(x1-x2)), S3=d*(-(X1-X2)*(x1*y2-x2*y1)-(Y1*x2-Y2*x1)*(x1-x2)-(Y1*y2-Y2*y1)*(y1-y2));
        M[0]=M[4]=S0; M[1]=-S1; M[2]=S2; M[3]=S1; M[5]=S3;
        return 1;
    }
    /* homography: the direct linear transform on points moved to their centre and scaled, the eigenvector of the smallest eigenvalue */
    double cMx=0, cMy=0, cmx=0, cmy=0, sMx=0, sMy=0, smx=0, smy=0, L[81]={0}, W[9], V[81];
    for(int i=0;i<count;i++){ cmx+=t[2*i]; cmy+=t[2*i+1]; cMx+=f[2*i]; cMy+=f[2*i+1]; }
    cmx/=count; cmy/=count; cMx/=count; cMy/=count;
    for(int i=0;i<count;i++){ smx+=fabs(t[2*i]-cmx); smy+=fabs(t[2*i+1]-cmy); sMx+=fabs(f[2*i]-cMx); sMy+=fabs(f[2*i+1]-cMy); }
    if(fabs(smx)<DBL_EPSILON || fabs(smy)<DBL_EPSILON || fabs(sMx)<DBL_EPSILON || fabs(sMy)<DBL_EPSILON) return 0;
    smx=count/smx; smy=count/smy; sMx=count/sMx; sMy=count/sMy;
    for(int i=0;i<count;i++){
        double x=(t[2*i]-cmx)*smx, y=(t[2*i+1]-cmy)*smy, X=(f[2*i]-cMx)*sMx, Y=(f[2*i+1]-cMy)*sMy;
        double Lx[9]={X,Y,1,0,0,0,-x*X,-x*Y,-x}, Ly[9]={0,0,0,X,Y,1,-y*X,-y*Y,-y};
        for(int j=0;j<9;j++) for(int k=j;k<9;k++) L[j*9+k]+=Lx[j]*Lx[k]+Ly[j]*Ly[k];
    }
    for(int j=0;j<9;j++) for(int k=0;k<j;k++) L[j*9+k]=L[k*9+j];
    sym_eigen(L,9,W,V);
    const double *h=V+72, inv[9]={1./smx,0,cmx,0,1./smy,cmy,0,0,1}, norm2[9]={sMx,0,-cMx*sMx,0,sMy,-cMy*sMy,0,0,1}; double a[9], b[9];
    for(int i=0;i<3;i++) for(int j=0;j<3;j++){ a[i*3+j]=inv[i*3]*h[j]+inv[i*3+1]*h[3+j]+inv[i*3+2]*h[6+j]; }
    for(int i=0;i<3;i++) for(int j=0;j<3;j++){ b[i*3+j]=a[i*3]*norm2[j]+a[i*3+1]*norm2[3+j]+a[i*3+2]*norm2[6+j]; }
    double scale=1./b[8]; for(int i=0;i<9;i++) M[i]=b[i]*scale;
    return 1;
}
/* squared distance of each mapped point from its partner, in single precision as the library computes it */
static void errors(int kind, const float *f, const float *t, int count, const double *M, float *err){
    if(kind==HOMOGRAPHY){
        float H[8]; for(int i=0;i<8;i++) H[i]=(float)M[i];
        for(int i=0;i<count;i++){ float x=f[2*i], y=f[2*i+1], ww=1.f/(H[6]*x+H[7]*y+1.f), dx=(H[0]*x+H[1]*y+H[2])*ww-t[2*i], dy=(H[3]*x+H[4]*y+H[5])*ww-t[2*i+1]; err[i]=dx*dx+dy*dy; }
    } else {
        float F0=(float)M[0], F1=(float)M[1], F2=(float)M[2], F3=(float)M[3], F4=(float)M[4], F5=(float)M[5];
        for(int i=0;i<count;i++){ float x=f[2*i], y=f[2*i+1], a=F0*x+F1*y+F2-t[2*i], b=F3*x+F4*y+F5-t[2*i+1]; err[i]=a*a+b*b; }
    }
}
/* the last of `count` points lies on a line through two earlier ones, or on one of them */
static int on_a_line(const float *p, int count){
    int i=count-1;
    for(int j=0;j<i;j++){ double dx1=p[2*j]-p[2*i], dy1=p[2*j+1]-p[2*i+1];
        for(int k=0;k<j;k++){ double dx2=p[2*k]-p[2*i], dy2=p[2*k+1]-p[2*i+1]; if(fabs(dx2*dy1-dy2*dx1)<=FLT_EPSILON*(fabs(dx1)+fabs(dy1)+fabs(dx2)+fabs(dy2))) return 1; } }
    return 0;
}
static double det3(const float *p, const int *t){ double a=p[2*t[0]], b=p[2*t[0]+1], c=p[2*t[1]], d=p[2*t[1]+1], e=p[2*t[2]], f=p[2*t[2]+1]; return a*(d-f)-b*(c-e)+(c*f-d*e); }
static int sample_fits(int kind, const float *a, const float *b, int count){
    if(on_a_line(a,count) || on_a_line(b,count)) return 0;
    if(kind==HOMOGRAPHY && count==4){                                       /* every three pairs must keep their sense of rotation, or all must turn it */
        static const int tt[4][3]={{0,1,2},{1,2,3},{0,2,3},{0,1,3}}; int negative=0;
        for(int i=0;i<4;i++) negative+=det3(a,tt[i])*det3(b,tt[i])<0;
        if(negative!=0 && negative!=4) return 0;
    }
    return 1;
}
static int sample(int kind, const float *m1, const float *m2, int count, float *s1, float *s2, Rng *rng, int attempts){
    int n=NEEDS[kind], idx[4];
    for(int it=0;it<attempts;it++){
        for(int i=0;i<n;i++){
            int v; for(;;){ v=rng_uniform(rng,0,count); int k=0; while(k<i && idx[k]!=v) k++; if(k==i) break; }
            idx[i]=v; s1[2*i]=m1[2*v]; s1[2*i+1]=m1[2*v+1]; s2[2*i]=m2[2*v]; s2[2*i+1]=m2[2*v+1];
        }
        if(sample_fits(kind,s1,s2,n)) return 1;
    }
    return 0;
}
static int inliers(int kind, const float *m1, const float *m2, int count, const double *M, float *err, unsigned char *mask, double thresh){
    errors(kind,m1,m2,count,M,err); float t=(float)(thresh*thresh); int nz=0;
    for(int i=0;i<count;i++){ int f=err[i]<=t; mask[i]=(unsigned char)f; nz+=f; }
    return nz;
}
static int update_iters(double p, double ep, int points, int max_iters){
    p=p>0?p:0; p=p<1?p:1; ep=ep>0?ep:0; ep=ep<1?ep:1;
    double num=1.-p>DBL_MIN?1.-p:DBL_MIN, denom=1.-pow(1.-ep,points); if(denom<DBL_MIN) return 0;
    num=log(num); denom=log(denom);
    return denom>=0 || -num>=max_iters*(-denom) ? max_iters : (int)lrint(num/denom);
}
static int cmp_float(const void *a, const void *b){ float x=*(const float*)a, y=*(const float*)b; return (x>y)-(x<y); }
/* -> 1 with the model and the mask of the pairs that agree with it. `lmeds`: the least median of the errors in place of the largest number of agreeing pairs. scratch: err, mask2 for count entries. */
static int consensus(int kind, int lmeds, const float *m1, const float *m2, int count, double threshold, double confidence, int max_iters, double *best, unsigned char *mask, float *err, unsigned char *mask2){
    int n=NEEDS[kind], size=kind==HOMOGRAPHY?9:6, good=0; double model[9], least=DBL_MAX; float s1[8], s2[8]; Rng rng={~(uint64_t)0};
    if(count<n) return 0;
    if(count==n){ if(kernel(kind,m1,m2,count,best)<=0) return 0; memset(mask,1,(size_t)count); return 1; }
    int niters=max_iters>1?max_iters:1;
    if(lmeds){ niters=update_iters(confidence,0.45,n,max_iters); if(niters<3) niters=3; }
    double done=0; for(int iter=0;iter<niters;iter++){
        if(toil(&done,(lmeds?40.0:4.0)*count+100)) return 0;                  /* f_robust looks again and raises the error */
        if(!sample(kind,m1,m2,count,s1,s2,&rng,lmeds?1000:10000)){ if(iter==0) return 0; break; }
        if(kernel(kind,s1,s2,n,model)<=0) continue;
        if(lmeds){
            errors(kind,m1,m2,count,model,err); qsort(err,(size_t)count,sizeof *err,cmp_float); double median=err[count/2];
            if(median<least){ least=median; memcpy(best,model,sizeof(double)*(size_t)size); }
        } else {
            int g=inliers(kind,m1,m2,count,model,err,mask2,threshold);
            if(g>(good>n-1?good:n-1)){ memcpy(mask,mask2,(size_t)count); memcpy(best,model,sizeof(double)*(size_t)size); good=g; niters=update_iters(confidence,(double)(count-g)/count,n,niters); }
        }
    }
    if(lmeds){
        if(!(least<DBL_MAX)) return 0;
        double sigma=2.5*1.4826*(1+5./(count-n))*sqrt(least); if(sigma<0.001) sigma=0.001;
        return inliers(kind,m1,m2,count,best,err,mask,sigma)>=n;
    }
    return good>0;
}

/* ---------- refinement: Levenberg-Marquardt as cv::LMSolver runs it ---------- */
/* h: 8 numbers of a homography (the ninth is 1), 6 of an affine map, or (a, b, tx, ty) of the partial one; err: 2 per pair; J: 2 * count rows of `lx` */
static void residuals(int kind, const float *src, const float *dst, int count, const double *h, double *err, double *J){
    int lx=kind==HOMOGRAPHY?8:kind==AFFINE?6:4;
    for(int i=0;i<count;i++){
        double Mx=src[2*i], My=src[2*i+1], *j=J?J+(size_t)i*2*(size_t)lx:NULL;
        if(kind==HOMOGRAPHY){
            double ww=h[6]*Mx+h[7]*My+1.; ww=fabs(ww)>DBL_EPSILON?1./ww:0; double xi=(h[0]*Mx+h[1]*My+h[2])*ww, yi=(h[3]*Mx+h[4]*My+h[5])*ww;
            err[2*i]=xi-dst[2*i]; err[2*i+1]=yi-dst[2*i+1];
            if(j){ j[0]=Mx*ww; j[1]=My*ww; j[2]=ww; j[3]=j[4]=j[5]=0.; j[6]=-Mx*ww*xi; j[7]=-My*ww*xi; j[8]=j[9]=j[10]=0.; j[11]=Mx*ww; j[12]=My*ww; j[13]=ww; j[14]=-Mx*ww*yi; j[15]=-My*ww*yi; }
        } else if(kind==AFFINE){
            err[2*i]=h[0]*Mx+h[1]*My+h[2]-dst[2*i]; err[2*i+1]=h[3]*Mx+h[4]*My+h[5]-dst[2*i+1];
            if(j){ j[0]=Mx; j[1]=My; j[2]=1.; j[3]=j[4]=j[5]=0.; j[6]=j[7]=j[8]=0.; j[9]=Mx; j[10]=My; j[11]=1.; }
        } else {
            err[2*i]=h[0]*Mx-h[1]*My+h[2]-dst[2*i]; err[2*i+1]=h[1]*Mx+h[0]*My+h[3]-dst[2*i+1];
            if(j){ j[0]=Mx; j[1]=-My; j[2]=1.; j[3]=0.; j[4]=My; j[5]=Mx; j[6]=0.; j[7]=1.; }
        }
    }
}
/* The sums below keep the order and the rounding of the library's loops (the last digits of a refined model depend on them): */
static double dot4(const double *a, size_t step, const double *b, int n){       /* one product of cv::gemm: four sums, joined at the end */
    double s0=0, s1=0, s2=0, s3=0; int k=0;
    for(;k<=n-4;k+=4){ const double *p=a+(size_t)k*step; s0+=p[0]*b[k]; s1+=p[step]*b[k+1]; s2+=p[2*step]*b[k+2]; s3+=p[3*step]*b[k+3]; }
    for(;k<n;k++) s0+=a[(size_t)k*step]*b[k];
    return s0+s1+s2+s3;
}
static double dot1(const double *a, const double *b, int n){                    /* cv::Mat::dot; with b = a the norm L2SQR */
    double s=0; int i=0; for(;i<=n-4;i+=4) s+=a[i]*b[i]+a[i+1]*b[i+1]+a[i+2]*b[i+2]+a[i+3]*b[i+3];
    for(;i<n;i++) s+=a[i]*b[i]; return s;
}
/* A = Jt * J as cv::mulTransposed forms it (four columns at a time with product and sum rounded apart, the last ones of a row in one step), v = Jt * r */
static void normal(const double *J, const double *r, int rows, int lx, double *A, double *v){
    for(int p=0;p<lx;p++){ int q=p;
        for(;q<=lx-4;q+=4) for(int c=q;c<q+4;c++){ double s=0; for(int i=0;i<rows;i++){ double z=J[i*lx+p]*J[i*lx+c]; s+=z; } A[p*lx+c]=A[c*lx+p]=s; }
        for(;q<lx;q++){ double s=0; for(int i=0;i<rows;i++) s+=J[i*lx+p]*J[i*lx+q]; A[p*lx+q]=A[q*lx+p]=s; }
        v[p]=dot4(J+p,(size_t)lx,r,rows); }
}
/* -> 0, or -1 without memory */
static int refine(int kind, const float *src, const float *dst, int count, double *x, int max_iters){
    int lx=kind==HOMOGRAPHY?8:kind==AFFINE?6:4, rows=2*count; double *r=(double*)malloc(sizeof(double)*(size_t)rows*(size_t)(lx+2)); if(!r) return -1;
    double *rd=r+rows, *J=rd+rows, A[64], Ap[64], v[8], d[8], xd[8], D[8], S, lambda=1, lc=0.75, done=0; const double Rlo=0.25, Rhi=0.75; int iter=0;
    residuals(kind,src,dst,count,x,r,J); S=dot1(r,r,rows);
    normal(J,r,rows,lx,A,v); for(int i=0;i<lx;i++) D[i]=A[i*lx+i];
    for(;;){
        memcpy(Ap,A,sizeof(double)*(size_t)(lx*lx)); for(int i=0;i<lx;i++) Ap[i*lx+i]+=lambda*D[i];
        sym_solve(Ap,v,d,lx); for(int i=0;i<lx;i++) xd[i]=x[i]-d[i];
        residuals(kind,src,dst,count,xd,rd,NULL); double Sd=dot1(rd,rd,rows), td[8], dS;
        for(int p=0;p<lx;p++){ const double *e=A+p*lx; double s=lx==4 ? e[0]*d[0]+e[1]*d[1]+e[2]*d[2]+e[3]*d[3] : dot4(e,1,d,lx); td[p]=v[p]*2-s; }
        dS=dot1(d,td,lx);
        double R=(S-Sd)/(fabs(dS)>DBL_EPSILON?dS:1);
        if(R>Rhi){ lambda*=0.5; if(lambda<lc) lambda=0; }
        else if(R<Rlo){
            double t=dot1(d,v,lx), nu=(Sd-S)/(fabs(t)>DBL_EPSILON?t:1)+2; nu=nu>2.?nu:2.; nu=nu<10.?nu:10.;
            if(lambda==0){ sym_solve(A,NULL,Ap,lx); double top=DBL_EPSILON; for(int i=0;i<lx;i++) if(fabs(Ap[i*lx+i])>top) top=fabs(Ap[i*lx+i]); lambda=lc=1./top; nu*=0.5; }
            lambda*=nu;
        }
        if(Sd<S){ S=Sd; memcpy(x,xd,sizeof(double)*(size_t)lx); residuals(kind,src,dst,count,x,r,J); normal(J,r,rows,lx,A,v); }
        iter++; double nd=0, nr=0; for(int i=0;i<lx;i++) if(fabs(d[i])>nd) nd=fabs(d[i]); for(int i=0;i<rows;i++) if(fabs(r[i])>nr) nr=fabs(r[i]);
        if(!(iter<max_iters && nd>=FLT_EPSILON && nr>=FLT_EPSILON) || toil(&done,100.0*rows+1000)) break;
    }
    free(r); return 0;
}
static int keep(float *p, const unsigned char *mask, int count){ int j=0; for(int i=0;i<count;i++) if(mask[i]){ if(i>j){ p[2*j]=p[2*i]; p[2*j+1]=p[2*i+1]; } j++; } return j; }

#include "image_cv_rho.h"
extern int moc_img_stop(void);                                               /* the script was asked to stop */
/* (kind, source { x1, y1, … }, target, lmeds, threshold, max_iters, confidence, refine_iters, rho) -> { 9 or 6 numbers }, { 0 or 1 for each pair } | nothing: no model */
static int f_robust(lua_State *L){
    static const char *const KIND[]={"homography","affine","partial",NULL}; int kind=luaL_checkoption(L,1,NULL,KIND); luaL_checktype(L,2,LUA_TTABLE); luaL_checktype(L,3,LUA_TTABLE);
    int lmeds=lua_toboolean(L,4), max_iters=(int)luaL_checkinteger(L,6), refine_iters=(int)luaL_checkinteger(L,8); double threshold=luaL_checknumber(L,5), confidence=luaL_checknumber(L,7);
    lua_Integer len=(lua_Integer)lua_rawlen(L,2)/2; if(len>(1<<24)) return luaL_error(L,"image.cv: too many points"); int count=(int)len, size=kind==HOMOGRAPHY?9:6, ok=0; double M[9]={0};
    if(count==0) return 0;
    float *src=(float*)lua_newuserdatauv(L,sizeof(float)*9*(size_t)count+2*(size_t)count,0), *dst=src+2*(size_t)count, *all=dst+2*(size_t)count, *err=all+4*(size_t)count; unsigned char *mask=(unsigned char*)(err+count), *mask2=mask+count;
    for(int i=0;i<2*count;i++){ lua_rawgeti(L,2,i+1); lua_rawgeti(L,3,i+1); src[i]=(float)lua_tonumber(L,-2); dst[i]=(float)lua_tonumber(L,-1); lua_pop(L,2); }
    memset(mask,0,(size_t)count); memcpy(all,src,sizeof(float)*4*(size_t)count);    /* `all`: the pairs again, for the marks at the end */
    if(kind==HOMOGRAPHY && count==4){ memset(mask,1,4); ok=kernel(kind,src,dst,count,M)>0; }
    else if(lua_toboolean(L,9)){                                             /* a random generator and a refinement of its own */
        void *room=lua_newuserdatauv(L,MOC_CV_RHO_ROOM(count),0); int n=moc_cv_rho(src,dst,count,threshold,max_iters,confidence,room,M,mask,moc_img_stop); if(n<0) return luaL_error(L,"stopped"); if(!n) return 0;
        if(count>NEEDS[kind]) inliers(kind,all,all+2*(size_t)count,count,M,err,mask,threshold);
        lua_createtable(L,9,0); for(int i=0;i<9;i++){ lua_pushnumber(L,M[i]); lua_rawseti(L,-2,i+1); } lua_createtable(L,count,0); for(int i=0;i<count;i++){ lua_pushinteger(L,mask[i]); lua_rawseti(L,-2,i+1); } return 2;
    }
    else ok=consensus(kind,lmeds,src,dst,count,threshold,confidence,max_iters,M,mask,err,mask2);
    if(moc_img_stop()) return luaL_error(L,"stopped");
    if(!ok) return 0;
    if(count>NEEDS[kind] && (kind==HOMOGRAPHY || refine_iters>0)){
        keep(src,mask,count); int n=keep(dst,mask,count);
        if(n>0){
            if(kind==HOMOGRAPHY){ kernel(kind,src,dst,n,M); if(refine(kind,src,dst,n,M,10)) return luaL_error(L,"image.cv: out of memory"); }
            else if(kind==AFFINE){ if(refine(kind,src,dst,n,M,refine_iters)) return luaL_error(L,"image.cv: out of memory"); }
            else { double h[4]={M[0],M[3],M[2],M[5]}; if(refine(kind,src,dst,n,h,refine_iters)) return luaL_error(L,"image.cv: out of memory"); M[0]=M[4]=h[0]; M[1]=-h[1]; M[2]=h[2]; M[3]=h[1]; M[5]=h[3]; }
        }
    }
    if(moc_img_stop()) return luaL_error(L,"stopped");
    /* The marks of the original belong to the refined model, for ransac and rho; those of lmeds stay the ones that were refined with (observed 28 Dec 2026). */
    if(!lmeds && count>NEEDS[kind]) inliers(kind,all,all+2*(size_t)count,count,M,err,mask,threshold);
    lua_createtable(L,size,0); for(int i=0;i<size;i++){ lua_pushnumber(L,M[i]); lua_rawseti(L,-2,i+1); }
    lua_createtable(L,count,0); for(int i=0;i<count;i++){ lua_pushinteger(L,mask[i]); lua_rawseti(L,-2,i+1); } return 2;
}

/* ---------- descriptors: every row of one matrix against every row of another (cv::BFMatcher) ---------- */
/* The matrix of image_cv.c, as it lays it out. */
#include "image_cv_view.h"
enum { U8, S8, U16, S16, S32, F32, F64 };
static Mat *mat(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,"cv.mat"); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); return m; }
enum { L1, L2, HAMMING, HAMMING2 };
static const unsigned char BITS[256]={
#define B2(n) n, n+1, n+1, n+2
#define B4(n) B2(n), B2(n+1), B2(n+1), B2(n+2)
#define B6(n) B4(n), B4(n+1), B4(n+1), B4(n+2)
    B6(0), B6(1), B6(1), B6(2) };
static unsigned char PAIRS[256];                                             /* pairs of bits that are not 00 */
/* Single precision sums in the order of the library's loops, so that sums that do not fit a float exactly round as there. "l1": four at a time, then the rest. "l2" (hal::normL2Sqr_): sixteen at a time into
   four times four sums, then the rest one by one, each square joining its sum unrounded: 7, 27, 64 and 128 columns observed on the original on 2026-12-26 to the last digit. */
static float dist_f32(const float *a, const float *b, int n, int norm){
    float d=0; int j=0;
    if(norm==L1){ for(;j<=n-4;j+=4){ float t0=fabsf(a[j]-b[j]), t1=fabsf(a[j+1]-b[j+1]), t2=fabsf(a[j+2]-b[j+2]), t3=fabsf(a[j+3]-b[j+3]); float s=t0+t1; s+=t2; s+=t3; d+=s; } for(;j<n;j++) d+=fabsf(a[j]-b[j]); return d; }
    if(n>=16){ V4 s0={0,0,0,0}, s1=s0, s2=s0, s3=s0;
        for(;j<=n-16;j+=16){ V4 t0=v4_load(a+j)-v4_load(b+j), t1=v4_load(a+j+4)-v4_load(b+j+4), t2=v4_load(a+j+8)-v4_load(b+j+8), t3=v4_load(a+j+12)-v4_load(b+j+12); s0=v4_fma(t0,t0,s0); s1=v4_fma(t1,t1,s1); s2=v4_fma(t2,t2,s2); s3=v4_fma(t3,t3,s3); }
        s0+=s1; s0+=s2; s0+=s3; float x=s0[0]+s0[1], y=s0[2]+s0[3]; d=x+y; }
    for(;j<n;j++){ float t=a[j]-b[j]; d=fmaf(t,t,d); }
    return sqrtf(d);
}
static float dist_u8(const unsigned char *a, const unsigned char *b, int n, int norm){
    if(norm==L1){ int s=0; for(int j=0;j<n;j++) s+=abs(a[j]-b[j]); return (float)s; }
    if(norm==HAMMING){ int s=0, j=0; for(;j<=n-8;j+=8){ uint64_t x, y; memcpy(&x,a+j,8); memcpy(&y,b+j,8); s+=__builtin_popcountll(x^y); } for(;j<n;j++) s+=BITS[a[j]^b[j]]; return (float)s; }
    if(norm==HAMMING2){ int s=0; for(int j=0;j<n;j++) s+=PAIRS[a[j]^b[j]]; return (float)s; }
    float s=0; int j=0; for(;j<=n-4;j+=4){ float v0=(float)(a[j]-b[j]), v1=(float)(a[j+1]-b[j+1]), v2=(float)(a[j+2]-b[j+2]), v3=(float)(a[j+3]-b[j+3]); s+=v0*v0+v1*v1+v2*v2+v3*v3; }
    for(;j<n;j++){ float v=(float)(a[j]-b[j]); s+=v*v; }
    return sqrtf(s);
}
static float dist(const Mat *q, int i, const Mat *t, int j, int norm){ size_t w=(size_t)q->cols; return q->type==U8 ? dist_u8(q->data+w*(size_t)i,t->data+w*(size_t)j,q->cols,norm) : dist_f32((const float*)(const void*)q->data+w*(size_t)i,(const float*)(const void*)t->data+w*(size_t)j,q->cols,norm); }
/* (query, train, norm, k, cross) -> for each row of the query a list of { row of train from 1, distance }, nearest first, of equal ones the earlier row; the library's sentence when the matrices do not fit.
   cross: only the pair of which each is the nearest of the other (k must be 1). A row of the query whose own nearest prefers another row gets nothing, also when some farther row of train has it as its
   nearest: OpenCV 3.4.20 asks both directions, and the original drops such a pair too (asked 2026-12-28). */
static int f_match(lua_State *L){
    static const char *const NORM[]={"l1","l2","hamming","hamming2",NULL}; Mat *q=mat(L,1), *t=mat(L,2); int norm=luaL_checkoption(L,3,NULL,NORM), K=(int)luaL_checkinteger(L,4), cross=lua_toboolean(L,5);
#define SAYS(file, line, what, fn) do { lua_pushliteral(L,"OpenCV(3.4.20) /Users/havonz/Projects/opencv-3.4.20/modules/" file ":" #line ": error: (-215:Assertion failed) " what " in function '" fn "'\n"); return lua_error(L); } while(0)
    if(q->type!=t->type || q->ch!=t->ch) SAYS("features2d/src/matchers.cpp",758,"_queryDescriptors.type() == trainDescType","knnMatchImpl");
    if(q->cols!=t->cols || q->ch!=1 || (q->type!=F32 && q->type!=U8)) SAYS("core/src/batch_distance.cpp",275,"type == src2.type() && src1.cols == src2.cols && (type == CV_32F || type == CV_8U)","batchDistance");
    if((norm==HAMMING || norm==HAMMING2) && q->type!=U8) SAYS("core/src/batch_distance.cpp",282,"(type == CV_8U && dtype == CV_32S) || dtype == CV_32F","batchDistance");
    if(cross && K!=1) SAYS("core/src/batch_distance.cpp",303,"K == 1 && update == 0 && mask.empty()","batchDistance");
#undef SAYS
    if(!PAIRS[1]) for(int i=1;i<256;i++) PAIRS[i]=(unsigned char)(((i&3)!=0)+((i&12)!=0)+((i&48)!=0)+((i&192)!=0));
    if(K>t->rows) K=t->rows;
    lua_createtable(L,q->rows,0);
    if(cross){
        float *best=(float*)lua_newuserdatauv(L,(sizeof(float)+sizeof(int))*(size_t)q->rows+sizeof(int)*(size_t)t->rows,0); int *at=(int*)(void*)(best+q->rows), *of=at+q->rows; for(int i=0;i<q->rows;i++){ best[i]=FLT_MAX; at[i]=-1; }
        for(int j=0;j<t->rows;j++){ if(!(j&15) && moc_img_stop()) return luaL_error(L,"stopped"); int idx=-1; float d0=FLT_MAX; for(int i=0;i<q->rows;i++){ float d=dist(q,i,t,j,norm); if(d<d0){ d0=d; idx=i; } } of[j]=idx; if(idx>=0 && d0<best[idx]){ best[idx]=d0; at[idx]=j; } }
        for(int i=0;i<q->rows;i++){ if(!(i&15) && moc_img_stop()) return luaL_error(L,"stopped"); int first=-1; float d0=FLT_MAX; for(int j=0;j<t->rows;j++){ float d=dist(q,i,t,j,norm); if(d<d0){ d0=d; first=j; } } if(first<0 || of[first]!=i) at[i]=-1; }
        for(int i=0;i<q->rows;i++){ lua_createtable(L,1,0); if(at[i]>=0){ lua_createtable(L,2,0); lua_pushinteger(L,at[i]+1); lua_rawseti(L,-2,1); lua_pushnumber(L,best[i]); lua_rawseti(L,-2,2); lua_rawseti(L,-2,1); } lua_rawseti(L,-3,i+1); }
        lua_pop(L,1); return 1;
    }
    float *near=(float*)lua_newuserdatauv(L,(sizeof(float)+sizeof(int))*(size_t)K,0); int *at=(int*)(void*)(near+K);
    for(int i=0;i<q->rows;i++){
        int have=0;
        for(int j=0;j<t->rows;j++){ if(!(j&4095) && moc_img_stop()) return luaL_error(L,"stopped"); float d=dist(q,i,t,j,norm); if(have==K && !(d<near[K-1])) continue; int k=have<K?have++:K-1; while(k>0 && near[k-1]>d){ near[k]=near[k-1]; at[k]=at[k-1]; k--; } near[k]=d; at[k]=j; }
        lua_createtable(L,have,0); for(int k=0;k<have;k++){ lua_createtable(L,2,0); lua_pushinteger(L,at[k]+1); lua_rawseti(L,-2,1); lua_pushnumber(L,near[k]); lua_rawseti(L,-2,2); lua_rawseti(L,-2,k+1); } lua_rawseti(L,-3,i+1);
    }
    lua_pop(L,1); return 1;
}

/* ---------- objects ---------- */
/* (metatable) -> a userdata with it: what the constructors of the groups give. Its state is kept by the Lua side. */
static int f_object(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_newuserdatauv(L,1,0); lua_pushvalue(L,1); lua_setmetatable(L,-2); return 1; }
static int f_nothing(lua_State *L){ (void)L; return 0; }

#include "image_cv_qr.h"
static const luaL_Reg F[]={ {"robust",f_robust}, {"match",f_match}, {"object",f_object}, {"qr",f_qr}, {NULL,NULL} };
/* -> table of the natives; "gc": a function for __gc that does nothing (the state of an object is a Lua table) */
int moc_image_cv_feat(lua_State *L){ luaL_newlib(L,F); lua_pushcfunction(L,f_nothing); lua_setfield(L,-2,"gc"); return 1; }
