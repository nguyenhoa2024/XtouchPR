/*
** mocpath.h: paths of scripts. NOT original Lua code.
**
** The original keeps its data in /var/mobile/Media/1ferver. XtouchPR uses exactly that place when the system allows it (iOS/AppScope.swift). When it does not, the home folder is elsewhere
** and every path starting with /var/mobile/Media/1ferver (also /private/var/…, /var/jb/var/…) is redirected there, so scripts written for the original run unchanged.
** The original runs as root. What the system refuses the app (EACCES, EPERM) is repeated by the root helper, see mocroot.h.
** A file that calls the system directly with a script's path includes this file AFTER the system headers; the wrappers are in mocroot.c.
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
/* Returns p itself when nothing has to change; otherwise builds the result in buf (MOC_PATH_MAX bytes). Too long: returns p. */
extern const char *moc_path_map(const char *p, char *buf);
/* home: the real home folder (absolute). NULL or the original path itself: nothing is redirected. */
extern void moc_path_home(const char *home);
/* A working directory only root may enter: kept by name, relative paths are joined to it (chdir below). NULL = the real one of the process. */
extern void moc_path_folder(const char *folder);
extern int moc_path_here(char *buf, size_t cap);             /* 1: there is one, buf = its name */
#define MOC_P1(p) char a_[MOC_PATH_MAX]; p = moc_path_map(p, a_)
#define MOC_P2(p,q) char a_[MOC_PATH_MAX], b_[MOC_PATH_MAX]; p = moc_path_map(p, a_); q = moc_path_map(q, b_)
extern int mp_stat(const char *p, struct stat *s);
extern int mp_lstat(const char *p, struct stat *s);
extern int mp_statvfs(const char *p, struct statvfs *s);
extern int mp_access(const char *p, int m);
extern DIR *mp_opendir(const char *p);
extern int mp_mkdir(const char *p, mode_t m);
extern int mp_mkfifo(const char *p, mode_t m);
extern int mp_rmdir(const char *p);
extern int mp_remove(const char *p);
extern int mp_unlink(const char *p);
extern int mp_rename(const char *p, const char *q);
extern int mp_link(const char *p, const char *q);
extern int mp_symlink(const char *p, const char *q);
extern int mp_utime(const char *p, const struct utimbuf *t);
extern int mp_chown(const char *p, uid_t u, gid_t g);
extern int mp_lchown(const char *p, uid_t u, gid_t g);
extern int mp_chmod(const char *p, mode_t m);
extern int mp_truncate(const char *p, off_t n);
extern ssize_t mp_readlink(const char *p, char *b, size_t n);
extern char *mp_realpath(const char *p, char *b);
extern int mp_glob(const char *p, int f, int (*e)(const char*,int), glob_t *g);
extern int mp_chdir(const char *p);
extern char *mp_getcwd(char *b, size_t n);
extern int mp_open(const char *p, int f, mode_t m);
extern FILE *mp_fopen(const char *p, const char *m);
extern int mp_mkstemp(char *t);
extern char *mp_mkdtemp(char *t);
extern int moc_temp_file(char *t, mode_t mode);              /* mkstemp and fchmod in one */
extern int mp_fchmod(int fd, mode_t m);                      /* files that came from the helper belong to root: these ask it by the file's name */
extern int mp_fchown(int fd, uid_t u, gid_t g);
#define stat(p,s) mp_stat(p,s)
#define lstat(p,s) mp_lstat(p,s)
#define statvfs(p,s) mp_statvfs(p,s)
#define access(p,m) mp_access(p,m)
#define opendir(p) mp_opendir(p)
#define mkdir(p,m) mp_mkdir(p,m)
#define mkfifo(p,m) mp_mkfifo(p,m)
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
#ifdef __APPLE__
extern int mp_lchmod(const char *p, mode_t m);
#define lchmod(p,m) mp_lchmod(p,m)
#endif
#define truncate(p,n) mp_truncate(p,n)
#define readlink(p,b,n) mp_readlink(p,b,n)
#define realpath(p,b) mp_realpath(p,b)
#define glob(p,f,e,g) mp_glob(p,f,e,g)
#define chdir(p) mp_chdir(p)
#define getcwd(b,n) mp_getcwd(b,n)
#define mkstemp(t) mp_mkstemp(t)
#define mkdtemp(t) mp_mkdtemp(t)
#define fchmod(f,m) mp_fchmod(f,m)
#define fchown(f,u,g) mp_fchown(f,u,g)
#define MOC_OPEN_3(p,f,m) mp_open(p,f,m)
#define MOC_OPEN_2(p,f) mp_open(p,f,0)
#define MOC_OPEN_N(a,b,c,N,...) N
#define open(...) MOC_OPEN_N(__VA_ARGS__,MOC_OPEN_3,MOC_OPEN_2,0)(__VA_ARGS__)
#define fopen(p,m) mp_fopen(p,m)
#endif
