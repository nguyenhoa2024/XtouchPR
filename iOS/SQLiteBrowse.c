/* SQLiteBrowse.c — trình xem SQLite CHỈ ĐỌC (xem SQLiteBrowse.h). Viết mới cho XtouchPR, dùng libsqlite3 hệ thống.
 *
 * An toàn khi mở tệp người dùng thả vào Documents (không tin cậy):
 *  - tệp phải là TỆP THƯỜNG (stat, không mở fd riêng — R17-01): FIFO/thiết bị không làm treo luồng gọi;
 *  - mở SQLITE_OPEN_READONLY. Chỉ khi lỗi là KHÔNG MỞ ĐƯỢC / CHỈ ĐỌC (CSDL WAL trong thư mục không ghi được, không tạo
 *    được -shm) mới thử lại "immutable=1" và BÁO cờ immutable (dữ liệu WAL chưa gộp có thể không thấy). Bận/khoá
 *    (BUSY/LOCKED) báo lỗi, KHÔNG đổi sang bất biến (review Codex R16-06);
 *  - SQLITE_DBCONFIG_DEFENSIVE, TRUSTED_SCHEMA = 0 (hàm có tác dụng phụ không chạy trong schema), không nạp extension,
 *    không ATTACH; mỗi ô tối đa 32 MiB (SQLITE_LIMIT_LENGTH) — đọc TỪNG ô một nên bộ nhớ đỉnh ≈ 1 ô + JSON ≤ 8 MiB;
 *  - progress handler gắn TRƯỚC truy vấn đầu tiên: ngân sách lệnh VM + hạn thời gian DÙNG CHUNG cho mọi truy vấn của
 *    một lời gọi, và token huỷ (atomic) từ luồng gọi (R16-05/R16-10). Đếm dòng không dùng count(*) trực tiếp (một lệnh
 *    VM duyệt cả B-tree, progress handler không cắt được) mà đếm qua truy vấn con LIMIT 100 001 — tối đa 100 000+;
 *  - chỉ liệt kê/đọc đối tượng type='table' (như gốc), tên bảng được kiểm có thật rồi mới trích dẫn "…" (nhân đôi ").
 *  - JSON luôn hợp lệ: UTF-8 hỏng -> U+FFFD, ký tự điều khiển -> \u00XX; văn bản dài bị cắt (không vỡ ký tự).
 * Test thật trên Linux với libsqlite3: tests/sqlitebrowse.c + tests/sqlitebrowse.py. */
#define _DEFAULT_SOURCE 1
#include "SQLiteBrowse.h"
#include <sqlite3.h>
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#ifndef O_CLOEXEC
#define O_CLOEXEC 0
#endif

#define MOC_SQL_TEXT_MAX   2000          /* byte văn bản tối đa mỗi ô hiển thị */
#define MOC_SQL_BLOB_HEX   16            /* số byte đầu của BLOB hiện dạng hex */
#define MOC_SQL_ROWS_MAX   500           /* trần dòng mỗi trang */
#define MOC_SQL_VM_KOPS    20000         /* x1000 lệnh VM mỗi LỜI GỌI (~20 triệu), chung mọi truy vấn của lời gọi */
#define MOC_SQL_DEADLINE   4000          /* ms mỗi lời gọi */
#define MOC_SQL_COUNT_CAP  100000        /* đếm dòng tối đa mỗi bảng (hơn -> "≥ 100 000") */
#define MOC_SQL_TABLES_MAX 10000         /* số bảng tối đa liệt kê */
#define MOC_SQL_CELL_MAX   (32 << 20)    /* SQLITE_LIMIT_LENGTH: ô lớn hơn -> lỗi "quá lớn" */
#define MOC_SQL_OUT_MAX    (8u << 20)    /* trần cứng JSON trả về (8 MiB) */
#define MOC_SQL_PAGE_SOFT  (4u << 20)    /* trần mềm một trang: đạt thì dừng trang sớm, "more" = còn dòng */

