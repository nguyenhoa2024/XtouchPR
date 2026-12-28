/* Included by image_cv.c. Lines, circles and polygons with the integer arithmetic of OpenCV 3.4 (modules/imgproc/src/drawing.cpp, BSD licence, Copyright (C) 2000-2018 Intel, Willow Garage,
   Itseez and others), lines of type 8, so that every pixel is the one the original sets; checked against the library in tests/cvmat. Coordinates: 16 bits after the point. */
#define DR_ONE 65536
typedef struct { int64_t x, y; } DPt;
typedef struct { Mat *m; const double *c; } Pen;
static void dr_dot(Pen *p, int64_t x, int64_t y){ if(x>=0 && y>=0 && x<p->m->cols && y<p->m->rows) dot(p->m,(int)x,(int)y,p->c); }
static void dr_row(Pen *p, int64_t y, int64_t a, int64_t b){ if(y<0 || y>=p->m->rows) return; if(a<0) a=0; if(b>=p->m->cols) b=p->m->cols-1; for(;a<=b;a++) dot(p->m,(int)a,(int)y,p->c); }
static int dr_out(DPt p, int64_t r, int64_t b){ return (p.x<0)+(p.x>r)*2+(p.y<0)*4+(p.y>b)*8; }
static int dr_clip(int64_t w, int64_t h, DPt *p, DPt *q){                    /* the part inside w x h; 0: none */
    int64_t r=w-1, b=h-1, a; int c=dr_out(*p,r,b), d=dr_out(*q,r,b);
    if(!(c&d) && (c|d)){
        if(c&12){ a=c<8?0:b; p->x+=(int64_t)((double)(a-p->y)*(double)(q->x-p->x)/(double)(q->y-p->y)); p->y=a; c=(p->x<0)+(p->x>r)*2; }
        if(d&12){ a=d<8?0:b; q->x+=(int64_t)((double)(a-q->y)*(double)(q->x-p->x)/(double)(q->y-p->y)); q->y=a; d=(q->x<0)+(q->x>r)*2; }
        if(!(c&d) && (c|d)){
            if(c){ a=c==1?0:r; p->y+=(int64_t)((double)(a-p->x)*(double)(q->y-p->y)/(double)(q->x-p->x)); p->x=a; c=0; }
            if(d){ a=d==1?0:r; q->y+=(int64_t)((double)(a-q->x)*(double)(q->y-p->y)/(double)(q->x-p->x)); q->x=a; d=0; }
        }
    }
    return !(c|d);
}
static void dr_line(Pen *p, DPt a, DPt b){                                   /* whole coordinates, one pixel wide, from left to right */
    if(!dr_clip(p->m->cols,p->m->rows,&a,&b)) return;
    int64_t dx=b.x-a.x, dy=b.y-a.y; if(dx<0){ DPt t=a; a=b; b=t; dx=-dx; dy=-dy; }
    int64_t sy=dy<0?-1:1; dy*=sy; int steep=dy>dx; int64_t u=steep?dy:dx, v=steep?dx:dy, e=u-2*v;
    for(int64_t i=0;i<=u;i++){ dr_dot(p,a.x,a.y); int turn=e<0; e+=-2*v+(turn?2*u:0); if(steep){ a.y+=sy; if(turn) a.x++; } else { a.x++; if(turn) a.y+=sy; } }
}
static void dr_edge(Pen *p, DPt a, DPt b){                                   /* the border of a filled polygon with points between pixels */
    if(!dr_clip((int64_t)p->m->cols*DR_ONE,(int64_t)p->m->rows*DR_ONE,&a,&b)) return;
    int64_t dx=b.x-a.x, dy=b.y-a.y, ax=dx<0?-dx:dx, ay=dy<0?-dy:dy, n;
    if(ax>ay){ if(dx<0){ DPt t=a; a=b; b=t; dy=-dy; } dy=dy*DR_ONE/(ax|1); n=(b.x-a.x)>>16; } else { if(dy<0){ DPt t=a; a=b; b=t; dx=-dx; } dx=dx*DR_ONE/(ay|1); n=(b.y-a.y)>>16; }
    a.x+=DR_ONE/2; a.y+=DR_ONE/2; dr_dot(p,(b.x+DR_ONE/2)>>16,(b.y+DR_ONE/2)>>16);
    if(ax>ay) for(a.x>>=16;n>=0;n--,a.x++,a.y+=dy) dr_dot(p,a.x,a.y>>16); else for(a.y>>=16;n>=0;n--,a.y++,a.x+=dx) dr_dot(p,a.x>>16,a.y);
}
static void dr_convex(Pen *p, const DPt *v, int n, int shift){               /* filled convex polygon; shift: bits after the point in v */
    struct { int at, step; int64_t x, dx; int end; } e[2]; int64_t half=((int64_t)1<<shift)>>1, x0=v[0].x, x1=v[0].x, y0=v[0].y, y1=v[0].y; int first=0, left=n; DPt q=v[n-1]; int up=16-shift;
    for(int i=0;i<n;i++){
        DPt r=v[i]; if(r.y<y0){ y0=r.y; first=i; }
        if(r.y>y1) y1=r.y;
        if(r.x<x0) x0=r.x;
        if(r.x>x1) x1=r.x;
        if(shift==0) dr_line(p,q,r); else { DPt a={q.x*((int64_t)1<<up),q.y*((int64_t)1<<up)}, b={r.x*((int64_t)1<<up),r.y*((int64_t)1<<up)}; dr_edge(p,a,b); }
        q=r;
    }
    x0=(x0+half)>>shift; x1=(x1+half)>>shift; y0=(y0+half)>>shift; y1=(y1+half)>>shift; if(n<3 || x1<0 || y1<0 || x0>=p->m->cols || y0>=p->m->rows) return;
    if(y1>p->m->rows-1) y1=p->m->rows-1;
    for(int i=0;i<2;i++){ e[i].at=first; e[i].end=(int)y0; e[i].x=-DR_ONE; e[i].dx=0; } e[0].step=1; e[1].step=n-1;
    for(int64_t y=y0;y<=y1;y++){
        for(int i=0;i<2;i++) if(y>=e[i].end){
            int from=e[i].at, to=(from+e[i].step)%n;
            for(;left-->0;){ int64_t t=(v[to].y+half)>>shift; if(t>y){ int64_t a=v[from].x*((int64_t)1<<up), b=v[to].x*((int64_t)1<<up); e[i].end=(int)t; e[i].dx=((b-a)*2+(t-y))/(2*(t-y)); e[i].x=a; e[i].at=to; break; } from=to; to=(to+e[i].step)%n; }
        }
        int l=e[0].x>e[1].x; dr_row(p,y,(e[l].x+DR_ONE/2)>>16,(e[!l].x+DR_ONE/2)>>16); e[0].x+=e[0].dx; e[1].x+=e[1].dx;
    }
}
static void dr_circle(Pen *p, int64_t x, int64_t y, int64_t r, int fill){
    int64_t e=0, dx=r, dy=0, plus=1, minus=2*r-1;
    while(dx>=dy){
        if(fill){ dr_row(p,y-dy,x-dx,x+dx); dr_row(p,y+dy,x-dx,x+dx); dr_row(p,y-dx,x-dy,x+dy); dr_row(p,y+dx,x-dy,x+dy); }
        else { dr_dot(p,x-dx,y-dy); dr_dot(p,x-dx,y+dy); dr_dot(p,x+dx,y-dy); dr_dot(p,x+dx,y+dy); dr_dot(p,x-dy,y-dx); dr_dot(p,x-dy,y+dx); dr_dot(p,x+dy,y-dx); dr_dot(p,x+dy,y+dx); }
        dy++; e+=plus; plus+=2; if(e>0){ e-=minus; dx--; minus-=2; }
    }
}
static void dr_thick(Pen *p, DPt a, DPt b, int64_t t, int ends){              /* a, b: 16 bits after the point; ends: 1 round at a, 2 at b */
    if(t<=1){ DPt u={(a.x+DR_ONE/2)>>16,(a.y+DR_ONE/2)>>16}, v={(b.x+DR_ONE/2)>>16,(b.y+DR_ONE/2)>>16}; dr_line(p,u,v); return; }
    double dx=(double)(a.x-b.x)/DR_ONE, dy=(double)(b.y-a.y)/DR_ONE, r=dx*dx+dy*dy; int64_t odd=t&1; t*=DR_ONE/2;
    if(r>2.2204460492503131e-16){ r=((double)t+(double)odd*DR_ONE*0.5)/sqrt(r); int64_t u=(int64_t)rint(dy*r), v=(int64_t)rint(dx*r); DPt q[4]={{a.x+u,a.y+v},{a.x-u,a.y-v},{b.x-u,b.y-v},{b.x+u,b.y+v}}; dr_convex(p,q,4,16); }
    for(int i=0;i<2;i++,a=b) if(ends&(i+1)) dr_circle(p,(a.x+DR_ONE/2)>>16,(a.y+DR_ONE/2)>>16,(t+DR_ONE/2)>>16,1);
}
static void dr_path(Pen *p, const DPt *v, int n, int closed, int64_t t){      /* 16 bits after the point */
    if(n<=0) return;
    int ends=2+!closed; DPt a=v[closed?n-1:0]; for(int i=!closed;i<n;i++){ dr_thick(p,a,v[i],t,ends); a=v[i]; ends=2; }
}
static double dr_sin(int deg){ return (double)(float)(rint(sin(deg*3.14159265358979323846/180)*1e7)/1e7); }                         /* the library's table: 7 digits */
static void dr_ring(Pen *p, int64_t x, int64_t y, int64_t r, int64_t t){      /* circle of a thickness, or filled when below 0, by its polygon */
    int64_t R=r*DR_ONE; int d=(int)((R+DR_ONE/2)>>16), n=0; d=d<3?90:d<10?30:d<15?18:5; DPt v[80], last={INT64_MAX,INT64_MAX};
    for(int i=0;i<360+d;i+=d){ int a=i>360?360:i; double u=(double)(x*DR_ONE)+(double)R*dr_sin(450-a), w=(double)(y*DR_ONE)+(double)R*dr_sin(a); DPt q; q.x=(int64_t)rint(u/DR_ONE)*DR_ONE; q.y=(int64_t)rint(w/DR_ONE)*DR_ONE; q.x+=(int64_t)rint(u-(double)q.x); q.y+=(int64_t)rint(w-(double)q.y); if(q.x!=last.x || q.y!=last.y){ v[n++]=q; last=q; } }
    if(n==1){ v[1].x=v[0].x=x*DR_ONE; v[1].y=v[0].y=y*DR_ONE; n=2; }
    if(t>=0) dr_path(p,v,n,0,t); else dr_convex(p,v,n,16);
}
typedef struct { int64_t x, dx; int y0, y1; } DEdge;
static int dr_by_row(const void *a, const void *b){ const DEdge *p=(const DEdge*)a, *q=(const DEdge*)b; return p->y0!=q->y0?p->y0-q->y0:p->x!=q->x?(p->x<q->x?-1:1):(p->dx>q->dx)-(p->dx<q->dx); }
static int dr_by_x(const void *a, const void *b){ int64_t x=*(const int64_t*)a, y=*(const int64_t*)b; return (x>y)-(x<y); }

