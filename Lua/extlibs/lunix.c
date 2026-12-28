/* require 'unix': lunix (third_party/lunix) built as one file for use inside an app, the way Lua/compat/std_posix.c builds luaposix: paths of the original folder are redirected and refused calls go to
   the root helper (mocpath.h), blocking calls give way to Stop, and what a script changes in the process ends with the script. unix.lua replaces sleep, fork, exec, exit, kill, raise and alarm. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#define LUA_COMPAT_5_3 1                                     /* luaL_checkint */
#include <arpa/inet.h>
#include <assert.h>
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <float.h>
#include <fnmatch.h>
#include <grp.h>
#include <ifaddrs.h>
#include <limits.h>
#include <locale.h>
#include <math.h>
#include <net/if.h>
#include <netdb.h>
#include <netinet/in.h>
#include <poll.h>
#include <pwd.h>
#include <regex.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <syslog.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/param.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#ifdef __APPLE__
#include <mach/clock.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#else
#include <sys/auxv.h>
#include <sys/random.h>
#endif
#include "mocpath.h"                                         /* after every system header */
#include "compat/std_calls.h"
#include "extlibs/extlibs.h"
extern int moc_getaddrinfo(const char *host, const char *serv, const struct addrinfo *hints, struct addrinfo **res) __attribute__((weak));          /* LuaSocket: name lookups that Stop ends */
extern int moc_getnameinfo(const struct sockaddr *sa, socklen_t salen, char *host, socklen_t hostlen, char *serv, socklen_t servlen, int flags) __attribute__((weak));
extern void moc_luasocket_set_stop(int (*f)(void)) __attribute__((weak));
static const MocExtHost *H;

/* ---------- arguments ---------- */
/* A path or name with a zero byte would be cut there and mean another file. The text that regexec searches may have one. */
static const char *ux_text(lua_State *L, int i) {
    size_t n; const char *s = luaL_checklstring(L, i, &n);
    if (strlen(s) != n && !luaL_testudata(L, 1, "regex_t")) luaL_argerror(L, i, "string contains zeros");
    return s;
}
/* Every field asked for by name becomes a result; upstream does not look whether the stack has room for them. */
static int ux_option(lua_State *L, int i, const char *def, const char *const list[]) { luaL_checkstack(L, LUA_MINSTACK, "too many fields"); return luaL_checkoption(L, i, def, list); }
static mode_t ux_umask_now(void) { mode_t m = umask(077); umask(m); return m; }       /* reading it means setting it: for that moment files get fewer rights, never more */
/* Rights: a number (also 420.0), its text ("0644"), or what chmod(1) takes ("u+rw,go-w", "a=rX"), starting from cur. Text that means nothing is an error; upstream would take all rights away. */
static mode_t ux_mode(lua_State *L, int i, mode_t def, mode_t cur) {
    if (lua_isnoneornil(L, i)) return def;
    if (lua_type(L, i) == LUA_TNUMBER) { int ok; lua_Integer v = lua_tointegerx(L, i, &ok); luaL_argcheck(L, ok && v >= 0, i, "invalid mode"); return (mode_t)(v & 07777); }
    const char *s = ux_text(L, i); char *end; unsigned long v = strtoul(s, &end, 0);
    if (end != s && !*end) return (mode_t)(v & 07777);
    mode_t m = cur & 07777, mask = ux_umask_now();
    for (;;) {
        mode_t who = 0; int any = 0; s += strspn(s, " \t");
        for (;; s++) { if (*s == 'u') who |= 04700; else if (*s == 'g') who |= 02070; else if (*s == 'o') who |= 01007; else if (*s == 'a') who |= 07777; else break; any = 1; }
        if (!any) who = 07777 & ~mask;                       /* nobody named: everybody, less the umask */
        if (!*s || !strchr("+-=", *s)) luaL_argerror(L, i, "invalid mode");
        while (*s && strchr("+-=", *s)) {
            char op = *s++; mode_t p = 0;
            for (;; s++) {
                if (*s == 'r') p |= 0444; else if (*s == 'w') p |= 0222; else if (*s == 'x') p |= 0111;
                else if (*s == 'X') { if (S_ISDIR(cur) || (cur & 0111)) p |= 0111; }
                else if (*s == 's') p |= 06000; else if (*s == 't') p |= 01000;
                else if (*s == 'u') p |= (m >> 6 & 7) * 0111; else if (*s == 'g') p |= (m >> 3 & 7) * 0111; else if (*s == 'o') p |= (m & 7) * 0111;
                else break;
            }
            p &= who;
            if (op == '+') m |= p; else if (op == '-') m &= ~p; else m = (m & ~(any ? who : (mode_t)0777)) | p;
        }
        s += strspn(s, " \t");
        if (*s == ',') { s++; continue; }
        if (*s) luaL_argerror(L, i, "invalid mode");
        return m;
    }
}

