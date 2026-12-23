/* Broken and random messages against the loop of the root helper (iOS/RootHelper.c built with MOC_ROOT_TEST_PERFORM: requests are only looked at, nothing is done).
   cc -fsanitize=address,undefined -DMOC_ROOT_TEST_PERFORM -I Lua -I iOS tests/roothelper_fuzz.c iOS/RootHelper.c Lua/mocroot.c Lua/moctree.c -lpthread */
#include "mocroot.h"
#include <errno.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
int moc_root_test_serve(int line); void moc_root_test_perform(uint32_t op, const char *p, size_t np, const char *q, size_t nq);
/* Lua/mocroot.c needs them; no path is mapped here. */
const char *moc_path_map(const char *p, char *buf){ (void)buf; return p; }
void moc_path_folder(const char *f){ (void)f; } int moc_path_here(char *b, size_t n){ (void)b; (void)n; return 0; }
static unsigned long done, sum; static uint64_t seed = 88172645463325252ull;
static uint32_t rnd(void){ seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
void moc_root_test_perform(uint32_t op, const char *p, size_t np, const char *q, size_t nq){      /* reads every byte it was promised */
    if((np != 0) != (p != NULL) || (nq != 0) != (q != NULL) || (np && strlen(p) >= np) || (nq && strlen(q) >= nq)) abort();
    for(size_t i = 0; i < np; i++) sum += (unsigned char)p[i];
    for(size_t i = 0; i < nq; i++) sum += (unsigned char)q[i];
    sum += op; done++;
}
typedef struct { uint32_t magic, size, op, serial, np, nq; int64_t a, b, c, d; } Ask;
static int line[2]; static char *data; static size_t size;
static void *feed(void *unused){                                                   /* in pieces of any size */
    (void)unused; size_t at = 0;
    while(at < size){ size_t n = 1 + rnd() % 5000; if(n > size - at) n = size - at; ssize_t k = send(line[0], data + at, n, MSG_NOSIGNAL); if(k <= 0) break; at += (size_t)k; }
    shutdown(line[0], SHUT_WR); return NULL;
}
static void *drain(void *unused){ (void)unused; char b[8192]; while(read(line[0], b, sizeof b) > 0){} return NULL; }
static void add(const void *p, size_t n){ data = realloc(data, size + n + 1); memcpy(data + size, p, n); size += n; }
int main(int argc, char **argv){
    int rounds = argc > 1 ? atoi(argv[1]) : 4000;
    for(int r = 0; r < rounds; r++){
        size = 0; int n = 1 + (int)(rnd() % 6);
        for(int i = 0; i < n; i++){
            size_t np = rnd() % 4 ? rnd() % 60 : rnd() % 5000, nq = rnd() % 3 ? 0 : rnd() % 9 ? rnd() % 200 : rnd() % 300000; char *body = malloc(np + nq + 1);
            for(size_t k = 0; k < np + nq; k++) body[k] = (char)(1 + rnd() % 255);
            if(np) body[np-1] = 0;
            if(nq) body[np+nq-1] = 0;
            if(nq > 20 && rnd() % 2) memcpy(body + np, "{\"op\" : \"x", 10);
            Ask a = {0x4d525431, (uint32_t)(np + nq), rnd() % 3 ? rnd() % 40 : nq > 5000 ? MR_CALL : rnd() % 1100, rnd(), (uint32_t)np, (uint32_t)nq, rnd(), rnd(), (int64_t)((uint64_t)rnd() << 32), -1};
            if(nq > 5000) a.op = MR_CALL;
            switch(rnd() % 12){ case 0: a.size = rnd(); break; case 1: a.np = rnd(); break; case 2: a.magic ^= 1u << rnd() % 32; break; case 3: a.nq += 1 + rnd() % 9; break; case 4: a.np = a.size + 1; a.nq = 0xffffffff; break; case 5: if(np) body[np-1] = 'x'; break; case 6: ((char *)&a)[rnd() % sizeof a] = (char)rnd(); break; default: break; }
            add(&a, sizeof a); add(body, np + nq); free(body);
        }
        if(rnd() % 5 == 0) size = rnd() % (size + 1);                              /* the line breaks in the middle */
        if(socketpair(AF_UNIX, SOCK_STREAM, 0, line)) return 2;
        pthread_t f, d; pthread_create(&f, NULL, feed, NULL); pthread_create(&d, NULL, drain, NULL);
        int rc = moc_root_test_serve(line[1]); if(rc) printf("rc %d\n", rc);
        close(line[1]); pthread_join(f, NULL); pthread_join(d, NULL); close(line[0]);
    }
    printf("%lu requests got through (%lu)\nROOT FUZZ OK\n", done, sum); free(data); return 0;
}
