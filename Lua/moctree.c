/* Whole folders in one call, see moctree.h. NOT original Lua code. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "moctree.h"
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#ifdef __APPLE__
#include <sys/clonefile.h>
#define NO_LINK_MODE AT_SYMLINK_NOFOLLOW
#else
#define NO_LINK_MODE 0                                       /* refused by older systems; the caller has just seen that it is no link */
#endif
void (*moc_test_fence)(const char *path);
enum { BLOCK = 1 << 20 };
#define FOLDER (O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)

/* A walk keeps one folder open, however deep it is: the names of a folder are read at once, and going up is checked against the folder it came from. */
typedef struct { dev_t dev; ino_t ino; char *names; size_t next, now, end, rel; dev_t to_dev; ino_t to_ino; mode_t mode; struct timespec times[2]; } Level;
typedef struct Walk {
    MocTree *t; Level *lv; int depth, room, dir, to, limit;
    char *rel, *buf; size_t len, cap;
    int (*enter)(struct Walk *, const char *);               /* a folder: before it is opened (dir = the one it is in); -1 = do not go in */
    int (*opened)(struct Walk *, const char *);              /* dir = itself */
    int (*leave)(struct Walk *, const char *);               /* after its content; dir = the one it is in */
    int (*leaf)(struct Walk *, const char *);
    int what; mode_t mode; uid_t uid; gid_t gid;
    int (*put)(void *, const void *, size_t); void *ctx;
    dev_t top_dev; ino_t top_ino;                            /* copy: the folder being made, never read as a source */
} Walk;

