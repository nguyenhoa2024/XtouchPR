/* CFRunLoop*, dispatch_* and what the other files of this part share (ffi_apple.h). Behaviour of the original as seen from outside: callbacks run on their real thread or queue, each in its own
   coroutine, one at a time with the script; dispatch_sync runs on the calling coroutine and raises the error of the function; errors in the other callbacks do not reach the script. */
#include "ffi_apple.h"
#ifdef MOC_HAS_DISPATCH
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

#if defined(__APPLE__)
typedef dispatch_qos_class_t QosClass;
#else
typedef unsigned QosClass;
#endif
typedef double Time;
typedef signed long Index;
typedef unsigned char Bool;
extern Ref CFRunLoopGetCurrent(void), CFRunLoopGetMain(void);
extern Time CFAbsoluteTimeGetCurrent(void), CFRunLoopGetNextTimerFireDate(Ref loop, Ref mode);
extern void CFRunLoopRun(void), CFRunLoopStop(Ref loop), CFRunLoopWakeUp(Ref loop), CFRunLoopAddCommonMode(Ref loop, Ref mode), CFRunLoopPerformBlock(Ref loop, Ref mode, void (^block)(void));
extern int32_t CFRunLoopRunInMode(Ref mode, Time seconds, Bool handled);
extern Bool CFRunLoopIsWaiting(Ref loop);
extern Bool CFRunLoopContainsSource(Ref loop, Ref item, Ref mode), CFRunLoopContainsObserver(Ref loop, Ref item, Ref mode), CFRunLoopContainsTimer(Ref loop, Ref item, Ref mode);
extern void CFRunLoopAddSource(Ref loop, Ref item, Ref mode), CFRunLoopAddObserver(Ref loop, Ref item, Ref mode), CFRunLoopAddTimer(Ref loop, Ref item, Ref mode);
extern void CFRunLoopRemoveSource(Ref loop, Ref item, Ref mode), CFRunLoopRemoveObserver(Ref loop, Ref item, Ref mode), CFRunLoopRemoveTimer(Ref loop, Ref item, Ref mode);
extern Ref CFRunLoopTimerCreateWithHandler(Ref allocator, Time date, Time interval, unsigned long flags, Index order, void (^block)(Ref timer));
extern Ref CFRunLoopObserverCreateWithHandler(Ref allocator, unsigned long activities, Bool repeats, Index order, void (^block)(Ref observer, unsigned long activity));
extern Bool CFRunLoopTimerDoesRepeat(Ref t), CFRunLoopTimerIsValid(Ref t), CFRunLoopObserverDoesRepeat(Ref o), CFRunLoopObserverIsValid(Ref o);
extern Time CFRunLoopTimerGetInterval(Ref t), CFRunLoopTimerGetNextFireDate(Ref t);
extern Index CFRunLoopTimerGetOrder(Ref t), CFRunLoopObserverGetOrder(Ref o);
extern unsigned long CFRunLoopObserverGetActivities(Ref o);
extern void CFRunLoopTimerInvalidate(Ref t), CFRunLoopTimerSetNextFireDate(Ref t, Time date), CFRunLoopObserverInvalidate(Ref o), CFRunLoopSourceInvalidate(Ref s);
typedef struct { Index version; void *info; const void *(*retain)(const void *); void (*release)(const void *); Ref (*describe)(const void *); Bool (*equal)(const void *, const void *); unsigned long (*hash)(const void *);
  void (*schedule)(void *, Ref, Ref); void (*cancel)(void *, Ref, Ref); void (*perform)(void *); } SourceContext;
extern Ref CFRunLoopSourceCreate(Ref allocator, Index order, SourceContext *context);
extern const Ref kCFRunLoopDefaultMode, kCFRunLoopCommonModes;
extern Ref CFStringCreateWithBytes(Ref allocator, const unsigned char *bytes, Index length, uint32_t encoding, Bool external);
extern dispatch_queue_t dispatch_get_current_queue(void);
extern int moc_host_should_stop(void);
extern void moc_lua_poll(lua_State *L);

/* ---------- arguments ---------- */
void *moc_ptr_arg(lua_State *L, int i) { if (lua_type(L, i) != LUA_TLIGHTUSERDATA) luaL_typeerror(L, i, "userdata"); return lua_touserdata(L, i); }
void *moc_ptr_opt(lua_State *L, int i) { return lua_isnoneornil(L, i) ? NULL : moc_ptr_arg(L, i); }
void *moc_ptr_any(lua_State *L, int i) { return lua_isinteger(L, i) ? (void *)(intptr_t)lua_tointeger(L, i) : moc_ptr_arg(L, i); }
void moc_ptr_push(lua_State *L, const void *p) { if (p) lua_pushlightuserdata(L, (void *)(uintptr_t)p); else lua_pushnil(L); }
Ref moc_string_ref(lua_State *L, int i) {
  size_t n;
  const char *s = luaL_checklstring(L, i, &n);
  Ref r = CFStringCreateWithBytes(NULL, (const unsigned char *)s, (Index)n, 0x08000100, 0);
  if (!r) luaL_argerror(L, i, "UTF-8 text expected");
  return r;
}
static Ref loop_arg(lua_State *L, int i) { Ref r = moc_ptr_opt(L, i); return r ? r : CFRunLoopGetCurrent(); }
static Ref item_arg(lua_State *L, int i) { Ref r = moc_ptr_arg(L, i); if (!r) luaL_argerror(L, i, "userdata expected, got NULL"); return r; }
static Ref mode_arg(lua_State *L, int i) {                              /* Core Foundation knows the common modes by address, not by text */
  if (lua_isnoneornil(L, i)) return CFRetain(kCFRunLoopDefaultMode);
  return strcmp(luaL_checkstring(L, i), "kCFRunLoopCommonModes") ? moc_string_ref(L, i) : CFRetain(kCFRunLoopCommonModes);
}

