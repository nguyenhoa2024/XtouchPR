/* The line between the application and its helper process for windows (ScriptUI.h), and the life of that process: one per application process, started by the first message, gone when the
   application is gone, when its end of the line closes, or when moc_ui_end says so. Nothing here polls while no call waits. No Apple framework: the whole file runs in tests/scriptui.c. */
#include "ScriptUI.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#include <mach-o/dyld.h>
#include <sys/event.h>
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
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

extern char **environ;
#ifndef POSIX_SPAWN_SETSID
#define POSIX_SPAWN_SETSID 0x0400
#endif
#ifndef POSIX_SPAWN_CLOEXEC_DEFAULT
#define POSIX_SPAWN_CLOEXEC_DEFAULT 0
#endif
#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0                                                          /* Darwin: SO_NOSIGPIPE on the socket */
#endif
enum { ANSWER = 0, REFUSAL = 1, STEP = 8, NOTE = 9, LONGEST = 256 << 20 };
#ifndef MOC_UI_HELLO
#define MOC_UI_HELLO 12                                                           /* seconds; the tests take less */
#endif
typedef struct { uint32_t length, serial, status; } Head;

/* ---------- frames ---------- */
static int put_all(int fd, const void *data, size_t n){
    const char *p = data;
    while(n){
        ssize_t k = send(fd, p, n, MSG_NOSIGNAL);
        if(k < 0 && errno == EINTR) continue;
        if(k <= 0) return 1;                                                    /* also when the other side has not read for two seconds */
        p += k; n -= (size_t)k;
    }
    return 0;
}
static int get_all(int fd, void *data, size_t n){
    char *p = data;
    while(n){
        ssize_t k = read(fd, p, n);
        if(k < 0 && errno == EINTR) continue;
        if(k <= 0) return 1;
        p += k; n -= (size_t)k;
    }
    return 0;
}
static int put_frame(int fd, uint32_t serial, uint32_t status, const char *text, size_t n){
    Head h = {(uint32_t)n, serial, status};
    return n > LONGEST || put_all(fd, &h, sizeof h) || put_all(fd, text, n);
}
/* The text ends with a zero byte. NULL: the line is closed, or what came is not ours. */
static char *get_frame(int fd, Head *h){
    if(get_all(fd, h, sizeof *h) || h->length > LONGEST) return NULL;
    char *s = malloc((size_t)h->length + 1);
    if(!s || get_all(fd, s, h->length)){ free(s); return NULL; }
    s[h->length] = 0;
    return s;
}
static void prepare(int fd){
    int on = 1, room = 256 * 1024; struct timeval limit = {2, 0};
    (void)fcntl(fd, F_SETFD, FD_CLOEXEC);
#ifdef SO_NOSIGPIPE
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on);
#endif
    (void)on;
    setsockopt(fd, SOL_SOCKET, SO_SNDBUF, &room, sizeof room); setsockopt(fd, SOL_SOCKET, SO_RCVBUF, &room, sizeof room);
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &limit, sizeof limit);
}

/* ---------- application side ---------- */
typedef struct Wait { uint32_t serial, life; int state; char *text; size_t n; struct Wait *next; } Wait;      /* state: -1 waiting, 0 answered, 1 refused, 2 helper gone */
static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;                      /* everything below */
static pthread_mutex_t g_starting = PTHREAD_MUTEX_INITIALIZER, g_writing = PTHREAD_MUTEX_INITIALIZER;     /* one start, one frame at a time. Order: starting, writing, lock */
static pthread_cond_t g_told = PTHREAD_COND_INITIALIZER;
static Wait *g_waiting;
static uint32_t g_serial, g_life;                                                /* life: number of the helper */
static int g_fd = -1, g_up; static pid_t g_pid;
static char g_step[160], g_note[400], g_why[700];
static void (*g_seen)(const char *, size_t); static char *(*g_hello)(void);

void moc_ui_setup(void (*seen)(const char *, size_t), char *(*hello)(void)){ g_seen = seen; g_hello = hello; }
int moc_ui_pid(void){ pthread_mutex_lock(&g_lock); int pid = g_up ? (int)g_pid : 0; pthread_mutex_unlock(&g_lock); return pid; }
void moc_ui_why(char *out, size_t cap){ pthread_mutex_lock(&g_lock); snprintf(out, cap, "%s", g_why); pthread_mutex_unlock(&g_lock); }

static int own_path(char *out, uint32_t cap){
#if defined(__APPLE__)
    return _NSGetExecutablePath(out, &cap);
#else
    ssize_t n = readlink("/proc/self/exe", out, cap - 1); if(n <= 0) return 1;
    out[n] = 0; return 0;
#endif
}
static void nap(int ms){ struct timespec t = {ms / 1000, (long)(ms % 1000) * 1000000}; nanosleep(&t, NULL); }

