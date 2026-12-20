/* gcbench.c — Benchmark GC Lua 5.4 (Incremental vs Generational vs tuned) cho profile iPhone.
   Mục đích §6: CHỌN cấu hình GC bằng SỐ ĐO thật, không phỏng đoán.
   Đo: wall-clock (CLOCK_MONOTONIC) + ĐỈNH bộ nhớ (allocator tự đếm peak).
   Workload mô phỏng automation: rác ngắn hạn (bảng/chuỗi mỗi "khung") + cache giữ lại + coroutine.
   LƯU Ý: đo trên Linux (x86) -> so sánh TƯƠNG ĐỐI giữa các mode; xác nhận tuyệt đối trên iPhone để sau.
   Chỉ link Lua (không cần engine) để cô lập hành vi GC. */
#define _POSIX_C_SOURCE 199309L
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

typedef struct { size_t used, peak, cap; } Mem;
static void *bench_alloc(void *ud, void *p, size_t osize, size_t nsize){
    Mem *m = ud;
    if(!p) osize = 0;
    if(nsize == 0){ free(p); m->used -= osize; return NULL; }
    if(nsize > osize && (nsize - osize) > (m->cap - m->used)) return NULL;
    void *q = realloc(p, nsize);
    if(q){ m->used = m->used - osize + nsize; if(m->used > m->peak) m->peak = m->used; }
    return q;
}

static const char *WORKLOAD =
    "local N = ...\n"
    "local cache = {}\n"
    "for i=1,N do\n"
    "  local t = {}\n"
    "  for j=1,20 do t[j] = {x=i+j, y=i*j, s=tostring(i*j)} end\n"   /* rác ngắn hạn */
    "  local parts = {}\n"
    "  for j=1,20 do parts[j] = t[j].s end\n"
    "  local s = table.concat(parts, ',')\n"
    "  if i % 200 == 0 then cache[#cache+1] = s end\n"              /* giữ lại 1 phần -> sống lâu */
    "  local co = coroutine.wrap(function() for k=1,8 do coroutine.yield(k*k) end end)\n"
    "  local acc=0 for v in co do acc=acc+v end\n"
    "  if #cache > 500 then table.remove(cache, 1) end\n"           /* cache có giới hạn */
    "end\n"
    "return #cache\n";

typedef enum { MODE_INC_DEF, MODE_GEN_DEF, MODE_INC_TUNED, MODE_GEN_TUNED } Mode;

static double run_once(Mode mode, int N, size_t *peak_out){
    Mem mem = {0, 0, (size_t)256*1024*1024};
    lua_State *L = lua_newstate(bench_alloc, &mem);
    if(!L){ *peak_out = 0; return -1; }
    /* mở thủ công đúng các lib engine dùng (engine không link linit.c/luaL_openlibs) */
    luaL_requiref(L,"_G",luaopen_base,1);            lua_pop(L,1);
    luaL_requiref(L,"string",luaopen_string,1);      lua_pop(L,1);
    luaL_requiref(L,"table",luaopen_table,1);        lua_pop(L,1);
    luaL_requiref(L,"math",luaopen_math,1);          lua_pop(L,1);
    luaL_requiref(L,"coroutine",luaopen_coroutine,1);lua_pop(L,1);
    switch(mode){
        case MODE_INC_DEF:   lua_gc(L, LUA_GCINC, 0, 0, 0); break;              /* mặc định: pause200/stepmul100 */
        case MODE_GEN_DEF:   lua_gc(L, LUA_GCGEN, 0, 0); break;                 /* mặc định: minor20/major100 */
        case MODE_INC_TUNED: lua_gc(L, LUA_GCINC, 110, 200, 13); break;        /* chủ động hơn: pause thấp, step cao */
        case MODE_GEN_TUNED: lua_gc(L, LUA_GCGEN, 40, 160); break;             /* minor thưa hơn chút, major cao */
    }
    if(luaL_loadstring(L, WORKLOAD) != LUA_OK){ fprintf(stderr,"load err: %s\n", lua_tostring(L,-1)); lua_close(L); *peak_out=0; return -1; }
    struct timespec t0, t1;
    clock_gettime(CLOCK_MONOTONIC, &t0);
    lua_pushinteger(L, N);
    if(lua_pcall(L, 1, 1, 0) != LUA_OK){ fprintf(stderr, "lua err: %s\n", lua_tostring(L,-1)); lua_close(L); *peak_out=0; return -1; }
    clock_gettime(CLOCK_MONOTONIC, &t1);
    lua_pop(L, 1);
    *peak_out = mem.peak;
    lua_close(L);
    return (t1.tv_sec - t0.tv_sec)*1000.0 + (t1.tv_nsec - t0.tv_nsec)/1e6;  /* ms */
}

int main(int argc, char **argv){
    int N = (argc > 1) ? atoi(argv[1]) : 40000;
    int REP = (argc > 2) ? atoi(argv[2]) : 5;
    const char *names[] = {"INC default (pause200,mul100)", "GEN default (minor20,major100)",
                           "INC tuned (pause110,mul200)",   "GEN tuned (minor40,major160)"};
    printf("GC BENCH Lua 5.4.7 — N=%d khung, %d lần/mode (lấy trung vị). Linux x86, so sánh TƯƠNG ĐỐI.\n", N, REP);
    printf("%-34s | %10s | %12s\n", "mode", "median ms", "peak KiB");
    printf("-------------------------------------------------------------------\n");
    double best_ms = 1e18; const char *best = "?";
    for(int mode=0; mode<4; mode++){
        double times[64]; size_t peak=0, peakmax=0;
        for(int r=0; r<REP; r++){ times[r] = run_once((Mode)mode, N, &peak); if(peak>peakmax) peakmax=peak; }
        /* trung vị đơn giản */
        for(int a=0;a<REP;a++) for(int b=a+1;b<REP;b++) if(times[b]<times[a]){ double tmp=times[a]; times[a]=times[b]; times[b]=tmp; }
        double med = times[REP/2];
        printf("%-34s | %10.1f | %12zu\n", names[mode], med, peakmax/1024);
        if(med < best_ms){ best_ms = med; best = names[mode]; }
    }
    printf("-------------------------------------------------------------------\n");
    printf("NHANH NHẤT: %s (%.1f ms)\n", best, best_ms);
    printf("GCBENCH OK\n");
    return 0;
}
