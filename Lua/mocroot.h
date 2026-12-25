/* What the system refuses the app, its root helper does (iOS/RootHelper.c). This is the engine's side: the request, and work on whole folders. NOT original Lua code.
   Every call is made as the app first, so files the app may write stay its own; only EACCES and EPERM lead to the helper. Without a helper the first answer of the system stands. */
#ifndef MOC_ROOT_H
#define MOC_ROOT_H
#include <spawn.h>
#include <stddef.h>
#include <stdint.h>
#include <sys/types.h>
#include "moctree.h"

enum { MR_ID = 1, MR_OPEN, MR_TEMP, MR_TEMP_DIR, MR_STAT, MR_LSTAT, MR_READLINK, MR_REALPATH, MR_STATVFS, MR_ACCESS, MR_MKDIR, MR_RMDIR, MR_UNLINK, MR_REMOVE, MR_RENAME, MR_LINK, MR_SYMLINK, MR_CHMOD, MR_LCHMOD,
       MR_CHOWN, MR_LCHOWN, MR_UTIME, MR_TRUNCATE, MR_MKFIFO, MR_NO_XATTRS, MR_KILL, MR_PROC, MR_MARK, MR_PRIORITY, MR_TREE_REMOVE, MR_TREE_COPY, MR_COPY_FILE, MR_TREE_ATTR, MR_TREE_LIST, MR_CALL, MR_LAST, MR_CANCEL = 1000 };
typedef struct {
    int op; const char *p, *q; int64_t a, b, c, d;           /* paths are absolute. MR_SYMLINK: p = the link, q = its text */
    void *out; size_t room; int exact;                       /* where the answer goes; exact: a struct of `room` bytes, otherwise a text, cut to fit */
    int (*part)(void *, const void *, size_t); void *ctx;    /* answers in pieces (MR_TREE_LIST, MR_CALL) */
    int64_t r; int e, fd; size_t n;                          /* result, errno when r is -1, descriptor or -1, size of the answer */
} MocRootRequest;
extern int moc_root_do(MocRootRequest *) __attribute__((weak));         /* 0 = answered; otherwise there is no helper */
int moc_mobile_attributes(posix_spawnattr_t *at);            /* the other way round, for an engine that is root itself: the process runs as "mobile". Nothing to do in the app */
int moc_root_attributes(posix_spawnattr_t *at);              /* the process started with them runs as root. 0 or errno; the system may still refuse at posix_spawn */
int moc_root_as_app(int on);                                 /* this thread does without the helper; returns the setting before */
int moc_root_ready(void);                                    /* 1 = this thread's refused calls are repeated by a helper that is root */
int moc_root_kill(pid_t pid, int sig);                       /* kill, repeated by the helper on EPERM; pid -1 goes to the helper at once */
int moc_root_priority(int which, id_t who, int value);       /* setpriority, repeated by the helper */
/* libproc about a process of another user: kind 0 proc_pidinfo(pid, flavor, arg), 1 proc_pidfdinfo(pid, arg = descriptor, flavor), 2 proc_pid_rusage(pid, flavor), 3 proc_kmsgbuf, 4 KERN_PROCARGS2. Returns what they return
   (0 or less: nothing). At most 60,000 bytes come from the helper. Apple only. */
int moc_root_proc(int kind, int pid, int flavor, uint64_t arg, void *out, int size);
int moc_proc_call(int kind, int pid, int flavor, uint64_t arg, void *out, int size);        /* without the helper */
int moc_no_xattrs(const char *p);                            /* takes every extended attribute off a file, as whoever calls (p mapped). 0 or errno */
extern int (*moc_fs_stop)(void);                             /* the engine's question "has the script been stopped"; NULL = never */

/* Whole folders, with paths of scripts. 0 or errno. `at`: 1024 bytes for the entry an error happened at, or NULL. Tried as the app, repeated by the helper as ONE request. */
int moc_fs_remove(const char *p, int keep, char *at);
int moc_fs_kind(const char *path, int follow);               /* st_mode & S_IFMT of the entry (follow 0: of a link itself), or -1 and errno */
int moc_fs_copy(const char *from, const char *to, int file); /* file: one file, an existing `to` is replaced */
int moc_fs_attr(const char *p, int what, mode_t mode, uid_t uid, gid_t gid, char *at);
int moc_fs_list(const char *p, int depth, size_t limit, char **records, size_t *size);       /* MocEntry records, free(); more than `limit` entries: E2BIG */
int moc_fs_no_xattrs(const char *p);
/* One extended attribute (op 'l' names, 'p' value, 'w' set, 'd' remove) or the BSD flags ('r' uint32_t into b, 'f' set) of a file; link: of a symbolic link itself. Bytes put into b, 0, or -1 and errno
   (ERANGE: b is too small). moc_mark: p is mapped, the helper is not asked; through the helper at most 60,000 bytes, values of 4,000 bytes. */
ssize_t moc_mark(int op, const char *p, const char *key, void *b, size_t n, int64_t flags, int link);
ssize_t moc_fs_mark(int op, const char *p, const char *key, void *b, size_t n, int64_t flags, int link);
int moc_fs_take(const char *path, const char *home);         /* for the app's own file list, not for scripts: what lies inside `home` and belongs to root becomes the app's. 1 = done */
/* A path that system frameworks can read: `p` (mapped), or a private copy when the app may not read it. The copies are gone after moc_fs_forget (end of the script). */
const char *moc_fs_readable(const char *p, char *buf);       /* buf: MOC_PATH_MAX bytes */
void moc_fs_forget(void);
#endif
