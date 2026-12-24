/* Included by image_cv.c. Models of Paddle Lite (iOS/PaddleBridge.h) with matrices for input and output, and the sums around them that have to be done in single precision as in PaddleOCR's public C++
   example (deploy/lite, Apache-2.0). The steps are in image_paddle.lua. */
#include "PaddleBridge.h"
#ifndef __APPLE__
extern __typeof__(moc_paddle_open) moc_paddle_open __attribute__((weak));    /* test programs without the library link as well */
extern __typeof__(moc_paddle_run) moc_paddle_run __attribute__((weak));
extern __typeof__(moc_paddle_close) moc_paddle_close __attribute__((weak));
#endif
#define NET_MT "moc.paddle.model"
static int net_gc(lua_State *L){ void **p=(void**)luaL_checkudata(L,1,NET_MT); if(*p){ moc_paddle_close(*p); *p=NULL; } return 0; }
static int k_net(lua_State *L){                                             /* (path) -> model | nil, reason */
    const char *path=luaL_checkstring(L,1); char why[512]="this build has no Paddle Lite"; void **p=(void**)lua_newuserdatauv(L,sizeof *p,0); *p=NULL; if(luaL_newmetatable(L,NET_MT)){ lua_pushcfunction(L,net_gc); lua_setfield(L,-2,"__gc"); } lua_setmetatable(L,-2);
    if(moc_paddle_open) *p=moc_paddle_open(path,why,sizeof why);
    if(!*p){ lua_pushnil(L); lua_pushstring(L,why); return 2; } return 1;
}
/* (model, picture uint8 with three channels, {mean of each}, {scale of each}[, {whole numbers} for a second input]) -> float32 matrix: the last side of the answer across, all others down; nothing in it: nil | nil, reason */
static int k_net_run(lua_State *L){
    void **p=(void**)luaL_checkudata(L,1,NET_MT); Mat *m=mat(L,2); double mean[3], scale[3]; list_arg(L,3,mean,3,0); list_arg(L,4,scale,3,1); if(!*p) return luaL_error(L,"the model has been closed"); if(m->type!=U8 || m->ch!=3) return luaL_error(L,"a colour picture is needed");
    size_t n=(size_t)m->rows*(size_t)m->cols; float *f=(float*)lua_newuserdatauv(L,3*n*sizeof(float),0); int32_t extra[4]; int more=0; if(lua_istable(L,5)) for(more=0;more<4 && lua_rawgeti(L,5,more+1)!=LUA_TNIL;more++){ extra[more]=(int32_t)lua_tointeger(L,-1); lua_pop(L,1); }
    for(int c=0;c<3;c++){ float t[256], a=(float)mean[c], b=(float)scale[c], u=(float)(1/255.0); for(int v=0;v<256;v++){ float x=(float)v*u; t[v]=(x-a)*b; } const unsigned char *s=m->data+c; float *d=f+(size_t)c*n; for(size_t i=0;i<n;i++) d[i]=t[s[3*i]]; }
    MocPaddleInput in[2]={{f,0,{1,3,m->rows,m->cols},4},{extra,1,{1,more},2}}; MocPaddleOutput out; char why[512]; if(moc_paddle_run(*p,in,more?2:1,&out,why,sizeof why)){ if(moc_img_stop()) return moc_img_stop_error(L); lua_pushnil(L); lua_pushstring(L,why); return 2; } if(moc_img_stop()) return moc_img_stop_error(L);
    int64_t w=out.rank?out.shape[out.rank-1]:1, h=1; for(int k=0;k+1<out.rank;k++) h*=out.shape[k]; if(w<1 || h<1){ lua_pushnil(L); return 1; } if(w>1<<24 || h>1<<24) return luaL_error(L,"the answer of the model is too large");
    Mat *o=mat_new(L,(int)h,(int)w,1,F32); memcpy(o->data,out.data,(size_t)w*(size_t)h*sizeof(float)); return 1;
}
static int k_net_bits(lua_State *L){                                        /* (float32 from 0 to 1) -> uint8, cut to whole numbers */
    Mat *m=mat(L,1); if(m->type!=F32) return luaL_error(L,"float32 expected"); Mat *o=mat_new(L,m->rows,m->cols,m->ch,U8); const float *f=(const float*)m->data; for(size_t i=0,n=(size_t)m->rows*(size_t)m->cols*(size_t)m->ch;i<n;i++) o->data[i]=(unsigned char)(f[i]*255); return 1;
}
static int k_net_letters(lua_State *L){                                     /* (steps x letters) -> { number of the letter from 0, … }, mean score: the best of each step, 0 = none, the same twice in a row is one */
    Mat *m=mat(L,1); if(m->type!=F32 || m->ch!=1) return luaL_error(L,"float32 expected"); int n=0, last=0; float sum=0; lua_newtable(L);
    for(int y=0;y<m->rows;y++){ const float *f=(const float*)m->data+(size_t)y*(size_t)m->cols; int b=0; for(int x=1;x<m->cols;x++) if(f[x]>f[b]) b=x; if(b>0 && !(y>0 && b==last)){ sum+=f[b]; lua_pushinteger(L,b); lua_rawseti(L,-2,++n); } last=b; }
    lua_pushnumber(L,n?sum/(float)n:0); return 2;
}
/* Clipper 6 (Angus Johnson), ClipperOffset with round joins on one closed outline: the corners of the outline moved outwards, in whole pixels. */
static int64_t n_round(double v){ return (int64_t)(v<0?v-0.5:v+0.5); }
static int k_net_grow(lua_State *L){                                        /* ({x1, y1, … x4, y4}, ratio) -> { x, y, … } */
    double v[8]; list_arg(L,1,v,8,0); float ratio=(float)luaL_checknumber(L,2), q[8], area=0, round=0; for(int i=0;i<8;i++) q[i]=(float)v[i];
    for(int i=0;i<4;i++){ int j=(i+1)%4; float x=q[2*i]-q[2*j], y=q[2*i+1]-q[2*j+1]; area+=q[2*i]*q[2*j+1]-q[2*i+1]*q[2*j]; round+=sqrtf(x*x+y*y); }
    area=(float)fabs((float)(area/2.0)); double by=area*ratio/round, X[4], Y[4], U[4], V[4]; int n=0, out=0;
    for(int i=0;i<4;i++){ double x=(int)q[2*i], y=(int)q[2*i+1]; if(n && X[n-1]==x && Y[n-1]==y) continue; X[n]=x; Y[n]=y; n++; } while(n>1 && X[0]==X[n-1] && Y[0]==Y[n-1]) n--;
    lua_newtable(L); if(n<3 || !(by>0)) return 1;
    double way=0; for(int i=0;i<n;i++){ int j=(i+1)%n; way+=(X[i]+X[j])*(Y[j]-Y[i]); } if(way<0) for(int i=0,j=n-1;i<j;i++,j--){ double t=X[i]; X[i]=X[j]; X[j]=t; t=Y[i]; Y[i]=Y[j]; Y[j]=t; }
    for(int i=0;i<n;i++){ int j=(i+1)%n; double x=X[j]-X[i], y=Y[j]-Y[i], f=1/sqrt(x*x+y*y); U[i]=y*f; V[i]=-x*f; }
    const double two_pi=6.283185307179586476925286766559; double tol=0.25>by*0.25?by*0.25:0.25, steps=3.141592653589793238/acos(1-tol/by); if(steps>by*3.141592653589793238) steps=by*3.141592653589793238; const double s=sin(two_pi/steps), c=cos(two_pi/steps), per=steps/two_pi;
#define PUT_(a,b) do{ lua_pushinteger(L,n_round(a)); lua_rawseti(L,-2,++out); lua_pushinteger(L,n_round(b)); lua_rawseti(L,-2,++out); }while(0)
    for(int j=0,k=n-1;j<n;k=j++){
        double a=U[k]*V[j]-U[j]*V[k], b=U[k]*U[j]+V[j]*V[k]; if(fabs(a*by)<1.0){ if(b>0){ PUT_(X[j]+U[k]*by,Y[j]+V[k]*by); continue; } } else if(a>1) a=1; else if(a<-1) a=-1;
        if(a*by<0){ PUT_(X[j]+U[k]*by,Y[j]+V[k]*by); PUT_(X[j],Y[j]); PUT_(X[j]+U[j]*by,Y[j]+V[j]*by); continue; }
        int turns=(int)n_round(per*fabs(atan2(a,b))); if(turns<1) turns=1; double x=U[k], y=V[k]; for(int i=0;i<turns;i++){ PUT_(X[j]+x*by,Y[j]+y*by); double t=x; x=x*c-s*y; y=t*s+y*c; } PUT_(X[j]+U[j]*by,Y[j]+V[j]*by);
    }
#undef PUT_
    return 1;
}
static int k_net_object(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); lua_newuserdatauv(L,1,0); lua_insert(L,1); lua_setmetatable(L,1); return 1; }      /* (metatable) -> userdata */
