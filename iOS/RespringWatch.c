/* After SpringBoard restarted the phone stays on its lock screen, and no application runs that could change it. With the option on, the application starts a second copy of itself
   with one argument: a small process without any screen that outlives the application, waits for SpringBoard to go away and come back, turns the display on and presses the home button.
   A phone with a passcode only gets its display turned on. Gone after a reboot, until the application is opened again. */
#include "RespringWatch.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif
#if defined(__APPLE__) && TARGET_OS_IPHONE
#include "SystemControl.h"
#include <errno.h>
#include <fcntl.h>
#include <mach-o/dyld.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/event.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/sysctl.h>
#include <time.h>
#include <unistd.h>

extern char **environ;
#ifndef POSIX_SPAWN_SETSID
#define POSIX_SPAWN_SETSID 0x0400
#endif

static int self_path(char *out, uint32_t cap) { return _NSGetExecutablePath(out, &cap); }

/* The lock file lives as long as the helper holds it: "pid\nidentity". The identity changes with every installed version. */
static int identity(char *out, size_t cap) {
    char exe[2048]; struct stat st;
    if (self_path(exe, sizeof exe) || stat(exe, &st)) return 1;
    return snprintf(out, cap, "%s:%lld:%lld", exe, (long long)st.st_mtime, (long long)st.st_size) >= (int)cap;
}
/* pid of the running helper, 0 = none. `same`: it is this version. */
static pid_t holder(const char *lock, int *same) {
    char text[4096], mine[2200]; int fd = open(lock, O_RDONLY | O_CLOEXEC | O_NOFOLLOW); *same = 0;
    if (fd < 0) return 0;
    if (flock(fd, LOCK_EX | LOCK_NB) == 0) { close(fd); return 0; }
    ssize_t n = read(fd, text, sizeof text - 1); close(fd);
    if (n <= 0) return 0;
    text[n] = 0;
    char *id = strchr(text, '\n'); long pid = strtol(text, NULL, 10);
    if (!id || pid <= 1) return 0;
    *same = !identity(mine, sizeof mine) && !strcmp(id + 1, mine);
    return (pid_t)pid;
}

int moc_watch_running(const char *lock) { int same; return holder(lock, &same) > 0; }

int moc_watch_stop(const char *lock) {
    int same; pid_t pid = holder(lock, &same);
    if (pid > 0 && kill(pid, SIGTERM)) return errno;
    for (int i = 0; pid > 0 && i < 40; i++) {
        if (i == 15 && kill(pid, SIGKILL)) return errno;                     /* helpers up to version 0.9 were born with their signals blocked */
        usleep(20000); pid = holder(lock, &same);
    }
    return pid > 0 ? EBUSY : 0;
}

int moc_watch_start(const char *lock) {
    int same; char exe[2048];
    if (holder(lock, &same) > 0) { if (same) return 0; int rc = moc_watch_stop(lock); if (rc) return rc; }
    if (self_path(exe, sizeof exe)) return ENAMETOOLONG;
    posix_spawnattr_t attr; posix_spawn_file_actions_t files;
    if (posix_spawnattr_init(&attr)) return ENOMEM;
    if (posix_spawn_file_actions_init(&files)) { posix_spawnattr_destroy(&attr); return ENOMEM; }
    /* A session of its own: ending the application must not end the helper. */
    /* Started from a dispatch thread, which blocks most signals: the child would inherit that and never hear SIGTERM. */
    sigset_t none, all; sigemptyset(&none); sigfillset(&all); sigdelset(&all, SIGKILL); sigdelset(&all, SIGSTOP);
    posix_spawnattr_setsigmask(&attr, &none); posix_spawnattr_setsigdefault(&attr, &all);
    posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETSID | POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETSIGDEF);
    for (int fd = 0; fd < 3; fd++) posix_spawn_file_actions_addopen(&files, fd, "/dev/null", fd ? O_WRONLY : O_RDONLY, 0);
    char *argv[] = {exe, (char *)MOC_WATCH_ARGUMENT, (char *)lock, NULL}; pid_t pid = 0;
    int rc = posix_spawn(&pid, exe, &files, &attr, argv, environ);
    posix_spawn_file_actions_destroy(&files); posix_spawnattr_destroy(&attr);
    return rc;
}

