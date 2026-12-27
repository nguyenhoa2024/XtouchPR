/* Lua/oldtls.h on OpenSSL 1.1.1. Ours, not a part of lua-openssl; it is here because this target has the headers of OpenSSL. */
#include <limits.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <openssl/dh.h>
#include <openssl/ec.h>
#include <openssl/err.h>
#include <openssl/objects.h>
#include <openssl/ssl.h>
#include <openssl/x509.h>
#define MOC_OTLS_API extern
#include "oldtls.h"

struct moc_otls { SSL_CTX *ctx; SSL *ssl; moc_otls_conf c; unsigned char *alpn; int down; char why[256]; };
static BIO_METHOD *method; static int slot = -1; static pthread_once_t once = PTHREAD_ONCE_INIT;

static int bio_write(BIO *b, const char *d, int n) {
    moc_otls *o = BIO_get_data(b); BIO_clear_retry_flags(b); if (!o || n <= 0) return 0;
    long r = o->c.send(o->c.io, d, (size_t)n); if (r > 0) return (int)r;
    if (r == MOC_OTLS_WRITE) BIO_set_retry_write(b);
    return -1;
}
static int bio_read(BIO *b, char *d, int n) {
    moc_otls *o = BIO_get_data(b); BIO_clear_retry_flags(b); if (!o || n <= 0) return 0;
    long r = o->c.recv(o->c.io, d, (size_t)n); if (r > 0) return (int)r;
    if (r == MOC_OTLS_READ) BIO_set_retry_read(b);
    return r ? -1 : 0;
}
static long bio_ctrl(BIO *b, int cmd, long n, void *p) { (void)b; (void)n; (void)p; return cmd == BIO_CTRL_FLUSH; }
static void start(void) {
    if (!OPENSSL_init_ssl(OPENSSL_INIT_LOAD_SSL_STRINGS | OPENSSL_INIT_LOAD_CRYPTO_STRINGS | OPENSSL_INIT_NO_ATEXIT, NULL)) return;      /* as lua-openssl: no clean-up at exit, other threads may be at work */
    BIO_METHOD *m = BIO_meth_new(BIO_get_new_index() | BIO_TYPE_SOURCE_SINK, "moc"); if (!m) return;
    if (BIO_meth_set_write(m, bio_write) && BIO_meth_set_read(m, bio_read) && BIO_meth_set_ctrl(m, bio_ctrl) && (slot = SSL_get_ex_new_index(0, NULL, NULL, NULL, NULL)) >= 0) method = m; else BIO_meth_free(m);
}
static int ready(void) { pthread_once(&once, start); ERR_clear_error(); return method != NULL; }
static void reason(char *b, size_t cap) {
    unsigned long e = ERR_get_error(); const char *s = e ? ERR_reason_error_string(e) : NULL;
    if (s) snprintf(b, cap, "%s", s); else if (e) ERR_error_string_n(e, b, cap); else snprintf(b, cap, "%s", "TLS error");
    ERR_clear_error();
}