static void times_of(const struct stat *s, struct timespec out[2]) {      /* read, changed */
#ifdef __APPLE__
    out[0] = s->st_atimespec; out[1] = s->st_mtimespec;
#else
    out[0] = s->st_atim; out[1] = s->st_mtim;
#endif
}
static int stopped(MocTree *t) { return t && t->stop && t->stop(t->ctx); }
static int same(int fd, dev_t dev, ino_t ino) { struct stat s; return fstat(fd, &s) == 0 && s.st_dev == dev && s.st_ino == ino; }
static int path_add(Walk *w, const char *name) {
    size_t n = strlen(name) + 1, need = w->len + n + 1;
    if (need > w->cap) { size_t cap = need * 2; char *p = realloc(w->rel, cap); if (!p) return ENOMEM; w->rel = p; w->cap = cap; }
    if (w->len) w->rel[w->len++] = '/';
    memcpy(w->rel + w->len, name, n); w->len += n - 1;
    return 0;
}
static void path_cut(Walk *w, size_t n) { w->len = n; if (w->rel) w->rel[n] = 0; }
/* "type, name, zero byte" for every entry of the open folder. */
static int read_names(Walk *w, Level *l) {
    size_t cap = 0; int fd = fcntl(w->dir, F_DUPFD_CLOEXEC, 0), e = 0; struct dirent *d;
    DIR *it = fd < 0 ? NULL : fdopendir(fd);
    if (!it) { e = errno; if (fd >= 0) close(fd); return e; }
    for (errno = 0; (d = readdir(it)); errno = 0) {
        if (!strcmp(d->d_name, ".") || !strcmp(d->d_name, "..")) continue;
        size_t n = strlen(d->d_name) + 1;
        if (l->end + n + 1 > cap) { cap = (l->end + n + 1) * 2 + 1024; char *p = realloc(l->names, cap); if (!p) { e = ENOMEM; break; } l->names = p; }
        l->names[l->end] = (char)d->d_type; memcpy(l->names + l->end + 1, d->d_name, n); l->end += n + 1;
    }
    if (!d && !e) e = errno;
    closedir(it);
    return e;
}
static int push(Walk *w) {                                   /* w->dir has just been opened */
    struct stat s;
    if (w->depth == w->room) { int room = w->room ? w->room * 2 : 16; Level *p = realloc(w->lv, (size_t)room * sizeof *p); if (!p) return ENOMEM; w->lv = p; w->room = room; }
    if (fstat(w->dir, &s)) return errno;
    Level *l = &w->lv[w->depth++]; memset(l, 0, sizeof *l);
    l->dev = s.st_dev; l->ino = s.st_ino; l->mode = s.st_mode; l->rel = w->len; times_of(&s, l->times);
    if (w->to >= 0) { if (fstat(w->to, &s)) return errno; l->to_dev = s.st_dev; l->to_ino = s.st_ino; }
    return read_names(w, l);
}
static int up(int *fd, dev_t dev, ino_t ino) {
    int parent = openat(*fd, "..", FOLDER);
    if (parent < 0) return errno;
    if (!same(parent, dev, ino)) { close(parent); return ESTALE; }      /* the folder was moved meanwhile: this is another place */
    close(*fd); *fd = parent; return 0;
}
static int is_folder(Walk *w, const char *name, int type) {
    struct stat s;
    return type == DT_DIR || (type == DT_UNKNOWN && fstatat(w->dir, name, &s, AT_SYMLINK_NOFOLLOW) == 0 && S_ISDIR(s.st_mode));
}
static int step(Walk *w) {                                   /* one entry or one return to the folder above. -1 = all done */
    Level *l = &w->lv[w->depth - 1]; int e = 0;
    if (stopped(w->t)) return ECANCELED;
    if (l->next < l->end) {
        int type = l->names[l->next]; const char *name = l->names + l->next + 1;
        l->now = l->next + 1; l->next += strlen(name) + 2;
        if ((e = path_add(w, name))) return e;
        if (is_folder(w, name, type)) {
            int fd = -1;
            e = w->enter ? w->enter(w, name) : 0;
            if (e > 0) return e;
            if (e < 0) { path_cut(w, l->rel); return 0; }
            fd = openat(w->dir, name, FOLDER);
            if (fd < 0 && errno == EACCES && (w->what & MOC_TREE_MODE)) { struct stat s; if (!fstatat(w->dir, name, &s, AT_SYMLINK_NOFOLLOW) && !fchmodat(w->dir, name, (s.st_mode & 07777) | 0700, NO_LINK_MODE)) fd = openat(w->dir, name, FOLDER); }
            if (fd >= 0) { close(w->dir); w->dir = fd; if (w->opened && (e = w->opened(w, name))) return e; return push(w); }
            if (errno == ENOENT) { path_cut(w, l->rel); return 0; }
            if (errno != ENOTDIR && errno != ELOOP) return errno;       /* otherwise it is a file or a link by now */
        }
        e = w->leaf(w, name);
        if (!e) path_cut(w, l->rel);
        return e;
    }
    free(l->names); l->names = NULL;
    if (--w->depth == 0) return -1;
    l = &w->lv[w->depth - 1];
    if ((e = up(&w->dir, l->dev, l->ino)) || (w->to >= 0 && (e = up(&w->to, l->to_dev, l->to_ino)))) return e;
    e = w->leave ? w->leave(w, l->names + l->now) : 0;
    if (!e) path_cut(w, l->rel);
    return e;
}
/* Takes w->dir (and w->to). */
static int walk(Walk *w) {
    int e = push(w);
    while (!e) e = step(w);
    if (e > 0 && w->t) snprintf(w->t->at, sizeof w->t->at, "%s", w->rel ? w->rel : "");
    while (w->depth > 0) free(w->lv[--w->depth].names);
    free(w->lv); free(w->rel); free(w->buf); close(w->dir); if (w->to >= 0) close(w->to);
    return e < 0 ? 0 : e;
}
static void begin(MocTree *t) { if (t) t->at[0] = 0; }

