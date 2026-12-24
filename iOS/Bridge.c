#include "Bridge.h"
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

typedef struct {size_t used; int ticks; size_t max;} Budget;

static void *limited(void *ctx, void *p, size_t old, size_t n) {
    Budget *b = ctx;
    if (!p) old = 0;
    if (!n) { free(p); b->used -= old; return NULL; }
    if (n > b->max - (b->used - old)) return NULL;
    void *q = realloc(p,n);
    if (q) b->used = b->used - old + n;
    return q;
}

static void tick(lua_State *L, lua_Debug *ar) {
    (void)ar;
    void *ctx;
    lua_getallocf(L,&ctx);
    if (--((Budget *)ctx)->ticks <= 0) luaL_error(L,"Vượt giới hạn lệnh");
}

int moc_run(const char *code, const char *input, char *out, size_t capacity) {
    Budget budget = {0, 1000, 8388608};
    lua_State *L = lua_newstate(limited,&budget);
    if (!L) { snprintf(out,capacity,"Thiếu bộ nhớ"); return 1; }
    luaL_requiref(L,"_G",luaopen_base,1);
    lua_pop(L,1);
    const char *blocked[]={"load","loadfile","dofile","pcall","xpcall","collectgarbage",
                          "setmetatable","print","warn",NULL};
    for(int i=0;blocked[i];i++){lua_pushnil(L);lua_setglobal(L,blocked[i]);}
    luaL_requiref(L,"string",luaopen_string,1);
    const char *removeFns[]={"dump","pack","unpack","packsize","format","rep",NULL};
    for(int i=0;removeFns[i];i++){lua_pushnil(L);lua_setfield(L,-2,removeFns[i]);}
    lua_pop(L,1);
    luaL_requiref(L,"table",luaopen_table,1);
    lua_pop(L,1);
    luaL_requiref(L,"utf8",luaopen_utf8,1);
    lua_pop(L,1);
    if(strlen(input)>65536 || strlen(code)>262144){
        snprintf(out,capacity,"Dữ liệu quá dài"); lua_close(L); return 1;
    }
    lua_pushstring(L,input);
    lua_setglobal(L,"text");
    lua_sethook(L,tick,LUA_MASKCOUNT,1000);
    int err = luaL_loadbufferx(L,code,strlen(code),"Moc","t");
    if(!err) err = lua_pcall(L,0,1,0);
    if(lua_type(L,-1)!=LUA_TSTRING){
        snprintf(out,capacity,"Cần trả về chuỗi bằng return"); err=1;
    } else {
        size_t len;
        const char *s=lua_tolstring(L,-1,&len);
        if(len>=capacity || memchr(s,0,len)){
            snprintf(out,capacity,"Kết quả quá dài hoặc chứa byte 0"); err=1;
        } else memcpy(out,s,len+1);
    }
    lua_close(L);
    return err;
}

// Compile text only. No libraries, execution, or access to the running state.
int moc_check_syntax(const char *code, char *out, size_t capacity) { return code ? moc_check_syntax_n(code, strlen(code), out, capacity) : 1; }
// Any bytes, also a compiled chunk; as long as a script may be.
int moc_check_syntax_n(const char *code, size_t n, char *out, size_t capacity) {
    if (!code || !out || !capacity) return 1;
    out[0] = 0;
    Budget budget = {0, 0, 67108864 + (n < 12582912 ? n : 12582912) * 16};          // at most 256 MB
    lua_State *L = lua_newstate(limited, &budget);
    if (!L) return 1;
    int status = luaL_loadbufferx(L, code, n, "Moc", NULL);
    if (status) {
        const char *reason = lua_tostring(L, -1);
        if (reason) snprintf(out, capacity, "%s", reason);
    }
    lua_close(L);
    return status == LUA_ERRMEM ? 0 : status;                                      // no room to tell: the run will
}
