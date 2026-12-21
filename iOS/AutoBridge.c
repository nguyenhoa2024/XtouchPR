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
extern int  moc_accel_simulate(double x, double y, double z) __attribute__((weak)); // mô phỏng gia tốc kế
extern int  moc_accel_shake(void) __attribute__((weak));                        // mô phỏng lắc
extern int  moc_accel_rotate(int orientation) __attribute__((weak));            // xoay home 1..4
extern int  moc_screen_session(int op, int arg) __attribute__((weak));          // 1=init 2=keep 3=unkeep 4=is_keeped 5=rotate_xy 6=init_home(arg)
/* ---- Permission Manager (thống nhất) — host: iOS/PermissionManager.swift (weak -> NULL trên Linux).
   Trả quyền RUNTIME: user-permission qua authorization-status API chính thức; entitlement qua
   SecTaskCopyValueForEntitlement (đọc entitlement ĐÃ KÝ vào binary đang chạy, KHÔNG đọc
   Entitlements.plist nguồn). Giá trị trả: enum MOC_PERM_* bên dưới; -1 nếu capability lạ. */
extern int  moc_host_perm_status(const char *cap) __attribute__((weak));
extern int  moc_host_perm_request(const char *cap) __attribute__((weak));       // chặn tới khi user trả lời; trả MOC_PERM_*
extern void moc_host_log(const char *msg);
extern void moc_host_toast(const char *msg);
extern int  moc_host_should_stop(void);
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
// WebView (WKWebView): overlay web. op: 1=show(url/html -> trả id>=0, -1 lỗi), 2=eval(js->out), 3=frame, 4=hide, 5=show_again, 6=destroy.
// op=2 ghi kết quả JS vào out[0..outcap); các op khác out có thể NULL. Trả 0 OK (hoặc id với op=1), !=0/-1 lỗi.
extern int  moc_host_webview(int op, int id, const char *s, int is_html,
                             double a, double b, double c, double d,
                             char *out, size_t outcap, char *err, size_t errcap) __attribute__((weak));
// Hộp thoại (UIAlertController — API công khai). ĐỒNG BỘ (chặn luồng engine off-main, hiện UI trên main).
// buttons: "Nhãn1\nNhãn2\n..."; *chosen: nút được chọn (1-based). Trả 0 nếu người dùng chọn/nhập; !=0 nếu dừng/lỗi.
extern int  moc_host_dialog_alert(const char *title, const char *message, const char *buttons, int *chosen);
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

/* ---------- zip host contract (iOS: Swift ZIPFoundation; test: STORE ref) ----------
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
/* Ngân sách TỔNG bộ nhớ ảnh native mỗi lần chạy (ngoài trần Lua 256 MiB). */
#define IMG_RUN_BUDGET (128u*1024u*1024u)
static size_t g_img_native_bytes = 0;

/* ---------- trần bộ nhớ (chống tràn RAM, không treo) ---------- */
typedef struct { size_t used, cap; } Mem;
static void *mem_alloc(void *ud, void *p, size_t osize, size_t nsize){
    Mem *m = ud;
    if(!p) osize = 0;
    if(nsize == 0){ free(p); m->used -= osize; return NULL; }
    if(nsize > osize && (nsize - osize) > (m->cap - m->used)) return NULL; /* vượt trần -> Lua báo lỗi mềm */
    void *q = realloc(p, nsize);
    if(q) m->used = m->used - osize + nsize;
    return q;
}

