/* ffi_jsnet.c: sockets for the Node-like runtime of a jscore context (net, dgram, dns, http, ... of Lua/compat/jsnode/). Everything is non-blocking; the JavaScript keeps the state of each
   connection and asks here. host.net of a context:
     socket(family 4|6|1, type 1 stream|2 datagram) -> fd      connect(fd, address, port) / connect(fd, path)      bind(fd, address, port, reuse, v6only) / bind(fd, path)      listen(fd, backlog)
     accept(fd) -> fd      read(fd, bytes, offset, length) -> n (0: the other side ended)      write(fd, bytes, offset, length) -> n      recvfrom(fd, bytes) -> [n, address, port, family]
     sendto(fd, bytes, offset, length [, address, port]) -> n      error(fd) -> errno of SO_ERROR      shutdown(fd, how)      close(fd)      name(fd, peer) -> [address, port, family]
     option(fd, name [, value, more]) -> 0 or the value      watch(fd, events 1 read | 2 write)      poll() -> [fd, events (4: error or hang-up), ...] of this context, never waits
     lookup(host, family, kind 0 addresses | 1 name of an address, port) -> [id, fd]: a thread asks the system; fd becomes readable when result(id) has the answer
     result(id) -> [address, family, ...] / [host, service] / the code as text ("ENOTFOUND")      servers() -> the system's name servers      errname(errno) -> "ECONNREFUSED"
   A failed call answers the negative errno. What a context still holds is closed when the context goes (moc_jsnet_release).
   A thread watches the descriptors of all contexts and ends the nap of sys.msleep when one is ready: moc_jsnet_ready() tells ffi_jscore.c to run the event loops. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif
#include "ffi_jscore.h"
#include <arpa/inet.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <net/if.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

extern void moc_nap_end(void);                                           /* ffi_lock.c: the script's sleep ends early */
void moc_jsnet_host(Ctx ctx, Obj host);
void moc_jsnet_release(Ctx ctx);
int moc_jsnet_ready(void);
int moc_jsnet_watched(void);
extern void moc_jstls_host(Ctx ctx, Obj net, void *state) __attribute__((weak));      /* ffi_jstls.c, where mbedTLS is compiled in */
extern void moc_jstls_release(void *state) __attribute__((weak));

typedef struct Job { int id, pipe[2], family, kind, port, done, gone; char *host, *error; char **out; int count; struct Job *next; } Job;
typedef struct State { Ctx ctx; int *fds; unsigned char *events; int count, size; Job *jobs; void *tls; struct State *next; } State;
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t cv = PTHREAD_COND_INITIALIZER;
static State *states;
static int watched, generation, polled, signalled, wake_pipe[2] = {-1, -1}, watcher_on, next_job;

