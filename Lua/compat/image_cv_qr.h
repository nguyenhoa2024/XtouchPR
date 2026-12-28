/* QR codes of cv.objdetect.qr_code_detector, part of image_cv_feat.c. Finding the codes and decoding the cells: quirc 1.2 (ISC, third_party/quirc), compiled into this file with its names
   moved out of the way of any other copy in the program. The corners and reading the cells between four given corners are done here. */
#define quirc_version moc_quirc_version
#define quirc_new moc_quirc_new
#define quirc_destroy moc_quirc_destroy
#define quirc_resize moc_quirc_resize
#define quirc_begin moc_quirc_begin
#define quirc_end moc_quirc_end
#define quirc_strerror moc_quirc_strerror
#define quirc_count moc_quirc_count
#define quirc_extract moc_quirc_extract
#define quirc_decode moc_quirc_decode
#define quirc_flip moc_quirc_flip
#define quirc_version_db moc_quirc_version_db
#define QUIRC_MAX_REGIONS 65534                                              /* a screen full of text has thousands of areas */
#include "../../third_party/quirc/lib/quirc.c"
#include "../../third_party/quirc/lib/version_db.c"
#include "../../third_party/quirc/lib/identify.c"
#include "../../third_party/quirc/lib/decode.c"

typedef struct { struct quirc_code code; struct quirc_data data; } QrWork;
/* Level between the dark and the light pixels of the area: halfway between the 2nd and the 98th percentile. */
static int qr_level(const Mat *m, int x0, int y0, int x1, int y1){
    size_t h[256]={0}, n=0, c=0; int lo=0, hi=255;
    x0=x0<0?0:x0; y0=y0<0?0:y0; x1=x1>=m->cols?m->cols-1:x1; y1=y1>=m->rows?m->rows-1:y1;
    for(int y=y0;y<=y1;y++) for(int x=x0;x<=x1;x++){ h[m->data[(size_t)y*(size_t)m->cols+(size_t)x]]++; n++; }
    if(!n) return 128;
    for(int i=0;i<256;i++){ c+=h[i]; if(c*50>=n){ lo=i; break; } }
    c=0; for(int i=255;i>=0;i--){ c+=h[i]; if(c*50>=n){ hi=i; break; } }
    return (lo+hi+1)/2;
}
/* The cells of a code of `size` cells between the corners c (top left, top right, bottom right, bottom left; centres of the outermost pixels) -> code. 0 when the corners make no quadrilateral. */
static int qr_cells(const Mat *m, const double *c, int size, int level, struct quirc_code *code){
    double dx1=c[2]-c[4], dx2=c[6]-c[4], sx=c[0]-c[2]+c[4]-c[6], dy1=c[3]-c[5], dy2=c[7]-c[5], sy=c[1]-c[3]+c[5]-c[7], den=dx1*dy2-dx2*dy1; if(fabs(den)<1e-9) return 0;
    double g=(sx*dy2-dx2*sy)/den, h=(dx1*sy-sx*dy1)/den, a=c[2]-c[0]+g*c[2], b=c[6]-c[0]+h*c[6], d=c[3]-c[1]+g*c[3], e=c[7]-c[1]+h*c[7];
    memset(code,0,sizeof *code); code->size=size; for(int k=0;k<4;k++){ code->corners[k].x=(int)lrint(c[2*k]); code->corners[k].y=(int)lrint(c[2*k+1]); }
    static const double off[5][2]={{0,0},{-0.2,-0.2},{0.2,-0.2},{-0.2,0.2},{0.2,0.2}};
    for(int j=0;j<size;j++) for(int i=0;i<size;i++){
        int sum=0, n=0;
        for(int k=0;k<5;k++){ double u=(i+0.5+off[k][0])/size, v=(j+0.5+off[k][1])/size, w=g*u+h*v+1; if(fabs(w)<1e-12) continue; double X=(a*u+b*v+c[0])/w, Y=(d*u+e*v+c[1])/w;
            if(!(X>-1 && Y>-1 && X<m->cols && Y<m->rows)) { sum+=255; n++; continue; } long x=lrint(X), y=lrint(Y); if(x<0) x=0; if(y<0) y=0; if(x>=m->cols) x=m->cols-1; if(y>=m->rows) y=m->rows-1; sum+=m->data[(size_t)y*(size_t)m->cols+(size_t)x]; n++; }
        if(n && sum<level*n){ int p=j*size+i; code->cell_bitmap[p>>3]|=(uint8_t)(1<<(p&7)); }
    }
    return 1;
}
static double reach_limit(const double *c, int size){ double dx=c[2]-c[0], dy=c[3]-c[1]; return 2.0*sqrt(dx*dx+dy*dy)/size+2; }      /* a corner moves by two cells at most */
/* Line a*x + b*y = d through the points p (total least squares); points farther than `far` from a first fit are left out of the next. 0: too few points. */
static int qr_line(const double *p, int n, double far, double *line){
    unsigned char *use=(unsigned char*)malloc((size_t)(n>0?n:1)); if(!use) return 0; memset(use,1,(size_t)(n>0?n:1)); int ok=0;
    for(int pass=0;pass<3;pass++){
        double sx=0, sy=0, sxx=0, sxy=0, syy=0; int k=0; for(int i=0;i<n;i++) if(use[i]){ sx+=p[2*i]; sy+=p[2*i+1]; k++; }
        if(k<6){ ok=0; break; } sx/=k; sy/=k;
        for(int i=0;i<n;i++) if(use[i]){ double x=p[2*i]-sx, y=p[2*i+1]-sy; sxx+=x*x; sxy+=x*y; syy+=y*y; }
        double th=0.5*atan2(2*sxy,sxx-syy), a=-sin(th), b=cos(th); line[0]=a; line[1]=b; line[2]=a*sx+b*sy; ok=1;
        for(int i=0;i<n;i++) use[i]=fabs(a*p[2*i]+b*p[2*i+1]-line[2])<=far;
    }
    free(use); return ok;
}
/* Corners from the code's own edges: along each side the outermost dark pixels (looked for within most of a cell around the side that was found) make a line, and neighbouring lines meet in a corner. */
static void qr_edges(const Mat *m, double *c, int size){
    double x0=c[0], x1=c[0], y0=c[1], y1=c[1], mx=0, my=0, line[4][3], reach=2; for(int k=0;k<4;k++){ if(c[2*k]<x0) x0=c[2*k]; if(c[2*k]>x1) x1=c[2*k]; if(c[2*k+1]<y0) y0=c[2*k+1]; if(c[2*k+1]>y1) y1=c[2*k+1]; mx+=c[2*k]/4; my+=c[2*k+1]/4; }
    int level=qr_level(m,(int)x0-3,(int)y0-3,(int)x1+3,(int)y1+3);
    for(int k=0;k<4;k++){
        const double *p=c+2*k, *q=c+2*((k+1)&3); double dx=q[0]-p[0], dy=q[1]-p[1], len=sqrt(dx*dx+dy*dy); if(len<12 || size<21) return; dx/=len; dy/=len;
        double nx=dy, ny=-dx; if((p[0]+q[0])/2*nx+(p[1]+q[1])/2*ny < mx*nx+my*ny){ nx=-nx; ny=-ny; }                     /* away from the middle */
        reach=0.8*len/size; if(reach<2) reach=2; int steps=(int)len, n=0; double *pts=(double*)malloc(sizeof(double)*2*(size_t)(steps+1)); if(!pts) return;
        for(int s=1;s<steps;s++){ double bx=p[0]+dx*s, by=p[1]+dy*s; long px=-1, py=-1; int first=1;
            for(double r=reach;r>=-reach;r-=0.5, first=0){ long x=lrint(bx+nx*r), y=lrint(by+ny*r); if(x<0 || y<0 || x>=m->cols || y>=m->rows) continue;
                if(m->data[(size_t)y*(size_t)m->cols+(size_t)x]<level){ if(!first){ px=x; py=y; } break; } }
            if(px>=0){ pts[2*n]=(double)px; pts[2*n+1]=(double)py; n++; } }
        int ok=qr_line(pts,n,1.0,line[k]); free(pts); if(!ok) return;
    }
    double out[8], limit=reach_limit(c,size);
    for(int k=0;k<4;k++){ const double *u=line[(k+3)&3], *v=line[k]; double det=u[0]*v[1]-u[1]*v[0]; if(fabs(det)<1e-6) return; out[2*k]=(u[2]*v[1]-u[1]*v[2])/det; out[2*k+1]=(u[0]*v[2]-u[2]*v[0])/det;
        if(fabs(out[2*k]-c[2*k])>limit || fabs(out[2*k+1]-c[2*k+1])>limit) return; }
    for(int k=0;k<8;k++){ double r=rint(out[k]); c[k]=fabs(out[k]-r)<1e-6?r:out[k]; }
}
/* A code that stands upright: its corners are the outermost dark pixels, as the original answers for such a code. */
static void qr_upright(const Mat *m, double *c){
    double x0=c[0], x1=c[0], y0=c[1], y1=c[1]; for(int k=1;k<4;k++){ if(c[2*k]<x0) x0=c[2*k]; if(c[2*k]>x1) x1=c[2*k]; if(c[2*k+1]<y0) y0=c[2*k+1]; if(c[2*k+1]>y1) y1=c[2*k+1]; }
    for(int k=0;k<4;k++) if((fabs(c[2*k]-x0)>1.5 && fabs(c[2*k]-x1)>1.5) || (fabs(c[2*k+1]-y0)>1.5 && fabs(c[2*k+1]-y1)>1.5)) return;
    int l=(int)x0-2, r=(int)x1+2, t=(int)y0-2, b=(int)y1+2, level=qr_level(m,l,t,r,b), nl=INT_MAX, nr=-1, nt=INT_MAX, nb=-1;
    l=l<0?0:l; t=t<0?0:t; r=r>=m->cols?m->cols-1:r; b=b>=m->rows?m->rows-1:b;
    for(int y=t;y<=b;y++) for(int x=l;x<=r;x++) if(m->data[(size_t)y*(size_t)m->cols+(size_t)x]<level){ if(x<nl) nl=x; if(x>nr) nr=x; if(y<nt) nt=y; if(y>nb) nb=y; }
    if(nr<0) return;
    /* the first corner stays the code's own top left one, wherever it lies in the picture (original, 28 Dec 2026, codes turned by 90, 180 and 270 degrees and mirrored) */
    for(int k=0;k<4;k++){ c[2*k]=fabs(c[2*k]-x0)<=fabs(c[2*k]-x1)?nl:nr; c[2*k+1]=fabs(c[2*k+1]-y0)<=fabs(c[2*k+1]-y1)?nt:nb; }
}
static void qr_push(lua_State *L, const QrWork *w, int size){
    lua_pushlstring(L,(const char*)w->data.payload,(size_t)w->data.payload_len); lua_pushinteger(L,size);
    luaL_Buffer buf; char *o=luaL_buffinitsize(L,&buf,(size_t)size*(size_t)size); for(int p=0;p<size*size;p++) o[p]=(char)((w->code.cell_bitmap[p>>3]>>(p&7))&1?0:255); luaL_pushresultsize(&buf,(size_t)size*(size_t)size);
}
/* (gray uint8 matrix) -> { x1, y1, ... x4, y4 } of the first code that can be read, and then its text, number of cells in a row and the cells row by row as bytes (0 dark, 255 light);
   else the corners of the first found | nothing
   (gray uint8 matrix, corners) -> text, number of cells in a row, cells | nothing */
