/* image_cv_fit.h, part of image_cv.c: ellipses through points (fit_ellipse, fit_ellipse_ams, fit_ellipse_direct) and phase_correlate, step by step after OpenCV 3.4.20
   (modules/imgproc/src/shapedescr.cpp, phasecorr.cpp, modules/core/src/lda.cpp; BSD, third_party/opencv/LICENSE). The eigenvalue solver there is JAMA's (public domain). */
#define FITN 5
#define FIT_PI 3.14159265358979323846
/* eigenvalues d (e: imaginary parts) and vectors (columns of V) of a general matrix: Hessenberg form, then the real Schur form */
static void fit_hessenberg(int n, double H[FITN][FITN], double V[FITN][FITN]){
    double ort[FITN]={0}; const int high=n-1;
    for(int m=1;m<high;m++){
        double scale=0; for(int i=m;i<=high;i++) scale+=fabs(H[i][m-1]); if(scale==0) continue;
        double h=0; for(int i=high;i>=m;i--){ ort[i]=H[i][m-1]/scale; h+=ort[i]*ort[i]; } double g=sqrt(h); if(ort[m]>0) g=-g; h-=ort[m]*g; ort[m]-=g;
        for(int j=m;j<n;j++){ double f=0; for(int i=high;i>=m;i--) f+=ort[i]*H[i][j]; f/=h; for(int i=m;i<=high;i++) H[i][j]-=f*ort[i]; }
        for(int i=0;i<=high;i++){ double f=0; for(int j=high;j>=m;j--) f+=ort[j]*H[i][j]; f/=h; for(int j=m;j<=high;j++) H[i][j]-=f*ort[j]; }
        ort[m]*=scale; H[m][m-1]=scale*g;
    }
    for(int i=0;i<n;i++) for(int j=0;j<n;j++) V[i][j]=i==j;
    for(int m=high-1;m>0;m--) if(H[m][m-1]!=0){
        for(int i=m+1;i<=high;i++) ort[i]=H[i][m-1];
        for(int j=m;j<=high;j++){ double g=0; for(int i=m;i<=high;i++) g+=ort[i]*V[i][j]; g=g/ort[m]/H[m][m-1]; for(int i=m;i<=high;i++) V[i][j]+=g*ort[i]; }
    }
}
static void fit_cdiv(double xr, double xi, double yr, double yi, double *r, double *i){ if(fabs(yr)>fabs(yi)){ double q=yi/yr, v=yr+q*yi; *r=(xr+q*xi)/v; *i=(xi-q*xr)/v; } else { double q=yr/yi, v=yi+q*yr; *r=(q*xr+xi)/v; *i=(q*xi-xr)/v; } }
static int fit_eigen(int nn, double H[FITN][FITN], double V[FITN][FITN], double *d, double *e){
    fit_hessenberg(nn,H,V); const double eps=DBL_EPSILON; double shift=0, norm=0; int n1=nn-1, iter=0; for(int i=0;i<nn;i++) for(int j=i>0?i-1:0;j<nn;j++) norm+=fabs(H[i][j]); if(!isfinite(norm)) return 0;
    while(n1>=0){
        int l=n1; while(l>0){ if(norm<FLT_EPSILON) break; double s=fabs(H[l-1][l-1])+fabs(H[l][l]); if(s==0) s=norm; if(fabs(H[l][l-1])<eps*s) break; l--; }
        if(l==n1){ H[n1][n1]+=shift; d[n1]=H[n1][n1]; e[n1]=0; n1--; iter=0; continue; }
        if(l==n1-1){
            double w=H[n1][n1-1]*H[n1-1][n1], p=(H[n1-1][n1-1]-H[n1][n1])*0.5, q=p*p+w, z=sqrt(fabs(q)); H[n1][n1]+=shift; H[n1-1][n1-1]+=shift; double x=H[n1][n1];
            if(q>=0){
                z=p>=0?p+z:p-z; d[n1-1]=x+z; d[n1]=z!=0?x-w/z:d[n1-1]; e[n1-1]=e[n1]=0; x=H[n1][n1-1]; double s=fabs(x)+fabs(z); p=x/s; q=z/s; double r=sqrt(p*p+q*q); p/=r; q/=r;
                for(int j=n1-1;j<nn;j++){ z=H[n1-1][j]; H[n1-1][j]=q*z+p*H[n1][j]; H[n1][j]=q*H[n1][j]-p*z; }
                for(int i=0;i<=n1;i++){ z=H[i][n1-1]; H[i][n1-1]=q*z+p*H[i][n1]; H[i][n1]=q*H[i][n1]-p*z; }
                for(int i=0;i<nn;i++){ z=V[i][n1-1]; V[i][n1-1]=q*z+p*V[i][n1]; V[i][n1]=q*V[i][n1]-p*z; }
            } else { d[n1-1]=d[n1]=x+p; e[n1-1]=z; e[n1]=-z; }
            n1-=2; iter=0; continue;
        }
        double x=H[n1][n1], y=H[n1-1][n1-1], w=H[n1][n1-1]*H[n1-1][n1];
        if(iter==10){ shift+=x; for(int i=0;i<=n1;i++) H[i][i]-=x; double s=fabs(H[n1][n1-1])+fabs(H[n1-1][n1-2]); x=y=0.75*s; w=-0.4375*s*s; }
        if(iter==30){ double s=(y-x)*0.5; s=s*s+w; if(s>0){ s=sqrt(s); if(y<x) s=-s; s=x-w/((y-x)*0.5+s); for(int i=0;i<=n1;i++) H[i][i]-=s; shift+=s; x=y=w=0.964; } }
        if(++iter>1000*nn) return 0;
        double p=0, q=0, r=0; int m=n1-2;
        for(;m>=l;m--){ double z=H[m][m]; r=x-z; double s=y-z; p=(r*s-w)/H[m+1][m]+H[m][m+1]; q=H[m+1][m+1]-z-r-s; r=H[m+2][m+1]; s=fabs(p)+fabs(q)+fabs(r); p/=s; q/=s; r/=s; if(m==l || fabs(H[m][m-1])*(fabs(q)+fabs(r))<eps*(fabs(p)*(fabs(H[m-1][m-1])+fabs(z)+fabs(H[m+1][m+1])))) break; }
        for(int i=m+2;i<=n1;i++){ H[i][i-2]=0; if(i>m+2) H[i][i-3]=0; }
        for(int k=m;k<n1;k++){
            int more=k!=n1-1; if(k!=m){ p=H[k][k-1]; q=H[k+1][k-1]; r=more?H[k+2][k-1]:0; x=fabs(p)+fabs(q)+fabs(r); if(x!=0){ p/=x; q/=x; r/=x; } } if(x==0) break;
            double s=sqrt(p*p+q*q+r*r); if(p<0) s=-s; if(s==0) continue;
            if(k!=m) H[k][k-1]=-s*x; else if(l!=m) H[k][k-1]=-H[k][k-1]; p+=s; x=p/s; y=q/s; double z=r/s; q/=p; r/=p;
            for(int j=k;j<nn;j++){ p=H[k][j]+q*H[k+1][j]; if(more){ p+=r*H[k+2][j]; H[k+2][j]-=p*z; } H[k][j]-=p*x; H[k+1][j]-=p*y; }
            for(int i=0;i<=(n1<k+3?n1:k+3);i++){ p=x*H[i][k]+y*H[i][k+1]; if(more){ p+=z*H[i][k+2]; H[i][k+2]-=p*r; } H[i][k]-=p; H[i][k+1]-=p*q; }
            for(int i=0;i<nn;i++){ p=x*V[i][k]+y*V[i][k+1]; if(more){ p+=z*V[i][k+2]; V[i][k+2]-=p*r; } V[i][k]-=p; V[i][k+1]-=p*q; }
        }
    }
    if(norm<FLT_EPSILON) return 1;
    for(n1=nn-1;n1>=0;n1--){
        double p=d[n1], q=e[n1], z=0, s=0, r=0;
        if(q==0){
            int l=n1; H[n1][n1]=1;
            for(int i=n1-1;i>=0;i--){
                double w=H[i][i]-p; r=0; for(int j=l;j<=n1;j++) r+=H[i][j]*H[j][n1];
                if(e[i]<0){ z=w; s=r; continue; }
                l=i; if(e[i]==0) H[i][n1]=w!=0?-r/w:-r/(eps*norm);
                else { double x=H[i][i+1], y=H[i+1][i], t; q=(d[i]-p)*(d[i]-p)+e[i]*e[i]; t=(x*s-z*r)/q; H[i][n1]=t; H[i+1][n1]=fabs(x)>fabs(z)?(-r-w*t)/x:(-s-y*t)/z; }
                double t=fabs(H[i][n1]); if(eps*t*t>1) for(int j=i;j<=n1;j++) H[j][n1]*=1/t;
            }
        } else if(q<0){
            int l=n1-1; if(fabs(H[n1][n1-1])>fabs(H[n1-1][n1])){ H[n1-1][n1-1]=q/H[n1][n1-1]; H[n1-1][n1]=-(H[n1][n1]-p)/H[n1][n1-1]; } else fit_cdiv(0,-H[n1-1][n1],H[n1-1][n1-1]-p,q,&H[n1-1][n1-1],&H[n1-1][n1]);
            H[n1][n1-1]=0; H[n1][n1]=1;
            for(int i=n1-2;i>=0;i--){
                double ra=0, sa=0, w=H[i][i]-p; for(int j=l;j<=n1;j++){ ra+=H[i][j]*H[j][n1-1]; sa+=H[i][j]*H[j][n1]; }
                if(e[i]<0){ z=w; r=ra; s=sa; continue; }
                l=i; if(e[i]==0) fit_cdiv(-ra,-sa,w,q,&H[i][n1-1],&H[i][n1]);
                else {
                    double x=H[i][i+1], y=H[i+1][i], vr=(d[i]-p)*(d[i]-p)+e[i]*e[i]-q*q, vi=(d[i]-p)*2*q; if(vr==0 && vi==0) vr=eps*norm*(fabs(w)+fabs(q)+fabs(x)+fabs(y)+fabs(z));
                    fit_cdiv(x*r-z*ra+q*sa,x*s-z*sa-q*ra,vr,vi,&H[i][n1-1],&H[i][n1]);
                    if(fabs(x)>fabs(z)+fabs(q)){ H[i+1][n1-1]=(-ra-w*H[i][n1-1]+q*H[i][n1])/x; H[i+1][n1]=(-sa-w*H[i][n1]-q*H[i][n1-1])/x; } else fit_cdiv(-r-y*H[i][n1-1],-s-y*H[i][n1],z,q,&H[i+1][n1-1],&H[i+1][n1]);
                }
                double t=fmax(fabs(H[i][n1-1]),fabs(H[i][n1])); if(eps*t*t>1) for(int j=i;j<=n1;j++){ H[j][n1-1]/=t; H[j][n1]/=t; }
            }
        }
    }
    for(int j=nn-1;j>=0;j--) for(int i=0;i<nn;i++){ double z=0; for(int k=0;k<=j;k++) z+=V[i][k]*H[k][j]; V[i][j]=z; }
    return 1;
}
/* vectors in rows, the largest eigenvalue first */
static int fit_eigen_sorted(int n, double M[FITN][FITN], double val[FITN], double vec[FITN][FITN]){
    double V[FITN][FITN], d[FITN]={0}, e[FITN]={0}; int at[FITN]; memset(V,0,sizeof V); if(!fit_eigen(n,M,V,d,e)) return 0;
    for(int i=0;i<n;i++){ int j=i; for(;j>0 && d[at[j-1]]<d[i];j--) at[j]=at[j-1]; at[j]=i; } for(int i=0;i<n;i++){ val[i]=d[at[i]]; for(int k=0;k<n;k++) vec[i][k]=V[k][at[i]]; } return 1;
}
static double fit_det(int n, double A[FITN][FITN]){ double M[FITN][FITN], r=1; memcpy(M,A,sizeof M); for(int i=0;i<n;i++){ int k=i; for(int j=i+1;j<n;j++) if(fabs(M[j][i])>fabs(M[k][i])) k=j; if(fabs(M[k][i])<DBL_EPSILON*100) return 0; if(k!=i){ for(int j=i;j<n;j++){ double t=M[i][j]; M[i][j]=M[k][j]; M[k][j]=t; } r=-r; } r*=M[i][i]; for(int j=i+1;j<n;j++){ double f=M[j][i]/M[i][i]; for(int c=i;c<n;c++) M[j][c]-=f*M[i][c]; } } return r; }
/* least squares |A x - b| of the smallest x: singular values by one-sided rotations. A (rows of n) is lost; returns the singular values in w, the largest first */
static void fit_solve(lua_State *L, double *A, int m, int n, const double *b, double *x, double *w){
    double V[FITN][FITN]; for(int i=0;i<n;i++) for(int j=0;j<n;j++) V[i][j]=i==j;
    for(int turn=0;turn<60;turn++){ check_stop(L,0); int moved=0; for(int p=0;p<n-1;p++) for(int q=p+1;q<n;q++){ double a=0, c=0, g=0; for(int i=0;i<m;i++){ check_stop(L,i); double u=A[i*n+p], v=A[i*n+q]; a+=u*u; c+=v*v; g+=u*v; } if(fabs(g)<=DBL_EPSILON*sqrt(a*c)) continue; moved=1;
        double z=(c-a)/(2*g), t=(z>=0?1:-1)/(fabs(z)+sqrt(1+z*z)), k=1/sqrt(1+t*t), s=k*t; for(int i=0;i<m;i++){ check_stop(L,i); double u=A[i*n+p], v=A[i*n+q]; A[i*n+p]=k*u-s*v; A[i*n+q]=s*u+k*v; } for(int i=0;i<n;i++){ double u=V[i][p], v=V[i][q]; V[i][p]=k*u-s*v; V[i][q]=s*u+k*v; } } if(!moved) break; }
    double s[FITN], sum=0, cut; for(int j=0;j<n;j++){ s[j]=0; for(int i=0;i<m;i++) s[j]+=A[i*n+j]*A[i*n+j]; s[j]=sqrt(s[j]); sum+=s[j]; x[j]=0; } cut=sum*DBL_EPSILON*2;
    for(int j=0;j<n;j++) if(s[j]>cut){ double u=0; for(int i=0;i<m;i++) u+=A[i*n+j]*b[i]; u/=s[j]*s[j]; for(int i=0;i<n;i++) x[i]+=V[i][j]*u; }
    for(int i=0;i<n;i++){ int j=i; for(;j>0 && w[j-1]<s[i];j--) w[j]=w[j-1]; w[j]=s[i]; }
}
typedef struct { float cx, cy, w, h, angle; } FitBox;
static void fit_turn(FitBox *o){ float t=o->w; o->w=o->h; o->h=t; }
static GP fit_nudge(int i, float eps){ GP o; o.x=(float)((i&1)*2-1)*eps; o.y=(float)((i&2)-1)*eps; return o; }
/* fitEllipseNoDirect: A - E by least squares, the centre from them, A - C again round that centre. room: 6 numbers a point */
static FitBox fit_plain(lua_State *L, const GP *p, int n, double *A){
    float cx=0, cy=0; double s=0, g[5]={0}, rp[5]={0}, w[5]={0}, *b=A+5*(size_t)n, t; FitBox o={0,0,0,0,0}; for(int i=0;i<n;i++){ cx+=p[i].x; cy+=p[i].y; } cx/=(float)n; cy/=(float)n;
    for(int i=0;i<n;i++) s+=fabs((double)(p[i].x-cx))+fabs((double)(p[i].y-cy)); const double scale=100./(s>FLT_EPSILON?s:FLT_EPSILON); float eps=0;
    for(int turn=0;turn<2;turn++){
        for(int i=0;i<n;i++){ check_stop(L,i); GP d=fit_nudge(i,eps); double x=(p[i].x+d.x-cx)*scale, y=(p[i].y+d.y-cy)*scale, *a=A+5*(size_t)i; b[i]=10000; a[0]=-x*x; a[1]=-y*y; a[2]=-x*y; a[3]=x; a[4]=y; }
        fit_solve(L,A,n,5,b,g,w); if(turn || !(w[0]*FLT_EPSILON>w[4])) break; eps=(float)(s/(n*2)*1e-3);
    }
    double c[4]={2*g[0],g[2],g[2],2*g[1]}, r[2]={g[3],g[4]}, z[2]; fit_solve(L,c,2,2,r,rp,z);
    for(int i=0;i<n;i++){ check_stop(L,i); GP d=fit_nudge(i,eps); double x=(p[i].x+d.x-cx)*scale-rp[0], y=(p[i].y+d.y-cy)*scale-rp[1]; b[i]=1; A[3*i]=x*x; A[3*i+1]=y*y; A[3*i+2]=x*y; } fit_solve(L,A,n,3,b,g,w);
    rp[4]=-0.5*atan2(g[2],g[1]-g[0]); t=fabs(g[2])>1e-8?g[2]/sin(-2*rp[4]):g[1]-g[0]; rp[2]=fabs(g[0]+g[1]-t); if(rp[2]>1e-8) rp[2]=sqrt(2/rp[2]); rp[3]=fabs(g[0]+g[1]+t); if(rp[3]>1e-8) rp[3]=sqrt(2/rp[3]);
    o.cx=(float)(rp[0]/scale)+cx; o.cy=(float)(rp[1]/scale)+cy; o.w=(float)(rp[2]*2/scale); o.h=(float)(rp[3]*2/scale); if(o.w>o.h){ fit_turn(&o); o.angle=(float)(90+rp[4]*180/FIT_PI); } if(o.angle<-180) o.angle+=360; if(o.angle>360) o.angle-=360; return o;
}
static void fit_moments(lua_State *L, const GP *p, int n, double cx, double cy, double scale, float eps, int single, double D[6][6]){
    memset(D,0,36*sizeof(double)); for(int i=0;i<n;i++){ check_stop(L,i); GP d=fit_nudge(i,eps); double x, y; if(single){ x=(p[i].x-(float)cx)*scale; y=(p[i].y-(float)cy)*scale; } else { x=(p[i].x+d.x-cx)*scale; y=(p[i].y+d.y-cy)*scale; }
        const double v[6]={x*x,x*y,y*y,x,y,1}; for(int a=0;a<6;a++) for(int b=a;b<6;b++) D[a][b]+=v[a]*v[b]; }
    for(int a=0;a<6;a++) for(int b=0;b<6;b++) D[a][b]=b<a?D[b][a]:D[a][b]*(1.0/n);
}
/* centre, axes and angle of the conic v[0] x^2 + v[1] xy + v[2] y^2 + q[0] x + q[1] y + q[2] */
static FitBox fit_axes(const double *v, const double *q, double scale, double cx, double cy, int ams){
    double u1=v[2]*q[0]*q[0]-v[1]*q[0]*q[1]+v[0]*q[1]*q[1]+v[1]*v[1]*q[2], u2=v[0]*v[2]*q[2], l1=sqrt(v[1]*v[1]+(v[0]-v[2])*(v[0]-v[2])), l2=v[0]+v[2], l3=v[1]*v[1]-4*v[0]*v[2], p1=2*v[2]*q[0]-v[1]*q[1], p2=2*v[0]*q[1]-v[1]*q[0], th; FitBox o;
    double a=sqrt(2.)*sqrt((u1-4*u2)/((l1-l2)*l3))/scale, b=sqrt(2.)*sqrt(-1.0*((u1-4*u2)/((l1+l2)*l3)))/scale; th=v[1]==0?(v[0]<v[2]?0:FIT_PI/2):FIT_PI/2+0.5*atan2(v[1],v[0]-v[2]);
    o.cx=(float)(p1/l3/scale+cx); o.cy=(float)(p2/l3/scale+cy); o.w=(float)(2*a); o.h=(float)(2*b); if(o.w>o.h){ fit_turn(&o); o.angle=ams?(float)(90+th*180/FIT_PI):(float)fmod(90+th*180/FIT_PI,180); } else o.angle=(float)fmod(th*180/FIT_PI,180); return o;
}
static FitBox fit_direct(lua_State *L, const GP *p, int n, double *work){                 /* fitEllipseDirect: least squares under 4ac - b^2 > 0 */
    double cx=0, cy=0, s=0, D[6][6], T[3][3], Ts=0, M[FITN][FITN]={{0}}; for(int i=0;i<n;i++){ cx+=p[i].x; cy+=p[i].y; } cx/=n; cy/=n; for(int i=0;i<n;i++) s+=fabs(p[i].x-cx)+fabs(p[i].y-cy); const double scale=100./(s>FLT_EPSILON?s:FLT_EPSILON); float eps=0; int turn=0;
    for(;turn<2;turn++){
        fit_moments(L,p,n,cx,cy,scale,eps,0,D);
#define FD D
        for(int k=0;k<3;k++){ const double *q=D[k];
            T[0][k]=q[5]*FD[3][5]*FD[4][4]-q[5]*FD[3][4]*FD[4][5]-q[4]*FD[3][5]*FD[5][4]+q[3]*FD[4][5]*FD[5][4]+q[4]*FD[3][4]*FD[5][5]-q[3]*FD[4][4]*FD[5][5];
            T[1][k]=q[5]*FD[3][3]*FD[4][5]-q[5]*FD[3][5]*FD[4][3]+q[4]*FD[3][5]*FD[5][3]-q[3]*FD[4][5]*FD[5][3]-q[4]*FD[3][3]*FD[5][5]+q[3]*FD[4][3]*FD[5][5];
            T[2][k]=q[5]*FD[3][4]*FD[4][3]-q[5]*FD[3][3]*FD[4][4]-q[4]*FD[3][4]*FD[5][3]+q[3]*FD[4][4]*FD[5][3]+q[4]*FD[3][3]*FD[5][4]-q[3]*FD[4][3]*FD[5][4]; }
        Ts=-(FD[3][5]*FD[4][4]*FD[5][3])+FD[3][4]*FD[4][5]*FD[5][3]+FD[3][5]*FD[4][3]*FD[5][4]-FD[3][3]*FD[4][5]*FD[5][4]-FD[3][4]*FD[4][3]*FD[5][5]+FD[3][3]*FD[4][4]*FD[5][5];
#undef FD
        if(Ts==0){ eps=(float)(s/(n*2)*1e-2); continue; }
        for(int k=0;k<3;k++){ double r[3]; for(int a=0;a<3;a++) r[a]=(D[a][3]*T[0][k]+D[a][4]*T[1][k]+D[a][5]*T[2][k])/Ts; M[0][k]=k==0?(D[2][0]+r[2])/2:(D[2][k]+r[2])/2; M[1][k]=-D[1][k]-r[1]; M[2][k]=(D[0][k]+r[0])/2; }
        if(fabs(fit_det(3,M))>1.0e-10) break; eps=(float)(s/(n*2)*1e-2);
    }
    double val[FITN], e[FITN][FITN]; if(turn==2 || !fit_eigen_sorted(3,M,val,e)) return fit_plain(L,p,n,work);
    double c[3]; for(int i=0;i<3;i++) c[i]=4*e[i][0]*e[i][2]-e[i][1]*e[i][1]; int i=c[0]<c[1]?(c[1]<c[2]?2:1):c[0]<c[2]?2:0; double k=sqrt(e[i][0]*e[i][0]+e[i][1]*e[i][1]+e[i][2]*e[i][2]); if((e[i][0]<0?-1:1)*(e[i][1]<0?-1:1)*(e[i][2]<0?-1:1)<=0) k=-k;
    double v[3]={e[i][0]/k,e[i][1]/k,e[i][2]/k}, q[3]; for(int a=0;a<3;a++) q[a]=(T[a][0]*v[0]+T[a][1]*v[1]+T[a][2]*v[2])/Ts; return fit_axes(v,q,scale,cx,cy,0);
}
static FitBox fit_ams(lua_State *L, const GP *p, int n, double *work){                    /* fitEllipseAMS: approximate mean square distance (Taubin) */
    float cx=0, cy=0; double s=0, D[6][6], M[FITN][FITN]; for(int i=0;i<n;i++){ cx+=p[i].x; cy+=p[i].y; } cx/=(float)n; cy/=(float)n; for(int i=0;i<n;i++) s+=fabs((double)(p[i].x-cx))+fabs((double)(p[i].y-cy)); const double scale=100./(s>FLT_EPSILON?s:FLT_EPSILON);
    fit_moments(L,p,n,cx,cy,scale,0,1,D); const double A=D[0][5], B=D[1][5], C=D[2][5], nm=C*(A+C)-B*B, dm=4*(A+C)*(A*C-B*B), hm=2*(A+C)*(A*C-B*B);
    if(dm==0 || hm==0) return fit_plain(L,p,n,work);
    M[0][0]=((-D[0][0]+D[0][2]+A*A)*(B*B)+(-2*D[0][1]*B+A*(D[0][0]-A*A+B*B))*C+(D[0][0]-A*A)*(C*C))/dm;
    M[0][1]=((B*B)*(-D[0][1]+D[1][2]+A*B)+(D[0][1]*A-(A*A+2*D[1][1])*B+B*B*B)*C+(D[0][1]-A*B)*(C*C))/dm;
    M[0][2]=(-2*D[1][2]*B*C-A*(C*C)*(A+C)+D[0][2]*nm+(B*B)*(D[2][2]+C*(A+C)))/dm;
    M[0][3]=(B*(B*D[2][3]-2*D[1][3]*C)+D[0][3]*nm)/dm; M[0][4]=(B*(B*D[2][4]-2*D[1][4]*C)+D[0][4]*nm)/dm;
    M[1][0]=(-(D[0][2]*A*B)+(2*D[0][1]*A-D[0][0]*B)*C)/hm; M[1][1]=(-(D[0][1]*B*C)+A*(-(D[1][2]*B)+2*D[1][1]*C))/hm; M[1][2]=(-(D[0][2]*B*C)+A*(-(B*D[2][2])+2*D[1][2]*C))/hm;
    M[1][3]=(-(D[0][3]*B*C)+A*(-(B*D[2][3])+2*D[1][3]*C))/hm; M[1][4]=(-(D[0][4]*B*C)+A*(-(B*D[2][4])+2*D[1][4]*C))/hm;
    M[2][0]=(-2*D[0][1]*A*B+(D[0][0]+A*A)*(B*B)+A*(-(A*A)+B*B)*C-(A*A)*(C*C)+D[0][2]*(-(B*B)+A*(A+C)))/dm;
    M[2][1]=((A*A)*(D[1][2]-B*C)+(B*B)*(D[0][1]-D[1][2]+B*C)+A*(D[1][2]*C+B*(-2*D[1][1]+B*B-C*C)))/dm;
    M[2][2]=((A*A)*(D[2][2]-C*C)+(B*B)*(D[0][2]-D[2][2]+C*C)+A*(-2*D[1][2]*B+C*(B*B+D[2][2]-C*C)))/dm;
    M[2][3]=((B*B)*(D[0][3]-D[2][3])+(A*A)*D[2][3]+A*(-2*D[1][3]*B+D[2][3]*C))/dm; M[2][4]=((B*B)*(D[0][4]-D[2][4])+(A*A)*D[2][4]+A*(-2*D[1][4]*B+D[2][4]*C))/dm;
    for(int k=0;k<5;k++){ M[3][k]=D[k<3?k:3][k<3?3:k]; M[4][k]=D[k][4]; }
    double val[FITN], e[FITN][FITN]; if(!(fabs(fit_det(5,M))>1.0e-10) || !fit_eigen_sorted(5,M,val,e)) return fit_plain(L,p,n,work);
    int at=0; double low=0, len=0; for(int i=0;i<5;i++){ double r=0; for(int k=0;k<5;k++) r+=e[i][k]*e[i][k]; r=sqrt(r); if(!i || val[i]*r<low){ at=i; low=val[i]*r; len=r; } }
    double v[5]; for(int k=0;k<5;k++) v[k]=e[at][k]/len; const double q[3]={v[3],v[4],-v[0]*A-v[1]*B-v[2]*C}, bound=(-(v[2]*(q[0]*q[0]))+v[1]*q[0]*q[1]-v[0]*(q[1]*q[1]))/(v[1]*v[1]-4*v[0]*v[2]), mid=v[1]*v[1]/(4*v[0]);
    if((v[0]<0 && v[2]<mid && q[2]>bound) || (v[0]>0 && v[2]>mid && q[2]<bound)) return fit_axes(v,q,scale,cx,cy,1); return fit_direct(L,p,n,work);
}
static int k_ellipse(lua_State *L){                                         /* ({ x, y, ... }, 0 plain | 1 direct | 2 ams) -> centre x, y, width, height, angle */
    int n, how=(int)luaL_optinteger(L,2,0); if(lua_rawlen(L,1)/2 > MAT_BUDGET/(sizeof(GP)+6*sizeof(double))) return luaL_error(L,"image.cv.ellipse: too large");
    check_stop(L,0);
    GP *p=g_points(L,1,&n); if(n<5) return luaL_error(L,"There should be at least 5 points to fit the ellipse");
    double *work=room(L,6*(size_t)n);
    FitBox o=how==2?fit_ams(L,p,n,work):how==1 || n==5?fit_direct(L,p,n,work):fit_plain(L,p,n,work);
    lua_pushnumber(L,o.cx); lua_pushnumber(L,o.cy); lua_pushnumber(L,o.w); lua_pushnumber(L,o.h); lua_pushnumber(L,o.angle); return 5;
}