#define NATIVE(name) static Val name(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception)
#define STATE State *st = JSObjectGetPrivate(function); (void)self; (void)exception; (void)count; (void)args; if (!st) return JSValueMakeUndefined(ctx)
static double num(Ctx ctx, size_t count, const Val args[], size_t i, double def) { return i < count && JSValueGetType(ctx, args[i]) == 3 ? JSValueToNumber(ctx, args[i], NULL) : def; }
static char *str(Ctx ctx, size_t count, const Val args[], size_t i) {
  if (i >= count || JSValueGetType(ctx, args[i]) != 4) return NULL;
  Str s = JSValueToStringCopy(ctx, args[i], NULL);
  if (!s) return NULL;
  size_t n = JSStringGetMaximumUTF8CStringSize(s);
  char *p = malloc(n ? n : 1);
  if (p) { p[0] = 0; JSStringGetUTF8CString(s, p, n); }
  JSStringRelease(s);
  return p;
}
static Val number(Ctx ctx, double d) { return JSValueMakeNumber(ctx, d); }
static Val failed(Ctx ctx) { return JSValueMakeNumber(ctx, -(double)(errno ? errno : EIO)); }
static Val done(Ctx ctx, long r) { return r < 0 ? failed(ctx) : JSValueMakeNumber(ctx, (double)r); }
static Val string(Ctx ctx, const char *p) { Str s = JSStringCreateWithUTF8CString(p ? p : ""); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
static unsigned char *bytes(Ctx ctx, size_t count, const Val args[], size_t i, size_t *size) {
  Val error = NULL;
  if (i >= count || JSValueGetType(ctx, args[i]) != 5 || !JSObjectGetTypedArrayBytesPtr || !JSObjectGetTypedArrayByteLength) return NULL;
  Obj o = (Obj)(uintptr_t)args[i];
  *size = JSObjectGetTypedArrayByteLength(ctx, o, &error);
  if (error) return NULL;
  unsigned char *p = JSObjectGetTypedArrayBytesPtr(ctx, o, &error);
  if (error || !p) return NULL;
  size_t offset = JSObjectGetTypedArrayByteOffset ? JSObjectGetTypedArrayByteOffset(ctx, o, &error) : 0;      /* a view into a larger buffer (subarray, Buffer.from(arrayBuffer, offset)) */
  return error ? NULL : p + offset;
}

/* ---- the descriptors of a context, and the thread that watches all of them */
static void poke(void) { if (wake_pipe[1] >= 0) { char c = 1; ssize_t r = write(wake_pipe[1], &c, 1); (void)r; } }
static int find(State *st, int fd) { for (int i = 0; i < st->count; i++) if (st->fds[i] == fd) return i; return -1; }
static int own(State *st, int fd) {                                      /* mu is not held */
  if (fd < 0) return fd;
  fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK); fcntl(fd, F_SETFD, FD_CLOEXEC);
  pthread_mutex_lock(&mu);
  if (st->count == st->size) {
    int size = st->size ? st->size * 2 : 16;
    int *f = realloc(st->fds, (size_t)size * sizeof *f);
    unsigned char *e = f ? realloc(st->events, (size_t)size) : NULL;
    if (f) st->fds = f;
    if (e) st->events = e;
    if (!f || !e) { pthread_mutex_unlock(&mu); close(fd); errno = ENOMEM; return -1; }
    st->size = size;
  }
  st->fds[st->count] = fd; st->events[st->count++] = 0;
  pthread_mutex_unlock(&mu);
  return fd;
}
static int owned(State *st, int fd) { pthread_mutex_lock(&mu); int i = find(st, fd); pthread_mutex_unlock(&mu); return i >= 0; }
static void disown(State *st, int fd) {
  pthread_mutex_lock(&mu);
  int i = find(st, fd);
  if (i >= 0) { if (st->events[i]) { watched--; generation++; } st->fds[i] = st->fds[--st->count]; st->events[i] = st->events[st->count]; }
  pthread_mutex_unlock(&mu);
  poke();
}
static void *watcher(void *arg) {
  (void)arg;
  struct pollfd *p = NULL;
  int size = 0;
  for (;;) {
    pthread_mutex_lock(&mu);
    while (!watched) pthread_cond_wait(&cv, &mu);
    int n = 1, gen = generation, seen = polled;
    if (size < watched + 1) { struct pollfd *q = realloc(p, (size_t)(watched + 16) * sizeof *q); if (q) { p = q; size = watched + 16; } }
    if (p) {
      p[0].fd = wake_pipe[0]; p[0].events = POLLIN;
      for (State *s = states; s; s = s->next) for (int i = 0; i < s->count && n < size; i++) if (s->events[i]) { p[n].fd = s->fds[i]; p[n].events = (short)((s->events[i] & 1 ? POLLIN : 0) | (s->events[i] & 2 ? POLLOUT : 0)); n++; }
    }
    pthread_mutex_unlock(&mu);
    if (!p) { usleep(20000); continue; }
    int r = poll(p, (nfds_t)n, 1000), hit = 0;
    if (r > 0 && p[0].revents) { char buf[64]; while (read(wake_pipe[0], buf, sizeof buf) > 0) { } }
    for (int i = 1; r > 0 && i < n; i++) if (p[i].revents) hit = 1;
    if (!hit) continue;
    pthread_mutex_lock(&mu);
    if (generation == gen) {                                             /* the set did not change meanwhile: tell, then wait until a context has looked (or 10 ms, and tell again) */
      __atomic_store_n(&signalled, 1, __ATOMIC_RELAXED);
      pthread_mutex_unlock(&mu);
      moc_nap_end();
      pthread_mutex_lock(&mu);
      if (polled == seen && generation == gen) {
        struct timespec t;
        clock_gettime(CLOCK_REALTIME, &t);
        t.tv_nsec += 10000000L; if (t.tv_nsec >= 1000000000L) { t.tv_nsec -= 1000000000L; t.tv_sec++; }
        pthread_cond_timedwait(&cv, &mu, &t);
      }
    }
    pthread_mutex_unlock(&mu);
  }
  return NULL;
}
/* mu is held. */
static void watcher_start(void) {
  if (watcher_on) return;
  if (wake_pipe[0] < 0) { if (pipe(wake_pipe)) { wake_pipe[0] = wake_pipe[1] = -1; return; } for (int i = 0; i < 2; i++) { fcntl(wake_pipe[i], F_SETFL, O_NONBLOCK); fcntl(wake_pipe[i], F_SETFD, FD_CLOEXEC); } }
  pthread_t t;
  pthread_attr_t a;
  pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED); pthread_attr_setstacksize(&a, 256 * 1024);
  if (!pthread_create(&t, &a, watcher, NULL)) watcher_on = 1;
  pthread_attr_destroy(&a);
}
int moc_jsnet_ready(void) { return __atomic_exchange_n(&signalled, 0, __ATOMIC_RELAXED); }
int moc_jsnet_watched(void) { return __atomic_load_n(&watched, __ATOMIC_RELAXED); }
NATIVE(n_watch) {
  STATE;
  int fd = (int)num(ctx, count, args, 0, -1), events = (int)num(ctx, count, args, 1, 0) & 3;
  pthread_mutex_lock(&mu);
  int i = find(st, fd);
  if (i >= 0 && st->events[i] != events) {
    if (!st->events[i] && events) watched++; else if (st->events[i] && !events) watched--;
    st->events[i] = (unsigned char)events; generation++;
    if (watched) { watcher_start(); pthread_cond_broadcast(&cv); }
  }
  pthread_mutex_unlock(&mu);
  poke();
  return number(ctx, i >= 0 ? 0 : -EBADF);
}
NATIVE(n_poll) {
  STATE;
  struct pollfd local[64], *p = local;
  pthread_mutex_lock(&mu);
  int n = 0;
  if (st->count > 64) p = malloc((size_t)st->count * sizeof *p);
  if (p) for (int i = 0; i < st->count; i++) if (st->events[i]) { p[n].fd = st->fds[i]; p[n].events = (short)((st->events[i] & 1 ? POLLIN : 0) | (st->events[i] & 2 ? POLLOUT : 0)); p[n].revents = 0; n++; }
  polled++; pthread_cond_broadcast(&cv);
  pthread_mutex_unlock(&mu);
  Obj out = JSObjectMakeArray(ctx, 0, NULL, NULL);
  int r = n && p ? poll(p, (nfds_t)n, 0) : 0;
  unsigned at = 0;
  for (int i = 0; r > 0 && i < n; i++) if (p[i].revents) {
    int e = (p[i].revents & POLLIN ? 1 : 0) | (p[i].revents & POLLOUT ? 2 : 0) | (p[i].revents & (POLLERR | POLLHUP | POLLNVAL) ? 4 : 0);
    JSObjectSetPropertyAtIndex(ctx, out, at++, number(ctx, p[i].fd), NULL);
    JSObjectSetPropertyAtIndex(ctx, out, at++, number(ctx, e), NULL);
  }
  if (p != local) free(p);
  return out;
}

