/* CompatInput.c: see CompatInput.h. Private services are looked up at run time and answer only when the signed entitlements allow it; every missing one is a clean failure.
   Objects are used through the Objective-C runtime, as in SystemControl.c, so that plain Darwin headers can type-check this file. */
#include "CompatInput.h"
#include "SystemControl.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif
#if defined(__APPLE__) && TARGET_OS_IOS
#include <dispatch/dispatch.h>
#include <dlfcn.h>
#include <mach/mach_time.h>
#include <math.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

extern int moc_host_screen_size(double *w, double *h);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);
/* CoreFoundation, declared here because its headers are part of the iOS SDK only. */
extern void CFRelease(const void *o);
extern const void *CFRetain(const void *o);
extern const void *CFRunLoopGetCurrent(void);
extern int CFRunLoopRunInMode(const void *mode, double seconds, unsigned char once);
extern void CFRunLoopStop(const void *loop);
extern long CFArrayGetCount(const void *a);
extern const void *CFArrayGetValueAtIndex(const void *a, long i);
extern const void *const kCFRunLoopDefaultMode;

static void *find(const char *library, const char *name){ if(library) dlopen(library, RTLD_LAZY); return dlsym(RTLD_DEFAULT, name); }
static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static id ask(id o, const char *name){ return answers(o,name) ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) : NULL; }
static id kind(const char *name){ return (id)objc_getClass(name); }
static id string(const char *s){ return ((id(*)(id,SEL,const char*))objc_msgSend)(kind("NSString"), sel_registerName("stringWithUTF8String:"), s); }
static id integer(long long v){ return ((id(*)(id,SEL,long long))objc_msgSend)(kind("NSNumber"), sel_registerName("numberWithLongLong:"), v); }
static void put_object(id d, id key, id value){ if(d && key && value) ((void(*)(id,SEL,id,id))objc_msgSend)(d, sel_registerName("setObject:forKey:"), value, key); }