/* ---------- kept functions ---------- */
MocKept *moc_keep(lua_State *L, int i) {
  moc_lock_start(L);
  lua_pushvalue(L, i);
  int ref = luaL_ref(L, LUA_REGISTRYINDEX);
  MocKept *k = malloc(sizeof *k);
  if (!k) { luaL_unref(L, LUA_REGISTRYINDEX, ref); luaL_error(L, "not enough memory"); }
  k->ref = ref; k->script = moc_script_generation();
  return k;                                                              /* stays allocated: system objects may hold it longer than the script lives */
}
static int kept_run(lua_State *L) {
  MocKeptCall *c = lua_touserdata(L, 1);
  luaL_checkstack(L, 12, NULL);
  if (c->kept->ref == LUA_NOREF) return 0;                               /* taken away while the call waited for the script */
  lua_rawgeti(L, LUA_REGISTRYINDEX, c->kept->ref);
  int n = c->push ? c->push(L, c->arg) : 0;
  lua_call(L, n, c->nresults);
  if (c->result) c->result(L, c->arg);
  return 0;
}
int moc_kept_run(MocKeptCall *c, int ms) { return moc_callback(c->kept->script, kept_run, c, MOC_CB_NEW, ms); }
typedef struct { int count, once; MocKept *kept; void *const *args; } Pointers;
static int push_pointers(lua_State *L, void *arg) {
  Pointers *p = arg;
  if (p->once) { luaL_unref(L, LUA_REGISTRYINDEX, p->kept->ref); p->kept->ref = LUA_NOREF; }      /* the function is on the stack already */
  for (int i = 0; i < p->count; i++) lua_pushlightuserdata(L, p->args[i]);
  return p->count;
}

/* Main thread: wait briefly for the script; when it is busy in one long call, run the block at its next safe point instead of blocking the interface. */
#define MAIN_WAIT 50
typedef struct Later { struct Later *next; dispatch_block_t block; } Later;
static pthread_mutex_t later_mu = PTHREAD_MUTEX_INITIALIZER;
static Later *later_first, **later_last = &later_first;
static int later_count;
static void later_add(dispatch_block_t block) {
  Later *l = malloc(sizeof *l);
  if (!l) return;
  l->next = NULL; l->block = Block_copy(block);
  pthread_mutex_lock(&later_mu);
  *later_last = l; later_last = &l->next; moc_lock_jobs(++later_count);
  pthread_mutex_unlock(&later_mu);
}
static Later *later_take(void) {
  pthread_mutex_lock(&later_mu);
  Later *l = later_first;
  later_first = NULL; later_last = &later_first; later_count = 0; moc_lock_jobs(0);
  pthread_mutex_unlock(&later_mu);
  return l;
}
static int later_run(lua_State *L) {                                     /* safe point of the script */
  (void)L;
  for (Later *l = later_take(), *next; l; l = next) { next = l->next; dispatch_async(dispatch_get_main_queue(), l->block); Block_release(l->block); free(l); }
  return 0;
}
static void later_drop(void) { for (Later *l = later_take(), *next; l; l = next) { next = l->next; Block_release(l->block); free(l); } }

void moc_kept_call(MocKept *k, int once, int count, void *const *args) {
  Pointers p = {count, once, k, args};
  MocKeptCall c = {k, push_pointers, NULL, 0, &p};
  if (k->ref == LUA_NOREF || moc_kept_run(&c, moc_lock_on_main() ? MAIN_WAIT : -1) >= 0) return;
  void *copy[8] = {0};
  for (int i = 0; i < count && i < 8; i++) copy[i] = args[i];
  void *a0 = copy[0], *a1 = copy[1], *a2 = copy[2], *a3 = copy[3];
  later_add(^{ void *again[8] = {a0, a1, a2, a3}; moc_kept_call(k, once, count, again); });
}

/* ---------- things to cancel when the script ends ---------- */
typedef struct Registration { struct Registration *next; void (*cancel)(void *); void *arg; } Registration;
static Registration *registrations;                                      /* only touched with the script lock held */
static int registration_count;
void moc_push_registration(lua_State *L, void (*cancel)(void *), void *arg) {
  Registration *r = malloc(sizeof *r);
  if (!r) { cancel(arg); luaL_error(L, "not enough memory"); }
  *r = (Registration){registrations, cancel, arg}; registrations = r; registration_count++;
}
int moc_cancel_registration(void *arg) {
  for (Registration **p = &registrations; *p; p = &(*p)->next) if ((*p)->arg == arg) {
    Registration *r = *p;
    *p = r->next; registration_count--; r->cancel(r->arg); free(r);
    return 1;
  }
  return 0;
}
static void cancel_timer(void *t) { CFRunLoopTimerInvalidate(t); CFRelease(t); }
static void cancel_observer(void *o) { CFRunLoopObserverInvalidate(o); CFRelease(o); }
static void cancel_source(void *s) { CFRunLoopSourceInvalidate(s); CFRelease(s); }
static void prune(void) {                                                /* finished timers and observers need no cancelling */
  if (registration_count < 256 || registration_count % 64) return;
  for (Registration **p = &registrations; *p;) {
    Registration *r = *p;
    if ((r->cancel == cancel_timer && !CFRunLoopTimerIsValid(r->arg)) || (r->cancel == cancel_observer && !CFRunLoopObserverIsValid(r->arg))) { *p = r->next; registration_count--; CFRelease(r->arg); free(r); }
    else p = &r->next;
  }
}

