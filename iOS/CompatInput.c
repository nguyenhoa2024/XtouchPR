/* CompatInput.c: see CompatInput.h. Private services are looked up at run time and answer only when the signed entitlements allow it; every missing one is a clean failure.
   Objects are used through the Objective-C runtime, as in SystemControl.c, so that plain Darwin headers can type-check this file. */
#include "CompatInput.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif
#if defined(__APPLE__) && TARGET_OS_IOS
#include <dlfcn.h>
#include <mach/mach_time.h>
#include <math.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

extern int moc_host_screen_size(double *w, double *h);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);
/* CoreFoundation, declared here because its headers are part of the iOS SDK only. */
extern void CFRelease(const void *o);
extern const void *CFRunLoopGetCurrent(void);
extern int CFRunLoopRunInMode(const void *mode, double seconds, unsigned char once);
extern void CFRunLoopStop(const void *loop);
extern long CFArrayGetCount(const void *a);
extern const void *CFArrayGetValueAtIndex(const void *a, long i);
extern const void *const kCFRunLoopDefaultMode;
typedef struct { double x, y; } Point;
typedef struct { double x, y, w, h; } Rect;
typedef struct { unsigned long location, length; } Range;

static void *find(const char *library, const char *name){ if(library) dlopen(library, RTLD_LAZY); return dlsym(RTLD_DEFAULT, name); }
static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static id ask(id o, const char *name){ return answers(o,name) ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) : NULL; }
static id kind(const char *name){ return (id)objc_getClass(name); }
static id string(const char *s){ return ((id(*)(id,SEL,const char*))objc_msgSend)(kind("NSString"), sel_registerName("stringWithUTF8String:"), s); }
static id integer(long long v){ return ((id(*)(id,SEL,long long))objc_msgSend)(kind("NSNumber"), sel_registerName("numberWithLongLong:"), v); }
static void put_object(id d, id key, id value){ if(d && key && value) ((void(*)(id,SEL,id,id))objc_msgSend)(d, sel_registerName("setObject:forKey:"), value, key); }
static unsigned long count_of(id list){ return answers(list,"count") ? ((unsigned long(*)(id,SEL))objc_msgSend)(list, sel_registerName("count")) : 0; }
static id item(id list, unsigned long i){ return ((id(*)(id,SEL,unsigned long))objc_msgSend)(list, sel_registerName("objectAtIndex:"), i); }

