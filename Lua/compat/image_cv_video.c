/* Natives of the group video of image.cv (Lua side: image_cv_video.lua). A port to C of the algorithms of OpenCV 3.4.20's module video (BSD 3-clause; licence and provenance in
   third_party/opencv-video/): lkpyramid.cpp, ecc.cpp, optflowgf.cpp, bgfg_gaussmix2.cpp, bgfg_KNN.cpp, with the parts of imgproc and core they call (pyrDown, GaussianBlur, resize, warpAffine,
   warpPerspective, invert, randu), step by step in the same order and with the same fixed point numbers, because the original answers with that library and a script compares the numbers.
   Where the library has a path for the phone's vector unit that sums in another order (the sums of the Lucas-Kanade window, the dot product), that order is followed. */
#include "compat.h"
#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* The matrix of image_cv.c, as it lays it out. */
#include "image_cv_view.h"
enum { U8, S8, U16, S16, S32, F32, F64 };
static Mat *mat(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,"cv.mat"); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); if(m->rows<1 || m->cols<1) luaL_argerror(L,i,"the cv.mat has no elements"); return m; }
extern int moc_img_stop(void);                                               /* the script was asked to stop */
extern void moc_native_grew(lua_State *L, size_t n);                          /* AutoBridge.c */
extern size_t moc_native_room(void);
static void *room(lua_State *L, size_t n){ luaL_checkstack(L,4,"image.cv.video"); return lua_newuserdatauv(L,n?n:1,0); }      /* scratch, collected later */
static void stop_check(lua_State *L){ if(moc_img_stop()) luaL_error(L,"stopped"); }
/* the same where a row can be a lot of work: `done` adds up the steps since the last look */
static void toil(lua_State *L, double *done, double steps){ if((*done+=steps)>=3e7){ *done=0; stop_check(L); } }
static int refl(int p, int n){ if((unsigned)p<(unsigned)n) return p; if(n==1) return 0; int t=2*n-2; p%=t; if(p<0) p+=t; return p<n?p:t-p; }      /* BORDER_REFLECT_101 */
static int rnd(double v){ return v>=2147483647.0?INT_MAX:v<=-2147483648.0?INT_MIN:(int)lrint(v); }                       /* cvRound / saturate_cast<int> */
static int flr(double v){ if(!(v>-2147483648.0 && v<2147483647.0)) return v>0?INT_MAX:INT_MIN; int i=(int)v; return i-(v<i); }
static int descale(int v, int n){ return (v+(1<<(n-1)))>>n; }
static const float *f32(const Mat *m){ return (const float*)(const void*)m->data; }

/* ---------- calcOpticalFlowPyrLK ---------- */
typedef struct { int w, h; unsigned char *core, *pad; } Level;              /* core: w x h; pad: (w + 2 ww) x (h + 2 wh), the picture mirrored around it */
static void lk_pad(lua_State *L, Level *v, int cn, int ww, int wh){
    double done=0; int W=v->w+2*ww; v->pad=(unsigned char*)room(L,(size_t)W*(size_t)(v->h+2*wh)*(size_t)cn);
    for(int y=-wh;y<v->h+wh;y++){ const unsigned char *s=v->core+(size_t)refl(y,v->h)*(size_t)v->w*(size_t)cn; unsigned char *d=v->pad+(size_t)(y+wh)*(size_t)W*(size_t)cn; toil(L,&done,W);
        for(int x=-ww;x<v->w+ww;x++) memcpy(d+(size_t)(x+ww)*(size_t)cn,s+(size_t)refl(x,v->w)*(size_t)cn,(size_t)cn); }
}
static void pyr_down(lua_State *L, const Level *s, Level *d, int cn){
    static const int K[5]={1,4,6,4,1}; double done=0;
    for(int y=0;y<d->h;y++) for(int x=0;x<d->w;x++) for(int c=0;c<cn;c++){ int sum=0;
        for(int j=0;j<5;j++){ const unsigned char *r=s->core+(size_t)refl(2*y+j-2,s->h)*(size_t)s->w*(size_t)cn; int t=0; for(int i=0;i<5;i++) t+=K[i]*r[refl(2*x+i-2,s->w)*cn+c]; sum+=K[j]*t; }
        d->core[((size_t)y*(size_t)d->w+(size_t)x)*(size_t)cn+(size_t)c]=(unsigned char)((sum+128)>>8); if(!c) toil(L,&done,30.0*cn); }
}
/* -> number of the last level; lv[0 .. that] */
static int lk_pyramid(lua_State *L, const Mat *m, Level *lv, int ww, int wh, int max_level){
    int cn=m->ch, w=m->cols, h=m->rows;
    for(int level=0;level<=max_level;level++){
        lv[level].w=w; lv[level].h=h;
        if(level==0) lv[0].core=m->data; else { lv[level].core=(unsigned char*)room(L,(size_t)w*(size_t)h*(size_t)cn); pyr_down(L,&lv[level-1],&lv[level],cn); }
        lk_pad(L,&lv[level],cn,ww,wh);
        w=(w+1)/2; h=(h+1)/2; if(w<=ww || h<=wh) return level;
    }
    return max_level;
}
/* d: (w + 2 ww) x (h + 2 wh) pairs (dx, dy) for each channel, zero around the picture */
static void scharr(const Level *v, int cn, int ww, int wh, short *d, int *t0, int *t1){
    int w=v->w, h=v->h, W=w+2*ww, n=w*cn; memset(d,0,sizeof(short)*(size_t)W*(size_t)(h+2*wh)*(size_t)cn*2);
    for(int y=0;y<h;y++){
        const unsigned char *s0=v->core+(size_t)refl(y-1,h)*(size_t)n, *s1=v->core+(size_t)y*(size_t)n, *s2=v->core+(size_t)refl(y+1,h)*(size_t)n; short *o=d+((size_t)(y+wh)*(size_t)W+(size_t)ww)*(size_t)cn*2;
        for(int x=0;x<n;x++){ t0[x+cn]=(short)((s0[x]+s2[x])*3+s1[x]*10); t1[x+cn]=(short)(s2[x]-s0[x]); }
        int x0=(w>1?1:0)*cn, x1=(w>1?w-2:0)*cn;
        for(int k=0;k<cn;k++){ t0[k]=t0[cn+x0+k]; t0[cn+n+k]=t0[cn+x1+k]; t1[k]=t1[cn+x0+k]; t1[cn+n+k]=t1[cn+x1+k]; }
        for(int x=0;x<n;x++){ o[x*2]=(short)(t0[x+2*cn]-t0[x]); o[x*2+1]=(short)((t1[x+2*cn]+t1[x])*3+t1[x+cn]*10); }
    }
}
/* (previous, next: uint8 of one size, points { x1, y1, ... }, window width, height, levels, iterations, epsilon, flags (4: start from `initial`, 8: errors are the smallest eigenvalues), threshold[, initial])
   -> points { x1, y1, ... }, { found, ... }, { error, ... } */
