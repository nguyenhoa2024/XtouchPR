/* See moc.h. */
#include "openssl.h"
#include "private.h"
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <poll.h>
#include <signal.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <time.h>
#include "mocpath.h" /* after every system header */

static int (*host_stopping)(void);
static int (*host_check)(lua_State *);
#define STOPPING() (host_stopping && host_stopping())
#define SLICE_MS 50

void
moc_lossl_set_host(int (*stopping)(void), int (*check)(lua_State *))
{
  host_stopping = stopping;
  host_check = check;
}

void *
lossl_alive(lua_State *L, void *slot, int n)
{
  if (*(void **)slot == NULL) luaL_argerror(L, n, "Already closed");
  return slot;
}

void *
lossl_take(void *slot)
{
  void *p = *(void **)slot;
  *(void **)slot = NULL;
  return p;
}

static int
call(lua_State *L)
{
  int n = lua_tocfunction(L, lua_upvalueindex(1))(L);
  if (STOPPING()) host_check(L);
  return n;
}

void
lossl_setfuncs(lua_State *L, const luaL_Reg *l, int nup)
{
  (void)nup; /* 0 everywhere */
  for (; l->name; l++) {
    if (l->func == NULL) continue;
    lua_pushcfunction(L, l->func);
    if (l->name[0] != '_') lua_pushcclosure(L, call, 1); /* not for metamethods: __gc must not raise */
    lua_setfield(L, -2, l->name);
  }
}

#undef auxiliar_newclass
void
lossl_newclass(lua_State *L, const char *classname, luaL_Reg *func)
{
  lossl_auxiliar_newclass(L, classname, func);
  luaL_getmetatable(L, classname);
  lua_getfield(L, -1, "__index");
  for (; func->name; func++) {
    if (func->name[0] == '_') continue;
    lua_getfield(L, -1, func->name);
    lua_pushcclosure(L, call, 1);
    lua_setfield(L, -2, func->name);
  }
  lua_pop(L, 2);
}

int
lossl_cipher(EVP_CIPHER_CTX *c, int ret, const void *type, const void *key)
{
  if (ret > 0 && (key || type)) EVP_CIPHER_CTX_set_app_data(c, (void *)key);
  return ret;
}

int
lossl_keyed(EVP_CIPHER_CTX *c, const void *out)
{
  int ok = EVP_CIPHER_CTX_cipher(c) && EVP_CIPHER_CTX_get_app_data(c);
  if (!ok)
    EVPerr(EVP_F_EVP_CIPHERINIT_EX, EVP_R_NO_KEY_SET);
  else if (out == NULL && !(EVP_CIPHER_CTX_flags(c) & EVP_CIPH_FLAG_AEAD_CIPHER)) {
    EVPerr(EVP_F_EVP_CIPHERINIT_EX, EVP_R_CTRL_OPERATION_NOT_IMPLEMENTED);
    ok = 0;
  }
  return ok;
}

int
lossl_hashes(EVP_MD_CTX *c, int sign)
{
  int ok = sign ? EVP_MD_CTX_pkey_ctx(c) != NULL : EVP_MD_CTX_md(c) != NULL || EVP_MD_CTX_pkey_ctx(c) != NULL;
  if (!ok) EVPerr(EVP_F_EVP_DIGESTINIT_EX, EVP_R_OPERATON_NOT_INITIALIZED);
  return ok;
}

static int
gen_cb(int a, int b, BN_GENCB *cb)
{
  (void)a, (void)b, (void)cb;
  return !STOPPING();
}

BN_GENCB *
lossl_gencb(void)
{
  static BN_GENCB *cb;
  if (cb == NULL && (cb = BN_GENCB_new()) != NULL) BN_GENCB_set(cb, gen_cb, NULL);
  return cb;
}

int
lossl_pkey_cb(EVP_PKEY_CTX *ctx)
{
  (void)ctx;
  return !STOPPING();
}

