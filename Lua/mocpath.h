/*
** mocpath.h: hard-coded paths of the original app inside scripts. NOT original Lua code.
**
** The original keeps its data in /var/mobile/Media/1ferver. XtouchPR uses exactly that place when the system allows it (iOS/AppScope.swift). When it does not, the home folder is elsewhere
** and every path starting with /var/mobile/Media/1ferver (also /private/var/…, /var/jb/var/…) is redirected there, so scripts written for the original run unchanged.
** A file that calls the system directly with a script's path includes this file AFTER the system headers.
*/
#ifndef MOC_PATH_H
#define MOC_PATH_H
#include <stddef.h>
#include <fcntl.h>
#include <glob.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <dirent.h>
#include <unistd.h>
#include <utime.h>
#define MOC_PATH_MAX 4096
/* Returns p itself when it is not a path of the original; otherwise builds the result in buf (MOC_PATH_MAX bytes). Too long: returns p. */
extern const char *moc_path_map(const char *p, char *buf);
/* home: the real home folder (absolute). NULL or the original path itself: nothing is redirected. */
extern void moc_path_home(const char *home);
#define MOC_P1(p) char a_[MOC_PATH_MAX]; p = moc_path_map(p, a_)
#define MOC_P2(p,q) char a_[MOC_PATH_MAX], b_[MOC_PATH_MAX]; p = moc_path_map(p, a_); q = moc_path_map(q, b_)
static inline int mp_stat(const char *p, struct stat *s){ MOC_P1(p); return stat(p,s); }
static inline int mp_lstat(const char *p, struct stat *s){ MOC_P1(p); return lstat(p,s); }
static inline DIR *mp_opendir(const char *p){ MOC_P1(p); return opendir(p); }
static inline int mp_mkdir(const char *p, mode_t m){ MOC_P1(p); return mkdir(p,m); }
static inline int mp_rmdir(const char *p){ MOC_P1(p); return rmdir(p); }
static inline int mp_remove(const char *p){ MOC_P1(p); return remove(p); }
static inline int mp_unlink(const char *p){ MOC_P1(p); return unlink(p); }
static inline int mp_rename(const char *p, const char *q){ MOC_P2(p,q); return rename(p,q); }
static inline int mp_link(const char *p, const char *q){ MOC_P2(p,q); return link(p,q); }
static inline int mp_symlink(const char *p, const char *q){ MOC_P2(p,q); return symlink(p,q); }
static inline int mp_utime(const char *p, const struct utimbuf *t){ MOC_P1(p); return utime(p,t); }
static inline int mp_chown(const char *p, uid_t u, gid_t g){ MOC_P1(p); return chown(p,u,g); }
static inline int mp_lchown(const char *p, uid_t u, gid_t g){ MOC_P1(p); return lchown(p,u,g); }
static inline int mp_chmod(const char *p, mode_t m){ MOC_P1(p); return chmod(p,m); }
static inline ssize_t mp_readlink(const char *p, char *b, size_t n){ MOC_P1(p); return readlink(p,b,n); }
static inline char *mp_realpath(const char *p, char *b){ MOC_P1(p); return realpath(p,b); }
static inline int mp_statvfs(const char *p, struct statvfs *s){ MOC_P1(p); return statvfs(p,s); }
static inline int mp_glob(const char *p, int f, int (*e)(const char*,int), glob_t *g){ MOC_P1(p); return glob(p,f,e,g); }
static inline int mp_chdir(const char *p){ MOC_P1(p); return chdir(p); }
static inline int mp_open(const char *p, int f, mode_t m){ MOC_P1(p); return open(p,f,m); }
static inline FILE *mp_fopen(const char *p, const char *m){ MOC_P1(p); return fopen(p,m); }
#if defined(__APPLE__) && (!defined(_POSIX_C_SOURCE) || defined(_DARWIN_C_SOURCE))   /* Darwin hides lchmod from strict POSIX files */
static inline int mp_lchmod(const char *p, mode_t m){ MOC_P1(p); return lchmod(p,m); }
#define lchmod(p,m) mp_lchmod(p,m)
#endif
#define stat(p,s) mp_stat(p,s)
#define lstat(p,s) mp_lstat(p,s)
#define opendir(p) mp_opendir(p)
#define mkdir(p,m) mp_mkdir(p,m)
#define rmdir(p) mp_rmdir(p)
#define remove(p) mp_remove(p)
#define unlink(p) mp_unlink(p)
#define rename(p,q) mp_rename(p,q)
#define link(p,q) mp_link(p,q)
#define symlink(p,q) mp_symlink(p,q)
#define utime(p,t) mp_utime(p,t)
#define chown(p,u,g) mp_chown(p,u,g)
#define lchown(p,u,g) mp_lchown(p,u,g)
#define chmod(p,m) mp_chmod(p,m)
#define readlink(p,b,n) mp_readlink(p,b,n)
#define realpath(p,b) mp_realpath(p,b)
#define statvfs(p,s) mp_statvfs(p,s)
#define glob(p,f,e,g) mp_glob(p,f,e,g)
#define chdir(p) mp_chdir(p)
#define MOC_OPEN_3(p,f,m) mp_open(p,f,m)
#define MOC_OPEN_2(p,f) mp_open(p,f,0)
#define MOC_OPEN_N(a,b,c,N,...) N
#define open(...) MOC_OPEN_N(__VA_ARGS__,MOC_OPEN_3,MOC_OPEN_2,0)(__VA_ARGS__)
#define fopen(p,m) mp_fopen(p,m)
#endif