static int v_lk(lua_State *L){
    Mat *I0=mat(L,1), *J0=mat(L,2); luaL_checktype(L,3,LUA_TTABLE);
    int ww=(int)luaL_checkinteger(L,4), wh=(int)luaL_checkinteger(L,5), max_level=(int)luaL_checkinteger(L,6), max_count=(int)luaL_checkinteger(L,7), flags=(int)luaL_checkinteger(L,9);
    double eps=luaL_checknumber(L,8); float min_eig=(float)luaL_checknumber(L,10);
    int n=(int)(lua_rawlen(L,3)/2), cn=I0->ch, cn2=cn*2;
    if(I0->type!=U8 || J0->type!=U8 || I0->rows!=J0->rows || I0->cols!=J0->cols || J0->ch!=cn || ww<3 || wh<3 || ww>1024 || wh>1024 || max_level<0 || max_level>30) return luaL_error(L,"image.cv.video: invalid optical flow input");
    if((flags&4) && (!lua_istable(L,11) || (int)(lua_rawlen(L,11)/2)!=n)) return luaL_error(L,"image.cv.video: invalid initial points");
    float *prev=(float*)room(L,sizeof(float)*(size_t)(n*5+1)), *next=prev+2*n, *err=next+2*n; unsigned char *status=(unsigned char*)room(L,(size_t)n+1);
    for(int i=0;i<2*n;i++){ lua_rawgeti(L,3,i+1); prev[i]=(float)lua_tonumber(L,-1); lua_pop(L,1); next[i]=0; if(flags&4){ lua_rawgeti(L,11,i+1); next[i]=(float)lua_tonumber(L,-1); lua_pop(L,1); } }
    for(int i=0;i<n;i++){ status[i]=1; err[i]=0; }
    if(n){
        Level *pi=(Level*)room(L,sizeof(Level)*(size_t)(max_level+1)*2), *pj=pi+max_level+1;
        max_level=lk_pyramid(L,I0,pi,ww,wh,max_level); max_level=lk_pyramid(L,J0,pj,ww,wh,max_level);
        max_count=max_count<0?0:max_count>100?100:max_count; eps=eps<0?0:eps>10?10:eps; eps*=eps;
        size_t full=(size_t)(I0->cols+2*ww)*(size_t)(I0->rows+2*wh)*(size_t)cn2;
        short *deriv=(short*)room(L,sizeof(short)*full), *win=(short*)room(L,sizeof(short)*(size_t)ww*(size_t)wh*(size_t)(cn+cn2)), *dwin=win+(size_t)ww*(size_t)wh*(size_t)cn;
        int *t0=(int*)room(L,sizeof(int)*(size_t)(I0->cols+2)*(size_t)cn*2), *t1=t0+(size_t)(I0->cols+2)*(size_t)cn;
        const float halfx=(float)(ww-1)*0.5f, halfy=(float)(wh-1)*0.5f, FLT_SCALE=1.f/(1<<20); const int wn=ww*cn; double done=0;
        for(int level=max_level;level>=0;level--){
            stop_check(L);
            const Level *li=&pi[level], *lj=&pj[level]; int cols=li->w, rows=li->h, W=cols+2*ww, stepI=W*cn, dstep=W*cn2;
            scharr(li,cn,ww,wh,deriv,t0,t1);
            const unsigned char *I=li->pad+((size_t)wh*(size_t)W+(size_t)ww)*(size_t)cn, *J=lj->pad+((size_t)wh*(size_t)W+(size_t)ww)*(size_t)cn; const short *D=deriv+((size_t)wh*(size_t)W+(size_t)ww)*(size_t)cn2;
            for(int p=0;p<n;p++){
                if(!(p&255)) stop_check(L);
                float px=prev[2*p]*(float)(1./(1<<level)), py=prev[2*p+1]*(float)(1./(1<<level)), nx, ny;
                if(level==max_level){ if(flags&4){ nx=next[2*p]*(float)(1./(1<<level)); ny=next[2*p+1]*(float)(1./(1<<level)); } else { nx=px; ny=py; } }
                else { nx=next[2*p]*2.f; ny=next[2*p+1]*2.f; }
                next[2*p]=nx; next[2*p+1]=ny;
                px-=halfx; py-=halfy; int ipx=flr(px), ipy=flr(py);
                if(!(px==px && py==py) || ipx<-ww || ipx>=cols || ipy<-wh || ipy>=rows){ if(level==0){ status[p]=0; err[p]=0; } continue; }
                float a=px-(float)ipx, b=py-(float)ipy;
                int iw00=rnd((1.f-a)*(1.f-b)*(1<<14)), iw01=rnd(a*(1.f-b)*(1<<14)), iw10=rnd((1.f-a)*b*(1<<14)), iw11=(1<<14)-iw00-iw01-iw10;
                float iA11=0, iA12=0, iA22=0, nA11[4]={0,0,0,0}, nA12[4]={0,0,0,0}, nA22[4]={0,0,0,0};
                for(int y=0;y<wh;y++){
                    const unsigned char *src=I+(ptrdiff_t)(y+ipy)*stepI+(ptrdiff_t)ipx*cn; const short *dsrc=D+(ptrdiff_t)(y+ipy)*dstep+(ptrdiff_t)ipx*cn2; short *Ip=win+(size_t)y*(size_t)wn, *dIp=dwin+(size_t)y*(size_t)wn*2;
                    for(int x=0;x<wn;x++,dsrc+=2,dIp+=2){
                        int ival=descale(src[x]*iw00+src[x+cn]*iw01+src[x+stepI]*iw10+src[x+stepI+cn]*iw11,9);
                        int ix=descale(dsrc[0]*iw00+dsrc[cn2]*iw01+dsrc[dstep]*iw10+dsrc[dstep+cn2]*iw11,14), iy=descale(dsrc[1]*iw00+dsrc[cn2+1]*iw01+dsrc[dstep+1]*iw10+dsrc[dstep+cn2+1]*iw11,14);
                        Ip[x]=(short)ival; dIp[0]=(short)ix; dIp[1]=(short)iy;
                        if(x<(wn&~3)){ nA11[x&3]+=(float)(ix*ix); nA12[x&3]+=(float)(ix*iy); nA22[x&3]+=(float)(iy*iy); }      /* four at a time in four sums, the rest of a row in the fifth */
                        else { iA11+=(float)(ix*ix); iA12+=(float)(ix*iy); iA22+=(float)(iy*iy); }
                    }
                }
                iA11+=nA11[0]+nA11[1]+nA11[2]+nA11[3]; iA12+=nA12[0]+nA12[1]+nA12[2]+nA12[3]; iA22+=nA22[0]+nA22[1]+nA22[2]+nA22[3];
                float A11=iA11*FLT_SCALE, A12=iA12*FLT_SCALE, A22=iA22*FLT_SCALE, Dt=A11*A22-A12*A12, mine=(A22+A11-sqrtf((A11-A22)*(A11-A22)+4.f*A12*A12))/(float)(2*ww*wh);
                if(flags&8) err[p]=mine;
                if(mine<min_eig || Dt<FLT_EPSILON){ if(level==0) status[p]=0; continue; }
                Dt=1.f/Dt; nx-=halfx; ny-=halfy; float pdx=0, pdy=0;
                for(int j=0;j<max_count;j++){
                    toil(L,&done,(double)wn*wh*3);
                    int inx=flr(nx), iny=flr(ny);
                    if(!(nx==nx && ny==ny) || inx<-ww || inx>=cols || iny<-wh || iny>=rows){ if(level==0) status[p]=0; break; }
                    a=nx-(float)inx; b=ny-(float)iny;
                    iw00=rnd((1.f-a)*(1.f-b)*(1<<14)); iw01=rnd(a*(1.f-b)*(1<<14)); iw10=rnd((1.f-a)*b*(1<<14)); iw11=(1<<14)-iw00-iw01-iw10;
                    float ib1=0, ib2=0, nB1[4]={0,0,0,0}, nB2[4]={0,0,0,0};
                    for(int y=0;y<wh;y++){
                        const unsigned char *Jp=J+(ptrdiff_t)(y+iny)*stepI+(ptrdiff_t)inx*cn; const short *Ip=win+(size_t)y*(size_t)wn, *dIp=dwin+(size_t)y*(size_t)wn*2; int x=0;
#define DIFF(x) (descale(Jp[x]*iw00+Jp[(x)+cn]*iw01+Jp[(x)+stepI]*iw10+Jp[(x)+stepI+cn]*iw11,9)-Ip[x])
                        for(;x<=wn-8;x+=8) for(int k=0;k<4;k++){ int d0=DIFF(x+k), d1=DIFF(x+k+4); nB1[k]+=(float)(d0*dIp[(x+k)*2]+d1*dIp[(x+k+4)*2]); nB2[k]+=(float)(d0*dIp[(x+k)*2+1]+d1*dIp[(x+k+4)*2+1]); }
                        for(;x<wn;x++){ int d=DIFF(x); ib1+=(float)(d*dIp[x*2]); ib2+=(float)(d*dIp[x*2+1]); }
                    }
                    ib1+=nB1[0]+nB1[1]+nB1[2]+nB1[3]; ib2+=nB2[0]+nB2[1]+nB2[2]+nB2[3];
                    float b1=ib1*FLT_SCALE, b2=ib2*FLT_SCALE, dx=(A12*b2-A22*b1)*Dt, dy=(A12*b1-A11*b2)*Dt;
                    nx+=dx; ny+=dy; next[2*p]=nx+halfx; next[2*p+1]=ny+halfy;
                    if((double)dx*dx+(double)dy*dy<=eps) break;
                    if(j>0 && fabsf(dx+pdx)<0.01 && fabsf(dy+pdy)<0.01){ next[2*p]-=dx*0.5f; next[2*p+1]-=dy*0.5f; break; }
                    pdx=dx; pdy=dy;
                }
                if(status[p] && level==0 && !(flags&8)){
                    float qx=next[2*p]-halfx, qy=next[2*p+1]-halfy; int inx=flr(qx), iny=flr(qy);
                    if(!(qx==qx && qy==qy) || inx<-ww || inx>=cols || iny<-wh || iny>=rows){ status[p]=0; continue; }
                    a=qx-(float)inx; b=qy-(float)iny; iw00=rnd((1.f-a)*(1.f-b)*(1<<14)); iw01=rnd(a*(1.f-b)*(1<<14)); iw10=rnd((1.f-a)*b*(1<<14)); iw11=(1<<14)-iw00-iw01-iw10;
                    float e=0;
                    for(int y=0;y<wh;y++){ const unsigned char *Jp=J+(ptrdiff_t)(y+iny)*stepI+(ptrdiff_t)inx*cn; const short *Ip=win+(size_t)y*(size_t)wn; for(int x=0;x<wn;x++) e+=fabsf((float)DIFF(x)); }
#undef DIFF
                    err[p]=e*1.f/(float)(32*ww*cn*wh);
                }
            }
        }
    }
    lua_createtable(L,2*n,0); for(int i=0;i<2*n;i++){ lua_pushnumber(L,next[i]); lua_rawseti(L,-2,i+1); }
    lua_createtable(L,n,0); for(int i=0;i<n;i++){ lua_pushboolean(L,status[i]); lua_rawseti(L,-2,i+1); }
    lua_createtable(L,n,0); for(int i=0;i<n;i++){ lua_pushnumber(L,err[i]); lua_rawseti(L,-2,i+1); }
    return 3;
}

/* ---------- pieces of imgproc on single precision planes ---------- */
/* cv::getGaussianKernel(n, sigma, CV_32F) */
static void gauss_kernel(float *k, int n, double sigma){
    static const double T3[]={0.25,0.5,0.25}, T5[]={0.0625,0.25,0.375,0.25,0.0625}, T7[]={0.03125,0.109375,0.21875,0.28125,0.21875,0.109375,0.03125}, T9[]={4/256.,13/256.,30/256.,51/256.,60/256.,51/256.,30/256.,13/256.,4/256.};
    const double *t=sigma>0?NULL:n==3?T3:n==5?T5:n==7?T7:n==9?T9:NULL;
    if(n==1 && !(sigma>0)){ k[0]=1; return; }
    if(t){ for(int i=0;i<n;i++) k[i]=(float)t[i]; return; }
    double s=sigma>0?sigma:n*0.15+0.35, scale=-0.125/(s*s), sum=0; int h=(n-1)/2;
    for(int i=0,x=1-n;i<h;i++,x+=2){ double v=exp((double)(x*x)*scale); k[i]=0; sum+=v; }
    sum=sum*2+1; double mul=1/sum;
    for(int i=0,x=1-n;i<h;i++,x+=2){ double v=exp((double)(x*x)*scale)*mul; k[i]=k[n-1-i]=(float)v; }
    k[h]=(float)mul;
}
/* cv::sepFilter2D with one symmetric kernel of n taps for rows and columns; d may be s; tmp: w * h. A row of more than five taps is summed from its left end, a shorter one from its centre (the pair beside
   it first); a column always from its centre. */