static int g_test_kops = 0, g_test_ms = 0, g_test_cell = 0;
void moc_sqlite_test_limits(int vm_kops, int deadline_ms){
    g_test_kops = vm_kops > 0 ? vm_kops : 0;
    g_test_ms = deadline_ms > 0 ? deadline_ms : 0;
}
void moc_sqlite_test_cell_max(int bytes){ g_test_cell = bytes > 0 ? bytes : 0; }
/* Chỉ để kiểm thử (R18-10): gọi đầu MỖI lần progress handler chạy — test biết chắc SQLite ĐANG chạy câu lệnh rồi mới
   huỷ (không phụ thuộc hẹn giờ). NULL = tắt (mặc định; app không bao giờ đặt). */
static void (*g_test_progress)(void *) = NULL;
static void *g_test_progress_ctx = NULL;
void moc_sqlite_test_on_progress(void (*cb)(void *ctx), void *ctx){ g_test_progress = cb; g_test_progress_ctx = ctx; }

struct MocSqlCancel { atomic_int flag; };
MocSqlCancel *moc_sqlite_cancel_new(void){
    MocSqlCancel *c = malloc(sizeof *c);
    if(c) atomic_init(&c->flag, 0);
    return c;
}
void moc_sqlite_cancel(MocSqlCancel *c){ if(c) atomic_store(&c->flag, 1); }
void moc_sqlite_cancel_free(MocSqlCancel *c){ free(c); }

/* ---------- bộ đệm JSON ---------- */
typedef struct { char *p; size_t n, cap; int bad; } Buf;   /* bad: 1 = thiếu bộ nhớ, 2 = vượt trần */

static void b_put(Buf *b, const char *s, size_t n){
    if(b->bad) return;
    if(b->n + n + 1 > MOC_SQL_OUT_MAX){ b->bad = 2; return; }
    if(b->n + n + 1 > b->cap){
        size_t c = b->cap ? b->cap : 1024;
        while(c < b->n + n + 1) c *= 2;
        char *q = realloc(b->p, c);
        if(!q){ b->bad = 1; return; }
        b->p = q; b->cap = c;
    }
    memcpy(b->p + b->n, s, n); b->n += n; b->p[b->n] = 0;
}
static void b_cstr(Buf *b, const char *s){ b_put(b, s, strlen(s)); }
static void b_fmt(Buf *b, const char *fmt, ...){
    char tmp[64]; va_list ap; va_start(ap, fmt);
    int k = vsnprintf(tmp, sizeof tmp, fmt, ap); va_end(ap);
    if(k > 0) b_put(b, tmp, (size_t)k < sizeof tmp ? (size_t)k : sizeof tmp - 1);
}

/* Độ dài chuỗi UTF-8 hợp lệ bắt đầu tại s (1..4), 0 nếu không hợp lệ (gồm overlong, surrogate, > U+10FFFF). */
static int utf8_len(const unsigned char *s, size_t avail){
    unsigned c = s[0];
    if(c < 0x80) return 1;
    int n; unsigned cp;
    if((c & 0xE0) == 0xC0){ n = 2; cp = c & 0x1F; }
    else if((c & 0xF0) == 0xE0){ n = 3; cp = c & 0x0F; }
    else if((c & 0xF8) == 0xF0){ n = 4; cp = c & 0x07; }
    else return 0;
    if((size_t)n > avail) return 0;
    for(int i = 1; i < n; i++){ if((s[i] & 0xC0) != 0x80) return 0; cp = (cp << 6) | (s[i] & 0x3F); }
    if((n == 2 && cp < 0x80) || (n == 3 && cp < 0x800) || (n == 4 && cp < 0x10000)) return 0;
    if(cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) return 0;
    return n;
}

/* Chuỗi JSON từ len byte bất kỳ; max = trần byte hiển thị (0 = không cắt). Ký tự được kiểm trên TOÀN bộ nguồn
   (R16-08): byte hỏng -> U+FFFD rồi đi tiếp; chỉ dừng khi một ký tự HỢP LỆ vắt qua mép cắt. Trả 1 nếu đã cắt. */
