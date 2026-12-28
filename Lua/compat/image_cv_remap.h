/* image_cv_remap.h (included by image_cv.c): warpAffine, warpPerspective, remap and resize(INTER_LINEAR_EXACT) after modules/imgproc/src/imgwarp.cpp, resize.cpp and fixedpoint.inl.hpp of OpenCV 3.4.20
   (BSD-3-Clause, third_party/opencv/LICENSE), in the order of its arithmetic: the tables of weights for 32 x 32 places within a pixel, whole numbers with 15 bits for bytes, single precision for the rest.
   tests/cvfeat (group img) compares every number with the library. */
enum { TRANSPARENT=5 };                                                      /* a border: what lies outside leaves the result as it is (0) */
static float WT2f[1024][2][2], WT4f[1024][4][4], WT8f[1024][8][8]; static short WT2i[1024][2][2], WT4i[1024][4][4], WT8i[1024][8][8];
static short sat16(int v){ return (short)(v<-32768?-32768:v>32767?32767:v); }
static int sat32(double v){ v=rint(v); return v>=2147483647.0?INT_MAX:v>-2147483648.0?(int)v:INT_MIN; }
static void weights1(int n, float x, float *c){
    if(n==2){ c[0]=1.f-x; c[1]=x; return; }
    if(n==4){ const float A=-0.75f; c[0]=((A*(x+1)-5*A)*(x+1)+8*A)*(x+1)-4*A; c[1]=((A+2)*x-(A+3))*x*x+1; c[2]=((A+2)*(1-x)-(A+3))*(1-x)*(1-x)+1; c[3]=1.f-c[0]-c[1]-c[2]; return; }
    static const double s45=0.70710678118654752440084436210485, cs[8][2]={{1,0},{-s45,-s45},{0,1},{s45,-s45},{-1,0},{s45,s45},{0,-1},{-s45,s45}};
    if(x<FLT_EPSILON){ for(int i=0;i<8;i++) c[i]=0; c[3]=1; return; }
    float sum=0; double y0=-(x+3)*PI*0.25, s0=sin(y0), c0=cos(y0); for(int i=0;i<8;i++){ double y=-(x+3-i)*PI*0.25; c[i]=(float)((cs[i][0]*s0+cs[i][1]*c0)/(y*y)); sum+=c[i]; }
    sum=1.f/sum; for(int i=0;i<8;i++) c[i]*=sum;
}
static void weights2(int n, float *tab, short *itab){
    float t[32*8]; for(int i=0;i<32;i++) weights1(n,(float)i*(1.f/32),t+i*n);
    for(int i=0;i<32;i++) for(int j=0;j<32;j++,tab+=n*n,itab+=n*n){
        int sum=0; for(int a=0;a<n;a++){ float vy=t[i*n+a]; for(int b=0;b<n;b++){ float v=vy*t[j*n+b]; tab[a*n+b]=v; sum+=itab[a*n+b]=sat16((int)lrintf(v*32768)); } }
        if(sum!=32768){ int diff=sum-32768, h=n/2, M=h*n+h, m=M; for(int a=h;a<h+2;a++) for(int b=h;b<h+2;b++){ int k=a*n+b; if(k>=n*n) continue; if(itab[k]<itab[m]) m=k; else if(itab[k]>itab[M]) M=k; } if(diff<0) itab[M]=(short)(itab[M]-diff); else itab[m]=(short)(itab[m]-diff); } }
}
#include <pthread.h>
static void init_weights(void){ weights2(2,WT2f[0][0],WT2i[0][0]); weights2(4,WT4f[0][0],WT4i[0][0]); weights2(8,WT8f[0][0],WT8i[0][0]); }
static void weights_ready(void){
    static pthread_once_t once = PTHREAD_ONCE_INIT;
    pthread_once(&once, init_weights);
}
#define CAST_U8(v)  (((v)+16384)>>15<0?0:((v)+16384)>>15>255?255:(uint8_t)(((v)+16384)>>15))
#define CAST_U16(v) (uint16_t)fminf(fmaxf(rintf(v),0.f),65535.f)
#define CAST_S16(v) (int16_t)fminf(fmaxf(rintf(v),-32768.f),32767.f)
#define CAST_SAME(v) (v)
/* One row of the result: xy the whole pixels, at the place among the 1024 tables of weights. n: 2, 4 or 8 weights each way. */
#define REMAP_ROW(NAME,T,WT,AT,T2,T4,T8,ONE,CAST) \
static void NAME(const Mat *m, T *D, const short *xy, const unsigned short *at, int count, int n, int b, const T *cval){ \
    const int cn=m->ch, W=m->cols, H=m->rows; const T *S0=(const T*)(const void*)m->data; const size_t step=(size_t)W*(size_t)cn; \
    for(int i=0;i<count;i++,D+=cn){ int sx=xy[2*i], sy=xy[2*i+1]; \
        if(n==2){ const AT *w=T2[at[i]][0]; \
            if(sx>=0 && sy>=0 && sx<W-1 && sy<H-1){ const T *S=S0+(size_t)sy*step+(size_t)sx*(size_t)cn; for(int k=0;k<cn;k++){ WT t=S[k]*w[0]+S[k+cn]*w[1]+S[step+(size_t)k]*w[2]+S[step+(size_t)k+(size_t)cn]*w[3]; D[k]=CAST(t); } continue; } \
            if(b==TRANSPARENT) continue; \
            if(b==CONSTANT && (sx>=W || sx+1<0 || sy>=H || sy+1<0)){ for(int k=0;k<cn;k++) D[k]=cval[k]; continue; } \
            int x0=border(sx,W,b), x1=border(sx+1,W,b), y0=border(sy,H,b), y1=border(sy+1,H,b); \
            const T *v0=x0>=0 && y0>=0?S0+(size_t)y0*step+x0*cn:cval, *v1=x1>=0 && y0>=0?S0+(size_t)y0*step+x1*cn:cval, *v2=x0>=0 && y1>=0?S0+(size_t)y1*step+x0*cn:cval, *v3=x1>=0 && y1>=0?S0+(size_t)y1*step+x1*cn:cval; \
            for(int k=0;k<cn;k++){ WT t=v0[k]*w[0]+v1[k]*w[1]+v2[k]*w[2]+v3[k]*w[3]; D[k]=CAST(t); } continue; } \
        const AT *w=n==4?T4[at[i]][0]:T8[at[i]][0]; const int back=n/2-1; int x[8], y[8]; sx-=back; sy-=back; \
        if(sx>=0 && sy>=0 && sx<W-n+1 && sy<H-n+1){ const T *S=S0+(size_t)sy*step+(size_t)sx*(size_t)cn; \
            for(int k=0;k<cn;k++,S++){ const T *s=S; WT sum=0; \
                if(n==4){ sum=s[0]*w[0]+s[cn]*w[1]+s[cn*2]*w[2]+s[cn*3]*w[3]; for(int r=1;r<4;r++){ s+=step; const AT *q=w+4*r; sum+=s[0]*q[0]+s[cn]*q[1]+s[cn*2]*q[2]+s[cn*3]*q[3]; } } \
                else for(int r=0;r<8;r++,s+=step){ const AT *q=w+8*r; sum+=s[0]*q[0]+s[cn]*q[1]+s[cn*2]*q[2]+s[cn*3]*q[3]+s[cn*4]*q[4]+s[cn*5]*q[5]+s[cn*6]*q[6]+s[cn*7]*q[7]; } \
                D[k]=CAST(sum); } continue; } \
        if(b==TRANSPARENT && (sx+back<0 || sx+back>=W || sy+back<0 || sy+back>=H)) continue; \
        const int e=b==TRANSPARENT?REFLECT101:b; if(e==CONSTANT && (sx>=W || sx+n<=0 || sy>=H || sy+n<=0)){ for(int k=0;k<cn;k++) D[k]=cval[k]; continue; } \
        for(int r=0;r<n;r++){ x[r]=border(sx+r,W,e); y[r]=border(sy+r,H,e); } \
        for(int k=0;k<cn;k++){ WT cv=cval[k], sum=cv*ONE; for(int r=0;r<n;r++){ if(y[r]<0) continue; const T *s=S0+(size_t)y[r]*step+k; const AT *q=w+n*r; for(int c=0;c<n;c++) if(x[c]>=0) sum+=(s[x[c]*cn]-cv)*q[c]; } D[k]=CAST(sum); } \
    } }
