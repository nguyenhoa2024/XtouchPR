/* SQLite databases the app may not write itself. SQLite reaches files through a "VFS"; the one of the system opens files by name as the app, and Apple's makes calls of its own on top that fail for
   files of root (seen on iOS 15.8: "disk I/O error" at the first CREATE TABLE). This is a small VFS of ours, "moc-root", used only for such databases: names go through mocpath.h and with that to the
   root helper, everything else is plain read, write, sync and lock on the open file. Locks, journal, WAL and shared memory follow SQLite's documented file protocol, so that other programs can use the
   same database at the same time (tests/roothelper/sqlite.lua). Databases the app can write never come here. The structures are SQLite's stable interface (sqlite3.h, public domain). */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include "mocpath.h"                                         /* after every system header */
#include "mocroot.h"
#ifndef F_OFD_SETLK
#define F_OFD_SETLK 90                                       /* Darwin: in the kernel since iOS 13, in the headers later */
#define F_OFD_GETLK 92
#endif
#ifndef O_NOFOLLOW
#define O_NOFOLLOW 0
#endif

/* ---------- the interface ---------- */
typedef void (*fn)(void);
typedef struct Methods Methods;
typedef struct { const Methods *m; } File;
struct Methods {
    int version; int (*close)(File *); int (*read)(File *, void *, int, int64_t); int (*write)(File *, const void *, int, int64_t); int (*truncate)(File *, int64_t); int (*sync)(File *, int); int (*size)(File *, int64_t *);
    int (*lock)(File *, int); int (*unlock)(File *, int); int (*reserved)(File *, int *); int (*control)(File *, int, void *); int (*sector)(File *); int (*device)(File *);
    int (*shm_map)(File *, int, int, int, void volatile **); int (*shm_lock)(File *, int, int, int); void (*shm_barrier)(File *); int (*shm_unmap)(File *, int);
};
typedef struct Vfs Vfs;
struct Vfs {
    int version, file, longest; Vfs *next; const char *name; void *data;
    int (*open_)(Vfs *, const char *, File *, int, int *); int (*remove_)(Vfs *, const char *, int); int (*access_)(Vfs *, const char *, int, int *); int (*full)(Vfs *, const char *, int, char *);
    fn dl[4]; int (*random)(Vfs *, int, char *); int (*sleep_)(Vfs *, int); int (*time_)(Vfs *, double *); int (*error)(Vfs *, int, char *); int (*time64)(Vfs *, int64_t *);
};
extern Vfs *sqlite3_vfs_find(const char *) __attribute__((weak));
extern int sqlite3_vfs_register(Vfs *, int) __attribute__((weak));
enum { OK = 0, BUSY = 5, NOMEM = 7, IOERR = 10, FULL = 13, CANTOPEN = 14 };
enum { E_READ = IOERR | 1 << 8, E_SHORT = IOERR | 2 << 8, E_WRITE = IOERR | 3 << 8, E_FSYNC = IOERR | 4 << 8, E_TRUNCATE = IOERR | 6 << 8, E_FSTAT = IOERR | 7 << 8, E_UNLOCK = IOERR | 8 << 8, E_RDLOCK = IOERR | 9 << 8,
       E_DELETE = IOERR | 10 << 8, E_RESERVED = IOERR | 14 << 8, E_LOCK = IOERR | 15 << 8, E_CLOSE = IOERR | 16 << 8, E_SHMOPEN = IOERR | 18 << 8, E_SHMSIZE = IOERR | 19 << 8, E_SHMLOCK = IOERR | 20 << 8, E_SHMMAP = IOERR | 21 << 8,
       E_NOENT = IOERR | 23 << 8 };
