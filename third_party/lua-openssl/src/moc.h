/* What XtouchPR adds to lua-openssl (xtouchpr.patch): Stop, the paths of the app, closed objects, names. Included at the end of private.h; the definitions below stand for the functions of OpenSSL in all of src/. */
#ifndef LOSSL_MOC_H
#define LOSSL_MOC_H
#include <openssl/dh.h>
#include <openssl/dsa.h>
#include <openssl/ssl.h>

/* stopping: != 0 while the script is being ended; check: raises that end. NULL, NULL after the script. */
void moc_lossl_set_host(int (*stopping)(void), int (*check)(lua_State *));

/* A closed object is a mistake of the script, not a NULL pointer for OpenSSL. TAKE_OBJECT: for close() and __gc, NULL when that has happened before. */
void *lossl_alive(lua_State *L, void *slot, int n);
void *lossl_take(void *slot);
#undef CHECK_OBJECT
#undef CHECK_GROUP
#define CHECK_OBJECT(n, type, name) (*(type **)lossl_alive(L, auxiliar_checkclass(L, name, n), n))
#define CHECK_GROUP(n, type, name)  (*(type **)lossl_alive(L, auxiliar_checkgroup(L, name, n), n))
#define TAKE_OBJECT(n, type, name)  ((type *)lossl_take(auxiliar_checkclass(L, name, n)))
#define TAKE_GROUP(n, type, name)   ((type *)lossl_take(auxiliar_checkgroup(L, name, n)))

/* Every function of the modules asks for Stop when it is done, also after a wait or a calculation that Stop has cut short. */
void lossl_setfuncs(lua_State *L, const luaL_Reg *l, int nup);
void lossl_newclass(lua_State *L, const char *classname, luaL_Reg *func);
#undef luaL_setfuncs
#undef auxiliar_newclass
#define luaL_setfuncs(L, l, nup)   lossl_setfuncs(L, l, nup)
#define auxiliar_newclass(L, n, f) lossl_newclass(L, n, f)

/* BIOs on sockets and descriptors: Stop ends connecting, resolving names, waiting for a connection, for data or for room; no SIGPIPE. */
void lossl_init(void); /* for every script */
int  lossl_known_object(const char *oid, const char *sn, const char *ln);
BIO *lossl_guard(BIO *bio);
SSL *lossl_guard_ssl(SSL *ssl);
int  lossl_bio_write(BIO *bio, const void *data, int len);
#define BIO_new(m)                (lossl_guard)((BIO_new)(m))
#define BIO_new_connect(h)        (lossl_guard)((BIO_new_connect)(h))
#define BIO_new_accept(p)         (lossl_guard)((BIO_new_accept)(p))
#define BIO_new_socket(s, c)      (lossl_guard)((BIO_new_socket)(s, c))
#define BIO_new_dgram(s, c)       (lossl_guard)((BIO_new_dgram)(s, c))
#define BIO_new_fd(s, c)          (lossl_guard)((BIO_new_fd)(s, c))
#define BIO_new_ssl_connect(x)    (lossl_guard)((BIO_new_ssl_connect)(x))
#define BIO_pop(b)                (lossl_guard)((BIO_pop)(b))
#define BIO_write(b, d, n)        lossl_bio_write(b, d, n)
#define BIO_puts(b, s)            lossl_bio_write(b, s, (int)strlen(s))
#define SSL_set_fd(s, fd)         ((SSL_set_fd)(s, fd) > 0 && lossl_guard_ssl(s) != NULL)
#define SSL_set_rfd(s, fd)        ((SSL_set_rfd)(s, fd) > 0 && lossl_guard_ssl(s) != NULL)
#define SSL_set_wfd(s, fd)        ((SSL_set_wfd)(s, fd) > 0 && lossl_guard_ssl(s) != NULL)

/* OpenSSL 1.1.1 follows NULL pointers when a context has no key, no digest or no private or public key yet, or when a cipher without authentication gets additional data. */
int lossl_cipher(EVP_CIPHER_CTX *c, int ret, const void *type, const void *key);
int lossl_keyed(EVP_CIPHER_CTX *c, const void *out);
int lossl_hashes(EVP_MD_CTX *c, int sign);
#define EVP_CipherInit_ex(c, t, e, k, v, d)  lossl_cipher(c, (EVP_CipherInit_ex)(c, t, e, k, v, d), t, k)
#define EVP_EncryptInit_ex(c, t, e, k, v)    lossl_cipher(c, (EVP_EncryptInit_ex)(c, t, e, k, v), t, k)
#define EVP_DecryptInit_ex(c, t, e, k, v)    lossl_cipher(c, (EVP_DecryptInit_ex)(c, t, e, k, v), t, k)
#define EVP_SealInit(c, t, ek, el, v, p, n)  lossl_cipher(c, (EVP_SealInit)(c, t, ek, el, v, p, n), t, "")
#define EVP_OpenInit(c, t, ek, el, v, p)     lossl_cipher(c, (EVP_OpenInit)(c, t, ek, el, v, p), t, "")
#define EVP_CipherUpdate(c, o, l, d, n)      (lossl_keyed(c, o) ? (EVP_CipherUpdate)(c, o, l, d, n) : 0)
#define EVP_EncryptUpdate(c, o, l, d, n)     (lossl_keyed(c, o) ? (EVP_EncryptUpdate)(c, o, l, d, n) : 0)
#define EVP_DecryptUpdate(c, o, l, d, n)     (lossl_keyed(c, o) ? (EVP_DecryptUpdate)(c, o, l, d, n) : 0)
#define EVP_CipherFinal_ex(c, o, l)          (lossl_keyed(c, o) ? (EVP_CipherFinal_ex)(c, o, l) : 0)
#define EVP_EncryptFinal_ex(c, o, l)         (lossl_keyed(c, o) ? (EVP_EncryptFinal_ex)(c, o, l) : 0)
#define EVP_DecryptFinal_ex(c, o, l)         (lossl_keyed(c, o) ? (EVP_DecryptFinal_ex)(c, o, l) : 0)
#define EVP_SealFinal(c, o, l)               (lossl_keyed(c, o) ? (EVP_SealFinal)(c, o, l) : 0)
#define EVP_OpenFinal(c, o, l)               (lossl_keyed(c, o) ? (EVP_OpenFinal)(c, o, l) : 0)
#define EVP_DigestUpdate(c, d, n)            (lossl_hashes(c, 0) ? (EVP_DigestUpdate)(c, d, n) : 0)
#define EVP_DigestFinal_ex(c, o, l)          (lossl_hashes(c, 0) ? (EVP_DigestFinal_ex)(c, o, l) : 0)
#define EVP_DigestSignFinal(c, o, l)         (lossl_hashes(c, 1) ? (EVP_DigestSignFinal)(c, o, l) : 0)
#define EVP_DigestVerifyFinal(c, o, l)       (lossl_hashes(c, 1) ? (EVP_DigestVerifyFinal)(c, o, l) : 0)
#define EVP_DigestSign(c, o, l, d, n)        (lossl_hashes(c, 1) ? (EVP_DigestSign)(c, o, l, d, n) : 0)
#define EVP_DigestVerify(c, s, l, d, n)      (lossl_hashes(c, 1) ? (EVP_DigestVerify)(c, s, l, d, n) : 0)

