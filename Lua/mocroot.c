/* The system calls of scripts: mapped paths, and the root helper for what the app is refused. See mocpath.h and mocroot.h. NOT original Lua code. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <dlfcn.h>
#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <signal.h>
#include <string.h>
#include <sys/param.h>
#include <sys/resource.h>
#include <time.h>
#ifdef __APPLE__
extern ssize_t listxattr(const char *path, char *list, size_t size, int options);       /* <sys/xattr.h>, declared here: the header set used to check this file lacks it */
extern int removexattr(const char *path, const char *name, int options);
extern ssize_t getxattr(const char *path, const char *name, void *value, size_t size, uint32_t position, int options);
extern int setxattr(const char *path, const char *name, const void *value, size_t size, uint32_t position, int options);
#define XA_LIST(p, b, n) listxattr(p, b, n, 1)               /* XATTR_NOFOLLOW */
#define XA_REMOVE(p, k) removexattr(p, k, 1)
#else
#include <sys/xattr.h>
#define XA_LIST(p, b, n) llistxattr(p, b, n)
#define XA_REMOVE(p, k) lremovexattr(p, k)
#endif
#ifdef __APPLE__
#include <sys/attr.h>
#include <sys/sysctl.h>
#endif
#include "mocpath.h"
#include "mocroot.h"
/* This file calls the system itself. */
#undef stat
#undef lstat
#undef statvfs
#undef access
#undef opendir
#undef mkdir
#undef mkfifo
#undef rmdir
#undef remove
#undef unlink
#undef rename
#undef link
#undef symlink
#undef utime
#undef chown
#undef lchown
#undef chmod
#undef lchmod
#undef truncate
#undef readlink
#undef realpath
#undef glob
#undef chdir
#undef getcwd
#undef mkstemp
#undef mkdtemp
#undef fchmod
#undef fchown
#undef open
#undef fopen

/* ---------- the helper ---------- */
static _Thread_local int t_app;
int moc_root_as_app(int on) { int old = t_app; t_app = on; return old; }
static int usable(void) { return moc_root_do && !t_app; }
#ifdef __APPLE__
static int run_as(posix_spawnattr_t *at, uid_t id) {         /* needs com.apple.private.persona-mgmt; the system refuses it otherwise */
    int (*sp)(posix_spawnattr_t *, uid_t, uint32_t), (*su)(posix_spawnattr_t *, uid_t), (*sg)(posix_spawnattr_t *, uid_t);
    *(void **)&sp = dlsym(RTLD_DEFAULT, "posix_spawnattr_set_persona_np"); *(void **)&su = dlsym(RTLD_DEFAULT, "posix_spawnattr_set_persona_uid_np"); *(void **)&sg = dlsym(RTLD_DEFAULT, "posix_spawnattr_set_persona_gid_np");
    if (!sp || !su || !sg) return ENOTSUP;
    int e = sp(at, 99, 1); if (!e) e = su(at, id); if (!e) e = sg(at, id);
    return e;
}
int moc_root_attributes(posix_spawnattr_t *at) { return geteuid() == 0 ? 0 : run_as(at, 0); }
int moc_mobile_attributes(posix_spawnattr_t *at) { return getuid() == 0 ? run_as(at, 501) : 0; }
#else
int moc_root_attributes(posix_spawnattr_t *at) { (void)at; return geteuid() == 0 ? 0 : EPERM; }
int moc_mobile_attributes(posix_spawnattr_t *at) { (void)at; return 0; }
#endif

/* EROFS too: iOS says "read-only file system" to the application for every folder it may not write to (/var/log), not only for the volume that is read only. There the helper gets the same answer. */
#define NOT_ME(e) ((e) == EACCES || (e) == EPERM || (e) == EROFS)
static int refused(void) { return NOT_ME(errno); }

/* Folders that did not let the app in: for a second the helper is asked at once. Only "no way in" is remembered, because then the app gets nothing below; a folder that merely refuses new entries
   may hold files the app can change itself. One memory per thread. */
