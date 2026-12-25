/* System calls for the C libraries whose scripts hold descriptors: luaposix (std_posix.c) and lunix (Lua/extlibs/lunix.c). Blocking ones wait in slices of 100 ms so that Stop works, and what
   the script opens is remembered and closed after its end. Include it after mocpath.h; the including file then puts macros of the system's names in front of the library's source. */
#ifndef MOC_STD_CALLS_H
#define MOC_STD_CALLS_H
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <math.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include "compat/std.h"
#ifndef PIPE_BUF
#define PIPE_BUF 512
#endif
/* std_proc.c. Signals of the script, not of the app: same arguments and results as sigaction, sigprocmask and sigtimedwait (seconds < 0: no end). */
int moc_std_sigaction(lua_State *L, int s, const struct sigaction *a, struct sigaction *old);
int moc_std_sigmask(int how, const sigset_t *set, sigset_t *old);
int moc_std_sigwait(lua_State *L, const sigset_t *set, double seconds);
static inline double px_now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static inline void px_wait(lua_State *L, double seconds) {
    double end = px_now() + seconds, left;
    moc_lua_poll(L);
    while ((left = end - px_now()) > 0) {
        double s = left > 0.05 ? 0.05 : left;
        struct timespec t = {(time_t)s, (long)((s - (double)(time_t)s) * 1e9)};
        nanosleep(&t, NULL);
        moc_lua_poll(L);
    }
}
static inline unsigned px_sleep(lua_State *L, unsigned n) { px_wait(L, (double)n); return 0; }
static inline int px_nanosleep(lua_State *L, const struct timespec *want, struct timespec *rem) {
    if (want->tv_sec < 0 || want->tv_nsec < 0 || want->tv_nsec > 999999999) { errno = EINVAL; return -1; }
    px_wait(L, (double)want->tv_sec + (double)want->tv_nsec / 1e9);
    if (rem) memset(rem, 0, sizeof *rem);
    return 0;
}
static inline int px_poll(lua_State *L, struct pollfd *p, nfds_t n, int ms) {
    double end = px_now() + ms / 1e3;
    for (;;) {
        double left = ms < 0 ? 0.1 : end - px_now();
        int r = poll(p, n, left <= 0 ? 0 : left > 0.1 ? 100 : (int)ceil(left * 1e3));
        if (r != 0 || (ms >= 0 && end - px_now() <= 0)) return r;
        moc_lua_poll(L);
    }
}
static inline ssize_t px_read(lua_State *L, int fd, void *b, size_t n) { moc_std_wait_fd(L, fd, POLLIN); return read(fd, b, n); }
static inline ssize_t px_recv(lua_State *L, int fd, void *b, size_t n, int f) { moc_std_wait_fd(L, fd, POLLIN); return recv(fd, b, n, f); }
static inline ssize_t px_recvfrom(lua_State *L, int fd, void *b, size_t n, int f, struct sockaddr *a, socklen_t *l) { moc_std_wait_fd(L, fd, POLLIN); return recvfrom(fd, b, n, f, a, l); }
#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0                                       /* Darwin: SO_NOSIGPIPE is set when the socket is made */
#endif
/* A blocking call returns when all of its data is on the way. What may be more than the system takes at once goes in pieces, because the system would wait for the reader without an end. */
static inline ssize_t px_send(lua_State *L, int fd, const void *b, size_t n, int f) {
    int fl = fcntl(fd, F_GETFL); size_t i = 0;
    if (n <= 2048 || fl < 0 || (fl & O_NONBLOCK) || (f & MSG_DONTWAIT)) { if (!(f & MSG_DONTWAIT)) moc_std_wait_fd(L, fd, POLLOUT); return send(fd, b, n, f | MSG_NOSIGNAL); }
    while (i < n) {
        moc_std_wait_fd(L, fd, POLLOUT);
        fcntl(fd, F_SETFL, fl | O_NONBLOCK); ssize_t r = send(fd, (const char *)b + i, n - i, f | MSG_NOSIGNAL); int e = errno; fcntl(fd, F_SETFL, fl); errno = e;      /* Darwin does not promise MSG_DONTWAIT for send */
        if (r >= 0) i += (size_t)r; else if (e == EAGAIN || e == EWOULDBLOCK || e == EINTR) moc_lua_poll(L); else return i ? (ssize_t)i : -1;
    }
    return (ssize_t)i;
}
static inline ssize_t px_write(lua_State *L, int fd, const void *b, size_t n) {
    struct stat s; int fl; size_t i = 0;
    if (n <= PIPE_BUF || fstat(fd, &s) || !(S_ISFIFO(s.st_mode) || S_ISSOCK(s.st_mode)) || (fl = fcntl(fd, F_GETFL)) < 0 || (fl & O_NONBLOCK)) { moc_std_wait_fd(L, fd, POLLOUT); return moc_std_put(fd, b, n); }
    if (S_ISSOCK(s.st_mode)) return px_send(L, fd, b, n, 0);
    while (i < n) { moc_std_wait_fd(L, fd, POLLOUT); ssize_t r = moc_std_put(fd, (const char *)b + i, n - i < PIPE_BUF ? n - i : PIPE_BUF); if (r < 0) return i ? (ssize_t)i : -1; i += (size_t)r; }
    return (ssize_t)i;
}
static inline ssize_t px_sendto(lua_State *L, int fd, const void *b, size_t n, int f, const struct sockaddr *a, socklen_t l) { moc_std_wait_fd(L, fd, POLLOUT); return sendto(fd, b, n, f | MSG_NOSIGNAL, a, l); }
/* open() of a pipe file waits in the system until the other side comes. It does so in a thread of its own; on Stop the other side is opened here, which lets that thread go. */
typedef struct { atomic_int state; int f, fd, e; mode_t m; char p[MOC_PATH_MAX]; } PxFifo;      /* state: 0 waiting, 1 done, 2 given up */
static inline void *px_fifo_run(void *x) {
    PxFifo *j = x; j->fd = (open)(j->p, j->f, j->m); j->e = errno;
    if (atomic_exchange(&j->state, 1) == 2) { if (j->fd >= 0) (close)(j->fd); free(j); }
    return NULL;
}
static inline int px_fifo(const char *p, int f, mode_t m) {
    PxFifo *j = calloc(1, sizeof *j); pthread_t t; if (!j) return -1;
    snprintf(j->p, sizeof j->p, "%s", p); j->f = f; j->m = m;
    if (pthread_create(&t, NULL, px_fifo_run, j)) { free(j); errno = EAGAIN; return -1; }
    pthread_detach(t);
    int other = -1, left = 50;
    while (!atomic_load(&j->state) && left) {
        struct timespec w = {0, 2000000}; nanosleep(&w, NULL);
        if (moc_host_should_stop && moc_host_should_stop()) { left--; if (other < 0) other = (open)(p, ((f & O_ACCMODE) == O_RDONLY ? O_WRONLY : O_RDONLY) | O_NONBLOCK | O_CLOEXEC); }
    }
    int r = -1, e = EINTR;
    if (atomic_exchange(&j->state, 2) == 1) { r = j->fd; e = j->e; free(j); }
    if (other >= 0) { (close)(other); if (r >= 0) (close)(r); r = -1; e = EINTR; }
    errno = e; return r;
}
static inline int px_open(const char *p, int f, mode_t m) {
    struct stat s; char b[MOC_PATH_MAX]; const char *q;
    if (!strncmp(p, "/dev/fd/", 8)) return moc_std_fd_mine((open)(p, f, m));                      /* the root helper would open one of its own */
    if (!(f & O_NONBLOCK) && (f & O_ACCMODE) != O_RDWR && !moc_std_forked && !(stat)(q = moc_path_map(p, b), &s) && S_ISFIFO(s.st_mode)) return moc_std_fd_mine(px_fifo(q, f, m));
    return moc_std_fd_mine(open(p, f, m));
}
/* After a call that knows no L: raises when Stop was the reason that it came back. */
static inline int px_polled(lua_State *L, int r) { int e = errno; if (!moc_std_forked && moc_host_should_stop && moc_host_should_stop()) moc_lua_poll(L); errno = e; return r; }
static inline int px_open2(const char *p, int f) { return px_open(p, f, 0666); }
static inline int px_close(int fd) { moc_std_fd_change(fd); moc_std_fd_lose(fd); return close(fd); }
static inline int px_dup2(int a, int b) { if (a != b) moc_std_fd_change(b); int r = dup2(a, b); return r >= 0 && a != b ? moc_std_fd_mine(r) : r; }
static inline int px_pipe(int p[2]) { int r = pipe(p); if (!r) { moc_std_fd_mine(p[0]); moc_std_fd_mine(p[1]); } return r; }
static inline int px_socketpair(int d, int t, int o, int p[2]) { int r = socketpair(d, t, o, p); if (!r) { moc_std_fd_mine(p[0]); moc_std_fd_mine(p[1]); } return r; }
static inline FILE *px_fdopen(int fd, const char *mode) { FILE *f = fdopen(fd, mode); if (f) moc_std_fd_lose(fd); return f; }       /* belongs to the file handle now */
static inline int px_mkstemp(char *t) { return moc_std_fd_mine(mkstemp(t)); }
static inline int px_quiet(int fd) {
#ifdef SO_NOSIGPIPE
    int on = 1; if (fd >= 0) setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on);
#endif
    return moc_std_fd_mine(fd);
}
static inline int px_accept(lua_State *L, int fd, struct sockaddr *a, socklen_t *l) { moc_std_wait_fd(L, fd, POLLIN); return px_quiet(accept(fd, a, l)); }
static inline int px_connect(lua_State *L, int fd, const struct sockaddr *a, socklen_t l) {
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
#endif
