/* luaposix 36.3 (third_party/luaposix, unchanged sources) built as one file for use inside an app:
   paths of the original folder are redirected (mocpath.h), blocking calls wait in slices of 100 ms so that Stop works.
   Calls that would end or replace the whole process are replaced in std_posix.lua. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <arpa/inet.h>
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <fnmatch.h>
#include <glob.h>
#include <grp.h>
#include <libgen.h>
#include <limits.h>
#include <math.h>
#include <net/if.h>
#include <netdb.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <pwd.h>
#include <sched.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <syslog.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>
#include <utime.h>
#include <sys/ioctl.h>
#if __has_include(<sys/msg.h>)
#include <sys/msg.h>
#define PX_MSG 1
#endif
#include <sys/param.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/time.h>
#include <sys/times.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include "mocpath.h"                                         /* after every system header */
#include "compat/std.h"

static double px_now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static void px_wait(lua_State *L, double seconds) {
    double end = px_now() + seconds, left;
    moc_lua_poll(L);
    while ((left = end - px_now()) > 0) {
        double s = left > 0.05 ? 0.05 : left;
        struct timespec t = {(time_t)s, (long)((s - (double)(time_t)s) * 1e9)};
        nanosleep(&t, NULL);
        moc_lua_poll(L);
    }
}
static unsigned px_sleep(lua_State *L, unsigned n) { px_wait(L, (double)n); return 0; }
static int px_nanosleep(lua_State *L, const struct timespec *want, struct timespec *rem) {
    if (want->tv_sec < 0 || want->tv_nsec < 0 || want->tv_nsec > 999999999) { errno = EINVAL; return -1; }
    px_wait(L, (double)want->tv_sec + (double)want->tv_nsec / 1e9);
    if (rem) memset(rem, 0, sizeof *rem);
    return 0;
}
static int px_poll(lua_State *L, struct pollfd *p, nfds_t n, int ms) {
    double end = px_now() + ms / 1e3;
    for (;;) {
        double left = ms < 0 ? 0.1 : end - px_now();
        int r = poll(p, n, left <= 0 ? 0 : left > 0.1 ? 100 : (int)ceil(left * 1e3));
        if (r != 0 || (ms >= 0 && end - px_now() <= 0)) return r;
        moc_lua_poll(L);
    }
}
static ssize_t px_read(lua_State *L, int fd, void *b, size_t n) { moc_std_wait_fd(L, fd, POLLIN); return read(fd, b, n); }
static ssize_t px_write(lua_State *L, int fd, const void *b, size_t n) { moc_std_wait_fd(L, fd, POLLOUT); return write(fd, b, n); }
static ssize_t px_recv(lua_State *L, int fd, void *b, size_t n, int f) { moc_std_wait_fd(L, fd, POLLIN); return recv(fd, b, n, f); }
static ssize_t px_recvfrom(lua_State *L, int fd, void *b, size_t n, int f, struct sockaddr *a, socklen_t *l) { moc_std_wait_fd(L, fd, POLLIN); return recvfrom(fd, b, n, f, a, l); }
#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0                                       /* Darwin: SO_NOSIGPIPE is set when the socket is made */
#endif
static ssize_t px_send(lua_State *L, int fd, const void *b, size_t n, int f) { moc_std_wait_fd(L, fd, POLLOUT); return send(fd, b, n, f | MSG_NOSIGNAL); }
static ssize_t px_sendto(lua_State *L, int fd, const void *b, size_t n, int f, const struct sockaddr *a, socklen_t l) { moc_std_wait_fd(L, fd, POLLOUT); return sendto(fd, b, n, f | MSG_NOSIGNAL, a, l); }
/* Raw descriptors of the script. In the original its process ends with it; here the application lives on and would keep them: a port stays taken, and after some hundred runs no file can be opened.
   Known by number and file: a number that was given back in another way may belong to the application by now. */
