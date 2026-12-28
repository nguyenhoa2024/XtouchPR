/* System functions that need root, see RootSystem.h and docs/ROOT-SYSTEM.md. System services are looked up at run time. Every answer other than 0 names the step that failed. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "RootSystem.h"
#include "RootHelper.h"
#include "MiniJson.h"
#include "SystemControl.h"
#include <dirent.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <glob.h>
#include <limits.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <spawn.h>
#include <stdarg.h>
#include <stdint.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#ifdef __APPLE__
#include <mach-o/dyld.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <sys/sysctl.h>
extern int proc_pidpath(int pid, void *buffer, uint32_t size);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *);
#define SEND(type, ...) ((type(*)(id, SEL, ##__VA_ARGS__))objc_msgSend)
#endif
#ifndef POSIX_SPAWN_SETSID
#define POSIX_SPAWN_SETSID 0x0400
#endif
extern char **environ;
extern int moc_host_should_stop(void) __attribute__((weak));
#if !__has_include("RootHelper.c") || defined(MOC_ROOT_TEST)                   /* a build without the lasting helper: every call gets a process of its own */
int moc_root_call(const char *kind, const char *json_in, char **json_out) { (void)kind; (void)json_in; if (json_out) *json_out = NULL; return -1; }
int moc_root_stopping(void) { return 0; }
#endif

/* ---- answers ---- */
int moc_rs_fail(char **out, int code, const char *step, const char *why) {
    if (!code) code = EIO;
    char b[1200]; snprintf(b, sizeof b, "%s: %s", step, why ? why : strerror(code)); MjText t = {0}; mj_set(&t, "error", b); mj_int(&t, "errno", code);
    free(*out); *out = mj_end(&t); return code;
}
static int failf(char **out, int code, const char *format, ...) {
    char b[1100]; va_list a; va_start(a, format); vsnprintf(b, sizeof b, format, a); va_end(a);
    MjText t = {0}; mj_set(&t, "error", b); mj_int(&t, "errno", code); free(*out); *out = mj_end(&t); return code;
}

/* ---- processes ---- */
static int alone;                                                                 /* 1: a process for this one call; 2: called directly by an engine that is root itself */
int moc_rs_stopping(void) {
    if (alone == 1) { char c; return recv(0, &c, 1, MSG_PEEK | MSG_DONTWAIT) == 0; }      /* the application has closed its end */
    return alone == 2 ? moc_host_should_stop && moc_host_should_stop() : moc_root_stopping();
}
int moc_rs_self(char *path, size_t cap) {
#ifdef __APPLE__
    uint32_t n = (uint32_t)cap; return _NSGetExecutablePath(path, &n) ? ENAMETOOLONG : 0;
#else
    ssize_t n = readlink("/proc/self/exe", path, cap - 1); if (n < 0) return errno; path[n] = 0; return 0;
#endif
}
static void *collect(void *p) { int s; while (waitpid((pid_t)(intptr_t)p, &s, 0) < 0 && errno == EINTR) {} return NULL; }
void moc_rs_reap(pid_t pid) {
    pthread_t t; pthread_attr_t a; pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED); pthread_create(&t, &a, collect, (void *)(intptr_t)pid); pthread_attr_destroy(&a);
}
int moc_rs_spawn(char *const argv[], char *const env[], const char *cwd, const int fds[3], int persona, pid_t *pid) {
    posix_spawnattr_t at; posix_spawn_file_actions_t files; sigset_t all, none; int e = 0; short flags = POSIX_SPAWN_SETSID | POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK;
    if ((e = posix_spawnattr_init(&at))) return e;
    if ((e = posix_spawn_file_actions_init(&files))) { posix_spawnattr_destroy(&at); return e; }
    sigfillset(&all); sigdelset(&all, SIGKILL); sigdelset(&all, SIGSTOP); sigemptyset(&none); posix_spawnattr_setsigdefault(&at, &all); posix_spawnattr_setsigmask(&at, &none);
#ifdef __APPLE__
    flags |= POSIX_SPAWN_CLOEXEC_DEFAULT;
#endif
    for (int i = 0; i < 3 && !e; i++) e = fds[i] >= 0 ? posix_spawn_file_actions_adddup2(&files, fds[i], i) : posix_spawn_file_actions_addopen(&files, i, "/dev/null", i ? O_WRONLY : O_RDONLY, 0);
    int (*into)(posix_spawn_file_actions_t *, const char *); *(void **)&into = dlsym(RTLD_DEFAULT, "posix_spawn_file_actions_addchdir_np");
    if (!e && cwd) e = into ? into(&files, cwd) : strcmp(cwd, "/") ? ENOTSUP : 0;
#if defined(__APPLE__)
    if (!e && persona) {                                                          /* com.apple.private.persona-mgmt */
        int (*set)(posix_spawnattr_t *, uid_t, uint32_t), (*user)(posix_spawnattr_t *, uid_t), (*group)(posix_spawnattr_t *, uid_t);
        *(void **)&set = dlsym(RTLD_DEFAULT, "posix_spawnattr_set_persona_np"); *(void **)&user = dlsym(RTLD_DEFAULT, "posix_spawnattr_set_persona_uid_np"); *(void **)&group = dlsym(RTLD_DEFAULT, "posix_spawnattr_set_persona_gid_np");
        e = !set || !user || !group ? ENOTSUP : (e = set(&at, 99, 1)) ? e : (e = user(&at, 0)) ? e : group(&at, 0);
    }
#elif !defined(MOC_ROOT_TEST)
    if (!e && persona && geteuid()) e = EPERM;
#else
    (void)persona;
#endif
    /* env: "name=value" texts that are added to this process's own */
    size_t have = 0, more = 0; while (environ && environ[have]) have++; while (env && env[more]) more++;
    char **every = calloc(have + more + 1, sizeof *every); if (!every) e = e ? e : ENOMEM;
    if (!e) {
        size_t n = 0;
        for (size_t i = 0; i < have; i++) { size_t name = strcspn(environ[i], "="); int again = 0; for (size_t k = 0; k < more; k++) again |= !strncmp(environ[i], env[k], name + 1); if (!again) every[n++] = environ[i]; }
        for (size_t k = 0; k < more; k++) every[n++] = env[k];
        posix_spawnattr_setflags(&at, flags); e = posix_spawn(pid, argv[0], &files, &at, argv, every);
    }
    free(every); posix_spawn_file_actions_destroy(&files); posix_spawnattr_destroy(&at); return e;
}
/* SIGKILL to every process with this name; launchd starts system services again. Number of them, -1 = the list cannot be read. */
static int end_all(const char *name) {
#ifdef __APPLE__
    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0}, count = 0; size_t size = 0; char exe[4096];
    if (sysctl(mib, 4, NULL, &size, NULL, 0) || !size) return -1;
    size += size / 4; struct kinfo_proc *all = malloc(size); if (!all || sysctl(mib, 4, all, &size, NULL, 0)) { free(all); return -1; }
    for (size_t i = 0; i < size / sizeof *all; i++) {
        int pid = all[i].kp_proc.p_pid; if (pid <= 1 || pid == getpid() || proc_pidpath(pid, exe, sizeof exe) <= 0) continue;
        const char *slash = strrchr(exe, '/'); if (slash && !strcmp(slash + 1, name) && !kill(pid, SIGKILL)) count++;
    }
    free(all); return count;