enum { READONLY = 1, READWRITE = 2, CREATE = 4, EXCLUSIVE = 0x10, MAIN_DB = 0x100, MAIN_JOURNAL = 0x800, SUPER_JOURNAL = 0x4000, WAL = 0x80000 };
enum { NONE, SHARED, RESERVED, PENDING, EXCLUSIVE_LOCK };
#define PENDING_AT 0x40000000                                /* the file format reserves these bytes for locks */
#define RESERVED_AT (PENDING_AT + 1)
#define SHARED_AT (PENDING_AT + 2)
enum { SHARED_SIZE = 510, SHM_LOCKS = 120, SHM_USED = 128 };

typedef struct Db {
    File base; int fd, level, posix, new_name, persist; char *path; struct Db *next; dev_t dev; ino_t ino;
    int shm; void **map; int maps, map_size;
} Db;
static _Thread_local int t_errno;                            /* of the last failure: sqlite3_system_errno */
static int bad(int code) { t_errno = errno; return code; }

/* ---------- locks ---------- */
/* Locks belong to the open file, not to the process: two connections of one script exclude each other, and closing one keeps the locks of the other. A system without them gets the older kind; then a
   database can be open only once in this process. */
static int no_ofd;
static pthread_mutex_t list_mu = PTHREAD_MUTEX_INITIALIZER; static Db *list;
static int lock(Db *d, int fd, int type, off_t at, off_t n) {            /* 0, BUSY or -1 */
    struct flock k; memset(&k, 0, sizeof k); k.l_type = (short)type; k.l_whence = SEEK_SET; k.l_start = at; k.l_len = n; int r;
    do r = fcntl(fd, d->posix ? F_SETLK : F_OFD_SETLK, &k); while (r == -1 && errno == EINTR);
    if (r == -1) t_errno = errno;
    return r != -1 ? 0 : errno == EACCES || errno == EAGAIN || errno == ENOLCK || errno == ETIMEDOUT || errno == EBUSY ? BUSY : -1;
}
static int f_lock(File *f, int want) {
    Db *d = (Db *)f; int r;
    if (d->level >= want) return OK;
    if (want == SHARED || (want == EXCLUSIVE_LOCK && d->level < PENDING)) {
        if ((r = lock(d, d->fd, want == SHARED ? F_RDLCK : F_WRLCK, PENDING_AT, 1))) return r > 0 ? BUSY : E_LOCK;
        if (want == EXCLUSIVE_LOCK) d->level = PENDING;
    }
    if (want == SHARED) {
        r = lock(d, d->fd, F_RDLCK, SHARED_AT, SHARED_SIZE); int e = t_errno;
        if (lock(d, d->fd, F_UNLCK, PENDING_AT, 1) && !r) { lock(d, d->fd, F_UNLCK, SHARED_AT, SHARED_SIZE); return E_UNLOCK; }
        if (r) { t_errno = e; return r > 0 ? BUSY : E_RDLOCK; }
    } else if ((r = want == RESERVED ? lock(d, d->fd, F_WRLCK, RESERVED_AT, 1) : lock(d, d->fd, F_WRLCK, SHARED_AT, SHARED_SIZE))) return r > 0 ? BUSY : E_LOCK;
    d->level = want; return OK;
}
static int f_unlock(File *f, int want) {
    Db *d = (Db *)f; if (d->level <= want) return OK;
    if (want == SHARED) {
        if (d->level == EXCLUSIVE_LOCK && lock(d, d->fd, F_RDLCK, SHARED_AT, SHARED_SIZE)) return E_RDLOCK;
        if (lock(d, d->fd, F_UNLCK, PENDING_AT, 2)) return E_UNLOCK;                              /* and the reserved byte next to it */
    } else if (lock(d, d->fd, F_UNLCK, 0, 0)) return E_UNLOCK;
    d->level = want; return OK;
}
static int f_reserved(File *f, int *out) {
    Db *d = (Db *)f; *out = d->level > SHARED; if (*out) return OK;
    struct flock k; memset(&k, 0, sizeof k); k.l_type = F_WRLCK; k.l_whence = SEEK_SET; k.l_start = RESERVED_AT; k.l_len = 1;
    if (fcntl(d->fd, d->posix ? F_GETLK : F_OFD_GETLK, &k) == -1) return bad(E_RESERVED);
    *out = k.l_type != F_UNLCK; return OK;
}