enum { PX_FDS = 1024 };
static struct { dev_t dev; ino_t ino; mode_t mode; int on; } px_fds[PX_FDS];
int moc_std_fd_mine(int fd) {
    struct stat s; int e = errno;
    if (fd > 2 && fd < PX_FDS && !fstat(fd, &s)) { px_fds[fd].dev = s.st_dev; px_fds[fd].ino = s.st_ino; px_fds[fd].mode = s.st_mode & S_IFMT; px_fds[fd].on = 1; }
    errno = e; return fd;
}
static void px_lose(int fd) { if (fd >= 0 && fd < PX_FDS) px_fds[fd].on = 0; }
void moc_std_fds_end(void) {
    for (int fd = 0; fd < PX_FDS; fd++) if (px_fds[fd].on) {
        struct stat s; px_fds[fd].on = 0;
        if (!fstat(fd, &s) && s.st_dev == px_fds[fd].dev && s.st_ino == px_fds[fd].ino && (s.st_mode & S_IFMT) == px_fds[fd].mode) close(fd);
    }
}
static int px_open(const char *p, int f, mode_t m) { return moc_std_fd_mine(open(p, f, m)); }
static int px_open2(const char *p, int f) { return px_open(p, f, 0666); }
static int px_close(int fd) { px_lose(fd); return close(fd); }
static int px_dup2(int a, int b) { int r = dup2(a, b); return r >= 0 && a != b ? moc_std_fd_mine(r) : r; }
static int px_pipe(int p[2]) { int r = pipe(p); if (!r) { moc_std_fd_mine(p[0]); moc_std_fd_mine(p[1]); } return r; }
static int px_socketpair(int d, int t, int o, int p[2]) { int r = socketpair(d, t, o, p); if (!r) { moc_std_fd_mine(p[0]); moc_std_fd_mine(p[1]); } return r; }
static FILE *px_fdopen(int fd, const char *mode) { FILE *f = fdopen(fd, mode); if (f) px_lose(fd); return f; }       /* belongs to the file handle now */
static int px_mkstemp(char *t) { return moc_std_fd_mine(mkstemp(t)); }
static int px_quiet(int fd) {
#ifdef SO_NOSIGPIPE
    int on = 1; if (fd >= 0) setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on);
#endif
    return moc_std_fd_mine(fd);
}
static int px_accept(lua_State *L, int fd, struct sockaddr *a, socklen_t *l) { moc_std_wait_fd(L, fd, POLLIN); return px_quiet(accept(fd, a, l)); }
static int px_connect(lua_State *L, int fd, const struct sockaddr *a, socklen_t l) {
    int fl = fcntl(fd, F_GETFL), e = 0; socklen_t el = sizeof e;
    if (fl < 0) return -1;
    if (fl & O_NONBLOCK) return connect(fd, a, l);
    fcntl(fd, F_SETFL, fl | O_NONBLOCK);
    int r = connect(fd, a, l);
    if (r < 0 && errno == EINPROGRESS) {
        struct pollfd p = {fd, POLLOUT, 0};
        while ((r = poll(&p, 1, 100)) == 0 || (r < 0 && errno == EINTR)) if (!moc_host_should_stop || moc_std_forked || !moc_host_should_stop()) continue; else break;
        if (r > 0) { r = getsockopt(fd, SOL_SOCKET, SO_ERROR, &e, &el); if (!r && e) { errno = e; r = -1; } }
        else if (r == 0) { errno = EINTR; r = -1; }
    }
    e = errno; fcntl(fd, F_SETFL, fl);
    moc_lua_poll(L);
    errno = e;
    return r;
}
static int px_fcntl_lock(lua_State *L, int fd, int cmd, struct flock *k) {
    if (cmd != F_SETLKW) return fcntl(fd, cmd, k);
    for (;;) {
        int r = fcntl(fd, F_SETLK, k);
        if (r != -1 || (errno != EAGAIN && errno != EACCES)) return r;
        px_wait(L, 0.05);
    }
}
#ifdef PX_MSG
static ssize_t px_msgrcv(lua_State *L, int q, void *m, size_t n, long t, int f) {
    for (;;) { ssize_t r = msgrcv(q, m, n, t, f | IPC_NOWAIT); if (r != -1 || errno != ENOMSG || (f & IPC_NOWAIT)) return r; px_wait(L, 0.02); }
}
static int px_msgsnd(lua_State *L, int q, const void *m, size_t n, int f) {
    for (;;) { int r = msgsnd(q, m, n, f | IPC_NOWAIT); if (r != -1 || errno != EAGAIN || (f & IPC_NOWAIT)) return r; px_wait(L, 0.02); }
}
#endif
/* Path functions mocpath.h does not cover. */
static long px_pathconf(const char *p, int n) { MOC_P1(p); return pathconf(p, n); }
static int px_linkat(int a, const char *p, int b, const char *q, int f) { MOC_P2(p, q); return linkat(a, p, b, q, f); }
#undef poll
#undef link                                                  /* upstream takes the address of these two */
#undef symlink
#define link mp_link
#define symlink mp_symlink
#define pathconf(p, n) px_pathconf(p, n)
#define linkat(a, p, b, q, f) px_linkat(a, p, b, q, f)
#undef open
#undef mkstemp
#define PX_OPEN(a, b, c, f, ...) f
#define open(...) PX_OPEN(__VA_ARGS__, px_open, px_open2, 0)(__VA_ARGS__)
#define mkstemp(t) px_mkstemp(t)
#define close(f) px_close(f)
#define dup(f) moc_std_fd_mine(dup(f))
#define dup2(a, b) px_dup2(a, b)
#define pipe(p) px_pipe(p)
#define socketpair(d, t, o, p) px_socketpair(d, t, o, p)
#define fdopen(f, m) px_fdopen(f, m)
#define sleep(n) px_sleep(L, n)
#define nanosleep(a, b) px_nanosleep(L, a, b)
#define poll(p, n, t) px_poll(L, p, n, t)
#define read(f, b, n) px_read(L, f, b, n)
#define write(f, b, n) px_write(L, f, b, n)
#define recv(f, b, n, g) px_recv(L, f, b, n, g)
#define recvfrom(f, b, n, g, a, l) px_recvfrom(L, f, b, n, g, a, l)
#define send(f, b, n, g) px_send(L, f, b, n, g)
#define sendto(f, b, n, g, a, l) px_sendto(L, f, b, n, g, a, l)
#define accept(f, a, l) px_accept(L, f, a, l)
#define connect(f, a, l) px_connect(L, f, a, l)
#define socket(d, t, p) px_quiet(socket(d, t, p))
#define waitpid(p, s, o) moc_std_waitpid(L, p, s, o)
#define msgrcv(q, m, n, t, f) px_msgrcv(L, q, m, n, t, f)
#define msgsnd(q, m, n, f) px_msgsnd(L, q, m, n, f)