/* ---- addresses */
typedef union { struct sockaddr sa; struct sockaddr_in in; struct sockaddr_in6 in6; struct sockaddr_un un; struct sockaddr_storage ss; } Addr;
/* address and port, or a path when there is no port. The length, 0: not an address. */
static socklen_t address(Ctx ctx, size_t count, const Val args[], size_t i, Addr *a) {
  char *host = str(ctx, count, args, i);
  double port = num(ctx, count, args, i + 1, -1);
  socklen_t len = 0;
  memset(a, 0, sizeof *a);
  if (!host) return 0;
  if (port < 0) {
    size_t n = strlen(host);
    if (n < sizeof a->un.sun_path) { a->un.sun_family = AF_UNIX; memcpy(a->un.sun_path, host, n + 1); len = (socklen_t)(offsetof(struct sockaddr_un, sun_path) + n + 1); }
  } else if (strchr(host, ':')) {
    char *zone = strchr(host, '%');
    if (zone) *zone++ = 0;
    if (inet_pton(AF_INET6, host, &a->in6.sin6_addr) == 1) { a->in6.sin6_family = AF_INET6; a->in6.sin6_port = htons((uint16_t)port); if (zone) { unsigned id = if_nametoindex(zone); a->in6.sin6_scope_id = id ? id : (unsigned)atoi(zone); } len = sizeof a->in6; }
  } else if (inet_pton(AF_INET, host, &a->in.sin_addr) == 1) { a->in.sin_family = AF_INET; a->in.sin_port = htons((uint16_t)port); len = sizeof a->in; }
#if defined(__APPLE__)
  if (len) a->sa.sa_len = (unsigned char)len;
#endif
  free(host);
  return len;
}
static Val address_list(Ctx ctx, const Addr *a, socklen_t len, double first, int with_first) {
  char text[INET6_ADDRSTRLEN + IF_NAMESIZE + 2] = "";
  Val v[4];
  size_t n = 0;
  if (with_first) v[n++] = number(ctx, first);
  if (a->sa.sa_family == AF_INET) { inet_ntop(AF_INET, &a->in.sin_addr, text, sizeof text); v[n++] = string(ctx, text); v[n++] = number(ctx, ntohs(a->in.sin_port)); v[n++] = string(ctx, "IPv4"); }
  else if (a->sa.sa_family == AF_INET6) {
    inet_ntop(AF_INET6, &a->in6.sin6_addr, text, sizeof text);
    if (a->in6.sin6_scope_id && IN6_IS_ADDR_LINKLOCAL(&a->in6.sin6_addr)) { size_t k = strlen(text); text[k++] = '%'; if (!if_indextoname(a->in6.sin6_scope_id, text + k)) snprintf(text + k, sizeof text - k, "%u", (unsigned)a->in6.sin6_scope_id); }
    v[n++] = string(ctx, text); v[n++] = number(ctx, ntohs(a->in6.sin6_port)); v[n++] = string(ctx, "IPv6");
  } else if (a->sa.sa_family == AF_UNIX) {
    size_t max = len > offsetof(struct sockaddr_un, sun_path) ? len - offsetof(struct sockaddr_un, sun_path) : 0;
    char path[sizeof a->un.sun_path + 1];
    if (max > sizeof a->un.sun_path) max = sizeof a->un.sun_path;
    memcpy(path, a->un.sun_path, max); path[max] = 0;
    v[n++] = string(ctx, path); v[n++] = number(ctx, -1); v[n++] = string(ctx, "unix");
  } else { v[n++] = string(ctx, ""); v[n++] = number(ctx, 0); v[n++] = string(ctx, ""); }
  return JSObjectMakeArray(ctx, n, v, NULL);
}