/* ---------- data ---------- */
static int f_read(File *f, void *buf, int n, int64_t at) {
    Db *d = (Db *)f; char *p = buf; int left = n;
    while (left > 0) { ssize_t k = pread(d->fd, p, (size_t)left, (off_t)at); if (k < 0 && errno == EINTR) continue; if (k < 0) return bad(E_READ); if (!k) break; p += k; at += k; left -= (int)k; }
    if (!left) return OK;
    memset(p, 0, (size_t)left); return E_SHORT;
}
static int f_write(File *f, const void *buf, int n, int64_t at) {
    Db *d = (Db *)f; const char *p = buf;
    while (n > 0) { ssize_t k = pwrite(d->fd, p, (size_t)n, (off_t)at); if (k < 0 && errno == EINTR) continue; if (k <= 0) return bad(k < 0 && errno != ENOSPC && errno != EDQUOT ? E_WRITE : FULL); p += k; at += k; n -= (int)k; }
    return OK;
}
static int f_truncate(File *f, int64_t n) { int r; do r = ftruncate(((Db *)f)->fd, (off_t)n); while (r && errno == EINTR); return r ? bad(E_TRUNCATE) : OK; }
static int f_size(File *f, int64_t *out) { struct stat s; if (fstat(((Db *)f)->fd, &s)) return bad(E_FSTAT); *out = s.st_size; return OK; }
static void sync_folder(const char *path) {                  /* a new or removed name reaches the disk; not every system can, so nobody depends on it */
    char dir[MOC_PATH_MAX]; const char *s = strrchr(path, '/'); size_t n = s ? (size_t)(s - path) : 0; if (n >= sizeof dir) return;
    memcpy(dir, path, n); dir[n] = 0;
    int fd = open(n ? dir : s ? "/" : ".", O_RDONLY | O_DIRECTORY | O_CLOEXEC, 0); if (fd >= 0) { (void)fsync(fd); close(fd); }
}
static int f_sync(File *f, int flags) {
    Db *d = (Db *)f; int r = -1;
#ifdef F_FULLFSYNC
    if ((flags & 15) == 3) r = fcntl(d->fd, F_FULLFSYNC, 0);
#endif
    (void)flags;
    if (r == -1 && fsync(d->fd)) return bad(E_FSYNC);
    if (d->new_name) { sync_folder(d->path); d->new_name = 0; }
    return OK;
}
static int f_control(File *f, int op, void *arg) {
    Db *d = (Db *)f;
    switch (op) {
        case 1: *(int *)arg = d->level; return OK;           /* SQLITE_FCNTL_LOCKSTATE */
        case 4: *(int *)arg = t_errno; return OK;            /* LAST_ERRNO */
        case 5: return OK;                                   /* SIZE_HINT */
        case 10: if (*(int *)arg < 0) *(int *)arg = d->persist; else d->persist = *(int *)arg; return OK;       /* PERSIST_WAL */
        default: return 12;                                  /* SQLITE_NOTFOUND */
    }
}
static int f_sector(File *f) { (void)f; return 4096; }
static int f_device(File *f) { (void)f; return 0x1000; }     /* POWERSAFE_OVERWRITE, as SQLite's own */

