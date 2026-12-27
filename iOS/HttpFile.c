/* http.download: one file over HTTP or HTTPS on sockets of its own, the way the original's library (curl) fetches it, because the loading system of iOS cannot be told to: the certificate is not
   checked (servers with an address or a certificate of their own), a compressed file stays compressed, only connecting has a time limit, what has arrived stays in the file when the connection
   breaks, and `resume` goes on from there. A server that has only TLS 1.0 or 1.1 says so to mbedTLS and is
   then asked again with OpenSSL (Lua/oldtls.h). More than the original: redirections are followed, and an answer without a length is taken. Runs on the thread of a network job (MocFtp). */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "FtpBackend.h"
#include "HttpFile.h"
#include <arpa/inet.h>
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include "mbedtls/ctr_drbg.h"
#include "mbedtls/entropy.h"
#include "mbedtls/ssl.h"
#include "psa/crypto.h"
#include "oldtls.h"
#include "mocpath.h"                                                                   /* after every system header */

#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0
#endif
enum { HEAD_ROOM = 256 * 1024, REDIRECTS = 20, IN_ROOM = 65536 };
/* Results below 0; WAIT_* never leave `settle`. */
enum { E_STOP = -1, E_HOST = -2, E_CONNECT = -3, E_TLS = -4, E_SEND = -5, E_RECV = -6, E_EMPTY = -7, E_PARTIAL = -8, E_MEMORY = -9, E_URL = -10, E_HEAD = -11 };

typedef struct {
    MocFtp *t; int fd, tls, ready; double limit;                                       /* limit: end of the time for connecting, 0 = none */
    mbedtls_ssl_context ssl; mbedtls_ssl_config conf; mbedtls_entropy_context entropy; mbedtls_ctr_drbg_context rng;
    moc_otls *old; moc_otls_first first;                                               /* old: TLS by OpenSSL instead */
    unsigned char in[IN_ROOM]; size_t at, end;
} Link;
typedef struct { int tls, port; char *host, *path, *auth; } Url;                       /* path with query; auth = "user:password", decoded */
typedef struct { int code; int64_t length, from, total; int chunked, ranged; char *location; } Answer;