/* ---------- input events of the device ---------- */
typedef void (*EventSeen)(void *target, void *refcon, void *service, void *event);
enum { DIGITIZER = 11, KEYBOARD = 3 };
typedef void (*Seen)(const MocInputEvent *);
static Seen g_seen[MOC_WATCH_PLACES]; static pthread_mutex_t g_calling = PTHREAD_MUTEX_INITIALIZER;             /* guards g_seen and is held while the callbacks run: nobody is called any more once moc_input_watch(place, NULL) has returned */
static void seen(const MocInputEvent *m){ pthread_mutex_lock(&g_calling); for(int i = 0; i < MOC_WATCH_PLACES; i++) if(g_seen[i]) g_seen[i](m); pthread_mutex_unlock(&g_calling); }
static void put(int place, Seen f){ pthread_mutex_lock(&g_calling); g_seen[place] = f; pthread_mutex_unlock(&g_calling); }
static const void *g_loop; static pthread_t g_watcher; static int g_ready;                    /* 0 starting, 1 watching, -1 failed */
static atomic_int g_end;
static pthread_mutex_t g_watch_lock = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t g_watch_told = PTHREAD_COND_INITIALIZER;
static struct {
    void *(*create)(const void *); void (*observe)(void *, EventSeen, void *, void *); void (*ignore)(void *, EventSeen, void *, void *);
    void (*schedule)(void *, const void *, const void *); void (*unschedule)(void *, const void *, const void *);
    uint32_t (*type)(void *); long (*integer)(void *, uint32_t); double (*real)(void *, uint32_t); const void *(*children)(void *); uint64_t (*stamp)(void *), (*sender)(void *);
} hid;
static int one_finger(void *e, const MocInputEvent *base, double w, double h, MocInputEvent *out){      /* 1 = there is something to tell */
    MocInputEvent m = *base; long mask = hid.integer(e, DIGITIZER << 16 | 7), touch = hid.integer(e, DIGITIZER << 16 | 9);
    m.phase = !touch ? 2 : mask & 2 ? 0 : 1;                                                    /* mask 2: the contact itself changed */
    if(!touch && !(mask & 3)) return 0;                                                        /* hovering */
    m.finger = (int)hid.integer(e, DIGITIZER << 16 | 5);
    m.x = hid.real(e, DIGITIZER << 16 | 0) * w; m.y = hid.real(e, DIGITIZER << 16 | 1) * h;
    m.pressure = hid.real(e, DIGITIZER << 16 | 10); m.twist = hid.real(e, DIGITIZER << 16 | 12); m.accuracy = hid.real(e, DIGITIZER << 16 | 26);
    *out = m; return 1;
}
static void any_event(void *target, void *refcon, void *service, void *e){
    (void)target; (void)refcon; (void)service;
    if(!e) return;
    uint32_t type = hid.type(e);
    MocInputEvent m; memset(&m, 0, sizeof m);
    m.simulated = moc_hid_is_ours(hid.stamp(e)); m.sender = hid.sender ? hid.sender(e) : 0;
    if(type == KEYBOARD){
        m.page = (unsigned)hid.integer(e, KEYBOARD << 16 | 0); m.usage = (unsigned)hid.integer(e, KEYBOARD << 16 | 1); m.phase = hid.integer(e, KEYBOARD << 16 | 2) ? 0 : 2;
        seen(&m);
    } else if(type == DIGITIZER){
        double w = 0, h = 0; if(moc_host_screen_size(&w,&h)) return;
        m.touch = 1;
        MocInputEvent hand[32]; int parts = 0;
        const void *fingers = hid.children(e); long n = fingers ? CFArrayGetCount(fingers) : 0;
        for(long i = 0; i < n && parts < 32; i++){ void *c = (void*)CFArrayGetValueAtIndex(fingers, i); if(hid.type(c) == DIGITIZER) parts += one_finger(c, &m, w, h, &hand[parts]); }
        if(!n && hid.integer(e, DIGITIZER << 16 | 4) == 2) parts = one_finger(e, &m, w, h, hand);      /* a finger without its hand */
        for(int i = 0; i < parts; i++){ hand[i].part = i; hand[i].parts = parts; seen(&hand[i]); }
    }
}
static void tell(int state){ pthread_mutex_lock(&g_watch_lock); g_ready = state; pthread_cond_broadcast(&g_watch_told); pthread_mutex_unlock(&g_watch_lock); }
static void *watch_events(void *unused){
    (void)unused; void *pool = objc_autoreleasePoolPush();
    void *client = hid.create(NULL);
    if(!client){ tell(-1); objc_autoreleasePoolPop(pool); return NULL; }
    g_loop = CFRetain(CFRunLoopGetCurrent());                                                /* the thread may see g_end and be gone, its loop with it, before CFRunLoopStop is called: moc_input_watch releases it */
    hid.schedule(client, g_loop, kCFRunLoopDefaultMode); hid.observe(client, any_event, NULL, NULL);
    tell(1);
    while(!atomic_load(&g_end)) CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.25, 0);                          /* a stop sent before the loop runs is lost: look at the flag too */
    hid.ignore(client, any_event, NULL, NULL); hid.unschedule(client, g_loop, kCFRunLoopDefaultMode);
    CFRelease(client); objc_autoreleasePoolPop(pool);
    return NULL;
}
static int start_watching(void){
    static int found;
    if(!found){
        static const char IOKIT[] = "/System/Library/Frameworks/IOKit.framework/IOKit";
        *(void**)&hid.create = find(IOKIT,"IOHIDEventSystemClientCreate"); *(void**)&hid.observe = find(NULL,"IOHIDEventSystemClientRegisterEventCallback"); *(void**)&hid.ignore = find(NULL,"IOHIDEventSystemClientUnregisterEventCallback");
        *(void**)&hid.schedule = find(NULL,"IOHIDEventSystemClientScheduleWithRunLoop"); *(void**)&hid.unschedule = find(NULL,"IOHIDEventSystemClientUnscheduleWithRunLoop"); *(void**)&hid.type = find(NULL,"IOHIDEventGetType");
        *(void**)&hid.integer = find(NULL,"IOHIDEventGetIntegerValue"); *(void**)&hid.real = find(NULL,"IOHIDEventGetFloatValue"); *(void**)&hid.children = find(NULL,"IOHIDEventGetChildren");
        *(void**)&hid.stamp = find(NULL,"IOHIDEventGetTimeStamp"); *(void**)&hid.sender = find(NULL,"IOHIDEventGetSenderID");
        found = 1;
    }
    if(!hid.create || !hid.observe || !hid.ignore || !hid.schedule || !hid.unschedule || !hid.type || !hid.integer || !hid.real || !hid.children || !hid.stamp) return 1;
    if(!moc_hid_may_listen()) return 1;                                      /* iOS takes the wish and never calls: better refused than a recording that stays empty */
    g_ready = 0; atomic_store(&g_end, 0);
    if(pthread_create(&g_watcher, NULL, watch_events, NULL)) return 1;
    pthread_mutex_lock(&g_watch_lock); while(!g_ready) pthread_cond_wait(&g_watch_told, &g_watch_lock); int state = g_ready; pthread_mutex_unlock(&g_watch_lock);
    if(state < 0){ pthread_join(g_watcher, NULL); g_ready = 0; return 1; }
    return 0;
}
int moc_input_watch(int place, void (*f)(const MocInputEvent *)){
    static pthread_mutex_t order = PTHREAD_MUTEX_INITIALIZER;
    if(f){ double w, h; (void)moc_host_screen_size(&w, &h); }                                    /* known before the first event: the watcher would ask the main thread, which may be waiting here for the watcher to end */
    pthread_mutex_lock(&order);
    int code = 0; put(place, f);
    if(f && g_ready != 1 && (code = start_watching())) put(place, NULL);
    int some = 0; for(int i = 0; i < MOC_WATCH_PLACES; i++) some |= g_seen[i] != NULL;
    if(!some && g_ready == 1){ atomic_store(&g_end, 1); CFRunLoopStop(g_loop); pthread_join(g_watcher, NULL); CFRelease(g_loop); g_loop = NULL; g_ready = 0; }
    pthread_mutex_unlock(&order);
    return code;
}