/* ---------- remove ---------- */
static int rm_leaf(Walk *w, const char *name) { return unlinkat(w->dir, name, 0) && errno != ENOENT ? errno : 0; }
static int rm_folder(Walk *w, const char *name) { return unlinkat(w->dir, name, AT_REMOVEDIR) && errno != ENOENT ? errno : 0; }
int moc_tree_remove(const char *path, int keep, MocTree *t) {
    struct stat s; Walk w = {.t = t, .to = -1, .leaf = rm_leaf, .leave = rm_folder};
    begin(t);
    if (keep ? stat(path, &s) : lstat(path, &s)) return errno;
    if (!S_ISDIR(s.st_mode)) return keep ? ENOTDIR : unlink(path) ? errno : 0;
    if (!keep) {                                             /* as rm: "." and ".." name a folder somebody stands in, not an entry */
        size_t n = strlen(path); while (n > 1 && path[n - 1] == '/') n--;
        size_t k = n; while (k && path[k - 1] != '/') k--;
        if (n - k && n - k <= 2 && path[k] == '.' && path[n - 1] == '.') return EINVAL;
    }
    if (moc_test_fence) { char *real = keep ? realpath(path, NULL) : NULL; moc_test_fence(real ? real : path); free(real); }
    w.dir = open(path, keep ? FOLDER & ~O_NOFOLLOW : FOLDER);
    if (w.dir < 0) { int e = errno; return !keep && e == EACCES && !rmdir(path) ? 0 : e; }           /* an empty folder needs no reading */
    int e = walk(&w);
    if (!e && !keep && rmdir(path)) e = errno;
    return e;
}

