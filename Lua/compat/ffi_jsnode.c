/* ffi_jsnode.c: the native half of the Node-like runtime of a jscore context (docs/ORIGINAL-20261225.md, "jscore"). The runtime itself is JavaScript (Lua/compat/jsnode/, embedded by
   jsnode_embed.c); it gets one object of the functions below: the log, the clock, files, the system and the process. Results are plain values; a failed system call answers the negative
   errno, which the JavaScript turns into the error Node would throw (code, errno, syscall, path).
     log(text)  now() -> ms  sleep(ms)  source(name) -> text  errname(errno) -> "ENOENT", text
     stat(path, follow) / fstat(fd) -> [dev, mode, nlink, uid, gid, rdev, blksize, ino, size, blocks, atimeMs, mtimeMs, ctimeMs, birthtimeMs]
     open(path, flags, mode) -> fd  close  read(fd, bytes, offset, length, position) -> n  write(...)  fsync  fdatasync  ftruncate
     readdir(path) -> [name, type, ...]  mkdir  rmdir  unlink  rename  chmod  lchmod  chown  lchown  utimes  lutimes  truncate  symlink  readlink  realpath  link  access  mkdtemp  copyfile
     interfaces() -> [[name, family, address, netmask, hardware address, loopback, scope]…]   uname() -> [sysname, nodename, release, version, machine]  hostname()  sysinfo() -> [cpus, totalmem, freemem, uptime, load1, load5, load15]  user() -> [uid, gid, name, home, shell]
     pid()  cwd()  chdir(path)  env() -> [name, value, ...]  constants -> {O_RDONLY, ...} */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif
#include "ffi_jscore.h"
#include <arpa/inet.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <netinet/in.h>
#include <pwd.h>
#include <stdio.h>
#include <stdlib.h>
#include <pthread.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/utsname.h>
#include <time.h>
#include <unistd.h>
#if defined(__APPLE__)
#include <net/if_dl.h>
#include <sys/sysctl.h>
#include <TargetConditionals.h>
#else
#include <netpacket/packet.h>
#endif

extern void moc_host_log(const char *m);
#include "HostPool.h"
#include "mocpath.h"                                                     /* after every system header: hard-coded original paths, and the root helper where the system refuses the app */
extern int moc_host_should_stop(void);
extern char **environ;

