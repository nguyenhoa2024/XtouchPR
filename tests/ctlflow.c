/* ctlflow.c — luồng điều khiển script không bị chặn/nuốt (review Codex R13):
 *  R13-01  stdin của script = /dev/null riêng: io.read()/io.lines()/io.stdin:read('a') KHÔNG chặn kể cả khi fd 0
 *          của tiến trình là ống mà đầu ghi vẫn mở; mở FIFO / /dev/stdin / /dev/fd/0 (ống) bị từ chối trước khi chặn.
 *  R13-02  os.exit/os.restart/Dừng không bị pcall/xpcall/coroutine/thread.start/task lồng nuốt; yêu cầu đầu tiên thắng.
 *  R13-04  setvbuf/seek trên luồng chuẩn của tiến trình bị từ chối; tệp script tự mở vẫn dùng được.
 * Mỗi lần chạy nằm trong thread riêng có hạn chờ: hồi quy (treo) -> FAIL thay vì kẹt CI.
 * Chỉ chứng minh logic engine trên Linux; hành vi trên iPhone CHƯA kiểm. */
#define _DEFAULT_SOURCE 1
#define _GNU_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <pthread.h>
#include <unistd.h>
#include <time.h>
#include <errno.h>
#include <stdatomic.h>
#include <sys/stat.h>
#ifdef __GLIBC__
#include <stdio_ext.h>
#endif
#include "Bridge.h"

static atomic_int g_stop, g_done, g_armed;
static pthread_mutex_t g_mu = PTHREAD_MUTEX_INITIALIZER;
static char rec[16384];

int  moc_host_should_stop(void){ return atomic_load(&g_stop); }
void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
void moc_hid_key(const char*n,int d){ (void)n;(void)d; }
int  moc_hid_available(void){ return 0; }
int  moc_hid_key_known(const char *n){ (void)n; return 0; }
void moc_host_log(const char*m){
    pthread_mutex_lock(&g_mu);
    strncat(rec, m, sizeof(rec)-strlen(rec)-1); strncat(rec, "\n", sizeof(rec)-strlen(rec)-1);
    pthread_mutex_unlock(&g_mu);
    if(!strcmp(m, "ARM")) atomic_store(&g_armed, 1);
}
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){ *w=10; *h=10; return 0; }
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

typedef struct { const char *code; char out[1024]; int rc; } Job;
static void *worker(void *a){
    Job *j = (Job*)a;
    j->rc = moc_auto_run(j->code, j->out, sizeof j->out);
    atomic_store(&g_done, 1);
    return NULL;
}
static double now_s(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }

/* Chạy script trong thread; stop_on_arm: bật Dừng khi script log 'ARM'. Hết hạn -> báo treo và thoát hẳn. */
static int run(const char *name, const char *code, int stop_on_arm, Job *j){
    rec[0] = 0; atomic_store(&g_done, 0); atomic_store(&g_stop, 0); atomic_store(&g_armed, 0);
    j->code = code; j->out[0] = 0; j->rc = -1;
    pthread_t th; pthread_create(&th, NULL, worker, j);
    double t0 = now_s();
    while(!atomic_load(&g_done)){
        if(stop_on_arm && atomic_load(&g_armed)) atomic_store(&g_stop, 1);
        if(now_s() - t0 > 10.0){ printf("FAIL %s: TREO (không kết thúc trong 10 s)\nCTLFLOW FAIL\n", name); fflush(stdout); _exit(1); }
        usleep(2000);
    }
    pthread_join(th, NULL);
    return j->rc;
}

static int fails = 0;
static void expect(int ok, const char *name, Job *j){
    if(!ok){ printf("FAIL %s rc=%d out=[%s] rec=[%s]\n", name, j->rc, j->out, rec); fails++; }
}

