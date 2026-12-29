/* Processes, signals, pipes and identity for the std part. The original runs every script in a process of its own; here the script lives inside the app:
   nothing in this file may end the app, and everything a script changes in the process (signal handlers, environment, locale, limits) is put back by moc_std_leave. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <glob.h>
#include <limits.h>
#include <locale.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <spawn.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
#ifdef __APPLE__
#include <mach/mach_time.h>
#include <mach-o/dyld.h>
#endif
#include "mocpath.h"                                         /* after every system header */
#include "mocroot.h"
#include "lua.h"
#include "lauxlib.h"
#include "compat/std_calls.h"
#include "../../iOS/RootHelper.h"
extern void moc_root_state(MocRootState *) __attribute__((weak));
extern char **environ;
extern int moc_lua_hook_allow(lua_State *L, int on);

int moc_std_forked = 0;
static int as_app = 0;                              /* run_with_mobile_sync: programs and files without root */
volatile int moc_std_sigflag = 0;                   /* read by the engine's pause_point */
static int stopping(void) { return !moc_std_forked && moc_host_should_stop && moc_host_should_stop(); }
static int fail(lua_State *L, int e) { lua_pushnil(L); lua_pushstring(L, strerror(e)); lua_pushinteger(L, e); return 3; }
static int result(lua_State *L, int r) { if (r == -1) return fail(L, errno); lua_pushboolean(L, 1); return 1; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }

/* ---------- children ---------- */
enum { OWNED = 1, FORKED = 2, DAEMON = 3 };                  /* OWNED ends with the script, FORKED on Stop, DAEMON never */
static struct { pid_t pid; int kind, group; } kids[256];
static int nkids;
static void track(pid_t pid, int kind, int group) { if (nkids < (int)(sizeof kids / sizeof *kids)) { kids[nkids].pid = pid; kids[nkids].kind = kind; kids[nkids++].group = group; } }
void moc_std_track(pid_t pid) { track(pid, FORKED, 0); }
void moc_std_untrack(pid_t pid) { for (int i = 0; i < nkids; i++) if (kids[i].pid == pid) { kids[i] = kids[--nkids]; return; } }
static void reap(void) { for (int i = nkids - 1; i >= 0; i--) { int s; pid_t r = waitpid(kids[i].pid, &s, WNOHANG); if (r == kids[i].pid || (r < 0 && errno == ECHILD)) kids[i] = kids[--nkids]; } }
/* "Any child" means the script's: the app has others (the root helper, the windows of scripts), which are never collected here. */
static pid_t wait_some(pid_t pid, int *status, int options) {
    if ((pid != -1 && pid != 0) || moc_std_forked) return waitpid(pid, status, options);
    pid_t got = 0; int known = 0;
    for (int i = 0; i < nkids && !got; i++) { pid_t r = waitpid(kids[i].pid, status, options); if (r > 0) got = r; else if (r == 0) known = 1; }
    if (!got && !known) { errno = ECHILD; return -1; }
    return got;
}
pid_t moc_std_waitpid(lua_State *L, pid_t pid, int *status, int options) {
    double step = 0.001;
    for (;;) {
        pid_t r = wait_some(pid, status, options | WNOHANG);
        if (r < 0 && errno == EINTR) continue;
        if (r > 0 && (WIFEXITED(*status) || WIFSIGNALED(*status))) moc_std_untrack(r);
        if (r != 0 || (options & WNOHANG)) return r;
        moc_lua_poll(L);
        struct timespec t = {0, (long)(step * 1e9)}; nanosleep(&t, NULL);
        if (step < 0.03) step *= 1.5;
    }
}
void moc_std_wait_fd(lua_State *L, int fd, short events) {
    int fl = fcntl(fd, F_GETFL);
    if (fl < 0 || (fl & O_NONBLOCK)) return;
    for (;;) { struct pollfd p = {fd, events, 0}; int r = poll(&p, 1, 100); if (r > 0 || (r < 0 && errno != EINTR)) return; moc_lua_poll(L); }
}

/* ---------- spawn ---------- */
static const char *DEFAULT_PATH = "/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin:/var/jb/usr/bin:/var/jb/bin:/var/jb/usr/sbin:/var/jb/sbin:/var/jb/usr/local/bin";
static int runnable(const char *p) { struct stat s; return stat(p, &s) == 0 && S_ISREG(s.st_mode) && access(p, X_OK) == 0; }
static int find_program(const char *name, char *out, size_t cap) {
    if (strchr(name, '/')) { char m[MOC_PATH_MAX]; const char *p = moc_path_map(name, m); if (strlen(p) >= cap) return ENAMETOOLONG; strcpy(out, p); struct stat s; return stat(p, &s) ? errno : 0; }
    for (int k = 0; k < 2; k++) {
        const char *path = k ? DEFAULT_PATH : getenv("PATH"); if (!path) continue;
        while (*path) { size_t n = strcspn(path, ":"); if (n && n + strlen(name) + 2 < cap) { snprintf(out, cap, "%.*s/%s", (int)n, path, name); if (runnable(out)) return 0; } path += n; if (*path) path++; }
    }
    return ENOENT;
}
static int l_which(lua_State *L) { char p[MOC_PATH_MAX]; const char *n = luaL_checkstring(L, 1); int e = *n ? find_program(n, p, sizeof p) : ENOENT; if (e) return fail(L, e); lua_pushstring(L, p); return 1; }
/* The shell of this phone, or NULL: iOS has none of its own, a jailbreak brings one. */
const char *moc_find_shell(void) {
    static const char *const at[] = {"/var/jb/bin/sh", "/var/jb/usr/bin/sh", "/bin/sh", "/usr/bin/sh"};
#ifndef __APPLE__
    if (getenv("MOC_NO_SHELL")) return NULL;                 /* tests of the built-in shell */
#endif
    static char found[MOC_PATH_MAX]; static int looked;        /* once per launch of the app; scripts run one at a time */
    if (!looked) {
        glob_t g; looked = 1;
        for (size_t i = 0; i < sizeof at / sizeof *at && !found[0]; i++) if (runnable(at[i])) snprintf(found, sizeof found, "%s", at[i]);
        if (!found[0] && glob("/private/var/containers/Bundle/Application/.jbroot-*/bin/sh", 0, NULL, &g) == 0) { for (size_t i = 0; i < g.gl_pathc && !found[0]; i++) if (runnable(g.gl_pathv[i])) snprintf(found, sizeof found, "%s", g.gl_pathv[i]); globfree(&g); }
    }
    return found[0] ? found : NULL;
}
static int l_find_shell(lua_State *L) { const char *s = moc_find_shell(); if (!s) return 0; lua_pushstring(L, s); return 1; }
static int opt_fd(lua_State *L, int t, const char *k) { lua_getfield(L, t, k); int fd = lua_isnil(L, -1) ? -1 : (int)luaL_checkinteger(L, -1); lua_pop(L, 1); return fd; }
/* args(argv): raises what spawn would raise about them, before the caller has opened pipes for the program */
static lua_Integer check_args(lua_State *L, int t) {
    lua_Integer n = luaL_len(L, t); if (n < 1 || n > 4096) return luaL_error(L, "spawn: 1..4096 arguments");
    for (lua_Integer i = 0; i < n; i++) { lua_rawgeti(L, t, i + 1); size_t len; const char *a = lua_tolstring(L, -1, &len); if (!a || strlen(a) != len) return luaL_error(L, "spawn: argument %d must be a string without \\0", (int)i); lua_pop(L, 1); }
    return n;
}
static int l_args(lua_State *L) { luaL_checktype(L, 1, LUA_TTABLE); check_args(L, 1); return 0; }
/* spawn(program, {argv0, arg1, …}, {stdin=, stdout=, stderr=, env={k=v}, cwd=, daemon=true, root=true, mobile=true}) -> pid | nil, message, errno. The child leads a process group of its own.
   Programs run as root, as in the original, and as the app when the system refuses that. root: root or not at all. mobile: as the app. */
