/* tests/sqlitebrowse.c — trình điều khiển cho iOS/SQLiteBrowse.c (Linux, libsqlite3 thật):
 *   sqlitebrowse [-L kops ms] tables  <db> <counts 0|1>
 *   sqlitebrowse [-L kops ms] columns <db> <table>
 *   sqlitebrowse [-L kops ms] rows    <db> <table> <offset> <limit>
 *   sqlitebrowse cancel-rows <ms> <db> <table> <offset> <limit>   (luồng khác gọi moc_sqlite_cancel sau <ms>)
 *   sqlitebrowse cancel-tables <ms> <db>                          (huỷ khi đang đếm dòng)
 *   sqlitebrowse cancel-columns <ms> <db> <table>
 *   <ms> âm = huỷ TRƯỚC khi gọi (token đã huỷ sẵn). Tuỳ chọn đầu: -L <kops> <ms> (ngân sách/hạn), -C <byte> (trần ô).
 *   sqlitebrowse inflight-rows <db> <table> <offset> <limit> | inflight-tables <db>
 *       luồng khác chỉ huỷ SAU KHI progress handler đã chạy (SQLite đang chạy câu lệnh) — tất định (R18-10);
 *       in thêm "HOOK <số lần handler>".
 * In JSON (stdout) hoặc "ERR: <thông báo>" (+ dòng "MS <thời gian>" với cancel-*). tests/sqlitebrowse.py dựng CSDL mẫu,
 * gọi chương trình này và kiểm JSON bằng json.loads. Biên dịch được với ASan/UBSan (bộ sanitizer). */
#define _DEFAULT_SOURCE 1
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "SQLiteBrowse.h"

typedef struct { MocSqlCancel *c; int ms; } Later;
static void *canceller(void *a){
    Later *l = a;
    usleep((useconds_t)l->ms * 1000);
    moc_sqlite_cancel(l->c);
    return NULL;
}
/* Huỷ giữa chừng tất định: lần đầu progress handler chạy -> báo "started" rồi CHỜ luồng huỷ gọi moc_sqlite_cancel. */
typedef struct { pthread_mutex_t m; pthread_cond_t cv; int started, acked, calls; MocSqlCancel *c; } Inflight;
static void on_progress(void *ctx){
    Inflight *f = ctx;
    pthread_mutex_lock(&f->m);
    f->calls++;
    if(!f->started){
        f->started = 1; pthread_cond_broadcast(&f->cv);
        while(!f->acked) pthread_cond_wait(&f->cv, &f->m);
    }
    pthread_mutex_unlock(&f->m);
}
static void *inflight_canceller(void *a){
    Inflight *f = a;
    pthread_mutex_lock(&f->m);
    while(!f->started) pthread_cond_wait(&f->cv, &f->m);
    if(f->c) moc_sqlite_cancel(f->c);
    f->acked = 1; pthread_cond_broadcast(&f->cv);
    pthread_mutex_unlock(&f->m);
    return NULL;
}
static double now_ms(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }

static int show(char *out, const char *err){
    if(!out){ printf("ERR: %s\n", err); return 0; }
    fputs(out, stdout);
    moc_sqlite_free(out);
    return 0;
}

int main(int argc, char **argv){
    char err[512] = {0};
    int a = 1;
    if(argc > a + 3 && !strcmp(argv[a], "-L")){ moc_sqlite_test_limits(atoi(argv[a + 1]), atoi(argv[a + 2])); a += 3; }
    if(argc > a + 2 && !strcmp(argv[a], "-C")){ moc_sqlite_test_cell_max(atoi(argv[a + 1])); a += 2; }
    if(argc - a < 1){ fprintf(stderr, "usage\n"); return 2; }
    const char *cmd = argv[a];
    if(!strcmp(cmd, "nullerr")){   /* err = NULL không crash */
        char *o = moc_sqlite_tables("/khong/co/tep.db", 0, NULL, NULL, 0);
        printf(o ? "UNEXPECTED\n" : "NULLERR OK\n");
        moc_sqlite_free(o);
        return 0;
    }
    if(argc - a < 2){ fprintf(stderr, "usage\n"); return 2; }
    if(!strncmp(cmd, "inflight-", 9)){
        Inflight f = { PTHREAD_MUTEX_INITIALIZER, PTHREAD_COND_INITIALIZER, 0, 0, 0, moc_sqlite_cancel_new() };
        if(!f.c) return 3;
        pthread_t th;
        pthread_create(&th, NULL, inflight_canceller, &f);
        moc_sqlite_test_on_progress(on_progress, &f);
        char *out = NULL;
        if(!strcmp(cmd, "inflight-rows") && argc - a >= 5)
            out = moc_sqlite_rows(argv[a + 1], argv[a + 2], atoll(argv[a + 3]), atoi(argv[a + 4]), f.c, err, sizeof err);
        else if(!strcmp(cmd, "inflight-tables"))
            out = moc_sqlite_tables(argv[a + 1], 1, f.c, err, sizeof err);
        moc_sqlite_test_on_progress(NULL, NULL);
        pthread_mutex_lock(&f.m);           /* câu lệnh xong mà handler chưa chạy: thả luồng huỷ (không treo) */
        int calls = f.calls;
        f.started = 1; pthread_cond_broadcast(&f.cv);
        pthread_mutex_unlock(&f.m);
        pthread_join(th, NULL);
        moc_sqlite_cancel_free(f.c);
        show(out, err);
        printf("\nHOOK %d\n", calls);
        return 0;
    }
    if(!strncmp(cmd, "cancel-", 7)){
        if(argc - a < 3){ fprintf(stderr, "usage\n"); return 2; }
        Later l = { moc_sqlite_cancel_new(), atoi(argv[a + 1]) };
        if(!l.c) return 3;
        int pre = l.ms < 0;
        pthread_t th;
        if(pre) moc_sqlite_cancel(l.c);
        else pthread_create(&th, NULL, canceller, &l);
        double t0 = now_ms();
        char *out = NULL;
        if(!strcmp(cmd, "cancel-rows") && argc - a >= 6)
            out = moc_sqlite_rows(argv[a + 2], argv[a + 3], atoll(argv[a + 4]), atoi(argv[a + 5]), l.c, err, sizeof err);
        else if(!strcmp(cmd, "cancel-tables"))
            out = moc_sqlite_tables(argv[a + 2], 1, l.c, err, sizeof err);
        else if(!strcmp(cmd, "cancel-columns") && argc - a >= 4)
            out = moc_sqlite_columns(argv[a + 2], argv[a + 3], l.c, err, sizeof err);
        double dt = now_ms() - t0;
        if(!pre) pthread_join(th, NULL);
        moc_sqlite_cancel_free(l.c);
        show(out, err);
        printf("\nMS %.0f\n", dt);
        return 0;
    }
    if(!strcmp(cmd, "tables") && argc - a >= 3) return show(moc_sqlite_tables(argv[a + 1], atoi(argv[a + 2]), NULL, err, sizeof err), err);
    if(!strcmp(cmd, "columns") && argc - a >= 3) return show(moc_sqlite_columns(argv[a + 1], argv[a + 2], NULL, err, sizeof err), err);
    if(!strcmp(cmd, "rows") && argc - a >= 5)
        return show(moc_sqlite_rows(argv[a + 1], argv[a + 2], atoll(argv[a + 3]), atoi(argv[a + 4]), NULL, err, sizeof err), err);
    fprintf(stderr, "usage\n");
    return 2;
}