enum { MEMORY = 8 };
static _Thread_local struct { char path[512]; size_t n; double until; int shut; } t_mem[MEMORY];
static _Thread_local int t_shut, t_next;
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static size_t folder_of(const char *p) { const char *s = strrchr(p, '/'); return !s ? 0 : s == p ? 1 : (size_t)(s - p); }
static int remembered(const char *p, size_t n) { for (int i = 0; i < MEMORY; i++) if (t_mem[i].n == n && !memcmp(t_mem[i].path, p, n)) return i; return -1; }
static void forget(void) { memset(t_mem, 0, sizeof t_mem); t_shut = 0; }
static int shut_out(const char *p) {                         /* 1: ask the helper first */
    if (!t_shut || !p || *p != '/' || !usable()) return 0;
    size_t n = folder_of(p); int i = n ? remembered(p, n) : -1;
    if (i < 0 || !t_mem[i].shut) return 0;
    if (now() > t_mem[i].until) { t_mem[i].n = 0; t_mem[i].shut = 0; t_shut--; return 0; }
    errno = EACCES; return 1;
}
static void remember(const char *p) {                        /* the helper has just been needed for p */
    size_t n = folder_of(p); if (!n || n >= sizeof t_mem[0].path) return;
    int i = remembered(p, n); double t = now(); if (i >= 0 && t <= t_mem[i].until) return;
    if (i < 0) i = t_next++ % MEMORY;
    char in[516]; struct stat s; memcpy(in, p, n); memcpy(in + n, "/.", 3);                          /* found only by whoever may enter */
    t_shut -= t_mem[i].shut; t_mem[i].shut = stat(in, &s) && errno == EACCES; t_shut += t_mem[i].shut;
    memcpy(t_mem[i].path, p, n); t_mem[i].n = n; t_mem[i].until = t + 1;
}

/* 0 = the helper has answered: result in q->r, errno set. Otherwise errno is what it was. */
static int ask(MocRootRequest *q) {
    int e = errno; char full[2][MOC_PATH_MAX]; const char **in[2] = {&q->p, &q->q};
    if (!usable()) return -1;
    for (int i = 0; i < (q->op == MR_SYMLINK || q->op == MR_MARK ? 1 : 2); i++) if (*in[i] && **in[i] != '/') {
        if (!**in[i]) { errno = ENOENT; q->r = -1; return 0; }
        size_t n; if (!getcwd(full[i], MOC_PATH_MAX) || (n = strlen(full[i])) + strlen(*in[i]) + 2 > MOC_PATH_MAX) { errno = e; return -1; }
        if (n > 1) full[i][n++] = '/';
        strcpy(full[i] + n, *in[i]); *in[i] = full[i];
    }
    if (moc_root_do(q)) { forget(); errno = e; return -1; }
    if (q->p) remember(q->p);
    errno = e; if (q->r != -1) return 0;
    errno = q->e; return 0;
}
static mode_t mask(void) { mode_t m = umask(022); umask(m); return m; }
static int again(int op, const char *p, int64_t a, int64_t b) {
    MocRootRequest q = {.op = op, .p = p, .a = a, .b = b};
    if (ask(&q)) return -1;
    if (op == MR_CHMOD || op == MR_LCHMOD || op == MR_CHOWN || op == MR_LCHOWN) forget();             /* it may let the app in now */
    return (int)q.r;
}
static int again2(int op, const char *p, const char *to) { MocRootRequest q = {.op = op, .p = p, .q = to}; if (ask(&q)) return -1; if (op == MR_RENAME) forget(); return (int)q.r; }
static int again_out(int op, const char *p, void *out, size_t room) { MocRootRequest q = {.op = op, .p = p, .out = out, .room = room, .exact = 1}; return ask(&q) ? -1 : (int)q.r; }
static ssize_t again_text(int op, const char *p, char *out, size_t room) { MocRootRequest q = {.op = op, .p = p, .out = out, .room = room}; return ask(&q) || q.r == -1 ? -1 : (ssize_t)q.n; }
static int again_open(const char *p, int flags, mode_t mode) { MocRootRequest q = {.op = MR_OPEN, .p = p, .a = flags, .b = flags & O_CREAT ? mode & ~mask() : 0}; return ask(&q) || q.r == -1 ? -1 : q.fd; }
#define TRY(p, call, then) do { MOC_P1(p); if (!shut_out(p)) { int r = (call); if (r != -1 || !refused()) return r; } return (then); } while (0)
#define TRY2(p, q, where, call, then) do { MOC_P2(p, q); if (!shut_out(where)) { int r = (call); if (r != -1 || !refused()) return r; } return (then); } while (0)