/* The process is collected first, then the calls that waited for it hear of it: whoever starts the next one finds nothing left of this one. */
static void collect(pid_t pid, uint32_t life){
    int status = 0; pid_t got;
    for(int tries = 0;; tries++){
        pthread_mutex_lock(&g_lock);
        got = waitpid(pid, &status, WNOHANG);
        if(got == pid || (got < 0 && errno != EINTR)) break;                    /* keeps the lock: from here on nobody signals this number */
        if(tries == 25) kill(pid, SIGKILL);                                     /* half a second after its line closed */
        pthread_mutex_unlock(&g_lock); nap(20);
    }
    char how[40] = "";
    if(got == pid){ if(WIFSIGNALED(status)) snprintf(how, sizeof how, "signal %d", WTERMSIG(status)); else snprintf(how, sizeof how, "exit %d", WEXITSTATUS(status)); }
    snprintf(g_why, sizeof g_why, "%s%s%s%s%s", how, *g_step ? ", last step " : "", g_step, *g_note ? ", " : "", g_note);
    for(Wait *w = g_waiting; w; w = w->next) if(w->life == life && w->state < 0) w->state = 2;
    g_pid = 0;
    pthread_cond_broadcast(&g_told); pthread_mutex_unlock(&g_lock);
}
static void *read_answers(void *argument){
    int fd = (int)(intptr_t)argument; Head h; char *text;
    pthread_mutex_lock(&g_lock); pid_t pid = g_pid; uint32_t life = g_life; pthread_mutex_unlock(&g_lock);
    while((text = get_frame(fd, &h))){
        if(h.serial == 0){
            if(h.status == STEP || h.status == NOTE){
                pthread_mutex_lock(&g_lock);
                if(h.status == STEP) snprintf(g_step, sizeof g_step, "%s", text); else snprintf(g_note, sizeof g_note, "%s", text);
                pthread_mutex_unlock(&g_lock);
            } else if(g_seen) g_seen(text, h.length);
            free(text); continue;
        }
        pthread_mutex_lock(&g_lock);
        Wait *w = g_waiting; while(w && w->serial != h.serial) w = w->next;
        if(w && w->state < 0){ w->state = h.status != ANSWER; w->text = text; w->n = h.length; text = NULL; pthread_cond_broadcast(&g_told); }
        pthread_mutex_unlock(&g_lock);
        free(text);                                                             /* nobody waits for it any more */
    }
    shutdown(fd, SHUT_RDWR);
    pthread_mutex_lock(&g_writing); pthread_mutex_lock(&g_lock); g_up = 0; if(g_fd == fd) g_fd = -1; close(fd); pthread_mutex_unlock(&g_lock); pthread_mutex_unlock(&g_writing);
    collect(pid, life);
    return NULL;
}
static int launch(void){                                                        /* 0 = started; g_starting is held */
    char exe[2048]; int pair[2], rc; pid_t pid = 0;
    if(own_path(exe, sizeof exe)) return ENAMETOOLONG;
    if(socketpair(AF_UNIX, SOCK_STREAM, 0, pair)) return errno;
    prepare(pair[0]); prepare(pair[1]);
    int far = fcntl(pair[1], F_DUPFD_CLOEXEC, 10); close(pair[1]);              /* never the number it gets over there: a copy onto itself would keep "close on exec" */
    if(far < 0){ rc = errno; close(pair[0]); return rc; }
    posix_spawnattr_t attr; posix_spawn_file_actions_t files; sigset_t all, none;
    if((rc = posix_spawnattr_init(&attr))){ close(pair[0]); close(far); return rc; }
    if((rc = posix_spawn_file_actions_init(&files))){ posix_spawnattr_destroy(&attr); close(pair[0]); close(far); return rc; }
    sigfillset(&all); sigdelset(&all, SIGKILL); sigdelset(&all, SIGSTOP); sigdelset(&all, SIGPIPE); sigemptyset(&none);
    posix_spawnattr_setsigdefault(&attr, &all); posix_spawnattr_setsigmask(&attr, &none);
    posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETSID | POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK);
    for(int fd = 0; fd < 3; fd++) posix_spawn_file_actions_addopen(&files, fd, "/dev/null", fd ? O_WRONLY : O_RDONLY, 0);
    posix_spawn_file_actions_adddup2(&files, far, MOC_UI_FD);
    char *argv[] = {exe, (char *)MOC_UI_ARGUMENT, NULL};
    rc = posix_spawn(&pid, exe, &files, &attr, argv, environ);
    posix_spawn_file_actions_destroy(&files); posix_spawnattr_destroy(&attr); close(far);
    if(rc){ close(pair[0]); return rc; }
    pthread_mutex_lock(&g_lock); g_fd = pair[0]; g_pid = pid; g_life++; *g_step = *g_note = 0; pthread_mutex_unlock(&g_lock);
    pthread_t reader;
    if((rc = pthread_create(&reader, NULL, read_answers, (void *)(intptr_t)pair[0]))){
        kill(pid, SIGKILL); waitpid(pid, NULL, 0); close(pair[0]);
        pthread_mutex_lock(&g_lock); g_fd = -1; g_pid = 0; pthread_mutex_unlock(&g_lock);
        return rc;
    }
    pthread_detach(reader);
    return 0;
}
/* A finished wait is taken off the list by its owner. */
static int exchange(const char *text, size_t n, double seconds, int (*stop)(void *), void *ctx, char **answer, size_t *size){
    Wait w = {0, 0, -1, NULL, 0, NULL}; struct timeval begin, now; gettimeofday(&begin, NULL);
    pthread_mutex_lock(&g_lock);
    do w.serial = ++g_serial; while(!w.serial);
    w.next = g_waiting; g_waiting = &w;
    pthread_mutex_unlock(&g_lock);
    pthread_mutex_lock(&g_writing);
    pthread_mutex_lock(&g_lock); int fd = g_fd; w.life = g_life; pthread_mutex_unlock(&g_lock);
    int lost = fd < 0 || put_frame(fd, w.serial, 0, text, n);
    if(lost && fd >= 0) shutdown(fd, SHUT_RDWR);                                /* half a frame may be out: this line is of no use any more */
    pthread_mutex_unlock(&g_writing);
    int code = -1;
    pthread_mutex_lock(&g_lock);
    while(w.state < 0 && code < 0){
        if(lost && fd < 0){ code = MOC_UI_GONE; break; }
        struct timespec until; gettimeofday(&now, NULL);
        long us = now.tv_usec + 100000; until.tv_sec = now.tv_sec + us / 1000000; until.tv_nsec = us % 1000000 * 1000;
        if(pthread_cond_timedwait(&g_told, &g_lock, &until) == 0 && w.state >= 0) break;
        if(stop){ pthread_mutex_unlock(&g_lock); int s = stop(ctx); pthread_mutex_lock(&g_lock); if(s && w.state < 0) code = MOC_UI_STOPPED; }
        gettimeofday(&now, NULL);
        if(code < 0 && w.state < 0 && seconds > 0 && (double)(now.tv_sec - begin.tv_sec) + (double)(now.tv_usec - begin.tv_usec) / 1e6 >= seconds) code = MOC_UI_LATE;
    }
    for(Wait **p = &g_waiting; *p; p = &(*p)->next) if(*p == &w){ *p = w.next; break; }
    pthread_mutex_unlock(&g_lock);
    if(code >= 0){ free(w.text); return code; }
    if(w.state == 2){ free(w.text); return MOC_UI_GONE; }
    if(answer) *answer = w.text; else free(w.text);
    if(size) *size = w.n;
    return w.state ? MOC_UI_REFUSED : MOC_UI_OK;
}
void moc_ui_end(void){
    pthread_mutex_lock(&g_lock);
    if(g_pid > 0) kill(g_pid, SIGKILL);                                         /* the reader sees the end of the line and collects it */
    g_up = 0;                                                                   /* the next question waits for that and gets a new one */
    pthread_mutex_unlock(&g_lock);
}
static void wait_collected(void){ for(;;){ pthread_mutex_lock(&g_lock); int left = g_pid > 0; pthread_mutex_unlock(&g_lock); if(!left) return; nap(10); } }
static int start(int (*stop)(void *), void *ctx){                               /* MOC_UI_OK, _NO_START, _STOPPED */
    pthread_mutex_lock(&g_starting);
    pthread_mutex_lock(&g_lock); int up = g_up; pthread_mutex_unlock(&g_lock);
    if(up){ pthread_mutex_unlock(&g_starting); return MOC_UI_OK; }
    wait_collected();                                                           /* the one before, at most half a second */
    int rc = launch(), code = MOC_UI_OK;
    if(rc){
        pthread_mutex_lock(&g_lock); snprintf(g_why, sizeof g_why, "posix_spawn: %s", strerror(rc)); pthread_mutex_unlock(&g_lock);
        pthread_mutex_unlock(&g_starting); return MOC_UI_NO_START;
    }
    char *hello = g_hello ? g_hello() : NULL, *reason = NULL;
    int got = exchange(hello ? hello : "{}", hello ? strlen(hello) : 2, MOC_UI_HELLO, stop, ctx, &reason, NULL);
    free(hello);
    if(got == MOC_UI_OK){ pthread_mutex_lock(&g_lock); g_up = g_fd >= 0; code = g_up ? MOC_UI_OK : MOC_UI_NO_START; pthread_mutex_unlock(&g_lock); }
    else {
        moc_ui_end(); wait_collected();
        /* What it said itself counts more than the signal this side has just sent. */
        pthread_mutex_lock(&g_lock);
        if(got == MOC_UI_REFUSED) snprintf(g_why, sizeof g_why, "%s", reason ? reason : "");
        else if(got == MOC_UI_LATE) snprintf(g_why, sizeof g_why, "no answer for %d s, last step %s", MOC_UI_HELLO, *g_step ? g_step : "none");
        pthread_mutex_unlock(&g_lock);
        code = got == MOC_UI_STOPPED ? MOC_UI_STOPPED : MOC_UI_NO_START;
    }
    free(reason);
    pthread_mutex_unlock(&g_starting);
    return code;
}
int moc_ui_ask(const char *text, size_t n, double seconds, int how, int (*stop)(void *), void *ctx, char **answer, size_t *size){
    if(answer) *answer = NULL;
    if(size) *size = 0;
    for(;;){
        if(stop && stop(ctx)) return MOC_UI_STOPPED;
        int code = how == MOC_UI_IF_UP ? moc_ui_pid() ? MOC_UI_OK : MOC_UI_GONE : start(stop, ctx);
        if(code) return code;
        code = exchange(text, n, seconds, stop, ctx, answer, size);
        if(code != MOC_UI_GONE || how != MOC_UI_AGAIN) return code;
        how = MOC_UI_ONCE;
    }
}
int moc_ui_tell(const char *text, size_t n){
    pthread_mutex_lock(&g_writing);
    pthread_mutex_lock(&g_lock); int fd = g_up ? g_fd : -1; pthread_mutex_unlock(&g_lock);
    int bad = fd < 0 || put_frame(fd, 0, 0, text, n);
    if(bad && fd >= 0) shutdown(fd, SHUT_RDWR);
    pthread_mutex_unlock(&g_writing);
    return bad;
}