/* ---------- virtual HID devices ---------- */
void *moc_input_device_open(const MocInputProperty *properties, int count, const unsigned char *descriptor, size_t length, char *err, size_t cap){
    void *(*create)(const void *, const void *, uint32_t) = (void *(*)(const void *, const void *, uint32_t))dlsym(RTLD_DEFAULT, "IOHIDUserDeviceCreateWithProperties");
    if(!create) create = (void *(*)(const void *, const void *, uint32_t))dlsym(RTLD_DEFAULT, "IOHIDUserDeviceCreateWithOptions");
    if(!create){ snprintf(err, cap, "this iOS has no virtual HID devices"); return NULL; }
    void *pool = objc_autoreleasePoolPush();
    id d = ask(kind("NSMutableDictionary"), "dictionary");
    for(int i = 0; i < count; i++) put_object(d, string(properties[i].key), properties[i].text ? string(properties[i].text) : properties[i].truth ? ((id(*)(id,SEL,signed char))objc_msgSend)(kind("NSNumber"), sel_registerName("numberWithBool:"), properties[i].number != 0) : integer(properties[i].number));
    put_object(d, string("ReportDescriptor"), ((id(*)(id,SEL,const void*,unsigned long))objc_msgSend)(kind("NSData"), sel_registerName("dataWithBytes:length:"), descriptor, length));
    void *device = create(NULL, (const void *)d, 0);
    objc_autoreleasePoolPop(pool);
    if(!device) snprintf(err, cap, "iOS refused the virtual device (entitlement com.apple.hid.manager.user-access-device)");
    return device;
}
int moc_input_device_report(void *device, const unsigned char *report, size_t length){
    static int (*send)(void *, uint64_t, const uint8_t *, long);
    if(!send) *(void**)&send = dlsym(RTLD_DEFAULT, "IOHIDUserDeviceHandleReportWithTimeStamp");
    return device && send ? send(device, mach_absolute_time(), report, (long)length) : -1;
}
void moc_input_device_close(void *device){ if(device) CFRelease(device); }

