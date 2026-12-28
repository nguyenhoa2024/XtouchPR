/* Natives of net_ev.lua: waiting on descriptors, signals, one child process, file attributes. See compat.h. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "compat.h"
#include "mocpath.h"
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
extern int moc_host_should_stop(void);
#define SIGNALS 32
static volatile sig_atomic_t came[SIGNALS];
static struct sigaction before[SIGNALS]; static unsigned char caught[SIGNALS];
static int wake[2] = {-1, -1};                                        /* a signal ends the poll at once */
static void on_signal(int s) { int e = errno; if (s > 0 && s < SIGNALS) came[s] = 1; if (wake[1] >= 0) { ssize_t r = write(wake[1], "", 1); (void)r; } errno = e; }
static double clock_of(clockid_t id) { struct timespec t; clock_gettime(id, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
/* ev_time() -> seconds since 1970, monotonic seconds */
static int l_time(lua_State *L) { lua_pushnumber(L, clock_of(CLOCK_REALTIME)); lua_pushnumber(L, clock_of(CLOCK_MONOTONIC)); return 2; }
/* ev_poll({fd, events, fd, events, …}, seconds; negative = until something happens) -> {revents, …}. Ends early on Stop. events: 1 read, 2 write; revents also 4 = bad descriptor */
static int l_poll(lua_State *L) {
    luaL_checktype(L, 1, LUA_TTABLE); size_t n = lua_rawlen(L, 1) / 2; double limit = luaL_checknumber(L, 2), from = clock_of(CLOCK_MONOTONIC); luaL_argcheck(L, n <= 4096, 1, "too many descriptors"); if (limit != limit) limit = 0;
    struct pollfd *p = lua_newuserdatauv(L, (n + 1) * sizeof *p, 0);
    for (size_t i = 0; i < n; i++) {
        lua_rawgeti(L, 1, (lua_Integer)(2 * i + 1)); lua_rawgeti(L, 1, (lua_Integer)(2 * i + 2)); lua_Integer e = lua_tointeger(L, -1);
        p[i].fd = (int)lua_tointeger(L, -2); p[i].events = (short)((e & 1 ? POLLIN : 0) | (e & 2 ? POLLOUT : 0)); p[i].revents = 0; lua_pop(L, 2);
    }
    p[n].fd = wake[0]; p[n].events = POLLIN; p[n].revents = 0;
    for (;;) {
        double left = limit < 0 ? 0.1 : limit - (clock_of(CLOCK_MONOTONIC) - from); int ms = left <= 0 ? 0 : left >= 0.1 ? 100 : (int)(left * 1000 + 0.999);
        int r = poll(p, (nfds_t)n + 1, ms); if (r > 0 || (r < 0 && errno != EINTR) || moc_host_should_stop() || (limit >= 0 && clock_of(CLOCK_MONOTONIC) - from >= limit)) break;
    }
    if (moc_host_should_stop()) return luaL_error(L, "Đã dừng");             /* at once: the loop around this would spin until the next check of the engine */
    if (p[n].revents & POLLIN) { char b[64]; while (read(wake[0], b, sizeof b) > 0) {} }
    lua_createtable(L, (int)n, 0);
    for (size_t i = 0; i < n; i++) { int v = p[i].revents; lua_pushinteger(L, (v & (POLLIN | POLLHUP | POLLERR) && p[i].events & POLLIN ? 1 : 0) | (v & (POLLOUT | POLLHUP | POLLERR) && p[i].events & POLLOUT ? 2 : 0) | (v & POLLNVAL ? 4 : 0)); lua_rawseti(L, -2, (lua_Integer)i + 1); }
    return 1;
}
static void restore(int s) { if (caught[s]) { sigaction(s, &before[s], NULL); caught[s] = 0; came[s] = 0; } }
/* ev_signal(number, on) -> true | nil, reason. Signals that report a crash of the app stay with the system. */
static int l_signal(lua_State *L) {
    lua_Integer s = luaL_checkinteger(L, 1); int on = lua_toboolean(L, 2);
    if (s < 1 || s >= SIGNALS || s == SIGKILL || s == SIGSTOP || s == SIGSEGV || s == SIGBUS || s == SIGABRT || s == SIGILL || s == SIGFPE || s == SIGTRAP || s == SIGSYS) { lua_pushnil(L); lua_pushfstring(L, "signal %d cannot be watched", (int)s); return 2; }
    if (!on) restore((int)s);
    else if (!caught[s]) {
        if (wake[0] < 0) { if (pipe(wake)) { wake[0] = wake[1] = -1; lua_pushnil(L); lua_pushliteral(L, "no pipe"); return 2; } for (int i = 0; i < 2; i++) { fcntl(wake[i], F_SETFL, O_NONBLOCK); fcntl(wake[i], F_SETFD, FD_CLOEXEC); } }
        struct sigaction a = {0}; a.sa_handler = on_signal; sigemptyset(&a.sa_mask); a.sa_flags = SA_RESTART; if (sigaction((int)s, &a, &before[s])) { lua_pushnil(L); lua_pushliteral(L, "sigaction"); return 2; } caught[s] = 1;
    }
    lua_pushboolean(L, 1); return 1;
}
static int l_signals(lua_State *L) { lua_newtable(L); int n = 0; for (int s = 1; s < SIGNALS; s++) if (came[s]) { came[s] = 0; lua_pushinteger(L, s); lua_rawseti(L, -2, ++n); } return 1; }      /* and forgets them */
/* ev_child(pid) -> nil (still running) | status, "exited" | "signaled" | "stopped", number. Never waits for other processes: they belong to the engine. */
static int l_child(lua_State *L) {
    lua_Integer pid = luaL_checkinteger(L, 1); luaL_argcheck(L, pid > 0 && pid <= INT_MAX, 1, "one process id expected"); int st = 0; pid_t r = waitpid((pid_t)pid, &st, WNOHANG | WUNTRACED); if (r <= 0) return 0;
    lua_pushinteger(L, st); if (WIFEXITED(st)) { lua_pushliteral(L, "exited"); lua_pushinteger(L, WEXITSTATUS(st)); } else if (WIFSTOPPED(st)) { lua_pushliteral(L, "stopped"); lua_pushinteger(L, WSTOPSIG(st)); } else { lua_pushliteral(L, "signaled"); lua_pushinteger(L, WTERMSIG(st)); } return 3;
}
static int l_stat(lua_State *L) {                                      /* a missing file: nlink 0, as libev */
    char b[MOC_PATH_MAX]; struct stat s; int ok = !lstat(moc_path_map(luaL_checkstring(L, 1), b), &s); if (ok && S_ISLNK(s.st_mode)) ok = !stat(moc_path_map(lua_tostring(L, 1), b), &s); lua_createtable(L, 0, 11);
#define F(n) (lua_pushinteger(L, ok ? (lua_Integer)s.st_##n : 0), lua_setfield(L, -2, #n))
    F(dev); F(ino); F(mode); F(nlink); F(uid); F(gid); F(rdev); F(size); F(atime); F(mtime); F(ctime); return 1;
}
/* ev_object(metatable) -> userdata; ev_object() -> the mark every watcher's metatable carries */
static int l_object(lua_State *L) { static char mark; if (!lua_istable(L, 1)) { lua_pushlightuserdata(L, &mark); return 1; } lua_newuserdatauv(L, 0, 0); lua_pushvalue(L, 1); lua_setmetatable(L, -2); return 1; }
void moc_compat_net_ev(lua_State *L) { static const luaL_Reg f[] = {{"ev_time", l_time}, {"ev_poll", l_poll}, {"ev_signal", l_signal}, {"ev_signals", l_signals}, {"ev_child", l_child}, {"ev_stat", l_stat}, {"ev_object", l_object}, {NULL, NULL}}; luaL_setfuncs(L, f, 0); }
extern void moc_host_net_end(void) __attribute__((weak));                 /* iOS/HttpSessions.swift */
#include "HostPool.h"
extern int moc_std_forked;                                               /* a forked child must not call the host */
void moc_compat_net_leave(void) { if (moc_host_net_end && !moc_std_forked) moc_host_net_end(); for (int s = 1; s < SIGNALS; s++) restore(s); for (int i = 0; i < 2; i++) if (wake[i] >= 0) { int fd = wake[i]; wake[i] = -1; close(fd); } }
