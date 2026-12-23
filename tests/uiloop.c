/* iOS/ScriptUILoop.h with the Core Foundation of the Swift toolchain: a stopped run loop goes on, a source that only exists in the mode for dragging is served, an idle loop sleeps.
   cc -std=gnu11 -I iOS tests/uiloop.c -L$TOOLCHAIN/lib/swift/linux -lFoundation -lpthread */
#include "ScriptUILoop.h"
#include <pthread.h>
#include <stdio.h>
#include <unistd.h>
extern const void *CFRunLoopGetMain(void); extern void CFRunLoopStop(const void *), CFRunLoopWakeUp(const void *), CFRunLoopAddTimer(const void *, const void *, const void *);
extern double CFAbsoluteTimeGetCurrent(void); extern const void *CFStringCreateWithCString(const void *, const char *, unsigned);
extern const void *CFRunLoopTimerCreate(const void *, double at, double every, unsigned long flags, long order, void (*f)(const void *, void *), void *ctx);
static volatile int end, normal, dragging; static int bad;
#define CHECK(c) do { if(!(c)){ bad++; printf("FAIL line %d: %s\n", __LINE__, #c); } } while(0)
static void tick(const void *t, void *u){ (void)t; (void)u; normal++; }
static void drag(const void *t, void *u){ (void)t; (void)u; dragging++; }
static unsigned long turns;
static void *driver(void *u){
    (void)u; const void *loop = CFRunLoopGetMain();
    usleep(400000); unsigned long idle = turns; int d = dragging; CHECK(normal >= 5); CHECK(idle <= 1 && d == 0);      /* one long round, timers served inside */
    CFRunLoopStop(loop); usleep(500000);                                    /* what used to end the process */
    int n = normal; CHECK(dragging >= 10); usleep(300000); CHECK(normal > n);
    for(int i = 0; i < 200; i++) CFRunLoopStop(loop);
    usleep(5600000); unsigned long quiet = turns; usleep(500000); CHECK(turns - quiet <= 1);                            /* five seconds later it sleeps again */
    CHECK(normal > n + 20);
    end = 1; CFRunLoopStop(loop); return NULL;
}
int main(void){
    const void *mode = CFStringCreateWithCString(NULL, "UITrackingRunLoopMode", 0x08000100); double now = CFAbsoluteTimeGetCurrent();
    CFRunLoopAddTimer(CFRunLoopGetMain(), CFRunLoopTimerCreate(NULL, now + 0.05, 0.05, 0, 0, tick, NULL), kCFRunLoopDefaultMode);
    CFRunLoopAddTimer(CFRunLoopGetMain(), CFRunLoopTimerCreate(NULL, now + 0.02, 0.02, 0, 0, drag, NULL), mode);
    pthread_t t; pthread_create(&t, NULL, driver, NULL);
    ut_loop(mode, &end, &turns);
    pthread_join(t, NULL);
    puts(bad ? "UI LOOP FAILED" : "UI LOOP OK"); return bad != 0;
}