static void blur_f32(lua_State *L, const float *s, float *d, int w, int h, const float *k, int n, float *tmp){
    int r=n/2; double done=0;
    for(int y=0;y<h;y++){ toil(L,&done,(double)w*n); const float *S=s+(size_t)y*(size_t)w; float *T=tmp+(size_t)y*(size_t)w;
        for(int x=0;x<w;x++){ float v; int in=x>=r && x<w-r;
#define TAP(j) (in?S[x+(j)]:S[refl(x+(j),w)])
            if(n>5){ v=k[0]*TAP(-r); for(int j=1;j<n;j++) v+=k[j]*TAP(j-r); }
            else if(n==1 || (x==w-1 && w%2)){ v=k[r]*S[x]; for(int j=1;j<=r;j++) v+=k[r+j]*(TAP(j)+TAP(-j)); }
            else { float z=(TAP(-1)+TAP(1))*k[r+1]; v=S[x]*k[r]+z; if(n==5) v+=(TAP(2)+TAP(-2))*k[r+2]; }
#undef TAP
            T[x]=v; } }
    for(int y=0;y<h;y++){ toil(L,&done,(double)w*n); float *o=d+(size_t)y*(size_t)w; const float *c=tmp+(size_t)y*(size_t)w;
        for(int x=0;x<w;x++) o[x]=k[r]*c[x];
        for(int j=1;j<=r;j++){ const float *p=tmp+(size_t)refl(y-j,h)*(size_t)w, *q=tmp+(size_t)refl(y+j,h)*(size_t)w; for(int x=0;x<w;x++) o[x]+=k[r+j]*(q[x]+p[x]); } }
}
/* cv::resize, INTER_LINEAR, of cn single precision channels; tmp: sh * dw * cn. Exactly half the size in both directions is the mean of four. */
static void resize_f32(const float *s, int sw, int sh, float *d, int dw, int dh, int cn, float *tmp){
    if(sw==dw && sh==dh){ memcpy(d,s,sizeof(float)*(size_t)sw*(size_t)sh*(size_t)cn); return; }
    double scx=1./((double)dw/sw), scy=1./((double)dh/sh); const size_t sl=(size_t)sw*(size_t)cn, dl=(size_t)dw*(size_t)cn;
    if(fabs(scx-2)<DBL_EPSILON && fabs(scy-2)<DBL_EPSILON){
        for(int y=0;y<dh;y++){ const float *S=s+2*(size_t)y*sl; float *o=d+(size_t)y*dl; const int four=cn==1?dw&~3:0;
            for(int x=0;x<dw;x++) for(int c=0;c<cn;c++){ const float *q=S+2*x*cn+c; float u=q[0]+q[cn]; if(x<four){ float v=q[sl]+q[sl+(size_t)cn]; u+=v; } else { u+=q[sl]; u+=q[sl+(size_t)cn]; } o[x*cn+c]=u*0.25f; } }
        return;
    }
    int full=0; for(int x=0;x<dw;x++){ float fx=(float)((x+0.5)*scx-0.5); if(flr(fx)+1<sw) full=x+1; else break; } full=(full*cn)&~3;       /* so many values of a row are made four at a time: products and sum rounded apart */
    for(int x=0;x<dw;x++){ float fx=(float)((x+0.5)*scx-0.5); int sx=flr(fx); fx-=(float)sx; if(sx<0){ fx=0; sx=0; } if(sx>=sw-1){ fx=0; sx=sw-1; } float a0=1.f-fx, a1=fx;
        for(int y=0;y<sh;y++) for(int c=0;c<cn;c++){ const float *S=s+(size_t)y*sl+sx*cn+c; float *o=tmp+(size_t)y*dl+x*cn+c; if(sx>=sw-1) *o=S[0]; else if(x*cn+c<full){ float p=S[0]*a0, q=S[cn]*a1; *o=p+q; } else *o=S[0]*a0+S[cn]*a1; } }
    for(int y=0;y<dh;y++){ float fy=(float)((y+0.5)*scy-0.5); int sy=flr(fy); fy-=(float)sy; int r0=sy<0?0:sy>=sh?sh-1:sy, r1=sy+1<0?0:sy+1>=sh?sh-1:sy+1; float b0=1.f-fy, b1=fy;
        const float *S0=tmp+(size_t)r0*dl, *S1=tmp+(size_t)r1*dl; float *o=d+(size_t)y*dl; for(size_t x=0;x<dl;x++) o[x]=S0[x]*b0+S1[x]*b1; }
}
/* cv::warpAffine / warpPerspective with WARP_INVERSE_MAP and a border of zeros: positions in 1/32 of a pixel. f: single precision plane, INTER_LINEAR; u: bytes, INTER_NEAREST. M: 6 or 9 numbers. */
static int short_of(int v){ return v<-32768?-32768:v>32767?32767:v; }
static void warp(lua_State *L, const float *fs, float *fd, const unsigned char *us, unsigned char *ud, int sw, int sh, int dw, int dh, const double *M, int persp){
    int linear=fs!=NULL, *ad=NULL, *bd=NULL;
    if(!persp){ ad=(int*)room(L,sizeof(int)*(size_t)dw*2); bd=ad+dw; for(int x=0;x<dw;x++){ ad[x]=rnd(M[0]*x*1024); bd[x]=rnd(M[3]*x*1024); } }
    int bh0=dh<32?dh:32, bw0=4096/bh0<dw?4096/bh0:dw;
    for(int y=0;y<dh;y++){
        int X0=0, Y0=0; if(!persp){ int delta=linear?16:512; X0=(int)((unsigned)rnd((M[1]*y+M[2])*1024)+(unsigned)delta); Y0=(int)((unsigned)rnd((M[4]*y+M[5])*1024)+(unsigned)delta); }
        for(int x=0;x<dw;x++){
            int X, Y;
            if(!persp){ X=(int)((unsigned)X0+(unsigned)ad[x]); Y=(int)((unsigned)Y0+(unsigned)bd[x]); if(linear){ X>>=5; Y>>=5; } else { X>>=10; Y>>=10; } }
            else { int xb=x/bw0*bw0, x1=x-xb; double Xb=M[0]*xb+M[1]*y+M[2], Yb=M[3]*xb+M[4]*y+M[5], Wb=M[6]*xb+M[7]*y+M[8], W=Wb+M[6]*x1; W=W!=0?(linear?32.:1.)/W:0;
                double fX=(Xb+M[0]*x1)*W, fY=(Yb+M[3]*x1)*W; fX=fX<(double)INT_MIN?(double)INT_MIN:fX>(double)INT_MAX?(double)INT_MAX:fX; fY=fY<(double)INT_MIN?(double)INT_MIN:fY>(double)INT_MAX?(double)INT_MAX:fY; X=rnd(fX); Y=rnd(fY); }
            if(!linear){ int sx=short_of(X), sy=short_of(Y); ud[(size_t)y*(size_t)dw+(size_t)x]=(unsigned)sx<(unsigned)sw && (unsigned)sy<(unsigned)sh?us[(size_t)sy*(size_t)sw+(size_t)sx]:0; continue; }
            int sx=short_of(X>>5), sy=short_of(Y>>5); float ax=(float)(X&31)*(1.f/32), ay=(float)(Y&31)*(1.f/32), w0=(1.f-ay)*(1.f-ax), w1=(1.f-ay)*ax, w2=ay*(1.f-ax), w3=ay*ax, v;
            if((unsigned)sx<(unsigned)(sw-1) && (unsigned)sy<(unsigned)(sh-1)){ const float *S=fs+(size_t)sy*(size_t)sw+(size_t)sx; v=S[0]*w0+S[1]*w1+S[sw]*w2+S[sw+1]*w3; }
            else if(sx>=sw || sx+1<0 || sy>=sh || sy+1<0) v=0;
            else {
#define AT(x, y) ((unsigned)(x)<(unsigned)sw && (unsigned)(y)<(unsigned)sh?fs[(size_t)(y)*(size_t)sw+(size_t)(x)]:0.f)
                float v0=AT(sx,sy), v1=AT(sx+1,sy), v2=AT(sx,sy+1), v3=AT(sx+1,sy+1); v=v0*w0+v1*w1+v2*w2+v3*w3;
#undef AT
            }
            fd[(size_t)y*(size_t)dw+(size_t)x]=v;
        }
    }
}
/* cv::Mat::dot of single precision rows: sixteen sums in single precision over blocks of 8192, the rest in double precision. On the phone each product joins its sum unrounded and the four sums are
   added in pairs; MOC_CV_SSE_ORDER gives the order of the library built for a PC without AVX, to compare this file with it (tests/cvvideo). */
#ifdef MOC_CV_SSE_ORDER
#define MULADD(a, b, c) ((a)*(b)+(c))
#define REDUCE(s) (((s)[0]+(s)[2])+((s)[1]+(s)[3]))
#else
#define MULADD(a, b, c) fmaf(a,b,c)
#define REDUCE(s) (((s)[0]+(s)[1])+((s)[2]+(s)[3]))
#endif
/* A sum a*al + b*be + g of matrices as the library's expressions compute it: cv::addWeighted works in double precision and rounds once, at the end; a factor of exactly 1 without g makes it cv::scaleAdd,
   in single precision. */