const char *
lossl_path(const char *path)
{
  static char buf[2][MOC_PATH_MAX]; /* a file and a folder in one call; one script runs at a time */
  static int  turn;
  return path ? moc_path_map(path, buf[turn ^= 1]) : NULL;
}

BIO *
lossl_file(const char *path, const char *mode)
{
  FILE *f = fopen(path, mode);
  return f ? BIO_new_fp(f, BIO_CLOSE) : (BIO_new_file)(lossl_path(path), mode); /* the latter for its errors */
}

/* ---- sockets and descriptors ---- */

/* From moc_resolve.c of LuaSocket: getaddrinfo in a thread of its own, given up on Stop. */
extern int moc_getaddrinfo(const char *host, const char *serv, const struct addrinfo *hints, struct addrinfo **res) __attribute__((weak));

/* BIO_free leaves the next BIO of a chain with a pointer to the freed one, which bio:pop() and bio:push() write to. Pushing and popping another one clears it. */
static void
unlink_next(void *bio, void *ptr, CRYPTO_EX_DATA *ad, int idx, long argl, void *argp)
{
  BIO *next = BIO_next((BIO *)bio), *b = next ? (BIO_new)(BIO_s_null()) : NULL;
  (void)ptr, (void)ad, (void)idx, (void)argl, (void)argp;
  if (b == NULL) return;
  BIO_push(b, next);
  (BIO_pop)(b);
  BIO_free(b);
}

static int own_nid, run_nid; /* the first number for objects of scripts, the first one of this script */

void
lossl_init(void)
{
  run_nid = OBJ_new_nid(0);
  if (!own_nid && BIO_get_ex_new_index(0, NULL, NULL, NULL, unlink_next) >= 0) own_nid = run_nid;
}

int
lossl_known_object(const char *oid, const char *sn, const char *ln)
{
  int nid = OBJ_txt2nid(oid);
  return nid >= own_nid && nid < run_nid && !strcmp(OBJ_nid2sn(nid), sn) && !strcmp(OBJ_nid2ln(nid), ln) ? nid : NID_undef;
}

typedef struct {
  int            busy;      /* the calls below come back to the callback */
  int            nbio;      /* bio:nbio(true): the script waits by itself */
  int            connected;
  int            flags;     /* those of the descriptor while it does not block for one write, else -1 */
  struct timeval next;      /* DTLS: when it wants to send again */
#ifndef SO_NOSIGPIPE
  sigset_t       mask;
#endif
} Guard;

static double
now(void)
{
  struct timespec t;
  clock_gettime(CLOCK_REALTIME, &t);
  return (double)t.tv_sec + (double)t.tv_nsec / 1e9;
}

/* 1: something can be done with fd (or it is broken), or `until` has passed; 0: Stop. */
static int
wait_fd(int fd, short events, double until)
{
  for (;;) {
    struct pollfd p = { fd, events, 0 };
    if (STOPPING()) return 0;
    if (poll(&p, 1, SLICE_MS) > 0) return 1;
    if (until > 0 && now() >= until) return 1;
  }
}

static int
waits(int fd)
{
  int fl = fcntl(fd, F_GETFL);
  return fl >= 0 && !(fl & O_NONBLOCK);
}

static int
connect_one(BIO *b, Guard *g)
{
  int r;
  if (!g->nbio) (void)BIO_set_nbio(b, 1);
  while ((r = (int)BIO_do_connect(b)) <= 0 && !g->nbio && BIO_should_retry(b)) {
    if (!wait_fd(BIO_get_fd(b, NULL), POLLOUT, 0)) break;
  }
  if (!g->nbio) {
    (void)BIO_set_nbio(b, 0);
    if (r > 0)
      BIO_socket_nbio(BIO_get_fd(b, NULL), 0);
    else
      BIO_clear_retry_flags(b);
  }
  g->connected = r > 0;
  return r;
}