/* ---- sockets */
NATIVE(n_socket) {
  STATE;
  int family = (int)num(ctx, count, args, 0, 4), type = (int)num(ctx, count, args, 1, 1);
  int fd = socket(family == 6 ? AF_INET6 : family == 1 ? AF_UNIX : AF_INET, type == 2 ? SOCK_DGRAM : SOCK_STREAM, 0);
  if (fd < 0) return failed(ctx);
#if defined(SO_NOSIGPIPE)
  { int on = 1; setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on); }
#endif
  return done(ctx, own(st, fd));
}
#define FD int fd = (int)num(ctx, count, args, 0, -1); if (!owned(st, fd)) return number(ctx, -EBADF)
NATIVE(n_connect) {
  STATE; FD;
  Addr a;
  socklen_t len = address(ctx, count, args, 1, &a);
  if (!len) return number(ctx, -EINVAL);
  int r;
  do r = connect(fd, &a.sa, len); while (r < 0 && errno == EINTR);
  return done(ctx, r);
}
NATIVE(n_bind) {
  STATE; FD;
  Addr a;
  socklen_t len = address(ctx, count, args, 1, &a);
  if (!len) return number(ctx, -EINVAL);
  int on = 1;
  if (a.sa.sa_family != AF_UNIX) {
    if (count > 3 && JSValueToBoolean(ctx, args[3])) {
      setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &on, sizeof on);
#if defined(SO_REUSEPORT) && defined(__APPLE__)
      if (count > 5 && JSValueToBoolean(ctx, args[5])) setsockopt(fd, SOL_SOCKET, SO_REUSEPORT, &on, sizeof on);      /* datagram sockets: what reuseAddr means to libuv there */
#endif
    }
    if (a.sa.sa_family == AF_INET6) { int only = count > 4 && JSValueToBoolean(ctx, args[4]); setsockopt(fd, IPPROTO_IPV6, IPV6_V6ONLY, &only, sizeof only); }
  }
  return done(ctx, bind(fd, &a.sa, len));
}
NATIVE(n_listen) { STATE; FD; return done(ctx, listen(fd, (int)num(ctx, count, args, 1, 511))); }
NATIVE(n_accept) {
  STATE; FD;
  int r;
  do r = accept(fd, NULL, NULL); while (r < 0 && errno == EINTR);
  if (r < 0) return failed(ctx);
#if defined(SO_NOSIGPIPE)
  { int on = 1; setsockopt(r, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on); }
#endif
  return done(ctx, own(st, r));
}
#if defined(MSG_NOSIGNAL)
#define SEND_FLAGS MSG_NOSIGNAL
#else
#define SEND_FLAGS 0
#endif
static unsigned char *span(Ctx ctx, size_t count, const Val args[], size_t *length) {      /* (fd, bytes, offset, length) */
  size_t size = 0;
  unsigned char *p = bytes(ctx, count, args, 1, &size);
  double offset = num(ctx, count, args, 2, 0), len = num(ctx, count, args, 3, p ? (double)size : 0);
  if (!p) { errno = ENOSYS; return NULL; }
  if (offset < 0 || len < 0 || offset + len > (double)size) { errno = EINVAL; return NULL; }
  *length = (size_t)len;
  return p + (size_t)offset;
}
NATIVE(n_read) {
  STATE; FD;
  size_t len = 0;
  unsigned char *p = span(ctx, count, args, &len);
  if (!p) return failed(ctx);
  ssize_t n;
  do n = recv(fd, p, len, 0); while (n < 0 && errno == EINTR);
  if (n < 0 && errno == ENOTSOCK) do n = read(fd, p, len); while (n < 0 && errno == EINTR);
  return done(ctx, (long)n);
}
NATIVE(n_write) {
  STATE; FD;
  size_t len = 0;
  unsigned char *p = span(ctx, count, args, &len);
  if (!p) return failed(ctx);
  ssize_t n;
  do n = send(fd, p, len, SEND_FLAGS); while (n < 0 && errno == EINTR);
  return done(ctx, (long)n);
}
NATIVE(n_recvfrom) {
  STATE; FD;
  size_t size = 0;
  unsigned char *p = bytes(ctx, count, args, 1, &size);
  if (!p) return number(ctx, -ENOSYS);
  Addr a;
  socklen_t len = sizeof a;
  memset(&a, 0, sizeof a);
  ssize_t n;
  do n = recvfrom(fd, p, size, 0, &a.sa, &len); while (n < 0 && errno == EINTR);
  if (n < 0) return failed(ctx);
  return address_list(ctx, &a, len, (double)n, 1);
}
NATIVE(n_sendto) {
  STATE; FD;
  size_t len = 0;
  unsigned char *p = span(ctx, count, args, &len);
  if (!p) return failed(ctx);
  Addr a;
  socklen_t alen = address(ctx, count, args, 4, &a);
  if (count > 4 && JSValueGetType(ctx, args[4]) == 4 && !alen) return number(ctx, -EINVAL);
  ssize_t n;
  do n = alen ? sendto(fd, p, len, SEND_FLAGS, &a.sa, alen) : send(fd, p, len, SEND_FLAGS); while (n < 0 && errno == EINTR);
  return done(ctx, (long)n);
}
NATIVE(n_error) { STATE; FD; int e = 0; socklen_t len = sizeof e; if (getsockopt(fd, SOL_SOCKET, SO_ERROR, &e, &len)) return failed(ctx); return number(ctx, e); }
NATIVE(n_shutdown) { STATE; FD; return done(ctx, shutdown(fd, (int)num(ctx, count, args, 1, 1) == 0 ? SHUT_RD : (int)num(ctx, count, args, 1, 1) == 2 ? SHUT_RDWR : SHUT_WR)); }
NATIVE(n_adopt) {                                                         /* (fd) a pipe of child_process.js joins the watched descriptors; closed like a socket from now on */
  STATE;
  int fd = (int)num(ctx, count, args, 0, -1);
  moc_js_fd(ctx, fd, 0);
  return done(ctx, own(st, fd));
}
NATIVE(n_close) {
  STATE; FD; disown(st, fd);
#if defined(__linux__)      /* the tests: Linux keeps a socket another thread is in poll() with, and a server went on taking connections after its close. iOS does not (6,400 tries on two phones). */
  { int on = 0; socklen_t n = sizeof on; if (!getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &on, &n) && on) shutdown(fd, SHUT_RDWR); }