static int f_qr(lua_State *L){
    Mat *m=mat(L,1); if(m->type!=U8 || m->ch!=1) return luaL_error(L,"image.cv: one uint8 channel expected");
    QrWork *w=(QrWork*)lua_newuserdatauv(L,sizeof *w,0);
    if(lua_istable(L,2)){
        double c[8]; for(int i=0;i<8;i++){ lua_rawgeti(L,2,i+1); c[i]=lua_tonumber(L,-1); lua_pop(L,1); }
        double x0=c[0], x1=c[0], y0=c[1], y1=c[1]; for(int k=1;k<4;k++){ if(c[2*k]<x0) x0=c[2*k]; if(c[2*k]>x1) x1=c[2*k]; if(c[2*k+1]<y0) y0=c[2*k+1]; if(c[2*k+1]>y1) y1=c[2*k+1]; }
        if(!(x1-x0<1e7 && y1-y0<1e7 && x0>-1e7 && y0>-1e7)) return 0;
        int level=qr_level(m,(int)x0,(int)y0,(int)x1,(int)y1);
        /* the corners say where the code is, not how it is turned: each of the four turns is tried */
        for(int v=1;v<=QUIRC_MAX_VERSION;v++){ int size=17+4*v; if(size>x1-x0+1 && size>y1-y0+1) break;
            for(int turn=0;turn<4;turn++){ double r[8]; for(int k=0;k<4;k++){ r[2*k]=c[2*((k+turn)&3)]; r[2*k+1]=c[2*((k+turn)&3)+1]; }
                if(!qr_cells(m,r,size,level,&w->code)) return 0;
                if(quirc_decode(&w->code,&w->data)!=QUIRC_SUCCESS) continue;
                if(turn) qr_cells(m,c,size,level,&w->code);                 /* the cells as they lie in the picture */
                qr_push(L,w,size); return 3; }
        }
        return 0;
    }
    struct quirc *q=quirc_new(); if(!q) return luaL_error(L,"image.cv: out of memory"); if(quirc_resize(q,m->cols,m->rows)<0){ quirc_destroy(q); return luaL_error(L,"image.cv: out of memory"); }
    memcpy(quirc_begin(q,NULL,NULL),m->data,(size_t)m->cols*(size_t)m->rows); quirc_end(q);
    int n=quirc_count(q), found=0, size=0; double c[8];
    for(int i=0;i<n && found<2;i++){ quirc_extract(q,i,&w->code); int ok=quirc_decode(&w->code,&w->data)==QUIRC_SUCCESS; if(ok || !found){ for(int k=0;k<4;k++){ c[2*k]=w->code.corners[k].x; c[2*k+1]=w->code.corners[k].y; } size=w->code.size; found=ok?2:1; } }
    quirc_destroy(q); if(!found) return 0;
    qr_edges(m,c,size); qr_upright(m,c); lua_createtable(L,8,0); for(int i=0;i<8;i++){ lua_pushnumber(L,c[i]); lua_rawseti(L,-2,i+1); }
    return 1;
}
