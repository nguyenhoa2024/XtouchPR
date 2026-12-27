/* TLS by the OpenSSL 1.1.1w of the app (third_party/lua-openssl/src/moc_tls.c, target MocOpenSSL) for what the bundled mbedTLS 3.6 no longer has: TLS 1.0 and 1.1, old curves. No header of OpenSSL is needed here.
   lcurl (third_party/curl/lib/vtls/mbedtls.c), ssl (third_party/luasec/luasec_mbedtls.c) and http.download (iOS/HttpFile.c) start with mbedTLS as before. Only when the first answer of the server says that it
   does not speak TLS 1.2 or 1.3 (moc_otls_refused), or when the script asks for an old version, do they connect with this. That connection offers every version the script allows, so the best common one is taken and a
   forged answer cannot push a good server down. Certificates are judged by the caller with the same mbedTLS code as before, inside the handshake; OpenSSL's own verdict is not used.
   All functions are weak: builds without OpenSSL ask MOC_OTLS first. */
#ifndef MOC_OLDTLS_H
#define MOC_OLDTLS_H
#include <stddef.h>
#include <string.h>
#ifndef MOC_OTLS_API
#define MOC_OTLS_API extern __attribute__((weak))
#endif
typedef struct moc_otls moc_otls;
enum { MOC_TLS10 = 1, MOC_TLS11 = 2, MOC_TLS12 = 4, MOC_TLS13 = 8, MOC_TLS_OLD = 3 };                 /* sets of versions */
enum { MOC_OTLS_END = 0, MOC_OTLS_READ = -1, MOC_OTLS_WRITE = -2, MOC_OTLS_BAD = -3, MOC_OTLS_CUT = -4 };     /* end of the data; wait until readable, writable; error: moc_otls_why; the other side hung up without a word */
enum { MOC_OTLS_USE_SIGN = 1, MOC_OTLS_USE_ENCRYPT = 2 };                       /* what the key of the certificate has to do in this handshake */
typedef struct {
    int server, versions, ask, demand;                                       /* a server: ask for a certificate, refuse a client without one */
    const char *ciphers, *suites, *curves, *name;                            /* words of OpenSSL; suites: TLS 1.3; name: server name to send. NULL = default */
    const unsigned char *alpn; size_t alpn_len;                              /* wire format */
    void *io;                                                                /* first argument of the functions */
    long (*send)(void *io, const void *b, size_t n);                         /* > 0; MOC_OTLS_WRITE; MOC_OTLS_BAD */
    long (*recv)(void *io, void *b, size_t n);                               /* > 0; 0 = end; MOC_OTLS_READ; MOC_OTLS_BAD */
    int (*verify)(void *io, const unsigned char *const *der, const size_t *len, int n, int use);      /* the chain, the peer's own first: 1 = go on */
    int (*named)(void *io, moc_otls *o, const char *name);                   /* a server: the name the client asks for; 0 = refuse. May be NULL */
} moc_otls_conf;
MOC_OTLS_API moc_otls *moc_otls_new(const moc_otls_conf *c, char *why, size_t cap);
MOC_OTLS_API int moc_otls_identity(moc_otls *o, const unsigned char *const *der, const size_t *len, int n, const unsigned char *key, size_t key_len);      /* own certificate, its chain, private key (DER). 1 = taken */
MOC_OTLS_API void moc_otls_forget(moc_otls *o);                              /* no own certificates */
MOC_OTLS_API int moc_otls_handshake(moc_otls *o);                            /* 1 = done. A client that got no certificate is refused */
MOC_OTLS_API int moc_otls_read(moc_otls *o, void *b, size_t n);
MOC_OTLS_API int moc_otls_write(moc_otls *o, const void *b, size_t n);
MOC_OTLS_API int moc_otls_bye(moc_otls *o);                                  /* close_notify: 1 = sent */
MOC_OTLS_API size_t moc_otls_pending(moc_otls *o);
MOC_OTLS_API const char *moc_otls_why(moc_otls *o);
MOC_OTLS_API void moc_otls_free(moc_otls *o);
MOC_OTLS_API const char *moc_otls_version(moc_otls *o);                      /* "TLSv1", "TLSv1.1" … */
MOC_OTLS_API const char *moc_otls_cipher(moc_otls *o, char *text, size_t cap, int *bits, int *all);     /* name; text: SSL_CIPHER_description */
MOC_OTLS_API size_t moc_otls_alpn(moc_otls *o, const unsigned char **p);
MOC_OTLS_API size_t moc_otls_finished(moc_otls *o, int peer, void *b, size_t cap);
MOC_OTLS_API int moc_otls_export(moc_otls *o, void *b, size_t n, const char *label, size_t label_len, const void *x, size_t xn, int has_x);
MOC_OTLS_API size_t moc_otls_cert(moc_otls *o, unsigned char **der);         /* the peer's certificate, also of a resumed session; moc_otls_drop */
MOC_OTLS_API size_t moc_otls_session(moc_otls *o, unsigned char **der);      /* moc_otls_drop */
MOC_OTLS_API int moc_otls_resume(moc_otls *o, const unsigned char *der, size_t n);
MOC_OTLS_API void moc_otls_drop(void *p, size_t n);
MOC_OTLS_API int moc_otls_knows_ciphers(const char *list, int tls13);
MOC_OTLS_API int moc_otls_knows_curves(const char *list);
MOC_OTLS_API int moc_otls_knows_curve(const char *name);                     /* a named curve of OpenSSL, also one that TLS cannot use */
#define MOC_OTLS (moc_otls_new != NULL)

/* The first bytes that came from the other side. */
typedef struct { unsigned char b[11]; unsigned char n; } moc_otls_first;
static inline void moc_otls_note(moc_otls_first *f, const void *p, size_t n) { size_t k = sizeof f->b - f->n; if (n < k) k = n; if (k) { memcpy(f->b + f->n, p, k); f->n = (unsigned char)(f->n + k); } }
/* Asked after a failed handshake. Can another one with these versions go better? Only when the first record of the server is a ServerHello with one of them that is older than TLS 1.2, or the alert "protocol_version" although
   TLS 1.2 and 1.3 were offered: a client with less than that also gets the alert from a server that is good but does not fit, and then the error of mbedTLS stays. */
static inline int moc_otls_refused(const moc_otls_first *f, int versions) {
    const unsigned char *b = f->b; if (f->n < 7 || b[1] != 3) return 0;
    if (b[0] == 21) return versions & MOC_TLS_OLD && versions & MOC_TLS12 && versions & MOC_TLS13 && b[3] == 0 && b[4] == 2 && b[5] == 2 && b[6] == 70;
    return b[0] == 22 && f->n == 11 && b[5] == 2 && b[9] == 3 && versions & (b[10] == 1 ? MOC_TLS10 : b[10] == 2 ? MOC_TLS11 : 0);
}
/* A server: is this a ClientHello of a client that has nothing newer than TLS 1.1? */
static inline int moc_otls_old_hello(const unsigned char *b, size_t n) { return n >= 11 && b[0] == 22 && b[1] == 3 && b[5] == 1 && b[9] == 3 && b[10] < 3; }
#endif
