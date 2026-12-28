/* See ffi_lock.h. */
#if defined(__linux__) && !defined(_DEFAULT_SOURCE)
#define _DEFAULT_SOURCE 1        /* the test build uses strict C11 */
#endif
#include "ffi_lock.h"
#include <errno.h>
#include <pthread.h>
#include <stdatomic.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

extern int moc_host_should_stop(void);
extern void moc_host_log(const char *msg);
#include "HostPool.h"
extern void moc_lua_hook_rearm(lua_State *L);                            /* Lua/lmochook.c */
extern int moc_std_forked;                                               /* Lua/compat/std_proc.c */
#if defined(__APPLE__)
extern void *CFRunLoopGetCurrent(void);
extern void CFRunLoopStop(void *loop);
static int on_main(void) { return pthread_main_np(); }
#elif defined(__linux__)
#include <sys/syscall.h>
static int on_main(void) { return getpid() == (pid_t)syscall(SYS_gettid); }
#else
static int on_main(void) { return 0; }
#endif

static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t cv = PTHREAD_COND_INITIALIZER;
static atomic_int on, closing;
static int over, held, active, waiting, jobs;                                 /* all below: guarded by mu, or by holding the script lock */
static unsigned long turns;
static atomic_uint generation = 1;
static pthread_t script;
static lua_State *M, *S;                                                 /* main coroutine; service coroutine, only used for short protected calls */
static _Thread_local lua_State *calling;                                 /* coroutine whose foreign call this thread is executing */
static _Thread_local int mine;                                           /* this thread holds the script lock */
static _Thread_local int failed;                                         /* a callback inside that call left an error */
static const char k_alive = 0, k_error = 0, k_service = 0;
int moc_lock_wanted;
int (*moc_lock_job)(lua_State *L);

static void refresh(void) { __atomic_store_n(&moc_lock_wanted, waiting > 0 || closing || jobs > 0, __ATOMIC_RELAXED); }
void moc_lock_jobs(int n) { pthread_mutex_lock(&mu); jobs = n; refresh(); pthread_mutex_unlock(&mu); if (n > 0) moc_nap_end(); }
static void nap(int ms) {
  struct timespec t;
  clock_gettime(CLOCK_REALTIME, &t);
  t.tv_nsec += (long)ms * 1000000L; t.tv_sec += t.tv_nsec / 1000000000L; t.tv_nsec %= 1000000000L;
  pthread_cond_timedwait(&cv, &mu, &t);
}
static double seconds(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
/* mu is locked. A callback gives up when the script ends. */
static int take(int ms, int callback) {
  double end = seconds() + ms / 1000.0;
  waiting++; refresh();
  while (held && !(callback && closing)) {
    double left = ms < 0 ? 1 : end - seconds();
    if (left <= 0) break;
    nap(left > 0.1 ? 100 : (int)(left * 1000) + 1);
  }
  waiting--; refresh();
  if (held || (callback && closing)) return 0;
  held = mine = 1; turns++;
  return 1;
}
static void give(void) {
  pthread_mutex_lock(&mu);
  held = mine = 0;
  if (waiting || closing) pthread_cond_broadcast(&cv);
  pthread_mutex_unlock(&mu);
}
static void take_back(void) { pthread_mutex_lock(&mu); take(-1, 0); pthread_mutex_unlock(&mu); }

int moc_lock_owned(void) { return mine; }
lua_State *moc_lock_main(void) { return M; }
unsigned moc_script_generation(void) { return generation; }
int moc_lock_ending(void) { return closing; }

void moc_lock_start(lua_State *L) {
  if (on || over) return;
  lua_rawgeti(L, LUA_REGISTRYINDEX, LUA_RIDX_MAINTHREAD); M = lua_tothread(L, -1); lua_pop(L, 1);
  S = lua_newthread(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_service);
  lua_newtable(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_alive);
  lua_pushboolean(L, 0); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_error);    /* the key exists from now on: storing an error needs no memory */
  calling = NULL; failed = 0;
  pthread_mutex_lock(&mu);
  on = held = mine = 1; closing = active = waiting = jobs = 0; script = pthread_self(); refresh();
  pthread_mutex_unlock(&mu);
}
void moc_lock_leave(lua_State *L) {
  (void)L;
  if (on) {
    pthread_mutex_lock(&mu);
    closing = 1; held = mine = 0; refresh(); pthread_cond_broadcast(&cv);
    while (active > 0) nap(100);
    generation++; on = held = closing = jobs = 0; refresh();
    pthread_mutex_unlock(&mu);
  }
  over = 1; M = S = NULL; moc_lock_job = NULL;
}
void moc_lock_reset(void) { over = 0; }                                  /* a new script starts */