#define NATIVE(name) static Val name(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception)
#define UNUSED (void)function; (void)self; (void)exception; (void)count; (void)args
static double num(Ctx ctx, size_t count, const Val args[], size_t i, double def) { return i < count && JSValueGetType(ctx, args[i]) == 3 ? JSValueToNumber(ctx, args[i], NULL) : def; }
/* The text of an argument as UTF-8, to be freed; NULL when it is not there. */
static char *str(Ctx ctx, size_t count, const Val args[], size_t i) {
  Str s = i < count ? JSValueToStringCopy(ctx, args[i], NULL) : NULL;
  if (!s) return NULL;
  size_t n = JSStringGetMaximumUTF8CStringSize(s);
  char *p = malloc(n ? n : 1);
  if (p) { p[0] = 0; JSStringGetUTF8CString(s, p, n); }
  JSStringRelease(s);
  return p;
}
static Val number(Ctx ctx, double d) { return JSValueMakeNumber(ctx, d); }
static Val failed(Ctx ctx) { return JSValueMakeNumber(ctx, -(double)(errno ? errno : EIO)); }
static Val done(Ctx ctx, long r) { return r < 0 ? failed(ctx) : JSValueMakeNumber(ctx, (double)r); }
static Val string(Ctx ctx, const char *p) { Str s = JSStringCreateWithUTF8CString(p ? p : ""); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
static Val list(Ctx ctx, size_t n, const Val *v) { return JSObjectMakeArray(ctx, n, v, NULL); }
/* The bytes of a typed array argument: NULL when it is none or the library cannot tell. */
static unsigned char *bytes(Ctx ctx, size_t count, const Val args[], size_t i, size_t *size) {
  Val error = NULL;
  if (i >= count || JSValueGetType(ctx, args[i]) != 5 || !JSObjectGetTypedArrayBytesPtr || !JSObjectGetTypedArrayByteLength) return NULL;
  Obj o = (Obj)(uintptr_t)args[i];
  *size = JSObjectGetTypedArrayByteLength(ctx, o, &error);
  if (error) return NULL;
  unsigned char *p = JSObjectGetTypedArrayBytesPtr(ctx, o, &error);
  if (p && !error && JSObjectGetTypedArrayByteOffset) p += JSObjectGetTypedArrayByteOffset(ctx, o, &error);      /* a view into a larger buffer (Buffer.slice, subarray) */
  return error ? NULL : p;
}

NATIVE(n_log) { UNUSED; char *s = str(ctx, count, args, 0); if (s) { moc_host_log(s); free(s); } return JSValueMakeUndefined(ctx); }
static double clock_ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec * 1000 + (double)t.tv_nsec / 1e6; }
NATIVE(n_now) { UNUSED; return number(ctx, clock_ms()); }
NATIVE(n_sleep) {                                                        /* in slices: Stop ends it */
  UNUSED;
  double end = clock_ms() + num(ctx, count, args, 0, 0), left;
  while ((left = end - clock_ms()) > 0 && !moc_host_should_stop()) usleep(left > 20 ? 20000 : (useconds_t)(left * 1000) + 1);
  return JSValueMakeUndefined(ctx);
}
NATIVE(n_source) {
  UNUSED;
  char *name = str(ctx, count, args, 0);
  size_t size = 0;
  const char *p = name ? moc_jsnode_source(name, &size) : NULL;
  free(name);
  return p ? string(ctx, p) : JSValueMakeUndefined(ctx);
}
NATIVE(n_errname) {
  UNUSED;
  static const struct { int e; const char *name; } names[] = {
#define E(x) {x, #x},
    E(EPERM) E(ENOENT) E(ESRCH) E(EINTR) E(EIO) E(ENXIO) E(E2BIG) E(ENOEXEC) E(EBADF) E(ECHILD) E(EAGAIN) E(ENOMEM) E(EACCES) E(EFAULT) E(EBUSY) E(EEXIST) E(EXDEV) E(ENODEV) E(ENOTDIR) E(EISDIR)
    E(EINVAL) E(ENFILE) E(EMFILE) E(ENOTTY) E(ETXTBSY) E(EFBIG) E(ENOSPC) E(ESPIPE) E(EROFS) E(EMLINK) E(EPIPE) E(EDOM) E(ERANGE) E(EDEADLK) E(ENAMETOOLONG) E(ENOLCK) E(ENOSYS) E(ENOTEMPTY) E(ELOOP)
    E(ENOTSUP) E(EOVERFLOW) E(ETIMEDOUT) E(ECONNREFUSED) E(ECONNRESET) E(EADDRINUSE) E(EADDRNOTAVAIL) E(ENOTCONN) E(EISCONN) E(ENETUNREACH) E(EHOSTUNREACH) E(EALREADY) E(EINPROGRESS) E(ENOTSOCK) E(EMSGSIZE)
#undef E
  };
  int e = (int)num(ctx, count, args, 0, 0);
  const char *name = "UNKNOWN";
  for (size_t i = 0; i < sizeof names / sizeof *names; i++) if (names[i].e == e) { name = names[i].name; break; }
  char text[128];
#if defined(__APPLE__) || !defined(_GNU_SOURCE)
  if (strerror_r(e, text, sizeof text)) snprintf(text, sizeof text, "Unknown error %d", e);
  const char *t = text;
#else
  const char *t = strerror_r(e, text, sizeof text);
#endif
  Val v[2] = {string(ctx, name), string(ctx, t)};                              /* the system's own text, as XXTouch shows it */
  return list(ctx, 2, v);
}

