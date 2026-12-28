/* image_ncnn.c: the natives of Lua/compat/image_ncnn.lua on iOS/NcnnBridge.h (ncnn 20260526, third_party/ncnn). Matrices cross as bytes of float32 and a shape, so this file knows nothing of the
   engine's tensors. A net stays open while one of its extractors lives; both close when collected. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "lua.h"
#include "lauxlib.h"
#include "Bridge.h"
#include "NcnnBridge.h"
#ifndef __APPLE__
extern __typeof__(moc_ncnn_version) moc_ncnn_version __attribute__((weak));  /* test programs without the library link as well */
extern __typeof__(moc_ncnn_open) moc_ncnn_open __attribute__((weak));
extern __typeof__(moc_ncnn_close) moc_ncnn_close __attribute__((weak));
extern __typeof__(moc_ncnn_names) moc_ncnn_names __attribute__((weak));
extern __typeof__(moc_ncnn_extractor) moc_ncnn_extractor __attribute__((weak));
extern __typeof__(moc_ncnn_extractor_close) moc_ncnn_extractor_close __attribute__((weak));
extern __typeof__(moc_ncnn_input) moc_ncnn_input __attribute__((weak));
extern __typeof__(moc_ncnn_extract) moc_ncnn_extract __attribute__((weak));
#define NC_HAVE (moc_ncnn_open != NULL)
#else
#define NC_HAVE 1
#endif
#define NC_NET "moc.ncnn.net"
#define NC_EX "moc.ncnn.extractor"
typedef struct { void *net; int passes; int closing; } NcNet;               /* closing: asked to close while extractors live (only by the collector) */
typedef struct { void *ex; NcNet *of; } NcEx;