/* ---------- one call ---------- */
int mp_stat(const char *p, struct stat *s) { TRY(p, stat(p, s), again_out(MR_STAT, p, s, sizeof *s)); }
int mp_lstat(const char *p, struct stat *s) { TRY(p, lstat(p, s), again_out(MR_LSTAT, p, s, sizeof *s)); }
int mp_statvfs(const char *p, struct statvfs *s) { TRY(p, statvfs(p, s), again_out(MR_STATVFS, p, s, sizeof *s)); }
int mp_access(const char *p, int m) { TRY(p, access(p, m), again(MR_ACCESS, p, m, 0)); }
int mp_mkdir(const char *p, mode_t m) { TRY(p, mkdir(p, m), again(MR_MKDIR, p, m & ~mask(), 0)); }
int mp_mkfifo(const char *p, mode_t m) { TRY(p, mkfifo(p, m), again(MR_MKFIFO, p, m & ~mask(), 0)); }
int mp_rmdir(const char *p) { TRY(p, rmdir(p), again(MR_RMDIR, p, 0, 0)); }
int mp_remove(const char *p) { TRY(p, remove(p), again(MR_REMOVE, p, 0, 0)); }
int mp_unlink(const char *p) { TRY(p, unlink(p), again(MR_UNLINK, p, 0, 0)); }
int mp_rename(const char *p, const char *q) { TRY2(p, q, p, rename(p, q), again2(MR_RENAME, p, q)); }
int mp_link(const char *p, const char *q) { TRY2(p, q, q, link(p, q), again2(MR_LINK, p, q)); }
int mp_symlink(const char *p, const char *q) {
    char a[MOC_PATH_MAX]; if (p && *p == '/') p = moc_path_map(p, a);       /* a relative text stays as it is */
    MOC_P1(q);
    if (!shut_out(q)) { int r = symlink(p, q); if (r != -1 || !refused()) return r; }
    return again2(MR_SYMLINK, q, p);
}
int mp_utime(const char *p, const struct utimbuf *t) { TRY(p, utime(p, t), again(MR_UTIME, p, t ? (int64_t)t->actime : INT64_MIN, t ? (int64_t)t->modtime : 0)); }
int mp_chown(const char *p, uid_t u, gid_t g) { TRY(p, chown(p, u, g), again(MR_CHOWN, p, u, g)); }
int mp_lchown(const char *p, uid_t u, gid_t g) { TRY(p, lchown(p, u, g), again(MR_LCHOWN, p, u, g)); }
int mp_chmod(const char *p, mode_t m) { TRY(p, chmod(p, m), again(MR_CHMOD, p, m, 0)); }
#ifdef __APPLE__
int mp_lchmod(const char *p, mode_t m) { TRY(p, lchmod(p, m), again(MR_LCHMOD, p, m, 0)); }
#endif
int mp_truncate(const char *p, off_t n) { TRY(p, truncate(p, n), again(MR_TRUNCATE, p, n, 0)); }
static int open_once(const char *p, int f, mode_t m) { TRY(p, open(p, f, m), again_open(p, f, m)); }
/* iOS says "read-only file system" for any name it cannot write to, also when a folder of it does not exist: then that is the reason, as in the original. */
static void why_read_only(const char *p, int create) {
    if (errno != EROFS) return;
    struct stat s; char up[MOC_PATH_MAX]; const char *end = strrchr(p, '/');
    if (mp_stat(p, &s) == 0) { errno = EROFS; return; }
    if (errno == ENOTDIR || !create || !end || end == p || (size_t)(end - p) >= sizeof up) { if (create && errno != ENOTDIR) errno = EROFS; return; }
    memcpy(up, p, (size_t)(end - p)); up[end - p] = 0; if (mp_stat(up, &s) == 0) errno = EROFS;
}
int mp_open(const char *p, int f, mode_t m) { int r = open_once(p, f, m); if (r == -1) why_read_only(p, f & O_CREAT); return r; }
ssize_t mp_readlink(const char *p, char *b, size_t n) {
    MOC_P1(p); if (!shut_out(p)) { ssize_t r = readlink(p, b, n); if (r != -1 || !refused()) return r; }
    return again_text(MR_READLINK, p, b, n);
}
#ifdef __APPLE__
/* The whole name in one question to the system. realpath() asks about every folder on the way: 600 microseconds for the application against 50 (measured 25 Dec 2026; the same answers for 31 kinds of
   names: links, two names of one file, "..", other spellings of an accent). NULL: nothing there, or the disk does not tell: then realpath() decides and gives the reason. */