#endif
  return done(ctx, close(fd));
}
NATIVE(n_name) {
  STATE; FD;
  Addr a;
  socklen_t len = sizeof a;
  memset(&a, 0, sizeof a);
  if ((count > 1 && JSValueToBoolean(ctx, args[1]) ? getpeername : getsockname)(fd, &a.sa, &len)) return failed(ctx);
  return address_list(ctx, &a, len, 0, 0);
}
NATIVE(n_option) {
  STATE; FD;
  char *name = str(ctx, count, args, 1);
  int has = count > 2 && JSValueGetType(ctx, args[2]) > 1, v = has ? (JSValueGetType(ctx, args[2]) == 2 ? JSValueToBoolean(ctx, args[2]) : (int)num(ctx, count, args, 2, 0)) : 0, r = -1, level = SOL_SOCKET, opt = -1;
  Addr a;
  socklen_t alen = sizeof a;
  memset(&a, 0, sizeof a);
  int v6 = !getsockname(fd, &a.sa, &alen) && a.sa.sa_family == AF_INET6;
  if (!name) return number(ctx, -EINVAL);
  errno = EINVAL;
  if (!strcmp(name, "nodelay")) { level = IPPROTO_TCP; opt = TCP_NODELAY; }
  else if (!strcmp(name, "keepalive")) {
    opt = SO_KEEPALIVE;
    int delay = (int)num(ctx, count, args, 3, 0);
#if defined(TCP_KEEPIDLE)
    if (v && delay > 0) setsockopt(fd, IPPROTO_TCP, TCP_KEEPIDLE, &delay, sizeof delay);
#elif defined(TCP_KEEPALIVE)
    if (v && delay > 0) setsockopt(fd, IPPROTO_TCP, TCP_KEEPALIVE, &delay, sizeof delay);
#endif
  }
  else if (!strcmp(name, "reuseaddr")) opt = SO_REUSEADDR;
  else if (!strcmp(name, "broadcast")) opt = SO_BROADCAST;
  else if (!strcmp(name, "rcvbuf")) opt = SO_RCVBUF;
  else if (!strcmp(name, "sndbuf")) opt = SO_SNDBUF;
  else if (!strcmp(name, "ttl")) { level = v6 ? IPPROTO_IPV6 : IPPROTO_IP; opt = v6 ? IPV6_UNICAST_HOPS : IP_TTL; }
  else if (!strcmp(name, "multicast_ttl")) {
    if (v6) { level = IPPROTO_IPV6; opt = IPV6_MULTICAST_HOPS; }
    else { unsigned char t = (unsigned char)v; r = setsockopt(fd, IPPROTO_IP, IP_MULTICAST_TTL, &t, sizeof t); free(name); return done(ctx, r); }
  } else if (!strcmp(name, "multicast_loop")) {
    if (v6) { level = IPPROTO_IPV6; opt = IPV6_MULTICAST_LOOP; }
    else { unsigned char t = (unsigned char)(v != 0); r = setsockopt(fd, IPPROTO_IP, IP_MULTICAST_LOOP, &t, sizeof t); free(name); return done(ctx, r); }
  } else if (!strcmp(name, "multicast_interface")) {
    char *iface = str(ctx, count, args, 2);
    if (iface && !v6) { struct in_addr in; if (inet_pton(AF_INET, iface, &in) == 1) r = setsockopt(fd, IPPROTO_IP, IP_MULTICAST_IF, &in, sizeof in); }
    else if (iface) { const char *zone = strchr(iface, '%'); unsigned id = zone ? if_nametoindex(zone + 1) : 0; if (zone && !id) id = (unsigned)atoi(zone + 1); r = setsockopt(fd, IPPROTO_IPV6, IPV6_MULTICAST_IF, &id, sizeof id); }
    free(iface); free(name);
    return done(ctx, r);
  } else if (!strcmp(name, "add_membership") || !strcmp(name, "drop_membership")) {
    char *group = str(ctx, count, args, 2), *iface = str(ctx, count, args, 3);
    int add = name[0] == 'a';
    if (group && strchr(group, ':')) {
      struct ipv6_mreq m;
      memset(&m, 0, sizeof m);
      if (inet_pton(AF_INET6, group, &m.ipv6mr_multiaddr) == 1) {
        if (iface) { const char *zone = strchr(iface, '%'); m.ipv6mr_interface = zone ? if_nametoindex(zone + 1) : 0; }
#if defined(IPV6_ADD_MEMBERSHIP)
        r = setsockopt(fd, IPPROTO_IPV6, add ? IPV6_ADD_MEMBERSHIP : IPV6_DROP_MEMBERSHIP, &m, sizeof m);
#else
        r = setsockopt(fd, IPPROTO_IPV6, add ? IPV6_JOIN_GROUP : IPV6_LEAVE_GROUP, &m, sizeof m);
#endif
      }
    } else if (group) {
      struct ip_mreq m;
      memset(&m, 0, sizeof m);
      if (inet_pton(AF_INET, group, &m.imr_multiaddr) == 1 && (!iface || inet_pton(AF_INET, iface, &m.imr_interface) == 1)) r = setsockopt(fd, IPPROTO_IP, add ? IP_ADD_MEMBERSHIP : IP_DROP_MEMBERSHIP, &m, sizeof m);
    }
    free(group); free(iface); free(name);
    return done(ctx, r);
  }
  free(name);
  if (opt < 0) return number(ctx, -EINVAL);
  if (!has) { int cur = 0; socklen_t len = sizeof cur; if (getsockopt(fd, level, opt, &cur, &len)) return failed(ctx); return number(ctx, cur); }
  return done(ctx, setsockopt(fd, level, opt, &v, sizeof v));
}

