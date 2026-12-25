/* See Service.h. No Apple framework but what is looked up by name: tests/service.c runs the whole file. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "Service.h"
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <pthread.h>
#include <signal.h>
#include <spawn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#ifdef __APPLE__
#include <mach-o/dyld.h>
#include <sys/event.h>
#include <sys/sysctl.h>
#else
#include <sys/prctl.h>
#endif

extern char **environ;
#ifndef POSIX_SPAWN_SETSID
#define POSIX_SPAWN_SETSID 0x0400
#endif
#ifndef POSIX_SPAWN_CLOEXEC_DEFAULT
#define POSIX_SPAWN_CLOEXEC_DEFAULT 0
#endif
enum { ROOM = 2200 };

static void nap(int ms) { struct timespec t = {ms / 1000, ms % 1000 * 1000000L}; nanosleep(&t, NULL); }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static int self_path(char *out, uint32_t cap) {
#ifdef __APPLE__
    return _NSGetExecutablePath(out, &cap);
#else
    const char *as = getenv("MOC_SERVICE_EXE"); if (as) return snprintf(out, cap, "%s", as) >= (int)cap;
    ssize_t n = readlink("/proc/self/exe", out, cap - 1); if (n <= 0) return 1;
    out[n] = 0; return 0;
#endif
}
/* It changes with every installed version. */
static int identity(char *out, size_t cap) {
    char exe[2048]; struct stat st;
    if (self_path(exe, sizeof exe) || stat(exe, &st)) return 1;
    return snprintf(out, cap, "%s:%lld:%lld:%lld", exe, (long long)st.st_ino, (long long)st.st_mtime, (long long)st.st_size) >= (int)cap;
}
static void lock_path(char *out, const char *dir) { snprintf(out, ROOM, "%s/service.lock", dir); }
/* pid of the keeper, 0 = none. *same: it is this version. */
static pid_t holder(const char *dir, int *same) {
    char p[ROOM], text[ROOM + 32], mine[ROOM]; lock_path(p, dir); *same = 0;
    int fd = open(p, O_RDONLY | O_CLOEXEC | O_NOFOLLOW); if (fd < 0) return 0;
    if (flock(fd, LOCK_SH | LOCK_NB) == 0) { close(fd); return 0; }
    ssize_t n = read(fd, text, sizeof text - 1); close(fd); if (n <= 0) return 0;
    text[n] = 0; char *id = strchr(text, '\n'); long pid = strtol(text, NULL, 10); if (!id || pid <= 1) return 0;
    *same = !identity(mine, sizeof mine) && !strcmp(id + 1, mine);
    return (pid_t)pid;
}
int moc_service_running(const char *dir) { int same; return holder(dir, &same) > 0; }
int moc_service_current(const char *dir) { int same; return holder(dir, &same) > 0 && same; }

static int spawn_self(const char *argument, const char *dir, int session, pid_t *pid) {
    char exe[2048]; if (self_path(exe, sizeof exe)) return ENAMETOOLONG;
    posix_spawnattr_t attr; posix_spawn_file_actions_t files; int rc;
    if ((rc = posix_spawnattr_init(&attr))) return rc;
    if ((rc = posix_spawn_file_actions_init(&files))) { posix_spawnattr_destroy(&attr); return rc; }
    /* A session of its own: ending the application must not end it. Signals as at the start of a program: a dispatch thread blocks most of them. */
    sigset_t none, all; sigemptyset(&none); sigfillset(&all); sigdelset(&all, SIGKILL); sigdelset(&all, SIGSTOP);
    posix_spawnattr_setsigmask(&attr, &none); posix_spawnattr_setsigdefault(&attr, &all);
    posix_spawnattr_setflags(&attr, (short)((session ? POSIX_SPAWN_SETSID : 0) | POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETSIGDEF));
    for (int fd = 0; fd < 3; fd++) posix_spawn_file_actions_addopen(&files, fd, "/dev/null", fd ? O_WRONLY : O_RDONLY, 0);
    char *argv[] = {exe, (char *)argument, (char *)dir, NULL};
    rc = posix_spawn(pid, exe, &files, &attr, argv, environ);
    posix_spawn_file_actions_destroy(&files); posix_spawnattr_destroy(&attr);
    return rc;
}
int moc_service_stop(const char *dir) {
    int same; pid_t pid = holder(dir, &same);
    if (pid > 0 && kill(pid, SIGTERM) && errno != ESRCH) return errno;
    for (int i = 0; pid > 0 && i < 250; i++) {                                /* the service lets go of the screen first, that may take two seconds */
        if (i == 175 && kill(pid, SIGKILL) && errno != ESRCH) return errno;    /* the service follows its keeper by itself */
        nap(20); pid = holder(dir, &same);
    }
    return pid > 0 ? EBUSY : 0;
}
int moc_service_start(const char *dir) {
    int same; pid_t pid = holder(dir, &same);
    if (pid > 0) { if (same) return 0; int rc = moc_service_stop(dir); if (rc) return rc; }
    if (mkdir(dir, 0700) && errno != EEXIST) return errno;
    pid = 0; int rc = spawn_self(MOC_SERVICE_ARGUMENT, dir, 1, &pid); if (rc) return rc;
    for (int i = 0; i < 150; i++) { if (holder(dir, &same) > 0) return 0; int s; if (waitpid(pid, &s, WNOHANG) == pid) return holder(dir, &same) > 0 ? 0 : ECHILD; nap(20); }
    return ETIMEDOUT;
}