/* ---------- CFRunLoop ---------- */
void moc_run_waiting(lua_State *L, void (*fn)(void *), void *arg) {
  Ref loop = CFRunLoopGetCurrent();
  unsigned script = (moc_lock_start(L), moc_script_generation());
  dispatch_source_t watch = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_global_queue(0, 0));
  if (watch) {                                                           /* the Stop button: nothing runs in this thread that could look at it */
    CFRetain(loop);
    dispatch_source_set_timer(watch, dispatch_time(DISPATCH_TIME_NOW, 100000000), 100000000, 20000000);
    dispatch_source_set_event_handler(watch, ^{ if (moc_host_should_stop() || script != moc_script_generation() || moc_lock_ending()) { CFRunLoopStop(loop); CFRunLoopWakeUp(loop); } });
    dispatch_source_set_cancel_handler(watch, ^{ CFRelease(loop); });
    dispatch_resume(watch);
  }
  moc_unlocked(L, fn, arg);                                              /* an exception raised here leaves the watch running: it only stops loops of a stopped script */
  if (watch) { dispatch_source_cancel(watch); dispatch_release(watch); }
  moc_lua_poll(L);
}
typedef struct { Ref mode; Time seconds; Bool handled; int32_t result; } Run;
static void do_run(void *p) { (void)p; CFRunLoopRun(); }
static void do_run_in_mode(void *p) { Run *r = p; r->result = CFRunLoopRunInMode(r->mode, r->seconds, r->handled); }
static int l_rl_run(lua_State *L) { moc_run_waiting(L, do_run, NULL); return 0; }
static int l_rl_run_in_mode(lua_State *L) {
  if (!lua_isnoneornil(L, 1)) luaL_checkstring(L, 1);
  Time seconds = luaL_optnumber(L, 2, 1e10);                             /* left out: until the loop is stopped or has nothing left (asked 28 Dec 2026) */
  Run r = {mode_arg(L, 1), seconds, (Bool)lua_toboolean(L, 3), 0};
  moc_run_waiting(L, do_run_in_mode, &r);
  CFRelease(r.mode);
  lua_pushinteger(L, r.result);
  return 1;
}
#if defined(__APPLE__)
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);
#else
static void *objc_autoreleasePoolPush(void) { return NULL; }
static void objc_autoreleasePoolPop(void *pool) { (void)pool; }
#endif
/* (mode, seconds): runs until the loop is stopped or has nothing left; `seconds` is not a limit (asked 28 Dec 2026: 0.2 ran on until the stop at 0.3), here it is how long one pool lives. */
static void do_run_pool(void *p) {
  Run *r = p;
  do {
    void *pool = objc_autoreleasePoolPush();
    r->result = CFRunLoopRunInMode(r->mode, r->seconds, r->handled);
    objc_autoreleasePoolPop(pool);
  } while (r->result == 3 && !moc_host_should_stop() && !moc_lock_ending());      /* 3: the time is over */
}
static int l_rl_run_pool(lua_State *L) {
  if (!lua_isnoneornil(L, 1)) luaL_checkstring(L, 1);
  Time seconds = luaL_optnumber(L, 2, 1);
  Run r = {mode_arg(L, 1), seconds >= 0.01 ? seconds : 0.01, 0, 0};
  moc_run_waiting(L, do_run_pool, &r);
  CFRelease(r.mode);
  lua_pushinteger(L, r.result);
  return 1;
}
static int l_rl_current(lua_State *L) { lua_pushlightuserdata(L, (void *)(uintptr_t)CFRunLoopGetCurrent()); return 1; }
static int l_rl_main(lua_State *L) { lua_pushlightuserdata(L, (void *)(uintptr_t)CFRunLoopGetMain()); return 1; }
static int l_rl_stop(lua_State *L) { CFRunLoopStop(loop_arg(L, 1)); return 0; }
static int l_rl_wake(lua_State *L) { CFRunLoopWakeUp(loop_arg(L, 1)); return 0; }
static int l_rl_waiting(lua_State *L) { lua_pushboolean(L, CFRunLoopIsWaiting(loop_arg(L, 1))); return 1; }
static int l_rl_common(lua_State *L) { Ref loop = loop_arg(L, 1), mode = mode_arg(L, 2); CFRunLoopAddCommonMode(loop, mode); CFRelease(mode); return 0; }
static int l_rl_next(lua_State *L) { Ref loop = loop_arg(L, 1), mode = mode_arg(L, 2); lua_pushnumber(L, CFRunLoopGetNextTimerFireDate(loop, mode)); CFRelease(mode); return 1; }
/* The item is looked at before the loop, as in the original: which message a wrong call gets. */
#define ITEM_FN(name, call) static int name(lua_State *L) { Ref item = item_arg(L, 2), loop = loop_arg(L, 1), mode = mode_arg(L, 3); call(loop, item, mode); CFRelease(mode); return 0; }
#define ITEM_TEST(name, call) static int name(lua_State *L) { Ref item = item_arg(L, 2), loop = loop_arg(L, 1), mode = mode_arg(L, 3); lua_pushboolean(L, call(loop, item, mode)); CFRelease(mode); return 1; }
ITEM_FN(l_rl_add_source, CFRunLoopAddSource) ITEM_FN(l_rl_add_observer, CFRunLoopAddObserver) ITEM_FN(l_rl_add_timer, CFRunLoopAddTimer)
ITEM_FN(l_rl_rm_source, CFRunLoopRemoveSource) ITEM_FN(l_rl_rm_observer, CFRunLoopRemoveObserver) ITEM_FN(l_rl_rm_timer, CFRunLoopRemoveTimer)
ITEM_TEST(l_rl_has_source, CFRunLoopContainsSource) ITEM_TEST(l_rl_has_observer, CFRunLoopContainsObserver) ITEM_TEST(l_rl_has_timer, CFRunLoopContainsTimer)