#else
    (void)name; return 0;
#endif
}

/* ---- files ---- */
typedef struct { char *b; size_t n; struct stat st; } File;
static int load(const char *path, File *f) {                                      /* follows a link */
    memset(f, 0, sizeof *f); int fd = open(path, O_RDONLY | O_CLOEXEC); if (fd < 0) return errno;
    if (fstat(fd, &f->st) || !S_ISREG(f->st.st_mode) || f->st.st_size > 16 << 20 || !(f->b = malloc((size_t)f->st.st_size + 1))) { close(fd); return EINVAL; }
    while (f->n < (size_t)f->st.st_size) { ssize_t k = read(fd, f->b + f->n, (size_t)f->st.st_size - f->n); if (k < 0 && errno == EINTR) continue; if (k <= 0) break; f->n += (size_t)k; }
    f->b[f->n] = 0; close(fd); return 0;
}
static int save(const char *path, const void *b, size_t n, uid_t uid, gid_t gid, mode_t mode) {      /* whole or not at all */
    char tmp[PATH_MAX]; if (snprintf(tmp, sizeof tmp, "%s.xtouchpr", path) >= (int)sizeof tmp) return ENAMETOOLONG;
    int e = 0, fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC | O_NOFOLLOW, 0600); if (fd < 0) return errno;
    for (size_t i = 0; i < n && !e;) { ssize_t k = write(fd, (const char *)b + i, n - i); if (k > 0) i += (size_t)k; else if (errno != EINTR) e = errno ? errno : EIO; }
    if (!e && (fchmod(fd, mode) || (!geteuid() && fchown(fd, uid, gid)))) e = errno;
    if (!e && fsync(fd)) e = errno;
    if (close(fd) && !e) e = errno;
    if (!e && rename(tmp, path)) e = errno;
    if (e) unlink(tmp);
    return e;
}
/* A property list in another form; NULL: not one. Elsewhere only XML passes, unchanged. */
static char *plist(const char *b, size_t n, int xml, size_t *size) {
#ifdef __APPLE__
    void *pool = objc_autoreleasePoolPush(); char *out = NULL; id cls = (id)objc_getClass("NSPropertyListSerialization");
    id data = SEND(id, const void *, unsigned long)((id)objc_getClass("NSData"), sel_registerName("dataWithBytes:length:"), b, n);
    id root = cls ? SEND(id, id, unsigned long, unsigned long *, id *)(cls, sel_registerName("propertyListWithData:options:format:error:"), data, 0, NULL, NULL) : NULL;
    if (root && SEND(signed char, Class)(root, sel_registerName("isKindOfClass:"), objc_getClass("NSDictionary"))) {
        id made = SEND(id, id, unsigned long, unsigned long, id *)(cls, sel_registerName("dataWithPropertyList:format:options:error:"), root, xml ? 100 : 200, 0, NULL);
        *size = made ? SEND(unsigned long)(made, sel_registerName("length")) : 0;
        if (*size && (out = malloc(*size + 1))) { memcpy(out, SEND(const void *)(made, sel_registerName("bytes")), *size); out[*size] = 0; }
    }
    objc_autoreleasePoolPop(pool); return out;
#else
    (void)xml; if (!memmem(b, n, "<plist", 6) || !memmem(b, n, "</plist>", 8) || memchr(b, 0, n)) return NULL;
    char *out = malloc(n + 1); if (out) { memcpy(out, b, n); out[n] = 0; *size = n; }
    return out;
#endif
}
/* Tests on another system work in a folder of their own. */
static const char *at(const char *path, char *b) {
#ifdef MOC_ROOT_TEST
    const char *base = getenv("MOC_ROOT_BASE"); if (base) { snprintf(b, PATH_MAX, "%s%s", base, path); return b; }
#endif
    (void)b; return path;
}

static int op_identity(const char *json, char **out) { (void)json; MjText t = {0}; mj_int(&t, "uid", getuid()); mj_int(&t, "euid", geteuid()); mj_int(&t, "gid", getgid()); mj_int(&t, "pid", getpid()); *out = mj_end(&t); return 0; }