static char *whole_name(const char *p, char *b) {
    struct attrlist a = {.bitmapcount = ATTR_BIT_MAP_COUNT, .commonattr = ATTR_CMN_FULLPATH}; struct { uint32_t size; attrreference_t at; char text[MOC_PATH_MAX]; } r;
    if (getattrlist(p, &a, &r, sizeof r, 0)) return NULL;
    const char *s = (const char *)&r.at + r.at.attr_dataoffset, *end = (const char *)&r + sizeof r; if (s < r.text || s >= end || *s != '/') return NULL;
    size_t n = strnlen(s, (size_t)(end - s)); if (n >= PATH_MAX) return NULL;
    if (!b) return strndup(s, n);
    memcpy(b, s, n); b[n] = 0; return b;
}
#endif
char *mp_realpath(const char *p, char *b) {
    MOC_P1(p); if (!shut_out(p)) {
#ifdef __APPLE__
        char *w = whole_name(p, b); if (w) return w;
#endif
        char *r = realpath(p, b); if (r || !refused()) return r; }
    char t[MOC_PATH_MAX]; ssize_t n = again_text(MR_REALPATH, p, t, sizeof t - 1); if (n < 0) return NULL;
    t[n] = 0; return b ? strcpy(b, t) : strdup(t);
}
DIR *mp_opendir(const char *p) {
    MOC_P1(p); if (!shut_out(p)) { DIR *r = opendir(p); if (r || !refused()) return r; }
    int fd = again_open(p, O_RDONLY | O_DIRECTORY, 0); DIR *d = fd < 0 ? NULL : fdopendir(fd);
    if (!d && fd >= 0) close(fd);
    return d;
}
static FILE *fopen_once(const char *p, const char *m) {
    MOC_P1(p); if (!shut_out(p)) { FILE *r = fopen(p, m); if (r || !refused()) return r; }
    int both = strchr(m, '+') != NULL, f = *m == 'r' ? both ? O_RDWR : O_RDONLY : (both ? O_RDWR : O_WRONLY) | O_CREAT | (*m == 'a' ? O_APPEND : O_TRUNC) | (strchr(m, 'x') ? O_EXCL : 0);
    int fd = again_open(p, f, 0666); FILE *r = fd < 0 ? NULL : fdopen(fd, m);
    if (!r && fd >= 0) close(fd);
    return r;
}
FILE *mp_fopen(const char *p, const char *m) { FILE *r = fopen_once(p, m); if (!r) why_read_only(p, *m != 'r'); return r; }
/* mkstemp and mkdtemp write into their argument, which must keep its length: they get the mapped name, and its last six characters are copied back. */
static int temp(char *t, int folder, mode_t mode) {          /* -1, 0 for a folder, or the descriptor */
    char b[MOC_PATH_MAX]; const char *p = moc_path_map(t, b); size_t n = strlen(p), k = strlen(t); int fd = -1;
    if (n < 6 || k < 6 || n >= sizeof b) { errno = EINVAL; return -1; }
    if (p == t) memcpy(b, t, n + 1);
    if (!shut_out(b)) {
        fd = !folder ? mkstemp(b) : mkdtemp(b) ? 0 : -1;
        if (fd == -1 && !refused()) return -1;
        if (fd != -1 && !folder && mode != 0600 && fchmod(fd, mode)) { int e = errno; unlink(b); close(fd); errno = e; return -1; }
    }
    if (fd == -1) {
        memcpy(b + n - 6, "XXXXXX", 6);
        MocRootRequest q = {.op = folder ? MR_TEMP_DIR : MR_TEMP, .p = b, .a = mode}; char made[MOC_PATH_MAX]; q.out = made; q.room = sizeof made - 1;
        if (ask(&q) || q.r == -1) return -1;
        fd = folder ? 0 : q.fd;
        if (q.n < 6) { if (!folder) close(fd); errno = EIO; return -1; }
        memcpy(b + n - 6, made + q.n - 6, 6);
    }
    memcpy(t + k - 6, b + n - 6, 6);
    return fd;
}
int mp_mkstemp(char *t) { return temp(t, 0, 0600); }
char *mp_mkdtemp(char *t) { return temp(t, 1, 0700) ? NULL : t; }
int moc_temp_file(char *t, mode_t mode) { return temp(t, 0, mode); }
static int name_of(int fd, char *b) {                        /* b: MOC_PATH_MAX bytes */
#ifdef __APPLE__
    return fcntl(fd, F_GETPATH, b) == -1;
#else
    char l[64]; snprintf(l, sizeof l, "/proc/self/fd/%d", fd); ssize_t n = readlink(l, b, MOC_PATH_MAX - 1); if (n <= 0 || *b != '/') return 1;
    b[n] = 0; return 0;
#endif
}
#define TRY_FD(call, op, x, y) do { char b[MOC_PATH_MAX]; int r = (call), e = errno; if (r != -1 || !refused() || !usable() || name_of(fd, b)) { if (r == -1) errno = e; return r; } errno = e; return again(op, b, x, y); } while (0)
int mp_fchmod(int fd, mode_t m) { TRY_FD(fchmod(fd, m), MR_CHMOD, m, 0); }
int mp_fchown(int fd, uid_t u, gid_t g) { TRY_FD(fchown(fd, u, g), MR_CHOWN, u, g); }
/* The app cannot enter a folder of root, not even by descriptor: its name is kept instead (lmochook.c), and every relative path goes through it. */
int mp_chdir(const char *p) {
    MOC_P1(p); struct stat s; char t[MOC_PATH_MAX]; ssize_t n;
    if (chdir(p) == 0) { moc_path_folder(NULL); return 0; }
    if (!refused() || again_out(MR_STAT, p, &s, sizeof s)) return -1;
    if (!S_ISDIR(s.st_mode)) { errno = ENOTDIR; return -1; }
    if ((n = again_text(MR_REALPATH, p, t, sizeof t - 1)) < 0) return -1;
    t[n] = 0; moc_path_folder(t); return 0;
}
char *mp_getcwd(char *b, size_t n) {
    char t[MOC_PATH_MAX]; if (!moc_path_here(t, sizeof t)) return getcwd(b, n);
    if (!b) return strdup(t);
    if (strlen(t) >= n) { errno = ERANGE; return NULL; }
    return strcpy(b, t);
}
static void *gl_open(const char *p) { return mp_opendir(p); }
static struct dirent *gl_read(void *d) { return readdir((DIR *)d); }
static void gl_close(void *d) { closedir((DIR *)d); }
static int gl_stat(const char *p, struct stat *s) { return mp_stat(p, s); }
static int gl_lstat(const char *p, struct stat *s) { return mp_lstat(p, s); }
int mp_glob(const char *p, int f, int (*e)(const char *, int), glob_t *g) {
    MOC_P1(p); if ((f & GLOB_ALTDIRFUNC) || !usable()) return glob(p, f, e, g);
    g->gl_opendir = gl_open; g->gl_readdir = gl_read; g->gl_closedir = gl_close; g->gl_stat = gl_stat; g->gl_lstat = gl_lstat;
    return glob(p, f | GLOB_ALTDIRFUNC, e, g);
}
int moc_root_ready(void) { MocRootRequest q = {.op = MR_ID}; int e = errno, ok = !ask(&q) && q.r == 0; errno = e; return ok; }
int moc_root_kill(pid_t pid, int sig) {
    if (pid == -1 && moc_test_fence) moc_test_fence("every process");
    if (pid != -1) { int r = kill(pid, sig); if (r == 0 || errno != EPERM) return r; }
    MocRootRequest q = {.op = MR_KILL, .a = pid, .b = sig};
    if (ask(&q)) return pid == -1 ? kill(pid, sig) : -1;
    return (int)q.r;
}
int moc_root_priority(int which, id_t who, int value) {
    int r = setpriority(which, who, value); if (r == 0 || !refused()) return r;
    MocRootRequest q = {.op = MR_PRIORITY, .a = which, .b = who, .c = value};
    return ask(&q) ? -1 : (int)q.r;
}
#ifdef __APPLE__
extern int proc_pidinfo(int pid, int flavor, uint64_t arg, void *out, int size);         /* <libproc.h> is not part of the iOS SDK */
extern int proc_pidfdinfo(int pid, int fd, int flavor, void *out, int size);
extern int proc_pid_rusage(int pid, int flavor, void *out);
int moc_proc_call(int kind, int pid, int flavor, uint64_t arg, void *out, int size) {
    if (kind == 2) return proc_pid_rusage(pid, flavor, out) ? -1 : size;
    if (kind == 3) { int (*messages)(void *, uint32_t); *(void **)&messages = dlsym(RTLD_DEFAULT, "proc_kmsgbuf"); if (!messages) { errno = ENOTSUP; return -1; } return messages(out, (uint32_t)size); }
    if (kind == 4) {                                         /* the kernel says "invalid" for a process of another user */
        int mib[] = {CTL_KERN, KERN_PROCARGS2, pid}; size_t n = (size_t)size; if (!sysctl(mib, 3, out, &n, NULL, 0)) return (int)n;
        if (errno == EINVAL) errno = EPERM;
        return -1;
    }
    return kind ? proc_pidfdinfo(pid, (int)arg, flavor, out, size) : proc_pidinfo(pid, flavor, arg, out, size);
}
#else
int moc_proc_call(int kind, int pid, int flavor, uint64_t arg, void *out, int size) { (void)kind; (void)pid; (void)flavor; (void)arg; (void)out; (void)size; errno = ENOSYS; return -1; }
#endif
int moc_root_proc(int kind, int pid, int flavor, uint64_t arg, void *out, int size) {
    errno = 0; int r = moc_proc_call(kind, pid, flavor, arg, out, size); if (r > 0 || !refused()) return r;
    MocRootRequest q = {.op = MR_PROC, .a = pid, .b = flavor, .c = (int64_t)arg, .d = (int64_t)kind << 32 | (out ? size : 0), .out = out, .room = out ? (size_t)size : 0};
    return ask(&q) ? r : (int)q.r;
}
ssize_t moc_mark(int op, const char *p, const char *key, void *b, size_t n, int64_t flags, int link) {
#ifdef __APPLE__
    struct stat s; uint32_t is; int how = link ? 1 : 0;      /* XATTR_NOFOLLOW */
    switch (op) {
        case 'l': return listxattr(p, b, n, how);
        case 'p': return getxattr(p, key, b, n, 0, how);
        case 'w': return setxattr(p, key, b, n, 0, how);
        case 'd': return removexattr(p, key, how);
        case 'r': if (link ? lstat(p, &s) : stat(p, &s)) return -1;
            is = s.st_flags; if (n < sizeof is) break;
            memcpy(b, &is, sizeof is); return sizeof is;
        case 'f': return link ? lchflags(p, (uint32_t)flags) : chflags(p, (uint32_t)flags);
        default: errno = EINVAL; return -1;
    }
    errno = ERANGE; return -1;
#else
    (void)flags;
    switch (op) {
        case 'l': return link ? llistxattr(p, b, n) : listxattr(p, b, n);
        case 'p': return link ? lgetxattr(p, key, b, n) : getxattr(p, key, b, n);
        case 'w': return link ? lsetxattr(p, key, b, n, 0) : setxattr(p, key, b, n, 0);
        case 'd': return link ? lremovexattr(p, key) : removexattr(p, key);
        default: errno = ENOTSUP; return -1;
    }
#endif
}
ssize_t moc_fs_mark(int op, const char *p, const char *key, void *b, size_t n, int64_t flags, int link) {
    MOC_P1(p); if (!shut_out(p)) { ssize_t r = moc_mark(op, p, key, b, n, flags, link); if (r != -1 || !refused()) return r; }
    char text[8300]; size_t used = 0, k = strlen(key);       /* the value in hexadecimal, a new line, the name */
    if (op == 'w') { if (n > 4000) { errno = E2BIG; return -1; } for (; used < n; used++) snprintf(text + 2 * used, 3, "%02x", ((unsigned char *)b)[used]); }
    if (2 * used + k + 2 > sizeof text) { errno = ENAMETOOLONG; return -1; }
    text[2 * used] = '\n'; memcpy(text + 2 * used + 1, key, k + 1);
    int out = op == 'l' || op == 'p' || op == 'r';
    MocRootRequest q = {.op = MR_MARK, .p = p, .q = text, .a = op, .b = link, .c = flags, .d = out ? (int64_t)(n < 60000 ? n : 60000) : 0, .out = out ? b : NULL, .room = out ? n : 0};
    return ask(&q) ? -1 : (ssize_t)q.r;
}
int moc_no_xattrs(const char *p) {
    ssize_t n = XA_LIST(p, NULL, 0); char *b; int e = 0;
    if (n < 0) return errno == ENOTSUP ? 0 : errno;
    if (n == 0) return 0;
    if (!(b = malloc((size_t)n))) return ENOMEM;
    n = XA_LIST(p, b, (size_t)n); if (n < 0) e = errno;
    for (ssize_t i = 0; i < n && !e; i += (ssize_t)strlen(b + i) + 1) if (XA_REMOVE(p, b + i) && errno != ENOENT) e = errno;
    free(b); return e;
}