/* The original gives a timer function eight pointers: the timer and whatever was in the other registers. Here the others are NULL. */
static int l_timer_create(lua_State *L) {
  Ref allocator = moc_ptr_opt(L, 1);
  luaL_checktype(L, 6, LUA_TFUNCTION);
  Time date = luaL_optnumber(L, 2, CFAbsoluteTimeGetCurrent()), interval = luaL_optnumber(L, 3, 0);
  lua_Integer flags = luaL_optinteger(L, 4, 0), order = luaL_optinteger(L, 5, 0);
  prune();
  MocKept *k = moc_keep(L, 6);
  Ref t = CFRunLoopTimerCreateWithHandler(allocator, date, interval, (unsigned long)flags, (Index)order, ^(Ref timer) { void *a[8] = {(void *)(uintptr_t)timer}; moc_kept_call(k, 0, 8, a); });
  if (!t) return luaL_error(L, "cannot create the timer");
  moc_push_registration(L, cancel_timer, (void *)(uintptr_t)CFRetain(t));
  lua_pushlightuserdata(L, (void *)(uintptr_t)t);
  return 1;
}
static int l_observer_create(lua_State *L) {
  Ref allocator = moc_ptr_opt(L, 1);
  luaL_checktype(L, 5, LUA_TFUNCTION);
  lua_Integer activities = luaL_optinteger(L, 2, 0), order = luaL_optinteger(L, 4, 0);
  Bool repeats = (Bool)lua_toboolean(L, 3);
  prune();
  MocKept *k = moc_keep(L, 5);
  Ref o = CFRunLoopObserverCreateWithHandler(allocator, (unsigned long)activities, repeats, (Index)order,
                                             ^(Ref observer, unsigned long activity) { void *a[8] = {(void *)(uintptr_t)observer, (void *)activity}; moc_kept_call(k, 0, 8, a); });
  if (!o) return luaL_error(L, "cannot create the observer");
  moc_push_registration(L, cancel_observer, (void *)(uintptr_t)CFRetain(o));
  lua_pushlightuserdata(L, (void *)(uintptr_t)o);
  return 1;
}
static void source_perform(void *info) { if (info) moc_kept_call(info, 0, 0, NULL); }
/* (allocator, order, context): a CFRunLoopSourceContext made with ffi, or (XtouchPR) a function to run when the source is signalled. */
static int l_source_create(lua_State *L) {
  Ref allocator = moc_ptr_opt(L, 1);
  lua_Integer order = luaL_checkinteger(L, 2);
  SourceContext own = {0}, *context = &own;
  if (lua_isfunction(L, 3)) { own.info = moc_keep(L, 3); own.perform = source_perform; }
  else if (lua_isnoneornil(L, 3)) own.perform = source_perform;
  else context = (SourceContext *)(uintptr_t)item_arg(L, 3);
  Ref s = CFRunLoopSourceCreate(allocator, (Index)order, context);
  if (!s) return luaL_error(L, "cannot create the source");
  moc_push_registration(L, cancel_source, (void *)(uintptr_t)CFRetain(s));
  lua_pushlightuserdata(L, (void *)(uintptr_t)s);
  return 1;
}
static int l_perform_block(lua_State *L) {
  Ref loop = loop_arg(L, 1);
  luaL_checktype(L, 3, LUA_TFUNCTION);
  Ref mode = mode_arg(L, 2);
  MocKept *k = moc_keep(L, 3);
  CFRunLoopPerformBlock(loop, mode, ^{ moc_kept_call(k, 1, 0, NULL); });
  CFRelease(mode);
  return 0;
}
static int l_timer_repeats(lua_State *L) { lua_pushboolean(L, CFRunLoopTimerDoesRepeat(item_arg(L, 1))); return 1; }
static int l_timer_valid(lua_State *L) { lua_pushboolean(L, CFRunLoopTimerIsValid(item_arg(L, 1))); return 1; }
static int l_timer_interval(lua_State *L) { lua_pushnumber(L, CFRunLoopTimerGetInterval(item_arg(L, 1))); return 1; }
static int l_timer_next(lua_State *L) { lua_pushnumber(L, CFRunLoopTimerGetNextFireDate(item_arg(L, 1))); return 1; }
static int l_timer_set_next(lua_State *L) { Ref t = item_arg(L, 1); CFRunLoopTimerSetNextFireDate(t, luaL_checknumber(L, 2)); return 0; }
static int l_timer_order(lua_State *L) { lua_pushinteger(L, CFRunLoopTimerGetOrder(item_arg(L, 1))); return 1; }
static int l_timer_invalidate(lua_State *L) { CFRunLoopTimerInvalidate(item_arg(L, 1)); return 0; }
static int l_obs_repeats(lua_State *L) { lua_pushboolean(L, CFRunLoopObserverDoesRepeat(item_arg(L, 1))); return 1; }
static int l_obs_valid(lua_State *L) { lua_pushboolean(L, CFRunLoopObserverIsValid(item_arg(L, 1))); return 1; }
static int l_obs_activities(lua_State *L) { lua_pushinteger(L, (lua_Integer)CFRunLoopObserverGetActivities(item_arg(L, 1))); return 1; }
static int l_obs_order(lua_State *L) { lua_pushinteger(L, CFRunLoopObserverGetOrder(item_arg(L, 1))); return 1; }
static int l_obs_invalidate(lua_State *L) { CFRunLoopObserverInvalidate(item_arg(L, 1)); return 0; }
static int l_time_now(lua_State *L) { lua_pushnumber(L, CFAbsoluteTimeGetCurrent()); return 1; }
static int l_cf_release(lua_State *L) { Ref r = moc_ptr_any(L, 1); if (r) CFRelease(r); return 0; }