static int b_jstr(Buf *b, const unsigned char *s, size_t len, size_t max){
    size_t end = (max && len > max) ? max : len;
    int cut = end < len;
    b_put(b, "\"", 1);
    size_t i = 0;
    while(i < end){
        unsigned c = s[i];
        if(c == '"' || c == '\\'){ char e[2] = {'\\', (char)c}; b_put(b, e, 2); i++; continue; }
        if(c < 0x20){ b_fmt(b, "\\u%04x", c); i++; continue; }
        if(c < 0x80){ b_put(b, (const char*)s + i, 1); i++; continue; }
        int n = utf8_len(s + i, len - i);
        if(n == 0){ b_cstr(b, "\xEF\xBF\xBD"); i++; continue; }
        if(i + (size_t)n > end) break;
        b_put(b, (const char*)s + i, (size_t)n); i += (size_t)n;
    }
    b_put(b, "\"", 1);
    return cut;
}
static void b_jcstr(Buf *b, const char *s){ b_jstr(b, (const unsigned char*)(s ? s : ""), s ? strlen(s) : 0, 0); }

static char *b_done(Buf *b, char *err, size_t cap){
    if(b->bad){
        free(b->p);
        snprintf(err, cap, "%s", b->bad == 2 ? "kết quả quá lớn" : "thiếu bộ nhớ");
        return NULL;
    }
    return b->p ? b->p : strdup("");
}

/* ---------- mở CSDL ---------- */
typedef struct {
    sqlite3 *db;
    int ops, ops_max;            /* số lần progress handler (mỗi lần = 1000 lệnh VM) / trần */
    double deadline;             /* ms đồng hồ đơn điệu */
    MocSqlCancel *cancel;
    int why;                     /* lý do ngắt: 1 huỷ, 2 hết ngân sách lệnh, 3 hết giờ */
    int immutable;
} Conn;

static double now_ms(void){
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec * 1e3 + (double)t.tv_nsec / 1e6;
}
static int vm_guard(void *ud){
    Conn *c = ud;
    if(g_test_progress) g_test_progress(g_test_progress_ctx);
    if(c->cancel && atomic_load(&c->cancel->flag)){ c->why = 1; return 1; }
    if(++c->ops > c->ops_max){ c->why = 2; return 1; }
    if(now_ms() > c->deadline){ c->why = 3; return 1; }
    return 0;
}
/* Huỷ + hạn kiểm NGOÀI progress handler (trước khi mở, giữa các câu lệnh, mỗi dòng): câu lệnh ngắn có thể xong mà
   handler chưa được gọi lần nào (mỗi 1000 lệnh VM) — R17-06. Ngân sách lệnh VM chỉ đếm trong handler. */
static int conn_stop(Conn *c){
    if(c->cancel && atomic_load(&c->cancel->flag)){ c->why = 1; return 1; }
    if(now_ms() > c->deadline){ c->why = 3; return 1; }
    return 0;
}

static void seterr(Conn *c, char *err, size_t cap, const char *what, int rc){
    int prim = rc & 0xff;
    if(prim == SQLITE_INTERRUPT){      /* 3 nguyên nhân tách bạch (R17-11) */
        if(c && c->why == 1) snprintf(err, cap, "đã huỷ");
        else if(c && c->why == 2) snprintf(err, cap, "%s: truy vấn quá nặng (vượt ngân sách xử lý)", what);
        else snprintf(err, cap, "%s: quá thời gian cho phép (dữ liệu quá lớn)", what);
    }
    else if(prim == SQLITE_NOTADB) snprintf(err, cap, "%s: tệp không phải cơ sở dữ liệu SQLite", what);
    else if(prim == SQLITE_BUSY || prim == SQLITE_LOCKED)
        snprintf(err, cap, "%s: cơ sở dữ liệu đang bị khoá bởi tiến trình khác — thử lại sau", what);
    else if(prim == SQLITE_TOOBIG) snprintf(err, cap, "%s: có ô dữ liệu quá lớn (> 32 MiB) — không hiển thị được", what);
    else snprintf(err, cap, "%s: %s", what, c && c->db ? sqlite3_errmsg(c->db) : sqlite3_errstr(rc));
}