int main(void){
    Job j;
    /* ---------- R13-02: exit/restart không bị nuốt ---------- */
    run("pcall(os.exit)", "pcall(os.exit) sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && j.out[0] == 0 && !strstr(rec, "KHONG"), "pcall(os.exit) -> kết thúc, không chạy tiếp", &j);

    run("thread.start", "thread.start(function() os.exit() end) sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "thread.start(os.exit) -> kết thúc luồng chính", &j);

    run("coroutine.wrap", "local f = coroutine.wrap(function() pcall(os.exit) sys.log('KHONG1') end) f() sys.log('KHONG2')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "coroutine.wrap + pcall(os.exit)", &j);

    run("coroutine.resume", "local co = coroutine.create(function() os.exit() end) local ok = coroutine.resume(co) sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "coroutine.resume(os.exit)", &j);

    run("pcall spin", "pcall(os.exit) while true do pcall(function() while true do end end) end", 0, &j);
    expect(j.rc == 0, "pcall(os.exit) + vòng pcall vô hạn -> vẫn kết thúc", &j);

    run("xpcall handler", "xpcall(os.exit, function(e) sys.log('KHONG_H') return e end) sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "xpcall(os.exit, handler) -> handler không gọi được hàm, kết thúc", &j);

    run("close", "do local x <close> = setmetatable({}, {__close=function() sys.log('KHONG_C') end}) pcall(os.exit) end sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "__close sau pcall(os.exit)", &j);

    run("nested task", "thread.dispatch(function() thread.dispatch(function() pcall(os.exit) sys.log('KHONG1') end) end) "
        "sys.msleep(30) sys.msleep(30) sys.msleep(30) sys.log('KHONG2')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "task lồng pcall(os.exit)", &j);

    run("restart first", "pcall(os.restart) os.exit() sys.log('KHONG')", 0, &j);
    expect(j.rc == 3 && !strcmp(j.out, "restart") && !strstr(rec, "KHONG"), "restart trước exit -> rc 3 (yêu cầu đầu thắng)", &j);

    run("exit first", "pcall(os.exit) os.restart() sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "exit trước restart -> rc 0", &j);

    run("restart swallowed at end", "sys.log('A') pcall(os.restart)", 0, &j);
    expect(j.rc == 3 && strstr(rec, "A"), "pcall(os.restart) cuối script -> vẫn restart", &j);

    run("plain error", "error('loi that')", 0, &j);
    expect(j.rc == 1 && strstr(j.out, "loi that"), "lỗi thường không đổi", &j);

    run("pcall error", "local ok = pcall(error, 'x') sys.log('TIEP')", 0, &j);
    expect(j.rc == 0 && strstr(rec, "TIEP"), "pcall lỗi thường vẫn chạy tiếp", &j);

    run("next run clean", "sys.log('RUN2')", 0, &j);
    expect(j.rc == 0 && strstr(rec, "RUN2"), "lần chạy sau không mang cờ exit/restart cũ", &j);

    /* ---------- Dừng không bị nuốt (cùng cơ chế) ---------- */
    run("stop pcall spin", "sys.log('ARM') while true do pcall(function() while true do end end) end", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng"), "Dừng + vòng pcall vô hạn -> dừng", &j);

    run("stop coroutine spin", "sys.log('ARM') while true do local co = coroutine.create(function() while true do end end) coroutine.resume(co) end", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng"), "Dừng + vòng coroutine vô hạn -> dừng", &j);

    run("stop xpcall handler loop", "sys.log('ARM') xpcall(function() while true do end end, function(e) while true do end end) sys.log('KHONG')", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"), "Dừng + handler xpcall lặp vô hạn -> dừng", &j);

    run("stop close loop", "sys.log('ARM') do local x <close> = setmetatable({}, {__close=function() while true do end end}) while true do end end", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng"), "Dừng + __close lặp vô hạn -> dừng", &j);

    run("stop msleep pcall", "sys.log('ARM') while true do pcall(sys.msleep, 1000) end", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng"), "Dừng + pcall(sys.msleep) vòng -> dừng", &j);

    run("stop task loop", "sys.log('ARM') thread.dispatch(function() while true do pcall(function() while true do end end) end end) "
        "while true do pcall(sys.msleep, 50) end", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng"), "Dừng + task lặp pcall vô hạn -> dừng", &j);

    run("exit xpcall handler loop", "xpcall(os.exit, function(e) while true do end end) sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "os.exit + handler xpcall lặp vô hạn -> kết thúc", &j);

    /* ---------- R14-03: handler người dùng KHÔNG được gọi khi đang hủy; xpcall thường không đổi ---------- */
    run("xpcall handler skipped", "xpcall(os.exit, function(e) sys.log('KHONG_H') return e end) sys.log('KHONG')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "os.exit trong xpcall -> handler người dùng không chạy", &j);

    run("xpcall normal", "local ok, e = xpcall(error, function(m) return 'H:'..tostring(m) end, 'x') sys.log(tostring(ok)..'|'..e) "
        "local ok2, tb = xpcall(error, debug.traceback, 'boom') assert(not ok2 and tb:find('boom') and tb:find('traceback')) "
        "local ok3, a, b = xpcall(function(p, q) return p + q, 'z' end, debug.traceback, 2, 3) assert(ok3 and a == 5 and b == 'z') "
        "local okw, ew = pcall(coroutine.wrap(function() error({tag = 'giu'}) end)) assert(not okw and type(ew) == 'table' and ew.tag == 'giu', 'wrap giữ đối tượng lỗi') "
        "local co = coroutine.wrap(function() local okc, v = xpcall(function() return coroutine.yield(1) + 1 end, debug.traceback) return okc, v end) "
        "assert(co() == 1) local okc, v = co(41) assert(okc == true and v == 42, 'yield qua xpcall') "
        "assert(not pcall(xpcall, print)) sys.log('XP OK')", 0, &j);
    expect(j.rc == 0 && strstr(rec, "false|H:x") && strstr(rec, "XP OK"), "xpcall thường: handler, traceback, đối số, yield, thiếu handler", &j);

    run("stop nested xpcall", "sys.log('ARM') xpcall(function() xpcall(function() while true do end end, function(e) while true do end end) end, "
        "function(e) while true do end end) sys.log('KHONG')", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"), "Dừng + xpcall lồng, handler lặp -> dừng", &j);

    /* ---------- R14-04: coroutine trung gian (tạo TRƯỚC khi hủy) không chạy tiếp ---------- */
    run("three-level coroutines",
        "local outer = coroutine.create(function() "
        "  local mid = coroutine.create(function() "
        "    local inner = coroutine.create(function() os.exit() end) "
        "    coroutine.resume(inner) sys.log('KHONG_MID') end) "
        "  coroutine.resume(mid) sys.log('KHONG_OUTER') end) "
        "coroutine.resume(outer) sys.log('KHONG_MAIN')", 0, &j);
    expect(j.rc == 0 && !strstr(rec, "KHONG"), "3 tầng coroutine.resume + os.exit -> không tầng nào chạy tiếp", &j);

    run("three-level wrap",
        "local outer = coroutine.wrap(function() "
        "  local mid = coroutine.wrap(function() "
        "    local inner = coroutine.wrap(function() os.restart() end) "
        "    pcall(inner) sys.log('KHONG_MID') end) "
        "  pcall(mid) sys.log('KHONG_OUTER') end) "
        "pcall(outer) sys.log('KHONG_MAIN')", 0, &j);
    expect(j.rc == 3 && !strstr(rec, "KHONG"), "3 tầng coroutine.wrap + pcall + os.restart -> rc 3, không chạy tiếp", &j);

    run("coroutine normal", "local gen = coroutine.wrap(function() for i = 1, 3 do coroutine.yield(i) end end) "
        "local s = gen() + gen() + gen() local co = coroutine.create(function(a) local b = coroutine.yield(a + 1) return b * 2 end) "
        "local _, x = coroutine.resume(co, 1) local _, y = coroutine.resume(co, 5) sys.log('CO:'..s..':'..x..':'..y)", 0, &j);
    expect(j.rc == 0 && strstr(rec, "CO:6:2:10"), "coroutine.resume/wrap thường không đổi", &j);

    /* R15-02: kiểm hủy nằm trong lcorolib.c — lỗi thường của hàm wrap giữ tiền tố vị trí LỜI GỌI như Lua gốc
       (2 tiền tố "<chunk>:<dòng>: "), lỗi đối số của coroutine.resume vẫn mang tên hàm. */
    run("wrap error position", "local f = coroutine.wrap(function() error('x') end) "
        "local ok, e = pcall(function() f() end) local _, n = e:gsub(':%d+: ', '') sys.log('WN:'..n..':'..e)", 0, &j);
    expect(j.rc == 0 && strstr(rec, "WN:2:"), "lỗi coroutine.wrap có tiền tố vị trí lời gọi (như gốc)", &j);
    run("resume arg error", "local ok, e = pcall(coroutine.resume, 42) sys.log('RA:'..tostring(e))", 0, &j);
    expect(j.rc == 0 && strstr(rec, "RA:bad argument #1 to 'coroutine.resume'"), "lỗi đối số coroutine.resume giữ tên hàm", &j);

    /* R16-01: Dừng phát hiện ngay sau khi coroutine trả NHIỀU giá trị (auxresume chỉ chừa nres+1 ô stack). Thân
       coroutine là hàm C table.unpack (250 giá trị): không có lệnh Lua nào giữa các điểm kiểm sau resume, còn hook đếm
       chỉ chạy mỗi 2000 lệnh — Dừng gần như luôn bị bắt ở điểm kiểm sau resume. Bản build LUA_USE_APICHECK của test
       (run-automation) biến tràn stack thành assert; chạy 5 lần. Bỏ vá -> assert "stack overflow" (đã kiểm). */
    for(int k = 0; k < 5; k++){
        run("stop after big resume",
            "local t = {} for i = 1, 250 do t[i] = i end sys.log('ARM') "
            "while true do local co = coroutine.create(table.unpack) coroutine.resume(co, t) "
            "local f = coroutine.wrap(table.unpack) f(t) end", 1, &j);
        expect(j.rc == 1 && strstr(j.out, "Đã dừng"), "Dừng ngay sau coroutine trả 250 giá trị -> dừng, không tràn stack API", &j);
    }

    /* Kiểm áp lực: Dừng khi GC chạy liên tục (pause 0, bước nhỏ nhất) và finalizer lặp vô hạn -> vẫn dừng.
       LƯU Ý (trung thực): test này KHÔNG tái hiện được khe hẹp R14-02 còn lại (bước GC chạy đúng lúc stop_error dựng
       thông báo khi hook đang tắt) — bỏ phần chặn GC trong stop_error thì test vẫn qua; phần đó xác lập bằng lập luận mã. */
    run("stop gc during stop message",
        "collectgarbage('incremental', 0, 100, 0) armed = false "
        "local mt = {__gc = function() if armed then while true do end end end} "
        "for i = 1, 200 do setmetatable({}, mt) end sys.log('ARM') armed = true "
        "while true do setmetatable({}, mt) end", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng"), "Dừng khi GC liên tục gọi finalizer lặp -> dừng (không treo)", &j);

    /* ---------- R14-02: finalizer __gc viết bằng Lua cắt được ---------- */
    /* 'ARM' log TRONG finalizer: Dừng chỉ bật khi đã kẹt trong __gc (không có vá -> treo, watchdog báo FAIL). */
    run("stop gc loop", "setmetatable({}, {__gc=function() sys.log('ARM') while true do end end}) collectgarbage() collectgarbage() sys.log('KHONG')", 1, &j);
    expect(j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"), "Dừng + __gc lặp vô hạn khi collectgarbage -> dừng", &j);

    run("exit gc at close", "local t = setmetatable({}, {__gc=function() while true do end end}) os.exit()", 0, &j);
    expect(j.rc == 0, "os.exit + __gc lặp vô hạn lúc đóng -> kết thúc", &j);

    run("restart gc at close", "local t = setmetatable({}, {__gc=function() while true do end end}) os.restart()", 0, &j);
    expect(j.rc == 3, "os.restart + __gc lặp vô hạn lúc đóng -> rc 3", &j);

    run("stop gc at close", "local t = setmetatable({}, {__gc=function() sys.log('ARM') while true do end end}) sys.log('END')", 1, &j);
    expect(j.rc == 0 && strstr(rec, "END") && strstr(rec, "ARM"), "Dừng khi lua_close kẹt trong __gc -> kết thúc (script đã xong: rc 0)", &j);

    run("gc normal", "local n = 0 do setmetatable({}, {__gc=function() n = n + 1 end}) end collectgarbage() collectgarbage() sys.log('GC:'..n)", 0, &j);
    expect(j.rc == 0 && strstr(rec, "GC:1"), "__gc thường vẫn chạy", &j);

    /* ---------- R13-01: stdin không chặn ---------- */
    int pfd[2];
    if(pipe(pfd) != 0){ perror("pipe"); return 1; }
    int saved0 = dup(0);
    dup2(pfd[0], 0);                    /* fd 0 = ống, đầu ghi pfd[1] VẪN MỞ -> read thật sẽ chặn mãi */
    char dir[] = "/tmp/mocctlXXXXXX";
    if(!mkdtemp(dir)){ perror("mkdtemp"); return 1; }
    char fifo[256], reg[256];
    snprintf(fifo, sizeof fifo, "%s/ff", dir); snprintf(reg, sizeof reg, "%s/r.txt", dir);
    if(mkfifo(fifo, 0600) != 0){ perror("mkfifo"); return 1; }
    setenv("MOC_FIFO", fifo, 1); setenv("MOC_REG", reg, 1); setenv("MOC_DIR", dir, 1);

    run("stdin read", "local v = io.read() sys.log('R1:'..tostring(v)) "
        "local a = io.stdin:read('a') sys.log('R2:['..tostring(a)..']') "
        "local n = 0 for l in io.lines() do n = n + 1 end sys.log('R3:'..n) "
        "assert(io.input() == io.stdin) sys.log('R4')", 0, &j);
    expect(j.rc == 0 && strstr(rec, "R1:nil") && strstr(rec, "R2:[]") && strstr(rec, "R3:0") && strstr(rec, "R4"),
           "io.read/io.stdin/io.lines() đọc /dev/null -> EOF ngay", &j);

    run("special open", "local fifo = os.getenv('MOC_FIFO') "
        "local f, e = io.open(fifo, 'r') assert(f == nil and type(e) == 'string' and e:find(fifo, 1, true), 'fifo r') "
        "local f2, e2 = io.open(fifo, 'w') assert(f2 == nil, 'fifo w') "
        "assert(io.open('/dev/stdin') == nil, '/dev/stdin') "
        "assert(io.open('/dev/fd/0') == nil, '/dev/fd/0') "
        "assert(not pcall(io.lines, fifo), 'lines fifo') "
        "assert(not pcall(io.input, '/dev/stdin'), 'input stdin') "
        "assert(not pcall(io.output, fifo), 'output fifo') "
        "local r, why = file.read(fifo) assert(r == nil and why:find('đặc biệt'), 'file.read fifo') "
        "assert(file.write(fifo, 'x') == false, 'file.write fifo') "
        "assert(file.append(fifo, 'x') == false, 'file.append fifo') "
        "local cok, cerr = file.copy(fifo, os.getenv('MOC_REG')..'.cp') assert(not cok, 'file.copy fifo') "
        "local z = io.open('/dev/null', 'r') assert(z and z:read('a') == '') z:close() "
        "local u = io.open('/dev/urandom', 'rb') assert(u and #u:read(4) == 4) u:close() "
        "assert(io.open('/dev/zero') == nil, '/dev/zero bị loại (đọc a/l không bao giờ kết thúc)') "
        "local lf, le = loadfile() assert(lf == nil and le:find('stdin'), 'loadfile() không đọc stdin') "
        "assert(not pcall(dofile), 'dofile() không đọc stdin') "
        "assert(loadfile(fifo) == nil, 'loadfile(fifo)') assert(not pcall(dofile, fifo), 'dofile(fifo)') "
        "assert(loadfile('/dev/stdin') == nil, 'loadfile(/dev/stdin)') "
        "local g0 = assert(io.open(os.getenv('MOC_REG'), 'w')) g0:write('#!/shebang\\nreturn 7 + 1') g0:close() "
        "assert(loadfile(os.getenv('MOC_REG'))() == 8 and dofile(os.getenv('MOC_REG')) == 8, 'loadfile tệp thường + shebang') "
        "local d0 = io.open(os.getenv('MOC_DIR'), 'r') assert(d0, 'mở thư mục vẫn được như fopen') d0:close() "
        "local g = assert(io.open(os.getenv('MOC_REG'), 'w')) g:write('hi') g:close() "
        "assert(io.open(os.getenv('MOC_REG')):read('a') == 'hi') "
        "for l in io.lines(os.getenv('MOC_REG')) do sys.log('L:'..l) end "
        "sys.log('SPECIAL OK')", 0, &j);
    expect(j.rc == 0 && strstr(rec, "SPECIAL OK") && strstr(rec, "L:hi"), "FIFO/thiết bị bị từ chối, tệp thường + /dev/null/urandom vẫn dùng", &j);

    run("stdin closed", "io.stdin:close() local ok, e = pcall(io.read) assert(not ok) sys.log('CLOSED OK')", 0, &j);
    expect(j.rc == 0 && strstr(rec, "CLOSED OK"), "đóng stdin của script -> io.read báo lỗi, không chặn", &j);

    dup2(saved0, 0); close(saved0); close(pfd[0]); close(pfd[1]);

    /* ---------- R13-04: setvbuf/seek luồng chuẩn ---------- */
#ifdef __GLIBC__
    size_t bs0 = __fbufsize(stdout); int lb0 = __flbf(stdout);
#endif
    run("setvbuf std", "local r, e = io.stdout:setvbuf('no') assert(r == nil and e:find('luồng chuẩn'), 'stdout') "
        "assert(io.stderr:setvbuf('full', 65536) == nil, 'stderr') "
        "assert(io.output():setvbuf('line') == nil, 'output()') "
        "assert(io.stdout:seek('set', 0) == nil, 'seek stdout') "
        "local f = assert(io.open(os.getenv('MOC_REG'), 'w')) assert(f:setvbuf('no') == true) "
        "assert(f:seek('set', 0) == 0) f:write('x') f:close() "
        "local ok = pcall(f.setvbuf, f, 'no') assert(not ok, 'tệp đã đóng phải báo lỗi') "
        "assert(io.stdin:setvbuf('no') == true, 'stdin của script là tệp riêng') "
        "sys.log('VBUF OK')", 0, &j);
    expect(j.rc == 0 && strstr(rec, "VBUF OK"), "setvbuf/seek luồng chuẩn bị từ chối", &j);
#ifdef __GLIBC__
    if(__fbufsize(stdout) != bs0 || __flbf(stdout) != lb0){ printf("FAIL bộ đệm stdout của tiến trình bị đổi\n"); fails++; }
#endif

    unlink(fifo); unlink(reg); { char cp[300]; snprintf(cp, sizeof cp, "%s.cp", reg); unlink(cp); } rmdir(dir);
    printf(fails ? "CTLFLOW FAIL (%d)\n" : "CTLFLOW OK\n", fails);
    return fails ? 1 : 0;
}