/* ---------- whole folders ---------- */
int (*moc_fs_stop)(void);
static int stopped(void *unused) { (void)unused; return moc_fs_stop && moc_fs_stop(); }
#define AGAIN(e) NOT_ME(e)
static int whole(MocRootRequest *q, int e, char *at) {       /* e: what the app got */
    q->out = at; q->room = at ? 1023 : 0; errno = e;
    if (ask(q)) return e;
    if (at) at[q->n] = 0;
    return q->r == -1 ? q->e : 0;
}
int moc_fs_no_xattrs(const char *p) {
    MOC_P1(p); int e = shut_out(p) ? EACCES : moc_no_xattrs(p); MocRootRequest q = {.op = MR_NO_XATTRS, .p = p};
    return AGAIN(e) ? whole(&q, e, NULL) : e;
}
int moc_fs_remove(const char *p, int keep, char *at) {
    MOC_P1(p); MocTree t = {.stop = stopped}; MocRootRequest q = {.op = MR_TREE_REMOVE, .p = p, .a = keep};
    if (at) *at = 0;
    if (!*p) return ENOENT;
    int e = shut_out(p) ? EACCES : moc_tree_remove(p, keep, &t);
    if (AGAIN(e)) e = whole(&q, e, t.at);
    if (at) memcpy(at, t.at, sizeof t.at);
    return e;
}
int moc_fs_attr(const char *p, int what, mode_t mode, uid_t uid, gid_t gid, char *at) {
    MOC_P1(p); MocTree t = {.stop = stopped}; MocRootRequest q = {.op = MR_TREE_ATTR, .p = p, .a = what, .b = mode, .c = uid, .d = gid};
    if (!*p) return ENOENT;
    int e = shut_out(p) ? EACCES : moc_tree_attr(p, what, mode, uid, gid, &t);
    if (AGAIN(e)) { e = whole(&q, e, t.at); forget(); }
    if (at) memcpy(at, t.at, sizeof t.at);
    return e;
}
int moc_fs_kind(const char *path, int follow) {
    char a[MOC_PATH_MAX]; struct stat s; path = moc_path_map(path, a);
    if (!*path) { errno = ENOENT; return -1; }
    return (follow ? mp_stat(path, &s) : mp_lstat(path, &s)) ? -1 : (int)(s.st_mode & S_IFMT);
}
int moc_fs_copy(const char *from, const char *to, int file) {
    char a[MOC_PATH_MAX], b[MOC_PATH_MAX], dir[MOC_PATH_MAX]; MocTree t = {.stop = stopped};
    from = moc_path_map(from, a); to = moc_path_map(to, b);
    if (!*from || !*to) return ENOENT;
    int e = shut_out(from) || shut_out(to) ? EACCES : file ? moc_copy_file(from, to, (uid_t)-1, (gid_t)-1, &t) : moc_tree_copy(from, to, (uid_t)-1, (gid_t)-1, &t);
    if (!AGAIN(e)) return e;
    /* What lands in a folder of the app belongs to the app, whoever had to read it. */
    size_t n = folder_of(to); if (n >= sizeof dir) return ENAMETOOLONG;
    memcpy(dir, n ? to : ".", n ? n : 1); dir[n ? n : 1] = 0;
    int own = access(dir, W_OK | X_OK) == 0;
    MocRootRequest q = {.op = file ? MR_COPY_FILE : MR_TREE_COPY, .p = from, .q = to, .a = own ? (int64_t)geteuid() : -1, .b = own ? (int64_t)getegid() : -1};
    return whole(&q, e, NULL);
}
typedef struct { char *b; size_t n, cap, left; } Records;
static int collect(void *ctx, const void *data, size_t n) {
    Records *r = ctx; const char *p = data;
    for (size_t i = 0; i < n; ) {                            /* whole records; those of the helper are checked like any other input */
        MocEntry e; if (n - i < sizeof e) return EIO;
        memcpy(&e, p + i, sizeof e); size_t k = MOC_ENTRY_STEP(e.length); if (e.length >= n || k > n - i || p[i + sizeof e + e.length]) return EIO;
        if (!r->left) return E2BIG;
        r->left--; i += k;
    }
    if (r->n + n > r->cap) { size_t cap = (r->n + n) * 2; char *b = realloc(r->b, cap); if (!b) return ENOMEM; r->b = b; r->cap = cap; }
    memcpy(r->b + r->n, data, n); r->n += n; return 0;
}
int moc_fs_list(const char *p, int depth, size_t limit, char **records, size_t *size) {
    MOC_P1(p); MocTree t = {.stop = stopped}; Records r = {.left = limit}; *records = NULL; *size = 0;
    if (!*p) return ENOENT;
    int e = shut_out(p) ? EACCES : moc_tree_list(p, depth, collect, &r, &t);
    if (AGAIN(e)) { r.n = 0; r.left = limit; MocRootRequest q = {.op = MR_TREE_LIST, .p = p, .a = depth, .part = collect, .ctx = &r}; e = whole(&q, e, NULL); }
    if (e) { free(r.b); return e; }
    *records = r.b; *size = r.n; return 0;
}

