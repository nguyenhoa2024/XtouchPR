/* The root helper: this binary again, started with --root-helper as uid 0 through the persona attributes of posix_spawn. One per application process, joined to it by a socket pair that is
   handed over at the start: nothing listens, nothing has a name. It answers one request at a time and ends when the line closes or its parent is gone. Neither side polls while nothing is asked.
   No Apple framework: the whole file runs in tests/roothelper.c. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "RootHelper.h"
#include "mocroot.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#include <mach-o/dyld.h>
#include <sys/event.h>
#include <sys/ucred.h>
#endif
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/time.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include <utime.h>

extern char **environ;
extern void moc_host_log(const char *) __attribute__((weak));
#ifndef POSIX_SPAWN_CLOEXEC_DEFAULT
#define POSIX_SPAWN_CLOEXEC_DEFAULT 0
#endif
#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0                                                          /* Darwin: SO_NOSIGPIPE on the socket */
#endif
#ifndef MOC_ROOT_HELLO
#define MOC_ROOT_HELLO 8                                                        /* seconds; the tests take less */
#endif

/* ---------- frames ---------- */
enum { MAGIC = 0x4d525431, PATHS = 2 * 4096 + 64, ROOM = 64 * 1024, TEXT_MAX = 64 << 20 };
enum { BEGUN = 1, PART, DONE };
typedef struct { uint32_t magic, size, op, serial, np, nq; int64_t a, b, c, d; } Ask;           /* then p, 0, q, 0: np and nq count the zero byte, 0 = not given. size: of what follows */
typedef struct { uint32_t magic, size, serial, kind; int64_t r; int32_t e, fd; } Answer;         /* then `size` bytes; fd 1: a descriptor came along */

static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static void nap(int ms){ struct timespec t = {ms / 1000, (long)(ms % 1000) * 1000000}; nanosleep(&t, NULL); }
/* Both parts as one message; `fd` >= 0 goes along with the first byte. 0 = sent. */
static int put(int line, const void *head, size_t hn, const void *body, size_t bn, int fd){
    struct iovec v[2] = {{(void *)(uintptr_t)head, hn}, {(void *)(uintptr_t)body, bn}};
    union { struct cmsghdr align; char b[CMSG_SPACE(sizeof(int))]; } room;
    struct msghdr m; memset(&m, 0, sizeof m); m.msg_iov = v; m.msg_iovlen = bn ? 2 : 1;
    if(fd >= 0){
        memset(&room, 0, sizeof room); m.msg_control = room.b; m.msg_controllen = sizeof room.b;
        struct cmsghdr *c = CMSG_FIRSTHDR(&m); c->cmsg_level = SOL_SOCKET; c->cmsg_type = SCM_RIGHTS; c->cmsg_len = CMSG_LEN(sizeof(int)); memcpy(CMSG_DATA(c), &fd, sizeof fd);
    }
    for(;;){
        ssize_t k = sendmsg(line, &m, MSG_NOSIGNAL);
        if(k < 0 && errno == EINTR) continue;
        if(k <= 0) return 1;                                                    /* also when the other side has not read for some seconds */
        m.msg_control = NULL; m.msg_controllen = 0;
        size_t n = (size_t)k;
        while(m.msg_iovlen && n >= m.msg_iov->iov_len){ n -= m.msg_iov->iov_len; m.msg_iov++; m.msg_iovlen--; }
        if(!m.msg_iovlen) return 0;
        m.msg_iov->iov_base = (char *)m.msg_iov->iov_base + n; m.msg_iov->iov_len -= n;
    }
}
static void prepare(int fd, int wait_ms){                                       /* how long a read may take before it returns, 0 = for ever */
    int on = 1, room = 128 * 1024; struct timeval limit = {5, 0}, wait = {wait_ms / 1000, wait_ms % 1000 * 1000};
    (void)fcntl(fd, F_SETFD, FD_CLOEXEC);
#ifdef SO_NOSIGPIPE
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on);
#endif
    (void)on;
    setsockopt(fd, SOL_SOCKET, SO_SNDBUF, &room, sizeof room); setsockopt(fd, SOL_SOCKET, SO_RCVBUF, &room, sizeof room);
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &limit, sizeof limit); setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &wait, sizeof wait);
}

/* ================================ application side ================================ */
static struct {
    pthread_mutex_t mu; pthread_cond_t change;                                  /* everything below */
    int busy;                                                                   /* one thread at a time starts the helper or talks to it: it has the line, and with it serial and buf */
    int line, up, going; pid_t pid, owner; uint32_t serial;
    char *buf; size_t have;
    int uid, error; char step[24], why[300]; int starts; long calls;
    double failed, born; int hopeless, quick, told;                             /* when the last start failed; no try before the next script; helpers in a row that died at once; the log has the reason */
} g = {.mu = PTHREAD_MUTEX_INITIALIZER, .change = PTHREAD_COND_INITIALIZER, .line = -1, .uid = -1};

