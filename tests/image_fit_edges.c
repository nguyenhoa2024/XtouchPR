#include "image_cv.c"
#include <stdio.h>
static int stop;
int moc_img_stop(void){return stop>0 && --stop==0;}
int moc_img_stop_error(lua_State *L){return luaL_error(L,"stop");}
int main(void){
    lua_State *L=luaL_newstate();
    int failures=0;
    for(int mode=0;mode<3;mode++) for(int kind=0;kind<6;kind++){
        lua_pushcfunction(L,k_ellipse);
        lua_newtable(L);
        int n=kind==5?10000:5;
        for(int i=0;i<n;i++){
            double x=kind==1?1:kind==2?i:cos(i);
            if(!i && kind==3) x=NAN;
            if(!i && kind==4) x=INFINITY;
            lua_pushnumber(L,x);lua_rawseti(L,-2,2*i+1);
            lua_pushnumber(L,kind==1?1:kind==2?i:sin(i));lua_rawseti(L,-2,2*i+2);
        }
        lua_pushinteger(L,mode);
        stop=kind==5?160:0;
        int err=lua_pcall(L,2,5,0);
        if(!!err!=(kind==5) || (kind==5 && !strstr(lua_tostring(L,-1)?lua_tostring(L,-1):"","stop"))){
            printf("mode %d kind %d error %d\n",mode,kind,err); failures++;
        }
        if(!err && kind<3) for(int j=1;j<=5;j++) if(!isfinite(lua_tonumber(L,j))) failures++;
        lua_settop(L,0);
    }
    stop=0;
    for(int side=1;side<=11;side+=side==1?6:4){
        unsigned char data[121]={1};
        Mat m={side,side,1,U8,data};
        luaL_newmetatable(L,MAT_MT); lua_pop(L,1);
        lua_pushcfunction(L,k_phase);
        *(Mat*)lua_newuserdatauv(L,sizeof m,0)=m;
        luaL_setmetatable(L,MAT_MT);lua_pushvalue(L,-1);
        lua_call(L,2,3);
        if(fabs(lua_tonumber(L,1)-(side==1?.5:0))>1e-5 || fabs(lua_tonumber(L,3)-1)>1e-5) failures++;
        lua_settop(L,0);
    }
    Mat large={1,4000000,1,U8,(unsigned char*)"x"};
    lua_pushcfunction(L,k_phase);
    *(Mat*)lua_newuserdatauv(L,sizeof large,0)=large;
    luaL_setmetatable(L,MAT_MT);lua_pushvalue(L,-1);
    stop=1;
    if(!lua_pcall(L,2,3,0) || !strstr(lua_tostring(L,-1),"too large")) failures++;
    lua_close(L);
    printf("%d failures\n",failures);
    return failures!=0;
}