REMAP_ROW(remap_u8,uint8_t,int,short,WT2i,WT4i,WT8i,32768,CAST_U8)
REMAP_ROW(remap_u16,uint16_t,float,float,WT2f,WT4f,WT8f,1,CAST_U16)
REMAP_ROW(remap_s16,int16_t,float,float,WT2f,WT4f,WT8f,1,CAST_S16)
REMAP_ROW(remap_f32,float,float,float,WT2f,WT4f,WT8f,1,CAST_SAME)
REMAP_ROW(remap_f64,double,double,float,WT2f,WT4f,WT8f,1,CAST_SAME)
static void remap_near(const Mat *m, unsigned char *D, const short *xy, int count, int b, const unsigned char *cval){
    const size_t e=(size_t)m->ch*SIZE[m->type], step=(size_t)m->cols*e; const int W=m->cols, H=m->rows;
    for(int i=0;i<count;i++,D+=e){ int x=xy[2*i], y=xy[2*i+1]; if(x<0 || y<0 || x>=W || y>=H){ if(b==TRANSPARENT) continue; if(b==CONSTANT){ memcpy(D,cval,e); continue; } x=border(x,W,b); y=border(y,H,b); } memcpy(D,m->data+(size_t)y*step+(size_t)x*e,e); }
}
/* how: 0 nearest, 2, 4 or 8 weights */
static void remap_row(const Mat *m, Mat *o, int row, int from, const short *xy, const unsigned short *at, int count, int how, int b, const unsigned char *cval){
    unsigned char *D=o->data+((size_t)row*(size_t)o->cols+(size_t)from)*(size_t)o->ch*SIZE[o->type]; void *d=D; const void *c=cval;
    if(!how){ remap_near(m,D,xy,count,b,cval); return; }
    switch(m->type){ case U8: remap_u8(m,(uint8_t*)d,xy,at,count,how,b,(const uint8_t*)c); break; case U16: remap_u16(m,(uint16_t*)d,xy,at,count,how,b,(const uint16_t*)c); break; case S16: remap_s16(m,(int16_t*)d,xy,at,count,how,b,(const int16_t*)c); break;
        case F32: remap_f32(m,(float*)d,xy,at,count,how,b,(const float*)c); break; default: remap_f64(m,(double*)d,xy,at,count,how,b,(const double*)c); }
}
static int taps_arg(lua_State *L, int i){ static const char *const I[]={"nearest","linear","cubic","area","bilinear","lanczos4",NULL}; static const int N[]={0,2,4,2,2,8}; return N[luaL_checkoption(L,i,"linear",I)]; }
static int warp_border(lua_State *L, int i){ const char *s=lua_tostring(L,i); return s && !strcmp(s,"transparent")?TRANSPARENT:border_arg(L,i,CONSTANT); }
/* the value outside, as one pixel of m: userdata on the stack */
static const unsigned char *outside_pixel(lua_State *L, int i, const Mat *m){ double *v=room(L,(size_t)m->ch*2); Mat one=*m; one.rows=one.cols=1; one.data=(unsigned char*)(v+m->ch); list_arg(L,i,v,m->ch,0); put_row(&one,0,v); return one.data; }
/* The library has these sums in single precision for five kinds of number only. */
static int remap_can(const Mat *m, int how){ return !how || (m->type!=S8 && m->type!=S32); }
/* (src, {9 numbers: source -> destination}, affine, width, height, interpolation, border, value) | nothing: this kind of number is not computed here */
static int k_warp_map(lua_State *L){
    Mat *m=mat(L,1); double M[9]; list_arg(L,2,M,9,0); const int affine=lua_toboolean(L,3); lua_Integer w=luaL_checkinteger(L,4), h=luaL_checkinteger(L,5); const int how=taps_arg(L,6), b=warp_border(L,7);
    if(w<1 || h<1 || w>65535 || h>65535) return luaL_error(L,"image.cv: invalid output size"); if(!remap_can(m,how)) return 0;
    weights_ready(); const unsigned char *cval=outside_pixel(L,8,m); Mat *o=mat_new(L,(int)h,(int)w,m->ch,m->type); const int place=lua_gettop(L); short *xy=(short*)lua_newuserdatauv(L,6*(size_t)w,0); unsigned short *at=(unsigned short*)(xy+2*w);
    double done=0; const double work=(double)w*m->ch*(how?how*how:1);
    if(affine){
        double D=M[0]*M[4]-M[1]*M[3]; D=D!=0?1./D:0; double A11=M[4]*D, A22=M[0]*D; M[0]=A11; M[1]*=-D; M[3]*=-D; M[4]=A22; double b1=-M[0]*M[2]-M[1]*M[5], b2=-M[3]*M[2]-M[4]*M[5]; M[2]=b1; M[5]=b2;
        int *dx=(int*)lua_newuserdatauv(L,sizeof(int)*2*(size_t)w,0), *dy=dx+w; const int add=how?16:512; for(int x=0;x<w;x++){ dx[x]=sat32(M[0]*x*1024); dy[x]=sat32(M[3]*x*1024); }
        for(int y=0;y<h;y++){ check_stop(L,y); toil(L,&done,work); unsigned X0=(unsigned)sat32((M[1]*y+M[2])*1024)+(unsigned)add, Y0=(unsigned)sat32((M[4]*y+M[5])*1024)+(unsigned)add;
            for(int x=0;x<w;x++){ int X=(int)(X0+(unsigned)dx[x])>>(how?5:10), Y=(int)(Y0+(unsigned)dy[x])>>(how?5:10); if(how){ at[x]=(unsigned short)((Y&31)*32+(X&31)); X>>=5; Y>>=5; } xy[2*x]=sat16(X); xy[2*x+1]=sat16(Y); }
            remap_row(m,o,y,0,xy,at,(int)w,how,b,cval); }
    } else {
        const double *s=M; double t[9], d=s[0]*(s[4]*s[8]-s[5]*s[7])-s[1]*(s[3]*s[8]-s[5]*s[6])+s[2]*(s[3]*s[7]-s[4]*s[6]);
        if(d!=0){ d=1./d; t[0]=(s[4]*s[8]-s[5]*s[7])*d; t[1]=(s[2]*s[7]-s[1]*s[8])*d; t[2]=(s[1]*s[5]-s[2]*s[4])*d; t[3]=(s[5]*s[6]-s[3]*s[8])*d; t[4]=(s[0]*s[8]-s[2]*s[6])*d; t[5]=(s[2]*s[3]-s[0]*s[5])*d; t[6]=(s[3]*s[7]-s[4]*s[6])*d; t[7]=(s[1]*s[6]-s[0]*s[7])*d; t[8]=(s[0]*s[4]-s[1]*s[3])*d; }
        else memset(t,0,sizeof t);
        const int bh=h<16?(int)h:16, bw=w<1024/bh?(int)w:1024/bh;           /* the library's blocks: the sums start anew at each */
        for(int y=0;y<h;y++){ check_stop(L,y); toil(L,&done,work); for(int x=0;x<w;x+=bw){ const int n=w-x<bw?(int)w-x:bw; double X0=t[0]*x+t[1]*y+t[2], Y0=t[3]*x+t[4]*y+t[5], W0=t[6]*x+t[7]*y+t[8];
            for(int i=0;i<n;i++){ double W=W0+t[6]*i; W=W!=0?(how?32.:1.)/W:0; double U=(X0+t[0]*i)*W, V=(Y0+t[3]*i)*W; if(i<(n&~15)){ U=round(U); V=round(V); }      /* sixteen at a time: halves go away from zero there */ int X=sat32(U), Y=sat32(V); if(how){ at[i]=(unsigned short)((Y&31)*32+(X&31)); X>>=5; Y>>=5; } xy[2*i]=sat16(X); xy[2*i+1]=sat16(Y); }
            remap_row(m,o,y,x,xy,at,n,how,b,cval); } }
    }
    lua_pushvalue(L,place); return 1;
}
/* (src, map x, map y or nil, interpolation, border, value) | nothing */
static int k_remap_map(lua_State *L){
    Mat *m=mat(L,1), *X=mat(L,2), *Y=lua_isnoneornil(L,3)?NULL:mat(L,3); const int how=taps_arg(L,4), b=warp_border(L,5);
    if(Y?(X->rows!=Y->rows || X->cols!=Y->cols || X->ch!=1 || Y->ch!=1):X->ch!=2) return luaL_error(L,"image.cv.remap: map_x and map_y must have the same size"); if(!remap_can(m,how)) return 0;
    weights_ready(); const unsigned char *cval=outside_pixel(L,6,m); Mat *o=mat_new(L,X->rows,X->cols,m->ch,m->type); int w=X->cols; short *xy=(short*)lua_newuserdatauv(L,6*(size_t)w,0); unsigned short *at=(unsigned short*)(xy+2*w);
    double done=0; for(int y=0;y<X->rows;y++){ check_stop(L,y); toil(L,&done,(double)w*m->ch*(how?how*how:1)); for(int x=0;x<w;x++){ float u=(float)get_at(X,y,x,0), v=(float)(Y?get_at(Y,y,x,0):get_at(X,y,x,1)); int p=sat32((double)(how?u*32:u)), q=sat32((double)(how?v*32:v)); if(how){ at[x]=(unsigned short)((q&31)*32+(p&31)); p>>=5; q>>=5; } xy[2*x]=sat16(p); xy[2*x+1]=sat16(q); }
        remap_row(m,o,y,0,xy,at,w,how,b,cval); }
    lua_pushvalue(L,-2); return 1;
}
/* resize with INTER_LINEAR, INTER_CUBIC and INTER_LANCZOS4 of the kinds of number that are not bytes: weights in single precision, first along the rows, then down; at exactly half the size linear is the mean of four.
   The library makes the first values of a row four or eight at a time, there products and sums are rounded in another order than in the rest: kept as it is. */