#define PACKAGE "luaposix"
#define VERSION "36.3"
#define HAVE_NET_IF_H 1
#ifdef PX_MSG
#define HAVE_SYS_MSG_H 1
#define HAVE_MSGRCV 1
#define HAVE_MSGSND 1
#endif
#define HAVE_STATVFS 1
#define HAVE_TERMIOS_H 1
#define HAVE_WS_XPIXEL 1
#define HAVE_WS_YPIXEL 1
#define HAVE_TM_GMTOFF 1
#define HAVE_TM_ZONE 1
#define HAVE_GETHOSTID 1
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wunused-value"
#pragma GCC diagnostic ignored "-Wmissing-field-initializers"
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"
#pragma GCC diagnostic ignored "-Wunused-variable"
#pragma GCC diagnostic ignored "-Waddress"
#ifdef __clang__
#pragma GCC diagnostic ignored "-Wincompatible-pointer-types-discards-qualifiers"
#endif
#include "../../third_party/luaposix/ext/posix/posix.c"
#pragma GCC diagnostic pop

static int px_lock(lua_State *L) {                           /* fcntl(fd, F_SETLKW, …) of upstream blocks in the kernel: this one is used instead (std_posix.lua) */
    int fd = checkint(L, 1), cmd = checkint(L, 2); struct flock k; memset(&k, 0, sizeof k);
    luaL_checktype(L, 3, LUA_TTABLE);
    k.l_type = (short)optintfield(L, 3, "l_type", F_RDLCK); k.l_whence = (short)optintfield(L, 3, "l_whence", SEEK_SET);
    k.l_start = (off_t)optintegerfield(L, 3, "l_start", 0); k.l_len = (off_t)optintegerfield(L, 3, "l_len", 0);
    return pushresult(L, px_fcntl_lock(L, fd, cmd, &k), "fcntl");
}
void moc_std_posix(lua_State *L) {
    static const luaL_Reg fns[] = {
        {"posix.ctype", luaopen_posix_ctype}, {"posix.dirent", luaopen_posix_dirent}, {"posix.errno", luaopen_posix_errno}, {"posix.fcntl", luaopen_posix_fcntl}, {"posix.fnmatch", luaopen_posix_fnmatch},
        {"posix.glob", luaopen_posix_glob}, {"posix.grp", luaopen_posix_grp}, {"posix.libgen", luaopen_posix_libgen}, {"posix.poll", luaopen_posix_poll}, {"posix.pwd", luaopen_posix_pwd},
        {"posix.sched", luaopen_posix_sched}, {"posix.signal", luaopen_posix_signal}, {"posix.stdio", luaopen_posix_stdio}, {"posix.stdlib", luaopen_posix_stdlib}, {"posix.sys.msg", luaopen_posix_sys_msg},
        {"posix.sys.resource", luaopen_posix_sys_resource}, {"posix.sys.socket", luaopen_posix_sys_socket}, {"posix.sys.stat", luaopen_posix_sys_stat}, {"posix.sys.statvfs", luaopen_posix_sys_statvfs},
        {"posix.sys.time", luaopen_posix_sys_time}, {"posix.sys.times", luaopen_posix_sys_times}, {"posix.sys.utsname", luaopen_posix_sys_utsname}, {"posix.sys.wait", luaopen_posix_sys_wait},
        {"posix.syslog", luaopen_posix_syslog}, {"posix.termio", luaopen_posix_termio}, {"posix.time", luaopen_posix_time}, {"posix.unistd", luaopen_posix_unistd}, {"posix.utime", luaopen_posix_utime},
        {"posix_lock", px_lock}, {NULL, NULL}};
    luaL_setfuncs(L, fns, 0);
}
