/* Foreign code for tests/ffi.sh: calls Lua from the same thread, from other threads, and after the script is over. */
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#define EXPORT __attribute__((visibility("default")))
typedef int (*cb_t)(int);
typedef struct { cb_t f; int n, us; long sum; } Job;
static void *work(void *p) { Job *j = p; for (int i = 1; i <= j->n; i++) { j->sum += j->f(i); if (j->us) usleep(j->us); } return NULL; }
EXPORT long same_thread(cb_t f, int n) { Job j = {f, n, 0, 0}; work(&j); return j.sum; }
EXPORT long other_thread(cb_t f, int n) { Job j = {f, n, 0, 0}; pthread_t t; pthread_create(&t, NULL, work, &j); pthread_join(t, NULL); return j.sum; }
static pthread_t started[64]; static Job jobs[64]; static int count;
EXPORT void start_thread(cb_t f, int n, int us) { jobs[count] = (Job){f, n, us, 0}; pthread_create(&started[count], NULL, work, &jobs[count]); count++; }
EXPORT long join_threads(void) { long s = 0; while (count > 0) { count--; pthread_join(started[count], NULL); s += jobs[count].sum; } return s; }
EXPORT int nap(int us) { return usleep(us); }
EXPORT unsigned long thread_id(void) { return (unsigned long)pthread_self(); }
typedef struct { double x, y, w, h; } Rect;
EXPORT Rect make_rect(double x, double y, double w, double h) { return (Rect){x, y, w, h}; }
EXPORT double rect_area(Rect r) { return r.w * r.h; }
EXPORT double with_rect(double (*f)(Rect), double w) { return f((Rect){1, 2, w, 4}); }
static cb_t kept;
EXPORT void keep(cb_t f) { kept = f; }
EXPORT int call_kept(int v) { return kept ? kept(v) : -1; }
EXPORT int add_small(signed char a, unsigned char b, short c) { return a + b + c; }
EXPORT unsigned char neg_byte(int v) { return (unsigned char)v; }
EXPORT int sum_var(int n, ...);
#include <stdarg.h>
int sum_var(int n, ...) { va_list a; va_start(a, n); int s = 0; for (int i = 0; i < n; i++) s += va_arg(a, int); va_end(a); return s; }
