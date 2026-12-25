/* luadebug.c — phiên gỡ lỗi từ xa (FA25, /api/script/<p>/debug): LuaPanda 3.3.1 (nhúng, Lua/luapanda) + LuaSocket 3.1.0
 * (third_party/luasocket, chờ theo lát + Dừng) + debug mở rộng CHỈ trong phiên gỡ lỗi (iOS/AutoBridge.c dbg_*), qua bộ
 * chuyển đổi LuaPanda GIẢ (máy chủ TCP trong cùng tiến trình, 127.0.0.1) nói đúng giao thức JSON "…|*|\n" của LuaPanda.
 *  D1 điểm dừng: initSuccess -> setBreakPoint -> stopOnBreakpoint (ngăn xếp đúng tệp/dòng) -> getVariable (biến cục bộ đúng
 *     giá trị) -> setVariable (script thấy giá trị mới) -> continue -> script chạy hết (rc 0, tệp kết quả đúng).
 *  D2 Dừng khi đang đứng ở điểm dừng (LuaPanda chặn trong receive 24 h) -> trả trong < 2 s, "Đã dừng".
 *  D3 không có trình gỡ lỗi (cổng đóng) -> script vẫn chạy hết, không treo.
 *  D4 Dừng khi LuaPanda đang chờ initSuccess (bên kia nhận kết nối nhưng im lặng) -> trả nhanh.
 *  D5 hook nối chuỗi: đếm 10000 gọi hook người dùng theo bội 2000; sethook() gỡ; hook dòng + vòng vô hạn -> Dừng vẫn dừng;
 *     hook theo TỪNG luồng (sethook(co, …) không đếm dòng của luồng chính).
 *  D6 hộp đen nội bộ: không hàm ẩn nào của engine lộ qua getupvalue; setupvalue/setlocal nội bộ lỗi; hàm/khung người dùng OK.
 *  D7 phiên thường KHÔNG có debug mở rộng / LuaPanda, socket.core chỉ khi bật công tắc trong Cài đặt; require('string'|'math'|…) trả thư viện chuẩn (như Lua 5.4).
 *  D8 socket.sleep(30), tcp receive(60 s), socket.select(60 s) + Dừng -> trả < 2 s.
 *  D9 thông số sai (host rỗng, cổng 0/70000) -> lỗi rõ, không chạy.
 *  D10 (R33-01) hàm hook người dùng lặp vô hạn (hook đếm / hook dòng) -> Tạm dừng + Dừng vẫn có hiệu lực BÊN TRONG hàm hook.
 *  D11 (R33-02) gọi debug.sethook liên tục (bộ đếm lệnh bị đặt lại) -> Tạm dừng vẫn được hỏi, Dừng vẫn dừng.
 *  D12 (R33-03) hạn chờ LuaSocket: chỉ khối 0,3 s / khối 0,3 s + tổng 5 s / chỉ tổng 0,4 s / select 0,3 s / sleep 0,25 s.
 *  D13 (R33-04) luồng vào liên tục (receive('*a') không bao giờ phải chờ) + Dừng -> dừng ngay, không đọc thêm hàng trăm MB.
 *  D14 (R33-05) lần chạy chồng lấn (moc_auto_run/_debug khi engine đang chạy) -> TỪ CHỐI rõ; xong lại chạy được.
 *  D16 (R34-05/06) hạn chờ cực lớn (1e300, math.huge, tổng 1e300) + Dừng -> trả < 2 s (không ép kiểu tràn thành chờ vô hạn);
 *      hạn 0,1–20 ms (poll khối/tổng, select) -> chờ ĐỦ rồi mới timeout, đo bằng cùng đồng hồ đơn điệu (R35-07).
 *  D15 (R33-04, tất định) lớp I/O LuaSocket: dữ liệu/chỗ trống SẴN (không phải chờ) + Dừng -> send/sendto/recv/recvfrom/write/read
 *      trả IO_CLOSED, không chuyển byte nào; bỏ Dừng -> chuyển bình thường (đối chứng).
 * D8 chỉ bấm Dừng khi LuaSocket ĐÃ vào chờ (moc_luasocket_waiting > 0, R33-10) và kiểm bộ đếm chờ về 0 sau đó.
 * Chỉ chứng minh logic engine + giao thức trên Linux; kết nối thật iPhone -> VS Code (Wi-Fi, quyền Mạng cục bộ) CHƯA kiểm. */
#define _DEFAULT_SOURCE 1
#define _GNU_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <pthread.h>
#include <unistd.h>
#include <time.h>
#include <errno.h>
#include <poll.h>
#include <stdatomic.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include "Bridge.h"
#include <fcntl.h>
#include "../third_party/luasocket/src/socket.h"          /* D15: gọi thẳng lớp I/O LuaSocket */
#include "../third_party/luasocket/src/moc_luasocket.h"

static atomic_int g_stop, g_done, g_armed, g_pause, g_pause_polls;
static atomic_long g_wbytes, g_wbytes_at_stop;
static pthread_mutex_t g_mu = PTHREAD_MUTEX_INITIALIZER;
static char rec[65536];

int  moc_host_should_stop(void){ return atomic_load(&g_stop); }
int  moc_host_should_pause(void){ int p = atomic_load(&g_pause); if(p) atomic_fetch_add(&g_pause_polls, 1); return p; }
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