static float weighted(float a, double al, float b, double be, double g){
    if(g==0){ if(al==1) return MULADD(b,(float)be,a); if(be==1) return MULADD(a,(float)al,b); }
#ifdef MOC_CV_SSE_ORDER
    return (float)(a*al+(b*be+g));
#else
    return (float)fma(a,al,fma(b,be,g));
#endif
}
static float mul2(float a, float b, float c, float d){ float p=a*b, q=c*d; return p+q; }      /* two products made first, each rounded, then their sum */
static double dot_f32(const float *a, const float *b, int len){
    double r=0; int i=0, len0=len&~3;
    while(i<len0){
        int block=len0-i<8192?len0-i:8192, j=0; float s[16]={0};
        for(;j<=block-16;j+=16) for(int k=0;k<16;k++) s[k]=MULADD(a[i+j+k],b[i+j+k],s[k]);
        for(int k=0;k<4;k++) s[k]+=s[4+k]+s[8+k]+s[12+k];
        for(;j<=block-4;j+=4) for(int k=0;k<4;k++) s[k]=MULADD(a[i+j+k],b[i+j+k],s[k]);
        r+=(double)REDUCE(s); i+=block;
    }
    for(;i<len;i++) r+=(double)a[i]*b[i];
    return r;
}
/* cv::invert of a single precision n x n matrix (n <= 8), DECOMP_LU -> 0 when singular (the result is then all zeros) */
static int invert_f32(const float *s, float *d, int n){
    memset(d,0,sizeof(float)*(size_t)(n*n));
    if(n==2){ double det=(double)s[0]*s[3]-(double)s[1]*s[2]; if(det==0) return 0; float f=(float)(1./det); d[0]=s[3]*f; d[1]=s[1]*-f; d[2]=s[2]*-f; d[3]=s[0]*f; return 1; }
    if(n==3){
#define S(i, j) ((double)s[(i)*3+(j)])
        double det=S(0,0)*(S(1,1)*S(2,2)-S(1,2)*S(2,1))-S(0,1)*(S(1,0)*S(2,2)-S(1,2)*S(2,0))+S(0,2)*(S(1,0)*S(2,1)-S(1,1)*S(2,0)); if(det==0) return 0; det=1./det;
        d[0]=(float)((S(1,1)*S(2,2)-S(1,2)*S(2,1))*det); d[1]=(float)((S(0,2)*S(2,1)-S(0,1)*S(2,2))*det); d[2]=(float)((S(0,1)*S(1,2)-S(0,2)*S(1,1))*det);
        d[3]=(float)((S(1,2)*S(2,0)-S(1,0)*S(2,2))*det); d[4]=(float)((S(0,0)*S(2,2)-S(0,2)*S(2,0))*det); d[5]=(float)((S(0,2)*S(1,0)-S(0,0)*S(1,2))*det);
        d[6]=(float)((S(1,0)*S(2,1)-S(1,1)*S(2,0))*det); d[7]=(float)((S(0,1)*S(2,0)-S(0,0)*S(2,1))*det); d[8]=(float)((S(0,0)*S(1,1)-S(0,1)*S(1,0))*det);
#undef S
        return 1;
    }
    float A[64]; memcpy(A,s,sizeof(float)*(size_t)(n*n)); for(int i=0;i<n;i++) d[i*n+i]=1;
    for(int i=0;i<n;i++){
        int k=i; for(int j=i+1;j<n;j++) if(fabsf(A[j*n+i])>fabsf(A[k*n+i])) k=j;
        if(fabsf(A[k*n+i])<FLT_EPSILON*10){ memset(d,0,sizeof(float)*(size_t)(n*n)); return 0; }
        if(k!=i){ for(int j=i;j<n;j++){ float t=A[i*n+j]; A[i*n+j]=A[k*n+j]; A[k*n+j]=t; } for(int j=0;j<n;j++){ float t=d[i*n+j]; d[i*n+j]=d[k*n+j]; d[k*n+j]=t; } }
        float f=-1/A[i*n+i];
        for(int j=i+1;j<n;j++){ float alpha=A[j*n+i]*f; for(k=i+1;k<n;k++) A[j*n+k]+=alpha*A[i*n+k]; for(k=0;k<n;k++) d[j*n+k]+=alpha*d[i*n+k]; }
    }
    for(int i=n-1;i>=0;i--) for(int j=0;j<n;j++){ float v=d[i*n+j]; for(int k=i+1;k<n;k++) v-=A[i*n+k]*d[k*n+j]; d[i*n+j]=v/A[i*n+i]; }
    return 1;
}

/* an n x n matrix times a vector as cv::gemm forms it: up to four elements in single precision, more in double precision, four sums joined at the end */
static void times(const float *m, const float *v, float *d, int n){
    for(int i=0;i<n;i++){ const float *a=m+i*n;
        if(n==2) d[i]=a[0]*v[0]+a[1]*v[1]; else if(n==3) d[i]=a[0]*v[0]+a[1]*v[1]+a[2]*v[2]; else if(n==4) d[i]=a[0]*v[0]+a[1]*v[1]+a[2]*v[2]+a[3]*v[3];
        else { double s0=0, s1=0, s2=0, s3=0; int k=0; for(;k<=n-4;k+=4){ s0+=(double)a[k]*v[k]; s1+=(double)a[k+1]*v[k+1]; s2+=(double)a[k+2]*v[k+2]; s3+=(double)a[k+3]*v[k+3]; } for(;k<n;k++) s0+=(double)a[k]*v[k]; d[i]=(float)(s0+s1+s2+s3); } }
}

/* ---------- findTransformECC ---------- */
enum { TRANSLATION, EUCLIDEAN, AFFINE, HOMOGRAPHY };
static void to_f32(const Mat *m, float *d){ size_t n=(size_t)m->rows*(size_t)m->cols; if(m->type==U8) for(size_t i=0;i<n;i++) d[i]=(float)m->data[i]; else memcpy(d,m->data,n*sizeof(float)); }
/* the mean and the deviation of the elements under the mask -> their number */
static int mean_dev(const float *s, const unsigned char *mask, size_t n, double *mean, double *dev){
    double sum=0, sq=0; int nz=0; for(size_t i=0;i<n;i++) if(mask[i]){ double v=s[i]; sum+=v; sq+=v*v; nz++; }
    double f=nz?1./nz:0; *mean=sum*f; double var=sq*f-*mean**mean; *dev=sqrt(var>0?var:0); return nz;
}
/* jac: np planes of w x h beside each other in every row; a: w x h (vec = 1) or the same np planes -> dst: np numbers or np x np */
static void project(const float *jac, const float *a, int w, int h, int np, float *dst, int square){
    if(!square){ for(int i=0;i<np;i++){ double r=0; for(int y=0;y<h;y++) r+=dot_f32(a+(size_t)y*(size_t)w,jac+(size_t)y*(size_t)w*(size_t)np+(size_t)i*(size_t)w,w); dst[i]=(float)r; } return; }
    for(int i=0;i<np;i++){
        double s=0; for(int y=0;y<h;y++){ const float *p=jac+(size_t)y*(size_t)w*(size_t)np+(size_t)i*(size_t)w; int x=0; for(;x<=w-4;x+=4){ double v0=p[x], v1=p[x+1], v2=p[x+2], v3=p[x+3]; s+=v0*v0+v1*v1+v2*v2+v3*v3; } for(;x<w;x++){ double v=p[x]; s+=v*v; } }
        dst[i*(np+1)]=(float)pow(sqrt(s),2);
        for(int j=i+1;j<np;j++){ double r=0; for(int y=0;y<h;y++){ const float *row=jac+(size_t)y*(size_t)w*(size_t)np; r+=dot_f32(row+(size_t)i*(size_t)w,row+(size_t)j*(size_t)w,w); } dst[i*np+j]=dst[j*np+i]=(float)r; }
    }
}
/* (template, input: uint8 or float32 of one kind, one channel; motion 0 .. 3; iterations (< 0: 200); epsilon (< 0: none); warp: float32 2 x 3 or 3 x 3, changed in place; mask: uint8 of the input's size | nil;
   size of the Gaussian filter) -> coefficient | nil, the library's reason */