static int enter(int (*stop)(void)){                                            /* 0 = this thread has the line */
    pthread_mutex_lock(&g.mu);
    while(g.busy){
        struct timeval t; gettimeofday(&t, NULL); long us = t.tv_usec + 100000; struct timespec until = {t.tv_sec + us / 1000000, us % 1000000 * 1000};
        pthread_cond_timedwait(&g.change, &g.mu, &until);
        if(g.busy && stop){ pthread_mutex_unlock(&g.mu); if(stop()) return 1; pthread_mutex_lock(&g.mu); }
    }
    g.busy = 1; pthread_mutex_unlock(&g.mu);
    return 0;
}
static void leave(void){ pthread_mutex_lock(&g.mu); g.busy = 0; pthread_cond_signal(&g.change); pthread_mutex_unlock(&g.mu); }
static void hang_up(void){                                                      /* the helper ends when its line does; its watcher collects it */
    pthread_mutex_lock(&g.mu); if(g.line >= 0) close(g.line);
    g.line = -1; g.up = 0; g.pid = 0; g.have = 0; pthread_mutex_unlock(&g.mu);
}
static void failed(const char *step, int e, const char *text){
    pthread_mutex_lock(&g.mu); g.error = e; g.failed = now(); snprintf(g.step, sizeof g.step, "%s", step);
    snprintf(g.why, sizeof g.why, "%s%s%s", text ? text : "", text && *text && e ? ": " : "", e ? strerror(e) : ""); pthread_mutex_unlock(&g.mu);
}
static int own_path(char *out, uint32_t cap){
#if defined(__APPLE__)
    return _NSGetExecutablePath(out, &cap);
#else
    ssize_t n = readlink("/proc/self/exe", out, cap - 1); if(n <= 0) return 1;
    out[n] = 0; return 0;
#endif
}
static int background(void *(*work)(void *), void *argument){                   /* 0 = it runs */
    pthread_t t; int e = pthread_create(&t, NULL, work, argument); if(!e) pthread_detach(t);
    return e;
}
static int cancel(void){ Ask c; memset(&c, 0, sizeof c); c.magic = MAGIC; c.op = MR_CANCEL; c.serial = g.serial; return put(g.line, &c, sizeof c, NULL, 0, -1); }

/* One request. 0 = done: answered, or given up after Stop. 1 = the line broke or the time is up; *begun: after the work had started. */
static int exchange(MocRootRequest *q, double limit, int *begun){
    char b[sizeof(Ask) + PATHS]; size_t np = q->p ? strlen(q->p) + 1 : 0, nq = q->q ? strlen(q->q) + 1 : 0; int whole = q->op >= MR_TREE_REMOVE, big = np + nq > PATHS, fd = -1;
    q->r = -1; q->e = EIO; q->fd = -1; q->n = 0;
    if(big && (q->op != MR_CALL || np > PATHS || np + nq > TEXT_MAX)){ q->e = ENAMETOOLONG; return 0; }
    Ask k = {MAGIC, (uint32_t)(np + nq), (uint32_t)q->op, ++g.serial, (uint32_t)np, (uint32_t)nq, q->a, q->b, q->c, q->d};
    memcpy(b, &k, sizeof k); if(np) memcpy(b + sizeof k, q->p, np);
    if(nq && !big) memcpy(b + sizeof k + np, q->q, nq);
    if(put(g.line, b, sizeof k + np + (big ? 0 : nq), big ? q->q : NULL, big ? nq : 0, -1)) return 1;
    double begin = now(), looked = begin, cancelled = 0; int refused = 0, over = 0;
    while(!over){
        Answer a; size_t used = 0;
        while(g.have - used >= sizeof a){                                       /* what is there already */
            memcpy(&a, g.buf + used, sizeof a);
            if(a.magic != MAGIC || a.size > ROOM) goto broken;
            if(g.have - used < sizeof a + a.size) break;
            const char *data = g.buf + used + sizeof a; used += sizeof a + a.size;
            if(a.serial != g.serial) continue;                                  /* left over from a request nobody waits for any more */
            if(a.kind == BEGUN) *begun = 1;
            else if(a.kind == PART){
                *begun = 1;
                if(refused || cancelled > 0 || !q->part || !(refused = q->part(q->ctx, data, a.size))) continue;
                cancelled = now(); if(cancel()) goto broken;
            } else if(a.kind == DONE){
                if(a.fd && fd < 0) goto broken;
                if(q->exact && a.r != -1 && a.size != q->room) goto broken;
                q->r = refused ? -1 : a.r; q->e = refused ? refused : a.e; q->n = a.size < q->room ? a.size : q->room;
                if(q->out && q->n) memcpy(q->out, data, q->n);
                if(a.fd){ q->fd = fd; fd = -1; }
                over = 1; break;
            } else goto broken;
        }
        memmove(g.buf, g.buf + used, g.have - used); g.have -= used;
        if(over) break;
        /* what comes next; returns after 25 ms without anything */
        union { struct cmsghdr align; char b[CMSG_SPACE(sizeof(int))]; } room; struct iovec v = {g.buf + g.have, ROOM + sizeof a - g.have};
        struct msghdr m; memset(&m, 0, sizeof m); m.msg_iov = &v; m.msg_iovlen = 1; m.msg_control = room.b; m.msg_controllen = sizeof room.b;
        ssize_t n = recvmsg(g.line, &m, 0);
        if(n > 0){
            g.have += (size_t)n;
            for(struct cmsghdr *c = m.msg_controllen ? CMSG_FIRSTHDR(&m) : NULL; c; c = CMSG_NXTHDR(&m, c)) if(c->cmsg_level == SOL_SOCKET && c->cmsg_type == SCM_RIGHTS && c->cmsg_len == CMSG_LEN(sizeof(int))){
                if(fd >= 0) close(fd);
                memcpy(&fd, CMSG_DATA(c), sizeof fd); (void)fcntl(fd, F_SETFD, FD_CLOEXEC);
            }
        } else if(n == 0 || (errno != EAGAIN && errno != EWOULDBLOCK && errno != EINTR)) goto broken;
        double t = now(); if(t - looked < 0.02) continue;
        looked = t;
        if(cancelled > 0 && t - cancelled > 3){ hang_up(); q->e = ECANCELED; break; }          /* it does not listen: this line is of no use any more */
        if(cancelled <= 0 && t - begin > limit){ q->e = ETIMEDOUT; goto broken; }
        if(whole && cancelled <= 0 && moc_fs_stop && moc_fs_stop()){ cancelled = t; if(cancel()) goto broken; }
    }
    if(fd >= 0) close(fd);
    return 0;
broken:
    if(fd >= 0) close(fd);
    return 1;
}