/* ---------- calls ---------- */
static int ux_chdir(const char *p) { int e = (H->chdir)(p); if (e) errno = e; return e ? -1 : 0; }      /* the engine goes back when the script ends */
static int ux_fchdir(int fd) {
    char b[MOC_PATH_MAX];
#ifdef __APPLE__
    if (fcntl(fd, F_GETPATH, b) == -1) return -1;
#else
    char p[40]; snprintf(p, sizeof p, "/proc/self/fd/%d", fd); ssize_t n = (readlink)(p, b, sizeof b - 1); if (n < 0) { errno = EBADF; return -1; } b[n] = 0;
#endif
    return ux_chdir(b);
}
static mode_t ux_umask(mode_t m) { moc_std_keep_umask(); return umask(m); }
static int ux_setrlimit(int r, const struct rlimit *l) { moc_std_keep_limit(r); return setrlimit(r, l); }
static int ux_chroot(const char *p) { if (moc_std_forked) return chroot(p); errno = EPERM; return -1; }      /* there is no way back for the app */
static int ux_fcntl(int fd, int cmd, intptr_t a) { int r = fcntl(fd, cmd, (void *)a); return r >= 0 && (cmd == F_DUPFD || cmd == F_DUPFD_CLOEXEC) ? moc_std_fd_mine(r) : r; }
static FILE *ux_fopen(const char *p, const char *m) {
    struct stat s; if (stat(p, &s) || !S_ISFIFO(s.st_mode)) return fopen(p, m);
    int fd = px_open(p, strchr(m, '+') ? O_RDWR : *m == 'r' ? O_RDONLY : O_WRONLY, 0); FILE *f = fd < 0 ? NULL : px_fdopen(fd, m); if (!f && fd >= 0) px_close(fd); return f;
}
/* A folder opened by a finalizer while the script's state closes is never closed by Lua: its descriptor counts as a raw one. */
static DIR *ux_dir(DIR *d) { if (d) moc_std_fd_mine(dirfd(d)); return d; }
static int ux_closedir(DIR *d) { moc_std_fd_lose(dirfd(d)); return closedir(d); }
static int ux_lockf(lua_State *L, int fd, int cmd, off_t n) {
    if (cmd != F_LOCK) return lockf(fd, cmd, n);
    for (;;) { int r = lockf(fd, F_TLOCK, n); if (!r || (errno != EAGAIN && errno != EACCES)) return r; px_wait(L, 0.05); }
}
static int ux_getaddrinfo(lua_State *L, const char *h, const char *s, const struct addrinfo *hints, struct addrinfo **res) {
    if (!moc_getaddrinfo || !moc_luasocket_set_stop) return getaddrinfo(h, s, hints, res);
    moc_luasocket_set_stop(H->stopping); int r = moc_getaddrinfo(h, s, hints, res), e = errno; moc_lua_poll(L); errno = e; return r;
}
static int ux_getnameinfo(lua_State *L, const struct sockaddr *a, socklen_t n, char *h, socklen_t hn, char *s, socklen_t sn, int f) {
    if (!moc_getnameinfo || !moc_luasocket_set_stop || (f & NI_NUMERICHOST)) return getnameinfo(a, n, h, hn, s, sn, f);
    moc_luasocket_set_stop(H->stopping); int r = moc_getnameinfo(a, n, h, hn, s, sn, f), e = errno; moc_lua_poll(L); errno = e; return r;
}
/* The *at calls: with an absolute path, or in the working folder, as the call without a descriptor. */
static int ux_plain(int d, const char *p) { return *p == '/' || d == AT_FDCWD; }
#define UX_AT(d, p) char d##b_[MOC_PATH_MAX]; if (ux_plain(d, p)) p = moc_path_map(p, d##b_)
static int ux_openat(int d, const char *p, int f, ...) {
    mode_t m = 0; if (f & O_CREAT) { va_list a; va_start(a, f); m = (mode_t)va_arg(a, int); va_end(a); }
    return ux_plain(d, p) ? px_open(p, f, m) : moc_std_fd_mine(openat(d, p, f, m));
}
static int ux_fstatat(int d, const char *p, struct stat *s, int f) { if (ux_plain(d, p) && !(f & ~AT_SYMLINK_NOFOLLOW)) return f ? lstat(p, s) : stat(p, s); UX_AT(d, p); return fstatat(d, p, s, f); }
static int ux_faccessat(int d, const char *p, int m, int f) { if (ux_plain(d, p) && !f) return access(p, m); UX_AT(d, p); return faccessat(d, p, m, f); }
static int ux_mkdirat(int d, const char *p, mode_t m) { return ux_plain(d, p) ? mkdir(p, m) : mkdirat(d, p, m); }
static ssize_t ux_readlinkat(int d, const char *p, char *b, size_t n) { return ux_plain(d, p) ? readlink(p, b, n) : readlinkat(d, p, b, n); }
static int ux_renameat(int d, const char *p, int e, const char *q) { if (ux_plain(d, p) && ux_plain(e, q)) return rename(p, q); UX_AT(d, p); UX_AT(e, q); return renameat(d, p, e, q); }
static int ux_symlinkat(const char *p, int d, const char *q) { char b[MOC_PATH_MAX]; return ux_plain(d, q) ? symlink(p, q) : symlinkat(*p == '/' ? moc_path_map(p, b) : p, d, q); }
static int ux_unlinkat(int d, const char *p, int f) { if (ux_plain(d, p) && !(f & ~AT_REMOVEDIR)) return f ? rmdir(p) : unlink(p); UX_AT(d, p); return unlinkat(d, p, f); }
/* The system log and the locks of the standard streams belong to the whole process. */
static char log_ident[128]; static int log_open, log_mask = -1;
static void ux_openlog(const char *ident, int opt, int fac) { snprintf(log_ident, sizeof log_ident, "%s", ident); log_open = 1; openlog(log_ident, opt, fac); }       /* the system keeps the address */
static int ux_setlogmask(int m) { int old = setlogmask(m); if (log_mask < 0) log_mask = old; return old; }
static int locked[3];
static int *ux_std(FILE *f) { return f == stdin ? &locked[0] : f == stdout ? &locked[1] : f == stderr ? &locked[2] : NULL; }
static void ux_flockfile(FILE *f) { int *n = ux_std(f); flockfile(f); if (n) ++*n; }
static int ux_ftrylockfile(FILE *f) { int *n = ux_std(f), r = ftrylockfile(f); if (n && !r) ++*n; return r; }
static void ux_funlockfile(FILE *f) { int *n = ux_std(f); if (n && !*n) return; if (n) --*n; funlockfile(f); }
void moc_unix_end(void);
void moc_unix_end(void) {
    if (log_open) { openlog(NULL, 0, LOG_USER); closelog(); log_open = 0; }
    if (log_mask >= 0) { setlogmask(log_mask); log_mask = -1; }
    FILE *std[3] = {stdin, stdout, stderr}; for (int i = 0; i < 3; i++) for (; locked[i]; locked[i]--) funlockfile(std[i]);
}
#ifndef __APPLE__
static uint32_t ux_random(void) { uint32_t r = 0; if (getrandom(&r, sizeof r, 0) != (ssize_t)sizeof r) abort(); return r; }
#define arc4random() ux_random()
#endif