static double ms_of(struct timespec t) { return (double)t.tv_sec * 1000 + (double)t.tv_nsec / 1e6; }
static Val stat_list(Ctx ctx, const struct stat *st) {
#if defined(__APPLE__)
  double a = ms_of(st->st_atimespec), m = ms_of(st->st_mtimespec), c = ms_of(st->st_ctimespec), b = ms_of(st->st_birthtimespec);
#else
  double a = ms_of(st->st_atim), m = ms_of(st->st_mtim), c = ms_of(st->st_ctim), b = c;
#endif
  double d[14] = {(double)st->st_dev, (double)st->st_mode, (double)st->st_nlink, (double)st->st_uid, (double)st->st_gid, (double)st->st_rdev, (double)st->st_blksize, (double)st->st_ino, (double)st->st_size,
                  (double)st->st_blocks, a, m, c, b};
  Val v[14];
  for (int i = 0; i < 14; i++) v[i] = number(ctx, d[i]);
  return list(ctx, 14, v);
}
NATIVE(n_stat) {
  UNUSED;
  char *path = str(ctx, count, args, 0);
  struct stat st;
  int r = !path ? (errno = EINVAL, -1) : (count > 1 && JSValueToBoolean(ctx, args[1])) ? stat(path, &st) : lstat(path, &st);
  free(path);
  return r ? failed(ctx) : stat_list(ctx, &st);
}
NATIVE(n_fstat) { UNUSED; struct stat st; return fstat((int)num(ctx, count, args, 0, -1), &st) ? failed(ctx) : stat_list(ctx, &st); }
/* The files and pipes a context has open: Node's go with its process, these when the context goes. A number that names another file by then was closed elsewhere and is left alone. */
typedef struct { Obj of; int fd; dev_t dev; ino_t ino; } Open;
static Open *opened;
static size_t open_count, open_room;
static pthread_mutex_t open_mu = PTHREAD_MUTEX_INITIALIZER;
int moc_js_fd(Ctx ctx, int fd, int keep) {                               /* 0: no memory, fd is closed */
  Obj of = JSContextGetGlobalObject(ctx);
  struct stat st;
  int ok = 1;
  pthread_mutex_lock(&open_mu);
  for (size_t i = 0; i < open_count; i++) if (opened[i].fd == fd) { opened[i] = opened[--open_count]; break; }
  if (keep && !fstat(fd, &st)) {
    if (open_count == open_room) { size_t n = open_room ? open_room * 2 : 16; Open *p = realloc(opened, n * sizeof *p); if (p) { opened = p; open_room = n; } else ok = 0; }
    if (ok) opened[open_count++] = (Open){of, fd, st.st_dev, st.st_ino}; else close(fd);
  }
  pthread_mutex_unlock(&open_mu);
  return ok;
}
void moc_jsnode_release(Ctx ctx) {
  Obj of = JSContextGetGlobalObject(ctx);
  struct stat st;
  pthread_mutex_lock(&open_mu);
  for (size_t i = 0; i < open_count;) if (opened[i].of != of) i++; else { Open o = opened[i]; opened[i] = opened[--open_count]; if (!fstat(o.fd, &st) && st.st_dev == o.dev && st.st_ino == o.ino) close(o.fd); }
  pthread_mutex_unlock(&open_mu);
}
/* As the engine's io.open: a FIFO, a socket or a device could block the script for ever, so they are refused. */
NATIVE(n_open) {
  UNUSED;
  char *path = str(ctx, count, args, 0);
  struct stat st;
  int fd = path ? open(path, (int)num(ctx, count, args, 1, O_RDONLY) | O_NONBLOCK | O_CLOEXEC, (mode_t)num(ctx, count, args, 2, 0666)) : (errno = EINVAL, -1);
  free(path);
  if (fd >= 0 && (fstat(fd, &st) || !(S_ISREG(st.st_mode) || S_ISDIR(st.st_mode)))) { close(fd); errno = EACCES; fd = -1; }
  if (fd >= 0) fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) & ~O_NONBLOCK);
  if (fd >= 0 && !moc_js_fd(ctx, fd, 1)) { fd = -1; errno = ENOMEM; }
  return done(ctx, fd);
}
NATIVE(n_close) { UNUSED; int fd = (int)num(ctx, count, args, 0, -1); moc_js_fd(ctx, fd, 0); return done(ctx, close(fd)); }
static Val transfer(Ctx ctx, size_t count, const Val args[], int out) {
  size_t size = 0;
  unsigned char *p = bytes(ctx, count, args, 1, &size);
  double offset = num(ctx, count, args, 2, 0), length = num(ctx, count, args, 3, 0), position = num(ctx, count, args, 4, -1);
  int fd = (int)num(ctx, count, args, 0, -1);
  if (length == 0) return number(ctx, 0);
  if (!p) { errno = ENOSYS; return failed(ctx); }
  if (offset < 0 || length < 0 || offset + length > (double)size) { errno = EINVAL; return failed(ctx); }
  ssize_t n;
  do n = out ? (position < 0 ? write(fd, p + (size_t)offset, (size_t)length) : pwrite(fd, p + (size_t)offset, (size_t)length, (off_t)position))
             : (position < 0 ? read(fd, p + (size_t)offset, (size_t)length) : pread(fd, p + (size_t)offset, (size_t)length, (off_t)position));
  while (n < 0 && errno == EINTR);
  return done(ctx, (long)n);
}
NATIVE(n_read) { UNUSED; return transfer(ctx, count, args, 0); }
NATIVE(n_write) { UNUSED; return transfer(ctx, count, args, 1); }
NATIVE(n_fsync) { UNUSED; return done(ctx, fsync((int)num(ctx, count, args, 0, -1))); }
NATIVE(n_ftruncate) { UNUSED; return done(ctx, ftruncate((int)num(ctx, count, args, 0, -1), (off_t)num(ctx, count, args, 1, 0))); }
NATIVE(n_readdir) {                                                      /* name, kind (1 file, 2 folder, 3 link, 0 other), ... */
  UNUSED;
  char *path = str(ctx, count, args, 0);
  DIR *d = path ? opendir(path) : NULL;
  if (!d) { int e = path ? errno : EINVAL; free(path); errno = e; return failed(ctx); }
  Obj out = JSObjectMakeArray(ctx, 0, NULL, NULL);
  struct dirent *e;
  unsigned at = 0;
  while ((e = readdir(d))) {
    if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
    int kind = e->d_type == DT_REG ? 1 : e->d_type == DT_DIR ? 2 : e->d_type == DT_LNK ? 3 : 0;
    if (e->d_type == DT_UNKNOWN) {
      struct stat st;
      size_t len = strlen(path) + strlen(e->d_name) + 2;
      char *full = malloc(len);
      if (full) { snprintf(full, len, "%s/%s", path, e->d_name); if (!lstat(full, &st)) kind = S_ISREG(st.st_mode) ? 1 : S_ISDIR(st.st_mode) ? 2 : S_ISLNK(st.st_mode) ? 3 : 0; free(full); }
    }
    JSObjectSetPropertyAtIndex(ctx, out, at++, string(ctx, e->d_name), NULL);
    JSObjectSetPropertyAtIndex(ctx, out, at++, number(ctx, kind), NULL);
  }
  closedir(d); free(path);
  return out;
}
#define PATH1(name, call) NATIVE(name) { UNUSED; char *a = str(ctx, count, args, 0); long r = a ? (long)(call) : (errno = EINVAL, -1L); int e = errno; free(a); errno = e; return done(ctx, r); }
#define PATH2(name, call) NATIVE(name) { UNUSED; char *a = str(ctx, count, args, 0), *b = str(ctx, count, args, 1); long r = a && b ? (long)(call) : (errno = EINVAL, -1L); int e = errno; free(a); free(b); errno = e; return done(ctx, r); }
PATH1(n_mkdir, mkdir(a, (mode_t)num(ctx, count, args, 1, 0777)))
PATH1(n_rmdir, rmdir(a))
PATH1(n_unlink, unlink(a))
PATH2(n_rename, rename(a, b))
PATH1(n_chmod, chmod(a, (mode_t)num(ctx, count, args, 1, 0)))
#if defined(__APPLE__)
PATH1(n_lchmod, lchmod(a, (mode_t)num(ctx, count, args, 1, 0)))
#else
static int link_mode(const char *path, mode_t m) { MOC_P1(path); return fchmodat(AT_FDCWD, path, m, AT_SYMLINK_NOFOLLOW); }
PATH1(n_lchmod, link_mode(a, (mode_t)num(ctx, count, args, 1, 0)))
#endif
PATH1(n_chown, chown(a, (uid_t)num(ctx, count, args, 1, -1), (gid_t)num(ctx, count, args, 2, -1)))
PATH1(n_lchown, lchown(a, (uid_t)num(ctx, count, args, 1, -1), (gid_t)num(ctx, count, args, 2, -1)))
PATH1(n_truncate, truncate(a, (off_t)num(ctx, count, args, 1, 0)))
PATH2(n_symlink, symlink(a, b))
PATH2(n_link, link(a, b))
PATH1(n_access, access(a, (int)num(ctx, count, args, 1, F_OK)))
static int set_times(const char *path, double at, double mt, int follow) {      /* seconds */
  struct timespec t[2] = {{(time_t)at, (long)((at - (double)(time_t)at) * 1e9)}, {(time_t)mt, (long)((mt - (double)(time_t)mt) * 1e9)}};
  MOC_P1(path);
  int r = utimensat(AT_FDCWD, path, t, follow ? 0 : AT_SYMLINK_NOFOLLOW);
  if (r && follow && (errno == EACCES || errno == EPERM || errno == EROFS)) { struct utimbuf u = {(time_t)at, (time_t)mt}; return utime(path, &u); }      /* the root helper knows whole seconds */
  return r;
}
PATH1(n_utimes, set_times(a, num(ctx, count, args, 1, 0), num(ctx, count, args, 2, 0), 1))
PATH1(n_lutimes, set_times(a, num(ctx, count, args, 1, 0), num(ctx, count, args, 2, 0), 0))
NATIVE(n_readlink) {
  UNUSED;
  char *path = str(ctx, count, args, 0), out[4096];
  ssize_t n = path ? readlink(path, out, sizeof out - 1) : (errno = EINVAL, -1);
  int e = errno;
  free(path);
  if (n < 0) { errno = e; return failed(ctx); }
  out[n] = 0;
  return string(ctx, out);
}
NATIVE(n_realpath) {
  UNUSED;
  char *path = str(ctx, count, args, 0), *out = path ? realpath(path, NULL) : (errno = EINVAL, (char *)NULL);
  int e = errno;
  free(path);
  if (!out) { errno = e; return failed(ctx); }
  Val v = string(ctx, out);
  free(out);
  return v;
}
NATIVE(n_mkdtemp) {
  UNUSED;
  char *prefix = str(ctx, count, args, 0);
  size_t n = prefix ? strlen(prefix) : 0;
  char *name = prefix ? malloc(n + 7) : NULL;
  if (!name) { free(prefix); errno = EINVAL; return failed(ctx); }
  snprintf(name, n + 7, "%sXXXXXX", prefix);
  free(prefix);
  if (!mkdtemp(name)) { int e = errno; free(name); errno = e; return failed(ctx); }
  Val v = string(ctx, name);
  free(name);
  return v;
}
NATIVE(n_copyfile) {                                                     /* (from, to, exclusive) */
  UNUSED;
  char *a = str(ctx, count, args, 0), *b = str(ctx, count, args, 1), buf[65536];
  struct stat st;
  int in = a && b ? open(a, O_RDONLY | O_CLOEXEC | O_NONBLOCK) : (errno = EINVAL, -1), out = -1, e = 0;
  if (in >= 0 && (fstat(in, &st) || !S_ISREG(st.st_mode))) { e = S_ISDIR(st.st_mode) ? EISDIR : EACCES; close(in); in = -1; errno = e; }
  if (in >= 0) { out = open(b, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC | (count > 2 && JSValueToBoolean(ctx, args[2]) ? O_EXCL : 0), st.st_mode & 0777); if (out < 0) e = errno; }
  else e = errno;
  if (out >= 0) {
    ssize_t n;
    while ((n = read(in, buf, sizeof buf)) != 0) {
      if (n < 0) { if (errno == EINTR) continue; e = errno; break; }
      for (ssize_t w = 0, k; w < n; w += k) if ((k = write(out, buf + w, (size_t)(n - w))) < 0) { if (errno == EINTR) { k = 0; continue; } e = errno; break; }
      if (e) break;
    }
    if (close(out) && !e) e = errno;
  }
  if (in >= 0) close(in);
  free(a); free(b);
  if (e) { errno = e; return failed(ctx); }
  return number(ctx, 0);
}

