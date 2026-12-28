/* LocationSim.c: simulated locations through CLSimulationManager of CoreLocation.framework, the class Apple's own tools use to tell locationd where the device "is". See LocationSim.h.
   locationd obeys only a program signed with the entitlement com.apple.locationd.simulation (boolean true). A build without it: moc_locsim_refusal()
   says so and Lua/compat/system_sim.c answers every call with that reason. Nothing is patched; the class is looked up at run time. */
#include "LocationSim.h"
#if defined(__APPLE__)
#include <mach-o/dyld.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "SystemControl.h"

extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *);
long moc_read_signed_entitlements(const char *path, char *out, size_t cap);                   /* iOS/EntitlementReader.c */
#define ENTITLEMENT "com.apple.locationd.simulation"
#define SECURITY "/System/Library/Frameworks/Security.framework/Security"
#define CORE_LOCATION "/System/Library/Frameworks/CoreLocation.framework/CoreLocation"

static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static void drop(id o){ if(o) ((void(*)(id,SEL))objc_msgSend)(o, sel_registerName("release")); }
static void tell(void *m, const char *name){ if(answers((id)m, name)) ((void(*)(id,SEL))objc_msgSend)((id)m, sel_registerName(name)); }

/* See SystemControl.h. Asked of the kernel's record of the running program, then of the signature in the program file: "no" needs both, or the only one that answers. */
int moc_signed_with(const char *entitlement){
    void *pool = objc_autoreleasePoolPush(); int yes = -1;
    id (*self_task)(void*) = (id(*)(void*))moc_symbol(SECURITY, "SecTaskCreateFromSelf");
    id (*value)(id, id, void*) = (id(*)(id,id,void*))moc_symbol(SECURITY, "SecTaskCopyValueForEntitlement");
    id task = self_task && value ? self_task(NULL) : NULL;
    if(task){
        id key = ((id(*)(id,SEL,const char*))objc_msgSend)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), entitlement), v = value(task, key, NULL);
        yes = answers(v, "boolValue") && ((_Bool(*)(id,SEL))objc_msgSend)(v, sel_registerName("boolValue"));
        drop(v); drop(task);
    }
    if(yes != 1){
        enum { ROOM = 1 << 18 };
        char path[4096], tag[256]; uint32_t n = sizeof path; char *xml = malloc(ROOM);
        if(xml && !_NSGetExecutablePath(path, &n)){
            long got = moc_read_signed_entitlements(path, xml, ROOM - 1);
            if(got > 0){
                xml[got < ROOM - 1 ? got : ROOM - 1] = 0; snprintf(tag, sizeof tag, "<key>%s</key>", entitlement);
                const char *at = strstr(xml, tag); yes = 0;
                if(at){ at += strlen(tag); at += strspn(at, " \n\t\r"); yes = !strncmp(at, "<true", 5); }
            }
        }
        free(xml);
    }
    objc_autoreleasePoolPop(pool);
    return yes;
}
const char *moc_locsim_refusal(void){
    static atomic_int known;                                              /* 0 not asked, 1 allowed, 2 refused */
    int k = atomic_load(&known);
    if(!k){ k = moc_signed_with(ENTITLEMENT) == 1 ? 1 : 2; atomic_store(&known, k); }
    return k == 1 ? NULL : "simulated_location: this build is not signed with the entitlement " ENTITLEMENT ", iOS ignores simulated locations without it";
}
void *moc_locsim_open(void){
    moc_library(CORE_LOCATION);
    Class c = objc_getClass("CLSimulationManager"); if(!c) return NULL;
    id m = ((id(*)(id,SEL))objc_msgSend)(((id(*)(id,SEL))objc_msgSend)((id)c, sel_registerName("alloc")), sel_registerName("init"));
    if(m && !answers(m, "appendSimulatedLocation:")){ drop(m); return NULL; }
    return m;
}
void moc_locsim_close(void *m){ drop((id)m); }
void moc_locsim_append(void *m, const MocSimLocation *o){
    typedef struct { double latitude, longitude; } Coordinate;            /* CLLocationCoordinate2D */
    void *pool = objc_autoreleasePoolPush();
    Class kind = objc_getClass("CLLocation");
    id when = ((id(*)(id,SEL,double))objc_msgSend)((id)objc_getClass("NSDate"), sel_registerName("dateWithTimeIntervalSince1970:"), o->timestamp);
    SEL make = sel_registerName("initWithCoordinate:altitude:horizontalAccuracy:verticalAccuracy:course:speed:timestamp:");
    if(kind && class_getInstanceMethod(kind, make) && answers((id)m, "appendSimulatedLocation:")){
        Coordinate c = {o->latitude, o->longitude};
        id l = ((id(*)(id,SEL,Coordinate,double,double,double,double,double,id))objc_msgSend)(((id(*)(id,SEL))objc_msgSend)((id)kind, sel_registerName("alloc")), make, c, o->altitude, o->horizontal_accuracy, o->vertical_accuracy, o->course, o->speed, when);
        if(l) ((void(*)(id,SEL,id))objc_msgSend)((id)m, sel_registerName("appendSimulatedLocation:"), l);
        drop(l);
    }
    objc_autoreleasePoolPop(pool);
}
void moc_locsim_flush(void *m){ tell(m, "flush"); }
void moc_locsim_start(void *m){ tell(m, "startLocationSimulation"); }
void moc_locsim_stop(void *m){ tell(m, "stopLocationSimulation"); }
void moc_locsim_clear(void *m){ tell(m, "clearSimulatedLocations"); }
static int byte_get(id m, const char *name){ return answers(m, name) ? ((uint8_t(*)(id,SEL))objc_msgSend)(m, sel_registerName(name)) : 0; }
static double double_get(id m, const char *name){ return answers(m, name) ? ((double(*)(id,SEL))objc_msgSend)(m, sel_registerName(name)) : -1; }
static void byte_set(id m, const char *name, int v){ if(answers(m, name)) ((void(*)(id,SEL,uint8_t))objc_msgSend)(m, sel_registerName(name), (uint8_t)v); }
static void double_set(id m, const char *name, double v){ if(answers(m, name)) ((void(*)(id,SEL,double))objc_msgSend)(m, sel_registerName(name), v); }
void moc_locsim_playback(void *manager, MocSimPlayback *p, int fields){
    id m = (id)manager;
    if(!fields){
        p->delivery_behavior = byte_get(m, "locationDeliveryBehavior"); p->repeat_behavior = byte_get(m, "locationRepeatBehavior");
        p->distance = double_get(m, "locationDistance"); p->interval = double_get(m, "locationInterval"); p->speed = double_get(m, "locationSpeed");
        return;
    }
    if(fields & MOC_LOCSIM_DELIVERY) byte_set(m, "setLocationDeliveryBehavior:", p->delivery_behavior);
    if(fields & MOC_LOCSIM_REPEAT) byte_set(m, "setLocationRepeatBehavior:", p->repeat_behavior);
    if(fields & MOC_LOCSIM_DISTANCE) double_set(m, "setLocationDistance:", p->distance);
    if(fields & MOC_LOCSIM_INTERVAL) double_set(m, "setLocationInterval:", p->interval);
    if(fields & MOC_LOCSIM_SPEED) double_set(m, "setLocationSpeed:", p->speed);
}
#endif
