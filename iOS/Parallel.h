// The rows of a picture shared out over the cores. Plain C, static functions only. A part may touch nothing but its own rows: no Lua, no host, no request to stop (ask between two calls).
// Every part computes the same numbers as one thread would, so how many there are never shows in a result.
#ifndef MOC_PARALLEL_H
#define MOC_PARALLEL_H
#include <pthread.h>
#include <stddef.h>
typedef void (*MocPart)(void *what, size_t part);
/* MOC_EACH(i, n, statements): for i = 0 ... n - 1, sixteen at a time first. The app is compiled for size (-Os), and for size clang makes vector code only of loops whose length it knows and whose
   arrays cannot overlap. The second it believes of `restrict` on the arguments of a function, not on a local pointer: such a loop needs a function of its own. */
#define MOC_EACH(i,n,...) do{ size_t i##0=0; const size_t i##n=(size_t)(n); for(;i##0+16<=i##n;i##0+=16) for(size_t i##1=0;i##1<16;i##1++){ const size_t i=i##0+i##1; __VA_ARGS__ } for(size_t i=i##0;i<i##n;i++){ __VA_ARGS__ } }while(0)
static int moc_parallel_off;                                                 /* a child of fork: the threads of its parent are gone, and libdispatch ends a process that asks for them */
static void moc_parallel_child(void){ moc_parallel_off=1; }
__attribute__((constructor)) static void moc_parallel_start(void){ pthread_atfork(NULL,NULL,moc_parallel_child); }
#ifdef __APPLE__
#include <dispatch/dispatch.h>
/* f(what, 0) ... f(what, n - 1), in any order; back when all are done */
__attribute__((unused)) static void moc_parallel(size_t n, void *what, MocPart f){
    if(n<2 || moc_parallel_off){ for(size_t i=0;i<n;i++) f(what,i); return; }
    dispatch_apply_f(n,DISPATCH_APPLY_AUTO,what,f);
}
#else
typedef struct { size_t n, next; void *what; MocPart f; } MocParts;
static void *moc_parallel_run(void *a){ MocParts *p=(MocParts*)a; for(size_t i;(i=__atomic_fetch_add(&p->next,1,__ATOMIC_RELAXED))<p->n;) p->f(p->what,i); return NULL; }
__attribute__((unused)) static void moc_parallel(size_t n, void *what, MocPart f){
    enum { MORE=5 }; MocParts p={n,0,what,f}; pthread_t t[MORE]; int k=0; if(n>1 && !moc_parallel_off) while(k<MORE && (size_t)k+1<n && !pthread_create(t+k,NULL,moc_parallel_run,&p)) k++;
    moc_parallel_run(&p); while(k) pthread_join(t[--k],NULL);
}
#endif
#endif