NATIVE(n_uname) {
  UNUSED;
  struct utsname u;
  if (uname(&u)) return failed(ctx);
  Val v[5] = {string(ctx, u.sysname), string(ctx, u.nodename), string(ctx, u.release), string(ctx, u.version), string(ctx, u.machine)};
  return list(ctx, 5, v);
}
NATIVE(n_hostname) { UNUSED; char name[256] = ""; gethostname(name, sizeof name - 1); return string(ctx, name); }
NATIVE(n_sysinfo) {
  UNUSED;
  double load[3] = {0, 0, 0}, total = 0, avail = 0, up = 0;
  long cpus = sysconf(_SC_NPROCESSORS_ONLN), page = sysconf(_SC_PAGESIZE);
  getloadavg(load, 3);
#if defined(__APPLE__)
  uint64_t mem = 0; size_t len = sizeof mem;
  if (!sysctlbyname("hw.memsize", &mem, &len, NULL, 0)) total = (double)mem;
  unsigned pages = 0; len = sizeof pages;
  if (!sysctlbyname("vm.page_free_count", &pages, &len, NULL, 0)) avail = (double)pages * (double)page;
  struct timeval boot; len = sizeof boot;
  if (!sysctlbyname("kern.boottime", &boot, &len, NULL, 0)) up = difftime(time(NULL), boot.tv_sec);
#else
  struct timespec t;
  total = (double)sysconf(_SC_PHYS_PAGES) * (double)page; avail = (double)sysconf(_SC_AVPHYS_PAGES) * (double)page;
  if (!clock_gettime(CLOCK_BOOTTIME, &t)) up = (double)t.tv_sec + (double)t.tv_nsec / 1e9;
#endif
  Val v[7] = {number(ctx, cpus > 0 ? (double)cpus : 1), number(ctx, total), number(ctx, avail), number(ctx, up), number(ctx, load[0]), number(ctx, load[1]), number(ctx, load[2])};
  return list(ctx, 7, v);
}
static void hardware_address(struct ifaddrs *all, const char *name, char out[18]) {
  const unsigned char *b = NULL;
  for (struct ifaddrs *i = all; i; i = i->ifa_next) {
    if (!i->ifa_addr || strcmp(i->ifa_name, name)) continue;
#if defined(__APPLE__)
    const struct sockaddr_dl *l = (const void *)i->ifa_addr;
    if (i->ifa_addr->sa_family == AF_LINK && l->sdl_alen == 6) b = (const unsigned char *)LLADDR(l);
#else
    if (i->ifa_addr->sa_family == AF_PACKET) b = ((const struct sockaddr_ll *)(const void *)i->ifa_addr)->sll_addr;
#endif
  }
  if (b) snprintf(out, 18, "%02x:%02x:%02x:%02x:%02x:%02x", b[0], b[1], b[2], b[3], b[4], b[5]); else strcpy(out, "00:00:00:00:00:00");
}
NATIVE(n_interfaces) {                                                   /* the interfaces that are up, one entry for each address */
  UNUSED;
  struct ifaddrs *all = NULL;
  if (getifaddrs(&all)) return failed(ctx);
  Val out[256];
  size_t n = 0;
  for (struct ifaddrs *i = all; i && n < 256; i = i->ifa_next) {
    int family = i->ifa_addr ? i->ifa_addr->sa_family : 0;
    if ((family != AF_INET && family != AF_INET6) || !(i->ifa_flags & IFF_UP) || !(i->ifa_flags & IFF_RUNNING)) continue;
    char address[64] = "", mask[64] = "", mac[18];
    double scope = 0;
    if (family == AF_INET) {
      inet_ntop(AF_INET, &((struct sockaddr_in *)(void *)i->ifa_addr)->sin_addr, address, sizeof address);
      if (i->ifa_netmask) inet_ntop(AF_INET, &((struct sockaddr_in *)(void *)i->ifa_netmask)->sin_addr, mask, sizeof mask);
    } else {
      struct sockaddr_in6 *a = (void *)i->ifa_addr;
      inet_ntop(AF_INET6, &a->sin6_addr, address, sizeof address); scope = a->sin6_scope_id;
      if (i->ifa_netmask) inet_ntop(AF_INET6, &((struct sockaddr_in6 *)(void *)i->ifa_netmask)->sin6_addr, mask, sizeof mask);
    }
    hardware_address(all, i->ifa_name, mac);
    Val v[7] = {string(ctx, i->ifa_name), number(ctx, family == AF_INET ? 4 : 6), string(ctx, address), string(ctx, mask), string(ctx, mac), number(ctx, i->ifa_flags & IFF_LOOPBACK ? 1 : 0), number(ctx, scope)};
    out[n++] = list(ctx, 7, v);
  }
  freeifaddrs(all);
  return list(ctx, n, out);
}
NATIVE(n_user) {
  UNUSED;
  struct passwd *p = getpwuid(geteuid());
  const char *home = getenv("HOME");
  Val v[5] = {number(ctx, (double)geteuid()), number(ctx, (double)getegid()), string(ctx, p ? p->pw_name : ""), string(ctx, home && *home ? home : p ? p->pw_dir : ""), string(ctx, p ? p->pw_shell : "")};
  return list(ctx, 5, v);
}
NATIVE(n_pid) { UNUSED; return number(ctx, (double)getpid()); }
NATIVE(n_cwd) { UNUSED; char path[4096]; return getcwd(path, sizeof path) ? string(ctx, path) : failed(ctx); }
PATH1(n_chdir, chdir(a))
NATIVE(n_env) {
  UNUSED;
  Obj out = JSObjectMakeArray(ctx, 0, NULL, NULL);
  unsigned at = 0;
  for (char **e = environ; e && *e; e++) {
    const char *eq = strchr(*e, '=');
    if (!eq) continue;
    size_t n = (size_t)(eq - *e);
    char *name = malloc(n + 1);
    if (!name) break;
    memcpy(name, *e, n); name[n] = 0;
    JSObjectSetPropertyAtIndex(ctx, out, at++, string(ctx, name), NULL);
    JSObjectSetPropertyAtIndex(ctx, out, at++, string(ctx, eq + 1), NULL);
    free(name);
  }
  return out;
}