static void nc_net_drop(NcNet *n){ if(n->net && !n->passes){ moc_ncnn_close(n->net); n->net=NULL; } }
static int nc_net_gc(lua_State *L){ NcNet *n=(NcNet*)luaL_checkudata(L,1,NC_NET); n->closing=1; nc_net_drop(n); return 0; }
static void nc_ex_drop(NcEx *e){ if(e->ex){ moc_ncnn_extractor_close(e->ex); e->ex=NULL; NcNet *n=e->of; n->passes--; if(n->closing) nc_net_drop(n); } }
static int nc_ex_gc(lua_State *L){ nc_ex_drop((NcEx*)luaL_checkudata(L,1,NC_EX)); return 0; }
static int nc_flag(lua_State *L, int t, const char *k){ int v=-1; if(lua_istable(L,t)){ if(lua_getfield(L,t,k)!=LUA_TNIL) v=lua_toboolean(L,-1); lua_pop(L,1); } return v; }
static void nc_options(lua_State *L, int t, MocNcnnOptions *o){
    o->threads=0; if(lua_istable(L,t)){ if(lua_getfield(L,t,"threads")!=LUA_TNUMBER){ lua_pop(L,1); lua_getfield(L,t,"num_threads"); } if(lua_isnumber(L,-1)){ lua_Integer v=0; if(lua_tointegerx(L,-1,NULL)) v=lua_tointeger(L,-1); o->threads = v>0 && v<=64 ? (int)v : 0; } lua_pop(L,1); }
    o->light=nc_flag(L,t,"light_mode"); if(o->light<0) o->light=nc_flag(L,t,"lightmode"); o->winograd=nc_flag(L,t,"use_winograd_convolution"); o->sgemm=nc_flag(L,t,"use_sgemm_convolution"); o->packing=nc_flag(L,t,"use_packing_layout"); o->int8=nc_flag(L,t,"use_int8_inference");
}
static int nc_version(lua_State *L){ if(!NC_HAVE) return 0; lua_pushstring(L,moc_ncnn_version()); return 1; }      /* nil: this program has no ncnn */
static int nc_open(lua_State *L){                                            /* (param path, model path[, options]) -> net | nil, "param" | "model" | "memory" | "none" */
    const char *param=luaL_checkstring(L,1), *model=luaL_checkstring(L,2); MocNcnnOptions o; nc_options(L,3,&o); if(!NC_HAVE){ lua_pushnil(L); lua_pushliteral(L,"none"); return 2; }
    NcNet *n=(NcNet*)lua_newuserdatauv(L,sizeof *n,0); memset(n,0,sizeof *n); if(luaL_newmetatable(L,NC_NET)){ lua_pushcfunction(L,nc_net_gc); lua_setfield(L,-2,"__gc"); } lua_setmetatable(L,-2);
    int why=0; char pm[4096], mm[4096]; n->net=moc_ncnn_open(moc_fs_readable(param,pm),moc_fs_readable(model,mm),&o,&why);      /* as every path of a script: Lua/mocpath.h */
    if(!n->net){ lua_pushnil(L); lua_pushstring(L,why==MOC_NCNN_PARAM?"param":why==MOC_NCNN_MODEL?"model":"memory"); return 2; } return 1;
}
static NcNet *nc_net(lua_State *L){ NcNet *n=(NcNet*)luaL_checkudata(L,1,NC_NET); if(!n->net) luaL_error(L,"the net has been closed"); return n; }
static int nc_close(lua_State *L){ NcNet *n=(NcNet*)luaL_checkudata(L,1,NC_NET); if(n->net && n->passes){ lua_pushboolean(L,0); return 1; } nc_net_drop(n); lua_pushboolean(L,1); return 1; }      /* false: extractors live */
static int nc_names(lua_State *L){                                           /* (net, outputs?) -> { name, … } */
    NcNet *n=nc_net(L); int out=lua_toboolean(L,2), count=moc_ncnn_names(n->net,out,-1,NULL); lua_createtable(L,count,0);
    for(int i=0;i<count;i++){ const char *s=NULL; moc_ncnn_names(n->net,out,i,&s); lua_pushstring(L,s?s:""); lua_rawseti(L,-2,i+1); } return 1;
}
static int nc_extractor(lua_State *L){                                       /* (net[, options]) -> extractor | nil */
    NcNet *n=nc_net(L); MocNcnnOptions o; nc_options(L,2,&o); NcEx *e=(NcEx*)lua_newuserdatauv(L,sizeof *e,1); e->ex=NULL; e->of=n;
    if(luaL_newmetatable(L,NC_EX)){ lua_pushcfunction(L,nc_ex_gc); lua_setfield(L,-2,"__gc"); } lua_setmetatable(L,-2); lua_pushvalue(L,1); lua_setiuservalue(L,-2,1);      /* the net outlives it */
    e->ex=moc_ncnn_extractor(n->net,&o); if(!e->ex){ lua_pushnil(L); return 1; } n->passes++; return 1;
}
static int nc_ex_close(lua_State *L){ nc_ex_drop((NcEx*)luaL_checkudata(L,1,NC_EX)); return 0; }
static NcEx *nc_ex(lua_State *L){ NcEx *e=(NcEx*)luaL_checkudata(L,1,NC_EX); if(!e->ex) luaL_error(L,"the extractor has been closed"); return e; }
static const char *nc_blob(lua_State *L, int idx, int *index){ *index=-1; if(lua_type(L,idx)==LUA_TSTRING) return lua_tostring(L,idx); lua_Integer v=luaL_checkinteger(L,idx); *index = v>=0 && v<=INT32_MAX ? (int)v : -1; return NULL; }
static int nc_input(lua_State *L){                                           /* (extractor, name | index, bytes of float32, { sides }) -> 0 done | 1 refused | 2 bad shape | 3 memory */
    NcEx *e=nc_ex(L); int index; const char *name=nc_blob(L,2,&index); size_t len; const char *bytes=luaL_checklstring(L,3,&len); luaL_checktype(L,4,LUA_TTABLE);
    int shape[4], rank=(int)lua_rawlen(L,4); uint64_t total=1; if(rank<1 || rank>4){ lua_pushinteger(L,2); return 1; }
    for(int i=0;i<rank;i++){ lua_rawgeti(L,4,i+1); lua_Integer v=lua_tointeger(L,-1); lua_pop(L,1); if(v<1 || v>(1<<24)){ lua_pushinteger(L,2); return 1; } shape[i]=(int)v; total*=(uint64_t)v; if(total>(1u<<28)){ lua_pushinteger(L,2); return 1; } }
    if(total*sizeof(float)!=len){ lua_pushinteger(L,2); return 1; }
    if(!name && index<0){ lua_pushinteger(L,1); return 1; }
    float *copy=(float*)malloc(len); if(!copy){ lua_pushinteger(L,3); return 1; } memcpy(copy,bytes,len);                 /* a Lua string need not be aligned for float */
    int rc=moc_ncnn_input(e->ex,name,index,copy,shape,rank); free(copy); lua_pushinteger(L,rc); return 1;
}
static int nc_extract(lua_State *L){                                         /* (extractor, name | index) -> bytes of float32, { sides } | nil, 1 failed | 3 memory */
    NcEx *e=nc_ex(L); int index; const char *name=nc_blob(L,2,&index); float *data=NULL; int shape[4]={0,0,0,0}, rank=0;
    int rc = !name && index<0 ? 1 : moc_ncnn_extract(e->ex,name,index,&data,shape,&rank); if(rc){ lua_pushnil(L); lua_pushinteger(L,rc); return 2; }
    size_t total=1; for(int i=0;i<rank;i++) total*=(size_t)shape[i];
    if(total>(SIZE_MAX>>4)){ free(data); lua_pushnil(L); lua_pushinteger(L,3); return 2; }
    char *room=(char*)lua_newuserdatauv(L,total*sizeof(float)+1,0); memcpy(room,data,total*sizeof(float)); free(data);     /* the copy belongs to the collector before a string is made of it */
    lua_pushlstring(L,room,total*sizeof(float)); lua_createtable(L,rank,0); for(int i=0;i<rank;i++){ lua_pushinteger(L,shape[i]); lua_rawseti(L,-2,i+1); } return 2;
}
static const luaL_Reg NC_FNS[] = { {"version",nc_version}, {"open",nc_open}, {"close",nc_close}, {"names",nc_names}, {"extractor",nc_extractor}, {"extractor_close",nc_ex_close}, {"input",nc_input}, {"extract",nc_extract}, {NULL,NULL} };
int moc_image_ncnn_natives(lua_State *L){ luaL_newlib(L,NC_FNS); return 1; }  /* -> the table image_ncnn.lua gets as E.N */