/* ---------- shared memory of the WAL: a file "-shm" next to the database ---------- */
static mode_t rights(const Db *d, uid_t *uid, gid_t *gid) { struct stat s; if (fstat(d->fd, &s)) return 0644; *uid = s.st_uid; *gid = s.st_gid; return s.st_mode & 0777; }
static int shm_open_(Db *d) {
    char p[MOC_PATH_MAX]; uid_t uid = (uid_t)-1; gid_t gid = (gid_t)-1; mode_t mode = rights(d, &uid, &gid); struct stat s; int r;
    if ((size_t)snprintf(p, sizeof p, "%s-shm", d->path) >= sizeof p) return CANTOPEN;
    if ((d->shm = open(p, O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC, mode)) < 0) return bad(CANTOPEN);
    if (!fstat(d->shm, &s) && s.st_uid != uid && s.st_size == 0) (void)fchown(d->shm, uid, gid);
    r = lock(d, d->shm, F_WRLCK, SHM_USED, 1);               /* nobody else has it open: what it holds is from a program that is gone */
    if (!r && ftruncate(d->shm, 3)) r = -1;
    if (r >= 0) r = lock(d, d->shm, F_RDLCK, SHM_USED, 1);
    if (!r) return OK;
    int e = t_errno; close(d->shm); d->shm = -1; t_errno = e; return r > 0 ? BUSY : E_SHMLOCK;
}
static int f_shm_map(File *f, int region, int size, int extend, void volatile **out) {
    Db *d = (Db *)f; struct stat s; int r; *out = NULL;
    if (d->shm < 0 && (r = shm_open_(d))) return r;
    if (region >= d->maps) {
        off_t need = (off_t)(region + 1) * size;
        if (fstat(d->shm, &s)) return bad(E_SHMSIZE);
        if (s.st_size < need) {
            if (!extend) return OK;
            for (off_t at = s.st_size / 4096; at < need / 4096; at++) if (pwrite(d->shm, "", 1, at * 4096 + 4095) != 1) return bad(E_SHMSIZE);      /* real blocks: a hole on a full disk would end the program */
        }
        void **m = realloc(d->map, (size_t)(region + 1) * sizeof *m); if (!m) return NOMEM;
        d->map = m; d->map_size = size;
        while (d->maps <= region) {
            void *p = mmap(NULL, (size_t)size, PROT_READ | PROT_WRITE, MAP_SHARED, d->shm, (off_t)d->maps * size); if (p == MAP_FAILED) return bad(E_SHMMAP);
            d->map[d->maps++] = p;
        }
    }
    *out = d->map[region]; return OK;
}
static int f_shm_lock(File *f, int at, int n, int flags) {   /* 1 unlock, 2 lock, 4 shared, 8 exclusive */
    Db *d = (Db *)f; int r = d->shm < 0 ? -1 : lock(d, d->shm, flags & 1 ? F_UNLCK : flags & 4 ? F_RDLCK : F_WRLCK, SHM_LOCKS + at, n);
    return !r ? OK : r > 0 ? BUSY : E_SHMLOCK;
}
static void f_shm_barrier(File *f) { (void)f; __atomic_thread_fence(__ATOMIC_SEQ_CST); }
static int f_shm_unmap(File *f, int remove_it) {
    Db *d = (Db *)f; char p[MOC_PATH_MAX]; if (d->shm < 0) return OK;
    for (int i = 0; i < d->maps; i++) munmap(d->map[i], (size_t)d->map_size);
    free(d->map); d->map = NULL; d->maps = 0;
    if (remove_it && lock(d, d->shm, F_WRLCK, SHM_USED, 1) == 0 && (size_t)snprintf(p, sizeof p, "%s-shm", d->path) < sizeof p) (void)unlink(p);        /* only when nobody else has it open */
    close(d->shm); d->shm = -1; return OK;
}