/* ---------- above every application (main thread) ---------- */
static id window_host(void){
    static id controller;
    if(!controller){
        dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_LAZY);
        controller = ask(ask(kind("SBSAccessibilityWindowHostingController"),"alloc"),"init");
    }
    return answers(controller,"registerWindowWithContextID:atLevel:") ? controller : NULL;
}
static int g_hosted;                                                                            /* contexts of this process drawn by SpringBoard */
int moc_input_contexts_shown(void){ return __atomic_load_n(&g_hosted, __ATOMIC_RELAXED); }
int moc_input_context_show(unsigned context, double level){
    id host = window_host(); if(!host || !context) return 1;
    ((void(*)(id,SEL,unsigned,double))objc_msgSend)(host, sel_registerName("registerWindowWithContextID:atLevel:"), context, level);
    __atomic_add_fetch(&g_hosted, 1, __ATOMIC_RELAXED);
    return 0;
}
int moc_input_context_hide(unsigned context){
    id host = window_host(); if(!answers(host,"unregisterWindowWithContextID:")) return 1;
    ((void(*)(id,SEL,unsigned))objc_msgSend)(host, sel_registerName("unregisterWindowWithContextID:"), context);
    if(moc_input_contexts_shown() > 0) __atomic_sub_fetch(&g_hosted, 1, __ATOMIC_RELAXED);
    return 0;
}
unsigned moc_input_window_context(void *window){
    id w = (id)window;
    if(answers(w,"setKeepContextInBackground:")) ((void(*)(id,SEL,_Bool))objc_msgSend)(w, sel_registerName("setKeepContextInBackground:"), 1);
    return answers(w,"_contextId") ? ((unsigned(*)(id,SEL))objc_msgSend)(w, sel_registerName("_contextId")) : 0;
}
int moc_input_layer_private(void *layer, int on){
    id l = (id)layer; if(!answers(l,"setDisableUpdateMask:")) return 1;
    ((void(*)(id,SEL,unsigned))objc_msgSend)(l, sel_registerName("setDisableUpdateMask:"), on ? 0x12 : 0);
    return 0;
}
/* ---------- views left out of screenshots and recordings (module secureview) ---------- */
typedef struct { double x, y; } SecurePoint;                                                    /* CGPoint */
typedef struct { int op, on; id view, arg; void *result; } SecureCall;
static const char k_through = 0;                                                                /* set: touches go through the view and everything in it */
static id secure_hit(id self, SEL name, SecurePoint at, id event){
    if(objc_getAssociatedObject(self, &k_through)) return NULL;
    struct objc_super up = {self, (Class)kind("UIView")};
    return ((id(*)(struct objc_super*,SEL,SecurePoint,id))objc_msgSendSuper)(&up, name, at, event);
}
static int is_view(id o){ return answers(o,"isKindOfClass:") && ((_Bool(*)(id,SEL,id))objc_msgSend)(o, sel_registerName("isKindOfClass:"), kind("UIView")); }
static void secure_do(void *context){
    SecureCall *c = context; void *pool = objc_autoreleasePoolPush();
    if(c->op == MOC_SECURE_CREATE){
        static Class made; if(!made && (made = objc_allocateClassPair((Class)kind("UIView"), "XtouchSecureView", 0))){ class_addMethod(made, sel_registerName("hitTest:withEvent:"), (IMP)(void(*)(void))secure_hit, "@@:{CGPoint=dd}@"); objc_registerClassPair(made); }
        id v = made ? ask(ask((id)made, "alloc"), "init") : NULL;
        if(v){ ((void(*)(id,SEL,unsigned long))objc_msgSend)(v, sel_registerName("setAutoresizingMask:"), 2|16); moc_input_layer_private(ask(v, "layer"), 1); } c->result = v;
    } else if(c->op == MOC_SECURE_RELEASE){ CFRelease(c->view); c->result = c->view;
    } else if(is_view(c->view)){
        if(c->op == MOC_SECURE_PRIVATE){ if(!moc_input_layer_private(ask(c->view, "layer"), c->on)) c->result = c->view; }
        else if(c->op == MOC_SECURE_THROUGH){
            if(!strcmp(object_getClassName(c->view), "XtouchSecureView")) objc_setAssociatedObject(c->view, &k_through, c->on ? kind("UIView") : NULL, OBJC_ASSOCIATION_ASSIGN);
            else ((void(*)(id,SEL,_Bool))objc_msgSend)(c->view, sel_registerName("setUserInteractionEnabled:"), !c->on);
            c->result = c->view;
        } else if(c->op == MOC_SECURE_ADD && is_view(c->arg) && !((_Bool(*)(id,SEL,id))objc_msgSend)(c->view, sel_registerName("isDescendantOfView:"), c->arg)){      /* itself or one it lies in: UIKit would raise an exception */
            ((void(*)(id,SEL,id))objc_msgSend)(c->view, sel_registerName("addSubview:"), c->arg); c->result = c->view;
        }
    }
    objc_autoreleasePoolPop(pool);
}
void *moc_input_secure_view(int op, void *view, void *arg, int on){
    SecureCall c = {op, on, (id)view, (id)arg, NULL}; if(op != MOC_SECURE_CREATE && !view) return NULL;
    if(pthread_main_np()) secure_do(&c); else dispatch_sync_f(dispatch_get_main_queue(), &c, secure_do);
    return c.result;
}
void moc_input_web_prepare(void *configuration){
    static const char *const names[] = {"_setAlwaysRunsAtForegroundPriority:","_setClientNavigationsRunAtForegroundPriority:"};
    for(int i = 0; i < 2; i++) if(answers((id)configuration, names[i])) ((void(*)(id,SEL,_Bool))objc_msgSend)((id)configuration, sel_registerName(names[i]), 1);
}
void *moc_input_layer_show(void *layer, double level){
    id CAContext = kind("CAContext"), options = ask(kind("NSMutableDictionary"), "dictionary");
    if(!window_host() || !answers(CAContext,"remoteContextWithOptions:")) return NULL;
    id *ignores = (id*)dlsym(RTLD_DEFAULT, "kCAContextIgnoresHitTest");
    if(!ignores || !*ignores) return NULL;                                                      /* it would take the touches meant for the application below */
    put_object(options, *ignores, integer(1));
    id context = ask(((id(*)(id,SEL,id))objc_msgSend)(CAContext, sel_registerName("remoteContextWithOptions:"), options), "retain");
    if(!answers(context,"setLayer:") || !answers(context,"contextId")) return NULL;
    ((void(*)(id,SEL,id))objc_msgSend)(context, sel_registerName("setLayer:"), (id)layer);
    if(moc_input_context_show(((unsigned(*)(id,SEL))objc_msgSend)(context, sel_registerName("contextId")), level)){ moc_input_layer_hide(context); return NULL; }
    return context;
}
void moc_input_layer_hide(void *shown){
    id context = (id)shown; if(!context) return;
    (void)moc_input_context_hide(((unsigned(*)(id,SEL))objc_msgSend)(context, sel_registerName("contextId")));
    ((void(*)(id,SEL,id))objc_msgSend)(context, sel_registerName("setLayer:"), NULL);
    if(answers(context,"invalidate")) ((void(*)(id,SEL))objc_msgSend)(context, sel_registerName("invalidate"));
    ((void(*)(id,SEL))objc_msgSend)(context, sel_registerName("release"));
}
#else
typedef int moc_compat_input_translation_unit_placeholder;
#endif