/* What the iOS build has, also on the machine that runs the tests. */
#define HAVE_ARC4RANDOM 1
#define HAVE_ARC4RANDOM_STIR 0                               /* iOS stirs by itself */
#define HAVE_ACCEPT4 0
#define HAVE_PIPE2 0
#define HAVE_DUP3 0
#define HAVE_FDATASYNC 0
#define HAVE_MKFIFOAT 0                                      /* iOS 16 */
#define HAVE_POSIX_FADVISE 0
#define HAVE_POSIX_FALLOCATE 0
#define HAVE_SYS_SYSCALL_H 0
#define HAVE_DECL_IP_TTL 1
#define HAVE_DECL_IPV6_V6ONLY 1
#define HAVE_DECL_RLIMIT_AS 1
#define U_GETUMASK() ux_umask_now()
#define U_OPTMODE(L, i, def, cur) ux_mode(L, i, def, cur)

#undef luaL_checkstring
#define luaL_checkstring(L, i) ux_text(L, i)
#define luaL_checkoption(L, i, d, l) ux_option(L, i, d, l)
#undef open
#define UX_3(a, b, c, f, ...) f
#define open(...) UX_3(__VA_ARGS__, px_open, px_open2, 0)(__VA_ARGS__)
#undef fopen
#define fopen(p, m) ux_fopen(p, m)
#undef chdir
#define chdir(p) ux_chdir(p)
#define fchdir(f) ux_fchdir(f)
#define close(f) px_close(f)
#define close$NOCANCEL(f) px_close(f)
#define dup2(a, b) px_dup2(a, b)
#define pipe(p) px_pipe(p)
#define UX_FCNTL(f, c, a) ux_fcntl(f, c, (intptr_t)(a))
#define fcntl(...) UX_3(__VA_ARGS__, UX_FCNTL, fcntl, 0)(__VA_ARGS__)
#define socket(d, t, p) px_quiet(socket(d, t, p))
#define socketpair(d, t, o, p) px_socketpair(d, t, o, p)
#define fdopen(f, m) px_fdopen(f, m)
#undef opendir
#define opendir(p) ux_dir(mp_opendir(p))
#define fdopendir(f) ux_dir(fdopendir(f))
#define closedir(d) ux_closedir(d)
#define posix_openpt(f) moc_std_fd_mine(posix_openpt(f))
#define poll(p, n, t) px_poll(L, p, n, t)
#define read(f, b, n) px_read(L, f, b, n)
#define write(f, b, n) px_write(L, f, b, n)
#define recv(f, b, n, g) px_recv(L, f, b, n, g)
#define recvfrom(f, b, n, g, a, l) px_recvfrom(L, f, b, n, g, a, l)
#define send(f, b, n, g) px_send(L, f, b, n, g)
#define sendto(f, b, n, g, a, l) px_sendto(L, f, b, n, g, a, l)
#define sendmsg(f, m, g) sendmsg(f, m, (g) | MSG_NOSIGNAL)
#define accept(f, a, l) px_accept(L, f, a, l)
#define connect(f, a, l) px_connect(L, f, a, l)
#define getaddrinfo(h, s, i, r) ux_getaddrinfo(L, h, s, i, r)
#define getnameinfo(a, n, h, m, s, k, f) ux_getnameinfo(L, a, n, h, m, s, k, f)
#define waitpid(p, s, o) moc_std_waitpid(L, p, s, o)
#define lockf(f, c, n) ux_lockf(L, f, c, n)
#define sigaction(s, a, o) moc_std_sigaction(L, s, a, o)
#define sigprocmask(h, s, o) moc_std_sigmask(h, s, o)
#define setenv(n, v, o) moc_std_setenv(n, v, o)
#define unsetenv(n) moc_std_setenv(n, NULL, 1)
#define setlocale(c, l) moc_std_setlocale(c, l)
#define umask(m) ux_umask(m)
#define setrlimit(r, l) ux_setrlimit(r, l)
#define chroot(p) ux_chroot(p)
#define openat ux_openat
#define fstatat(d, p, s, f) ux_fstatat(d, p, s, f)
#define faccessat(d, p, m, f) ux_faccessat(d, p, m, f)
#define mkdirat(d, p, m) ux_mkdirat(d, p, m)
#define readlinkat(d, p, b, n) ux_readlinkat(d, p, b, n)
#define renameat(d, p, e, q) ux_renameat(d, p, e, q)
#define symlinkat(p, d, q) ux_symlinkat(p, d, q)
#define unlinkat(d, p, f) ux_unlinkat(d, p, f)
#define openlog(i, o, f) ux_openlog(i, o, f)
#define setlogmask(m) ux_setlogmask(m)
#define flockfile(f) ux_flockfile(f)
#define ftrylockfile(f) ux_ftrylockfile(f)
#define funlockfile(f) ux_funlockfile(f)
#define regexec(r, s, n, m, f) regexec(r, s, n, m, (f) & (REG_NOTBOL | REG_NOTEOL))      /* REG_STARTEND would read its limits from memory nobody has set */
#ifndef __APPLE__
#define regerror(e, r, b, n) regerror((unsigned)(e) <= REG_ERPAREN ? (e) : REG_BADPAT, r, b, n)       /* glibc ends the process for a number it does not know */
#endif
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic ignored "-Wunused-variable"
#pragma GCC diagnostic ignored "-Wunused-but-set-variable"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wunused-value"
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"
#include "../../third_party/lunix/src/unix.c"
#pragma GCC diagnostic pop

