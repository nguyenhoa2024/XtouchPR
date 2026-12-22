#define _DEFAULT_SOURCE 1
#include "Bridge.h"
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
#include <utime.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <glob.h>
#include <sys/times.h>
#ifndef PATH_MAX
#define PATH_MAX 4096
#endif
static void moc_usleep(long us){ usleep((unsigned int)us); }
#endif

// Engine tự động hóa của Moc. KHÔNG dùng chung với sandbox văn bản (moc_run).
// Phần thuật toán ảnh (color/find_color/is_colors/find_image) là C thuần, chạy trên buffer RGBA
// do host cấp -> test được trên Linux. Phần đặc quyền (chụp màn hình, HID, OCR) là host hook,
// backend thật nằm ở HID.c / Automation.swift và cần quyền nền tảng (xem docs/PERMISSIONS.md).
//
// phase: 0=down, 1=move, 2=up. Toạ độ pixel theo màn hình thật.
extern void moc_hid_touch(int phase, int finger, double x, double y);
extern void moc_hid_key(const char *name, int down);
// APPLE/PRIVATE — READY-PENDING-PERMISSION: kiến trúc + binding sẵn, cần entitlement Apple được hỗ trợ
// + host impl (chưa có) -> WEAK: thiếu symbol thì binding trả lỗi RÕ RÀNG (không giả thành công, không bỏ API).
extern int  moc_hid_send_text(const char *utf8) __attribute__((weak));          // IME/HID: bơm chuỗi văn bản
extern int  moc_hid_show_pose(int on) __attribute__((weak));                    // overlay điểm chạm (gỡ lỗi)
extern void moc_host_pose_touch(int phase, int finger, double x, double y) __attribute__((weak)); // báo điểm chạm cho overlay
extern int  moc_accel_simulate(double x, double y, double z) __attribute__((weak)); // mô phỏng gia tốc kế
extern int  moc_accel_shake(void) __attribute__((weak));                        // mô phỏng lắc
extern int  moc_accel_rotate(int orientation) __attribute__((weak));            // xoay home 1..4
/* HID.c (iOS): 1 nếu client HID resolve được (cần entitlement); tên phím có hỗ trợ không. Linux: NULL. */
extern int  moc_hid_available(void) __attribute__((weak));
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
// Đặc quyền: host cấp buffer RGBA8888 (malloc, engine tự free). Trả 0 nếu OK.
extern int  moc_host_capture(int *w, int *h, unsigned char **rgba);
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
extern int  moc_host_clip_get_image(int *w, int *h, unsigned char **rgba);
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
extern int  moc_ftp_get(const char *host, int port, const char *user, const char *pass,
                        const char *remote, const char *localpath, int timeout_ms,
                        char *err, size_t errcap) __attribute__((weak));
extern int  moc_ftp_put(const char *host, int port, const char *user, const char *pass,
                        const char *remote, const char *localpath, int timeout_ms,
                        char *err, size_t errcap) __attribute__((weak));
// matrix_dict / dm (iOS/MatrixDict.c, C thuần). WEAK: harness không link MatrixDict.c -> md_dict_new = NULL ->
// matrix_dict.new/load_string báo lỗi gọn (mọi hàm khác chỉ gọi được khi đã có từ điển).
#include "MatrixDict.h"
extern md_dict *md_dict_new(void) __attribute__((weak));
extern void md_dict_free(md_dict *d) __attribute__((weak));
extern int md_dict_count(const md_dict *d) __attribute__((weak));
extern int md_dict_add_line(md_dict *d, const char *line, size_t len, char *err, size_t errcap) __attribute__((weak));
extern int md_dict_load(md_dict *d, const char *text, size_t len, char *err, size_t errcap) __attribute__((weak));
extern const char *md_dict_glyph(const md_dict *d, int i, size_t *wlen, int *w, int *h) __attribute__((weak));
extern size_t md_dict_line(const md_dict *d, int i, char *buf, size_t cap) __attribute__((weak));
extern int md_find_word(const md_dict *d, const unsigned char *fg, int W, int H, int sim, const char *word, size_t wlen,
                        md_box *boxes, int boxcap, int *nbox, md_cancel_fn cancel, void *ctx) __attribute__((weak));
extern int md_ocr(const md_dict *d, const unsigned char *fg, int W, int H, int sim, md_box **out, int *nout,
                  md_cancel_fn cancel, void *ctx) __attribute__((weak));
// --- Tính năng host chỉ chạy trên iOS (API công khai + quyền người dùng). WEAK: non-iOS/harness
// không có impl -> con trỏ NULL -> binding trả lỗi gọn (kiến trúc sẵn, device-tested=0, Swift chưa build macOS).
// qr_encode: CoreImage CIQRCodeGenerator -> RGBA (không cần quyền).
extern int  moc_host_qr_encode(const char *utf8, int scale, int *w, int *h, unsigned char **rgba) __attribute__((weak));
// Contacts (NSContactsUsageDescription): thêm/ xoá-tất-cả liên hệ do script tạo.
extern int  moc_host_contacts_add(const char *name, const char *phone, char *err, size_t errcap) __attribute__((weak));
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
// WebView (WKWebView): overlay web. op: 1=show(url/html -> trả id>=0, -1 lỗi), 2=eval(js->out), 3=frame, 4=hide, 5=show_again, 6=destroy.
// op=2 ghi kết quả JS vào out[0..outcap); các op khác out có thể NULL. Trả 0 OK (hoặc id với op=1), !=0/-1 lỗi.
extern int  moc_host_webview(int op, int id, const char *s, int is_html,
                             double a, double b, double c, double d,
                             char *out, size_t outcap, char *err, size_t errcap) __attribute__((weak));
// Hộp thoại (UIAlertController — API công khai). ĐỒNG BỘ (chặn luồng engine off-main, hiện UI trên main).
// buttons: "Nhãn1\nNhãn2\n..."; *chosen: nút được chọn (1-based). Trả 0 nếu người dùng chọn/nhập; !=0 nếu dừng/lỗi.
extern int  moc_host_dialog_alert(const char *title, const char *message, const char *buttons, int *chosen);
/* Biến thể có tự đóng: timeout_ms > 0. Trả 0 = chọn (chosen 1-based), 1 = huỷ/dừng/lỗi, 2 = hết giờ. */
/* Hộp nhập có placeholder + nút tuỳ biến + tự đóng. *out: host malloc. Trả 0 = đã bấm nút (chosen 1-based),
   1 = huỷ/dừng/lỗi, 2 = hết giờ. */
extern int  moc_host_dialog_prompt(const char *title, const char *message, const char *placeholder, const char *def,
                                   const char *buttons, int timeout_ms, char **out, int *chosen) __attribute__((weak));
extern int  moc_host_dialog_alert_timeout(const char *title, const char *message, const char *buttons, int timeout_ms, int *chosen) __attribute__((weak));
// *out: host malloc chuỗi UTF-8 (engine tự free) nếu người dùng bấm OK; trả 0 OK, 1 nếu huỷ/dừng/lỗi.
extern int  moc_host_dialog_input(const char *title, const char *message, const char *def, char **out);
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
   Engine C chỉ marshal RGBA8888 (w*h*4) ↔ host; TOÀN BỘ OpenCV nằm ở host (iOS: CvBridge.mm, cv::Mat).
   Quy ước: trả 0 nếu OK; *out = buffer RGBA host-malloc (w*h*4), ENGINE tự free(). !=0 = lỗi (không cấp *out).
   Trên Linux (test), hoststub.c cấp bản THAM CHIẾU thuần C (đúng cho op đơn giản) để kiểm marshaling. */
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

/* Trần kích thước 1 ảnh (byte RGBA) — dùng cho image.load_file và screen.find_image. */
#define IMG_MAX_BYTES (64u*1024u*1024u)
/* Kiểu ảnh Lua (userdata IMG_MT) — khai báo sớm để screen.find_image nhận object ảnh. */
#define IMG_MT  "moc.image"
typedef struct { int w, h; unsigned char *rgba; size_t accounted; } Img;
static Img* check_img(lua_State *L, int idx){ return (Img*)luaL_checkudata(L,idx,IMG_MT); }
/* Ngân sách TỔNG bộ nhớ ảnh native mỗi lần chạy (ngoài trần Lua 256 MiB). */
#define IMG_RUN_BUDGET (128u*1024u*1024u)
static size_t g_img_native_bytes = 0;