/* ---- app_clear {path}: the data folder of one application: what is inside Documents, Library, tmp ---- */
typedef struct { long gone, left; int code; char first[600]; } Sweep;
static void missed(Sweep *s, const char *path, int code) { if (!s->left++) { s->code = code; snprintf(s->first, sizeof s->first, "%s: %s", path, strerror(code)); } }
static void sweep(int dir, const char *path, int depth, Sweep *s) {              /* takes `dir`; never follows a link */
    DIR *d = fdopendir(dir); if (!d) { missed(s, path, errno); close(dir); return; }
    for (struct dirent *e; (e = readdir(d)) && s->code != ECANCELED;) {
        if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
        if (moc_rs_stopping()) { s->code = ECANCELED; break; }
        char here[600]; snprintf(here, sizeof here, "%s/%s", path, e->d_name); struct stat st; int fd = dirfd(d);
        if (fstatat(fd, e->d_name, &st, AT_SYMLINK_NOFOLLOW)) { if (errno != ENOENT) missed(s, here, errno); continue; }
        if (S_ISDIR(st.st_mode)) {
            int in = depth < 200 ? openat(fd, e->d_name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC) : (errno = ELOOP, -1);
            if (in < 0) { missed(s, here, errno); continue; }
#ifdef __APPLE__
            if (st.st_flags) fchflags(in, 0);
#endif
            sweep(in, here, depth + 1, s); if (s->code == ECANCELED) break;      /* what is left in it is no failure */
        }
        int gone = !unlinkat(fd, e->d_name, S_ISDIR(st.st_mode) ? AT_REMOVEDIR : 0);
#ifdef __APPLE__
        if (!gone && errno == EPERM && st.st_flags && S_ISREG(st.st_mode)) {     /* "immutable" */
            int in = openat(fd, e->d_name, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK); if (in >= 0) { fchflags(in, 0); close(in); gone = !unlinkat(fd, e->d_name, 0); } else errno = EPERM;
        }
#endif
        if (gone) s->gone++; else if (errno != ENOENT && !(S_ISDIR(st.st_mode) && errno == ENOTEMPTY && s->left)) missed(s, here, errno);
    }
    closedir(d);
}
static int op_app_clear(const char *json, char **out) {
    static const char AREA[] = "/private/var/mobile/Containers/Data/Application/"; char b[PATH_MAX], real[PATH_MAX], *path = mj_text(json, "path"); const char *area = at(AREA, b);
    if (!path || !*path) { free(path); return moc_rs_fail(out, EINVAL, "path", "missing"); }
    int bad = !realpath(path, real) ? errno : 0; free(path); if (bad) return moc_rs_fail(out, bad, "path", NULL);
    size_t n = strlen(area); const char *id = real + n; int ok = !strncmp(real, area, n) && strlen(id) == 36 && !strchr(id, '/');
    if (!ok) return failf(out, EINVAL, "%s: not the data folder of an application", real);
    int home = open(real, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC); if (home < 0) return moc_rs_fail(out, errno, real, NULL);
    Sweep s = {0}; static const char *const parts[] = {"Documents", "Library", "tmp"}, *const again[] = {"Library/Caches", "Library/Preferences"};
    for (int i = 0; i < 3 && s.code != ECANCELED; i++) { int in = openat(home, parts[i], O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC); if (in >= 0) sweep(in, parts[i], 0, &s); else if (errno != ENOENT) missed(&s, parts[i], errno); }
    for (int i = 0; i < 2; i++) if (!mkdirat(home, again[i], 0755) && !geteuid() && fchownat(home, again[i], 501, 501, AT_SYMLINK_NOFOLLOW)) missed(&s, again[i], errno);
    close(home);
    if (s.code == ECANCELED) return failf(out, ECANCELED, "stopped after %ld items", s.gone);
    if (s.left) return failf(out, s.code, "%ld items could not be deleted, first %s", s.left, s.first);
    MjText t = {0}; mj_int(&t, "gone", s.gone); *out = mj_end(&t); return 0;
}

/* ---- caches {}: what is inside the cache folders of the system's user, of root and of every application. cookies {home}: the cookie files of the browser (`home`: its data folder). ---- */
static void empty_all(const char *pattern, Sweep *s) {                           /* counts into s; a folder that does not exist is nothing */
    char b[PATH_MAX]; glob_t g; if (glob(at(pattern, b), 0, NULL, &g)) return;
    for (size_t i = 0; i < g.gl_pathc && s->code != ECANCELED; i++) { int in = open(g.gl_pathv[i], O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC); if (in >= 0) sweep(in, g.gl_pathv[i], 0, s); else if (errno != ENOENT && errno != ENOTDIR && errno != ELOOP) missed(s, g.gl_pathv[i], errno); }
    globfree(&g);
}
static int swept(Sweep *s, char **out) {
    if (s->code == ECANCELED) return failf(out, ECANCELED, "stopped after %ld items", s->gone);
    if (s->left && !s->gone) return failf(out, s->code, "nothing could be deleted, first %s", s->first);
    MjText t = {0}; mj_int(&t, "gone", s->gone); mj_int(&t, "left", s->left); if (s->left) mj_set(&t, "first", s->first); *out = mj_end(&t); return 0;      /* what the system is using at this moment stays */
}
static int op_caches(const char *json, char **out) {
    static const char *const places[] = {"/private/var/mobile/Library/Caches", "/private/var/root/Library/Caches", "/private/var/mobile/Containers/Data/Application/*/Library/Caches", "/private/var/mobile/Containers/Data/PluginKitPlugin/*/Library/Caches"};
    Sweep s = {0}; (void)json; for (int i = 0; i < 4 && s.code != ECANCELED; i++) empty_all(places[i], &s);
    return swept(&s, out);
}
static int op_cookies(const char *json, char **out) {
    char *home = mj_text(json, "home"), b[PATH_MAX], own[PATH_MAX]; Sweep s = {0}; glob_t g;
    end_all("MobileSafari"); end_all("com.apple.WebKit.Networking");            /* they hold the cookies in memory and would write them back */
    snprintf(own, sizeof own, "%s/Library/Cookies/*.binarycookies*", home && *home == '/' ? home : "/nonexistent"); free(home);
    const char *const patterns[] = {at("/private/var/mobile/Library/Cookies/*.binarycookies*", b), own};
    for (int i = 0; i < 2; i++) if (!glob(patterns[i], 0, NULL, &g)) { for (size_t k = 0; k < g.gl_pathc; k++) if (unlink(g.gl_pathv[k])) missed(&s, g.gl_pathv[k], errno); else s.gone++; globfree(&g); }
    return swept(&s, out);
}