/* ---------- functions that cannot wait inside the call ---------- */
static int ux_fcntl_(lua_State *L) {
    if (lua_tointeger(L, 2) != F_SETLKW) return unix_fcntl(L);
    unixL_State *U = unixL_getstate(L); int fd = unixL_checkfileno(L, 1); lua_settop(L, 3);
    for (;;) { int n = fcntl_flock(L, fd, F_SETLK, 3); if (n == 1 || (U->error != EAGAIN && U->error != EACCES)) return n; lua_settop(L, 3); px_wait(L, 0.05); }
}
#define UX_OPENS(name) static int uxo_##name(lua_State *L) { return px_polled(L, unix_##name(L)); }
UX_OPENS(open) UX_OPENS(fopen) UX_OPENS(openat) UX_OPENS(fopenat)
static int ux_mkpath(lua_State *L) {                         /* the whole path is mapped first: its beginning may be a folder that must not be made */
    char b[MOC_PATH_MAX]; const char *p = ux_text(L, 1), *q = moc_path_map(p, b); if (q != p) { lua_pushstring(L, q); lua_replace(L, 1); } return unix_mkpath(L);
}
static int ux_recvfromto(lua_State *L) {                     /* wrong arguments and sockets it refuses are told at once, as upstream does, not after a wait for data */
    int fd = unixL_checkfileno(L, 1); unixL_checksize(L, 2); int flags = unixL_optinteger(L, 3, 0, 0, INT_MAX);
    struct sockaddr_storage a; socklen_t n = sizeof a;
    if (!(flags & MSG_DONTWAIT) && getsockname(fd, (struct sockaddr *)&a, &n) == 0 && (a.ss_family == AF_INET || a.ss_family == AF_INET6)) moc_std_wait_fd(L, fd, POLLIN);
    return unix_recvfromto(L);
}
static int ux_fgetc(lua_State *L) {
    FILE *f = unixL_checkfile(L, 1);
#ifdef __APPLE__
    int have = f->_r > 0;
#else
    int have = f->_IO_read_ptr < f->_IO_read_end;
#endif
    if (!have && fileno(f) >= 0) moc_std_wait_fd(L, fileno(f), POLLIN);
    return unix_fgetc(L);
}
static int ux_sigwait(lua_State *L) {                        /* upvalue 2: sigtimedwait */
    sigset_t tmp, *set = &tmp; struct timespec t; int timed = lua_toboolean(L, lua_upvalueindex(2));
    if (lua_isnoneornil(L, 1)) sigfillset(&tmp); else set = unixL_tosigset(L, 1, &tmp);
    struct timespec *end = timed ? memset(&t, 0, sizeof t), u_f2ts(&t, luaL_optnumber(L, 2, U_NAN)) : NULL;
    int s = moc_std_sigwait(L, set, end ? u_ts2f(end) : -1); if (s < 0) return unixL_pusherror(L, errno, "sigwait", "~$#");
    lua_pushinteger(L, s); if (!timed) return 1;
    lua_createtable(L, 0, 1); lua_pushinteger(L, s); lua_setfield(L, -2, "signo"); return 2;
}
/* The functions unix.lua replaces check their arguments here, so that the errors are the ones of upstream. upvalues: 2 the kinds of the arguments, 3 the function. i: int, u: unsigned, s: text, x: nothing, a boolean
   or an int (exit), t: nil or a list of texts, *: texts to the end. */
