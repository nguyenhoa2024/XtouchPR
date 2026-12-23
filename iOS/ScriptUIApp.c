/* A process that draws above every application without being one itself. The way to bring UIKit up was learned from TrollSpeed (Lessica, MIT licence, github.com/Lessica/TrollSpeed), the way to hand
   touches to UIKit from KIF (Square, Apache licence 2.0, github.com/kif-framework/KIF); the code is our own. Private names are looked up at run time; what is missing ends in a step number. */
#include "ScriptUIApp.h"
#include "ScriptUILoop.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif
#if defined(__APPLE__) && TARGET_OS_IOS
#include <dispatch/dispatch.h>
#include <dlfcn.h>
#include <mach/mach_time.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int moc_objc_try(void (*fn)(void *), void *arg, void **exception);                   /* Lua/compat/ffi_objc.m */
extern void objc_release(void *o);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);
extern const void *CFRunLoopGetCurrent(void);
extern void CFRelease(const void *o);
extern long CFArrayGetCount(const void *a);
extern const void *CFArrayGetValueAtIndex(const void *a, long i);
typedef struct { double x, y; } Point;
#define PRIVATE(name) "/System/Library/PrivateFrameworks/" name ".framework/" name

static void *find(const char *name){ return dlsym(RTLD_DEFAULT, name); }
static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static id ask(id o, const char *name){ return answers(o,name) ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) : NULL; }
static id kind(const char *name){ return (id)objc_getClass(name); }
static id string(const char *s){ return ((id(*)(id,SEL,const char*))objc_msgSend)(kind("NSString"), sel_registerName("stringWithUTF8String:"), s); }
static const char *utf8(id s){ return answers(s,"UTF8String") ? ((const char*(*)(id,SEL))objc_msgSend)(s, sel_registerName("UTF8String")) : NULL; }
static void give(id o, const char *name, id v){ if(answers(o,name)) ((void(*)(id,SEL,id))objc_msgSend)(o, sel_registerName(name), v); }
static void give_flag(id o, const char *name, int v){ if(answers(o,name)) ((void(*)(id,SEL,_Bool))objc_msgSend)(o, sel_registerName(name), v != 0); }
static void give_int(id o, const char *name, long v){ if(answers(o,name)) ((void(*)(id,SEL,long))objc_msgSend)(o, sel_registerName(name), v); }
static void give_real(id o, const char *name, double v){ if(answers(o,name)) ((void(*)(id,SEL,double))objc_msgSend)(o, sel_registerName(name), v); }

/* ---------- start ---------- */
static struct { const char *application, *delegate; id app; char missing[200]; } boot;
static void (*g_direct)(MocUiPoint, unsigned);
static _Bool no(id self, SEL name){ (void)self; (void)name; return 0; }
static void text_of_exception(id e, char *out, size_t cap){
    const char *n = utf8(ask(e,"name")), *r = utf8(ask(e,"reason"));
    snprintf(out, cap, "%s: %s", n ? n : "exception", r ? r : "?");
}
static void uncaught(id e){ char s[380]; text_of_exception(e, s, sizeof s); moc_ui_note(s); }

/* The Info.plist belongs to the application, which has scenes. A process without the system's scenes would never see its windows: here UIKit reads the dictionary without that key. */
static void without_scenes(void *unused){
    (void)unused; id info = ask(ask(kind("NSBundle"),"mainBundle"),"infoDictionary");
    give(info, "removeObjectForKey:", string("UIApplicationSceneManifest"));
}
static void graphics(void *unused){ (void)unused; ask(kind("UIScreen"),"class"); (void)CFRunLoopGetCurrent(); ((void(*)(void))find("GSInitialize"))(); }
static void display(void *unused){ (void)unused; ((void(*)(void))find("BKSDisplayServicesStart"))(); }
static void prepare_app(void *unused){ (void)unused; ((void(*)(void))find("UIApplicationInitialize"))(); }
static void make_app(void *unused){
    (void)unused;
    ((void(*)(id))find("UIApplicationInstantiateSingleton"))(kind(boot.application));
    boot.app = ask(kind("UIApplication"),"sharedApplication");
}
static void set_delegate(void *unused){
    (void)unused; static id delegate;                                                          /* the application does not keep it */
    delegate = ask(ask(kind(boot.delegate),"alloc"),"init"); give(boot.app, "setDelegate:", delegate);
    ask(boot.app, "_accessibilityInit");
}
/* The keyboard of an application is drawn by the system for the application in front. In this process it is part of the process, in a window that can be shown like the others. */
static void own_keyboard(void *unused){ (void)unused; Class c = objc_getClass("_UIRemoteKeyboards"); Method m = c ? class_getClassMethod(c, sel_registerName("enabled")) : NULL; if(m) method_setImplementation(m, (IMP)no); }