/* ---------- helper side ---------- */
static int h_fd = -1; static pthread_mutex_t h_writing = PTHREAD_MUTEX_INITIALIZER;
static void (*h_message)(uint32_t, char *, size_t);
static int to_app(uint32_t serial, uint32_t status, const char *text, size_t n){
    if(h_fd < 0) return 1;
    pthread_mutex_lock(&h_writing); int bad = put_frame(h_fd, serial, status, text, n); pthread_mutex_unlock(&h_writing);
    return bad;
}
int moc_ui_answer(uint32_t serial, int refused, const char *text, size_t n){ return to_app(serial, refused ? REFUSAL : ANSWER, text, n); }
void moc_ui_note(const char *what){ to_app(0, NOTE, what, strlen(what)); }
void moc_ui_step(int number, const char *what){ char s[160]; snprintf(s, sizeof s, "%d (%s)", number, what); to_app(0, STEP, s, strlen(s)); }
/* The line closes with the application, unless a program the application started has inherited it: so its process is watched too. */
static void *read_requests(void *argument){
    pid_t parent = (pid_t)(intptr_t)argument; Head h; char *text;
#if defined(__APPLE__)
    int kq = kqueue(); struct kevent e[2], got;
    EV_SET(&e[0], h_fd, EVFILT_READ, EV_ADD, 0, 0, NULL); EV_SET(&e[1], parent, EVFILT_PROC, EV_ADD | EV_ONESHOT, NOTE_EXIT, 0, NULL);
    if(kq < 0 || kevent(kq, &e[0], 1, NULL, 0, NULL)) _exit(4);
    if(kevent(kq, &e[1], 1, NULL, 0, NULL) && errno == ESRCH) _exit(0);
#else
    struct pollfd got = {h_fd, POLLIN, 0};
#endif
    for(;;){
#if defined(__APPLE__)
        int n = kevent(kq, NULL, 0, &got, 1, NULL);
        if(n < 0 && errno == EINTR) continue;
        if(n < 0 || got.filter == EVFILT_PROC) _exit(0);
#else
        int n = poll(&got, 1, 500);
        if(getppid() != parent) _exit(0);
        if(n <= 0) continue;
#endif
        if(!(text = get_frame(h_fd, &h))) _exit(0);                             /* at once, whatever the main thread is doing: the system removes the windows of a process that is gone */
        h_message(h.serial, text, h.length);
    }
    return NULL;
}
int moc_ui_serve(int fd, void (*message)(uint32_t, char *, size_t)){
    pid_t parent = getppid(); pthread_t reader; int type = 0; socklen_t n = sizeof type;
    if(parent <= 1 || getsockopt(fd, SOL_SOCKET, SO_TYPE, &type, &n) || type != SOCK_STREAM) return 1;        /* started by hand */
    prepare(fd); h_fd = fd; h_message = message;
    if(pthread_create(&reader, NULL, read_requests, (void *)(intptr_t)parent)) return 1;
    pthread_detach(reader);
    return 0;
}