/* ---------- files ---------- */
static int f_close(File *f) {
    Db *d = (Db *)f; f_shm_unmap(f, 0); f_unlock(f, NONE);
    pthread_mutex_lock(&list_mu); for (Db **p = &list; *p; p = &(*p)->next) if (*p == d) { *p = d->next; break; }
    pthread_mutex_unlock(&list_mu);
    int r = close(d->fd); free(d->path); d->path = NULL; d->base.m = NULL; return r ? bad(E_CLOSE) : OK;
}
static const Methods FILES = {2, f_close, f_read, f_write, f_truncate, f_sync, f_size, f_lock, f_unlock, f_reserved, f_control, f_sector, f_device, f_shm_map, f_shm_lock, f_shm_barrier, f_shm_unmap};
static Vfs *system_vfs;
static int v_open(Vfs *v, const char *path, File *f, int flags, int *got) {
    (void)v; f->m = NULL;
    if (!path || !(flags & (MAIN_DB | MAIN_JOURNAL | SUPER_JOURNAL | WAL))) return system_vfs->open_(system_vfs, path, f, flags, got);        /* temporary files */
    Db *d = (Db *)f; int fl = O_CLOEXEC | O_NOFOLLOW | (flags & READWRITE ? O_RDWR : O_RDONLY) | (flags & CREATE ? O_CREAT : 0) | (flags & EXCLUSIVE ? O_EXCL : 0); mode_t mode = 0644; uid_t uid = (uid_t)-1; gid_t gid = (gid_t)-1; struct stat s;
    if (flags & (MAIN_JOURNAL | WAL)) {                      /* belongs to whoever owns the database, with its rights */
        char db[MOC_PATH_MAX]; const char *cut = strrchr(path, '-'); size_t n = cut ? (size_t)(cut - path) : 0;
        if (n && n < sizeof db) { memcpy(db, path, n); db[n] = 0; if (!stat(db, &s)) { mode = s.st_mode & 0777; uid = s.st_uid; gid = s.st_gid; } }
    }
    int fd = open(path, fl, mode);
    if (fd < 0 && (flags & READWRITE) && errno != EISDIR && errno != ELOOP) { flags = (flags & ~(READWRITE | CREATE | EXCLUSIVE)) | READONLY; fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW, 0); }
    if (fd < 0) return bad(CANTOPEN);
    if (fstat(fd, &s)) { int r = bad(E_FSTAT); close(fd); return r; }
    if (uid != (uid_t)-1 && s.st_uid != uid && s.st_size == 0) (void)fchown(fd, uid, gid);
    memset(d, 0, sizeof *d); d->fd = fd; d->shm = -1; d->dev = s.st_dev; d->ino = s.st_ino; d->new_name = (flags & CREATE) && !(flags & MAIN_DB);
    if (!(d->path = strdup(path))) { close(fd); return NOMEM; }
    if (flags & MAIN_DB) {
        struct flock k; memset(&k, 0, sizeof k); k.l_type = F_RDLCK; k.l_whence = SEEK_SET; k.l_start = PENDING_AT; k.l_len = 1;
        d->posix = no_ofd || (fcntl(fd, F_OFD_GETLK, &k) == -1 && (errno == EINVAL || errno == ENOTTY || errno == ENOTSUP));
        pthread_mutex_lock(&list_mu); int twice = 0; if (d->posix) for (Db *o = list; o; o = o->next) twice |= o->dev == d->dev && o->ino == d->ino;
        if (!twice) { d->next = list; list = d; }
        pthread_mutex_unlock(&list_mu);
        if (twice) { close(fd); free(d->path); errno = EBUSY; return bad(CANTOPEN); }
    }
    d->base.m = &FILES; if (got) *got = flags;
    return OK;
}
static int v_remove(Vfs *v, const char *path, int sync) {
    (void)v; if (unlink(path)) return bad(errno == ENOENT ? E_NOENT : E_DELETE);
    if (sync) sync_folder(path);
    return OK;
}
static int v_access(Vfs *v, const char *path, int how, int *out) {       /* 0 exists, 1 read and write, 2 read */
    struct stat s; (void)v; *out = how ? access(path, how == 1 ? R_OK | W_OK : R_OK) == 0 : stat(path, &s) == 0 && (!S_ISREG(s.st_mode) || s.st_size > 0); return OK;
}
static int v_full(Vfs *v, const char *path, int n, char *out) {          /* without links: every program must find the same journal */
    char real[MOC_PATH_MAX], dir[MOC_PATH_MAX]; const char *name = strrchr(path, '/'); size_t k = name ? (size_t)(name - path) : 0; int r; (void)v;
    if (realpath(path, real)) r = snprintf(out, (size_t)n, "%s", real);
    else {
        if (k >= sizeof dir) return CANTOPEN;
        memcpy(dir, path, k); dir[k] = 0;
        if (!realpath(k ? dir : name ? "/" : ".", real)) return bad(CANTOPEN);
        r = snprintf(out, (size_t)n, "%s/%s", strcmp(real, "/") ? real : "", name ? name + 1 : path);
    }
    return r < 0 || r >= n ? CANTOPEN : OK;
}
static int v_error(Vfs *v, int n, char *out) { (void)v; if (n > 0 && out) snprintf(out, (size_t)n, "%s", strerror(t_errno)); return t_errno; }