void moc_foreign_begin(lua_State *L, MocForeign *f) {
  moc_lock_start(L);
  f->on = on; f->prev = calling;
  if (!f->on) return;
  calling = L;
  give();
}
void moc_foreign_end(lua_State *L, MocForeign *f) {
  if (!f->on) return;
  int e = errno;
  take_back();
  calling = f->prev; errno = e;
  if (failed) {
    failed = 0;
    luaL_checkstack(L, 2, NULL);
    lua_rawgetp(L, LUA_REGISTRYINDEX, &k_error);
    lua_pushboolean(L, 0); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_error);
    lua_error(L);
  }
}
/* An Objective-C exception must not cross Lua's frames: it becomes a Lua error here. */
extern int moc_objc_try(void (*fn)(void *), void *arg, void **exception) __attribute__((weak));      /* ffi_objc.m */
extern int moc_objc_raise(lua_State *L, void *exception) __attribute__((weak));                      /* ffi_apple.c */
void moc_unlocked(lua_State *L, void (*fn)(void *), void *arg) {
  MocForeign f;
  void *exception = NULL;
  int thrown = 0;
  moc_foreign_begin(L, &f);
  if (moc_objc_try) thrown = moc_objc_try(fn, arg, &exception); else fn(arg);
  moc_foreign_end(L, &f);
  if (thrown && moc_objc_raise) moc_objc_raise(L, exception);
}

static int thread_new(lua_State *L) {
  lua_State *co = lua_newthread(L);
  if (M) lua_sethook(co, lua_gethook(M), lua_gethookmask(M), lua_gethookcount(M));
  lua_rawgetp(L, LUA_REGISTRYINDEX, &k_alive);
  lua_pushvalue(L, -2); lua_pushboolean(L, 1); lua_rawset(L, -3);
  lua_pop(L, 1);
  return 1;
}
static int thread_drop(lua_State *L) {                                   /* (coroutine) */
  lua_rawgetp(L, LUA_REGISTRYINDEX, &k_alive);
  lua_pushvalue(L, 1); lua_pushnil(L); lua_rawset(L, -3);
  return 0;
}
static void report(lua_State *L) {                                       /* error at the top of L; keeps it */
  const char *m = lua_type(L, -1) == LUA_TSTRING ? lua_tostring(L, -1) : NULL;
  if (m && !closing && !moc_host_should_stop()) moc_host_log(m);
}
/* 1: the lock is taken, leave() gives it back. 2: this thread has it already (foreign code that was called without giving it away, a getter of a JavaScript object for one, calls Lua): waiting
   for it would wait for ever. */
static _Thread_local int nested;
static int enter(unsigned g, int same, int ms) {
  if (mine) {
    if (!on || g != generation || nested >= 60) return 0;                /* every level is a coroutine of its own, so Lua's count of C calls does not end a recursion */
    nested++;
    return 2;
  }
  pthread_mutex_lock(&mu);
  int ok = on && g == generation && !(closing && !same);
  if (ok) {
    active++;
    if (!take(ms, !same)) { active--; pthread_cond_broadcast(&cv); ok = closing ? 0 : -1; }
  }
  pthread_mutex_unlock(&mu);
  return ok;
}
static void leave(int how) {
  if (how == 2) { nested--; return; }
  pthread_mutex_lock(&mu);
  active--; held = mine = 0; pthread_cond_broadcast(&cv);
  pthread_mutex_unlock(&mu);
}