#define RESIZE_ROWS(NAME,T,WT,STEP,CAST) \
static void NAME##_across(const T *S, WT *D, const int *ofs, const float *al, int n, int sw, int dw, int cn, int lo, int hi){ \
    int x=0; if(n==2){ const int four=STEP?hi&~3:0; for(;x<four;x++){ WT p=S[ofs[x]]*al[2*x], q=S[ofs[x]+cn]*al[2*x+1]; D[x]=p+q; } \
        for(;x<hi;x++) D[x]=S[ofs[x]]*al[2*x]+S[ofs[x]+cn]*al[2*x+1]; for(;x<dw;x++) D[x]=(WT)S[ofs[x]]; return; } \
    for(int limit=lo;;limit=dw){ \
        for(;x<limit;x++){ const float *a=al+(size_t)x*(size_t)n; WT v=0; for(int j=0;j<n;j++){ int s=ofs[x]+(j-n/2+1)*cn; while(s<0) s+=cn; while(s>=sw) s-=cn; v+=S[s]*a[j]; } D[x]=v; } \
        if(limit==dw) return; \
        for(;x<hi;x++){ const float *a=al+(size_t)x*(size_t)n; const T *s=S+ofs[x]; \
            if(n==4) D[x]=s[-cn]*a[0]+s[0]*a[1]+s[cn]*a[2]+s[cn*2]*a[3]; else D[x]=s[-cn*3]*a[0]+s[-cn*2]*a[1]+s[-cn]*a[2]+s[0]*a[3]+s[cn]*a[4]+s[cn*2]*a[5]+s[cn*3]*a[6]+s[cn*4]*a[7]; } } \
} \
static void NAME##_down(WT *const *r, T *D, const float *be, int n, int w){ \
    WT b[8]; for(int i=0;i<n;i++) b[i]=be[i]; const WT *S0=r[0], *S1=r[1]; int x=0; \
    if(STEP){ for(;x<=w-STEP;x+=STEP) for(int i=x;i<x+STEP;i++){ WT v=r[n-1][i]*b[n-1]; for(int k=n-2;k>=0;k--) v=r[k][i]*b[k]+v; D[i]=CAST(v); } } \
    if(n==2){ for(;x<w;x++) D[x]=CAST(S0[x]*b[0]+S1[x]*b[1]); return; } \
    if(n==4){ const WT *S2=r[2], *S3=r[3]; for(;x<w;x++) D[x]=CAST(S0[x]*b[0]+S1[x]*b[1]+S2[x]*b[2]+S3[x]*b[3]); return; } \
    for(;x<=w-4;x+=4) for(int i=x;i<x+4;i++){ WT v=r[0][i]*b[0]; for(int k=1;k<8;k++) v+=r[k][i]*b[k]; D[i]=CAST(v); } \
    for(;x<w;x++) D[x]=CAST(r[0][x]*b[0]+r[1][x]*b[1]+r[2][x]*b[2]+r[3][x]*b[3]+r[4][x]*b[4]+r[5][x]*b[5]+r[6][x]*b[6]+r[7][x]*b[7]); \
} \
static void NAME(const Mat *m, Mat *o, int y, const int *ofs, const int *rows, const float *al, const float *be, int n, int lo, int hi, void *lines, int *have){ \
    const int cn=m->ch, sw=m->cols*cn, dw=o->cols*cn; WT *r[8]; \
    for(int k=0;k<n;k++){ int s=rows[y]-n/2+1+k; s=s<0?0:s>=m->rows?m->rows-1:s; r[k]=(WT*)lines+(size_t)(s%n)*(size_t)dw; if(have[s%n]!=s){ have[s%n]=s; NAME##_across((const T*)(const void*)m->data+(size_t)s*(size_t)sw,r[k],ofs,al,n,sw,dw,cn,lo*cn,hi*cn); } } \
    NAME##_down(r,(T*)(void*)o->data+(size_t)y*(size_t)dw,be+(size_t)y*(size_t)n,n,dw); \
}
RESIZE_ROWS(resize_u16,uint16_t,float,8,CAST_U16)
RESIZE_ROWS(resize_s16,int16_t,float,8,CAST_S16)
RESIZE_ROWS(resize_f32k,float,float,4,CAST_SAME)
RESIZE_ROWS(resize_f64,double,double,0,CAST_SAME)
static int floor_of(float v){ int i=(int)v; return i-((float)i>v); }
/* INTER_AREA of the same kinds of number, from a larger picture to a smaller one: whole steps are plain means, others weighted sums. */
typedef struct { int si, di; float a; } AreaPart;
static int area_parts(int from, int to, double scale, AreaPart *t){
    int k=0; for(int d=0;d<to;d++){ double a=d*scale, b=a+scale, cell=fmin(scale,from-a); int s1=(int)ceil(a), s2=(int)floor(b); if(s2>from-1) s2=from-1; if(s1>s2) s1=s2;
        if(s1-a>1e-3) t[k++]=(AreaPart){s1-1,d,(float)((s1-a)/cell)};
        for(int s=s1;s<s2;s++) t[k++]=(AreaPart){s,d,(float)(1.0/cell)};
        if(b-s2>1e-3) t[k++]=(AreaPart){s2,d,(float)(fmin(fmin(b-s2,1.),cell)/cell)}; }
    return k;
}
#define AREA_ROWS(NAME,T,WT,CAST) \
static void NAME##_whole(const Mat *m, Mat *o, int y, int ix, int iy){ \
    const int cn=m->ch, area=ix*iy; const float scale=1.f/(float)area; const size_t sl=(size_t)m->cols*(size_t)cn; const T *S0=(const T*)(const void*)m->data+(size_t)y*(size_t)iy*sl; T *D=(T*)(void*)o->data+(size_t)y*(size_t)o->cols*(size_t)cn; \
    for(int x=0;x<o->cols;x++) for(int c=0;c<cn;c++){ const T *S=S0+(size_t)x*(size_t)ix*(size_t)cn+c; WT v=0; int k=0; \
        for(;k<=area-4;k+=4) v+=S[(size_t)(k/ix)*sl+(size_t)(k%ix*cn)]+S[(size_t)((k+1)/ix)*sl+(size_t)((k+1)%ix*cn)]+S[(size_t)((k+2)/ix)*sl+(size_t)((k+2)%ix*cn)]+S[(size_t)((k+3)/ix)*sl+(size_t)((k+3)%ix*cn)]; \
        for(;k<area;k++) v+=S[(size_t)(k/ix)*sl+(size_t)(k%ix*cn)]; *D++=CAST(v*scale); } \
} \
static void NAME##_parts(const Mat *m, Mat *o, int y, const AreaPart *X, int nx, const AreaPart *Y, const AreaPart *end, void *room2){ \
    const int cn=m->ch, dw=o->cols*cn; WT *buf=(WT*)room2, *sum=buf+dw; int first=1; T *D=(T*)(void*)o->data+(size_t)y*(size_t)dw; for(int i=0;i<dw;i++) sum[i]=0; \
    for(;Y<end && Y->di==y;Y++,first=0){ const T *S=(const T*)(const void*)m->data+(size_t)Y->si*(size_t)m->cols*(size_t)cn; const WT beta=Y->a; for(int i=0;i<dw;i++) buf[i]=0; \
        for(int k=0;k<nx;k++){ const WT alpha=X[k].a; const T *s=S+X[k].si*cn; WT *b=buf+X[k].di*cn; for(int c=0;c<cn;c++) b[c]+=s[c]*alpha; } \
        if(first && y) for(int i=0;i<dw;i++) sum[i]=beta*buf[i]; else for(int i=0;i<dw;i++) sum[i]+=beta*buf[i]; } \
    for(int i=0;i<dw;i++) D[i]=CAST(sum[i]); \
}
AREA_ROWS(area_u16,uint16_t,float,CAST_U16)
AREA_ROWS(area_s16,int16_t,float,CAST_S16)
AREA_ROWS(area_f32,float,float,CAST_SAME)
AREA_ROWS(area_f64,double,double,CAST_SAME)
#define AREA_CALL(PART,...) switch(m->type){ case U16: area_u16##PART(__VA_ARGS__); break; case S16: area_s16##PART(__VA_ARGS__); break; case F32: area_f32##PART(__VA_ARGS__); break; default: area_f64##PART(__VA_ARGS__); }
/* (src, width, height, interpolation) | nothing: this kind of number is not computed here */
static int k_resize_map(lua_State *L){
    Mat *m=mat(L,1); lua_Integer w=luaL_checkinteger(L,2), h=luaL_checkinteger(L,3); const int n=taps_arg(L,4), area=!strcmp(luaL_optstring(L,4,""),"area"), cn=m->ch, W=m->cols, H=m->rows; if(w<1 || h<1 || w>65535 || h>65535) return luaL_error(L,"image.cv.resize: invalid output size");
    if(!n || m->type==U8 || m->type==S8 || m->type==S32 || W<1 || H<1) return 0;
    Mat *o=mat_new(L,(int)h,(int)w,cn,m->type); if(w==W && h==H){ memcpy(o->data,m->data,bytes_of(m)); return 1; }
    const double sx=1./((double)w/W), sy=1./((double)h/H); const size_t sl=(size_t)W*(size_t)cn, dl=(size_t)w*(size_t)cn;
    double done=0; const double work=(double)dl*2*n+(double)sl*(sy>1?sy:1);
    if(n==2 && fabs(sx-2)<DBL_EPSILON && fabs(sy-2)<DBL_EPSILON){
        const int even=cn==1 || cn==3 || cn==4, four=cn==1 || cn==4?(int)dl&~3:0;
        for(int y=0;y<h;y++){ check_stop(L,y); toil(L,&done,work); for(size_t i=0;i<dl;i++){ const size_t a=2*(size_t)y*sl+2*(i-i%(size_t)cn)+i%(size_t)cn, b=a+(size_t)cn, c=a+sl, d=b+sl, at=(size_t)y*dl+i;
            if(m->type==U16){ const uint16_t *S=(const uint16_t*)(const void*)m->data; int v=S[a]+S[b]+S[c]+S[d]; ((uint16_t*)(void*)o->data)[at]=even?(uint16_t)((v+2)>>2):CAST_U16((float)v*0.25f); }
            else if(m->type==S16){ const int16_t *S=(const int16_t*)(const void*)m->data; int v=S[a]+S[b]+S[c]+S[d]; ((int16_t*)(void*)o->data)[at]=even?(int16_t)((v+2)>>2):CAST_S16((float)v*0.25f); }
            else if(m->type==F32){ const float *S=(const float*)(const void*)m->data; float v=S[a]+S[b]; if((int)i<four){ float u=S[c]+S[d]; v+=u; } else { v+=S[c]; v+=S[d]; } ((float*)(void*)o->data)[at]=v*0.25f; }
            else { const double *S=(const double*)(const void*)m->data; ((double*)(void*)o->data)[at]=(S[a]+S[b]+S[c]+S[d])*0.25; } } }
        return 1;
    }
    if(area && sx>=1 && sy>=1){
        const int ix=(int)rint(sx), iy=(int)rint(sy); if(fabs(sx-ix)<DBL_EPSILON && fabs(sy-iy)<DBL_EPSILON){ for(int y=0;y<h;y++){ check_stop(L,y); toil(L,&done,work); AREA_CALL(_whole,m,o,y,ix,iy) } return 1; }
        AreaPart *X=(AreaPart*)lua_newuserdatauv(L,sizeof(AreaPart)*2*((size_t)W+(size_t)H),0), *Y=X+2*(size_t)W; const int nx=area_parts(W,(int)w,sx,X), ny=area_parts(H,(int)h,sy,Y); void *tmp=lua_newuserdatauv(L,sizeof(double)*2*dl,0);
        const AreaPart *at=Y, *end=Y+ny; for(int y=0;y<h;y++){ check_stop(L,y); toil(L,&done,work); while(at<end && at->di<y) at++; AREA_CALL(_parts,m,o,y,X,nx,at,end,tmp) }
        lua_pop(L,2); return 1;
    }
    const size_t wide=m->type==F64?sizeof(double):sizeof(float); void *lines=lua_newuserdatauv(L,wide*dl*(size_t)n,0);
    int *ofs=(int*)lua_newuserdatauv(L,sizeof(int)*(dl+(size_t)h)+sizeof(float)*(size_t)n*(dl+(size_t)h),0), *rows=ofs+dl, lo=0, hi=(int)w, have[8]={-1,-1,-1,-1,-1,-1,-1,-1}; float *al=(float*)(rows+h), *be=al+(size_t)n*dl;
    const double ux=(double)w/W, uy=(double)h/H;                                  /* area to a larger picture: linear with steeper weights */
    for(int x=0;x<w;x++){ float f; int s; if(area){ s=(int)floor(x*sx); f=(float)((x+1)-(s+1)*ux); f=f<=0?0.f:f-(float)floor_of(f); } else { f=(float)((x+0.5)*sx-0.5); s=floor_of(f); f-=(float)s; } if(s<n/2-1){ lo=x+1; if(s<0 && n==2){ f=0; s=0; } } if(s+n/2>=W){ if(x<hi) hi=x; if(s>=W-1 && n==2){ f=0; s=W-1; } }
        float c[8]; weights1(n,f,c); for(int k=0;k<cn;k++){ ofs[x*cn+k]=s*cn+k; memcpy(al+(size_t)(x*cn+k)*(size_t)n,c,sizeof(float)*(size_t)n); } }
    for(int y=0;y<h;y++){ float f; if(area){ rows[y]=(int)floor(y*sy); f=(float)((y+1)-(rows[y]+1)*uy); f=f<=0?0.f:f-(float)floor_of(f); } else { f=(float)((y+0.5)*sy-0.5); rows[y]=floor_of(f); f-=(float)rows[y]; } weights1(n,f,be+(size_t)y*(size_t)n); }
    for(int y=0;y<h;y++){ check_stop(L,y); toil(L,&done,work); switch(m->type){ case U16: resize_u16(m,o,y,ofs,rows,al,be,n,lo,hi,lines,have); break; case S16: resize_s16(m,o,y,ofs,rows,al,be,n,lo,hi,lines,have); break;
        case F32: resize_f32k(m,o,y,ofs,rows,al,be,n,lo,hi,lines,have); break; default: resize_f64(m,o,y,ofs,rows,al,be,n,lo,hi,lines,have); } }
    lua_pop(L,2); return 1;
}
/* INTER_LINEAR_EXACT: fixed-point numbers with F bits behind the point; whole kinds of number only. */
static void exact_line(int from, int to, int F, int *ofs, int64_t *w, int *lo, int *hi){
    volatile double inv=(double)to/from, scale=1./inv; const double one=(double)((int64_t)1<<F); int a=0, b=to;                      /* volatile: no fused operations, the library computes this in software */
    for(int v=0;v<to;v++){ volatile double f=scale*((double)v+0.5); f=f-0.5; double k=floor(f); ofs[v]=0; w[2*v]=(int64_t)one; w[2*v+1]=0;
        if(k>=0 && from>1){ if(k<from-1){ ofs[v]=(int)k; volatile double r=f-k; r=r*one; w[2*v+1]=(int64_t)rint(r); w[2*v]=(int64_t)one-w[2*v+1]; } else { ofs[v]=from-1; if(v<b) b=v; } } else if(v+1>a) a=v+1; }
    *lo=a; *hi=b;
}
static int64_t fixed_mul(int64_t a, int64_t b){ __int128 p=(__int128)a*b; int neg=p<0; if(neg) p=-p; p=(p+((int64_t)1<<31))>>32; return (int64_t)(neg?-p:p); }
static void exact_across(const Mat *m, int y, const int *ofs, const int64_t *w, int lo, int hi, int F, int64_t *d, int width){
    const int ch=m->ch, last=m->cols-1; for(int x=0;x<width;x++) for(int c=0;c<ch;c++){ if(x<lo || x>=hi) d[x*ch+c]=(int64_t)get_at(m,y,x<lo?0:last,c)*((int64_t)1<<F); else d[x*ch+c]=w[2*x]*(int64_t)get_at(m,y,ofs[x],c)+w[2*x+1]*(int64_t)get_at(m,y,ofs[x]+1,c); }
}
static int k_resize_exact(lua_State *L){                                     /* (src, width, height) */
    Mat *m=mat(L,1); lua_Integer w=luaL_checkinteger(L,2), h=luaL_checkinteger(L,3); if(w<1 || h<1 || w>65535 || h>65535) return luaL_error(L,"image.cv.resize: invalid output size"); if(m->type>S32) return luaL_argerror(L,1,"whole numbers expected");
    Mat *o=mat_new(L,(int)h,(int)w,m->ch,m->type); const int F=m->type==U8?8:m->type==S32?32:16; const size_t n=(size_t)w*(size_t)m->ch; int lx, hx, ly, hy, have[2]={-1,-1};
    int64_t *wx=(int64_t*)lua_newuserdatauv(L,(sizeof(int64_t)*2+sizeof(int))*(size_t)(w+h)+sizeof(int64_t)*2*n,0), *wy=wx+2*w, *line[2]={wy+2*h,wy+2*h+n}; int *ox=(int*)(line[1]+n), *oy=ox+w; double *out=room(L,n);
    exact_line(m->cols,(int)w,F,ox,wx,&lx,&hx); exact_line(m->rows,(int)h,F,oy,wy,&ly,&hy);
    double done=0; for(int y=0;y<h;y++){ check_stop(L,y); toil(L,&done,4.0*(double)n); const int edge=y<ly || y>=hy, r=y<ly?0:y>=hy?m->rows-1:oy[y]; for(int k=r;k<=r+!edge;k++) if(have[k&1]!=k){ have[k&1]=k; exact_across(m,k,ox,wx,lx,hx,F,line[k&1],(int)w); }
        const int64_t *a=line[r&1], *b=line[(r+1)&1], p=wy[2*y], q=wy[2*y+1]; const int G=edge || F==32?F:2*F;
        for(size_t i=0;i<n;i++){ int64_t v=edge?a[i]:F==32?fixed_mul(a[i],p)+fixed_mul(b[i],q):a[i]*p+b[i]*q; out[i]=(double)((v+((int64_t)1<<(G-1)))>>G); } put_row(o,y,out); }
    lua_pop(L,2); return 1;
}