/* ---- setting {name, value | text}: a setting of the whole device, asked as root when the application was refused -> {value}: what the system says afterwards ----
   "wifi", "airplane", "data", "location": 0 or 1; "autolock": seconds, 0 = never; "brightness": 0 to 1; "name": text. Settings of a user (accessibility, language) are not here: root would change its own. */
static int op_setting(const char *json, char **out) {
    char *name = mj_text(json, "name"), *text = mj_text(json, "text"); double v = mj_number(json, "value", -1), now = -1; int e = 0;
    int is_switch = name && (!strcmp(name, "wifi") || !strcmp(name, "airplane") || !strcmp(name, "data") || !strcmp(name, "location")), named = name && !strcmp(name, "name"), known = is_switch || named || (name && (!strcmp(name, "autolock") || !strcmp(name, "brightness")));
    if (!known || (named ? !text || !*text : is_switch ? v != 0 && v != 1 : v < 0)) { e = moc_rs_fail(out, EINVAL, "setting", "name and value expected"); goto end; }
#ifdef __APPLE__
    void *pool = objc_autoreleasePoolPush();
    if (!strcmp(name, "location")) {
        dlopen("/System/Library/Frameworks/CoreLocation.framework/CoreLocation", RTLD_LAZY); id c = (id)objc_getClass("CLLocationManager"); SEL put = sel_registerName("setLocationServicesEnabled:");
        if (c && class_respondsToSelector(object_getClass(c), put)) { SEND(void, signed char)(c, put, (signed char)v); usleep(300000); now = SEND(signed char)(c, sel_registerName("locationServicesEnabled")) != 0; }
    } else if (is_switch) now = moc_sys_switch(name, (int)v);
    else if (named) now = moc_sys_set_name(text) ? -1 : 1;
    else if (!strcmp(name, "autolock")) now = moc_sys_autolock((int)v) ? -1 : v;
    else now = moc_sys_set_brightness(v) ? -1 : v;
    objc_autoreleasePoolPop(pool);
#endif
    if (now < 0) e = moc_rs_fail(out, ENOTSUP, name, "the system refuses it to root too");
    else if (is_switch && now != v) e = moc_rs_fail(out, EIO, name, "the system kept the other state");
    else { MjText t = {0}; mj_int(&t, "value", (long long)now); *out = mj_end(&t); }
end:
    free(name); free(text); return e;
}

/* ---- keychain {all: true} | {match: text}: items of applications, in the database of securityd. SecItemDelete reaches only the access groups in our signature. ----
   all: groups that belong to an application of a developer team ("ABCDE12345.…") or are shared by such applications ("group.…"); what iOS keeps for itself (accounts, Wi-Fi, pairing) is not touched.
   match: every group whose name contains the text, as documented for clear.keychain. Our own group is always left out. */
#define SQL_DONE 101
static int op_keychain(const char *json, char **out) {
    static const char *const libs[] = {"/usr/lib/libsqlite3.dylib", "libsqlite3.so.0"}, *const tables[] = {"genp", "inet", "cert", "keys"};
    static const char TEAM[] = "(agrp GLOB '[0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z].*' OR agrp GLOB 'group.*') AND agrp NOT GLOB '*com.apple.*'";
    char *match = mj_text(json, "match"), b[PATH_MAX], error[400] = "", sql[700]; int all = mj_true(json, "all"), code = 0; long gone[4] = {0}; void *lib = NULL, *db = NULL, *st = NULL;
    if (all == (match != NULL) || (match && !*match)) { free(match); return moc_rs_fail(out, EINVAL, "keychain", "\"all\": true or \"match\": text expected"); }
    for (int i = 0; i < 2 && !lib; i++) lib = dlopen(libs[i], RTLD_LAZY);
    int (*open_)(const char *, void **, int, const char *), (*prepare)(void *, const char *, int, void **, const char **), (*bind)(void *, int, const char *, int, void (*)(void *)), (*step)(void *), (*finalize)(void *), (*changes)(void *), (*close_)(void *), (*wait_)(void *, int), (*exec)(void *, const char *, void *, void *, char **); const char *(*message)(void *);
    *(void **)&open_ = lib ? dlsym(lib, "sqlite3_open_v2") : NULL; *(void **)&prepare = lib ? dlsym(lib, "sqlite3_prepare_v2") : NULL; *(void **)&bind = lib ? dlsym(lib, "sqlite3_bind_text") : NULL; *(void **)&step = lib ? dlsym(lib, "sqlite3_step") : NULL;
    *(void **)&finalize = lib ? dlsym(lib, "sqlite3_finalize") : NULL; *(void **)&changes = lib ? dlsym(lib, "sqlite3_changes") : NULL; *(void **)&close_ = lib ? dlsym(lib, "sqlite3_close") : NULL; *(void **)&wait_ = lib ? dlsym(lib, "sqlite3_busy_timeout") : NULL;
    *(void **)&exec = lib ? dlsym(lib, "sqlite3_exec") : NULL; *(void **)&message = lib ? dlsym(lib, "sqlite3_errmsg") : NULL;
    const char *path = at("/private/var/Keychains/keychain-2.db", b);
    if (!open_ || !prepare || !bind || !step || !finalize || !changes || !close_ || !wait_ || !exec || !message) { free(match); return moc_rs_fail(out, ENOTSUP, "sqlite3", "not available"); }
    if (access(path, R_OK | W_OK)) { int e = errno; free(match); return moc_rs_fail(out, e, path, NULL); }
    if (open_(path, &db, 2, NULL)) { snprintf(error, sizeof error, "open: %s", db ? message(db) : "no memory"); code = EIO; }      /* 2: read and write, never create */
    if (!code) { wait_(db, 5000); if (exec(db, "BEGIN IMMEDIATE", NULL, NULL, NULL)) { snprintf(error, sizeof error, "begin: %s", message(db)); code = EBUSY; } }
    for (int i = 0; i < 4 && !code; i++) {
        snprintf(sql, sizeof sql, "DELETE FROM %s WHERE agrp <> 'com.xtouchpr.XXTExplorer' AND %s", tables[i], all ? TEAM : "instr(agrp, ?1) > 0"); st = NULL;
        if (prepare(db, sql, -1, &st, NULL) || (match && bind(st, 1, match, -1, NULL)) || step(st) != SQL_DONE) { snprintf(error, sizeof error, "%s: %s", tables[i], message(db)); code = EIO; } else gone[i] = changes(db);
        finalize(st);
    }
    if (db) { if (exec(db, code ? "ROLLBACK" : "COMMIT", NULL, NULL, NULL) && !code) { snprintf(error, sizeof error, "commit: %s", message(db)); code = EIO; exec(db, "ROLLBACK", NULL, NULL, NULL); } close_(db); }
    free(match); if (code) return moc_rs_fail(out, code, path, error);
    MjText t = {0}; long sum = 0; for (int i = 0; i < 4; i++) { mj_int(&t, tables[i], gone[i]); sum += gone[i]; } mj_int(&t, "gone", sum); *out = mj_end(&t); return 0;
}

