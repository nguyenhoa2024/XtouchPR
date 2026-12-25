#include <sys/types.h>
#include "../Shared/FrameShare.h"
#include <stddef.h>
#include <stdint.h>
#include "SystemControl.h"
#include "RespringWatch.h"
#include "Service.h"
#include "RootHelper.h"
int moc_fs_take(const char *path, const char *home);            /* gives what belongs to root inside `home` to the app: the folders down to `path`, and `path` with its content. 1 = done */
int moc_fs_remove(const char *path, int keep, char *at);     /* Lua/mocroot.h: a whole folder (keep 1: only what is inside), with the root helper when needed. 0 or errno; at: 1024 bytes or NULL */
/* The same for the file list of the whole device (iOS/RootBrowser.swift). list: records as in Lua/moctree.h, free(). */
int moc_fs_list(const char *path, int depth, size_t limit, char **records, size_t *size);
int moc_fs_copy(const char *from, const char *to, int file);
int moc_fs_attr(const char *path, int what, mode_t mode, uid_t uid, gid_t gid, char *at);     /* what: 1 rights, 2 owner; everything inside too */
void moc_fs_forget(void);                                     /* takes those copies away */
const char *moc_fs_readable(const char *path, char *buf);     /* the path, or that of a private copy when the application may not read it. buf: 4096 bytes */
int mp_chmod(const char *path, mode_t mode); int mp_chown(const char *path, uid_t uid, gid_t gid); int mp_rename(const char *from, const char *to);
int moc_fs_kind(const char *path, int follow);                /* Lua/mocroot.h: the type bits of st_mode, with the root helper where the app may not look; -1 and errno when nothing is there */
#include "LaunchClock.h"
#include "CompatSystem.h"
#include "CompatInput.h"
#include "RootSystem.h"
#include "VpnControl.h"
#include "NetConfig.h"
#include "LocationSim.h"
#include "ScriptUIApp.h"
#include "TessBridge.h"
#include "SQLiteBrowse.h"   /* trình xem SQLite chỉ đọc (SQLiteBrowser.swift) */
int moc_run(const char *code, const char *input, char *out, size_t capacity);
int moc_check_syntax(const char *code, char *out, size_t capacity);
int moc_check_syntax_n(const char *code, size_t n, char *out, size_t capacity);
int moc_auto_run(const char *code, char *out, size_t capacity);
// Như moc_auto_run + tham số khởi chạy (JSON, có thể NULL) và cờ "chạy từ app" cho utils.launch_args/is_launch_via_app.
/* Prepares the engine, so that the first script starts as fast as the later ones. Off the main thread. */
void moc_auto_warm(void);
int moc_auto_run_ex(const char *code, const char *launch_json, int via_app, char *out, size_t capacity);
// Phiên gỡ lỗi từ xa (/api/script/<p>/debug): như moc_auto_run_ex + LuaPanda kết nối ngược tới host:port (trình gỡ lỗi
// LuaPanda/VS Code); chunkname "@<đường dẫn script>" để khớp điểm dừng. Xem docs/DEBUGGER.md.
int moc_auto_run_debug(const char *code, const char *launch_json, int via_app, const char *chunkname,
                       const char *host, int port, char *out, size_t capacity);
