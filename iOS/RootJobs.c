/* Jobs: programs that keep running without the application, started again when they end. launchd takes jobs from system programs only (TrollStore: "spawning a launch daemon would need
   CS_PLATFORMIZED"), so each job gets a small process of this program (`--root-job <label>`) in a session of its own: it starts the program, waits for its end in the kernel and starts it again.
   Gone after a restart of the device, as every process; XtouchPR starts the scripts of the folder "daemons" again when it opens.
   Files of a job, in a folder only root can open: <label>.json the request, <label>.lock "pid\nboot session" of the process that keeps it (locked while it lives), <label>.state how it goes. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "RootSystem.h"
#include "MiniJson.h"
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#ifdef __APPLE__
#include <sys/sysctl.h>
#endif

enum { LABEL_MAX = 200, PATH_ROOM = 1024, THROTTLE = 10 };                        /* seconds between two starts, as launchd */

/* The folder of the files. It has to be one that nobody but root can change, and where a file can really be made: some jailbreaks (RootHide) hide the home folder of root from every program, also
   from root, and let folders but no files be made in most places of the system ("Read-only file system"). So each place is tried with a file; the first that takes it stays for the run. */
static int make_folders(const char *path) {
    char p[PATH_ROOM]; snprintf(p, sizeof p, "%s", path);
    for (char *s = p + 1;; s++) if (*s == '/' || !*s) { char c = *s; *s = 0; if (mkdir(p, 0700) && access(p, F_OK)) return errno; if (!c) return 0; *s = c; }
}
static int takes_files(const char *path) {                                       /* 0, or errno */
    char p[PATH_ROOM]; snprintf(p, sizeof p, "%s/.try%ld", path, (long)getpid()); int fd = open(p, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC | O_NOFOLLOW, 0600); if (fd < 0) return errno;
    close(fd); unlink(p); return 0;
}
static const char *folder_for(int making, int *error) {
    static const char *const places[] = {"/private/var/root/Library/XtouchPR/jobs", "/private/var/db/XtouchPR/jobs", "/private/var/containers/XtouchPR/jobs"}; enum { PLACES = sizeof places / sizeof *places };
    static char found[PATH_ROOM]; const char *all[PLACES]; int e = ENOENT, n = 0; if (*found) { if (making && error) *error = make_folders(found); return found; }
#ifdef MOC_ROOT_TEST
    static char list[4 * PATH_ROOM]; if (getenv("MOC_JOBS_DIR")) { snprintf(list, sizeof list, "%s", getenv("MOC_JOBS_DIR")); for (char *at = list, *one; n < PLACES && (one = strsep(&at, ":"));) all[n++] = one; }
#endif
    if (!n) for (; n < PLACES; n++) all[n] = places[n];
    for (int pass = 0; pass <= making; pass++) for (int i = 0; i < n; i++) {     /* a folder that is there and works comes first: every process of a job comes to the same one */
        int here = !access(all[i], F_OK); if (!here && (!pass || (e = make_folders(all[i])))) continue;
        if (!(e = takes_files(all[i]))) { snprintf(found, sizeof found, "%s", all[i]); return found; }
        if (pass) { char up[PATH_ROOM]; snprintf(up, sizeof up, "%s", all[i]); if (!rmdir(up)) { *strrchr(up, '/') = 0; rmdir(up); } }          /* only when empty */
    }
    if (error) *error = e;
    return all[n - 1];
}
static const char *folder(void) { return folder_for(0, NULL); }
static int make_folder(void) { int e = 0; folder_for(1, &e); return e; }
static int label_ok(const char *s) {
    size_t n = s ? strlen(s) : 0; if (!n || n > LABEL_MAX || *s == '.') return 0;
    for (; *s; s++) if (!strchr("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-%", *s)) return 0;
    return 1;
}
static void path_of(char *out, const char *label, const char *kind) { snprintf(out, PATH_ROOM, "%s/%s.%s", folder(), label, kind); }
static void nap(int ms) { struct timespec t = {ms / 1000, ms % 1000 * 1000000L}; nanosleep(&t, NULL); }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static void boot_session(char *out, size_t cap) {
    *out = 0;
#ifdef __APPLE__
    size_t n = cap; if (sysctlbyname("kern.bootsessionuuid", out, &n, NULL, 0)) *out = 0;
#else
    int fd = open("/proc/sys/kernel/random/boot_id", O_RDONLY | O_CLOEXEC); ssize_t n = fd < 0 ? -1 : read(fd, out, cap - 1); if (fd >= 0) close(fd); out[n > 0 ? n : 0] = 0; out[strcspn(out, "\n")] = 0;
#endif
}
static char *read_file(const char *path) {
    int fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW); struct stat st; if (fd < 0) return NULL;
    char *s = !fstat(fd, &st) && st.st_size < 1 << 22 ? malloc((size_t)st.st_size + 1) : NULL; size_t n = 0;
    while (s && n < (size_t)st.st_size) { ssize_t k = read(fd, s + n, (size_t)st.st_size - n); if (k <= 0) break; n += (size_t)k; }
    if (s) s[n] = 0;
    close(fd); return s;
}
static int write_file(const char *path, const char *s) {                          /* whole or not at all */
    char tmp[PATH_ROOM + 8]; snprintf(tmp, sizeof tmp, "%s.new", path); int e = 0, fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC | O_NOFOLLOW, 0600); if (fd < 0) return errno;
    for (size_t n = strlen(s), i = 0; i < n && !e;) { ssize_t k = write(fd, s + i, n - i); if (k > 0) i += (size_t)k; else if (errno != EINTR) e = errno ? errno : EIO; }
    if (close(fd) && !e) e = errno;
    if (!e && rename(tmp, path)) e = errno;
    if (e) unlink(tmp);
    return e;
}
/* The process that keeps the job, 0 = none. *stale: its files are from before the last restart of the device. */
static pid_t keeper(const char *label, int *stale) {
    char p[PATH_ROOM], b[256], boot[128]; path_of(p, label, "lock"); if (stale) *stale = 0;
    int fd = open(p, O_RDONLY | O_CLOEXEC | O_NOFOLLOW); if (fd < 0) return 0;
    int free_ = flock(fd, LOCK_SH | LOCK_NB) == 0; ssize_t n = read(fd, b, sizeof b - 1); close(fd); b[n > 0 ? n : 0] = 0;
    char *line = strchr(b, '\n'); long pid = strtol(b, NULL, 10); boot_session(boot, sizeof boot);
    if (stale && line && *boot && strcmp(line + 1, boot)) *stale = 1;
    return free_ || pid <= 1 ? 0 : (pid_t)pid;
}
static void forget(const char *label) { static const char *const kinds[] = {"json", "state", "lock"}; for (int i = 0; i < 3; i++) { char p[PATH_ROOM]; path_of(p, label, kinds[i]); unlink(p); } }
static int stop_job(const char *label) {                                          /* 0, or errno */
    pid_t pid = keeper(label, NULL), last = pid; if (!pid) return 0;
    if (kill(pid, SIGTERM) && errno != ESRCH) return errno;
    for (int i = 0; i < 300 && pid; i++) { nap(20); pid = keeper(label, NULL); }
    if (!pid) return 0;
    char p[PATH_ROOM]; path_of(p, label, "state"); char *s = read_file(p); pid_t child = (pid_t)mj_number(s, "pid", 0); free(s);
    kill(last, SIGKILL); if (child > 1) kill(-child, SIGKILL);
    for (int i = 0; i < 50 && pid; i++) { nap(20); pid = keeper(label, NULL); }
    return pid ? EBUSY : 0;
}