static DPt *dr_points(lua_State *L, int i, int *n){                          /* { x1, y1, x2, y2, … }, kept on the stack */
    luaL_checktype(L,i,LUA_TTABLE); size_t k=lua_rawlen(L,i)/2; if(k>4000000) luaL_error(L,"image.cv: too many points"); DPt *v=(DPt*)lua_newuserdatauv(L,sizeof *v*(k+1),0);
    for(size_t j=0;j<k;j++) for(int z=0;z<2;z++){ lua_rawgeti(L,i,(lua_Integer)(2*j)+z+1); double d=rint(lua_tonumber(L,-1)); lua_pop(L,1); if(!(fabs(d)<1e7)) luaL_error(L,"image.cv: coordinate out of range"); if(z) v[j].y=(int64_t)d; else v[j].x=(int64_t)d; }
    *n=(int)k; return v;
}
static int k_path(lua_State *L){                                            /* (mat, points, closed?, thickness, colour); a negative thickness fills a convex polygon */
    Mat *m=mat(L,1); double c[MAXCH]; list_arg(L,5,c,m->ch,0); int n, closed=lua_toboolean(L,3); lua_Integer t=luaL_checkinteger(L,4); DPt *v=dr_points(L,2,&n); Pen p={m,c}; if(t>32767) return luaL_error(L,"image.cv: thickness out of range");
    if(t<0){ if(n>0) dr_convex(&p,v,n,0); } else { for(int i=0;i<n;i++){ v[i].x*=DR_ONE; v[i].y*=DR_ONE; } dr_path(&p,v,n,closed,t); }
    lua_settop(L,1); return 1;
}
static int k_circle(lua_State *L){                                          /* (mat, x, y, radius, thickness, colour) */
    Mat *m=mat(L,1); lua_Integer x=luaL_checkinteger(L,2), y=luaL_checkinteger(L,3), r=luaL_checkinteger(L,4), t=luaL_checkinteger(L,5); double c[MAXCH]; list_arg(L,6,c,m->ch,0); Pen p={m,c}; if(r<0 || r>1000000 || t>32767 || x>10000000 || x< -10000000 || y>10000000 || y< -10000000) return luaL_error(L,"image.cv.circle: radius, place or thickness out of range");
    if(t>1) dr_ring(&p,x,y,r,t); else dr_circle(&p,x,y,r,t<0);
    lua_settop(L,1); return 1;
}
static int k_fill_polys(lua_State *L){                                      /* (mat, { points, … }, colour): even-odd over all, borders included. Ends of rows are rounded, as in OpenCV 3.4 (the 4.x library cuts them) */
    Mat *m=mat(L,1); luaL_checktype(L,2,LUA_TTABLE); double c[MAXCH]; list_arg(L,3,c,m->ch,0); Pen p={m,c}; int polys=(int)lua_rawlen(L,2); size_t total=0, k=0; for(int i=1;i<=polys;i++){ lua_rawgeti(L,2,i); total+=lua_rawlen(L,-1)/2; lua_pop(L,1); } if(total>4000000) return luaL_error(L,"image.cv: too many points");
    DEdge *e=(DEdge*)lua_newuserdatauv(L,sizeof *e*(total+1),0); int64_t *x=(int64_t*)lua_newuserdatauv(L,sizeof *x*(total+1),0); int base=lua_gettop(L), low=INT_MIN;
    for(int i=1;i<=polys;i++){ int n; lua_rawgeti(L,2,i); DPt *v=dr_points(L,lua_gettop(L),&n); for(int j=0,h=n-1;j<n;h=j++){ dr_line(&p,v[h],v[j]); if(v[h].y==v[j].y) continue; DPt a=v[h].y<v[j].y?v[h]:v[j]; e[k].y0=(int)a.y; e[k].y1=(int)(v[h].y<v[j].y?v[j].y:v[h].y); e[k].x=a.x*DR_ONE; e[k].dx=(v[j].x-v[h].x)*DR_ONE/(v[j].y-v[h].y); if(e[k].y1>low) low=e[k].y1; k++; } lua_settop(L,base); }
    qsort(e,k,sizeof *e,dr_by_row); if(k && low>m->rows) low=m->rows;
    size_t from=0; for(int y=k?(e[0].y0<0?0:e[0].y0):0;k && y<low;y++){ check_stop(L,y); size_t n=0; while(from<k && e[from].y1<=y) from++; for(size_t i=from;i<k && e[i].y0<=y;i++) if(e[i].y1>y) x[n++]=e[i].x+e[i].dx*(y-e[i].y0); qsort(x,n,sizeof *x,dr_by_x); for(size_t i=0;i+1<n;i+=2) dr_row(&p,y,(x[i]+DR_ONE/2)>>16,(x[i+1]+DR_ONE/2)>>16); }
    lua_settop(L,1); return 1;
}
