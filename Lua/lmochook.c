/*
** lmochook.c — tiện ích nhỏ của XtouchPR cho Lua 5.4.7. KHÔNG phải mã gốc Lua.
**
** 1) moc_lua_hook_rearm — luaD_hook đặt L->allowhook = 0 trong lúc gọi hook và chỉ đặt lại 1 khi hook TRẢ VỀ bình
**    thường. Hook của engine ném lỗi (nút Dừng, os.exit, os.restart) bằng longjmp -> allowhook kẹt 0 tới khi một
**    pcall/resume phục hồi: __close và handler chạy trong lúc đó KHÔNG có hook (review Codex R13-02). Hàm này trả
**    allowhook về 1 ngay trước longjmp rời hook — giống trạng thái sau khi hook trả về. Không cấp phát gì sau lời gọi
**    (thông báo lỗi đã dựng xong) nên hook không bị gọi lồng.
**
** 2) moc_safe_fopen / moc_special_path — MỌI chỗ mở tệp theo tên của Lua (io.open/lines/input/output, loadfile,
**    dofile, require) và của engine (file.*, zip) đi qua đây: open(O_NONBLOCK) rồi fstat trên CHÍNH fd đó — chỉ nhận
**    tệp thường, thư mục và thiết bị không bao giờ chặn (/dev/null, /dev/random, /dev/urandom). FIFO/socket/tty/pty
**    bị từ chối TRƯỚC khi có lần đọc/ghi nào có thể chặn vô hạn trong C (hook đếm lệnh không chạy -> Dừng vô hiệu).
**    Không có khe giữa "kiểm" và "mở" (review Codex R13-01, R14-01, R14-05). /dev/zero bị loại: đọc 'a'/'l' không
**    bao giờ kết thúc (R14-06).
*/
#define lmochook_c
#define LUA_CORE

#include "lprefix.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#include "lua.h"
#include "lstate.h"
#include "lgc.h"

#ifndef O_CLOEXEC
#define O_CLOEXEC 0
#endif

void moc_lua_hook_rearm (lua_State *L);
void moc_lua_emergency_gc (lua_State *L);
int moc_lua_hook_allow (lua_State *L, int on);
FILE *moc_safe_fopen (const char *fname, const char *mode);

/* 3) Móc kiểm hủy sau resume (Lua/lcorolib.c). NULL = Lua gốc; engine (iOS/AutoBridge.c) đặt khi mở thư viện. */
void (*moc_co_resume_check) (lua_State *L) = NULL;
const char *moc_special_path (const char *path);

void moc_lua_hook_rearm (lua_State *L) {
  L->allowhook = 1;
}

/* 4) moc_lua_hook_allow — đặt L->allowhook (bật/tắt phát hook trên luồng), trả giá trị cũ. Phiên gỡ lỗi của engine bật
**    lại trong lúc chạy HÀM HOOK NGƯỜI DÙNG để hook đếm lệnh của engine (Dừng/Tạm dừng) vẫn cắt được hàm hook lặp vô hạn
**    (review Codex R33-01); engine tự chặn gọi lồng hook người dùng. Trả về đúng giá trị cũ trước khi luaD_hook tiếp tục. */
int moc_lua_hook_allow (lua_State *L, int on) {
  int old = L->allowhook;
  L->allowhook = on ? 1 : 0;
  return old;
}

/* 5) moc_lua_emergency_gc — dọn rác KHẨN CẤP như luaM_malloc_ khi bộ cấp phát từ chối: không chạy finalizer (người dùng không chen được vào giữa một lần đọc tệp),
**    không làm gì khi đang ở trong GC hoặc state chưa dựng xong. Cho bộ đệm luaL_Buffer (lauxlib.c resizebox), vốn gọi thẳng bộ cấp phát. */
void moc_lua_emergency_gc (lua_State *L) {
  global_State *g = G(L);
  if (completestate(g) && !g->gcstopem) luaC_fullgc(L, 1);
}

/* Thiết bị ký tự được phép: trả lời ngay mỗi lần đọc VÀ có giới hạn tự nhiên cho read('a')/read('l'). */
static int chr_allowed (dev_t rdev) {
  static const char *const ok[] = {"/dev/null", "/dev/random", "/dev/urandom", NULL};
  int i;
  for (i = 0; ok[i]; i++) {
    struct stat s;
    if (stat(ok[i], &s) == 0 && S_ISCHR(s.st_mode) && s.st_rdev == rdev) return 1;
  }
  return 0;
}

static int mode_allowed (const struct stat *st) {
  if (S_ISREG(st->st_mode) || S_ISDIR(st->st_mode)) return 1;
  return S_ISCHR(st->st_mode) && chr_allowed(st->st_rdev);
}

static const char *const special_msg =
  "tệp đặc biệt (FIFO/socket/thiết bị) không được hỗ trợ — có thể chặn vô hạn";

/* Kiểm SỚM theo tên (để báo lỗi rõ); KHÔNG thay cho moc_safe_fopen. NULL = không phải tệp đặc biệt (hoặc chưa có). */
const char *moc_special_path (const char *path) {
  struct stat st;
  if (path == NULL || stat(path, &st) != 0) return NULL;
  return mode_allowed(&st) ? NULL : special_msg;
}

FILE *moc_safe_fopen (const char *fname, const char *mode) {
  int flags, fd, plus, e;
  struct stat st;
  FILE *f;
  if (fname == NULL || mode == NULL) { errno = EINVAL; return NULL; }
  plus = strchr(mode, '+') != NULL;
  switch (mode[0]) {
    case 'r': flags = plus ? O_RDWR : O_RDONLY; break;
    case 'w': flags = (plus ? O_RDWR : O_WRONLY) | O_CREAT | O_TRUNC; break;
    case 'a': flags = (plus ? O_RDWR : O_WRONLY) | O_CREAT | O_APPEND; break;
    default: errno = EINVAL; return NULL;
  }
  fd = open(fname, flags | O_NONBLOCK | O_CLOEXEC, 0666);
  if (fd < 0) return NULL;
  if (fstat(fd, &st) != 0) { e = errno; close(fd); errno = e; return NULL; }
  if (!mode_allowed(&st)) { close(fd); errno = EOPNOTSUPP; return NULL; }
  e = fcntl(fd, F_GETFL);
  if (e != -1) (void)fcntl(fd, F_SETFL, e & ~O_NONBLOCK);  /* tệp thường: không đổi hành vi; thiết bị: đọc chặn như cũ */
  f = fdopen(fd, mode);
  if (f == NULL) { e = errno; close(fd); errno = e; }
  return f;
}