static double seconds(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static int stopped(const Link *l) { return l->t->cancel && l->t->cancel(l->t->ctx); }
/* 0 = ready, E_STOP, or E_CONNECT when the time for connecting is over. */
static int await(Link *l, short events) {
    for (;;) {
        if (stopped(l)) return E_STOP;
        int ms = 50; if (l->limit) { double left = (l->limit - seconds()) * 1000; if (left <= 0) return E_CONNECT; if (left < ms) ms = (int)left + 1; }
        struct pollfd p = {l->fd, events, 0}; int r = poll(&p, 1, ms); if (r > 0) return 0; if (r < 0 && errno != EINTR) return E_RECV;
    }
}
static int bio_send(void *p, const unsigned char *b, size_t n) {
    ssize_t r = send(((Link *)p)->fd, b, n, MSG_NOSIGNAL); return r >= 0 ? (int)r : errno == EAGAIN || errno == EINTR ? MBEDTLS_ERR_SSL_WANT_WRITE : -0x004E;
}
static int bio_recv(void *p, unsigned char *b, size_t n) {
    ssize_t r = recv(((Link *)p)->fd, b, n, 0); if (r > 0) moc_otls_note(&((Link *)p)->first, b, (size_t)r);
    return r > 0 ? (int)r : !r ? MBEDTLS_ERR_SSL_CONN_EOF : errno == EAGAIN || errno == EINTR ? MBEDTLS_ERR_SSL_WANT_READ : -0x004C;
}
static long old_send(void *p, const void *b, size_t n) { int r = bio_send(p, b, n); return r > 0 ? r : r == MBEDTLS_ERR_SSL_WANT_WRITE ? MOC_OTLS_WRITE : MOC_OTLS_BAD; }
static long old_recv(void *p, void *b, size_t n) { int r = bio_recv(p, b, n); return r > 0 ? r : r == MBEDTLS_ERR_SSL_CONN_EOF ? 0 : r == MBEDTLS_ERR_SSL_WANT_READ ? MOC_OTLS_READ : MOC_OTLS_BAD; }
static int old_verify(void *p, const unsigned char *const *der, const size_t *len, int n, int use) { (void)p; (void)der; (void)len; (void)n; (void)use; return 1; }      /* as MBEDTLS_SSL_VERIFY_NONE below */
static void unlink_(Link *l) {
    if (l->old) { if (l->ready) moc_otls_bye(l->old); moc_otls_free(l->old); l->old = NULL; l->ready = 0; }
    if (l->ready) mbedtls_ssl_close_notify(&l->ssl);
    if (l->fd >= 0) close(l->fd);
    if (l->tls) { mbedtls_ssl_free(&l->ssl); mbedtls_ssl_config_free(&l->conf); mbedtls_ctr_drbg_free(&l->rng); mbedtls_entropy_free(&l->entropy); }
    l->fd = -1; l->tls = l->ready = 0; l->at = l->end = 0;
}
static int secure(Link *l, const char *host, int old) {
    unsigned char ip[16]; int e;
    if (old) {
        char why[256]; moc_otls_conf f = {.versions = MOC_TLS_OLD | MOC_TLS12 | MOC_TLS13, .name = inet_pton(AF_INET, host, ip) == 1 || inet_pton(AF_INET6, host, ip) == 1 ? NULL : host, .io = l, .send = old_send, .recv = old_recv, .verify = old_verify};
        if (!(l->old = moc_otls_new(&f, why, sizeof why))) return E_TLS;
        while ((e = moc_otls_handshake(l->old)) != 1) { if (e != MOC_OTLS_READ && e != MOC_OTLS_WRITE) return E_TLS; if ((e = await(l, e == MOC_OTLS_READ ? POLLIN : POLLOUT))) return e; }
        l->ready = 1; return 0;
    }
    l->tls = 1; l->first.n = 0;
    mbedtls_ssl_init(&l->ssl); mbedtls_ssl_config_init(&l->conf); mbedtls_entropy_init(&l->entropy); mbedtls_ctr_drbg_init(&l->rng);
    if (psa_crypto_init() != PSA_SUCCESS || mbedtls_ctr_drbg_seed(&l->rng, mbedtls_entropy_func, &l->entropy, NULL, 0)) return E_TLS;
    if (mbedtls_ssl_config_defaults(&l->conf, MBEDTLS_SSL_IS_CLIENT, MBEDTLS_SSL_TRANSPORT_STREAM, MBEDTLS_SSL_PRESET_DEFAULT)) return E_TLS;
    mbedtls_ssl_conf_authmode(&l->conf, MBEDTLS_SSL_VERIFY_NONE); mbedtls_ssl_conf_rng(&l->conf, mbedtls_ctr_drbg_random, &l->rng);
    if (mbedtls_ssl_setup(&l->ssl, &l->conf) || mbedtls_ssl_set_hostname(&l->ssl, inet_pton(AF_INET, host, ip) == 1 || inet_pton(AF_INET6, host, ip) == 1 ? NULL : host)) return E_TLS;
    mbedtls_ssl_set_bio(&l->ssl, l, bio_send, bio_recv, NULL);
    while ((e = mbedtls_ssl_handshake(&l->ssl))) {
        if (e != MBEDTLS_ERR_SSL_WANT_READ && e != MBEDTLS_ERR_SSL_WANT_WRITE) return E_TLS;
        if ((e = await(l, e == MBEDTLS_ERR_SSL_WANT_READ ? POLLIN : POLLOUT))) return e;
    }
    l->ready = 1; return 0;
}
static int open_as(Link *l, const Url *u, double limit, int old) {
    char port[16]; struct addrinfo want = {0}, *all = NULL; int e = E_CONNECT, one = 1; snprintf(port, sizeof port, "%d", u->port); want.ai_socktype = SOCK_STREAM;
    l->fd = -1; l->tls = l->ready = 0; l->at = l->end = 0; l->limit = limit; l->old = NULL;
    if (getaddrinfo(u->host, port, &want, &all) || !all) return stopped(l) ? E_STOP : E_HOST;
    for (struct addrinfo *a = all; a && e == E_CONNECT; a = a->ai_next) {
        if ((l->fd = socket(a->ai_family, a->ai_socktype, a->ai_protocol)) < 0) continue;
        fcntl(l->fd, F_SETFL, O_NONBLOCK); fcntl(l->fd, F_SETFD, FD_CLOEXEC); setsockopt(l->fd, SOL_SOCKET, SO_KEEPALIVE, &one, sizeof one); setsockopt(l->fd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one);
#ifdef SO_NOSIGPIPE
        setsockopt(l->fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one);
#endif
        int r = connect(l->fd, a->ai_addr, a->ai_addrlen);
        if (r && errno == EINPROGRESS && !(e = await(l, POLLOUT))) { int why = 0; socklen_t n = sizeof why; r = getsockopt(l->fd, SOL_SOCKET, SO_ERROR, &why, &n) || why ? -1 : 0; }
        if (!r) { e = 0; break; }
        close(l->fd); l->fd = -1; if (e != E_STOP) e = E_CONNECT;
        if (l->limit <= seconds()) break;
    }
    freeaddrinfo(all); if (!e && u->tls) e = secure(l, u->host, old);
    l->limit = 0; if (e) unlink_(l);
    return e;
}
static int open_link(Link *l, const Url *u, int ms) {
    double limit = seconds() + ms / 1000.0; int e = open_as(l, u, limit, 0); return e == E_TLS && MOC_OTLS && moc_otls_refused(&l->first, MOC_TLS_OLD | MOC_TLS12 | MOC_TLS13) ? open_as(l, u, limit, 1) : e;
}
static int put(Link *l, const char *s, size_t n) {
    for (size_t i = 0; i < n;) {
        int e = 0, r;
        if (l->old) { r = moc_otls_write(l->old, s + i, n - i); if (r < 0) { if (r != MOC_OTLS_READ && r != MOC_OTLS_WRITE) return E_SEND; e = await(l, r == MOC_OTLS_READ ? POLLIN : POLLOUT); } }
        else if (l->tls) { r = mbedtls_ssl_write(&l->ssl, (const unsigned char *)s + i, n - i); if (r < 0) { if (r != MBEDTLS_ERR_SSL_WANT_READ && r != MBEDTLS_ERR_SSL_WANT_WRITE) return E_SEND; e = await(l, r == MBEDTLS_ERR_SSL_WANT_READ ? POLLIN : POLLOUT); } }
        else { r = (int)send(l->fd, s + i, n - i, MSG_NOSIGNAL); if (r < 0) { if (errno != EAGAIN && errno != EINTR) return E_SEND; e = await(l, POLLOUT); } }
        if (e) return e;
        if (r > 0) i += (size_t)r;
    }
    return 0;
}
/* More bytes into l->in. 1 = there are some, 0 = the other side has finished, below 0 an error. */
static int fill(Link *l) {
    if (l->at < l->end) return 1;
    for (l->at = l->end = 0;;) {
        int r, e;
        if (l->old) {
            r = moc_otls_read(l->old, l->in, sizeof l->in); if (r == MOC_OTLS_END || r == MOC_OTLS_CUT) return 0;
            if (r < 0) { if (r != MOC_OTLS_READ && r != MOC_OTLS_WRITE) return E_RECV; if ((e = await(l, r == MOC_OTLS_READ ? POLLIN : POLLOUT))) return e; continue; }
        } else if (l->tls) {
            r = mbedtls_ssl_read(&l->ssl, l->in, sizeof l->in); if (r == MBEDTLS_ERR_SSL_RECEIVED_NEW_SESSION_TICKET) continue;
            if (!r || r == MBEDTLS_ERR_SSL_PEER_CLOSE_NOTIFY || r == MBEDTLS_ERR_SSL_CONN_EOF) return 0;
            if (r < 0) { if (r != MBEDTLS_ERR_SSL_WANT_READ && r != MBEDTLS_ERR_SSL_WANT_WRITE) return E_RECV; if ((e = await(l, r == MBEDTLS_ERR_SSL_WANT_READ ? POLLIN : POLLOUT))) return e; continue; }
        } else {
            r = (int)recv(l->fd, l->in, sizeof l->in, 0); if (!r) return 0;
            if (r < 0) { if (errno == EINTR) continue; if (errno != EAGAIN) return E_RECV; if ((e = await(l, POLLIN))) return e; continue; }
        }
        l->end = (size_t)r; return 1;
    }
}
/* One line without its end into b. 1, 0 = the connection ended before anything came, or an error. */
static int line(Link *l, char *b, size_t cap, size_t *room) {
    for (size_t n = 0;; ) {
        int r = fill(l); if (r <= 0) return r < 0 ? r : n ? E_HEAD : 0;
        char c = (char)l->in[l->at++]; if (!*room) return E_HEAD;
        (*room)--; if (c == '\n') { if (n && b[n < cap ? n - 1 : cap - 1] == '\r' && n < cap) n--; b[n < cap ? n : cap - 1] = 0; return 1; }
        if (n < cap - 1) b[n] = c;
        n++;
    }
}
static int whole(const char *s, int64_t *v) { char *end; while (*s == ' ' || *s == '\t') s++; if (!isdigit((unsigned char)*s)) return 0; errno = 0; long long x = strtoll(s, &end, 10); *v = x; return !errno; }
static int answer(Link *l, Answer *a, char *b, size_t cap) {
    for (;;) {
        size_t room = HEAD_ROOM; int r = line(l, b, cap, &room), any = 0; if (r <= 0) return r ? r : E_EMPTY;
        free(a->location); memset(a, 0, sizeof *a); a->length = a->total = -1;
        if (sscanf(b, "HTTP/%*d.%*d %d", &a->code) != 1 && sscanf(b, "HTTP/%*d %d", &a->code) != 1) return E_HEAD;
        while ((r = line(l, b, cap, &room)) > 0 && *b) {
            char *v = strchr(b, ':'); any = 1; if (!v) continue;
            *v++ = 0; while (*v == ' ' || *v == '\t') v++;
            if (!strcasecmp(b, "content-length")) { if (!whole(v, &a->length)) return E_HEAD; }
            else if (!strcasecmp(b, "transfer-encoding")) a->chunked = strcasestr(v, "chunked") != NULL;
            else if (!strcasecmp(b, "location")) { free(a->location); if (!(a->location = strdup(v))) return E_MEMORY; }
            else if (!strcasecmp(b, "content-range")) { char *n = strcasestr(v, "bytes"), *of = strchr(v, '/'); a->ranged = n && whole(n + 5, &a->from); if (of) { int64_t x; if (whole(of + 1, &x)) a->total = x; } }
        }
        if (r < 0) return r;
        if (!r) return any ? E_HEAD : E_EMPTY;
        if (a->code >= 200) return 0;                                                  /* 100 Continue, 103 Early Hints: another one follows */
    }
}

/* ---------- addresses ---------- */
static char *piece(const char *s, size_t n, int decode) {
    char *o = malloc(n + 1); size_t k = 0; if (!o) return NULL;
    for (size_t i = 0; i < n; i++) { unsigned v; if (decode && s[i] == '%' && i + 2 < n + 0u + 1 && isxdigit((unsigned char)s[i + 1]) && i + 2 < n && isxdigit((unsigned char)s[i + 2]) && sscanf(s + i + 1, "%2x", &v) == 1) { o[k++] = (char)v; i += 2; } else o[k++] = s[i]; }
    o[k] = 0; return o;
}
static void url_free(Url *u) { free(u->host); free(u->path); free(u->auth); memset(u, 0, sizeof *u); }
static int url_read(Url *u, const char *s) {                                            /* without a scheme: http, as curl */
    memset(u, 0, sizeof *u); const char *at = strstr(s, "://");
    if (at) { size_t n = (size_t)(at - s); if (n == 5 && !strncasecmp(s, "https", 5)) u->tls = 1; else if (n != 4 || strncasecmp(s, "http", 4)) return E_URL; s = at + 3; }
    size_t n = strcspn(s, "/?#"); const char *rest = s + n, *user = NULL; for (size_t i = 0; i < n; i++) if (s[i] == '@') user = s + i;
    if (user) { if (!(u->auth = piece(s, (size_t)(user - s), 1))) return E_MEMORY; n -= (size_t)(user + 1 - s); s = user + 1; }
    const char *h = s, *colon = NULL; size_t hn = n;
    if (*s == '[') { const char *e = memchr(s, ']', n); if (!e) return E_URL; h = s + 1; hn = (size_t)(e - h); if (e + 1 < s + n) { if (e[1] != ':') return E_URL; colon = e + 1; } }
    else if ((colon = memchr(s, ':', n))) hn = (size_t)(colon - s);
    if (!hn) return E_URL;
    u->port = u->tls ? 443 : 80;
    if (colon && colon + 1 < s + n) { long p = 0; for (const char *d = colon + 1; d < s + n; d++) { if (!isdigit((unsigned char)*d) || (p = p * 10 + *d - '0') > 65535) return E_URL; } if (!p) return E_URL; u->port = (int)p; }
    size_t pn = strcspn(rest, "#"); u->host = piece(h, hn, 0); u->path = malloc(pn + 2); if (!u->host || !u->path) return E_MEMORY;
    size_t k = 0; if (!pn || *rest != '/') u->path[k++] = '/';
    memcpy(u->path + k, rest, pn); u->path[k + pn] = 0; return 0;
}
/* Where a redirection leads: a complete address, "//host/…", "/path" or something beside the present path. */
static char *join(const Url *u, const char *to) {
    size_t cap = strlen(u->host) + strlen(u->path) + strlen(to) + 64; char *o = malloc(cap), port[16] = ""; if (!o) return NULL;
    const char *colon = strstr(to, "://"); if (colon && strcspn(to, "/?#") > (size_t)(colon - to)) { strcpy(o, to); return o; }
    const char *scheme = u->tls ? "https" : "http", *l = strchr(u->host, ':') ? "[" : "", *r = *l ? "]" : ""; if (u->port != (u->tls ? 443 : 80)) snprintf(port, sizeof port, ":%d", u->port);
    if (to[0] == '/' && to[1] == '/') { snprintf(o, cap, "%s:%s", scheme, to); return o; }
    size_t keep = strcspn(u->path, "?"); if (*to == '/') keep = 0; else if (*to != '?') while (keep && u->path[keep - 1] != '/') keep--;
    snprintf(o, cap, "%s://%s%s%s%s%.*s%s", scheme, l, u->host, r, port, (int)keep, u->path, to); return o;
}
static void base64(const char *s, char *o) {
    static const char T[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; size_t n = strlen(s);
    for (size_t i = 0; i < n; i += 3) { unsigned v = (unsigned)(unsigned char)s[i] << 16 | (i + 1 < n ? (unsigned)(unsigned char)s[i + 1] << 8 : 0) | (i + 2 < n ? (unsigned char)s[i + 2] : 0); *o++ = T[v >> 18]; *o++ = T[v >> 12 & 63]; *o++ = i + 1 < n ? T[v >> 6 & 63] : '='; *o++ = i + 2 < n ? T[v & 63] : '='; }
    *o = 0;
}
/* Connects, asks, reads the head of the answer; follows redirections. *u becomes the address that answered. */
static int ask(Link *l, Url *u, const char *method, const char *headers, int64_t from, int ms, Answer *a, char *b, size_t cap) {
    char first[256]; snprintf(first, sizeof first, "%s", u->host); int port = u->port;
    for (int hop = 0;; hop++) {
        int e = open_link(l, u, ms); if (e) return e;
        size_t room = strlen(u->path) + strlen(u->host) + strlen(headers) + (u->auth ? strlen(u->auth) * 2 : 0) + 256; char *q = malloc(room), range[48] = "", at[16] = ""; if (!q) { unlink_(l); return E_MEMORY; }
        if (from > 0) snprintf(range, sizeof range, "Range: bytes=%lld-\r\n", (long long)from);
        if (u->port != (u->tls ? 443 : 80)) snprintf(at, sizeof at, ":%d", u->port);
        const char *lb = strchr(u->host, ':') ? "[" : "", *rb = *lb ? "]" : "";
        int n = snprintf(q, room, "%s %s HTTP/1.1\r\nHost: %s%s%s%s\r\nAccept: */*\r\n%s", method, u->path, lb, u->host, rb, at, range);
        if (u->auth) { n += snprintf(q + n, room - (size_t)n, "Authorization: Basic "); base64(u->auth, q + n); strcat(q + n, "\r\n"); n += (int)strlen(q + n); }
        int same = !strcasecmp(first, u->host) && port == u->port;                     /* the caller's headers (cookies, keys) only go where they were meant to go */
        n += snprintf(q + n, room - (size_t)n, "%s\r\n", same ? headers : "");
        e = put(l, q, (size_t)n); free(q); if (!e || e == E_SEND) { int r = answer(l, a, b, cap); if (!e || !r) e = r; }
        if (e) { unlink_(l); return e; }
        if (!a->location || (a->code != 301 && a->code != 302 && a->code != 303 && a->code != 307 && a->code != 308) || hop >= REDIRECTS) return 0;
        char *to = join(u, a->location); Url next; int bad = to ? url_read(&next, to) : E_MEMORY; free(to); if (bad) { if (to) url_free(&next); return bad == E_MEMORY ? bad : 0; }
        if (!next.auth && u->auth && same && !strcasecmp(next.host, u->host) && next.port == u->port) { next.auth = u->auth; u->auth = NULL; }
        unlink_(l); url_free(u); *u = next;
    }
}

static int fail(char *err, size_t cap, const char *text) { snprintf(err, cap, "%s", text); return 1; }
int moc_http_file(MocFtp *t, const char *address, const char *headers, const char *path, int ms, char *err, size_t cap) {
    Link *l = calloc(1, sizeof *l); Url u; Answer a = {0}; char *b = malloc(8192), why[256]; unsigned char *out = NULL; FILE *f = NULL; int rc = 1, e, held = 0; struct stat st; int64_t left = -1, piece_left = 0;
    size_t chunk = t->chunk ? t->chunk : IN_ROOM, have = 0; if (!headers) headers = ""; if (ms <= 0) ms = 10000;
    t->total = -1; t->start = t->count = 0; t->speed = 0; memset(&u, 0, sizeof u); if (!l || !b) { fail(err, cap, "Out of memory"); goto done; }
    l->fd = -1; l->t = t; char pm[MOC_PATH_MAX]; const char *real = moc_path_map(path, pm);
    if ((e = url_read(&u, address))) goto lost;
    if (t->resume && !stat(real, &st) && S_ISREG(st.st_mode)) t->start = st.st_size;
    if (t->start > 0) {                                                                 /* how large is it there? A longer file here is something else: from the beginning */
        e = ask(l, &u, "HEAD", headers, 0, ms, &a, b, 8192); unlink_(l); if (e == E_STOP || e == E_HOST || e == E_CONNECT || e == E_TLS || e == E_URL || e == E_MEMORY) goto lost;
        if (!e && a.length >= 0) { if (t->start > a.length) t->start = 0; else t->total = a.length; }
    }
    if ((e = ask(l, &u, "GET", headers, t->start, ms, &a, b, 8192))) goto lost;
    if (t->start > 0) {
        if (a.code == 416 && t->total == t->start) { rc = 0; goto done; }              /* nothing left to fetch */
        if (a.code != 206 || (a.ranged && a.from != t->start)) { if (t->total == t->start && a.code != 200) { rc = 0; goto done; } fail(err, cap, "Requested range was not delivered by the server"); goto done; }
    }
    if (!stat(real, &st) && S_ISDIR(st.st_mode)) { snprintf(err, cap, "Path `%s` is a directory.", path); goto done; }
    if (!(f = fopen(real, t->start > 0 ? "ab" : "wb"))) { snprintf(err, cap, "%s: %s", path, strerror(errno)); goto done; }
    held = 1; left = a.chunked ? -1 : a.code == 204 || a.code == 304 ? 0 : a.length; t->total = left >= 0 ? t->start + left : a.total >= 0 && t->start > 0 ? a.total : -1;
    if (chunk > 64u << 20 || !(out = malloc(chunk))) { fail(err, cap, "Out of memory"); goto done; }
    double began = seconds(); size_t endless = SIZE_MAX;
    for (int over = 0; !over;) {
        if (a.chunked && !piece_left) {                                                 /* the next piece; its size in hexadecimal */
            if (t->count + (int64_t)have > 0 && (line(l, b, 8192, &endless) <= 0 || *b)) { e = E_PARTIAL; break; }
            if ((e = line(l, b, 8192, &endless)) <= 0) { if (!e) e = E_PARTIAL; break; }
            char *end; errno = 0; piece_left = strtoll(b, &end, 16); if (end == b || errno || piece_left < 0) { e = E_PARTIAL; break; }
            if (!piece_left) over = 1;
            e = 0;
        } else if (!left) over = 1;
        if (!over) {
            if ((e = fill(l)) <= 0) { if (e != E_STOP) e = left < 0 && !a.chunked && !e ? 0 : E_PARTIAL; if (e) break; over = 1; }
            else {
                size_t n = l->end - l->at, k = chunk - have; if (n > k) n = k;
                if (left >= 0 && (int64_t)n > left) n = (size_t)left;
                if (a.chunked && (int64_t)n > piece_left) n = (size_t)piece_left;
                memcpy(out + have, l->in + l->at, n); l->at += n; have += n; if (left >= 0) left -= (int64_t)n; if (a.chunked) piece_left -= (int64_t)n; e = 0;
            }
        }
        if (have && (have == chunk || over || !left || (!t->chunk && l->at == l->end))) {                       /* a size given by the script: one report for every so many bytes */
            if (fwrite(out, 1, have, f) != have) { fail(err, cap, "Failed writing received data to disk/application"); goto done; }
            t->count += (int64_t)have; have = 0; double dt = seconds() - began; t->speed = dt > 0 ? (double)t->count / dt : 0;
            if (t->progress && t->progress(t->ctx, t->total < 0 ? 0 : t->total, t->start, t->count, t->speed)) { rc = stopped(l); goto done; }          /* the callback has had enough: what has come stays */
        }
    }
    if (have && fwrite(out, 1, have, f) == have) t->count += (int64_t)have;
    if (e) goto lost;
    if (t->total < 0) t->total = t->start + t->count;
    rc = 0; goto done;
lost:                                                                                  /* the words of the original (curl), which asks with HEAD first and calls every failure there a missing file */
    snprintf(why, sizeof why, "No such file `%.200s`.", address);
    fail(err, cap, e == E_STOP ? "cancelled" : e == E_CONNECT ? "Couldn't connect to server" : e == E_PARTIAL || (held && e == E_RECV) ? "Transferred a partial file" : e == E_SEND ? "Failed sending data to the peer" : e == E_RECV || e == E_HEAD ? "Failure when receiving data from the peer"
        : e == E_EMPTY ? "Server returned nothing (no headers, no data)" : e == E_MEMORY ? "Out of memory" : why);
done:
    if (f && fclose(f) && !rc) rc = fail(err, cap, "Failed writing received data to disk/application");
    if (l) unlink_(l);
    url_free(&u); free(a.location); free(out); free(b); free(l); return rc;
}
