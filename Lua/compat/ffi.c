/* Natives of ffi.lua: pointers, own memory, entry points of the vendored modules. The rest: ffi_lock.c (threads), ffi_apple.c (run loop, dispatch), ffi_system.c (Objective-C, HID, notifications),
   ffi_jscore.c (JavaScriptCore). See compat.h. */
#if defined(__linux__) && !defined(_DEFAULT_SOURCE)
#define _DEFAULT_SOURCE 1        /* the test build uses strict C11 */
#endif
#include "compat.h"
#include "ffi_lock.h"
#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

extern int moc_host_should_stop(void);
extern void moc_lua_poll(lua_State *L);
/* Absent from builds without third_party/ (most host tests): the modules then do not exist. */
extern int luaopen_cffi(lua_State *L) __attribute__((weak));
extern int luaopen_alien_c(lua_State *L) __attribute__((weak));
extern int luaopen_spawn_posix(lua_State *L) __attribute__((weak));
extern int moc_jscore_open(lua_State *L);
extern void moc_apple_open(lua_State *L) __attribute__((weak));
extern void moc_apple_leave(void) __attribute__((weak));
extern void moc_apple_end(void) __attribute__((weak));
extern int moc_load_compat_ffi_alien(lua_State *L), moc_load_compat_ffi_objc(lua_State *L), moc_load_compat_ffi_spawn(lua_State *L);
void moc_compat_ffi(lua_State *L);
void moc_compat_ffi_leave(lua_State *L);

/* What the original answers for a missing or wrong pointer. */
static void *pointer_arg(lua_State *L, int i) { if (!lua_isuserdata(L, i)) luaL_typeerror(L, i, "userdata"); return lua_touserdata(L, i); }
static int l_int_to_pointer(lua_State *L) { lua_pushlightuserdata(L, (void *)(intptr_t)luaL_checkinteger(L, 1)); return 1; }
static int l_pointer_to_int(lua_State *L) { lua_pushinteger(L, lua_isinteger(L, 1) ? lua_tointeger(L, 1) : (lua_Integer)(intptr_t)pointer_arg(L, 1)); return 1; }
/* (pointer [, length]): without a length up to the first zero byte. The memory of this process only; a wrong address crashes, as with ffi. */
static int l_memory_read(lua_State *L) {
  const char *p = pointer_arg(L, 1);
  lua_Integer n = lua_isnoneornil(L, 2) ? -1 : luaL_checkinteger(L, 2);
  luaL_argcheck(L, p, 1, "NULL pointer");
  luaL_argcheck(L, n >= 0 || lua_isnoneornil(L, 2), 2, "invalid length");
  if (n < 0) lua_pushstring(L, p); else lua_pushlstring(L, p, (size_t)n);
  return 1;
}
static int l_memory_write(lua_State *L) {
  void *p = pointer_arg(L, 1);
  size_t n;
  const char *s = luaL_checklstring(L, 2, &n);
  luaL_argcheck(L, p, 1, "NULL pointer");
  memcpy(p, s, n);
  return 0;
}
static int l_call_address(lua_State *L) { luaL_where(L, (int)luaL_optinteger(L, 1, 1)); return 1; }      /* "chunk:line:" of the caller, "" when that is a C function */

static const luaL_Reg GLOBALS[] = {{"int_to_pointer", l_int_to_pointer}, {"pointer_to_int", l_pointer_to_int}, {"memory_read_str", l_memory_read}, {"memory_write_str", l_memory_write}, {"get_call_address", l_call_address}, {NULL, NULL}};

/* (pid, no hang) -> pid, "exited"|"killed"|"stopped", code or nil, reason, errno. Waiting ends with the Stop button, which also ends the child. */
static int l_waitpid(lua_State *L) {
  pid_t pid = (pid_t)luaL_checkinteger(L, 1), got;
  int once = lua_toboolean(L, 2), status = 0;
  long us = 1000;
  while ((got = waitpid(pid, &status, WNOHANG)) == 0 || (got < 0 && errno == EINTR)) {
    if (once) { lua_pushinteger(L, 0); return 1; }
    if (moc_host_should_stop()) { kill(pid, SIGKILL); waitpid(pid, &status, 0); moc_lua_poll(L); }
    if (!moc_lock_sleep(us)) usleep((useconds_t)us);
    if (us < 20000) us *= 2;
  }
  if (got < 0) { int e = errno; lua_pushnil(L); lua_pushstring(L, strerror(e)); lua_pushinteger(L, e); return 3; }
  lua_pushinteger(L, got);
  if (WIFEXITED(status)) { lua_pushliteral(L, "exited"); lua_pushinteger(L, WEXITSTATUS(status)); }
  else if (WIFSIGNALED(status)) { lua_pushliteral(L, "killed"); lua_pushinteger(L, WTERMSIG(status)); }
  else { lua_pushliteral(L, "stopped"); lua_pushinteger(L, WSTOPSIG(status)); }
  return 3;
}
/* Loaders: push the chunk of an embedded file. */
static int chunk(lua_State *L, int (*load)(lua_State *)) { return load(L) ? lua_error(L) : 1; }
static int l_load_alien(lua_State *L) { return chunk(L, moc_load_compat_ffi_alien); }
static int l_load_objc(lua_State *L) { return chunk(L, moc_load_compat_ffi_objc); }
static int l_load_spawn(lua_State *L) { return chunk(L, moc_load_compat_ffi_spawn); }

void moc_compat_ffi(lua_State *L) {
  static const luaL_Reg fns[] = {{"waitpid", l_waitpid}, {"load_alien", l_load_alien}, {"load_objc", l_load_objc}, {"load_spawn", l_load_spawn}, {"jscore", moc_jscore_open}, {NULL, NULL}};
  moc_lock_reset();
  lua_pushglobaltable(L);
  luaL_setfuncs(L, GLOBALS, 0);
  if (moc_apple_open) moc_apple_open(L);
  lua_pop(L, 1);
  luaL_setfuncs(L, fns, 0);
  if (luaopen_cffi) { lua_pushcfunction(L, luaopen_cffi); lua_setfield(L, -2, "ffi"); }
  if (luaopen_alien_c) { lua_pushcfunction(L, luaopen_alien_c); lua_setfield(L, -2, "alien"); }
  if (luaopen_spawn_posix) { lua_pushcfunction(L, luaopen_spawn_posix); lua_setfield(L, -2, "spawn"); }
}
/* The script is over: cancel what still runs, wait for callbacks on other threads. */
void moc_compat_ffi_leave(lua_State *L) {
  if (moc_apple_leave) moc_apple_leave();
  moc_lock_leave(L);
  if (moc_apple_leave) moc_apple_leave();                                /* what a last callback registered */
  if (moc_apple_end) moc_apple_end();
}
