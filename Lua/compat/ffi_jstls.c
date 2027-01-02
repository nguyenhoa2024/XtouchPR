/* ffi_jstls.c: TLS for the sockets of the jscore runtime (require('tls'), https) through the vendored mbedTLS 3.6 (TLS 1.2 and 1.3), over the non-blocking descriptors of ffi_jsnet.c.
   Compiled only where the mbedTLS headers are on the include path (the app, tests/jsnet-tls.sh); elsewhere host.net has no tls functions and require('tls') says so. Added to host.net:
     tlsNew(fd, {server, servername, alpn: [..], ca, cert, key, passphrase, requestCert, minVersion, maxVersion}) -> id, or the reason as text
     tlsHandshake(id) -> 0 done | -1 wants to read | -2 wants to write | text      tlsRead(id, bytes) -> n | 0 the other side closed | -1 | -2 | text      tlsWrite(id, bytes, offset, length) -> n | -1 | -2 | text
     tlsShutdown(id) -> 0 | -1 | -2      tlsFree(id)      tlsInfo(id) -> [protocol, cipher, ALPN protocol, verify flags, certificates of the other side]
     tlsVerify(id, host, system) -> "" trusted, or Node's code ("DEPTH_ZERO_SELF_SIGNED_CERT"); system: ask the trust store of the system (moc_curl_trust: SecTrust on iOS) and not the given CA
     tlsPeer(id, index) -> [subject, issuer, valid from, valid to, serial, SHA-1, SHA-256, alternative names, DER as hex, is a CA]      tlsCiphers() -> [name, ...]      tlsPending(id) -> true: read again, bytes are waiting inside */
#if defined(__has_include)
#if __has_include("mbedtls/ssl.h")
#define MOC_JSTLS 1
#endif
#endif
#ifdef MOC_JSTLS
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif
#include "ffi_jscore.h"
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <pthread.h>
#include "mbedtls/ssl.h"
#include "tlsflight.h"
#include "mbedtls/entropy.h"
#include "mbedtls/ctr_drbg.h"
#include "mbedtls/error.h"
#include "mbedtls/pk.h"
#include "mbedtls/x509_crt.h"
#include "mbedtls/sha256.h"
#include "mbedtls/sha1.h"
#include "psa/crypto.h"
#ifndef MBEDTLS_ERR_NET_CONN_RESET                                       /* net_sockets.h: the network layer of the library is not compiled, its codes are used all the same */
#define MBEDTLS_ERR_NET_RECV_FAILED -0x004C
#define MBEDTLS_ERR_NET_SEND_FAILED -0x004E
#define MBEDTLS_ERR_NET_CONN_RESET -0x0050
#endif

void moc_jstls_host(Ctx ctx, Obj net, void *state);
void moc_jstls_release(void *state);
extern void *moc_jsnet_tls(void *state, void *set, int replace);
extern int moc_jsnet_owned(void *state, int fd);
extern int moc_curl_trust(const unsigned char *const *der, const size_t *len, int n, const char *host, long long ms, char *why, size_t cap) __attribute__((weak));

typedef struct Session {
  int id, fd, server, has_ca, has_own, done; mbedtls_ssl_context ssl; mbedtls_ssl_config conf; mbedtls_x509_crt ca, own; mbedtls_pk_context key; char *alpn[17]; moc_flight flight; struct Session *next;
} Session;
static mbedtls_entropy_context entropy;
static mbedtls_ctr_drbg_context rng;
static int rng_ready, next_id;
static pthread_mutex_t rng_mu = PTHREAD_MUTEX_INITIALIZER;