static int l_spawn(lua_State *L) {
    char prog[MOC_PATH_MAX], cwd[MOC_PATH_MAX] = "";
    const char *name = luaL_checkstring(L, 1); luaL_checktype(L, 2, LUA_TTABLE); if (lua_isnoneornil(L, 3)) { lua_settop(L, 2); lua_newtable(L); } luaL_checktype(L, 3, LUA_TTABLE); lua_settop(L, 3);
    int fds[3] = {opt_fd(L, 3, "stdin"), opt_fd(L, 3, "stdout"), opt_fd(L, 3, "stderr")};
    lua_getfield(L, 3, "daemon"); int daemon_ = lua_toboolean(L, -1); lua_getfield(L, 3, "root"); int must = lua_toboolean(L, -1); lua_getfield(L, 3, "mobile"); int root = must || (!lua_toboolean(L, -1) && !as_app); lua_pop(L, 3);
    int e = *name ? find_program(name, prog, sizeof prog) : ENOENT; if (e) return fail(L, e);
    lua_Integer n = luaL_len(L, 2); if (n < 1 || n > 4096) return luaL_error(L, "spawn: 1..4096 arguments");
    char **argv = lua_newuserdatauv(L, (size_t)(n + 1) * sizeof *argv, 0); luaL_checkstack(L, (int)n + 16, "too many arguments");
    for (lua_Integer i = 0; i < n; i++) { lua_rawgeti(L, 2, i + 1); size_t len; const char *a = lua_tolstring(L, -1, &len); if (!a || strlen(a) != len) return luaL_error(L, "spawn: argument %d must be a string without \\0", (int)i); argv[i] = (char *)(uintptr_t)a; }
    argv[n] = NULL;
    char **env = environ;
    lua_getfield(L, 3, "env");
    if (lua_istable(L, -1)) {
        int t = lua_gettop(L), c = 0; for (lua_pushnil(L); lua_next(L, t); lua_pop(L, 1)) c++;
        if (c > 4096) return luaL_error(L, "spawn: too many variables");
        env = lua_newuserdatauv(L, (size_t)(c + 1) * sizeof *env, 0); lua_newtable(L); int keep = lua_gettop(L), k = 0;
        for (lua_pushnil(L); lua_next(L, t); lua_pop(L, 1)) { if (lua_type(L, -2) != LUA_TSTRING || !lua_isstring(L, -1) || k >= c) continue; lua_pushvalue(L, -1); lua_pushfstring(L, "%s=%s", lua_tostring(L, -3), lua_tostring(L, -1)); env[k] = (char *)(uintptr_t)lua_tostring(L, -1); lua_rawseti(L, keep, ++k); lua_pop(L, 1); }
        env[k] = NULL;
    }
    lua_getfield(L, 3, "cwd"); if (lua_isstring(L, -1)) { char m[MOC_PATH_MAX]; const char *p = moc_path_map(lua_tostring(L, -1), m); if (strlen(p) < sizeof cwd) strcpy(cwd, p); }
    else moc_path_here(cwd, sizeof cwd);                     /* a folder the app cannot stand in itself */
    posix_spawn_file_actions_t fa; posix_spawnattr_t at; pid_t pid = 0; short flags = POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETPGROUP; int here = -1;
    posix_spawn_file_actions_init(&fa); posix_spawnattr_init(&at);
    sigset_t def, none; sigemptyset(&none); sigemptyset(&def); { static const int s[] = {SIGPIPE, SIGINT, SIGQUIT, SIGTERM, SIGHUP, SIGCHLD, SIGALRM, SIGUSR1, SIGUSR2}; for (size_t i = 0; i < sizeof s / sizeof *s; i++) sigaddset(&def, s[i]); }
    posix_spawnattr_setsigdefault(&at, &def); posix_spawnattr_setsigmask(&at, &none); posix_spawnattr_setpgroup(&at, 0);
#ifdef __APPLE__
    flags |= POSIX_SPAWN_CLOEXEC_DEFAULT;                    /* the child gets 0, 1 and 2 only, not the files of the app */
#endif
    if (cwd[0]) {
        int (*ch)(posix_spawn_file_actions_t *, const char *); *(void **)&ch = dlsym(RTLD_DEFAULT, "posix_spawn_file_actions_addchdir_np");
        if (ch) e = ch(&fa, cwd); else { here = open(".", O_RDONLY | O_CLOEXEC); if (here < 0 || chdir(cwd)) e = errno; }
    }
    for (int i = 0; i < 3 && !e; i++) e = fds[i] >= 0 ? posix_spawn_file_actions_adddup2(&fa, fds[i], i) : posix_spawn_file_actions_addopen(&fa, i, "/dev/null", i ? O_WRONLY : O_RDONLY, 0);
    if (!e) {
        posix_spawnattr_setflags(&at, flags); e = root ? moc_root_attributes(&at) : moc_mobile_attributes(&at);
        if (!e) e = posix_spawn(&pid, prog, &fa, &at, argv, env);
        if (e && root && !must) {                            /* the attributes cannot be taken back: a new set */
            posix_spawnattr_destroy(&at); posix_spawnattr_init(&at);
            posix_spawnattr_setsigdefault(&at, &def); posix_spawnattr_setsigmask(&at, &none); posix_spawnattr_setpgroup(&at, 0); posix_spawnattr_setflags(&at, flags);
            e = posix_spawn(&pid, prog, &fa, &at, argv, env);
        }
    }
    if (here >= 0) { if (fchdir(here)) { /* the old folder is gone */ } close(here); }
    posix_spawn_file_actions_destroy(&fa); posix_spawnattr_destroy(&at);
    if (e) return fail(L, e);
    reap(); track(pid, daemon_ ? DAEMON : OWNED, 1);
    lua_pushinteger(L, pid); return 1;
}
static int push_status(lua_State *L, int s) { if (WIFSIGNALED(s)) { lua_pushliteral(L, "signal"); lua_pushinteger(L, WTERMSIG(s)); } else { lua_pushliteral(L, "exit"); lua_pushinteger(L, WEXITSTATUS(s)); } return 2; }
/* A number that is no process: cut to 32 bits it could become -1, which is every process there is. */
static pid_t check_pid(lua_State *L, int i) { lua_Integer n = luaL_checkinteger(L, i); luaL_argcheck(L, n >= -INT_MAX && n <= INT_MAX, i, "not a process id"); return (pid_t)n; }
static int l_wait(lua_State *L) {                             /* wait(pid [, nohang]) -> "exit"|"signal", code | nil (still running) | nil, message, errno */
    int s = 0; pid_t p = check_pid(L, 1); pid_t r = moc_std_waitpid(L, p, &s, lua_toboolean(L, 2) ? WNOHANG : 0);
    if (r < 0) return fail(L, errno);
    if (r == 0) { lua_pushnil(L); return 1; }
    return push_status(L, s);
}
static int l_kill_group(lua_State *L) { pid_t p = check_pid(L, 1); int s = (int)luaL_checkinteger(L, 2); if (p < 2) return fail(L, EINVAL); return result(L, moc_root_kill(lua_toboolean(L, 3) ? -p : p, s)); }
static int l_kill_children(lua_State *L) { int s = (int)luaL_optinteger(L, 1, SIGKILL), n = 0; reap(); for (int i = 0; i < nkids; i++) if (moc_root_kill(kids[i].group ? -kids[i].pid : kids[i].pid, s) == 0) n++; lua_pushinteger(L, n); return 1; }
/* Descriptors of pipe, open and socketpair are the script's until a file handle or capture() takes them: what an error or Stop leaves open is closed after the script. */
static int l_pipe(lua_State *L) { int p[2]; if (pipe(p)) return fail(L, errno); fcntl(p[0], F_SETFD, FD_CLOEXEC); fcntl(p[1], F_SETFD, FD_CLOEXEC); lua_pushinteger(L, moc_std_fd_mine(p[0])); lua_pushinteger(L, moc_std_fd_mine(p[1])); return 2; }
static int l_open(lua_State *L) { const char *p = luaL_checkstring(L, 1), *m = luaL_checkstring(L, 2); int f = *m == 'r' ? O_RDONLY : O_WRONLY | O_CREAT | (*m == 'a' ? O_APPEND : O_TRUNC); int fd = open(p, f | O_CLOEXEC | O_NOCTTY, 0644); if (fd < 0) return fail(L, errno); lua_pushinteger(L, moc_std_fd_mine(fd)); return 1; }
static int l_close(lua_State *L) { int fd = (int)luaL_checkinteger(L, 1); moc_std_fd_lose(fd); return result(L, close(fd)); }
static int l_nonblock(lua_State *L) { int fd = (int)luaL_checkinteger(L, 1), f = fcntl(fd, F_GETFL); if (f < 0) return fail(L, errno); return result(L, fcntl(fd, F_SETFL, lua_toboolean(L, 2) ? f | O_NONBLOCK : f & ~O_NONBLOCK)); }
/* Bytes that are ready; "" at the end of the data; nil = nothing yet. wait: seconds, <0 = until something comes. */
static int l_read(lua_State *L) {
    int fd = (int)luaL_checkinteger(L, 1); double wait = luaL_optnumber(L, 2, -1), end = now() + wait; char b[65536];
    for (;;) {
        double left = wait < 0 ? 0.1 : end - now(); struct pollfd p = {fd, POLLIN, 0}; int r = poll(&p, 1, left <= 0 ? 0 : left > 0.1 ? 100 : (int)(left * 1000) + 1);
        if (r > 0) { ssize_t k = read(fd, b, sizeof b); if (k >= 0) { lua_pushlstring(L, b, (size_t)k); return 1; } if (errno != EINTR && errno != EAGAIN) return fail(L, errno); }
        else if (r < 0 && errno != EINTR) return fail(L, errno);
        moc_lua_poll(L);
        if (wait >= 0 && end - now() <= 0) { lua_pushnil(L); return 1; }
    }
}
ssize_t moc_std_put(int fd, const char *s, size_t n) {         /* a closed reader must not raise SIGPIPE in the app */
    sigset_t pipe_, old, pend; sigemptyset(&pipe_); sigaddset(&pipe_, SIGPIPE); pthread_sigmask(SIG_BLOCK, &pipe_, &old);
    ssize_t r = write(fd, s, n); int e = errno;
    if (r < 0 && e == EPIPE) { sigpending(&pend); if (sigismember(&pend, SIGPIPE)) { int g; sigwait(&pipe_, &g); } }
    pthread_sigmask(SIG_SETMASK, &old, NULL); errno = e; return r;
}
static int l_write(lua_State *L) {
    int fd = (int)luaL_checkinteger(L, 1); size_t n, i = 0; const char *s = luaL_checklstring(L, 2, &n); int fl = fcntl(fd, F_GETFL); if (fl < 0) return fail(L, errno);
    if (!(fl & O_NONBLOCK)) fcntl(fd, F_SETFL, fl | O_NONBLOCK);
    int e = 0;
    while (i < n) { ssize_t k = moc_std_put(fd, s + i, n - i); if (k > 0) { i += (size_t)k; continue; } if (k < 0 && errno != EAGAIN && errno != EINTR) { e = errno; break; } struct pollfd p = {fd, POLLOUT, 0}; poll(&p, 1, 100); moc_lua_poll(L); }
    fcntl(fd, F_SETFL, fl);
    if (e) return fail(L, e);
    lua_pushinteger(L, (lua_Integer)n); return 1;
}
/* capture(out, err, seconds | nil [, stdin fd, data]) -> out text, err text, timed out. Closes the descriptors. */
typedef struct { int fd; size_t n, cap; char *b; } Cap;
typedef struct { Cap c[2]; int in; } Caps;
static int caps_gc(lua_State *L) { Caps *c = luaL_checkudata(L, 1, "moc.std.capture"); for (int i = 0; i < 2; i++) { if (c->c[i].fd >= 0) close(c->c[i].fd); free(c->c[i].b); c->c[i].fd = -1; c->c[i].b = NULL; } if (c->in >= 0) close(c->in); c->in = -1; return 0; }
static int l_capture(lua_State *L) {
    int a = (int)luaL_checkinteger(L, 1), b = (int)luaL_checkinteger(L, 2), late = 0; double limit = luaL_optnumber(L, 3, -1), end = now() + limit;
    int in = (int)luaL_optinteger(L, 4, -1); size_t n = 0, at = 0; const char *data = luaL_optlstring(L, 5, "", &n);
    Caps *c = lua_newuserdatauv(L, sizeof *c, 0); memset(c, 0, sizeof *c); c->c[0].fd = a; c->c[1].fd = b; c->in = in;
    if (luaL_newmetatable(L, "moc.std.capture")) { lua_pushcfunction(L, caps_gc); lua_setfield(L, -2, "__gc"); }
    lua_setmetatable(L, -2); moc_std_fd_lose(a); moc_std_fd_lose(b); moc_std_fd_lose(in);
    if (in >= 0) fcntl(in, F_SETFL, fcntl(in, F_GETFL) | O_NONBLOCK);
    if (in >= 0 && !n) { close(in); c->in = -1; }
    while (c->c[0].fd >= 0 || c->c[1].fd >= 0) {
        if (limit >= 0 && now() > end) { late = 1; break; }
        struct pollfd p[3] = {{c->c[0].fd, POLLIN, 0}, {c->c[1].fd, POLLIN, 0}, {c->in, POLLOUT, 0}};
        int r = poll(p, 3, limit >= 0 && limit < 0.1 ? 10 : 100);
        moc_lua_poll(L);
        if (r <= 0) continue;
        if (p[2].revents) { ssize_t k = moc_std_put(c->in, data + at, n - at); if (k > 0) at += (size_t)k; if (at >= n || (k < 0 && errno != EAGAIN && errno != EINTR)) { close(c->in); c->in = -1; } }
        for (int i = 0; i < 2; i++) if (p[i].revents) {
            Cap *q = &c->c[i];
            if (q->cap - q->n < 65536) { size_t cap = q->cap ? q->cap * 2 : 65536 * 2; if (cap > (size_t)256 << 20) return luaL_error(L, "output is larger than 256 MiB"); char *m = realloc(q->b, cap); if (!m) return luaL_error(L, "not enough memory"); q->b = m; q->cap = cap; }
            ssize_t k = read(q->fd, q->b + q->n, q->cap - q->n);
            if (k > 0) q->n += (size_t)k; else if (k == 0 || (errno != EAGAIN && errno != EINTR)) { close(q->fd); q->fd = -1; }
        }
    }
    lua_pushlstring(L, c->c[0].b ? c->c[0].b : "", c->c[0].n); lua_pushlstring(L, c->c[1].b ? c->c[1].b : "", c->c[1].n); lua_pushboolean(L, late); return 3;
}

