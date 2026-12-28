/* The registration handles and the CPDistributedMessagingCenter part of Lua/compat/ffi_system.c on a PC: tests/ffi.sh takes those two parts out of the file as messages.inc, the runtime is mockobjc.c and
   the centre is the small one below. For tests/ffi/messages.lua: _msg_targets() = message targets made so far, _msg_late(name) = a message that was on its way to the last target registered under that name. */
#include <dlfcn.h>
#include <stdlib.h>
#include <string.h>
#include "ffi_apple.h"
typedef struct Object *id; typedef struct Mock *Class; typedef const char *SEL; typedef void (*IMP)(void);
extern SEL sel_registerName(const char *); extern Class objc_getClass(const char *), objc_allocateClassPair(Class, const char *, size_t), object_getClass(id); extern void objc_registerClassPair(Class), objc_msgSend(void);
extern signed char class_addMethod(Class, SEL, IMP, const char *), class_respondsToSelector(Class, SEL); extern void objc_retain(id), objc_release(id); extern const char *CFStringGetCStringPtr(Ref, unsigned);
extern unsigned char CFStringGetCString(Ref, char *, long, unsigned);
#define SEND(type, ...) ((type(*)(id, SEL, ##__VA_ARGS__))objc_msgSend)
#define OBJC_ASSOCIATION_RETAIN 0
static id text(const char *s) { return SEND(id, const char *)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), s); }
static id retained(id o) { objc_retain(o); return o; }
#define objc_retain retained
#define objc_autorelease(o) (o)
#define pthread_main_np() 1
static struct { id object, value; } associated[4096]; static int nassociated;
static void objc_setAssociatedObject(id o, const void *key, id value, int how) { (void)key; (void)how; for (int i = 0; i < nassociated; i++) if (associated[i].object == o) { associated[i].value = value; return; } if (nassociated < 4096) { associated[nassociated].object = o; associated[nassociated++].value = value; } }
static id objc_getAssociatedObject(id o, const void *key) { (void)key; for (int i = 0; i < nassociated; i++) if (associated[i].object == o) return associated[i].value; return NULL; }
#include "messages.inc"
/* the centre: one object for each name, a list of targets */
typedef struct { Class isa; long v; void *pointer; } Value; typedef struct { char name[64]; id target, last; SEL sel; } Entry; typedef struct { Class isa; long v; char name[64]; Entry e[2048]; int n; } Centre;
static Centre *centres[8]; static int ncentres;
static void words(id s, char *out) { CFStringGetCString((Ref)s, out, 64, 0x08000100); }
static id centre_named(id c, SEL s, id name) { (void)s; char n[64]; words(name, n); for (int i = 0; i < ncentres; i++) if (!strcmp(centres[i]->name, n)) return (id)centres[i]; Centre *o = calloc(1, sizeof *o); o->isa = (Class)c; strcpy(o->name, n); return (id)(centres[ncentres++] = o); }
static Entry *entry(Centre *c, id name) { char n[64]; words(name, n); for (int i = 0; i < c->n; i++) if (!strcmp(c->e[i].name, n)) return &c->e[i]; strcpy(c->e[c->n].name, n); return &c->e[c->n++]; }
static void centre_register(Centre *c, SEL s, id name, id target, SEL sel) { (void)s; Entry *e = entry(c, name); e->target = e->last = target; e->sel = sel; }
static void centre_unregister(Centre *c, SEL s, id name) { (void)s; entry(c, name)->target = NULL; }
static id centre_ask(Centre *c, SEL s, id name, id info) { (void)s; Entry *e = entry(c, name); return e->target ? SEND(id, id, id)(e->target, e->sel, name, info) : NULL; }
static signed char centre_send(Centre *c, SEL s, id name, id info) { centre_ask(c, s, name, info); return 1; }
static void nothing(id o, SEL s) { (void)o; (void)s; }
static id value_new(id c, SEL s, const void *p) { (void)s; Value *v = calloc(1, sizeof *v); v->isa = (Class)c; v->pointer = (void *)(uintptr_t)p; return (id)v; } static void *value_pointer(Value *v, SEL s) { (void)s; return v->pointer; }
static signed char same_text(id a, SEL s, id b) { (void)s; char x[64], y[64]; words(a, x); words(b, y); return !strcmp(x, y); }
static void add(Class c, const char *sel, void *imp) { class_addMethod(c, sel_registerName(sel), (IMP)imp, "@"); }
static void classes(void) {
  Class o = objc_getClass("NSObject"), v = objc_allocateClassPair(o, "NSValue", 0), c = objc_allocateClassPair(o, "CPDistributedMessagingCenter", 0);
  if (!v || !c) return;
  objc_registerClassPair(v); objc_registerClassPair(c); add(*(Class *)v, "valueWithPointer:", value_new); add(v, "pointerValue", value_pointer); add(objc_getClass("NSString"), "isEqualToString:", same_text);
  add(*(Class *)c, "centerNamed:", centre_named); add(c, "registerForMessageName:target:selector:", centre_register); add(c, "unregisterForMessageName:", centre_unregister); add(c, "sendMessageName:userInfo:", centre_send);
  add(c, "sendMessageAndReceiveReplyName:userInfo:", centre_ask); add(c, "runServer", nothing); add(c, "runServerOnCurrentThread", nothing); add(c, "stopServer", nothing);
}
static int l_targets(lua_State *L) { lua_pushinteger(L, nassociated); return 1; }
typedef struct { Entry *e; id name; } Late;
static void late(void *p) { Late *l = p; SEND(id, id, id)(l->e->last, l->e->sel, l->name, NULL); }
static int l_late(lua_State *L) { id name = text(luaL_checkstring(L, 1)); for (int i = 0; i < ncentres; i++) { Late l = {entry(centres[i], name), name}; if (l.e->last) moc_unlocked(L, late, &l); } return 0; }
static const luaL_Reg FNS[] = {{"_msg_targets", l_targets}, {"_msg_late", l_late}, {"cpdistributed_messaging_center_register_callback", l_msg_register}, {"cpdistributed_messaging_center_run_server", l_msg_run}, {"cpdistributed_messaging_center_run_server_on_current_thread", l_msg_run_here},
  {"cpdistributed_messaging_center_send_message", l_msg_send}, {"cpdistributed_messaging_center_send_message_and_receive_reply", l_msg_ask}, {"cpdistributed_messaging_center_stop_server", l_msg_stop}, {NULL, NULL}};
extern void __real_luaL_setfuncs(lua_State *, const luaL_Reg *, int);
void __wrap_luaL_setfuncs(lua_State *L, const luaL_Reg *l, int n);
void __wrap_luaL_setfuncs(lua_State *L, const luaL_Reg *l, int n) { __real_luaL_setfuncs(L, l, n); if (l == MOC_SYSTEM_FNS) { classes(); __real_luaL_setfuncs(L, FNS, 0); } }
