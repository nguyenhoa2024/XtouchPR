#include <stddef.h>
#include "SQLiteBrowse.h"   /* trình xem SQLite chỉ đọc (SQLiteBrowser.swift) */
int moc_run(const char *code, const char *input, char *out, size_t capacity);
int moc_check_syntax(const char *code, char *out, size_t capacity);
int moc_auto_run(const char *code, char *out, size_t capacity);
// Như moc_auto_run + tham số khởi chạy (JSON, có thể NULL) và cờ "chạy từ app" cho utils.launch_args/is_launch_via_app.
int moc_auto_run_ex(const char *code, const char *launch_json, int via_app, char *out, size_t capacity);
// Phiên gỡ lỗi từ xa (/api/script/<p>/debug): như moc_auto_run_ex + LuaPanda kết nối ngược tới host:port (trình gỡ lỗi
// LuaPanda/VS Code); chunkname "@<đường dẫn script>" để khớp điểm dừng. Xem docs/DEBUGGER.md.
int moc_auto_run_debug(const char *code, const char *launch_json, int via_app, const char *chunkname,
                       const char *host, int port, char *out, size_t capacity);
/* Entitlements đã ký trong chữ ký code của Mach-O (iOS/EntitlementReader.c). */
long moc_read_signed_entitlements(const char *path, char *out, size_t cap);
// Phiên bản OpenCV liên kết trong bản build (CvBridge.mm), NULL nếu là bản stub.
const char *moc_cv_version(void);