/* ---------- io.popen: a normal file handle over a pipe whose reads give up on Stop ---------- */
#ifdef __APPLE__
typedef int io_n; typedef int io_r;
#else
typedef size_t io_n; typedef ssize_t io_r;
#endif
static io_r pp_read(void *c, char *b, io_n n) {
    int fd = (int)(intptr_t)c; if (fcntl(fd, F_GETFL) & O_NONBLOCK) return (io_r)read(fd, b, (size_t)n);      /* f:setnonblock(true) */
    for (;;) { struct pollfd p = {fd, POLLIN, 0}; int r = poll(&p, 1, 100); if (r > 0) { ssize_t k = read(fd, b, (size_t)n); if (k >= 0 || errno != EINTR) return (io_r)k; } else if (r < 0 && errno != EINTR) return -1; if (stopping()) { errno = EINTR; return -1; } }
}
static io_r pp_write(void *c, const char *b, io_n n) {
    int fd = (int)(intptr_t)c;
    for (;;) { struct pollfd p = {fd, POLLOUT, 0}; int r = poll(&p, 1, 100); if (r > 0) { ssize_t k = moc_std_put(fd, b, (size_t)n); if (k >= 0 || errno != EINTR) return (io_r)k; } else if (r < 0 && errno != EINTR) return -1; if (stopping()) { errno = EINTR; return -1; } }
}
static int pp_close(void *c) { return close((int)(intptr_t)c); }
static int leaving = 0;
static int popen_close(lua_State *L) {
    luaL_Stream *p = luaL_checkudata(L, 1, LUA_FILEHANDLE); FILE *f = p->f; lua_getiuservalue(L, 1, 1); pid_t pid = (pid_t)lua_tointeger(L, -1); lua_pop(L, 1);
    fclose(f); int s = 0; pid_t r;
    while ((r = waitpid(pid, &s, WNOHANG)) == 0 || (r < 0 && errno == EINTR)) { if (leaving || stopping()) moc_root_kill(-pid, SIGKILL); struct timespec t = {0, 5000000}; nanosleep(&t, NULL); }
    if (r < 0) return luaL_fileresult(L, 0, NULL);
    moc_std_untrack(pid);
    if (WIFEXITED(s) && WEXITSTATUS(s) == 0) lua_pushboolean(L, 1); else lua_pushnil(L);
    return 1 + push_status(L, s);
}
static int l_popen_file(lua_State *L) {                       /* popen_file(fd, "r"|"w"|"d" (both), pid) -> file */
    int fd = (int)luaL_checkinteger(L, 1); const char *m = luaL_checkstring(L, 2); lua_Integer pid = luaL_checkinteger(L, 3);
    luaL_Stream *p = lua_newuserdatauv(L, sizeof *p, 2); p->closef = NULL; p->f = NULL; luaL_setmetatable(L, LUA_FILEHANDLE);
    lua_pushinteger(L, pid); lua_setiuservalue(L, -2, 1); lua_pushinteger(L, fd); lua_setiuservalue(L, -2, 2);
#ifdef __APPLE__
    p->f = funopen((void *)(intptr_t)fd, *m != 'w' ? pp_read : NULL, *m != 'r' ? pp_write : NULL, NULL, pp_close);
#else
    cookie_io_functions_t io = {*m != 'w' ? pp_read : NULL, *m != 'r' ? pp_write : NULL, NULL, pp_close};
    p->f = fopencookie((void *)(intptr_t)fd, *m == 'r' ? "r" : *m == 'w' ? "w" : "r+", io);
#endif
    moc_std_fd_lose(fd); if (!p->f) { int e = errno; close(fd); return fail(L, e); }
    p->closef = popen_close; return 1;
}
/* popen_temp(on_close): a temporary file whose close calls on_close(contents) and returns its results: io.popen of the built-in shell. */
static int temp_drop(lua_State *L) { fclose(((luaL_Stream *)lua_touserdata(L, 1))->f); return 0; }      /* the contents did not fit into memory: the collector closes the file */
static int temp_close(lua_State *L) {
    luaL_Stream *p = luaL_checkudata(L, 1, LUA_FILEHANDLE); FILE *f = p->f; int top = lua_gettop(L); lua_getiuservalue(L, 1, 1);
    if (leaving) { fclose(f); return 0; }
    p->closef = temp_drop; luaL_Buffer b; luaL_buffinit(L, &b); fflush(f); rewind(f); size_t n; do { char *s = luaL_prepbuffer(&b); n = fread(s, 1, LUAL_BUFFERSIZE, f); luaL_addsize(&b, n); } while (n); luaL_pushresult(&b); p->closef = NULL; fclose(f);
    lua_call(L, 1, LUA_MULTRET); return lua_gettop(L) - top;
}
static int l_popen_temp(lua_State *L) {
    luaL_checktype(L, 1, LUA_TFUNCTION); size_t n; const char *s = luaL_optlstring(L, 2, "", &n);
    luaL_Stream *p = lua_newuserdatauv(L, sizeof *p, 1); p->closef = NULL; p->f = NULL; luaL_setmetatable(L, LUA_FILEHANDLE); lua_pushvalue(L, 1); lua_setiuservalue(L, -2, 1);
    p->f = tmpfile(); if (!p->f) return fail(L, errno);
    if (n) {
        if (fwrite(s, 1, n, p->f) != n || fflush(p->f)) { int e = errno; fclose(p->f); return fail(L, e ? e : ENOSPC); }        /* no room: never a shortened output that looks whole; closef is still NULL, the handle counts as closed */
        rewind(p->f);
    }
    p->closef = temp_close; return 1;
}

