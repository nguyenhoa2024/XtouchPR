/* ffi_lock.h: one Lua state, several threads. Scripts can start code on other threads (dispatch_async, C callbacks given to a library). Only the thread that holds the script lock may touch the
   state; the holder lets others in while it sleeps, waits in a run loop, runs foreign code, and at the engine's count hook. Nothing here costs anything until a script uses these functions. */
#ifndef MOC_FFI_LOCK_H
#define MOC_FFI_LOCK_H
#include "lua.h"
#include "lauxlib.h"
#ifdef __cplusplus
extern "C" {
#endif

/* Foreign code called from Lua. begin gives the lock away; end takes it back and raises an error that a callback on this thread left behind. */
typedef struct { lua_State *prev; int on; } MocForeign;
void moc_foreign_begin(lua_State *L, MocForeign *f);
void moc_foreign_end(lua_State *L, MocForeign *f);

/* Foreign code calling Lua. Everything returns 1 = ran, 0 = ran into an error or the script is over, -1 = the lock was not free within wait_ms (< 0: no limit). The main thread must never wait
   long: the script may be waiting for it. */
unsigned moc_script_generation(void);                                    /* current script; store it with the callback */
enum { MOC_CB_NEW = 0,                                                   /* a new coroutine; an error goes to the script log */
       MOC_CB_CALLER = 1 };                                              /* same thread: the coroutine that made the foreign call; moc_foreign_end raises the error */
int moc_callback(unsigned generation, lua_CFunction run, void *arg, int mode, int wait_ms);          /* run(light userdata arg) in protected mode */
int moc_callback_thread(unsigned generation, lua_State *co, int nargs, int wait_ms);                 /* resume co: function and arguments are on its stack; the caller anchors co */
int moc_callback_on(unsigned generation, lua_State *L, int nargs, int nresults, int wait_ms);        /* call the function on top of L, whose owner waits; 0: the error replaces it */

void moc_lock_start(lua_State *L);                                       /* called by every function that can lead to a callback */
void moc_lock_leave(lua_State *L);                                       /* the script ended: waits for running callbacks, refuses later ones */
int moc_lock_sleep(long us);                                             /* sleep and let others in; 0 = this thread does not hold the lock, nothing done */
/* Sleep that ends early when moc_nap_end is called: a script that waits for hours looks ten times a second instead of fifty or two hundred times, and Stop, Pause and a value pushed into a queue
   are still seen at once. At most 100 ms at a time: a signal handler cannot end it. */
#define MOC_NAP_US 100000L
void moc_nap(long us);
void moc_nap_end(void);
void moc_lock_tick(lua_State *L);                                        /* safe point: let waiting callbacks run; raises in a callback whose script ended */
int moc_lock_owned(void);
lua_State *moc_lock_main(void);
/* Run fn(arg) with the lock given away. */
void moc_unlocked(lua_State *L, void (*fn)(void *), void *arg);
extern int (*moc_lock_job)(lua_State *L);                                /* set by ffi_apple.c: starts callbacks that wait for the script to reach a safe point */
void moc_lock_jobs(int n);                                               /* how many are waiting */
void moc_lock_reset(void);                                               /* a new script starts */
int moc_lock_on_main(void);
int moc_lock_ending(void);                                               /* the script is over, its callbacks are being waited for */
extern int moc_lock_wanted;                                              /* cheap test before moc_lock_tick: __atomic_load_n(&moc_lock_wanted, __ATOMIC_RELAXED) */
#ifdef __cplusplus
}
#endif
#endif