/* ---- idfav {do: "read" | "renew" | "write", text}: the file of the launch services daemon with the advertising identifier and the identifiers per vendor -> {text: as it was, path} ---- */
static int identifiers(char *path) {                                              /* where iOS 15 keeps it, then older places */
    static const char *const places[] = {"/private/var/containers/Shared/SystemGroup/*/Library/Caches/com.apple.lsdidentifiers.plist", "/private/var/db/lsd/com.apple.lsdidentifiers.plist", "/private/var/mobile/Library/Caches/com.apple.lsdidentifiers.plist"};
    char b[PATH_MAX]; glob_t g; int e = ENOENT;
    for (int i = 0; i < 3; i++) { int r = glob(at(places[i], b), 0, NULL, &g); if (!r) { snprintf(path, PATH_MAX, "%s", g.gl_pathv[0]); globfree(&g); return 0; } if (r == GLOB_ABORTED) e = EACCES; }
    return e;
}
static int has_texts(const char *in, const char *of) {                          /* every <string> of `of` is somewhere in `in` */
    for (const char *p = of, *end; (p = strstr(p, "<string>")); p = end) { end = strstr(p, "</string>"); if (!end) return 0; char *one = strndup(p, (size_t)(end - p) + 9); int hit = one && strstr(in, one); free(one); if (!hit) return 0; }
    return 1;
}
static int op_idfav(const char *json, char **out) {
    char path[PATH_MAX], *how = mj_text(json, "do"), *text = NULL, *want = NULL, *old = NULL; size_t n = 0, m = 0; File f = {0}; int e = 0, attempt; int renew = how && !strcmp(how, "renew"), put = how && !strcmp(how, "write"), look = how && !strcmp(how, "read");
    free(how); if (!renew && !put && !look) return moc_rs_fail(out, EINVAL, "do", "\"read\", \"renew\" or \"write\" expected");
    if (put) {
        text = mj_text(json, "text"); want = text ? plist(text, strlen(text), 0, &m) : NULL; int ours = want && strstr(text, "<key>LS"); free(text);
        if (!ours) { free(want); return moc_rs_fail(out, EINVAL, "text", "not a text that clear.idfav returned"); }
    }
    if ((e = identifiers(path))) { free(want); return moc_rs_fail(out, e, "com.apple.lsdidentifiers.plist", NULL); }
    if ((e = load(path, &f)) || !(old = plist(f.b, f.n, 1, &n))) { free(want); free(f.b); return moc_rs_fail(out, e ? e : EINVAL, path, e ? NULL : "not a property list"); }
    /* The daemon keeps the file in memory and is ended without a chance to write it back. It may just have been writing: look again. */
    for (attempt = 0; !look && !e && attempt < 5; attempt++) {
        if (put) e = save(path, want, m, f.st.st_uid, f.st.st_gid, f.st.st_mode & 07777); else if (unlink(path) && errno != ENOENT) e = errno;
        if (e) break;
        if (end_all("lsd") < 0) { e = EAGAIN; break; }
        struct timespec t = {0, 100000000}; nanosleep(&t, NULL);
        File now = {0}; int r = load(path, &now); size_t k = 0; char *new = r ? NULL : plist(now.b, now.n, 1, &k), *asked = put ? plist(want, m, 1, &k) : NULL; free(now.b);
        int done = put ? new && asked && has_texts(new, asked) : r == ENOENT || (new && strcmp(new, old)); free(new); free(asked);
        if (done) break;
    }
    if (!e && !look && attempt == 5) e = EBUSY;
    free(want); free(f.b); if (e) { free(old); return moc_rs_fail(out, e, path, e == EBUSY ? "the system wrote its own values back" : NULL); }
    MjText t = {0}; mj_set(&t, "text", old); mj_set(&t, "path", path); free(old); *out = mj_end(&t); return 0;
}

/* ---- canvas {do: "read" | "set" | "reset", width, height}: the size the display service draws at -> {width, height, ours} (0 = the display's own). In use after the next respring. ----
   The settings file becomes a link into /var/tmp, which iOS empties when the device starts: a size that makes the screen unreadable is gone after a restart. */