static double now_s(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static int fails = 0;
#define CHECK(c, ...) do{ if(!(c)){ printf("FAIL " __VA_ARGS__); printf("\n"); fails++; } }while(0)

/* ---------------- bộ chuyển đổi LuaPanda giả ---------------- */
enum { AD_FULL = 1, AD_HOLD = 2, AD_SILENT = 4 };
typedef struct {
    int lfd, port, mode;
    const char *bk_path; int bk_line;
    atomic_int accepted, inited, hit, done;
    char hit_msg[16384], var_msg[16384], set_msg[4096], err[256];
    char buf[65536]; size_t blen;
} Adapter;

static int listen_any(int *port){
    int fd = socket(AF_INET, SOCK_STREAM, 0); if(fd < 0) return -1;
    int one = 1; setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
    struct sockaddr_in a; memset(&a, 0, sizeof a); a.sin_family = AF_INET; a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if(bind(fd, (struct sockaddr*)&a, sizeof a) || listen(fd, 4)){ close(fd); return -1; }
    socklen_t sl = sizeof a; getsockname(fd, (struct sockaddr*)&a, &sl); *port = ntohs(a.sin_port);
    return fd;
}
static void ad_send(int fd, const char *json){
    char m[4096]; int n = snprintf(m, sizeof m, "%s|*|\n", json);
    (void)!send(fd, m, (size_t)n, MSG_NOSIGNAL);
}
/* Lấy 1 thông điệp (bỏ "|*|\n"); 0 = hết hạn/đóng. */
static int ad_recv(Adapter *a, int fd, char *out, size_t cap, double tmo){
    double t0 = now_s();
    for(;;){
        char *e = memmem(a->buf, a->blen, "|*|\n", 4);
        if(e){
            size_t n = (size_t)(e - a->buf), k = n < cap - 1 ? n : cap - 1;
            memcpy(out, a->buf, k); out[k] = 0;
            memmove(a->buf, e + 4, a->blen - n - 4); a->blen -= n + 4;
            return 1;
        }
        double left = tmo - (now_s() - t0); if(left <= 0) return 0;
        struct pollfd p = { fd, POLLIN, 0 };
        if(poll(&p, 1, (int)(left * 1000) + 1) <= 0) return 0;
        if(a->blen >= sizeof a->buf) return 0;
        ssize_t r = recv(fd, a->buf + a->blen, sizeof a->buf - a->blen, 0);
        if(r <= 0) return 0;
        a->blen += (size_t)r;
    }
}
/* Chờ thông điệp có "cmd":"<cmd>" (bỏ qua output/refreshLuaMemory …). */
static int ad_wait(Adapter *a, int fd, const char *cmd, char *out, size_t cap){
    char pat[64]; snprintf(pat, sizeof pat, "\"cmd\":\"%s\"", cmd);
    char m[16384];
    for(int i = 0; i < 400; i++){
        if(!ad_recv(a, fd, m, sizeof m, 8.0)){ snprintf(a->err, sizeof a->err, "không nhận được %s", cmd); return 0; }
        if(strstr(m, pat)){ if(out){ snprintf(out, cap, "%s", m); } return 1; }
    }
    snprintf(a->err, sizeof a->err, "quá nhiều thông điệp trước %s", cmd); return 0;
}
static void *adapter_main(void *arg){
    Adapter *a = (Adapter*)arg;
    struct pollfd lp = { a->lfd, POLLIN, 0 };
    if(poll(&lp, 1, 15000) <= 0){ snprintf(a->err, sizeof a->err, "không có kết nối tới trong 15 s"); atomic_store(&a->done, 1); return NULL; }
    int fd = accept(a->lfd, NULL, NULL);
    if(fd < 0){ snprintf(a->err, sizeof a->err, "accept lỗi"); atomic_store(&a->done, 1); return NULL; }
    atomic_store(&a->accepted, 1);
    if(a->mode == AD_SILENT){
        char m[256]; while(ad_recv(a, fd, m, sizeof m, 30.0)){}      /* im lặng tới khi bên kia đóng */
        close(fd); atomic_store(&a->done, 1); return NULL;
    }
    ad_send(fd, "{\"cmd\":\"initSuccess\",\"callbackId\":\"1\",\"info\":{\"luaFileExtension\":\"lua\",\"TempFilePath\":\"/tmp/\","
                "\"cwd\":\"/tmp\",\"logLevel\":\"1\",\"autoPathMode\":\"true\",\"pathCaseSensitivity\":\"true\",\"stopOnEntry\":\"false\","
                "\"OSType\":\"Linux\",\"clibPath\":\"\",\"useCHook\":\"false\",\"adapterVersion\":\"3.2.0\",\"isNeedB64EncodeStr\":\"false\","
                "\"distinguishSameNameFile\":\"false\",\"truncatedOPath\":\"\"}}");
    if(!ad_wait(a, fd, "initSuccess", NULL, 0)) goto out;
    atomic_store(&a->inited, 1);
    char j[2048];
    snprintf(j, sizeof j, "{\"cmd\":\"setBreakPoint\",\"callbackId\":\"2\",\"info\":{\"path\":\"%s\",\"bks\":[{\"line\":%d,\"type\":\"2\"}]}}",
             a->bk_path, a->bk_line);
    ad_send(fd, j);
    if(!ad_wait(a, fd, "setBreakPoint", NULL, 0)) goto out;
    if(!ad_wait(a, fd, "stopOnBreakpoint", a->hit_msg, sizeof a->hit_msg)) goto out;
    atomic_store(&a->hit, 1);
    if(a->mode == AD_HOLD){ char m[256]; while(ad_recv(a, fd, m, sizeof m, 30.0)){} goto out; }   /* đứng ở điểm dừng */
    ad_send(fd, "{\"cmd\":\"getVariable\",\"callbackId\":\"3\",\"info\":{\"varRef\":\"10000\",\"stackId\":\"2\"}}");
    if(!ad_wait(a, fd, "getVariable", a->var_msg, sizeof a->var_msg)) goto out;
    ad_send(fd, "{\"cmd\":\"setVariable\",\"callbackId\":\"4\",\"info\":{\"varRef\":\"10000\",\"stackId\":\"2\",\"varName\":\"x\",\"newValue\":\"100\"}}");
    if(!ad_wait(a, fd, "setVariable", a->set_msg, sizeof a->set_msg)) goto out;
    ad_send(fd, "{\"cmd\":\"continue\",\"callbackId\":\"5\",\"info\":{\"isFakeHit\":\"false\"}}");
    if(!ad_wait(a, fd, "continue", NULL, 0)) goto out;
    { char m[256]; while(ad_recv(a, fd, m, sizeof m, 10.0)){} }       /* chạy tiếp tới khi script kết thúc (đóng socket) */
out:
    close(fd); atomic_store(&a->done, 1);
    return NULL;
}

/* ---------------- chạy engine trong thread, có hạn chờ ---------------- */
typedef struct { const char *code, *chunk, *host; int port, debug; char out[2048]; int rc; } Job;
static void *worker(void *p){
    Job *j = (Job*)p;
    j->rc = j->debug ? moc_auto_run_debug(j->code, NULL, 0, j->chunk, j->host, j->port, j->out, sizeof j->out)
                     : moc_auto_run_ex(j->code, NULL, 0, j->out, sizeof j->out);
    atomic_store(&g_done, 1);
    return NULL;
}
/* stop_when: 0 = không; 1 = khi script log ARM; 2 = khi *flag != 0; 3 = khi ARM, LuaSocket đang chờ VÀ đã xong >= 1 lát
   chờ sau ARM (R33-10/R34-10: Dừng rơi GIỮA các lát của lần chờ đang chạy, không phải lần kiểm đầu tiên);
   4 = khi ARM: bật Tạm dừng, đợi 400 ms (đếm số lần engine hỏi), rồi Dừng. Trả thời gian từ lúc Dừng tới khi xong. */
static int g_polls_in_pause = -1;
static double run(const char *name, Job *j, int stop_when, atomic_int *flag, double limit){
    rec[0] = 0; atomic_store(&g_done, 0); atomic_store(&g_stop, 0); atomic_store(&g_armed, 0);
    atomic_store(&g_pause, 0); atomic_store(&g_pause_polls, 0); g_polls_in_pause = -1;
    j->out[0] = 0; j->rc = -1;
    pthread_t th; pthread_create(&th, NULL, worker, j);
    double t0 = now_s(), ts = -1;
    int slices_at_arm = -1;        /* R34-10: số lát chờ LuaSocket lúc thấy ARM — Dừng chỉ sau khi một lát chờ THẬT xong */
    while(!atomic_load(&g_done)){
        if(slices_at_arm < 0 && atomic_load(&g_armed)) slices_at_arm = __atomic_load_n(&moc_luasocket_slices, __ATOMIC_SEQ_CST);
        int go = (stop_when == 1 && atomic_load(&g_armed)) || (stop_when == 2 && flag && atomic_load(flag))
              || (stop_when == 3 && slices_at_arm >= 0 && __atomic_load_n(&moc_luasocket_waiting, __ATOMIC_SEQ_CST) > 0
                  && __atomic_load_n(&moc_luasocket_slices, __ATOMIC_SEQ_CST) > slices_at_arm)
              || (stop_when == 4 && atomic_load(&g_armed));
        if(ts < 0 && go){
            if(stop_when == 1 || stop_when == 2) usleep(150000);   /* để script/LuaPanda kịp vào chỗ chặn */
            if(stop_when == 4){
                atomic_store(&g_pause, 1); usleep(400000);
                g_polls_in_pause = atomic_load(&g_pause_polls);
            }
            atomic_store(&g_wbytes_at_stop, atomic_load(&g_wbytes));
            atomic_store(&g_stop, 1); ts = now_s();
        }
        if(now_s() - t0 > limit){ printf("FAIL %s: TREO (không kết thúc trong %.0f s) rec=[%s]\nLUADEBUG FAIL\n", name, limit, rec); fflush(stdout); _exit(1); }
        usleep(2000);
    }
    pthread_join(th, NULL);
    if(getenv("LUADEBUG_TRACE")) printf("[%s] rc=%d out=[%s] %.2f s\n", name, j->rc, j->out, now_s() - t0);
    return ts < 0 ? -1 : now_s() - ts;
}
static int closed_port(void){ int p = 0; int fd = listen_any(&p); close(fd); return p; }
/* D13: máy khách C kết nối tới cổng script in ra ("PORT=n") rồi gửi liên tục (không xuống dòng, không đóng). */
static atomic_int g_wflag, g_wquit;
static void *writer_main(void *arg){
    (void)arg;
    int port = 0;
    for(int i = 0; i < 5000 && !port && !atomic_load(&g_wquit); i++){
        pthread_mutex_lock(&g_mu); const char *p = strstr(rec, "PORT="); if(p) port = atoi(p + 5); pthread_mutex_unlock(&g_mu);
        if(!port) usleep(2000);
    }
    if(!port) return NULL;
    int fd = socket(AF_INET, SOCK_STREAM, 0); if(fd < 0) return NULL;
    struct sockaddr_in a; memset(&a, 0, sizeof a); a.sin_family = AF_INET; a.sin_addr.s_addr = htonl(INADDR_LOOPBACK); a.sin_port = htons((uint16_t)port);
    if(connect(fd, (struct sockaddr*)&a, sizeof a)){ close(fd); return NULL; }
    static char blk[65536]; memset(blk, 'x', sizeof blk);
    while(!atomic_load(&g_wquit)){
        struct pollfd pf = { fd, POLLOUT, 0 };
        if(poll(&pf, 1, 50) <= 0) continue;
        ssize_t w = send(fd, blk, sizeof blk, MSG_NOSIGNAL | MSG_DONTWAIT);
        if(w < 0){ if(errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR) continue; break; }
        if(atomic_fetch_add(&g_wbytes, (long)w) + w > 4L * 1024 * 1024) atomic_store(&g_wflag, 1);
    }
    close(fd);
    return NULL;
}
static char *slurp(const char *path){
    FILE *f = fopen(path, "rb"); if(!f) return NULL;
    static char b[4096]; size_t n = fread(b, 1, sizeof b - 1, f); fclose(f); b[n] = 0; return b;
}
/* Tìm object JSON chứa "name":"<n>" và trả 1 nếu object đó có "value":"<v>". */
static int var_has(const char *msg, const char *n, const char *v){
    char pn[64], pv[64]; snprintf(pn, sizeof pn, "\"name\":\"%s\"", n); snprintf(pv, sizeof pv, "\"value\":\"%s\"", v);
    const char *p = strstr(msg, pn); if(!p) return 0;
    const char *s = p; while(s > msg && *s != '{') s--;
    const char *e = strchr(p, '}'); if(!e) return 0;
    const char *q = strstr(s, pv);
    return q && q < e;
}

int main(void){
    setvbuf(stdout, NULL, _IONBF, 0);
    char dir[] = "/tmp/moc-luadebug.XXXXXX";
    if(!mkdtemp(dir)){ printf("mkdtemp lỗi\nLUADEBUG FAIL\n"); return 1; }
    char path[512], chunk[600], res[600], code[4096];
    Job j; memset(&j, 0, sizeof j);

    /* ---------- D1: điểm dừng + xem/đổi biến + chạy tiếp ---------- */
    {
        Adapter *a = calloc(1, sizeof *a);
        a->lfd = listen_any(&a->port); a->mode = AD_FULL;
        snprintf(path, sizeof path, "%s/luadebug_d1.lua", dir); snprintf(chunk, sizeof chunk, "@%s", path);
        snprintf(res, sizeof res, "%s/d1.out", dir);
        a->bk_path = path; a->bk_line = 4;
        snprintf(code, sizeof code,
            "local answer = 42\n"
            "local x = 1\n"
            "local t = {k = 'v'}\n"
            "x = x + 0\n"
            "local f = io.open('%s', 'w') f:write(tostring(x * 2), ',', tostring(answer), ',', t.k) f:close()\n", res);
        FILE *sf = fopen(path, "w"); fputs(code, sf); fclose(sf);
        pthread_t at; pthread_create(&at, NULL, adapter_main, a);
        j.code = code; j.chunk = chunk; j.host = "127.0.0.1"; j.port = a->port; j.debug = 1;
        run("D1", &j, 0, NULL, 30);
        pthread_join(at, NULL); close(a->lfd);
        CHECK(a->err[0] == 0, "D1 bộ chuyển đổi: %s", a->err);
        CHECK(strstr(a->hit_msg, "luadebug_d1.lua") && (strstr(a->hit_msg, "\"line\":\"4\"") || strstr(a->hit_msg, "\"line\":4")),
              "D1 stopOnBreakpoint phải trỏ luadebug_d1.lua dòng 4: [%.300s]", a->hit_msg);
        CHECK(var_has(a->var_msg, "answer", "42") && var_has(a->var_msg, "x", "1"),
              "D1 getVariable phải thấy answer=42, x=1: [%.600s]", a->var_msg);
        char *r = slurp(res);
        CHECK(j.rc == 0 && r && !strcmp(r, "200,42,v"), "D1 setVariable x=100 + continue -> '200,42,v' (rc=%d out=[%s] file=[%s])", j.rc, j.out, r ? r : "(không có)");
        free(a);
    }
    /* ---------- D2: Dừng khi đang đứng ở điểm dừng ---------- */
    {
        Adapter *a = calloc(1, sizeof *a);
        a->lfd = listen_any(&a->port); a->mode = AD_HOLD;
        snprintf(path, sizeof path, "%s/luadebug_d2.lua", dir); snprintf(chunk, sizeof chunk, "@%s", path);
        a->bk_path = path; a->bk_line = 2;
        pthread_t at; pthread_create(&at, NULL, adapter_main, a);
        j.code = "local n = 0\nn = n + 1\nsys.log('KHONG')\n"; j.chunk = chunk; j.host = "127.0.0.1"; j.port = a->port; j.debug = 1;
        double dt = run("D2", &j, 2, &a->hit, 20);
        pthread_join(at, NULL); close(a->lfd);
        CHECK(a->err[0] == 0 && atomic_load(&a->hit), "D2 phải đứng ở điểm dừng trước khi Dừng: %s", a->err);
        CHECK(dt >= 0 && dt < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"),
              "D2 Dừng tại điểm dừng -> trả < 2 s, 'Đã dừng', không chạy tiếp (dt=%.2f rc=%d out=[%s])", dt, j.rc, j.out);
        free(a);
    }
    /* ---------- D3: không có trình gỡ lỗi ---------- */
    {
        snprintf(res, sizeof res, "%s/d3.out", dir);
        snprintf(code, sizeof code, "local s = 0 for i = 1, 300000 do s = s + i end local f = io.open('%s', 'w') f:write(tostring(s)) f:close()", res);
        j.code = code; j.chunk = "@/tmp/khong_co.lua"; j.host = "127.0.0.1"; j.port = closed_port(); j.debug = 1;
        double t0 = now_s(); run("D3", &j, 0, NULL, 20); double dt = now_s() - t0;
        char *r = slurp(res);
        CHECK(j.rc == 0 && r && !strcmp(r, "45000150000") && dt < 5.0, "D3 không có trình gỡ lỗi -> vẫn chạy hết (rc=%d out=[%s] file=[%s] %.2f s)", j.rc, j.out, r ? r : "-", dt);
    }
    /* ---------- D4: Dừng khi LuaPanda chờ initSuccess ---------- */
    {
        Adapter *a = calloc(1, sizeof *a);
        a->lfd = listen_any(&a->port); a->mode = AD_SILENT;
        pthread_t at; pthread_create(&at, NULL, adapter_main, a);
        j.code = "sys.log('KHONG')"; j.chunk = "@/tmp/d4.lua"; j.host = "127.0.0.1"; j.port = a->port; j.debug = 1;
        double dt = run("D4", &j, 2, &a->accepted, 20);
        pthread_join(at, NULL); close(a->lfd);
        CHECK(dt >= 0 && dt < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"),
              "D4 Dừng lúc chờ initSuccess -> trả < 2 s (dt=%.2f rc=%d out=[%s])", dt, j.rc, j.out);
        free(a);
    }
    j.host = "127.0.0.1"; j.debug = 1; j.chunk = "@/tmp/dx.lua";
    /* ---------- D5: hook nối chuỗi ---------- */
    j.port = closed_port();
    j.code = "local n = 0 debug.sethook(function(ev) if ev == 'count' then n = n + 1 end end, '', 10000)\n"
             "for i = 1, 400000 do end\n"
             "debug.sethook()\n"
             "local m = n for i = 1, 100000 do end\n"
             "sys.log('N=' .. n .. ' M=' .. m)";
    run("D5a", &j, 0, NULL, 20);
    {   int n = -1, m = -2; const char *p = strstr(rec, "N="); if(p) sscanf(p, "N=%d M=%d", &n, &m);
        CHECK(j.rc == 0 && n >= 20 && n <= 400 && n == m, "D5 đếm 10000 -> hook người dùng gọi theo bội 2000; sethook() gỡ (rc=%d n=%d m=%d out=[%s])", j.rc, n, m, j.out); }
    j.port = closed_port();
    j.code = "local k = 0 debug.sethook(function() k = k + 1 end, 'l') sys.log('ARM') while true do end";
    double dt = run("D5b", &j, 1, NULL, 20);
    CHECK(dt >= 0 && dt < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng"), "D5 hook dòng + vòng vô hạn -> Dừng vẫn dừng (dt=%.2f rc=%d out=[%s])", dt, j.rc, j.out);
    j.port = closed_port();
    j.code = "local hits = 0 local co = coroutine.create(function()\nlocal a = 1\nlocal b = 2\nreturn a + b\nend)\n"
             "debug.sethook(co, function(ev) if ev == 'line' then hits = hits + 1 end end, 'l')\n"
             "coroutine.resume(co) local h1 = hits\n"
             "local z = 0\nz = z + 1\nz = z + 1\n"
             "sys.log('H1=' .. h1 .. ' H2=' .. hits)";
    run("D5c", &j, 0, NULL, 20);
    {   int h1 = -1, h2 = -2; const char *p = strstr(rec, "H1="); if(p) sscanf(p, "H1=%d H2=%d", &h1, &h2);
        CHECK(j.rc == 0 && h1 >= 3 && h1 == h2, "D5 sethook(co, …) chỉ hook luồng co (rc=%d h1=%d h2=%d out=[%s])", j.rc, h1, h2, j.out); }
    /* ---------- D6: hộp đen nội bộ ---------- */
    j.port = closed_port();
    j.code =
        "local seen = {}\n"
        "local function mark(v, d) if (seen[v] or 9) <= d or d > 3 then return end if type(v) == 'function' then seen[v] = 0 end\n"          /* the depth is kept: a table met first through a longer way is read again */
        "  if type(v) == 'table' then seen[v] = d for _, x in pairs(v) do mark(x, d + 1) end end end\n"
        "mark(_G, 0)\n"
        "local leaks, scanned = {}, 0\n"
        "for f in pairs(seen) do if type(f) == 'function' then for i = 1, 64 do\n"
        "  local name, val = debug.getupvalue(f, i) if name == nil then break end scanned = scanned + 1\n"
        "  if type(val) == 'function' and not seen[val] and name ~= 'coroutineCreate' then leaks[#leaks + 1] = name end end end end\n"
        /* coroutineCreate: LuaPanda keeps the coroutine.create of Lua that it has replaced */
        "local secret = function() return 7 end local function g() return secret() end\n"
        "local un, uv = debug.getupvalue(g, 1)\n"
        "local ok1, e1 = pcall(debug.setupvalue, print, 1, 1)\n"
        "local ok2, e2 = pcall(debug.setupvalue, nLog, 1, 1)\n"
        "local ok3, e3 = pcall(debug.setlocal, 1, 1, 5)\n"
        "local function f(p) local v = 1 debug.setlocal(1, 2, 7) return v end\n"
        "local okc, cn = pcall(debug.getlocal, 1, 1)\n"
        "local function h(p) local q = 5 return debug.getlocal(1, 2) end local ln, lv = h(1)\n"
        "local pn = debug.getlocal(f, 1)\n"
        "sys.log('LEAKS=' .. #leaks .. ' ' .. table.concat(leaks, ','))\n"
        "sys.log('POS=' .. tostring(un) .. ':' .. tostring(uv == secret) .. ':' .. tostring(f(0)) .. ':' .. tostring(ln) .. '=' .. tostring(lv) .. ':' .. tostring(pn))\n"
        "sys.log('NEG=' .. tostring(ok1) .. tostring(ok2) .. tostring(ok3) .. ':' .. tostring(okc) .. tostring(cn))\n"
        "sys.log('MSG=' .. tostring(e1) .. '|' .. tostring(e2) .. '|' .. tostring(e3))";
    run("D6", &j, 0, NULL, 20);
    CHECK(j.rc == 0 && strstr(rec, "LEAKS=0 \n"), "D6 không hàm ẩn nào của engine lộ qua getupvalue (rc=%d out=[%s] rec=[%.400s])", j.rc, j.out, rec);
    CHECK(strstr(rec, "POS=secret:true:7:q=5:p"), "D6 hàm/khung người dùng: getupvalue/setlocal/getlocal hoạt động: [%.600s]", rec);
    CHECK(strstr(rec, "NEG=falsefalsefalse:truenil"), "D6 setupvalue(print/nLog), setlocal khung C lỗi; getlocal khung C -> nil: [%.600s]", rec);
    CHECK(strstr(rec, "MSG=") && strstr(rec, "nội bộ engine"), "D6 thông báo lỗi nêu rõ nội bộ engine: [%.600s]", rec);
    /* ---------- D7: phiên thường không có phần gỡ lỗi ---------- */
    /* require('LuaPanda') loads in every session, as in the newest original (1.3.8-20261225); it connects only when a script asks. */
    j.debug = 0;
    j.code = "sys.log('D7=' .. tostring(debug.sethook) .. tostring(debug.getlocal) .. tostring(debug.setlocal) .. tostring(debug.getupvalue) .. tostring(debug.setupvalue)"
             " .. tostring(pcall(require, 'socket.core')) .. tostring(pcall(require, 'LuaPanda')) .. tostring(debug.traceback ~= nil))\n"
             "sys.log('REQ=' .. tostring(require('string') == string and require('table') == table and require('math') == math"
             " and require('coroutine') == coroutine and require('io') == io and require('os') == os and require('utf8') == utf8"
             " and require('debug') == debug and require('_G') == _G and require('package') == package))";
    run("D7", &j, 0, NULL, 20);
    CHECK(j.rc == 0 && strstr(rec, "falsetruetrue") && !strstr(rec, "D7=nil"), "D7 phiên thường: debug đủ như bản gốc, không socket.core/LuaPanda: [%s] out=[%s]", rec, j.out);
    CHECK(strstr(rec, "REQ=true"), "D7 require('string'|'table'|'math'|…|'debug'|'_G'|'package') trả thư viện chuẩn như Lua 5.4: [%s]", rec);
    /* Công tắc socket của script (vế trên: tắt, mặc định). Bật -> phiên thường có socket, vẫn không có LuaPanda/debug mở rộng.
       Phiên gỡ lỗi: socket.core không phụ thuộc công tắc, module socket của script thì có. */
    static const char d7s[] = "sys.log('D7S=' .. tostring(pcall(require, 'socket.core')) .. tostring(pcall(require, 'socket')) .. tostring(pcall(require, 'LuaPanda')) .. tostring(debug.sethook ~= nil))";
    setenv("MOC_STUB_SOCKETS", "1", 1); j.code = d7s; run("D7S", &j, 0, NULL, 20);
    CHECK(j.rc == 0 && strstr(rec, "D7S=truetruetruetrue"), "D7 công tắc bật, phiên thường: [%s] out=[%s]", rec, j.out);
    j.debug = 1; j.port = closed_port(); run("D7S", &j, 0, NULL, 20);
    CHECK(j.rc == 0 && strstr(rec, "D7S=truetruetruetrue"), "D7 công tắc bật, phiên gỡ lỗi: [%s] out=[%s]", rec, j.out);
    unsetenv("MOC_STUB_SOCKETS"); j.port = closed_port(); run("D7S", &j, 0, NULL, 20);
    CHECK(j.rc == 0 && strstr(rec, "D7S=truefalsetruetrue"), "D7 công tắc tắt, phiên gỡ lỗi: [%s] out=[%s]", rec, j.out);
    /* ---------- D8: chờ mạng/ngủ của LuaSocket + Dừng ---------- */
    const char *d8[] = {
        "local s = require('socket.core') sys.log('ARM') s.sleep(30) sys.log('KHONG')",
        "local s = require('socket.core') local srv = s.tcp() assert(srv:bind('127.0.0.1', 0)) assert(srv:listen(1))\n"
        "local ip, port = srv:getsockname() local c = s.tcp() assert(c:connect(ip, port)) local a = srv:accept()\n"
        "a:settimeout(60) sys.log('ARM') a:receive('*l') sys.log('KHONG')",
        "local s = require('socket.core') local srv = s.tcp() assert(srv:bind('127.0.0.1', 0)) assert(srv:listen(1))\n"
        "sys.log('ARM') pcall(s.select, {srv}, nil, 60) sys.log('KHONG')",
    };
    for(int i = 0; i < 3; i++){
        j.port = closed_port(); j.code = d8[i];
        double d = run("D8", &j, 3, NULL, 20);        /* Dừng CHỈ khi LuaSocket đã vào chờ (R33-10) */
        CHECK(d >= 0 && d < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"),
              "D8[%d] chờ LuaSocket + Dừng -> trả < 2 s (dt=%.2f rc=%d out=[%s])", i, d, j.rc, j.out);
        CHECK(__atomic_load_n(&moc_luasocket_waiting, __ATOMIC_SEQ_CST) == 0, "D8[%d] bộ đếm chờ LuaSocket phải về 0", i);
    }
    /* ---------- D10 (R33-01): hàm hook người dùng lặp vô hạn ---------- */
    {
        const char *d10[] = {
            "debug.sethook(function() sys.log('ARM') while true do end end, '', 2000) for i = 1, 1e15 do end sys.log('KHONG')",
            "debug.sethook(function(ev, line) if ev == 'line' then sys.log('ARM') local x = 0 while true do x = x + 1 end end end, 'l')\n"
            "local y = 1\nsys.log('KHONG')",
        };
        for(int i = 0; i < 2; i++){
            j.port = closed_port(); j.code = d10[i];
            double d = run("D10", &j, 4, NULL, 20);
            CHECK(g_polls_in_pause >= 5, "D10[%d] Tạm dừng phải được hỏi BÊN TRONG hàm hook người dùng (số lần hỏi=%d)", i, g_polls_in_pause);
            CHECK(d >= 0 && d < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"),
                  "D10[%d] Dừng cắt hàm hook người dùng lặp vô hạn (dt=%.2f rc=%d out=[%s])", i, d, j.rc, j.out);
        }
        /* đối chứng: hook người dùng KHÔNG bị gọi lồng khi hook engine chạy bên trong nó (như Lua gốc) */
        j.port = closed_port();
        j.code = "local depth, maxd, calls = 0, 0, 0\n"
                 "debug.sethook(function() depth = depth + 1 calls = calls + 1 if depth > maxd then maxd = depth end\n"
                 "  for k = 1, 20000 do end depth = depth - 1 end, '', 2000)\n"
                 "for i = 1, 200000 do end debug.sethook() sys.log('MAXD=' .. maxd .. ' CALLS=' .. calls)";
        run("D10c", &j, 0, NULL, 20);
        {   int md = -1, calls = -1; const char *p = strstr(rec, "MAXD="); if(p) sscanf(p, "MAXD=%d CALLS=%d", &md, &calls);
            CHECK(j.rc == 0 && md == 1 && calls >= 10, "D10 hook người dùng không gọi lồng (maxd=%d calls=%d rc=%d out=[%s])", md, calls, j.rc, j.out); }
        /* lỗi trong hàm hook người dùng: ném ra như Lua gốc, pcall bắt được, script chạy tiếp + hook vẫn gọi lại được */
        j.port = closed_port();
        j.code = "local n = 0 local ok, e = pcall(function()\n"
                 "  debug.sethook(function() n = n + 1 if n == 1 then error('HOOKERR') end end, '', 2000)\n"
                 "  for i = 1, 100000 do end end)\n"
                 "for i = 1, 100000 do end debug.sethook() sys.log('OK=' .. tostring(ok) .. ' E=' .. tostring(e):match('HOOKERR') .. ' N=' .. n)";
        run("D10e", &j, 0, NULL, 20);
        {   int n = -1; const char *p = strstr(rec, "N="); if(p) sscanf(p, "N=%d", &n);
            CHECK(j.rc == 0 && strstr(rec, "OK=false E=HOOKERR") && n >= 2, "D10 lỗi trong hook người dùng: pcall bắt, hook gọi lại được (n=%d rec=[%.300s] out=[%s])", n, rec, j.out); }
    }
    /* ---------- D11 (R33-02): sethook liên tục đặt lại bộ đếm lệnh ---------- */
    j.port = closed_port();
    j.code = "sys.log('ARM') while true do debug.sethook(function() end, '', 1) debug.sethook() end";
    {   double d = run("D11", &j, 4, NULL, 20);
        CHECK(g_polls_in_pause >= 5, "D11 Tạm dừng phải được hỏi dù sethook liên tục đặt lại bộ đếm (số lần hỏi=%d)", g_polls_in_pause);
        CHECK(d >= 0 && d < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng"), "D11 Dừng (dt=%.2f rc=%d out=[%s])", d, j.rc, j.out); }
    /* ---------- D12 (R33-03): hạn chờ khối/tổng ---------- */
    j.port = closed_port();
    j.code = "local s = require('socket.core')\n"
             "local srv = s.tcp() assert(srv:bind('127.0.0.1', 0)) assert(srv:listen(1))\n"
             "local ip, port = srv:getsockname() local c = s.tcp() assert(c:connect(ip, port)) local a = srv:accept()\n"
             "local function t(f) local t0 = s.gettime() local r, e = f() return e, s.gettime() - t0 end\n"
             "a:settimeout(0.3) local e1, d1 = t(function() return a:receive('*l') end)\n"
             "a:settimeout(0.3, 'b') a:settimeout(5, 't') local e2, d2 = t(function() return a:receive('*l') end)\n"
             "a:settimeout(-1, 'b') a:settimeout(0.4, 't') local e3, d3 = t(function() return a:receive('*l') end)\n"
             "local e4, d4 = t(function() local r, w, e = s.select({a}, nil, 0.3) return r, e end)\n"
             "local t0 = s.gettime() s.sleep(0.25) local d5 = s.gettime() - t0\n"
             "sys.log(string.format('T=%s,%.3f;%s,%.3f;%s,%.3f;%s,%.3f;%.3f', tostring(e1), d1, tostring(e2), d2, tostring(e3), d3, tostring(e4), d4, d5))";
    run("D12", &j, 0, NULL, 15);
    {   char e1[16] = "", e2[16] = "", e3[16] = "", e4[16] = ""; double d1 = -1, d2 = -1, d3 = -1, d4 = -1, d5 = -1;
        const char *p = strstr(rec, "T=");
        if(p) sscanf(p, "T=%15[^,],%lf;%15[^,],%lf;%15[^,],%lf;%15[^,],%lf;%lf", e1, &d1, e2, &d2, e3, &d3, e4, &d4, &d5);
        CHECK(j.rc == 0 && !strcmp(e1, "timeout") && d1 >= 0.25 && d1 < 0.9, "D12 chỉ khối 0,3 s -> timeout sau ~0,3 s (%s %.3f; rec=[%.200s] out=[%s])", e1, d1, rec, j.out);
        CHECK(!strcmp(e2, "timeout") && d2 >= 0.25 && d2 < 0.9, "D12 khối 0,3 + tổng 5 -> hết khối ~0,3 s (%s %.3f)", e2, d2);
        CHECK(!strcmp(e3, "timeout") && d3 >= 0.35 && d3 < 1.0, "D12 chỉ tổng 0,4 s (%s %.3f)", e3, d3);
        CHECK(!strcmp(e4, "timeout") && d4 >= 0.25 && d4 < 0.9, "D12 select 0,3 s (%s %.3f)", e4, d4);
        CHECK(d5 >= 0.2 && d5 < 0.8, "D12 sleep 0,25 s (%.3f)", d5); }
    /* ---------- D13 (R33-04): luồng vào liên tục + Dừng ---------- */
    {
        atomic_store(&g_wbytes, 0); atomic_store(&g_wflag, 0); atomic_store(&g_wquit, 0);
        pthread_t wt; pthread_create(&wt, NULL, writer_main, NULL);
        j.port = closed_port();
        j.code = "local s = require('socket.core') local srv = s.tcp() assert(srv:bind('127.0.0.1', 0)) assert(srv:listen(1))\n"
                 "local ip, port = srv:getsockname() srv:settimeout(10) sys.log('PORT=' .. port)\n"
                 "local a = assert(srv:accept()) a:settimeout(60) sys.log('ARM') local d = a:receive('*a') sys.log('KHONG')";
        double d = run("D13", &j, 2, &g_wflag, 20);
        long after = atomic_load(&g_wbytes) - atomic_load(&g_wbytes_at_stop);
        atomic_store(&g_wquit, 1); pthread_join(wt, NULL);
        CHECK(d >= 0 && d < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"),
              "D13 luồng vào liên tục + Dừng -> trả < 2 s (dt=%.2f rc=%d out=[%s])", d, j.rc, j.out);
        CHECK(after < 32L * 1024 * 1024, "D13 sau khi Dừng không đọc tiếp tới khi hết bộ nhớ (%ld byte sau Dừng)", after);
    }
    /* ---------- D14 (R33-05): lần chạy chồng lấn bị từ chối ---------- */
    {
        Job j1; memset(&j1, 0, sizeof j1); j1.code = "sys.log('ARM') while true do end"; j1.debug = 0;
        rec[0] = 0; atomic_store(&g_done, 0); atomic_store(&g_stop, 0); atomic_store(&g_armed, 0); atomic_store(&g_pause, 0);
        pthread_t th; pthread_create(&th, NULL, worker, &j1);
        for(int i = 0; i < 2500 && !atomic_load(&g_armed); i++) usleep(2000);
        char o1[256], o2[256], o3[256];
        int r1 = moc_auto_run("sys.log('KHONG')", o1, sizeof o1);
        int r2 = moc_auto_run_debug("sys.log('KHONG')", NULL, 0, "@/tmp/x.lua", "127.0.0.1", 9, o2, sizeof o2);
        int r3 = moc_auto_run_ex("sys.log('KHONG')", NULL, 0, o3, sizeof o3);
        atomic_store(&g_stop, 1);
        for(int i = 0; i < 2500 && !atomic_load(&g_done); i++) usleep(2000);
        if(!atomic_load(&g_done)){ printf("FAIL D14: TREO\nLUADEBUG FAIL\n"); _exit(1); }
        pthread_join(th, NULL);
        CHECK(atomic_load(&g_armed) && r1 == 1 && r2 == 1 && r3 == 1 && strstr(o1, "đang chạy script khác") && strstr(o2, "đang chạy script khác")
              && strstr(o3, "đang chạy script khác") && !strstr(rec, "KHONG"),
              "D14 chạy chồng lấn bị từ chối (r=%d,%d,%d o1=[%s] o2=[%s])", r1, r2, r3, o1, o2);
        CHECK(j1.rc == 1 && strstr(j1.out, "Đã dừng"), "D14 lần chạy đầu vẫn Dừng bình thường (rc=%d out=[%s])", j1.rc, j1.out);
        atomic_store(&g_stop, 0);
        char o4[256]; int r4 = moc_auto_run("sys.log('SAU')", o4, sizeof o4);
        CHECK(r4 == 0 && strstr(rec, "SAU"), "D14 xong lần đầu -> chạy lại được (rc=%d out=[%s])", r4, o4);
    }
    /* ---------- D16 (R34-05/06): hạn chờ cực lớn + Dừng; hạn dưới 1 ms ---------- */
    {
        const char *pre = "local s = require('socket.core') local srv = s.tcp() assert(srv:bind('127.0.0.1', 0)) assert(srv:listen(1))\n"
                          "local ip, port = srv:getsockname() local c = s.tcp() assert(c:connect(ip, port)) local a = srv:accept()\n";
        const char *tail[] = { "a:settimeout(1e300)", "a:settimeout(math.huge)", "a:settimeout(1e300, 't')", "a:settimeout(-1, 'b') a:settimeout(1e300, 't')" };
        char code[1024];
        for(int i = 0; i < 4; i++){
            snprintf(code, sizeof code, "%s%s sys.log('ARM') a:receive('*l') sys.log('KHONG')", pre, tail[i]);
            j.port = closed_port(); j.code = code;
            double d = run("D16", &j, 3, NULL, 20);
            CHECK(d >= 0 && d < 2.0 && j.rc == 1 && strstr(j.out, "Đã dừng") && !strstr(rec, "KHONG"),
                  "D16[%d] %s + Dừng -> trả < 2 s (dt=%.2f rc=%d out=[%s])", i, tail[i], d, j.rc, j.out);
        }
    }
    /* D16m (R34-06/R35-07/R36-02): hạn dưới/quanh 1 ms đo bằng CÙNG đồng hồ đơn điệu mà vòng chờ dùng (moc_luasocket_now),
       gọi thẳng socket_waitfd/socket_select (không qua Lua). Hạn của vòng chờ = lúc vào + timeout_getretry, mà getretry
       (upstream, CẢ chế độ khối lẫn tổng) trừ thời gian đã qua kể từ timeout_markstart theo gettimeofday -> sai lệch giữa hai
       đồng hồ được chấp nhận 5 µs (mã cũ làm tròn xuống trả sau ~3 µs với hạn 100 µs -> vẫn bị bắt). Đồng hồ tường bị chỉnh
       nhảy tới giữa lúc đo có thể làm hỏng một lần đo (hiếm, ghi nhận). Trần trên lỏng 0,5 s chỉ để bắt treo. */
    {
        int sp[2]; CHECK(socketpair(AF_UNIX, SOCK_STREAM, 0, sp) == 0, "D16m socketpair");
        fcntl(sp[0], F_SETFL, fcntl(sp[0], F_GETFL, 0) | O_NONBLOCK);
        t_socket a = sp[0];
        const double ts[] = { 0.0001, 0.0004, 0.0009, 0.0015, 0.0201 };
        for(int i = 0; i < 5; i++) for(int k = 0; k < 3; k++){
            t_timeout tm; double t0, d; int r;
            timeout_init(&tm, ts[i], -1); t0 = moc_luasocket_now(); timeout_markstart(&tm);
            r = socket_waitfd(&a, POLLIN, &tm); d = moc_luasocket_now() - t0;
            CHECK(r == IO_TIMEOUT && d >= ts[i] - 5e-6 && d < ts[i] + 0.5, "D16m poll khối %.4f s: timeout sau %.6f s (r=%d)", ts[i], d, r);
            timeout_init(&tm, -1, ts[i]); t0 = moc_luasocket_now(); timeout_markstart(&tm);
            r = socket_waitfd(&a, POLLIN, &tm); d = moc_luasocket_now() - t0;
            CHECK(r == IO_TIMEOUT && d >= ts[i] - 5e-6 && d < ts[i] + 0.5, "D16m poll tổng %.4f s: timeout sau %.6f s (r=%d)", ts[i], d, r);
            fd_set rs; FD_ZERO(&rs); FD_SET(a, &rs);
            timeout_init(&tm, ts[i], -1); t0 = moc_luasocket_now(); timeout_markstart(&tm);
            r = socket_select(a + 1, &rs, NULL, NULL, &tm); d = moc_luasocket_now() - t0;
            CHECK(r == 0 && d >= ts[i] - 5e-6 && d < ts[i] + 0.5, "D16m select khối %.4f s: hết hạn sau %.6f s (r=%d)", ts[i], d, r);
        }
        close(sp[0]); close(sp[1]);
    }
    /* ---------- D15 (R33-04, tất định): lớp I/O LuaSocket hỏi Dừng trước MỖI lần đọc/ghi ---------- */
    {
        int sv[2]; CHECK(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0, "D15 socketpair");
        for(int k = 0; k < 2; k++) fcntl(sv[k], F_SETFL, fcntl(sv[k], F_GETFL, 0) | O_NONBLOCK);
        CHECK(write(sv[1], "hello", 5) == 5 && write(sv[0], "world", 5) == 5, "D15 nạp sẵn dữ liệu");
        int u1 = socket(AF_INET, SOCK_DGRAM, 0), u2 = socket(AF_INET, SOCK_DGRAM, 0);
        struct sockaddr_in ua; memset(&ua, 0, sizeof ua); ua.sin_family = AF_INET; ua.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
        socklen_t ul = sizeof ua;
        CHECK(u1 >= 0 && u2 >= 0 && bind(u2, (struct sockaddr*)&ua, sizeof ua) == 0 && getsockname(u2, (struct sockaddr*)&ua, &ul) == 0, "D15 UDP");
        fcntl(u1, F_SETFL, fcntl(u1, F_GETFL, 0) | O_NONBLOCK); fcntl(u2, F_SETFL, fcntl(u2, F_GETFL, 0) | O_NONBLOCK);
        CHECK(sendto(u1, "dgram", 5, 0, (struct sockaddr*)&ua, sizeof ua) == 5, "D15 nạp sẵn datagram");
        t_timeout tm; timeout_init(&tm, 5, 5); timeout_markstart(&tm);
        t_socket a = sv[0], b = sv[1], x = u1, y = u2; char buf[16]; size_t n; int r;
        struct sockaddr_in from; socklen_t fl;
        atomic_store(&g_stop, 1); moc_luasocket_set_stop(moc_host_should_stop);
        double t0 = now_s();
        n = 99; r = socket_recv(&a, buf, sizeof buf, &n, &tm);
        CHECK(r == IO_CLOSED && n == 0, "D15 recv có dữ liệu sẵn + Dừng -> IO_CLOSED (r=%d n=%zu)", r, n);
        n = 99; r = socket_read(&b, buf, sizeof buf, &n, &tm);
        CHECK(r == IO_CLOSED && n == 0, "D15 read có dữ liệu sẵn + Dừng -> IO_CLOSED (r=%d n=%zu)", r, n);
        n = 99; fl = sizeof from; r = socket_recvfrom(&y, buf, sizeof buf, &n, (SA*)&from, &fl, &tm);
        CHECK(r == IO_CLOSED && n == 0, "D15 recvfrom có datagram sẵn + Dừng -> IO_CLOSED (r=%d n=%zu)", r, n);
        n = 99; r = socket_send(&a, "zz", 2, &n, &tm);
        CHECK(r == IO_CLOSED && n == 0, "D15 send còn chỗ + Dừng -> IO_CLOSED (r=%d n=%zu)", r, n);
        n = 99; r = socket_write(&b, "zz", 2, &n, &tm);
        CHECK(r == IO_CLOSED && n == 0, "D15 write còn chỗ + Dừng -> IO_CLOSED (r=%d n=%zu)", r, n);
        n = 99; r = socket_sendto(&x, "zz", 2, &n, (SA*)&ua, sizeof ua, &tm);
        CHECK(r == IO_CLOSED && n == 0, "D15 sendto + Dừng -> IO_CLOSED (r=%d n=%zu)", r, n);
        CHECK(now_s() - t0 < 0.5, "D15 trả ngay, không chờ hạn 5 s");
        /* đối chứng: bỏ Dừng -> đúng dữ liệu nạp sẵn (chưa bị tiêu) */
        atomic_store(&g_stop, 0);
        n = 0; r = socket_recv(&a, buf, sizeof buf, &n, &tm);
        CHECK(r == IO_DONE && n == 5 && !memcmp(buf, "hello", 5), "D15 đối chứng recv (r=%d n=%zu)", r, n);
        n = 0; r = socket_read(&b, buf, sizeof buf, &n, &tm);
        CHECK(r == IO_DONE && n == 5 && !memcmp(buf, "world", 5), "D15 đối chứng read (r=%d n=%zu)", r, n);
        n = 0; fl = sizeof from; r = socket_recvfrom(&y, buf, sizeof buf, &n, (SA*)&from, &fl, &tm);
        CHECK(r == IO_DONE && n == 5 && !memcmp(buf, "dgram", 5), "D15 đối chứng recvfrom (r=%d n=%zu)", r, n);
        n = 0; r = socket_send(&a, "zz", 2, &n, &tm); CHECK(r == IO_DONE && n == 2, "D15 đối chứng send");
        n = 0; r = socket_write(&b, "zz", 2, &n, &tm); CHECK(r == IO_DONE && n == 2, "D15 đối chứng write");
        n = 0; r = socket_sendto(&x, "zz", 2, &n, (SA*)&ua, sizeof ua, &tm); CHECK(r == IO_DONE && n == 2, "D15 đối chứng sendto");
        moc_luasocket_set_stop(NULL);
        close(sv[0]); close(sv[1]); close(u1); close(u2);
    }
    /* ---------- D9: thông số sai ---------- */
    const char *hosts[] = {"", "127.0.0.1", "127.0.0.1"}; int ports[] = {8818, 0, 70000};
    for(int i = 0; i < 3; i++){
        j.code = "sys.log('KHONG')"; j.host = hosts[i]; j.port = ports[i];
        run("D9", &j, 0, NULL, 20);
        CHECK(j.rc == 1 && strstr(j.out, "không hợp lệ") && !strstr(rec, "KHONG"), "D9[%d] thông số sai -> lỗi rõ, không chạy (rc=%d out=[%s])", i, j.rc, j.out);
    }

    char cmd[700]; snprintf(cmd, sizeof cmd, "rm -rf '%s'", dir); (void)!system(cmd);
    if(fails){ printf("LUADEBUG FAIL (%d)\n", fails); return 1; }
    printf("LUADEBUG OK (D1 điểm dừng/biến/chạy tiếp, D2 Dừng tại điểm dừng, D3 không trình gỡ lỗi, D4 Dừng lúc chờ init, "
           "D5 hook nối chuỗi, D6 hộp đen nội bộ, D7 phiên thường, D8 LuaSocket + Dừng, D9 thông số, D10 hook người dùng lặp, "
           "D11 sethook liên tục, D12 hạn chờ, D13 luồng vào liên tục, D14 chạy chồng lấn, D15 I/O hỏi Dừng, D16 hạn chờ cực lớn/dưới 1 ms)\n");
    return 0;
}
