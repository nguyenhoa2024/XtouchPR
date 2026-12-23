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
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#include "lua.h"
#include "lstate.h"
#include "lgc.h"
#include "mocpath.h"

#ifndef O_CLOEXEC
#define O_CLOEXEC 0
#endif

void moc_lua_hook_rearm (lua_State *L);
void moc_lua_emergency_gc (lua_State *L);
int moc_lua_hook_allow (lua_State *L, int on);
FILE *moc_safe_fopen (const char *fname, const char *mode);
void moc_lua_poll (lua_State *L);
void moc_lua_finalizers (lua_State *L, int on);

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

/* 6) moc_lua_poll: C code that runs for a long time inside ONE call (backtracking match, find, LPeg) executes no VM instruction, so the count hook never fires and
**    Stop, Pause and deadlines do nothing. Those loops call this every 65,536 steps; it invokes the current hook as one count event. The hook may raise. */
void moc_lua_poll (lua_State *L) {
  lua_Hook h = L->hook;
  if (h && (L->hookmask & LUA_MASKCOUNT) && L->allowhook && lua_checkstack(L, LUA_MINSTACK)) {
    lua_Debug ar;
    memset(&ar, 0, sizeof ar);
    ar.event = LUA_HOOKCOUNT;
    ar.currentline = -1;
    ar.i_ci = L->ci;
    h(L, &ar);
  }
}

/* 7) moc_lua_finalizers: collectgarbage() runs the finalizers written in Lua as well, which otherwise wait for the end of the running C function (lgc.c, nextfin). */
void moc_lua_finalizers (lua_State *L, int on) {
  G(L)->finlua += on ? 1 : -1;
}

/* 8) moc_path_map / moc_path_home: see mocpath.h. Every thread that maps paths has called moc_path_home first (or was started by one that has), so the lock there also orders its reads. */
static char path_home[MOC_PATH_MAX];
static pthread_mutex_t path_mu = PTHREAD_MUTEX_INITIALIZER;
void moc_path_home (const char *home) {
  size_t n = home ? strlen(home) : 0;
  while (n > 1 && home[n - 1] == '/') n--;
  if (n >= sizeof path_home || home == NULL || home[0] != '/') n = 0;
  pthread_mutex_lock(&path_mu);
  if (strlen(path_home) != n || (n && memcmp(path_home, home, n) != 0)) {
    if (n) memcpy(path_home, home, n);
    path_home[n] = '\0';
  }
  pthread_mutex_unlock(&path_mu);
}
/* Next component of s and its length (0 = end). Repeated slashes and "." mean nothing, as in the kernel. */
static const char *path_comp (const char *s, size_t *n) {
  for (;;) {
    while (*s == '/') s++;
    *n = strcspn(s, "/");
    if (*n != 1 || *s != '.') return s;
    s++;
  }
}
static int comp_is (const char *s, size_t n, const char *w) { return strlen(w) == n && memcmp(s, w, n) == 0; }
/* What follows [/private]/var[/jb/var]/mobile/Media/1ferver in p ("" or "/..."); NULL = another folder. */
static const char *past_original (const char *p, int *jb) {
  static const char *const want[] = {"var", "mobile", "Media", "1ferver"};
  size_t n, k;
  int i;
  const char *s = path_comp(p, &n), *t;
  *jb = 0;
  if (comp_is(s, n, "private")) s = path_comp(s + n, &n);
  if (comp_is(s, n, "var")) {
    t = path_comp(s + n, &k);
    if (comp_is(t, k, "jb")) { s = path_comp(t + k, &n); *jb = 1; }
  }
  for (i = 0; ; i++) {
    if (!comp_is(s, n, want[i])) return NULL;
    if (i == 3) return s + n;
    s = path_comp(s + n, &n);
  }
}
/* Does ".." lead above the folder s starts in? */
static int climbs (const char *s) {
  size_t n;
  long depth = 0;
  for (s = path_comp(s, &n); n; s = path_comp(s + n, &n)) {
    if (!comp_is(s, n, "..")) depth++;
    else if (--depth < 0) return 1;
  }
  return 0;
}
/* The working directory when it is a folder only root may enter (mocroot.c, mp_chdir). */
static char path_folder[MOC_PATH_MAX];
static atomic_int path_apart;
void moc_path_folder (const char *folder) {
  if (folder == NULL && !atomic_load(&path_apart)) return;
  pthread_mutex_lock(&path_mu);
  if (folder && strlen(folder) < sizeof path_folder) strcpy(path_folder, folder);
  atomic_store(&path_apart, folder != NULL);
  pthread_mutex_unlock(&path_mu);
}
int moc_path_here (char *buf, size_t cap) {
  int ok;
  if (!atomic_load(&path_apart)) return 0;
  pthread_mutex_lock(&path_mu);
  ok = atomic_load(&path_apart) && strlen(path_folder) < cap;
  if (ok) strcpy(buf, path_folder);
  pthread_mutex_unlock(&path_mu);
  return ok;
}
static const char *join_folder (const char *p, char *buf) {
  size_t n;
  if (*p == '\0' || !moc_path_here(buf, MOC_PATH_MAX)) return p;
  n = strlen(buf);
  if (n + strlen(p) + 2 > MOC_PATH_MAX) return p;
  if (n > 1) buf[n++] = '/';
  strcpy(buf + n, p);
  return buf;
}
const char *moc_path_map (const char *p, char *buf) {
  const char *rest;
  size_t h, r;
  int jb;
  if (p == NULL) return p;
  if (p[0] != '/') return atomic_load(&path_apart) ? join_folder(p, buf) : p;
  if (path_home[0] == '\0') return p;
  rest = past_original(p, &jb);
  if (rest == NULL || climbs(rest)) return p;  /* 1ferver/../x is a path outside the folder: leave it alone */
  if (!jb && strcmp(path_home, "/var/mobile/Media/1ferver") == 0) return p;  /* already using the original location */
  h = strlen(path_home); r = strlen(rest);
  if (h + r >= MOC_PATH_MAX) return p;
  memcpy(buf, path_home, h); memcpy(buf + h, rest, r + 1);
  return buf;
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

/* Disks answer every read and have an end: block devices, and the raw ones of Apple systems (character devices that share their number). */
static int mode_allowed (const struct stat *st) {
  struct stat raw;
  if (S_ISREG(st->st_mode) || S_ISDIR(st->st_mode) || S_ISBLK(st->st_mode)) return 1;
  if (!S_ISCHR(st->st_mode)) return 0;
  return chr_allowed(st->st_rdev) || (stat("/dev/rdisk0", &raw) == 0 && S_ISCHR(raw.st_mode) && raw.st_rdev >> 8 == st->st_rdev >> 8);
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
