/* XtouchPR: phân giải tên Dừng được. getaddrinfo/gethostby* chặn tới hạn của hệ điều hành và không hủy được, nên khi có móc
   Dừng chúng chạy ở một luồng riêng; nơi gọi chờ theo lát <= MOC_LUASOCKET_SLICE_MS. Bấm Dừng: bỏ mặc luồng đó (nó tự giải
   phóng khi xong) và báo EAI_AGAIN / TRY_AGAIN. Không có móc Dừng, hoặc địa chỉ dạng số: gọi thẳng như upstream. */
#include "luasocket.h"
#include "socket.h"
#include "moc_luasocket.h"

#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <sys/poll.h>
#include <fcntl.h>

enum { OP_ADDRINFO, OP_NAMEINFO, OP_BYNAME, OP_BYADDR };
typedef struct {
    int refs, done, op, rc, herr, pipe[2], flags, has_hints;
    char *host, *serv;
    struct addrinfo hints, *res;
    struct sockaddr_storage sa;
    socklen_t salen, hostcap, servcap;
    char hbuf[NI_MAXHOST], sbuf[NI_MAXSERV];
    void *hostent;
} Job;
static pthread_mutex_t host_mu = PTHREAD_MUTEX_INITIALIZER;     /* gethostby*: kết quả tĩnh của libc */
static void *last_host;                                         /* hostent trả cho nơi gọi, sống tới lần gọi sau (chỉ luồng engine) */