static long member(const char *xml, const char *key) { char k[64]; snprintf(k, sizeof k, "<key>%s</key>", key); const char *p = xml ? strstr(xml, k) : NULL; if (p) { p += strlen(k); p += strspn(p, " \t\r\n"); } return p && !strncmp(p, "<integer>", 9) ? strtol(p + 9, NULL, 10) : 0; }
static int op_canvas(const char *json, char **out) {
    static const char NAME[] = "/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist", DIR_[] = "/private/var/tmp/com.xtouchpr.canvas", FILE_[] = "/private/var/tmp/com.xtouchpr.canvas/com.apple.iokit.IOMobileGraphicsFamily.plist";
    char b1[PATH_MAX], b2[PATH_MAX], b3[PATH_MAX], kept[PATH_MAX], target[PATH_MAX], tmp[PATH_MAX], body[600], *how = mj_text(json, "do"); const char *name = at(NAME, b1), *dir = at(DIR_, b2), *file = at(FILE_, b3); struct stat st;
    int set = how && !strcmp(how, "set"), reset = how && !strcmp(how, "reset"), look = how && !strcmp(how, "read"); free(how);
    if (!set && !reset && !look) return moc_rs_fail(out, EINVAL, "do", "\"read\", \"set\" or \"reset\" expected");
    double w = mj_number(json, "width", 0), h = mj_number(json, "height", 0);
    if (set && !(w >= 1 && h >= 1 && w <= 16384 && h <= 16384)) return moc_rs_fail(out, EINVAL, "canvas", "width and height from 1 to 16384 expected");
    snprintf(kept, sizeof kept, "%s.xtouchpr-kept", name); int there = !lstat(name, &st); ssize_t n = there && S_ISLNK(st.st_mode) ? readlink(name, target, sizeof target - 1) : -1; if (n >= 0) target[n] = 0;
    int ours = n >= 0 && !strcmp(target, file);
    if (set) {
        if (mkdir(dir, 0755) && errno != EEXIST) return moc_rs_fail(out, errno, dir, NULL);
        if (lstat(dir, &st) || !S_ISDIR(st.st_mode)) return moc_rs_fail(out, ENOTDIR, dir, NULL);
        if (!geteuid() && (chown(dir, 501, 501) || chmod(dir, 0755))) return moc_rs_fail(out, errno, dir, NULL);
        snprintf(body, sizeof body, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\t<key>canvas_height</key>\n\t<integer>%d</integer>\n\t<key>canvas_width</key>\n\t<integer>%d</integer>\n</dict>\n</plist>\n", (int)h, (int)w);
        int e = save(file, body, strlen(body), 501, 501, 0644); if (e) return moc_rs_fail(out, e, file, NULL);
        if (!ours) {
            /* The system's own file, for instance of "Display Zoom", comes back with "reset". When one is kept already, this one was made from ours by the system. */
            int second = there && !access(kept, F_OK); if (there && (second ? unlink(name) : rename(name, kept))) return moc_rs_fail(out, errno, kept, NULL);
            snprintf(tmp, sizeof tmp, "%s.xtouchpr", name); unlink(tmp);
            if (symlink(file, tmp) || (!geteuid() && lchown(tmp, 501, 501)) || rename(tmp, name)) { e = errno; unlink(tmp); if (there && !second) rename(kept, name); return moc_rs_fail(out, e, name, NULL); }
        }
    } else if (reset) {
        if (there && unlink(name)) return moc_rs_fail(out, errno, name, NULL);
        if (!lstat(kept, &st) && rename(kept, name)) return moc_rs_fail(out, errno, kept, NULL);
        unlink(file); rmdir(dir);
    }
    if (!look && end_all("cfprefsd") < 0) return moc_rs_fail(out, EAGAIN, "cfprefsd", "the list of processes cannot be read");
    File f = {0}; size_t k = 0; int e = load(name, &f); char *xml = e ? NULL : plist(f.b, f.n, 1, &k); long rw = member(xml, "canvas_width"), rh = member(xml, "canvas_height"); free(xml); free(f.b);
    if (e && e != ENOENT) return moc_rs_fail(out, e, name, NULL);
    if (set && (rw != (long)w || rh != (long)h)) return failf(out, EIO, "%s: %ldx%ld is written there after setting %dx%d", name, rw, rh, (int)w, (int)h);
    MjText t = {0}; mj_int(&t, "width", rw); mj_int(&t, "height", rh); mj_flag(&t, "ours", set || (look && ours)); *out = mj_end(&t); return 0;
}

/* ---- power {how: "reboot" | "halt" | "userspace" | "respring"}: the first three do not come back when they work ---- */
static int op_power(const char *json, char **out) {
    char *how = mj_text(json, "how"); int kind = !how ? -1 : !strcmp(how, "reboot") ? 0 : !strcmp(how, "halt") ? 1 : !strcmp(how, "userspace") ? 2 : !strcmp(how, "respring") ? 3 : -1; free(how);
    if (kind < 0) return moc_rs_fail(out, EINVAL, "how", "\"reboot\", \"halt\", \"userspace\" or \"respring\" expected");
    if (kind == 3) { int n = end_all("backboardd"); if (n > 0) return 0; return moc_rs_fail(out, n ? EAGAIN : ESRCH, "backboardd", NULL); }      /* the display service takes SpringBoard with it */
#if defined(__APPLE__)
    static const uint64_t flags[] = {0x8000000000000000ull, 0x8000000000000008ull, 0x2000000000000000ull};      /* RB2_FULLREBOOT, with RB_HALT, RB2_USERREBOOT */
    int (*launchd)(uint64_t, ...), (*kernel)(int); *(void **)&launchd = dlsym(RTLD_DEFAULT, "reboot3"); *(void **)&kernel = dlsym(RTLD_DEFAULT, "reboot");
    sync(); int e = launchd ? launchd(flags[kind]) : ENOTSUP;
    if (!e) { sleep(20); return moc_rs_fail(out, ETIMEDOUT, "reboot3", "accepted by launchd, but nothing happened for 20 s"); }
    if (kind == 2) return moc_rs_fail(out, e > 0 ? e : EIO, "reboot3 (userspace)", e == EPERM || e == 1 ? "launchd refuses it without com.apple.private.xpc.launchd.userspace-reboot" : NULL);
    sync(); int k = kernel ? kernel(kind == 1 ? 8 : 0) : -1;                      /* RB_HALT, RB_AUTOBOOT */
    int code = k ? kernel ? errno : ENOTSUP : ETIMEDOUT; return failf(out, code, "reboot3: %s; reboot: %s", strerror(e > 0 ? e : EIO), strerror(code));
#else
    return moc_rs_fail(out, ENOTSUP, "power", "only on iOS");
#endif
}

/* ---- package {do: "install", path, force} | {do: "uninstall", bid} | {do: "refresh"}:  by the helper of the installed TrollStore, which signs and registers packages that installd refuses ---- */
static const char *troll(int code) {                                              /* return codes, TrollStore's RootHelper/main.m */
    static const struct { int code; const char *text; } all[] = {{166, "the IPA file cannot be read"}, {167, "the IPA file contains no application"}, {168, "the IPA file cannot be extracted"}, {170, "no container could be made for the application"},
        {171, "an application with this identifier is installed, not by TrollStore; use force"}, {172, "the application has no Info.plist"}, {173, "the application is not signed and TrollStore has no ldid"}, {174, "the main executable is missing"}, {175, "signing failed"},
        {176, "Info.plist lacks required values"}, {177, "marking the application failed"}, {178, "copying the application failed"}, {179, "a system application has this identifier"}, {180, "the main executable is encrypted"}, {181, "registering the application failed"},
        {183, "developer mode could not be switched on"}, {185, "signing failed"}};
    for (size_t i = 0; i < sizeof all / sizeof *all; i++) if (all[i].code == code) return all[i].text;
    return "failed";
}
static int op_package(const char *json, char **out) {
    char *how = mj_text(json, "do"), *path = mj_text(json, "path"), *bid = mj_text(json, "bid"), helper[PATH_MAX], b[PATH_MAX]; int in = how && !strcmp(how, "install"), un = how && !strcmp(how, "uninstall"), fresh = how && !strcmp(how, "refresh"), e = 0, s = 0; pid_t pid = 0; glob_t g;
    if (!fresh && !(in && path && *path == '/') && !(un && bid && *bid && *bid != '-')) { e = moc_rs_fail(out, EINVAL, "package", "{do: \"install\", path} or {do: \"uninstall\", bid} expected"); goto end; }
    if (glob(at("/private/var/containers/Bundle/Application/*/TrollStore.app/trollstorehelper", b), 0, NULL, &g)) { e = moc_rs_fail(out, ENOENT, "trollstorehelper", "TrollStore is not installed"); goto end; }
    snprintf(helper, sizeof helper, "%s", g.gl_pathv[0]); globfree(&g);
    char *const install[] = {helper, (char *)"install", path, NULL}, *const forced[] = {helper, (char *)"install", (char *)"force", path, NULL}, *const uninstall[] = {helper, (char *)"uninstall", bid, NULL}, *const refresh[] = {helper, (char *)"refresh-all", NULL}; const int none[3] = {-1, -1, -1};
    if ((e = moc_rs_spawn(fresh ? refresh : un ? uninstall : mj_true(json, "force") ? forced : install, NULL, "/", none, 0, &pid))) { e = moc_rs_fail(out, e, helper, NULL); goto end; }
    for (;;) {                                                                    /* half an installation is worse than a late one: it goes on when nobody waits any more */
        pid_t r = waitpid(pid, &s, WNOHANG); if (r == pid) break;
        if (r < 0 && errno != EINTR) { e = moc_rs_fail(out, errno, helper, NULL); goto end; }
        if (moc_rs_stopping()) { moc_rs_reap(pid); e = moc_rs_fail(out, ECANCELED, "package", "stopped waiting; TrollStore goes on"); goto end; }
        struct timespec t = {0, 50000000}; nanosleep(&t, NULL);
    }
    int code = WIFEXITED(s) ? WEXITSTATUS(s) : 128 + WTERMSIG(s);
    if (code && code != 182 && code != 184) { e = code == 180 ? ENOEXEC : EIO; failf(out, e, "TrollStore: %s (code %d)", fresh ? "the icon cache was not rebuilt" : un ? "the application was not removed" : troll(code), code); goto end; }      /* 182: needs developer mode, 184: other encrypted parts; both are installed */
    MjText t = {0}; mj_int(&t, "code", code); *out = mj_end(&t);
end:
    free(how); free(path); free(bid); return e;
}

/* ---- the table ---- */
static const struct { const char *name; int (*run)(const char *, char **); int slow; } OPS[] = {{"identity", op_identity, 0}, {"job_submit", moc_job_submit, 0}, {"job_remove", moc_job_remove, 0}, {"job_list", moc_job_list, 0},
    {"app_clear", op_app_clear, 1}, {"keychain", op_keychain, 0}, {"idfav", op_idfav, 0}, {"canvas", op_canvas, 0}, {"power", op_power, 1}, {"package", op_package, 1}, {"caches", op_caches, 1}, {"cookies", op_cookies, 0}, {"setting", op_setting, 0}};      /* slow: never on the only thread of the lasting helper */
int moc_root_system(const char *op, const char *json_in, char **json_out) {
    char *out = NULL; int code = -1;
    for (size_t i = 0; op && i < sizeof OPS / sizeof *OPS; i++) if (!strcmp(op, OPS[i].name)) code = json_in && *mj_space(json_in) == '{' && mj_skip(json_in, 0) ? OPS[i].run(json_in, &out) : moc_rs_fail(&out, EINVAL, op, "the request is not a JSON object");
    if (!code && !out) { MjText t = {0}; out = mj_end(&t); }
    if (code < 0) code = moc_rs_fail(&out, ENOSYS, op ? op : "", "unknown request");
    if (json_out) *json_out = out; else free(out);
    return code;
}

/* ---- a process per call ---- */
static char *read_all(int fd, double seconds, int (*stop)(void), int *why) {      /* until the end of the data or a character 0. *why: ECANCELED, ETIMEDOUT or errno; seconds 0: as long as it takes */
    char *s = malloc(4096); size_t n = 0, cap = 4096; double waited = 0; *why = s ? 0 : ENOMEM;
    while (s) {
        struct pollfd p = {fd, POLLIN, 0}; int r = poll(&p, 1, 100);
        if (r < 0 && errno != EINTR) { *why = errno; break; }
        if (r <= 0) { waited += 0.1; if (stop && stop()) { *why = ECANCELED; break; } if (seconds > 0 && waited >= seconds) { *why = ETIMEDOUT; break; } continue; }
        if (cap - n < 2048) { char *m = realloc(s, cap *= 2); if (!m) { *why = ENOMEM; break; } s = m; }
        ssize_t k = read(fd, s + n, cap - n - 1); if (k < 0 && errno == EINTR) continue;
        if (k < 0) *why = errno;
        if (k <= 0) break;
        n += (size_t)k; if (!s[n - 1]) break;
    }
    if (s) s[n] = 0;
    return s;
}
static int by_process(const char *op, const char *json, char **out, int slow, int (*stop)(void)) {
    char exe[PATH_MAX]; int pair[2], e, s = 0; pid_t pid = 0;
    if ((e = moc_rs_self(exe, sizeof exe))) { moc_rs_fail(out, e, "own path", NULL); return -1; }
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, pair)) { moc_rs_fail(out, errno, "socketpair", NULL); return -1; }
    if (pair[1] < 10) { int far = fcntl(pair[1], F_DUPFD_CLOEXEC, 10); if (far >= 0) { close(pair[1]); pair[1] = far; } }      /* never the number it gets over there: a copy onto itself keeps "close on exec" */
    for (int i = 0; i < 2; i++) { fcntl(pair[i], F_SETFD, FD_CLOEXEC);
#ifdef SO_NOSIGPIPE
        int on = 1; setsockopt(pair[i], SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on);
#endif
    }
    char *const argv[] = {exe, (char *)MOC_RS_ARGUMENT, (char *)op, NULL}; const int fds[3] = {pair[1], pair[1], -1};
    e = moc_rs_spawn(argv, NULL, "/", fds, 1, &pid); close(pair[1]);
    if (e) { close(pair[0]); moc_rs_fail(out, e, "posix_spawn as root", NULL); return -1; }
    int flags = 0;