/* ---------- input events of the device ---------- */
typedef void (*EventSeen)(void *target, void *refcon, void *service, void *event);
enum { DIGITIZER = 11, KEYBOARD = 3 };
static void (*volatile g_seen[2])(const MocInputEvent *);
static void seen(const MocInputEvent *m){ for(int i = 0; i < 2; i++){ void (*f)(const MocInputEvent *) = g_seen[i]; if(f) f(m); } }
static const void *g_loop; static pthread_t g_watcher; static int g_ready;                    /* 0 starting, 1 watching, -1 failed */
static volatile int g_end;
static pthread_mutex_t g_watch_lock = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t g_watch_told = PTHREAD_COND_INITIALIZER;
static struct {
    void *(*create)(const void *); void (*observe)(void *, EventSeen, void *, void *); void (*ignore)(void *, EventSeen, void *, void *);
    void (*schedule)(void *, const void *, const void *); void (*unschedule)(void *, const void *, const void *);
    uint32_t (*type)(void *); long (*integer)(void *, uint32_t); double (*real)(void *, uint32_t); const void *(*children)(void *); uint64_t (*stamp)(void *), (*sender)(void *);
} hid;
static void one_finger(void *e, const MocInputEvent *base, double w, double h){
    MocInputEvent m = *base; long mask = hid.integer(e, DIGITIZER << 16 | 7), touch = hid.integer(e, DIGITIZER << 16 | 9);
    m.phase = !touch ? 2 : mask & 2 ? 0 : 1;                                                    /* mask 2: the contact itself changed */
    if(!touch && !(mask & 3)) return;                                                          /* hovering */
    m.finger = (int)hid.integer(e, DIGITIZER << 16 | 5);
    m.x = hid.real(e, DIGITIZER << 16 | 0) * w; m.y = hid.real(e, DIGITIZER << 16 | 1) * h;
    m.pressure = hid.real(e, DIGITIZER << 16 | 10); m.twist = hid.real(e, DIGITIZER << 16 | 12); m.accuracy = hid.real(e, DIGITIZER << 16 | 26);
    seen(&m);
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
        const void *fingers = hid.children(e); long n = fingers ? CFArrayGetCount(fingers) : 0;
        for(long i = 0; i < n; i++){ void *c = (void*)CFArrayGetValueAtIndex(fingers, i); if(hid.type(c) == DIGITIZER) one_finger(c, &m, w, h); }
        if(!n && hid.integer(e, DIGITIZER << 16 | 4) == 2) one_finger(e, &m, w, h);            /* a finger without its hand */
    }
}
static void tell(int state){ pthread_mutex_lock(&g_watch_lock); g_ready = state; pthread_cond_broadcast(&g_watch_told); pthread_mutex_unlock(&g_watch_lock); }
static void *watch_events(void *unused){
    (void)unused; void *pool = objc_autoreleasePoolPush();
    void *client = hid.create(NULL);
    if(!client){ tell(-1); objc_autoreleasePoolPop(pool); return NULL; }
    g_loop = CFRunLoopGetCurrent();
    hid.schedule(client, g_loop, kCFRunLoopDefaultMode); hid.observe(client, any_event, NULL, NULL);
    tell(1);
    while(!g_end) CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.25, 0);                          /* a stop sent before the loop runs is lost: look at the flag too */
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
    g_ready = g_end = 0;
    if(pthread_create(&g_watcher, NULL, watch_events, NULL)) return 1;
    pthread_mutex_lock(&g_watch_lock); while(!g_ready) pthread_cond_wait(&g_watch_told, &g_watch_lock); int state = g_ready; pthread_mutex_unlock(&g_watch_lock);
    if(state < 0){ pthread_join(g_watcher, NULL); g_ready = 0; return 1; }
    return 0;
}
int moc_input_watch(int place, void (*f)(const MocInputEvent *)){
    static pthread_mutex_t order = PTHREAD_MUTEX_INITIALIZER;
    pthread_mutex_lock(&order);
    int code = 0; g_seen[place] = f;
    if(f && g_ready != 1 && (code = start_watching())) g_seen[place] = NULL;
    if(!g_seen[0] && !g_seen[1] && g_ready == 1){ g_end = 1; CFRunLoopStop(g_loop); pthread_join(g_watcher, NULL); g_ready = 0; }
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
    for(int i = 0; i < count; i++) put_object(d, string(properties[i].key), properties[i].text ? string(properties[i].text) : integer(properties[i].number));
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

/* ---------- text elements ---------- */
typedef struct { char *s; size_t n, cap; int failed; } Text;
typedef struct { Text out; double scale; int left; int (*stop)(void *); void *ctx; } Walk;
static void add(Text *t, const char *s, size_t n){
    if(t->failed) return;
    if(t->n + n + 1 > t->cap){
        size_t cap = t->cap ? t->cap * 2 : 8192; while(cap < t->n + n + 1) cap *= 2;
        char *p = realloc(t->s, cap); if(!p){ t->failed = 1; return; }
        t->s = p; t->cap = cap;
    }
    memcpy(t->s + t->n, s, n); t->n += n; t->s[t->n] = 0;
}
static void word(Text *t, const char *s){ add(t, s, strlen(s)); }
static void quoted(Text *t, const char *s){
    add(t, "\"", 1);
    for(const char *p = s; *p; p++){
        unsigned char c = (unsigned char)*p; char b[8];
        if(c == '"' || c == '\\'){ b[0] = '\\'; b[1] = (char)c; add(t, b, 2); } else if(c < 32){ snprintf(b, sizeof b, "\\u%04x", c); word(t, b); } else add(t, p, 1);
    }
    add(t, "\"", 1);
}
static void name(Text *t, const char *key){ if(t->n && t->s[t->n - 1] != '{') add(t, ",", 1); quoted(t, key); add(t, ":", 1); }
static void number(Text *t, const char *key, double v){ char b[40]; snprintf(b, sizeof b, v == floor(v) && fabs(v) < 1e15 ? "%.0f" : "%.3f", v); name(t, key); word(t, isfinite(v) ? b : "0"); }
static const char *utf8(id s){ return answers(s,"UTF8String") ? ((const char*(*)(id,SEL))objc_msgSend)(s, sel_registerName("UTF8String")) : NULL; }
static void text_of(Text *t, const char *key, id v){
    if(!answers(v,"UTF8String") && answers(v,"stringValue")) v = ask(v,"stringValue");
    const char *s = utf8(v); if(s && *s){ name(t, key); quoted(t, s); }
}
static void flag(Text *t, const char *key, id e, const char *selector){ if(answers(e,selector)){ name(t, key); word(t, ((_Bool(*)(id,SEL))objc_msgSend)(e, sel_registerName(selector)) ? "true" : "false"); } }
static const struct { unsigned long long bit; const char *name; } TRAITS[] = {
    {1ULL,"Button"},{1ULL<<1,"Link"},{1ULL<<2,"Image"},{1ULL<<3,"Selected"},{1ULL<<4,"PlaysSound"},{1ULL<<5,"KeyboardKey"},{1ULL<<6,"StaticText"},{1ULL<<7,"SummaryElement"},{1ULL<<8,"NotEnabled"},{1ULL<<9,"UpdatesFrequently"},
    {1ULL<<10,"SearchField"},{1ULL<<11,"StartsMediaSession"},{1ULL<<12,"Adjustable"},{1ULL<<13,"AllowsDirectInteraction"},{1ULL<<14,"CausesPageTurn"},{1ULL<<15,"TabBar"},{1ULL<<16,"Header"},{1ULL<<17,"WebContent"},
    {1ULL<<18,"TextEntry"},{1ULL<<21,"IsEditing"},{1ULL<<33,"Scrollable"},{1ULL<<53,"Toggle"}};
static void element(Walk *w, id e, int depth){
    Text *t = &w->out; w->left--;
    add(t, "{", 1);
    text_of(t, "text", ask(e,"label")); text_of(t, "value", ask(e,"value")); text_of(t, "identifier", ask(e,"identifier")); text_of(t, "hint", ask(e,"hint")); text_of(t, "bundleId", ask(e,"bundleId"));
    text_of(t, "speechInputLabel", ask(e,"speechInputLabel")); text_of(t, "speakThisString", ask(e,"speakThisString"));
    if(answers(e,"frame")){
        Rect r = ((Rect(*)(id,SEL))objc_msgSend)(e, sel_registerName("frame"));
        number(t, "x", round(r.x * w->scale)); number(t, "y", round(r.y * w->scale)); number(t, "width", round(r.w * w->scale)); number(t, "height", round(r.h * w->scale));
        Point c = {r.x + r.w / 2, r.y + r.h / 2};
        if(answers(e,"centerPoint")){ Point p = ((Point(*)(id,SEL))objc_msgSend)(e, sel_registerName("centerPoint")); if(isfinite(p.x) && isfinite(p.y) && (p.x || p.y)) c = p; }
        name(t, "centerPoint"); add(t, "{", 1); number(t, "x", c.x * w->scale); number(t, "y", c.y * w->scale); add(t, "}", 1);
    }
    if(answers(e,"traits")){
        unsigned long long bits = ((unsigned long long(*)(id,SEL))objc_msgSend)(e, sel_registerName("traits")); char b[24]; int some = 0;
        snprintf(b, sizeof b, "%llu", bits); name(t, "traits"); word(t, b); name(t, "traitsDescription"); add(t, "[", 1);
        for(size_t i = 0; i < sizeof TRAITS / sizeof *TRAITS; i++) if(bits & TRAITS[i].bit){ if(some++) add(t, ",", 1); quoted(t, TRAITS[i].name); }
        add(t, "]", 1);
    }
    flag(t, "isVisible", e, "isVisible"); flag(t, "hasTextEntry", e, "hasTextEntry"); flag(t, "hasWebContent", e, "hasWebContent"); flag(t, "isMap", e, "isMap");
    flag(t, "isMathEquation", e, "isMathEquation"); flag(t, "isKeyboardKey", e, "isKeyboardKey"); flag(t, "isAccessibleElement", e, "isAccessibleElement");
    if(answers(e,"windowContextId")) number(t, "windowContextId", ((unsigned(*)(id,SEL))objc_msgSend)(e, sel_registerName("windowContextId")));
    if(answers(e,"windowDisplayId")) number(t, "windowDisplayId", ((unsigned(*)(id,SEL))objc_msgSend)(e, sel_registerName("windowDisplayId")));
    if(answers(e,"selectedTextRange")){
        Range r = ((Range(*)(id,SEL))objc_msgSend)(e, sel_registerName("selectedTextRange"));
        name(t, "selectedTextRange"); add(t, "{", 1); number(t, "location", r.location > 2147483647UL ? 2147483647.0 : (double)r.location); number(t, "length", r.length > 2147483647UL ? 0 : (double)r.length); add(t, "}", 1);
    }
    id labels = ask(e,"userInputLabels");
    if(count_of(labels)){
        int some = 0; name(t, "userInputLabels"); add(t, "[", 1);
        for(unsigned long i = 0; i < count_of(labels); i++){ const char *s = utf8(item(labels, i)); if(s){ if(some++) add(t, ",", 1); quoted(t, s); } }
        add(t, "]", 1);
    }
    if(depth > 0){
        id children = ask(e,"children"); unsigned long n = count_of(children); int some = 0;
        if(n){
            name(t, "children"); add(t, "[", 1);
            for(unsigned long i = 0; i < n && w->left > 0 && !w->stop(w->ctx); i++){ if(some++) add(t, ",", 1); element(w, item(children, i), depth - 1); }
            add(t, "]", 1);
        }
    }
    add(t, "}", 1);
}
/* Applications describe their controls only while an assistive client asks for it. The switches are set back by moc_input_elements_end. */
static int g_switched;                          /* bit 0 automation, bit 1 application accessibility: turned on here */
static int ax_switch(int on){
    static int (*state[2])(void); static void (*change[2])(int);
    if(!state[0]){
        static const char LIB[] = "/usr/lib/libAccessibility.dylib";
        *(void**)&state[0] = find(LIB,"_AXSAutomationEnabled"); *(void**)&change[0] = find(NULL,"_AXSSetAutomationEnabled");
        *(void**)&state[1] = find(NULL,"_AXSApplicationAccessibilityEnabled"); *(void**)&change[1] = find(NULL,"_AXSApplicationAccessibilitySetEnabled");
    }
    int fresh = 0;
    for(int i = 0; i < 2; i++){
        if(!state[i] || !change[i]) continue;
        if(on && !state[i]()){ change[i](1); g_switched |= 1 << i; fresh = 1; }
        if(!on && (g_switched & 1 << i)) change[i](0);
    }
    if(!on) g_switched = 0;
    return fresh;
}
void moc_input_elements_end(void){ if(g_switched) ax_switch(0); }
char *moc_input_elements(int pid, double x, double y, double scale, int depth, int max, int (*stop)(void *), void *ctx){
    void *(*app)(int) = (void *(*)(int))find("/System/Library/PrivateFrameworks/AXRuntime.framework/AXRuntime", "AXUIElementCreateAppElementWithPid");
    int (*hit)(void *, float, float, void **) = (int (*)(void *, float, float, void **))dlsym(RTLD_DEFAULT, "AXUIElementCopyElementAtPosition");
    id AXElement = kind("AXElement");
    if(!app || !answers(AXElement,"elementWithAXUIElement:") || !(scale > 0)) return NULL;
    int fresh = ax_switch(1);
    Walk w = {{0}, scale, max, stop, ctx};
    /* Just switched on: the application needs a moment to load its descriptions. */
    for(int turn = 0; turn < (fresh ? 20 : 3) && !stop(ctx); turn++){
        void *root = app(pid), *found = NULL; id list = NULL;
        if(x >= 0){ if(root && hit && !hit(root, (float)(x / scale), (float)(y / scale), &found) && found){ id e = ((id(*)(id,SEL,void*))objc_msgSend)(AXElement, sel_registerName("elementWithAXUIElement:"), found); if(e){ add(&w.out, "[", 1); element(&w, e, depth); add(&w.out, "]", 1); } } }
        else if(root){
            id e = ((id(*)(id,SEL,void*))objc_msgSend)(AXElement, sel_registerName("elementWithAXUIElement:"), root);
            static const char *const from[] = {"explorerElements","visibleElements","children"};
            for(int i = 0; i < 3 && !count_of(list); i++) list = ask(e, from[i]);
            unsigned long n = count_of(list); int some = 0;
            if(n){
                add(&w.out, "[", 1);
                for(unsigned long i = 0; i < n && w.left > 0 && !stop(ctx); i++){ if(some++) add(&w.out, ",", 1); element(&w, item(list, i), depth); }
                add(&w.out, "]", 1);
            }
        }
        if(found) CFRelease(found);
        if(root) CFRelease(root);
        if(w.out.n) break;
        usleep(100000);
    }
    if(w.out.failed){ free(w.out.s); return NULL; }
    return w.out.s;
}

/* ---------- above every application (main thread) ---------- */
static id window_host(void){
    static id controller;
    if(!controller){
        dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_LAZY);
        controller = ask(ask(kind("SBSAccessibilityWindowHostingController"),"alloc"),"init");
    }
    return answers(controller,"registerWindowWithContextID:atLevel:") ? controller : NULL;
}
int moc_input_context_show(unsigned context, double level){
    id host = window_host(); if(!host || !context) return 1;
    ((void(*)(id,SEL,unsigned,double))objc_msgSend)(host, sel_registerName("registerWindowWithContextID:atLevel:"), context, level);
    return 0;
}
int moc_input_context_hide(unsigned context){
    id host = window_host(); if(!answers(host,"unregisterWindowWithContextID:")) return 1;
    ((void(*)(id,SEL,unsigned))objc_msgSend)(host, sel_registerName("unregisterWindowWithContextID:"), context);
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
