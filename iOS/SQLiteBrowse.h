#ifndef MOC_SQLITE_BROWSE_H
#define MOC_SQLITE_BROWSE_H
#include <stddef.h>

/* Trình xem SQLite CHỈ ĐỌC — tương đương "SQLite Database" của XXTExplorer gốc (XXTESQLiteDatabaseManager: liệt kê
   bảng qua sqlite_master, cột qua PRAGMA table_info, xem dòng). Mỗi lời gọi mở/đóng CSDL riêng (không giữ trạng thái).
   Trả chuỗi JSON UTF-8 hợp lệ (malloc — giải phóng bằng moc_sqlite_free) hoặc NULL + thông báo lỗi trong err.

   moc_sqlite_tables  -> {"tables":[{"name":"t","rows":N,"atleast":0|1}],"immutable":0|1}
                         counts = 0: chỉ tên (rows = -1, nhanh); counts = 1: đếm có chặn — tối đa 100 000 dòng mỗi bảng
                         (atleast = 1: "≥ N"), chung một hạn thời gian/ngân sách; hết hạn -> rows = -1 (không rõ).
   moc_sqlite_columns -> {"columns":[{"name":"c","type":"TEXT","pk":0,"notnull":0,"generated":0}],"immutable":0|1}
                         (PRAGMA table_xinfo: có cả cột sinh — khớp các cột của SELECT *)
   moc_sqlite_rows    -> {"columns":["a","b"],"rows":[[cell,…],…],"more":true|false,"immutable":0|1}
                         cell = null | ["i","42"] | ["r","1.5"] | ["t","văn bản"(,1 nếu bị cắt)] | ["b","N","hex 16 byte đầu"]
                         trang có thể NGẮN hơn limit khi đạt trần 4 MiB (hoặc dòng kế không vừa trần cứng 8 MiB) —
                         bên gọi lật trang theo số dòng thực nhận.
   immutable = 1: CSDL chỉ mở được ở chế độ bất biến (thư mục không ghi được, không tạo được -shm) — dữ liệu WAL chưa
   gộp có thể không thấy; giao diện phải báo.

   cancel (có thể NULL): moc_sqlite_cancel_new() -> moc_sqlite_cancel() từ luồng bất kỳ ngắt truy vấn đang chạy
   (lời gọi trả NULL, err "đã huỷ"); giải phóng bằng moc_sqlite_cancel_free() khi KHÔNG còn lời gọi nào dùng nó. */
typedef struct MocSqlCancel MocSqlCancel;
MocSqlCancel *moc_sqlite_cancel_new(void);
void  moc_sqlite_cancel(MocSqlCancel *c);
void  moc_sqlite_cancel_free(MocSqlCancel *c);

char *moc_sqlite_tables(const char *path, int counts, MocSqlCancel *cancel, char *err, size_t errcap);
char *moc_sqlite_columns(const char *path, const char *table, MocSqlCancel *cancel, char *err, size_t errcap);
char *moc_sqlite_rows(const char *path, const char *table, long long offset, int limit, MocSqlCancel *cancel,
                      char *err, size_t errcap);
void  moc_sqlite_free(char *json);

/* CHỈ cho test: thu nhỏ ngân sách (x1000 lệnh VM) / hạn thời gian (ms) của mọi lời gọi sau đó; 0 = mặc định. */
void  moc_sqlite_test_limits(int vm_kops, int deadline_ms);
/* CHỈ cho test: trần độ dài một ô (SQLITE_LIMIT_LENGTH, byte) thay 32 MiB; 0 = mặc định. */
void  moc_sqlite_test_cell_max(int bytes);
/* Chỉ để kiểm thử: cb(ctx) chạy đầu mỗi lần progress handler (mỗi ~1000 lệnh VM) — huỷ giữa chừng tất định. NULL = tắt. */
void  moc_sqlite_test_on_progress(void (*cb)(void *ctx), void *ctx);

#endif