/* ---------- khung ảnh hiện tại (host cấp) ---------- */
static unsigned char *gFrame; static int gFW, gFH;
static void free_frame(void){ if(gFrame){ free(gFrame); gFrame = NULL; } gFW = gFH = 0; }
static int ensure_frame(void){
    if(gFrame) return 1;
    int w = 0, h = 0; unsigned char *b = NULL;
    if(moc_host_capture(&w, &h, &b) || !b || w <= 0 || h <= 0){ if(b) free(b); return 0; }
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
#define MOC_MAXF 16
#define MOC_MAXK 16
static int    gFDown[MOC_MAXF];
static double gFX[MOC_MAXF], gFY[MOC_MAXF];
static char   gKDown[MOC_MAXK][32];
static void inputs_reset(void){ for(int i=0;i<MOC_MAXF;i++) gFDown[i]=0; for(int i=0;i<MOC_MAXK;i++) gKDown[i][0]=0; }
static void release_inputs(void){
    for(int f=0;f<MOC_MAXF;f++) if(gFDown[f]){ moc_hid_touch(2,f,gFX[f],gFY[f]); gFDown[f]=0; }
    for(int i=0;i<MOC_MAXK;i++) if(gKDown[i][0]){ moc_hid_key(gKDown[i],0); gKDown[i][0]=0; }
}
static int clampf(int f){ return (f<0)?0:(f>=MOC_MAXF?MOC_MAXF-1:f); }

/* ---------- touch / key ---------- */
static int l_touch_down(lua_State *L){ int f=clampf((int)luaL_optinteger(L,3,1)); double x=luaL_checknumber(L,1),y=luaL_checknumber(L,2);
    gFDown[f]=1; gFX[f]=x; gFY[f]=y; moc_hid_touch(0,f,x,y); return 0; }
static int l_touch_move(lua_State *L){ int f=clampf((int)luaL_optinteger(L,3,1)); double x=luaL_checknumber(L,1),y=luaL_checknumber(L,2);
    gFX[f]=x; gFY[f]=y; moc_hid_touch(1,f,x,y); return 0; }
static int l_touch_up  (lua_State *L){ int f=clampf((int)luaL_optinteger(L,3,1)); double x=luaL_checknumber(L,1),y=luaL_checknumber(L,2);
    gFDown[f]=0; moc_hid_touch(2,f,x,y); return 0; }
static int l_key_down(lua_State *L){ const char *n=luaL_checkstring(L,1);
    for(int i=0;i<MOC_MAXK;i++) if(!gKDown[i][0]){ snprintf(gKDown[i],sizeof gKDown[i],"%s",n); break; }
    moc_hid_key(n,1); return 0; }
static int l_key_up  (lua_State *L){ const char *n=luaL_checkstring(L,1);
    for(int i=0;i<MOC_MAXK;i++) if(strcmp(gKDown[i],n)==0){ gKDown[i][0]=0; break; }
    moc_hid_key(n,0); return 0; }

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
enum { MOC_PERM_DENIED=0, MOC_PERM_GRANTED=1, MOC_PERM_NOT_DETERMINED=2, MOC_PERM_RESTRICTED=3, MOC_PERM_UNAVAILABLE=4 };
typedef struct { const char *cap; const char *kind; } PermCap;
/* kind: "user"=quyền người dùng (usage-string); "entitlement"=cần entitlement ký; "network"=Local
   Network (iOS không có API đọc trạng thái, dùng-mới-nhắc); "system"=cài đặt hệ thống. */
static const PermCap PERM_CAPS[] = {
    {"camera","user"}, {"photos","user"}, {"photos_add","user"},
    {"contacts","user"}, {"local_network","network"}, {"background_refresh","system"},
    {"hid","entitlement"}, {"screen_capture","entitlement"}, {"accelerometer","entitlement"},
    {"app_group","entitlement"}, {NULL,NULL}
};
static const char *perm_cap_kind(const char *cap){
    for(int i=0; PERM_CAPS[i].cap; i++) if(strcmp(PERM_CAPS[i].cap,cap)==0) return PERM_CAPS[i].kind;
    return NULL;
}
static const char *perm_status_name(int s){
    switch(s){ case MOC_PERM_DENIED: return "denied"; case MOC_PERM_GRANTED: return "granted";
        case MOC_PERM_NOT_DETERMINED: return "not_determined"; case MOC_PERM_RESTRICTED: return "restricted";
        default: return "unavailable"; }
}
/* Trạng thái quyền của cap (runtime). Host vắng (Linux/non-iOS) -> UNAVAILABLE. cap lạ -> -1. */
static int perm_query(const char *cap){
    if(!perm_cap_kind(cap)) return -1;
    if(!moc_host_perm_status) return MOC_PERM_UNAVAILABLE;
    int s = moc_host_perm_status(cap);
    if(s < 0 || s > MOC_PERM_UNAVAILABLE) return MOC_PERM_UNAVAILABLE;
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
    if(s < 0 || s > MOC_PERM_UNAVAILABLE) s = MOC_PERM_UNAVAILABLE;
    lua_pushstring(L, perm_status_name(s)); return 1;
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
    if(moc_hid_send_text(s)) return host_err(L,"key.send_text");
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
static int l_screen_sess(lua_State *L, int op, int arg){
    if(!moc_screen_session) return perm_err(L,"screen (phiên chụp)");
    int r = moc_screen_session(op, arg);
    if(op==4){                                   /* is_keeped -> bool */
        if(r<0) return host_err(L,"screen.is_keeped");
        lua_pushboolean(L, r); return 1;
    }
    if(r) return host_err(L,"screen (phiên chụp)");
    return ok_true(L); }
static int l_screen_init(lua_State *L){ return l_screen_sess(L,1,0); }
static int l_screen_keep(lua_State *L){ return l_screen_sess(L,2,0); }
static int l_screen_unkeep(lua_State *L){ return l_screen_sess(L,3,0); }
static int l_screen_is_keeped(lua_State *L){ return l_screen_sess(L,4,0); }
static int l_screen_rotate_xy(lua_State *L){ return l_screen_sess(L,5,0); }
static int l_screen_init_home_top(lua_State *L){ return l_screen_sess(L,6,1); }
static int l_screen_init_home_bottom(lua_State *L){ return l_screen_sess(L,6,2); }
static int l_screen_init_home_left(lua_State *L){ return l_screen_sess(L,6,3); }
static int l_screen_init_home_right(lua_State *L){ return l_screen_sess(L,6,4); }

/* ---------- screen ---------- */
static int l_screen_size(lua_State *L){
    double w=0,h=0; if(moc_host_screen_size(&w,&h)) return luaL_error(L,"screen.size: chưa sẵn sàng");
    lua_pushnumber(L,w); lua_pushnumber(L,h); return 2;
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
    double w=0,h=0; if(moc_host_screen_size(&w,&h)) return luaL_error(L,"screen.width: chưa sẵn sàng");
    (void)h; lua_pushinteger(L,(lua_Integer)w); return 1;
}
static int l_screen_height(lua_State *L){
    double w=0,h=0; if(moc_host_screen_size(&w,&h)) return luaL_error(L,"screen.height: chưa sẵn sàng");
    (void)w; lua_pushinteger(L,(lua_Integer)h); return 1;
}
static int l_screen_find_color(lua_State *L){
    int R=(int)luaL_checkinteger(L,1), G=(int)luaL_checkinteger(L,2), B=(int)luaL_checkinteger(L,3);
    int tol=(int)luaL_optinteger(L,4,0);
    if(!ensure_frame()) return luaL_error(L,"screen.find_color: chụp màn hình chưa khả dụng (cần quyền)");
    unsigned long scan=0;
    for(int y=0;y<gFH;y++) for(int x=0;x<gFW;x++){
        if(((scan++)&0x3FFFF)==0 && moc_host_should_stop()) return luaL_error(L,"Đã dừng");
        int r,g,b; px(gFrame,gFW,x,y,&r,&g,&b);
        if(within(r,g,b,R,G,B,tol)){ lua_pushinteger(L,x); lua_pushinteger(L,y); return 2; }
    }
    lua_pushnil(L); return 1;
}
static int l_screen_is_colors(lua_State *L){
    luaL_checktype(L,1,LUA_TTABLE);
    int tol=(int)luaL_optinteger(L,2,0);
    if(!ensure_frame()) return luaL_error(L,"screen.is_colors: chụp màn hình chưa khả dụng (cần quyền)");
    int n=(int)luaL_len(L,1);
    for(int i=1;i<=n;i++){
        lua_geti(L,1,i);              /* {x,y,r,g,b} */
        int v[5];
        for(int k=0;k<5;k++){ lua_geti(L,-1,k+1); v[k]=(int)lua_tointeger(L,-1); lua_pop(L,1); }
        lua_pop(L,1);
        if(v[0]<0||v[1]<0||v[0]>=gFW||v[1]>=gFH){ lua_pushboolean(L,0); return 1; }
        int r,g,b; px(gFrame,gFW,v[0],v[1],&r,&g,&b);
        if(!within(r,g,b,v[2],v[3],v[4],tol)){ lua_pushboolean(L,0); return 1; }
    }
    lua_pushboolean(L,1); return 1;
}
static int l_screen_find_image(lua_State *L){
    const char *path=luaL_checkstring(L,1);
    int tol=(int)luaL_optinteger(L,2,0);
    int pw=0,ph=0; unsigned char *pat=NULL;
    /* Chặn ảnh mẫu theo MIN(trần 1 ảnh, ngân sách native còn lại); thu gom ảnh đã bỏ nếu còn lại thiếu. */
    size_t pat_rem = IMG_RUN_BUDGET > g_img_native_bytes ? IMG_RUN_BUDGET - g_img_native_bytes : 0;
    if(pat_rem < IMG_MAX_BYTES){
        lua_gc(L, LUA_GCCOLLECT, 0);
        pat_rem = IMG_RUN_BUDGET > g_img_native_bytes ? IMG_RUN_BUDGET - g_img_native_bytes : 0;
    }
    size_t pat_lim = pat_rem < IMG_MAX_BYTES ? pat_rem : IMG_MAX_BYTES;
    if(pat_lim == 0) pat_lim = 1;   /* >0 để host không coi là "không giới hạn" */
    if(moc_host_decode(path,pat_lim,&pw,&ph,&pat)||!pat||pw<=0||ph<=0){ if(pat)free(pat); return luaL_error(L,"screen.find_image: không đọc được ảnh mẫu (hoặc vượt giới hạn)"); }
    if(!ensure_frame()){ free(pat); return luaL_error(L,"screen.find_image: chụp màn hình chưa khả dụng (cần quyền)"); }
    int foundX=-1, foundY=-1; unsigned long scan=0;
    for(int oy=0; oy+ph<=gFH && foundX<0; oy++){
        for(int ox=0; ox+pw<=gFW; ox++){
            int ok=1;
            for(int yy=0; yy<ph && ok; yy++) for(int xx=0; xx<pw; xx++){
                if(((scan++)&0x3FFFF)==0 && moc_host_should_stop()){ free(pat); return luaL_error(L,"Đã dừng"); }
                const unsigned char *pp=pat+((size_t)yy*pw+xx)*4;
                if(pp[3]==0) continue;                 /* điểm trong suốt: bỏ qua */
                int r,g,b; px(gFrame,gFW,ox+xx,oy+yy,&r,&g,&b);
                if(!within(r,g,b,pp[0],pp[1],pp[2],tol)){ ok=0; break; }
            }
            if(ok){ foundX=ox; foundY=oy; break; }
        }
    }
    free(pat);
    if(foundX<0){ lua_pushnil(L); return 1; }
    lua_pushinteger(L,foundX); lua_pushinteger(L,foundY); return 2;
}
static int l_screen_ocr(lua_State *L){
    if(!ensure_frame()) return luaL_error(L,"screen.ocr: chụp màn hình chưa khả dụng (cần quyền)");
    char out[16384]; out[0]=0;
    if(moc_host_ocr(gFrame,gFW,gFH,out,sizeof out)) return luaL_error(L,"screen.ocr: nhận dạng thất bại");
    lua_pushstring(L,out); return 1;
}

/* ---------- sys ---------- */
static int l_sys_msleep(lua_State *L){
    long ms=(long)luaL_checkinteger(L,1), step;
    while(ms>0){
        if(moc_host_should_stop()) return luaL_error(L,"Đã dừng");
        step = ms>20 ? 20 : ms; moc_usleep(step*1000); ms -= step;
    }
    return 0;
}
static int l_sys_log(lua_State *L){ moc_host_log(luaL_checkstring(L,1)); return 0; }
static int l_sys_toast(lua_State *L){ moc_host_toast(luaL_checkstring(L,1)); return 0; }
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
static int l_sys_rnd(lua_State *L){
    int top = lua_gettop(L);
    if(top == 0){ lua_pushnumber(L, (double)(rng_next() >> 11) / 9007199254740992.0); return 1; }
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
    lua_pushlstring(L, b.data?b.data:"", b.len); cbuf_free(&b); return 1;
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
    lua_pushlstring(L, b.data?b.data:"", b.len); cbuf_free(&b); return 1;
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
static int l_json_encode(lua_State *L){
    luaL_checkany(L,1);
    int pretty=0;   /* arg 2: true -> 2 khoảng trắng; số -> số khoảng trắng (trần 8); mặc định nén */
    if(lua_isboolean(L,2)) pretty = lua_toboolean(L,2) ? 2 : 0;
    else if(lua_isnumber(L,2)){ lua_Integer p=lua_tointeger(L,2); if(p<0)p=0; if(p>8)p=8; pretty=(int)p; }
    CBuf b; cbuf_init(&b);
    int ok = json_enc(L,1,&b,0,pretty);
    if(!ok || b.oom){ cbuf_free(&b); return luaL_error(L,"json.encode: không mã hoá được (UTF-8/kiểu lạ/quá sâu/NaN/quá lớn)"); }
    lua_pushlstring(L, b.data?b.data:"", b.len); cbuf_free(&b); return 1;
}
typedef struct { const char *p, *end; int depth, preserve; } JsonR;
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
    r->p++; CBuf b; cbuf_init(&b);
    while(r->p<r->end){ unsigned char c=(unsigned char)*r->p++;
        if(c=='"'){ if(b.oom){ cbuf_free(&b); return 0; } lua_pushlstring(L,b.data?b.data:"",b.len); cbuf_free(&b); return 1; }
        if(c=='\\'){
            if(r->p>=r->end){ cbuf_free(&b); return 0; }
            char e=*r->p++;
            switch(e){
                case '"': cbuf_putc(&b,'"'); break;  case '\\': cbuf_putc(&b,'\\'); break; case '/': cbuf_putc(&b,'/'); break;
                case 'b': cbuf_putc(&b,'\b'); break; case 'f': cbuf_putc(&b,'\f'); break;  case 'n': cbuf_putc(&b,'\n'); break;
                case 'r': cbuf_putc(&b,'\r'); break; case 't': cbuf_putc(&b,'\t'); break;
                case 'u': {
                    if(r->end - r->p < 4){ cbuf_free(&b); return 0; }
                    unsigned cp=0; for(int i=0;i<4;i++){ int h=jhex((unsigned char)r->p[i]); if(h<0){ cbuf_free(&b); return 0; } cp=(cp<<4)|h; }
                    r->p+=4;
                    if(cp>=0xD800 && cp<=0xDBFF && r->end-r->p>=6 && r->p[0]=='\\' && r->p[1]=='u'){
                        unsigned lo=0; int ok=1; for(int i=0;i<4;i++){ int h=jhex((unsigned char)r->p[2+i]); if(h<0){ ok=0; break; } lo=(lo<<4)|h; }
                        if(ok && lo>=0xDC00 && lo<=0xDFFF){ r->p+=6; cp=0x10000 + ((cp-0xD800)<<10) + (lo-0xDC00); }
                    }
                    if(cp>=0xD800 && cp<=0xDFFF){ cbuf_free(&b); return 0; }
                    char u[4]; int ul=jutf8(cp,u); cbuf_put(&b,u,(size_t)ul); break;
                }
                default: cbuf_free(&b); return 0;
            }
        } else if(c < 0x20){ cbuf_free(&b); return 0; } /* ký tự điều khiển chưa escape */
        else cbuf_putc(&b,(char)c);
    }
    cbuf_free(&b); return 0; /* chuỗi chưa đóng */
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
        if(r->p<r->end && *r->p==(isobj?'}':']')){ r->p++; r->depth--; return 1; }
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
            if(d==(isobj?'}':']')){ r->depth--; return 1; }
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
static int l_json_decode(lua_State *L){
    size_t n; const char *s=luaL_checklstring(L,1,&n);
    JsonR r = { s, s+n, 0, lua_isboolean(L,2) && lua_toboolean(L,2) };
    if(!json_utf8(s,n) || !json_parse_val(L,&r)){ lua_pushnil(L); lua_pushstring(L,"json.decode: JSON không hợp lệ"); return 2; }
    json_skip_ws(&r);
    if(r.p != r.end){ lua_pop(L,1); lua_pushnil(L); lua_pushstring(L,"json.decode: dư ký tự sau JSON"); return 2; }
    return 1;
}

/* ---------- utils: hex + url (C thuần, test được) ---------- */
static int l_utils_hexenc(lua_State *L){
    size_t n; const unsigned char *s=(const unsigned char*)luaL_checklstring(L,1,&n);
    static const char H[]="0123456789abcdef";
    CBuf b; cbuf_init(&b);
    for(size_t i=0;i<n;i++){ cbuf_putc(&b,H[s[i]>>4]); cbuf_putc(&b,H[s[i]&0xF]); }
    if(b.oom){ cbuf_free(&b); return luaL_error(L,"utils.hex_encode: quá lớn"); }
    lua_pushlstring(L,b.data?b.data:"",b.len); cbuf_free(&b); return 1;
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
    lua_pushlstring(L,b.data?b.data:"",b.len); cbuf_free(&b); return 1;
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
    lua_pushlstring(L,b.data?b.data:"",b.len); cbuf_free(&b); return 1;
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
    lua_pushlstring(L,b.data?b.data:"",b.len); cbuf_free(&b); return 1;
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

/* ---------- file (C thuần, POSIX stdio — test được trên Linux; trên iOS bị sandbox giới hạn) ----------
   Truy cập hệ tệp theo quyền của tiến trình/app. KHÔNG vượt sandbox iOS: chỉ thấy container của app.
   Hàm trả (nil, "lỗi") khi thất bại để script tự xử lý, không ném trừ khi sai kiểu tham số. */
static int l_file_read(lua_State *L){
    const char *path=luaL_checkstring(L,1);
    FILE *f=fopen(path,"rb");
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
    FILE *f=fopen(path,mode); if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
    size_t wr=fwrite(data,1,n,f); int ok=(wr==n); int cerr=fclose(f);
    if(!ok||cerr){ lua_pushnil(L); lua_pushstring(L,"ghi thất bại"); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_file_write (lua_State *L){ return file_put(L,"wb"); }
static int l_file_append(lua_State *L){ return file_put(L,"ab"); }
static int l_file_exists(lua_State *L){ struct stat st; lua_pushboolean(L, stat(luaL_checkstring(L,1),&st)==0); return 1; }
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
    FILE *f=fopen(p,"ab"); if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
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
static int l_file_list(lua_State *L){
    const char *path=luaL_checkstring(L,1);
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
    FILE *in=fopen(src,"rb");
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
    FILE *f=fopen(path,"rb"); if(!f){ lua_pushnil(L); lua_pushstring(L,strerror(errno)); return 2; }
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
static int clear_own(lua_State *L, int (*fn)(char*,size_t), const char *api){
    if(!fn){ lua_pushnil(L); lua_pushfstring(L,"%s: chi iOS (own-scope du lieu app)",api); return 2; }
    char err[256]; err[0]=0;
    if(fn(err,sizeof err)){ lua_pushnil(L); lua_pushstring(L, err[0]?err:api); return 2; }
    lua_pushboolean(L,1); return 1;
}
static int l_clear_cookies(lua_State *L){ return clear_own(L, moc_host_clear_cookies, "clear.cookies"); }
static int l_clear_caches(lua_State *L){ return clear_own(L, moc_host_clear_caches, "clear.caches"); }
static int l_clear_keychain(lua_State *L){ return clear_own(L, moc_host_clear_keychain, "clear.keychain"); }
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
static int l_device_flash(lua_State *L){ return dev_action(L,"flash", lua_toboolean(L,1)?1.0:0.0); }
static int l_device_vibrate(lua_State *L){ return dev_action(L,"vibrate", luaL_optnumber(L,1,0)); }
static int l_device_reset_idle(lua_State *L){ return dev_action(L,"reset_idle", lua_toboolean(L,1)?1.0:0.0); }
static int l_device_type(lua_State *L){ return dev_str(L,"type"); }                             /* loại thiết bị (idiom/dòng) */
static int l_device_play_sound(lua_State *L){ return dev_action(L,"play_sound", luaL_optnumber(L,1,0)); } /* phát âm hệ thống */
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
static int l_http_get(lua_State *L){
    const char *url = luaL_checkstring(L,1);
    int hdr = lua_istable(L,2) ? 2 : 0;
    double to = luaL_optnumber(L,3,0);
    return http_core(L,"GET",url,NULL,0,hdr,to,NULL);
}
static int l_http_post(lua_State *L){
    const char *url = luaL_checkstring(L,1);
    size_t blen=0; const char *b = luaL_optlstring(L,2,"",&blen);
    int hdr = lua_istable(L,3) ? 3 : 0;
    double to = luaL_optnumber(L,4,0);
    return http_core(L,"POST",url,b,blen,hdr,to,NULL);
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
    return http_core(L, method, url, b, blen, hdr, to, NULL);
}
static int l_http_download(lua_State *L){   /* download(url, path [,headers] [,timeout]) → true,status | nil,err */
    size_t ul, pl;
    const char *url  = luaL_checklstring(L,1,&ul);
    const char *path = luaL_checklstring(L,2,&pl);
    /* Giao diện C/rename kết thúc bằng NUL → từ chối byte NUL để không ghi nhầm đích (vd "a\0.bin" → "a"). */
    if(memchr(url,0,ul))  return luaL_argerror(L,1,"URL chứa byte NUL");
    if(memchr(path,0,pl)) return luaL_argerror(L,2,"đường dẫn chứa byte NUL");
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
            if(vl==0 || memchr(v,'\n',vl)){        /* rỗng/có '\n' làm lệch chỉ số nút (P2c) */
                free(d.p); *bbox=NULL;
                lua_pushnil(L); lua_pushstring(L,"dialog.alert: nhãn nút rỗng hoặc chứa xuống dòng"); return 2;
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
    int chosen = 0;
    int rc = moc_host_dialog_alert(title,msg,buttons,&chosen);
    free(*bbox); *bbox=NULL;                       /* giải phóng NGAY (không chờ __gc) */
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
static int l_dialog_confirm(lua_State *L){
    const char *title = luaL_optstring(L,1,"");
    const char *msg   = luaL_optstring(L,2,"");
    int chosen = 0;
    if(moc_host_dialog_alert(title,msg,"Huỷ\nOK\n",&chosen)){ lua_pushnil(L); return 1; }
    lua_pushboolean(L, chosen==2);   /* nút thứ 2 (OK) → true */
    return 1;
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
static int l_app_bundle_path(lua_State *L){ return app_str(L,"bundle_path"); }  /* self, công khai */
static int l_app_data_path(lua_State *L){ return app_str(L,"data_path"); }      /* self Documents, công khai */
static int l_app_bid(lua_State *L){ return app_str(L,"bundle_id"); }            /* alias bundle_id */
static int l_app_localized_name(lua_State *L){ return app_str(L,"localized_name"); } /* tên hiển thị đã bản địa hoá */
/* phiên bản/ngôn ngữ dùng chung ở sys.* (host trả qua app/device) */
static int l_sys_language(lua_State *L){ return app_str(L,"language"); }        /* mã ngôn ngữ ưu tiên */
static int l_sys_version_app(lua_State *L){ return app_str(L,"version"); }      /* phiên bản app (sys.version/xtversion) */
static int l_sys_osversion(lua_State *L){ return dev_str(L,"system_version"); } /* phiên bản iOS */
static int app_num(lua_State *L, const char *key){
    double v=0;
    if(moc_host_app_num(key,&v)){ lua_pushnil(L); return 1; }
    lua_pushnumber(L,v); return 1;
}
static int l_app_used_memory(lua_State *L){ return app_num(L,"used_memory"); }   /* byte RSS tiến trình (task_info) */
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
#define IMG_MT  "moc.image"
typedef struct { int w, h; unsigned char *rgba; size_t accounted; } Img;
static Img* check_img(lua_State *L, int idx){ return (Img*)luaL_checkudata(L,idx,IMG_MT); }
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
    for(int ty=0; ty<top->h; ty++){
        lua_Integer by = oy - 1 + ty;
        if(by < 0 || by >= base->h) continue;
        for(int tx=0; tx<top->w; tx++){
            lua_Integer bx = ox - 1 + tx;
            if(bx < 0 || bx >= base->w) continue;
            const unsigned char *s = top->rgba + (((size_t)ty*top->w)+tx)*4;
            unsigned char *d = base->rgba + (((size_t)by*base->w)+bx)*4;
            unsigned int a = s[3];
            if(a==255){ d[0]=s[0]; d[1]=s[1]; d[2]=s[2]; d[3]=255; }
            else if(a!=0){
                for(int c=0;c<3;c++) d[c]=(unsigned char)((s[c]*a + d[c]*(255-a) + 127)/255);
                unsigned int na = a + d[3]*(255-a)/255; d[3]=(unsigned char)(na>255?255:na);
            }
        }
    }
    lua_settop(L, ibase); return 1;   /* trả base */
}
static int l_img_merge(lua_State *L){ return img_merge_core(L,1,2,3,4); }    /* base:merge(top[,x,y]) */
static int l_image_merge(lua_State *L){ return img_merge_core(L,1,2,3,4); }  /* image.merge(base,top[,x,y]) */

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
static int l_cv_morphology(lua_State *L){  /* cv.morphology_ex(img, op, ksize=3, shape="rect", iterations=1) → img */
    Img *im = check_img(L,1); const char *op = luaL_checkstring(L,2);
    int ksize = (int)luaL_optinteger(L,3,3); const char *shape = luaL_optstring(L,4,"rect");
    int iter = (int)luaL_optinteger(L,5,1);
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
static void hook(lua_State *L, lua_Debug *ar){ (void)ar; if(moc_host_should_stop()) luaL_error(L,"Đã dừng"); }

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
/* webview.* — overlay WKWebView (host iOS). Trả id (show) / chuỗi (eval) / bool. */
static int l_webview_show(lua_State *L){
    const char *s = luaL_checkstring(L,1);
    int is_html = lua_toboolean(L,2);
    double x=luaL_optnumber(L,3,0), y=luaL_optnumber(L,4,0), w=luaL_optnumber(L,5,0), h=luaL_optnumber(L,6,0);
    if(!moc_host_webview){ lua_pushnil(L); lua_pushstring(L,"webview.show: không khả dụng (chỉ iOS)"); return 2; }
    char err[256]; err[0]=0;
    int id = moc_host_webview(1,0,s,is_html,x,y,w,h,NULL,0,err,sizeof err);
    if(id < 0){ lua_pushnil(L); lua_pushstring(L, err[0]?err:"webview.show: thất bại"); return 2; }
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
    lua_pushboolean(L,1); return 1;
}
static int l_webview_eval(lua_State *L){ return l_webview_op(L,2); }
static int l_webview_frame(lua_State *L){ return l_webview_op(L,3); }
static int l_webview_hide(lua_State *L){ return l_webview_op(L,4); }
static int l_webview_destroy(lua_State *L){ return l_webview_op(L,6); }

#include "HostExtras.h"
static const char *PRELUDE =
 "sys.mtime = sys.tick\n"
 "function sys.sleep(s)\n"
 "  assert(type(s)=='number' and s>=0 and s<=math.maxinteger/1000, 'invalid seconds')\n"
 "  return sys.msleep(math.ceil(s*1000.0))\n"
 "end\n"
 "function touch.tap(x,y,ms) touch.down(x,y) sys.msleep(ms or 30) touch.up(x,y) end\n"
 "function touch.swipe(x1,y1,x2,y2,ms,steps) ms=ms or 300 steps=steps or 20\n"
 "  touch.down(x1,y1)\n"
 "  for i=1,steps do local t=i/steps touch.move(x1+(x2-x1)*t, y1+(y2-y1)*t) sys.msleep(ms//steps) end\n"
 "  touch.up(x2,y2) end\n"
 "touch.drag = touch.swipe\n"
 "function key.press(name,ms) key.down(name) sys.msleep(ms or 30) key.up(name) end\n"
 "function screen.wait_color(r,g,b,tol,timeout) tol=tol or 0 timeout=timeout or 5000\n"
 "  local t0=sys.tick()\n"
 "  while true do screen.snapshot() local x,y=screen.find_color(r,g,b,tol) if x then return x,y end\n"
 "    if sys.tick()-t0>=timeout then return nil end sys.msleep(50) end end\n"
 "function screen.tap_color(r,g,b,tol) local x,y=screen.find_color(r,g,b,tol)\n"
 "  if x then touch.tap(x,y) return true,x,y end return false end\n"
 "screen.get_color_rgb = screen.color\n"   /* alias tên gốc: trả r,g,b (0..255) */
 /* clear.pasteboard: tương đương CHÍNH THỨC của bản gốc (xoá pasteboard chung), hợp sandbox iOS,
    dùng UIPasteboard.general.items=[] qua clipboard.clear. KHÔNG phải PLATFORM-UNSUPPORTED. */
 "clear = clear or {}\n"
 "clear.pasteboard = clipboard.clear\n"
 /* http: biến thể method dựa http.request (giữ host hook URLSession). KHÔNG làm http.lua (chạy mã tải về = rủi ro bảo mật). */
 "function http.put(url,body,headers,timeout) return http.request({url=url,method='PUT',body=body,headers=headers,timeout=timeout}) end\n"
 "function http.delete(url,headers,timeout) return http.request({url=url,method='DELETE',headers=headers,timeout=timeout}) end\n"
 "function http.head(url,headers,timeout) return http.request({url=url,method='HEAD',headers=headers,timeout=timeout}) end\n"
 "print = function(...) local t={...} for i=1,select('#',...) do t[i]=tostring(t[i]) end sys.log(table.concat(t,'\\t')) end\n"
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
 /* compare_version: so sánh chuỗi phiên bản theo các nhóm SỐ (vd '1.3.8-2025...'); trả -1/0/1. */
 "function string.compare_version(a, b)\n"
 "  local function parts(v) local t={} for n in tostring(v):gmatch('%d+') do t[#t+1]=tonumber(n) end return t end\n"
 "  local pa, pb = parts(a), parts(b)\n"
 "  local m = math.max(#pa, #pb)\n"
 "  for i=1,m do local x=pa[i] or 0 local y=pb[i] or 0 if x~=y then return (x<y) and -1 or 1 end end\n"
 "  return 0\n"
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
 "thread._tasks={} thread._timers={} thread._events={} thread._nid=0 thread._cur=0\n"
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
 "function thread.pump() local now=sys.tick()\n"
 "  for id,t in pairs(thread._timers) do if not t.dead and now>=t.due then t.fn()\n"
 "    if t.interval then t.due=now+t.interval else thread.timer_stop(id) end end end\n"
 "  for id,t in pairs(thread._tasks) do if not t.dead and now>=(t.wake or 0) then\n"
 "    local prev=thread._cur thread._cur=id local ok,y=coroutine.resume(t.co) thread._cur=prev\n"
 "    if not ok then thread._tasks[id]=nil sys.log('thread['..tostring(id)..'] lỗi: '..tostring(y))\n"  /* nổi lỗi coroutine, KHÔNG nuốt (review Codex 2026-12-21) */
 "    elseif coroutine.status(t.co)=='dead' then thread._tasks[id]=nil\n"
 "    elseif type(y)=='table' and y._moc_wait then t.wake=y._moc_wait else t.wake=now end end end\n"
 "  local p=0 for _ in pairs(thread._tasks) do p=p+1 end for _ in pairs(thread._timers) do p=p+1 end return p end\n"
 /* run_loop(duration_ms): bơm tới khi hết việc hoặc hết thời lượng (timer lặp cần duration). sys.msleep tôn trọng cờ Dừng. */
 "function thread.run_loop(duration_ms) local t0=sys.tick() duration_ms=duration_ms or 0\n"
 "  while true do local p=thread.pump() if p==0 then break end\n"
 "    if duration_ms>0 and (sys.tick()-t0)>=duration_ms then break end sys.msleep(1) end end\n"
 /* timer: tiện ích thời gian (đồng bộ, dựa sys.tick/msleep) + bộ hẹn giờ qua scheduler */
 "timer = {tick=sys.tick, sleep=sys.msleep}\n"
 "function timer.elapsed(fn,...) local t0=sys.tick() fn(...) return sys.tick()-t0 end\n"
 "function timer.after(ms,fn) return thread.timer_start(ms,fn,false) end\n"
 "function timer.every(ms,fn) return thread.timer_start(ms,fn,true) end\n"
 "function timer.cancel(id) return thread.timer_stop(id) end\n"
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
 "      if n > 0 and cnt == n then\n"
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
 "        if n > 0 and cnt == n then\n"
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
 "      elseif hi == 10 then local c,p = sized(pos); local a = {} for i=0,c-1 do a[i+1] = parse(rd(p+i*refSize, refSize), depth+1) end return a\n"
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
 "        elseif tag == 'string' then return '' elseif tag == 'array' then return {}\n"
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
 "        return a\n"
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
 "function sys.alert(msg, title) return dialog.alert(title or '', msg or '') end\n"
 "function sys.input_box(title, msg, default) return dialog.input(title or '', msg or '', default or '') end\n"
 "sys.input_text = sys.input_box\n"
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
 /* screen.ocr_text — tên gốc tham chiếu (= screen.ocr, OCR vùng/toàn màn hình; cần quyền chụp màn hình) */
 "if screen and screen.ocr and not screen.ocr_text then screen.ocr_text = screen.ocr end\n"
 /* vocr.ocr_screen — tên gốc: OCR toàn màn hình = screen.ocr (cần quyền chụp). vocr.ocr_image/ocr_obj là native. */
 "if vocr and screen and screen.ocr and not vocr.ocr_screen then vocr.ocr_screen = screen.ocr end\n"
 /* image.oper_merge — tên gốc: ghép alpha-blend top lên base (= image.merge). */
 "if image and image.merge and not image.oper_merge then image.oper_merge = image.merge end\n"
 /* sys.memory_info — tên gốc: bảng bộ nhớ, dựng từ available/total (used = total-available). */
 "function sys.memory_info() local a=sys.available_memory() local t=sys.total_memory() local u if a and t then u=t-a end return {available=a, total=t, used=u} end\n"
 /* device: alias tên gốc XXTouch cho các hàm đã có (cùng năng lực, khác tên). */
 "if device then\n"
 "  device.vibrator = device.vibrator or device.vibrate\n"               /* vibrator = vibrate */
 "  device.front_orien = device.front_orien or device.orientation\n"     /* front_orien = orientation */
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
 "function sys.net_time(url,timeout) url=url or 'https://www.apple.com'\n"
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
 /* vocr.report_error — ghi lỗi OCR vào LOG CỤC BỘ (kiểm soát dữ liệu: KHÔNG gửi cloud). Trả true. */
 "if vocr then function vocr.report_error(info)\n"
 "  local msg if type(info)=='string' then msg=info elseif info==nil then msg='(nil)' else msg=json.encode(info) end\n"
 "  sys.log('vocr.report_error: '..msg) return true end end\n"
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
 /* require/package SANDBOXED: CHỈ tra package.preload (bảng nội bộ) — KHÔNG nạp file/.so từ đĩa.
    An toàn (không thực thi mã ngoài như http.lua); cho phép `require 'lfs'` / `require 'posix.*'`. */
 "package = { preload = {}, loaded = {} }\n"
 "function require(name)\n"
 "  if package.loaded[name] ~= nil then return package.loaded[name] end\n"
 "  local ld = package.preload[name]\n"
 "  if not ld then error(\"module '\"..tostring(name)..\"' không có (chỉ hỗ trợ module nội bộ an toàn)\") end\n"
 "  local m = ld(name); if m == nil then m = true end\n"
 "  package.loaded[name] = m; return m\n"
 "end\n"
 /* lfs qua require */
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

/* ===================== zip.* (object-model; host = codec ZIPFoundation/STORE ref) =====================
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
    FILE *f = fopen(src,"rb"); if(!f) return luaL_error(L,"zip:add_file mở nguồn thất bại: %s", strerror(errno));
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
        FILE *f = fopen(full,"wb");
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
int moc_auto_run(const char *code, char *out, size_t capacity){
    if(!code || !out || !capacity) return 1;
    out[0]=0;
    if(strlen(code) > 262144){ snprintf(out,capacity,"Script quá dài"); return 1; }
    Mem mem = {0, (size_t)256*1024*1024};
    lua_State *L = lua_newstate(mem_alloc, &mem);
    if(!L){ snprintf(out,capacity,"Thiếu bộ nhớ"); return 1; }
    /* GC THẾ HỆ (generational): đo thực tế (tests/gcbench.c) cho thấy với workload automation
       (rác ngắn hạn mỗi "khung" + cache giữ lại) nhanh hơn ~2-6% VÀ đỉnh RAM thấp hơn ~35% so với
       incremental mặc định — hợp iPhone 6s (2GB/2 lõi) + tránh pause mark dài gây khựng UI.
       Chọn bằng SỐ ĐO, không phỏng đoán. (minor=20, major=100 mặc định cho đỉnh RAM thấp nhất.) */
    lua_gc(L, LUA_GCGEN, 0, 0);
    inputs_reset();
    luaL_requiref(L,"_G",luaopen_base,1);       lua_pop(L,1);
    luaL_requiref(L,"string",luaopen_string,1); lua_pop(L,1);
    luaL_requiref(L,"table",luaopen_table,1);   lua_pop(L,1);
    luaL_requiref(L,"utf8",luaopen_utf8,1);     lua_pop(L,1);
    /* math + coroutine: THUẦN VM/libm, không syscall -> an toàn mở đầy đủ trong sandbox. */
    luaL_requiref(L,"math",luaopen_math,1);     lua_pop(L,1);
    luaL_requiref(L,"coroutine",luaopen_coroutine,1); lua_pop(L,1);
    /* os: mở bản chuẩn rồi GỠ các hàm nguy hiểm/không hợp sandbox automation.
       GIỮ: time/date/clock/difftime (thuần libc, chỉ đọc giờ).
       GỠ: execute/exit (chạy shell / thoát process host), remove/rename (ghi FS ngoài sandbox — đã có namespace file),
           tmpname (tạo tên tạm toàn cục), getenv (rò môi trường), setlocale (đổi locale toàn app). */
    luaL_requiref(L,"os",luaopen_os,1);
    {
        static const char *os_drop[]={"execute","exit","remove","rename","tmpname","getenv","setlocale",NULL};
        for(int i=0; os_drop[i]; i++){ lua_pushnil(L); lua_setfield(L,-2,os_drop[i]); }
    }
    lua_pop(L,1);

    static const luaL_Reg touchfns[]={{"down",l_touch_down},{"move",l_touch_move},{"up",l_touch_up},
        {"show_pose",l_touch_show_pose},{NULL,NULL}};   /* show_pose: READY-PENDING-PERMISSION */
    static const luaL_Reg keyfns[]  ={{"down",l_key_down},{"up",l_key_up},
        {"send_text",l_key_send_text},{NULL,NULL}};     /* send_text: READY-PENDING-PERMISSION (IME/HID) */
    static const luaL_Reg accelfns[]={{"simulate",l_accel_simulate},{"shake",l_accel_shake},
        {"rotate_home_on_top",l_accel_rot_top},{"rotate_home_on_bottom",l_accel_rot_bottom},
        {"rotate_home_on_left",l_accel_rot_left},{"rotate_home_on_right",l_accel_rot_right},{NULL,NULL}};
    static const luaL_Reg screenfns[]={{"size",l_screen_size},{"snapshot",l_screen_snapshot},{"image",l_screen_image},{"color",l_screen_color},
        {"get_color",l_screen_get_color},{"width",l_screen_width},{"height",l_screen_height},
        {"find_color",l_screen_find_color},{"is_colors",l_screen_is_colors},{"find_image",l_screen_find_image},{"ocr",l_screen_ocr},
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
        {"language",l_sys_language},{"version",l_sys_version_app},{"xtversion",l_sys_version_app},{"osversion",l_sys_osversion},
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
        {"frame",l_webview_frame},{"hide",l_webview_hide},{"destroy",l_webview_destroy},{NULL,NULL}};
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
        {"type",l_device_type},{"play_sound",l_device_play_sound},{NULL,NULL}};
    static const luaL_Reg httpfns[]={{"get",l_http_get},{"post",l_http_post},
        {"request",l_http_request},{"download",l_http_download},{NULL,NULL}};
    static const luaL_Reg ftpfns[]={{"download",l_ftp_download},{"upload",l_ftp_upload},{NULL,NULL}};
    static const luaL_Reg dialogfns[]={{"alert",l_dialog_alert},{"input",l_dialog_input},
        {"confirm",l_dialog_confirm},{NULL,NULL}};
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
        {"from_image",l_cv_from_image},{"to_image",l_cv_to_image},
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
        {"request",l_perm_request},{"list",l_perm_list},{NULL,NULL}};   /* Permission Manager */
    static const luaL_Reg clearfns[]={{"cookies",l_clear_cookies},{"caches",l_clear_caches},
        {"keychain",l_clear_keychain},{NULL,NULL}};   /* clear.* OWN-SCOPE (dữ liệu chính app) */
    g_img_native_bytes = 0;   /* reset ngân sách bộ nhớ ảnh cho lần chạy này */
    reg(L,"touch",touchfns); reg(L,"key",keyfns); reg(L,"screen",screenfns); reg(L,"sys",sysfns);
    reg(L,"accelerometer",accelfns);  /* READY-PENDING-PERMISSION: mô phỏng cảm biến (cần entitlement/host) */
    reg(L,"json",jsonfns); reg(L,"utils",utilsfns); reg(L,"file",filefns); reg(L,"clipboard",clipfns);
    reg(L,"pasteboard",pbfns);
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
        {"merge",l_img_merge},{"compare",l_img_compare},{"png",l_img_png},{NULL,NULL}};
    luaL_newmetatable(L, IMG_MT);
    lua_pushcfunction(L, img_gc); lua_setfield(L,-2,"__gc");
    lua_newtable(L); luaL_setfuncs(L, imgmethods, 0); lua_setfield(L,-2,"__index");
    lua_pushstring(L, "moc.image"); lua_setfield(L,-2,"__name");
    lua_pop(L,1);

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

    if(luaL_dostring(L,PRELUDE)){ snprintf(out,capacity,"prelude: %s",lua_tostring(L,-1)); free_frame(); lua_close(L); return 1; }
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
    lua_pop(L,2);

    /* ---- 54 API gốc PLATFORM-UNSUPPORTED (iOS non-JB): gọi được + trả lỗi rõ, không crash,
       không giả PASS. Giữ nguyên danh sách đối chiếu (docs/MISSING-FUNCTIONS.md §A). Chạy SAU
       mọi reg/PRELUDE -> chỉ thêm tên chưa có, không ghi đè impl thật. ---- */
    {
        static const char *const app_unsup[] = {"all_procs","bundles","close","front_bid","front_pid",
            "input_text","install","is_running","mem_base_address","mem_find","mem_read","mem_write",
            "pid_for_bid","png_data_for_bid","quit","run","set_speed_add","uninstall", NULL};
        /* 'is_vpn_on' ĐÃ GỠ: có cách CÔNG KHAI (getifaddrs dò giao diện tunnel) -> l_device_is_vpn_on. */
        static const char *const dev_unsup[] = {"assistive_touch_on","assistive_touch_off","is_orien_locked",
            "is_screen_locked","lock_orien","lock_screen","reduce_motion_on","reduce_motion_off",
            "serial_number","set_name","set_volume","turn_on_airplane","turn_off_airplane","turn_on_bluetooth",
            "turn_off_bluetooth","turn_on_data","turn_off_data","turn_on_vpn","turn_off_vpn","turn_on_wifi",
            "turn_off_wifi","udid","unlock_orien","unlock_screen","wifi_mac", NULL};
        /* 'pasteboard' ĐÃ GỠ khỏi danh sách: có tương đương CHÍNH THỨC (UIPasteboard.general.items=[])
           -> triển khai thật = alias clipboard.clear trong PRELUDE (review 2026-12-21). */
        /* cookies/caches/keychain ĐÃ GỠ -> clearfns OWN-SCOPE (bảo vệ license/config). Còn lại vẫn unsup:
           all_keychain/all_photos/app_data (phạm vi hệ thống hoặc phá dữ liệu người dùng), idfav. */
        static const char *const clear_unsup[] = {"all_keychain","all_photos","app_data",
            "idfav", NULL};
        static const char *const gps_unsup[] = {"clear","fake", NULL};
        reg_unsupported(L,"app",app_unsup);
        reg_unsupported(L,"device",dev_unsup);
        reg_unsupported(L,"clear",clear_unsup);
        reg_unsupported(L,"gps",gps_unsup);
    }

    lua_sethook(L,hook,LUA_MASKCOUNT,2000);
    int err = luaL_loadbufferx(L,code,strlen(code),"MocAuto","t");
    if(!err) err = lua_pcall(L,0,0,0);
    if(err){ const char *m = lua_tostring(L,-1); snprintf(out,capacity,"%s", m ? m : "lỗi không rõ"); }
    release_inputs();   /* nhả mọi chạm/phím còn giữ khi dừng/lỗi */
    free_frame();
    lua_close(L);
    return err ? 1 : 0;
}