static int
connect_now(BIO *b, Guard *g)
{
  char            *host, *port;
  unsigned char    num[16];
  struct addrinfo  hints, *all = NULL, *a;
  int              r = -1, e;
  if (g->connected) return 1;
  g->busy = 1;
  host = BIO_get_conn_hostname(b) ? OPENSSL_strdup(BIO_get_conn_hostname(b)) : NULL;
  port = BIO_get_conn_port(b) ? OPENSSL_strdup(BIO_get_conn_port(b)) : NULL;
  if (host == NULL || moc_getaddrinfo == NULL || BIO_get_fd(b, NULL) >= 0 || inet_pton(AF_INET, host, num) == 1 || inet_pton(AF_INET6, host, num) == 1) {
    r = connect_one(b, g);
  } else {
    memset(&hints, 0, sizeof hints);
    hints.ai_socktype = SOCK_STREAM;
    if ((e = moc_getaddrinfo(host, NULL, &hints, &all)) != 0) {
      BIOerr(BIO_F_BIO_LOOKUP_EX, ERR_R_SYS_LIB);
      ERR_add_error_data(1, gai_strerror(e));
    }
    for (a = all; a; a = a->ai_next) {
      char s[NI_MAXHOST + 3] = "[";
      if (getnameinfo(a->ai_addr, a->ai_addrlen, s + 1, NI_MAXHOST, NULL, 0, NI_NUMERICHOST)) continue;
      if (a->ai_family == AF_INET6) strcat(s, "]");
      (void)BIO_set_conn_hostname(b, s + (a->ai_family != AF_INET6));
      if (port) (void)BIO_set_conn_port(b, port);
      if ((r = connect_one(b, g)) > 0 || STOPPING() || a->ai_next == NULL || BIO_should_retry(b)) break;
      (void)BIO_reset(b);
      ERR_clear_error(); /* as OpenSSL between two addresses */
    }
    if (all) freeaddrinfo(all);
    (void)BIO_set_conn_hostname(b, host);
    if (port) (void)BIO_set_conn_port(b, port);
  }
  OPENSSL_free(host);
  OPENSSL_free(port);
  g->busy = 0;
  return r;
}

/* all: until there is a connection; else only the wait before the accept() that OpenSSL is about to do. */
static int
accept_now(BIO *b, Guard *g, int all)
{
  int r = 1;
  g->busy = 1;
  while (r > 0 && BIO_next(b) == NULL) {
    int fd = (int)BIO_get_fd(b, NULL);
    if (fd >= 0 && waits(fd) && !wait_fd(fd, POLLIN, 0)) r = -1;
    if (!all) break;
    if (r > 0) r = (int)BIO_do_accept(b); /* the first time: bind and listen */
  }
  g->busy = 0;
  return r;
}

static void
no_sigpipe(int fd, Guard *g, int begin)
{
#ifdef SO_NOSIGPIPE
  int one = 1;
  (void)g;
  if (begin) setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one);
#else /* the tests on Linux */
  sigset_t s;
  (void)fd;
  sigemptyset(&s);
  sigaddset(&s, SIGPIPE);
  if (begin) {
    pthread_sigmask(SIG_BLOCK, &s, &g->mask);
  } else {
    struct timespec z = { 0, 0 };
    int             e = errno;
    if (!sigismember(&g->mask, SIGPIPE)) sigtimedwait(&s, NULL, &z);
    pthread_sigmask(SIG_SETMASK, &g->mask, NULL);
    errno = e;
  }
#endif
}