static int verify(X509_STORE_CTX *s, void *p) {
    SSL *ssl = X509_STORE_CTX_get_ex_data(s, SSL_get_ex_data_X509_STORE_CTX_idx()); moc_otls *o = ssl ? SSL_get_ex_data(ssl, slot) : NULL; (void)p;
    STACK_OF(X509) *all = X509_STORE_CTX_get0_untrusted(s); unsigned char *der[16]; size_t len[16]; int n = 0, r = 0, count = sk_X509_num(all), use = MOC_OTLS_USE_SIGN;
    if (o && count > 0 && count <= 16) {
        for (; n < count; n++) { der[n] = NULL; int k = i2d_X509(sk_X509_value(all, n), &der[n]); if (k <= 0) break; len[n] = (size_t)k; }
        const SSL_CIPHER *c = SSL_get_pending_cipher(ssl); int kx = c ? SSL_CIPHER_get_kx_nid(c) : NID_undef;
        if (!o->c.server && kx == NID_kx_rsa) use = MOC_OTLS_USE_ENCRYPT;
        if (n == count) r = o->c.verify(o->c.io, (const unsigned char *const *)der, len, n, use);
        while (n) OPENSSL_free(der[--n]);
    }
    X509_STORE_CTX_set_error(s, r ? X509_V_OK : X509_V_ERR_CERT_UNTRUSTED); return r;
}
static int choose(SSL *ssl, const unsigned char **out, unsigned char *n, const unsigned char *in, unsigned int in_len, void *p) {
    moc_otls *o = p; unsigned char *hit = NULL; (void)ssl;
    if (SSL_select_next_proto(&hit, n, o->alpn, (unsigned int)o->c.alpn_len, in, in_len) != OPENSSL_NPN_NEGOTIATED) return SSL_TLSEXT_ERR_NOACK;
    *out = hit; return SSL_TLSEXT_ERR_OK;
}
static int named(SSL *ssl, int *alert, void *p) {
    moc_otls *o = p; const char *n = SSL_get_servername(ssl, TLSEXT_NAMETYPE_host_name); if (!n || !o->c.named) return SSL_TLSEXT_ERR_NOACK;
    if (o->c.named(o->c.io, o, n)) return SSL_TLSEXT_ERR_OK;
    *alert = SSL_AD_UNRECOGNIZED_NAME; return SSL_TLSEXT_ERR_ALERT_FATAL;
}
moc_otls *moc_otls_new(const moc_otls_conf *c, char *why, size_t cap) {
    snprintf(why, cap, "%s", "out of memory"); if (!ready()) return NULL;
    moc_otls *o = calloc(1, sizeof *o); if (!o) return NULL;
    o->c = *c; o->c.ciphers = o->c.suites = o->c.curves = o->c.name = NULL; o->c.alpn = NULL;                                      /* only read here */
    static const struct { int v; long off; } V[] = {{MOC_TLS10, SSL_OP_NO_TLSv1}, {MOC_TLS11, SSL_OP_NO_TLSv1_1}, {MOC_TLS12, SSL_OP_NO_TLSv1_2}, {MOC_TLS13, SSL_OP_NO_TLSv1_3}};
    if (!(o->ctx = SSL_CTX_new(c->server ? TLS_server_method() : TLS_client_method()))) goto bad;
    unsigned long off = (SSL_OP_ALL & ~SSL_OP_DONT_INSERT_EMPTY_FRAGMENTS) | SSL_OP_NO_SSLv3 | SSL_OP_NO_COMPRESSION | (c->server ? SSL_OP_NO_RENEGOTIATION | SSL_OP_NO_TICKET : 0); for (int i = 0; i < 4; i++) if (!(c->versions & V[i].v)) off |= (unsigned long)V[i].off;
    SSL_CTX_set_options(o->ctx, off);                                       /* empty fragments stay: the answer to BEAST in TLS 1.0, as curl does it */
    SSL_CTX_set_min_proto_version(o->ctx, 0); SSL_CTX_set_max_proto_version(o->ctx, 0); SSL_CTX_set_session_cache_mode(o->ctx, SSL_SESS_CACHE_OFF);
    SSL_CTX_set_mode(o->ctx, SSL_MODE_ENABLE_PARTIAL_WRITE | SSL_MODE_ACCEPT_MOVING_WRITE_BUFFER | SSL_MODE_RELEASE_BUFFERS);
    if (c->ciphers && !SSL_CTX_set_cipher_list(o->ctx, c->ciphers)) goto bad;
    if (c->suites && !SSL_CTX_set_ciphersuites(o->ctx, c->suites)) goto bad;
    if (c->curves && !SSL_CTX_set1_curves_list(o->ctx, c->curves)) goto bad;
    SSL_CTX_set_cert_verify_callback(o->ctx, verify, NULL);
    SSL_CTX_set_verify(o->ctx, !c->server || c->ask ? SSL_VERIFY_PEER | (c->demand ? SSL_VERIFY_FAIL_IF_NO_PEER_CERT : 0) : SSL_VERIFY_NONE, NULL);
    if (c->alpn_len) {
        if (!(o->alpn = malloc(c->alpn_len))) goto bad;
        memcpy(o->alpn, c->alpn, c->alpn_len); if (c->server) SSL_CTX_set_alpn_select_cb(o->ctx, choose, o); else if (SSL_CTX_set_alpn_protos(o->ctx, o->alpn, (unsigned int)c->alpn_len)) goto bad;
    }
    if (c->server) { SSL_CTX_set_dh_auto(o->ctx, 1); SSL_CTX_set_tlsext_servername_callback(o->ctx, named); SSL_CTX_set_tlsext_servername_arg(o->ctx, o); }
    if (!(o->ssl = SSL_new(o->ctx)) || !SSL_set_ex_data(o->ssl, slot, o)) goto bad;
    if (c->name && !SSL_set_tlsext_host_name(o->ssl, c->name)) goto bad;
    BIO *b = BIO_new(method); if (!b) goto bad;
    BIO_set_data(b, o); BIO_set_init(b, 1); SSL_set_bio(o->ssl, b, b); if (c->server) SSL_set_accept_state(o->ssl); else SSL_set_connect_state(o->ssl);
    return o;
bad:
    reason(why, cap); moc_otls_free(o); return NULL;
}
void moc_otls_free(moc_otls *o) { if (o) { SSL_free(o->ssl); SSL_CTX_free(o->ctx); free(o->alpn); free(o); } }
int moc_otls_identity(moc_otls *o, const unsigned char *const *der, const size_t *len, int n, const unsigned char *key, size_t key_len) {
    ERR_clear_error(); EVP_PKEY *k = d2i_AutoPrivateKey(NULL, &key, (long)key_len); int ok = k != NULL && n > 0;
    for (int i = 0; ok && i < n; i++) { const unsigned char *p = der[i]; X509 *x = d2i_X509(NULL, &p, (long)len[i]); ok = x && (i ? SSL_add1_chain_cert(o->ssl, x) : SSL_use_certificate(o->ssl, x) == 1 && SSL_clear_chain_certs(o->ssl)) == 1; X509_free(x); }      /* the chain belongs to the certificate set last */
    ok = ok && SSL_use_PrivateKey(o->ssl, k) == 1; EVP_PKEY_free(k); if (!ok) reason(o->why, sizeof o->why);
    return ok;
}
void moc_otls_forget(moc_otls *o) { SSL_certs_clear(o->ssl); }
static int result(moc_otls *o, int r) {
    int e = SSL_get_error(o->ssl, r);
    if (e == SSL_ERROR_ZERO_RETURN) return MOC_OTLS_END;
    if (e == SSL_ERROR_WANT_READ) return MOC_OTLS_READ;
    if (e == SSL_ERROR_WANT_WRITE) return MOC_OTLS_WRITE;
    if (e == SSL_ERROR_SYSCALL && !r && !ERR_peek_error()) return MOC_OTLS_CUT;
    o->down = 1; reason(o->why, sizeof o->why); return MOC_OTLS_BAD;
}
int moc_otls_handshake(moc_otls *o) {
    ERR_clear_error(); int r = SSL_do_handshake(o->ssl); if (r != 1) { r = result(o, r); return r == MOC_OTLS_END ? MOC_OTLS_CUT : r; }
    if (!o->c.server) { X509 *x = SSL_get_peer_certificate(o->ssl); if (!x) { o->down = 1; snprintf(o->why, sizeof o->why, "%s", "no certificate"); return MOC_OTLS_BAD; } X509_free(x); }      /* cipher suites without authentication */
    return 1;
}
static int room(size_t n) { return n > INT_MAX ? INT_MAX : (int)n; }
int moc_otls_read(moc_otls *o, void *b, size_t n) { if (o->down) return MOC_OTLS_BAD; ERR_clear_error(); int r = SSL_read(o->ssl, b, room(n)); return r > 0 ? r : result(o, r); }
int moc_otls_write(moc_otls *o, const void *b, size_t n) { if (o->down) return MOC_OTLS_BAD; if (!n) return 0; ERR_clear_error(); int r = SSL_write(o->ssl, b, room(n)); return r > 0 ? r : result(o, r); }
int moc_otls_bye(moc_otls *o) { if (o->down || !SSL_is_init_finished(o->ssl)) return MOC_OTLS_BAD; ERR_clear_error(); int r = SSL_shutdown(o->ssl); return r >= 0 ? 1 : result(o, r); }
size_t moc_otls_pending(moc_otls *o) { return (size_t)SSL_pending(o->ssl); }
const char *moc_otls_why(moc_otls *o) { return o->why; }
const char *moc_otls_version(moc_otls *o) { return SSL_get_version(o->ssl); }
const char *moc_otls_cipher(moc_otls *o, char *text, size_t cap, int *bits, int *all) {
    const SSL_CIPHER *c = SSL_get_current_cipher(o->ssl); if (!c) return NULL;
    char b[256]; int a = 0, n = SSL_CIPHER_get_bits(c, &a); if (bits) *bits = n;
    if (all) *all = a;
    if (text) snprintf(text, cap, "%s", SSL_CIPHER_description(c, b, sizeof b) ? b : "");
    return SSL_CIPHER_get_name(c);
}
size_t moc_otls_alpn(moc_otls *o, const unsigned char **p) { unsigned int n = 0; SSL_get0_alpn_selected(o->ssl, p, &n); return n; }
size_t moc_otls_finished(moc_otls *o, int peer, void *b, size_t cap) { size_t n = peer ? SSL_get_peer_finished(o->ssl, b, cap) : SSL_get_finished(o->ssl, b, cap); return n < cap ? n : cap; }
int moc_otls_export(moc_otls *o, void *b, size_t n, const char *label, size_t label_len, const void *x, size_t xn, int has_x) { ERR_clear_error(); return SSL_export_keying_material(o->ssl, b, n, label, label_len, x, xn, has_x) == 1; }
size_t moc_otls_cert(moc_otls *o, unsigned char **der) { *der = NULL; X509 *x = SSL_get_peer_certificate(o->ssl); int n = x ? i2d_X509(x, der) : 0; X509_free(x); return n > 0 ? (size_t)n : 0; }
size_t moc_otls_session(moc_otls *o, unsigned char **der) { *der = NULL; SSL_SESSION *s = SSL_get1_session(o->ssl); int n = s && SSL_SESSION_is_resumable(s) ? i2d_SSL_SESSION(s, der) : 0; SSL_SESSION_free(s); return n > 0 ? (size_t)n : 0; }
int moc_otls_resume(moc_otls *o, const unsigned char *der, size_t n) { ERR_clear_error(); SSL_SESSION *s = d2i_SSL_SESSION(NULL, &der, (long)n); int r = s && SSL_set_session(o->ssl, s) == 1; SSL_SESSION_free(s); ERR_clear_error(); return r; }
void moc_otls_drop(void *p, size_t n) { OPENSSL_clear_free(p, n); }

static int known(const char *list, int kind) {
    if (!ready()) return 0;
    SSL_CTX *c = SSL_CTX_new(TLS_method()); int r = c && (kind == 0 ? SSL_CTX_set_cipher_list(c, list) : kind == 1 ? SSL_CTX_set_ciphersuites(c, list) : SSL_CTX_set1_curves_list(c, list)) == 1; SSL_CTX_free(c); ERR_clear_error(); return r;
}
int moc_otls_knows_ciphers(const char *list, int tls13) { return known(list, tls13 != 0); }
int moc_otls_knows_curves(const char *list) { return known(list, 2); }
int moc_otls_knows_curve(const char *name) {
    int nid = EC_curve_nist2nid(name); if (nid == NID_undef) nid = OBJ_sn2nid(name);
    if (nid == NID_undef) return 0;
    if (nid == NID_X25519 || nid == NID_X448) return 1;
    size_t n = EC_get_builtin_curves(NULL, 0); EC_builtin_curve *l = calloc(n, sizeof *l); int hit = 0; if (l) { EC_get_builtin_curves(l, n); for (size_t i = 0; i < n && !hit; i++) hit = l[i].nid == nid; free(l); } return hit;
}
