/* Fingers of the user for catchTouchPoint(): digitizer events read with com.apple.private.hid.client.event-monitor, the entitlement the volume buttons already use (HID.c).
   Only listens while a script waits; the client is made once and kept, because the system offers no way to unregister a callback. */
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif
int moc_touch_watch(int on);
int moc_touch_next(double *x, double *y);
#if defined(__APPLE__) && TARGET_OS_IOS
#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdint.h>

typedef struct __IOHIDEvent *EventRef;
typedef struct __IOHIDEventSystemClient *ClientRef;
typedef void (*fn_callback)(void *target, void *refcon, void *service, EventRef event);
/* Field = type << 16 | index, as in IOHIDEventTypes.h of IOHIDFamily. */
enum { TYPE_DIGITIZER = 11, FIELD_X = 11 << 16, FIELD_Y = 11 << 16 | 1, FIELD_MASK = 11 << 16 | 7, FIELD_TOUCH = 11 << 16 | 9, MASK_TOUCH = 2, KEEP = 64 };

static uint32_t (*event_type)(EventRef);
static CFIndex (*event_int)(EventRef, uint32_t);
static double (*event_float)(EventRef, uint32_t);
static CFArrayRef (*event_children)(EventRef);
static ClientRef client;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static double points[KEEP][2];
static int head, count, listening;

static void add(EventRef e) {
    if (event_type(e) != TYPE_DIGITIZER || !(event_int(e, FIELD_MASK) & MASK_TOUCH) || !event_int(e, FIELD_TOUCH)) return;
    double x = event_float(e, FIELD_X), y = event_float(e, FIELD_Y);
    if (!(x >= 0 && x <= 1 && y >= 0 && y <= 1)) return;
    pthread_mutex_lock(&lock);
    if (listening && count < KEEP) { double *p = points[(head + count++) % KEEP]; p[0] = x; p[1] = y; }
    pthread_mutex_unlock(&lock);
}
static void received(void *target, void *refcon, void *service, EventRef e) {
    (void)target; (void)refcon; (void)service;
    if (!e || event_type(e) != TYPE_DIGITIZER) return;
    CFArrayRef fingers = event_children(e);                       /* the hand carries one child per finger */
    CFIndex n = fingers ? CFArrayGetCount(fingers) : 0;
    for (CFIndex i = 0; i < n; i++) add((EventRef)CFArrayGetValueAtIndex(fingers, i));
}
int moc_touch_watch(int on) {
    pthread_mutex_lock(&lock); head = count = 0; listening = on != 0; pthread_mutex_unlock(&lock);
    if (!on || client) return 0;
    ClientRef (*make)(CFAllocatorRef) = (ClientRef (*)(CFAllocatorRef))dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientCreate");
    void (*reg)(ClientRef, fn_callback, void *, void *) = (void (*)(ClientRef, fn_callback, void *, void *))dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientRegisterEventCallback");
    void (*sched)(ClientRef, CFRunLoopRef, CFStringRef) = (void (*)(ClientRef, CFRunLoopRef, CFStringRef))dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientScheduleWithRunLoop");
    event_type = (uint32_t (*)(EventRef))dlsym(RTLD_DEFAULT, "IOHIDEventGetType");
    event_int = (CFIndex (*)(EventRef, uint32_t))dlsym(RTLD_DEFAULT, "IOHIDEventGetIntegerValue");
    event_float = (double (*)(EventRef, uint32_t))dlsym(RTLD_DEFAULT, "IOHIDEventGetFloatValue");
    event_children = (CFArrayRef (*)(EventRef))dlsym(RTLD_DEFAULT, "IOHIDEventGetChildren");
    if (!make || !reg || !sched || !event_type || !event_int || !event_float || !event_children || !(client = make(kCFAllocatorDefault))) { moc_touch_watch(0); return 1; }
    sched(client, CFRunLoopGetMain(), kCFRunLoopDefaultMode);
    reg(client, received, 0, 0);
    return 0;
}
int moc_touch_next(double *x, double *y) {
    pthread_mutex_lock(&lock);
    int some = count > 0;
    if (some) { *x = points[head][0]; *y = points[head][1]; head = (head + 1) % KEEP; count--; }
    pthread_mutex_unlock(&lock);
    return some;
}
#else
int moc_touch_watch(int on) { return on != 0; }
int moc_touch_next(double *x, double *y) { (void)x; (void)y; return 0; }
#endif
