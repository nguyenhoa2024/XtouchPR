/* waitpid of ffi.c for "any child" and for a group: Stop ends the wait and signals nobody (kill(-1) would end every process of the user). The kill call is replaced by a recorder: nothing is ever sent.
   Links with the engine without Lua/compat/ffi.c. */
#define main fuzz_main
#include "fuzz.c"                                                          /* the host functions the engine asks for */
#undef main
#include <unistd.h>
static int asked, stopped;
#define moc_root_kill recorded_kill
#define moc_host_should_stop asked_to_stop
#define moc_lua_poll stop_here
#include "../Lua/compat/ffi.c"
int recorded_kill(int pid, int sig) { (void)sig; asked = pid; return 0; }
int asked_to_stop(void) { return stopped; }
void stop_here(lua_State *L) { if (stopped) luaL_error(L, "stopped"); }
static int call(lua_State *L, lua_Integer pid, int once) { lua_settop(L, 0); lua_pushcfunction(L, l_waitpid); lua_pushinteger(L, pid); lua_pushboolean(L, once); return lua_pcall(L, 2, LUA_MULTRET, 0); }
int main(void) {
  int bad = 0; lua_State *L = luaL_newstate(); pid_t child = fork();
  if (!child) { sleep(2); _exit(3); }
#define CHECK(x) do { if (!(x)) { bad++; printf("FAIL line %d: %s\n", __LINE__, #x); } } while (0)
  CHECK(call(L, -1, 1) == LUA_OK && lua_tointeger(L, 1) == 0);
  stopped = 1; CHECK(call(L, -1, 0) != LUA_OK && asked == 0); CHECK(call(L, 0, 0) != LUA_OK && asked == 0); stopped = 0;
  CHECK(call(L, ((lua_Integer)1 << 32) + child, 1) != LUA_OK);
  CHECK(call(L, -1, 0) == LUA_OK && lua_tointeger(L, 1) == child && lua_tointeger(L, 3) == 3);
  lua_close(L); puts(bad ? "WAITANY FAIL" : "WAITANY OK"); return bad != 0;
}