static pid_t springboard(void) {
    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0}; size_t size = 0; pid_t found = 0;
    if (sysctl(mib, 4, NULL, &size, NULL, 0) || !size) return 0;
    size += size / 4;
    struct kinfo_proc *list = malloc(size);
    if (list && !sysctl(mib, 4, list, &size, NULL, 0))
        for (size_t i = 0; i < size / sizeof *list; i++) if (!strcmp(list[i].kp_proc.p_comm, "SpringBoard") && list[i].kp_proc.p_stat != SZOMB) { found = list[i].kp_proc.p_pid; break; }
    free(list);
    return found;
}
/* Sleeps in the kernel until the process is gone: costs no battery. */
static void wait_exit(pid_t pid) {
    int kq = kqueue(); struct kevent e;
    EV_SET(&e, pid, EVFILT_PROC, EV_ADD | EV_ONESHOT, NOTE_EXIT, 0, NULL);
    if (kq >= 0 && kevent(kq, &e, 1, NULL, 0, NULL) == 0) { while (kevent(kq, NULL, 0, &e, 1, NULL) < 0 && errno == EINTR) {} }
    else while (kill(pid, 0) == 0 || errno == EPERM) sleep(2);
    if (kq >= 0) close(kq);
}
void moc_springboard_exit(void) {
    pid_t pid; while (!(pid = springboard())) sleep(1);
    wait_exit(pid);
    while (!springboard()) usleep(500000);
}
static void leave_lock_screen(void) {
    int free_for = 0;                                                     /* quarter seconds without a lock screen: it can appear a moment after SpringBoard answers */
    for (int i = 0; i < 240 && moc_sys_locked() < 0; i++) usleep(250000);  /* SpringBoard is starting */
    if (moc_sys_locked() < 0) return;
    usleep(1500000);
    for (int i = 0, presses = 0; i < 120 && free_for < 12; i++) {
        int locked = moc_sys_locked();
        if (locked == 1) {
            free_for = 0;
            if (i % 8 == 0) {
                moc_sys_wake();
                if (!moc_sys_passcode() && presses++ < 10 && moc_hid_key2("HOMEBUTTON", 1) == 0) { usleep(60000); moc_hid_key2("HOMEBUTTON", 0); }
            }
            if (i >= 16 && moc_sys_passcode()) return;
        } else free_for++;
        usleep(250000);
    }
}

int moc_watch_main(const char *lock) {
    char mine[2200], exe[2048];
    int fd = open(lock, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (fd < 0 || flock(fd, LOCK_EX | LOCK_NB)) return 1;                  /* another one runs */
    if (self_path(exe, sizeof exe) || identity(mine, sizeof mine) || ftruncate(fd, 0) || dprintf(fd, "%d\n%s", (int)getpid(), mine) < 0) return 1;
    signal(SIGHUP, SIG_IGN); signal(SIGPIPE, SIG_IGN);
    pid_t pid;
    while (!(pid = springboard())) sleep(1);
    wait_exit(pid);
    for (int i = 0; i < 480 && (!(pid = springboard())); i++) usleep(250000);
    if (pid) leave_lock_screen();
    /* Every connection to the old SpringBoard and backboardd is dead: start over as a new process. An application that was removed or updated ends here. */
    char now[2200];
    if (identity(now, sizeof now) || strcmp(now, mine)) return 0;
    char *argv[] = {exe, (char *)MOC_WATCH_ARGUMENT, (char *)lock, NULL};
    execve(exe, argv, environ);
    return 1;
}
#endif