/* From `home` down: every folder on the way, then `path` with everything in it. Nothing outside `home`, and never through a link. */
int moc_fs_take(const char *path, const char *home) {
    char base[MOC_PATH_MAX], at[MOC_PATH_MAX]; struct stat s; int given = 0; uid_t uid = geteuid(); gid_t gid = getegid();
    if (!usable() || !realpath(home, base) || !path || *path != '/') return 0;
    size_t n = strlen(base), k = strlen(home); while (k > 1 && home[k - 1] == '/') k--;
    if (!strncmp(path, base, n) && path[n] == '/') path += n; else if (!strncmp(path, home, k) && path[k] == '/') path += k; else return 0;
    memcpy(at, base, n + 1);
    while (*path) {
        while (*path == '/') path++;
        size_t m = strcspn(path, "/"); if (!m) break;
        if ((m == 1 && *path == '.') || (m == 2 && path[0] == '.' && path[1] == '.') || n + m + 2 > sizeof at) return 0;
        at[n] = '/'; memcpy(at + n + 1, path, m); n += m + 1; at[n] = 0; path += m;
        int last = !path[strspn(path, "/")];
        if (mp_lstat(at, &s)) break;                         /* not there yet: the folders above are what counts */
        if (last) return moc_fs_attr(at, MOC_TREE_OWNER, 0, uid, gid, NULL) == 0 || given;
        if (S_ISLNK(s.st_mode)) return 0;
        if (s.st_uid != uid) { if (mp_lchown(at, uid, gid)) return 0; given = 1; }
    }
    return given;
}