#ifdef MSG_NOSIGNAL
    flags = MSG_NOSIGNAL;
#endif
    for (size_t n = strlen(json) + 1, i = 0; i < n;) { ssize_t k = send(pair[0], json + i, n - i, flags); if (k > 0) i += (size_t)k; else if (errno != EINTR) break; }
    char *text = read_all(pair[0], slow ? 0 : 30, stop, &e); close(pair[0]);
    if (e) { free(text); moc_rs_reap(pid); return moc_rs_fail(out, e, op, e == ETIMEDOUT ? "the root process did not answer for 30 s" : e == ECANCELED ? "stopped" : NULL); }
    while (waitpid(pid, &s, 0) < 0 && errno == EINTR) {}
    if (WIFSIGNALED(s)) { free(text); return failf(out, EIO, "the root process ended with signal %d", WTERMSIG(s)); }
    if (text && !*text) { free(text); return failf(out, EIO, "the root process ended without an answer (code %d)", WEXITSTATUS(s)); }
    *out = text; return WEXITSTATUS(s);
}
int moc_rs_main(const char *op) {
    int why; char *out = NULL, *json = read_all(0, 30, NULL, &why); if (why || !json) return EIO;
    alone = 1; signal(SIGPIPE, SIG_IGN);
    /* Standard output belongs to the answer: a library that prints must not get into it. */
    int fd = dup(1), null = open("/dev/null", O_WRONLY); if (null >= 0) dup2(null, 1);
    fcntl(fd, F_SETFD, FD_CLOEXEC);
    int code = moc_root_system(op, json, &out); size_t n = out ? strlen(out) : 0;
    for (size_t i = 0; i < n;) { ssize_t k = write(fd, out + i, n - i); if (k > 0) i += (size_t)k; else if (errno != EINTR) break; }
    free(json); free(out); return code & 127;
}
int moc_rs_call(const char *op, const char *json, char **out, int (*stop)(void)) {
    char *mine = NULL, *text = NULL; int code = -1, slow = 0; *out = NULL;
    for (size_t i = 0; i < sizeof OPS / sizeof *OPS; i++) if (!strcmp(op, OPS[i].name)) slow = OPS[i].slow;
    /* "op" becomes the first member. */
    const char *p = json ? mj_space(json) : "{}"; if (*p != '{' || !mj_skip(p, 0)) return moc_rs_fail(out, EINVAL, op, "the request is not a JSON object");
    MjText t = {0}; mj_set(&t, "op", op); p = mj_space(p + 1); if (*p != '}') { mj_puts(&t, ","); mj_puts(&t, p); mine = t.s; } else mine = mj_end(&t);
    if (t.bad || !mine) { free(t.s); return moc_rs_fail(out, ENOMEM, op, NULL); }
#ifndef MOC_ROOT_TEST
    if (geteuid() == 0) { alone = 2; code = moc_root_system(op, mine, &text); *out = text; free(mine); return code; }      /* an engine started by a job */
#endif
    if (!slow && stop) code = moc_root_call("system", mine, &text);
    if (code < 0) { free(text); text = NULL; code = by_process(op, mine, &text, slow, stop); }
    *out = text; free(mine); return code;
}
