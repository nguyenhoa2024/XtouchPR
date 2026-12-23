/* Main loop of the helper process for windows. UIKit stops the run loop whenever it changes its mode (a page is dragged, a wheel turns): inside an application GSEventRunModal then goes on in the new
   mode, a bare CFRunLoopRun() returns and the process would end. This one goes on in the default mode, which has everything UIKit registers for all modes, and for some seconds after a change also
   looks after the mode for dragging. It sleeps while nothing happens. Tested with the real Core Foundation in tests/uiloop.c. */
#ifndef MOC_SCRIPT_UI_LOOP_H
#define MOC_SCRIPT_UI_LOOP_H
#include <time.h>
extern int CFRunLoopRunInMode(const void *mode, double seconds, unsigned char once);
extern const void *const kCFRunLoopDefaultMode;
static inline double ut_clock(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
/* `tracking`: name of the mode for dragging or NULL. Returns when *end is set and the loop wakes; NULL = never. `turns` counts the rounds, for the test. */
static inline void ut_loop(const void *tracking, const volatile int *end, unsigned long *turns){
    double lively = 0;                                                      /* until then both modes are served */
    while(!end || !*end){
        int busy = ut_clock() < lively, why = CFRunLoopRunInMode(kCFRunLoopDefaultMode, busy ? 0.008 : 1e10, 0);
        if(turns) ++*turns;
        if(why == 2) lively = ut_clock() + 5;                               /* stopped */
        if(why == 1){ struct timespec t = {0, 10000000}; nanosleep(&t, NULL); }        /* the mode is empty: cannot happen with UIKit, must not become a race */
        if(busy && tracking) CFRunLoopRunInMode(tracking, 0, 0);
    }
}
#endif