/* ---------- dispatch ---------- */
static int bad(lua_State *L, int i, const char *want) { return luaL_argerror(L, i, lua_pushfstring(L, "%s expected got %s", want, luaL_typename(L, i))); }      /* the original's words, without a comma */
static dispatch_queue_t queue_arg(lua_State *L, int i) {
  if (lua_type(L, i) != LUA_TLIGHTUSERDATA || !lua_touserdata(L, i)) bad(L, i, "queue");
  return (dispatch_queue_t)lua_touserdata(L, i);
}
static void *attr_arg(lua_State *L, int i, int strings, const char *message) {
  if (lua_type(L, i) == LUA_TLIGHTUSERDATA) return lua_touserdata(L, i);
  if (strings && lua_isstring(L, i)) {                                   /* a number is taken as text, as in the original: neither of the two words */
    const char *s = lua_tostring(L, i);
    if (!strcmp(s, "concurrent")) return (void *)DISPATCH_QUEUE_CONCURRENT;
    if (!strcmp(s, "serial")) return (void *)DISPATCH_QUEUE_SERIAL;
    luaL_argerror(L, i, "attr must be 'serial' or 'concurrent'");
  }
  if (!strings && lua_isinteger(L, i)) return (void *)(intptr_t)lua_tointeger(L, i);      /* a pointer as a number */
  luaL_argerror(L, i, message);
  return NULL;
}
#define ATTR_ANY "attr must be an integer, a string, or a lightuserdata"
#define ATTR_NUM "must be an integer or a lightuserdata"
static int l_queue_main(lua_State *L) { lua_pushlightuserdata(L, (void *)dispatch_get_main_queue()); return 1; }
static int l_queue_global(lua_State *L) { lua_pushlightuserdata(L, (void *)dispatch_get_global_queue((intptr_t)luaL_optinteger(L, 1, 33 /* user interactive */), 0)); return 1; }
static int l_queue_current(lua_State *L) { lua_pushlightuserdata(L, (void *)dispatch_get_current_queue()); return 1; }
static const char k_work = 0;
static int l_queue_work(lua_State *L) {                                  /* ([name]): one serial queue per script and name */
  const char *name = luaL_optstring(L, 1, "xxtouch.luastate.work.queue");
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_work) != LUA_TTABLE) { lua_pop(L, 1); lua_newtable(L); lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_work); }
  if (lua_getfield(L, -1, name) == LUA_TLIGHTUSERDATA) return 1;
  lua_pop(L, 1);
  lua_pushlightuserdata(L, (void *)dispatch_queue_create(name, DISPATCH_QUEUE_SERIAL));
  lua_pushvalue(L, -1); lua_setfield(L, -3, name);
  return 1;
}
static int l_queue_create(lua_State *L) {
  const char *label = luaL_checkstring(L, 1);
  lua_pushlightuserdata(L, (void *)dispatch_queue_create(label, attr_arg(L, 2, 1, ATTR_ANY)));
  return 1;
}
static int l_queue_create_target(lua_State *L) {
  const char *label = luaL_checkstring(L, 1);
  void *attr = attr_arg(L, 2, 1, ATTR_ANY), *target = NULL;
  if (lua_type(L, 3) == LUA_TLIGHTUSERDATA) target = lua_touserdata(L, 3);
  else if (lua_isinteger(L, 3)) target = (void *)(intptr_t)lua_tointeger(L, 3);
  else luaL_argerror(L, 3, "target_queue must be an integer, or a lightuserdata");
  lua_pushlightuserdata(L, (void *)dispatch_queue_create_with_target(label, attr, (dispatch_queue_t)target));
  return 1;
}
static int l_attr_inactive(lua_State *L) { lua_pushlightuserdata(L, (void *)dispatch_queue_attr_make_initially_inactive(attr_arg(L, 1, 0, ATTR_NUM))); return 1; }
static int l_attr_autorelease(lua_State *L) {
  void *attr = attr_arg(L, 1, 0, ATTR_NUM);
  lua_pushlightuserdata(L, (void *)dispatch_queue_attr_make_with_autorelease_frequency(attr, (dispatch_autorelease_frequency_t)lua_tointeger(L, 2)));
  return 1;
}
static int l_attr_qos(lua_State *L) {
  lua_Integer qos = luaL_optinteger(L, 2, 0), priority = lua_isinteger(L, 3) ? lua_tointeger(L, 3) : 0;
  void *attr = attr_arg(L, 1, 1, ATTR_ANY);
  lua_pushlightuserdata(L, (void *)dispatch_queue_attr_make_with_qos_class(attr, (QosClass)qos, (int)priority));
  return 1;
}

static const char k_tasks = 0;                                           /* registry: coroutines of dispatch_async and dispatch_after until they have run */
typedef struct { unsigned script; lua_State *co; int nargs; } Task;
static int task_done(lua_State *L) {
  Task *t = lua_touserdata(L, 1);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_tasks) == LUA_TTABLE) { lua_pushnil(L); lua_rawsetp(L, -2, t->co); }
  return 0;
}
static void task_run(Task t) {
  if (moc_callback_thread(t.script, t.co, t.nargs, moc_lock_on_main() ? MAIN_WAIT : -1) < 0) { later_add(^{ task_run(t); }); return; }
  moc_callback(t.script, task_done, &t, MOC_CB_NEW, -1);
}
/* Function at index f and the arguments after it -> new coroutine (left on the stack, anchored until it has run). */
static Task task_new(lua_State *L, int f) {
  int n = lua_gettop(L) - f;
  moc_lock_start(L);
  lua_State *co = lua_newthread(L);
  lua_insert(L, f);
  if (!lua_checkstack(co, n + 1)) luaL_error(L, "too many arguments");
  lua_xmove(L, co, n + 1);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_tasks) != LUA_TTABLE) { lua_pop(L, 1); lua_newtable(L); lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_tasks); }
  lua_pushvalue(L, f); lua_rawsetp(L, -2, co);
  lua_pop(L, 1);
  return (Task){moc_script_generation(), co, n};
}
static void function_arg(lua_State *L, int i) { if (!lua_isfunction(L, i)) bad(L, i, "function"); }
static int l_async(lua_State *L) { dispatch_queue_t q = queue_arg(L, 1); function_arg(L, 2); Task t = task_new(L, 2); dispatch_async(q, ^{ task_run(t); }); return 1; }
static int l_barrier_async(lua_State *L) { dispatch_queue_t q = queue_arg(L, 1); function_arg(L, 2); Task t = task_new(L, 2); dispatch_barrier_async(q, ^{ task_run(t); }); return 1; }
static int l_after(lua_State *L) {                                       /* (milliseconds, queue, function): the unit is what the original's timing shows */
  if (!lua_isnumber(L, 1)) bad(L, 1, "number");
  double ms = lua_tonumber(L, 1);
  dispatch_queue_t q = queue_arg(L, 2);
  function_arg(L, 3);
  Task t = task_new(L, 3);
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, ms > 0 ? (ms < 9e12 ? (int64_t)(ms * 1e6) : INT64_MAX) : 0), q, ^{ task_run(t); });
  return 1;
}
typedef struct { dispatch_queue_t queue; lua_State *L; unsigned script; int barrier, nargs, result; } Sync;
static void do_sync(void *p) {
  Sync *s = p;
  dispatch_block_t work = ^{ s->result = moc_callback_on(s->script, s->L, s->nargs, 0, moc_lock_on_main() ? MAIN_WAIT : -1); };
  if (s->queue == dispatch_get_current_queue() || (s->queue == dispatch_get_main_queue() && moc_lock_on_main())) work();      /* already there: waiting for it would never end */
  else if (s->barrier) dispatch_barrier_sync(s->queue, work);
  else dispatch_sync(s->queue, work);
}
static int sync_on(lua_State *L, int barrier) {
  Sync s = {queue_arg(L, 1), L, 0, barrier, 0, -1};
  function_arg(L, 2);
  moc_lock_start(L);
  s.script = moc_script_generation(); s.nargs = lua_gettop(L) - 2;
  while (s.result < 0) { moc_unlocked(L, do_sync, &s); if (s.result < 0) moc_lua_poll(L); }      /* < 0: the main thread did not get the lock in time */
  return s.result ? 0 : lua_error(L);
}
static int l_sync(lua_State *L) { return sync_on(L, 0); }
static int l_barrier_sync(lua_State *L) { return sync_on(L, 1); }