enum { DIGITIZER = 11 };
static struct { uint32_t (*type)(void *); long (*integer)(void *, uint32_t); double (*real)(void *, uint32_t); const void *(*children)(void *); unsigned (*context)(void *); } hid;
typedef struct { unsigned context; int count; MocUiPoint list[12]; } Batch;
static void deliver(void *p){ void *pool = objc_autoreleasePoolPush(); Batch *b = p; for(int i = 0; i < b->count; i++) g_direct(b->list[i], b->context); free(b); objc_autoreleasePoolPop(pool); }
static void add_finger(Batch *b, void *e){
    long mask = hid.integer(e, DIGITIZER << 16 | 7), touch = hid.integer(e, DIGITIZER << 16 | 9);
    if(b->count == 12 || (!touch && !(mask & 3))) return;                                      /* hovering */
    MocUiPoint p = {!touch ? 2 : mask & 2 ? 0 : 1, (int)hid.integer(e, DIGITIZER << 16 | 5), hid.real(e, DIGITIZER << 16 | 0), hid.real(e, DIGITIZER << 16 | 1)};
    b->list[b->count++] = p;
}
static void received(void *target, void *refcon, void *service, void *e){
    (void)target; (void)refcon; (void)service;
    if(!e || hid.type(e) != DIGITIZER) return;
    Batch *b = calloc(1, sizeof *b); if(!b) return;
    if(hid.context) b->context = hid.context(e);
    const void *fingers = hid.children(e); long n = fingers ? CFArrayGetCount(fingers) : 0;
    for(long i = 0; i < n; i++){ void *c = (void*)CFArrayGetValueAtIndex(fingers, i); if(hid.type(c) == DIGITIZER) add_finger(b, c); }
    if(b->count) dispatch_async_f(dispatch_get_main_queue(), b, deliver); else free(b);
}
static void input(void *unused){
    (void)unused;
    *(void**)&hid.type = find("IOHIDEventGetType"); *(void**)&hid.integer = find("IOHIDEventGetIntegerValue"); *(void**)&hid.real = find("IOHIDEventGetFloatValue"); *(void**)&hid.children = find("IOHIDEventGetChildren");
    *(void**)&hid.context = find("BKSHIDEventGetContextIDFromEvent");
    void *(*listen_)(void (*)(void *, void *, void *, void *)) = (void *(*)(void (*)(void *, void *, void *, void *)))find("BKSHIDEventRegisterEventCallback");
    if(listen_ && hid.type && hid.integer && hid.real && hid.children) listen_(received); else moc_ui_note("no events from the system");
    void (*events)(unsigned char) = (void(*)(unsigned char))find("GSEventInitialize"); void (*mode)(const void *) = (void(*)(const void *))find("GSEventPushRunLoopMode");
    if(events && mode){ events(0); mode(kCFRunLoopDefaultMode); }
}
static void finish(void *unused){ (void)unused; ((void(*)(id,SEL))objc_msgSend)(boot.app, sel_registerName("__completeAndRunAsPlugin")); }