static void put(Ctx ctx, Obj o, const char *name, Val v) { Str s = JSStringCreateWithUTF8CString(name); JSObjectSetProperty(ctx, o, s, v, 0, NULL); JSStringRelease(s); }
Obj moc_jsnode_host(Ctx ctx) {
  static const struct { const char *name; CallFn fn; } fns[] = {
    {"log", n_log}, {"now", n_now}, {"sleep", n_sleep}, {"source", n_source}, {"errname", n_errname}, {"stat", n_stat}, {"fstat", n_fstat}, {"open", n_open}, {"close", n_close}, {"read", n_read}, {"write", n_write},
    {"fsync", n_fsync}, {"ftruncate", n_ftruncate}, {"readdir", n_readdir}, {"mkdir", n_mkdir}, {"rmdir", n_rmdir}, {"unlink", n_unlink}, {"rename", n_rename}, {"chmod", n_chmod}, {"lchmod", n_lchmod}, {"chown", n_chown},
    {"lchown", n_lchown}, {"truncate", n_truncate}, {"symlink", n_symlink}, {"link", n_link}, {"access", n_access}, {"utimes", n_utimes}, {"lutimes", n_lutimes}, {"readlink", n_readlink}, {"realpath", n_realpath},
    {"mkdtemp", n_mkdtemp}, {"copyfile", n_copyfile}, {"uname", n_uname}, {"hostname", n_hostname}, {"sysinfo", n_sysinfo}, {"interfaces", n_interfaces}, {"user", n_user}, {"pid", n_pid}, {"cwd", n_cwd}, {"chdir", n_chdir}, {"env", n_env}};
  static const struct { const char *name; int value; } constants[] = {{"F_OK", F_OK}, {"R_OK", R_OK}, {"W_OK", W_OK}, {"X_OK", X_OK}, {"O_RDONLY", O_RDONLY}, {"O_WRONLY", O_WRONLY}, {"O_RDWR", O_RDWR}, {"O_CREAT", O_CREAT},
    {"O_EXCL", O_EXCL}, {"O_TRUNC", O_TRUNC}, {"O_APPEND", O_APPEND}};
  Obj host = JSObjectMake(ctx, NULL, NULL), c = JSObjectMake(ctx, NULL, NULL);
  JSValueProtect(ctx, host);
  for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) { Str s = JSStringCreateWithUTF8CString(fns[i].name); JSObjectSetProperty(ctx, host, s, JSObjectMakeFunctionWithCallback(ctx, s, fns[i].fn), 0, NULL); JSStringRelease(s); }
  put(ctx, host, "constants", c);
  for (size_t i = 0; i < sizeof constants / sizeof *constants; i++) put(ctx, c, constants[i].name, number(ctx, constants[i].value));