/* dispatch_source_register_callback(type, handle, mask, function) -> handle, as observed on the original 1.3.8-20261225 (2026-12-26). type: "timer", "signal", "proc", "read", "write", "vnode", "data_add",
   "data_or", "mach_send", "mach_recv". Timer: handle = first fire in ms, mask = interval in ms; interval 0 fires as fast as it can. More arguments are ignored. The function gets one light userdata (the source).
   The handle has the metatable _LuaDispatchSourceCallback: get_data, get_handle, get_mask give numbers; merge_data, suspend, resume give true. After release the getters give nil, the others false.
   A handle that is collected cancels its source. */
#define SOURCE_HANDLE "_LuaDispatchSourceCallback"
typedef struct { dispatch_source_t source; int suspended, holders; } Source;      /* held by the handle and by the registration; touched with the script lock held */
static void source_drop(Source *x) { if (!--x->holders) free(x); }
static void cancel_dispatch_source(void *p) {
  Source *x = p; dispatch_source_t s = x->source;
  x->source = NULL;
  if (s) { while (x->suspended > 0) { dispatch_resume(s); x->suspended--; } dispatch_source_cancel(s); dispatch_release(s); }      /* libdispatch stops the process when a suspended source is let go */
  source_drop(x);
}
static int push_source(lua_State *L, void *source) { lua_pushlightuserdata(L, source); return 1; }
static Source *source_arg(lua_State *L) { Source **h = luaL_checkudata(L, 1, SOURCE_HANDLE); return *h; }
static int source_number(lua_State *L, unsigned long (*get)(dispatch_source_t)) { Source *x = source_arg(L); if (x->source) lua_pushinteger(L, (lua_Integer)get(x->source)); else lua_pushnil(L); return 1; }
static unsigned long data_of(dispatch_source_t s) { return (unsigned long)dispatch_source_get_data(s); }
static unsigned long handle_of(dispatch_source_t s) { return (unsigned long)dispatch_source_get_handle(s); }
static unsigned long mask_of(dispatch_source_t s) { return (unsigned long)dispatch_source_get_mask(s); }
static int l_src_data(lua_State *L) { return source_number(L, data_of); }
static int l_src_handle(lua_State *L) { return source_number(L, handle_of); }
static int l_src_mask(lua_State *L) { return source_number(L, mask_of); }
static int l_src_merge(lua_State *L) { Source *x = source_arg(L); lua_Integer v = luaL_checkinteger(L, 2); lua_pushboolean(L, x->source != NULL); if (x->source) dispatch_source_merge_data(x->source, (unsigned long)v); return 1; }
static int l_src_suspend(lua_State *L) { Source *x = source_arg(L); lua_pushboolean(L, x->source != NULL); if (x->source) { dispatch_suspend(x->source); x->suspended++; } return 1; }
static int l_src_resume(lua_State *L) { Source *x = source_arg(L); lua_pushboolean(L, x->source != NULL); if (x->source && x->suspended > 0) { x->suspended--; dispatch_resume(x->source); } return 1; }      /* one resume too many stops the process in libdispatch: ignored */
static int l_src_release(lua_State *L) { Source *x = source_arg(L); if (x->source) moc_cancel_registration(x); return 0; }
static int l_src_gc(lua_State *L) { Source **h = lua_touserdata(L, 1); if (*h) { if ((*h)->source) moc_cancel_registration(*h); source_drop(*h); *h = NULL; } return 0; }
#ifdef __APPLE__
#define APPLE_SOURCE(n) DISPATCH_SOURCE_TYPE_##n
#else
#define APPLE_SOURCE(n) NULL                                             /* the PC tests: libdispatch of Linux has no such source */
#endif
static int l_source_register(lua_State *L) {
  static const char *const NAMES[] = {"timer", "signal", "proc", "read", "write", "vnode", "data_add", "data_or", "mach_send", "mach_recv", NULL};
  const dispatch_source_type_t TYPES[] = {DISPATCH_SOURCE_TYPE_TIMER, DISPATCH_SOURCE_TYPE_SIGNAL, APPLE_SOURCE(PROC), DISPATCH_SOURCE_TYPE_READ, DISPATCH_SOURCE_TYPE_WRITE, APPLE_SOURCE(VNODE),
    DISPATCH_SOURCE_TYPE_DATA_ADD, DISPATCH_SOURCE_TYPE_DATA_OR, APPLE_SOURCE(MACH_SEND), APPLE_SOURCE(MACH_RECV)};
  dispatch_source_type_t type = TYPES[luaL_checkoption(L, 1, NULL, NAMES)];
  lua_Integer handle = luaL_checkinteger(L, 2), mask = luaL_checkinteger(L, 3);
  luaL_checktype(L, 4, LUA_TFUNCTION);
  int timer = type == DISPATCH_SOURCE_TYPE_TIMER;
  Source **h = lua_newuserdata(L, sizeof *h);
  *h = NULL;
  if (luaL_newmetatable(L, SOURCE_HANDLE)) {
    static const luaL_Reg M[] = {{"get_data", l_src_data}, {"get_handle", l_src_handle}, {"get_mask", l_src_mask}, {"merge_data", l_src_merge}, {"release", l_src_release}, {"resume", l_src_resume}, {"suspend", l_src_suspend}, {NULL, NULL}};
    luaL_newlib(L, M); lua_setfield(L, -2, "__index");
    lua_pushcfunction(L, l_src_gc); lua_setfield(L, -2, "__gc");
  }
  lua_setmetatable(L, -2);
  MocKept *k = moc_keep(L, 4);                                           /* before there is a source: it can raise */
  dispatch_source_t s = type ? dispatch_source_create(type, timer ? 0 : (uintptr_t)handle, timer ? 0 : (unsigned long)mask, dispatch_get_global_queue(0, 0)) : NULL;
  if (!s) { luaL_unref(L, LUA_REGISTRYINDEX, k->ref); free(k); return luaL_error(L, "could not create dispatch source"); }
  Source *x = calloc(1, sizeof *x);
  if (!x) { dispatch_resume(s); dispatch_source_cancel(s); dispatch_release(s); return luaL_error(L, "not enough memory"); }
  const lua_Integer longest = INT64_MAX / (int64_t)NSEC_PER_MSEC;
  if (handle > longest) handle = longest;
  if (mask > longest) mask = longest;
  if (timer) dispatch_source_set_timer(s, dispatch_time(DISPATCH_TIME_NOW, handle > 0 ? handle * (int64_t)NSEC_PER_MSEC : 0), mask > 0 ? (uint64_t)mask * NSEC_PER_MSEC : 0, 1000000);
  dispatch_source_set_event_handler(s, ^{ MocKeptCall c = {k, push_source, NULL, 0, s}; moc_kept_run(&c, moc_lock_on_main() ? MAIN_WAIT : -1); });
  x->source = s; x->holders = 2; *h = x;                                 /* the handle's and the registration's */
  dispatch_resume(s);                                                    /* first: a source that never ran cannot be let go */
  moc_push_registration(L, cancel_dispatch_source, x);
  return 1;
}