int moc_ui_app_start(const char *application, const char *delegate, void (*direct)(MocUiPoint, unsigned), char *why, size_t cap){
    static const char *const needed[] = {"GSInitialize","BKSDisplayServicesStart","UIApplicationInitialize","UIApplicationInstantiateSingleton"};
    static const struct { const char *name; void (*run)(void *); } steps[] = {
        {"Info.plist without scenes",without_scenes},{"GSInitialize",graphics},{"BKSDisplayServicesStart",display},{"UIApplicationInitialize",prepare_app},{"keyboard",own_keyboard},
        {"UIApplicationInstantiateSingleton",make_app},{"delegate",set_delegate},{"input",input},{"__completeAndRunAsPlugin",finish}};
    boot.application = application; boot.delegate = delegate; g_direct = direct;
    moc_ui_step(1, "frameworks");
    static const char *const libraries[] = {PRIVATE("BackBoardServices"),PRIVATE("GraphicsServices"),PRIVATE("SpringBoardServices"),PRIVATE("FrontBoardServices"),"/System/Library/Frameworks/IOKit.framework/IOKit"};
    for(size_t i = 0; i < sizeof libraries / sizeof *libraries; i++) dlopen(libraries[i], RTLD_LAZY);
    for(size_t i = 0; i < sizeof needed / sizeof *needed; i++) if(!find(needed[i])){ snprintf(why, cap, "step 1: %s is missing", needed[i]); return 1; }
    void (*handler)(void (*)(id)) = (void(*)(void(*)(id)))find("NSSetUncaughtExceptionHandler"); if(handler) handler(uncaught);
    for(int i = 0; i < (int)(sizeof steps / sizeof *steps); i++){
        void *exception = NULL; int number = i + 2; moc_ui_step(number, steps[i].name);
        if(moc_objc_try(steps[i].run, NULL, &exception)){
            char s[380] = "exception"; if(exception){ text_of_exception((id)exception, s, sizeof s); objc_release(exception); }
            if(steps[i].run == own_keyboard || steps[i].run == input || steps[i].run == without_scenes){ moc_ui_note(s); continue; }      /* works without */
            snprintf(why, cap, "step %d (%s): %s", number, steps[i].name, s); return number;
        }
        if(steps[i].run == make_app && !answers(boot.app,"__completeAndRunAsPlugin")){ snprintf(why, cap, "step %d: %s", number, boot.app ? "UIApplication has no __completeAndRunAsPlugin" : "no UIApplication"); return number; }
    }
    return 0;
}

void moc_ui_app_run(void){ const void *const *tracking = find("UITrackingRunLoopMode"); for(;;) ut_loop(tracking ? *tracking : NULL, NULL, NULL); }