#if defined(__APPLE__)
  put(ctx, host, "platform", string(ctx, "darwin"));
#else
  put(ctx, host, "platform", string(ctx, "linux"));
#endif
#if defined(__aarch64__)
  put(ctx, host, "arch", string(ctx, "arm64"));
#elif defined(__x86_64__)
  put(ctx, host, "arch", string(ctx, "x64"));
#else
  put(ctx, host, "arch", string(ctx, "arm"));
#endif
  put(ctx, host, "eisdir", number(ctx, EISDIR)); put(ctx, host, "enotdir", number(ctx, ENOTDIR)); put(ctx, host, "eexist", number(ctx, EEXIST)); put(ctx, host, "enoent", number(ctx, ENOENT));
  put(ctx, host, "bytes", JSValueMakeBoolean(ctx, JSObjectGetTypedArrayBytesPtr && JSObjectGetTypedArrayByteLength));
  moc_jsnet_host(ctx, host);                                             /* ffi_jsnet.c: host.net, the sockets */
  moc_jscanvas_host(ctx, host);                                         /* ffi_jscanvas.c: host.canvas */
  moc_jsmore_host(ctx, host);                                           /* ffi_jsmore.c: host.more (crypto, zlib, processes, Lua modules) */
  moc_jsffi_host(ctx, host);                                            /* ffi_jsffi.c: host.ffi */
  JSValueUnprotect(ctx, host);
  return host;
}