/* ---------- autorelease pools ---------- */
static int l_pool_run(lua_State *L) {                                    /* autoreleasepool(function, ...) -> its results */
  luaL_checktype(L, 1, LUA_TFUNCTION);
  void *pool = objc_autoreleasePoolPush();
  int rc = lua_pcall(L, lua_gettop(L) - 1, LUA_MULTRET, 0);
  objc_autoreleasePoolPop(pool);
  return rc ? lua_error(L) : lua_gettop(L);
}
static int pool_wrapped(lua_State *L) { lua_pushvalue(L, lua_upvalueindex(1)); lua_insert(L, 1); return l_pool_run(L); }
static int l_pool_wrap(lua_State *L) { luaL_checktype(L, 1, LUA_TFUNCTION); lua_settop(L, 1); lua_pushcclosure(L, pool_wrapped, 1); return 1; }

static const luaL_Reg FNS[] = {
  {"CFAbsoluteTimeGetCurrent", l_time_now}, {"CFRelease", l_cf_release}, {"CFRunLoopAddCommonMode", l_rl_common}, {"CFRunLoopAddObserver", l_rl_add_observer}, {"CFRunLoopAddSource", l_rl_add_source},
  {"CFRunLoopAddTimer", l_rl_add_timer}, {"CFRunLoopContainsObserver", l_rl_has_observer}, {"CFRunLoopContainsSource", l_rl_has_source}, {"CFRunLoopContainsTimer", l_rl_has_timer},
  {"CFRunLoopGetCurrent", l_rl_current}, {"CFRunLoopGetMain", l_rl_main}, {"CFRunLoopGetNextTimerFireDate", l_rl_next}, {"CFRunLoopIsWaiting", l_rl_waiting},
  {"CFRunLoopObserverCreateWithHandler", l_observer_create}, {"CFRunLoopObserverDoesRepeat", l_obs_repeats}, {"CFRunLoopObserverGetActivities", l_obs_activities}, {"CFRunLoopObserverGetOrder", l_obs_order},
  {"CFRunLoopObserverInvalidate", l_obs_invalidate}, {"CFRunLoopObserverIsValid", l_obs_valid}, {"CFRunLoopPerformBlock", l_perform_block}, {"CFRunLoopRemoveObserver", l_rl_rm_observer},
  {"CFRunLoopRemoveSource", l_rl_rm_source}, {"CFRunLoopRemoveTimer", l_rl_rm_timer}, {"CFRunLoopRun", l_rl_run}, {"CFRunLoopRunInMode", l_rl_run_in_mode}, {"CFRunLoopRunWithAutoreleasePool", l_rl_run_pool},
  {"CFRunLoopSourceCreate", l_source_create}, {"CFRunLoopStop", l_rl_stop}, {"CFRunLoopTimerCreateWithHandler", l_timer_create}, {"CFRunLoopTimerDoesRepeat", l_timer_repeats},
  {"CFRunLoopTimerGetInterval", l_timer_interval}, {"CFRunLoopTimerGetNextFireDate", l_timer_next}, {"CFRunLoopTimerGetOrder", l_timer_order}, {"CFRunLoopTimerInvalidate", l_timer_invalidate},
  {"CFRunLoopTimerIsValid", l_timer_valid}, {"CFRunLoopTimerSetNextFireDate", l_timer_set_next}, {"CFRunLoopWakeUp", l_rl_wake},
  {"dispatch_after", l_after}, {"dispatch_async", l_async}, {"dispatch_barrier_async", l_barrier_async}, {"dispatch_barrier_sync", l_barrier_sync}, {"dispatch_get_current_queue", l_queue_current},
  {"dispatch_get_global_queue", l_queue_global}, {"dispatch_get_main_queue", l_queue_main}, {"dispatch_get_work_queue", l_queue_work}, {"dispatch_queue_attr_make_initially_inactive", l_attr_inactive},
  {"dispatch_queue_attr_make_with_autorelease_frequency", l_attr_autorelease}, {"dispatch_queue_attr_make_with_qos_class", l_attr_qos}, {"dispatch_queue_create", l_queue_create},
  {"dispatch_queue_create_with_target", l_queue_create_target}, {"dispatch_source_register_callback", l_source_register}, {"dispatch_sync", l_sync},
  {"autoreleasepool", l_pool_run}, {"autoreleasewrap", l_pool_wrap}, {NULL, NULL}};