/* ---------- touches ---------- */
int moc_ui_app_sending;
enum { BEGAN, MOVED, STATIONARY, ENDED, CANCELLED, HANDS = 12 };
static struct { id touch, window; void *view; int finger; Point at; } g_live[HANDS];
static double uptime(void){ id p = ask(kind("NSProcessInfo"),"processInfo"); return answers(p,"systemUptime") ? ((double(*)(id,SEL))objc_msgSend)(p, sel_registerName("systemUptime")) : 0; }
static void place(id touch, Point p, int first){ if(answers(touch,"_setLocationInWindow:resetPrevious:")) ((void(*)(id,SEL,Point,_Bool))objc_msgSend)(touch, sel_registerName("_setLocationInWindow:resetPrevious:"), p, first != 0); }
static long phase_of(id touch){ return answers(touch,"phase") ? ((long(*)(id,SEL))objc_msgSend)(touch, sel_registerName("phase")) : ENDED; }
/* The low level event UIKit expects behind its touches: a hand with one child per finger. NULL = these functions are missing; UIKit does without it for ordinary controls. */
static void *hand(void){
    typedef void *(*Hand)(const void*, uint64_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, double, double, double, double, double, unsigned char, unsigned char, uint32_t);
    typedef void *(*Finger)(const void*, uint64_t, uint32_t, uint32_t, uint32_t, double, double, double, double, double, unsigned char, unsigned char, uint32_t);
    static Hand make_hand; static Finger make_finger; static void (*append)(void *, void *, uint32_t); static void (*set)(void *, uint32_t, long);
    if(!make_hand){ make_hand = (Hand)find("IOHIDEventCreateDigitizerEvent"); make_finger = (Finger)find("IOHIDEventCreateDigitizerFingerEvent"); *(void**)&append = find("IOHIDEventAppendEvent"); *(void**)&set = find("IOHIDEventSetIntegerValue"); }
    if(!make_hand || !make_finger || !append || !set) return NULL;
    uint64_t t = mach_absolute_time(); void *h = make_hand(NULL, t, 3, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 1, 0);
    if(!h) return NULL;
    set(h, DIGITIZER << 16 | 25, 1);                                                            /* part of the display */
    for(int i = 0; i < HANDS; i++){
        if(!g_live[i].touch) continue;
        long phase = phase_of(g_live[i].touch); int on = phase < ENDED;
        void *f = make_finger(NULL, t, (uint32_t)i + 1, 2, phase == MOVED ? 4 : 3, g_live[i].at.x, g_live[i].at.y, 0, 0, 0, (unsigned char)on, (unsigned char)on, 0);
        if(!f) continue;
        set(f, DIGITIZER << 16 | 25, 1); append(h, f, 0);
        if(answers(g_live[i].touch,"_setHidEvent:")) ((void(*)(id,SEL,void*))objc_msgSend)(g_live[i].touch, sel_registerName("_setHidEvent:"), f);
        CFRelease(f);
    }
    return h;
}
static id new_touch(const MocUiFinger *f, int first, double now){
    static double last; static Point where; static id window; static long taps;
    id t = ask(ask(kind("UITouch"),"alloc"),"init"); if(!t) return NULL;
    Point p = {f->at.x, f->at.y};
    taps = window == (id)f->window && now - last < 0.35 && fabs(p.x - where.x) + fabs(p.y - where.y) < 40 ? taps + 1 : 1;
    last = now; where = p; window = (id)f->window;
    give(t, "setWindow:", (id)f->window);                                                       /* first: it clears other values */
    place(t, p, 1); give(t, "setView:", (id)f->view); give(t, "setGestureView:", (id)f->view);
    give_int(t, "setPhase:", BEGAN); give_int(t, "setTapCount:", taps);
    give_flag(t, "_setIsTapToClick:", 0); give_flag(t, "_setIsFirstTouchForView:", first); give_flag(t, "setIsTap:", 1); give_real(t, "setTimestamp:", now);
    return t;
}
static int touched(void *view){ for(int i = 0; i < HANDS; i++) if(g_live[i].touch && g_live[i].view == view) return 1; return 0; }
static int send(id window){
    id app = ask(kind("UIApplication"),"sharedApplication"), event = ask(app,"_touchesEvent");
    if(!event && answers(app,"_touchesEventForWindow:")) event = ((id(*)(id,SEL,id))objc_msgSend)(app, sel_registerName("_touchesEventForWindow:"), window);
    if(!answers(event,"_clearTouches") || !answers(event,"_addTouch:forDelayedDelivery:")) return 1;
    ask(event,"_clearTouches");
    void *h = hand();
    if(h){ if(answers(event,"_setHIDEvent:")) ((void(*)(id,SEL,void*))objc_msgSend)(event, sel_registerName("_setHIDEvent:"), h); CFRelease(h); }
    for(int i = 0; i < HANDS; i++) if(g_live[i].touch) ((void(*)(id,SEL,id,_Bool))objc_msgSend)(event, sel_registerName("_addTouch:forDelayedDelivery:"), g_live[i].touch, 0);
    moc_ui_app_sending++; give(app, "sendEvent:", event); moc_ui_app_sending--;
    for(int i = 0; i < HANDS; i++){                                                             /* what ended is over; the rest rests until it changes again */
        id t = g_live[i].touch; if(!t) continue;
        if(phase_of(t) >= ENDED){ g_live[i].touch = NULL; objc_release(t); } else give_int(t, "setPhase:", STATIONARY);
    }
    return 0;
}
int moc_ui_app_touch(const MocUiFinger *f, int count){
    double now = uptime(); int changed = 0; id window = NULL;
    for(int i = 0; i < count; i++){
        int slot = -1, empty = -1;
        for(int k = 0; k < HANDS; k++){ if(g_live[k].touch && g_live[k].finger == f[i].at.finger) slot = k; else if(!g_live[k].touch && empty < 0) empty = k; }
        if(f[i].at.phase == 0){
            if(slot >= 0){ give_int(g_live[slot].touch, "setPhase:", CANCELLED); send(g_live[slot].window); empty = slot; }      /* its end was lost */
            if(empty < 0 || !f[i].window || !f[i].view || !(g_live[empty].touch = new_touch(&f[i], !touched(f[i].view), now))) continue;
            slot = empty; g_live[slot].finger = f[i].at.finger; g_live[slot].window = (id)f[i].window; g_live[slot].view = f[i].view;
        } else {
            if(slot < 0) continue;
            Point p = {f[i].at.x, f[i].at.y};
            place(g_live[slot].touch, p, 0); give_real(g_live[slot].touch, "setTimestamp:", now); give_int(g_live[slot].touch, "setPhase:", f[i].at.phase == 1 ? MOVED : ENDED);
        }
        g_live[slot].at = (Point){f[i].at.x, f[i].at.y}; window = g_live[slot].window; changed = 1;
    }
    return changed ? send(window) : 0;
}
void moc_ui_app_forget(void *window){
    int some = 0;
    for(int i = 0; i < HANDS; i++) if(g_live[i].touch && g_live[i].window == (id)window){ give_int(g_live[i].touch, "setPhase:", CANCELLED); some = 1; }
    if(some && !moc_ui_app_sending) send((id)window);                                          /* a control closed its own window: the event is being delivered */
}

