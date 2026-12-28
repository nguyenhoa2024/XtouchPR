/* Shared by ffi_apple.c (run loop, dispatch) and ffi_system.c (Objective-C runtime, HID events, notifications, messages between processes). Core Foundation objects are plain pointers here, so these
   files need no framework header; the same code runs in tests/ffi.sh with the Core Foundation and libdispatch of the Swift toolchain for Linux. */
#ifndef MOC_FFI_APPLE_H
#define MOC_FFI_APPLE_H
#include "ffi_lock.h"
#if defined(__APPLE__) || defined(MOC_DISPATCH_TEST)
#define MOC_HAS_DISPATCH 1
#include <Block.h>
#include <dispatch/dispatch.h>
typedef const void *Ref;
extern void CFRelease(Ref object);
extern Ref CFRetain(Ref object);

/* Arguments. "userdata expected" is what the original answers for anything but a light userdata. */
void *moc_ptr_arg(lua_State *L, int i);                                  /* light userdata */
void *moc_ptr_opt(lua_State *L, int i);                                  /* nil or nothing = NULL */
void *moc_ptr_any(lua_State *L, int i);                                  /* light userdata or integer */
void moc_ptr_push(lua_State *L, const void *p);                          /* nil for NULL */
Ref moc_string_ref(lua_State *L, int i);                                 /* new CFString; raises for bytes that are not UTF-8 */

/* Values <-> property list objects. */
Ref moc_to_object(lua_State *L, int i);                                  /* new object or NULL (nil); raises for values without an equivalent */
void moc_push_object(lua_State *L, Ref object);                          /* unknown classes: light userdata */

/* A Lua function kept for callbacks. Never freed before the script ends, checked against the script's generation. LUA_NOREF: taken away, a late call does nothing. */
typedef struct MocKept { unsigned script; int ref; } MocKept;
MocKept *moc_keep(lua_State *L, int i);
/* Call it with pointers (light userdata). On the main thread the call is put off when the script is busy. */
void moc_kept_call(MocKept *k, int once, int count, void *const *args);
/* Call it with arguments pushed by `push` (returns their number); `result` sees the results on the stack. Returns like moc_callback. */
typedef struct { MocKept *kept; int (*push)(lua_State *L, void *arg); void (*result)(lua_State *L, void *arg); int nresults; void *arg; } MocKeptCall;
int moc_kept_run(MocKeptCall *c, int wait_ms);

void moc_run_waiting(lua_State *L, void (*fn)(void *), void *arg);       /* foreign code that can block in this thread's run loop; ends at Stop */
void moc_push_registration(lua_State *L, void (*cancel)(void *), void *arg);      /* cancel(arg) runs when the script ends */
int moc_cancel_registration(void *arg);                                  /* whether it was there */
extern const luaL_Reg MOC_OBJECT_FNS[], MOC_SYSTEM_FNS[];                                  /* ffi_system.c */
void moc_system_leave(void);
#endif
#endif