int moc_callback(unsigned g, lua_CFunction run, void *arg, int mode, int ms) {
  lua_State *from = calling, *L = from;
  int same = from != NULL && mode == MOC_CB_CALLER, ok, how;
  if (from && failed) return 0;                                          /* the foreign function is finishing after an error */
  if ((how = enter(g, from != NULL, ms)) <= 0) return how;
  ok = 0;
  calling = NULL;
  if (!same) {
    L = NULL;
    lua_pushcfunction(S, thread_new);
    if (lua_pcall(S, 0, 1, 0) == LUA_OK) L = lua_tothread(S, -1);
    lua_pop(S, 1);
  }
  if (L && lua_checkstack(L, 8)) {
    lua_pushcfunction(L, run); lua_pushlightuserdata(L, arg);
    ok = lua_pcall(L, 1, 0, 0) == LUA_OK;
    if (!ok && same) {
      lua_rawsetp(L, LUA_REGISTRYINDEX, &k_error); failed = 1;
#if defined(__APPLE__)
      CFRunLoopStop(CFRunLoopGetCurrent());                              /* the script may be waiting in a run loop: let it return and see the error */
#endif
    } else if (!ok) { report(L); lua_pop(L, 1); }
  }
  if (!same && L) {
    lua_pushcfunction(S, thread_drop); lua_pushthread(L); lua_xmove(L, S, 1);
    if (lua_pcall(S, 1, 0, 0) != LUA_OK) lua_pop(S, 1);
  }
  calling = from;
  leave(how);
  return ok;
}
int moc_callback_thread(unsigned g, lua_State *co, int nargs, int ms) {
  lua_State *from = calling;
  int n = 0, how = enter(g, from != NULL, ms), rc;
  if (how <= 0) return how;
  calling = NULL;
  rc = LUA_ERRRUN;
  if (lua_status(co) == LUA_OK && lua_gettop(co) > nargs && lua_checkstack(co, 4)) {     /* otherwise the script resumed or closed it itself */
    rc = lua_resume(co, NULL, nargs, &n);
    if (rc == LUA_OK || rc == LUA_YIELD) lua_pop(co, n); else report(co);
  }
  calling = from;
  leave(how);
  return rc == LUA_OK || rc == LUA_YIELD;
}

int moc_callback_on(unsigned g, lua_State *L, int nargs, int nresults, int ms) {
  lua_State *from = calling;
  int how = enter(g, from != NULL, ms), rc;
  if (how <= 0) return how;
  calling = NULL;
  rc = lua_pcall(L, nargs, nresults, 0);
  calling = from;
  leave(how);
  return rc == LUA_OK;
}

void moc_lock_tick(lua_State *L) {
  if (!moc_lock_owned()) return;
  if (moc_lock_job && pthread_equal(script, pthread_self())) moc_lock_job(L);
  int gone = 0;
  pthread_mutex_lock(&mu);
  if (waiting) {
    unsigned long t = turns;
    held = mine = 0; pthread_cond_broadcast(&cv);
    while (waiting && turns == t) nap(5);
    take(-1, 0);
  }
  gone = closing && !pthread_equal(script, pthread_self());
  pthread_mutex_unlock(&mu);
  if (gone) { moc_lua_hook_rearm(L); luaL_error(L, "script ended"); }
}
static pthread_mutex_t nap_mu = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t nap_cv; static unsigned nap_asked, nap_seen;
static void nap_setup(void) {
  pthread_condattr_t a; pthread_condattr_init(&a);
#if !defined(__APPLE__)
  pthread_condattr_setclock(&a, CLOCK_MONOTONIC);
#endif
  pthread_cond_init(&nap_cv, &a); pthread_condattr_destroy(&a);
}
static pthread_once_t nap_once = PTHREAD_ONCE_INIT;
void moc_nap(long us) {
  if (us <= 0) return;
  if (us < 2000 || moc_std_forked) { usleep((useconds_t)us); return; }                            /* a forked child has nobody who wakes it, and maybe a mutex that is locked for ever */
  if (us > MOC_NAP_US) us = MOC_NAP_US;
  pthread_once(&nap_once, nap_setup);
  pthread_mutex_lock(&nap_mu);
  if (nap_asked == nap_seen) {                                                                    /* asked since the last time: do not sleep over it */
    struct timespec t = {us / 1000000, us % 1000000 * 1000};
#if defined(__APPLE__)
    pthread_cond_timedwait_relative_np(&nap_cv, &nap_mu, &t);
#else
    struct timespec n; clock_gettime(CLOCK_MONOTONIC, &n); t.tv_sec += n.tv_sec; t.tv_nsec += n.tv_nsec; if (t.tv_nsec >= 1000000000L) { t.tv_nsec -= 1000000000L; t.tv_sec++; }
    pthread_cond_timedwait(&nap_cv, &nap_mu, &t);
#endif
  }
  nap_seen = nap_asked;
  pthread_mutex_unlock(&nap_mu);
}
void moc_nap_end(void) { pthread_once(&nap_once, nap_setup); pthread_mutex_lock(&nap_mu); nap_asked++; pthread_cond_broadcast(&nap_cv); pthread_mutex_unlock(&nap_mu); }

int moc_lock_sleep(long us) {
  if (!moc_lock_owned()) return 0;
  give(); moc_nap(us); take_back();
  return 1;
}
int moc_lock_on_main(void) { return on_main(); }