/* Is this a database the app may not write, so that ours is needed? The files next to it count too. Only asked, never opened: closing a database takes the locks other connections of this process hold. */
static int denied(const char *p, int mode) { return faccessat(AT_FDCWD, p, mode, AT_EACCESS) && (errno == EACCES || errno == EPERM); }
static int refused(const char *path, int write) {
    char p[MOC_PATH_MAX]; const char *const with[] = {"", "-journal", "-wal", "-shm"}; const char *s = strrchr(path, '/'); size_t n = s ? (size_t)(s - path) : 0; int need = 0;
    if (n >= sizeof p) return 0;
    for (size_t i = 0; i < 4 && !need; i++) {
        if ((size_t)snprintf(p, sizeof p, "%s%s", path, with[i]) >= sizeof p) break;
        need = denied(p, write ? R_OK | W_OK : R_OK);
    }
    if (!need && write) { memcpy(p, path, n); p[n] = 0; need = denied(n ? p : s ? "/" : ".", W_OK); }
    return need;
}
int moc_sqlite_vfs(void);
int moc_sqlite_uri(const char *path, int write, char *out, size_t cap);
/* 0 = "moc-root" can be used in this program. */
int moc_sqlite_vfs(void) {
    static Vfs ours; static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER; int ok;
    pthread_mutex_lock(&mu);
    if (!ours.name && sqlite3_vfs_find && sqlite3_vfs_register && (system_vfs = sqlite3_vfs_find(NULL)) && system_vfs->version >= 1) {
        ours = *system_vfs; if (ours.version > 2) ours.version = 2;                                  /* sleep, time and random numbers stay the system's */
        ours.next = NULL; ours.data = NULL; ours.name = "moc-root"; if (ours.file < (int)sizeof(Db)) ours.file = (int)sizeof(Db);
        if (ours.longest < 1024) ours.longest = 1024;
        ours.open_ = v_open; ours.remove_ = v_remove; ours.access_ = v_access; ours.full = v_full; ours.error = v_error;
        if (sqlite3_vfs_register(&ours, 0)) ours.name = NULL;
    }
#ifndef __APPLE__
    no_ofd = getenv("MOC_SQLITE_POSIX") != NULL;             /* only tests set it: the older kind of locks */
#endif
    ok = ours.name != NULL; pthread_mutex_unlock(&mu); return !ok;
}
/* 1: open `out` with SQLITE_OPEN_URI instead of `path` (mapped already). */
int moc_sqlite_uri(const char *path, int write, char *out, size_t cap) {
    if (*path == ':' || !*path || !refused(path, write) || !moc_root_ready() || moc_sqlite_vfs()) return 0;
    char full[MOC_PATH_MAX]; size_t n = 0;
    if (v_full(NULL, path, sizeof full, full)) { if (*path != '/' || strlen(path) >= sizeof full) return 0; strcpy(full, path); }     /* no such folder: opening it says so */
    n = (size_t)snprintf(out, cap, "file:");
    for (const char *p = full; *p; p++) {
        if (n + 4 + sizeof "?vfs=moc-root" > cap) return 0;
        if (strchr("%?#", *p) || (unsigned char)*p < 33) n += (size_t)snprintf(out + n, cap - n, "%%%02X", (unsigned char)*p); else out[n++] = *p;
    }
    snprintf(out + n, cap - n, "?vfs=moc-root"); return 1;
}