/* ---- requests ---- */
/* {label, argv: ["@self" or a path, …], env, cwd, stdout, stderr, keep: "always" (default) | "failure" | "never", throttle: seconds, replace} -> {label, supervisor, pid} */
int moc_job_submit(const char *json, char **out) {
    char *label = mj_text(json, "label"), **argv = mj_list(json, "argv", 0), *keep = mj_text(json, "keep"), exe[PATH_ROOM], p[PATH_ROOM], *state = NULL; int e = 0; pid_t pid = 0;
    if (!label_ok(label)) { e = moc_rs_fail(out, EINVAL, "label", "1 to 200 letters, digits, '.', '_', '-', '%', not starting with '.'"); goto end; }
    if (!argv || !*argv) { e = moc_rs_fail(out, EINVAL, "argv", "a list of texts expected, the program first"); goto end; }
    if (strcmp(*argv, "@self") && **argv != '/') { e = moc_rs_fail(out, EINVAL, "argv", "the program needs its complete path"); goto end; }
    if (strcmp(*argv, "@self") && access(*argv, X_OK)) { e = moc_rs_fail(out, errno, *argv, NULL); goto end; }
    if (keep && strcmp(keep, "always") && strcmp(keep, "failure") && strcmp(keep, "never")) { e = moc_rs_fail(out, EINVAL, "keep", "\"always\", \"failure\" or \"never\" expected"); goto end; }
    if ((e = make_folder())) { e = moc_rs_fail(out, e, folder(), NULL); goto end; }
    if (keeper(label, NULL)) {
        if (!mj_true(json, "replace")) { e = moc_rs_fail(out, EEXIST, label, "a job with this name is running"); goto end; }
        if ((e = stop_job(label))) { e = moc_rs_fail(out, e, "stop the running job", NULL); goto end; }
    }
    forget(label); path_of(p, label, "json");
    if ((e = write_file(p, json))) { e = moc_rs_fail(out, e, p, NULL); goto end; }
    if ((e = moc_rs_self(exe, sizeof exe))) { e = moc_rs_fail(out, e, "own path", NULL); goto end; }
    char *const args[] = {exe, (char *)MOC_JOB_ARGUMENT, label, NULL}; const int none[3] = {-1, -1, -1};
    if ((e = moc_rs_spawn(args, NULL, "/", none, 0, &pid))) { forget(label); e = moc_rs_fail(out, e, "posix_spawn", NULL); goto end; }
    moc_rs_reap(pid); path_of(p, label, "state");
    /* It writes its state as soon as the program was started or could not be. */
    for (int i = 0; i < 250 && !(state = read_file(p)); i++) nap(20);
    int bad = state ? (int)mj_number(state, "error", 0) : ETIMEDOUT;
    if (bad) { stop_job(label); forget(label); e = moc_rs_fail(out, bad, state ? *argv : "the job's process did not answer", NULL); goto end; }
    MjText t = {0}; mj_set(&t, "label", label); mj_int(&t, "supervisor", pid); mj_int(&t, "pid", (long long)mj_number(state, "last", 0)); *out = mj_end(&t);
end:
    free(state); free(label); free(keep); mj_free(argv); return e;
}
int moc_job_remove(const char *json, char **out) {
    char *label = mj_text(json, "label"), p[PATH_ROOM]; int e;
    if (!label_ok(label)) { free(label); return moc_rs_fail(out, EINVAL, "label", "missing or not a job name"); }
    path_of(p, label, "json"); int known = access(p, F_OK) == 0, stale = 0; keeper(label, &stale);
    if (!known || (stale && !keeper(label, NULL))) { if (known) forget(label); e = moc_rs_fail(out, ESRCH, label, "no such job"); }
    else if ((e = stop_job(label))) e = moc_rs_fail(out, e, label, NULL);
    else forget(label);
    free(label); return e;
}
static void describe(MjText *t, const char *label) {
    char p[PATH_ROOM]; pid_t boss = keeper(label, NULL); path_of(p, label, "json"); char *job = read_file(p); path_of(p, label, "state"); char *state = read_file(p);
    MjText o = {0}; mj_set(&o, "label", label); mj_int(&o, "supervisor", boss); mj_int(&o, "pid", boss ? (long long)mj_number(state, "pid", 0) : 0); mj_int(&o, "starts", (long long)mj_number(state, "starts", 0));
    if (state && mj_find(state, "status")) mj_int(&o, "status", (long long)mj_number(state, "status", 0));
    char *keep = mj_text(job, "keep"); mj_set(&o, "keep", keep ? keep : "always"); free(keep);
    const char *argv = mj_find(job, "argv"), *end = argv ? mj_skip(argv, 0) : NULL; if (end) { mj_key(&o, "argv"); mj_put(&o, argv, (size_t)(end - argv)); }
    char *one = mj_end(&o); if (one) mj_puts(t, one); else t->bad = 1;
    free(one); free(job); free(state);
}
/* {label?} -> {jobs: [{label, supervisor, pid, starts, status: exit code or -signal of the last end, keep, argv}]} */
int moc_job_list(const char *json, char **out) {
    char *only = mj_text(json, "label"); DIR *d = opendir(folder()); MjText t = {0}; mj_key(&t, "jobs"); mj_puts(&t, "[");
    for (struct dirent *e; d && (e = readdir(d));) {
        size_t n = strlen(e->d_name); if (n < 6 || strcmp(e->d_name + n - 5, ".json")) continue;
        char label[LABEL_MAX + 8]; if (n - 5 > LABEL_MAX) continue;
        memcpy(label, e->d_name, n - 5); label[n - 5] = 0; if (!label_ok(label) || (only && strcmp(only, label))) continue;
        int stale; if (!keeper(label, &stale) && stale) { forget(label); continue; }
        if (t.s[t.n - 1] != '[') mj_puts(&t, ",");
        describe(&t, label);
    }
    if (d) closedir(d);
    mj_puts(&t, "]"); free(only); *out = mj_end(&t); return *out ? 0 : ENOMEM;
}