static long
guard_cb(BIO *b, int oper, const char *argp, size_t len, int argi, long argl, int ret, size_t *processed)
{
  Guard *g = (Guard *)BIO_get_callback_arg(b);
  int    op = oper & ~BIO_CB_RETURN, after = oper & BIO_CB_RETURN, type = BIO_method_type(b), out = op == BIO_CB_WRITE || op == BIO_CB_PUTS, fd, r;
  (void)len, (void)processed;
  if (g == NULL || g->busy) return ret;
  if (op == BIO_CB_FREE) {
    BIO_set_callback_arg(b, NULL);
    free(g);
    return ret;
  }
  if (op == BIO_CB_CTRL) {
    if (after) {
      if (type == BIO_TYPE_ACCEPT && argi == BIO_C_DO_STATE_MACHINE) lossl_guard(BIO_next(b));
      return ret;
    }
    if (argi == BIO_C_SET_NBIO) g->nbio = argl != 0;
    if (argi == BIO_CTRL_RESET) g->connected = 0;
    if (argi == BIO_CTRL_DGRAM_SET_NEXT_TIMEOUT && argp) memcpy(&g->next, argp, sizeof g->next);
    if (argi == BIO_C_DO_STATE_MACHINE && type == BIO_TYPE_CONNECT) return connect_now(b, g);
    if (argi == BIO_C_DO_STATE_MACHINE && type == BIO_TYPE_ACCEPT) return accept_now(b, g, 0);
    return ret;
  }
  if (!out && op != BIO_CB_READ && op != BIO_CB_GETS) return ret;
  if (after) {
    if (g->flags >= 0) {
      g->busy = 1;
      fd = (int)BIO_get_fd(b, NULL);
      g->busy = 0;
      no_sigpipe(fd, g, 0);
      fcntl(fd, F_SETFL, g->flags);
      g->flags = -1;
    }
    return ret;
  }
  BIO_clear_retry_flags(b);
  if (type == BIO_TYPE_ACCEPT) {
    if ((r = accept_now(b, g, 1)) > 0) lossl_guard(BIO_next(b));
    return r;
  }
  if (type == BIO_TYPE_CONNECT && (r = connect_now(b, g)) <= 0) return r;
  g->busy = 1;
  fd = (int)BIO_get_fd(b, NULL);
  g->busy = 0;
  if (fd < 0) return ret;
  if (waits(fd)) {
    double until = 0;
    if (type == BIO_TYPE_DGRAM && !out) {
      struct timeval t = { 0, 0 };
      socklen_t      n = sizeof t;
      until = (double)g->next.tv_sec + (double)g->next.tv_usec / 1e6;
      if (until <= 0 && getsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &t, &n) == 0 && (t.tv_sec || t.tv_usec)) return ret; /* recvfrom() ends by itself */
    }
    if (!wait_fd(fd, out ? POLLOUT : POLLIN, until)) return -1;
  }
  if (out && type != BIO_TYPE_DGRAM && (g->flags = fcntl(fd, F_GETFL)) >= 0) { /* room for some bytes is not room for all: write what fits, lossl_bio_write and SSL go on with the rest */
    fcntl(fd, F_SETFL, g->flags | O_NONBLOCK);
    no_sigpipe(fd, g, 1);
  }
  return ret;
}

BIO *
lossl_guard(BIO *bio)
{
  BIO *b;
  for (b = bio; b; b = BIO_next(b)) {
    Guard *g;
    if (!(BIO_method_type(b) & BIO_TYPE_DESCRIPTOR) || BIO_get_callback_ex(b) || !(g = calloc(1, sizeof *g))) continue;
    g->flags = -1;
    BIO_set_callback_arg(b, (char *)g);
    BIO_set_callback_ex(b, guard_cb);
  }
  return bio;
}

SSL *
lossl_guard_ssl(SSL *ssl)
{
  lossl_guard(SSL_get_rbio(ssl));
  lossl_guard(SSL_get_wbio(ssl));
  return ssl;
}

int
lossl_bio_write(BIO *bio, const void *data, int len)
{
  int done = (BIO_write)(bio, data, len), r;
  if (done <= 0 || done == len || !(BIO_method_type(bio) & BIO_TYPE_DESCRIPTOR) || !waits((int)BIO_get_fd(bio, NULL))) return done;
  while (done < len && (r = (BIO_write)(bio, (const char *)data + done, len - done)) > 0) done += r;
  return done;
}