static void job_drop(Job *j) {
    if (__atomic_sub_fetch(&j->refs, 1, __ATOMIC_ACQ_REL)) return;
    if (j->res) freeaddrinfo(j->res);
    free(j->hostent); free(j->host); free(j->serv);
    close(j->pipe[0]); close(j->pipe[1]);
    free(j);
}
/* Chép sâu hostent (AF_INET) vào MỘT khối malloc. */
static struct hostent *host_copy(const struct hostent *h) {
    size_t na = 0, nl = 0, bytes = strlen(h->h_name) + 1, i;
    struct hostent *c;
    char **ptrs, *p;
    while (h->h_aliases && h->h_aliases[na]) bytes += strlen(h->h_aliases[na++]) + 1;
    while (h->h_addr_list && h->h_addr_list[nl]) nl++;
    c = (struct hostent *) calloc(1, sizeof *c + (na + nl + 2) * sizeof(char *) + nl * (size_t) h->h_length + bytes);
    if (!c) return NULL;
    c->h_addrtype = h->h_addrtype; c->h_length = h->h_length;
    ptrs = (char **) (c + 1);
    c->h_aliases = ptrs; c->h_addr_list = ptrs + na + 1;
    p = (char *) (ptrs + na + nl + 2);
    for (i = 0; i < nl; i++) { memcpy(p, h->h_addr_list[i], (size_t) h->h_length); c->h_addr_list[i] = p; p += h->h_length; }
    c->h_name = p; p += strlen(strcpy(p, h->h_name)) + 1;
    for (i = 0; i < na; i++) { c->h_aliases[i] = p; p += strlen(strcpy(p, h->h_aliases[i])) + 1; }
    return c;
}
static void *job_run(void *arg) {
    Job *j = (Job *) arg;
    ssize_t w;
    if (j->op == OP_ADDRINFO) j->rc = getaddrinfo(j->host, j->serv, j->has_hints ? &j->hints : NULL, &j->res);
    else if (j->op == OP_NAMEINFO)
        j->rc = getnameinfo((struct sockaddr *) &j->sa, j->salen, j->hbuf, j->hostcap, j->sbuf, j->servcap, j->flags);
    else {
        struct hostent *h;
        pthread_mutex_lock(&host_mu);
        h = j->op == OP_BYNAME ? gethostbyname(j->host) : gethostbyaddr((char *) &j->sa, j->salen, AF_INET);
        j->herr = h_errno;
        if (h) j->hostent = host_copy(h);
        pthread_mutex_unlock(&host_mu);
    }
    __atomic_store_n(&j->done, 1, __ATOMIC_RELEASE);
    do w = write(j->pipe[1], "x", 1); while (w < 0 && errno == EINTR);
    job_drop(j);
    return NULL;
}
static Job *job_new(int op, const char *host, const char *serv) {
    Job *j = (Job *) calloc(1, sizeof *j);
    if (!j) return NULL;
    j->refs = 1; j->op = op;
    if (pipe(j->pipe)) { free(j); return NULL; }
    (void) fcntl(j->pipe[0], F_SETFD, FD_CLOEXEC); (void) fcntl(j->pipe[1], F_SETFD, FD_CLOEXEC);
    if ((host && !(j->host = strdup(host))) || (serv && !(j->serv = strdup(serv)))) { job_drop(j); return NULL; }
    return j;
}
/* 1 = có kết quả trong j; 0 = Dừng hoặc không tạo được luồng (*started = 0). */
static int job_wait(Job *j, int *started) {
    pthread_attr_t attr;
    pthread_t th;
    int ok, done = 0;
    j->refs = 2;
    ok = !pthread_attr_init(&attr);
    if (ok) {
        pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
        ok = !pthread_create(&th, &attr, job_run, j);
        pthread_attr_destroy(&attr);
    }
    *started = ok;
    if (!ok) { j->refs = 1; return 0; }
    moc_luasocket_wait_enter();
    while (!done && !moc_luasocket_stopping()) {
        struct pollfd pfd;
        pfd.fd = j->pipe[0]; pfd.events = POLLIN; pfd.revents = 0;
        done = poll(&pfd, 1, MOC_LUASOCKET_SLICE_MS) > 0;
        moc_luasocket_slice_done();
    }
    moc_luasocket_wait_leave();
    return done && __atomic_load_n(&j->done, __ATOMIC_ACQUIRE);
}
static int numeric(const char *host) {
    unsigned char b[16];
    return !host || inet_pton(AF_INET, host, b) == 1 || inet_pton(AF_INET6, host, b) == 1;
}
int moc_getaddrinfo(const char *host, const char *serv, const struct addrinfo *hints, struct addrinfo **res) {
    Job *j;
    int rc, started;
    *res = NULL;
    if (!moc_luasocket_should_stop || numeric(host) || !(j = job_new(OP_ADDRINFO, host, serv)))
        return getaddrinfo(host, serv, hints, res);
    if (hints) { j->hints = *hints; j->has_hints = 1; }
    if (job_wait(j, &started)) { rc = j->rc; *res = j->res; j->res = NULL; }
    else rc = started ? EAI_AGAIN : getaddrinfo(host, serv, hints, res);
    job_drop(j);
    return rc;
}
int moc_getnameinfo(const struct sockaddr *sa, socklen_t salen, char *host, socklen_t hostlen, char *serv, socklen_t servlen, int flags) {
    Job *j;
    int rc, started;
    if (!moc_luasocket_should_stop || (flags & NI_NUMERICHOST) || !hostlen || salen > sizeof j->sa || !(j = job_new(OP_NAMEINFO, NULL, NULL)))
        return getnameinfo(sa, salen, host, hostlen, serv, servlen, flags);
    memcpy(&j->sa, sa, salen);
    j->salen = salen; j->flags = flags;
    j->hostcap = hostlen < sizeof j->hbuf ? hostlen : sizeof j->hbuf;
    j->servcap = servlen < sizeof j->sbuf ? servlen : sizeof j->sbuf;
    if (job_wait(j, &started)) {
        rc = j->rc;
        if (!rc) { memcpy(host, j->hbuf, j->hostcap); if (serv && servlen) memcpy(serv, j->sbuf, j->servcap); }
    } else rc = started ? EAI_AGAIN : getnameinfo(sa, salen, host, hostlen, serv, servlen, flags);
    job_drop(j);
    return rc;
}
static struct hostent *host_result(Job *j) {
    struct hostent *h = NULL;
    int started;
    h_errno = TRY_AGAIN;
    if (job_wait(j, &started)) {
        h = (struct hostent *) j->hostent; j->hostent = NULL;
        h_errno = h ? 0 : j->herr ? j->herr : NO_RECOVERY;
        free(last_host); last_host = h;
    }
    job_drop(j);
    return h;
}
struct hostent *moc_gethostbyname(const char *name) {
    Job *j;
    if (!moc_luasocket_should_stop || numeric(name) || !(j = job_new(OP_BYNAME, name, NULL))) return gethostbyname(name);
    return host_result(j);
}
struct hostent *moc_gethostbyaddr(const char *addr, socklen_t len) {
    Job *j;
    if (!moc_luasocket_should_stop || len > sizeof j->sa || !(j = job_new(OP_BYADDR, NULL, NULL))) return gethostbyaddr(addr, len, AF_INET);
    memcpy(&j->sa, addr, len);
    j->salen = len;
    return host_result(j);
}
void moc_resolve_reset(void) { free(last_host); last_host = NULL; }