/* duo(fn): dpopen for the built-in shell, a file the script writes to and reads from. The command runs with the first read, wclose or close: fn(what was written) -> output, exit code.
   User values: the function until it was taken, the exit code, the error that ended it: every later read, wclose and close gives that error again, and the command never runs a second time. */
static int duo_close(lua_State *L);
static int duo_work(lua_State *L) {                                      /* (handle, function) */
    int i = 1; FILE *f = ((luaL_Stream *)lua_touserdata(L, 1))->f; if (fflush(f) || ferror(f)) luaL_error(L, "input of the command: %s", strerror(errno ? errno : ENOSPC));
    luaL_Buffer b; luaL_buffinit(L, &b); rewind(f); size_t n; do { char *s = luaL_prepbuffer(&b); n = fread(s, 1, LUAL_BUFFERSIZE, f); luaL_addsize(&b, n); } while (n); luaL_pushresult(&b);
    lua_call(L, 1, 2); lua_setiuservalue(L, i, 2);
    const char *s = lua_tolstring(L, -1, &n); rewind(f); if (ftruncate(fileno(f), 0) || (s && (fwrite(s, 1, n, f) != n || fflush(f)))) luaL_error(L, "output of the command: %s", strerror(errno ? errno : ENOSPC));
    rewind(f); return 0;
}
static void duo_run(lua_State *L, int i) {
    luaL_Stream *p = lua_touserdata(L, i); if (!p || p->closef != duo_close) return;
    i = lua_absindex(L, i); lua_pushcfunction(L, duo_work); lua_pushvalue(L, i);
    if (lua_getiuservalue(L, i, 1) != LUA_TFUNCTION) { lua_pop(L, 3); if (lua_getiuservalue(L, i, 3) != LUA_TNIL) lua_error(L); lua_pop(L, 1); return; }
    lua_pushnil(L); lua_setiuservalue(L, i, 1);
    if (lua_pcall(L, 2, 0, 0)) { lua_pushvalue(L, -1); lua_setiuservalue(L, i, 3); lua_error(L); }
}
static int duo_go(lua_State *L) { duo_run(L, 1); return 0; }
static int duo_close(lua_State *L) {
    luaL_Stream *p = luaL_checkudata(L, 1, LUA_FILEHANDLE); FILE *f = p->f; if (leaving) { fclose(f); return 0; }
    p->closef = duo_close; lua_pushcfunction(L, duo_go); lua_pushvalue(L, 1); int bad = lua_pcall(L, 1, 0, 0); p->closef = NULL; fclose(f); if (bad) return lua_error(L);
    lua_getiuservalue(L, 1, 2); int code = (int)lua_tointeger(L, -1); if (code) lua_pushnil(L); else lua_pushboolean(L, 1);
    lua_pushliteral(L, "exit"); lua_pushinteger(L, code); return 3;
}
static int l_duo(lua_State *L) {
    luaL_checktype(L, 1, LUA_TFUNCTION); luaL_Stream *p = lua_newuserdatauv(L, sizeof *p, 3); p->closef = NULL; p->f = NULL; luaL_setmetatable(L, LUA_FILEHANDLE); lua_pushvalue(L, 1); lua_setiuservalue(L, -2, 1);
    p->f = tmpfile(); if (!p->f) return fail(L, errno); p->closef = duo_close; return 1;
}
/* What the original's file handles have besides Lua's own methods: getfd (-1: closed), getpid (0: no program), setnonblock(boolean), wclose = no more input for the program (dpopen). */
static int file_fd(lua_State *L) {
    luaL_Stream *p = luaL_checkudata(L, 1, LUA_FILEHANDLE); if (!p->closef) return -1; if (p->closef != popen_close) return fileno(p->f);
    lua_getiuservalue(L, 1, 2); int fd = (int)lua_tointeger(L, -1); lua_pop(L, 1); return fd;
}
static int f_getfd(lua_State *L) { lua_pushinteger(L, file_fd(L)); return 1; }
static int f_getpid(lua_State *L) { luaL_Stream *p = luaL_checkudata(L, 1, LUA_FILEHANDLE); if (p->closef == popen_close) lua_getiuservalue(L, 1, 1); else lua_pushinteger(L, 0); return 1; }
static int f_isdpopen(lua_State *L) { luaL_Stream *p = luaL_checkudata(L, 1, LUA_FILEHANDLE); lua_pushboolean(L, p->closef == popen_close || p->closef == duo_close); return 1; }
static int f_setnonblock(lua_State *L) {
    int fd = file_fd(L); luaL_checktype(L, 2, LUA_TBOOLEAN); int fl = fcntl(fd, F_GETFL); lua_pushinteger(L, fl < 0 || fcntl(fd, F_SETFL, lua_toboolean(L, 2) ? fl | O_NONBLOCK : fl & ~O_NONBLOCK) ? -1 : (fl & O_NONBLOCK) != 0);      /* the state before, as the original */ return 1;
}
static int f_wclose(lua_State *L) {
    luaL_Stream *p = luaL_checkudata(L, 1, LUA_FILEHANDLE); if (p->closef == duo_close) { duo_run(L, 1); return luaL_execresult(L, 0); }
    if (p->closef) fflush(p->f);
    return shutdown(file_fd(L), SHUT_WR) ? luaL_fileresult(L, 0, NULL) : luaL_execresult(L, 0);
}
static int f_dclose(lua_State *L) { luaL_checkudata(L, 1, LUA_FILEHANDLE); lua_settop(L, 1); lua_getfield(L, 1, "close"); lua_insert(L, 1); lua_call(L, 1, LUA_MULTRET); return lua_gettop(L); }
static int l_socketpair(lua_State *L) { int p[2]; if (socketpair(AF_UNIX, SOCK_STREAM, 0, p)) return fail(L, errno); fcntl(p[0], F_SETFD, FD_CLOEXEC); fcntl(p[1], F_SETFD, FD_CLOEXEC); lua_pushinteger(L, moc_std_fd_mine(p[0])); lua_pushinteger(L, moc_std_fd_mine(p[1])); return 2; }