static const struct { const char *name; lua_Integer value; } NUMBERS[] = {
  {"kCFRunLoopEntry", 1}, {"kCFRunLoopBeforeTimers", 2}, {"kCFRunLoopBeforeSources", 4}, {"kCFRunLoopBeforeWaiting", 32}, {"kCFRunLoopAfterWaiting", 64}, {"kCFRunLoopExit", 128}, {"kCFRunLoopAllActivities", 0x0FFFFFFF},
  {"kCFRunLoopRunFinished", 1}, {"kCFRunLoopRunStopped", 2}, {"kCFRunLoopRunTimedOut", 3}, {"kCFRunLoopRunHandledSource", 4},
  {"QOS_CLASS_USER_INTERACTIVE", 33}, {"QOS_CLASS_USER_INITIATED", 25}, {"QOS_CLASS_DEFAULT", 21}, {"QOS_CLASS_UTILITY", 17}, {"QOS_CLASS_BACKGROUND", 9}, {"QOS_CLASS_UNSPECIFIED", 0},
  {"DISPATCH_PROC_EXIT", 0x80000000}, {"DISPATCH_PROC_FORK", 0x40000000}, {"DISPATCH_PROC_EXEC", 0x20000000}, {"DISPATCH_PROC_SIGNAL", 0x08000000}};

static void *run_pool;
/* Globals of this file and of ffi_system.c -> the table on top of the stack; natives of ffi_objc.lua -> the one below it. */
void moc_apple_open(lua_State *L);
void moc_apple_open(lua_State *L) {
  lua_pushvalue(L, -2); luaL_setfuncs(L, MOC_OBJECT_FNS, 0); lua_pop(L, 1);
  luaL_setfuncs(L, FNS, 0);
  luaL_setfuncs(L, MOC_SYSTEM_FNS, 0);
  for (size_t i = 0; i < sizeof NUMBERS / sizeof *NUMBERS; i++) { lua_pushinteger(L, NUMBERS[i].value); lua_setfield(L, -2, NUMBERS[i].name); }
  const struct { const char *name; void *value; } pointers[] = {
    {"DISPATCH_QUEUE_CONCURRENT", (void *)DISPATCH_QUEUE_CONCURRENT}, {"DISPATCH_QUEUE_CONCURRENT_INACTIVE", (void *)DISPATCH_QUEUE_CONCURRENT_INACTIVE},
    {"DISPATCH_QUEUE_CONCURRENT_WITH_AUTORELEASE_POOL", (void *)DISPATCH_QUEUE_CONCURRENT_WITH_AUTORELEASE_POOL}, {"DISPATCH_QUEUE_SERIAL", NULL},
    {"DISPATCH_QUEUE_SERIAL_INACTIVE", (void *)DISPATCH_QUEUE_SERIAL_INACTIVE}, {"DISPATCH_QUEUE_SERIAL_WITH_AUTORELEASE_POOL", (void *)DISPATCH_QUEUE_SERIAL_WITH_AUTORELEASE_POOL},
    {"DISPATCH_SOURCE_TYPE_DATA_ADD", (void *)DISPATCH_SOURCE_TYPE_DATA_ADD}, {"DISPATCH_SOURCE_TYPE_DATA_OR", (void *)DISPATCH_SOURCE_TYPE_DATA_OR}, {"DISPATCH_SOURCE_TYPE_DATA_REPLACE", (void *)DISPATCH_SOURCE_TYPE_DATA_REPLACE},
#if defined(__APPLE__)
    {"DISPATCH_SOURCE_TYPE_MACH_RECV", (void *)DISPATCH_SOURCE_TYPE_MACH_RECV}, {"DISPATCH_SOURCE_TYPE_MACH_SEND", (void *)DISPATCH_SOURCE_TYPE_MACH_SEND}, {"DISPATCH_SOURCE_TYPE_PROC", (void *)DISPATCH_SOURCE_TYPE_PROC},
    {"DISPATCH_SOURCE_TYPE_VNODE", (void *)DISPATCH_SOURCE_TYPE_VNODE},
#endif
    {"DISPATCH_SOURCE_TYPE_READ", (void *)DISPATCH_SOURCE_TYPE_READ}, {"DISPATCH_SOURCE_TYPE_SIGNAL", (void *)DISPATCH_SOURCE_TYPE_SIGNAL}, {"DISPATCH_SOURCE_TYPE_TIMER", (void *)DISPATCH_SOURCE_TYPE_TIMER},
    {"DISPATCH_SOURCE_TYPE_WRITE", (void *)DISPATCH_SOURCE_TYPE_WRITE}, {"DISPATCH_TARGET_QUEUE_DEFAULT", NULL}, {"__NSConcreteStackBlock", (void *)_NSConcreteStackBlock}};
  for (size_t i = 0; i < sizeof pointers / sizeof *pointers; i++) { lua_pushlightuserdata(L, pointers[i].value); lua_setfield(L, -2, pointers[i].name); }
  moc_lock_job = later_run;
  run_pool = objc_autoreleasePoolPush();                                 /* objects that the script's messages leave behind go when it ends; one left by a run that failed early goes with the thread's outer pool */
}
void moc_apple_leave(void);
void moc_apple_leave(void) {                                             /* before moc_lock_leave: the script lock is still held */
  while (registrations) moc_cancel_registration(registrations->arg);
  moc_system_leave();
  later_drop();
}
void moc_apple_end(void);
void moc_apple_end(void) { void *pool = run_pool; run_pool = NULL; if (pool) objc_autoreleasePoolPop(pool); }      /* after moc_lock_leave, on the script's thread */
#else
typedef int moc_no_dispatch;
#endif
