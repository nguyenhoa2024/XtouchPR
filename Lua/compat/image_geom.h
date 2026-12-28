/* Included by image_cv.c. Hulls, smallest rectangles, circles and triangles, common areas and lines through points as in OpenCV 3.4 (modules/imgproc/src/{convhull,rotcalipers,shapedescr,intersection,
   geometry,min_enclosing_triangle,linefit,approx,moments}.cpp, BSD licence, Copyright (C) 2000-2018 Intel, Willow Garage, Itseez, Ovidiu Parvu and others): the same single precision steps, so that the order of
   the points and the last digits are those of the original; checked against the library in tests/cvmat. */
#include <float.h>
typedef struct { float x, y; } GP;
static GP *g_points(lua_State *L, int i, int *n){ luaL_checktype(L,i,LUA_TTABLE); *n=(int)lua_rawlen(L,i)/2; GP *p=(GP*)room(L,(size_t)*n+1); for(int k=0;k<*n;k++){ lua_rawgeti(L,i,2*k+1); lua_rawgeti(L,i,2*k+2); p[k].x=(float)lua_tonumber(L,-2); p[k].y=(float)lua_tonumber(L,-1); lua_pop(L,2); } return p; }
static int g_give(lua_State *L, const GP *p, int n){ lua_createtable(L,n,0); for(int i=0;i<n;i++){ lua_createtable(L,0,2); lua_pushnumber(L,p[i].x); lua_setfield(L,-2,"x"); lua_pushnumber(L,p[i].y); lua_setfield(L,-2,"y"); lua_rawseti(L,-2,i+1); } return 1; }
static int g_order(const void *a, const void *b){ const GP *p=*(GP*const*)a, *q=*(GP*const*)b; if(p->x!=q->x) return p->x<q->x?-1:1; if(p->y!=q->y) return p->y<q->y?-1:1; return p<q?-1:p>q; }
static int g_sign(double v){ return (v>0)-(v<0); }
static int g_half(GP **a, int start, int end, int *st, int nsign, int sign2){  /* a quarter of the hull (Sklansky) */
    int step=end>start?1:-1, prev=start, cur=prev+step, next=cur+step, n=3; if(start==end || (a[start]->x==a[end]->x && a[start]->y==a[end]->y)){ st[0]=start; return 1; }
    st[0]=prev; st[1]=cur; st[2]=next; end+=step;
    while(next!=end){
        float cy=a[cur]->y, by=a[next]->y-cy;
        if(g_sign(by)!=nsign){
            float ax=a[cur]->x-a[prev]->x, bx=a[next]->x-a[cur]->x, ay=cy-a[prev]->y; double c=(double)ay*bx-(double)ax*by;
            if(g_sign(c)==sign2 && (ax!=0 || ay!=0)){ prev=cur; cur=next; next+=step; st[n++]=next; }
            else if(prev==start){ cur=next; st[1]=cur; next+=step; st[2]=next; }
            else { st[n-2]=next; cur=prev; prev=st[n-4]; n--; }
        } else { next+=step; st[n-1]=next; }
    }
    return n-1;
}
static int g_hull(lua_State *L, GP *p, int n, int clockwise, GP *out){        /* convexHull: the points in OpenCV's order */
    if(n<1) return 0;
    GP **a=(GP**)room(L,(size_t)n); int *st=(int*)room(L,(size_t)n+4), *h=(int*)room(L,(size_t)n+4), lo=0, hi=0, k=0; for(int i=0;i<n;i++) a[i]=p+i;
    qsort(a,(size_t)n,sizeof *a,g_order); for(int i=1;i<n;i++){ if(a[lo]->y>a[i]->y) lo=i; if(a[hi]->y<a[i]->y) hi=i; }
    if(a[0]->x==a[n-1]->x && a[0]->y==a[n-1]->y){ out[0]=p[0]; return 1; }
    int *l=st, nl=g_half(a,0,hi,l,-1,1), *r=st+nl, nr=g_half(a,n-1,hi,r,-1,-1), stop, *t, m; if(!clockwise){ t=l; l=r; r=t; m=nl; nl=nr; nr=m; }
    for(int i=0;i<nl-1;i++) h[k++]=(int)(a[l[i]]-p);
    for(int i=nr-1;i>0;i--) h[k++]=(int)(a[r[i]]-p);
    stop=nr>2?r[1]:nl>2?l[nl-2]:-1; l=st; nl=g_half(a,0,lo,l,1,-1); r=st+nl; nr=g_half(a,n-1,lo,r,1,1); if(clockwise){ t=l; l=r; r=t; m=nl; nl=nr; nr=m; }
    if(stop>=0){ int c=nl>2?l[1]:nl+nr>2?r[2-nl]:-1; if(c==stop || (c>=0 && a[c]->x==a[stop]->x && a[c]->y==a[stop]->y)){ if(nl>2) nl=2; if(nr>2) nr=2; } }      /* all on one line */
    for(int i=0;i<nl-1;i++) h[k++]=(int)(a[l[i]]-p);
    for(int i=nr-1;i>0;i--) h[k++]=(int)(a[r[i]]-p);
    if(k>=3){                                                                  /* start where the numbers of the points rise or fall all the way round */
        int a0=0, a1=0, lt=0; for(int i=1;i<k;i++){ lt+=h[i-1]<h[i]; if(lt>1 && lt<=i-2) break; if(h[i]<h[a0]) a0=i; if(h[i]>h[a1]) a1=i; }
        int d=abs(a1-a0); if((d==1 || d==k-1) && (lt<=1 || lt>=k-2)){ int up=(a1+1)%k==a0, i0=up?a0:a1, j=i0, i=0; if(i0>0){ for(;i<k;i++){ int c=st[i]=h[j], q=j+1<k?j+1:0; if(i<k-1 && up!=(c<h[q])) break; j=q; } if(i==k) memcpy(h,st,(size_t)k*sizeof *h); } }
    }
    for(int i=0;i<k;i++) out[i]=p[h[i]];
    return k;
}
static int k_hull(lua_State *L){ int n; GP *p=g_points(L,1,&n), *h=(GP*)room(L,(size_t)n+4); return g_give(L,h,g_hull(L,p,n,0,h)); }
static GP g_turn(GP v, int k){ GP r=v; if(k==1){ r.x=v.y; r.y=-v.x; } else if(k==2){ r.x=-v.x; r.y=-v.y; } else if(k==3){ r.x=-v.y; r.y=v.x; } return r; }
static int k_min_rect(lua_State *L){                                        /* minAreaRect: ({x1, y1, ...}) -> cx, cy, w, h, angle in degrees */
    int n; GP *p=g_points(L,1,&n), *h=(GP*)room(L,(size_t)n+4); if(n<1) return luaL_error(L,"image.cv.min_area_rect: no points"); n=g_hull(L,p,n,0,h); float box[5]={0,0,0,0,0};
    if(n>2){
        GP *v=(GP*)room(L,(size_t)n); float *inv=(float*)room(L,(size_t)n), way=0, ba, bb, least=FLT_MAX, best[5]={1,0,0,0,0}; int s[4]={0,0,0,0}, bl=0, bs=0;      /* s: bottom, right, top, left */
        for(int i=0;i<n;i++){ if(h[i].x<h[s[3]].x) s[3]=i; if(h[i].x>h[s[1]].x) s[1]=i; if(h[i].y>h[s[2]].y) s[2]=i; if(h[i].y<h[s[0]].y) s[0]=i; GP q=h[(i+1)%n]; double dx=q.x-h[i].x, dy=q.y-h[i].y; v[i].x=(float)dx; v[i].y=(float)dy; inv[i]=(float)(1/sqrt(dx*dx+dy*dy)); }
        double ax=v[n-1].x, ay=v[n-1].y; for(int i=0;i<n && way==0;i++){ double c=ax*v[i].y-ay*v[i].x; if(c!=0) way=c>0?1.f:-1.f; ax=v[i].x; ay=v[i].y; }
        ba=way; bb=0; (void)ba; (void)bb;
        for(int k=0;k<n;k++){
            int e=0; GP r[4]; for(int i=0;i<4;i++) r[i]=g_turn(v[s[i]],i);
            for(int i=1;i<4;i++){ GP q=g_turn(r[i],1); if(q.x*r[e].x+q.y*r[e].y<0) e=i; }
            float lx=v[s[e]].x*inv[s[e]], ly=v[s[e]].y*inv[s[e]]; if(e==0){ ba=lx; bb=ly; } else if(e==1){ ba=ly; bb=-lx; } else if(e==2){ ba=-lx; bb=-ly; } else { ba=-ly; bb=lx; }
            s[e]=s[e]+1==n?0:s[e]+1; float dx=h[s[1]].x-h[s[3]].x, dy=h[s[1]].y-h[s[3]].y, w=dx*ba+dy*bb; dx=h[s[2]].x-h[s[0]].x; dy=h[s[2]].y-h[s[0]].y; float t=-dx*bb+dy*ba, area=w*t;
            if(area<=least){ least=area; bl=s[3]; bs=s[0]; best[0]=ba; best[1]=bb; best[2]=w; best[3]=t; }
        }
        float A1=best[0], B1=best[1], A2=-B1, B2=A1, C1=A1*h[bl].x+h[bl].y*B1, C2=A2*h[bs].x+h[bs].y*B2, det=1.f/(A1*B2-A2*B1), px=(C1*B2-C2*B1)*det, py=(A1*C2-A2*C1)*det, ux=A1*best[2], uy=B1*best[2], wx=A2*best[3], wy=B2*best[3];
        box[0]=px+(ux+wx)*0.5f; box[1]=py+(uy+wy)*0.5f; box[2]=(float)sqrt((double)ux*ux+(double)uy*uy); box[3]=(float)sqrt((double)wx*wx+(double)wy*wy); box[4]=(float)atan2(uy,ux);
    } else if(n==2){ double dx=h[1].x-h[0].x, dy=h[1].y-h[0].y; box[0]=(h[0].x+h[1].x)*0.5f; box[1]=(h[0].y+h[1].y)*0.5f; box[2]=(float)sqrt(dx*dx+dy*dy); box[4]=(float)atan2(dy,dx); } else { box[0]=h[0].x; box[1]=h[0].y; }
    box[4]=(float)(box[4]*180/3.1415926535897932384626433832795); for(int i=0;i<5;i++) lua_pushnumber(L,box[i]); return 5;
}
static void g_corners(const float r[5], GP *p){ double t=r[4]*3.1415926535897932384626433832795/180.; float b=(float)cos(t)*0.5f, a=(float)sin(t)*0.5f; p[0].x=r[0]-a*r[3]-b*r[2]; p[0].y=r[1]+b*r[3]-a*r[2]; p[1].x=r[0]+a*r[3]-b*r[2]; p[1].y=r[1]-b*r[3]-a*r[2]; p[2].x=2*r[0]-p[0].x; p[2].y=2*r[1]-p[0].y; p[3].x=2*r[0]-p[1].x; p[3].y=2*r[1]-p[1].y; }
static int k_corners4(lua_State *L){ float r[5]; GP p[4]; for(int i=0;i<5;i++) r[i]=(float)luaL_checknumber(L,i+1); g_corners(r,p); return g_give(L,p,4); }
#define G_EPS 1.0e-4f
static float g_far(GP a, GP b){ float x=a.x-b.x, y=a.y-b.y; return (float)sqrt((double)x*x+(double)y*y); }
static float g_sqr(GP a, GP b){ float x=a.x-b.x, y=a.y-b.y; return x*x+y*y; }
static GP g_mid(GP a, GP b){ GP r={(a.x+b.x)/2.0f,(a.y+b.y)/2.0f}; return r; }
static void g_round3(GP a, GP b, GP c, GP *o, float *r){
    float ux=b.x-a.x, uy=b.y-a.y, wx=c.x-a.x, wy=c.y-a.y; GP m=g_mid(a,b), q=g_mid(a,c); float c1=m.x*ux+m.y*uy, c2=q.x*wx+q.y*wy, det=ux*wy-uy*wx;
    if(fabsf(det)<=G_EPS){ float d1=g_sqr(a,b), d2=g_sqr(a,c), d3=g_sqr(b,c), d=d2>d3?d2:d3; *r=sqrtf(d1>d?d1:d)*0.5f+G_EPS; *o=d1>=d2 && d1>=d3?m:d2>=d1 && d2>=d3?q:g_mid(b,c); return; }
    float cx=(c1*wy-c2*uy)/det, cy=(ux*c2-wx*c1)/det; o->x=cx; o->y=cy; cx-=a.x; cy-=a.y; *r=sqrtf(cx*cx+cy*cy)+G_EPS;
}
static int k_min_circle(lua_State *L){                                      /* minEnclosingCircle -> x, y, radius */
    int n; GP *p=g_points(L,1,&n), c={0,0}; float r=0; double done=0; if(n==1){ c=p[0]; r=G_EPS; } else if(n>1){ c=g_mid(p[0],p[1]); r=g_far(p[0],p[1])/2.0f+G_EPS; }
    for(int i=2;i<n;i++) if(!(g_far(p[i],c)<r)){ GP c2=g_mid(p[0],p[i]); float r2=g_far(p[0],p[i])/2.0f+G_EPS;
        toil(L,&done,4.0*i); for(int j=1;j<i;j++) if(!(g_far(c2,p[j])<r2)){ toil(L,&done,8.0*j); GP c3=g_mid(p[j],p[i]); float r3=g_far(p[j],p[i])/2.0f+G_EPS; for(int k=0;k<j;k++) if(!(g_far(c3,p[k])<r3)){ GP q; float t=0; g_round3(p[i],p[j],p[k],&q,&t); if(t>0){ r3=t; c3=q; } } if(r3>0){ r2=r3; c2=c3; } }
        if(r2>0){ r=r2; c=c2; } }
    lua_pushnumber(L,c.x); lua_pushnumber(L,c.y); lua_pushnumber(L,r); return 3;
}
static int g_within(const GP *p, GP a, const GP *q, const GP *v){ (void)p; int s=0; for(int j=0;j<4;j++){ float A=-v[j].y, B=v[j].x, C=-(A*q[j].x+B*q[j].y); s+=A*a.x+B*a.y+C>=0; } return s==4 || s==0; }
static int k_rect_meet(lua_State *L){                                       /* rotatedRectangleIntersection: (cx, cy, w, h, angle, the same of the second) -> code, points */
    float r[2][5]; for(int i=0;i<10;i++) r[i/5][i%5]=(float)luaL_checknumber(L,i+1); GP p[4], q[4], v[4], w[4], o[24]={{0,0}}, mid={(r[0][0]+r[1][0])/2.0f,(r[0][1]+r[1][1])/2.0f}; int n=0, code=2;
    if(r[0][2]<=0 || r[0][3]<=0 || r[1][2]<=0 || r[1][3]<=0){ lua_pushinteger(L,0); return g_give(L,o,0)+1; }
    float s1=r[0][2]*r[0][3], s2=r[1][2]*r[1][3], same=1e-6f*(s1>s2?s1:s2); if(same<1e-16f) same=1e-16f;
    for(int k=0;k<2;k++){ r[k][0]-=mid.x; r[k][1]-=mid.y; } g_corners(r[0],p); g_corners(r[1],q); int eq=1; for(int i=0;i<4;i++) if(fabsf(p[i].x-q[i].x)>same || fabsf(p[i].y-q[i].y)>same) eq=0;
    if(eq){ memcpy(o,p,sizeof p); n=4; } else {
        for(int i=0;i<4;i++){ v[i].x=p[(i+1)%4].x-p[i].x; v[i].y=p[(i+1)%4].y-p[i].y; w[i].x=q[(i+1)%4].x-q[i].x; w[i].y=q[(i+1)%4].y-q[i].y; }
        for(int i=0;i<4;i++) for(int j=0;j<4;j++){ float x=q[j].x-p[i].x, y=q[j].y-p[i].y, d=w[j].x*v[i].y-v[i].x*w[j].y, a=(w[j].x*y-w[j].y*x)/d, b=(v[i].x*y-v[i].y*x)/d; if(isfinite(a) && isfinite(b) && a>=0 && a<=1 && b>=0 && b<=1){ o[n].x=p[i].x+v[i].x*a; o[n].y=p[i].y+v[i].y*a; n++; } }
        if(n) code=1;
        for(int i=0;i<4;i++) if(n<24 && g_within(p,p[i],q,w)) o[n++]=p[i];
        for(int i=0;i<4;i++) if(n<24 && g_within(q,q[i],p,v)) o[n++]=q[i];
        if(!n) code=0;
        for(int i=0;i<n;i++) for(int j=i+1;j<n;){ if(g_sqr(o[j],o[i])<=same){ o[j]=o[n-1]; n--; } else j++; }
        while(n>8){ int a=0, b=1; float d=g_sqr(o[0],o[1]); for(int i=0;i<n-1;i++) for(int j=i+1;j<n;j++){ float e=g_sqr(o[i],o[j]); if(e<d){ d=e; a=i; b=j; } } (void)a; o[b]=o[n-1]; n--; }
        for(int i=0;i<n-1;i++){ GP d={o[i+1].x-o[i].x,o[i+1].y-o[i].y}; for(int j=i+2;j<n;j++){ GP e={o[j].x-o[i].x,o[j].y-o[i].y}; if((double)d.x*e.y-(double)d.y*e.x<0){ GP t=o[i+1]; o[i+1]=o[j]; o[j]=t; d=e; } } }
    }
    for(int i=0;i<n;i++){ o[i].x+=mid.x; o[i].y+=mid.y; } lua_pushinteger(L,code); return g_give(L,o,n)+1;
}
static int g_side(GP a, GP b, GP c){ double s=(b.x-a.x)*(double)(c.y-a.y)-(c.x-a.x)*(double)(b.y-a.y); return s>1e-5?1:s<-1e-5?-1:0; }
static int g_between(GP a, GP b, GP c){ return a.x!=b.x?(a.x<=c.x && c.x<=b.x) || (a.x>=c.x && c.x>=b.x):(a.y<=c.y && c.y<=b.y) || (a.y>=c.y && c.y>=b.y); }
static int g_cut(GP a, GP b, GP c, GP d, GP *p, GP *q){                       /* two segments: 'e' overlap, 'v' touch, '1' cross, '0' nothing */
    double den=a.x*(double)(d.y-c.y)+b.x*(double)(c.y-d.y)+d.x*(double)(b.y-a.y)+c.x*(double)(a.y-b.y), n1, n2, s, t; int code='?';
    if(den==0){ if(g_side(a,b,c)!=0) return '0'; int ac=g_between(a,b,c), ad=g_between(a,b,d), ca=g_between(c,d,a), cb=g_between(c,d,b); if(ac && ad){ *p=c; *q=d; } else if(ca && cb){ *p=a; *q=b; } else if(ac && cb){ *p=c; *q=b; } else if(ac && ca){ *p=c; *q=a; } else if(ad && cb){ *p=d; *q=b; } else if(ad && ca){ *p=d; *q=a; } else return '0'; return 'e'; }
    n1=a.x*(double)(d.y-c.y)+c.x*(double)(a.y-d.y)+d.x*(double)(c.y-a.y); if(n1==0 || n1==den) code='v'; s=n1/den; n2=-(a.x*(double)(c.y-b.y)+b.x*(double)(a.y-c.y)+c.x*(double)(b.y-a.y)); if(n2==0 || n2==den) code='v'; t=n2/den;
    if(s>0 && s<1 && t>0 && t<1) code='1'; else if(s<0 || s>1 || t<0 || t>1) code='0';
    p->x=(float)(a.x+s*(b.x-a.x)); p->y=(float)(a.y+s*(b.y-a.y)); return code;
}
static void g_push(GP *o, int *n, GP p){ if(*n<1 || o[*n-1].x!=p.x || o[*n-1].y!=p.y) o[(*n)++]=p; }
static int g_inside(const GP *p, int n, GP a){ int in=0; for(int i=0,j=n-1;i<n;j=i++){ GP u=p[j], v=p[i]; double c=((double)a.y-u.y)*(v.x-u.x)-((double)a.x-u.x)*(v.y-u.y); if(c==0 && g_between(u,v,a) && (u.x!=v.x || a.x==u.x)) return 1; if((u.y>a.y)!=(v.y>a.y) && (c<0)!=(v.y<u.y)) in=!in; } return in; }
static int k_convex_meet(lua_State *L){                                     /* intersectConvexConvex (O'Rourke): two lists -> area, points */
    int n, m, k=0, turned=0; GP *p=g_points(L,1,&n), *q=g_points(L,2,&m), *o=(GP*)room(L,2*(size_t)(n+m)+8), none={FLT_MAX,FLT_MAX};
    for(int z=0;z<2;z++){ GP *v=z?q:p; int l=z?m:n; double dx=v[0].x-v[l-1].x, dy=v[0].y-v[l-1].y; for(int i=1;i<l;i++){ double s=dx*(v[i].y-v[i-1].y)-dy*(v[i].x-v[i-1].x); if(s!=0){ if(s<0){ turned++; for(int a=0,b=l-1;a<b;a++,b--){ GP t=v[a]; v[a]=v[b]; v[b]=t; } } break; } } }
    int a=0, b=0, in=0, aa=0, ba=0, first=1, end=0; GP zero={0,0}; o[k++]=none;                                                           /* in: 1 the first, 2 the second is inside */
    do {
        int a1=(a+n-1)%n, b1=(b+m-1)%m; GP A={p[a].x-p[a1].x,p[a].y-p[a1].y}, B={q[b].x-q[b1].x,q[b].y-q[b1].y}, s, t; int c=g_side(zero,A,B), ha=g_side(q[b1],q[b],p[a]), hb=g_side(p[a1],p[a],q[b]), code=g_cut(p[a1],p[a],q[b1],q[b],&s,&t), step;
        if(code=='1' || code=='v'){ if(!in && first){ aa=ba=0; first=0; o[k++]=s; } g_push(o,&k,s); in=ha>0?1:hb>0?2:in; }
        if(code=='e' && (double)A.x*B.x+(double)A.y*B.y<0){ g_push(o,&k,s); g_push(o,&k,t); end=1; break; }                               /* only an edge in common */
        if(c==0 && ha<0 && hb<0){ end=1; break; }
        if(c==0 && ha==0 && hb==0) step=in==1?2:1; else if(c>=0) step=hb>0?1:2; else step=ha>0?2:1;
        if(step==1){ if(in==1) g_push(o,&k,p[a]); aa++; a=(a+1)%n; } else { if(in==2) g_push(o,&k,q[b]); ba++; b=(b+1)%m; }
    } while((aa<n || ba<m) && aa<2*n && ba<2*m);
    double area=0; if(end) k=0; else { for(int i=1;i<k;i++){ GP u=i==1?o[k-1]:o[i-1]; area+=(double)u.x*o[i].y-(double)u.y*o[i].x; } GP *r=o+1; k--; if(k>1 && r[k-1].x==r[0].x && r[k-1].y==r[0].y) k--; o=r; area=(float)(area*0.5); }
    if(!k){                                                                    /* one inside the other */
        int i=0; GP *r=NULL; while(i<m && g_inside(p,n,q[i])) i++; if(i==m){ r=q; k=m; } else { i=0; while(i<n && g_inside(q,m,p[i])) i++; if(i==n){ r=p; k=n; } }
        for(int j=0;r && j<k;j++){ GP u=r[j?j-1:k-1]; area+=(double)u.x*r[j].y-(double)u.y*r[j].x; } area=(float)(area*0.5); if(r) o=r;
    }
    if(turned==2) for(int i=0,j=k-1;i<j;i++,j--){ GP t=o[i]; o[i]=o[j]; o[j]=t; }
    lua_pushnumber(L,(float)fabs(area)); return g_give(L,o,k)+1;
}
/* ---------- lines through points ---------- */
/* Multiplied and added in one step where the compiler does so for arm64: the kind l1 goes to another line after the smallest difference (tests/cvmat with OpenCV 3.4.20 for arm64). */
static void g_line(const GP *p, int n, const float *w, float *line){
    double x=0, y=0, x2=0, y2=0, xy=0, s=0; for(int i=0;i<n;i++){ if(w){ x+=w[i]*p[i].x; y+=w[i]*p[i].y; x2+=w[i]*p[i].x*p[i].x; y2+=w[i]*p[i].y*p[i].y; xy+=w[i]*p[i].x*p[i].y; s+=w[i]; } else { x+=p[i].x; y+=p[i].y; x2+=p[i].x*p[i].x; y2+=p[i].y*p[i].y; xy+=p[i].x*p[i].y; } }
    if(!w) s=(float)n;
    x/=s; y/=s; x2/=s; y2/=s; xy/=s; const double dxy=fma(-x,y,xy), dx2=fma(-x,x,x2), dy2=fma(-y,y,y2); float t=(float)atan2(2*dxy,dx2-dy2)/2; line[0]=cosf(t); line[1]=sinf(t); line[2]=(float)x; line[3]=(float)y;
}
static int k_fit_line(lua_State *L){                                        /* fitLine: ({x1, y1, ...}, kind 1 l1, 2 l2, 4 l12, 5 fair, 6 welsch, 7 huber, param, reps, aeps) -> vx, vy, x, y */
    int n, kind=(int)luaL_checkinteger(L,2); GP *p=g_points(L,1,&n); float c=(float)luaL_optnumber(L,3,0), reps=(float)luaL_optnumber(L,4,0.01), aeps=(float)luaL_optnumber(L,5,0.01), line[4]={0,0,0,0}, l[4], old[4]={0,0,0,0}; if(reps==0) reps=1; if(aeps==0) aeps=0.01f;
    if(kind==2) g_line(p,n,NULL,line); else {
        float *w=(float*)room(L,(size_t)n), *r=(float*)room(L,(size_t)n); double least=DBL_MAX, err=0; uint64_t rng=~(uint64_t)0;
        double done=0; for(int k=0;k<20;k++){
            memset(w,0,(size_t)n*sizeof *w); for(int i=0;i<(n<10?n:10);){ rng=(uint64_t)(uint32_t)rng*4164903690U+(rng>>32); int j=(int)((uint32_t)rng%(uint32_t)n); if(w[j]<FLT_EPSILON){ w[j]=1; i++; } }
            g_line(p,n,w,l);
            for(int i=0;i<30;i++){
                toil(L,&done,16.0*n); if(i){ double t=fmaf(l[0],old[0],l[1]*old[1]); t=t<-1?-1:t>1?1:t; if(fabs(acos(t))<aeps){ float x=fabsf(l[2]-old[2]), y=fabsf(l[3]-old[3]); if((x>y?x:y)<reps) break; } }
                float nx=l[1], ny=-l[0]; double sum=0; err=0; for(int j=0;j<n;j++){ float x=p[j].x-l[2], y=p[j].y-l[3]; r[j]=fabsf(fmaf(nx,x,ny*y)); err+=r[j]; }
                if(err<least){ least=err; memcpy(line,l,sizeof l); if(err<n*FLT_EPSILON) break; }
                for(int j=0;j<n;j++){
                    float d=r[j]; if(kind==1) w[j]=(float)(1./(d>1e-6?d:1e-6)); else if(kind==4) w[j]=1.0f/(float)sqrt(1+(double)(d*d*0.5)); else if(kind==5) w[j]=1/fmaf(d,c==0?1/1.3998f:1/c,1); else if(kind==6){ float q=c==0?1/2.9846f:1/c; w[j]=(float)exp(-d*d*q*q); } else { float q=c<=0?1.345f:c; w[j]=d<q?1.0f:q/d; }
                    sum+=w[j];
                }
                if(fabs(sum)>FLT_EPSILON){ sum=1./sum; for(int j=0;j<n;j++) w[j]=(float)(w[j]*sum); } else for(int j=0;j<n;j++) w[j]=1;
                memcpy(old,l,sizeof l); g_line(p,n,w,l);
            }
        }
        if(err<least) memcpy(line,l,sizeof l);
    }
    for(int i=0;i<4;i++) lua_pushnumber(L,line[i]);
    return 4;
}
/* ---------- the smallest triangle (O'Rourke and others 1986, Parvu's implementation) ---------- */
typedef struct { const GP *p; int n; } Tri;
enum { T_BELOW=1, T_ABOVE, T_CRITICAL };
static int t_like(double a, double b){ double m=fabs(a), n=fabs(b); if(n>m) m=n; if(m<1) m=1; return fabs(a-b)<=1e-5*m; }
static int t_le(double a, double b){ return a<b || t_like(a,b); }
static int t_next(const Tri *t, int i){ return (i+1)%t->n; }
static int t_prev(const Tri *t, int i){ return i?i-1:t->n-1; }
static double t_far(GP a, GP b, GP c){ double x=c.x-b.x, y=b.y-a.y, u=b.x-a.x, v=c.y-b.y, d=sqrt(x*x+v*v); return d!=0?fabs(x*y-u*v)/d:0; }
static double t_high(const Tri *t, GP a, int c){ return t_far(a,t->p[c],t->p[t_prev(t,c)]); }
#define T_HIGH(i) t_high(t,t->p[i],c)
static double t_angle(GP a, GP b){ double y=b.y-a.y, x=b.x-a.x, r=atan2(y,x)*180/3.1415926535897932384626433832795; return r<0?r+360:r; }
static double t_back(double a){ return a>180?a-180:a+180; }
static int t_btw(double a, double b, double c){
    if(fabs(b-c)>180){ double hi=b>c?b:c, lo=b>c?c:b; return (hi<a && t_le(a,360)) || (t_le(0,a) && a<lo); }
    return (int)(b-c)%180>0?c<a && a<b:b<a && a<c;
}
static void t_eq(GP p, GP q, double *a, double *b, double *c){ *a=q.y-p.y; *b=p.x-q.x; *c=-p.y**b-p.x**a; }
static int t_meet(double a1, double b1, double c1, double a2, double b2, double c2, GP *o){ double d=a1*b2-a2*b1; if(t_like(d,0)) return 0; o->x=(float)((c1*b2-c2*b1)/d); o->y=(float)((c2*a1-c1*a2)/d); return 1; }
static int t_cross(GP a1, GP b1, GP a2, GP b2, GP *o){ double A=b1.y-a1.y, B=a1.x-b1.x, C=a2.x-b2.x, D=b2.y-a2.y; return t_meet(A,B,a1.x*A+a1.y*B,D,C,a2.x*D+a2.y*C,o); }
static int t_line(double a1, double b1, double c1, double a2, double b2, double c2){ return t_like(a1*b2,a2*b1) && t_like(b1*c2,b2*c1) && t_like(a1*c2,a2*c1); }
static int t_gamma_at(const Tri *t, int c, int i, GP s1, GP e1, GP s2, GP e2, GP *o){  /* where the first side is twice as high as point i; the solution on the polygon's side */
    double a1, b1, c1, a2, b2, c2; GP p, q; t_eq(s1,e1,&a1,&b1,&c1); t_eq(s2,e2,&a2,&b2,&c2); double k=2*T_HIGH(i)*sqrt(a2*a2+b2*b2);
    if(!(t_meet(a1,b1,-c1,a2,b2,-c2-k,&p) && t_meet(a1,b1,-c1,a2,b2,-c2+k,&q))){ if(!t_line(a1,b1,-c1,a2,b2,-c2-k) && !t_line(a1,b1,-c1,a2,b2,-c2+k)) return 0; p=s1; q=e1; }
    GP n=t->p[t_next(t,c)]; t_eq(t->p[c],t->p[t_prev(t,c)],&a1,&b1,&c1); *o=g_sign(a1*p.x+b1*p.y+c1)==g_sign(a1*n.x+b1*n.y+c1)?p:q; return 1;
}
static int t_gamma(const Tri *t, int i, int a, int c, GP *o){ return t_gamma_at(t,c,i,t->p[a],t->p[t_prev(t,a)],t->p[c],t->p[t_prev(t,c)],o); }
static int t_where(const Tri *t, double g, int i, int c){
    double p=t_angle(t->p[t_prev(t,i)],t->p[i]), s=t_angle(t->p[t_next(t,i)],t->p[i]), f=t_angle(t->p[t_prev(t,c)],t->p[c]); int in=t_btw(f,p,s); if(!in && t_btw(t_back(f),p,s)){ f=t_back(f); in=1; }
    if(in){ int j=t_btw(g,p,f) || t_like(g,p)?t_prev(t,i):t_btw(g,s,f) || t_like(g,s)?t_next(t,i):-1; if(j>=0) return T_HIGH(j)>T_HIGH(i)?T_ABOVE:T_BELOW; }
    else if(t_btw(g,p,s) || (t_like(g,p) && !t_like(g,f)) || (t_like(g,s) && !t_like(g,f))) return T_BELOW;
    return T_CRITICAL;
}
static int t_on(GP a, GP b, GP c){ double x1=a.x-b.x, y1=a.y-b.y, x2=a.x-c.x, y2=a.y-c.y, x3=b.x-c.x, y3=b.y-c.y; return t_like(sqrt(x1*x1+y1*y1)+sqrt(x2*x2+y2*y2),sqrt(x3*x3+y3*y3)); }
static int t_same(GP a, GP b){ return t_like(a.x,b.x) && t_like(a.y,b.y); }
static double t_size(GP a, GP b, GP c){ double p=(a.x*b.y)+(a.y*c.x)+(b.x*c.y), n=(b.y*c.x)+(a.x*c.y)+(a.y*b.x); return fabs(p-n)/2; }
static int k_triangle(lua_State *L){                                        /* minEnclosingTriangle: ({x1, y1, ...}) -> area, corners */
    int n; GP *q=g_points(L,1,&n), *h=(GP*)room(L,(size_t)n+4), best[3], g; Tri T={h,g_hull(L,q,n,1,h)}, *t=&T; double area=DBL_MAX; int a=1, b=2, some=0; n=T.n; if(n<1) return luaL_error(L,"image.cv.min_enclosing_triangle: no points");
    if(n<=3){ for(int i=0;i<3;i++) best[i]=h[i%n]; area=t_size(best[0],best[1],best[2]); some=1; }
    else for(int c=0, turns=0;c<n;c++){
        check_stop(L,c);
        while((T_HIGH(t_next(t,b))>T_HIGH(b) || t_like(T_HIGH(t_next(t,b)),T_HIGH(b))) && turns++<64*n) b=t_next(t,b);
        while(T_HIGH(b)>T_HIGH(a) && turns++<64*n){ if(t_gamma(t,a,a,c,&g) && t_where(t,t_angle(h[b],g),b,c)==T_BELOW) b=t_next(t,b); else a=t_next(t,a); }
        while(t_gamma(t,b,a,c,&g) && t_where(t,t_angle(h[b],g),b,c)==T_BELOW && (T_HIGH(b)>T_HIGH(t_prev(t,a)) || t_like(T_HIGH(b),T_HIGH(t_prev(t,a)))) && turns++<64*n) b=t_next(t,b);
        GP cs=h[t_prev(t,c)], ce=h[c], as=h[t_prev(t,a)], ae=h[a], bs, be=h[b], A, B, C, m; int flag=2;
        if((t_gamma(t,b,a,c,&g) && t_where(t,t_angle(g,h[b]),b,c)==T_ABOVE) || T_HIGH(b)<T_HIGH(t_prev(t,a))){
            bs=h[t_prev(t,b)]; if(t_cross(bs,be,cs,ce,&A) && t_cross(bs,be,as,ae,&C)){ m=g_mid(A,C); if(t_high(t,m,c)<T_HIGH(t_prev(t,a))){ as=h[t_prev(t,a)]; if(!t_gamma_at(t,c,t_prev(t,a),bs,be,cs,ce,&ae)) continue; flag=0; } }
        } else { if(!t_gamma(t,b,a,c,&bs)) continue; flag=1; }
        if(!t_cross(as,ae,bs,be,&C) || !t_cross(as,ae,cs,ce,&B) || !t_cross(bs,be,cs,ce,&A)) continue;
        if(!(flag==0?t_same(g_mid(B,C),h[t_prev(t,a)]):t_on(g_mid(B,C),as,ae)) || !(flag==1?t_same(g_mid(A,C),h[b]):t_on(g_mid(A,C),bs,be)) || !(flag==2 || t_on(g_mid(A,B),cs,ce))) continue;
        double s=t_size(A,B,C); if(s<area){ area=s; best[0]=A; best[1]=B; best[2]=C; some=1; }
    }
    if(!some) return luaL_error(L,"image.cv.min_enclosing_triangle: no triangle");
    lua_pushnumber(L,area); return g_give(L,best,3)+1;
}
/* ---------- outlines with fewer points, moments ---------- */
typedef struct { double x, y; int i; } GD;
static int k_approx(lua_State *L){                                          /* approxPolyDP: ({x1, y1, ...}, eps, closed) -> numbers of the points that stay, in OpenCV's order */
    luaL_checktype(L,1,LUA_TTABLE); int n=(int)lua_rawlen(L,1)/2, round=lua_toboolean(L,3), loop=round, m=0, top=0, pos=0, cap=16, right=0, rend=0, le=0; double eps=luaL_checknumber(L,2); eps*=eps; if(!(eps<1e300)) eps=eps>0?1e300:0; if(n<1){ lua_newtable(L); return 1; }
    GD *p=(GD*)room(L,3*(size_t)n), *d=(GD*)room(L,3*(size_t)n+3), a={-1000000,-1000000,0}, b, q; for(int k=0;k<n;k++){ lua_rawgeti(L,1,2*k+1); lua_rawgeti(L,1,2*k+2); p[k].x=lua_tonumber(L,-2); p[k].y=lua_tonumber(L,-1); p[k].i=k+1; lua_pop(L,2); if(!(fabs(p[k].x)<1e150 && fabs(p[k].y)<1e150)) return luaL_error(L,"image.cv.approx_poly_dp: point %d is out of range",k+1); }      /* the products below stay finite: otherwise it would divide for ever */
    cap=2*n+8; int *st=(int*)room(L,(size_t)cap+4), turns=3;                   /* pairs: start, end */
#define G_READ(v,from,at,count) do { v=from[at]; if(++at>=(count)) at=0; } while(0)
    if(!loop){ if(p[0].x!=p[n-1].x || p[0].y!=p[n-1].y){ st[0]=0; st[1]=n-1; top=1; } else { loop=1; turns=1; } right=n; }
    if(loop){
        right=0; for(int i=0;i<turns;i++){ double far=0; pos=(pos+right)%n; G_READ(a,p,pos,n); for(int j=1;j<n;j++){ G_READ(q,p,pos,n); double x=q.x-a.x, y=q.y-a.y, t=x*x+y*y; if(t>far){ far=t; right=j; } } le=far<=eps; }
        if(!le){ int s=pos%n; right=(right+s)%n; st[0]=right; st[1]=s; st[2]=s; st[3]=right; top=2; } else d[m++]=a;      /* two points far apart */
    }
    double done=0;
    while(top>0){
        int s=st[2*--top], e=st[2*top+1]; b=p[e]; pos=s; G_READ(a,p,pos,n);
        if(pos!=e){ double x=b.x-a.x, y=b.y-a.y, far=0; toil(L,&done,4.0*((e-s+n)%n)); while(pos!=e){ G_READ(q,p,pos,n); double t=fabs((q.y-a.y)*x-(q.x-a.x)*y); if(t>far){ far=t; right=(pos+n-1)%n; } } le=far*far<=eps*(x*x+y*y); } else { le=1; a=p[s]; }
        if(le) d[m++]=a; else { rend=e; st[2*top]=right; st[2*top+1]=rend; top++; st[2*top]=s; st[2*top+1]=right; top++; }
    }
    if(!loop) d[m++]=p[n-1];
    int c=m, w; pos=round?c-1:0; G_READ(a,d,pos,c); w=pos; G_READ(q,d,pos,c);      /* points on nearly straight lines go too */
    for(int i=!round;i<c-!round && m>2;i++){
        G_READ(b,d,pos,c); double x=b.x-a.x, y=b.y-a.y, t=fabs((q.x-a.x)*y-(q.y-a.y)*x), z=(q.x-a.x)*(b.x-q.x)+(q.y-a.y)*(b.y-q.y);
        if(t*t<=0.5*eps*(x*x+y*y) && x!=0 && y!=0 && z>=0){ m--; d[w]=a=b; if(++w>=c) w=0; G_READ(q,d,pos,c); i++; continue; }
        d[w]=a=q; if(++w>=c) w=0; q=b;
    }
    if(!round) d[w]=q;
#undef G_READ
    lua_createtable(L,m,0); for(int i=0;i<m;i++){ lua_pushinteger(L,d[i].i); lua_rawseti(L,-2,i+1); } return 1;
}
static const char *const MOMENT[]={"m00","m10","m01","m20","m11","m02","m30","m21","m12","m03","mu20","mu11","mu02","mu30","mu21","mu12","mu03","nu20","nu11","nu02","nu30","nu21","nu12","nu03"};
static int k_moments(lua_State *L){                                         /* moments of an outline { x1, y1, … } or of the values of a matrix */
    int n=0; double a[10]={0}, m[24]={0}, x0=0, y0=0; static const double F[]={0.5,1./6,1./6,1./12,1./24,1./12,1./20,1./60,1./60,1./20};
    if(lua_isuserdata(L,1)){ Mat *g=mat_any(L,1); if(g->ch!=1) return luaL_error(L,"image.cv.moments: one channel expected"); double *v=room(L,(size_t)g->cols);
        for(int y=0;y<g->rows;y++){ check_stop(L,y); get_row(g,y,v); double r[4]={0}, Y=y; for(int x=0;x<g->cols;x++){ double z=v[x], X=x; r[0]+=z; r[1]+=z*X; r[2]+=z*X*X; r[3]+=z*X*X*X; } a[0]+=r[0]; a[1]+=r[1]; a[2]+=r[0]*Y; a[3]+=r[2]; a[4]+=r[1]*Y; a[5]+=r[0]*Y*Y; a[6]+=r[3]; a[7]+=r[2]*Y; a[8]+=r[1]*Y*Y; a[9]+=r[0]*Y*Y*Y; }
        for(int i=0;i<10;i++) a[i]/=F[i];
    } else { luaL_checktype(L,1,LUA_TTABLE); n=(int)lua_rawlen(L,1)/2; }
    for(int i=-1;i<n;i++){
        int k=i<0?n-1:i; if(k<0) break; lua_rawgeti(L,1,2*k+1); lua_rawgeti(L,1,2*k+2); double x=lua_tonumber(L,-2), y=lua_tonumber(L,-1); lua_pop(L,2);
        if(i>=0){ double x2=x*x, y2=y*y, u2=x0*x0, v2=y0*y0, s=x0*y-x*y0, u=x0+x, v=y0+y; a[0]+=s; a[1]+=s*u; a[2]+=s*v; a[3]+=s*(x0*u+x2); a[4]+=s*(x0*(v+y0)+x*(v+y)); a[5]+=s*(y0*v+y2); a[6]+=s*u*(u2+x2); a[9]+=s*v*(v2+y2); a[7]+=s*(u2*(3*y0+y)+2*x*x0*v+x2*(y0+3*y)); a[8]+=s*(v2*(3*x0+x)+2*y*y0*u+y2*(x0+3*x)); }
        x0=x; y0=y;
    }
    if(fabs(a[0])>FLT_EPSILON){
        double cx=0, cy=0, inv=0, *u=m+10, *v=m+17; for(int i=0;i<10;i++) m[i]=a[i]*(a[0]>0?F[i]:-F[i]);
        if(fabs(m[0])>DBL_EPSILON){ inv=1./m[0]; cx=m[1]*inv; cy=m[2]*inv; } double p=m[3]-m[1]*cx, q=m[4]-m[1]*cy, r=m[5]-m[2]*cy; u[0]=p; u[1]=q; u[2]=r; u[3]=m[6]-cx*(3*p+cx*m[1]); q+=q; u[4]=m[7]-cx*(q+cx*m[2])-cy*p; u[5]=m[8]-cy*(q+cy*m[1])-cx*r; u[6]=m[9]-cy*(3*r+cy*m[2]);
        double s=sqrt(fabs(inv)), s2=inv*inv, s3=s2*s; for(int i=0;i<7;i++) v[i]=u[i]*(i<3?s2:s3);
    }
    lua_createtable(L,0,24); for(int i=0;i<24;i++){ lua_pushnumber(L,m[i]); lua_setfield(L,-2,MOMENT[i]); } return 1;
}
static int k_hu(lua_State *L){                                              /* the table of k_moments -> list of Hu's seven numbers */
    luaL_checktype(L,1,LUA_TTABLE); double v[7], h[7]; for(int i=0;i<7;i++){ lua_getfield(L,1,MOMENT[17+i]); v[i]=lua_tonumber(L,-1); lua_pop(L,1); } double t0=v[3]+v[5], t1=v[4]+v[6], q0=t0*t0, q1=t1*t1, n4=4*v[1], s=v[0]+v[2], d=v[0]-v[2];
    h[0]=s; h[1]=d*d+n4*v[1]; h[3]=q0+q1; h[5]=d*(q0-q1)+n4*t0*t1; t0*=q0-3*q1; t1*=3*q0-q1; q0=v[3]-3*v[5]; q1=3*v[4]-v[6]; h[2]=q0*q0+q1*q1; h[4]=q0*t0+q1*t1; h[6]=q1*t0-q0*t1; lua_createtable(L,7,0); for(int i=0;i<7;i++){ lua_pushnumber(L,h[i]); lua_rawseti(L,-2,i+1); } return 1;
}
static int k_overlap(lua_State *L){                                         /* (a[, b, x, y]) -> points set in a, or in both when b lies at x, y of a */
    Mat *a=mat(L,1); lua_Integer n=0; if(lua_isnoneornil(L,2)){ for(size_t i=0,k=bytes_of(a);i<k;i++) n+=a->data[i]!=0; } else {
        Mat *b=mat(L,2); int x=(int)luaL_checkinteger(L,3), y=(int)luaL_checkinteger(L,4), x0=x>0?x:0, x1=x+b->cols<a->cols?x+b->cols:a->cols; if(a->type!=U8 || b->type!=U8 || a->ch!=1 || b->ch!=1) return luaL_error(L,"image.cv: masks expected");
        for(int r=y>0?y:0;r<a->rows && r<y+b->rows;r++){ const unsigned char *p=a->data+(size_t)r*(size_t)a->cols, *q=b->data+(size_t)(r-y)*(size_t)b->cols; for(int c=x0;c<x1;c++) n+=p[c] && q[c-x]; }
    }
    lua_pushinteger(L,n); return 1;
}