static void *watch(void *argument);
static int start(void){                                                         /* 0 = it runs. The caller has the line */
    char exe[2048], text[200]; int pair[2], e; pid_t pid = 0; const char *step = "posix_spawn";
    hang_up();
    if(!g.buf && !(g.buf = malloc(ROOM + sizeof(Answer)))){ failed("memory", ENOMEM, NULL); return 1; }
    if(own_path(exe, sizeof exe)){ failed("path", ENAMETOOLONG, NULL); return 1; }
    if(socketpair(AF_UNIX, SOCK_STREAM, 0, pair)){ failed("socketpair", errno, NULL); return 1; }
    prepare(pair[0], 25); prepare(pair[1], 0);
    int far = fcntl(pair[1], F_DUPFD_CLOEXEC, 10); e = errno; close(pair[1]);   /* never the number it gets over there: a copy onto itself would keep "close on exec" */
    if(far < 0){ failed("socketpair", e, NULL); close(pair[0]); return 1; }
    posix_spawnattr_t attr; posix_spawn_file_actions_t files; sigset_t all, none;
    if((e = posix_spawnattr_init(&attr))){ failed(step, e, NULL); close(pair[0]); close(far); return 1; }
    if((e = posix_spawn_file_actions_init(&files))){ posix_spawnattr_destroy(&attr); failed(step, e, NULL); close(pair[0]); close(far); return 1; }
    sigfillset(&all); sigdelset(&all, SIGKILL); sigdelset(&all, SIGSTOP); sigdelset(&all, SIGPIPE); sigemptyset(&none);
    posix_spawnattr_setsigdefault(&attr, &all); posix_spawnattr_setsigmask(&attr, &none); posix_spawnattr_setpgroup(&attr, 0);
    posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP | POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK);
    for(int fd = 0; fd < 3; fd++) posix_spawn_file_actions_addopen(&files, fd, "/dev/null", fd ? O_WRONLY : O_RDONLY, 0);
    posix_spawn_file_actions_adddup2(&files, far, MOC_ROOT_FD);
    char *argv[] = {exe, (char *)MOC_ROOT_ARGUMENT, NULL};
#ifndef MOC_ROOT_ANY_USER                                                        /* the tests: a helper without other rights */
    if((e = moc_root_attributes(&attr))) step = "persona";
