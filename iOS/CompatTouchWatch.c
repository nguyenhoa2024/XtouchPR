/* Fingers of the user for catchTouchPoint(). Listens only while a script waits (moc_input_watch): a listener that stays wakes the app for every touch of the device, for ever. */
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif
int moc_touch_watch(int on);
int moc_touch_next(double *x, double *y);
#if defined(__APPLE__) && TARGET_OS_IOS
#include "CompatInput.h"
#include <pthread.h>

extern int moc_host_screen_size(double *w, double *h);
enum { KEEP = 64 };
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static double points[KEEP][2];                                    /* 0..1 of the upright screen */
static int head, count;

static void seen(const MocInputEvent *e) {
    double w = 0, h = 0;
    if (!e->touch || e->phase != 0 || moc_host_screen_size(&w, &h) || w <= 0 || h <= 0) return;
    double x = e->x / w, y = e->y / h;
    if (!(x >= 0 && x <= 1 && y >= 0 && y <= 1)) return;
    pthread_mutex_lock(&lock);
    if (count < KEEP) { double *p = points[(head + count++) % KEEP]; p[0] = x; p[1] = y; }
    pthread_mutex_unlock(&lock);
}
int moc_touch_watch(int on) {
    int code = on ? 0 : moc_input_watch(MOC_WATCH_CATCH, NULL);
    pthread_mutex_lock(&lock); head = count = 0; pthread_mutex_unlock(&lock);
    return on ? moc_input_watch(MOC_WATCH_CATCH, seen) : code;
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