static int v_ecc(lua_State *L){
    Mat *T=mat(L,1), *Im=mat(L,2), *Wm=mat(L,6), *Mk=lua_isnoneornil(L,7)?NULL:mat(L,7);
    int motion=(int)luaL_checkinteger(L,3), iters=(int)luaL_checkinteger(L,4), gs=(int)luaL_checkinteger(L,8); double eps=luaL_checknumber(L,5);
    if(T->ch!=1 || Im->ch!=1 || T->type!=Im->type || (T->type!=U8 && T->type!=F32) || Wm->type!=F32 || Wm->ch!=1 || Wm->cols!=3 || Wm->rows!=(motion==HOMOGRAPHY?3:2) || motion<0 || motion>3 || gs<1 || !(gs&1) || gs>255
       || (Mk && (Mk->type!=U8 || Mk->ch!=1 || Mk->rows!=Im->rows || Mk->cols!=Im->cols))) return luaL_error(L,"image.cv.video: invalid ECC input");
    if(iters<0) iters=200;
    const int np=motion==TRANSLATION?2:motion==EUCLIDEAN?3:motion==HOMOGRAPHY?8:6, ws=T->cols, hs=T->rows, wd=Im->cols, hd=Im->rows; const size_t ns=(size_t)ws*(size_t)hs, nd=(size_t)wd*(size_t)hd, big=ns>nd?ns:nd;
    float *tf=(float*)room(L,sizeof(float)*(ns*5+big)), *tzm=tf+ns, *iw=tzm+ns, *gxw=iw+ns, *gyw=gxw+ns, *tmp=gyw+ns;
    float *imf=(float*)room(L,sizeof(float)*nd*4), *gx=imf+nd, *gy=gx+nd, *pmf=gy+nd, *jac=(float*)room(L,sizeof(float)*ns*(size_t)np), *map=(float*)(void*)Wm->data;
    unsigned char *pm=(unsigned char*)room(L,nd+ns), *im=pm+nd; float kernel[256]; gauss_kernel(kernel,gs,0);
    for(size_t i=0;i<nd;i++) pm[i]=Mk?Mk->data[i]>0:1;
    to_f32(T,tf); blur_f32(L,tf,tf,ws,hs,kernel,gs,tmp);
    for(size_t i=0;i<nd;i++) pmf[i]=pm[i]; blur_f32(L,pmf,pmf,wd,hd,kernel,gs,tmp);
    for(size_t i=0;i<nd;i++){ float v=pmf[i]*(float)(0.5/0.95); int q=rnd(v); pm[i]=(unsigned char)(q<0?0:q>255?255:q); pmf[i]=(float)pm[i]; }
    to_f32(Im,imf); blur_f32(L,imf,imf,wd,hd,kernel,gs,tmp);
    for(int y=0;y<hd;y++) for(int x=0;x<wd;x++){ size_t i=(size_t)y*(size_t)wd+(size_t)x;
        gx[i]=(-0.5f*imf[(size_t)y*(size_t)wd+(size_t)refl(x-1,wd)]+0.5f*imf[(size_t)y*(size_t)wd+(size_t)refl(x+1,wd)])*pmf[i];
        gy[i]=(-0.5f*imf[(size_t)refl(y-1,hd)*(size_t)wd+(size_t)x]+0.5f*imf[(size_t)refl(y+1,hd)*(size_t)wd+(size_t)x])*pmf[i]; }
    float hess[64], hinv[64], ip[8], tp[8], iph[8], ep[8], dp[8]; double rho=-1, last=-eps;
    for(int it=1;it<=iters && fabs(rho-last)>=eps;it++){
        stop_check(L);
        double M[9]; for(int i=0;i<(motion==HOMOGRAPHY?9:6);i++) M[i]=map[i];
        int persp=motion==HOMOGRAPHY;
        warp(L,imf,iw,NULL,NULL,wd,hd,ws,hs,M,persp); warp(L,gx,gxw,NULL,NULL,wd,hd,ws,hs,M,persp); warp(L,gy,gyw,NULL,NULL,wd,hd,ws,hs,M,persp); warp(L,NULL,NULL,pm,im,wd,hd,ws,hs,M,persp);
        lua_settop(L,lua_gettop(L)-(persp?0:4));                                                   /* the tables of the four warps */
        double imean, idev, tmean, tdev; int nz=mean_dev(iw,im,ns,&imean,&idev); mean_dev(tf,im,ns,&tmean,&tdev);
        for(size_t i=0;i<ns;i++){ if(im[i]){ iw[i]-=(float)imean; tzm[i]=tf[i]-(float)tmean; } else tzm[i]=0; }
        const double tnorm=sqrt(nz*tdev*tdev), inorm=sqrt(nz*idev*idev);
        for(int y=0;y<hs;y++){ float *j=jac+(size_t)y*(size_t)ws*(size_t)np; const float *a=gxw+(size_t)y*(size_t)ws, *b=gyw+(size_t)y*(size_t)ws; float Y=(float)y;
            for(int x=0;x<ws;x++){ float X=(float)x;
                if(motion==AFFINE){ j[x]=a[x]*X; j[ws+x]=b[x]*X; j[2*ws+x]=a[x]*Y; j[3*ws+x]=b[x]*Y; j[4*ws+x]=a[x]; j[5*ws+x]=b[x]; }
                else if(motion==TRANSLATION){ j[x]=a[x]; j[ws+x]=b[x]; }
                else if(motion==EUCLIDEAN){ float h0=map[0], h1=map[3], hx=weighted(X,-h1,Y,-h0,0), hy=weighted(X,h0,Y,-h1,0); j[x]=mul2(a[x],hx,b[x],hy); j[ws+x]=a[x]; j[2*ws+x]=b[x]; }
                else { float den=weighted(X,map[6],Y,map[7],1), hx=weighted(X,-map[0],Y,-map[1],-map[2])/den, hy=weighted(X,-map[3],Y,-map[4],-map[5])/den, ad=a[x]/den, bd=b[x]/den, t=mul2(hx,ad,hy,bd);
                    j[x]=ad*X; j[ws+x]=bd*X; j[2*ws+x]=t*X; j[3*ws+x]=ad*Y; j[4*ws+x]=bd*Y; j[5*ws+x]=t*Y; j[6*ws+x]=ad; j[7*ws+x]=bd; }
            } }
        project(jac,jac,ws,hs,np,hess,1); invert_f32(hess,hinv,np);
        const double corr=dot_f32(tzm,iw,(int)ns); last=rho; rho=corr/(inorm*tnorm);
        if(rho!=rho){ lua_pushnil(L); lua_pushliteral(L,"NaN encountered."); return 2; }
        project(jac,iw,ws,hs,np,ip,0); project(jac,tzm,ws,hs,np,tp,0);
        times(hinv,ip,iph,np);
        const double ln=inorm*inorm-dot_f32(ip,iph,np), ld=corr-dot_f32(tp,iph,np);
        if(ld<=0.0){ lua_pushnil(L); lua_pushliteral(L,"The algorithm stopped before its convergence. The correlation is going to be minimized. Images may be uncorrelated or non-overlapped"); return 2; }
        const double lambda=ln/ld;
        for(size_t i=0;i<ns;i++) tmp[i]=weighted(tzm[i],lambda,iw[i],-1,0);
        project(jac,tmp,ws,hs,np,ep,0);
        times(hinv,ep,dp,np);
        if(motion==TRANSLATION){ map[2]+=dp[0]; map[5]+=dp[1]; }
        else if(motion==AFFINE){ map[0]+=dp[0]; map[3]+=dp[1]; map[1]+=dp[2]; map[4]+=dp[3]; map[2]+=dp[4]; map[5]+=dp[5]; }
        else if(motion==HOMOGRAPHY){ map[0]+=dp[0]; map[3]+=dp[1]; map[6]+=dp[2]; map[1]+=dp[3]; map[4]+=dp[4]; map[7]+=dp[5]; map[2]+=dp[6]; map[5]+=dp[7]; }
        else { double th=dp[0]; th+=asin(map[3]); map[2]+=dp[1]; map[5]+=dp[2]; map[0]=map[4]=(float)cos(th); map[3]=(float)sin(th); map[1]=-map[3]; }
    }
    lua_pushnumber(L,rho); return 1;
}