#endif
    if(!e) e = posix_spawn(&pid, exe, &files, &attr, argv, environ);
    posix_spawn_file_actions_destroy(&files); posix_spawnattr_destroy(&attr); close(far);
    if(e){ close(pair[0]); failed(step, e, NULL); return 1; }
    pthread_mutex_lock(&g.mu); g.line = pair[0]; g.pid = pid; g.owner = getpid(); g.uid = -1; g.starts++; g.born = now(); g.error = 0; *g.step = *g.why = 0; pthread_mutex_unlock(&g.mu);
    if((e = background(watch, (void *)(intptr_t)pid))){ hang_up(); failed("thread", e, NULL); return 1; }
    /* It is up when it has answered. */
    MocRootRequest q = {.op = MR_ID, .out = text, .room = sizeof text - 1}; int begun = 0;
    if(exchange(&q, MOC_ROOT_HELLO, &begun)){
        if(q.e == ETIMEDOUT) failed("hello", ETIMEDOUT, NULL);
        else for(int i = 0;; i++){                                              /* the watcher says how it ended */
            pthread_mutex_lock(&g.mu); int told = *g.why; pthread_mutex_unlock(&g.mu);
            if(told) break;
            if(i == 50){ failed("hello", EPIPE, NULL); break; }
            nap(10);
        }
        pthread_mutex_lock(&g.mu); g.failed = now(); g.hopeless = q.e == ETIMEDOUT; pthread_mutex_unlock(&g.mu);
        hang_up(); return 1;
    }
    text[q.n] = 0; e = 0;
    if(q.r == -1) failed("peer", e = q.e ? q.e : EIO, text);
#ifndef MOC_ROOT_ANY_USER
    else if(q.r != 0) failed("uid", e = EPERM, text);
#endif
    if(e){ pthread_mutex_lock(&g.mu); g.hopeless = 1; pthread_mutex_unlock(&g.mu); hang_up(); return 1; }
    pthread_mutex_lock(&g.mu); g.uid = (int)q.r; g.up = 1; g.failed = 0; pthread_mutex_unlock(&g.mu);
    return 0;
}
/* Collects the helper. When it died by itself the next one is started at once, so that no script waits for it. */
static void *watch(void *argument){
    pid_t pid = (pid_t)(intptr_t)argument, got; int status = 0; char how[64] = "gone";
    while((got = waitpid(pid, &status, 0)) < 0 && errno == EINTR){}
    if(got == pid){ if(WIFSIGNALED(status)) snprintf(how, sizeof how, "ended by signal %d", WTERMSIG(status)); else snprintf(how, sizeof how, "ended with exit code %d", WEXITSTATUS(status)); }
    pthread_mutex_lock(&g.mu);
    int up = g.pid == pid && g.up; double age = now() - g.born;
    if(g.pid == pid){
        if(!*g.why){ snprintf(g.step, sizeof g.step, "%s", up ? "running" : "hello"); snprintf(g.why, sizeof g.why, "%s", how); }
        shutdown(g.line, SHUT_RDWR);                                            /* whoever waits for an answer hears of it */
    }
    pthread_mutex_unlock(&g.mu);
    if(!up) return NULL;
    enter(NULL);
    pthread_mutex_lock(&g.mu); int mine = g.pid == pid; g.quick = age > 5 ? 0 : g.quick + 1; int again = mine && g.quick <= 3; pthread_mutex_unlock(&g.mu);
    if(again) start(); else if(mine) hang_up();
    leave();
    return NULL;
}
static void *start_later(void *unused){
    (void)unused; enter(NULL); if(!g.up) start();
    leave();
    pthread_mutex_lock(&g.mu); g.going = 0; pthread_mutex_unlock(&g.mu);
    return NULL;
}
static void start_soon(int fresh){                                              /* fresh: earlier failures are forgotten */
    pthread_mutex_lock(&g.mu);
    if(fresh){ g.hopeless = 0; g.failed = 0; g.quick = 0; g.told = 0; }
    int run = !g.up && !g.going; if(run) g.going = 1;
    pthread_mutex_unlock(&g.mu);
    if(run && background(start_later, NULL)){ pthread_mutex_lock(&g.mu); g.going = 0; pthread_mutex_unlock(&g.mu); }
}
#ifdef MOC_ROOT_ANY_USER
static int root_already(void){ return 0; }                                      /* the tests: uid 0 of a user namespace, without its rights */
#else
static int root_already(void){ return geteuid() == 0; }
#endif
void moc_root_begin(void){ if(!root_already()) start_soon(1); }
static int ready(void){                                                         /* 0 = a helper is up. The caller has the line */
    pthread_mutex_lock(&g.mu); int up = g.up, wait = g.hopeless || (g.failed > 0 && now() - g.failed < 2); pthread_mutex_unlock(&g.mu);
    return up ? 0 : wait ? 1 : start();
}
static void tell(void){                                                         /* once per script: what it misses, and why */
    char s[420]; pthread_mutex_lock(&g.mu); int first = !g.told; g.told = 1; snprintf(s, sizeof s, "⚠︎ Không có quyền root (%s: %s): script chạy với quyền mobile", g.step, g.why); pthread_mutex_unlock(&g.mu);
    if(first && moc_host_log) moc_host_log(s);
}
int moc_root_do(MocRootRequest *q){
    int rc = 1; q->fd = -1; q->n = 0;
    if(root_already()) return 1;                                                /* the system refuses root itself: its answer stands */
    if(g.owner && g.owner != getpid()) return 1;                                /* a forked child has no helper of its own */
    if(enter(q->op >= MR_TREE_REMOVE ? moc_fs_stop : NULL)){ q->r = -1; q->e = ECANCELED; return 0; }
    for(int tries = 0; tries < 2; tries++){
        int begun = 0;
        if(ready()) break;
        pid_t asked = g.pid; rc = 0;
        if(!exchange(q, q->op >= MR_TREE_REMOVE ? 1e9 : 20, &begun)){ pthread_mutex_lock(&g.mu); g.calls++; pthread_mutex_unlock(&g.mu); break; }
        hang_up();
        if(begun && q->op == MR_KILL && (q->a == asked || q->a == -(int64_t)asked)){ q->r = 0; q->e = 0; break; }      /* the signal was for the helper itself: no answer is the answer */
        if(begun || tries){ q->r = -1; if(q->e != ETIMEDOUT) q->e = EIO; break; }            /* it died at this very work: nobody knows how far it came */
        rc = 1;                                                                 /* never started: once more with a new one */
    }
    int lost = !rc && g.line < 0;
    leave();
    if(lost) start_soon(0);                                                     /* the next request finds a new one */
    if(rc) tell();
    return rc;
}
typedef struct { char *b; size_t n; } Text;
static int text_part(void *ctx, const void *data, size_t n){
    Text *t = ctx; if(t->n + n > TEXT_MAX) return EFBIG;
    char *b = realloc(t->b, t->n + n + 1); if(!b) return ENOMEM;
    memcpy(b + t->n, data, n); t->b = b; t->n += n; b[t->n] = 0; return 0;
}
static void op_name(const char *json, char *out, size_t cap){                   /* the "op" of a request */
    const char *s = strstr(json, "\"op\""); *out = 0; if(!s || !(s = strchr(s + 4, ':'))) return;
    for(s++; *s == ' '; s++){}
    size_t n = *s == '"' ? strcspn(s + 1, "\"") : 0; if(n < cap){ memcpy(out, s + 1, n); out[n] = 0; }
}
int moc_root_call(const char *kind, const char *json_in, char **json_out){
    if(root_already()){ char op[64], *out = NULL; op_name(json_in ? json_in : "{}", op, sizeof op); int r = strcmp(kind, "system") ? ENOSYS : moc_root_system(op, json_in ? json_in : "{}", &out); if(json_out) *json_out = out; else free(out); return r; }
    Text t = {NULL, 0}; MocRootRequest q = {.op = MR_CALL, .p = kind, .q = json_in ? json_in : "{}", .part = text_part, .ctx = &t}; if(json_out) *json_out = NULL;
    if(moc_root_do(&q)){ free(t.b); return -1; }
    if(json_out && t.b) *json_out = t.b; else free(t.b);
    return q.r == -1 ? q.e ? q.e : EIO : (int)q.r;
}
void moc_root_state(MocRootState *o){
    memset(o, 0, sizeof *o); pthread_mutex_lock(&g.mu);
    o->pid = g.up ? (int)g.pid : root_already() ? (int)getpid() : 0; o->uid = g.up ? g.uid : root_already() ? 0 : -1; o->error = g.error; memcpy(o->step, g.step, sizeof o->step); memcpy(o->why, g.why, sizeof o->why); o->starts = g.starts; o->calls = g.calls;
    pthread_mutex_unlock(&g.mu);
}