/* ---------- signals ---------- */
#ifndef NSIG
#define NSIG 65
#endif
static volatile sig_atomic_t sig_seen[NSIG];
static struct sigaction sig_saved[NSIG]; static unsigned char sig_changed[NSIG];
static struct sigaction sig_told[NSIG];             /* what the script asked for, and reads back: handlers of the app stay out of its sight */
static unsigned char sig_held[NSIG];                /* blocked with moc_std_sigmask: waits in sig_seen. The masks of the app's threads stay as they are. */
static const char k_sig = 0, k_exit = 0;
static void sig_note(int s) { int e = errno; if (s > 0 && s < NSIG) sig_seen[s] = 1; moc_std_sigflag = 1; errno = e; }
static int sig_crash(int s) { return s == SIGSEGV || s == SIGBUS || s == SIGFPE || s == SIGILL || s == SIGTRAP || s == SIGABRT || s == SIGSYS; }       /* a returning handler would repeat the fault for ever: only remembered for raise() */
static int sig_harmless(int s) { return s == SIGCHLD || s == SIGURG || s == SIGCONT || s == SIGWINCH || s == SIGIO
#ifdef SIGINFO
    || s == SIGINFO
#endif
    ; }
static int sig_set(int s, void (*h)(int), int flags) {
    struct sigaction a, old; memset(&a, 0, sizeof a); a.sa_handler = h; a.sa_flags = flags | SA_RESTART; sigfillset(&a.sa_mask);
    if (sigaction(s, &a, &old)) return -1;
    if (!sig_changed[s] && !moc_std_forked) { sig_changed[s] = 1; sig_saved[s] = old; }
    return 0;
}
/* The default of these two would end the app: the script ends instead (alarm), or its write fails (pipe). */
static void (*sig_default(int s))(int) { return moc_std_forked ? SIG_DFL : s == SIGALRM ? sig_note : s == SIGPIPE ? SIG_IGN : SIG_DFL; }
static void sig_table(lua_State *L) { if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_sig) != LUA_TTABLE) { lua_pop(L, 1); lua_newtable(L); lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_sig); } }
static void end_script(lua_State *L) { if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_exit) == LUA_TFUNCTION) lua_call(L, 0, 0); luaL_error(L, "terminated"); }
static int l_set_exit(lua_State *L) { luaL_checktype(L, 1, LUA_TFUNCTION); lua_settop(L, 1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_exit); return 0; }
/* signal(number, function | "SIG_DFL" | "SIG_IGN" | nil, flags) -> the previous handler in the same form; nothing when the system refuses (as luaposix). */
static int l_signal(lua_State *L) {
    int s = (int)luaL_checkinteger(L, 1), flags = (int)luaL_optinteger(L, 3, 0); lua_settop(L, 2);
    static const char *const names[] = {"SIG_DFL", "SIG_IGN", NULL}; int fn = lua_isfunction(L, 2), k = fn ? 0 : luaL_checkoption(L, 2, "SIG_DFL", names);
    if (s < 1 || s >= NSIG || s == SIGKILL || s == SIGSTOP) return 0;
    if (!sig_crash(s) && sig_set(s, fn ? sig_note : k ? SIG_IGN : sig_default(s), flags)) return 0;
    memset(&sig_told[s], 0, sizeof sig_told[s]); sig_told[s].sa_handler = fn ? sig_note : k ? SIG_IGN : SIG_DFL; sig_told[s].sa_flags = flags;
    sig_table(L); lua_rawgeti(L, -1, s); if (lua_isnil(L, -1)) { lua_pop(L, 1); lua_pushliteral(L, "SIG_DFL"); }
    if (fn) lua_pushvalue(L, 2); else if (k) lua_pushliteral(L, "SIG_IGN"); else lua_pushnil(L);
    lua_rawseti(L, -3, s); return 1;
}
int moc_std_sigaction(lua_State *L, int s, const struct sigaction *a, struct sigaction *old) {
    void (*h)(int) = a ? a->sa_handler : SIG_DFL;             /* sig_note: a Lua function of posix.signal, handed out before as the old handler */
    if (s < 1 || s >= NSIG || (a && (s == SIGKILL || s == SIGSTOP)) || (h != SIG_DFL && h != SIG_IGN && h != sig_note)) { errno = EINVAL; return -1; }
    struct sigaction was = sig_told[s];
    if (a) {
        if (!sig_crash(s) && sig_set(s, h == SIG_DFL ? sig_default(s) : h, a->sa_flags & ~SA_SIGINFO)) return -1;
        sig_told[s] = *a; sig_table(L);                      /* [s]: the handler as deliver() wants it, [-s]: a function that may come back */
        if (was.sa_handler == sig_note && h != sig_note) { lua_rawgeti(L, -1, s); lua_rawseti(L, -2, -s); }
        if (h != sig_note) { if (h == SIG_IGN) lua_pushliteral(L, "SIG_IGN"); else lua_pushnil(L); lua_rawseti(L, -2, s); }
        else if (was.sa_handler != sig_note) { lua_rawgeti(L, -1, -s); lua_rawseti(L, -2, s); }
        lua_pop(L, 1);
    }
    if (old) *old = was;
    return 0;
}
int moc_std_sigmask(int how, const sigset_t *set, sigset_t *old) {
    if (old) { sigemptyset(old); for (int s = 1; s < NSIG; s++) if (sig_held[s]) sigaddset(old, s); }
    if (!set) return 0;
    if (how != SIG_BLOCK && how != SIG_UNBLOCK && how != SIG_SETMASK) { errno = EINVAL; return -1; }
    for (int s = 1; s < NSIG; s++) {
        int in = sigismember(set, s) == 1; if (s == SIGKILL || s == SIGSTOP || (!in && how != SIG_SETMASK)) continue;
        int hold = in && how != SIG_UNBLOCK; struct sigaction now_;
        if (hold && !sig_held[s] && !sig_crash(s) && !sigaction(s, NULL, &now_) && now_.sa_handler == SIG_DFL) sig_set(s, sig_note, 0);      /* seen only this way; a handler of the app's own stays */
        sig_held[s] = (unsigned char)hold; if (!hold && sig_seen[s]) moc_std_sigflag = 1;
    }
    return 0;
}
int moc_std_sigwait(lua_State *L, const sigset_t *set, double seconds) {
    double end = now() + seconds; sigset_t was; int got = 0;
    moc_std_sigmask(SIG_BLOCK, set, &was);
    for (;;) {
        for (int s = 1; s < NSIG && !got; s++) if (sig_seen[s] && sigismember(set, s) == 1) { sig_seen[s] = 0; got = s; }
        if (got || (seconds >= 0 && now() >= end)) break;
        moc_lua_poll(L); struct timespec t = {0, 5000000}; nanosleep(&t, NULL);
    }
    moc_std_sigmask(SIG_SETMASK, &was, NULL);
    if (!got) { errno = EAGAIN; return -1; }
    return got;
}
static int sig_busy = 0;
static void deliver(lua_State *L, int s) {                    /* the Lua handler, or the default action of the signal for the script */
    luaL_checkstack(L, 8, NULL); int top = lua_gettop(L); sig_table(L); lua_rawgeti(L, -1, s);
    if (lua_isfunction(L, -1)) {
        lua_pushinteger(L, s); int old = moc_lua_hook_allow(L, 1), r = lua_pcall(L, 1, 0, 0);
        if (r && !lua_isstring(L, -1)) { sig_busy = 0; lua_error(L); }         /* os.exit / restart inside the handler; a requested Stop is raised again by the engine's hook */
        moc_lua_hook_allow(L, old);
        if (r && !stopping()) fprintf(stderr, "error in signal handler %d: %s\n", s, lua_tostring(L, -1));
    } else if (lua_isnil(L, -1) && !sig_harmless(s)) { sig_busy = 0; moc_lua_hook_allow(L, 1); end_script(L); }
    lua_settop(L, top);
}
void moc_std_sigrun(lua_State *L);
void moc_std_sigrun(lua_State *L) {                           /* called by the engine at its checkpoints while moc_std_sigflag is set */
    if (sig_busy || leaving) return;
    moc_std_sigflag = 0; sig_busy = 1;
    for (int s = 1; s < NSIG; s++) if (sig_seen[s] && !sig_held[s]) { sig_seen[s] = 0; deliver(L, s); }
    sig_busy = 0;
}
static int l_raise(lua_State *L) {
    int s = (int)luaL_checkinteger(L, 1); if (s < 0 || s >= NSIG) return fail(L, EINVAL);
    if (s == SIGSTOP || s == SIGTSTP || s == SIGTTIN || s == SIGTTOU) return fail(L, ENOTSUP);       /* would freeze the whole app */
    if (moc_std_forked && s && !sig_held[s] && sig_told[s].sa_handler == SIG_DFL && s != SIGCHLD) { return result(L, raise(s)); }      /* a child can really end */
    if (s && sig_held[s]) sig_seen[s] = 1; else if (s) { if (s == SIGKILL) end_script(L); deliver(L, s); }
    lua_pushinteger(L, 0); return 1;
}
static int l_kill(lua_State *L) {                             /* kill(pid, signal): the script's own process is the app, so its own pid, 0 and its group mean the script; -1 is every process, as anywhere */
    pid_t p = check_pid(L, 1); int s = (int)luaL_optinteger(L, 2, SIGTERM);
    if (moc_std_forked) return result(L, kill(p, s));
    if (p == 0 || p == getpid() || p == -getpgrp()) { lua_settop(L, 0); lua_pushinteger(L, s); return l_raise(L); }
    return result(L, moc_root_kill(p, s));
}
static int l_alarm(lua_State *L) {
    lua_Integer n = luaL_checkinteger(L, 1); if (n < 0) n = 0;
    if (n && !moc_std_forked) { sig_table(L); lua_rawgeti(L, -1, SIGALRM); if (!lua_isstring(L, -1) && sig_set(SIGALRM, sig_note, 0)) return fail(L, errno); }
    lua_pushinteger(L, (lua_Integer)alarm((unsigned)n)); return 1;
}
static int l_fork(lua_State *L) {
    fflush(NULL); pid_t p = fork(); int e = errno;
    if (p < 0) { lua_pushnil(L); if (e == EPERM) lua_pushfstring(L, "%s (this system does not let an application copy itself; posix.spawn, sys.task and os.execute start programs)", strerror(e)); else lua_pushstring(L, strerror(e)); lua_pushinteger(L, e); return 3; }
    if (p == 0) { moc_std_forked = 1; nkids = 0; moc_std_sigflag = 0; for (int i = 1; i < NSIG; i++) { sig_seen[i] = 0; struct sigaction a; if (!sig_held[i] && sig_told[i].sa_handler == SIG_DFL && !sigaction(i, NULL, &a) && a.sa_handler != SIG_DFL && (sig_changed[i] || a.sa_handler != SIG_IGN)) signal(i, SIG_DFL); } } else track(p, FORKED, 0);
    lua_pushinteger(L, p); return 1;
}
static int l_forked(lua_State *L) { lua_pushboolean(L, moc_std_forked); return 1; }
static int l_leave_child(lua_State *L) { int c = (int)luaL_optinteger(L, 1, 0); if (!moc_std_forked) return luaL_error(L, "not a forked child"); fflush(NULL); _exit(c); }

