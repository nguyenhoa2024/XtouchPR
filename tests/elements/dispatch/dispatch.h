/* A main queue of one thread and semaphores, for tests/elements.c. */
#ifndef STUB_DISPATCH
#define STUB_DISPATCH
#include <stdint.h>
typedef struct Sem *dispatch_semaphore_t; typedef void *dispatch_queue_t; typedef uint64_t dispatch_time_t;
#define DISPATCH_TIME_NOW 0ull
#define NSEC_PER_MSEC 1000000ull
dispatch_queue_t dispatch_get_main_queue(void); void dispatch_async_f(dispatch_queue_t q, void *c, void (*f)(void *)); dispatch_semaphore_t dispatch_semaphore_create(long n); long dispatch_semaphore_wait(dispatch_semaphore_t s, dispatch_time_t t);
long dispatch_semaphore_signal(dispatch_semaphore_t s); dispatch_time_t dispatch_time(dispatch_time_t from, int64_t ns); void dispatch_release(void *o); int pthread_main_np(void);
#endif