/* ---------- calcOpticalFlowFarneback ---------- */
static void fb_gaussian(int n, double sigma, float *g, float *xg, float *xxg, double *ig11, double *ig03, double *ig33, double *ig55){
    if(sigma<FLT_EPSILON) sigma=n*0.3;
    double s=0; for(int x=-n;x<=n;x++){ g[x]=(float)exp(-x*x/(2*sigma*sigma)); s+=g[x]; } s=1./s;
    for(int x=-n;x<=n;x++){ g[x]=(float)(g[x]*s); xg[x]=(float)(x*g[x]); xxg[x]=(float)(x*x*g[x]); }
    double G[36]={0}, inv[36];
    for(int y=-n;y<=n;y++) for(int x=-n;x<=n;x++){ G[0]+=g[y]*g[x]; G[7]+=g[y]*g[x]*x*x; G[21]+=g[y]*g[x]*x*x*x*x; G[35]+=g[y]*g[x]*x*x*y*y; }
    G[14]=G[3]=G[4]=G[18]=G[24]=G[7]; G[28]=G[21]; G[22]=G[27]=G[35];
    for(int i=0;i<36;i++) inv[i]=i%7==0;                                     /* the inverse as cv::invert finds it with DECOMP_CHOLESKY; all zeros when the matrix is not positive definite */
    int good=1;
    for(int i=0;i<6 && good;i++){ double r; for(int j=0;j<i;j++){ r=G[i*6+j]; for(int k=0;k<j;k++) r-=G[i*6+k]*G[j*6+k]; G[i*6+j]=r*G[j*6+j]; } r=G[i*6+i]; for(int k=0;k<i;k++){ double z=G[i*6+k]; r-=z*z; } if(r<DBL_EPSILON) good=0; else G[i*6+i]=1./sqrt(r); }
    if(!good) memset(inv,0,sizeof inv);
    else {
        for(int i=0;i<6;i++) for(int j=0;j<6;j++){ double r=inv[i*6+j]; for(int k=0;k<i;k++) r-=G[i*6+k]*inv[k*6+j]; inv[i*6+j]=r*G[i*6+i]; }
        for(int i=5;i>=0;i--) for(int j=0;j<6;j++){ double r=inv[i*6+j]; for(int k=5;k>i;k--) r-=G[k*6+i]*inv[k*6+j]; inv[i*6+j]=r*G[i*6+i]; }
    }
    *ig11=inv[7]; *ig03=inv[3]; *ig33=inv[21]; *ig55=inv[35];
}
static void fb_poly_exp(lua_State *L, const float *src, float *dst, int width, int height, int n, double sigma){
    float *kbuf=(float*)room(L,sizeof(float)*(size_t)(n*6+3)), *rowb=(float*)room(L,sizeof(float)*(size_t)(width+n*2)*3), *g=kbuf+n, *xg=g+n*2+1, *xxg=xg+n*2+1, *row=rowb+n*3; double ig11, ig03, ig33, ig55;
    fb_gaussian(n,sigma,g,xg,xxg,&ig11,&ig03,&ig33,&ig55); double done=0;
    for(int y=0;y<height;y++){
        toil(L,&done,(double)width*n*8);
        float g0=g[0], g1, g2; const float *s0=src+(size_t)y*(size_t)width, *s1; float *d=dst+(size_t)y*(size_t)width*5;
        for(int x=0;x<width;x++){ row[x*3]=s0[x]*g0; row[x*3+1]=row[x*3+2]=0.f; }
        for(int k=1;k<=n;k++){ g0=g[k]; g1=xg[k]; g2=xxg[k]; s0=src+(size_t)(y-k>0?y-k:0)*(size_t)width; s1=src+(size_t)(y+k<height-1?y+k:height-1)*(size_t)width;
            for(int x=0;x<width;x++){ float p=s0[x]+s1[x], t0=row[x*3]+g0*p, t1=row[x*3+1]+g1*(s1[x]-s0[x]), t2=row[x*3+2]+g2*p; row[x*3]=t0; row[x*3+1]=t1; row[x*3+2]=t2; } }
        for(int x=0;x<n*3;x++){ row[-1-x]=row[2-x]; row[width*3+x]=row[width*3+x-3]; }
        for(int x=0;x<width;x++){
            g0=g[0]; double b1=row[x*3]*g0, b2=0, b3=row[x*3+1]*g0, b4=0, b5=row[x*3+2]*g0, b6=0;
            for(int k=1;k<=n;k++){ double tg=row[(x+k)*3]+row[(x-k)*3]; g0=g[k]; b1+=tg*g0; b4+=tg*xxg[k]; b2+=(row[(x+k)*3]-row[(x-k)*3])*xg[k]; b3+=(row[(x+k)*3+1]+row[(x-k)*3+1])*g0; b6+=(row[(x+k)*3+1]-row[(x-k)*3+1])*xg[k]; b5+=(row[(x+k)*3+2]+row[(x-k)*3+2])*g0; }
            d[x*5+1]=(float)(b2*ig11); d[x*5]=(float)(b3*ig11); d[x*5+3]=(float)(b1*ig03+b4*ig33); d[x*5+2]=(float)(b1*ig03+b5*ig33); d[x*5+4]=(float)(b6*ig55);
        }
    }
    lua_pop(L,2);
}
static void fb_matrices(const float *R0a, const float *R1, const float *flowa, float *Ma, int width, int height, int y0, int y1){
    static const float border[5]={0.14f,0.14f,0.4472f,0.4472f,0.4472f}; const size_t step1=(size_t)width*5;
    for(int y=y0;y<y1;y++){
        const float *flow=flowa+(size_t)y*(size_t)width*2, *R0=R0a+(size_t)y*step1; float *M=Ma+(size_t)y*step1;
        for(int x=0;x<width;x++){
            float dx=flow[x*2], dy=flow[x*2+1], fx=(float)x+dx, fy=(float)y+dy, r2, r3, r4, r5, r6; int x1=flr(fx), y1_=flr(fy);
            fx-=(float)x1; fy-=(float)y1_;
            if(fx==fx && fy==fy && (unsigned)x1<(unsigned)(width-1) && (unsigned)y1_<(unsigned)(height-1)){
                const float *p=R1+(size_t)y1_*step1+(size_t)x1*5; float a00=(1.f-fx)*(1.f-fy), a01=fx*(1.f-fy), a10=(1.f-fx)*fy, a11=fx*fy;
                r2=a00*p[0]+a01*p[5]+a10*p[step1]+a11*p[step1+5]; r3=a00*p[1]+a01*p[6]+a10*p[step1+1]+a11*p[step1+6]; r4=a00*p[2]+a01*p[7]+a10*p[step1+2]+a11*p[step1+7];
                r5=a00*p[3]+a01*p[8]+a10*p[step1+3]+a11*p[step1+8]; r6=a00*p[4]+a01*p[9]+a10*p[step1+4]+a11*p[step1+9];
                r4=(R0[x*5+2]+r4)*0.5f; r5=(R0[x*5+3]+r5)*0.5f; r6=(R0[x*5+4]+r6)*0.25f;
            } else { r2=r3=0.f; r4=R0[x*5+2]; r5=R0[x*5+3]; r6=R0[x*5+4]*0.5f; }
            r2=(R0[x*5]-r2)*0.5f; r3=(R0[x*5+1]-r3)*0.5f; r2+=r4*dy+r6*dx; r3+=r6*dy+r5*dx;
            if((unsigned)(x-5)>=(unsigned)(width-10) || (unsigned)(y-5)>=(unsigned)(height-10)){
                float scale=(x<5?border[x]:1.f)*(x>=width-5?border[width-x-1]:1.f)*(y<5?border[y]:1.f)*(y>=height-5?border[height-y-1]:1.f);
                r2*=scale; r3*=scale; r4*=scale; r5*=scale; r6*=scale;
            }
            M[x*5]=r4*r4+r6*r6; M[x*5+1]=(r4+r5)*r6; M[x*5+2]=r5*r5+r6*r6; M[x*5+3]=r4*r2+r6*r3; M[x*5+4]=r6*r2+r5*r3;
        }
    }
}
static void fb_update_box(lua_State *L, const float *R0, const float *R1, float *flowa, float *M, int width, int height, int block, int update){
    int m=block/2, y0=0, y1, min_stripe=(1<<10)/width>block?(1<<10)/width:block; double scale=1./(block*block);
    double *vb=(double*)room(L,sizeof(double)*(size_t)(width+m*2+2)*5), *vsum=vb+(m+1)*5; const float *s0=M;
    for(int x=0;x<width*5;x++) vsum[x]=s0[x]*(m+2);
    for(int y=1;y<m;y++){ s0=M+(size_t)(y<height-1?y:height-1)*(size_t)width*5; for(int x=0;x<width*5;x++) vsum[x]+=s0[x]; }
    for(int y=0;y<height;y++){
        double g11, g12, g22, h1, h2; float *flow=flowa+(size_t)y*(size_t)width*2;
        s0=M+(size_t)(y-m-1>0?y-m-1:0)*(size_t)width*5; const float *s1=M+(size_t)(y+m<height-1?y+m:height-1)*(size_t)width*5;
        for(int x=0;x<width*5;x++) vsum[x]+=s1[x]-s0[x];
        for(int x=0;x<(m+1)*5;x++){ vsum[-1-x]=vsum[4-x]; vsum[width*5+x]=vsum[width*5+x-5]; }
        g11=vsum[0]*(m+2); g12=vsum[1]*(m+2); g22=vsum[2]*(m+2); h1=vsum[3]*(m+2); h2=vsum[4]*(m+2);
        for(int x=1;x<m;x++){ g11+=vsum[x*5]; g12+=vsum[x*5+1]; g22+=vsum[x*5+2]; h1+=vsum[x*5+3]; h2+=vsum[x*5+4]; }
        for(int x=0;x<width;x++){
            g11+=vsum[(x+m)*5]-vsum[(x-m)*5-5]; g12+=vsum[(x+m)*5+1]-vsum[(x-m)*5-4]; g22+=vsum[(x+m)*5+2]-vsum[(x-m)*5-3]; h1+=vsum[(x+m)*5+3]-vsum[(x-m)*5-2]; h2+=vsum[(x+m)*5+4]-vsum[(x-m)*5-1];
            double a=g11*scale, b=g12*scale, c=g22*scale, p=h1*scale, q=h2*scale, idet=1./(a*c-b*b+1e-3);
            flow[x*2]=(float)((a*q-b*p)*idet); flow[x*2+1]=(float)((c*p-b*q)*idet);
        }
        y1=y==height-1?height:y-block;
        if(update && (y1==height || y1>=y0+min_stripe)){ fb_matrices(R0,R1,flowa,M,width,height,y0,y1); y0=y1; }
    }
    lua_pop(L,1);
}
static void fb_update_gauss(lua_State *L, const float *R0, const float *R1, float *flowa, float *M, int width, int height, int block, int update){
    int m=block/2, y0=0, y1, min_stripe=(1<<10)/width>block?(1<<10)/width:block; double sigma=m*0.3, s=1;
    float *vb=(float*)room(L,sizeof(float)*((size_t)(width+m*2+2)*5+(size_t)width*5+(size_t)m+1)), *vsum=vb+(m+1)*5, *hsum=vb+(size_t)(width+m*2+2)*5, *kernel=hsum+(size_t)width*5;
    kernel[0]=(float)s; for(int i=1;i<=m;i++){ float t=(float)exp(-i*i/(2*sigma*sigma)); kernel[i]=t; s+=t*2; } s=1./s; for(int i=0;i<=m;i++) kernel[i]=(float)(kernel[i]*s); double done=0;
    for(int y=0;y<height;y++){
        toil(L,&done,(double)width*m*15);
        float *flow=flowa+(size_t)y*(size_t)width*2; const float *c=M+(size_t)y*(size_t)width*5;
        for(int x=0;x<width*5;x++) vsum[x]=c[x]*kernel[0];
        for(int i=1;i<=m;i++){ const float *p=M+(size_t)(y+i<height-1?y+i:height-1)*(size_t)width*5, *q=M+(size_t)(y-i>0?y-i:0)*(size_t)width*5; for(int x=0;x<width*5;x++) vsum[x]+=(p[x]+q[x])*kernel[i]; }
        for(int x=0;x<m*5;x++){ vsum[-1-x]=vsum[4-x]; vsum[width*5+x]=vsum[width*5+x-5]; }
        for(int x=0;x<width*5;x++){ float sum=vsum[x]*kernel[0]; for(int i=1;i<=m;i++) sum+=kernel[i]*(vsum[x-i*5]+vsum[x+i*5]); hsum[x]=sum; }
        for(int x=0;x<width;x++){ double g11=hsum[x*5], g12=hsum[x*5+1], g22=hsum[x*5+2], h1=hsum[x*5+3], h2=hsum[x*5+4], idet=1./(g11*g22-g12*g12+1e-3); flow[x*2]=(float)((g11*h2-g12*h1)*idet); flow[x*2+1]=(float)((g22*h1-g12*h2)*idet); }
        y1=y==height-1?height:y-block;
        if(update && (y1==height || y1>=y0+min_stripe)){ fb_matrices(R0,R1,flowa,M,width,height,y0,y1); y0=y1; }
    }
    lua_pop(L,1);
}
/* (previous, next: one channel, uint8 or float32, of one size; flow: float32 with two channels of that size, written (read first with flag 4); pyramid scale, levels, window, iterations, poly_n, poly_sigma, flags) */
static int v_farneback(lua_State *L){
    Mat *P=mat(L,1), *N=mat(L,2), *F=mat(L,3); double pyr=luaL_checknumber(L,4), poly_sigma=luaL_checknumber(L,9);
    int levels=(int)luaL_checkinteger(L,5), winsize=(int)luaL_checkinteger(L,6), iters=(int)luaL_checkinteger(L,7), poly_n=(int)luaL_checkinteger(L,8), flags=(int)luaL_checkinteger(L,10);
    int w0=P->cols, h0=P->rows, k; double scale;
    if(P->ch!=1 || N->ch!=1 || P->type!=N->type || (P->type!=U8 && P->type!=F32) || N->cols!=w0 || N->rows!=h0 || F->type!=F32 || F->ch!=2 || F->cols!=w0 || F->rows!=h0 || !(pyr<1) || !(pyr>0) || winsize<1 || winsize>4096 || poly_n<1 || poly_n>64 || levels>64)
        return luaL_error(L,"image.cv.video: invalid optical flow input");
    const size_t n0=(size_t)w0*(size_t)h0; const Mat *img[2]={P,N};
    float *fimg=(float*)room(L,sizeof(float)*n0*4), *blurred=fimg+n0, *I=blurred+n0, *tmp=I+n0, *R[2], *Mm=(float*)room(L,sizeof(float)*n0*5), *flow0=(float*)(void*)F->data, *prev_flow=NULL, *flow=NULL; int pw=0, ph=0;
    R[0]=(float*)room(L,sizeof(float)*n0*5); R[1]=(float*)room(L,sizeof(float)*n0*5);
    float *levelflow=(float*)room(L,sizeof(float)*n0*4), *init=NULL;       /* two flows of smaller levels, used in turn */
    if(flags&4){ init=(float*)room(L,sizeof(float)*n0*2); memcpy(init,flow0,sizeof(float)*n0*2); }
    for(k=0,scale=1;k<levels;k++){ scale*=pyr; if(w0*scale<32 || h0*scale<32) break; }
    levels=k;
    for(k=levels;k>=0;k--){
        stop_check(L);
        scale=1; for(int i=0;i<k;i++) scale*=pyr;
        double sigma=(1./scale-1)*0.5; int smooth=rnd(sigma*5)|1; if(smooth<3) smooth=3;
        int width=rnd(w0*scale), height=rnd(h0*scale); if(width<1 || height<1 || width>w0 || height>h0 || smooth>2047) return luaL_error(L,"image.cv.video: invalid optical flow pyramid");
        flow=k>0?levelflow+((k&1)?0:n0*2):flow0;
        if(!prev_flow){
            if(init){
                if(width==w0 && height==h0) memcpy(flow,init,sizeof(float)*n0*2);
                else {                                                           /* cv::resize, INTER_AREA: the mean of the source cells under each target cell, weighted by the part covered */
                    double sx=(double)w0/width, sy=(double)h0/height;
                    for(int y=0;y<height;y++) for(int x=0;x<width;x++) for(int c=0;c<2;c++){ double fy0=y*sy, fy1=fy0+sy, fx0=x*sx, fx1=fx0+sx, sum=0, wsum=0;
                        for(int yy=flr(fy0);yy<h0 && yy<fy1;yy++){ double wy=(yy+1<fy1?yy+1:fy1)-(yy>fy0?yy:fy0); if(wy<=0) continue;
                            for(int xx=flr(fx0);xx<w0 && xx<fx1;xx++){ double wx=(xx+1<fx1?xx+1:fx1)-(xx>fx0?xx:fx0); if(wx<=0) continue; sum+=wx*wy*init[((size_t)yy*(size_t)w0+(size_t)xx)*2+(size_t)c]; wsum+=wx*wy; } }
                        flow[((size_t)y*(size_t)width+(size_t)x)*2+(size_t)c]=(float)(wsum>0?sum/wsum:0); }
                }
                for(size_t i=0;i<(size_t)width*(size_t)height*2;i++) flow[i]=(float)(flow[i]*scale);
            } else memset(flow,0,sizeof(float)*(size_t)width*(size_t)height*2);
        } else { float *t=(float*)room(L,sizeof(float)*(size_t)ph*(size_t)width*2); resize_f32(prev_flow,pw,ph,flow,width,height,2,t); lua_pop(L,1); for(size_t i=0;i<(size_t)width*(size_t)height*2;i++) flow[i]*=(float)(1./pyr); }
        float *kernel=(float*)room(L,sizeof(float)*(size_t)smooth); gauss_kernel(kernel,smooth,sigma);
        for(int i=0;i<2;i++){ to_f32(img[i],fimg); blur_f32(L,fimg,blurred,w0,h0,kernel,smooth,tmp); resize_f32(blurred,w0,h0,I,width,height,1,tmp); fb_poly_exp(L,I,R[i],width,height,poly_n,poly_sigma); }
        lua_pop(L,1);
        fb_matrices(R[0],R[1],flow,Mm,width,height,0,height);
        for(int i=0;i<iters;i++){ stop_check(L); if(flags&256) fb_update_gauss(L,R[0],R[1],flow,Mm,width,height,winsize,i<iters-1); else fb_update_box(L,R[0],R[1],flow,Mm,width,height,winsize,i<iters-1); }
        prev_flow=flow; pw=width; ph=height;
    }
    return 0;
}

