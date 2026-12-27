/* pausepoint.c — Tạm dừng / tiếp tục script (moc_host_should_pause, pause_point trong AutoBridge.c):
 *  1) tạm dừng TRƯỚC khi chạy: engine chờ (vòng lặp tính toán không chạy hết), tiếp tục -> chạy xong rc 0
 *  2) Dừng trong lúc đang tạm dừng -> thoát ngay, rc 1 "Đã dừng" (không kẹt)
 *  3) sys.msleep: thời gian tạm dừng KHÔNG tính vào thời gian ngủ (ngủ 300 ms + tạm dừng 400 ms ~ 700 ms)
 *  4) không có host pause (weak NULL) không áp dụng ở đây — đã có ở mọi harness khác (không định nghĩa hàm).
 * Chỉ chứng minh logic engine trên Linux; nút UI/Web và hành vi thiết bị CHƯA test iPhone. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <pthread.h>
#include <unistd.h>
#include <time.h>
#include <stdatomic.h>
#include "Bridge.h"

static atomic_int g_pause, g_stop, g_pause_polls, g_done;

int  moc_host_should_pause(void){ int p = atomic_load(&g_pause); if(p) atomic_fetch_add(&g_pause_polls, 1); return p; }
int  moc_host_should_stop(void){ return atomic_load(&g_stop); }
void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
void moc_hid_key(const char*n,int d){ (void)n;(void)d; }
int  moc_hid_available(void){ return 0; }
int  moc_hid_key_known(const char *n){ (void)n; return 0; }
static char g_last[256];
void moc_host_log(const char*m){ snprintf(g_last, sizeof g_last, "%s", m); }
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
static double now_ms(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec*1e3 + t.tv_nsec/1e6; }
static void sleep_ms(int ms){ usleep((useconds_t)ms * 1000); }
static int fails = 0;
#define CHECK(c, msg) do{ if(!(c)){ fprintf(stderr, "FAIL: %s\n", msg); fails++; } }while(0)

static void start(Job *j, pthread_t *t, const char *code){
    memset(j, 0, sizeof *j); j->code = code;
    atomic_store(&g_done, 0);
    if(pthread_create(t, NULL, worker, j) != 0){ fprintf(stderr, "pthread_create\n"); exit(2); }
}

int main(void){
    pthread_t t; Job j;
    /* 1) tạm dừng trước khi chạy: vòng lặp dài bị giữ; tiếp tục -> xong */
    atomic_store(&g_pause, 1); atomic_store(&g_stop, 0); atomic_store(&g_pause_polls, 0);
    start(&j, &t, "local s = 0 for i = 1, 3000000 do s = s + i end sys.log(tostring(s))");
    sleep_ms(300);
    CHECK(!atomic_load(&g_done), "1: script phải đang chờ khi tạm dừng");
    CHECK(atomic_load(&g_pause_polls) >= 2, "1: engine phải hỏi lại trạng thái tạm dừng khi chờ");
    atomic_store(&g_pause, 0);
    pthread_join(t, NULL);
    CHECK(j.rc == 0, "1: tiếp tục -> rc 0");
    CHECK(strcmp(g_last, "4500001500000") == 0, "1: kết quả đúng sau tiếp tục");

    /* 2) Dừng trong lúc tạm dừng -> thoát nhanh, rc 1 'Đã dừng' */
    atomic_store(&g_pause, 1); atomic_store(&g_stop, 0);
    start(&j, &t, "while true do end");
    sleep_ms(150);
    CHECK(!atomic_load(&g_done), "2: đang tạm dừng");
    double t0 = now_ms();
    atomic_store(&g_stop, 1);
    pthread_join(t, NULL);
    double dt = now_ms() - t0;
    CHECK(j.rc == 1 && strstr(j.out, "Đã dừng") != NULL, "2: Dừng khi tạm dừng -> rc 1 'Đã dừng'");
    CHECK(dt < 500, "2: Dừng phải thoát trong < 500 ms");
    atomic_store(&g_pause, 0); atomic_store(&g_stop, 0);

    /* 3) sys.msleep không tính thời gian tạm dừng */
    start(&j, &t, "local t = os.clock() sys.msleep(300) return 'ok'");
    t0 = now_ms();
    sleep_ms(80);
    atomic_store(&g_pause, 1);
    sleep_ms(400);
    CHECK(!atomic_load(&g_done), "3: sys.msleep phải chờ khi tạm dừng");
    atomic_store(&g_pause, 0);
    pthread_join(t, NULL);
    dt = now_ms() - t0;
    CHECK(j.rc == 0, "3: rc 0");
    CHECK(dt >= 650, "3: tổng thời gian >= 300 ms ngủ + 400 ms tạm dừng (trừ sai số)");

    /* 4) tạm dừng không ảnh hưởng lần chạy sau khi đã tắt */
    start(&j, &t, "sys.log('x')");
    pthread_join(t, NULL);
    CHECK(j.rc == 0 && strcmp(g_last, "x") == 0, "4: chạy bình thường khi không tạm dừng");

    /* A loop around a call that takes long: paused after the call that runs, not after 2000 instructions. */
    atomic_store(&g_pause, 0); atomic_store(&g_stop, 0);
    start(&j, &t, "for i = 1, 1000000 do local x = ('x'):rep(20000000) sys.log(tostring(i)) end");
    /* Counted in calls, not in milliseconds: a busy machine makes each call slow. Without the hurry hundreds of calls would follow. */
    for (int i = 0; i < 500 && atoi(g_last) < 1; i++) sleep_ms(20);
    { int before = atoi(g_last), at, now;
      atomic_store(&g_pause, 1); moc_auto_hurry(1); at = before;
      for (int i = 0; i < 20; i++) { sleep_ms(400); now = atoi(g_last); if (now == at && i) break; at = now; }
      CHECK(before > 0 && now == at && at - before <= 3, "a loop of long calls pauses at once");
      atomic_store(&g_pause, 0); moc_auto_hurry(0);
      for (int i = 0; i < 500 && atoi(g_last) == at; i++) sleep_ms(20);
      CHECK(atoi(g_last) > at, "and goes on"); }
    atomic_store(&g_stop, 1); moc_auto_hurry(1); { double t0 = now_ms(); pthread_join(t, NULL); CHECK(now_ms() - t0 < 3000, "and stops at once"); } atomic_store(&g_stop, 0);
    if(fails){ fprintf(stderr, "PAUSEPOINT FAIL (%d)\n", fails); return 1; }
    printf("PAUSEPOINT OK\n");
    return 0;
}