/* ---------- copy: files and folders keep their dates, as in the original (24 Dec 2026); links get new ones ---------- */
static int copy_bytes(int in, int out, char **buf, MocTree *t) {
    if (!*buf && !(*buf = malloc(BLOCK))) return ENOMEM;
    for (;;) {
        if (stopped(t)) return ECANCELED;
        ssize_t n = read(in, *buf, BLOCK);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return n ? errno : 0;
        for (ssize_t i = 0; i < n; ) { ssize_t k = write(out, *buf + i, (size_t)(n - i)); if (k < 0 && errno == EINTR) continue; if (k <= 0) return k ? errno : EIO; i += k; }
    }
}
static int copy_one(int from, const char *name, int follow, int to, const char *new_name, uid_t uid, gid_t gid, char **buf, MocTree *t) {
    struct stat s; int e = 0, in = openat(from, name, O_RDONLY | O_NONBLOCK | O_CLOEXEC | O_NOCTTY | (follow ? 0 : O_NOFOLLOW));
    if (in < 0) return errno;
    if (fstat(in, &s)) { e = errno; close(in); return e; }
    if (!S_ISREG(s.st_mode) && !S_ISCHR(s.st_mode)) { close(in); return S_ISDIR(s.st_mode) ? EISDIR : ENOTSUP; }
    mode_t mode = s.st_mode & 0777; struct timespec when[2]; times_of(&s, when);
#ifdef __APPLE__
    if (S_ISREG(s.st_mode)) {                                /* the file system shares the blocks: any size at once. Elsewhere, or on another volume, byte by byte */
        if (!fclonefileat(in, to, new_name, CLONE_NOOWNERCOPY)) {
            if (!fchmodat(to, new_name, mode, AT_SYMLINK_NOFOLLOW) && !utimensat(to, new_name, when, AT_SYMLINK_NOFOLLOW) && (uid == (uid_t)-1 || !fchownat(to, new_name, uid, gid, AT_SYMLINK_NOFOLLOW))) { close(in); return 0; }
            unlinkat(to, new_name, 0);
        } else if (errno == EEXIST) { close(in); return EEXIST; }
    }
#endif
    int out = openat(to, new_name, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (out < 0) { e = errno; close(in); return e; }
    e = copy_bytes(in, out, buf, t);
    if (!e && uid != (uid_t)-1 && fchown(out, uid, gid)) e = errno;
    if (!e && fchmod(out, mode)) e = errno;
    if (!e) (void)futimens(out, when);
    if (close(out) && !e) e = errno;
    close(in);
    if (e) unlinkat(to, new_name, 0);
    return e;
}
static int copy_link(int from, const char *name, int to, const char *new_name, uid_t uid, gid_t gid) {
    char at[4096]; ssize_t n = readlinkat(from, name, at, sizeof at - 1);
    if (n < 0) return errno;
    at[n] = 0;
    return symlinkat(at, to, new_name) || (uid != (uid_t)-1 && fchownat(to, new_name, uid, gid, AT_SYMLINK_NOFOLLOW)) ? errno : 0;
}
static int cp_leaf(Walk *w, const char *name) {
    int e = copy_one(w->dir, name, 0, w->to, name, w->uid, w->gid, &w->buf, w->t);
    return e == ELOOP ? copy_link(w->dir, name, w->to, name, w->uid, w->gid) : e;
}
static int cp_opened(Walk *w, const char *name) {
    if (mkdirat(w->to, name, 0700)) return errno;
    int fd = openat(w->to, name, FOLDER); if (fd < 0) return errno;
    close(w->to); w->to = fd; return 0;
}
static int cp_rights(int fd, const char *name, mode_t mode, const struct timespec times[2], uid_t uid, gid_t gid) {
    if (uid != (uid_t)-1 && fchownat(fd, name, uid, gid, AT_SYMLINK_NOFOLLOW)) return errno;
    if (fchmodat(fd, name, mode & 07777, NO_LINK_MODE)) return errno;
    (void)utimensat(fd, name, times, AT_SYMLINK_NOFOLLOW); return 0;
}
static int cp_leave(Walk *w, const char *name) { const Level *l = &w->lv[w->depth]; return cp_rights(w->to, name, l->mode, l->times, w->uid, w->gid); }          /* the level it has just left */
/* A folder copied to a place inside itself would find the copy just begun among its own names, level after level, until the disk is full.
   Refused where the paths show it; cp_enter is for what they do not show (a folder that cannot be resolved from here). */
static int inside_itself(const char *from, const char *to) {
    const char *cut = strrchr(to, '/'); size_t n = cut ? (size_t)(cut - to) : 0; char up[PATH_MAX], *a, *b; int in = 0;
    if (n >= sizeof up) return 0;
    if (!cut) strcpy(up, "."); else if (!n) strcpy(up, "/"); else { memcpy(up, to, n); up[n] = 0; }
    if (!(a = realpath(from, NULL))) return 0;
    if ((b = realpath(up, NULL))) { size_t k = strlen(a); in = k == 1 || (!strncmp(a, b, k) && (!b[k] || b[k] == '/')); }
    free(a); free(b); return in;
}
static int cp_enter(Walk *w, const char *name) {
    struct stat s;
    return !fstatat(w->dir, name, &s, AT_SYMLINK_NOFOLLOW) && s.st_dev == w->top_dev && s.st_ino == w->top_ino ? -1 : 0;
}
int moc_tree_copy(const char *from, const char *to, uid_t uid, gid_t gid, MocTree *t) {
    struct stat s; int e; char *buf = NULL; begin(t);
    if (lstat(from, &s)) return errno;
    if (S_ISLNK(s.st_mode)) return copy_link(AT_FDCWD, from, AT_FDCWD, to, uid, gid);
    if (!S_ISDIR(s.st_mode)) { e = copy_one(AT_FDCWD, from, 0, AT_FDCWD, to, uid, gid, &buf, t); free(buf); return e; }
    if (inside_itself(from, to)) return EINVAL;
    Walk w = {.t = t, .to = -1, .enter = cp_enter, .leaf = cp_leaf, .opened = cp_opened, .leave = cp_leave, .uid = uid, .gid = gid};
    if ((w.dir = open(from, FOLDER)) < 0) return errno;
    if (mkdir(to, 0700)) { e = errno; close(w.dir); return e; }
    if ((w.to = open(to, FOLDER)) < 0) { e = errno; close(w.dir); rmdir(to); return e; }
    if (fstat(w.to, &s)) { e = errno; close(w.dir); close(w.to); rmdir(to); return e; }
    w.top_dev = s.st_dev; w.top_ino = s.st_ino;
    if (fstat(w.dir, &s)) { e = errno; close(w.dir); close(w.to); rmdir(to); return e; }
    e = walk(&w);
    if (!e) { struct timespec when[2]; times_of(&s, when); e = cp_rights(AT_FDCWD, to, s.st_mode, when, uid, gid); }
    if (e) { MocTree quiet = {0}; moc_tree_remove(to, 0, &quiet); }
    return e;
}
/* ---------- temporary files ---------- */
static size_t folder_len(const char *path) { const char *cut = strrchr(path, '/'); return cut ? (size_t)(cut - path) + 1 : 0; }
int moc_temp_name(char *out, size_t cap, const char *path) {
    int n = snprintf(out, cap, "%.*s.moctmp-%d-XXXXXX", (int)folder_len(path), path, (int)getpid());
    return n < 0 || (size_t)n >= cap ? ENAMETOOLONG : 0;
}
static size_t digits(const char *s) { return strspn(s, "0123456789"); }
static size_t signs(const char *s) { size_t n = 0; while ((s[n] >= '0' && s[n] <= '9') || (s[n] >= 'A' && s[n] <= 'Z') || (s[n] >= 'a' && s[n] <= 'z')) n++; return n; }
static int temp_owner(const char *s) {                       /* its process, 0 = a form without one, -1 = not one of ours */
    if (!strncmp(s, ".moctmp", 7)) {
        const char *p = s + 7; size_t n = signs(p);
        if (*p != '-') return !p[n] && (n == 6 || n == 12) ? 0 : -1;
        size_t d = digits(++p); if (!d || d > 9 || p[d] != '-') return -1;
        n = signs(p + d + 1); return !p[d + 1 + n] && (n == 6 || n == 12) && atoi(p) > 0 ? atoi(p) : -1;
    }
    size_t n = strlen(s), at = n < 4 ? 0 : n - 4; if (!at || strcmp(s + at, ".tmp")) return -1;
    size_t i = at; while (i && s[i - 1] >= '0' && s[i - 1] <= '9') i--;
    if (i == at || !i || s[--i] != '-') return -1;
    size_t end = i; while (i && s[i - 1] >= '0' && s[i - 1] <= '9') i--;
    if (i == end || end - i > 9 || i < 6 || strncmp(s + i - 5, ".moc-", 5)) return -1;                    /* something has to stand before ".moc-" */
    return atoi(s + i) > 0 ? atoi(s + i) : -1;
}
int moc_temp_age = 86400;
int moc_temp_sweep(const char *path) {
    static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER; static struct { uint64_t folder; time_t at; } seen[64]; static unsigned next;
    char dir[PATH_MAX]; size_t n = folder_len(path); time_t now = time(NULL); int gone = 0, known = 0; struct dirent *d;
    if (n >= sizeof dir) return 0;
    memcpy(dir, n ? path : ".", n ? n : 1); dir[n ? n : 1] = 0;
    int fd = open(dir, FOLDER & ~O_NOFOLLOW); struct stat s; if (fd < 0) return 0;
    if (fstat(fd, &s)) { close(fd); return 0; }
    uint64_t folder = (uint64_t)s.st_ino * 1099511628211u ^ (uint64_t)s.st_dev;
    pthread_mutex_lock(&mu);
    for (int i = 0; i < 64 && !known; i++) if (seen[i].at && seen[i].folder == folder) { known = now - seen[i].at < 86400 && now >= seen[i].at; if (!known) seen[i].at = 0; }
    if (!known) { seen[next % 64].folder = folder; seen[next++ % 64].at = now; }
    pthread_mutex_unlock(&mu);
    DIR *it = known ? NULL : fdopendir(fd); if (!it) { close(fd); return 0; }
    for (int left = 100000; left-- && (d = readdir(it));) {
        int pid = temp_owner(d->d_name); if (pid < 0 || fstatat(fd, d->d_name, &s, AT_SYMLINK_NOFOLLOW) || !(S_ISREG(s.st_mode) || S_ISLNK(s.st_mode))) continue;
        if (now - s.st_mtime <= moc_temp_age || now - s.st_ctime <= moc_temp_age) continue;
        if (pid && (!kill(pid, 0) || errno != ESRCH)) continue;                                            /* it lives, or its number does */
        if (!unlinkat(fd, d->d_name, 0)) gone++;
    }
    closedir(it); return gone;
}

int moc_copy_file(const char *from, const char *to, uid_t uid, gid_t gid, MocTree *t) {
    static _Atomic unsigned serial; char tmp[4200], *buf = NULL; const char *cut = strrchr(to, '/'); int e; begin(t);
    size_t dir = cut ? (size_t)(cut - to) + 1 : 0; if (dir > 4096) return ENAMETOOLONG;
    moc_temp_sweep(to);
    for (int i = 0; ; i++) {
        struct timespec now; clock_gettime(CLOCK_REALTIME, &now);
        snprintf(tmp, sizeof tmp, "%.*s.moctmp-%d-%08lx%04x", (int)dir, to, (int)getpid(), (unsigned long)(now.tv_nsec ^ now.tv_sec << 12) & 0xffffffff, serial++ & 0xffff);
        e = copy_one(AT_FDCWD, from, 1, AT_FDCWD, tmp, uid, gid, &buf, t);
        if (e != EEXIST || i == 100) break;
    }
    free(buf);
    if (!e && rename(tmp, to)) { e = errno; unlink(tmp); }
    return e;
}

/* ---------- rights ---------- */
static int attr(int dir, const char *name, const Walk *w, int link) {
    if ((w->what & MOC_TREE_OWNER) && fchownat(dir, name, w->uid, w->gid, AT_SYMLINK_NOFOLLOW)) return errno;
#ifdef __APPLE__
    link = 0;                                                /* a link has rights of its own there, and gets them: observed in the original, 24 Dec 2026 */
#endif
    return (w->what & MOC_TREE_MODE) && !link && fchmodat(dir, name, w->mode, NO_LINK_MODE) ? errno : 0;
}
static int at_leaf(Walk *w, const char *name) {
    struct stat s; if (fstatat(w->dir, name, &s, AT_SYMLINK_NOFOLLOW)) return errno == ENOENT ? 0 : errno;
    return attr(w->dir, name, w, S_ISLNK(s.st_mode));
}
static int at_opened(Walk *w, const char *name) {             /* lets the owner in while the content is changed */
    struct stat s; (void)name;
    if ((w->what & MOC_TREE_MODE) && !fstat(w->dir, &s) && (s.st_mode & 0700) != 0700) (void)fchmod(w->dir, (s.st_mode & 07777) | 0700);
    return 0;
}
static int at_leave(Walk *w, const char *name) { return attr(w->dir, name, w, 0); }                 /* children first: 0644 takes the way into the folder */
int moc_tree_attr(const char *path, int what, mode_t mode, uid_t uid, gid_t gid, MocTree *t) {
    struct stat s; int e; begin(t);
    Walk w = {.t = t, .to = -1, .leaf = at_leaf, .opened = at_opened, .leave = at_leave, .what = what, .mode = mode & 07777, .uid = uid, .gid = gid};
    if (lstat(path, &s)) return errno;
    if (S_ISDIR(s.st_mode)) {
        if ((w.dir = open(path, FOLDER)) < 0 && errno == EACCES && (what & MOC_TREE_MODE) && !chmod(path, (s.st_mode & 07777) | 0700)) w.dir = open(path, FOLDER);
        if (w.dir < 0) return errno;
        at_opened(&w, "");
        if ((e = walk(&w))) return e;
    }
    return attr(AT_FDCWD, path, &w, S_ISLNK(s.st_mode));
}

/* ---------- list ---------- */
static int ls_put(Walk *w, const char *name) {
    struct stat s; if (fstatat(w->dir, name, &s, AT_SYMLINK_NOFOLLOW)) return errno == ENOENT ? 0 : errno;
    size_t n = MOC_ENTRY_STEP(w->len); union { MocEntry e; char b[1024]; } small; char *p = n <= sizeof small ? small.b : malloc(n); if (!p) return ENOMEM;
    memset(p, 0, n);
    MocEntry e = {(int64_t)s.st_size, (int64_t)s.st_mtime, (uint32_t)s.st_mode, (uint32_t)s.st_uid, (uint32_t)s.st_gid, (uint32_t)w->len};
    memcpy(p, &e, sizeof e); memcpy(p + sizeof e, w->rel, w->len);
    int bad = w->put(w->ctx, p, n); if (p != small.b) free(p);
    return bad;
}
static int ls_enter(Walk *w, const char *name) { int e = ls_put(w, name); return e ? e : w->limit && w->depth >= w->limit ? -1 : 0; }
int moc_tree_list(const char *path, int depth, int (*put)(void *, const void *, size_t), void *ctx, MocTree *t) {
    Walk w = {.t = t, .to = -1, .leaf = ls_put, .enter = ls_enter, .limit = depth, .put = put, .ctx = ctx}; begin(t);
    if ((w.dir = open(path, FOLDER & ~O_NOFOLLOW)) < 0) return errno;
    return walk(&w);
}