/* ---------- background subtractors ----------
   MOG2: every product that is added within one statement of bgfg_gaussmix2.cpp is a fused multiply-add on arm64, written out here. */
#define BG_MT "cv.vision.background.model"
enum { MOG2, KNN };
typedef struct { float weight, variance; } Gmm;
typedef struct {
    int kind, rows, cols, ch, type, nframes, history, shadows; float threshold;
    Gmm *gmm; float *mean; unsigned char *modes;                             /* MOG2: five components for each pixel */
    unsigned char *model, *index[3], *nextu[3]; int counter[3];             /* KNN: 3 x 7 samples of ch + 1 bytes for each pixel; lists short, mid, long */
    size_t held;
} Bg;
static const char RNG_KEY=0;                                                 /* cv::theRNG(): its state is kept for each script (in its registry), which starts with the library's first state */
static void bg_free(Bg *b){ free(b->gmm); free(b->mean); free(b->modes); free(b->model); for(int i=0;i<3;i++){ free(b->index[i]); free(b->nextu[i]); b->index[i]=b->nextu[i]=NULL; } b->gmm=NULL; b->mean=NULL; b->modes=b->model=NULL; b->nframes=0; b->rows=b->cols=0; }
static int bg_gc(lua_State *L){ bg_free((Bg*)luaL_checkudata(L,1,BG_MT)); return 0; }
/* (kind "mog2" | "knn", history, threshold, shadows) -> model */
static int v_bg_new(lua_State *L){
    static const char *const KIND[]={"mog2","knn",NULL}; int kind=luaL_checkoption(L,1,NULL,KIND), history=(int)luaL_checkinteger(L,2); float th=(float)luaL_checknumber(L,3);
    Bg *b=(Bg*)lua_newuserdatauv(L,sizeof *b,0); memset(b,0,sizeof *b); b->kind=kind; b->history=history>0?history:500; b->threshold=th>0?th:kind==MOG2?16.f:400.f; b->shadows=lua_toboolean(L,4);
    if(luaL_newmetatable(L,BG_MT)){ lua_pushcfunction(L,bg_gc); lua_setfield(L,-2,"__gc"); } lua_setmetatable(L,-2); return 1;
}
/* outside Lua's memory, so its collector is told: a script that makes a model for every picture would otherwise hold all the dropped ones */
static void *bg_alloc(lua_State *L, Bg *b, size_t n){
    if(n>moc_native_room()) lua_gc(L,LUA_GCCOLLECT);
    void *p=n<((size_t)768<<20) && n<=moc_native_room()?calloc(1,n?n:1):NULL; if(!p){ bg_free(b); luaL_error(L,"image.cv.video: out of memory for the background model"); } return p;
}
static void randu_u8(uint64_t *state, unsigned char *arr, size_t total, int n){
    uint64_t t=*state; unsigned idiff=(unsigned)(n-1);
#define NEXT(x) ((uint64_t)(unsigned)(x)*4164903690u+((x)>>32))
#define SAT(v) (unsigned char)((v)<0?0:(v)>255?255:(v))
    if((idiff&(idiff+1))==0){ int small=idiff<=255;
        for(size_t j=0;j<total;j+=1024){ size_t len=total-j<1024?total-j:1024, i=0; unsigned char *a=arr+j;
            if(small) for(;i+4<=len;i+=4){ t=NEXT(t); int v=(int)t; a[i]=SAT((int)(v&idiff)); a[i+1]=SAT((int)((v>>8)&idiff)); a[i+2]=SAT((int)((v>>16)&idiff)); a[i+3]=SAT((int)((v>>24)&idiff)); }
            for(;i<len;i++){ t=NEXT(t); int v=(int)((int)t&idiff); a[i]=SAT(v); } }
    } else {
        unsigned d=(unsigned)n; int l=0; while(((uint64_t)1<<l)<d) l++; unsigned Mv=(unsigned)(((uint64_t)1<<32)*(((uint64_t)1<<l)-d)/d)+1; int sh1=l<1?l:1, sh2=l-1>0?l-1:0;
        for(size_t i=0;i<total;i++){ t=NEXT(t); unsigned t0=(unsigned)t, v0=(unsigned)(((uint64_t)t0*Mv)>>32); v0=(v0+((t0-v0)>>sh1))>>sh2; v0=t0-v0*d; int v=(int)v0; arr[i]=SAT(v); }
    }
#undef NEXT
#undef SAT
    *state=t;
}
static int mog2_shadow(const float *data, int nch, int nmodes, const Gmm *gmm, const float *mean, float Tb, float TB, float tau){
    float tw=0;
    for(int mode=0;mode<nmodes;mode++,mean+=nch){
        float num=0, den=0; for(int c=0;c<nch;c++){ num=fmaf(data[c],mean[c],num); den=fmaf(mean[c],mean[c],den); }
        if(den==0) return 0;
        if(num<=den && num>=tau*den){ float a=num/den, d2=0; for(int c=0;c<nch;c++){ float dD=fmaf(a,mean[c],-data[c]); d2=fmaf(dD,dD,d2); } if(d2<Tb*gmm[mode].variance*a*a) return 1; }
        tw+=gmm[mode].weight; if(tw>TB) return 0;
    }
    return 0;
}
static int knn_check(const unsigned char *data, int nch, unsigned char *model, float Tb, int knn, float tau, int shadows, unsigned char *include){
    int Pbf=0, Pb=0, nd=nch+1; *include=0;
    for(int n=0;n<21;n++){ const unsigned char *m=model+n*nd; float d2=0; for(int c=0;c<nch;c++){ float d=(float)m[c]-(float)data[c]; d2+=d*d; }
        if(d2<Tb){ Pbf++; if(m[nch]){ Pb++; if(Pb>=knn){ *include=1; return 1; } } } }
    if(Pbf>=knn) *include=1;
    if(shadows){ int Ps=0;
        for(int n=0;n<21;n++){ const unsigned char *m=model+n*nd; if(!m[nch]) continue;
            float num=0, den=0; for(int c=0;c<nch;c++){ num+=(float)data[c]*(float)m[c]; den+=(float)m[c]*(float)m[c]; }
            if(den==0) return 0;
            if(num<=den && num>=tau*den){ float a=num/den, d2=0; for(int c=0;c<nch;c++){ float dD=a*(float)m[c]-(float)data[c]; d2+=dD*dD; } if(d2<Tb*a*a){ Ps++; if(Ps>=knn) return 2; } } } }
    return 0;
}
static int log_ratio(double a, double rate){ double v=log(a)/log(1-rate); return v==v && v>-2e9 && v<2e9?(int)v:0; }
/* (model, picture, mask: uint8 with one channel of the picture's size, written; learning rate (< 0: chosen by the number of frames)) */
static int v_bg_apply(lua_State *L){
    Bg *b=(Bg*)luaL_checkudata(L,1,BG_MT); Mat *m=mat(L,2), *o=mat(L,3); double rate=luaL_checknumber(L,4);
    if(o->type!=U8 || o->ch!=1 || o->rows!=m->rows || o->cols!=m->cols || (b->kind==KNN?m->type!=U8:m->type!=U8 && m->type!=F32)) return luaL_error(L,"image.cv.video: invalid background input");
    const int nch=m->ch, cols=m->cols, rows=m->rows; const size_t px=(size_t)rows*(size_t)cols;
    if(b->nframes==0 || rate>=1 || rows!=b->rows || cols!=b->cols || nch!=b->ch || m->type!=b->type){
        bg_free(b); b->rows=rows; b->cols=cols; b->ch=nch; b->type=m->type;
        if(b->kind==MOG2){ b->gmm=(Gmm*)bg_alloc(L,b,sizeof(Gmm)*px*5); b->mean=(float*)bg_alloc(L,b,sizeof(float)*px*5*(size_t)nch); b->modes=(unsigned char*)bg_alloc(L,b,px); }
        else { b->model=(unsigned char*)bg_alloc(L,b,px*21*(size_t)(nch+1)); for(int i=0;i<3;i++){ b->index[i]=(unsigned char*)bg_alloc(L,b,px); b->nextu[i]=(unsigned char*)bg_alloc(L,b,px); b->counter[i]=0; } }
        moc_native_grew(L,b->kind==MOG2?px*(5*sizeof(Gmm)+5*sizeof(float)*(size_t)nch+1):px*(21*(size_t)(nch+1)+6));
    }
    ++b->nframes; { int f2=2*b->nframes; rate=rate>=0 && b->nframes>1?rate:1./(f2<b->history?f2:b->history); }
    if(b->kind==MOG2){
        const int NM=5; const float alphaT=(float)rate, alpha1=1.f-alphaT, Tb=b->threshold, TB=0.9f, Tg=9.f, var_init=15.f, var_min=4.f, var_max=75.f, prune=(float)(-rate*0.05f), tau=0.5f; float dData[64];
        float *buf=(float*)room(L,sizeof(float)*(size_t)cols*(size_t)nch);
        for(int y=0;y<rows;y++){
            if(!(y&31)) stop_check(L);
            const float *data=buf; if(m->type==U8){ const unsigned char *s=m->data+(size_t)y*(size_t)cols*(size_t)nch; for(int i=0;i<cols*nch;i++) buf[i]=(float)s[i]; } else data=f32(m)+(size_t)y*(size_t)cols*(size_t)nch;
            float *mean=b->mean+(size_t)cols*NM*(size_t)nch*(size_t)y; Gmm *gmm=b->gmm+(size_t)cols*NM*(size_t)y; unsigned char *used=b->modes+(size_t)cols*(size_t)y, *mask=o->data+(size_t)cols*(size_t)y;
            for(int x=0;x<cols;x++,data+=nch,gmm+=NM,mean+=NM*nch){
                int background=0, fits=0, nmodes=used[x]; float total=0.f, *mean_m=mean;
                for(int mode=0;mode<nmodes;mode++,mean_m+=nch){
                    float weight=fmaf(alpha1,gmm[mode].weight,prune); int swaps=0;
                    if(!fits){
                        float var=gmm[mode].variance, d2=0.f; for(int c=0;c<nch;c++) dData[c]=mean_m[c]-data[c];
                        if(nch==3) d2=fmaf(dData[2],dData[2],fmaf(dData[0],dData[0],dData[1]*dData[1])); else for(int c=0;c<nch;c++) d2=fmaf(dData[c],dData[c],d2);
                        if(total<TB && d2<Tb*var) background=1;
                        if(d2<Tg*var){
                            fits=1; weight+=alphaT; float k=alphaT/weight; for(int c=0;c<nch;c++) mean_m[c]=fmaf(-k,dData[c],mean_m[c]);
                            float vn=fmaf(k,d2-var,var); vn=vn>var_min?vn:var_min; vn=vn<var_max?vn:var_max; gmm[mode].variance=vn;
                            for(int i=mode;i>0;i--){ if(weight<gmm[i-1].weight) break; swaps++; Gmm t=gmm[i]; gmm[i]=gmm[i-1]; gmm[i-1]=t; for(int c=0;c<nch;c++){ float u=mean[i*nch+c]; mean[i*nch+c]=mean[(i-1)*nch+c]; mean[(i-1)*nch+c]=u; } }
                        }
                    }
                    if(weight<-prune){ weight=0.0; nmodes--; }
                    gmm[mode-swaps].weight=weight; total+=weight;
                }
                float inv=0.f; if(fabsf(total)>FLT_EPSILON) inv=1.f/total;
                for(int mode=0;mode<nmodes;mode++) gmm[mode].weight*=inv;
                if(!fits && alphaT>0.f){
                    int mode=nmodes==NM?NM-1:nmodes++;
                    if(nmodes==1) gmm[mode].weight=1.f; else { gmm[mode].weight=alphaT; for(int i=0;i<nmodes-1;i++) gmm[i].weight*=alpha1; }
                    for(int c=0;c<nch;c++) mean[mode*nch+c]=data[c];
                    gmm[mode].variance=var_init;
                    for(int i=nmodes-1;i>0;i--){ if(alphaT<gmm[i-1].weight) break; Gmm t=gmm[i]; gmm[i]=gmm[i-1]; gmm[i-1]=t; for(int c=0;c<nch;c++){ float u=mean[i*nch+c]; mean[i*nch+c]=mean[(i-1)*nch+c]; mean[(i-1)*nch+c]=u; } }
                }
                used[x]=(unsigned char)nmodes;
                mask[x]=background?0:b->shadows && mog2_shadow(data,nch,nmodes,gmm,mean,Tb,TB,tau)?127:255;
            }
        }
        return 0;
    }
    const int NN=7, knn=2, nd=nch+1; int Ks=log_ratio(0.7,rate)+1, Km=log_ratio(0.4,rate)-Ks+1, Kl=log_ratio(0.1,rate)-Ks-Km+1, nupdate[3]; nupdate[0]=Ks/NN+1; nupdate[1]=Km/NN+1; nupdate[2]=Kl/NN+1;
    const unsigned char *data=m->data; unsigned char *model=b->model;
    for(size_t i=0;i<px;i++,data+=nch,model+=NN*3*nd){
        if(!(i&8191)) stop_check(L);
        unsigned char include=0; int result=knn_check(data,nch,model,b->threshold,knn,0.5f,b->shadows,&include);
        long ol=nd*(b->index[2][i]+NN*2), om=nd*(b->index[1][i]+NN), os=nd*b->index[0][i];
        if(b->nextu[2][i]==b->counter[2]){ memcpy(model+ol,model+om,(size_t)nd); b->index[2][i]=(unsigned char)(b->index[2][i]>=NN-1?0:b->index[2][i]+1); }
        if(b->nextu[1][i]==b->counter[1]){ memcpy(model+om,model+os,(size_t)nd); b->index[1][i]=(unsigned char)(b->index[1][i]>=NN-1?0:b->index[1][i]+1); }
        if(b->nextu[0][i]==b->counter[0]){ memcpy(model+os,data,(size_t)nch); model[os+nch]=include; b->index[0][i]=(unsigned char)(b->index[0][i]>=NN-1?0:b->index[0][i]+1); }
        o->data[i]=result==0?255:result==1?0:127;
    }
    lua_rawgetp(L,LUA_REGISTRYINDEX,&RNG_KEY); uint64_t rng=lua_isinteger(L,-1)?(uint64_t)lua_tointeger(L,-1):0xffffffffu; lua_pop(L,1);
    for(int i=0;i<3;i++){ b->counter[i]++; if(b->counter[i]>=nupdate[i] || nupdate[i]<1){ b->counter[i]=0; randu_u8(&rng,b->nextu[i],px,nupdate[i]<1?1:nupdate[i]); } }      /* the order of the library: short, mid, long */
    lua_pushinteger(L,(lua_Integer)rng); lua_rawsetp(L,LUA_REGISTRYINDEX,&RNG_KEY);
    return 0;
}
/* (model) -> rows, columns, channels, element type as image_cv.c numbers it | nothing before the first frame */
static int v_bg_info(lua_State *L){ Bg *b=(Bg*)luaL_checkudata(L,1,BG_MT); if(!b->nframes) return 0; lua_pushinteger(L,b->rows); lua_pushinteger(L,b->cols); lua_pushinteger(L,b->ch); lua_pushinteger(L,b->type); return 4; }
/* (model, matrix of the frames' size and kind, written) -> true | false when the library has no background for such frames */
static int v_bg_image(lua_State *L){
    Bg *b=(Bg*)luaL_checkudata(L,1,BG_MT); Mat *o=mat(L,2); const int nch=b->ch; const size_t px=(size_t)b->rows*(size_t)b->cols;
    if(!b->nframes || o->rows!=b->rows || o->cols!=b->cols || o->ch!=nch || o->type!=b->type || (nch!=1 && nch!=3)){ lua_pushboolean(L,0); return 1; }
    if(b->kind==MOG2){
        const Gmm *gmm=b->gmm; const float *mean=b->mean;
        for(size_t i=0;i<px;i++,gmm+=5,mean+=5*nch){
            float v[3]={0,0,0}, total=0.f; int nmodes=b->modes[i];
            for(int g=0;g<nmodes;g++){ for(int c=0;c<nch;c++) v[c]=fmaf(gmm[g].weight,mean[g*nch+c],v[c]); total+=gmm[g].weight; if(total>0.9f) break; }
            float inv=0.f; if(fabsf(total)>FLT_EPSILON) inv=1.f/total;
            for(int c=0;c<nch;c++){ float r=v[c]*inv; if(o->type==U8){ int q=rnd(r); o->data[i*(size_t)nch+(size_t)c]=(unsigned char)(q<0?0:q>255?255:q); } else ((float*)(void*)o->data)[i*(size_t)nch+(size_t)c]=r; }
        }
    } else {
        const unsigned char *model=b->model; const int nd=nch+1;
        for(size_t i=0;i<px;i++,model+=21*nd){ for(int c=0;c<nch;c++) o->data[i*(size_t)nch+(size_t)c]=0; for(int n=0;n<21;n++) if(model[n*nd+nch]){ memcpy(o->data+i*(size_t)nch,model+n*nd,(size_t)nch); break; } }
    }
    lua_pushboolean(L,1); return 1;
}

/* ---------- objects ---------- */
static int v_object(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_newuserdatauv(L,1,0); lua_pushvalue(L,1); lua_setmetatable(L,-2); return 1; }
static int v_nothing(lua_State *L){ (void)L; return 0; }
static const luaL_Reg V[]={ {"lk",v_lk}, {"ecc",v_ecc}, {"farneback",v_farneback}, {"bg_new",v_bg_new}, {"bg_apply",v_bg_apply}, {"bg_info",v_bg_info}, {"bg_image",v_bg_image}, {"object",v_object}, {NULL,NULL} };
/* -> table of the natives; "gc": a function for __gc that does nothing */
extern void moc_image_cv_h264(lua_State *L);                                 /* image_cv_h264.c: the system's video files */
int moc_image_cv_video(lua_State *L){ luaL_newlib(L,V); moc_image_cv_h264(L); lua_pushcfunction(L,v_nothing); lua_setfield(L,-2,"gc"); return 1; }