/* ---------- identity, environment, locale, limits ---------- */
static int l_getuid(lua_State *L) { lua_pushinteger(L, getuid()); return 1; }
static int l_geteuid(lua_State *L) { lua_pushinteger(L, geteuid()); return 1; }
static int l_shell_uid(lua_State *L) { lua_pushinteger(L, !as_app && moc_root_ready() ? 0 : (lua_Integer)geteuid()); return 1; }     /* whose rights the built-in shell works with */
static int l_shell_ruid(lua_State *L) { lua_pushinteger(L, moc_root_ready() ? 0 : (lua_Integer)getuid()); return 1; }     /* the same as real uid: stays 0 inside run_with_mobile_sync, as in the original */
static int l_getgid(lua_State *L) { lua_pushinteger(L, getgid()); return 1; }
static int l_getegid(lua_State *L) { lua_pushinteger(L, getegid()); return 1; }
static int l_getpgid(lua_State *L) { lua_pushinteger(L, getpgid((pid_t)luaL_checkinteger(L, 1))); return 1; }      /* no such process: -1, as in the original */
/* 0 when it is done, as in the original (29 Dec 2026). `now` is what sys.get* answers, the rights of the helper: that number needs no change of the process. */
static int changed(lua_State *L, int r) { if (r == -1) return fail(L, errno); lua_pushinteger(L, 0); return 1; }
static lua_Integer shell_id(int real, lua_Integer own) { return moc_root_ready() && (real || !as_app) ? 0 : own; }
static int l_setuid(lua_State *L) { lua_Integer i = luaL_checkinteger(L, 1); return changed(L, i == shell_id(1, getuid()) ? 0 : setuid((uid_t)i)); }
static int l_seteuid(lua_State *L) { lua_Integer i = luaL_checkinteger(L, 1); return changed(L, i == shell_id(0, geteuid()) ? 0 : seteuid((uid_t)i)); }
static int l_setgid(lua_State *L) { lua_Integer i = luaL_checkinteger(L, 1); return changed(L, i == shell_id(0, getgid()) ? 0 : setgid((gid_t)i)); }
static int l_setegid(lua_State *L) { lua_Integer i = luaL_checkinteger(L, 1); return changed(L, i == shell_id(0, getegid()) ? 0 : setegid((gid_t)i)); }
static int l_setpgid(lua_State *L) { pid_t p = (pid_t)luaL_checkinteger(L, 1); return changed(L, setpgid(p, (pid_t)luaL_checkinteger(L, 2))); }
typedef struct Var { struct Var *next; char *old; char name[]; } Var;
static Var *vars;
int moc_std_setenv(const char *n, const char *v, int over) {
    Var *x = vars; while (x && strcmp(x->name, n)) x = x->next;
    if (!x && (x = malloc(sizeof *x + strlen(n) + 1))) { const char *o = getenv(n); strcpy(x->name, n); x->old = o ? strdup(o) : NULL; x->next = vars; vars = x; }
    return v ? setenv(n, v, over) : unsetenv(n);
}
static int l_setenv(lua_State *L) { const char *n = luaL_checkstring(L, 1); return result(L, moc_std_setenv(n, luaL_optstring(L, 2, NULL), lua_isnoneornil(L, 3) || lua_toboolean(L, 3))); }      /* setenv(name, value | nil [, overwrite]) */
static int l_environ(lua_State *L) { lua_newtable(L); for (int i = 0; environ && environ[i]; i++) { lua_pushstring(L, environ[i]); lua_rawseti(L, -2, i + 1); } return 1; }
static char *loc_saved;
char *moc_std_setlocale(int c, const char *l) { if (l && !loc_saved) { const char *o = setlocale(LC_ALL, NULL); loc_saved = strdup(o ? o : "C"); } return setlocale(c, l); }
static int l_setlocale(lua_State *L) {
    static const int cat[] = {LC_ALL, LC_COLLATE, LC_CTYPE, LC_MONETARY, LC_NUMERIC, LC_TIME}; static const char *const names[] = {"all", "collate", "ctype", "monetary", "numeric", "time", NULL};
    const char *l = luaL_optstring(L, 1, NULL); int op = luaL_checkoption(L, 2, "all", names);
    lua_pushstring(L, moc_std_setlocale(cat[op], l)); return 1;
}
static struct { int used, res; struct rlimit r; } lims[16];
void moc_std_keep_limit(int r) { for (int i = 0; i < 16; i++) { if (lims[i].used && lims[i].res == r) return; if (!lims[i].used) { if (!getrlimit(r, &lims[i].r)) { lims[i].used = 1; lims[i].res = r; } return; } } }
static int l_keep_limit(lua_State *L) { moc_std_keep_limit((int)luaL_checkinteger(L, 1)); return 0; }
static int mask_saved = -1;
void moc_std_keep_umask(void) { if (mask_saved < 0) { mode_t m = umask(022); umask(m); mask_saved = (int)m; } }
static int l_keep_umask(lua_State *L) { (void)L; moc_std_keep_umask(); return 0; }