#define NATIVE(name) static Val name(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception)
#define STATE void *st = JSObjectGetPrivate(function); (void)self; (void)exception; (void)count; (void)args; if (!st) return JSValueMakeUndefined(ctx)
static double num(Ctx ctx, size_t count, const Val args[], size_t i, double def) { return i < count && JSValueGetType(ctx, args[i]) == 3 ? JSValueToNumber(ctx, args[i], NULL) : def; }
static char *text_of(Ctx ctx, Val v, size_t *len) {
  if (!v || JSValueGetType(ctx, v) != 4) return NULL;
  Str s = JSValueToStringCopy(ctx, v, NULL);
  if (!s) return NULL;
  size_t n = JSStringGetMaximumUTF8CStringSize(s);
  char *p = malloc(n ? n : 1);
  if (p) { p[0] = 0; n = JSStringGetUTF8CString(s, p, n); if (len) *len = n ? n - 1 : 0; }
  JSStringRelease(s);
  return p;
}
static Val field(Ctx ctx, Val object, const char *name) {
  if (!object || JSValueGetType(ctx, object) != 5) return NULL;
  Str s = JSStringCreateWithUTF8CString(name);
  Val v = JSObjectGetProperty(ctx, (Obj)(uintptr_t)object, s, NULL);
  JSStringRelease(s);
  return v;
}
static Val number(Ctx ctx, double d) { return JSValueMakeNumber(ctx, d); }
static Val string(Ctx ctx, const char *p) { Str s = JSStringCreateWithUTF8CString(p ? p : ""); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
static Val reason(Ctx ctx, int e, const char *what) {
  char b[160], out[256];
  mbedtls_strerror(e, b, sizeof b);
  snprintf(out, sizeof out, "%s%s%s (-0x%04X)", what ? what : "", what ? ": " : "", b, (unsigned)-e);
  return string(ctx, out);
}
static unsigned char *bytes(Ctx ctx, size_t count, const Val args[], size_t i, size_t *size) {
  Val error = NULL;
  if (i >= count || JSValueGetType(ctx, args[i]) != 5 || !JSObjectGetTypedArrayBytesPtr || !JSObjectGetTypedArrayByteLength) return NULL;
  Obj o = (Obj)(uintptr_t)args[i];
  *size = JSObjectGetTypedArrayByteLength(ctx, o, &error);
  if (error) return NULL;
  unsigned char *p = JSObjectGetTypedArrayBytesPtr(ctx, o, &error);
  if (error || !p) return NULL;
  size_t offset = JSObjectGetTypedArrayByteOffset ? JSObjectGetTypedArrayByteOffset(ctx, o, &error) : 0;
  return error ? NULL : p + offset;
}
static Session *session(void *st, Ctx ctx, size_t count, const Val args[]) {
  int id = (int)num(ctx, count, args, 0, 0);
  for (Session *s = moc_jsnet_tls(st, NULL, 0); s; s = s->next) if (s->id == id) return s;
  return NULL;
}
static void session_free(Session *s) {
  mbedtls_ssl_free(&s->ssl); mbedtls_ssl_config_free(&s->conf); mbedtls_x509_crt_free(&s->ca); mbedtls_x509_crt_free(&s->own); mbedtls_pk_free(&s->key);
  for (int i = 0; i < 16; i++) free(s->alpn[i]);
  moc_flight_drop(&s->flight); free(s);
}
#if defined(MSG_NOSIGNAL)
#define SEND_FLAGS MSG_NOSIGNAL
#else
#define SEND_FLAGS 0
#endif
static int sock_send(void *p, const unsigned char *buf, size_t len) {
  Session *s = p;
  ssize_t n;
  do n = send(s->fd, buf, len, SEND_FLAGS); while (n < 0 && errno == EINTR);
  if (n >= 0) return (int)n;
  if (errno == EAGAIN || errno == EWOULDBLOCK) return MBEDTLS_ERR_SSL_WANT_WRITE;
  return errno == EPIPE || errno == ECONNRESET ? MBEDTLS_ERR_NET_CONN_RESET : MBEDTLS_ERR_NET_SEND_FAILED;
}
static int bio_send(void *p, const unsigned char *buf, size_t len) { return moc_flight_send(&((Session *)p)->flight, p, sock_send, buf, len); }
static int bio_recv(void *p, unsigned char *buf, size_t len) {
  Session *s = p;
  ssize_t n;
  int e = moc_flight_flush(&s->flight, s, sock_send);
  if (e) return e;
  do n = recv(s->fd, buf, len, 0); while (n < 0 && errno == EINTR);
  if (n >= 0) return (int)n;
  if (errno == EAGAIN || errno == EWOULDBLOCK) return MBEDTLS_ERR_SSL_WANT_READ;
  return errno == ECONNRESET ? MBEDTLS_ERR_NET_CONN_RESET : MBEDTLS_ERR_NET_RECV_FAILED;
}
static int version_of(const char *v, int def) { return !v ? def : !strcmp(v, "TLSv1.3") ? MBEDTLS_SSL_VERSION_TLS1_3 : !strcmp(v, "TLSv1.2") ? MBEDTLS_SSL_VERSION_TLS1_2 : 0; }

NATIVE(n_new) {
  STATE;
  int fd = (int)num(ctx, count, args, 0, -1), e = 0;
  Val o = count > 1 ? args[1] : NULL;
  if (!moc_jsnet_owned(st, fd)) return string(ctx, "not a socket of this context");
  pthread_mutex_lock(&rng_mu);
  if (!rng_ready) {
    mbedtls_entropy_init(&entropy); mbedtls_ctr_drbg_init(&rng);
    e = psa_crypto_init() == PSA_SUCCESS ? mbedtls_ctr_drbg_seed(&rng, mbedtls_entropy_func, &entropy, NULL, 0) : MBEDTLS_ERR_CTR_DRBG_ENTROPY_SOURCE_FAILED;
    if (!e) rng_ready = 1;
  }
  pthread_mutex_unlock(&rng_mu);
  if (e) return reason(ctx, e, "random numbers");
  Session *s = calloc(1, sizeof *s);
  if (!s) return string(ctx, "not enough memory");
  Val v;
  char *t;
  size_t n = 0;
  const char *what = NULL;
  s->fd = fd; s->server = (v = field(ctx, o, "server")) && JSValueToBoolean(ctx, v);
  mbedtls_ssl_init(&s->ssl); mbedtls_ssl_config_init(&s->conf); mbedtls_x509_crt_init(&s->ca); mbedtls_x509_crt_init(&s->own); mbedtls_pk_init(&s->key);
  e = mbedtls_ssl_config_defaults(&s->conf, s->server ? MBEDTLS_SSL_IS_SERVER : MBEDTLS_SSL_IS_CLIENT, MBEDTLS_SSL_TRANSPORT_STREAM, MBEDTLS_SSL_PRESET_DEFAULT);
  if (e) { what = "configuration"; goto fail; }
  mbedtls_ssl_conf_rng(&s->conf, mbedtls_ctr_drbg_random, &rng);
  {
    char *lo = text_of(ctx, field(ctx, o, "minVersion"), NULL), *hi = text_of(ctx, field(ctx, o, "maxVersion"), NULL);
    int min = version_of(lo, MBEDTLS_SSL_VERSION_TLS1_2), max = version_of(hi, MBEDTLS_SSL_VERSION_TLS1_3);
    if (lo && !min && (!strcmp(lo, "TLSv1") || !strcmp(lo, "TLSv1.1"))) min = MBEDTLS_SSL_VERSION_TLS1_2;      /* older ones are not in this library: the lowest it has */
    free(lo); free(hi);
    if (!min || !max || min > max) { session_free(s); return string(ctx, "this build has TLS 1.2 and 1.3 only"); }
    mbedtls_ssl_conf_min_tls_version(&s->conf, (mbedtls_ssl_protocol_version)min); mbedtls_ssl_conf_max_tls_version(&s->conf, (mbedtls_ssl_protocol_version)max);
  }
  if ((t = text_of(ctx, field(ctx, o, "ca"), &n))) {
    e = mbedtls_x509_crt_parse(&s->ca, (const unsigned char *)t, n + 1);
    free(t);
    if (e < 0) { what = "ca"; goto fail; }
    s->has_ca = 1;
  }
  mbedtls_ssl_conf_ca_chain(&s->conf, &s->ca, NULL);
  if ((t = text_of(ctx, field(ctx, o, "cert"), &n))) {
    e = mbedtls_x509_crt_parse(&s->own, (const unsigned char *)t, n + 1);
    free(t);
    if (e) { what = "cert"; goto fail; }
    char *k = text_of(ctx, field(ctx, o, "key"), &n), *pw = text_of(ctx, field(ctx, o, "passphrase"), NULL);
    e = k ? mbedtls_pk_parse_key(&s->key, (const unsigned char *)k, n + 1, (const unsigned char *)pw, pw ? strlen(pw) : 0, mbedtls_ctr_drbg_random, &rng) : MBEDTLS_ERR_PK_KEY_INVALID_FORMAT;
    if (k) { memset(k, 0, n); free(k); }
    free(pw);
    if (e) { what = "key"; goto fail; }
    if ((e = mbedtls_ssl_conf_own_cert(&s->conf, &s->own, &s->key))) { what = "key and certificate"; goto fail; }
    s->has_own = 1;
  } else if (s->server) { session_free(s); return string(ctx, "a server needs a certificate and its key"); }
  /* The certificate of the other side is looked at afterwards (tlsVerify): the handshake itself does not stop at it. A server asks for one only with requestCert. */
  mbedtls_ssl_conf_authmode(&s->conf, s->server && !((v = field(ctx, o, "requestCert")) && JSValueToBoolean(ctx, v)) ? MBEDTLS_SSL_VERIFY_NONE : MBEDTLS_SSL_VERIFY_OPTIONAL);
  if ((v = field(ctx, o, "alpn")) && JSValueIsArray(ctx, v)) {
    int k = 0;
    for (; k < 16; k++) { Val item = JSObjectGetPropertyAtIndex(ctx, (Obj)(uintptr_t)v, (unsigned)k, NULL); if (!(s->alpn[k] = text_of(ctx, item, NULL))) break; }
    if (k && (e = mbedtls_ssl_conf_alpn_protocols(&s->conf, (const char **)s->alpn))) { what = "ALPN"; goto fail; }
  }
  if ((e = mbedtls_ssl_setup(&s->ssl, &s->conf))) { what = "setup"; goto fail; }
  t = s->server ? NULL : text_of(ctx, field(ctx, o, "servername"), NULL);
  e = mbedtls_ssl_set_hostname(&s->ssl, t && *t ? t : NULL);
  free(t);
  if (e) { what = "servername"; goto fail; }
  mbedtls_ssl_set_bio(&s->ssl, s, bio_send, bio_recv, NULL);
  pthread_mutex_lock(&rng_mu); s->id = ++next_id; pthread_mutex_unlock(&rng_mu);
  s->next = moc_jsnet_tls(st, NULL, 0); moc_jsnet_tls(st, s, 1);
  return number(ctx, s->id);
fail:;
  Val r = reason(ctx, e, what);
  session_free(s);
  return r;
}
static Val want(Ctx ctx, int e, const char *what) {
  if (e == MBEDTLS_ERR_SSL_WANT_READ || e == MBEDTLS_ERR_SSL_RECEIVED_NEW_SESSION_TICKET || e == MBEDTLS_ERR_SSL_RECEIVED_EARLY_DATA) return number(ctx, -1);
  if (e == MBEDTLS_ERR_SSL_WANT_WRITE) return number(ctx, -2);
  if (e == MBEDTLS_ERR_NET_CONN_RESET) return string(ctx, "ECONNRESET");
  return reason(ctx, e, what);
}
NATIVE(n_handshake) {
  STATE;
  Session *s = session(st, ctx, count, args);
  if (!s) return string(ctx, "no such session");
  int e = moc_flight_handshake(&s->flight, &s->ssl, s, sock_send);
  if (!e) { s->done = 1; return number(ctx, 0); }
  return want(ctx, e, NULL);
}
NATIVE(n_read) {
  STATE;
  Session *s = session(st, ctx, count, args);
  size_t size = 0;
  unsigned char *p = bytes(ctx, count, args, 1, &size);
  if (!s || !p) return string(ctx, "no such session");
  int n = mbedtls_ssl_read(&s->ssl, p, size);
  if (n > 0) return number(ctx, n);
  if (n == 0 || n == MBEDTLS_ERR_SSL_PEER_CLOSE_NOTIFY) return number(ctx, 0);
  return want(ctx, n, NULL);
}
NATIVE(n_write) {
  STATE;
  Session *s = session(st, ctx, count, args);
  size_t size = 0;
  unsigned char *p = bytes(ctx, count, args, 1, &size);
  double offset = num(ctx, count, args, 2, 0), len = num(ctx, count, args, 3, (double)size);
  if (!s || !p || offset < 0 || len < 0 || offset + len > (double)size) return string(ctx, "no such session");
  if (len == 0) return number(ctx, 0);
  int n = mbedtls_ssl_write(&s->ssl, p + (size_t)offset, (size_t)len);
  if (n >= 0) return number(ctx, n);
  return want(ctx, n, NULL);
}
NATIVE(n_shutdown) {
  STATE;
  Session *s = session(st, ctx, count, args);
  if (!s) return number(ctx, 0);
  int e = mbedtls_ssl_close_notify(&s->ssl);
  return number(ctx, e == MBEDTLS_ERR_SSL_WANT_READ ? -1 : e == MBEDTLS_ERR_SSL_WANT_WRITE ? -2 : 0);
}
NATIVE(n_pending) {                                                      /* decrypted bytes wait inside the library: the descriptor will not tell */
  STATE;
  Session *s = session(st, ctx, count, args);
  return JSValueMakeBoolean(ctx, s && s->done && (mbedtls_ssl_get_bytes_avail(&s->ssl) > 0 || mbedtls_ssl_check_pending(&s->ssl)));
}
NATIVE(n_free) {
  STATE;
  int id = (int)num(ctx, count, args, 0, 0);
  Session *head = moc_jsnet_tls(st, NULL, 0);
  for (Session **p = &head; *p; p = &(*p)->next) if ((*p)->id == id) { Session *s = *p; *p = s->next; session_free(s); break; }
  moc_jsnet_tls(st, head, 1);
  return JSValueMakeUndefined(ctx);
}
NATIVE(n_info) {
  STATE;
  Session *s = session(st, ctx, count, args);
  if (!s) return JSValueMakeUndefined(ctx);
  int certs = 0;
  for (const mbedtls_x509_crt *c = mbedtls_ssl_get_peer_cert(&s->ssl); c && c->raw.p; c = c->next) certs++;
  const char *version = mbedtls_ssl_get_version(&s->ssl), *alpn = mbedtls_ssl_get_alpn_protocol(&s->ssl);
  Val v[5] = {string(ctx, version), string(ctx, mbedtls_ssl_get_ciphersuite(&s->ssl)), string(ctx, alpn), number(ctx, (double)mbedtls_ssl_get_verify_result(&s->ssl)), number(ctx, certs)};
  return JSObjectMakeArray(ctx, 5, v, NULL);
}
static int self_signed(const mbedtls_x509_crt *c) { return c->issuer_raw.len == c->subject_raw.len && !memcmp(c->issuer_raw.p, c->subject_raw.p, c->issuer_raw.len); }
NATIVE(n_verify) {
  STATE;
  Session *s = session(st, ctx, count, args);
  if (!s) return string(ctx, "UNABLE_TO_GET_ISSUER_CERT");
  const mbedtls_x509_crt *peer = mbedtls_ssl_get_peer_cert(&s->ssl);
  if (!peer || !peer->raw.p) return string(ctx, "UNABLE_TO_GET_ISSUER_CERT");
  char *host = count > 1 ? text_of(ctx, args[1], NULL) : NULL;
  int system = count > 2 && JSValueToBoolean(ctx, args[2]), n = 0;
  const char *code = "";
  uint32_t flags = 0;
  for (const mbedtls_x509_crt *c = peer; c && c->raw.p; c = c->next) n++;
  if (system) {
    const unsigned char *der[16];
    size_t len[16];
    char why[256] = "";
    int k = 0;
    for (const mbedtls_x509_crt *c = peer; c && c->raw.p && k < 16; c = c->next, k++) { der[k] = c->raw.p; len[k] = c->raw.len; }
    if (!moc_curl_trust) code = "UNABLE_TO_GET_ISSUER_CERT_LOCALLY";
    else if (moc_curl_trust(der, len, k, host && *host ? host : NULL, 10000, why, sizeof why) != 0) {
      /* The system says no without a code: the usual reasons are told apart with the library's own look at the chain. */
      mbedtls_x509_crt none;
      mbedtls_x509_crt_init(&none);
      mbedtls_x509_crt_verify((mbedtls_x509_crt *)(uintptr_t)peer, &none, NULL, host && *host ? host : NULL, &flags, NULL, NULL);
      mbedtls_x509_crt_free(&none);
      code = flags & MBEDTLS_X509_BADCERT_EXPIRED ? "CERT_HAS_EXPIRED" : flags & MBEDTLS_X509_BADCERT_FUTURE ? "CERT_NOT_YET_VALID" : flags & MBEDTLS_X509_BADCERT_CN_MISMATCH ? "ERR_TLS_CERT_ALTNAME_INVALID"
           : n == 1 && self_signed(peer) ? "DEPTH_ZERO_SELF_SIGNED_CERT" : n == 1 ? "UNABLE_TO_VERIFY_LEAF_SIGNATURE" : "SELF_SIGNED_CERT_IN_CHAIN";
      if (n > 1) { const mbedtls_x509_crt *last = peer; while (last->next && last->next->raw.p) last = last->next; if (!self_signed(last)) code = "UNABLE_TO_GET_ISSUER_CERT_LOCALLY"; }
    }
  } else {
    mbedtls_x509_crt_verify((mbedtls_x509_crt *)(uintptr_t)peer, &s->ca, NULL, host && *host ? host : NULL, &flags, NULL, NULL);
    if (flags & MBEDTLS_X509_BADCERT_NOT_TRUSTED) {
      const mbedtls_x509_crt *last = peer;
      while (last->next && last->next->raw.p) last = last->next;
      code = n == 1 && self_signed(peer) ? "DEPTH_ZERO_SELF_SIGNED_CERT" : n == 1 ? "UNABLE_TO_VERIFY_LEAF_SIGNATURE" : self_signed(last) ? "SELF_SIGNED_CERT_IN_CHAIN" : "UNABLE_TO_GET_ISSUER_CERT_LOCALLY";
    } else if (flags & MBEDTLS_X509_BADCERT_EXPIRED) code = "CERT_HAS_EXPIRED";
    else if (flags & MBEDTLS_X509_BADCERT_FUTURE) code = "CERT_NOT_YET_VALID";
    else if (flags & MBEDTLS_X509_BADCERT_REVOKED) code = "CERT_REVOKED";
    else if (flags & MBEDTLS_X509_BADCERT_CN_MISMATCH) code = "ERR_TLS_CERT_ALTNAME_INVALID";
    else if (flags) code = "CERT_UNTRUSTED";
  }
  free(host);
  return string(ctx, code);
}
static void hex(char *out, const unsigned char *p, size_t n) { static const char d[] = "0123456789ABCDEF"; for (size_t i = 0; i < n; i++) { out[2 * i] = d[p[i] >> 4]; out[2 * i + 1] = d[p[i] & 15]; } out[2 * n] = 0; }
NATIVE(n_peer) {
  STATE;
  Session *s = session(st, ctx, count, args);
  int index = (int)num(ctx, count, args, 1, 0);
  const mbedtls_x509_crt *c = s ? (index < 0 ? (s->has_own ? &s->own : NULL) : mbedtls_ssl_get_peer_cert(&s->ssl)) : NULL;
  for (int i = 0; c && i < index; i++) c = c->next;
  if (!c || !c->raw.p) return JSValueMakeUndefined(ctx);
  char subject[1024] = "", issuer[1024] = "", from[32], to[32], serial[2 * 64 + 1] = "", sha1[41] = "", sha256[65], san[4096] = "";
  unsigned char digest[32];
  mbedtls_x509_dn_gets(subject, sizeof subject, &c->subject); mbedtls_x509_dn_gets(issuer, sizeof issuer, &c->issuer);
  snprintf(from, sizeof from, "%04d%02d%02d%02d%02d%02d", c->valid_from.year, c->valid_from.mon, c->valid_from.day, c->valid_from.hour, c->valid_from.min, c->valid_from.sec);
  snprintf(to, sizeof to, "%04d%02d%02d%02d%02d%02d", c->valid_to.year, c->valid_to.mon, c->valid_to.day, c->valid_to.hour, c->valid_to.min, c->valid_to.sec);
  if (c->serial.len <= 64) hex(serial, c->serial.p, c->serial.len);
  mbedtls_sha256(c->raw.p, c->raw.len, digest, 0); hex(sha256, digest, 32);
#if defined(MBEDTLS_SHA1_C)
  { unsigned char d1[20]; mbedtls_sha1(c->raw.p, c->raw.len, d1); hex(sha1, d1, 20); }
#endif
  size_t at = 0;
  for (const mbedtls_x509_sequence *q = &c->subject_alt_names; q && q->buf.p; q = q->next) {
    mbedtls_x509_subject_alternative_name name;
    if (mbedtls_x509_parse_subject_alt_name(&q->buf, &name)) continue;
    int w = 0;
    if (name.type == MBEDTLS_X509_SAN_DNS_NAME) w = snprintf(san + at, sizeof san - at, "%sDNS:%.*s", at ? ", " : "", (int)name.san.unstructured_name.len, (const char *)name.san.unstructured_name.p);
    else if (name.type == MBEDTLS_X509_SAN_IP_ADDRESS && name.san.unstructured_name.len == 4) { const unsigned char *b = name.san.unstructured_name.p; w = snprintf(san + at, sizeof san - at, "%sIP Address:%u.%u.%u.%u", at ? ", " : "", b[0], b[1], b[2], b[3]); }
    else if (name.type == MBEDTLS_X509_SAN_IP_ADDRESS && name.san.unstructured_name.len == 16) {
      const unsigned char *b = name.san.unstructured_name.p;
      w = snprintf(san + at, sizeof san - at, "%sIP Address:%X:%X:%X:%X:%X:%X:%X:%X", at ? ", " : "", (b[0] << 8) | b[1], (b[2] << 8) | b[3], (b[4] << 8) | b[5], (b[6] << 8) | b[7], (b[8] << 8) | b[9], (b[10] << 8) | b[11], (b[12] << 8) | b[13], (b[14] << 8) | b[15]);
    } else if (name.type == MBEDTLS_X509_SAN_RFC822_NAME) w = snprintf(san + at, sizeof san - at, "%semail:%.*s", at ? ", " : "", (int)name.san.unstructured_name.len, (const char *)name.san.unstructured_name.p);
    else if (name.type == MBEDTLS_X509_SAN_UNIFORM_RESOURCE_IDENTIFIER) w = snprintf(san + at, sizeof san - at, "%sURI:%.*s", at ? ", " : "", (int)name.san.unstructured_name.len, (const char *)name.san.unstructured_name.p);
    mbedtls_x509_free_subject_alt_name(&name);
    if (w > 0 && at + (size_t)w < sizeof san) at += (size_t)w; else san[at] = 0;
  }
  char *der = malloc(2 * c->raw.len + 1);
  if (der) hex(der, c->raw.p, c->raw.len);
  Val v[10] = {string(ctx, subject), string(ctx, issuer), string(ctx, from), string(ctx, to), string(ctx, serial), string(ctx, sha1), string(ctx, sha256), string(ctx, san), string(ctx, der), JSValueMakeBoolean(ctx, c->MBEDTLS_PRIVATE(ca_istrue) != 0)};
  free(der);
  return JSObjectMakeArray(ctx, 10, v, NULL);
}
NATIVE(n_ciphers) {
  STATE;
  Obj out = JSObjectMakeArray(ctx, 0, NULL, NULL);
  unsigned at = 0;
  for (const int *p = mbedtls_ssl_list_ciphersuites(); p && *p; p++) { const char *name = mbedtls_ssl_get_ciphersuite_name(*p); if (name) JSObjectSetPropertyAtIndex(ctx, out, at++, string(ctx, name), NULL); }
  return out;
}
void moc_jstls_host(Ctx ctx, Obj net, void *state) {
  static const struct { const char *name; CallFn fn; } fns[] = {{"tlsNew", n_new}, {"tlsHandshake", n_handshake}, {"tlsRead", n_read}, {"tlsWrite", n_write}, {"tlsShutdown", n_shutdown}, {"tlsFree", n_free}, {"tlsInfo", n_info},
    {"tlsVerify", n_verify}, {"tlsPeer", n_peer}, {"tlsCiphers", n_ciphers}, {"tlsPending", n_pending}};
  static void *classes[16];
  for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) {
    if (!classes[i]) { ClassDef def = {.name = fns[i].name, .call = fns[i].fn}; classes[i] = JSClassCreate(&def); }
    Str s = JSStringCreateWithUTF8CString(fns[i].name);
    JSObjectSetProperty(ctx, net, s, JSObjectMake(ctx, classes[i], state), 0, NULL);
    JSStringRelease(s);
  }
}
void moc_jstls_release(void *state) {
  for (Session *s = moc_jsnet_tls(state, NULL, 0), *n; s; s = n) { n = s->next; session_free(s); }
  moc_jsnet_tls(state, NULL, 1);
}
#else
typedef int moc_jstls_not_compiled;                                      /* no mbedTLS headers here: ffi_jsnet.c finds no moc_jstls_host */
#endif