/* URI "file:" cho immutable=1: mã hoá %XX mọi byte ngoài [A-Za-z0-9/._~-]. */
static char *file_uri(const char *path){
    size_t n = strlen(path);
    char *u = malloc(n * 3 + 32);
    if(!u) return NULL;
    char *o = u; o += sprintf(o, "file:");
    for(const unsigned char *p = (const unsigned char*)path; *p; p++){
        unsigned c = *p;
        if((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || strchr("/._~-", (int)c))
            *o++ = (char)c;
        else o += sprintf(o, "%%%02X", c);
    }
    strcpy(o, "?mode=ro&immutable=1");
    return u;
}

static int harden(sqlite3 *db){
    int on = 0;
#ifdef SQLITE_DBCONFIG_DEFENSIVE
    sqlite3_db_config(db, SQLITE_DBCONFIG_DEFENSIVE, 1, &on);
#endif
#ifdef SQLITE_DBCONFIG_TRUSTED_SCHEMA
    sqlite3_db_config(db, SQLITE_DBCONFIG_TRUSTED_SCHEMA, 0, &on);
#endif
#ifdef SQLITE_DBCONFIG_ENABLE_LOAD_EXTENSION
    sqlite3_db_config(db, SQLITE_DBCONFIG_ENABLE_LOAD_EXTENSION, 0, &on);
#endif
    sqlite3_limit(db, SQLITE_LIMIT_LENGTH, g_test_cell ? g_test_cell : MOC_SQL_CELL_MAX);
    sqlite3_limit(db, SQLITE_LIMIT_ATTACHED, 0);
    sqlite3_busy_timeout(db, 200);
    /* Đọc thử: tệp không phải CSDL báo SQLITE_NOTADB ngay ở đây. */
    return sqlite3_exec(db, "SELECT count(*) FROM sqlite_master", NULL, NULL, NULL);
}

static int open_as(Conn *c, const char *name, int flags){
    int rc = sqlite3_open_v2(name, &c->db, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX | flags, NULL);
    if(rc == SQLITE_OK){
        sqlite3_progress_handler(c->db, 1000, vm_guard, c);    /* TRƯỚC truy vấn đầu tiên (R16-05) */
        rc = harden(c->db);
    }
    return rc;
}

static int open_db(Conn *c, const char *path, MocSqlCancel *cancel, char *err, size_t cap){
    memset(c, 0, sizeof *c);
    c->cancel = cancel;
    c->ops_max = g_test_kops ? g_test_kops : MOC_SQL_VM_KOPS;
    c->deadline = now_ms() + (g_test_ms ? g_test_ms : MOC_SQL_DEADLINE);
    if(!path || !*path){ snprintf(err, cap, "đường dẫn rỗng"); return 0; }
    if(conn_stop(c)){ seterr(c, err, cap, "mở cơ sở dữ liệu", SQLITE_INTERRUPT); return 0; }
    /* Kiểm tệp thường bằng stat (chỉ siêu dữ liệu), KHÔNG open/close: khoá POSIX gắn với tiến trình — đóng một fd bất kỳ
       của cùng tệp nhả luôn khoá mà kết nối SQLite khác trong app đang giữ (R17-01). FIFO/thiết bị bị loại trước khi
       SQLite mở; khe đổi tệp giữa stat và mở: xem FINAL-AUDIT §3d2. */
    struct stat st;
    if(stat(path, &st) != 0){ snprintf(err, cap, "mở tệp: %s", strerror(errno)); return 0; }
    if(!S_ISREG(st.st_mode)){ snprintf(err, cap, "không phải tệp thường"); return 0; }

    int rc = open_as(c, path, 0);
    int prim = rc & 0xff;
    if(prim == SQLITE_CANTOPEN || prim == SQLITE_READONLY){
        /* WAL trong thư mục không ghi được (không tạo được -shm)… -> bất biến, BÁO cho bên gọi. */
        sqlite3_close(c->db); c->db = NULL;
        char *uri = file_uri(path);
        if(!uri){ snprintf(err, cap, "thiếu bộ nhớ"); return 0; }
        rc = open_as(c, uri, SQLITE_OPEN_URI);
        free(uri);
        if(rc == SQLITE_OK) c->immutable = 1;
    }
    if(rc != SQLITE_OK){
        seterr(c, err, cap, "mở cơ sở dữ liệu", rc);
        sqlite3_close(c->db); c->db = NULL;
        return 0;
    }
    return 1;
}
static void close_db(Conn *c){ if(c->db) sqlite3_close(c->db); c->db = NULL; }

/* Bảng có thật (type='table')? */
static int table_exists(Conn *c, const char *table, int *rc_out){
    sqlite3_stmt *st = NULL; int found = 0;
    int rc = sqlite3_prepare_v2(c->db, "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?1", -1, &st, NULL);
    if(rc == SQLITE_OK){
        sqlite3_bind_text(st, 1, table, -1, SQLITE_TRANSIENT);
        rc = sqlite3_step(st);
        found = rc == SQLITE_ROW;
        if(rc == SQLITE_ROW || rc == SQLITE_DONE) rc = SQLITE_OK;
    }
    sqlite3_finalize(st);
    *rc_out = rc;
    return found;
}
/* "tên" với " nhân đôi. */
static char *quote_ident(const char *name){
    size_t n = strlen(name), q = 0;
    for(const char *p = name; *p; p++) if(*p == '"') q++;
    char *o = malloc(n + q + 3);
    if(!o) return NULL;
    char *w = o; *w++ = '"';
    for(const char *p = name; *p; p++){ if(*p == '"') *w++ = '"'; *w++ = *p; }
    *w++ = '"'; *w = 0;
    return o;
}
/* sql = mẫu printf với đúng một %s nhận tên bảng đã trích dẫn. */
static char *sql_for(const char *fmt, const char *table){
    char *q = quote_ident(table);
    if(!q) return NULL;
    size_t len = strlen(fmt) + strlen(q) + 16;
    char *sql = malloc(len);
    if(sql) snprintf(sql, len, fmt, q);
    free(q);
    return sql;
}
/* Mở + kiểm bảng: 1 = sẵn sàng; 0 = đã ghi lỗi (CSDL đã đóng). */
static int open_table(Conn *c, const char *path, const char *table, MocSqlCancel *cancel, char *err, size_t cap){
    if(!table){ snprintf(err, cap, "thiếu tên bảng"); return 0; }
    if(!open_db(c, path, cancel, err, cap)) return 0;
    int rc;
    if(!table_exists(c, table, &rc)){
        if(rc != SQLITE_OK) seterr(c, err, cap, "đọc bảng", rc);
        else snprintf(err, cap, "không có bảng này");
        close_db(c);
        return 0;
    }
    return 1;
}

/* Đếm có chặn (R16-05): truy vấn con LIMIT không bị làm phẳng với truy vấn gộp ngoài -> mỗi dòng là lệnh VM, progress
   handler (ngân sách/hạn/huỷ) cắt được. *rows = số dòng (≤ MOC_SQL_COUNT_CAP + 1). */
static int bounded_count(Conn *c, const char *table, long long *rows){
    char fmt[96];
    snprintf(fmt, sizeof fmt, "SELECT count(*) FROM (SELECT 1 FROM %%s LIMIT %d)", MOC_SQL_COUNT_CAP + 1);
    char *sql = sql_for(fmt, table);
    if(!sql) return SQLITE_NOMEM;
    sqlite3_stmt *cs = NULL;
    int rc = sqlite3_prepare_v2(c->db, sql, -1, &cs, NULL);
    free(sql);
    if(rc == SQLITE_OK){
        rc = sqlite3_step(cs);
        if(rc == SQLITE_ROW){ *rows = sqlite3_column_int64(cs, 0); rc = SQLITE_OK; }
    }
    sqlite3_finalize(cs);
    return rc & 0xff;
}

/* ---------- API ---------- */
/* err NULL -> ghi vào bộ đệm tạm (không crash); lời gọi đúng luôn truyền bộ đệm. */
#define MOC_ERRBUF char moc_errtmp[1]; if(!err || !errcap){ err = moc_errtmp; errcap = sizeof moc_errtmp; }

char *moc_sqlite_tables(const char *path, int counts, MocSqlCancel *cancel, char *err, size_t errcap){
    MOC_ERRBUF
    Conn c; if(!open_db(&c, path, cancel, err, errcap)) return NULL;
    /* 1) Tên bảng — câu liệt kê chạy XONG rồi mới đếm: hết hạn khi đang đếm không làm hỏng danh sách. */
    char **names = NULL; size_t nn = 0, cap = 0;
    sqlite3_stmt *st = NULL;
    int rc = sqlite3_prepare_v2(c.db, "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name", -1, &st, NULL);
    int oom = 0;
    if(rc == SQLITE_OK){
        while((rc = sqlite3_step(st)) == SQLITE_ROW && nn < MOC_SQL_TABLES_MAX){
            const char *name = (const char*)sqlite3_column_text(st, 0);
            if(!name) continue;
            if(nn == cap){
                size_t nc = cap ? cap * 2 : 64;
                char **q = realloc(names, nc * sizeof *q);
                if(!q){ oom = 1; break; }
                names = q; cap = nc;
            }
            if(!(names[nn] = strdup(name))){ oom = 1; break; }
            nn++;
        }
        if(rc == SQLITE_ROW) rc = SQLITE_DONE;    /* dừng ở trần số bảng / thiếu bộ nhớ (xử lý dưới) */
    }
    sqlite3_finalize(st);
    Buf b = {0};
    if(oom) b.bad = 1;
    else if(rc != SQLITE_DONE) seterr(&c, err, errcap, "đọc danh sách bảng", rc);
    else {
        /* 2) JSON + đếm có chặn: hết ngân sách/hạn -> các bảng còn lại "không rõ" (-1); huỷ -> lỗi "đã huỷ". */
        int counting = counts != 0;
        b_cstr(&b, "{\"tables\":[");
        for(size_t k = 0; k < nn && !b.bad; k++){
            long long rows = -1; int atleast = 0;
            if(counting && conn_stop(&c)){      /* bảng nhỏ không gọi handler: kiểm huỷ/hạn giữa các bảng */
                if(c.why == 1){ rc = SQLITE_INTERRUPT; break; }
                counting = 0;
            }
            if(counting){
                int r = bounded_count(&c, names[k], &rows);
                if(r == SQLITE_INTERRUPT){
                    if(c.why == 1){ rc = SQLITE_INTERRUPT; break; }
                    counting = 0;
                }
                if(r != SQLITE_OK) rows = -1;
                if(rows > MOC_SQL_COUNT_CAP){ rows = MOC_SQL_COUNT_CAP; atleast = 1; }
            }
            if(k) b_put(&b, ",", 1);
            b_cstr(&b, "{\"name\":"); b_jcstr(&b, names[k]);
            b_fmt(&b, ",\"rows\":%lld,\"atleast\":%d}", rows, atleast);
        }
        if(rc == SQLITE_INTERRUPT) seterr(&c, err, errcap, "đếm dòng", rc);
        else b_fmt(&b, "],\"immutable\":%d}", c.immutable);
    }
    for(size_t k = 0; k < nn; k++) free(names[k]);
    free(names);
    close_db(&c);
    if(rc != SQLITE_DONE && !oom){ free(b.p); return NULL; }
    return b_done(&b, err, errcap);
}

char *moc_sqlite_columns(const char *path, const char *table, MocSqlCancel *cancel, char *err, size_t errcap){
    MOC_ERRBUF
    Conn c; if(!open_table(&c, path, table, cancel, err, errcap)) return NULL;
    /* table_xinfo (SQLite ≥ 3.26) có cả cột sinh như SELECT * (R16-07); hidden: 0 thường, 1 ẩn (bảng ảo — không có
       trong SELECT *), 2 sinh ảo, 3 sinh lưu. Không có -> table_info. */
    int xinfo = 1;
    char *sql = sql_for("PRAGMA table_xinfo(%s)", table);
    sqlite3_stmt *st = NULL;
    int rc = sql ? sqlite3_prepare_v2(c.db, sql, -1, &st, NULL) : SQLITE_NOMEM;
    free(sql);
    /* PRAGMA lạ có thể chuẩn bị thành công mà không trả cột nào (R17-07): đủ 7 cột mới là table_xinfo thật. Chỉ lùi
       về table_info khi lỗi CÚ PHÁP/không hỗ trợ — huỷ/thiếu bộ nhớ/khoá giữ nguyên lỗi. */
    if(rc == SQLITE_OK && sqlite3_column_count(st) < 7){ sqlite3_finalize(st); st = NULL; rc = SQLITE_ERROR; }
    if((rc & 0xff) == SQLITE_ERROR){
        xinfo = 0;
        sql = sql_for("PRAGMA table_info(%s)", table);
        rc = sql ? sqlite3_prepare_v2(c.db, sql, -1, &st, NULL) : SQLITE_NOMEM;
        free(sql);
    }
    if(rc != SQLITE_OK){ seterr(&c, err, errcap, "đọc cột", rc); sqlite3_finalize(st); close_db(&c); return NULL; }
    Buf b = {0};
    b_cstr(&b, "{\"columns\":[");
    int first = 1;
    /* cid, name, type, notnull, dflt_value, pk (, hidden) */
    while((rc = sqlite3_step(st)) == SQLITE_ROW){
        int hidden = xinfo && sqlite3_column_count(st) > 6 ? (int)sqlite3_column_int64(st, 6) : 0;
        if(hidden == 1) continue;
        if(!first) b_put(&b, ",", 1);
        first = 0;
        b_cstr(&b, "{\"name\":"); b_jcstr(&b, (const char*)sqlite3_column_text(st, 1));
        b_cstr(&b, ",\"type\":"); b_jcstr(&b, (const char*)sqlite3_column_text(st, 2));
        b_fmt(&b, ",\"notnull\":%d,\"pk\":%d,\"generated\":%d}", (int)sqlite3_column_int64(st, 3),
              (int)sqlite3_column_int64(st, 5), hidden >= 2);
    }
    sqlite3_finalize(st);
    if(rc != SQLITE_DONE){ free(b.p); seterr(&c, err, errcap, "đọc cột", rc); close_db(&c); return NULL; }
    b_fmt(&b, "],\"immutable\":%d}", c.immutable);
    close_db(&c);
    return b_done(&b, err, errcap);
}

static void put_cell(Buf *b, sqlite3_stmt *st, int i){
    switch(sqlite3_column_type(st, i)){
    case SQLITE_NULL: b_cstr(b, "null"); break;
    case SQLITE_INTEGER: b_fmt(b, "[\"i\",\"%lld\"]", (long long)sqlite3_column_int64(st, i)); break;
    case SQLITE_FLOAT: {                                                     /* shortest form that reads back exactly: 19.99, not 19.989999999999998 */
        double v = sqlite3_column_double(st, i); char t[40]; int d = 15;
        do snprintf(t, sizeof t, "%.*g", d, v); while(strtod(t, NULL) != v && ++d <= 17);
        if(!t[strcspn(t, ".eni")]) strcat(t, ".0");                             /* as SQLite: whole reals keep ".0" */
        b_fmt(b, "[\"r\",\"%s\"]", t); break;
    }
    case SQLITE_BLOB: {
        const unsigned char *p = sqlite3_column_blob(st, i);
        int n = sqlite3_column_bytes(st, i);
        b_fmt(b, "[\"b\",\"%d\",\"", n);
        for(int k = 0; p && k < n && k < MOC_SQL_BLOB_HEX; k++) b_fmt(b, "%02x", p[k]);
        b_cstr(b, "\"]");
        break;
    }
    default: {   /* SQLITE_TEXT */
        const unsigned char *p = sqlite3_column_text(st, i);
        int n = sqlite3_column_bytes(st, i);
        b_cstr(b, "[\"t\",");
        int cut = b_jstr(b, p ? p : (const unsigned char*)"", p && n > 0 ? (size_t)n : 0, MOC_SQL_TEXT_MAX);
        b_cstr(b, cut ? ",1]" : "]");
    }
    }
}

char *moc_sqlite_rows(const char *path, const char *table, long long offset, int limit, MocSqlCancel *cancel,
                      char *err, size_t errcap){
    MOC_ERRBUF
    if(offset < 0) offset = 0;
    if(limit < 1) limit = 1;
    if(limit > MOC_SQL_ROWS_MAX) limit = MOC_SQL_ROWS_MAX;
    Conn c; if(!open_table(&c, path, table, cancel, err, errcap)) return NULL;
    char *sql = sql_for("SELECT * FROM %s LIMIT ?1 OFFSET ?2", table);
    if(!sql){ snprintf(err, errcap, "thiếu bộ nhớ"); close_db(&c); return NULL; }
    sqlite3_stmt *st = NULL;
    int rc = sqlite3_prepare_v2(c.db, sql, -1, &st, NULL);
    free(sql);
    if(rc != SQLITE_OK){ seterr(&c, err, errcap, "đọc dòng", rc); close_db(&c); return NULL; }
    sqlite3_bind_int64(st, 1, (sqlite3_int64)limit + 1);       /* +1: biết còn trang sau */
    sqlite3_bind_int64(st, 2, (sqlite3_int64)offset);
    Buf b = {0};
    int ncol = sqlite3_column_count(st);
    b_cstr(&b, "{\"columns\":[");
    for(int i = 0; i < ncol; i++){ if(i) b_put(&b, ",", 1); b_jcstr(&b, sqlite3_column_name(st, i)); }
    b_cstr(&b, "],\"rows\":[");
    int n = 0, more = 0, huge = 0;
    while(!b.bad && (rc = sqlite3_step(st)) == SQLITE_ROW){
        /* Đã bước sang dòng kế: dừng nếu đủ limit HOẶC trang đã quá trần mềm. */
        if(n == limit || (n > 0 && b.n >= MOC_SQL_PAGE_SOFT)){ more = 1; break; }
        if(conn_stop(&c)){ rc = SQLITE_INTERRUPT; break; }      /* huỷ/hạn kiểm mỗi dòng (R17-06) */
        size_t mark = b.n;
        if(n) b_put(&b, ",", 1);
        b_put(&b, "[", 1);
        for(int i = 0; i < ncol; i++){ if(i) b_put(&b, ",", 1); put_cell(&b, st, i); }
        b_put(&b, "]", 1);
        /* Dòng này không vừa trần cứng (chừa 64 byte cho phần đóng): trả các dòng TRƯỚC nó (R16-09). */
        if(b.bad == 2 || (!b.bad && b.n + 64 > MOC_SQL_OUT_MAX)){
            if(n == 0){ huge = 1; break; }
            b.bad = 0; b.n = mark; b.p[b.n] = 0; more = 1; break;
        }
        n++;
    }
    sqlite3_finalize(st);
    /* Lỗi SAU khi đã có dòng: giữ các dòng đã đọc + more — trang sau báo lỗi đúng chỗ. Huỷ và thiếu bộ nhớ vẫn là lỗi.
       - lỗi ở dòng NHÌN TRƯỚC (đã đủ limit dòng — vd. ô quá lớn, R17-10): trang ĐẦY ĐỦ, không cảnh báo;
       - trang dừng GIỮA CHỪNG (n < limit: ô quá lớn, hết hạn/ngân sách, tệp hỏng/I-O…): kèm "warning" = nguyên nhân,
         trình xem hiện rõ trang chưa đủ — không im lặng che lỗi thật (R18-09). */
    char warn[256] = {0};
    if(!more && !huge && !b.bad && n > 0 && rc != SQLITE_DONE
       && !((rc & 0xff) == SQLITE_INTERRUPT && c.why == 1) && (rc & 0xff) != SQLITE_NOMEM){
        more = 1;
        if(n < limit) seterr(&c, warn, sizeof warn, "đọc dòng", rc);
    }
    if(huge){ free(b.p); snprintf(err, errcap, "đọc dòng: một dòng quá lớn để hiển thị (JSON > 8 MiB)"); close_db(&c); return NULL; }
    if(!b.bad && !more && rc != SQLITE_DONE){ free(b.p); seterr(&c, err, errcap, "đọc dòng", rc); close_db(&c); return NULL; }
    b_put(&b, "],", 2);
    if(warn[0]){ b_cstr(&b, "\"warning\":"); b_jcstr(&b, warn); b_put(&b, ",", 1); }
    b_fmt(&b, "\"more\":%s,\"immutable\":%d}", more ? "true" : "false", c.immutable);
    close_db(&c);
    return b_done(&b, err, errcap);
}

void moc_sqlite_free(char *json){ free(json); }