/* ---------- files ---------- */
static int l_access(lua_State *L) { const char *p = luaL_checkstring(L, 1); lua_pushboolean(L, access(p, (int)luaL_checkinteger(L, 2)) == 0); return 1; }
static int l_mtime_ns(lua_State *L) {                         /* test -nt, -ot */
    struct stat s; if (stat(luaL_checkstring(L, 1), &s)) return 0;
#ifdef __APPLE__
    struct timespec t = s.st_mtimespec;
#else
    struct timespec t = s.st_mtim;
#endif
    lua_pushinteger(L, (lua_Integer)t.tv_sec * 1000000000 + t.tv_nsec); return 1;
}
static int l_deletable(lua_State *L) {                        /* NSFileManager's rule: the folder above is writable, whether or not the item exists */
    const char *p = luaL_checkstring(L, 1); char d[MOC_PATH_MAX]; MOC_P1(p); size_t n = strlen(p); while (n > 1 && p[n - 1] == '/') n--;
    if (n >= sizeof d || (n == 1 && *p == '/')) { lua_pushboolean(L, 0); return 1; }      /* an empty text counts like a name in the working folder, as in the original */
    memcpy(d, p, n); d[n] = 0; char *s = strrchr(d, '/'); struct stat up, me; char item[MOC_PATH_MAX]; strcpy(item, d);
    if (!s) strcpy(d, "."); else if (s == d) d[1] = 0; else *s = 0;
    int ok = access(d, W_OK) == 0 && stat(d, &up) == 0; if (ok && (up.st_mode & S_ISVTX) && geteuid() && up.st_uid != geteuid() && !moc_root_ready() && !(lstat(item, &me) == 0 && me.st_uid == geteuid())) ok = 0;
    lua_pushboolean(L, ok); return 1;
}
static int l_del_xattrs(lua_State *L) { int e = moc_fs_no_xattrs(luaL_checkstring(L, 1)); if (e) return fail(L, e); lua_pushboolean(L, 1); return 1; }
/* as_mobile(on) -> the setting before: from here on files and programs as the app, without root */
static void mobile(int on) {
    as_app = on; moc_root_as_app(on);
#ifdef __APPLE__
    if (getuid() == 0 && (geteuid() == 0) == (on != 0)) {    /* an engine that is root itself steps down for the time */
        if (on ? setegid(501) || seteuid(501) : seteuid(0) || setegid(0)) fprintf(stderr, "run_with_mobile_sync: %s\n", strerror(errno));
    }
#endif
}
static int l_as_mobile(lua_State *L) { int old = as_app; mobile(lua_toboolean(L, 1)); lua_pushboolean(L, old); return 1; }
/* root_state() -> {pid=, uid=, errno=, step=, reason=, starts=, calls=}: the process that does what the app is refused. Starts it when it does not run. */
static int l_root_state(lua_State *L) {
    MocRootState s; memset(&s, 0, sizeof s); s.uid = -1; char who[200] = ""; MocRootRequest q = {.op = MR_ID, .out = who, .room = sizeof who - 1};
    int up = moc_root_do && !moc_root_do(&q) && q.r != -1;
    if (moc_root_state) { moc_root_state(&s); if (!up && s.uid == 0 && s.pid) { up = 1; q.r = 0; strcpy(who, "this process"); } } else { s.error = ENOTSUP; strcpy(s.step, "build"); strcpy(s.why, "this build has no root helper"); }
    lua_newtable(L);
    lua_pushinteger(L, up ? s.pid : 0); lua_setfield(L, -2, "pid"); if (up) { lua_pushinteger(L, (lua_Integer)q.r); lua_setfield(L, -2, "uid"); lua_pushstring(L, who); lua_setfield(L, -2, "who"); }
    lua_pushinteger(L, s.error); lua_setfield(L, -2, "errno"); lua_pushstring(L, s.step); lua_setfield(L, -2, "step"); lua_pushstring(L, s.why); lua_setfield(L, -2, "reason");
    lua_pushinteger(L, s.starts); lua_setfield(L, -2, "starts"); lua_pushinteger(L, s.calls); lua_setfield(L, -2, "calls"); return 1;
}
static int l_tmpname(lua_State *L) {
    const char *t = getenv("TMPDIR"); char b[MOC_PATH_MAX] = "/tmp/lua_XXXXXX"; int fd = mkstemp(b);
    if (fd < 0 && t) { snprintf(b, sizeof b, "%s/lua_XXXXXX", t); fd = mkstemp(b); }
    if (fd < 0) return luaL_error(L, "unable to generate a unique filename");
    close(fd); lua_pushstring(L, b); return 1;
}