// /api/proc-value|proc-queue|proc-dict (docs/PROC-API.md). Trả văn bản (free()): *status 200 -> JSON; khác -> lý do ngắn. Luồng bất kỳ.
char *moc_proc_api(const char *kind, const char *op, const char *body, size_t n, int *status);
// Gói XPP / giao diện XUI (docs/XPP-XUI-SPEC.md). set_context: tệp script + thư mục gói của LẦN CHẠY KẾ TIẾP (NULL = không có).
void moc_auto_set_context(const char *script, const char *bundle);
// rc 3 do os.restart(<đường dẫn>): 0 + đường dẫn cần chạy; khác 0 = chạy lại chính script. Gọi ngay sau moc_auto_run*, cùng luồng.
int moc_auto_restart_target(char *out, size_t cap);
// JSON (free()) của tài liệu .xui / Info.lua trong gói; NULL + err khi lỗi. Gọi được từ luồng nền, cả khi script đang chạy.
char *moc_xui_document(const char *bundle, const char *file, const char *home, const char *langs, char *err, size_t cap);
char *moc_xpp_info(const char *bundle, char *err, size_t cap);
// .snippet (bundle NULL/"" = tệp ngoài gói, file là đường dẫn đầy đủ).
char *moc_snippet_info(const char *bundle, const char *file, const char *home, const char *langs, char *err, size_t cap);
char *moc_snippet_run(const char *bundle, const char *file, const char *args_json, const char *home, const char *langs, char *err, size_t cap);
// Khoá chung cho đọc-sửa-ghi uicfg/<phân vùng>.plist (engine và giao diện Swift). Không đệ quy.
void moc_xui_lock(void);
void moc_xui_unlock(void);
// Host đặt một mục của từ điển tiến trình (proc_get/proc_take trong script), vd. "spawn_args". 0 = OK.
int moc_proc_set(const char *key, const char *value);
int moc_proc_exchange(const char *key, const char *value, char **old, size_t *old_n);   /* như trên, *old = giá trị cũ (free()) hoặc NULL */
// Đọc tệp ZIP qua backend minizip-ng (iOS/ZipBackend.c). 0 = OK; buf của _read: free(). close(h, 1) = bỏ handle.
int moc_host_zip_open2(const char *path, int flags, const char *password, int aes, void **out_handle);
/* Như open2 trên fd đã mở; luôn nhận quyền sở hữu fd. */
int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out_handle);
int moc_host_zip_count(void *h, int *out_count);
int moc_host_zip_entry_name(void *h, int idx, char *out, size_t cap);
int moc_host_zip_entry_size(void *h, int idx, long *out_size);
int moc_host_zip_read(void *h, int idx, unsigned char **out, size_t *outlen);
int moc_host_zip_add(void *h, const char *name, const unsigned char *data, size_t len);
int moc_host_zip_close(void *h, int discard);
#include "ZipStream.h"
// Kho proc_* cho route /proc_* của Web Control. Chuỗi trả về: free(); NULL = không có. push trả kích thước (0 = thất bại).
char *moc_proc_get_copy(const char *key, size_t *n);
size_t moc_proc_queue_push(const char *key, const char *value);
/* A sleeping script looks around at once: call it after the flags for Stop and Pause have changed (Lua/compat/ffi_lock.c). Any thread. */
void moc_nap_end(void);
/* 1: Stop or Pause was pressed, the running script looks after every C function, not once in 2000 instructions. 0: goes on after a pause. Any thread. */
void moc_auto_hurry(int on);
char *moc_proc_queue_pop(const char *key, size_t *n);
/* Entitlements đã ký trong chữ ký code của Mach-O (iOS/EntitlementReader.c). */
long moc_read_signed_entitlements(const char *path, char *out, size_t cap);
// Phiên bản OpenCV liên kết trong bản dựng (CvBridge.mm); NULL = bản dựng không có OpenCV, cv.* chạy bằng iOS/CvFallback.h.
const char *moc_cv_version(void);
// Phiên bản ONNX Runtime liên kết trong bản dựng (iOS/OrtBridge.h); NULL = không có, onnxruntime.session trả nil + lý do.
const char *moc_ort_version(void);
// The same for Paddle Lite (iOS/PaddleBridge.cpp).
const char *moc_paddle_version(void);

/* CoreML (iOS/ModelBridge.h <-> iOS/CoreMLHost.swift). Một giá trị vào hoặc ra của mô hình; con trỏ chỉ có hiệu lực trong lời gọi. */
enum { MOC_ML_INT = 1, MOC_ML_DOUBLE, MOC_ML_STRING, MOC_ML_TENSOR, MOC_ML_IMAGE, MOC_ML_DICT, MOC_ML_RECORDS };   /* DICT: JSON {"key":"string"|"int64","items":[[khoá, số], …]}; RECORDS: JSON kết quả Vision */
typedef struct {
    const char *name; int kind;
    int type, rank; const int64_t *shape; int64_t count;    /* tensor: type 0 int32, 1 float32, 2 float16, 3 double; data liền mạch theo thứ tự hàng trước */
    int width, height; const void *data;                    /* ảnh: RGBA8888 không nhân sẵn alpha */
    int64_t integer; double number; const char *text;
} MocFeature;
void moc_ml_emit(void *sink, int item, const MocFeature *feature, const int64_t *strides);