/* ---------- drawing ---------- */
unsigned moc_ui_app_layer(void *layer, int ignores, void **out){
    id maker = kind("CAContext"), options = ask(kind("NSMutableDictionary"),"dictionary"), *key = (id*)find("kCAContextIgnoresHitTest");
    if(!answers(maker,"remoteContextWithOptions:")) return 0;
    if(ignores && key && *key) ((void(*)(id,SEL,id,id))objc_msgSend)(options, sel_registerName("setObject:forKey:"), ((id(*)(id,SEL,_Bool))objc_msgSend)(kind("NSNumber"), sel_registerName("numberWithBool:"), 1), *key);
    id c = ask(((id(*)(id,SEL,id))objc_msgSend)(maker, sel_registerName("remoteContextWithOptions:"), options), "retain");
    if(!answers(c,"setLayer:") || !answers(c,"contextId")) return 0;
    give(c, "setLayer:", (id)layer); *out = c;
    return ((unsigned(*)(id,SEL))objc_msgSend)(c, sel_registerName("contextId"));
}
void moc_ui_app_layer_end(void *context){ id c = (id)context; if(!c) return; give(c, "setLayer:", NULL); ask(c, "invalidate"); objc_release(c); }

void moc_ui_app_keyboards(void (*each)(void *)){
    id c = kind("UIWindow"); if(!answers(c,"allWindowsIncludingInternalWindows:onlyVisibleWindows:")) return;
    id list = ((id(*)(id,SEL,_Bool,_Bool))objc_msgSend)(c, sel_registerName("allWindowsIncludingInternalWindows:onlyVisibleWindows:"), 1, 1);
    unsigned long n = answers(list,"count") ? ((unsigned long(*)(id,SEL))objc_msgSend)(list, sel_registerName("count")) : 0;
    for(unsigned long i = 0; i < n; i++){
        id w = ((id(*)(id,SEL,unsigned long))objc_msgSend)(list, sel_registerName("objectAtIndex:"), i); const char *name = class_getName(object_getClass(w));
        if(strstr(name, "TextEffects") || strstr(name, "Keyboard")) each(w);
    }
}
int moc_ui_app_orientation(void){
    static id observer; if(!observer) observer = ask(ask(kind("FBSOrientationObserver"),"alloc"),"init");
    return answers(observer,"activeInterfaceOrientation") ? (int)((long(*)(id,SEL))objc_msgSend)(observer, sel_registerName("activeInterfaceOrientation")) : 0;
}
#else
typedef int moc_script_ui_app_placeholder;
#endif
