/* Count coefficient writes during concurrent first use. */
#include <math.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
static atomic_int calls, ready;
static long counted_round(float x){
    atomic_fetch_add(&calls, 1);
    return lrintf(x);
}
#define lrintf counted_round
#include "../../Lua/compat/image_cv.c"
static void *start(void *unused){
    (void)unused;
    atomic_fetch_add(&ready, 1);
    while(atomic_load(&ready) < 4) {}
    weights_ready();
    return NULL;
}
int main(void){
    pthread_t threads[4];
    for(int i=0;i<4;i++) if(pthread_create(&threads[i], NULL, start, NULL)) return 2;
    for(int i=0;i<4;i++) pthread_join(threads[i], NULL);
    printf("%d coefficient writes\n", atomic_load(&calls));
    return calls != 1024*(4+16+64);
}