#define X509_set_pubkey(x, k)                ((k) ? (X509_set_pubkey)(x, k) : 0)
#define SSL_get_error(s, r)                  ((r) > 0 || (SSL_get_rbio(s) && SSL_get_wbio(s)) ? (SSL_get_error)(s, r) : SSL_ERROR_SSL)
#define X509_REQ_add1_attr(r, a)             ((a) ? (X509_REQ_add1_attr)(r, a) : 0)
#define X509_REQ_check_private_key(r, k)     (X509_REQ_get0_pubkey(r) ? (X509_REQ_check_private_key)(r, k) : 0)
#define BN_bn2hex(b)                         ((b) ? (BN_bn2hex)(b) : NULL)
#define BN_to_ASN1_INTEGER(b, a)             ((b) ? (BN_to_ASN1_INTEGER)(b, a) : NULL)
#ifndef OPENSSL_NO_CMS
#include <openssl/cms.h>
#define lossl_cms(c)           (OBJ_obj2nid(CMS_get0_type(c)) != NID_undef) /* cms.new() has no content yet */
#define CMS_final(c, i, d, f)  (lossl_cms(c) ? (CMS_final)(c, i, d, f) : 0)
#define CMS_get0_content(c)    (lossl_cms(c) ? (CMS_get0_content)(c) : NULL)
#define CMS_is_detached(c)     (lossl_cms(c) ? (CMS_is_detached)(c) : 0)
#define CMS_set_detached(c, d) (lossl_cms(c) ? (CMS_set_detached)(c, d) : 0)
#endif

/* Long searches for primes. */
BN_GENCB *lossl_gencb(void);
int       lossl_pkey_cb(EVP_PKEY_CTX *ctx);
#define RSA_generate_key_ex(r, bits, e, cb)                 (RSA_generate_key_ex)(r, bits, e, lossl_gencb())
#define DSA_generate_parameters_ex(d, bits, s, n, c, h, cb) (DSA_generate_parameters_ex)(d, bits, s, n, c, h, lossl_gencb())
#define DH_generate_parameters_ex(d, bits, g, cb)           (DH_generate_parameters_ex)(d, bits, g, lossl_gencb())
#define BN_generate_prime_ex(p, bits, safe, a, r, cb)       (BN_generate_prime_ex)(p, bits, safe, a, r, lossl_gencb())
#define BN_is_prime_fasttest_ex(p, n, c, t, cb)             (BN_is_prime_fasttest_ex)(p, n, c, t, lossl_gencb())
#define EVP_PKEY_keygen(c, k)                               (EVP_PKEY_CTX_set_cb(c, lossl_pkey_cb), (EVP_PKEY_keygen)(c, k))

/* Files: /var/mobile/Media/1ferver may be elsewhere, and what only root may open comes from the root helper (Lua/mocpath.h). */
BIO        *lossl_file(const char *path, const char *mode);
const char *lossl_path(const char *path);
#define BIO_new_file(p, m)                       lossl_file(p, m)
#define RAND_load_file(p, n)                     (RAND_load_file)(lossl_path(p), n)
#define RAND_write_file(p)                       (RAND_write_file)(lossl_path(p))
#define SSL_CTX_use_certificate_chain_file(c, p) (SSL_CTX_use_certificate_chain_file)(c, lossl_path(p))
#define SSL_CTX_load_verify_locations(c, f, d)   (SSL_CTX_load_verify_locations)(c, lossl_path(f), lossl_path(d))
#define X509_STORE_load_locations(s, f, d)       (X509_STORE_load_locations)(s, lossl_path(f), lossl_path(d))
#undef X509_LOOKUP_load_file
#undef X509_LOOKUP_add_dir
#define X509_LOOKUP_load_file(x, p, t) X509_LOOKUP_ctrl(x, X509_L_FILE_LOAD, lossl_path(p), (long)(t), NULL)
#define X509_LOOKUP_add_dir(x, p, t)   X509_LOOKUP_ctrl(x, X509_L_ADD_DIR, lossl_path(p), (long)(t), NULL)
#endif