/* ---------- time, program, libraries, spin locks ---------- */
static uint64_t ticks(void) {
#ifdef __APPLE__
    return mach_absolute_time();
#else
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (uint64_t)t.tv_sec * 1000000000u + (uint64_t)t.tv_nsec;
#endif
}
static double nanos(void) {
#ifdef __APPLE__
    static mach_timebase_info_data_t b; if (!b.denom) mach_timebase_info(&b); return (double)mach_absolute_time() * (double)b.numer / (double)b.denom;
#else
    return (double)ticks();
#endif
}
static int l_mach_time(lua_State *L) { lua_pushinteger(L, (lua_Integer)ticks()); return 1; }
static int l_mach_ms(lua_State *L) { lua_pushnumber(L, nanos() / 1e6); return 1; }
static int l_mach_nano(lua_State *L) { lua_pushinteger(L, (lua_Integer)nanos()); return 1; }
static int l_time_of_day(lua_State *L) { struct timeval t; gettimeofday(&t, NULL); lua_createtable(L, 2, 2); lua_pushinteger(L, t.tv_sec); lua_rawseti(L, -2, 1); lua_pushinteger(L, t.tv_usec); lua_rawseti(L, -2, 2); lua_pushinteger(L, t.tv_sec); lua_setfield(L, -2, "sec"); lua_pushinteger(L, t.tv_usec); lua_setfield(L, -2, "usec"); return 1; }
static int l_userdata(lua_State *L) { luaL_checktype(L, 1, LUA_TTABLE); lua_newuserdatauv(L, 0, 0); lua_pushvalue(L, 1); lua_setmetatable(L, -2); return 1; }      /* userdata(metatable): an object without fields of its own */
static int l_exe_path(lua_State *L) {
    char b[MOC_PATH_MAX];
#ifdef __APPLE__
    uint32_t n = sizeof b; if (_NSGetExecutablePath(b, &n)) return 0;
#else
    ssize_t n = readlink("/proc/self/exe", b, sizeof b - 1); if (n < 0) return 0; b[n] = 0;
#endif
    lua_pushstring(L, b); return 1;
}
static int l_dlopen(lua_State *L) { const char *p = luaL_checkstring(L, 1); int m = (int)luaL_optinteger(L, 2, RTLD_LAZY); char b[MOC_PATH_MAX]; if (strchr(p, '/')) p = moc_fs_readable(p, b); void *h = dlopen(p, m); if (!h) { const char *e = dlerror(); lua_pushnil(L); lua_pushstring(L, e ? e : "dlopen failed"); return 2; } lua_pushlightuserdata(L, h); return 1; }
static int mapped(const void *p) { int f[2], e = 0; if (pipe(f)) return 0; if (write(f[1], p, 4) != 4) e = errno; close(f[0]); close(f[1]); return !e; }      /* the kernel answers EFAULT where we would crash */
/* An address, as in the original, or a pointer. A number that is no address of ours is an argument error here; there the process ends. */
static _Atomic int32_t *spin(lua_State *L) {
    int t = lua_type(L, 1); if (t != LUA_TLIGHTUSERDATA && t != LUA_TUSERDATA) { lua_Integer n = luaL_checkinteger(L, 1); void *p = (void *)(uintptr_t)n; luaL_argcheck(L, n > 65535 && n % 4 == 0 && mapped(p), 1, "not the address of a 32-bit lock"); return p; }
    void *p = lua_touserdata(L, 1); luaL_argcheck(L, p && (uintptr_t)p % 4 == 0 && (t == LUA_TLIGHTUSERDATA || lua_rawlen(L, 1) >= 4), 1, "not the address of a 32-bit lock"); return p;
}
static int spin_take(_Atomic int32_t *p) { int32_t z = 0; return atomic_compare_exchange_strong(p, &z, 1); }
static int l_spin_lock(lua_State *L) { _Atomic int32_t *p = spin(L); for (int i = 0; !spin_take(p); i++) if (i > 200) { struct timespec t = {0, 1000000}; nanosleep(&t, NULL); moc_lua_poll(L); } return 0; }
static int l_spin_trylock(lua_State *L) { lua_pushboolean(L, spin_take(spin(L))); return 1; }
static int l_spin_unlock(lua_State *L) { atomic_store(spin(L), 0); return 0; }

void moc_std_leave(lua_State *L) {
    int stop = stopping();
    (void)L;
    if (moc_std_forked) { fflush(NULL); _exit(0); }           /* a child of posix.fork that ran to the end of the script: never return into the app */
    leaving = 1; reap(); if (as_app) mobile(0);
    for (int i = 0; i < nkids; i++) if (kids[i].kind == OWNED || (stop && kids[i].kind == FORKED)) moc_root_kill(kids[i].group ? -kids[i].pid : kids[i].pid, SIGKILL);
    for (int i = 0; i < 40 && nkids; i++) { reap(); int left = 0; for (int k = 0; k < nkids; k++) left += kids[k].kind == OWNED || (stop && kids[k].kind == FORKED); if (!left) break; struct timespec t = {0, 2000000}; nanosleep(&t, NULL); }
    if (sig_changed[SIGALRM]) alarm(0);
    for (int s = 1; s < NSIG; s++) { if (sig_changed[s]) sigaction(s, &sig_saved[s], NULL); sig_changed[s] = 0; sig_seen[s] = 0; sig_held[s] = 0; }
    memset(sig_told, 0, sizeof sig_told);
    moc_std_sigflag = 0;
    while (vars) { Var *v = vars; vars = v->next; if (v->old) setenv(v->name, v->old, 1); else unsetenv(v->name); free(v->old); free(v); }
    if (loc_saved) { setlocale(LC_ALL, loc_saved); free(loc_saved); loc_saved = NULL; }
    for (int i = 0; i < 16; i++) if (lims[i].used) { setrlimit(lims[i].res, &lims[i].r); lims[i].used = 0; }
    if (mask_saved >= 0) { umask((mode_t)mask_saved); mask_saved = -1; }
}
void moc_std_proc(lua_State *L) {
    static const luaL_Reg fns[] = {{"which", l_which}, {"find_shell", l_find_shell}, {"spawn", l_spawn}, {"args", l_args}, {"wait", l_wait}, {"kill_group", l_kill_group}, {"kill_children", l_kill_children}, {"pipe", l_pipe}, {"open", l_open}, {"close", l_close},
        {"nonblock", l_nonblock}, {"read", l_read}, {"write", l_write}, {"capture", l_capture}, {"popen_file", l_popen_file}, {"popen_temp", l_popen_temp}, {"duo", l_duo}, {"socketpair", l_socketpair}, {"userdata", l_userdata}, {"isdpopen", f_isdpopen}, {"dclose", f_dclose}, {"file_wclose", f_wclose}, {"file_getpid", f_getpid}, {"file_getfd", f_getfd}, {"file_setnonblock", f_setnonblock}, {"set_exit", l_set_exit}, {"signal", l_signal}, {"raise", l_raise}, {"kill", l_kill}, {"alarm", l_alarm},
        {"fork", l_fork}, {"forked", l_forked}, {"leave_child", l_leave_child}, {"getuid", l_getuid}, {"geteuid", l_geteuid}, {"shell_uid", l_shell_uid}, {"shell_ruid", l_shell_ruid}, {"getgid", l_getgid}, {"getegid", l_getegid}, {"getpgid", l_getpgid}, {"setuid", l_setuid}, {"seteuid", l_seteuid}, {"setgid", l_setgid},
        {"setegid", l_setegid}, {"setpgid", l_setpgid}, {"setenv", l_setenv}, {"environ", l_environ}, {"setlocale", l_setlocale}, {"keep_limit", l_keep_limit}, {"keep_umask", l_keep_umask}, {"access", l_access}, {"deletable", l_deletable}, {"mtime_ns", l_mtime_ns}, {"del_xattrs", l_del_xattrs},
        {"tmpname", l_tmpname}, {"mach_time", l_mach_time}, {"mach_ms", l_mach_ms}, {"mach_nano", l_mach_nano}, {"time_of_day", l_time_of_day}, {"exe_path", l_exe_path}, {"dlopen", l_dlopen}, {"spin_lock", l_spin_lock}, {"spin_trylock", l_spin_trylock},
        {"spin_unlock", l_spin_unlock}, {"as_mobile", l_as_mobile}, {"root_state", l_root_state}, {NULL, NULL}};
    leaving = 0; sig_busy = 0; luaL_setfuncs(L, fns, 0); lua_pushinteger(L, SIGSTOP); lua_setfield(L, -2, "SIGSTOP"); lua_pushinteger(L, SIGCONT); lua_setfield(L, -2, "SIGCONT");
    static const luaL_Reg more[] = {{"getfd", f_getfd}, {"getpid", f_getpid}, {"setnonblock", f_setnonblock}, {"wclose", f_wclose}, {NULL, NULL}};
    luaL_getmetatable(L, LUA_FILEHANDLE); lua_getfield(L, -1, "__index"); luaL_setfuncs(L, more, 0); lua_pop(L, 2); moc_file_before_read = duo_run;
}
