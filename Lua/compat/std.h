/* Shared by the C files of the std part. */
#ifndef MOC_COMPAT_STD_H
#define MOC_COMPAT_STD_H
#include <stddef.h>
#include <sys/types.h>
#include "lua.h"
#include "lauxlib.h"
/* Runs the engine's hook once: raises on Stop/os.exit, waits while paused, delivers signals. Call it at least every 100 ms in blocking code. */
extern void moc_lua_poll(lua_State *L);
extern int moc_host_should_stop(void) __attribute__((weak));
/* 1 in a child made by posix.fork: only this thread exists there, the host must not be called. */
extern int moc_std_forked;
void moc_std_track(pid_t pid);                               /* a child process this script started */
void moc_std_untrack(pid_t pid);
void moc_std_leave(lua_State *L);                            /* from moc_compat_leave */
/* Waits for `pid` without blocking Stop. Same result as waitpid. */
pid_t moc_std_waitpid(lua_State *L, pid_t pid, int *status, int options);
extern void (*moc_file_before_read)(lua_State *L, int file);  /* Lua/liolib.c: called before a file handle is read */
/* Waits until `fd` is ready for `events` (poll flags). A non-blocking fd returns at once. */
void moc_std_wait_fd(lua_State *L, int fd, short events);
int moc_std_fd_mine(int fd);                                  /* std_posix.c: this script made the descriptor, it is closed after its end; returns fd */
void moc_std_fd_lose(int fd);                                /* closed, or something else owns it now */
void moc_std_fd_change(int fd);                              /* before a script closes or replaces it: 0, 1 and 2 are put back after its end */
void moc_std_fds_end(void);                                  /* after lua_close */
/* std_proc.c. Everything these change in the process is put back when the script ends. */
ssize_t moc_std_put(int fd, const char *s, size_t n);        /* write() without SIGPIPE */
int moc_std_setenv(const char *name, const char *value, int over);      /* value NULL: unsetenv */
char *moc_std_setlocale(int category, const char *locale);
void moc_std_keep_limit(int resource);
void moc_std_keep_umask(void);
void moc_std_posix(lua_State *L);                            /* std_posix.c: luaopen_posix_* functions into the table on the top of the stack */
void moc_std_libs(lua_State *L);                             /* std_libs.c: cjson, lfs, bit32, zlib, lzma */
void moc_std_rsa(lua_State *L);                              /* std_rsa.c */
void moc_std_plist(lua_State *L);                            /* std_plist.c */
void moc_std_file(lua_State *L);                             /* std_file.c */
void moc_std_proc(lua_State *L);                             /* std_proc.c: processes, signals, popen */
void moc_std_more(lua_State *L);                             /* std_more.c: what the programs of std_more.lua ask the system */
#endif
