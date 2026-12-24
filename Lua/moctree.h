/* Whole folders in one call: remove, copy, change rights, list. Used by the engine itself and, for what the system refuses it, by its root helper (iOS/RootHelper.c). NOT original Lua code.
   Works by descriptor: a link is handled as the link it is and never followed below the path that was named. Paths are taken as they are (no mapping, see mocpath.h). */
#ifndef MOC_TREE_H
#define MOC_TREE_H
#include <stddef.h>
#include <stdint.h>
#include <sys/types.h>
typedef struct {
    int (*stop)(void *); void *ctx;                          /* asked for every entry and every megabyte; nonzero ends the work with ECANCELED. NULL = never */
    char at[1024];                                           /* after an error: the entry it happened at, below the folder ("" = the folder itself) */
} MocTree;
/* All return 0 or an errno value. */
int moc_tree_remove(const char *path, int keep, MocTree *t);                                        /* keep: only what is inside; `path` may then be a link to a folder */
int moc_tree_copy(const char *from, const char *to, uid_t uid, gid_t gid, MocTree *t);              /* `to` must not exist; removed again after an error. uid, gid: owner of the copies, -1 = whoever copies */
int moc_copy_file(const char *from, const char *to, uid_t uid, gid_t gid, MocTree *t);              /* one file; an existing `to` is replaced in one step at the end */
enum { MOC_TREE_MODE = 1, MOC_TREE_OWNER = 2 };
int moc_tree_attr(const char *path, int what, mode_t mode, uid_t uid, gid_t gid, MocTree *t);       /* everything inside, then the folder. A link gets the rights itself (Darwin), what it leads to stays as it is */
/* One record per entry, a folder before its content: MocEntry, the path below the folder, a zero byte, padding to 8 bytes. put() gets whole records; nonzero ends the list with that errno. */
typedef struct { int64_t size, mtime; uint32_t mode, uid, gid, length; } MocEntry;                  /* length: of the path without the zero byte */
#define MOC_ENTRY_STEP(length) ((sizeof(MocEntry) + (size_t)(length) + 8) & ~(size_t)7)
int moc_tree_list(const char *path, int depth, int (*put)(void *, const void *, size_t), void *ctx, MocTree *t);        /* depth 1 = the folder only, 0 = no limit */
/* NULL in the app. Only the test programs set it (tests/hoststub.c): called before a folder is emptied or every process gets a signal; it ends the program when the target is not the test's own. */
extern void (*moc_test_fence)(const char *path);
#endif