/* ---------- the keeper ---------- */
static volatile sig_atomic_t g_child, g_end;
static void on_term(int s) { g_end = 1; if (g_child > 0) kill((pid_t)g_child, s); }
/* The program as it is once nobody writes it any more: an installer takes the old one away, then copies the new one. 0 = it stays away. */
#ifndef MOC_SERVICE_PATIENCE
#define MOC_SERVICE_PATIENCE 40                                                /* seconds */
#endif
static int settled(char *out, size_t cap) {
    char last[ROOM] = ""; int same = 0;
    for (int i = 0; i < MOC_SERVICE_PATIENCE * 2 && !g_end; i++) {
        if (identity(out, cap)) { *last = 0; same = 0; }
        else if (*last && !strcmp(out, last)) { if (++same == 2) return 1; }
        else { snprintf(last, sizeof last, "%s", out); same = 0; }
        nap(500);
    }
    return 0;
}
int moc_service_main(const char *dir) {
    char p[ROOM], mine[ROOM]; lock_path(p, dir);
    int fd = open(p, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (fd < 0) return 1;
    for (int i = 0; flock(fd, LOCK_EX | LOCK_NB); i++) { if (i == 25) return 1; nap(20); }      /* another one runs; holder() of the application has the file for a moment only */
    if (identity(mine, sizeof mine) || ftruncate(fd, 0) || dprintf(fd, "%d\n%s", (int)getpid(), mine) < 0) return 1;
    struct sigaction a; memset(&a, 0, sizeof a); a.sa_handler = on_term; sigemptyset(&a.sa_mask);      /* no SA_RESTART: a wait ends */
    sigaction(SIGTERM, &a, NULL); signal(SIGHUP, SIG_IGN); signal(SIGPIPE, SIG_IGN);
    double first = 0; int broken = 0;
    while (!g_end) {
        pid_t pid = 0; int status = 0, rc = spawn_self(MOC_SERVICE_RUN_ARGUMENT, dir, 0, &pid);
        if (rc) return 1;                                                      /* the program is gone */
        g_child = pid; if (g_end) kill(pid, SIGTERM);
        double begun = now();
        while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
        g_child = 0;
        if (g_end || (WIFEXITED(status) && WEXITSTATUS(status) == MOC_SERVICE_DONE)) return 0;
        char then[ROOM];
        if (identity(then, sizeof then) || strcmp(then, mine)) {
            if (!settled(then, sizeof then)) return 0;                         /* removed */
            if (strcmp(then, mine)) {                                          /* another version: over as that one, the lock goes with this process */
                char exe[2048]; if (self_path(exe, sizeof exe)) return 1;
                char *argv[] = {exe, (char *)MOC_SERVICE_ARGUMENT, (char *)dir, NULL};
                for (int i = 0; i < MOC_SERVICE_PATIENCE && !g_end; i++) { execve(exe, argv, environ); nap(1000); }
                return 1;
            }
        }
        /* It broke. At once the first times; one that breaks again and again must not eat the battery. */
        if (now() - begun > 600) broken = 0;
        if (!broken++) first = begun;
        int wait = broken <= 3 ? 1 : now() - first < 120 ? 10 : 60;
        for (int i = 0; i < wait * 10 && !g_end; i++) nap(100);
    }
    return 0;
}

/* ---------- inside the service ---------- */
#ifdef __APPLE__
static void *follow(void *boss) {
    pid_t pid = (pid_t)(intptr_t)boss; int kq = kqueue(); struct kevent e;
    EV_SET(&e, pid, EVFILT_PROC, EV_ADD | EV_ONESHOT, NOTE_EXIT, 0, NULL);
    if (kq >= 0 && kevent(kq, &e, 1, NULL, 0, NULL) == 0) { while (kevent(kq, NULL, 0, &e, 1, NULL) < 0 && errno == EINTR) {} }
    else while (getppid() == pid) sleep(2);
    kill(getpid(), SIGTERM); sleep(4); _exit(1);
}
#endif
void moc_service_follow(void) {
    pid_t boss = getppid(); if (boss <= 1) _exit(1);
#ifdef __APPLE__
    pthread_t t; if (!pthread_create(&t, NULL, follow, (void *)(intptr_t)boss)) pthread_detach(t);
#else
    prctl(PR_SET_PDEATHSIG, SIGTERM); if (getppid() != boss) _exit(1);
#endif
}
long long moc_service_born(void) {
#ifdef __APPLE__
    struct kinfo_proc k; size_t n = sizeof k; int q[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getppid()}; memset(&k, 0, sizeof k);
    if (!sysctl(q, 4, &k, &n, NULL, 0) && n) return (long long)k.kp_proc.p_starttime.tv_sec * 100000 + getppid();
#endif
    return getppid();
}
static char g_born[ROOM];
__attribute__((constructor)) static void born(void) { if (identity(g_born, sizeof g_born)) *g_born = 0; }
int moc_service_era(char *out, size_t cap) {
    char boot[80] = "";
#ifdef __APPLE__
    size_t n = sizeof boot - 1;                                               /* a text of its own for every start of the device; the second of the start moves when the clock is set */
    if (sysctlbyname("kern.bootsessionuuid", boot, &n, NULL, 0) || n >= sizeof boot) *boot = 0; else boot[n] = 0;
    if (!*boot) { struct timeval t = {0, 0}; int q[2] = {CTL_KERN, KERN_BOOTTIME}; n = sizeof t; if (!sysctl(q, 2, &t, &n, NULL, 0) && t.tv_sec > 0) snprintf(boot, sizeof boot, "t%lld", (long long)t.tv_sec); }
#else
    const char *as = getenv("MOC_SERVICE_BOOT");
    if (as) snprintf(boot, sizeof boot, "%s", as);
    else { FILE *f = fopen("/proc/sys/kernel/random/boot_id", "r"); if (f) { if (!fgets(boot, sizeof boot, f)) *boot = 0; fclose(f); boot[strcspn(boot, "\n")] = 0; } }
#endif
    if (!cap) return 1;
    if (!*boot || !*g_born || snprintf(out, cap, "%s|%s", boot, g_born) >= (int)cap) { *out = 0; return 1; }
    return 0;
}
int moc_service_replaced(void) {
    char exe[2048], then[ROOM]; struct stat st;
    if (self_path(exe, sizeof exe)) return 0;
    if (stat(exe, &st)) return errno == ENOENT || errno == ENOTDIR ? 2 : 0;
    return *g_born && !identity(then, sizeof then) && strcmp(then, g_born);
}
void moc_service_stay(void) {
#ifdef __APPLE__
    int (*control)(uint32_t, int32_t, uint32_t, void *, size_t); *(void **)&control = dlsym(RTLD_DEFAULT, "memorystatus_control"); if (!control) return;
    uint64_t all = 0; size_t n = sizeof all; sysctlbyname("hw.memsize", &all, &n, NULL, 0); int32_t mb = all ? (int32_t)(all >> 20) : 4096;
    struct { int32_t active; uint32_t active_fatal; int32_t inactive; uint32_t inactive_fatal; } limit = {mb, 0, mb, 0};     /* command 7: limits, as bypass_jetsam (CompatSystem.c) */
    struct { int32_t priority; uint64_t user_data; } rank = {10, 0};                                                          /* command 2: rank; 10 = an application in front */
    control(7, getpid(), 0, &limit, sizeof limit); control(2, getpid(), 0, &rank, sizeof rank);
#endif
}
void moc_service_awake(int on) {
#ifdef __APPLE__
    typedef const void *Ref; static uint32_t held; static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
    void *kit = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY), *cf = dlopen("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation", RTLD_LAZY); if (!kit || !cf) return;
    int (*create)(Ref, uint32_t, Ref, uint32_t *) = NULL, (*release)(uint32_t) = NULL; Ref (*text)(Ref, const char *, uint32_t) = NULL; void (*drop)(Ref) = NULL;
    *(void **)&create = dlsym(kit, "IOPMAssertionCreateWithName"); *(void **)&release = dlsym(kit, "IOPMAssertionRelease");
    *(void **)&text = dlsym(cf, "CFStringCreateWithCString"); *(void **)&drop = dlsym(cf, "CFRelease"); if (!create || !release || !text || !drop) return;
    pthread_mutex_lock(&m);
    if (on && !held) {
        Ref kind = text(NULL, "NoIdleSleepAssertion", 0x08000100), name = text(NULL, "XtouchPR", 0x08000100);
        if (kind && name && create(kind, 255, name, &held)) held = 0;
        if (kind) drop(kind);
        if (name) drop(name);
    } else if (!on && held) { release(held); held = 0; }
    pthread_mutex_unlock(&m);
#else
    (void)on;
#endif
}