/* ---------- trần bộ nhớ (chống tràn RAM, không treo) ---------- */
typedef struct { size_t used, cap; } Mem;
/* Chỉ test định nghĩa: trả khác 0 -> lần cấp phát này thất bại (tests/procapi.c thử lỗi ở TỪNG lần cấp phát). App không định nghĩa. */
extern int moc_test_alloc_fails(void) __attribute__((weak));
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
static void free_frame(void){ if(gFrame){ free(gFrame); gFrame = NULL; } gFW = gFH = 0; }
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
static int ensure_frame(void){
    if(gClosing) return 0;                 /* __gc lúc đóng không được chụp khung mới (R5-02) */
    if(gFrame && gKeep) return 1;
    int w = 0, h = 0; unsigned char *b = NULL;
    if(moc_host_capture(&w, &h, &b) || !b || w <= 0 || h <= 0){ if(b) free(b); return 0; }
    if(gOrien){
        int lw = (gOrien==1||gOrien==2) ? h : w, lh = (gOrien==1||gOrien==2) ? w : h;
        unsigned char *r = malloc((size_t)w * (size_t)h * 4);
        if(!r){ free(b); return 0; }
        for(int ly=0; ly<lh; ly++) for(int lx=0; lx<lw; lx++){
            double x, y; orien_to_phys(gOrien, w, h, lx, ly, &x, &y);
            memcpy(r + ((size_t)ly*lw + lx)*4, b + ((size_t)(int)y*w + (int)x)*4, 4);
        }
        free(b); b = r; w = lw; h = lh;
    }
    free_frame(); gFrame = b; gFW = w; gFH = h; return 1;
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
static void inputs_reset(void){ for(int i=0;i<MOC_MAXF;i++) gFDown[i]=0; for(int i=0;i<MOC_MAXK;i++) gKDown[i][0]=0; gKeep=0; gOrien=0; gLegacyF=1; }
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
/* logic (theo screen.init) -> pixel vật lý cho HID. Không đọc được kích thước -> giữ nguyên. */
static void touch_to_phys(double *x, double *y){
    if(!gOrien) return;
    double w=0, h=0;
    if(moc_host_screen_size(&w,&h) || w<=0 || h<=0) return;
    double px, py; orien_to_phys(gOrien, w, h, *x, *y, &px, &py); *x = px; *y = py;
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
    moc_hid_touch(phase, f, x, y);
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
static int l_key_send_text(lua_State *L){ size_t n; const char *s=luaL_checklstring(L,1,&n);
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
    int rc = moc_hid_send_text(s);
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
static int l_accel_simulate(lua_State *L){ double x=luaL_checknumber(L,1),y=luaL_checknumber(L,2),z=luaL_checknumber(L,3);
    if(!moc_accel_simulate) return perm_err(L,"accelerometer.simulate");
    if(moc_accel_simulate(x,y,z)) return host_err(L,"accelerometer.simulate");
    return ok_true(L); }
static int l_accel_shake(lua_State *L){
    if(!moc_accel_shake) return perm_err(L,"accelerometer.shake");
    if(moc_accel_shake()) return host_err(L,"accelerometer.shake");
    return ok_true(L); }
static int l_accel_rot(lua_State *L, int o){
    if(!moc_accel_rotate) return perm_err(L,"accelerometer.rotate_home");
    if(moc_accel_rotate(o)) return host_err(L,"accelerometer.rotate_home");
    return ok_true(L); }
static int l_accel_rot_top(lua_State *L){ return l_accel_rot(L,1); }
static int l_accel_rot_bottom(lua_State *L){ return l_accel_rot(L,2); }
static int l_accel_rot_left(lua_State *L){ return l_accel_rot(L,3); }
static int l_accel_rot_right(lua_State *L){ return l_accel_rot(L,4); }
/* Phiên màn hình — logic C thuần (không cần quyền): hướng toạ độ + giữ khung. */
static int set_orien(lua_State *L, lua_Integer o){
    if(o < 0 || o > 3) return luaL_error(L, "screen.init: hướng phải là 0..3 (0 home dưới, 1 phải, 2 trái, 3 trên)");
    if(gOrien != (int)o){ gOrien = (int)o; free_frame(); }   /* khung cũ đã xoay theo hướng khác */
    return ok_true(L);
}
static int l_screen_init(lua_State *L){ return set_orien(L, luaL_optinteger(L,1,0)); }
static int l_screen_init_home_bottom(lua_State *L){ return set_orien(L,0); }
static int l_screen_init_home_right(lua_State *L){ return set_orien(L,1); }
static int l_screen_init_home_left(lua_State *L){ return set_orien(L,2); }
static int l_screen_init_home_top(lua_State *L){ return set_orien(L,3); }
static int l_screen_keep(lua_State *L){
    gKeep = 0;
    if(!ensure_frame()){ lua_pushnil(L); lua_pushstring(L,"screen.keep: chụp màn hình chưa khả dụng (cần quyền)"); return 2; }
    gKeep = 1; return ok_true(L);
}
static int l_screen_unkeep(lua_State *L){ gKeep = 0; free_frame(); return ok_true(L); }
static int l_screen_is_keeped(lua_State *L){ lua_pushboolean(L, gKeep); return 1; }
/* rotate_xy(x, y, o): toạ độ dọc (hướng 0) -> toạ độ trong hệ hướng o. */
static int l_screen_rotate_xy(lua_State *L){
    double x = luaL_checknumber(L,1), y = luaL_checknumber(L,2);
    lua_Integer o = luaL_optinteger(L,3,gOrien);
    if(o < 0 || o > 3) return luaL_error(L, "screen.rotate_xy: hướng phải là 0..3");
    double w=0, h=0;
    if(moc_host_screen_size(&w,&h) || w<=0 || h<=0) return luaL_error(L,"screen.rotate_xy: chưa đọc được kích thước màn hình");
    double lx, ly; phys_to_orien((int)o, w, h, x, y, &lx, &ly);
    lua_pushnumber(L,lx); lua_pushnumber(L,ly); return 2;
}

/* ---------- screen ---------- */
/* Kích thước theo hệ toạ độ LOGIC hiện tại (screen.init 1/2 = ngang -> đổi rộng/cao), khớp khung
   screen.image()/get_color. device.screen_size giữ kích thước vật lý. (Gốc: CHƯA XÁC MINH khi xoay.) */
static int logical_size(double *w, double *h){
    if(moc_host_screen_size(w,h)) return 1;
    if(gOrien == 1 || gOrien == 2){ double t = *w; *w = *h; *h = t; }
    return 0;
}
static int l_screen_size(lua_State *L){
    double w=0,h=0; if(logical_size(&w,&h)) return luaL_error(L,"screen.size: chưa sẵn sàng");
    lua_pushinteger(L,(lua_Integer)w); lua_pushinteger(L,(lua_Integer)h); return 2;
}
static int l_screen_scale_factor(lua_State *L){   /* hệ số điểm ảnh (= device.screen_scale) */
    double v=0; if(moc_host_device_num("screen_scale",&v)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L,v); return 1;
}
static int l_screen_logical(lua_State *L){        /* kích thước logic (points) w,h */
    double w=0,h=0; if(moc_host_device_num("logical_w",&w) || moc_host_device_num("logical_h",&h)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L,w); lua_pushnumber(L,h); return 2;
}
static int l_screen_snapshot(lua_State *L){
    free_frame();
    if(!ensure_frame()) return luaL_error(L,"screen.snapshot: chụp màn hình chưa khả dụng (cần quyền)");
    lua_pushinteger(L,gFW); lua_pushinteger(L,gFH); return 2;
}
static int l_screen_color(lua_State *L){
    int x=(int)luaL_checkinteger(L,1), y=(int)luaL_checkinteger(L,2);
    if(!ensure_frame()) return luaL_error(L,"screen.color: chụp màn hình chưa khả dụng (cần quyền)");
    if(x<0||y<0||x>=gFW||y>=gFH) return luaL_error(L,"screen.color: toạ độ ngoài màn hình");
    int r,g,b; px(gFrame,gFW,x,y,&r,&g,&b);
    lua_pushinteger(L,r); lua_pushinteger(L,g); lua_pushinteger(L,b); return 3;
}
/* get_color(x,y) -> số nguyên 0xRRGGBB (ghép dùng với namespace color). Toạ độ 0-based như screen.color. */
static int l_screen_get_color(lua_State *L){
    lua_Integer X=luaL_checkinteger(L,1), Y=luaL_checkinteger(L,2);   /* giữ 64-bit tới khi qua kiểm biên */
    if(!ensure_frame()) return luaL_error(L,"screen.get_color: chụp màn hình chưa khả dụng (cần quyền)");
    if(X<0||Y<0||X>=gFW||Y>=gFH) return luaL_error(L,"screen.get_color: toạ độ ngoài màn hình");
    int x=(int)X, y=(int)Y;
    int r,g,b; px(gFrame,gFW,x,y,&r,&g,&b);
    lua_pushinteger(L,(lua_Integer)((r<<16)|(g<<8)|b)); return 1;
}
static int l_screen_width(lua_State *L){
    double w=0,h=0; if(logical_size(&w,&h)) return luaL_error(L,"screen.width: chưa sẵn sàng");
    (void)h; lua_pushinteger(L,(lua_Integer)w); return 1;
}
static int l_screen_height(lua_State *L){
    double w=0,h=0; if(logical_size(&w,&h)) return luaL_error(L,"screen.height: chưa sẵn sàng");
    (void)w; lua_pushinteger(L,(lua_Integer)h); return 1;
}
/* Độ tương đồng gốc 0..100 (100 = khớp tuyệt đối) -> dung sai mỗi kênh 0..255. */
static int sim_to_tol(lua_Number sim){
    if(!(sim >= 0)) sim = 0;
    if(sim > 100) sim = 100;
    return (int)((100.0 - sim) * 255.0 / 100.0 + 0.5);
}
/* Điểm màu: {x, y, 0xRRGGBB [, 0xRRGGBB độ lệch]} (gốc) hoặc {x, y, r, g, b} (dạng cũ Moc).
   Ghi ra p[7] = x, y, R, G, B, tolR/G/B bổ sung (từ độ lệch gốc). */
typedef struct { int x, y, r, g, b, fr, fg, fb; } ColorPt;
static void read_pt(lua_State *L, int idx, ColorPt *p){
    lua_Integer v[5] = {0,0,0,0,0};
    int len = (int)luaL_len(L, idx);
    for(int k=0; k<5 && k<len; k++){ lua_geti(L, idx, k+1); v[k] = lua_tointeger(L,-1); lua_pop(L,1); }
    /* Chặn trước khi thu hẹp về int: toạ độ |v| <= 1e6 (phép trừ/cộng độ lệch không tràn), kênh 0..255. */
    if(v[0] < -1000000 || v[0] > 1000000 || v[1] < -1000000 || v[1] > 1000000)
        luaL_error(L, "screen: toạ độ điểm màu ngoài khoảng ±1000000");
    p->x = (int)v[0]; p->y = (int)v[1]; p->fr = p->fg = p->fb = 0;
    if(len >= 5){
        for(int k=2;k<5;k++) if(v[k] < 0 || v[k] > 255) luaL_error(L, "screen: kênh màu r,g,b phải trong 0..255");
        p->r = (int)v[2]; p->g = (int)v[3]; p->b = (int)v[4];
    }
    else {
        p->r = (int)((v[2]>>16)&255); p->g = (int)((v[2]>>8)&255); p->b = (int)(v[2]&255);
        if(len >= 4){ p->fr = (int)((v[3]>>16)&255); p->fg = (int)((v[3]>>8)&255); p->fb = (int)(v[3]&255); }
    }
}
static int pt_match(const ColorPt *p, int x, int y, int tol){
    if(x<0||y<0||x>=gFW||y>=gFH) return 0;
    int r,g,b; px(gFrame,gFW,x,y,&r,&g,&b);
    int dr=r-p->r, dg=g-p->g, db=b-p->b; if(dr<0)dr=-dr; if(dg<0)dg=-dg; if(db<0)db=-db;
    return dr <= (tol>p->fr?tol:p->fr) && dg <= (tol>p->fg?tol:p->fg) && db <= (tol>p->fb?tol:p->fb);
}
/* Đọc bảng điểm vào userdata (GC tự thu nếu lỗi giữa chừng). Trả số điểm. */
static int read_pts(lua_State *L, int idx, ColorPt **out){
    int n = (int)luaL_len(L, idx);
    if(n <= 0) return 0;
    if(n > 100000) luaL_error(L, "screen: bảng điểm quá lớn");
    ColorPt *pts = lua_newuserdatauv(L, sizeof(ColorPt) * (size_t)n, 0);
    for(int i=1; i<=n; i++){
        lua_geti(L, idx, i);
        if(!lua_istable(L,-1)) luaL_error(L, "screen: điểm thứ %d phải là bảng {x, y, màu}", i);
        read_pt(L, lua_gettop(L), &pts[i-1]);
        lua_pop(L,1);
    }
    *out = pts; return n;
}
/* Gốc: x, y = screen.find_color({{x,y,màu[,lệch]},...}, độ_tương_đồng[, trái, trên, phải, dưới])
        x, y = screen.find_color(màu, độ_tương_đồng[, trái, trên, phải, dưới])  — không thấy: -1, -1.
   Điểm đầu là gốc; các điểm sau tính theo độ lệch so với điểm đầu.
   Đa kết quả (snippet gốc "results = screen.find_color(poscolors, 90[, rect])"):
        results = screen.find_color({find_all = true, max_results = 1000, {x,y,màu}, ...}, 90[, trái, trên, phải, dưới])
        -> bảng {{x, y}, ...} (rỗng nếu không thấy), tối đa max_results (mặc định 100, trần 100000).
        Dạng phần tử {x, y} và mặc định max_results: CHƯA XÁC MINH trên máy gốc.
   Dạng cũ Moc: screen.find_color(r, g, b[, tol]) -> x, y | nil. */
static int l_screen_find_color(lua_State *L){
    int nargs = lua_gettop(L);
    if(lua_isnumber(L,1) && (nargs == 3 || nargs == 4)){
        int R=(int)luaL_checkinteger(L,1), G=(int)luaL_checkinteger(L,2), B=(int)luaL_checkinteger(L,3);
        int tol=(int)luaL_optinteger(L,4,0);
        if(!ensure_frame()) return luaL_error(L,"screen.find_color: chụp màn hình chưa khả dụng (cần quyền)");
        unsigned long scan=0;
        for(int y=0;y<gFH;y++) for(int x=0;x<gFW;x++){
            if(((scan++)&0x3FFFF)==0 && moc_host_should_stop()) return stop_error(L);
            int r,g,b; px(gFrame,gFW,x,y,&r,&g,&b);
            if(within(r,g,b,R,G,B,tol)){ lua_pushinteger(L,x); lua_pushinteger(L,y); return 2; }
        }
        lua_pushnil(L); return 1;
    }
    lua_settop(L, 6);                                /* chỗ cho tham số tùy chọn trước userdata điểm */
    ColorPt one, *pts = &one; int n = 1;
    int find_all = 0; lua_Integer maxres = 100;
    if(lua_istable(L,1)){
        lua_getfield(L,1,"find_all"); find_all = lua_toboolean(L,-1); lua_pop(L,1);
        if(find_all){
            lua_getfield(L,1,"max_results");
            if(!lua_isnil(L,-1)){
                int isint = 0; maxres = lua_tointegerx(L,-1,&isint);
                if(!isint || maxres < 1 || maxres > 100000) return luaL_error(L,"screen.find_color: max_results phải là số nguyên 1..100000");
            }
            lua_pop(L,1);
        }
        n = read_pts(L, 1, &pts);
    }
    else {
        lua_Integer c = luaL_checkinteger(L,1);
        one.x = one.y = 0; one.fr = one.fg = one.fb = 0;
        one.r = (int)((c>>16)&255); one.g = (int)((c>>8)&255); one.b = (int)(c&255);
    }
    int tol = sim_to_tol(luaL_optnumber(L,2,100));
    if(!ensure_frame()) return luaL_error(L,"screen.find_color: chụp màn hình chưa khả dụng (cần quyền)");
    lua_Integer l = luaL_optinteger(L,3,0), t = luaL_optinteger(L,4,0);
    lua_Integer r = luaL_optinteger(L,5,gFW-1), b = luaL_optinteger(L,6,gFH-1);
    if(find_all) lua_createtable(L, 0, 0);          /* bảng kết quả (đỉnh stack) */
    if(n <= 0){ if(find_all) return 1; lua_pushinteger(L,-1); lua_pushinteger(L,-1); return 2; }
    if(l < 0) l = 0;
    if(t < 0) t = 0;
    if(r > gFW-1) r = gFW-1;
    if(b > gFH-1) b = gFH-1;
    int ax = pts[0].x, ay = pts[0].y;
    unsigned long scan = 0;   /* đếm theo SỐ PHÉP SO ĐIỂM (không theo ô) để kiểm dừng đều đặn với mẫu lớn */
    for(lua_Integer y=t; y<=b; y++) for(lua_Integer x=l; x<=r; x++){
        int ok = 1;
        for(int i=0; i<n && ok; i++){
            if(((scan++)&0x3FFFF)==0 && moc_host_should_stop()) return stop_error(L);
            ok = pt_match(&pts[i], (int)x + (pts[i].x - ax), (int)y + (pts[i].y - ay), tol);
        }
        if(ok && find_all){
            lua_Integer k = (lua_Integer)lua_rawlen(L,-1) + 1;
            lua_createtable(L, 2, 0);
            lua_pushinteger(L,x); lua_rawseti(L,-2,1); lua_pushinteger(L,y); lua_rawseti(L,-2,2);
            lua_rawseti(L,-2,k);
            if(k >= maxres) return 1;
            continue;
        }
        if(ok){ lua_pushinteger(L,x); lua_pushinteger(L,y); return 2; }
    }
    if(find_all) return 1;
    lua_pushinteger(L,-1); lua_pushinteger(L,-1); return 2;
}
/* Gốc: screen.is_colors({{x,y,màu[,lệch]},...}, độ_tương_đồng=100) -> boolean.
   Dạng cũ Moc: screen.is_colors({{x,y,r,g,b},...}, tol=0). Nhận dạng theo độ dài điểm đầu. */
static int l_screen_is_colors(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE);
    lua_settop(L, 2);
    ColorPt *pts = NULL;
    int n = read_pts(L, 1, &pts);
    int legacy = 0;
    if(n > 0){ lua_geti(L,1,1); legacy = (int)luaL_len(L,-1) >= 5; lua_pop(L,1); }
    int tol = legacy ? (int)luaL_optinteger(L,2,0) : sim_to_tol(luaL_optnumber(L,2,100));
    if(!ensure_frame()) return luaL_error(L,"screen.is_colors: chụp màn hình chưa khả dụng (cần quyền)");
    for(int i=0;i<n;i++) if(!pt_match(&pts[i], pts[i].x, pts[i].y, tol)){ lua_pushboolean(L,0); return 1; }
    lua_pushboolean(L,1); return 1;
}
/* screen.find_image(ảnh|đường dẫn [, độ tương tự 0..100 [, left, top, right, bottom]]) -> x, y | -1, -1 (gốc).
   arg1: object ảnh (image.*) hoặc đường dẫn tệp. arg2 <= 100: độ tương tự % (mặc định 100 = khớp tuyệt đối),
   đổi sang dung sai mỗi kênh như find_color; arg2 > 100: dung sai kênh 0..255 kiểu XtouchPR cũ.
   Điểm ảnh mẫu alpha = 0 được bỏ qua. Vùng tìm gồm cả biên (toạ độ logic theo screen.init). */
static int l_screen_find_image(lua_State *L){
    Img *obj = NULL; const char *path = NULL;
    if(lua_type(L,1) == LUA_TUSERDATA){
        obj = check_img(L,1);
        if(!obj->rgba || obj->w <= 0 || obj->h <= 0) return luaL_argerror(L,1,"ảnh mẫu rỗng hoặc đã giải phóng");
    } else path = luaL_checkstring(L,1);
    lua_Number a2 = luaL_optnumber(L,2,100);
    int tol = a2 > 100 ? (a2 > 255 ? 255 : (int)a2) : sim_to_tol(a2);
    /* Đọc/kiểm MỌI tham số TRƯỚC khi giải mã ảnh (lỗi tham số không làm rò bộ đệm đã decode). */
    lua_Integer l = luaL_optinteger(L,3,0), t = luaL_optinteger(L,4,0);
    int has_r = !lua_isnoneornil(L,5), has_b = !lua_isnoneornil(L,6);
    lua_Integer r = has_r ? luaL_checkinteger(L,5) : 0, b = has_b ? luaL_checkinteger(L,6) : 0;
    int pw=0,ph=0; unsigned char *pat=NULL; int owned = 0;
    if(obj){ pw = obj->w; ph = obj->h; pat = obj->rgba; }
    else {
        /* Chặn ảnh mẫu theo MIN(trần 1 ảnh, ngân sách native còn lại); thu gom ảnh đã bỏ nếu còn lại thiếu. */
        size_t pat_rem = IMG_RUN_BUDGET > g_img_native_bytes ? IMG_RUN_BUDGET - g_img_native_bytes : 0;
        if(pat_rem < IMG_MAX_BYTES){
            lua_gc(L, LUA_GCCOLLECT, 0);
            pat_rem = IMG_RUN_BUDGET > g_img_native_bytes ? IMG_RUN_BUDGET - g_img_native_bytes : 0;
        }
        size_t pat_lim = pat_rem < IMG_MAX_BYTES ? pat_rem : IMG_MAX_BYTES;
        if(pat_lim == 0) pat_lim = 1;   /* >0 để host không coi là "không giới hạn" */
        if(moc_host_decode(path,pat_lim,&pw,&ph,&pat)||!pat||pw<=0||ph<=0){ if(pat)free(pat); return luaL_error(L,"screen.find_image: không đọc được ảnh mẫu (hoặc vượt giới hạn)"); }
        owned = 1;
    }
    if(!ensure_frame()){ if(owned) free(pat); return luaL_error(L,"screen.find_image: chụp màn hình chưa khả dụng (cần quyền)"); }
    if(!has_r || r > gFW-1) r = gFW-1;
    if(!has_b || b > gFH-1) b = gFH-1;
    if(l < 0) l = 0;
    if(t < 0) t = 0;
    int foundX=-1, foundY=-1; unsigned long scan=0;
    /* Vùng rỗng / mẫu lớn hơn vùng -> không thấy. Biên tìm tính bằng PHÉP TRỪ (không tràn với l,t cực lớn). */
    if(l > r || t > b || (lua_Integer)pw > r - l + 1 || (lua_Integer)ph > b - t + 1){
        if(owned) free(pat);
        lua_pushinteger(L,-1); lua_pushinteger(L,-1); return 2;
    }
    lua_Integer maxX = r - (pw - 1), maxY = b - (ph - 1);
    for(lua_Integer oy=t; oy<=maxY && foundX<0; oy++){
        for(lua_Integer ox=l; ox<=maxX; ox++){
            int ok=1;
            for(int yy=0; yy<ph && ok; yy++) for(int xx=0; xx<pw; xx++){
                if(((scan++)&0x3FFFF)==0 && moc_host_should_stop()){ if(owned) free(pat); return stop_error(L); }
                const unsigned char *pp=pat+((size_t)yy*pw+xx)*4;
                if(pp[3]==0) continue;                 /* điểm trong suốt: bỏ qua */
                int cr,cg,cb; px(gFrame,gFW,(int)ox+xx,(int)oy+yy,&cr,&cg,&cb);
                if(!within(cr,cg,cb,pp[0],pp[1],pp[2],tol)){ ok=0; break; }
            }
            if(ok){ foundX=(int)ox; foundY=(int)oy; break; }
        }
    }
    if(owned) free(pat);
    lua_pushinteger(L,foundX); lua_pushinteger(L,foundY); return 2;
}
/* screen.ocr_text(left, top, right, bottom) | ({left, top, right, bottom}) | () -> chuỗi.
   Snippet gốc: `text = screen.ocr_text(rect)` (rect = 4 số từ công cụ chọn vùng). Vùng gồm cả biên, toạ độ logic. */
static int l_screen_ocr_text(lua_State *L){
    lua_Integer v[4] = {0,0,-1,-1}; int have = 0;
    if(lua_istable(L,1)){
        for(int k=0;k<4;k++){ lua_geti(L,1,k+1); v[k] = luaL_checkinteger(L,-1); lua_pop(L,1); }
        have = 1;
    } else if(!lua_isnoneornil(L,1)){
        for(int k=0;k<4;k++) v[k] = luaL_checkinteger(L,k+1);
        have = 1;
    }
    if(!ensure_frame()) return luaL_error(L,"screen.ocr_text: chụp màn hình chưa khả dụng (cần quyền)");
    if(!have){ v[2] = gFW-1; v[3] = gFH-1; }
    if(v[0] < 0) v[0] = 0;
    if(v[1] < 0) v[1] = 0;
    if(v[2] > gFW-1) v[2] = gFW-1;
    if(v[3] > gFH-1) v[3] = gFH-1;
    if(v[2] < v[0] || v[3] < v[1]){ lua_pushnil(L); lua_pushstring(L,"screen.ocr_text: vùng rỗng"); return 2; }
    int cw = (int)(v[2]-v[0]+1), ch = (int)(v[3]-v[1]+1);
    unsigned char *buf = (unsigned char*)malloc((size_t)cw*(size_t)ch*4u);
    if(!buf) return luaL_error(L,"screen.ocr_text: hết bộ nhớ");
    for(int y=0;y<ch;y++) memcpy(buf+(size_t)y*cw*4, gFrame+(((size_t)(v[1]+y)*gFW)+(size_t)v[0])*4, (size_t)cw*4);
    char out[16384]; out[0]=0;
    int rc = moc_host_ocr(buf,cw,ch,out,sizeof out);
    free(buf);
    if(rc){ lua_pushnil(L); lua_pushstring(L,"screen.ocr_text: nhận dạng thất bại (cần quyền chụp / Vision)"); return 2; }
    lua_pushstring(L,out); return 1;
}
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
static void pause_point(lua_State *L){
    if(!moc_host_should_pause || gClosing) return;
    while(moc_host_should_pause()){
        if(moc_host_should_stop()) stop_error(L);
        moc_usleep(20000);
    }
}

/* ---------- sys ---------- */
static int l_sys_msleep(lua_State *L){
    long ms=(long)luaL_checkinteger(L,1), step;
    while(ms>0){
        if(moc_host_should_stop()) return stop_error(L);
        pause_point(L);
        step = ms>20 ? 20 : ms; moc_usleep(step*1000); ms -= step;
    }
    return 0;
}
static int l_sys_log(lua_State *L){ moc_host_log(luaL_checkstring(L,1)); return 0; }
extern void moc_host_toast_orien(const char *msg, int orien) __attribute__((weak));
/* sys.toast(text [, orien]) — orien gốc: 0 home dưới · 1 phải · 2 trái · 3 trên. */
static int l_sys_toast(lua_State *L){
    const char *msg = luaL_checkstring(L,1);
    int orien = 0;
    if(lua_istable(L,2)){ lua_getfield(L,2,"orien"); orien = (int)luaL_optinteger(L,-1,0); lua_pop(L,1); }
    else orien = (int)luaL_optinteger(L,2,0);
    if(orien<0 || orien>3) orien = 0;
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
#define PROC_MAX_VAL  (1024u*1024u)
#define PROC_MAX_Q    10000
#define PROC_MAX_BYTES (64u*1024u*1024u)   /* ngân sách TỔNG — RAM ngoài ngân sách Lua */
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
static const char *proc_key(lua_State *L){
    size_t n; const char *k = luaL_checklstring(L,1,&n);
    if(n==0 || n>PROC_MAX_KEY || memchr(k,0,n)) luaL_argerror(L,1,"khoá 1..256 byte, không chứa NUL");
    return k;
}
static const char *proc_val(lua_State *L, int idx, size_t *n){
    const char *v = luaL_optlstring(L,idx,"",n);
    if(*n > PROC_MAX_VAL) luaL_argerror(L,idx,"giá trị vượt 1 MiB");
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
typedef struct { void *p; } OwnBox;
static int ownbox_gc(lua_State *L){ OwnBox *b = (OwnBox*)luaL_testudata(L,1,OWNBOX_MT); if(b && b->p){ free(b->p); b->p = NULL; } return 0; }
static OwnBox *ownbox_new(lua_State *L){
    /* Lua 5.4 không đăng ký finalizer mới khi đang đóng state -> không bảo đảm free: từ chối TRƯỚC khi nhận bộ đệm (R5-03). */
    if(engine_closing(L)) luaL_error(L, "kết quả native không khả dụng khi script đang kết thúc");
    OwnBox *b = (OwnBox*)lua_newuserdatauv(L, sizeof *b, 0); b->p = NULL;
    if(luaL_newmetatable(L, OWNBOX_MT)){ lua_pushcfunction(L, ownbox_gc); lua_setfield(L,-2,"__gc"); }
    lua_setmetatable(L,-2);
    return b;
}
/* đẩy chuỗi từ bộ đệm do ob sở hữu rồi giải phóng; kết quả nằm trên đỉnh stack */
static void ownbox_push(lua_State *L, OwnBox *ob, size_t n){
    lua_pushlstring(L, (const char*)ob->p, n);
    free(ob->p); ob->p = NULL;
}
/* Host đặt một mục vào từ điển tiến trình (vd. "spawn_args" của POST /spawn — tài liệu gốc: script đọc bằng proc_get/proc_take).
   0 = OK; khác 0 = khoá/giá trị không hợp lệ hoặc vượt ngân sách. An toàn khi gọi từ luồng bất kỳ. */
int moc_proc_set(const char *key, const char *value){ return moc_proc_exchange(key, value, NULL, NULL); }
/* Đặt giá trị (n byte bất kỳ) và lấy giá trị cũ trong cùng một lần giữ khoá. 0 = OK; *why (tuỳ chọn) = lý do khi lỗi, kho không đổi. *oldv: NULL khi chưa có giá trị, nơi gọi free(). */
static int proc_store(const char *key, const char *value, size_t n, char **oldv, size_t *oldn, const char **why){
    const char *bad = "hết bộ nhớ"; char *old = NULL, *nv = dupmem(value, n);
    if(oldn) *oldn = 0;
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
static int pq_push_lua(lua_State *L, int front){
    const char *k = proc_key(L); size_t n; const char *v = luaL_optlstring(L,2,"",&n);
    lua_Integer max = luaL_optinteger(L,3,PROC_MAX_Q);                         /* tham số thứ ba max_size: thấy ở module-proc-operations.lua của gốc */
    if(max < 1) luaL_argerror(L,3,"max_size phải ≥ 1");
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
    const char *k = proc_key(L);
    PROC_LOCK();
    ProcEnt *e = proc_find(k,0); size_t n = e ? e->qn : 0;
    PROC_UNLOCK();
    lua_pushinteger(L,(lua_Integer)n); return 1;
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
    if(over && h && !moc_host_should_stop() && !g_ctl_req) lua_sethook(L, h, mask, count);
    if(rc && (moc_host_should_stop())) return lua_error(L);     /* Dừng: không biến thành kết quả */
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

/* string.aes128_encrypt/decrypt(dữ liệu, khoá) — AES-128 ECB + PKCS7, khoá = 16 byte đầu (thiếu thì đệm 0).
   CHẾ ĐỘ/ĐỆM KHOÁ CHƯA XÁC MINH với bản gốc. Host CommonCrypto (iOS); nơi khác -> nil, lý do. */
extern int moc_host_aes128_ecb(int encrypt, const unsigned char *key16, const unsigned char *in, size_t n,
                               unsigned char *out, size_t cap, size_t *written) __attribute__((weak));
static int aes128_str(lua_State *L, int enc){
    size_t n, kn; const char *d = luaL_checklstring(L,1,&n); const char *k = luaL_checklstring(L,2,&kn);
    if(n > 64u*1024u*1024u) return luaL_argerror(L,1,"dữ liệu vượt 64 MiB");
    if(!moc_host_aes128_ecb){ lua_pushnil(L); lua_pushstring(L,"string.aes128: chỉ có trên iOS (CommonCrypto)"); return 2; }
    unsigned char key[16] = {0}; memcpy(key, k, kn < 16 ? kn : 16);
    OwnBox *ob = ownbox_new(L);
    size_t cap = n + 32; unsigned char *out = (unsigned char*)malloc(cap);
    if(!out) return luaL_error(L,"string.aes128: hết bộ nhớ");
    ob->p = out;
    size_t w = 0;
    if(moc_host_aes128_ecb(enc, key, (const unsigned char*)d, n, out, cap, &w) || w > cap){
        free(out); ob->p = NULL; lua_pushnil(L); lua_pushstring(L, enc ? "string.aes128_encrypt: thất bại" : "string.aes128_decrypt: sai khoá hoặc dữ liệu"); return 2; }
    ownbox_push(L, ob, w); return 1;
}
static int l_str_aes128_encrypt(lua_State *L){ return aes128_str(L,1); }
static int l_str_aes128_decrypt(lua_State *L){ return aes128_str(L,0); }
/* string.from_gbk(chuỗi GBK/GB18030) -> UTF-8. Host CoreFoundation (iOS); nơi khác -> nil, lý do. */
extern int moc_host_from_gbk(const unsigned char *in, size_t n, char **out, size_t *outn) __attribute__((weak));
static int l_str_from_gbk(lua_State *L){
    size_t n; const char *d = luaL_checklstring(L,1,&n);
    if(n > 64u*1024u*1024u) return luaL_argerror(L,1,"dữ liệu vượt 64 MiB");
    if(!moc_host_from_gbk){ lua_pushnil(L); lua_pushstring(L,"string.from_gbk: chỉ có trên iOS (CoreFoundation GB18030)"); return 2; }
    OwnBox *ob = ownbox_new(L);
    char *o = NULL; size_t on = 0;
    if(moc_host_from_gbk((const unsigned char*)d, n, &o, &on) || !o){ free(o); lua_pushnil(L); lua_pushstring(L,"string.from_gbk: không phải GBK hợp lệ"); return 2; }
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
    if(moc_host_should_stop()) stop_error(L);
    if(g_ctl_req){ ctl_escalate(L); ctl_raise(L); }
}
/* xpcall (R14-03): handler người dùng được bọc — khi đang hủy, trả NGUYÊN đối tượng lỗi, KHÔNG gọi handler người
   dùng (không đệ quy handler → hook → lỗi → handler). Hook bỏ qua lời gọi chính ctl_msgh (xem hook). Không hủy:
   gọi handler người dùng như xpcall gốc (lỗi trong handler -> Lua gọi lại ctl_msgh, khi đó trả nguyên). */
static int ctl_msgh(lua_State *L){
    if(g_ctl_req || moc_host_should_stop()) return 1;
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
    int stop = moc_host_should_stop();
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
/* os.restart([đường dẫn]) — không tham số: chạy lại chính script. Có đường dẫn (tệp .lua hoặc gói .xpp): kết thúc script này rồi host chạy
   mục đó. Dạng có tham số + trả `nil/false, lỗi` khi không bắt đầu được: thấy trong open-http-router.lua của gốc
   (`local ok, err = os.restart(path)`); không có trang tài liệu -> chi tiết khác là UNVERIFIED. */
extern int moc_host_program_check(const char *path, char *err, size_t cap) __attribute__((weak));   /* 0 = chạy được */
static char g_restart_target[PATH_MAX];            /* chỉ luồng engine đọc/ghi; host lấy ngay sau khi moc_auto_run* trả về (cùng luồng) */
int moc_auto_restart_target(char *out, size_t cap){
    if(!g_restart_target[0]) return 1;
    int n = snprintf(out, cap, "%s", g_restart_target);
    g_restart_target[0] = 0;
    return n < 0 || (size_t)n >= cap;
}
static int l_os_restart(lua_State *L){
    if(g_ctl_req || lua_isnoneornil(L,1)) return ctl_request(L, 2);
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
    if(why){ lua_pushboolean(L,0); lua_pushfstring(L,"os.restart: %s: %s", why, path); return 2; }
    snprintf(g_restart_target, sizeof g_restart_target, "%s", full);
    return ctl_request(L, 2);
}
static int l_os_exit(lua_State *L){ return ctl_request(L, 1); }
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
    unsigned long long range = (unsigned long long)(b - a) + 1ULL;
    lua_pushinteger(L, a + (lua_Integer)(rng_next() % range)); return 1;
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
    if(!realpath(p,resolved)){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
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
    CBuf b; cbuf_init(&b); size_t i=0;
    while(i+3<=n){ unsigned v=(s[i]<<16)|(s[i+1]<<8)|s[i+2];
        cbuf_putc(&b,B64E[(v>>18)&63]); cbuf_putc(&b,B64E[(v>>12)&63]); cbuf_putc(&b,B64E[(v>>6)&63]); cbuf_putc(&b,B64E[v&63]); i+=3; }
    if(n-i==1){ unsigned v=s[i]<<16; cbuf_putc(&b,B64E[(v>>18)&63]); cbuf_putc(&b,B64E[(v>>12)&63]); cbuf_putc(&b,'='); cbuf_putc(&b,'='); }
    else if(n-i==2){ unsigned v=(s[i]<<16)|(s[i+1]<<8); cbuf_putc(&b,B64E[(v>>18)&63]); cbuf_putc(&b,B64E[(v>>12)&63]); cbuf_putc(&b,B64E[(v>>6)&63]); cbuf_putc(&b,'='); }
    if(b.oom){ cbuf_free(&b); return luaL_error(L,"utils.base64_encode: hết bộ nhớ/quá lớn"); }
    return cbuf_push(L, &b);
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

/* ---------- json ---------- */
#define MOC_JSON_MAXDEPTH 200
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
/* mảng nếu mọi khoá là số nguyên 1..n liên tục (không lỗ hổng) */
static int json_is_array(lua_State *L, int idx, lua_Integer *outlen){
    lua_Integer n=0, count=0;
    lua_pushnil(L);
    while(lua_next(L,idx)){
        count++;
        if(lua_type(L,-2)==LUA_TNUMBER && lua_isinteger(L,-2)){
            lua_Integer k=lua_tointeger(L,-2);
            if(k<1){ lua_pop(L,2); return 0; }
            if(k>n) n=k;
        } else { lua_pop(L,2); return 0; }
        lua_pop(L,1);
    }
    if(count!=n) return 0;
    *outlen=n; return 1;
}
/* pretty>0: xuống dòng + thụt (pretty khoảng trắng mỗi cấp). pretty==0: nén. */
static void json_indent(CBuf *b, int pretty, int depth){
    if(pretty<=0) return;
    cbuf_putc(b,'\n');
    int spaces = depth*pretty;
    for(int i=0;i<spaces;i++) cbuf_putc(b,' ');
}
#define JSON_NULL_KEY "moc.json.null"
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
static int json_enc(lua_State *L, int idx, CBuf *b, int depth, int pretty){
    if(b->oom || depth > MOC_JSON_MAXDEPTH || !lua_checkstack(L,6)) return 0;
    idx = lua_absindex(L,idx);
    if(lua_type(L,idx)==LUA_TTABLE){   /* sentinel: json.null/EMPTY_ARRAY/EMPTY_OBJECT */
        if(json_is_sentinel(L,idx,JSON_NULL_KEY)){ cbuf_puts(b,"null"); return 1; }
        if(json_is_sentinel(L,idx,JSON_EMPTY_ARR_KEY)){ cbuf_puts(b,"[]"); return 1; }
        if(json_is_sentinel(L,idx,JSON_EMPTY_OBJ_KEY)){ cbuf_puts(b,"{}"); return 1; }
    }
    switch(lua_type(L,idx)){
        case LUA_TNIL: cbuf_puts(b,"null"); return 1;
        case LUA_TBOOLEAN: cbuf_puts(b, lua_toboolean(L,idx)?"true":"false"); return 1;
        case LUA_TNUMBER: {
            char t[48];
            if(lua_isinteger(L,idx)) snprintf(t,sizeof t,"%lld",(long long)lua_tointeger(L,idx));
            else { double d=lua_tonumber(L,idx); if(d!=d || d>1.7976931348623157e308 || d< -1.7976931348623157e308) return 0; snprintf(t,sizeof t,"%.17g",d); }
            cbuf_puts(b,t); return 1;
        }
        case LUA_TSTRING: { size_t n; const char *s=lua_tolstring(L,idx,&n); if(!json_utf8(s,n)) return 0; json_quote(b,s,n); return 1; }
        case LUA_TTABLE: {
            if(!lua_checkstack(L,4)) return 0;
            lua_Integer alen=0;
            int force_arr = json_has_mt(L,idx,JSON_ARRAY_MT_KEY);   /* json.array_mt ép coi là mảng */
            if(force_arr) alen = (lua_Integer)lua_rawlen(L,idx);
            if(force_arr || (!json_has_mt(L,idx,"moc.json.object") && json_is_array(L,idx,&alen))){
                cbuf_putc(b,'[');
                for(lua_Integer i=1;i<=alen;i++){
                    if(i>1) cbuf_putc(b,',');
                    json_indent(b,pretty,depth+1);
                    lua_rawgeti(L,idx,i);
                    if(!json_enc(L,-1,b,depth+1,pretty)){ lua_pop(L,1); return 0; }
                    lua_pop(L,1);
                }
                if(alen>0) json_indent(b,pretty,depth);
                cbuf_putc(b,']');
            } else {
                cbuf_putc(b,'{'); int first=1;
                lua_pushnil(L);
                while(lua_next(L,idx)){
                    int kt=lua_type(L,-2);
                    if(kt!=LUA_TSTRING && kt!=LUA_TNUMBER){ lua_pop(L,2); return 0; }
                    if(!first) cbuf_putc(b,',');
                    json_indent(b,pretty,depth+1);
                    first=0;
                    if(kt==LUA_TSTRING){ size_t kn; const char *ks=lua_tolstring(L,-2,&kn); if(!json_utf8(ks,kn)){ lua_pop(L,2); return 0; } json_quote(b,ks,kn); }
                    else { lua_pushvalue(L,-2); size_t kn; const char *ks=lua_tolstring(L,-1,&kn); json_quote(b,ks,kn); lua_pop(L,1); } /* copy khoá số rồi mới tolstring (tránh hỏng khoá của lua_next) */
                    cbuf_putc(b,':'); if(pretty>0) cbuf_putc(b,' ');
                    if(!json_enc(L,-1,b,depth+1,pretty)){ lua_pop(L,2); return 0; }
                    lua_pop(L,1);
                }
                if(!first) json_indent(b,pretty,depth);
                cbuf_putc(b,'}');
            }
            return 1;
        }
        default: return 0; /* function/userdata/thread */
    }
}
/* Toàn bộ việc mã hoá chạy trong lời gọi có bảo vệ: hết bộ nhớ Lua giữa chừng không bỏ rơi bộ đệm. */
typedef struct { CBuf b; int pretty, ok; } JsonW;
static int json_enc_body(lua_State *L){
    JsonW *w = (JsonW*)lua_touserdata(L,1);
    if(!json_enc(L,2,&w->b,0,w->pretty) || w->b.oom) return 0;
    lua_pushlstring(L, w->b.data ? w->b.data : "", w->b.len);
    w->ok = 1; return 1;
}
static int l_json_encode(lua_State *L){
    luaL_checkany(L,1);
    int pretty=0;   /* arg 2: true -> 2 khoảng trắng; số -> số khoảng trắng (trần 8); mặc định nén */
    if(lua_isboolean(L,2)) pretty = lua_toboolean(L,2) ? 2 : 0;
    else if(lua_isnumber(L,2)){ lua_Integer p=lua_tointeger(L,2); if(p<0)p=0; if(p>8)p=8; pretty=(int)p; }
    JsonW w = { .pretty = pretty }; cbuf_init(&w.b);
    lua_pushcfunction(L, json_enc_body); lua_pushlightuserdata(L, &w); lua_pushvalue(L,1);
    int rc = lua_pcall(L,2,1,0);
    cbuf_free(&w.b);
    if(rc) return lua_error(L);
    if(!w.ok) return luaL_error(L,"json.encode: không mã hoá được (UTF-8/kiểu lạ/quá sâu/NaN/quá lớn)");
    return 1;
}
/* scratch: bộ đệm dùng chung cho mọi chuỗi của một lần đọc, giải phóng ở json_decode_text. top: số phần tử của mảng ngoài cùng, -1 = không phải mảng. */
typedef struct { const char *p, *end; int depth, preserve, ok; CBuf scratch; lua_Integer top; } JsonR;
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
    if(r->depth > MOC_JSON_MAXDEPTH || !lua_checkstack(L,6)) return 0;
    json_skip_ws(r);
    if(r->p>=r->end) return 0;
    char c=*r->p;
    if(c=='"') return json_parse_string(L,r);
    if(c=='{' || c=='['){
        if(!lua_checkstack(L,6)) return 0;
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
    if(c=='n'){ if(r->end-r->p>=4 && strncmp(r->p,"null",4)==0){ r->p+=4;
        if(r->preserve) lua_getfield(L,LUA_REGISTRYINDEX,JSON_NULL_KEY);
        else lua_pushnil(L);
        return 1; } return 0; }
    if(c!='-' && !(c>='0'&&c<='9')) return 0; /* chặn inf/nan/+/ký tự lạ */
    const char *start=r->p;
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
static int json_decode_text(lua_State *L, const char *s, size_t n, int preserve, lua_Integer *top){
    JsonR r = { .p = s, .end = s+n, .preserve = preserve, .top = -1 };
    cbuf_init(&r.scratch);
    if(json_utf8(s,n)){
        lua_pushcfunction(L, json_dec_body); lua_pushlightuserdata(L, &r);
        int rc = lua_pcall(L,1,1,0);
        cbuf_free(&r.scratch);
        if(rc) return lua_error(L);
        if(!r.ok) lua_pop(L,1);
    }
    if(!r.ok){ lua_pushnil(L); lua_pushstring(L,"json.decode: JSON không hợp lệ"); return 2; }
    json_skip_ws(&r);
    if(r.p != r.end){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"json.decode: dư ký tự sau JSON"); return 2; }
    if(top) *top = r.top;
    return 1;
}
static int l_json_decode(lua_State *L){
    size_t n; const char *s=luaL_checklstring(L,1,&n);
    return json_decode_text(L, s, n, lua_isboolean(L,2) && lua_toboolean(L,2), NULL);
}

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
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    uint32_t st[8]={0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19};
    sha_finish_be(s,n,sha256_block,st);
    unsigned char dig[32];
    for(int k=0;k<8;k++){ dig[k*4]=(st[k]>>24)&0xFF; dig[k*4+1]=(st[k]>>16)&0xFF; dig[k*4+2]=(st[k]>>8)&0xFF; dig[k*4+3]=st[k]&0xFF; }
    push_hex(L,dig,32); return 1;
}

/* ---------- utils.crc32 (IEEE 802.3 / zlib, C thuần — test theo vector chuẩn) ---------- */
static int l_utils_crc32(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    uint32_t crc=0xFFFFFFFFu;
    for(size_t i=0;i<n;i++){
        crc^=s[i];
        for(int k=0;k<8;k++) crc=(crc>>1)^(0xEDB88320u & (uint32_t)(-(int32_t)(crc&1)));
    }
    crc^=0xFFFFFFFFu;
    lua_pushinteger(L,(lua_Integer)crc); return 1;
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
static int l_file_read(lua_State *L){
    const char *path=luaL_checkstring(L,1);
    { const char *why = special_path(path); if(why){ lua_pushnil(L); lua_pushstring(L,why); return 2; } }
    FILE *f=moc_safe_fopen(path,"rb");
    if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    if(fseek(f,0,SEEK_END)!=0){ fclose(f); lua_pushnil(L); lua_pushstring(L,"seek thất bại"); return 2; }
    long sz=ftell(f);
    if(sz<0){ fclose(f); lua_pushnil(L); lua_pushstring(L,"tell thất bại"); return 2; }
    if(sz > (long)128*1024*1024){ fclose(f); lua_pushnil(L); lua_pushstring(L,"tệp quá lớn (>128MiB)"); return 2; }
    rewind(f);
    char *buf=malloc((size_t)sz ? (size_t)sz : 1);
    if(!buf){ fclose(f); lua_pushnil(L); lua_pushstring(L,"thiếu bộ nhớ"); return 2; }
    size_t rd=fread(buf,1,(size_t)sz,f);
    int ferr=ferror(f); fclose(f);
    if(ferr){ free(buf); lua_pushnil(L); lua_pushstring(L,"đọc thất bại"); return 2; }
    lua_pushlstring(L,buf,rd); free(buf); return 1;
}
static int file_put(lua_State *L, const char *mode){
    const char *path=luaL_checkstring(L,1); size_t n; const char *data=luaL_checklstring(L,2,&n);
    { const char *why = special_path(path); if(why){ lua_pushnil(L); lua_pushstring(L,why); return 2; } }
    FILE *f=moc_safe_fopen(path,mode); if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    size_t wr=fwrite(data,1,n,f); int ok=(wr==n); int cerr=fclose(f);
    if(!ok||cerr){ lua_pushnil(L); lua_pushstring(L,"ghi thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_file_write (lua_State *L){ return file_put(L,"wb"); }
static int l_file_append(lua_State *L){ return file_put(L,"ab"); }
/* gốc: 'file' | 'directory' | false (vẫn truthy khi tồn tại). */
static int l_file_exists(lua_State *L){ struct stat st;
    if(stat(luaL_checkstring(L,1),&st)!=0){ lua_pushboolean(L,0); return 1; }
    lua_pushstring(L, S_ISDIR(st.st_mode) ? "directory" : "file"); return 1; }
static int l_file_is_dir(lua_State *L){ struct stat st; const char *p=luaL_checkstring(L,1); lua_pushboolean(L, stat(p,&st)==0 && S_ISDIR(st.st_mode)); return 1; }
static int l_file_is_link(lua_State *L){ struct stat st; const char *p=luaL_checkstring(L,1); lua_pushboolean(L, lstat(p,&st)==0 && S_ISLNK(st.st_mode)); return 1; }
static int l_file_mode(lua_State *L){ struct stat st; const char *p=luaL_checkstring(L,1);
    if(stat(p,&st)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushinteger(L,(lua_Integer)(st.st_mode & 0777)); return 1; }   /* quyền octal 0..0777 */
static int l_file_mtime(lua_State *L){ struct stat st; const char *p=luaL_checkstring(L,1);
    if(stat(p,&st)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushinteger(L,(lua_Integer)st.st_mtime); return 1; }           /* giây Unix */
static int l_file_size (lua_State *L){ struct stat st; if(stat(luaL_checkstring(L,1),&st)!=0){ lua_pushnil(L); return 1; } lua_pushinteger(L,(lua_Integer)st.st_size); return 1; }
static int l_file_remove(lua_State *L){ const char *p=luaL_checkstring(L,1);
    if(remove(p)==0){ lua_pushboolean(L,1); return 1; } lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
/* touch: cập nhật mtime nếu tồn tại; nếu chưa có thì tạo tệp rỗng. Trả true/nil,err. */
static int l_file_touch(lua_State *L){ const char *p=luaL_checkstring(L,1);
#ifndef _WIN32
    if(utime(p,NULL)==0){ lua_pushboolean(L,1); return 1; }
    if(errno!=ENOENT){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
#endif
    { const char *why = special_path(p); if(why){ lua_pushnil(L); lua_pushstring(L,why); return 2; } }
    FILE *f=moc_safe_fopen(p,"ab"); if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    fclose(f); lua_pushboolean(L,1); return 1; }
static int mkdir_one(const char *p){
#ifdef _WIN32
    return _mkdir(p);
#else
    return mkdir(p,0777);
#endif
}
static int l_file_mkdir(lua_State *L){ /* tạo đệ quy mọi cấp */
    const char *path=luaL_checkstring(L,1); size_t n=strlen(path);
    if(n==0 || n>4096){ lua_pushnil(L); lua_pushstring(L,"đường dẫn không hợp lệ"); return 2; }
    char tmp[4097]; memcpy(tmp,path,n+1);
    for(size_t i=1;i<n;i++){ if(tmp[i]=='/'){ tmp[i]=0;
        if(mkdir_one(tmp)!=0 && errno!=EEXIST){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; } tmp[i]='/'; } }
    if(mkdir_one(tmp)!=0 && errno!=EEXIST){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_pushboolean(L,1); return 1;
}
#define FILE_LIST_MAX_DEPTH 32
#define FILE_LIST_MAX_ITEMS 200000
static int list_rec(lua_State *L, const char *dir, int depth, lua_Integer *n){
    if(depth > FILE_LIST_MAX_DEPTH) return 0;
    DIR *d = opendir(dir); if(!d) return 0;
    struct dirent *e; int rc = 0;
    while((e = readdir(d))){
        if(!strcmp(e->d_name,".") || !strcmp(e->d_name,"..")) continue;
        if(*n >= FILE_LIST_MAX_ITEMS){ rc = 1; break; }
        size_t need = strlen(dir) + strlen(e->d_name) + 2;
        char *p = malloc(need); if(!p){ rc = 1; break; }
        snprintf(p, need, "%s%s%s", dir, (dir[0] && dir[strlen(dir)-1]=='/') ? "" : "/", e->d_name);
        lua_pushstring(L, p); lua_seti(L, -2, ++*n);
        struct stat st;
        if(lstat(p,&st)==0 && S_ISDIR(st.st_mode)) rc = list_rec(L, p, depth+1, n);   /* lstat: không theo symlink */
        free(p);
        if(rc) break;
    }
    closedir(d); return rc;
}
static int l_file_list(lua_State *L){
    const char *path=luaL_checkstring(L,1);
    if(lua_toboolean(L,2)){
        struct stat st;
        if(stat(path,&st)!=0 || !S_ISDIR(st.st_mode)){ lua_pushnil(L); lua_pushstring(L,"file.list: không phải thư mục"); return 2; }
        lua_newtable(L); lua_Integer n = 0;
        if(list_rec(L, path, 0, &n)){ lua_pushnil(L); lua_pushstring(L,"file.list: vượt giới hạn mục/hết bộ nhớ"); return 2; }
        return 1;
    }
    DIR *d=opendir(path); if(!d){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    lua_newtable(L); lua_Integer i=0; struct dirent *e;
    while((e=readdir(d))){ if(strcmp(e->d_name,".")==0||strcmp(e->d_name,"..")==0) continue;
        lua_pushstring(L,e->d_name); lua_seti(L,-2,++i); }
    closedir(d); return 1;
}
/* file.find(pattern) → mảng đường dẫn khớp glob (POSIX glob). Luôn trả mảng (có thể rỗng);
   lỗi bộ nhớ glob → nil,err. Không bật GLOB_BRACE/TILDE để hành vi xác định, ổn định. */
static int l_file_find(lua_State *L){
    const char *pat = luaL_checkstring(L,1);
    glob_t g; memset(&g,0,sizeof g);
    int rc = glob(pat, 0, NULL, &g);
    if(rc!=0 && rc!=GLOB_NOMATCH){
        globfree(&g);
        lua_pushnil(L);
        lua_pushstring(L, rc==GLOB_NOSPACE ? "file.find: hết bộ nhớ" : "file.find: lỗi glob");
        return 2;
    }
    lua_newtable(L);
    if(rc==0){
        for(size_t i=0;i<g.gl_pathc;i++){ lua_pushstring(L, g.gl_pathv[i]); lua_seti(L,-2,(lua_Integer)i+1); }
    }
    globfree(&g);
    return 1;   /* mảng (rỗng nếu NOMATCH) */
}
/* copy an toàn: LUÔN materialize dst — ghi tệp tạm BASENAME NGẮN trong THƯ MỤC của dst
   (tránh ENAMETOOLONG, cùng filesystem để rename atomic) rồi rename vào chỗ. Giữ quyền theo
   nguồn (fchmod, lỗi -> huỷ & báo). Không cắt cụt dst hiện có khi lỗi. KHÔNG tự no-op với
   same-file (việc đó để l_file_copy xử lý — move cần copy luôn tạo ra dst thật). Trả 0 OK. */
static int copy_file_bytes(const char *src, const char *dst, const char **err){
    struct stat sst;
    if(stat(src,&sst)!=0){ *err=strerror(errno); return 1; }
    { const char *why = special_path(src); if(why){ *err=why; return 1; } }
    char dir[4000];
    const char *slash=strrchr(dst,'/');
    if(slash){ size_t dl=(size_t)(slash-dst); if(dl>=sizeof dir){ *err="đường dẫn quá dài"; return 1; }
        memcpy(dir,dst,dl); dir[dl]=0; }
    else { dir[0]='.'; dir[1]=0; }
    char tmp[4100]; int need=snprintf(tmp,sizeof tmp,"%s/.moctmpXXXXXX",dir);
    if(need<0 || need>=(int)sizeof tmp){ *err="đường dẫn quá dài"; return 1; }
    int fd=mkstemp(tmp);
    if(fd<0){ *err=strerror(errno); return 1; }
    if(fchmod(fd, sst.st_mode & 0777)!=0){ *err=strerror(errno); close(fd); remove(tmp); return 1; } /* giữ quyền nguồn */
    FILE *out=fdopen(fd,"wb");
    if(!out){ *err=strerror(errno); close(fd); remove(tmp); return 1; }
    FILE *in=moc_safe_fopen(src,"rb");
    if(!in){ *err=strerror(errno); fclose(out); remove(tmp); return 1; }
    char buf[65536]; size_t r; int bad=0;
    while((r=fread(buf,1,sizeof buf,in))>0){ if(fwrite(buf,1,r,out)!=r){ bad=1; break; } }
    if(!bad && ferror(in)) bad=1;
    fclose(in); int cerr=fclose(out);
    if(bad||cerr){ remove(tmp); *err="sao chép thất bại"; return 1; }
    if(rename(tmp,dst)!=0){ *err=strerror(errno); remove(tmp); return 1; }
    return 0;
}
/* Ghi len byte vào path ATOMIC (temp cùng thư mục + rename). Quyền 0644. Trả 0 nếu OK. */
static int write_file_atomic(const char *path, const void *data, size_t len, const char **err){
    char dir[4000];
    const char *slash=strrchr(path,'/');
    if(slash){ size_t dl=(size_t)(slash-path); if(dl>=sizeof dir){ *err="đường dẫn quá dài"; return 1; }
        memcpy(dir,path,dl); dir[dl]=0; }
    else { dir[0]='.'; dir[1]=0; }
    char tmp[4100]; int need=snprintf(tmp,sizeof tmp,"%s/.moctmpXXXXXX",dir);
    if(need<0 || need>=(int)sizeof tmp){ *err="đường dẫn quá dài"; return 1; }
    int fd=mkstemp(tmp);
    if(fd<0){ *err=strerror(errno); return 1; }
    if(fchmod(fd,0644)!=0){ *err=strerror(errno); close(fd); remove(tmp); return 1; }
    FILE *out=fdopen(fd,"wb");
    if(!out){ *err=strerror(errno); close(fd); remove(tmp); return 1; }
    int bad = (len && data) ? (fwrite(data,1,len,out)!=len) : 0;
    int cerr=fclose(out);
    if(bad||cerr){ remove(tmp); *err="ghi tệp thất bại"; return 1; }
    if(rename(tmp,path)!=0){ *err=strerror(errno); remove(tmp); return 1; }
    return 0;
}
static int l_file_copy(lua_State *L){
    const char *src=luaL_checkstring(L,1), *dst=luaL_checkstring(L,2); const char *err=NULL;
    /* same-file (kể cả hardlink/symlink alias): no-op, giữ nguyên inode & quyền. CHỈ cho copy. */
    struct stat ss,ds;
    if(stat(src,&ss)==0 && stat(dst,&ds)==0 && ss.st_dev==ds.st_dev && ss.st_ino==ds.st_ino){
        lua_pushboolean(L,1); return 1;
    }
    if(copy_file_bytes(src,dst,&err)){ lua_pushnil(L); lua_pushstring(L,err?err:"lỗi"); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_file_move(lua_State *L){
    const char *src=luaL_checkstring(L,1), *dst=luaL_checkstring(L,2);
    if(rename(src,dst)==0){ lua_pushboolean(L,1); return 1; }
    if(errno==EXDEV){ /* khác filesystem: sao chép rồi xoá nguồn */
        const char *err=NULL;
        if(copy_file_bytes(src,dst,&err)){ lua_pushnil(L); lua_pushstring(L,err?err:"lỗi"); return 2; }
        if(remove(src)!=0){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
        lua_pushboolean(L,1); return 1;
    }
    lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2;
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
    if(st.st_size > (off_t)128*1024*1024){ lua_pushnil(L); lua_pushstring(L,"tệp quá lớn (>128MiB)"); return 2; }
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

/* pasteboard.read(uti) → chuỗi byte thô hoặc nil; pasteboard.write(data, uti) → bool (tên gốc XXTouch) */
static int l_pb_read(lua_State *L){
    const char *uti = luaL_checkstring(L,1);
    unsigned char *out=NULL; size_t len=0;
    char **box=(char**)lua_newuserdatauv(L,sizeof(char*),0); *box=NULL;   /* hộp __gc như clip_get */
    lua_createtable(L,0,1); lua_pushcfunction(L,clip_box_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    if(moc_host_pb_get(uti,&out,&len) || !out){ lua_pushnil(L); return 1; }
    *box=(char*)out;                                   /* giao hộp giữ để __gc free nếu pushlstring OOM */
    lua_pushlstring(L,(const char*)out,len);
    free(out); *box=NULL;
    return 1;
}
static int l_pb_write(lua_State *L){
    size_t len; const char *data = luaL_checklstring(L,1,&len);   /* data trước, uti sau (khớp gốc) */
    const char *uti = luaL_checkstring(L,2);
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
    lua_newtable(L);
#ifndef _WIN32
    struct ifaddrs *ifa=NULL;
    if(getifaddrs(&ifa)!=0 || !ifa){ if(ifa) freeifaddrs(ifa); return 1; }   /* trả mảng rỗng nếu lỗi */
    lua_Integer idx=0;
    for(struct ifaddrs *p=ifa; p; p=p->ifa_next){
        if(!p->ifa_addr || p->ifa_addr->sa_family!=AF_INET) continue;
        char ip[INET_ADDRSTRLEN]={0};
        struct sockaddr_in *sin=(struct sockaddr_in*)p->ifa_addr;
        if(!inet_ntop(AF_INET,&sin->sin_addr,ip,sizeof ip)) continue;
        lua_newtable(L);                                 /* {name, ip} */
        lua_pushstring(L, p->ifa_name?p->ifa_name:""); lua_seti(L,-2,1);
        lua_pushstring(L, ip); lua_seti(L,-2,2);
        lua_seti(L,-2,++idx);
    }
    freeifaddrs(ifa);
#endif
    return 1;
}
/* device.is_vpn_on() -> boolean. API CHINH THUC (public): do giao dien mang qua getifaddrs
   (nhu device.ifaddrs). Tra true neu ton tai giao dien tunnel VPN co dia chi IPv4/IPv6 dang UP
   voi ten bat dau: utun / ipsec / ppp / tap / tun. Heuristic dua-giao-dien (khong entitlement,
   khong bypass). Ghi chu: iOS co the co utun he thong ke ca khi KHONG bat VPN nguoi dung
   (co the duong tinh gia); day la cach cong khai gan nhat, KHONG doc trang thai VPN rieng tu. */
static int l_device_is_vpn_on(lua_State *L){
    int on = 0;
#ifndef _WIN32
    struct ifaddrs *ifa=NULL;
    if(getifaddrs(&ifa)==0 && ifa){
        for(struct ifaddrs *p=ifa; p; p=p->ifa_next){
            if(!p->ifa_addr || !p->ifa_name) continue;
            int fam = p->ifa_addr->sa_family;
            if(fam!=AF_INET && fam!=AF_INET6) continue;       /* chỉ tính giao diện có địa chỉ IP */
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
static int l_device_set_brightness(lua_State *L){ double v=luaL_checknumber(L,1); if(v<0)v=0; if(v>1)v=1; return dev_action(L,"set_brightness",v); }
static int l_device_flash(lua_State *L){
    { int g = perm_gate(L,"camera","device.flash"); if(g) return g; }   /* đèn pin dùng thiết bị camera */
    return dev_action(L,"flash", lua_toboolean(L,1)?1.0:0.0);
}
static int l_device_vibrate(lua_State *L){ return dev_action(L,"vibrate", luaL_optnumber(L,1,0)); }
/* device.reset_idle() (gốc, không tham số) = đặt lại bộ đếm tự khóa (arg -1).
   Mở rộng: device.reset_idle(true|false) = bật/tắt giữ màn hình sáng. */
static int l_device_reset_idle(lua_State *L){
    double a = lua_isnoneornil(L,1) ? -1.0 : (lua_toboolean(L,1)?1.0:0.0);
    return dev_action(L,"reset_idle", a);
}
static int l_device_type(lua_State *L){ return dev_str(L,"type"); }                             /* loại thiết bị (idiom/dòng) */
extern int moc_host_play_file(const char *path, int loops, char **err) __attribute__((weak));
extern int moc_host_stop_sound(void) __attribute__((weak));
/* device.play_sound(đường dẫn tệp âm thanh [, số lần lặp]) (gốc) | device.play_sound(mã âm hệ thống 1000..1999). */
static int l_device_play_sound(lua_State *L){
    if(lua_type(L,1) == LUA_TSTRING){
        size_t n; const char *path = lua_tolstring(L,1,&n);
        if(memchr(path,0,n)) return luaL_argerror(L,1,"đường dẫn chứa byte NUL");
        lua_Integer loops = luaL_optinteger(L,2,0);
        if(loops < -1 || loops > 1000) return luaL_argerror(L,2,"số lần lặp trong -1..1000 (-1 = lặp mãi tới stop_sound)");
        if(!moc_host_play_file){ lua_pushnil(L); lua_pushstring(L,"device.play_sound: phát tệp chỉ có trên iOS (AVAudioPlayer)"); return 2; }
        char *err = NULL;
        if(moc_host_play_file(path, (int)loops, &err)){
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

/* ---------- http (URLSession — API công khai, ĐỒNG BỘ, chặn luồng engine) ---------- */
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
static int http_core(lua_State *L, const char *method, const char *url,
                     const void *body, size_t bodylen, int hdr_idx, double timeout,
                     const char *save_path){
    if(timeout <= 0) timeout = 30.0;
    /* Tạo hộp TRƯỚC (giữ mọi con trỏ cần free, kể cả req_headers; không rò nếu OOM về sau). */
    HttpBox *box = (HttpBox*)lua_newuserdatauv(L, sizeof *box, 0);
    box->req_headers = box->headers = box->body = box->err = NULL;
    lua_createtable(L,0,1);
    lua_pushcfunction(L, http_box_gc);
    lua_setfield(L,-2,"__gc");
    lua_setmetatable(L,-2);

    /* Dựng chuỗi headers "K: V\n" bằng bộ đệm C (an toàn trong vòng lua_next).
       Buffer được box SỞ HỮU ngay mỗi vòng (box->req_headers = d.p) để longjmp OOM của
       lua_tolstring (value số) không rò buffer đã tích luỹ. Giới hạn TỔNG để không vượt RAM. */
    if(hdr_idx && lua_istable(L, hdr_idx)){
        Dyn d = {0,0,0};
        int oom = 0, toobig = 0;
        lua_pushnil(L);
        while(lua_next(L, hdr_idx)){
            if(lua_type(L,-2)==LUA_TSTRING){
                size_t kl, vl;
                const char *k = lua_tolstring(L,-2,&kl);
                lua_pushvalue(L,-1);                       /* copy value để ép chuỗi không hỏng key */
                const char *v = lua_tolstring(L,-1,&vl);
                if(v && !memchr(k,'\n',kl) && !memchr(k,':',kl) && !memchr(v,'\n',vl)){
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
    if(save_path){
        const char *werr=NULL;
        int wrc = write_file_atomic(save_path, box->body ? box->body : "", rlen, &werr);
        free(box->req_headers); free(box->headers); free(box->body); free(box->err);
        box->req_headers = box->headers = box->body = box->err = NULL;
        if(wrc){ lua_pushnil(L); lua_pushstring(L, werr?werr:"http.download: ghi tệp thất bại"); return 2; }
        lua_pushboolean(L,1); lua_pushinteger(L,(lua_Integer)status);   /* true, status */
        return 2;
    }
    lua_pushlstring(L, box->body ? box->body : "", rlen);   /* body */
    lua_pushinteger(L, (lua_Integer)status);                /* status */
    push_resp_headers(L, box->headers);                     /* bảng headers */
    free(box->req_headers); free(box->headers); free(box->body); free(box->err);
    box->req_headers = box->headers = box->body = box->err = NULL;
    return 3;
}
/* Chữ ký GỐC XXTouch: http.get(url[, timeout[, headers]]) / http.head|delete(url[, timeout[, headers]])
   / http.post|put(url[, timeout[, headers[, data]]]) -> code, headers(bảng), body.
   Lỗi mạng -> -1, {}, "", thông điệp (call-site gốc so `c == -1`).
   Dạng XtouchPR cũ vẫn nhận khi arg2 là bảng (get/head/delete: url, headers, timeout) hoặc chuỗi
   (post/put: url, body, headers, timeout) -> body, status, headers | nil, err. */
static int http_reorder(lua_State *L, int n){
    if(n == 3){ lua_rotate(L, -3, -1); return 3; }          /* body,status,headers -> status,headers,body */
    lua_pushinteger(L, -1); lua_newtable(L); lua_pushliteral(L, ""); lua_pushvalue(L, -4);
    return 4;                                               /* -1, {}, "", err */
}
static int http_orig_nobody(lua_State *L, const char *method){
    const char *url = luaL_checkstring(L,1);
    if(lua_istable(L,2)){                                    /* dạng XtouchPR cũ: (url, headers, timeout) */
        double to = luaL_optnumber(L,3,0);
        return http_core(L,method,url,NULL,0,2,to,NULL);
    }
    double to = luaL_optnumber(L,2,0);
    int hdr = lua_istable(L,3) ? 3 : 0;
    if(!hdr && !lua_isnoneornil(L,3)) return luaL_typeerror(L,3,"table");
    return http_reorder(L, http_core(L,method,url,NULL,0,hdr,to,NULL));
}
static int http_orig_body(lua_State *L, const char *method){
    const char *url = luaL_checkstring(L,1);
    if(lua_type(L,2) == LUA_TSTRING){                        /* dạng XtouchPR cũ: (url, body, headers, timeout) */
        size_t blen=0; const char *b = lua_tolstring(L,2,&blen);
        int hdr = lua_istable(L,3) ? 3 : 0;
        double to = luaL_optnumber(L,4,0);
        return http_core(L,method,url,b,blen,hdr,to,NULL);
    }
    double to = luaL_optnumber(L,2,0);
    int hdr = lua_istable(L,3) ? 3 : 0;
    if(!hdr && !lua_isnoneornil(L,3)) return luaL_typeerror(L,3,"table");
    size_t blen=0; const char *b = luaL_optlstring(L,4,"",&blen);
    return http_reorder(L, http_core(L,method,url,b,blen,hdr,to,NULL));
}
static int l_http_get(lua_State *L){ return http_orig_nobody(L,"GET"); }
static int l_http_head(lua_State *L){ return http_orig_nobody(L,"HEAD"); }
static int l_http_delete(lua_State *L){ return http_orig_nobody(L,"DELETE"); }
static int l_http_post(lua_State *L){ return http_orig_body(L,"POST"); }
static int l_http_put(lua_State *L){ return http_orig_body(L,"PUT"); }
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
    return http_core(L, method, url, b, blen, hdr, to, NULL);
}
static int l_http_download(lua_State *L){   /* download(url, path [,headers|timeout] [,timeout]) → true,status | nil,err */
    size_t ul, pl;
    const char *url  = luaL_checklstring(L,1,&ul);
    const char *path = luaL_checklstring(L,2,&pl);
    /* Giao diện C/rename kết thúc bằng NUL → từ chối byte NUL để không ghi nhầm đích (vd "a\0.bin" → "a"). */
    if(memchr(url,0,ul))  return luaL_argerror(L,1,"URL chứa byte NUL");
    if(memchr(path,0,pl)) return luaL_argerror(L,2,"đường dẫn chứa byte NUL");
    if(lua_type(L,3) == LUA_TNUMBER)                      /* dạng gốc: (url, path, timeout, ...) */
        return http_core(L,"GET",url,NULL,0,0,lua_tonumber(L,3),path);
    int hdr = lua_istable(L,3) ? 3 : 0;
    double to = luaL_optnumber(L,4,0);
    return http_core(L,"GET",url,NULL,0,hdr,to,path);
}

/* ftp.download / ftp.upload — truyền tệp FTP (passive, binary) qua FtpBackend.c.
   Dạng bảng: {host,port,user,pass,remote,local|path,timeout(giây)}.
   Dạng vị trí: (host, remote, local [,user [,pass [,port [,timeout]]]]). */
static int l_ftp_xfer(lua_State *L, int upload){
    const char *host=NULL,*user=NULL,*pass=NULL,*remote=NULL,*localp=NULL;
    int port=0, timeout_ms=0;
    if(lua_istable(L,1)){
        lua_getfield(L,1,"host");   host=lua_tostring(L,-1);
        lua_getfield(L,1,"port");   port=(int)lua_tointeger(L,-1);
        lua_getfield(L,1,"user");   user=lua_tostring(L,-1);
        lua_getfield(L,1,"pass");   pass=lua_tostring(L,-1);
        lua_getfield(L,1,"remote"); remote=lua_tostring(L,-1);
        lua_getfield(L,1,"local");  localp=lua_tostring(L,-1);
        if(!localp){ lua_getfield(L,1,"path"); localp=lua_tostring(L,-1); }
        lua_getfield(L,1,"timeout"); if(lua_isnumber(L,-1)) timeout_ms=(int)(lua_tonumber(L,-1)*1000.0);
        /* các giá trị neo trên stack tới hết lời gọi (không pop) */
    } else {
        host=luaL_checkstring(L,1);
        remote=luaL_checkstring(L,2);
        localp=luaL_checkstring(L,3);
        user=luaL_optstring(L,4,NULL);
        pass=luaL_optstring(L,5,NULL);
        port=(int)luaL_optinteger(L,6,0);
        timeout_ms=(int)(luaL_optnumber(L,7,0)*1000.0);
    }
    if(!host || !remote || !localp){ lua_pushnil(L); lua_pushstring(L,"ftp: cần host, remote, local"); return 2; }
    int (*fn)(const char*,int,const char*,const char*,const char*,const char*,int,char*,size_t)
        = upload ? moc_ftp_put : moc_ftp_get;
    if(!fn){ lua_pushnil(L); lua_pushstring(L,"ftp: backend không khả dụng trong bản build này"); return 2; }
    char err[256]; err[0]=0;
    int rc = fn(host, port, user, pass, remote, localp, timeout_ms, err, sizeof err);
    if(rc){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"ftp: lỗi"); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_ftp_download(lua_State *L){ return l_ftp_xfer(L,0); }
static int l_ftp_upload(lua_State *L){ return l_ftp_xfer(L,1); }

/* ---------- dialog (UIAlertController — API công khai, ĐỒNG BỘ) ---------- */
static int dlg_box_gc(lua_State *L){
    char **b = (char**)lua_touserdata(L,1);
    if(b && *b){ free(*b); *b=NULL; }
    return 0;
}
static int l_dialog_alert(lua_State *L){
    const char *title = luaL_optstring(L,1,"");
    const char *msg   = luaL_optstring(L,2,"");
    /* arg4 (tuỳ chọn): tự đóng sau N giây (0 = không tự đóng) — dùng cho sys.alert(msg, giây, title, nút...) gốc.
       Đọc TRƯỚC khi đẩy hộp buffer lên stack (hộp chiếm chỉ số 4 khi chỉ có 3 đối số). */
    lua_Number tmo = luaL_optnumber(L,4,0);
    if(!(tmo >= 0 && tmo <= 86400)) return luaL_argerror(L,4,"số giây tự đóng trong 0..86400");
    lua_settop(L,4);                               /* hộp buffer luôn ở chỉ số 5, không lẫn với đối số */
    const char *buttons = "OK\n";
    /* Hộp SỞ HỮU buffer nút ngay từ đầu → longjmp của lua_geti/__index hay OOM không rò (P2b). */
    char **bbox = (char**)lua_newuserdatauv(L, sizeof(char*), 0);
    *bbox = NULL;
    lua_createtable(L,0,1);
    lua_pushcfunction(L, dlg_box_gc);
    lua_setfield(L,-2,"__gc");
    lua_setmetatable(L,-2);
    if(lua_istable(L,3)){
        Dyn d = {0,0,0};
        lua_Integer n = luaL_len(L,3);
        for(lua_Integer i=1;i<=n;i++){
            lua_geti(L,3,i);                       /* d.p luôn == *bbox nhờ đồng bộ sau mỗi add */
            if(lua_type(L,-1)!=LUA_TSTRING){
                free(d.p); *bbox=NULL;
                lua_pushnil(L); lua_pushstring(L,"dialog.alert: nhãn nút phải là chuỗi"); return 2;
            }
            size_t vl; const char *v = lua_tolstring(L,-1,&vl);
            /* rỗng/có '\n' làm lệch chỉ số nút (P2c); có NUL thì host (chuỗi C) cắt mất các nút sau (R11-10) */
            if(vl==0 || memchr(v,'\n',vl) || memchr(v,'\0',vl)){
                free(d.p); *bbox=NULL;
                lua_pushnil(L); lua_pushstring(L,"dialog.alert: nhãn nút rỗng hoặc chứa xuống dòng/NUL"); return 2;
            }
            /* Đồng bộ *bbox = d.p SAU MỖI dyn_add: realloc có thể dời con trỏ; nếu add sau
               thất bại, free(d.p) (buffer hiện tại hợp lệ) — không double-free địa chỉ cũ. */
            if(!dyn_add(&d,v,vl)){ free(d.p); *bbox=NULL; lua_pushnil(L); lua_pushstring(L,"dialog: hết bộ nhớ"); return 2; }
            *bbox = d.p;
            if(!dyn_add(&d,"\n",1)){ free(d.p); *bbox=NULL; lua_pushnil(L); lua_pushstring(L,"dialog: hết bộ nhớ"); return 2; }
            *bbox = d.p;
            lua_pop(L,1);                          /* phần tử */
        }
        if(d.p && d.p[0]) buttons = d.p;           /* dùng trực tiếp buffer box sở hữu */
    }
    int chosen = 0, rc;
    if(tmo > 0 && moc_host_dialog_alert_timeout){
        int ms = (int)(tmo * 1000.0); if(ms < 1) ms = 1;
        rc = moc_host_dialog_alert_timeout(title,msg,buttons,ms,&chosen);
    } else rc = moc_host_dialog_alert(title,msg,buttons,&chosen);
    free(*bbox); *bbox=NULL;                       /* giải phóng NGAY (không chờ __gc) */
    if(rc == 2){ lua_pushnil(L); lua_pushliteral(L,"timeout"); return 2; }   /* hết giờ: KHÔNG giả là đã bấm nút nào */
    if(rc){ lua_pushnil(L); return 1; }
    lua_pushinteger(L, chosen);
    return 1;
}
static int l_dialog_input(lua_State *L){
    const char *title = luaL_optstring(L,1,"");
    const char *msg   = luaL_optstring(L,2,"");
    const char *def   = luaL_optstring(L,3,"");
    /* Hộp giữ con trỏ host để không rò nếu lua_pushstring OOM (metatable tươi mỗi lần). */
    char **box = (char**)lua_newuserdatauv(L, sizeof(char*), 0);
    *box = NULL;
    lua_createtable(L,0,1);
    lua_pushcfunction(L, dlg_box_gc);
    lua_setfield(L,-2,"__gc");
    lua_setmetatable(L,-2);
    if(moc_host_dialog_input(title,msg,def,box)){ lua_pushnil(L); return 1; }  /* huỷ/dừng */
    if(*box){ lua_pushstring(L, *box); free(*box); *box=NULL; }
    else lua_pushstring(L,"");
    return 1;
}
/* dialog.prompt(title, msg, placeholder, default, {nút...}, giây_tự_đóng) -> text, chỉ_số_nút (1-based)
   | nil, 'timeout' | nil (huỷ/dừng). Nền cho sys.input_box dạng gốc. */
static int l_dialog_prompt(lua_State *L){
    const char *title = luaL_optstring(L,1,"");
    const char *msg   = luaL_optstring(L,2,"");
    const char *ph    = luaL_optstring(L,3,"");
    const char *def   = luaL_optstring(L,4,"");
    lua_Number tmo = luaL_optnumber(L,6,0);
    if(!(tmo >= 0 && tmo <= 86400)) return luaL_argerror(L,6,"số giây tự đóng trong 0..86400");
    if(!lua_isnoneornil(L,5)) luaL_checktype(L,5,LUA_TTABLE);
    lua_settop(L,6);
    luaL_Buffer b; luaL_buffinit(L,&b);          /* buffer do Lua quản lý: không rò khi lỗi giữa chừng */
    lua_Integer n = lua_istable(L,5) ? luaL_len(L,5) : 0;
    if(n > 16) return luaL_argerror(L,5,"tối đa 16 nút");
    for(lua_Integer i=1;i<=n;i++){
        lua_geti(L,5,i);
        /* Kiểm kiểu TRƯỚC (không đổi số thành chuỗi) và giữ giá trị trên stack tới khi luaL_addvalue chép + lấy nó:
           chuỗi tạm từ __index không còn được neo sau lua_pop, buffer lớn lên có thể kích GC (R11-01).
           NUL bị từ chối vì host nhận chuỗi C — phần sau NUL sẽ mất (R11-10). */
        if(lua_type(L,-1)!=LUA_TSTRING) return luaL_error(L,"dialog.prompt: nhãn nút phải là chuỗi khác rỗng, không xuống dòng/NUL");
        size_t vl; const char *v = lua_tolstring(L,-1,&vl);
        if(vl==0 || memchr(v,'\n',vl) || memchr(v,'\0',vl)) return luaL_error(L,"dialog.prompt: nhãn nút phải là chuỗi khác rỗng, không xuống dòng/NUL");
        luaL_addvalue(&b); luaL_addchar(&b,'\n');
    }
    if(n == 0) luaL_addstring(&b,"OK\n");
    luaL_pushresult(&b);                          /* chỉ số 7 */
    const char *buttons = lua_tostring(L,7);
    if(!moc_host_dialog_prompt){ lua_pushnil(L); lua_pushliteral(L,"dialog.prompt: không khả dụng (chỉ iOS)"); return 2; }
    char **box = (char**)lua_newuserdatauv(L, sizeof(char*), 0);
    *box = NULL;
    lua_createtable(L,0,1);
    lua_pushcfunction(L, dlg_box_gc);
    lua_setfield(L,-2,"__gc");
    lua_setmetatable(L,-2);
    int ms = tmo > 0 ? (int)(tmo * 1000.0) : 0; if(tmo > 0 && ms < 1) ms = 1;
    int chosen = 0;
    int rc = moc_host_dialog_prompt(title,msg,ph,def,buttons,ms,box,&chosen);
    if(rc == 2){ if(*box){ free(*box); *box=NULL; } lua_pushnil(L); lua_pushliteral(L,"timeout"); return 2; }
    if(rc || chosen < 1 || chosen > (n ? n : 1)){ if(*box){ free(*box); *box=NULL; } lua_pushnil(L); return 1; }
    if(*box){ lua_pushstring(L,*box); free(*box); *box=NULL; } else lua_pushliteral(L,"");
    lua_pushinteger(L,chosen);
    return 2;
}
static int l_dialog_confirm(lua_State *L){
    const char *title = luaL_optstring(L,1,"");
    const char *msg   = luaL_optstring(L,2,"");
    int chosen = 0;
    if(moc_host_dialog_alert(title,msg,"Huỷ\nOK\n",&chosen)){ lua_pushnil(L); return 1; }
    lua_pushboolean(L, chosen==2);   /* nút thứ 2 (OK) → true */
    return 1;
}

/* dialog() builder gốc (:add_* ... :show) -> host SwiftUI form. spec/kết quả là JSON (builder Lua trong PRELUDE).
   *out: host malloc JSON {"confirmed":bool,"values":{...}}; trả 0 OK, khác 0 nếu không hiển thị được/đã dừng. */
extern int moc_host_dialog_form(const char *spec_json, char **out) __attribute__((weak));
static int l_dialog_form(lua_State *L){
    size_t n; const char *spec = luaL_checklstring(L,1,&n);
    if(n > 8u*1024u*1024u || memchr(spec,0,n)) return luaL_argerror(L,1,"spec JSON quá lớn hoặc chứa NUL");
    if(!moc_host_dialog_form){ lua_pushnil(L); lua_pushstring(L,"dialog:show: chỉ có trên iOS (host SwiftUI)"); return 2; }
    OwnBox *ob = ownbox_new(L);
    char *o = NULL;
    if(moc_host_dialog_form(spec, &o) || !o){ free(o); lua_pushnil(L); lua_pushstring(L,"dialog:show: không hiển thị được hoặc script đã dừng"); return 2; }
    ob->p = o; ownbox_push(L, ob, strlen(o)); return 1;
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
static int img_gc(lua_State *L){
    Img *im = (Img*)luaL_checkudata(L,1,IMG_MT);
    if(im->rgba){ free(im->rgba); im->rgba=NULL; }
    if(im->accounted){ g_img_native_bytes -= im->accounted; im->accounted=0; }  /* trả ngân sách */
    return 0;
}
/* Tạo + đẩy userdata ảnh (metatable IMG_MT), cấp phát rgba = w*h*4 và GHI NGÂN SÁCH.
   Trả con trỏ rgba, hoặc NULL nếu hết bộ nhớ/vượt ngân sách (ud vẫn ở đỉnh, rgba=NULL). */
static unsigned char* img_create(lua_State *L, int w, int h){
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0);
    im->w = w; im->h = h; im->rgba = NULL; im->accounted = 0;
    luaL_setmetatable(L, IMG_MT);
    size_t n = (size_t)w * (size_t)h * 4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){
        /* Bộ nhớ ảnh native không gây áp lực GC Lua → thu gom ảnh không còn tham chiếu rồi kiểm lại. */
        lua_gc(L, LUA_GCCOLLECT, 0);
        if(g_img_native_bytes + n > IMG_RUN_BUDGET) return NULL;   /* vẫn vượt ngân sách tổng */
    }
    im->rgba = (unsigned char*)malloc(n ? n : 1);
    if(im->rgba){ im->accounted = n; g_img_native_bytes += n; }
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
static int l_screen_image(lua_State *L){
    int argc = lua_gettop(L);
    if(argc != 0 && argc != 4)
        return luaL_error(L,"screen.image: cần 0 hoặc 4 tọa độ");
    if(!ensure_frame())
        return luaL_error(L,"screen.image: chụp màn hình chưa khả dụng (cần quyền)");
    lua_Integer x1=0, y1=0, x2=gFW-1, y2=gFH-1;
    if(argc){
        x1=luaL_checkinteger(L,1); y1=luaL_checkinteger(L,2);
        x2=luaL_checkinteger(L,3); y2=luaL_checkinteger(L,4);
        if(x1<0 || y1<0 || x2<x1 || y2<y1 || x2>=gFW || y2>=gFH)
            return luaL_error(L,"screen.image: vùng đảo hoặc ngoài màn hình");
    }
    int w=(int)(x2-x1+1), h=(int)(y2-y1+1);
    if(img_check_dims(L,w,h)) return 2;
    unsigned char *dst=img_create(L,w,h);
    if(!dst) return luaL_error(L,"screen.image: hết bộ nhớ hoặc vượt ngân sách ảnh");
    size_t row=(size_t)w*4;
    for(int y=0; y<h; ++y){
        size_t offset=((size_t)(y1+y)*gFW+(size_t)x1)*4;
        memcpy(dst+(size_t)y*row,gFrame+offset,row);
    }
    return 1;
}
static int l_image_new(lua_State *L){
    lua_Integer w = luaL_checkinteger(L,1);
    lua_Integer h = luaL_checkinteger(L,2);
    if(lua_isnoneornil(L,3)){                      /* gốc: image.new(w,h) = canvas trong suốt */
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
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0);
    im->w = 0; im->h = 0; im->rgba = NULL; im->accounted = 0;
    luaL_setmetatable(L, IMG_MT);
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
    if(moc_host_decode(path,limit,&w,&h,&rgba) || !rgba){
        lua_pushnil(L); lua_pushstring(L,"image: không giải mã được tệp (hoặc vượt giới hạn)"); return 2;
    }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: kích thước ảnh không hợp lệ"); return 2; }
    size_t n = (size_t)w * (size_t)h * 4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){                    /* chốt chặn (lẽ ra limit đã bảo đảm) */
        free(rgba); lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2;
    }
    im->w = w; im->h = h; im->rgba = rgba; im->accounted = n; g_img_native_bytes += n;
    return 1;   /* userdata ở đỉnh */
}
static int l_image_load_data(lua_State *L){   /* image.load_data(bytes) → ảnh (giải mã PNG/JPEG từ bộ nhớ) */
    size_t len; const unsigned char *data = (const unsigned char*)luaL_checklstring(L,1,&len);
    if(len==0){ lua_pushnil(L); lua_pushstring(L,"image: dữ liệu rỗng"); return 2; }
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0);   /* tạo trước khi decode để __gc giữ buffer host */
    im->w = 0; im->h = 0; im->rgba = NULL; im->accounted = 0;
    luaL_setmetatable(L, IMG_MT);
    size_t remaining = IMG_RUN_BUDGET - g_img_native_bytes;
    if(remaining < IMG_MAX_BYTES){ lua_gc(L, LUA_GCCOLLECT, 0); remaining = IMG_RUN_BUDGET - g_img_native_bytes; }
    if(remaining == 0){ lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    size_t limit = remaining < IMG_MAX_BYTES ? remaining : IMG_MAX_BYTES;
    int w=0, h=0; unsigned char *rgba = NULL;
    if(moc_host_decode_data(data,len,limit,&w,&h,&rgba) || !rgba){
        if(rgba) free(rgba);   /* phòng host trả lỗi NHƯNG vẫn cấp buffer -> không rò (review chéo 2026-12-21) */
        lua_pushnil(L); lua_pushstring(L,"image: không giải mã được dữ liệu (hoặc vượt giới hạn)"); return 2;
    }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: kích thước ảnh không hợp lệ"); return 2; }
    if((double)w * (double)h * 4.0 > (double)IMG_MAX_BYTES){   /* chặn overflow size_t + ép cap 64 MiB/ảnh kể cả khi host bỏ qua limit */
        free(rgba); lua_pushnil(L); lua_pushstring(L,"image: ảnh vượt giới hạn 64 MiB"); return 2;
    }
    size_t n = (size_t)w * (size_t)h * 4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    im->w = w; im->h = h; im->rgba = rgba; im->accounted = n; g_img_native_bytes += n;
    return 1;
}
static int l_image_new_text(lua_State *L){   /* image.new_text_image(text[,size=17[,rgb=0]]) → ảnh (nền trong suốt) */
    const char *txt = luaL_checkstring(L,1);
    double size = luaL_optnumber(L,2,17.0);
    lua_Integer rgb = luaL_optinteger(L,3,0);
    if(size <= 0 || size > 1024){ lua_pushnil(L); lua_pushstring(L,"image.new_text_image: size phải trong (0,1024]"); return 2; }
    if(rgb < 0 || rgb > 0xFFFFFF){ lua_pushnil(L); lua_pushstring(L,"image.new_text_image: rgb phải 0..0xFFFFFF"); return 2; }
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0);   /* tạo trước để __gc giữ buffer nếu lỗi sau */
    im->w=0; im->h=0; im->rgba=NULL; im->accounted=0;
    luaL_setmetatable(L, IMG_MT);
    int w=0,h=0; unsigned char *rgba=NULL;
    if(moc_host_render_text(txt,size,(unsigned int)rgb,&w,&h,&rgba) || !rgba){
        lua_pushnil(L); lua_pushstring(L,"image.new_text_image: vẽ chữ thất bại"); return 2;
    }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image.new_text_image: kích thước không hợp lệ"); return 2; }
    size_t n=(size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n;
    return 1;
}
static int l_img_png(lua_State *L){   /* img:png() → chuỗi byte PNG, hoặc nil,err */
    Img *im = check_img(L,1);
    if(!im->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    unsigned char *out = NULL; size_t outlen = 0; char *err = NULL;
    if(moc_host_encode_png(im->w, im->h, im->rgba, &out, &outlen, &err) || !out){
        lua_pushnil(L);
        if(err){ lua_pushstring(L,err); free(err); } else lua_pushstring(L,"image: mã hoá PNG thất bại");
        if(out) free(out);
        return 2;
    }
    lua_pushlstring(L, (const char*)out, outlen);
    free(out);
    return 1;
}
/* clipboard.get_image() → ảnh (IMG_MT) hoặc nil (externs khai báo ở đầu tệp) */
static int l_clip_get_image(lua_State *L){
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0);   /* tạo trước để __gc giữ buffer host nếu lỗi sau */
    im->w=0; im->h=0; im->rgba=NULL; im->accounted=0;
    luaL_setmetatable(L, IMG_MT);
    int w=0,h=0; unsigned char *rgba=NULL;
    if(moc_host_clip_get_image(&w,&h,&rgba) || !rgba){ lua_pushnil(L); return 1; }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); return 1; }
    size_t n=(size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"clipboard.get_image: vượt ngân sách bộ nhớ ảnh"); return 2; }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n;
    return 1;
}
static int l_clip_set_image(lua_State *L){   /* clipboard.set_image(img) → bool */
    Img *im = check_img(L,1);
    if(!im->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    lua_pushboolean(L, moc_host_clip_set_image(im->w, im->h, im->rgba)==0); return 1;
}
static int l_img_size(lua_State *L){
    Img *im = check_img(L,1);
    lua_pushinteger(L, im->w); lua_pushinteger(L, im->h); return 2;
}
static int l_img_width(lua_State *L){ lua_pushinteger(L, check_img(L,1)->w); return 1; }
static int l_img_height(lua_State *L){ lua_pushinteger(L, check_img(L,1)->h); return 1; }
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
static int l_img_crop(lua_State *L){    /* crop(x,y,w,h) 1-based top-left → ảnh mới */
    Img *im = check_img(L,1);
    lua_Integer x = luaL_checkinteger(L,2), y = luaL_checkinteger(L,3);
    lua_Integer cw = luaL_checkinteger(L,4), ch = luaL_checkinteger(L,5);
    if(!im->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    /* So sánh bằng PHÉP TRỪ để tránh tràn số nguyên (x+cw-1 có thể tràn với lua_Integer lớn). */
    if(cw<=0 || ch<=0 || x<1 || y<1 || x>im->w || y>im->h ||
       cw > (lua_Integer)im->w - (x-1) || ch > (lua_Integer)im->h - (y-1)){
        lua_pushnil(L); lua_pushstring(L,"image: vùng cắt ngoài biên"); return 2;
    }
    unsigned char *buf = img_create(L,(int)cw,(int)ch);
    if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    for(lua_Integer r=0;r<ch;r++){
        const unsigned char *src = im->rgba + ((((size_t)(y-1+r))*im->w) + (x-1))*4;
        memcpy(buf + (size_t)r*cw*4, src, (size_t)cw*4);
    }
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
    unsigned char *p = im->rgba + (((size_t)(y-1)*im->w) + (x-1))*4;
    p[0]=(unsigned char)clamp_byte(luaL_checkinteger(L,4));
    p[1]=(unsigned char)clamp_byte(luaL_checkinteger(L,5));
    p[2]=(unsigned char)clamp_byte(luaL_checkinteger(L,6));
    p[3]=(unsigned char)clamp_byte(luaL_optinteger(L,7,255));
    lua_pushboolean(L,1); return 1;
}
static int l_img_copy(lua_State *L){ /* copy() → ảnh mới sao chép toàn bộ pixel */
    Img *im = check_img(L,1);
    if(!im->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    unsigned char *buf = img_create(L,im->w,im->h);
    if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    memcpy(buf, im->rgba, (size_t)im->w*(size_t)im->h*4u);
    return 1;
}
/* merge/oper_merge: ghép (alpha-blend) ảnh `top` lên `base` tại (x,y) 1-based, SỬA base tại chỗ,
   trả về base. Vùng của top vượt biên base bị cắt bỏ. */
static int img_merge_core(lua_State *L, int ibase, int itop, int ix, int iy){
    Img *base = check_img(L,ibase), *top = check_img(L,itop);
    if(!base->rgba || !top->rgba){ lua_pushnil(L); lua_pushstring(L,"image: ảnh đã giải phóng"); return 2; }
    lua_Integer ox = luaL_optinteger(L,ix,1), oy = luaL_optinteger(L,iy,1);
    /* Rời hẳn khung -> không làm gì; kiểm TRƯỚC mọi phép cộng/trừ toạ độ (không tràn số có dấu) và trước bản sao. */
    if(ox > (lua_Integer)base->w || oy > (lua_Integer)base->h ||
       ox < 1 - (lua_Integer)top->w || oy < 1 - (lua_Integer)top->h){ lua_settop(L, ibase); return 1; }
    /* Tự vẽ lên chính nó (vùng chồng lấn): đọc từ BẢN SAO để không đọc điểm vừa ghi. */
    unsigned char *tmp = NULL; const unsigned char *src = top->rgba;
    if(base == top){
        size_t n = (size_t)top->w*(size_t)top->h*4u;
        tmp = (unsigned char*)malloc(n ? n : 1);
        if(!tmp) return luaL_error(L,"image: hết bộ nhớ");
        memcpy(tmp, top->rgba, n); src = tmp;
    }
    for(int ty=0; ty<top->h; ty++){
        lua_Integer by = oy - 1 + ty;
        if(by < 0 || by >= base->h) continue;
        for(int tx=0; tx<top->w; tx++){
            lua_Integer bx = ox - 1 + tx;
            if(bx < 0 || bx >= base->w) continue;
            const unsigned char *s = src + (((size_t)ty*top->w)+tx)*4;
            unsigned char *d = base->rgba + (((size_t)by*base->w)+bx)*4;
            unsigned int a = s[3];
            if(a==255){ d[0]=s[0]; d[1]=s[1]; d[2]=s[2]; d[3]=255; }
            else if(a!=0){
                /* source-over cho RGBA KHÔNG nhân trước (straight alpha):
                   A = sa*255 + da*(255-sa) (thang 255²); rgb = (s*sa*255 + d*da*(255-sa)) / A; alpha = A/255. */
                unsigned int da = d[3];
                unsigned long A = (unsigned long)a*255u + (unsigned long)da*(255u-a);
                for(int c=0;c<3;c++){
                    unsigned long num = (unsigned long)s[c]*a*255u + (unsigned long)d[c]*da*(255u-a);
                    d[c] = (unsigned char)((num + A/2) / A);
                }
                d[3] = (unsigned char)((A + 127u) / 255u);
            }
        }
    }
    free(tmp);
    lua_settop(L, ibase); return 1;   /* trả base */
}
static int l_img_merge(lua_State *L){ return img_merge_core(L,1,2,3,4); }    /* base:merge(top[,x,y]) */
static int l_image_merge(lua_State *L){ return img_merge_core(L,1,2,3,4); }  /* image.merge(base,top[,x,y]) */

/* ---- Phương thức object ảnh theo bản gốc XXTouch (toạ độ 0-based như screen.*) ----
   Bằng chứng call-site gốc (1ferver/lua): img:png_data(), canvas:replace_color(0x00000000, 0xFFFFFFFF),
   canvas:draw_image(img, {left=, top=}), img:destroy(), img:resize_copy(w,h), rect:binaryzation({{màu,lệch},...}).
   Màu: <= 0xFFFFFF = RGB (alpha 255 khi ghi, bỏ qua alpha khi so); > 0xFFFFFF = 0xAARRGGBB (có alpha). */
static Img* img_live(lua_State *L, int idx){
    Img *im = check_img(L, idx);
    if(!im->rgba) luaL_error(L, "image: ảnh đã giải phóng");
    return im;
}
static void color_rgba(lua_Integer c, unsigned char o[4], int *has_alpha){
    if(c < 0) c = 0;
    o[0]=(unsigned char)((c>>16)&255); o[1]=(unsigned char)((c>>8)&255); o[2]=(unsigned char)(c&255);
    int ha = c > 0xFFFFFF;
    o[3] = ha ? (unsigned char)((c>>24)&255) : 255;
    if(has_alpha) *has_alpha = ha;
}
static int l_img_get_color(lua_State *L){            /* img:get_color(x, y) -> 0xRRGGBB */
    Img *im = img_live(L,1);
    lua_Integer x=luaL_checkinteger(L,2), y=luaL_checkinteger(L,3);
    if(x<0||y<0||x>=im->w||y>=im->h) return luaL_error(L,"image:get_color: toạ độ ngoài ảnh");
    const unsigned char *p = im->rgba + (((size_t)y*im->w)+(size_t)x)*4;
    lua_pushinteger(L,(lua_Integer)((p[0]<<16)|(p[1]<<8)|p[2])); return 1;
}
static int l_img_set_color(lua_State *L){            /* img:set_color(x, y, màu) -> img */
    Img *im = img_live(L,1);
    lua_Integer x=luaL_checkinteger(L,2), y=luaL_checkinteger(L,3), c=luaL_checkinteger(L,4);
    if(x<0||y<0||x>=im->w||y>=im->h) return luaL_error(L,"image:set_color: toạ độ ngoài ảnh");
    color_rgba(c, im->rgba + (((size_t)y*im->w)+(size_t)x)*4, NULL);
    lua_settop(L,1); return 1;
}
static int l_img_replace_color(lua_State *L){        /* img:replace_color(màu_cũ, màu_mới[, độ tương tự=100]) -> img */
    Img *im = img_live(L,1);
    unsigned char from[4], to[4]; int fa = 0;
    color_rgba(luaL_checkinteger(L,2), from, &fa);
    color_rgba(luaL_checkinteger(L,3), to, NULL);
    int tol = sim_to_tol(luaL_optnumber(L,4,100));
    size_t n = (size_t)im->w*(size_t)im->h;
    for(size_t i=0;i<n;i++){
        unsigned char *p = im->rgba + i*4;
        if(!within(p[0],p[1],p[2],from[0],from[1],from[2],tol)) continue;
        if(fa && abs((int)p[3]-(int)from[3]) > tol) continue;
        p[0]=to[0]; p[1]=to[1]; p[2]=to[2]; p[3]=to[3];
    }
    lua_settop(L,1); return 1;
}
static int l_img_draw_image(lua_State *L){           /* img:draw_image(ảnh[, {left=,top=}] | [, left, top]) -> img (alpha-blend) */
    img_live(L,1); img_live(L,2);
    lua_Integer left = 0, top = 0;
    if(lua_istable(L,3)){
        lua_getfield(L,3,"left"); left = luaL_optinteger(L,-1,0); lua_pop(L,1);
        lua_getfield(L,3,"top");  top  = luaL_optinteger(L,-1,0); lua_pop(L,1);
    } else { left = luaL_optinteger(L,3,0); top = luaL_optinteger(L,4,0); }
    if(left < -0x7FFFFFFF || left > 0x7FFFFFFF || top < -0x7FFFFFFF || top > 0x7FFFFFFF) return luaL_error(L,"image:draw_image: toạ độ quá lớn");
    lua_settop(L,2);
    lua_pushinteger(L,left+1); lua_pushinteger(L,top+1);   /* merge dùng 1-based */
    return img_merge_core(L,1,2,3,4);
}
static int l_img_destroy(lua_State *L){              /* img:destroy() — giải phóng ngay */
    Img *im = check_img(L,1);
    if(im->rgba){ free(im->rgba); im->rgba=NULL; }
    if(im->accounted){ g_img_native_bytes -= im->accounted; im->accounted=0; }
    im->w = im->h = 0;
    return 0;
}
/* Xoay tại chỗ: dir 1 = trái 90°, 2 = phải 90°, 3 = 180°. Trả img. */
static int img_turn(lua_State *L, int dir){
    Img *im = img_live(L,1);
    int W=im->w, H=im->h; size_t n=(size_t)W*(size_t)H*4u;
    unsigned char *d = (unsigned char*)malloc(n ? n : 1);
    if(!d) return luaL_error(L,"image: hết bộ nhớ");
    int NW = dir==3 ? W : H, NH = dir==3 ? H : W;
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
        int nx, ny;
        if(dir==1){ nx = y; ny = W-1-x; }          /* trái (ngược chiều kim đồng hồ) */
        else if(dir==2){ nx = H-1-y; ny = x; }     /* phải (cùng chiều kim đồng hồ) */
        else { nx = W-1-x; ny = H-1-y; }
        memcpy(d + (((size_t)ny*NW)+nx)*4, im->rgba + (((size_t)y*W)+x)*4, 4);
    }
    free(im->rgba); im->rgba = d; im->w = NW; im->h = NH;
    lua_settop(L,1); return 1;
}
static int l_img_turn_left(lua_State *L){ return img_turn(L,1); }
static int l_img_turn_right(lua_State *L){ return img_turn(L,2); }
static int l_img_turn_upondown(lua_State *L){ return img_turn(L,3); }
/* img:binaryzation({{màu, lệch}, ...} | "RRGGBB-LLLLLL,...") -> img: điểm khớp BẤT KỲ cặp màu/lệch
   -> đen 0x000000, còn lại -> trắng 0xFFFFFF (chữ đen nền trắng cho OCR). CHIỀU ĐEN/TRẮNG CHƯA XÁC MINH với gốc.
   R25-11: dạng bảng — màu/lệch là số nguyên 0..0xFFFFFF; dạng chuỗi — mỗi thành phần 1..6 chữ số hex (không dấu,
   không "0x"), cặp cách nhau ',' '|' hoặc ' ' (cho phép lặp/thừa ở đầu-cuối). Sai -> lỗi, không cắt bớt âm thầm. */
#define BIN_MAX 256
static int bin_hex24(const char *s, const char **end){   /* 1..6 chữ số hex -> 0..0xFFFFFF; -1 = sai */
    int v = 0, n = 0;
    for(;; n++){
        int c = (unsigned char)s[n], d = c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10
                                       : c >= 'A' && c <= 'F' ? c - 'A' + 10 : -1;
        if(d < 0) break;
        if(n == 6) return -1;
        v = v * 16 + d;
    }
    if(n == 0) return -1;
    *end = s + n; return v;
}
static int l_img_binaryzation(lua_State *L){
    Img *im = img_live(L,1);
    int n = 0; unsigned char cs[BIN_MAX][3], os[BIN_MAX][3];
    if(lua_istable(L,2)){
        int len = (int)luaL_len(L,2);
        if(len > BIN_MAX) return luaL_error(L,"image:binaryzation: tối đa %d cặp màu", BIN_MAX);
        for(int i=1;i<=len;i++){
            lua_geti(L,2,i);
            if(!lua_istable(L,-1)) return luaL_error(L,"image:binaryzation: phần tử %d phải là {màu, lệch}", i);
            lua_geti(L,-1,1); lua_Integer c = luaL_checkinteger(L,-1); lua_pop(L,1);
            lua_geti(L,-1,2); lua_Integer o = luaL_optinteger(L,-1,0); lua_pop(L,1);
            lua_pop(L,1);
            if(c < 0 || c > 0xFFFFFF || o < 0 || o > 0xFFFFFF)
                return luaL_error(L,"image:binaryzation: phần tử %d: màu/lệch phải trong 0..0xFFFFFF", i);
            cs[n][0]=(c>>16)&255; cs[n][1]=(c>>8)&255; cs[n][2]=c&255;
            os[n][0]=(o>>16)&255; os[n][1]=(o>>8)&255; os[n][2]=o&255; n++;
        }
    } else {
        if(lua_type(L,2) != LUA_TSTRING) return luaL_typeerror(L,2,"table or string");
        /* R26-11: ngữ pháp chặt — ws* CẶP ( (ws* [,|] ws* | ws+) CẶP )* ws* ; CẶP = HEX1..6 [ '-' HEX1..6 ].
           Không chấp nhận phần rỗng (phân cách đầu/cuối/lặp) và ký tự NUL giữa chuỗi (trước đây cắt ngầm phần sau). */
        size_t sl; const char *spec = lua_tolstring(L,2,&sl);
        if(strlen(spec) != sl) return luaL_error(L,"image:binaryzation: chuỗi màu chứa ký tự NUL");
        #define BIN_WS(ch) ((ch)==' ' || (ch)=='\t' || (ch)=='\r' || (ch)=='\n')
        const char *p = spec;
        while(BIN_WS(*p)) p++;
        if(!*p) return luaL_error(L,"image:binaryzation: chuỗi màu rỗng");
        for(;;){
            if(n == BIN_MAX) return luaL_error(L,"image:binaryzation: tối đa %d cặp màu", BIN_MAX);
            const char *e1; int c = bin_hex24(p,&e1);
            if(c < 0) return luaL_error(L,"image:binaryzation: cặp màu %d phải dạng \"RRGGBB-LLLLLL\" (mỗi thành phần 1..6 chữ số hex)", n + 1);
            int o = 0;
            if(*e1=='-'){ const char *e2; o = bin_hex24(e1+1,&e2); if(o < 0) return luaL_error(L,"image:binaryzation: độ lệch cặp %d phải 1..6 chữ số hex", n + 1); e1 = e2; }
            cs[n][0]=(c>>16)&255; cs[n][1]=(c>>8)&255; cs[n][2]=c&255;
            os[n][0]=(o>>16)&255; os[n][1]=(o>>8)&255; os[n][2]=o&255; n++;
            const char *q = e1; int ws = 0;
            while(BIN_WS(*q)){ q++; ws = 1; }
            if(!*q) break;                                    /* hết chuỗi (khoảng trắng cuối được bỏ) */
            if(*q==',' || *q=='|'){
                q++; while(BIN_WS(*q)) q++;
                if(!*q || *q==',' || *q=='|') return luaL_error(L,"image:binaryzation: thiếu cặp màu sau dấu phân cách thứ %d", n);
            } else if(!ws) return luaL_error(L,"image:binaryzation: ký tự lạ sau cặp màu %d", n);
            p = q;
        }
        #undef BIN_WS
    }
    size_t np = (size_t)im->w*(size_t)im->h;
    for(size_t i=0;i<np;i++){
        unsigned char *p = im->rgba + i*4; int hit = 0;
        for(int k=0;k<n && !hit;k++)
            hit = abs(p[0]-cs[k][0])<=os[k][0] && abs(p[1]-cs[k][1])<=os[k][1] && abs(p[2]-cs[k][2])<=os[k][2];
        unsigned char v = hit ? 0 : 255;
        p[0]=p[1]=p[2]=v; p[3]=255;
    }
    lua_settop(L,1); return 1;
}
/* ---- matrix_dict (từ điển chữ ma trận điểm) + img:dm_find_str / img:dm_ocr — dùng bởi module `dm` (dm.lua gốc).
   Lõi C thuần: iOS/MatrixDict.c (WEAK — harness không link thì matrix_dict.new báo lỗi gọn). Toạ độ 0-based như screen.*.
   Điểm chữ = điểm TỐI (R+G+B < 384) — khớp img:binaryzation (màu khớp -> đen). Ngữ nghĩa độ giống: MatrixDict.h. */
#define MDICT_MT "moc.matrix_dict"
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
    lua_pushfstring(L, "matrix_dict (%d mẫu)", u->d ? md_dict_count(u->d) : 0); return 1;
}
static int l_mdict_new(lua_State *L){ mdict_push(L); return 1; }
/* matrix_dict.load_string(văn bản nhiều dòng) -> dict | nil, lý do (dòng sai / vượt trần bộ nhớ từ điển / hết bộ nhớ
   -> không nạp gì; lý do có "dòng N: ..."). */
static int l_mdict_load_string(lua_State *L){
    size_t n; const char *s = luaL_checklstring(L,1,&n);
    MDictUD *u = mdict_push(L);
    char err[200] = "";
    int r = md_dict_load(u->d, s, n, err, sizeof err);
    if(r < 0){ lua_pushnil(L); lua_pushfstring(L, "matrix_dict.load_string: %s", err[0] ? err : "hết bộ nhớ"); return 2; }
    return 1;
}
/* dict:add_with_string(dòng) -> 1 | 0, lý do (như gốc: so `~= 1`) */
static int l_mdict_add(lua_State *L){
    md_dict *d = check_mdict(L,1);
    size_t n; const char *s = luaL_checklstring(L,2,&n);
    char err[200] = "";
    int r = md_dict_add_line(d, s, n, err, sizeof err);
    if(r == 1){ lua_pushinteger(L,1); return 1; }
    lua_pushinteger(L,0); lua_pushstring(L, err); return 2;
}
static int l_mdict_count(lua_State *L){ lua_pushinteger(L, md_dict_count(check_mdict(L,1))); return 1; }
/* dict:line(i) (1-based) -> dòng chuẩn hoá "BITS$chữ$trái.phải.điểm$cao.rộng" | nil */
static int l_mdict_line(lua_State *L){
    md_dict *d = check_mdict(L,1); lua_Integer i = luaL_checkinteger(L,2);
    if(i < 1 || i > md_dict_count(d)){ lua_pushnil(L); return 1; }
    size_t need = md_dict_line(d, (int)i - 1, NULL, 0);
    luaL_Buffer b; char *p = luaL_buffinitsize(L, &b, need + 1);
    md_dict_line(d, (int)i - 1, p, need + 1);
    luaL_pushresultsize(&b, need); return 1;
}
/* dict:word(i) (1-based) -> chữ, rộng, cao | nil */
static int l_mdict_word(lua_State *L){
    md_dict *d = check_mdict(L,1); lua_Integer i = luaL_checkinteger(L,2);
    size_t wl = 0; int w = 0, h = 0;
    const char *s = (i >= 1 && i <= md_dict_count(d)) ? md_dict_glyph(d, (int)i - 1, &wl, &w, &h) : NULL;
    if(!s){ lua_pushnil(L); return 1; }
    lua_pushlstring(L, s, wl); lua_pushinteger(L, w); lua_pushinteger(L, h); return 3;
}
static int md_cancel_cb(void *ctx){ (void)ctx; return g_ctl_req || moc_host_should_stop(); }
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
    for(size_t i = 0; i < n; i++){ const unsigned char *p = im->rgba + i*4; fg[i] = (unsigned char)((int)p[0] + p[1] + p[2] < 384); }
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
    lua_settop(L,3);
    int W = 0, H = 0;
    unsigned char *fg = img_fg_mask(L, 1, &W, &H);
    MDBuf *ob = mdbuf_push(L);
    md_box *out = NULL; int n = 0;
    int r = md_ocr(check_mdict(L,2), fg, W, H, sim, &out, &n, md_cancel_cb, NULL);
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
    unsigned char *d = img_create(L,(int)nw,(int)nh);
    if(!d){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"image: hết bộ nhớ hoặc vượt ngân sách ảnh"); return 2; }
    im = check_img(L,1);   /* img_create có thể chạy GC — im vẫn sống (ở stack) */
    double sx = (double)im->w / (double)nw, sy = (double)im->h / (double)nh;
    for(lua_Integer y=0;y<nh;y++){
        double fy = ((double)y + 0.5) * sy - 0.5; if(fy < 0) fy = 0;
        int y0 = (int)fy; if(y0 > im->h-1) y0 = im->h-1;
        int y1 = y0+1 < im->h ? y0+1 : y0; double wy = fy - y0; if(wy > 1) wy = 1;
        for(lua_Integer x=0;x<nw;x++){
            double fx = ((double)x + 0.5) * sx - 0.5; if(fx < 0) fx = 0;
            int x0 = (int)fx; if(x0 > im->w-1) x0 = im->w-1;
            int x1 = x0+1 < im->w ? x0+1 : x0; double wx = fx - x0; if(wx > 1) wx = 1;
            const unsigned char *a = im->rgba + (((size_t)y0*im->w)+x0)*4, *b = im->rgba + (((size_t)y0*im->w)+x1)*4;
            const unsigned char *c = im->rgba + (((size_t)y1*im->w)+x0)*4, *e = im->rgba + (((size_t)y1*im->w)+x1)*4;
            unsigned char *o = d + (((size_t)y*nw)+x)*4;
            for(int k=0;k<4;k++){
                double v = (a[k]*(1-wx) + b[k]*wx)*(1-wy) + (c[k]*(1-wx) + e[k]*wx)*wy;
                o[k] = (unsigned char)(v + 0.5);
            }
        }
    }
    return 1;
}
/* img:save_to_png_file(path) -> true | nil, err */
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
    lua_pushboolean(L,1); return 1;
}
/* img:find_color / img:is_colors — cùng ngữ nghĩa screen.* (gốc) nhưng trên ảnh. */
static int img_pt_match(const Img *im, const ColorPt *p, int x, int y, int tol){
    if(x<0||y<0||x>=im->w||y>=im->h) return 0;
    const unsigned char *q = im->rgba + (((size_t)y*im->w)+x)*4;
    int dr=q[0]-p->r, dg=q[1]-p->g, db=q[2]-p->b; if(dr<0)dr=-dr; if(dg<0)dg=-dg; if(db<0)db=-db;
    return dr <= (tol>p->fr?tol:p->fr) && dg <= (tol>p->fg?tol:p->fg) && db <= (tol>p->fb?tol:p->fb);
}
static int l_img_find_color(lua_State *L){           /* img:find_color(điểm|màu, sim[, l,t,r,b]) -> x,y | -1,-1 */
    img_live(L,1);
    lua_settop(L,7);
    ColorPt one, *pts = &one; int n = 1;
    if(lua_istable(L,2)) n = read_pts(L, 2, &pts);
    else {
        lua_Integer c = luaL_checkinteger(L,2);
        one.x = one.y = 0; one.fr = one.fg = one.fb = 0;
        one.r = (int)((c>>16)&255); one.g = (int)((c>>8)&255); one.b = (int)(c&255);
    }
    Img *im = check_img(L,1);
    int tol = sim_to_tol(luaL_optnumber(L,3,100));
    if(n <= 0){ lua_pushinteger(L,-1); lua_pushinteger(L,-1); return 2; }
    lua_Integer l = luaL_optinteger(L,4,0), t = luaL_optinteger(L,5,0);
    lua_Integer r = luaL_optinteger(L,6,im->w-1), b = luaL_optinteger(L,7,im->h-1);
    if(l < 0) l = 0;
    if(t < 0) t = 0;
    if(r > im->w-1) r = im->w-1;
    if(b > im->h-1) b = im->h-1;
    int ax = pts[0].x, ay = pts[0].y; unsigned long scan = 0;
    for(lua_Integer y=t; y<=b; y++) for(lua_Integer x=l; x<=r; x++){
        int ok = 1;
        for(int i=0; i<n && ok; i++){
            if(((scan++)&0x3FFFF)==0 && moc_host_should_stop()) return stop_error(L);
            ok = img_pt_match(im, &pts[i], (int)x + (pts[i].x - ax), (int)y + (pts[i].y - ay), tol);
        }
        if(ok){ lua_pushinteger(L,x); lua_pushinteger(L,y); return 2; }
    }
    lua_pushinteger(L,-1); lua_pushinteger(L,-1); return 2;
}
static int l_img_is_colors(lua_State *L){            /* img:is_colors({{x,y,màu[,lệch]},...}, sim=100) -> bool */
    img_live(L,1);
    luaL_checktype(L,2,LUA_TTABLE);
    lua_settop(L,3);
    ColorPt *pts = NULL; int n = read_pts(L, 2, &pts);
    Img *im = check_img(L,1);
    int tol = sim_to_tol(luaL_optnumber(L,3,100));
    for(int i=0;i<n;i++) if(!img_pt_match(im, &pts[i], pts[i].x, pts[i].y, tol)){ lua_pushboolean(L,0); return 1; }
    lua_pushboolean(L,1); return 1;
}

/* ================= cv.* (OpenCV qua host, ảnh thao tác trên userdata RGBA) =================
   LƯU Ý TRUNG THỰC: đây là ADAPTATION trên Img (RGBA) — KHÔNG tuyên bố trùng khít chữ ký mat
   của bản gốc (chưa đủ bằng chứng chữ ký). Chữ ký dưới đây là của XtouchPR, tài liệu ở
   docs/OPENCV-INTEGRATION.md. Op nặng chạy ở host (OpenCV trên iOS; tham chiếu C trên Linux). */

/* Tạo userdata ảnh RỖNG (rgba=NULL) + metatable, đẩy lên đỉnh. Phải gọi TRƯỚC moc_host_cv_* để
   nếu host malloc buffer thì đã có chủ __gc (tránh rò khi lua_newuserdatauv/host-call longjmp). */
static Img* cv_new_empty(lua_State *L){
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0);
    im->w=0; im->h=0; im->rgba=NULL; im->accounted=0;
    luaL_setmetatable(L, IMG_MT);
    return im;
}
/* Gắn buffer RGBA host-malloc (w*h*4) vào userdata đã tạo bởi cv_new_empty (ud phải ở đỉnh) + ghi
   ngân sách. OK→1 (ud ở đỉnh). Lỗi→free(rgba), đẩy nil,err, trả 2 (ud rgba=NULL → __gc an toàn). */
static int cv_fill_owned(lua_State *L, Img *im, int w, int h, unsigned char *rgba){
    if(w<=0 || h<=0 || !rgba){ if(rgba) free(rgba); lua_pushnil(L); lua_pushstring(L,"cv: kết quả không hợp lệ"); return 2; }
    size_t n = (size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){
        lua_gc(L, LUA_GCCOLLECT, 0);
        if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"cv: vượt ngân sách bộ nhớ ảnh"); return 2; }
    }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n;
    return 1;
}
/* Đọc {r,g,b[,a]} (1-based) từ bảng tại idx → v[4] (a mặc định 255). */
static void cv_get_rgba4(lua_State *L, int idx, unsigned char v[4]){
    luaL_checktype(L, idx, LUA_TTABLE);
    for(int i=0;i<4;i++){
        lua_rawgeti(L, idx, i+1);
        v[i] = (unsigned char)clamp_byte(luaL_optinteger(L,-1, i==3?255:0));
        lua_pop(L,1);
    }
}
static int cv_freed_err(lua_State *L){ lua_pushnil(L); lua_pushstring(L,"cv: ảnh đã giải phóng"); return 2; }

static int l_cv_cvt_color(lua_State *L){   /* cv.cvt_color(img, mode) → img. mode: "rgb2gray","gray2rgb","rgb2bgr","rgb2hsv","hsv2rgb"… */
    Img *im = check_img(L,1); const char *mode = luaL_checkstring(L,2);
    if(!im->rgba) return cv_freed_err(L);
    int w=im->w, h=im->h; Img *dst = cv_new_empty(L);   /* ud rỗng trước khi host malloc */
    unsigned char *out=NULL;
    if(moc_host_cv_cvt_color(im->rgba, w, h, mode, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.cvt_color: thất bại (mode không hỗ trợ?)"); return 2; }
    return cv_fill_owned(L, dst, w, h, out);
}
static int l_cv_threshold(lua_State *L){   /* cv.threshold(img, thresh, maxval=255, type="binary") → img, used_thresh */
    Img *im = check_img(L,1); double thr = luaL_checknumber(L,2);
    double mx = luaL_optnumber(L,3,255.0); const char *type = luaL_optstring(L,4,"binary");
    if(!im->rgba) return cv_freed_err(L);
    int w=im->w, h=im->h; Img *dst = cv_new_empty(L);
    unsigned char *out=NULL; double used=thr;
    if(moc_host_cv_threshold(im->rgba, w, h, thr, mx, type, &out, &used) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.threshold: thất bại"); return 2; }
    int r = cv_fill_owned(L, dst, w, h, out);
    if(r==1){ lua_pushnumber(L, used); return 2; }
    return r;
}
static int l_cv_in_range(lua_State *L){    /* cv.in_range(img, {r,g,b,a}, {r,g,b,a}) → mask (RGBA, trắng=trong khoảng) */
    Img *im = check_img(L,1);
    if(!im->rgba) return cv_freed_err(L);
    unsigned char lo[4], hi[4]; cv_get_rgba4(L,2,lo); cv_get_rgba4(L,3,hi);
    int w=im->w, h=im->h; Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_in_range(im->rgba, w, h, lo, hi, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.in_range: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out);
}
static int cv_bitwise_impl(lua_State *L, const char *op, int need_two){
    Img *a = check_img(L,1); Img *b = NULL;
    if(!a->rgba) return cv_freed_err(L);
    if(need_two){
        b = check_img(L,2);
        if(!b->rgba) return cv_freed_err(L);
        if(a->w!=b->w || a->h!=b->h){ lua_pushnil(L); lua_pushstring(L,"cv.bitwise: hai ảnh khác kích thước"); return 2; }
    }
    int w=a->w, h=a->h; Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_bitwise(op, a->rgba, b?b->rgba:NULL, w, h, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.bitwise: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out);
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
    if(!im->rgba) return cv_freed_err(L);
    if(ksize<1 || ksize>99 || (ksize%2)==0){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: ksize phải lẻ trong [1,99]"); return 2; }
    if(iter<1 || iter>50){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: iterations trong [1,50]"); return 2; }
    int w=im->w, h=im->h; Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_morphology(im->rgba, w, h, op, ksize, shape, iter, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.morphology_ex: thất bại (op không hỗ trợ?)"); return 2; }
    return cv_fill_owned(L, dst, w, h, out);
}
static int l_cv_canny(lua_State *L){       /* cv.canny(img, lo, hi, aperture=3) → img (biên trắng) */
    Img *im = check_img(L,1); double lo = luaL_checknumber(L,2), hi = luaL_checknumber(L,3);
    int ap = (int)luaL_optinteger(L,4,3);
    if(!im->rgba) return cv_freed_err(L);
    if(ap!=3 && ap!=5 && ap!=7){ lua_pushnil(L); lua_pushstring(L,"cv.canny: aperture phải 3/5/7"); return 2; }
    int w=im->w, h=im->h; Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_canny(im->rgba, w, h, lo, hi, ap, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.canny: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out);
}
static int l_cv_match_template(lua_State *L){ /* cv.match_template(img, tpl, method="ccoeff_normed") → x,y,score (toạ độ 1-based) */
    Img *im = check_img(L,1), *tpl = check_img(L,2); const char *method = luaL_optstring(L,3,"ccoeff_normed");
    if(!im->rgba || !tpl->rgba) return cv_freed_err(L);
    if(tpl->w > im->w || tpl->h > im->h){ lua_pushnil(L); lua_pushstring(L,"cv.match_template: mẫu lớn hơn ảnh"); return 2; }
    double score=0; int x=0,y=0;
    if(moc_host_cv_match_template(im->rgba, im->w, im->h, tpl->rgba, tpl->w, tpl->h, method, &score, &x, &y)){ lua_pushnil(L); lua_pushstring(L,"cv.match_template: thất bại"); return 2; }
    lua_pushinteger(L, x+1); lua_pushinteger(L, y+1); lua_pushnumber(L, score); return 3;
}
static int l_cv_min_max_loc(lua_State *L){ /* cv.min_max_loc(img) → minv, maxv, {minx,miny}, {maxx,maxy} (độ sáng, 1-based) */
    Img *im = check_img(L,1);
    if(!im->rgba) return cv_freed_err(L);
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
    if(!im->rgba) return cv_freed_err(L);
    lua_Integer x1=luaL_checkinteger(L,2), y1=luaL_checkinteger(L,3), x2=luaL_checkinteger(L,4), y2=luaL_checkinteger(L,5);
    unsigned char col[4]; cv_get_rgba4(L,6,col); lua_Integer th = luaL_optinteger(L,7,1);
    if(x1>x2){ lua_Integer t=x1; x1=x2; x2=t; } if(y1>y2){ lua_Integer t=y1; y1=y2; y2=t; }
    for(lua_Integer yy=y1; yy<=y2; yy++){
        lua_Integer by = yy-1; if(by<0 || by>=im->h) continue;
        for(lua_Integer xx=x1; xx<=x2; xx++){
            lua_Integer bx = xx-1; if(bx<0 || bx>=im->w) continue;
            int edge = (th<=0) ? 1 : (xx<x1+th || xx>x2-th || yy<y1+th || yy>y2-th);
            if(!edge) continue;
            unsigned char *d = im->rgba + (((size_t)by*im->w)+bx)*4;
            d[0]=col[0]; d[1]=col[1]; d[2]=col[2]; d[3]=col[3];
        }
    }
    lua_settop(L,1); return 1;
}
static int l_cv_set_to(lua_State *L){      /* cv.set_to(img, {r,g,b[,a]}[, mask]) → img. mask: chỉ đặt nơi mask có alpha>0 hoặc độ sáng>0 */
    Img *im = check_img(L,1);
    if(!im->rgba) return cv_freed_err(L);
    unsigned char col[4]; cv_get_rgba4(L,2,col);
    Img *mask = NULL;
    if(!lua_isnoneornil(L,3)){
        mask = check_img(L,3);
        if(!mask->rgba) return cv_freed_err(L);
        if(mask->w!=im->w || mask->h!=im->h){ lua_pushnil(L); lua_pushstring(L,"cv.set_to: mask khác kích thước"); return 2; }
    }
    size_t total = (size_t)im->w*(size_t)im->h;
    for(size_t i=0;i<total;i++){
        if(mask){ const unsigned char *m = mask->rgba + i*4; if(m[3]==0 && (m[0]|m[1]|m[2])==0) continue; }
        unsigned char *d = im->rgba + i*4; d[0]=col[0]; d[1]=col[1]; d[2]=col[2]; d[3]=col[3];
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
/* cv.version() -> "4.10.0" (OpenCV thật) | nil, lý do (bản build stub / Linux: tham chiếu C). Báo trung thực backend. */
static int l_cv_version(lua_State *L){
    const char *v = moc_cv_version ? moc_cv_version() : NULL;
    if(v){ lua_pushstring(L, v); return 1; }
    lua_pushnil(L); lua_pushstring(L, "cv: bản build không liên kết OpenCV (stub hoặc tham chiếu C)"); return 2;
}
static int l_cv_from_image(lua_State *L){  /* cv.from_image(img) → BẢN SAO (shim: XtouchPR dùng Img làm "mat") */
    Img *im = check_img(L,1);
    if(!im->rgba) return cv_freed_err(L);
    unsigned char *buf = img_create(L, im->w, im->h);
    if(!buf){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.from_image: hết bộ nhớ/vượt ngân sách"); return 2; }
    memcpy(buf, im->rgba, (size_t)im->w*(size_t)im->h*4u);
    return 1;
}
static int l_cv_to_image(lua_State *L){    /* cv.to_image(x) → x (shim: x đã là Img) */
    check_img(L,1); lua_settop(L,1); return 1;
}
static int l_cv_absdiff(lua_State *L){     /* cv.absdiff(a, b) → |a-b| từng kênh */
    Img *a = check_img(L,1), *b = check_img(L,2);
    if(!a->rgba || !b->rgba) return cv_freed_err(L);
    if(a->w!=b->w || a->h!=b->h){ lua_pushnil(L); lua_pushstring(L,"cv.absdiff: hai ảnh khác kích thước"); return 2; }
    int w=a->w, h=a->h; Img *dst = cv_new_empty(L);
    unsigned char *out=NULL;
    if(moc_host_cv_absdiff(a->rgba, b->rgba, w, h, &out) || !out){ lua_pushnil(L); lua_pushstring(L,"cv.absdiff: thất bại"); return 2; }
    return cv_fill_owned(L, dst, w, h, out);
}
static int l_cv_find_contours(lua_State *L){ /* cv.find_contours(img[, mode="external"[, method="simple"]]) → {contour, ...}; contour = {{x,y},...} (1-based) */
    Img *im = check_img(L,1);
    const char *mode = luaL_optstring(L,2,"external"); const char *method = luaL_optstring(L,3,"simple");
    if(!im->rgba) return cv_freed_err(L);
    int *flat=NULL, n=0;
    if(moc_host_cv_find_contours(im->rgba, im->w, im->h, mode, method, &flat, &n) || !flat){ lua_pushnil(L); lua_pushstring(L,"cv.find_contours: thất bại"); return 2; }
    /* Phân tích mảng phẳng [N, len0, x,y..., len1, ...] → bảng lồng. Kiểm biên chặt tránh đọc lố. */
    if(n < 1){ free(flat); lua_newtable(L); return 1; }
    int idx=0, ncont=flat[idx++];
    if(ncont < 0){ free(flat); lua_pushnil(L); lua_pushstring(L,"cv.find_contours: dữ liệu host sai"); return 2; }
    lua_newtable(L);                                   /* bảng kết quả */
    for(int c=0; c<ncont; c++){
        if(idx >= n){ free(flat); lua_pushnil(L); lua_pushstring(L,"cv.find_contours: dữ liệu host thiếu len"); return 2; }
        int len = flat[idx++];
        if(len < 0 || (long)idx + (long)len*2 > n){ free(flat); lua_pushnil(L); lua_pushstring(L,"cv.find_contours: dữ liệu host thiếu điểm"); return 2; }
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
    free(flat);
    return 1;
}
/* Đọc contour (bảng {{x,y},...}) tại idx → cấp phát mảng cặp (x,y), trả số điểm (*np). NULL nếu rỗng. */
static double cv_contour_area_shoelace(lua_State *L, int idx){
    luaL_checktype(L, idx, LUA_TTABLE);
    int n = (int)lua_rawlen(L, idx);
    if(n < 3) return 0.0;
    double area = 0.0; double x0=0,y0=0,xp=0,yp=0;
    for(int i=1; i<=n; i++){
        lua_rawgeti(L, idx, i);                        /* điểm i */
        lua_rawgeti(L, -1, 1); double x = lua_tonumber(L,-1); lua_pop(L,1);
        lua_rawgeti(L, -1, 2); double y = lua_tonumber(L,-1); lua_pop(L,1);
        lua_pop(L,1);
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
        lua_rawgeti(L,1,i);
        lua_rawgeti(L,-1,1); double x=lua_tonumber(L,-1); lua_pop(L,1);
        lua_rawgeti(L,-1,2); double y=lua_tonumber(L,-1); lua_pop(L,1);
        lua_pop(L,1);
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
static void cvx_sample_bilinear(const unsigned char *s,int w,int h,double fx,double fy,unsigned char out[4]){
    if(fx<0){fx=0;}
    if(fy<0){fy=0;}
    if(fx>w-1){fx=w-1;}
    if(fy>h-1){fy=h-1;}
    int x0=(int)fx,y0=(int)fy,x1=(x0+1<w)?x0+1:x0,y1=(y0+1<h)?y0+1:y0;
    double dx=fx-x0,dy=fy-y0;
    const unsigned char *p00=s+((size_t)y0*w+x0)*4,*p01=s+((size_t)y0*w+x1)*4;
    const unsigned char *p10=s+((size_t)y1*w+x0)*4,*p11=s+((size_t)y1*w+x1)*4;
    for(int c=0;c<4;c++){ double t=p00[c]*(1-dx)+p01[c]*dx, b=p10[c]*(1-dx)+p11[c]*dx, v=t*(1-dy)+b*dy; out[c]=(unsigned char)(v<0?0:(v>255?255:v+0.5)); }
}
static int l_cv_resize(lua_State *L){ /* cv.resize(img,w,h[,interp="bilinear"|"nearest"]) → ảnh mới */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    lua_Integer nw=luaL_checkinteger(L,2),nh=luaL_checkinteger(L,3); const char *interp=luaL_optstring(L,4,"bilinear");
    if(img_check_dims(L,nw,nh)) return 2;
    int sw=im->w,sh=im->h; unsigned char *dst=img_create(L,(int)nw,(int)nh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.resize: hết bộ nhớ/vượt ngân sách"); return 2; }
    const unsigned char *src=im->rgba; double sx=(double)sw/(double)nw, sy=(double)sh/(double)nh; int nearest=(strcmp(interp,"nearest")==0);
    for(int y=0;y<nh;y++) for(int x=0;x<nw;x++){ unsigned char *d=dst+((size_t)y*nw+x)*4;
        if(nearest){ int ix=cvx_clampi((int)((x+0.5)*sx),0,sw-1),iy=cvx_clampi((int)((y+0.5)*sy),0,sh-1); memcpy(d,src+((size_t)iy*sw+ix)*4,4); }
        else cvx_sample_bilinear(src,sw,sh,(x+0.5)*sx-0.5,(y+0.5)*sy-0.5,d); }
    return 1;
}
static int l_cv_crop(lua_State *L){ /* cv.crop(img,x,y,w,h) 1-based → ảnh mới */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    lua_Integer x=luaL_checkinteger(L,2),y=luaL_checkinteger(L,3),w=luaL_checkinteger(L,4),h=luaL_checkinteger(L,5);
    if(img_check_dims(L,w,h)) return 2;
    if(x<1||y<1||x+w-1>im->w||y+h-1>im->h){ lua_pushnil(L); lua_pushstring(L,"cv.crop: vùng ngoài ảnh"); return 2; }
    unsigned char *dst=img_create(L,(int)w,(int)h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.crop: hết bộ nhớ"); return 2; }
    for(int yy=0;yy<h;yy++) memcpy(dst+((size_t)yy*w)*4, im->rgba+((size_t)(y-1+yy)*im->w+(x-1))*4, (size_t)w*4);
    return 1;
}
static int l_cv_flip(lua_State *L){ /* cv.flip(img,mode) mode: "h"/"v"/"both" hoặc 1/0/-1 → ảnh mới */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    int horiz=0,vert=0;
    if(lua_type(L,2)==LUA_TNUMBER){ int m=(int)lua_tointeger(L,2); if(m>0)horiz=1; else if(m==0)vert=1; else {horiz=1;vert=1;} }
    else { const char *s=luaL_optstring(L,2,"h"); if(!strcmp(s,"h")||!strcmp(s,"horizontal"))horiz=1; else if(!strcmp(s,"v")||!strcmp(s,"vertical"))vert=1; else {horiz=1;vert=1;} }
    int w=im->w,h=im->h; unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.flip: hết bộ nhớ"); return 2; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int sx=horiz?(w-1-x):x, sy=vert?(h-1-y):y; memcpy(dst+((size_t)y*w+x)*4, im->rgba+((size_t)sy*w+sx)*4,4); }
    return 1;
}
static int l_cv_rotate(lua_State *L){ /* cv.rotate(img,degrees) → ảnh mới (bội số 90 chính xác; góc bất kỳ bilinear mở rộng khung, nền trong suốt) */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    double deg=luaL_checknumber(L,2); double d=fmod(deg,360.0); if(d<0)d+=360.0; int w=im->w,h=im->h;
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
    unsigned char *dst=img_create(L,nw,nh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.rotate: hết bộ nhớ"); return 2; }
    memset(dst,0,(size_t)nw*nh*4); double cx=w/2.0,cy=h/2.0,ncx=nw/2.0,ncy=nh/2.0;
    for(int y=0;y<nh;y++) for(int x=0;x<nw;x++){ double rx=x-ncx,ry=y-ncy, sx=rx*c+ry*s+cx, sy=-rx*s+ry*c+cy;
        if(sx<0||sy<0||sx>w-1||sy>h-1){ continue; }
        cvx_sample_bilinear(im->rgba,w,h,sx,sy,dst+((size_t)y*nw+x)*4); }
    return 1;
}
static int l_cv_blur(lua_State *L){ /* cv.blur(img,ksize=3) → box blur */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    int k=(int)luaL_optinteger(L,2,3); if(k<1)k=1; if(k%2==0)k++; int r=k/2; int w=im->w,h=im->h;
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.blur: hết bộ nhớ"); return 2; }
    const unsigned char *src=im->rgba;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int acc[4]={0,0,0,0},cnt=0;
        for(int dy=-r;dy<=r;dy++){ int yy=y+dy; if(yy<0||yy>=h)continue; for(int dx=-r;dx<=r;dx++){ int xx=x+dx; if(xx<0||xx>=w)continue; const unsigned char *p=src+((size_t)yy*w+xx)*4; acc[0]+=p[0];acc[1]+=p[1];acc[2]+=p[2];acc[3]+=p[3]; cnt++; } }
        unsigned char *d=dst+((size_t)y*w+x)*4; d[0]=acc[0]/cnt; d[1]=acc[1]/cnt; d[2]=acc[2]/cnt; d[3]=acc[3]/cnt; }
    return 1;
}
static int l_cv_gaussian_blur(lua_State *L){ /* cv.gaussian_blur(img,ksize=3[,sigma]) → tách hàng/cột */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    int k=(int)luaL_optinteger(L,2,3); if(k<1)k=1; if(k%2==0)k++; if(k>63){k=63;} int r=k/2;
    double sigma=luaL_optnumber(L,3, 0.3*((k-1)*0.5-1)+0.8); if(sigma<=0) sigma=0.3*((k-1)*0.5-1)+0.8;
    double kern[64]; double sum=0; for(int i=0;i<k;i++){ int dd=i-r; kern[i]=exp(-(double)(dd*dd)/(2*sigma*sigma)); sum+=kern[i]; } for(int i=0;i<k;i++) kern[i]/=sum;
    int w=im->w,h=im->h; const unsigned char *src=im->rgba;
    unsigned char *tmp=(unsigned char*)malloc((size_t)w*h*4); if(!tmp){ lua_pushnil(L); lua_pushstring(L,"cv.gaussian_blur: hết bộ nhớ"); return 2; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ double acc[4]={0,0,0,0}; for(int i=0;i<k;i++){ int xx=cvx_clampi(x+i-r,0,w-1); const unsigned char *p=src+((size_t)y*w+xx)*4; for(int c=0;c<4;c++)acc[c]+=p[c]*kern[i]; } unsigned char *d=tmp+((size_t)y*w+x)*4; for(int c=0;c<4;c++)d[c]=(unsigned char)(acc[c]+0.5); }
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ free(tmp); lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.gaussian_blur: hết bộ nhớ"); return 2; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ double acc[4]={0,0,0,0}; for(int i=0;i<k;i++){ int yy=cvx_clampi(y+i-r,0,h-1); const unsigned char *p=tmp+((size_t)yy*w+x)*4; for(int c=0;c<4;c++)acc[c]+=p[c]*kern[i]; } unsigned char *d=dst+((size_t)y*w+x)*4; for(int c=0;c<4;c++)d[c]=(unsigned char)(acc[c]+0.5); }
    free(tmp); return 1;
}
static int l_cv_median_blur(lua_State *L){ /* cv.median_blur(img,ksize=3) (ksize<=15) */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    int k=(int)luaL_optinteger(L,2,3); if(k<1)k=1; if(k%2==0)k++; if(k>15)k=15; int r=k/2; int w=im->w,h=im->h;
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.median_blur: hết bộ nhớ"); return 2; }
    const unsigned char *src=im->rgba; unsigned char win[225];
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ for(int c=0;c<4;c++){ int n=0;
        for(int dy=-r;dy<=r;dy++){ int yy=cvx_clampi(y+dy,0,h-1); for(int dx=-r;dx<=r;dx++){ int xx=cvx_clampi(x+dx,0,w-1); win[n++]=src[((size_t)yy*w+xx)*4+c]; } }
        for(int i=1;i<n;i++){ unsigned char v=win[i]; int j=i-1; while(j>=0&&win[j]>v){win[j+1]=win[j];j--;} win[j+1]=v; }
        dst[((size_t)y*w+x)*4+c]=win[n/2]; } }
    return 1;
}
static int l_cv_normalize(lua_State *L){ /* cv.normalize(img[,lo=0,hi=255]) giãn min-max RGB (giữ alpha) */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    double lo=luaL_optnumber(L,2,0),hi=luaL_optnumber(L,3,255); int w=im->w,h=im->h; const unsigned char *src=im->rgba; size_t N=(size_t)w*h;
    int mn=255,mx=0; for(size_t i=0;i<N;i++) for(int c=0;c<3;c++){ int v=src[i*4+c]; if(v<mn)mn=v; if(v>mx)mx=v; }
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.normalize: hết bộ nhớ"); return 2; }
    double range=mx-mn; if(range<1e-9)range=1;
    for(size_t i=0;i<N;i++){ for(int c=0;c<3;c++){ double v=(src[i*4+c]-mn)/range*(hi-lo)+lo; dst[i*4+c]=(unsigned char)(v<0?0:(v>255?255:v+0.5)); } dst[i*4+3]=src[i*4+3]; }
    return 1;
}
static int l_cv_histogram(lua_State *L){ /* cv.histogram(img[,channel="gray"|"r"|"g"|"b"|"a"]) → {[1..256]=count} */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    const char *ch=luaL_optstring(L,2,"gray"); int hist[256]; memset(hist,0,sizeof hist); size_t N=(size_t)im->w*im->h; const unsigned char *s=im->rgba;
    int idx=-1; if(!strcmp(ch,"r"))idx=0; else if(!strcmp(ch,"g"))idx=1; else if(!strcmp(ch,"b"))idx=2; else if(!strcmp(ch,"a"))idx=3;
    for(size_t i=0;i<N;i++){ int v; if(idx<0) v=(s[i*4]*299+s[i*4+1]*587+s[i*4+2]*114)/1000; else v=s[i*4+idx]; hist[v&255]++; }
    lua_createtable(L,256,0); for(int i=0;i<256;i++){ lua_pushinteger(L,hist[i]); lua_rawseti(L,-2,i+1); }
    return 1;
}
static int l_cv_warp_affine(lua_State *L){ /* cv.warp_affine(img,M,out_w,out_h) M={a,b,c,d,e,f} (2x3 thuận) → ảnh mới */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L); luaL_checktype(L,2,LUA_TTABLE);
    double m[6]; for(int i=0;i<6;i++){ lua_rawgeti(L,2,i+1); m[i]=lua_tonumber(L,-1); lua_pop(L,1); }
    lua_Integer ow=luaL_optinteger(L,3,im->w),oh=luaL_optinteger(L,4,im->h); if(img_check_dims(L,ow,oh)) return 2;
    double a=m[0],b=m[1],c=m[2],dd=m[3],e=m[4],f=m[5], det=a*e-b*dd;
    if(fabs(det)<1e-12){ lua_pushnil(L); lua_pushstring(L,"cv.warp_affine: ma trận suy biến"); return 2; }
    double ia=e/det,ib=-b/det,id=-dd/det,ie=a/det, icx=-(ia*c+ib*f), icy=-(id*c+ie*f);
    int w=im->w,h=im->h; unsigned char *dst=img_create(L,(int)ow,(int)oh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.warp_affine: hết bộ nhớ"); return 2; }
    memset(dst,0,(size_t)ow*oh*4);
    for(int y=0;y<oh;y++) for(int x=0;x<ow;x++){ double sx=ia*x+ib*y+icx, sy=id*x+ie*y+icy;
        if(sx<0||sy<0||sx>w-1||sy>h-1){ continue; }
        cvx_sample_bilinear(im->rgba,w,h,sx,sy,dst+((size_t)y*ow+x)*4); }
    return 1;
}
static int l_cv_hough_lines(lua_State *L){ /* cv.hough_lines(img,threshold[,rho=1,theta_deg=1]) → {{rho=,theta=,votes=},...} (ảnh biên/sáng>=128 là cạnh) */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    int thresh=(int)luaL_checkinteger(L,2); double rho_res=luaL_optnumber(L,3,1.0); double theta_res=luaL_optnumber(L,4,1.0)*M_PI/180.0;
    if(rho_res<=0){rho_res=1.0;}
    if(theta_res<=0){theta_res=M_PI/180.0;}
    int w=im->w,h=im->h; double diag=sqrt((double)w*w+(double)h*h);
    int ntheta=(int)(M_PI/theta_res+0.5); if(ntheta<1)ntheta=1; int nrho=(int)(2*diag/rho_res+1); if(nrho<1)nrho=1;
    double *cs=(double*)malloc(sizeof(double)*ntheta),*sn=(double*)malloc(sizeof(double)*ntheta); int *acc=(int*)calloc((size_t)ntheta*nrho,sizeof(int));
    if(!cs||!sn||!acc){ free(cs); free(sn); free(acc); lua_pushnil(L); lua_pushstring(L,"cv.hough_lines: hết bộ nhớ"); return 2; }
    for(int t=0;t<ntheta;t++){ double th=t*theta_res; cs[t]=cos(th); sn[t]=sin(th); }
    const unsigned char *s=im->rgba;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int lum=(s[((size_t)y*w+x)*4]*299+s[((size_t)y*w+x)*4+1]*587+s[((size_t)y*w+x)*4+2]*114)/1000; if(lum<128) continue;
        for(int t=0;t<ntheta;t++){ double rr=x*cs[t]+y*sn[t]; int ri=(int)((rr+diag)/rho_res+0.5); if(ri<0||ri>=nrho)continue; acc[(size_t)t*nrho+ri]++; } }
    lua_newtable(L); int found=0;
    for(int t=0;t<ntheta;t++) for(int ri=0;ri<nrho;ri++){ int v=acc[(size_t)t*nrho+ri]; if(v>=thresh){ lua_newtable(L);
        lua_pushnumber(L,(ri*rho_res)-diag); lua_setfield(L,-2,"rho"); lua_pushnumber(L,t*theta_res); lua_setfield(L,-2,"theta"); lua_pushinteger(L,v); lua_setfield(L,-2,"votes"); lua_rawseti(L,-2,++found); } }
    free(cs); free(sn); free(acc); return 1;
}
static int l_cv_match_template_map(lua_State *L){ /* cv.match_template_map(img,tpl) → ảnh XÁM response NCC (255=khớp nhất), kích thước (W-tw+1)x(H-th+1). Dùng với cv.min_max_loc. */
    Img *im=check_img(L,1),*tpl=check_img(L,2); if(!im->rgba||!tpl->rgba) return cv_freed_err(L);
    int w=im->w,h=im->h,tw=tpl->w,th=tpl->h;
    if(tw>w||th>h){ lua_pushnil(L); lua_pushstring(L,"cv.match_template_map: mẫu lớn hơn ảnh"); return 2; }
    int rw=w-tw+1,rh=h-th+1; if(img_check_dims(L,rw,rh)) return 2;
    /* luminance mẫu + trung bình */
    size_t tn=(size_t)tw*th; double *tg=(double*)malloc(sizeof(double)*tn); if(!tg){ lua_pushnil(L); lua_pushstring(L,"cv.match_template_map: hết bộ nhớ"); return 2; }
    double tmean=0; const unsigned char *tp=tpl->rgba;
    for(int y=0;y<th;y++) for(int x=0;x<tw;x++){ const unsigned char *p=tp+((size_t)y*tw+x)*4; double g=(p[0]*299+p[1]*587+p[2]*114)/1000.0; tg[(size_t)y*tw+x]=g; tmean+=g; }
    tmean/=tn; double tvar=0; for(size_t i=0;i<tn;i++){ tg[i]-=tmean; tvar+=tg[i]*tg[i]; } double tnorm=sqrt(tvar);
    unsigned char *dst=img_create(L,rw,rh);
    if(!dst){ free(tg); lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.match_template_map: hết bộ nhớ"); return 2; }
    const unsigned char *sp=im->rgba;
    for(int ry=0;ry<rh;ry++) for(int rx=0;rx<rw;rx++){
        double smean=0; for(int y=0;y<th;y++) for(int x=0;x<tw;x++){ const unsigned char *p=sp+((size_t)(ry+y)*w+(rx+x))*4; smean+=(p[0]*299+p[1]*587+p[2]*114)/1000.0; } smean/=tn;
        double num=0,svar=0; for(int y=0;y<th;y++) for(int x=0;x<tw;x++){ const unsigned char *p=sp+((size_t)(ry+y)*w+(rx+x))*4; double g=(p[0]*299+p[1]*587+p[2]*114)/1000.0 - smean; num+=g*tg[(size_t)y*tw+x]; svar+=g*g; }
        double denom=tnorm*sqrt(svar); double ncc=(denom<1e-9)?0.0:(num/denom); /* [-1,1] */
        int v=(int)((ncc*0.5+0.5)*255.0+0.5); v=cvx_clampi(v,0,255);
        unsigned char *d=dst+((size_t)ry*rw+rx)*4; d[0]=d[1]=d[2]=(unsigned char)v; d[3]=255;
    }
    free(tg); return 1;
}
static int l_cv_warp_perspective(lua_State *L){ /* cv.warp_perspective(img,M,out_w,out_h) M={h11..h33} 3x3 THUẬN (row-major) → ảnh mới (map ngược + bilinear) */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L); luaL_checktype(L,2,LUA_TTABLE);
    double m[9]; for(int i=0;i<9;i++){ lua_rawgeti(L,2,i+1); m[i]=lua_tonumber(L,-1); lua_pop(L,1); }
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
    int w=im->w,h=im->h; unsigned char *dst=img_create(L,(int)ow,(int)oh);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv.warp_perspective: hết bộ nhớ"); return 2; }
    memset(dst,0,(size_t)ow*oh*4);
    for(int y=0;y<oh;y++) for(int x=0;x<ow;x++){
        double sw=iv[6]*x+iv[7]*y+iv[8];
        if(fabs(sw)<1e-12) continue;
        double sx=(iv[0]*x+iv[1]*y+iv[2])/sw, sy=(iv[3]*x+iv[4]*y+iv[5])/sw;
        if(sx<0||sy<0||sx>w-1||sy>h-1) continue;
        cvx_sample_bilinear(im->rgba,w,h,sx,sy,dst+((size_t)y*ow+x)*4);
    }
    return 1;
}
/* erode/dilate rect: lọc min/max theo từng kênh RGB (giữ alpha tâm). ksize lẻ [1,99]. */
static int cvx_morph_rect(lua_State *L, int dilate){
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    int ksize=(int)luaL_optinteger(L,2,3);
    if(ksize<1||ksize>99||(ksize%2)==0){ lua_pushnil(L); lua_pushstring(L,"cv: ksize phải lẻ trong [1,99]"); return 2; }
    int w=im->w,h=im->h,r=ksize/2; const unsigned char *s=im->rgba;
    unsigned char *dst=img_create(L,w,h);
    if(!dst){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"cv: hết bộ nhớ"); return 2; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        int best[3]; best[0]=best[1]=best[2]= dilate?0:255;
        for(int dy=-r;dy<=r;dy++){ int yy=cvx_clampi(y+dy,0,h-1);
            for(int dx=-r;dx<=r;dx++){ int xx=cvx_clampi(x+dx,0,w-1); const unsigned char *p=s+((size_t)yy*w+xx)*4;
                for(int c=0;c<3;c++){ if(dilate){ if(p[c]>best[c])best[c]=p[c]; } else { if(p[c]<best[c])best[c]=p[c]; } } } }
        unsigned char *d=dst+((size_t)y*w+x)*4; d[0]=(unsigned char)best[0]; d[1]=(unsigned char)best[1]; d[2]=(unsigned char)best[2];
        d[3]=s[((size_t)y*w+x)*4+3];
    }
    return 1;
}
static int l_cv_erode(lua_State *L){ return cvx_morph_rect(L,0); }   /* cv.erode(img[,ksize=3]) */
static int l_cv_dilate(lua_State *L){ return cvx_morph_rect(L,1); }  /* cv.dilate(img[,ksize=3]) */
static int l_cv_hough_circles(lua_State *L){ /* cv.hough_circles(img,min_r,max_r,threshold[,r_step=1]) → {{x=,y=,r=,votes=},...} (1-based; cạnh=lum>=128) */
    Img *im=check_img(L,1); if(!im->rgba) return cv_freed_err(L);
    int min_r=(int)luaL_checkinteger(L,2), max_r=(int)luaL_checkinteger(L,3), thresh=(int)luaL_checkinteger(L,4);
    int r_step=(int)luaL_optinteger(L,5,1);
    if(min_r<1||max_r<min_r||r_step<1){ lua_pushnil(L); lua_pushstring(L,"cv.hough_circles: bán kính không hợp lệ"); return 2; }
    int w=im->w,h=im->h; int nr=(max_r-min_r)/r_step+1;
    if((long)w*h*nr > 12000000L){ lua_pushnil(L); lua_pushstring(L,"cv.hough_circles: không gian tích luỹ quá lớn"); return 2; }
    int *acc=(int*)calloc((size_t)w*h*nr,sizeof(int));
    if(!acc){ lua_pushnil(L); lua_pushstring(L,"cv.hough_circles: hết bộ nhớ"); return 2; }
    const unsigned char *s=im->rgba;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        int lum=(s[((size_t)y*w+x)*4]*299+s[((size_t)y*w+x)*4+1]*587+s[((size_t)y*w+x)*4+2]*114)/1000;
        if(lum<128) continue;
        for(int ri=0;ri<nr;ri++){ int r=min_r+ri*r_step; int steps=(int)(2*M_PI*r); if(steps<8)steps=8;
            for(int t=0;t<steps;t++){ double th=(2*M_PI*t)/steps; int a=(int)(x-r*cos(th)+0.5), b=(int)(y-r*sin(th)+0.5);
                if(a<0||a>=w||b<0||b>=h) continue;
                acc[((size_t)b*w+a)*nr+ri]++; } }
    }
    lua_newtable(L); int found=0;
    for(int b=0;b<h;b++) for(int a=0;a<w;a++) for(int ri=0;ri<nr;ri++){ int v=acc[((size_t)b*w+a)*nr+ri];
        if(v>=thresh){ lua_newtable(L);
            lua_pushinteger(L,a+1); lua_setfield(L,-2,"x"); lua_pushinteger(L,b+1); lua_setfield(L,-2,"y");
            lua_pushinteger(L,min_r+ri*r_step); lua_setfield(L,-2,"r"); lua_pushinteger(L,v); lua_setfield(L,-2,"votes");
            lua_rawseti(L,-2,++found); } }
    free(acc); return 1;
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
static int l_utils_gen_uuid(lua_State *L){   /* UUID v4 (RFC 4122) dạng chuỗi 36 ký tự */
    unsigned char b[16];
    moc_host_random(b,sizeof b);
    b[6] = (unsigned char)((b[6] & 0x0f) | 0x40);   /* version 4 */
    b[8] = (unsigned char)((b[8] & 0x3f) | 0x80);   /* variant 10x */
    static const char *hex = "0123456789abcdef";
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
    if(ar->event == LUA_HOOKCALL && (g_ctl_req || moc_host_should_stop())){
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
    pause_point(L);
}

/* ---------- tính năng host iOS (qr/contacts/camera/photos/webview) — WEAK, degrade gọn ---------- */
static int l_utils_qr_encode(lua_State *L){
    const char *txt = luaL_checkstring(L,1);
    lua_Integer scale = luaL_optinteger(L,2,6);
    if(scale < 1 || scale > 64){ lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: scale phải 1..64"); return 2; }
    if(!moc_host_qr_encode){ lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: không khả dụng (chỉ iOS/CoreImage)"); return 2; }
    Img *im = (Img*)lua_newuserdatauv(L, sizeof(Img), 0);
    im->w=0; im->h=0; im->rgba=NULL; im->accounted=0;
    luaL_setmetatable(L, IMG_MT);
    int w=0,h=0; unsigned char *rgba=NULL;
    if(moc_host_qr_encode(txt,(int)scale,&w,&h,&rgba) || !rgba){ lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: tạo mã QR thất bại"); return 2; }
    if(w<=0 || h<=0){ free(rgba); lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: kích thước không hợp lệ"); return 2; }
    size_t n=(size_t)w*(size_t)h*4u;
    if(g_img_native_bytes + n > IMG_RUN_BUDGET){ free(rgba); lua_pushnil(L); lua_pushstring(L,"utils.qr_encode: vượt ngân sách ảnh"); return 2; }
    im->w=w; im->h=h; im->rgba=rgba; im->accounted=n; g_img_native_bytes += n;
    return 1;
}
static int l_utils_add_contacts(lua_State *L){
    const char *name = luaL_checkstring(L,1);
    const char *phone = luaL_optstring(L,2,"");
    { int g = perm_gate(L,"contacts","utils.add_contacts"); if(g) return g; }   /* Permission Manager: chặn sớm nếu bị từ chối */
    if(!moc_host_contacts_add){ lua_pushnil(L); lua_pushstring(L,"utils.add_contacts: không khả dụng (chỉ iOS, cần quyền Contacts)"); return 2; }
    char err[256]; err[0]=0;
    if(moc_host_contacts_add(name,phone,err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"utils.add_contacts: thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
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
    if(moc_host_video_to_album(path,err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"utils.video_to_album: thất bại"); return 2; }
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
    if(op==2){ s = luaL_checkstring(L,2); }                        /* eval(js) */
    else if(op==3){ a=luaL_checknumber(L,2); b=luaL_checknumber(L,3); c=luaL_checknumber(L,4); d=luaL_checknumber(L,5); } /* frame */
    /* buffer riêng cho mỗi lần eval (không dùng static chung) */
    char *buf = NULL; size_t bufcap = 0;
    if(op==2){ bufcap = 65536; buf = (char*)malloc(bufcap); if(!buf){ lua_pushnil(L); lua_pushstring(L,"webview.eval: hết bộ nhớ"); return 2; } buf[0]=0; }
    int rc = moc_host_webview(op,id,s,0,a,b,c,d, buf, bufcap, err,sizeof err);
    if(rc != 0){ free(buf); lua_pushnil(L); lua_pushstring(L, err[0]?err:"webview: thất bại"); return 2; }
    if(op==2){ lua_pushstring(L, buf); free(buf); return 1; }      /* eval -> kết quả JS */
    if(op==6) wv_forget(id);
    lua_pushboolean(L,1); return 1;
}
static int l_webview_eval(lua_State *L){ return l_webview_op(L,2); }
static int l_webview_frame(lua_State *L){ return l_webview_op(L,3); }
static int l_webview_hide(lua_State *L){ return l_webview_op(L,4); }
static int l_webview_destroy(lua_State *L){ return l_webview_op(L,6); }
static int l_webview_reveal(lua_State *L){ return l_webview_op(L,5); }   /* hiện lại sau hide (dùng nội bộ cho dạng bảng gốc) */

#include "HostExtras.h"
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
 "  local ARR = {__name = 'plist.array'}\n"
 "  plist.array_mt = ARR\n"
 "  local function isarr(t, n, cnt) local m = getmetatable(t) return cnt == n and (n > 0 or m == ARR or (m ~= nil and json and m == json.array_mt)) end\n"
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
 "  local function xesc(s) return (s:gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;')) end\n"
 "  local function xunesc(s)\n"
 "    s = s:gsub('&lt;','<'):gsub('&gt;','>'):gsub('&quot;','\\34'):gsub('&#39;','\\39'):gsub('&apos;','\\39')\n"
 "    return (s:gsub('&amp;','&'))\n"
 "  end\n"
 "  local function enc(v, out, depth, seen)\n"
 "    if depth > 64 then error('plist: lồng quá sâu') end\n"
 "    local wt = wtag(v)\n"
 "    if wt == 'data' then out[#out+1] = '<data>'..utils.base64_encode(v.val)..'</data>' return\n"
 "    elseif wt == 'date' then local d = v.val if type(d) == 'number' then d = os.date('!%Y-%m-%dT%H:%M:%SZ', math.floor(d + 978307200)) end out[#out+1] = '<date>'..xesc(d)..'</date>' return\n"
 "    elseif wt == 'uid' then out[#out+1] = '<dict><key>CF$UID</key><integer>'..tostring(v.val)..'</integer></dict>' return end\n"
 "    local t = type(v)\n"
 "    if t == 'boolean' then out[#out+1] = v and '<true/>' or '<false/>'\n"
 "    elseif t == 'number' then\n"
 "      if math.type(v) == 'integer' then out[#out+1] = '<integer>'..tostring(v)..'</integer>'\n"
 "      else out[#out+1] = '<real>'..string.format('%.17g', v)..'</real>' end\n"
 "    elseif t == 'string' then out[#out+1] = '<string>'..xesc(v)..'</string>'\n"
 "    elseif t == 'table' then\n"
 "      if seen[v] then error('plist: tham chiếu vòng') end\n"
 "      seen[v] = true\n"
 "      local n = #v\n"
 "      local cnt = 0\n"
 "      for _ in pairs(v) do cnt = cnt + 1 end\n"
 "      if isarr(v, n, cnt) then\n"
 "        out[#out+1] = '<array>'\n"
 "        for i = 1, n do enc(v[i], out, depth+1, seen) end\n"
 "        out[#out+1] = '</array>'\n"
 "      else\n"
 "        out[#out+1] = '<dict>'\n"
 "        local keys = {}\n"
 "        for k in pairs(v) do\n"
 "          if type(k) ~= 'string' then error('plist: khoá dict phải là chuỗi') end\n"
 "          keys[#keys+1] = k\n"
 "        end\n"
 "        table.sort(keys)\n"
 "        for _, k in ipairs(keys) do\n"
 "          out[#out+1] = '<key>'..xesc(k)..'</key>'\n"
 "          enc(v[k], out, depth+1, seen)\n"
 "        end\n"
 "        out[#out+1] = '</dict>'\n"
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
 "    local out = {'<?xml version=\\\"1.0\\\" encoding=\\\"UTF-8\\\"?>', '<plist version=\\\"1.0\\\">'}\n"
 "    local ok, err = pcall(enc, v, out, 0, {})\n"
 "    if not ok then return nil, err end\n"
 "    out[#out+1] = '</plist>'\n"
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
 "        local isz = 1 << (m % 16); pos = pos + 1; local cnt = rd(pos, isz); return cnt, pos + isz end\n"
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
 "    local parse\n"
 "    parse = function(idx, depth)\n"
 "      if depth > 64 then error('plist bin: lồng quá sâu') end\n"
 "      local pos = objOff(idx) + 1\n"
 "      local m = u8(pos); local hi = m // 16; local lo = m % 16\n"
 "      if hi == 0 then if lo == 0 then return nil elseif lo == 8 then return false elseif lo == 9 then return true else error('plist bin: marker 0x0'..lo) end\n"
 "      elseif hi == 1 then local sz = 1 << lo; if sz == 8 then return (string.unpack('>i8', s, pos+1)) else return rd(pos+1, sz) end\n"
 "      elseif hi == 2 then if lo == 2 then return (string.unpack('>f', s, pos+1)) elseif lo == 3 then return (string.unpack('>d', s, pos+1)) else error('plist bin: real size') end\n"
 "      elseif hi == 3 then if lo ~= 3 then error('plist bin: date marker sai') end local secs = string.unpack('>d', s, pos+1); if typed then return plist.date(secs) end return os.date('!%Y-%m-%dT%H:%M:%SZ', math.floor(secs + 978307200))\n"
 "      elseif hi == 4 then local c,p = sized(pos); if p+c-1 > n then error('plist bin: data ngoài biên') end local b = s:sub(p, p+c-1) if typed then return plist.data(b) end return b\n"
 "      elseif hi == 5 then local c,p = sized(pos); if p+c-1 > n then error('plist bin: ascii ngoài biên') end return s:sub(p, p+c-1)\n"
 "      elseif hi == 6 then local c,p = sized(pos); return utf16be(p, c)\n"
 "      elseif hi == 8 then local u = rd(pos+1, lo+1) if typed then return plist.uid(u) end return u\n"
 "      elseif hi == 10 then local c,p = sized(pos); local a = {} for i=0,c-1 do a[i+1] = parse(rd(p+i*refSize, refSize), depth+1) end return typed and setmetatable(a, ARR) or a\n"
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
 "    local function nexttag()\n"
 "      skipws()\n"
 "      while pos <= len do\n"
 "        local two = xml:sub(pos, pos+1)\n"
 "        if two == '<?' then local e = xml:find('?>', pos, true) if not e then return nil end pos = e + 2 skipws()\n"
 "        elseif xml:sub(pos, pos+3) == '<!--' then local e = xml:find('-->', pos, true) if not e then return nil end pos = e + 3 skipws()\n"
 "        elseif two == '<!' then local e = xml:find('>', pos, true) if not e then return nil end pos = e + 1 skipws()\n"
 "        else break end\n"
 "      end\n"
 "      if pos > len or xml:sub(pos, pos) ~= '<' then return nil end\n"
 "      local isclose = xml:sub(pos+1, pos+1) == '/'\n"
 "      local st = isclose and pos + 2 or pos + 1\n"
 "      local e = xml:find('>', st, true)\n"
 "      if not e then return nil end\n"
 "      local inner = xml:sub(st, e - 1)\n"
 "      local selfc = inner:sub(-1) == '/'\n"
 "      if selfc then inner = inner:sub(1, -2) end\n"
 "      local name = inner:match('^[ \\t\\r\\n]*([%a][%w_:]*)')\n"
 "      pos = e + 1\n"
 "      return name, selfc, isclose\n"
 "    end\n"
 "    local function readtext(tag)\n"
 "      local close = '</' .. tag .. '>'\n"
 "      local e = xml:find(close, pos, true)\n"
 "      if not e then error('plist: thiếu ' .. close) end\n"
 "      local txt = xml:sub(pos, e - 1)\n"
 "      pos = e + #close\n"
 "      return txt\n"
 "    end\n"
 "    local parse, parsev\n"
 "    parsev = function(tag, selfc, depth)\n"
 "      if depth > 64 then error('plist: lồng quá sâu') end\n"
 "      if selfc then\n"
 "        if tag == 'true' then return true elseif tag == 'false' then return false\n"
 "        elseif tag == 'string' then return '' elseif tag == 'array' then return typed and setmetatable({}, ARR) or {}\n"
 "        elseif tag == 'dict' then return {} elseif tag == 'data' then return ''\n"
 "        elseif tag == 'integer' then return 0 elseif tag == 'real' then return 0.0\n"
 "        else error('plist: thẻ không hỗ trợ <' .. tostring(tag) .. '/>') end\n"
 "      end\n"
 "      return parse(tag, depth)\n"
 "    end\n"
 "    parse = function(tag, depth)\n"
 "      if tag == 'string' then return xunesc(readtext('string'))\n"
 "      elseif tag == 'integer' then local raw = readtext('integer') local num = tonumber(raw) if not num then error('plist: integer sai: '..raw) end return math.tointeger(num) or num\n"
 "      elseif tag == 'real' then local raw = readtext('real') local num = tonumber(raw) if not num then error('plist: real sai: '..raw) end return num + 0.0\n"
 "      elseif tag == 'date' then local d = xunesc(readtext('date')) if typed then return plist.date(d) end return d\n"
 "      elseif tag == 'data' then local raw = readtext('data'):gsub('[ \\t\\r\\n]', '') local dec = utils.base64_decode(raw) or '' if typed then return plist.data(dec) end return dec\n"
 "      elseif tag == 'true' then readtext('true') return true\n"
 "      elseif tag == 'false' then readtext('false') return false\n"
 "      elseif tag == 'dict' then\n"
 "        local d = {}\n"
 "        while true do\n"
 "          local nm, sc, close = nexttag()\n"
 "          if not nm then error('plist: dict chưa đóng') end\n"
 "          if close then break end\n"
 "          if nm ~= 'key' then error('plist: chờ <key>, gặp <' .. nm .. '>') end\n"
 "          local key = xunesc(readtext('key'))\n"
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
 "          if close then break end\n"
 "          a[#a+1] = parsev(nm, sc, depth + 1)\n"
 "        end\n"
 "        return typed and setmetatable(a, ARR) or a\n"
 "      else error('plist: thẻ không hỗ trợ <' .. tostring(tag) .. '>') end\n"
 "    end\n"
 "    local nm, selfc = nexttag()\n"
 "    while nm and nm ~= 'plist' do nm, selfc = nexttag() end\n"
 "    if nm ~= 'plist' then return nil, 'plist.decode: thiếu <plist>' end\n"
 "    if selfc then return nil, 'plist.decode: <plist> rỗng' end\n"
 "    local vnm, vsc, vclose = nexttag()\n"
 "    if not vnm or vclose then return nil, 'plist.decode: không có phần tử gốc' end\n"
 "    local ok, val = pcall(parsev, vnm, vsc, 0)\n"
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
    dừng ở ký tự lạ đầu tiên; rỗng = 0; đoạn thiếu = 0; trả -1/0/1. */
 "function string.compare_version(a, b)\n"
 "  local function parts(v) local t={} for n in tostring(v or ''):match('^[%d%.%- ]*'):gmatch('%d+') do t[#t+1]=tonumber(n) end return t end\n"
 "  local pa, pb = parts(a), parts(b)\n"
 "  local m = math.max(#pa, #pb)\n"
 "  for i=1,m do local x=pa[i] or 0 local y=pb[i] or 0 if x~=y then return (x<y) and -1 or 1 end end\n"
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
 "  function proc_dict_run(code)\n"
 "    if type(code) ~= 'string' then error('proc_dict_run: cần chuỗi mã Lua', 2) end\n"
 "    local env = {}\n"
 "    for _, k in ipairs{'assert','error','getmetatable','ipairs','next','pairs','pcall','rawequal','rawget','rawlen','rawset','select','setmetatable',\n"
 "      'tonumber','tostring','type','xpcall','_VERSION','proc_put','proc_get','proc_take','proc_queue_push','proc_queue_pop','proc_queue_push_back',\n"
 "      'proc_queue_push_front','proc_queue_pop_front','proc_queue_pop_back','proc_queue_pop_value','proc_queue_count_value','proc_queue_clear',\n"
 "      'proc_queue_read','proc_queue_size'} do env[k] = _G[k] end\n"
 "    for _, k in ipairs{'table','string','math','utf8','bit32','json'} do local t = {} for n, v in pairs(_G[k] or {}) do t[n] = v end env[k] = setmetatable(t, getmetatable(_G[k])) end\n"
 "    env.os = {time = os.time, clock = os.clock} env.sys = {mtime = sys.mtime} env.utils = {gen_uuid = utils.gen_uuid}\n"
 "    env._G = env\n"
 "    local fn, err = L(code, '=proc_dict_run', 't', env) if not fn then return nil, err end\n"
 "    local ok, r = call(fn) if not ok then return nil, tostring(r) end\n"
 "    if r == nil then return '' end return tostring(r) end end\n";

static const char *PRELUDE =
 "sys.mtime = sys.mtime or sys.tick\n"
 /* Runtime gốc là Lua 5.3: unpack toàn cục (hàm toán 5.3 đăng ký bằng C — xem mathcompat). */
 "unpack = unpack or table.unpack\n"
 /* Chỉ nạp mã VĂN BẢN: bytecode Lua không được kiểm chứng (có thể làm sập VM) — load/loadfile/dofile ép mode 't'. */
 "do local _load, _loadfile = load, loadfile\n"
 "  function load(chunk, name, mode, ...) if select('#',...)>0 then return _load(chunk, name, 't', ...) end return _load(chunk, name, 't') end\n"
 "  if _loadfile then\n"
 "    function loadfile(fn, mode, ...) if select('#',...)>0 then return _loadfile(fn, 't', ...) end return _loadfile(fn, 't') end\n"
 "    function dofile(fn) local f, e = loadfile(fn) if not f then error(e, 2) end return f() end\n"
 "  end\n"
 "end\n" "function sys.sleep(s)\n"
 "  assert(type(s)=='number' and s>=0 and s<=math.maxinteger/1000, 'invalid seconds')\n"
 "  return sys.msleep(math.ceil(s*1000.0))\n"
 "end\n"
  /* touch.on(x, y) -> object chạm (snippet gốc: touch.on(x0, y0):move(x1, y1):off()).
    Tự cấp ngón rảnh 1..28; :move nội suy theo step_len (px, mặc định 10) / step_delay (ms, mặc định 5);
    :press(ms) giữ tại chỗ; :msleep(ms); :off([x, y]) nhả. Mặc định bước/độ trễ = của XtouchPR (gốc CHƯA XÁC MINH).
    HID lỗi: touch.on trả nil, err; method raise lỗi (không giả thành công). */
 "do local TMT = {} TMT.__index = TMT local busy = {} local isdown = touch._down touch._down = nil\n"
 "  function touch.on(x, y)\n"
 "    local f for i=1,28 do if not busy[i] and not isdown(i) then f=i break end end\n"
 "    if not f then return nil, 'touch.on: hết ngón rảnh (tối đa 28 object chạm cùng lúc)' end\n"
 "    local ok, e = touch.down(f, x, y) if not ok then return nil, e end\n"
 "    busy[f] = true return setmetatable({_f=f, _x=x, _y=y, _sl=10, _sd=5}, TMT) end\n"
 "  local function live(self) if self._off then error('touch object: đã off', 3) end end\n"
 "  function TMT:step_len(n) n = tonumber(n) if not n or n < 0 then error('step_len: số >= 0', 2) end self._sl = n return self end\n"
 "  function TMT:step_delay(ms) ms = tonumber(ms) if not ms or ms < 0 then error('step_delay: số >= 0', 2) end self._sd = ms return self end\n"
 "  function TMT:msleep(ms) sys.msleep(math.tointeger(ms) or math.floor(tonumber(ms) or 0)) return self end\n"
 "  function TMT:move(x, y) live(self)\n"
 "    local dx, dy = x - self._x, y - self._y local dist = math.sqrt(dx*dx + dy*dy)\n"
 "    local steps = (self._sl > 0 and dist > 0) and math.max(1, math.ceil(dist / self._sl)) or 1\n"
 "    for i = 1, steps do\n"
 "      local ok, e = touch.move(self._f, self._x + dx*i/steps, self._y + dy*i/steps) if not ok then error(e, 2) end\n"
 "      if self._sd > 0 and i < steps then sys.msleep(math.floor(self._sd)) end end\n"
 "    self._x, self._y = x, y return self end\n"
 "  function TMT:press(ms) live(self) local ok, e = touch.move(self._f, self._x, self._y) if not ok then error(e, 2) end\n"
 "    if ms then sys.msleep(math.floor(tonumber(ms) or 0)) end return self end\n"
 "  function TMT:off(x, y) live(self) if x and y then self:move(x, y) end\n"
 "    local ok, e = touch.up(self._f, self._x, self._y) busy[self._f] = nil self._off = true\n"
 "    if not ok then error(e, 2) end return self end\n"
 /* touch.tap / touch.swipe giữ NGÓN RIÊNG suốt cử chỉ (down/move/up cùng một ngón) — scheduler chạy cử chỉ khác
    trong sys.msleep không làm lệch ngón (review Codex R3-02). Ngón rảnh 1..31 theo trạng thái HID đang giữ. */
 "  local function freef() for i=1,31 do if not busy[i] and not isdown(i) then return i end end end\n"
 "  function touch.tap(x,y,ms) local f = freef() if not f then return nil, 'touch.tap: không còn ngón rảnh' end\n"
 "    local ok,e=touch.down(f,x,y) if not ok then return nil,e end\n"
 "    sys.msleep(ms or 30) return touch.up(f,x,y) end\n"
 "  function touch.swipe(x1,y1,x2,y2,ms,steps) ms=math.floor(tonumber(ms) or 300) steps=math.max(1, math.floor(tonumber(steps) or 20))\n"
 "    local f = freef() if not f then return nil, 'touch.swipe: không còn ngón rảnh' end\n"
 "    local ok,e=touch.down(f,x1,y1) if not ok then return nil,e end\n"
 "    for i=1,steps do local t=i/steps ok,e=touch.move(f, x1+(x2-x1)*t, y1+(y2-y1)*t) if not ok then touch.up(f,x1,y1) return nil,e end sys.msleep(ms//steps) end\n"
 "    return touch.up(f,x2,y2) end\n"
 "  touch.drag = touch.swipe\n"
 "end\n" "function key.press(a,b,c)\n"   /* gốc: key.press(tên[,ms]) hoặc key.press(page, usage[,ms]) */
 "  if type(a)=='number' then local ok,e=key.down(a,b) if not ok then return nil,e end\n"
 "    sys.msleep(c or 30) return key.up(a,b) end\n"
 "  local ok,e=key.down(a) if not ok then return nil,e end\n"
 "  sys.msleep(b or 30) return key.up(a) end\n"
 "function screen.wait_color(r,g,b,tol,timeout) tol=tol or 0 timeout=timeout or 5000\n"
 "  local t0=sys.tick()\n"
 "  while true do local x,y=screen.find_color(r,g,b,tol) if x then return x,y end\n"
 "    if sys.tick()-t0>=timeout then return nil end sys.msleep(50) end end\n"
 /* webview dạng bảng GỐC (showUI.lua): webview.show{html|url, x, y, width, height (PIXEL), alpha, id, ...} — tạo mới
    khi có html/url (thay webview cùng id), chỉ khung -> đổi khung / ẩn khi width|height|alpha = 0; webview.destroy()/hide()/eval(js)
    không id = id mặc định 0. Toạ độ pixel -> point (chia screen.scale_factor). corner_radius/animation_duration/rotate: CHƯA hỗ trợ (bỏ qua).
    Dạng XtouchPR cũ (show(nội_dung, is_html, x, y, w, h) -> id host; eval/frame/hide/destroy(id_host, ...)) giữ nguyên. */
 "do local _show, _eval, _frame, _hide, _destroy, _reveal = webview.show, webview.eval, webview.frame, webview.hide, webview.destroy, webview._reveal\n"
 /* MỘT bảng id duy nhất cho cả 2 dạng (review Codex R3-06): id -> {id=id host, hidden}. Dạng cũ show() trả id host
    nếu chưa ai dùng, trùng id dạng bảng -> id rảnh kế tiếp (id là handle mờ). destroy/hide/eval/frame đều tra bảng này. */
 "  local views = {} webview._reveal = nil\n"
 "  local function sc() local s = screen.scale_factor and screen.scale_factor() return (type(s)=='number' and s>0) and s or 1 end\n"
 "  local function nokey(id) return nil, 'webview: id không tồn tại: ' .. tostring(id) end\n"
 "  function webview.show(a, ...)\n"
 "    if type(a) ~= 'table' then local hid, e = _show(a, ...) if not hid then return nil, e end\n"
 "      local k = hid while views[k] ~= nil do k = k + 1 end views[k] = {id=hid, hidden=false} return k end\n"
 "    local key = a.id or 0 local k = sc()\n"
 "    local x, y, w, h = (tonumber(a.x) or 0)/k, (tonumber(a.y) or 0)/k, (tonumber(a.width) or 0)/k, (tonumber(a.height) or 0)/k\n"
 "    local invisible = w <= 0 or h <= 0 or (a.alpha ~= nil and tonumber(a.alpha) ~= nil and tonumber(a.alpha) <= 0)\n"
 "    local content, is_html = a.html, true\n"
 "    if content == nil and a.url ~= nil then content, is_html = a.url, false end\n"
 "    local v = views[key]\n"
 "    if content ~= nil then\n"
 "      if v then _destroy(v.id) views[key] = nil end\n"
 "      local id, e = _show(tostring(content), is_html, x, y, w > 0 and w or 1, h > 0 and h or 1) if not id then return nil, e end\n"
 "      views[key] = {id=id, hidden=false} if invisible then _hide(id) views[key].hidden = true end\n"
 "      return true end\n"
 "    if not v then return true end\n"
 "    if invisible then if not v.hidden then local ok, e = _hide(v.id) if not ok then return nil, e end v.hidden = true end return true end\n"
 "    local ok, e = _frame(v.id, x, y, w, h) if not ok then return nil, e end\n"
 "    if v.hidden then ok, e = _reveal(v.id) if not ok then return nil, e end v.hidden = false end\n"
 "    return true end\n"
 "  function webview.destroy(id) local key = id == nil and 0 or id local v = views[key]\n"
 "    if not v then if id == nil then return true end return nokey(id) end\n"
 "    views[key] = nil return _destroy(v.id) end\n"
 "  function webview.hide(id) local key = id == nil and 0 or id local v = views[key]\n"
 "    if not v then if id == nil then return true end return nokey(id) end\n"
 "    local ok, e = _hide(v.id) if ok then v.hidden = true end return ok, e end\n"
 "  function webview.frame(id, x, y, w, h) local v = views[id] if not v then return nokey(id) end return _frame(v.id, x, y, w, h) end\n"
 "  function webview.eval(a, b)\n"
 "    local id, js if type(a) == 'string' then js, id = a, b else id, js = a, b end\n"
 "    local v = views[id == nil and 0 or id]\n"
 "    if not v then if id == nil then return nil, 'webview.eval: chưa có webview' end return nokey(id) end\n"
 "    return _eval(v.id, js) end\n"
 "end\n"
 "function screen.tap_color(r,g,b,tol) local x,y=screen.find_color(r,g,b,tol)\n"
 "  if x then local ok,e=touch.tap(x,y) if not ok then return nil,e end return true,x,y end return false end\n"
 "screen.get_color_rgb = screen.color\n"   /* alias tên gốc: trả r,g,b (0..255) */
 /* clear.pasteboard: tương đương CHÍNH THỨC của bản gốc (xoá pasteboard chung), hợp sandbox iOS,
    dùng UIPasteboard.general.items=[] qua clipboard.clear. KHÔNG phải PLATFORM-UNSUPPORTED. */
 "clear = clear or {}\n"
 "clear.pasteboard = clipboard.clear\n"
 /* http.get/post/put/delete/head: C (chữ ký gốc, xem http_orig_*). KHÔNG làm http.lua (chạy mã tải về = rủi ro bảo mật). */
 /* ftp dạng URL GỐC (sz.lua): ftp.download("ftp://[user[:pass]@]host[:port]/path", local[, timeout])
    · ftp.upload(local, "ftp://[user[:pass]@]host[:port]/dir"[, timeout]) -> ghép tên tệp vào thư mục.
    Dạng bảng / vị trí XtouchPR giữ nguyên. Trả true | nil, err. */
 "do local _dl, _ul = ftp.download, ftp.upload\n"
 "  local function dec(s) return s and (s:gsub('%%(%x%x)', function(h) return string.char(tonumber(h,16)) end)) end\n"
 "  local function parse(u)\n"
 "    local rest = u:match('^[Ff][Tt][Pp]://(.*)$') if not rest then return nil end\n"
 "    local user, pass\n"
 "    local auth, tail = rest:match('^([^@/]*)@(.*)$')\n"
 "    if auth then rest = tail user, pass = auth:match('^([^:]*):?(.*)$') if pass == '' then pass = nil end end\n"
 "    local hp, path = rest:match('^([^/]*)(/.*)$') if not hp then hp, path = rest, '/' end\n"
 "    local host, port = hp:match('^(.-):(%d+)$') if not host then host = hp end\n"
 "    if host == '' then return nil end\n"
 "    return {host=host, port=tonumber(port), user=dec(user), pass=dec(pass), path=dec(path)} end\n"
 "  function ftp.download(a, b, c, ...)\n"
 "    if type(a)=='string' and a:match('^[Ff][Tt][Pp]://') then\n"
 "      local p = parse(a) if not p or p.path=='/' or p.path:sub(-1)=='/' then return nil, 'ftp.download: URL ftp:// không hợp lệ (thiếu host/tệp)' end\n"
 "      if type(b)~='string' or b=='' then return nil, 'ftp.download: thiếu đường dẫn tệp cục bộ' end\n"
 "      return _dl({host=p.host, port=p.port, user=p.user, pass=p.pass, remote=p.path, ['local']=b, timeout=tonumber(c)}) end\n"
 "    return _dl(a, b, c, ...) end\n"
 "  function ftp.upload(a, b, c, ...)\n"
 "    if type(b)=='string' and b:match('^[Ff][Tt][Pp]://') then\n"
 "      local p = parse(b) if not p then return nil, 'ftp.upload: URL ftp:// không hợp lệ' end\n"
 "      if type(a)~='string' or a=='' then return nil, 'ftp.upload: thiếu tệp cục bộ' end\n"
 "      local dir = p.path if dir:sub(-1)~='/' then dir = dir..'/' end\n"
 "      local name = a:match('([^/]+)$') if not name then return nil, 'ftp.upload: tên tệp cục bộ không hợp lệ' end\n"
 "      return _ul({host=p.host, port=p.port, user=p.user, pass=p.pass, remote=dir..name, ['local']=a, timeout=tonumber(c)}) end\n"
 "    return _ul(a, b, c, ...) end\n"
 "end\n"

 /* print GỐC: ghi log + gom vào bộ đệm; print.out() trả toàn bộ nội dung đã print trong lần chạy (gốc: trả kết quả cho OpenAPI).
    Bộ đệm chặn 1 MiB (giữ phần CUỐI). */
    /* FIFO chỉ số đầu/cuối (bỏ dòng cũ O(1), không table.remove dịch mảng); một dòng > 1 MiB giữ 1 MiB CUỐI. */
 "do local buf, head, tail, size, CAP = {}, 1, 0, 0, 1048576\n"
 "  local function emit(...) local n=select('#',...) local t={...} for i=1,n do t[i]=tostring(t[i]) end\n"
 "    local s=table.concat(t,'\\t',1,n) sys.log(s) local line=s..'\\n'\n"
 "    if #line>CAP then line=line:sub(-CAP) end\n"
 "    tail=tail+1 buf[tail]=line size=size+#line\n"
 "    while size>CAP do size=size-#buf[head] buf[head]=nil head=head+1 end end\n"
 "  print = setmetatable({out=function() return table.concat(buf,'',head,tail) end},\n"
 "    {__call=function(_, ...) return emit(...) end})\n"
 "end\n"
 /* nLog gốc gửi log tới máy chủ NLog trong LAN; XtouchPR ghi log cục bộ (không gửi mạng). */
 "function nLog(...) local t={...} for i=1,select('#',...) do t[i]=tostring(t[i]) end sys.log('[nLog] '..table.concat(t,' ')) return true end\n"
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
 "function string.to_hex(s) return utils.hex_encode(s) end\n"
 "function string.from_hex(s) return utils.hex_decode(s) end\n"
 "function string.md5(s) return utils.md5(s) end\n"
 "function string.sha1(s) return utils.sha1(s) end\n"
 "function string.base64_encode(s) return utils.base64_encode(s) end\n"
 "function string.base64_decode(s) return utils.base64_decode(s) end\n"
 "function string.ltrim(s) return (s:gsub('^%s*','')) end\n"
 "function string.rtrim(s) return s:sub(1,s:match('^.*()%S') or 0) end\n"
 "function string.starts_with(s,p) return s:sub(1,#p)==p end\n"
 "function string.ends_with(s,p) return p=='' or s:sub(-#p)==p end\n"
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
 "string.starts = string.starts_with\n"
 "string.ends = string.ends_with\n"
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
 /* ---- API gốc bổ sung (phát hiện qua kiểm toán call-site 141 script gốc) ---- */
 /* encode_uri_component: giống JS encodeURIComponent — giữ A-Za-z0-9 và -_.!~*'() ; còn lại %XX (UTF-8 byte, hoa). */
 "function string.encode_uri_component(s)\n"
 "  return (tostring(s):gsub(\"[^%w%-_%.!~%*'%(%)]\", function(c) return string.format('%%%02X', string.byte(c)) end))\n"
 "end\n"
 /* random: chuỗi ngẫu nhiên gồm n ký tự lấy từ charset (mặc định [A-Za-z0-9]); n<0 -> ''. */
 "function string.random(charset, n)\n"
 "  charset = charset or 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'\n"
 "  n = math.floor(tonumber(n) or 1) local len = #charset\n"
 "  if n < 0 or len == 0 then return '' end\n"
 "  local out = {} for i=1,n do local k = math.random(1, len) out[i] = charset:sub(k,k) end\n"
 "  return table.concat(out)\n"
 "end\n"
 /* table.deep_copy: sao chép sâu (xử lý chia sẻ + vòng qua bảng seen); hàm/userdata giữ tham chiếu. */
 "function table.deep_copy(t)\n"
 "  local seen = {}\n"
 "  local function cp(x)\n"
 "    if type(x) ~= 'table' then return x end\n"
 "    if seen[x] then return seen[x] end\n"
 "    local r = {} seen[x] = r\n"
 "    for k,v in next, x do r[cp(k)] = cp(v) end\n"
 "    return r end\n"
 "  return cp(t)\n"
 "end\n"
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
 /* table.deep_dump: tuần tự hoá bảng -> chuỗi Lua 'return {...}' (đọc lại bằng table.load_string).
    compact=true -> 1 dòng. Semantics Moc (KHÔNG khẳng định byte-parity bản gốc); bảo đảm round-trip. */
 "function table.deep_dump(t, compact)\n"
 "  local seen = {}\n"
 "  local nl = compact and '' or '\\n'\n"
 "  local function ind(d) return compact and '' or string.rep('  ', d) end\n"
 "  local function ser(v, d)\n"
 "    local tv = type(v)\n"
 "    if tv == 'nil' then return 'nil'\n"
 "    elseif tv == 'number' then if math.type(v)=='integer' then return tostring(v) else return string.format('%.17g', v) end\n"
 "    elseif tv == 'boolean' then return tostring(v)\n"
 "    elseif tv == 'string' then return string.format('%q', v)\n"
 "    elseif tv == 'table' then\n"
 "      if seen[v] then error('table.deep_dump: tham chiếu vòng') end\n"
 "      seen[v] = true\n"
 "      local parts = {} local n = #v\n"
 "      for i=1,n do parts[#parts+1] = ind(d+1)..ser(v[i], d+1) end\n"
 "      local keys = {}\n"
 "      for k in next, v do\n"
 "        if not (type(k)=='number' and math.type(k)=='integer' and k>=1 and k<=n) then keys[#keys+1]=k end\n"
 "      end\n"
 "      table.sort(keys, function(x,y) return tostring(x) < tostring(y) end)\n"
 "      for _,k in ipairs(keys) do\n"
 "        local kt = type(k) local ks\n"
 "        if kt=='string' then ks = '['..string.format('%q', k)..']'\n"
 "        elseif kt=='number' then ks = '['..(math.type(k)=='integer' and tostring(k) or string.format('%.17g', k))..']'\n"
 "        elseif kt=='boolean' then ks = '['..tostring(k)..']'\n"
 "        else error('table.deep_dump: khoá không hỗ trợ kiểu '..kt) end\n"
 "        parts[#parts+1] = ind(d+1)..ks..'='..ser(v[k], d+1)\n"
 "      end\n"
 "      seen[v] = nil\n"
 "      if #parts==0 then return '{}' end\n"
 "      return '{'..nl..table.concat(parts, ','..nl)..nl..ind(d)..'}'\n"
 "    else error('table.deep_dump: không hỗ trợ kiểu '..tv) end\n"
 "  end\n"
 "  return 'return '..ser(t, 0)\n"
 "end\n"
 /* table.load_string: nạp lại chuỗi do deep_dump sinh ra. load mode 't' + ENV RỖNG {} -> sandbox:
    không truy cập global, không gọi được hàm (chống thực thi mã tuỳ ý). Lỗi -> nil,err. */
 "function table.load_string(s)\n"
 "  if type(s) ~= 'string' then return nil, 'table.load_string: cần chuỗi' end\n"
 "  local f, err = load(s, '=table.load_string', 't', {})\n"
 "  if not f then return nil, err end\n"
 "  local ok, res = pcall(f)\n"
 "  if not ok then return nil, res end\n"
 "  return res\n"
 "end\n"
 /* table.show: in (sys.log) và trả chuỗi dump có nhãn 'name = {...}'. */
 "function table.show(t, name)\n"
 "  local body = (table.deep_dump(t)):gsub('^return ', '')\n"
 "  local s = (name and (tostring(name)..' = ') or '')..body\n"
 "  sys.log(s) return s\n"
 "end\n"
 /* file line-ops (parity XXTouch) — dựng trên file.read/write (đã test).
    Mô hình GIỮ separator THEO TỪNG DÒNG (CRLF/LF/none) để sửa 1 dòng không đụng dòng khác;
    chỉ nhận chỉ số nguyên; trả nil,err khi lỗi. */
 "local function _moc_split(s)\n"                             /* -> lines[], seps[] (sep theo từng dòng; '' chỉ ở dòng cuối chưa kết newline) */
 "  local lines,seps={},{} local i,n=1,#s\n"
 "  while i<=n do local a=s:find('\\n',i,true)\n"
 "    if not a then lines[#lines+1]=s:sub(i) seps[#seps+1]='' i=n+1\n"
 "    else local e=a-1 local sep='\\n' if e>=i and s:sub(e,e)=='\\r' then e=e-1 sep='\\r\\n' end\n"
 "      lines[#lines+1]=s:sub(i,e) seps[#seps+1]=sep i=a+1 end end\n"
 "  return lines,seps end\n"
 "local function _moc_dnl(seps) for _,v in ipairs(seps) do if v~='' then return v end end return '\\n' end\n"
 "local function _moc_join(lines,seps)\n"
 "  local n=#lines if n==0 then return '' end local p={}\n"
 "  for i=1,n do p[#p+1]=lines[i] p[#p+1]=seps[i] or '' end\n"
 "  if lines[n]=='' and (seps[n]==nil or seps[n]=='') then p[#p+1]=_moc_dnl(seps) end\n"  /* dòng rỗng cuối: thêm sep để đọc lại không mất dòng */
 "  return table.concat(p) end\n"
 "local function _moc_meta(path) local s=file.read(path) if not s then return nil end return _moc_split(s) end\n"
 "local function _moc_isidx(n,hi) return type(n)=='number' and n%1==0 and n>=1 and n<=hi end\n"
 "function file.get_lines(path) local l=_moc_meta(path) return l end\n"
 "function file.line_count(path) local l=_moc_meta(path) if not l then return nil end return #l end\n"
 "function file.get_line(path,n) local l=_moc_meta(path) if not l then return nil end return l[n] end\n"
 "function file.set_line(path,n,text) local l,sp=_moc_meta(path) if not l then return nil,'không đọc được tệp' end if not _moc_isidx(n,#l) then return nil,'chỉ số dòng không hợp lệ' end l[n]=tostring(text) return file.write(path,_moc_join(l,sp)) end\n"
 "function file.insert_line(path,n,text) local l,sp=_moc_meta(path) local created=false\n"
 "  if not l then if file.exists(path) then return nil,'không đọc được tệp' end l,sp={},{} created=true end\n"  /* created: tệp THỰC SỰ chưa tồn tại (khác tệp rỗng sẵn) */
 "  if text==nil then text=n n=#l+1 end\n"
 "  if not _moc_isidx(n,#l+1) then return nil,'chỉ số dòng không hợp lệ' end\n"
 "  local dnl=_moc_dnl(sp)\n"
 "  if n==#l+1 then\n"                                        /* chèn cuối */
 "    if #l==0 then l[1]=tostring(text) sp[1]=(created and dnl or '')\n"          /* tệp mới -> kết newline; tệp rỗng sẵn -> giữ không-newline */
 "    elseif sp[#l]=='' then sp[#l]=dnl l[#l+1]=tostring(text) sp[#l]=''\n"       /* dòng cuối cũ chưa kết newline -> GIỮ không-newline-cuối */
 "    else l[#l+1]=tostring(text) sp[#l]=dnl end\n"
 "  else table.insert(l,n,tostring(text)) table.insert(sp,n,dnl) end\n"
 "  return file.write(path,_moc_join(l,sp)) end\n"
 "function file.remove_line(path,n) local l,sp=_moc_meta(path) if not l then return nil,'không đọc được tệp' end if not _moc_isidx(n,#l) then return nil,'chỉ số dòng không hợp lệ' end\n"
 "  local wasLast=(n==#l) local rsep=sp[n] table.remove(l,n) table.remove(sp,n)\n"
 "  if wasLast and #l>0 and rsep=='' then sp[#l]='' end\n"    /* chỉ khi dòng cuối cũ CHƯA kết newline -> dòng cuối mới cũng không kết; còn lại GIỮ sep gốc của dòng sống sót */
 "  return file.write(path,_moc_join(l,sp)) end\n"
 /* file.set_lines/insert_lines — tên gốc XXTouch (dạng bó). NGUYÊN TỬ: kiểm tra toàn bộ
    kiểu+phạm vi TRƯỚC khi sửa, thao tác trên bảng dòng trong bộ nhớ, ghi MỘT lần
    (tránh ghi dở nếu một dòng ngoài phạm vi). Giữ nguyên ngữ nghĩa sep của set_line/insert_line. */
 "function file.set_lines(path,n,lines) if type(lines)~='table' then return nil,'lines phải là bảng' end\n"
 "  local l,sp=_moc_meta(path) if not l then return nil,'không đọc được tệp' end\n"
 "  local cnt=#lines if cnt==0 then return true end\n"
 "  if not _moc_isidx(n,#l) or not _moc_isidx(n+cnt-1,#l) then return nil,'chỉ số dòng không hợp lệ' end\n"
 "  for i=1,cnt do l[n+i-1]=tostring(lines[i]) end\n"                     /* chỉ đổi text, sep giữ nguyên (như set_line) */
 "  return file.write(path,_moc_join(l,sp)) end\n"
 "function file.insert_lines(path,n,lines) if lines==nil then lines=n n=nil end\n"
 "  if type(lines)~='table' then return nil,'lines phải là bảng' end\n"
 "  local l,sp=_moc_meta(path) local created=false\n"
 "  if not l then if file.exists(path) then return nil,'không đọc được tệp' end l,sp={},{} created=true end\n"
 "  if n==nil then n=#l+1 end\n"
 "  if not _moc_isidx(n,#l+1) then return nil,'chỉ số dòng không hợp lệ' end\n"
 "  local cnt=#lines if cnt==0 then return true end\n"
 "  local dnl=_moc_dnl(sp)\n"
 "  if n==#l+1 then\n"                                                    /* chèn cuối (giống insert_line) */
 "    for i=1,cnt do\n"
 "      if #l==0 then l[1]=tostring(lines[i]) sp[1]=(created and dnl or '')\n"
 "      elseif sp[#l]=='' then sp[#l]=dnl l[#l+1]=tostring(lines[i]) sp[#l]=''\n"
 "      else l[#l+1]=tostring(lines[i]) sp[#l]=dnl end\n"
 "    end\n"
 "  else for i=1,cnt do table.insert(l,n+i-1,tostring(lines[i])) table.insert(sp,n+i-1,dnl) end end\n"
 "  return file.write(path,_moc_join(l,sp)) end\n"
 /* file.find(pattern) dùng bản C (glob POSIX, 1 tham số) khớp bản gốc XXTouch — đăng ký ở luaL_Reg.
    file.find_in_dir(dir,pat): tiện ích đệ quy theo chuỗi con (giữ lại để tương thích nội bộ). */
 "function file.find_in_dir(dir,pat,_d) _d=_d or 0 local out={} if _d>64 then return out end local items=file.list(dir) if not items then return out end\n"
 "  for _,nm in ipairs(items) do local full=dir..'/'..nm\n"
 "    if pat==nil or pat=='' or string.contains(nm,pat) then out[#out+1]=full end\n"
 "    if file.is_dir(full) and not file.is_link(full) then local sub=file.find_in_dir(full,pat,_d+1) for _,v in ipairs(sub) do out[#out+1]=v end end end\n"  /* bỏ qua symlink dir -> không lặp vô hạn */
 "  return out end\n"
 /* file hash (dựa utils.* đã test) — trả hex, nil nếu không đọc được */
 "function file.md5(path) local s=file.read(path) if not s then return nil end return utils.md5(s) end\n"
 "function file.sha1(path) local s=file.read(path) if not s then return nil end return utils.sha1(s) end\n"
 "function file.sha256(path) local s=file.read(path) if not s then return nil end return utils.sha256(s) end\n"
 "function file.crc32(path) local s=file.read(path) if not s then return nil end return utils.crc32(s) end\n"
 "file.md=file.md5 file.sha=file.sha1 file.crc=file.crc32\n"   /* alias tên gốc (biến thể băm chính xác của gốc chưa đối chiếu) */
 /* đường dẫn (thuần chuỗi, không IO) */
 "function file.name(p) if p:match('^/+$') then return '/' end return ((p):gsub('/+$','')):match('[^/]*$') end\n"           /* basename; root -> '/' */
 "function file.dir(p) if p:match('^/+$') then return '/' end local s=(p):gsub('/+$','') local d=s:match('^(.*)/[^/]*$') if d=='' then return '/' end return d or '.' end\n"  /* dirname; root -> '/' */
 "function file.ext(p) return (file.name(p):match('^.+%.([^.]+)$')) or '' end\n"     /* đuôi (yêu cầu có tên trước dấu chấm -> '.env' không có đuôi) */
 "function file.base(p) local n=file.name(p) local e=file.ext(p) if e=='' then return n end return n:sub(1,#n-#e-1) end\n"  /* tên không đuôi; giữ tên ẩn '.env' */
 /* loại: file/dir/link/nil (symlink -> 'link', kể cả link gãy) */
 "function file.type(path) if file.is_link(path) then return 'link' end if not file.exists(path) then return nil end if file.is_dir(path) then return 'dir' end return 'file' end\n"
 /* thread: mô hình HỢP TÁC trên coroutine (engine chạy TUẦN TỰ 1 lua_State — KHÔNG phải thread OS tiền trưng).
    Cung cấp tên 'thread.*' tiện dụng; bản chất là coroutine. */
 "thread = {create=coroutine.create, resume=coroutine.resume, yield=coroutine.yield,\n"
 "  status=coroutine.status, wrap=coroutine.wrap, running=coroutine.running, isyieldable=coroutine.isyieldable}\n"
 "function thread.start(fn,...) local co=coroutine.create(fn) local ok,e=coroutine.resume(co,...) return co,ok,e end\n"
 /* --- Bộ lập lịch HỢP TÁC (cooperative scheduler) cho thread.* còn thiếu của bản gốc ---
    Một lua_State chạy tuần tự: KHÔNG có thread OS tiền trưng. Mô hình này là coroutine + timer +
    event, bơm bằng thread.pump()/run_loop(). Trung thực: không giả preemption. Test được trên Linux. */
 "thread._tasks={} thread._timers={} thread._events={} thread._nid=0 thread._cur=0 thread._pumping=false\n"
 /* os.restart() trong task: chuyển tiếp sentinel ra ngoài (pump bỏ cờ rồi ném lại) -> host chạy lại cả script (R5-08) */
 "local _isrestart = os._is_restart os._is_restart = nil\n"
 "local function _moc_tid() thread._nid=thread._nid+1 return thread._nid end\n"
 "function thread.current_id() return thread._cur end\n"
 "function thread.dispatch(fn,...) assert(type(fn)=='function','thread.dispatch: cần hàm')\n"
 "  local id=_moc_tid() local a=table.pack(...)\n"
 "  thread._tasks[id]={co=coroutine.create(function() return fn(table.unpack(a,1,a.n)) end),wake=0}\n"
 "  return id end\n"
 "thread.run = thread.run or thread.dispatch\n"
 "function thread.kill(id) local t=thread._tasks[id] if t then t.dead=true thread._tasks[id]=nil return true end return false end\n"
 "function thread.wait(ms) ms=ms or 0\n"
 "  if thread._cur~=0 and coroutine.isyieldable() then coroutine.yield({_moc_wait=sys.tick()+ms})\n"
 "  else sys.msleep(ms) end end\n"
 "function thread.timer_start(ms,fn,repeating) assert(type(fn)=='function','thread.timer_start: cần hàm') ms=ms or 0\n"
 "  local id=_moc_tid() thread._timers[id]={due=sys.tick()+ms,interval=(repeating and ms or nil),fn=fn} return id end\n"
 "function thread.timer_stop(id) local t=thread._timers[id] if t then t.dead=true thread._timers[id]=nil return true end return false end\n"
 "function thread.register_event(name,fn) assert(type(fn)=='function','thread.register_event: cần hàm')\n"
 "  local h=thread._events[name] if not h then h={} thread._events[name]=h end local id=_moc_tid() h[id]=fn return id end\n"
 "function thread.unregister_event(name,id) local h=thread._events[name] if not h then return false end\n"
 "  if id==nil then thread._events[name]=nil return true end if h[id] then h[id]=nil return true end return false end\n"
 "function thread.emit(name,...) local h=thread._events[name] if not h then return 0 end\n"
 "  local n=0 for _,fn in pairs(h) do fn(...) n=n+1 end return n end\n"
 /* pump: chạy 1 lượt các timer đến hạn + coroutine sẵn sàng; trả số việc còn treo. */
 /* Chống chạy lồng: pump đang chạy (callback timer gọi sys.msleep/thread.pump) -> pump lồng KHÔNG làm gì.
    Timer một lần bị gỡ TRƯỚC khi gọi; timer lặp dời hạn TRƯỚC khi gọi. Duyệt trên ẢNH CHỤP id (callback có thể thêm/xoá). */
 "local function _moc_pending() local p=0 for _ in pairs(thread._tasks) do p=p+1 end for _ in pairs(thread._timers) do p=p+1 end return p end\n"
 "function thread.pump()\n"
 "  if thread._pumping then return _moc_pending() end\n"
 "  thread._pumping=true\n"
 "  local ok,err=pcall(function() local now=sys.tick() local due={}\n"
 "    for id,t in pairs(thread._timers) do if not t.dead and now>=t.due then due[#due+1]=id end end\n"
 "    table.sort(due)\n"
 "    for _,id in ipairs(due) do local t=thread._timers[id]\n"
 "      if t and not t.dead then if t.interval then t.due=now+t.interval else thread._timers[id]=nil t.dead=true end t.fn() end end\n"
 "    local ready={} for id,t in pairs(thread._tasks) do if not t.dead and now>=(t.wake or 0) then ready[#ready+1]=id end end\n"
 "    table.sort(ready)\n"
 "    for _,id in ipairs(ready) do local t=thread._tasks[id]\n"
 "      if t and not t.dead then\n"
 "        local prev=thread._cur thread._cur=id local ok2,y=coroutine.resume(t.co) thread._cur=prev\n"
 "        if not ok2 then thread._tasks[id]=nil if _isrestart(y) then error(y, 0) end sys.log('thread['..tostring(id)..'] lỗi: '..tostring(y))\n"  /* nổi lỗi coroutine, KHÔNG nuốt (review Codex 2026-12-21) */
 "        elseif coroutine.status(t.co)=='dead' then thread._tasks[id]=nil\n"
 "        elseif type(y)=='table' and y._moc_wait then t.wake=y._moc_wait else t.wake=now end end end end)\n"
 "  thread._pumping=false\n"
 "  if not ok then error(err,0) end\n"
 "  return _moc_pending() end\n"
 /* run_loop(duration_ms): bơm tới khi hết việc hoặc hết thời lượng (timer lặp cần duration). sys.msleep tôn trọng cờ Dừng. */
 "function thread.run_loop(duration_ms) local t0=sys.tick() duration_ms=duration_ms or 0\n"
 "  if thread._pumping then error('thread.run_loop: bộ lập lịch đang chạy (gọi trong callback timer/sự kiện -> treo)', 2) end\n"
 "  while true do local p=thread.pump() if p==0 then break end\n"
 "    if duration_ms>0 and (sys.tick()-t0)>=duration_ms then break end sys.msleep(1) end end\n"
 /* Như bản gốc: "luồng" (coroutine) được LẬP LỊCH TRONG sys.msleep — luồng chính ngủ thì bơm task/timer tới hạn;
    task gọi sys.msleep thì nhường (yield) cho scheduler. Không có task/timer -> ngủ thường (hành vi cũ).
    Callback timer gọi sys.msleep -> ngủ thường (cờ pumping chặn đệ quy). Coroutine riêng của người dùng
    lồng trong task -> ngủ thường (không yield nhầm về bộ resume của người dùng). */
 "do local raw = sys.msleep\n"
 "  local function idle() return next(thread._tasks) == nil and next(thread._timers) == nil end\n"
 "  function sys.msleep(ms)\n"
 "    local cur = thread._cur\n"
 "    if cur ~= 0 then local t = thread._tasks[cur]\n"
 "      if t and t.co == coroutine.running() then coroutine.yield({_moc_wait = sys.tick() + (tonumber(ms) or 0)}) return end\n"
 "      return raw(ms) end\n"
 "    if thread._pumping or idle() then return raw(ms) end\n"
 "    local deadline = sys.tick() + (tonumber(ms) or 0)\n"
 "    while true do thread.pump()\n"
 "      local left = math.floor(deadline - sys.tick()) if left <= 0 then break end\n"
 "      if idle() then raw(left) break end\n"
 "      raw(left < 5 and left or 5) end end\n"
 /* thread.wait(id[, timeout_giây]) — chờ task kết thúc (true) hoặc hết hạn (false). Không phải id task đang chạy
    và không có timeout -> giữ nghĩa cũ XtouchPR: ngủ ms. (Đơn vị timeout gốc CHƯA XÁC MINH.) */
 "  local _wait_ms = thread.wait\n"
 "  function thread.wait(id, timeout)\n"
 "    if thread._tasks[id] == nil and timeout == nil then return _wait_ms(id) end\n"
 "    local t0 = sys.tick() local lim = timeout and tonumber(timeout) * 1000\n"
 "    while thread._tasks[id] ~= nil do\n"
 "      if id == thread._cur then error('thread.wait: task không thể chờ chính nó', 2) end\n"
 "      if thread._cur ~= 0 then local me = thread._tasks[thread._cur] if not me or me.co ~= coroutine.running() then error('thread.wait: không chờ task được từ coroutine lồng trong task (không nhường được -> treo)', 2) end end\n"
 "      if thread._cur == 0 and thread._pumping then error('thread.wait: không chờ task được trong callback timer/sự kiện (task không chạy được -> treo)', 2) end\n"
 "      if lim and sys.tick() - t0 >= lim then return false end\n"
 "      if thread._cur == 0 then thread.pump() raw(1) else sys.msleep(1) end end\n"
 "    return true end\n"
 "end\n"
 /* timer: tiện ích thời gian (đồng bộ, dựa sys.tick/msleep) + bộ hẹn giờ qua scheduler */
 "timer = {tick=sys.tick, sleep=sys.msleep}\n"
 "function timer.elapsed(fn,...) local t0=sys.tick() fn(...) return sys.tick()-t0 end\n"
 "function timer.after(ms,fn) return thread.timer_start(ms,fn,false) end\n"
 "function timer.every(ms,fn) return thread.timer_start(ms,fn,true) end\n"
 "function timer.cancel(id) return thread.timer_stop(id) end\n"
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
 /* sys.clear_dir: xoá sạch NỘI DUNG thư mục (giữ lại thư mục); đệ quy, guard độ sâu */
 "function sys.clear_dir(dir, _d)\n"
 "  _d = _d or 0 if _d > 64 then return nil, 'sys.clear_dir: quá sâu' end\n"
 "  local items = file.list(dir) if not items then return nil, 'sys.clear_dir: không liệt kê được '..tostring(dir) end\n"
 "  for _, name in ipairs(items) do\n"
 "    if name ~= '.' and name ~= '..' then\n"
 "      local p = dir..'/'..name\n"
 "      if file.is_dir(p) and not file.is_link(p) then local ok,e=sys.clear_dir(p,_d+1) if not ok then return nil,e end end\n"
 "      local r, re = file.remove(p) if not r then return nil, re end\n"
 "    end\n"
 "  end\n"
 "  return true end\n"
 /* json tiện ích tệp */
 "function json.load(path) local s=file.read(path) if not s then return nil,'json.load: không đọc được '..tostring(path) end return json.decode(s) end\n"
 "function json.dump(path, v, pretty) local s=json.encode(v, pretty) return file.write(path, s) end\n"
 /* dialog helper (thuần Lua, ghép từ alert/input/confirm — KHÔNG phải picker native) */
 "function dialog.ok(title, msg) local i=dialog.alert(title, msg) return i~=nil end\n"
 "function dialog.yesno(title, msg) return dialog.confirm(title, msg) end\n"
 /* choose(title,msg,options): options là mảng nhãn; trả về index, nhãn (hoặc nil nếu huỷ) */
 "function dialog.choose(title, msg, options)\n"
 "  if type(options)~='table' or #options==0 then return nil, 'dialog.choose: options rỗng' end\n"
 "  local i = dialog.alert(title, msg, options)\n"
 "  if not i then return nil end\n"
 "  return i, options[i] end\n"
 /* number(title,msg,default): nhập rồi tonumber; trả nil nếu huỷ hoặc không phải số */
 "function dialog.number(title, msg, default)\n"
 "  local s = dialog.input(title, msg, default~=nil and tostring(default) or '')\n"
 "  if s==nil then return nil end\n"
 "  return tonumber(s) end\n"
 /* tên gốc XXTouch: file.reads/writes/appends = read/write/append; sys.mkdir_p = file.mkdir (đệ quy) */
 "file.reads = file.read\n"
 "file.writes = file.write\n"
 "file.appends = file.append\n"
 "sys.mkdir_p = file.mkdir\n"
 /* sys.alert/input_box/input_text: tên gốc ánh xạ sang dialog (host) */
 /* gốc: sys.alert(msg[, timeout[, title[, b0[, b1[, b2]]]]]) -> chỉ số nút 0-based. Cũ: sys.alert(msg, title).
    timeout > 0: tự đóng sau timeout giây (call-site gốc: sys.alert(msg, 30, title, ...); 0 = không tự đóng).
    Hết giờ -> nil, 'timeout' (giá trị trả gốc khi hết giờ CHƯA XÁC MINH; không giả là đã bấm nút 0). */
/* Nút rỗng/nil bị ẩn nhưng chỉ số trả về giữ VỊ TRÍ gốc (button0 = 0, button1 = 1, ...) — duyệt theo select('#')
    thay ipairs để nil ở giữa không cắt các nút sau (R11-09). Hành vi nút thưa trên máy gốc: CHƯA XÁC MINH. */
 "function sys.alert(msg, a2, a3, ...)\n"
 "  local title, labels, map = a3, {}, {}\n"
 "  if type(a2)=='string' and a3==nil then title=a2 else\n"
 "    for k=1, select('#', ...) do local b = select(k, ...) if type(b)=='string' and b~='' then labels[#labels+1]=b map[#labels]=k-1 end end\n"
 "  end\n"
 "  if #labels==0 then labels={'OK'} map={0} end\n"
 "  local tmo = (type(a2)=='number' and a2 > 0) and a2 or nil\n"
 "  local i,e=dialog.alert(title or '', tostring(msg or ''), labels, tmo) if i==nil then return nil,e end return map[i] end\n"
 /* gốc (call-site xxt-after-uninstall.lua): text, choice = sys.input_box(title, msg, placeholder, default,
    b0, b1, b2, timeout) — choice 0-based theo vị trí b0..b2 (nút rỗng bị ẩn). Suy từ call-site, CHƯA đối chiếu
    runtime gốc. Thay cho dạng cũ XtouchPR sys.input_box(title, msg, default) (arg3 nay là placeholder). */
 "function sys.input_box(title, msg, placeholder, default, b0, b1, b2, timeout)\n"
 "  local labels, map = {}, {}\n"
 "  for i, b in ipairs({b0 or '', b1 or '', b2 or ''}) do if type(b)=='string' and b~='' then labels[#labels+1]=b map[#labels]=i-1 end end\n"
 "  if #labels==0 then labels={'OK'} map={0} end\n"
 "  local tmo = (type(timeout)=='number' and timeout > 0) and timeout or nil\n"
 "  local text, i = dialog.prompt(tostring(title or ''), tostring(msg or ''), tostring(placeholder or ''), tostring(default or ''), labels, tmo)\n"
 "  if text == nil then return nil, i end\n"
 "  return text, map[i] end\n"
 /* gốc: sys.input_text(text[, enter]) = nhập chữ vào ô đang focus, không phải hộp thoại. Snippet gốc mô tả
    "使用剪贴板粘贴输入文字" (dán qua clipboard). XtouchPR: ASCII -> gõ phím HID (không đụng clipboard);
    có ký tự ngoài ASCII (tiếng Việt/Trung...) -> như gốc: clipboard.set(text) rồi Cmd+V qua HID bàn phím
    (Left GUI 0x07:0xE3 + 'v' 0x07:0x19). Cần HID (READY-PENDING-PERMISSION); dán bằng Cmd+V CHƯA test iPhone thật. */
 "do local paste = key._paste key._paste = nil\n"
 "  function sys.input_text(s, enter) s = tostring(s)\n"
 "    if s:find('\\0', 1, true) then return nil, 'sys.input_text: chuỗi chứa byte 0' end\n"
 "    if not s:find('[\\128-\\255]') then return key.send_text(enter and (s .. '\\n') or s) end\n"   /* ASCII: 1 lần gọi, kiểm trước cả RETURN */
 "    if not utf8.len(s) then return nil, 'sys.input_text: không phải UTF-8 hợp lệ' end\n"
 "    local ok, e = paste(true, enter) if not ok then return nil, e end\n"           /* kiểm TRƯỚC khi đổi clipboard */
 "    local okc, ec = clipboard.set(s) if not okc then return nil, ec or 'sys.input_text: không ghi được clipboard' end\n"
 "    ok, e = paste(false)\n"
 "    if ok and enter then return key.send_text('\\n') end\n"            /* RETURN không nhường lượt, kiểm phím bổ trợ */
 "    return ok, e end\n"
 "end\n"
 "app.input_text = key.send_text\n"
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
 "  local f = ({md5=utils.md5, sha1=utils.sha1, sha256=utils.sha256})[algo]\n"
 "  if not f then error('crypto.digest: thuật toán không hỗ trợ: '..tostring(algo)) end\n"
 "  local hex = f(data or '')\n"
 "  if raw then return utils.hex_decode(hex) end\n"
 "  return hex\n"
 "end\n"
 /* crypto.hmac(algo,key,msg[,raw]) — HMAC chuẩn RFC2104 (block 64B cho md5/sha1/sha256), dùng crypto.digest raw + XOR Lua 5.4. */
 "function crypto.hmac(algo, key, msg, raw)\n"
 "  local blk = 64\n"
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
 /* image.oper_merge — tên gốc: ghép alpha-blend top lên base (= image.merge). */
 "if image and image.merge and not image.oper_merge then image.oper_merge = image.merge end\n"
 /* sys.memory_info — tên gốc: bảng bộ nhớ, dựng từ available/total (used = total-available). */
 "function sys.memory_info() local a=sys.available_memory() local t=sys.total_memory() local u if a and t then u=t-a end return {available=a, total=t, used=u} end\n"
 /* device: alias tên gốc XXTouch cho các hàm đã có (cùng năng lực, khác tên). */
 "if device then\n"
 "  device.vibrator = device.vibrator or device.vibrate\n"               /* vibrator = vibrate */
 "  local _ORI={portrait=0,landscape_left=1,landscape_right=2,portrait_upside_down=3}\n"   /* landscape_left = home bên phải */
 "  function device.front_orien() local o=device.orientation and device.orientation() return _ORI[o] or 0 end\n"
 "  if device.flash and not device.flash_on then function device.flash_on() return device.flash(true) end end\n"
 "  if device.flash and not device.flash_off then function device.flash_off() return device.flash(false) end end\n"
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
 "function sys.net_time(url,timeout) if type(url)=='number' then timeout=url url=nil end url=url or 'https://www.apple.com'\n"
 "  local body,status,headers=http.request({url=url,method='HEAD',timeout=timeout or 10})\n"
 "  if body==nil then return nil, status or 'sys.net_time: http thất bại' end\n"
 "  if type(headers)~='table' then return nil,'sys.net_time: không có headers' end\n"
 "  local d=headers['date'] or headers['Date'] if not d then return nil,'sys.net_time: thiếu header Date' end\n"
 "  local t=sys.parse_http_date(d) if not t then return nil,'sys.net_time: không phân tích được Date: '..tostring(d) end\n"
 "  return t end\n"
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
 "  local msg if type(info)=='string' then msg=info elseif info==nil then msg='(nil)' else msg=json.encode(info) end\n"
 "  sys.log('vocr.report_error: '..msg) return nil,'vocr.report_error: không có dịch vụ VOCR — chỉ ghi log cục bộ' end end\n"
 /* dialog() — builder GỐC (tên method từ codemirror lua.js của bản gốc): :config :timeout :title :add_label :add_input
    :add_image :add_switch :add_picker :add_radio :add_checkbox :add_range :show :load. Mọi :add_* / :config / :timeout / :title
    trả chính object (gọi chuỗi). :show() -> xác_nhận (bool), bảng giá trị {tiêu_đề = giá_trị}; :load() -> bảng giá trị đã lưu
    (không hiện UI). :config(tên) lưu giá trị đã xác nhận vào XXT_HOME_PATH/uicfg/<tên>.json (gốc: 1ferver/uicfg).
    THỨ TỰ THAM SỐ :add_* và ngữ nghĩa hết giờ (trả false + giá trị hiện tại): CHƯA XÁC MINH với bản gốc. */
 "do local form = dialog._form dialog._form = nil\n"
 "  local DM = {} DM.__index = DM\n"
 "  local function str(v) if v == nil then return '' end return tostring(v) end\n"
 "  local function opts(t, api) if type(t) ~= 'table' then error(api .. ': danh sách lựa chọn phải là bảng', 3) end\n"
 "    local o = {} for i, v in ipairs(t) do o[i] = tostring(v) end if #o == 0 then error(api .. ': cần ít nhất 1 lựa chọn', 3) end return o end\n"
 "  local function has(o, v) for _, x in ipairs(o) do if x == v then return true end end return false end\n"
 "  local function finite(x) return type(x) == 'number' and x == x and x ~= math.huge and x ~= -math.huge end\n"
 "  local function add(self, it) if #self._items >= 200 then error('dialog: tối đa 200 mục', 3) end\n"
 "    if it.type ~= 'label' and it.type ~= 'image' then for _, o in ipairs(self._items) do\n"
 "      if o.title == it.title and o.type ~= 'label' and o.type ~= 'image' then error('dialog: trùng tiêu đề mục \"' .. it.title .. '\" (tiêu đề là khoá giá trị)', 3) end end end\n"
 "    self._items[#self._items + 1] = it return self end\n"
 "  local function valued(it) return it.type ~= 'label' and it.type ~= 'image' end\n"
 "  local function valid(it, v)\n"
 "    if it.type == 'input' then return type(v) == 'string'\n"
 "    elseif it.type == 'switch' then return type(v) == 'boolean'\n"
 "    elseif it.type == 'picker' or it.type == 'radio' then return type(v) == 'string' and has(it.options, v)\n"
 "    elseif it.type == 'range' then return finite(v) and v >= it.min and v <= it.max\n"
 "    elseif it.type == 'checkbox' then if type(v) ~= 'table' then return false end\n"
 "      for _, x in pairs(v) do if type(x) ~= 'string' or not has(it.options, x) then return false end end return true end\n"
 "    return false end\n"
 "  local function norm(it, v) if it.type == 'range' and math.type(v) == 'float' and v == math.floor(v) and math.abs(v) < 2^53 then return math.tointeger(v) end\n"
 "    if it.type == 'checkbox' then local c = {} for _, x in ipairs(v) do c[#c + 1] = x end return c end return v end\n"
 "  local function cfgfile(self) if not self._cfg then return nil end return tostring(XXT_HOME_PATH) .. '/uicfg/' .. self._cfg .. '.json' end\n"
 "  local function stored(self) local p = cfgfile(self) if not p or not file.exists(p) then return {} end\n"
 "    local s = file.read(p) if type(s) ~= 'string' then return {} end local ok, t = pcall(json.decode, s) return (ok and type(t) == 'table') and t or {} end\n"
 "  local function current(self) local st, v = stored(self), {}\n"
 "    for _, it in ipairs(self._items) do if valued(it) then local s, x = st[it.title], it.default\n"
 "      if valid(it, s) then x = s end v[it.title] = norm(it, x) end end return v end\n"
 "  function DM:config(name) name = str(name) if name == '' or #name > 128 or name:find('/', 1, true) or name:find('\\\\', 1, true) or name:find('\\0', 1, true) or name:find('..', 1, true) then error('dialog:config: tên cấu hình không hợp lệ', 2) end self._cfg = name return self end\n"
 "  function DM:timeout(sec) sec = tonumber(sec) if not finite(sec) or sec < 0 then error('dialog:timeout: số giây hữu hạn >= 0', 2) end self._timeout = sec return self end\n"
 "  function DM:title(t) self._title = str(t) return self end\n"
 "  function DM:add_label(t) return add(self, {type = 'label', text = str(t)}) end\n"
 "  function DM:add_input(t, d) return add(self, {type = 'input', title = str(t), default = str(d)}) end\n"
 "  function DM:add_image(img) local ok, png = pcall(function() return img:png_data() end)\n"
 "    if not ok or type(png) ~= 'string' then error('dialog:add_image: cần object ảnh', 2) end\n"
 "    if #png > 4 * 1024 * 1024 then error('dialog:add_image: ảnh PNG vượt 4 MiB', 2) end\n"
 "    return add(self, {type = 'image', png = utils.base64_encode(png)}) end\n"
 "  function DM:add_switch(t, d) return add(self, {type = 'switch', title = str(t), default = d and true or false}) end\n"
 "  function DM:add_picker(t, o, d) o = opts(o, 'dialog:add_picker') d = d ~= nil and tostring(d) or o[1] if not has(o, d) then d = o[1] end\n"
 "    return add(self, {type = 'picker', title = str(t), options = o, default = d}) end\n"
 "  function DM:add_radio(t, o, d) o = opts(o, 'dialog:add_radio') d = d ~= nil and tostring(d) or o[1] if not has(o, d) then d = o[1] end\n"
 "    return add(self, {type = 'radio', title = str(t), options = o, default = d}) end\n"
 "  function DM:add_checkbox(t, o, d) o = opts(o, 'dialog:add_checkbox') local sel = {}\n"
 "    if type(d) == 'table' then for _, v in ipairs(d) do if has(o, tostring(v)) then sel[#sel + 1] = tostring(v) end end\n"
 "    elseif d ~= nil and has(o, tostring(d)) then sel[1] = tostring(d) end\n"
 "    return add(self, {type = 'checkbox', title = str(t), options = o, default = sel}) end\n"
 "  function DM:add_range(t, r, d) if type(r) ~= 'table' then error('dialog:add_range: cần {min, max[, bước]}', 2) end\n"
 "    local lo, hi, st = tonumber(r[1]), tonumber(r[2]), tonumber(r[3] or 1)\n"
 /* hữu hạn, lo <= hi (lo == hi: giá trị cố định), bước > 0, không lớn hơn khoảng, <= 1e6 nấc (R6-03).
    Khoảng tính MỘT lần bằng số thực (không tràn số nguyên Lua), phải hữu hạn — cùng quy tắc với MocFormItem (R7-02). */
 "    local span = (finite(lo) and finite(hi)) and ((hi + 0.0) - (lo + 0.0)) or nil\n"
 "    if not (span and finite(span) and finite(st)) or lo > hi or span < 0 or st <= 0 or (span > 0 and (st > span or span / st > 1e6)) then\n"
 "      error('dialog:add_range: khoảng/bước không hợp lệ (hữu hạn, min <= max, 0 < bước <= max-min, <= 1e6 nấc)', 2) end\n"
 "    d = tonumber(d) if not finite(d) then d = lo end if d < lo then d = lo elseif d > hi then d = hi end\n"
 "    return add(self, {type = 'range', title = str(t), min = lo, max = hi, step = st, default = d}) end\n"
 "  function DM:load() return current(self) end\n"
 "  function DM:show()\n"
 "    local vals, items = current(self), {}\n"
 "    for i, it in ipairs(self._items) do local c = {} for k, x in pairs(it) do c[k] = x end\n"
 "      if valued(it) then c.default = vals[it.title] end\n"
 "      if (it.type == 'checkbox') and #c.default == 0 then c.default = json.EMPTY_ARRAY end items[i] = c end\n"
 "    if #items == 0 then items = json.EMPTY_ARRAY end\n"
 "    local r, e = form(json.encode({title = self._title, timeout = self._timeout, items = items})) if not r then return nil, e end\n"
 "    local ok, res = pcall(json.decode, r) if not ok or type(res) ~= 'table' then return nil, 'dialog:show: kết quả host không hợp lệ' end\n"
 "    local got, out = type(res.values) == 'table' and res.values or {}, {}\n"
 "    for _, it in ipairs(self._items) do if valued(it) then local x, y = got[it.title], vals[it.title]\n"
 "      if valid(it, x) then y = x end out[it.title] = norm(it, y) end end\n"
 "    local confirmed = res.confirmed == true\n"
 /* lưu cấu hình: ghi tệp tạm rồi đổi tên (thay nguyên tử); lỗi -> giá trị trả thứ 3 = thông báo (R6-07) */
 "    if confirmed and self._cfg then local dir = tostring(XXT_HOME_PATH) .. '/uicfg' local p = cfgfile(self)\n"
 "      local ok1, e1 = file.mkdir(dir) local ok2, e2, ok3, e3\n"
 "      if ok1 then ok2, e2 = file.write(p .. '.tmp', json.encode(out)) end\n"
 "      if ok2 then ok3, e3 = file.move(p .. '.tmp', p) end\n"
 "      if not ok3 then return confirmed, out, 'dialog:show: không lưu được cấu hình: ' .. tostring(e3 or e2 or e1) end end\n"
 "    return confirmed, out end\n"
 "  setmetatable(dialog, {__call = function() return setmetatable({_items = {}, _title = '', _timeout = 0}, DM) end})\n"
 "end\n"
 /* utils.launch_args / is_launch_via_app — đọc tham số khởi chạy do HOST đặt vào global
    _MOC_LAUNCH_ARGS (bảng) / _MOC_LAUNCHED_VIA_APP (bool) trước khi chạy script; mặc định an toàn. */
 "function utils.launch_args() local a=_MOC_LAUNCH_ARGS if type(a)=='table' then return a end return {} end\n"
 "function utils.is_launch_via_app() return _MOC_LAUNCHED_VIA_APP==true end\n"
 /* lfs (LuaFileSystem) tối giản — ánh xạ file.* + sys.stat theo API CÔNG KHAI của lfs (không đoán) */
 "lfs = lfs or {}\n"
 "function lfs.mkdir(p) if file.mkdir(p) then return true end return nil,'mkdir failed' end\n"
 "function lfs.rmdir(p) if file.remove(p) then return true end return nil,'rmdir failed' end\n"
 "function lfs.touch(p) if file.touch(p) then return true end return nil,'touch failed' end\n"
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
 "  local items = file.list(p) or {}\n"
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
 "    for _,d in ipairs({XXT_SCRIPTS_PATH, XXT_RES_PATH, XXT_LOG_PATH, XXT_CACHES_PATH}) do file.mkdir(d) end\n"
 "  end\n"
 "  XXT_EXE_PATH = bundle  XXT_SYSTEM_PATH = bundle  XXT_EXPLORER_APP_PATH = bundle\n"
 "  XXT_IS_TROLLSTORE_EDITION = false\n"
 "end\n"
 /* require: package.preload (module nội bộ) -> .lua NGƯỜI DÙNG theo package.path (thư mục dữ liệu app).
    Chỉ nạp VĂN BẢN Lua (load mode 't', cùng sandbox) — KHÔNG nạp .so/bytecode; chặn '..' và đường dẫn tuyệt đối. */
 "package = { preload = {}, loaded = {}, config = '/\\n;\\n?\\n!\\n-\\n' }\n"
 /* như Lua 5.3/5.4 chuẩn: require('string'|'table'|'math'|'coroutine'|'io'|'os'|'utf8'|'debug'|'_G'|'package') trả thư viện
    đã mở (LuaPanda và nhiều module thuần Lua gọi require('math') …) — trước đây báo "module không có". */
 "do local L = package.loaded for _, k in ipairs({'string','table','math','coroutine','io','os','utf8','debug'}) do L[k] = _G[k] end L._G = _G L.package = package end\n"
 "package.path = XXT_HOME_PATH and (XXT_SCRIPTS_PATH..'/?.lua;'..XXT_SCRIPTS_PATH..'/?/init.lua;'..XXT_LUA_PATH..'/?.lua;'..XXT_LUA_PATH..'/?/init.lua') or ''\n"
 "function package.searchpath(name, path)\n"
 "  if type(name)~='string' or name=='' or name:find('..',1,true) or name:sub(1,1)=='/' or name:find('\\0',1,true) then return nil, 'tên module không hợp lệ' end\n"
 "  local n = name:gsub('%.', '/') local tried = {}\n"
 "  for tpl in (path or package.path):gmatch('[^;]+') do\n"
 "    local p = tpl:gsub('%?', function() return n end)\n"
 "    if file.exists(p)=='file' then return p end tried[#tried+1] = p end\n"
 "  return nil, 'không thấy: '..table.concat(tried, ', ') end\n"
 "local function _req_done(name, m) if m ~= nil then package.loaded[name] = m end\n"
 "  if package.loaded[name] == nil then package.loaded[name] = true end return package.loaded[name] end\n"
 "function require(name)\n"
 "  if package.loaded[name] then return package.loaded[name] end\n"
 "  local ld = package.preload[name]\n"
 "  if ld then return _req_done(name, ld(name, ':preload:')) end\n"
 "  local p, why = package.searchpath(name)\n"
 "  if not p then error(\"module '\"..tostring(name)..\"' không có (module nội bộ hoặc .lua người dùng) — \"..tostring(why), 2) end\n"
 "  local src, e = file.read(p) if not src then error(\"module '\"..name..\"': không đọc được \"..p..': '..tostring(e), 2) end\n"
 "  local f, ce = load(src, '@'..p, 't') if not f then error(ce, 2) end\n"
 "  return _req_done(name, f(name, p))\n"
 "end\n"
 /* lfs qua require */
 /* module dm (= dm.lua gốc: SetPath/SetDict/LoadDict/UseDict/FindStr/FindMatrix/Ocr + tên camelCase/snake_case)
    và matrix_dict.load_file (đọc qua file.read -> cùng chính sách đường dẫn). Mã tự viết; lõi: iOS/MatrixDict.c. */
 "package.preload['dm'] = function()\n"
 "  local dicts, root, used = {}, XXT_RES_PATH or '', 0\n"
 "  local function bad(i, fn, what) error(('bad argument #%d to `%s` (%s)'):format(i, fn, what), 3) end\n"
 "  local function num(v, i, fn) if type(v) ~= 'number' then bad(i, fn, 'number expected, got ' .. type(v)) end return v end\n"
 "  local function int(v, i, fn) if math.type(v) ~= 'integer' then bad(i, fn, 'integer expected, got ' .. type(v)) end return v end\n"
 "  local function str(v, i, fn) if type(v) ~= 'string' then bad(i, fn, 'string expected, got ' .. type(v)) end return v end\n"
 "  local function rect(fn, x1, y1, x2, y2)\n"
 "    x1, y1 = math.floor(num(x1, 1, fn)), math.floor(num(y1, 2, fn))\n"
 "    x2, y2 = math.floor(num(x2, 3, fn)), math.floor(num(y2, 4, fn))\n"
 "    if x2 < x1 or y2 < y1 then error(('bad argument rect(%d, %d, %d, %d) to `%s`'):format(x1, y1, x2, y2, fn), 3) end\n"
 "    if x1 == 0 and y1 == 0 and x2 == 0 and y2 == 0 then return screen.image(), 0, 0 end   -- 4 số 0 = toàn màn hình\n"
 "    return screen.image(x1, y1, x2, y2), x1, y1\n"
 "  end\n"
 "  -- 'RRGGBB-LLLLLL,...' ('|' = ','): mỗi phần đúng 1 cặp, mỗi thành phần 1..6 chữ số hex (cho phép khoảng trắng quanh),\n"
 "  -- phần rỗng (',,' / ',' đầu-cuối) = lỗi như gốc (#oc == 2). Chuẩn hoá MỘT lần thành {{màu, lệch}, ...} (như gốc).\n"
 "  local function colors(v, i, fn)\n"
 "    str(v, i, fn)\n"
 "    local t = {}\n"
 "    for part in (v:gsub('|', ',') .. ','):gmatch('([^,]*),') do\n"
 "      local c, o = part:match('^%s*(%x+)%s*%-%s*(%x+)%s*$')\n"
 "      if not c or #c > 6 or #o > 6 then bad(i, fn, '\"RRGGBB-LLLLLL,...\" expected, got `' .. v .. '`') end\n"
 "      t[#t + 1] = { tonumber(c, 16), tonumber(o, 16) }\n"
 "    end\n"
 "    return t\n"
 "  end\n"
 "  local function sim100(v, i, fn)\n"
 "    local s = math.floor(num(v, i, fn) * 100)\n"
 "    if s > 100 then s = 100 elseif s < 0 then s = 0 end\n"
 "    return s\n"
 "  end\n"
 "  local function shift(boxes, dx, dy) for _, b in ipairs(boxes) do b.x = b.x + dx; b.y = b.y + dy end return boxes end\n"
 "  local function current(fn)\n"
 "    local d = dicts[used]\n"
 "    if not d then error(('`%s`: chưa nạp từ điển số %d'):format(fn, used), 3) end\n"
 "    return d\n"
 "  end\n"
 "  local function set_path(p)\n"
 "    str(p, 1, 'SetPath')\n"
 "    local kind, e = file.exists(p)\n"
 "    if kind ~= 'directory' then error(('`SetPath`: `%s` không phải thư mục%s'):format(p, e and (' (' .. tostring(e) .. ')') or ''), 2) end\n"
 "    root = p\n"
 "  end\n"
 "  local function set_dict(i, name)\n"
 "    int(i, 1, 'SetDict'); str(name, 2, 'SetDict')\n"
 "    local p = root .. '/' .. name\n"
 "    if file.exists(p) ~= 'file' then error(('`SetDict`: `%s` không phải tệp'):format(p), 2) end\n"
 "    local d, e = matrix_dict.load_file(p)\n"
 "    if not d then error('`SetDict`: ' .. tostring(e), 2) end\n"
 "    dicts[i] = d\n"
 "  end\n"
 "  local function load_dict(i, text)\n"
 "    int(i, 1, 'LoadDict'); str(text, 2, 'LoadDict')\n"
 "    local d, e = matrix_dict.load_string(text)\n"
 "    if not d then error('`LoadDict`: ' .. tostring(e), 2) end\n"
 "    dicts[i] = d\n"
 "  end\n"
 "  local function use_dict(i) used = int(i, 1, 'UseDict') end\n"
 "  local function find_str(x1, y1, x2, y2, find, cs, sim)\n"
 "    local img, ox, oy = rect('FindStr', x1, y1, x2, y2)\n"
 "    local words = {}\n"
 "    for w in str(find, 5, 'FindStr'):gmatch('[^|]+') do words[#words + 1] = w end\n"
 "    if #words == 0 then bad(5, 'FindStr', 'chuỗi cần tìm rỗng') end\n"
 "    local ct = colors(cs, 6, 'FindStr')\n"
 "    local s = sim100(sim, 7, 'FindStr')\n"
 "    local d = current('FindStr')\n"
 "    img:binaryzation(ct)\n"
 "    local x, y, boxes = img:dm_find_str(d, { sim = s, find = words })\n"
 "    if x ~= -1 then return true, ox + x, oy + y, shift(boxes, ox, oy) end\n"
 "    return false, -1, -1, {}\n"
 "  end\n"
 "  local function ocr(x1, y1, x2, y2, cs, sim)\n"
 "    local img, ox, oy = rect('Ocr', x1, y1, x2, y2)\n"
 "    local ct = colors(cs, 5, 'Ocr')\n"
 "    local s = sim100(sim, 6, 'Ocr')\n"
 "    local d = current('Ocr')\n"
 "    img:binaryzation(ct)\n"
 "    local text, boxes = img:dm_ocr(d, s)\n"
 "    return text, shift(boxes, ox, oy)\n"
 "  end\n"
 "  local function find_matrix(x1, y1, x2, y2, list, cs, sim)\n"
 "    local img, ox, oy = rect('FindMatrix', x1, y1, x2, y2)\n"
 "    local d, words, idx = matrix_dict.new(), {}, 0\n"
 "    for line in str(list, 5, 'FindMatrix'):gmatch('[^\\n]+') do\n"
 "      idx = idx + 1\n"
 "      if line:match('%S') then\n"
 "        local ok, why = d:add_with_string(line)\n"
 "        if ok ~= 1 then error(('bad argument #5[%d] to `FindMatrix` (%s: `%s`)'):format(idx, tostring(why), line), 2) end\n"
 "        words[#words + 1] = (d:word(d:count()))\n"
 "      end\n"
 "    end\n"
 "    if #words == 0 then bad(5, 'FindMatrix', 'danh sách ma trận rỗng') end\n"
 "    local ct = colors(cs, 6, 'FindMatrix')\n"
 "    local s = sim100(sim, 7, 'FindMatrix')\n"
 "    img:binaryzation(ct)\n"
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
 "function path.scripts() return path.sub('scripts') end\n"
 "function path.lua()     return path.sub('lua') end\n"
 "function path.images()  return path.sub('images') end\n"
 "function path.logs()    return path.sub('logs') end\n"
 "function path.config()  return path.sub('config') end\n"
 /* Ánh xạ đường dẫn XXTouch cũ vào sandbox XtouchPR. KHÔNG thoát sandbox:
    chỉ nhận tiền tố 1ferver đã biết, ghép phần đuôi vào data_path. Không khớp -> trả nguyên path. */
 "function path.remap_legacy(p)\n"
 "  p = tostring(p or '')\n"
 "  local d = app.data_path()\n"
 "  if not d then return nil, 'remap_legacy: data_path không khả dụng' end\n"               /* fail-closed */
 "  if p == '/var/mobile/Media/1ferver' or p == '/var/jb/var/mobile/Media/1ferver' then return d end\n"
 "  local pres = {'/var/jb/var/mobile/Media/1ferver/', '/var/mobile/Media/1ferver/'}\n"     /* chỉ tiền tố có '/' -> đúng ranh giới thư mục */
 "  for _,pre in ipairs(pres) do\n"
 "    if p:sub(1, #pre) == pre then\n"
 "      local tail = p:sub(#pre + 1)\n"
 "      if tail == '..' or tail:sub(1,3) == '../' or tail:find('/%.%./') or tail:sub(-3) == '/..' then\n"
 "        return nil, 'remap_legacy: từ chối \"..\" (chống path traversal)'\n"               /* chống thoát sandbox */
 "      end\n"
 "      return path.join(d, tail)\n"
 "    end\n"
 "  end\n"
 "  return p\n"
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
static int l_zip_open(lua_State *L){
    const char *path = luaL_checkstring(L,1);
    int flags = (int)luaL_optinteger(L,2, MOC_ZIP_RDONLY);
    /* arg3: mật khẩu (tuỳ chọn). arg4: aes (mặc định true khi có mật khẩu → AES-256 WinZip). */
    const char *password = luaL_optstring(L,3, NULL);
    int aes = lua_isnoneornil(L,4) ? 1 : (lua_toboolean(L,4) ? 1 : 0);
    /* P2a: tạo userdata TRƯỚC khi gọi host → __gc sở hữu handle nếu Lua OOM longjmp */
    Zip *z = (Zip*)lua_newuserdatauv(L, sizeof(Zip), 0);
    z->h = NULL; z->closed = 0;
    luaL_setmetatable(L, ZIP_MT);
    void *h = NULL;
    if(moc_host_zip_open2(path, flags, (password && *password) ? password : NULL, aes, &h) || !h){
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
    char nm[1025];
    if(moc_host_zip_entry_name(z->h,idx,nm,sizeof nm)) return luaL_error(L,"zip:name thất bại");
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
    unsigned char *buf=NULL; size_t len=0;
    if(moc_host_zip_read(z->h,idx,&buf,&len) || (!buf && len)){ if(buf) free(buf); return luaL_error(L,"zip:read giải nén thất bại"); }
    if(len>ZIP_MAX_ENTRY_BYTES){ free(buf); return luaL_error(L,"zip:read entry quá lớn"); }
    lua_pushlstring(L, buf?(const char*)buf:"", len);   /* copy vào Lua */
    free(buf);
    return 1;
}
static int l_zip_add(lua_State *L){
    Zip *z = check_zip(L,1);
    const char *name = luaL_checkstring(L,2);
    size_t len=0; const char *data = luaL_checklstring(L,3,&len);
    if(!*name || name[0]=='/' || strchr(name,'\\')) return luaL_error(L,"zip:add tên entry không hợp lệ");
    if(len>ZIP_MAX_ENTRY_BYTES) return luaL_error(L,"zip:add dữ liệu quá lớn");
    if(moc_host_zip_add(z->h,name,(const unsigned char*)data,len)) return luaL_error(L,"zip:add thất bại");
    lua_pushboolean(L,1); return 1;
}
static int l_zip_add_file(lua_State *L){
    Zip *z = check_zip(L,1);
    const char *name = luaL_checkstring(L,2);
    const char *src  = luaL_checkstring(L,3);
    if(!*name || name[0]=='/' || strchr(name,'\\')) return luaL_error(L,"zip:add_file tên không hợp lệ");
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
/* zip:extract(destdir) → số file đã giải nén. Chống zip-slip + ngân sách tổng + số entry. */
static int l_zip_extract(lua_State *L){
    Zip *z = check_zip(L,1);
    const char *dest = luaL_checkstring(L,2);
    int n=0; if(moc_host_zip_count(z->h,&n)) return luaL_error(L,"zip:extract thất bại");
    if(n>ZIP_MAX_ENTRIES) return luaL_error(L,"zip:extract quá nhiều entry (chống zip-bomb)");
    unsigned long long total=0; int count=0;
    char nm[1025], full[4200];
    for(int i=0;i<n;i++){
        if(moc_host_zip_entry_name(z->h,i,nm,sizeof nm)) return luaL_error(L,"zip:extract đọc tên thất bại");
        size_t ln=strlen(nm);
        if(ln && nm[ln-1]=='/') continue;   /* entry thư mục → bỏ qua (tạo khi ghi file con) */
        if(zip_safe_join(dest,nm,full,sizeof full)!=0) return luaL_error(L,"zip:extract tên không an toàn (zip-slip): %s", nm);
        long sz=0; if(moc_host_zip_entry_size(z->h,i,&sz)) return luaL_error(L,"zip:extract đọc kích thước thất bại");
        if(sz<0 || (size_t)sz>ZIP_MAX_ENTRY_BYTES) return luaL_error(L,"zip:extract entry quá lớn");
        total += (unsigned long long)sz;
        if(total>ZIP_MAX_TOTAL_BYTES) return luaL_error(L,"zip:extract vượt ngân sách tổng (chống zip-bomb)");
        unsigned char *buf=NULL; size_t len=0;
        if(moc_host_zip_read(z->h,i,&buf,&len) || (!buf && len)){ if(buf) free(buf); return luaL_error(L,"zip:extract giải nén thất bại"); }
        if(zip_mkparents(full)!=0){ free(buf); return luaL_error(L,"zip:extract tạo thư mục thất bại"); }
        FILE *f = moc_safe_fopen(full,"wb");
        if(!f){ free(buf); return luaL_error(L,"zip:extract mở file thất bại: %s", strerror(errno)); }
        size_t wr = (len && buf)? fwrite(buf,1,len,f) : 0;
        int cerr = fclose(f); free(buf);
        if(wr!=len || cerr) return luaL_error(L,"zip:extract ghi file thất bại");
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

static int dbg_stopping(void){ return g_ctl_req || moc_host_should_stop(); }
static int dbg_engine_mask(void){ return LUA_MASKCOUNT | (dbg_stopping() ? LUA_MASKCALL : 0); }
/* ar đã có "S": hàm C hoặc mã PRELUDE (chunk chuỗi = chính PRELUDE) = nội bộ engine. */
static int dbg_internal(const lua_Debug *ar){
    if(ar->what && strcmp(ar->what, "C") == 0) return 1;
    return ar->source && (strncmp(ar->source, PRELUDE, 64) == 0 || strncmp(ar->source, SHARED_LUA, 64) == 0 || strcmp(ar->source, "=xui.lua") == 0);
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
    int ev = ar->event;
    if(ev == LUA_HOOKCOUNT || ((ev == LUA_HOOKCALL || ev == LUA_HOOKTAILCALL) && dbg_stopping())){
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
        h->left -= MOC_HOOK_COUNT;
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
        lua_sethook(L1, dbg_hook, mask | dbg_engine_mask(), MOC_HOOK_COUNT);
    }
    /* lua_sethook đặt lại bộ đếm lệnh của L1: gọi sethook liên tục có thể không bao giờ tới mốc đếm của engine — kiểm
       Dừng/Tạm dừng tại chỗ (R33-02). */
    ctl_check(L);
    pause_point(L);
    return 0;
}
/* socket.core trong phiên gỡ lỗi: MỌI hàm module/phương thức (tcp/udp …) bọc qua dbg_sock_call — LuaSocket thôi chờ khi Dừng
   (lát <= 100 ms) rồi lời gọi NÉM "Đã dừng" ngay (như sys.msleep), không để script chạy tiếp với kết quả "closed".
   __gc/__tostring (trong metatable, không phải __index) KHÔNG bọc. */
static int dbg_sock_call(lua_State *L){
    int n = lua_gettop(L);
    lua_pushvalue(L, lua_upvalueindex(1));
    lua_insert(L, 1);
    int st = lua_pcall(L, n, LUA_MULTRET, 0);     /* bắt cả lỗi LuaSocket ném khi bị Dừng (vd. select failed) */
    if(moc_host_should_stop()) return stop_error(L);
    if(st != LUA_OK) return lua_error(L);         /* lỗi thường: ném lại nguyên đối tượng lỗi */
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
/* Gắn phần gỡ lỗi vào lua_State của phiên gỡ lỗi (gọi sau PRELUDE, trước khi chạy script). */
static void dbg_session_setup(lua_State *L){
    static const luaL_Reg dbgfns[] = {{"getlocal", dbg_getlocal}, {"setlocal", dbg_setlocal},
        {"getupvalue", dbg_getupvalue}, {"setupvalue", dbg_setupvalue}, {"sethook", dbg_sethook}, {NULL, NULL}};
    lua_getglobal(L, "debug");
    luaL_setfuncs(L, dbgfns, 0);
    lua_pop(L, 1);
    lua_newtable(L);
    lua_createtable(L, 0, 1); lua_pushliteral(L, "k"); lua_setfield(L, -2, "__mode"); lua_setmetatable(L, -2);
    lua_rawsetp(L, LUA_REGISTRYINDEX, &k_dbghook_key);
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
    int rc = auto_run_impl(code, launch_json, via_app ? 1 : 0, NULL, out, capacity);
    engine_leave();
    return rc;
}
/* Phiên gỡ lỗi (/api/script/<p>/debug): như moc_auto_run_ex + LuaPanda kết nối tới host:port. chunkname "@<đường dẫn>"
   để LuaPanda khớp điểm dừng theo tên tệp (NULL/không bắt đầu '@' -> "MocAuto"). host: địa chỉ dạng chữ; port 1..65535. */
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
    int rc = auto_run_impl(code, launch_json, via_app ? 1 : 0, &cfg, out, capacity);
    moc_luasocket_set_stop(NULL);                 /* hết phiên: LuaSocket không còn ai dùng — bỏ móc Dừng */
    engine_leave();
    return rc;
}
int moc_auto_run(const char *code, char *out, size_t capacity){
    if(!code || !out || !capacity) return 1;
    out[0] = 0;
    if(!engine_enter(out, capacity)) return 1;
    int rc = auto_run_impl(code, NULL, 0, NULL, out, capacity);
    engine_leave();
    return rc;
}
/* json.null / EMPTY_ARRAY / EMPTY_OBJECT / array_mt. Gọi sau khi có global `json` (engine và bộ dựng XUI). */
static void json_sentinels(lua_State *L){
    lua_newtable(L); lua_setfield(L,LUA_REGISTRYINDEX,"moc.json.object");
    /* json.null: sentinel (bảng rỗng duy nhất) — encode ra "null"; lưu registry để json_enc so sánh.
       decode GIỮ null→nil (không đổi hành vi cũ); decode(s,true) giữ json.null. */
    lua_newtable(L);                                    /* sentinel */
    lua_pushvalue(L,-1); lua_setfield(L, LUA_REGISTRYINDEX, JSON_NULL_KEY);
    lua_getglobal(L,"json"); lua_pushvalue(L,-2); lua_setfield(L,-2,"null");
    lua_pop(L,2);                                       /* json table + sentinel */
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
extern int moc_load_xui(lua_State *L);                                                /* đẩy hàm nạp module (chưa gọi) */
/* op: "show" <tệp> · "dismiss" · "reload" · "changed" <phân vùng> · "error" <thông báo>. Không chặn. */
extern void moc_host_xui(const char *op, const char *arg, const char *bundle) __attribute__((weak));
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
/* Engine: lấy ngữ cảnh lần chạy, đăng ký global xpp/xui; gói XPP -> package.path + thư mục làm việc = gói (g_run_cwd giữ để trả lại). */
static int g_run_cwd = -1;
static int xui_open(lua_State *L){
    pthread_mutex_lock(&g_ctx_mu);
    char *script = g_ctx_script, *bundle = g_ctx_bundle;
    g_ctx_script = g_ctx_bundle = NULL;
    pthread_mutex_unlock(&g_ctx_mu);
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
            g_run_cwd = open(".", O_RDONLY|O_DIRECTORY|O_CLOEXEC);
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
static void xui_leave(void){ if(g_run_cwd >= 0){ if(fchdir(g_run_cwd)){ /* thư mục cũ đã mất */ } close(g_run_cwd); g_run_cwd = -1; } }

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
    static const luaL_Reg jsonfns[]={{"encode",l_json_encode},{"decode",l_json_decode},{NULL,NULL}};
    lua_newtable(L); luaL_setfuncs(L, jsonfns, 0); lua_setglobal(L,"json");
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
        if(json_decode_text(L, ev->args, strlen(ev->args), 0, &count) != 1 || count < 0) return luaL_error(L,"tham số không phải mảng JSON");
        lua_pushinteger(L, count); lua_setfield(L,-2,"n");                             /* null -> nil: số tham số lấy từ đây, không từ # */
    }
    lua_call(L, ev->args ? 2 : 1, 2);
    if(lua_isnil(L,-2)) return lua_error(L);                                          /* nil, lỗi */
    lua_pop(L,1);
    lua_pushcfunction(L, l_json_encode); lua_insert(L,-2);
    lua_call(L,1,1);
    size_t n; const char *s = lua_tolstring(L,-1,&n);
    if(!s || !(ev->result = dupmem(s,n))) return luaL_error(L,"không mã hoá được JSON");
    return 0;
}
/* fn: "document" | "info" | "snippet" | "generate" (args = mảng JSON). Ngoài gói (bundle NULL) chỉ dùng cho .snippet: file là đường dẫn tệp. */
static char *xui_eval(const char *fn, const char *bundle, const char *file, const char *args, const char *home, const char *langs, char *err, size_t cap){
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
    static const luaL_Reg jsonfns[]={{"encode",l_json_encode},{"decode",l_json_decode},{NULL,NULL}}, sysfns[]={{"mtime",l_sys_mtime},{NULL,NULL}},
        utilfns[]={{"base64_encode",l_utils_b64enc},{"base64_decode",l_utils_b64dec},{"gen_uuid",l_utils_gen_uuid},{NULL,NULL}},
        procfns[]={{"proc_put",l_proc_put},{"proc_get",l_proc_get},{"proc_take",l_proc_take},{"proc_queue_push",l_proc_queue_push},{"proc_queue_pop",l_proc_queue_pop},
            {"proc_queue_push_back",l_proc_queue_push},{"proc_queue_push_front",l_proc_queue_push_front},{"proc_queue_pop_front",l_proc_queue_pop},{"proc_queue_pop_back",l_proc_queue_pop_back},
            {"proc_queue_read",l_proc_queue_read},{"proc_queue_clear",l_proc_queue_clear},{"proc_queue_size",l_proc_queue_size},{"proc_queue_count_value",l_proc_queue_count_value},
            {"proc_queue_pop_value",l_proc_queue_pop_value},{"_proc_dict_call",l_proc_dict_solo},{"_proc_locked",l_proc_locked},{"_proc_queue_drop",l_proc_queue_drop},{"_proc_queue_peek",l_proc_queue_peek},{"_proc_set",l_proc_set},{NULL,NULL}};
    lua_newtable(L); luaL_setfuncs(L, jsonfns, 0); lua_setglobal(L,"json"); json_sentinels(L);
    lua_newtable(L); luaL_setfuncs(L, utilfns, 0); lua_setglobal(L,"utils");
    lua_newtable(L); luaL_setfuncs(L, sysfns, 0); lua_setglobal(L,"sys");
    lua_newtable(L); lua_pushcfunction(L, luaopen_os); lua_call(L,0,1);
    lua_getfield(L,-1,"time"); lua_setfield(L,-3,"time"); lua_getfield(L,-1,"clock"); lua_setfield(L,-3,"clock"); lua_pop(L,1); lua_setglobal(L,"os");
    lua_pushglobaltable(L); luaL_setfuncs(L, procfns, 0); lua_pop(L,1);
    lua_pushlightuserdata(L,a); lua_pushcclosure(L, l_proc_reply, 1); lua_setglobal(L,"_reply");
    tl_xui_end = mono_now() + PROC_API_SECONDS;
    lua_sethook(L, xui_deadline, LUA_MASKCOUNT, 1000);
    if(luaL_dostring(L,SHARED_LUA) || luaL_loadbuffer(L,PROC_API_LUA,strlen(PROC_API_LUA),"=proc-api")) return lua_error(L);
    lua_pushstring(L,a->kind); lua_pushstring(L,a->op); lua_pushlstring(L,a->body,a->n);
    lua_call(L,3,2);
    a->status = (int)lua_tointeger(L,-2);
    if(a->status == 200 && a->result && lua_isnil(L,-1)) return 0;                    /* đã có sẵn từ _reply */
    size_t n; const char *t = lua_tolstring(L,-1,&n);
    if(!t || !(a->result = dupmem(t,n))) return luaL_error(L,"hết bộ nhớ");
    return 0;
}
/* kind "value" | "queue" | "dict". Trả văn bản (free()): *status 200 -> JSON; khác -> lý do ngắn. NULL = hết bộ nhớ. */
char *moc_proc_api(const char *kind, const char *op, const char *body, size_t n, int *status){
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

static int auto_run_impl(const char *code, const char *launch_json, int via_app, const DbgCfg *dbg, char *out, size_t capacity){
    g_restart_target[0] = 0;
    out[0]=0;
    if(strlen(code) > 262144){ snprintf(out,capacity,"Script quá dài"); return 1; }
    Mem mem = {0, (size_t)256*1024*1024};
    lua_State *L = lua_newstate(mem_alloc, &mem);
    if(!L){ snprintf(out,capacity,"Thiếu bộ nhớ"); return 1; }
    mark_solo(L, 0);
    /* GC THẾ HỆ (generational): đo thực tế (tests/gcbench.c) cho thấy với workload automation
       (rác ngắn hạn mỗi "khung" + cache giữ lại) nhanh hơn ~2-6% VÀ đỉnh RAM thấp hơn ~35% so với
       incremental mặc định — hợp iPhone 6s (2GB/2 lõi) + tránh pause mark dài gây khựng UI.
       Chọn bằng SỐ ĐO, không phỏng đoán. (minor=20, major=100 mặc định cho đỉnh RAM thấp nhất.) */
    lua_gc(L, LUA_GCGEN, 0, 0);
    inputs_reset();
    g_ctl_req = 0;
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
        lua_pushcfunction(L, l_os_is_restart); lua_setfield(L,-2,"_is_restart");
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
        {"find_color",l_screen_find_color},{"is_colors",l_screen_is_colors},{"find_image",l_screen_find_image},{"ocr",l_screen_ocr},{"ocr_text",l_screen_ocr_text},
        {"ocr_detail",host_detail},
        {"scale_factor",l_screen_scale_factor},{"logical",l_screen_logical},
        /* phiên chụp màn hình — READY-PENDING-PERMISSION (cần quyền screen-capture) */
        {"init",l_screen_init},{"keep",l_screen_keep},{"unkeep",l_screen_unkeep},{"is_keeped",l_screen_is_keeped},
        {"rotate_xy",l_screen_rotate_xy},{"init_home_on_top",l_screen_init_home_top},
        {"init_home_on_bottom",l_screen_init_home_bottom},{"init_home_on_left",l_screen_init_home_left},
        {"init_home_on_right",l_screen_init_home_right},{NULL,NULL}};
    static const luaL_Reg sysfns[]  ={{"msleep",l_sys_msleep},{"log",l_sys_log},{"toast",l_sys_toast},{"tick",l_sys_tick},{"cfversion",l_sys_cfversion},
        {"time",l_sys_time},{"clock",l_sys_clock},{"rnd",l_sys_rnd},
        {"available_memory",l_sys_available_memory},{"total_memory",l_sys_total_memory},
        {"language",l_sys_language},{"version",l_sys_osversion},{"xtversion",l_sys_version_app},{"mtime",l_sys_mtime},{"osversion",l_sys_osversion},
#ifndef _WIN32
        {"free_disk_space",l_sys_free_disk_space},{"getpid",l_sys_getpid},{"getppid",l_sys_getppid},
        {"realpath",l_sys_realpath},{"utsname",l_sys_utsname},{"local_ip",l_sys_local_ip},
        {"stat",l_sys_stat},{"lstat",l_sys_lstat},{"statvfs",l_sys_statvfs},{"lchown",l_sys_lchown},{"lchmod",l_sys_lchmod},{"times",l_sys_times},
#endif
        {NULL,NULL}};
    static const luaL_Reg jsonfns[] ={{"encode",l_json_encode},{"decode",l_json_decode},{NULL,NULL}};
    static const luaL_Reg utilsfns[]={{"base64_encode",l_utils_b64enc},{"base64_decode",l_utils_b64dec},
        {"hex_encode",l_utils_hexenc},{"hex_decode",l_utils_hexdec},{"url_encode",l_utils_urlenc},{"url_decode",l_utils_urldec},
        {"md5",l_utils_md5},{"sha1",l_utils_sha1},{"sha256",l_utils_sha256},{"crc32",l_utils_crc32},
        {"gen_uuid",l_utils_gen_uuid},{"random_bytes",l_utils_random_bytes},
        /* tính năng host iOS (API công khai + quyền người dùng); non-iOS -> lỗi gọn */
        {"qr_encode",l_utils_qr_encode},
        {"add_contacts",l_utils_add_contacts},{"remove_all_contacts",l_utils_remove_all_contacts},
        {"open_code_scanner",l_utils_open_code_scanner},{"close_code_scanner",l_utils_close_code_scanner},
        {"video_to_album",l_utils_video_to_album},{NULL,NULL}};
    static const luaL_Reg webviewfns[]={{"show",l_webview_show},{"eval",l_webview_eval},
        {"frame",l_webview_frame},{"hide",l_webview_hide},{"destroy",l_webview_destroy},
        {"_reveal",l_webview_reveal},{NULL,NULL}};
    static const luaL_Reg filefns[] ={{"read",l_file_read},{"write",l_file_write},{"append",l_file_append},
        {"exists",l_file_exists},{"is_dir",l_file_is_dir},{"is_link",l_file_is_link},{"size",l_file_size},
        {"mode",l_file_mode},{"mtime",l_file_mtime},{"remove",l_file_remove},
        {"mkdir",l_file_mkdir},{"list",l_file_list},{"find",l_file_find},{"copy",l_file_copy},{"move",l_file_move},{"touch",l_file_touch},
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
    static const luaL_Reg httpfns[]={{"get",l_http_get},{"post",l_http_post},
        {"put",l_http_put},{"delete",l_http_delete},{"head",l_http_head},
        {"request",l_http_request},{"download",l_http_download},{NULL,NULL}};
    static const luaL_Reg ftpfns[]={{"download",l_ftp_download},{"upload",l_ftp_upload},{NULL,NULL}};
    static const luaL_Reg dialogfns[]={{"alert",l_dialog_alert},{"input",l_dialog_input},{"prompt",l_dialog_prompt},
        {"confirm",l_dialog_confirm},{"_form",l_dialog_form},{NULL,NULL}};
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
    reg(L,"json",jsonfns); reg(L,"utils",utilsfns); reg(L,"file",filefns); reg(L,"clipboard",clipfns);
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
    lua_newtable(L); luaL_setfuncs(L, imgmethods, 0); lua_setfield(L,-2,"__index");
    lua_pushstring(L, "moc.image"); lua_setfield(L,-2,"__name");
    lua_pop(L,1);

    /* matrix_dict: module + metatable từ điển + bộ đệm GC (module dm gốc; lõi iOS/MatrixDict.c). */
    static const luaL_Reg mdictfns[]={{"new",l_mdict_new},{"load_string",l_mdict_load_string},{NULL,NULL}};
    static const luaL_Reg mdictmethods[]={{"add_with_string",l_mdict_add},{"count",l_mdict_count},
        {"line",l_mdict_line},{"word",l_mdict_word},{NULL,NULL}};
    luaL_newmetatable(L, MDICT_MT);
    lua_pushcfunction(L, mdict_gc); lua_setfield(L,-2,"__gc");
    lua_pushcfunction(L, l_mdict_count); lua_setfield(L,-2,"__len");
    lua_pushcfunction(L, mdict_tostring); lua_setfield(L,-2,"__tostring");
    lua_newtable(L); luaL_setfuncs(L, mdictmethods, 0); lua_setfield(L,-2,"__index");
    /* R25-01: getmetatable(dict) không lộ __gc (gọi tay = giải phóng khi C còn giữ con trỏ); setmetatable bị chặn */
    lua_pushstring(L, "matrix_dict"); lua_setfield(L,-2,"__metatable");
    lua_pop(L,1);
    luaL_newmetatable(L, MDBUF_MT); lua_pushcfunction(L, mdbuf_gc); lua_setfield(L,-2,"__gc");
    lua_pushboolean(L, 0); lua_setfield(L,-2,"__metatable"); lua_pop(L,1);
    reg(L,"matrix_dict",mdictfns);

    /* Metatable zip: __gc đóng/huỷ archive; __index = phương thức arc:count/name/size/read/add/extract/close. */
    static const luaL_Reg zipmethods[]={
        {"count",l_zip_count},{"num_entries",l_zip_count},
        {"name",l_zip_name},{"size",l_zip_size},{"read",l_zip_read},
        {"add",l_zip_add},{"add_file",l_zip_add_file},
        {"extract",l_zip_extract},{"close",l_zip_close},{NULL,NULL}};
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
    if(luaL_dostring(L,SHARED_LUA) || luaL_dostring(L,PRELUDE)){ snprintf(out,capacity,"prelude: %s",lua_tostring(L,-1)); free_frame(); lua_close(L); return 1; }
    if(xui_open(L)){ snprintf(out,capacity,"xui: %s",lua_tostring(L,-1)); free_frame(); lua_close(L); return 1; }
    /* Tham số khởi chạy do host truyền (moc_auto_run_ex): _MOC_LAUNCH_ARGS = json.decode(bảng) nếu hợp lệ. */
    lua_pushboolean(L, via_app); lua_setglobal(L, "_MOC_LAUNCHED_VIA_APP");
    /* Host ĐÃ truyền tham số mà giải mã hỏng (không phải object/array, lồng > 200) -> lỗi khởi chạy rõ ràng,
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
        lua_pushcfunction(L,l_str_from_gbk);       lua_setfield(L,-2,"from_gbk");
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
    lua_pop(L,2);
    if(dbg) dbg_session_setup(L);     /* CHỈ phiên gỡ lỗi: LuaPanda/socket.core + debug mở rộng (xem dbg_*) */

    /* ---- 54 API gốc PLATFORM-UNSUPPORTED (iOS non-JB): gọi được + trả lỗi rõ, không crash,
       không giả PASS. Giữ nguyên danh sách đối chiếu (docs/MISSING-FUNCTIONS.md §A). Chạy SAU
       mọi reg/PRELUDE -> chỉ thêm tên chưa có, không ghi đè impl thật. ---- */
    {
        static const char *const app_unsup[] = {"all_procs","bundles","close","front_bid","front_pid",
            "install","is_running","mem_base_address","mem_find","mem_read","mem_write",
            "pid_for_bid","png_data_for_bid","quit","run","set_speed_add","uninstall", NULL};
        /* 'is_vpn_on' ĐÃ GỠ: có cách CÔNG KHAI (getifaddrs dò giao diện tunnel) -> l_device_is_vpn_on. */
        static const char *const dev_unsup[] = {"assistive_touch_on","assistive_touch_off","is_orien_locked",
            "is_screen_locked","lock_orien","reduce_motion_on","reduce_motion_off",
            "serial_number","set_name","set_volume","turn_on_airplane","turn_off_airplane","turn_on_bluetooth",
            "turn_off_bluetooth","turn_on_data","turn_off_data","turn_on_vpn","turn_off_vpn","turn_on_wifi",
            "turn_off_wifi","udid","unlock_orien","unlock_screen","wifi_mac", NULL};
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
    }

    lua_sethook(L,hook,LUA_MASKCOUNT,MOC_HOOK_COUNT);
    int err;
    if(launch_bad){ lua_pushliteral(L,"launch_args: JSON tham số khởi chạy không hợp lệ (cần object/array, lồng <= 200)"); err = LUA_ERRRUN; }
    else {
        err = luaL_loadbufferx(L,code,strlen(code),dbg && dbg->chunk ? dbg->chunk : "MocAuto","t");
        if(!err && dbg){
            err = luaL_loadbufferx(L, DBG_BOOT, sizeof DBG_BOOT - 1, "=debug", "t");
            if(!err){ lua_pushstring(L, dbg->host); lua_pushinteger(L, dbg->port); err = lua_pcall(L, 2, 0, 0); }
            if(err) lua_remove(L, -2);              /* bỏ chunk script, giữ thông báo lỗi */
        }
        if(!err) err = lua_pcall(L,0,0,0);
    }
    /* Kết quả theo CỜ yêu cầu (R13-02): đã yêu cầu restart -> rc 3 kể cả khi script bắt sentinel rồi kết thúc
       bình thường; đã yêu cầu exit -> kết thúc bình thường (rc 0, không thông báo lỗi) dù lỗi cuối là gì. */
    int restart = (g_ctl_req == 2);
    if(g_ctl_req == 1 && err){ lua_pop(L,1); err = 0; }
    if(restart) snprintf(out,capacity,"restart");                  /* os.restart(): host chạy lại script */
    else if(err){ const char *m = lua_tostring(L,-1); snprintf(out,capacity,"%s", m ? m : "lỗi không rõ"); }
    release_inputs();   /* nhả mọi chạm/phím còn giữ khi dừng/lỗi */
    wv_teardown();      /* huỷ webview script đã tạo (không để overlay mồ côi) */
    free_frame();
    /* lua_close chạy __gc còn treo: cấm tạo tài nguyên mới (webview/chạm/phím) trong lúc đóng, rồi dọn lần nữa
       sau khi đóng — kho theo dõi là biến C, độc lập lua_State (review Codex R4-04). */
    gClosing = 1;
    lua_close(L);
    release_inputs();
    wv_teardown();
    free_frame(); gKeep = 0;
    gClosing = 0;
    xui_leave();        /* trả thư mục làm việc (gói XPP) */
    return restart ? 3 : (err ? 1 : 0);
}