/* ---- names: the system's resolver on a thread of its own */
static void job_free(Job *j) { for (int i = 0; i < j->count; i++) free(j->out[i]); free(j->out); free(j->host); free(j->error); if (j->pipe[0] >= 0) close(j->pipe[0]); if (j->pipe[1] >= 0) close(j->pipe[1]); free(j); }
static void job_add(Job *j, const char *text) { char **o = realloc(j->out, (size_t)(j->count + 1) * sizeof *o); if (!o) return; j->out = o; if ((o[j->count] = strdup(text))) j->count++; }
static const char *eai_name(int e) {
  switch (e) {
    case EAI_NONAME: return "ENOTFOUND";
#if defined(EAI_NODATA) && EAI_NODATA != EAI_NONAME
    case EAI_NODATA: return "ENOTFOUND";
#endif
    case EAI_AGAIN: return "EAI_AGAIN"; case EAI_BADFLAGS: return "EAI_BADFLAGS"; case EAI_FAIL: return "EAI_FAIL"; case EAI_FAMILY: return "EAI_FAMILY"; case EAI_MEMORY: return "EAI_MEMORY";
    case EAI_SERVICE: return "EAI_SERVICE"; case EAI_SOCKTYPE: return "EAI_SOCKTYPE"; case EAI_OVERFLOW: return "EAI_OVERFLOW";
    case EAI_SYSTEM: return errno == ENOENT ? "ENOTFOUND" : "EAI_FAIL";
    default: return "EAI_FAIL";
  }
}
static void *resolver(void *arg) {
  Job *j = arg;
  if (j->kind == 0) {
    struct addrinfo hints, *res = NULL;
    memset(&hints, 0, sizeof hints);
    hints.ai_family = j->family == 4 ? AF_INET : j->family == 6 ? AF_INET6 : AF_UNSPEC; hints.ai_socktype = SOCK_STREAM;
    int e = getaddrinfo(j->host, NULL, &hints, &res);
    if (e) j->error = strdup(eai_name(e));
    else for (struct addrinfo *a = res; a; a = a->ai_next) {
      char text[INET6_ADDRSTRLEN] = "";
      if (a->ai_family == AF_INET) inet_ntop(AF_INET, &((struct sockaddr_in *)(void *)a->ai_addr)->sin_addr, text, sizeof text);
      else if (a->ai_family == AF_INET6) inet_ntop(AF_INET6, &((struct sockaddr_in6 *)(void *)a->ai_addr)->sin6_addr, text, sizeof text);
      else continue;
      job_add(j, text); job_add(j, a->ai_family == AF_INET ? "4" : "6");
    }
    if (res) freeaddrinfo(res);
  } else {
    Addr a;
    socklen_t len = 0;
    char host[NI_MAXHOST] = "", service[NI_MAXSERV] = "";
    memset(&a, 0, sizeof a);
    if (inet_pton(AF_INET, j->host, &a.in.sin_addr) == 1) { a.in.sin_family = AF_INET; a.in.sin_port = htons((uint16_t)j->port); len = sizeof a.in; }
    else if (inet_pton(AF_INET6, j->host, &a.in6.sin6_addr) == 1) { a.in6.sin6_family = AF_INET6; a.in6.sin6_port = htons((uint16_t)j->port); len = sizeof a.in6; }
#if defined(__APPLE__)
    a.sa.sa_len = (unsigned char)len;
#endif
    int e = len ? getnameinfo(&a.sa, len, host, sizeof host, service, sizeof service, NI_NAMEREQD) : EAI_NONAME;
    if (e) j->error = strdup(eai_name(e)); else { job_add(j, host); job_add(j, service); }
  }
  pthread_mutex_lock(&mu);
  int gone = j->gone;
  j->done = 1;
  if (!gone) { char c = 1; ssize_t r = write(j->pipe[1], &c, 1); (void)r; }
  pthread_mutex_unlock(&mu);
  if (gone) job_free(j);
  return NULL;
}
NATIVE(n_lookup) {
  STATE;
  Job *j = calloc(1, sizeof *j);
  if (!j) return number(ctx, -ENOMEM);
  j->pipe[0] = j->pipe[1] = -1;
  j->host = str(ctx, count, args, 0); j->family = (int)num(ctx, count, args, 1, 0); j->kind = (int)num(ctx, count, args, 2, 0); j->port = (int)num(ctx, count, args, 3, 0);
  if (!j->host || pipe(j->pipe)) { int e = j->host ? errno : EINVAL; job_free(j); return number(ctx, -e); }
  if (own(st, j->pipe[0]) < 0) { j->pipe[0] = -1; job_free(j); return number(ctx, -ENOMEM); }
  fcntl(j->pipe[1], F_SETFD, FD_CLOEXEC);
  pthread_mutex_lock(&mu);
  j->id = ++next_job; j->next = st->jobs; st->jobs = j;
  pthread_mutex_unlock(&mu);
  pthread_t t;
  pthread_attr_t a;
  pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED);
  int e = pthread_create(&t, &a, resolver, j);
  pthread_attr_destroy(&a);
  if (e) {
    pthread_mutex_lock(&mu);
    for (Job **p = &st->jobs; *p; p = &(*p)->next) if (*p == j) { *p = j->next; break; }
    pthread_mutex_unlock(&mu);
    disown(st, j->pipe[0]); job_free(j);
    return number(ctx, -e);
  }
  Val v[2] = {number(ctx, j->id), number(ctx, j->pipe[0])};
  return JSObjectMakeArray(ctx, 2, v, NULL);
}
NATIVE(n_result) {
  STATE;
  int id = (int)num(ctx, count, args, 0, 0);
  Job *j = NULL;
  pthread_mutex_lock(&mu);
  for (Job **p = &st->jobs; *p; p = &(*p)->next) if ((*p)->id == id) { if ((*p)->done) { j = *p; *p = j->next; } break; }
  pthread_mutex_unlock(&mu);
  if (!j) return JSValueMakeUndefined(ctx);
  disown(st, j->pipe[0]);
  Val out;
  if (j->error) out = string(ctx, j->error);
  else { Obj list = JSObjectMakeArray(ctx, 0, NULL, NULL); for (int i = 0; i < j->count; i++) JSObjectSetPropertyAtIndex(ctx, list, (unsigned)i, string(ctx, j->out[i]), NULL); out = list; }
  job_free(j);
  return out;
}
/* The name servers the system uses: /etc/resolv.conf where there is one, else what libresolv tells (iOS has no such file). */
NATIVE(n_servers) {
  STATE;
  Obj out = JSObjectMakeArray(ctx, 0, NULL, NULL);
  unsigned at = 0;
  FILE *f = fopen("/etc/resolv.conf", "r");
  if (f) {
    char line[512], name[256];
    while (fgets(line, sizeof line, f)) if (sscanf(line, " nameserver %255s", name) == 1) JSObjectSetPropertyAtIndex(ctx, out, at++, string(ctx, name), NULL);
    fclose(f);
  }
#if defined(__APPLE__)
  if (!at) {
    typedef union { struct sockaddr_in in; struct sockaddr_in6 in6; int64_t align; char space[128]; } Server;
    static int (*init)(void *), (*servers)(void *, Server *, int);
    static void (*end)(void *);
    static int looked;
    if (!looked) {
      void *h = dlopen("/usr/lib/libresolv.9.dylib", RTLD_LAZY);
      looked = 1;
      if (h) { *(void **)&init = dlsym(h, "res_9_ninit"); *(void **)&servers = dlsym(h, "res_9_getservers"); *(void **)&end = dlsym(h, "res_9_ndestroy"); }
    }
    void *res = init && servers ? calloc(1, 8192) : NULL;      /* struct __res_state is far smaller */
    if (res && !init(res)) {
      Server list[8];
      int n = servers(res, list, 8);
      for (int i = 0; i < n && i < 8; i++) {
        char text[INET6_ADDRSTRLEN] = "";
        if (list[i].in.sin_family == AF_INET) inet_ntop(AF_INET, &list[i].in.sin_addr, text, sizeof text); else if (list[i].in.sin_family == AF_INET6) inet_ntop(AF_INET6, &list[i].in6.sin6_addr, text, sizeof text);
        if (text[0]) JSObjectSetPropertyAtIndex(ctx, out, at++, string(ctx, text), NULL);
      }
      if (end) end(res);
    }
    free(res);
  }
#endif
  return out;
}
NATIVE(n_errname) {
  STATE;
  static const struct { int e; const char *name; } names[] = {
#define E(x) {x, #x},
    E(EPERM) E(ENOENT) E(EINTR) E(EIO) E(EBADF) E(EAGAIN) E(ENOMEM) E(EACCES) E(EFAULT) E(EBUSY) E(EEXIST) E(EINVAL) E(ENFILE) E(EMFILE) E(ENOSPC) E(EPIPE) E(ENAMETOOLONG) E(ENOTSUP) E(ETIMEDOUT) E(ECONNREFUSED) E(ECONNRESET)
    E(ECONNABORTED) E(EADDRINUSE) E(EADDRNOTAVAIL) E(ENOTCONN) E(EISCONN) E(ENETUNREACH) E(ENETDOWN) E(EHOSTUNREACH) E(EHOSTDOWN) E(EALREADY) E(EINPROGRESS) E(ENOTSOCK) E(EMSGSIZE) E(EAFNOSUPPORT) E(EPROTONOSUPPORT) E(EPROTOTYPE)
    E(ENOPROTOOPT) E(EDESTADDRREQ) E(ENOBUFS) E(ESHUTDOWN) E(ENOTDIR) E(EISDIR) E(ELOOP) E(EPROTO)
#undef E
  };
  int e = (int)num(ctx, count, args, 0, 0);
  for (size_t i = 0; i < sizeof names / sizeof *names; i++) if (names[i].e == e) return string(ctx, names[i].name);
  char text[32];
  snprintf(text, sizeof text, "E%d", e);
  return string(ctx, text);
}

