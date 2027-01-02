#define _DEFAULT_SOURCE 1
#include "Bridge.h"
#include "ShapeCore.h"
#include "FindImage.h"
#include "ColorFind.h"
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <errno.h>
#include <stdint.h>
#include <math.h>
#include <sys/stat.h>
#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif
#include <dirent.h>
#ifdef _WIN32
#include <windows.h>
static void moc_usleep(long us){ Sleep((DWORD)(us/1000)); }
#else
#include <unistd.h>
#include <sys/statvfs.h>
#include <sys/utsname.h>
#include <limits.h>
#include <strings.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <pthread.h>
#ifdef __APPLE__
#include <pthread/qos.h>
#endif
#include <utime.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <fnmatch.h>
#include <sys/times.h>
#include <fcntl.h>
#include <stdatomic.h>
#ifdef __APPLE__
#include <sys/sysctl.h>
#endif
#include "mocpath.h"       /* hard-coded original paths: must come after every system header */
#include "mocroot.h"
extern void moc_root_begin(void) __attribute__((weak));      /* iOS/RootHelper.c */
#ifndef PATH_MAX
#define PATH_MAX 4096
#endif
extern int moc_lock_sleep(long us);        /* Lua/compat/ffi_lock.h: callbacks of the script on other threads run while it sleeps */
extern void moc_nap(long us), moc_nap_end(void);                /* Lua/compat/ffi_lock.h: ends early, at most 100 ms */
extern int moc_lua_hurry;                                       /* Lua/lmochook.c: look for Stop after every C function */
extern void moc_lua_hurried(lua_State *L);
extern int (*moc_lua_hurries)(lua_State *L);
#define STOP_LOOK(L) do { if(__atomic_load_n(&moc_lua_hurry, __ATOMIC_RELAXED)) moc_lua_hurried(L); } while(0)     /* inside a loop that runs under lua_pcall or owns nothing */
void moc_auto_hurry(int on){ __atomic_store_n(&moc_lua_hurry, on ? 1 : 0, __ATOMIC_RELAXED); }
static void moc_usleep(long us){ if(!moc_lock_sleep(us)) moc_nap(us); }
#endif

// Engine tự động hóa của Moc. KHÔNG dùng chung với sandbox văn bản (moc_run).
// Phần thuật toán ảnh (color/find_color/is_colors/find_image) là C thuần, chạy trên buffer RGBA
// do host cấp -> test được trên Linux. Phần đặc quyền (chụp màn hình, HID, OCR) là host hook,
// backend thật nằm ở HID.c / Automation.swift và cần quyền nền tảng (xem docs/PERMISSIONS.md).
//
// phase: 0=down, 1=move, 2=up. Toạ độ pixel theo màn hình thật.
extern void moc_hid_touch(int phase, int finger, double x, double y);
extern void moc_hid_touch_force(int phase, int finger, double x, double y, double pressure) __attribute__((weak));
extern void moc_hid_touch_full(int phase, int finger, double x, double y, double pressure, double twist) __attribute__((weak));
extern void moc_hid_key(const char *name, int down);
// APPLE/PRIVATE — READY-PENDING-PERMISSION: kiến trúc + binding sẵn, cần entitlement Apple được hỗ trợ
// + host impl (chưa có) -> WEAK: thiếu symbol thì binding trả lỗi RÕ RÀNG (không giả thành công, không bỏ API).
extern int  moc_hid_type(const char *utf8, int shift_ms) __attribute__((weak));
extern int  moc_hid_send_text(const char *utf8) __attribute__((weak));          // IME/HID: bơm chuỗi văn bản
extern int  moc_hid_show_pose(int on) __attribute__((weak));                    // overlay điểm chạm (gỡ lỗi)
extern void moc_host_pose_touch(int phase, int finger, double x, double y) __attribute__((weak)); // báo điểm chạm cho overlay
/* HID.c (iOS): 1 nếu client HID resolve được (cần entitlement); tên phím có hỗ trợ không. Linux: NULL. */
extern int  moc_hid_available(void) __attribute__((weak));
extern void moc_hid_prepare(void) __attribute__((weak));                         // makes the HID client ready on a thread of its own; returns at once
extern int  moc_hid_key_known(const char *name) __attribute__((weak));
/* ---- Permission Manager (thống nhất) — host: iOS/PermissionManager.swift (weak -> NULL trên Linux).
   Trả quyền RUNTIME: user-permission qua authorization-status API chính thức; entitlement qua
   chữ ký code của binary đang chạy (iOS/EntitlementReader.c — entitlement ĐÃ KÝ, KHÔNG đọc
   Entitlements.plist nguồn; SecTask* không thuộc SDK iOS công khai). Giá trị trả: enum MOC_PERM_* bên dưới; -1 nếu capability lạ. */
extern int  moc_host_perm_status(const char *cap) __attribute__((weak));
extern int  moc_host_perm_request(const char *cap) __attribute__((weak));       // chặn tới khi user trả lời; trả MOC_PERM_*
extern void moc_host_log(const char *msg);
extern void moc_host_toast(const char *msg);
extern int  moc_host_should_stop(void);
/* Running register_atexit handlers, or final __gc after Stop (until this monotonic time, 0 = no): Stop is ignored meanwhile, then cut. */
static double g_grace_end = 0;
static double run_clock(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return (double)t.tv_sec + t.tv_nsec/1e9; }
extern int moc_lock_ending(void);          /* Lua/compat/ffi_lock.h: the script is over, its last callbacks have to end */
extern int moc_std_forked; extern volatile int moc_std_sigflag; extern void moc_std_sigrun(lua_State *L);      /* Lua/compat/std_proc.c: a child of posix.fork must not call the host */
static int stop_now(void){ if(moc_std_forked) return 0; return g_grace_end > 0 ? run_clock() > g_grace_end : moc_host_should_stop() || moc_lock_ending(); }
/* Dừng/exit/restart (R13-02): ctl_escalate bật hook mỗi lời gọi hàm; moc_lua_hook_rearm (Lua/lmochook.c) cho phép
   hook chạy cả trong handler xpcall/__close khi lỗi ném từ hook — để pcall/coroutine không giữ script sống. */
static void ctl_escalate(lua_State *L);
extern void moc_lua_hook_rearm(lua_State *L);
extern int moc_lua_hook_allow(lua_State *L, int on);
/* Mở tệp theo tên qua fd + fstat (Lua/lmochook.c): từ chối FIFO/socket/thiết bị có thể chặn — dùng chung với io.*. */
extern FILE *moc_safe_fopen(const char *fname, const char *mode);
extern const char *moc_special_path(const char *path);
/* Thông báo dựng XONG rồi mới rearm + ném: không cấp phát (không GC/finalizer) giữa rearm và longjmp.
   Trong lúc dựng (hook đang tắt: allowhook = 0) CHẶN bước GC — một bước GC có thể gọi finalizer __gc viết bằng Lua,
   và finalizer chạy khi hook tắt thì vòng lặp trong nó không Dừng được (review Codex R15 / R14-02). Trong GCTM lua_gc
   trả -1 (GC đã bị chặn sẵn) -> không đụng; GC do script tự dừng (collectgarbage "stop") được giữ nguyên. */
static int stop_error(lua_State *L){
    ctl_escalate(L);
    int gc_on = lua_gc(L, LUA_GCISRUNNING) == 1;
    if(gc_on) lua_gc(L, LUA_GCSTOP);
    luaL_where(L, 1); lua_pushliteral(L, "Đã dừng"); lua_concat(L, 2);
    if(gc_on) lua_gc(L, LUA_GCRESTART);
    moc_lua_hook_rearm(L);
    return lua_error(L);
}
extern int  moc_host_screen_size(double *w, double *h);                 // 0 nếu OK
// The display as RGBA8888 from malloc, the engine frees it. *rgba may hold a picture of *w x *h that is not needed any more: the host fills and returns it when the size still fits, otherwise the
// caller frees it. 0 = OK.
extern int  moc_host_capture(int *w, int *h, unsigned char **rgba);
/* The same picture, opaque, but only the rows top..bottom of the upright screen are filled in; the rest of the buffer is undefined. != 0: use moc_host_capture. *rgba as there. */
extern int  moc_host_capture_rows(int top, int bottom, int *w, int *h, unsigned char **rgba) __attribute__((weak));
extern int  moc_host_ocr(const unsigned char *rgba, int w, int h, char *out, size_t cap);
// max_bytes: trần byte RGBA (w*h*4) host được phép cấp phát/vẽ. Host PHẢI kiểm kích thước
// nguồn trước khi vẽ và trả !=0 nếu vượt (tránh dựng bitmap khổng lồ rồi mới báo lỗi). 0 = không giới hạn.
extern int  moc_host_decode(const char *path, size_t max_bytes, int *w, int *h, unsigned char **rgba);
// Clipboard (UIPasteboard trên iOS). get: host malloc chuỗi UTF-8 NUL-terminated (engine tự free), trả 0 nếu có.
extern int  moc_host_clip_get(char **out);
extern int  moc_host_clip_set(const char *s);
extern int  moc_host_clip_has(void);
extern int  moc_host_clip_clear(void);
// Clipboard URL: get malloc chuỗi (engine free), trả 0 nếu có; set trả 0 nếu OK; has trả !=0 nếu có URL.
extern int  moc_host_clip_get_url(char **out);
extern int  moc_host_clip_set_url(const char *url);
extern int  moc_host_clip_has_url(void);
// Clipboard ảnh (RGBA8888). get: host malloc rgba (engine free) + w,h, trả 0 nếu có ảnh.
// set: engine cấp rgba w*h*4; host tự sao chép (KHÔNG giữ con trỏ sau khi trả). Trả 0 nếu OK. has: !=0 nếu có ảnh.
extern int  moc_host_clip_get_image(int *w, int *h, unsigned char **rgba, size_t limit);   // limit: trần byte RGBA; 0 = được, 2 = ảnh quá lớn, 1 = không có ảnh
extern int  moc_host_clip_set_image(int w, int h, const unsigned char *rgba);
extern int  moc_host_clip_has_image(void);
// Pasteboard theo UTI (public.plain-text/public.png/public.jpeg…): đọc/ghi BYTE thô.
// get: host malloc *out (engine free) + *len, trả 0 nếu có dữ liệu loại uti. set: host sao chép data (không giữ con trỏ), trả 0 nếu OK.
extern int  moc_host_pb_get(const char *uti, unsigned char **out, size_t *len);
extern int  moc_host_pb_set(const char *uti, const unsigned char *data, size_t len);
// Device info (API iOS công khai, không cần entitlement). str: ghi vào out (NUL-terminated); num: ghi *out.
// key: "name"/"model"/"system_version"/"battery_state"/"idiom" (str); "battery_level"/"screen_scale"/"screen_w"/"screen_h" (num).
extern int  moc_host_device_str(const char *key, char *out, size_t cap);
extern int  moc_host_device_num(const char *key, double *out);
// Đọc w,h từ CÙNG một bounds snapshot (tránh race khi xoay màn hình giữa 2 lần đọc).
extern int  moc_host_device_screen(double *w, double *h);
// Hành động thiết bị (API công khai). key: "set_brightness"(arg 0..1)/"flash"(arg 0|1)/
// "vibrate"(arg=style)/"reset_idle"(arg disabled 0|1). Trả 0 nếu OK; !=0 nếu lỗi/không được phép,
// khi đó *err (host malloc) mô tả — ENGINE tự free(). flash cần quyền camera (xem APPLE-ENTITLEMENTS-REQUIRED).
extern int  moc_host_device_action(const char *key, double arg, char **err);
// HTTP qua URLSession (API công khai, không cần entitlement). ĐỒNG BỘ (chặn luồng engine,
// KHÔNG gọi trên main thread). Trả 0 nếu gửi/nhận được (kể cả HTTP 4xx/5xx — mã trong *status).
// Trả !=0 nếu lỗi tầng mạng/tham số; khi đó *err (host malloc) mô tả lỗi.
// headers: chuỗi "Key: Value\n..." hoặc NULL. *resp_headers/*resp_body/*err: host malloc, ENGINE tự free().
// *resp_body có thể NULL nếu rỗng; *resp_len là độ dài thân.
extern int  moc_host_http(const char *method, const char *url, const char *headers,
                          const void *body, size_t bodylen, double timeout_s,
                          long *status, char **resp_headers, char **resp_body,
                          size_t *resp_len, char **err);
// ftp.* backend (iOS/FtpBackend.c, BSD sockets). WEAK: nếu build không link FtpBackend.c thì con trỏ = NULL
// và ftp.download/upload trả lỗi gọn (không phá link các harness test không dùng ftp).
#include "FtpBackend.h"
extern __typeof__(moc_ftp_transfer) moc_ftp_transfer __attribute__((weak));
extern int moc_http_file(MocFtp *t, const char *address, const char *headers, const char *path, int ms, char *err, size_t cap) __attribute__((weak));       /* HttpFile.c */
extern __typeof__(moc_ftp_command) moc_ftp_command __attribute__((weak));
// matrix_dict / dm (iOS/MatrixDict.c, C thuần). WEAK: harness không link MatrixDict.c -> md_dict_new = NULL ->
// matrix_dict.new/load_string báo lỗi gọn (mọi hàm khác chỉ gọi được khi đã có từ điển).
#include "MatrixDict.h"
extern md_dict *md_dict_new(void) __attribute__((weak));
extern void md_dict_free(md_dict *d) __attribute__((weak));
extern int md_dict_count(const md_dict *d) __attribute__((weak));
extern int md_dict_add_line(md_dict *d, const char *line, size_t len, char *err, size_t errcap) __attribute__((weak));
extern int md_dict_drop_repeated(md_dict *d) __attribute__((weak));
extern int md_dict_nth(md_dict *d, int k) __attribute__((weak));
extern void md_dict_like(md_dict *d, const md_dict *from) __attribute__((weak));
extern int md_dict_remove(md_dict *d, const char *line, size_t len) __attribute__((weak));
extern int md_dict_load(md_dict *d, const char *text, size_t len, char *err, size_t errcap) __attribute__((weak));
extern const char *md_dict_glyph(const md_dict *d, int i, size_t *wlen, int *w, int *h) __attribute__((weak));
extern size_t md_dict_line(const md_dict *d, int i, char *buf, size_t cap) __attribute__((weak));
extern int md_find_word(const md_dict *d, const unsigned char *fg, int W, int H, int sim, const char *word, size_t wlen,
                        md_box *boxes, int boxcap, int *nbox, md_cancel_fn cancel, void *ctx) __attribute__((weak));
extern int md_ocr_over(const md_dict *d, const unsigned char *fg, int W, int H, int sim, double over, md_box **out, int *nout,
                  md_cancel_fn cancel, void *ctx) __attribute__((weak));
// --- Tính năng host chỉ chạy trên iOS (API công khai + quyền người dùng). WEAK: non-iOS/harness
// không có impl -> con trỏ NULL -> binding trả lỗi gọn (kiến trúc sẵn, device-tested=0, Swift chưa build macOS).
// qr_encode: CoreImage CIQRCodeGenerator -> RGBA (không cần quyền).
extern int  moc_host_qr_encode(const char *utf8, int scale, int *w, int *h, unsigned char **rgba) __attribute__((weak));
// Contacts (NSContactsUsageDescription): thêm/ xoá-tất-cả liên hệ do script tạo.
extern int  moc_host_contacts_add(const char *list_json, char *err, size_t errcap) __attribute__((weak));
extern int  moc_host_contacts_remove_all(char *err, size_t errcap) __attribute__((weak));
// Camera (NSCameraUsageDescription): quét mã QR/vạch -> chuỗi (đồng bộ, hiện UI scanner).
extern int  moc_host_code_scanner(int open, char *out, size_t outcap, char *err, size_t errcap) __attribute__((weak));
// Photos (NSPhotoLibraryAddUsageDescription): lưu video vào thư viện ảnh.
extern int  moc_host_video_to_album(const char *path, char *err, size_t errcap) __attribute__((weak));
// clear.* OWN-SCOPE (chỉ dữ liệu của CHÍNH app XtouchPR; KHÔNG hệ thống/app khác). Trả 0 OK, !=0 lỗi (ghi err).
// Host Swift BẢO VỆ license (keychain service 'MocLicense'), web-control ('MocWebControl'),
// và KHÔNG đụng Documents (script/cấu hình người dùng) — chỉ xoá cache/cookie/keychain-item không-bảo-vệ.
extern int  moc_host_clear_cookies(char *err, size_t errcap) __attribute__((weak));
extern int  moc_host_clear_caches(char *err, size_t errcap) __attribute__((weak));
extern int  moc_host_clear_keychain(char *err, size_t errcap) __attribute__((weak));
/* clear.all_photos: PhotoKit deleteAssets (quyền Photos đọc-ghi; iOS BUỘC hiện hộp xác nhận, ảnh vào "Đã xoá gần đây").
   Trả 0 = OK, *count = số asset đã xoá, *skipped = số asset hệ thống không cho xoá; !=0 = lỗi (err). */
extern int  moc_host_clear_all_photos(long long *count, long long *skipped, char *err, size_t errcap) __attribute__((weak));
// WebView (WKWebView): overlay web. op: 1=show(url/html -> trả id>=0, -1 lỗi), 2=eval(js->out), 3=frame, 4=hide, 6=destroy, 7=đọc khung.
// op=2 ghi kết quả JS vào out[0..outcap); các op khác out có thể NULL. Trả 0 OK (hoặc id với op=1), !=0/-1 lỗi.
extern int  moc_host_webview(int op, int id, const char *s, int is_html,
                             double a, double b, double c, double d,
                             char *out, size_t outcap, char *err, size_t errcap) __attribute__((weak));
// Hộp thoại (UIAlertController — API công khai). ĐỒNG BỘ (chặn luồng engine off-main, hiện UI trên main).
// buttons: "Nhãn1\nNhãn2\n..."; *chosen: nút được chọn (1-based). Trả 0 nếu người dùng chọn/nhập; !=0 nếu dừng/lỗi.
/* Biến thể có tự đóng: timeout_ms > 0. Trả 0 = chọn (chosen 1-based), 1 = huỷ/dừng/lỗi, 2 = hết giờ. */
/* Hộp nhập có placeholder + nút tuỳ biến + tự đóng. *out: host malloc. Trả 0 = đã bấm nút (chosen 1-based),
   1 = huỷ/dừng/lỗi, 2 = hết giờ. */
// *out: host malloc chuỗi UTF-8 (engine tự free) nếu người dùng bấm OK; trả 0 OK, 1 nếu huỷ/dừng/lỗi.
// App (Bundle.main / UIApplication — API công khai). KHÔNG chạy/kill app khác (riêng tư trên iOS).
// key: "bundle_id"/"version"/"build"/"name". Trả 0 nếu có, ghi NUL-terminated vào out.
extern int  moc_host_app_str(const char *key, char *out, size_t cap);
// App số (công khai). key: "used_memory"(byte RSS, task_info)/"is_front"(1|0). Trả 0 nếu có.
extern int  moc_host_app_num(const char *key, double *out);
// Mở URL bằng UIApplication.open (đồng bộ chờ completion, ngắt được). Trả 0 nếu mở được, 1 nếu không/dừng.
extern int  moc_host_app_open(const char *url);
// Trả 0 nếu hệ thống có thể mở URL (canOpenURL), 1 nếu không.
extern int  moc_host_app_can_open(const char *url);
// Sinh n byte ngẫu nhiên an toàn vào buf (iOS: SecRandomCopyBytes/arc4random). LUÔN điền đủ.
extern void moc_host_random(unsigned char *buf, size_t n);
// Thông tin bộ nhớ (byte): *avail = còn dùng được cho tiến trình, *total = RAM máy. Trả 0 nếu OK.
extern int  moc_host_meminfo(double *avail, double *total);
// LPeg 1.1.0 (MIT, PUC-Rio) biên dịch tĩnh trong binary + re.lua nhúng (Lua/lpeg/). Nạp qua package.preload.
extern int  luaopen_lpeg(lua_State *L);
extern int  luaopen_re(lua_State *L);
// LPegLabel 1.6.1 (MIT, = bin/lib/lpeglabel.so của bản gốc) + relabel.lua nhúng (Lua/lpeglabel/; ký hiệu đổi tên lpl_*
// để liên kết cùng LPeg — xem Lua/lpeglabel/README.provenance.md). Nạp qua package.preload như lpeg/re.
extern int  luaopen_lpeglabel(lua_State *L);
extern int  luaopen_relabel(lua_State *L);
#include "extlibs/extlibs.h"   /* sqlite3, iconv, socket, openssl, lcurl, unix (package.preload) */
// Giải mã ảnh từ BYTE trong bộ nhớ (PNG/JPEG…) → RGBA8888. Giống moc_host_decode nhưng nguồn là buffer.
// max_bytes: trần byte RGBA được phép (0 = không giới hạn). *rgba host malloc, ENGINE tự free(). Trả 0 nếu OK.
extern int  moc_host_decode_data(const unsigned char *data, size_t len, size_t max_bytes,
                                 int *w, int *h, unsigned char **rgba);
// Mã hoá RGBA8888 (w*h*4) → PNG. *out (host malloc) chứa byte PNG, *outlen độ dài; ENGINE tự free().
// Trả 0 nếu OK; !=0 nếu lỗi, khi đó *err (host malloc, ENGINE free) mô tả.
extern int  moc_host_encode_png(int w, int h, const unsigned char *rgba,
                                unsigned char **out, size_t *outlen, char **err);
// Vẽ chữ UTF-8 thành ảnh RGBA8888 (nền trong suốt). font_size điểm; rgb = 0xRRGGBB (alpha chữ=255).
// *rgba host malloc (ENGINE free) + w,h = kích thước ảnh vừa khít chữ. Trả 0 nếu OK, !=0 nếu lỗi.
extern int  moc_host_render_text(const char *utf8, double font_size, unsigned int rgb,
                                 int *w, int *h, unsigned char **rgba);

/* ---------- Hợp đồng host OpenCV (namespace cv.*) ----------
   Engine C chỉ marshal RGBA8888 (w*h*4) ↔ host: iOS/CvBridge.mm gọi OpenCV thật, hoặc iOS/CvFallback.h (C thuần) khi bản dựng không có OpenCV.
   Quy ước: trả 0 nếu OK; *out = buffer RGBA host-malloc (w*h*4), ENGINE tự free(). !=0 = lỗi (không cấp *out).
   Test Linux dùng cùng iOS/CvFallback.h. */
extern int  moc_host_cv_cvt_color(const unsigned char *rgba, int w, int h,
                                  const char *mode, unsigned char **out);
extern int  moc_host_cv_threshold(const unsigned char *rgba, int w, int h,
                                  double thresh, double maxval, const char *type,
                                  unsigned char **out, double *used_thresh);
extern int  moc_host_cv_in_range(const unsigned char *rgba, int w, int h,
                                 const unsigned char *lo /*[4]*/, const unsigned char *hi /*[4]*/,
                                 unsigned char **out);
extern int  moc_host_cv_bitwise(const char *op, const unsigned char *a,
                                const unsigned char *b /*NULL nếu "not"*/, int w, int h,
                                unsigned char **out);
extern int  moc_host_cv_morphology(const unsigned char *rgba, int w, int h,
                                   const char *op, int ksize, const char *shape, int iterations,
                                   unsigned char **out);
extern int  moc_host_cv_canny(const unsigned char *rgba, int w, int h,
                              double lo, double hi, int aperture, unsigned char **out);
extern int  moc_host_cv_match_template(const unsigned char *img, int iw, int ih,
                                       const unsigned char *tpl, int tw, int th,
                                       const char *method, double *score, int *x, int *y);
extern int  moc_host_cv_min_max_loc(const unsigned char *rgba, int w, int h,
                                    double *minv, int *minx, int *miny,
                                    double *maxv, int *maxx, int *maxy);
extern int  moc_host_cv_absdiff(const unsigned char *a, const unsigned char *b,
                                int w, int h, unsigned char **out);
// find_contours: *out = mảng int host-malloc (ENGINE free()) dạng phẳng
//   [N, len0, x0,y0,...,  len1, x..y.., ...]; *out_count = tổng số int. Toạ độ 0-based.
extern int  moc_host_cv_find_contours(const unsigned char *rgba, int w, int h,
                                      const char *mode, const char *method,
                                      int **out, int *out_count);

/* ---------- zip host contract (iOS: ZipBackend.c + minizip-ng; test: STORE ref) ----------
 * Host CHỈ làm codec/container; toàn bộ logic AN TOÀN (chống zip-slip, ngân sách,
 * ghi file khi extract) nằm trong engine C bên dưới → kiểm thử được trên Linux.
 * Mọi hàm trả 0 = OK, !=0 = lỗi. flags: bitmask MOC_ZIP_* .                        */
#define MOC_ZIP_CREATE   1
#define MOC_ZIP_EXCL     2
#define MOC_ZIP_TRUNCATE 4
#define MOC_ZIP_RDONLY   8
extern int  moc_host_zip_open(const char *path, int flags, void **out_handle);
/* open2: như open + mật khẩu (NULL=không) + aes (1=AES-256 WinZip, 0=ZipCrypto cổ điển khi có mật khẩu). */
extern int  moc_host_zip_open2(const char *path, int flags, const char *password, int aes, void **out_handle);
extern int  moc_host_zip_count(void *h, int *out_count);
extern int  moc_host_zip_entry_name(void *h, int idx /*0-based*/, char *out, size_t cap);
extern int  moc_host_zip_entry_size(void *h, int idx, long *out_size);
/* read: *out = buffer host-malloc (ENGINE free()); *outlen = số byte giải nén. */
extern int  moc_host_zip_read(void *h, int idx, unsigned char **out, size_t *outlen);
extern int  moc_host_zip_add(void *h, const char *name, const unsigned char *data, size_t len);
/* close: discard!=0 = huỷ thay đổi (không ghi); giải phóng handle. */
extern int  moc_host_zip_close(void *h, int discard);
#include "HostPool.h"

/* Trần kích thước 1 ảnh (byte RGBA) — dùng cho image.load_file và screen.find_image. */
#define IMG_MAX_BYTES (64u*1024u*1024u)
/* Kiểu ảnh Lua (userdata IMG_MT) — khai báo sớm để screen.find_image nhận object ảnh. */
#include "ImageObject.h"
#include "Parallel.h"
#include <ctype.h>
/* Img holds straight (not premultiplied) colour, exactly what scripts read and write. The host returns decoded data, text, clipboard and frames premultiplied: divided once on entry (moc_host_decode from a file already does it);
   output (PNG, JPEG, album, clipboard) is multiplied again in img_multiplied. */
static int px_opaque(const unsigned char *p, size_t n){                      /* n pixels, all alpha 255? */
    while(n){ size_t k=n<4096?n:4096; uint32_t all=0xffffffffu; for(size_t i=0;i<k;i++){ uint32_t v; memcpy(&v,p+4*i,4); all&=v; }
        unsigned char a[4]; memcpy(a,&all,4); if(a[3]!=255) return 0; p+=4*k; n-=k; }
    return 1;
}
typedef struct { const unsigned char *p; size_t n; int clear; } PxLook;
static void px_look_part(void *what, size_t part){ PxLook *k=(PxLook*)what; size_t at=part<<16; if(!__atomic_load_n(&k->clear,__ATOMIC_RELAXED) && !px_opaque(k->p+4*at,k->n-at<65536?k->n-at:65536)) __atomic_store_n(&k->clear,1,__ATOMIC_RELAXED); }
static int px_all_opaque(const unsigned char *p, size_t n){                  /* the same for a whole picture, shared out over the cores */
    if(n<262144 || !px_opaque(p,4096)) return px_opaque(p,n);
    PxLook k={p,n,0}; moc_parallel((n+65535)>>16,&k,px_look_part); return !k.clear;
}
/* Whole pictures are shared out over the cores, 65536 pixels to a part; 16 pixels that are all opaque or all transparent are done at once. */
typedef struct { const unsigned char *src; unsigned char *dst; size_t n; } PxWork;
static int px_plain(const unsigned char *p){                                 /* 16 pixels: 1 = all opaque, 0 = all transparent, -1 = neither */
    uint32_t all=0xffffffffu, any=0; for(int i=0;i<16;i++){ uint32_t v; memcpy(&v,p+4*i,4); all&=v; any|=v; }
    unsigned char a[4], b[4]; memcpy(a,&all,4); memcpy(b,&any,4); return a[3]==255?1:b[3]?-1:0;
}
static void px_part(const PxWork *k, size_t part, size_t *from, size_t *n){ *from=part<<16; *n=k->n-*from<65536?k->n-*from:65536; }
static void px_divide_part(void *what, size_t part){
    PxWork *k=(PxWork*)what; size_t at, n; px_part(k,part,&at,&n); unsigned char *p=k->dst+4*at;
    while(n){ if(n>=16 && px_plain(p)>=0){ p+=64; n-=16; continue; }
        for(int i=n<16?(int)n:16;i--;n--,p+=4){ unsigned a=p[3]; if(a && a<255) for(int c=0;c<3;c++){ unsigned q=(p[c]*255u+a/2)/a; p[c]=(unsigned char)(q>255?255:q); } } }
}
static void px_unmultiply(unsigned char *p, int w, int h){
    PxWork k={NULL,p,(size_t)w*(size_t)h}; if(px_all_opaque(p,k.n)) return;
    moc_parallel((k.n+65535)>>16,&k,px_divide_part);
}
static int img_none(const Img *im){ return !im->rgba || im->w<1 || im->h<1; }      /* destroyed, or empty: nothing for cv.* to work on */
static Img* img_raw(lua_State *L, int idx){ return (Img*)luaL_checkudata(L,idx,IMG_MT); }      /* the pixels may still have to be turned */
static void img_settle(lua_State *L, Img *im);
static Img* check_img(lua_State *L, int idx){ Img *im=img_raw(L,idx); if(im->turned) img_settle(L,im); return im; }
/* Ngân sách TỔNG bộ nhớ ảnh native mỗi lần chạy (ngoài trần Lua 256 MiB). */
#define IMG_RUN_BUDGET g_img_room
static size_t g_img_room = (size_t)128*1024*1024;                       /* set with script_room() */
static size_t g_img_native_bytes = 0;
/* Pixels, matrices and tensors lie outside Lua's memory and give its collector no reason to run: a loop with screen.image() kept up to 128 MiB of dropped pictures, one with matrices 192 MiB.
   So 24 MiB of them count as a step of the collector, and every third time as a whole collection, because a step does not look at old objects. What grew must be on the stack already. */
void moc_native_grew(lua_State *L, size_t n){
    static size_t fresh; static unsigned steps; if((fresh += n) < 24u*1024u*1024u) return;
    int kb = (int)(fresh >> 10); fresh = 0;
    if(lua_gc(L, LUA_GCISRUNNING) != 1) return;                             /* inside a finalizer, or stopped by the script */
    if(++steps % 3) lua_gc(L, LUA_GCSTEP, kb); else lua_gc(L, LUA_GCCOLLECT);
}

/* ---------- trần bộ nhớ (chống tràn RAM, không treo) ---------- */
/* What a script may use. The original has no limit of its own; here the system ends the whole app when it takes too much, so the script gets what is free now less a reserve and an error of Lua beyond it.
   256 MiB at least, as before (and on the PC). */
#ifdef __APPLE__
extern size_t os_proc_available_memory(void) __attribute__((weak_import));
#endif
static size_t script_room(void){
    size_t room = (size_t)256*1024*1024, free_ = 0;
#ifdef __APPLE__
    if(&os_proc_available_memory) free_ = os_proc_available_memory();
    if(!free_){ uint64_t all = 0; size_t n = sizeof all; if(!sysctlbyname("hw.memsize",&all,&n,NULL,0)) free_ = (size_t)(all / 2); }      /* a process without a limit answers 0 */
#endif
    if(free_ > room + (size_t)192*1024*1024) room = free_ - (size_t)192*1024*1024;
    g_img_room = room / 2 > (size_t)128*1024*1024 ? room / 2 : (size_t)128*1024*1024;
    return room;
}
/* What one call may still take outside Lua (the pyramids of the feature detectors): what is free now less a reserve. */
size_t moc_native_room(void){
#ifdef __APPLE__
    size_t now = &os_proc_available_memory ? os_proc_available_memory() : 0, keep = (size_t)96*1024*1024;
    if(now) return now > keep ? now - keep : 0;
#endif
    return (size_t)3*1024*1024*1024;
}
typedef struct { size_t used, cap; } Mem;
/* Set only by tests/procapi.c: non-zero makes this allocation fail. A variable, not a weak function: Apple's linker rejects a weak function nobody defines. */
int (*moc_test_alloc_fails)(void);
static void *mem_alloc(void *ud, void *p, size_t osize, size_t nsize){
    Mem *m = ud;
    if(!p) osize = 0;
    if(nsize == 0){ free(p); m->used -= osize; return NULL; }
    if(nsize > osize && moc_test_alloc_fails && moc_test_alloc_fails()) return NULL;
    if(nsize > osize && (nsize - osize) > (m->cap - m->used)) return NULL; /* vượt trần -> Lua báo lỗi mềm */
    void *q = realloc(p, nsize);
    if(q) m->used = m->used - osize + nsize;
    return q;
}

/* ---------- khung ảnh hiện tại (host cấp) ---------- */
static unsigned char *gFrame; static int gFW, gFH;
static int gClosing = 0;   /* đang lua_close (chạy __gc): từ chối tạo tài nguyên native mới (khung hình/chạm/phím/webview/bộ đệm) */
/* Như bản gốc: mỗi lần đọc màu CHỤP MỚI; screen.keep() giữ khung tới screen.unkeep(). */
static int gKeep = 0;
/* screen.init(o): hệ toạ độ logic — 0 home dưới · 1 home phải · 2 home trái · 3 home trên.
   Khung chụp được XOAY sẵn về hệ logic (mọi hàm screen.* nhất quán); touch.* ánh xạ logic -> vật lý. */
static int gOrien = 0;
/* screen.set_scale / set_dev_size: script coordinates times this = pixels of the current coordinate system. */
static double gScaleX = 1, gScaleY = 1;
static int scaled(double v, double k){ v = k == 1 ? v : v*k; return v >= 1e9 ? 1000000000 : v <= -1e9 ? -1000000000 : v != v ? 0 : (int)v; }
/* Single points (get_color, is_colors, touches): with the home button at the side the two scales change places, regions keep them; both observed on the original. */
static double point_scale(int k){ return (gOrien==1 || gOrien==2)==k ? gScaleX : gScaleY; }
static void free_frame(void){ if(gFrame){ free(gFrame); gFrame = NULL; } gFW = gFH = 0; }
static unsigned char *gUpright; static int gUW, gUH;                         /* the picture before turning while gOrien is not 0; its memory is used for the next one */
static void free_upright(void){ free(gUpright); gUpright = NULL; gUW = gUH = 0; }
/* The pixels of the last whole picture of the screen whose image was given back: the next picture is drawn there. 4 MB of new pages took a third of the time of screen.image(). */
static unsigned char *gSpare; static int gSpareW, gSpareH, gWholeW, gWholeH;
static void free_spare(void){ free(gSpare); gSpare = NULL; gSpareW = gSpareH = 0; }
/* logic (lx,ly) trong hướng o -> vật lý dọc (x,y); pw,ph = kích thước vật lý. */
static void orien_to_phys(int o, double pw, double ph, double lx, double ly, double *x, double *y){
    switch(o){
    case 1:  *x = (pw-1) - ly; *y = lx; break;
    case 2:  *x = ly; *y = (ph-1) - lx; break;
    case 3:  *x = (pw-1) - lx; *y = (ph-1) - ly; break;
    default: *x = lx; *y = ly; break;
    }
}
/* vật lý dọc (x,y) -> logic trong hướng o. */
static void phys_to_orien(int o, double pw, double ph, double x, double y, double *lx, double *ly){
    switch(o){
    case 1:  *lx = y; *ly = (pw-1) - x; break;
    case 2:  *lx = (ph-1) - y; *ly = x; break;
    case 3:  *lx = (pw-1) - x; *ly = (ph-1) - y; break;
    default: *lx = x; *ly = y; break;
    }
}
/* src (w x h, orientation 0) seen in orientation o: the area L,T..R,B (inclusive) of the result. dst: h x w for 1 and 2. 1 = stopped. */
typedef struct { uint32_t *dst; const uint32_t *src; int w, h, o, L, T, R, B; } Turn;
typedef uint32_t TurnFour __attribute__((vector_size(16)));
static void turn_part(void *what, size_t part){                              /* 64 rows of the result, in tiles: the source is read down its columns */
    const Turn *k=(const Turn*)what; const uint32_t *src=k->src; const int w=k->w, h=k->h, o=k->o, W=o==1||o==2?h:w, top=k->T+64*(int)part, bottom=top+64<k->B+1?top+64:k->B+1;
    for(int left=k->L;left<=k->R;left+=64){ int right=left+64<k->R+1?left+64:k->R+1, y=top;
        if(o!=3) for(;y+4<=bottom;y+=4){                                     /* four rows of four at a time */
            uint32_t *d=k->dst+(size_t)y*(size_t)W+left; const uint32_t *s; ptrdiff_t step=o==1?w:-(ptrdiff_t)w; int x=left; s=o==1?src+(size_t)left*(size_t)w+(w-4-y):src+(size_t)(h-1-left)*(size_t)w+y;
            for(;x+4<=right;x+=4,d+=4,s+=4*step){
                TurnFour a, b, c, e; memcpy(&a,s,16); memcpy(&b,s+step,16); memcpy(&c,s+2*step,16); memcpy(&e,s+3*step,16);
                TurnFour r[4]={{a[0],b[0],c[0],e[0]},{a[1],b[1],c[1],e[1]},{a[2],b[2],c[2],e[2]},{a[3],b[3],c[3],e[3]}}; for(int i=0;i<4;i++) memcpy(d+(size_t)i*(size_t)W,r+(o==1?3-i:i),16); }
            for(;x<right;x++,d++,s+=step) for(int i=0;i<4;i++) d[(size_t)i*(size_t)W]=s[o==1?3-i:i];
        }
        for(;y<bottom;y++){ uint32_t *d=k->dst+(size_t)y*(size_t)W+left; const uint32_t *s; ptrdiff_t step;
            if(o==1){ s=src+(size_t)left*(size_t)w+(w-1-y); step=w; }
            else if(o==2){ s=src+(size_t)(h-1-left)*(size_t)w+y; step=-(ptrdiff_t)w; }
            else { s=src+(size_t)(h-1-y)*(size_t)w+(w-1-left); step=-1; }
            for(int x=left;x<right;x++,s+=step) *d++=*s; }
    }
}
static int turn_area(uint32_t *dst, const uint32_t *src, int w, int h, int o, int L, int T, int R, int B){
    if(stop_now()) return 1;
    Turn k={dst,src,w,h,o,L,T,R,B}; if(B>=T && R>=L){ size_t parts=(size_t)(B-T)/64+1; if((double)(B-T+1)*(R-L+1)<1e5) for(size_t i=0;i<parts;i++) turn_part(&k,i); else moc_parallel(parts,&k,turn_part); }
    return stop_now();
}
static int turn_pixels(uint32_t *dst, const uint32_t *src, int w, int h, int o){ int side=o==1||o==2; return turn_area(dst,src,w,h,o,0,0,(side?h:w)-1,(side?w:h)-1); }
static void half_turn_part(void *what, size_t part){                         /* 64 rows from the top and the same from the bottom change places */
    const Turn *k=(const Turn*)what; for(int y=64*(int)part, end=y+64<(k->h+1)/2?y+64:(k->h+1)/2;y<end;y++){
        uint32_t *a=k->dst+(size_t)y*(size_t)k->w, *b=k->dst+(size_t)(k->h-1-y)*(size_t)k->w+(k->w-1); int n=a+k->w-1==b?k->w/2:k->w; for(int x=0;x<n;x++,a++,b--){ uint32_t v=*a; *a=*b; *b=v; } }
}
/* Does the turns of img:turn_* that are still open. Two in a row cost as much as one, and a script that only asks for a few colours none (the original does the same: turning takes it no time). */
static void img_settle(lua_State *L, Img *im){
    static const int o[4]={0,2,3,1}; int q=im->turned, w=q&1?im->h:im->w, h=q&1?im->w:im->h; Turn k={NULL,(const uint32_t*)(void*)im->rgba,w,h,o[q],0,0,im->w-1,im->h-1};
    if(im->rgba && w>0 && h>0){
        if(q==2){ k.dst=(uint32_t*)(void*)im->rgba; moc_parallel((size_t)((h+1)/2+63)/64,&k,half_turn_part); }
        else {
            unsigned char *d=(unsigned char*)malloc((size_t)w*(size_t)h*4u); if(!d){ luaL_error(L,"image: hết bộ nhớ"); return; }
            k.dst=(uint32_t*)(void*)d; moc_parallel((size_t)(k.B+64)/64,&k,turn_part); free(im->rgba); im->rgba=d; }
    }
    im->turned=0;
}
/* The memory of the picture before is filled again: a script that looks at the screen all day does not ask the system for 4 MB of new pages every time. */
static unsigned char *spare_frame(int *w, int *h){
    unsigned char *p;
    if(gOrien){ p = gUpright; *w = gUW; *h = gUH; gUpright = NULL; gUW = gUH = 0; } else { free_upright(); p = gFrame; *w = gFW; *h = gFH; gFrame = NULL; gFW = gFH = 0; }
    if(!p && gSpare){ p = gSpare; *w = gSpareW; *h = gSpareH; gSpare = NULL; gSpareW = gSpareH = 0; }
    return p;
}
/* Takes over the upright picture p, of which l,t..r,b (current coordinate system) counts. 0 = stopped or no memory. */
static int hold_frame(unsigned char *p, int w, int h, int l, int t, int r, int b){
    if(!gOrien){ gFrame = p; gFW = w; gFH = h; return 1; }
    int side = gOrien==1||gOrien==2; size_t n = (size_t)w*(size_t)h;
    if(gFrame && (size_t)gFW*(size_t)gFH != n) free_frame();
    gUpright = p; gUW = w; gUH = h;
    if((!gFrame && !(gFrame = malloc(n*4))) || turn_area((uint32_t*)(void*)gFrame,(const uint32_t*)(void*)p,w,h,gOrien,l,t,r,b)){ free_frame(); return 0; }
    gFW = side ? h : w; gFH = side ? w : h; return 1;
}
/* A picture for this one call: the area l,t..r,b (current coordinate system, cut to the screen) is filled in, the rest of gFrame is undefined. 0 = not possible, take the whole one. */
static int part_frame(int l, int t, int r, int b){
    double sw=0, sh=0; if(gClosing || !moc_host_capture_rows || moc_host_screen_size(&sw,&sh) || sw < 1 || sh < 1 || sw > 32768 || sh > 32768) return 0;
    int pw=(int)sw, ph=(int)sh, side=gOrien==1||gOrien==2, W=side?ph:pw, H=side?pw:ph, w, h;
    if(l<0) l=0;
    if(t<0) t=0;
    if(r>=W) r=W-1;
    if(b>=H) b=H-1;
    if(l>r || t>b) l=t=r=b=0;                                                /* nothing of it is on the screen */
    int from=gOrien==0?t:gOrien==1?l:gOrien==2?ph-1-r:ph-1-b, to=gOrien==0?b:gOrien==1?r:gOrien==2?ph-1-l:ph-1-t;
    unsigned char *old=spare_frame(&w,&h), *p=old; int bad=moc_host_capture_rows(from,to,&w,&h,&p) || !p || w!=pw || h!=ph;
    if(old && p!=old) free(old);
    if(bad){ free(p); return 0; }
    return hold_frame(p,w,h,l,t,r,b);
}
static int ensure_frame(void){
    if(gClosing) return 0;                 /* __gc lúc đóng không được chụp khung mới (R5-02) */
    if(gFrame && gKeep) return 1;
    if(part_frame(0,0,INT_MAX,INT_MAX)) return 1;                           /* known to be opaque: no pixel has to be looked at again */
    int w, h; unsigned char *old = spare_frame(&w,&h), *b = old; int bad = moc_host_capture(&w, &h, &b) || !b || w <= 0 || h <= 0;
    if(old && b != old) free(old);
    if(bad){ free(b); return 0; }
    int side = gOrien==1||gOrien==2;
    if(!hold_frame(b,w,h,0,0,(side?h:w)-1,(side?w:h)-1)) return 0;
    px_unmultiply(gFrame,gFW,gFH); if(gOrien) px_unmultiply(gUpright,gUW,gUH); return 1;
}
static inline void px(const unsigned char *buf, int w, int x, int y, int *r, int *g, int *b){
    const unsigned char *p = buf + ((size_t)y * w + x) * 4; *r = p[0]; *g = p[1]; *b = p[2];
}
static inline int within(int r,int g,int b,int R,int G,int B,int tol){
    int dr=r-R, dg=g-G, db=b-B; if(dr<0)dr=-dr; if(dg<0)dg=-dg; if(db<0)db=-db;
    return dr<=tol && dg<=tol && db<=tol;
}

/* ---------- theo dõi input đang giữ (để nhả khi script dừng/lỗi) ---------- */
#define MOC_MAXF 32
#define MOC_MAXK 16
static int    gFDown[MOC_MAXF];
static double gFX[MOC_MAXF], gFY[MOC_MAXF];
static char   gKDown[MOC_MAXK][32];
static int    gLegacyF = 1;   /* ngón của dạng cũ touch.down(x,y) gần nhất */
static void inputs_reset(void){ for(int i=0;i<MOC_MAXF;i++) gFDown[i]=0; for(int i=0;i<MOC_MAXK;i++) gKDown[i][0]=0; gKeep=0; gOrien=0; gScaleX=gScaleY=1; gLegacyF=1; }
extern int moc_hid_release_stuck(void) __attribute__((weak));
extern int moc_hid_ascii_usage(unsigned char c, unsigned *usage, int *shift) __attribute__((weak));
static void release_inputs(void){
    for(int f=0;f<MOC_MAXF;f++) if(gFDown[f]){
        moc_hid_touch(2,f,gFX[f],gFY[f]); gFDown[f]=0;
        if(moc_host_pose_touch) moc_host_pose_touch(2,f,gFX[f],gFY[f]);
    }
    for(int i=0;i<MOC_MAXK;i++) if(gKDown[i][0]){ moc_hid_key(gKDown[i],0); gKDown[i][0]=0; }
    if(moc_hid_release_stuck) (void)moc_hid_release_stuck();   /* phím tạm của send_text/paste chưa nhả được */
}
/* Mã ngón 0..MOC_MAXF-1 (gốc dùng tới WHEEL_FINGER=29). Ngoài khoảng -> lỗi rõ (không gộp modulo -> không đụng ngón khác). */
static int checkf(lua_State *L, int idx){
    lua_Integer f = luaL_checkinteger(L, idx);
    if(f < 0 || f >= MOC_MAXF) luaL_argerror(L, idx, "mã ngón phải trong 0..31");
    return (int)f;
}
static int hid_unavailable(lua_State *L, const char *api){
    if(moc_hid_available && !moc_hid_available()){
        lua_pushnil(L);
        lua_pushfstring(L, "%s: HID chưa khả dụng — cần entitlement Apple (READY-PENDING-PERMISSION), không giả thành công", api);
        return 2;
    }
    return 0;
}
/* Coordinates of the script (screen.init, set_scale) -> pixel of the glass. As in the original: whole pixels, the fraction cut off, and what lies outside goes to the edge. */
static void touch_to_phys(double *x, double *y){
    *x = floor(*x * point_scale(0)); *y = floor(*y * point_scale(1));
    double w=0, h=0;
    if(moc_host_screen_size(&w,&h) || w<=0 || h<=0) return;
    double px, py; orien_to_phys(gOrien, w, h, *x, *y, &px, &py); *x = fmax(0, fmin(w-1, px)); *y = fmax(0, fmin(h-1, py));
}
/* Chữ ký GỐC: touch.down(finger, x, y) · touch.move(finger, x, y) · touch.up(finger [, x, y]).
   Tương thích cũ (Moc): touch.down(x, y) / move(x, y) / up(x, y) -> ngón 1. */
static int touch_args(lua_State *L, int phase, int *f, double *x, double *y){
    int n = lua_gettop(L);
    if(n >= 3){ *f = checkf(L,1); *x = luaL_checknumber(L,2); *y = luaL_checknumber(L,3); }
    else if(n == 1 && phase == 2){
        *f = checkf(L,1);
        if(!gFDown[*f]) return 1;                    /* ngón chưa chạm: không có gì để nhả */
        *x = gFX[*f]; *y = gFY[*f]; return 2;        /* toạ độ đã ở hệ vật lý */
    } else {
        /* Dạng cũ (x, y): down chọn ngón RẢNH đầu tiên (không cướp ngón của touch.on / touch.down(finger,...));
           move/up dùng lại ngón dạng cũ gần nhất. */
        *x = luaL_checknumber(L,1); *y = luaL_checknumber(L,2);
        if(phase == 0){
            int pick = -1;
            for(int i=1;i<MOC_MAXF;i++) if(!gFDown[i]){ pick = i; break; }
            if(pick < 0) luaL_error(L, "touch: không còn ngón rảnh");
            gLegacyF = pick;
        }
        *f = gLegacyF;
    }
    touch_to_phys(x, y);
    return 0;
}
static int touch_phase(lua_State *L, int phase, const char *api){
    if(gClosing && phase == 0){ lua_pushnil(L); lua_pushfstring(L, "%s: script đang kết thúc", api); return 2; }
    { int e = hid_unavailable(L, api); if(e) return e; }
    int f; double x, y;
    int a = touch_args(L, phase, &f, &x, &y);
    if(a == 1){ lua_pushboolean(L,1); return 1; }
    if(phase == 0) gFDown[f] = 1;
    if(phase == 2) gFDown[f] = 0;
    gFX[f] = x; gFY[f] = y;
    /* (finger, x, y, pressure, angle): 1000 = what touch:press ends with. Less than 1 is no pressure given: that of a plain touch, as in the original. */
    double force = lua_type(L,4) == LUA_TNUMBER ? lua_tonumber(L,4) : 0, twist = lua_type(L,5) == LUA_TNUMBER ? lua_tonumber(L,5) : -1;
    force = fabs(force) < 1 ? 0 : fmin(fmax(force,-32767),32767);
    if(twist >= 0 && moc_hid_touch_full) moc_hid_touch_full(phase, f, x, y, force, fmin(twist,32767));
    else if(force != 0 && moc_hid_touch_force) moc_hid_touch_force(phase, f, x, y, force);
    else moc_hid_touch(phase, f, x, y);
    /* touch.show_pose: overlay. move của ngón không giữ -> không vẽ (không để điểm mồ côi — R9-06). */
    if(moc_host_pose_touch && (phase != 1 || gFDown[f])) moc_host_pose_touch(phase, f, x, y);
    lua_pushboolean(L,1); return 1;
}
static int l_touch_down(lua_State *L){ return touch_phase(L, 0, "touch.down"); }
static int l_touch_move(lua_State *L){ return touch_phase(L, 1, "touch.move"); }
static int l_touch_up  (lua_State *L){ return touch_phase(L, 2, "touch.up"); }
static int l_touch_isdown(lua_State *L){ lua_Integer f = luaL_checkinteger(L,1); lua_pushboolean(L, f>=0 && f<MOC_MAXF && gFDown[f]); return 1; }
static int key_check(lua_State *L, const char *n, const char *api){
    { int e = hid_unavailable(L, api); if(e) return e; }
    int k = moc_hid_key_known ? moc_hid_key_known(n) : 1;
    if(k < 0){ lua_pushnil(L); lua_pushfstring(L, "%s: không tạo được sự kiện phím (HID, READY-PENDING-PERMISSION)", api); return 2; }
    if(k == 0){ lua_pushnil(L); lua_pushfstring(L, "%s: tên phím không hỗ trợ '%s'", api, n); return 2; }
    return 0;
}
/* Tên phím (gốc: 'HOMEBUTTON','VOLUMEUP','VOLUMEDOWN','LOCK'... — 'HOME' tương đương) hoặc dạng số
   gốc key.down(usage_page, usage) -> mã hoá "#page:usage" cho HID.c. */
static const char *key_name(lua_State *L, char *buf, size_t cap){
    if(lua_type(L,1) == LUA_TNUMBER){
        lua_Integer pg = luaL_checkinteger(L,1), us = luaL_checkinteger(L,2);
        if(pg < 0 || pg > 0xFFFF || us < 0 || us > 0xFFFF) luaL_error(L, "key: usage page/usage phải trong 0..0xFFFF");
        snprintf(buf, cap, "#%u:%u", (unsigned)pg, (unsigned)us);
        return buf;
    }
    return luaL_checkstring(L,1);
}
extern int moc_hid_key_resolve(const char *name, unsigned *page, unsigned *usage) __attribute__((weak));
extern int moc_hid_key2(const char *name, int down) __attribute__((weak));
/* Danh tính phím để theo dõi: "#page:usage" (HID phân giải) — "a"/"A"/(7,4)/"#0007:4" là CÙNG một phím.
   Không có bộ phân giải (harness) -> dùng tên; tên không lưu trọn vào bộ đệm -> lỗi (không cắt cụt). */
static int key_canon(lua_State *L, const char *n, char *out, size_t cap, const char *api){
    unsigned pg = 0, us = 0;
    if(moc_hid_key_resolve && moc_hid_key_resolve(n, &pg, &us)){ snprintf(out, cap, "#%u:%u", pg, us); return 0; }
    if(strlen(n) >= cap){ lua_pushnil(L); lua_pushfstring(L, "%s: tên phím quá dài", api); return 2; }
    snprintf(out, cap, "%s", n); return 0;
}
static int key_send(const char *n, int down){
    if(moc_hid_key2) return moc_hid_key2(n, down);
    moc_hid_key(n, down); return 0;
}
static int l_key_down(lua_State *L){ char nb[32], c[32];
    if(gClosing){ lua_pushnil(L); lua_pushstring(L,"key.down: script đang kết thúc"); return 2; }
    const char *n=key_name(L,nb,sizeof nb);
    { int e = key_check(L, n, "key.down"); if(e) return e; }
    { int e = key_canon(L, n, c, sizeof c, "key.down"); if(e) return e; }
    /* Theo dõi MỖI phím (theo danh tính) một lần; hết chỗ -> từ chối TRƯỚC khi gửi. Gửi lỗi -> không ghi nhận. */
    int slot = -1, have = 0;
    for(int i=0;i<MOC_MAXK;i++){
        if(gKDown[i][0] && strcmp(gKDown[i],c)==0){ have = 1; break; }
        if(slot < 0 && !gKDown[i][0]) slot = i;
    }
    if(!have && slot < 0){ lua_pushnil(L); lua_pushfstring(L,"key.down: đang giữ tối đa %d phím — nhả bớt (key.up) trước", MOC_MAXK); return 2; }
    if(key_send(c,1)){ lua_pushnil(L); lua_pushstring(L,"key.down: gửi sự kiện HID thất bại"); return 2; }
    if(!have) snprintf(gKDown[slot],sizeof gKDown[slot],"%s",c);
    lua_pushboolean(L,1); return 1; }
static int l_key_up  (lua_State *L){ char nb[32], c[32]; const char *n=key_name(L,nb,sizeof nb);
    { int e = key_check(L, n, "key.up"); if(e) return e; }
    { int e = key_canon(L, n, c, sizeof c, "key.up"); if(e) return e; }
    /* Gửi lỗi -> GIỮ bản ghi để teardown nhả lại; chỉ gỡ khi đã gửi được. */
    if(key_send(c,0)){ lua_pushnil(L); lua_pushstring(L,"key.up: gửi sự kiện HID thất bại (sẽ nhả lại khi script kết thúc)"); return 2; }
    for(int i=0;i<MOC_MAXK;i++) if(strcmp(gKDown[i],c)==0){ gKDown[i][0]=0; break; }
    lua_pushboolean(L,1); return 1; }

/* ---- APPLE/PRIVATE READY-PENDING-PERMISSION: gọi được + trả lỗi rõ khi chưa có quyền/host (không giả PASS) ---- */
static int perm_err(lua_State *L, const char *what){
    lua_pushnil(L);
    lua_pushfstring(L, "%s: cần quyền Apple/entitlement được hỗ trợ (chưa khả dụng — READY-PENDING-PERMISSION)", what);
    return 2;
}
static int ok_true(lua_State *L){ lua_pushboolean(L,1); return 1; }
/* Host CÓ mặt nhưng trả lỗi khi THỰC THI (khác thiếu quyền). Phân biệt để không gán nhầm. */
static int host_err(lua_State *L, const char *what){
    lua_pushnil(L);
    lua_pushfstring(L, "%s: host trả lỗi khi thực thi", what);
    return 2;
}
/* ================= Permission Manager (thống nhất toàn app) =================
   Phân biệt: entitlement (ký vào binary) · capability · quyền người dùng · usage-string ·
   provisioning · API availability. KHÔNG tự nâng quyền, KHÔNG vượt bảo mật. Kiểm RUNTIME
   (không đọc Entitlements.plist nguồn). Luồng: Lua -> binding -> perm_gate/perm_query ->
   host (iOS: PermissionManager.swift) -> kết quả -> Lua. */
/* LIMITED: người dùng chỉ cấp một phần (Photos chọn ảnh / Contacts iOS 18) — vẫn thao tác được trên phần đó. */
enum { MOC_PERM_DENIED=0, MOC_PERM_GRANTED=1, MOC_PERM_NOT_DETERMINED=2, MOC_PERM_RESTRICTED=3, MOC_PERM_UNAVAILABLE=4, MOC_PERM_LIMITED=5 };
typedef struct { const char *cap; const char *kind; } PermCap;
/* kind: "user"=quyền người dùng (usage-string); "entitlement"=cần entitlement ký; "network"=Local
   Network (iOS không có API đọc trạng thái, dùng-mới-nhắc); "system"=cài đặt hệ thống. */
static const PermCap PERM_CAPS[] = {
    {"camera","user"}, {"photos","user"}, {"photos_add","user"},
    {"contacts","user"}, {"local_network","network"}, {"background_refresh","system"},
    {"hid","entitlement"}, {"screen_capture","entitlement"}, {"accelerometer","entitlement"},
    {"app_group","entitlement"}, {"multicast","entitlement"}, {NULL,NULL}
};
static const char *perm_cap_kind(const char *cap){
    for(int i=0; PERM_CAPS[i].cap; i++) if(strcmp(PERM_CAPS[i].cap,cap)==0) return PERM_CAPS[i].kind;
    return NULL;
}
static const char *perm_status_name(int s){
    switch(s){ case MOC_PERM_DENIED: return "denied"; case MOC_PERM_GRANTED: return "granted";
        case MOC_PERM_NOT_DETERMINED: return "not_determined"; case MOC_PERM_RESTRICTED: return "restricted";
        case MOC_PERM_LIMITED: return "limited";
        default: return "unavailable"; }
}
/* Trạng thái quyền của cap (runtime). Host vắng (Linux/non-iOS) -> UNAVAILABLE. cap lạ -> -1. */
static int perm_query(const char *cap){
    if(!perm_cap_kind(cap)) return -1;
    if(!moc_host_perm_status) return MOC_PERM_UNAVAILABLE;
    int s = moc_host_perm_status(cap);
    if(s < 0 || s > MOC_PERM_LIMITED) return MOC_PERM_UNAVAILABLE;
    return s;
}
/* Cổng quyền cho binding user-permission: CHẶN SỚM khi DENIED/RESTRICTED (lỗi rõ, không crash,
   không giả PASS). GRANTED/NOT_DETERMINED/UNAVAILABLE -> cho qua (iOS tự nhắc khi dùng; hoặc để
   binding tự xử host). Trả 0 = cho qua; !=0 = đã đẩy (nil,err). KHÔNG tự nâng quyền. */
static int perm_gate(lua_State *L, const char *cap, const char *api){
    int s = perm_query(cap);
    if(s == MOC_PERM_DENIED || s == MOC_PERM_RESTRICTED){
        lua_pushnil(L);
        lua_pushfstring(L, "%s: quyền '%s' %s — chưa được cho phép (không tự nâng quyền)", api, cap, perm_status_name(s));
        return 2;
    }
    return 0;
}
static int l_perm_status(lua_State *L){
    const char *cap = luaL_checkstring(L,1);
    int s = perm_query(cap);
    if(s < 0){ lua_pushnil(L); lua_pushfstring(L,"permission.status: capability lạ '%s'",cap); return 2; }
    lua_pushstring(L, perm_status_name(s)); return 1;
}
static int l_perm_kind(lua_State *L){
    const char *cap = luaL_checkstring(L,1);
    const char *k = perm_cap_kind(cap);
    if(!k){ lua_pushnil(L); lua_pushfstring(L,"permission.kind: capability lạ '%s'",cap); return 2; }
    lua_pushstring(L,k); return 1;
}
static int l_perm_request(lua_State *L){
    const char *cap = luaL_checkstring(L,1);
    if(!perm_cap_kind(cap)){ lua_pushnil(L); lua_pushfstring(L,"permission.request: capability lạ '%s'",cap); return 2; }
    int s = moc_host_perm_request ? moc_host_perm_request(cap) : perm_query(cap);
    if(s < 0 || s > MOC_PERM_LIMITED) s = MOC_PERM_UNAVAILABLE;
    lua_pushstring(L, perm_status_name(s)); return 1;
}
/* permission.is_granted(cap) -> boolean, status — tránh bẫy: chuỗi "denied" vẫn là truthy trong Lua. */
static int l_perm_is_granted(lua_State *L){
    const char *cap = luaL_checkstring(L,1);
    int s = perm_query(cap);
    if(s < 0){ lua_pushnil(L); lua_pushfstring(L,"permission.is_granted: capability lạ '%s'",cap); return 2; }
    lua_pushboolean(L, s==MOC_PERM_GRANTED || s==MOC_PERM_LIMITED);
    lua_pushstring(L, perm_status_name(s)); return 2;
}
static int l_perm_list(lua_State *L){
    lua_newtable(L);
    for(int i=0; PERM_CAPS[i].cap; i++){
        lua_newtable(L);
        lua_pushstring(L, PERM_CAPS[i].kind); lua_setfield(L,-2,"kind");
        lua_pushstring(L, perm_status_name(perm_query(PERM_CAPS[i].cap))); lua_setfield(L,-2,"status");
        lua_setfield(L, -2, PERM_CAPS[i].cap);
    }
    return 1;
}

/* PLATFORM-UNSUPPORTED: API gốc không khả thi trên iOS non-JB (điều khiển app khác / bật-tắt
   radio / định danh riêng tư / xoá dữ liệu hệ thống / giả GPS). Gọi được, trả (nil, lỗi rõ);
   KHÔNG crash, KHÔNG giả PASS. Tên đầy đủ nằm ở upvalue. */
static int l_platform_unsupported(lua_State *L){
    const char *name = lua_tostring(L, lua_upvalueindex(1));
    lua_pushnil(L);
    lua_pushfstring(L, "%s: iOS non-JB không hỗ trợ (PLATFORM-UNSUPPORTED)", name ? name : "API");
    return 2;
}
/* Đặt mỗi tên trong `names` vào namespace global `ns` dưới dạng hàm PLATFORM-UNSUPPORTED.
   CHỈ đặt tên CHƯA tồn tại (không ghi đè impl thật). Tạo namespace nếu chưa có. */
static void reg_unsupported(lua_State *L, const char *ns, const char *const *names){
    lua_getglobal(L, ns);
    if(!lua_istable(L, -1)){
        lua_pop(L, 1);
        lua_newtable(L);
        lua_pushvalue(L, -1);
        lua_setglobal(L, ns);
    }
    for(int i=0; names[i]; i++){
        lua_getfield(L, -1, names[i]);
        int exists = !lua_isnil(L, -1);
        lua_pop(L, 1);
        if(!exists){
            lua_pushfstring(L, "%s.%s", ns, names[i]);   /* upvalue = tên đầy đủ */
            lua_pushcclosure(L, l_platform_unsupported, 1);
            lua_setfield(L, -2, names[i]);
        }
    }
    lua_pop(L, 1);
}
/* (văn bản[, ms giữ Shift[, chỉ kiểm]]) — nhịp giữa các phím do key.send_text trong Lua lo. */
static int l_key_send_text(lua_State *L){ size_t n; const char *s=luaL_checklstring(L,1,&n);
    int shift = (int)luaL_optinteger(L,2,0), dry = lua_toboolean(L,3);
    if(strlen(s)!=n) return luaL_error(L,"key.send_text: chuỗi chứa NUL không hợp lệ");
    if(!moc_hid_send_text) return perm_err(L,"key.send_text");
    /* Phím cần gõ đang được script GIỮ (key.down) -> từ chối TRƯỚC khi gửi: nhả của send_text sẽ nhả luôn phím
       script đang giữ (R6-04). So theo danh tính "#7:usage" (key_canon). */
    if(moc_hid_ascii_usage){
        for(size_t k=0;k<n;k++){
            unsigned us = 0; int sh = 0; char c[32];
            if(!moc_hid_ascii_usage((unsigned char)s[k], &us, &sh)) continue;   /* ngoài bảng: HID trả 2 */
            snprintf(c, sizeof c, "#7:%u", us);
            for(int i=0;i<MOC_MAXK;i++) if(gKDown[i][0] && !strcmp(gKDown[i], c)){
                lua_pushnil(L); lua_pushfstring(L,"key.send_text: phím %s đang được giữ (key.down) — nhả trước khi gõ", c); return 2; }
        }
    }
    if(dry){
        { int e = hid_unavailable(L, "key.send_text"); if(e) return e; }
        for(size_t k=0;k<n && moc_hid_ascii_usage;k++){ unsigned us; int sh; if(!moc_hid_ascii_usage((unsigned char)s[k], &us, &sh)){ lua_pushnil(L); lua_pushliteral(L,"key.send_text: chỉ hỗ trợ ký tự ASCII gõ được (bố cục US) — không gõ gì"); return 2; } }
        return ok_true(L);
    }
    int rc = shift > 0 && moc_hid_type ? moc_hid_type(s, shift) : moc_hid_send_text(s);
    if(rc == 1) return perm_err(L,"key.send_text (HID bàn phím)");
    if(rc == 2){ lua_pushnil(L); lua_pushstring(L,"key.send_text: chỉ hỗ trợ ký tự ASCII in được (bố cục US) — không gõ gì"); return 2; }
    if(rc == 3){ lua_pushnil(L); lua_pushstring(L,"key.send_text: đang giữ phím bổ trợ (Shift/Ctrl/Alt/Cmd qua key.down) — nhả trước khi gõ"); return 2; }
    if(rc == 4){ lua_pushnil(L); lua_pushstring(L,"key.send_text: gửi sự kiện HID thất bại giữa chừng (đã nhả các phím vừa nhấn)"); return 2; }
    if(rc == 5){ lua_pushnil(L); lua_pushstring(L,"key.send_text: gửi sự kiện HID thất bại — còn phím chưa nhả được (sẽ thử nhả lại khi script kết thúc)"); return 2; }
    if(rc) return host_err(L,"key.send_text");
    return ok_true(L); }
/* key._paste([chỉ_kiểm]) — Cmd+V native (HID.c moc_hid_paste), dùng nội bộ cho sys.input_text chữ ngoài ASCII.
   Không nhường lượt giữa down/up (task bị kill không thể làm kẹt Cmd/V); từ chối khi đang giữ phím bổ trợ
   hoặc phím V (qua key.down) — không đổi trạng thái phím script đang giữ. */
extern int moc_hid_paste(int dry_run) __attribute__((weak));
static long nap_part(double ms);
static int l_key_paste(lua_State *L){
    int dry = lua_toboolean(L,1), enter = lua_toboolean(L,2);   /* enter: kiểm thêm RETURN (#7:40) không bị giữ */
    if(gClosing){ lua_pushnil(L); lua_pushstring(L,"sys.input_text: script đang kết thúc"); return 2; }
    { int e = hid_unavailable(L, "sys.input_text"); if(e) return e; }
    if(!moc_hid_paste) return perm_err(L,"sys.input_text (dán Cmd+V)");
    for(int i=0;i<MOC_MAXK;i++){
        if(!strcmp(gKDown[i],"#7:25") || !strcmp(gKDown[i],"v") || !strcmp(gKDown[i],"V")){
            lua_pushnil(L); lua_pushstring(L,"sys.input_text: đang giữ phím V (key.down) — nhả trước khi nhập"); return 2; }
        if(enter && (!strcmp(gKDown[i],"#7:40") || !strcmp(gKDown[i],"RETURN") || !strcmp(gKDown[i],"ENTER"))){
            lua_pushnil(L); lua_pushstring(L,"sys.input_text: đang giữ phím RETURN (key.down) — nhả trước khi nhập"); return 2; }
    }
    /* As the original does (measured): 300 ms between the new pasteboard and Cmd+V. The application in front hears of the new text through a notification; asked for it 15 ms later it pasted nothing
       in one of three tries. No other thread of the script runs meanwhile, or it could change the pasteboard. */
    if(!dry){ double end = run_clock() + 0.3, left; while((left = end - run_clock()) > 0){ if(stop_now()) return stop_error(L); moc_usleep(nap_part(left*1000)); } }
    int rc = moc_hid_paste(dry);
    if(rc == 3){ lua_pushnil(L); lua_pushstring(L,"sys.input_text: đang giữ phím bổ trợ (Shift/Ctrl/Alt/Cmd qua key.down) — nhả trước khi nhập"); return 2; }
    if(rc == 4){ lua_pushnil(L); lua_pushstring(L,"sys.input_text: gửi Cmd+V thất bại (đã nhả các phím vừa nhấn)"); return 2; }
    if(rc == 5){ lua_pushnil(L); lua_pushstring(L,"sys.input_text: gửi Cmd+V thất bại — còn phím chưa nhả được (sẽ thử nhả lại khi script kết thúc)"); return 2; }
    if(rc) return perm_err(L,"sys.input_text (HID bàn phím)");
    return ok_true(L); }
static int l_touch_show_pose(lua_State *L){ int on=lua_toboolean(L,1);
    if(!moc_hid_show_pose) return perm_err(L,"touch.show_pose");
    if(moc_hid_show_pose(on)) return host_err(L,"touch.show_pose");
    return ok_true(L); }
/* iOS has no way to feed fake sensor values, so there is no host function to call: arguments are checked, then nil and the reason. */
static int l_accel_simulate(lua_State *L){ luaL_checknumber(L,1); luaL_checknumber(L,2); luaL_checknumber(L,3); return perm_err(L,"accelerometer.simulate"); }
static int l_accel_shake(lua_State *L){ return perm_err(L,"accelerometer.shake"); }
static int l_accel_rot(lua_State *L, int o){ (void)o; return perm_err(L,"accelerometer.rotate_home"); }
static int l_accel_rot_top(lua_State *L){ return l_accel_rot(L,1); }
static int l_accel_rot_bottom(lua_State *L){ return l_accel_rot(L,2); }
static int l_accel_rot_left(lua_State *L){ return l_accel_rot(L,3); }
static int l_accel_rot_right(lua_State *L){ return l_accel_rot(L,4); }
/* "bad argument #1(x) to 'screen.get_color' (number expected, got no value)": the original's wording for the screen functions; scripts compare it. */
static const char *arg_kind(lua_State *L, int i){ return lua_isnone(L,i) ? "no value" : lua_type(L,i) == LUA_TNUMBER ? (lua_isinteger(L,i) ? "integer" : "float") : luaL_typename(L,i); }
/* The function as the calling line of the script names it, "field 'get_color'", "local 'f'"; the full name when no line of Lua made the call (pcall(f, ...)). */
static const char *called_as(lua_State *L, const char *fn){
    lua_Debug by, me; if(!lua_getstack(L,1,&by) || !lua_getinfo(L,"lS",&by) || by.currentline<=0) return lua_pushfstring(L,"'%s'",fn);
    size_t n=strlen(by.source); int ours=*by.source=='=' && (!strcmp(by.source,"=xtouchpr") || (n>4 && !strcmp(by.source+n-4,".lua")));      /* one of our own parts in between: its names say nothing to the script */
    if(!ours && lua_getstack(L,0,&me) && lua_getinfo(L,"n",&me) && me.name && *me.namewhat) return lua_pushfstring(L,"%s '%s'",me.namewhat,me.name);
    const char *dot=strrchr(fn,'.'); return lua_pushfstring(L,"%s '%s'",dot?"field":"global",dot?dot+1:fn);
}
static int arg_fail(lua_State *L, int i, const char *arg, const char *fn, const char *want){
    const char *got = arg_kind(L,i), *name = called_as(L,fn);             /* in this order: the name stays on the stack and would be the missing argument */
    return luaL_error(L,"bad argument #%d(%s) to %s (%s expected, got %s)",i,arg,name,want,got);
}
static double arg_number(lua_State *L, int i, const char *arg, const char *fn, const char *want){ int ok; double v = lua_tonumberx(L,i,&ok); if(!ok) arg_fail(L,i,arg,fn,want); return v; }
/* Phiên màn hình — logic C thuần (không cần quyền): hướng toạ độ + giữ khung. */
static int set_orien(lua_State *L, lua_Integer o){
    if(o < 0) o = 0;                                                         /* clamped, as observed on the original */
    if(o > 3) o = 3;
    int old = gOrien;
    if(old != o && gKeep && gFrame){
        static const int turns[] = {0,1,3,2};
        int d = turns[(turns[o]-turns[old]+4)%4];
        int w = d==3 ? gFW : gFH, h = d==3 ? gFH : gFW;
        unsigned char *buf = malloc((size_t)w*h*4);
        if(!buf) return luaL_error(L,"screen.init: hết bộ nhớ");
        if(turn_pixels((uint32_t*)(void*)buf,(const uint32_t*)(void*)gFrame,gFW,gFH,d)){ free(buf); return stop_error(L); }
        if(!old){ free_upright(); gUpright=gFrame; gUW=gFW; gUH=gFH; } else free(gFrame);
        gFrame=buf; gFW=w; gFH=h;
    } else if(old!=o) free_frame();
    gOrien=(int)o; lua_pushinteger(L,old); return 1;                          /* previous coordinate system, as documented; same for the four init_home_on_* aliases */
}
static int l_screen_init(lua_State *L){ return set_orien(L,scaled(arg_number(L,1,"orien","screen.init","number"),1)); }
static int l_screen_init_home_bottom(lua_State *L){ return set_orien(L,0); }
static int l_screen_init_home_right(lua_State *L){ return set_orien(L,1); }
static int l_screen_init_home_left(lua_State *L){ return set_orien(L,2); }
static int l_screen_init_home_top(lua_State *L){ return set_orien(L,3); }
static int l_screen_unkeep(lua_State *L){ (void)L; gKeep = 0; return 0; }      /* the memory stays for the next picture, as after a single get_color */
static int l_screen_keep(lua_State *L){                                     /* screen.keep([boolean]): no result on success, like unkeep */
    if(lua_gettop(L) && !lua_isnil(L,1) && !lua_isboolean(L,1)) return arg_fail(L,1,"keep","screen.keep","opt.boolean");
    if(lua_isboolean(L,1) && !lua_toboolean(L,1)) return l_screen_unkeep(L);
    gKeep = 0;
    if(!ensure_frame()){ lua_pushnil(L); lua_pushstring(L,"screen.keep: chụp màn hình chưa khả dụng (cần quyền)"); return 2; }
    gKeep = 1; return 0;
}
static int l_screen_orientation(lua_State *L){ lua_pushinteger(L, gOrien); return 1; }
static int l_screen_rotate(lua_State *L){ double o=luaL_checknumber(L,1); if(o!=floor(o)) return luaL_argerror(L,1,"number has no integer representation"); return set_orien(L,scaled(luaL_checknumber(L,1),1)); }
static int l_screen_set_scale(lua_State *L){
    double x = arg_number(L,1,"x_scale","screen.set_scale","number"), y = arg_number(L,2,"y_scale","screen.set_scale","number");
    if(!(x > 0)) x = 1;                                                      /* 0 and below count as 1, as observed */
    if(!(y > 0)) y = 1;
    gScaleX = x; gScaleY = y; return 0;
}
static int l_screen_set_dev_size(lua_State *L){                              /* the script was written for a screen of dev_width x dev_height */
    double w = arg_number(L,1,"dev_width","screen.set_dev_size","integer"), h = arg_number(L,2,"dev_height","screen.set_dev_size","integer"), W=0, H=0;
    if(w != floor(w) || h != floor(h)) return luaL_error(L,"bad argument #%d(%s) to %s (integer expected, got float)",w!=floor(w)?1:2,w!=floor(w)?"dev_width":"dev_height",called_as(L,"screen.set_dev_size"));
    if(w == 0 || h == 0) return luaL_error(L,"bad argument #%d to '?' (number has no integer representation)",w==0?1:2);
    if(moc_host_screen_size(&W,&H) || W <= 0 || H <= 0) return luaL_error(L,"screen.set_dev_size: chưa đọc được kích thước màn hình");
    gScaleX = W/w; gScaleY = H/h; return 0;                                  /* always the upright screen, whatever screen.init says: a script held sideways gives the upright size too */
}
static int l_screen_is_keeped(lua_State *L){ lua_pushboolean(L, gKeep); return 1; }
static void push_coord(lua_State *L, double v){ if(v == floor(v) && fabs(v) < 1e15) lua_pushinteger(L,(lua_Integer)v); else lua_pushnumber(L,v); }      /* documented as integers */
/* rotate_xy(x, y, o): toạ độ dọc (hướng 0) -> toạ độ trong hệ hướng o. */
static int l_screen_rotate_xy(lua_State *L){
    double x = arg_number(L,1,"x","screen.rotate_xy","number"), y = arg_number(L,2,"y","screen.rotate_xy","number");
    double turned = arg_number(L,3,"orien","screen.rotate_xy","integer"); if(turned != floor(turned)) return luaL_error(L,"bad argument #3(orien) to %s (integer expected, got float)",called_as(L,"screen.rotate_xy"));
    lua_Integer o = (lua_Integer)scaled(turned,1);
    if(o < 0) o = 0;                                                         /* clamped, as screen.init does */
    if(o > 3) o = 3;
    double w=0, h=0;
    if(moc_host_screen_size(&w,&h) || w<=0 || h<=0) return luaL_error(L,"screen.rotate_xy: chưa đọc được kích thước màn hình");
    double lx, ly; phys_to_orien((int)o, w, h, x, y, &lx, &ly);
    push_coord(L,lx); push_coord(L,ly); return 2;
}

/* ---------- screen ---------- */
/* Size in the current LOGICAL orientation (screen.init 1/2 swap width/height), matching screen.image()/get_color. Internal use only. */
static int logical_size(double *w, double *h){
    if(moc_host_screen_size(w,h)) return 1;
    if(gOrien == 1 || gOrien == 2){ double t = *w; *w = *h; *h = t; }
    return 0;
}
static int l_screen_size(lua_State *L){
    double w=0,h=0; if(moc_host_screen_size(&w,&h)) return luaL_error(L,"screen.size: chưa sẵn sàng");                          /* documented as independent of orientation; screen.init does not list screen.size */
    lua_pushinteger(L,(lua_Integer)w); lua_pushinteger(L,(lua_Integer)h); return 2;
}
static int l_screen_view(lua_State *L){ double w=0,h=0; if(logical_size(&w,&h)) return luaL_error(L,"screen: chưa sẵn sàng"); lua_pushinteger(L,(lua_Integer)w); lua_pushinteger(L,(lua_Integer)h); return 2; }      /* for screen.ocr_text in handbook.lua */
static int l_screen_view_scale(lua_State *L){ lua_pushnumber(L,gScaleX); lua_pushnumber(L,gScaleY); return 2; }      /* of screen.set_scale and set_dev_size, for the regions of find_image and ocr_text */
static int l_screen_scale_factor(lua_State *L){   /* hệ số điểm ảnh (= device.screen_scale) */
    double v=0; if(moc_host_device_num("screen_scale",&v)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L,v); return 1;
}
static int l_screen_logical(lua_State *L){        /* kích thước logic (points) w,h */
    double w=0,h=0; if(moc_host_device_num("logical_w",&w) || moc_host_device_num("logical_h",&h)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L,w); lua_pushnumber(L,h); return 2;
}
static int l_screen_snapshot(lua_State *L){
    int keep = gKeep; gKeep = 0; int ok = ensure_frame(); gKeep = keep;      /* a new picture, also after screen.keep */
    if(!ok) return luaL_error(L,"screen.snapshot: chụp màn hình chưa khả dụng (cần quyền)");
    lua_pushinteger(L,gFW); lua_pushinteger(L,gFH); return 2;
}
static int l_screen_color(lua_State *L){
    int x=(int)luaL_checkinteger(L,1), y=(int)luaL_checkinteger(L,2);
    if(!ensure_frame()) return luaL_error(L,"screen.color: chụp màn hình chưa khả dụng (cần quyền)");
    if(x<0||y<0||x>=gFW||y>=gFH) return luaL_error(L,"screen.color: toạ độ ngoài màn hình");
    int r,g,b; px(gFrame,gFW,x,y,&r,&g,&b);
    lua_pushinteger(L,r); lua_pushinteger(L,g); lua_pushinteger(L,b); return 3;
}
/* Colour of one point, black outside the screen (observed on the original, for is_colors as well). */
static int area_frame(int l, int t, int r, int b){ return (!gKeep && part_frame(l,t,r,b)) || ensure_frame(); }
static int screen_point(lua_State *L, const char *fn, int *r, int *g, int *b){
    double X = arg_number(L,1,"x",fn,"number"), Y = arg_number(L,2,"y",fn,"number");
    if(!isfinite(X+Y)){ char t[32]; snprintf(t,sizeof t,"%g",isfinite(X)?Y:X); return luaL_error(L,"bad argument #%d(%s) to %s (number expected, got %s)",isfinite(X)?2:1,isfinite(X)?"y":"x",called_as(L,fn),t); }
    int x = scaled(X,point_scale(0)), y = scaled(Y,point_scale(1)); *r = *g = *b = 0;
    if(!area_frame(x,y,x,y)) return luaL_error(L,"%s: chụp màn hình chưa khả dụng (cần quyền)",fn);
    if(x>=0 && y>=0 && x<gFW && y<gFH) px(gFrame,gFW,x,y,r,g,b);
    return 0;
}
static int l_screen_get_color(lua_State *L){ int r,g,b; screen_point(L,"screen.get_color",&r,&g,&b); lua_pushinteger(L,(r<<16)|(g<<8)|b); return 1; }
static int l_screen_get_color_rgb(lua_State *L){ int r,g,b; screen_point(L,"screen.get_color_rgb",&r,&g,&b); lua_pushinteger(L,r); lua_pushinteger(L,g); lua_pushinteger(L,b); return 3; }
static int l_screen_width(lua_State *L){ l_screen_size(L); lua_pop(L,1); return 1; }
static int l_screen_height(lua_State *L){ return l_screen_size(L) == 2; }
static int color_flag(lua_State *L,int i,const char *key,int def){
    if(!lua_istable(L,i)) return def;
    lua_getfield(L,i,key);
    int v=lua_isnil(L,-1)?def:lua_toboolean(L,-1); lua_pop(L,1); return v;
}
typedef struct OwnBox { void *p; struct OwnBox *next; } OwnBox;
static OwnBox *ownbox_new(lua_State *L);
static lua_Integer color_at(lua_State *L,int i,int k,lua_Integer def){
    lua_rawgeti(L,i,k); lua_Integer v=luaL_optinteger(L,-1,def); lua_pop(L,1); return v;
}
/* A number of a table: a wrong type is the default, a number outside the range is moved to its end (observed on the original). */
static int color_num(lua_State *L,int i,const char *key,int def,int min,int max){
    if(!lua_istable(L,i)) return def;
    lua_getfield(L,i,key); int ok; double v=lua_tonumberx(L,-1,&ok); lua_pop(L,1); if(!ok) return def;
    return v<min?min:v>max?max:v==v?(int)v:def;
}
/* Which values count, as observed. Pictures: any number for max_miss, a text as well for xy_tolerance; the screen (a == 1): whole numbers for both. csim_algorithm: whole numbers. */
static int color_whole(lua_State *L,int i,const char *key,int max){
    if(!lua_istable(L,i)) return 0;
    lua_getfield(L,i,key); lua_Integer v=lua_isinteger(L,-1)?lua_tointeger(L,-1):0; lua_pop(L,1); return v<0?0:v>max?max:(int)v;
}
static int color_plain(lua_State *L,int i,const char *key,int def,int min,int max){      /* a text is no number here */
    if(!lua_istable(L,i)) return def;
    lua_getfield(L,i,key); int is=lua_type(L,-1)==LUA_TNUMBER; lua_pop(L,1); return is?color_num(L,i,key,def,min,max):def;
}
static int color_alg(lua_State *L,int i){ int v=color_whole(L,i,"csim_algorithm",3); return v==1||v==2?v:0; }
#define FIND_USAGE "integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected"
#define IS_USAGE   "table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected"
/* A value as the original writes it into the messages of screen.is_colors and screen.find_color: {[1] = 1,[2] = "x",a = 3,}. Pushes the text. */
static void told_text(lua_State *L, const char *t, size_t n){                 /* quoted like %q */
    luaL_Buffer b; luaL_buffinit(L,&b); luaL_addchar(&b,'"');
    for(size_t i=0;i<n;i++){ if(t[i]=='"' || t[i]=='\\' || t[i]=='\n') luaL_addchar(&b,'\\'); if(t[i]) luaL_addchar(&b,t[i]); else luaL_addstring(&b,"\\0"); }
    luaL_addchar(&b,'"'); luaL_pushresult(&b);
}
static void told_value(lua_State *L, int i, int depth, int *left){             /* left: values still to be written out, for a table that holds itself */
    i=lua_absindex(L,i); --*left; luaL_checkstack(L,12,NULL); int kind=lua_type(L,i); size_t n;
    if(kind==LUA_TNUMBER && !lua_isinteger(L,i)){ char t[40]; snprintf(t,sizeof t,"%.14g",lua_tonumber(L,i)); lua_pushstring(L,t); return; }
    if(kind!=LUA_TTABLE || depth>8){ const char *t=luaL_tolstring(L,i,&n); if(kind!=LUA_TNUMBER && kind!=LUA_TBOOLEAN && kind!=LUA_TNIL){ told_text(L,t,n); lua_remove(L,-2); } return; }
    lua_pushliteral(L,"{"); int text=lua_gettop(L), count=0;
    for(lua_pushnil(L);*left>0 && count<200 && lua_next(L,i);count++){      /* text, key, value */
        lua_pushvalue(L,text); const char *k=lua_type(L,-3)==LUA_TSTRING?lua_tolstring(L,-3,&n):NULL; int name=k && n>0 && !isdigit((unsigned char)*k); for(size_t c=0;name && c<n;c++) name=isalnum((unsigned char)k[c]) || k[c]=='_';
        if(name) lua_pushfstring(L,"%s = ",k); else { told_value(L,-3,depth+1,left); lua_pushfstring(L,"[%s] = ",lua_tostring(L,-1)); lua_remove(L,-2); }
        told_value(L,-3,depth+1,left); lua_pushliteral(L,","); lua_concat(L,4); lua_replace(L,text); lua_pop(L,1);
    }
    lua_settop(L,text); lua_pushliteral(L,"}"); lua_concat(L,2);
}
static int whole_at(lua_State *L, int t, int k, int none){                     /* t[k] is a whole number (no text), or nothing where that is allowed */
    int kind=lua_rawgeti(L,t,k), ok=kind==LUA_TNUMBER?lua_tonumber(L,-1)==floor(lua_tonumber(L,-1)):none && kind==LUA_TNIL; lua_pop(L,1); return ok; }
/* The points of screen.is_colors (is) and screen.find_color, checked before anything else; *offsets: the form of the first point. */
static void screen_points(lua_State *L, int a, int is){
    size_t n=lua_rawlen(L,a); int offsets=0; const char *fn=is?"screen.is_colors":"screen.find_color";
    for(size_t i=1;i<=n;i++){
        if(!(i&4095) && stop_now()){ stop_error(L); return; }
        int good=lua_rawgeti(L,a,(lua_Integer)i)==LUA_TTABLE, p=lua_gettop(L);
        if(good){ int c=lua_rawgeti(L,p,3); if(i==1 && !is) offsets=c==LUA_TTABLE; good=whole_at(L,p,1,0) && whole_at(L,p,2,0) && (offsets?c==LUA_TTABLE && whole_at(L,p+1,1,0) && whole_at(L,p+1,2,1):whole_at(L,p,3,0) && (is || whole_at(L,p,4,1))); }
        if(!good){ int left=1000; if(lua_istable(L,p)) told_value(L,p,0,&left); else lua_pushstring(L,luaL_typename(L,p));
            const char *got=lua_tostring(L,-1), *name=called_as(L,fn);            /* in this order, as in arg_fail */
            luaL_error(L,"bad argument #1(colors)[%d] to %s (table as {x:integer, y:integer, %s} expected, got %s)",(int)i,name,is?"color:integer":offsets?"{color:integer[, color_offset:integer]}":"color:integer[, csim:integer]",got); return; }
        lua_settop(L,p-1);
    }
}
/* Error for point k (table at index j, colour at its field 3). */
static int point_fail(lua_State *L,int a,int j,int k,int fixed,int offsets){
    char xy[2][32]; for(int i=0;i<2;i++){ lua_rawgeti(L,j,i+1); snprintf(xy[i],sizeof xy[i],"%s",luaL_tolstring(L,-1,NULL)); lua_pop(L,2); }
    for(int i=0;i<2 && fixed;i++){ lua_rawgeti(L,j,i+1); const char *none=arg_kind(L,-1); int number=lua_isnumber(L,-1); lua_pop(L,1); if(number) continue;                      /* the first field that is missing is the one named */
        if(i) lua_pushfstring(L,"index [%d] type error, table as {x:integer, *y:integer*, color:integer[, color_sim:integer]} expected got {%s, *y:%s*, color:?[, color_sim:?]}",k,xy[0],none);
        else lua_pushfstring(L,"index [%d] type error, table as {*x:integer*, y:integer, color:integer[, color_sim:integer]} expected got {*x:%s*, y:?, color:?[, color_sim:?]}",k,none);
        return luaL_argerror(L,a,lua_tostring(L,-1)); }
    lua_rawgeti(L,j,3); if(offsets && lua_istable(L,-1)) lua_rawgeti(L,-1,1);
    const char *kind=arg_kind(L,-1);
    if(offsets) lua_pushfstring(L,"index [%d] type error, expected table as {x:integer, y:integer, {*color:integer*[, color_offset:integer]}} got {%s, %s, {*color:%s*[, color_offset:?]}}",k,xy[0],xy[1],kind);
    else if(fixed) lua_pushfstring(L,"index [%d] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {%s, %s, *color:%s*[, color_sim:?]}",k,xy[0],xy[1],kind);
    else lua_pushfstring(L,"index [%d] type error, expected table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} got {%s, %s, *color:%s*[, color_sim:?]}",k,xy[0],xy[1],kind);
    return luaL_argerror(L,a,lua_tostring(L,-1));
}
/* img:is_colors: field k of point i (on top of the stack) is of the wrong type t. Fields before it are shown, those behind it are "?". */
static void point_kind(lua_State *L,int a,int i,int k,int t){
    static const char *const name[4]={"x","y","color","color_sim"}; const char *kind=lua_typename(L,t); int p=lua_gettop(L); luaL_Buffer b; char one[80];
    luaL_buffinit(L,&b); snprintf(one,sizeof one,"index [%d] type error, table as {",i); luaL_addstring(&b,one);
    for(int f=1;f<=4;f++){ const char *star=f==k?"*":""; snprintf(one,sizeof one,"%s%s%s:integer%s%s",f==4?"[, ":f>1?", ":"",star,name[f-1],star,f==4?"]":""); luaL_addstring(&b,one); }
    luaL_addstring(&b,"} expected got {");
    for(int f=1;f<=4;f++){
        const char *open=f==4 && k<4?"[, ":f>1?", ":"", *shut=f==4 && k<4?"]":"";
        if(f>k) snprintf(one,sizeof one,"%s%s:?%s",open,name[f-1],shut); else if(f==k) snprintf(one,sizeof one,"%s*%s:%s*",open,name[f-1],kind);
        else { lua_rawgeti(L,p,f); if(f==3) snprintf(one,sizeof one,"%s0x%06x",open,(unsigned)lua_tointeger(L,-1)); else snprintf(one,sizeof one,"%s%d",open,(int)lua_tointeger(L,-1)); lua_pop(L,1); }
        luaL_addstring(&b,one);
    }
    luaL_addchar(&b,'}'); luaL_pushresult(&b); luaL_argerror(L,a,lua_tostring(L,-1));
}
/* The table of points at index a -> rules in a userdata on the top of the stack. *offsets (find_color only): the points are {x, y, {colour, offset}}. */
static CfRule *color_points(lua_State *L,int a,size_t *count,int fixed,int alg,int degree,int *offsets){
    size_t n=lua_rawlen(L,a); if(n>100000){ luaL_error(L,"bảng điểm quá lớn"); return NULL; }
    if(a==1) screen_points(L,a,fixed);
    CfRule *r=(CfRule*)lua_newuserdatauv(L,(n?n:1)*sizeof *r,0); memset(r,0,(n?n:1)*sizeof *r);
    for(size_t i=0;i<n;i++){
        if(!(i%4096) && stop_now()){ stop_error(L); return NULL; }
        if(lua_rawgeti(L,a,(lua_Integer)i+1)!=LUA_TTABLE){
            if(fixed) lua_pushfstring(L,"index [%d] type error, table as {x:integer, y:integer, color:integer[, color_sim:integer]} expected got %s",(int)i+1,luaL_typename(L,-1));
            luaL_argerror(L,a,fixed?lua_tostring(L,-1):FIND_USAGE); return NULL; }
        if(fixed && a!=1) for(int k=1;k<=4;k++){                            /* img:is_colors takes numbers only, no text; the fourth may be left out */
            int t=lua_rawgeti(L,-1,k), whole=1; if(t==LUA_TNUMBER) lua_tointegerx(L,-1,&whole);
            if(t!=LUA_TNUMBER && !(k==4 && t==LUA_TNIL)){ lua_pop(L,1); point_kind(L,a,(int)i+1,k,t); return NULL; }
            if(!whole){ luaL_argerror(L,-1,"number has no integer representation"); return NULL; } lua_pop(L,1);
        }
        int j=lua_gettop(L), kind=lua_rawgeti(L,j,3), okx, oky; lua_rawgeti(L,j,1); lua_rawgeti(L,j,2);
        double x=lua_tonumberx(L,-2,&okx), y=lua_tonumberx(L,-1,&oky); lua_pop(L,2);
        if(!i && !fixed){ if(kind!=LUA_TNUMBER && kind!=LUA_TTABLE){ luaL_argerror(L,a,FIND_USAGE); return NULL; } *offsets=kind==LUA_TTABLE; }
        if(!okx || !oky || kind!=(!fixed && *offsets?LUA_TTABLE:LUA_TNUMBER)){ point_fail(L,a,j,(int)i+1,fixed,!fixed && *offsets); return NULL; }      /* one form per list */
        if(kind==LUA_TTABLE){
            int c=lua_gettop(L), ok; lua_rawgeti(L,c,1); lua_rawgeti(L,c,2); lua_Integer color=lua_tointegerx(L,-2,&ok), off=lua_tointeger(L,-1); lua_pop(L,2);
            if(!ok || lua_rawlen(L,c)<1){ point_fail(L,a,j,(int)i+1,fixed,1); return NULL; }
            /* The handbook calls offsets above 0xff000000 "inverse matching"; the original accepted every pixel for them, 0xff101010 as well as 0xff000001. */
            if(off>=0xff000000LL) cf_degree(r+i,(uint32_t)color,0,0,0); else cf_offset(r+i,(uint32_t)color,(uint32_t)off);
        } else {
            int ok; lua_Integer color=lua_tointegerx(L,-1,&ok); if(!ok){ point_fail(L,a,j,(int)i+1,fixed,0); return NULL; }
            lua_rawgeti(L,j,4); if(!fixed && a!=1 && !lua_isnil(L,-1) && lua_type(L,-1)!=LUA_TNUMBER){
                const char *kind4=luaL_typename(L,-1); char c6[16]; snprintf(c6,sizeof c6,"0x%06x",(unsigned)color); lua_rawgeti(L,j,1); lua_rawgeti(L,j,2);
                lua_pushfstring(L,"index [%d] type error, expected table as {x:integer, y:integer, color:integer[, *color_sim:integer*]} got {%s, %s, %s, *color_sim:%s*}",(int)i+1,luaL_tolstring(L,-2,NULL),luaL_tolstring(L,-2,NULL),c6,kind4);
                return luaL_argerror(L,a,lua_tostring(L,-1)),NULL; }
            double own=lua_tonumberx(L,-1,&ok); lua_pop(L,1); int s=ok && !(fixed && a==1)?scaled(own,1):degree;      /* screen.is_colors pays no attention to a fourth number */
            if(ok && fixed && a!=1 && own!=floor(own)) return luaL_argerror(L,-1,"number has no integer representation"),NULL;
            if(!fixed && ok) s=(signed char)(unsigned char)(s&255);            /* observed: one signed byte, 200 is -56 */
            if(fixed) cf_degree(r+i,(uint32_t)color,s,alg,0);                 /* a negative degree is just a low one here */
            else if(s<0) cf_degree(r+i,(uint32_t)color,-s,alg,1);
            else if(s<100) cf_degree(r+i,(uint32_t)color,s,alg,0);
            else { cf_offset(r+i,(uint32_t)color,0); if(color<0 || color>0xffffff) r[i].kind=CF_NONE; }      /* 100: the same colour */
        }
        r[i].x=scaled(x,1); r[i].y=scaled(y,1); if(r[i].x>1000000 || r[i].x<-1000000 || r[i].y>1000000 || r[i].y<-1000000){ luaL_error(L,"toạ độ ngoài khoảng"); return NULL; }
        lua_settop(L,j-1);
    }
    *count=n; return r;
}
/* Colour as get_color returns it: transparent pixels keep the stored one. */
static inline void img_shown(const unsigned char *p,unsigned char o[3]){ if(p[3]==255 || !p[3]) memcpy(o,p,3); else for(int k=0;k<3;k++) o[k]=(unsigned char)((p[k]*p[3]+127)/255); }
/* The pixels to search: the image itself, or a copy (owned by a new slot of the stack) when the rows t..b hold partly transparent pixels. */
static const unsigned char *img_search_pixels(lua_State *L,Img *im,int t,int b){
    OwnBox *own=ownbox_new(L); size_t w=(size_t)im->w; if(im->opaque) return im->rgba;
    if(t<=b && px_opaque(im->rgba+4*w*(size_t)t,w*(size_t)(b-t+1))){ if(!t && b==im->h-1) im->opaque=1; return im->rgba; }
    size_t n=w*(size_t)im->h*4; unsigned char *v=(unsigned char*)malloc(n); if(!v){ luaL_error(L,"image: hết bộ nhớ"); return NULL; } own->p=v;
    memcpy(v,im->rgba,n); for(size_t i=0;i<n;i+=4) if(im->rgba[i+3]!=255) img_shown(im->rgba+i,v+i);
    return v;
}
/* Arguments of the screen functions that may be left out: the original names them. */
static void screen_opt(lua_State *L,int i,const char *name,const char *fn,const char *want){
    if(lua_isnoneornil(L,i)) return;
    int ok; lua_tonumberx(L,i,&ok); if(!ok) arg_fail(L,i,name,fn,want);
}
static int color_is(lua_State *L,int a){                                    /* screen.is_colors(points[, degree]), img:is_colors */
    if(!lua_istable(L,a)) return a==1?arg_fail(L,a,"colors","screen.is_colors","table"):luaL_argerror(L,a,IS_USAGE);
    if(a==1) screen_opt(L,2,"color_sim","screen.is_colors","opt.number");
    if(a==1 && !lua_rawlen(L,a)) return luaL_error(L,"bad argument #1(colors) to %s (table as {{x:integer, y:integer, color:integer}, ...} expected, got {})",called_as(L,"screen.is_colors"));
    int miss=a==1?color_whole(L,a,"max_miss",1000000):color_plain(L,a,"max_miss",0,0,1000000), rad=a==1?color_whole(L,a,"xy_tolerance",100000):color_num(L,a,"xy_tolerance",0,0,100000);
    lua_Integer d=a==1 && lua_type(L,2)==LUA_TNUMBER && lua_tonumber(L,2)<0?1:luaL_optinteger(L,a+1,a==1?100:90); size_t n;      /* below 0 is 1 on the screen: black passes for grey 199, not for 200, whatever the number (observed 27 Dec 2026) */
    const CfRule *r=color_points(L,a,&n,1,a==1?0:color_alg(L,a),d>1000?1000:d<-1000?-1000:(int)d,NULL);      /* csim_algorithm: ignored by the original's screen.is_colors */
    Img *im=a==2?check_img(L,1):NULL;
    if(!im){
        int area[4]={INT_MAX,INT_MAX,0,0};
        for(size_t i=0;i<n;i++){ int p[2]={scaled(r[i].x,point_scale(0)),scaled(r[i].y,point_scale(1))}; for(int k=0;k<2;k++){ if(p[k]-rad<area[k]) area[k]=p[k]-rad; if(p[k]+rad>area[k+2]) area[k+2]=p[k]+rad; } }
        if(!area_frame(area[0],area[1],area[2],area[3])) return luaL_error(L,"screen: chụp màn hình chưa khả dụng (cần quyền)");
    }
    int w=im?im->w:gFW,h=im?im->h:gFH,bad=0,wide=!im && w>h && (gOrien==1||gOrien==2)?h:w;      /* wide: with a tolerance the original finds nothing beyond the width of the upright screen */
    const unsigned char *buf=im?im->rgba:gFrame; static const unsigned char black[4]={0,0,0,255};
    for(size_t i=0;i<n && bad<=miss;i++){
        int x=im?r[i].x:scaled(r[i].x,point_scale(0)), y=im?r[i].y:scaled(r[i].y,point_scale(1)), hit=0; unsigned char q[3];
        if(!rad){                                                            /* outside: black, but not for a point with a tolerance */
            ptrdiff_t at=(ptrdiff_t)y*w+x; if(x<w && y<h && (im?at>=0:x>=0 && y>=0)) img_shown(buf+4*at,q); else memcpy(q,black,3);      /* left of a picture lies the end of the row before, as observed */
            hit=cf_hit(r+i,q);
        }
        for(int v=y>rad?y-rad:0;rad && v<=y+rad && v<h && !hit;v++){
            if(stop_now()) return stop_error(L);
            for(int u=x>rad?x-rad:0;u<=x+rad && u<wide && !hit;u++){ img_shown(buf+4*((size_t)v*(size_t)w+(size_t)u),q); hit=cf_hit(r+i,q); }
        }
        bad+=!hit;
    }
    lua_pushboolean(L,bad<=miss); return 1;
}
/* {colour, offset} instead of points: the first pixel whose red, green and blue are each no further away than the offset's. Further numbers and options are ignored. */
static CfRule *color_pair(lua_State *L,int a){
    CfRule *one=(CfRule*)lua_newuserdatauv(L,sizeof *one,0); memset(one,0,sizeof *one); lua_Integer v[2];
    for(int i=0;i<2;i++){
        lua_rawgeti(L,a,i+1); int ok; v[i]=lua_tointegerx(L,-1,&ok);
        if(!ok && a==1){                                                     /* the words of screen.find_color */
            if(!lua_isnumber(L,-1)) lua_pushfstring(L,"bad argument #1 to '?' (number expected, got %s)",luaL_typename(L,-1));
            else { lua_rawgeti(L,a,1); lua_rawgeti(L,a,2); lua_pushfstring(L,"bad argument #1(color) to 'screen.find_color' (table as {color:integer[, color_offset:integer]} expected, got {[1] = %s,[2] = %s,})",lua_tostring(L,-2),lua_tostring(L,-1)); }
            lua_error(L);
        }
        if(!ok) v[i]=luaL_checkinteger(L,-1);
        lua_pop(L,1);
    }
    cf_offset(one,(uint32_t)v[0],(uint32_t)v[1]&0xffffff); return one;
}
static int color_find(lua_State *L,int a){                                  /* screen.find_color(colour or points[, degree], left, top, right, bottom), img:find_color */
    int kind=lua_type(L,a), offsets=0; size_t n=1; const CfRule *r;
    if(kind!=LUA_TNUMBER && kind!=LUA_TTABLE) return a==1?arg_fail(L,a,"color","screen.find_color","integer.table"):luaL_argerror(L,a,FIND_USAGE);
    lua_settop(L,a+5);
    int all=color_flag(L,a,"find_all",0), limit=all?color_plain(L,a,"max_results",100,1,1000000):1, miss=a==1?color_whole(L,a,"max_miss",1000000):color_plain(L,a,"max_miss",0,0,1000000), alg=color_alg(L,a);
    int order=a==1?0:color_plain(L,a,"find_order",0,0,9), exact=1; if(order>8) order=0;      /* screen.find_color has no find_order */
    int pair=0; if(kind==LUA_TTABLE){ pair=lua_rawgeti(L,a,1)==LUA_TNUMBER; lua_pop(L,1); }
    if(a==1){                                                                /* the degree is missing in the two forms with offsets */
        static const char *const NAME[]={"color_sim","left","top","right","bottom"}; int skip=pair; if(kind==LUA_TTABLE && !pair){ if(lua_rawgeti(L,a,1)==LUA_TTABLE) skip=lua_rawgeti(L,-1,3)==LUA_TTABLE; lua_settop(L,a+5); }
        for(int k=skip;k<5;k++) screen_opt(L,a+1+k-skip,NAME[k],"screen.find_color",k?"opt.integer":"opt.number");
    }
    if(pair){ r=color_pair(L,a); all=0; limit=1; miss=0; order=0; offsets=1; }
    else if(kind==LUA_TNUMBER){
        CfRule *one=(CfRule*)lua_newuserdatauv(L,sizeof *one,0); memset(one,0,sizeof *one); r=one;
        lua_Integer c=luaL_checkinteger(L,a), d=luaL_optinteger(L,a+1,100); if(d<0) d=d<-100?100:-d;
        if(d<100) cf_degree(one,(uint32_t)c,(int)d,0,0); else { cf_offset(one,(uint32_t)c,0); if(c<0 || c>0xffffff) one->kind=CF_NONE; }
    } else {
        if(!lua_rawlen(L,a)) return luaL_argerror(L,a,FIND_USAGE);
        int first=0; lua_rawgeti(L,a,1); if(lua_istable(L,-1)) first=lua_rawgeti(L,-1,3)==LUA_TTABLE; lua_settop(L,a+5);
        lua_Integer d=first?100:luaL_optinteger(L,a+1,100); if(d<0) d=d<-100?100:-d;                         /* a negative global degree counts as positive */
        exact=!first && d>=100;
        CfRule *v=color_points(L,a,&n,0,alg,d>1000?1000:(int)d,&offsets); r=v;
        for(size_t i=n;i-->0;){ v[i].x-=v[0].x; v[i].y-=v[0].y; }                                             /* the first point is the anchor; screen.set_scale moves the region only */
    }
    Img *im=a==2?check_img(L,1):NULL;
    int w=im?im->w:0, h=im?im->h:0, at=offsets?a+1:a+2, v[4], known=im!=NULL;
    if(!im && !gKeep){ double W=0,H=0; if(!logical_size(&W,&H)){ w=(int)W; h=(int)H; } }
    for(;;){
        if(!known && (w<1 || h<1)){ if(!ensure_frame()) return luaL_error(L,"screen: chụp màn hình chưa khả dụng (cần quyền)"); w=gFW; h=gFH; known=1; }
        for(int k=0;k<4;k++){
            lua_Integer z=luaL_optinteger(L,at+k,k==2?w-1:k==3?h-1:0); if(z<0) z=z<-1000000000?1000000000:-z;        /* negative limits count as positive */
            v[k]=!im && !lua_isnoneornil(L,at+k)?scaled((double)z,k&1?gScaleY:gScaleX):z>1000000000?1000000000:(int)z;
        }
        if(!v[0] && !v[1] && !v[2] && !v[3]){ v[2]=w-1; v[3]=h-1; }
        if(v[2]>=w) v[2]=w-1;
        if(v[3]>=h) v[3]=h-1;
        if(known) break;
        int lo[2]={0,0}, hi[2]={0,0}; for(size_t i=0;i<n;i++){ if(r[i].x<lo[0]) lo[0]=r[i].x; if(r[i].x>hi[0]) hi[0]=r[i].x; if(r[i].y<lo[1]) lo[1]=r[i].y; if(r[i].y>hi[1]) hi[1]=r[i].y; }
        if(!area_frame(v[0]+lo[0],v[1]+lo[1],v[2]+hi[0],v[3]+hi[1])) return luaL_error(L,"screen: chụp màn hình chưa khả dụng (cần quyền)");
        if(gFW==w && gFH==h) break;
        w=h=0;                                                               /* a picture of another size than the screen: the limits again, for it */
    }
    const unsigned char *buf=im?img_search_pixels(L,im,v[1],v[3]):gFrame; if(im) w=im->w, h=im->h;
    if(!order && exact) order=2;                                             /* default order: row by row; a list of points with a common tolerance or with offsets: in rounds */
    CfHits hits={NULL,0,0}; OwnBox *own=ownbox_new(L);
    int rc=0;
    if(!im && gOrien && gUpright && (size_t)gUW*(size_t)gUH==(size_t)w*(size_t)h){      /* the original always goes through the upright picture: which of several places comes first depends on it */
        CfRule *u=(CfRule*)lua_newuserdatauv(L,(n?n:1)*sizeof *u,0); double a[4]; memcpy(u,r,n*sizeof *u);
        for(size_t i=0;i<n;i++){ int x=r[i].x, y=r[i].y; u[i].x=gOrien==1?-y:gOrien==2?y:-x; u[i].y=gOrien==1?x:gOrien==2?-x:-y; }
        for(int k=0;k<2;k++) v[k]=v[k]>32768?32768:v[k];
        orien_to_phys(gOrien,gUW,gUH,v[0],v[1],a,a+1); orien_to_phys(gOrien,gUW,gUH,v[2],v[3],a+2,a+3); int c[4]={(int)fmin(a[0],a[2]),(int)fmin(a[1],a[3]),(int)fmax(a[0],a[2]),(int)fmax(a[1],a[3])};
        if(v[0]<=v[2] && v[1]<=v[3]) rc=cf_find(gUpright,gUW,gUH,u,(int)n,c[0],c[1],c[2],c[3],order,miss,limit,stop_now,&hits);
        for(int i=0;i<hits.count;i++){ double x, y; phys_to_orien(gOrien,gUW,gUH,hits.xy[i][0],hits.xy[i][1],&x,&y); hits.xy[i][0]=(int)x; hits.xy[i][1]=(int)y; }
    } else rc=cf_find(buf,w,h,r,(int)n,v[0],v[1],v[2],v[3],order,miss,limit,stop_now,&hits);
    own->p=hits.xy;
    if(rc==2) return stop_error(L);
    if(rc) return luaL_error(L,"find_color: hết bộ nhớ");
    if(!all){
        int x=-1, y=-1; if(hits.count){ x=hits.xy[0][0]; y=hits.xy[0][1]; }      /* pixels of the screen, also after screen.set_scale: the original does not count back */
        lua_pushinteger(L,x); lua_pushinteger(L,y); return 2;
    }
    lua_createtable(L,hits.count,0);
    for(int i=0;i<hits.count;i++){                                          /* { x, y, detail = { { color =, sim = }, ... } } */
        if(!(i&255) && stop_now()) return stop_error(L);
        int x=hits.xy[i][0], y=hits.xy[i][1]; lua_createtable(L,2,1);
        lua_pushinteger(L,x); lua_rawseti(L,-2,1); lua_pushinteger(L,y); lua_rawseti(L,-2,2);
        lua_createtable(L,(int)n,0);
        for(size_t k=0;k<n;k++){
            const unsigned char *q=buf+4*((size_t)(y+r[k].y)*(size_t)w+(size_t)(x+r[k].x)); lua_createtable(L,0,2);
            lua_pushinteger(L,q[0]<<16|q[1]<<8|q[2]); lua_setfield(L,-2,"color");
            if(!offsets){ lua_pushinteger(L,r[k].kind==CF_OFFSET?100:cf_sim(alg,abs(q[0]-r[k].c[0]),abs(q[1]-r[k].c[1]),abs(q[2]-r[k].c[2]))); lua_setfield(L,-2,"sim"); }
            lua_rawseti(L,-2,(lua_Integer)k+1);
        }
        lua_setfield(L,-2,"detail"); lua_rawseti(L,-2,i+1);
    }
    return 1;
}
static int l_screen_is_colors(lua_State *L){ return color_is(L,1); }
static int l_screen_find_color(lua_State *L){ return color_find(L,1); }
static int l_screen_ocr(lua_State *L){
    if(!ensure_frame()) return luaL_error(L,"screen.ocr: chụp màn hình chưa khả dụng (cần quyền)");
    char out[16384]; out[0]=0;
    if(moc_host_ocr(gFrame,gFW,gFH,out,sizeof out)) return luaL_error(L,"screen.ocr: nhận dạng thất bại");
    lua_pushstring(L,out); return 1;
}

/* ---------- tạm dừng script (nút "Tạm dừng" / POST /api/script/pause) ----------
   Host trả 1 khi người dùng tạm dừng. Engine CHỜ tại điểm kiểm (hook mỗi 2000 lệnh + từng bước sys.msleep) tới khi
   tiếp tục hoặc Dừng. Không chờ khi đang lua_close (finalizer phải chạy hết). Thời gian tạm dừng không tính vào
   sys.msleep. Phím/ngón đang giữ GIỮ NGUYÊN trong lúc tạm dừng (XtouchPR; hành vi gốc CHƯA XÁC MINH). */
extern int moc_host_should_pause(void) __attribute__((weak));
static double g_run_t0 = 0, g_paused_s = 0;
static void pause_point(lua_State *L){
    if(moc_std_sigflag) moc_std_sigrun(L);         /* posix.signal, sys.signal, posix.alarm */
    if(moc_std_forked) return;
    if(!moc_host_should_pause || gClosing || !moc_host_should_pause()) return;
    double t0 = run_clock();                       /* get_elapsed_ms không tính thời gian tạm dừng */
    while(moc_host_should_pause()){
        if(stop_now()){ g_paused_s += run_clock() - t0; stop_error(L); }
        moc_usleep(100000);
    }
    g_paused_s += run_clock() - t0;
}

/* ---------- sys ---------- */
extern int moc_lock_wanted;      /* Lua/compat/ffi_lock.h: another thread waits for its turn, or this callback outlived its script */
extern void moc_lock_tick(lua_State *L);
/* How long to sleep when `ms` are left, microseconds. iOS lets the timers of an application run up to a fifth too long (16 ms became 19, a swipe took twice its time): so most of the time first, then the
   rest; the loops around go by the clock. */
static long nap_part(double ms){ double us = ms > 1 ? ms*750 : ms > 0.25 ? ms*600 : ceil(ms*1000); return us > 100000 ? 100000 : us < 1 ? 1 : (long)us; }
extern double moc_jscore_idle(lua_State *L);      /* Lua/compat/ffi_jscore.c: timers of JavaScript contexts run while the script sleeps; milliseconds until the next one, -1: none */
extern int moc_jscore_contexts;
static int l_sys_msleep(lua_State *L){
    double ms = luaL_checknumber(L,1);                                  /* số thực: 0.1 ms vẫn được ngủ */
    double end = run_clock()*1000 + ms, paused = g_paused_s, left = ms;     /* by the clock: every single sleep ends a little late */
    while(left>0){
        if(stop_now()) return stop_error(L);
        pause_point(L);
        double js = moc_jscore_contexts ? moc_jscore_idle(L) : -1;
        if(js >= 0){ left = end + (g_paused_s-paused)*1000 - run_clock()*1000; if(left < 0.02) break; if(js < left) left = js > 0.05 ? js : 0.05; }
        moc_usleep(nap_part(left));
        if(__atomic_load_n(&moc_lock_wanted, __ATOMIC_RELAXED)) moc_lock_tick(L);
        left = end + (g_paused_s-paused)*1000 - run_clock()*1000; if(left < 0.02) break;
    }
    return 0;
}
static int l_hb_nap(lua_State *L){                                           /* one short sleep, over when something was pushed into a queue */
    double ms = luaL_checknumber(L,1);
    if(stop_now()) return stop_error(L);
    pause_point(L);
    if(ms > 0) moc_usleep(nap_part(ms));
    if(__atomic_load_n(&moc_lock_wanted, __ATOMIC_RELAXED)) moc_lock_tick(L);
    return 0;
}
static int l_sys_log(lua_State *L){                                    /* mọi kiểu, cách nhau bằng tab */
    int n = lua_gettop(L); luaL_Buffer b; luaL_buffinit(L,&b);
    for(int i=1;i<=n;i++){ if(i>1) luaL_addchar(&b,'\t'); luaL_tolstring(L,i,NULL); luaL_addvalue(&b); }
    luaL_pushresult(&b); moc_host_log(lua_tostring(L,-1)); return 0;
}
extern void (moc_host_toast_orien)(const char *msg, int orien) __attribute__((weak));
/* sys.toast(text [, orien]) — orien gốc: 0 home dưới · 1 phải · 2 trái · 3 trên. */
static int l_sys_toast(lua_State *L){
    const char *msg = luaL_checkstring(L,1);
    int orien;                                                          /* bỏ trống = hướng của screen.init; -1 = ẩn ngay */
    if(lua_istable(L,2)){ lua_getfield(L,2,"orien"); orien = (int)luaL_optinteger(L,-1,gOrien); lua_pop(L,1); }
    else orien = (int)luaL_optinteger(L,2,gOrien);
    if(orien == -1){ if(moc_host_toast_orien) moc_host_toast_orien("",-1); return 0; }
    if(orien<0 || orien>3) orien = 0;                                   /* 4 = device.front_orien() không đọc được */
    if(moc_host_toast_orien) moc_host_toast_orien(msg,orien); else moc_host_toast(msg);
    return 0;
}
extern double moc_host_cfversion(void);
static int l_sys_cfversion(lua_State *L){
    lua_pushnumber(L,moc_host_cfversion());
    return 1;
}
static int l_sys_tick(lua_State *L){           /* mốc thời gian đơn điệu, mili-giây */
    struct timespec ts;
#if defined(CLOCK_MONOTONIC)
    clock_gettime(CLOCK_MONOTONIC, &ts);
#else
    clock_gettime(CLOCK_REALTIME, &ts);
#endif
    lua_pushinteger(L, (lua_Integer)ts.tv_sec * 1000 + ts.tv_nsec / 1000000);
    return 1;
}
/* sys.time() -> giây Unix (số nguyên). sys.clock() -> giây đơn điệu (số thực). */
static int l_sys_time(lua_State *L){ lua_pushinteger(L,(lua_Integer)time(NULL)); return 1; }
static int l_sys_clock(lua_State *L){
    struct timespec ts;
#if defined(CLOCK_MONOTONIC)
    clock_gettime(CLOCK_MONOTONIC,&ts);
#else
    clock_gettime(CLOCK_REALTIME,&ts);
#endif
    lua_pushnumber(L,(double)ts.tv_sec + (double)ts.tv_nsec/1e9); return 1;
}
/* RNG xorshift64, seed theo thời gian lần đầu dùng (không có math lib trong engine này).
   sys.rnd()        -> số thực [0,1)
   sys.rnd(n)       -> số nguyên 1..n
   sys.rnd(a,b)     -> số nguyên a..b (a,b bất kỳ thứ tự) */
static unsigned long long g_rng = 0;
static unsigned long long rng_next(void){
    if(!g_rng){ g_rng = ((unsigned long long)time(NULL) << 16) ^ 0x9E3779B97F4A7C15ULL; if(!g_rng) g_rng = 88172645463325252ULL; }
    unsigned long long x = g_rng; x ^= x << 13; x ^= x >> 7; x ^= x << 17; g_rng = x; return x;
}
/* sys.mtime() — gốc: dấu thời gian hiện tại (mili-giây, epoch). sys.tick vẫn là đồng hồ đơn điệu. */
/* ===== proc_* — kho chuỗi + hàng đợi DÙNG CHUNG trong tiến trình app (gốc: dùng chung giữa script/daemon/web UI).
   Sống qua nhiều lần chạy script tới khi app thoát; KHÔNG ghi đĩa. Khoá mutex (Web Control có thể gọi từ luồng khác).
   Giới hạn: khoá <= 256 byte, giá trị <= 1 MiB, <= 4096 khoá, <= 10000 phần tử mỗi hàng đợi, TỔNG <= 64 MiB.
   Khoá chỉ có hàng đợi, khi hàng đợi rỗng (pop hết / clear) -> tự gỡ (không chiếm chỗ khoá). */
#ifndef _WIN32
#include <pthread.h>
#include <fcntl.h>
#include <stdatomic.h>
/* Khoá ĐỆ QUY: proc_dict_run giữ khoá suốt giao dịch và gọi lại các hàm proc_* trên cùng luồng. */
static pthread_mutex_t g_proc_mu;
static pthread_once_t g_proc_once = PTHREAD_ONCE_INIT;
static void proc_mu_init(void){
    pthread_mutexattr_t a;
    pthread_mutexattr_init(&a);
    pthread_mutexattr_settype(&a, PTHREAD_MUTEX_RECURSIVE);
    pthread_mutex_init(&g_proc_mu, &a);
    pthread_mutexattr_destroy(&a);
}
#define PROC_LOCK()   (pthread_once(&g_proc_once, proc_mu_init), pthread_mutex_lock(&g_proc_mu))
#define PROC_UNLOCK() pthread_mutex_unlock(&g_proc_mu)
#else
#define PROC_LOCK()   ((void)0)
#define PROC_UNLOCK() ((void)0)
#endif
#define PROC_MAX_KEYS 4096
#define PROC_MAX_KEY  256
#ifdef __APPLE__
#define PROC_MAX_VAL  (256u*1024u*1024u)
#else
#define PROC_MAX_VAL  (1024u*1024u)                                          /* the tests fill the store */
#endif
#define PROC_MAX_Q    10000
#ifdef __APPLE__
#define PROC_MAX_BYTES (384u*1024u*1024u)   /* all values together; the original has no limit */
#else
#define PROC_MAX_BYTES (64u*1024u*1024u)
#endif
/* Chi phí tính vào ngân sách: mỗi chuỗi = độ dài + 32 byte (đầu cấp phát/kết thúc NUL, kể cả chuỗi rỗng);
   mỗi ô mảng hàng đợi = sizeof(ProcStr). Trả lại khi xoá/thay/nhả. */
#define PROC_STR_COST(n) ((size_t)(n) + 32u)
typedef struct { char *p; size_t n; } ProcStr;
typedef struct { char key[PROC_MAX_KEY+1]; ProcStr val; int has_val; ProcStr *q; size_t qn, qcap, qhead; unsigned pins; } ProcEnt;   /* pins: đang có proc_queue_clear dựng kết quả — không gỡ khoá */
/* Cấp phát native của kho: qua hàm này để test ép lỗi được ở từng lần (moc_test_alloc_fails). */
static void *proc_realloc(void *p, size_t n){ return moc_test_alloc_fails && moc_test_alloc_fails() ? NULL : realloc(p, n); }
/* Luồng này vừa đổi kho? /api/proc-*: từ lúc đổi trở đi kết quả là "xong", kể cả khi hạn giờ của lời gọi tới ngay sau đó. */
static _Thread_local int tl_proc_changed;
static ProcEnt *g_proc; static size_t g_proc_n; static size_t g_proc_bytes;
/* Mọi truy cập ProcEnt* chỉ trong vùng khoá (realloc có thể dời mảng). */
static ProcEnt *proc_find(const char *k, int create){
    for(size_t i=0;i<g_proc_n;i++) if(strcmp(g_proc[i].key,k)==0) return &g_proc[i];
    if(!create || g_proc_n >= PROC_MAX_KEYS) return NULL;
    ProcEnt *np = (ProcEnt*)proc_realloc(g_proc, (g_proc_n+1)*sizeof *np);
    if(!np) return NULL;
    g_proc = np; ProcEnt *e = &g_proc[g_proc_n++]; memset(e,0,sizeof *e);
    snprintf(e->key,sizeof e->key,"%s",k); return e;
}
/* Hàng đợi rỗng -> trả mảng + ngân sách. Gọi trong vùng khoá. */
static void proc_q_release(ProcEnt *e){
    if(e->qn) return;
    g_proc_bytes -= e->qcap * sizeof(ProcStr);
    free(e->q); e->q = NULL; e->qcap = 0; e->qhead = 0;
}
/* Khoá không còn giá trị và hàng đợi rỗng -> gỡ hẳn (trả chỗ khoá + bộ nhớ hàng đợi). Gọi trong vùng khoá. */
static void proc_gc_ent(ProcEnt *e){
    if(e->has_val || e->qn || e->pins) return;
    proc_q_release(e);
    size_t i = (size_t)(e - g_proc);
    g_proc[i] = g_proc[--g_proc_n];
}
static int l_utils_sha256(lua_State *L);
/* Any text is a name, as in the original. One with a NUL or longer than the table holds is kept under its digest; nothing is ever stored under the empty name. */
static const char *proc_key(lua_State *L){
    size_t n; const char *k = luaL_checklstring(L,1,&n);
    if(n<=PROC_MAX_KEY && !memchr(k,0,n)) return k;
    lua_pushcfunction(L,l_utils_sha256); lua_pushvalue(L,1); lua_call(L,1,1);
    lua_pushfstring(L,"\1%s",lua_tostring(L,-1)); lua_replace(L,1); lua_pop(L,1);
    return lua_tostring(L,1);
}
static const char *proc_val(lua_State *L, int idx, size_t *n){
    const char *v = luaL_optlstring(L,idx,"",n);
    if(*n > PROC_MAX_VAL) luaL_argerror(L,idx,"giá trị quá lớn");
    return v;
}
static char *dupmem(const char *v, size_t n){ char *p = moc_test_alloc_fails && moc_test_alloc_fails() ? NULL : (char*)malloc(n+1); if(p){ memcpy(p,v,n); p[n]=0; } return p; }
/* Chủ sở hữu bộ đệm native trên stack Lua: nếu lua_pushlstring ném lỗi (hết bộ nhớ Lua) thì __gc vẫn free
   (không rò). Tạo TRƯỚC khi nhận bộ đệm; dùng xong gán p=NULL. */
#define OWNBOX_MT "moc.ownbox"
/* gClosing là của ENGINE. lua_State riêng (bộ dựng XUI, /api/proc-*) chạy ở luồng khác cùng lúc: đánh dấu bằng extraspace để không đọc nhầm trạng thái đang đóng của script. */
static const char solo_tag = 0;
static void mark_solo(lua_State *L, int solo){ *(const void**)lua_getextraspace(L) = solo ? (const void*)&solo_tag : NULL; }
static int engine_closing(lua_State *L){ return *(const void**)lua_getextraspace(L) != (const void*)&solo_tag && gClosing; }
static OwnBox *g_late_boxes;                                              /* buffers borrowed while the state is closing: freed after lua_close */
static int ownbox_gc(lua_State *L){ OwnBox *b = (OwnBox*)luaL_testudata(L,1,OWNBOX_MT); if(b && b->p){ free(b->p); b->p = NULL; } return 0; }
static OwnBox *ownbox_new(lua_State *L){
    /* Lua 5.4 registers no new finalizer while closing. The final __gc must still be able to read files, proc_get…: keep the buffer in a C list. */
    if(engine_closing(L)){
        OwnBox *b = (OwnBox*)calloc(1, sizeof *b); if(!b) luaL_error(L, "hết bộ nhớ");
        b->next = g_late_boxes; g_late_boxes = b; lua_pushlightuserdata(L, b); return b;
    }
    OwnBox *b = (OwnBox*)lua_newuserdatauv(L, sizeof *b, 0); b->p = NULL; b->next = NULL;
    if(luaL_newmetatable(L, OWNBOX_MT)){ lua_pushcfunction(L, ownbox_gc); lua_setfield(L,-2,"__gc"); }
    lua_setmetatable(L,-2);
    return b;
}
/* đẩy chuỗi từ bộ đệm do ob sở hữu rồi giải phóng; kết quả nằm trên đỉnh stack */
static void late_boxes_free(void){ while(g_late_boxes){ OwnBox *b = g_late_boxes; g_late_boxes = b->next; free(b->p); free(b); } }
static void ownbox_push(lua_State *L, OwnBox *ob, size_t n){
    lua_pushlstring(L, (const char*)ob->p, n);
    free(ob->p); ob->p = NULL;
}
/* Host đặt một mục vào từ điển tiến trình (vd. "spawn_args" của POST /spawn — tài liệu gốc: script đọc bằng proc_get/proc_take).
   0 = OK; khác 0 = khoá/giá trị không hợp lệ hoặc vượt ngân sách. An toàn khi gọi từ luồng bất kỳ. */
int moc_proc_set(const char *key, const char *value){ return moc_proc_exchange(key, value, NULL, NULL); }
/* Đặt giá trị (n byte bất kỳ) và lấy giá trị cũ trong cùng một lần giữ khoá. 0 = OK; *why (tuỳ chọn) = lý do khi lỗi, kho không đổi. *oldv: NULL khi chưa có giá trị, nơi gọi free(). */
static int proc_store(const char *key, const char *value, size_t n, char **oldv, size_t *oldn, const char **why){
    const char *bad = "hết bộ nhớ"; char *old = NULL, *nv = NULL;
    if(oldn) *oldn = 0;
    if(!n){                                                               /* tài liệu: ghi chuỗi rỗng = xoá khoá đó */
        PROC_LOCK();
        ProcEnt *e = proc_find(key, 0);
        if(e && e->has_val){
            old = e->val.p; if(oldn) *oldn = e->val.n;
            g_proc_bytes -= PROC_STR_COST(e->val.n); e->val.p = NULL; e->val.n = 0; e->has_val = 0; tl_proc_changed = 1;
            proc_gc_ent(e);
        }
        PROC_UNLOCK();
        if(oldv) *oldv = old; else free(old);
        if(why) *why = NULL;
        return 0;
    }
    nv = dupmem(value, n);
    PROC_LOCK();
    ProcEnt *e = nv ? proc_find(key, 1) : NULL;
    if(nv && !e) bad = "vượt số khoá (4096) hoặc hết bộ nhớ";
    if(e){
        size_t oldc = e->has_val ? PROC_STR_COST(e->val.n) : 0;
        if(g_proc_bytes - oldc + PROC_STR_COST(n) <= PROC_MAX_BYTES){
            if(e->has_val){ old = e->val.p; if(oldn) *oldn = e->val.n; }
            e->val.p = nv; e->val.n = n; e->has_val = 1; nv = NULL; bad = NULL; tl_proc_changed = 1;
            g_proc_bytes = g_proc_bytes - oldc + PROC_STR_COST(n);
        } else { bad = "vượt ngân sách kho 64 MiB"; proc_gc_ent(e); }
    }
    PROC_UNLOCK();
    if(oldv) *oldv = old; else free(old);
    free(nv);
    if(why) *why = bad;
    return bad != NULL;
}
int moc_proc_exchange(const char *key, const char *value, char **oldv, size_t *oldn){
    if(oldv) *oldv = NULL;
    if(oldn) *oldn = 0;
    if(!key || !*key || !value || strlen(key) > PROC_MAX_KEY || strlen(value) > PROC_MAX_VAL) return 1;
    return proc_store(key, value, strlen(value), oldv, oldn, NULL);
}
/* proc_put(khoá, giá_trị) -> giá trị CŨ ('' nếu chưa có) — như showUI.lua gốc: ret = proc_put('UIWebView','') */
static int l_proc_put(lua_State *L){
    const char *k = proc_key(L), *why; size_t n, oldn; const char *v = proc_val(L,2,&n); char *old;
    if(!*k){ lua_pushliteral(L,""); return 1; }
    OwnBox *ob = ownbox_new(L);
    if(proc_store(k, v, n, &old, &oldn, &why)) return luaL_error(L,"proc_put: %s", why);
    ob->p = old;
    if(old) ownbox_push(L, ob, oldn); else lua_pushliteral(L,"");
    return 1;
}
static int l_proc_get(lua_State *L){            /* proc_get(khoá) -> giá trị | '' */
    const char *k = proc_key(L);
    OwnBox *ob = ownbox_new(L);
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);
    int had = e && e->has_val; size_t n = 0;
    if(had){ n = e->val.n; ob->p = dupmem(e->val.p, n); }
    PROC_UNLOCK();                              /* từ đây KHÔNG đụng e */
    if(had && !ob->p) return luaL_error(L,"proc_get: hết bộ nhớ");
    if(had) ownbox_push(L, ob, n); else lua_pushliteral(L,"");
    return 1;
}
/* ----- Hàng đợi: ngữ nghĩa theo handbook công khai (docs/handbook/proc/proc_queue_*, đọc 2026-12-22): trả KÍCH THƯỚC sau khi thêm,
   0 = không thêm được; chuỗi rỗng không thêm được; đầy 10000 -> bỏ phần tử ở ĐẦU ĐỐI DIỆN (thêm cuối: bỏ phần tử đầu) rồi thêm; pop khi rỗng -> "". */
/* Bỏ phần tử ở một đầu (hàng đợi khác rỗng), trả ngân sách. Gọi trong vùng khoá. */
static ProcStr pq_take(ProcEnt *e, int back){
    ProcStr it = back ? e->q[e->qhead + e->qn - 1] : e->q[e->qhead];
    if(!back) e->qhead++;
    e->qn--;
    g_proc_bytes -= PROC_STR_COST(it.n);
    return it;
}
/* Sức chứa mảng cần có để thêm một phần tử (không đổi khi còn chỗ hoặc chỉ cần dồn lại). */
static size_t pq_need(const ProcEnt *e){
    if(e->qn < e->qcap) return e->qcap;
    size_t nc = e->qcap ? e->qcap*2 : 8;
    return nc > PROC_MAX_Q ? PROC_MAX_Q : nc;
}
/* Bảo đảm còn một ô trống ở đầu/cuối, sức chứa mới `nc` (đã tính vào ngân sách ở nơi gọi). 0 = được. Gọi trong vùng khoá. */
static int pq_room(ProcEnt *e, int front, size_t nc){
    if(front ? e->qhead > 0 : e->qhead + e->qn < e->qcap) return 0;
    if(nc <= e->qn) return 1;
    if(nc != e->qcap){
        ProcStr *nq = (ProcStr*)proc_realloc(e->q, nc * sizeof *nq);
        if(!nq) return 1;
        g_proc_bytes += (nc - e->qcap) * sizeof(ProcStr);
        e->q = nq; e->qcap = nc;
    }
    size_t head = front ? nc - e->qn : 0;                                  /* thêm đầu: dồn dữ liệu về cuối mảng */
    memmove(e->q + head, e->q + e->qhead, e->qn * sizeof *e->q);
    e->qhead = head;
    return 0;
}
/* Thêm; nhận quyền sở hữu nv. Trả kích thước mới, 0 = thất bại (nv đã giải phóng). Kiểm TỔNG chi phí (chuỗi + mảng nở ra − phần tử bị bỏ) trước khi đụng vào hàng đợi. */
static size_t pq_push(const char *k, char *nv, size_t n, int front, size_t max){
    size_t size = 0;
    if(!nv || !n){ free(nv); return 0; }
    PROC_LOCK();
    ProcEnt *e = proc_find(k,1);
    if(e){
        size_t drop = e->qn >= max ? e->qn - max + 1 : 0, freed = 0, nc = drop ? e->qcap : pq_need(e);
        for(size_t i=0;i<drop;i++) freed += PROC_STR_COST(e->q[front ? e->qhead + e->qn - 1 - i : e->qhead + i].n);
        if(g_proc_bytes - freed + PROC_STR_COST(n) + (nc - e->qcap) * sizeof(ProcStr) <= PROC_MAX_BYTES){
            while(drop--) free(pq_take(e, front).p);
            if(pq_room(e, front, nc) == 0){
                if(front) e->qhead--;
                e->q[front ? e->qhead : e->qhead + e->qn] = (ProcStr){nv, n};
                e->qn++; nv = NULL; g_proc_bytes += PROC_STR_COST(n);
                size = e->qn; tl_proc_changed = 1;
            }
        }
        if(!size) proc_gc_ent(e);                                          /* khoá vừa tạo mà không thêm được -> gỡ lại */
    }
    PROC_UNLOCK();
    if(size) moc_nap_end();                                                /* a script that sleeps may listen to this queue */
    free(nv);
    return size;
}
/* proc_queue_clear, bước 1: tách cả mảng ra, khoá được GHIM và ngân sách VẪN tính phần đã tách, nên bước hoàn trả không thể thiếu chỗ. Gọi trong vùng khoá. */
static ProcStr *pq_detach(ProcEnt *e, size_t *head, size_t *n, size_t *cap){
    ProcStr *v = e->q;
    *head = e->qhead; *n = e->qn; *cap = e->qcap;
    e->q = NULL; e->qn = e->qcap = e->qhead = 0; e->pins++;
    return v;
}
/* Bước 2 khi thành công: trả ngân sách, bỏ ghim. bytes = chi phí của các chuỗi đã tách. */
static void pq_release(const char *k, size_t cap, size_t bytes){
    PROC_LOCK();
    g_proc_bytes -= bytes + cap * sizeof(ProcStr);
    ProcEnt *e = proc_find(k,0);
    if(e){ e->pins--; proc_gc_ent(e); }
    PROC_UNLOCK();
}
/* Bước 2 khi thất bại: đặt lại TRƯỚC các phần tử luồng khác vừa thêm, trong một lần giữ khoá, không cấp phát gì: `spare` (đủ n + PROC_MAX_Q ô) đã giữ sẵn trước khi tách.
   Quá PROC_MAX_Q phần tử thì bỏ ở đầu, đúng như khi các lần thêm đó gặp hàng đợi đầy. Nhận quyền sở hữu v và spare. */
static void pq_restore(const char *k, ProcStr *v, size_t head, size_t n, size_t cap, ProcStr *spare){
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);                                           /* đã ghim: luôn còn */
    e->pins--;
    if(e->qn){
        size_t all = n + e->qn, cut = all > PROC_MAX_Q ? all - PROC_MAX_Q : 0;
        memcpy(spare, v + head, n * sizeof *v); memcpy(spare + n, e->q + e->qhead, e->qn * sizeof *v);
        for(size_t i=0;i<cut;i++){ g_proc_bytes -= PROC_STR_COST(spare[i].n); free(spare[i].p); }
        g_proc_bytes -= (cap + e->qcap) * sizeof *v;
        free(v); free(e->q);
        ProcStr *fit = (ProcStr*)proc_realloc(spare, all * sizeof *v);          /* thu nhỏ; không được thì dùng bản to và tính đúng chỗ nó chiếm */
        e->q = fit ? fit : spare; e->qhead = cut; e->qn = all - cut; e->qcap = fit ? all : 2*PROC_MAX_Q;
        g_proc_bytes += e->qcap * sizeof *v;
    } else {
        g_proc_bytes -= e->qcap * sizeof *v; free(e->q); free(spare);
        e->q = v; e->qhead = head; e->qn = n; e->qcap = cap;
    }
    PROC_UNLOCK();
}
/* Lấy một phần tử ở đầu/cuối. 1 = có (it do nơi gọi giải phóng). */
static int pq_pop(const char *k, int back, ProcStr *it){
    int got = 0;
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);
    if(e && e->qn){
        *it = pq_take(e, back); got = 1;
        if(!e->qn){ proc_q_release(e); proc_gc_ent(e); }                   /* rỗng: trả mảng (kể cả khoá còn giá trị), gỡ khoá nếu hết */
    }
    PROC_UNLOCK();
    return got;
}
static size_t pq_size(const char *k){ PROC_LOCK(); ProcEnt *e = proc_find(k,0); size_t n = e ? e->qn : 0; PROC_UNLOCK(); return n; }
static int pq_push_lua(lua_State *L, int front){                                /* (name, value[, most values]) -> how many there are now */
    for(int i=1;i<=2;i++) if(!lua_isstring(L,i)) return luaL_error(L,"bad argument #%d to 'proc_queue_push%s' (string expected, got %s)",i,front ? "_front" : "",luaL_typename(L,i));
    const char *k = proc_key(L); size_t n; const char *v = lua_tolstring(L,2,&n);
    lua_Integer max = lua_isinteger(L,3) ? lua_tointeger(L,3) : 0; if(max < 1) max = PROC_MAX_Q;      /* anything else is no limit, as in the original */
    if(!n || !*k){ lua_pushinteger(L,(lua_Integer)pq_size(k)); return 1; }     /* empty text is not added */
    lua_pushinteger(L, n > PROC_MAX_VAL ? 0 : (lua_Integer)pq_push(k, dupmem(v,n), n, front, max > PROC_MAX_Q ? PROC_MAX_Q : (size_t)max)); return 1;
}
static int l_proc_queue_push(lua_State *L){ return pq_push_lua(L,0); }          /* = proc_queue_push_back */
static int l_proc_queue_push_front(lua_State *L){ return pq_push_lua(L,1); }
/* Hết bộ nhớ Lua lúc trả -> phần tử đã lấy ra bị bỏ (không rò). */
static int pq_pop_lua(lua_State *L, int back){
    const char *k = proc_key(L);
    OwnBox *ob = ownbox_new(L);
    ProcStr it;
    if(pq_pop(k, back, &it)){ ob->p = it.p; ownbox_push(L, ob, it.n); } else lua_pushliteral(L,"");
    return 1;
}
static int l_proc_queue_pop(lua_State *L){ return pq_pop_lua(L,0); }             /* = proc_queue_pop_front */
static int l_proc_queue_pop_back(lua_State *L){ return pq_pop_lua(L,1); }
/* proc_queue_read(khoá) -> bảng mọi giá trị (không lấy ra); proc_queue_clear(khoá) -> bảng mọi giá trị rồi xoá hàng đợi.
   Dựng bảng Lua có thể kích hoạt GC -> finalizer của script gọi lại proc_* trên CÙNG hàng đợi: không giữ con trỏ ProcEnt qua lời gọi Lua. Trong khoá chỉ chép
   (read) hoặc tách cả mảng ra (clear); bảng dựng sau khi đã nhả khoá, không dựng được thì trả lại nguyên vẹn (pq_restore). */
#define QBOX_MT "moc.procqueue"
typedef struct { ProcStr *v, *spare; size_t head, n, cap, bytes; } QBox;                       /* v[head .. head+n) còn thuộc QBox */
static int qbox_gc(lua_State *L){
    QBox *b = (QBox*)luaL_testudata(L,1,QBOX_MT);
    if(b){ free(b->spare); b->spare = NULL; }
    if(b && b->v){ for(size_t i=0;i<b->n;i++) free(b->v[b->head+i].p); free(b->v); b->v = NULL; b->n = 0; }
    return 0;
}
static int qbox_table(lua_State *L){                                       /* (QBox) -> bảng */
    QBox *b = (QBox*)lua_touserdata(L,1);
    lua_createtable(L, (int)b->n, 0);
    for(size_t i=0;i<b->n;i++){ lua_pushlstring(L, b->v[b->head+i].p, b->v[b->head+i].n); lua_rawseti(L,-2,(lua_Integer)i+1); }
    return 1;
}
static int pq_table_lua(lua_State *L, int clear){
    const char *k = proc_key(L);
    if(engine_closing(L)) return luaL_error(L, "kết quả native không khả dụng khi script đang kết thúc");
    QBox *b = (QBox*)lua_newuserdatauv(L, sizeof *b, 0); memset(b,0,sizeof *b);
    if(luaL_newmetatable(L, QBOX_MT)){ lua_pushcfunction(L, qbox_gc); lua_setfield(L,-2,"__gc"); }
    lua_setmetatable(L,-2);
    int box = lua_gettop(L), oom = 0;
    if(clear && !(b->spare = (ProcStr*)proc_realloc(NULL, 2*PROC_MAX_Q * sizeof *b->spare))) return luaL_error(L, "proc_queue_clear: hết bộ nhớ");     /* chỗ để trả lại, giữ TRƯỚC khi tách */
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);
    if(e && e->qn){
        if(clear){
            b->v = pq_detach(e, &b->head, &b->n, &b->cap);
            for(size_t i=0;i<b->n;i++) b->bytes += PROC_STR_COST(b->v[b->head+i].n);
        } else if((b->v = (ProcStr*)proc_realloc(NULL, e->qn * sizeof *b->v)) != NULL){
            for(size_t i=0;i<e->qn;i++){
                ProcStr *it = &e->q[e->qhead+i]; char *p = dupmem(it->p, it->n);
                if(!p){ oom = 1; break; }
                b->v[b->n++] = (ProcStr){p, it->n};
            }
        } else oom = 1;
    }
    PROC_UNLOCK();
    if(oom) return luaL_error(L, "proc_queue_read: hết bộ nhớ");
    lua_pushcfunction(L, qbox_table); lua_pushvalue(L, box);
    int rc = lua_pcall(L,1,1,0);
    if(clear && b->v){
        if(rc){ pq_restore(k, b->v, b->head, b->n, b->cap, b->spare); b->v = b->spare = NULL; b->n = 0; }
        else pq_release(k, b->cap, b->bytes);
    }
    lua_pushcfunction(L, qbox_gc); lua_pushvalue(L, box); lua_call(L,1,0);  /* nhả ngay, không chờ GC */
    return rc ? lua_error(L) : 1;
}
static int l_proc_queue_read(lua_State *L){ return pq_table_lua(L,0); }
static int l_proc_queue_clear(lua_State *L){ return pq_table_lua(L,1); }
static int l_proc_queue_size(lua_State *L){     /* proc_queue_size(khoá) -> số phần tử */
    lua_pushinteger(L,(lua_Integer)pq_size(proc_key(L))); return 1;
}
/* proc_queue_count_value(khoá, giá_trị) -> số phần tử bằng; proc_queue_pop_value(khoá, giá_trị) -> bỏ mọi phần tử bằng, trả số đã bỏ */
static int pq_value(lua_State *L, int remove){
    const char *k = proc_key(L); size_t n; const char *v = luaL_checklstring(L,2,&n);
    size_t hit = 0;
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);
    if(e && e->qn){
        size_t w = 0;
        for(size_t i=0;i<e->qn;i++){
            ProcStr it = e->q[e->qhead+i];
            int same = it.n == n && memcmp(it.p, v, n) == 0;
            if(same){ hit++; if(remove){ tl_proc_changed = 1; g_proc_bytes -= PROC_STR_COST(it.n); free(it.p); continue; } }
            if(remove) e->q[e->qhead + w++] = it;
        }
        if(remove){ e->qn = w; if(!w){ proc_q_release(e); proc_gc_ent(e); } }
    }
    PROC_UNLOCK();
    lua_pushinteger(L,(lua_Integer)hit); return 1;
}
static int l_proc_queue_count_value(lua_State *L){ return pq_value(L,0); }
static int l_proc_queue_pop_value(lua_State *L){ return pq_value(L,1); }
/* proc_take(khoá) -> giá trị rồi xoá khoá. Tài liệu OpenAPI/Control/spawn nhắc tới (đọc spawn_args), không có trang riêng trong
   handbook; ngữ nghĩa "lấy ra" theo cách dùng ở đó: take rồi put lại để giữ. */
static int l_proc_take(lua_State *L){
    const char *k = proc_key(L);
    OwnBox *ob = ownbox_new(L);
    size_t n = 0; int had = 0;
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);
    if(e && e->has_val){
        had = 1; n = e->val.n; ob->p = e->val.p;
        g_proc_bytes -= PROC_STR_COST(n);
        e->val = (ProcStr){NULL,0}; e->has_val = 0;
        proc_gc_ent(e);
    }
    PROC_UNLOCK();
    if(had) ownbox_push(L, ob, n); else lua_pushliteral(L,"");
    return 1;
}
/* proc_dict_run: chạy hàm đã nạp (môi trường hạn chế, dựng trong PRELUDE) khi GIỮ khoá kho — luồng khác/Web Control chờ tới khi xong.
   Trần số lệnh để mã lỗi không giữ khoá mãi (tài liệu: tối đa 1 000 000 dòng; ở đây đếm lệnh VM). -> ok, kết quả | lỗi */
#define PROC_DICT_STEPS 20000000
static int g_ctl_req;
static long g_dict_left = 0;                       /* >0: đang trong giao dịch, số lệnh còn lại; chỉ luồng engine đụng tới */
static int l_proc_dict_call(lua_State *L){
    luaL_checktype(L,1,LUA_TFUNCTION);
    if(g_dict_left) return luaL_error(L, "proc_dict_run: không gọi lồng nhau");
    lua_settop(L,1);
    lua_Hook h = lua_gethook(L); int mask = lua_gethookmask(L), count = lua_gethookcount(L);
    PROC_LOCK();
    g_dict_left = PROC_DICT_STEPS;
    int rc = lua_pcall(L,0,1,0);
    int over = g_dict_left < 0;
    g_dict_left = 0;
    PROC_UNLOCK();
    if(over && h && !stop_now() && !g_ctl_req) lua_sethook(L, h, mask, count);
    if(rc && (stop_now())) return lua_error(L);     /* Dừng: không biến thành kết quả */
    lua_pushboolean(L, rc == 0 && !over);
    lua_insert(L,-2);
    if(over){ lua_pop(L,1); lua_pushliteral(L,"proc_dict_run: vượt giới hạn số lệnh"); }
    return 2;
}

/* ----- Cho Web Control (/proc_*): gọi từ luồng bất kỳ. Chuỗi trả về do nơi gọi free(). ----- */
char *moc_proc_get_copy(const char *key, size_t *n){
    if(!key || !*key || strlen(key) > PROC_MAX_KEY) return NULL;
    char *out = NULL;
    PROC_LOCK();
    ProcEnt *e = proc_find(key,0);
    if(e && e->has_val && e->val.n){ out = dupmem(e->val.p, e->val.n); if(n) *n = e->val.n; }
    PROC_UNLOCK();
    return out;
}
size_t moc_proc_queue_push(const char *key, const char *value){
    if(!key || !*key || strlen(key) > PROC_MAX_KEY || !value) return 0;
    size_t n = strlen(value);
    return n > PROC_MAX_VAL ? 0 : pq_push(key, dupmem(value,n), n, 0, PROC_MAX_Q);
}
char *moc_proc_queue_pop(const char *key, size_t *n){
    ProcStr it;
    if(!key || !*key || strlen(key) > PROC_MAX_KEY || !pq_pop(key, 0, &it)) return NULL;
    if(n) *n = it.n;
    return it.p;
}

/* string.aes128_encrypt/decrypt(data, key): AES in ECB mode with PKCS7 padding, compared with the original on a phone: a key of up to 16 bytes is filled with zeros,
   a longer one makes AES-192 (up to 24) or AES-256 (what follows byte 32 is ignored). Decryption never fails: a wrong padding stays in the result, bytes after the last whole block come out as zeros.
   The block cipher is the system's (CryptoHost.swift); elsewhere nil, reason. */
extern int moc_host_aes_ecb(int encrypt, const unsigned char *key, size_t keylen, const unsigned char *in, size_t n, unsigned char *out) __attribute__((weak));
static int aes128_str(lua_State *L, int enc){
    size_t n, kn; const char *d = luaL_checklstring(L,1,&n); const char *k = luaL_checklstring(L,2,&kn);
    if(n > 64u*1024u*1024u) return luaL_argerror(L,1,"dữ liệu vượt 64 MiB");
    if(!moc_host_aes_ecb){ lua_pushnil(L); lua_pushstring(L,"string.aes128: chỉ có trên iOS (CommonCrypto)"); return 2; }
    unsigned char key[32] = {0}; size_t kl = kn <= 16 ? 16 : kn <= 24 ? 24 : 32; memcpy(key, k, kn < kl ? kn : kl);
    size_t whole = n & ~(size_t)15, w = enc ? whole + 16 : n;
    OwnBox *ob = ownbox_new(L);
    unsigned char *out = (unsigned char*)calloc(1, w + 16);
    if(!out) return luaL_error(L,"string.aes128: hết bộ nhớ");
    ob->p = out;
    if(enc){ memcpy(out, d, n); memset(out + n, (int)(w - n), w - n); }
    if((enc || whole) && moc_host_aes_ecb(enc, key, kl, enc ? out : (const unsigned char*)d, enc ? w : whole, out)){
        free(out); ob->p = NULL; lua_pushnil(L); lua_pushstring(L, enc ? "string.aes128_encrypt: thất bại" : "string.aes128_decrypt: thất bại"); return 2; }
    if(!enc && w && w == whole){ unsigned p = out[w-1], i = 1; if(p >= 1 && p <= 16){ while(i < p && out[w-1-i] == p) i++; if(i == p) w -= p; } }
    ownbox_push(L, ob, w); return 1;
}
static int l_str_aes128_encrypt(lua_State *L){ return aes128_str(L,1); }
static int l_str_aes128_decrypt(lua_State *L){ return aes128_str(L,0); }
/* string.from_gbk(chuỗi GBK/GB18030) -> UTF-8. Host CoreFoundation (iOS); nơi khác -> nil, lý do. */
extern int moc_host_from_gbk(const unsigned char *in, size_t n, char **out, size_t *outn) __attribute__((weak));
static int l_str_from_gbk(lua_State *L){
    const char *d = luaL_checkstring(L,1); size_t n = strlen(d);           /* a NUL ends the text, as in the original */
    if(n > 64u*1024u*1024u) return luaL_argerror(L,1,"dữ liệu vượt 64 MiB");
    if(!moc_host_from_gbk){ lua_pushnil(L); lua_pushstring(L,"string.from_gbk: chỉ có trên iOS (CoreFoundation GB18030)"); return 2; }
    OwnBox *ob = ownbox_new(L);
    char *o = NULL; size_t on = 0;
    if(moc_host_from_gbk((const unsigned char*)d, n, &o, &on) || !o){ free(o); lua_pushnil(L); lua_pushstring(L,"invalid gbk string"); return 2; }
    ob->p = o; ownbox_push(L, ob, on); return 1;
}

/* os.restart() — gốc: kết thúc script rồi host chạy lại. Ném SENTINEL riêng (registry, so bằng lua_rawequal):
   bảng lỗi của script không thể giả yêu cầu restart, và việc nhận diện không gọi metamethod nào (review Codex R4-01). */
static const char k_restart_key = 0;
/* os.exit([code]) — gốc: kết thúc SCRIPT (không phải app). moc_auto_run coi là kết thúc bình thường (rc 0), không
   thoát process host. Mã thoát bị bỏ qua. */
static const char k_exit_key = 0;
/* YÊU CẦU ĐIỀU KHIỂN của lần chạy (R13-02): 0 = không, 1 = exit, 2 = restart; yêu cầu ĐẦU TIÊN thắng.
   pcall/xpcall/coroutine.resume/coroutine.wrap chỉ bắt được sentinel MỘT lần: từ lúc có yêu cầu (hoặc nút Dừng),
   hook engine bật thêm LUA_MASKCALL trên luồng hiện tại + luồng chính và ném lại yêu cầu ở MỌI lời gọi hàm kế tiếp
   (hook gọi trước thân hàm C như pcall -> lỗi rơi ra NGOÀI vùng bảo vệ mới) và sau mỗi MOC_HOOK_COUNT lệnh. Hệ quả:
   mã sau lời gọi bị bắt không thể gọi thêm hàm nào (sys.log, thread.*, os.restart …); __close/handler xpcall cũng
   không gọi được hàm. Kết quả cuối (rc) quyết định theo CỜ, không theo đối tượng lỗi còn lại. */
#define MOC_HOOK_COUNT 2000
static int g_ctl_req = 0;
static void hook(lua_State *L, lua_Debug *ar);
static void ctl_escalate(lua_State *L){
    if(lua_gethook(L)) lua_sethook(L, hook, LUA_MASKCOUNT|LUA_MASKCALL, MOC_HOOK_COUNT);
    if(!lua_checkstack(L, 1)) return;              /* không đủ stack: luồng chính tự nâng ở hook đếm lệnh kế tiếp */
    lua_rawgeti(L, LUA_REGISTRYINDEX, LUA_RIDX_MAINTHREAD);
    lua_State *M = lua_tothread(L,-1);
    lua_pop(L,1);
    if(M && M != L && lua_gethook(M)) lua_sethook(M, hook, LUA_MASKCOUNT|LUA_MASKCALL, MOC_HOOK_COUNT);
}
static int ctl_raise(lua_State *L){
    lua_rawgetp(L, LUA_REGISTRYINDEX, g_ctl_req == 2 ? (const void*)&k_restart_key : (const void*)&k_exit_key);
    moc_lua_hook_rearm(L);                         /* lấy sentinel không cấp phát; an toàn cả khi gọi ngoài hook */
    return lua_error(L);
}
/* Có yêu cầu hủy đang chờ (Dừng / exit / restart)? -> ném ngay ở luồng hiện tại (sau khi nâng hook của nó). */
static void ctl_check(lua_State *L){
    if(stop_now()) stop_error(L);
    if(g_ctl_req){ ctl_escalate(L); ctl_raise(L); }
}
/* xpcall (R14-03): handler người dùng được bọc — khi đang hủy, trả NGUYÊN đối tượng lỗi, KHÔNG gọi handler người
   dùng (không đệ quy handler → hook → lỗi → handler). Hook bỏ qua lời gọi chính ctl_msgh (xem hook). Không hủy:
   gọi handler người dùng như xpcall gốc (lỗi trong handler -> Lua gọi lại ctl_msgh, khi đó trả nguyên). */
static int ctl_msgh(lua_State *L){
    if(g_ctl_req || stop_now()) return 1;
    lua_pushvalue(L, lua_upvalueindex(1));
    lua_insert(L, 1);
    lua_call(L, lua_gettop(L) - 1, 1);
    return 1;
}
static int ctl_finishpcall(lua_State *L, int status, lua_KContext extra){
    if(status != LUA_OK && status != LUA_YIELD){ lua_pushboolean(L, 0); lua_pushvalue(L, -2); return 2; }
    return lua_gettop(L) - (int)extra;
}
static int l_xpcall_safe(lua_State *L){            /* = luaB_xpcall (lbaselib.c) với handler bọc ctl_msgh */
    int n = lua_gettop(L);
    luaL_checktype(L, 2, LUA_TFUNCTION);
    lua_pushvalue(L, 2); lua_pushcclosure(L, ctl_msgh, 1); lua_replace(L, 2);
    lua_pushboolean(L, 1);
    lua_pushvalue(L, 1);
    lua_rotate(L, 3, 2);
    int status = lua_pcallk(L, n - 2, LUA_MULTRET, 2, 2, ctl_finishpcall);
    return ctl_finishpcall(L, status, 2);
}
/* coroutine.resume / hàm do coroutine.wrap trả về (R14-04): khi trả về luồng gọi mà đang có yêu cầu hủy -> ném NGAY
   ở luồng gọi (nâng hook của nó) — coroutine trung gian tạo trước khi hủy không chạy thêm lệnh nào. Kiểm nằm TRONG
   Lua/lcorolib.c (con trỏ moc_co_resume_check, Lua/lmochook.c) nên độ sâu gọi giữ như Lua gốc: lỗi thường của
   coroutine.wrap vẫn có tiền tố vị trí lời gọi (review Codex R15-02). */
extern void (*moc_co_resume_check)(lua_State *L);
/* auxresume chỉ chừa nres + 1 ô stack sau khi chuyển kết quả sang luồng gọi — không đủ để stop_error dựng thông báo
   (review Codex R16-01: tràn stack API khi coroutine trả nhiều giá trị). Đang hủy thì các kết quả đó vô dụng: bỏ hết
   (khung C của resume/wrap, an toàn) rồi mới ném. Cờ đọc MỘT lần để không lệch giữa kiểm và ném. */
static void ctl_co_check(lua_State *L){
    int stop = stop_now();
    if(!stop && !g_ctl_req) return;
    lua_settop(L, 0);
    if(stop) stop_error(L);
    ctl_escalate(L); ctl_raise(L);
}
static int ctl_request(lua_State *L, int kind){
    if(!g_ctl_req) g_ctl_req = kind;
    ctl_escalate(L);
    return ctl_raise(L);
}
/* os.restart([path]): without a path the script itself starts again; with one (a .lua file or an .xpp bundle) this script ends and the host runs that. What cannot be run: false and one text
   (asked of the original 2026-12-26: missing file, .txt, syntax error, a table as the argument). */
extern int (moc_host_program_check)(const char *path, char *err, size_t cap) __attribute__((weak));   /* 0 = chạy được */
static char g_restart_target[PATH_MAX];            /* chỉ luồng engine đọc/ghi; host lấy ngay sau khi moc_auto_run* trả về (cùng luồng) */
int moc_auto_restart_target(char *out, size_t cap){
    if(!g_restart_target[0]) return 1;
    int n = snprintf(out, cap, "%s", g_restart_target);
    g_restart_target[0] = 0;
    return n < 0 || (size_t)n >= cap;
}
static int l_os_restart(lua_State *L){
    if(g_ctl_req || lua_isnoneornil(L,1) || (lua_type(L,1) == LUA_TSTRING && !lua_rawlen(L,1))) return ctl_request(L, 2);      /* bỏ trống hoặc "": chạy lại script này */
    if(!lua_isstring(L,1)) return luaL_error(L, "bad argument #1(filename) to 'os.restart' (opt.string expected, got %s)", luaL_typename(L,1));
    size_t n; const char *path = luaL_checklstring(L,1,&n);
    char full[PATH_MAX]; struct stat st; const char *why = NULL;
    if(memchr(path,0,n) || !realpath(path, full) || stat(full,&st)) why = "không có tệp";
    else {
        const char *dot = strrchr(full,'.');
        if(dot && !strcasecmp(dot,".xpp")){
            char info[PATH_MAX+16]; struct stat is; snprintf(info, sizeof info, "%s/Info.lua", full);
            if(!S_ISDIR(st.st_mode) || stat(info,&is) || !S_ISREG(is.st_mode)) why = "gói XPP thiếu Info.lua";
        }
        else if(!dot || strcasecmp(dot,".lua")) why = "chỉ chạy được .lua hoặc gói .xpp";
        else if(!S_ISREG(st.st_mode)) why = "không phải tệp";
    }
    /* Kiểm đúng như lúc chạy (Info.lua, yêu cầu gói, tệp chạy, mã nguồn) TRƯỚC khi kết thúc script này. */
    char detail[1024]; detail[0] = 0;
    if(!why && moc_host_program_check && moc_host_program_check(full, detail, sizeof detail)) why = detail[0] ? detail : "không chạy được";
    if(why){ lua_pushboolean(L,0); lua_pushfstring(L,"error in `os.restart`: `Script damaged`(%s)", path); return 2; }      /* the original's one answer for a missing file, another kind of file and a syntax error */
    snprintf(g_restart_target, sizeof g_restart_target, "%s", full);
    return ctl_request(L, 2);
}
static int l_os_exit(lua_State *L){ return ctl_request(L, 1); }
/* An error in a task without an error callback ends the whole script, as in the original: a pcall around sys.msleep of the script itself cannot catch it. The run ends with that error. */
static const char k_death_key = 0;
static int solo_msgh(lua_State *L), solo_meta(lua_State *L);
static const char *last_words(lua_State *L, char b[64]);
static int l_hb_die(lua_State *L){
    if(lua_isnoneornil(L,1)){ lua_settop(L,0); lua_pushliteral(L,"nil"); }
    lua_settop(L,1); if(luaL_getmetafield(L,1,"__tostring") != LUA_TNIL){ lua_settop(L,1); lua_pushcfunction(L,solo_msgh); lua_insert(L,1); lua_pcall(L,1,1,0); }      /* its text now: once the end is asked for no function of the script runs any more */
    if(!g_ctl_req) lua_rawsetp(L, LUA_REGISTRYINDEX, &k_death_key);
    return ctl_request(L, 1);
}
static int l_os_is_restart(lua_State *L){       /* nội bộ thread pump: lỗi là sentinel điều khiển (restart/exit)? */
    lua_rawgetp(L, LUA_REGISTRYINDEX, &k_restart_key);
    int hit = !lua_isnil(L,-1) && lua_rawequal(L, 1, -1);
    lua_rawgetp(L, LUA_REGISTRYINDEX, &k_exit_key);
    hit = hit || (!lua_isnil(L,-1) && lua_rawequal(L, 1, -1));
    lua_pushboolean(L, hit || g_ctl_req != 0);
    return 1;
}
static int l_sys_mtime(lua_State *L){
    struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts);
    lua_pushinteger(L, (lua_Integer)ts.tv_sec * 1000 + (lua_Integer)(ts.tv_nsec / 1000000)); return 1;
}
static int l_sys_rnd(lua_State *L){
    int top = lua_gettop(L);
    if(top == 0){ lua_pushinteger(L, (lua_Integer)(rng_next() >> 33)); return 1; }   /* gốc: số nguyên 0..2^31-1 */
    lua_Integer a, b;
    if(top == 1){ a = 1; b = luaL_checkinteger(L,1); }
    else { a = luaL_checkinteger(L,1); b = luaL_checkinteger(L,2); }
    if(b < a){ lua_Integer t = a; a = b; b = t; }
    unsigned long long range = (unsigned long long)b - (unsigned long long)a + 1ULL, r = rng_next();        /* 0 = trọn dải 64 bit */
    lua_pushinteger(L, (lua_Integer)((unsigned long long)a + (range ? r % range : r))); return 1;
}
static int l_sys_available_memory(lua_State *L){
    double avail=0, total=0;
    if(moc_host_meminfo(&avail,&total)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L, avail); return 1;
}
static int l_sys_total_memory(lua_State *L){
    double avail=0, total=0;
    if(moc_host_meminfo(&avail,&total)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L, total); return 1;
}
#ifndef _WIN32
/* ---- sys POSIX (không cần quyền; chạy trong sandbox app) ---- */
static int l_sys_free_disk_space(lua_State *L){
    const char *path=luaL_optstring(L,1,".");
    struct statvfs v;
    if(statvfs(path,&v)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushnumber(L, (double)v.f_bavail * (double)v.f_frsize);  /* byte khả dụng cho tiến trình thường */
    return 1;
}
static int l_sys_getpid (lua_State *L){ lua_pushinteger(L,(lua_Integer)getpid());  return 1; }
static int l_sys_getppid(lua_State *L){ lua_pushinteger(L,(lua_Integer)getppid()); return 1; }
static int l_sys_realpath(lua_State *L){
    const char *p=luaL_checkstring(L,1);
    char resolved[PATH_MAX];                 /* buffer stack -> không malloc -> không rò khi Lua OOM */
    if(!realpath(p,resolved)){ lua_pushnil(L); return 1; }               /* one nil, as in the original */
    lua_pushstring(L,resolved); return 1;
}
static int l_sys_utsname(lua_State *L){
    struct utsname u;
    if(uname(&u)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_newtable(L);
    lua_pushstring(L,u.sysname);  lua_setfield(L,-2,"sysname");
    lua_pushstring(L,u.nodename); lua_setfield(L,-2,"nodename");
    lua_pushstring(L,u.release);  lua_setfield(L,-2,"release");
    lua_pushstring(L,u.version);  lua_setfield(L,-2,"version");
    lua_pushstring(L,u.machine);  lua_setfield(L,-2,"machine");
    return 1;
}
/* sys.stat(path) → bảng theo luaposix (st_*). Dùng stat() (theo symlink). nil,err nếu lỗi. */
static int push_stat(lua_State *L, int follow){
    const char *path=luaL_checkstring(L,1);
    struct stat s;
    if((follow ? stat(path,&s) : lstat(path,&s))!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_newtable(L);
#define SETI(k,v) do{ lua_pushinteger(L,(lua_Integer)(v)); lua_setfield(L,-2,k);}while(0)
    SETI("st_dev", s.st_dev);  SETI("st_ino", s.st_ino);   SETI("st_mode", s.st_mode);
    SETI("st_nlink", s.st_nlink); SETI("st_uid", s.st_uid); SETI("st_gid", s.st_gid);
    SETI("st_rdev", s.st_rdev); SETI("st_size", s.st_size);
    SETI("st_atime", s.st_atime); SETI("st_mtime", s.st_mtime); SETI("st_ctime", s.st_ctime);
    SETI("st_blksize", s.st_blksize); SETI("st_blocks", s.st_blocks);
#undef SETI
    /* type chuỗi tiện dụng (ngoài luaposix) */
    const char *ty = S_ISREG(s.st_mode)?"regular": S_ISDIR(s.st_mode)?"directory":
                     S_ISLNK(s.st_mode)?"link": S_ISCHR(s.st_mode)?"character device":
                     S_ISBLK(s.st_mode)?"block device": S_ISFIFO(s.st_mode)?"fifo":
                     S_ISSOCK(s.st_mode)?"socket":"other";
    lua_pushstring(L,ty); lua_setfield(L,-2,"type");
    return 1;
}
static int l_sys_stat(lua_State *L){ return push_stat(L,1); }
static int l_sys_lstat(lua_State *L){ return push_stat(L,0); }
/* sys.statvfs(path) → bảng theo luaposix. nil,err nếu lỗi. */
static int l_sys_statvfs(lua_State *L){
#ifndef _WIN32
    const char *path=luaL_checkstring(L,1);
    struct statvfs v;
    if(statvfs(path,&v)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_newtable(L);
#define SETI(k,val) do{ lua_pushinteger(L,(lua_Integer)(val)); lua_setfield(L,-2,k);}while(0)
    SETI("bsize", v.f_bsize);   SETI("frsize", v.f_frsize); SETI("blocks", v.f_blocks);
    SETI("bfree", v.f_bfree);   SETI("bavail", v.f_bavail); SETI("files", v.f_files);
    SETI("ffree", v.f_ffree);   SETI("favail", v.f_favail); SETI("fsid", v.f_fsid);
    SETI("flag", v.f_flag);     SETI("namemax", v.f_namemax);
#undef SETI
    return 1;
#else
    lua_pushnil(L); lua_pushstring(L,"statvfs: không hỗ trợ"); return 2;
#endif
}
/* sys.lchown(path, uid, gid) → true / nil,err (không theo symlink) */
static int l_sys_chown(lua_State *L){                                    /* follows links; iOS refuses ownership changes, the real system error is returned */
    const char *path=luaL_checkstring(L,1); uid_t uid=(uid_t)luaL_checkinteger(L,2); gid_t gid=(gid_t)luaL_checkinteger(L,3);
    if(chown(path,uid,gid)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_sys_chmod(lua_State *L){                                    /* follows links, as chmod(2) */
    if(chmod(luaL_checkstring(L,1),(mode_t)luaL_checkinteger(L,2))!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_sys_lchown(lua_State *L){
#ifndef _WIN32
    const char *path=luaL_checkstring(L,1);
    uid_t uid=(uid_t)luaL_checkinteger(L,2); gid_t gid=(gid_t)luaL_checkinteger(L,3);
    if(lchown(path,uid,gid)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushboolean(L,1); return 1;
#else
    lua_pushnil(L); lua_pushstring(L,"lchown: không hỗ trợ"); return 2;
#endif
}
/* sys.lchmod(path, mode) → true / nil,err. Không theo symlink.
   Apple có lchmod(); nơi khác: tệp thường → chmod(); symlink → ENOTSUP (như glibc cũ). */
static int l_sys_lchmod(lua_State *L){
#ifndef _WIN32
    const char *path=luaL_checkstring(L,1);
    mode_t mode=(mode_t)luaL_checkinteger(L,2);
#ifdef __APPLE__
    if(lchmod(path,mode)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
#else
    struct stat s;
    if(lstat(path,&s)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    if(S_ISLNK(s.st_mode)){ lua_pushnil(L); lua_pushstring(L,"lchmod: không hỗ trợ trên symlink"); return 2; }
    if(chmod(path,mode)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
#endif
    lua_pushboolean(L,1); return 1;
#else
    lua_pushnil(L); lua_pushstring(L,"lchmod: không hỗ trợ"); return 2;
#endif
}
/* sys.times() → bảng {utime,stime,cutime,cstime,elapsed} (clock ticks, theo luaposix) */
static int l_sys_times(lua_State *L){
#ifndef _WIN32
    struct tms t;
    clock_t e = times(&t);
    if(e==(clock_t)-1){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_newtable(L);
    lua_pushinteger(L,(lua_Integer)t.tms_utime);  lua_setfield(L,-2,"utime");
    lua_pushinteger(L,(lua_Integer)t.tms_stime);  lua_setfield(L,-2,"stime");
    lua_pushinteger(L,(lua_Integer)t.tms_cutime); lua_setfield(L,-2,"cutime");
    lua_pushinteger(L,(lua_Integer)t.tms_cstime); lua_setfield(L,-2,"cstime");
    lua_pushinteger(L,(lua_Integer)e);            lua_setfield(L,-2,"elapsed");
    return 1;
#else
    lua_pushnil(L); lua_pushstring(L,"times: không hỗ trợ"); return 2;
#endif
}
/* IPv4 nội bộ đầu tiên không phải loopback (getifaddrs — POSIX, không cần quyền).
   Trả nil nếu không có giao diện IPv4 nào (ví dụ chỉ có loopback). */
static int l_sys_local_ip(lua_State *L){
    struct ifaddrs *ifa=NULL, *it;
    if(getifaddrs(&ifa)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    char ip[INET_ADDRSTRLEN]; int found=0;
    for(it=ifa; it; it=it->ifa_next){
        if(!it->ifa_addr || it->ifa_addr->sa_family!=AF_INET) continue;
        if(!(it->ifa_flags & IFF_UP)) continue;
        if(it->ifa_flags & IFF_LOOPBACK) continue;
        struct sockaddr_in *sin=(struct sockaddr_in*)(void*)it->ifa_addr;
        if(!inet_ntop(AF_INET,&sin->sin_addr,ip,sizeof ip)) continue;
        if(strncmp(ip,"127.",4)==0) continue;
        found=1; break;
    }
    freeifaddrs(ifa);
    if(!found){ lua_pushnil(L); return 1; }
    lua_pushstring(L,ip); return 1;
}
#endif

/* ---------- bộ đệm C tự quản (độc lập ngăn xếp Lua; trần 64 MiB cho kết quả) ---------- */
typedef struct { char *data; size_t len, cap; int oom; } CBuf;
static void cbuf_init(CBuf *b){ b->data=NULL; b->len=0; b->cap=0; b->oom=0; }
static void cbuf_free(CBuf *b){ free(b->data); b->data=NULL; b->len=b->cap=0; }
static int  cbuf_reserve(CBuf *b, size_t extra){
    if(b->oom) return 0;
    if(b->len + extra <= b->cap) return 1;
    size_t ncap = b->cap ? b->cap : 256;
    while(ncap < b->len + extra){ if(ncap > ((size_t)1<<60)){ b->oom=1; return 0; } ncap *= 2; }
    if(ncap > (size_t)64*1024*1024){ b->oom=1; return 0; }
    char *nd = realloc(b->data, ncap);
    if(!nd){ b->oom=1; return 0; }
    b->data = nd; b->cap = ncap; return 1;
}
static void cbuf_putc(CBuf *b, char c){ if(cbuf_reserve(b,1)) b->data[b->len++] = c; }
static void cbuf_put (CBuf *b, const char *s, size_t n){ if(n && cbuf_reserve(b,n)){ memcpy(b->data + b->len, s, n); b->len += n; } }
static void cbuf_puts(CBuf *b, const char *s){ cbuf_put(b, s, strlen(s)); }

static int cbuf_push_body(lua_State *L){ CBuf *b = (CBuf*)lua_touserdata(L,1); lua_pushlstring(L, b->data ? b->data : "", b->len); return 1; }
/* Trả bộ đệm thành chuỗi Lua rồi giải phóng, kể cả khi Lua hết bộ nhớ (lỗi được ném lại SAU khi đã free). */
static int cbuf_push(lua_State *L, CBuf *b){
    lua_pushcfunction(L, cbuf_push_body); lua_pushlightuserdata(L, b);
    int rc = lua_pcall(L,1,1,0);
    cbuf_free(b);
    return rc ? lua_error(L) : 1;
}

/* ---------- utils: base64 (RFC 4648) ---------- */
static const char B64E[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
static int b64v(int c){
    if(c>='A'&&c<='Z') return c-'A';
    if(c>='a'&&c<='z') return c-'a'+26;
    if(c>='0'&&c<='9') return c-'0'+52;
    if(c=='+') return 62;
    if(c=='/') return 63;
    return -1;
}
static int l_utils_b64enc(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    if(n>128u*1024*1024) return luaL_error(L,"utils.base64_encode: hết bộ nhớ/quá lớn");
    size_t len=(n+2)/3*4, i=0; luaL_Buffer b; char *o=luaL_buffinitsize(L,&b,len);
    for(;i+3<=n;i+=3,o+=4){ unsigned v=(unsigned)s[i]<<16|(unsigned)s[i+1]<<8|s[i+2]; o[0]=B64E[v>>18]; o[1]=B64E[v>>12&63]; o[2]=B64E[v>>6&63]; o[3]=B64E[v&63]; }
    if(i<n){ unsigned v=(unsigned)s[i]<<16|(i+1<n?(unsigned)s[i+1]<<8:0); o[0]=B64E[v>>18]; o[1]=B64E[v>>12&63]; o[2]=i+1<n?B64E[v>>6&63]:'='; o[3]='='; }
    luaL_pushresultsize(&b,len); return 1;
}
static int l_utils_b64dec(lua_State *L){
    size_t n; const char *s=luaL_checklstring(L,1,&n);
    CBuf b; cbuf_init(&b); unsigned acc=0; int bits=0;
    int strict=lua_isboolean(L,2) && lua_toboolean(L,2);
    size_t pad=0, digits=0;
    for(size_t i=0;i<n;i++){
        int v=b64v((unsigned char)s[i]);
        if(strict){
            if(s[i]==' '||s[i]=='\t'||s[i]=='\r'||s[i]=='\n') continue;
            if(s[i]=='='){ pad++; continue; }
            if(v<0 || pad) goto invalid;
            digits++;
        } else if(v<0) continue;
        acc=(acc<<6)|(unsigned)v; bits+=6;                 /* unsigned: dịch trái không UB */
        if(bits>=8){ bits-=8; cbuf_putc(&b,(char)((acc>>bits)&0xFFu)); acc &= bits? (1u<<bits)-1u : 0u; } }  /* bỏ bit đã tiêu thụ → acc không tích luỹ vô hạn */
    if(strict && (pad>2 || (digits+pad)%4 || acc)) goto invalid;
    if(b.oom){ cbuf_free(&b); return luaL_error(L,"utils.base64_decode: hết bộ nhớ/quá lớn"); }
    return cbuf_push(L, &b);
invalid:
    cbuf_free(&b);
    lua_pushnil(L);
    lua_pushliteral(L,"base64.decode: invalid alphabet or padding");
    return 2;
}

/* ---------- json / cjson ----------
   Theo handbook: json "hoàn toàn giống LuaCJSON", nhưng lỗi trả nil, thông báo (như cjson.safe). Mã tự viết theo tài liệu LuaCJSON. */
#define MOC_JSON_MAXDEPTH 500                                        /* LuaCJSON: 1000; đệ quy C trên luồng GCD (ngăn xếp 512 KiB) nên giảm */
typedef struct {
    int raise;                                                       /* 1: ném lỗi (cjson), 0: nil, thông báo (json, cjson.safe) */
    int strict;                                                      /* 1: chuỗi phải là UTF-8 (câu trả lời web); 0: giữ nguyên byte như LuaCJSON */
    int null_nil;                                                    /* 1: null -> nil khi không có đối số 2 */
    int enc_depth, dec_depth, sparse_convert, sparse_ratio, sparse_safe;
    int precision;                                                   /* 0 = ngắn nhất đọc lại đúng; 1..16 = %.Ng */
    int bad_enc;                                                     /* NaN/Inf khi mã hoá: 0 lỗi, 1 ghi NaN/Infinity, 2 ghi null */
    int bad_dec;                                                     /* 1: nhận số ngoài chuẩn (hex, inf, nan) */
    int keep;                                                        /* encode_keep_buffer: chỉ nhớ để đọc lại, bộ đệm luôn giải phóng sau mỗi lần */
} JsonCfg;
#define JSON_CFG(raise,strict,nil,digits,bad) { raise, strict, nil, MOC_JSON_MAXDEPTH, MOC_JSON_MAXDEPTH, 0, 2, 10, digits, 0, bad, 1 }
/* json của script (số ngắn nhất đọc lại đúng, giải mã chỉ nhận JSON chuẩn) · phần nội bộ của engine · cjson · cjson.safe */
static const JsonCfg JSON_PUBLIC = JSON_CFG(0,0,0,0,0), JSON_INNER = JSON_CFG(1,1,1,0,0), JSON_CJSON = JSON_CFG(1,0,0,14,1), JSON_SAFE = JSON_CFG(0,0,0,14,1);
static const JsonCfg *json_cfg(lua_State *L){ const JsonCfg *c = (const JsonCfg*)lua_touserdata(L, lua_upvalueindex(1)); return c ? c : &JSON_PUBLIC; }
/* Validate Unicode scalar values, including shortest UTF-8 form. */
static int json_utf8(const char *s, size_t n){
    for(size_t i=0;i<n;){
        unsigned c=(unsigned char)s[i++];
        if(c<128) continue;
        if(c<194 || c>244) return 0;
        unsigned k=c<224?1:c<240?2:3;
        unsigned cp=c & (63u>>k);
        if(n-i<k) return 0;
        for(unsigned j=0;j<k;j++){
            unsigned t=(unsigned char)s[i++];
            if((t&192)!=128) return 0;
            cp=(cp<<6)|(t&63);
        }
        if((k==2 && cp<2048) || (k==3 && cp<65536) ||
           (cp>=0xd800 && cp<=0xdfff) || cp>0x10ffff) return 0;
    }
    return 1;
}
static void json_quote(CBuf *b, const char *s, size_t n){
    cbuf_putc(b,'"');
    for(size_t i=0;i<n;i++){ unsigned char c=(unsigned char)s[i];
        switch(c){
            case '"':  cbuf_puts(b,"\\\""); break;
            case '\\': cbuf_puts(b,"\\\\"); break;
            case '\b': cbuf_puts(b,"\\b"); break;
            case '\f': cbuf_puts(b,"\\f"); break;
            case '\n': cbuf_puts(b,"\\n"); break;
            case '\r': cbuf_puts(b,"\\r"); break;
            case '\t': cbuf_puts(b,"\\t"); break;
            default: if(c < 0x20){ char t[8]; snprintf(t,sizeof t,"\\u%04x",c); cbuf_puts(b,t); } else cbuf_putc(b,(char)c);
        }
    }
    cbuf_putc(b,'"');
}
/* Như LuaCJSON: mảng nếu mọi khoá là số nguyên dương (lỗ hổng thành null); bảng rỗng là {}. 1 = mảng, 0 = object, -1 = quá thưa. */
static int json_is_array(lua_State *L, int idx, const JsonCfg *c, lua_Integer *outlen){
    lua_Integer n=0, count=0;
    lua_pushnil(L);
    while(lua_next(L,idx)){
        lua_pop(L,1);
        lua_Integer k = lua_isinteger(L,-1) ? lua_tointeger(L,-1) : 0;
        if(lua_type(L,-1) != LUA_TNUMBER || k < 1){ lua_pop(L,1); return 0; }
        count++; if(k>n) n=k;
    }
    if(!count) return 0;
    if(c->sparse_ratio > 0 && n > c->sparse_safe && n / c->sparse_ratio > count) return c->sparse_convert ? 0 : -1;
    *outlen=n; return 1;
}
/* pretty>0: xuống dòng + thụt (pretty khoảng trắng mỗi cấp). pretty==0: nén. */
static void json_indent(CBuf *b, int pretty, int depth){
    if(pretty<=0) return;
    cbuf_putc(b,'\n');
    int spaces = depth*pretty;
    for(int i=0;i<spaces;i++) cbuf_putc(b,' ');
}
#define JSON_EMPTY_ARR_KEY "moc.json.empty_array"
#define JSON_EMPTY_OBJ_KEY "moc.json.empty_object"
#define JSON_ARRAY_MT_KEY  "moc.json.array_mt"
/* value tại idx có rawequal với sentinel đăng ký ở registry key? */
static int json_is_sentinel(lua_State *L, int idx, const char *key){
    lua_getfield(L, LUA_REGISTRYINDEX, key);
    int yes = lua_rawequal(L, idx, -1);
    lua_pop(L,1);
    return yes;
}
/* bảng tại idx có metatable == json.array_mt? (ép coi là mảng kể cả rỗng) */
static int json_has_mt(lua_State *L, int idx, const char *key){
    if(!lua_getmetatable(L,idx)) return 0;
    lua_getfield(L, LUA_REGISTRYINDEX, key);
    int yes = lua_rawequal(L,-1,-2);
    lua_pop(L,2);
    return yes;
}
typedef struct { CBuf b; const JsonCfg *c; int pretty, ok; const char *why; } JsonW;
static int json_enc(lua_State *L, int idx, JsonW *w, int depth){
    CBuf *b = &w->b; const JsonCfg *c = w->c; const int pretty = w->pretty;
    if(b->oom || !lua_checkstack(L,6)){ w->why = "hết bộ nhớ"; return 0; }
    STOP_LOOK(L);
    idx = lua_absindex(L,idx);
    switch(lua_type(L,idx)){
        case LUA_TNIL: cbuf_puts(b,"null"); return 1;
        case LUA_TLIGHTUSERDATA: if(!lua_touserdata(L,idx)){ cbuf_puts(b,"null"); return 1; } break;
        case LUA_TBOOLEAN: cbuf_puts(b, lua_toboolean(L,idx)?"true":"false"); return 1;
        case LUA_TNUMBER: {
            char t[48];
            if(lua_isinteger(L,idx)) snprintf(t,sizeof t,"%lld",(long long)lua_tointeger(L,idx));
            else {
                double d=lua_tonumber(L,idx);
                if(!isfinite(d)){
                    if(!c->bad_enc){ w->why = "number must not be NaN or Infinity"; return 0; }
                    cbuf_puts(b, c->bad_enc == 2 ? "null" : isnan(d) ? "NaN" : d > 0 ? "Infinity" : "-Infinity"); return 1;
                }
                snprintf(t,sizeof t,"%.*g",c->precision ? c->precision : 14,d);
                if(!c->precision && strtod(t,NULL) != d) snprintf(t,sizeof t,"%.17g",d);
            }
            cbuf_puts(b,t); return 1;
        }
        case LUA_TSTRING: { size_t n; const char *s=lua_tolstring(L,idx,&n); if(c->strict && !json_utf8(s,n)){ w->why = "chuỗi không phải UTF-8"; return 0; } json_quote(b,s,n); return 1; }
        case LUA_TTABLE: {
            if(json_is_sentinel(L,idx,JSON_EMPTY_ARR_KEY)){ cbuf_puts(b,"[]"); return 1; }
            if(json_is_sentinel(L,idx,JSON_EMPTY_OBJ_KEY)){ cbuf_puts(b,"{}"); return 1; }
            if(++depth > c->enc_depth){ w->why = "excessive depth"; return 0; }
            lua_Integer alen=0;
            int arr = json_has_mt(L,idx,JSON_ARRAY_MT_KEY);   /* json.array_mt ép coi là mảng */
            if(arr) alen = (lua_Integer)lua_rawlen(L,idx);
            else if(!json_has_mt(L,idx,"moc.json.object")) arr = json_is_array(L,idx,c,&alen);
            if(arr < 0){ w->why = "excessively sparse array"; return 0; }
            if(arr){
                cbuf_putc(b,'[');
                for(lua_Integer i=1;i<=alen;i++){
                    if(i>1) cbuf_putc(b,',');
                    json_indent(b,pretty,depth);
                    lua_rawgeti(L,idx,i);
                    if(!json_enc(L,-1,w,depth)){ lua_pop(L,1); return 0; }
                    lua_pop(L,1);
                }
                if(alen>0) json_indent(b,pretty,depth-1);
                cbuf_putc(b,']');
            } else {
                cbuf_putc(b,'{'); int first=1;
                lua_pushnil(L);
                while(lua_next(L,idx)){
                    int kt=lua_type(L,-2);
                    if(kt!=LUA_TSTRING && kt!=LUA_TNUMBER){ lua_pop(L,2); w->why = "table key must be a number or string"; return 0; }
                    if(!first) cbuf_putc(b,',');
                    json_indent(b,pretty,depth);
                    first=0;
                    if(kt==LUA_TSTRING){ size_t kn; const char *ks=lua_tolstring(L,-2,&kn); if(c->strict && !json_utf8(ks,kn)){ lua_pop(L,2); w->why = "khoá không phải UTF-8"; return 0; } json_quote(b,ks,kn); }
                    else { lua_pushvalue(L,-2); size_t kn; const char *ks=lua_tolstring(L,-1,&kn); json_quote(b,ks,kn); lua_pop(L,1); } /* copy khoá số rồi mới tolstring (tránh hỏng khoá của lua_next) */
                    cbuf_putc(b,':'); if(pretty>0) cbuf_putc(b,' ');
                    if(!json_enc(L,-1,w,depth)){ lua_pop(L,2); return 0; }
                    lua_pop(L,1);
                }
                if(!first) json_indent(b,pretty,depth-1);
                cbuf_putc(b,'}');
            }
            return 1;
        }
        default: break;
    }
    w->why = "type not supported"; return 0;                  /* function/userdata/thread */
}
/* Toàn bộ việc mã hoá chạy trong lời gọi có bảo vệ: hết bộ nhớ Lua giữa chừng không bỏ rơi bộ đệm. */
static int json_enc_body(lua_State *L){
    JsonW *w = (JsonW*)lua_touserdata(L,1);
    if(!json_enc(L,2,w,0) || w->b.oom) return 0;
    lua_pushlstring(L, w->b.data ? w->b.data : "", w->b.len);
    w->ok = 1; return 1;
}
static int l_json_encode(lua_State *L){
    luaL_checkany(L,1);
    const JsonCfg *c = json_cfg(L);
    int pretty=0;   /* arg 2: true -> 2 khoảng trắng; số -> số khoảng trắng (trần 8); mặc định nén */
    if(lua_isboolean(L,2)) pretty = lua_toboolean(L,2) ? 2 : 0;
    else if(lua_isnumber(L,2)){ lua_Integer p=lua_tointeger(L,2); if(p<0)p=0; if(p>8)p=8; pretty=(int)p; }
    JsonW w = { .c = c, .pretty = pretty }; cbuf_init(&w.b);
    lua_pushcfunction(L, json_enc_body); lua_pushlightuserdata(L, &w); lua_pushvalue(L,1);
    int rc = lua_pcall(L,2,1,0), oom = w.b.oom;
    cbuf_free(&w.b);
    if(rc) return lua_error(L);
    if(w.ok) return 1;
    lua_pushnil(L); lua_pushfstring(L, "json.encode: Cannot serialise: %s", oom || !w.why ? "kết quả quá lớn" : w.why);
    if(c->raise) return lua_error(L);
    return 2;
}
/* scratch: bộ đệm dùng chung cho mọi chuỗi của một lần đọc, giải phóng ở json_decode_text. top: số phần tử của mảng ngoài cùng, -1 = không phải mảng. */
typedef struct { const char *p, *end; const JsonCfg *c; int depth, preserve, ok; CBuf scratch; lua_Integer top; } JsonR;
static int jhex(int c){ if(c>='0'&&c<='9')return c-'0'; if(c>='a'&&c<='f')return c-'a'+10; if(c>='A'&&c<='F')return c-'A'+10; return -1; }
static int jutf8(unsigned cp, char *o){
    if(cp<0x80){ o[0]=(char)cp; return 1; }
    if(cp<0x800){ o[0]=(char)(0xC0|(cp>>6)); o[1]=(char)(0x80|(cp&0x3F)); return 2; }
    if(cp<0x10000){ o[0]=(char)(0xE0|(cp>>12)); o[1]=(char)(0x80|((cp>>6)&0x3F)); o[2]=(char)(0x80|(cp&0x3F)); return 3; }
    o[0]=(char)(0xF0|(cp>>18)); o[1]=(char)(0x80|((cp>>12)&0x3F)); o[2]=(char)(0x80|((cp>>6)&0x3F)); o[3]=(char)(0x80|(cp&0x3F)); return 4;
}
static void json_skip_ws(JsonR *r){ while(r->p<r->end){ char c=*r->p; if(c==' '||c=='\t'||c=='\n'||c=='\r') r->p++; else break; } }
static int json_parse_val(lua_State *L, JsonR *r);
static int json_parse_string(lua_State *L, JsonR *r){ /* *r->p == '"' */
    r->p++; CBuf *b = &r->scratch; b->len = 0; b->oom = 0;
    while(r->p<r->end){ unsigned char c=(unsigned char)*r->p++;
        if(c=='"'){ if(b->oom) return 0; lua_pushlstring(L,b->data?b->data:"",b->len); return 1; }
        if(c=='\\'){
            if(r->p>=r->end)return 0;
            char e=*r->p++;
            switch(e){
                case '"': cbuf_putc(b,'"'); break;  case '\\': cbuf_putc(b,'\\'); break; case '/': cbuf_putc(b,'/'); break;
                case 'b': cbuf_putc(b,'\b'); break; case 'f': cbuf_putc(b,'\f'); break;  case 'n': cbuf_putc(b,'\n'); break;
                case 'r': cbuf_putc(b,'\r'); break; case 't': cbuf_putc(b,'\t'); break;
                case 'u': {
                    if(r->end - r->p < 4)return 0;
                    unsigned cp=0; for(int i=0;i<4;i++){ int h=jhex((unsigned char)r->p[i]); if(h<0)return 0; cp=(cp<<4)|h; }
                    r->p+=4;
                    if(cp>=0xD800 && cp<=0xDBFF && r->end-r->p>=6 && r->p[0]=='\\' && r->p[1]=='u'){
                        unsigned lo=0; int ok=1; for(int i=0;i<4;i++){ int h=jhex((unsigned char)r->p[2+i]); if(h<0){ ok=0; break; } lo=(lo<<4)|h; }
                        if(ok && lo>=0xDC00 && lo<=0xDFFF){ r->p+=6; cp=0x10000 + ((cp-0xD800)<<10) + (lo-0xDC00); }
                    }
                    if(cp>=0xD800 && cp<=0xDFFF)return 0;
                    char u[4]; int ul=jutf8(cp,u); cbuf_put(b,u,(size_t)ul); break;
                }
                default: return 0;
            }
        } else if(c < 0x20)return 0; /* ký tự điều khiển chưa escape */
        else cbuf_putc(b,(char)c);
    }
    return 0; /* chuỗi chưa đóng */
}
static int json_parse_val(lua_State *L, JsonR *r){
    if(r->depth > r->c->dec_depth || !lua_checkstack(L,6)) return 0;
    STOP_LOOK(L);
    json_skip_ws(r);
    if(r->p>=r->end) return 0;
    char c=*r->p;
    if(c=='"') return json_parse_string(L,r);
    if(c=='{' || c=='['){
        if(!lua_checkstack(L,6) || r->depth >= r->c->dec_depth) return 0;
        int isobj=(c=='{'); r->p++; r->depth++;
        lua_newtable(L);
        if(isobj && r->preserve){
            lua_getfield(L,LUA_REGISTRYINDEX,"moc.json.object");
            lua_setmetatable(L,-2);
        }
        json_skip_ws(r);
        if(r->p<r->end && *r->p==(isobj?'}':']')){ r->p++; r->depth--; if(!isobj && !r->depth) r->top = 0; return 1; }
        lua_Integer ai=1;
        for(;;){
            json_skip_ws(r);
            if(isobj){
                if(r->p>=r->end || *r->p!='"'){ lua_pop(L,1); return 0; }
                if(!json_parse_string(L,r)){ lua_pop(L,1); return 0; } /* khoá */
                json_skip_ws(r);
                if(r->p>=r->end || *r->p!=':'){ lua_pop(L,2); return 0; }
                r->p++;
                if(!json_parse_val(L,r)){ lua_pop(L,2); return 0; }  /* giá trị */
                lua_settable(L,-3);
            } else {
                if(!json_parse_val(L,r)){ lua_pop(L,1); return 0; }
                lua_seti(L,-2,ai++);
            }
            json_skip_ws(r);
            if(r->p>=r->end){ lua_pop(L,1); return 0; }
            char d=*r->p++;
            if(d==',') continue;
            if(d==(isobj?'}':']')){ r->depth--; if(!isobj && !r->depth) r->top = ai - 1; return 1; }
            lua_pop(L,1); return 0;
        }
    }
    if(c=='t'){ if(r->end-r->p>=4 && strncmp(r->p,"true",4)==0){ r->p+=4; lua_pushboolean(L,1); return 1; } return 0; }
    if(c=='f'){ if(r->end-r->p>=5 && strncmp(r->p,"false",5)==0){ r->p+=5; lua_pushboolean(L,0); return 1; } return 0; }
    if(c=='n' && !(r->c->bad_dec && r->end-r->p>=3 && r->p[1]=='a')){ if(r->end-r->p>=4 && strncmp(r->p,"null",4)==0){ r->p+=4;
        if(r->preserve) lua_pushlightuserdata(L,NULL);
        else lua_pushnil(L);
        return 1; } return 0; }
    const char *start=r->p;
    if(r->c->bad_dec && strchr("+-0123456789iInN", c)){                /* cjson: số ngoài chuẩn (hex, inf, nan) theo cách đọc của Lua/strtod */
        char *stop; double d = strtod(start,&stop);
        const char *q = start + (c=='-'||c=='+');
        if(stop > start && stop <= r->end && ((q+1 < r->end && q[0]=='0' && (q[1]=='x'||q[1]=='X')) || c=='+' || !isfinite(d))){
            r->p = stop;
            if(isfinite(d) && d == floor(d) && fabs(d) < 9007199254740992.0) lua_pushinteger(L,(lua_Integer)d); else lua_pushnumber(L,d);
            return 1;
        }
    }
    if(c!='-' && !(c>='0'&&c<='9')) return 0; /* chặn inf/nan/+/ký tự lạ */
    if(c=='-') r->p++;
    if(r->p==r->end || *r->p<'0' || *r->p>'9') return 0;
    if(*r->p=='0') r->p++;
    else while(r->p<r->end && *r->p>='0' && *r->p<='9') r->p++;
    int integer=1;
    if(r->p<r->end && *r->p=='.'){
        integer=0;
        const char *digits=++r->p;
        while(r->p<r->end && *r->p>='0' && *r->p<='9') r->p++;
        if(digits==r->p) return 0;
    }
    if(r->p<r->end && (*r->p=='e'||*r->p=='E')){
        integer=0;
        r->p++;
        if(r->p<r->end && (*r->p=='+'||*r->p=='-')) r->p++;
        const char *digits=r->p;
        while(r->p<r->end && *r->p>='0' && *r->p<='9') r->p++;
        if(digits==r->p) return 0;
    }
    char *end;
    if(integer){
        errno=0;
        long long v=strtoll(start,&end,10);
        if(errno!=ERANGE && end==r->p){ lua_pushinteger(L,v); return 1; }
    }
    double d=strtod(start,&end);
    if(end!=r->p || !isfinite(d)) return 0;
    lua_pushnumber(L,d);
    return 1;
}
static int json_dec_body(lua_State *L){ JsonR *r = (JsonR*)lua_touserdata(L,1); return r->ok = json_parse_val(L,r); }
/* Đẩy giá trị (hoặc nil, lỗi) như json.decode. s phải còn trên stack hoặc là bộ nhớ C. top (tuỳ chọn): số phần tử của mảng ngoài cùng kể cả null, -1 = không phải mảng. */
static int json_decode_text(lua_State *L, const JsonCfg *c, const char *s, size_t n, int preserve, lua_Integer *top){
    JsonR r = { .p = s, .end = s+n, .c = c, .preserve = preserve, .top = -1 };
    cbuf_init(&r.scratch);
    if(!c->strict || json_utf8(s,n)){
        lua_pushcfunction(L, json_dec_body); lua_pushlightuserdata(L, &r);
        int rc = lua_pcall(L,1,1,0);
        cbuf_free(&r.scratch);
        if(rc) return lua_error(L);
        if(!r.ok) lua_pop(L,1);
    }
    if(!r.ok){ lua_pushnil(L); lua_pushfstring(L,"json.decode: JSON không hợp lệ ở byte %d", (int)(r.p - s) + 1); return 2; }
    json_skip_ws(&r);
    if(r.p != r.end){ lua_pop(L,1); lua_pushnil(L); lua_pushfstring(L,"json.decode: dư ký tự sau JSON ở byte %d", (int)(r.p - s) + 1); return 2; }
    if(top) *top = r.top;
    return 1;
}
static int l_json_decode(lua_State *L){
    const JsonCfg *c = json_cfg(L);
    if(!c->raise && !lua_isnone(L,1) && !lua_isstring(L,1)){                    /* like cjson.safe: argument errors are nil, reason too (the body of a failed download is nil) */
        lua_pushnil(L); lua_pushfstring(L,"bad argument #1 to 'decode' (string expected, got %s)", luaL_typename(L,1)); return 2;
    }
    size_t n; const char *s=luaL_checklstring(L,1,&n);
    int k = json_decode_text(L, c, s, n, lua_isboolean(L,2) ? lua_toboolean(L,2) : !c->null_nil, NULL);       /* đối số 2: false -> null thành nil */
    return k == 2 && c->raise && c != &JSON_INNER ? lua_error(L) : k;
}
/* Bảng {encode, decode} ở đỉnh stack theo cấu hình c. */
static void json_new(lua_State *L, const JsonCfg *c){
    lua_newtable(L);
    lua_pushlightuserdata(L,(void*)c); lua_pushcclosure(L,l_json_encode,1); lua_setfield(L,-2,"encode");
    lua_pushlightuserdata(L,(void*)c); lua_pushcclosure(L,l_json_decode,1); lua_setfield(L,-2,"decode");
}

/* cjson / cjson.safe (tài liệu LuaCJSON 2.1): mỗi bản do cjson.new() tạo có cấu hình riêng, giữ trong userdata là upvalue 1. */
static int cjson_flag(lua_State *L, int arg, int *v, const char *third){           /* boolean hoặc tên; trả giá trị hiện hành */
    const char *const names[] = {"off","on",third,NULL};
    if(!lua_isnoneornil(L,arg)){ if(lua_isboolean(L,arg)) *v = lua_toboolean(L,arg); else *v = luaL_checkoption(L,arg,NULL,names); }
    if(*v == 2) lua_pushstring(L,third); else lua_pushboolean(L,*v);
    return 1;
}
static int cjson_int(lua_State *L, int arg, int *v, int lo, int hi){
    if(!lua_isnoneornil(L,arg)){ lua_Integer n = luaL_checkinteger(L,arg); luaL_argcheck(L, n >= lo && n <= hi, arg, "ngoài khoảng cho phép"); *v = (int)n; }
    lua_pushinteger(L,*v); return 1;
}
#define CJSON_CFG ((JsonCfg*)lua_touserdata(L, lua_upvalueindex(1)))
static int l_cjson_enc_depth(lua_State *L){ return cjson_int(L,1,&CJSON_CFG->enc_depth,1,MOC_JSON_MAXDEPTH); }
static int l_cjson_dec_depth(lua_State *L){ return cjson_int(L,1,&CJSON_CFG->dec_depth,1,MOC_JSON_MAXDEPTH); }
static int l_cjson_precision(lua_State *L){ JsonCfg *c = CJSON_CFG; int v = c->precision ? c->precision : 14, set = !lua_isnoneornil(L,1); cjson_int(L,1,&v,1,16); if(set) c->precision = v; return 1; }
static int l_cjson_bad_enc(lua_State *L){ return cjson_flag(L,1,&CJSON_CFG->bad_enc,"null"); }
static int l_cjson_bad_dec(lua_State *L){ return cjson_flag(L,1,&CJSON_CFG->bad_dec,NULL); }
static int l_cjson_keep(lua_State *L){ return cjson_flag(L,1,&CJSON_CFG->keep,NULL); }
static int l_cjson_sparse(lua_State *L){
    JsonCfg *c = CJSON_CFG; lua_settop(L,3);
    cjson_flag(L,1,&c->sparse_convert,NULL); cjson_int(L,2,&c->sparse_ratio,0,INT_MAX); cjson_int(L,3,&c->sparse_safe,0,INT_MAX); return 3;
}
static int l_cjson_new(lua_State *L){
    static const luaL_Reg fns[] = {{"encode",l_json_encode},{"decode",l_json_decode},{"encode_max_depth",l_cjson_enc_depth},{"decode_max_depth",l_cjson_dec_depth},
        {"encode_number_precision",l_cjson_precision},{"encode_invalid_numbers",l_cjson_bad_enc},{"decode_invalid_numbers",l_cjson_bad_dec},{"encode_keep_buffer",l_cjson_keep},
        {"encode_sparse_array",l_cjson_sparse},{"new",l_cjson_new},{NULL,NULL}};
    const JsonCfg *from = (const JsonCfg*)lua_touserdata(L, lua_upvalueindex(1));
    if(!lua_islightuserdata(L, lua_upvalueindex(1))) from = from->raise ? &JSON_CJSON : &JSON_SAFE;         /* cjson.new(): cấu hình mặc định, không chép của bản đang dùng */
    lua_newtable(L);
    JsonCfg *c = (JsonCfg*)lua_newuserdatauv(L,sizeof *c,0); *c = *from;
    luaL_setfuncs(L, fns, 1);
    lua_pushlightuserdata(L,NULL); lua_setfield(L,-2,"null");
    lua_pushliteral(L,"cjson"); lua_setfield(L,-2,"_NAME");
    lua_pushliteral(L,"2.1.0"); lua_setfield(L,-2,"_VERSION");
    return 1;
}
static int cjson_open(lua_State *L, const JsonCfg *c){ lua_pushlightuserdata(L,(void*)c); lua_pushcclosure(L,l_cjson_new,1); lua_call(L,0,1); return 1; }
static int l_cjson_open(lua_State *L){ return cjson_open(L,&JSON_CJSON); }
static int l_cjson_safe_open(lua_State *L){ return cjson_open(L,&JSON_SAFE); }

/* ---------- utils: hex + url (C thuần, test được) ---------- */
static int l_utils_hexenc(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    static const char H[]="0123456789abcdef";
    CBuf b; cbuf_init(&b);
    for(size_t i=0;i<n;i++){ cbuf_putc(&b,H[s[i]>>4]); cbuf_putc(&b,H[s[i]&0xF]); }
    if(b.oom){ cbuf_free(&b); return luaL_error(L,"utils.hex_encode: quá lớn"); }
    return cbuf_push(L, &b);
}
static int l_utils_hexdec(lua_State *L){
    size_t n; const char *s=luaL_checklstring(L,1,&n);
    CBuf b; cbuf_init(&b); int hi=-1;
    for(size_t i=0;i<n;i++){ int c=(unsigned char)s[i];
        if(c==' '||c=='\t'||c=='\n'||c=='\r') continue;
        int v=jhex(c);
        if(v<0){ cbuf_free(&b); return luaL_error(L,"utils.hex_decode: ký tự không hợp lệ"); }
        if(hi<0) hi=v; else { cbuf_putc(&b,(char)((hi<<4)|v)); hi=-1; }
    }
    if(hi>=0){ cbuf_free(&b); return luaL_error(L,"utils.hex_decode: số ký tự hex lẻ"); }
    if(b.oom){ cbuf_free(&b); return luaL_error(L,"utils.hex_decode: quá lớn"); }
    return cbuf_push(L, &b);
}
static int url_unreserved(int c){ return (c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='-'||c=='_'||c=='.'||c=='~'; }
static int l_utils_urlenc(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    static const char H[]="0123456789ABCDEF";
    CBuf b; cbuf_init(&b);
    for(size_t i=0;i<n;i++){ int c=s[i];
        if(url_unreserved(c)) cbuf_putc(&b,(char)c);
        else { cbuf_putc(&b,'%'); cbuf_putc(&b,H[c>>4]); cbuf_putc(&b,H[c&0xF]); } }
    if(b.oom){ cbuf_free(&b); return luaL_error(L,"utils.url_encode: quá lớn"); }
    return cbuf_push(L, &b);
}
static int l_utils_urldec(lua_State *L){
    size_t n; const char *s=luaL_checklstring(L,1,&n);
    CBuf b; cbuf_init(&b);
    for(size_t i=0;i<n;i++){ int c=(unsigned char)s[i];
        if(c=='+') cbuf_putc(&b,' ');
        else if(c=='%'){
            if(i+2>=n){ cbuf_free(&b); return luaL_error(L,"utils.url_decode: %% thiếu ký tự"); }
            int h1=jhex((unsigned char)s[i+1]), h2=jhex((unsigned char)s[i+2]);
            if(h1<0||h2<0){ cbuf_free(&b); return luaL_error(L,"utils.url_decode: %% không hợp lệ"); }
            cbuf_putc(&b,(char)((h1<<4)|h2)); i+=2;
        } else cbuf_putc(&b,(char)c); }
    if(b.oom){ cbuf_free(&b); return luaL_error(L,"utils.url_decode: quá lớn"); }
    return cbuf_push(L, &b);
}

/* Whole texts and files on Apple systems: the system's digests and zlib use the instructions of the processor. The C code below serves the tests, HMAC and whatever works on single blocks. */
#ifdef __APPLE__
#include <CommonCrypto/CommonDigest.h>
#include <zlib.h>
#undef FAR                                                               /* zconf.h; a name here */
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
typedef struct { int kind; union { CC_MD5_CTX md5; CC_SHA1_CTX sha1; CC_SHA256_CTX sha256; CC_SHA512_CTX sha512; } u; } FastHash;
static void fast_start(FastHash *h, int kind){ h->kind=kind; if(kind==0) CC_MD5_Init(&h->u.md5); else if(kind==1) CC_SHA1_Init(&h->u.sha1); else if(kind==4) CC_SHA512_Init(&h->u.sha512); else CC_SHA256_Init(&h->u.sha256); }
static void fast_add(FastHash *h, const unsigned char *p, size_t n){
    while(n){ CC_LONG k=n>1u<<30?1u<<30:(CC_LONG)n; if(h->kind==0) CC_MD5_Update(&h->u.md5,p,k); else if(h->kind==1) CC_SHA1_Update(&h->u.sha1,p,k); else if(h->kind==4) CC_SHA512_Update(&h->u.sha512,p,k); else CC_SHA256_Update(&h->u.sha256,p,k); p+=k; n-=k; }
}
static size_t fast_end(FastHash *h, unsigned char *out){ if(h->kind==0){ CC_MD5_Final(out,&h->u.md5); return 16; } if(h->kind==1){ CC_SHA1_Final(out,&h->u.sha1); return 20; } if(h->kind==4){ CC_SHA512_Final(out,&h->u.sha512); return 64; } CC_SHA256_Final(out,&h->u.sha256); return 32; }      /* 3 is crc32 in file sums */
#pragma clang diagnostic pop
static uint32_t crc_more(uint32_t crc, const unsigned char *p, size_t n){ while(n){ uInt k=n>1u<<30?1u<<30:(uInt)n; crc=(uint32_t)crc32(crc,p,k); p+=k; n-=k; } return crc; }
#else
static uint32_t crc_more(uint32_t crc, const unsigned char *p, size_t n){
    static uint32_t t[256]; if(!t[255]) for(uint32_t i=0;i<256;i++){ uint32_t c=i; for(int k=0;k<8;k++) c=(c>>1)^(0xEDB88320u&(0u-(c&1u))); t[i]=c; }
    crc=~crc; for(size_t i=0;i<n;i++) crc=t[(crc^p[i])&255]^(crc>>8);
    return ~crc;
}
#endif
static void push_hex(lua_State *L, const unsigned char *dig, size_t n);
#ifdef __APPLE__
static int fast_text(lua_State *L, int kind){ size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n); unsigned char dig[64]; FastHash h; fast_start(&h,kind); fast_add(&h,s,n); push_hex(L,dig,fast_end(&h,dig)); return 1; }
#define FAST_TEXT(kind) return fast_text(L,kind)
#else
#define FAST_TEXT(kind) (void)0
#endif

/* ---------- utils.md5 (RFC 1321, C thuần — test theo vector chuẩn) ---------- */
static uint32_t md5_rotl(uint32_t x, int c){ return (x << c) | (x >> (32 - c)); }
static void md5_block(uint32_t st[4], const unsigned char *p){
    static const uint32_t K[64]={
        0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
        0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,
        0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
        0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
        0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
        0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
        0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
        0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391};
    static const int S[64]={7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,
        5,9,14,20,5,9,14,20,5,9,14,20,5,9,14,20,
        4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,
        6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21};
    uint32_t M[16];
    for(int i=0;i<16;i++) M[i]=(uint32_t)p[i*4]|((uint32_t)p[i*4+1]<<8)|((uint32_t)p[i*4+2]<<16)|((uint32_t)p[i*4+3]<<24);
    uint32_t A=st[0],B=st[1],C=st[2],D=st[3];
    for(int i=0;i<64;i++){
        uint32_t F; int g;
        if(i<16){ F=(B&C)|(~B&D); g=i; }
        else if(i<32){ F=(D&B)|(~D&C); g=(5*i+1)&15; }
        else if(i<48){ F=B^C^D; g=(3*i+5)&15; }
        else { F=C^(B|~D); g=(7*i)&15; }
        F=F+A+K[i]+M[g]; A=D; D=C; C=B; B=B+md5_rotl(F,S[i]);
    }
    st[0]+=A; st[1]+=B; st[2]+=C; st[3]+=D;
}
static int l_utils_md5(lua_State *L){
    FAST_TEXT(0);
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    uint32_t st[4]={0x67452301,0xefcdab89,0x98badcfe,0x10325476};
    size_t i=0; while(n-i>=64){ md5_block(st,s+i); i+=64; }
    unsigned char blk[64]; size_t rem=n-i;
    memcpy(blk,s+i,rem); blk[rem++]=0x80;
    if(rem>56){ memset(blk+rem,0,64-rem); md5_block(st,blk); memset(blk,0,56); }
    else { memset(blk+rem,0,56-rem); }
    uint64_t bits=(uint64_t)n*8; for(int k=0;k<8;k++) blk[56+k]=(unsigned char)(bits>>(8*k));
    md5_block(st,blk);
    unsigned char dig[16];
    for(int k=0;k<4;k++){ dig[k*4]=st[k]&0xFF; dig[k*4+1]=(st[k]>>8)&0xFF; dig[k*4+2]=(st[k]>>16)&0xFF; dig[k*4+3]=(st[k]>>24)&0xFF; }
    static const char H[]="0123456789abcdef"; char hex[32];
    for(int k=0;k<16;k++){ hex[k*2]=H[dig[k]>>4]; hex[k*2+1]=H[dig[k]&0xF]; }
    lua_pushlstring(L,hex,32); return 1;
}

/* ---------- hex hoá digest (dùng chung cho sha1/sha256) ---------- */
static void push_hex(lua_State *L, const unsigned char *dig, size_t n){
    static const char H[]="0123456789abcdef";
    char hex[128]; /* đủ cho tới 64 byte digest */
    for(size_t k=0;k<n;k++){ hex[k*2]=H[dig[k]>>4]; hex[k*2+1]=H[dig[k]&0xF]; }
    lua_pushlstring(L,hex,n*2);
}

/* ---------- utils.sha1 (RFC 3174, C thuần — test theo vector chuẩn) ---------- */
static uint32_t sha_rotl(uint32_t x,int c){ return (x<<c)|(x>>(32-c)); }
static void sha1_block(uint32_t st[5], const unsigned char *p){
    uint32_t w[80];
    for(int i=0;i<16;i++) w[i]=((uint32_t)p[i*4]<<24)|((uint32_t)p[i*4+1]<<16)|((uint32_t)p[i*4+2]<<8)|(uint32_t)p[i*4+3];
    for(int i=16;i<80;i++) w[i]=sha_rotl(w[i-3]^w[i-8]^w[i-14]^w[i-16],1);
    uint32_t a=st[0],b=st[1],c=st[2],d=st[3],e=st[4];
    for(int i=0;i<80;i++){
        uint32_t f,k;
        if(i<20){ f=(b&c)|(~b&d); k=0x5A827999; }
        else if(i<40){ f=b^c^d; k=0x6ED9EBA1; }
        else if(i<60){ f=(b&c)|(b&d)|(c&d); k=0x8F1BBCDC; }
        else { f=b^c^d; k=0xCA62C1D6; }
        uint32_t t=sha_rotl(a,5)+f+e+k+w[i]; e=d; d=c; c=sha_rotl(b,30); b=a; a=t;
    }
    st[0]+=a; st[1]+=b; st[2]+=c; st[3]+=d; st[4]+=e;
}
/* padding big-endian dùng chung cho sha1/sha256 (khối 64B, độ dài 64-bit BE ở cuối) */
static void sha_finish_be(const unsigned char *s, size_t n,
                          void (*block)(uint32_t*,const unsigned char*), uint32_t *st){
    size_t i=0; while(n-i>=64){ block(st,s+i); i+=64; }
    unsigned char blk[64]; size_t rem=n-i;
    memcpy(blk,s+i,rem); blk[rem++]=0x80;
    if(rem>56){ memset(blk+rem,0,64-rem); block(st,blk); memset(blk,0,56); }
    else { memset(blk+rem,0,56-rem); }
    uint64_t bits=(uint64_t)n*8;
    for(int k=0;k<8;k++) blk[56+k]=(unsigned char)(bits>>(8*(7-k)));
    block(st,blk);
}
static int l_utils_sha1(lua_State *L){
    FAST_TEXT(1);
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    uint32_t st[5]={0x67452301,0xEFCDAB89,0x98BADCFE,0x10325476,0xC3D2E1F0};
    sha_finish_be(s,n,sha1_block,st);
    unsigned char dig[20];
    for(int k=0;k<5;k++){ dig[k*4]=(st[k]>>24)&0xFF; dig[k*4+1]=(st[k]>>16)&0xFF; dig[k*4+2]=(st[k]>>8)&0xFF; dig[k*4+3]=st[k]&0xFF; }
    push_hex(L,dig,20); return 1;
}

/* ---------- utils.sha256 (FIPS 180-4, C thuần — test theo vector chuẩn) ---------- */
static uint32_t sha_rotr(uint32_t x,int c){ return (x>>c)|(x<<(32-c)); }
static void sha256_block(uint32_t st[8], const unsigned char *p){
    static const uint32_t K[64]={
        0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
        0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
        0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
        0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
        0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
        0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
        0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
        0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2};
    uint32_t w[64];
    for(int i=0;i<16;i++) w[i]=((uint32_t)p[i*4]<<24)|((uint32_t)p[i*4+1]<<16)|((uint32_t)p[i*4+2]<<8)|(uint32_t)p[i*4+3];
    for(int i=16;i<64;i++){
        uint32_t s0=sha_rotr(w[i-15],7)^sha_rotr(w[i-15],18)^(w[i-15]>>3);
        uint32_t s1=sha_rotr(w[i-2],17)^sha_rotr(w[i-2],19)^(w[i-2]>>10);
        w[i]=w[i-16]+s0+w[i-7]+s1;
    }
    uint32_t a=st[0],b=st[1],c=st[2],d=st[3],e=st[4],f=st[5],g=st[6],h=st[7];
    for(int i=0;i<64;i++){
        uint32_t S1=sha_rotr(e,6)^sha_rotr(e,11)^sha_rotr(e,25);
        uint32_t ch=(e&f)^(~e&g);
        uint32_t t1=h+S1+ch+K[i]+w[i];
        uint32_t S0=sha_rotr(a,2)^sha_rotr(a,13)^sha_rotr(a,22);
        uint32_t maj=(a&b)^(a&c)^(b&c);
        uint32_t t2=S0+maj;
        h=g; g=f; f=e; e=d+t1; d=c; c=b; b=a; a=t1+t2;
    }
    st[0]+=a; st[1]+=b; st[2]+=c; st[3]+=d; st[4]+=e; st[5]+=f; st[6]+=g; st[7]+=h;
}
static int l_utils_sha256(lua_State *L){
    FAST_TEXT(2);
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    uint32_t st[8]={0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19};
    sha_finish_be(s,n,sha256_block,st);
    unsigned char dig[32];
    for(int k=0;k<8;k++){ dig[k*4]=(st[k]>>24)&0xFF; dig[k*4+1]=(st[k]>>16)&0xFF; dig[k*4+2]=(st[k]>>8)&0xFF; dig[k*4+3]=st[k]&0xFF; }
    push_hex(L,dig,32); return 1;
}

/* ---------- utils.sha512 (FIPS 180-4) — cho crypto.digest/hmac và mã một lần SHA512 ---------- */
static uint64_t rotr64(uint64_t x,int c){ return (x>>c)|(x<<(64-c)); }
static void sha512_block(uint64_t st[8], const unsigned char *p){
    static const uint64_t K[80]={
        0x428a2f98d728ae22ull,0x7137449123ef65cdull,0xb5c0fbcfec4d3b2full,0xe9b5dba58189dbbcull,
        0x3956c25bf348b538ull,0x59f111f1b605d019ull,0x923f82a4af194f9bull,0xab1c5ed5da6d8118ull,
        0xd807aa98a3030242ull,0x12835b0145706fbeull,0x243185be4ee4b28cull,0x550c7dc3d5ffb4e2ull,
        0x72be5d74f27b896full,0x80deb1fe3b1696b1ull,0x9bdc06a725c71235ull,0xc19bf174cf692694ull,
        0xe49b69c19ef14ad2ull,0xefbe4786384f25e3ull,0x0fc19dc68b8cd5b5ull,0x240ca1cc77ac9c65ull,
        0x2de92c6f592b0275ull,0x4a7484aa6ea6e483ull,0x5cb0a9dcbd41fbd4ull,0x76f988da831153b5ull,
        0x983e5152ee66dfabull,0xa831c66d2db43210ull,0xb00327c898fb213full,0xbf597fc7beef0ee4ull,
        0xc6e00bf33da88fc2ull,0xd5a79147930aa725ull,0x06ca6351e003826full,0x142929670a0e6e70ull,
        0x27b70a8546d22ffcull,0x2e1b21385c26c926ull,0x4d2c6dfc5ac42aedull,0x53380d139d95b3dfull,
        0x650a73548baf63deull,0x766a0abb3c77b2a8ull,0x81c2c92e47edaee6ull,0x92722c851482353bull,
        0xa2bfe8a14cf10364ull,0xa81a664bbc423001ull,0xc24b8b70d0f89791ull,0xc76c51a30654be30ull,
        0xd192e819d6ef5218ull,0xd69906245565a910ull,0xf40e35855771202aull,0x106aa07032bbd1b8ull,
        0x19a4c116b8d2d0c8ull,0x1e376c085141ab53ull,0x2748774cdf8eeb99ull,0x34b0bcb5e19b48a8ull,
        0x391c0cb3c5c95a63ull,0x4ed8aa4ae3418acbull,0x5b9cca4f7763e373ull,0x682e6ff3d6b2b8a3ull,
        0x748f82ee5defb2fcull,0x78a5636f43172f60ull,0x84c87814a1f0ab72ull,0x8cc702081a6439ecull,
        0x90befffa23631e28ull,0xa4506cebde82bde9ull,0xbef9a3f7b2c67915ull,0xc67178f2e372532bull,
        0xca273eceea26619cull,0xd186b8c721c0c207ull,0xeada7dd6cde0eb1eull,0xf57d4f7fee6ed178ull,
        0x06f067aa72176fbaull,0x0a637dc5a2c898a6ull,0x113f9804bef90daeull,0x1b710b35131c471bull,
        0x28db77f523047d84ull,0x32caab7b40c72493ull,0x3c9ebe0a15c9bebcull,0x431d67c49c100d4cull,
        0x4cc5d4becb3e42b6ull,0x597f299cfc657e2aull,0x5fcb6fab3ad6faecull,0x6c44198c4a475817ull};
    uint64_t w[80], v[8];
    for(int i=0;i<16;i++){ w[i]=0; for(int k=0;k<8;k++) w[i]=(w[i]<<8)|p[i*8+k]; }
    for(int i=16;i<80;i++) w[i]=w[i-16]+(rotr64(w[i-15],1)^rotr64(w[i-15],8)^(w[i-15]>>7))+w[i-7]+(rotr64(w[i-2],19)^rotr64(w[i-2],61)^(w[i-2]>>6));
    memcpy(v,st,sizeof v);
    for(int i=0;i<80;i++){
        uint64_t t1=v[7]+(rotr64(v[4],14)^rotr64(v[4],18)^rotr64(v[4],41))+((v[4]&v[5])^(~v[4]&v[6]))+K[i]+w[i];
        uint64_t t2=(rotr64(v[0],28)^rotr64(v[0],34)^rotr64(v[0],39))+((v[0]&v[1])^(v[0]&v[2])^(v[1]&v[2]));
        memmove(v+1,v,7*sizeof *v); v[4]+=t1; v[0]=t1+t2;
    }
    for(int i=0;i<8;i++) st[i]+=v[i];
}
static int l_utils_sha512(lua_State *L){
    FAST_TEXT(4);
    size_t n, i=0; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    uint64_t st[8]={0x6a09e667f3bcc908ull,0xbb67ae8584caa73bull,0x3c6ef372fe94f82bull,0xa54ff53a5f1d36f1ull,0x510e527fade682d1ull,0x9b05688c2b3e6c1full,0x1f83d9abfb41bd6bull,0x5be0cd19137e2179ull};
    unsigned char blk[256]={0}, dig[64]; size_t full=n/128*128, rem=n-full, len=rem+17<=128?128:256;
    for(;i<full;i+=128) sha512_block(st,s+i);
    memcpy(blk,s+full,rem); blk[rem]=0x80;
    for(int k=0;k<8;k++) blk[len-1-k]=(unsigned char)(((uint64_t)n*8)>>(8*k));
    blk[len-9]=(unsigned char)((uint64_t)n>>61);
    for(i=0;i<len;i+=128) sha512_block(st,blk+i);
    for(int k=0;k<64;k++) dig[k]=(unsigned char)(st[k/8]>>(56-8*(k%8)));
    push_hex(L,dig,64); return 1;
}

/* ---------- utils.crc32 (IEEE 802.3 / zlib, C thuần — test theo vector chuẩn) ---------- */
static int l_utils_crc32(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    lua_pushinteger(L,(lua_Integer)crc_more(0,s,n)); return 1;
}

/* ---------- tệp đặc biệt (R13-01, R14-05) ----------
   Đọc/ghi FIFO, socket, thiết bị ký tự (tty/pty, /dev/fd/0 khi stdin là terminal) có thể CHẶN vô hạn trong mã C —
   hook đếm lệnh không chạy -> nút Dừng/Tạm dừng vô hiệu. MỌI chỗ mở theo tên (io.*, loadfile/dofile/require, file.*,
   zip) dùng moc_safe_fopen (Lua/lmochook.c): open(O_NONBLOCK) + fstat trên CÙNG fd, chỉ nhận tệp thường, thư mục,
   /dev/null, /dev/random, /dev/urandom — không có khe giữa kiểm và mở. special_path chỉ để báo lỗi RÕ trước. */
static const char *special_path(const char *path){ return moc_special_path(path); }
static int io_null_close(lua_State *L){       /* closef của stdin thay thế (giống io_fclose của liolib) */
    luaL_Stream *p = (luaL_Stream*)luaL_checkudata(L, 1, LUA_FILEHANDLE);
    errno = 0;
    return luaL_fileresult(L, (fclose(p->f) == 0), NULL);
}
/* Bảng io ở đỉnh stack. stdin của SCRIPT = tệp /dev/null riêng (EOF ngay — như stdin của daemon/app iOS; io.read()
   -> nil, KHÔNG chặn khi app chạy dưới debugger/terminal). Không mở được /dev/null -> tệp "đã đóng" (io.read ném lỗi).
   stdin thật của tiến trình không còn tham chiếu nào trong state (debug.getregistry không mở). */
static void io_harden(lua_State *L){
    int io = lua_gettop(L);
    luaL_Stream *p = (luaL_Stream*)lua_newuserdatauv(L, sizeof(luaL_Stream), 0);
    p->closef = NULL; p->f = NULL;                 /* "đã đóng" cho tới khi mở xong: __gc an toàn mọi lúc */
    luaL_setmetatable(L, LUA_FILEHANDLE);
    p->f = fopen("/dev/null", "r");
    if(p->f) p->closef = &io_null_close;
    lua_pushvalue(L,-1); lua_setfield(L, io, "stdin");
    lua_setfield(L, LUA_REGISTRYINDEX, "_IO_input"); /* = IO_INPUT của liolib.c: đầu vào mặc định io.read/io.lines() */
    /* io.open/lines/input/output KHÔNG bọc (giữ vị trí lỗi gốc — R14-07): liolib.c tự mở qua moc_safe_fopen;
       setvbuf/seek trên luồng chuẩn của tiến trình bị liolib.c từ chối (R13-04). */
    lua_settop(L, io);
}

/* ---------- file (C thuần, POSIX stdio — test được trên Linux; trên iOS bị sandbox giới hạn) ----------
   Truy cập hệ tệp theo quyền của tiến trình/app. KHÔNG vượt sandbox iOS: chỉ thấy container của app.
   Hàm trả (nil, "lỗi") khi thất bại để script tự xử lý, không ném trừ khi sai kiểu tham số. */
/* A path with a NUL byte would hit a different file: path_ok returns NULL (yes/no questions), path_arg raises an argument error. */
static const char *path_ok(lua_State *L, int i){ size_t n; const char *p = luaL_checklstring(L,i,&n); return memchr(p,0,n) ? NULL : p; }
static const char *path_arg(lua_State *L, int i){ const char *p = path_ok(L,i); if(!p) luaL_argerror(L,i,"đường dẫn chứa byte 0"); return p; }
/* A file that is no regular one: what the C library makes of it. */
static int read_stream(lua_State *L, const char *path){
    { const char *why = special_path(path); if(why){ lua_pushnil(L); lua_pushstring(L,why); return 2; } }
    OwnBox *ob=ownbox_new(L);
    FILE *f=moc_safe_fopen(path,"rb");
    if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    if(fseek(f,0,SEEK_END)!=0){ fclose(f); lua_pushnil(L); lua_pushstring(L,"seek thất bại"); return 2; }
    long sz=ftell(f);
    if(sz<0){ fclose(f); lua_pushnil(L); lua_pushstring(L,"tell thất bại"); return 2; }
    rewind(f);
    char *buf=malloc((size_t)sz ? (size_t)sz : 1);
    if(!buf){ fclose(f); lua_pushnil(L); lua_pushstring(L,"thiếu bộ nhớ"); return 2; }
    size_t rd=fread(buf,1,(size_t)sz,f);
    int ferr=ferror(f); fclose(f);
    if(ferr){ free(buf); lua_pushnil(L); lua_pushstring(L,"đọc thất bại"); return 2; }
    ob->p=buf; ownbox_push(L,ob,rd); return 1;
}
static int l_file_read(lua_State *L){                        /* one path for the system to look up, not three */
    const char *path=path_arg(L,1); struct stat st; char few[4096]; OwnBox *ob=ownbox_new(L); int fd=open(path,O_RDONLY|O_NONBLOCK|O_CLOEXEC);
    if(fd<0){ int e=errno; const char *why = e==ENOENT ? NULL : special_path(path); lua_pushnil(L); lua_pushstring(L,why ? why : strerror(e)); return 2; }
    int bad=fstat(fd,&st);
    if(bad || !S_ISREG(st.st_mode)){ close(fd); if(bad || !S_ISDIR(st.st_mode)) return read_stream(L,path); lua_pushnil(L); lua_pushstring(L,"đọc thất bại"); return 2; }
    size_t sz=(size_t)st.st_size, rd=0; ssize_t got=0; unsigned char *buf=sz<=sizeof few ? (unsigned char*)few : malloc(sz);
    if(!buf){ close(fd); lua_pushnil(L); lua_pushstring(L,"thiếu bộ nhớ"); return 2; }
    while(rd<sz && ((got=read(fd,buf+rd,sz-rd > 1<<30 ? 1<<30 : sz-rd))>0 || (got<0 && errno==EINTR))) if(got>0) rd+=(size_t)got;
    close(fd);
    if(got<0){ if(buf!=(unsigned char*)few) free(buf); lua_pushnil(L); lua_pushstring(L,"đọc thất bại"); return 2; }
    if(buf==(unsigned char*)few){ lua_pushlstring(L,few,rd); return 1; }
    ob->p=buf; ownbox_push(L,ob,rd); return 1;
}
/* Not enough space for n bytes in place of what the file holds now? Opening it for writing empties it, so on a full disk the old content would be lost and the new one not written. */
static int no_room(const char *path, size_t n){
    struct stat st; struct statvfs v;
    if(stat(path,&st) || !S_ISREG(st.st_mode) || !st.st_size || statvfs(path,&v)) return 0;
    return (double)n > (double)v.f_bavail*(double)v.f_frsize + (double)st.st_blocks*512;
}
/* An entry that can only fill the disk: larger than the whole disk, or already longer than its archive says (`wrote` against `told`) with less than 256 MiB left.
   Everything else is written until it is done or the disk says no, as the original does it. */
static int zip_only_fills(const char *path, int fd, int64_t told, int64_t wrote){
    struct statvfs v; if(fd < 0 ? statvfs(path,&v) : fstatvfs(fd,&v)) return 0;
    if(fd < 0) return v.f_blocks && (double)told > (double)v.f_blocks*(double)v.f_frsize;
    return wrote > told && (double)v.f_bavail*(double)v.f_frsize < 256.0*1024*1024;
}
static int file_put(lua_State *L, const char *mode){
    const char *path=path_arg(L,1); size_t n; const char *data=luaL_checklstring(L,2,&n);
    { const char *why = special_path(path); if(why){ lua_pushboolean(L,0); lua_pushstring(L,why); return 2; } }
    if(mode[0]=='w' && no_room(path,n)){ lua_pushboolean(L,0); lua_pushstring(L,strerror(ENOSPC)); return 2; }
    FILE *f=moc_safe_fopen(path,mode); if(!f){ lua_pushboolean(L,0); lua_pushstring(L,strerror(errno)); return 2; }
    size_t wr=fwrite(data,1,n,f); int ok=(wr==n); int cerr=fclose(f);
    if(!ok||cerr){ lua_pushboolean(L,0); lua_pushstring(L,"ghi thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_file_write (lua_State *L){ return file_put(L,"wb"); }
static int l_file_append(lua_State *L){ return file_put(L,"ab"); }
/* gốc: 'file' | 'directory' | false (vẫn truthy khi tồn tại). */
static int l_file_exists(lua_State *L){ struct stat st;
    const char *p = path_ok(L,1); if(!p || stat(p,&st)!=0){ lua_pushboolean(L,0); return 1; }
    lua_pushstring(L, S_ISDIR(st.st_mode) ? "directory" : "file"); return 1; }
static int l_file_is_dir(lua_State *L){ struct stat st; const char *p=path_ok(L,1); lua_pushboolean(L, p && stat(p,&st)==0 && S_ISDIR(st.st_mode)); return 1; }
static int l_file_is_link(lua_State *L){ struct stat st; const char *p=path_ok(L,1); lua_pushboolean(L, p && lstat(p,&st)==0 && S_ISLNK(st.st_mode)); return 1; }
static int l_file_mode(lua_State *L){ struct stat st; const char *p=path_arg(L,1);
    if(stat(p,&st)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushinteger(L,(lua_Integer)(st.st_mode & 0777)); return 1; }   /* quyền octal 0..0777 */
static int l_file_mtime(lua_State *L){ struct stat st; const char *p=path_arg(L,1);
    if(stat(p,&st)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushinteger(L,(lua_Integer)st.st_mtime); return 1; }           /* giây Unix */
static int l_file_size (lua_State *L){ struct stat st; int bad = stat(path_arg(L,1),&st) ? errno : S_ISDIR(st.st_mode) ? EISDIR : 0;
    if(bad){ lua_pushnil(L); lua_pushstring(L,strerror(bad)); return 2; } lua_pushinteger(L,(lua_Integer)st.st_size); return 1; }
static int l_file_unlink(lua_State *L){ const char *p=path_arg(L,1);
    if(remove(p)==0){ lua_pushboolean(L,1); return 1; } lua_pushboolean(L,0); lua_pushstring(L,strerror(errno)); return 2; }
/* file.touch(đường dẫn[, giờ truy cập[, giờ sửa]]) — giây; như lfs.touch: tệp phải có sẵn. */
static int l_file_touch(lua_State *L){
    const char *p=path_arg(L,1); struct utimbuf t; lua_Number a = luaL_optnumber(L,2,(lua_Number)time(NULL)), m = luaL_optnumber(L,3,a);
    if(!(fabs(a) < 1e12 && fabs(m) < 1e12)) return luaL_error(L,"file.touch: thời gian không hợp lệ");
    t.actime = (time_t)a; t.modtime = (time_t)m;
    if(utime(p,&t)==0){ lua_pushboolean(L,1); return 1; }
    lua_pushboolean(L,0); lua_pushstring(L,strerror(errno)); return 2; }
static int mkdir_one(const char *p){
#ifdef _WIN32
    return _mkdir(p);
#else
    return mkdir(p,0777);
#endif
}
static int l_file_mkdir(lua_State *L){ /* tạo đệ quy mọi cấp */
    const char *path=path_arg(L,1); size_t n=strlen(path);
    if(n==0 || n>4096){ lua_pushnil(L); lua_pushstring(L,"đường dẫn không hợp lệ"); return 2; }
    char tmp[4097], pm[MOC_PATH_MAX]; path = moc_path_map(path,pm); n = strlen(path); if(n > 4096){ lua_pushnil(L); lua_pushstring(L,strerror(ENAMETOOLONG)); return 2; }
    memcpy(tmp,path,n+1);
    for(size_t i=1;i<n;i++){ if(tmp[i]=='/'){ tmp[i]=0;
        if(mkdir_one(tmp)!=0 && errno!=EEXIST){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; } tmp[i]='/'; } }
    if(mkdir_one(tmp)!=0){
        struct stat st; int bad = errno; if(bad == EEXIST && !stat(tmp,&st)) bad = S_ISDIR(st.st_mode) ? 0 : ENOTDIR;          /* a FILE with that name is not success */
        if(bad){ lua_pushnil(L); lua_pushstring(L,strerror(bad)); return 2; }
    }
    lua_pushboolean(L,1); return 1;
}
/* lfs.mkdir / lfs.rmdir: exactly one system call, as LuaFileSystem. */
static int lfs_done(lua_State *L, int rc){ if(!rc){ lua_pushboolean(L,1); return 1; } int e = errno; lua_pushnil(L); lua_pushstring(L,strerror(e)); lua_pushinteger(L,e); return 3; }
static int l_lfs_mkdir(lua_State *L){ return lfs_done(L, mkdir_one(path_arg(L,1))); }
static int l_lfs_rmdir(lua_State *L){ return lfs_done(L, rmdir(path_arg(L,1))); }
#define FILE_LIST_MAX_ITEMS 4000000
/* Everything below a folder in one step (Lua/moctree.c): the records, owned by a userdata on the stack. Returns errno. */
static int tree_read(lua_State *L, const char *path, int depth, const char **from, const char **end){
    char *b = NULL; size_t n = 0; OwnBox *ob = ownbox_new(L); int e = moc_fs_list(path, depth, FILE_LIST_MAX_ITEMS, &b, &n);
    ob->p = (unsigned char*)b; *from = b; *end = b + n; return e;
}
static const char *tree_next(const char **at, const char *end, MocEntry *e){       /* path below the folder, NULL = the end */
    if(*at >= end) return NULL;
    memcpy(e, *at, sizeof *e); const char *name = *at + sizeof *e; *at += MOC_ENTRY_STEP(e->length); return name;
}
/* Names collected by C alone and handed to Lua when the folder is closed again: a memory error of Lua or Stop leaves neither an open folder nor a buffer behind. */
typedef struct { char *v; size_t len, cap; int count; } NameList;
static int names_add(NameList *a, const char *s){
    size_t n = strlen(s) + 1;
    if(n > a->cap - a->len){ size_t cap = (a->len + n)*2 + 4096; char *v = realloc(a->v, cap); if(!v) return 1; a->v = v; a->cap = cap; }
    memcpy(a->v + a->len, s, n); a->len += n; a->count++; return 0;
}
static int names_push(lua_State *L, OwnBox *ob, NameList *a){                /* -> table; ob: made before the list, owns it from here on */
    ob->p = a->v; lua_createtable(L, a->count, 0);
    const char *s = a->v; for(int i=1;i<=a->count;i++){ if(!(i&0xFFFF) && stop_now()) return stop_error(L); lua_pushstring(L,s); lua_rawseti(L,-2,i); s += strlen(s) + 1; }
    free(ob->p); ob->p = NULL; return 1;
}
static int l_file_list(lua_State *L){
    const char *path=path_arg(L,1); int all = lua_toboolean(L,2); NameList a = {0}; OwnBox *ob = ownbox_new(L);
    if(all){
        struct stat st;
        if(stat(path,&st)!=0 || !S_ISDIR(st.st_mode)){ lua_pushnil(L); lua_pushstring(L,"file.list: không phải thư mục"); return 2; }
        const char *at, *end, *name; MocEntry m; int bad = tree_read(L, path, 0, &at, &end);
        if(bad){ if(stop_now()) return stop_error(L); lua_pushnil(L); lua_pushstring(L, bad == E2BIG || bad == ENOMEM ? "file.list: quá nhiều mục, quá sâu hoặc hết bộ nhớ" : "file.list: có thư mục con không đọc được"); return 2; }
        /* A folder comes after what is in it and the folder itself last, as in the original: scripts delete the items in this order. */
        size_t np = strlen(path), room = 64, depth = 0; while(np > 1 && path[np-1] == '/') np--;
        const char *sep = np == 1 && *path == '/' ? "" : "/"; lua_Integer n = 0;
        lua_pushlstring(L, path, np); const char *top = lua_tostring(L, -1); const char **open_ = (const char**)lua_newuserdatauv(L, room * sizeof *open_, 0); lua_newtable(L);
        #define OUT(x) (lua_pushfstring(L, "%s%s%s", top, sep, (x)), lua_rawseti(L, -2, ++n))
        while((name = tree_next(&at, end, &m))){
            for(size_t k; depth && (strncmp(open_[depth-1], name, k = strlen(open_[depth-1])) || name[k] != '/'); depth--) OUT(open_[depth-1]);
            if(!S_ISDIR(m.mode)){ OUT(name); continue; }
            if(depth == room){ const char **more = (const char**)lua_newuserdatauv(L, 2 * room * sizeof *more, 0); memcpy(more, open_, room * sizeof *more); open_ = more; room *= 2; lua_replace(L, -3); }
            open_[depth++] = name;
        }
        while(depth) { depth--; OUT(open_[depth]); }
        #undef OUT
        lua_pushvalue(L, -3); lua_rawseti(L, -2, ++n); return 1;
    }
    DIR *d=opendir(path); if(!d){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    struct dirent *e; int bad = 0;
    while(!bad && (e=readdir(d))) if(strcmp(e->d_name,".") && strcmp(e->d_name,"..")) bad = names_add(&a, e->d_name);
    closedir(d); if(bad){ free(a.v); return luaL_error(L,"file.list: hết bộ nhớ"); }
    return names_push(L, ob, &a);
}
/* file.find(pattern) -> the paths that exist, {} = none. As observed in the original (24 Dec 2026): `*`, `?` and `[...]` (`[!...]`, `[^...]`) within one name, also of hidden files; a backslash
   makes the next character plain in a name that has one of them; names in the order of the folder; several "/" are one, a "/" at the end asks for folders and stays. */
typedef struct { NameList a; char at[2*MOC_PATH_MAX]; int stop, full; } Finder;
static int find_magic(const char *s, size_t n){ for(size_t i = 0; i < n; i++) if(s[i] == '\\') i++; else if(strchr("*?[", s[i])) return 1; return 0; }
static void find_step(Finder *f, size_t len, const char *pat){                                    /* at[0..len]: what is found already, with its "/" */
    size_t n = strcspn(pat,"/"), more = strspn(pat+n,"/"); const char *next = pat + n + more; struct stat st;
    if(f->stop || f->full) return;
    if(!n){ f->at[len] = 0; if(len && !stat(f->at,&st) && S_ISDIR(st.st_mode)) f->full = names_add(&f->a, f->at); return; }
    if(!find_magic(pat,n)){
        if(len + n + 2 > sizeof f->at) return;
        memcpy(f->at+len,pat,n); len += n; f->at[len] = 0;
        if(more){ f->at[len++] = '/'; find_step(f,len,next); } else if(!lstat(f->at,&st)) f->full = names_add(&f->a, f->at);
        return;
    }
    char *want = (char*)malloc(n+1); f->at[len] = 0; DIR *d = want ? opendir(len ? f->at : ".") : NULL; NameList in = {0}; struct dirent *e;
    if(!want) f->full = 1;
    if(d){ memcpy(want,pat,n); want[n] = 0; while(!f->full && (e = readdir(d))) if(strcmp(e->d_name,".") && strcmp(e->d_name,"..") && !fnmatch(want,e->d_name,0)) f->full = names_add(&in, e->d_name); closedir(d); }
    free(want); const char *name = in.v;                                                          /* the folder is closed before the next one is opened */
    for(int i = 0; i < in.count && !f->full; i++, name += strlen(name)+1){
        size_t k = strlen(name); if(stop_now()){ f->stop = 1; break; }
        if(len + k + 2 > sizeof f->at) continue;
        memcpy(f->at+len,name,k+1);
        if(!more) f->full = names_add(&f->a, f->at); else { f->at[len+k] = '/'; find_step(f,len+k+1,next); }
    }
    free(in.v);
}
static int l_file_find(lua_State *L){
    const char *pat = path_arg(L,1); OwnBox *ob = ownbox_new(L); Finder *f = (Finder*)lua_newuserdatauv(L, sizeof *f, 0); memset(f,0,sizeof *f); size_t top = strspn(pat,"/");
    if(top) f->at[0] = '/';
    if(*pat) find_step(f, top ? 1 : 0, pat + top);
    if(f->stop){ free(f->a.v); return stop_error(L); }
    if(f->full){ free(f->a.v); return luaL_error(L,"file.find: hết bộ nhớ"); }
    NameList a = f->a; return names_push(L, ob, &a);
}
/* Copies one file: into a temporary name next to dst, then in one step to its place; the rights of the source. What the app may not read or write the root helper copies (Lua/mocroot.c). 0 = OK. */
static int copy_file_bytes(const char *src, const char *dst, const char **err){
    const char *why = special_path(src); if(why){ *err=why; return 1; }
    int e = moc_fs_copy(src,dst,1); if(e) *err = e == ECANCELED ? "sao chép thất bại" : strerror(e);
    return e != 0;
}
/* Ghi len byte vào path ATOMIC (temp cùng thư mục + rename). Quyền 0644. Trả 0 nếu OK. */
static int write_file_atomic(const char *path, const void *data, size_t len, const char **err){
    char pm[MOC_PATH_MAX]; path=moc_path_map(path,pm);
    char tmp[MOC_PATH_MAX]; if(moc_temp_name(tmp,sizeof tmp,path)){ *err="đường dẫn quá dài"; return 1; }
    moc_temp_sweep(path);
    int fd=moc_temp_file(tmp,0644);
    if(fd<0){ *err=strerror(errno); return 1; }
    FILE *out=fdopen(fd,"wb");
    if(!out){ *err=strerror(errno); close(fd); remove(tmp); return 1; }
    int bad = (len && data) ? (fwrite(data,1,len,out)!=len) : 0;
    int cerr=fclose(out);
    if(bad||cerr){ remove(tmp); *err="ghi tệp thất bại"; return 1; }
    if(rename(tmp,path)!=0){ *err=strerror(errno); remove(tmp); return 1; }
    return 0;
}
static int l_file_copy_bytes(lua_State *L){
    const char *src=luaL_checkstring(L,1), *dst=luaL_checkstring(L,2), *err=NULL;
    if(copy_file_bytes(src,dst,&err)){ lua_pushboolean(L,0); lua_pushstring(L,err?err:"lỗi"); return 2; }
    lua_pushboolean(L,1); return 1;
}
/* đọc toàn tệp -> bảng dòng (tách '\n', bỏ '\r' cuối dòng). Trần 128MiB.
   Buffer đọc là USERDATA do Lua quản lý: nếu cấp phát ném lỗi thì không rò (chưa mở tệp);
   giữa fopen..fclose KHÔNG có lệnh Lua nào nên FILE* không rò; dựng bảng có thể ném lỗi hết
   bộ nhớ (bị trần engine 256MiB chặn, lỗi mềm) nhưng userdata được GC thu, không rò bộ nhớ C.
   Chặn số dòng MAXLINES để tránh bảng phình bất thường. */
static int l_file_read_lines(lua_State *L){
    const char *path=luaL_checkstring(L,1);
    struct stat st;
    if(stat(path,&st)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    if(!S_ISREG(st.st_mode)){ lua_pushnil(L); lua_pushstring(L,"không phải tệp thường"); return 2; } /* loại dir/FIFO/device: tránh getc block */
    size_t sz=(size_t)(st.st_size>0?st.st_size:0);
    char *buf=(char*)lua_newuserdatauv(L, sz?sz:1, 0);  /* bộ nhớ Lua-managed (GC lo), không rò C */
    FILE *f=moc_safe_fopen(path,"rb"); if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    size_t rd=fread(buf,1,sz,f);
    int grew=(getc(f)!=EOF);        /* còn byte sau sz -> tệp đã lớn hơn lúc stat (TOCTOU) */
    int ferr=ferror(f); fclose(f);  /* không lệnh Lua giữa fopen..fclose */
    if(ferr){ lua_pushnil(L); lua_pushstring(L,"đọc thất bại"); return 2; }
    if(grew){ lua_pushnil(L); lua_pushstring(L,"tệp thay đổi khi đọc"); return 2; }
    const lua_Integer MAXLINES=5000000;
    lua_newtable(L); lua_Integer idx=0; size_t start=0;
    for(size_t i=0;i<rd;i++){
        if(buf[i]=='\n'){
            if(idx>=MAXLINES){ lua_pushnil(L); lua_pushstring(L,"quá nhiều dòng (>5e6)"); return 2; }
            size_t end=i; if(end>start && buf[end-1]=='\r') end--;
            lua_pushlstring(L,buf+start,end-start); lua_seti(L,-2,++idx); start=i+1;
        }
    }
    if(start<rd){
        if(idx>=MAXLINES){ lua_pushnil(L); lua_pushstring(L,"quá nhiều dòng (>5e6)"); return 2; }
        size_t end=rd; if(end>start && buf[end-1]=='\r') end--;
        lua_pushlstring(L,buf+start,end-start); lua_seti(L,-2,++idx);
    }
    return 1;  /* trả bảng (đỉnh stack, trên userdata) */
}

/* ---------- clipboard (UIPasteboard host hook; text UTF-8, không giữ byte \0 giữa chuỗi) ---------- */
/* __gc cho "hộp" giữ con trỏ malloc của host: đảm bảo free kể cả khi lua_pushstring ném lỗi OOM. */
static int clip_box_gc(lua_State *L){ char **p=(char**)lua_touserdata(L,1); if(p && *p){ free(*p); *p=NULL; } return 0; }
static int l_clip_get(lua_State *L){
    char **box=(char**)lua_newuserdatauv(L,sizeof(char*),0); *box=NULL;  /* hộp trước khi host cấp phát */
    /* metatable TẠO MỚI mỗi lần (tránh race registry-chưa-đủ-__gc khi OOM); gắn __gc trước khi host cấp phát */
    lua_createtable(L,0,1); lua_pushcfunction(L,clip_box_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    if(moc_host_clip_get(box) || !*box){ lua_pushnil(L); return 1; }  /* không có text -> nil (hộp *box=NULL) */
    lua_pushstring(L,*box);   /* nếu ném OOM: __gc của hộp free *box -> KHÔNG rò */
    free(*box); *box=NULL;    /* đã copy xong -> free NGAY; __gc chỉ còn là fallback lỗi */
    return 1;                 /* trả chuỗi (đỉnh); hộp userdata ở dưới, GC sau */
}
static int l_clip_set(lua_State *L){
    const char *s=luaL_checkstring(L,1);   /* checkstring: NUL kết thúc -> text thuần */
    lua_pushboolean(L, moc_host_clip_set(s)==0); return 1;
}
static int l_clip_has(lua_State *L){ lua_pushboolean(L, moc_host_clip_has()!=0); return 1; }
static int l_clip_clear(lua_State *L){ lua_pushboolean(L, moc_host_clip_clear()==0); return 1; }
static int l_clip_get_url(lua_State *L){
    char **box=(char**)lua_newuserdatauv(L,sizeof(char*),0); *box=NULL;
    lua_createtable(L,0,1); lua_pushcfunction(L,clip_box_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    if(moc_host_clip_get_url(box) || !*box){ lua_pushnil(L); return 1; }
    lua_pushstring(L,*box); free(*box); *box=NULL; return 1;
}
static int l_clip_set_url(lua_State *L){
    const char *s=luaL_checkstring(L,1);
    lua_pushboolean(L, moc_host_clip_set_url(s)==0); return 1;
}
static int l_clip_has_url(lua_State *L){ lua_pushboolean(L, moc_host_clip_has_url()!=0); return 1; }
static int l_clip_has_image(lua_State *L){ lua_pushboolean(L, moc_host_clip_has_image()!=0); return 1; }
/* clipboard.get_image/set_image định nghĩa ở phần image (cần kiểu Img/IMG_MT) */

/* pasteboard.read(uti) → chuỗi byte thô, "" khi không có; pasteboard.write(data, uti) → bool (tên gốc XXTouch) */
static int l_pb_read(lua_State *L){
    const char *uti = luaL_checkstring(L,1);
    unsigned char *out=NULL; size_t len=0;
    char **box=(char**)lua_newuserdatauv(L,sizeof(char*),0); *box=NULL;   /* hộp __gc như clip_get */
    lua_createtable(L,0,1); lua_pushcfunction(L,clip_box_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    if(moc_host_pb_get(uti,&out,&len) || !out){ lua_pushliteral(L,""); return 1; }     /* tài liệu: không đọc được theo kiểu đó -> chuỗi rỗng */
    *box=(char*)out;                                   /* giao hộp giữ để __gc free nếu pushlstring OOM */
    lua_pushlstring(L,(const char*)out,len);
    free(out); *box=NULL;
    return 1;
}
static int l_pb_write(lua_State *L){
    size_t len; const char *data = luaL_checklstring(L,1,&len);   /* data trước, uti sau (khớp gốc) */
    const char *uti = luaL_optstring(L,2,"public.utf8-plain-text");
    lua_pushboolean(L, moc_host_pb_set(uti,(const unsigned char*)data,len)==0); return 1;
}

/* ---------- device (thông tin thiết bị — API iOS công khai, không cần entitlement) ---------- */
static int dev_str(lua_State *L, const char *key){
    char out[256]; out[0]=0;
    if(moc_host_device_str(key,out,sizeof out)){ lua_pushnil(L); return 1; }
    lua_pushstring(L,out); return 1;
}
static int dev_num(lua_State *L, const char *key){
    double v=0;
    if(moc_host_device_num(key,&v)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L,v); return 1;
}
static int l_device_name(lua_State *L){ return dev_str(L,"name"); }
static int l_device_model(lua_State *L){ return dev_str(L,"model"); }
static int l_device_system_version(lua_State *L){ return dev_str(L,"system_version"); }
static int l_device_battery_state(lua_State *L){ return dev_str(L,"battery_state"); }
static int l_device_idiom(lua_State *L){ return dev_str(L,"idiom"); }
static int l_device_battery_level(lua_State *L){ return dev_num(L,"battery_level"); }
static int l_device_screen_scale(lua_State *L){ return dev_num(L,"screen_scale"); }
/* đọc công khai (host Swift cấp giá trị; chưa có host -> nil) */
static int l_device_brightness(lua_State *L){ return dev_num(L,"brightness"); }      /* 0..1, UIScreen.brightness */
static int l_device_orientation(lua_State *L){ return dev_str(L,"orientation"); }     /* portrait/landscape_* */
static int l_device_vendor_id(lua_State *L){ return dev_str(L,"vendor_id"); }         /* identifierForVendor (UUID) */
static int l_device_volume(lua_State *L){ return dev_num(L,"volume"); }               /* 0..1, AVAudioSession.outputVolume (chỉ đọc) */
/* device.ifaddrs() → mảng {name, ip} cho mỗi giao diện IPv4 (thuần C, getifaddrs; như bản gốc v[1]=name,v[2]=ip) */
static int l_device_ifaddrs(lua_State *L){
#ifndef _WIN32
    enum { MOST = 128 }; typedef struct { char name[IF_NAMESIZE], ip[INET_ADDRSTRLEN]; } Face;
    Face *v=(Face*)lua_newuserdatauv(L, MOST*sizeof *v, 0); int n=0; struct ifaddrs *ifa=NULL;      /* copied first: a memory error of Lua must not leave the system's list behind */
    if(!getifaddrs(&ifa)) for(struct ifaddrs *p=ifa; p && n<MOST; p=p->ifa_next){
        if(!p->ifa_addr || p->ifa_addr->sa_family!=AF_INET || !inet_ntop(AF_INET,&((struct sockaddr_in*)(void*)p->ifa_addr)->sin_addr,v[n].ip,sizeof v[n].ip)) continue;
        snprintf(v[n].name,sizeof v[n].name,"%s",p->ifa_name?p->ifa_name:""); n++;
    }
    if(ifa) freeifaddrs(ifa);
    lua_createtable(L,n,0);                                                 /* empty when the system answers nothing */
    for(int i=0;i<n;i++){ lua_createtable(L,2,0); lua_pushstring(L,v[i].name); lua_rawseti(L,-2,1); lua_pushstring(L,v[i].ip); lua_rawseti(L,-2,2); lua_rawseti(L,-2,i+1); }
#else
    lua_newtable(L);
#endif
    return 1;
}
/* device.is_vpn_on() -> boolean, a guess from the network interfaces: only used when iOS does not let us ask for the VPN itself (Lua/handbook/handbook.lua, iOS/VpnControl.c). iOS has utun
   interfaces of its own while no VPN runs; those carry nothing but a link-local IPv6 address. */
static int l_device_is_vpn_on(lua_State *L){
    int on = 0;
#ifndef _WIN32
    struct ifaddrs *ifa=NULL;
    if(getifaddrs(&ifa)==0 && ifa){
        for(struct ifaddrs *p=ifa; p; p=p->ifa_next){
            if(!p->ifa_addr || !p->ifa_name) continue;
            int fam = p->ifa_addr->sa_family;
            if(fam!=AF_INET && fam!=AF_INET6) continue;       /* chỉ tính giao diện có địa chỉ IP */
            if(fam==AF_INET6 && IN6_IS_ADDR_LINKLOCAL(&((struct sockaddr_in6*)(void*)p->ifa_addr)->sin6_addr)) continue;
            if(!(p->ifa_flags & IFF_UP)) continue;            /* phải đang UP */
            const char *n = p->ifa_name;
            if(strncmp(n,"utun",4)==0 || strncmp(n,"ipsec",5)==0 || strncmp(n,"ppp",3)==0 ||
               strncmp(n,"tap",3)==0 || strncmp(n,"tun",3)==0){ on = 1; break; }
        }
        freeifaddrs(ifa);
    }
#endif
    lua_pushboolean(L, on); return 1;
}
/* clear.* OWN-SCOPE: xoa du lieu CHINH app (khong he thong/app khac nhu goc). Host Swift bao ve
   license (MocLicense) + web-control (MocWebControl) + khong dung Documents. Non-iOS (weak NULL)
   -> loi gon (khong gia PASS). Tra true neu OK, (nil,err) neu loi. */
/* Gốc nhận bid của app BẤT KỲ; sandbox iOS chỉ cho thao tác CHÍNH XtouchPR. bid khác -> PLATFORM-LIMIT
   (KHÔNG âm thầm áp lên chính app rồi báo thành công). */
static int other_bid(lua_State *L, int idx, const char *api){
    if(lua_type(L,idx) != LUA_TSTRING) return 0;
    const char *bid = lua_tostring(L,idx);
    char self[512]; self[0]=0;
    if(moc_host_app_str("bundle_id", self, sizeof self) == 0 && strcmp(bid, self) == 0) return 0;
    lua_pushnil(L);
    lua_pushfstring(L, "%s: PLATFORM-LIMIT — sandbox iOS chỉ cho phép chính XtouchPR, không hỗ trợ bid '%s'", api, bid);
    return 2;
}
static int clear_own(lua_State *L, int (*fn)(char*,size_t), const char *api){
    { int e = other_bid(L, 1, api); if(e) return e; }
    if(!fn){ lua_pushnil(L); lua_pushfstring(L,"%s: chi iOS (own-scope du lieu app)",api); return 2; }
    char err[256]; err[0]=0;
    if(fn(err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:api); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_clear_cookies(lua_State *L){ return clear_own(L, moc_host_clear_cookies, "clear.cookies"); }
static int l_clear_caches(lua_State *L){ return clear_own(L, moc_host_clear_caches, "clear.caches"); }
static int l_clear_keychain(lua_State *L){ return clear_own(L, moc_host_clear_keychain, "clear.keychain"); }
/* gốc: clear.all_photos() xoá toàn bộ ảnh/video trong Photos. Bản này dùng API công khai PhotoKit:
   cần quyền Photos ĐẦY ĐỦ; iOS luôn hỏi người dùng xác nhận (không xoá im lặng như bản JB); asset bị xoá
   nằm trong "Đã xoá gần đây" 30 ngày. Gồm ảnh ẩn + mọi ảnh burst; asset không cho xoá được BỎ QUA và đếm riêng.
   Trả true, số_đã_xoá, số_bỏ_qua | nil, err. */
static int l_clear_all_photos(lua_State *L){
    { int g = perm_gate(L,"photos","clear.all_photos"); if(g) return g; }
    if(!moc_host_clear_all_photos){ lua_pushnil(L); lua_pushstring(L,"clear.all_photos: không khả dụng (chỉ iOS, cần quyền Photos)"); return 2; }
    long long n = 0, skipped = 0; char err[256]; err[0]=0;
    if(moc_host_clear_all_photos(&n,&skipped,err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"clear.all_photos: thất bại"); return 2; }
    lua_pushboolean(L,1); lua_pushinteger(L,(lua_Integer)n); lua_pushinteger(L,(lua_Integer)skipped); return 3;
}
/* hành động công khai: trả true nếu OK, nil,err nếu lỗi/không được phép */
static int dev_action(lua_State *L, const char *key, double arg){
    char *err=NULL;
    if(moc_host_device_action(key,arg,&err)){
        lua_pushnil(L);
        if(err){ lua_pushstring(L,err); free(err); } else { lua_pushstring(L,"device: lỗi/không được phép"); }
        return 2;
    }
    lua_pushboolean(L,1); return 1;
}
static int g_sound, g_torch;                                           /* script đã phát âm thanh / bật đèn: tắt khi script xong */
static int l_device_set_brightness(lua_State *L){ double v=luaL_checknumber(L,1); if(v<0)v=0; if(v>1)v=1; return dev_action(L,"set_brightness",v); }
static int l_device_flash(lua_State *L){
    { int g = perm_gate(L,"camera","device.flash"); if(g) return g; }   /* đèn pin dùng thiết bị camera */
    int on = lua_toboolean(L,1), n = dev_action(L,"flash", on?1.0:0.0); if(n == 1) g_torch = on; return n;                      /* nhớ trạng thái thật: tắt hỏng thì lúc xong script tắt lại */
}
static int l_device_vibrate(lua_State *L){ return dev_action(L,"vibrate", luaL_optnumber(L,1,0)); }
/* device.reset_idle() (gốc, không tham số) = đặt lại bộ đếm tự khóa (arg -1).
   Mở rộng: device.reset_idle(true|false) = bật/tắt giữ màn hình sáng. */
static int l_device_reset_idle(lua_State *L){
    double a = lua_isnoneornil(L,1) ? -1.0 : (lua_toboolean(L,1)?1.0:0.0);
    return dev_action(L,"reset_idle", a);
}
static int l_device_type(lua_State *L){ return dev_str(L,"type"); }                             /* loại thiết bị (idiom/dòng) */
extern int (moc_host_play_file)(const char *path, int loops, char **err) __attribute__((weak));
extern int (moc_host_stop_sound)(void) __attribute__((weak));
/* device.play_sound(đường dẫn tệp âm thanh [, số lần lặp]) (gốc) | device.play_sound(mã âm hệ thống 1000..1999). */
static int l_device_play_sound(lua_State *L){
    g_sound = 1;
    if(lua_type(L,1) == LUA_TSTRING){
        size_t n; const char *path = lua_tolstring(L,1,&n);
        if(memchr(path,0,n)) return luaL_argerror(L,1,"đường dẫn chứa byte NUL");
        lua_Integer loops = luaL_optinteger(L,2,0);
        if(loops < -1 || loops > 1000) return luaL_argerror(L,2,"số lần lặp trong -1..1000 (-1 = lặp mãi tới stop_sound)");
        if(!moc_host_play_file){ lua_pushnil(L); lua_pushstring(L,"device.play_sound: phát tệp chỉ có trên iOS (AVAudioPlayer)"); return 2; }
        char *err = NULL;
        char pm[MOC_PATH_MAX];
        if(moc_host_play_file(moc_fs_readable(path,pm), (int)loops, &err)){
            lua_pushnil(L);
            if(err){ lua_pushstring(L,err); free(err); } else lua_pushstring(L,"device.play_sound: không phát được tệp");
            return 2;
        }
        lua_pushboolean(L,1); return 1;
    }
    return dev_action(L,"play_sound", luaL_optnumber(L,1,0));
}
static int l_device_stop_sound(lua_State *L){   /* device.stop_sound() — dừng âm đang phát từ play_sound(tệp) */
    if(!moc_host_stop_sound){ lua_pushnil(L); lua_pushstring(L,"device.stop_sound: chỉ có trên iOS"); return 2; }
    moc_host_stop_sound(); lua_pushboolean(L,1); return 1;
}
static int l_device_screen_size(lua_State *L){
    double w=0,h=0;
    if(moc_host_device_screen(&w,&h)){ lua_pushnil(L); return 1; }   /* w,h từ 1 snapshot */
    lua_pushnumber(L,w); lua_pushnumber(L,h); return 2;
}

/* Lua và luồng truyền mỗi bên giữ một tham chiếu. Không đưa con trỏ Lua sang pthread. */
#include <stdatomic.h>
typedef struct NetJob {
    atomic_int refs, cancelled, finished;
    pthread_mutex_t lock;
    pthread_cond_t wake;
    int pending, interrupt;
    int64_t a,b,c;
    double d;
    void (*work)(struct NetJob *);
    void (*destroy)(struct NetJob *);
    void (*abort)(struct NetJob *);                                         /* có thể NULL: báo việc đang chạy nên dừng sớm */
} NetJob;
static int net_cancelled(NetJob *j){ return atomic_load(&j->cancelled); }
static int net_finished(NetJob *j){ return atomic_load(&j->finished); }
static void net_release(NetJob *j){
    if(atomic_fetch_sub(&j->refs,1)!=1) return;
    if(j->destroy) j->destroy(j);
    pthread_cond_destroy(&j->wake);
    pthread_mutex_destroy(&j->lock);
    free(j);
}
static void net_abort(NetJob *j){
    pthread_mutex_lock(&j->lock);
    atomic_store(&j->cancelled,1);
    if(j->abort && !net_finished(j)) j->abort(j);
    pthread_cond_signal(&j->wake);
    pthread_mutex_unlock(&j->lock);
}
static NetJob *net_check(lua_State *L,int idx){
    NetJob **p=luaL_checkudata(L,idx,"moc.net");
    if(!*p) luaL_error(L,"job đã đóng");
    return *p;
}
static int net_gc(lua_State *L){
    NetJob **p=luaL_checkudata(L,1,"moc.net");
    if(*p){ net_abort(*p); net_release(*p); *p=NULL; }
    return 0;
}
static int net_cancel(lua_State *L){ net_abort(net_check(L,1)); return 0; }
static int net_done(lua_State *L){ lua_pushboolean(L,net_finished(net_check(L,1))); return 1; }
static int net_event(NetJob *j,int64_t a,int64_t b,int64_t c,double d){
    pthread_mutex_lock(&j->lock);
    j->a=a; j->b=b; j->c=c; j->d=d; j->pending=1;
    while(j->pending && !net_cancelled(j)) pthread_cond_wait(&j->wake,&j->lock);
    int stop=j->interrupt || net_cancelled(j);
    pthread_mutex_unlock(&j->lock);
    return stop;
}
static int net_poll(lua_State *L){
    NetJob *j=net_check(L,1);
    pthread_mutex_lock(&j->lock);
    int pending=j->pending;
    int64_t a=j->a,b=j->b,c=j->c;
    double d=j->d;
    pthread_mutex_unlock(&j->lock);
    if(!pending) return 0;
    lua_pushinteger(L,a); lua_pushinteger(L,b); lua_pushinteger(L,c); lua_pushnumber(L,d);
    return 4;
}
static int net_ack(lua_State *L){
    NetJob *j=net_check(L,1);
    int interrupt=lua_toboolean(L,2);
    pthread_mutex_lock(&j->lock);
    j->pending=0; j->interrupt=interrupt;
    pthread_cond_signal(&j->wake);
    pthread_mutex_unlock(&j->lock);
    return 0;
}
static int net_wait(lua_State *L);
static NetJob *net_new(lua_State *L,size_t bytes){
    if(engine_closing(L)) luaL_error(L,"script đang kết thúc");
    NetJob **p=lua_newuserdatauv(L,sizeof *p,0);
    *p=NULL;
    if(luaL_newmetatable(L,"moc.net")){
        static const luaL_Reg methods[]={{"done",net_done},{"wait",net_wait},{"cancel",net_cancel},{"ack",net_ack},{"event",net_poll},
            {"__gc",net_gc},{"__close",net_gc},{NULL,NULL}};
        luaL_setfuncs(L,methods,0);
        lua_pushvalue(L,-1); lua_setfield(L,-2,"__index");
        lua_pushboolean(L,0); lua_setfield(L,-2,"__metatable");
    }
    lua_setmetatable(L,-2);
    NetJob *j=calloc(1,bytes);
    if(!j) luaL_error(L,"hết bộ nhớ");
    if(pthread_mutex_init(&j->lock,NULL)){ free(j); luaL_error(L,"mutex"); }
    if(pthread_cond_init(&j->wake,NULL)){ pthread_mutex_destroy(&j->lock); free(j); luaL_error(L,"cond"); }
    atomic_init(&j->refs,1); atomic_init(&j->cancelled,0); atomic_init(&j->finished,0);
    *p=j;
    return j;
}
static void *net_run(void *p){
    NetJob *j=p;
    j->work(j);
    pthread_mutex_lock(&j->lock);
    atomic_store(&j->finished,1);
    pthread_cond_broadcast(&j->wake);
    pthread_mutex_unlock(&j->lock);
    net_release(j);
    return NULL;
}
/* job:wait(ms) -> finished. Blocks this thread for a moment instead of sleeping a fixed step: most system calls answer within a millisecond. For jobs without ack/event. */
static int net_wait(lua_State *L){
    NetJob *j = net_check(L,1); lua_Number ms = luaL_checknumber(L,2); luaL_argcheck(L, ms >= 0 && ms <= 100, 2, "0..100");
    struct timespec t; clock_gettime(CLOCK_REALTIME,&t); t.tv_nsec += (long)(ms*1e6); while(t.tv_nsec >= 1000000000L){ t.tv_nsec -= 1000000000L; t.tv_sec++; }
    pthread_mutex_lock(&j->lock);
    while(!net_finished(j) && pthread_cond_timedwait(&j->wake,&j->lock,&t) == 0){}
    pthread_mutex_unlock(&j->lock);
    lua_pushboolean(L,net_finished(j)); return 1;
}
static int net_start(lua_State *L,NetJob *j,void (*work)(NetJob *)){
    pthread_t t;
    j->work=work;
    atomic_fetch_add(&j->refs,1);
    if(pthread_create(&t,NULL,net_run,j)){
        net_release(j); lua_pushnil(L); lua_pushliteral(L,"không tạo được luồng"); return 2;
    }
    pthread_detach(t);
    return 1;
}
typedef struct { char *req_headers; char *headers; char *body; char *err; } HttpBox;
static int http_box_gc(lua_State *L){
    HttpBox *b = (HttpBox*)lua_touserdata(L,1);
    if(b){ free(b->req_headers); free(b->headers); free(b->body); free(b->err);
           b->req_headers=b->headers=b->body=b->err=NULL; }
    return 0;
}
/* Bộ đệm C tăng dần (KHÔNG dùng luaL_Buffer vì trong vòng lua_next, slot buffer không ở đỉnh stack). */
#define HTTP_MAX_REQ_HEADERS (1u<<20)   /* trần tổng headers gửi đi: 1 MiB (chặn cấp phát ngoài trần Lua) */
typedef struct { char *p; size_t len, cap; } Dyn;
static int dyn_add(Dyn *d, const char *s, size_t n){
    if(d->len + n + 1 > d->cap){
        size_t nc = d->cap ? d->cap : 256;
        while(nc < d->len + n + 1){ if(nc > (size_t)1<<30){ nc = d->len+n+1; break; } nc <<= 1; }
        char *np = (char*)realloc(d->p, nc);
        if(!np) return 0;
        d->p = np; d->cap = nc;
    }
    if(n){ memcpy(d->p + d->len, s, n); d->len += n; }
    d->p[d->len] = 0;
    return 1;
}
/* Đẩy LÊN STACK bảng phản hồi từ chuỗi "Key: Value\n...". Luôn để lại 1 giá trị (bảng). */
static void push_resp_headers(lua_State *L, const char *hs){
    lua_newtable(L);
    if(!hs) return;
    const char *p = hs;
    while(*p){
        const char *nl = strchr(p,'\n');
        size_t linelen = nl ? (size_t)(nl-p) : strlen(p);
        const char *colon = memchr(p, ':', linelen);
        if(colon){
            const char *k = p; size_t klen = (size_t)(colon-p);
            const char *v = colon+1; size_t vlen = linelen - klen - 1;
            while(vlen && (*v==' '||*v=='\t')){ v++; vlen--; }          /* bỏ khoảng trắng đầu value */
            while(klen && (k[klen-1]==' '||k[klen-1]=='\t')) klen--;    /* bỏ khoảng trắng cuối key */
            if(klen){
                lua_pushlstring(L, k, klen);
                lua_pushlstring(L, v, vlen);
                lua_settable(L, -3);
            }
        }
        if(!nl) break;
        p = nl + 1;
    }
}
/* Lõi dùng chung. hdr_idx: chỉ số stack của bảng headers (0 nếu không có).
   url/body phải được NEO trên stack bởi hàm gọi (con trỏ còn hiệu lực tới hết lời gọi host). */
/* save_path != NULL → ghi thân phản hồi ra tệp (atomic), trả (true,status); ngược lại trả (body,status,headers). */
static int http_headers(lua_State *L,int hdr_idx,HttpBox *box){
    /* Dựng chuỗi headers "K: V\n" bằng bộ đệm C (an toàn trong vòng lua_next).
       Buffer được box SỞ HỮU ngay mỗi vòng (box->req_headers = d.p) để longjmp OOM của
       lua_tolstring (value số) không rò buffer đã tích luỹ. Giới hạn TỔNG để không vượt RAM. */
    if(hdr_idx && lua_istable(L, hdr_idx)){
        Dyn d = {0,0,0};
        int oom = 0, toobig = 0;
        lua_pushnil(L);
        while(lua_next(L, hdr_idx)){
            if(stop_now()) return stop_error(L);
            if(lua_type(L,-2)==LUA_TSTRING){
                size_t kl, vl;
                const char *k = lua_tolstring(L,-2,&kl);
                lua_pushvalue(L,-1);                       /* copy value để ép chuỗi không hỏng key */
                const char *v = lua_tolstring(L,-1,&vl);
                if(v && !memchr(k,'\r',kl) && !memchr(v,'\r',vl) && !memchr(k,'\n',kl) && !memchr(k,':',kl) && !memchr(v,'\n',vl)){
                    if(d.len + kl + vl + 3 > HTTP_MAX_REQ_HEADERS){ toobig = 1; }
                    else if(!dyn_add(&d,k,kl) || !dyn_add(&d,": ",2) ||
                            !dyn_add(&d,v,vl) || !dyn_add(&d,"\n",1)){ oom = 1; }
                }
                lua_pop(L,1);                              /* bản sao value */
            }
            lua_pop(L,1);                                  /* value gốc, giữ key cho lua_next */
            box->req_headers = d.p;                        /* box sở hữu ngay (an toàn với longjmp) */
            if(oom || toobig) break;
        }
        box->req_headers = d.p;
        /* Giải phóng NGAY trên nhánh lỗi (không chờ __gc) để nhiều lần gọi không tích luỹ RAM native.
           Vẫn giữ finalizer __gc phòng longjmp trước khi tới đây. */
        if(oom){ free(box->req_headers); box->req_headers=NULL;
                 lua_pushnil(L); lua_pushstring(L,"http: hết bộ nhớ khi dựng headers"); return 2; }
        if(toobig){ free(box->req_headers); box->req_headers=NULL;
                    lua_pushnil(L); lua_pushstring(L,"http: tổng headers vượt giới hạn"); return 2; }
    }

    return 0;
}
#include "FreshFile.h"
typedef int (*HttpNotify)(void *,int,const void *,int64_t,int64_t,int64_t,int64_t);
extern int (moc_host_http_job)(const char *,const char *,const char *,const void *,size_t,double,
    long *,char **,char **,size_t *,char **,void *,HttpNotify,int64_t);
typedef struct {
    NetJob base;
    HttpBox box;
    char *method,*url,*input,*path;
    size_t len,out;
    int stream,resume,report,interrupted,rc;
    int64_t chunk,start,count,total;
    long status;
    double begin,interval,next,timeout;
    FILE *file;
    FreshFile fresh;                                                        /* tải mới: ghi vào đây, xong mới thay tệp đích */
    char note[48];
    const char *failure;
} HttpJob;
static void http_destroy(NetJob *base){
    HttpJob *j=(HttpJob*)base;
    free(j->method); free(j->url); free(j->input); free(j->path);
    free(j->box.req_headers); free(j->box.headers); free(j->box.body); free(j->box.err);
}
static double http_speed(HttpJob *j){ return j->count/fmax(1e-6,run_clock()-j->begin); }
static int http_chunk(HttpJob *j){
    if(fflush(j->file)){ j->failure="http: lỗi ghi tệp"; return 1; }
    j->interrupted=net_event(&j->base,j->total,j->start,j->count,http_speed(j));
    return j->interrupted;
}
/* 0 kiểm tra dừng, 1 mở tệp sau khi xác nhận Range (a = tổng byte, b = mã HTTP), 2 ghi, 3 tiến độ. */
static int http_notify(void *ctx,int op,const void *bytes,int64_t a,int64_t b,int64_t c,int64_t d){
    HttpJob *j=ctx;
    if(net_cancelled(&j->base)) return 1;
    if(!op) return 0;
    if(j->failure || j->interrupted) return 1;
    if(op==3){
        double now=run_clock();
        if(j->report && now>=j->next){
            j->next=now+j->interval;
            return net_event(&j->base,a,b,c,(double)d);
        }
    }else if(op==1){
        if(j->file){ j->failure="http: phản hồi lặp"; return 1; }
        if(b && (b<200 || b>=300) && j->start>0){ snprintf(j->note,sizeof j->note,"http: máy chủ trả mã %d",(int)b); j->failure=j->note; return 1; }
        j->total=a;
        if(!j->resume){ if(!(j->file=fresh_open(&j->fresh,j->path))) j->failure="http: không mở được tệp đích"; return !j->file; }
        j->file=moc_safe_fopen(j->path,j->start?"r+b":"wb");
        if(!j->file || (j->start && (fseeko(j->file,0,SEEK_END) || ftello(j->file)!=j->start))){
            j->failure="http: không mở được tệp hoặc kích thước đã thay đổi"; return 1;
        }
    }else if(op==2){
        const char *p=bytes;
        while(a>0){
            if(net_cancelled(&j->base)) return 1;
            int64_t n=j->chunk-j->count%j->chunk;
            if(n>a) n=a;
            if(n>65536) n=65536;
            if(n>INT64_MAX-j->start-j->count || !j->file || fwrite(p,1,(size_t)n,j->file)!=(size_t)n){
                j->failure="http: lỗi ghi tệp"; return 1;
            }
            j->count+=n; p+=n; a-=n;
            if(j->report && j->count%j->chunk==0 && http_chunk(j)) return 1;
        }
    }
    return 0;
}
static void http_worker(NetJob *base){
    HttpJob *j=(HttpJob*)base;
    HttpBox *b=&j->box;
    struct stat st;
    j->begin=run_clock();
    if(j->resume){
        if(!stat(j->path,&st)){
            if(!S_ISREG(st.st_mode) || st.st_size<0){ j->failure="http: đích không phải tệp"; return; }
            j->start=st.st_size;
        }else if(errno!=ENOENT){ j->failure="http: không đọc được kích thước tệp"; return; }
    }
    if(net_cancelled(base)) return;
    j->rc=moc_host_http_job(j->method,j->url,b->req_headers,j->input,j->len,j->timeout,
        &j->status,&b->headers,&b->body,&j->out,&b->err,j,http_notify,j->stream?j->start:-1);
    if(!j->file) fresh_done(&j->fresh,0);
    else{
        if(!j->rc && !j->failure && !j->interrupted && j->report && j->count%j->chunk) http_chunk(j);
        if(fclose(j->file)) j->failure="http: đóng tệp thất bại";
        int keep=!j->failure && !net_cancelled(base) && (!j->rc || j->interrupted);                             /* hàm gọi lại bảo ngừng: giữ phần đã tải ở đích để lần sau tải tiếp. Bị huỷ (Dừng, hàm gọi lại lỗi): không đụng đích */
        if(fresh_done(&j->fresh,keep)) j->failure="http: không thay được tệp đích";
        if(j->interrupted) j->rc=0;
        if(j->total<0) j->total=j->start+j->count;
    }
    if(!j->rc && !j->failure && j->path && !j->stream && !net_cancelled(base)){
        const char *err=NULL;
        if(write_file_atomic(j->path,b->body,j->out,&err)) j->failure="http: không ghi được tệp";
    }
}
static int l_http_job(lua_State *L){
    lua_settop(L,10);
    const char *method=luaL_checkstring(L,1), *url=luaL_checkstring(L,2);
    size_t len=0;
    const char *body=luaL_optlstring(L,4,NULL,&len), *path=luaL_optstring(L,6,NULL);
    if(strlen(url)!=lua_rawlen(L,2) || (path && strlen(path)!=lua_rawlen(L,6))) return luaL_error(L,"http: byte NUL");
    HttpJob *j=(HttpJob*)net_new(L,sizeof *j);
    j->base.destroy=http_destroy;
    j->timeout=luaL_optnumber(L,5,10);
    j->report=!lua_isnil(L,7);
    j->interval=luaL_optnumber(L,7,0)/1000;
    j->stream=lua_toboolean(L,8);
    j->resume=j->stream && lua_toboolean(L,9);
    j->chunk=luaL_optinteger(L,10,65536);
    if(j->chunk<=0 || (j->stream && !path)){ lua_pushnil(L); lua_pushliteral(L,"http: kích thước hoặc đường dẫn không hợp lệ"); return 2; }
    j->method=strdup(method); j->url=strdup(url);
    if(path) j->path=strdup(path);
    if(body && len){ j->input=malloc(len); if(j->input) memcpy(j->input,body,len); }
    j->len=len;
    if(!j->method || !j->url || (path && !j->path) || (len && !j->input)) return luaL_error(L,"http: hết bộ nhớ");
    int n=http_headers(L,3,&j->box);
    if(n) return n;
    return net_start(L,&j->base,http_worker);
}
static int l_http_result(lua_State *L){
    NetJob *base=net_check(L,1);
    if(base->destroy!=http_destroy || !net_finished(base)) return luaL_error(L,"http: chưa có kết quả");
    HttpJob *j=(HttpJob*)base;
    if(j->rc || j->failure){
        lua_pushnil(L); lua_pushstring(L,j->failure?j->failure:j->box.err?j->box.err:"http: lỗi mạng"); return 2;
    }
    if(j->stream){
        lua_pushinteger(L,j->total); lua_pushinteger(L,j->start); lua_pushinteger(L,j->count); lua_pushnumber(L,http_speed(j)); return 4;
    }
    if(j->path) lua_pushstring(L,j->path);
    else lua_pushlstring(L,j->box.body?j->box.body:"",j->out);
    lua_pushinteger(L,j->status); push_resp_headers(L,j->box.headers);
    return 3;
}
static int http_core(lua_State *L, const char *method, const char *url,
                     const void *body, size_t bodylen, int hdr_idx, double timeout){
    if(timeout <= 0) timeout = 30.0;
    /* Tạo hộp TRƯỚC (giữ mọi con trỏ cần free, kể cả req_headers; không rò nếu OOM về sau). */
    HttpBox *box = (HttpBox*)lua_newuserdatauv(L, sizeof *box, 0);
    box->req_headers = box->headers = box->body = box->err = NULL;
    lua_createtable(L,0,1);
    lua_pushcfunction(L, http_box_gc);
    lua_setfield(L,-2,"__gc");
    lua_setmetatable(L,-2);

    int n=http_headers(L,hdr_idx,box); if(n) return n;
    long status = 0; size_t rlen = 0;
    int rc = moc_host_http(method, url,
                           (box->req_headers && box->req_headers[0]) ? box->req_headers : NULL,
                           body, bodylen, timeout,
                           &status, &box->headers, &box->body, &rlen, &box->err);
    if(rc != 0){
        lua_pushnil(L);
        if(box->err){ lua_pushstring(L, box->err); } else { lua_pushstring(L,"http: lỗi mạng"); }
        free(box->req_headers); free(box->headers); free(box->body); free(box->err);
        box->req_headers = box->headers = box->body = box->err = NULL;
        return 2;
    }
    lua_pushlstring(L, box->body ? box->body : "", rlen);   /* body */
    lua_pushinteger(L, (lua_Integer)status);                /* status */
    push_resp_headers(L, box->headers);                     /* bảng headers */
    free(box->req_headers); free(box->headers); free(box->body); free(box->err);
    box->req_headers = box->headers = box->body = box->err = NULL;
    return 3;
}
static int l_http_request(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE);
    lua_getfield(L,1,"url");                 /* giữ url trên stack suốt lời gọi (P2: không pop) */
    const char *url = lua_tostring(L,-1);
    if(!url){ lua_pushnil(L); lua_pushstring(L,"http.request: thiếu url"); return 2; }
    lua_getfield(L,1,"body");
    size_t blen=0; const char *b = NULL;
    if(lua_isstring(L,-1)) b = lua_tolstring(L,-1,&blen);
    /* b neo trên stack đến hết lời gọi */
    lua_getfield(L,1,"method");
    const char *method = lua_isstring(L,-1) ? lua_tostring(L,-1) : (b ? "POST" : "GET");
    lua_getfield(L,1,"timeout");
    double to = lua_isnumber(L,-1) ? lua_tonumber(L,-1) : 0;
    lua_getfield(L,1,"headers");
    int hdr = lua_istable(L,-1) ? lua_gettop(L) : 0;
    return http_core(L, method, url, b, blen, hdr, to);
}
typedef struct {
    NetJob base;
    MocFtp t;
    char *arg[5], *data, err[256];
    size_t len;
    int port, ms, rc, command;
} FtpJob;
static void ftp_destroy(NetJob *base){
    FtpJob *j=(FtpJob *)base;
    for(int i=0;i<5;i++) free(j->arg[i]);
    free(j->data);
}
static int ftp_cancel(void *p){ return net_cancelled((NetJob *)p); }
static int ftp_progress(void *p,int64_t total,int64_t start,int64_t count,double speed){
    return net_event((NetJob *)p,total,start,count,speed);
}
static void ftp_worker(NetJob *base){
    FtpJob *j=(FtpJob *)base;
    char **a=j->arg;
    if(j->command == 2)
        j->rc=moc_http_file(&j->t,a[0],a[1],a[2],j->ms,j->err,sizeof j->err);
    else if(j->command)
        j->rc=moc_ftp_command(&j->t,a[0],j->port,a[1],a[2],a[3],a[4],j->ms,&j->data,&j->len,j->err,sizeof j->err);
    else
        j->rc=moc_ftp_transfer(&j->t,a[0],j->port,a[1],a[2],a[3],a[4],j->ms,j->err,sizeof j->err);
}
static int l_hb_ftp_start(lua_State *L){
    int cmd=lua_isnil(L,8);
    lua_Integer port=luaL_checkinteger(L,2), ms=luaL_checkinteger(L,7), chunk=luaL_optinteger(L,11,0);
    if((cmd?!moc_ftp_command:!moc_ftp_transfer) || port<1 || port>65535 || ms<1 || ms>INT_MAX ||
       chunk<0 || chunk>64*1024*1024){
        lua_pushnil(L); lua_pushliteral(L,"ftp: tham số sai hoặc thiếu backend"); return 2;
    }
    FtpJob *j=(FtpJob *)net_new(L,sizeof *j);
    j->base.destroy=ftp_destroy;
    j->port=(int)port; j->ms=(int)ms; j->command=cmd;
    j->t.ctx=&j->base; j->t.cancel=ftp_cancel;
    j->t.upload=!cmd && lua_toboolean(L,8);
    j->t.resume=!cmd && lua_toboolean(L,9);
    j->t.chunk=(size_t)chunk;
    if(!cmd && lua_toboolean(L,10)) j->t.progress=ftp_progress;
    for(int i=0;i<5;i++){
        int k=i?i+2:1;
        if((i==1 || i==2) && lua_isnil(L,k)) continue;
        size_t n;
        const char *s=luaL_checklstring(L,k,&n);
        if(n==SIZE_MAX || memchr(s,0,n) || strpbrk(s,"\r\n")){
            lua_pushnil(L); lua_pushliteral(L,"ftp: chuỗi không hợp lệ"); return 2;
        }
        if(!(j->arg[i]=malloc(n+1))) return luaL_error(L,"ftp: thiếu bộ nhớ");
        memcpy(j->arg[i],s,n+1);
    }
    return net_start(L,&j->base,ftp_worker);
}
/* http_file(address, headers "Name: value\r\n…", path, ms for connecting, resume, events, chunk) -> job, its result by ftp_result. nil: not in this build. */
static int l_hb_http_file(lua_State *L){
    lua_Integer ms=luaL_checkinteger(L,4), chunk=luaL_optinteger(L,7,0);
    if(!moc_http_file) return 0;
    FtpJob *j=(FtpJob *)net_new(L,sizeof *j); j->base.destroy=ftp_destroy; j->command=2;
    j->ms=ms<1 ? 1 : ms>INT_MAX ? INT_MAX : (int)ms; j->t.ctx=&j->base; j->t.cancel=ftp_cancel; j->t.resume=lua_toboolean(L,5); j->t.chunk=(size_t)(chunk<1 ? 0 : chunk>64*1024*1024 ? 64*1024*1024 : chunk);
    if(lua_toboolean(L,6)) j->t.progress=ftp_progress;
    for(int i=0;i<3;i++){
        size_t n; const char *s=luaL_checklstring(L,i+1,&n);
        if(memchr(s,0,n) || (i!=1 && strpbrk(s,"\r\n"))){ lua_pushnil(L); lua_pushfstring(L,"No such file `%s`.",lua_tostring(L,1)); return 2; }
        if(!(j->arg[i]=malloc(n+1))) return luaL_error(L,"Out of memory");
        memcpy(j->arg[i],s,n+1);
    }
    return net_start(L,&j->base,ftp_worker);
}
static int l_hb_ftp_result(lua_State *L){
    NetJob *base=net_check(L,1);
    luaL_argcheck(L,base->destroy==ftp_destroy && net_finished(base),1,"ftp: chưa xong");
    FtpJob *j=(FtpJob *)base;
    if(j->rc){ lua_pushnil(L); lua_pushstring(L,*j->err?j->err:"ftp: thất bại"); return 2; }
    if(j->command == 1){ lua_pushlstring(L,j->data,j->len); return 1; }
    lua_pushinteger(L,j->t.total); lua_pushinteger(L,j->t.start);
    lua_pushinteger(L,j->t.count); lua_pushnumber(L,j->t.speed);
    return 4;
}
/* ---------- dialog: hộp thoại của iOS chạy trên luồng riêng; script chờ bằng sys.msleep nên tác vụ khác vẫn chạy ----------
   kind "alert": {title?, message, fields:[{hint,text}], buttons?:[…], timeout} -> {"button":1.., "texts":[…], "timed_out":bool}
   kind "form":  {title, timeout, items:[…], frame?} -> {"confirmed":bool, "values":{…}, "timed_out":bool}
   0 = có kết quả (*out do nơi gọi free()), khác 0 = không hiện được, đã dừng hoặc bị đóng. cancelled(ctx) != 0: đóng hộp thoại và trả về. */
typedef int (*HostCall)(const char *kind, const char *spec, char **out, void *ctx, int (*cancelled)(void *));
extern int moc_host_dialog(const char *kind, const char *spec, char **out, void *ctx, int (*cancelled)(void *)) __attribute__((weak));
/* Cùng hợp đồng: Wi-Fi, VPN, âm lượng (iOS/NetworkHost.swift) -> {"ok":bool, "error"?, …}. */
extern int moc_host_network(const char *kind, const char *spec, char **out, void *ctx, int (*cancelled)(void *)) __attribute__((weak));
typedef struct { NetJob base; HostCall call; char *kind, *spec, *out; int rc; } DlgJob;
static void dlg_destroy(NetJob *base){ DlgJob *j = (DlgJob*)base; free(j->kind); free(j->spec); free(j->out); }
static int dlg_cancelled(void *p){ return net_cancelled((NetJob*)p) || moc_host_should_stop(); }
static void dlg_worker(NetJob *base){ DlgJob *j = (DlgJob*)base; j->rc = net_cancelled(base) ? 1 : j->call(j->kind, j->spec, &j->out, base, dlg_cancelled); }
static int l_hb_dialog(lua_State *L){                                  /* (loại, spec JSON[, dùng moc_host_network]) -> job | nil, lỗi */
    size_t n; const char *kind = luaL_checkstring(L,1), *spec = luaL_checklstring(L,2,&n); HostCall call = lua_toboolean(L,3) ? moc_host_network : moc_host_dialog;
    if(!call){ lua_pushnil(L); lua_pushfstring(L,"%s: chỉ có trên iOS", kind); return 2; }
    if(n > 8u*1024u*1024u || memchr(spec,0,n)){ lua_pushnil(L); lua_pushfstring(L,"%s: nội dung quá lớn hoặc chứa byte NUL", kind); return 2; }
    DlgJob *j = (DlgJob*)net_new(L, sizeof *j); j->base.destroy = dlg_destroy; j->call = call;
    if(!(j->kind = strdup(kind)) || !(j->spec = strdup(spec))) return luaL_error(L,"hộp thoại: hết bộ nhớ");
    return net_start(L, &j->base, dlg_worker);
}
static int l_hb_dialog_result(lua_State *L){
    NetJob *base = net_check(L,1); luaL_argcheck(L, base->destroy == dlg_destroy && net_finished(base), 1, "hộp thoại: chưa xong");
    DlgJob *j = (DlgJob*)base;
    if(j->rc || !j->out){ lua_pushnil(L); lua_pushliteral(L,"hộp thoại: không hiển thị được hoặc đã bị đóng"); return 2; }
    lua_pushstring(L, j->out); return 1;
}

/* ---------- app (Bundle.main / UIApplication — API công khai) ---------- */
static int app_str(lua_State *L, const char *key){
    char out[512]; out[0]=0;
    if(moc_host_app_str(key,out,sizeof out)){ lua_pushnil(L); return 1; }
    lua_pushstring(L,out); return 1;
}
static int l_app_bundle_id(lua_State *L){ return app_str(L,"bundle_id"); }
static int l_app_version(lua_State *L){ return app_str(L,"version"); }
static int l_app_build(lua_State *L){ return app_str(L,"build"); }
static int l_app_name(lua_State *L){ return app_str(L,"name"); }
static int l_app_bundle_path(lua_State *L){ int e=other_bid(L,1,"app.bundle_path"); return e?e:app_str(L,"bundle_path"); }  /* self, công khai */
static int l_app_data_path(lua_State *L){ int e=other_bid(L,1,"app.data_path"); return e?e:app_str(L,"data_path"); }        /* self Documents, công khai */
static int l_app_bid(lua_State *L){ return app_str(L,"bundle_id"); }            /* alias bundle_id */
static int l_app_localized_name(lua_State *L){ int e=other_bid(L,1,"app.localized_name"); return e?e:app_str(L,"localized_name"); } /* tên hiển thị đã bản địa hoá */
/* phiên bản/ngôn ngữ dùng chung ở sys.* (host trả qua app/device) */
static int l_sys_language(lua_State *L){ return app_str(L,"language"); }        /* mã ngôn ngữ ưu tiên */
static int l_sys_version_app(lua_State *L){ return app_str(L,"version"); }      /* phiên bản app (sys.version/xtversion) */
static int l_sys_osversion(lua_State *L){ return dev_str(L,"system_version"); } /* phiên bản iOS */
static int app_num(lua_State *L, const char *key){
    double v=0;
    if(moc_host_app_num(key,&v)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L,v); return 1;
}
static int l_app_used_memory(lua_State *L){ int e=other_bid(L,1,"app.used_memory"); return e?e:app_num(L,"used_memory"); }   /* byte RSS tiến trình (task_info) */
static int l_app_is_front(lua_State *L){                                        /* app đang foreground? */
    double v=0;
    if(moc_host_app_num("is_front",&v)){ lua_pushnil(L); return 1; }
    lua_pushboolean(L, v!=0); return 1;
}
/* URL phải là chuỗi KHÔNG chứa byte NUL (giao diện C/Swift kết thúc bằng NUL — tránh cắt cụt). */
static const char *check_url(lua_State *L, int idx){
    size_t n; const char *s = luaL_checklstring(L,idx,&n);
    if(memchr(s,0,n)) luaL_argerror(L, idx, "URL chứa byte NUL");
    return s;
}
static int l_app_open_url(lua_State *L){
    const char *url = check_url(L,1);
    lua_pushboolean(L, moc_host_app_open(url)==0);
    return 1;
}
static int l_app_can_open(lua_State *L){
    const char *url = check_url(L,1);
    lua_pushboolean(L, moc_host_app_can_open(url)==0);
    return 1;
}

/* ---------- image (RGBA8888 trong bộ nhớ; decode từ tệp qua host hook) ---------- */
static void drop_pixels(Img *im){
    if(im->rgba && !gSpare && !gClosing && im->w == gWholeW && im->h == gWholeH && im->accounted == (size_t)im->w*(size_t)im->h*4u){ gSpare = im->rgba; gSpareW = im->w; gSpareH = im->h; }
    else free(im->rgba);
    im->rgba = NULL;
}
static int img_gc(lua_State *L){
    Img *im = (Img*)luaL_checkudata(L,1,IMG_MT);
    drop_pixels(im);
    if(im->accounted){ g_img_native_bytes -= im->accounted; im->accounted=0; im->dark_fg=0; }  /* give the budget back */
    return 0;
}
/* Empty image userdata on top of the stack. EVERY image goes through here: polls Stop (a screen-sized operation takes tens of ms, the count hook is too sparse) and refuses while closing:
   Lua never calls __gc for objects created then, so the pixels would leak. */
static Img *img_new(lua_State *L){
    if(engine_closing(L)) luaL_error(L,"image: script đang kết thúc, không tạo ảnh mới");
    if(stop_now()) stop_error(L);
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0); memset(im,0,sizeof *im);
    luaL_setmetatable(L, IMG_MT);
    return im;
}
/* Tạo + đẩy userdata ảnh (metatable IMG_MT), cấp phát rgba = w*h*4 và GHI NGÂN SÁCH.
   Trả con trỏ rgba, hoặc NULL nếu hết bộ nhớ/vượt ngân sách (ud vẫn ở đỉnh, rgba=NULL). */
static unsigned char* img_create(lua_State *L, int w, int h){
    Img *im = img_new(L); im->w = w; im->h = h;
    size_t n = (size_t)w * (size_t)h * 4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){
        /* Bộ nhớ ảnh native không gây áp lực GC Lua → thu gom ảnh không còn tham chiếu rồi kiểm lại. */
        lua_gc(L, LUA_GCCOLLECT, 0);
        if(g_img_native_bytes + n > IMG_RUN_BUDGET) return NULL;   /* vẫn vượt ngân sách tổng */
    }
    im->rgba = (unsigned char*)malloc(n ? n : 1);
    if(im->rgba){ im->accounted = n; g_img_native_bytes += n; moc_native_grew(L,n); }
    return im->rgba;
}
/* Kiểm w,h hợp lệ và tổng byte trong trần. Trả 0 nếu OK, !=0 nếu không (đã đẩy nil,err). */
static int img_check_dims(lua_State *L, lua_Integer w, lua_Integer h){
    if(w<=0 || h<=0){ lua_pushnil(L); lua_pushstring(L,"image: kích thước phải > 0"); return 1; }
    if((double)w * (double)h * 4.0 > (double)IMG_MAX_BYTES){
        lua_pushnil(L); lua_pushstring(L,"image: ảnh vượt giới hạn 64 MiB"); return 1;
    }
    return 0;
}
/* left, top, right, bottom at i..i+3 -> inside w x h, in order. fold: a negative number counts as positive (img:crop), otherwise as 0 (screen.image); both as observed on the original. */
static void img_region(lua_State *L, int i, int w, int h, int fold, double kx, double ky, int v[4]){
    for(int k=0;k<4;k++){
        int top=(k&1?h:w)-1; double z=lua_isnoneornil(L,i+k)?(k>1?top:0):scaled((double)luaL_checkinteger(L,i+k),k&1?ky:kx);
        if(z<0 && fold) z=-z;
        v[k]=z>top?top:z<-1?-1:(int)z;
    }
    for(int k=0;k<2;k++){
        if(v[k]>v[k+2]){ int z=v[k]; v[k]=v[k+2]; v[k+2]=z; }
        if(v[k]<0) v[k]=0;
        if(v[k+2]<0) v[k+2]=(k?h:w)-1;                                       /* both before the first pixel: the whole side, as observed */
    }
}
static int l_screen_image(lua_State *L){                                    /* screen.image([left, top, right, bottom]); 0,0,0,0 = everything */
    static const char *const side[] = {"left","top","right","bottom"};
    int all=1; for(int k=1;k<=4;k++) if(!lua_isnoneornil(L,k)){ if(!lua_isnumber(L,k)) return arg_fail(L,k,side[k-1],"screen.image","opt.integer"); double at=lua_tonumber(L,k); if(at!=floor(at)) return luaL_error(L,"bad argument #%d(%s) to %s (opt.integer expected, got float)",k,side[k-1],called_as(L,"screen.image")); if(at!=0) all=0; }
    if(all) lua_settop(L,0);
    int v[4], ready=0; double W=0, H=0;
    if(!all && !gKeep && !logical_size(&W,&H) && W>=1 && H>=1){ img_region(L,1,(int)W,(int)H,0,gScaleX,gScaleY,v); ready=area_frame(v[0],v[1],v[2],v[3]) && gFW==(int)W && gFH==(int)H; }
    if(!ready){
        if(!ensure_frame()) return luaL_error(L,"screen.image: chụp màn hình chưa khả dụng (cần quyền)");
        img_region(L,1,gFW,gFH,0,gScaleX,gScaleY,v);
    }
    int w=v[2]-v[0]+1, h=v[3]-v[1]+1;
    if(img_check_dims(L,w,h)) return 2;
    if(all && !gKeep){                                                       /* nobody else needs this frame: the image takes it over */
        Img *im=img_new(L); size_t n=(size_t)gFW*(size_t)gFH*4u;
        if(g_img_native_bytes+n>IMG_RUN_BUDGET) lua_gc(L,LUA_GCCOLLECT,0);
        if(g_img_native_bytes+n>IMG_RUN_BUDGET) return luaL_error(L,"screen.image: hết bộ nhớ hoặc vượt ngân sách ảnh");
        if(!gFrame) return luaL_error(L,"screen.image: khung đã thay đổi");
        im->w=gWholeW=gFW; im->h=gWholeH=gFH; im->rgba=gFrame; im->accounted=n; im->opaque=1; g_img_native_bytes+=n; moc_native_grew(L,n); gFrame=NULL; free_frame(); return 1;
    }
    unsigned char *dst=img_create(L,w,h);
    if(!dst) return luaL_error(L,"screen.image: hết bộ nhớ hoặc vượt ngân sách ảnh");
    if(!gFrame || v[2]>=gFW || v[3]>=gFH) return luaL_error(L,"screen.image: khung đã thay đổi");
    size_t row=(size_t)w*4;
    for(int y=0;y<h;y++) memcpy(dst+(size_t)y*row,gFrame+((size_t)(v[1]+y)*(size_t)gFW+(size_t)v[0])*4,row);
    check_img(L,-1)->opaque=1; return 1;
}
static int l_image_new(lua_State *L){
    lua_Integer w=0, h=0; for(int k=1;k<=2;k++){
        double v=arg_number(L,k,k==1?"width":"height","image.new","number"); if(!(v>=1)) return luaL_error(L,"bad argument #%d(%s) to %s (integer >= 1 expected, got %d)",k,k==1?"width":"height",called_as(L,"image.new"),scaled(v,1));
        *(k==1?&w:&h)=scaled(v,1);
    }
    if(lua_type(L,3)!=LUA_TSTRING){                /* gốc: image.new(w,h) = canvas trong suốt */
        if(img_check_dims(L,w,h)) return 2;
        unsigned char *b = img_create(L,(int)w,(int)h);
        if(!b){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
        memset(b, 0, (size_t)w * (size_t)h * 4u);
        return 1;
    }
    size_t dn; const char *data = luaL_checklstring(L,3,&dn);
    if(img_check_dims(L,w,h)) return 2;
    size_t n = (size_t)w * (size_t)h * 4u;
    if(dn != n){ lua_pushnil(L); lua_pushstring(L,"image: độ dài dữ liệu RGBA không khớp w*h*4"); return 2; }
    unsigned char *buf = img_create(L,(int)w,(int)h);
    if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    memcpy(buf, data, n);
    return 1;
}
static int l_image_load_file(lua_State *L){
    const char *path = luaL_checkstring(L,1);
    /* Tạo userdata (rgba=NULL) TRƯỚC khi decode: nếu lua op sau raise OOM thì __gc vẫn
       có chủ để free buffer host (P2a). */
    Img *im = img_new(L);                                                  /* created first so __gc owns the host buffer on later errors */
    /* Nếu ngân sách còn lại chưa đủ cho 1 ảnh tối đa, thu gom ảnh không còn tham chiếu rồi tính lại
       (RAM native không gây áp lực GC Lua → nếu không ép, ảnh đã bỏ vẫn chiếm ngân sách). */
    size_t remaining = IMG_RUN_BUDGET - g_img_native_bytes;        /* g_img luôn <= budget */
    if(remaining < IMG_MAX_BYTES){
        lua_gc(L, LUA_GCCOLLECT, 0);
        remaining = IMG_RUN_BUDGET - g_img_native_bytes;
    }
    if(remaining == 0){ lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    /* Truyền MIN(trần 1 ảnh, ngân sách còn lại) để host chặn TRƯỚC khi vẽ (P1/P1c). >0 nên host không coi là "không giới hạn". */
    size_t limit = remaining < IMG_MAX_BYTES ? remaining : IMG_MAX_BYTES;
    int w=0, h=0; unsigned char *rgba = NULL;
    char pm[MOC_PATH_MAX];
    if(moc_host_decode(moc_fs_readable(path,pm),limit,&w,&h,&rgba) || !rgba){
        int there=access(path,F_OK)==0; lua_pushnil(L); lua_pushstring(L,there?"image.load_file: invalid image file.":"image.load_file: no such file or directory."); return 2;
    }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: kích thước ảnh không hợp lệ"); return 2; }
    size_t n = (size_t)w * (size_t)h * 4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){                    /* chốt chặn (lẽ ra limit đã bảo đảm) */
        free(rgba); lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2;
    }
    im->w = w; im->h = h; im->rgba = rgba; im->accounted = n; g_img_native_bytes += n; moc_native_grew(L,n);
    return 1;   /* userdata ở đỉnh */
}
static int l_image_load_data(lua_State *L){   /* image.load_data(bytes) → ảnh (giải mã PNG/JPEG từ bộ nhớ) */
    size_t len; const unsigned char *data = (const unsigned char*)luaL_checklstring(L,1,&len);
    if(len==0){ lua_pushnil(L); lua_pushstring(L,"image.load_data: invalid image data."); return 2; }
    Img *im = img_new(L);                                                  /* created first so __gc owns the host buffer on later errors */
    size_t remaining = IMG_RUN_BUDGET - g_img_native_bytes;
    if(remaining < IMG_MAX_BYTES){ lua_gc(L, LUA_GCCOLLECT, 0); remaining = IMG_RUN_BUDGET - g_img_native_bytes; }
    if(remaining == 0){ lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    size_t limit = remaining < IMG_MAX_BYTES ? remaining : IMG_MAX_BYTES;
    int w=0, h=0; unsigned char *rgba = NULL;
    if(moc_host_decode_data(data,len,limit,&w,&h,&rgba) || !rgba){
        if(rgba) free(rgba);   /* phòng host trả lỗi NHƯNG vẫn cấp buffer -> không rò (review chéo 2026-12-21) */
        lua_pushnil(L); lua_pushstring(L,"image.load_data: invalid image data."); return 2;
    }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: kích thước ảnh không hợp lệ"); return 2; }
    if((double)w * (double)h * 4.0 > (double)IMG_MAX_BYTES){   /* chặn overflow size_t + ép cap 64 MiB/ảnh kể cả khi host bỏ qua limit */
        free(rgba); lua_pushnil(L); lua_pushstring(L,"image: ảnh vượt giới hạn 64 MiB"); return 2;
    }
    size_t n = (size_t)w * (size_t)h * 4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    im->w = w; im->h = h; im->rgba = rgba; im->accounted = n; g_img_native_bytes += n; moc_native_grew(L,n); px_unmultiply(rgba,w,h);
    return 1;
}
extern int (moc_host_render_styled)(const char*,double,unsigned,const char*,int,unsigned,int,int*,int*,unsigned char**) __attribute__((weak));
static lua_Integer text_field(lua_State *L,const char *key,lua_Integer def){   /* an integer of the options at 2 */
    lua_getfield(L,2,key); if(!lua_isnil(L,-1) && lua_type(L,-1)!=LUA_TNUMBER) return luaL_argerror(L,2,lua_pushfstring(L,"field `%s` type error, integer expected",key));
    lua_Integer v=luaL_optinteger(L,-1,def); lua_pop(L,1); return v;
}
static int l_image_new_text(lua_State *L){
    const char *txt=luaL_checkstring(L,1),*font=NULL;
    int alpha=255,bg=0,opacity=0,named=0;
    double size;
    lua_Integer rgb;
    if(lua_istable(L,2)){                                                    /* observed 2026-12-27: with a table everything not named is 0 except the opacity of the text: black letters on nothing, whatever the handbook says */
        lua_getfield(L,2,"size"); if(!lua_isnil(L,-1) && lua_type(L,-1)!=LUA_TNUMBER) return luaL_argerror(L,2,"field `size` type error, number expected"); size=luaL_optnumber(L,-1,20); lua_pop(L,1);
        lua_getfield(L,2,"font"); named=!lua_isnil(L,-1); if(named && lua_type(L,-1)!=LUA_TSTRING) return luaL_argerror(L,2,"field `font` type error, string expected"); font=named?lua_tostring(L,-1):"Arial";
        rgb=text_field(L,"color",0) & 0xffffff; alpha=(int)(text_field(L,"alpha",255) & 255);
        bg=(int)(text_field(L,"back_color",0) & 0xffffff); opacity=(int)(text_field(L,"back_alpha",0) & 255);
        if(size<0) size=12;                                                  /* observed: a negative size is the default one of the system, 0 an empty image */
    } else if(lua_type(L,2)!=LUA_TNUMBER){ font="Arial"; size=20; rgb=0xffffff; opacity=255;     /* no table: white on black */
    } else { size=luaL_optnumber(L,2,17); rgb=luaL_optinteger(L,3,0); }
    if(size==0 || !*txt){ Img *none=img_new(L); none->rgba=(unsigned char*)calloc(1,4); return none->rgba?1:luaL_error(L,"image: hết bộ nhớ"); }
    if(!(size>0 && size<=1024)){ lua_pushnil(L); lua_pushstring(L,"image.new_text_image: size phải trong (0,1024]"); return 2; }
    if(rgb < 0 || rgb > 0xFFFFFF){ lua_pushnil(L); lua_pushstring(L,"image.new_text_image: rgb phải 0..0xFFFFFF"); return 2; }
    Img *im = img_new(L);                                                  /* created first so __gc owns the host buffer on later errors */
    int w=0,h=0; unsigned char *rgba=NULL;
    int rc=moc_host_render_styled
        ? moc_host_render_styled(txt,size,(unsigned)rgb,font,alpha,bg,opacity,&w,&h,&rgba)
        : moc_host_render_text(txt,size,(unsigned)rgb,&w,&h,&rgba);
    if(rc || !rgba){
        free(rgba); if(named && (im->rgba=(unsigned char*)calloc(1,4))!=NULL) return 1;      /* unknown font: an empty image, as in the original */
        lua_pushnil(L); lua_pushstring(L,"image.new_text_image: vẽ chữ thất bại"); return 2;
    }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image.new_text_image: kích thước không hợp lệ"); return 2; }
    size_t n=(size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n; moc_native_grew(L,n); px_unmultiply(rgba,w,h);
    return 1;
}
static void px_multiply_part(void *what, size_t part){
    PxWork *k=(PxWork*)what; size_t at, n; px_part(k,part,&at,&n); const unsigned char *p=k->src+4*at; unsigned char *m=k->dst+4*at;
    while(n){ int plain=n>=16?px_plain(p):-1; if(plain>=0){ if(plain) memcpy(m,p,64); else memset(m,0,64); p+=64; m+=64; n-=16; continue; }
        for(int i=n<16?(int)n:16;i--;n--,p+=4,m+=4){ unsigned a=p[3]; if(a==0 || a==255){ uint32_t v=0; if(a) memcpy(&v,p,4); memcpy(m,&v,4); continue; } for(int c=0;c<3;c++) m[c]=(unsigned char)((p[c]*a+127)/255); m[3]=(unsigned char)a; } }
}
/* Điểm ảnh cho host: mọi bộ mã hoá và bộ nhớ tạm của iOS nhận màu ĐÃ nhân alpha. *tmp: bản tạm phải free (NULL = dùng thẳng ảnh). */
static const unsigned char *img_multiplied(lua_State *L, Img *im, unsigned char **tmp){
    const unsigned char *px=im->rgba; size_t n=(size_t)im->w*(size_t)im->h*4u; *tmp=NULL;
    if(im->opaque || (im->opaque=px_all_opaque(px,n/4))) return px;
    unsigned char *m=(unsigned char*)malloc(n); if(!m) luaL_error(L,"image: hết bộ nhớ");
    PxWork k={px,m,n/4}; moc_parallel((k.n+65535)>>16,&k,px_multiply_part);
    return *tmp=m;
}
/* Source for interpolation: colour of transparent pixels must not bleed into edges. A slot on the stack owns the temporary copy; *made = 1 means the result needs px_unmultiply. */
static const unsigned char *img_blend(lua_State *L, Img *im, int *made){
    OwnBox *ob = ownbox_new(L); unsigned char *tmp; const unsigned char *px = img_multiplied(L, im, &tmp); ob->p = tmp; *made = tmp != NULL; return px;
}
static Img* img_live(lua_State *L, int idx);
static int l_img_png(lua_State *L){   /* img:png() → chuỗi byte PNG, hoặc nil,err */
    Img *im = img_live(L,1);
    unsigned char *out = NULL, *tmp; size_t outlen = 0; char *err = NULL; OwnBox *own = ownbox_new(L), *why = ownbox_new(L);       /* giữ bộ đệm host: Lua hết bộ nhớ lúc chép vẫn trả lại */
    const unsigned char *px = img_multiplied(L, im, &tmp); int rc = moc_host_encode_png(im->w, im->h, px, &out, &outlen, &err); free(tmp); own->p = out; why->p = err;
    if(rc || !out){ lua_pushnil(L); lua_pushstring(L, err ? err : "image: mã hoá PNG thất bại"); return 2; }
    lua_pushlstring(L, (const char*)out, outlen);
    free(out); own->p = NULL;
    return 1;
}
/* clipboard.get_image() → ảnh (IMG_MT) hoặc nil (externs khai báo ở đầu tệp) */
static int l_clip_get_image(lua_State *L){
    Img *im = img_new(L);                                                  /* created first so __gc owns the host buffer on later errors */
    int w=0,h=0; unsigned char *rgba=NULL; size_t left=IMG_RUN_BUDGET-g_img_native_bytes;
    if(left < IMG_MAX_BYTES){ lua_gc(L,LUA_GCCOLLECT,0); left=IMG_RUN_BUDGET-g_img_native_bytes; }                      /* ảnh đã bỏ chưa được thu */
    int rc=moc_host_clip_get_image(&w,&h,&rgba,left);
    if(rc==2){ lua_pushnil(L); lua_pushstring(L,"clipboard.get_image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    if(rc || !rgba){ lua_pushnil(L); return 1; }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); return 1; }
    size_t n=(size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"clipboard.get_image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n; moc_native_grew(L,n); px_unmultiply(rgba,w,h);
    return 1;
}
static int l_clip_set_image(lua_State *L){   /* clipboard.set_image(img) → bool */
    Img *im = check_img(L,1);
    if(!im->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    unsigned char *tmp; const unsigned char *px=img_multiplied(L,im,&tmp); int ok=moc_host_clip_set_image(im->w, im->h, px)==0; free(tmp);
    lua_pushboolean(L, ok); return 1;
}
static Img *img_sized(lua_State *L){ Img *im=img_raw(L,1); if(!im->rgba) luaL_argerror(L,1,"the image has been destroyed"); return im; }      /* for functions that do not look at the pixels */
static int l_img_size(lua_State *L){
    Img *im = img_sized(L);
    lua_pushinteger(L, im->w); lua_pushinteger(L, im->h); return 2;
}
static int l_img_width(lua_State *L){ lua_pushinteger(L, img_sized(L)->w); return 1; }
static int l_img_height(lua_State *L){ lua_pushinteger(L, img_sized(L)->h); return 1; }
static int l_image_is(lua_State *L){   /* image.is(v) -> v có phải đối tượng ảnh? */
    int yes=0;
    if(lua_getmetatable(L,1)){ luaL_getmetatable(L,IMG_MT); yes = lua_rawequal(L,-1,-2); lua_pop(L,2); }
    lua_pushboolean(L,yes); return 1;
}
static int l_img_pixel(lua_State *L){   /* 1-based (x,y) → r,g,b,a (0..255) hoặc nil nếu ngoài biên */
    Img *im = check_img(L,1);
    lua_Integer x = luaL_checkinteger(L,2), y = luaL_checkinteger(L,3);
    if(!im->rgba || x<1 || y<1 || x>im->w || y>im->h){ lua_pushnil(L); return 1; }
    const unsigned char *p = im->rgba + (((size_t)(y-1)*im->w) + (x-1))*4;
    lua_pushinteger(L,p[0]); lua_pushinteger(L,p[1]); lua_pushinteger(L,p[2]); lua_pushinteger(L,p[3]);
    return 4;
}
static int l_img_crop(lua_State *L){
    Img *im = check_img(L,1);
    if(!im->rgba) return luaL_argerror(L,1,"the image has been destroyed");
    if(!im->w || !im->h){ lua_pushnil(L); lua_pushstring(L,"image: vùng cắt ngoài biên"); return 2; }
    int v[4]; img_region(L,2,im->w,im->h,1,1,1,v); lua_Integer x=v[0], y=v[1], r=v[2], b=v[3];
    int cw=r-x+1,ch=b-y+1;
    unsigned char *buf = img_create(L,(int)cw,(int)ch);
    if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    if(!im->rgba || r>=im->w || b>=im->h) return luaL_error(L,"ảnh đã thay đổi");
    for(lua_Integer r=0;r<ch;r++){
        if(!(r%64) && stop_now()) return stop_error(L);
        const unsigned char *src = im->rgba + (((size_t)(y+r))*im->w+x)*4;
        memcpy(buf + (size_t)r*cw*4, src, (size_t)cw*4);
    }
    check_img(L,-1)->dark_fg=im->dark_fg; check_img(L,-1)->opaque=im->opaque;
    return 1;
}
static int img_compare_core(lua_State *L, int ia, int ib, int itol){
    Img *a = check_img(L,ia), *b = check_img(L,ib);
    if(!a->rgba || !b->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    if(a->w!=b->w || a->h!=b->h){ lua_pushnil(L); lua_pushstring(L,"image: kích thước khác nhau"); return 2; }
    lua_Integer tol = luaL_optinteger(L,itol,0); if(tol<0) tol=0;
    size_t n = (size_t)a->w * (size_t)a->h, match = 0;
    for(size_t i=0;i<n;i++){
        const unsigned char *pa = a->rgba + i*4, *pb = b->rgba + i*4;
        int ok = 1;
        for(int c=0;c<4;c++){ int d=(int)pa[c]-(int)pb[c]; if(d<0)d=-d; if(d>tol){ ok=0; break; } }
        if(ok) match++;
    }
    lua_pushnumber(L, n ? (double)match/(double)n : 1.0);   /* tỉ lệ khớp 0..1 */
    return 1;
}
static int l_img_compare(lua_State *L){ return img_compare_core(L,1,2,3); }   /* method a:compare(b[,tol]) */
static int l_image_compare(lua_State *L){ return img_compare_core(L,1,2,3); } /* image.compare(a,b[,tol]) */
static int clamp_byte(lua_Integer v);  /* định nghĩa ở phần color bên dưới */
static int l_img_set_pixel(lua_State *L){ /* set_pixel(x,y,r,g,b[,a=255]) → true/nil,err; 1-based */
    Img *im = check_img(L,1);
    lua_Integer x = luaL_checkinteger(L,2), y = luaL_checkinteger(L,3);
    if(!im->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    if(x<1 || y<1 || x>im->w || y>im->h){ lua_pushnil(L); lua_pushstring(L,"image: toạ độ ngoài biên"); return 2; }
    unsigned char v[4]; for(int c=0;c<4;c++) v[c]=(unsigned char)clamp_byte(c<3?luaL_checkinteger(L,4+c):luaL_optinteger(L,7,255));               /* đủ đối số hợp lệ mới ghi */
    memcpy(im->rgba + (((size_t)(y-1)*im->w) + (x-1))*4, v, 4); if(v[3]!=255) im->opaque=0;
    lua_pushboolean(L,1); return 1;
}
static int l_img_copy(lua_State *L){ /* copy() → ảnh mới sao chép toàn bộ pixel; turns that are still open stay so in both */
    Img *im = img_sized(L); const int q=im->turned, flip=q&1, w=flip?im->h:im->w, h=flip?im->w:im->h;
    unsigned char *buf = img_create(L,w,h);                                  /* an empty picture has a copy too, as observed */
    if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    if(!im->rgba || im->turned!=q || (flip?im->h:im->w)!=w || (flip?im->w:im->h)!=h) return luaL_error(L,"ảnh đã thay đổi");
    memcpy(buf, im->rgba, (size_t)w*(size_t)h*4u); Img *to = img_raw(L,-1); to->w=im->w; to->h=im->h; to->turned=q;
    to->dark_fg=im->dark_fg; to->opaque=im->opaque;
    return 1;
}
/* merge: ghép (alpha-blend) ảnh `top` lên `base` tại (x,y) 1-based, SỬA base tại chỗ,
   trả về base. Vùng của top vượt biên base bị cắt bỏ. */
static int img_merge_core(lua_State *L, int ibase, int itop, int ix, int iy, int alpha, CfRule *skip, size_t nskip){
    Img *base = check_img(L,ibase), *top = check_img(L,itop);
    if(!base->rgba || !top->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    lua_Integer ox = luaL_optinteger(L,ix,1), oy = luaL_optinteger(L,iy,1);
    /* Rời hẳn khung -> không làm gì; kiểm TRƯỚC mọi phép cộng/trừ toạ độ (không tràn số có dấu) và trước bản sao. */
    if(ox > (lua_Integer)base->w || oy > (lua_Integer)base->h ||
       ox < 1 - (lua_Integer)top->w || oy < 1 - (lua_Integer)top->h){ lua_settop(L, ibase); return 1; }
    const unsigned char *src = top->rgba;                                    /* an image drawn on itself reads what was just written, as in the original */
    unsigned scan=0;
    for(int ty=0; ty<top->h; ty++){
        if(!(ty%256) && stop_now()){ return stop_error(L); }
        lua_Integer by = oy - 1 + ty;
        if(by < 0 || by >= base->h) continue;
        for(int tx=0; tx<top->w; tx++){
            if(!(scan++&4095) && stop_now()){ return stop_error(L); }
            lua_Integer bx = ox - 1 + tx;
            if(bx < 0 || bx >= base->w) continue;
            const unsigned char *s = src + (((size_t)ty*top->w)+tx)*4;
            unsigned char *d = base->rgba + (((size_t)by*base->w)+bx)*4;
            unsigned a=(s[3]*alpha+127)/255;
            if(!a) continue;
            unsigned char rgb[3];
            memcpy(rgb,s,3);
            size_t i=0;
            while(i<nskip && !cf_hit(skip+i,rgb)) i++;
            if(i<nskip) continue;
            unsigned A=a*255+d[3]*(255-a);
            for(int k=0;k<3;k++){
                unsigned num=rgb[k]*a*255+d[k]*d[3]*(255-a); d[k]=(unsigned char)((num+(s[3]==255?0:A/2))/A);      /* opaque pixels: cut off, not rounded (observed on the original) */
            }
            d[3]=(A+127)/255;
        }
    }
    lua_settop(L, ibase); return 1;   /* trả base */
}
static int l_img_merge(lua_State *L){ return img_merge_core(L,1,2,3,4,255,NULL,0); }    /* base:merge(top[,x,y]) */
static int l_image_merge(lua_State *L){ return img_merge_core(L,1,2,3,4,255,NULL,0); }  /* image.merge(base,top[,x,y]) */

/* ---- Phương thức object ảnh theo bản gốc XXTouch (toạ độ 0-based như screen.*) ----
   Bằng chứng call-site gốc (1ferver/lua): img:png_data(), canvas:replace_color(0x00000000, 0xFFFFFFFF),
   canvas:draw_image(img, {left=, top=}), img:destroy(), img:resize_copy(w,h), rect:binaryzation({{màu,lệch},...}).
   Màu: <= 0xFFFFFF = RGB (alpha 255 khi ghi, bỏ qua alpha khi so); > 0xFFFFFF = 0xAARRGGBB (có alpha). */
static Img* img_live(lua_State *L, int idx){
    Img *im = check_img(L, idx);
    if(!im->rgba) luaL_argerror(L, idx, "the image has been destroyed");
    return im;
}
static int l_img_get_color(lua_State *L){            /* img:get_color(x, y) -> 0xRRGGBB, alpha; 0, 0 outside */
    Img *im = img_sized(L);
    lua_Integer x=luaL_checkinteger(L,2), y=luaL_checkinteger(L,3);
    if(x<0) x=x==LUA_MININTEGER?LUA_MAXINTEGER:-x;                           /* as observed: -1 is the second column, beyond the other side is black */
    if(y<0) y=y==LUA_MININTEGER?LUA_MAXINTEGER:-y;
    if(x<0||y<0||x>=im->w||y>=im->h){ lua_pushinteger(L,0); lua_pushinteger(L,0); return 2; }
    /* Documented: when alpha is not 255 the script divides r, g, b by alpha/255, i.e. the returned colour is premultiplied. img:pixel (extension) returns the straight colour. */
    int w=im->w; if(im->turned){ lua_Integer X=x, Y=y; int W=im->w, H=im->h; if(im->turned==2){ x=W-1-X; y=H-1-Y; } else { w=H; if(im->turned==1){ x=Y; y=W-1-X; } else { x=H-1-Y; y=X; } } }      /* where that pixel is before the turn */
    const unsigned char *p = im->rgba + (((size_t)y*(size_t)w)+(size_t)x)*4; unsigned char c[3]; img_shown(p,c);
    lua_pushinteger(L,(lua_Integer)((c[0]<<16)|(c[1]<<8)|c[2])); lua_pushinteger(L,p[3]); return 2;
}
/* c + alpha so that get_color returns them again (the image holds straight colour). */
static void img_store(unsigned char *p, uint32_t c, int alpha){
    for(int k=0;k<3;k++){ int v=(int)(c>>(16-8*k))&255; if(alpha>0 && alpha<255){ v=(v*255+alpha/2)/alpha; if(v>255) v=255; } p[k]=(unsigned char)v; } p[3]=(unsigned char)alpha;
}
static int l_img_set_color(lua_State *L){            /* img:set_color(x, y, colour[, alpha = 255]) -> img; the top byte of the colour is ignored, nothing happens outside */
    Img *im = img_live(L,1);
    lua_Integer x=luaL_checkinteger(L,2), y=luaL_checkinteger(L,3), c=luaL_checkinteger(L,4), a=luaL_optinteger(L,5,255)&255;
    if(x<0) x=x==LUA_MININTEGER?LUA_MAXINTEGER:-x;
    if(y<0) y=y==LUA_MININTEGER?LUA_MAXINTEGER:-y;
    if(x>=0 && y>=0 && x<im->w && y<im->h){ img_store(im->rgba + (((size_t)y*im->w)+(size_t)x)*4,(uint32_t)c,(int)a); if(a!=255) im->opaque=0; }
    lua_settop(L,1); return 1;
}
/* img:replace_color(from, to[, degree = 100]) -> img. As observed: below 100 every pixel at least that similar; at 100 the whole 0xAARRGGBB value has to be equal, so an opaque
   pixel needs 0xff...... and a transparent one 0x00000000. `to` is a full value too: 0x00ff00 has alpha 0. */
static int l_img_replace_color(lua_State *L){
    Img *im = img_live(L,1); int ok[2]; lua_Integer from=lua_tointegerx(L,2,ok), to=lua_tointegerx(L,3,ok+1), d;
    if(lua_type(L,2)==LUA_TNUMBER && !ok[0]) return luaL_argerror(L,-1,"number has no integer representation");
    if(lua_type(L,2)!=LUA_TNUMBER) return luaL_argerror(L,2,"field `from` color type error, integer expected");
    if(lua_type(L,3)!=LUA_TNUMBER) return luaL_argerror(L,3,"field `to` color offset type error, integer expected");
    if(!ok[1]) return luaL_argerror(L,-1,"number has no integer representation");
    if(!lua_isnoneornil(L,4) && lua_type(L,4)!=LUA_TNUMBER) return luaL_argerror(L,4,"field `color_sim` type error, integer expected");
    if(lua_type(L,4)==LUA_TNUMBER){ int whole; lua_tointegerx(L,4,&whole); if(!whole) return luaL_argerror(L,-1,"number has no integer representation"); }
    int alg=0; if(!lua_isnoneornil(L,5)){ int whole; luaL_checknumber(L,5); lua_Integer v=lua_tointegerx(L,5,&whole); if(!whole) return luaL_argerror(L,5,"number has no integer representation"); alg=v==1||v==2?(int)v:0; }      /* the colour similarity algorithm, as csim_algorithm */
    d=scaled(luaL_optnumber(L,4,100),1); if(stop_now()) return stop_error(L);
    unsigned char v[4]; img_store(v,(uint32_t)to,(int)((uint32_t)to>>24)); if(v[3]!=255) im->opaque=0;
    CfRule r; memset(&r,0,sizeof r); int same=d<0 || d>99; if(same) cf_offset(&r,(uint32_t)from,0); else cf_degree(&r,(uint32_t)from,(int)d,alg,0);
    int alpha=(int)((uint32_t)from>>24); size_t n = (size_t)im->w*(size_t)im->h;
    uint32_t before=0, now; int known=0, hit=0; memcpy(&now,v,4);              /* neighbours are mostly equal: one test for a run of them */
    for(uint32_t *p=(uint32_t*)(void*)im->rgba;n--;p++){ if(!known || *p!=before){ unsigned char c[4], q[3]; memcpy(c,p,4); before=*p; known=1; hit=0; if(!same || c[3]==alpha){ img_shown(c,q); hit=cf_hit(&r,q); } } if(hit) *p=now; }
    lua_settop(L,1); return 1;
}
static int l_img_draw_image(lua_State *L){           /* img:draw_image(ảnh[, {left=,top=}] | [, left, top]) -> img (alpha-blend) */
    check_img(L,1); check_img(L,2); img_live(L,1); img_live(L,2);
    lua_Integer left = 0, top = 0;
    if(lua_istable(L,3)){
        lua_getfield(L,3,"left"); left = luaL_optinteger(L,-1,0); lua_pop(L,1);
        lua_getfield(L,3,"top");  top  = luaL_optinteger(L,-1,0); lua_pop(L,1);
    } else { left = luaL_optinteger(L,3,0); top = luaL_optinteger(L,4,0); }
    if(left < -0x7FFFFFFF || left > 0x7FFFFFFF || top < -0x7FFFFFFF || top > 0x7FFFFFFF) return luaL_error(L,"image:draw_image: toạ độ quá lớn");
    if(lua_istable(L,3)){ if(left<0) left=0; if(top<0) top=0; }              /* observed: negative positions are 0 */
    int alpha=255; if(lua_istable(L,3)){ lua_getfield(L,3,"alpha"); alpha=(int)luaL_optinteger(L,-1,255)&255; lua_pop(L,1); }
    CfRule skip[256]; size_t n=0;
    if(lua_istable(L,3)){
        lua_getfield(L,3,"background");
        if(lua_istable(L,-1)){
            size_t all=lua_rawlen(L,-1); if(all>256) return luaL_error(L,"draw_image: quá nhiều màu nền");
            for(size_t i=0;i<all;i++){
                lua_rawgeti(L,-1,(lua_Integer)i+1);
                if(lua_istable(L,-1)) cf_offset(skip+n++,(uint32_t)color_at(L,-1,1,0),(uint32_t)color_at(L,-1,2,0));
                lua_pop(L,1);
            }
        }
    }
    lua_settop(L,2);
    lua_pushinteger(L,left+1); lua_pushinteger(L,top+1);
    return img_merge_core(L,1,2,3,4,alpha,skip,n);
}
/* Đang ở trong __gc do bộ thu gom gọi (kể cả qua coroutine tạo trong đó)? Nó có thể chạy ngay giữa một hàm C đang giữ con trỏ điểm ảnh: cấp phát kích hoạt
   thu gom. lua_gc từ chối mọi lệnh trong lúc ấy (lapi.c: GCSTPGC/GCSTPCLS). */
static int in_finalizer(lua_State *L){ return lua_gc(L,LUA_GCCOUNT,0) < 0; }
static int l_img_destroy(lua_State *L){              /* img:destroy() — giải phóng ngay */
    Img *im = img_raw(L,1); if(im->rgba && in_finalizer(L)) return 0;    /* để chính ảnh tự trả bộ nhớ ở lượt thu gom sau */
    drop_pixels(im);
    if(im->accounted){ g_img_native_bytes -= im->accounted; im->accounted=0; im->dark_fg=0; }
    im->w = im->h = im->turned = 0;
    return 0;
}
/* Xoay tại chỗ: dir 1 = trái 90°, 2 = phải 90°, 3 = 180°. Trả img. */
static int img_turn(lua_State *L, int dir){
    Img *im = img_raw(L,1); if(!im->rgba) return luaL_argerror(L,1,"the image has been destroyed");
    if(in_finalizer(L)) return luaL_error(L,"image: không xoay ảnh trong __gc");
    if(stop_now()) return stop_error(L);
    im->turned=(im->turned+(dir==1?3:dir==2?1:2))&3; if(dir!=3){ int w=im->w; im->w=im->h; im->h=w; }      /* 1 left, 2 right, 3 half a turn; the pixels follow in img_settle */
    lua_settop(L,1); return 1;
}
static int l_img_turn_left(lua_State *L){ return img_turn(L,1); }
static int l_img_turn_right(lua_State *L){ return img_turn(L,2); }
static int l_img_turn_upondown(lua_State *L){ return img_turn(L,3); }
/* One side of "RRGGBB-OOOOOO": up to eight hex digits, blanks around them ignored; anything else counts as 0xffffffff there (white as the colour, every pixel as the offset). `0x` is ours. */
static uint32_t bin_hex(const char *s, const char *stop){
    while(s<stop && isspace((unsigned char)*s)) s++;
    while(stop>s && isspace((unsigned char)stop[-1])) stop--;
    if(s<stop && *s=='+') s++;
    if(stop-s>2 && s[0]=='0' && (s[1]=='x' || s[1]=='X')) s+=2;
    if(s==stop || stop-s>8) return 0xffffffffu;
    uint32_t v=0; for(;s<stop;s++){ int c=(unsigned char)*s; if(!isxdigit(c)) return 0xffffffffu; v=v<<4|(uint32_t)(c<='9'?c-'0':(c|32)-'a'+10); } return v;
}
/* t[k] when it is a number (no text), else `none`; *is tells which. */
static uint32_t bin_field(lua_State *L,int t,int k,uint32_t none,int *is){
    int kind=lua_rawgeti(L,t,k), whole=1; lua_Integer v=lua_tointegerx(L,-1,&whole); lua_pop(L,1); *is=kind==LUA_TNUMBER;
    if(*is && !whole) luaL_error(L,"bad argument #-1 to 'imagem_binaryzation' (number has no integer representation)");
    return *is?(uint32_t)v:none;
}
static int color_true(lua_State *L,int i,const char *key){ if(!lua_istable(L,i)) return 0; int v=lua_getfield(L,i,key)==LUA_TBOOLEAN && lua_toboolean(L,-1); lua_pop(L,1); return v; }      /* only `true` itself */
static int l_hb_img_binary(lua_State *L);
/* img:binaryzation(rules) -> img. rules: { {colour, offset or degree}, ..., white_background =, csim_mode =, csim_algorithm = } or "RRGGBB-OOOOOO,...". As in the original: a number is a
   brightness threshold, nothing at all means the best one (cv_binaryzation), and what is not a rule is skipped. */
static int l_img_binaryzation(lua_State *L){
    img_live(L,1); lua_settop(L,2);
    if(lua_type(L,2)==LUA_TNUMBER || lua_isnil(L,2)) return l_hb_img_binary(L);
    int white=color_true(L,2,"white_background"),sim=color_true(L,2,"csim_mode"),alg=sim?color_alg(L,2):0; size_t n=0; CfRule *r;
    if(lua_istable(L,2)){
        size_t len=lua_rawlen(L,2); if(len>100000) return luaL_error(L,"image:binaryzation: bảng màu quá lớn"); r=(CfRule*)lua_newuserdatauv(L,(len+1)*sizeof *r,0); memset(r,0,(len+1)*sizeof *r);
        for(size_t i=1;i<=len;i++){
            if(lua_rawgeti(L,2,(lua_Integer)i)==LUA_TTABLE){
                int is, t=lua_gettop(L); uint32_t c=bin_field(L,t,1,0,&is); if(!is){ lua_pop(L,1); continue; }      /* no colour: skipped; no offset or degree: 0 */
                int is2; uint32_t w=bin_field(L,t,2,0,&is2); lua_Integer o=sim?(int32_t)w:(lua_Integer)w;
                if(sim) cf_degree(r+n++,c,o<0?0:o>101?101:(int)o,alg,0); else cf_offset(r+n++,c,(uint32_t)o);
            }
            lua_pop(L,1);
        }
    } else {
        if(lua_type(L,2) != LUA_TSTRING) return luaL_typeerror(L,2,"table or string");
        size_t sl, cap=1; const char *p = lua_tolstring(L,2,&sl), *stop = p+sl; for(size_t i=0;i<sl;i++) cap+=p[i]=='-' || p[i]==',' || p[i]=='|' || (unsigned char)p[i]<=' ';
        r=(CfRule*)lua_newuserdatauv(L,cap*sizeof *r,0); memset(r,0,cap*sizeof *r);
        while(p<stop){                                                       /* pieces between , and | that are two texts around one "-" */
            const char *e=p, *mid=NULL; int bars=0; while(e<stop && *e!=',' && *e!='|'){ if(*e=='-'){ mid=e; bars++; } e++; }
            if(bars==1) cf_offset(r+n++,bin_hex(p,mid)&0xffffff,bin_hex(mid+1,e));
            p=e<stop?e+1:e;
        }
    }
    Img *im=img_live(L,1); im->dark_fg=white; im->opaque=1;
    int np=im->w*im->h; unsigned char *d=im->rgba; unsigned char four[16][16];                 /* four pixels for every pattern of four hits */
    for(int i=0;i<16;i++) for(int k=0;k<4;k++){ memset(four[i]+4*k,(i>>k&1)!=white?255:0,3); four[i][4*k+3]=255; }
    int i=0, plain=n>0; for(size_t k=0;k<n;k++) if(r[k].kind!=CF_OFFSET || r[k].inv) plain=0;
    if(plain){                                                               /* only colours with offsets: four pixels at a time, straight to black or white */
        CfWords yes, no; for(int k=0;k<4;k++){ yes[k]=white?0xff000000u:0xffffffffu; no[k]=yes[k]^0xffffffu; }
        for(;i+4<=np;i+=4,d+=16){
            if(!(i&65535) && stop_now()) return stop_error(L);
            CfBytes v; CfWords hit={0,0,0,0}; memcpy(&v,d,16);
            for(size_t k=0;k<n;k++){ CfBytes lo, span; memcpy(&lo,r[k].lo4,16); memcpy(&span,r[k].span4,16); hit|=(CfWords)((CfWords)((v-lo)<=span)==0xffffffffu); }
            v=(CfBytes)((yes&hit)|(no&~hit)); memcpy(d,&v,16);
        }
    }
    for(;i<np;i+=16,d+=64){
        if(!(i&65535) && stop_now()) return stop_error(L);
        int c=np-i<16?np-i:16; unsigned hit=0;
        for(size_t k=0;k<n;k++){
            CfBytes lo, span; memcpy(&lo,r[k].lo4,16); memcpy(&span,r[k].span4,16);
            unsigned m=cf_box16(d,c,lo,span,r+k)&~hit; if(r[k].kind!=CF_OFFSET){ uint32_t was=0, px; int known=0, ok=0; for(unsigned z=m;z;z&=z-1){ int b=__builtin_ctz(z); memcpy(&px,d+4*b,4); if(!known || px!=was){ ok=cf_hit(r+k,d+4*b); was=px; known=1; } if(!ok) m&=~(1u<<b); } }
            hit|=m;
        }
        if(c==16) for(int k=0;k<4;k++) memcpy(d+16*k,four[hit>>4*k&15],16); else for(int k=0;k<c;k++) memcpy(d+4*k,four[hit>>k&1],4);
    }
    lua_settop(L,1); return 1;
}
Img *moc_img_live(lua_State *L, int idx){ return img_live(L, idx); }
unsigned char *moc_img_blank(lua_State *L, int w, int h){ if(w && h) return moc_img_create(L,w,h); return img_create(L,w,h); }
unsigned char *moc_img_create(lua_State *L, int w, int h){ if(img_check_dims(L,w,h)){ lua_error(L); return NULL; } return img_create(L,w,h); }
void moc_img_unmultiply(unsigned char *rgba, int w, int h){ px_unmultiply(rgba,w,h); }
const unsigned char *moc_img_multiplied(lua_State *L, Img *im){ int made; return img_blend(L,im,&made); }
int moc_img_stop(void){ return stop_now(); }
int moc_img_stop_error(lua_State *L){ return stop_error(L); }
static int img_tostring(lua_State *L){ Img *im=img_raw(L,1); if(im->rgba) lua_pushfstring(L,"image: %p",(void*)im); else lua_pushliteral(L,"image: destroyed"); return 1; }
/* ---- matrix_dict (từ điển chữ ma trận điểm) + img:dm_find_str / img:dm_ocr — dùng bởi module `dm` (dm.lua gốc).
   Lõi C thuần: iOS/MatrixDict.c (WEAK — harness không link thì matrix_dict.new báo lỗi gọn). Toạ độ 0-based như screen.*.
   Ảnh nhị phân giữ cực tính của điểm chữ, ảnh thường dùng chữ tối. Ngữ nghĩa độ giống: MatrixDict.h. */
#define MDICT_MT "matrix_dict_object"
#define MDBUF_MT "moc.md_buf"
typedef struct { md_dict *d; } MDictUD;
typedef struct { void *p; } MDBuf;                 /* bộ đệm malloc do GC giải phóng (không rò khi lỗi Lua giữa chừng) */
static int mdbuf_gc(lua_State *L){ MDBuf *b = (MDBuf*)luaL_checkudata(L,1,MDBUF_MT); free(b->p); b->p = NULL; return 0; }
static MDBuf *mdbuf_push(lua_State *L){
    MDBuf *b = (MDBuf*)lua_newuserdatauv(L, sizeof(MDBuf), 0); b->p = NULL; luaL_setmetatable(L, MDBUF_MT); return b;
}
static md_dict *check_mdict(lua_State *L, int idx){
    MDictUD *u = (MDictUD*)luaL_checkudata(L, idx, MDICT_MT);
    if(!u->d) luaL_error(L, "matrix_dict: từ điển đã giải phóng");
    return u->d;
}
static MDictUD *mdict_push(lua_State *L){
    if(!md_dict_new) { luaL_error(L, "matrix_dict: bản dựng không có lõi MatrixDict"); return NULL; }
    MDictUD *u = (MDictUD*)lua_newuserdatauv(L, sizeof(MDictUD), 0);
    u->d = NULL; luaL_setmetatable(L, MDICT_MT);
    u->d = md_dict_new();
    if(!u->d) luaL_error(L, "matrix_dict: hết bộ nhớ");
    return u;
}
static int mdict_gc(lua_State *L){
    MDictUD *u = (MDictUD*)luaL_checkudata(L,1,MDICT_MT);
    if(u->d && md_dict_free) md_dict_free(u->d);
    u->d = NULL; return 0;
}
static int mdict_tostring(lua_State *L){
    MDictUD *u = (MDictUD*)luaL_checkudata(L,1,MDICT_MT);
    lua_pushfstring(L, "userdata: %p", (void*)u); return 1;                                    /* the original has no text of its own for it */
}
static int l_mdict_new(lua_State *L){ md_dict *like=luaL_testudata(L,1,MDICT_MT)?((MDictUD*)lua_touserdata(L,1))->d:NULL; MDictUD *u=mdict_push(L); if(like) md_dict_like(u->d,like); return 1; }      /* (d): only for d:copy() */
/* Adds every line of a text; as in the original a line that is no glyph is passed over and one that is there already does not count. -> number of new glyphs, -2: no memory / limit (err). */
static int mdict_add_text(md_dict *d, const char *s, size_t n, char *err, size_t cap){
    int added = 0; const char *nul = memchr(s,0,n); if(nul) n = (size_t)(nul - s);
    for(size_t a = 0; a <= n;){
        const char *nl = memchr(s + a, '\n', n - a); size_t z = nl ? (size_t)(nl - s) : n, b = z; while(a < b && strchr(" \t\r", s[a])) a++; while(b > a && strchr(" \t\r", s[b-1])) b--;
        if(b > a){ int r = md_dict_add_line(d, s + a, b - a, err, cap); if(r == -2) return -2; if(r == 1) added += !md_dict_drop_repeated(d); }
        a = z + 1;
    }
    return added;
}
/* matrix_dict.load_string(text) -> dict | nil, reason (memory, limit) */
static int l_mdict_load_string(lua_State *L){
    size_t n; const char *s = luaL_checklstring(L,1,&n); MDictUD *u = mdict_push(L); char err[200] = "";
    if(mdict_add_text(u->d, s, n, err, sizeof err) < 0){ lua_pushnil(L); lua_pushfstring(L, "matrix_dict.load_string: %s", err[0] ? err : "hết bộ nhớ"); return 2; }
    return 1;
}
/* dict:add_with_string(text) -> number of new glyphs; 0: with the reason when a line was wrong */
static int l_mdict_add(lua_State *L){
    md_dict *d = check_mdict(L,1); size_t n; const char *s = luaL_checklstring(L,2,&n); char err[200] = "";
    int r = mdict_add_text(d, s, n, err, sizeof err); lua_pushinteger(L, r > 0 ? r : 0); if(r > 0 || !err[0]) return 1;
    lua_pushstring(L, err); return 2;
}
static int l_mdict_remove(lua_State *L){ md_dict *d = check_mdict(L,1); size_t n; const char *s = luaL_checklstring(L,2,&n); lua_pushboolean(L, md_dict_remove(d, s, n)); return 1; }
static int l_mdict_count(lua_State *L){ lua_pushinteger(L, md_dict_count(check_mdict(L,1))); return 1; }
/* dict:line(i) (1-based) -> dòng chuẩn hoá "BITS$chữ$trái.phải.điểm$cao.rộng" | nil */
static int l_mdict_line(lua_State *L){
    md_dict *d = check_mdict(L,1); lua_Integer i = luaL_checkinteger(L,2);
    if(i < 1 || i > md_dict_count(d)){ lua_pushnil(L); return 1; }
    int k = md_dict_nth(d, (int)i - 1); if(k < 0) return luaL_error(L, "matrix_dict: hết bộ nhớ");
    size_t need = md_dict_line(d, k, NULL, 0);
    luaL_Buffer b; char *p = luaL_buffinitsize(L, &b, need + 1);
    md_dict_line(d, k, p, need + 1);
    luaL_pushresultsize(&b, need); return 1;
}
/* dict:word(i) (1-based) -> chữ, rộng, cao | nil */
static int l_mdict_word(lua_State *L){
    md_dict *d = check_mdict(L,1); lua_Integer i = luaL_checkinteger(L,2);
    size_t wl = 0; int w = 0, h = 0;
    const char *s = (i >= 1 && i <= md_dict_count(d)) ? md_dict_glyph(d, md_dict_nth(d, (int)i - 1), &wl, &w, &h) : NULL;
    if(!s){ lua_pushnil(L); return 1; }
    lua_pushlstring(L, s, wl); lua_pushinteger(L, w); lua_pushinteger(L, h); return 3;
}
static int md_cancel_cb(void *ctx){ (void)ctx; return g_ctl_req || stop_now(); }
enum { FG_STEP = 1 << 17 };
typedef struct { const unsigned char *p; unsigned char *fg; size_t n; int dark; } FgWork;
static inline void fg_light(const unsigned char *restrict p, unsigned char *restrict fg, size_t n){ MOC_EACH(i, n, uint32_t v; memcpy(&v, p + 4*i, 4); fg[i] = (v & 0xffffff) == 0xffffff; ); }
static inline void fg_dark(const unsigned char *restrict p, unsigned char *restrict fg, size_t n){ MOC_EACH(i, n, uint32_t v; memcpy(&v, p + 4*i, 4); fg[i] = (v & 255) + (v >> 8 & 255) + (v >> 16 & 255) < 384; ); }
static void fg_part(void *what, size_t part){
    const FgWork *k = (const FgWork*)what; size_t from = part * FG_STEP, n = k->n - from < FG_STEP ? k->n - from : FG_STEP; (k->dark ? fg_dark : fg_light)(k->p + 4*from, k->fg + from, n);
}
/* ảnh (stack idx) -> mặt nạ điểm chữ (W*H byte) trong bộ đệm GC (đặt ở đỉnh stack); pw, ph nhận cỡ ảnh lúc chép.
   Cấp userdata (có thể chạy GC -> finalizer Lua -> img:destroy) XONG mới lấy lại ảnh bằng img_live; từ đó tới hết
   vòng chép không gọi API Lua nào. Sau hàm này chỉ dùng mặt nạ (bản sao), không dùng lại con trỏ ảnh. */
static unsigned char *img_fg_mask(lua_State *L, int idx, int *pw, int *ph){
    MDBuf *b = mdbuf_push(L);
    Img *im = img_live(L, idx);
    size_t n = (size_t)im->w * (size_t)im->h;
    b->p = malloc(n ? n : 1);
    if(!b->p) { luaL_error(L, "dm: hết bộ nhớ"); return NULL; }
    unsigned char *fg = (unsigned char*)b->p;
    FgWork k = { im->rgba, fg, n, im->dark_fg }; moc_parallel((n + FG_STEP - 1) / FG_STEP, &k, fg_part);
    *pw = im->w; *ph = im->h;
    return fg;
}
static int md_sim_arg(lua_State *L, int idx){
    lua_Number s = luaL_checknumber(L, idx);
    if(s != s) return luaL_error(L, "dm: độ giống không hợp lệ");
    if(s < 0) s = 0;
    if(s > 100) s = 100;
    return (int)s;
}
/* bảng ô kết quả. dict ở stack didx, lấy lại MỖI ô (các lệnh đẩy có thể chạy GC/finalizer); bx thuộc MDBuf trên stack. */
static void md_push_boxes(lua_State *L, int didx, const md_box *bx, int n){
    lua_createtable(L, n, 0);
    for(int i = 0; i < n; i++){
        lua_createtable(L, 0, 7);
        lua_pushinteger(L, bx[i].x); lua_setfield(L, -2, "x");
        lua_pushinteger(L, bx[i].y); lua_setfield(L, -2, "y");
        lua_pushinteger(L, bx[i].w); lua_setfield(L, -2, "w");
        lua_pushinteger(L, bx[i].h); lua_setfield(L, -2, "h");
        lua_pushinteger(L, bx[i].sim); lua_setfield(L, -2, "sim");
        lua_pushinteger(L, bx[i].line + 1); lua_setfield(L, -2, "line");
        /* Lấy con trỏ chữ NGAY trước lua_pushlstring (hàm này chép rồi mới luaC_checkGC). Kể cả khi một cấp phát
           khác chen giữa và chạy finalizer: từ điển được giữ trên ngăn xếp (didx), metatable khoá, không có phương
           thức xoá/thay mẫu, chữ của mỗi mẫu là vùng nhớ riêng không đổi — con trỏ vẫn hợp lệ (R26/Codex R25-01). */
        size_t wl = 0; const char *w = md_dict_glyph(check_mdict(L, didx), bx[i].glyph, &wl, NULL, NULL);
        lua_pushlstring(L, w ? w : "", wl); lua_setfield(L, -2, "word");
        lua_rawseti(L, -2, i + 1);
    }
}
/* img:dm_find_str(dict, {sim = 0..100, find = {"chữ", ...} | "chữ"}) | img:dm_find_str(dict, sim, "chữ" | {...})
   -> x, y, boxes (0-based; không thấy: -1, -1, {}). Thử các chữ THEO THỨ TỰ danh sách, trả chữ đầu tiên tìm thấy.
   Mỗi chữ phải là CHUỖI Lua thật (số KHÔNG tự đổi), không rỗng, <= MD_MAX_WORD byte; danh sách <= MD_FIND_MAX_WORDS.
   R25-01 — hai pha: (1) đọc tuỳ chọn + chép các chữ vào bảng thô (getfield/len/geti có thể chạy metamethod Lua);
   (2) xong hết mới lấy con trỏ ảnh/từ điển. Metatable từ điển có __metatable -> Lua không lấy được __gc để giải phóng
   sớm; dù vậy con trỏ từ điển vẫn được lấy lại sau mỗi lệnh có thể chạy finalizer. */
#define MD_FIND_MAX_WORDS 65536
static void md_word_arg(lua_State *L, int idx, lua_Integer k){
    if(lua_type(L, idx) != LUA_TSTRING){
        if(k) luaL_error(L, "img:dm_find_str: phần tử %d phải là chuỗi (nhận %s)", (int)k, luaL_typename(L, idx));
        else  luaL_error(L, "img:dm_find_str: chữ cần tìm phải là chuỗi hoặc danh sách chuỗi (nhận %s)", luaL_typename(L, idx));
    }
    size_t wl; lua_tolstring(L, idx, &wl);
    if(wl == 0){ if(k) luaL_error(L, "img:dm_find_str: phần tử %d rỗng", (int)k); else luaL_error(L, "img:dm_find_str: chữ cần tìm rỗng"); }
    if(wl > MD_MAX_WORD){ if(k) luaL_error(L, "img:dm_find_str: phần tử %d dài quá %d byte", (int)k, MD_MAX_WORD);
                          else luaL_error(L, "img:dm_find_str: chữ cần tìm dài quá %d byte", MD_MAX_WORD); }
}
static int l_img_dm_find_str(lua_State *L){
    img_live(L,1); check_mdict(L,2);                 /* kiểm kiểu sớm; KHÔNG giữ con trỏ qua pha 1 */
    lua_settop(L,4);
    int sim = 100;
    if(lua_istable(L,3)){
        lua_getfield(L,3,"sim"); if(!lua_isnil(L,-1)) sim = md_sim_arg(L, lua_gettop(L)); lua_pop(L,1);
        lua_getfield(L,3,"find");
    } else { sim = md_sim_arg(L,3); lua_pushvalue(L,4); }
    int wi = lua_gettop(L);                          /* 5: chữ hoặc danh sách chữ */
    lua_createtable(L, 4, 0); int words = wi + 1;    /* 6: bảng thô các chữ đã kiểm */
    lua_Integer nw = 0;
    if(lua_istable(L,wi)){
        lua_Integer len = luaL_len(L,wi);
        if(len < 1) return luaL_error(L, "img:dm_find_str: danh sách chữ rỗng");
        if(len > MD_FIND_MAX_WORDS) return luaL_error(L, "img:dm_find_str: danh sách quá %d chữ", MD_FIND_MAX_WORDS);
        for(lua_Integer k = 1; k <= len; k++){
            lua_geti(L, wi, k);
            md_word_arg(L, lua_gettop(L), k);
            lua_rawseti(L, words, ++nw);
        }
    } else {
        md_word_arg(L, wi, 0);
        lua_pushvalue(L, wi); lua_rawseti(L, words, ++nw);
    }
    /* pha 2: từ đây chỉ đọc bảng thô (rawgeti, không metamethod) + cấp phát userdata (có thể chạy finalizer) */
    int W = 0, H = 0;
    unsigned char *fg = img_fg_mask(L, 1, &W, &H);
    MDBuf *bb = mdbuf_push(L);
    bb->p = malloc(MD_MAX_WORD * sizeof(md_box));    /* chữ <= MD_MAX_WORD byte -> <= MD_MAX_WORD ô */
    if(!bb->p) return luaL_error(L, "dm: hết bộ nhớ");
    for(lua_Integer k = 1; k <= nw; k++){
        lua_rawgeti(L, words, k);
        size_t wl; const char *w = lua_tolstring(L, -1, &wl);   /* chuỗi thật (đã kiểm) -> không đổi kiểu, không cấp phát */
        int nb = 0;
        int r = md_find_word(check_mdict(L,2), fg, W, H, sim, w, wl, (md_box*)bb->p, MD_MAX_WORD, &nb, md_cancel_cb, NULL);
        lua_pop(L,1);                                /* w còn sống: bảng thô giữ chuỗi */
        if(r == MD_CANCELLED) return stop_error(L);
        if(r == MD_NOMEM) return luaL_error(L, "dm: hết bộ nhớ");
        if(r == MD_TOOMANY) return luaL_error(L, "dm: tìm ghép chữ %d vượt ngân sách phép thử (thu hẹp vùng hoặc tăng độ giống)", (int)k);
        if(r == MD_FOUND && nb > 0){
            const md_box *bx = (const md_box*)bb->p;
            lua_pushinteger(L, bx[0].x); lua_pushinteger(L, bx[0].y); md_push_boxes(L, 2, bx, nb);
            return 3;
        }
    }
    lua_pushinteger(L,-1); lua_pushinteger(L,-1); lua_newtable(L); return 3;
}
/* img:dm_ocr(dict, sim) -> chữ (các dòng nối bằng "\n"), boxes (theo dòng rồi x; mỗi ô có line 1-based) */
static int l_img_dm_ocr(lua_State *L){
    img_live(L,1); check_mdict(L,2);
    int sim = lua_isnoneornil(L,3) ? 100 : md_sim_arg(L,3);   /* chỉ đọc số: không chạy Lua */
    double over = luaL_optnumber(L,4,0.2);                    /* as observed: matches that share more than a fifth with a better one go */
    lua_settop(L,3);
    int W = 0, H = 0;
    unsigned char *fg = img_fg_mask(L, 1, &W, &H);
    MDBuf *ob = mdbuf_push(L);
    md_box *out = NULL; int n = 0;
    int r = md_ocr_over(check_mdict(L,2), fg, W, H, sim, over, &out, &n, md_cancel_cb, NULL);
    ob->p = out;
    if(r == MD_CANCELLED) return stop_error(L);
    if(r == MD_NOMEM) return luaL_error(L, "dm: hết bộ nhớ");
    if(r == MD_TOOMANY) return luaL_error(L, "dm: quá nhiều vị trí khớp (hạ vùng hoặc tăng độ giống)");
    luaL_Buffer b; luaL_buffinit(L, &b);
    for(int i = 0; i < n; i++){
        if(i > 0 && out[i].line != out[i-1].line) luaL_addchar(&b, '\n');
        size_t wl = 0; const char *w = md_dict_glyph(check_mdict(L,2), out[i].glyph, &wl, NULL, NULL);
        /* luaL_addlstring CÓ THỂ cấp phát (nới bộ đệm -> GC/finalizer) TRƯỚC khi chép. An toàn vì: từ điển giữ ở ngăn
           xếp (chỉ số 2), metatable khoá, không phương thức nào xoá/thay mẫu, chữ mỗi mẫu cấp riêng và bất biến
           (add_with_string chỉ nối thêm) — con trỏ w không bị giải phóng giữa chừng. */
        if(w) luaL_addlstring(&b, w, wl);
    }
    luaL_pushresult(&b);
    md_push_boxes(L, 2, out, n);
    return 2;
}
/* img:resize_copy(w, h) -> ảnh mới (nội suy song tuyến) */
static int l_img_resize_copy(lua_State *L){
    Img *im = img_live(L,1);
    lua_Integer nw = luaL_checkinteger(L,2), nh = luaL_checkinteger(L,3);
    if(img_check_dims(L,nw,nh)) return 2;
    int made; const unsigned char *src = img_blend(L,im,&made);
    unsigned char *d = img_create(L,(int)nw,(int)nh);
    if(!d){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    im = check_img(L,1);   /* img_create có thể chạy GC — im vẫn sống (ở stack) */
    check_img(L,-1)->dark_fg=im->dark_fg;
    double sx = (double)im->w / (double)nw, sy = (double)im->h / (double)nh;
    for(lua_Integer y=0;y<nh;y++){
        double fy = ((double)y + 0.5) * sy - 0.5; if(fy < 0) fy = 0;
        int y0 = (int)fy; if(y0 > im->h-1) y0 = im->h-1;
        int y1 = y0+1 < im->h ? y0+1 : y0; double wy = fy - y0; if(wy > 1) wy = 1;
        for(lua_Integer x=0;x<nw;x++){
            double fx = ((double)x + 0.5) * sx - 0.5; if(fx < 0) fx = 0;
            int x0 = (int)fx; if(x0 > im->w-1) x0 = im->w-1;
            int x1 = x0+1 < im->w ? x0+1 : x0; double wx = fx - x0; if(wx > 1) wx = 1;
            const unsigned char *a = src + (((size_t)y0*im->w)+x0)*4, *b = src + (((size_t)y0*im->w)+x1)*4;
            const unsigned char *c = src + (((size_t)y1*im->w)+x0)*4, *e = src + (((size_t)y1*im->w)+x1)*4;
            unsigned char *o = d + (((size_t)y*nw)+x)*4;
            for(int k=0;k<4;k++){
                double v = (a[k]*(1-wx) + b[k]*wx)*(1-wy) + (c[k]*(1-wx) + e[k]*wx)*wy;
                o[k] = (unsigned char)(v + 0.5);
            }
        }
    }
    if(made) px_unmultiply(d,(int)nw,(int)nh);
    return 1;
}
/* img:save_to_png_file(path) -> nothing | nil, err */
static int l_img_save_png_file(lua_State *L){
    img_live(L,1);
    size_t pl; const char *path = luaL_checklstring(L,2,&pl);
    if(memchr(path,0,pl)) return luaL_argerror(L,2,"đường dẫn chứa byte NUL");
    lua_settop(L,2);
    lua_pushcfunction(L,l_img_png); lua_pushvalue(L,1); lua_call(L,1,2);
    if(lua_isnil(L,-2)) return 2;
    lua_pop(L,1);
    size_t n; const char *data = lua_tolstring(L,-1,&n); const char *err = NULL;
    if(write_file_atomic(path, data, n, &err)){ lua_pushnil(L); lua_pushstring(L, err?err:"image:save_to_png_file: ghi tệp thất bại"); return 2; }
    return 0;                                                               /* nothing, as in the original */
}
static int l_img_find_color(lua_State *L){ img_live(L,1); return color_find(L,2); }
static int l_img_is_colors(lua_State *L){ if(!lua_istable(L,2)) return luaL_argerror(L,2,IS_USAGE); img_live(L,1); return color_is(L,2); }

/* ================= cv.* (OpenCV qua host, ảnh thao tác trên userdata RGBA) =================
   LƯU Ý TRUNG THỰC: đây là ADAPTATION trên Img (RGBA) — KHÔNG tuyên bố trùng khít chữ ký mat
   của bản gốc (chưa đủ bằng chứng chữ ký). Chữ ký dưới đây là của XtouchPR, tài liệu ở
   docs/OPENCV-INTEGRATION.md. Phép nặng ở iOS/CvBridge.mm (OpenCV) hoặc iOS/CvFallback.h (C thuần). */

/* cv.* sees images as if drawn over black (img_blend): transparent is black, soft edges fade out. Opaque images are unaffected. */
/* Tạo userdata ảnh RỖNG (rgba=NULL) + metatable, đẩy lên đỉnh. Phải gọi TRƯỚC moc_host_cv_* để
   nếu host malloc buffer thì đã có chủ __gc (tránh rò khi lua_newuserdatauv/host-call longjmp). */
static Img* cv_new_empty(lua_State *L){
    Img *im = img_new(L);                                                  /* created first so __gc owns the host buffer on later errors */
    return im;
}
/* Gắn buffer RGBA host-malloc (w*h*4) vào userdata đã tạo bởi cv_new_empty (ud phải ở đỉnh) + ghi
   ngân sách. OK→1 (ud ở đỉnh). Lỗi→free(rgba), đẩy nil,err, trả 2 (ud rgba=NULL → __gc an toàn). */
static int cv_fill_owned(lua_State *L, Img *im, int w, int h, unsigned char *rgba, const Img *alpha){      /* alpha != NULL: the per-channel operation only makes sense for colour, opacity is kept from that image */
    if(w<=0 || h<=0 || !rgba){ if(rgba) free(rgba); lua_pushnil(L); lua_pushstring(L,"cv: kết quả không hợp lệ"); return 2; }
    size_t n = (size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){
        lua_gc(L, LUA_GCCOLLECT, 0);
        if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"cv: vượt ngân sách bộ nhớ ảnh"); return 2; }
    }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n; moc_native_grew(L,n);
    if(alpha && alpha->rgba && alpha->w==w && alpha->h==h){ for(size_t i=3;i<n;i+=4) rgba[i]=alpha->rgba[i]; px_unmultiply(rgba,w,h); im->dark_fg=alpha->dark_fg; }
    return 1;
}
/* Đọc {r,g,b[,a]} (1-based) từ bảng tại idx → v[4] (a mặc định 255). */
static void cv_get_rgba4(lua_State *L, int idx, unsigned char v[4], int alpha){
    luaL_checktype(L, idx, LUA_TTABLE);
    for(int i=0;i<4;i++){
        lua_rawgeti(L, idx, i+1);
        v[i] = (unsigned char)clamp_byte(luaL_optinteger(L,-1, i==3?alpha:0));
        lua_pop(L,1);
    }
}
static int cv_freed_err(lua_State *L){ lua_pushnil(L); lua_pushstring(L,"cv: ảnh đã giải phóng"); return 2; }

static int l_cv_cvt_color(lua_State *L){   /* cv.cvt_color(img, mode) → img. mode: "rgb2gray","gray2rgb","rgb2bgr","rgb2hsv","hsv2rgb"… */
    Img *im = check_img(L,1); const char *mode = luaL_checkstring(L,2);
    if(img_none(im)) return cv_freed_err(L);
    int w=im->w, h=im->h, made; const unsigned char *src = img_blend(L,im,&made); Img *dst = cv_new_empty(L);   /* empty userdata before the host allocates */
    unsigned char *out=NULL;
    if(moc_host_cv_cvt_color(src, w, h, mode, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.cvt_color: thất bại (mode không hỗ trợ?)"); return 2; }
    return cv_fill_owned(L, dst, w, h, out, im);
}
static int l_cv_threshold(lua_State *L){   /* cv.threshold(img, thresh, maxval=255, type="binary") → img, used_thresh */
    Img *im = check_img(L,1); double thr = luaL_checknumber(L,2);
    double mx = luaL_optnumber(L,3,255.0); const char *type = luaL_optstring(L,4,"binary");
    if(img_none(im)) return cv_freed_err(L);
    int w=im->w, h=im->h, made; const unsigned char *src = img_blend(L,im,&made); Img *dst = cv_new_empty(L);
    unsigned char *out=NULL; double used=thr;
    if(moc_host_cv_threshold(src, w, h, thr, mx, type, &out, &used) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.threshold: thất bại"); return 2; }
    int r = cv_fill_owned(L, dst, w, h, out, NULL);
    if(r==1){ lua_pushnumber(L, used); return 2; }
    return r;
}
static int l_cv_in_range(lua_State *L){    /* cv.in_range(img, {r,g,b,a}, {r,g,b,a}) → mask (RGBA, trắng=trong khoảng) */
    Img *im = check_img(L,1);
    if(img_none(im)) return cv_freed_err(L);
    unsigned char lo[4], hi[4]; cv_get_rgba4(L,2,lo,0); cv_get_rgba4(L,3,hi,255);                       /* {r,g,b}: any opacity */
    int w=im->w, h=im->h, made; const unsigned char *src = img_blend(L,im,&made); Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_in_range(src, w, h, lo, hi, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.in_range: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out, NULL);
}
static int cv_bitwise_impl(lua_State *L, const char *op, int need_two){
    Img *a = check_img(L,1); Img *b = NULL;
    if(img_none(a)) return cv_freed_err(L);
    if(need_two){
        b = check_img(L,2);
        if(img_none(b)) return cv_freed_err(L);
        if(a->w!=b->w || a->h!=b->h){ lua_pushnil(L); lua_pushstring(L,"cv.bitwise: hai ảnh khác kích thước"); return 2; }
    }
    int w=a->w, h=a->h, made, other; const unsigned char *pa = img_blend(L,a,&made), *pb = b ? img_blend(L,b,&other) : NULL; Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_bitwise(op, pa, pb, w, h, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.bitwise: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out, a);
}
static int l_cv_bitwise_and(lua_State *L){ return cv_bitwise_impl(L,"and",1); }
static int l_cv_bitwise_or (lua_State *L){ return cv_bitwise_impl(L,"or", 1); }
static int l_cv_bitwise_xor(lua_State *L){ return cv_bitwise_impl(L,"xor",1); }
static int l_cv_bitwise_not(lua_State *L){ return cv_bitwise_impl(L,"not",0); }
/* cv.morphology_ex(img, op, ksize=3, shape="rect", iterations=1) → img
   cv.morphology_ex(img, op, kernel, iterations=1) — kernel = bảng từ cv.get_structuring_element (kiểu OpenCV). */
static int l_cv_morphology(lua_State *L){
    Img *im = check_img(L,1); const char *op = luaL_checkstring(L,2);
    lua_Integer k64 = 3, it64 = 1; const char *shape = "rect";
    if(lua_istable(L,3)){
        lua_settop(L,5);
        it64 = luaL_optinteger(L,4,1);
        lua_getfield(L,3,"ksize"); k64 = luaL_optinteger(L,-1,3);                 /* idx 6 */
        lua_getfield(L,3,"shape"); shape = luaL_optstring(L,-1,"rect");          /* idx 7, neo tới hết hàm */
    } else {
        k64 = luaL_optinteger(L,3,3); shape = luaL_optstring(L,4,"rect");
        it64 = luaL_optinteger(L,5,1);
    }
    /* Kiểm khoảng trên lua_Integer ĐẦY ĐỦ trước khi thu hẹp về int. */
    if(k64<1 || k64>99 || (k64%2)==0){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: ksize phải lẻ trong [1,99]"); return 2; }
    if(it64<1 || it64>50){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: iterations trong [1,50]"); return 2; }
    int ksize = (int)k64, iter = (int)it64;
    if(img_none(im)) return cv_freed_err(L);
    if(ksize<1 || ksize>99 || (ksize%2)==0){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: ksize phải lẻ trong [1,99]"); return 2; }
    if(iter<1 || iter>50){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: iterations trong [1,50]"); return 2; }
    int w=im->w, h=im->h, made; const unsigned char *src = img_blend(L,im,&made); Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_morphology(src, w, h, op, ksize, shape, iter, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: thất bại (op không hỗ trợ?)"); return 2; }
    int part = strcmp(op,"erode") && strcmp(op,"dilate") && strcmp(op,"open") && strcmp(op,"close");       /* difference of two images: opacity would become 0, keep the source's */
    int r = cv_fill_owned(L, dst, w, h, out, part ? im : NULL);
    if(r == 1 && !part){ if(made) px_unmultiply(out,w,h); dst->dark_fg=im->dark_fg; }
    return r;
}
static int l_cv_canny(lua_State *L){       /* cv.canny(img, lo, hi, aperture=3) → img (biên trắng) */
    Img *im = check_img(L,1); double lo = luaL_checknumber(L,2), hi = luaL_checknumber(L,3);
    int ap = (int)luaL_optinteger(L,4,3);
    if(img_none(im)) return cv_freed_err(L);
    if(ap!=3 && ap!=5 && ap!=7){ lua_pushnil(L); lua_pushstring(L,"cv.canny: aperture phải 3/5/7"); return 2; }
    int w=im->w, h=im->h, made; const unsigned char *src = img_blend(L,im,&made); Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_canny(src, w, h, lo, hi, ap, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.canny: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out, NULL);
}
static int l_cv_match_template(lua_State *L){ /* cv.match_template(img, tpl, method="ccoeff_normed") → x,y,score (toạ độ 1-based) */
    Img *im = check_img(L,1), *tpl = check_img(L,2); const char *method = luaL_optstring(L,3,"ccoeff_normed");
    if(img_none(im) || img_none(tpl)) return cv_freed_err(L);
    if(tpl->w > im->w || tpl->h > im->h){ lua_pushnil(L); lua_pushstring(L,"cv.match_template: mẫu lớn hơn ảnh"); return 2; }
    double score=0; int x=0,y=0;
    if(moc_host_cv_match_template(im->rgba, im->w, im->h, tpl->rgba, tpl->w, tpl->h, method, &score, &x, &y)){ lua_pushnil(L); lua_pushstring(L,"cv.match_template: thất bại"); return 2; }
    lua_pushinteger(L, x+1); lua_pushinteger(L, y+1); lua_pushnumber(L, score); return 3;
}
static int l_cv_min_max_loc(lua_State *L){ /* cv.min_max_loc(img) → minv, maxv, {minx,miny}, {maxx,maxy} (độ sáng, 1-based) */
    Img *im = check_img(L,1);
    if(img_none(im)) return cv_freed_err(L);
    double mn=0,mx=0; int mnx=0,mny=0,mxx=0,mxy=0;
    if(moc_host_cv_min_max_loc(im->rgba, im->w, im->h, &mn,&mnx,&mny,&mx,&mxx,&mxy)){ lua_pushnil(L); lua_pushstring(L,"cv.min_max_loc: thất bại"); return 2; }
    lua_pushnumber(L,mn); lua_pushnumber(L,mx);
    lua_newtable(L); lua_pushinteger(L,mnx+1); lua_rawseti(L,-2,1); lua_pushinteger(L,mny+1); lua_rawseti(L,-2,2);
    lua_newtable(L); lua_pushinteger(L,mxx+1); lua_rawseti(L,-2,1); lua_pushinteger(L,mxy+1); lua_rawseti(L,-2,2);
    return 4;
}
/* Vẽ hình (thuần C trên Img) — cv.rectangle / cv.set_to / cv.get_structuring_element */
static int l_cv_rectangle(lua_State *L){   /* cv.rectangle(img, x1,y1,x2,y2, {r,g,b[,a]}, thickness=1) → img (thickness<=0: tô đầy) */
    Img *im = check_img(L,1);
    if(img_none(im)) return cv_freed_err(L);
    lua_Integer x1=luaL_checkinteger(L,2), y1=luaL_checkinteger(L,3), x2=luaL_checkinteger(L,4), y2=luaL_checkinteger(L,5);
    unsigned char col[4]; cv_get_rgba4(L,6,col,255); lua_Integer th = luaL_optinteger(L,7,1);
    if(x1>x2){ lua_Integer t=x1; x1=x2; x2=t; } if(y1>y2){ lua_Integer t=y1; y1=y2; y2=t; }
    const lua_Integer FAR = 1<<24;                                          /* outside any image: clamp to avoid long loops and overflow */
    #define CVX_NEAR(v) ((v)<-FAR?-FAR:(v)>FAR?FAR:(v))
    x1=CVX_NEAR(x1); y1=CVX_NEAR(y1); x2=CVX_NEAR(x2); y2=CVX_NEAR(y2); th=CVX_NEAR(th);
    #undef CVX_NEAR
    for(lua_Integer yy=y1<1?1:y1; yy<=y2 && yy<=im->h; yy++){
        lua_Integer by = yy-1;
        for(lua_Integer xx=x1<1?1:x1; xx<=x2 && xx<=im->w; xx++){
            lua_Integer bx = xx-1;
            int edge = (th<=0) ? 1 : (xx<x1+th || xx>x2-th || yy<y1+th || yy>y2-th);
            if(!edge) continue;
            unsigned char *d = im->rgba + (((size_t)by*im->w)+bx)*4;
            d[0]=col[0]; d[1]=col[1]; d[2]=col[2]; d[3]=col[3]; if(col[3]!=255) im->opaque=0;
        }
    }
    lua_settop(L,1); return 1;
}
static int l_cv_set_to(lua_State *L){      /* cv.set_to(img, {r,g,b[,a]}[, mask]) -> img. mask: only where it is not black (as OpenCV; masks from in_range, threshold, canny are always opaque) */
    Img *im = check_img(L,1);
    if(img_none(im)) return cv_freed_err(L);
    unsigned char col[4]; cv_get_rgba4(L,2,col,255);
    Img *mask = NULL;
    if(!lua_isnoneornil(L,3)){
        mask = check_img(L,3);
        if(img_none(mask)) return cv_freed_err(L);
        if(mask->w!=im->w || mask->h!=im->h){ lua_pushnil(L); lua_pushstring(L,"cv.set_to: mask khác kích thước"); return 2; }
    }
    size_t total = (size_t)im->w*(size_t)im->h;
    for(size_t i=0;i<total;i++){
        if(mask){ const unsigned char *m = mask->rgba + i*4; if(!(m[0]|m[1]|m[2])) continue; }
        unsigned char *d = im->rgba + i*4; d[0]=col[0]; d[1]=col[1]; d[2]=col[2]; d[3]=col[3]; if(col[3]!=255) im->opaque=0;
    }
    lua_settop(L,1); return 1;
}
static int l_cv_get_structuring_element(lua_State *L){ /* cv.get_structuring_element(shape="rect", ksize=3) → {shape=,ksize=} (dùng cho morphology_ex) */
    const char *shape = luaL_optstring(L,1,"rect"); int ksize = (int)luaL_optinteger(L,2,3);
    lua_newtable(L);
    lua_pushstring(L,shape); lua_setfield(L,-2,"shape");
    lua_pushinteger(L,ksize); lua_setfield(L,-2,"ksize");
    return 1;
}
extern const char *moc_cv_version(void) __attribute__((weak));
/* cv.version() -> "4.10.0" (OpenCV thật) | nil, lý do (bản dựng không có OpenCV). */
static int l_cv_version(lua_State *L){
    const char *v = moc_cv_version ? moc_cv_version() : NULL;
    if(v){ lua_pushstring(L, v); return 1; }
    lua_pushnil(L); lua_pushstring(L, "cv: bản dựng này không có OpenCV; cv.* chạy bằng mã C kèm ứng dụng"); return 2;
}
static int l_cv_from_image(lua_State *L){  /* cv.from_image(img) → BẢN SAO (shim: XtouchPR dùng Img làm "mat") */
    Img *im = check_img(L,1);
    if(img_none(im)) return cv_freed_err(L);
    unsigned char *buf = img_create(L, im->w, im->h);
    if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.from_image: hết bộ nhớ/vượt ngân sách"); return 2; }
    if(!im->rgba || im->w!=check_img(L,-1)->w || im->h!=check_img(L,-1)->h) return luaL_error(L,"ảnh đã thay đổi");
    memcpy(buf, im->rgba, (size_t)im->w*(size_t)im->h*4u); check_img(L,-1)->dark_fg=im->dark_fg;
    return 1;
}
static int l_cv_to_image(lua_State *L){    /* cv.to_image(x) → x (shim: x đã là Img) */
    check_img(L,1); lua_settop(L,1); return 1;
}
static int l_cv_absdiff(lua_State *L){     /* cv.absdiff(a, b) → |a-b| từng kênh */
    Img *a = check_img(L,1), *b = check_img(L,2);
    if(img_none(a) || img_none(b)) return cv_freed_err(L);
    if(a->w!=b->w || a->h!=b->h){ lua_pushnil(L); lua_pushstring(L,"cv.absdiff: hai ảnh khác kích thước"); return 2; }
    int w=a->w, h=a->h, made, other; const unsigned char *pa = img_blend(L,a,&made), *pb = img_blend(L,b,&other); Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_absdiff(pa, pb, w, h, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.absdiff: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out, a);
}
static int l_cv_find_contours(lua_State *L){ /* cv.find_contours(img[, mode="external"[, method="simple"]]) → {contour, ...}; contour = {{x,y},...} (1-based) */
    Img *im = check_img(L,1);
    const char *mode = luaL_optstring(L,2,"external"); const char *method = luaL_optstring(L,3,"simple");
    if(img_none(im)) return cv_freed_err(L);
    int *flat=NULL, n=0; OwnBox *ob=ownbox_new(L);                          /* owns the host array: no leak if Lua runs out of memory while building the table */
    int made; const unsigned char *src=img_blend(L,im,&made);
    if(moc_host_cv_find_contours(src, im->w, im->h, mode, method, &flat, &n) || !flat){ lua_pushnil(L); lua_pushstring(L,"cv.find_contours: thất bại"); return 2; }
    ob->p=flat;
    /* Phân tích mảng phẳng [N, len0, x,y..., len1, ...] → bảng lồng. Kiểm biên chặt tránh đọc lố. */
    if(n < 1){ lua_newtable(L); return 1; }
    int idx=0, ncont=flat[idx++];
    if(ncont < 0){ lua_pushnil(L); lua_pushstring(L,"cv.find_contours: dữ liệu host sai"); return 2; }
    lua_newtable(L);                                   /* bảng kết quả */
    for(int c=0; c<ncont; c++){
        if(idx >= n){ lua_pushnil(L); lua_pushstring(L,"cv.find_contours: dữ liệu host thiếu len"); return 2; }
        int len = flat[idx++];
        if(len < 0 || (long)idx + (long)len*2 > n){ lua_pushnil(L); lua_pushstring(L,"cv.find_contours: dữ liệu host thiếu điểm"); return 2; }
        lua_newtable(L);                               /* 1 contour */
        for(int p=0; p<len; p++){
            int x = flat[idx++], y = flat[idx++];
            lua_newtable(L);
            lua_pushinteger(L, x+1); lua_rawseti(L,-2,1);
            lua_pushinteger(L, y+1); lua_rawseti(L,-2,2);
            lua_rawseti(L, -2, p+1);
        }
        lua_rawseti(L, -2, c+1);
    }
    free(flat); ob->p=NULL;
    return 1;
}
/* Điểm thứ i của contour {{x,y},...}; phần tử không phải {số, số} -> lỗi (đọc thô một giá trị không phải bảng làm sập tiến trình). */
static void cv_contour_point(lua_State *L, int idx, int i, double *x, double *y){
    lua_rawgeti(L, idx, i); if(!lua_istable(L,-1)) luaL_error(L,"điểm %d của contour phải là {x, y}", i);
    int a, b; lua_rawgeti(L,-1,1); *x = lua_tonumberx(L,-1,&a); lua_rawgeti(L,-2,2); *y = lua_tonumberx(L,-1,&b); lua_pop(L,3);
    if(!a || !b || !(fabs(*x) < 1e15) || !(fabs(*y) < 1e15)) luaL_error(L,"điểm %d của contour phải là {x, y}", i);
}
static double cv_contour_area_shoelace(lua_State *L, int idx){
    luaL_checktype(L, idx, LUA_TTABLE);
    int n = (int)lua_rawlen(L, idx);
    if(n < 3) return 0.0;
    double area = 0.0; double x0=0,y0=0,xp=0,yp=0;
    for(int i=1; i<=n; i++){
        double x, y; cv_contour_point(L, idx, i, &x, &y);
        if(i==1){ x0=x; y0=y; xp=x; yp=y; continue; }
        area += (xp*y - x*yp);
        xp=x; yp=y;
    }
    area += (xp*y0 - x0*yp);                            /* khép kín */
    return (area<0?-area:area)*0.5;
}
static int l_cv_contour_area(lua_State *L){ /* cv.contour_area(contour) → diện tích (shoelace) */
    lua_pushnumber(L, cv_contour_area_shoelace(L,1)); return 1;
}
static int l_cv_bounding_rect(lua_State *L){ /* cv.bounding_rect(contour) → {x=,y=,w=,h=} (1-based) */
    luaL_checktype(L, 1, LUA_TTABLE);
    int n = (int)lua_rawlen(L,1);
    if(n < 1){ lua_pushnil(L); lua_pushstring(L,"cv.bounding_rect: contour rỗng"); return 2; }
    double minx=1e18, miny=1e18, maxx=-1e18, maxy=-1e18;
    for(int i=1;i<=n;i++){
        double x, y; cv_contour_point(L,1,i,&x,&y);
        if(x<minx){ minx=x; }
        if(x>maxx){ maxx=x; }
        if(y<miny){ miny=y; }
        if(y>maxy){ maxy=y; }
    }
    lua_newtable(L);
    lua_pushinteger(L,(lua_Integer)minx); lua_setfield(L,-2,"x");
    lua_pushinteger(L,(lua_Integer)miny); lua_setfield(L,-2,"y");
    lua_pushinteger(L,(lua_Integer)(maxx-minx+1)); lua_setfield(L,-2,"w");
    lua_pushinteger(L,(lua_Integer)(maxy-miny+1)); lua_setfield(L,-2,"h");
    return 1;
}

/* ================= cv mở rộng — xử lý ảnh C THUẦN trên buffer RGBA =================
 * Test được trên Linux, KHÔNG cần OpenCV host, KHÔNG chờ macOS. Mở rộng hệ sinh thái
 * cho script người dùng (không chỉ script đóng gói). Toạ độ public 1-based như phần cv cũ. */
static inline int cvx_clampi(int v,int lo,int hi){ return v<lo?lo:(v>hi?hi:v); }
/* Pure C image operations: temporaries are userdata (no leak on errors), Stop is polled every 16 rows, time does not grow with the square of the kernel. */
#define CVX_TICK(L,y) do { if(!((y)&15) && stop_now()) return stop_error(L); } while(0)
#define CVX_LUM1000(p) ((int)(p)[0]*299+(int)(p)[1]*587+(int)(p)[2]*114)
static void cvx_sample_bilinear(const unsigned char *s,int w,int h,double fx,double fy,unsigned char out[4]){
    if(!(fx>0)){fx=0;}
    if(!(fy>0)){fy=0;}
    if(fx>w-1){fx=w-1;}
    if(fy>h-1){fy=h-1;}
    int x0=(int)fx,y0=(int)fy,x1=(x0+1<w)?x0+1:x0,y1=(y0+1<h)?y0+1:y0;
    double dx=fx-x0,dy=fy-y0;
    const unsigned char *p00=s+((size_t)y0*w+x0)*4,*p01=s+((size_t)y0*w+x1)*4;
    const unsigned char *p10=s+((size_t)y1*w+x0)*4,*p11=s+((size_t)y1*w+x1)*4;
    for(int c=0;c<4;c++){ double t=p00[c]*(1-dx)+p01[c]*dx, b=p10[c]*(1-dx)+p11[c]*dx, v=t*(1-dy)+b*dy; out[c]=(unsigned char)(v<0?0:(v>255?255:v+0.5)); }
}
static int l_cv_resize(lua_State *L){ /* cv.resize(img,w,h[,interp="bilinear"|"nearest"]) → ảnh mới */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    lua_Integer nw=luaL_checkinteger(L,2),nh=luaL_checkinteger(L,3); const char *interp=luaL_optstring(L,4,"bilinear");
    if(img_check_dims(L,nw,nh)) return 2;
    int sw=im->w,sh=im->h, made; const unsigned char *src=img_blend(L,im,&made); unsigned char *dst=img_create(L,(int)nw,(int)nh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.resize: hết bộ nhớ/vượt ngân sách"); return 2; }
    double sx=(double)sw/(double)nw, sy=(double)sh/(double)nh; int nearest=(strcmp(interp,"nearest")==0);
    for(int y=0;y<nh;y++) for(int x=0;x<nw;x++){ if(!x) CVX_TICK(L,y); unsigned char *d=dst+((size_t)y*nw+x)*4;
        if(nearest){ int ix=cvx_clampi((int)((x+0.5)*sx),0,sw-1),iy=cvx_clampi((int)((y+0.5)*sy),0,sh-1); memcpy(d,src+((size_t)iy*sw+ix)*4,4); }
        else cvx_sample_bilinear(src,sw,sh,(x+0.5)*sx-0.5,(y+0.5)*sy-0.5,d); }
    if(made) px_unmultiply(dst,(int)nw,(int)nh);
    return 1;
}
static int l_cv_crop(lua_State *L){ /* cv.crop(img,x,y,w,h) 1-based → ảnh mới */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    lua_Integer x=luaL_checkinteger(L,2),y=luaL_checkinteger(L,3),w=luaL_checkinteger(L,4),h=luaL_checkinteger(L,5);
    if(img_check_dims(L,w,h)) return 2;
    if(x<1||y<1||x>im->w-w+1||y>im->h-h+1){ lua_pushnil(L); lua_pushstring(L,"cv.crop: vùng ngoài ảnh"); return 2; }
    unsigned char *dst=img_create(L,(int)w,(int)h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.crop: hết bộ nhớ"); return 2; }
    for(int yy=0;yy<h;yy++) memcpy(dst+((size_t)yy*w)*4, im->rgba+((size_t)(y-1+yy)*im->w+(x-1))*4, (size_t)w*4);
    check_img(L,-1)->dark_fg=im->dark_fg; return 1;
}
static int l_cv_flip(lua_State *L){ /* cv.flip(img,mode) mode: "h"/"v"/"both" hoặc 1/0/-1 → ảnh mới */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    int horiz=0,vert=0;
    if(lua_type(L,2)==LUA_TNUMBER){ int m=(int)lua_tointeger(L,2); if(m>0)horiz=1; else if(m==0)vert=1; else {horiz=1;vert=1;} }
    else { const char *s=luaL_optstring(L,2,"h"); if(!strcmp(s,"h")||!strcmp(s,"horizontal"))horiz=1; else if(!strcmp(s,"v")||!strcmp(s,"vertical"))vert=1; else {horiz=1;vert=1;} }
    int w=im->w,h=im->h; unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.flip: hết bộ nhớ"); return 2; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int sx=horiz?(w-1-x):x, sy=vert?(h-1-y):y; memcpy(dst+((size_t)y*w+x)*4, im->rgba+((size_t)sy*w+sx)*4,4); }
    return 1;
}
static int l_cv_rotate(lua_State *L){ /* cv.rotate(img,degrees) → ảnh mới (bội số 90 chính xác; góc bất kỳ bilinear mở rộng khung, nền trong suốt) */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    double deg=luaL_checknumber(L,2); luaL_argcheck(L,isfinite(deg),2,"góc phải là số hữu hạn"); double d=fmod(deg,360.0); if(d<0)d+=360.0; int w=im->w,h=im->h;
    if(d==0.0){ unsigned char *buf=img_create(L,w,h); if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.rotate: hết bộ nhớ"); return 2; } memcpy(buf,im->rgba,(size_t)w*h*4); return 1; }
    if(d==90.0||d==180.0||d==270.0){ int nw=(d==180.0)?w:h, nh=(d==180.0)?h:w; unsigned char *dst=img_create(L,nw,nh);
        if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.rotate: hết bộ nhớ"); return 2; }
        for(int y=0;y<h;y++) for(int x=0;x<w;x++){ const unsigned char *sp=im->rgba+((size_t)y*w+x)*4; int dx,dy;
            if(d==90.0){ dx=h-1-y; dy=x; } else if(d==180.0){ dx=w-1-x; dy=h-1-y; } else { dx=y; dy=w-1-x; }
            memcpy(dst+((size_t)dy*nw+dx)*4,sp,4); }
        return 1; }
    double rad=d*M_PI/180.0,c=cos(rad),s=sin(rad);
    int nw=(int)(fabs(w*c)+fabs(h*s)+0.5),nh=(int)(fabs(w*s)+fabs(h*c)+0.5); if(nw<1)nw=1; if(nh<1)nh=1;
    if(img_check_dims(L,nw,nh)) return 2;
    int made; const unsigned char *src=img_blend(L,im,&made);
    unsigned char *dst=img_create(L,nw,nh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.rotate: hết bộ nhớ"); return 2; }
    memset(dst,0,(size_t)nw*nh*4); double cx=w/2.0,cy=h/2.0,ncx=nw/2.0,ncy=nh/2.0;
    for(int y=0;y<nh;y++) for(int x=0;x<nw;x++){ if(!x) CVX_TICK(L,y); double rx=x-ncx,ry=y-ncy, sx=rx*c+ry*s+cx, sy=-rx*s+ry*c+cy;
        if(!(sx>=0 && sy>=0 && sx<=w-1 && sy<=h-1)) continue;
        cvx_sample_bilinear(src,w,h,sx,sy,dst+((size_t)y*nw+x)*4); }
    if(made) px_unmultiply(dst,nw,nh);
    return 1;
}
static int l_cv_blur(lua_State *L){ /* cv.blur(img,ksize=3) → box blur */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    lua_Integer k64=luaL_optinteger(L,2,3); int w=im->w,h=im->h; if(k64<1) k64=1;
    if(k64%2==0) k64++;
    int r=k64/2>w+h?w+h:(int)(k64/2);
    int made; const unsigned char *src=img_blend(L,im,&made);
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.blur: hết bộ nhớ"); return 2; }
    uint32_t *col=(uint32_t*)lua_newuserdatauv(L,sizeof(uint32_t)*4*(size_t)w,0); memset(col,0,sizeof(uint32_t)*4*(size_t)w);          /* tổng theo cột của các hàng trong cửa sổ */
    int top=-1, first=0;                  /* the window holds rows first..top */
    for(int y=0;y<h;y++){
        CVX_TICK(L,y);
        while(top<y+r && top<h-1){ top++; const unsigned char *p=src+(size_t)top*w*4; for(int i=0;i<4*w;i++) col[i]+=p[i]; }
        while(first<y-r){ const unsigned char *p=src+(size_t)first*w*4; for(int i=0;i<4*w;i++) col[i]-=p[i]; first++; }
        uint64_t acc[4]={0,0,0,0}; int rows=top-first+1, a=0, b=-1;
        for(int x=0;x<w;x++){
            while(b<x+r && b<w-1){ b++; for(int c=0;c<4;c++) acc[c]+=col[4*b+c]; }
            while(a<x-r){ for(int c=0;c<4;c++) acc[c]-=col[4*a+c]; a++; }
            unsigned char *d=dst+((size_t)y*w+x)*4; uint64_t cnt=(uint64_t)rows*(uint64_t)(b-a+1); for(int c=0;c<4;c++) d[c]=(unsigned char)(acc[c]/cnt);
        }
    }
    if(made) px_unmultiply(dst,w,h);
    lua_pop(L,1); return 1;
}
static int l_cv_gaussian_blur(lua_State *L){ /* cv.gaussian_blur(img,ksize=3[,sigma]) → tách hàng/cột */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    int k=(int)luaL_optinteger(L,2,3); if(k<1)k=1; if(k%2==0)k++; if(k>63){k=63;} int r=k/2;
    double sigma=luaL_optnumber(L,3, 0.3*((k-1)*0.5-1)+0.8); if(!(sigma>0 && sigma<1e6)) sigma=0.3*((k-1)*0.5-1)+0.8;
    double kern[64]; double sum=0; for(int i=0;i<k;i++){ int dd=i-r; kern[i]=exp(-(double)(dd*dd)/(2*sigma*sigma)); sum+=kern[i]; } for(int i=0;i<k;i++) kern[i]/=sum;
    int w=im->w,h=im->h, made; const unsigned char *src=img_blend(L,im,&made);
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.gaussian_blur: hết bộ nhớ"); return 2; }
    unsigned char *tmp=(unsigned char*)lua_newuserdatauv(L,(size_t)w*h*4,0);
    for(int y=0;y<h;y++){ CVX_TICK(L,y); for(int x=0;x<w;x++){ double acc[4]={0,0,0,0}; for(int i=0;i<k;i++){ int xx=cvx_clampi(x+i-r,0,w-1); const unsigned char *p=src+((size_t)y*w+xx)*4; for(int c=0;c<4;c++)acc[c]+=p[c]*kern[i]; } unsigned char *d=tmp+((size_t)y*w+x)*4; for(int c=0;c<4;c++)d[c]=(unsigned char)(acc[c]+0.5); } }
    for(int y=0;y<h;y++){ CVX_TICK(L,y); for(int x=0;x<w;x++){ double acc[4]={0,0,0,0}; for(int i=0;i<k;i++){ int yy=cvx_clampi(y+i-r,0,h-1); const unsigned char *p=tmp+((size_t)yy*w+x)*4; for(int c=0;c<4;c++)acc[c]+=p[c]*kern[i]; } unsigned char *d=dst+((size_t)y*w+x)*4; for(int c=0;c<4;c++)d[c]=(unsigned char)(acc[c]+0.5); } }
    if(made) px_unmultiply(dst,w,h);
    lua_pop(L,1); return 1;
}
static int l_cv_median_blur(lua_State *L){ /* cv.median_blur(img,ksize=3) (ksize<=15) */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    int k=(int)luaL_optinteger(L,2,3); if(k<1)k=1; if(k%2==0)k++; if(k>15)k=15; int r=k/2; int w=im->w,h=im->h;
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.median_blur: hết bộ nhớ"); return 2; }
    const unsigned char *src=im->rgba; unsigned char win[225];
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ if(!(x&1023) && stop_now()) return stop_error(L); for(int c=0;c<4;c++){ int n=0;
        for(int dy=-r;dy<=r;dy++){ int yy=cvx_clampi(y+dy,0,h-1); for(int dx=-r;dx<=r;dx++){ int xx=cvx_clampi(x+dx,0,w-1); win[n++]=src[((size_t)yy*w+xx)*4+c]; } }
        for(int i=1;i<n;i++){ unsigned char v=win[i]; int j=i-1; while(j>=0&&win[j]>v){win[j+1]=win[j];j--;} win[j+1]=v; }
        dst[((size_t)y*w+x)*4+c]=win[n/2]; } }
    return 1;
}
static int l_cv_normalize(lua_State *L){ /* cv.normalize(img[,lo=0,hi=255]) giãn min-max RGB (giữ alpha) */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    double lo=luaL_optnumber(L,2,0),hi=luaL_optnumber(L,3,255); luaL_argcheck(L,isfinite(lo) && isfinite(hi),2,"khoảng phải là số hữu hạn"); int w=im->w,h=im->h; const unsigned char *src=im->rgba; size_t N=(size_t)w*h;
    int mn=255,mx=0; for(size_t i=0;i<N;i++) for(int c=0;c<3;c++){ int v=src[i*4+c]; if(v<mn)mn=v; if(v>mx)mx=v; }
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.normalize: hết bộ nhớ"); return 2; }
    double range=mx-mn; if(range<1e-9)range=1;
    for(size_t i=0;i<N;i++){ for(int c=0;c<3;c++){ double v=(src[i*4+c]-mn)/range*(hi-lo)+lo; dst[i*4+c]=(unsigned char)(v<0?0:(v>255?255:v+0.5)); } dst[i*4+3]=src[i*4+3]; }
    return 1;
}
static int l_cv_histogram(lua_State *L){ /* cv.histogram(img[,channel="gray"|"r"|"g"|"b"|"a"]) → {[1..256]=count} */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    if(stop_now()) return stop_error(L);
    const char *ch=luaL_optstring(L,2,"gray"); int hist[256]; memset(hist,0,sizeof hist); size_t N=(size_t)im->w*im->h; const unsigned char *s=im->rgba;
    int idx=-1; if(!strcmp(ch,"r"))idx=0; else if(!strcmp(ch,"g"))idx=1; else if(!strcmp(ch,"b"))idx=2; else if(!strcmp(ch,"a"))idx=3;
    for(size_t i=0;i<N;i++){ int v; if(idx<0) v=(s[i*4]*299+s[i*4+1]*587+s[i*4+2]*114)/1000; else v=s[i*4+idx]; hist[v&255]++; }
    lua_createtable(L,256,0); for(int i=0;i<256;i++){ lua_pushinteger(L,hist[i]); lua_rawseti(L,-2,i+1); }
    return 1;
}
static int l_cv_warp_affine(lua_State *L){ /* cv.warp_affine(img,M,out_w,out_h) M={a,b,c,d,e,f} (2x3 thuận) → ảnh mới */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L); luaL_checktype(L,2,LUA_TTABLE);
    double m[6]; for(int i=0;i<6;i++){ lua_rawgeti(L,2,i+1); m[i]=lua_tonumber(L,-1); lua_pop(L,1); luaL_argcheck(L,isfinite(m[i]),2,"ma trận phải gồm số hữu hạn"); }
    lua_Integer ow=luaL_optinteger(L,3,im->w),oh=luaL_optinteger(L,4,im->h); if(img_check_dims(L,ow,oh)) return 2;
    double a=m[0],b=m[1],c=m[2],dd=m[3],e=m[4],f=m[5], det=a*e-b*dd;
    if(fabs(det)<1e-12){ lua_pushnil(L); lua_pushstring(L,"cv.warp_affine: ma trận suy biến"); return 2; }
    double ia=e/det,ib=-b/det,id=-dd/det,ie=a/det, icx=-(ia*c+ib*f), icy=-(id*c+ie*f);
    int w=im->w,h=im->h, made; const unsigned char *src=img_blend(L,im,&made); unsigned char *dst=img_create(L,(int)ow,(int)oh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.warp_affine: hết bộ nhớ"); return 2; }
    memset(dst,0,(size_t)ow*oh*4);
    for(int y=0;y<oh;y++) for(int x=0;x<ow;x++){ if(!x) CVX_TICK(L,y); double sx=ia*x+ib*y+icx, sy=id*x+ie*y+icy;
        if(!(sx>=0 && sy>=0 && sx<=w-1 && sy<=h-1)) continue;
        cvx_sample_bilinear(src,w,h,sx,sy,dst+((size_t)y*ow+x)*4); }
    if(made) px_unmultiply(dst,(int)ow,(int)oh);
    return 1;
}
static int l_cv_hough_lines(lua_State *L){ /* cv.hough_lines(img,threshold[,rho=1,theta_deg=1]) → {{rho=,theta=,votes=},...} (ảnh biên/sáng>=128 là cạnh) */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    lua_Integer thresh=luaL_checkinteger(L,2); double rho_res=luaL_optnumber(L,3,1.0), theta_res=luaL_optnumber(L,4,1.0)*M_PI/180.0;
    if(!(rho_res>0)) rho_res=1.0;
    if(!(theta_res>0)) theta_res=M_PI/180.0;
    int w=im->w,h=im->h; double diag=sqrt((double)w*w+(double)h*h), nt=floor(M_PI/theta_res+0.5), nr=floor(2*diag/rho_res+1);
    if(nt<1) nt=1;
    if(nr<1) nr=1;
    if(!(nt*nr<=12000000)){ lua_pushnil(L); lua_pushstring(L,"cv.hough_lines: bước rho/theta quá nhỏ"); return 2; }
    int ntheta=(int)nt, nrho=(int)nr; double *cs=(double*)lua_newuserdatauv(L,sizeof(double)*2*(size_t)ntheta,0), *sn=cs+ntheta;
    int *acc=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)ntheta*(size_t)nrho,0); memset(acc,0,sizeof(int)*(size_t)ntheta*(size_t)nrho);
    for(int t=0;t<ntheta;t++){ double th=t*theta_res; cs[t]=cos(th); sn[t]=sin(th); }
    const unsigned char *s=im->rgba; size_t work=0;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ if(!x) CVX_TICK(L,y); const unsigned char *p=s+((size_t)y*w+x)*4; if(CVX_LUM1000(p)<128000) continue;
        if((work+=(size_t)ntheta)>1u<<24){ work=0; if(stop_now()) return stop_error(L); }
        for(int t=0;t<ntheta;t++){ double rr=x*cs[t]+y*sn[t]; int ri=(int)((rr+diag)/rho_res+0.5); if(ri<0||ri>=nrho)continue; acc[(size_t)t*nrho+ri]++; } }
    lua_newtable(L); lua_Integer found=0;
    for(int t=0;t<ntheta;t++) for(int ri=0;ri<nrho;ri++){ int v=acc[(size_t)t*nrho+ri]; if(v>=thresh){ if(!(found&4095) && stop_now()) return stop_error(L); lua_newtable(L);
        lua_pushnumber(L,(ri*rho_res)-diag); lua_setfield(L,-2,"rho"); lua_pushnumber(L,t*theta_res); lua_setfield(L,-2,"theta"); lua_pushinteger(L,v); lua_setfield(L,-2,"votes"); lua_rawseti(L,-2,++found); } }
    return 1;
}
static int l_cv_match_template_map(lua_State *L){ /* cv.match_template_map(img,tpl) → ảnh XÁM response NCC (255=khớp nhất), kích thước (W-tw+1)x(H-th+1). Dùng với cv.min_max_loc. */
    Img *im=check_img(L,1),*tpl=check_img(L,2); if(img_none(im) || img_none(tpl)) return cv_freed_err(L);
    int w=im->w,h=im->h,tw=tpl->w,th=tpl->h;
    if(tw>w||th>h){ lua_pushnil(L); lua_pushstring(L,"cv.match_template_map: mẫu lớn hơn ảnh"); return 2; }
    int rw=w-tw+1,rh=h-th+1; if(img_check_dims(L,rw,rh)) return 2;
    unsigned char *dst=img_create(L,rw,rh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.match_template_map: hết bộ nhớ"); return 2; }
    size_t tn=(size_t)tw*th; float *g=(float*)lua_newuserdatauv(L,sizeof(float)*((size_t)w*h+tn+(size_t)rw*rh),0), *tg=g+(size_t)w*h, *num=tg+tn;
    uint64_t *cs=(uint64_t*)lua_newuserdatauv(L,sizeof(uint64_t)*2*(size_t)w,0), *cq=cs+w; memset(cs,0,sizeof(uint64_t)*2*(size_t)w);
    const unsigned char *sp=im->rgba, *tp=tpl->rgba; double tmean=0, tvar=0;
    for(size_t i=0;i<tn;i++) tmean+=CVX_LUM1000(tp+4*i)/1000.0;
    tmean/=(double)tn; for(size_t i=0;i<tn;i++){ double v=CVX_LUM1000(tp+4*i)/1000.0-tmean; tg[i]=(float)v; tvar+=v*v; }
    for(size_t i=0;i<(size_t)w*h;i++) g[i]=(float)(CVX_LUM1000(sp+4*i)/1000.0);
    int rc=shp_correlate(g,w,h,tg,tw,th,stop_now,num);                       /* mẫu đã trừ trung bình: đây chính là tử số của NCC */
    if(rc==2) return stop_error(L);
    if(rc) return luaL_error(L,"cv.match_template_map: hết bộ nhớ");
    double tnorm=sqrt(tvar);
    for(int y=0;y<h;y++){                                                    /* phương sai cửa sổ: tổng số nguyên trượt, đúng tuyệt đối (vùng phẳng ra đúng 0) */
        CVX_TICK(L,y);
        for(int x=0;x<w;x++){ uint64_t v=(uint64_t)CVX_LUM1000(sp+((size_t)y*w+x)*4); cs[x]+=v; cq[x]+=v*v; if(y>=th){ v=(uint64_t)CVX_LUM1000(sp+((size_t)(y-th)*w+x)*4); cs[x]-=v; cq[x]-=v*v; } }
        if(y<th-1) continue;
        uint64_t a=0,q=0; int ry=y-th+1;
        for(int x=0;x<w;x++){
            a+=cs[x]; q+=cq[x]; if(x>=tw){ a-=cs[x-tw]; q-=cq[x-tw]; }
            if(x<tw-1) continue;
            int rx=x-tw+1; double svar=(double)((unsigned __int128)q*tn-(unsigned __int128)a*a)/((double)tn*1e6), denom=tnorm*sqrt(svar), ncc=denom<1e-9?0.0:num[(size_t)ry*rw+rx]/denom;
            int v=cvx_clampi((int)((ncc*0.5+0.5)*255.0+0.5),0,255); unsigned char *d=dst+((size_t)ry*rw+rx)*4; d[0]=d[1]=d[2]=(unsigned char)v; d[3]=255;
        }
    }
    lua_pop(L,2); return 1;
}
static int l_cv_warp_perspective(lua_State *L){ /* cv.warp_perspective(img,M,out_w,out_h) M={h11..h33} 3x3 THUẬN (row-major) → ảnh mới (map ngược + bilinear) */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L); luaL_checktype(L,2,LUA_TTABLE);
    double m[9]; for(int i=0;i<9;i++){ lua_rawgeti(L,2,i+1); m[i]=lua_tonumber(L,-1); lua_pop(L,1); luaL_argcheck(L,isfinite(m[i]),2,"ma trận phải gồm số hữu hạn"); }
    lua_Integer ow=luaL_optinteger(L,3,im->w),oh=luaL_optinteger(L,4,im->h); if(img_check_dims(L,ow,oh)) return 2;
    /* nghịch đảo 3x3 qua phụ hợp/định thức */
    double c00=m[4]*m[8]-m[5]*m[7], c01=m[5]*m[6]-m[3]*m[8], c02=m[3]*m[7]-m[4]*m[6];
    double det=m[0]*c00+m[1]*c01+m[2]*c02;
    if(fabs(det)<1e-12){ lua_pushnil(L); lua_pushstring(L,"cv.warp_perspective: ma trận suy biến"); return 2; }
    double invdet=1.0/det;
    double iv[9];
    iv[0]=c00*invdet;                    iv[1]=(m[2]*m[7]-m[1]*m[8])*invdet; iv[2]=(m[1]*m[5]-m[2]*m[4])*invdet;
    iv[3]=c01*invdet;                    iv[4]=(m[0]*m[8]-m[2]*m[6])*invdet; iv[5]=(m[2]*m[3]-m[0]*m[5])*invdet;
    iv[6]=c02*invdet;                    iv[7]=(m[1]*m[6]-m[0]*m[7])*invdet; iv[8]=(m[0]*m[4]-m[1]*m[3])*invdet;
    int w=im->w,h=im->h, made; const unsigned char *src=img_blend(L,im,&made); unsigned char *dst=img_create(L,(int)ow,(int)oh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.warp_perspective: hết bộ nhớ"); return 2; }
    memset(dst,0,(size_t)ow*oh*4);
    for(int y=0;y<oh;y++) for(int x=0;x<ow;x++){
        if(!x) CVX_TICK(L,y);
        double sw=iv[6]*x+iv[7]*y+iv[8];
        if(fabs(sw)<1e-12) continue;
        double sx=(iv[0]*x+iv[1]*y+iv[2])/sw, sy=(iv[3]*x+iv[4]*y+iv[5])/sw;
        if(!(sx>=0 && sy>=0 && sx<=w-1 && sy<=h-1)) continue;
        cvx_sample_bilinear(src,w,h,sx,sy,dst+((size_t)y*ow+x)*4);
    }
    if(made) px_unmultiply(dst,(int)ow,(int)oh);
    return 1;
}
/* erode/dilate rect: min/max per channel including opacity (as morphology_ex). Odd ksize in [1,99]. */
static int cvx_morph_rect(lua_State *L, int dilate){
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    int ksize=(int)luaL_optinteger(L,2,3);
    if(ksize<1||ksize>99||(ksize%2)==0){ lua_pushnil(L); lua_pushstring(L,"cv: ksize phải lẻ trong [1,99]"); return 2; }
    int w=im->w,h=im->h,r=ksize/2,made; const unsigned char *s=img_blend(L,im,&made);
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv: hết bộ nhớ"); return 2; }
    unsigned char *tmp=(unsigned char*)lua_newuserdatauv(L,(size_t)w*h*4,0); size_t row=(size_t)w*4;                                   /* tách hàng rồi cột: kết quả như quét cả ô vuông */
    for(int y=0;y<h;y++){
        CVX_TICK(L,y);
        for(int x=0;x<w;x++) for(int c=0;c<4;c++){ int a=x-r<0?0:x-r, b=x+r>=w?w-1:x+r; const unsigned char *p=s+(size_t)y*row+c; int v=p[4*a]; for(int t=a+1;t<=b;t++){ int q=p[4*t]; if(dilate?q>v:q<v) v=q; } tmp[(size_t)y*row+4*(size_t)x+c]=(unsigned char)v; }
    }
    for(int y=0;y<h;y++){
        CVX_TICK(L,y);
        int a=y-r<0?0:y-r, b=y+r>=h?h-1:y+r; unsigned char *d=dst+(size_t)y*row; memcpy(d,tmp+(size_t)a*row,row);
        for(int t=a+1;t<=b;t++){ const unsigned char *q=tmp+(size_t)t*row; for(size_t i=0;i<row;i++) if(dilate?q[i]>d[i]:q[i]<d[i]) d[i]=q[i]; }
    }
    if(made) px_unmultiply(dst,w,h);
    lua_pop(L,1); check_img(L,-1)->dark_fg=im->dark_fg; return 1;
}
static int l_cv_erode(lua_State *L){ return cvx_morph_rect(L,0); }   /* cv.erode(img[,ksize=3]) */
static int l_cv_dilate(lua_State *L){ return cvx_morph_rect(L,1); }  /* cv.dilate(img[,ksize=3]) */
static int l_cv_hough_circles(lua_State *L){ /* cv.hough_circles(img,min_r,max_r,threshold[,r_step=1]) → {{x=,y=,r=,votes=},...} (1-based; cạnh=lum>=128) */
    Img *im=check_img(L,1); if(img_none(im)) return cv_freed_err(L);
    int min_r=(int)luaL_checkinteger(L,2), max_r=(int)luaL_checkinteger(L,3), thresh=(int)luaL_checkinteger(L,4);
    int r_step=(int)luaL_optinteger(L,5,1);
    if(min_r<1||max_r<min_r||r_step<1){ lua_pushnil(L); lua_pushstring(L,"cv.hough_circles: bán kính không hợp lệ"); return 2; }
    int w=im->w,h=im->h; if(max_r>w+h) max_r=w+h;                               /* lớn hơn nữa thì không tâm nào nằm trong ảnh */
    if(min_r>max_r){ lua_newtable(L); return 1; }
    int nr=(max_r-min_r)/r_step+1;
    if((int64_t)w*h*nr > 12000000){ lua_pushnil(L); lua_pushstring(L,"cv.hough_circles: không gian tích luỹ quá lớn"); return 2; }
    int *acc=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)w*h*nr,0); memset(acc,0,sizeof(int)*(size_t)w*h*nr);
    const unsigned char *s=im->rgba;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        if(!(x&63) && stop_now()) return stop_error(L);
        int lum=(s[((size_t)y*w+x)*4]*299+s[((size_t)y*w+x)*4+1]*587+s[((size_t)y*w+x)*4+2]*114)/1000;
        if(lum<128) continue;
        for(int ri=0;ri<nr;ri++){ int r=min_r+ri*r_step; int steps=(int)(2*M_PI*r); if(steps<8)steps=8;
            for(int t=0;t<steps;t++){ if((t&0xFFFFF)==0xFFFFF && stop_now()) return stop_error(L); double th=(2*M_PI*t)/steps; int a=(int)(x-r*cos(th)+0.5), b=(int)(y-r*sin(th)+0.5);
                if(a<0||a>=w||b<0||b>=h) continue;
                acc[((size_t)b*w+a)*nr+ri]++; } }
    }
    lua_newtable(L); int found=0;
    for(int b=0;b<h;b++) for(int a=0;a<w;a++) for(int ri=0;ri<nr;ri++){ int v=acc[((size_t)b*w+a)*nr+ri];
        if(v>=thresh){ lua_newtable(L);
            lua_pushinteger(L,a+1); lua_setfield(L,-2,"x"); lua_pushinteger(L,b+1); lua_setfield(L,-2,"y");
            lua_pushinteger(L,min_r+ri*r_step); lua_setfield(L,-2,"r"); lua_pushinteger(L,v); lua_setfield(L,-2,"votes");
            lua_rawseti(L,-2,++found); } }
    return 1;
}

/* ---------- color (thuần C — ghép/tách/so màu 0xRRGGBB) ---------- */
static int clamp_byte(lua_Integer v){ return v<0?0:(v>255?255:(int)v); }
static int l_color_rgb(lua_State *L){   /* rgb(r,g,b) → số nguyên 0xRRGGBB */
    int r=clamp_byte(luaL_checkinteger(L,1));
    int g=clamp_byte(luaL_checkinteger(L,2));
    int b=clamp_byte(luaL_checkinteger(L,3));
    lua_pushinteger(L, (lua_Integer)((r<<16)|(g<<8)|b));
    return 1;
}
static int l_color_explode(lua_State *L){   /* explode(c) → r,g,b */
    lua_Integer c = luaL_checkinteger(L,1);
    lua_pushinteger(L, (c>>16)&0xff);
    lua_pushinteger(L, (c>>8)&0xff);
    lua_pushinteger(L, c&0xff);
    return 3;
}
static int l_color_distance(lua_State *L){  /* distance(c1,c2) → chênh lệch kênh LỚN NHẤT (0..255) */
    lua_Integer a = luaL_checkinteger(L,1), b = luaL_checkinteger(L,2);
    int dr = ((a>>16)&0xff) - ((b>>16)&0xff); if(dr<0) dr=-dr;
    int dg = ((a>>8)&0xff)  - ((b>>8)&0xff);  if(dg<0) dg=-dg;
    int db = (a&0xff)       - (b&0xff);       if(db<0) db=-db;
    int m = dr>dg?dr:dg; if(db>m) m=db;
    lua_pushinteger(L, m);
    return 1;
}
static int l_color_similar(lua_State *L){   /* similar(c1,c2 [,tol]) → bool (chênh mỗi kênh <= tol) */
    lua_Integer a = luaL_checkinteger(L,1), b = luaL_checkinteger(L,2);
    lua_Integer tol = luaL_optinteger(L,3,0); if(tol<0) tol=0;
    int dr = ((a>>16)&0xff) - ((b>>16)&0xff); if(dr<0) dr=-dr;
    int dg = ((a>>8)&0xff)  - ((b>>8)&0xff);  if(dg<0) dg=-dg;
    int db = (a&0xff)       - (b&0xff);       if(db<0) db=-db;
    lua_pushboolean(L, dr<=tol && dg<=tol && db<=tol);
    return 1;
}
static int l_color_red(lua_State *L){   lua_pushinteger(L,(luaL_checkinteger(L,1)>>16)&0xff); return 1; }
static int l_color_green(lua_State *L){ lua_pushinteger(L,(luaL_checkinteger(L,1)>>8)&0xff);  return 1; }
static int l_color_blue(lua_State *L){  lua_pushinteger(L, luaL_checkinteger(L,1)&0xff);      return 1; }
static int l_color_gray(lua_State *L){  /* độ xám luminance ITU-R BT.601 (0..255) */
    lua_Integer c = luaL_checkinteger(L,1);
    int r=(c>>16)&0xff, g=(c>>8)&0xff, b=c&0xff;
    lua_pushinteger(L, (lua_Integer)(0.299*r + 0.587*g + 0.114*b + 0.5));
    return 1;
}
static int l_color_hex(lua_State *L){   /* hex(c) → "RRGGBB" (hoa) */
    lua_Integer c = luaL_checkinteger(L,1) & 0xFFFFFF;
    char buf[7]; snprintf(buf,sizeof buf,"%06X",(unsigned)c);
    lua_pushstring(L,buf); return 1;
}
static int l_color_from_hex(lua_State *L){  /* from_hex("RRGGBB"|"#RRGGBB"|"0xRRGGBB") → số nguyên; sai → nil,err */
    const char *s = luaL_checkstring(L,1);
    if(s[0]=='#') s++;
    else if(s[0]=='0' && (s[1]=='x'||s[1]=='X')) s+=2;
    if(strlen(s)!=6){ lua_pushnil(L); lua_pushstring(L,"color.from_hex: cần 6 ký tự hex"); return 2; }
    unsigned v=0;
    for(int i=0;i<6;i++){
        char ch=s[i]; int d;
        if(ch>='0'&&ch<='9') d=ch-'0';
        else if(ch>='a'&&ch<='f') d=ch-'a'+10;
        else if(ch>='A'&&ch<='F') d=ch-'A'+10;
        else { lua_pushnil(L); lua_pushstring(L,"color.from_hex: ký tự hex không hợp lệ"); return 2; }
        v=(v<<4)|(unsigned)d;
    }
    lua_pushinteger(L,(lua_Integer)v); return 1;
}

/* ---------- utils mở rộng: ngẫu nhiên an toàn ---------- */
#define RANDOM_MAX_BYTES (1u<<20)   /* trần 1 MiB cho random_bytes */
static int l_utils_random_bytes(lua_State *L){
    lua_Integer n = luaL_checkinteger(L,1);
    if(n < 0){ lua_pushnil(L); lua_pushstring(L,"utils.random_bytes: n phải >= 0"); return 2; }
    if((size_t)n > RANDOM_MAX_BYTES){ lua_pushnil(L); lua_pushstring(L,"utils.random_bytes: vượt 1 MiB"); return 2; }
    luaL_Buffer B;
    char *p = luaL_buffinitsize(L,&B,(size_t)n);   /* vùng ghi do Lua quản lý (không rò) */
    if(n > 0) moc_host_random((unsigned char*)p,(size_t)n);
    luaL_pushresultsize(&B,(size_t)n);
    return 1;
}
static int l_utils_gen_uuid(lua_State *L){   /* UUID v4 (RFC 4122) dạng chuỗi 36 ký tự, chữ hoa như bản gốc */
    unsigned char b[16];
    moc_host_random(b,sizeof b);
    b[6] = (unsigned char)((b[6] & 0x0f) | 0x40);   /* version 4 */
    b[8] = (unsigned char)((b[8] & 0x3f) | 0x80);   /* variant 10x */
    static const char *hex = "0123456789ABCDEF";
    char out[37]; int o = 0;
    for(int i=0;i<16;i++){
        if(i==4||i==6||i==8||i==10) out[o++]='-';
        out[o++]=hex[b[i]>>4]; out[o++]=hex[b[i]&0x0f];
    }
    out[o]=0;
    lua_pushlstring(L,out,36);
    return 1;
}

static void reg(lua_State *L, const char *ns, const luaL_Reg *fns){
    lua_newtable(L); luaL_setfuncs(L,fns,0); lua_setglobal(L,ns);
}
/* Hook engine: đếm lệnh (MOC_HOOK_COUNT) — và thêm mỗi lời gọi hàm sau khi Dừng/exit/restart (ctl_escalate):
   pcall/coroutine không giữ được script sống quá lời gọi hàm kế tiếp (R13-02). */
static void hook(lua_State *L, lua_Debug *ar){
    if(ar->event == LUA_HOOKCALL && (g_ctl_req || stop_now())){
        /* handler bọc của xpcall: để nó chạy (trả nguyên lỗi) thay vì ném trước thân — chặn đệ quy (R14-03) */
        if(lua_getinfo(L, "f", ar)){
            int msgh = lua_tocfunction(L, -1) == ctl_msgh;
            lua_pop(L, 1);
            if(msgh) return;
        }
    }
    ctl_check(L);
    if(g_dict_left){                               /* proc_dict_run: đếm lệnh, không tạm dừng khi đang giữ khoá kho */
        if(ar->event == LUA_HOOKCOUNT && g_dict_left > 0 && (g_dict_left -= MOC_HOOK_COUNT) == 0){
            g_dict_left = -1;
            /* như ctl_escalate: thêm móc ở MỖI lời gọi -> lỗi ném ngoài pcall mà mã dùng để nuốt lỗi */
            if(lua_gethook(L)) lua_sethook(L, hook, LUA_MASKCOUNT|LUA_MASKCALL, MOC_HOOK_COUNT);
        }
        if(g_dict_left < 0) luaL_error(L, "proc_dict_run: vượt giới hạn số lệnh");
        return;
    }
    if(__atomic_load_n(&moc_lock_wanted, __ATOMIC_RELAXED)) moc_lock_tick(L);
    pause_point(L);
}

/* ---------- tính năng host iOS (qr/contacts/camera/photos/webview) — WEAK, degrade gọn ---------- */
static int l_utils_qr_encode(lua_State *L){
    const char *txt = luaL_checkstring(L,1);
    lua_Integer scale = luaL_optinteger(L,2,6);
    if(scale < 1 || scale > 64){ lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: scale phải 1..64"); return 2; }
    if(!moc_host_qr_encode){ lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: không khả dụng (chỉ iOS/CoreImage)"); return 2; }
    Img *im = img_new(L);                                                  /* created first so __gc owns the host buffer on later errors */
    int w=0,h=0; unsigned char *rgba=NULL;
    if(moc_host_qr_encode(txt,(int)scale,&w,&h,&rgba) || !rgba){ lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: tạo mã QR thất bại"); return 2; }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: kích thước không hợp lệ"); return 2; }
    size_t n=(size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: vượt ngân sách ảnh"); return 2; }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n; moc_native_grew(L,n); px_unmultiply(rgba,w,h);
    return 1;
}
/* (JSON: mảng {family, given, phones[], emails[]}) -> true | false, lỗi */
static int l_hb_contacts(lua_State *L){
    const char *list = luaL_checkstring(L,1); char err[256] = "";
    { int g = perm_gate(L,"contacts","utils.add_contacts"); if(g){ lua_pushboolean(L,0); lua_replace(L,-g-1); return g; } }   /* Permission Manager: chặn sớm nếu bị từ chối */
    if(!moc_host_contacts_add){ lua_pushboolean(L,0); lua_pushliteral(L,"utils.add_contacts: không khả dụng (chỉ iOS, cần quyền Contacts)"); return 2; }
    if(moc_host_contacts_add(list,err,sizeof err)){ lua_pushboolean(L,0); lua_pushstring(L, err[0]?err:"utils.add_contacts: thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
}
/* utils.qr_encode(text, { size, fill_color, shadow_color }): the host gives the cells at scale 1 with one empty cell around them. As measured on the original: no empty border, cells of floor(size / count)
   pixels in the middle of a clear picture; the shadow is the same shape moved right and down by round(size / 64) pixels and blurred (Gauss, sigma 2, cut at 4 pixels), under the cells. */
static int l_hb_qr(lua_State *L){
    const char *txt = luaL_checkstring(L,1); lua_Integer want = luaL_checkinteger(L,2); uint32_t fill = (uint32_t)luaL_checkinteger(L,3), shade = (uint32_t)luaL_checkinteger(L,4);
    if(!moc_host_qr_encode){ lua_pushnil(L); lua_pushliteral(L,"utils.qr_encode: không khả dụng (chỉ iOS/CoreImage)"); return 2; }
    OwnBox *ob = ownbox_new(L); int w = 0, h = 0; unsigned char *m = NULL;
    if(moc_host_qr_encode(txt,1,&w,&h,&m) || !m || w <= 2 || h != w || want < w - 2){ free(m); lua_pushnil(L); lua_pushliteral(L,"image.gen_qrcode: failed to render qr image."); return 2; }
    ob->p = m; int n = w - 2;
    if(want > 8192 || g_img_native_bytes + (size_t)want * (size_t)want * 4u > IMG_RUN_BUDGET){ lua_pushnil(L); lua_pushliteral(L,"utils.qr_encode: vượt ngân sách ảnh"); return 2; }
    int size = (int)want, cell = size / n, off = (size - n * cell) / 2; size_t bytes = (size_t)size * (size_t)size * 4u;
    Img *im = img_new(L); unsigned char *px = (unsigned char*)calloc(1,bytes); if(!px) return luaL_error(L,"utils.qr_encode: hết bộ nhớ");
    im->w = im->h = size; im->rgba = px; im->accounted = bytes; g_img_native_bytes += bytes; moc_native_grew(L,bytes);
#define QR_ON(x,y) ((x)>=off && (y)>=off && (x)<off+n*cell && (y)<off+n*cell && m[((size_t)(((y)-off)/cell+1)*(size_t)w+(size_t)(((x)-off)/cell+1))*4u]<128)
    if(shade >> 24){                                                         /* across, then down */
        int by = (size + 32) / 64; float k[5], sum = 0, *t = (float*)malloc(sizeof(float)*(size_t)size*(size_t)size); if(!t) return luaL_error(L,"utils.qr_encode: hết bộ nhớ");
        for(int i=0;i<5;i++){ k[i] = (float)exp(-i*i/8.0); sum += i?2*k[i]:k[i]; }
        for(int y=0;y<size;y++){ if(!(y&63) && stop_now()){ free(t); return stop_error(L); } for(int x=0;x<size;x++){ float v = 0; for(int i=-4;i<=4;i++) if(x+i>=0 && x+i<size && QR_ON(x+i-by,y-by)) v += k[abs(i)]; t[(size_t)y*(size_t)size+(size_t)x] = v/sum; } }
        double a = (shade >> 24) / 255.0 * ((fill >> 24) / 255.0);
        for(int y=0;y<size;y++){ if(!(y&63) && stop_now()){ free(t); return stop_error(L); } for(int x=0;x<size;x++){ float v = 0; for(int i=-4;i<=4;i++) if(y+i>=0 && y+i<size) v += k[abs(i)]*t[(size_t)(y+i)*(size_t)size+(size_t)x]; int q = (int)(v/sum*a*255+.5); if(q > 0){ unsigned char *p = px+((size_t)y*(size_t)size+(size_t)x)*4u; p[0]=(unsigned char)(shade>>16); p[1]=(unsigned char)(shade>>8); p[2]=(unsigned char)shade; p[3]=(unsigned char)(q>255?255:q); } } }
        free(t);
    }
    int top = (int)(fill >> 24); if(top) for(int y=off;y<off+n*cell;y++) for(int x=off;x<off+n*cell;x++) if(QR_ON(x,y)){
        unsigned char *p = px+((size_t)y*(size_t)size+(size_t)x)*4u; const unsigned char f[3] = {(unsigned char)(fill>>16),(unsigned char)(fill>>8),(unsigned char)fill}; int under = p[3], all = top*255+under*(255-top);
        for(int c=0;c<3;c++) p[c] = (unsigned char)((f[c]*top*255+p[c]*under*(255-top)+all/2)/all);
        p[3] = (unsigned char)((all+127)/255); }
#undef QR_ON
    free(ob->p); ob->p = NULL; return 1;
}
static int l_utils_remove_all_contacts(lua_State *L){
    { int g = perm_gate(L,"contacts","utils.remove_all_contacts"); if(g) return g; }
    if(!moc_host_contacts_remove_all){ lua_pushnil(L); lua_pushstring(L,"utils.remove_all_contacts: không khả dụng (chỉ iOS, cần quyền Contacts)"); return 2; }
    char err[256]; err[0]=0;
    if(moc_host_contacts_remove_all(err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"utils.remove_all_contacts: thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_utils_open_code_scanner(lua_State *L){
    (void)L;
    { int g = perm_gate(L,"camera","utils.open_code_scanner"); if(g) return g; }
    if(!moc_host_code_scanner){ lua_pushnil(L); lua_pushstring(L,"utils.open_code_scanner: không khả dụng (chỉ iOS, cần quyền Camera)"); return 2; }
    char out[4096]; out[0]=0; char err[256]; err[0]=0;
    if(moc_host_code_scanner(1,out,sizeof out,err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"utils.open_code_scanner: thất bại/hủy"); return 2; }
    lua_pushstring(L,out); return 1;   /* chuỗi mã quét được */
}
static int l_utils_close_code_scanner(lua_State *L){
    if(!moc_host_code_scanner){ lua_pushboolean(L,0); return 1; }
    char err[256]; err[0]=0;
    int rc = moc_host_code_scanner(0,NULL,0,err,sizeof err);   /* đóng */
    lua_pushboolean(L, rc==0); return 1;   /* phản ánh kết quả host, không luôn true */
}
static int l_utils_video_to_album(lua_State *L){
    const char *path = luaL_checkstring(L,1);
    { int g = perm_gate(L,"photos_add","utils.video_to_album"); if(g) return g; }  /* chỉ THÊM vào album -> addOnly, không xin readWrite thừa */
    if(!moc_host_video_to_album){ lua_pushnil(L); lua_pushstring(L,"utils.video_to_album: không khả dụng (chỉ iOS, cần quyền Photos)"); return 2; }
    char err[256]; err[0]=0;
    char pm[MOC_PATH_MAX];
    if(moc_host_video_to_album(moc_fs_readable(path,pm),err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"utils.video_to_album: thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
}
/* webview.* — overlay WKWebView (host iOS). Trả id (show) / chuỗi (eval) / bool.
   Sở hữu theo LẦN CHẠY: webview do script tạo bị huỷ khi script kết thúc (ok/lỗi/dừng) — không để overlay mồ côi
   tích tụ qua các lần chạy (review Codex R3-05). Tối đa MOC_MAXWV webview sống cùng lúc. */
#define MOC_MAXWV 64
static int gWv[MOC_MAXWV]; static int gWvN = 0;
static void wv_forget(int id){ for(int i=0;i<gWvN;i++) if(gWv[i]==id){ gWv[i]=gWv[--gWvN]; return; } }
static void wv_teardown(void){
    if(moc_host_webview){ char e[64]; for(int i=0;i<gWvN;i++){ e[0]=0; moc_host_webview(6,gWv[i],NULL,0,0,0,0,0,NULL,0,e,sizeof e); } }
    gWvN = 0;
}
/* Options of webview.show: pixels of the upright screen, whatever screen.init says (recorded: the place is the same after screen.init(1)); the radius of the corners is in points. */
static int l_webview_layout(lua_State *L){
    double sw=0,sh=0,k=1;
    if(moc_host_screen_size(&sw,&sh)) return luaL_error(L,"webview: thiếu kích thước màn hình");
    if(moc_host_device_num("screen_scale",&k) || !(k>0)) k=1;
    const char *keys[]={"x","y","width","height","level","alpha","corner_radius","animation_duration","rotate"};
    double v[]={0,0,sw,sh,1100,1,0,0,0};
    for(int i=0;i<9;i++){
        lua_getfield(L,1,keys[i]); v[i]=luaL_optnumber(L,-1,v[i]); lua_pop(L,1);
        if(!isfinite(v[i]) || fabs(v[i])>1e12) return luaL_error(L,"webview: %s không hợp lệ",keys[i]);
    }
    if(v[2]<0 || v[3]<0 || v[5]<0 || v[5]>1 || v[6]<0 || v[7]<0 ||
       v[8]<0 || v[8]>270 || fmod(v[8],90)!=0) return luaL_error(L,"webview: thông số không hợp lệ");
    for(int i=0;i<4;i++) v[i]/=k;
    lua_newtable(L);
    for(int i=0;i<9;i++){ lua_pushnumber(L,v[i]); lua_setfield(L,-2,keys[i]); }
    const char *flags[]={"opaque","ignores_hit","can_drag"};
    for(int i=0;i<3;i++){
        lua_getfield(L,1,flags[i]); int on=lua_isnil(L,-1)?i==0:lua_toboolean(L,-1); lua_pop(L,1);
        lua_pushboolean(L,on); lua_setfield(L,-2,flags[i]);
    }
    return 1;
}
static int l_webview_show(lua_State *L){
    const char *s = luaL_checkstring(L,1);
    int is_html = lua_toboolean(L,2);
    double x=luaL_optnumber(L,3,0), y=luaL_optnumber(L,4,0), w=luaL_optnumber(L,5,0), h=luaL_optnumber(L,6,0);
    if(!moc_host_webview){ lua_pushnil(L); lua_pushstring(L,"webview.show: không khả dụng (chỉ iOS)"); return 2; }
    char err[256]; err[0]=0;
    if(gClosing){ lua_pushnil(L); lua_pushstring(L,"webview.show: script đang kết thúc"); return 2; }
    if(gWvN >= MOC_MAXWV){ lua_pushnil(L); lua_pushfstring(L,"webview.show: tối đa %d webview cùng lúc — destroy bớt", MOC_MAXWV); return 2; }
    int id = moc_host_webview(1,0,s,is_html,x,y,w,h,NULL,0,err,sizeof err);
    if(id < 0){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"webview.show: thất bại"); return 2; }
    gWv[gWvN++] = id;
    lua_pushinteger(L,id); return 1;
}
static int l_webview_op(lua_State *L, int op){
    lua_Integer id64 = luaL_checkinteger(L,1);
    if(id64 < 0 || id64 > INT_MAX){ lua_pushnil(L); lua_pushstring(L,"webview: id không hợp lệ"); return 2; }
    int id = (int)id64;
    if(!moc_host_webview){ lua_pushnil(L); lua_pushstring(L,"webview: không khả dụng (chỉ iOS)"); return 2; }
    char err[256]; err[0]=0;
    double a=0,b=0,c=0,d=0; const char *s=NULL;
    if(op==3 && lua_gettop(L)==1) op=7;
    else if(op==3){
        a=luaL_checknumber(L,2); b=luaL_checknumber(L,3); c=luaL_checknumber(L,4); d=luaL_checknumber(L,5);
        s=luaL_optstring(L,6,NULL);
    }
    OwnBox *box = NULL; size_t bufcap = 0;
    if(op==7){
        box=ownbox_new(L); bufcap=512; box->p=calloc(1,bufcap);
        if(!box->p) return luaL_error(L,"webview: hết bộ nhớ");
    }
    int rc = moc_host_webview(op,id,s,0,a,b,c,d, box?box->p:NULL, bufcap, err,sizeof err);
    if(rc != 0){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"webview: thất bại"); return 2; }
    if(box){ ownbox_push(L,box,strlen(box->p)); return 1; }
    if(op==6) wv_forget(id);
    lua_pushboolean(L,1); return 1;
}
typedef struct {
    NetJob base;
    int id,rc;
    char err[256],out[65536],js[];
} WebEval;
static void web_eval_worker(NetJob *base){
    WebEval *j=(WebEval *)base;
    if(net_cancelled(base)) return;
    j->rc=moc_host_webview(2,j->id,j->js,0,0,0,0,0,j->out,sizeof j->out,j->err,sizeof j->err);
}
static int l_webview_eval(lua_State *L){
    if(lua_isuserdata(L,1)){
        NetJob *base=net_check(L,1);
        if(base->work!=web_eval_worker || !net_finished(base)) return luaL_error(L,"webview.eval: chưa có kết quả");
        WebEval *j=(WebEval *)base;
        if(j->rc){ lua_pushnil(L); lua_pushstring(L,j->err[0]?j->err:"webview.eval: thất bại"); return 2; }
        lua_pushstring(L,j->out); return 1;
    }
    if(!moc_host_webview){ lua_pushnil(L); lua_pushliteral(L,"webview: không khả dụng (chỉ iOS)"); return 2; }
    lua_Integer id=luaL_checkinteger(L,1);
    size_t n; const char *js=luaL_checklstring(L,2,&n);
    if(id<0 || id>INT_MAX || n>=SIZE_MAX-sizeof(WebEval)) return luaL_error(L,"webview.eval: tham số không hợp lệ");
    WebEval *j=(WebEval *)net_new(L,sizeof *j+n+1);
    j->id=(int)id; memcpy(j->js,js,n+1);
    return net_start(L,&j->base,web_eval_worker);
}
static int l_webview_frame(lua_State *L){ return l_webview_op(L,3); }
static int l_webview_hide(lua_State *L){ return l_webview_op(L,4); }
static int l_webview_destroy(lua_State *L){ return l_webview_op(L,6); }

#include "HostExtras.h"
#include "TensorCore.h"
#include "FeatureCore.h"
#include "ModelBridge.h"
#include "OrtBridge.h"
/* plist.* + string.compare_version tách khỏi PRELUDE: engine và bộ dựng XUI (moc_xui_document) cùng nạp. Chạy TRƯỚC PRELUDE. */
static const char *SHARED_LUA =
 /* plist: property list TOÀN DIỆN — XML + binary (bplist00), 2 chiều.
    encode(v[,fmt]): fmt=nil/'xml' -> XML; fmt='binary'/'bin' -> plist.encode_binary (bplist00).
      Kiểu: nil/bool/integer/real/string/table(array|dict khoá-chuỗi) + wrapper data/date/uid.
    decode(s[,opts]): tự nhận XML hay bplist00. opts.typed=true -> trả wrapper cho data/date/uid
      (để round-trip); mặc định data->byte, date->chuỗi ISO UTC, uid->số.
    Wrapper: plist.data(bytes), plist.date(secs2001|ISO), plist.uid(n); plist.is_wrapped/wrap_tag.
    Round-trip: decode(x,{typed=true}) rồi encode(...,'binary'|'xml') bảo toàn kiểu/giá trị.
    read(path[,opts]) / write(path,v[,fmt]). Khoá dict phải là chuỗi; phát hiện tham chiếu vòng. */
 "plist = plist or {}\n"
 "do\n"
 /* ---- wrapper kiểu dữ liệu: data/date/uid (để encode phát ra <data>/<date>/uid + round-trip) ---- */
 "  local PLMT = {}\n"
 "  local function mkwrap(tag, val) return setmetatable({tag=tag, val=val}, PLMT) end\n"
 "  function plist.data(s) if type(s) ~= 'string' then error('plist.data: cần chuỗi byte') end return mkwrap('data', s) end\n"
 "  function plist.date(x)\n"
 "    local t = type(x)\n"
 "    if t ~= 'number' and t ~= 'string' then error('plist.date: cần số (giây từ 2001 UTC) hoặc chuỗi ISO 8601') end\n"
 "    return mkwrap('date', x) end\n"
 "  function plist.uid(n) local i = math.tointeger(n) if not i or i < 0 then error('plist.uid: cần số nguyên không âm') end return mkwrap('uid', i) end\n"
 "  function plist.is_wrapped(v) return getmetatable(v) == PLMT end\n"
 "  function plist.wrap_tag(v) if getmetatable(v) == PLMT then return v.tag end return nil end\n"
 "  plist._PLMT = PLMT\n"
 /* Mảng RỖNG không phân biệt được với từ điển rỗng trong Lua: đọc typed gắn metatable này, encode phát ra <array>. */
 "  local PL = plist PL.array_mt = {__name = 'plist.array'}\n"                /* Lua/compat/std.lua puts json.array_mt here: lists of plist.load are lists for json.encode, as in the original */
 "  local function isarr(t, n, cnt) local m = getmetatable(t) return cnt == n and (n > 0 or m == PL.array_mt or (m ~= nil and json and m == json.array_mt)) end\n"
 /* days_from_civil (Howard Hinnant) + ISO 8601 UTC -> giây kể từ 2001-01-01 (thuần số nguyên, không lệ thuộc timezone) */
 "  local function days_from_civil(y, m, d)\n"
 "    if m <= 2 then y = y - 1 end\n"
 "    local era = ((y >= 0) and y or (y - 399)) // 400\n"
 "    local yoe = y - era * 400\n"
 "    local mp = (m > 2) and (m - 3) or (m + 9)\n"
 "    local doy = (153 * mp + 2) // 5 + d - 1\n"
 "    local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy\n"
 "    return era * 146097 + doe - 719468\n"
 "  end\n"
 "  local function iso_to_secs2001(str)\n"
 "    local Y, Mo, D, H, Mi, S = str:match('^(%d%d%d%d)-(%d%d)-(%d%d)[T ](%d%d):(%d%d):(%d%d)')\n"
 "    if not Y then return nil end\n"
 "    local days = days_from_civil(tonumber(Y), tonumber(Mo), tonumber(D))\n"
 "    return days * 86400 + tonumber(H) * 3600 + tonumber(Mi) * 60 + tonumber(S) - 978307200\n"
 "  end\n"
 "  local function wtag(v) if getmetatable(v) == PLMT then return v.tag end return nil end\n"
 "  local function xesc(s)\n"
 "    if not utf8.len(s) or s:find('[%z\\1-\\8\\11\\12\\14-\\31]') or s:find('\\xEF\\xBF[\\xBE\\xBF]') then error('plist: chuỗi có ký tự XML không ghi được (dùng plist.data)') end\n"
 "    return (s:gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;'):gsub('\\r','&#13;'))\n"
 "  end\n"
 "  local ENT = {lt = '<', gt = '>', quot = '\\34', apos = '\\39', amp = '&'}\n"
 "  local function xunesc(s)\n"
 "    return (s:gsub('&(#?%w+);', function(e)\n"
 "      local c = ENT[e] if c then return c end\n"
 "      local d, h = e:match('^#0*(%d+)$'), e:match('^#[xX]0*(%x+)$')\n"
 "      local n = d and #d <= 7 and tonumber(d) or h and #h <= 6 and tonumber(h, 16)\n"
 "      if n and (n == 9 or n == 10 or n == 13 or n >= 32 and n <= 0xD7FF or n >= 0xE000 and n <= 0xFFFD or n >= 0x10000 and n <= 0x10FFFF) then return utf8.char(n) end\n"
 "      error('plist: ký hiệu &' .. e .. '; không hợp lệ')\n"
 "    end))\n"
 "  end\n"
 "  local function enc(v, out, depth, seen)\n"
 "    if depth > 64 then error('plist: lồng quá sâu') end\n"
 "    local ind = ('\\t'):rep(depth) local put = function(x) out[#out+1] = ind..x end\n"      /* the text of the system's writer: one tab for each level */
 "    local wt = wtag(v)\n"
 "    if wt == 'data' then put('<data>') local b, w = utils.base64_encode(v.val), math.max(76 - 8 * depth, 16) for i = 1, #b, w do put(b:sub(i, i + w - 1)) end put('</data>') return\n"
 "    elseif wt == 'date' then local d = v.val if type(d) == 'number' then d = os.date('!%Y-%m-%dT%H:%M:%SZ', math.floor(d + 978307200)) end put('<date>'..xesc(d)..'</date>') return\n"
 "    elseif wt == 'uid' then put('<dict><key>CF$UID</key><integer>'..tostring(v.val)..'</integer></dict>') return end\n"
 "    local t = type(v)\n"
 "    if t == 'boolean' then put(v and '<true/>' or '<false/>')\n"
 "    elseif t == 'number' then\n"
 "      if math.type(v) == 'integer' then put('<integer>'..tostring(v)..'</integer>')\n"
 "      else put('<real>'..(v ~= v and 'nan' or v == math.huge and '+infinity' or v == -math.huge and '-infinity' or string.format('%.17g', v))..'</real>') end\n"
 "    elseif t == 'string' then put('<string>'..xesc(v)..'</string>')\n"
 "    elseif t == 'table' then\n"
 "      if seen[v] then error('plist: tham chiếu vòng') end\n"
 "      seen[v] = true\n"
 "      local n = #v\n"
 "      local cnt = 0\n"
 "      for _ in pairs(v) do cnt = cnt + 1 end\n"
 "      if isarr(v, n, cnt) then\n"
 "        if n == 0 then put('<array/>') else put('<array>')\n"
 "        for i = 1, n do enc(v[i], out, depth+1, seen) end\n"
 "        put('</array>') end\n"
 "      elseif cnt == 0 then put('<dict/>')\n"
 "      else\n"
 "        put('<dict>')\n"
 "        local keys = {}\n"
 "        for k in pairs(v) do\n"
 "          if type(k) ~= 'string' then error('plist: khoá dict phải là chuỗi') end\n"
 "          keys[#keys+1] = k\n"
 "        end\n"
 "        table.sort(keys)\n"
 "        for _, k in ipairs(keys) do\n"
 "          put('\\t<key>'..xesc(k)..'</key>')\n"
 "          enc(v[k], out, depth+1, seen)\n"
 "        end\n"
 "        put('</dict>')\n"
 "      end\n"
 "      seen[v] = nil\n"
 "    else error('plist: không hỗ trợ kiểu '..t) end\n"
 "  end\n"
 "  function plist.encode(v, fmt)\n"
 "    if fmt == 'binary' or fmt == 'bin' then\n"
 "      local ok, res = pcall(plist.encode_binary, v)\n"
 "      if not ok then return nil, res end\n"
 "      return res\n"
 "    end\n"
 "    local out = {'<?xml version=\\\"1.0\\\" encoding=\\\"UTF-8\\\"?>', '<!DOCTYPE plist PUBLIC \\\"-//Apple//DTD PLIST 1.0//EN\\\" \\\"http://www.apple.com/DTDs/PropertyList-1.0.dtd\\\">', '<plist version=\\\"1.0\\\">'}\n"
 "    local ok, err = pcall(enc, v, out, 0, {})\n"
 "    if not ok then return nil, err end\n"
 "    out[#out+1] = '</plist>\\n'\n"
 "    return table.concat(out, '\\n')\n"
 "  end\n"
 /* plist.encode_binary — sinh bplist00 THUẦN Lua 5.4 (string.pack/utf8). Hỗ trợ
    nil/bool/int(1/2/4/8B)/real(double)/string(ASCII|UTF-16BE)/data/date/uid/array/dict.
    Phát hiện tham chiếu vòng (stack). Round-trip với plist.decode(...,{typed=true}). */
 "  function plist.encode_binary(v)\n"
 "    local objs, stack = {}, {}\n"
 "    local function emit(desc) objs[#objs+1] = desc return #objs - 1 end\n"
 "    local function byteWidth(maxval) local w = 1 while w < 8 and (1 << (w*8)) <= maxval do w = w + 1 end return w end\n"
 "    local add\n"
 "    add = function(x, depth)\n"
 "      if depth > 100 then error('plist bin encode: lồng quá sâu') end\n"
 "      local w = wtag(x)\n"
 "      if w == 'data' then return emit({k='data', s=x.val})\n"
 "      elseif w == 'uid' then return emit({k='uid', n=x.val})\n"
 "      elseif w == 'date' then local secs = x.val\n"
 "        if type(secs) == 'string' then secs = iso_to_secs2001(secs) if not secs then error('plist bin encode: date ISO sai') end end\n"
 "        return emit({k='date', d=secs}) end\n"
 "      local t = type(x)\n"
 "      if x == nil then return emit({k='null'})\n"
 "      elseif t == 'boolean' then return emit({k='bool', b=x})\n"
 "      elseif t == 'number' then if math.type(x) == 'integer' then return emit({k='int', n=x}) else return emit({k='real', d=x}) end\n"
 "      elseif t == 'string' then return emit({k='str', s=x})\n"
 "      elseif t == 'table' then\n"
 "        if stack[x] then error('plist bin encode: tham chiếu vòng') end\n"
 "        stack[x] = true\n"
 "        local n = #x local cnt = 0 for _ in pairs(x) do cnt = cnt + 1 end\n"
 "        local idx = #objs objs[idx+1] = false\n"
 "        if isarr(x, n, cnt) then\n"
 "          local refs = {} for i = 1, n do refs[i] = add(x[i], depth+1) end\n"
 "          objs[idx+1] = {k='array', refs=refs}\n"
 "        else\n"
 "          local keys = {}\n"
 "          for k in pairs(x) do if type(k) ~= 'string' then error('plist bin encode: khoá dict phải là chuỗi') end keys[#keys+1] = k end\n"
 "          table.sort(keys)\n"
 "          local kref, vref = {}, {}\n"
 "          for _, k in ipairs(keys) do kref[#kref+1] = add(k, depth+1) vref[#vref+1] = add(x[k], depth+1) end\n"
 "          objs[idx+1] = {k='dict', kref=kref, vref=vref}\n"
 "        end\n"
 "        stack[x] = nil\n"
 "        return idx\n"
 "      else error('plist bin encode: không hỗ trợ kiểu '..t) end\n"
 "    end\n"
 "    local top = add(v, 0)\n"
 "    local numObjects = #objs\n"
 "    local refSize = byteWidth(numObjects - 1 > 0 and numObjects - 1 or 0)\n"
 "    local function packInt(n)\n"
 "      if n >= 0 and n < 0x100 then return string.char(0x10)..string.pack('>I1', n)\n"
 "      elseif n >= 0 and n < 0x10000 then return string.char(0x11)..string.pack('>I2', n)\n"
 "      elseif n >= 0 and n < 0x100000000 then return string.char(0x12)..string.pack('>I4', n)\n"
 "      else return string.char(0x13)..string.pack('>i8', n) end\n"
 "    end\n"
 "    local function sizeField(hi, count)\n"
 "      if count < 15 then return string.char(hi | count) else return string.char(hi | 0x0F)..packInt(count) end\n"
 "    end\n"
 "    local parts = {}\n"
 "    for i = 1, numObjects do\n"
 "      local o = objs[i] local s\n"
 "      if o.k == 'null' then s = string.char(0x00)\n"
 "      elseif o.k == 'bool' then s = string.char(o.b and 0x09 or 0x08)\n"
 "      elseif o.k == 'int' then s = packInt(o.n)\n"
 "      elseif o.k == 'real' then s = string.char(0x23)..string.pack('>d', o.d)\n"
 "      elseif o.k == 'date' then s = string.char(0x33)..string.pack('>d', o.d + 0.0)\n"
 "      elseif o.k == 'data' then s = sizeField(0x40, #o.s)..o.s\n"
 "      elseif o.k == 'uid' then local n = o.n local w = (n < 0x100) and 1 or ((n < 0x10000) and 2 or ((n < 0x100000000) and 4 or 8))\n"
 "        s = string.char(0x80 | (w-1))..string.pack('>I'..w, n)\n"
 "      elseif o.k == 'str' then\n"
 "        local ascii = true for j = 1, #o.s do if o.s:byte(j) >= 128 then ascii = false break end end\n"
 "        if ascii then s = sizeField(0x50, #o.s)..o.s\n"
 "        else local units = {}\n"
 "          for _, cp in utf8.codes(o.s) do\n"
 "            if cp <= 0xFFFF then units[#units+1] = string.pack('>I2', cp)\n"
 "            else local c2 = cp - 0x10000 units[#units+1] = string.pack('>I2', 0xD800 + (c2 >> 10))..string.pack('>I2', 0xDC00 + (c2 & 0x3FF)) end\n"
 "          end\n"
 "          local u16 = table.concat(units) s = sizeField(0x60, #u16 // 2)..u16\n"
 "        end\n"
 "      elseif o.k == 'array' then local b = {} for _, r in ipairs(o.refs) do b[#b+1] = string.pack('>I'..refSize, r) end s = sizeField(0xA0, #o.refs)..table.concat(b)\n"
 "      elseif o.k == 'dict' then local b = {}\n"
 "        for _, r in ipairs(o.kref) do b[#b+1] = string.pack('>I'..refSize, r) end\n"
 "        for _, r in ipairs(o.vref) do b[#b+1] = string.pack('>I'..refSize, r) end\n"
 "        s = sizeField(0xD0, #o.kref)..table.concat(b)\n"
 "      else error('plist bin encode: kiểu đối tượng lạ') end\n"
 "      parts[i] = s\n"
 "    end\n"
 "    local header = 'bplist00'\n"
 "    local offsets, pos = {}, #header\n"
 "    for i = 1, numObjects do offsets[i] = pos pos = pos + #parts[i] end\n"
 "    local tableOff = pos\n"
 "    local offSize = byteWidth(tableOff)\n"
 "    local offtab = {} for i = 1, numObjects do offtab[i] = string.pack('>I'..offSize, offsets[i]) end\n"
 "    local trailer = string.char(0,0,0,0,0,0)..string.pack('>I1', offSize)..string.pack('>I1', refSize)\n"
 "      ..string.pack('>I8', numObjects)..string.pack('>I8', top)..string.pack('>I8', tableOff)\n"
 "    return header..table.concat(parts)..table.concat(offtab)..trailer\n"
 "  end\n"
 /* plist.decode_binary — giải mã binary plist (bplist00) THUẦN Lua 5.4 (string.unpack/utf8).
    Hỗ trợ null/bool/int/real/date(→ISO UTC)/data(→byte)/ASCII+UTF-16 string/array/dict/uid(→số).
    Kiểm biên chặt mọi lần đọc (chống overread). Giới hạn: uid trả số thô; không giải NSKeyedArchiver. */
 "  function plist.decode_binary(s, typed)\n"
 "    local n = #s\n"
 "    if n < 40 or s:sub(1,8) ~= 'bplist00' then return nil, 'plist: không phải bplist00' end\n"
 "    local function rd(pos, sz)\n"
 "      if sz < 1 or sz > 8 or pos < 1 or pos+sz-1 > n then error('plist bin: đọc ngoài biên') end\n"
 "      local v = 0; for i=0,sz-1 do v = v*256 + s:byte(pos+i) end; return v\n"
 "    end\n"
 "    local function u8(pos) if pos < 1 or pos > n then error('plist bin: byte ngoài biên') end return s:byte(pos) end\n"
 "    local offSize, refSize = u8(n-25), u8(n-24)\n"
 "    if offSize < 1 or offSize > 8 or refSize < 1 or refSize > 8 then return nil, 'plist bin: trailer sai' end\n"
 "    local numObj, topIdx, tableOff = rd(n-23,8), rd(n-15,8), rd(n-7,8)\n"
 "    if numObj < 1 or numObj > 1000000 then return nil, 'plist bin: numObjects bất thường' end\n"
 "    local function objOff(i) if i < 0 or i >= numObj then error('plist bin: chỉ số đối tượng ngoài biên') end return rd(tableOff + i*offSize + 1, offSize) end\n"
 "    local function sized(pos) local info = u8(pos) % 16; pos = pos + 1\n"
 "      if info == 15 then local m = u8(pos); if m // 16 ~= 1 then error('plist bin: length marker sai') end\n"
 "        local isz = 1 << (m % 16); pos = pos + 1; local cnt = rd(pos, isz) if cnt < 0 or cnt > n then error('plist bin: độ dài sai') end return cnt, pos + isz end\n"
 "      return info, pos end\n"
 /* UTF-16BE → UTF-8; cặp surrogate hợp lệ mới ghép, surrogate lẻ/thiếu → U+FFFD (không ghi byte rác). */
 "    local function utf16be(pos, units) local buf = {} local i = 0\n"
 "      while i < units do local hi = rd(pos+i*2,2); i = i + 1\n"
 "        if hi >= 0xD800 and hi <= 0xDBFF then\n"
 "          if i < units then local lo = rd(pos+i*2,2)\n"
 "            if lo >= 0xDC00 and lo <= 0xDFFF then i = i + 1\n"
 "              buf[#buf+1] = utf8.char(0x10000 + (hi-0xD800)*0x400 + (lo-0xDC00))\n"
 "            else buf[#buf+1] = utf8.char(0xFFFD) end\n"
 "          else buf[#buf+1] = utf8.char(0xFFFD) end\n"
 "        elseif hi >= 0xDC00 and hi <= 0xDFFF then buf[#buf+1] = utf8.char(0xFFFD)\n"
 "        else buf[#buf+1] = utf8.char(hi) end end\n"
 "      return table.concat(buf) end\n"
 "    local parse, made\n"
 "    made = 0\n"
 "    parse = function(idx, depth)\n"
 "      if depth > 100 then error('plist bin: lồng quá sâu') end\n"
 "      made = made + 1 if made > 2000000 then error('plist bin: quá nhiều phần tử') end\n"
 "      local pos = objOff(idx) + 1\n"
 "      local m = u8(pos); local hi = m // 16; local lo = m % 16\n"
 "      if hi == 0 then if lo == 0 then return nil elseif lo == 8 then return false elseif lo == 9 then return true else error('plist bin: marker 0x0'..lo) end\n"
 "      elseif hi == 1 then local sz = 1 << lo; if sz == 8 then return (string.unpack('>i8', s, pos+1)) elseif sz == 16 then local a, b = string.unpack('>i8i8', s, pos+1) if a == 0 then return b >= 0 and b or b + 0x1p64 elseif a == -1 and b < 0 then return b end error('plist bin: số nguyên quá lớn') else return rd(pos+1, sz) end\n"
 "      elseif hi == 2 then if lo == 2 then return (string.unpack('>f', s, pos+1)) elseif lo == 3 then return (string.unpack('>d', s, pos+1)) else error('plist bin: real size') end\n"
 "      elseif hi == 3 then if lo ~= 3 then error('plist bin: date marker sai') end local secs = string.unpack('>d', s, pos+1); if typed then return plist.date(secs) end return os.date('!%Y-%m-%dT%H:%M:%SZ', math.floor(secs + 978307200))\n"
 "      elseif hi == 4 then local c,p = sized(pos); if p+c-1 > n then error('plist bin: data ngoài biên') end local b = s:sub(p, p+c-1) if typed then return plist.data(b) end return b\n"
 "      elseif hi == 5 then local c,p = sized(pos); if p+c-1 > n then error('plist bin: ascii ngoài biên') end return s:sub(p, p+c-1)\n"
 "      elseif hi == 6 then local c,p = sized(pos); return utf16be(p, c)\n"
 "      elseif hi == 8 then local u = rd(pos+1, lo+1) if typed then return plist.uid(u) end return u\n"
 "      elseif hi == 10 then local c,p = sized(pos); local a = {} for i=0,c-1 do a[i+1] = parse(rd(p+i*refSize, refSize), depth+1) end return typed and setmetatable(a, PL.array_mt) or a\n"
 "      elseif hi == 13 then local c,p = sized(pos); local d = {} for i=0,c-1 do\n"
 "          local k = parse(rd(p+i*refSize, refSize), depth+1); if type(k) ~= 'string' then k = tostring(k) end\n"
 "          d[k] = parse(rd(p+(c+i)*refSize, refSize), depth+1) end return d\n"
 "      else error('plist bin: kiểu 0x'..string.format('%x', hi)..' không hỗ trợ') end\n"
 "    end\n"
 "    local ok, res = pcall(parse, topIdx, 0)\n"
 "    if not ok then return nil, tostring(res) end\n"
 "    return res\n"
 "  end\n"
 "  function plist.decode(xml, opts)\n"
 "    local typed = opts and opts.typed\n"
 "    if type(xml) == 'string' and xml:sub(1,8) == 'bplist00' then return plist.decode_binary(xml, typed) end\n"
 "    if type(xml) ~= 'string' then return nil, 'plist.decode: cần chuỗi' end\n"
 "    local pos, len = 1, #xml\n"
 "    local function skipws() local _, e = xml:find('^[ \\t\\r\\n]*', pos) if e and e >= pos then pos = e + 1 end end\n"
 "    local function skip(prolog)\n"
 "      while true do\n"
 "        skipws()\n"
 "        local _, e\n"
 "        if xml:sub(pos, pos+3) == '<!--' then _, e = xml:find('-->', pos + 4, true)\n"
 "        elseif xml:sub(pos, pos+1) == '<?' then _, e = xml:find('?>', pos + 2, true)\n"
 "        elseif prolog and xml:find('^<!DOCTYPE', pos) then\n"
 "          _, e = xml:find('>', pos, true) local sub = xml:find('[', pos, true)\n"
 "          if e and sub and sub < e then _, e = xml:find('%]%s*>', sub) end\n"
 "        else return end\n"
 "        if not e then error('plist: đoạn đầu tài liệu hoặc chú thích chưa đóng') end\n"
 "        pos = e + 1\n"
 "      end\n"
 "    end\n"
 "    local function nexttag(prolog)\n"
 "      skip(prolog)\n"
 "      if pos > len then return nil end\n"
 "      local cl, name, rest, e = xml:match('^<(/?)([%a_][%w_:%.%-]*)([^<>]*)>()', pos)\n"
 "      if not e or cl == '/' and rest:find('[^ \\t\\r\\n]') then error('plist: sai cú pháp gần byte ' .. pos) end\n"
 "      pos = e\n"
 "      return name, rest:sub(-1) == '/', cl == '/'\n"
 "    end\n"
 "    local function readtext(tag)\n"
 "      local out = {}\n"
 "      while true do\n"
 "        local a = xml:find('<', pos, true)\n"
 "        if not a then error('plist: thiếu </' .. tag .. '>') end\n"
 "        if a > pos then out[#out+1] = xunesc(xml:sub(pos, a - 1)) end\n"
 "        local _, e\n"
 "        if xml:sub(a, a+8) == '<![CDATA[' then\n"
 "          local z z, e = xml:find(']]>', a + 9, true)\n"
 "          if z then out[#out+1] = xml:sub(a + 9, z - 1) end\n"
 "        elseif xml:sub(a, a+3) == '<!--' then _, e = xml:find('-->', a + 4, true)\n"
 "        elseif xml:sub(a, a+1) == '<?' then _, e = xml:find('?>', a + 2, true)\n"
 "        else\n"
 "          local name, z = xml:match('^</([%w_:%.%-]+)%s*>()', a)\n"
 "          if name == tag then pos = z return table.concat(out) end\n"
 "        end\n"
 "        if not e then error('plist: nội dung <' .. tag .. '> sai cú pháp') end\n"
 "        pos = e + 1\n"
 "      end\n"
 "    end\n"
 "    local REALS = {nan = 0/0, inf = math.huge, infinity = math.huge, ['+inf'] = math.huge, ['+infinity'] = math.huge, ['-inf'] = -math.huge, ['-infinity'] = -math.huge}\n"
 "    local parse, parsev\n"
 "    parsev = function(tag, selfc, depth)\n"
 "      if depth > 64 then error('plist: lồng quá sâu') end\n"
 "      if selfc then\n"
 "        if tag == 'true' then return true elseif tag == 'false' then return false\n"
 "        elseif tag == 'string' then return '' elseif tag == 'array' then return typed and setmetatable({}, PL.array_mt) or {}\n"
 "        elseif tag == 'dict' then return {} elseif tag == 'data' then return typed and plist.data('') or ''\n"
 "        elseif tag == 'integer' then return 0 elseif tag == 'real' then return 0.0\n"
 "        else error('plist: thẻ không hỗ trợ <' .. tostring(tag) .. '/>') end\n"
 "      end\n"
 "      return parse(tag, depth)\n"
 "    end\n"
 "    parse = function(tag, depth)\n"
 "      if tag == 'string' then return readtext('string')\n"
 "      elseif tag == 'integer' then local raw = readtext('integer') local num = tonumber(raw) if not num then error('plist: integer sai: '..raw) end return math.tointeger(num) or num\n"
 "      elseif tag == 'real' then local raw = readtext('real') local num = REALS[raw:lower():match('^%s*(.-)%s*$')] or tonumber(raw) if not num then error('plist: real sai: '..raw) end return num + 0.0\n"
 "      elseif tag == 'date' then local d = readtext('date') if typed then return plist.date(d) end return d\n"
 "      elseif tag == 'data' then local raw = readtext('data'):gsub('[ \\t\\r\\n]', '') local dec, why = utils.base64_decode(raw, true) if not dec then error('plist: <data> hỏng: ' .. tostring(why)) end if typed then return plist.data(dec) end return dec\n"
 "      elseif tag == 'true' then readtext('true') return true\n"
 "      elseif tag == 'false' then readtext('false') return false\n"
 "      elseif tag == 'dict' then\n"
 "        local d = {}\n"
 "        while true do\n"
 "          local nm, sc, close = nexttag()\n"
 "          if not nm then error('plist: dict chưa đóng') end\n"
 "          if close then if nm ~= 'dict' then error('plist: chờ </dict>, gặp </' .. nm .. '>') end break end\n"
 "          if nm ~= 'key' then error('plist: chờ <key>, gặp <' .. nm .. '>') end\n"
 "          local key = sc and '' or readtext('key')\n"
 "          local vnm, vsc, vclose = nexttag()\n"
 "          if not vnm or vclose then error('plist: thiếu giá trị cho khoá ' .. key) end\n"
 "          d[key] = parsev(vnm, vsc, depth + 1)\n"
 "        end\n"
 "        return d\n"
 "      elseif tag == 'array' then\n"
 "        local a = {}\n"
 "        while true do\n"
 "          local nm, sc, close = nexttag()\n"
 "          if not nm then error('plist: array chưa đóng') end\n"
 "          if close then if nm ~= 'array' then error('plist: chờ </array>, gặp </' .. nm .. '>') end break end\n"
 "          a[#a+1] = parsev(nm, sc, depth + 1)\n"
 "        end\n"
 "        return typed and setmetatable(a, PL.array_mt) or a\n"
 "      else error('plist: thẻ không hỗ trợ <' .. tostring(tag) .. '>') end\n"
 "    end\n"
 "    local ok, val = pcall(function()\n"
 "      local nm, selfc, close = nexttag(true)\n"
 "      if nm ~= 'plist' or close then error('plist.decode: thiếu <plist>') end\n"
 "      if selfc then error('plist.decode: <plist> rỗng') end\n"
 "      local vnm, vsc, vclose = nexttag()\n"
 "      if not vnm or vclose then error('plist.decode: không có phần tử gốc') end\n"
 "      local v = parsev(vnm, vsc, 0)\n"
 "      nm, selfc, close = nexttag()\n"
 "      if nm ~= 'plist' or not close then error('plist.decode: thiếu </plist>') end\n"
 "      skip() if pos <= len then error('plist.decode: có dữ liệu thừa sau </plist>') end\n"
 "      return v\n"
 "    end)\n"
 "    if not ok then return nil, val end\n"
 "    return val\n"
 "  end\n"
 "  function plist.read(path, opts)\n"
 "    local s = file.read(path)\n"
 "    if not s then return nil, 'plist.read: không đọc được ' .. tostring(path) end\n"
 "    return plist.decode(s, opts)\n"
 "  end\n"
 "  function plist.write(path, v, fmt)\n"
 "    local s, err = plist.encode(v, fmt)\n"
 "    if not s then return nil, err end\n"
 "    local ok, werr = file.write(path, s)\n"
 "    if not ok then return nil, werr or 'plist.write: ghi lỗi' end\n"
 "    return true\n"
 "  end\n"
 "end\n"
 /* compare_version (handbook ext-string/string.compare_version): đoạn SỐ cách nhau bởi '.', '-' hoặc dấu cách (nhiều dấu liền = một);
    dừng ở ký tự lạ đầu tiên; rỗng = 0; đoạn thiếu = 0; trả -1/0/1. So chuỗi chữ số đã bỏ số 0 đầu: đoạn dài bao nhiêu cũng đúng. */
 "function string.compare_version(a, b)\n"
 "  local function sign(v) v = tostring(v or ''):match('^%s*([+-]%d.*)$') if not v then return end return v:sub(1, 1), v:sub(2) end\n"
 "  local sa, ra = sign(a) local sb, rb = sign(b) a, b = ra or a, rb or b\n"
 "  local function parts(v) local t={} for n in tostring(v or ''):match('^[%d%.%- ]*'):gmatch('%d+') do t[#t+1]=n:match('^0*(.*)$') end return t end\n"
 "  local pa, pb = parts(a), parts(b)\n"
 "  local m = math.max(#pa, #pb)\n"
 "  for i=1,m do local x, y = pa[i] or '', pb[i] or '' \n"
 "    if i == 1 then local na, nb = sa == '-' and x ~= '', sb == '-' and y ~= '' if na ~= nb then return na and -1 or 1 end if na then x, y = y, x end end\n"      /* a sign counts in front of the first number only (observed 27 Dec 2026) */
 "    if x~=y then return (#x < #y or #x == #y and x < y) and -1 or 1 end end\n"
 "  return 0\n"
 "end\n"
 /* bit32 (thư viện chuẩn Lua 5.2, còn trong môi trường gốc 5.3): số 32 bit không dấu. */
 "bit32 = bit32 or (function()\n"
 "  local M = 0xffffffff\n"
 "  local function u(x) local i = math.tointeger(x) if not i then x = tonumber(x) i = x and math.tointeger(math.floor(x + 0.5)) end\n"
 "    if not i then error('bit32: cần số', 3) end return i & M end\n"
 "  local function int(x) return math.tointeger(x) or math.tointeger(tonumber(x)) or error('bit32: cần số nguyên', 4) end\n"
 "  local function field(f, w) f = int(f) w = w == nil and 1 or int(w) if f < 0 or w < 1 or f > 31 or w > 32 or f + w > 32 then error('bit32: ngoài 32 bit', 3) end return f, (1 << w) - 1 end\n"
 "  local function shl(x, n) x = u(x) n = math.tointeger(n) or error('bit32: cần số nguyên', 3) if n <= -32 or n >= 32 then return 0 end\n"
 "    if n >= 0 then return (x << n) & M end return x >> -n end\n"
 "  local function rol(x, n) x = u(x) n = (math.tointeger(n) or error('bit32: cần số nguyên', 3)) % 32 return ((x << n) | (x >> (32 - n))) & M end\n"
 "  local b = {}\n"
 "  function b.band(...) local r = M for i = 1, select('#', ...) do r = r & u((select(i, ...))) end return r end\n"
 "  function b.bor(...) local r = 0 for i = 1, select('#', ...) do r = r | u((select(i, ...))) end return r end\n"
 "  function b.bxor(...) local r = 0 for i = 1, select('#', ...) do r = r ~ u((select(i, ...))) end return r end\n"
 "  function b.btest(...) return b.band(...) ~= 0 end\n"
 "  function b.bnot(x) return ~u(x) & M end\n"
 "  function b.lshift(x, n) return shl(x, n) end\n"
 "  function b.rshift(x, n) return shl(x, -(math.tointeger(n) or error('bit32: cần số nguyên', 2))) end\n"
 "  function b.arshift(x, n) x = u(x) n = math.tointeger(n) or error('bit32: cần số nguyên', 2)\n"
 "    if n < 0 or x < 0x80000000 then return shl(x, -n) end if n >= 32 then return M end return (x >> n) | (~(M >> n) & M) end\n"
 "  function b.lrotate(x, n) return rol(x, n) end\n"
 "  function b.rrotate(x, n) return rol(x, -(math.tointeger(n) or error('bit32: cần số nguyên', 2))) end\n"
 "  function b.extract(x, f, w) x = u(x) local m f, m = field(f, w) return (x >> f) & m end\n"
 "  function b.replace(x, v, f, w) x = u(x) v = u(v) local m f, m = field(f, w) return (x & ~(m << f) & M) | ((v & m) << f) end\n"
 "  return b end)()\n"
 /* proc_dict_run (handbook proc/proc_dict_run): chạy đoạn mã như MỘT giao dịch trên kho proc_* — luồng khác không chen vào được.
    Trả chuỗi kết quả ('' nếu mã trả nil) | nil, lỗi. Môi trường chỉ có các hàm liệt kê trong tài liệu. */
 "if _proc_dict_call then local call, L = _proc_dict_call, load _proc_dict_call = nil\n"
 "  function proc_dict_run(...)\n"
 "    local code = ... if type(code) ~= 'string' then error(\"bad argument #1 to 'proc_dict_run' (string expected, got \"..(select('#', ...) == 0 and 'no value' or type(code))..')', 2) end\n"
 "    local env = {}\n"
 "    for _, k in ipairs{'assert','error','getmetatable','ipairs','next','pairs','pcall','rawequal','rawget','rawlen','rawset','select','setmetatable',\n"
 "      'tonumber','tostring','type','xpcall','_VERSION','print','collectgarbage','proc_put','proc_get','proc_take','proc_queue_push','proc_queue_pop','proc_queue_push_back',\n"
 "      'proc_queue_push_front','proc_queue_pop_front','proc_queue_pop_back','proc_queue_pop_value','proc_queue_count_value','proc_queue_clear',\n"
 "      'proc_queue_read','proc_queue_size'} do env[k] = _G[k] end\n"
 "    for _, k in ipairs{'table','string','math','utf8','bit32','json'} do local t = {} for n, v in pairs(_G[k] or {}) do t[n] = v end env[k] = setmetatable(t, getmetatable(_G[k])) end\n"
 "    env.os = {time = os.time, clock = os.clock} env.sys = {mtime = sys.mtime} env.utils = {gen_uuid = utils.gen_uuid}\n"
 "    env._G = env\n"
 "    function env.load(chunk, name, mode, e) return L(chunk, name, 't', e == nil and env or e) end\n"
 "    local fn, err = L(code, 'proc_dict_run', 't', env) if not fn then return nil, err end\n"
 "    local ok, r = call(fn) if not ok then return nil, tostring(r) end\n"
 "    if r == nil then return '' end return tostring(r) end end\n";

extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c: parsed once per process */
extern void moc_chunk_globals(lua_State *L, int ready);
static const char *PRELUDE =
 "sys.mtime = sys.mtime or sys.tick\n"
 /* Runtime gốc là Lua 5.3: unpack toàn cục (hàm toán 5.3 đăng ký bằng C — xem mathcompat). */
 "unpack = unpack or table.unpack\n"
 /* load, loadfile, dofile are Lua's own: binary chunks need the checksum string.dump writes (Lua/lmochook.c, 9). */
 "function sys.sleep(s)\n"
 "  assert(type(s)=='number' and s>=0 and s<=math.maxinteger/1000, 'invalid seconds')\n"
 "  return sys.msleep(math.ceil(s*1000.0))\n"
 "end\n"
 "function key.press(a,b,c)\n"   /* original: key.press(name[,ms]) or key.press(page, usage[,ms]). Errors, Stop or thread.kill while held release the key. */
 "  local page, ms = type(a)=='number', b if page then ms = c end\n"
 "  if ms == nil then ms = 30 else ms = tonumber(ms) if not ms or ms ~= ms then error('key.press: thời gian giữ phải là số mili-giây', 2) end end\n"
 "  local function up() if page then return key.up(a,b) end return key.up(a) end\n"
 "  local ok,e if page then ok,e=key.down(a,b) else ok,e=key.down(a) end if not ok then return nil,e end\n"
 "  local done local guard <close> = setmetatable({}, {__close=function() if not done then up() end end})\n"
 "  sys.msleep(ms) done = true local r, why = up() return r, why end\n"
 "local function find_rgb(r,g,b,tol) local c=r<<16|g<<8|b local x,y if (tol or 0)<1 then x,y=screen.find_color(c) else x,y=screen.find_color({{0,0,{c,math.min(tol,255)*0x010101}}}) end if x>=0 then return x,y end end\n"
 "function screen.wait_color(r,g,b,tol,timeout) tol=tol or 0 timeout=timeout or 5000\n"
 "  local t0=sys.tick()\n"
 "  while true do local x,y=find_rgb(r,g,b,tol) if x then return x,y end\n"
 "    if sys.tick()-t0>=timeout then return nil end sys.msleep(50) end end\n"
 "function screen.tap_color(r,g,b,tol) local x,y=find_rgb(r,g,b,tol)\n"
 "  if x then local _,e=touch.tap(x,y) if e then return nil,e end return true,x,y end return false end\n"
 "screen.is_kept, screen.is_color, screen.current_init_orien = screen.is_keeped, screen.is_colors, screen.orientation\n"
 /* clear.pasteboard: tương đương CHÍNH THỨC của bản gốc (xoá pasteboard chung), hợp sandbox iOS,
    dùng UIPasteboard.general.items=[] qua clipboard.clear. KHÔNG phải PLATFORM-UNSUPPORTED. */
 "clear = clear or {}\n"
 "clear.pasteboard = clipboard.clear\n"
 /* print as observed in the original: the lines go to a buffer (and here to the log too); print.out() gives them joined with line breaks and empties it; print.limit([bytes]) = how much text it keeps,
    oldest lines go first. Tables are written out. make_print_ goes to Lua/compat/std.lua: require('make_print')() makes a printer with a buffer of its own. A queue with two indices: dropping the oldest line moves nothing. */
 "do local function printer(log) local buf, head, tail, size, cap, o = {}, 1, 0, 0, 4194304, {}\n"
 "  local function trim() while size > cap and head <= tail do size = size - #buf[head] buf[head] = nil head = head + 1 end end\n"
 "  function o.out() local s = table.concat(buf, '\\n', head, tail) buf, head, tail, size = {}, 1, 0, 0 return s end\n"
 "  function o.limit(...) if select('#', ...) > 0 then local n = tonumber((...))\n"
 "    if not n then local at = debug.getinfo(1, 'n') error('bad argument #1 to '..(at.name and at.namewhat ~= '' and at.namewhat..\" '\"..at.name..\"'\" or \"'print.limit'\")..' (number expected, got '..type((...))..')', 2) end\n"
 "    cap = math.floor(n) end return cap end\n"
 "  return setmetatable(o, {__call = function(_, ...) local n, t = select('#', ...), {...}\n"
 "    for i = 1, n do local v = t[i] t[i] = type(v) == 'table' and table.deep_dump(v) or tostring(v) end\n"
 "    local line = table.concat(t, '\\t', 1, n) if log then log(line) end tail = tail + 1 buf[tail] = line size = size + #line trim() end}) end\n"
 "  print = printer(sys.log) make_print_ = printer end\n"
 /* nLog gốc gửi log tới máy chủ NLog trong LAN; XtouchPR ghi log cục bộ (không gửi mạng). */
 "function nLog(...) local t={...} for i=1,select('#',...) do t[i]=type(t[i])=='table' and table.deep_dump(t[i]) or tostring(t[i]) end sys.log('[nLog] '..table.concat(t,' ')) end\n"
 /* os.restart(): C (l_os_restart) — sentinel riêng trong registry. */
 "function table.keys(t) local a={} for k in next,t do a[#a+1]=k end return a end\n"
 "function table.values(t) local a={} for _,v in next,t do a[#a+1]=v end return a end\n"
 "function table.size(t) local n=0 for _ in next,t do n=n+1 end return n end\n"
 "function table.is_empty(t) return next(t)==nil end\n"
 "function table.contains(t,x) for _,v in next,t do if v==x then return true end end return false end\n"
 "function table.merge(a,b)\n"
 "  local out={}\n"
 "  for k,v in next,a do out[k]=v end\n"
 "  for k,v in next,b do out[k]=v end\n"
 "  return out end\n"
 "function table.clone(t)\n"
 "  assert(type(t)=='table','table.clone expects table')\n"
 "  local seen,queue={},{}\n"
 "  local function copy(x)\n"
 "    if type(x)~='table' or x==json.null or x==json.EMPTY_ARRAY or x==json.EMPTY_OBJECT then return x end\n"
 "    if not seen[x] then seen[x]={} queue[#queue+1]=x end\n"
 "    return seen[x] end\n"
 "  local out=copy(t)\n"
 "  for _,src in ipairs(queue) do\n"
 "    for k,v in next,src do seen[src][copy(k)]=copy(v) end\n"
 "  end\n"
 "  return out end\n"
 "function string.trim(s) return s:sub(s:find('%S') or 1,s:match('^.*()%S') or 0) end\n"
 /* string.* gốc XXTouch (alias sang utils.*): atrim = bỏ MỌI khoảng trắng */
 "function string.atrim(s) return (s:gsub('%s','')) end\n"
 "function string.md5(s) return utils.md5(s) end\n"
 "function string.sha1(s) return utils.sha1(s) end\n"
 "function string.base64_encode(s) return utils.base64_encode(s) end\n"
 "function string.base64_decode(s) return utils.base64_decode(s) end\n"
 "function string.ltrim(s) return (s:gsub('^%s*','')) end\n"
 "function string.rtrim(s) return s:sub(1,s:match('^.*()%S') or 0) end\n"
 "function string.contains(s,p) return s:find(p,1,true)~=nil end\n"
 "function string.split(s,sep)\n"
 "  sep=sep or ','\n"
 "  local out={}\n"
 "  if sep=='' then for c in s:gmatch(utf8.len(s) and utf8.charpattern or '.') do out[#out+1]=c end return out end\n"
 "  local i=1\n"
 "  while true do local a,b=s:find(sep,i,true)\n"
 "    if not a then out[#out+1]=s:sub(i) break end\n"
 "    out[#out+1]=s:sub(i,a-1) i=b+1 end\n"
 "  return out end\n"
 /* join: nối bảng (dãy) bằng sep (mặc định ','); mỗi phần tử ép tostring — đối xứng với split */
 "string.explode = string.split\n"
 "function string.capitalize(s) return (s:gsub('^[a-z]',string.upper)) end\n"
 "function string.title(s) return (s:gsub('%S+',string.capitalize)) end\n"
 "function string.join(t,sep) sep=sep or ','\n"
 "  local out={} for i=1,#t do out[i]=tostring(t[i]) end return table.concat(out,sep) end\n"
 /* count: đếm số lần xuất hiện KHÔNG chồng lấn của sub (plain) trong s; sub='' -> 0 */
 "function string.count(s,sub) if sub=='' then return 0 end\n"
 "  local n,i=0,1 while true do local a,b=s:find(sub,i,true) if not a then break end n=n+1 i=b+1 end return n end\n"
 /* replace: thay MỌI lần xuất hiện plain (không pattern) của find bằng repl */
 "function string.replace(s,find,repl)\n"
 "  if find=='' then return s end\n"
 "  local out,i={},1\n"
 "  while true do local a,b=s:find(find,i,true)\n"
 "    if not a then out[#out+1]=s:sub(i) break end\n"
 "    out[#out+1]=s:sub(i,a-1) out[#out+1]=repl i=b+1 end\n"
 "  return table.concat(out) end\n"
 /* pad: đệm tới bề rộng n (ĐẾM THEO KÝ TỰ UTF-8) bằng ch (mặc định ' '); ch phải 1 ký tự UTF-8 */
 "function string.pad_left(s,n,ch) ch=ch or ' ' if utf8.len(ch)~=1 then ch=' ' end\n"
 "  local len=utf8.len(s) or #s local d=n-len if d<=0 then return s end return string.rep(ch,d)..s end\n"
 "function string.pad_right(s,n,ch) ch=ch or ' ' if utf8.len(ch)~=1 then ch=' ' end\n"
 "  local len=utf8.len(s) or #s local d=n-len if d<=0 then return s end return s..string.rep(ch,d) end\n"
 /* lines: tách theo '\\n', bỏ '\\r' cuối dòng; newline cuối không sinh dòng rỗng (khớp file.read_lines) */
 "function string.lines(s)\n"
 "  local out,i,n={},1,#s\n"
 "  while i<=n do local a=s:find('\\n',i,true) local stop=a and (a-1) or n\n"
 "    local line=s:sub(i,stop) if line:sub(-1)=='\\r' then line=line:sub(1,-2) end\n"
 "    out[#out+1]=line if not a then break end i=a+1 end\n"
 "  return out end\n"
 /* Like the standard library: numbers are accepted as strings. */
 "for _,k in ipairs{'trim','ltrim','rtrim','atrim','split','contains','capitalize','title','count','replace','pad_left','pad_right','lines'} do\n"
 "  local f=string[k] string[k]=function(s,...) if type(s)=='number' then s=tostring(s) end return f(s,...) end end\n"
 "string.explode = string.split\n"
 /* ---- API gốc bổ sung (phát hiện qua kiểm toán call-site 141 script gốc) ---- */
 /* encode_uri_component: giống JS encodeURIComponent — giữ A-Za-z0-9 và -_.!~*'() ; còn lại %XX (UTF-8 byte, hoa). */
 "do local percent = {} for i = 0, 255 do percent[string.char(i)] = string.format('%%%02X', i) end\n"
 "function string.encode_uri_component(s) return (tostring(s):gsub(\"[^%w%-_%.!~%*'%(%)]\", percent)) end end\n"
 /* table.deep_print(t): in bảng lồng nhau ra log (qua print) và trả chuỗi đã in. Bảng lặp vòng -> '<vòng>'. */
 "function table.deep_print(t)\n"
 "  local seen, out = {}, {}\n"
 "  local function key(k) if type(k)=='string' and k:match('^[%a_][%w_]*$') then return k end return '['..(type(k)=='string' and string.format('%q',k) or tostring(k))..']' end\n"
 "  local function walk(x, d)\n"
 "    if type(x) ~= 'table' then return type(x)=='string' and string.format('%q', x) or tostring(x) end\n"
 "    if seen[x] then return '<vòng>' end seen[x] = true\n"
 "    local keys = {} for k in pairs(x) do keys[#keys+1] = k end\n"
 "    table.sort(keys, function(a,b) local ta,tb=type(a),type(b) if ta~=tb then return ta<tb end if ta=='number' or ta=='string' then return a<b end return tostring(a)<tostring(b) end)\n"
 "    local pad, lines = string.rep('  ', d+1), {}\n"
 "    for _,k in ipairs(keys) do lines[#lines+1] = pad..key(k)..' = '..walk(x[k], d+1)..',' end\n"
 "    seen[x] = nil\n"
 "    if #lines == 0 then return '{}' end\n"
 "    return '{\\n'..table.concat(lines,'\\n')..'\\n'..string.rep('  ', d)..'}' end\n"
 "  local s = walk(t, 0) print(s) return s end\n"
 /* table.show: in (sys.log) và trả chuỗi dump có nhãn 'name = {...}'. */
 "function table.show(t, name)\n"
 "  local body = (table.deep_dump(t)):gsub('^return ', '')\n"
 "  local s = (name and (tostring(name)..' = ') or '')..body\n"
 "  sys.log(s) return s\n"
 "end\n"
 /* file.find(pattern) dùng bản C (glob POSIX, 1 tham số) khớp bản gốc XXTouch — đăng ký ở luaL_Reg.
    file.find_in_dir(dir,pat): tiện ích đệ quy theo chuỗi con (giữ lại để tương thích nội bộ). */
 "function file.find_in_dir(dir,pat,_d) _d=_d or 0 local out={} if _d>64 then return out end local items=file.list(dir) if not items then return out end\n"
 "  for _,nm in ipairs(items) do local full=dir..'/'..nm\n"
 "    if pat==nil or pat=='' or string.contains(nm,pat) then out[#out+1]=full end\n"
 "    if file.is_dir(full) and not file.is_link(full) then local sub=file.find_in_dir(full,pat,_d+1) for _,v in ipairs(sub) do out[#out+1]=v end end end\n"  /* bỏ qua symlink dir -> không lặp vô hạn */
 "  return out end\n"
 /* đường dẫn (thuần chuỗi, không IO) */
 "function file.name(p) if p:match('^/+$') then return '/' end return ((p):gsub('/+$','')):match('[^/]*$') end\n"           /* basename; root -> '/' */
 "function file.dir(p) if p:match('^/+$') then return '/' end local s=(p):gsub('/+$','') local d=s:match('^(.*)/[^/]*$') if d=='' then return '/' end return d or '.' end\n"  /* dirname; root -> '/' */
 "function file.ext(p) return (file.name(p):match('^.+%.([^.]+)$')) or '' end\n"     /* đuôi (yêu cầu có tên trước dấu chấm -> '.env' không có đuôi) */
 "function file.base(p) local n=file.name(p) local e=file.ext(p) if e=='' then return n end return n:sub(1,#n-#e-1) end\n"  /* tên không đuôi; giữ tên ẩn '.env' */
 /* loại: file/dir/link/nil (symlink -> 'link', kể cả link gãy) */
 "function file.type(path) if file.is_link(path) then return 'link' end if not file.exists(path) then return nil end if file.is_dir(path) then return 'dir' end return 'file' end\n"
 /* thread: mô hình HỢP TÁC trên coroutine (engine chạy TUẦN TỰ 1 lua_State — KHÔNG phải thread OS tiền trưng).
    Cung cấp tên 'thread.*' tiện dụng; bản chất là coroutine. */
 "do local co = coroutine thread = {} for _, n in ipairs{'create','resume','yield','status','wrap','running','isyieldable','close'} do local f = co[n] if f then thread[n] = function(...) return f(...) end end end end\n"      /* functions of their own: error texts name coroutine.* */
 "function thread.start(fn,...) local co=coroutine.create(fn) local ok,e=coroutine.resume(co,...) return co,ok,e end\n"
 /* file bổ sung (thuần) */
 "file.exist = file.exists\n"                                  /* alias */
 "function file.save(path, data) return file.write(path, data) end\n"  /* alias ghi */
 /* relative(from, to): đường dẫn 'to' tương đối so với thư mục 'from' (thuần chuỗi, POSIX '/') */
 "function file.relative(from, to)\n"
 "  local function parts(p) local t={} for seg in tostring(p):gmatch('[^/]+') do if seg~='.' then t[#t+1]=seg end end return t end\n"
 "  local a, b = parts(from), parts(to)\n"
 "  local i=1 while a[i] and b[i] and a[i]==b[i] do i=i+1 end\n"
 "  local out={} for _=i,#a do out[#out+1]='..' end for j=i,#b do out[#out+1]=b[j] end\n"
 "  if #out==0 then return '.' end return table.concat(out,'/') end\n"
 /* json tiện ích tệp */
 "function json.load(path) local s=file.read(path) if not s then return nil,'json.load: không đọc được '..tostring(path) end return json.decode(s) end\n"
 "function json.dump(path, v, pretty) local s, e=json.encode(v, pretty) if not s then return nil, e end return file.write(path, s) end\n"
 /* tên gốc XXTouch: file.reads/writes/appends = read/write/append; sys.mkdir_p = file.mkdir (đệ quy) */
 "file.reads = file.read\n"
 "file.writes = file.write\n"
 "file.appends = file.append\n"
 "sys.mkdir_p = file.mkdir\n"
 /* device.lock_screen(): như bấm nút nguồn — nhấn LOCK (Consumer 0x0C:0x30) qua HID. Cần quyền HID
    (READY-PENDING-PERMISSION); không có HID -> nil, lỗi rõ (không giả khoá). */
 "function device.lock_screen() local ok, e = key.press('LOCK') if not ok then return nil, e end return true end\n"
 /* cv.put_text(img, text, x, y[, size=17[, rgb=0]]) → img: vẽ chữ bằng new_text_image rồi merge tại (x,y). */
 "function cv.put_text(img, text, x, y, size, rgb)\n"
 "  local t = image.new_text_image(tostring(text), size or 17, rgb or 0)\n"
 "  if not t then return img end\n"
 "  return img:merge(t, x or 1, y or 1)\n"
 "end\n"
 /* crypto.digest(algo, data[, raw]) — bằng chứng: crypto.digest('sha1',msg,true). raw=true → byte thô, ngược lại hex. */
 "crypto = crypto or {}\n"
 "function crypto.digest(algo, data, raw)\n"
 "  local f = ({md5=utils.md5, sha1=utils.sha1, sha256=utils.sha256, sha512=utils.sha512})[algo]\n"
 "  if not f then error('crypto.digest: thuật toán không hỗ trợ: '..tostring(algo)) end\n"
 "  local hex = f(data or '')\n"
 "  if raw then return utils.hex_decode(hex) end\n"
 "  return hex\n"
 "end\n"
 /* crypto.hmac(algo,key,msg[,raw]) — HMAC chuẩn RFC2104 (block 64B cho md5/sha1/sha256), dùng crypto.digest raw + XOR Lua 5.4. */
 "function crypto.hmac(algo, key, msg, raw)\n"
 "  local blk = algo == 'sha512' and 128 or 64\n"
 "  key = key or ''\n"
 "  if #key > blk then key = crypto.digest(algo, key, true) end\n"
 "  if #key < blk then key = key .. string.rep('\\0', blk - #key) end\n"
 "  local ip, op = {}, {}\n"
 "  for i=1,blk do local b = key:byte(i); ip[i]=string.char(b ~ 0x36); op[i]=string.char(b ~ 0x5c) end\n"
 "  local inner = crypto.digest(algo, table.concat(ip) .. (msg or ''), true)\n"
 "  return crypto.digest(algo, table.concat(op) .. inner, raw)\n"
 "end\n"
 /* crypto.random(n) — n byte ngẫu nhiên mật mã (host CSPRNG qua utils.random_bytes). */
 "function crypto.random(n) return utils.random_bytes(n) end\n"
 /* crypto.pbkdf2(password,salt,iterations,dklen[,algo='sha256']) — PBKDF2 (RFC2898) dựng trên crypto.hmac. Thuần Lua, test được Linux. */
 "function crypto.pbkdf2(password, salt, iterations, dklen, algo)\n"
 "  algo = algo or 'sha256'\n"
 "  iterations = math.floor(iterations or 1); dklen = math.floor(dklen or 32)\n"
 "  assert(iterations >= 1, 'crypto.pbkdf2: iterations >= 1')\n"
 "  assert(dklen >= 1 and dklen <= 1024, 'crypto.pbkdf2: dklen trong [1,1024]')\n"
 "  password = password or ''; salt = salt or ''\n"
 "  local hlen = #crypto.hmac(algo, password, '', true)\n"
 "  local blocks = math.ceil(dklen / hlen); local out = {}\n"
 "  for i = 1, blocks do\n"
 "    local idx = string.char((i>>24)&0xff,(i>>16)&0xff,(i>>8)&0xff,i&0xff)\n"
 "    local u = crypto.hmac(algo, password, salt .. idx, true); local t = u\n"
 "    for _ = 2, iterations do\n"
 "      u = crypto.hmac(algo, password, u, true)\n"
 "      local tb = {}\n"
 "      for j = 1, hlen do tb[j] = string.char(t:byte(j) ~ u:byte(j)) end\n"
 "      t = table.concat(tb)\n"
 "    end\n"
 "    out[i] = t\n"
 "  end\n"
 "  return table.concat(out):sub(1, dklen)\n"
 "end\n"
 /* base64.encode/decode — tên gốc, ánh xạ utils (bằng chứng: base64.encode(sha1_raw)) */
 "base64 = base64 or {}\n"
 "base64.encode = utils.base64_encode\n"
 "base64.decode = utils.base64_decode\n"
 /* sys.zeversion — chuỗi phiên bản (adaptation = sys.xtversion; chữ ký gốc chưa đủ bằng chứng) */
 "if not sys.zeversion then sys.zeversion = sys.xtversion end\n"

 /* vocr.ocr_screen — tên gốc: OCR toàn màn hình = screen.ocr (cần quyền chụp). vocr.ocr_image/ocr_obj là native. */
 "if vocr and screen and screen.ocr and not vocr.ocr_screen then vocr.ocr_screen = screen.ocr end\n"
 /* sys.memory_info — tên gốc: bảng bộ nhớ, dựng từ available/total (used = total-available). */
 /* device: alias tên gốc XXTouch cho các hàm đã có (cùng năng lực, khác tên). */
 "if device then\n"
 "  device.vibrator = device.vibrator or device.vibrate\n"               /* vibrator = vibrate */
   "end\n"
 /* sys.net_time — giờ mạng (UNIX giây, UTC) đọc header Date của một HTTPS host (dựa http đã có).
    sys.parse_http_date: phân tích RFC1123 -> epoch UTC (thuần Lua, test được, không phụ thuộc timezone). */
 "local _MON={Jan=1,Feb=2,Mar=3,Apr=4,May=5,Jun=6,Jul=7,Aug=8,Sep=9,Oct=10,Nov=11,Dec=12}\n"
 "local function _moc_days_civil(y,m,d) if m<=2 then y=y-1 end local era=((y>=0) and y or (y-399))//400\n"
 "  local yoe=y-era*400 local mp=(m>2) and (m-3) or (m+9) local doy=(153*mp+2)//5+d-1\n"
 "  local doe=yoe*365+yoe//4-yoe//100+doy return era*146097+doe-719468 end\n"
 "function sys.parse_http_date(s) if type(s)~='string' then return nil end\n"
 "  local dd,mon,yy,hh,mm,ss=s:match('(%d%d?) (%a%a%a) (%d%d%d%d) (%d%d):(%d%d):(%d%d)')\n"
 "  if not dd then return nil end local m=_MON[mon] if not m then return nil end\n"
 "  return _moc_days_civil(tonumber(yy),m,tonumber(dd))*86400+tonumber(hh)*3600+tonumber(mm)*60+tonumber(ss) end\n"
 /* cloud_ocr.ocr — OCR qua DỊCH VỤ NGOÀI, KIỂM SOÁT DỮ LIỆU: mặc định KHÔNG gửi gì (endpoint=nil);
    phải cloud_ocr.configure(url[,headers]) mới gửi. Nhận chuỗi ảnh hoặc object ảnh (dùng :png()). */
 "cloud_ocr = cloud_ocr or {}\n"
 "function cloud_ocr.configure(url,headers) cloud_ocr.endpoint=url cloud_ocr.headers=headers return true end\n"
 "function cloud_ocr.ocr(data,opts) local ep=(opts and opts.endpoint) or cloud_ocr.endpoint\n"
 "  if not ep then return nil,'cloud_ocr.ocr: chưa cấu hình endpoint (kiểm soát dữ liệu: mặc định KHÔNG gửi ra ngoài)' end\n"
 "  local body if type(data)=='string' then body=data\n"
 "  elseif type(data)=='userdata' and type(data.png)=='function' then body=data:png()\n"
 "  else return nil,'cloud_ocr.ocr: cần chuỗi ảnh hoặc object ảnh' end\n"
 "  if not body then return nil,'cloud_ocr.ocr: không lấy được dữ liệu ảnh' end\n"
 "  local resp,status=http.request({url=ep,method='POST',body=body,headers=(opts and opts.headers) or cloud_ocr.headers,timeout=(opts and opts.timeout) or 30})\n"
 "  if resp==nil then return nil, status or 'cloud_ocr.ocr: http thất bại' end\n"
 "  if type(status)=='number' and status>=400 then return nil,'cloud_ocr.ocr: HTTP '..status end\n"
 "  return resp,status end\n"
 /* vocr.report_error — gốc gửi báo lỗi tới dịch vụ VOCR; XtouchPR KHÔNG có dịch vụ đó (kiểm soát dữ liệu):
    chỉ ghi LOG CỤC BỘ và trả nil,lý do — không báo "đã gửi" giả. */
 "if vocr then function vocr.report_error(info)\n"
 "  local msg if type(info)=='string' then msg=info elseif info==nil then msg='(nil)' else msg=json.encode(info) or tostring(info) end\n"
 "  sys.log('vocr.report_error: '..msg) return nil,'vocr.report_error: không có dịch vụ VOCR — chỉ ghi log cục bộ' end end\n"
 /* utils.launch_args / is_launch_via_app — đọc tham số khởi chạy do HOST đặt vào global
    _MOC_LAUNCH_ARGS (bảng) / _MOC_LAUNCHED_VIA_APP (bool) trước khi chạy script; mặc định an toàn. */
 "function utils.launch_args() local a=_MOC_LAUNCH_ARGS if type(a)=='table' then return a end return {} end\n"
 "function utils.is_launch_via_app() return _MOC_LAUNCHED_VIA_APP==true end\n"
 /* lfs (LuaFileSystem) tối giản — ánh xạ file.* + sys.stat theo API CÔNG KHAI của lfs (không đoán) */
 "lfs = lfs or {}\n"
 "lfs.mkdir, lfs.rmdir, file._mkdir, file._rmdir = file._mkdir, file._rmdir\n"
 "function lfs.touch(p, ...) local ok, e = file.touch(p, ...) if ok then return true end return nil, e end\n"
 "function lfs.currentdir() return sys.realpath('.') end\n"
 "function lfs.chdir(_) return nil,'lfs.chdir: không hỗ trợ (sandbox iOS)' end\n"
 "local function lfs_mode(ty) return ({regular='file',directory='directory',link='link',['character device']='char device',['block device']='block device',fifo='named pipe',socket='socket'})[ty] or 'other' end\n"
 "local function lfs_attributes(p, req, lookup)\n"
 "  local s = lookup(p); if not s then return nil,'cannot obtain attributes' end\n"
 "  local a = {mode=lfs_mode(s.type), size=s.st_size, modification=s.st_mtime, access=s.st_atime, change=s.st_ctime,\n"
 "             permissions=s.st_mode, nlink=s.st_nlink, uid=s.st_uid, gid=s.st_gid, dev=s.st_dev, ino=s.st_ino,\n"
 "             rdev=s.st_rdev, blksize=s.st_blksize, blocks=s.st_blocks}\n"
 "  if type(req)=='string' then return a[req] end\n"
 "  if type(req)=='table' then for k,v in pairs(a) do req[k]=v end return req end\n"
 "  return a\n"
 "end\n"
 "function lfs.attributes(p, req) return lfs_attributes(p, req, sys.stat) end\n"
 "function lfs.symlinkattributes(p, req) return lfs_attributes(p, req, sys.lstat) end\n"
 "function lfs.dir(p)\n"
 "  local items, e = file.list(p) if not items then error('cannot open '..tostring(p)..': '..tostring(e), 2) end\n"      /* as LuaFileSystem: an unreadable folder is an ERROR, not an empty one */
 "  local seq = {'.', '..'}\n"
 "  for _,v in ipairs(items) do if v~='.' and v~='..' then seq[#seq+1]=v end end\n"
 "  local i=0\n"
 "  return function() i=i+1; return seq[i] end\n"
 "end\n"
 /* Biến đường dẫn GỐC XXTouch (XXT_*_PATH) theo bố cục 1ferver, gốc = thư mục dữ liệu app (Documents).
    Biến không có nghĩa trên iOS non-JB (trình cài IPA) = nil. */
 "do local home = app and app.data_path and app.data_path()\n"
 "  local bundle = app and app.bundle_path and app.bundle_path()\n"
 "  if home then\n"
 "    XXT_HOME_PATH = home  XXT_BIN_PATH = home..'/bin'  XXT_LUA_PATH = home..'/lua'\n"
 "    XXT_SCRIPTS_PATH = home..'/lua/scripts'  XXT_RES_PATH = home..'/res'  XXT_LOG_PATH = home..'/log'\n"
 "    XXT_CACHES_PATH = home..'/caches'  XXT_LIB_PATH = home..'/lib'  XXT_MODELS_PATH = home..'/models'\n"
 "    XXT_TESSDATA_PATH = home..'/tessdata'  XXT_SNIPPETS_PATH = home..'/snippets'  XXT_WEB_PATH = home..'/web'\n"
 "    XXT_DAEMONS_PATH = home..'/daemons'  XXT_UISERVICES_PATH = home..'/uiservices'  XXT_CERT_PATH = home..'/cert'\n"
 "    XXT_CONF_FILE_NAME = home..'/1ferver.conf'\n"
 "    for _,d in ipairs({XXT_SCRIPTS_PATH, XXT_RES_PATH, XXT_LOG_PATH, XXT_CACHES_PATH, XXT_LIB_PATH, XXT_MODELS_PATH, XXT_TESSDATA_PATH}) do file.mkdir(d) end\n"
 "  end\n"
 "  XXT_EXE_PATH = bundle  XXT_SYSTEM_PATH = bundle  XXT_EXPLORER_APP_PATH = bundle\n"
 "end\n"
 /* require: package.preload (module nội bộ) -> .lua NGƯỜI DÙNG theo package.path (thư mục dữ liệu app).
    As the original: folders in its order, './' first, any name (a whole path without ".lua" works from '/'), a BOM or a first line with '#' is passed over. Nothing is loaded from .so files. */
 "package = { preload = {}, loaded = {}, config = '/\\n;\\n?\\n!\\n-\\n' }\n"
 /* như Lua 5.3/5.4 chuẩn: require('string'|'table'|'math'|'coroutine'|'io'|'os'|'utf8'|'debug'|'_G'|'package') trả thư viện
    đã mở (LuaPanda và nhiều module thuần Lua gọi require('math') …) — trước đây báo "module không có". */
 "do local L = package.loaded for _, k in ipairs({'string','table','math','coroutine','io','os','utf8','debug'}) do L[k] = _G[k] end L._G = _G L.package = package end\n"
 "package.path = './?.lua;./?/init.lua'..(XXT_HOME_PATH and ';'..XXT_LUA_PATH..'/?.lua;'..XXT_LUA_PATH..'/?/init.lua;'..XXT_SCRIPTS_PATH..'/?.lua;'..XXT_SCRIPTS_PATH..'/?/init.lua' or '')\n"
 "function package.searchpath(...)\n"
 "  local name, path, sep, rep = ... path = path or package.path\n"
 "  for i = 1, 2 do local v = i == 1 and name or i == 2 and path if type(v) ~= 'string' and type(v) ~= 'number' then local at = debug.getinfo(2, 'l') at = at and at.currentline > 0 error((\"bad argument #%d to '%s' (string expected, got %s)\"):format(i, at and 'searchpath' or 'package.searchpath', select('#', ...) < i and 'no value' or i == 1 and type(name) or type(path)), at and 2 or 0) end end\n"
 "  sep, rep = tostring(sep or '.'), tostring(rep or '/') local n, tried = tostring(name), {} if sep ~= '' then n = n:gsub(sep:gsub('%p', '%%%0'), function() return rep end) end\n"
 "  for tpl in tostring(path):gmatch('[^;]+') do\n"
 "    if n:sub(1, 1) == '/' then tpl = tpl:gsub('^%./%?', '?') end local p = tpl:gsub('%?', function() return n end)\n"
 "    if file.exists(p)=='file' then return p end tried[#tried+1] = p end\n"
 "  for i, p in ipairs(tried) do tried[i] = \"\\n\\tno file '\"..p..\"'\" end return nil, table.concat(tried) end\n"
 "local function _req_done(name, m) if m ~= nil then package.loaded[name] = m end\n"
 "  if package.loaded[name] == nil then package.loaded[name] = true end return package.loaded[name] end\n"
 /* The four searchers of standard Lua; the two for C libraries find nothing. */
 "package.searchers = {\n"
 "  function(name) local ld = package.preload[name] if ld then return ld end return \"\\n\\tno field package.preload['\"..tostring(name)..\"']\" end,\n"
 "  function(name) if type(package.path) ~= 'string' and type(package.path) ~= 'number' then error(\"'package.path' must be a string\", 0) end local p, why = package.searchpath(name, package.path) if not p then return why end\n"
 "    local src, e = file.read(p) if not src then error(\"error loading module '\"..name..\"' from file '\"..p..\"':\\n\\t\"..tostring(e), 3) end\n"
 "    src = src:gsub('^\\239\\187\\191', '') if src:byte() == 35 then src = src:gsub('^[^\\n]*', '', 1) end\n"
 "    local f, ce = load(src, '@'..p) if not f then error(\"error loading module '\"..name..\"' from file '\"..p..\"':\\n\\t\"..ce, 3) end return f, p end,\n"
 "  function() end, function() end }\n"
  /* The two hooks are for been_require of the handbook: true while a module's code runs, false again once the outermost require is over, whatever its outcome (seen on the original 2026-12-26). */
 "local _before_require, _after_require, _require_depth = function() end, function() end, 0 function package._before(fn, after) _before_require, _after_require = fn, after or _after_require end\n"
 "function require(...)\n"
 "  local name = ... if type(name) == 'number' then name = tostring(name) elseif type(name) ~= 'string' then error(\"bad argument #1 to 'require' (string expected, got \"..(select('#', ...) == 0 and 'no value' or type(name))..\")\", 2) end\n"
 "  if _require_depth == 0 then _after_require() end if package.loaded[name] then return package.loaded[name] end\n"
 "  local why = {}\n"
 "  for i, find in ipairs(package.searchers) do\n"
 "    local f, from = find(name)\n"
 "    if type(f) == 'function' then\n"
 "      _before_require() _require_depth = _require_depth + 1 local ok, m = pcall(f, name, from) _require_depth = _require_depth - 1 if _require_depth == 0 then _after_require() end if not ok then error(type(m) == 'string' and (m:gsub('^xtouchpr:%d+: ', '')) or m, 2) end return _req_done(name, m)\n"
 "    elseif type(f) == 'string' then why[#why+1] = f end\n"
 "  end\n"
 "  error(\"module '\"..tostring(name)..\"' not found:\"..table.concat(why), 2)\n"
 "end\n"
 /* lfs qua require */
 /* module dm (= dm.lua gốc: SetPath/SetDict/LoadDict/UseDict/FindStr/FindMatrix/Ocr + tên camelCase/snake_case)
    và matrix_dict.load_file (đọc qua file.read -> cùng chính sách đường dẫn). Mã tự viết; lõi: iOS/MatrixDict.c. */
 "package.preload['dm'] = function()\n"
 "  local dicts, root, used = {}, XXT_RES_PATH or '', 0\n"
 "  -- Words and order of the checks: 1.3.8-20261225, 29 Dec 2026.\n"
 "  local function arg(i, what)                          -- in the words of the Lua library, with the name the caller used\n"
 "    local d = debug.getinfo(3, 'n') local n = d and d.name          -- 1 this one, 2 given, 3 the function, 4 the script\n"
 "    error((\"bad argument #%d to %s (%s)\"):format(i, n and (d.namewhat ~= '' and d.namewhat .. ' ' or '') .. \"'\" .. n .. \"'\" or \"'?'\", what), 4)\n"
 "  end\n"
 "  local function got(n, i, v) return i > n and 'no value' or type(v) end\n"
 "  local function rect_of(fn, x1, y1, x2, y2)\n"
 "    x1, y1, x2, y2 = math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2)\n"
 "    if x2 < x1 or y2 < y1 then return nil, ('bad argument rect(%d, %d, %d, %d) to `%s`'):format(x1, y1, x2, y2, fn) end\n"
 "    return x1, y1, x2, y2\n"
 "  end\n"
 "  local function picture(x1, y1, x2, y2)\n"
 "    if x1 == 0 and y1 == 0 and x2 == 0 and y2 == 0 then return screen.image(), 0, 0 end   -- four zeros: the whole screen\n"
 "    return screen.image(x1, y1, x2, y2), x1, y1\n"
 "  end\n"
 "  -- 'RRGGBB-LLLLLL,...' ('|' = ','): 1 to 6 hexadecimal digits each -> {{color, offset}, ...}\n"
 "  local function colors(v)\n"
 "    local t = {}\n"
 "    for part in (v:gsub('|', ',') .. ','):gmatch('([^,]*),') do\n"
 "      local c, o = part:match('^%s*(%x+)%s*%-%s*(%x+)%s*$')\n"
 "      if not c or #c > 6 or #o > 6 then return nil end\n"
 "      t[#t + 1] = { tonumber(c, 16), tonumber(o, 16) }\n"
 "    end\n"
 "    return t\n"
 "  end\n"
 "  local function sim100(s) s = math.floor(s * 100) return s > 100 and 100 or s < 0 and 0 or s end\n"
 "  local function shift(boxes, dx, dy) local out = {} for i, b in ipairs(boxes) do out[i] = { word = b.word, x = b.x + dx, y = b.y + dy, w = b.w, h = b.h } end return out end\n"
 "  -- The checks of the three searches: kinds is 'n' a number, 's' a text, one letter for every argument.\n"
 "  local function given(kinds, n, a)\n"
 "    for i = 1, #kinds do\n"
 "      local v = a[i]\n"
 "      if kinds:sub(i, i) == 'n' then a[i] = tonumber(v) if not a[i] then arg(i, 'number expected, got ' .. got(n, i, v)) end\n"
 "      elseif kinds:sub(i, i) == 'i' then local x = tonumber(v) a[i] = x and math.tointeger(x) if not a[i] then arg(i, x and 'number has no integer representation' or 'integer expected, got ' .. got(n, i, v)) end\n"
 "      else if type(v) ~= 'string' and type(v) ~= 'number' then arg(i, 'string expected, got ' .. got(n, i, v)) end a[i] = tostring(v) end\n"
 "    end\n"
 "    return a\n"
 "  end\n"
 "  -- Lines that are no dots of a character are left out without a word, as there.\n"
 "  local function dict_of(text)\n"
 "    local d = matrix_dict.new()\n"
 "    for line in text:gsub('^\\xEF\\xBB\\xBF', ''):gmatch('[^\\r\\n]+') do\n"
 "      if line:match('%S') then\n"
 "        local n, why = d:add_with_string(line)\n"
 "        if n ~= 1 and tostring(why):find('MiB', 1, true) then error('`LoadDict`: ' .. why, 3) end       -- a limit of ours, not a wrong line: half a dictionary would find half the words\n"
 "      end\n"
 "    end\n"
 "    return d\n"
 "  end\n"
 "  local function reason(e) return tostring(e):match('cannot obtain information.*') end\n"
 "  local function set_path(...)\n"
 "    local a = given('s', select('#', ...), { ... })\n"
 "    local kind, e = file.exists(a[1])\n"
 "    if kind ~= 'directory' then error('`SetPath`: ' .. (not kind and reason(e) or ('`%s` is not a directory'):format(a[1])), 2) end\n"
 "    root = a[1]\n"
 "  end\n"
 "  local function set_dict(...)\n"
 "    local a = given('is', select('#', ...), { ... })\n"
 "    local p = root .. '/' .. a[2]\n"
 "    local kind, e = file.exists(p)\n"
 "    if kind ~= 'file' then error('`SetDict`: ' .. (not kind and (reason(e) or (\"cannot obtain information from file '%s': No such file or directory\"):format(p)) or ('`%s` is not a file'):format(p)), 2) end\n"
 "    local s, why = file.read(p) if not s then error('`SetDict`: ' .. tostring(why), 2) end\n"
 "    dicts[a[1]] = dict_of(s)\n"
 "  end\n"
 "  local function load_dict(...) local a = given('is', select('#', ...), { ... }) dicts[a[1]] = dict_of(a[2]) end\n"
 "  local function use_dict(...) used = given('i', select('#', ...), { ... })[1] end\n"
 "  local function color_words(i, fn, v) return ('bad argument #%d to `%s` string as `XXXXXX-XXXXXX,...` expected (got `%s`)'):format(i, fn, v) end\n"
 "  local function current(fn) return dicts[used], ('`%s`: no dictionary loaded for index %d'):format(fn, used) end\n"
 "  local function find_str(...)\n"
 "    local a = given('nnnnssn', select('#', ...), { ... })\n"
 "    local x1, y1, x2, y2 = rect_of('FindStr', a[1], a[2], a[3], a[4]) if not x1 then error(y1, 2) end\n"
 "    local ct = colors(a[6]) if not ct then error(color_words(6, 'FindStr', a[6]), 2) end\n"
 "    local d, why = current('FindStr') if not d then error(why, 2) end\n"
 "    local words = {} for w in a[5]:gmatch('[^|]+') do words[#words + 1] = w end\n"
 "    if #words == 0 or d:count() == 0 then return false, -1, -1, {} end\n"
 "    local img, ox, oy = picture(x1, y1, x2, y2) img:binaryzation(ct)\n"
 "    local x, y, boxes = img:dm_find_str(d, { sim = sim100(a[7]), find = words })\n"
 "    if x ~= -1 then return true, ox + x, oy + y, shift(boxes, ox, oy) end\n"
 "    return false, -1, -1, {}\n"
 "  end\n"
 "  local function ocr(...)\n"
 "    local a = given('nnnnsn', select('#', ...), { ... })\n"
 "    local x1, y1, x2, y2 = rect_of('Ocr', a[1], a[2], a[3], a[4]) if not x1 then error(y1, 2) end\n"
 "    local ct = colors(a[5]) if not ct then error(color_words(5, 'Ocr', a[5]), 2) end\n"
 "    local d, why = current('Ocr') if not d then error(why, 2) end\n"
 "    if d:count() == 0 then return '', {} end\n"
 "    local img, ox, oy = picture(x1, y1, x2, y2) img:binaryzation(ct)\n"
 "    local text, boxes = img:dm_ocr(d, sim100(a[6]))\n"
 "    return text, shift(boxes, ox, oy)\n"
 "  end\n"
 "  local function find_matrix(...)\n"
 "    local a = given('nnnnssn', select('#', ...), { ... })\n"
 "    local x1, y1, x2, y2 = rect_of('FindMatrix', a[1], a[2], a[3], a[4]) if not x1 then error(y1, 2) end\n"
 "    local d, words, idx = matrix_dict.new(), {}, 0\n"
 "    for line in a[5]:gmatch('[^\\n]+') do\n"
 "      idx = idx + 1\n"
 "      if line:match('%S') then\n"
 "        if d:add_with_string(line) ~= 1 then error(('bad argument #5[%d] to `FindMatrix` matrix_string expected (got `%s`)'):format(idx, line), 2) end\n"
 "        words[#words + 1] = (d:word(d:count()))\n"
 "      end\n"
 "    end\n"
 "    local ct = colors(a[6]) if not ct then error(color_words(6, 'FindMatrix', a[6]), 2) end\n"
 "    if #words == 0 then return false, -1, -1, '', {} end\n"
 "    local img, ox, oy = picture(x1, y1, x2, y2) img:binaryzation(ct)\n"
 "    local s = sim100(a[7])\n"
 "    for _, w in ipairs(words) do\n"
 "      local x, y, boxes = img:dm_find_str(d, s, w)\n"
 "      if x ~= -1 then return true, ox + x, oy + y, w, shift(boxes, ox, oy) end\n"
 "    end\n"
 "    return false, -1, -1, '', {}\n"
 "  end\n"
 "  return {\n"
 "    SetPath = set_path, SetDict = set_dict, LoadDict = load_dict, UseDict = use_dict,\n"
 "    FindStr = find_str, FindMatrix = find_matrix, Ocr = ocr,\n"
 "    setPath = set_path, setDict = set_dict, loadDict = load_dict, useDict = use_dict,\n"
 "    findStr = find_str, findMatrix = find_matrix, ocr = ocr,\n"
 "    set_path = set_path, set_dict = set_dict, load_dict = load_dict, use_dict = use_dict,\n"
 "    find_str = find_str, find_matrix = find_matrix,\n"
 "    _VERSION = '0.1.2',                              -- the version of dm.lua whose calls these are (its _AUTHOR is not repeated: this code is not his)\n"
 "  }\n"
 "end\n"
 "function matrix_dict.load_file(p)\n"
 "  if type(p) ~= 'string' then error('bad argument #1 to `matrix_dict.load_file` (string expected)', 2) end\n"
 "  local s, e = file.read(p)\n"
 "  if not s then return nil, 'matrix_dict.load_file: ' .. tostring(e) end\n"
 "  return matrix_dict.load_string(s)\n"
 "end\n"
 "package.preload['lfs'] = function() return lfs end\n"
 /* posix.* (luaposix) — chỉ các hàm ánh xạ được năng lực THẬT; hàm không back được thì KHÔNG cấp (require module đó sẽ lỗi rõ ràng). */
 "package.preload['posix.unistd'] = function() return {\n"
 "  getpid = function() return sys.getpid() end,\n"
 "  getppid = function() return sys.getppid() end,\n"
 "  getcwd = function() return sys.realpath('.') end,\n"
 "  sleep = function(n) sys.sleep(n or 0); return 0 end,\n"
 "  access = function(p) return file.exists(p) and 0 or -1 end,\n"
 "} end\n"
 "package.preload['posix.sys.stat'] = function() return {\n"
 "  stat = function(p) return sys.stat(p) end,\n"
 "  lstat = function(p) return sys.lstat(p) end,\n"
 "} end\n"
 "package.preload['posix.time'] = function() return {\n"
 "  time = function() return math.floor(sys.time()) end,\n"
 "  gettimeofday = function() local t=sys.time() return {tv_sec=math.floor(t), tv_usec=math.floor((t%1)*1e6)} end,\n"
 "} end\n"
 "package.preload['posix.stdlib'] = function() return {\n"
 "  realpath = function(p) return sys.realpath(p) end,\n"
 "} end\n"
 "package.preload['posix.syslog'] = function() return {\n"   /* ánh xạ sys.log; hằng LOG_* = 0 (adaptation) */
 "  openlog = function() end, closelog = function() end,\n"
 "  syslog = function(_, msg) sys.log(tostring(msg)) end,\n"
 "  LOG_EMERG=0,LOG_ALERT=1,LOG_CRIT=2,LOG_ERR=3,LOG_WARNING=4,LOG_NOTICE=5,LOG_INFO=6,LOG_DEBUG=7,\n"
 "} end\n"
 /* posix hợp nhất: require 'posix' trả bảng gộp các submodule đã hỗ trợ */
 "package.preload['posix'] = function()\n"
 "  local p = {}\n"
 "  for _,m in ipairs({'posix.unistd','posix.sys.stat','posix.time','posix.stdlib','posix.syslog'}) do\n"
 "    for k,v in pairs(require(m)) do p[k]=v end\n"
 "  end\n"
 "  return p\n"
 "end\n"
 /* ---- path.*: quản lý đường dẫn runtime thống nhất (thuần Lua, dựng trên app.*) ---- */
 "path = {}\n"
 "function path.join(...)\n"
 "  local n = select('#', ...)\n"
 "  local r = ''\n"
 "  for i = 1, n do\n"
 "    local s = select(i, ...)\n"
 "    if s ~= nil then\n"                                  /* bỏ qua nil, không dừng giữa chừng */
 "      s = tostring(s)\n"
 "      if r == '' then r = s\n"                           /* thành phần đầu: GIỮ nguyên (bảo toàn '/') */
 "      else\n"
 "        s = s:gsub('^/+', '')\n"
 "        if s ~= '' then\n"
 "          if r:sub(-1) == '/' then r = r .. s else r = r .. '/' .. s end\n"
 "        end\n"
 "      end\n"
 "    end\n"
 "  end\n"
 "  return r\n"
 "end\n"
 "function path.data()   return app.data_path() end\n"
 "function path.bundle() return app.bundle_path() end\n"
 "function path.sub(name) local d = app.data_path(); if not d then return nil end return path.join(d, name) end\n"
 /* Up to 0.49 the folders were named scripts, images and logs: one that a script has made stays the answer, else the folder the engine really uses. */
 "function path.kept(old, name) local p = path.sub(old); if p and file.is_dir(p) then return p end return path.sub(name) end\n"
 "function path.scripts() return path.kept('scripts', 'lua/scripts') end\n"
 "function path.lua()     return path.sub('lua') end\n"
 "function path.images() return path.kept('images', 'res') end\n"
 "function path.logs() return path.kept('logs', 'log') end\n"
 "function path.config()  return path.sub('config') end\n"
 /* Ánh xạ đường dẫn XXTouch cũ vào sandbox XtouchPR. KHÔNG thoát sandbox:
    chỉ nhận tiền tố 1ferver đã biết, ghép phần đuôi vào data_path. Không khớp -> trả nguyên path. */
 "function path.remap_legacy(p)\n"
 "  p = tostring(p or '')\n"
 "  local d = app.data_path()\n"
 "  if not d then return nil, 'remap_legacy: data_path không khả dụng' end\n"
 "  local raw = p if p:sub(1, 13) == '/private/var/' then p = p:sub(9) end\n"
 "  if p == '/var/mobile/Media/1ferver' or p == '/var/jb/var/mobile/Media/1ferver' then return d end\n"
 "  local pres = {'/var/jb/var/mobile/Media/1ferver/', '/var/mobile/Media/1ferver/'}\n"     /* chỉ tiền tố có '/' -> đúng ranh giới thư mục */
 "  for _,pre in ipairs(pres) do\n"
 "    if p:sub(1, #pre) == pre then\n"
 "      local tail = p:sub(#pre + 1)\n"
 "      if tail == '..' or tail:sub(1,3) == '../' or tail:find('/%.%./') or tail:sub(-3) == '/..' then\n"
 "        return raw\n"                                                                    /* leaves the folder: a path like any other */
 "      end\n"
 "      return path.join(d, tail)\n"
 "    end\n"
 "  end\n"
 "  return raw\n"
 "end\n";

/* ===================== zip.* (object-model; host = minizip-ng/STORE ref) =====================
 * An toàn nằm Ở ENGINE (test được trên Linux): chống zip-slip, ngân sách chống zip-bomb, ghi file.
 * Host chỉ mở/đếm/đọc tên-kích thước/đọc byte/thêm/đóng. */
#define ZIP_MT "moc.zip"
#ifdef MOC_TEST_ZIP_LIMITS
#define ZIP_MAX_ENTRY_BYTES (4u*1024*1024)
#define ZIP_MAX_TOTAL_BYTES (8u*1024*1024)
#else
#define ZIP_MAX_ENTRY_BYTES  (64u*1024u*1024u)    /* 64 MiB / entry  */
#define ZIP_MAX_TOTAL_BYTES  (256ull*1024*1024)   /* 256 MiB tổng khi extract */
#endif
#define ZIP_MAX_ENTRIES      20000

typedef struct { void *h; int closed; } Zip;
#define ZIP_MAX_NAME 65536                                                  /* trường độ dài tên của ZIP là 16 bit */

static Zip *check_zip(lua_State *L, int idx){
    Zip *z = (Zip*)luaL_checkudata(L, idx, ZIP_MT);
    if(z->closed || !z->h) luaL_error(L, "zip: archive đã đóng");
    return z;
}
/* Ghép tên entry vào destdir một cách AN TOÀN. Trả 0 nếu an toàn (ghi vào out), -1 nếu nguy hiểm.
 * Từ chối: rỗng, tuyệt đối ('/'), có '\\', hoặc BẤT KỲ thành phần '..' (chống zip-slip). */
static int zip_safe_join(const char *dest, const char *name, char *out, size_t cap){
    if(!name || !*name) return -1;
    if(name[0]=='/') return -1;
    if(strchr(name,'\\')) return -1;
    const char *p = name;
    while(*p){
        const char *slash = strchr(p,'/');
        size_t seg = slash ? (size_t)(slash-p) : strlen(p);
        if(seg==2 && p[0]=='.' && p[1]=='.') return -1;   /* '..' */
        p = slash ? slash+1 : p+seg;
    }
    int n = snprintf(out, cap, "%s/%s", dest, name);
    if(n < 0 || (size_t)n >= cap) return -1;
    return 0;
}
/* Tạo thư mục cha cho fullpath (phần trước '/' cuối). Trả 0 OK / -1 lỗi. */
static int zip_mkparents(const char *fullpath){
    char pm[MOC_PATH_MAX]; fullpath = moc_path_map(fullpath,pm);
    size_t n = strlen(fullpath);
    char tmp[4200];
    if(n==0 || n>=sizeof tmp) return -1;
    memcpy(tmp, fullpath, n+1);
    char *last = strrchr(tmp,'/');
    if(!last) return 0;
    *last = 0;
    for(char *s = tmp+1; *s; s++){
        if(*s=='/'){ *s=0; if(mkdir_one(tmp)!=0 && errno!=EEXIST) return -1; *s='/'; }
    }
    if(tmp[0] && mkdir_one(tmp)!=0 && errno!=EEXIST) return -1;
    return 0;
}
extern int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out) __attribute__((weak));
/* The library opens files by name, as the app. When that is refused, the root helper opens the file. NULL = no. */
static void *zip_open_as_root(const char *path, int flags, const char *password, int aes){
    char pm[MOC_PATH_MAX]; const char *real = moc_path_map(path,pm); void *h = NULL; struct stat st;
    int writing = (flags & (MOC_ZIP_CREATE|MOC_ZIP_TRUNCATE)) && !(flags & MOC_ZIP_RDONLY), as = moc_root_as_app(1);
    int fd = open(real, writing ? O_RDWR : O_RDONLY), e = errno; moc_root_as_app(as);
    if(fd >= 0) close(fd);
    if(fd >= 0 || !moc_host_zip_open_fd || (e != EACCES && e != EPERM && !(writing && e == ENOENT))) return NULL;
    if((fd = open(real, (writing ? O_RDWR|O_CREAT|O_TRUNC|(flags & MOC_ZIP_EXCL ? O_EXCL : 0) : O_RDONLY)|O_NONBLOCK|O_CLOEXEC, 0644)) < 0) return NULL;
    if(fstat(fd,&st) || !S_ISREG(st.st_mode)){ close(fd); return NULL; }
    return moc_host_zip_open_fd(fd, writing, password, aes, &h) ? NULL : h;
}
static int l_zip_open(lua_State *L){
    const char *path = luaL_checkstring(L,1); if(strlen(path)!=lua_rawlen(L,1)) return luaL_argerror(L,1,"đường dẫn chứa byte NUL");
    int flags = (int)luaL_optinteger(L,2, MOC_ZIP_RDONLY);
    /* arg3: mật khẩu (tuỳ chọn). arg4: aes (mặc định true khi có mật khẩu → AES-256 WinZip). */
    const char *password = luaL_optstring(L,3, NULL);
    int aes = lua_isnoneornil(L,4) ? 1 : (lua_toboolean(L,4) ? 1 : 0);
    /* P2a: tạo userdata TRƯỚC khi gọi host → __gc sở hữu handle nếu Lua OOM longjmp */
    Zip *z = (Zip*)lua_newuserdatauv(L, sizeof(Zip), 0);
    z->h = NULL; z->closed = 0;
    luaL_setmetatable(L, ZIP_MT);
    void *h = NULL;
    char pm[MOC_PATH_MAX];
    if(password && !*password) password = NULL;
    if(moc_host_zip_open2(moc_path_map(path,pm), flags, password, aes, &h) || !h) h = zip_open_as_root(path, flags, password, aes);
    if(!h){
        lua_pushnil(L); lua_pushfstring(L, "zip.open: không mở được '%s'", path); return 2;
    }
    z->h = h;
    return 1;
}
static int l_zip_count(lua_State *L){
    Zip *z = check_zip(L,1); int n=0;
    if(moc_host_zip_count(z->h,&n)) return luaL_error(L,"zip:count thất bại");
    lua_pushinteger(L,n); return 1;
}
static int zip_idx0(lua_State *L, Zip *z, int argidx){   /* 1-based Lua → 0-based + kiểm phạm vi */
    lua_Integer i = luaL_checkinteger(L,argidx);
    int n=0; if(moc_host_zip_count(z->h,&n)) luaL_error(L,"zip: truy vấn số entry thất bại");
    if(i<1 || i>n) luaL_error(L,"zip: chỉ số %d ngoài phạm vi [1,%d]", (int)i, n);
    return (int)(i-1);
}
static int l_zip_name(lua_State *L){
    Zip *z = check_zip(L,1); int idx = zip_idx0(L,z,2);
    char *nm=(char*)lua_newuserdatauv(L,ZIP_MAX_NAME,0);
    if(moc_host_zip_entry_name(z->h,idx,nm,ZIP_MAX_NAME)) return luaL_error(L,"zip:name thất bại");
    lua_pushstring(L,nm); return 1;
}
static int l_zip_size(lua_State *L){
    Zip *z = check_zip(L,1); int idx = zip_idx0(L,z,2);
    long sz=0; if(moc_host_zip_entry_size(z->h,idx,&sz)) return luaL_error(L,"zip:size thất bại");
    lua_pushinteger(L,(lua_Integer)sz); return 1;
}
static int l_zip_read(lua_State *L){
    Zip *z = check_zip(L,1); int idx = zip_idx0(L,z,2);
    long sz=0; if(moc_host_zip_entry_size(z->h,idx,&sz)) return luaL_error(L,"zip:read thất bại");
    if(sz<0 || (size_t)sz>ZIP_MAX_ENTRY_BYTES) return luaL_error(L,"zip:read entry quá lớn (chống zip-bomb)");
    unsigned char *buf=NULL; size_t len=0; OwnBox *own=ownbox_new(L);       /* giữ bộ đệm: Lua hết bộ nhớ lúc chép vẫn trả lại */
    if(moc_host_zip_read(z->h,idx,&buf,&len) || (!buf && len)){ if(buf) free(buf); return luaL_error(L,"zip:read giải nén thất bại"); }
    own->p=buf; if(len>ZIP_MAX_ENTRY_BYTES) return luaL_error(L,"zip:read entry quá lớn");
    lua_pushlstring(L, buf?(const char*)buf:"", len);   /* copy vào Lua */
    free(buf); own->p=NULL;
    return 1;
}
static int l_zip_add(lua_State *L){
    Zip *z = check_zip(L,1);
    const char *name = luaL_checkstring(L,2);
    size_t len=0; const char *data = luaL_checklstring(L,3,&len);
    if(!*name || name[0]=='/' || strchr(name,'\\') || strlen(name)!=lua_rawlen(L,2)) return luaL_error(L,"zip:add tên entry không hợp lệ");
    if(len>ZIP_MAX_ENTRY_BYTES) return luaL_error(L,"zip:add dữ liệu quá lớn");
    if(moc_host_zip_add(z->h,name,(const unsigned char*)data,len)) return luaL_error(L,"zip:add thất bại");
    lua_pushboolean(L,1); return 1;
}
static int l_zip_add_file(lua_State *L){
    Zip *z = check_zip(L,1);
    const char *name = luaL_checkstring(L,2);
    const char *src  = luaL_checkstring(L,3);
    if(!*name || name[0]=='/' || strchr(name,'\\') || strlen(name)!=lua_rawlen(L,2) || strlen(src)!=lua_rawlen(L,3)) return luaL_error(L,"zip:add_file tên không hợp lệ");
    { const char *why = special_path(src); if(why) return luaL_error(L,"zip:add_file: %s", why); }
    FILE *f = moc_safe_fopen(src,"rb"); if(!f) return luaL_error(L,"zip:add_file mở nguồn thất bại: %s", strerror(errno));
    if(fseek(f,0,SEEK_END)!=0){ fclose(f); return luaL_error(L,"zip:add_file seek thất bại"); }
    long sz = ftell(f);
    if(sz<0 || (size_t)sz>ZIP_MAX_ENTRY_BYTES){ fclose(f); return luaL_error(L,"zip:add_file file quá lớn"); }
    rewind(f);
    unsigned char *buf = (unsigned char*)malloc(sz?(size_t)sz:1);
    if(!buf){ fclose(f); return luaL_error(L,"zip:add_file hết bộ nhớ"); }
    size_t rd = fread(buf,1,(size_t)sz,f); fclose(f);
    if(rd!=(size_t)sz){ free(buf); return luaL_error(L,"zip:add_file đọc thất bại"); }
    int rc = moc_host_zip_add(z->h,name,buf,(size_t)sz); free(buf);
    if(rc) return luaL_error(L,"zip:add_file thất bại");
    lua_pushboolean(L,1); return 1;
}
#include "ZipStream.h"
/* zip:pack(name, path [, "folder"]): a file of any size with its rights and its date, or the entry of a folder. Read and written in pieces; Stop ends it. */
#define ZIP_PIECE (256*1024)
static int l_zip_pack(lua_State *L){
    Zip *z = check_zip(L,1); const char *name = luaL_checkstring(L,2), *src = luaL_checkstring(L,3); int folder = lua_toboolean(L,4); struct stat own;
    if(!*name || strlen(name)!=lua_rawlen(L,2) || strlen(src)!=lua_rawlen(L,3)) return luaL_error(L,"zip: tên không hợp lệ");
    FILE *f = NULL;
    if(!folder){
        const char *why = special_path(src); if(why) return luaL_error(L,"%s", why);
        if(!(f = moc_safe_fopen(src,"rb"))) return luaL_error(L,"%s", strerror(errno));
    }
    if(lstat(src,&own) && stat(src,&own)){ int e = errno; if(f) fclose(f); return luaL_error(L,"%s", strerror(e)); }
    if(moc_host_zip_put(z->h,name,(int64_t)own.st_mtime,(uint32_t)own.st_mode,folder)){ if(f) fclose(f); return luaL_error(L,"không ghi được tệp ZIP"); }
    int bad = 0, stopped = 0;
    if(f){
        char *buf = (char*)malloc(ZIP_PIECE); size_t n;
        if(!buf) bad = 1;
        while(!bad && (n = fread(buf,1,ZIP_PIECE,f)) > 0){ if((stopped = stop_now())) break; if(moc_host_zip_put_data(z->h,buf,(int)n)) bad = 1; }
        if(!bad && !stopped && ferror(f)) bad = 2;
        free(buf); fclose(f);
    }
    if(moc_host_zip_put_end(z->h) && !bad) bad = 1;
    if(stopped) return stop_error(L);
    if(bad) return luaL_error(L, bad == 2 ? "đọc tệp thất bại" : "không ghi được tệp ZIP (hết chỗ trống?)");
    lua_pushboolean(L,1); return 1;
}
extern int moc_host_zip_locked(void *h) __attribute__((weak));
/* zip:locked() -> why the archive cannot be read with the password it was opened with, nil = it can. */
static int l_zip_locked(lua_State *L){
    Zip *z = check_zip(L,1); int e = moc_host_zip_locked ? moc_host_zip_locked(z->h) : 0;
    if(!e) lua_pushnil(L); else lua_pushstring(L, e == 1 ? "File is password protected" : "Invalid password");
    return 1;
}
/* "/a/../b" -> "a/b": what file.unzip makes of an absolute name or one that goes upwards. A "/" at the end stays. */
static void zip_plain_name(char *nm){
    char *w = nm, *r = nm;
    while(*r){
        while(*r=='/') r++;
        size_t n = strcspn(r,"/"); int more = r[n]=='/';
        if(n && !(n==1 && r[0]=='.') && !(n==2 && r[0]=='.' && r[1]=='.')){ memmove(w,r,n); w += n; if(more) *w++ = '/'; }
        r += n;
    }
    *w = 0;
}
/* "a/../c" -> "c", "../x" -> "x": the rest of zip_plain_name, for file.unzip. */
static void zip_real_name(char *nm){
    char *w = nm, *r = nm;
    while(*r){
        while(*r=='/') r++;
        size_t n = strcspn(r,"/"); int more = r[n]=='/';
        if(n==2 && r[0]=='.' && r[1]=='.'){ if(w>nm) w--; while(w>nm && w[-1]!='/') w--; }
        else if(n && !(n==1 && r[0]=='.')){ memmove(w,r,n); w += n; if(more) *w++ = '/'; }
        r += n;
    }
    *w = 0;
}
/* The folders of `path` below `from`. A new one that gets another folder inside keeps `when` as its date, as in the original. */
static void zip_folders(char *path, size_t from, int64_t when){
    size_t made[256]; int n = 0;
    for(size_t i = from; ; i++) if(path[i]=='/' || !path[i]){
        char c = path[i]; path[i] = 0;
        if(i > from && mkdir(path,0755)==0 && n < 256) made[n++] = i;
        path[i] = c; if(!c) break;
    }
    for(int k = n-2; k >= 0; k--){ char c = path[made[k]]; struct utimbuf t = { (time_t)when, (time_t)when }; path[made[k]] = 0; (void)utime(path,&t); path[made[k]] = c; }
}
/* Names inside an archive as UTF-8 (observed 24 Dec 2026, and as SSZipArchive documents it): written on DOS without the mark for UTF-8 = code page 437; bytes that are no UTF-8 are guessed by the
   system (Chinese archives: GBK), and spelled in hexadecimal when it has no idea. Before that such files were left out without a word. */
extern char *moc_guess_text(const char *bytes, size_t n) __attribute__((weak));       /* iOS/CompatSystem.c: free(), NULL = no idea */
static const unsigned short CP437[128] = {
    0xC7,0xFC,0xE9,0xE2,0xE4,0xE0,0xE5,0xE7,0xEA,0xEB,0xE8,0xEF,0xEE,0xEC,0xC4,0xC5,0xC9,0xE6,0xC6,0xF4,0xF6,0xF2,0xFB,0xF9,0xFF,0xD6,0xDC,0xA2,0xA3,0xA5,0x20A7,0x192,
    0xE1,0xED,0xF3,0xFA,0xF1,0xD1,0xAA,0xBA,0xBF,0x2310,0xAC,0xBD,0xBC,0xA1,0xAB,0xBB,0x2591,0x2592,0x2593,0x2502,0x2524,0x2561,0x2562,0x2556,0x2555,0x2563,0x2551,0x2557,0x255D,0x255C,0x255B,0x2510,
    0x2514,0x2534,0x252C,0x251C,0x2500,0x253C,0x255E,0x255F,0x255A,0x2554,0x2569,0x2566,0x2560,0x2550,0x256C,0x2567,0x2568,0x2564,0x2565,0x2559,0x2558,0x2552,0x2553,0x256B,0x256A,0x2518,0x250C,0x2588,0x2584,0x258C,0x2590,0x2580,
    0x3B1,0xDF,0x393,0x3C0,0x3A3,0x3C3,0xB5,0x3C4,0x3A6,0x398,0x3A9,0x3B4,0x221E,0x3C6,0x3B5,0x2229,0x2261,0xB1,0x2265,0x2264,0x2320,0x2321,0xF7,0x2248,0xB0,0x2219,0xB7,0x221A,0x207F,0xB2,0x25A0,0xA0};
static int is_utf8(const unsigned char *s){
    while(*s){
        int n = *s < 0x80 ? 0 : *s >= 0xC2 && *s < 0xE0 ? 1 : (*s & 0xF0) == 0xE0 ? 2 : *s >= 0xF0 && *s < 0xF5 ? 3 : -1; if(n < 0) return 0;
        if((*s == 0xE0 && s[1] < 0xA0) || (*s == 0xED && s[1] > 0x9F) || (*s == 0xF0 && s[1] < 0x90) || (*s == 0xF4 && s[1] > 0x8F)) return 0;
        for(s++; n; n--, s++) if((*s & 0xC0) != 0x80) return 0;
    }
    return 1;
}
static void zip_item_name(const MocZipItem *it, char *out){                             /* out: 65536 bytes */
    const unsigned char *s = (const unsigned char*)it->name; size_t n = 0, room = 65535; char *guess = NULL;
    if(it->dos){
        for(; *s && n + 3 <= room; s++){ unsigned c = *s < 0x80 ? *s : CP437[*s - 0x80]; if(c < 0x80) out[n++] = (char)c; else if(c < 0x800){ out[n++] = (char)(0xC0 | c >> 6); out[n++] = (char)(0x80 | (c & 63)); } else { out[n++] = (char)(0xE0 | c >> 12); out[n++] = (char)(0x80 | (c >> 6 & 63)); out[n++] = (char)(0x80 | (c & 63)); } }
        out[n] = 0; return;
    }
    if(is_utf8(s) || (moc_guess_text && (guess = moc_guess_text(it->name, strlen(it->name))))){ const char *p = guess ? guess : it->name; n = strlen(p); if(n > room) n = room; memcpy(out,p,n); out[n] = 0; free(guess); return; }
    for(; *s && n + 2 <= room; s++) n += (size_t)snprintf(out + n, 3, "%02x", *s);
}
static int zip_said(lua_State *L, const char *domain, int code, const char *text){
    lua_pushboolean(L,0); lua_pushfstring(L,"Error Domain=%s Code=%d \"%s\" UserInfo={NSLocalizedDescription=%s}", domain, code, text, text); return 2;
}
/* zip:unpack(folder) -> true, or false and the reason. The work of file.unzip, entry by entry in pieces, so neither the size nor the number of entries matters. What the original does with each kind of
   entry was observed on 24 Dec 2026: dates are kept, links are made, "\\" is "/", "__MACOSX/" is left out, a name that cannot be written (a folder is in its place) is passed over, a file with a wrong
   checksum stays and ends the work. Its folders and files get 0755 and the user "mobile" at the end, the ones that were there before included. A link that exists is replaced (the original stops there). */
static int l_zip_unpack(lua_State *L){
    Zip *z = check_zip(L,1); size_t base; const char *given = luaL_checklstring(L,2,&base); if(strlen(given)!=base) return luaL_argerror(L,2,"đường dẫn chứa byte NUL");
    int n = 0; if(moc_host_zip_count(z->h,&n)) return zip_said(L,"SSZipArchiveErrorDomain",-1,"failed to open zip file");
    char pm[MOC_PATH_MAX]; given = moc_path_map(given,pm); base = strlen(given); while(base>1 && given[base-1]=='/') base--;
    char *full = (char*)lua_newuserdatauv(L, base + 65536 + 8, 0), *buf = (char*)lua_newuserdatauv(L, ZIP_PIECE, 0); if(base+2 > MOC_PATH_MAX) return luaL_argerror(L,2,"đường dẫn quá dài");
    memcpy(full,given,base); full[base] = 0; { char *s = full; if(*s=='/') s++; zip_folders(full, (size_t)(s-full), (int64_t)time(NULL)); }
    full[base] = '/'; char *name = full+base+1;
    int *dated = NULL, count = 0, room = 0, rc = 0;                      /* folders with an entry of their own: their dates come last */
    for(int i=0; i<n && !rc; i++){
        MocZipItem it; if(stop_now()){ free(dated); return stop_error(L); }
        if(moc_host_zip_item(z->h,i,&it)){ rc = 2; break; }
        zip_item_name(&it,name); size_t ln = strlen(name); for(char *c=name; *c; c++) if(*c=='\\') *c = '/';
        if(!strncmp(name,"__MACOSX/",9)) continue;
        int folder = ln && name[ln-1]=='/';
        zip_real_name(name); ln = strlen(name); while(ln && name[ln-1]=='/') name[--ln] = 0;
        if(!ln) continue;
        if(folder){
            zip_folders(full, base+1, it.mtime);
            if(count==room){ int *more = (int*)realloc(dated,(size_t)(room = room ? room*2 : 64)*sizeof *more); if(!more){ free(dated); return luaL_error(L,"not enough memory"); } dated = more; }
            dated[count++] = i; continue;
        }
        char *cut = strrchr(name,'/'); if(cut){ *cut = 0; zip_folders(full, base+1, it.mtime); *cut = '/'; }
        if(moc_host_zip_item_open(z->h)){ rc = 2; break; }
        if(it.link){
            size_t have = 0; int got; while(have < ZIP_PIECE-1 && (got = moc_host_zip_item_read(z->h,buf+have,(int)(ZIP_PIECE-1-have))) > 0) have += (size_t)got;
            buf[have] = 0; int wrong = moc_host_zip_item_close(z->h); struct stat s;
            if(wrong) rc = 3; else { if(!lstat(full,&s)) (void)moc_fs_remove(full,0,NULL); (void)symlink(buf,full); }      /* also a folder makes room */
            continue;
        }
        full[base] = 0; int huge = zip_only_fills(full,-1,it.size,0); full[base] = '/';
        if(huge){ (void)moc_host_zip_item_close(z->h); rc = 5; break; }
        int64_t wrote = 0, asked = 0;
        int fd = open(full, O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC|O_NONBLOCK, 0644), got = 0, full_disk = fd < 0 && errno == ENOSPC;
        if(fd < 0 && errno == EACCES){ (void)unlink(full); fd = open(full, O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC, 0644); }
        while(!full_disk && fd >= 0 && (got = moc_host_zip_item_read(z->h,buf,ZIP_PIECE)) > 0){
            if(stop_now()){ close(fd); free(dated); return stop_error(L); }
            for(int done=0; done<got; ){ ssize_t w = write(fd,buf+done,(size_t)(got-done)); if(w<0 && errno==EINTR) continue; if(w<=0){ full_disk = 1; break; } done += (int)w; }
            if((wrote += got) > it.size && wrote - asked >= 16<<20){ asked = wrote; if(zip_only_fills(NULL,fd,it.size,wrote)) full_disk = 1; }
        }
        if(fd >= 0 && close(fd)) full_disk = 1;
        { struct utimbuf t = { (time_t)it.mtime, (time_t)it.mtime }; (void)utime(full,&t); }
        int wrong = moc_host_zip_item_close(z->h);
        if(full_disk) rc = 5; else if(fd >= 0 && (got < 0 || wrong)) rc = got < 0 && !wrong ? 4 : 3;
    }
    if(!rc) for(int k=0; k<count; k++){
        MocZipItem it; if(moc_host_zip_item(z->h,dated[k],&it)) break;
        zip_item_name(&it,name); for(char *c=name; *c; c++) if(*c=='\\') *c = '/';
        zip_real_name(name); { size_t ln = strlen(name); while(ln && name[ln-1]=='/') name[--ln] = 0; } struct utimbuf t = { (time_t)it.mtime, (time_t)it.mtime }; (void)utime(full,&t);
    }
    free(dated);
    if(rc==2) return zip_said(L,"SSZipArchiveErrorDomain",-2,"failed to open file in zip file");
    if(rc==3) return zip_said(L,"SSZipArchiveErrorDomain",-3,"crc check failed for file");
    if(rc==4) return zip_said(L,"SSZipArchiveErrorDomain",-4,"failed to read data in zip file");
    if(rc==5) return zip_said(L,"SSZipArchiveErrorDomain",-5,"failed to write file (check your free space)");
    full[base] = 0; { char at[1024], real[PATH_MAX]; if(realpath(full,real)) { (void)moc_fs_attr(real, MOC_TREE_MODE, 0755, 0, 0, at); (void)moc_fs_attr(real, MOC_TREE_OWNER, 0, 501, 501, at); } }      /* what is there, also a file or behind a link */
    lua_pushboolean(L,1); return 1;
}
/* zip:item(i) -> name, size, st_mode (0 = not told), date. zip:each(i, f): f gets the data in pieces, false from f ends it -> true, or nil and "crc" or "data". For the shell's unzip. */
static int l_zip_item(lua_State *L){
    Zip *z = check_zip(L,1); MocZipItem it; if(moc_host_zip_item(z->h,zip_idx0(L,z,2),&it)) return luaL_error(L,"zip: thư mục trung tâm hỏng");
    lua_pushstring(L,it.name); lua_pushinteger(L,it.size); lua_pushinteger(L,it.mode); lua_pushinteger(L,it.mtime); return 4;
}
static int l_zip_each(lua_State *L){
    Zip *z = check_zip(L,1); MocZipItem it; int i = zip_idx0(L,z,2), got = 0; luaL_checktype(L,3,LUA_TFUNCTION);
    char *b = (char*)lua_newuserdatauv(L,ZIP_PIECE,0); int go = 1;
    if(moc_host_zip_item(z->h,i,&it) || moc_host_zip_item_open(z->h)){ lua_pushnil(L); lua_pushliteral(L,"data"); return 2; }
    while(go && (got = moc_host_zip_item_read(z->h,b,ZIP_PIECE)) > 0){
        if(stop_now()) return stop_error(L);
        lua_pushvalue(L,3); lua_pushlstring(L,b,(size_t)got); lua_call(L,1,1); go = !lua_isboolean(L,-1) || lua_toboolean(L,-1); lua_pop(L,1);
        if(z->closed || !z->h) return luaL_error(L,"zip: archive đã đóng");
    }
    int wrong = moc_host_zip_item_close(z->h); if(go && (got < 0 || wrong)){ lua_pushnil(L); lua_pushstring(L, wrong ? "crc" : "data"); return 2; }
    lua_pushboolean(L,1); return 1;
}
/* zip:extract(destdir) → số file đã giải nén. Chống zip-slip + ngân sách tổng + số entry. */
static int l_zip_extract(lua_State *L){
    Zip *z = check_zip(L,1);
    const char *dest = luaL_checkstring(L,2); if(strlen(dest)!=lua_rawlen(L,2)) return luaL_argerror(L,2,"đường dẫn chứa byte NUL");
    char pm[MOC_PATH_MAX]; dest = moc_path_map(dest,pm);
    mode_t mode = (mode_t)(luaL_optinteger(L,3,0) & 0777);       /* đối số 3 (nội bộ, file.unzip): quyền của mọi tệp */
    int n=0; if(moc_host_zip_count(z->h,&n)) return luaL_error(L,"zip:extract thất bại");
    if(n>ZIP_MAX_ENTRIES) return luaL_error(L,"zip:extract quá nhiều entry (chống zip-bomb)");
    unsigned long long total=0; int count=0;
    char full[4200], *nm=(char*)lua_newuserdatauv(L,ZIP_MAX_NAME,0);
    for(int i=0;i<n;i++){
        if(stop_now()) return stop_error(L);
        if(moc_host_zip_entry_name(z->h,i,nm,ZIP_MAX_NAME)) return luaL_error(L,"zip:extract đọc tên thất bại");
        if(mode) zip_plain_name(nm);
        size_t ln=strlen(nm); if(mode && !ln) continue;
        if(ln && nm[ln-1]=='/'){                /* mục thư mục: tạo cả khi rỗng */
            while(ln && nm[ln-1]=='/') nm[--ln]=0;
            if(!ln) continue;
            if(zip_safe_join(dest,nm,full,sizeof full)!=0) return luaL_error(L,"zip:extract tên không an toàn (zip-slip): %s", nm);
            struct stat ds; if(zip_mkparents(full)!=0 || (mkdir(full,0755)!=0 && (stat(full,&ds) || !S_ISDIR(ds.st_mode)))) return luaL_error(L,"zip:extract tạo thư mục thất bại");
            continue;
        }
        if(zip_safe_join(dest,nm,full,sizeof full)!=0) return luaL_error(L,"zip:extract tên không an toàn (zip-slip): %s", nm);
        long sz=0; if(moc_host_zip_entry_size(z->h,i,&sz)) return luaL_error(L,"zip:extract đọc kích thước thất bại");
        if(sz<0 || (size_t)sz>ZIP_MAX_ENTRY_BYTES) return luaL_error(L,"zip:extract entry quá lớn");
        total += (unsigned long long)sz;
        if(total>ZIP_MAX_TOTAL_BYTES) return luaL_error(L,"zip:extract vượt ngân sách tổng (chống zip-bomb)");
        unsigned char *buf=NULL; size_t len=0;
        if(moc_host_zip_read(z->h,i,&buf,&len) || (!buf && len)){ if(buf) free(buf); return luaL_error(L,"zip:extract giải nén thất bại"); }
        if(zip_mkparents(full)!=0){ free(buf); return luaL_error(L,"zip:extract tạo thư mục thất bại"); }
        if(no_room(full,len)){ free(buf); return luaL_error(L,"zip:extract ghi file thất bại: %s", strerror(ENOSPC)); }
        FILE *f = moc_safe_fopen(full,"wb");
        if(!f){ free(buf); return luaL_error(L,"zip:extract mở file thất bại: %s", strerror(errno)); }
        size_t wr = (len && buf)? fwrite(buf,1,len,f) : 0;
        int cerr = fclose(f); free(buf);
        if(wr!=len || cerr) return luaL_error(L,"zip:extract ghi file thất bại");
        if(mode && chmod(full,mode)!=0) return luaL_error(L,"zip:extract đặt quyền thất bại: %s", strerror(errno));
        count++;
    }
    lua_pushinteger(L,count); return 1;
}
static int l_zip_close(lua_State *L){
    Zip *z = (Zip*)luaL_checkudata(L,1,ZIP_MT);
    if(!z->closed && z->h){ int rc=moc_host_zip_close(z->h,0); z->h=NULL; z->closed=1;
        if(rc) return luaL_error(L,"zip:close hoàn tất archive thất bại"); }
    lua_pushboolean(L,1); return 1;
}
static int zip_gc(lua_State *L){
    Zip *z = (Zip*)luaL_checkudata(L,1,ZIP_MT);
    if(!z->closed && z->h){ moc_host_zip_close(z->h,1); z->h=NULL; z->closed=1; }  /* discard khi GC */
    return 0;
}

// Không giới hạn tổng số lệnh Lua (bot vòng lặp dài là bình thường). Chỉ có:
//  - trần RAM mem_alloc (chống tràn),
//  - hook mỗi 2000 lệnh để kiểm tra nút Dừng.
/* Hàm toán Lua 5.3 (LUA_COMPAT_MATHLIB) bị bỏ ở 5.4 — runtime gốc XXTouch là 5.3. Dùng libm (chính xác biên). */
static int l_m_pow(lua_State *L){ lua_pushnumber(L, pow(luaL_checknumber(L,1), luaL_checknumber(L,2))); return 1; }
static int l_m_cosh(lua_State *L){ lua_pushnumber(L, cosh(luaL_checknumber(L,1))); return 1; }
static int l_m_sinh(lua_State *L){ lua_pushnumber(L, sinh(luaL_checknumber(L,1))); return 1; }
static int l_m_tanh(lua_State *L){ lua_pushnumber(L, tanh(luaL_checknumber(L,1))); return 1; }
static int l_m_log10(lua_State *L){ lua_pushnumber(L, log10(luaL_checknumber(L,1))); return 1; }
static int l_m_frexp(lua_State *L){ int e; lua_pushnumber(L, frexp(luaL_checknumber(L,1), &e)); lua_pushinteger(L, e); return 2; }
static int l_m_ldexp(lua_State *L){
    lua_Number m = luaL_checknumber(L,1); lua_Integer e = luaL_checkinteger(L,2);
    if(e > 100000) e = 100000;
    if(e < -100000) e = -100000;    /* ngoài khoảng này kết quả đã bão hoà (inf/0) */
    lua_pushnumber(L, ldexp(m, (int)e)); return 1;
}
/* ---------- Gỡ lỗi từ xa /api/script/<p>/debug (như bản gốc: LuaPanda 3.3.1 + LuaSocket socket.core) ----------
   CHỈ phiên gỡ lỗi (moc_auto_run_debug) mới có package.preload['socket.core'/'LuaPanda'] và debug.getlocal/setlocal/
   getupvalue/setupvalue/sethook; phiên thường giữ debug TỐI THIỂU (traceback/getinfo) như trước. Bất biến engine:
   - sethook NỐI CHUỖI (dbg_hook): hook engine (Dừng/Tạm dừng/exit/restart) vẫn chạy mỗi MOC_HOOK_COUNT lệnh trên mọi luồng
     và ở mỗi lời gọi khi đang dừng; hook người dùng gọi SAU và KHÔNG gọi khi đang Dừng/exit/restart. Đếm lệnh người dùng
     ('count') làm tròn LÊN bội MOC_HOOK_COUNT (2000). Hook theo TỪNG luồng như ldblib (luồng mới không thừa hook người dùng).
   - Khung/hàm NỘI BỘ engine (hàm C, mã PRELUDE) là hộp đen: getlocal/getupvalue không thấy gì, setlocal/setupvalue báo lỗi —
     không lộ/không sửa hàm nội bộ ẩn trong upvalue (key._paste, dialog._form, os._is_restart ...).
   - LuaSocket vendored chờ mạng theo lát <= 100 ms và thôi chờ khi Dừng (third_party/luasocket/README.provenance.md).
   Ký hiệu WEAK: bản build không liên kết LuaSocket/LuaPanda (vd. test cũ) -> moc_auto_run_debug báo lỗi rõ, không crash. */
extern int luaopen_socket_core(lua_State *L) __attribute__((weak));
extern int luaopen_LuaPanda(lua_State *L) __attribute__((weak));
extern void moc_luasocket_set_stop(int (*f)(void)) __attribute__((weak));
/* Cấu hình phiên gỡ lỗi của MỘT lần chạy (truyền tham số, không biến toàn cục — review Codex R33-05). */
typedef struct { const char *host; int port; const char *chunk; } DbgCfg;
static const char k_dbghook_key = 0;          /* registry: bảng khoá yếu luồng -> DbgHook (userdata, uservalue 1 = hàm) */
typedef struct { int mask; int count; int left; } DbgHook;

static int dbg_stopping(void){ return g_ctl_req || stop_now(); }
static int dbg_engine_mask(void){ return LUA_MASKCOUNT | (dbg_stopping() ? LUA_MASKCALL : 0); }
/* `ar` already has "S": a C function or PRELUDE code (chunk "=xtouchpr") is internal to the engine. */
extern int moc_chunk_known(const char *source);     /* Lua/compat/chunk.c */
static int dbg_internal(const lua_Debug *ar){
    if(ar->what && strcmp(ar->what, "C") == 0) return 1;
    return ar->source && (moc_chunk_known(ar->source) || strncmp(ar->source, SHARED_LUA, 64) == 0);
}
static int dbg_internal_fn(lua_State *L, int idx){
    lua_Debug ar;
    lua_pushvalue(L, idx);
    lua_getinfo(L, ">S", &ar);
    return dbg_internal(&ar);
}
static lua_State *dbg_thread(lua_State *L, int *arg){
    if(lua_isthread(L, 1)){ *arg = 1; return lua_tothread(L, 1); }
    *arg = 0; return L;
}
static void dbg_checkstack(lua_State *L, lua_State *L1, int n){
    if(L != L1 && !lua_checkstack(L1, n)) luaL_error(L, "stack overflow");
}
/* debug.getlocal([thread,] f|level, n) — như ldblib; khung/hàm nội bộ -> nil. */
static int dbg_getlocal(lua_State *L){
    int arg; lua_State *L1 = dbg_thread(L, &arg);
    int nvar = (int)luaL_checkinteger(L, arg + 2);
    lua_Debug ar;
    if(lua_isfunction(L, arg + 1)){
        if(dbg_internal_fn(L, arg + 1)){ luaL_pushfail(L); return 1; }
        lua_pushvalue(L, arg + 1);
        lua_pushstring(L, lua_getlocal(L, NULL, nvar));
        return 1;
    }
    int level = (int)luaL_checkinteger(L, arg + 1);
    if(!lua_getstack(L1, level, &ar)) return luaL_argerror(L, arg + 1, "level out of range");
    lua_getinfo(L1, "S", &ar);
    if(dbg_internal(&ar)){ luaL_pushfail(L); return 1; }
    dbg_checkstack(L, L1, 1);
    const char *name = lua_getlocal(L1, &ar, nvar);
    if(name){ lua_xmove(L1, L, 1); lua_pushstring(L, name); lua_rotate(L, -2, 1); return 2; }
    luaL_pushfail(L); return 1;
}
/* debug.setlocal([thread,] level, n, v) — như ldblib; khung nội bộ -> lỗi. */
static int dbg_setlocal(lua_State *L){
    int arg; lua_State *L1 = dbg_thread(L, &arg);
    lua_Debug ar;
    int level = (int)luaL_checkinteger(L, arg + 1);
    int nvar = (int)luaL_checkinteger(L, arg + 2);
    if(!lua_getstack(L1, level, &ar)) return luaL_argerror(L, arg + 1, "level out of range");
    luaL_checkany(L, arg + 3);
    lua_getinfo(L1, "S", &ar);
    if(dbg_internal(&ar)) return luaL_error(L, "debug.setlocal: khung nội bộ engine (hàm C/PRELUDE) — không đổi được");
    lua_settop(L, arg + 3);
    dbg_checkstack(L, L1, 1);
    lua_xmove(L, L1, 1);
    const char *name = lua_setlocal(L1, &ar, nvar);
    if(name == NULL) lua_pop(L1, 1);
    lua_pushstring(L, name);
    return 1;
}
/* debug.getupvalue(f, n) / debug.setupvalue(f, n, v) — chỉ hàm Lua của người dùng; hàm nội bộ: get -> không có, set -> lỗi. */
static int dbg_getupvalue(lua_State *L){
    int n = (int)luaL_checkinteger(L, 2);
    luaL_checktype(L, 1, LUA_TFUNCTION);
    if(dbg_internal_fn(L, 1)) return 0;
    const char *name = lua_getupvalue(L, 1, n);
    if(name == NULL) return 0;
    lua_pushstring(L, name); lua_insert(L, -2);
    return 2;
}
static int dbg_setupvalue(lua_State *L){
    luaL_checkany(L, 3);
    int n = (int)luaL_checkinteger(L, 2);
    luaL_checktype(L, 1, LUA_TFUNCTION);
    if(dbg_internal_fn(L, 1)) return luaL_error(L, "debug.setupvalue: hàm nội bộ engine (C/PRELUDE) — không đổi được");
    lua_settop(L, 3);
    const char *name = lua_setupvalue(L, 1, n);
    if(name == NULL) return 0;
    lua_pushstring(L, name);
    return 1;
}
/* Luồng đang chạy HÀM HOOK NGƯỜI DÙNG (ngăn xếp LIFO: hook của luồng A resume luồng B có hook riêng). Lúc đó Lua
   bị bật lại phát hook (moc_lua_hook_allow) để hook ENGINE vẫn chạy trong hàm hook người dùng (R33-01); sự kiện lồng
   trên luồng đang bận chỉ chạy phần engine — không gọi lồng hook người dùng (như Lua gốc). Engine chạy một script tại
   một thời điểm (engine_enter) nên ngăn xếp tĩnh là đủ. */
#define DBG_BUSY_MAX 64
static lua_State *g_dbg_busy[DBG_BUSY_MAX]; static int g_dbg_busy_n = 0;
static int dbg_busy(lua_State *L){
    for(int i = g_dbg_busy_n - 1; i >= 0; i--) if(g_dbg_busy[i] == L) return 1;
    return 0;
}
static void dbg_hook(lua_State *L, lua_Debug *ar){
    static const char *const names[] = {"call", "return", "line", "count", "tail call"};
    static int since = 0;                          /* instructions since the engine last looked: a script may count in smaller steps */
    int ev = ar->event, step = ev == LUA_HOOKCOUNT ? lua_gethookcount(L) : 0;
    if((ev == LUA_HOOKCOUNT && ((since += step) >= MOC_HOOK_COUNT || dbg_stopping())) || ((ev == LUA_HOOKCALL || ev == LUA_HOOKTAILCALL) && dbg_stopping())){
        if(ev == LUA_HOOKCOUNT) since = 0;
        hook(L, ar);                               /* engine trước: Dừng/exit/restart ném lỗi tại đây, Tạm dừng chờ tại đây */
        if(dbg_stopping()) return;                 /* (handler xpcall được bỏ qua) — không gọi hook người dùng khi đang dừng */
    }
    else if(dbg_stopping()) return;
    if(dbg_busy(L) || g_dbg_busy_n >= DBG_BUSY_MAX) return;   /* đang trong hook người dùng của luồng này: chỉ phần engine */
    if(!lua_checkstack(L, 5)) return;
    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_dbghook_key) != LUA_TTABLE){ lua_pop(L, 1); return; }
    lua_pushthread(L);
    if(lua_rawget(L, -2) != LUA_TUSERDATA){ lua_pop(L, 2); return; }
    DbgHook *h = (DbgHook*)lua_touserdata(L, -1);
    int bit = (ev == LUA_HOOKCALL || ev == LUA_HOOKTAILCALL) ? LUA_MASKCALL : ev == LUA_HOOKRET ? LUA_MASKRET
            : ev == LUA_HOOKLINE ? LUA_MASKLINE : LUA_MASKCOUNT;
    if(!(h->mask & bit)){ lua_pop(L, 2); return; }
    if(bit == LUA_MASKCOUNT){
        h->left -= step;
        if(h->left > 0){ lua_pop(L, 2); return; }
        h->left = h->count;
    }
    lua_remove(L, -2);                             /* [ud] — giữ userdata trên stack suốt lời gọi (neo hàm) */
    lua_getiuservalue(L, -1, 1);                   /* [ud, f] */
    if(!lua_isfunction(L, -1)){ lua_pop(L, 2); return; }
    lua_pushstring(L, names[ev]);
    if(ar->currentline >= 0) lua_pushinteger(L, ar->currentline); else lua_pushnil(L);
    g_dbg_busy[g_dbg_busy_n++] = L;
    int oldah = moc_lua_hook_allow(L, 1);          /* hook engine chạy được TRONG hàm hook người dùng (R33-01) */
    int st = lua_pcall(L, 2, 0, 0);
    g_dbg_busy_n--;
    if(st != LUA_OK){                              /* lỗi (kể cả Dừng/exit/restart từ hook engine lồng): ném lại nguyên đối tượng */
        lua_remove(L, -2);
        moc_lua_hook_rearm(L);
        lua_error(L);
    }
    moc_lua_hook_allow(L, oldah);
    lua_pop(L, 1);
    /* hook người dùng có thể chạy lâu / gọi debug.sethook (đặt lại bộ đếm lệnh): kiểm Dừng/Tạm dừng ngay (R33-02) */
    ctl_check(L);
    pause_point(L);
}
/* debug.sethook([thread,] f, mask [, count]) / debug.sethook([thread]) — hook người dùng nối sau hook engine. */
static int dbg_sethook(lua_State *L){
    int arg; lua_State *L1 = dbg_thread(L, &arg);
    int mask = 0, count = 0;
    if(!lua_isnoneornil(L, arg + 1)){
        const char *smask = luaL_checkstring(L, arg + 2);
        luaL_checktype(L, arg + 1, LUA_TFUNCTION);
        lua_Integer c = luaL_optinteger(L, arg + 3, 0);
        if(c < 0) c = 0;
        if(c > INT_MAX) c = INT_MAX;
        count = (int)c;
        if(strchr(smask, 'c')) mask |= LUA_MASKCALL;
        if(strchr(smask, 'r')) mask |= LUA_MASKRET;
        if(strchr(smask, 'l')) mask |= LUA_MASKLINE;
        if(count > 0) mask |= LUA_MASKCOUNT;
    }
    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_dbghook_key) != LUA_TTABLE) return luaL_error(L, "debug.sethook: chỉ có trong phiên gỡ lỗi");
    dbg_checkstack(L, L1, 1);                      /* R33-06: pushthread đẩy lên stack của L1 */
    lua_pushthread(L1); lua_xmove(L1, L, 1);
    if(mask == 0){
        lua_pushnil(L); lua_rawset(L, -3); lua_pop(L, 1);
        lua_sethook(L1, hook, dbg_engine_mask(), MOC_HOOK_COUNT);
    } else {
        DbgHook *h = (DbgHook*)lua_newuserdatauv(L, sizeof *h, 1);
        h->mask = mask; h->count = count; h->left = count;
        lua_pushvalue(L, arg + 1); lua_setiuservalue(L, -2, 1);
        lua_rawset(L, -3); lua_pop(L, 1);
        int parts = count > 0 ? (count - 1) / MOC_HOOK_COUNT + 1 : 0;      /* the asked number itself when it is small, else equal parts of it */
        lua_sethook(L1, dbg_hook, mask | dbg_engine_mask(), parts ? (count - 1) / parts + 1 : MOC_HOOK_COUNT);
    }
    /* lua_sethook đặt lại bộ đếm lệnh của L1: gọi sethook liên tục có thể không bao giờ tới mốc đếm của engine — kiểm
       Dừng/Tạm dừng tại chỗ (R33-02). */
    ctl_check(L);
    pause_point(L);
    return 0;
}
/* The error on top of the stack, thrown again. LuaSocket was called from C, so its argument errors know neither the name nor the line of the call: they are given here, as luaL_argerror would. */
static int dbg_sock_error(lua_State *L){
    const char *m = lua_type(L, -1) == LUA_TSTRING ? lua_tostring(L, -1) : NULL; char *end;
    if(m && !strcmp(m, "host and serv cannot be both nil")) return luaL_error(L, "%s", m);
    if(!m || strncmp(m, "bad argument #", 14)) return lua_error(L);
    long n = strtol(m + 14, &end, 10);
    size_t k = strlen(end); if(strncmp(end, " to '?' (", 9) || end[k-1] != ')') return lua_error(L);
    return luaL_argerror(L, (int)n, lua_pushlstring(L, end + 9, k - 10));      /* also "socket.skip" for a function that pcall called */
}
/* socket.core trong phiên gỡ lỗi: MỌI hàm module/phương thức (tcp/udp …) bọc qua dbg_sock_call — LuaSocket thôi chờ khi Dừng
   (lát <= 100 ms) rồi lời gọi NÉM "Đã dừng" ngay (như sys.msleep), không để script chạy tiếp với kết quả "closed".
   __gc/__tostring (trong metatable, không phải __index) KHÔNG bọc. */
static int dbg_sock_call(lua_State *L){
    int n = lua_gettop(L);
    lua_pushvalue(L, lua_upvalueindex(1));
    lua_insert(L, 1);
    int st = lua_pcall(L, n, LUA_MULTRET, 0);     /* bắt cả lỗi LuaSocket ném khi bị Dừng (vd. select failed) */
    if(stop_now()) return stop_error(L);
    if(st != LUA_OK) return dbg_sock_error(L);    /* lỗi thường: ném lại nguyên đối tượng lỗi */
    return lua_gettop(L);
}
static void dbg_sock_wrap(lua_State *L, int idx){
    idx = lua_absindex(L, idx);
    if(!lua_istable(L, idx)) return;
    lua_pushnil(L);
    while(lua_next(L, idx)){
        if(lua_tocfunction(L, -1) && lua_tocfunction(L, -1) != dbg_sock_call){
            lua_pushvalue(L, -2); lua_pushvalue(L, -2);
            lua_pushcclosure(L, dbg_sock_call, 1);
            lua_rawset(L, idx);                    /* ghi đè khoá ĐÃ CÓ khi duyệt: hợp lệ với lua_next */
        }
        lua_pop(L, 1);
    }
}
static int dbg_open_socket(lua_State *L){
    static const char *const cls[] = {"tcp{master}", "tcp{client}", "tcp{server}", "udp{connected}", "udp{unconnected}", NULL};
    lua_pushcfunction(L, luaopen_socket_core);
    lua_call(L, 0, 1);
    dbg_sock_wrap(L, -1);
    lua_getfield(L, -1, "dns"); dbg_sock_wrap(L, -1); lua_pop(L, 1);
    for(int i = 0; cls[i]; i++){
        if(luaL_getmetatable(L, cls[i]) == LUA_TTABLE){ lua_getfield(L, -1, "__index"); dbg_sock_wrap(L, -1); lua_pop(L, 1); }
        lua_pop(L, 1);
    }
    return 1;
}
static void dbg_hook_table(lua_State *L){
    lua_newtable(L);
    lua_createtable(L, 0, 1); lua_pushliteral(L, "k"); lua_setfield(L, -2, "__mode"); lua_setmetatable(L, -2);
    lua_rawsetp(L, LUA_REGISTRYINDEX, &k_dbghook_key);
}
/* debug.gethook([thread]) -> function, mask, count of the script's own hook. */
static int dbg_gethook(lua_State *L){
    int arg; lua_State *L1 = dbg_thread(L, &arg);
    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_dbghook_key) != LUA_TTABLE){ luaL_pushfail(L); lua_pushliteral(L, ""); lua_pushinteger(L, 0); return 3; }
    dbg_checkstack(L, L1, 1); lua_pushthread(L1); lua_xmove(L1, L, 1);
    if(lua_rawget(L, -2) != LUA_TUSERDATA){ luaL_pushfail(L); lua_pushliteral(L, ""); lua_pushinteger(L, 0); return 3; }   /* no hook: nil, "", 0 as in Lua 5.3 */
    const DbgHook *h = (const DbgHook*)lua_touserdata(L, -1); char m[5]; int n = 0;
    if(h->mask & LUA_MASKCALL) m[n++] = 'c';
    if(h->mask & LUA_MASKRET) m[n++] = 'r';
    if(h->mask & LUA_MASKLINE) m[n++] = 'l';
    m[n] = 0; lua_getiuservalue(L, -1, 1); lua_pushstring(L, m); lua_pushinteger(L, h->count); return 3;
}
/* Gắn phần gỡ lỗi vào lua_State của phiên gỡ lỗi (gọi sau PRELUDE, trước khi chạy script). */
static void dbg_session_setup(lua_State *L){
    static const luaL_Reg dbgfns[] = {{"getlocal", dbg_getlocal}, {"setlocal", dbg_setlocal},
        {"getupvalue", dbg_getupvalue}, {"setupvalue", dbg_setupvalue}, {"sethook", dbg_sethook}, {NULL, NULL}};
    lua_getglobal(L, "debug");
    luaL_setfuncs(L, dbgfns, 0);
    lua_pop(L, 1);
    dbg_hook_table(L);
    lua_getglobal(L, "package");
    lua_pushliteral(L, ""); lua_setfield(L, -2, "cpath");      /* LuaPanda nối cpath khi thử thư viện C: không có trình nạp C */
    lua_getfield(L, -1, "preload");
    lua_pushcfunction(L, dbg_open_socket);     lua_setfield(L, -2, "socket.core");
    lua_pushcfunction(L, luaopen_LuaPanda);    lua_setfield(L, -2, "LuaPanda");
    lua_pop(L, 2);
    moc_luasocket_set_stop(moc_host_should_stop);
}
/* Mã khởi động như bản gốc: require("LuaPanda").start(ip, port) rồi chạy script (LuaPanda không kết nối được -> vẫn chạy). */
static const char DBG_BOOT[] = "local h, p = ...; require('LuaPanda').start(h, p)";

static int auto_run_impl(const char *code, const char *launch_json, int via_app, const DbgCfg *dbg, char *out, size_t capacity);
/* Lua allows 200 nested C calls (gsub, sort, pcall… calling themselves again); that takes up to 500 KB of stack, and a thread of a dispatch queue has 512 KB: endless recursion killed the app instead of
   ending in "C stack overflow". Code of a script runs on a thread with 8 MB (only what is touched takes memory), or right here when this one is large enough. */
typedef struct { void (*f)(void *); void *arg; } Roomy;
static void *roomy_main(void *p){ Roomy *r = p; r->f(r->arg); return NULL; }
static void with_room(void (*f)(void *), void *arg){
    enum { ROOM = 8 << 20 }; pthread_attr_t a; pthread_t t; Roomy r = { f, arg }; size_t have = 0; int ok = 0;
#ifdef __APPLE__
    have = pthread_get_stacksize_np(pthread_self());
#elif defined(__linux__)
    extern int pthread_getattr_np(pthread_t, pthread_attr_t *);
    if(!pthread_getattr_np(pthread_self(), &a)){ pthread_attr_getstacksize(&a, &have); pthread_attr_destroy(&a); }
#endif
    if(have < ROOM/2 && !pthread_attr_init(&a)){
        ok = !pthread_attr_setstacksize(&a, ROOM);
#ifdef __APPLE__
        pthread_attr_set_qos_class_np(&a, qos_class_self(), 0);
#endif
        ok = ok && !pthread_create(&t, &a, roomy_main, &r); pthread_attr_destroy(&a);
    }
    if(ok) pthread_join(t, NULL); else f(arg);
}
typedef struct { const char *code, *launch_json; int via_app; const DbgCfg *dbg; char *out; size_t capacity; int rc; } RunArgs;
static void run_here(void *p){ RunArgs *a = p; a->rc = auto_run_impl(a->code, a->launch_json, a->via_app, a->dbg, a->out, a->capacity); }
static int run_with_room(const char *code, const char *launch_json, int via_app, const DbgCfg *dbg, char *out, size_t capacity){
    RunArgs a = { code, launch_json, via_app, dbg, out, capacity, 1 }; with_room(run_here, &a); return a.rc;
}
/* HỢP ĐỒNG ở biên C (review Codex R33-05): engine chạy MỘT script tại một thời điểm trong tiến trình (trạng thái C toàn cục:
   cờ Dừng/exit, chạm/phím đang giữ, ngân sách ảnh, hook gỡ lỗi …). Lời gọi chồng lấn bị TỪ CHỐI (rc 1) thay vì dùng chung
   trạng thái; cấu hình khởi chạy/gỡ lỗi truyền theo tham số cho đúng lần chạy. Host (AutomationHost) vốn tuần tự hoá. */
static int g_engine_busy = 0;
static int engine_enter(char *out, size_t capacity){
    if(__atomic_exchange_n(&g_engine_busy, 1, __ATOMIC_ACQ_REL)){
        snprintf(out, capacity, "engine đang chạy script khác (một lần chạy tại một thời điểm)");
        return 0;
    }
    return 1;
}
static void engine_leave(void){ __atomic_store_n(&g_engine_busy, 0, __ATOMIC_RELEASE); }
/* Chạy script kèm tham số khởi chạy (utils.launch_args / utils.is_launch_via_app như bản gốc).
   launch_json: JSON object/array hoặc NULL; via_app: 1 = người dùng bấm chạy trong app. */
int moc_auto_run_ex(const char *code, const char *launch_json, int via_app, char *out, size_t capacity){
    if(!code || !out || !capacity) return 1;
    out[0] = 0;
    if(!engine_enter(out, capacity)) return 1;
    int rc = run_with_room(code, launch_json, via_app ? 1 : 0, NULL, out, capacity);
    engine_leave();
    return rc;
}
/* Phiên gỡ lỗi (/api/script/<p>/debug): như moc_auto_run_ex + LuaPanda kết nối tới host:port. chunkname "@<đường dẫn>"
   để LuaPanda khớp điểm dừng theo tên tệp (NULL/không bắt đầu '@' -> ""). host: địa chỉ dạng chữ; port 1..65535. */
int moc_auto_run_debug(const char *code, const char *launch_json, int via_app, const char *chunkname,
                       const char *host, int port, char *out, size_t capacity){
    if(!code || !out || !capacity) return 1;
    out[0] = 0;
    if(!luaopen_socket_core || !luaopen_LuaPanda || !moc_luasocket_set_stop){
        snprintf(out, capacity, "debug: bản build không có LuaSocket/LuaPanda"); return 1;
    }
    if(!host || !host[0] || strlen(host) > 255 || port < 1 || port > 65535){
        snprintf(out, capacity, "debug: địa chỉ trình gỡ lỗi không hợp lệ"); return 1;
    }
    if(chunkname && (chunkname[0] != '@' || strlen(chunkname) > 4096)) chunkname = NULL;
    if(!engine_enter(out, capacity)) return 1;
    DbgCfg cfg = { host, port, chunkname };
    int rc = run_with_room(code, launch_json, via_app ? 1 : 0, &cfg, out, capacity);
    moc_luasocket_set_stop(NULL);                 /* hết phiên: LuaSocket không còn ai dùng — bỏ móc Dừng */
    engine_leave();
    return rc;
}
int moc_auto_run(const char *code, char *out, size_t capacity){
    if(!code || !out || !capacity) return 1;
    out[0] = 0;
    if(!engine_enter(out, capacity)) return 1;
    int rc = run_with_room(code, NULL, 0, NULL, out, capacity);
    engine_leave();
    return rc;
}
/* json.null / EMPTY_ARRAY / EMPTY_OBJECT / array_mt. Gọi sau khi có global `json` (engine và bộ dựng XUI). */
static void json_sentinels(lua_State *L){
    lua_newtable(L); lua_setfield(L,LUA_REGISTRYINDEX,"moc.json.object");
    /* json.null: userdata nhẹ rỗng như LuaCJSON (in ra "userdata: 0x0"), dùng chung với cjson.null. */
    lua_getglobal(L,"json"); lua_pushlightuserdata(L,NULL); lua_setfield(L,-2,"null"); lua_pop(L,1);
    /* json.EMPTY_ARRAY / EMPTY_OBJECT (sentinel) + array_mt (metatable ép mảng) — tên gốc XXTouch */
    lua_newtable(L); lua_pushvalue(L,-1); lua_setfield(L, LUA_REGISTRYINDEX, JSON_EMPTY_ARR_KEY);
    lua_getglobal(L,"json"); lua_pushvalue(L,-2); lua_setfield(L,-2,"EMPTY_ARRAY"); lua_pop(L,2);
    lua_newtable(L); lua_pushvalue(L,-1); lua_setfield(L, LUA_REGISTRYINDEX, JSON_EMPTY_OBJ_KEY);
    lua_getglobal(L,"json"); lua_pushvalue(L,-2); lua_setfield(L,-2,"EMPTY_OBJECT"); lua_pop(L,2);
    lua_newtable(L); lua_pushvalue(L,-1); lua_setfield(L, LUA_REGISTRYINDEX, JSON_ARRAY_MT_KEY);
    lua_getglobal(L,"json"); lua_pushvalue(L,-2); lua_setfield(L,-2,"array_mt"); lua_pop(L,2);
}

/* ===================== xpp.* / xui.* (gói XPP + giao diện cấu hình XUI) =====================
   Mã Lua: Lua/xui/xui.lua (nhúng ở Lua/xui/xui_embed.c), theo tài liệu công khai — docs/XPP-XUI-SPEC.md. Nạp ở engine (script gọi
   xui.get/set/show…) và ở moc_xui_document (ứng dụng dựng giao diện khi không có script chạy; lua_State riêng, chạy song song engine được:
   không dùng biến toàn cục của engine ngoài khoá kho cấu hình). */
extern int moc_load_xui(lua_State *L);
extern int moc_load_handbook(lua_State *L);   /* Lua/handbook/handbook_embed.c */                                                /* đẩy hàm nạp module (chưa gọi) */
/* op: "show" <tệp> · "dismiss" · "reload" · "changed" <phân vùng> · "error" <thông báo>. Không chặn. */
extern void (moc_host_xui)(const char *op, const char *arg, const char *bundle) __attribute__((weak));
static pthread_mutex_t g_xui_mu;
static pthread_once_t g_xui_once = PTHREAD_ONCE_INIT;
static void xui_mu_init(void){                     /* đệ quy: script ghi đè hàm chuẩn rồi gọi lại xui.* bên trong cũng không tự khoá chết */
    pthread_mutexattr_t a; pthread_mutexattr_init(&a); pthread_mutexattr_settype(&a, PTHREAD_MUTEX_RECURSIVE);
    pthread_mutex_init(&g_xui_mu, &a); pthread_mutexattr_destroy(&a);
}
void moc_xui_lock(void){ pthread_once(&g_xui_once, xui_mu_init); pthread_mutex_lock(&g_xui_mu); }
void moc_xui_unlock(void){ pthread_mutex_unlock(&g_xui_mu); }

/* Ngữ cảnh của LẦN CHẠY KẾ TIẾP (host đặt ngay trước khi gọi moc_auto_run*): tệp script và thư mục gói XPP. Engine lấy rồi xoá. */
static pthread_mutex_t g_ctx_mu = PTHREAD_MUTEX_INITIALIZER;
static char *g_ctx_script, *g_ctx_bundle;
void moc_auto_set_context(const char *script, const char *bundle){
    char *s = script && *script ? dupmem(script, strlen(script)) : NULL, *b = bundle && *bundle ? dupmem(bundle, strlen(bundle)) : NULL;
    pthread_mutex_lock(&g_ctx_mu);
    char *os = g_ctx_script, *ob = g_ctx_bundle;
    g_ctx_script = s; g_ctx_bundle = b;
    pthread_mutex_unlock(&g_ctx_mu);
    free(os); free(ob);
}

#define XUI_FILE_MAX (4u*1024u*1024u)
/* Đọc tệp thường ≤ 4 MiB vào bộ đệm malloc (free()). NULL = không có / không mở được / quá lớn. Không gọi Lua. */
static char *xui_slurp(const char *path, size_t *n){
    FILE *f = moc_safe_fopen(path,"rb");
    if(!f) return NULL;
    struct stat st; char *buf = NULL; *n = 0;
    if(!fstat(fileno(f),&st) && S_ISREG(st.st_mode) && st.st_size <= (off_t)XUI_FILE_MAX && (buf = (char*)malloc((size_t)st.st_size + 1)) != NULL){
        *n = fread(buf,1,(size_t)st.st_size,f);
        if(ferror(f)){ free(buf); buf = NULL; }
    }
    fclose(f);
    return buf;
}
/* Tạo thư mục cha, ghi tệp tạm cạnh đó rồi rename (người đọc không bao giờ thấy tệp dở). 0 = xong. */
static int xui_store(const char *path, const char *data, size_t n){
    char tmp[4300];
    static atomic_uint serial;
    if(n > XUI_FILE_MAX) return 1;                                                    /* cùng trần với lúc đọc: không ghi thứ sau này không đọc lại được */
    int m = snprintf(tmp, sizeof tmp, "%s.moc-%d-%u.tmp", path, (int)getpid(), atomic_fetch_add(&serial, 1u));
    if(m < 0 || (size_t)m >= sizeof tmp || zip_mkparents(path)) return 1;
    { char pm[MOC_PATH_MAX]; moc_temp_sweep(moc_path_map(path,pm)); }
    int fd = open(tmp, O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW|O_CLOEXEC, 0644);
    FILE *f = fd >= 0 ? fdopen(fd,"wb") : NULL;
    if(!f){ if(fd >= 0){ close(fd); remove(tmp); } return 1; }
    int ok = fwrite(data,1,n,f) == n;
    if(fclose(f)) ok = 0;
    if(!ok || rename(tmp, path)){ remove(tmp); return 1; }
    return 0;
}
static int l_xui_read(lua_State *L){              /* read(path) -> chuỗi | nil */
    const char *path = luaL_checkstring(L,1);
    OwnBox *ob = (OwnBox*)lua_newuserdatauv(L, sizeof *ob, 0); ob->p = NULL;           /* chủ sở hữu có TRƯỚC khi mở tệp */
    if(luaL_newmetatable(L, OWNBOX_MT)){ lua_pushcfunction(L, ownbox_gc); lua_setfield(L,-2,"__gc"); }
    lua_setmetatable(L,-2);
    size_t n = 0; ob->p = xui_slurp(path,&n);
    if(!ob->p) return 0;
    ownbox_push(L, ob, n);
    return 1;
}
static int l_xui_write(lua_State *L){             /* write(path, data) -> boolean */
    size_t n; const char *path = luaL_checkstring(L,1), *data = luaL_checklstring(L,2,&n);
    lua_pushboolean(L, xui_store(path,data,n) == 0); return 1;
}
/* swap(path, cũ, mới) -> true | false (nội dung đã khác `cũ`, đọc lại rồi thử tiếp) | nil (lỗi ghi).
   cũ: chuỗi · nil = phải chưa có tệp · false = không cần so. mới: chuỗi · nil = xoá tệp. Khoá kho chỉ giữ trong C, KHÔNG bao giờ qua mã Lua (hook tạm dừng, metamethod). */
static int l_xui_swap(lua_State *L){
    const char *path = luaL_checkstring(L,1);
    size_t on = 0, nn = 0; const char *old = lua_type(L,2) == LUA_TSTRING ? lua_tolstring(L,2,&on) : NULL, *new_ = lua_type(L,3) == LUA_TSTRING ? lua_tolstring(L,3,&nn) : NULL;
    int any = lua_type(L,2) == LUA_TBOOLEAN, same = 1, rc = 0;
    moc_xui_lock();
    if(!any){
        size_t cn = 0; char *cur = xui_slurp(path,&cn); struct stat st;
        same = old ? cur && cn == on && !memcmp(cur,old,on) : !cur && lstat(path,&st) != 0;
        free(cur);
    }
    if(same) rc = new_ ? xui_store(path,new_,nn) : remove(path) != 0;
    moc_xui_unlock();
    if(same && rc) return 0;
    lua_pushboolean(L,same); return 1;
}
static int l_xui_isfile(lua_State *L){ struct stat st; lua_pushboolean(L, stat(luaL_checkstring(L,1),&st) == 0 && S_ISREG(st.st_mode)); return 1; }
static int l_xui_host(lua_State *L){
    const char *op = luaL_checkstring(L,1), *arg = luaL_optstring(L,2,"");
    if(moc_host_xui) moc_host_xui(op, arg, lua_tostring(L, lua_upvalueindex(1)));
    else { char line[600]; snprintf(line, sizeof line, "[xui] %s %s", op, arg); moc_host_log(line); }
    return 0;
}
static int l_xui_screen_size(lua_State *L){       /* bộ dựng độc lập: kích thước vật lý (screen.init là trạng thái của script đang chạy) */
    double w=0,h=0; if(moc_host_screen_size(&w,&h)) return luaL_error(L,"screen.size: chưa sẵn sàng");
    lua_pushinteger(L,(lua_Integer)w); lua_pushinteger(L,(lua_Integer)h); return 2;
}
/* Dựng bảng P rồi nạp module. Trên stack khi xong (0): xpp, xui, nội bộ. */
static int xui_load(lua_State *L, const char *bundle, const char *script, const char *home, const char *langs, int with_host){
    static const luaL_Reg fns[]={{"read",l_xui_read},{"swap",l_xui_swap},{"isfile",l_xui_isfile},{NULL,NULL}};
    static const luaL_Reg api[]={{"open_url",l_app_open_url},{"screen_size",l_screen_size},{"sys_version",l_sys_osversion},
        {"sys_xtversion",l_sys_version_app},{"device_type",l_device_type},{"device_name",l_device_name},{NULL,NULL}};
    if(moc_load_xui(L)) return 1;
    lua_newtable(L);
    luaL_setfuncs(L, fns, 0);
    lua_newtable(L); luaL_setfuncs(L, api, 0);
    if(!with_host){ lua_pushcfunction(L, l_xui_screen_size); lua_setfield(L,-2,"screen_size"); }
    lua_setfield(L,-2,"api");
    lua_pushcfunction(L, luaopen_os); lua_call(L,0,1);                               /* chỉ 4 hàm thời gian cho Info.lua (không exit/remove/execute) */
    lua_newtable(L);
    static const char *const clk[]={"time","clock","date","difftime"};
    for(size_t i=0;i<sizeof clk/sizeof *clk;i++){ lua_getfield(L,-2,clk[i]); lua_setfield(L,-2,clk[i]); }
    lua_setfield(L,-3,"clock"); lua_pop(L,1);
    lua_getglobal(L,"plist"); lua_setfield(L,-2,"plist");
    lua_getglobal(L,"json"); lua_setfield(L,-2,"json");
    if(bundle){ lua_pushstring(L,bundle); lua_setfield(L,-2,"bundle"); }
    if(script){ lua_pushstring(L,script); lua_setfield(L,-2,"script"); }
    if(home){ lua_pushstring(L,home); lua_setfield(L,-2,"home"); }
    lua_pushstring(L, langs ? langs : ""); lua_setfield(L,-2,"langs");
    if(with_host){ lua_pushstring(L, bundle ? bundle : ""); lua_pushcclosure(L, l_xui_host, 1); lua_setfield(L,-2,"host"); }
    return lua_pcall(L,1,3,0);
}
/* ===================== Hàm native cho Lua/handbook/handbook.lua (tên theo handbook công khai) ===================== */
static int hb_fail(lua_State *L, int e){ lua_pushboolean(L,0); lua_pushstring(L, strerror(e)); return 2; }
/* Băm tệp theo từng khối 64 KiB (tệp lớn hơn bộ nhớ vẫn được): (đường dẫn, "md5"|"sha1"|"sha256"|"crc32") -> hex | nil, lỗi. */
static int l_hb_hash(lua_State *L){
    static const char *const names[] = {"md5","sha1","sha256","crc32",NULL};
    const char *path = luaL_checkstring(L,1), *why; int kind = luaL_checkoption(L,2,NULL,names);
    unsigned char *buf = (unsigned char*)lua_newuserdatauv(L, 65536 + 128, 0);
    uint32_t st[8] = {0x67452301,0xEFCDAB89,0x98BADCFE,0x10325476,0xC3D2E1F0,0,0,0};
    static const uint32_t IV256[8] = {0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19};
    if(kind == 2) memcpy(st, IV256, sizeof st);
    void (*block)(uint32_t*, const unsigned char*) = kind == 0 ? md5_block : kind == 1 ? sha1_block : sha256_block;
    FILE *f = moc_safe_fopen(path,"rb"); if(!f){ int e = errno; why = e == ENOENT ? NULL : special_path(path); lua_pushnil(L); lua_pushstring(L, why ? why : strerror(e)); return 2; }
    uint64_t total = 0; uint32_t crc = 0; size_t have = 0, n; int stopped = 0;
#ifdef __APPLE__
    FastHash fast; if(kind != 3) fast_start(&fast, kind);
#endif
    while((n = fread(buf + have, 1, 65536 - have, f)) > 0){
        total += n; if((stopped = stop_now())) break;
        if(kind == 3){ crc = crc_more(crc, buf, n); continue; }
#ifdef __APPLE__
        fast_add(&fast, buf, n); continue;
#endif
        n += have; size_t i = 0; for(; n - i >= 64; i += 64) block(st, buf + i);
        have = n - i; memmove(buf, buf + i, have);
    }
    int bad = ferror(f) ? (errno ? errno : EIO) : 0; fclose(f);
    if(stopped) return stop_error(L);
    if(bad){ lua_pushnil(L); lua_pushstring(L,strerror(bad)); return 2; }
    if(kind == 3){ lua_pushinteger(L, (lua_Integer)crc); return 1; }
    unsigned char dig[32];
#ifdef __APPLE__
    push_hex(L, dig, fast_end(&fast, dig)); return 1;
#endif
    buf[have++] = 0x80; while(have % 64 != 56) buf[have++] = 0;
    uint64_t bits = total * 8; for(int k=0;k<8;k++) buf[have++] = (unsigned char)(bits >> (8 * (kind ? 7-k : k)));
    for(size_t i=0;i<have;i+=64) block(st, buf + i);
    int words = kind == 0 ? 4 : kind == 1 ? 5 : 8;
    for(int w=0;w<words;w++) for(int k=0;k<4;k++) dig[w*4+k] = (unsigned char)(st[w] >> (8 * (kind ? 3-k : k)));
    push_hex(L, dig, (size_t)words * 4); return 1;
}
static int l_hb_getcwd(lua_State *L){ char b[4096]; if(!getcwd(b,sizeof b)){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; } lua_pushstring(L,b); return 1; }
/* Thư mục làm việc là của cả tiến trình: nhớ chỗ cũ ở lần đổi đầu tiên, xui_leave() trả lại khi script kết thúc. */
static int g_run_cwd;
static int run_chdir(const char *p){                                    /* 0 hoặc errno */
    if(g_run_cwd < 0 && (g_run_cwd = open(".", O_RDONLY|O_DIRECTORY|O_CLOEXEC)) < 0) return errno;
    return chdir(p) ? errno : 0;
}
static int l_hb_chdir(lua_State *L){
    int e = run_chdir(luaL_checkstring(L,1)); if(e) return hb_fail(L,e);
    lua_pushboolean(L,1); return 1;
}
static int l_hb_link(lua_State *L){
    const char *a = luaL_checkstring(L,1), *b = luaL_checkstring(L,2);
    if((lua_toboolean(L,3) ? symlink(a,b) : link(a,b)) != 0) return hb_fail(L,errno);
    lua_pushboolean(L,1); return 1;
}
static int l_hb_readlink(lua_State *L){ char b[4096]; ssize_t n = readlink(luaL_checkstring(L,1), b, sizeof b); if(n < 0) return 0; lua_pushlstring(L,b,(size_t)n); return 1; }
static int l_hb_mkdir_p(lua_State *L){
    size_t n; const char *p = luaL_checklstring(L,1,&n); mode_t m = (mode_t)luaL_checkinteger(L,2); char b[4096]; int own = !lua_isnoneornil(L,3) || !lua_isnoneornil(L,4); uid_t uid = (uid_t)luaL_optinteger(L,3,-1); gid_t gid = (gid_t)luaL_optinteger(L,4,-1);
    if(!n || n >= sizeof b || memchr(p,0,n)) return hb_fail(L,ENAMETOOLONG);
    char pm[MOC_PATH_MAX]; p = moc_path_map(p,pm); n = strlen(p); if(n >= sizeof b) return hb_fail(L,ENAMETOOLONG);       /* map before walking: /var/mobile/Media may not exist */
    { struct stat st; if(!stat(p,&st) && S_ISDIR(st.st_mode)){ lua_pushboolean(L,1); return 1; } }                       /* there already: nothing to make, nothing to change */
    memcpy(b,p,n+1);
    for(char *q = b+1; ; q++) if(*q == '/' || !*q){
        char c = *q; *q = 0;
        if(mkdir(b,0777) == 0){ if((chmod(b,m) != 0 && errno != EPERM) || (own && chown(b,uid,gid) != 0 && errno != EPERM && errno != EINVAL)) return hb_fail(L,errno); }              /* thư mục MỚI: đúng quyền yêu cầu, không phụ thuộc umask */
        else { struct stat st; int e = errno; if(e != EEXIST && e != EPERM && e != EACCES && e != EROFS) return hb_fail(L,e); if(stat(b,&st)) return hb_fail(L, e == EEXIST ? errno : e); if(!S_ISDIR(st.st_mode)) return hb_fail(L, c ? ENOTDIR : EEXIST); }
        *q = c; if(!c) break;
    }
    lua_pushboolean(L,1); return 1;
}
/* Whole folders: tree_remove(path [, only what is inside]), tree_copy(from, to), tree_attr(path, mode | nil, uid | nil, gid) -> true | false, reason, errno, entry. tree(path [, depth]) -> {{path below, mode, size, mtime, uid, gid}, …} | nil, reason. */
static int tree_done(lua_State *L, int e, const char *at){
    if(!e){ lua_pushboolean(L,1); return 1; }
    if(e == ECANCELED && stop_now()) return stop_error(L);
    lua_pushboolean(L,0); lua_pushstring(L,strerror(e)); lua_pushinteger(L,e); lua_pushstring(L,at ? at : ""); return 4;
}
static int l_hb_tree_remove(lua_State *L){ char at[1024]; return tree_done(L, moc_fs_remove(path_arg(L,1), lua_toboolean(L,2), at), at); }
/* kinds(a, b) -> what a is, what b is ("file", "directory", "link", "other", nil = nothing there), whether they are the same file: all file.copy and file.move have to know */
static void push_kind(lua_State *L, int there, const struct stat *s){ if(!there) lua_pushnil(L); else lua_pushstring(L, S_ISREG(s->st_mode) ? "file" : S_ISDIR(s->st_mode) ? "directory" : S_ISLNK(s->st_mode) ? "link" : "other"); }
static int l_hb_kinds(lua_State *L){
    struct stat a, b; int x = !lstat(path_arg(L,1),&a), y = !lstat(path_arg(L,2),&b);
    push_kind(L,x,&a); push_kind(L,y,&b); lua_pushboolean(L, x && y && a.st_dev == b.st_dev && a.st_ino == b.st_ino); return 3;
}
static int l_hb_tree_copy(lua_State *L){ return tree_done(L, moc_fs_copy(path_arg(L,1), path_arg(L,2), 0), NULL); }
static int l_hb_tree_attr(lua_State *L){
    char at[1024]; int what = (lua_isnoneornil(L,2) ? 0 : MOC_TREE_MODE) | (lua_isnoneornil(L,3) ? 0 : MOC_TREE_OWNER);
    return tree_done(L, moc_fs_attr(path_arg(L,1), what, (mode_t)luaL_optinteger(L,2,0), (uid_t)luaL_optinteger(L,3,-1), (gid_t)luaL_optinteger(L,4,-1), at), at);
}
static int l_hb_tree(lua_State *L){
    const char *path = path_arg(L,1), *at, *end, *name; MocEntry m; int e = tree_read(L, path, (int)luaL_optinteger(L,2,0), &at, &end); lua_Integer n = 0;
    if(e){ if(e == ECANCELED && stop_now()) return stop_error(L); lua_pushnil(L); lua_pushstring(L,strerror(e)); lua_pushinteger(L,e); return 3; }
    for(lua_newtable(L); (name = tree_next(&at, end, &m)); ){
        lua_createtable(L,6,0); lua_pushlstring(L,name,m.length); lua_rawseti(L,-2,1);
        lua_Integer v[] = {m.mode, m.size, m.mtime, m.uid, m.gid}; for(int i=0;i<5;i++){ lua_pushinteger(L,v[i]); lua_rawseti(L,-2,i+2); }
        lua_rawseti(L,-2,++n);
    }
    return 1;
}
static int l_hb_readable(lua_State *L){ char b[MOC_PATH_MAX]; lua_pushstring(L, moc_fs_readable(path_arg(L,1), b)); return 1; }       /* a path the system's frameworks can open themselves */
static int l_hb_elapsed(lua_State *L){ lua_pushnumber(L, (run_clock() - g_run_t0 - g_paused_s) * 1000); return 1; }
static int l_hb_random32(lua_State *L){                                 /* số ngẫu nhiên của hệ điều hành, 0..4294967295 */
    uint32_t v = 0;
#ifdef __APPLE__
    v = arc4random();
#else
    FILE *f = fopen("/dev/urandom","rb"); size_t n = f ? fread(&v,sizeof v,1,f) : 0; if(f) fclose(f);
    if(n != 1) return luaL_error(L,"sys.rnd: không đọc được /dev/urandom");
#endif
    lua_pushinteger(L, (lua_Integer)v); return 1;
}
static int l_hb_device_num(lua_State *L){ return dev_num(L, luaL_checkstring(L,1)); }
/* (a, b, threshold) -> black/white image: white where any colour channel differs by more than threshold (0..254). */
static int l_hb_img_differ(lua_State *L){
    Img *a = img_live(L,1), *b = img_live(L,2); int th = (int)luaL_checkinteger(L,3), w = a->w, h = a->h; if(b->w != w || b->h != h) return luaL_error(L,"hai ảnh khác kích thước");
    unsigned char *d = img_create(L,w,h); if(!d) return luaL_error(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh");
    const unsigned char *p = a->rgba, *q = b->rgba;
    for(size_t i=0,n=(size_t)w*(size_t)h*4u;i<n;i+=4){ int m = abs(p[i]-q[i]), v = abs(p[i+1]-q[i+1]); if(v > m) m = v; v = abs(p[i+2]-q[i+2]); if(v > m) m = v; d[i]=d[i+1]=d[i+2]=m > th ? 255 : 0; d[i+3]=255; }
    return 1;
}
extern int (moc_host_ocr_languages)(char **out) __attribute__((weak));       /* JSON array of the language codes Vision accepts on this device; 0 = OK, *out is malloc'ed by the host */
static int l_hb_ocr_languages(lua_State *L){
    char *out = NULL; OwnBox *ob = ownbox_new(L); int rc = moc_host_ocr_languages ? moc_host_ocr_languages(&out) : 1; ob->p = out;
    if(rc || !out){ lua_pushnil(L); return 1; }
    ownbox_push(L, ob, strlen(out)); return 1;
}
static int l_hb_unrotate(lua_State *L){
    double x = luaL_checknumber(L,1), y = luaL_checknumber(L,2), w = 0, h = 0; int o = (int)luaL_checkinteger(L,3);
    if(moc_host_screen_size(&w,&h) || w <= 0 || h <= 0) return luaL_error(L,"screen.unrotate_xy: chưa đọc được kích thước màn hình");
    double px = x, py = y; if(o) orien_to_phys(o, w, h, x, y, &px, &py);
    push_coord(L,px); push_coord(L,py); return 2;
}
static int l_hb_sysctl(lua_State *L){                                   /* sys.ctlbyname(tên) -> byte thô (string.unpack để đọc) | nil, lỗi. Chỉ đọc. */
    const char *name = luaL_checkstring(L,1);
#ifdef __APPLE__
    size_t n = 0;
    if(sysctlbyname(name, NULL, &n, NULL, 0) || n > 65536){ lua_pushnil(L); lua_pushstring(L, strerror(errno ? errno : E2BIG)); return 2; }
    luaL_Buffer b; char *p = luaL_buffinitsize(L, &b, n + 1);
    if(sysctlbyname(name, p, &n, NULL, 0)){ int e = errno; luaL_pushresultsize(&b, 0); lua_pushnil(L); lua_pushstring(L, strerror(e)); return 2; }
    luaL_pushresultsize(&b, n); return 1;
#else
    lua_pushnil(L); lua_pushfstring(L, "sys.ctlbyname(%s): chỉ có trên iOS", name); return 2;
#endif
}
static const char k_atexit = 0;
static const char k_finish = 0;                                       /* bộ lập lịch: chạy nốt tác vụ và chờ sự kiện sau khi luồng chính của script xong */
static const char k_sealed = 0;                                       /* called once when every library is in place, right before the script runs */
static int l_hb_sealed(lua_State *L){ luaL_checktype(L,1,LUA_TFUNCTION); lua_settop(L,1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_sealed); return 0; }
extern const char moc_main_yield; extern int moc_co_user(lua_State *L);           /* Lua/lmochook.c, 10 */
static int l_hb_main_yield(lua_State *L){ luaL_checktype(L,1,LUA_TFUNCTION); lua_settop(L,1); lua_rawsetp(L, LUA_REGISTRYINDEX, &moc_main_yield); return 0; }
static int l_hb_user_co(lua_State *L){ lua_pushboolean(L, moc_co_user(L) && lua_isyieldable(L)); return 1; }                      /* running in a coroutine the script made, and it can yield */
static int l_hb_finish(lua_State *L){ luaL_checktype(L,1,LUA_TFUNCTION); lua_settop(L,1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_finish); return 0; }
extern int (moc_host_event_source)(const char *name) __attribute__((weak));   /* 0 = iOS cấp được sự kiện này; NULL = tắt hết khi script xong */
static int g_event_source;
static void release_outputs(void){                                       /* tắt nguồn sự kiện, âm thanh, đèn của script; gọi trước và sau lua_close vì __gc cũng bật được chúng */
    if(g_event_source){ g_event_source = 0; moc_host_event_source(NULL); }
    if(g_sound){ g_sound = 0; if(moc_host_stop_sound) moc_host_stop_sound(); }
    if(g_torch){ char *e = NULL; if(!moc_host_device_action("flash", 0, &e)) g_torch = 0; free(e); }                                /* tắt hỏng (máy ảnh đang bận): lần gọi sau thử lại */
}
static int l_hb_event_source(lua_State *L){
    const char *name = luaL_checkstring(L,1);
    if(moc_host_event_source && !moc_host_event_source(name)){ g_event_source = 1; lua_pushboolean(L,1); return 1; }
    lua_pushboolean(L,0); lua_pushliteral(L,"PLATFORM-UNSUPPORTED: iOS không cho ứng dụng thường đọc sự kiện này; chỉ có giá trị do script khác đẩy vào hàng đợi"); return 2;
}
static int l_hb_atexit(lua_State *L){ luaL_checktype(L,1,LUA_TFUNCTION); lua_settop(L,1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_atexit); return 0; }
#define ATEXIT_SECONDS 3
/* register_atexit: chạy khi script kết thúc, kể cả do lỗi, os.exit, os.restart hay nút Dừng; trước mọi __gc; tối đa 3 giây. */
static void atexit_run(lua_State *L){
    lua_settop(L,0);
    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_atexit) != LUA_TFUNCTION){ lua_settop(L,0); return; }
    int ctl = g_ctl_req; g_ctl_req = 0; g_grace_end = run_clock() + ATEXIT_SECONDS;
    lua_sethook(L, hook, LUA_MASKCOUNT, MOC_HOOK_COUNT);
    lua_pushnil(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_death_key);
    if(lua_pcall(L,0,0,0)){ if(!lua_isstring(L,-1)) lua_rawgetp(L, LUA_REGISTRYINDEX, &k_death_key); char b[64]; const char *m = last_words(L,b); moc_host_log(m ? m : "register_atexit: bị cắt vì quá 3 giây"); }
    g_grace_end = 0; g_ctl_req = ctl; lua_settop(L,0);
}
/* op 0: dấu thời gian -> văn bản (out); 1: văn bản -> dấu thời gian (value). 0 = OK. */
extern int (moc_host_date)(int op, const char *format, const char *text, double ts, const char *tz, const char *locale, char *out, size_t cap, double *value, char *err, size_t errcap) __attribute__((weak));
static int l_hb_date(lua_State *L){
    int op = (int)luaL_checkinteger(L,1); const char *fmt = luaL_checkstring(L,2), *text = luaL_checkstring(L,3), *tz = luaL_checkstring(L,5), *lo = luaL_checkstring(L,6);
    double ts = luaL_checknumber(L,4), v = 0; char out[4096] = "", err[256] = "";
    if(!moc_host_date){ lua_pushnil(L); lua_pushliteral(L,"utils.date_*_format: không có DateFormatter của hệ thống"); return 2; }
    if(moc_host_date(op, fmt, text, ts, tz, lo, out, sizeof out, &v, err, sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0] ? err : "không đọc được ngày giờ"); return 2; }
    if(op) lua_pushnumber(L,v); else lua_pushstring(L,out);
    return 1;
}
/* op "clear": trả JSON các mục rồi xoá; "write": payload JSON {items:[{kiểu: base64}], local_only, expiration}. *out do nơi gọi free(). */
extern int (moc_host_pasteboard_items)(const char *op, const char *payload, char **out, char *err, size_t errcap) __attribute__((weak));
static int l_hb_pasteboard(lua_State *L){
    const char *op = luaL_checkstring(L,1), *payload = luaL_checkstring(L,2); char *out = NULL, err[256] = "";
    if(!moc_host_pasteboard_items){ lua_pushnil(L); lua_pushliteral(L,"pasteboard: chỉ có trên iOS"); return 2; }
    OwnBox *ob = ownbox_new(L); int rc = moc_host_pasteboard_items(op, payload, &out, err, sizeof err); ob->p = out;
    if(rc){ lua_pushnil(L); lua_pushstring(L, err[0] ? err : "pasteboard: thất bại"); return 2; }
    if(out) ownbox_push(L, ob, strlen(out)); else lua_pushliteral(L,"[]");
    return 1;
}
extern int (moc_host_encode_jpeg)(int w, int h, const unsigned char *rgba, double quality, unsigned char **out, size_t *outn) __attribute__((weak));
extern int (moc_host_image_to_album)(int w, int h, const unsigned char *rgba, char *err, size_t errcap) __attribute__((weak));
extern int (moc_host_qr_decode)(int w, int h, const unsigned char *rgba, char *out, size_t cap) __attribute__((weak));
static int l_hb_img_jpeg(lua_State *L){
    Img *im = img_live(L,1); double q = luaL_checknumber(L,2); unsigned char *out = NULL; size_t n = 0;
    if(!(q >= 0 && q <= 1)) q = 1;                                       /* 80, 100 or -1: the best quality, as in the original */
    if(!moc_host_encode_jpeg){ lua_pushnil(L); lua_pushliteral(L,"jpeg_data: chỉ có trên iOS (ImageIO)"); return 2; }
    OwnBox *ob = ownbox_new(L); unsigned char *tmp; const unsigned char *px = img_multiplied(L, im, &tmp); int rc = moc_host_encode_jpeg(im->w, im->h, px, q, &out, &n); free(tmp); ob->p = out;
    if(rc || !out){ lua_pushnil(L); lua_pushliteral(L,"jpeg_data: mã hoá JPEG thất bại"); return 2; }
    ownbox_push(L, ob, n); return 1;
}
static int l_hb_img_album(lua_State *L){
    Img *im = img_live(L,1); char err[256] = "";
    if(!moc_host_image_to_album){ lua_pushnil(L); lua_pushliteral(L,"save_to_album: chỉ có trên iOS (PhotoKit)"); return 2; }
    unsigned char *tmp; const unsigned char *px = img_multiplied(L, im, &tmp); int rc = moc_host_image_to_album(im->w, im->h, px, err, sizeof err); free(tmp);
    if(rc){ lua_pushnil(L); lua_pushstring(L, err[0] ? err : "save_to_album: thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_hb_img_qr(lua_State *L){                                   /* -> văn bản | nil (không có mã) | nil, lỗi */
    Img *im = img_live(L,1); char out[8192] = "";
    if(!moc_host_qr_decode){ lua_pushnil(L); lua_pushliteral(L,"qr_decode: chỉ có trên iOS (Vision)"); return 2; }
    unsigned char *tmp; const unsigned char *px = img_multiplied(L, im, &tmp); int rc = moc_host_qr_decode(im->w, im->h, px, out, sizeof out); free(tmp);
    if(rc || !out[0]){ lua_pushnil(L); return 1; }
    lua_pushstring(L,out); return 1;
}
/* brightness = (299 r + 587 g + 114 b + 500) / 1000; 65536 pixels to a part */
#define LIGHT(P) (((P)&255)*299u + ((P)>>8&255)*587u + ((P)>>16&255)*114u + 500u)
typedef struct { uint32_t *q; size_t n, *hist; uint32_t least; } GreyWork;
static void grey_count_part(void *what, size_t part){
    GreyWork *w=(GreyWork*)what; size_t at=part<<16, end=w->n-at<65536?w->n:at+65536; unsigned char row[4096]; unsigned h[4][256]; memset(h,0,sizeof h);
    for(;at<end;at+=sizeof row){ size_t z=end-at<sizeof row?end-at:sizeof row, k=0; const uint32_t *p=w->q+at;
        MOC_EACH(c,z, row[c]=(unsigned char)((LIGHT(p[c])>>3)*33555u>>22); );      /* / 1000, exact up to 255999 */
        for(k=0;k+4<=z;k+=4){ h[0][row[k]]++; h[1][row[k+1]]++; h[2][row[k+2]]++; h[3][row[k+3]]++; }      /* four tables: equal neighbours do not wait for each other */
        for(;k<z;k++) h[0][row[k]]++; }
    for(int i=0;i<256;i++){ size_t c=(size_t)h[0][i]+h[1][i]+h[2][i]+h[3][i]; if(c) __atomic_fetch_add(w->hist+i,c,__ATOMIC_RELAXED); }
}
static void grey_split_part(void *what, size_t part){
    GreyWork *w=(GreyWork*)what; size_t at=part<<16, z=w->n-at<65536?w->n-at:65536; uint32_t *p=w->q+at; const uint32_t least=w->least; MOC_EACH(c,z, p[c]=(p[c]&0xff000000u)|(LIGHT(p[c])>=least?0xffffffu:0u); );
}
#undef LIGHT
static int l_hb_img_binary(lua_State *L){                               /* đen trắng TẠI CHỖ; không có ngưỡng = Otsu. Sáng hơn ngưỡng -> trắng. */
    Img *im = img_live(L,1); int otsu = lua_isnoneornil(L,2); double th = otsu ? 0 : luaL_checknumber(L,2); if(th!=th) th=0; size_t n = (size_t)im->w * im->h, hist[256] = {0}; uint32_t *q = (uint32_t*)(void*)im->rgba;
    if(!im->opaque && !px_all_opaque(im->rgba,n)) for(size_t i=0;i<n;i++){ unsigned char *p=im->rgba+4*i, c[3]; if(!(i&65535) && stop_now()) return stop_error(L); if(p[3]!=255){ img_shown(p,c); memcpy(p,c,3); p[3]=255; } }      /* observed: by the colour get_color returns, and the result has no transparent pixels */
    if(otsu){ GreyWork k={q,n,hist,0}; if(stop_now()) return stop_error(L); moc_parallel((n+65535)>>16,&k,grey_count_part); }
    im->dark_fg=0;
    if(otsu){
        double sum = 0, sb = 0, best = -1; size_t wb = 0; th = 0;
        for(int i=0;i<256;i++) sum += (double)i * hist[i];
        for(int i=0;i<256;i++){ wb += hist[i]; if(!wb) continue; size_t wf = n - wb; if(!wf) break; sb += (double)i * hist[i];
            double d = sb/wb - (sum-sb)/wf, v = (double)wb * wf * d * d; if(v > best){ best = v; th = i; } }
    }
    const uint32_t least = th < 0 ? 0 : !(th < 255) ? 0xffffffffu : ((uint32_t)floor(th) + 1) * 1000u;      /* brighter than th without a division for each pixel */
    GreyWork k={q,n,NULL,least}; if(stop_now()) return stop_error(L); moc_parallel((n+65535)>>16,&k,grey_split_part); im->opaque=1;
    lua_pushvalue(L,1); return 1;
}
static int l_hb_img_flat(lua_State *L){                                 /* cả ảnh một màu? */
    Img *im = img_live(L,1); size_t n = (size_t)im->w * (size_t)im->h; const unsigned char *p = im->rgba;
    for(size_t i=1;i<n;i++) if(memcmp(p,p+4*i,3)){ lua_pushboolean(L,0); return 1; }
    lua_pushboolean(L,1); return 1;
}
static int l_hb_img_take(lua_State *L){                                 /* (a, b): a nhận nội dung của b, b thành rỗng; trả a */
    Img *a = img_live(L,1), *b = img_live(L,2); if(in_finalizer(L)) return luaL_error(L,"image: không thay ảnh trong __gc");
    if(a != b){
        Img t = *a; *a = *b; *b = t;
        free(b->rgba); g_img_native_bytes -= b->accounted; b->rgba = NULL; b->accounted = 0; b->w = b->h = 0;
    }
    lua_pushvalue(L,1); return 1;
}
static int l_hb_img_find(lua_State *L){                                  /* (image, template, similarity | options, left, top, right, bottom); argument errors of the script: Lua/compat/image.lua */
    lua_settop(L,8);
    Img *im=img_live(L,1), *sm=img_live(L,2);
    int all=color_flag(L,3,"find_all",0);
    double threshold=95, scale=1;
    if(lua_istable(L,3)){
        const char *keys[]={"sim","similarity","similar","confidence_threshold"};
        for(int i=0;i<4;i++){
            lua_getfield(L,3,keys[i]); threshold=luaL_optnumber(L,-1,threshold); lua_pop(L,1);
        }
        lua_getfield(L,3,"downscale"); scale=luaL_optnumber(L,-1,1); lua_pop(L,1);
        lua_getfield(L,3,"mask"); lua_replace(L,8);
    } else threshold=luaL_optnumber(L,3,95);
    if(scale!=scale || threshold!=threshold) return luaL_error(L,"find_image: tham số ngoài khoảng");
    const int nothing=scale<=0;                                             /* reduced to nothing: not found, as observed */
    scale=scale<0.1?0.1:scale>1?1:scale; if(all) threshold=threshold<0?0:threshold>100?100:threshold;
    Img *mask=lua_isnil(L,8)?NULL:img_live(L,8);
    im=img_live(L,1); sm=img_live(L,2);
    if(mask && (mask->w!=sm->w || mask->h!=sm->h)) return luaL_error(L,"find_image: sai kích thước mặt nạ");
    lua_Integer l=luaL_optinteger(L,4,0),t=luaL_optinteger(L,5,0),r=luaL_optinteger(L,6,im->w-1),b=luaL_optinteger(L,7,im->h-1);
    if(!l && !t && !r && !b){ r=im->w-1; b=im->h-1; }                       /* documented: region 0, 0, 0, 0 is the whole image */
    if(l>r){ lua_Integer z=l; l=r; r=z; }
    if(t>b){ lua_Integer z=t; t=b; b=z; }
    if(l<0) l=0;
    if(t<0) t=0;
    if(r>im->w-1) r=im->w-1;                              /* a match lies inside the region (1.3.8-20260402 let it reach one pixel further, 20261225 does not) */
    if(b>im->h-1) b=im->h-1;
    FimHit *hits=NULL; int n=0, rc=0; OwnBox *ob=ownbox_new(L), *copy=ownbox_new(L), *copy2=ownbox_new(L);
    if(l<=r && t<=b && threshold<=100 && !nothing && sm->w>0 && sm->h>0){      /* an empty template is nowhere */
        size_t in=(size_t)im->w*(size_t)im->h, tn=(size_t)sm->w*(size_t)sm->h; unsigned char *tmp, *small;
        FimJob j; memset(&j,0,sizeof j); j.iw=im->w; j.l=(int)l; j.t=(int)t; j.rw=(int)(r-l+1); j.rh=(int)(b-t+1); j.tw=sm->w; j.th=sm->h; j.mask=mask?mask->rgba:NULL;
        j.opaque=px_opaque(im->rgba,in) && px_opaque(sm->rgba,tn) && (!mask || px_opaque(mask->rgba,tn));
        j.im=img_multiplied(L,im,&tmp); copy->p=tmp; j.tp=img_multiplied(L,sm,&small); copy2->p=small;
        if(mask){                                                            /* the template counts where the mask is not 0, channel by channel */
            if(!small && (small=(unsigned char*)malloc(tn*4))) memcpy(small,j.tp,tn*4);
            copy2->p=small; j.tp=small; if(!small) rc=1; else for(size_t k=0;k<4*tn;k++) if(!mask->rgba[k]) small[k]=0;
        }
        if(!rc) rc=fim_search(&j,threshold,scale,all,stop_now,&hits,&n);
        free(copy->p); free(copy2->p); copy->p=copy2->p=NULL;
    }                                                                       /* above 100 nothing is similar enough */
    if(rc==2) return stop_error(L);
    if(rc) return luaL_error(L,"find_image: hết bộ nhớ");
    for(int i=0;i<n;i++){ hits[i].x+=(int)l; hits[i].y+=(int)t; }
    if(!all){ int x=n?hits[0].x:-1, y=n?hits[0].y:-1; double p=n?hits[0].score:0; free(hits); lua_pushinteger(L,x); lua_pushinteger(L,y); lua_pushnumber(L,p); return 3; }
    ob->p=hits; lua_createtable(L,n,0);
    for(int i=0;i<n;i++){
        lua_createtable(L,0,3);
        lua_pushinteger(L,hits[i].x); lua_setfield(L,-2,"x");
        lua_pushinteger(L,hits[i].y); lua_setfield(L,-2,"y");
        lua_pushnumber(L,hits[i].score); lua_setfield(L,-2,"confidence");
        lua_rawseti(L,-2,i+1);
    }
    free(hits); ob->p=NULL; return 1;
}
static unsigned char *img_gray(lua_State *L, int idx, int *w, int *h){           /* ảnh ở idx -> mặt phẳng xám (userdata ở đỉnh stack) */
    idx = lua_absindex(L,idx);
    Img *im = check_img(L,idx); if(!im->rgba || im->w < 1 || im->h < 1) luaL_error(L,"ảnh đã giải phóng");
    size_t n = (size_t)im->w * (size_t)im->h; *w = im->w; *h = im->h; unsigned char *g = (unsigned char*)lua_newuserdatauv(L,n,0);
    im = check_img(L,idx); if(!im->rgba) luaL_error(L,"ảnh đã giải phóng");
    for(size_t i=0;i<n;i++){ const unsigned char *p = im->rgba + 4*i; g[i] = (unsigned char)((p[0]*9798 + p[1]*19235 + p[2]*3735 + 16384) >> 15); }
    return g;
}
static int l_hb_img_features(lua_State *L){                              /* (ảnh, {mẫu…}, ngưỡng điểm) -> {{chỉ số mẫu, điểm, góc độ, x1,y1 … x4,y4}, …} */
    luaL_checktype(L,2,LUA_TTABLE); double low = luaL_checknumber(L,3); lua_settop(L,3); int m = (int)lua_rawlen(L,2), up = 1, w, h; if(m < 1 || m > 256) return luaL_error(L,"cần 1..256 ảnh mẫu");
    for(int i=1;i<=m;i++){ lua_rawgeti(L,2,i); Img *t = check_img(L,-1); if(t->w < 80 || t->h < 80) up = 2; lua_pop(L,1); }
    unsigned char *g = img_gray(L,1,&w,&h); if((double)w*h*up*up > 64e6) up = 1;
    FtPattern pt; ft_pattern(&pt); OwnBox *own = ownbox_new(L); FtKeys k; int most = (int)fmin(12000, 3000 + (double)w*h*up*up/400), rc = ft_detect(g,w,h,up,most,&pt,stop_now,&k); own->p = k.v;
    if(rc == 2) return stop_error(L);
    if(rc) return luaL_error(L,"hết bộ nhớ");
    lua_newtable(L); int out = lua_gettop(L);
    for(int i=1;i<=m;i++){
        int tw, th; FtHit z = {{0},0,0,0}; lua_rawgeti(L,2,i); unsigned char *t = img_gray(L,-1,&tw,&th); rc = ft_find(t,tw,th,g,w,h,&k,up,low,&pt,stop_now,&z);
        if(rc == 2) return stop_error(L);
        if(rc == 1) return luaL_error(L,"hết bộ nhớ");
        if(!rc){
            const double c[8] = {0,0,tw,0,tw,th,0,th}; lua_createtable(L,11,0); lua_pushinteger(L,i); lua_rawseti(L,-2,1); lua_pushnumber(L,z.score); lua_rawseti(L,-2,2); lua_pushnumber(L,atan2(z.m[3],z.m[0])*180/3.14159265358979323846); lua_rawseti(L,-2,3);
            for(int q=0;q<4;q++){ lua_pushnumber(L,z.m[0]*c[2*q]+z.m[1]*c[2*q+1]+z.m[2]); lua_rawseti(L,-2,4+2*q); lua_pushnumber(L,z.m[3]*c[2*q]+z.m[4]*c[2*q+1]+z.m[5]); lua_rawseti(L,-2,5+2*q); }
            lua_rawseti(L,out,(lua_Integer)lua_rawlen(L,out)+1);
        }
        lua_settop(L,out);
    }
    return 1;
}
extern int moc_load_coreml(lua_State *L);   /* Lua/handbook/coreml_embed.c */
/* (biểu thức, chuỗi) -> JSON mảng các đoạn khớp, theo NSRegularExpression. */
extern int (moc_host_regex)(const char *pattern, const char *text, char **json, char *err, size_t errcap) __attribute__((weak));
/* (key) -> text the host knows, for the keys the compat layer asks; nil = not known */
static int l_hb_app_info(lua_State *L){
    const char *k = luaL_checkstring(L, 1);
    if(strcmp(k, "ports") && strcmp(k, "interface_language") && strcmp(k, "serial") && strcmp(k, "preferences")) return 0;
    return app_str(L, k);
}
static int l_hb_regex(lua_State *L){
    const char *p = luaL_checkstring(L,1), *t = luaL_checkstring(L,2); char err[256] = ""; OwnBox *own = ownbox_new(L);
    if(!moc_host_regex){ lua_pushnil(L); lua_pushliteral(L,"biểu thức chính quy chỉ có trên iOS"); return 2; }
    char *out = NULL; int rc = moc_host_regex(p,t,&out,err,sizeof err); own->p = out;
    if(rc || !out){ lua_pushnil(L); lua_pushstring(L, err[0] ? err : "biểu thức không hợp lệ"); return 2; }
    lua_pushstring(L,out); return 1;
}
static int l_coreml_load(lua_State *L){                                 /* (thư viện của engine, có .module) -> hàm dựng onnxruntime. Gọi khi script chạm vào module lần đầu (đỡ RAM cho script không dùng) */
    static const luaL_Reg fns[] = {{"compile",l_ml_compile},{"open",l_ml_open},{"predict",l_ml_predict},{"result",l_ml_result},{"model_info",l_ml_info},{"close",l_ml_close},{NULL,NULL}};
    luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1);
    if(moc_load_coreml(L)) return lua_error(L);
    tsr_open(L); luaL_setfuncs(L, fns, 0);
#ifdef MOC_HAVE_ORT
    luaL_newlib(L, ORT_FNS); lua_setfield(L,-2,"ort");
#endif
    lua_pushvalue(L,1); lua_call(L,2,1); return 1;
}
/* ---------- Thư viện nguồn mở của handbook: phần engine cho Lua/extlibs/extlibs.c mượn ---------- */
static int ext_check(lua_State *L){ ctl_check(L); return 0; }
static int ext_sockets_on(void){ char v[4] = ""; return !moc_host_app_str("script_sockets", v, sizeof v) && v[0] == '1'; }   /* on unless turned off in Settings */
static const luaL_Reg ext_fns[] = {{"random",l_utils_random_bytes},
    {"b64enc",l_utils_b64enc},{"b64dec",l_utils_b64dec},{"hexenc",l_utils_hexenc},{"hexdec",l_utils_hexdec},{NULL,NULL}};
static const MocExtHost EXT_HOST = {dbg_stopping, ext_check, ext_sockets_on, dbg_open_socket, run_chdir, ext_fns, md5_block, sha1_block, sha256_block, sha512_block};
extern int moc_compat_open(lua_State *L, int p);   /* Lua/compat/parts.c */
extern void moc_compat_leave(lua_State *L), moc_std_fds_end(void);
extern void moc_compat_warm(lua_State *L);
/* Compiles the engine's own Lua ahead of the first script (chunk.c keeps it). Any thread; nothing of it runs. */
void moc_auto_warm(void){
    lua_State *L = luaL_newstate(); if(!L) return;
    moc_chunk_load(L,SHARED_LUA,strlen(SHARED_LUA),SHARED_LUA); lua_settop(L,0);
    moc_chunk_load(L,PRELUDE,strlen(PRELUDE),"=xtouchpr"); lua_settop(L,0);
    moc_load_handbook(L); lua_settop(L,0); moc_load_xui(L); lua_settop(L,0);
    moc_compat_warm(L);
    lua_close(L);
}
static int handbook_open(lua_State *L){                                 /* 0 = OK; khác 0: thông báo ở đỉnh stack */
    static const luaL_Reg fns[] = {{"is_ctl",l_os_is_restart},{"die",l_hb_die},{"finish",l_hb_finish},{"main_yield",l_hb_main_yield},{"user_co",l_hb_user_co},{"sealed",l_hb_sealed},{"event_source",l_hb_event_source},{"random32",l_hb_random32},{"device_num",l_hb_device_num},{"qr",l_hb_qr},{"contacts",l_hb_contacts},{"dialog",l_hb_dialog},{"dialog_result",l_hb_dialog_result},{"hash",l_hb_hash},{"unlink",l_file_unlink},{"copy_bytes",l_file_copy_bytes},{"getcwd",l_hb_getcwd},{"chdir",l_hb_chdir},{"link",l_hb_link},{"readlink",l_hb_readlink},{"mkdir_p",l_hb_mkdir_p},{"tree_remove",l_hb_tree_remove},{"tree_copy",l_hb_tree_copy},{"kinds",l_hb_kinds},{"tree_attr",l_hb_tree_attr},{"tree",l_hb_tree},{"readable",l_hb_readable},{"elapsed",l_hb_elapsed},{"nap",l_hb_nap},
        {"http",l_http_job},{"http_result",l_http_result},{"unrotate",l_hb_unrotate},{"view_size",l_screen_view},{"view_scale",l_screen_view_scale},{"img_differ",l_hb_img_differ},{"ocr_languages",l_hb_ocr_languages},{"sysctl",l_hb_sysctl},{"atexit",l_hb_atexit},{"ftp_start",l_hb_ftp_start},{"http_file",l_hb_http_file},{"ftp_result",l_hb_ftp_result},{"date",l_hb_date},{"pasteboard",l_hb_pasteboard},{"img_jpeg",l_hb_img_jpeg},
        {"img_album",l_hb_img_album},{"img_qr",l_hb_img_qr},{"img_binary",l_hb_img_binary},{"img_take",l_hb_img_take},{"img_flat",l_hb_img_flat},{"img_find_image",l_hb_img_find},{"img_features",l_hb_img_features},{"regex",l_hb_regex},{"app_info",l_hb_app_info},{NULL,NULL}};
    if(moc_load_handbook(L)) return 1;
    lua_newtable(L); luaL_setfuncs(L, fns, 0);
    lua_pushcfunction(L, l_coreml_load); lua_setfield(L,-2,"coreml_load");
#if defined(TARGET_OS_IOS) && TARGET_OS_IOS
    lua_pushboolean(L,1); lua_setfield(L,-2,"vision");
#endif
    luaL_getmetatable(L, IMG_MT); lua_getfield(L,-1,"__index"); lua_setfield(L,-3,"image"); lua_pop(L,1);
    { char t[8] = ""; lua_pushboolean(L, !moc_host_app_str("trollstore", t, sizeof t) && t[0] == '1'); lua_setfield(L,-2,"trollstore"); }
    { static const luaL_Reg dbg[] = {{"dbg_getlocal",dbg_getlocal},{"dbg_setlocal",dbg_setlocal},{"dbg_getupvalue",dbg_getupvalue},{"dbg_setupvalue",dbg_setupvalue},{"dbg_sethook",dbg_sethook},{"dbg_gethook",dbg_gethook},{NULL,NULL}}; luaL_setfuncs(L,dbg,0); dbg_hook_table(L); lua_pushcfunction(L,luaopen_debug); lua_call(L,0,1); lua_setfield(L,-2,"debug"); }      /* debug.* of Lua/compat/std.lua */
    lua_pushvalue(L,-1); lua_insert(L,-3);                              /* keep the natives for Lua/compat */
    if(lua_pcall(L,1,0,0) || moc_compat_open(L,-1)) return 1;
    lua_pop(L,1); return 0;
}

/* Engine: lấy ngữ cảnh lần chạy, đăng ký global xpp/xui; gói XPP -> package.path + thư mục làm việc = gói (g_run_cwd giữ để trả lại). */
static int g_run_cwd = -1;
static const char k_chunk = 0;                 /* registry: chunk name of the script, "@<path>" */
static int xui_open(lua_State *L){
    pthread_mutex_lock(&g_ctx_mu);
    char *script = g_ctx_script, *bundle = g_ctx_bundle;
    g_ctx_script = g_ctx_bundle = NULL;
    pthread_mutex_unlock(&g_ctx_mu);
    if(script){ lua_pushfstring(L, "@%s", script); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_chunk); }
    char lang[256]; lang[0] = 0;
    if(moc_host_app_str("languages", lang, sizeof lang) || !lang[0]) if(moc_host_app_str("language", lang, sizeof lang)) lang[0] = 0;
    lua_getglobal(L,"XXT_HOME_PATH");
    const char *home = lua_tostring(L,-1);                                             /* còn trên stack tới khi nạp xong */
    int rc = xui_load(L, bundle, script, home, lang, 1);
    if(!rc){
        lua_pop(L,1);                                                                  /* bảng nội bộ: không lộ cho script */
        lua_setglobal(L,"xui"); lua_setglobal(L,"xpp");
        lua_pop(L,1);
        if(bundle){
            lua_getglobal(L,"package"); lua_getfield(L,-1,"path");
            const char *old = lua_tostring(L,-1);
            if(!strpbrk(bundle,";?")){ lua_pushfstring(L,"%s/?.lua;%s/?/init.lua;%s", bundle, bundle, old ? old : ""); lua_setfield(L,-3,"path"); }
            lua_pop(L,2);
            /* Tài liệu XPP: script tới tài nguyên gói bằng đường dẫn tương đối. Thư mục làm việc là của CẢ tiến trình; ứng dụng không dùng
               đường dẫn tương đối ở chỗ khác. Trả lại khi script kết thúc. */
            if(g_run_cwd < 0) g_run_cwd = open(".", O_RDONLY|O_DIRECTORY|O_CLOEXEC);
            if(g_run_cwd < 0 || chdir(bundle)){                                        /* không nhớ được chỗ cũ hoặc không vào được gói: không chạy ở thư mục sai */
                if(g_run_cwd >= 0) close(g_run_cwd);
                g_run_cwd = -1; rc = 1;
                lua_pushfstring(L, "không vào được thư mục gói: %s", strerror(errno));
            }
        }
    }
    free(script); free(bundle);
    return rc;
}
static void xui_leave(void){ moc_path_folder(NULL); if(g_run_cwd >= 0){ if(fchdir(g_run_cwd)){ /* thư mục cũ đã mất */ } close(g_run_cwd); g_run_cwd = -1; } }

/* Bộ dựng độc lập: hạn thời gian + bộ nhớ cho mã .xui/Info.lua. Hạn nằm ở biến riêng của luồng (mỗi lần dựng chạy trọn trên một luồng) nên đặt/đọc không cấp phát. */
static _Thread_local double tl_xui_end;
static double mono_now(void){ struct timespec now; clock_gettime(CLOCK_MONOTONIC,&now); return (double)now.tv_sec + now.tv_nsec/1e9; }
static void xui_deadline(lua_State *L, lua_Debug *ar){
    (void)ar;
    if(mono_now() > tl_xui_end){
        lua_sethook(L, xui_deadline, LUA_MASKCOUNT|LUA_MASKCALL, 1000);                /* pcall trong tệp không nuốt được mãi */
        luaL_error(L, "chạy quá lâu");
    }
}
/* Trình xử lý lỗi của các lần chạy có bảo vệ: đổi lỗi thành CHUỖI ngay trong vùng bảo vệ (đổi số -> chuỗi có cấp phát). */
/* The text of the error on top, without a call of Lua that could raise: the memory may still be full, and an error without protection ends the whole app. An object that is no text: its __tostring, protected (lcurl's). */
static const char *last_words(lua_State *L, char b[64]){
    if(lua_type(L,-1) > LUA_TSTRING){ lua_pushcfunction(L,solo_meta); lua_insert(L,-2); lua_pcall(L,1,1,0); }
    if(lua_isinteger(L,-1)) snprintf(b, 64, LUA_INTEGER_FMT, (LUAI_UACINT)lua_tointeger(L,-1));
    else if(lua_type(L,-1) == LUA_TNUMBER){ snprintf(b, 56, LUA_NUMBER_FMT, (LUAI_UACNUMBER)lua_tonumber(L,-1)); if(b[strspn(b, "-0123456789")] == 0) strcat(b, ".0"); }
    else return lua_type(L,-1) == LUA_TSTRING ? lua_tostring(L,-1) : NULL;
    return b;
}
static int solo_meta(lua_State *L){ if(luaL_getmetafield(L,1,"__tostring") != LUA_TNIL) luaL_tolstring(L,1,NULL); return 1; }
static int solo_msgh(lua_State *L){ if(lua_type(L,1) != LUA_TSTRING) luaL_tolstring(L,1,NULL); return 1; }
/* Thông báo lỗi sau lua_pcall mà không cấp phát. */
static const char *solo_error(lua_State *L){ return lua_type(L,-1) == LUA_TSTRING ? lua_tostring(L,-1) : "thiếu bộ nhớ"; }
typedef struct { const char *fn, *bundle, *file, *args, *home, *langs; char *result; } XuiEval;
/* Toàn bộ công việc trong MỘT lời gọi có bảo vệ: hết bộ nhớ ở bất kỳ bước nào cũng thành lỗi, không gọi panic làm chết ứng dụng. */
static int xui_eval_body(lua_State *L){
    XuiEval *ev = (XuiEval*)lua_touserdata(L,1);
    luaL_requiref(L,"_G",luaopen_base,1); luaL_requiref(L,"string",luaopen_string,1); luaL_requiref(L,"table",luaopen_table,1);
    luaL_requiref(L,"math",luaopen_math,1); luaL_requiref(L,"utf8",luaopen_utf8,1);
    lua_settop(L,1);
    json_new(L, &JSON_INNER); lua_setglobal(L,"json");
    json_sentinels(L);
    static const luaL_Reg filefns[]={{"read",l_xui_read},{"write",l_xui_write},{NULL,NULL}};     /* plist.read/write dùng */
    lua_newtable(L); luaL_setfuncs(L, filefns, 0); lua_setglobal(L,"file");
    static const luaL_Reg utilfns[]={{"base64_encode",l_utils_b64enc},{"base64_decode",l_utils_b64dec},{NULL,NULL}};   /* plist <data> */
    lua_newtable(L); luaL_setfuncs(L, utilfns, 0); lua_setglobal(L,"utils");
    tl_xui_end = mono_now() + 5;
    if(luaL_dostring(L,SHARED_LUA) || xui_load(L, ev->bundle, ev->bundle ? NULL : ev->file, ev->home, ev->langs, 0)) return lua_error(L);
    /* stack: … xpp xui nội_bộ */
    lua_sethook(L, xui_deadline, LUA_MASKCOUNT, 1000);
    lua_getfield(L,-1, ev->fn);
    lua_pushstring(L, ev->file ? ev->file : "");
    if(ev->args){
        lua_Integer count = -1;
        if(json_decode_text(L, &JSON_INNER, ev->args, strlen(ev->args), 0, &count) != 1 || count < 0) return luaL_error(L,"tham số không phải mảng JSON");
        lua_pushinteger(L, count); lua_setfield(L,-2,"n");                             /* null -> nil: số tham số lấy từ đây, không từ # */
    }
    lua_call(L, ev->args ? 2 : 1, 2);
    if(lua_isnil(L,-2)) return lua_error(L);                                          /* nil, lỗi */
    lua_pop(L,1);
    lua_pushlightuserdata(L,(void*)&JSON_INNER); lua_pushcclosure(L, l_json_encode, 1); lua_insert(L,-2);
    lua_call(L,1,1);
    size_t n; const char *s = lua_tolstring(L,-1,&n);
    if(!s || !(ev->result = dupmem(s,n))) return luaL_error(L,"không mã hoá được JSON");
    return 0;
}
/* fn: "document" | "info" | "snippet" | "generate" (args = mảng JSON). Ngoài gói (bundle NULL) chỉ dùng cho .snippet: file là đường dẫn tệp. */
/* Tell the path mapper where the home folder is. Every entry that runs Lua calls it: a package may be opened before the first script. */
static void home_sync(void){ char home[MOC_PATH_MAX] = ""; if(!moc_host_app_str("data_path",home,sizeof home)) moc_path_home(home); }
static char *xui_eval_here(const char *fn, const char *bundle, const char *file, const char *args, const char *home, const char *langs, char *err, size_t cap){
    home_sync();
    if(err && cap) err[0] = 0;
    int snippet = !strcmp(fn,"snippet") || !strcmp(fn,"generate");
    if(bundle && !*bundle) bundle = NULL;
    if(!bundle && !snippet){ if(err) snprintf(err,cap,"thiếu thư mục gói"); return NULL; }
    if(args && strlen(args) > XUI_FILE_MAX){ if(err) snprintf(err,cap,"tham số quá lớn"); return NULL; }
    Mem mem = {0, (size_t)64*1024*1024};
    lua_State *L = lua_newstate(mem_alloc, &mem);
    if(!L){ if(err) snprintf(err,cap,"thiếu bộ nhớ"); return NULL; }
    mark_solo(L, 1);
    XuiEval ev = { fn, bundle, file, args, home, langs, NULL };
    lua_pushcfunction(L, solo_msgh); lua_pushcfunction(L, xui_eval_body); lua_pushlightuserdata(L, &ev);
    if(lua_pcall(L,1,0,1)){ if(err) snprintf(err,cap,"%s", solo_error(L)); free(ev.result); ev.result = NULL; }
    /* Tệp có thể để lại __gc lặp mãi: đóng state vẫn có hạn (lgc.c cho hook chạy trong finalizer). */
    tl_xui_end = mono_now() + 0.5; lua_sethook(L, xui_deadline, LUA_MASKCOUNT, 1000);
    lua_close(L);
    return ev.result;
}
typedef struct { const char *fn, *bundle, *file, *args, *home, *langs; char *err; size_t cap; char *r; } XuiArgs;
static void xui_here(void *p){ XuiArgs *a = p; a->r = xui_eval_here(a->fn, a->bundle, a->file, a->args, a->home, a->langs, a->err, a->cap); }
static char *xui_eval(const char *fn, const char *bundle, const char *file, const char *args, const char *home, const char *langs, char *err, size_t cap){
    XuiArgs a = { fn, bundle, file, args, home, langs, err, cap, NULL }; with_room(xui_here, &a); return a.r;
}
/* Tài liệu .xui đã kiểm + bản địa hoá, dạng JSON (free()). NULL + err khi lỗi. An toàn từ luồng nền bất kỳ, kể cả khi script đang chạy. */
char *moc_xui_document(const char *bundle, const char *file, const char *home, const char *langs, char *err, size_t cap){
    return xui_eval("document", bundle, file, NULL, home, langs, err, cap);
}
/* Info.lua của gói, dạng JSON (free()). */
char *moc_xpp_info(const char *bundle, char *err, size_t cap){ return xui_eval("info", bundle, NULL, NULL, NULL, NULL, err, cap); }
/* .snippet: mô tả hàng đợi bộ chọn; và chạy generator với kết quả đã chọn (mảng JSON) -> {"value": …}. Mã người dùng: hạn 5 s, 64 MiB. */
char *moc_snippet_info(const char *bundle, const char *file, const char *home, const char *langs, char *err, size_t cap){
    return xui_eval("snippet", bundle, file, NULL, home, langs, err, cap);
}
char *moc_snippet_run(const char *bundle, const char *file, const char *args_json, const char *home, const char *langs, char *err, size_t cap){
    return xui_eval("generate", bundle, file, args_json ? args_json : "[]", home, langs, err, cap);
}

/* ===================== /api/proc-value/<op> · /api/proc-queue/<op> · /api/proc-dict/run (Web Control) =====================
   Giao diện như module-proc-operations.lua của bản gốc (đọc tĩnh, mã tự viết): thân JSON {key, value, key_encoding, value_encoding, max_size}, encoding "base64" cho byte
   bất kỳ. Chạy trong lua_State riêng nên an toàn từ luồng mạng khi script đang chạy; kho proc_* dùng chung, có khoá. */
static const char *PROC_API_LUA =
 "local kind, op, body = ...\n"
 "local done = 'operation completed'\n"
 "if kind == 'dict' then\n"
 "  if op ~= 'run' then return 400, 'operation not found.' end\n"
 "  local r, err = proc_dict_run(body)\n"
 "  if not r then err = tostring(err) if not utf8.len(err) then err = err:gsub('[\\128-\\255]', '?') end\n"
 "    return 200, json.encode{code = 1, message = 'operation failed', ok = false, error = err} end\n"
 "  return 200, json.encode{code = 0, message = done, ok = true, result = utils.base64_encode(r), result_encoding = 'base64'}\n"
 "end\n"
 "local OPS = {value = {put = true, get = true}, queue = {['push-back'] = proc_queue_push_back, ['push-front'] = proc_queue_push_front, push = proc_queue_push_back,\n"
 "  ['pop-front'] = proc_queue_pop_front, ['pop-back'] = proc_queue_pop_back, pop = proc_queue_pop_back, ['count-value'] = proc_queue_count_value,\n"
 "  ['pop-value'] = proc_queue_pop_value, clear = proc_queue_clear, read = proc_queue_read}}\n"
 "local b = json.decode(body, true)\n"
 "if type(b) ~= 'table' or type(b.key) ~= 'string' then return 400, 'argument error.' end\n"
 "local f = OPS[kind] and OPS[kind][op]\n"
 "if not f then return 400, 'operation not found.' end\n"
 "local function dec(s, enc) if enc ~= 'base64' then return s end return (utils.base64_decode(s, true)) end\n"
 "local key = dec(b.key, b.key_encoding)\n"
 "if not key or key == '' or #key > 256 or key:find('\\0', 1, true) then return 400, '`key` is invalid' end\n"
 "local value\n"
 "if op == 'put' or op:find('^push') or op:find('value$') then\n"
 "  if type(b.value) ~= 'string' then return 400, 'argument error.' end\n"
 "  value = dec(b.value, b.value_encoding)\n"
 "  if not value then return 400, '`value` is invalid' end\n"
 "end\n"
 "local max = 10000\n"
 "if b.max_size ~= nil then max = math.type(b.max_size) and math.tointeger(b.max_size) if not max or max < 1 then return 400, 'argument error.' end end\n"
 "local function reply(o) o.code = 0 o.message = done o.key = b.key o.key_encoding = b.key_encoding == 'base64' and 'base64' or nil return json.encode(o) end\n"
 /* Giá trị trong kho là byte bất kỳ: có byte không phải UTF-8 mà bên gọi không xin base64 -> vẫn trả đủ, dạng base64 kèm value_encoding (không mất dữ liệu, không lỗi). */
 "local function values(list, make)\n"
 "  local b64 = b.value_encoding == 'base64'\n"
 "  for _, v in ipairs(list) do if b64 then break end b64 = not utf8.len(v) end\n"
 "  if b64 then for i, v in ipairs(list) do list[i] = utils.base64_encode(v) end end\n"
 "  local o = make(list) o.value_encoding = b64 and 'base64' or nil return reply(o)\n"
 "end\n"
 /* Mọi thao tác đổi kho: dựng VÀ cấp phát xong câu trả lời (_reply) rồi mới đổi, trong cùng một lần giữ khoá -> không có chỗ nào đổi rồi mà lại báo lỗi. */
 "_proc_locked(function()\n"
 "  if op == 'put' then _reply(values({proc_get(key), value}, function(l) return {old_value = l[1], value = l[2]} end)) _proc_set(key, value)\n"
 "  elseif op == 'get' then _reply(values({proc_get(key)}, function(l) return {value = l[1]} end))\n"
 "  elseif op:find('^push') then\n"
 "    _reply(reply{size = math.min(proc_queue_size(key) + 1, max, 10000)})\n"
 "    if f(key, value, max) == 0 then _reply(reply{size = 0}) end\n"
 "  elseif op == 'count-value' then _reply(reply{size = f(key, value)})\n"
 "  elseif op == 'pop-value' then _reply(reply{size = proc_queue_count_value(key, value)}) f(key, value)\n"
 "  elseif op == 'read' or op == 'clear' then\n"
 "    _reply(values(proc_queue_read(key), function(l) return {values = setmetatable(l, json.array_mt)} end)) if op == 'clear' then _proc_queue_drop(key) end\n"
 "  else local back = op ~= 'pop-front' _reply(values({_proc_queue_peek(key, back)}, function(l) return {value = l[1]} end)) _proc_queue_drop(key, back) end end)\n"
 "return 200\n";
static _Thread_local long tl_dict_left;
static void dict_solo_hook(lua_State *L, lua_Debug *ar){
    (void)ar;
    if((tl_dict_left -= 1000) < 0){ lua_sethook(L, dict_solo_hook, LUA_MASKCOUNT|LUA_MASKCALL, 1000); luaL_error(L, "proc_dict_run: vượt giới hạn số lệnh"); }
}
static int l_proc_dict_solo(lua_State *L){                                            /* _proc_dict_call cho lua_State riêng (không đụng hook/biến của engine) */
    luaL_checktype(L,1,LUA_TFUNCTION); lua_settop(L,1);
    PROC_LOCK();
    tl_dict_left = PROC_DICT_STEPS;
    lua_sethook(L, dict_solo_hook, LUA_MASKCOUNT, 1000);
    int rc = lua_pcall(L,0,1,0);
    int over = tl_dict_left < 0;
    lua_sethook(L, xui_deadline, LUA_MASKCOUNT, 1000);                                 /* về lại hạn giờ chung của lần gọi: __tostring/__gc còn sót cũng bị cắt */
    PROC_UNLOCK();
    lua_pushboolean(L, rc == 0 && !over); lua_insert(L,-2);
    if(over){ lua_pop(L,1); lua_pushliteral(L,"proc_dict_run: vượt giới hạn số lệnh"); }
    return 2;
}
static int l_proc_locked(lua_State *L){                                               /* _proc_locked(hàm) -> kết quả của hàm, giữ khoá kho suốt lúc chạy; lỗi ném lại sau khi nhả */
    lua_settop(L,1);
    PROC_LOCK();
    int rc = lua_pcall(L,0,1,0);
    PROC_UNLOCK();
    return rc ? lua_error(L) : 1;
}
static int l_proc_queue_drop(lua_State *L){                                           /* _proc_queue_drop(khoá): xoá cả hàng đợi · (khoá, true|false): bỏ một phần tử ở cuối|đầu. Không cấp phát */
    const char *k = proc_key(L); int one = !lua_isnoneornil(L,2), back = lua_toboolean(L,2);
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);
    if(e){
        while(e->qn){ free(pq_take(e,back).p); tl_proc_changed = 1; if(one) break; }
        proc_q_release(e); proc_gc_ent(e);
    }
    PROC_UNLOCK();
    return 0;
}
static int l_proc_set(lua_State *L){                                                  /* _proc_set(khoá, giá trị): như proc_put nhưng không trả giá trị cũ -> sau khi đổi kho không còn gì có thể lỗi */
    const char *k = proc_key(L), *why; size_t n; const char *v = proc_val(L,2,&n);
    return proc_store(k, v, n, NULL, NULL, &why) ? luaL_error(L,"proc_put: %s", why) : 0;
}
static int l_proc_queue_peek(lua_State *L){                                           /* _proc_queue_peek(khoá, ở_cuối) -> phần tử, không lấy ra; '' khi rỗng */
    const char *k = proc_key(L); int back = lua_toboolean(L,2);
    OwnBox *ob = ownbox_new(L); size_t n = 0; int had = 0;
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0);
    if(e && e->qn){ ProcStr *it = &e->q[back ? e->qhead + e->qn - 1 : e->qhead]; had = 1; n = it->n; ob->p = dupmem(it->p, n); }
    PROC_UNLOCK();
    if(had && !ob->p) return luaL_error(L,"hết bộ nhớ");
    if(had) ownbox_push(L, ob, n); else lua_pushliteral(L,"");
    return 1;
}
#define PROC_API_SECONDS 5
typedef struct { const char *kind, *op, *body; size_t n; int status; char *result; } ProcApi;
static int l_proc_reply(lua_State *L){                                                /* _reply(văn bản): cấp phát sẵn phản hồi 200 */
    ProcApi *a = (ProcApi*)lua_touserdata(L, lua_upvalueindex(1)); size_t n; const char *t = luaL_checklstring(L,1,&n);
    char *p = dupmem(t,n);
    if(!p) return luaL_error(L,"hết bộ nhớ");
    free(a->result); a->result = p; return 0;
}
static int proc_api_body(lua_State *L){
    ProcApi *a = (ProcApi*)lua_touserdata(L,1);
    luaL_requiref(L,"_G",luaopen_base,1); luaL_requiref(L,"string",luaopen_string,1); luaL_requiref(L,"table",luaopen_table,1);
    luaL_requiref(L,"math",luaopen_math,1); luaL_requiref(L,"utf8",luaopen_utf8,1);
    lua_settop(L,1);
    static const luaL_Reg sysfns[]={{"mtime",l_sys_mtime},{NULL,NULL}},
        utilfns[]={{"base64_encode",l_utils_b64enc},{"base64_decode",l_utils_b64dec},{"gen_uuid",l_utils_gen_uuid},{NULL,NULL}},
        procfns[]={{"proc_put",l_proc_put},{"proc_get",l_proc_get},{"proc_take",l_proc_take},{"proc_queue_push",l_proc_queue_push},{"proc_queue_pop",l_proc_queue_pop},
            {"proc_queue_push_back",l_proc_queue_push},{"proc_queue_push_front",l_proc_queue_push_front},{"proc_queue_pop_front",l_proc_queue_pop},{"proc_queue_pop_back",l_proc_queue_pop_back},
            {"proc_queue_read",l_proc_queue_read},{"proc_queue_clear",l_proc_queue_clear},{"proc_queue_size",l_proc_queue_size},{"proc_queue_count_value",l_proc_queue_count_value},
            {"proc_queue_pop_value",l_proc_queue_pop_value},{"_proc_dict_call",l_proc_dict_solo},{"_proc_locked",l_proc_locked},{"_proc_queue_drop",l_proc_queue_drop},{"_proc_queue_peek",l_proc_queue_peek},{"_proc_set",l_proc_set},{NULL,NULL}};
    json_new(L, &JSON_INNER); lua_setglobal(L,"json"); json_sentinels(L);
    lua_newtable(L); luaL_setfuncs(L, utilfns, 0); lua_setglobal(L,"utils");
    lua_newtable(L); luaL_setfuncs(L, sysfns, 0); lua_setglobal(L,"sys");
    lua_newtable(L); lua_pushcfunction(L, luaopen_os); lua_call(L,0,1);
    lua_getfield(L,-1,"time"); lua_setfield(L,-3,"time"); lua_getfield(L,-1,"clock"); lua_setfield(L,-3,"clock"); lua_pop(L,1); lua_setglobal(L,"os");
    lua_pushglobaltable(L); luaL_setfuncs(L, procfns, 0); lua_pop(L,1);
    lua_pushlightuserdata(L,a); lua_pushcclosure(L, l_proc_reply, 1); lua_setglobal(L,"_reply");
    tl_xui_end = mono_now() + PROC_API_SECONDS;
    lua_sethook(L, xui_deadline, LUA_MASKCOUNT, 1000);
    if(moc_chunk_load(L,SHARED_LUA,strlen(SHARED_LUA),SHARED_LUA) || lua_pcall(L,0,LUA_MULTRET,0) || moc_chunk_load(L,PROC_API_LUA,strlen(PROC_API_LUA),"=proc-api")) return lua_error(L);
    lua_pushstring(L,a->kind); lua_pushstring(L,a->op); lua_pushlstring(L,a->body,a->n);
    lua_call(L,3,2);
    a->status = (int)lua_tointeger(L,-2);
    if(a->status == 200 && a->result && lua_isnil(L,-1)) return 0;                    /* đã có sẵn từ _reply */
    size_t n; const char *t = lua_tolstring(L,-1,&n);
    if(!t || !(a->result = dupmem(t,n))) return luaL_error(L,"hết bộ nhớ");
    return 0;
}
/* kind "value" | "queue" | "dict". Trả văn bản (free()): *status 200 -> JSON; khác -> lý do ngắn. NULL = hết bộ nhớ. */
static char *proc_api_here(const char *kind, const char *op, const char *body, size_t n, int *status){
    Mem mem = {0, (size_t)160*1024*1024};
    lua_State *L = lua_newstate(mem_alloc, &mem);
    *status = 500;
    if(!L) return NULL;
    mark_solo(L, 1);
    ProcApi a = { kind, op, body ? body : "", body ? n : 0, 500, NULL };
    lua_pushcfunction(L, solo_msgh); lua_pushcfunction(L, proc_api_body); lua_pushlightuserdata(L, &a);
    tl_proc_changed = 0;
    if(lua_pcall(L,1,0,1)){
        if(tl_proc_changed && a.result && strcmp(a.kind,"dict")) a.status = 200;       /* kho đã đổi, phản hồi đã có: hạn giờ tới ngay sau đó không biến thành báo lỗi */
        else { const char *m = solo_error(L); free(a.result); a.result = dupmem(m, strlen(m)); a.status = 400; }
    }
    tl_xui_end = mono_now() + 0.5; lua_sethook(L, xui_deadline, LUA_MASKCOUNT, 1000);  /* __gc lặp mãi trong mã proc-dict: đóng state vẫn có hạn */
    lua_close(L);
    *status = a.status;
    return a.result;
}

typedef struct { const char *kind, *op, *body; size_t n; int *status; char *r; } ProcArgs;
static void proc_here(void *p){ ProcArgs *a = p; a->r = proc_api_here(a->kind, a->op, a->body, a->n, a->status); }
char *moc_proc_api(const char *kind, const char *op, const char *body, size_t n, int *status){
    ProcArgs a = { kind, op, body, n, status, NULL };
    if(kind && !strcmp(kind,"dict")) with_room(proc_here, &a); else proc_here(&a);          /* "dict" runs code of the caller */
    return a.r;
}

static int hurries(lua_State *L){ lua_Hook h = lua_gethook(L); return h == hook || h == dbg_hook; }
static int auto_run_impl(const char *code, const char *launch_json, int via_app, const DbgCfg *dbg, char *out, size_t capacity){
    home_sync(); moc_fs_stop = stop_now;
    if(moc_root_begin) moc_root_begin();                         /* in the background: runs already, unless it died */
    g_restart_target[0] = 0;
    out[0]=0;
    if(moc_hid_prepare) moc_hid_prepare();
    if(strlen(code) > 32u*1024*1024){ snprintf(out,capacity,"Script quá dài"); return 1; }
    Mem mem = {0, script_room()};
    lua_State *L = lua_newstate(mem_alloc, &mem);
    if(!L){ snprintf(out,capacity,"Thiếu bộ nhớ"); return 1; }
    mark_solo(L, 0);
    /* GC THẾ HỆ (generational): đo thực tế (tests/gcbench.c) cho thấy với workload automation
       (rác ngắn hạn mỗi "khung" + cache giữ lại) nhanh hơn ~2-6% VÀ đỉnh RAM thấp hơn ~35% so với
       incremental mặc định — hợp iPhone 6s (2GB/2 lõi) + tránh pause mark dài gây khựng UI.
       Chọn bằng SỐ ĐO, không phỏng đoán. (minor=20, major=100 mặc định cho đỉnh RAM thấp nhất.) */
    lua_gc(L, LUA_GCGEN, 0, 0);
    inputs_reset();
    g_ctl_req = 0; g_grace_end = 0; g_run_t0 = run_clock(); g_paused_s = 0;
    moc_lua_hurries = hurries; __atomic_store_n(&moc_lua_hurry, moc_host_should_stop() ? 1 : 0, __ATOMIC_RELAXED);        /* a Stop between these two is seen by the hook a moment later */
    luaL_requiref(L,"_G",luaopen_base,1);       lua_pop(L,1);
    luaL_requiref(L,"string",luaopen_string,1); lua_pop(L,1);
    luaL_requiref(L,"table",luaopen_table,1);   lua_pop(L,1);
    luaL_requiref(L,"utf8",luaopen_utf8,1);     lua_pop(L,1);
    /* math + coroutine: THUẦN VM/libm, không syscall -> an toàn mở đầy đủ trong sandbox. */
    luaL_requiref(L,"math",luaopen_math,1);
    {   static const luaL_Reg mathcompat[]={{"pow",l_m_pow},{"cosh",l_m_cosh},{"sinh",l_m_sinh},{"tanh",l_m_tanh},
            {"log10",l_m_log10},{"frexp",l_m_frexp},{"ldexp",l_m_ldexp},{NULL,NULL}};
        luaL_setfuncs(L, mathcompat, 0); }
    lua_pop(L,1);
    luaL_requiref(L,"coroutine",luaopen_coroutine,1);
    /* R14-04/R15-02: kiểm yêu cầu hủy NGAY khi resume/hàm wrap trả về luồng gọi (móc trong Lua/lcorolib.c). */
    moc_co_resume_check = ctl_co_check;
    lua_pop(L,1);
    /* R14-03: xpcall không gọi handler người dùng khi đang hủy (không đệ quy handler). */
    { extern lua_CFunction moc_quiet_frame; moc_quiet_frame = ctl_msgh; }
    lua_pushcfunction(L, l_xpcall_safe); lua_setglobal(L, "xpcall");
    /* io (như gốc Lua 5.3: script gốc dùng io.open/io.lines/io.write nhiều). Quyền truy cập tệp = sandbox kernel iOS,
       NGANG namespace file.* sẵn có (không mở rộng phạm vi). GỠ io.popen (fork/exec bị cấm trên iOS). */
    luaL_requiref(L,"io",luaopen_io,1);
    lua_pushnil(L); lua_setfield(L,-2,"popen");
    io_harden(L);                                  /* stdin=/dev/null, chặn FIFO/thiết bị, setvbuf/seek luồng chuẩn */
    lua_pop(L,1);
    /* debug TỐI THIỂU: traceback/getinfo (xpcall, log lỗi). KHÔNG sethook/gethook/setlocal/setupvalue/setmetatable/
       getregistry — hook đếm lệnh của engine phục vụ nút Dừng/Tạm dừng, ghi đè sẽ phá cơ chế dừng. */
    luaL_requiref(L,"debug",luaopen_debug,0);         /* bản đầy đủ chỉ nằm trên stack, KHÔNG gán toàn cục */
    lua_createtable(L,0,2);
    lua_getfield(L,-2,"traceback"); lua_setfield(L,-2,"traceback");
    lua_getfield(L,-2,"getinfo");   lua_setfield(L,-2,"getinfo");
    lua_setglobal(L,"debug");
    lua_pop(L,1);
    luaL_getsubtable(L, LUA_REGISTRYINDEX, LUA_LOADED_TABLE);
    lua_getglobal(L,"debug"); lua_setfield(L,-2,"debug");                 /* require('debug') -> bản tối thiểu */
    lua_pop(L,1);
    /* os: mở bản chuẩn (như gốc) rồi GỠ phần không hợp app iOS.
       GIỮ: time/date/clock/difftime, remove/rename (ngang file.remove/file.rename), getenv (biến môi trường app).
       THAY: exit -> kết thúc SCRIPT sạch (không thoát app).
       GỠ: execute (iOS cấm tạo tiến trình), tmpname (tmpnam không an toàn), setlocale (đổi locale cả app). */
    luaL_requiref(L,"os",luaopen_os,1);
    {
        static const char *os_drop[]={"execute","tmpname","setlocale",NULL};
        for(int i=0; os_drop[i]; i++){ lua_pushnil(L); lua_setfield(L,-2,os_drop[i]); }
        lua_pushcfunction(L, l_os_exit); lua_setfield(L,-2,"exit");
        lua_newtable(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_exit_key);      /* sentinel exit riêng của lần chạy */
        lua_pushcfunction(L, l_os_restart); lua_setfield(L,-2,"restart");
        lua_newtable(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_restart_key);   /* sentinel riêng của lần chạy */
    }
    lua_pop(L,1);

    static const luaL_Reg touchfns[]={{"down",l_touch_down},{"move",l_touch_move},{"up",l_touch_up},{"_down",l_touch_isdown},
        {"show_pose",l_touch_show_pose},{NULL,NULL}};   /* show_pose: READY-PENDING-PERMISSION */
    static const luaL_Reg keyfns[]  ={{"down",l_key_down},{"up",l_key_up},{"_paste",l_key_paste},
        {"send_text",l_key_send_text},{NULL,NULL}};     /* send_text: READY-PENDING-PERMISSION (IME/HID) */
    static const luaL_Reg accelfns[]={{"simulate",l_accel_simulate},{"shake",l_accel_shake},
        {"rotate_home_on_top",l_accel_rot_top},{"rotate_home_on_bottom",l_accel_rot_bottom},
        {"rotate_home_on_left",l_accel_rot_left},{"rotate_home_on_right",l_accel_rot_right},{NULL,NULL}};
    static const luaL_Reg screenfns[]={{"size",l_screen_size},{"snapshot",l_screen_snapshot},{"image",l_screen_image},{"color",l_screen_color},
        {"get_color",l_screen_get_color},{"width",l_screen_width},{"height",l_screen_height},
        {"find_color",l_screen_find_color},{"is_colors",l_screen_is_colors},{"ocr",l_screen_ocr},
        {"ocr_detail",host_detail},
        {"scale_factor",l_screen_scale_factor},{"logical",l_screen_logical},
        /* phiên chụp màn hình — READY-PENDING-PERMISSION (cần quyền screen-capture) */
        {"init",l_screen_init},{"keep",l_screen_keep},{"unkeep",l_screen_unkeep},{"is_keeped",l_screen_is_keeped},
        {"rotate_xy",l_screen_rotate_xy},{"init_home_on_top",l_screen_init_home_top},
        {"init_home_on_bottom",l_screen_init_home_bottom},{"init_home_on_left",l_screen_init_home_left},
        {"init_home_on_right",l_screen_init_home_right},{"get_color_rgb",l_screen_get_color_rgb},{"orientation",l_screen_orientation},{"rotate",l_screen_rotate},
        {"set_scale",l_screen_set_scale},{"set_dev_size",l_screen_set_dev_size},{NULL,NULL}};
    static const luaL_Reg sysfns[]  ={{"msleep",l_sys_msleep},{"log",l_sys_log},{"toast",l_sys_toast},{"tick",l_sys_tick},{"cfversion",l_sys_cfversion},
        {"time",l_sys_time},{"clock",l_sys_clock},{"rnd",l_sys_rnd},
        {"available_memory",l_sys_available_memory},{"total_memory",l_sys_total_memory},
        {"language",l_sys_language},{"version",l_sys_osversion},{"xtversion",l_sys_version_app},{"mtime",l_sys_mtime},{"osversion",l_sys_osversion},
#ifndef _WIN32
        {"free_disk_space",l_sys_free_disk_space},{"getpid",l_sys_getpid},{"getppid",l_sys_getppid},
        {"realpath",l_sys_realpath},{"utsname",l_sys_utsname},{"local_ip",l_sys_local_ip},
        {"stat",l_sys_stat},{"lstat",l_sys_lstat},{"statvfs",l_sys_statvfs},{"lchown",l_sys_lchown},{"chown",l_sys_chown},{"chmod",l_sys_chmod},{"lchmod",l_sys_lchmod},{"times",l_sys_times},
#endif
        {NULL,NULL}};
    static const luaL_Reg utilsfns[]={{"base64_encode",l_utils_b64enc},{"base64_decode",l_utils_b64dec},
        {"hex_encode",l_utils_hexenc},{"hex_decode",l_utils_hexdec},{"url_encode",l_utils_urlenc},{"url_decode",l_utils_urldec},
        {"md5",l_utils_md5},{"sha1",l_utils_sha1},{"sha256",l_utils_sha256},{"sha512",l_utils_sha512},{"crc32",l_utils_crc32},
        {"gen_uuid",l_utils_gen_uuid},{"random_bytes",l_utils_random_bytes},
        /* tính năng host iOS (API công khai + quyền người dùng); non-iOS -> lỗi gọn */
        {"qr_encode",l_utils_qr_encode},
        {"remove_all_contacts",l_utils_remove_all_contacts},
        {"open_code_scanner",l_utils_open_code_scanner},{"close_code_scanner",l_utils_close_code_scanner},
        {"video_to_album",l_utils_video_to_album},{NULL,NULL}};
    static const luaL_Reg webviewfns[]={{"show",l_webview_show},{"eval",l_webview_eval},
        {"frame",l_webview_frame},{"hide",l_webview_hide},{"destroy",l_webview_destroy},
        {"_layout",l_webview_layout},{NULL,NULL}};
    static const luaL_Reg filefns[] ={{"read",l_file_read},{"write",l_file_write},{"append",l_file_append},
        {"exists",l_file_exists},{"is_dir",l_file_is_dir},{"is_link",l_file_is_link},{"size",l_file_size},
        {"mode",l_file_mode},{"mtime",l_file_mtime},
        {"_mkdir",l_lfs_mkdir},{"_rmdir",l_lfs_rmdir},{"mkdir",l_file_mkdir},{"list",l_file_list},{"find",l_file_find},{"touch",l_file_touch},
        {"read_lines",l_file_read_lines},{NULL,NULL}};
    static const luaL_Reg clipfns[]={{"get",l_clip_get},{"set",l_clip_set},
        {"has_text",l_clip_has},{"clear",l_clip_clear},
        {"get_url",l_clip_get_url},{"set_url",l_clip_set_url},{"has_url",l_clip_has_url},
        {"get_image",l_clip_get_image},{"set_image",l_clip_set_image},{"has_image",l_clip_has_image},{NULL,NULL}};
    static const luaL_Reg pbfns[]={{"read",l_pb_read},{"write",l_pb_write},{NULL,NULL}};
    static const luaL_Reg devicefns[]={{"name",l_device_name},{"model",l_device_model},
        {"system_version",l_device_system_version},{"battery_state",l_device_battery_state},
        {"idiom",l_device_idiom},{"battery_level",l_device_battery_level},
        {"screen_scale",l_device_screen_scale},{"screen_size",l_device_screen_size},
        {"brightness",l_device_brightness},{"orientation",l_device_orientation},{"vendor_id",l_device_vendor_id},
        {"volume",l_device_volume},{"ifaddrs",l_device_ifaddrs},{"is_vpn_on",l_device_is_vpn_on},
        {"set_brightness",l_device_set_brightness},{"flash",l_device_flash},{"vibrate",l_device_vibrate},{"reset_idle",l_device_reset_idle},
        {"type",l_device_type},{"play_sound",l_device_play_sound},{"stop_sound",l_device_stop_sound},{NULL,NULL}};
    static const luaL_Reg httpfns[]={{"request",l_http_request},{NULL,NULL}};
    static const luaL_Reg ftpfns[]={{NULL,NULL}};
    static const luaL_Reg dialogfns[]={{NULL,NULL}};
    static const luaL_Reg appfns[]={{"bundle_id",l_app_bundle_id},{"version",l_app_version},
        {"build",l_app_build},{"name",l_app_name},{"bundle_path",l_app_bundle_path},{"data_path",l_app_data_path},
        {"open_url",l_app_open_url},{"can_open",l_app_can_open},
        {"used_memory",l_app_used_memory},{"is_front",l_app_is_front},
        {"bid",l_app_bid},{"localized_name",l_app_localized_name},{NULL,NULL}};
    static const luaL_Reg imagefns[]={{"new",l_image_new},{"load_file",l_image_load_file},
        {"load_data",l_image_load_data},{"compare",l_image_compare},{"is",l_image_is},
        {"merge",l_image_merge},{"new_text_image",l_image_new_text},{NULL,NULL}};
    static const luaL_Reg colorfns[]={{"rgb",l_color_rgb},{"explode",l_color_explode},
        {"distance",l_color_distance},{"similar",l_color_similar},
        {"red",l_color_red},{"green",l_color_green},{"blue",l_color_blue},
        {"gray",l_color_gray},{"hex",l_color_hex},{"from_hex",l_color_from_hex},{NULL,NULL}};
    static const luaL_Reg cvfns[]={{"cvt_color",l_cv_cvt_color},{"threshold",l_cv_threshold},
        {"in_range",l_cv_in_range},{"bitwise_and",l_cv_bitwise_and},{"bitwise_or",l_cv_bitwise_or},
        {"bitwise_xor",l_cv_bitwise_xor},{"bitwise_not",l_cv_bitwise_not},
        {"morphology_ex",l_cv_morphology},{"canny",l_cv_canny},{"match_template",l_cv_match_template},
        {"min_max_loc",l_cv_min_max_loc},{"rectangle",l_cv_rectangle},{"set_to",l_cv_set_to},
        {"get_structuring_element",l_cv_get_structuring_element},
        {"from_image",l_cv_from_image},{"to_image",l_cv_to_image},{"version",l_cv_version},
        {"absdiff",l_cv_absdiff},{"find_contours",l_cv_find_contours},
        {"contour_area",l_cv_contour_area},{"bounding_rect",l_cv_bounding_rect},
        /* cv mở rộng C thuần (V5) */
        {"resize",l_cv_resize},{"crop",l_cv_crop},{"flip",l_cv_flip},{"rotate",l_cv_rotate},
        {"blur",l_cv_blur},{"gaussian_blur",l_cv_gaussian_blur},{"median_blur",l_cv_median_blur},
        {"normalize",l_cv_normalize},{"histogram",l_cv_histogram},{"warp_affine",l_cv_warp_affine},
        {"hough_lines",l_cv_hough_lines},{"match_template_map",l_cv_match_template_map},
        {"warp_perspective",l_cv_warp_perspective},{"erode",l_cv_erode},{"dilate",l_cv_dilate},
        {"hough_circles",l_cv_hough_circles},{NULL,NULL}};
    static const luaL_Reg zipfns[]={{"open",l_zip_open},{NULL,NULL}};   /* zip.open; hằng số CREATE/… set dưới */
    /* vocr.* — OCR trên object ảnh bất kỳ (host Vision). ocr_screen = alias screen.ocr (PRELUDE). */
    static const luaL_Reg vocrfns[]={{"ocr_image",host_vocr_image},{"ocr_obj",host_vocr_obj},{NULL,NULL}};
    static const luaL_Reg permfns[]={{"status",l_perm_status},{"kind",l_perm_kind},
        {"request",l_perm_request},{"list",l_perm_list},{"is_granted",l_perm_is_granted},{NULL,NULL}};   /* Permission Manager */
    static const luaL_Reg clearfns[]={{"cookies",l_clear_cookies},{"caches",l_clear_caches},
        {"keychain",l_clear_keychain},{"all_photos",l_clear_all_photos},{NULL,NULL}};   /* clear.* OWN-SCOPE (dữ liệu chính app) */
    g_img_native_bytes = 0;   /* reset ngân sách bộ nhớ ảnh cho lần chạy này */
    reg(L,"touch",touchfns); reg(L,"key",keyfns); reg(L,"screen",screenfns); reg(L,"sys",sysfns);
    reg(L,"accelerometer",accelfns);  /* READY-PENDING-PERMISSION: mô phỏng cảm biến (cần entitlement/host) */
    cjson_open(L,&JSON_PUBLIC); lua_setglobal(L,"json"); reg(L,"utils",utilsfns); reg(L,"file",filefns); reg(L,"clipboard",clipfns);
    reg(L,"pasteboard",pbfns);
    json_sentinels(L);
    reg(L,"device",devicefns); reg(L,"http",httpfns); reg(L,"ftp",ftpfns); reg(L,"dialog",dialogfns); reg(L,"app",appfns);
    reg(L,"image",imagefns); reg(L,"color",colorfns); reg(L,"cv",cvfns);
    reg(L,"vocr",vocrfns);   /* OCR object ảnh (ocr_screen alias gắn trong PRELUDE) */
    reg(L,"webview",webviewfns);  /* overlay WKWebView (host iOS; non-iOS -> lỗi gọn) */
    reg(L,"permission",permfns);  /* Permission Manager: status/kind/request/list (runtime, không đọc plist nguồn) */
    reg(L,"clear",clearfns);      /* clear.cookies/caches/keychain OWN-SCOPE (bảo vệ license/config/script); phần còn lại reg_unsupported + PRELUDE */
    /* zip.* + hằng số cờ mở (bitmask, kiểu brimworks/lua-zip gốc) */
    reg(L,"zip",zipfns);
    lua_getglobal(L,"zip");
    lua_pushinteger(L,MOC_ZIP_CREATE);   lua_setfield(L,-2,"CREATE");
    lua_pushinteger(L,MOC_ZIP_EXCL);     lua_setfield(L,-2,"EXCL");
    lua_pushinteger(L,MOC_ZIP_TRUNCATE); lua_setfield(L,-2,"TRUNCATE");
    lua_pushinteger(L,MOC_ZIP_RDONLY);   lua_setfield(L,-2,"RDONLY");
    lua_pop(L,1);

    /* Metatable ảnh: __gc free rgba; __index = các phương thức img:size/pixel/crop/compare. */
    static const luaL_Reg imgmethods[]={{"size",l_img_size},{"width",l_img_width},{"height",l_img_height},
        {"pixel",l_img_pixel},{"set_pixel",l_img_set_pixel},{"crop",l_img_crop},{"copy",l_img_copy},
        {"merge",l_img_merge},{"compare",l_img_compare},{"png",l_img_png},
        /* phương thức object ảnh gốc XXTouch */
        {"png_data",l_img_png},{"save_to_png_file",l_img_save_png_file},{"get_color",l_img_get_color},
        {"set_color",l_img_set_color},{"replace_color",l_img_replace_color},{"draw_image",l_img_draw_image},
        {"destroy",l_img_destroy},{"turn_left",l_img_turn_left},{"turn_right",l_img_turn_right},
        {"turn_upondown",l_img_turn_upondown},{"binaryzation",l_img_binaryzation},{"resize_copy",l_img_resize_copy},
        {"find_color",l_img_find_color},{"is_colors",l_img_is_colors},
        /* từ điển chữ ma trận điểm (module dm gốc) */
        {"dm_find_str",l_img_dm_find_str},{"dm_ocr",l_img_dm_ocr},{NULL,NULL}};
    luaL_newmetatable(L, IMG_MT);
    lua_pushcfunction(L, img_gc); lua_setfield(L,-2,"__gc");
    lua_pushcfunction(L, img_tostring); lua_setfield(L,-2,"__tostring");
    lua_newtable(L); luaL_setfuncs(L, imgmethods, 0);
    /* in the original the methods and the metatable are one table: img.__name, img.__tostring… exist; __gc is destroy() */
    lua_pushvalue(L,-1); lua_setfield(L,-2,"__index"); lua_pushliteral(L, IMG_MT); lua_setfield(L,-2,"__name");
    lua_pushcfunction(L, img_tostring); lua_setfield(L,-2,"__tostring"); lua_pushcfunction(L, l_img_destroy); lua_setfield(L,-2,"__gc");
    lua_setfield(L,-2,"__index");
    lua_pushstring(L, "image_object"); lua_setfield(L,-2,"__name");
    lua_getfield(L,-1,"__index"); lua_setfield(L,-2,"__metatable");         /* scripts add methods to getmetatable(img); the real __gc stays out of reach, an image cannot be freed inside a C function */
    lua_pop(L,1);

    /* matrix_dict: module + metatable từ điển + bộ đệm GC (module dm gốc; lõi iOS/MatrixDict.c). */
    static const luaL_Reg mdictfns[]={{"new",l_mdict_new},{"load_string",l_mdict_load_string},{NULL,NULL}};
    static const luaL_Reg mdictmethods[]={{"add_with_string",l_mdict_add},{"remove",l_mdict_remove},{"size",l_mdict_count},{"count",l_mdict_count},
        {"line",l_mdict_line},{"word",l_mdict_word},{NULL,NULL}};
    luaL_newmetatable(L, MDICT_MT);
    lua_pushcfunction(L, mdict_gc); lua_setfield(L,-2,"__gc");
    lua_pushcfunction(L, l_mdict_count); lua_setfield(L,-2,"__len");
    lua_pushcfunction(L, mdict_tostring); lua_setfield(L,-2,"__tostring");
    lua_newtable(L); luaL_setfuncs(L, mdictmethods, 0); lua_pushvalue(L,-1); lua_setfield(L,-2,"__index"); lua_pushliteral(L, MDICT_MT); lua_setfield(L,-2,"__name");
    /* R25-01: getmetatable(dict) does not lead to __gc (called by hand it would free a dictionary in use); it gives the table of the methods, as in the original, so scripts can add their own */
    lua_pushvalue(L,-1); lua_setfield(L,-3,"__metatable"); lua_setfield(L,-2,"__index");
    lua_pop(L,1);
    luaL_newmetatable(L, MDBUF_MT); lua_pushcfunction(L, mdbuf_gc); lua_setfield(L,-2,"__gc");
    lua_pushboolean(L, 0); lua_setfield(L,-2,"__metatable"); lua_pop(L,1);
    reg(L,"matrix_dict",mdictfns);

    /* Metatable zip: __gc đóng/huỷ archive; __index = phương thức arc:count/name/size/read/add/extract/close. */
    static const luaL_Reg zipmethods[]={
        {"count",l_zip_count},{"num_entries",l_zip_count},
        {"name",l_zip_name},{"size",l_zip_size},{"read",l_zip_read},
        {"add",l_zip_add},{"add_file",l_zip_add_file},
        {"extract",l_zip_extract},{"unpack",l_zip_unpack},{"item",l_zip_item},{"each",l_zip_each},{"pack",l_zip_pack},{"locked",l_zip_locked},{"close",l_zip_close},{NULL,NULL}};
    luaL_newmetatable(L, ZIP_MT);
    lua_pushcfunction(L, zip_gc); lua_setfield(L,-2,"__gc");
    lua_newtable(L); luaL_setfuncs(L, zipmethods, 0); lua_setfield(L,-2,"__index");
    lua_pushstring(L, "moc.zip"); lua_setfield(L,-2,"__name");
    lua_pop(L,1);

    /* proc_* đăng ký TRƯỚC PRELUDE: proc_dict_run (PRELUDE) giữ _proc_dict_call làm upvalue rồi gỡ khỏi global. */
    {   static const luaL_Reg procfns[]={{"proc_put",l_proc_put},{"proc_get",l_proc_get},{"proc_queue_push",l_proc_queue_push},
            {"proc_queue_pop",l_proc_queue_pop},{"proc_queue_clear",l_proc_queue_clear},{"proc_queue_size",l_proc_queue_size},
            {"proc_queue_push_back",l_proc_queue_push},{"proc_queue_push_front",l_proc_queue_push_front},{"proc_queue_pop_front",l_proc_queue_pop},
            {"proc_queue_pop_back",l_proc_queue_pop_back},{"proc_queue_read",l_proc_queue_read},{"proc_queue_count_value",l_proc_queue_count_value},
            {"proc_queue_pop_value",l_proc_queue_pop_value},{"proc_take",l_proc_take},{"_proc_dict_call",l_proc_dict_call},{NULL,NULL}};
        for(const luaL_Reg *r=procfns; r->name; r++){ lua_pushcfunction(L,r->func); lua_setglobal(L,r->name); }
    }
    moc_chunk_globals(L,0);
    if(moc_chunk_load(L,SHARED_LUA,strlen(SHARED_LUA),SHARED_LUA) || lua_pcall(L,0,LUA_MULTRET,0) || moc_chunk_load(L,PRELUDE,strlen(PRELUDE),"=xtouchpr") || lua_pcall(L,0,LUA_MULTRET,0)){ snprintf(out,capacity,"prelude: %s",lua_tostring(L,-1)); free_frame(); lua_close(L); return 1; }
    if(xui_open(L)){ snprintf(out,capacity,"xui: %s",lua_tostring(L,-1)); free_frame(); lua_close(L); return 1; }
    if(handbook_open(L)){ snprintf(out,capacity,"handbook: %s",lua_tostring(L,-1)); free_frame(); lua_close(L); return 1; }
    {   /* messages of C functions called through pcall name them in full, as in the original: "bad argument #1 to 'sys.realpath'" */
        static const char *const libs[] = {"sys","app","device","screen","image","file","http","ftp","touch","key","utils","json","plist","pasteboard","clear","thread","webview","zip",NULL};
        luaL_getsubtable(L, LUA_REGISTRYINDEX, LUA_LOADED_TABLE);
        for(int i=0; libs[i]; i++){ if(lua_getglobal(L,libs[i]) == LUA_TTABLE) lua_setfield(L,-2,libs[i]); else lua_pop(L,1); }
        lua_pop(L,1);
    }
    /* Tham số khởi chạy do host truyền (moc_auto_run_ex): _MOC_LAUNCH_ARGS = json.decode(bảng) nếu hợp lệ. */
    lua_pushboolean(L, via_app); lua_setglobal(L, "_MOC_LAUNCHED_VIA_APP");
    /* Host ĐÃ truyền tham số mà giải mã hỏng (không phải object/array, lồng > 500) -> lỗi khởi chạy rõ ràng,
       KHÔNG chạy script với bảng rỗng (review Codex R4-08). */
    int launch_bad = 0;
    if(launch_json && launch_json[0]){
        launch_bad = 1;
        lua_getglobal(L, "json");
        if(lua_istable(L,-1)){
            /* giữ null (json.null) -> mảng không bị cắt, {"k":null} khác khoá vắng (review Codex R3-08) */
            lua_getfield(L,-1,"decode"); lua_pushstring(L, launch_json); lua_pushboolean(L, 1);
            if(lua_pcall(L,2,1,0) == LUA_OK && lua_istable(L,-1)){ lua_setglobal(L, "_MOC_LAUNCH_ARGS"); launch_bad = 0; }
            else lua_pop(L,1);
        }
        lua_pop(L,1);
    }
    {
        lua_getglobal(L,"string");
        lua_pushcfunction(L,l_str_aes128_encrypt); lua_setfield(L,-2,"aes128_encrypt");
        lua_pushcfunction(L,l_str_aes128_decrypt); lua_setfield(L,-2,"aes128_decrypt");
        lua_pushcfunction(L,l_str_from_gbk);       lua_pushvalue(L,-1); lua_setfield(L,-3,"fromgbk"); lua_setfield(L,-2,"from_gbk");
        lua_pop(L,1);
    }
    lua_getglobal(L,"crypto");
    lua_pushcfunction(L,host_keygen); lua_setfield(L,-2,"keygen");
    lua_pushcfunction(L,host_encrypt); lua_setfield(L,-2,"encrypt");
    lua_pushcfunction(L,host_decrypt); lua_setfield(L,-2,"decrypt");
    lua_pushcfunction(L,host_cbc_encrypt); lua_setfield(L,-2,"aes_cbc_encrypt");
    lua_pushcfunction(L,host_cbc_decrypt); lua_setfield(L,-2,"aes_cbc_decrypt");
    lua_pushcfunction(L,host_p256_sign);   lua_setfield(L,-2,"ecc_sign");
    lua_pushcfunction(L,host_p256_verify); lua_setfield(L,-2,"ecc_verify");
    lua_pop(L,1);

    /* lpeg + re (MIT, PUC-Rio) → package.preload: require('lpeg')/require('re') an toàn, không nạp đĩa */
    lua_getglobal(L,"package"); lua_getfield(L,-1,"preload");
    lua_pushcfunction(L,luaopen_lpeg); lua_setfield(L,-2,"lpeg");
    lua_pushcfunction(L,luaopen_re);   lua_setfield(L,-2,"re");
    lua_pushcfunction(L,luaopen_lpeglabel); lua_setfield(L,-2,"lpeglabel");   /* PEG có nhãn lỗi (bản gốc có .so) */
    lua_pushcfunction(L,luaopen_relabel);   lua_setfield(L,-2,"relabel");     /* relabel.lua nhúng */
    if(lua_getfield(L,-1,"cjson") == LUA_TNIL){ lua_pushcfunction(L,l_cjson_open); lua_setfield(L,-3,"cjson"); lua_pushcfunction(L,l_cjson_safe_open); lua_setfield(L,-3,"cjson.safe"); }      /* set by Lua/compat/std.lua */
    lua_pop(L,1);
    moc_extlibs_register(L,&EXT_HOST);
    lua_pop(L,2);
    if(dbg) dbg_session_setup(L);     /* CHỈ phiên gỡ lỗi: LuaPanda/socket.core + debug mở rộng (xem dbg_*) */

    /* ---- 54 API gốc PLATFORM-UNSUPPORTED (iOS non-JB): gọi được + trả lỗi rõ, không crash,
       không giả PASS. Giữ nguyên danh sách đối chiếu (docs/MISSING-FUNCTIONS.md §A). Chạy SAU
       mọi reg/PRELUDE -> chỉ thêm tên chưa có, không ghi đè impl thật. ---- */
    {
        static const char *const app_unsup[] = {"all_procs","bundles","close",
            "install","mem_base_address","mem_find","mem_read","mem_write",
            "quit","run","set_speed_add","uninstall",
            "group_info","lsof","plugin_info","pop_banner","set_tcc", NULL};
        /* 'is_vpn_on' ĐÃ GỠ: có cách CÔNG KHAI (getifaddrs dò giao diện tunnel) -> l_device_is_vpn_on. */
        static const char *const dev_unsup[] = {"assistive_touch_on","assistive_touch_off","is_orien_locked",
            "lock_orien","reduce_motion_on","reduce_motion_off",
            "serial_number","set_name","turn_on_airplane","turn_off_airplane","turn_on_bluetooth",
            "turn_off_bluetooth","turn_on_data","turn_off_data","turn_on_wifi",
            "turn_off_wifi","udid","unlock_orien","unlock_screen","wifi_mac",
            "set_autolock_time", NULL};
        /* Có trong handbook, iOS không cho ứng dụng thường làm: điều khiển ứng dụng khác, quyền hệ thống. */
        static const char *const sys_unsup[] = {"reboot","kill","killall","mgcopyanswer","personalized_advertising","set_location_services","set_personalized_advertising","set_user_tracking","task","user_tracking", NULL};
        /* 'pasteboard' ĐÃ GỠ khỏi danh sách: có tương đương CHÍNH THỨC (UIPasteboard.general.items=[])
           -> triển khai thật = alias clipboard.clear trong PRELUDE (review 2026-12-21). */
        /* cookies/caches/keychain ĐÃ GỠ -> clearfns OWN-SCOPE (bảo vệ license/config). Còn lại vẫn unsup:
           all_keychain/app_data (phạm vi hệ thống/app khác), idfav. */
        /* all_photos ĐÃ GỠ: triển khai qua PhotoKit (iOS buộc xác nhận) — l_clear_all_photos. */
        static const char *const clear_unsup[] = {"all_keychain","app_data",
            "idfav", NULL};
        static const char *const gps_unsup[] = {"clear","fake", NULL};
        reg_unsupported(L,"app",app_unsup);
        reg_unsupported(L,"device",dev_unsup);
        reg_unsupported(L,"clear",clear_unsup);
        reg_unsupported(L,"gps",gps_unsup);
        reg_unsupported(L,"sys",sys_unsup);
    }

    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_sealed) == LUA_TFUNCTION){
        if(lua_pcall(L,0,0,0)){ snprintf(out,capacity,"handbook: %s",lua_tostring(L,-1)); free_frame(); lua_close(L); return 1; }
        lua_pushnil(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_sealed);
    } else lua_pop(L,1);
    moc_chunk_globals(L,1);
    lua_sethook(L,hook,LUA_MASKCOUNT,MOC_HOOK_COUNT);
    int err;
    char chunk[4100] = "";                                                   /* [string ""]:12: … as in the original */
    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_chunk) == LUA_TSTRING && lua_rawlen(L,-1) < sizeof chunk) snprintf(chunk, sizeof chunk, "%s", lua_tostring(L,-1));      /* "@<path of the script>" */
    lua_pop(L,1);
    if(launch_bad){ lua_pushliteral(L,"launch_args: JSON tham số khởi chạy không hợp lệ (cần object/array, lồng <= 1000)"); err = LUA_ERRRUN; }
    else {
        err = luaL_loadbufferx(L,code,strlen(code),dbg && dbg->chunk ? dbg->chunk : chunk,"t");
        if(!err && dbg){
            err = luaL_loadbufferx(L, DBG_BOOT, sizeof DBG_BOOT - 1, "=debug", "t");
            if(!err){ lua_pushstring(L, dbg->host); lua_pushinteger(L, dbg->port); err = lua_pcall(L, 2, 0, 0); }
            if(err) lua_remove(L, -2);              /* bỏ chunk script, giữ thông báo lỗi */
        }
        if(!err && stop_now()){ lua_settop(L,0); lua_pushliteral(L,"Đã dừng"); err = LUA_ERRRUN; }                            /* Dừng tới trước khi chạy: hook đếm lệnh không kịp thấy script ngắn */
        if(!err) err = lua_pcall(L,0,0,0);
        if(!err && !g_ctl_req){ if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_finish) == LUA_TFUNCTION) err = lua_pcall(L,0,0,0); else lua_pop(L,1); }
    }
    /* Kết quả theo CỜ yêu cầu (R13-02): đã yêu cầu restart -> rc 3 kể cả khi script bắt sentinel rồi kết thúc
       bình thường; đã yêu cầu exit -> kết thúc bình thường (rc 0, không thông báo lỗi) dù lỗi cuối là gì. */
    int restart = (g_ctl_req == 2);
    if(g_ctl_req == 1){
        if(err){ lua_pop(L,1); err = 0; }
        if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_death_key) != LUA_TNIL) err = LUA_ERRRUN; else lua_pop(L,1);
    }
    if(restart) snprintf(out,capacity,"restart");                  /* os.restart(): host chạy lại script */
    else if(err){
        char b[64]; const char *m = last_words(L,b); snprintf(out,capacity,"%s", m ? m : "lỗi không rõ"); }
    mem.cap += (size_t)8*1024*1024;                                          /* what the script leaves may fill everything: register_atexit and the finalizers still have room */
    atexit_run(L);      /* register_atexit */
    moc_compat_leave(L);
    release_inputs();   /* nhả mọi chạm/phím còn giữ khi dừng/lỗi */
    release_outputs();
    wv_teardown();      /* huỷ webview script đã tạo (không để overlay mồ côi) */
    free_frame();
    /* lua_close chạy __gc còn treo: cấm tạo tài nguyên mới (webview/chạm/phím) trong lúc đóng, rồi dọn lần nữa
       sau khi đóng — kho theo dõi là biến C, độc lập lua_State (review Codex R4-04). */
    gClosing = 1;
    if(moc_host_should_stop()) g_grace_end = run_clock() + ATEXIT_SECONDS;        /* documented: code run on termination may toast and then sys.msleep(500), also after Stop */
    lua_close(L);
    g_grace_end = 0; late_boxes_free();
    moc_std_fds_end();  /* raw descriptors: after the finalizers, which may use them */
    moc_extlibs_end();
    ort_teardown();
    release_inputs();
    release_outputs(); g_torch = 0;
    wv_teardown();
    free_frame(); free_upright(); free_spare(); gWholeW = gWholeH = 0; gKeep = 0;
    gClosing = 0;
    xui_leave();        /* trả thư mục làm việc (gói XPP) */
    moc_fs_forget();
    __atomic_store_n(&moc_lua_hurry, 0, __ATOMIC_RELAXED);
    return restart ? 3 : (err ? 1 : 0);
}