/* ---------- copies for frameworks that open files themselves ---------- */
typedef struct Copy { struct Copy *next; char dir[]; } Copy;
static Copy *copies; static pthread_mutex_t copies_mu = PTHREAD_MUTEX_INITIALIZER;
const char *moc_fs_readable(const char *p, char *buf) {
    p = moc_path_map(p, buf); if (!usable()) return p;
    int fd = open(p, O_RDONLY | O_NONBLOCK | O_CLOEXEC); if (fd >= 0) close(fd);
    if (fd >= 0 || !refused()) return p;
    char real[MOC_PATH_MAX], to[MOC_PATH_MAX]; const char *tmp = getenv("TMPDIR"); if (!tmp || !*tmp) tmp = "/tmp";
    if (!mp_realpath(p, real)) return p;
    int n = snprintf(to, sizeof to, "%s/moc-copy-XXXXXX", tmp); if (n < 0 || (size_t)n >= sizeof to || !mkdtemp(to)) return p;
    Copy *c = malloc(sizeof *c + (size_t)n + 1); if (!c) { (void)rmdir(to); return p; }
    memcpy(c->dir, to, (size_t)n + 1); pthread_mutex_lock(&copies_mu); c->next = copies; copies = c; pthread_mutex_unlock(&copies_mu);
    if ((size_t)snprintf(to + n, sizeof to - (size_t)n, "%s", strrchr(real, '/')) >= sizeof to - (size_t)n) return p;
    MocRootRequest q = {.op = MR_TREE_COPY, .p = real, .q = to, .a = geteuid(), .b = getegid()};
    if (whole(&q, EACCES, NULL)) return p;
    return strcpy(buf, to);
}
void moc_fs_forget(void) {
    pthread_mutex_lock(&copies_mu); Copy *c = copies; copies = NULL; pthread_mutex_unlock(&copies_mu);
    while (c) { Copy *next = c->next; MocTree t = {0}; moc_tree_remove(c->dir, 0, &t); free(c); c = next; }
}
