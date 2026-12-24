/* Chunks of Lua 5.3 in the core (Lua/lmoc53.c), without the engine.
     luac53 run <file> [args…]            runs a script or a chunk with the standard libraries, "arg" as in lua
     luac53 dump <in> <out> [strip]       loads a file, writes string.dump of it
     luac53 turn <in> <out>               a chunk of luac 5.3 with the opcode numbers of the original
     luac53 fuzz <seconds> <seed> <files…>   changed chunks: files are chunks or .lua files with chunks in hexadecimal; every one must load or fail with an error, and run without a crash;
                                         LUAC53_KEEP=<file>: the chunk in work, for 'luac53 run' after a crash
   Build with -fsanitize=address,undefined for the last one. -DMOC53_FAR=9 makes every loop a "long" one. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <ctype.h>
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"

static void libs(lua_State *L){
    static const luaL_Reg all[] = {{"_G",luaopen_base},{"coroutine",luaopen_coroutine},{"table",luaopen_table},{"io",luaopen_io},{"os",luaopen_os},{"string",luaopen_string},
        {"math",luaopen_math},{"utf8",luaopen_utf8},{"debug",luaopen_debug},{NULL,NULL}};
    for(const luaL_Reg *l = all; l->func; l++){ luaL_requiref(L,l->name,l->func,1); lua_pop(L,1); }
}
static int traceback(lua_State *L){ luaL_traceback(L,L,lua_tostring(L,1),1); return 1; }
static int run(int n, char **v){
    lua_State *L = luaL_newstate(); libs(L);
    lua_newtable(L); for(int i = 0; i < n; i++){ lua_pushstring(L,v[i]); lua_rawseti(L,-2,i); } lua_setglobal(L,"arg");
    lua_pushcfunction(L,traceback);
    int rc = luaL_loadfile(L,v[0]);
    if(!rc){ for(int i = 1; i < n; i++) lua_pushstring(L,v[i]); rc = lua_pcall(L,n-1,0,1); }
    if(rc) fprintf(stderr,"%s\n",lua_tostring(L,-1));
    fflush(stdout); lua_close(L); return rc != 0;
}
static int writer(lua_State *L, const void *p, size_t n, void *f){ (void)L; return n && fwrite(p,1,n,f) != n; }
static int dump(char **v, int strip){
    lua_State *L = luaL_newstate(); libs(L);
    if(luaL_loadfile(L,v[0])){ fprintf(stderr,"%s\n",lua_tostring(L,-1)); return 1; }
    lua_getglobal(L,"string"); lua_getfield(L,-1,"dump"); lua_pushvalue(L,-3); lua_pushboolean(L,strip); lua_call(L,2,1);
    size_t n; const char *s = lua_tolstring(L,-1,&n); FILE *f = fopen(v[1],"wb"); if(!f) return 1;
    writer(L,s,n,f); fclose(f); lua_close(L); return 0;
}

typedef struct { unsigned char *p; size_t n; } Bytes;
static Bytes seeds[4096]; static int nseeds;
static void seed(const unsigned char *p, size_t n){ if(nseeds < 4096 && n > 40){ seeds[nseeds].p = malloc(n); memcpy(seeds[nseeds].p,p,n); seeds[nseeds++].n = n; } }
static int hex(int c){ return isdigit(c) ? c-'0' : c >= 'a' && c <= 'f' ? c-'a'+10 : -1; }
static void seeds_of(const char *path){
    FILE *f = fopen(path,"rb"); if(!f) return;
    static unsigned char b[1<<22]; size_t n = fread(b,1,sizeof b - 1,f); fclose(f); b[n] = 0;
    if(n > 4 && !memcmp(b,"\x1bLua",4)){ seed(b,n); return; }
    for(char *s = (char*)b; (s = strstr(s,"1b4c756153")); ){            /* hexadecimal, may have line ends and blanks inside */
        static unsigned char d[1<<21]; size_t k = 0; int half = -1;
        for(; *s && (hex(*s) >= 0 || isspace((unsigned char)*s)); s++) if(hex(*s) >= 0){ if(half < 0) half = hex(*s); else { d[k++] = (unsigned char)(half*16+hex(*s)); half = -1; } }
        seed(d,k);
    }
}
static unsigned rnd(void){ static unsigned long long x; if(!x) x = (unsigned)rand()|1; x ^= x << 13; x ^= x >> 7; x ^= x << 17; return (unsigned)(x >> 11); }
static size_t code_at[1<<20]; static int ncode;             /* places of instructions in the chunk, found by walking it like a reader does */
static size_t walk_string(const unsigned char *p, size_t n, size_t i){ if(i >= n) return n; size_t k = p[i++]; if(k == 0xff){ if(i+8 > n) return n; memcpy(&k,p+i,8); i += 8; } return !k ? i : k-1 > n-i ? n : i+k-1; }
static int num(const unsigned char *p, size_t n, size_t *i){ int x; if(*i+4 > n){ *i = n; return 0; } memcpy(&x,p+*i,4); *i += 4; return x < 0 || (size_t)x > n ? 0 : x; }
static size_t walk(const unsigned char *p, size_t n, size_t i){
    i = walk_string(p,n,i); i += 11; if(i >= n) return n;
    int k = num(p,n,&i); while(k-- && i+4 <= n){ if(ncode < 1<<20) code_at[ncode++] = i; i += 4; }
    k = num(p,n,&i); while(k-- && i < n){ int t = p[i++]; if(t == 1) i++; else if(t == 3 || t == 19) i += 8; else if(t == 4 || t == 20) i = walk_string(p,n,i); }
    k = num(p,n,&i); i += 2*(size_t)k; k = num(p,n,&i); while(k-- && i < n) i = walk(p,n,i);
    k = num(p,n,&i); i += 4*(size_t)k; k = num(p,n,&i); while(k-- && i < n) i = walk_string(p,n,i)+8;
    k = num(p,n,&i); while(k-- && i < n) i = walk_string(p,n,i);
    return i;
}
static int quiet(lua_State *L){ for(int i = lua_gettop(L); i; i--) luaL_tolstring(L,i,NULL), lua_pop(L,1); return 0; }
/* see lmoc53.c: ADD..VARARG before LOADK..SELF */
static void turn(unsigned char *p, size_t n){
    ncode = 0; walk(p,n,34);
    for(int k = 0; k < ncode; k++){ int op = p[code_at[k]] & 63; if(op > 0 && op < 46) p[code_at[k]] = (unsigned char)((p[code_at[k]] & 192) | (op >= 13 ? op-12 : op+33)); }
}
static int turn_file(char **v){
    seeds_of(v[0]); if(!nseeds) return 1;
    turn(seeds[0].p,seeds[0].n); FILE *f = fopen(v[1],"wb"); if(!f) return 1;
    writer(NULL,seeds[0].p,seeds[0].n,f); return fclose(f);
}
static void stop(lua_State *L, lua_Debug *ar){ (void)ar; luaL_error(L,"enough"); }
static size_t used, most = 64u<<20;
static void *grant(void *ud, void *p, size_t o, size_t n){            /* bounded memory; now and then none at all, so that every error path gives back what it has */
    static unsigned c; (void)ud; if(!p) o = 0;
    if(!n){ used -= o; free(p); return NULL; }
    if(n > o && (used+n-o > most || (most < (64u<<20) && ++c%7 == 0))) return NULL;
    void *q = realloc(p,n); if(q) used += n-o; return q;
}
static int panic(lua_State *L){ fprintf(stderr,"panic: %s\n",lua_tostring(L,-1)); abort(); }
static int fuzz(int secs, int n, char **v){
    for(int i = 0; i < n; i++) seeds_of(v[i]);
    if(!nseeds){ printf("no chunks\n"); return 1; }
    const char *keep_in = getenv("LUAC53_KEEP");
    long tries = 0, loaded = 0, ended = 0, dumped = 0; time_t end = time(NULL)+secs;
    while(time(NULL) < end) for(int round = 0; round < 50; round++){
        Bytes s = seeds[rnd()%nseeds]; size_t len = s.n; unsigned char *p = malloc(s.n+64); memcpy(p,s.p,s.n);
        if(rnd()%3 == 0) turn(p,len);
        ncode = 0; walk(p,len,34);
        for(int k = 1+rnd()%4; k-- && len > 40; ){
            unsigned how = rnd()%16;
            if(how < 11 && ncode){                          /* one field of an instruction, or a whole instruction from elsewhere */
                size_t at = code_at[rnd()%ncode]; unsigned i; memcpy(&i,p+at,4);
                switch(how){
                    case 0: case 1: i = (i & ~63u) | rnd()%47; break;
                    case 2: case 3: i = (i & ~(255u<<6)) | (rnd()%(rnd()%2 ? 12 : 256))<<6; break;
                    case 4: case 5: i = (i & ~(511u<<14)) | (rnd()%(rnd()%2 ? 12 : 512))<<14; break;
                    case 6: case 7: i = (i & ~(511u<<23)) | (rnd()%(rnd()%2 ? 12 : 512))<<23; break;
                    case 8: i = (i & 0x3fffu) | (unsigned)(131071+(int)(rnd()%40)-20)<<14; break;
                    case 9: memcpy(&i,p+code_at[rnd()%ncode],4); break;
                    default: { unsigned j; size_t o = code_at[rnd()%ncode]; memcpy(&j,p+o,4); memcpy(p+o,&i,4); i = j; }
                }
                memcpy(p+at,&i,4);
            }
            else if(how < 14) p[34+rnd()%(len-34)] = (unsigned char)(rnd()%2 ? rnd() : rnd()%6);
            else if(how == 14) len = rnd()%4 ? len : rnd()%len+1;
            else { size_t a = rnd()%len, b = rnd()%len, m = rnd()%16; if(a+m <= len && b+m <= len) memmove(p+a,p+b,m); }
        }
        unsigned char *exact = malloc(len); memcpy(exact,p,len); free(p);           /* reading past the end is seen */
        if(keep_in){ FILE *k = fopen(keep_in,"wb"); if(k){ fwrite(exact,1,len,k); fclose(k); } }
        most = rnd()%8 ? 64u<<20 : 40000+rnd()%60000; used = 0;
        lua_State *L = lua_newstate(grant,NULL);
        if(L){
            lua_atpanic(L,panic);
            size_t keep = most; most = 64u<<20; libs(L);
            lua_pushnil(L); lua_setglobal(L,"io"); lua_pushnil(L); lua_setglobal(L,"dofile"); lua_pushnil(L); lua_setglobal(L,"loadfile"); lua_pushcfunction(L,quiet); lua_setglobal(L,"print");
            lua_getglobal(L,"os"); lua_pushnil(L); lua_setfield(L,-2,"exit"); lua_pushnil(L); lua_setfield(L,-2,"execute"); lua_pushnil(L); lua_setfield(L,-2,"remove"); lua_pushnil(L); lua_setfield(L,-2,"rename"); lua_pop(L,1);
            luaL_dostring(L,"debug.setlocal = nil debug.sethook = nil debug.setmetatable = nil");         /* writes into the frame of a loop crash plain Lua as well */
            most = keep == 64u<<20 ? keep : used+keep/4;
            tries++;
            int rc = luaL_loadbuffer(L,(const char*)exact,len,"=x");
            if(!rc){
                loaded++;
                lua_sethook(L,stop,LUA_MASKCOUNT,20000);
                if(rnd()%4 == 0){                            /* what string.dump makes of it is one of our chunks */
                    lua_getglobal(L,"string"); lua_getfield(L,-1,"dump"); lua_remove(L,-2); lua_pushvalue(L,-2); lua_pushboolean(L,rnd()%2);
                    if(!lua_pcall(L,2,1,0)){ size_t m; const char *d = lua_tolstring(L,-1,&m); if(luaL_loadbuffer(L,d,m,"=y")){ if(!strstr(lua_tostring(L,-1),"memory")){ fprintf(stderr,"dump: %s\n",lua_tostring(L,-1)); abort(); } } else { dumped++; lua_replace(L,1); } }
                    lua_settop(L,1);
                }
                for(int i = 1; i <= 3; i++) lua_pushinteger(L,i);
                if(!lua_pcall(L,3,LUA_MULTRET,0)) ended++;
                lua_settop(L,0);
                lua_pushglobaltable(L);
                for(int i = 0; i < 3; i++){ lua_pushliteral(L,"f"); if(lua_rawget(L,1) == LUA_TFUNCTION) lua_pcall(L,0,0,0); lua_settop(L,1); }      /* functions the chunk left */
                lua_settop(L,0); lua_gc(L,LUA_GCCOLLECT);
            }
            lua_sethook(L,stop,LUA_MASKCOUNT,20000);
            lua_close(L);
            if(used){ fprintf(stderr,"%zu bytes left\n",used); abort(); }
        }
        free(exact);
    }
    printf("LUAC53 FUZZ OK: %ld chunks from %d, %ld accepted, %ld ran to the end, %ld dumped and loaded again\n",tries,nseeds,loaded,ended,dumped);
    return 0;
}
int main(int c, char **v){
    if(c >= 3 && !strcmp(v[1],"run")) return run(c-2,v+2);
    if(c >= 4 && !strcmp(v[1],"dump")) return dump(v+2,c > 4);
    if(c >= 4 && !strcmp(v[1],"turn")) return turn_file(v+2);
    if(c >= 5 && !strcmp(v[1],"fuzz")){ srand((unsigned)atoi(v[3])); return fuzz(atoi(v[2]),c-4,v+4); }
    fprintf(stderr,"see the top of tests/luac53.c\n"); return 2;
}