/* ---- one per context */
static void *classes[32];
void moc_jsnet_host(Ctx ctx, Obj host) {
  static const struct { const char *name; CallFn fn; } fns[] = {
    {"socket", n_socket}, {"connect", n_connect}, {"bind", n_bind}, {"listen", n_listen}, {"accept", n_accept}, {"read", n_read}, {"write", n_write}, {"recvfrom", n_recvfrom}, {"sendto", n_sendto}, {"error", n_error},
    {"shutdown", n_shutdown}, {"close", n_close}, {"adopt", n_adopt}, {"name", n_name}, {"option", n_option}, {"watch", n_watch}, {"poll", n_poll}, {"lookup", n_lookup}, {"result", n_result}, {"servers", n_servers}, {"errname", n_errname}};
  State *st = calloc(1, sizeof *st);
  if (!st) return;
  st->ctx = ctx;
  pthread_mutex_lock(&mu);
  st->next = states; states = st;
  pthread_mutex_unlock(&mu);
  Obj net = JSObjectMake(ctx, NULL, NULL);
  Str s = JSStringCreateWithUTF8CString("net");
  JSObjectSetProperty(ctx, host, s, net, 0, NULL);
  JSStringRelease(s);
  for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) {
    if (!classes[i]) { ClassDef def = {.name = fns[i].name, .call = fns[i].fn}; classes[i] = JSClassCreate(&def); }
    s = JSStringCreateWithUTF8CString(fns[i].name);
    JSObjectSetProperty(ctx, net, s, JSObjectMake(ctx, classes[i], st), 0, NULL);
    JSStringRelease(s);
  }
  static const struct { const char *name; int value; } errors[] = {{"EAGAIN", EAGAIN}, {"EWOULDBLOCK", EWOULDBLOCK}, {"EINPROGRESS", EINPROGRESS}, {"ECONNRESET", ECONNRESET}, {"EPIPE", EPIPE}, {"ENOTCONN", ENOTCONN}, {"EADDRINUSE", EADDRINUSE},
    {"ECONNREFUSED", ECONNREFUSED}, {"ETIMEDOUT", ETIMEDOUT}, {"EINVAL", EINVAL}, {"EBADF", EBADF}, {"EMSGSIZE", EMSGSIZE}, {"ECONNABORTED", ECONNABORTED}, {"EMFILE", EMFILE}, {"ENFILE", ENFILE}, {"EISCONN", EISCONN}};
  for (size_t i = 0; i < sizeof errors / sizeof *errors; i++) { s = JSStringCreateWithUTF8CString(errors[i].name); JSObjectSetProperty(ctx, net, s, number(ctx, errors[i].value), 0, NULL); JSStringRelease(s); }
  if (moc_jstls_host) moc_jstls_host(ctx, net, st);
}
void *moc_jsnet_tls(void *state, void *set, int replace);
void *moc_jsnet_tls(void *state, void *set, int replace) { State *st = state; if (replace) st->tls = set; return st->tls; }      /* ffi_jstls.c keeps its sessions of this context here */
int moc_jsnet_owned(void *state, int fd);
int moc_jsnet_owned(void *state, int fd) { return owned(state, fd); }
void moc_jsnet_release(Ctx ctx) {
  State *st = NULL;
  pthread_mutex_lock(&mu);
  for (State **p = &states; *p; p = &(*p)->next) if ((*p)->ctx == ctx) { st = *p; *p = st->next; break; }
  if (st) {
    for (int i = 0; i < st->count; i++) if (st->events[i]) { watched--; generation++; }
    for (Job *j = st->jobs, *n; j; j = n) { n = j->next; j->pipe[0] = -1; if (j->done) job_free(j); else j->gone = 1; }      /* its read end is closed below with the other descriptors */
  }
  pthread_mutex_unlock(&mu);
  if (!st) return;
  if (st->tls && moc_jstls_release) moc_jstls_release(st);
  for (int i = 0; i < st->count; i++) close(st->fds[i]);
  free(st->fds); free(st->events); free(st);
  poke();
}