static int ux_back(lua_State *L, int status, lua_KContext base) { (void)status; return lua_gettop(L) - (int)base; }
static int ux_checked(lua_State *L) {
    const char *kind = lua_tostring(L, lua_upvalueindex(2)); int i = 1;
    for (; *kind; kind++, i++) switch (*kind) {
        case 'i': luaL_checkinteger(L, i); break;
        case 'u': { lua_Integer n = (lua_Integer)unixL_checkunsigned(L, i, 0, U_TMAX(unsigned)); lua_pushinteger(L, n); lua_replace(L, i); break; }
        case 's': luaL_checkstring(L, i); break;
        case 'x': if (!lua_isnoneornil(L, i) && !lua_isboolean(L, i)) luaL_checkinteger(L, i); break;
        case 't':
            if (lua_isnoneornil(L, i)) break;
            if (!lua_istable(L, i)) { lua_pushfstring(L, "bad argument #1 to '?' (table expected, got %s)", luaL_typename(L, i)); return lua_error(L); }
            lua_newtable(L);
            for (lua_Integer k = 1; lua_geti(L, i, k) != LUA_TNIL; k++) { luaL_checkstring(L, -1); lua_rawseti(L, -2, k); }
            lua_pop(L, 1); lua_replace(L, i); break;
        case '*': for (int n = lua_gettop(L); i <= n; i++) luaL_checkstring(L, i); break;
    }
    lua_pushvalue(L, lua_upvalueindex(3)); lua_insert(L, 1); lua_callk(L, lua_gettop(L) - 1, LUA_MULTRET, 0, ux_back); return ux_back(L, LUA_OK, 0);
}
static int ux_check(lua_State *L) {                          /* (kinds, function) -> the function that checks first */
    luaL_checkstring(L, 1); luaL_checktype(L, 2, LUA_TFUNCTION); lua_settop(L, 2); lua_pushvalue(L, lua_upvalueindex(1)); lua_insert(L, 1); lua_pushcclosure(L, ux_checked, 3); return 1;
}
static int ux_forked(lua_State *L) { lua_pushboolean(L, moc_std_forked); return 1; }
int moc_unix_open(lua_State *L, const MocExtHost *host);
int moc_unix_open(lua_State *L, const MocExtHost *host) {   /* -> the module, a function that tells whether this is a child of fork, ux_check */
    static const struct { const char *n; lua_Integer v; } more[] = {{"S_IFMT", S_IFMT}, {"S_IFREG", S_IFREG}, {"S_IFDIR", S_IFDIR}, {"S_IFLNK", S_IFLNK}, {"S_IFIFO", S_IFIFO}, {"S_IFSOCK", S_IFSOCK}, {"S_IFCHR", S_IFCHR}, {"S_IFBLK", S_IFBLK},
        {"S_ISUID", S_ISUID}, {"S_ISGID", S_ISGID}, {"S_ISVTX", S_ISVTX}, {"S_IRWXU", S_IRWXU}, {"S_IRUSR", S_IRUSR}, {"S_IWUSR", S_IWUSR}, {"S_IXUSR", S_IXUSR}, {"S_IRWXG", S_IRWXG}, {"S_IRGRP", S_IRGRP}, {"S_IWGRP", S_IWGRP},
        {"S_IXGRP", S_IXGRP}, {"S_IRWXO", S_IRWXO}, {"S_IROTH", S_IROTH}, {"S_IWOTH", S_IWOTH}, {"S_IXOTH", S_IXOTH}};
    static const luaL_Reg own[] = {{"open", uxo_open}, {"fopen", uxo_fopen}, {"openat", uxo_openat}, {"fopenat", uxo_fopenat}, {"mkpath", ux_mkpath}, {"fcntl", ux_fcntl_}, {"recvfromto", ux_recvfromto}, {"fgetc", ux_fgetc}, {"getc", ux_fgetc}, {NULL, NULL}};
    H = host; lua_settop(L, 0); luaopen_unix(L); lua_replace(L, 2); lua_settop(L, 2);        /* 1: its state, 2: the module */
    unixL_State *U = lua_touserdata(L, 1); if (!U->pw.buf) (void)(u_realloc(&U->pw.buf, &U->pw.bufsiz, 1024) || u_realloc(&U->gr.buf, &U->gr.bufsiz, 1024));       /* the *_r functions are not to get NULL */
    lua_pushvalue(L, 1); luaL_setfuncs(L, own, 1);
    for (int timed = 0; timed < 2; timed++) { lua_pushvalue(L, 1); lua_pushboolean(L, timed); lua_pushcclosure(L, ux_sigwait, 2); lua_setfield(L, 2, timed ? "sigtimedwait" : "sigwait"); }
    for (size_t i = 0; i < sizeof more / sizeof *more; i++) { lua_pushinteger(L, more[i].v); lua_setfield(L, 2, more[i].n); }
    lua_pushcfunction(L, ux_forked); lua_pushvalue(L, 1); lua_pushcclosure(L, ux_check, 1); return 3;
}