/* ================================ helper side ================================ */
static struct { int line, broken; char *buf; size_t have, used, cap; uint32_t serial; double looked; int cancelled; } h = {.line = -1};

static void answer(uint32_t kind, int64_t r, int e, const void *data, size_t n, int fd){
    Answer a = {MAGIC, (uint32_t)n, h.serial, kind, r, e, fd >= 0};
    if(!h.broken && put(h.line, &a, sizeof a, data, n, fd)) h.broken = 1;
}
#if defined(MOC_ROOT_TEST_PERFORM) || (!__has_include("RootSystem.c") && !defined(MOC_ROOT_TEST_SYSTEM))      /* the application has that file; the tests bring their own */
int moc_root_system(const char *op, const char *json_in, char **json_out){ (void)op; (void)json_in; *json_out = NULL; return ENOSYS; }
#endif
/* While something runs, whatever arrives means "stop": the application asks one thing at a time. */
int moc_root_stopping(void){
    if(h.line < 0) return moc_fs_stop && moc_fs_stop();                         /* not the helper: a process that is root itself */
    if(h.cancelled || h.broken) return 1;
    double t = now(); if(t - h.looked < 0.02) return 0;
    h.looked = t;
    if(h.have > h.used) return h.cancelled = 1;
    struct pollfd p = {h.line, POLLIN, 0}; return h.cancelled = poll(&p, 1, 0) > 0;
}
/* Work that must not be done twice: the application hears that it begins, so that it repeats only what was never started. */
static int once(const Ask *k){
    switch(k->op){
        case MR_OPEN: return (k->a & (O_CREAT | O_EXCL)) == (O_CREAT | O_EXCL);
        case MR_TEMP: case MR_TEMP_DIR: case MR_MKDIR: case MR_RMDIR: case MR_UNLINK: case MR_REMOVE: case MR_RENAME: case MR_LINK: case MR_SYMLINK: case MR_MKFIFO: case MR_KILL:
        case MR_TREE_REMOVE: case MR_TREE_COPY: case MR_COPY_FILE: case MR_CALL: return 1;
        default: return 0;
    }
}
#ifdef MOC_ROOT_TEST_PERFORM                                                    /* fuzzed requests must not do anything real */
void moc_root_test_perform(uint32_t op, const char *p, size_t np, const char *q, size_t nq);
static void perform(const Ask *k, const char *p, const char *q){
    if(once(k)) answer(BEGUN, 0, 0, NULL, 0, -1);
    char op[64]; if(k->op == MR_CALL && q) op_name(q, op, sizeof op);
    moc_root_test_perform(k->op, p, k->np, q, k->nq); answer(DONE, 0, 0, p, k->np < 100 ? k->np : 100, -1);
}
#else
static int stop_tree(void *unused){ (void)unused; return moc_root_stopping(); }
typedef struct { char b[ROOM]; size_t n; } Batch;
static int batch(void *ctx, const void *data, size_t n){
    Batch *b = ctx;
    if(n > sizeof b->b) return ENAMETOOLONG;
    if(b->n + n > sizeof b->b){ answer(PART, 0, 0, b->b, b->n, -1); b->n = 0; if(h.broken) return ECANCELED; }
    memcpy(b->b + b->n, data, n); b->n += n; return 0;
}
static void perform(const Ask *k, const char *p, const char *q){
    char text[4200]; const void *data = NULL; size_t n = 0; int64_t r = 0; int e = 0, fd = -1; union { struct stat s; struct statvfs v; } u; MocTree t = {.stop = stop_tree};
    if(k->op != MR_ID && k->op != MR_KILL && k->op != MR_PROC && k->op != MR_PRIORITY && (!p || (k->op != MR_CALL && *p != '/'))){ answer(DONE, -1, p && !*p ? ENOENT : EINVAL, NULL, 0, -1); return; }
    if((k->op == MR_RENAME || k->op == MR_LINK || k->op == MR_SYMLINK || k->op == MR_TREE_COPY || k->op == MR_COPY_FILE) && !q){ answer(DONE, -1, EINVAL, NULL, 0, -1); return; }
    if(once(k)) answer(BEGUN, 0, 0, NULL, 0, -1);
    errno = 0;
    switch(k->op){
        case MR_ID: r = geteuid(); n = (size_t)snprintf(text, sizeof text, "pid %d, uid %d/%d, gid %d", (int)getpid(), (int)getuid(), (int)geteuid(), (int)getegid()); data = text; break;
        case MR_OPEN: {                                                         /* never waits for the other end of a pipe */
            int f = (int)k->a; fd = open(p, f | O_CLOEXEC | O_NOCTTY | O_NONBLOCK, (mode_t)k->b); r = fd < 0 ? -1 : 0;
            if(fd >= 0 && !(f & O_NONBLOCK)){ int is = fcntl(fd, F_GETFL); if(is != -1) (void)fcntl(fd, F_SETFL, is & ~O_NONBLOCK); }
            break; }
        case MR_TEMP: case MR_TEMP_DIR:
            snprintf(text, sizeof text, "%s", p);
            if(k->op == MR_TEMP_DIR) r = mkdtemp(text) ? 0 : -1;
            else { fd = mkstemp(text); if(fd >= 0 && fchmod(fd, (mode_t)k->a)){ e = errno; unlink(text); close(fd); fd = -1; errno = e; } r = fd < 0 ? -1 : 0; }
            data = text; n = strlen(text); break;
        case MR_STAT: r = stat(p, &u.s); data = &u.s; n = sizeof u.s; break;
        case MR_LSTAT: r = lstat(p, &u.s); data = &u.s; n = sizeof u.s; break;
        case MR_STATVFS: r = statvfs(p, &u.v); data = &u.v; n = sizeof u.v; break;
        case MR_READLINK: { ssize_t m = readlink(p, text, sizeof text); r = m < 0 ? -1 : 0; data = text; n = m < 0 ? 0 : (size_t)m; break; }
        case MR_REALPATH: { char *s = realpath(p, NULL); r = s ? 0 : -1; if(s){ snprintf(text, sizeof text, "%s", s); data = text; n = strlen(text); free(s); } break; }
        case MR_ACCESS: r = access(p, (int)k->a); break;
        case MR_MKDIR: r = mkdir(p, (mode_t)k->a); break;
        case MR_MKFIFO: r = mkfifo(p, (mode_t)k->a); break;
        case MR_RMDIR: r = rmdir(p); break;
        case MR_UNLINK: r = unlink(p); break;
        case MR_REMOVE: r = remove(p); break;
        case MR_RENAME: r = rename(p, q); break;
        case MR_LINK: r = link(p, q); break;
        case MR_SYMLINK: r = symlink(q, p); break;
        case MR_CHMOD: r = chmod(p, (mode_t)k->a); break;
#ifdef __APPLE__
        case MR_LCHMOD: r = lchmod(p, (mode_t)k->a); break;
#endif
        case MR_CHOWN: r = chown(p, (uid_t)k->a, (gid_t)k->b); break;
        case MR_LCHOWN: r = lchown(p, (uid_t)k->a, (gid_t)k->b); break;
        case MR_UTIME: { struct utimbuf w = {(time_t)k->a, (time_t)k->b}; r = utime(p, k->a == INT64_MIN ? NULL : &w); break; }
        case MR_TRUNCATE: r = truncate(p, (off_t)k->a); break;
        case MR_KILL: r = kill((pid_t)k->a, (int)k->b); break;
        case MR_PROC: {                                                         /* one thread answers: the buffer can be static */
            static union { char b[60000]; int64_t align; } room; int size = (int)(k->d & 0x7fffffff); if(size > (int)sizeof room) size = sizeof room;
            r = moc_proc_call((int)(k->d >> 32), (int)k->a, (int)k->b, (uint64_t)k->c, size ? room.b : NULL, size); if(size && r > 0){ data = room.b; n = r < size ? (size_t)r : (size_t)size; }
            break; }
        case MR_NO_XATTRS: errno = e = moc_no_xattrs(p); r = e ? -1 : 0; break;
        case MR_MARK: {                                                         /* q: a value in hexadecimal, a new line, the name of the attribute */
            static char room[60000]; const char *name = q ? strchr(q, '\n') : NULL; size_t in = name ? (size_t)(name - q) / 2 : 0, most = k->d < 0 ? 0 : k->d > (int64_t)sizeof room ? sizeof room : (size_t)k->d;
            if(!name || in > sizeof room){ r = -1; errno = EINVAL; break; }
            for(size_t i = 0; i < in; i++){ unsigned v = 0; if(sscanf(q + 2 * i, "%2x", &v) != 1) v = 0; room[i] = (char)v; }
            r = moc_mark((int)k->a, p, name + 1, room, k->a == 'w' ? in : most, k->c, (int)k->b);
            if(most && r > 0){ data = room; n = (size_t)r; }
            break; }
        case MR_PRIORITY: r = setpriority((int)k->a, (id_t)k->b, (int)k->c); break;
        case MR_TREE_REMOVE: e = moc_tree_remove(p, (int)k->a, &t); goto tree;
        case MR_TREE_ATTR: e = moc_tree_attr(p, (int)k->a, (mode_t)k->b, (uid_t)k->c, (gid_t)k->d, &t); goto tree;
        case MR_TREE_COPY: e = moc_tree_copy(p, q, (uid_t)k->a, (gid_t)k->b, &t); goto tree;
        case MR_COPY_FILE: e = moc_copy_file(p, q, (uid_t)k->a, (gid_t)k->b, &t); goto tree;
        case MR_TREE_LIST: {
            Batch *b = malloc(sizeof *b); if(!b){ r = -1; break; }
            b->n = 0; e = moc_tree_list(p, (int)k->a, batch, b, &t); if(!e && b->n) answer(PART, 0, 0, b->b, b->n, -1);
            free(b); }
        tree:
            answer(DONE, e ? -1 : 0, e, t.at, e ? strlen(t.at) : 0, -1); return;
        case MR_CALL: {
            char *out = NULL, op[64] = ""; if(q) op_name(q, op, sizeof op);
            r = !strcmp(p, "system") ? moc_root_system(op, q ? q : "{}", &out) : ENOSYS;
            for(size_t i = 0, m = out ? strlen(out) : 0; i < m; i += ROOM) answer(PART, 0, 0, out + i, m - i < ROOM ? m - i : ROOM, -1);
            free(out); answer(DONE, r, 0, NULL, 0, -1); return; }
        default: r = -1; errno = ENOSYS;
    }
    e = errno; if(r != -1) e = 0;
    answer(DONE, r, e, data, r == -1 ? 0 : n, fd);
    if(fd >= 0) close(fd);
}
#endif
/* 1 = a request is in the buffer. 0 = the line is closed, or what came is not ours. */
static int next(Ask *k, const char **p, const char **q){
    if(h.used){ memmove(h.buf, h.buf + h.used, h.have - h.used); h.have -= h.used; h.used = 0; }
    for(;;){
        if(h.have >= sizeof *k){
            memcpy(k, h.buf, sizeof *k); size_t most = k->op == MR_CALL ? TEXT_MAX : PATHS;
            if(k->magic != MAGIC || k->size > most || k->np > k->size || k->nq != k->size - k->np) return 0;
            if(h.have >= sizeof *k + k->size) break;
            if(sizeof *k + k->size > h.cap){ char *b = realloc(h.buf, sizeof *k + k->size); if(!b) return 0; h.buf = b; h.cap = sizeof *k + k->size; }
        }
        ssize_t n = recv(h.line, h.buf + h.have, h.cap - h.have, 0);
        if(n < 0 && errno == EINTR) continue;
        if(n <= 0) return 0;
        h.have += (size_t)n;
    }
    h.used = sizeof *k + k->size; *p = k->np ? h.buf + sizeof *k : NULL; *q = k->nq ? h.buf + sizeof *k + k->np : NULL;
    return !(k->np && (*p)[k->np - 1]) && !(k->nq && (*q)[k->nq - 1]);
}
static int serve(int refusal, const char *text){                                /* refusal: the first request gets this errno and text instead of an answer */
    Ask k; const char *p, *q;
    h.cap = sizeof(Ask) + PATHS + 4096; if(!(h.buf = malloc(h.cap))) return 6;
    while(!h.broken && next(&k, &p, &q)){
        if(k.op == MR_CANCEL) continue;                                         /* for something that was finished already */
        h.serial = k.serial; h.cancelled = 0; h.looked = now();
        if(refusal){ answer(DONE, -1, refusal, text, strlen(text), -1); return 4; }
        perform(&k, p, q);
    }
    free(h.buf); h.buf = NULL;
    return 0;
}
#ifdef MOC_ROOT_TEST_PERFORM
int moc_root_test_serve(int line);
int moc_root_test_serve(int line){ memset(&h, 0, sizeof h); h.line = line; return serve(0, ""); }
#endif
/* The line closes with the application, unless a program it started has inherited it: so its process is watched too, by a thread that sleeps in the kernel. */
static void *parent_gone(void *argument){
    pid_t parent = (pid_t)(intptr_t)argument;
#if defined(__APPLE__)
    int kq = kqueue(); struct kevent e; EV_SET(&e, parent, EVFILT_PROC, EV_ADD | EV_ONESHOT, NOTE_EXIT, 0, NULL);
    if(kq < 0) return NULL;
    if(kevent(kq, &e, 1, NULL, 0, NULL)){ if(errno == ESRCH) _exit(0); return NULL; }
    while(kevent(kq, NULL, 0, &e, 1, NULL) < 0 && errno == EINTR){}
#else
    while(getppid() == parent) nap(300);
#endif
    _exit(0);
}
/* The other end belongs to the process that started this one. 0 or errno. */
static int check_peer(int line, pid_t parent, char *text, size_t cap){
    int type = 0; socklen_t n = sizeof type; pid_t pid = 0; *text = 0;
    if(getsockopt(line, SOL_SOCKET, SO_TYPE, &type, &n)) return errno;
    if(type != SOCK_STREAM || parent <= 1) return EPROTOTYPE;
#if defined(__APPLE__)
    struct xucred who; memset(&who, 0, sizeof who); n = sizeof pid;
    if(getsockopt(line, SOL_LOCAL, LOCAL_PEERPID, &pid, &n)){ int e = errno; snprintf(text, cap, "LOCAL_PEERPID"); return e; }
    n = sizeof who; if(getsockopt(line, SOL_LOCAL, LOCAL_PEERCRED, &who, &n)){ int e = errno; snprintf(text, cap, "LOCAL_PEERCRED"); return e; }
    if(who.cr_version != XUCRED_VERSION){ snprintf(text, cap, "xucred version %u", who.cr_version); return EINVAL; }
#elif defined(SO_PEERCRED)
    struct ucred who; n = sizeof who; if(getsockopt(line, SOL_SOCKET, SO_PEERCRED, &who, &n)) return errno;
    pid = who.pid;
#endif
    if(pid != parent){ snprintf(text, cap, "peer is process %d, parent is %d", (int)pid, (int)parent); return EPERM; }
    return 0;
}
int moc_root_main(void){
    pid_t parent = getppid(); char text[200]; struct rlimit files;
    int e = check_peer(MOC_ROOT_FD, parent, text, sizeof text);
    if(e == ENOTSOCK || e == EBADF || e == EPROTOTYPE) return 3;                /* started by hand */
    signal(SIGPIPE, SIG_IGN); signal(SIGHUP, SIG_IGN);
    h.line = MOC_ROOT_FD; prepare(h.line, 0);
    if(!e && background(parent_gone, (void *)(intptr_t)parent)) return 5;
    umask(0); if(chdir("/")){ /* stays where it is: every path is absolute */ }
    if(getrlimit(RLIMIT_NOFILE, &files) == 0 && files.rlim_cur < 1024){ files.rlim_cur = files.rlim_max < 1024 ? files.rlim_max : 1024; setrlimit(RLIMIT_NOFILE, &files); }
    return serve(e, text);
}
