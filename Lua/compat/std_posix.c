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
#include "compat/std_calls.h"

/* Raw descriptors of the script. In the original its process ends with it; here the application lives on and would keep them: a port stays taken, and after some hundred runs no file can be opened.
   Known by number and file: a number that was given back in another way may belong to the application by now. */
enum { PX_FDS = 1024 };
static struct { dev_t dev; ino_t ino; mode_t mode; int on; } px_fds[PX_FDS];
int moc_std_fd_mine(int fd) {
    struct stat s; int e = errno;
    if (fd > 2 && fd < PX_FDS && !fstat(fd, &s)) { px_fds[fd].dev = s.st_dev; px_fds[fd].ino = s.st_ino; px_fds[fd].mode = s.st_mode & S_IFMT; px_fds[fd].on = 1; }
    errno = e; return fd;
}
void moc_std_fd_lose(int fd) { if (fd >= 0 && fd < PX_FDS) px_fds[fd].on = 0; }
static int px_std[3] = {-1, -1, -1};
void moc_std_fd_change(int fd) { if (fd >= 0 && fd < 3 && px_std[fd] < 0 && !moc_std_forked) px_std[fd] = fcntl(fd, F_DUPFD_CLOEXEC, 64); }
void moc_std_fds_end(void) {
    if (px_std[1] >= 0 || px_std[2] >= 0) fflush(NULL);       /* what the script has written goes where it wanted it */
    for (int fd = 0; fd < 3; fd++) if (px_std[fd] >= 0) { dup2(px_std[fd], fd); close(px_std[fd]); px_std[fd] = -1; }
    for (int fd = 0; fd < PX_FDS; fd++) if (px_fds[fd].on) {
        struct stat s; px_fds[fd].on = 0;
        if (!fstat(fd, &s) && s.st_dev == px_fds[fd].dev && s.st_ino == px_fds[fd].ino && (s.st_mode & S_IFMT) == px_fds[fd].mode) close(fd);
    }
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
#define open(...) px_polled(L, PX_OPEN(__VA_ARGS__, px_open, px_open2, 0)(__VA_ARGS__))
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

/* HAVE_TM_GMTOFF, HAVE_TM_ZONE and HAVE_GETHOSTID stay out: the newest original has no such fields and gethostid() is nil, "unsupported by this host". */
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
/* checked(kinds, function) -> the function std_posix.lua puts in the place of one of luaposix, reading its arguments as luaposix does. i: integer, o: integer or nil, h: handler of signal(). */
static int px_back(lua_State *L, int status, lua_KContext base) { (void)status; return lua_gettop(L) - (int)base; }
static int px_checked_(lua_State *L) {
    static const char *const words[] = {"SIG_DFL", "SIG_IGN", NULL}; const char *kind = lua_tostring(L, lua_upvalueindex(1)); int n = (int)strlen(kind), late = strchr(kind, 'h') != NULL;
    if (late) { checkinteger(L, 1); checknargs(L, n); }        /* signal() counts its arguments first */
    for (int i = 1; i <= n; i++) {
        if (kind[i - 1] == 'i') checkinteger(L, i);
        else if (kind[i - 1] == 'o') optint(L, i, 0);
        else switch (lua_type(L, i)) { case LUA_TNIL: case LUA_TSTRING: luaL_checkoption(L, i, "SIG_DFL", words); break; case LUA_TFUNCTION: break; default: argtypeerror(L, i, "function, nil or string"); }
    }
    if (!late) checknargs(L, n);
    lua_pushvalue(L, lua_upvalueindex(2)); lua_insert(L, 1); lua_callk(L, lua_gettop(L) - 1, LUA_MULTRET, 0, px_back); return px_back(L, LUA_OK, 0);
}
static int px_checked(lua_State *L) { luaL_checkstring(L, 1); luaL_checktype(L, 2, LUA_TFUNCTION); lua_settop(L, 2); lua_pushcclosure(L, px_checked_, 2); return 1; }
void moc_std_posix(lua_State *L) {
    static const luaL_Reg fns[] = {
        {"posix.ctype", luaopen_posix_ctype}, {"posix.dirent", luaopen_posix_dirent}, {"posix.errno", luaopen_posix_errno}, {"posix.fcntl", luaopen_posix_fcntl}, {"posix.fnmatch", luaopen_posix_fnmatch},
        {"posix.glob", luaopen_posix_glob}, {"posix.grp", luaopen_posix_grp}, {"posix.libgen", luaopen_posix_libgen}, {"posix.poll", luaopen_posix_poll}, {"posix.pwd", luaopen_posix_pwd},
        {"posix.sched", luaopen_posix_sched}, {"posix.signal", luaopen_posix_signal}, {"posix.stdio", luaopen_posix_stdio}, {"posix.stdlib", luaopen_posix_stdlib}, {"posix.sys.msg", luaopen_posix_sys_msg},
        {"posix.sys.resource", luaopen_posix_sys_resource}, {"posix.sys.socket", luaopen_posix_sys_socket}, {"posix.sys.stat", luaopen_posix_sys_stat}, {"posix.sys.statvfs", luaopen_posix_sys_statvfs},
        {"posix.sys.time", luaopen_posix_sys_time}, {"posix.sys.times", luaopen_posix_sys_times}, {"posix.sys.utsname", luaopen_posix_sys_utsname}, {"posix.sys.wait", luaopen_posix_sys_wait},
        {"posix.syslog", luaopen_posix_syslog}, {"posix.termio", luaopen_posix_termio}, {"posix.time", luaopen_posix_time}, {"posix.unistd", luaopen_posix_unistd}, {"posix.utime", luaopen_posix_utime},
        {"posix_lock", px_lock}, {"checked", px_checked}, {NULL, NULL}};
    luaL_setfuncs(L, fns, 0);
}