/* ---------- phase_correlate ---------- */
static int fit_dft_size(int n){ for(;;n++){ int r=n; while(r%2==0) r/=2; while(r%3==0) r/=3; while(r%5==0) r/=5; if(r==1) return n; } }      /* getOptimalDFTSize */
/* n = 2^a 3^b 5^c complex numbers of v, `step` apart; out: scratch of n. dir -1 forwards, 1 back, without a scale */
static void fit_dft(lua_State *L, const double *v, size_t step, double *out, int n, int dir, const double *tw, int turn){
    if(n==1){ out[0]=v[0]; out[1]=v[1]; return; } int r=n%2==0?2:n%3==0?3:5, m=n/r; for(int i=0;i<r;i++) fit_dft(L,v+2*step*(size_t)i,step*(size_t)r,out+2*(size_t)(i*m),m,dir,tw,turn*r);
    for(int k=0;k<m;k++){ if(m>=1024) check_stop(L,k); double a[10]; for(int i=0;i<r;i++){ const double *t=tw+2*(size_t)(i*k*turn), *q=out+2*(size_t)(i*m+k); double c=t[0], s=dir*t[1]; a[2*i]=q[0]*c-q[1]*s; a[2*i+1]=q[0]*s+q[1]*c; }
        for(int j=0;j<r;j++){ double x=0, y=0; for(int i=0;i<r;i++){ const double *t=tw+2*(size_t)((i*j%r)*m*turn); double c=t[0], s=dir*t[1]; x+=a[2*i]*c-a[2*i+1]*s; y+=a[2*i]*s+a[2*i+1]*c; } double *q=out+2*(size_t)(j*m+k); q[0]=x; q[1]=y; } }
}
static double *fit_circle(lua_State *L, int n){ double *t=room(L,2*(size_t)n); for(int i=0;i<n;i++){ check_stop(L,i); double a=2*FIT_PI*i/n; t[2*i]=cos(a); t[2*i+1]=sin(a); } return t; }
static void fit_dft2(lua_State *L, double *v, int w, int h, const double *tw, const double *th, double *line, int dir){
    for(int y=0;y<h;y++){ check_stop(L,y); double *r=v+2*(size_t)y*(size_t)w; fit_dft(L,r,1,line,w,dir,tw,1); memcpy(r,line,2*(size_t)w*sizeof(double)); }
    for(int x=0;x<w;x++){ check_stop(L,x); double *c=v+2*x; fit_dft(L,c,(size_t)w,line,h,dir,th,1); for(int y=0;y<h;y++){ check_stop(L,y); c[2*(size_t)y*(size_t)w]=line[2*y]; c[2*(size_t)y*(size_t)w+1]=line[2*y+1]; } }
}
static int k_phase(lua_State *L){                                           /* (a, b, window) -> x, y, response */
    Mat *a=mat(L,1), *b=mat(L,2), *k=lua_isnoneornil(L,3)?NULL:mat(L,3); if(a->ch!=1 || b->ch!=1 || a->rows!=b->rows || a->cols!=b->cols || (k && (k->ch!=1 || k->rows!=a->rows || k->cols!=a->cols))) return luaL_error(L,"image.cv.phase_correlate: matrices of one channel and the same size expected");
    if(a->rows>1<<24 || a->cols>1<<24) return luaL_error(L,"image.cv.phase_correlate: too large");
    const int w=fit_dft_size(a->cols), h=fit_dft_size(a->rows); const size_t n=(size_t)w*(size_t)h; if(4*n+2*(size_t)(w+h+(w>h?w:h)) > MAT_BUDGET/sizeof(double)) return luaL_error(L,"image.cv.phase_correlate: too large"); const double eps=a->type==F64?DBL_EPSILON:FLT_EPSILON;
    check_stop(L,0);
    double *v=room(L,2*n), *c=room(L,2*n), *line=room(L,2*(size_t)(w>h?w:h)), *tw=fit_circle(L,w), *th=fit_circle(L,h); memset(v,0,2*n*sizeof(double));      /* both pictures in one transform: they are real */
    for(int y=0;y<a->rows;y++) for(int x=0;x<a->cols;x++){ check_stop(L,x); double f=k?get_at(k,y,x,0):1, *q=v+2*((size_t)y*(size_t)w+(size_t)x); q[0]=get_at(a,y,x,0)*f; q[1]=get_at(b,y,x,0)*f; }
    fit_dft2(L,v,w,h,tw,th,line,-1);
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ check_stop(L,x); size_t i=(size_t)y*(size_t)w+(size_t)x, j=(size_t)((h-y)%h)*(size_t)w+(size_t)((w-x)%w); double p=v[2*i], q=v[2*i+1], r=v[2*j], s=v[2*j+1], ar=(p+r)/2, ai=(q-s)/2, br=(q+s)/2, bi=(r-p)/2, re=ar*br+ai*bi, im=ai*br-ar*bi, m=sqrt(re*re+im*im);
        if(i==j){ c[2*i]=re/(fabs(re)+eps); c[2*i+1]=0; } else { double d=m*m+eps; c[2*i]=re*m/d; c[2*i+1]=im*m/d; } }
    fit_dft2(L,c,w,h,tw,th,line,1); const int ox=(w>>1)+(w&1), oy=(h>>1)+(h&1);      /* the middle of the frame is no shift */
#define AT(X,Y) c[2*((size_t)(((Y)+oy)%h)*(size_t)w+(size_t)(((X)+ox)%w))]
    int px=0, py=0; float top=(float)AT(0,0); for(int y=0;y<h;y++) for(int x=0;x<w;x++){ check_stop(L,x); if((float)AT(x,y)>top){ top=(float)AT(x,y); px=x; py=y; } }
    double sx=0, sy=0, s=0; for(int y=py-2;y<=py+2;y++) for(int x=px-2;x<=px+2;x++) if(x>=0 && y>=0 && x<w && y<h){ double z=AT(x,y); sx+=x*z; sy+=y*z; s+=z; }
#undef AT
    lua_pushnumber(L,w/2.0-sx/(s+DBL_EPSILON)); lua_pushnumber(L,h/2.0-sy/(s+DBL_EPSILON)); lua_pushnumber(L,s/(double)n); return 3;
}