/* ---- the process that keeps one job ---- */
static struct { char label[LABEL_MAX + 1]; int starts, error, status, ended; pid_t pid, last; } job;
static void tell(void) {
    char p[PATH_ROOM]; MjText t = {0}; path_of(p, job.label, "state");
    mj_int(&t, "pid", job.pid); mj_int(&t, "last", job.last); mj_int(&t, "starts", job.starts); mj_int(&t, "error", job.error); if (job.ended) mj_int(&t, "status", job.status);
    char *s = mj_end(&t); if (s) write_file(p, s);
    free(s);
}
static int asked_to_stop(void) { sigset_t s; sigpending(&s); return sigismember(&s, SIGTERM) == 1; }
static int log_file(const char *path) {                                           /* appended; belongs to "mobile" as the other logs; starts again when it has grown */
    struct stat st; if (!path) return -1;
    int fd = open(path, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC | O_NOCTTY, 0644); if (fd < 0) return -1;
    if (!fstat(fd, &st) && S_ISREG(st.st_mode)) { if (st.st_size > 4 << 20 && ftruncate(fd, 0)) { /* goes on in the long file */ } if (geteuid() == 0 && st.st_uid == 0 && fchown(fd, 501, 501)) { /* stays root's */ } }
    return fd;
}
/* 1 = ended by itself; 0 = the job is to stop, the program and what it started are gone */
static int wait_end(sigset_t *set) {
    int s = 0, sig = 0;
    for (;;) {
        pid_t r = waitpid(job.pid, &s, WNOHANG);
        if (r == job.pid || (r < 0 && errno == ECHILD)) { job.ended = 1; job.status = WIFSIGNALED(s) ? -WTERMSIG(s) : WEXITSTATUS(s); return 1; }
        if (sigwait(set, &sig)) continue;
        if (sig == SIGTERM) break;
    }
    kill(-job.pid, SIGTERM);
    for (int i = 0; i < 150; i++) { if (waitpid(job.pid, &s, WNOHANG) == job.pid) break; nap(20); }
    kill(-job.pid, SIGKILL); waitpid(job.pid, &s, 0); return 0;
}
static void nothing(int s) { (void)s; }
int moc_job_main(const char *label) {
    char p[PATH_ROOM], text[256], self[PATH_ROOM]; if (!label_ok(label)) return EINVAL;
    snprintf(job.label, sizeof job.label, "%s", label); umask(022);
    path_of(p, label, "lock"); int lock = open(p, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0600); if (lock < 0) return errno;
    for (int i = 0; flock(lock, LOCK_EX | LOCK_NB); i++) { if (i == 25) return EEXIST; nap(20); }      /* somebody who only looks holds it for a moment */
    snprintf(text, sizeof text, "%d\n", (int)getpid()); size_t n = strlen(text); boot_session(text + n, sizeof text - n);
    if (ftruncate(lock, 0) || write(lock, text, strlen(text)) < 0) return errno;
    sigset_t set; sigemptyset(&set); sigaddset(&set, SIGTERM); sigaddset(&set, SIGCHLD); sigprocmask(SIG_BLOCK, &set, NULL); signal(SIGHUP, SIG_IGN); signal(SIGPIPE, SIG_IGN); signal(SIGCHLD, nothing);      /* Darwin forgets a blocked signal whose action is to be ignored */
    path_of(p, label, "json"); char *json = read_file(p), **argv = mj_list(json, "argv", 0), **env = mj_list(json, "env", 1), *cwd = mj_text(json, "cwd"), *out = mj_text(json, "stdout"), *err = mj_text(json, "stderr"), *keep = mj_text(json, "keep");
    double pause = mj_number(json, "throttle", THROTTLE); if (!(pause >= 1)) pause = 1;
#ifdef MOC_ROOT_TEST
    if (getenv("MOC_JOBS_FAST")) pause = 0.1;
#endif
    double wait = pause; int engine = argv && *argv && !strcmp(*argv, "@self");
    if (!argv || !*argv) { job.error = EINVAL; tell(); return EINVAL; }
    if (!strcmp(*argv, "@self")) { if ((job.error = moc_rs_self(self, sizeof self))) { tell(); return job.error; } free(*argv); *argv = strdup(self); }
    for (;;) {
        double from = now(); int fds[3] = {-1, log_file(out), -1}; fds[2] = err && out && !strcmp(err, out) ? fds[1] : log_file(err);
        job.pid = 0; job.error = moc_rs_spawn(argv, env, cwd, fds, 0, &job.pid);
        if (fds[2] >= 0 && fds[2] != fds[1]) close(fds[2]);
        if (fds[1] >= 0) close(fds[1]);
        if (job.error) { tell(); return job.error; }                              /* the program is gone: nothing to keep */
        job.starts++; job.last = job.pid; tell();
        int ended = wait_end(&set); job.pid = 0; tell(); if (!ended) return 0;
        if (keep && (!strcmp(keep, "never") || (!strcmp(keep, "failure") && !job.status))) return 0;
        if (engine && job.status == MOC_ENGINE_NO_LICENCE) return 0;
        wait = job.status && now() - from < 60 ? wait : pause;                    /* one that fails again and again is tried less and less often */
        while (now() - from < wait) { if (asked_to_stop()) return 0; nap(pause < 1 ? 10 : 250); }
        if (job.status && wait < 300) wait = wait * 2 < 300 ? wait * 2 : 300;
        if (asked_to_stop()) return 0;
    }
}
